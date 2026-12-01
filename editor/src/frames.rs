//! Text frames: the text tool (drag a box), the region tool (press on
//! free space, drag right for more margin and left for less), and the
//! inspector's fields for a frame's text and how it's set.

use gpui_kit::component::button::{Button, ButtonGroup};
use gpui_kit::component::checkbox::Checkbox;
use gpui_kit::component::input::{Input, InputEvent, InputState, Textarea, TextareaState};
use gpui_kit::component::select::{Select, SelectEvent, SelectState};
use gpui_kit::component::{h_flex, v_flex, ActiveTheme, Selectable, Sizable};
use gpui_kit::prelude::*;
use gpui_kit::*;
use scribe::journal::rhaientries::{Frame, Layer, Object, PageLayers, RegionFrame, TextBody, TextObject, DEFAULT_REGION_MARGIN};

use crate::app::Editor;
use crate::geometry::P;
use crate::objects::{PickRegionAgain, Tool};
use crate::select::Keys;
use crate::worker::{RegionAsk, Request};

/// What a new frame says until it's typed in.
pub(crate) const PLACEHOLDER: &str = "Lorem ipsum dolor sit amet, consectetur adipiscing elit, sed do eiusmod tempor incididunt ut labore et dolore magna aliqua.";
/// A box made with a click, not a drag, in page units.
const CLICKED_BOX: [f32; 2] = [320.0, 160.0];
/// How much margin a logical pixel of drag gives a region, in page units.
const MARGIN_PER_PIXEL: f32 = 0.2;
/// How the inspector names the alignments, and what the file calls them.
const ALIGNS: [(&str, Option<&str>); 5] = [("Style's", None), ("Left", Some("left")), ("Centre", Some("center")), ("Right", Some("right")), ("Both", Some("justify"))];
const LAYOUTS: [(&str, Option<&str>); 3] = [("Style's", None), ("Words", Some("words")), ("Flat", Some("flat"))];

/// A frame being made with the text or region tool.
#[derive(Clone, Debug)]
pub enum Placing {
    /// A box, from where the drag started to where it is.
    Box { from: P, to: P, from_view: [f32; 2], moved: bool },
    /// A region: the point pressed, the margin the drag started from and
    /// the one it's given, the region found (path data) or why there's
    /// none, and the frame it's for, when it's one picked again.
    Region { at: P, from_view: [f32; 2], start: f32, margin: f32, request: u64, outline: Option<String>, problem: Option<String>, repick: Option<String> },
    /// A path, being drawn with the pen.
    Pen(crate::pen::PenPath),
}

/// The inspector's fields for a text frame's text.
pub struct TextFields {
    pub body: Entity<TextareaState>,
    pub size: Entity<InputState>,
    pub color: Entity<InputState>,
    pub margin: Entity<InputState>,
    pub min_width: Entity<InputState>,
    pub style: Entity<SelectState<Vec<String>>>,
    /// The object they show, and the styles the picker has.
    pub showing: Option<String>,
    styles: Vec<String>,
    _subscriptions: Vec<Subscription>,
}

/// Which field of `TextFields` changed.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
enum TextField {
    Size,
    Color,
    Margin,
    MinWidth,
}

impl TextFields {
    pub fn new(window: &mut Window, cx: &mut Context<Editor>) -> TextFields {
        let body = cx.new(|cx| {
            let mut state = TextareaState::new(window, cx);
            state.set_auto_grow(4, 14, cx);
            state
        });
        let single = |cx: &mut Context<Editor>, window: &mut Window, empty: &'static str| cx.new(|cx| InputState::new(window, cx).placeholder(empty));
        let (size, color, margin, min_width) = (single(cx, window, "style's"), single(cx, window, "style's"), single(cx, window, ""), single(cx, window, "none"));
        let style = cx.new(|cx| SelectState::new(Vec::<String>::new(), None, window, cx).searchable(true));
        let mut subscriptions = vec![
            cx.subscribe_in(&body, window, |editor: &mut Editor, state, event: &InputEvent, _, cx| {
                if matches!(event, InputEvent::Change) {
                    let text = state.read(cx).value().to_string();
                    editor.set_body(text, cx);
                }
            }),
            cx.subscribe_in(&style, window, |editor: &mut Editor, _, event: &SelectEvent<Vec<String>>, _, cx| {
                if let SelectEvent::Confirm(Some(name)) = event {
                    let name = name.clone();
                    editor.edit_text("Change Style", cx, |text| text.style = name);
                }
            }),
        ];
        for (state, field) in [(&size, TextField::Size), (&color, TextField::Color), (&margin, TextField::Margin), (&min_width, TextField::MinWidth)] {
            subscriptions.push(cx.subscribe_in(state, window, move |editor: &mut Editor, state, event: &InputEvent, _, cx| {
                if matches!(event, InputEvent::PressEnter { .. } | InputEvent::Blur) {
                    let value = state.read(cx).value().trim().to_string();
                    editor.text_field_entered(field, value, cx);
                }
            }));
        }
        TextFields { body, size, color, margin, min_width, style, showing: None, styles: Vec::new(), _subscriptions: subscriptions }
    }
}

pub(crate) fn number_or_none(text: &str) -> Result<Option<f32>, ()> {
    if text.is_empty() {
        return Ok(None);
    }
    text.parse::<f32>().ok().filter(|n| n.is_finite() && *n >= 0.0).map(Some).ok_or(())
}

/// A colour as the files take it: `#rgb` or `#rrggbb`.
pub(crate) fn colour_or_none(text: &str) -> Result<Option<String>, ()> {
    if text.is_empty() {
        return Ok(None);
    }
    let hex = text.strip_prefix('#').unwrap_or(text);
    if (hex.len() == 3 || hex.len() == 6) && hex.chars().all(|c| c.is_ascii_hexdigit()) {
        Ok(Some(format!("#{}", hex.to_ascii_lowercase())))
    } else {
        Err(())
    }
}

pub(crate) fn shown_number(n: f32) -> String {
    let text = format!("{:.2}", n);
    text.trim_end_matches('0').trim_end_matches('.').to_string()
}

impl Editor {
    /// The text frame selected, if one alone is.
    fn selected_text(&self) -> Option<&TextObject> {
        let [id] = self.selection.as_slice() else { return None };
        let label = self.page_label()?;
        match self.model.object(&label, id)?.1 {
            Object::Text(text) => Some(text),
            _ => None,
        }
    }

    /// The text of the object selected, if one alone is and it has some:
    /// a frame's, or a path's on it.
    fn selected_body(&self) -> Option<(&str, &TextBody)> {
        let [id] = self.selection.as_slice() else { return None };
        let label = self.page_label()?;
        match self.model.object(&label, id)?.1 {
            Object::Text(text) => Some((text.id.as_str(), &text.text)),
            Object::Path(path) => path.text.as_ref().map(|text| (path.id.as_str(), text)),
            _ => None,
        }
    }

    pub(crate) fn selected_text_body(&self) -> Option<&TextBody> {
        self.selected_body().map(|(_, body)| body)
    }

    /// The layer a new object goes in on page `label`: the one chosen, if
    /// it can take one, or the top one that can, or a new one on top (its
    /// id, and the layer to add).
    pub(crate) fn target_layer(&self, label: &str) -> (String, Option<Layer>) {
        let usable = |layer: &&Layer| !layer.locked && !layer.hidden;
        let page = self.model.page(label);
        let layers = page.map_or(&[][..], |p| p.layers.as_slice());
        if let Some(layer) = self.layer.as_ref().and_then(|id| layers.iter().filter(usable).find(|l| l.id == *id)) {
            return (layer.id.clone(), None);
        }
        if let Some(layer) = layers.iter().rev().find(usable) {
            return (layer.id.clone(), None);
        }
        let id = self.model.new_id("layer");
        (id.clone(), Some(Layer { id, name: format!("Layer {}", layers.len() + 1), hidden: false, locked: false, objects: Vec::new() }))
    }

    /// Put `object` on top of the layer new objects go in on the page on
    /// screen, select it, and ready its text to be typed over.
    fn place(&mut self, object: Object, step: &str, window: &mut Window, cx: &mut Context<Editor>) {
        self.put(object, step, cx);
        self.focus_body(window, cx);
    }

    /// Ready the selected object's text to be typed over.
    pub(crate) fn focus_body(&mut self, window: &mut Window, cx: &mut Context<Editor>) {
        self.text_fields.showing = None;
        self.refresh_text_fields(window, cx);
        self.text_fields.body.update(cx, |state, cx| {
            state.focus(window, cx);
            state.select_all(window, cx);
        });
    }

    /// Put `object` on top of the layer new objects go in on the page on
    /// screen, and select it.
    pub(crate) fn put(&mut self, object: Object, step: &str, cx: &mut Context<Editor>) {
        self.put_merged(object, step, None, cx);
    }

    /// `put`, as a step that what follows with the same `merge` key joins.
    pub(crate) fn put_merged(&mut self, object: Object, step: &str, merge: Option<&str>, cx: &mut Context<Editor>) {
        let Some(label) = self.page_label() else { return };
        let (layer, new) = self.target_layer(&label);
        let id = object.id().to_string();
        let into = layer.clone();
        self.change_page(&label, step, merge, cx, move |page: &mut PageLayers| {
            if let Some(new) = new {
                page.layers.push(new);
            }
            if let Some(layer) = page.layers.iter_mut().find(|l| l.id == into) {
                layer.objects.push(object);
            }
        });
        self.layer = Some(layer);
        self.selection = vec![id];
        self.parts.clear();
        self.fields.dirty = true;
    }

    fn new_text(&self, frame: Frame) -> Object {
        Object::Text(TextObject {
            id: self.model.new_id("text"),
            hidden: false,
            locked: false,
            frame,
            turn: 0.0,
            skew: 0.0,
            text: TextBody { body: Some(PLACEHOLDER.to_string()), ..TextBody::default() },
        })
    }

    // The text tool.

    pub(crate) fn text_down(&mut self, at: [f32; 2], window: &mut Window, cx: &mut Context<Editor>) {
        window.focus(&self.page_focus, cx);
        if self.page_label().is_none() || self.model.broken.is_some() {
            return;
        }
        let q = self.view.to_page(at);
        self.placing = Some(Placing::Box { from: q, to: q, from_view: at, moved: false });
        cx.notify();
    }

    pub(crate) fn text_move(&mut self, at: [f32; 2], cx: &mut Context<Editor>) {
        let q = self.view.to_page(at);
        if let Some(Placing::Box { to, from_view, moved, .. }) = &mut self.placing {
            *to = q;
            *moved = *moved || (at[0] - from_view[0]).hypot(at[1] - from_view[1]) >= crate::objects::DRAG_START;
            cx.notify();
        }
    }

    pub(crate) fn text_up(&mut self, at: [f32; 2], window: &mut Window, cx: &mut Context<Editor>) {
        self.text_move(at, cx);
        let Some(Placing::Box { from, to, moved, .. }) = self.placing.take() else { return };
        self.tip = None;
        if !moved {
            // A click on a path puts text along it; inside a closed one, a
            // frame that follows it.
            match self.path_at(from, true) {
                Some((id, Some(_))) => {
                    self.selection = vec![id];
                    self.parts.clear();
                    self.fields.dirty = true;
                    if self.selected_path().is_some_and(|p| p.text.is_none()) {
                        self.add_path_text(window, cx);
                    } else {
                        self.focus_body(window, cx);
                    }
                    cx.notify();
                    return;
                }
                Some((id, None)) => {
                    let object = self.new_text(Frame::Path(id));
                    self.place(object, "New Text in Path", window, cx);
                    return;
                }
                None => {}
            }
        }
        let b = if moved && (to[0] - from[0]).abs() >= 4.0 && (to[1] - from[1]).abs() >= 4.0 {
            [from[0].min(to[0]), from[1].min(to[1]), (to[0] - from[0]).abs(), (to[1] - from[1]).abs()]
        } else {
            [from[0], from[1], CLICKED_BOX[0], CLICKED_BOX[1]]
        };
        let b = b.map(crate::geometry::tidy);
        let object = self.new_text(Frame::Box(b));
        self.place(object, "New Text", window, cx);
    }

    // The region tool.

    pub(crate) fn region_down(&mut self, at: [f32; 2], window: &mut Window, cx: &mut Context<Editor>) {
        window.focus(&self.page_focus, cx);
        if self.page_label().is_none() || self.model.broken.is_some() {
            return;
        }
        let q = self.view.to_page(at);
        // A frame picked again starts from its own margin.
        let again = self.repick.as_ref().and_then(|(id, _)| match self.selected_text() {
            Some(TextObject { id: selected, frame: Frame::Region(region), .. }) if selected == id => Some((id.clone(), region.margin)),
            _ => None,
        });
        if again.is_none() {
            self.repick = None;
        }
        let (repick, start) = again.map_or((None, DEFAULT_REGION_MARGIN), |(id, margin)| (Some(id), margin));
        self.placing = Some(Placing::Region { at: q, from_view: at, start, margin: start, request: 0, outline: None, problem: None, repick });
        self.ask_region(cx);
    }

    pub(crate) fn region_move(&mut self, at: [f32; 2], cx: &mut Context<Editor>) {
        let Some(Placing::Region { from_view, start, margin, .. }) = &mut self.placing else { return };
        let wanted = (*start + (at[0] - from_view[0]) * MARGIN_PER_PIXEL).max(0.0);
        let wanted = (wanted * 2.0).round() / 2.0;
        if wanted != *margin {
            *margin = wanted;
            self.ask_region(cx);
        }
        self.tip = Some((at, format!("margin {}", shown_number(wanted))));
        cx.notify();
    }

    pub(crate) fn region_up(&mut self, at: [f32; 2], window: &mut Window, cx: &mut Context<Editor>) {
        self.region_move(at, cx);
        self.tip = None;
        let Some(Placing::Region { at, margin, outline, problem, repick, .. }) = self.placing.take() else { return };
        if outline.is_none() {
            let why = problem.unwrap_or_else(|| "there's no free space there".to_string());
            self.status_note = Some(format!("No region: {}", why));
            cx.notify();
            return;
        }
        let at = at.map(crate::geometry::tidy);
        if repick.is_some() {
            self.edit_region("Pick Region Again", cx, |region| {
                region.at = at;
                region.margin = margin;
            });
            if let Some((_, back)) = self.repick.take() {
                self.use_tool(back, cx);
            }
            self.fields.dirty = true;
            return;
        }
        let object = self.new_text(Frame::Region(RegionFrame { at, margin, min_width: 0.0 }));
        self.place(object, "New Region", window, cx);
    }

    /// Ask the worker for the region the press would make: over everything
    /// beneath where the frame goes, a new one on top of its layer, one
    /// picked again where it is.
    fn ask_region(&mut self, cx: &mut Context<Editor>) {
        let Some(label) = self.page_label() else { return };
        let Some(Placing::Region { repick, .. }) = &self.placing else { return };
        let (layer, before) = match repick.as_ref().and_then(|id| self.model.object(&label, id)) {
            Some((layer, object)) => (layer.id.clone(), Some(object.id().to_string())),
            None => (self.target_layer(&label).0, None),
        };
        let min_width = match self.selected_text() {
            Some(TextObject { frame: Frame::Region(region), .. }) if before.is_some() => region.min_width,
            _ => 0.0,
        };
        self.region_request += 1;
        let request = self.region_request;
        let Some(Placing::Region { at, margin, request: asked, .. }) = &mut self.placing else { return };
        *asked = request;
        let _ = self.worker.try_send(Request::Region(RegionAsk { request, label, layer, before, at: *at, margin: *margin, min_width }));
        cx.notify();
    }

    /// Have the next press of the region tool pick the selected region
    /// frame's region again, then go back to the tool before.
    pub(crate) fn pick_region_again(&mut self, _: &PickRegionAgain, _: &mut Window, cx: &mut Context<Editor>) {
        let Some(text) = self.selected_text() else { return };
        if !matches!(text.frame, Frame::Region(_)) || self.drag.is_some() || self.placing.is_some() {
            return;
        }
        if text.locked {
            self.status_note = Some("It's locked".to_string());
            cx.notify();
            return;
        }
        let id = text.id.clone();
        let back = self.tool;
        self.use_tool(Tool::Region, cx);
        self.repick = Some((id, back));
        self.status_note = Some("Press on free space for its region (Esc keeps it)".to_string());
        cx.notify();
    }

    /// Script steps for the text fields: VALUE typed into field NAME.
    pub(crate) fn script_text_field(&mut self, name: &str, value: String, window: &mut Window, cx: &mut Context<Editor>) -> Result<(), String> {
        if self.selected_body().is_none() {
            return Err(format!("field {}: nothing with text selected", name));
        }
        let (field, state) = match name {
            "body" => {
                self.text_fields.body.update(cx, |state, cx| state.set_value(value.clone(), window, cx));
                self.set_body(value, cx);
                return Ok(());
            }
            "flow" => {
                let flow = value != "off";
                self.edit_text("Flow", cx, |t| t.flow = flow);
                return Ok(());
            }
            "style" => {
                if !self.names.styles.contains(&value) {
                    return Err(format!("field style: no style '{}'", value));
                }
                self.edit_text("Change Style", cx, |t| t.style = value);
                return Ok(());
            }
            "size" => (TextField::Size, self.text_fields.size.clone()),
            "ink" => (TextField::Color, self.text_fields.color.clone()),
            "margin" => (TextField::Margin, self.text_fields.margin.clone()),
            "min_width" => (TextField::MinWidth, self.text_fields.min_width.clone()),
            other => return Err(format!("no field '{}'", other)),
        };
        state.update(cx, |state, cx| state.set_value(value.clone(), window, cx));
        self.text_field_entered(field, value.trim().to_string(), cx);
        Ok(())
    }

    pub(crate) fn on_region(&mut self, request: u64, outline: Result<Option<String>, String>, cx: &mut Context<Editor>) {
        if let Some(Placing::Region { request: asked, outline: shown, problem, .. }) = &mut self.placing {
            if *asked == request {
                match outline {
                    Ok(found) => {
                        *problem = if found.is_none() { Some("that's not in free space".to_string()) } else { None };
                        *shown = found;
                    }
                    Err(err) => {
                        *problem = Some(err);
                        *shown = None;
                    }
                }
                cx.notify();
            }
        }
    }

    /// The tools' cursors, and what a press with them does.
    pub(crate) fn tool_pointer(&mut self, pointer: &crate::page_view::Pointer, window: &mut Window, cx: &mut Context<Editor>) -> bool {
        use crate::objects::Tool;
        use crate::page_view::Pointer;
        match (self.tool, pointer) {
            (Tool::Select, _) => return false,
            (Tool::Pen | Tool::Direct, _) => self.path_pointer(pointer, window, cx),
            (Tool::Text, Pointer::Down { at, .. }) => self.text_down(*at, window, cx),
            (Tool::Text, Pointer::Move { at, pressed: true, .. }) if self.placing.is_some() => self.text_move(*at, cx),
            (Tool::Text, Pointer::Up { at, .. }) => self.text_up(*at, window, cx),
            (Tool::Region, Pointer::Down { at, .. }) => self.region_down(*at, window, cx),
            (Tool::Region, Pointer::Move { at, pressed: true, .. }) if self.placing.is_some() => self.region_move(*at, cx),
            (Tool::Region, Pointer::Up { at, .. }) => self.region_up(*at, window, cx),
            (Tool::Glyph, Pointer::Down { at, .. }) => self.glyph_tool_down(*at, window, cx),
            (Tool::Glyph, Pointer::Move { at, pressed: false, .. }) => self.glyph_tool_hover(*at, cx),
            (Tool::Glyph, _) => {}
            (Tool::Illustration, Pointer::Down { at, .. }) => self.illustration_tool_down(*at, window, cx),
            (Tool::Illustration, Pointer::Move { at, pressed: false, .. }) => self.illustration_tool_hover(*at, cx),
            (Tool::Illustration, _) => {}
            (_, Pointer::Move { at, keys, pressed: false }) => self.tool_hover(*at, *keys, cx),
            (_, Pointer::Move { at, .. }) => {
                // Let go outside the window.
                let at = *at;
                if self.tool == Tool::Text { self.text_up(at, window, cx) } else { self.region_up(at, window, cx) }
            }
        }
        true
    }

    fn tool_hover(&mut self, at: [f32; 2], _: Keys, cx: &mut Context<Editor>) {
        let [w, h] = self.view.size();
        let over = at[0] >= 0.0 && at[1] >= 0.0 && at[0] <= w && at[1] <= h;
        let cursor = match self.tool {
            _ if !over => CursorStyle::Arrow,
            Tool::Text => CursorStyle::IBeam,
            _ => CursorStyle::Crosshair,
        };
        // The path a click of the text tool would put text on or in.
        let path = if over && self.tool == Tool::Text { self.path_at(self.view.to_page(at), true) } else { None };
        let tip = path.as_ref().map(|(_, on)| (at, if on.is_some() { "Text along the path" } else { "Text inside the path" }.to_string()));
        let hover = path.map(|(id, _)| id);
        if cursor != self.cursor || hover != self.hover_path || tip.as_ref().map(|t| &t.1) != self.tip.as_ref().map(|t| &t.1) || tip.is_some() {
            self.cursor = cursor;
            self.hover_path = hover;
            self.tip = tip;
            cx.notify();
        }
    }

    // The inspector's text fields.

    /// Change the selected frame's text with `change`.
    pub(crate) fn edit_text(&mut self, step: &str, cx: &mut Context<Editor>, change: impl FnOnce(&mut TextBody)) {
        self.edit_text_merged(step, None, cx, change);
    }

    fn edit_text_merged(&mut self, step: &str, merge: Option<&str>, cx: &mut Context<Editor>, change: impl FnOnce(&mut TextBody)) {
        let Some(id) = self.selected_body().map(|(id, _)| id.to_string()) else { return };
        let Some(label) = self.page_label() else { return };
        self.change_page(&label, step, merge, cx, |page| match page.layers.iter_mut().flat_map(|l| l.objects.iter_mut()).find(|o| o.id() == id) {
            Some(Object::Text(text)) => change(&mut text.text),
            Some(Object::Path(path)) => {
                if let Some(text) = &mut path.text {
                    change(text);
                }
            }
            _ => {}
        });
    }

    fn edit_region(&mut self, step: &str, cx: &mut Context<Editor>, change: impl FnOnce(&mut RegionFrame)) {
        let Some(id) = self.selected_text().map(|t| t.id.clone()) else { return };
        let Some(label) = self.page_label() else { return };
        self.change_page(&label, step, None, cx, |page| {
            if let Some(Object::Text(text)) = page.layers.iter_mut().flat_map(|l| l.objects.iter_mut()).find(|o| o.id() == id) {
                if let Frame::Region(region) = &mut text.frame {
                    change(region);
                }
            }
        });
    }

    fn set_body(&mut self, body: String, cx: &mut Context<Editor>) {
        let Some((id, text)) = self.selected_body() else { return };
        if self.text_fields.showing.as_deref() != Some(id) || text.body.as_deref() == Some(body.as_str()) || text.content.is_some() {
            return;
        }
        let merge = format!("type-{}", id);
        self.edit_text_merged("Typing", Some(&merge), cx, |text| text.body = Some(body));
    }

    fn text_field_entered(&mut self, field: TextField, value: String, cx: &mut Context<Editor>) {
        let Some((_, body)) = self.selected_body() else { return };
        let (size, color) = (body.size, body.color.clone());
        let region = match self.selected_text().map(|t| &t.frame) {
            Some(Frame::Region(region)) => Some(region.clone()),
            _ => None,
        };
        match field {
            TextField::Size => match number_or_none(&value) {
                Ok(n) if n != size && n != Some(0.0) => self.edit_text("Change Size", cx, |t| t.size = n),
                Ok(_) => {}
                Err(()) => self.text_fields.showing = None,
            },
            TextField::Color => match colour_or_none(&value) {
                Ok(c) if c != color => self.edit_text("Change Colour", cx, |t| t.color = c),
                Ok(_) => {}
                Err(()) => self.text_fields.showing = None,
            },
            TextField::Margin | TextField::MinWidth => {
                let Some(region) = region else { return };
                match number_or_none(&value) {
                    Ok(n) => {
                        let n = n.unwrap_or(if field == TextField::Margin { DEFAULT_REGION_MARGIN } else { 0.0 });
                        let now = if field == TextField::Margin { region.margin } else { region.min_width };
                        if n != now {
                            self.edit_region(if field == TextField::Margin { "Change Margin" } else { "Change Min Width" }, cx, |r| {
                                if field == TextField::Margin { r.margin = n } else { r.min_width = n }
                            });
                        }
                    }
                    Err(()) => self.text_fields.showing = None,
                }
            }
        }
        cx.notify();
    }

    /// Show the selected frame's text in the fields, those that aren't
    /// being typed in, when it's another frame's or has changed.
    pub(crate) fn refresh_text_fields(&mut self, window: &mut Window, cx: &mut Context<Editor>) {
        if self.text_fields.styles != self.names.styles {
            let styles = self.names.styles.clone();
            self.text_fields.style.update(cx, |state, cx| state.set_items(styles.clone(), window, cx));
            self.text_fields.styles = styles;
            self.text_fields.showing = None;
        }
        let Some((id, body)) = self.selected_body().map(|(id, body)| (id.to_string(), body.clone())) else {
            self.text_fields.showing = None;
            return;
        };
        let region = match self.selected_text().map(|t| &t.frame) {
            Some(Frame::Region(region)) => Some(region.clone()),
            _ => None,
        };
        let other = self.text_fields.showing.as_deref() != Some(id.as_str());
        let set_input = |state: &Entity<InputState>, value: String, window: &mut Window, cx: &mut Context<Editor>| {
            let focused = Focusable::focus_handle(state.read(cx), cx).is_focused(window);
            if (other || !focused) && state.read(cx).value().as_ref() != value {
                state.update(cx, |state, cx| state.set_value(value, window, cx));
            }
        };
        let words = body.body.clone().unwrap_or_default();
        let body_focused = Focusable::focus_handle(self.text_fields.body.read(cx), cx).is_focused(window);
        if (other || !body_focused) && self.text_fields.body.read(cx).value().as_ref() != words {
            self.text_fields.body.update(cx, |state, cx| state.set_value(words, window, cx));
        }
        set_input(&self.text_fields.size.clone(), body.size.map_or(String::new(), shown_number), window, cx);
        set_input(&self.text_fields.color.clone(), body.color.clone().unwrap_or_default(), window, cx);
        if let Some(region) = &region {
            set_input(&self.text_fields.margin.clone(), shown_number(region.margin), window, cx);
            set_input(&self.text_fields.min_width.clone(), if region.min_width > 0.0 { shown_number(region.min_width) } else { String::new() }, window, cx);
        }
        let style = body.style.clone();
        if self.text_fields.style.read(cx).selected_value() != Some(&style) {
            self.text_fields.style.update(cx, |state, cx| state.set_selected_value(&style, window, cx));
        }
        self.text_fields.showing = Some(id);
    }

    /// The inspector's section for the selected text frame.
    pub(crate) fn text_section(&self, cx: &mut Context<Editor>) -> Option<AnyElement> {
        let text = self.selected_text()?;
        let theme = cx.theme();
        let muted = theme.muted_foreground;
        let label = |text: &'static str| div().text_xs().text_color(muted).child(text);
        let body = &text.text;
        let mut section = v_flex().gap_2().pt_2().border_t_1().border_color(theme.border).child(label("Text"));
        let inline = body.content.is_none();
        section = section.children(self.link_section(cx));
        if inline {
            section = section.child(Textarea::new(&self.text_fields.body).small());
        }
        let theme = cx.theme();
        let muted = theme.muted_foreground;
        let label = |text: &'static str| div().text_xs().text_color(muted).child(text);
        let markdown = body.markdown;
        section = section.when(inline, |section| section.child(
            Checkbox::new("markdown")
                .label("Marked up (Markdown)")
                .checked(markdown)
                .small()
                .on_click(cx.listener(move |this, checked: &bool, _, cx| {
                    let checked = *checked;
                    this.edit_text(if checked { "Mark Up" } else { "Plain Text" }, cx, |t| t.markdown = checked);
                })),
        ));
        section = section
            .child(label("Style"))
            .child(h_flex().gap_1().child(div().flex_1().min_w_0().child(Select::new(&self.text_fields.style).small())).child(self.edit_style_button("edit-frame-style", body.style.clone(), cx)))
            .child(
                h_flex()
                    .gap_2()
                    .child(div().flex_1().child(Input::new(&self.text_fields.size).small().prefix(div().text_xs().text_color(muted).child("Size"))))
                    .child(div().flex_1().child(Input::new(&self.text_fields.color).small().prefix(div().text_xs().text_color(muted).child("Ink")))),
            );
        let align = body.align.clone();
        section = section.child(label("Align")).child(
            ButtonGroup::new("align")
                .xsmall()
                .outline()
                .children(ALIGNS.iter().enumerate().map(|(i, (name, value))| Button::new(("align", i)).label(*name).selected(align.as_deref() == *value)))
                .on_click(cx.listener(|this, clicked: &Vec<usize>, _, cx| {
                    if let Some((_, value)) = clicked.first().and_then(|i| ALIGNS.get(*i)) {
                        let value = value.map(str::to_string);
                        this.edit_text("Align", cx, |t| t.align = value);
                    }
                })),
        );
        let layout = body.layout.clone();
        section = section.child(label("Wrapping")).child(
            ButtonGroup::new("layout")
                .xsmall()
                .outline()
                .children(LAYOUTS.iter().enumerate().map(|(i, (name, value))| Button::new(("layout", i)).label(*name).selected(layout.as_deref() == *value)))
                .on_click(cx.listener(|this, clicked: &Vec<usize>, _, cx| {
                    if let Some((_, value)) = clicked.first().and_then(|i| LAYOUTS.get(*i)) {
                        let value = value.map(str::to_string);
                        this.edit_text("Wrapping", cx, |t| t.layout = value);
                    }
                })),
        );
        let fit = body.fit;
        section = section.child(
            Checkbox::new("fit")
                .label("Shrink to fit")
                .checked(fit)
                .small()
                .on_click(cx.listener(move |this, checked: &bool, _, cx| {
                    let checked = *checked;
                    this.edit_text(if checked { "Shrink to Fit" } else { "Don't Shrink" }, cx, |t| t.fit = checked);
                })),
        );
        if let Frame::Region(_) = &text.frame {
            let picking = self.repick.as_ref().is_some_and(|(id, _)| *id == text.id);
            section = section
                .child(label("Region"))
                .child(
                    h_flex()
                        .gap_2()
                        .child(div().flex_1().child(Input::new(&self.text_fields.margin).small().prefix(div().text_xs().text_color(muted).child("Margin"))))
                        .child(div().flex_1().child(Input::new(&self.text_fields.min_width).small().prefix(div().text_xs().text_color(muted).child("Min width")))),
                )
                .child(
                    h_flex().child(
                        Button::new("pick-again")
                            .label(if picking { "Press on the page…" } else { "Pick again" })
                            .small()
                            .outline()
                            .selected(picking)
                            .tooltip("Press on free space for this frame's region, dragging right for more margin")
                            .on_click(cx.listener(|this, _, window, cx| this.pick_region_again(&PickRegionAgain, window, cx))),
                    ),
                );
        }
        Some(section.into_any_element())
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    // gpui_kit's glob brings gpui's test macro; the built-in one is meant.
    use std::prelude::v1::test;

    #[test]
    fn fields_take_what_the_files_take() {
        assert_eq!(colour_or_none("#9B2318"), Ok(Some("#9b2318".to_string())));
        assert_eq!(colour_or_none("abc"), Ok(Some("#abc".to_string())));
        assert_eq!(colour_or_none(""), Ok(None));
        assert!(colour_or_none("red").is_err());
        assert_eq!(number_or_none("24"), Ok(Some(24.0)));
        assert_eq!(number_or_none(""), Ok(None));
        assert!(number_or_none("-3").is_err());
    }
}
