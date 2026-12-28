//! Glyphsets (fonts, here): glyphs by character, with the settings text is
//! set with, loaded from the glyphset files (a journal's `glyphsets/` over
//! the library's `webapp/library/glyphsets/`, a file for each glyphset,
//! named for it: `copper.json` holds the glyphset `copper`):
//!
//! ```json
//! {
//!     "character_padding": 0.05,
//!     "space_width": 0.5,
//!     "fallback": "loche_upper",
//!     "glyph_padding": { ".": 0.2 },
//!     "glyphs": {
//!         "A": "M -0.6 -0.6 C ...",
//!         "a": ["M 0.4 -0.2 C ...", "M 0.5 -0.1 C ..."]
//!     }
//! }
//! ```
//!
//! - `glyphs` maps each character (or, in a set of symbols, each name) to
//!   SVG path data spanning about -1..1, y down, or to a list of variants,
//!   one of which is picked at random each time the character is set; or
//!   to another glyph of the glyphset, linked:
//!
//!   ```json
//!   "b": { "from": "d", "move": [0, 0], "turn": 0, "scale": [-1, 1], "skew": 0, "add": "M ..." }
//!   ```
//!
//!   A glyph (or a variant) can be in named parts, `{ "outline": "M ...",
//!   "eye": "M ..." }`, drawn as one but styled apart. A part named
//!   `fill`, or starting `fill_`, is laid flat in the glyph's colour, under
//!   its strokes, rather than drawn: its closed shapes, those inside others
//!   cutting holes in them.
//!
//!   A linked glyph is drawn as the glyph it's linked to (`from`, which may
//!   itself be linked), as that is now: each of its variants with every
//!   point `p` moved to `move + R(turn) K(skew) S(scale) p`, about the
//!   origin (turns clockwise and skews sideways in degrees, as the visual
//!   editor's edits do), then its own strokes, `add`, over each. All but
//!   `from` may be left out.
//! - `references` is the glyph editor's: a picture behind a glyph to draw
//!   over, `{ "A": { "image": "scan", "move", "turn", "scale", "skew",
//!   "opacity" } }`, a journal's `images/` picture fitted in -1..1 and
//!   transformed as a linked glyph is. The drawing ignores it.
//! - `character_padding` is room between neighbouring glyphs' outlines and
//!   `space_width` the width of a space, both in font sizes (default 0 and
//!   0.5). A tab is four spaces.
//! - `glyph_padding` gives glyphs more room than `character_padding`: the
//!   amount, in font sizes, added to it for each glyph listed. A lone dot
//!   needs it: drawn, its ink is as wide as the padding, so a full stop
//!   between letters (`page.tile`) is lost in them.
//! - `fallback` names a font to look in for characters this one hasn't.
//! - `joins` makes a cursive glyphset join up, each word written in one
//!   stroke, as handwriting is:
//!
//!   ```json
//!   "joins": { "enter": "abc…z", "leave": "abc…z", "leave_high": "bo", "x_height": -0.02, "baseline": 0.25 }
//!   ```
//!
//!   A glyph's first stroke runs from where it's entered to where it's
//!   left; dots, crossbars and other lifts come after. A glyph in `leave`
//!   joins on to the next when that's in `enter`: a stroke from its first
//!   stroke's end to the next's start, along both. Each variant is entered
//!   high or low, by whether its first stroke starts nearer the x-height
//!   or the baseline (heights in glyph units, y down), and a glyph after
//!   one in `leave_high` (default none) is drawn as a variant entered
//!   high, if it has one (an `r` after an `o`, say). Otherwise variants
//!   entered as its first are picked from. See `symbol::joined_paths`.
//!
//! Text is set with each glyph as close to the last as their outlines (the
//! convex hulls of their strokes, leant as they're drawn) allow, plus the
//! padding: see `symbol::Outline`. So a font can be leant into italics
//! (`Font::skew`, which scripts set) without opening up its spacing.
//!
//! A character is looked for as it is in the font and then its fallbacks,
//! then in the other case (so a font of capitals sets lowercase text in
//! capitals), and failing that drawn as the fallback glyph, `X` from the
//! `symbols` set, and reported (see `FontBook::missing_glyph_report`).

use rand::{Rng, RngCore};
use serde::Deserialize;
use std::cell::RefCell;
use std::collections::{BTreeMap, BTreeSet};
use std::rc::Rc;

use parry2d::math::Vec2;

use super::affine::Affine;
use super::hatch::FillRule;
use super::path_ops::{region_within, GLYPH_TOLERANCE};
use super::paths::StrokePath;
use super::symbol::{is_fill_part, Joins, Symbol, SymbolBase, SymbolType};

/// The built-in library's glyphsets directory. Resolved at build time, so
/// it's found whatever directory journalbuild (or a test) runs from.
pub const DEFAULT_GLYPHSETS: &str = concat!(env!("CARGO_MANIFEST_DIR"), "/webapp/library/glyphsets");

/// The fonts in directory `dir`, one `NAME.json` file each, as one font
/// file's text: `{ "NAME": <that file's font>, ... }`, sorted by name.
pub fn merge_font_dir(dir: &str) -> Result<String, String> {
    let mut files = Vec::new();
    for entry in std::fs::read_dir(dir).map_err(|e| format!("{}: {}", dir, e))? {
        let path = entry.map_err(|e| format!("{}: {}", dir, e))?.path();
        if path.extension().is_some_and(|ext| ext == "json") {
            files.push(path);
        }
    }
    files.sort();
    let mut merged = String::from("{");
    for (i, path) in files.iter().enumerate() {
        let name = path.file_stem().unwrap().to_string_lossy();
        let text = std::fs::read_to_string(path).map_err(|e| format!("{}: {}", path.display(), e))?;
        merged.push_str(if i == 0 { "\n" } else { ",\n" });
        merged.push_str(&format!("{:?}: {}", name, text.trim()));
    }
    merged.push_str("\n}\n");
    Ok(merged)
}

/// The glyph drawn for a character no font has: a font, and its glyph.
pub const FALLBACK_GLYPH: (&str, &str) = ("symbols", "X");

/// A space's width in fonts that don't give one, in font sizes.
pub const DEFAULT_SPACE_WIDTH: f32 = 0.5;

/// A tab, in spaces.
const TAB_SPACES: f32 = 4.0;

/// The base-27 balanced-ternary symbol for a character, from -13 to 13:
/// the 26 ASCII letters take the non-zero symbols (a..=m -> 1..=13,
/// n..=z -> -13..=-1, case-insensitively), and everything else (space,
/// digits, punctuation, non-ASCII letters) shares 0.
pub fn balanced_base27_symbol(c: char) -> i32 {
    if !c.is_ascii_alphabetic() {
        return 0;
    }
    let ordinal = (c.to_ascii_lowercase() as u8 - b'a') as i32;
    if ordinal < 13 {
        ordinal + 1
    } else {
        ordinal - 26
    }
}

#[derive(Deserialize)]
#[serde(deny_unknown_fields)]
struct FontEntry {
    #[serde(default)]
    character_padding: f32,
    #[serde(default = "default_space_width")]
    space_width: f32,
    fallback: Option<String>,
    #[serde(default)]
    glyph_padding: BTreeMap<String, f32>,
    joins: Option<JoinsEntry>,
    /// The glyph editor's pictures behind glyphs; checked, not drawn.
    #[serde(default)]
    references: BTreeMap<String, ReferenceEntry>,
    glyphs: BTreeMap<String, Variants>,
}

/// Where a linked glyph's parent, or a reference picture, is put: every
/// point `p` to `move + R(turn) K(skew) S(scale) p`, about the origin.
#[derive(Deserialize)]
#[serde(deny_unknown_fields)]
struct Placed {
    #[serde(default, rename = "move")]
    offset: [f32; 2],
    #[serde(default)]
    turn: f32,
    #[serde(default = "unit_scale")]
    scale: [f32; 2],
    #[serde(default)]
    skew: f32,
}

fn unit_scale() -> [f32; 2] {
    [1.0, 1.0]
}

impl Placed {
    fn check(&self) -> Result<(), String> {
        if self.offset.iter().chain(&self.scale).chain([&self.turn, &self.skew]).any(|v| !v.is_finite()) {
            return Err("every number should be finite".into());
        }
        if self.scale.contains(&0.0) {
            return Err("a scale can't be 0".into());
        }
        if self.skew.abs() >= 89.0 {
            return Err(format!("the skew should be under 89 degrees either way, got {}", self.skew));
        }
        Ok(())
    }
    fn affine(&self) -> Affine {
        Affine::scale(self.scale[0], self.scale[1])
            .then(&Affine::skew(self.skew))
            .then(&Affine::rotate(self.turn))
            .then(&Affine::translate(Vec2::new(self.offset[0], self.offset[1])))
    }
}

/// A glyph linked to another: its variants, placed, with strokes of its own.
#[derive(Deserialize)]
#[serde(deny_unknown_fields)]
struct LinkEntry {
    from: String,
    #[serde(default, rename = "move")]
    offset: [f32; 2],
    #[serde(default)]
    turn: f32,
    #[serde(default = "unit_scale")]
    scale: [f32; 2],
    #[serde(default)]
    skew: f32,
    add: Option<Variant>,
}

impl LinkEntry {
    fn placed(&self) -> Placed {
        Placed { offset: self.offset, turn: self.turn, scale: self.scale, skew: self.skew }
    }
}

/// A picture the glyph editor shows behind a glyph.
#[derive(Deserialize)]
#[serde(deny_unknown_fields)]
struct ReferenceEntry {
    image: String,
    #[serde(default, rename = "move")]
    offset: [f32; 2],
    #[serde(default)]
    turn: f32,
    #[serde(default = "unit_scale")]
    scale: [f32; 2],
    #[serde(default)]
    skew: f32,
    #[serde(default = "full_opacity")]
    opacity: f32,
}

fn full_opacity() -> f32 {
    1.0
}

impl ReferenceEntry {
    fn check(&self) -> Result<(), String> {
        if self.image.is_empty() {
            return Err("its image should be a picture's name".into());
        }
        if !(0.0..=1.0).contains(&self.opacity) {
            return Err(format!("its opacity should be from 0 to 1, got {}", self.opacity));
        }
        Placed { offset: self.offset, turn: self.turn, scale: self.scale, skew: self.skew }.check()
    }
}

/// A glyphset file's `joins`: which glyphs join, and the heights their
/// ends are told apart by.
#[derive(Deserialize)]
#[serde(deny_unknown_fields)]
struct JoinsEntry {
    enter: String,
    leave: String,
    #[serde(default)]
    leave_high: String,
    x_height: f32,
    baseline: f32,
}

fn default_space_width() -> f32 {
    DEFAULT_SPACE_WIDTH
}

#[derive(Deserialize)]
#[serde(untagged, expecting = "a glyph: path data, its parts ({ part name: path data }), a list of variants (each path data or parts), or a linked glyph, { \"from\", \"move\", \"turn\", \"scale\", \"skew\", \"add\" }")]
enum Variants {
    One(String),
    Many(Vec<Variant>),
    Linked(LinkEntry),
    Parts(BTreeMap<String, String>),
}

/// One variant of a glyph: its path data, or its parts' by name.
#[derive(Deserialize, Clone)]
#[serde(untagged, expecting = "a variant: path data, or its parts, { part name: path data }")]
enum Variant {
    Path(String),
    Parts(BTreeMap<String, String>),
}

/// A glyph's parts, by name, in name order; a glyph of one part has
/// "glyph" alone.
type Parts = BTreeMap<String, StrokePath>;

/// What a part can't be named: a linked glyph's keys.
const LINK_KEYS: [&str; 6] = ["from", "move", "turn", "scale", "skew", "add"];

/// A variant's parts, parsed.
fn variant_parts(key: &str, variant: &Variant) -> Result<Parts, String> {
    let parse = |data: &String| data.parse::<StrokePath>();
    match variant {
        Variant::Path(data) => Ok(BTreeMap::from([("glyph".to_string(), parse(data).map_err(|e| format!("glyph '{}': {}", key, e))?)])),
        Variant::Parts(parts) => {
            if parts.is_empty() {
                return Err(format!("glyph '{}' has a variant with no parts", key));
            }
            parts.iter().map(|(name, data)| {
                if name.is_empty() || LINK_KEYS.contains(&name.as_str()) {
                    return Err(format!("glyph '{}': a part can't be named '{}'", key, name));
                }
                Ok((name.clone(), parse(data).map_err(|e| format!("glyph '{}', part '{}': {}", key, name, e))?))
            }).collect()
        }
    }
}

/// A glyph's parts drawn (`fills` false) or laid flat (`fills` true, see
/// `symbol::is_fill_part`) as one path: each part's, in name order. A part
/// laid flat goes in as its inside (its closed shapes, those inside others
/// cutting holes in them), as rings inside by the nonzero rule, so where
/// such parts overlap they add up rather than cut holes in each other.
fn whole(parts: &Parts, fills: bool) -> StrokePath {
    let mut path = StrokePath::new();
    for (_, part) in parts.iter().filter(|(name, _)| is_fill_part(name) == fills) {
        path.append(if fills { region_within(part, FillRule::Holes, GLYPH_TOLERANCE) } else { part.clone() });
    }
    path
}

/// Glyph `key`'s variants' parts, a linked glyph's from the glyph it's
/// linked to (each glyph read once, into `done`); `seen` holds the links
/// followed to it, which mustn't loop.
fn glyph_paths<'a>(
    key: &'a str,
    glyphs: &'a BTreeMap<String, Variants>,
    done: &mut BTreeMap<&'a str, Vec<Parts>>,
    seen: &mut Vec<&'a str>,
) -> Result<Vec<Parts>, String> {
    if let Some(paths) = done.get(key) {
        return Ok(paths.clone());
    }
    if seen.contains(&key) {
        seen.push(key);
        return Err(format!("glyphs are linked in a loop: {}", seen.join(" -> ")));
    }
    let paths = match &glyphs[key] {
        Variants::One(data) => vec![variant_parts(key, &Variant::Path(data.clone()))?],
        Variants::Parts(parts) => vec![variant_parts(key, &Variant::Parts(parts.clone()))?],
        Variants::Many(data) if data.is_empty() => return Err(format!("glyph '{}' has no variants", key)),
        Variants::Many(data) => data.iter().map(|v| variant_parts(key, v)).collect::<Result<_, _>>()?,
        Variants::Linked(link) => {
            let Some((from, _)) = glyphs.get_key_value(&link.from) else {
                return Err(format!("glyph '{}' is linked to '{}', which isn't a glyph", key, link.from));
            };
            let placed = link.placed();
            placed.check().map_err(|e| format!("glyph '{}': {}", key, e))?;
            let add = link.add.as_ref().map(|v| variant_parts(key, v)).transpose()?;
            let affine = placed.affine();
            seen.push(key);
            let parents = glyph_paths(from, glyphs, done, seen)?;
            seen.pop();
            parents.into_iter().map(|mut parts| {
                for path in parts.values_mut() {
                    path.map_points(|p| affine.apply(p));
                }
                for (name, more) in add.iter().flatten() {
                    parts.entry(name.clone()).or_insert_with(StrokePath::new).append(more.clone());
                }
                parts
            }).collect()
        }
    };
    done.insert(key, paths.clone());
    Ok(paths)
}

/// A font's glyphs as loaded: every variant of each glyph, in file order.
#[derive(Debug)]
pub struct Glyphs {
    name: String,
    glyphs: BTreeMap<String, Vec<Rc<SymbolBase>>>,
    /// Room glyphs keep on top of the font's padding, in font sizes.
    padding: BTreeMap<String, f32>,
    /// Whether the file gives `joins`.
    joins: bool,
}

/// How a font turns characters into glyphs.
#[derive(Clone, Copy, Debug, PartialEq)]
pub enum Mapping {
    /// Each character is its own glyph.
    Characters,
    /// Each character is a base-27 balanced-ternary digit, the glyphs
    /// named `-13` to `13` (see `balanced_base27_symbol`).
    BalancedTernary,
}

/// A font as text is set in it: its glyphs, its settings (the file's,
/// unless changed), and what it falls back to.
#[derive(Clone, Debug)]
pub struct Font {
    glyphs: Rc<Glyphs>,
    /// Room between neighbouring glyphs, in font sizes.
    pub character_padding: f32,
    /// A space's width, in font sizes.
    pub space_width: f32,
    /// How far its glyphs lean, as italics do, in radians (see
    /// `Symbol::skew_rad`). It leans every glyph the font sets, its
    /// fallbacks' too.
    pub skew: f32,
    pub fallback: Option<Box<Font>>,
    pub mapping: Mapping,
    /// Whether its glyphs join up, for a glyphset with `joins`.
    pub joined: bool,
    /// Whether it sets lower case as small capitals: each letter's capital,
    /// `SMALL_CAPS` its size.
    pub small_caps: bool,
}

/// How big a small capital is, next to a capital: about as tall as the
/// x-height of a glyphset drawn to plain's metrics, a little over.
pub const SMALL_CAPS: f32 = 0.76;

/// The capital a lower case letter is set as in small capitals: one
/// character, its upper case, if it has one.
fn small_capital(c: char) -> Option<char> {
    if !c.is_lowercase() {
        return None;
    }
    let mut upper = c.to_uppercase();
    match (upper.next(), upper.next()) {
        (Some(u), None) if u != c => Some(u),
        _ => None,
    }
}

impl Font {
    pub fn name(&self) -> &str {
        &self.glyphs.name
    }
    /// The characters (or names) the font has glyphs for, sorted.
    pub fn characters(&self) -> Vec<String> {
        self.glyphs.glyphs.keys().cloned().collect()
    }
    /// Every variant of the glyph for `key`, padded as the font pads them,
    /// or `None` if the font hasn't one (its fallbacks aren't looked in).
    pub fn variants(&self, key: &str) -> Option<Vec<Symbol>> {
        self.glyphs.glyphs.get(key).map(|bases| bases.iter().map(|base| self.symbol(key, base)).collect())
    }
    /// The glyph `key` drawn as `base`, padded as the font pads it.
    fn symbol(&self, key: &str, base: &Rc<SymbolBase>) -> Symbol {
        let padding = self.character_padding + self.glyphs.padding.get(key).copied().unwrap_or(0.0);
        Symbol::new_default_from_base_rc(base.clone()).with_padding(padding).with_skew(self.skew).with_joined(self.joined)
    }
    /// Whether the font's glyphs can join: it has `joins`.
    pub fn joins(&self) -> bool {
        self.glyphs.joins
    }
    /// A font of other fonts' glyphs, each under a key of its own: for each
    /// `(key, font, glyph)`, `font`'s `glyph`, every variant, padded as
    /// `font` pads it. A symbol set's symbols can so come from several
    /// glyphsets, each keyed by its name. It joins nothing and falls back to
    /// nothing; a space is `space_width` wide.
    pub fn composed(name: &str, entries: &[(String, Font, String)], space_width: f32) -> Result<Font, String> {
        let mut glyphs = BTreeMap::new();
        let mut padding = BTreeMap::new();
        for (key, font, glyph) in entries {
            let bases = font.glyphs.glyphs.get(glyph).ok_or_else(|| format!("glyphset '{}' has no glyph '{}'", font.name(), glyph))?;
            glyphs.insert(key.clone(), bases.clone());
            padding.insert(key.clone(), font.character_padding + font.glyphs.padding.get(glyph).copied().unwrap_or(0.0));
        }
        Ok(Font {
            glyphs: Rc::new(Glyphs { name: name.to_string(), glyphs, padding, joins: false }),
            character_padding: 0.0,
            space_width,
            skew: 0.0,
            fallback: None,
            mapping: Mapping::Characters,
            joined: false,
            small_caps: false,
        })
    }
    /// This font and then its fallbacks, in order.
    fn chain(&self) -> impl Iterator<Item = &Font> {
        std::iter::successors(Some(self), |font| font.fallback.as_deref())
    }
    /// The first font in the chain with a glyph for `key`, and its variants.
    fn find(&self, key: &str) -> Option<(&Font, &[Rc<SymbolBase>])> {
        self.chain().find_map(|font| font.glyphs.glyphs.get(key).map(|bases| (font, bases.as_slice())))
    }
    /// A blank `spaces` spaces wide.
    pub fn blank(&self, spaces: f32) -> Symbol {
        // A font size is 2 glyph units.
        let width = 2.0 * self.space_width * spaces;
        Symbol::new_default_from_base_rc(Rc::new(SymbolBase::new(SymbolType::Blank(width, 1.0))))
    }
    /// The glyphs for `text`, a variant picked with `rng` where a glyph has
    /// several. Characters with no glyph anywhere are drawn with `book`'s
    /// fallback glyph, and recorded there.
    pub fn build(&self, text: &str, book: &FontBook, rng: &mut dyn RngCore) -> Vec<Symbol> {
        // Whether the last glyph was left high, if it joins on.
        let mut left_high = None;
        text.chars().map(|c| {
            // In small capitals, a lower case letter is its capital, smaller.
            let small = self.small_caps.then(|| small_capital(c)).flatten();
            let mut glyph = self.glyph_for(small.unwrap_or(c), book, rng, left_high);
            left_high = glyph.joins().filter(|j| j.leaves && glyph.joined()).map(|j| j.exit_high);
            if small.is_some() {
                glyph.scale_by(SMALL_CAPS);
            }
            if glyph.is_blank() { glyph } else { glyph.with_skew(self.skew) }
        }).collect()
    }
    fn glyph_for(&self, c: char, book: &FontBook, rng: &mut dyn RngCore, left_high: Option<bool>) -> Symbol {
        if self.mapping == Mapping::BalancedTernary {
            let key = balanced_base27_symbol(c).to_string();
            return match self.find(&key) {
                Some((font, bases)) => font.symbol(&key, &bases[0]),
                None => book.fallback_symbol(c, &[self.tried(&key)]),
            };
        }
        match c {
            ' ' | '\n' => return self.blank(1.0),
            '\t' => return self.blank(TAB_SPACES),
            c if c.is_whitespace() => return book.fallback_symbol(c, &[]),
            _ => {}
        }
        // As it is, then in the other case.
        let mut keys = vec![c.to_string()];
        let other: String = if c.is_lowercase() { c.to_uppercase().collect() } else { c.to_lowercase().collect() };
        if other.chars().count() == 1 && other != keys[0] {
            keys.push(other);
        }
        for key in &keys {
            if let Some((font, bases)) = self.find(key) {
                let bases = font.joining(bases, left_high);
                // Always drawn from rng, one variant or many, so a font
                // gaining variants doesn't shift every pick after it.
                return font.symbol(key, bases[rng.random_range(0..bases.len())]);
            }
        }
        let tried: Vec<String> = keys.iter().flat_map(|key| self.chain().map(move |font| font.tried(key))).collect();
        book.fallback_symbol(c, &tried)
    }
    /// The variants to pick from after a glyph left high or low (or
    /// neither, `None`): those entered as it was left, if this glyph joins
    /// on, or else as the first variant is; all of them if none are, or
    /// the font doesn't join.
    fn joining<'b>(&self, bases: &'b [Rc<SymbolBase>], left_high: Option<bool>) -> Vec<&'b Rc<SymbolBase>> {
        let all = || bases.iter().collect();
        let Some(first) = bases[0].joins() else { return all() };
        let high = match left_high {
            Some(high) if first.enters && self.joined => high,
            _ => first.entry_high,
        };
        let matching: Vec<_> = bases.iter().filter(|b| b.joins().is_some_and(|j| j.entry_high == high)).collect();
        if matching.is_empty() { all() } else { matching }
    }
    fn tried(&self, key: &str) -> String {
        format!("{} '{}'", self.name(), key)
    }
}

/// A character that had no glyph and was drawn with the fallback instead.
#[derive(Clone, Debug, Default, PartialEq)]
pub struct MissingGlyph {
    /// Fonts and glyphs that were looked for, in order.
    pub tried: Vec<String>,
    /// How many times it was drawn with the fallback.
    pub count: usize,
}

/// Every font in a font file, and the characters drawn with the fallback
/// glyph because no font had them.
#[derive(Debug)]
pub struct FontBook {
    fonts: BTreeMap<String, Font>,
    missing: RefCell<BTreeMap<char, MissingGlyph>>,
    /// The glyphsets scripts have looked up, their fallbacks included.
    used: RefCell<BTreeSet<String>>,
}

impl FontBook {
    /// Load the fonts in `path`: a directory of font files, one font each
    /// and named for its file (`plain.json`), or a single file with every
    /// font in it, by name.
    pub fn from_file(path: &str) -> Result<FontBook, String> {
        if std::path::Path::new(path).is_dir() {
            return Self::from_bytes(merge_font_dir(path)?.as_bytes());
        }
        let bytes = std::fs::read(path).map_err(|e| e.to_string())?;
        Self::from_bytes(&bytes)
    }
    pub fn from_bytes(bytes: &[u8]) -> Result<FontBook, String> {
        let entries: BTreeMap<String, FontEntry> = serde_json::from_slice(bytes).map_err(|e| e.to_string())?;
        Self::from_entries(entries)
    }
    /// Load glyphset files, one glyphset each: (name, path, text). Errors
    /// in a file name its path.
    pub fn from_files(files: Vec<(String, String, String)>) -> Result<FontBook, String> {
        let entries = files.into_iter()
            .map(|(name, path, text)| serde_json::from_str(&text).map(|entry| (name, entry)).map_err(|e| format!("{}: {}", path, e)))
            .collect::<Result<BTreeMap<String, FontEntry>, String>>()?;
        Self::from_entries(entries)
    }
    fn from_entries(entries: BTreeMap<String, FontEntry>) -> Result<FontBook, String> {
        let mut loaded: BTreeMap<String, (Rc<Glyphs>, &FontEntry)> = BTreeMap::new();
        for (name, entry) in &entries {
            let bad = |what: String| format!("font '{}': {}", name, what);
            if !(entry.character_padding.is_finite() && entry.character_padding >= 0.0) {
                return Err(bad(format!("character_padding must be a number of at least 0, got {}", entry.character_padding)));
            }
            if !(entry.space_width.is_finite() && entry.space_width > 0.0) {
                return Err(bad(format!("space_width must be a positive number, got {}", entry.space_width)));
            }
            if let Some(fallback) = &entry.fallback
                && !entries.contains_key(fallback) {
                return Err(bad(format!("falls back to '{}', which isn't a font", fallback)));
            }
            for (key, extra) in &entry.glyph_padding {
                if !entry.glyphs.contains_key(key) {
                    return Err(bad(format!("glyph_padding gives '{}', which isn't a glyph", key)));
                }
                if !(extra.is_finite() && *extra >= 0.0) {
                    return Err(bad(format!("glyph_padding for '{}' must be a number of at least 0, got {}", key, extra)));
                }
            }
            if let Some(joins) = &entry.joins {
                for (what, chars) in [("enter", &joins.enter), ("leave", &joins.leave), ("leave_high", &joins.leave_high)] {
                    if let Some(c) = chars.chars().find(|c| !entry.glyphs.contains_key(&c.to_string())) {
                        return Err(bad(format!("joins.{} gives '{}', which isn't a glyph", what, c)));
                    }
                }
                if !(joins.x_height.is_finite() && joins.baseline.is_finite() && joins.x_height < joins.baseline) {
                    return Err(bad(format!("joins.x_height and joins.baseline must be numbers, the x-height above (less than) the baseline, got {} and {}", joins.x_height, joins.baseline)));
                }
            }
            for (key, reference) in &entry.references {
                if !entry.glyphs.contains_key(key) {
                    return Err(bad(format!("references gives '{}', which isn't a glyph", key)));
                }
                reference.check().map_err(|e| bad(format!("the reference for '{}': {}", key, e)))?;
            }
            let mut glyphs = BTreeMap::new();
            let mut done = BTreeMap::new();
            for key in entry.glyphs.keys() {
                let paths = glyph_paths(key, &entry.glyphs, &mut done, &mut Vec::new()).map_err(bad)?;
                let bases = paths.into_iter().map(|parts| {
                    let (path, fills) = (whole(&parts, false), whole(&parts, true));
                    let ends = entry.joins.as_ref().and_then(|joins| path.subpaths().first().and_then(|first| {
                        let points: Vec<_> = first.commands().iter().filter_map(|c| c.ending_point()).collect();
                        let high = |y: f32| (y - joins.x_height).abs() < (y - joins.baseline).abs();
                        Some(Joins {
                            enters: joins.enter.contains(key.as_str()),
                            leaves: joins.leave.contains(key.as_str()),
                            entry_high: high(points.first()?.y),
                            exit_high: joins.leave_high.contains(key.as_str()),
                            x_height: joins.baseline - joins.x_height,
                        })
                    }));
                    // a glyph of one part, "glyph", keeps none
                    let named = if parts.len() == 1 && parts.contains_key("glyph") { Vec::new() } else { parts.into_iter().collect() };
                    Rc::new(SymbolBase::new(SymbolType::Pathed(path)).with_joins(ends).with_parts(named).with_fills(fills))
                }).collect();
                glyphs.insert(key.clone(), bases);
            }
            loaded.insert(name.clone(), (Rc::new(Glyphs { name: name.clone(), glyphs, padding: entry.glyph_padding.clone(), joins: entry.joins.is_some() }), entry));
        }
        // Fonts with their fallbacks, which mustn't loop.
        fn resolve(name: &str, loaded: &BTreeMap<String, (Rc<Glyphs>, &FontEntry)>, seen: &mut Vec<String>) -> Result<Font, String> {
            if seen.iter().any(|s| s == name) {
                seen.push(name.to_string());
                return Err(format!("fonts fall back in a loop: {}", seen.join(" -> ")));
            }
            seen.push(name.to_string());
            let (glyphs, entry) = &loaded[name];
            let fallback = entry.fallback.as_deref().map(|f| resolve(f, loaded, seen).map(Box::new)).transpose()?;
            Ok(Font {
                glyphs: glyphs.clone(),
                character_padding: entry.character_padding,
                space_width: entry.space_width,
                skew: 0.0,
                fallback,
                mapping: Mapping::Characters,
                joined: entry.joins.is_some(),
                small_caps: false,
            })
        }
        let fonts = loaded.keys().map(|name| Ok((name.clone(), resolve(name, &loaded, &mut Vec::new())?)))
            .collect::<Result<_, String>>()?;
        Ok(FontBook { fonts, missing: RefCell::default(), used: RefCell::default() })
    }
    /// Every font's name, sorted.
    pub fn names(&self) -> Vec<String> {
        self.fonts.keys().cloned().collect()
    }
    /// A font as the file sets it.
    pub fn font(&self, name: &str) -> Option<Font> {
        let font = self.fonts.get(name).cloned()?;
        let mut used = self.used.borrow_mut();
        let mut next = Some(&font);
        while let Some(f) = next {
            used.insert(f.name().to_string());
            next = f.fallback.as_deref();
        }
        drop(used);
        Some(font)
    }
    /// The glyphsets looked up so far, by `font` or for the fallback glyph:
    /// what a journal uses.
    pub fn used(&self) -> BTreeSet<String> {
        self.used.borrow().clone()
    }
    /// The fallback glyph for a character no glyph was found for (`X`, or a
    /// built-in cross if the file has none), so a missing glyph never stops
    /// a render. Records the substitution for `missing_glyphs`, along with
    /// the fonts and glyphs that were `tried`.
    pub fn fallback_symbol(&self, c: char, tried: &[String]) -> Symbol {
        let mut missing = self.missing.borrow_mut();
        let entry = missing.entry(c).or_default();
        entry.count += 1;
        for key in tried {
            if !entry.tried.contains(key) {
                entry.tried.push(key.clone());
            }
        }
        let (font, key) = FALLBACK_GLYPH;
        self.used.borrow_mut().insert(font.to_string());
        let base = self.fonts.get(font).and_then(|f| f.glyphs.glyphs.get(key)).map(|bases| bases[0].clone()).unwrap_or_else(|| {
            let cross = StrokePath::new()
                .move_to(-1.0, -1.0).line_to(1.0, 1.0)
                .move_to(-1.0, 1.0).line_to(1.0, -1.0);
            Rc::new(SymbolBase::new(SymbolType::Pathed(cross)))
        });
        Symbol::new_default_from_base_rc(base)
    }
    /// Every character drawn with the fallback glyph so far.
    pub fn missing_glyphs(&self) -> BTreeMap<char, MissingGlyph> {
        self.missing.borrow().clone()
    }
    /// A one-line summary of `missing_glyphs`, or `None` if there were none.
    pub fn missing_glyph_report(&self) -> Option<String> {
        let missing = self.missing.borrow();
        if missing.is_empty() {
            return None;
        }
        let details: Vec<String> = missing.iter().map(|(c, glyph)| {
            let tried = if glyph.tried.is_empty() {
                String::new()
            } else {
                format!(" (tried {})", glyph.tried.join(", "))
            };
            format!("{:?} x{}{}", c, glyph.count, tried)
        }).collect();
        Some(format!(
            "{} character(s) had no glyph and were drawn as {}: {}",
            missing.len(), FALLBACK_GLYPH.1, details.join("; "),
        ))
    }
}

#[cfg(test)]
mod cursive_tests;

#[cfg(test)]
mod tests {
    use super::*;
    use rand::SeedableRng;
    use rand::rngs::StdRng;

    const LINE: &str = "M -0.5 -1 L 0.5 1";

    fn book(json: &str) -> FontBook {
        FontBook::from_bytes(json.as_bytes()).expect("font file should load")
    }

    fn keys(font: &Font, text: &str, book: &FontBook) -> Vec<String> {
        // Which glyph each character got, by its width (each test glyph is
        // a different width).
        font.build(text, book, &mut StdRng::seed_from_u64(1)).iter()
            .map(|s| format!("{:.2}", s.hull_aabb().extents().x)).collect()
    }

    #[test]
    fn letters_take_the_nonzero_base27_symbols() {
        assert_eq!(balanced_base27_symbol('a'), 1);
        assert_eq!(balanced_base27_symbol('m'), 13);
        assert_eq!(balanced_base27_symbol('n'), -13);
        assert_eq!(balanced_base27_symbol('z'), -1);
        assert_eq!(balanced_base27_symbol('Q'), balanced_base27_symbol('q'));
        let all: std::collections::HashSet<i32> = ('a'..='z').map(balanced_base27_symbol).collect();
        assert_eq!(all.len(), 26);
        assert!(all.iter().all(|&v| v != 0 && (-13..=13).contains(&v)));
        for c in [' ', '\n', '7', '.', ',', '\'', 'é', 'ß', 'λ'] {
            assert_eq!(balanced_base27_symbol(c), 0, "{:?}", c);
        }
    }

    #[test]
    fn characters_are_found_as_they_are_then_in_fallbacks_then_the_other_case() {
        // caps has only capitals; lower falls back to caps. Glyph widths
        // tell them apart: caps' are about 0.2 wide, lower's 0.4.
        let b = book(r#"{
            "caps": { "glyphs": { "A": "M -0.1 0 L 0.1 0", "B": "M -0.1 0 L 0.1 0" } },
            "lower": { "fallback": "caps", "glyphs": { "a": "M -0.2 0 L 0.2 0", "c": "M -0.2 0 L 0.2 0" } }
        }"#);
        let (caps, lower) = (b.font("caps").unwrap(), b.font("lower").unwrap());
        // A capital font sets lowercase text in capitals.
        assert_eq!(keys(&caps, "aB", &b), ["0.19", "0.19"]);
        // 'A' is in the fallback as it is, before 'a' in lower.
        assert_eq!(keys(&lower, "aAbC", &b), ["0.39", "0.19", "0.19", "0.39"]);
        assert_eq!(lower.name(), "lower");
        assert_eq!(caps.characters(), ["A", "B"]);
        assert!(b.missing_glyphs().is_empty());
    }

    #[test]
    fn joined_glyphs_are_entered_as_the_last_was_left() {
        // a is left high; b is entered low (0.4 wide) or high (0.6 wide).
        let b = book(r#"{ "j": {
            "joins": { "enter": "ab", "leave": "ab", "leave_high": "a", "x_height": -0.5, "baseline": 0.5 },
            "glyphs": { "a": "M -0.5 0.5 L 0.5 -0.5", "b": ["M -0.2 0.5 L 0.2 0.5", "M -0.3 -0.5 L 0.3 0.5"] }
        } }"#);
        let mut j = b.font("j").unwrap();
        assert!(j.joined && j.joins());
        // Low as its first variant at the start, high after a.
        assert_eq!(keys(&j, "babb", &b), ["0.39", "0.99", "0.59", "0.39"]);
        // Unjoined, as its first.
        j.joined = false;
        assert_eq!(keys(&j, "bab", &b), ["0.39", "0.99", "0.39"]);
        assert!(b.font("j").unwrap().build("ab", &b, &mut StdRng::seed_from_u64(1))[1].joined());
    }

    #[test]
    fn joins_are_checked() {
        for (json, error) in [
            (r#"{ "f": { "joins": { "enter": "az", "leave": "", "x_height": 0, "baseline": 1 }, "glyphs": { "a": "M 0 0 L 1 0" } } }"#, "joins.enter gives 'z', which isn't a glyph"),
            (r#"{ "f": { "joins": { "enter": "", "leave": "", "x_height": 1, "baseline": 0 }, "glyphs": {} } }"#, "the x-height above (less than) the baseline"),
            (r#"{ "f": { "joins": { "enter": "" }, "glyphs": {} } }"#, "missing field"),
        ] {
            let err = FontBook::from_bytes(json.as_bytes()).unwrap_err();
            assert!(err.contains(error), "{}", err);
        }
        // A glyphset without joins doesn't join.
        let b = book(&format!(r#"{{ "f": {{ "glyphs": {{ "a": "{}" }} }} }}"#, LINE));
        assert!(!b.font("f").unwrap().joined);
    }

    #[test]
    fn padding_and_spaces_follow_the_font() {
        let b = book(&format!(r#"{{ "f": {{ "character_padding": 0.25, "space_width": 0.3, "glyphs": {{ "a": "{}" }} }} }}"#, LINE));
        let mut f = b.font("f").unwrap();
        let built = f.build("a \t", &b, &mut StdRng::seed_from_u64(1));
        // The line is 1 unit wide, and a quarter of a font size of padding
        // is a quarter of a unit each side.
        assert!((built[0].hull_aabb().extents().x - 1.5).abs() < 0.03, "{:?}", built[0].hull_aabb());
        assert!((built[1].hull_aabb().extents().x - 0.6).abs() < 1e-5);
        assert!((built[2].hull_aabb().extents().x - 2.4).abs() < 1e-5);
        // Changed settings are used from then on.
        f.character_padding = 0.0;
        f.space_width = 1.0;
        let built = f.build("a ", &b, &mut StdRng::seed_from_u64(1));
        assert!((built[0].hull_aabb().extents().x - 1.0).abs() < 0.03);
        assert!((built[1].hull_aabb().extents().x - 2.0).abs() < 1e-5);
    }

    #[test]
    fn listed_glyphs_get_more_padding() {
        let b = book(&format!(r#"{{ "f": {{ "character_padding": 0.25, "glyph_padding": {{ "b": 0.5 }}, "glyphs": {{ "a": "{0}", "b": "{0}" }} }} }}"#, LINE));
        let f = b.font("f").unwrap();
        let built = f.build("ab", &b, &mut StdRng::seed_from_u64(1));
        assert!((built[0].hull_aabb().extents().x - 1.5).abs() < 0.03, "{:?}", built[0].hull_aabb());
        assert!((built[1].hull_aabb().extents().x - 2.5).abs() < 0.03, "{:?}", built[1].hull_aabb());
        assert!((f.variants("b").unwrap()[0].hull_aabb().extents().x - 2.5).abs() < 0.03);
        for (json, error) in [
            (r#"{ "f": { "glyph_padding": { "z": 0.1 }, "glyphs": {} } }"#, "glyph_padding gives 'z', which isn't a glyph"),
            (r#"{ "f": { "glyph_padding": { "a": -1 }, "glyphs": { "a": "M 0 0 L 1 0" } } }"#, "glyph_padding for 'a' must be"),
        ] {
            let e = FontBook::from_bytes(json.as_bytes()).unwrap_err();
            assert!(e.contains(error), "{}", e);
        }
    }

    #[test]
    fn a_skewed_font_leans_every_glyph_it_sets() {
        let b = book(r#"{
            "caps": { "glyphs": { "A": "M -0.1 0 L 0.1 0" } },
            "lower": { "fallback": "caps", "glyphs": { "a": "M -0.2 0 L 0.2 0" } }
        }"#);
        let mut lower = b.font("lower").unwrap();
        lower.skew = 0.2;
        let built = lower.build("aA ", &b, &mut StdRng::seed_from_u64(1));
        // Its fallback's glyphs too, but not spaces, which have no strokes.
        assert_eq!(built.iter().map(|g| g.skew_rad()).collect::<Vec<_>>(), [0.2, 0.2, 0.0]);
        assert_eq!(lower.variants("a").unwrap()[0].skew_rad(), 0.2);
        // The font it falls back to sets its own text upright.
        assert_eq!(b.font("caps").unwrap().build("A", &b, &mut StdRng::seed_from_u64(1))[0].skew_rad(), 0.0);
    }

    #[test]
    fn variants_are_picked_with_the_generator() {
        let b = book(r#"{ "f": { "glyphs": { "a": ["M -0.1 0 L 0.1 0", "M -0.2 0 L 0.2 0", "M -0.3 0 L 0.3 0"] } } }"#);
        let f = b.font("f").unwrap();
        let picks: std::collections::HashSet<String> = keys(&f, &"a".repeat(40), &b).into_iter().collect();
        assert_eq!(picks.len(), 3);
        assert_eq!(keys(&f, "aaaa", &b), keys(&f, "aaaa", &b));
        assert_eq!(f.variants("a").unwrap().len(), 3);
        assert!(f.variants("b").is_none());
    }

    #[test]
    fn ternary_fonts_map_letters_to_digits() {
        let b = book(r#"{ "t": { "glyphs": { "1": "M -0.1 0 L 0.1 0", "0": "M -0.2 0 L 0.2 0", "-1": "M -0.3 0 L 0.3 0" } } }"#);
        let mut t = b.font("t").unwrap();
        t.mapping = Mapping::BalancedTernary;
        assert_eq!(keys(&t, "a z", &b), ["0.19", "0.39", "0.59"]);
    }

    #[test]
    fn missing_characters_are_drawn_as_x_and_recorded() {
        let b = book(r#"{
            "symbols": { "glyphs": { "X": "M -1 -1 L 1 1 M -1 1 L 1 -1" } },
            "caps": { "glyphs": { "A": "M -0.1 0 L 0.1 0" } },
            "lower": { "fallback": "caps", "glyphs": { "a": "M -0.2 0 L 0.2 0" } }
        }"#);
        assert_eq!(b.missing_glyph_report(), None);
        let lower = b.font("lower").unwrap();
        lower.build("qq—", &b, &mut StdRng::seed_from_u64(1));
        let missing = b.missing_glyphs();
        assert_eq!(missing[&'q'], MissingGlyph { tried: vec!["lower 'q'".into(), "caps 'q'".into(), "lower 'Q'".into(), "caps 'Q'".into()], count: 2 });
        assert_eq!(missing[&'—'].count, 1);
        assert!(b.missing_glyph_report().unwrap().starts_with("2 character(s) had no glyph and were drawn as X: 'q' x2 (tried lower 'q'"));
        // Without an X, a built-in cross.
        assert!(!book("{}").fallback_symbol('q', &[]).is_blank());
    }

    #[test]
    fn bad_font_files_say_what_is_wrong() {
        for (json, want) in [
            (r#"{ "f": { "glyphs": { "a": "M 0 0 L 1" } } }"#, "font 'f': glyph 'a': 'L' expects more numbers"),
            (r#"{ "f": { "fallback": "g", "glyphs": {} } }"#, "font 'f': falls back to 'g', which isn't a font"),
            (r#"{ "f": { "fallback": "g", "glyphs": {} }, "g": { "fallback": "f", "glyphs": {} } }"#, "fonts fall back in a loop: f -> g -> f"),
            (r#"{ "f": { "character_padding": -1, "glyphs": {} } }"#, "font 'f': character_padding must be"),
            (r#"{ "f": { "space_width": 0, "glyphs": {} } }"#, "font 'f': space_width must be"),
            (r#"{ "f": { "glyphs": { "a": [] } } }"#, "font 'f': glyph 'a' has no variants"),
            (r#"{ "f": { "colour": 1, "glyphs": {} } }"#, "unknown field `colour`"),
        ] {
            let err = FontBook::from_bytes(json.as_bytes()).expect_err(json);
            assert!(err.contains(want), "{}: {}", want, err);
        }
    }

    /// Glyph `key`'s variants' points, rounded.
    fn points(font: &Font, key: &str) -> Vec<Vec<(f32, f32)>> {
        font.glyphs.glyphs[key].iter().map(|base| {
            let SymbolType::Pathed(path) = base.kind() else { panic!("{} isn't pathed", key) };
            path.commands().iter().filter_map(|c| c.ending_point()).map(|p| ((p.x * 1000.0).round() / 1000.0, (p.y * 1000.0).round() / 1000.0)).collect()
        }).collect()
    }

    #[test]
    fn linked_glyphs_are_their_parents_placed_with_strokes_of_their_own() {
        let b = book(r#"{ "f": { "glyphs": {
            "d": ["M 0.5 -1 L 0.5 0", "M 0.4 -1 L 0.4 0"],
            "b": { "from": "d", "scale": [-1, 1] },
            "p": { "from": "b", "turn": 90, "move": [0, 0.5], "add": "M 0 0 L 0.1 0" },
            "q": { "from": "d", "skew": 45, "scale": [2, 2] }
        } } }"#);
        let f = b.font("f").unwrap();
        // Every variant of the glyph it's linked to, as it is.
        assert_eq!(points(&f, "b"), [vec![(-0.5, -1.0), (-0.5, 0.0)], vec![(-0.4, -1.0), (-0.4, 0.0)]]);
        // Scaled, skewed, turned clockwise, then moved; its own strokes,
        // where they are, after.
        assert_eq!(points(&f, "p")[0], [(1.0, 0.0), (0.0, 0.0), (0.0, 0.0), (0.1, 0.0)]);
        assert_eq!(points(&f, "q")[0], [(-1.0, -2.0), (1.0, 0.0)]);
        for (json, want) in [
            (r#"{ "f": { "glyphs": { "a": { "from": "z" } } } }"#, "font 'f': glyph 'a' is linked to 'z', which isn't a glyph"),
            (r#"{ "f": { "glyphs": { "a": { "from": "b" }, "b": { "from": "c" }, "c": { "from": "a" } } } }"#, "glyphs are linked in a loop: a -> b -> c -> a"),
            (r#"{ "f": { "glyphs": { "a": "M 0 0 L 1 0", "b": { "from": "a", "scale": [0, 1] } } } }"#, "glyph 'b': a scale can't be 0"),
            (r#"{ "f": { "glyphs": { "a": "M 0 0 L 1 0", "b": { "from": "a", "add": "L 1" } } } }"#, "glyph 'b': path data must start with a moveto"),
            (r#"{ "f": { "glyphs": { "a": { "from": "a", "rotate": 1 } } } }"#, "a linked glyph"),
        ] {
            let err = FontBook::from_bytes(json.as_bytes()).expect_err(json);
            assert!(err.contains(want), "{}: {}", want, err);
        }
    }

    /// Each variant's parts' end points, by name, in glyph units (a glyph
    /// of scale 1 is placed at half size).
    fn part_points(font: &Font, key: &str) -> Vec<Vec<(String, Vec<(f32, f32)>)>> {
        font.variants(key).unwrap().iter().map(|g| g.placed_parts().into_iter().map(|(name, path)| {
            (name, path.commands().iter().filter_map(|c| c.ending_point()).map(|p| ((p.x * 2000.0).round() / 1000.0, (p.y * 2000.0).round() / 1000.0)).collect())
        }).collect()).collect()
    }

    #[test]
    fn glyphs_in_parts_are_drawn_whole_and_part_by_part() {
        let b = book(r#"{ "f": { "glyphs": {
            "a": { "outline": "M 0 0 L 1 0", "eye": "M 0 1 L 0 2" },
            "v": [{ "body": "M 0 0 L 1 0" }, "M 0 0 L 2 0"],
            "m": { "from": "a", "move": [1, 0], "add": { "eye": "M 5 5 L 6 5", "brow": "M 7 7 L 8 7" } },
            "n": { "from": "a", "add": "M 9 9 L 9 8" },
            "l": "M 0 0 L 3 0"
        } } }"#);
        let f = b.font("f").unwrap();
        let named = |pts: &[(f32, f32)]| pts.to_vec();
        // Its path is every part, in name order; its parts, by name.
        assert_eq!(points(&f, "a"), [vec![(0.0, 1.0), (0.0, 2.0), (0.0, 0.0), (1.0, 0.0)]]);
        assert_eq!(part_points(&f, "a"), [vec![("eye".to_string(), named(&[(0.0, 1.0), (0.0, 2.0)])), ("outline".to_string(), named(&[(0.0, 0.0), (1.0, 0.0)]))]]);
        // A glyph of path data is the one part "glyph", in each variant.
        assert_eq!(part_points(&f, "l"), [vec![("glyph".to_string(), named(&[(0.0, 0.0), (3.0, 0.0)]))]]);
        assert_eq!(part_points(&f, "v")[0][0].0, "body");
        assert_eq!(part_points(&f, "v")[1][0].0, "glyph");
        // A link moves every part; its own parts go in those of their
        // names, or are new.
        assert_eq!(part_points(&f, "m"), [vec![
            ("brow".to_string(), named(&[(7.0, 7.0), (8.0, 7.0)])),
            ("eye".to_string(), named(&[(1.0, 1.0), (1.0, 2.0), (5.0, 5.0), (6.0, 5.0)])),
            ("outline".to_string(), named(&[(1.0, 0.0), (2.0, 0.0)])),
        ]]);
        assert_eq!(part_points(&f, "n")[0].iter().map(|(n, _)| n.as_str()).collect::<Vec<_>>(), ["eye", "glyph", "outline"]);
        for (json, want) in [
            (r#"{ "f": { "glyphs": { "a": {} } } }"#, "glyph 'a' has a variant with no parts"),
            (r#"{ "f": { "glyphs": { "a": { "from": "M 0 0", "eye": "M 0 0" } } } }"#, "glyph 'a': a part can't be named 'from'"),
            (r#"{ "f": { "glyphs": { "a": { "eye": "L 1 1" } } } }"#, "glyph 'a', part 'eye': path data must start with a moveto"),
            (r#"{ "f": { "glyphs": { "a": [{ "eye": 3 }] } } }"#, "a glyph: path data, its parts"),
        ] {
            let err = FontBook::from_bytes(json.as_bytes()).expect_err(json);
            assert!(err.contains(want), "{}: {}", want, err);
        }
    }

    #[test]
    fn parts_laid_flat_keep_their_curves_at_the_largest_sizes() {
        // A disc as wide as the font's size, set at 1000: its outline is
        // 500 from its middle, halfway along each of its lines too.
        let b = book(r#"{ "f": { "glyphs": { "o": { "fill": "M1 0C1 0.5523 0.5523 1 0 1C-0.5523 1 -1 0.5523 -1 0C-1 -0.5523 -0.5523 -1 0 -1C0.5523 -1 1 -0.5523 1 0Z" } } } }"#);
        let mut disc = b.font("f").unwrap().variants("o").unwrap().remove(0);
        disc.set_scale(1000.0);
        let ring = disc.placed_fills().unwrap().flattened(0.1).remove(0).0;
        for (a, b) in ring.iter().zip(ring.iter().cycle().skip(1)) {
            let out = ((*a + *b) / 2.0).length();
            assert!((out - 500.0).abs() < 0.25, "{} from the middle, {} lines round", out, ring.len());
        }
    }

    #[test]
    fn references_are_checked_and_not_drawn() {
        let b = book(r#"{ "f": { "references": { "a": { "image": "scan", "move": [0.1, 0], "scale": [2, 2], "opacity": 0.4 } }, "glyphs": { "a": "M 0 0 L 1 0" } } }"#);
        assert_eq!(points(&b.font("f").unwrap(), "a"), [vec![(0.0, 0.0), (1.0, 0.0)]]);
        for (json, want) in [
            (r#"{ "f": { "references": { "z": { "image": "scan" } }, "glyphs": {} } }"#, "references gives 'z', which isn't a glyph"),
            (r#"{ "f": { "references": { "a": { "image": "scan", "opacity": 2 } }, "glyphs": { "a": "M 0 0" } } }"#, "the reference for 'a': its opacity should be from 0 to 1"),
            (r#"{ "f": { "references": { "a": { "picture": "scan" } }, "glyphs": { "a": "M 0 0" } } }"#, "unknown field `picture`"),
        ] {
            let err = FontBook::from_bytes(json.as_bytes()).expect_err(json);
            assert!(err.contains(want), "{}: {}", want, err);
        }
    }

    #[test]
    fn the_repository_font_file_loads() {
        let b = FontBook::from_file(DEFAULT_GLYPHSETS).unwrap();
        for name in ["copper", "plain", "loche_upper", "loche_lower", "lang", "eldritch", "sharp_lower", "nivelia", "balanced_ternary", "symbols"] {
            assert!(b.font(name).is_some(), "{}", name);
        }
        assert_eq!(b.font("copper").unwrap().fallback.unwrap().name(), "loche_upper");
    }
}
