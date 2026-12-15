//! Text styles, and the settings every text call takes.
//!
//! ```rhai
//! // Type: which glyphs, how big, shaped how.
//! let body = new_type_style(glyphset("plain"), 26, #{
//!     glyph_tracking: 0.05,      // extra room after each glyph, in glyph scales (default 0)
//!     glyph_outline_gap: 0.1,    // room between glyphs' outlines, in glyph scales (default: the glyphset's)
//!     space_width: 0.4,          // a space's width, in glyph scales (default: the glyphset's)
//!     skew: 0.2,                 // glyphs leant 0.2 radians (default: the glyphset's); or italic: true
//!     joined: false,             // a cursive glyphset's words written unjoined (default: the glyphset's)
//!     small_caps: true,          // lower case as small capitals
//!     raise: 0.45,               // set above the baseline, in glyph scales (page layouts), as a note's marker
//!     glyph_scale_factor: 1.5,   // times the glyph scale (default 1)
//!     underline: true,           // one line under (or a number of lines, or #{ count, spacing, style })
//!     strike: 2,                 // two lines through (or #{ kind: "scribble" }, "loops" or "blot",
//!                                // or the kind's name alone: strike: "scribble")
//! });
//!
//! // Paragraphs: how lines are built and set.
//! let para = new_paragraph_style(#{
//!     line_height: 1.3, paragraph_gap: 0.5, indent: 1,    // in glyph scales (paragraph_gap in lines)
//!     hang: 2,                    // run-over lines indented, as verse's (page layouts)
//!     align: "justify", valign: "top", fit: false,
//!     layout: "words",            // or "flat", glyph by glyph (default: the call's)
//!     split_words: true, split_padding: 0.3,
//!     break_words: true,          // cut words at line ends, the rest on the next line
//!     clearance: 3,               // from what text avoids, in canvas units (default 3)
//!     line_gap_jitter: 2,         // each line up to 2 units off its even spacing
//!     line_start_jitter: 4,       // each line starting up to 4 units further in
//!     overhang: 3,                // a text box's glyphs reaching up to 3 units past its edge
//! });
//!
//! // Every text call takes a style, a type and a paragraph, each whole or
//! // as a map of some settings (over the default style, no type, and the
//! // default paragraph), and the call's own options.
//! write_block("lorem ipsum", vec2(0, 0), 400, #{ style: ink, type: body, paragraph: para, avoid: drawing });
//! path.fill_with_text("lorem ipsum", #{ type: #{ glyphset: glyphset("plain"), glyph_scale: 20 } });
//! ```
//!
//! A call uses the settings it needs and ignores the rest. Jitters, the
//! handwriting's and the paragraph's, are in canvas units (rotation in
//! radians, scale a fraction) and drawn from the journal's generator.

use rand::{Rng, RngCore};
use rhai::{Dynamic, Map};

use super::options::{above_zero, at_least_zero, check_keys, one_of, setting_number, Settings};
use super::style::Style;
use super::RhaiResult;
use crate::journal::canvas::textbox::TextBoxLineMode;
use crate::journal::fonts::Font;
use crate::journal::symbol::{Symbol, WordRules, WordSplit};
use crate::journal::typeset::{Align, StrikeKind};

/// How far `italic: true` leans text, in radians.
pub(super) const ITALIC_SKEW: f64 = 0.25;
/// The most lines text can be underlined or struck through with.
const MAX_RULES: i64 = 20;

/// Lines under or through text.
#[derive(Clone, Debug)]
pub(super) struct RuleStyle {
    pub(super) count: u32,
    /// How far apart, in glyph scales; by default, as the pen sets them.
    pub(super) spacing: Option<f32>,
    /// What they're drawn in: a style, or a map of settings over the text's.
    pub(super) style: Option<Dynamic>,
    /// How text is struck out; lines under text are always lines.
    pub(super) kind: StrikeKind,
}

impl RuleStyle {
    pub(super) fn lines(count: u32) -> RuleStyle {
        RuleStyle { count, spacing: None, style: None, kind: StrikeKind::Lines }
    }
    /// `true` (one line), `false` (none), a number of lines, or
    /// `#{ count, spacing, style }`; through text, also `kind`, or the
    /// kind's name alone.
    fn read(caller: &str, key: &str, value: &Dynamic) -> RhaiResult<Option<RuleStyle>> {
        let strike = key == "strike";
        let count = |value: &Dynamic| -> RhaiResult<u32> {
            match value.as_int() {
                Ok(n) if (1..=MAX_RULES).contains(&n) => Ok(n as u32),
                _ => Err(format!("{}: '{}' lines should be a whole number from 1 to {}, got {}", caller, key, MAX_RULES, value).into()),
            }
        };
        let kind = |value: &Dynamic| -> Option<StrikeKind> {
            value.clone().into_immutable_string().ok().and_then(|name| StrikeKind::from_name(&name))
        };
        if let Ok(on) = value.as_bool() {
            return Ok(on.then(|| RuleStyle::lines(1)));
        }
        if value.is_int() {
            return Ok(Some(RuleStyle::lines(count(value)?)));
        }
        if let (true, Some(kind)) = (strike, kind(value)) {
            return Ok(Some(RuleStyle { kind, ..RuleStyle::lines(1) }));
        }
        let Some(settings) = value.clone().try_cast::<Map>() else {
            let wanted = match strike {
                true => format!("true, false, a number of lines, a kind of strike ({}) or #{{ count, spacing, style, kind }}", StrikeKind::NAMES.join(", ")),
                false => "true, false, a number of lines or #{ count, spacing, style }".to_string(),
            };
            let given = value.clone().into_immutable_string().map_or_else(|_| value.type_name().to_string(), |s| format!("'{}'", s));
            return Err(format!("{}: '{}' should be {}, got {}", caller, key, wanted, given).into());
        };
        let caller = format!("{} '{}'", caller, key);
        check_keys(&caller, &settings, if strike { &["count", "spacing", "style", "kind"] } else { &["count", "spacing", "style"] })?;
        let mut rule = RuleStyle::lines(1);
        if let Some(given) = settings.get("kind") {
            rule.kind = StrikeKind::from_name(&one_of(&caller, "kind", given, &StrikeKind::NAMES)?).expect("a kind's name");
        }
        if let Some(n) = settings.get("count") {
            rule.count = count(n)?;
        }
        if let Some(spacing) = settings.get("spacing") {
            rule.spacing = Some(at_least_zero(&caller, "spacing", spacing)? as f32);
        }
        if let Some(style) = settings.get("style") {
            // Checked now, though it's drawn over the text's style.
            Style::given(&format!("{} style", caller), style, &Style::default_style())?;
            rule.style = Some(style.clone());
        }
        Ok(Some(rule))
    }
    fn get(&self) -> Dynamic {
        let mut map = Map::new();
        map.insert("count".into(), (self.count as i64).into());
        if let Some(spacing) = self.spacing {
            map.insert("spacing".into(), (spacing as f64).into());
        }
        if let Some(style) = &self.style {
            map.insert("style".into(), style.clone());
        }
        if self.kind != StrikeKind::Lines {
            map.insert("kind".into(), self.kind.name().into());
        }
        map.into()
    }
}

/// Type: which glyphs text is set in, how big, and shaped how.
#[derive(Clone)]
pub struct TypeStyle {
    glyphset: Option<Font>,
    glyph_scale: Option<f64>,
    glyph_scale_factor: f64,
    glyph_outline_gap: Option<f64>,
    glyph_tracking: f64,
    space_width: Option<f64>,
    skew: Option<f64>,
    joined: Option<bool>,
    small_caps: bool,
    raise: f64,
    underline: Option<RuleStyle>,
    strike: Option<RuleStyle>,
}

impl TypeStyle {
    /// No glyphset or scale yet: what a map of type settings is read over.
    pub(super) fn empty() -> TypeStyle {
        TypeStyle {
            glyphset: None,
            glyph_scale: None,
            glyph_scale_factor: 1.0,
            glyph_outline_gap: None,
            glyph_tracking: 0.0,
            space_width: None,
            skew: None,
            joined: None,
            small_caps: false,
            raise: 0.0,
            underline: None,
            strike: None,
        }
    }
    /// The glyphset, as this type sets it: its gap, space, skew and
    /// joining overridden as the type says. `caller` needs one.
    pub(super) fn glyphset(&self, caller: &str) -> RhaiResult<Font> {
        let mut font = self.glyphset.clone().ok_or_else(|| format!("{}: the type has no 'glyphset', the glyphs text is set in", caller))?;
        if let Some(gap) = self.glyph_outline_gap {
            font.character_padding = gap as f32;
        }
        if let Some(width) = self.space_width {
            font.space_width = width as f32;
        }
        if let Some(skew) = self.skew {
            font.skew = skew as f32;
        }
        if let Some(joined) = self.joined {
            font.joined = joined && font.joins();
        }
        font.small_caps = self.small_caps;
        Ok(font)
    }
    /// The glyph scale text is set at, factor included. `caller` needs one.
    pub(super) fn size(&self, caller: &str) -> RhaiResult<f32> {
        let scale = self.glyph_scale.ok_or_else(|| format!("{}: the type has no 'glyph_scale', the size glyphs are set at", caller))?;
        Ok((scale * self.glyph_scale_factor) as f32)
    }
    pub(super) fn has_size(&self) -> bool {
        self.glyph_scale.is_some()
    }
    /// Extra room after each glyph, in glyph scales.
    pub(super) fn tracking(&self) -> f32 {
        self.glyph_tracking as f32
    }
    pub(super) fn scale_factor(&self) -> f64 {
        self.glyph_scale_factor
    }
    pub(super) fn outline_gap(&self) -> Option<f64> {
        self.glyph_outline_gap
    }
    /// How far above the baseline its glyphs sit, in glyph scales.
    pub(super) fn raise(&self) -> f32 {
        self.raise as f32
    }
    pub(super) fn underline(&self) -> Option<&RuleStyle> {
        self.underline.as_ref()
    }
    pub(super) fn strike(&self) -> Option<&RuleStyle> {
        self.strike.as_ref()
    }
    /// This type, with what it leaves to the glyphset or doesn't give (the
    /// glyphset, the glyph scale, the outline gap, space width, skew and
    /// joining) taken from `other`.
    pub(super) fn or(&self, other: &TypeStyle) -> TypeStyle {
        TypeStyle {
            glyphset: self.glyphset.clone().or_else(|| other.glyphset.clone()),
            glyph_scale: self.glyph_scale.or(other.glyph_scale),
            glyph_outline_gap: self.glyph_outline_gap.or(other.glyph_outline_gap),
            space_width: self.space_width.or(other.space_width),
            skew: self.skew.or(other.skew),
            joined: self.joined.or(other.joined),
            ..self.clone()
        }
    }
}

impl Settings for TypeStyle {
    const NAME: &'static str = "type_style";
    const KEYS: &'static [&'static str] = &[
        "glyphset", "glyph_scale", "glyph_scale_factor", "glyph_outline_gap", "glyph_tracking", "space_width", "skew", "italic", "joined", "small_caps", "raise", "underline", "strike",
    ];
    fn get(&self, key: &str) -> Dynamic {
        let optional = |v: Option<f64>| v.map_or(Dynamic::UNIT, Dynamic::from);
        let rule = |r: &Option<RuleStyle>| r.as_ref().map_or(Dynamic::from(false), RuleStyle::get);
        match key {
            "glyphset" => self.glyphset.clone().map_or(Dynamic::UNIT, Dynamic::from),
            "glyph_scale" => optional(self.glyph_scale),
            "glyph_scale_factor" => self.glyph_scale_factor.into(),
            "glyph_outline_gap" => optional(self.glyph_outline_gap),
            "glyph_tracking" => self.glyph_tracking.into(),
            "space_width" => optional(self.space_width),
            "skew" => optional(self.skew),
            "italic" => self.skew.map_or(Dynamic::UNIT, |s| Dynamic::from(s != 0.0)),
            "joined" => self.joined.map_or(Dynamic::UNIT, Dynamic::from),
            "small_caps" => self.small_caps.into(),
            "raise" => self.raise.into(),
            "underline" => rule(&self.underline),
            "strike" => rule(&self.strike),
            _ => Dynamic::UNIT,
        }
    }
    fn set(&mut self, caller: &str, key: &str, value: &Dynamic) -> RhaiResult<()> {
        match key {
            "glyphset" => {
                self.glyphset = Some(value.clone().try_cast::<Font>()
                    .ok_or_else(|| format!("{}: 'glyphset' should be a glyphset, got {}", caller, value.type_name()))?);
            }
            "glyph_scale" => self.glyph_scale = Some(above_zero(caller, key, value)?),
            "glyph_scale_factor" => self.glyph_scale_factor = above_zero(caller, key, value)?,
            "glyph_outline_gap" => self.glyph_outline_gap = Some(at_least_zero(caller, key, value)?),
            "glyph_tracking" => {
                let tracking = setting_number(caller, key, value)?;
                // Down to glyphs touching their neighbours' centres.
                if tracking <= -0.5 {
                    return Err(format!("{}: 'glyph_tracking' must be above -0.5, got {}", caller, tracking).into());
                }
                self.glyph_tracking = tracking;
            }
            "space_width" => self.space_width = Some(above_zero(caller, key, value)?),
            "skew" => self.skew = Some(super::glyphs::skew_angle(caller, value)? as f64),
            "italic" => {
                let italic = value.as_bool().map_err(|t| format!("{}: 'italic' should be true or false, got {}", caller, t))?;
                self.skew = Some(if italic { ITALIC_SKEW } else { 0.0 });
            }
            "joined" => self.joined = Some(value.as_bool().map_err(|t| format!("{}: 'joined' should be true or false, got {}", caller, t))?),
            "small_caps" => self.small_caps = value.as_bool().map_err(|t| format!("{}: 'small_caps' should be true or false, got {}", caller, t))?,
            "raise" => self.raise = setting_number(caller, key, value)?,
            "underline" => self.underline = RuleStyle::read(caller, key, value)?,
            "strike" => self.strike = RuleStyle::read(caller, key, value)?,
            _ => unreachable!("{} isn't a type setting", key),
        }
        Ok(())
    }
}

/// Paragraphs: how lines of text are built and set.
#[derive(Clone, Debug)]
pub struct ParagraphStyle {
    /// None until set: text boxes then space lines by their ink.
    line_height: Option<f64>,
    paragraph_gap: f64,
    indent: f64,
    hang: f64,
    align: String,
    valign: String,
    fit: bool,
    layout: Option<String>,
    angle: Option<f64>,
    split_words: Option<usize>,
    split_padding: f64,
    break_words: Option<usize>,
    clearance: f64,
    line_gap_jitter: f64,
    line_start_jitter: f64,
    overhang: f64,
}

impl Default for ParagraphStyle {
    fn default() -> Self {
        ParagraphStyle {
            line_height: None,
            paragraph_gap: 0.5,
            indent: 0.0,
            hang: 0.0,
            align: "left".into(),
            valign: "top".into(),
            fit: false,
            layout: None,
            angle: None,
            split_words: None,
            split_padding: 0.0,
            break_words: None,
            clearance: 3.0,
            line_gap_jitter: 0.0,
            line_start_jitter: 0.0,
            overhang: 0.0,
        }
    }
}

impl ParagraphStyle {
    pub(super) fn line_height(&self) -> f32 {
        self.line_height.unwrap_or(1.25) as f32
    }
    /// The line height, if it's been set: text boxes space lines by it,
    /// or by their ink where that's taller, and otherwise by ink alone.
    pub(super) fn set_line_height(&self) -> Option<f32> {
        self.line_height.map(|h| h as f32)
    }
    pub(super) fn paragraph_gap(&self) -> f32 {
        self.paragraph_gap as f32
    }
    pub(super) fn indent(&self) -> f32 {
        self.indent as f32
    }
    pub(super) fn hang(&self) -> f32 {
        self.hang as f32
    }
    pub(super) fn align(&self) -> Align {
        Align::from_name(&self.align).expect("checked when set")
    }
    /// How far down the room left text sits: 0 at the top, 1 at the bottom.
    pub(super) fn valign(&self) -> f32 {
        match self.valign.as_str() {
            "center" => 0.5,
            "bottom" => 1.0,
            _ => 0.0,
        }
    }
    pub(super) fn fit(&self) -> bool {
        self.fit
    }
    pub(super) fn angle(&self) -> Option<f32> {
        self.angle.map(|a| a as f32)
    }
    pub(super) fn clearance(&self) -> f32 {
        self.clearance as f32
    }
    pub(super) fn line_gap_jitter(&self) -> f32 {
        self.line_gap_jitter as f32
    }
    pub(super) fn line_start_jitter(&self) -> f32 {
        self.line_start_jitter as f32
    }
    /// How far a text box's glyphs' ink may reach past its edge.
    pub(super) fn overhang(&self) -> f32 {
        self.overhang as f32
    }
    /// Whether words may break round what text avoids, and how.
    pub(super) fn word_split(&self) -> Option<WordSplit> {
        self.split_words.map(|min_piece| WordSplit { min_piece, padding: self.split_padding as f32 })
    }
    /// Whether words that don't fit at a line's end are cut, the rest
    /// going on the next line, and the fewest glyphs a piece may have.
    pub(super) fn break_words(&self) -> Option<usize> {
        self.break_words
    }
    /// How lines are built: by words (wrapping at blanks) or glyph by
    /// glyph, `words` unless the paragraph says.
    pub(super) fn line_mode(&self, caller: &str, words: bool) -> RhaiResult<TextBoxLineMode> {
        let words = self.layout.as_deref().map_or(words, |layout| layout == "words");
        let rules = WordRules { split: self.word_split(), break_at_end: self.break_words };
        if words {
            return Ok(TextBoxLineMode::WordsByBlankSymbol(rules));
        }
        match [("split_words", rules.split.is_some()), ("break_words", rules.break_at_end.is_some())].iter().find(|(_, set)| *set) {
            None => Ok(TextBoxLineMode::Flat),
            Some((key, _)) => Err(format!("{}: '{}' needs layout: \"words\" (flat text is placed glyph by glyph already)", caller, key).into()),
        }
    }
}

impl Settings for ParagraphStyle {
    const NAME: &'static str = "paragraph_style";
    const KEYS: &'static [&'static str] = &[
        "line_height", "paragraph_gap", "indent", "hang", "align", "valign", "fit", "layout", "angle", "split_words", "split_padding", "break_words", "clearance", "line_gap_jitter", "line_start_jitter", "overhang",
    ];
    fn get(&self, key: &str) -> Dynamic {
        match key {
            "line_height" => (self.line_height() as f64).into(),
            "paragraph_gap" => self.paragraph_gap.into(),
            "indent" => self.indent.into(),
            "hang" => self.hang.into(),
            "align" => self.align.clone().into(),
            "valign" => self.valign.clone().into(),
            "fit" => self.fit.into(),
            "layout" => self.layout.clone().map_or(Dynamic::UNIT, Dynamic::from),
            "angle" => self.angle.map_or(Dynamic::UNIT, Dynamic::from),
            "split_words" => self.split_words.map_or(Dynamic::from(false), |n| Dynamic::from(n as i64)),
            "split_padding" => self.split_padding.into(),
            "break_words" => self.break_words.map_or(Dynamic::from(false), |n| Dynamic::from(n as i64)),
            "clearance" => self.clearance.into(),
            "line_gap_jitter" => self.line_gap_jitter.into(),
            "line_start_jitter" => self.line_start_jitter.into(),
            "overhang" => self.overhang.into(),
            _ => Dynamic::UNIT,
        }
    }
    fn set(&mut self, caller: &str, key: &str, value: &Dynamic) -> RhaiResult<()> {
        match key {
            "line_height" => self.line_height = Some(above_zero(caller, key, value)?),
            "paragraph_gap" => self.paragraph_gap = at_least_zero(caller, key, value)?,
            "indent" => self.indent = at_least_zero(caller, key, value)?,
            "hang" => self.hang = at_least_zero(caller, key, value)?,
            "align" => self.align = one_of(caller, key, value, &Align::NAMES)?,
            "valign" => self.valign = one_of(caller, key, value, &["top", "center", "bottom"])?,
            "fit" => self.fit = value.as_bool().map_err(|t| format!("{}: 'fit' should be true or false, got {}", caller, t))?,
            "layout" => self.layout = Some(one_of(caller, key, value, &["flat", "words"])?),
            "angle" => self.angle = Some(setting_number(caller, key, value)?),
            "split_words" => {
                self.split_words = match (value.as_bool(), value.as_int()) {
                    (Ok(on), _) => on.then_some(2),
                    (_, Ok(n)) if n >= 1 => Some(n as usize),
                    _ => return Err(format!("{}: 'split_words' should be true, false, or the fewest glyphs a piece may have (at least 1), got {}", caller, value).into()),
                }
            }
            "split_padding" => self.split_padding = at_least_zero(caller, key, value)?,
            "break_words" => {
                self.break_words = match (value.as_bool(), value.as_int()) {
                    (Ok(on), _) => on.then_some(2),
                    (_, Ok(n)) if n >= 1 => Some(n as usize),
                    _ => return Err(format!("{}: 'break_words' should be true, false, or the fewest glyphs a piece may have (at least 1), got {}", caller, value).into()),
                }
            }
            "clearance" => self.clearance = at_least_zero(caller, key, value)?,
            "line_gap_jitter" => self.line_gap_jitter = at_least_zero(caller, key, value)?,
            "line_start_jitter" => self.line_start_jitter = at_least_zero(caller, key, value)?,
            "overhang" => self.overhang = at_least_zero(caller, key, value)?,
            _ => unreachable!("{} isn't a paragraph setting", key),
        }
        Ok(())
    }
    fn check(&self, caller: &str) -> RhaiResult<()> {
        if self.split_padding > 0.0 && self.split_words.is_none() {
            return Err(format!("{}: 'split_padding' needs 'split_words'", caller).into());
        }
        Ok(())
    }
}

/// What a text call is given: a style, a type and a paragraph, and the
/// call's own options.
pub(super) struct TextSettings {
    pub(super) style: Style,
    pub(super) type_: TypeStyle,
    pub(super) paragraph: ParagraphStyle,
    /// The named spans marked-up text's spans name, as given: read when
    /// the text is `markdown(...)`, ignored when it's a string.
    pub(super) spans: Option<Dynamic>,
    /// The style the call gave, as given, when it writes a scripted symbol
    /// set's symbols: laid over each stroke the set's script draws.
    pub(super) symbol_style: Option<Dynamic>,
    pub(super) options: Map,
}

/// The keys every text call takes, besides its own: a role's, so a role
/// (or a text style) can be passed straight in. `spans` is for marked-up
/// text, and ignored for plain text.
pub(super) const TEXT_KEYS: [&str; 4] = ["style", "type", "paragraph", "spans"];

impl TextSettings {
    /// `caller`'s settings: a style (default `default_style()`), a type
    /// and a paragraph, each whole or a map of settings, and the options
    /// in `own`.
    pub(super) fn read(caller: &str, mut settings: Map, own: &[&str]) -> RhaiResult<TextSettings> {
        let mut known: Vec<&str> = TEXT_KEYS.to_vec();
        known.extend(own);
        check_keys(caller, &settings, &known)?;
        let spans = settings.remove("spans").filter(|s| !s.is_unit());
        let style = match settings.remove("style") {
            None => Style::default_style(),
            Some(style) => Style::given(&format!("{} 'style'", caller), &style, &Style::default_style())?,
        };
        let type_ = match settings.remove("type") {
            None => TypeStyle::empty(),
            Some(t) => TypeStyle::given(&format!("{} 'type'", caller), &t, &TypeStyle::empty())?,
        };
        let paragraph = match settings.remove("paragraph") {
            None => ParagraphStyle::default(),
            Some(p) => ParagraphStyle::given(&format!("{} 'paragraph'", caller), &p, &ParagraphStyle::default())?,
        };
        Ok(TextSettings { style, type_, paragraph, spans, symbol_style: None, options: settings })
    }
    /// As `read`, for a call writing `msg`: where that's symbols of a symbol
    /// set, the set's own style, type and paragraph are what the settings
    /// are laid over (see `symbol_settings`), and where the set is scripted
    /// the style given is kept to lay over what its script draws.
    pub(super) fn read_for(caller: &str, msg: &super::markdown::FlowText, settings: Map, own: &[&str]) -> RhaiResult<TextSettings> {
        let (settings, symbol_style) = match msg {
            super::markdown::FlowText::Symbols(symbols) => {
                let given = settings.get("style").filter(|_| symbols.set.is_scripted()).cloned();
                (super::symbol_sets::symbol_settings(caller, &symbols.set, settings)?, given)
            }
            _ => (settings, None),
        };
        Ok(TextSettings { symbol_style, ..TextSettings::read(caller, settings, own)? })
    }
    /// How far placed glyphs stray, as the style's hand sets them.
    pub(super) fn jitter(&self) -> Jitter {
        Jitter::of(&self.style)
    }
}

/// Each placed glyph set a little off true.
#[derive(Clone, Copy, Debug, Default, PartialEq)]
pub(super) struct Jitter {
    /// Across and down, in canvas units.
    position: (f64, f64),
    rotation: f64,
    scale: f64,
}

impl Jitter {
    /// The jitter `style`'s hand sets glyphs with.
    pub(super) fn of(style: &Style) -> Jitter {
        let hand = style.handwriting();
        Jitter { position: hand.glyph_position_jitter(), rotation: hand.glyph_rotation_jitter(), scale: hand.glyph_scale_jitter() }
    }
    /// Just the position jitter.
    pub(super) fn position_only(&self) -> Jitter {
        Jitter { position: self.position, ..Jitter::default() }
    }
    pub fn is_none(&self) -> bool {
        *self == Jitter::default()
    }
    /// About the furthest a glyph `size` across is set off true at any
    /// point of it: moved, turned and grown.
    pub(super) fn stray(&self, size: f32) -> f32 {
        (self.position.0.max(self.position.1) + (self.rotation + self.scale) * size as f64) as f32
    }
    /// Jitter placed glyphs: for each, across, down, the turn and the
    /// scale, in that order. Nothing is drawn from the generator for a
    /// jitter of 0.
    pub fn apply(&self, glyphs: &mut [Symbol], rng: &mut dyn RngCore) {
        if self.is_none() {
            return;
        }
        let mut either_way = |amount: f64| if amount > 0.0 { rng.random_range(-amount..amount) } else { 0.0 };
        for glyph in glyphs {
            let x = either_way(self.position.0);
            let y = either_way(self.position.1);
            glyph.translate_by(parry2d::math::Vec2::new(x as f32, y as f32));
            glyph.rotate_rad_by(either_way(self.rotation) as f32);
            glyph.scale_by((1.0 + either_way(self.scale)) as f32);
        }
    }
}

pub(super) fn register(engine: &mut rhai::Engine) {
    engine.register_type_with_name::<TypeStyle>("TypeStyle");
    super::options::register_settings::<TypeStyle>(engine);
    let new_type_style = |glyphset: Font, glyph_scale: Dynamic| -> RhaiResult<TypeStyle> {
        let mut style = TypeStyle::empty();
        style.set("new_type_style", "glyphset", &Dynamic::from(glyphset))?;
        style.set("new_type_style", "glyph_scale", &glyph_scale)?;
        Ok(style)
    };
    engine.register_fn("new_type_style", new_type_style);
    engine.register_fn("new_type_style", move |glyphset: Font, glyph_scale: Dynamic, options: Map| {
        new_type_style(glyphset, glyph_scale)?.with("new_type_style", &options)
    });

    engine.register_type_with_name::<ParagraphStyle>("ParagraphStyle");
    super::options::register_settings::<ParagraphStyle>(engine);
    engine.register_fn("new_paragraph_style", ParagraphStyle::default);
    engine.register_fn("new_paragraph_style", |options: Map| ParagraphStyle::default().with("new_paragraph_style", &options));
}

pub(super) use crate::journal::canvas::wander::Wander;

#[cfg(test)]
mod tests {
    use super::*;
    use parry2d::math::Vec2;
    use rand::SeedableRng;

    #[test]
    fn a_wander_starts_on_the_line_stays_near_it_and_matches_its_path() {
        let mut rng = rand::rngs::StdRng::seed_from_u64(0);
        let wander = Wander::new(5.0, 10.0, 200.0, &mut rng);
        assert_eq!(wander.offset(0.0), 0.0);
        let xs: Vec<f32> = (0..=200).map(|x| x as f32).collect();
        // Catmull-Rom overshoots its knots a little, never by half again.
        assert!(xs.iter().all(|&x| wander.offset(x).abs() <= 5.0 * 1.5), "strayed too far");
        assert!(xs.iter().any(|&x| wander.offset(x).abs() > 0.5), "didn't wander");
        // The path is the same curve, and runs the way `angle` says.
        for (points, _) in wander.path(Vec2::new(0.0, 0.0)).flattened(0.01) {
            for p in points.iter().filter(|p| p.x <= 200.0) {
                assert!((p.y - wander.offset(p.x)).abs() < 0.05, "path {:?} off the curve at {}", p, wander.offset(p.x));
            }
        }
        let x = 37.0;
        let rise = (wander.offset(x + 0.01) - wander.offset(x - 0.01)) / 0.02;
        assert!((wander.angle(x) - rise.atan()).abs() < 1e-2);
    }

    #[test]
    fn no_wander_draws_nothing() {
        let mut rng = rand::rngs::StdRng::seed_from_u64(0);
        let wander = Wander::new(0.0, 10.0, 200.0, &mut rng);
        assert!((0..200).all(|x| wander.offset(x as f32) == 0.0));
        let next: u64 = rng.random();
        assert_eq!(next, rand::rngs::StdRng::seed_from_u64(0).random::<u64>());
    }
}
