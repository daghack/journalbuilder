//! Illustrations placed on pages. The Illustrations tab lists every
//! illustration with what it draws; picking one takes up the illustration
//! tool (I), and a click on the page places it there, drawing from its
//! example if it has one. The inspector's section for a placed
//! illustration gives a field for each option, typed as its default is
//! (a number, a switch, text or a colour), a picker for each input a
//! journal's files can give (a style, symbol set, glyphset or layout by
//! name, or for text a content item or text of its own), and which of
//! its canvases it draws. An option that's a list shows a line for each
//! item saying what it holds, opened one at a time to set what's in it
//! (an item that's a map has a field for each setting), and items are
//! moved, copied, taken out and added; an option that's a map shows its
//! settings so.

use std::collections::BTreeMap;

use gpui_kit::component::button::{Button, ButtonVariants};
use gpui_kit::component::checkbox::Checkbox;
use gpui_kit::component::input::{Input, InputEvent, InputState, Textarea, TextareaState};
use gpui_kit::component::select::{Select, SelectEvent, SelectState};
use gpui_kit::component::{h_flex, v_flex, ActiveTheme, Disableable, IconName, Sizable};
use gpui_kit::prelude::*;
use gpui_kit::*;
use scribe::journal::rhaientries::{IllustrationObject, Object};
use serde_json::{json, Value};

use crate::app::Editor;
use crate::objects::{LeftTab, Tool};
use crate::option_tree::{self, shown};
use crate::worker::{IllustrationForm, PaletteItem, Request};

/// What an input picker offers for what isn't wired: its example's, its
/// own fallback, or nothing.
const FROM_EXAMPLE: &str = "(from its example)";
const ITS_OWN: &str = "(its own)";
const NOTHING: &str = "(nothing)";
/// What a text input's picker offers for text of its own.
const OWN_TEXT: &str = "(text of its own)";
/// The text a text input starts with.
const NEW_TEXT: &str = "lorem ipsum dolor sit amet";

/// The source type (as chain files name them) an input of type `kind`
/// can be given by name, if any.
fn source_type(kind: &str) -> Option<&'static str> {
    match kind {
        "TextStyle" => Some("style"),
        "SymbolSet" => Some("symbol_set"),
        "Glyphset" => Some("glyphset"),
        "Layout" => Some("layout"),
        "String" => Some("content"),
        _ => None,
    }
}

/// The name of the source `value` gives, if it's one.
fn source_name(value: &Value) -> Option<&str> {
    value.get("$source")?.get("name")?.as_str()
}

/// Colour `text` (`#rgb` or `#rrggbb`) as gpui takes it.
fn colour_of(text: &str) -> Option<Hsla> {
    let hex = text.strip_prefix('#')?;
    let full: String = match hex.len() {
        3 => hex.chars().flat_map(|c| [c, c]).collect(),
        6 => hex.to_string(),
        _ => return None,
    };
    u32::from_str_radix(&full, 16).ok().map(|v| rgb(v).into())
}

pub(crate) fn is_colour(text: &str) -> bool {
    crate::frames::colour_or_none(text).is_ok_and(|c| c.is_some())
}

/// An illustration dragged from the palette.
#[derive(Clone)]
pub struct DraggedIllustration {
    pub name: String,
}

/// What follows the pointer while one's dragged: its name.
struct DragChip(String);

impl Render for DragChip {
    fn render(&mut self, _: &mut Window, _: &mut Context<Self>) -> impl IntoElement {
        div().px_2().py_1().rounded_md().text_xs().bg(black().opacity(0.75)).text_color(white()).child(self.0.clone())
    }
}

/// A field of the inspector's form.
enum Field {
    Line(Entity<InputState>),
    Choice { select: Entity<SelectState<Vec<String>>>, items: Vec<String> },
    Body(Entity<TextareaState>),
}

struct Made {
    field: Field,
    _subscriptions: Vec<Subscription>,
}

/// What's done to an item of a list option, by its place.
#[derive(Clone, Debug)]
enum ItemOp {
    Up(usize),
    Down(usize),
    Copy(usize),
    Remove(usize),
    /// One added at the end: this, or a copy of the last (of the
    /// default's first, if there's none).
    Add(Option<Value>),
}

/// The Illustrations tab's state, and the inspector's form.
pub struct IllustrationPanel {
    /// Every illustration, described; none until it's been asked for.
    pub palette: Option<Result<Vec<PaletteItem>, String>>,
    palette_request: u64,
    palette_asked: bool,
    /// The illustration the tool places.
    pub picked: Option<String>,
    /// The selected illustration's form: the name and options it was
    /// asked for with, and what came back.
    form: Option<(String, Value, Result<IllustrationForm, String>)>,
    form_request: u64,
    form_asked: Option<(String, Value)>,
    /// The form's fields, by what they set: `option:NAME`, or a value in
    /// a list or map option, `option:NAME/PATH` (list places from 0 and
    /// map keys, '/' between); `setting:NAME/PATH`, a setting's name to
    /// add one to the map there; `input:NAME`, `text:NAME`, `canvas`.
    fields: BTreeMap<String, Made>,
    /// The list item open in the inspector: the illustration's id, the
    /// option, and its place in the list.
    open: Option<(String, String, usize)>,
    /// The illustration, and its form, the fields were last set from.
    showing: Option<(IllustrationObject, Option<IllustrationForm>)>,
    /// An illustration just placed, and the run that places it: it's
    /// shrunk to fit the page if that run finds it bigger.
    fitting: Option<(String, u64)>,
}

impl IllustrationPanel {
    pub fn new() -> IllustrationPanel {
        IllustrationPanel { palette: None, palette_request: 0, palette_asked: false, picked: None, form: None, form_request: 0, form_asked: None, fields: BTreeMap::new(), open: None, showing: None, fitting: None }
    }

    fn item(&self, name: &str) -> Option<&PaletteItem> {
        self.palette.as_ref()?.as_ref().ok()?.iter().find(|i| i.name == name)
    }

    /// The form of illustration `name`, as last described.
    fn form_of(&self, name: &str) -> Option<&IllustrationForm> {
        self.form.as_ref().filter(|(n, ..)| n == name).and_then(|(_, _, form)| form.as_ref().ok())
    }

    fn line(&self, key: &str) -> Option<&Entity<InputState>> {
        match self.fields.get(key).map(|m| &m.field) {
            Some(Field::Line(state)) => Some(state),
            _ => None,
        }
    }
}

impl Editor {
    /// The illustration selected, if one alone is.
    pub(crate) fn selected_illustration(&self) -> Option<&IllustrationObject> {
        let [id] = self.selection.as_slice() else { return None };
        let label = self.page_label()?;
        match self.model.object(&label, id)?.1 {
            Object::Illustration(illustration) => Some(illustration),
            _ => None,
        }
    }

    /// Change the selected illustration with `change`, as step `step`
    /// (joined to the last with the same `merge` key).
    fn edit_illustration(&mut self, step: &str, merge: Option<&str>, cx: &mut Context<Editor>, change: impl FnOnce(&mut IllustrationObject)) {
        let Some(id) = self.selected_illustration().map(|i| i.id.clone()) else { return };
        let Some(label) = self.page_label() else { return };
        self.change_page(&label, step, merge, cx, |page| {
            if let Some(Object::Illustration(illustration)) = page.layers.iter_mut().flat_map(|l| l.objects.iter_mut()).find(|o| o.id() == id) {
                change(illustration);
            }
        });
    }

    /// Files changed: illustrations are described again.
    pub(crate) fn illustration_files_changed(&mut self, everything: bool, files: &[String]) {
        if everything || files.iter().any(|f| f.starts_with("illustrations/") || f.starts_with("lib/")) {
            let panel = &mut self.illustrations;
            panel.palette_asked = false;
            panel.form_asked = None;
            panel.showing = None;
        }
    }

    pub(crate) fn on_palette(&mut self, request: u64, items: Result<Vec<PaletteItem>, String>, cx: &mut Context<Editor>) {
        if request == self.illustrations.palette_request {
            self.illustrations.palette = Some(items);
            cx.notify();
        }
    }

    pub(crate) fn on_described(&mut self, request: u64, name: String, options: Value, form: Result<IllustrationForm, String>, cx: &mut Context<Editor>) {
        if request == self.illustrations.form_request {
            self.illustrations.form = Some((name, options, form));
            cx.notify();
        }
    }

    // The tool.

    /// Pick illustration `name` to place, and take up the tool.
    pub(crate) fn pick_illustration(&mut self, name: &str, cx: &mut Context<Editor>) {
        self.illustrations.picked = Some(name.to_string());
        self.status_note = None;
        self.use_tool(Tool::Illustration, cx);
        cx.notify();
    }

    /// The illustration tool pressed at `at` (in the view): the one picked,
    /// placed with its middle there.
    pub(crate) fn illustration_tool_down(&mut self, at: [f32; 2], window: &mut Window, cx: &mut Context<Editor>) {
        window.focus(&self.page_focus, cx);
        if self.page_label().is_none() || self.model.broken.is_some() {
            return;
        }
        let Some(name) = self.illustrations.picked.clone() else {
            self.status_note = Some("Pick an illustration in the Illustrations tab to place it".to_string());
            self.left_tab = LeftTab::Illustrations;
            cx.notify();
            return;
        };
        let q = self.view.to_page(at);
        let round = |x: f32| (x * 100.0).round() / 100.0;
        let example = self.illustrations.item(&name).is_some_and(|i| i.example);
        let id = self.model.new_id("illustration");
        let object = Object::Illustration(IllustrationObject {
            id: id.clone(),
            hidden: false,
            locked: false,
            name,
            options: Default::default(),
            inputs: Default::default(),
            example,
            canvas: 0,
            at: Some([round(q[0]), round(q[1])]),
            scale: [1.0, 1.0],
            turn: 0.0,
            skew: 0.0,
        });
        self.status_note = None;
        self.put_merged(object, "Place Illustration", Some(&format!("place:{}", id)), cx);
        self.illustrations.fitting = Some((id, self.generation));
        cx.notify();
    }

    /// A run came back: an illustration just placed that's bigger than
    /// the page is shrunk to nine tenths of it, and kept on it, as part of
    /// placing it (one undo).
    pub(crate) fn fit_placed_illustration(&mut self, generation: u64, cx: &mut Context<Editor>) {
        let Some((id, placed)) = self.illustrations.fitting.clone() else { return };
        if generation < placed {
            return;
        }
        self.illustrations.fitting = None;
        let (Some(corners), Some([px, py, pw, ph]), Some(label)) = (self.reports.get(&id).and_then(|r| r.corners), self.extent(), self.page_label()) else { return };
        let xs = corners.map(|c| c[0]);
        let ys = corners.map(|c| c[1]);
        let low = [xs.iter().copied().fold(f32::MAX, f32::min), ys.iter().copied().fold(f32::MAX, f32::min)];
        let high = [xs.iter().copied().fold(f32::MIN, f32::max), ys.iter().copied().fold(f32::MIN, f32::max)];
        let [w, h] = [high[0] - low[0], high[1] - low[1]];
        if !(w > 0.0 && h > 0.0) || (w <= pw && h <= ph) {
            return;
        }
        let shrink = ((0.9 * pw / w).min(0.9 * ph / h) * 1000.0).floor() / 1000.0;
        let [half_w, half_h] = [w * shrink / 2.0, h * shrink / 2.0];
        let centre = [(low[0] + high[0]) / 2.0, (low[1] + high[1]) / 2.0];
        let kept = [centre[0].clamp(px + half_w, px + pw - half_w), centre[1].clamp(py + half_h, py + ph - half_h)];
        let round = |x: f32| (x * 100.0).round() / 100.0;
        let mut name = String::new();
        self.change_page(&label, "Place Illustration", Some(&format!("place:{}", id)), cx, |page| {
            if let Some(Object::Illustration(illustration)) = page.layers.iter_mut().flat_map(|l| l.objects.iter_mut()).find(|o| o.id() == id) {
                name = illustration.name.clone();
                illustration.scale = illustration.scale.map(|s| (s * shrink * 1000.0).round() / 1000.0);
                if let Some(at) = &mut illustration.at {
                    *at = [round(at[0] + kept[0] - centre[0]), round(at[1] + kept[1] - centre[1])];
                }
            }
        });
        self.status_note = Some(format!("{} placed at {}%, to fit the page", name, (shrink * 1000.0).round() / 10.0));
    }

    /// Illustration `name` dropped on the page from the palette: placed
    /// where it's let go. The tool in hand stays, so what's dropped can be
    /// moved straight away; the illustration tool would place another.
    pub(crate) fn drop_illustration(&mut self, name: String, window: &mut Window, cx: &mut Context<Editor>) {
        let at = self.view.in_view(window.mouse_position());
        self.illustrations.picked = Some(name);
        self.illustration_tool_down(at, window, cx);
    }

    /// The pointer over the page with the illustration tool: what a click
    /// would place, by it.
    pub(crate) fn illustration_tool_hover(&mut self, at: [f32; 2], cx: &mut Context<Editor>) {
        let [w, h] = self.view.size();
        let over = at[0] >= 0.0 && at[1] >= 0.0 && at[0] <= w && at[1] <= h;
        let cursor = if over { CursorStyle::Crosshair } else { CursorStyle::Arrow };
        let tip = over.then(|| self.illustrations.picked.clone().unwrap_or_else(|| "Pick an illustration in the Illustrations tab".to_string()));
        if cursor != self.cursor || tip.as_ref() != self.tip.as_ref().map(|t| &t.1) || tip.is_some() {
            self.cursor = cursor;
            self.tip = tip.map(|text| (at, text));
            cx.notify();
        }
    }

    // The form.

    /// Ask for what's to be shown, make the fields the selected
    /// illustration's form needs, and show its values in them when it's
    /// another or has changed (leaving the field being typed in alone).
    pub(crate) fn refresh_illustration_fields(&mut self, window: &mut Window, cx: &mut Context<Editor>) {
        let wants_palette = self.left_tab == LeftTab::Illustrations || self.tool == Tool::Illustration;
        if wants_palette && !self.illustrations.palette_asked {
            self.illustrations.palette_asked = true;
            self.illustrations.palette_request += 1;
            let _ = self.worker.try_send(Request::Palette { request: self.illustrations.palette_request });
        }
        let Some(object) = self.selected_illustration().cloned() else {
            self.illustrations.showing = None;
            return;
        };
        let asked = (object.name.clone(), Value::Object(object.options.clone()));
        if self.illustrations.form_asked.as_ref() != Some(&asked) {
            self.illustrations.form_request += 1;
            let _ = self.worker.try_send(Request::Describe { request: self.illustrations.form_request, name: asked.0.clone(), options: asked.1.clone() });
            self.illustrations.form_asked = Some(asked);
        }
        let Some(form) = self.illustrations.form_of(&object.name).cloned() else { return };
        // The fields its options and inputs need.
        for (key, default) in &form.defaults {
            if matches!(default, Value::Number(_) | Value::String(_)) {
                self.make_field(&format!("option:{}", key), window, cx);
            }
        }
        // The fields of the list item that's open, and of maps' settings.
        let open = self.open_item(&object.id);
        for (key, default) in &form.defaults {
            match object.options.get(key).unwrap_or(default) {
                Value::Array(items) => {
                    if let Some((_, i)) = open.as_ref().filter(|(option, _)| option == key) {
                        if let Some(item) = items.get(*i) {
                            self.make_tree_fields(key, &i.to_string(), item, window, cx);
                        }
                    }
                }
                map @ Value::Object(_) => self.make_tree_fields(key, "", map, window, cx),
                _ => {}
            }
        }
        for (name, kind) in &form.inputs {
            if source_type(kind).is_none() {
                continue;
            }
            self.make_field(&format!("input:{}", name), window, cx);
            let items = self.choices(&object, &form, name, kind);
            if let Some(Made { field: Field::Choice { select, items: had }, .. }) = self.illustrations.fields.get_mut(&format!("input:{}", name)) {
                if *had != items {
                    *had = items.clone();
                    select.update(cx, |state, cx| state.set_items(items, window, cx));
                    // Show its choice again.
                    self.illustrations.showing = None;
                }
            }
            if kind == "String" {
                self.make_field(&format!("text:{}", name), window, cx);
            }
        }
        self.make_field("canvas", window, cx);
        let showing = (object.clone(), Some(form.clone()));
        if self.illustrations.showing.as_ref() == Some(&showing) {
            return;
        }
        let other = self.illustrations.showing.as_ref().is_none_or(|(o, _)| o.id != object.id);
        let set_line = |state: &Entity<InputState>, value: String, window: &mut Window, cx: &mut Context<Editor>| {
            let focused = Focusable::focus_handle(state.read(cx), cx).is_focused(window);
            if (other || !focused) && state.read(cx).value().as_ref() != value {
                state.update(cx, |state, cx| state.set_value(value, window, cx));
            }
        };
        for (key, default) in &form.defaults {
            if let Some(state) = self.illustrations.line(&format!("option:{}", key)).cloned() {
                state.update(cx, |state, cx| state.set_placeholder(shown(default), window, cx));
                set_line(&state, object.options.get(key).map(shown).unwrap_or_default(), window, cx);
            }
        }
        // What's in lists and maps, as they stand.
        let nested: Vec<(String, Entity<InputState>)> = self
            .illustrations
            .fields
            .iter()
            .filter_map(|(key, made)| match &made.field {
                Field::Line(state) if key.starts_with("option:") && key.contains('/') => Some((key.clone(), state.clone())),
                _ => None,
            })
            .collect();
        for (key, state) in nested {
            let Some((option, path)) = key["option:".len()..].split_once('/') else { continue };
            let Some(default) = form.defaults.get(option) else { continue };
            let value = object.options.get(option).unwrap_or(default);
            if let Some(leaf @ (Value::Number(_) | Value::String(_))) = option_tree::at(value, &option_tree::steps(path)) {
                set_line(&state, shown(leaf), window, cx);
            }
        }
        for (name, kind) in &form.inputs {
            let Some(made) = self.illustrations.fields.get(&format!("input:{}", name)) else { continue };
            let Field::Choice { select, .. } = &made.field else { continue };
            let choice = match object.inputs.get(name) {
                Some(value) if source_name(value).is_some() => source_name(value).unwrap_or_default().to_string(),
                Some(Value::String(_)) if kind == "String" => OWN_TEXT.to_string(),
                _ => self.unwired(&object, &form, name).to_string(),
            };
            if select.read(cx).selected_value() != Some(&choice) {
                let select = select.clone();
                select.update(cx, |state, cx| state.set_selected_value(&choice, window, cx));
            }
            if let Some(Made { field: Field::Body(body), .. }) = self.illustrations.fields.get(&format!("text:{}", name)) {
                let text = object.inputs.get(name).and_then(Value::as_str).unwrap_or("").to_string();
                let focused = Focusable::focus_handle(body.read(cx), cx).is_focused(window);
                if (other || !focused) && body.read(cx).value().as_ref() != text {
                    let body = body.clone();
                    body.update(cx, |state, cx| state.set_value(text, window, cx));
                }
            }
        }
        if let Some(state) = self.illustrations.line("canvas").cloned() {
            set_line(&state, (object.canvas + 1).to_string(), window, cx);
        }
        self.illustrations.showing = Some(showing);
    }

    /// What isn't wired to input `name` draws with.
    fn unwired(&self, object: &IllustrationObject, form: &IllustrationForm, name: &str) -> &'static str {
        if object.example && form.example {
            FROM_EXAMPLE
        } else if form.fallbacks.iter().any(|f| f == name) {
            ITS_OWN
        } else {
            NOTHING
        }
    }

    /// What input `name`, of type `kind`, can be given.
    fn choices(&self, object: &IllustrationObject, form: &IllustrationForm, name: &str, kind: &str) -> Vec<String> {
        let mut items = vec![self.unwired(object, form, name).to_string()];
        let names = &self.names;
        match kind {
            "TextStyle" => items.extend(names.styles.iter().cloned()),
            "SymbolSet" => items.extend(names.symbol_sets.iter().cloned()),
            "Glyphset" => items.extend(names.glyphsets.iter().cloned()),
            "Layout" => items.extend(names.layouts.iter().cloned()),
            "String" => {
                items.push(OWN_TEXT.to_string());
                items.extend(names.content.iter().cloned());
            }
            _ => {}
        }
        items
    }

    /// Make field `key` of the form, if it isn't made yet.
    fn make_field(&mut self, key: &str, window: &mut Window, cx: &mut Context<Editor>) {
        if self.illustrations.fields.contains_key(key) {
            return;
        }
        let owned = key.to_string();
        let made = if let Some(name) = key.strip_prefix("input:") {
            let name = name.to_string();
            let select = cx.new(|cx| SelectState::new(Vec::<String>::new(), None, window, cx).searchable(true));
            let subscription = cx.subscribe_in(&select, window, move |editor: &mut Editor, _, event: &SelectEvent<Vec<String>>, _, cx| {
                if let SelectEvent::Confirm(Some(choice)) = event {
                    editor.input_chosen(&name, choice, cx);
                }
            });
            Made { field: Field::Choice { select, items: Vec::new() }, _subscriptions: vec![subscription] }
        } else if let Some(name) = key.strip_prefix("text:") {
            let name = name.to_string();
            let body = cx.new(|cx| {
                let mut state = TextareaState::new(window, cx);
                state.set_auto_grow(2, 8, cx);
                state
            });
            let subscription = cx.subscribe_in(&body, window, move |editor: &mut Editor, state, event: &InputEvent, _, cx| {
                if matches!(event, InputEvent::Change) {
                    let text = state.read(cx).value().to_string();
                    editor.input_typed(&name, text, cx);
                }
            });
            Made { field: Field::Body(body), _subscriptions: vec![subscription] }
        } else if key.starts_with("setting:") {
            let line = cx.new(|cx| InputState::new(window, cx).placeholder("Another setting, by name"));
            let subscription = cx.subscribe_in(&line, window, move |editor: &mut Editor, state, event: &InputEvent, window, cx| {
                if matches!(event, InputEvent::PressEnter { .. }) {
                    let name = state.read(cx).value().trim().to_string();
                    if editor.setting_named(&owned, &name, cx) {
                        state.update(cx, |state, cx| state.set_value("", window, cx));
                    }
                }
            });
            Made { field: Field::Line(line), _subscriptions: vec![subscription] }
        } else {
            let line = cx.new(|cx| InputState::new(window, cx));
            let subscription = cx.subscribe_in(&line, window, move |editor: &mut Editor, state, event: &InputEvent, _, cx| {
                if matches!(event, InputEvent::PressEnter { .. } | InputEvent::Blur) {
                    let text = state.read(cx).value().trim().to_string();
                    editor.illustration_field_entered(&owned, text, cx);
                }
            });
            Made { field: Field::Line(line), _subscriptions: vec![subscription] }
        };
        self.illustrations.fields.insert(key.to_string(), made);
    }

    /// A line of the form entered: an option's value, or the canvas.
    fn illustration_field_entered(&mut self, key: &str, text: String, cx: &mut Context<Editor>) {
        let Some(object) = self.selected_illustration().cloned() else { return };
        if key == "canvas" {
            match text.parse::<usize>() {
                Ok(n) if n >= 1 && n - 1 != object.canvas => self.edit_illustration("Change Canvas", None, cx, |i| i.canvas = n - 1),
                Ok(n) if n >= 1 => {}
                _ => self.illustrations.showing = None,
            }
            cx.notify();
            return;
        }
        let Some(option) = key.strip_prefix("option:").map(str::to_string) else { return };
        if let Some((option, path)) = option.split_once('/') {
            self.nested_entered(option, path, &text, cx);
            cx.notify();
            return;
        }
        let Some(default) = self.illustrations.form_of(&object.name).and_then(|f| f.defaults.get(&option)).cloned() else { return };
        let value = if text.is_empty() {
            Ok(None)
        } else {
            match &default {
                Value::Number(n) if n.is_i64() || n.is_u64() => text.parse::<i64>().map(|v| Some(json!(v))).map_err(|_| ()),
                Value::Number(_) => text.parse::<f64>().ok().filter(|v| v.is_finite()).map(|v| Some(json!(v))).ok_or(()),
                Value::String(d) if is_colour(d) => crate::frames::colour_or_none(&text).map(|c| c.map(Value::String)),
                Value::String(_) => Ok(Some(Value::String(text.clone()))),
                _ => Err(()),
            }
        };
        match value {
            Ok(value) => {
                let value = value.filter(|v| *v != default);
                if object.options.get(&option) != value.as_ref() {
                    self.edit_illustration("Change Option", None, cx, |i| match value {
                        Some(v) => {
                            i.options.insert(option, v);
                        }
                        None => {
                            i.options.shift_remove(&option);
                        }
                    });
                } else {
                    self.illustrations.showing = None;
                }
            }
            Err(()) => {
                self.status_note = Some(format!("'{}' isn't a value '{}' takes", text, option));
                self.illustrations.showing = None;
            }
        }
        cx.notify();
    }

    /// A switch of the form, for option `option`, set to `on`.
    fn option_switched(&mut self, option: String, on: bool, cx: &mut Context<Editor>) {
        let Some(object) = self.selected_illustration() else { return };
        let Some(default) = self.illustrations.form_of(&object.name).and_then(|f| f.defaults.get(&option)).cloned() else { return };
        let value = Some(json!(on)).filter(|v| *v != default);
        self.edit_illustration("Change Option", None, cx, |i| match value {
            Some(v) => {
                i.options.insert(option, v);
            }
            None => {
                i.options.shift_remove(&option);
            }
        });
    }

    // Lists and maps.

    /// The list item open in the inspector for illustration `id`: its
    /// option, and its place.
    fn open_item(&self, id: &str) -> Option<(String, usize)> {
        self.illustrations.open.as_ref().filter(|(o, ..)| o == id).map(|(_, option, i)| (option.clone(), *i))
    }

    /// Make the fields for what `value`, at `path` in option `option`,
    /// holds: one for each number or text in it, and for a map, one to
    /// give it a setting by name.
    fn make_tree_fields(&mut self, option: &str, path: &str, value: &Value, window: &mut Window, cx: &mut Context<Editor>) {
        let mut leaves: Vec<(String, &Value)> = Vec::new();
        match value {
            Value::Object(map) => {
                leaves.extend(map.iter().map(|(k, v)| (option_tree::join(path, k), v)));
                self.make_field(&format!("setting:{}/{}", option, path), window, cx);
            }
            _ => leaves.push((path.to_string(), value)),
        }
        for (path, value) in leaves {
            match value {
                Value::Number(_) | Value::String(_) => self.make_field(&format!("option:{}/{}", option, path), window, cx),
                Value::Array(items) if option_tree::is_fielded(value) => {
                    for j in 0..items.len() {
                        self.make_field(&format!("option:{}/{}", option, option_tree::join(&path, &j.to_string())), window, cx);
                    }
                }
                _ => {}
            }
        }
    }

    /// Option `option` of the selected illustration: its default, and
    /// what it is now (its default if it isn't set).
    fn option_now(&self, option: &str) -> Option<(Value, Value)> {
        let object = self.selected_illustration()?;
        let default = self.illustrations.form_of(&object.name)?.defaults.get(option)?.clone();
        let now = object.options.get(option).cloned().unwrap_or_else(|| default.clone());
        Some((default, now))
    }

    /// What option `option` of the selected illustration is now, changed
    /// with `change` as step `step`: set, or dropped again when that
    /// leaves it its default.
    fn change_option(&mut self, option: &str, step: &str, cx: &mut Context<Editor>, change: impl FnOnce(&mut Value)) {
        let Some((default, mut value)) = self.option_now(option) else { return };
        let before = value.clone();
        change(&mut value);
        self.illustrations.showing = None;
        if value == before {
            return;
        }
        let option = option.to_string();
        self.edit_illustration(step, None, cx, move |i| {
            if value == default {
                i.options.shift_remove(&option);
            } else {
                i.options.insert(option, value);
            }
        });
    }

    /// Text entered into the field of the value at `path` in option
    /// `option`: that value, as what was there is (a number, a colour,
    /// text).
    fn nested_entered(&mut self, option: &str, path: &str, text: &str, cx: &mut Context<Editor>) {
        let Some((_, now)) = self.option_now(option) else { return };
        let steps = option_tree::steps(path);
        let Some(was) = option_tree::at(&now, &steps).cloned() else { return };
        match option_tree::typed(text.trim(), &was) {
            Some(value) => self.change_option(option, "Change Option", cx, |v| {
                if let Some(slot) = option_tree::at_mut(v, &steps) {
                    *slot = value;
                }
            }),
            None => {
                let name = steps.iter().rev().find(|s| s.parse::<usize>().is_err()).copied().unwrap_or(option);
                self.status_note = Some(format!("'{}' isn't a value {} takes", text.trim(), name));
                self.illustrations.showing = None;
            }
        }
    }

    /// The switch at `path` in option `option` set to `on`.
    fn nested_switched(&mut self, option: &str, path: &str, on: bool, cx: &mut Context<Editor>) {
        let steps = option_tree::steps(path);
        self.change_option(option, "Change Option", cx, |v| {
            if let Some(slot) = option_tree::at_mut(v, &steps) {
                *slot = json!(on);
            }
        });
    }

    /// Item `index` of list option `option` opened, or closed if it's
    /// open.
    fn toggle_item(&mut self, option: &str, index: usize, cx: &mut Context<Editor>) {
        let Some(id) = self.selected_illustration().map(|i| i.id.clone()) else { return };
        let open = Some((id, option.to_string(), index));
        self.illustrations.open = if self.illustrations.open == open { None } else { open };
        self.illustrations.showing = None;
        cx.notify();
    }

    /// An item of list option `option` moved, copied, taken out or added;
    /// what's left open is the item moved, the copy, or what's added.
    fn list_item(&mut self, option: &str, op: ItemOp, cx: &mut Context<Editor>) {
        let Some(id) = self.selected_illustration().map(|i| i.id.clone()) else { return };
        let Some((default, _)) = self.option_now(option) else { return };
        let first = default.as_array().and_then(|d| d.first()).cloned();
        let step = match op {
            ItemOp::Up(_) | ItemOp::Down(_) => "Move Item",
            ItemOp::Copy(_) => "Copy Item",
            ItemOp::Remove(_) => "Take Out Item",
            ItemOp::Add(_) => "Add Item",
        };
        let mut opened = None;
        self.change_option(option, step, cx, |value| {
            let Value::Array(items) = value else { return };
            match op {
                ItemOp::Up(i) if i > 0 && i < items.len() => {
                    items.swap(i, i - 1);
                    opened = Some(i - 1);
                }
                ItemOp::Down(i) if i + 1 < items.len() => {
                    items.swap(i, i + 1);
                    opened = Some(i + 1);
                }
                ItemOp::Copy(i) if i < items.len() => {
                    items.insert(i + 1, items[i].clone());
                    opened = Some(i + 1);
                }
                ItemOp::Remove(i) if i < items.len() => {
                    items.remove(i);
                }
                ItemOp::Add(shape) => {
                    if let Some(item) = shape.or_else(|| items.last().cloned()).or(first) {
                        items.push(item);
                        opened = Some(items.len() - 1);
                    }
                }
                _ => {}
            }
        });
        self.illustrations.open = opened.map(|i| (id, option.to_string(), i));
        cx.notify();
    }

    /// The settings the map at `path` in option `option` can be given:
    /// those the other maps of its list have, or the default's (of a map
    /// option, the default map's), each with the value the first gives it.
    fn settings_to_add(&self, option: &str, path: &str) -> Vec<(String, Value)> {
        let Some((default, now)) = self.option_now(option) else { return Vec::new() };
        let steps = option_tree::steps(path);
        let Some(item) = option_tree::at(&now, &steps) else { return Vec::new() };
        let mut others: Vec<&Value> = Vec::new();
        match steps.split_last() {
            None => others.push(&default),
            Some((_, list)) => {
                if let Some(Value::Array(items)) = option_tree::at(&now, list) {
                    others.extend(items);
                }
                if let Some(Value::Array(items)) = option_tree::at(&default, list) {
                    others.extend(items);
                }
            }
        }
        option_tree::missing_settings(item, others)
    }

    /// Setting `key` given to the map at `path` in option `option`, as
    /// `value`.
    fn add_setting(&mut self, option: &str, path: &str, key: &str, value: Value, cx: &mut Context<Editor>) {
        let steps = option_tree::steps(path);
        let key = key.to_string();
        self.change_option(option, "Add Setting", cx, |v| {
            if let Some(Value::Object(map)) = option_tree::at_mut(v, &steps) {
                map.entry(key).or_insert(value);
            }
        });
    }

    /// Setting `key` taken out of the map at `path` in option `option`.
    fn remove_setting(&mut self, option: &str, path: &str, key: &str, cx: &mut Context<Editor>) {
        let steps = option_tree::steps(path);
        self.change_option(option, "Take Out Setting", cx, |v| {
            if let Some(Value::Object(map)) = option_tree::at_mut(v, &steps) {
                map.shift_remove(key);
            }
        });
    }

    /// A setting named `name` given to the map at `path` in option
    /// `option`: as another map of its list has it, or 0.
    fn add_named_setting(&mut self, option: &str, path: &str, name: &str, cx: &mut Context<Editor>) -> Result<(), String> {
        if !option_tree::is_setting_name(name) {
            return Err(format!("'{}' can't name a setting: letters, digits and _, not starting with a digit", name));
        }
        let Some((_, now)) = self.option_now(option) else { return Err("no illustration is selected".to_string()) };
        match option_tree::at(&now, &option_tree::steps(path)) {
            Some(Value::Object(map)) if map.contains_key(name) => return Err(format!("it has {} already", name)),
            Some(Value::Object(_)) => {}
            _ => return Err(format!("{} has no settings", if path.is_empty() { option } else { path })),
        }
        let value = self.settings_to_add(option, path).into_iter().find(|(k, _)| k == name).map_or(json!(0), |(_, v)| v);
        self.add_setting(option, path, name, value, cx);
        Ok(())
    }

    /// The name typed into field `field` (`setting:OPTION/PATH`) entered:
    /// a setting of that name given to the map there. Whether it was.
    fn setting_named(&mut self, field: &str, name: &str, cx: &mut Context<Editor>) -> bool {
        let Some((option, path)) = field.strip_prefix("setting:").and_then(|f| f.split_once('/')) else { return false };
        if name.is_empty() {
            return false;
        }
        let (option, path) = (option.to_string(), path.to_string());
        match self.add_named_setting(&option, &path, name, cx) {
            Ok(()) => true,
            Err(err) => {
                self.status_note = Some(err);
                cx.notify();
                false
            }
        }
    }

    /// Option `option` set back to its default.
    fn reset_option(&mut self, option: &str, cx: &mut Context<Editor>) {
        let option = option.to_string();
        self.illustrations.open = None;
        self.illustrations.showing = None;
        self.edit_illustration("Reset Option", None, cx, |i| {
            i.options.shift_remove(&option);
        });
    }

    /// Input `name` given `choice`: what isn't wired draws with, text of
    /// its own, or a source by name.
    fn input_chosen(&mut self, name: &str, choice: &str, cx: &mut Context<Editor>) {
        let Some(object) = self.selected_illustration().cloned() else { return };
        let Some(form) = self.illustrations.form_of(&object.name).cloned() else { return };
        let Some(kind) = form.inputs.iter().find(|(n, _)| n == name).map(|(_, k)| k.clone()) else { return };
        let value = match choice {
            FROM_EXAMPLE | ITS_OWN | NOTHING => None,
            OWN_TEXT => Some(Value::String(object.inputs.get(name).and_then(Value::as_str).unwrap_or(NEW_TEXT).to_string())),
            source => Some(json!({ "$source": { "type": source_type(&kind).unwrap_or("content"), "name": source } })),
        };
        if object.inputs.get(name) == value.as_ref() {
            return;
        }
        let name = name.to_string();
        self.edit_illustration("Wire Input", None, cx, |i| match value {
            Some(v) => {
                i.inputs.insert(name, v);
            }
            None => {
                i.inputs.remove(&name);
            }
        });
    }

    /// Text typed for input `name`, its own text.
    fn input_typed(&mut self, name: &str, text: String, cx: &mut Context<Editor>) {
        let Some(object) = self.selected_illustration().cloned() else { return };
        let own = matches!(object.inputs.get(name), Some(Value::String(_)));
        if !own || object.inputs.get(name).and_then(Value::as_str) == Some(text.as_str()) || self.illustrations.showing.as_ref().is_none_or(|(o, _)| o.id != object.id) {
            return;
        }
        let merge = format!("illustration-text-{}-{}", object.id, name);
        let name = name.to_string();
        self.edit_illustration("Typing", Some(&merge), cx, |i| {
            i.inputs.insert(name, Value::String(text));
        });
    }

    // The views.

    /// The Illustrations tab: every illustration, to pick one to place.
    pub(crate) fn illustrations_panel(&self, cx: &mut Context<Editor>) -> impl IntoElement + use<> {
        let theme = cx.theme();
        let (muted, active, hover, danger) = (theme.muted_foreground, theme.list_active, theme.list_hover, theme.danger);
        let mut list = v_flex().id("illustration-list").flex_1().min_h_0().overflow_y_scroll();
        match &self.illustrations.palette {
            None => list = list.child(div().p_3().text_xs().text_color(muted).child("Reading the illustrations…")),
            Some(Err(err)) => list = list.child(div().p_3().text_xs().text_color(danger).child(err.clone())),
            Some(Ok(items)) => {
                for (i, item) in items.iter().enumerate() {
                    let picked = self.illustrations.picked.as_deref() == Some(item.name.as_str());
                    let name = item.name.clone();
                    let about = match &item.problem {
                        Some(problem) => div().text_xs().text_color(danger).line_clamp(3).text_ellipsis().child(problem.clone()),
                        None => div().text_xs().text_color(muted).line_clamp(3).text_ellipsis().child(item.description.clone()),
                    };
                    list = list.child(
                        v_flex()
                            .id(("illustration", i))
                            .px_3()
                            .py_1p5()
                            .gap_0p5()
                            .when(picked, move |d| d.bg(active))
                            .hover(move |s| s.bg(hover))
                            .child(div().text_sm().child(item.name.clone()))
                            .child(about)
                            .on_drag(DraggedIllustration { name: name.clone() }, |dragged, _, _, cx| cx.new(|_| DragChip(dragged.name.clone())))
                            .on_click(cx.listener(move |this, _, _, cx| this.pick_illustration(&name, cx))),
                    );
                }
            }
        }
        v_flex()
            .size_full()
            .child(div().px_3().py_2().text_xs().text_color(muted).child("Pick one and click the page, or drag one onto it, to place it. Its options and inputs are in the inspector."))
            .child(list)
    }

    /// The inspector's section for an illustration: its options, inputs
    /// and canvas.
    pub(crate) fn illustration_section(&self, cx: &mut Context<Editor>) -> Option<AnyElement> {
        let object = self.selected_illustration()?;
        let theme = cx.theme();
        let (muted, border, danger) = (theme.muted_foreground, theme.border, theme.danger);
        let label = |text: &'static str| div().text_xs().text_color(muted).child(text);
        let name_of = |text: String| div().w(px(96.)).flex_none().text_xs().text_color(muted).truncate().child(text);
        let mut section = v_flex().gap_2().pt_2().border_t_1().border_color(border);
        let form = match self.illustrations.form.as_ref().filter(|(n, ..)| *n == object.name) {
            None => return Some(section.child(label("Reading its options…")).into_any_element()),
            Some((_, _, Err(err))) => return Some(section.child(div().text_xs().text_color(danger).child(err.clone())).into_any_element()),
            Some((_, _, Ok(form))) => form,
        };
        if !form.description.is_empty() {
            section = section.child(div().text_xs().text_color(muted).line_clamp(4).text_ellipsis().child(form.description.clone()));
        }
        if !form.defaults.is_empty() {
            section = section.child(label("Options"));
            for (i, (key, default)) in form.defaults.iter().enumerate() {
                if matches!(default, Value::Array(_) | Value::Object(_)) {
                    section = section.child(self.option_tree(key, default, object, cx));
                    continue;
                }
                let row = h_flex().gap_2().child(name_of(key.clone()));
                let row = match default {
                    Value::Bool(d) => {
                        let on = object.options.get(key).and_then(Value::as_bool).unwrap_or(*d);
                        let option = key.clone();
                        row.child(Checkbox::new(("option-switch", i)).checked(on).small().on_click(cx.listener(move |this, checked: &bool, _, cx| this.option_switched(option.clone(), *checked, cx))))
                    }
                    Value::Number(_) | Value::String(_) => match self.illustrations.line(&format!("option:{}", key)) {
                        Some(state) => {
                            // A colour's swatch, as it's set.
                            let set = object.options.get(key).and_then(Value::as_str).or(default.as_str());
                            let swatch = set.and_then(colour_of).map(|c| div().size(px(12.)).flex_none().rounded_sm().border_1().border_color(border).bg(c));
                            row.child(div().flex_1().child(Input::new(state).small().when_some(swatch, |input, swatch| input.prefix(swatch))))
                        }
                        None => row,
                    },
                    other => row.child(div().flex_1().text_xs().text_color(muted).truncate().child(option_tree::summary(object.options.get(key).unwrap_or(other)))),
                };
                section = section.child(row);
            }
        }
        if !form.inputs.is_empty() {
            section = section.child(label("Inputs"));
            for (name, kind) in &form.inputs {
                let mut row = v_flex().gap_1();
                let head = h_flex().gap_2().child(name_of(name.clone()));
                match self.illustrations.fields.get(&format!("input:{}", name)).map(|m| &m.field) {
                    Some(Field::Choice { select, .. }) => row = row.child(head.child(div().flex_1().min_w_0().child(Select::new(select).small()))),
                    _ => {
                        let from = self.unwired(object, form, name);
                        let note = match from {
                            FROM_EXAMPLE => "from its example",
                            ITS_OWN => "its own",
                            _ => "nothing: a script wires it",
                        };
                        row = row.child(head.child(div().flex_1().text_xs().text_color(muted).truncate().child(format!("{} · {}", kind, note))));
                    }
                }
                if matches!(object.inputs.get(name), Some(Value::String(_))) {
                    if let Some(Made { field: Field::Body(body), .. }) = self.illustrations.fields.get(&format!("text:{}", name)) {
                        row = row.child(Textarea::new(body).small());
                    }
                }
                section = section.child(row);
            }
        }
        if form.example {
            let on = object.example;
            section = section.child(
                Checkbox::new("illustration-example")
                    .label("Draw what isn't wired from its example")
                    .checked(on)
                    .small()
                    .on_click(cx.listener(move |this, checked: &bool, _, cx| {
                        let checked = *checked;
                        this.edit_illustration(if checked { "Use Example" } else { "Don't Use Example" }, None, cx, |i| i.example = checked);
                    })),
            );
        }
        if let Some(state) = self.illustrations.line("canvas") {
            section = section.child(h_flex().gap_2().child(name_of("canvas".to_string())).child(div().w(px(64.)).child(Input::new(state).small())).child(label("of what it draws")));
        }
        Some(section.into_any_element())
    }

    /// A list or map option, as what it holds: a list's items a line each,
    /// opened one at a time to set what's in them, and a map's settings.
    fn option_tree(&self, key: &str, default: &Value, object: &IllustrationObject, cx: &mut Context<Editor>) -> AnyElement {
        let theme = cx.theme();
        let (muted, active, hover) = (theme.muted_foreground, theme.list_active, theme.list_hover);
        let value = object.options.get(key).unwrap_or(default);
        let id = |what: &str| ElementId::Name(format!("option-{}-{}", what, key).into());
        let count = match value {
            Value::Array(items) => format!("{} item{}", items.len(), if items.len() == 1 { "" } else { "s" }),
            _ => String::new(),
        };
        let reset = object.options.contains_key(key).then(|| {
            let option = key.to_string();
            Button::new(id("reset"))
                .icon(gpui_kit::assets::IconName::Undo2)
                .ghost()
                .xsmall()
                .tooltip("Set it back to the illustration's own")
                .on_click(cx.listener(move |this, _, _, cx| this.reset_option(&option, cx)))
        });
        let head = h_flex().gap_2().child(div().flex_1().min_w_0().text_xs().text_color(muted).truncate().child(key.to_string())).child(div().text_xs().text_color(muted).child(count)).children(reset);
        let mut block = v_flex().gap_0p5().child(head);
        match value {
            Value::Array(items) => {
                let open = self.open_item(&object.id).filter(|(o, _)| o == key).map(|(_, i)| i);
                for (i, item) in items.iter().enumerate() {
                    let is_open = open == Some(i);
                    let option = key.to_string();
                    block = block.child(
                        h_flex()
                            .id(ElementId::Name(format!("option-item-{}-{}", key, i).into()))
                            .gap_1()
                            .px_1()
                            .rounded_sm()
                            .cursor_pointer()
                            .when(is_open, move |row| row.bg(active))
                            .hover(move |s| s.bg(hover))
                            .child(div().w(px(10.)).flex_none().text_xs().text_color(muted).child(if is_open { "▾" } else { "▸" }))
                            .child(div().w(px(14.)).flex_none().text_xs().text_color(muted).child((i + 1).to_string()))
                            .child(div().flex_1().min_w_0().text_xs().truncate().child(option_tree::summary(item)))
                            .on_click(cx.listener(move |this, _, _, cx| this.toggle_item(&option, i, cx))),
                    );
                    if is_open {
                        block = block.child(self.item_body(key, i, items.len(), item, cx));
                    }
                }
                let option = key.to_string();
                let add = if !items.is_empty() || default.as_array().is_some_and(|d| !d.is_empty()) {
                    h_flex().child(Button::new(id("add")).label("+ Add").ghost().xsmall().tooltip("Add one like the last").on_click(cx.listener(move |this, _, _, cx| this.list_item(&option, ItemOp::Add(None), cx))))
                } else {
                    // Nothing to copy: what kind of thing to add.
                    h_flex().gap_1().children(option_tree::shapes().into_iter().enumerate().map(|(j, (name, shape))| {
                        let option = option.clone();
                        Button::new(ElementId::Name(format!("option-add-{}-{}", key, j).into()))
                            .label(format!("+ {}", name))
                            .ghost()
                            .xsmall()
                            .on_click(cx.listener(move |this, _, _, cx| this.list_item(&option, ItemOp::Add(Some(shape.clone())), cx)))
                    }))
                };
                block = block.child(add);
            }
            Value::Object(map) => block = block.child(self.settings_view(key, "", map, cx)),
            _ => {}
        }
        block.into_any_element()
    }

    /// Item `index` of list option `key`, of `count`, opened: buttons to
    /// move, copy and take it out, and what's in it.
    fn item_body(&self, key: &str, index: usize, count: usize, item: &Value, cx: &mut Context<Editor>) -> Div {
        let border = cx.theme().border;
        let id = |what: &str| ElementId::Name(format!("item-{}-{}", what, key).into());
        let (up, down, copy, remove) = (key.to_string(), key.to_string(), key.to_string(), key.to_string());
        let ops = h_flex()
            .gap_0p5()
            .child(Button::new(id("up")).icon(IconName::ChevronUp).ghost().xsmall().disabled(index == 0).tooltip("Move it up").on_click(cx.listener(move |this, _, _, cx| this.list_item(&up, ItemOp::Up(index), cx))))
            .child(Button::new(id("down")).icon(IconName::ChevronDown).ghost().xsmall().disabled(index + 1 >= count).tooltip("Move it down").on_click(cx.listener(move |this, _, _, cx| this.list_item(&down, ItemOp::Down(index), cx))))
            .child(Button::new(id("copy")).icon(gpui_kit::assets::IconName::Copy).ghost().xsmall().tooltip("Copy it").on_click(cx.listener(move |this, _, _, cx| this.list_item(&copy, ItemOp::Copy(index), cx))))
            .child(Button::new(id("remove")).icon(gpui_kit::assets::IconName::Trash).ghost().xsmall().tooltip("Take it out").on_click(cx.listener(move |this, _, _, cx| this.list_item(&remove, ItemOp::Remove(index), cx))));
        let path = index.to_string();
        let what = match item {
            Value::Object(map) => self.settings_view(key, &path, map, cx).into_any_element(),
            other => self.tree_value(key, &path, other, cx),
        };
        v_flex().gap_1().ml_3().pl_2().py_1().border_l_1().border_color(border).child(ops).child(what)
    }

    /// The settings of the map at `path` in option `key`: a row each, to
    /// set it or take it out, then what it can be given, by a button each
    /// (what its list's other maps have) or by name.
    fn settings_view(&self, key: &str, path: &str, map: &serde_json::Map<String, Value>, cx: &mut Context<Editor>) -> Div {
        let muted = cx.theme().muted_foreground;
        let mut view = v_flex().gap_1();
        if map.is_empty() {
            view = view.child(div().text_xs().text_color(muted).child("nothing set"));
        }
        for (name, value) in map {
            let at = option_tree::join(path, name);
            let (option, from, setting) = (key.to_string(), path.to_string(), name.clone());
            view = view.child(
                h_flex()
                    .gap_1()
                    .child(div().w(px(64.)).flex_none().text_xs().text_color(muted).truncate().child(name.clone()))
                    .child(div().flex_1().min_w_0().child(self.tree_value(key, &at, value, cx)))
                    .child(
                        Button::new(ElementId::Name(format!("setting-remove-{}/{}", key, at).into()))
                            .icon(IconName::Close)
                            .ghost()
                            .xsmall()
                            .tooltip(format!("Take out {}", name))
                            .on_click(cx.listener(move |this, _, _, cx| this.remove_setting(&option, &from, &setting, cx))),
                    ),
            );
        }
        let missing = self.settings_to_add(key, path);
        if !missing.is_empty() {
            view = view.child(h_flex().flex_wrap().gap_1().children(missing.into_iter().map(|(name, value)| {
                let (option, at) = (key.to_string(), path.to_string());
                Button::new(ElementId::Name(format!("setting-add-{}/{}/{}", key, path, name).into()))
                    .label(format!("+ {}", name))
                    .ghost()
                    .xsmall()
                    .tooltip(format!("Give it {}: {}", name, option_tree::summary(&value)))
                    .on_click(cx.listener(move |this, _, _, cx| this.add_setting(&option, &at, &name, value.clone(), cx)))
            })));
        }
        if let Some(state) = self.illustrations.line(&format!("setting:{}/{}", key, path)) {
            view = view.child(Input::new(state).small());
        }
        view
    }

    /// The value at `path` in option `key`, to set: a field for a number or
    /// text (a colour with its swatch), a switch, a field each for a short
    /// list, or else a line saying what it holds.
    fn tree_value(&self, key: &str, path: &str, value: &Value, cx: &mut Context<Editor>) -> AnyElement {
        let (muted, border) = (cx.theme().muted_foreground, cx.theme().border);
        let field = |path: &str, leaf: &Value| {
            self.illustrations.line(&format!("option:{}/{}", key, path)).map(|state| {
                let swatch = leaf.as_str().and_then(colour_of).map(|c| div().size(px(12.)).flex_none().rounded_sm().border_1().border_color(border).bg(c));
                Input::new(state).small().when_some(swatch, |input, swatch| input.prefix(swatch))
            })
        };
        match value {
            Value::Bool(on) => {
                let (option, at) = (key.to_string(), path.to_string());
                Checkbox::new(ElementId::Name(format!("setting-switch-{}/{}", key, path).into()))
                    .checked(*on)
                    .small()
                    .on_click(cx.listener(move |this, checked: &bool, _, cx| this.nested_switched(&option, &at, *checked, cx)))
                    .into_any_element()
            }
            Value::Number(_) | Value::String(_) => match field(path, value) {
                Some(input) => input.into_any_element(),
                None => div().text_xs().child(shown(value)).into_any_element(),
            },
            Value::Array(items) if option_tree::is_fielded(value) => h_flex()
                .gap_1()
                .children(items.iter().enumerate().filter_map(|(j, leaf)| field(&option_tree::join(path, &j.to_string()), leaf).map(|input| div().flex_1().min_w_0().child(input))))
                .into_any_element(),
            other => div().text_xs().text_color(muted).truncate().child(option_tree::summary(other)).into_any_element(),
        }
    }

    /// `art WHAT VALUE`, the script's illustration steps: `pick NAME`,
    /// `option NAME VALUE`, `switch NAME on|off`, `input NAME CHOICE`,
    /// `text NAME TEXT`, `example on|off`, `canvas N`; in a list or map
    /// option, NAME is `OPTION/PATH`; `item OPTION open|close|up|down|copy|remove N`
    /// (N from 1, as the inspector numbers items), `item OPTION add
    /// [SHAPE]`, `setting OPTION[/PATH] add|remove NAME`, `reset OPTION`.
    pub(crate) fn script_art(&mut self, what: &str, value: &str, window: &mut Window, cx: &mut Context<Editor>) -> Result<(), String> {
        let (first, rest) = value.split_once(' ').map_or((value, ""), |(a, b)| (a, b.trim()));
        match what {
            "pick" => self.pick_illustration(value, cx),
            "option" => self.illustration_field_entered(&format!("option:{}", first), rest.to_string(), cx),
            "switch" => match first.split_once('/') {
                Some((option, path)) => self.nested_switched(option, path, rest == "on", cx),
                None => self.option_switched(first.to_string(), rest == "on", cx),
            },
            "item" => {
                let (op, n) = rest.split_once(' ').map_or((rest, ""), |(a, b)| (a, b.trim()));
                let place = || n.parse::<usize>().ok().filter(|n| *n >= 1).map(|n| n - 1).ok_or(format!("item {} needs an item's number, from 1", op));
                match op {
                    "add" => {
                        let shape = match n {
                            "" => None,
                            name => Some(option_tree::shapes().into_iter().find(|(s, _)| *s == name).map(|(_, v)| v).ok_or(format!("no item '{}' to add: number, two numbers or text", name))?),
                        };
                        self.list_item(first, ItemOp::Add(shape), cx);
                    }
                    "open" => {
                        let i = place()?;
                        let id = self.selected_illustration().map(|o| o.id.clone()).ok_or("no illustration is selected")?;
                        if self.open_item(&id) != Some((first.to_string(), i)) {
                            self.toggle_item(first, i, cx);
                        }
                    }
                    "close" => {
                        self.illustrations.open = None;
                        self.illustrations.showing = None;
                        cx.notify();
                    }
                    "up" => self.list_item(first, ItemOp::Up(place()?), cx),
                    "down" => self.list_item(first, ItemOp::Down(place()?), cx),
                    "copy" => self.list_item(first, ItemOp::Copy(place()?), cx),
                    "remove" => self.list_item(first, ItemOp::Remove(place()?), cx),
                    _ => return Err(format!("no item step '{}'", op)),
                }
            }
            "setting" => {
                let (option, path) = first.split_once('/').unwrap_or((first, ""));
                let (op, name) = rest.split_once(' ').map_or((rest, ""), |(a, b)| (a, b.trim()));
                match op {
                    "add" => self.add_named_setting(option, path, name, cx)?,
                    "remove" => self.remove_setting(option, path, name, cx),
                    _ => return Err(format!("no setting step '{}'", op)),
                }
            }
            "reset" => self.reset_option(value, cx),
            "input" => {
                let choice = match rest {
                    "example" => FROM_EXAMPLE,
                    "own" => ITS_OWN,
                    "nothing" => NOTHING,
                    "text" => OWN_TEXT,
                    other => other,
                };
                self.input_chosen(first, choice, cx);
            }
            "text" => {
                if let Some(Made { field: Field::Body(body), .. }) = self.illustrations.fields.get(&format!("text:{}", first)) {
                    let (body, text) = (body.clone(), rest.replace("\\n", "\n"));
                    body.update(cx, |state, cx| state.set_value(text.clone(), window, cx));
                    self.input_typed(first, text, cx);
                } else {
                    return Err(format!("no text field for {}", first));
                }
            }
            "example" => {
                let on = value == "on";
                self.edit_illustration("Use Example", None, cx, |i| i.example = on);
            }
            "canvas" => self.illustration_field_entered("canvas", value.to_string(), cx),
            _ => return Err(format!("no art step '{}'", what)),
        }
        Ok(())
    }
}
