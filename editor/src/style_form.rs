//! What the style editor sets: every setting of a text style file, grouped
//! as the web editor's style form groups them
//! (`webapp/frontend/src/app/journal/style-builder.ts`), and the file it's
//! kept as, written as that form writes it, so the two editors don't
//! rewrite each other's files. Keys the form doesn't know are kept.

use serde_json::{json, Map, Value};

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Kind {
    /// A number on a slider.
    Range,
    Choice,
    /// A colour, or a gradient as data.
    Colour,
    Switch,
    /// One number for both ways, or `[across, down]`.
    Pair,
    /// Lines under or through text.
    Rule,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Choices {
    List(&'static [&'static str]),
    /// The brushes', from the engine.
    Brushes,
    Glyphsets,
}

/// How the preview writes: as write_block does, or typeset as a layout
/// does. Each setting shows in one or the other.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum PreviewAs {
    Block,
    Typeset,
}

/// One setting, as the form shows it.
#[derive(Clone, Copy, Debug)]
pub struct Field {
    pub key: &'static str,
    pub label: &'static str,
    /// What it does, as a tooltip says.
    pub title: &'static str,
    pub kind: Kind,
    pub min: f64,
    pub max: f64,
    pub step: f64,
    /// A slider's value is a whole number.
    pub whole: bool,
    pub choices: Option<Choices>,
    /// What it comes to unset, for a setting that can be.
    pub unset: Option<&'static str>,
    /// Unset is kept as false, not null (`split_words`, `break_words`).
    pub unset_false: bool,
    /// What's only of use with this set.
    pub needs: Option<&'static str>,
    /// The preview that shows it, if only one does.
    pub preview: Option<PreviewAs>,
}

impl Field {
    const fn new(key: &'static str, label: &'static str, title: &'static str, kind: Kind) -> Field {
        Field { key, label, title, kind, min: 0.0, max: 1.0, step: 0.01, whole: false, choices: None, unset: None, unset_false: false, needs: None, preview: None }
    }
    const fn range(key: &'static str, label: &'static str, title: &'static str, min: f64, max: f64, step: f64) -> Field {
        Field { min, max, step, ..Field::new(key, label, title, Kind::Range) }
    }
    const fn choice(key: &'static str, label: &'static str, title: &'static str, choices: Choices) -> Field {
        Field { choices: Some(choices), ..Field::new(key, label, title, Kind::Choice) }
    }
    const fn whole(self) -> Field {
        Field { whole: true, ..self }
    }
    const fn unset(self, unset: &'static str) -> Field {
        Field { unset: Some(unset), ..self }
    }
    const fn unset_false(self) -> Field {
        Field { unset_false: true, ..self }
    }
    const fn needs(self, needs: &'static str) -> Field {
        Field { needs: Some(needs), ..self }
    }
    const fn shows_in(self, preview: PreviewAs) -> Field {
        Field { preview: Some(preview), ..self }
    }
}

pub struct Group {
    pub label: &'static str,
    pub fields: &'static [Field],
}

use PreviewAs::{Block, Typeset};

const INK: &[Field] = &[
    Field::new("color", "Colour", "The ink, a colour or a gradient: an option of the style, so journals can change it", Kind::Colour),
    Field::choice("brush", "Brush", "Which Darkly brush draws (its texture shows in a Darkly render)", Choices::Brushes),
    Field::range("brush_size", "Brush size", "How wide its marks are, in canvas units", 0.2, 8.0, 0.1),
    Field::range("min_pressure", "Min pressure", "The least pressure along a stroke", 0.0, 1.0, 0.01),
    Field::range("max_pressure", "Max pressure", "The most pressure along a stroke", 0.0, 1.0, 0.01),
    Field::choice("pressure_profile", "Pressure profile", "How pressure runs along each stroke", Choices::List(&["ramp", "taper", "constant", "pointed"])),
    Field::range("pressure_wander", "Pressure wander", "How far pressure wanders either way, as a fraction of it (Darkly)", 0.0, 0.95, 0.01),
    Field::range("pressure_wander_length", "Wander length", "About how far along a stroke pressure takes to rise and fall, in canvas units (Darkly)", 1.0, 60.0, 0.5),
    Field::range("pool", "Ink pooling", "How much heavier strokes are at the bottom of each path (Darkly)", 0.0, 2.0, 0.05),
    Field::range("pool_depth", "Pool depth", "How far up each path ink pools, as a fraction of its height (Darkly)", 0.05, 1.0, 0.05),
    Field::range("color_jitter", "Colour jitter", "How far each stroke's lightness strays from the colour", 0.0, 0.3, 0.005),
    Field::range("ink_load", "Ink load", "How far the pen runs dry before it's dipped again: its strokes this much lighter and thinner at the end of a run", 0.0, 0.95, 0.01),
    Field::range("redip_every", "Re-dip every", "How long a run of ink is: glyphs, or path length in canvas units", 1.0, 4000.0, 1.0).needs("ink_load"),
    Field::choice("redip_by", "Re-dip by", "What a run of ink is measured in", Choices::List(&["glyphs", "length"])).needs("ink_load"),
];

const HAND: &[Field] = &[
    Field::range("passes", "Passes", "How many times each stroke is drawn over", 1.0, 8.0, 1.0).whole(),
    Field::range("pass_end_jitter", "Pass end jitter", "How far each pass's ends stray, in canvas units", 0.0, 4.0, 0.05),
    Field::range("stroke_point_jitter", "Stroke point jitter", "How far every point of every pass strays, in canvas units", 0.0, 4.0, 0.05),
    Field::range("stroke_warp", "Stroke warp", "How far strokes bend with a smooth tremor, either way, in canvas units", 0.0, 6.0, 0.05),
    Field::range("stroke_warp_length", "Warp length", "About how far along a stroke the tremor takes to bend one way and back, in canvas units", 1.0, 200.0, 0.5).needs("stroke_warp"),
    Field { min: 0.0, max: 0.2, step: 0.005, ..Field::new("glyph_position_jitter", "Glyph position jitter", "How far each glyph strays, across and down, in glyph scales, so it follows the size", Kind::Pair) },
    Field::range("glyph_rotation_jitter", "Glyph rotation jitter", "How far each glyph turns, in radians", 0.0, 0.3, 0.005),
    Field::range("glyph_scale_jitter", "Glyph scale jitter", "How much each glyph's size changes, as a fraction", 0.0, 0.3, 0.005),
    Field::range("baseline_wander", "Baseline wander", "How far lines wander up and down, in glyph scales, so it follows the size (write_line and write_block)", 0.0, 0.5, 0.01).shows_in(Block),
];

const TYPE: &[Field] = &[
    Field::choice("glyphset", "Glyphset", "The glyphs text is set in", Choices::Glyphsets),
    Field::range("size", "Size", "The glyph scale: an option of the style, so journals can change it", 6.0, 120.0, 1.0),
    Field::range("glyph_scale_factor", "Scale factor", "Times the size", 0.2, 3.0, 0.05),
    Field::range("glyph_tracking", "Tracking", "Extra room after each glyph, in glyph scales", -0.3, 1.0, 0.01),
    Field::range("glyph_outline_gap", "Outline gap", "Room between glyphs' outlines, in glyph scales", 0.0, 1.0, 0.01).unset("the glyphset's"),
    Field::range("space_width", "Space width", "A space's width, in glyph scales", 0.05, 2.0, 0.01).unset("the glyphset's"),
    Field::new("italic", "Italic", "Leans the glyphs 0.25 radians", Kind::Switch),
    Field::range("skew", "Skew", "How far the glyphs lean, tops forward, in radians, in place of Italic", -1.2, 1.2, 0.01).unset("the glyphset's"),
    Field::new("joined", "Joined", "Whether a cursive glyphset's words are written joined up", Kind::Switch).unset("the glyphset's"),
    Field::new("underline", "Underline", "Lines under the text, where it's typeset", Kind::Rule).shows_in(Typeset),
    Field::new("strike", "Strike", "Lines through the text, or a scribble, loops or a blot over it, where it's typeset", Kind::Rule).shows_in(Typeset),
];

const PARAGRAPH: &[Field] = &[
    Field::range("line_height", "Line height", "How far apart lines are, in glyph scales. Unset, text boxes and write_inside_path space lines by their ink, and other text 1.25 apart", 0.8, 3.0, 0.05).unset("the call's"),
    Field::range("paragraph_gap", "Paragraph gap", "Extra room between paragraphs, in lines, where text is typeset", 0.0, 3.0, 0.05).shows_in(Typeset),
    Field::range("indent", "Indent", "How much further in a paragraph's first line starts, in glyph scales, where text is typeset", 0.0, 6.0, 0.1).shows_in(Typeset),
    Field::choice("align", "Align", "Where each line's glyphs go along it", Choices::List(&["left", "center", "right", "justify"])),
    Field::choice("valign", "Vertical align", "Where text sits down a text box or a typeset slot", Choices::List(&["top", "center", "bottom"])).shows_in(Typeset),
    Field::new("fit", "Fit", "Shrinks the text until all of it fits its slot, where it's typeset or in write_inside_path", Kind::Switch).shows_in(Typeset),
    Field::choice("layout", "Layout", "How glyphs are placed: glyph by glyph, or words kept whole, wrapping at spaces", Choices::List(&["flat", "words"])).unset("the call's"),
    Field::range("angle", "Angle", "In a text box, which way its lines run; along a path, the angle every glyph is held at, in radians (not shown here)", -3.14, 3.14, 0.01).unset("none"),
    Field::range("split_words", "Split words", "With the words layout, breaks words round what's avoided: the fewest glyphs a piece may have (not shown here, with nothing to avoid)", 1.0, 8.0, 1.0).whole().unset("off").unset_false(),
    Field::range("split_padding", "Split padding", "How much further split words' pieces keep from what's avoided, in glyph scales (not shown here)", 0.0, 3.0, 0.05).needs("split_words"),
    Field::range("break_words", "Break words", "With the words layout, cuts a word that doesn't fit at the end of a line: the fewest glyphs a piece may have", 1.0, 8.0, 1.0).whole().unset("off").unset_false(),
    Field::range("clearance", "Clearance", "How far glyphs keep from what they avoid, in canvas units (not shown here)", 0.0, 30.0, 0.5),
    Field::range("line_start_jitter", "Line start jitter", "How much further each line starts, at most, in canvas units", 0.0, 40.0, 0.5),
    Field::range("line_gap_jitter", "Line gap jitter", "How much each line's distance from the last varies, in canvas units", 0.0, 20.0, 0.25),
    Field::range("overhang", "Overhang", "How far a text box's glyphs may reach past its edge, in canvas units (not shown here)", 0.0, 20.0, 0.25),
];

pub const GROUPS: &[Group] = &[
    Group { label: "Ink", fields: INK },
    Group { label: "Hand", fields: HAND },
    Group { label: "Type", fields: TYPE },
    Group { label: "Paragraph", fields: PARAGRAPH },
];

/// What a strike can be: lines through the text, or what hides it.
pub const STRIKE_KINDS: &[&str] = &["lines", "scribble", "loops", "blot"];

/// How many lines a rule has, as a setting.
pub const RULE_COUNT: Field = Field::range("count", "Lines", "How many lines", 0.0, 20.0, 1.0).whole();
/// A rule's own spacing, as a setting.
pub const RULE_SPACING: Field = Field::range("spacing", "Spacing", "How far apart the lines are, in glyph scales", 0.0, 2.0, 0.01).unset("the pen's");
/// A strike's kind, as a setting.
pub const RULE_KIND: Field = Field::choice("kind", "Kind", "Lines through the text, or what hides it: a zigzag, loops or a blot of ink", Choices::List(STRIKE_KINDS));

/// The setting `key` of the form.
pub fn field(key: &str) -> Option<&'static Field> {
    GROUPS.iter().flat_map(|g| g.fields.iter()).find(|f| f.key == key)
}

/// What a rule's lines can draw differently: a style's settings.
pub fn style_fields() -> impl Iterator<Item = Field> {
    INK.iter().chain(HAND).map(|f| Field { preview: None, ..*f })
}

/// What a span can change: a style's settings and a type's (its glyph
/// scale as itself, which a file calls size), none of them unset.
pub fn span_fields() -> impl Iterator<Item = Field> {
    let ty = TYPE.iter().map(|f| if f.key == "size" { Field { key: "glyph_scale", title: "The glyph scale, in place of the text's", ..*f } } else { *f });
    INK.iter().copied().chain(HAND.iter().copied()).chain(ty).map(|f| Field { unset: None, unset_false: false, preview: None, ..f })
}

/// Whether a span's setting is a type's, not a style's.
pub fn is_type_setting(key: &str) -> bool {
    key == "glyph_scale" || TYPE.iter().any(|f| f.key == key && f.key != "size")
}

/// A style file's keys in the order a file lists them.
pub const ORDER: &[&str] = &[
    "description", "color", "brush", "brush_size", "min_pressure", "max_pressure", "pressure_profile", "pressure_wander", "pressure_wander_length", "pool", "pool_depth",
    "color_jitter", "ink_load", "redip_every", "redip_by", "passes", "pass_end_jitter", "stroke_point_jitter", "stroke_warp", "stroke_warp_length", "glyph_position_jitter",
    "glyph_rotation_jitter", "glyph_scale_jitter", "baseline_wander", "glyphset", "size", "glyph_scale_factor", "glyph_tracking", "glyph_outline_gap", "space_width", "italic",
    "skew", "joined", "underline", "strike", "line_height", "paragraph_gap", "indent", "align", "valign", "fit", "layout", "angle", "split_words", "split_padding",
    "break_words", "clearance", "line_start_jitter", "line_gap_jitter", "overhang", "spans", "example",
];

/// What a file always says, however it was made: what the style is, at a glance.
const ALWAYS_WRITTEN: &[&str] = &["color", "brush", "brush_size", "glyphset", "size"];

/// What setting `key` is when a file leaves it out: the engine's default,
/// or for the glyphset and size, which it has none of, what the form starts
/// them at. Null for what's unset.
pub fn left_out(key: &str) -> Value {
    match key {
        "description" | "example" => json!(""),
        "color" => json!("black"),
        "brush" => json!("Ink Pen"),
        "brush_size" => json!(1.2),
        "min_pressure" => json!(0.3),
        "max_pressure" => json!(0.7),
        "pressure_profile" => json!("ramp"),
        "pressure_wander_length" => json!(12),
        "pool_depth" => json!(0.3),
        "redip_every" => json!(40),
        "redip_by" => json!("glyphs"),
        "passes" => json!(1),
        "stroke_warp_length" => json!(20),
        "glyphset" => json!("plain"),
        "size" => json!(26),
        "glyph_scale_factor" => json!(1),
        "italic" | "underline" | "strike" | "fit" | "split_words" | "break_words" => json!(false),
        "paragraph_gap" => json!(0.5),
        "align" => json!("left"),
        "valign" => json!("top"),
        "clearance" => json!(3),
        "spans" => json!({}),
        "glyph_outline_gap" | "space_width" | "skew" | "joined" | "line_height" | "layout" | "angle" => Value::Null,
        "pressure_wander" | "pool" | "color_jitter" | "ink_load" | "pass_end_jitter" | "stroke_point_jitter" | "stroke_warp" | "glyph_position_jitter"
        | "glyph_rotation_jitter" | "glyph_scale_jitter" | "baseline_wander" | "glyph_tracking" | "indent" | "split_padding" | "line_start_jitter" | "line_gap_jitter"
        | "overhang" => json!(0),
        _ => Value::Null,
    }
}

/// A new style's settings: a hand a little unsteady, as plain_hand writes.
pub fn default_style() -> Map<String, Value> {
    let mut s = Map::new();
    for (key, value) in [
        ("description", json!("how a kind of text looks.")),
        ("color", json!("#2b1d12")),
        ("brush_size", json!(1.4)),
        ("min_pressure", json!(0.4)),
        ("max_pressure", json!(0.8)),
        ("glyph_position_jitter", json!(0.02)),
        ("glyph_rotation_jitter", json!(0.03)),
        ("baseline_wander", json!(0.08)),
        ("line_height", json!(1.4)),
    ] {
        s.insert(key.to_string(), value);
    }
    s
}

/// Setting `key` of `s`: the file's, or as if it were left out.
pub fn value(s: &Map<String, Value>, key: &str) -> Value {
    s.get(key).cloned().unwrap_or_else(|| left_out(key))
}

/// Whether two settings are the same, numbers by their value.
pub fn same(a: &Value, b: &Value) -> bool {
    match (a.as_f64(), b.as_f64()) {
        (Some(x), Some(y)) => x == y,
        _ => a == b,
    }
}

/// `n` to four places, as a file writes it: whole numbers without a point.
pub fn num(n: f64) -> Value {
    let n = (n * 10000.0).round() / 10000.0;
    if n.fract() == 0.0 && n.abs() < 1e15 { json!(n as i64) } else { json!(n) }
}

/// Whether a setting is as good as off (as JavaScript tells).
fn falsy(v: &Value) -> bool {
    match v {
        Value::Null => true,
        Value::Bool(b) => !b,
        Value::Number(n) => n.as_f64() == Some(0.0),
        Value::String(s) => s.is_empty(),
        _ => false,
    }
}

/// Setting `key` as a file writes it; none if it's not to be.
fn as_written(key: &str, s: &Map<String, Value>) -> Option<Value> {
    let v = value(s, key);
    if key == "spans" {
        return v.as_object().filter(|spans| !spans.is_empty()).map(|_| v.clone());
    }
    // Of no use unless words are split, as the engine says if it's given.
    if key == "split_padding" && falsy(&value(s, "split_words")) {
        return None;
    }
    // Of no use without what they go with.
    if matches!(key, "redip_every" | "redip_by") && falsy(&value(s, "ink_load")) {
        return None;
    }
    if key == "stroke_warp_length" && falsy(&value(s, "stroke_warp")) {
        return None;
    }
    match &v {
        Value::Array(pair) if pair.len() == 2 && pair.iter().all(Value::is_number) => {
            let (across, down) = (num(pair[0].as_f64().unwrap_or(0.0)), num(pair[1].as_f64().unwrap_or(0.0)));
            Some(if same(&across, &down) { across } else { json!([across, down]) })
        }
        Value::Number(n) => {
            let n = n.as_f64().unwrap_or(0.0);
            Some(if field(key).is_some_and(|f| f.whole) { num(n.round()) } else { num(n) })
        }
        _ => Some(v),
    }
}

/// The style file settings `s` make: what's as if left out isn't written,
/// and keys the form doesn't know follow the rest.
pub fn style_file(s: &Map<String, Value>) -> String {
    let mut out: Vec<(String, Value)> = Vec::new();
    for key in ORDER {
        let Some(value) = as_written(key, s) else { continue };
        if same(&value, &left_out(key)) && !ALWAYS_WRITTEN.contains(key) {
            continue;
        }
        out.push((key.to_string(), value));
    }
    for (key, value) in s {
        if !ORDER.contains(&key.as_str()) {
            out.push((key.clone(), value.clone()));
        }
    }
    if out.is_empty() {
        return "{}\n".to_string();
    }
    let lines: Vec<String> = out
        .iter()
        .map(|(key, value)| {
            let value = serde_json::to_string_pretty(value).unwrap_or_else(|_| "null".into()).replace('\n', "\n  ");
            format!("  {}: {}", serde_json::to_string(key).unwrap_or_default(), value)
        })
        .collect();
    format!("{{\n{}\n}}\n", lines.join(",\n"))
}

/// What setting `field` should be if `given` isn't that.
fn misfit(field: &Field, given: &Value) -> Option<String> {
    let number = given.is_number();
    let ok = match field.kind {
        Kind::Colour => given.is_string() || given.get("colors").is_some_and(Value::is_array),
        Kind::Choice => given.is_string(),
        Kind::Switch => given.is_boolean(),
        Kind::Pair => number || given.as_array().is_some_and(|a| a.len() == 2 && a.iter().all(Value::is_number)),
        Kind::Rule => {
            number || given.is_boolean() || given.is_object() || (field.key == "strike" && given.as_str().is_some_and(|s| STRIKE_KINDS.contains(&s)))
        }
        Kind::Range => number || (field.unset_false && given.is_boolean()),
    };
    if ok {
        return None;
    }
    Some(match field.kind {
        Kind::Colour => "a colour or a gradient".into(),
        Kind::Choice => "a string".into(),
        Kind::Switch => "true or false".into(),
        Kind::Pair => "a number or [across, down]".into(),
        Kind::Rule if field.key == "strike" => format!("true, false, a number of lines, a kind of strike ({}) or {{ count, spacing, style, kind }}", STRIKE_KINDS.join(", ")),
        Kind::Rule => "true, false, a number of lines or { count, spacing, style }".into(),
        Kind::Range => "a number".into(),
    })
}

/// The settings in style file `text`, or what's wrong with it.
pub fn read_style(text: &str) -> Result<Map<String, Value>, String> {
    let value: Value = serde_json::from_str(text).map_err(|e| format!("It isn't JSON: {}", e))?;
    let Value::Object(map) = value else { return Err("It should be a JSON object.".into()) };
    for (key, given) in &map {
        let wanted = match field(key) {
            Some(field) => misfit(field, given),
            None if key == "spans" => (!given.is_object()).then(|| "an object of span names".to_string()),
            None if key == "description" || key == "example" => (!given.is_string()).then(|| "a string".to_string()),
            None => None,
        };
        if let Some(wanted) = wanted {
            return Err(format!("Its '{}' should be {}.", key, wanted));
        }
    }
    Ok(map)
}

/// Settings `s` with `key` set to `value`, what goes with it keeping up.
pub fn with_setting(s: &Map<String, Value>, key: &str, v: Value) -> Map<String, Value> {
    let mut next = s.clone();
    let n = v.as_f64();
    next.insert(key.to_string(), v.clone());
    // min_pressure and max_pressure keep in order, the other giving way.
    if key == "min_pressure" && n.is_some_and(|n| n > value(s, "max_pressure").as_f64().unwrap_or(1.0)) {
        next.insert("max_pressure".into(), v.clone());
    }
    if key == "max_pressure" && n.is_some_and(|n| n < value(s, "min_pressure").as_f64().unwrap_or(0.0)) {
        next.insert("min_pressure".into(), v.clone());
    }
    // Italic is a skew: the last one set says.
    if key == "italic" && v == Value::Bool(true) {
        next.insert("skew".into(), Value::Null);
    }
    if key == "skew" && !v.is_null() {
        next.insert("italic".into(), Value::Bool(false));
    }
    next
}

/// A slider's number: on, for what's on or off, being 2.
pub fn number_of(v: &Value) -> Option<f64> {
    match v {
        Value::Number(n) => n.as_f64(),
        Value::Bool(true) => Some(2.0),
        _ => None,
    }
}

/// A setting of one number or two, as two.
pub fn pair_of(v: &Value) -> [f64; 2] {
    match v {
        Value::Array(a) => [a.first().and_then(Value::as_f64).unwrap_or(0.0), a.get(1).and_then(Value::as_f64).unwrap_or(0.0)],
        _ => {
            let n = v.as_f64().unwrap_or(0.0);
            [n, n]
        }
    }
}

/// Lines under or through text, each part of them apart; a strike's kind too.
#[derive(Clone, Debug, PartialEq)]
pub struct Rule {
    pub count: i64,
    pub spacing: Option<f64>,
    pub style: Map<String, Value>,
    pub kind: String,
}

pub fn read_rule(v: &Value) -> Rule {
    let lines = |count| Rule { count, spacing: None, style: Map::new(), kind: "lines".into() };
    match v {
        Value::Number(n) => lines(n.as_f64().unwrap_or(0.0) as i64),
        Value::String(kind) => Rule { kind: kind.clone(), ..lines(1) },
        Value::Object(o) => Rule {
            count: o.get("count").and_then(Value::as_f64).map_or(1, |n| n as i64),
            spacing: o.get("spacing").and_then(Value::as_f64),
            style: o.get("style").and_then(Value::as_object).cloned().unwrap_or_default(),
            kind: o.get("kind").and_then(Value::as_str).unwrap_or("lines").to_string(),
        },
        Value::Bool(true) => lines(1),
        _ => lines(0),
    }
}

/// Lines as a file holds them, as briefly as it can.
pub fn rule_value(rule: &Rule) -> Value {
    if rule.count == 0 {
        return json!(false);
    }
    let styled = !rule.style.is_empty();
    let kinded = rule.kind != "lines";
    if rule.spacing.is_none() && !styled {
        return if !kinded {
            json!(rule.count)
        } else if rule.count == 1 {
            json!(rule.kind)
        } else {
            json!({ "count": rule.count, "kind": rule.kind })
        };
    }
    let mut o = Map::new();
    o.insert("count".into(), json!(rule.count));
    if let Some(spacing) = rule.spacing {
        o.insert("spacing".into(), num(spacing));
    }
    if styled {
        o.insert("style".into(), Value::Object(rule.style.clone()));
    }
    if kinded {
        o.insert("kind".into(), json!(rule.kind));
    }
    Value::Object(o)
}

/// What a setting starts at, when something sets it that didn't.
pub fn starting_value(field: &Field) -> Value {
    if field.key == "glyph_scale" {
        return json!(26);
    }
    let start = {
        let defaults = default_style();
        value(&defaults, field.key)
    };
    match field.kind {
        Kind::Switch => json!(true),
        Kind::Rule => json!(1),
        Kind::Range if start.is_null() => num(field.min.max(0.0)),
        _ => start,
    }
}

/// What a span can't be called: a setting's name, which `[text]{name}`
/// would take as the setting.
pub fn span_name_problem(name: &str, taken: &[String]) -> Option<String> {
    if name.is_empty() {
        return None;
    }
    let mut chars = name.chars();
    let good = chars.next().is_some_and(|c| c.is_ascii_alphabetic() || c == '_') && chars.all(|c| c.is_ascii_alphanumeric() || c == '_');
    if !good {
        return Some("A span's name is letters, digits and _.".into());
    }
    if field(name).is_some() || name == "glyph_scale" {
        return Some(format!("'{}' is a setting's name.", name));
    }
    if taken.iter().any(|t| t == name) {
        return Some(format!("There's a '{}' already.", name));
    }
    None
}

/// A name for a copy of style `name`, one that isn't `taken`: NAME_copy,
/// then NAME_copy_2 and on.
pub fn copy_name(name: &str, taken: impl Fn(&str) -> bool) -> String {
    let mut copy = format!("{}_copy", name);
    let mut n = 2;
    while taken(&copy) {
        copy = format!("{}_copy_{}", name, n);
        n += 1;
    }
    copy
}

/// A span's settings together: its style's and its type's.
pub fn span_values(s: &Map<String, Value>, name: &str) -> Map<String, Value> {
    let mut values = Map::new();
    let span = s.get("spans").and_then(|spans| spans.get(name));
    for part in ["style", "type"] {
        if let Some(o) = span.and_then(|span| span.get(part)).and_then(Value::as_object) {
            values.extend(o.clone());
        }
    }
    values
}

/// Settings `s` with span `name`'s settings `values`, parted into its
/// style's and its type's.
pub fn with_span(s: &Map<String, Value>, name: &str, values: Map<String, Value>) -> Map<String, Value> {
    let (mut style, mut ty) = (Map::new(), Map::new());
    for (key, v) in values {
        if is_type_setting(&key) { ty.insert(key, v) } else { style.insert(key, v) };
    }
    let mut span = Map::new();
    if !style.is_empty() {
        span.insert("style".into(), Value::Object(style));
    }
    if !ty.is_empty() {
        span.insert("type".into(), Value::Object(ty));
    }
    let mut spans = value(s, "spans").as_object().cloned().unwrap_or_default();
    spans.insert(name.to_string(), Value::Object(span));
    let mut next = s.clone();
    next.insert("spans".into(), Value::Object(spans));
    next
}

/// Settings `s` without span `name`.
pub fn without_span(s: &Map<String, Value>, name: &str) -> Map<String, Value> {
    let mut spans = value(s, "spans").as_object().cloned().unwrap_or_default();
    spans.remove(name);
    let mut next = s.clone();
    next.insert("spans".into(), Value::Object(spans));
    next
}

/// `text` as a rhai string literal.
pub fn rhai_string(text: &str) -> String {
    let mut out = String::from('"');
    for ch in text.chars() {
        match ch {
            '\\' => out.push_str("\\\\"),
            '"' => out.push_str("\\\""),
            '\n' => out.push_str("\\n"),
            '\t' => out.push_str("\\t"),
            '\r' => out.push_str("\\r"),
            c if (c as u32) < 0x20 || c as u32 == 0x7f => out.push_str(&format!("\\u{:04x}", c as u32)),
            c => out.push(c),
        }
    }
    out.push('"');
    out
}

/// A number as a rhai float literal.
pub fn rhai_float(n: f64) -> String {
    let s = format!("{}", n);
    if s.contains(['.', 'e', 'E']) { s } else { format!("{}.0", s) }
}

/// Marks to preview, with the lorem ipsum, how typeset text changes as they do.
const MARKED: &str = "Lorem ipsum *dolor sit amet*, consectetur **adipiscing** elit, sed do ~~eiusmod~~ tempor.";

fn preview_text(s: &Map<String, Value>, preview: PreviewAs) -> String {
    let example = value(s, "example");
    let example = example.as_str().unwrap_or("");
    if !example.trim().is_empty() {
        return rhai_string(example);
    }
    if preview == Block {
        return "content(\"lorem\")".into();
    }
    let mut marked = vec![MARKED.to_string()];
    if let Some(spans) = value(s, "spans").as_object() {
        marked.extend(spans.keys().filter(|n| !["em", "strong", "struck"].contains(&n.as_str())).map(|n| format!("[incididunt ut labore]{{{}}}", n)));
    }
    // The marked line first: a paragraph that doesn't fit after the lorem
    // ipsum goes over to a page the preview doesn't show.
    format!("{} + \"\\n\\n\" + content(\"lorem\")", rhai_string(&marked.join(" ")))
}

/// An entry that writes with style `name` (settings `s`) in a block
/// `width` wide: as write_block does, or typeset, its text as markdown, as
/// layouts do. As the web editor previews a style, but for the marked-up
/// line that shows the spans, which typeset comes first.
pub fn preview_script(name: &str, s: &Map<String, Value>, width: f64, preview: PreviewAs) -> String {
    let text = preview_text(s, preview);
    match preview {
        Typeset => format!(
            "let pages = new_layout(\"style\", |n, info| column([flow(\"text\", #{{ flex: #{{ grow: 1 }} }})], #{{ flex: #{{ padding: [40, 40, 40, 40] }} }})).typeset(#{{\n  width: {},\n  height: {},\n  flows: #{{ text: markdown({}) }},\n  roles: #{{ text: text_style({}) }},\n}});\njournal_entry.add(pages[0]);\n",
            rhai_float(width),
            rhai_float(width * 0.75),
            text,
            rhai_string(name)
        ),
        Block => format!(
            "let settings = text_style({});\nlet size = settings.type.glyph_scale ?? 30.0;\nlet page = new_page();\npage.add(write_block({}, vec2(size, size * 2), {} - size * 2, settings).canvas);\njournal_entry.add(page);\n",
            rhai_string(name),
            text,
            rhai_float(width)
        ),
    }
}

/// A number as the form shows it: to four places, without trailing noughts.
pub fn shown(n: f64) -> String {
    let s = format!("{:.4}", (n * 10000.0).round() / 10000.0);
    let s = s.trim_end_matches('0').trim_end_matches('.');
    if s == "-0" { "0".into() } else { s.to_string() }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn library(name: &str) -> String {
        std::fs::read_to_string(format!("{}/../webapp/library/styles/{}.json", env!("CARGO_MANIFEST_DIR"), name)).unwrap()
    }

    #[test]
    fn library_styles_are_written_back_as_they_are() {
        for name in ["plain_hand", "old_hand", "fine_glyphs", "heavy_glyphs", "copper_heading"] {
            let text = library(name);
            let s = read_style(&text).unwrap_or_else(|e| panic!("{}: {}", name, e));
            assert_eq!(style_file(&s), text, "{} isn't written back as it is", name);
        }
    }

    #[test]
    fn the_form_covers_every_key_a_style_file_can_have() {
        let engine_keys = [
            "description", "example", "size", "glyphset", "spans", "color", "brush", "brush_size", "min_pressure", "max_pressure", "pressure_profile", "pressure_wander",
            "pressure_wander_length", "pool", "pool_depth", "color_jitter", "ink_load", "redip_every", "redip_by", "passes", "pass_end_jitter", "stroke_point_jitter",
            "stroke_warp", "stroke_warp_length", "glyph_position_jitter", "glyph_rotation_jitter", "glyph_scale_jitter", "baseline_wander", "glyph_scale_factor",
            "glyph_outline_gap", "glyph_tracking", "space_width", "skew", "italic", "joined", "underline", "strike", "line_height", "paragraph_gap", "indent", "align",
            "valign", "fit", "layout", "angle", "split_words", "split_padding", "break_words", "clearance", "line_gap_jitter", "line_start_jitter", "overhang",
        ];
        for key in engine_keys {
            assert!(ORDER.contains(&key), "the form has no '{}'", key);
        }
        for key in ORDER {
            assert!(field(key).is_some() || ["description", "example", "spans"].contains(key), "'{}' has no field", key);
        }
    }

    #[test]
    fn settings_are_written_as_the_web_form_writes_them() {
        let s = default_style();
        let text = style_file(&s);
        assert!(text.starts_with("{\n  \"description\": \"how a kind of text looks.\",\n  \"color\": \"#2b1d12\",\n  \"brush\": \"Ink Pen\",\n  \"brush_size\": 1.4,"), "{}", text);
        assert!(text.contains("\"size\": 26,") && text.ends_with("\"line_height\": 1.4\n}\n"), "{}", text);
        // Of no use without ink load; a pair the same both ways is one number.
        let s = with_setting(&s, "redip_every", json!(80));
        let s = with_setting(&s, "glyph_position_jitter", json!([0.05, 0.05]));
        let text = style_file(&s);
        assert!(!text.contains("redip_every") && text.contains("\"glyph_position_jitter\": 0.05,"), "{}", text);
        let s = with_setting(&s, "glyph_position_jitter", json!([0.05, 0.1]));
        assert!(style_file(&s).contains("\"glyph_position_jitter\": [\n    0.05,\n    0.1\n  ],"));
        // Unknown keys are kept, after the rest.
        let mut s = read_style("{ \"size\": 20, \"inputs\": { \"grain\": 0.5 } }").unwrap();
        s = with_setting(&s, "size", json!(21.00001));
        assert_eq!(style_file(&s), "{\n  \"color\": \"black\",\n  \"brush\": \"Ink Pen\",\n  \"brush_size\": 1.2,\n  \"glyphset\": \"plain\",\n  \"size\": 21,\n  \"inputs\": {\n    \"grain\": 0.5\n  }\n}\n");
    }

    #[test]
    fn settings_keep_up_with_each_other() {
        let s = with_setting(&default_style(), "min_pressure", json!(0.9));
        assert_eq!(value(&s, "max_pressure"), json!(0.9));
        let s = with_setting(&s, "skew", json!(0.3));
        assert_eq!(value(&s, "italic"), json!(false));
        let s = with_setting(&s, "italic", json!(true));
        assert!(value(&s, "skew").is_null());
    }

    #[test]
    fn rules_are_read_and_written_briefly() {
        assert_eq!(rule_value(&read_rule(&json!(true))), json!(1));
        assert_eq!(rule_value(&read_rule(&json!("scribble"))), json!("scribble"));
        let mut rule = read_rule(&json!(2));
        rule.kind = "loops".into();
        assert_eq!(rule_value(&rule), json!({ "count": 2, "kind": "loops" }));
        rule.spacing = Some(0.3);
        assert_eq!(rule_value(&rule), json!({ "count": 2, "spacing": 0.3, "kind": "loops" }));
        rule.count = 0;
        assert_eq!(rule_value(&rule), json!(false));
    }

    #[test]
    fn spans_part_their_settings() {
        let s = with_span(&Map::new(), "em", serde_json::from_value(json!({ "color": "red", "italic": true })).unwrap());
        assert_eq!(s["spans"], json!({ "em": { "style": { "color": "red" }, "type": { "italic": true } } }));
        assert_eq!(span_values(&s, "em").len(), 2);
        assert_eq!(span_name_problem("size", &[]), Some("'size' is a setting's name.".into()));
        assert_eq!(span_name_problem("em", &["em".into()]), Some("There's a 'em' already.".into()));
        assert_eq!(span_name_problem("aside", &[]), None);
    }

    #[test]
    fn broken_files_say_what_is_wrong() {
        assert_eq!(read_style("{ \"size\": \"big\" }").unwrap_err(), "Its 'size' should be a number.");
        assert!(read_style("[]").is_err());
        assert_eq!(shown(0.30000000000000004), "0.3");
        assert_eq!(shown(26.0), "26");
    }
}
