//! Page layers: the text frames, paths, glyphs and illustrations the
//! desktop editor (journaledit) places on an entry's pages, kept in its
//! edits file under `pages`, by page label, and drawn over each page once
//! the script has run.
//!
//! ```json
//! { "version": 1, "pages": { "page_0": { "layers": [
//!     { "id": "notes", "name": "Notes", "objects": [
//!         { "kind": "text", "id": "t1", "frame": { "box": [40, 60, 300, 200] }, "turn": 4,
//!           "text": { "body": "Lorem ipsum", "style": "plain_hand", "size": 22 } },
//!         { "kind": "text", "id": "t2", "frame": { "region": { "at": [420, 300], "margin": 12 } },
//!           "text": { "content": "story" } },
//!         { "kind": "path", "id": "p1", "d": "M 0 0 C 50 -40 100 40 150 0", "pen": { "color": "#7a1f1f" },
//!           "text": { "body": "along the way", "mode": "along" } },
//!         { "kind": "glyph", "id": "g1", "glyphset": "loche", "glyph": "A", "at": [80, 90], "size": 60 },
//!         { "kind": "illustration", "id": "i1", "name": "symbol_ring", "options": { "base": 7 }, "at": [300, 500] }
//!     ] } ] } } }
//! ```
//!
//! Each layer is a canvas added to its page, bottom layer first, its
//! objects drawn onto it in order, each from a seed of its own (its id's
//! hash), so no object's ink moves another's and the script's is as it
//! was. A text frame is a box, a path object of the page followed as it
//! is, or the free region of the page so far (everything beneath it,
//! hidden or not, so hiding never reflows anything) that holds a point.
//! Frames linked to one content item go on where the frame before them
//! stopped, in drawing order (page, layer, object), unless they start it
//! over. A glyph draws its glyphset's glyph as it is now; its reshaping
//! holds only while that's the glyph it was made from. Layers draw with
//! layers.rhai, which calls what scripts call. Problems are warned of and
//! reported; what can't be drawn isn't.

use parry2d::bounding_volume::Aabb;
use parry2d::math::Vec2 as PVec;
use rhai::{Dynamic, Map, Scope, AST, FLOAT};
use serde::{Deserialize, Serialize};
use std::collections::{BTreeMap, HashMap, HashSet};
use std::str::FromStr;

use super::canvas::CanvasData;
use super::edits::{placing, transform_strokes};
use super::entry::check_name;
use super::options::unwrap_runtime;
use super::random::Generator;
use super::{regions, Entry, JournalEngine, Page, Path, Vec2};
use crate::journal::affine::Affine;
use crate::journal::canvas::{parse_color, Canvas as JournalCanvas};
use crate::journal::fonts::FontBook;
use crate::journal::paths::StrokePath;
use crate::journal::stable_hash;
use crate::journal::typeset::Align;

/// The functions layers are drawn with.
const LAYERS_SCRIPT: &str = include_str!("layers.rhai");

/// The text style text and pens are in unless they say.
pub const DEFAULT_STYLE: &str = "plain_hand";
/// A glyph's size unless it says: its glyph scale, in page units.
pub const DEFAULT_GLYPH_SIZE: f32 = 40.0;
/// How far a region keeps from what's beneath it unless it says.
pub const DEFAULT_REGION_MARGIN: f32 = 10.0;
/// How a text object's text can wrap, as a paragraph style's `layout` takes it.
pub const LAYOUTS: [&str; 2] = ["words", "flat"];

/// The objects placed on one page, in layers, the bottom one first.
#[derive(Clone, Debug, Default, PartialEq, Serialize, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct PageLayers {
    #[serde(default)]
    pub layers: Vec<Layer>,
}

/// A layer: a canvas of objects over the page, drawn in order.
#[derive(Clone, Debug, PartialEq, Serialize, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct Layer {
    pub id: String,
    #[serde(default, skip_serializing_if = "String::is_empty")]
    pub name: String,
    /// Its objects are drawn hidden: there, beneath what's above, but not
    /// drawn.
    #[serde(default, skip_serializing_if = "is_false")]
    pub hidden: bool,
    /// The editor's own: its objects can't be picked on the page.
    #[serde(default, skip_serializing_if = "is_false")]
    pub locked: bool,
    #[serde(default)]
    pub objects: Vec<Object>,
}

/// A placed object.
#[derive(Clone, Debug, PartialEq, Serialize, Deserialize)]
#[serde(tag = "kind", rename_all = "lowercase")]
pub enum Object {
    Text(TextObject),
    Path(PathObject),
    Glyph(GlyphObject),
    Illustration(IllustrationObject),
}

/// Text in a frame.
#[derive(Clone, Debug, PartialEq, Serialize, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct TextObject {
    pub id: String,
    #[serde(default, skip_serializing_if = "is_false")]
    pub hidden: bool,
    #[serde(default, skip_serializing_if = "is_false")]
    pub locked: bool,
    pub frame: Frame,
    /// How far the frame and its text are turned together, clockwise, in
    /// degrees, about the frame's centre.
    #[serde(default, skip_serializing_if = "is_zero")]
    pub turn: f32,
    /// How far they're skewed, in degrees: further down goes further
    /// right.
    #[serde(default, skip_serializing_if = "is_zero")]
    pub skew: f32,
    pub text: TextBody,
}

/// Where a text frame's text goes.
#[derive(Clone, Debug, PartialEq, Serialize, Deserialize)]
#[serde(deny_unknown_fields, rename_all = "lowercase")]
pub enum Frame {
    /// A box, `[x, y, width, height]`.
    Box([f32; 4]),
    /// Inside a path object of the page, by its id, as it is.
    Path(String),
    /// The free region that holds a point.
    Region(RegionFrame),
}

/// The free region of the page so far that holds `at`, `margin` from what's
/// beneath it and in from the page's edges, parted where it's narrower
/// than `min_width`.
#[derive(Clone, Debug, PartialEq, Serialize, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct RegionFrame {
    pub at: [f32; 2],
    #[serde(default = "region_margin")]
    pub margin: f32,
    #[serde(default, skip_serializing_if = "is_zero")]
    pub min_width: f32,
}

/// A frame's or a path's text, and how it's set.
#[derive(Clone, Debug, PartialEq, Serialize, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct TextBody {
    /// The text itself; none for text linked to a content item.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub body: Option<String>,
    /// Whether `body` is marked up, as markdown() reads it.
    #[serde(default, skip_serializing_if = "is_false")]
    pub markdown: bool,
    /// A content item, `content/NAME.txt` or `.md`, in place of `body`.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub content: Option<String>,
    /// A frame linked to an item goes on from where the frame before it
    /// linked to the item stopped; false starts the item over.
    #[serde(default = "yes", skip_serializing_if = "is_true")]
    pub flow: bool,
    /// The text style it's in, `styles/NAME.json`.
    #[serde(default = "default_style", skip_serializing_if = "is_default_style")]
    pub style: String,
    /// Its glyph scale, in place of the style's.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub size: Option<f32>,
    /// Its ink, in place of the style's.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub color: Option<String>,
    /// In a frame: how lines are aligned, in place of the style's.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub align: Option<String>,
    /// In a frame: set as big as all of it fits, up to its size.
    #[serde(default, skip_serializing_if = "is_false")]
    pub fit: bool,
    /// How it wraps: `words`, kept whole, or `flat`, glyph by glyph. By
    /// default the style's, or words if the style doesn't say.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub layout: Option<String>,
    /// On a path: how it's set along it (default along).
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub mode: Option<PathTextMode>,
}

impl Default for TextBody {
    fn default() -> Self {
        TextBody {
            body: Some(String::new()), markdown: false, content: None, flow: true, style: DEFAULT_STYLE.to_string(),
            size: None, color: None, align: None, fit: false, layout: None, mode: None,
        }
    }
}

/// How text is set on a path.
#[derive(Clone, Copy, Debug, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "lowercase")]
pub enum PathTextMode {
    /// From its start, at its size, as far as it goes.
    Along,
    /// Sized to span the whole path.
    Fit,
    /// At its size, end to end until the path is full.
    Repeat,
}

impl PathTextMode {
    pub fn name(self) -> &'static str {
        match self {
            PathTextMode::Along => "along",
            PathTextMode::Fit => "fit",
            PathTextMode::Repeat => "repeat",
        }
    }
}

/// A path, drawn with a pen, and maybe text on it.
#[derive(Clone, Debug, PartialEq, Serialize, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct PathObject {
    pub id: String,
    #[serde(default, skip_serializing_if = "is_false")]
    pub hidden: bool,
    #[serde(default, skip_serializing_if = "is_false")]
    pub locked: bool,
    /// SVG path data, in page units.
    pub d: String,
    #[serde(default, skip_serializing_if = "Pen::is_default")]
    pub pen: Pen,
    /// Whether the pen draws it; false for a path that only carries text
    /// or makes a frame.
    #[serde(default = "yes", skip_serializing_if = "is_true")]
    pub drawn: bool,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub text: Option<TextBody>,
}

/// What a path or glyph is drawn in: a text style's ink and hand.
#[derive(Clone, Debug, PartialEq, Serialize, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct Pen {
    #[serde(default = "default_style", skip_serializing_if = "is_default_style")]
    pub style: String,
    /// Its ink, in place of the style's.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub color: Option<String>,
    /// Its brush size, in place of the style's.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub brush_size: Option<f32>,
}

impl Default for Pen {
    fn default() -> Self {
        Pen { style: DEFAULT_STYLE.to_string(), color: None, brush_size: None }
    }
}

/// A glyph of a glyphset, as the glyphset has it now, placed: each point
/// `p` of it (glyph units, about -1 to 1) at
/// `at + R(turn) K(skew) S(scale) (p size / 2)`.
#[derive(Clone, Debug, PartialEq, Serialize, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct GlyphObject {
    pub id: String,
    #[serde(default, skip_serializing_if = "is_false")]
    pub hidden: bool,
    #[serde(default, skip_serializing_if = "is_false")]
    pub locked: bool,
    pub glyphset: String,
    /// The glyph: a character, or a glyph's name.
    pub glyph: String,
    /// Which of its variants, from 0.
    #[serde(default, skip_serializing_if = "is_zero_usize")]
    pub variant: usize,
    pub at: [f32; 2],
    #[serde(default = "glyph_size")]
    pub size: f32,
    #[serde(default = "unscaled", skip_serializing_if = "is_unscaled")]
    pub scale: [f32; 2],
    #[serde(default, skip_serializing_if = "is_zero")]
    pub turn: f32,
    #[serde(default, skip_serializing_if = "is_zero")]
    pub skew: f32,
    #[serde(default, skip_serializing_if = "Pen::is_default")]
    pub pen: Pen,
    /// Its own shape in place of the glyph's, while the glyph is still the
    /// one it was made from.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub reshape: Option<Reshape>,
}

/// A glyph object's own shape: path data in glyph units, and the source
/// hash (see `source_hash`) of the glyph it was made from.
#[derive(Clone, Debug, PartialEq, Serialize, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct Reshape {
    pub d: String,
    pub from: String,
}

/// An illustration, drawn as `illustration(name, options).run(inputs)`
/// draws it, placed: each point `p` of the canvas it draws at
/// `at + R(turn) K(skew) S(scale) (p - C)`, `C` its bounds' centre (`at`
/// by default).
#[derive(Clone, Debug, PartialEq, Serialize, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct IllustrationObject {
    pub id: String,
    #[serde(default, skip_serializing_if = "is_false")]
    pub hidden: bool,
    #[serde(default, skip_serializing_if = "is_false")]
    pub locked: bool,
    pub name: String,
    /// Its options, over its defaults.
    #[serde(default, skip_serializing_if = "serde_json::Map::is_empty")]
    pub options: serde_json::Map<String, serde_json::Value>,
    /// Its inputs: values as lock files write them, or sources named as a
    /// chain file names them, `{ "$source": { "type": "style", "name": "old_hand" } }`.
    #[serde(default, skip_serializing_if = "serde_json::Map::is_empty")]
    pub inputs: serde_json::Map<String, serde_json::Value>,
    /// Inputs it isn't given come from its example(), not its fallbacks.
    #[serde(default, skip_serializing_if = "is_false")]
    pub example: bool,
    /// Which of the canvases it draws, from 0.
    #[serde(default, skip_serializing_if = "is_zero_usize")]
    pub canvas: usize,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub at: Option<[f32; 2]>,
    #[serde(default = "unscaled", skip_serializing_if = "is_unscaled")]
    pub scale: [f32; 2],
    #[serde(default, skip_serializing_if = "is_zero")]
    pub turn: f32,
    #[serde(default, skip_serializing_if = "is_zero")]
    pub skew: f32,
}

fn is_false(b: &bool) -> bool {
    !*b
}
fn is_true(b: &bool) -> bool {
    *b
}
fn yes() -> bool {
    true
}
fn is_zero(x: &f32) -> bool {
    *x == 0.0
}
fn is_zero_usize(n: &usize) -> bool {
    *n == 0
}
fn unscaled() -> [f32; 2] {
    [1.0, 1.0]
}
fn is_unscaled(s: &[f32; 2]) -> bool {
    *s == [1.0, 1.0]
}
fn is_default_style(style: &String) -> bool {
    style == DEFAULT_STYLE
}
fn default_style() -> String {
    DEFAULT_STYLE.to_string()
}
fn glyph_size() -> f32 {
    DEFAULT_GLYPH_SIZE
}
fn region_margin() -> f32 {
    DEFAULT_REGION_MARGIN
}

impl Object {
    pub fn id(&self) -> &str {
        match self {
            Object::Text(o) => &o.id,
            Object::Path(o) => &o.id,
            Object::Glyph(o) => &o.id,
            Object::Illustration(o) => &o.id,
        }
    }
    pub fn hidden(&self) -> bool {
        match self {
            Object::Text(o) => o.hidden,
            Object::Path(o) => o.hidden,
            Object::Glyph(o) => o.hidden,
            Object::Illustration(o) => o.hidden,
        }
    }
    pub fn locked(&self) -> bool {
        match self {
            Object::Text(o) => o.locked,
            Object::Path(o) => o.locked,
            Object::Glyph(o) => o.locked,
            Object::Illustration(o) => o.locked,
        }
    }
    /// What the file calls its kind.
    pub fn kind(&self) -> &'static str {
        match self {
            Object::Text(_) => "text",
            Object::Path(_) => "path",
            Object::Glyph(_) => "glyph",
            Object::Illustration(_) => "illustration",
        }
    }
}

/// Fails unless every number is finite.
fn finite(what: &str, numbers: &[f32]) -> Result<(), String> {
    if numbers.iter().all(|n| n.is_finite()) { Ok(()) } else { Err(format!("{}: every number should be finite", what)) }
}

fn check_transform(what: &str, scale: [f32; 2], turn: f32, skew: f32) -> Result<(), String> {
    finite(what, &[scale[0], scale[1], turn, skew])?;
    if scale.contains(&0.0) {
        return Err(format!("{}: a scale can't be 0", what));
    }
    if skew.abs() >= 89.0 {
        return Err(format!("{}: the skew should be under 89 degrees either way, got {}", what, skew));
    }
    Ok(())
}

fn check_path_data(what: &str, d: &str) -> Result<StrokePath, String> {
    let path = StrokePath::from_str(d).map_err(|e| format!("{}: its path data doesn't parse: {}", what, e))?;
    if !path.points_within().iter().all(|p| p.is_finite()) {
        return Err(format!("{}: its path data has a non-finite number", what));
    }
    Ok(path)
}

fn check_id(what: &str, id: &str, ids: &mut HashSet<String>) -> Result<(), String> {
    let ok = !id.is_empty() && id.chars().all(|c| c.is_ascii_alphanumeric() || c == '_' || c == '-');
    if !ok {
        return Err(format!("{} id '{}' should be letters, digits, '_' and '-'", what, id));
    }
    if !ids.insert(id.to_string()) {
        return Err(format!("the id '{}' is used twice; every layer and object needs one of its own", id));
    }
    Ok(())
}

impl Pen {
    fn is_default(&self) -> bool {
        *self == Pen::default()
    }
    fn check(&self, what: &str) -> Result<(), String> {
        if let Some(color) = &self.color {
            parse_color(color).map_err(|e| format!("{}: its pen's colour: {}", what, e))?;
        }
        if self.brush_size.is_some_and(|s| !(s > 0.0 && s.is_finite())) {
            return Err(format!("{}: its pen's brush size should be above 0", what));
        }
        Ok(())
    }
    fn to_map(&self) -> Map {
        let mut map = Map::new();
        map.insert("style".into(), self.style.clone().into());
        map.insert("color".into(), self.color.clone().map_or(Dynamic::UNIT, Dynamic::from));
        map.insert("brush_size".into(), self.brush_size.map_or(Dynamic::UNIT, |s| Dynamic::from_float(s as FLOAT)));
        map
    }
}

impl TextBody {
    fn check(&self, what: &str, on_path: bool) -> Result<(), String> {
        match (&self.body, &self.content) {
            (Some(_), Some(_)) => return Err(format!("{}: its text has a body and a content item; it takes one", what)),
            (None, None) => return Err(format!("{}: its text needs a body or a content item", what)),
            (None, Some(name)) => {
                if !super::content::resource_name(name) {
                    return Err(format!("{}: '{}' isn't a content name", what, name));
                }
                if self.markdown {
                    return Err(format!("{}: linked text is marked up as its file is (.md); 'markdown' is for a body", what));
                }
            }
            (Some(_), None) if !self.flow => return Err(format!("{}: 'flow' is for text linked to a content item", what)),
            _ => {}
        }
        if self.size.is_some_and(|s| !(s > 0.0 && s.is_finite())) {
            return Err(format!("{}: its text's size should be above 0", what));
        }
        if let Some(color) = &self.color {
            parse_color(color).map_err(|e| format!("{}: its text's colour: {}", what, e))?;
        }
        if let Some(align) = &self.align {
            if !Align::NAMES.contains(&align.as_str()) {
                return Err(format!("{}: unknown align '{}'; expected one of {}", what, align, Align::NAMES.join(", ")));
            }
        }
        if let Some(layout) = &self.layout {
            if !LAYOUTS.contains(&layout.as_str()) {
                return Err(format!("{}: unknown layout '{}'; expected one of {}", what, layout, LAYOUTS.join(", ")));
            }
        }
        if on_path {
            if self.align.is_some() || self.fit {
                return Err(format!("{}: 'align' and 'fit' are for text in a frame; a path's text takes a 'mode'", what));
            }
            if self.content.is_some() && !self.flow {
                return Err(format!("{}: 'flow' is for a frame's text", what));
            }
        } else if self.mode.is_some() {
            return Err(format!("{}: 'mode' is for text on a path", what));
        }
        Ok(())
    }
    /// What layers.rhai's `layer_look` takes.
    fn look(&self) -> Map {
        let mut map = Map::new();
        map.insert("style".into(), self.style.clone().into());
        map.insert("size".into(), self.size.map_or(Dynamic::UNIT, |s| Dynamic::from_float(s as FLOAT)));
        map.insert("color".into(), self.color.clone().map_or(Dynamic::UNIT, Dynamic::from));
        map.insert("align".into(), self.align.clone().map_or(Dynamic::UNIT, Dynamic::from));
        map.insert("fit".into(), self.fit.into());
        map.insert("layout".into(), self.layout.clone().map_or(Dynamic::UNIT, Dynamic::from));
        map
    }
}

impl PageLayers {
    /// Checks the layers of page `label`, their ids not among `ids`.
    pub(super) fn check(&self, label: &str, ids: &mut HashSet<String>) -> Result<(), String> {
        check_name("pages", Dynamic::from(label.to_string())).map_err(|e| e.to_string())?;
        for layer in &self.layers {
            check_id("a layer's", &layer.id, ids)?;
            for object in &layer.objects {
                check_id(&format!("a {}'s", object.kind()), object.id(), ids)?;
                let what = format!("page '{}', {} '{}'", label, object.kind(), object.id());
                match object {
                    Object::Text(t) => {
                        check_transform(&what, [1.0, 1.0], t.turn, t.skew)?;
                        match &t.frame {
                            Frame::Box(b) => {
                                finite(&what, b)?;
                                if !(b[2] > 0.0 && b[3] > 0.0) {
                                    return Err(format!("{}: its box needs a width and height above 0", what));
                                }
                            }
                            Frame::Path(id) if id.is_empty() => return Err(format!("{}: its frame names no path", what)),
                            Frame::Path(_) => {}
                            Frame::Region(r) => {
                                finite(&what, &[r.at[0], r.at[1], r.margin, r.min_width])?;
                                if r.margin < 0.0 || r.min_width < 0.0 {
                                    return Err(format!("{}: a region's margin and min_width can't be negative", what));
                                }
                            }
                        }
                        t.text.check(&what, false)?;
                    }
                    Object::Path(p) => {
                        check_path_data(&what, &p.d)?;
                        p.pen.check(&what)?;
                        if let Some(text) = &p.text {
                            text.check(&what, true)?;
                        }
                    }
                    Object::Glyph(g) => {
                        finite(&what, &[g.at[0], g.at[1], g.size])?;
                        if !(g.size > 0.0) {
                            return Err(format!("{}: its size should be above 0", what));
                        }
                        check_transform(&what, g.scale, g.turn, g.skew)?;
                        g.pen.check(&what)?;
                        if let Some(reshape) = &g.reshape {
                            check_path_data(&what, &reshape.d)?;
                        }
                    }
                    Object::Illustration(i) => {
                        if let Some(at) = i.at {
                            finite(&what, &at)?;
                        }
                        check_transform(&what, i.scale, i.turn, i.skew)?;
                    }
                }
            }
        }
        Ok(())
    }
}

/// What drawing the page layers came to.
#[derive(Clone, Debug, Default, PartialEq, Serialize)]
pub struct LayerReport {
    /// Each object, in drawing order.
    pub objects: Vec<ObjectReport>,
    /// Page labels with layers that name no page of the entry.
    pub lost_pages: Vec<String>,
}

impl LayerReport {
    pub fn object(&self, id: &str) -> Option<&ObjectReport> {
        self.objects.iter().find(|o| o.id == id)
    }
}

/// One object, as it was drawn.
#[derive(Clone, Debug, Default, PartialEq, Serialize)]
pub struct ObjectReport {
    pub id: String,
    /// The label of its page, and its layer's id.
    pub page: String,
    pub layer: String,
    /// Its own box, `[x, y, width, height]`, before it's turned, skewed or
    /// scaled: a text frame's (in page units), a path's, a glyph's shape's
    /// (in glyph units), or the bounds of what an illustration draws (in
    /// page units).
    pub local: Option<[f32; 4]>,
    /// That box's corners on the page, as its placing took them: top left,
    /// top right, bottom right, bottom left.
    pub corners: Option<[[f32; 2]; 4]>,
    /// A text frame's outline, as path data in page units, before it's
    /// turned or skewed: a region as it was found.
    pub outline: Option<String>,
    /// The bounds of its ink on the page, `[x, y, width, height]`.
    pub ink: Option<[f32; 4]>,
    /// For a frame linked to a content item: its place in the item's
    /// thread.
    pub thread: Option<ThreadPlace>,
    /// For text in a frame: how many characters didn't fit.
    pub overflow: Option<usize>,
    /// For text on a path: whether it ran past the path's end.
    pub past_end: bool,
    /// For a glyph: its glyph's source hash now (see `source_hash`).
    pub glyph_hash: Option<String>,
    /// For a glyph: its glyph's path now, in glyph units, as path data:
    /// what a reshaping starts from.
    pub source: Option<String>,
    /// For a glyph: whether its reshaping was dropped, its glyph having
    /// changed since.
    pub reshape_dropped: bool,
    /// Why it wasn't drawn, or was drawn other than it says.
    pub problem: Option<String>,
}

/// A frame's place in the thread of the content item it's linked to:
/// which frame it is, from 0, since the item last started.
#[derive(Clone, Debug, PartialEq, Serialize)]
pub struct ThreadPlace {
    pub content: String,
    pub index: usize,
}

/// A glyph's source path, as glyph objects draw it: variant `variant`
/// of glyph `glyph`, as glyphset `glyphset` of `book` has it now, in
/// glyph units (about -1 to 1, y down), leant as the glyphset leans it.
pub fn glyph_source(book: &FontBook, glyphset: &str, glyph: &str, variant: usize) -> Result<StrokePath, String> {
    let font = book.font(glyphset).ok_or_else(|| format!("there's no glyphset '{}'", glyphset))?;
    let variants = font.variants(glyph).ok_or_else(|| format!("glyphset '{}' has no glyph '{}'", glyphset, glyph))?;
    let count = variants.len();
    let mut symbol = variants.into_iter().nth(variant)
        .ok_or_else(|| format!("glyph '{}' of glyphset '{}' has {} variant{}, so there's no variant {}", glyph, glyphset, count, if count == 1 { "" } else { "s" }, variant))?;
    if symbol.is_blank() {
        return Err(format!("glyph '{}' of glyphset '{}' is a blank", glyph, glyphset));
    }
    // A glyph's path is drawn at half its scale.
    symbol.set_scale(2.0);
    Ok(symbol.placed_strokepath())
}

/// The hash a glyph object's reshaping keeps of the glyph it was made
/// from: its source path's, as 16 hex digits.
pub fn source_hash(source: &StrokePath) -> String {
    format!("{:016x}", stable_hash(&source.to_string()))
}

/// Where a glyph object takes a point of its glyph (see `GlyphObject`).
pub fn glyph_affine(g: &GlyphObject) -> Affine {
    let half = g.size / 2.0;
    Affine::scale(g.scale[0] * half, g.scale[1] * half)
        .then(&Affine::skew(g.skew))
        .then(&Affine::rotate(g.turn))
        .then(&Affine::translate(PVec::new(g.at[0], g.at[1])))
}

/// Where a text frame's turn and skew take a point, about the centre of
/// its frame's box `local`.
pub fn text_affine(t: &TextObject, local: &Aabb) -> Affine {
    placing([0.0, 0.0], t.turn, [1.0, 1.0], t.skew, local.center())
}

/// Where an illustration's placing takes a point of what it draws, whose
/// bounds are `local`.
pub fn illustration_affine(i: &IllustrationObject, local: &Aabb) -> Affine {
    let centre = local.center();
    let offset = i.at.map_or(PVec::ZERO, |[x, y]| PVec::new(x, y) - centre);
    placing([offset.x, offset.y], i.turn, i.scale, i.skew, centre)
}

/// The free region of `page` holding `at`, as a region frame finds it:
/// `free_regions_in_page`, `margin` clear of what's on it and in from its
/// edges, parted where narrower than `min_width`, counting hidden strokes
/// as drawn. None if `at` isn't in one.
pub fn region_at(page: &Page, at: PVec, margin: f32, min_width: f32) -> Result<Option<StrokePath>, String> {
    let mut page = page.clone();
    for canvas in &mut page.canvases {
        for stroke in &mut canvas.strokes {
            stroke.hidden = false;
        }
    }
    let mut options = Map::new();
    options.insert("clearance".into(), Dynamic::from_float(margin as FLOAT));
    options.insert("margin".into(), Dynamic::from(Vec2::new(-margin as f64, -margin as f64)));
    if min_width > 0.0 {
        options.insert("min_width".into(), Dynamic::from_float(min_width as FLOAT));
    }
    let found = regions::in_page(page, options).map_err(|e| unwrap_runtime(&e))?;
    Ok(found.into_iter()
        .filter_map(|region| region.try_cast::<Path>())
        .map(|region| region.get())
        .find(|region| encloses(region, at)))
}

/// Whether `p` is inside `path`, each subpath an outline closed back to
/// its start, by the even-odd rule (a subpath inside another is a hole).
pub fn encloses(path: &StrokePath, p: PVec) -> bool {
    let mut inside = false;
    for (ring, _) in path.flattened(0.1) {
        if ring.len() < 3 {
            continue;
        }
        for i in 0..ring.len() {
            let (a, b) = (ring[i], ring[(i + 1) % ring.len()]);
            if (a.y > p.y) != (b.y > p.y) && p.x < a.x + (p.y - a.y) / (b.y - a.y) * (b.x - a.x) {
                inside = !inside;
            }
        }
    }
    inside
}

/// Whether `path` encloses anything: a subpath of three points or more.
fn encloses_something(path: &StrokePath) -> bool {
    path.flattened(0.1).iter().any(|(ring, _)| ring.len() >= 3)
}

/// The bounds of `path`'s points, curves flattened; none if it has none.
fn path_bounds(path: &StrokePath) -> Option<Aabb> {
    let mut bounds = Aabb::new_invalid();
    for (points, _) in path.flattened(0.05) {
        for p in points {
            bounds.take_point(p);
        }
    }
    valid(bounds)
}

fn valid(b: Aabb) -> Option<Aabb> {
    (b.mins.x <= b.maxs.x && b.mins.y <= b.maxs.y).then_some(b)
}

fn rect(b: &Aabb) -> [f32; 4] {
    let e = b.extents();
    [b.mins.x, b.mins.y, e.x, e.y]
}

fn corners(b: &Aabb, affine: &Affine) -> [[f32; 2]; 4] {
    [b.mins, PVec::new(b.maxs.x, b.mins.y), b.maxs, PVec::new(b.mins.x, b.maxs.y)].map(|p| {
        let q = affine.apply(p);
        [q.x, q.y]
    })
}

/// `canvas` placed by `affine`: its strokes, the paints laid across them,
/// and the marks of what it holds committed to the visual editor.
fn place(canvas: &mut CanvasData, affine: &Affine) {
    if affine.is_identity() {
        return;
    }
    transform_strokes(&mut canvas.strokes, affine);
    for mark in &mut canvas.commits {
        mark.corners = mark.corners.map(|p| affine.apply(p));
    }
}

fn ink_bounds(canvas: &CanvasData) -> Option<[f32; 4]> {
    if canvas.strokes.is_empty() {
        return None;
    }
    valid(JournalCanvas::from(canvas).bounds()).map(|b| rect(&b))
}

/// Where each content item's thread has got to: the text still to set,
/// and how many frames it's been through.
type Threads = HashMap<String, (Dynamic, usize)>;

/// What drawing one object made.
struct Drawn {
    canvas: Option<CanvasData>,
    report: ObjectReport,
}

/// The text of a text body: its own, or its content item's (where the
/// item's thread has got to, `in_frame`), whether it's marked up, and its
/// place in the thread.
struct Words {
    text: Dynamic,
    marked: bool,
    thread: Option<ThreadPlace>,
}

impl JournalEngine {
    /// Draw the page layers of the edits set (`set_edits`) over `entry`'s
    /// pages, as `build_entry` does once the script has run, warning of
    /// what can't be drawn.
    pub fn apply_layers(&mut self, entry: &mut Entry) -> LayerReport {
        let pages = self.editor.borrow().saved.pages.clone();
        let mut report = LayerReport::default();
        if pages.is_empty() {
            return report;
        }
        self.brushes.use_here();
        let labels: Vec<String> = entry.pages.iter().enumerate().map(|(i, page)| page.label(i)).collect();
        for label in pages.keys().filter(|label| !labels.contains(label)) {
            self.warn(format!("page layers: there's no page '{}' for its layers", label));
            report.lost_pages.push(label.clone());
        }
        let ast = match super::prep::compile(&self.engine, LAYERS_SCRIPT) {
            Ok(ast) => ast,
            Err(err) => {
                self.warn(format!("page layers: layers.rhai doesn't compile: {}", err));
                return report;
            }
        };
        let mut threads = Threads::new();
        for (index, label) in labels.iter().enumerate() {
            let Some(layers) = pages.get(label) else { continue };
            for layer in &layers.layers {
                let name = format!("layer-{}", layer.id);
                let page = &mut entry.pages[index];
                if page.canvases.iter().enumerate().any(|(i, c)| c.label(i) == name) {
                    self.warn(format!("page layers: page '{}' has a canvas named '{}' already, so layer '{}' isn't drawn", label, name, layer.id));
                    continue;
                }
                let mut canvas = CanvasData::new(<rand::rngs::StdRng as rand::SeedableRng>::seed_from_u64(0));
                canvas.name = Some(name);
                page.canvases.push(canvas);
                for object in &layer.objects {
                    // Each from a seed of its own.
                    *self.rng.borrow_mut() = Generator::new(stable_hash(object.id()));
                    let page = &entry.pages[index];
                    let drawn = self.draw_object(&ast, page, layers, object, &mut threads);
                    let mut object_report = drawn.report;
                    object_report.page = label.clone();
                    object_report.layer = layer.id.clone();
                    if let Some(problem) = &object_report.problem {
                        self.warn(format!("page layers: page '{}', {} '{}': {}", label, object.kind(), object.id(), problem));
                    }
                    if let Some(mut drawn) = drawn.canvas {
                        object_report.ink = ink_bounds(&drawn);
                        if layer.hidden || object.hidden() {
                            for stroke in &mut drawn.strokes {
                                stroke.hidden = true;
                            }
                        }
                        let page = &mut entry.pages[index];
                        page.canvases.last_mut().expect("the layer's canvas").append(&drawn);
                    }
                    report.objects.push(object_report);
                }
                let page = &mut entry.pages[index];
                if page.canvases.last().is_some_and(|c| c.strokes.is_empty()) {
                    page.canvases.pop();
                }
            }
        }
        report
    }

    /// Page `label` of `entry` (the script's pages, before their layers)
    /// with what's drawn beneath a place in its layers: the layers below
    /// layer `layer` and that layer's objects before `before` (all of them
    /// for none), or every layer if it has no layer `layer`. It's where a
    /// region frame put there finds its region. The edits set are kept;
    /// frames linked to content start their items over. None if there's
    /// no page `label`.
    pub fn page_beneath(&mut self, entry: &Entry, label: &str, layer: &str, before: Option<&str>) -> Option<Page> {
        let index = entry.pages.iter().enumerate().position(|(i, page)| page.label(i) == label)?;
        let mut page = entry.pages[index].clone();
        // Its label, alone in an entry of its own.
        page.name = Some(label.to_string());
        let saved = self.editor.borrow().saved.pages.clone();
        let mut layers = saved.get(label).cloned().unwrap_or_default();
        if let Some(at) = layers.layers.iter().position(|l| l.id == layer) {
            layers.layers.truncate(at + 1);
            let objects = &mut layers.layers[at].objects;
            if let Some(i) = before.and_then(|id| objects.iter().position(|o| o.id() == id)) {
                objects.truncate(i);
            }
        }
        let mut alone = Entry { pages: vec![page] };
        self.editor.borrow_mut().saved.pages = BTreeMap::from([(label.to_string(), layers)]);
        self.apply_layers(&mut alone);
        self.editor.borrow_mut().saved.pages = saved;
        alone.pages.pop()
    }

    fn call_layers(&self, ast: &AST, function: &str, args: impl rhai::FuncArgs) -> Result<Dynamic, String> {
        self.engine.call_fn::<Dynamic>(&mut Scope::new(), ast, function, args).map_err(|e| unwrap_runtime(&e))
    }

    fn draw_object(&self, ast: &AST, page: &Page, layers: &PageLayers, object: &Object, threads: &mut Threads) -> Drawn {
        let mut report = ObjectReport { id: object.id().to_string(), ..Default::default() };
        let canvas = match object {
            Object::Text(t) => self.draw_text(ast, page, layers, t, threads, &mut report),
            Object::Path(p) => self.draw_path(ast, p, &mut report),
            Object::Glyph(g) => self.draw_glyph(ast, g, &mut report),
            Object::Illustration(i) => self.draw_illustration(ast, i, &mut report),
        };
        match canvas {
            Ok(canvas) => Drawn { canvas, report },
            Err(problem) => {
                report.problem = Some(problem);
                Drawn { canvas: None, report }
            }
        }
    }

    /// A text body's words: its own, or its content item's.
    fn words(&self, ast: &AST, text: &TextBody, threads: Option<&mut Threads>) -> Result<Words, String> {
        let Some(name) = &text.content else {
            return Ok(Words { text: text.body.clone().unwrap_or_default().into(), marked: text.markdown, thread: None });
        };
        let marked = match self.resources.content_kinds(name).as_slice() {
            ["txt"] => false,
            ["md"] => true,
            [] => return Err(format!("there's no content item '{}'", name)),
            [kind] => return Err(format!("content item '{}' is a .{} file, not text", name, kind)),
            _ => return Err(format!("there's more than one content item '{}'", name)),
        };
        let Some(threads) = threads else {
            return Ok(Words { text: self.call_layers(ast, "layer_content", (Dynamic::from(name.clone()),))?, marked, thread: None });
        };
        match threads.get(name) {
            // What didn't fit before is plain text: its marks are lost.
            Some((rest, count)) if text.flow => Ok(Words { text: rest.clone(), marked: false, thread: Some(ThreadPlace { content: name.clone(), index: *count }) }),
            _ => Ok(Words {
                text: self.call_layers(ast, "layer_content", (Dynamic::from(name.clone()),))?,
                marked,
                thread: Some(ThreadPlace { content: name.clone(), index: 0 }),
            }),
        }
    }

    fn draw_text(&self, ast: &AST, page: &Page, layers: &PageLayers, t: &TextObject, threads: &mut Threads, report: &mut ObjectReport) -> Result<Option<CanvasData>, String> {
        let frame = match &t.frame {
            Frame::Box([x, y, w, h]) => StrokePath::new().move_to(*x, *y).line_to(x + w, *y).line_to(x + w, y + h).line_to(*x, y + h).close_path(),
            Frame::Path(id) => {
                let path = layers.layers.iter().flat_map(|l| &l.objects).find_map(|o| match o {
                    Object::Path(p) if p.id == *id => Some(p),
                    _ => None,
                }).ok_or_else(|| format!("its frame's path '{}' isn't on this page", id))?;
                let path = check_path_data(&format!("path '{}'", id), &path.d)?;
                if !encloses_something(&path) {
                    return Err(format!("its frame's path '{}' encloses nothing", id));
                }
                path
            }
            Frame::Region(r) => region_at(page, PVec::new(r.at[0], r.at[1]), r.margin, r.min_width)?
                .ok_or_else(|| format!("({}, {}) isn't in free space any more", r.at[0], r.at[1]))?,
        };
        let local = path_bounds(&frame).ok_or("its frame is empty")?;
        let affine = text_affine(t, &local);
        report.local = Some(rect(&local));
        report.corners = Some(corners(&local, &affine));
        report.outline = Some(frame.to_string().trim_end().to_string());
        let words = self.words(ast, &t.text, Some(threads))?;
        report.thread = words.thread.clone();
        let blank = words.text.clone().into_string().is_ok_and(|s| s.trim().is_empty());
        let (canvas, rest) = if blank {
            (None, Dynamic::from(String::new()))
        } else {
            let out = self.call_layers(ast, "layer_frame_text", (words.text, Dynamic::from(words.marked), Dynamic::from(Path::new(frame)), Dynamic::from_map(t.text.look())))?;
            let mut out = out.try_cast::<Map>().ok_or("layer_frame_text gives a map")?;
            let canvas = out.remove("canvas").and_then(|c| super::symbolic::canvas_of(&c)).ok_or("layer_frame_text gives a canvas")?;
            (Some(canvas.get()), out.remove("rest").unwrap_or(Dynamic::from(String::new())))
        };
        let left = rest.clone().into_string().map(|s| s.chars().count()).unwrap_or(0);
        report.overflow = Some(left);
        if let Some(place) = &words.thread {
            threads.insert(place.content.clone(), (rest, place.index + 1));
        }
        Ok(canvas.map(|mut canvas| {
            place(&mut canvas, &affine);
            canvas
        }))
    }

    fn draw_path(&self, ast: &AST, p: &PathObject, report: &mut ObjectReport) -> Result<Option<CanvasData>, String> {
        let path = check_path_data("its path", &p.d)?;
        if let Some(local) = path_bounds(&path) {
            report.local = Some(rect(&local));
            report.corners = Some(corners(&local, &Affine::IDENTITY));
        }
        let mut canvas: Option<CanvasData> = None;
        if p.drawn {
            let drawn = self.call_layers(ast, "layer_stroke", (Dynamic::from(Path::new(path.clone())), Dynamic::from_map(p.pen.to_map())))?;
            canvas = Some(super::symbolic::canvas_of(&drawn).ok_or("layer_stroke gives a canvas")?.get());
        }
        if let Some(text) = &p.text {
            let words = self.words(ast, text, None)?;
            if !words.text.clone().into_string().is_ok_and(|s| s.trim().is_empty()) {
                let mode = text.mode.unwrap_or(PathTextMode::Along).name();
                let out = self.call_layers(ast, "layer_path_text", (words.text, Dynamic::from(words.marked), Dynamic::from(Path::new(path)), Dynamic::from_map(text.look()), Dynamic::from(mode)))?;
                let mut out = out.try_cast::<Map>().ok_or("layer_path_text gives a map")?;
                report.past_end = out.remove("more").and_then(|m| m.as_bool().ok()).unwrap_or(false);
                let written = out.remove("canvas").and_then(|c| super::symbolic::canvas_of(&c)).ok_or("layer_path_text gives a canvas")?.get();
                match &mut canvas {
                    Some(canvas) => canvas.append(&written),
                    None => canvas = Some(written),
                }
            }
        }
        Ok(canvas)
    }

    fn draw_glyph(&self, ast: &AST, g: &GlyphObject, report: &mut ObjectReport) -> Result<Option<CanvasData>, String> {
        let source = glyph_source(&self.symdict, &g.glyphset, &g.glyph, g.variant)?;
        let hash = source_hash(&source);
        report.glyph_hash = Some(hash.clone());
        report.source = Some(source.to_string());
        let mut path = match &g.reshape {
            Some(reshape) if reshape.from == hash => check_path_data("its reshaping", &reshape.d)?,
            Some(_) => {
                report.reshape_dropped = true;
                report.problem = Some(format!("its reshaping was dropped: glyph '{}' of glyphset '{}' has changed since", g.glyph, g.glyphset));
                source
            }
            None => source,
        };
        let affine = glyph_affine(g);
        if let Some(local) = path_bounds(&path) {
            report.local = Some(rect(&local));
            report.corners = Some(corners(&local, &affine));
        }
        path.map_points(|p| affine.apply(p));
        let drawn = self.call_layers(ast, "layer_stroke", (Dynamic::from(Path::new(path)), Dynamic::from_map(g.pen.to_map())))?;
        Ok(Some(super::symbolic::canvas_of(&drawn).ok_or("layer_stroke gives a canvas")?.get()))
    }

    fn draw_illustration(&self, ast: &AST, i: &IllustrationObject, report: &mut ObjectReport) -> Result<Option<CanvasData>, String> {
        let json = |map: &serde_json::Map<String, serde_json::Value>, what: &str| super::json_map(&serde_json::Value::Object(map.clone()), what);
        let options = json(&i.options, "options")?;
        let mut inputs = Map::new();
        if i.example {
            let loaded = self.illustrations.load(&self.engine, &i.name)?;
            inputs = loaded.example(&self.engine)?.ok_or_else(|| format!("illustration '{}' has no example() to draw", i.name))?;
        }
        inputs.extend(self.with_sources(json(&i.inputs, "inputs")?)?);
        let drawn = self.call_layers(ast, "layer_illustration", (Dynamic::from(i.name.clone()), Dynamic::from_map(options), Dynamic::from_map(inputs), Dynamic::from(i.canvas as i64)))?;
        let mut canvas = super::symbolic::canvas_of(&drawn).ok_or("layer_illustration gives a canvas")?.get();
        let Some(local) = valid(JournalCanvas::from(&canvas).bounds()) else {
            return Ok(Some(canvas));
        };
        let affine = illustration_affine(i, &local);
        report.local = Some(rect(&local));
        report.corners = Some(corners(&local, &affine));
        place(&mut canvas, &affine);
        Ok(Some(canvas))
    }
}

/// Every page's layers, checked; the ids of every layer and object are
/// the entry's own.
pub(super) fn check_pages(pages: &BTreeMap<String, PageLayers>) -> Result<(), String> {
    let mut ids = HashSet::new();
    for (label, layers) in pages {
        layers.check(label, &mut ids)?;
    }
    Ok(())
}

#[cfg(test)]
mod tests;
