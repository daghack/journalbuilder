//! Brushes: Darkly brush graphs, kept in Darkly's own format, the YAML its
//! brush builder copies and its built-in brushes are kept in
//! (`PortableBrush`). A journal's are its `brushes/NAME.yaml`, in front of
//! the library's: Darkly's built-ins, and the library's own. A brush is called by the
//! `name` its file gives, as Darkly calls it ("Ink Pen"), or by its file's
//! name if it gives none.
//!
//! Strokes carry the brush they're drawn in (`BrushGraph`), read and checked
//! when a style names it, so a canvas renders without the files it came from.

use std::collections::BTreeMap;
use std::sync::{Arc, Mutex, OnceLock};

pub use darkly::brush::metadata::BrushDefault;
use darkly::brush::portable::PortableBrush;
use darkly::brush::wire::BrushWireType;
use darkly::gpu::params::PortableValue;
use darkly::brush::input_value::InputValue;
use darkly::nodegraph::{Graph, NodeId, PortDir};

/// The node every brush has, whose `size` and `stabilize` strokes set.
pub const SETTINGS_NODE: &str = "brush_settings";

/// A brush to draw with: its name, and its node graph as Darkly loads one.
/// Two are the same brush if they're of the same name and file.
#[derive(Debug)]
pub struct BrushGraph {
    name: String,
    /// The file it was read from.
    source: String,
    /// The graph as JSON, for `DarklyEngine::set_brush_graph`. (Its nodes
    /// are in no particular order.)
    graph: String,
    /// Its noise nodes whose feature size is a number rather than wired
    /// from something (the brush's size, say), and that number: render
    /// pixels at scale 1 without supersampling.
    fixed_noise: Vec<(NodeId, f32)>,
    /// The graph with those sizes scaled, by the render scales asked for.
    scaled: Mutex<Vec<(u32, Arc<str>)>>,
    /// The inputs a style set (`NODE.PORT`, as the file names its nodes,
    /// to a number), applied to the file's.
    inputs: Vec<(String, f64)>,
    /// Whether its marks go on widening as pressure passes 1.
    widens_past_full: bool,
    /// How SVG output draws it: its file's `svg:LOOK` tag.
    look: SvgLook,
    /// The style settings its file starts a brush style in it with
    /// (`defaults`: brush_size, min_pressure, ...), by name.
    defaults: Vec<(String, BrushDefault)>,
}

impl PartialEq for BrushGraph {
    fn eq(&self, other: &Self) -> bool {
        self.name == other.name && self.source == other.source && self.inputs == other.inputs
    }
}

/// How SVG output draws a brush, which it can't paint as Darkly does: by a
/// tag in its file, `svg:LOOK` (`tags: [svg:hatched]`); solid without one.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum SvgLook {
    /// A solid band as wide as the stroke.
    Solid,
    /// The band, faint: washes and glazes.
    Faint,
    /// The band, faint at its edges and stronger down its middle: glows.
    Soft,
    /// A thread down the band's middle, cut into dashes: stitching,
    /// broken lines.
    Dashed,
    /// Dots scattered through the band: stipple, stars, sparks.
    Dotted,
    /// Short lines at a slant across the band, as a hatching brush lays.
    Hatched,
    /// Hatched both ways.
    CrossHatched,
    /// Fine lines down the band: a staff, a lock of strands.
    Lines,
}

impl SvgLook {
    pub const NAMES: [&'static str; 8] = ["solid", "faint", "soft", "dashed", "dotted", "hatched", "crosshatched", "lines"];
    const LOOKS: [SvgLook; 8] = [SvgLook::Solid, SvgLook::Faint, SvgLook::Soft, SvgLook::Dashed, SvgLook::Dotted, SvgLook::Hatched, SvgLook::CrossHatched, SvgLook::Lines];

    /// The look a brush file's tags give it, or what's wrong with them.
    fn from_tags(tags: &[String]) -> Result<SvgLook, String> {
        let mut looks = tags.iter().filter_map(|tag| tag.strip_prefix("svg:"));
        let look = match looks.next() {
            None => return Ok(SvgLook::Solid),
            Some(name) => Self::NAMES.iter().position(|n| *n == name.trim()).map(|i| Self::LOOKS[i])
                .ok_or_else(|| format!("its tag 'svg:{}' names no look SVG output has (it has {})", name, Self::NAMES.join(", ")))?,
        };
        if looks.next().is_some() {
            return Err("it has more than one svg: tag".to_string());
        }
        Ok(look)
    }
}

impl BrushGraph {
    /// The brush in a brush file's text, called `name` if the file doesn't
    /// say what it's called; or what's wrong with it: it isn't Darkly's
    /// format, its graph doesn't compile, or it has no brush settings for
    /// strokes to set its size with.
    pub fn parse(yaml: &str, name: &str) -> Result<BrushGraph, String> {
        Self::build(yaml, name, &[])
    }

    /// The same brush with `inputs` set on its nodes: each `NODE.PORT` (the
    /// node as its file names it, an input of it that isn't wired from
    /// another) to a number (a whole one for a choice, 0 or 1 for a
    /// toggle); or which isn't there.
    pub fn with_inputs(&self, inputs: &[(String, f64)]) -> Result<BrushGraph, String> {
        Self::build(&self.source, &self.name, inputs)
    }

    /// The inputs a style set on it.
    pub fn inputs(&self) -> &[(String, f64)] {
        &self.inputs
    }

    /// Whether its marks go on widening as pressure passes 1, a pen's
    /// full pressure. The ink itself gets no stronger there in any brush.
    pub fn widens_past_full(&self) -> bool {
        self.widens_past_full
    }

    /// How SVG output draws it.
    pub fn svg_look(&self) -> SvgLook {
        self.look
    }

    /// The style settings its file starts a brush style in it with, by
    /// name, in name order.
    pub fn defaults(&self) -> &[(String, BrushDefault)] {
        &self.defaults
    }

    fn build(yaml: &str, name: &str, inputs: &[(String, f64)]) -> Result<BrushGraph, String> {
        let mut portable: PortableBrush = serde_yaml_ng::from_str(yaml).map_err(|e| format!("it isn't a Darkly brush: {}", e))?;
        let name = match portable.name.trim() {
            "" => name.to_string(),
            given => given.to_string(),
        };
        let look = SvgLook::from_tags(&portable.tags)?;
        let defaults = portable.defaults.iter().map(|(k, v)| (k.clone(), v.clone())).collect();
        for (key, value) in inputs {
            set_input(&mut portable, key, *value)?;
        }
        let graph = portable.into_graph(darkly::brush::registry())?;
        // Darkly names a graph's first node of each type after its type.
        let settings = graph.nodes().get(&NodeId(SETTINGS_NODE.into()))
            .ok_or_else(|| format!("it has no {} node, which strokes set its size with", SETTINGS_NODE))?;
        for port in ["size", "stabilize"] {
            if !settings.ports.iter().any(|p| p.name == port && p.dir == PortDir::Input) {
                return Err(format!("its {} node has no '{}'", SETTINGS_NODE, port));
            }
        }
        let fixed_noise = graph.nodes().iter()
            .filter(|(_, node)| node.type_id == "noise")
            .filter(|(id, _)| !graph.connections.iter().any(|c| c.to.node == **id && c.to.port == "scale"))
            .filter_map(|(id, node)| match node.ports.iter().find(|p| p.name == "scale" && p.dir == PortDir::Input)?.value {
                InputValue::Scalar(scale) => Some((id.clone(), scale)),
                _ => None,
            })
            .collect();
        let widens_past_full = widens_past_full(&graph);
        let graph = serde_json::to_string(&graph).map_err(|e| format!("its graph can't be written out: {}", e))?;
        Ok(BrushGraph { name, source: yaml.to_string(), graph, fixed_noise, widens_past_full, scaled: Mutex::new(Vec::new()), inputs: inputs.to_vec(), look, defaults })
    }

    /// What it's called.
    pub fn name(&self) -> &str {
        &self.name
    }

    /// Its graph, as JSON, for `DarklyEngine::set_brush_graph`.
    pub fn graph(&self) -> &str {
        &self.graph
    }

    /// Its graph for a render at `scale` render pixels to a pixel at scale
    /// 1 (the render's scale times its supersampling, as strokes' sizes
    /// are scaled): its noise's feature sizes, where they're numbers,
    /// scaled with it, so its grain looks the same at any scale and
    /// supersampling, as it does at scale 1 without.
    pub fn graph_at(&self, scale: f32) -> Arc<str> {
        let mut scaled = self.scaled.lock().unwrap_or_else(|e| e.into_inner());
        if let Some((_, graph)) = scaled.iter().find(|(s, _)| *s == scale.to_bits()) {
            return graph.clone();
        }
        let graph: Arc<str> = if self.fixed_noise.is_empty() || scale == 1.0 {
            self.graph.as_str().into()
        } else {
            let mut graph: Graph<BrushWireType> = serde_json::from_str(&self.graph).expect("a graph written out reads back");
            for (id, size) in &self.fixed_noise {
                graph.set_port_value(id, "scale", InputValue::Scalar(size * scale)).expect("the noise node read has a scale");
            }
            serde_json::to_string(&graph).expect("a graph read writes out").into()
        };
        scaled.push((scale.to_bits(), graph.clone()));
        graph
    }
}

/// Whether the pen's pressure reaches the size of a brush's marks as it is,
/// or through nodes that go on past 1: every one but a curve, which only
/// runs from 0 to 1.
fn widens_past_full(graph: &Graph<BrushWireType>) -> bool {
    let mut reached: Vec<(&NodeId, &str)> = graph.nodes().iter()
        .filter(|(_, node)| node.type_id == "pen_input")
        .map(|(id, _)| (id, "pressure"))
        .collect();
    let mut seen = std::collections::HashSet::new();
    while let Some((id, output)) = reached.pop() {
        for wire in graph.connections.iter().filter(|c| c.from.node == *id && (output == "*" || c.from.port == output)) {
            if wire.to.port == "size" {
                return true;
            }
            let node = &graph.nodes()[&wire.to.node];
            if node.type_id != "curve" && seen.insert(&wire.to.node) {
                reached.push((&wire.to.node, "*"));
            }
        }
    }
    false
}

/// Set input `key` (`NODE.PORT`) of a brush file's node to `value`, as its
/// port takes it; or say what's wrong.
fn set_input(portable: &mut PortableBrush, key: &str, value: f64) -> Result<(), String> {
    let (id, port_name) = key.split_once('.').ok_or_else(|| format!("input '{}' isn't NODE.PORT", key))?;
    let names = || portable.nodes.keys().cloned().collect::<Vec<_>>().join(", ");
    let type_id = portable.nodes.get(id).map(|node| node.type_id.clone())
        .ok_or_else(|| format!("input '{}': it has no node '{}' (it has {})", key, id, names()))?;
    let reg = darkly::brush::registry().get(&type_id).ok_or_else(|| format!("node '{}' is of no type Darkly has, '{}'", id, type_id))?;
    let port = reg.ports.iter().find(|p| p.name == port_name && p.dir == PortDir::Input).ok_or_else(|| {
        let inputs: Vec<&str> = reg.ports.iter().filter(|p| p.dir == PortDir::Input).map(|p| p.name.as_str()).collect();
        format!("input '{}': node '{}' ({}) has no input '{}' (it has {})", key, id, type_id, port_name, inputs.join(", "))
    })?;
    if let Some(wire) = portable.connections.iter().find(|c| c.to_node == id && c.to_port == port_name) {
        return Err(format!("input '{}' is wired from {}.{}, so setting it would do nothing", key, wire.from_node, wire.from_port));
    }
    let value = match port.wire_type {
        BrushWireType::Scalar => PortableValue::Float(value),
        BrushWireType::Int | BrushWireType::Enum if value.fract() == 0.0 => PortableValue::Int(value as i64),
        BrushWireType::Bool if value == 0.0 || value == 1.0 => PortableValue::Bool(value == 1.0),
        BrushWireType::Int | BrushWireType::Enum => return Err(format!("input '{}' takes a whole number, got {}", key, value)),
        BrushWireType::Bool => return Err(format!("input '{}' is a toggle, 0 or 1, got {}", key, value)),
        _ => return Err(format!("input '{}' isn't a number, so a style can't set it", key)),
    };
    darkly::brush::input_value::InputValue::from_portable(port.wire_type, value.clone())
        .map_err(|m| format!("input '{}': expected {}, got {}", key, m.expected, m.actual))?;
    portable.nodes.get_mut(id).expect("found above").inputs.insert(port_name.to_string(), value);
    Ok(())
}

/// The name a brush file gives its brush, if it gives one; None if it
/// isn't YAML.
pub fn file_name(yaml: &str) -> Option<String> {
    #[derive(serde::Deserialize)]
    struct Named {
        #[serde(default)]
        name: String,
    }
    serde_yaml_ng::from_str::<Named>(yaml).ok().map(|named| named.name.trim().to_string())
}

/// Every type of node brushes are made of, for the brush editor: Darkly's
/// registrations, sorted by type, each input's `value` as brush files
/// write it (`[[0, 0], [1, 1]]` for a curve, `true` for a toggle).
pub fn node_types_json() -> serde_json::Value {
    let types = darkly::brush::registry().types().into_iter().map(|reg| {
        let mut node = serde_json::to_value(&reg.node).expect("a node registration serializes");
        if let Some(ports) = node.get_mut("ports").and_then(|p| p.as_array_mut()) {
            for (json, port) in ports.iter_mut().zip(&reg.node.ports) {
                json["value"] = serde_json::to_value(port.value.to_portable()).expect("a value serializes");
            }
        }
        node
    }).collect();
    serde_json::Value::Array(types)
}

/// A brush file's text as JSON of the same shape, for the brush editor
/// (its exposed ports in the file's order); or why it isn't a brush file.
pub fn file_to_json(yaml: &str) -> Result<String, String> {
    let portable: PortableBrush = serde_yaml_ng::from_str(yaml).map_err(|e| format!("it isn't a Darkly brush: {}", e))?;
    serde_json::to_string(&portable).map_err(|e| e.to_string())
}

/// JSON of a brush file's shape (as `file_to_json` gives) written as a
/// brush file, as Darkly writes them: each input's value of the type its
/// port takes (JSON has no `1.0`), and the connections in order.
pub fn json_to_file(json: &str) -> Result<String, String> {
    let mut portable: PortableBrush = serde_json::from_str(json).map_err(|e| format!("not a brush: {}", e))?;
    let registry = darkly::brush::registry();
    for (id, node) in portable.nodes.iter_mut() {
        let reg = registry.get(&node.type_id).ok_or_else(|| format!("node '{}' is of no type Darkly has, '{}'", id, node.type_id))?;
        for (name, value) in node.inputs.iter_mut() {
            let port = reg.ports.iter().find(|p| p.name == *name && p.dir == PortDir::Input)
                .ok_or_else(|| format!("node '{}' ({}) has no input '{}'", id, node.type_id, name))?;
            // As the port's type, the way Darkly writes it; but not through
            // Darkly's f32s, which would write 0.1 as 0.10000000149011612.
            *value = match (port.wire_type, value.clone()) {
                (BrushWireType::Scalar, PortableValue::Int(i)) => PortableValue::Float(i as f64),
                (BrushWireType::Int | BrushWireType::Enum, PortableValue::Float(f)) if f.fract() == 0.0 => PortableValue::Int(f as i64),
                (_, value) => value,
            };
            darkly::brush::input_value::InputValue::from_portable(port.wire_type, value.clone())
                .map_err(|m| format!("input '{}' of node '{}': expected {}, got {}", name, id, m.expected, m.actual))?;
        }
    }
    portable.connections.sort_by(|a, b| (&a.from_node, &a.from_port, &a.to_node, &a.to_port).cmp(&(&b.from_node, &b.from_port, &b.to_node, &b.to_port)));
    serde_yaml_ng::to_string(&portable).map_err(|e| e.to_string())
}

/// Darkly's built-in brushes, which the library has files of, by name: what
/// styles draw with when no journal's brushes are at hand.
pub fn builtins() -> &'static BTreeMap<String, Arc<BrushGraph>> {
    static BUILTINS: OnceLock<BTreeMap<String, Arc<BrushGraph>>> = OnceLock::new();
    BUILTINS.get_or_init(|| {
        darkly::brush::builtin_brushes::BUILTIN_BRUSHES_YAML.iter().map(|(file, yaml)| {
            let stem = file.strip_suffix(".yaml").unwrap_or(file);
            let brush = BrushGraph::parse(yaml, stem).unwrap_or_else(|e| panic!("Darkly's brush {}: {}", file, e));
            (brush.name.clone(), Arc::new(brush))
        }).collect()
    })
}

/// Darkly's built-in brush `name`.
pub fn builtin(name: &str) -> Option<Arc<BrushGraph>> {
    builtins().get(name).cloned()
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn darklys_brushes_parse() {
        let names: Vec<&str> = builtins().keys().map(String::as_str).collect();
        assert!(names.contains(&"Ink Pen") && names.contains(&"Rough Watercolor"), "{:?}", names);
        assert_eq!(builtin("Ink Pen").unwrap().name(), "Ink Pen");
    }

    #[test]
    fn marks_widen_past_full_pressure_unless_a_curve_or_nothing_sets_them() {
        assert!(builtin("Ink Pen").unwrap().widens_past_full(), "pressure is its size");
        assert!(!builtin("Calligraphy").unwrap().widens_past_full(), "its size isn't pressure's");
        let through = |node: &str, input: &str, output: &str| {
            let yaml = format!("nodes:\n  brush_settings: {{ type: brush_settings }}\n  pen_input: {{ type: pen_input }}\n  via: {{ type: {} }}\n  paint: {{ type: paint }}\n\
                connections:\n- pen_input.position -> paint.position\n- pen_input.pressure -> via.{}\n- via.{} -> paint.size\n", node, input, output);
            BrushGraph::parse(&yaml, "test").unwrap().widens_past_full()
        };
        assert!(through("multiply", "a", "result"));
        assert!(!through("curve", "input", "output"));
    }

    #[test]
    fn a_brush_without_a_name_is_called_by_its_file() {
        let yaml = darkly::brush::builtin_brushes::BUILTIN_BRUSHES_YAML.iter().find(|(f, _)| *f == "ink_pen.yaml").unwrap().1;
        let unnamed: String = yaml.lines().filter(|l| !l.starts_with("name:")).collect::<Vec<_>>().join("\n");
        assert_eq!(BrushGraph::parse(&unnamed, "quill").unwrap().name(), "quill");
        assert_eq!(file_name(&unnamed).as_deref(), Some(""));
        assert_eq!(file_name(yaml).as_deref(), Some("Ink Pen"));
    }

    /// What the editor reads and writes back is the file, for files Darkly
    /// wrote (its hand-written ones lose their comments and order).
    #[test]
    fn brush_files_go_through_json_and_back() {
        for file in ["ink_pen.yaml", "airbrush.yaml", "rough_ink.yaml"] {
            let yaml = darkly::brush::builtin_brushes::BUILTIN_BRUSHES_YAML.iter().find(|(f, _)| *f == file).unwrap().1;
            let json = file_to_json(yaml).unwrap();
            assert_eq!(json_to_file(&json).unwrap(), yaml, "{}", file);
        }
        // JSON's 1 is a float for a scalar input, and an index for an enum's.
        let json = r#"{"nodes":{"brush_settings":{"type":"brush_settings"},"circle":{"type":"circle","inputs":{"softness":1,"algorithm":2}}},
            "connections":["pen_input.pressure -> paint.size","circle.mask -> stamp.tip"]}"#;
        let yaml = json_to_file(json).unwrap();
        assert!(yaml.contains("softness: 1.0") && yaml.contains("algorithm: 2"), "{}", yaml);
        assert!(yaml.find("circle.mask").unwrap() < yaml.find("pen_input.pressure").unwrap(), "{}", yaml);
        assert!(json_to_file(r#"{"nodes":{"c":{"type":"circle","inputs":{"softness":"soft"}}}}"#).unwrap_err().contains("softness"));
        let types = node_types_json();
        let curve = types.as_array().unwrap().iter().find(|t| t["type_id"] == "curve").unwrap();
        assert_eq!(curve["ports"][1]["value"], serde_json::json!([[0.0, 0.0], [1.0, 1.0]]));
    }

    #[test]
    fn fixed_noise_scales_with_the_render() {
        let gilt = std::fs::read_to_string(concat!(env!("CARGO_MANIFEST_DIR"), "/webapp/library/brushes/gilt.yaml")).unwrap();
        let brush = BrushGraph::parse(&gilt, "gilt").unwrap();
        assert_eq!(brush.fixed_noise.len(), 2);
        let scale_of = |graph: &str, node: &NodeId| -> f32 {
            let graph: Graph<BrushWireType> = serde_json::from_str(graph).unwrap();
            match graph.nodes()[node].ports.iter().find(|p| p.name == "scale").unwrap().value {
                InputValue::Scalar(s) => s,
                _ => panic!("not a number"),
            }
        };
        let (node, size) = brush.fixed_noise[0].clone();
        assert_eq!(&*brush.graph_at(1.0), brush.graph());
        assert!((scale_of(&brush.graph_at(3.0), &node) - size * 3.0).abs() < 1e-4);
        // Asked again, the same graph.
        assert!(Arc::ptr_eq(&brush.graph_at(3.0), &brush.graph_at(3.0)));
        // Noise wired from the brush's size is left as it is.
        let starfield = std::fs::read_to_string(concat!(env!("CARGO_MANIFEST_DIR"), "/webapp/library/brushes/starfield.yaml")).unwrap();
        assert!(BrushGraph::parse(&starfield, "starfield").unwrap().fixed_noise.is_empty());
    }

    #[test]
    fn styles_set_a_brushs_inputs() {
        let yaml = std::fs::read_to_string(concat!(env!("CARGO_MANIFEST_DIR"), "/webapp/library/brushes/hatcher.yaml")).unwrap();
        let hatcher = BrushGraph::parse(&yaml, "hatcher").unwrap();
        assert_eq!(hatcher.svg_look(), SvgLook::Hatched);
        let turned = hatcher.with_inputs(&[("needle.rotation".to_string(), 0.4)]).unwrap();
        assert_ne!(turned, hatcher);
        assert_eq!(turned.inputs(), &[("needle.rotation".to_string(), 0.4)]);
        assert!(turned.graph() != hatcher.graph() && turned.graph().contains("0.4"));
        // Inputs replace what was set, rather than adding to it.
        assert_eq!(turned.with_inputs(&[]).unwrap(), hatcher);
        let error = |key: &str, value: f64| hatcher.with_inputs(&[(key.to_string(), value)]).unwrap_err();
        assert!(error("needle", 1.0).contains("isn't NODE.PORT"));
        assert!(error("nib.rotation", 1.0).contains("no node 'nib'") && error("nib.rotation", 1.0).contains("needle"));
        assert!(error("needle.twist", 1.0).contains("no input 'twist'") && error("needle.twist", 1.0).contains("rotation"));
        assert!(error("shown.a", 1.0).contains("wired from needle.mask"), "{}", error("shown.a", 1.0));
    }

    #[test]
    fn tags_give_svg_looks() {
        let tagged = |tags: &str| SvgLook::from_tags(&serde_yaml_ng::from_str::<Vec<String>>(tags).unwrap());
        assert_eq!(tagged("[]").unwrap(), SvgLook::Solid);
        assert_eq!(tagged("[ink, \"svg:dotted\"]").unwrap(), SvgLook::Dotted);
        assert!(tagged("[\"svg:fuzzy\"]").unwrap_err().contains("crosshatched"));
        assert!(tagged("[\"svg:faint\", \"svg:soft\"]").unwrap_err().contains("more than one"));
    }

    #[test]
    fn bad_brushes_say_why() {
        assert!(BrushGraph::parse("nodes: [", "x").unwrap_err().contains("isn't a Darkly brush"));
        let err = BrushGraph::parse("nodes:\n  pen_input:\n    type: pen_input\n  paint:\n    type: paint\n", "x").unwrap_err();
        assert!(err.contains("brush_settings"), "{}", err);
        let err = BrushGraph::parse("nodes:\n  x:\n    type: crayon\n", "x").unwrap_err();
        assert!(err.contains("crayon"), "{}", err);
    }
}
