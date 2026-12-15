//! Marked-up text: `markdown(text)` makes text styled as it's set, each
//! stretch in its own style and type, for a page layout's flows and for
//! every call that writes text (`write_line`, `write_block`,
//! `write_inside_path`, `path.fit_text`, `path.fill_with_text`,
//! `art::spiral_text`, and each of `canvas.scatter_notes`' notes), which
//! take a string or `markdown(...)` alike. Text calls name spans in their
//! settings' `spans`, as roles do.
//!
//! ```rhai
//! let body = markdown("Plain writing, *emphasis*, **strong**, ~~struck out~~, "
//!     + "[written in blue]{color: blue}, [twice the size]{glyph_scale_factor: 2}, "
//!     + "[a warning]{warn}, [a blue warning]{warn, color: blue}, "
//!     + "[scribbled out]{color: black, strike: {count: 3, style: {color: red}}}.",
//!     #{ spans: #{ warn: #{ style: red_ink, type: #{ glyph_scale_factor: 1.2 } } } });
//! layout("two_column_article").typeset(#{ flows: #{ body: body, ... }, ... });
//! ```
//!
//! The markup (see `journal::markup`): `*text*` or `_text_` is the span
//! `em`, `**text**` or `__text__` the span `strong`, `~~text~~` the span
//! `struck`, and `[text]{settings}` text with settings of its own: span
//! names, and `key: value` pairs, separated by commas (a key on its own is
//! `true`). A word on its own is a setting if it's one, and a span's name
//! otherwise; the spans named are applied first, then the settings. Spans
//! nest, each changing what it's in.
//!
//! Settings are a style's (`color`, `passes`, `pass_end_jitter`, ...) and
//! a type's (`italic`, `skew`, `glyph_scale_factor`, `underline`, ...);
//! `glyph_scale_factor` multiplies the size of the text round it. Lines
//! under and through text take `true` (one line), a number of lines,
//! `false` (none, inside text that has them), or `{count, spacing, style}`,
//! drawn by default in the text's style. Lines under text go one below
//! another; lines through it go back and forth through it as one stroke,
//! as scribbling out. A strike can be another kind, `{kind: scribble}` or
//! just `scribble`, `loops` or `blot`, hiding the text under one stroke.
//! They run across the spaces between words, but break where the text
//! does: at the end of a line, either side of what the text avoids, and
//! wherever they'd come near it.
//!
//! Spans are named in a role's `spans` and in `markdown`'s, which win: each
//! `#{ style, type }`, a whole style or type, or a map of some of their
//! settings over the text's. `em`, `strong` and `struck` are spans too, by
//! default `#{ type: #{ italic: true } }`,
//! `#{ style: #{ passes: 2, pass_end_jitter: 1.3 } }` (gone over twice, a
//! little astray) and `#{ type: #{ strike: true } }` (a line through), so
//! `spans: #{ struck: #{ type: #{ strike: "scribble" } } }` scribbles out
//! what `~~` marks.

use rhai::{Dynamic, Engine, EvalAltResult, Map};
use std::collections::BTreeMap;
use std::rc::Rc;

use super::canvas::{CanvasData, TextRun};
use super::options::{check_keys, Settings};
use super::text_settings::{RuleStyle, TextSettings, TypeStyle};
use super::{check_finite, RhaiResult, Style};
use crate::journal::avoid::AvoidanceTree;
use crate::journal::fonts::FontBook;
use crate::journal::markup::{Markup, SpanKind, Value};
use crate::journal::symbol::{joined_paths, Symbol};
use crate::journal::typeset::{marked_runs, rule_path, Lines, Place, Rule, Setting};

/// How a span changes the text it covers: a style, a type, each whole or
/// a map of some settings over the text's.
#[derive(Clone, Debug, Default)]
pub(super) struct SpanStyle {
    style: Option<Dynamic>,
    type_: Option<Dynamic>,
}

impl SpanStyle {
    /// A span's definition, `#{ style, type }`, checked.
    pub(super) fn from_dynamic(caller: &str, value: &Dynamic) -> RhaiResult<SpanStyle> {
        let map = value.clone().try_cast::<Map>()
            .ok_or_else(|| format!("{}: a span should be #{{ style, type }}, got {}", caller, value.type_name()))?;
        check_keys(caller, &map, &["style", "type"])?;
        let span = SpanStyle { style: map.get("style").cloned(), type_: map.get("type").cloned() };
        span.check(caller)?;
        Ok(span)
    }
    /// Check its settings, as they'd be applied to the defaults.
    fn check(&self, caller: &str) -> RhaiResult<()> {
        if let Some(style) = &self.style {
            Style::given(&format!("{} style", caller), style, &Style::default_style())?;
        }
        if let Some(t) = &self.type_ {
            TypeStyle::given(&format!("{} type", caller), t, &TypeStyle::empty())?;
        }
        Ok(())
    }
    /// Emphasis, unless a span says otherwise: italics.
    fn emphasis() -> SpanStyle {
        SpanStyle { style: None, type_: Some(Map::from_iter([("italic".into(), true.into())]).into()) }
    }
    /// Strong text, unless a span says otherwise: gone over twice, a
    /// little astray.
    fn strong() -> SpanStyle {
        let style = Map::from_iter([("passes".into(), Dynamic::from(2_i64)), ("pass_end_jitter".into(), Dynamic::from(1.3))]);
        SpanStyle { style: Some(style.into()), type_: None }
    }
    /// Struck through once, as `~~text~~` is unless a span says otherwise.
    fn struck() -> SpanStyle {
        SpanStyle { style: None, type_: Some(Map::from_iter([("strike".into(), true.into())]).into()) }
    }
    /// A note's marker, unless a span says otherwise: its number small and
    /// raised.
    fn note() -> SpanStyle {
        let type_ = Map::from_iter([("glyph_scale_factor".into(), Dynamic::from(0.6)), ("raise".into(), Dynamic::from(0.45))]);
        SpanStyle { style: None, type_: Some(type_.into()) }
    }
}

/// Named spans, by name.
#[derive(Clone, Debug, Default)]
pub(super) struct Spans(BTreeMap<String, SpanStyle>);

impl Spans {
    /// A `spans` map, `#{ name: #{ style, type } }`, checked.
    pub(super) fn from_dynamic(caller: &str, value: &Dynamic) -> RhaiResult<Spans> {
        let map = value.clone().try_cast::<Map>()
            .ok_or_else(|| format!("{}: 'spans' should be a map of named spans, got {}", caller, value.type_name()))?;
        let mut spans = BTreeMap::new();
        for (name, span) in map {
            if Style::KEYS.contains(&name.as_str()) || TypeStyle::KEYS.contains(&name.as_str()) {
                return Err(format!("{}: a span can't be named '{}', a setting's name", caller, name).into());
            }
            spans.insert(name.to_string(), SpanStyle::from_dynamic(&format!("{} span '{}'", caller, name), &span)?);
        }
        Ok(Spans(spans))
    }
    /// These spans with `other`'s on top.
    pub(super) fn then(&self, other: &Spans) -> Spans {
        let mut spans = self.0.clone();
        spans.extend(other.0.clone());
        Spans(spans)
    }
    fn get(&self, name: &str) -> Option<&SpanStyle> {
        self.0.get(name)
    }
}

/// A setting's value as rhai has it: whole numbers as integers.
fn dynamic(value: &Value) -> Dynamic {
    match value {
        Value::Bool(b) => (*b).into(),
        Value::Number(n) if n.fract() == 0.0 && n.abs() < 1e15 => (*n as i64).into(),
        Value::Number(n) => (*n).into(),
        Value::Text(t) => t.clone().into(),
        Value::Map(entries) => Map::from_iter(entries.iter().map(|(k, v)| (k.into(), dynamic(v)))).into(),
    }
}

/// A `[text]{...}` span's settings: the spans it names, and the settings
/// it gives itself, as a span.
#[derive(Clone, Debug, Default)]
struct Inline {
    names: Vec<String>,
    own: SpanStyle,
}

impl Inline {
    fn read(caller: &str, settings: &[(String, Value)]) -> RhaiResult<Inline> {
        let (mut names, mut style, mut type_) = (Vec::new(), Map::new(), Map::new());
        for (key, value) in settings {
            if Style::KEYS.contains(&key.as_str()) {
                style.insert(key.into(), dynamic(value));
            } else if TypeStyle::KEYS.contains(&key.as_str()) {
                type_.insert(key.into(), dynamic(value));
            } else if *value == Value::Bool(true) {
                names.push(key.clone());
            } else {
                return Err(format!("{}: unknown setting '{}'; settings are a style's or a type's, and a span's name stands alone", caller, key).into());
            }
        }
        let own = SpanStyle {
            style: (!style.is_empty()).then(|| style.into()),
            type_: (!type_.is_empty()).then(|| type_.into()),
        };
        own.check(caller)?;
        Ok(Inline { names, own })
    }
}

/// Text with markup, as `markdown(text)` makes it: the text without it, its
/// spans' settings read, and the spans it names.
#[derive(Clone)]
pub struct Markdown {
    markup: Rc<Markup>,
    /// Each `[text]{...}` span's settings; `None` for the others.
    inline: Rc<Vec<Option<Inline>>>,
    spans: Spans,
}

impl Markdown {
    fn new(source: &str, options: &Map) -> RhaiResult<Markdown> {
        const CALLER: &str = "markdown";
        check_keys(CALLER, options, &["spans", "note_number"])?;
        let spans = options.get("spans").map_or(Ok(Spans::default()), |s| Spans::from_dynamic(CALLER, s))?;
        let number = match options.get("note_number") {
            None => "#".to_string(),
            Some(n) => n.clone().into_string().ok().filter(|n| n.contains('#'))
                .ok_or_else(|| format!("{}: 'note_number' should be a string with a # for the number, as \"(#)\"", CALLER))?,
        };
        let markup = Markup::parse_numbered(source, &number).map_err(|e| format!("{}: {}", CALLER, e))?;
        Self::of_markup(markup, spans)
    }
    fn of_markup(markup: Markup, spans: Spans) -> RhaiResult<Markdown> {
        const CALLER: &str = "markdown";
        let chars: Vec<char> = markup.text.chars().collect();
        let inline = markup.spans.iter().map(|span| {
            let caller = || format!("{}: [{}]", CALLER, chars[span.range.clone()].iter().collect::<String>());
            match &span.kind {
                SpanKind::Settings(settings) => Inline::read(&caller(), settings).map(Some),
                _ => Ok(None),
            }
        }).collect::<RhaiResult<Vec<_>>>()?;
        Ok(Markdown { markup: Rc::new(markup), inline: Rc::new(inline), spans })
    }
    /// The text, markup taken out.
    pub(super) fn text(&self) -> &str {
        &self.markup.text
    }
    /// Where each of its notes' markers is in its text, by index into its
    /// characters.
    pub(super) fn note_markers(&self) -> Vec<usize> {
        self.markup.notes.iter().map(|note| note.at).collect()
    }
    /// Its notes as one text, a paragraph each starting with its marker,
    /// with the text's own spans; and where each ends in it, by index into
    /// its characters. None if it has no notes.
    pub(super) fn notes_text(&self) -> RhaiResult<Option<(Markdown, Vec<usize>)>> {
        if self.markup.notes.is_empty() {
            return Ok(None);
        }
        let (markup, ends) = self.markup.notes_text();
        Ok(Some((Self::of_markup(markup, self.spans.clone())?, ends)))
    }
}

/// How far a glyph turns from the last before lines under and through text
/// break there, in radians: along a curve, they go in straight pieces.
const RULE_TURN: f32 = 0.35;

/// A row of placed glyphs' non-blank ones, each with the line and the
/// straight stretch of it that it's on, as lines under and through text
/// need: a new line where the text jumps back, or off to the side, from
/// the way the last glyph faced (more than a quarter, or more than six
/// tenths, of its size); a new stretch where it has turned by more than
/// `RULE_TURN` since the stretch began.
fn row_places(row: &[Symbol]) -> Vec<(usize, usize, usize)> {
    let mut out = Vec::new();
    let (mut line, mut stretch) = (0, 0);
    let mut last: Option<&Symbol> = None;
    // Which way the stretch's first glyph faces.
    let mut facing = 0.0;
    for (k, glyph) in row.iter().enumerate() {
        if glyph.is_blank() {
            continue;
        }
        if let Some(prev) = last {
            // A placed glyph's scale is its size.
            let size = prev.scale();
            let (sin, cos) = prev.rotation_rad().sin_cos();
            let d = glyph.position() - prev.position();
            let (along, across) = (d.x * cos + d.y * sin, d.y * cos - d.x * sin);
            if along < -0.25 * size || across.abs() > 0.6 * size {
                (line, stretch, facing) = (line + 1, 0, glyph.rotation_rad());
            } else if turn(facing, glyph.rotation_rad()).abs() > RULE_TURN {
                (stretch, facing) = (stretch + 1, glyph.rotation_rad());
            }
        } else {
            facing = glyph.rotation_rad();
        }
        out.push((k, line, stretch));
        last = Some(glyph);
    }
    out
}

/// How far `to` is turned from `from`, the short way round: -pi to pi.
fn turn(from: f32, to: f32) -> f32 {
    use std::f32::consts::{PI, TAU};
    (to - from + PI).rem_euclid(TAU) - PI
}

/// Text in a flow or label: plain, or marked up.
#[derive(Clone)]
pub(super) enum FlowText {
    Plain(String),
    Marked(Markdown),
    /// Symbols of a symbol set (`set.text(symbols)`), each its glyph.
    Symbols(super::symbol_sets::SymbolText),
}

impl FlowText {
    /// From a flow's value: a string, or `markdown(...)`.
    pub(super) fn from_dynamic(caller: &str, value: Dynamic) -> RhaiResult<FlowText> {
        if let Some(markdown) = value.clone().try_cast::<Markdown>() {
            return Ok(FlowText::Marked(markdown));
        }
        if let Some(symbols) = value.clone().try_cast::<super::symbol_sets::SymbolText>() {
            return Ok(FlowText::Symbols(symbols));
        }
        let type_name = value.type_name();
        value.into_immutable_string().map(|s| FlowText::Plain(s.to_string()))
            .map_err(|_| format!("{} should be a string or markdown(...), got {}", caller, type_name).into())
    }
    /// The text as it's set, without markup.
    pub(super) fn text(&self) -> &str {
        match self {
            FlowText::Plain(text) => text,
            FlowText::Marked(markdown) => markdown.text(),
            FlowText::Symbols(_) => "",
        }
    }
}

/// What strokes are drawn in, over a slot's style: the styles of the spans
/// they're in, outermost first, each whole or settings over the last.
#[derive(Clone, Debug, Default)]
pub(super) struct Ink(Vec<Dynamic>);

impl Ink {
    /// `base` with this ink's changes.
    pub(super) fn on(&self, caller: &str, base: &Style) -> RhaiResult<Style> {
        let mut style = base.clone();
        for change in &self.0 {
            style = Style::given(caller, change, &style)?;
        }
        Ok(style)
    }
    fn then(&self, change: Option<&Dynamic>) -> Ink {
        let mut ink = self.clone();
        ink.0.extend(change.cloned());
        ink
    }
}

/// How a glyph is drawn: its ink over its slot's style, and the lines under
/// and through it, by index into `Styled::rules`.
#[derive(Clone, Debug, Default)]
pub(super) struct Look {
    pub(super) ink: Ink,
    underline: Option<usize>,
    strike: Option<usize>,
}

/// Lines under or through a span, ready to draw.
#[derive(Clone, Debug)]
struct RuleLook {
    lines: Lines,
    ink: Ink,
}

/// Text ready to set in a role: its glyphs, and how each is drawn.
pub(super) struct Styled {
    pub(super) glyphs: Vec<Symbol>,
    /// For each glyph, its look, by index into `looks`.
    look_of: Vec<usize>,
    looks: Vec<Look>,
    rules: Vec<RuleLook>,
    /// The set whose script draws these glyphs, if they're symbols of a
    /// scripted one: drawn rows are kept in `pending` until `finish` runs
    /// its script, which can't be while a call holds the generator.
    scripted: Option<super::symbol_sets::SymbolSet>,
    pending: std::cell::RefCell<Vec<Symbol>>,
    /// The style the call gave, as given, for a scripted set: laid over
    /// every stroke its script draws (see `TextSettings::symbol_style`).
    restyle: Option<Dynamic>,
}

/// How text is set and drawn at some point in it: the settings of the
/// spans it's in, in turn.
#[derive(Clone)]
struct State {
    type_: TypeStyle,
    /// Room between glyphs' outlines a span sets, which glyphs from the
    /// glyphset's fallbacks take too.
    padding: Option<f32>,
    look: Look,
}

impl State {
    /// The text's state at its start, in its role's type.
    fn base(type_: &TypeStyle, rules: &mut Vec<RuleLook>) -> State {
        let mut state = State { type_: type_.clone(), padding: None, look: Look::default() };
        state.rules(true, true, rules);
        state
    }
    /// Lines from the type, where `underline` and `strike` say they're set.
    fn rules(&mut self, underline: bool, strike: bool, rules: &mut Vec<RuleLook>) {
        let ink = self.look.ink.clone();
        for (set, rule, slot, kind) in [(underline, self.type_.underline(), &mut self.look.underline, Rule::Under), (strike, self.type_.strike(), &mut self.look.strike, Rule::Through)] {
            if !set {
                continue;
            }
            *slot = rule.map(|r: &RuleStyle| {
                let lines = Lines { rule: kind, kind: r.kind, count: r.count, spacing: r.spacing };
                rules.push(RuleLook { lines, ink: ink.then(r.style.as_ref()) });
                rules.len() - 1
            });
        }
    }
    fn then(&self, caller: &str, span: &SpanStyle, rules: &mut Vec<RuleLook>) -> RhaiResult<State> {
        let mut state = self.clone();
        state.look.ink = state.look.ink.then(span.style.as_ref());
        if let Some(change) = &span.type_ {
            state.type_ = TypeStyle::given(caller, change, &self.type_)?;
            let map = change.clone().try_cast::<Map>();
            let sets = |key: &str| map.as_ref().is_none_or(|m| m.contains_key(key));
            // A factor multiplies the size round it.
            if map.as_ref().is_some_and(|m| m.contains_key("glyph_scale_factor")) {
                state.type_.set(caller, "glyph_scale_factor", &(self.type_.scale_factor() * state.type_.scale_factor()).into())?;
            }
            if sets("glyph_outline_gap") {
                state.padding = state.type_.outline_gap().map(|gap| gap as f32);
            }
            state.rules(sets("underline"), sets("strike"), rules);
        }
        Ok(state)
    }
}

impl Styled {
    /// Text set in `type_`, its spans styled as they say, by the spans
    /// `spans` names (the markdown's own on top). Glyph variants are picked
    /// with `rng`, as glyphsets pick them.
    pub(super) fn new(caller: &str, text: &FlowText, type_: &TypeStyle, spans: &Spans, symdict: &FontBook, rng: &mut dyn rand::RngCore) -> RhaiResult<Styled> {
        // How big a run's glyphs are next to the text's: as their sizes
        // are, or (for text with no size, a drop cap) their factors.
        let scale_of = |run: &TypeStyle| -> RhaiResult<f32> {
            match type_.has_size() && run.has_size() {
                true => Ok(run.size(caller)? / type_.size(caller)?),
                false => Ok((run.scale_factor() / type_.scale_factor()) as f32),
            }
        };
        let markdown = match text {
            FlowText::Marked(markdown) => markdown,
            FlowText::Plain(text) => {
                let mut rules = Vec::new();
                let base = State::base(type_, &mut rules);
                let glyphs = base.type_.glyphset(caller)?.build(text, symdict, rng);
                return Ok(Styled { look_of: vec![0; glyphs.len()], glyphs, looks: vec![base.look], rules, scripted: None, pending: Default::default(), restyle: None });
            }
            FlowText::Symbols(symbols) => {
                let mut rules = Vec::new();
                let base = State::base(type_, &mut rules);
                let font = base.type_.glyphset(caller)?;
                let glyphs = symbols.set.text_glyphs(&font, &symbols.symbols, rng);
                let scripted = symbols.set.is_scripted().then(|| symbols.set.clone());
                return Ok(Styled { look_of: vec![0; glyphs.len()], glyphs, looks: vec![base.look], rules, scripted, pending: Default::default(), restyle: None });
            }
        };
        let spans = spans.then(&markdown.spans);
        let (em, strong, struck, note) = (SpanStyle::emphasis(), SpanStyle::strong(), SpanStyle::struck(), SpanStyle::note());
        let markup = &markdown.markup;
        let chars: Vec<char> = markup.text.chars().collect();
        let mut rules = Vec::new();
        let base = State::base(type_, &mut rules);
        let mut states: Vec<State> = Vec::with_capacity(markup.spans.len());
        for (span, inline) in markup.spans.iter().zip(markdown.inline.iter()) {
            let caller = format!("{}: [{}]", caller, chars[span.range.clone()].iter().collect::<String>());
            let around = span.parent.map_or(&base, |p| &states[p]);
            let named = |name: &str| -> RhaiResult<&SpanStyle> {
                spans.get(name).ok_or_else(|| {
                    let names: Vec<&str> = spans.0.keys().map(String::as_str).collect();
                    format!("{}: no span named '{}'; spans: {}", caller, name, names.join(", ")).into()
                })
            };
            let state = match (&span.kind, inline) {
                (SpanKind::Emphasis, _) => around.then(&caller, spans.get("em").unwrap_or(&em), &mut rules)?,
                (SpanKind::Strong, _) => around.then(&caller, spans.get("strong").unwrap_or(&strong), &mut rules)?,
                (SpanKind::Strike, _) => around.then(&caller, spans.get("struck").unwrap_or(&struck), &mut rules)?,
                (SpanKind::Note(_), _) => around.then(&caller, spans.get("note").unwrap_or(&note), &mut rules)?,
                (SpanKind::Settings(_), Some(inline)) => {
                    let mut state = around.clone();
                    for name in &inline.names {
                        state = state.then(&caller, named(name)?, &mut rules)?;
                    }
                    state.then(&caller, &inline.own, &mut rules)?
                }
                (SpanKind::Settings(_), None) => unreachable!("settings are read when the markdown is made"),
            };
            states.push(state);
        }
        let owner = markup.innermost();
        let (mut glyphs, mut look_of) = (Vec::with_capacity(chars.len()), Vec::with_capacity(chars.len()));
        let mut k = 0;
        while k < chars.len() {
            // A run of characters in the same span, set alike.
            let span = owner[k];
            let end = k + owner[k..].iter().take_while(|o| **o == span).count();
            let state = span.map_or(&base, |s| &states[s]);
            let run: String = chars[k..end].iter().collect();
            let scale = scale_of(&state.type_)?;
            for mut glyph in state.type_.glyphset(caller)?.build(&run, symdict, rng) {
                // over a small capital's own scale
                glyph.scale_by(scale);
                glyph.set_raise(state.type_.raise());
                if let (Some(padding), false) = (state.padding, glyph.is_blank()) {
                    glyph = glyph.with_padding(padding);
                }
                glyphs.push(glyph);
                look_of.push(span.map_or(0, |s| s + 1));
            }
            k = end;
        }
        let looks = std::iter::once(base.look).chain(states.into_iter().map(|s| s.look)).collect();
        Ok(Styled { glyphs, look_of, looks, rules, scripted: None, pending: Default::default(), restyle: None })
    }

    /// What a text call writes, a string or `markdown(...)`, set in its
    /// settings' type: marked-up text styled by the spans it names, from
    /// the settings' `spans` (which plain text ignores) and the markdown's
    /// own; a scripted set's symbols drawn in the settings' symbol_style,
    /// if they give one.
    pub(super) fn of_text(caller: &str, text: &FlowText, settings: &TextSettings, symdict: &FontBook, rng: &mut dyn rand::RngCore) -> RhaiResult<Styled> {
        let spans = match (text, settings.spans.as_ref()) {
            (FlowText::Marked(_), Some(spans)) => Spans::from_dynamic(&format!("{} 'spans'", caller), spans)?,
            _ => Spans::default(),
        };
        let mut styled = Styled::new(caller, text, &settings.type_, &spans, symdict, rng)?;
        styled.restyle = settings.symbol_style.clone();
        Ok(styled)
    }

    /// Draw what a scripted symbol set's script gives for the glyphs
    /// `draw_row` and `draw` kept, onto `canvas`, in order: after the
    /// call's own work, with the generator free for the script; each
    /// stroke in the call's style, if it gave one (a whole style in place
    /// of the stroke's, a map of settings over it). Does nothing for text
    /// that isn't such symbols.
    pub(super) fn finish(&self, engine: &Engine, canvas: &mut CanvasData) -> RhaiResult<()> {
        let Some(set) = &self.scripted else { return Ok(()) };
        let glyphs: Vec<Symbol> = std::mem::take(&mut *self.pending.borrow_mut());
        for mut drawing in set.drawn(engine, &glyphs)? {
            if let Some(restyle) = &self.restyle {
                let caller = format!("symbol set '{}' 'style'", set.inner().name);
                for stroke in &mut drawing.strokes {
                    stroke.style = Style::given(&caller, restyle, &stroke.style)?;
                }
            }
            canvas.strokes.extend(drawing.strokes);
            canvas.commits.extend(drawing.commits);
        }
        Ok(())
    }

    /// Glyph `k`'s look.
    pub(super) fn look(&self, k: usize) -> &Look {
        &self.looks[self.look_of[k]]
    }

    /// Whether any of it has lines under or through it.
    pub(super) fn has_rules(&self) -> bool {
        !self.rules.is_empty()
    }

    /// Draw a row of placed glyphs, `row`, which are glyphs `first..` of
    /// the text in order, blanks and all, as every placer gives them: each
    /// in its look over `style`, joined up but not where the look changes,
    /// then the lines under and through them, kept `clearance` clear of
    /// `avoid`. Those lines are straight, so they break where the text
    /// does: at a new line, and where it turns (along a curve). Plain text
    /// draws exactly as its glyphs would on their own in `style`.
    #[allow(clippy::too_many_arguments)]
    pub(super) fn draw_row(&self, caller: &str, canvas: &mut CanvasData, row: &[Symbol], first: usize, style: &Style, avoid: Option<&AvoidanceTree>, clearance: f32, rng: &mut rand::rngs::StdRng) -> RhaiResult<()> {
        if first + row.len() > self.glyphs.len() {
            return Err(format!("{}: {} glyphs from glyph {} run past the text's {}", caller, row.len(), first, self.glyphs.len()).into());
        }
        let look_at = |k: usize| self.look_of[first + k];
        if self.scripted.is_some() {
            self.pending.borrow_mut().extend(row.iter().filter(|g| !g.is_blank()).cloned());
        } else {
            for (glyphs, path) in joined_paths(row, |k| look_at(k) != look_at(k - 1)) {
                check_finite(caller, &path)?;
                let ink = self.look(first + glyphs.start).ink.on(caller, style)?;
                super::glyphs::add_fills(canvas, &row[glyphs.clone()], &ink, rng)?;
                if !path.commands().is_empty() {
                    canvas.add_text_path(path, TextRun::of(row, glyphs), &ink, rng);
                }
            }
        }
        if !self.has_rules() {
            return Ok(());
        }
        let (placed, places) = row_places(row).into_iter()
            .map(|(k, line, stretch)| (row[k].clone(), Place { index: first + k, line, stretch }))
            .unzip();
        self.draw_rules(caller, canvas, &Setting { placed, places, ..Setting::default() }, 0, style, avoid, clearance, rng)
    }

    /// Draw text set from glyph `start` on: each glyph in its look over
    /// `style`, then the lines under and through it, kept `clearance` clear
    /// of `avoid`, the hands' jitter drawn from `rng`.
    #[allow(clippy::too_many_arguments)]
    pub(super) fn draw(&self, canvas: &mut CanvasData, setting: &Setting, start: usize, style: &Style, avoid: &AvoidanceTree, clearance: f32, rng: &mut rand::rngs::StdRng) -> RhaiResult<()> {
        const CALLER: &str = "typeset";
        // Joined up, but not where the look changes, nor across what isn't
        // placed (the spaces between words).
        let look_at = |k: usize| self.look_of[start + setting.places[k].index];
        let apart = |k: usize| setting.places[k].index != setting.places[k - 1].index + 1;
        let placed = &setting.placed[..setting.places.len().min(setting.placed.len())];
        if self.scripted.is_some() {
            self.pending.borrow_mut().extend(placed.iter().filter(|g| !g.is_blank()).cloned());
        } else {
            for (glyphs, path) in joined_paths(placed, |k| apart(k) || look_at(k) != look_at(k - 1)) {
                check_finite(CALLER, &path)?;
                let ink = self.look(start + setting.places[glyphs.start].index).ink.on(CALLER, style)?;
                super::glyphs::add_fills(canvas, &placed[glyphs.clone()], &ink, rng)?;
                if !path.commands().is_empty() {
                    canvas.add_text_path(path, TextRun::of(placed, glyphs), &ink, rng);
                }
            }
        }
        self.draw_rules(CALLER, canvas, setting, start, style, Some(avoid), clearance, rng)
    }

    /// The lines under and through text set from glyph `start` on.
    #[allow(clippy::too_many_arguments)]
    fn draw_rules(&self, caller: &str, canvas: &mut CanvasData, setting: &Setting, start: usize, style: &Style, avoid: Option<&AvoidanceTree>, clearance: f32, rng: &mut rand::rngs::StdRng) -> RhaiResult<()> {
        for rule in [Rule::Under, Rule::Through] {
            let mark = |k: usize| {
                let look = self.look(start + k);
                if rule == Rule::Under { look.underline } else { look.strike }
            };
            for (r, run) in marked_runs(setting, mark) {
                let glyphs: Vec<&Symbol> = run.iter().map(|&p| &setting.placed[p]).collect();
                let rule_look = &self.rules[r];
                let ink = rule_look.ink.on(caller, style)?;
                let path = rule_path(&glyphs, &rule_look.lines, ink.pen_width(), avoid, clearance, rng);
                check_finite(caller, &path)?;
                canvas.add_path(path, &ink, rng);
            }
        }
        Ok(())
    }
}

pub(super) fn register(engine: &mut Engine) {
    engine.register_type_with_name::<Markdown>("Markdown");
    engine.register_fn("markdown", |text: &str| -> Result<Markdown, Box<EvalAltResult>> { Markdown::new(text, &Map::new()) });
    engine.register_fn("markdown", |text: &str, options: Map| -> Result<Markdown, Box<EvalAltResult>> { Markdown::new(text, &options) });
}

#[cfg(test)]
mod tests {
    use super::super::options::Settings;
    use super::super::{Entry, JournalEngine};
    use crate::journal::canvas::StrokeColor;
    use crate::journal::fonts::FontBook;
    use parry2d::math::Vec2;
    use std::rc::Rc;

    fn engine() -> JournalEngine {
        JournalEngine::new(Rc::new(FontBook::from_file(crate::journal::fonts::DEFAULT_GLYPHSETS).unwrap()))
    }

    /// A one-column page set from `body`, with `role` added to the body
    /// role's settings.
    fn typeset(body: &str, role: &str, setup: &str) -> Result<Entry, String> {
        engine().build_entry_str(&format!(r#"
            let ink = new_style(new_brush_style("black", "Ink Pen", #{{ brush_size: 1.0 }}), new_handwriting_style());
            {}
            let one = new_layout("one", |n, info| column([flow("body", #{{ flex: #{{ grow: 1 }} }})], #{{ flex: #{{ padding: 20 }} }}));
            journal_entry.add(one.typeset(#{{
                width: 600, height: 400,
                flows: #{{ body: {} }},
                roles: #{{ body: #{{ style: ink, type: new_type_style(glyphset("plain"), 20) {} }} }},
            }}));
        "#, setup, body, role))
    }

    fn strokes(entry: &Entry) -> Vec<(Vec<Vec2>, crate::journal::rhaientries::Stroke)> {
        entry.pages[0].canvases()[0].strokes.iter().map(|s| (s.path.points_within(), s.clone())).collect()
    }

    fn color(stroke: &crate::journal::rhaientries::Stroke) -> String {
        match stroke.style.color() {
            StrokeColor::Solid(c) => c.clone(),
            StrokeColor::Gradient(_) => "gradient".into(),
            StrokeColor::Image(_) => "image".into(),
        }
    }

    /// A stroke's style's setting, as a number.
    fn setting(stroke: &crate::journal::rhaientries::Stroke, key: &str) -> f64 {
        let value = stroke.style.get(key);
        value.as_float().or_else(|_| value.as_int().map(|n| n as f64)).unwrap()
    }

    #[test]
    fn spans_set_style_and_type() {
        let entry = typeset(r#"markdown("ab [cd]{color: red, passes: 3, pass_end_jitter: 2, stroke_point_jitter: 1.5} [ef]{glyph_scale_factor: 2}")"#, "", "").unwrap();
        let s = strokes(&entry);
        // One stroke per glyph: a b c d e f.
        assert_eq!(s.len(), 6);
        let colours: Vec<String> = s.iter().map(|(_, st)| color(st)).collect();
        assert_eq!(colours, ["black", "black", "red", "red", "black", "black"]);
        let hand = |st: &crate::journal::rhaientries::Stroke| (setting(st, "passes"), setting(st, "pass_end_jitter"), setting(st, "stroke_point_jitter"));
        assert_eq!((hand(&s[2].1), hand(&s[0].1)), ((3.0, 2.0, 1.5), (1.0, 0.0, 0.0)));
        let height = |points: &[Vec2]| points.iter().map(|p| p.y).fold(f32::MIN, f32::max) - points.iter().map(|p| p.y).fold(f32::MAX, f32::min);
        // e's passes are one; c's three passes make its points three times as many.
        assert!(height(&s[4].0) > 1.8 * height(&s[0].0), "e is twice a's size: {} vs {}", height(&s[4].0), height(&s[0].0));
        // On one baseline: the big glyphs' bottoms are where the small ones' are.
        let bottom = |points: &[Vec2]| points.iter().map(|p| p.y).fold(f32::MIN, f32::max);
        assert!((bottom(&s[4].0) - bottom(&s[0].0)).abs() < 2.0, "{} vs {}", bottom(&s[4].0), bottom(&s[0].0));
    }

    #[test]
    fn plain_and_marked_text_set_alike() {
        let plain = typeset(r#""the quick brown fox""#, "", "").unwrap();
        let marked = typeset(r#"markdown("the quick brown fox")"#, "", "").unwrap();
        let paths = |e: &Entry| e.pages[0].canvases()[0].strokes.iter().map(|s| s.path.to_string()).collect::<Vec<_>>();
        assert_eq!(paths(&plain), paths(&marked));
    }

    #[test]
    fn emphasis_and_strong_are_spans_the_role_and_the_text_can_name() {
        let passes = |role: &str, text: &str| {
            let entry = typeset(text, role, "").unwrap();
            strokes(&entry).into_iter().map(|(_, s)| (setting(&s, "passes"), setting(&s, "pass_end_jitter"))).collect::<Vec<_>>()
        };
        let text = r#"markdown("a *b* **c**")"#;
        assert_eq!(passes("", text), vec![(1.0, 0.0), (1.0, 0.0), (2.0, 1.3)]);
        let role = r#", spans: #{ strong: #{ style: #{ passes: 4 } }, em: #{ style: #{ color: "blue" } } }"#;
        assert_eq!(passes(role, text), vec![(1.0, 0.0), (1.0, 0.0), (4.0, 0.0)]);
        // The text's own spans win over the role's.
        let own = r#"markdown("a *b* **c**", #{ spans: #{ strong: #{ style: #{ passes: 6 } } } })"#;
        assert_eq!(passes(role, own), vec![(1.0, 0.0), (1.0, 0.0), (6.0, 0.0)]);
    }

    #[test]
    fn named_spans_go_first_then_inline_settings() {
        let text = r#"markdown("a [b]{warn} [c]{warn, color: blue}", #{ spans: #{ warn: #{ style: #{ color: "red", passes: 2 } } } })"#;
        let s = strokes(&typeset(text, "", "").unwrap());
        let looks: Vec<(String, f64)> = s.iter().map(|(_, st)| (color(st), setting(st, "passes"))).collect();
        assert_eq!(looks, vec![("black".into(), 1.0), ("red".into(), 2.0), ("blue".into(), 2.0)]);
        let err = typeset(r#"markdown("[b]{shout}")"#, "", "").expect_err("no such span");
        assert!(err.contains("no span named 'shout'"), "{}", err);
        let err = engine().build_entry_str("let ok = 1;\nmarkdown(\"x\", #{ spans: #{ italic: #{ type: #{ skew: 0.1 } } } });").expect_err("a setting's name");
        assert!(err.contains("a span can't be named 'italic'") && err.contains("line 2"), "{}", err);
    }

    #[test]
    fn underlines_run_across_words_and_break_at_line_ends() {
        // Three words underlined, the line too narrow for all three: one
        // run on each line, under the words, not past them.
        let entry = engine().build_entry_str(r#"
            let ink = new_style(new_brush_style("black", "Ink Pen", #{ brush_size: 1.0 }), new_handwriting_style());
            let one = new_layout("one", |n, info| column([flow("body", #{ flex: #{ grow: 1 } })], #{ flex: #{ padding: 20 } }));
            journal_entry.add(one.typeset(#{
                width: 160, height: 400,
                flows: #{ body: markdown("[lorem ipsum dolor]{underline: {style: {color: red}}} sit") },
                roles: #{ body: #{ style: ink, type: new_type_style(glyphset("plain"), 20) } },
            }));
        "#).unwrap();
        let s = strokes(&entry);
        let lines: Vec<&Vec<Vec2>> = s.iter().filter(|(_, st)| color(st) == "red").map(|(p, _)| p).collect();
        let glyphs: Vec<&Vec<Vec2>> = s.iter().filter(|(_, st)| color(st) == "black").map(|(p, _)| p).collect();
        assert_eq!(lines.len(), 2, "one underline per line");
        let ys: Vec<f32> = lines.iter().map(|l| l[0].y).collect();
        assert!(ys[1] > ys[0] + 15.0, "{:?}", ys);
        // Lines: "lorem ipsum", "dolor sit". Each underline is level, just
        // below its line's glyphs, from the first to the last underlined.
        let mut rights = Vec::new();
        for line in &lines {
            assert!((line[0].y - line[1].y).abs() < 1e-3, "underlines are level");
            let on_line: Vec<&&Vec<Vec2>> = glyphs.iter().filter(|g| g.iter().any(|p| (p.y - line[0].y).abs() < 15.0)).collect();
            let xs = || on_line.iter().flat_map(|g| g.iter()).map(|p| p.x);
            let (left, right) = (xs().fold(f32::MAX, f32::min), xs().fold(f32::MIN, f32::max));
            assert!((line[0].x - left).abs() < 2.0, "{:?} starts at its words, {}", line, left);
            rights.push((line[1].x, right));
        }
        assert!((rights[0].0 - rights[0].1).abs() < 2.0, "the first runs to its line's end: {:?}", rights);
        assert!(rights[1].0 < rights[1].1 - 20.0, "the second stops before \"sit\": {:?}", rights);
    }

    #[test]
    fn strikes_scribble_back_and_forth() {
        let entry = typeset(r#"markdown("[scribbled out]{strike: {count: 3, style: {color: hsla(0, 80%, 40%, 0.9)}}} and ~~once~~")"#, "", "").unwrap();
        let s = strokes(&entry);
        let red: Vec<&Vec<Vec2>> = s.iter().filter(|(_, st)| color(st).starts_with("hsla")).map(|(p, _)| p).collect();
        assert_eq!(red.len(), 1, "one stroke, back and forth");
        // Three lines across, joined at the ends, each below the last.
        let (xs, ys): (Vec<f32>, Vec<f32>) = red[0].iter().map(|p| (p.x, p.y)).unzip();
        assert_eq!(xs.len(), 6);
        assert!(xs[0] < xs[1] && xs[1] == xs[2] && xs[2] > xs[3] && xs[3] == xs[4] && xs[4] < xs[5], "{:?}", xs);
        assert!(ys.windows(2).all(|w| w[1] > w[0]), "{:?}", ys);
        let once: Vec<&Vec<Vec2>> = s.iter().filter(|(p, st)| color(st) == "black" && p.len() == 2 && (p[0].y - p[1].y).abs() < 1e-3).map(|(p, _)| p).collect();
        assert_eq!(once.len(), 1, "~~once~~ is struck through once");
    }

    #[test]
    fn strikes_hide_text_under_a_scribble_loops_or_a_blot() {
        let bounds = |points: &mut dyn Iterator<Item = Vec2>| points.fold((Vec2::splat(f32::MAX), Vec2::splat(f32::MIN)), |(a, b), p| (a.min(p), b.max(p)));
        for (kind, settings) in [("scribble", "{kind: scribble, style: {color: red}}"), ("loops", "{kind: loops, count: 2, style: {color: red}}"), ("blot", "{kind: blot, style: {color: red}}")] {
            let entry = typeset(&format!(r#"markdown("[hidden]{{strike: {}}}")"#, settings), "", "").unwrap();
            let s = strokes(&entry);
            let red: Vec<&Vec<Vec2>> = s.iter().filter(|(_, st)| color(st) == "red").map(|(p, _)| p).collect();
            assert_eq!(red.len(), 1, "{}: one stroke", kind);
            assert_eq!(s.iter().filter(|(_, st)| color(st) == "red").map(|(_, st)| st.path.substroke_count()).sum::<usize>(), 1, "{}: one subpath", kind);
            let (lo, hi) = bounds(&mut red[0].iter().copied());
            let (text_lo, text_hi) = bounds(&mut s.iter().filter(|(_, st)| color(st) == "black").flat_map(|(p, _)| p.iter().copied()));
            // Across the whole word, and most of its height, ascenders too.
            assert!(lo.x <= text_lo.x + 1.0 && hi.x >= text_hi.x - 1.0, "{}: {:?} across {:?}", kind, (lo, hi), (text_lo, text_hi));
            assert!(hi.y - lo.y >= 0.8 * (text_hi.y - text_lo.y), "{}: {:?} down {:?}", kind, (lo, hi), (text_lo, text_hi));
            assert!(red[0].len() > 8, "{}: many turns", kind);
        }
        // A kind's name alone, and ~~ as the span struck says.
        let entry = typeset(r#"markdown("[ab]{strike: blot} ~~cd~~", #{ spans: #{ struck: #{ type: #{ strike: "loops" } } } })"#, "", "").unwrap();
        // Four glyphs, then what strikes them out.
        let points: Vec<usize> = strokes(&entry).iter().map(|(p, _)| p.len()).collect();
        assert!(points.len() == 6 && points[4] > 20 && points[5] > 20, "both struck out: {:?}", points);
        for (text, want) in [
            ("[x]{strike: {kind: smudge}}", "unknown kind 'smudge'"),
            ("[x]{underline: scribble}", "'underline' should be true, false, a number of lines or #{ count, spacing, style }, got 'scribble'"),
            ("[x]{underline: {kind: scribble}}", "unknown option 'kind'"),
            ("[x]{strike: smudge}", "'strike' should be true, false, a number of lines, a kind of strike (lines, scribble, loops, blot)"),
        ] {
            let err = engine().build_entry_str(&format!("let ok = 1;\nmarkdown({:?});", text)).expect_err(text);
            assert!(err.contains(want) && err.contains("line 2"), "{}: {}", want, err);
        }
    }

    #[test]
    fn underlines_break_round_what_text_avoids() {
        // A post through the line: the words split round it, and so does
        // their underline.
        let entry = engine().build_entry_str(r#"
            let ink = new_style(new_brush_style("black", "Ink Pen", #{ brush_size: 1.0 }), new_handwriting_style());
            let page = |n, info| column([
                figure("post", #{ flex: #{ position: "absolute", top: 0, left: 150, width: 10, height: 300 } }),
                flow("body", #{ flex: #{ grow: 1 }, paragraph: #{ split_words: true } }),
            ], #{ flex: #{ padding: 20 } });
            journal_entry.add(new_layout("posted", page).typeset(#{
                width: 600, height: 300,
                flows: #{ body: markdown("[abcdefghijklmnopqrstuvwxyz]{underline: {style: {color: red}}}") },
                roles: #{ body: #{ style: ink, type: new_type_style(glyphset("plain"), 20) }, post: #{ style: ink } },
                art: #{ post: new_line(vec2(0, 0), vec2(0, 10)) },
            }));
        "#).unwrap();
        let s = strokes(&entry);
        let lines: Vec<&Vec<Vec2>> = s.iter().filter(|(_, st)| color(st) == "red").map(|(p, _)| p).collect();
        assert_eq!(lines.len(), 2, "{:?}", lines);
        // The post's box is 150 to 160 across, kept 3 (the clearance) clear.
        assert!(lines[0][1].x < 147.0 && lines[1][0].x > 163.0, "either side of the post: {:?}", lines);
    }

    #[test]
    fn bad_markdown_fails_where_its_made() {
        for (text, want) in [
            ("[x]{colr: red}", "markdown: [x]: unknown setting 'colr'"),
            ("[x]{color: reddish}", "Invalid color 'reddish'"),
            ("[x]{passes: 0}", "'passes' should be from 1 to 64"),
            ("[x]{glyph_scale_factor: -1}", "'glyph_scale_factor' must be positive"),
            ("[x]{underline: {count: 2, width: 3}}", "unknown option 'width'"),
            ("[x]{strike: lots}", "'strike' should be true, false, a number of lines"),
            ("[x]{color: }", "'color' has no value"),
        ] {
            let err = engine().build_entry_str(&format!("let ok = 1;\nmarkdown({:?});", text)).expect_err(text);
            assert!(err.contains(want) && err.contains("line 2"), "{}: {}", want, err);
        }
        let err = typeset("3", "", "").expect_err("a number isn't text");
        assert!(err.contains("flow 'body' should be a string or markdown(...)"), "{}", err);
        let err = typeset("\"x\"", ", spans: #{ em: #{ style: #{ color: 3 } } }", "").expect_err("bad em");
        assert!(err.contains("'color'") || err.contains("colour"), "{}", err);
    }

    type Drawn = Vec<(Vec<Vec2>, crate::journal::rhaientries::Stroke)>;

    /// The strokes `script` adds to a canvas `c`, with `ink` and plain
    /// `text` settings to write in.
    fn drawn(script: &str) -> Result<Drawn, String> {
        let entry = engine().build_entry_str(&format!(r#"
            let ink = new_style(new_brush_style("black", "Ink Pen", #{{ brush_size: 1.0 }}), new_handwriting_style());
            let text = #{{ style: ink, type: new_type_style(glyphset("plain"), 20) }};
            let c = new_canvas();
            {}
            journal_entry.add(new_page().add(c));
        "#, script))?;
        Ok(strokes(&entry))
    }

    /// Every call that writes text, `TEXT` standing for what it writes.
    const TEXT_CALLS: [&str; 7] = [
        "c.add(write_line(TEXT, vec2(0, 0), text));",
        "c.add(write_block(TEXT, vec2(0, 0), 400, text).canvas);",
        "c.add(write_inside_path(TEXT, new_rectangle(vec2(200, 100), 420, 200), text).canvas);",
        "c.add(new_line(vec2(0, 0), vec2(600, 0)).fit_text(TEXT, text));",
        "c.add(new_line(vec2(0, 0), vec2(600, 0)).fill_with_text(TEXT, text));",
        "c.add(art::spiral_text(TEXT, vec2(0, 0), 200, text));",
        "c.add(new_canvas().add(new_rectangle(vec2(0, 0), 900, 900), ink).scatter_notes([TEXT], [320, 400], [60, 120], text));",
    ];

    #[test]
    fn every_text_call_writes_markdown_as_plain_text_and_styles_its_spans() {
        let paths = |s: &Drawn| s.iter().map(|(_, st)| st.path.to_string()).collect::<Vec<_>>();
        for call in TEXT_CALLS {
            let with = |t: &str| drawn(&call.replace("TEXT", t)).unwrap_or_else(|e| panic!("{}: {}", call, e));
            assert_eq!(paths(&with(r#""lorem ipsum dolor""#)), paths(&with(r#"markdown("lorem ipsum dolor")"#)), "{}: marked-up text with no markup draws as a string", call);
            let colours: Vec<String> = with(r#"markdown("lorem [ipsum]{color: red} dolor")"#).iter().map(|(_, st)| color(st)).collect();
            let red = colours.iter().filter(|c| *c == "red").count();
            assert_eq!((red, colours.len() - red), (5, 10), "{}: ipsum in red, {:?}", call, colours);
            // The settings' spans, which a string ignores.
            let call_spans = call.replace("text)", "text + #{ spans: #{ warn: #{ style: #{ color: \"blue\" } } } })");
            let named = drawn(&call_spans.replace("TEXT", r#"markdown("lorem [ipsum]{warn} dolor")"#)).unwrap_or_else(|e| panic!("{}: {}", call_spans, e));
            assert_eq!(named.iter().filter(|(_, st)| color(st) == "blue").count(), 5, "{}: the settings' spans name spans", call_spans);
            drawn(&call_spans.replace("TEXT", r#""lorem ipsum dolor""#)).unwrap_or_else(|e| panic!("{}: a string ignores spans: {}", call_spans, e));
        }
    }

    #[test]
    fn emphasis_leans_text_along_a_line() {
        let plain = drawn(r#"c.add(write_line("ab cd", vec2(0, 0), text));"#).unwrap();
        let leant = drawn(r#"c.add(write_line(markdown("ab _cd_"), vec2(0, 0), text));"#).unwrap();
        let path = |s: &Drawn, k: usize| s[k].1.path.to_string();
        assert_eq!((path(&plain, 0), path(&plain, 1)), (path(&leant, 0), path(&leant, 1)), "ab as it was");
        assert_ne!(path(&plain, 2), path(&leant, 2), "c leans");
    }

    #[test]
    fn lines_under_text_break_where_blocks_wrap_and_paths_turn() {
        let red = |s: &Drawn| s.iter().filter(|(_, st)| color(st) == "red").count();
        let under = r#"markdown("[lorem ipsum dolor]{underline: {style: {color: red}}} sit")"#;
        let block = drawn(&format!("c.add(write_block({}, vec2(0, 0), 130, text).canvas);", under)).unwrap();
        assert_eq!(red(&block), 2, "one underline a line");
        let straight = drawn(&format!("c.add(write_line({}, vec2(0, 0), text));", under)).unwrap();
        assert_eq!(red(&straight), 1, "one along a line");
        let curve = drawn(&format!("c.add(new_arc(vec2(0, 0), 120, -3.0, 0.0).fit_text({}, text));", under)).unwrap();
        assert!(red(&curve) >= 3, "in straight pieces round a curve: {}", red(&curve));
    }

    #[test]
    fn notes_are_strings_or_markdown() {
        let err = drawn("c.add(new_canvas().add(new_rectangle(vec2(0, 0), 900, 900), ink).scatter_notes([5], [320, 400], [60, 120], text));").expect_err("a number");
        assert!(err.contains("scatter_notes: message 0 is a i64, not a string or markdown(...)"), "{}", err);
    }
}
