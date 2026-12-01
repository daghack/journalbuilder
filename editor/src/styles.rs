//! Text styles: the Styles tab's list of the journal's (its own, the
//! library's, and its copies of the library's, which stand in for them),
//! and the style editor: every setting of the open style, grouped as the
//! web editor's form groups them, with a preview of its example text. Each
//! change is written at once, and the pages draw again a moment later.

use std::collections::BTreeMap;
use std::path::PathBuf;
use std::sync::Arc;
use std::time::Duration;

use gpui_kit::component::button::{Button, ButtonGroup, ButtonVariants};
use gpui_kit::component::checkbox::Checkbox;
use gpui_kit::component::color_picker::{ColorPicker, ColorPickerEvent, ColorPickerState};
use gpui_kit::component::input::{Input, InputEvent, InputState, Textarea, TextareaState};
use gpui_kit::component::select::{Select, SelectEvent, SelectState};
use gpui_kit::component::slider::{Slider, SliderEvent, SliderState};
use gpui_kit::component::{h_flex, v_flex, ActiveTheme, Disableable, IconName, Selectable, Sizable};
use gpui_kit::prelude::*;
use gpui_kit::*;
use scribe::journal::rhaientries::{Edits, Object, PageLayers, Resources};
use serde_json::{json, Map, Value};

use crate::app::Editor;
use crate::model::{self, FileChange};
use crate::style_form::{self as form, Choices, Field, Kind, PreviewAs};
use crate::worker::{Level, Request};

/// How wide the preview writes, in page units.
const PREVIEW_WIDTH: f64 = 640.0;
/// How wide the preview shows, in points.
const PREVIEW_SHOWN: f32 = 272.0;
/// How long changes pause before the preview is drawn again.
const PREVIEW_AFTER: Duration = Duration::from_millis(200);
/// The width of a setting's label.
const LABEL_WIDTH: f32 = 112.0;

/// Where a style comes from.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Origin {
    /// The journal's own `styles/`.
    Own,
    Library,
    /// The journal's own file standing in for the library's.
    Copy,
}

#[derive(Clone, Debug, PartialEq)]
pub struct StyleItem {
    pub name: String,
    pub origin: Origin,
}

/// Where a control's setting is in a style file.
#[derive(Clone, Debug, PartialEq, Eq, PartialOrd, Ord)]
pub enum Loc {
    /// A setting of the style's, or its description or example.
    Top(&'static str),
    /// A part of the underline or strike: the text's, or a span's.
    Rule(Option<String>, &'static str, RulePart),
    /// A setting of a span's.
    Span(String, &'static str),
}

#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord)]
pub enum RulePart {
    Count,
    Spacing,
    Kind,
    Style(&'static str),
}

/// What a list of settings to add to adds to.
#[derive(Clone, Debug, PartialEq, Eq, PartialOrd, Ord)]
pub enum Adder {
    /// The ink of the text's underline or strike, or a span's.
    RuleStyle(Option<String>, &'static str),
    Span(String),
}

/// The setting at `loc`, as the form shows it.
pub fn field_of(loc: &Loc) -> Option<Field> {
    match loc {
        Loc::Top(key) => form::field(key).copied(),
        Loc::Rule(_, _, RulePart::Count) => Some(form::RULE_COUNT),
        Loc::Rule(_, _, RulePart::Spacing) => Some(form::RULE_SPACING),
        Loc::Rule(_, _, RulePart::Kind) => Some(form::RULE_KIND),
        Loc::Rule(_, _, RulePart::Style(key)) => form::style_fields().find(|f| f.key == *key),
        Loc::Span(_, key) => form::span_fields().find(|f| f.key == *key),
    }
}

/// The setting at `loc` of `s`; none for an override that isn't set.
pub fn value_at(s: &Map<String, Value>, loc: &Loc) -> Option<Value> {
    match loc {
        Loc::Top(key) => Some(form::value(s, key)),
        Loc::Rule(span, rule, part) => {
            let rule = form::read_rule(&rule_value_of(s, span.as_deref(), rule));
            match part {
                RulePart::Count => Some(json!(rule.count)),
                RulePart::Spacing => Some(rule.spacing.map_or(Value::Null, |n| json!(n))),
                RulePart::Kind => Some(json!(rule.kind)),
                RulePart::Style(key) => rule.style.get(*key).cloned(),
            }
        }
        Loc::Span(name, key) => form::span_values(s, name).get(*key).cloned(),
    }
}

/// `s` with the setting at `loc` set to `v`, or taken off for none (an
/// override) or null (unset).
pub fn set_at(s: &Map<String, Value>, loc: &Loc, v: Option<Value>) -> Map<String, Value> {
    match loc {
        Loc::Top(key) => form::with_setting(s, key, v.unwrap_or(Value::Null)),
        Loc::Rule(span, key, part) => {
            let mut rule = form::read_rule(&rule_value_of(s, span.as_deref(), key));
            match part {
                RulePart::Count => rule.count = v.and_then(|v| v.as_f64()).map_or(0, |n| n.max(0.0).round() as i64),
                RulePart::Spacing => rule.spacing = v.and_then(|v| v.as_f64()),
                RulePart::Kind => rule.kind = v.and_then(|v| v.as_str().map(str::to_string)).unwrap_or_else(|| "lines".into()),
                RulePart::Style(setting) => {
                    match v {
                        Some(v) => rule.style.insert(setting.to_string(), v),
                        None => rule.style.remove(*setting),
                    };
                }
            }
            match span {
                None => {
                    let mut next = s.clone();
                    next.insert(key.to_string(), form::rule_value(&rule));
                    next
                }
                Some(span) => {
                    let mut values = form::span_values(s, span);
                    values.insert(key.to_string(), form::rule_value(&rule));
                    form::with_span(s, span, values)
                }
            }
        }
        Loc::Span(name, key) => {
            let mut values = form::span_values(s, name);
            match v {
                Some(v) => values.insert(key.to_string(), v),
                None => values.remove(*key),
            };
            form::with_span(s, name, values)
        }
    }
}

/// A colour as hex, as the picker gives it.
fn hex(color: Hsla) -> String {
    let c = Rgba::from(color);
    let byte = |v: f32| (v.clamp(0.0, 1.0) * 255.0).round() as u8;
    if c.a < 0.999 {
        format!("#{:02x}{:02x}{:02x}{:02x}", byte(c.r), byte(c.g), byte(c.b), byte(c.a))
    } else {
        format!("#{:02x}{:02x}{:02x}", byte(c.r), byte(c.g), byte(c.b))
    }
}

/// A colour a file names, as the picker takes it.
fn hsla_of(text: &str) -> Option<Hsla> {
    let [r, g, b, a] = scribe::journal::canvas::parse_color(text).ok()?;
    Some(Rgba { r, g, b, a }.into())
}

/// The underline or strike `rule` of `s`'s text, or of span `span`.
fn rule_value_of(s: &Map<String, Value>, span: Option<&str>, rule: &str) -> Value {
    match span {
        None => form::value(s, rule),
        Some(span) => form::span_values(s, span).get(rule).cloned().unwrap_or(Value::Bool(false)),
    }
}

/// Whether `v` is an unset setting of `field`'s.
fn unset_now(v: &Value, field: &Field) -> bool {
    v.is_null() || (field.unset_false && *v == Value::Bool(false))
}

/// A gradient's first colour.
fn first_colour(gradient: &Value) -> Option<String> {
    let first = gradient.get("colors")?.as_array()?.first()?;
    first.as_str().or_else(|| first.get(1).and_then(Value::as_str)).map(str::to_string)
}

/// A control of a setting.
enum Control {
    Range { slider: Entity<SliderState>, input: Entity<InputState> },
    Pair { sliders: [Entity<SliderState>; 2], inputs: [Entity<InputState>; 2] },
    Choice { select: Entity<SelectState<Vec<String>>>, items: Vec<String> },
    Colour { picker: Entity<ColorPickerState>, input: Entity<InputState> },
    /// A switch with no unset: a checkbox, which keeps no state.
    Switch,
}

struct Made {
    control: Control,
    _subscriptions: Vec<Subscription>,
}

/// The Styles tab's state, and the style editor's.
pub struct StylePanel {
    pub items: Vec<StyleItem>,
    /// The style open in the editor.
    pub open: Option<String>,
    /// Whether the right panel shows the open style, not the inspector.
    pub showing_editor: bool,
    /// The open style's settings, or why its file can't be edited.
    pub settings: Result<Map<String, Value>, String>,
    /// The file the open style is read from, and its text as last read or
    /// written.
    showing: Option<(PathBuf, String)>,
    controls: BTreeMap<Loc, Made>,
    adders: BTreeMap<Adder, Made>,
    /// Whether the controls are to show the settings again.
    pub dirty: bool,
    /// Whether the open style's file may have changed under the editor.
    pub stale: bool,
    pub preview_as: PreviewAs,
    pub preview: Option<Arc<RenderImage>>,
    pub preview_error: Option<String>,
    preview_request: u64,
    /// Whether a preview's been asked for and not come back.
    pub drawing: bool,
    pub retired: Vec<Arc<RenderImage>>,
    pub rename: Option<(String, Entity<InputState>, Subscription)>,
    description: Entity<TextareaState>,
    example: Entity<TextareaState>,
    new_span: Entity<InputState>,
    pub span_problem: Option<String>,
    preview_soon: Option<Task<()>>,
    pub scroll: ScrollHandle,
    _subscriptions: Vec<Subscription>,
}

impl StylePanel {
    pub fn new(window: &mut Window, cx: &mut Context<Editor>) -> StylePanel {
        let textarea = |window: &mut Window, cx: &mut Context<Editor>, placeholder: &'static str| {
            cx.new(|cx| {
                let mut state = TextareaState::new(window, cx).placeholder(placeholder);
                state.set_auto_grow(2, 8, cx);
                state
            })
        };
        let description = textarea(window, cx, "What it's for, and how it looks");
        let example = textarea(window, cx, "Lorem ipsum, as content(\"lorem\") gives it");
        let new_span = cx.new(|cx| InputState::new(window, cx).placeholder("A span's name: em, strong…"));
        let subscriptions = vec![
            cx.subscribe_in(&description, window, |editor: &mut Editor, state, event: &InputEvent, window, cx| {
                if matches!(event, InputEvent::Change) {
                    let text = state.read(cx).value().to_string();
                    editor.style_set(&Loc::Top("description"), Some(json!(text)), window, cx);
                }
            }),
            cx.subscribe_in(&example, window, |editor: &mut Editor, state, event: &InputEvent, window, cx| {
                if matches!(event, InputEvent::Change) {
                    let text = state.read(cx).value().to_string();
                    editor.style_set(&Loc::Top("example"), Some(json!(text)), window, cx);
                }
            }),
            cx.subscribe_in(&new_span, window, |editor: &mut Editor, state, event: &InputEvent, window, cx| match event {
                InputEvent::PressEnter { .. } => editor.add_span(window, cx),
                InputEvent::Change => {
                    let name = state.read(cx).value().trim().to_string();
                    editor.styles.span_problem = editor.span_names().and_then(|taken| form::span_name_problem(&name, &taken));
                    cx.notify();
                }
                _ => {}
            }),
        ];
        StylePanel {
            items: Vec::new(),
            open: None,
            showing_editor: false,
            settings: Err(String::new()),
            showing: None,
            controls: BTreeMap::new(),
            adders: BTreeMap::new(),
            dirty: true,
            stale: true,
            preview_as: PreviewAs::Block,
            preview: None,
            preview_error: None,
            preview_request: 0,
            drawing: false,
            retired: Vec::new(),
            rename: None,
            description,
            example,
            new_span,
            span_problem: None,
            preview_soon: None,
            scroll: ScrollHandle::new(),
            _subscriptions: subscriptions,
        }
    }

    pub fn item(&self, name: &str) -> Option<&StyleItem> {
        self.items.iter().find(|i| i.name == name)
    }
}

/// The style names objects in `pages` use, each as many times as it's used.
fn uses(pages: &BTreeMap<String, PageLayers>) -> Vec<String> {
    let mut names = Vec::new();
    for object in pages.values().flat_map(|p| p.layers.iter().flat_map(|l| &l.objects)) {
        match object {
            Object::Text(t) => names.push(t.text.style.clone()),
            Object::Path(p) => {
                if p.drawn {
                    names.push(p.pen.style.clone());
                }
                if let Some(text) = &p.text {
                    names.push(text.style.clone());
                }
            }
            Object::Glyph(g) => names.push(g.pen.style.clone()),
            Object::Illustration(i) => {
                for input in i.inputs.values() {
                    if let Some(source) = input.get("$source").filter(|s| s.get("type").and_then(Value::as_str) == Some("style")) {
                        if let Some(name) = source.get("name").and_then(Value::as_str) {
                            names.push(name.to_string());
                        }
                    }
                }
            }
        }
    }
    names
}

/// `pages` with every use of style `from` made a use of `to`.
fn restyle(pages: &mut BTreeMap<String, PageLayers>, from: &str, to: &str) -> bool {
    let changed = std::cell::Cell::new(false);
    let swap = |name: &mut String| {
        if name == from {
            *name = to.to_string();
            changed.set(true);
        }
    };
    for object in pages.values_mut().flat_map(|p| p.layers.iter_mut().flat_map(|l| l.objects.iter_mut())) {
        match object {
            Object::Text(t) => swap(&mut t.text.style),
            Object::Path(p) => {
                swap(&mut p.pen.style);
                if let Some(text) = &mut p.text {
                    swap(&mut text.style);
                }
            }
            Object::Glyph(g) => swap(&mut g.pen.style),
            Object::Illustration(i) => {
                for input in i.inputs.values_mut() {
                    let Some(source) = input.get_mut("$source").filter(|s| s.get("type").and_then(Value::as_str) == Some("style")) else { continue };
                    if source.get("name").and_then(Value::as_str) == Some(from) {
                        source["name"] = json!(to);
                        changed.set(true);
                    }
                }
            }
        }
    }
    changed.get()
}

/// Whether `name` can name a style.
fn good_name(name: &str) -> bool {
    !name.is_empty() && name.chars().all(|c| c.is_ascii_alphanumeric() || c == '_' || c == '-')
}

impl Editor {
    fn own_style_path(&self, name: &str) -> PathBuf {
        self.journal.dir.join("styles").join(format!("{}.json", name))
    }

    fn library_style_path(&self, name: &str) -> PathBuf {
        self.library_dir.join("styles").join(format!("{}.json", name))
    }

    /// The file style `name` is read from: the journal's, or the library's.
    fn style_path(&self, name: &str) -> PathBuf {
        let own = self.own_style_path(name);
        if own.exists() { own } else { self.library_style_path(name) }
    }

    /// List the styles again, from the files.
    pub(crate) fn refresh_styles(&mut self) {
        let resources = self.journal.resources(Resources::dir(&self.library_dir));
        let names = resources.styles.names().unwrap_or_default();
        self.styles.items = names
            .into_iter()
            .map(|name| {
                let (own, library) = (self.own_style_path(&name).exists(), self.library_style_path(&name).exists());
                let origin = match (own, library) {
                    (true, true) => Origin::Copy,
                    (true, false) => Origin::Own,
                    _ => Origin::Library,
                };
                StyleItem { name, origin }
            })
            .collect();
        if self.styles.open.as_ref().is_some_and(|name| self.styles.item(name).is_none()) {
            self.styles.open = None;
            self.styles.showing = None;
            self.styles.showing_editor = false;
        }
    }

    /// Read the open style's file again, if it's not what's shown.
    pub(crate) fn reload_style(&mut self, cx: &mut Context<Editor>) {
        let Some(name) = self.styles.open.clone() else { return };
        let path = self.style_path(&name);
        let text = std::fs::read_to_string(&path).unwrap_or_default();
        if self.styles.showing.as_ref().is_some_and(|(p, shown)| *p == path && *shown == text) {
            return;
        }
        self.styles.settings = form::read_style(&text);
        self.styles.showing = Some((path, text));
        self.styles.dirty = true;
        self.style_preview_soon(cx);
    }

    pub(crate) fn open_style(&mut self, name: &str, cx: &mut Context<Editor>) {
        if self.styles.open.as_deref() != Some(name) {
            self.styles.open = Some(name.to_string());
            self.styles.showing = None;
            self.styles.preview = None;
            self.styles.preview_error = None;
            self.styles.controls.clear();
            self.styles.adders.clear();
            self.styles.span_problem = None;
        }
        self.styles.showing_editor = true;
        self.glyphs.showing_panel = false;
        self.reload_style(cx);
        cx.notify();
    }

    /// The open style's span names.
    fn span_names(&self) -> Option<Vec<String>> {
        let settings = self.styles.settings.as_ref().ok()?;
        Some(form::value(settings, "spans").as_object().map(|spans| spans.keys().cloned().collect()).unwrap_or_default())
    }

    /// The open style with settings `next`, written to the journal's own
    /// file (which, for a library style, makes the journal its own copy),
    /// as a step of the history named `step`.
    fn write_style(&mut self, next: Map<String, Value>, step: &str, merge: Option<&str>, cx: &mut Context<Editor>) {
        let Some(name) = self.styles.open.clone() else { return };
        let text = form::style_file(&next);
        let path = self.own_style_path(&name);
        let before = std::fs::read_to_string(&path).ok();
        self.styles.settings = Ok(next);
        if before.as_deref() == Some(text.as_str()) {
            return;
        }
        if let Err(err) = model::write_file(&path, Some(&text)) {
            self.say(Level::Error, format!("couldn't save the style {}: {}", name, err), cx);
            return;
        }
        self.history.push(step, vec![FileChange { path: path.clone(), before, after: Some(text.clone()) }], merge);
        self.styles.showing = Some((path.clone(), text.clone()));
        self.styles.dirty = true;
        self.wrote(vec![(path, Some(text))], None, cx);
        self.style_preview_soon(cx);
        self.run_soon(cx);
        cx.notify();
    }

    /// The open style's setting at `loc` set to `v` (none takes an override
    /// off; null unsets it).
    pub(crate) fn style_set(&mut self, loc: &Loc, v: Option<Value>, _: &mut Window, cx: &mut Context<Editor>) {
        let Ok(settings) = &self.styles.settings else { return };
        let Some(name) = self.styles.open.clone() else { return };
        let next = set_at(settings, loc, v);
        if next == *settings {
            return;
        }
        let field = field_of(loc);
        // The preview changes to one that shows it, if only one does.
        match loc {
            Loc::Top(_) => {
                if let Some(preview) = field.and_then(|f| f.preview) {
                    self.styles.preview_as = preview;
                }
            }
            Loc::Rule(..) | Loc::Span(..) => self.styles.preview_as = PreviewAs::Typeset,
        }
        let label = match loc {
            Loc::Top("description") => "Description",
            Loc::Top("example") => "Preview Text",
            Loc::Rule(_, rule, _) => form::field(rule).map_or("Lines", |f| f.label),
            _ => field.map_or("Setting", |f| f.label),
        };
        let merge = format!("style-{}-{:?}", name, loc);
        self.write_style(next, &format!("Change {}", label), Some(&merge), cx);
    }

    /// A slider of the setting at `loc` moved (way `way` of a pair).
    fn style_slid(&mut self, loc: &Loc, way: Option<usize>, n: f64, window: &mut Window, cx: &mut Context<Editor>) {
        let Some(field) = field_of(loc) else { return };
        let n = if field.whole { n.round() } else { n };
        let v = match way {
            Some(i) => {
                let Ok(settings) = &self.styles.settings else { return };
                let mut pair = form::pair_of(&value_at(settings, loc).unwrap_or(Value::Null));
                pair[i] = n;
                json!([form::num(pair[0]), form::num(pair[1])])
            }
            None => form::num(n),
        };
        self.style_set(loc, Some(v), window, cx);
    }

    /// A number typed for the setting at `loc` (way `way` of a pair):
    /// nothing unsets it, if it can be.
    fn style_typed(&mut self, loc: &Loc, way: Option<usize>, window: &mut Window, cx: &mut Context<Editor>) {
        let Some(field) = field_of(loc) else { return };
        let Some(made) = self.styles.controls.get(loc) else { return };
        let input = match (&made.control, way) {
            (Control::Range { input, .. }, None) => input.clone(),
            (Control::Pair { inputs, .. }, Some(i)) => inputs[i].clone(),
            _ => return,
        };
        let text = input.read(cx).value().trim().to_string();
        if text.is_empty() {
            if field.unset.is_some() && way.is_none() {
                let unset = if field.unset_false { json!(false) } else { Value::Null };
                self.style_set(loc, Some(unset), window, cx);
            }
            self.styles.dirty = true;
            cx.notify();
            return;
        }
        match text.parse::<f64>() {
            Ok(n) if n.is_finite() => self.style_slid(loc, way, n, window, cx),
            _ => {
                self.styles.dirty = true;
                cx.notify();
            }
        }
    }

    /// A choice made for the setting at `loc`.
    fn style_chose(&mut self, loc: &Loc, choice: &str, window: &mut Window, cx: &mut Context<Editor>) {
        let Some(field) = field_of(loc) else { return };
        let v = if field.unset == Some(choice) {
            if field.unset_false { json!(false) } else { Value::Null }
        } else if field.kind == Kind::Switch {
            json!(choice == "on")
        } else {
            json!(choice)
        };
        self.style_set(loc, Some(v), window, cx);
    }

    /// A colour typed for the setting at `loc`.
    fn style_colour_typed(&mut self, loc: &Loc, window: &mut Window, cx: &mut Context<Editor>) {
        let Some(Made { control: Control::Colour { input, .. }, .. }) = self.styles.controls.get(loc) else { return };
        let text = input.read(cx).value().trim().to_string();
        if text.is_empty() || hsla_of(&text).is_none() {
            if !text.is_empty() {
                self.status_note = Some(format!("'{}' isn't a colour: a name (crimson), #hex, rgb() or hsl()", text));
            }
            self.styles.dirty = true;
            cx.notify();
            return;
        }
        self.style_set(loc, Some(json!(text)), window, cx);
    }

    /// A setting added to what's set over the text's: a rule's ink, or a
    /// span's.
    fn style_add(&mut self, adder: &Adder, label: &str, window: &mut Window, cx: &mut Context<Editor>) {
        let (loc, field) = match adder {
            Adder::RuleStyle(span, rule) => {
                let Some(field) = form::style_fields().find(|f| f.label == label) else { return };
                (Loc::Rule(span.clone(), rule, RulePart::Style(field.key)), field)
            }
            Adder::Span(name) => {
                let Some(field) = form::span_fields().find(|f| f.label == label) else { return };
                (Loc::Span(name.clone(), field.key), field)
            }
        };
        self.style_set(&loc, Some(form::starting_value(&field)), window, cx);
        if let Some(made) = self.styles.adders.get(adder) {
            if let Control::Choice { select, .. } = &made.control {
                select.update(cx, |state, cx| state.set_selected_index(None, window, cx));
            }
        }
    }

    fn add_span(&mut self, window: &mut Window, cx: &mut Context<Editor>) {
        let name = self.styles.new_span.read(cx).value().trim().to_string();
        let Some(taken) = self.span_names() else { return };
        if name.is_empty() {
            return;
        }
        if let Some(problem) = form::span_name_problem(&name, &taken) {
            self.styles.span_problem = Some(problem);
            cx.notify();
            return;
        }
        let Ok(settings) = &self.styles.settings else { return };
        let next = form::with_span(settings, &name, Map::new());
        self.styles.preview_as = PreviewAs::Typeset;
        self.write_style(next, &format!("Add Span {}", name), None, cx);
        self.styles.new_span.update(cx, |state, cx| state.set_value("", window, cx));
        self.styles.span_problem = None;
    }

    fn remove_span(&mut self, name: &str, cx: &mut Context<Editor>) {
        let Ok(settings) = &self.styles.settings else { return };
        let next = form::without_span(settings, name);
        self.write_style(next, &format!("Remove Span {}", name), None, cx);
    }

    /// Draw the preview again a moment from now, unless asked again first.
    pub(crate) fn style_preview_soon(&mut self, cx: &mut Context<Editor>) {
        self.styles.preview_soon = Some(cx.spawn(async move |this, cx| {
            cx.background_executor().timer(PREVIEW_AFTER).await;
            let _ = this.update(cx, |editor, cx| editor.request_style_preview(cx));
        }));
    }

    fn request_style_preview(&mut self, cx: &mut Context<Editor>) {
        let (Some(name), Ok(settings)) = (&self.styles.open, &self.styles.settings) else { return };
        let script = form::preview_script(name, settings, PREVIEW_WIDTH, self.styles.preview_as);
        self.styles.preview_request += 1;
        self.styles.drawing = true;
        let px_per_unit = PREVIEW_SHOWN / PREVIEW_WIDTH as f32 * self.view.scale_factor.max(1.0);
        let _ = self.worker.try_send(Request::Preview { of: crate::worker::PreviewOf::Style, request: self.styles.preview_request, script, px_per_unit });
        cx.notify();
    }

    pub(crate) fn on_style_preview(&mut self, request: u64, image: Result<image::RgbaImage, String>, cx: &mut Context<Editor>) {
        if request != self.styles.preview_request {
            return;
        }
        self.styles.drawing = false;
        match image {
            Ok(image) => {
                if let Some(old) = self.styles.preview.replace(crate::page_view::render_image(image)) {
                    self.styles.retired.push(old);
                }
                self.styles.preview_error = None;
            }
            Err(err) => self.styles.preview_error = Some(err),
        }
        cx.notify();
    }

    /// A free name for a style, from `wanted`.
    fn free_style_name(&self, wanted: &str) -> String {
        let taken = |name: &str| self.styles.item(name).is_some();
        if !taken(wanted) {
            return wanted.to_string();
        }
        (2..).map(|n| format!("{}_{}", wanted, n)).find(|name| !taken(name)).expect("a free name")
    }

    /// Make files as `changes` say, as one step named `step`, with this
    /// entry's pages changed by `pages` (if it changes them) in it too.
    fn change_style_files(&mut self, step: &str, changes: Vec<FileChange>, pages: Option<BTreeMap<String, PageLayers>>, window: &mut Window, cx: &mut Context<Editor>) -> bool {
        let done = self.change_files(step, changes, pages, window, cx);
        self.refresh_styles();
        self.styles.stale = true;
        done
    }

    pub(crate) fn new_style(&mut self, window: &mut Window, cx: &mut Context<Editor>) {
        let name = self.free_style_name("untitled");
        let text = form::style_file(&form::default_style());
        let path = self.own_style_path(&name);
        if self.change_style_files("New Style", vec![FileChange { path, before: None, after: Some(text) }], None, window, cx) {
            self.open_style(&name, cx);
            self.start_style_rename(&name, window, cx);
        }
    }

    /// A copy of the open style, of the journal's own.
    pub(crate) fn duplicate_style(&mut self, window: &mut Window, cx: &mut Context<Editor>) {
        let (Some(name), Ok(settings)) = (self.styles.open.clone(), &self.styles.settings) else { return };
        let copy = form::copy_name(&name, |n| self.styles.item(n).is_some());
        let text = form::style_file(settings);
        let path = self.own_style_path(&copy);
        if self.change_style_files(&format!("Duplicate {}", name), vec![FileChange { path, before: None, after: Some(text) }], None, window, cx) {
            self.open_style(&copy, cx);
            self.start_style_rename(&copy, window, cx);
        }
    }

    /// Style `name`'s file of the journal's own taken away: a style of its
    /// own is gone, and a copy of the library's leaves the library's.
    pub(crate) fn delete_style(&mut self, name: &str, window: &mut Window, cx: &mut Context<Editor>) {
        let Some(item) = self.styles.item(name).cloned().filter(|i| i.origin != Origin::Library) else { return };
        let path = self.own_style_path(name);
        let before = std::fs::read_to_string(&path).ok();
        let step = if item.origin == Origin::Copy { format!("Use the Library's {}", name) } else { format!("Delete {}", name) };
        let used = uses(&self.model.pages).iter().filter(|n| *n == name).count();
        if self.change_style_files(&step, vec![FileChange { path, before, after: None }], None, window, cx) {
            if item.origin == Origin::Own && used > 0 {
                self.say(Level::Warning, format!("{} object{} here use{} the style {}, which is gone; undo to have it back", used, if used == 1 { "" } else { "s" }, if used == 1 { "s" } else { "" }, name), cx);
            }
        }
    }

    pub(crate) fn start_style_rename(&mut self, name: &str, window: &mut Window, cx: &mut Context<Editor>) {
        let state = cx.new(|cx| InputState::new(window, cx).default_value(name.to_string()));
        let subscription = cx.subscribe_in(&state, window, |editor: &mut Editor, _, event: &InputEvent, window, cx| {
            if matches!(event, InputEvent::PressEnter { .. } | InputEvent::Blur) {
                editor.finish_style_rename(window, cx);
            }
        });
        state.update(cx, |state, cx| {
            state.focus(window, cx);
            state.select_all(window, cx);
        });
        self.styles.rename = Some((name.to_string(), state, subscription));
        cx.notify();
    }

    pub(crate) fn finish_style_rename(&mut self, window: &mut Window, cx: &mut Context<Editor>) {
        let Some((old, state, _subscription)) = self.styles.rename.take() else { return };
        let new = state.read(cx).value().trim().to_string();
        cx.notify();
        if new == old {
            return;
        }
        if !good_name(&new) {
            self.status_note = Some(format!("'{}' can't name a style: letters, digits, _ and - only", new));
            return;
        }
        if self.styles.item(&new).is_some() {
            self.status_note = Some(format!("There's a style called {} already", new));
            return;
        }
        self.rename_style(&old, &new, window, cx);
    }

    /// Style `old` of the journal's own renamed `new`, and every use of it
    /// in the journal's edits files made a use of `new`. A copy of a
    /// library style leaves the library's under the old name.
    pub(crate) fn rename_style(&mut self, old: &str, new: &str, window: &mut Window, cx: &mut Context<Editor>) {
        let Some(item) = self.styles.item(old).cloned().filter(|i| i.origin != Origin::Library) else { return };
        let path = self.own_style_path(old);
        let text = std::fs::read_to_string(&path).ok();
        let mut changes = vec![FileChange { path: path.clone(), before: text.clone(), after: None }, FileChange { path: self.own_style_path(new), before: None, after: text }];
        // A copy's old name still names the library's: what uses it keeps it.
        let pages = if item.origin == Origin::Own {
            let this_entry = self.entry_name();
            for entry in self.journal.manifest.entries.clone() {
                if entry == this_entry {
                    continue;
                }
                let path = self.journal.edits_path(&entry);
                let Ok(text) = std::fs::read_to_string(&path) else { continue };
                let Ok(edits) = Edits::parse(&text) else { continue };
                let mut pages = edits.pages.clone();
                if restyle(&mut pages, old, new) {
                    if let Ok(Some(after)) = model::splice(Some(&text), &pages) {
                        changes.push(FileChange { path, before: Some(text), after: Some(after) });
                    }
                }
            }
            let mut pages = self.model.pages.clone();
            restyle(&mut pages, old, new).then_some(pages)
        } else {
            None
        };
        let was_open = self.styles.open.as_deref() == Some(old);
        if self.change_style_files(&format!("Rename {}", old), changes, pages, window, cx) {
            if was_open {
                self.open_style(new, cx);
            }
            if item.origin == Origin::Own {
                // Scripts naming it keep the old name.
                let named = self.journal.manifest.entries.iter().any(|entry| {
                    std::fs::read_to_string(self.journal.entry_path(entry)).is_ok_and(|s| s.contains(&format!("\"{}\"", old)))
                });
                if named {
                    self.say(Level::Warning, format!("scripts that name \"{}\" still name it that: they need changing to \"{}\"", old, new), cx);
                }
            }
        }
    }

    /// Make the controls the open style's settings need, drop the ones it
    /// doesn't, and show the settings in them if they've changed.
    pub(crate) fn refresh_style_fields(&mut self, window: &mut Window, cx: &mut Context<Editor>) {
        for image in self.styles.retired.drain(..) {
            let _ = window.drop_image(image);
        }
        if self.styles.stale {
            self.styles.stale = false;
            self.reload_style(cx);
        }
        if !self.styles.dirty || !self.styles.showing_editor {
            return;
        }
        self.styles.dirty = false;
        let Ok(settings) = self.styles.settings.clone() else { return };
        // What's shown: every setting, a rule's parts while it has lines,
        // and the overrides set.
        let mut locs: Vec<Loc> = form::GROUPS.iter().flat_map(|g| g.fields.iter()).filter(|f| f.kind != Kind::Rule).map(|f| Loc::Top(f.key)).collect();
        let mut adders = Vec::new();
        // A rule's lines, and while it has any, their parts.
        let rule_locs = |span: Option<String>, rule: &'static str, locs: &mut Vec<Loc>, adders: &mut Vec<Adder>| {
            locs.push(Loc::Rule(span.clone(), rule, RulePart::Count));
            let parts = form::read_rule(&rule_value_of(&settings, span.as_deref(), rule));
            if parts.count > 0 {
                if rule == "strike" {
                    locs.push(Loc::Rule(span.clone(), rule, RulePart::Kind));
                }
                locs.push(Loc::Rule(span.clone(), rule, RulePart::Spacing));
                for field in form::style_fields().filter(|f| parts.style.contains_key(f.key)) {
                    locs.push(Loc::Rule(span.clone(), rule, RulePart::Style(field.key)));
                }
                adders.push(Adder::RuleStyle(span, rule));
            }
        };
        for rule in ["underline", "strike"] {
            rule_locs(None, rule, &mut locs, &mut adders);
        }
        for span in self.span_names().unwrap_or_default() {
            let values = form::span_values(&settings, &span);
            for field in form::span_fields().filter(|f| values.contains_key(f.key)) {
                if field.kind == Kind::Rule {
                    rule_locs(Some(span.clone()), field.key, &mut locs, &mut adders);
                } else {
                    locs.push(Loc::Span(span.clone(), field.key));
                }
            }
            adders.push(Adder::Span(span));
        }
        self.styles.controls.retain(|loc, _| locs.contains(loc));
        self.styles.adders.retain(|adder, _| adders.contains(adder));
        for loc in locs {
            let Some(field) = field_of(&loc) else { continue };
            if !self.styles.controls.contains_key(&loc) {
                let made = self.make_control(&loc, &field, window, cx);
                self.styles.controls.insert(loc.clone(), made);
            }
            let v = value_at(&settings, &loc).unwrap_or(Value::Null);
            self.show_value(&loc, &field, &v, window, cx);
        }
        for adder in adders {
            if !self.styles.adders.contains_key(&adder) {
                let made = self.make_adder(&adder, window, cx);
                self.styles.adders.insert(adder.clone(), made);
            }
            // What's left to add.
            let (fields, set): (Vec<Field>, Map<String, Value>) = match &adder {
                Adder::RuleStyle(span, rule) => (form::style_fields().collect(), form::read_rule(&rule_value_of(&settings, span.as_deref(), rule)).style),
                Adder::Span(name) => (form::span_fields().collect(), form::span_values(&settings, name)),
            };
            let left: Vec<String> = fields.iter().filter(|f| !set.contains_key(f.key)).map(|f| f.label.to_string()).collect();
            if let Some(Made { control: Control::Choice { select, items }, .. }) = self.styles.adders.get_mut(&adder) {
                if *items != left {
                    *items = left.clone();
                    select.update(cx, |state, cx| state.set_items(left, window, cx));
                }
            }
        }
        // The description and example, unless they're being typed in.
        for (state, key) in [(self.styles.description.clone(), "description"), (self.styles.example.clone(), "example")] {
            if Focusable::focus_handle(state.read(cx), cx).is_focused(window) {
                continue;
            }
            let text = form::value(&settings, key).as_str().unwrap_or("").to_string();
            if state.read(cx).value().as_ref() != text {
                state.update(cx, |state, cx| state.set_value(text, window, cx));
            }
        }
    }

    /// The items a choice of `field` shows: an unset choice first, if it
    /// can be unset, and what it is now, if the list doesn't have it.
    fn choice_items(&self, field: &Field, now: &Value) -> Vec<String> {
        let mut items: Vec<String> = match (field.kind, field.choices) {
            (Kind::Switch, _) => vec!["on".into(), "off".into()],
            (_, Some(Choices::List(list))) => list.iter().map(|s| s.to_string()).collect(),
            (_, Some(Choices::Brushes)) => self.names.brushes.clone(),
            (_, Some(Choices::Glyphsets)) => self.names.glyphsets.clone(),
            _ => Vec::new(),
        };
        if let Some(now) = now.as_str().filter(|now| !items.iter().any(|i| i == now)) {
            items.insert(0, now.to_string());
        }
        if let Some(unset) = field.unset {
            items.insert(0, unset.to_string());
        }
        items
    }

    /// The choice that shows `v`.
    fn chosen(field: &Field, v: &Value) -> Option<String> {
        match v {
            Value::Null => field.unset.map(str::to_string),
            Value::Bool(b) if field.kind == Kind::Switch => Some(if *b { "on" } else { "off" }.into()),
            Value::Bool(false) => field.unset.map(str::to_string),
            Value::String(s) => Some(s.clone()),
            _ => None,
        }
    }

    fn make_control(&mut self, loc: &Loc, field: &Field, window: &mut Window, cx: &mut Context<Editor>) -> Made {
        let slider = |cx: &mut Context<Editor>| cx.new(|_| SliderState::new().min(field.min as f32).max(field.max as f32).step(field.step as f32));
        let number = |window: &mut Window, cx: &mut Context<Editor>| cx.new(|cx| InputState::new(window, cx).placeholder(if field.unset.is_some() { "–" } else { "" }));
        let on_slide = |loc: Loc, way: Option<usize>| {
            move |editor: &mut Editor, _: &Entity<SliderState>, event: &SliderEvent, window: &mut Window, cx: &mut Context<Editor>| {
                let (SliderEvent::Change(v) | SliderEvent::Release(v)) = event;
                editor.style_slid(&loc, way, v.start() as f64, window, cx);
            }
        };
        let on_type = |loc: Loc, way: Option<usize>| {
            move |editor: &mut Editor, _: &Entity<InputState>, event: &InputEvent, window: &mut Window, cx: &mut Context<Editor>| {
                if matches!(event, InputEvent::PressEnter { .. } | InputEvent::Blur) {
                    editor.style_typed(&loc, way, window, cx);
                }
            }
        };
        match field.kind {
            Kind::Range => {
                let (slider, input) = (slider(cx), number(window, cx));
                let subscriptions = vec![cx.subscribe_in(&slider, window, on_slide(loc.clone(), None)), cx.subscribe_in(&input, window, on_type(loc.clone(), None))];
                Made { control: Control::Range { slider, input }, _subscriptions: subscriptions }
            }
            Kind::Pair => {
                let sliders = [slider(cx), slider(cx)];
                let inputs = [number(window, cx), number(window, cx)];
                let mut subscriptions = Vec::new();
                for i in 0..2 {
                    subscriptions.push(cx.subscribe_in(&sliders[i], window, on_slide(loc.clone(), Some(i))));
                    subscriptions.push(cx.subscribe_in(&inputs[i], window, on_type(loc.clone(), Some(i))));
                }
                Made { control: Control::Pair { sliders, inputs }, _subscriptions: subscriptions }
            }
            Kind::Switch if field.unset.is_none() => Made { control: Control::Switch, _subscriptions: Vec::new() },
            Kind::Choice | Kind::Switch => {
                let select = cx.new(|cx| SelectState::new(Vec::<String>::new(), None, window, cx).searchable(matches!(field.choices, Some(Choices::Brushes | Choices::Glyphsets))));
                let loc = loc.clone();
                let subscription = cx.subscribe_in(&select, window, move |editor: &mut Editor, _, event: &SelectEvent<Vec<String>>, window, cx| {
                    if let SelectEvent::Confirm(Some(choice)) = event {
                        let choice = choice.clone();
                        editor.style_chose(&loc, &choice, window, cx);
                    }
                });
                Made { control: Control::Choice { select, items: Vec::new() }, _subscriptions: vec![subscription] }
            }
            Kind::Colour => {
                let picker = cx.new(|cx| ColorPickerState::new(window, cx));
                let input = cx.new(|cx| InputState::new(window, cx).placeholder("a colour: crimson, #2b1d12"));
                let (picked, typed) = (loc.clone(), loc.clone());
                let subscriptions = vec![
                    cx.subscribe_in(&picker, window, move |editor: &mut Editor, _, event: &ColorPickerEvent, window, cx| {
                        if let ColorPickerEvent::Change(Some(color)) = event {
                            editor.style_set(&picked, Some(json!(hex(*color))), window, cx);
                        }
                    }),
                    cx.subscribe_in(&input, window, move |editor: &mut Editor, _, event: &InputEvent, window, cx| {
                        if matches!(event, InputEvent::PressEnter { .. } | InputEvent::Blur) {
                            editor.style_colour_typed(&typed, window, cx);
                        }
                    }),
                ];
                Made { control: Control::Colour { picker, input }, _subscriptions: subscriptions }
            }
            // Rules are shown by their parts.
            Kind::Rule => Made { control: Control::Switch, _subscriptions: Vec::new() },
        }
    }

    fn make_adder(&mut self, adder: &Adder, window: &mut Window, cx: &mut Context<Editor>) -> Made {
        let select = cx.new(|cx| SelectState::new(Vec::<String>::new(), None, window, cx));
        let adder = adder.clone();
        let subscription = cx.subscribe_in(&select, window, move |editor: &mut Editor, _, event: &SelectEvent<Vec<String>>, window, cx| {
            if let SelectEvent::Confirm(Some(label)) = event {
                let label = label.clone();
                editor.style_add(&adder, &label, window, cx);
            }
        });
        Made { control: Control::Choice { select, items: Vec::new() }, _subscriptions: vec![subscription] }
    }

    /// Show `v` in the control of the setting at `loc`, unless it's being
    /// typed in.
    fn show_value(&mut self, loc: &Loc, field: &Field, v: &Value, window: &mut Window, cx: &mut Context<Editor>) {
        let set_text = |input: &Entity<InputState>, text: String, window: &mut Window, cx: &mut Context<Editor>| {
            if Focusable::focus_handle(input.read(cx), cx).is_focused(window) || input.read(cx).value().as_ref() == text {
                return;
            }
            input.update(cx, |state, cx| state.set_value(text, window, cx));
        };
        let items = matches!(field.kind, Kind::Choice | Kind::Switch).then(|| self.choice_items(field, v));
        let Some(made) = self.styles.controls.get_mut(loc) else { return };
        match &mut made.control {
            Control::Range { slider, input } => {
                let n = form::number_of(v);
                slider.update(cx, |state, cx| state.set_value(n.unwrap_or(field.min) as f32, window, cx));
                set_text(input, n.map(form::shown).unwrap_or_default(), window, cx);
            }
            Control::Pair { sliders, inputs } => {
                let pair = form::pair_of(v);
                for i in 0..2 {
                    sliders[i].update(cx, |state, cx| state.set_value(pair[i] as f32, window, cx));
                    set_text(&inputs[i], form::shown(pair[i]), window, cx);
                }
            }
            Control::Choice { select, items: shown } => {
                let items = items.unwrap_or_default();
                if *shown != items {
                    *shown = items.clone();
                    select.update(cx, |state, cx| state.set_items(items, window, cx));
                }
                if let Some(chosen) = Self::chosen(field, v) {
                    if select.read(cx).selected_value() != Some(&chosen) {
                        select.update(cx, |state, cx| state.set_selected_value(&chosen, window, cx));
                    }
                }
            }
            Control::Colour { picker, input } => {
                let text = v.as_str().unwrap_or("").to_string();
                if let Some(color) = hsla_of(&text) {
                    if picker.read(cx).value() != Some(color) {
                        picker.update(cx, |state, cx| state.set_value(color, window, cx));
                    }
                }
                set_text(input, text, window, cx);
            }
            Control::Switch => {}
        }
    }

    /// A button that opens style `name` in the style editor.
    pub(crate) fn edit_style_button(&self, id: &'static str, name: String, cx: &mut Context<Editor>) -> impl IntoElement + use<> {
        Button::new(id).label("Edit").small().outline().tooltip(format!("Edit the style {}", name)).on_click(cx.listener(move |this, _, _, cx| {
            this.left_tab = crate::objects::LeftTab::Styles;
            this.open_style(&name, cx);
        }))
    }

    /// The Styles tab.
    pub(crate) fn styles_panel(&self, cx: &mut Context<Editor>) -> impl IntoElement + use<> {
        let theme = cx.theme();
        let (active, hover, muted, warning) = (theme.list_active, theme.list_hover, theme.muted_foreground, theme.warning);
        let mut list = v_flex().id("styles").size_full().overflow_y_scroll().p_2().gap_0p5();
        list = list.child(
            h_flex()
                .px_1()
                .pb_1()
                .justify_between()
                .child(div().text_xs().text_color(muted).child("Text styles"))
                .child(Button::new("new-style").icon(IconName::Plus).ghost().xsmall().tooltip("New style").on_click(cx.listener(|this, _, window, cx| this.new_style(window, cx)))),
        );
        let used = uses(&self.model.pages);
        for (index, item) in self.styles.items.iter().enumerate() {
            let open = self.styles.open.as_deref() == Some(item.name.as_str());
            let origin = item.origin;
            let here = used.iter().filter(|n| **n == item.name).count();
            let from = match origin {
                Origin::Own => "journal",
                Origin::Library => "library",
                Origin::Copy => "journal's copy",
            };
            let about = if here > 0 { format!("{} · {} here", from, here) } else { from.to_string() };
            let title: AnyElement = match &self.styles.rename {
                Some((renaming, state, _)) if *renaming == item.name => Input::new(state).xsmall().into_any_element(),
                _ => h_flex()
                    .gap_1()
                    .min_w_0()
                    .child(div().truncate().text_sm().when(open, |d| d.font_weight(FontWeight::SEMIBOLD)).child(item.name.clone()))
                    .when(origin == Origin::Copy, |d| d.child(div().text_xs().text_color(warning).child("⚠")))
                    .into_any_element(),
            };
            let (open_name, rename_name, delete_name) = (item.name.clone(), item.name.clone(), item.name.clone());
            list = list.child(
                h_flex()
                    .id(("style-item", index))
                    .gap_1()
                    .px_1()
                    .py_0p5()
                    .rounded_md()
                    .when(open, move |d| d.bg(active))
                    .hover(move |s| s.bg(hover))
                    .child(v_flex().flex_1().min_w_0().child(title).child(div().text_xs().text_color(muted).truncate().child(about)))
                    .when(origin != Origin::Library, |row| {
                        let (icon, tip) = if origin == Origin::Copy {
                            (gpui_kit::assets::IconName::Undo2, "Use the library's: drop the journal's copy")
                        } else {
                            (gpui_kit::assets::IconName::Trash, "Delete it")
                        };
                        row.child(
                            Button::new(("style-delete", index))
                                .icon(icon)
                                .ghost()
                                .xsmall()
                                .tooltip(tip)
                                .on_click(cx.listener(move |this, _, window, cx| this.delete_style(&delete_name, window, cx))),
                        )
                    })
                    .on_click(cx.listener(move |this, event: &ClickEvent, window, cx| {
                        if event.click_count() >= 2 && origin != Origin::Library {
                            this.start_style_rename(&rename_name, window, cx);
                        } else {
                            this.open_style(&open_name, cx);
                        }
                    })),
            );
        }
        list
    }

    /// One setting's row: its label, and its control.
    fn setting_row(&self, loc: &Loc, field: &Field, settings: &Map<String, Value>, remove: Option<Loc>, cx: &mut Context<Editor>) -> AnyElement {
        let theme = cx.theme();
        let (muted, warning) = (theme.muted_foreground, theme.warning);
        let v = value_at(settings, loc).unwrap_or(Value::Null);
        // What's only of use with another setting set waits for it.
        let enabled = match (loc, field.needs) {
            (Loc::Top(_), Some(needs)) => !matches!(form::value(settings, needs), Value::Null | Value::Bool(false)) && form::value(settings, needs).as_f64() != Some(0.0),
            _ => true,
        };
        let id = format!("{:?}", loc);
        // An unset number says what it comes to under its label.
        let unset_note = field.unset.filter(|_| field.kind == Kind::Range && (v.is_null() || (field.unset_false && v == Value::Bool(false))));
        let label = v_flex()
            .id(SharedString::from(format!("label-{}", id)))
            .w(px(LABEL_WIDTH))
            .flex_none()
            .text_xs()
            .text_color(muted)
            .child(div().whitespace_normal().child(field.label))
            .children(unset_note.map(|note| div().italic().opacity(0.75).child(note)))
            .tooltip({
                let title = field.title;
                move |window, cx| gpui_kit::component::tooltip::Tooltip::new(title).build(window, cx)
            });
        let control: AnyElement = match self.styles.controls.get(loc).map(|m| &m.control) {
            Some(Control::Range { slider, input }) => {
                let unset = v.is_null() || (field.unset_false && v == Value::Bool(false));
                // What can be unset keeps room for its clear button.
                let clear = field.unset.map(|unset| {
                    let loc = loc.clone();
                    let back = if field.unset_false { json!(false) } else { Value::Null };
                    div().w(px(20.)).flex_none().when(!unset_now(&v, field), |d| {
                        d.child(
                            Button::new(SharedString::from(format!("clear-{}", id)))
                                .icon(IconName::Close)
                                .ghost()
                                .xsmall()
                                .tooltip(format!("Back to {}", unset))
                                .on_click(cx.listener(move |this, _, window, cx| this.style_set(&loc, Some(back.clone()), window, cx))),
                        )
                    })
                });
                h_flex()
                    .flex_1()
                    .min_w_0()
                    .gap_1()
                    .child(div().flex_1().min_w_0().when(unset, |d| d.opacity(0.4)).child(Slider::new(slider).disabled(!enabled)))
                    .child(div().w(px(52.)).flex_none().child(Input::new(input).xsmall().disabled(!enabled)))
                    .children(clear)
                    .into_any_element()
            }
            Some(Control::Pair { sliders, inputs }) => v_flex()
                .flex_1()
                .min_w_0()
                .gap_0p5()
                .children((0..2).map(|i| {
                    h_flex()
                        .gap_1()
                        .child(div().w(px(42.)).flex_none().text_xs().text_color(muted).whitespace_nowrap().child(["across", "down"][i]))
                        .child(div().flex_1().min_w_0().child(Slider::new(&sliders[i])))
                        .child(div().w(px(52.)).flex_none().child(Input::new(&inputs[i]).xsmall()))
                }))
                .into_any_element(),
            Some(Control::Choice { select, .. }) => div().flex_1().min_w_0().child(Select::new(select).xsmall().disabled(!enabled)).into_any_element(),
            Some(Control::Colour { picker, input }) => {
                if v.is_object() {
                    let loc = loc.clone();
                    let first = first_colour(&v).unwrap_or_else(|| "black".into());
                    h_flex()
                        .flex_1()
                        .gap_1()
                        .child(div().flex_1().text_xs().text_color(muted).child("A gradient, kept as it is"))
                        .child(Button::new(SharedString::from(format!("one-colour-{}", id))).label("One colour").xsmall().outline().on_click(cx.listener(move |this, _, window, cx| {
                            this.style_set(&loc, Some(json!(first.clone())), window, cx);
                        })))
                        .into_any_element()
                } else {
                    h_flex().flex_1().min_w_0().gap_1().child(ColorPicker::new(picker).xsmall()).child(div().flex_1().min_w_0().child(Input::new(input).xsmall())).into_any_element()
                }
            }
            Some(Control::Switch) | None => {
                let loc = loc.clone();
                let on = v.as_bool().unwrap_or(false);
                Checkbox::new(SharedString::from(format!("switch-{}", id)))
                    .checked(on)
                    .small()
                    .disabled(!enabled)
                    .on_click(cx.listener(move |this, checked: &bool, window, cx| this.style_set(&loc, Some(json!(*checked)), window, cx)))
                    .into_any_element()
            }
        };
        let remove = remove.map(|loc| {
            Button::new(SharedString::from(format!("remove-{}", id)))
                .icon(IconName::Close)
                .ghost()
                .xsmall()
                .tooltip(format!("Take {} off: as the text has it", field.label))
                .on_click(cx.listener(move |this, _, window, cx| this.style_set(&loc, None, window, cx)))
        });
        let _ = warning;
        h_flex().gap_2().min_h(px(26.)).child(label).child(control).children(remove).into_any_element()
    }

    /// The list of settings to add to `adder`'s.
    fn adder_row(&self, adder: &Adder, placeholder: &'static str) -> Option<AnyElement> {
        let Made { control: Control::Choice { select, items }, .. } = self.styles.adders.get(adder)? else { return None };
        if items.is_empty() {
            return None;
        }
        Some(div().child(Select::new(select).xsmall().placeholder(placeholder)).into_any_element())
    }

    /// The open style's editor, in the right panel.
    pub(crate) fn style_editor(&self, cx: &mut Context<Editor>) -> Option<AnyElement> {
        let name = self.styles.open.clone()?;
        let item = self.styles.item(&name)?.clone();
        let theme = cx.theme();
        let (muted, border, danger, foreground) = (theme.muted_foreground, theme.border, theme.danger, theme.foreground);
        let paper = hsla(40.0 / 360.0, 0.45, 0.95, 1.0);
        let origin_note = match item.origin {
            Origin::Own => "The journal's own.",
            Origin::Library => "The library's: journals share it. Changing it gives the journal its own copy, which stands in for it.",
            Origin::Copy => "The journal's copy of the library's, standing in for it.",
        };
        let header = h_flex()
            .justify_between()
            .gap_1()
            .child(
                v_flex()
                    .min_w_0()
                    .child(div().text_sm().font_weight(FontWeight::SEMIBOLD).truncate().child(name.clone()))
                    .child(div().text_xs().text_color(muted).whitespace_normal().child(origin_note)),
            )
            .child(
                h_flex()
                    .flex_none()
                    .child(Button::new("duplicate-style").icon(gpui_kit::assets::IconName::Copy).ghost().xsmall().tooltip("Duplicate it").on_click(cx.listener(|this, _, window, cx| this.duplicate_style(window, cx))))
                    .child(Button::new("close-style").icon(IconName::Close).ghost().xsmall().tooltip("Close it").on_click(cx.listener(|this, _, _, cx| {
                        this.styles.open = None;
                        this.styles.showing_editor = false;
                        cx.notify();
                    }))),
            );
        let mut editor = v_flex().id("style-editor").size_full().overflow_y_scroll().track_scroll(&self.styles.scroll).p_3().gap_2().child(header);
        if item.origin == Origin::Copy {
            let delete_name = name.clone();
            editor = editor.child(h_flex().child(Button::new("use-library-style").label("Use the library's").xsmall().outline().on_click(cx.listener(move |this, _, window, cx| this.delete_style(&delete_name, window, cx)))));
        }
        let settings = match &self.styles.settings {
            Ok(settings) => settings.clone(),
            Err(problem) => {
                let path = self.styles.showing.as_ref().map(|(p, _)| p.display().to_string()).unwrap_or_default();
                return Some(editor.child(div().text_xs().text_color(danger).whitespace_normal().child(format!("{} can't be edited here: {} ({})", name, problem, path))).into_any_element());
            }
        };
        // The preview.
        let preview_as = self.styles.preview_as;
        let modes = ButtonGroup::new("preview-as")
            .xsmall()
            .outline()
            .child(Button::new("preview-block").label("Block").selected(preview_as == PreviewAs::Block).tooltip("As write_block writes it: shows baseline wander, not what's only for typeset text"))
            .child(Button::new("preview-typeset").label("Typeset").selected(preview_as == PreviewAs::Typeset).tooltip("As a layout typesets it, as markdown: shows indent, paragraph gap, vertical align, fit, underline, strike and spans"))
            .on_click(cx.listener(|this, picked: &Vec<usize>, _, cx| {
                this.styles.preview_as = if picked.contains(&1) { PreviewAs::Typeset } else { PreviewAs::Block };
                this.request_style_preview(cx);
            }));
        let picture: AnyElement = match &self.styles.preview {
            Some(image) => {
                let size = image.size(0);
                let (w, h) = (size.width.0 as f32, size.height.0 as f32);
                let height = if w > 0.0 { PREVIEW_SHOWN * h / w } else { 40.0 };
                img(image.clone()).w_full().h(px(height)).object_fit(ObjectFit::Contain).when(self.styles.drawing, |d| d.opacity(0.6)).into_any_element()
            }
            None => div().h(px(60.)).flex().items_center().justify_center().text_xs().text_color(hsla(0.0, 0.0, 0.4, 1.0)).child(if self.styles.drawing { "Drawing…" } else { "Nothing drawn" }).into_any_element(),
        };
        editor = editor
            .child(h_flex().gap_2().child(modes).when(self.styles.drawing, |d| d.child(div().text_xs().text_color(muted).child("Drawing…"))))
            .child(div().rounded_md().bg(paper).p_1().child(picture))
            .children(self.styles.preview_error.clone().map(|e| div().text_xs().text_color(danger).whitespace_normal().child(e)));
        editor = editor.child(v_flex().gap_1().child(div().text_xs().text_color(muted).child("Description")).child(Textarea::new(&self.styles.description).xsmall()));
        // The settings, group by group.
        for group in form::GROUPS {
            let mut part = v_flex().gap_0p5().pt_1().border_t_1().border_color(border).child(div().text_xs().font_weight(FontWeight::SEMIBOLD).text_color(foreground).child(group.label));
            for field in group.fields {
                if field.kind == Kind::Rule {
                    part = part.child(self.rule_rows(field, None, &settings, cx));
                } else {
                    part = part.child(self.setting_row(&Loc::Top(field.key), field, &settings, None, cx));
                }
            }
            editor = editor.child(part);
        }
        editor = editor.child(self.spans_part(&settings, cx));
        editor = editor.child(v_flex().gap_1().pt_1().border_t_1().border_color(border).child(div().text_xs().text_color(muted).child("Preview text")).child(Textarea::new(&self.styles.example).xsmall()));
        Some(editor.into_any_element())
    }

    /// An underline's or strike's rows: how many lines, and while it has
    /// any, their kind, spacing and ink.
    /// `span`'s (none for the text's): taken off as a whole with the ×
    /// on its first row, for a span's.
    fn rule_rows(&self, field: &Field, span: Option<&str>, settings: &Map<String, Value>, cx: &mut Context<Editor>) -> AnyElement {
        let border = cx.theme().border;
        let rule = field.key;
        let span = span.map(str::to_string);
        let at = |part| Loc::Rule(span.clone(), rule, part);
        let count = Field { label: field.label, title: field.title, ..form::RULE_COUNT };
        let remove = span.clone().map(|span| Loc::Span(span, rule));
        let mut rows = v_flex().gap_0p5().child(self.setting_row(&at(RulePart::Count), &count, settings, remove, cx));
        let parts = form::read_rule(&rule_value_of(settings, span.as_deref(), rule));
        if parts.count > 0 {
            let mut under = v_flex().gap_0p5().ml_2().pl_2().border_l_2().border_color(border);
            if rule == "strike" {
                under = under.child(self.setting_row(&at(RulePart::Kind), &form::RULE_KIND, settings, None, cx));
            }
            under = under.child(self.setting_row(&at(RulePart::Spacing), &form::RULE_SPACING, settings, None, cx));
            for f in form::style_fields().filter(|f| parts.style.contains_key(f.key)) {
                let loc = at(RulePart::Style(f.key));
                under = under.child(self.setting_row(&loc, &f, settings, Some(loc.clone()), cx));
            }
            under = under.children(self.adder_row(&Adder::RuleStyle(span.clone(), rule), "Draw the lines differently…"));
            rows = rows.child(under);
        }
        rows.into_any_element()
    }

    /// The spans: each with its settings over the text's, and a way to add
    /// one.
    fn spans_part(&self, settings: &Map<String, Value>, cx: &mut Context<Editor>) -> AnyElement {
        let theme = cx.theme();
        let (muted, border, foreground, danger) = (theme.muted_foreground, theme.border, theme.foreground, theme.danger);
        let mut part = v_flex()
            .gap_1()
            .pt_1()
            .border_t_1()
            .border_color(border)
            .child(div().text_xs().font_weight(FontWeight::SEMIBOLD).text_color(foreground).child("Spans"))
            .child(div().text_xs().text_color(muted).whitespace_normal().child("How marked-up text changes where it's typeset: *text* is the span em, **text** strong, and [text]{name} any named here. Each setting is over the text's."));
        for (index, span) in self.span_names().unwrap_or_default().into_iter().enumerate() {
            let values = form::span_values(settings, &span);
            let remove = span.clone();
            let mut block = v_flex()
                .gap_0p5()
                .p_1()
                .rounded_md()
                .border_1()
                .border_color(border)
                .child(
                    h_flex()
                        .justify_between()
                        .child(div().text_xs().font_family("monospace").child(span.clone()))
                        .child(Button::new(("remove-span", index)).icon(IconName::Close).ghost().xsmall().tooltip(format!("Remove the span {}", span)).on_click(cx.listener(move |this, _, _, cx| this.remove_span(&remove, cx)))),
                );
            for f in form::span_fields().filter(|f| values.contains_key(f.key)) {
                if f.kind == Kind::Rule {
                    block = block.child(self.rule_rows(&f, Some(&span), settings, cx));
                } else {
                    let loc = Loc::Span(span.clone(), f.key);
                    block = block.child(self.setting_row(&loc, &f, settings, Some(loc.clone()), cx));
                }
            }
            block = block.children(self.adder_row(&Adder::Span(span.clone()), "Add a setting…"));
            part = part.child(block);
        }
        part = part.child(
            h_flex()
                .gap_1()
                .child(div().flex_1().child(Input::new(&self.styles.new_span).xsmall()))
                .child(Button::new("add-span").label("Add").xsmall().outline().on_click(cx.listener(|this, _, window, cx| this.add_span(window, cx)))),
        );
        part.children(self.styles.span_problem.clone().map(|p| div().text_xs().text_color(danger).child(p))).into_any_element()
    }
}

/// The setting a script names: `brush_size`, `underline.count`,
/// `underline.style.color`, `spans.em.color`, `spans.strong.underline.count`.
fn loc_named(name: &str) -> Option<Loc> {
    let parts: Vec<&str> = name.split('.').collect();
    let (span, rest) = match parts.as_slice() {
        ["spans", span, rest @ ..] if !rest.is_empty() => (Some(span.to_string()), rest),
        rest => (None, rest),
    };
    let rule_of = |name: &str| ["underline", "strike"].into_iter().find(|r| *r == name);
    match rest {
        [key] => match &span {
            Some(span) => Some(Loc::Span(span.clone(), form::span_fields().find(|f| f.key == *key)?.key)),
            None => form::ORDER.iter().find(|k| *k == key).map(|k| Loc::Top(k)),
        },
        [rule, part] => Some(Loc::Rule(span, rule_of(rule)?, match *part {
            "count" => RulePart::Count,
            "spacing" => RulePart::Spacing,
            "kind" => RulePart::Kind,
            _ => return None,
        })),
        [rule, "style", key] => Some(Loc::Rule(span, rule_of(rule)?, RulePart::Style(form::style_fields().find(|f| f.key == *key)?.key))),
        _ => None,
    }
}

impl Editor {
    /// A script's step for the Styles tab or the style editor.
    pub(crate) fn script_style(&mut self, what: &str, value: &str, window: &mut Window, cx: &mut Context<Editor>) -> Result<(), String> {
        match what {
            "open" => {
                self.styles.item(value).ok_or_else(|| format!("no style {}", value))?;
                self.open_style(value, cx);
            }
            "new" => self.new_style(window, cx),
            "duplicate" => self.duplicate_style(window, cx),
            "rename" => {
                if let Some((_, state, _)) = &self.styles.rename {
                    let value = value.to_string();
                    state.update(cx, |state, cx| state.set_value(value, window, cx));
                    self.finish_style_rename(window, cx);
                } else if let Some(old) = self.styles.open.clone() {
                    self.rename_style(&old, value, window, cx);
                }
            }
            "delete" => {
                let name = self.styles.open.clone().ok_or("no style open")?;
                self.delete_style(&name, window, cx);
            }
            "span" => {
                let value = value.to_string();
                self.styles.new_span.update(cx, |state, cx| state.set_value(value, window, cx));
                self.add_span(window, cx);
            }
            "preview" => {
                self.styles.preview_as = if value == "typeset" { PreviewAs::Typeset } else { PreviewAs::Block };
                self.request_style_preview(cx);
            }
            "close" => {
                self.styles.open = None;
                self.styles.showing_editor = false;
                cx.notify();
            }
            "inspector" => {
                self.styles.showing_editor = false;
                self.glyphs.showing_panel = false;
                cx.notify();
            }
            "scroll" => {
                let y: f32 = value.parse().map_err(|_| "style scroll Y")?;
                self.styles.scroll.set_offset(point(px(0.), px(-y)));
                cx.notify();
            }
            _ => {
                let (name, v) = value.split_once(' ').ok_or("style set WHERE VALUE")?;
                let loc = loc_named(name).ok_or_else(|| format!("no setting {}", name))?;
                let v = if v.trim() == "-" { None } else { Some(serde_json::from_str(v.trim()).map_err(|e| format!("{}: {}", v, e))?) };
                self.style_set(&loc, v, window, cx);
            }
        }
        Ok(())
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    // gpui_kit's glob brings gpui's test macro; the built-in one is meant.
    use std::prelude::v1::test;

    #[test]
    fn scripts_name_settings() {
        assert_eq!(loc_named("brush_size"), Some(Loc::Top("brush_size")));
        assert_eq!(loc_named("underline.style.color"), Some(Loc::Rule(None, "underline", RulePart::Style("color"))));
        assert_eq!(loc_named("spans.strong.underline.count"), Some(Loc::Rule(Some("strong".into()), "underline", RulePart::Count)));
        assert_eq!(loc_named("spans.em.glyph_scale"), Some(Loc::Span("em".into(), "glyph_scale")));
        assert_eq!(loc_named("nothing"), None);
    }

    #[test]
    fn settings_are_found_and_set_where_they_are() {
        let s = form::default_style();
        assert_eq!(value_at(&s, &Loc::Top("brush_size")), Some(json!(1.4)));
        let s = set_at(&s, &Loc::Rule(None, "underline", RulePart::Count), Some(json!(2)));
        assert_eq!(s["underline"], json!(2));
        let s = set_at(&s, &Loc::Rule(None, "underline", RulePart::Style("color")), Some(json!("red")));
        assert_eq!(s["underline"], json!({ "count": 2, "style": { "color": "red" } }));
        let s = set_at(&s, &Loc::Rule(None, "underline", RulePart::Style("color")), None);
        assert_eq!(s["underline"], json!(2));
        let s = set_at(&s, &Loc::Span("em".into(), "glyph_scale"), Some(json!(30)));
        assert_eq!(s["spans"], json!({ "em": { "type": { "glyph_scale": 30 } } }));
        // A span's underline is the span's type's.
        let s = set_at(&s, &Loc::Rule(Some("em".into()), "underline", RulePart::Count), Some(json!(2)));
        assert_eq!(s["spans"]["em"]["type"]["underline"], json!(2));
        assert_eq!(value_at(&s, &Loc::Rule(Some("em".into()), "underline", RulePart::Count)), Some(json!(2)));
        assert_eq!(value_at(&s, &Loc::Span("em".into(), "color")), None);
    }

    #[test]
    fn colours_go_both_ways() {
        assert_eq!(hex(hsla_of("#2b1d12").unwrap()), "#2b1d12");
        assert_eq!(hex(hsla_of("black").unwrap()), "#000000");
        assert_eq!(first_colour(&json!({ "colors": [[0.2, "red"], "blue"] })), Some("red".into()));
    }
}
