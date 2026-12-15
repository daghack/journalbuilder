//! Page layouts for rhai scripts: a page is a tree of boxes laid out by
//! flexbox rules (with [stretch](https://github.com/vislyhq/stretch)), and
//! `typeset` pours text, art and ornaments into its slots, page after page,
//! until the text runs out.
//!
//! A layout is a rhai function from a page number to that page's tree,
//! usually in a layout file, `layouts/<name>.rhai` (a journal's or the
//! library's), which defines `page(n, info)` and, optionally, `options()`
//! (`#{ NAME: default }`, which `layout(name, options)` sets and pages see
//! as `info.options`), `page_size(o)` and `example()` (content to preview
//! it with):
//!
//! ```rhai
//! // layouts/two_columns.rhai
//! fn page_size() { #{ width: 1400, height: 1000 } }
//! fn page(n, info) {
//!     row([
//!         column([
//!             if n == 0 { flow("title", #{ flex: #{ height: 90 }, role: "heading", paragraph: #{ fit: true } }) } else { spacer() },
//!             flow("body", #{ flex: #{ grow: 1 } }),
//!         ], #{ flex: #{ grow: 1 } }),
//!         band("divider", #{ flex: #{ width: 20 } }),
//!         flow("body", #{ flex: #{ grow: 1 } }),
//!     ], #{ flex: #{ padding: 80, gap: 60 } })
//! }
//! ```
//!
//! A journal fills one with text, roles and art, and adds the pages:
//!
//! ```rhai
//! let pages = layout("two_columns").typeset(#{
//!     name: "lunar",                       // pages lunar_0, lunar_1, ...
//!     flows: #{ title: "Lunar Influence", body: long_text },
//!     roles: #{
//!         body: #{ style: ink, type: new_type_style(copper, 22.0), paragraph: #{ align: "justify" } },
//!         heading: #{ style: red, type: new_type_style(copper_caps, 60.0), paragraph: #{ align: "center" } },
//!         divider: #{ style: red },
//!     },
//!     art: #{ divider: knot_path },
//! });
//! journal_entry.add(pages);
//! ```
//!
//! `new_layout("name", Fn("my_page"))` makes one from a function in the
//! journal instead, and `width`/`height` in the content give a page size.
//!
//! **Boxes.** `row(children, style)` and `column(children, style)` lay their
//! children out across or down (the style is optional). Leaves:
//!
//! - `flow(name, style)`: text from the flow `name`. A flow runs through its
//!   slots in the order they come in the tree, page after page: what
//!   doesn't fit one slot goes on in the next.
//! - `label(text, style)`: fixed text, such as a page number.
//! - `initial(name, style)`: a drop cap, the next letter of the flow,
//!   filling its box. Give it `position: "absolute"` in a column with the
//!   flow's slot, and the text wraps around it.
//! - `notes(name, style)`: the notes of the flow `name` (markdown's
//!   `[^label]`), each a paragraph starting with its marker, as far as the
//!   flow has been set: a note only once its marker has. Set after the
//!   flows, so a notes slot under a column has the notes of the markers
//!   above it, and beside it, side notes. What doesn't fit goes on in the
//!   next notes slot of that flow. Its role is "notes" unless it says.
//! - `figure(name, style)`: art from `art`, fitted into the box.
//! - `band(name, style)`: art repeated along the box, an ornamental strip.
//! - `rule(style)`: a line along the box. `spacer(style)`: nothing.
//!
//! **Options.** Every box takes `#{ flex }`, its flex style (a
//! `new_flex_style` or a map of its settings). Sizes and positions are
//! canvas units, or `"50%"` of the parent, or `"auto"`: `width`, `height`,
//! `min_width`, `min_height`, `max_width`, `max_height`, `basis`, `top`,
//! `left`, `right`, `bottom`; `margin` and `padding` take one value,
//! `[vertical, horizontal]`, `[top, right, bottom, left]` or
//! `#{ top, right, bottom, left }`. `grow` and `shrink` share out space (a
//! box that grows with no size starts from nothing); `aspect` fixes
//! width / height; `position: "absolute"` takes a box out of the flow,
//! placed by `top`/`left`/... in its parent. On rows and columns: `gap`
//! between children, `justify` ("start", "end", "center", "space_between",
//! "space_around", "space_evenly"), `align` and `align_content` ("start",
//! "end", "center", "stretch"), `wrap`. Any box can have a `border`: a
//! style that outlines it, or a role's name (layout files can't see the
//! journal's styles).
//!
//! An initial can also have `filigree`, pen-work round it and a bar down
//! the margin beside it, and `boxed`, a frame round it with a crown of
//! bars; a rule a `kind` (penwork.rs draws them all).
//!
//! **Roles** are how a slot's text and strokes look, by name: a slot uses
//! the role named after it (a flow's or art's name) unless it says `role`.
//! A role is `#{ style, type, paragraph, spans }` (see text_settings.rs and
//! markdown.rs), each whole or a map of settings over the defaults: a style
//! (default `default_style()`), a type with the glyphset and glyph scale
//! text is set in, a paragraph (line height, alignment, indents, gaps,
//! clearance, fitting, splitting words) and named spans. Art, bands and
//! rules only need a style. A slot can override any of these with its own,
//! a whole one or a map over its role's:
//! `flow("body", #{ flex: #{ grow: 1 }, paragraph: #{ align: "center" } })`.
//!
//! Text wraps around boxes taken out of the flow (`position: "absolute"`):
//! their `text_wrap` is "box" (the default), "hull" (the outline of what's
//! drawn) or "none". In text, `"\n"` breaks a line and a blank line starts
//! a paragraph.
//!
//! A flow is a string, or `markdown(text)`: text styled as it's set, each
//! stretch in its own style and type, underlined or struck through (see
//! markdown.rs). A role's `spans` say what its emphasis, strong text and
//! named spans look like.
//!
//! **Art** is a canvas (its strokes keep their styles), a path or glyph
//! (drawn in the slot's role's style), or a function given the box,
//! `#{ x, y, width, height, center }`, that returns a canvas or path
//! drawn as it is, for art made to measure.
//!
//! `page(n, info)` gets `info.flows`, how many characters each flow has
//! left, so a layout can change as the text runs out, `info.notes`, how
//! many characters of each flow's notes are left (flows with notes only),
//! and `info.art`, the art's names. Typesetting stops when every flow and
//! its notes have run out; a page that
//! places none of what's left is an error, as is running past `max_pages`
//! (default 200). Pages render exactly `width` x `height`, so they line
//! up, and split like any other.

use parry2d::bounding_volume::Aabb;
use parry2d::math::Vec2 as PVec;
use rhai::{Array, Dynamic, Engine, EvalAltResult, FnPtr, Map, NativeCallContext, Scope, AST};
use std::collections::HashMap;
use super::sources::Sources;
use std::rc::Rc;
use stretch::geometry::{Rect as SRect, Size};
use stretch::number::Number;
use stretch::style::{AlignContent, AlignItems, AlignSelf, Dimension, FlexDirection, FlexWrap, JustifyContent, PositionType, Style as BoxStyle};

use super::glyphs::Glyph;
use super::markdown::{FlowText, Spans, Styled};
use super::options::{at_least_zero, check_keys, number, setting_number, Settings};
use super::random::{split, SharedRng};
use super::text_settings::{Jitter, ParagraphStyle, TypeStyle};
use super::{check_finite, CanvasData, Page, Path, Stroke, Style};
use crate::journal::avoid::AvoidanceTree;
use crate::journal::canvas::Frame;
use crate::journal::paths::StrokePath;
use crate::journal::penwork::{self, RuleKind};
use crate::journal::symbol::Symbol;
use crate::journal::fonts::FontBook;
use crate::journal::typeset::{fitting_size, set_text, TextStyle};

use super::RhaiResult;

#[derive(Clone, Debug, PartialEq)]
enum Kind {
    Row,
    Column,
    Flow(String),
    Notes(String),
    Label(String),
    Initial(String),
    Figure(String),
    Band(String),
    Rule,
    Spacer,
}

impl Kind {
    fn is_container(&self) -> bool {
        matches!(self, Kind::Row | Kind::Column)
    }
    /// The role a slot uses unless it names one.
    fn default_role(&self) -> &str {
        match self {
            Kind::Flow(name) | Kind::Figure(name) | Kind::Band(name) => name,
            Kind::Notes(_) => "notes",
            Kind::Label(_) => "label",
            Kind::Initial(_) => "initial",
            Kind::Rule => "rule",
            Kind::Row | Kind::Column | Kind::Spacer => "",
        }
    }
    fn describe(&self) -> String {
        match self {
            Kind::Row => "row".into(),
            Kind::Column => "column".into(),
            Kind::Flow(name) => format!("flow(\"{}\")", name),
            Kind::Notes(name) => format!("notes(\"{}\")", name),
            Kind::Label(text) => format!("label(\"{}\")", text),
            Kind::Initial(name) => format!("initial(\"{}\")", name),
            Kind::Figure(name) => format!("figure(\"{}\")", name),
            Kind::Band(name) => format!("band(\"{}\")", name),
            Kind::Rule => "rule".into(),
            Kind::Spacer => "spacer".into(),
        }
    }
}

/// A box in a page layout.
#[derive(Clone)]
pub struct Node {
    kind: Kind,
    style: BoxStyle,
    gap: f32,
    /// The role a slot's text or strokes take.
    role: String,
    /// What this slot changes of its role's.
    overrides: Overrides,
    /// What outlines it.
    border: Option<Border>,
    wrap: Wrap,
    /// Whether its width and height were left to its content.
    auto_size: (bool, bool),
    /// For bands: how far to turn the art, or `None` to follow the band.
    turn: Option<f32>,
    /// What an initial or rule draws besides its letter or line.
    extras: Extras,
    children: Vec<Node>,
}

/// What an initial or rule draws besides its letter or line, and what
/// fills a flow's slot when the flow runs out, as its options say: a style
/// here is over the initial's ink.
#[derive(Clone, Default)]
struct Extras {
    /// Flows: art filling what's left of a slot when the flow ends in it,
    /// or of a slot it never reaches.
    filler: Option<Filler>,
    /// Initials: pen-work, its margin bar running this far down from its
    /// top (or three times its height), in this style.
    filigree: Option<(Option<f32>, Option<Dynamic>)>,
    /// Initials: a frame, with a crown of this many bars, in this style.
    boxed: Option<(usize, Option<Dynamic>)>,
    /// Rules: what they draw.
    rule: RuleKind,
}

impl Extras {
    fn read(caller: &str, kind: &Kind, options: &Map) -> RhaiResult<Extras> {
        let mut extras = Extras::default();
        // true, false, or a map of these keys
        let given = |key: &str, keys: &[&str]| -> RhaiResult<Option<Map>> {
            let Some(value) = options.get(key) else { return Ok(None) };
            if let Ok(on) = value.as_bool() {
                return Ok(on.then(Map::new));
            }
            let map = value.clone().try_cast::<Map>().ok_or_else(|| format!("{}: '{}' should be true, false or a map of {}, got {}", caller, key, keys.join(", "), value.type_name()))?;
            check_keys(&format!("{} '{}'", caller, key), &map, keys)?;
            Ok(Some(map))
        };
        let style = |key: &str, map: &Map| -> RhaiResult<Option<Dynamic>> {
            let Some(style) = map.get("style") else { return Ok(None) };
            // checked now, over the defaults; applied over the ink later
            Style::given(&format!("{} '{}' 'style'", caller, key), style, &Style::default_style())?;
            Ok(Some(style.clone()))
        };
        if let Kind::Initial(_) = kind {
            if let Some(map) = given("filigree", &["length", "style"])? {
                let length = number(&format!("{} 'filigree'", caller), &map, "length")?;
                if let Some(l) = length && l <= 0.0 {
                    return Err(format!("{}: 'filigree' 'length' should be above 0, got {}", caller, l).into());
                }
                extras.filigree = Some((length, style("filigree", &map)?));
            }
            if let Some(map) = given("boxed", &["crown", "style"])? {
                let crown = match map.get("crown") {
                    None => 0,
                    Some(c) => c.as_int().ok().filter(|c| (0..=40).contains(c))
                        .ok_or_else(|| format!("{}: 'boxed' 'crown' should be a whole number from 0 to 40, got {}", caller, c))? as usize,
                };
                extras.boxed = Some((crown, style("boxed", &map)?));
            }
        }
        if let (Kind::Flow(_), Some(value)) = (kind, options.get("filler")) {
            let keys = ["art", "gap", "min", "tile"];
            let filler = if let Ok(name) = value.clone().into_immutable_string() {
                Filler { art: name.to_string(), gap: None, min: None, tile: 0 }
            } else {
                let map = value.clone().try_cast::<Map>().ok_or_else(|| format!("{}: 'filler' should be the name of art or a map of {}, got {}", caller, keys.join(", "), value.type_name()))?;
                let within = format!("{} 'filler'", caller);
                check_keys(&within, &map, &keys)?;
                let art = map.get("art").ok_or_else(|| format!("{}: 'filler' needs 'art', the name of the art it fills with", caller))?;
                let art = string(&within, "art", art)?;
                let gap = number(&within, &map, "gap")?;
                let min = number(&within, &map, "min")?;
                for (key, value) in [("gap", gap), ("min", min)] {
                    if let Some(v) = value && v < 0.0 {
                        return Err(format!("{}: 'filler' '{}' should be 0 or more, got {}", caller, key, v).into());
                    }
                }
                let tile = match map.get("tile") {
                    None => 0,
                    Some(t) => t.as_int().ok().filter(|t| (0..=MAX_FILLER_TILES).contains(t))
                        .ok_or_else(|| format!("{}: 'filler' 'tile' should be a whole number from 0 to {}, got {}", caller, MAX_FILLER_TILES, t))? as usize,
                };
                Filler { art, gap, min, tile }
            };
            extras.filler = Some(filler);
        }
        if let (Kind::Rule, Some(value)) = (kind, options.get("kind")) {
            let name = string(caller, "kind", value)?;
            extras.rule = RuleKind::parse(&name)
                .ok_or_else(|| format!("{}: unknown kind '{}'; expected one of {}", caller, name, RuleKind::NAMES.join(", ")))?;
        }
        Ok(extras)
    }
}

/// Art filling what a flow leaves of its slots: fitted into the space, or
/// `tile` copies across, in whole rows up from the slot's foot; at least
/// `min` tall, `gap` below the text.
#[derive(Clone)]
struct Filler {
    art: String,
    gap: Option<f32>,
    min: Option<f32>,
    tile: usize,
}

/// The most copies across a filler tiles.
const MAX_FILLER_TILES: i64 = 100;

/// What text wrapping around a box keeps clear of.
#[derive(Clone, Copy, Debug, PartialEq)]
enum Wrap {
    Box,
    Hull,
    None,
}

/// What outlines a box: a style, or a role's (for layout files, which
/// can't see the journal's styles).
#[derive(Clone)]
enum Border {
    Style(Style),
    Role(String),
}

/// A box's flex style: its size and place, and how it lays out its
/// children, kept as given (each checked) until a box is made with it.
#[derive(Clone, Default)]
pub struct FlexStyle(Map);

/// A box's flex style, read.
struct Flex {
    style: BoxStyle,
    gap: f32,
    border: Option<Border>,
    wrap: Option<Wrap>,
    turn: Option<f32>,
    basis_given: bool,
}

/// Keys only rows and columns take, and only slots.
const CONTAINER_KEYS: [&str; 5] = ["gap", "justify", "align", "align_content", "wrap"];
const SLOT_KEYS: [&str; 1] = ["text_wrap"];

impl Flex {
    fn new(row: bool) -> Flex {
        Flex {
            style: BoxStyle { flex_direction: if row { FlexDirection::Row } else { FlexDirection::Column }, ..BoxStyle::default() },
            gap: 0.0,
            border: None,
            wrap: None,
            turn: None,
            basis_given: false,
        }
    }
    /// Apply one setting.
    fn set(&mut self, caller: &str, key: &str, value: &Dynamic) -> RhaiResult<()> {
        let style = &mut self.style;
        let dim = || dimension(caller, key, value);
        match key {
            "width" => style.size.width = dim()?,
            "height" => style.size.height = dim()?,
            "min_width" => style.min_size.width = dim()?,
            "min_height" => style.min_size.height = dim()?,
            "max_width" => style.max_size.width = dim()?,
            "max_height" => style.max_size.height = dim()?,
            "basis" => {
                style.flex_basis = dim()?;
                self.basis_given = true;
            }
            "top" => style.position.top = dim()?,
            "left" => style.position.start = dim()?,
            "right" => style.position.end = dim()?,
            "bottom" => style.position.bottom = dim()?,
            "margin" => style.margin = edges(caller, key, value)?,
            "padding" => style.padding = edges(caller, key, value)?,
            "grow" => style.flex_grow = at_least_zero(caller, key, value)? as f32,
            "shrink" => style.flex_shrink = at_least_zero(caller, key, value)? as f32,
            "aspect" => style.aspect_ratio = Number::Defined(at_least_zero(caller, key, value)? as f32),
            "gap" => self.gap = at_least_zero(caller, key, value)? as f32,
            "position" => style.position_type = choice(caller, key, value, &[("relative", PositionType::Relative), ("absolute", PositionType::Absolute)])?,
            "align_self" => style.align_self = choice(caller, key, value, &[
                ("auto", AlignSelf::Auto), ("start", AlignSelf::FlexStart), ("end", AlignSelf::FlexEnd),
                ("center", AlignSelf::Center), ("stretch", AlignSelf::Stretch),
            ])?,
            "justify" => style.justify_content = choice(caller, key, value, &[
                ("start", JustifyContent::FlexStart), ("end", JustifyContent::FlexEnd), ("center", JustifyContent::Center),
                ("space_between", JustifyContent::SpaceBetween), ("space_around", JustifyContent::SpaceAround),
                ("space_evenly", JustifyContent::SpaceEvenly),
            ])?,
            "align" => style.align_items = choice(caller, key, value, &[
                ("start", AlignItems::FlexStart), ("end", AlignItems::FlexEnd), ("center", AlignItems::Center), ("stretch", AlignItems::Stretch),
            ])?,
            "align_content" => style.align_content = choice(caller, key, value, &[
                ("start", AlignContent::FlexStart), ("end", AlignContent::FlexEnd), ("center", AlignContent::Center),
                ("stretch", AlignContent::Stretch), ("space_between", AlignContent::SpaceBetween), ("space_around", AlignContent::SpaceAround),
            ])?,
            "wrap" => {
                let wrap = value.as_bool().map_err(|_| format!("{}: 'wrap' should be true or false, got {}", caller, value))?;
                style.flex_wrap = if wrap { FlexWrap::Wrap } else { FlexWrap::NoWrap };
            }
            "text_wrap" => self.wrap = Some(choice(caller, key, value, &[("box", Wrap::Box), ("hull", Wrap::Hull), ("none", Wrap::None)])?),
            "border" => self.border = Some(match value.clone().into_string() {
                Ok(role) => Border::Role(role),
                Err(_) => Border::Style(Style::given(&format!("{} 'border'", caller), value, &Style::default_style())?),
            }),
            "turn" => self.turn = Some(setting_number(caller, key, value)? as f32),
            _ => unreachable!("{} isn't a flex setting", key),
        }
        Ok(())
    }
}

impl Settings for FlexStyle {
    const NAME: &'static str = "flex_style";
    const KEYS: &'static [&'static str] = &[
        "width", "height", "min_width", "min_height", "max_width", "max_height", "grow", "shrink", "basis",
        "margin", "padding", "align_self", "position", "top", "left", "right", "bottom", "aspect", "border", "text_wrap", "turn",
        "gap", "justify", "align", "align_content", "wrap",
    ];
    fn get(&self, key: &str) -> Dynamic {
        self.0.get(key).cloned().unwrap_or(Dynamic::UNIT)
    }
    fn set(&mut self, caller: &str, key: &str, value: &Dynamic) -> RhaiResult<()> {
        Flex::new(false).set(caller, key, value)?;
        self.0.insert(key.into(), value.clone());
        Ok(())
    }
}

/// What a slot changes of its role's: each a whole one, or a map of
/// settings over the role's.
#[derive(Clone, Default)]
struct Overrides {
    style: Option<Dynamic>,
    type_: Option<Dynamic>,
    paragraph: Option<Dynamic>,
    spans: Option<Spans>,
}

impl Overrides {
    fn is_empty(&self) -> bool {
        self.style.is_none() && self.type_.is_none() && self.paragraph.is_none() && self.spans.is_none()
    }
}

/// What a role is: `#{ style, type, paragraph, spans }`, each whole or a
/// map of settings over the defaults.
#[derive(Clone)]
struct RoleSettings {
    style: Style,
    type_: TypeStyle,
    paragraph: ParagraphStyle,
    spans: Spans,
}

impl Default for RoleSettings {
    fn default() -> Self {
        RoleSettings { style: Style::default_style(), type_: TypeStyle::empty(), paragraph: ParagraphStyle::default(), spans: Spans::default() }
    }
}

const ROLE_KEYS: [&str; 4] = ["style", "type", "paragraph", "spans"];

impl RoleSettings {
    fn read(caller: &str, value: &Dynamic) -> RhaiResult<RoleSettings> {
        let map = value.clone().try_cast::<Map>().ok_or_else(|| format!("{}: a role should be #{{ style, type, paragraph, spans }}, got {}", caller, value.type_name()))?;
        check_keys(caller, &map, &ROLE_KEYS)?;
        let overrides = Overrides {
            style: map.get("style").cloned(),
            type_: map.get("type").cloned(),
            paragraph: map.get("paragraph").cloned(),
            spans: map.get("spans").map(|s| Spans::from_dynamic(caller, s)).transpose()?,
        };
        RoleSettings::default().with(caller, &overrides)
    }
    /// These settings with a slot's changes.
    fn with(&self, caller: &str, changes: &Overrides) -> RhaiResult<RoleSettings> {
        Ok(RoleSettings {
            style: changes.style.as_ref().map_or(Ok(self.style.clone()), |s| Style::given(&format!("{} 'style'", caller), s, &self.style))?,
            type_: changes.type_.as_ref().map_or(Ok(self.type_.clone()), |t| TypeStyle::given(&format!("{} 'type'", caller), t, &self.type_))?,
            paragraph: changes.paragraph.as_ref().map_or(Ok(self.paragraph.clone()), |p| ParagraphStyle::given(&format!("{} 'paragraph'", caller), p, &self.paragraph))?,
            spans: changes.spans.as_ref().map_or(self.spans.clone(), |s| self.spans.then(s)),
        })
    }
}

fn dimension(caller: &str, key: &str, value: &Dynamic) -> RhaiResult<Dimension> {
    if let Ok(n) = value.as_float() {
        return Ok(Dimension::Points(n as f32));
    }
    if let Ok(n) = value.as_int() {
        return Ok(Dimension::Points(n as f32));
    }
    let bad = || -> Box<EvalAltResult> { format!("{}: '{}' should be a number, \"N%\" or \"auto\", got {}", caller, key, value).into() };
    let text = value.clone().into_immutable_string().map_err(|_| bad())?;
    if text == "auto" {
        return Ok(Dimension::Auto);
    }
    let percent: f32 = text.strip_suffix('%').and_then(|n| n.trim().parse().ok()).ok_or_else(bad)?;
    Ok(Dimension::Percent(percent / 100.0))
}

fn edges(caller: &str, key: &str, value: &Dynamic) -> RhaiResult<SRect<Dimension>> {
    let rect = |top, right, bottom, left| SRect { top, end: right, bottom, start: left };
    if let Some(map) = value.clone().try_cast::<Map>() {
        check_keys(&format!("{} '{}'", caller, key), &map, &["top", "right", "bottom", "left"])?;
        let side = |name: &str| map.get(name).map_or(Ok(Dimension::Undefined), |v| dimension(caller, key, v));
        return Ok(rect(side("top")?, side("right")?, side("bottom")?, side("left")?));
    }
    if let Some(list) = value.clone().try_cast::<Array>() {
        let d: Vec<Dimension> = list.iter().map(|v| dimension(caller, key, v)).collect::<RhaiResult<_>>()?;
        return match d.as_slice() {
            [all] => Ok(rect(*all, *all, *all, *all)),
            [v, h] => Ok(rect(*v, *h, *v, *h)),
            [t, h, b] => Ok(rect(*t, *h, *b, *h)),
            [t, r, b, l] => Ok(rect(*t, *r, *b, *l)),
            _ => Err(format!("{}: '{}' takes 1 to 4 values, got {}", caller, key, d.len()).into()),
        };
    }
    let all = dimension(caller, key, value)?;
    Ok(rect(all, all, all, all))
}

fn string(caller: &str, key: &str, value: &Dynamic) -> RhaiResult<String> {
    value.clone().into_immutable_string().map(|s| s.to_string())
        .map_err(|t| format!("{}: '{}' should be a string, got {}", caller, key, t).into())
}

fn choice<T: Copy>(caller: &str, key: &str, value: &Dynamic, choices: &[(&str, T)]) -> RhaiResult<T> {
    let name = string(caller, key, value)?;
    choices.iter().find(|(n, _)| *n == name).map(|(_, v)| *v).ok_or_else(|| {
        let names: Vec<&str> = choices.iter().map(|(n, _)| *n).collect();
        format!("{}: unknown {} '{}'; expected one of {}", caller, key, name, names.join(", ")).into()
    })
}

impl Node {
    fn new(caller: &str, kind: Kind, options: Map, children: Array) -> RhaiResult<Node> {
        let container = kind.is_container();
        let known: &[&str] = match &kind {
            _ if container => &["flex"],
            Kind::Initial(_) => &["flex", "role", "style", "type", "paragraph", "spans", "filigree", "boxed"],
            Kind::Rule => &["flex", "role", "style", "type", "paragraph", "spans", "kind"],
            Kind::Flow(_) => &["flex", "role", "style", "type", "paragraph", "spans", "filler"],
            _ => &["flex", "role", "style", "type", "paragraph", "spans"],
        };
        check_keys(caller, &options, known)?;
        let extras = Extras::read(caller, &kind, &options)?;
        let flex = match options.get("flex") {
            None => FlexStyle::default(),
            Some(flex) => FlexStyle::given(&format!("{} 'flex'", caller), flex, &FlexStyle::default())?,
        };
        let mut parts = Flex::new(kind == Kind::Row);
        for (key, value) in &flex.0 {
            let key = key.as_str();
            if !container && CONTAINER_KEYS.contains(&key) {
                return Err(format!("{}: '{}' lays out children, so only rows and columns take it", caller, key).into());
            }
            if container && SLOT_KEYS.contains(&key) {
                return Err(format!("{}: '{}' is how text wraps round a slot, so rows and columns don't take it", caller, key).into());
            }
            if key == "turn" && !matches!(kind, Kind::Band(_)) {
                return Err(format!("{}: only bands take 'turn'", caller).into());
            }
            parts.set(caller, key, value)?;
        }
        let mut role = kind.default_role().to_string();
        if let Some(r) = options.get("role") {
            role = string(caller, "role", r)?;
        }
        let overrides = Overrides {
            style: options.get("style").cloned(),
            type_: options.get("type").cloned(),
            paragraph: options.get("paragraph").cloned(),
            spans: options.get("spans").map(|s| Spans::from_dynamic(caller, s)).transpose()?,
        };
        // Checked now, over the defaults; applied over the role's later.
        RoleSettings::default().with(caller, &overrides)?;
        let mut style = parts.style;
        let sized = |key: &str| flex.0.contains_key(key);
        // A box that grows from no size of its own grows from nothing, as
        // CSS's `flex: 1` does, so growing boxes share space evenly.
        if style.flex_grow > 0.0 && !parts.basis_given && !sized("width") && !sized("height") {
            style.flex_basis = Dimension::Points(0.0);
        }
        let children = children.into_iter().enumerate().map(|(i, child)| {
            let type_name = child.type_name();
            child.try_cast::<Node>().ok_or_else(|| -> Box<EvalAltResult> {
                format!("{}: child {} is a {}, not a layout box (row, column, flow, ...)", caller, i, type_name).into()
            })
        }).collect::<RhaiResult<Vec<Node>>>()?;
        let absolute = style.position_type == PositionType::Absolute;
        Ok(Node {
            auto_size: (!sized("width"), !sized("height")),
            wrap: parts.wrap.unwrap_or(if absolute { Wrap::Box } else { Wrap::None }),
            kind, style, gap: parts.gap, role, overrides, border: parts.border, turn: parts.turn, extras, children,
        })
    }

    /// Every box with its children, depth first.
    fn walk<'a>(&'a self, out: &mut Vec<&'a Node>) {
        out.push(self);
        for child in &self.children {
            child.walk(out);
        }
    }
}

/// A layout: where its pages come from, and the options its file's pages
/// get.
#[derive(Clone)]
pub struct Layout {
    name: String,
    source: Source,
    options: Map,
}

#[derive(Clone)]
enum Source {
    File { ast: Rc<AST>, file: String },
    Function(FnPtr),
}

impl Layout {
    /// Page `n`'s tree.
    fn page(&self, ctx: &NativeCallContext, n: usize, info: Map) -> RhaiResult<Node> {
        let args = (n as i64, Dynamic::from_map(info));
        let (tree, from) = match &self.source {
            Source::File { ast, file } => (ctx.engine().call_fn::<Dynamic>(&mut Scope::new(), ast, "page", args), file.clone()),
            Source::Function(f) => (f.call_within_context::<Dynamic>(ctx, args), format!("{}()", f.fn_name())),
        };
        let tree = tree.map_err(|e| format!("layout '{}' page {}: {}", self.name, n, e))?;
        let type_name = tree.type_name();
        tree.try_cast::<Node>().ok_or_else(|| format!("layout '{}' page {}: {} returned a {}, not a layout box", self.name, n, from, type_name).into())
    }
    /// The page size its file gives, if it does: `page_size(o)`, or
    /// `page_size()`.
    fn page_size(&self, ctx: &NativeCallContext) -> RhaiResult<Option<Map>> {
        let Source::File { ast, .. } = &self.source else { return Ok(None) };
        let size = if ast.iter_functions().any(|f| f.name == "page_size" && f.params.len() == 1) {
            ctx.engine().call_fn::<Dynamic>(&mut Scope::new(), ast, "page_size", (Dynamic::from_map(self.options.clone()),))
        } else if ast.iter_functions().any(|f| f.name == "page_size" && f.params.is_empty()) {
            ctx.engine().call_fn::<Dynamic>(&mut Scope::new(), ast, "page_size", ())
        } else {
            return Ok(None);
        };
        let size = size.map_err(|e| format!("layout '{}' page_size(): {}", self.name, e))?;
        let type_name = size.type_name();
        size.try_cast::<Map>().map(Some)
            .ok_or_else(|| format!("layout '{}': page_size() should return #{{ width, height }}, got {}", self.name, type_name).into())
    }
}

fn load_layout(ctx: &NativeCallContext, layouts: &Sources, name: &str, options: &Map) -> RhaiResult<Layout> {
    if name.is_empty() || name.contains(['/', '\\']) || name.starts_with('.') {
        return Err(format!("layout: '{}' isn't a layout name; layouts are files in {}", name, layouts.root().display()).into());
    }
    let path = layouts.path(name);
    if !layouts.has(name) {
        let names = layouts.names().unwrap_or_default();
        return Err(format!("layout: no layout file {}; layouts: {}", path.display(), names.join(", ")).into());
    }
    let file = path.display().to_string();
    let ast = layouts.compile(ctx.engine(), name).map_err(|e| format!("layout '{}': {}", name, e))?;
    if !ast.iter_functions().any(|f| f.name == "page" && f.params.len() == 2) {
        return Err(format!("layout '{}': {} doesn't define page(n, info)", name, file).into());
    }
    let what = format!("layout '{}'", name);
    let defaults = super::options::declared_defaults(ctx.engine(), &ast, &what)?;
    let options = super::options::over_defaults(&format!("layout: {}", what), &defaults, options)?;
    Ok(Layout { name: name.to_string(), source: Source::File { ast: Rc::new(ast), file }, options })
}

/// What layout file `name` is: its options' defaults, its opening comment,
/// and whether it has an `example()` to preview with.
pub fn layout_info(engine: &Engine, layouts: &Sources, name: &str) -> Result<(Map, String, bool), String> {
    if !layouts.has(name) {
        return Err(format!("no layout named '{}'; layouts: {}", name, layouts.names().unwrap_or_default().join(", ")));
    }
    let what = format!("layout '{}'", name);
    let ast = layouts.compile(engine, name).map_err(|e| format!("{}: {}", what, e))?;
    if !ast.iter_functions().any(|f| f.name == "page" && f.params.len() == 2) {
        return Err(format!("{}: {} doesn't define page(n, info)", what, layouts.path(name).display()));
    }
    let defaults = super::options::declared_defaults(engine, &ast, &what)?;
    let source = layouts.read(name).map_err(|e| e.to_string())?;
    let example = ast.iter_functions().any(|f| f.name == "example" && f.params.is_empty());
    Ok((defaults, super::illustrations::description(&source, name), example))
}

/// What a layout file gives to preview it with: its `example()`, the
/// content to typeset (`#{ flows, roles, art, ... }`), if it has one.
pub fn layout_example(engine: &Engine, layouts: &Sources, name: &str) -> Result<Option<Map>, String> {
    let ast = layouts.compile(engine, name).map_err(|e| format!("layout '{}': {}", name, e))?;
    if !ast.iter_functions().any(|f| f.name == "example" && f.params.is_empty()) {
        return Ok(None);
    }
    let value = engine.call_fn::<Dynamic>(&mut Scope::new(), &ast, "example", ())
        .map_err(|e| format!("layout '{}' example(): {}", name, e))?;
    let type_name = value.type_name();
    value.try_cast::<Map>().map(Some)
        .ok_or_else(|| format!("layout '{}': example() should return what to typeset, #{{ flows, roles, art }}, got {}", name, type_name))
}

/// How a slot's text and strokes look: its role's settings with its own
/// changes, and how its text is set, if its type has a size.
struct Role {
    settings: RoleSettings,
    text: Option<TextStyle>,
}

impl Role {
    fn style(&self) -> &Style {
        &self.settings.style
    }
    /// How far set glyphs stray.
    fn jitter(&self) -> Jitter {
        Jitter::of(&self.settings.style)
    }
}

/// A flow of text, as far as it's been set.
struct FlowState {
    text: FlowText,
    /// The text's characters, without markup.
    chars: Vec<char>,
    cursor: usize,
    paragraph_start: bool,
    /// The whole text's glyphs in each role that's set it, and how each is
    /// drawn, made when first needed (glyph variants are picked at random).
    styled: HashMap<String, Styled>,
}

impl FlowState {
    fn new(text: FlowText) -> FlowState {
        FlowState { chars: text.text().chars().collect(), text, cursor: 0, paragraph_start: true, styled: HashMap::new() }
    }
    fn remaining(&self) -> usize {
        self.chars.len() - self.cursor
    }
}

/// A flow's notes, as far as they've been set.
struct FlowNotes {
    /// Their text, a paragraph each.
    state: FlowState,
    /// Where each note's marker is in the flow's text, and where the note
    /// ends in theirs, by index into the characters.
    markers: Vec<usize>,
    ends: Vec<usize>,
}

impl FlowNotes {
    /// How far into their text they can be set once the flow has been set
    /// up to `cursor`: to the end of the last note marked before it.
    fn limit(&self, cursor: usize) -> usize {
        let marked = self.markers.iter().filter(|&&at| at < cursor).count();
        if marked == 0 { 0 } else { self.ends[marked - 1] }
    }
}

/// Everything `typeset` was given, checked.
struct Content {
    width: f32,
    height: f32,
    name: String,
    flows: Vec<(String, FlowState)>,
    /// The notes of the flows that have them, by flow.
    notes: Vec<(String, FlowNotes)>,
    roles: HashMap<String, RoleSettings>,
    art: Map,
    max_pages: usize,
}

const CONTENT_KEYS: [&str; 7] = ["name", "width", "height", "flows", "roles", "art", "max_pages"];

impl Content {
    fn flow(&mut self, name: &str) -> RhaiResult<&mut FlowState> {
        match self.flows.iter().position(|(n, _)| n == name) {
            Some(i) => Ok(&mut self.flows[i].1),
            None => {
                let names: Vec<&str> = self.flows.iter().map(|(n, _)| n.as_str()).collect();
                Err(format!("typeset: the layout sets a flow '{}', but there's no such flow; flows: {}", name, names.join(", ")).into())
            }
        }
    }

    /// A slot's role: the content's role of its name, with the slot's
    /// overrides on top.
    fn role(&self, node: &Node, page: usize) -> RhaiResult<Role> {
        let caller = format!("typeset: page {}'s {}", page, node.kind.describe());
        let role = self.roles.get(&node.role);
        if role.is_none() && node.overrides.is_empty() && needs_role(&node.kind) {
            let mut names: Vec<&str> = self.roles.keys().map(|k| k.as_str()).collect();
            names.sort();
            return Err(format!("{} uses role '{}', which `roles` doesn't have; roles: {}", caller, node.role, names.join(", ")).into());
        }
        let settings = role.cloned().unwrap_or_default().with(&caller, &node.overrides)?;
        let text = match settings.type_.has_size() {
            false => None,
            true => {
                let size = settings.type_.size(&caller)?;
                let paragraph = &settings.paragraph;
                let mut text = TextStyle::new(size);
                text.line_height = paragraph.line_height();
                text.indent = paragraph.indent();
                text.hang = paragraph.hang();
                text.paragraph_gap = paragraph.paragraph_gap();
                text.spacing = settings.type_.tracking();
                text.clearance = paragraph.clearance();
                // Typesetting takes these in glyph scales.
                text.jagged = paragraph.line_start_jitter() / size;
                text.line_jitter = paragraph.line_gap_jitter() / size;
                text.split = paragraph.word_split();
                text.break_words = paragraph.break_words();
                text.align = paragraph.align();
                Some(text)
            }
        };
        Ok(Role { settings, text })
    }
}

fn needs_role(kind: &Kind) -> bool {
    matches!(kind, Kind::Flow(_) | Kind::Notes(_) | Kind::Label(_) | Kind::Initial(_) | Kind::Rule)
}

fn parse_content(caller: &str, content: &Map, layout: &Layout, ctx: &NativeCallContext) -> RhaiResult<Content> {
    check_keys(caller, content, &CONTENT_KEYS)?;
    let size = layout.page_size(ctx)?.unwrap_or_default();
    let dimension = |key: &str| -> RhaiResult<f32> {
        let value = number(caller, content, key)?.or(number(caller, &size, key)?)
            .ok_or_else(|| format!("{}: give the page's '{}' (the layout doesn't)", caller, key))?;
        if !(value > 0.0 && value.is_finite()) {
            return Err(format!("{}: '{}' must be positive, got {}", caller, key, value).into());
        }
        Ok(value)
    };
    let map = |key: &str| -> RhaiResult<Map> {
        match content.get(key) {
            None => Ok(Map::new()),
            Some(v) => v.clone().try_cast::<Map>().ok_or_else(|| format!("{}: '{}' should be a map", caller, key).into()),
        }
    };
    let (mut flows, mut notes) = (Vec::new(), Vec::new());
    let mut names: Vec<(String, Dynamic)> = map("flows")?.into_iter().map(|(k, v)| (k.to_string(), v)).collect();
    names.sort_by(|a, b| a.0.cmp(&b.0));
    for (name, text) in names {
        let text = FlowText::from_dynamic(&format!("{}: flow '{}'", caller, name), text)?;
        if matches!(text, FlowText::Symbols(_)) {
            return Err(format!("{}: flow '{}' is symbols of a symbol set, which a layout can't set yet: write them with write_block or write_at", caller, name).into());
        }
        if let FlowText::Marked(markdown) = &text
            && let Some((written, ends)) = markdown.notes_text()? {
            notes.push((name.clone(), FlowNotes { state: FlowState::new(FlowText::Marked(written)), markers: markdown.note_markers(), ends }));
        }
        flows.push((name, FlowState::new(text)));
    }
    let mut roles = HashMap::new();
    for (name, role) in map("roles")? {
        roles.insert(name.to_string(), RoleSettings::read(&format!("{} role '{}'", caller, name), &role)?);
    }
    let max_pages = match content.get("max_pages") {
        None => 200,
        Some(n) => n.as_int().ok().filter(|n| *n >= 1).map(|n| n as usize)
            .ok_or_else(|| format!("{}: 'max_pages' should be a whole number of at least 1", caller))?,
    };
    let name = match content.get("name") {
        None => layout.name.clone(),
        Some(name) => super::check_name(caller, name.clone())?,
    };
    Ok(Content { width: dimension("width")?, height: dimension("height")?, name, flows, notes, roles, art: map("art")?, max_pages })
}

/// A slot's place on the page: its box, and inside its padding.
#[derive(Clone, Copy)]
struct Placed {
    outer: Aabb,
    inner: Aabb,
}

fn rect_map(rect: Aabb) -> Map {
    let mut map = Map::new();
    map.insert("x".into(), Dynamic::from(rect.mins.x as f64));
    map.insert("y".into(), Dynamic::from(rect.mins.y as f64));
    map.insert("width".into(), Dynamic::from(rect.extents().x as f64));
    map.insert("height".into(), Dynamic::from(rect.extents().y as f64));
    let c = rect.center();
    map.insert("center".into(), Dynamic::from(super::Vec2::new(c.x as f64, c.y as f64)));
    map
}

/// Lay out a page's tree with stretch at `size`, giving each box its place.
/// `sizes` overrides boxes' widths and heights (from measuring their text).
fn compute(root: &Node, size: (f32, f32), sizes: &HashMap<usize, (Option<f32>, Option<f32>)>) -> RhaiResult<Vec<Placed>> {
    let mut stretch = stretch::Stretch::new();
    let nodes = {
        let mut all = Vec::new();
        root.walk(&mut all);
        all
    };
    // Build bottom up, children before parents; ids in walk order.
    fn build(stretch: &mut stretch::Stretch, node: &Node, index: &mut usize, page: (f32, f32), sizes: &HashMap<usize, (Option<f32>, Option<f32>)>, ids: &mut Vec<Option<stretch::node::Node>>) -> Result<stretch::node::Node, String> {
        let me = *index;
        *index += 1;
        ids.push(None);
        let mut children = Vec::new();
        for (i, child) in node.children.iter().enumerate() {
            let built = build(stretch, child, index, page, sizes, ids)?;
            // The container's gap, as margins between children.
            if i > 0 && node.gap > 0.0 {
                let mut style = *stretch.style(built).map_err(|e| format!("{:?}", e))?;
                let side = if node.kind == Kind::Row { &mut style.margin.start } else { &mut style.margin.top };
                *side = match *side {
                    Dimension::Points(m) => Dimension::Points(m + node.gap),
                    Dimension::Undefined => Dimension::Points(node.gap),
                    other => other,
                };
                stretch.set_style(built, style).map_err(|e| format!("{:?}", e))?;
            }
            children.push(built);
        }
        let mut style = node.style;
        if me == 0 {
            // The root is the page.
            style.size = Size { width: Dimension::Points(page.0), height: Dimension::Points(page.1) };
        }
        if let Some((w, h)) = sizes.get(&me) {
            if let Some(w) = w { style.size.width = Dimension::Points(*w); }
            if let Some(h) = h { style.size.height = Dimension::Points(*h); }
        }
        let id = stretch.new_node(style, children).map_err(|e| format!("{:?}", e))?;
        ids[me] = Some(id);
        Ok(id)
    }
    let mut ids = Vec::new();
    let root_id = build(&mut stretch, root, &mut 0, size, sizes, &mut ids).map_err(|e| format!("typeset: stretch: {}", e))?;
    stretch.compute_layout(root_id, Size { width: Number::Defined(size.0), height: Number::Defined(size.1) })
        .map_err(|e| format!("typeset: stretch couldn't lay the page out: {:?}", e))?;
    // Absolute places: each box's location is from its parent's corner.
    let mut placed = vec![Placed { outer: Aabb::new_invalid(), inner: Aabb::new_invalid() }; nodes.len()];
    fn place(stretch: &stretch::Stretch, node: &Node, index: &mut usize, origin: PVec, ids: &[Option<stretch::node::Node>], placed: &mut [Placed]) {
        let me = *index;
        *index += 1;
        let layout = stretch.layout(ids[me].expect("built")).expect("laid out");
        let min = origin + PVec::new(layout.location.x, layout.location.y);
        let outer = Aabb::new(min, min + PVec::new(layout.size.width, layout.size.height));
        let resolve = |d: Dimension| match d {
            Dimension::Points(p) => p,
            Dimension::Percent(f) => f * layout.size.width,
            _ => 0.0,
        };
        let p = node.style.padding;
        let inner = Aabb::new(
            outer.mins + PVec::new(resolve(p.start), resolve(p.top)),
            (outer.maxs - PVec::new(resolve(p.end), resolve(p.bottom))).max(outer.mins + PVec::new(resolve(p.start), resolve(p.top))),
        );
        placed[me] = Placed { outer, inner };
        for child in &node.children {
            place(stretch, child, index, min, ids, placed);
        }
    }
    place(&stretch, root, &mut 0, PVec::ZERO, &ids, &mut placed);
    Ok(placed)
}

/// Text a slot sets: its glyphs as they're drawn, from which of them it
/// starts, its characters from there, and whether it starts a paragraph.
struct SlotText<'a> {
    styled: &'a Styled,
    start: usize,
    chars: &'a [char],
    paragraph_start: bool,
}

impl SlotText<'_> {
    fn glyphs(&self) -> &[Symbol] {
        &self.styled.glyphs[self.start..self.start + self.chars.len()]
    }
}

fn slot_text<'a>(content: &'a mut Content, node: &Node, role: &Role, labels: &'a HashMap<usize, (Styled, Vec<char>)>, index: usize, symdict: &FontBook, rng: &Stream) -> RhaiResult<Option<SlotText<'a>>> {
    match &node.kind {
        Kind::Flow(name) | Kind::Initial(name) => {
            let caller = format!("typeset: {} in role '{}'", node.kind.describe(), node.role);
            let flow = content.flow(name)?;
            if !flow.styled.contains_key(&node.role) {
                let styled = Styled::new(&caller, &flow.text, &role.settings.type_, &role.settings.spans, symdict, &mut *rng.borrow_mut())?;
                flow.styled.insert(node.role.clone(), styled);
            }
            let start = flow.cursor;
            Ok(Some(SlotText { styled: &flow.styled[&node.role], start, chars: &flow.chars[start..], paragraph_start: flow.paragraph_start }))
        }
        Kind::Notes(name) => {
            let caller = format!("typeset: {} in role '{}'", node.kind.describe(), node.role);
            let cursor = content.flow(name)?.cursor;
            let Some((_, notes)) = content.notes.iter_mut().find(|(n, _)| n == name) else {
                return Ok(None);
            };
            let limit = notes.limit(cursor);
            let flow = &mut notes.state;
            if !flow.styled.contains_key(&node.role) {
                let styled = Styled::new(&caller, &flow.text, &role.settings.type_, &role.settings.spans, symdict, &mut *rng.borrow_mut())?;
                flow.styled.insert(node.role.clone(), styled);
            }
            let start = flow.cursor;
            Ok(Some(SlotText { styled: &flow.styled[&node.role], start, chars: &flow.chars[start..limit.max(start)], paragraph_start: flow.paragraph_start }))
        }
        Kind::Label(_) => {
            let (styled, chars) = &labels[&index];
            Ok(Some(SlotText { styled, start: 0, chars, paragraph_start: true }))
        }
        _ => Ok(None),
    }
}

/// How art goes into a box: fitted whole, repeated along it as a band
/// (turned, or following the band), or tiled so many across.
#[derive(Clone, Copy)]
enum Fit {
    Whole,
    Band(Option<f32>),
    Tiles(usize),
}

/// The art named `name` drawn into `rect` as `how` says, in `style`; art
/// that's a function is made to measure, called with the box.
#[allow(clippy::too_many_arguments)]
fn art_into(ctx: &NativeCallContext, caller: &str, content: &Content, name: &str, style: &Style, rect: Aabb, how: Fit, rng: &Stream) -> RhaiResult<Vec<Stroke>> {
    let art = content.art.get(name).cloned().ok_or_else(|| {
        let mut names: Vec<&str> = content.art.keys().map(|k| k.as_str()).collect();
        names.sort();
        format!("{}: there's no art named '{}'; art: {}", caller, name, names.join(", "))
    })?;
    if let Some(f) = art.clone().try_cast::<FnPtr>() {
        // Made to measure: drawn as it comes.
        let made = f.call_within_context::<Dynamic>(ctx, (Dynamic::from_map(rect_map(rect)),))
            .map_err(|e| format!("{}: {}", caller, e))?;
        return art_strokes(caller, &made, style, rng);
    }
    let strokes = art_strokes(caller, &art, style, rng)?;
    let from = bounds_of(&strokes);
    Ok(if from.mins.x > from.maxs.x {
        Vec::new()
    } else {
        match how {
            Fit::Band(turn) => band(&strokes, from, rect, turn),
            Fit::Tiles(across) if across > 0 => tiles(&strokes, from, rect, across),
            _ => strokes.into_iter().map(|s| Stroke { path: fitted(&s.path, from, rect), ..s }).collect(),
        }
    })
}

/// Art tiled `across` copies across `rect`, each scaled to fit its column,
/// in as many whole rows as fit, up from the foot of the box.
fn tiles(strokes: &[Stroke], from: Aabb, rect: Aabb, across: usize) -> Vec<Stroke> {
    let art = from.extents().max(PVec::splat(1e-3));
    let width = rect.extents().x / across as f32;
    let scale = (width / art.x).min(rect.extents().y.max(0.0) / art.y);
    let height = art.y * scale;
    if !(height > 0.0 && width > 0.0) {
        return Vec::new();
    }
    let rows = ((rect.extents().y / height + 1e-3).floor() as usize).min(MAX_BAND_REPEATS / across);
    let mut out = Vec::new();
    for row in 0..rows {
        for column in 0..across {
            let at = PVec::new(rect.mins.x + width * (column as f32 + 0.5), rect.maxs.y - height * (row as f32 + 0.5));
            for s in strokes {
                let path = s.path.clone().translated_by(-from.center()).scaled_by(scale).translated_by(at);
                out.push(Stroke { path, ..s.clone() });
            }
        }
    }
    out
}

/// Fit `path` into `rect`, keeping its proportions, centred.
fn fitted(path: &StrokePath, from: Aabb, rect: Aabb) -> StrokePath {
    let size = from.extents().max(PVec::splat(1e-3));
    let scale = (rect.extents().x / size.x).min(rect.extents().y / size.y);
    path.clone().translated_by(-from.center()).scaled_by(scale).translated_by(rect.center())
}

/// Strokes of art: a canvas's own, or a path or glyph in `style`, gone
/// over as its hand goes, from `rng`.
fn art_strokes(caller: &str, art: &Dynamic, style: &Style, rng: &Stream) -> RhaiResult<Vec<Stroke>> {
    let styled = |path: StrokePath| -> RhaiResult<Vec<Stroke>> {
        let mut rng = rng.borrow_mut();
        let mut canvas = CanvasData::new(split(&mut rng));
        canvas.add_path(path, style, &mut rng);
        Ok(canvas.strokes)
    };
    if let Some(canvas) = super::symbolic::canvas_of(art) {
        Ok(canvas.borrow().strokes.clone())
    } else if let Some(path) = art.clone().try_cast::<Path>() {
        styled(path.get())
    } else if let Some(glyph) = art.clone().try_cast::<Glyph>() {
        let mut rng = rng.borrow_mut();
        let mut canvas = CanvasData::new(split(&mut rng));
        super::glyphs::add_glyph(&mut canvas, &glyph, style, &mut rng)?;
        Ok(canvas.strokes)
    } else {
        Err(format!("{}: art should be a canvas, path, glyph or function, got {}", caller, art.type_name()).into())
    }
}

/// The art's lines' bounds (not their widths, which don't scale).
fn bounds_of(strokes: &[Stroke]) -> Aabb {
    let mut bounds = Aabb::new_invalid();
    for (points, _) in strokes.iter().flat_map(|s| s.path.flattened(0.5)) {
        for p in points {
            bounds.take_point(p);
        }
    }
    bounds
}

/// Lay out and fill one page. Returns the page's canvas and whether any
/// flow moved on.
#[allow(clippy::too_many_arguments)]
fn typeset_page(ctx: &NativeCallContext, root: &Node, n: usize, content: &mut Content, symdict: &FontBook, rng: &Stream) -> RhaiResult<(CanvasData, bool)> {
    let mut nodes = Vec::new();
    root.walk(&mut nodes);
    let roles: Vec<Option<Role>> = nodes.iter().map(|node| {
        if node.kind.is_container() || node.kind == Kind::Spacer { Ok(None) } else { content.role(node, n).map(Some) }
    }).collect::<RhaiResult<_>>()?;
    // Labels' glyphs, made once.
    let mut labels = HashMap::new();
    for (i, node) in nodes.iter().enumerate() {
        if let Kind::Label(text) = &node.kind {
            let role = roles[i].as_ref().expect("labels have roles");
            let caller = format!("typeset: page {}'s {} in role '{}'", n, node.kind.describe(), node.role);
            let styled = Styled::new(&caller, &FlowText::Plain(text.clone()), &role.settings.type_, &role.settings.spans, symdict, &mut *rng.borrow_mut())?;
            labels.insert(i, (styled, text.chars().collect::<Vec<char>>()));
        }
    }
    // Lay out; then size boxes left to their text by it, and again.
    let page = (content.width, content.height);
    let mut sizes: HashMap<usize, (Option<f32>, Option<f32>)> = HashMap::new();
    let mut placed = compute(root, page, &sizes)?;
    for _ in 0..2 {
        let mut changed = false;
        for (i, node) in nodes.iter().enumerate() {
            if !matches!(node.kind, Kind::Flow(_) | Kind::Label(_)) || !(node.auto_size.0 || node.auto_size.1) || node.style.flex_grow > 0.0 {
                continue;
            }
            let Some(text_style) = roles[i].as_ref().and_then(|r| r.text.clone()) else { continue };
            let role = roles[i].as_ref().expect("text slots have roles");
            let Some(text) = slot_text(content, node, role, &labels, i, symdict, rng)? else { continue };
            let (glyphs, chars, paragraph_start) = (text.glyphs(), text.chars, text.paragraph_start);
            let pad = placed[i].outer.extents() - placed[i].inner.extents();
            let mut width = placed[i].inner.extents().x;
            let mut rng0 = <rand::rngs::StdRng as rand::SeedableRng>::seed_from_u64(0);
            if node.auto_size.0 && width < text_style.size {
                // As wide as its text on one line, up to the page.
                let line = Aabb::new(PVec::ZERO, PVec::new(page.0 * 4.0, text_style.size * text_style.line_height));
                width = set_text(line, &text_style, glyphs, chars, paragraph_start, None, &mut rng0).width.min(page.0 - pad.x).max(text_style.size);
            }
            let tall = Aabb::new(PVec::ZERO, PVec::new(width, page.1 * 4.0));
            let height = set_text(tall, &text_style, glyphs, chars, paragraph_start, None, &mut rng0).height;
            // Rounded up: stretch rounds boxes to whole units.
            let want = (
                node.auto_size.0.then_some((width + pad.x).ceil() + 1.0),
                node.auto_size.1.then_some((height + pad.y).ceil() + 1.0),
            );
            if sizes.get(&i) != Some(&want) {
                sizes.insert(i, want);
                changed = true;
            }
        }
        if !changed {
            break;
        }
        placed = compute(root, page, &sizes)?;
    }

    let mut canvas = CanvasData::new(split(&mut rng.borrow_mut()));
    let mut avoid = AvoidanceTree::new();
    let mut moved = false;
    let draw = |canvas: &mut CanvasData, path: StrokePath, style: &Style| -> RhaiResult<()> {
        check_finite("typeset", &path)?;
        canvas.add_path(path, style, &mut *rng.borrow_mut());
        Ok(())
    };
    let keep_clear = |avoid: &mut AvoidanceTree, node: &Node, rect: Aabb, drawn: &[PVec]| match node.wrap {
        Wrap::Box => avoid.add_polygon(&[rect.mins, PVec::new(rect.maxs.x, rect.mins.y), rect.maxs, PVec::new(rect.mins.x, rect.maxs.y)], 0.0),
        Wrap::Hull => avoid.add_hull(drawn, 0.0),
        Wrap::None => {}
    };
    // Everything but flowing text first, so text can wrap around it.
    for (i, node) in nodes.iter().enumerate() {
        let Placed { outer, inner } = placed[i];
        let caller = format!("typeset: page {}'s {}", n, node.kind.describe());
        if let Some(border) = &node.border {
            let style = match border {
                Border::Style(style) => style,
                Border::Role(name) => &content.roles.get(name).ok_or_else(|| format!("{}: its border's role '{}' isn't in `roles`", caller, name))?.style,
            };
            draw(&mut canvas, StrokePath::rectangle(outer.center(), outer.extents().x, outer.extents().y), style)?;
        }
        let role = roles[i].as_ref();
        match &node.kind {
            Kind::Rule => {
                let style = role.expect("rules have roles").style();
                let line = penwork::rule(&inner, node.extras.rule);
                keep_clear(&mut avoid, node, outer, &line.points_within());
                draw(&mut canvas, line, style)?;
            }
            Kind::Figure(name) | Kind::Band(name) => {
                let style = role.expect("art has a role").style();
                let how = if let Kind::Band(_) = node.kind { Fit::Band(node.turn) } else { Fit::Whole };
                let strokes = art_into(ctx, &caller, content, name, style, inner, how, rng)?;
                let points: Vec<PVec> = strokes.iter().flat_map(|s| s.path.points_within()).collect();
                keep_clear(&mut avoid, node, outer, &points);
                // Gone over already, as they were drawn.
                for stroke in strokes {
                    check_finite("typeset", &stroke.path)?;
                    canvas.strokes.push(stroke);
                }
            }
            Kind::Initial(_) | Kind::Label(_) => {
                let role = role.expect("text slots have roles");
                let style = role.style().clone();
                let text_style = role.text.clone();
                let Some(text) = slot_text(content, node, role, &labels, i, symdict, rng)? else { continue };
                // What an initial's frame and crown take up, for text to wrap round.
                let mut framed = Vec::new();
                let (set, consumed) = if let Kind::Initial(_) = node.kind {
                    // The next letter, filling the box, in its ink.
                    let glyphs = text.glyphs();
                    let Some(k) = glyphs.iter().zip(text.chars).position(|(g, c)| !g.is_blank() && *c != '\n') else { continue };
                    let mut glyph = glyphs[k].clone();
                    glyph.set_scale(1.0);
                    let hull = glyph.hull_aabb();
                    let scale = (inner.extents().x * 2.0 / hull.extents().x).min(inner.extents().y * 2.0 / hull.extents().y);
                    glyph.scale_by(scale);
                    glyph.set_position(inner.center() - hull.center() * glyph.scale() / 2.0);
                    let ink = text.styled.look(text.start + k).ink.on(&caller, &style)?;
                    super::glyphs::add_fills(&mut canvas, std::slice::from_ref(&glyph), &ink, &mut rng.borrow_mut())?;
                    draw(&mut canvas, glyph.placed_strokepath(), &ink)?;
                    let over_ink = |look: &Option<Dynamic>| -> RhaiResult<Style> {
                        look.as_ref().map_or(Ok(ink.clone()), |l| Style::given(&caller, l, &ink))
                    };
                    if let Some((crown, look)) = &node.extras.boxed {
                        let frame = penwork::crowned_box(&outer, *crown);
                        framed = frame.points_within();
                        draw(&mut canvas, frame, &over_ink(look)?)?;
                    }
                    if let Some((length, look)) = &node.extras.filigree {
                        let length = length.unwrap_or(3.0 * outer.extents().y);
                        draw(&mut canvas, penwork::filigree(&outer, length), &over_ink(look)?)?;
                    }
                    (vec![glyph], k + 1)
                } else {
                    let text_style = text_style.ok_or_else(|| format!("{}: its role '{}' needs a type with a 'glyph_scale'", caller, node.role))?;
                    let avoid = avoiding_paint(&avoid, role.style());
                    let mut setting = set_slot(inner, &text_style, role, text.glyphs(), text.chars, text.paragraph_start, &avoid, rng);
                    role.jitter().apply(&mut setting.placed, &mut *rng.borrow_mut());
                    text.styled.draw(&mut canvas, &setting, text.start, &style, &avoid, text_style.clearance, &mut *rng.borrow_mut())?;
                    (setting.placed, setting.consumed)
                };
                let points: Vec<PVec> = set.iter().flat_map(|g| g.footprint()).chain(framed).collect();
                keep_clear(&mut avoid, node, outer, &points);
                if let Kind::Initial(name) = &node.kind {
                    let flow = content.flow(name)?;
                    flow.cursor += consumed;
                    flow.paragraph_start = false;
                    moved = true;
                }
            }
            _ => {}
        }
    }
    // Then the flows, in order, and then their notes, as far as the flows
    // have gone.
    let flows_then_notes = nodes.iter().enumerate().filter(|(_, n)| matches!(n.kind, Kind::Flow(_)))
        .chain(nodes.iter().enumerate().filter(|(_, n)| matches!(n.kind, Kind::Notes(_))));
    for (i, node) in flows_then_notes {
        let (Kind::Flow(name) | Kind::Notes(name)) = &node.kind else { continue };
        let caller = format!("typeset: page {}'s {}", n, node.kind.describe());
        let role = roles[i].as_ref().expect("text slots have roles");
        let style = role.style().clone();
        let text_style = role.text.clone().ok_or_else(|| format!("{}: its role '{}' needs a type with a 'glyph_scale'", caller, node.role))?;
        let Some(text) = slot_text(content, node, role, &labels, i, symdict, rng)? else { continue };
        let inner = placed[i].inner;
        if text.glyphs().is_empty() {
            // A slot the flow never reaches: all of it filled.
            if let Some(filler) = &node.extras.filler {
                fill_rest(ctx, &caller, &mut canvas, content, filler, inner, text_style.size, rng)?;
            }
            continue;
        }
        let avoid = avoiding_paint(&avoid, role.style());
        let mut setting = set_slot(inner, &text_style, role, text.glyphs(), text.chars, text.paragraph_start, &avoid, rng);
        role.jitter().apply(&mut setting.placed, &mut *rng.borrow_mut());
        text.styled.draw(&mut canvas, &setting, text.start, &style, &avoid, text_style.clearance, &mut *rng.borrow_mut())?;
        let flow = match node.kind {
            Kind::Notes(_) => &mut content.notes.iter_mut().find(|(n, _)| n == name).expect("set notes are a flow's").1.state,
            _ => content.flow(name)?,
        };
        flow.cursor += setting.consumed;
        flow.paragraph_start = setting.paragraph_start;
        moved |= setting.consumed > 0;
        // The flow ends here: what's left under its text filled.
        if let Some(filler) = &node.extras.filler && flow.remaining() == 0 {
            let slack = (inner.extents().y - setting.height).max(0.0) * role.settings.paragraph.valign();
            let gap = filler.gap.unwrap_or(text_style.size);
            let top = inner.mins.y + slack + setting.height + gap;
            if top < inner.maxs.y {
                let rest = Aabb::new(PVec::new(inner.mins.x, top), inner.maxs);
                fill_rest(ctx, &caller, &mut canvas, content, filler, rest, text_style.size, rng)?;
            }
        }
    }
    Ok((canvas, moved))
}

/// A filler's art in what's left of a slot, `rest`, if it's at least the
/// filler's `min` tall (or two of the flow's glyph scales): in the role of
/// the art's name, as a figure's would be.
#[allow(clippy::too_many_arguments)]
fn fill_rest(ctx: &NativeCallContext, caller: &str, canvas: &mut CanvasData, content: &Content, filler: &Filler, rest: Aabb, size: f32, rng: &Stream) -> RhaiResult<()> {
    if rest.extents().y < filler.min.unwrap_or(2.0 * size) || rest.extents().x <= 0.0 {
        return Ok(());
    }
    let style = content.roles.get(&filler.art).cloned().unwrap_or_default().style;
    let caller = format!("{}'s filler", caller);
    for stroke in art_into(ctx, &caller, content, &filler.art, &style, rest, Fit::Tiles(filler.tile), rng)? {
        check_finite("typeset", &stroke.path)?;
        canvas.strokes.push(stroke);
    }
    Ok(())
}

/// Set text in a slot: fitted if its role says, and placed down the box as
/// its role says.
#[allow(clippy::too_many_arguments)]
/// What text drawn in `style` keeps clear of: `avoid`, and the parts of a
/// picture its image paint avoids.
fn avoiding_paint<'a>(avoid: &'a AvoidanceTree, style: &Style) -> std::borrow::Cow<'a, AvoidanceTree> {
    match style.color() {
        crate::journal::canvas::StrokeColor::Image(paint) if !paint.avoided().is_empty() => {
            let mut both = avoid.clone();
            paint.add_avoided(&mut both, 0.0);
            std::borrow::Cow::Owned(both)
        }
        _ => std::borrow::Cow::Borrowed(avoid),
    }
}

fn set_slot(rect: Aabb, style: &TextStyle, role: &Role, glyphs: &[Symbol], chars: &[char], paragraph_start: bool, avoid: &AvoidanceTree, rng: &Stream) -> crate::journal::typeset::Setting {
    let mut style = style.clone();
    if role.settings.paragraph.fit()
        && let Some(size) = fitting_size(rect, &style, glyphs, chars, paragraph_start, Some(avoid)) {
        style.size = size;
    }
    let mut setting = set_text(rect, &style, glyphs, chars, paragraph_start, Some(avoid), &mut *rng.borrow_mut());
    let slack = (rect.extents().y - setting.height).max(0.0) * role.settings.paragraph.valign();
    if slack > 0.0 {
        for glyph in &mut setting.placed {
            glyph.translate_by(PVec::new(0.0, slack));
        }
    }
    setting
}

/// The most times a band repeats its art.
const MAX_BAND_REPEATS: usize = 2000;

/// Art repeated along a band: scaled to the band's breadth and spaced
/// evenly along it, turned to run along it (or by `turn`).
fn band(strokes: &[Stroke], from: Aabb, rect: Aabb, turn: Option<f32>) -> Vec<Stroke> {
    let (length, breadth) = (rect.extents().x.max(rect.extents().y), rect.extents().x.min(rect.extents().y));
    let along_x = rect.extents().x >= rect.extents().y;
    let art = from.extents().max(PVec::splat(1e-3));
    // Turned a quarter when the art runs the other way from the band.
    let turn = turn.unwrap_or(if (art.x >= art.y) == along_x { 0.0 } else { std::f32::consts::FRAC_PI_2 });
    let quarter = (turn / std::f32::consts::FRAC_PI_2).round() as i32 % 2 != 0;
    let (art_along, art_across) = if quarter == along_x { (art.y, art.x) } else { (art.x, art.y) };
    if !(breadth > 0.0 && length > 0.0) {
        return Vec::new();
    }
    let scale = breadth / art_across;
    let tile = (art_along * scale).max(length / MAX_BAND_REPEATS as f32);
    let count = ((length / tile).floor() as usize).clamp(1, MAX_BAND_REPEATS);
    let step = length / count as f32;
    let mut out = Vec::new();
    for k in 0..count {
        let along = -length / 2.0 + step * (k as f32 + 0.5);
        let at = rect.center() + if along_x { PVec::new(along, 0.0) } else { PVec::new(0.0, along) };
        for s in strokes {
            let path = s.path.clone().translated_by(-from.center()).rotated_by(turn).scaled_by(scale).translated_by(at);
            out.push(Stroke { path, ..s.clone() });
        }
    }
    out
}

/// A call's own stream (see random.rs): typesetting's choices and its
/// pages' strokes draw on one, each page keeping a split of it.
type Stream = std::cell::RefCell<rand::rngs::StdRng>;

fn typeset(ctx: NativeCallContext, layout: &mut Layout, content: Map, symdict: &FontBook, rng: &SharedRng) -> RhaiResult<Array> {
    let caller = "typeset";
    let mut content = parse_content(caller, &content, layout, &ctx)?;
    let stream = Stream::new(rng.borrow_mut().stream());
    let rng = &stream;
    let mut pages = Array::new();
    // What's left of each flow and of each flow's notes, named.
    let left = |content: &Content, count: bool| -> Vec<String> {
        let flows = content.flows.iter().map(|(name, f)| (format!("'{}'", name), f.remaining()));
        let notes = content.notes.iter().map(|(name, n)| (format!("'{}' notes", name), n.state.remaining()));
        flows.chain(notes).filter(|(_, r)| *r > 0).map(|(name, r)| if count { format!("{} ({} characters)", name, r) } else { name }).collect()
    };
    for n in 0.. {
        if left(&content, false).is_empty() && n > 0 {
            break;
        }
        if n >= content.max_pages {
            return Err(format!("{}: still text left after {} pages (max_pages): {}", caller, n, left(&content, true).join(", ")).into());
        }
        let mut info = Map::new();
        info.insert("width".into(), Dynamic::from(content.width as f64));
        info.insert("height".into(), Dynamic::from(content.height as f64));
        info.insert("flows".into(), Dynamic::from_map(content.flows.iter().map(|(name, f)| (name.into(), Dynamic::from(f.remaining() as i64))).collect()));
        info.insert("notes".into(), Dynamic::from_map(content.notes.iter().map(|(name, n)| (name.into(), Dynamic::from(n.state.remaining() as i64))).collect()));
        info.insert("art".into(), Dynamic::from_array(content.art.keys().map(|k| Dynamic::from(k.to_string())).collect()));
        info.insert("options".into(), Dynamic::from_map(layout.options.clone()));
        let root = layout.page(&ctx, n, info)?;
        let (mut canvas, moved) = typeset_page(&ctx, &root, n, &mut content, symdict, rng)?;
        let left = left(&content, false);
        if !moved && !left.is_empty() {
            return Err(format!("{}: page {} sets none of what's left of flow(s) {}; give them slots, or more room", caller, n, left.join(", ")).into());
        }
        let name = format!("{}_{}", content.name, n);
        canvas.frame = Some(Frame::whole(Aabb::new(PVec::ZERO, PVec::new(content.width, content.height))));
        pages.push(Dynamic::from(Page { name: Some(name), canvases: vec![canvas], ..Page::default() }));
    }
    Ok(pages)
}

pub fn register(engine: &mut Engine, symdict: Rc<FontBook>, rng: SharedRng, layouts: Sources) {
    engine.register_type_with_name::<Node>("LayoutBox");
    engine.register_type_with_name::<Layout>("Layout");
    engine.register_type_with_name::<FlexStyle>("FlexStyle");
    super::options::register_settings::<FlexStyle>(engine);
    engine.register_fn("new_flex_style", FlexStyle::default);
    engine.register_fn("new_flex_style", |options: Map| FlexStyle::default().with("new_flex_style", &options));
    for (name, kind) in [("row", Kind::Row), ("column", Kind::Column)] {
        let k = kind.clone();
        engine.register_fn(name, move |children: Array| Node::new(name, k.clone(), Map::new(), children));
        engine.register_fn(name, move |children: Array, options: Map| Node::new(name, kind.clone(), options, children));
    }
    type Leaf = fn(String) -> Kind;
    for (name, make) in [
        ("flow", Kind::Flow as Leaf), ("notes", Kind::Notes as Leaf), ("label", Kind::Label as Leaf), ("initial", Kind::Initial as Leaf),
        ("figure", Kind::Figure as Leaf), ("band", Kind::Band as Leaf),
    ] {
        engine.register_fn(name, move |text: &str| Node::new(name, make(text.to_string()), Map::new(), Array::new()));
        engine.register_fn(name, move |text: &str, options: Map| Node::new(name, make(text.to_string()), options, Array::new()));
    }
    for (name, kind) in [("rule", Kind::Rule), ("spacer", Kind::Spacer)] {
        let k = kind.clone();
        engine.register_fn(name, move || Node::new(name, k.clone(), Map::new(), Array::new()));
        engine.register_fn(name, move |options: Map| Node::new(name, kind.clone(), options, Array::new()));
    }
    let given_options = layouts.clone();
    engine.register_fn("layout", move |ctx: NativeCallContext, name: &str| load_layout(&ctx, &layouts, name, &Map::new()));
    engine.register_fn("layout", move |ctx: NativeCallContext, name: &str, options: Map| load_layout(&ctx, &given_options, name, &options));
    engine.register_fn("new_layout", |name: &str, page: FnPtr| -> RhaiResult<Layout> {
        Ok(Layout { name: super::check_name("new_layout", Dynamic::from(name.to_string()))?, source: Source::Function(page), options: Map::new() })
    });
    engine.register_get("name", |l: &mut Layout| l.name.clone());
    engine.register_fn("typeset", move |ctx: NativeCallContext, layout: &mut Layout, content: Map| typeset(ctx, layout, content, &symdict, &rng));
}

#[cfg(test)]
mod tests {
    use super::super::{Entry, JournalEngine};
    use crate::journal::canvas::Canvas as JournalCanvas;
    use crate::journal::fonts::FontBook;
    use std::rc::Rc;

    fn engine() -> JournalEngine {
        let symd = FontBook::from_file(crate::journal::fonts::DEFAULT_GLYPHSETS).expect("Failed to load fonts.json");
        JournalEngine::new(Rc::new(symd))
    }

    const SETUP: &str = r#"
        let ink = new_style(new_brush_style("black", "Ink Pen", #{ brush_size: 1.0 }), new_handwriting_style());
        let red = new_style(new_brush_style("darkred", "Ink Pen", #{ brush_size: 1.0 }), new_handwriting_style());
        let font = glyphset("loche_upper");
        let words = "the quick brown fox jumps over the lazy dog ";
        let roles = #{
            body: #{ style: ink, type: new_type_style(font, 12.0) },
            initial: #{ style: red, type: #{ glyphset: font } },
            heading: #{ style: red, type: new_type_style(font, 30.0), paragraph: #{ align: "center" } },
            divider: #{ style: red },
            rule: #{ style: red },
        };
        fn two_columns(n, info) {
            column([
                if n == 0 { flow("title", #{ flex: #{ height: 40 }, role: "heading", paragraph: #{ fit: true } }) } else { spacer(#{ flex: #{ height: 40 } }) },
                row([
                    column([
                        if n == 0 { initial("body", #{ flex: #{ position: "absolute", top: 0, left: 0, width: 40, height: 40 } }) } else { spacer() },
                        flow("body", #{ flex: #{ grow: 1 } }),
                    ], #{ flex: #{ grow: 1 } }),
                    band("divider", #{ flex: #{ width: 6 } }),
                    flow("body", #{ flex: #{ grow: 1 } }),
                ], #{ flex: #{ grow: 1, gap: 10 } }),
                rule(#{ flex: #{ height: 4 } }),
            ], #{ flex: #{ padding: 20, gap: 10 } })
        }
        let book = new_layout("book", Fn("two_columns"));
    "#;

    fn build(script: &str) -> Result<Entry, String> {
        engine().build_entry_str(&format!("{}\n{}", SETUP, script))
    }

    /// Glyph strokes on each page, and where they are.
    fn glyph_centres(entry: &Entry, page: usize, color: &str) -> Vec<parry2d::math::Vec2> {
        entry.pages[page].canvases()[0].strokes.iter()
            .filter(|s| *s.style.color() == crate::journal::canvas::StrokeColor::from(color))
            .map(|s| {
                let points = s.path.points_within();
                points.iter().fold(parry2d::math::Vec2::ZERO, |a, p| a + *p) / points.len() as f32
            })
            .collect()
    }

    #[test]
    fn text_chains_through_columns_and_pages_until_it_runs_out() {
        let entry = build(r#"
            let text = words + words + words + words + words + words + words + words;
            text = text + text + text;
            journal_entry.add(book.typeset(#{
                width: 400, height: 300, flows: #{ title: "Title", body: text }, roles: roles,
                art: #{ divider: new_circle(vec2(0.0, 0.0), 3.0) },
            }));
        "#).expect("script should run");
        assert!(entry.pages.len() > 1, "{} pages", entry.pages.len());
        let labels: Vec<String> = entry.pages.iter().enumerate().map(|(i, p)| p.label(i)).collect();
        assert_eq!(labels[..2], ["book_0", "book_1"]);
        // Every letter set once: one stroke per non-blank glyph, the drop
        // cap's included (in red, with the title and ornaments).
        let letters = ("the quick brown fox jumps over the lazy dog ".len() - 9) * 24;
        let body: usize = (0..entry.pages.len()).map(|p| glyph_centres(&entry, p, "black").len()).sum();
        assert_eq!(body + 1, letters);
        // Pages fill both columns before the next page starts.
        let first = glyph_centres(&entry, 0, "black");
        assert!(first.iter().any(|p| p.x < 190.0) && first.iter().any(|p| p.x > 210.0));
        // Pages render the whole page, every time.
        for page in &entry.pages {
            let canvas: JournalCanvas = page.canvases()[0].clone().into();
            let frame = canvas.frame().expect("typeset pages are framed");
            assert_eq!((frame.page.extents().x, frame.page.extents().y), (400.0, 300.0));
        }
    }

    #[test]
    fn text_wraps_around_the_drop_cap() {
        let entry = build(r#"
            let text = words + words + words + words + words + words;
            journal_entry.add(book.typeset(#{
                width: 400, height: 300, flows: #{ title: "Title", body: text }, roles: roles,
                art: #{ divider: new_circle(vec2(0.0, 0.0), 3.0) },
            }));
        "#).expect("script should run");
        // The drop cap's box is 40 x 40 at the column's corner, (20, 70).
        for p in glyph_centres(&entry, 0, "black") {
            assert!(!(p.x < 60.0 + 3.0 && p.y < 110.0), "a glyph at {:?} overlaps the drop cap", p);
        }
        // The drop cap is the first letter, "t", and the text goes on from "he".
        let red = glyph_centres(&entry, 0, "darkred");
        assert!(red.iter().any(|p| p.x > 20.0 && p.x < 60.0 && p.y > 70.0 && p.y < 110.0), "{:?}", red);
    }

    #[test]
    fn layout_files_load_by_name() {
        let entry = build(r#"
            let pages = layout("captioned_figure").typeset(#{
                flows: #{ caption: "a circle" },
                roles: #{ caption: #{ style: red, type: new_type_style(font, 40.0) }, figure: #{ style: ink } },
                art: #{ figure: new_circle(vec2(0.0, 0.0), 1.0) },
            });
            if pages.len() != 1 { throw "one page"; }
            journal_entry.add(pages);
        "#).expect("script should run");
        let canvas: JournalCanvas = entry.pages[0].canvases()[0].clone().into();
        // The page size from the file, and the circle fitted to its box.
        assert_eq!(canvas.frame().unwrap().page.extents().x, 1400.0);
        let circle = &canvas.strokes()[0];
        let xs: Vec<f32> = circle.path.points_within().iter().map(|p| p.x).collect();
        let width = xs.iter().cloned().fold(f32::MIN, f32::max) - xs.iter().cloned().fold(f32::MAX, f32::min);
        assert!(width > 500.0, "the figure should be scaled up to its box, got {}", width);
        let err = engine().build_entry_str("let ok = 1;\nlayout(\"no_such_layout\");").expect_err("unknown layout");
        assert!(err.contains("no layout file") && err.contains("two_column_article") && err.contains("line 2"), "{}", err);
    }

    #[test]
    fn bands_repeat_their_art_along_the_box() {
        let entry = build(r#"
            let strip = new_layout("strip", |n, info| column([band("dot", #{ flex: #{ height: 20 } })], #{ flex: #{ padding: 10 } }));
            journal_entry.add(strip.typeset(#{ width: 220, height: 40, roles: #{ dot: #{ style: ink } }, art: #{ dot: new_circle(vec2(0.0, 0.0), 5.0) } }));
        "#).expect("script should run");
        // 200 long, 20 across: ten circles 20 across.
        assert_eq!(entry.pages[0].canvases()[0].strokes.len(), 10);
    }

    #[test]
    fn mistakes_fail_with_what_went_wrong() {
        let typeset = |content: &str| format!("journal_entry.add(book.typeset(#{{ width: 400, height: 300, roles: roles, art: #{{ divider: new_circle(vec2(0.0, 0.0), 3.0) }}, {} }}));", content);
        for (script, want) in [
            ("let ok = 1;\nrow([], #{ colour: 1 });", "row: unknown option 'colour'"),
            ("let ok = 1;\nflow(\"a\", #{ flex: #{ width: \"wide\" } });", "'width' should be a number, \"N%\" or \"auto\""),
            ("let ok = 1;\nflow(\"a\", #{ paragraph: #{ align: \"middle\" } });", "unknown align 'middle'"),
            ("let ok = 1;\ncolumn([], #{ flex: #{ justify: \"left\" } });", "unknown justify 'left'"),
            ("let ok = 1;\nrow([1]);", "child 0 is a i64"),
            ("let ok = 1;\nflow(\"a\", #{ flex: #{ gap: 3 } });", "'gap' lays out children, so only rows and columns take it"),
            ("let ok = 1;\nrow([], #{ flex: #{ text_wrap: \"box\" } });", "rows and columns don't take it"),
            ("let ok = 1;\nrow([], #{ role: \"body\" });", "row: unknown option 'role'; options: flex"),
            (&typeset("flows: #{ title: \"t\" }"), "sets a flow 'body', but there's no such flow"),
            (&typeset("flows: #{ title: \"t\", body: \"b\", extra: \"never placed\" }"), "page 1 sets none of what's left of flow(s) 'extra'"),
            (&typeset("flows: #{ title: \"t\", body: words + words + words + words + words + words + words + words + words + words + words + words + words + words + words + words + words + words + words + words + words + words + words + words }, max_pages: 1"), "still text left after 1 pages"),
            ("journal_entry.add(book.typeset(#{ width: 400, height: 300, roles: roles, flows: #{ title: \"t\", body: \"b\" } }));", "there's no art named 'divider'"),
            ("roles.remove(\"body\");\njournal_entry.add(book.typeset(#{ width: 400, height: 300, roles: roles, flows: #{ title: \"t\", body: \"b\" } }));", "uses role 'body', which `roles` doesn't have"),
            ("journal_entry.add(book.typeset(#{ roles: roles }));", "give the page's 'width'"),
            ("roles.body.type = #{ glyph_scale: -1 };\njournal_entry.add(book.typeset(#{ width: 400, height: 300, roles: roles }));", "'glyph_scale' must be positive"),
            ("roles.body.colour = 1;\njournal_entry.add(book.typeset(#{ width: 400, height: 300, roles: roles }));", "role 'body': unknown option 'colour'; options: style, type, paragraph, spans"),
            ("journal_entry.add(new_layout(\"bad\", |n, info| 3).typeset(#{ width: 10, height: 10 }));", "returned a i64, not a layout box"),
        ] {
            let err = build(script).expect_err(script);
            assert!(err.contains(want), "{}:\n{}", want, err);
        }
    }

    #[test]
    fn every_layout_file_previews_its_example() {
        let mut engine = engine();
        let names = engine.layout_names();
        assert!(names.len() >= 3, "{:?}", names);
        for name in names {
            let entry = engine.preview_layout(&name, &serde_json::json!({})).unwrap_or_else(|e| panic!("{}: {}", name, e));
            assert!(entry.page_count() > 0 && entry.empty_canvases().is_empty(), "{} should typeset its example", name);
        }
    }

    #[test]
    fn layout_files_take_options() {
        let mut engine = engine();
        let strokes = |entry: &Entry| entry.pages.iter().flat_map(|page| &page.canvases).map(|canvas| canvas.strokes.len()).sum::<usize>();
        let titled = engine.preview_layout("bordered_title", &serde_json::json!({})).unwrap();
        let bare = engine.preview_layout("bordered_title", &serde_json::json!({ "border": 30 })).unwrap();
        assert!(strokes(&bare) != strokes(&titled), "a narrower border has fewer leaves");
        for (script, want) in [
            (r#"layout("captioned_figure", #{ size: 3 })"#, "layout: layout 'captioned_figure' has no option 'size'; its options: height, width"),
            (r#"layout("captioned_figure", #{ width: "wide" })"#, "layout: layout 'captioned_figure': option 'width' should be like its default, 1400.0, got wide"),
        ] {
            let err = engine.build_entry_str(script).expect_err(script);
            assert!(err.contains(want), "{}\n  wanted: {}\n  got: {}", script, want, err);
        }
        // A layout's pages and page size see its options.
        let mut resources = crate::journal::rhaientries::Resources::library();
        resources.layouts = resources.layouts.with_overlay([("marks".to_string(), r#"
            fn options() { #{ marks: "I", width: 300.0 } }
            fn page_size(o) { #{ width: o.width, height: 200 } }
            fn page(n, info) { label(info.options.marks, #{ role: "body", flex: #{ grow: 1 } }) }
        "#.to_string())]);
        let mut engine = JournalEngine::with_resources(Rc::new(FontBook::from_file(crate::journal::fonts::DEFAULT_GLYPHSETS).unwrap()), resources);
        let marks = |engine: &mut JournalEngine, options: &str| engine.build_entry_str(&format!("{}\njournal_entry.add(layout(\"marks\", {}).typeset(#{{ roles: roles }}));", SETUP, options)).unwrap();
        let one = marks(&mut engine, "#{}");
        let three = marks(&mut engine, "#{ marks: \"III\", width: 500 }");
        assert_eq!(strokes(&three), 3 * strokes(&one));
        let width = |entry: &Entry| entry.pages[0].canvases[0].frame.as_ref().map(|frame| frame.page.maxs.x);
        assert_eq!((width(&one), width(&three)), (Some(300.0), Some(500.0)));
    }

    #[test]
    fn layout_file_mistakes_name_the_file_and_line() {
        let dir = std::env::temp_dir().join(format!("journal_layouts_{}", std::process::id()));
        std::fs::create_dir_all(&dir).unwrap();
        std::fs::write(dir.join("bad.rhai"), "fn page(n, info) {\n\trow([], #{ colour: 1 })\n}\n").unwrap();
        std::fs::write(dir.join("pageless.rhai"), "fn other() {}\n").unwrap();
        let symd = FontBook::from_file(crate::journal::fonts::DEFAULT_GLYPHSETS).unwrap();
        let mut resources = crate::journal::rhaientries::Resources::library();
        resources.layouts = crate::journal::rhaientries::Sources::dir(&dir);
        let mut engine = JournalEngine::with_resources(Rc::new(symd), resources);
        let err = engine.build_entry_str("layout(\"bad\").typeset(#{ width: 10, height: 10 });").expect_err("bad layout");
        assert!(err.contains("layout 'bad' page 0") && err.contains("unknown option 'colour'") && err.contains("line 2"), "{}", err);
        let err = engine.build_entry_str("layout(\"pageless\");").expect_err("no page()");
        assert!(err.contains("doesn't define page(n, info)"), "{}", err);
        std::fs::remove_dir_all(&dir).unwrap();
    }

    #[test]
    fn typeset_pages_split_into_tiles() {
        let entry = build(r#"
            let pages = book.typeset(#{ width: 400, height: 300, flows: #{ title: "Title", body: words }, roles: roles, art: #{ divider: new_circle(vec2(0.0, 0.0), 3.0) } });
            journal_entry.add(pages[0].split(#{ columns: 2, rows: 1 }));
        "#).expect("script should run");
        let tile: JournalCanvas = entry.pages[1].canvases()[0].clone().into();
        assert_eq!(tile.frame().unwrap().page.extents().x, 400.0);
        assert_eq!(tile.frame().unwrap().columns, 2);
    }
}
