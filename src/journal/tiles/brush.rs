//! A brush made ready to draw in tiles: its Darkly graph compiled to the
//! shader that draws its dabs, and the rest of the graph, which Darkly
//! leaves to the CPU: where each dab goes, how big it is, and the values its
//! shader takes for it.
//!
//! Darkly works those out with a `BrushGraphRunner`, for the dabs its
//! `StrokeEngine` places along a stroke. This does the same sums in the same
//! order, so a dab's record comes out the same to the bit (the tests check
//! every brush there is against the runner), but only the sums something
//! reads, only once a stroke for what a stroke doesn't change, and with
//! nothing shared between threads.

use std::sync::Arc;

use darkly::brush::curve_math::CurveLut;
use darkly::brush::eval::{BrushNodeEvaluator, EvalContext};
use darkly::brush::input_value::InputValue;
use darkly::brush::interpolation::{lerp_paint_info, shortest_angle_diff};
use darkly::brush::nodes::brush_settings::{self, STAMP_ANGLE_RATE_UNLIMITED};
use darkly::brush::paint_info::PaintInformation;
use darkly::brush::spacing::SpacingConfig;
use darkly::brush::wgsl::{pack_intrinsic_dab_header, CompiledBrush, SlotOutputs, ValuePacker, WgslType, INTRINSIC_DAB_HEADER_FIELDS};
use darkly::brush::wire::{BrushWireType, ScalarValue};
use darkly::brush::DAB_REFERENCE_SIZE;
use darkly::document::canvas_per_reference_px;
use darkly::nodegraph::{exposed_port_key, ExecStep, Graph, InputSlot, NodeId, PortDef, PortDir, UnitType};

use super::runs::{Packer, Run};
use crate::journal::darkly::{time_ms, Trace, TracePoint};

/// How far along a stroke Darkly's fade sensor runs, in render pixels.
const FADE_PX: f32 = 1000.0;

/// What Darkly multiplies a node's salt by to add it to a stroke's seed.
const SALTED: u32 = 0x9E37_79B9;

/// Points nearer than this are the same place to Darkly.
const STILL_PX: f32 = 0.001;

/// What a graph's outputs hold, by the numbers its plan gives them.
pub type Slots = Vec<Option<ScalarValue>>;
type Range = (f32, f32);
type Port = PortDef<BrushWireType>;

/// What a brush's dabs do.
#[derive(Clone, Copy, Debug, PartialEq)]
pub enum Law {
    /// They lay ink, as Darkly's paint does: how much of a stroke builds up
    /// where it crosses itself.
    Paint { buildup: f32 },
    /// They lay a colour made from their own and what's under them, as its
    /// watercolour does: how much of the way to its own a pass of the brush
    /// goes, and how far round a dab it picks up what's there, to its
    /// radius.
    Wet { deposit: f32, pickup: f32 },
    /// They push along what's under them, as its liquify does: how far, to
    /// how far the brush goes, and how softly.
    Warp { strength: f32, softness: f32 },
}

impl Law {
    /// Whether they go by the ink that's under them.
    pub fn reads(&self) -> bool {
        !matches!(self, Law::Paint { .. })
    }
}

/// A brush that can be drawn in tiles.
pub struct TileBrush {
    pub compiled: Arc<CompiledBrush>,
    pub law: Law,
    slots: usize,
    /// The pen's outputs that something reads, by name, and those worked
    /// out here.
    pen: Vec<(String, usize)>,
    sensors: Vec<(Sensor, usize)>,
    /// Whether one of them is which way the pen's going.
    turns: bool,
    /// Where a stroke's colour and its brush's size go, if they're read.
    colour: Option<usize>,
    size: Option<usize>,
    /// The nodes that come out the same all along a stroke, and the ones to
    /// work out for each dab.
    once: Vec<Step>,
    each: Vec<Step>,
    /// Which of the second a dab's size comes from.
    sizing: Vec<usize>,
    /// What a dab's record holds after what every brush's does, and what a
    /// stroke's uniforms do.
    record: Vec<Field>,
    uniforms: Vec<Field>,
    /// Darkly's paint's own inputs: where a dab goes, its size to its
    /// brush's, and how strongly the stroke's laid on the page.
    position: Read,
    scale: Read,
    opacity: Read,
    /// What its size is given in.
    unit: UnitType,
    spacing: SpacingConfig,
    turn_rate: f32,
    dpi: f32,
    /// The uniform with a stroke's colour, if all of the stroke is that, so
    /// more of it on ink that's already solid changes nothing.
    pub one_colour: Option<String>,
}

/// A stroke as its dabs were placed: how many reach the render, or runs of
/// them, its values for the shader's uniforms, less those every brush has,
/// and how it's laid on the page: how strongly its wash and its build-up
/// are, or for a wet brush, how much a dab lays and how strongly the stroke
/// is.
#[derive(Default)]
pub struct Walked {
    pub dabs: u32,
    pub uniforms: Vec<u8>,
    pub laid: [f32; 2],
}

impl TileBrush {
    /// The brush whose graph is `json`, in a document of `dpi`, or `None` if
    /// it can't be drawn in tiles: its dabs do something else than any
    /// `Law`.
    pub fn new(json: &str, dpi: f32) -> Option<TileBrush> {
        let graph: Graph<BrushWireType> = serde_json::from_str(json).ok()?;
        let runner = darkly::brush::compile_graph(&graph).ok()?;
        let compiled = runner.compiled_brush()?;
        let plan = runner.plan();
        let paint = plan.steps.iter().find(|s| s.is_terminal)?;
        let fixed = |port: &str| match read(&graph, paint, port) {
            Read::Fixed(value) => Some(value.as_f32()),
            Read::Wired { .. } => None,
        };
        // What a node's input is wired from: which node, its type, and which
        // of its outputs.
        let from = |id: &NodeId, port: &str| {
            let wire = graph.connections.iter().find(|c| c.to.node == *id && c.to.port == port)?;
            Some((&wire.from.node, graph.nodes().get(&wire.from.node)?.type_id.as_str(), wire.from.port.as_str()))
        };
        let law = match paint.type_id.as_str() {
            // (In its other mode, a finger's, paint moves what's there.)
            "paint" if runner.can_share_submission() && fixed("mode")? as i32 == 0 => Law::Paint { buildup: fixed("buildup")?.clamp(0.0, 1.0) },
            "watercolor" if compiled.graph_sources.is_empty() => Law::Wet { deposit: fixed("deposit")?.clamp(0.0, 1.0), pickup: fixed("pickup_size")?.clamp(0.0, 2.0) },
            "liquify" if from(&paint.node_id, "mask").is_none() && matches!(from(&paint.node_id, "motion"), Some((_, "pen_input", "motion"))) =>
                Law::Warp { strength: fixed("strength")?.clamp(0.0, 1.0), softness: fixed("softness")?.clamp(0.0, 1.0) },
            _ => return None,
        };

        let slot_named = |name: &str| plan.steps.iter()
            .flat_map(|s| s.output_slots.iter().map(move |(port, slot)| (s, port, *slot)))
            .find(|(s, port, _)| name == format!("n{}_{}", s.node_id.0, port))
            .map(|(_, _, slot)| slot);
        let field = |name: &str, ty: WgslType, pack: &ValuePacker| Field::new(slot_named(name)?, name, ty, pack);
        // (A warp's dabs are only ever in runs, which have all it needs.)
        let held = if let Law::Warp { .. } = law { 0 } else { compiled.dab_layout.len() };
        let record: Vec<Field> = compiled.dab_layout.iter().take(held).skip(INTRINSIC_DAB_HEADER_FIELDS)
            .map(|f| field(&f.name, f.ty, &f.pack)).collect::<Option<_>>()?;
        let uniforms: Vec<Field> = compiled.uniform_layout.iter()
            .map(|f| field(&f.name, f.ty, &f.pack)).collect::<Option<_>>()?;
        let [position, scale, opacity] = ["position", "size", "opacity"].map(|port| read(&graph, paint, port));

        let one_colour = from(&paint.node_id, "rgba").filter(|(_, of, _)| *of == "stamp")
            .and_then(|(tip, ..)| from(tip, "color")).filter(|(_, of, _)| *of == "paint_color")
            .map(|(colour, ..)| format!("n{}_color", colour.0))
            .filter(|name| compiled.uniform_layout.iter().any(|f| f.name == *name));

        // Only what's read matters, back from what's held and laid down.
        let mut needed = vec![false; plan.slot_count];
        for slot in record.iter().chain(&uniforms).map(|f| f.slot).chain([position, scale, opacity].iter().filter_map(Read::slot)) {
            needed[slot] = true;
        }
        let mut steps = Vec::new();
        for step in plan.steps.iter().rev() {
            let given = ["pen_input", "paint_color", "brush_settings"].contains(&step.type_id.as_str());
            if given || step.is_gpu || !step.output_slots.iter().any(|(_, slot)| needed[*slot]) {
                continue;
            }
            let step = Step::new(&graph, step)?;
            step.inputs().for_each(|slot| needed[slot] = true);
            steps.push(step);
        }
        steps.reverse();

        let given = |type_id: &str| -> Vec<(&str, usize)> {
            plan.steps.iter().filter(|s| s.type_id == type_id).flat_map(|s| &s.output_slots)
                .filter(|(_, slot)| needed[*slot]).map(|(port, slot)| (port.as_str(), *slot)).collect()
        };
        let pen = given("pen_input");
        let sensors: Vec<(Sensor, usize)> = pen.iter().filter_map(|(port, slot)| Some((sensor(port)?, *slot))).collect();
        // What changes from dab to dab: what the pen gives, a random number
        // for each, and whatever's made from either.
        let mut changes = vec![false; plan.slot_count];
        for (_, slot) in &sensors {
            changes[*slot] = true;
        }
        let (mut once, mut each) = (Vec::new(), Vec::new());
        for step in steps {
            if step.changes_itself() || step.inputs().any(|slot| changes[slot]) {
                step.outputs().for_each(|slot| changes[slot] = true);
                each.push(step);
            } else {
                once.push(step);
            }
        }
        let mut sizing = Vec::new();
        let mut read: Vec<usize> = scale.slot().into_iter().collect();
        for (i, step) in each.iter().enumerate().rev() {
            if step.outputs().any(|slot| read.contains(&slot)) {
                sizing.push(i);
                read.extend(step.inputs());
            }
        }
        sizing.reverse();
        Some(TileBrush {
            slots: plan.slot_count,
            pen: pen.iter().map(|(port, slot)| (port.to_string(), *slot)).collect(),
            sizing,
            turns: pen.iter().any(|(port, _)| *port == "drawing_angle"),
            sensors,
            colour: given("paint_color").first().map(|(_, slot)| *slot),
            size: given("brush_settings").iter().find(|(port, _)| *port == "size").map(|(_, slot)| *slot),
            once,
            each,
            record,
            uniforms,
            position,
            scale,
            opacity,
            law,
            unit: size_unit(&graph)?,
            spacing: brush_settings::spacing_config(&graph, canvas_per_reference_px(dpi)),
            turn_rate: brush_settings::stamp_angle_rate(&graph),
            dpi,
            one_colour,
            compiled,
        })
    }

    /// Place a stroke's dabs, for a brush `size` pixels across, and write
    /// the records of those that reach a render of `render` pixels to
    /// `out`, calling `kept` with where each is and how far it reaches.
    /// `slots` is room to work in.
    pub fn walk(&self, stroke: &Trace, size: f32, render: (u32, u32), slots: &mut Slots, out: &mut Vec<u8>, mut kept: impl FnMut([f32; 2], f32)) -> Walked {
        let base = self.begin(stroke, size, slots);
        let mut dabs = 0;
        self.place(&stroke.points, |info, dab| {
            for (sensor, slot) in &self.sensors {
                slots[*slot] = Some(sensor(info));
            }
            for step in &self.each {
                step.work(slots, &DabContext { brush: self, seed: stroke.seed, dab, base });
            }
            let at = self.position.value(slots).as_vec2();
            let radius = self.radius(base, self.scale.number(slots));
            let reach = self.reach(radius);
            if on_render(at, reach, render) {
                let start = out.len();
                pack_intrinsic_dab_header(out, at, reach, radius);
                self.record.iter().for_each(|field| field.write(slots, out));
                out.resize(start + self.compiled.dab_record_size, 0);
                kept(at, reach);
                dabs += 1;
            }
            radius * 2.0
        });
        self.walked(base, slots, dabs)
    }

    /// `walk`, for a brush whose dabs' records can be made on the GPU
    /// (`from_run`): writes `Run`s to `out` in place of them, and calls
    /// `kept` with each and how far its dabs reach.
    pub fn walk_in_runs(&self, stroke: &Trace, size: f32, render: (u32, u32), slots: &mut Slots, out: &mut Vec<u8>, mut kept: impl FnMut(&Run, f32)) -> Walked {
        let base = self.begin(stroke, size, slots);
        let pressure_slot = self.pen.iter().find(|(port, _)| port == "pressure").map(|(_, slot)| *slot);
        let mut runs = 0;
        let mut packer = Packer::new(stroke.seed, base * DAB_REFERENCE_SIZE as f32, self.law.reads());
        // The farthest the brush has gone from a dab to the next, or could
        // have.
        let mut farthest = 0.0f32;
        let mut keep = |run: Option<Run>, farthest: f32, out: &mut Vec<u8>| {
            let Some(run) = run else { return };
            out.extend_from_slice(bytemuck::bytes_of(&run));
            // As far as it lays anything, or goes by anything there.
            let widest = run.widest();
            kept(&run, match self.law {
                Law::Paint { .. } => self.reach(widest),
                Law::Wet { pickup, .. } => self.reach(widest).max((pickup * widest).max(0.5) * std::f32::consts::SQRT_2),
                Law::Warp { strength, .. } => self.reach(widest) + farthest * strength + 1.5,
            });
            runs += 1;
        };
        self.place_simply(&stroke.points, |at, pressure, dab| {
            if let Some(slot) = pressure_slot {
                slots[slot] = Some(ScalarValue::Scalar(pressure));
            }
            for step in &self.sizing {
                self.each[*step].work(slots, &DabContext { brush: self, seed: stroke.seed, dab, base });
            }
            let radius = self.radius(base, self.scale.number(slots));
            if on_render(at, self.reach(radius), render) {
                keep(packer.add([at[0], at[1], radius, pressure], dab), farthest, out);
            } else {
                keep(packer.end(), farthest, out);
            }
            farthest = farthest.max(self.spacing.distance(radius * 2.0));
            radius * 2.0
        });
        keep(packer.end(), farthest, out);
        self.walked(base, slots, runs)
    }

    /// Get `slots` ready for a stroke, for a brush `size` pixels across, with
    /// all that's the same along it, and give back its size as its graph
    /// takes it.
    fn begin(&self, stroke: &Trace, size: f32, slots: &mut Slots) -> f32 {
        let base = self.unit.from_display(size);
        slots.clear();
        slots.resize(self.slots, None);
        if let Some(slot) = self.colour {
            let [r, g, b, a] = stroke.colour;
            let strength = stroke.points.first().map_or(1.0, |p| p.strength);
            slots[slot] = Some(ScalarValue::Vec4([r, g, b, a * strength]));
        }
        if let Some(slot) = self.size {
            slots[slot] = Some(ScalarValue::Scalar(base * DAB_REFERENCE_SIZE as f32));
        }
        for step in &self.once {
            step.work(slots, &DabContext { brush: self, seed: stroke.seed, dab: 0, base });
        }
        base
    }

    /// What there is of a stroke once so many of its dabs, or runs of them,
    /// are placed, for a brush of size `base`.
    fn walked(&self, base: f32, slots: &Slots, dabs: u32) -> Walked {
        let opacity = self.opacity.number(slots).clamp(0.0, 1.0);
        let mut uniforms = Vec::with_capacity(self.compiled.uniform_size);
        self.uniforms.iter().for_each(|field| field.write(slots, &mut uniforms));
        let laid = match self.law {
            Law::Paint { buildup } => [if buildup < 1.0 { opacity } else { 0.0 }, if buildup > 0.0 { opacity } else { 0.0 }],
            // (As `StrokeEngine` has it: how many dabs a pass is.)
            Law::Wet { deposit, .. } => {
                let across = base * DAB_REFERENCE_SIZE as f32 * canvas_per_reference_px(self.dpi);
                [1.0 - (1.0 - deposit).powf(1.0 / (across / self.spacing.distance(across)).max(1.0)), opacity]
            }
            Law::Warp { .. } => [1.0; 2],
        };
        Walked { dabs, uniforms, laid }
    }

    /// How far a dab so big reaches from where it is.
    fn reach(&self, radius: f32) -> f32 {
        radius * self.compiled.brush_extent_factor + self.compiled.brush_extent_extra_px
    }

    /// The names in a dab's record, after what every brush's has, of what a
    /// dab has of its own, and doesn't share with the rest of its stroke.
    /// `None` if they aren't as expected.
    pub fn of_a_dab(&self) -> Option<Vec<&str>> {
        let text = self.compiled.stroke_wgsl.split_once("\nstruct DabRecord {\n")?.1.split_once("\n}")?.0;
        let names: Vec<&str> = text.lines().skip(3).map(|line| line.split(':').next().unwrap_or_default().trim()).collect();
        let made = self.from_run()?;
        (names.len() == made.len()).then(|| names.into_iter().zip(made).filter(|(_, made)| made != "run.size").map(|(name, _)| name).collect())
    }

    /// What a dab's record holds after what every brush's does, each as WGSL
    /// that works it out from the run it's in (`quick.wgsl`), or `None` if
    /// something isn't in one.
    pub fn from_run(&self) -> Option<Vec<String>> {
        let pen = |slot: usize| self.pen.iter().find(|(_, s)| *s == slot).map(|(port, _)| port.as_str());
        if !matches!(self.position, Read::Wired { slot, ranges: None, .. } if pen(slot) == Some("position")) {
            return None;
        }
        // (`place_simply` has no more of the pen for a dab's size.)
        let mut sized_by = self.sizing.iter().flat_map(|step| self.each[*step].inputs()).chain(self.scale.slot()).filter_map(pen);
        if sized_by.any(|port| port != "pressure") {
            return None;
        }
        self.record.iter().map(|field| match pen(field.slot) {
            Some("position") => Some("at".to_string()),
            Some("pressure") => Some("pressure".to_string()),
            Some(_) => None,
            None if self.size == Some(field.slot) => Some("run.size".to_string()),
            None => self.once.iter().chain(&self.each).find(|step| step.out == Some(field.slot)).and_then(|step| match (&step.work, step.reads.first()) {
                (Work::Random(salt), Some(Read::Fixed(mode))) => {
                    let dab = if mode.as_f32() as i32 == 1 { "0u" } else { "dab" };
                    Some(format!("random_number(run.seed + {}u, {dab})", salt.wrapping_mul(SALTED)))
                }
                _ => None,
            }),
        }).collect()
    }

    /// `read_mirror_terminal::effective_radius`.
    fn radius(&self, base: f32, scale: f32) -> f32 {
        (base * scale.max(0.0) * DAB_REFERENCE_SIZE as f32 * canvas_per_reference_px(self.dpi) * 0.5).max(0.5)
    }

    /// Where a stroke's dabs go, as `StrokeEngine` places them along its
    /// points: `dab` is called with what the pen gives for each and its
    /// number, and gives back how big across it is, which the next one is
    /// spaced by.
    fn place(&self, points: &[TracePoint], mut dab: impl FnMut(&PaintInformation, u32) -> f32) {
        // Before the first dab, half the reference size.
        let mut diameter = DAB_REFERENCE_SIZE as f32 * 0.5 * canvas_per_reference_px(self.dpi);
        let (mut placed, mut last_at, mut facing) = (0, None, None);
        let mut put = |mut info: PaintInformation| {
            info.fade = (info.distance / FADE_PX).min(1.0);
            info.motion = last_at.map_or([0.0; 2], |last: [f32; 2]| [info.pos[0] - last[0], info.pos[1] - last[1]]);
            last_at = Some(info.pos);
            if self.turns {
                let travel = info.motion[0].hypot(info.motion[1]);
                info.drawing_angle = turned(&mut facing, info.drawing_angle, travel, diameter, self.turn_rate);
            }
            diameter = dab(&info, placed);
            placed += 1;
            self.spacing.distance(diameter)
        };
        let mut leftover = 0.0f32;
        let mut last: Option<PaintInformation> = None;
        for (i, point) in points.iter().enumerate() {
            let mut info = PaintInformation {
                pos: [point.at.x, point.at.y],
                pressure: point.pressure,
                time: ((time_ms(i) - time_ms(0)) / 1000.0) as f32,
                ..Default::default()
            };
            let Some(prev) = &last else {
                info.derive_sensors(None, 0.0);
                put(info);
                last = Some(info);
                continue;
            };
            let length = (info.pos[0] - prev.pos[0]).hypot(info.pos[1] - prev.pos[1]);
            info.derive_sensors(Some(prev), length);
            if length >= STILL_PX {
                let mut along = leftover;
                while along < length {
                    along += put(lerp_paint_info(prev, &info, along / length));
                }
                leftover = along - length;
            }
            last = Some(info);
        }
    }

    /// `place`, for brushes that only need where a dab is and the pen's
    /// pressure there.
    fn place_simply(&self, points: &[TracePoint], mut dab: impl FnMut([f32; 2], f32, u32) -> f32) {
        let mut placed = 0;
        let mut put = |at: [f32; 2], pressure: f32| {
            placed += 1;
            self.spacing.distance(dab(at, pressure, placed - 1))
        };
        let Some(first) = points.first() else { return };
        put([first.at.x, first.at.y], first.pressure);
        let mut leftover = 0.0f32;
        for (from, to) in points.iter().zip(&points[1..]) {
            let ([x, y], [across, down]) = ([from.at.x, from.at.y], [to.at.x - from.at.x, to.at.y - from.at.y]);
            // (Any other way of working it out can come to a hair more or
            // less, and to a dab more or fewer at the end.)
            let length = across.hypot(down);
            if length >= STILL_PX {
                let mut along = leftover;
                while along < length {
                    let t = along / length;
                    along += put([x + across * t, y + down * t], from.pressure + (to.pressure - from.pressure) * t);
                }
                leftover = along - length;
            }
        }
    }
}

/// Whether anything within `reach` of a place is on a render of so many
/// pixels.
fn on_render(at: [f32; 2], reach: f32, render: (u32, u32)) -> bool {
    at[0] + reach > 0.0 && at[1] + reach > 0.0 && at[0] - reach < render.0 as f32 && at[1] - reach < render.1 as f32
}

/// `stroke_engine::advance_stamp_angle`: which way the tip faces, turned
/// from the way it `held` toward the stroke's `direction` or its opposite,
/// whichever is nearer, as far as `rate` lets it over `travel` pixels.
fn turned(held: &mut Option<f32>, direction: f32, travel: f32, diameter: f32, rate: f32) -> f32 {
    use std::f32::consts::{FRAC_PI_2, PI};
    let Some(facing) = *held else {
        if travel > 0.0 {
            *held = Some(direction);
        }
        return direction;
    };
    let mut turn = shortest_angle_diff(facing, direction);
    if turn.abs() > FRAC_PI_2 {
        turn -= turn.signum() * PI;
    }
    if rate < STAMP_ANGLE_RATE_UNLIMITED {
        let allowed = rate * travel / diameter.max(1.0);
        turn = turn.clamp(-allowed, allowed);
    }
    let next = shortest_angle_diff(0.0, facing + turn);
    *held = Some(next);
    next
}

/// What `DarklyEngine::brush_set_exposed_port` takes a brush's size to be
/// given in, or `None` if its file shows its size back to front.
pub fn size_unit(graph: &Graph<BrushWireType>) -> Option<UnitType> {
    let id = brush_settings::node_id(graph)?;
    let own = darkly::brush::registry().get("brush_settings")?.ports.iter().find(|p| p.name == "size" && p.dir == PortDir::Input)?.unit_type;
    match graph.exposed_ports.get(&exposed_port_key(&id, "size")) {
        Some(shown) if shown.invert => None,
        Some(shown) => Some(shown.unit.unwrap_or(own)),
        None => Some(own),
    }
}

/// One of the pen's outputs, as `BrushGraphRunner::seed_sensors` sets it.
type Sensor = fn(&PaintInformation) -> ScalarValue;

fn sensor(port: &str) -> Option<Sensor> {
    use ScalarValue::{Int, Scalar, Vec2};
    Some(match port {
        "pressure" => |i| Scalar(i.pressure),
        "x_tilt" => |i| Scalar(i.x_tilt),
        "y_tilt" => |i| Scalar(i.y_tilt),
        "tilt_magnitude" => |i| Scalar(i.tilt_magnitude),
        "tilt_direction" => |i| Scalar(i.tilt_direction),
        "rotation" => |i| Scalar(i.rotation),
        "tangential_pressure" => |i| Scalar(i.tangential_pressure),
        "speed" => |i| Scalar(i.speed),
        "distance" => |i| Scalar(i.distance),
        "drawing_angle" => |i| Scalar(i.drawing_angle),
        "time" => |i| Scalar(i.time),
        "position" => |i| Vec2(i.pos),
        "motion" => |i| Vec2(i.motion),
        "index" => |i| Int(i.index as i32),
        "fade" => |i| Scalar(i.fade),
        _ => return None,
    })
}

/// An input of a node: its own value, or an output it's wired from (through
/// the change of range Darkly makes when both ends give theirs).
#[derive(Clone, Copy, Debug)]
enum Read {
    Fixed(ScalarValue),
    Wired { slot: usize, ranges: Option<(Range, Range)>, or: ScalarValue },
}

/// A step's input `name`, as `EvalContext::input` finds it.
fn read(graph: &Graph<BrushWireType>, step: &ExecStep, name: &str) -> Read {
    let ports = |id: &NodeId| graph.nodes().get(id).map_or(&[][..], |node| &node.ports);
    let port = ports(&step.node_id).iter().find(|p| p.name == name && p.dir == PortDir::Input);
    let or = port.map_or(ScalarValue::default(), |p| p.value.as_scalar_value());
    match step.input_slots.iter().find(|input| input.port_name == name) {
        None => Read::Fixed(or),
        Some(input) => {
            let from = ports(&input.source.node).iter().find(|p| p.name == input.source.port && p.is_source()).and_then(|p| p.natural_range);
            Read::Wired { slot: input.slot, ranges: from.zip(port.and_then(|p| p.natural_range)), or }
        }
    }
}

impl Read {
    fn value(&self, slots: &Slots) -> ScalarValue {
        match *self {
            Read::Fixed(value) => value,
            Read::Wired { slot, ranges, or } => slots[slot].map_or(or, |value| rescaled(value, ranges)),
        }
    }

    fn number(&self, slots: &Slots) -> f32 {
        self.value(slots).as_f32()
    }

    fn slot(&self) -> Option<usize> {
        match self {
            Read::Fixed(_) => None,
            Read::Wired { slot, .. } => Some(*slot),
        }
    }
}

/// `eval::apply_remap`.
fn rescaled(value: ScalarValue, ranges: Option<(Range, Range)>) -> ScalarValue {
    match (ranges, value) {
        (Some((from, to)), ScalarValue::Scalar(_) | ScalarValue::Int(_) | ScalarValue::Bool(_)) => {
            let across = from.1 - from.0;
            ScalarValue::Scalar(if across == 0.0 { to.0 } else { to.0 + (value.as_f32() - from.0) / across * (to.1 - to.0) })
        }
        _ => value,
    }
}

/// A node of the graph the CPU works out: its inputs, in the order its work
/// takes them, where what it makes goes, and the inputs it hands on as
/// outputs of the same name.
struct Step {
    work: Work,
    reads: Vec<Read>,
    out: Option<usize>,
    hands_on: Vec<(Read, usize)>,
}

/// What a node does with its inputs: the plain sums most brushes are made
/// of here, and anything else by Darkly's own code for it.
enum Work {
    HandOn,
    Add,
    Subtract,
    Multiply,
    Divide,
    Invert,
    Remap,
    Curve(Option<Box<CurveLut>>),
    /// A number for each dab, or for the stroke, from its node's salt.
    Random(u32),
    Darklys(Box<Darklys>),
}

struct Darklys {
    evaluator: Box<dyn BrushNodeEvaluator>,
    node: NodeId,
    salt: u32,
    ports: Vec<Port>,
    lut: Option<CurveLut>,
    inputs: Vec<InputSlot>,
    outputs: Vec<(String, usize)>,
}

/// Whose dab a step is working for: its brush, its stroke's seed, its
/// number along the stroke, and its brush's size as its graph takes it.
struct DabContext<'a> {
    brush: &'a TileBrush,
    seed: u32,
    dab: u32,
    base: f32,
}

impl Step {
    fn new(graph: &Graph<BrushWireType>, step: &ExecStep) -> Option<Step> {
        let ports = graph.nodes().get(&step.node_id).map_or(&[][..], |node| &node.ports);
        let lut = || ports.iter().find_map(|p| match &p.value {
            InputValue::Curve(points) if points.len() >= 2 => Some(CurveLut::from_points(points)),
            _ => None,
        });
        let (work, inputs, out): (Work, &[&str], &str) = match step.type_id.as_str() {
            "user_input" => (Work::HandOn, &[], ""),
            "add" => (Work::Add, &["a", "b"], "result"),
            "subtract" => (Work::Subtract, &["a", "b"], "result"),
            "multiply" => (Work::Multiply, &["a", "b"], "result"),
            "divide" => (Work::Divide, &["a", "b"], "result"),
            "invert" => (Work::Invert, &["input"], "output"),
            "remap" => (Work::Remap, &["input", "in_low", "in_high", "out_low", "out_high", "clamp"], "output"),
            "curve" => (Work::Curve(lut().map(Box::new)), &["input"], "output"),
            "random" => (Work::Random(salt(&step.node_id)), &["mode"], "value"),
            type_id => (Work::Darklys(Box::new(Darklys {
                evaluator: (darkly::brush::registry().get(type_id)?.evaluator)(),
                node: step.node_id.clone(),
                salt: salt(&step.node_id),
                ports: ports.to_vec(),
                lut: lut(),
                inputs: step.input_slots.clone(),
                outputs: step.output_slots.clone(),
            })), &[], ""),
        };
        let slot = |name: &str| step.output_slots.iter().find(|(port, _)| port == name).map(|(_, slot)| *slot);
        let reads = match &work {
            Work::Darklys(node) => node.inputs.iter().map(|input| read(graph, step, &input.port_name)).collect(),
            _ => inputs.iter().map(|name| read(graph, step, name)).collect(),
        };
        let hands_on = ports.iter()
            .filter(|p| p.dir == PortDir::Input && p.source)
            .filter_map(|p| Some((read(graph, step, &p.name), slot(&p.name)?)))
            .collect();
        Some(Step { work, reads, out: slot(out), hands_on })
    }

    /// The slots it reads.
    fn inputs(&self) -> impl Iterator<Item = usize> + '_ {
        self.reads.iter().chain(self.hands_on.iter().map(|(read, _)| read)).filter_map(Read::slot)
    }

    /// The slots it fills.
    fn outputs(&self) -> impl Iterator<Item = usize> + '_ {
        let darklys = match &self.work {
            Work::Darklys(node) => &node.outputs[..],
            _ => &[],
        };
        self.out.into_iter().chain(self.hands_on.iter().map(|(_, slot)| *slot)).chain(darklys.iter().map(|(_, slot)| *slot))
    }

    /// Whether it can come out different for dabs with the same inputs. (Of
    /// Darkly's own, some might: they're all taken to.)
    fn changes_itself(&self) -> bool {
        match &self.work {
            Work::Random(_) => !matches!(self.reads[0], Read::Fixed(mode) if mode.as_f32() as i32 == 1),
            Work::Darklys(_) => true,
            _ => false,
        }
    }

    fn work(&self, slots: &mut Slots, dab: &DabContext) {
        let number = |i: usize| self.reads[i].number(slots);
        let made = match &self.work {
            Work::HandOn => None,
            Work::Add => Some(number(0) + number(1)),
            Work::Subtract => Some(number(0) - number(1)),
            Work::Multiply => Some(number(0) * number(1)),
            Work::Divide => Some(if number(1) == 0.0 { 0.0 } else { number(0) / number(1) }),
            Work::Invert => Some(1.0 - number(0)),
            Work::Remap => {
                let t = (number(0) - number(1)) / (number(2) - number(1)).max(1e-6);
                let t = if number(5) >= 0.5 { t.clamp(0.0, 1.0) } else { t };
                Some(number(3) + t * (number(4) - number(3)))
            }
            Work::Curve(lut) => {
                let t = number(0).clamp(0.0, 1.0);
                Some(lut.as_ref().map_or(t, |lut| lut.evaluate(t)))
            }
            Work::Random(salt) => {
                let once = number(0) as i32 == 1;
                Some(random(dab.seed.wrapping_add(salt.wrapping_mul(SALTED)), if once { 0 } else { dab.dab }))
            }
            Work::Darklys(node) => {
                let values: Vec<Option<ScalarValue>> = self.reads.iter().zip(&node.inputs)
                    .map(|(read, input)| slots[input.slot].map(|_| read.value(slots))).collect();
                let made = node.evaluator.evaluate_cpu(&EvalContext {
                    input_slots: &node.inputs,
                    input_values: &values,
                    port_defs: &node.ports,
                    lut: node.lut.as_ref(),
                    stroke_seed: dab.seed,
                    dab_index: dab.dab,
                    base_size: dab.base,
                    // For terminals, which these aren't.
                    dabs_per_pass: 1.0,
                    dpi: dab.brush.dpi,
                    node_id: &node.node,
                    salt: node.salt,
                });
                for (port, value) in made {
                    if let Some((_, slot)) = node.outputs.iter().find(|(name, _)| name == port) {
                        slots[*slot] = Some(value);
                    }
                }
                None
            }
        };
        if let (Some(value), Some(out)) = (made, self.out) {
            slots[out] = Some(ScalarValue::Scalar(value));
        }
        for (read, slot) in &self.hands_on {
            slots[*slot] = Some(read.value(slots));
        }
    }
}

/// `eval::node_salt`.
fn salt(id: &NodeId) -> u32 {
    use std::hash::{DefaultHasher, Hash, Hasher};
    let mut hasher = DefaultHasher::new();
    id.0.hash(&mut hasher);
    hasher.finish() as u32
}

/// `eval::prng_f32`.
fn random(seed: u32, index: u32) -> f32 {
    let mut h = seed.wrapping_add(index.wrapping_mul(2654435761));
    h ^= h >> 16;
    h = h.wrapping_mul(0x45d9f3b);
    h ^= h >> 16;
    h = h.wrapping_mul(0x45d9f3b);
    h ^= h >> 16;
    (h & 0x00FF_FFFF) as f32 / 0x0100_0000 as f32
}

/// A value a dab's record or a stroke's uniforms hold: the output it is, and
/// what stands for one that holds nothing.
struct Field {
    slot: usize,
    ty: WgslType,
    or: ScalarValue,
}

impl Field {
    /// The field `name`, held in `slot`, or `None` if Darkly's packer for it
    /// writes anything but what's there.
    fn new(slot: usize, name: &str, ty: WgslType, pack: &ValuePacker) -> Option<Field> {
        use ScalarValue::{Bool, Int, Scalar, Vec2, Vec4};
        let packed = |value: Option<ScalarValue>| {
            let mut outputs = SlotOutputs::default();
            outputs.insert(format!("{name}, not"), Scalar(9.0));
            if let Some(value) = value {
                outputs.insert(name.to_string(), value);
            }
            let mut bytes = Vec::new();
            pack(&outputs, &mut bytes);
            bytes
        };
        let floats: Vec<f32> = packed(None).chunks_exact(4).map(|b| f32::from_le_bytes([b[0], b[1], b[2], b[3]])).collect();
        let or = match (ty, &floats[..]) {
            (WgslType::F32, &[x]) => Scalar(x),
            (WgslType::Vec2, &[x, y]) => Vec2([x, y]),
            (WgslType::Vec4, &[x, y, z, w]) => Vec4([x, y, z, w]),
            _ => return None,
        };
        [Scalar(0.37), Int(-3), Bool(true), Vec2([1.5, -2.25]), Vec4([0.1, 0.2, 0.3, 0.4])].into_iter().all(|value| {
            let mut ours = Vec::new();
            write(value, ty, &mut ours);
            ours == packed(Some(value))
        }).then_some(Field { slot, ty, or })
    }

    fn write(&self, slots: &Slots, out: &mut Vec<u8>) {
        write(slots[self.slot].unwrap_or(self.or), self.ty, out);
    }
}

fn write(value: ScalarValue, ty: WgslType, out: &mut Vec<u8>) {
    match ty {
        WgslType::Vec2 => out.extend_from_slice(bytemuck::bytes_of(&value.as_vec2())),
        WgslType::Vec4 => out.extend_from_slice(bytemuck::bytes_of(&value.as_color())),
        _ => out.extend_from_slice(bytemuck::bytes_of(&value.as_f32())),
    }
}

#[cfg(test)]
pub mod tests {
    use darkly::brush::wgsl::{pack_dab_record, pack_uniforms};
    use parry2d::math::Vec2;

    use super::*;
    use crate::journal::brushes::{builtins, BrushGraph};

    /// Every brush there is, by name: Darkly's, the library's and the
    /// journals'.
    pub fn brushes() -> Vec<(String, Arc<BrushGraph>)> {
        let mut all: Vec<_> = builtins().iter().map(|(name, brush)| (name.clone(), brush.clone())).collect();
        for dir in ["webapp/library/brushes", "webapp/journals/showcase/brushes"] {
            for file in std::fs::read_dir(format!("{}/{dir}", env!("CARGO_MANIFEST_DIR"))).unwrap() {
                let path = file.unwrap().path();
                let brush = BrushGraph::parse(&std::fs::read_to_string(&path).unwrap(), "unnamed").unwrap();
                all.push((path.display().to_string(), Arc::new(brush)));
            }
        }
        all
    }

    /// A pen line that curls over itself, presses harder and lighter (past
    /// full, in places), stops now and then, and runs dry.
    fn line(seed: u32) -> Trace {
        let points = (0..900).map(|i| {
            let t = (i - i % 40 / 38) as f32;
            TracePoint {
                at: Vec2::new(150.0 + (90.0 + 0.1 * t) * (t / 61.0).cos() + 0.11 * t, 140.0 + 130.0 * (t / 43.0).sin()),
                pressure: 0.6 + 0.55 * (t / 29.0).sin(),
                strength: 0.9 - 0.0008 * t,
                along: t / 900.0,
                down: 0.5,
            }
        }).collect();
        Trace { seed, colour: [0.7, 0.2, 0.1, 0.9], shift: [0.0; 3], points }
    }

    #[test]
    fn dabs_go_in_the_same_places_the_simple_way() {
        let graph = &builtins()["Ink Pen"];
        let brush = TileBrush::new(&graph.graph_at(1.0), 100.0).unwrap();
        for seed in 0..200 {
            // Strokes that end just where a dab would go, or nearly.
            let turn = Vec2::new((seed as f32 * 0.7).cos(), (seed as f32 * 0.7).sin());
            let points: Vec<TracePoint> = (0..40).map(|i| TracePoint { at: Vec2::splat(300.0) + turn * i as f32 * (1.0 + (seed / 40) as f32), pressure: 0.5, strength: 1.0, along: 0.0, down: 0.0 }).collect();
            let (mut one, mut other) = (Vec::new(), Vec::new());
            brush.place(&points, |info, dab| {
                one.push((info.pos, info.pressure, dab));
                1.0
            });
            brush.place_simply(&points, |at, pressure, dab| {
                other.push((at, pressure, dab));
                1.0
            });
            assert_eq!(one, other, "{seed}");
        }
    }

    #[test]
    fn dabs_come_out_as_darklys_runner_makes_them() {
        let (render, dpi) = ((400, 280), 100.0);
        let (mut tiled, mut left) = (Vec::new(), Vec::new());
        for (name, graph) in brushes() {
            let json = graph.graph_at(1.7);
            let Some(brush) = TileBrush::new(&json, dpi) else {
                left.push(name);
                continue;
            };
            let mut runner = darkly::brush::compile_graph(&serde_json::from_str(&json).unwrap()).unwrap();
            let outputs: Vec<(String, usize)> = runner.plan().steps.iter()
                .flat_map(|s| s.output_slots.iter().map(|(port, slot)| (format!("n{}_{}", s.node_id.0, port), *slot))).collect();
            for (seed, size) in [(7, 5.0), (90210, 71.0)] {
                let stroke = line(seed);
                let (mut slots, mut ours) = (Slots::new(), Vec::new());
                let walked = brush.walk(&stroke, size, render, &mut slots, &mut ours, |_, _| {});

                let base = brush.unit.from_display(size);
                runner.set_base_size(base);
                runner.set_dpi(dpi);
                let [r, g, b, a] = stroke.colour;
                let colour = [r, g, b, a * stroke.points[0].strength];
                let (mut held, mut theirs) = (SlotOutputs::default(), Vec::new());
                brush.place(&stroke.points, |info, dab| {
                    runner.clear_slots();
                    runner.seed_sensors(info, colour, seed, dab);
                    runner.execute_cpu();
                    held = SlotOutputs::default();
                    let slots: Slots = (0..brush.slots).map(|slot| runner.read_slot(slot)).collect();
                    for (name, slot) in &outputs {
                        slots[*slot].inspect(|value| held.insert(name.clone(), *value));
                    }
                    let (at, radius) = (brush.position.value(&slots).as_vec2(), brush.radius(base, brush.scale.number(&slots)));
                    let reach = radius * brush.compiled.brush_extent_factor + brush.compiled.brush_extent_extra_px;
                    if (0..2).all(|i| at[i] + reach > 0.0 && at[i] - reach < [render.0, render.1][i] as f32) {
                        let start = theirs.len();
                        pack_intrinsic_dab_header(&mut theirs, at, reach, radius);
                        pack_dab_record(&brush.compiled, &held, &mut theirs);
                        theirs.resize(start + brush.compiled.dab_record_size, 0);
                        if matches!(brush.law, Law::Warp { .. }) {
                            // (How far each has come is told from the places.)
                            theirs[start + 16..].fill(0);
                        }
                    }
                    radius * 2.0
                });
                assert_eq!(walked.dabs as usize * brush.compiled.dab_record_size, ours.len());
                assert!(walked.dabs > 0, "{name} places none");
                let floats = |bytes: &[u8]| -> Vec<f32> { bytes.chunks_exact(4).map(|b| f32::from_le_bytes([b[0], b[1], b[2], b[3]])).collect() };
                let first = ours.iter().zip(&theirs).position(|(a, b)| a != b).map(|at| at - at % brush.compiled.dab_record_size);
                assert!(ours == theirs, "{name}, {size} px: {} and {} dabs, the first unlike at {first:?}: {:?} and {:?}", ours.len(), theirs.len(),
                    first.map(|at| floats(&ours[at..at + brush.compiled.dab_record_size])), first.map(|at| floats(&theirs[at..at + brush.compiled.dab_record_size])));
                let mut uniforms = Vec::new();
                pack_uniforms(&brush.compiled, &held, &mut uniforms);
                assert_eq!(walked.uniforms, uniforms, "{name}");
            }
            tiled.push(name);
        }
        println!("{} drawn in tiles; left: {left:#?}", tiled.len());
        assert!(tiled.len() > 60 && left.len() < 40, "{} drawn in tiles, {} left", tiled.len(), left.len());
    }
}
