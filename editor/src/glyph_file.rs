//! Glyphset files (`glyphsets/NAME.json`) as the web editor's glyphset
//! editor holds them (`webapp/frontend/src/app/fonts/font-file.ts` and
//! `glyph-link.ts`): a glyphset's options and glyphs in file order,
//! written back in the layout the library keeps them in (one glyph to a
//! line), so a glyph changed is a line changed.
//!
//! Linked glyphs and reference pictures are each put in place as the
//! engine puts a linked glyph's parent (`src/journal/fonts.rs`): every
//! point `p` moved to `move + R(turn) K(skew) S(scale) p`, about the
//! glyph's origin. A linked glyph is the glyph it's linked to, as that is
//! now, so placed, with strokes of its own over it; a reference is a
//! picture fitted in -1..1 and placed, for the editor to show behind a
//! glyph.

use std::collections::{BTreeSet, HashMap};

use serde_json::Value;

use crate::glyph_path::{num, parse_path, GlyphPath, Pt, Stroke};

/// A glyphset: its options other than glyphs, and its glyphs, in file
/// order.
#[derive(Clone, Debug, PartialEq)]
pub struct Font {
    pub name: String,
    /// Each option's key and its JSON text as written (`space_width`,
    /// `0.31`).
    pub options: Vec<(String, String)>,
    pub glyphs: Vec<Glyph>,
}

/// A glyph: its key (a character, or a name like `basic_eye`) and its
/// variants' path data; or, linked, another glyph's variants placed, and
/// no variants of its own. The editor's picture behind it, if it has one,
/// is kept with it.
#[derive(Clone, Debug, PartialEq)]
pub struct Glyph {
    pub key: String,
    pub variants: Vec<String>,
    /// Written as a list, even with one variant.
    pub list: bool,
    pub link: Option<GlyphLink>,
    pub reference: Option<Reference>,
}

impl Glyph {
    pub fn blank(key: &str) -> Glyph {
        Glyph { key: key.to_string(), variants: vec!["M 0 0 L 0 0".into()], list: false, link: None, reference: None }
    }
}

/// Where a linked glyph's parent, or a reference, is put; every part may
/// be left out.
#[derive(Clone, Copy, Debug, Default, PartialEq)]
pub struct Placement {
    pub moved: Option<[f64; 2]>,
    pub turn: Option<f64>,
    pub scale: Option<[f64; 2]>,
    pub skew: Option<f64>,
}

/// A glyph drawn as another of its glyphset (`from`), placed, with
/// strokes of its own (`add`, path data).
#[derive(Clone, Debug, PartialEq)]
pub struct GlyphLink {
    pub from: String,
    pub place: Placement,
    pub add: Option<String>,
}

/// A picture (`images/IMAGE.png` or `.jpg`) shown behind a glyph to draw
/// over: fitted in -1..1, placed, faded.
#[derive(Clone, Debug, PartialEq)]
pub struct Reference {
    pub image: String,
    pub place: Placement,
    pub opacity: Option<f64>,
}

/// A new reference's opacity (the file's default is 1; a new one starts
/// faint).
pub const NEW_REFERENCE_OPACITY: f64 = 0.4;

/// The options a glyphset can have besides its glyphs (`FontEntry` in
/// `src/journal/fonts.rs`).
pub const OPTION_KEYS: [&str; 5] = ["character_padding", "space_width", "fallback", "glyph_padding", "joins"];

/// A space's width in glyphsets that don't give one, in font sizes.
pub const DEFAULT_SPACE_WIDTH: f64 = 0.5;

/// The glyph drawn for a character no glyphset has.
pub const FALLBACK_GLYPH: (&str, &str) = ("symbols", "X");

// ---- reading ----

/// A JSON value, keeping objects' key order and the text each value was
/// written as.
enum Json {
    Object(Vec<(String, Json)>, String),
    Array(Vec<Json>, String),
    Str(String, String),
    Other(String),
}

impl Json {
    fn raw(&self) -> &str {
        match self {
            Json::Object(_, raw) | Json::Array(_, raw) | Json::Str(_, raw) | Json::Other(raw) => raw,
        }
    }
}

/// JSON text read, keeping key order.
fn parse_json(text: &str) -> Result<Json, String> {
    struct Reader<'a> {
        text: &'a str,
        bytes: &'a [u8],
        pos: usize,
    }
    impl Reader<'_> {
        fn fail<T>(&self, what: &str) -> Result<T, String> {
            let before = &self.text[..self.pos.min(self.text.len())];
            let line = before.split('\n').count();
            let column = self.pos as isize - before.rfind('\n').map_or(-1, |i| i as isize);
            Err(format!("{} at line {}, column {}", what, line, column))
        }
        fn space(&mut self) {
            while self.pos < self.bytes.len() && b" \t\n\r".contains(&self.bytes[self.pos]) {
                self.pos += 1;
            }
        }
        fn peek(&self) -> Option<u8> {
            self.bytes.get(self.pos).copied()
        }
        fn value(&mut self) -> Result<Json, String> {
            self.space();
            let start = self.pos;
            match self.peek() {
                Some(b'{') => {
                    self.pos += 1;
                    let mut entries = Vec::new();
                    self.space();
                    if self.peek() == Some(b'}') {
                        self.pos += 1;
                        return Ok(Json::Object(entries, self.text[start..self.pos].to_string()));
                    }
                    loop {
                        self.space();
                        if self.peek() != Some(b'"') {
                            return self.fail("expected a key");
                        }
                        let key = self.string()?;
                        self.space();
                        if self.peek() != Some(b':') {
                            return self.fail("expected ':'");
                        }
                        self.pos += 1;
                        let value = self.value()?;
                        entries.push((key, value));
                        self.space();
                        match self.peek() {
                            Some(b',') => self.pos += 1,
                            Some(b'}') => {
                                self.pos += 1;
                                return Ok(Json::Object(entries, self.text[start..self.pos].to_string()));
                            }
                            _ => return self.fail("expected ',' or '}'"),
                        }
                    }
                }
                Some(b'[') => {
                    self.pos += 1;
                    let mut items = Vec::new();
                    self.space();
                    if self.peek() == Some(b']') {
                        self.pos += 1;
                        return Ok(Json::Array(items, self.text[start..self.pos].to_string()));
                    }
                    loop {
                        items.push(self.value()?);
                        self.space();
                        match self.peek() {
                            Some(b',') => self.pos += 1,
                            Some(b']') => {
                                self.pos += 1;
                                return Ok(Json::Array(items, self.text[start..self.pos].to_string()));
                            }
                            _ => return self.fail("expected ',' or ']'"),
                        }
                    }
                }
                Some(b'"') => {
                    let s = self.string()?;
                    Ok(Json::Str(s, self.text[start..self.pos].to_string()))
                }
                _ => {
                    let rest = &self.text[self.pos..];
                    let length = ["true", "false", "null"].into_iter().find(|word| rest.starts_with(word)).map(str::len).or_else(|| number_length(rest.as_bytes()));
                    let Some(length) = length else { return self.fail("expected a value") };
                    self.pos += length;
                    Ok(Json::Other(rest[..length].to_string()))
                }
            }
        }
        fn string(&mut self) -> Result<String, String> {
            let start = self.pos;
            self.pos += 1;
            while self.pos < self.bytes.len() && self.bytes[self.pos] != b'"' {
                if self.bytes[self.pos] == b'\\' {
                    self.pos += 1;
                } else if self.bytes[self.pos] < 0x20 {
                    return self.fail("a control character in a string");
                }
                self.pos += 1;
            }
            if self.pos >= self.bytes.len() {
                return self.fail("an unterminated string");
            }
            self.pos += 1;
            serde_json::from_str(&self.text[start..self.pos]).or_else(|_| self.fail("a string that doesn't read"))
        }
    }
    let mut reader = Reader { text, bytes: text.as_bytes(), pos: 0 };
    let parsed = reader.value()?;
    reader.space();
    if reader.pos < text.len() {
        return reader.fail("unexpected text after the JSON");
    }
    Ok(parsed)
}

/// How long the JSON number at the start of `b` is, if one's there:
/// `-?(0|[1-9]\d*)(\.\d+)?([eE][+-]?\d+)?`.
fn number_length(b: &[u8]) -> Option<usize> {
    let digit = |i: usize| b.get(i).is_some_and(u8::is_ascii_digit);
    let mut i = 0;
    if b.first() == Some(&b'-') {
        i += 1;
    }
    match b.get(i) {
        Some(b'0') => i += 1,
        Some(b'1'..=b'9') => {
            while digit(i) {
                i += 1;
            }
        }
        _ => return None,
    }
    if b.get(i) == Some(&b'.') && digit(i + 1) {
        i += 1;
        while digit(i) {
            i += 1;
        }
    }
    if matches!(b.get(i), Some(b'e' | b'E')) {
        let mut e = i + 1;
        if matches!(b.get(e), Some(b'+' | b'-')) {
            e += 1;
        }
        if digit(e) {
            while digit(e) {
                e += 1;
            }
            i = e;
        }
    }
    Some(i)
}

/// A fonts file (every glyphset, by name), in file order.
pub fn parse_fonts(text: &str) -> Result<Vec<Font>, String> {
    let Json::Object(entries, _) = parse_json(text)? else { return Err("a fonts file is an object of fonts by name".into()) };
    entries.into_iter().map(|(name, entry)| {
        let Json::Object(entry, _) = entry else { return Err(format!("font '{}' should be an object, {{ glyphs, ... }}", name)) };
        let mut options = Vec::new();
        let mut glyphs: Option<Vec<Glyph>> = None;
        let mut references: Vec<(String, Reference)> = Vec::new();
        for (key, value) in entry {
            if key == "references" {
                references = read_references(value.raw()).map_err(|e| format!("font '{}': {}", name, e))?;
                continue;
            }
            if key != "glyphs" {
                options.push((key, value.raw().to_string()));
                continue;
            }
            let Json::Object(entries, _) = value else { return Err(format!("font '{}': glyphs should be an object of glyphs by key", name)) };
            glyphs = Some(entries.into_iter().map(|(key, variants)| {
                let glyph = |variants, list, link| Glyph { key: key.clone(), variants, list, link, reference: None };
                match variants {
                    Json::Str(d, _) => Ok(glyph(vec![d], false, None)),
                    Json::Array(items, _) if items.iter().all(|i| matches!(i, Json::Str(..))) => {
                        Ok(glyph(items.into_iter().map(|i| if let Json::Str(d, _) = i { d } else { unreachable!() }).collect(), true, None))
                    }
                    Json::Object(_, raw) => Ok(glyph(Vec::new(), false, Some(read_link(&format!("font '{}': glyph '{}'", name, key), &raw)?))),
                    _ => Err(format!("font '{}': glyph '{}' should be path data, a list of it, or a linked glyph", name, key)),
                }
            }).collect::<Result<_, String>>()?);
        }
        let Some(mut glyphs) = glyphs else { return Err(format!("font '{}' has no glyphs", name)) };
        for (key, reference) in references {
            let Some(glyph) = glyphs.iter_mut().find(|g| g.key == key) else {
                return Err(format!("font '{}': references gives '{}', which isn't a glyph", name, key));
            };
            glyph.reference = Some(reference);
        }
        Ok(Font { name, options, glyphs })
    }).collect()
}

/// A glyphset file, `glyphsets/NAME.json`: one font, `{ ..., "glyphs":
/// { ... } }`.
pub fn parse_font(name: &str, text: &str) -> Result<Font, String> {
    parse_fonts(&format!("{{{}: {}}}", json_string(name, true), text)).map(|mut fonts| fonts.remove(0))
}

// ---- writing ----

/// A string as Python's `json.dumps` writes it (and JSON.stringify), ASCII
/// only if `ascii`.
pub fn json_string(text: &str, ascii: bool) -> String {
    let mut out = String::from("\"");
    for c in text.chars() {
        match c {
            '"' => out.push_str("\\\""),
            '\\' => out.push_str("\\\\"),
            '\u{8}' => out.push_str("\\b"),
            '\u{c}' => out.push_str("\\f"),
            '\n' => out.push_str("\\n"),
            '\r' => out.push_str("\\r"),
            '\t' => out.push_str("\\t"),
            c if (c as u32) < 0x20 => out.push_str(&format!("\\u{:04x}", c as u32)),
            c if ascii && (c as u32) >= 0x7f => {
                let mut units = [0u16; 2];
                for unit in c.encode_utf16(&mut units) {
                    out.push_str(&format!("\\u{:04x}", unit));
                }
            }
            c => out.push(c),
        }
    }
    out.push('"');
    out
}

/// The fonts file as it is kept: one glyph to a line.
pub fn serialize_fonts(fonts: &[Font]) -> String {
    let mut lines = vec!["{".to_string()];
    for (i, font) in fonts.iter().enumerate() {
        lines.push(format!("\t{}: {{", json_string(&font.name, true)));
        for (key, raw) in &font.options {
            lines.push(format!("\t\t{}: {},", json_string(key, true), raw));
        }
        // The editor's pictures behind glyphs, in the glyphs' order, one to
        // a line.
        let referenced: Vec<&Glyph> = font.glyphs.iter().filter(|g| g.reference.is_some()).collect();
        if !referenced.is_empty() {
            lines.push("\t\t\"references\": {".into());
            for (j, glyph) in referenced.iter().enumerate() {
                let comma = if j + 1 < referenced.len() { "," } else { "" };
                lines.push(format!("\t\t\t{}: {}{}", json_string(&glyph.key, false), write_reference(glyph.reference.as_ref().expect("a reference")), comma));
            }
            lines.push("\t\t},".into());
        }
        lines.push("\t\t\"glyphs\": {".into());
        for (j, glyph) in font.glyphs.iter().enumerate() {
            let comma = if j + 1 < font.glyphs.len() { "," } else { "" };
            let value = match &glyph.link {
                Some(link) => write_link(link),
                None if glyph.list || glyph.variants.len() != 1 => format!("[{}]", glyph.variants.iter().map(|d| json_string(d, false)).collect::<Vec<_>>().join(", ")),
                None => json_string(&glyph.variants[0], false),
            };
            lines.push(format!("\t\t\t{}: {}{}", json_string(&glyph.key, false), value, comma));
        }
        lines.push("\t\t}".into());
        lines.push(format!("\t}}{}", if i + 1 < fonts.len() { "," } else { "" }));
    }
    lines.push("}".into());
    lines.join("\n") + "\n"
}

/// A font as its glyphset file keeps it: as `serialize_fonts` writes it,
/// a tab less indented.
pub fn serialize_font(font: &Font) -> String {
    let text = serialize_fonts(std::slice::from_ref(font));
    let lines: Vec<&str> = text.split('\n').collect();
    let mut out = vec!["{".to_string()];
    out.extend(lines[2..lines.len() - 3].iter().map(|line| line.strip_prefix('\t').unwrap_or(line).to_string()));
    out.push("}".into());
    out.join("\n") + "\n"
}

// ---- options ----

/// Option `key`'s JSON text, if it's set.
pub fn option_raw<'a>(font: &'a Font, key: &str) -> Option<&'a str> {
    font.options.iter().find(|(k, _)| k == key).map(|(_, raw)| raw.as_str())
}

/// The glyphset a glyphset falls back to, if any.
pub fn fallback_of(font: &Font) -> Option<String> {
    option_raw(font, "fallback").and_then(|raw| serde_json::from_str::<Value>(raw).ok()).and_then(|v| v.as_str().map(str::to_string))
}

/// `font` with option `key` set to the JSON text `raw`, or taken off with
/// none; new options go last.
pub fn with_option(font: &Font, key: &str, raw: Option<String>) -> Font {
    let mut font = font.clone();
    let at = font.options.iter().position(|(k, _)| k == key);
    match (raw, at) {
        (None, Some(at)) => {
            font.options.remove(at);
        }
        (None, None) => {}
        (Some(raw), Some(at)) => font.options[at].1 = raw,
        (Some(raw), None) => font.options.push((key.to_string(), raw)),
    }
    font
}

// ---- placing ----

/// An affine map as SVG's `matrix(a b c d e f)`: x' = a x + c y + e,
/// y' = b x + d y + f.
pub type Aff = [f64; 6];

pub const IDENTITY: Aff = [1.0, 0.0, 0.0, 1.0, 0.0, 0.0];
/// The steepest skew a placement keeps, in degrees.
pub const MAX_SKEW: f64 = 85.0;

pub fn apply(m: &Aff, p: Pt) -> Pt {
    Pt { x: m[0] * p.x + m[2] * p.y + m[4], y: m[1] * p.x + m[3] * p.y + m[5] }
}

/// `m`, then `next`.
pub fn then(m: &Aff, next: &Aff) -> Aff {
    let [a, b, c, d, e, f] = *next;
    let [p, q, r, s, t, u] = *m;
    [a * p + c * q, b * p + d * q, a * r + c * s, b * r + d * s, a * t + c * u + e, b * t + d * u + f]
}

/// Each of `maps` in turn.
pub fn chain(maps: &[Aff]) -> Aff {
    maps.iter().fold(IDENTITY, |m, next| then(&m, next))
}

fn determinant(m: &Aff) -> f64 {
    m[0] * m[3] - m[1] * m[2]
}

/// The map back; none if `m` flattens the plane.
pub fn inverse(m: &Aff) -> Option<Aff> {
    let det = determinant(m);
    if !det.is_finite() || det.abs() < 1e-12 {
        return None;
    }
    let [a, b, c, d, e, f] = *m;
    Some([d / det, -b / det, -c / det, a / det, (c * f - d * e) / det, (b * e - a * f) / det])
}

pub fn translate(x: f64, y: f64) -> Aff {
    [1.0, 0.0, 0.0, 1.0, x, y]
}

pub fn rotate(degrees: f64) -> Aff {
    let r = degrees.to_radians();
    [r.cos(), r.sin(), -r.sin(), r.cos(), 0.0, 0.0]
}

pub fn scale(x: f64, y: f64) -> Aff {
    [x, 0.0, 0.0, y, 0.0, 0.0]
}

pub fn skew(degrees: f64) -> Aff {
    [1.0, 0.0, degrees.to_radians().tan(), 1.0, 0.0, 0.0]
}

/// `m` about the point `(x, y)`.
pub fn about(m: &Aff, x: f64, y: f64) -> Aff {
    chain(&[translate(-x, -y), *m, translate(x, y)])
}

pub fn normalize_turn(degrees: f64) -> f64 {
    let mut d = degrees % 360.0;
    if d > 180.0 {
        d -= 360.0;
    }
    if d <= -180.0 {
        d += 360.0;
    }
    d
}

/// `m`'s turn, skew and scale (its first axis flipped with `flip_x`), as
/// `R(turn) K(skew) S(scale)`; none if it flattens the plane.
pub fn decompose(m: &Aff, flip_x: bool) -> Option<(f64, f64, [f64; 2])> {
    let [a, b, c, d, ..] = *m;
    if determinant(m).abs() < 1e-12 {
        return None;
    }
    let length = a.hypot(b);
    let sx = if flip_x { -length } else { length };
    let turn = (b / sx).atan2(a / sx).to_degrees();
    let r = turn.to_radians();
    let (cos, sin) = (r.cos(), r.sin());
    let u12 = cos * c + sin * d;
    let sy = -sin * c + cos * d;
    Some((normalize_turn(turn), (u12 / sy).atan().to_degrees(), [sx, sy]))
}

/// The map `p` puts points through.
pub fn placement_affine(p: &Placement) -> Aff {
    let [sx, sy] = p.scale.unwrap_or([1.0, 1.0]);
    let [mx, my] = p.moved.unwrap_or([0.0, 0.0]);
    chain(&[scale(sx, sy), skew(p.skew.unwrap_or(0.0)), rotate(p.turn.unwrap_or(0.0)), translate(mx, my)])
}

/// `p` placed as the map `m` places: a flip goes on whichever axis leaves
/// the smaller turn, so a mirror reads as one. Unchanged if `m` flattens
/// the plane.
pub fn with_placement(p: &Placement, m: &Aff) -> Placement {
    let ways: Vec<(f64, f64, [f64; 2])> = [decompose(m, false), decompose(m, true)].into_iter().flatten().collect();
    let Some(first) = ways.first().copied() else { return *p };
    let best = ways.into_iter().fold(first, |a, b| if b.0.abs() < a.0.abs() - 1e-6 { b } else { a });
    clean_placement(&Placement { moved: Some([m[4], m[5]]), turn: Some(best.0), skew: Some(best.1), scale: Some(best.2) })
}

fn round(v: f64) -> f64 {
    num(v).parse().unwrap_or(0.0)
}

/// `p` without the parts that leave points where they are, its numbers as
/// the file writes them.
pub fn clean_placement(p: &Placement) -> Placement {
    let mut out = Placement::default();
    if let Some([x, y]) = p.moved
        && (round(x) != 0.0 || round(y) != 0.0) {
        out.moved = Some([round(x), round(y)]);
    }
    if let Some(turn) = p.turn
        && round(normalize_turn(turn)) != 0.0 {
        out.turn = Some(round(normalize_turn(turn)));
    }
    // Never a scale of 0, nor a skew near a right angle: the engine
    // refuses those.
    let nonzero = |s: f64| if round(s) != 0.0 { round(s) } else if s < 0.0 { -0.0001 } else { 0.0001 };
    if let Some([sx, sy]) = p.scale
        && (round(sx) != 1.0 || round(sy) != 1.0) {
        out.scale = Some([nonzero(sx), nonzero(sy)]);
    }
    if let Some(skew) = p.skew
        && round(skew) != 0.0 {
        out.skew = Some(round(skew.clamp(-MAX_SKEW, MAX_SKEW)));
    }
    out
}

/// What's wrong with `p`, as the engine would say; none if nothing.
pub fn placement_problem(p: &Placement) -> Option<String> {
    let mut numbers: Vec<f64> = Vec::new();
    numbers.extend(p.moved.iter().flatten());
    numbers.extend(p.scale.iter().flatten());
    numbers.push(p.turn.unwrap_or(0.0));
    numbers.push(p.skew.unwrap_or(0.0));
    if numbers.iter().any(|v| !v.is_finite()) {
        return Some("every number should be finite".into());
    }
    if p.scale.is_some_and(|s| s.contains(&0.0)) {
        return Some("a scale can't be 0".into());
    }
    if let Some(skew) = p.skew.filter(|k| k.abs() >= 89.0) {
        return Some(format!("the skew should be under 89 degrees either way, got {}", skew));
    }
    None
}

/// `path` with every point, controls too, put through `m`.
pub fn place_path(path: &[Stroke], m: &Aff) -> GlyphPath {
    path.iter().map(|stroke| Stroke { start: apply(m, stroke.start), closed: stroke.closed, segments: stroke.segments.iter().map(|s| s.map(|q| apply(m, q))).collect() }).collect()
}

// ---- links and references, read and written ----

const PLACEMENT_KEYS: [&str; 4] = ["move", "turn", "scale", "skew"];

fn read_placement(what: &str, value: &serde_json::Map<String, Value>) -> Result<Placement, String> {
    let pair = |key: &str| -> Result<Option<[f64; 2]>, String> {
        let Some(v) = value.get(key) else { return Ok(None) };
        match v.as_array().map(|a| a.iter().map(Value::as_f64).collect::<Option<Vec<f64>>>()) {
            Some(Some(numbers)) if numbers.len() == 2 => Ok(Some([numbers[0], numbers[1]])),
            _ => Err(format!("{}: {} should be [x, y]", what, key)),
        }
    };
    let number = |key: &str| -> Result<Option<f64>, String> {
        match value.get(key) {
            None => Ok(None),
            Some(v) => v.as_f64().map(Some).ok_or_else(|| format!("{}: {} should be a number", what, key)),
        }
    };
    Ok(Placement { moved: pair("move")?, turn: number("turn")?, scale: pair("scale")?, skew: number("skew")? })
}

fn check_keys(what: &str, value: &serde_json::Map<String, Value>, allowed: &[&str]) -> Result<(), String> {
    match value.keys().find(|key| !allowed.contains(&key.as_str())) {
        Some(unknown) => Err(format!("{}: '{}' isn't one of {}", what, unknown, allowed.join(", "))),
        None => Ok(()),
    }
}

/// A linked glyph as the file has it (JSON text).
pub fn read_link(what: &str, raw: &str) -> Result<GlyphLink, String> {
    let value: Value = serde_json::from_str(raw).map_err(|e| format!("{}: {}", what, e))?;
    let Some(object) = value.as_object().filter(|o| o.get("from").is_some_and(Value::is_string)) else {
        return Err(format!("{} should be path data, a list of it, or a linked glyph, {{ \"from\": ... }}", what));
    };
    let mut allowed = vec!["from"];
    allowed.extend(PLACEMENT_KEYS);
    allowed.push("add");
    check_keys(what, object, &allowed)?;
    let add = match object.get("add") {
        None => None,
        Some(Value::String(d)) => Some(d.clone()),
        Some(_) => return Err(format!("{}: add should be path data", what)),
    };
    Ok(GlyphLink { from: object["from"].as_str().expect("a string").to_string(), place: read_placement(what, object)?, add })
}

/// A glyphset's references (JSON text), by glyph key.
pub fn read_references(raw: &str) -> Result<Vec<(String, Reference)>, String> {
    let value: Value = serde_json::from_str(raw).map_err(|e| e.to_string())?;
    let Some(object) = value.as_object() else { return Err("references should map glyphs to their pictures".into()) };
    object.iter().map(|(key, entry)| {
        let what = format!("the reference for '{}'", key);
        let Some(entry) = entry.as_object().filter(|e| e.get("image").is_some_and(Value::is_string)) else {
            return Err(format!("{} should be {{ \"image\": NAME, ... }}", what));
        };
        let mut allowed = vec!["image"];
        allowed.extend(PLACEMENT_KEYS);
        allowed.push("opacity");
        check_keys(&what, entry, &allowed)?;
        let opacity = match entry.get("opacity") {
            None => None,
            Some(v) => Some(v.as_f64().ok_or_else(|| format!("{}: opacity should be a number", what))?),
        };
        Ok((key.clone(), Reference { image: entry["image"].as_str().expect("a string").to_string(), place: read_placement(&what, entry)?, opacity }))
    }).collect()
}

/// A placement's parts as the file writes them: `"move": [0.1, 0]`, ...
fn placement_parts(p: &Placement) -> Vec<String> {
    let mut parts = Vec::new();
    if let Some([x, y]) = p.moved {
        parts.push(format!("\"move\": [{}, {}]", num(x), num(y)));
    }
    if let Some(turn) = p.turn {
        parts.push(format!("\"turn\": {}", num(turn)));
    }
    if let Some([x, y]) = p.scale {
        parts.push(format!("\"scale\": [{}, {}]", num(x), num(y)));
    }
    if let Some(skew) = p.skew {
        parts.push(format!("\"skew\": {}", num(skew)));
    }
    parts
}

/// A linked glyph as the file has it, on one line.
pub fn write_link(link: &GlyphLink) -> String {
    let mut parts = vec![format!("\"from\": {}", json_string(&link.from, false))];
    parts.extend(placement_parts(&link.place));
    if let Some(add) = &link.add {
        parts.push(format!("\"add\": {}", json_string(add, false)));
    }
    format!("{{{}}}", parts.join(", "))
}

/// A reference as the file has it, on one line.
pub fn write_reference(reference: &Reference) -> String {
    let mut parts = vec![format!("\"image\": {}", json_string(&reference.image, false))];
    parts.extend(placement_parts(&reference.place));
    if let Some(opacity) = reference.opacity {
        parts.push(format!("\"opacity\": {}", num(opacity)));
    }
    format!("{{{}}}", parts.join(", "))
}

// ---- drawing ----

/// A glyph's variants as drawn, or why they can't be.
pub type Drawn = Result<Vec<GlyphPath>, String>;

/// Every glyph of `font` as it's drawn, by key: a linked glyph as the one
/// it's linked to, placed, its own strokes over each variant; as the
/// engine draws them, failing where it would.
pub fn drawn_glyphs(font: &Font) -> HashMap<String, Drawn> {
    let by_key: HashMap<&str, &Glyph> = font.glyphs.iter().map(|g| (g.key.as_str(), g)).collect();
    let mut done: HashMap<String, Drawn> = HashMap::new();
    fn draw(glyph: &Glyph, seen: &[String], by_key: &HashMap<&str, &Glyph>, done: &mut HashMap<String, Drawn>) -> Drawn {
        if let Some(known) = done.get(&glyph.key) {
            return known.clone();
        }
        if seen.contains(&glyph.key) {
            let mut around = seen.to_vec();
            around.push(glyph.key.clone());
            return Err(format!("glyphs are linked in a loop: {}", around.join(" -> ")));
        }
        let drawn = (|| -> Drawn {
            let Some(link) = &glyph.link else { return glyph.variants.iter().map(|d| parse_path(d)).collect() };
            let parent = by_key.get(link.from.as_str()).ok_or_else(|| format!("'{}' is linked to '{}', which isn't a glyph", glyph.key, link.from))?;
            if let Some(problem) = placement_problem(&link.place) {
                return Err(problem);
            }
            let own = parse_path(link.add.as_deref().unwrap_or(""))?;
            let mut further = seen.to_vec();
            further.push(glyph.key.clone());
            let paths = draw(parent, &further, by_key, done).map_err(|e| if e.starts_with("glyphs are linked in a loop") { e } else { format!("its parent '{}' can't be drawn", link.from) })?;
            let m = placement_affine(&link.place);
            Ok(paths.iter().map(|path| place_path(path, &m).into_iter().chain(own.iter().cloned()).collect()).collect())
        })();
        // A loop is only known once it's come back round: don't keep what's
        // drawn partway round one.
        if seen.is_empty() || drawn.is_ok() {
            done.insert(glyph.key.clone(), drawn.clone());
        }
        drawn
    }
    for glyph in &font.glyphs {
        let _ = draw(glyph, &[], &by_key, &mut done);
    }
    done
}

/// The glyphs linked to `key`, straight or through others, and `key`
/// itself.
pub fn linked_to(font: &Font, key: &str) -> BTreeSet<String> {
    let mut out = BTreeSet::from([key.to_string()]);
    loop {
        let more: Vec<String> = font.glyphs.iter().filter(|g| g.link.as_ref().is_some_and(|l| out.contains(&l.from)) && !out.contains(&g.key)).map(|g| g.key.clone()).collect();
        if more.is_empty() {
            return out;
        }
        out.extend(more);
    }
}

/// The ink box a picture `width` by `height` is fitted to, before it's
/// placed: its longer side -1 to 1, centred. `[x, y, width, height]`.
pub fn reference_box(width: f64, height: f64) -> [f64; 4] {
    let k = 2.0 / width.max(height).max(1e-9);
    [-width * k / 2.0, -height * k / 2.0, width * k, height * k]
}

/// Whether a glyphset's glyphs are keyed -13 to 13, as balanced ternary's
/// are.
pub fn is_ternary(font: &Font) -> bool {
    !font.glyphs.is_empty() && font.glyphs.iter().all(|g| g.key.parse::<i64>().is_ok_and(|n| n.abs() <= 13) && !g.key.starts_with('+'))
}

// ---- checking ----

/// A problem with a glyphset, where it is, and what's wrong.
#[derive(Clone, Debug, PartialEq)]
pub struct FontProblem {
    pub font: String,
    pub glyph: Option<String>,
    pub variant: Option<usize>,
    pub option: Option<String>,
    pub message: String,
}

/// What `FontBook::from_bytes` (`src/journal/fonts.rs`) would reject: the
/// journal is only given glyphsets with none.
pub fn check_fonts(fonts: &[Font]) -> Vec<FontProblem> {
    let mut problems = Vec::new();
    let mut names = BTreeSet::new();
    for font in fonts {
        let mut problem = |message: String, glyph: Option<&str>, variant: Option<usize>, option: Option<&str>| {
            problems.push(FontProblem { font: font.name.clone(), glyph: glyph.map(str::to_string), variant, option: option.map(str::to_string), message });
        };
        if !names.insert(font.name.clone()) {
            problem(format!("there are two fonts named '{}'", font.name), None, None, None);
        }
        let has = |key: &str| font.glyphs.iter().any(|g| g.key == key);
        for (key, raw) in &font.options {
            let at = Some(key.as_str());
            if !OPTION_KEYS.contains(&key.as_str()) {
                problem(format!("'{}' isn't a font option; they're {}", key, OPTION_KEYS.join(", ")), None, None, at);
                continue;
            }
            let Ok(value) = serde_json::from_str::<Value>(raw) else {
                problem(format!("{} isn't valid JSON: {}", key, raw), None, None, at);
                continue;
            };
            match key.as_str() {
                "character_padding" if !value.as_f64().is_some_and(|v| v.is_finite() && v >= 0.0) => {
                    problem(format!("character_padding must be a number of at least 0, got {}", raw), None, None, at);
                }
                "space_width" if !value.as_f64().is_some_and(|v| v.is_finite() && v > 0.0) => {
                    problem(format!("space_width must be a positive number, got {}", raw), None, None, at);
                }
                "fallback" if !value.is_string() => problem(format!("fallback must be a font's name, got {}", raw), None, None, at),
                "glyph_padding" => {
                    let Some(map) = value.as_object() else {
                        problem(format!("glyph_padding must map glyphs to numbers, got {}", raw), None, None, at);
                        continue;
                    };
                    // By name, as fonts.rs meets them where maps aren't kept
                    // in the file's order (journalbuild).
                    let mut padding: Vec<(&String, &Value)> = map.iter().collect();
                    padding.sort_by(|a, b| a.0.cmp(b.0));
                    for (glyph, extra) in padding {
                        if !has(glyph) {
                            problem(format!("glyph_padding gives '{}', which isn't a glyph", glyph), None, None, at);
                        } else if !extra.as_f64().is_some_and(|v| v.is_finite() && v >= 0.0) {
                            problem(format!("glyph_padding for '{}' must be a number of at least 0, got {}", glyph, extra), None, None, at);
                        }
                    }
                }
                "joins" => {
                    let fields = ["enter", "leave", "x_height", "baseline"];
                    let Some(joins) = value.as_object().filter(|j| fields.iter().all(|f| j.contains_key(*f)) && j.keys().all(|k| fields.contains(&k.as_str()) || k == "leave_high")) else {
                        problem(format!("joins must give {} and may give leave_high, got {}", fields.join(", "), raw), None, None, at);
                        continue;
                    };
                    for what in ["enter", "leave", "leave_high"] {
                        let Some(chars) = joins.get(what) else { continue };
                        match chars.as_str() {
                            None => problem(format!("joins.{} must be a string of glyphs, got {}", what, chars), None, None, at),
                            Some(chars) => {
                                if let Some(missing) = chars.chars().find(|c| !has(&c.to_string())) {
                                    problem(format!("joins.{} gives '{}', which isn't a glyph", what, missing), None, None, at);
                                }
                            }
                        }
                    }
                    let (x, base) = (&joins["x_height"], &joins["baseline"]);
                    if !matches!((x.as_f64(), base.as_f64()), (Some(x), Some(base)) if x < base) {
                        problem(format!("joins.x_height and joins.baseline must be numbers, the x-height above (less than) the baseline, got {} and {}", x, base), None, None, at);
                    }
                }
                _ => {}
            }
        }
        let mut keys = BTreeSet::new();
        for glyph in &font.glyphs {
            let key = Some(glyph.key.as_str());
            if !keys.insert(glyph.key.clone()) {
                problem(format!("there are two glyphs '{}'", glyph.key), key, None, None);
            }
            if let Some(reference) = &glyph.reference {
                let wrong = if reference.image.is_empty() {
                    Some("its image should be a picture's name".to_string())
                } else if let Some(o) = reference.opacity.filter(|o| !(0.0..=1.0).contains(o)) {
                    Some(format!("its opacity should be from 0 to 1, got {}", o))
                } else {
                    placement_problem(&reference.place)
                };
                if let Some(wrong) = wrong {
                    problem(format!("the reference for '{}': {}", glyph.key, wrong), key, None, None);
                }
            }
            if let Some(link) = &glyph.link {
                if !has(&link.from) {
                    problem(format!("glyph '{}' is linked to '{}', which isn't a glyph", glyph.key, link.from), key, None, None);
                }
                if let Some(wrong) = placement_problem(&link.place) {
                    problem(format!("glyph '{}': {}", glyph.key, wrong), key, None, None);
                }
                if let Err(err) = parse_path(link.add.as_deref().unwrap_or("")) {
                    problem(format!("glyph '{}': {}", glyph.key, err), key, None, None);
                }
                if let Some(around) = link_loop(font, &glyph.key) {
                    problem(format!("glyphs are linked in a loop: {}", around.join(" -> ")), key, None, None);
                }
                continue;
            }
            if glyph.variants.is_empty() {
                problem(format!("glyph '{}' has no variants", glyph.key), key, None, None);
            }
            for (variant, d) in glyph.variants.iter().enumerate() {
                if let Err(err) = parse_path(d) {
                    problem(format!("glyph '{}': {}", glyph.key, err), key, Some(variant), None);
                }
            }
        }
    }
    let by_name: BTreeSet<&str> = fonts.iter().map(|f| f.name.as_str()).collect();
    for font in fonts {
        if let Some(fallback) = fallback_of(font).filter(|f| !by_name.contains(f.as_str())) {
            problems.push(FontProblem { font: font.name.clone(), glyph: None, variant: None, option: Some("fallback".into()), message: format!("falls back to '{}', which isn't a font", fallback) });
        }
    }
    for font in fonts {
        if let Some(around) = fallback_loop(fonts, &font.name) {
            problems.push(FontProblem { font: font.name.clone(), glyph: None, variant: None, option: Some("fallback".into()), message: format!("fonts fall back in a loop: {}", around.join(" -> ")) });
        }
    }
    problems
}

/// The loop of links starting at glyph `key` and coming back to it, if
/// they do.
pub fn link_loop(font: &Font, key: &str) -> Option<Vec<String>> {
    let link_of = |k: &str| font.glyphs.iter().find(|g| g.key == k).and_then(|g| g.link.as_ref()).map(|l| l.from.clone());
    let mut seen = vec![key.to_string()];
    let mut current = link_of(key);
    while let Some(c) = current.clone().filter(|c| !seen.contains(c)) {
        seen.push(c.clone());
        current = link_of(&c);
    }
    (current.as_deref() == Some(key)).then(|| {
        seen.push(key.to_string());
        seen
    })
}

/// The loop of fallbacks starting at `name`, if its fallbacks loop.
pub fn fallback_loop(fonts: &[Font], name: &str) -> Option<Vec<String>> {
    let mut seen: Vec<String> = Vec::new();
    let mut current = Some(name.to_string());
    while let Some(font) = current.as_ref().and_then(|c| fonts.iter().find(|f| f.name == *c)) {
        if seen.contains(&font.name) {
            seen.push(font.name.clone());
            return Some(seen);
        }
        seen.push(font.name.clone());
        current = fallback_of(font);
    }
    None
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::glyph_path::format_path;

    const GLYPHSET: &str = "{\n\t\"references\": {\n\t\t\"d\": {\"image\": \"scan\", \"move\": [0.1, -0.2], \"scale\": [1.5, 1.5], \"opacity\": 0.4}\n\t},\n\t\"glyphs\": {\n\t\t\"d\": [\"M 0.5 -1 L 0.5 0\", \"M 0.4 -1 L 0.4 0\"],\n\t\t\"b\": {\"from\": \"d\", \"scale\": [-1, 1]},\n\t\t\"p\": {\"from\": \"b\", \"move\": [0, 0.5], \"turn\": 90, \"add\": \"M 0 0 L 0.1 0\"}\n\t}\n}\n";

    fn library() -> Vec<(String, String)> {
        let dir = std::path::Path::new(env!("CARGO_MANIFEST_DIR")).join("../webapp/library/glyphsets");
        let mut files: Vec<(String, String)> = std::fs::read_dir(dir).unwrap().map(|e| {
            let path = e.unwrap().path();
            (path.file_stem().unwrap().to_string_lossy().to_string(), std::fs::read_to_string(&path).unwrap())
        }).collect();
        files.sort();
        files
    }

    #[test]
    fn library_glyphsets_are_written_back_as_they_were() {
        let mut fonts = Vec::new();
        for (name, text) in library() {
            let font = parse_font(&name, &text).unwrap();
            assert_eq!(serialize_font(&font), text, "{}", name);
            fonts.push(font);
        }
        assert_eq!(check_fonts(&fonts), Vec::new());
    }

    #[test]
    fn one_variant_changed_is_one_line_changed() {
        let text = library().into_iter().find(|(name, _)| name == "plain").unwrap().1;
        let mut plain = parse_font("plain", &text).unwrap();
        let a = plain.glyphs.iter_mut().find(|g| g.key == "A").unwrap();
        a.variants = vec![format_path(&parse_path("M -0.5 0.7 L 0 -0.7 L 0.5 0.7").unwrap())];
        let after = serialize_font(&plain);
        let (before, after): (Vec<&str>, Vec<&str>) = (text.split('\n').collect(), after.split('\n').collect());
        assert_eq!(before.len(), after.len());
        let changed: Vec<&&str> = after.iter().zip(&before).filter(|(a, b)| a != b).map(|(a, _)| a).collect();
        assert_eq!(changed, [&"\t\t\"A\": \"M -0.5 0.7 L 0 -0.7 L 0.5 0.7\","]);
    }

    #[test]
    fn strings_are_written_as_python_writes_them() {
        assert_eq!(json_string("é\"\\\n", false), "\"é\\\"\\\\\\n\"");
        assert_eq!(json_string("é\u{7f}", true), "\"\\u00e9\\u007f\"");
        assert_eq!(json_string("😀", true), "\"\\ud83d\\ude00\"");
    }

    #[test]
    fn options_go_last_and_come_off() {
        let fonts = parse_fonts("{\"f\": {\"fallback\": \"g\", \"glyphs\": {\"A\": \"M 0 0 L 1 1\"}}, \"g\": {\"glyphs\": {}}}").unwrap();
        assert_eq!(with_option(&fonts[0], "space_width", Some("0.4".into())).options, [("fallback".to_string(), "\"g\"".to_string()), ("space_width".to_string(), "0.4".to_string())]);
        assert!(with_option(&fonts[0], "fallback", None).options.is_empty());
    }

    #[test]
    fn links_and_references_are_read_and_written_as_the_file_has_them() {
        let font = parse_font("f", GLYPHSET).unwrap();
        assert_eq!(font.glyphs.iter().map(|g| g.link.as_ref().map(|l| l.from.as_str())).collect::<Vec<_>>(), [None, Some("d"), Some("b")]);
        assert_eq!(font.glyphs[2].link, Some(GlyphLink { from: "b".into(), place: Placement { moved: Some([0.0, 0.5]), turn: Some(90.0), ..Placement::default() }, add: Some("M 0 0 L 0.1 0".into()) }));
        assert_eq!(serialize_font(&font), GLYPHSET);
        assert_eq!(check_fonts(&[font]), Vec::new());
    }

    #[test]
    fn a_linked_glyph_is_drawn_as_its_parent_placed_with_its_own_strokes() {
        let font = parse_font("f", GLYPHSET).unwrap();
        let drawn = drawn_glyphs(&font);
        let data = |key: &str| drawn[key].as_ref().unwrap().iter().map(|p| format_path(p)).collect::<Vec<_>>();
        assert_eq!(data("b"), ["M -0.5 -1 L -0.5 0", "M -0.4 -1 L -0.4 0"]);
        // Turned clockwise (y down), then moved; its own strokes where they
        // are.
        assert_eq!(data("p")[0], "M 1 0 L 0 0 M 0 0 L 0.1 0");
        assert_eq!(linked_to(&font, "d"), BTreeSet::from(["d".to_string(), "b".to_string(), "p".to_string()]));
    }

    #[test]
    fn links_that_go_nowhere_or_loop_are_reported_as_the_engine_reports_them() {
        let font = parse_font("f", "{\"glyphs\": {\"a\": {\"from\": \"b\"}, \"b\": {\"from\": \"a\"}, \"c\": {\"from\": \"z\"}, \"e\": {\"from\": \"c\", \"scale\": [0, 1]}}}").unwrap();
        let messages: Vec<String> = check_fonts(std::slice::from_ref(&font)).into_iter().map(|p| p.message).collect();
        assert_eq!(messages, [
            "glyphs are linked in a loop: a -> b -> a",
            "glyphs are linked in a loop: b -> a -> b",
            "glyph 'c' is linked to 'z', which isn't a glyph",
            "glyph 'e': a scale can't be 0",
        ]);
        let drawn = drawn_glyphs(&font);
        assert_eq!(drawn["a"].as_ref().unwrap_err(), "glyphs are linked in a loop: a -> b -> a");
        assert_eq!(drawn["c"].as_ref().unwrap_err(), "'c' is linked to 'z', which isn't a glyph");
        assert!(parse_font("f", "{\"glyphs\": {\"a\": {\"from\": \"b\", \"rotate\": 3}}}").unwrap_err().contains("'rotate' isn't one of"));
        assert!(parse_font("f", "{\"references\": {\"z\": {\"image\": \"x\"}}, \"glyphs\": {}}").unwrap_err().contains("references gives 'z', which isn't a glyph"));
    }

    #[test]
    fn a_map_reads_back_into_a_placement_a_mirror_as_a_mirror() {
        assert_eq!(with_placement(&Placement::default(), &scale(-1.0, 1.0)), Placement { scale: Some([-1.0, 1.0]), ..Placement::default() });
        assert_eq!(with_placement(&Placement::default(), &scale(1.0, -1.0)), Placement { scale: Some([1.0, -1.0]), ..Placement::default() });
        let p = Placement { moved: Some([0.2, -0.1]), turn: Some(30.0), scale: Some([1.5, 0.5]), skew: Some(10.0) };
        let m = placement_affine(&p);
        let back = placement_affine(&with_placement(&Placement::default(), &m));
        for (a, b) in back.iter().zip(&m) {
            assert!((a - b).abs() < 1e-3);
        }
        assert_eq!(with_placement(&Placement::default(), &rotate(90.0)), Placement { turn: Some(90.0), ..Placement::default() });
    }

    #[test]
    fn what_fonts_rs_rejects_is_rejected() {
        let fonts = parse_fonts(r#"{
      "a": {"character_padding": -1, "space_width": 0, "fallback": "nope", "glyphs": {"A": [], "B": "L 0 0", "C": "M 0 0 A 1 1 0 0 0 1 1"}},
      "b": {"fallback": "c", "glyphs": {}},
      "c": {"fallback": "b", "glyphs": {}},
      "d": {"glyph_padding": {"Z": 0.1, ".": -1}, "glyphs": {".": "M 0 0 L 0 0.01"}},
      "e": {"glyph_padding": 0.2, "glyphs": {}},
      "f": {"joins": {"enter": "az", "leave": 1, "x_height": 0.3, "baseline": 0.2}, "glyphs": {"a": "M 0 0 L 1 0"}},
      "g": {"joins": {"enter": "a"}, "glyphs": {}}
    }"#).unwrap();
        let messages: Vec<String> = check_fonts(&fonts).into_iter().map(|p| p.message).collect();
        assert_eq!(messages, [
            "character_padding must be a number of at least 0, got -1",
            "space_width must be a positive number, got 0",
            "glyph 'A' has no variants",
            "glyph 'B': path data must start with a moveto, not 'L'",
            "glyph 'C': arcs ('A'/'a') aren't supported",
            "glyph_padding for '.' must be a number of at least 0, got -1",
            "glyph_padding gives 'Z', which isn't a glyph",
            "glyph_padding must map glyphs to numbers, got 0.2",
            "joins.enter gives 'z', which isn't a glyph",
            "joins.leave must be a string of glyphs, got 1",
            "joins.x_height and joins.baseline must be numbers, the x-height above (less than) the baseline, got 0.3 and 0.2",
            "joins must give enter, leave, x_height, baseline and may give leave_high, got {\"enter\": \"a\"}",
            "falls back to 'nope', which isn't a font",
            "fonts fall back in a loop: b -> c -> b",
            "fonts fall back in a loop: c -> b -> c",
        ]);
        assert_eq!(fallback_loop(&parse_fonts("{\"x\": {\"fallback\": \"x\", \"glyphs\": {}}}").unwrap(), "x"), Some(vec!["x".to_string(), "x".to_string()]));
    }
}
