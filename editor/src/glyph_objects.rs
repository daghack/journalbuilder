//! Glyphs placed on pages. The glyph tool (G) places the glyph picked in
//! the inspector where the page is clicked; typing a character while it's
//! in hand picks that glyph, and Esc puts the tool down. Direct selection
//! (A) reshapes a placed glyph as it does a path: the reshaping is kept
//! with a hash of the glyph it was made from, and the engine drops it (a ⚑
//! on the page, and a warning) once that glyph has changed. A glyph held
//! whole is moved instead, so it stays its glyph. And the inspector's
//! section for a placed glyph: its glyphset, glyph, variant and size, its
//! pen, and its reshaping.

use std::collections::{BTreeMap, HashMap};
use std::rc::Rc;
use std::str::FromStr;

use gpui_kit::component::button::{Button, ButtonGroup, ButtonVariants};
use gpui_kit::component::input::{Input, InputEvent, InputState};
use gpui_kit::component::select::{Select, SelectEvent, SelectState};
use gpui_kit::component::{h_flex, v_flex, ActiveTheme, Selectable, Sizable};
use gpui_kit::prelude::*;
use gpui_kit::*;
use scribe::journal::paths::{PathCmd, StrokePath};
use scribe::journal::rhaientries::{glyph_affine, GlyphObject, Object, ObjectReport, Pen, Reshape, DEFAULT_GLYPH_SIZE};

use crate::app::Editor;
use crate::geometry::{tidy, P};
use crate::glyph_file::{self as file, Drawn, Font};
use crate::glyph_path::{self as gp};
use crate::objects::{LeftTab, Tool};
use crate::shape::{Part, Shape};

/// A glyph's square in the picker, logical pixels a side.
const CELL: f32 = 34.0;
/// The glyphset the glyph tool starts with, if there is one.
const FIRST_GLYPHSET: &str = "plain";

/// Glyph `g`'s shape as it's drawn, on the page: its reshaping while that
/// holds, else its glyph's path, as `report` (its last drawing) has it.
pub fn glyph_shape(g: &GlyphObject, report: Option<&ObjectReport>) -> Option<Shape> {
    let report = report?;
    let d = match &g.reshape {
        Some(reshape) if report.glyph_hash.as_deref() == Some(reshape.from.as_str()) => reshape.d.as_str(),
        _ => report.source.as_deref()?,
    };
    let mut path = StrokePath::from_str(d).ok()?;
    let affine = glyph_affine(g);
    path.map_points(|q| affine.apply(q));
    Some(Shape::from_path(&path))
}

/// Give glyph `g` shape `shape` (on the page) as its own, made from the
/// glyph `report` says it drew; false if it hasn't been drawn.
pub fn set_glyph_shape(g: &mut GlyphObject, shape: &Shape, report: Option<&ObjectReport>) -> bool {
    let Some(from) = report.and_then(|r| r.glyph_hash.clone()) else { return false };
    let Some(back) = glyph_affine(g).inverse() else { return false };
    let mut path = shape.to_path();
    path.map_points(|q| back.apply(q));
    g.reshape = Some(Reshape { d: glyph_data(&path), from });
    true
}

/// Path data in glyph units, its numbers as glyphset files write them.
fn glyph_data(path: &StrokePath) -> String {
    let n = |x: f32| gp::num(x as f64);
    let parts: Vec<String> = path
        .commands()
        .iter()
        .map(|command| match *command {
            PathCmd::MoveTo(x, y) => format!("M {} {}", n(x), n(y)),
            PathCmd::LineTo(x, y) => format!("L {} {}", n(x), n(y)),
            PathCmd::QuadraticCurveTo(a, b, x, y) => format!("Q {} {} {} {}", n(a), n(b), n(x), n(y)),
            PathCmd::CubicCurveTo(a, b, c, d, x, y) => format!("C {} {} {} {} {} {}", n(a), n(b), n(c), n(d), n(x), n(y)),
            PathCmd::ClosePath => "Z".to_string(),
        })
        .collect();
    parts.join(" ")
}

/// What direct selection reshapes of `object`: a path's shape, or a
/// glyph's as it's drawn, on the page.
pub(crate) fn editable_shape(object: &Object, reports: &BTreeMap<String, ObjectReport>) -> Option<Shape> {
    match object {
        Object::Path(path) => Shape::parse(&path.d).ok(),
        Object::Glyph(glyph) => glyph_shape(glyph, reports.get(&glyph.id)),
        _ => None,
    }
}

/// Give `object` shape `shape`: a path's points, or a glyph's reshaping.
pub(crate) fn set_editable_shape(object: &mut Object, shape: &Shape, reports: &BTreeMap<String, ObjectReport>) {
    match object {
        Object::Path(path) => path.d = shape.data(),
        Object::Glyph(glyph) => {
            set_glyph_shape(glyph, shape, reports.get(&glyph.id));
        }
        _ => {}
    }
}

/// Move `held`, parts of `object`, `by` (keeping smooth anchors smooth,
/// or not), as direct selection does. A glyph held whole is moved, so it
/// stays its glyph.
pub(crate) fn move_parts(object: &mut Object, held: &[Part], by: P, smooth: bool, reports: &BTreeMap<String, ObjectReport>) {
    let Some(shape) = editable_shape(object, reports) else { return };
    if let Object::Glyph(glyph) = object {
        if shape.anchors().iter().all(|(part, _)| held.contains(part)) {
            glyph.at = [tidy(glyph.at[0] + by[0]), tidy(glyph.at[1] + by[1])];
            return;
        }
    }
    set_editable_shape(object, &shape.moved(held, by, smooth), reports);
}

/// How many variants glyph `key` of `font` has: a linked glyph has its
/// parent's.
fn variant_count(font: &Font, key: &str) -> usize {
    let mut key = key;
    for _ in 0..=font.glyphs.len() {
        let Some(glyph) = font.glyphs.iter().find(|g| g.key == key) else { return 0 };
        match &glyph.link {
            Some(link) => key = link.from.as_str(),
            None => return glyph.variants.len(),
        }
    }
    0
}

/// The glyph tool's glyph, and the inspector's fields for a placed glyph.
pub struct GlyphPicking {
    /// What the glyph tool places: a glyphset's glyph, and its variant.
    pub glyphset: Option<String>,
    pub glyph: Option<String>,
    pub variant: usize,
    /// The glyph tool's glyphset.
    pub set: Entity<SelectState<Vec<String>>>,
    /// The placed glyph's glyphset, glyph and size.
    pub object_set: Entity<SelectState<Vec<String>>>,
    pub key: Entity<InputState>,
    pub size: Entity<InputState>,
    /// The glyphsets the selects list.
    sets: Vec<String>,
    /// The placed glyph the fields were last set from.
    showing: Option<GlyphObject>,
    /// The glyph tool's glyphset's glyphs as they're drawn, for the
    /// picker, and the glyphset as it was when they were.
    drawn: Option<(Font, Rc<HashMap<String, Drawn>>)>,
    _subscriptions: Vec<Subscription>,
}

impl GlyphPicking {
    pub fn new(window: &mut Window, cx: &mut Context<Editor>) -> GlyphPicking {
        let select = |window: &mut Window, cx: &mut Context<Editor>| cx.new(|cx| SelectState::new(Vec::<String>::new(), None, window, cx).searchable(true));
        let set = select(window, cx);
        let object_set = select(window, cx);
        let key = cx.new(|cx| InputState::new(window, cx).placeholder("glyph"));
        let size = cx.new(|cx| InputState::new(window, cx).placeholder("40"));
        let entered = |event: &InputEvent| matches!(event, InputEvent::PressEnter { .. } | InputEvent::Blur);
        let subscriptions = vec![
            cx.subscribe_in(&set, window, |editor: &mut Editor, _, event: &SelectEvent<Vec<String>>, _, cx| {
                if let SelectEvent::Confirm(Some(name)) = event {
                    editor.pick_glyphset(name.clone(), cx);
                }
            }),
            cx.subscribe_in(&object_set, window, |editor: &mut Editor, _, event: &SelectEvent<Vec<String>>, _, cx| {
                if let SelectEvent::Confirm(Some(name)) = event {
                    editor.change_glyph_object_set(name.clone(), cx);
                }
            }),
            cx.subscribe_in(&key, window, move |editor: &mut Editor, state, event: &InputEvent, _, cx| {
                if entered(event) {
                    let value = state.read(cx).value().to_string();
                    editor.glyph_key_entered(value, cx);
                }
            }),
            cx.subscribe_in(&size, window, move |editor: &mut Editor, state, event: &InputEvent, _, cx| {
                if entered(event) {
                    let value = state.read(cx).value().trim().to_string();
                    editor.glyph_size_entered(value, cx);
                }
            }),
        ];
        GlyphPicking { glyphset: None, glyph: None, variant: 0, set, object_set, key, size, sets: Vec::new(), showing: None, drawn: None, _subscriptions: subscriptions }
    }
}

impl Editor {
    /// The glyphsets as their files have them now.
    fn read_glyphsets(&mut self) {
        if self.glyphs.stale || self.glyphs.fonts.is_empty() {
            self.refresh_glyphsets();
        }
    }

    fn glyphset_named(&self, name: &str) -> Option<&Font> {
        self.glyphs.fonts.iter().find(|f| f.name == name)
    }

    /// The glyph selected, if one alone is.
    pub(crate) fn selected_glyph(&self) -> Option<&GlyphObject> {
        let [id] = self.selection.as_slice() else { return None };
        let label = self.page_label()?;
        match self.model.object(&label, id)?.1 {
            Object::Glyph(glyph) => Some(glyph),
            _ => None,
        }
    }

    /// Change the selected glyph with `change`.
    pub(crate) fn edit_glyph_object(&mut self, step: &str, cx: &mut Context<Editor>, change: impl FnOnce(&mut GlyphObject)) {
        let Some(id) = self.selected_glyph().map(|g| g.id.clone()) else { return };
        let Some(label) = self.page_label() else { return };
        self.change_page(&label, step, None, cx, |page| {
            if let Some(Object::Glyph(glyph)) = page.layers.iter_mut().flat_map(|l| l.objects.iter_mut()).find(|o| o.id() == id) {
                change(glyph);
            }
        });
    }

    // The glyph tool.

    /// The glyph tool's glyphset: `name`, its first glyph picked.
    pub(crate) fn pick_glyphset(&mut self, name: String, cx: &mut Context<Editor>) {
        if self.glyph_picking.glyphset.as_deref() == Some(name.as_str()) {
            return;
        }
        self.read_glyphsets();
        self.glyph_picking.glyph = self.glyphset_named(&name).and_then(|f| f.glyphs.first()).map(|g| g.key.clone());
        self.glyph_picking.glyphset = Some(name);
        self.glyph_picking.variant = 0;
        self.status_note = None;
        cx.notify();
    }

    /// The glyph tool's glyph: `key` of its glyphset, its variant
    /// `variant`. Says so if there's no such glyph.
    pub(crate) fn pick_glyph(&mut self, key: &str, variant: usize, cx: &mut Context<Editor>) -> bool {
        self.read_glyphsets();
        let Some(name) = self.glyph_picking.glyphset.clone() else { return false };
        let Some(font) = self.glyphset_named(&name) else { return false };
        if !font.glyphs.iter().any(|g| g.key == key) {
            self.status_note = Some(format!("Glyphset '{}' has no glyph '{}'", name, key));
            cx.notify();
            return false;
        }
        let count = variant_count(font, key);
        self.glyph_picking.glyph = Some(key.to_string());
        self.glyph_picking.variant = variant.min(count.saturating_sub(1));
        self.status_note = None;
        cx.notify();
        true
    }

    /// A key pressed on the page: with the glyph tool in hand, a character
    /// picks its glyph.
    pub(crate) fn on_page_key_down(&mut self, event: &KeyDownEvent, _: &mut Window, cx: &mut Context<Editor>) {
        if self.tool != Tool::Glyph {
            return;
        }
        let m = &event.keystroke.modifiers;
        if m.control || m.platform || m.function {
            return;
        }
        let Some(typed) = event.keystroke.key_char.clone() else { return };
        if typed.chars().count() != 1 || typed.trim().is_empty() || typed.chars().any(char::is_control) {
            return;
        }
        self.pick_glyph(&typed, 0, cx);
        cx.stop_propagation();
    }

    /// The glyph tool pressed at `at` (in the view): the glyph picked,
    /// placed with its origin there.
    pub(crate) fn glyph_tool_down(&mut self, at: [f32; 2], window: &mut Window, cx: &mut Context<Editor>) {
        window.focus(&self.page_focus, cx);
        if self.page_label().is_none() || self.model.broken.is_some() {
            return;
        }
        let (Some(glyphset), Some(glyph)) = (self.glyph_picking.glyphset.clone(), self.glyph_picking.glyph.clone()) else {
            self.status_note = Some("Pick a glyph in the inspector to place it".to_string());
            cx.notify();
            return;
        };
        let q = self.view.to_page(at);
        let round = |x: f32| (x * 100.0).round() / 100.0;
        let object = Object::Glyph(GlyphObject {
            id: self.model.new_id("glyph"),
            hidden: false,
            locked: false,
            glyphset,
            glyph,
            variant: self.glyph_picking.variant,
            at: [round(q[0]), round(q[1])],
            size: DEFAULT_GLYPH_SIZE,
            scale: [1.0, 1.0],
            turn: 0.0,
            skew: 0.0,
            pen: Pen::default(),
            reshape: None,
        });
        self.status_note = None;
        self.put(object, "Place Glyph", cx);
        cx.notify();
    }

    /// The pointer over the page with the glyph tool: what a click would
    /// place, by it.
    pub(crate) fn glyph_tool_hover(&mut self, at: [f32; 2], cx: &mut Context<Editor>) {
        let [w, h] = self.view.size();
        let over = at[0] >= 0.0 && at[1] >= 0.0 && at[0] <= w && at[1] <= h;
        let cursor = if over { CursorStyle::Crosshair } else { CursorStyle::Arrow };
        let tip = over.then(|| match (&self.glyph_picking.glyphset, &self.glyph_picking.glyph) {
            (Some(set), Some(glyph)) => format!("{} · {}", glyph, set),
            _ => "Pick a glyph in the inspector".to_string(),
        });
        if cursor != self.cursor || tip.as_ref() != self.tip.as_ref().map(|t| &t.1) || tip.is_some() {
            self.cursor = cursor;
            self.tip = tip.map(|text| (at, text));
            cx.notify();
        }
    }

    // The inspector.

    /// Show the glyphsets in the selects, the glyph tool's glyphset drawn
    /// for its picker, and the selected glyph in its fields when it's
    /// another or has changed (leaving the field being typed in alone).
    pub(crate) fn refresh_glyph_object_fields(&mut self, window: &mut Window, cx: &mut Context<Editor>) {
        let selected = self.selected_glyph().cloned();
        if self.tool != Tool::Glyph && selected.is_none() {
            self.glyph_picking.showing = None;
            return;
        }
        if self.glyph_picking.sets != self.names.glyphsets {
            let sets = self.names.glyphsets.clone();
            for state in [self.glyph_picking.set.clone(), self.glyph_picking.object_set.clone()] {
                state.update(cx, |state, cx| state.set_items(sets.clone(), window, cx));
            }
            self.glyph_picking.sets = sets;
            self.glyph_picking.showing = None;
        }
        if self.tool == Tool::Glyph {
            if self.glyph_picking.glyphset.is_none() {
                let first = selected
                    .as_ref()
                    .map(|g| g.glyphset.clone())
                    .or_else(|| self.names.glyphsets.iter().find(|n| *n == FIRST_GLYPHSET).cloned())
                    .or_else(|| self.names.glyphsets.first().cloned());
                if let Some(name) = first {
                    self.pick_glyphset(name, cx);
                }
            }
            if let Some(name) = self.glyph_picking.glyphset.clone() {
                if self.glyph_picking.set.read(cx).selected_value() != Some(&name) {
                    self.glyph_picking.set.update(cx, |state, cx| state.set_selected_value(&name, window, cx));
                }
                self.read_glyphsets();
                let font = self.glyphs.fonts.iter().find(|f| f.name == name);
                let fresh = font.is_some_and(|font| self.glyph_picking.drawn.as_ref().is_some_and(|(from, _)| from == font));
                if !fresh {
                    self.glyph_picking.drawn = font.map(|font| (font.clone(), Rc::new(file::drawn_glyphs(font))));
                }
            }
        }
        let Some(glyph) = selected else {
            self.glyph_picking.showing = None;
            return;
        };
        if self.glyph_picking.showing.as_ref() == Some(&glyph) {
            return;
        }
        let other = self.glyph_picking.showing.as_ref().is_none_or(|g| g.id != glyph.id);
        let fields = [(self.glyph_picking.key.clone(), glyph.glyph.clone()), (self.glyph_picking.size.clone(), crate::frames::shown_number(glyph.size))];
        for (state, value) in fields {
            let focused = Focusable::focus_handle(state.read(cx), cx).is_focused(window);
            if (other || !focused) && state.read(cx).value().as_ref() != value {
                state.update(cx, |state, cx| state.set_value(value, window, cx));
            }
        }
        if self.glyph_picking.object_set.read(cx).selected_value() != Some(&glyph.glyphset) {
            let name = glyph.glyphset.clone();
            self.glyph_picking.object_set.update(cx, |state, cx| state.set_selected_value(&name, window, cx));
        }
        self.glyph_picking.showing = Some(glyph);
    }

    /// The selected glyph drawn from glyphset `name`: its glyph, if that has
    /// one, else that glyphset's first.
    pub(crate) fn change_glyph_object_set(&mut self, name: String, cx: &mut Context<Editor>) {
        let Some(now) = self.selected_glyph().cloned() else { return };
        if now.glyphset == name {
            return;
        }
        self.read_glyphsets();
        let Some(font) = self.glyphset_named(&name) else { return };
        let glyph = if font.glyphs.iter().any(|g| g.key == now.glyph) { now.glyph.clone() } else { font.glyphs.first().map_or(now.glyph.clone(), |g| g.key.clone()) };
        let variant = now.variant.min(variant_count(font, &glyph).saturating_sub(1));
        self.edit_glyph_object("Change Glyphset", cx, |g| {
            g.glyphset = name;
            g.glyph = glyph;
            g.variant = variant;
            g.reshape = None;
        });
    }

    /// The glyph key typed for the selected glyph: its glyph, if its
    /// glyphset has one.
    fn glyph_key_entered(&mut self, key: String, cx: &mut Context<Editor>) {
        let Some(now) = self.selected_glyph().cloned() else { return };
        if key.is_empty() || key == now.glyph {
            self.glyph_picking.showing = None;
            cx.notify();
            return;
        }
        self.read_glyphsets();
        let Some(font) = self.glyphset_named(&now.glyphset) else { return };
        if !font.glyphs.iter().any(|g| g.key == key) {
            self.status_note = Some(format!("Glyphset '{}' has no glyph '{}'", now.glyphset, key));
            self.glyph_picking.showing = None;
            cx.notify();
            return;
        }
        let variant = now.variant.min(variant_count(font, &key).saturating_sub(1));
        self.status_note = None;
        self.edit_glyph_object("Change Glyph", cx, |g| {
            g.glyph = key;
            g.variant = variant;
            g.reshape = None;
        });
    }

    fn glyph_size_entered(&mut self, value: String, cx: &mut Context<Editor>) {
        let Some(now) = self.selected_glyph().map(|g| g.size) else { return };
        match value.parse::<f32>() {
            Ok(size) if size > 0.0 && size.is_finite() => {
                if size != now {
                    self.edit_glyph_object("Glyph Size", cx, |g| g.size = size);
                }
            }
            _ => {
                self.glyph_picking.showing = None;
                cx.notify();
            }
        }
    }

    /// Show the selected glyph in the glyph editor.
    pub(crate) fn edit_placed_glyph(&mut self, cx: &mut Context<Editor>) {
        let Some(glyph) = self.selected_glyph().cloned() else { return };
        self.open_glyphset(&glyph.glyphset, cx);
        if let Some(index) = self.glyphs.font().and_then(|f| f.glyphs.iter().position(|g| g.key == glyph.glyph)) {
            self.select_glyph(index, glyph.variant, cx);
        }
        self.left_tab = LeftTab::Glyphs;
        cx.notify();
    }

    /// The glyph tool's picker, while it's in hand: its glyphset, and its
    /// glyphs to pick from.
    pub(crate) fn glyph_picker(&self, cx: &mut Context<Editor>) -> Option<AnyElement> {
        if self.tool != Tool::Glyph {
            return None;
        }
        let theme = cx.theme();
        let (muted, border, danger, ink) = (theme.muted_foreground, theme.border, theme.danger, theme.foreground);
        let mut section = v_flex()
            .gap_2()
            .pb_3()
            .border_b_1()
            .border_color(border)
            .child(div().text_sm().font_weight(FontWeight::SEMIBOLD).child("Glyph tool"))
            .child(Select::new(&self.glyph_picking.set).small());
        let name = self.glyph_picking.glyphset.clone();
        if let Some((font, drawn)) = self.glyph_picking.drawn.as_ref().filter(|(font, _)| Some(&font.name) == name.as_ref()) {
            let first = |key: &str| drawn.get(key).and_then(|d| d.as_ref().ok()).and_then(|paths| paths.first().cloned());
            // One frame for every glyph's drawing, so they keep their
            // sizes against each other.
            let mut b = [-1.0f64, -1.0, 1.0, 1.0];
            for glyph in &font.glyphs {
                if let Some(g) = first(&glyph.key).and_then(|path| gp::bounds(&path)) {
                    b = [b[0].min(g[0]), b[1].min(g[1]), b[2].max(g[2]), b[3].max(g[3])];
                }
            }
            let side = (b[2] - b[0]).max(b[3] - b[1]) + 0.2;
            let frame = [(b[0] + b[2]) / 2.0 - side / 2.0, (b[1] + b[3]) / 2.0 - side / 2.0, side];
            let picked = self.glyph_picking.glyph.clone();
            let cells = font.glyphs.iter().enumerate().map(|(i, glyph)| {
                let key = glyph.key.clone();
                let on = picked.as_deref() == Some(key.as_str());
                let tip = key.clone();
                div()
                    .id(("pick-glyph", i))
                    .size(px(CELL))
                    .flex_none()
                    .rounded_sm()
                    .border_1()
                    .border_color(if on { danger } else { border })
                    .bg(white())
                    .tooltip(move |window, cx| gpui_kit::component::tooltip::Tooltip::new(tip.clone()).build(window, cx))
                    .child(crate::glyphs::thumbnail(first(&key).unwrap_or_default(), frame, ink))
                    .on_click(cx.listener(move |this, _, _, cx| {
                        this.pick_glyph(&key, 0, cx);
                    }))
            });
            section = section.child(h_flex().flex_wrap().gap_1().children(cells));
            if let Some(key) = &picked {
                let count = variant_count(font, key);
                if count > 1 {
                    let (key, variant) = (key.clone(), self.glyph_picking.variant);
                    section = section.child(
                        h_flex().gap_2().child(div().text_xs().text_color(muted).child("Variant")).child(
                            ButtonGroup::new("pick-variant")
                                .xsmall()
                                .outline()
                                .children((0..count).map(|v| Button::new(("pick-variant", v)).label(format!("{}", v + 1)).selected(v == variant)))
                                .on_click(cx.listener(move |this, clicked: &Vec<usize>, _, cx| {
                                    if let Some(v) = clicked.first() {
                                        this.pick_glyph(&key, *v, cx);
                                    }
                                })),
                        ),
                    );
                }
            }
        } else if self.glyphs.load_error.is_some() || name.is_none() {
            section = section.child(div().text_xs().text_color(muted).child("There's no glyphset to place glyphs from."));
        }
        section = section.child(div().text_xs().text_color(muted).child("Click the page to place it; type a character to pick its glyph. Esc puts the tool down."));
        Some(section.into_any_element())
    }

    /// The inspector's section for a glyph: its glyphset, glyph, variant
    /// and size, its pen, and its reshaping.
    pub(crate) fn glyph_section(&self, cx: &mut Context<Editor>) -> Option<AnyElement> {
        let glyph = self.selected_glyph()?;
        let report = self.reports.get(&glyph.id);
        let theme = cx.theme();
        let (muted, border) = (theme.muted_foreground, theme.border);
        let label = |text: &'static str| div().text_xs().text_color(muted).child(text);
        let prefix = |text: &'static str| div().text_xs().text_color(muted).child(text);
        let count = self.glyphset_named(&glyph.glyphset).map_or(1, |font| variant_count(font, &glyph.glyph));
        let mut section = v_flex()
            .gap_2()
            .pt_2()
            .border_t_1()
            .border_color(border)
            .child(label("Glyph"))
            .child(
                h_flex()
                    .gap_2()
                    .child(div().flex_1().min_w_0().child(Select::new(&self.glyph_picking.object_set).small()))
                    .child(div().w(px(84.)).flex_none().child(Input::new(&self.glyph_picking.key).small())),
            );
        if count > 1 {
            let variant = glyph.variant;
            section = section.child(
                h_flex().gap_2().child(label("Variant")).child(
                    ButtonGroup::new("glyph-variant")
                        .xsmall()
                        .outline()
                        .children((0..count).map(|v| Button::new(("glyph-variant", v)).label(format!("{}", v + 1)).selected(v == variant)))
                        .on_click(cx.listener(move |this, clicked: &Vec<usize>, _, cx| {
                            if let Some(v) = clicked.first().copied().filter(|v| *v != variant) {
                                this.edit_glyph_object("Glyph Variant", cx, |g| {
                                    g.variant = v;
                                    g.reshape = None;
                                });
                            }
                        })),
                ),
            );
        }
        section = section
            .child(h_flex().gap_2().child(div().flex_1().child(Input::new(&self.glyph_picking.size).small().prefix(prefix("Size")))).child(div().flex_1()))
            .child(label("Pen"))
            .child(self.pen_rows(glyph.pen.style.clone(), cx));
        let dropped = report.is_some_and(|r| r.reshape_dropped);
        let (note, revert) = match (&glyph.reshape, dropped) {
            (Some(_), true) => ("Its glyph has changed since it was reshaped, so it's drawn as the glyph is now.", true),
            (Some(_), false) => ("Reshaped: it keeps its own shape while its glyph stays as it is.", true),
            (None, _) => ("Reshape it with direct selection (A).", false),
        };
        let mut shape = v_flex().gap_2().pt_2().border_t_1().border_color(border).child(label("Shape")).child(div().text_xs().text_color(muted).child(note));
        let mut buttons = h_flex().gap_1();
        if revert {
            buttons = buttons.child(
                Button::new("revert-glyph").label("Revert to glyph").small().outline().on_click(cx.listener(|this, _, _, cx| this.edit_glyph_object("Revert to Glyph", cx, |g| g.reshape = None))),
            );
        }
        buttons = buttons.child(Button::new("edit-glyph").label("Edit glyph").small().ghost().on_click(cx.listener(|this, _, _, cx| this.edit_placed_glyph(cx))));
        shape = shape.child(buttons);
        Some(section.child(shape).into_any_element())
    }

    /// `glyph WHAT VALUE`, the script's glyph steps: `set NAME`, `pick KEY
    /// [VARIANT]`, `type CHAR` (the glyph tool's), and `object-set NAME`,
    /// `key KEY`, `size N`, `variant N`, `revert`, `edit` (the selected
    /// glyph's).
    pub(crate) fn script_glyph(&mut self, what: &str, value: &str, window: &mut Window, cx: &mut Context<Editor>) -> Result<(), String> {
        let words: Vec<&str> = value.split_whitespace().collect();
        match what {
            "set" => {
                self.refresh_glyph_object_fields(window, cx);
                self.pick_glyphset(value.to_string(), cx);
                self.refresh_glyph_object_fields(window, cx);
            }
            "pick" => {
                let key = words.first().ok_or("pick needs a glyph's key")?;
                let variant = words.get(1).and_then(|w| w.parse::<usize>().ok()).unwrap_or(0);
                if self.glyph_picking.glyphset.is_none() {
                    self.refresh_glyph_object_fields(window, cx);
                }
                if !self.pick_glyph(key, variant, cx) {
                    return Err(format!("couldn't pick '{}'", key));
                }
            }
            "type" => {
                if self.tool != Tool::Glyph {
                    return Err("the glyph tool isn't in hand".into());
                }
                if self.glyph_picking.glyphset.is_none() {
                    self.refresh_glyph_object_fields(window, cx);
                }
                self.pick_glyph(value, 0, cx);
            }
            "object-set" => self.change_glyph_object_set(value.to_string(), cx),
            "key" => self.glyph_key_entered(value.to_string(), cx),
            "size" => self.glyph_size_entered(value.to_string(), cx),
            "variant" => {
                let v: usize = value.parse().map_err(|_| "variant needs a number".to_string())?;
                self.edit_glyph_object("Glyph Variant", cx, |g| {
                    g.variant = v;
                    g.reshape = None;
                });
            }
            "revert" => self.edit_glyph_object("Revert to Glyph", cx, |g| g.reshape = None),
            "edit" => self.edit_placed_glyph(cx),
            _ => return Err(format!("no glyph step '{}'", what)),
        }
        Ok(())
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    // gpui_kit's glob brings gpui's test macro; the built-in one is meant.
    use std::prelude::v1::test;

    fn placed(reshape: Option<Reshape>) -> GlyphObject {
        GlyphObject {
            id: "glyph".into(),
            hidden: false,
            locked: false,
            glyphset: "plain".into(),
            glyph: "a".into(),
            variant: 0,
            at: [100.0, 50.0],
            size: 40.0,
            scale: [1.0, -1.0],
            turn: 30.0,
            skew: 10.0,
            pen: Pen::default(),
            reshape,
        }
    }

    fn report(source: &str, hash: &str) -> ObjectReport {
        ObjectReport { id: "glyph".into(), source: Some(source.into()), glyph_hash: Some(hash.into()), ..Default::default() }
    }

    #[test]
    fn a_reshaping_goes_back_to_glyph_units() {
        let mut g = placed(None);
        let report = report("M -0.5 0.25 L 0.5 -0.75", "abc");
        let shape = glyph_shape(&g, Some(&report)).expect("a shape");
        // On the page, about where the glyph's put.
        let [x, y] = shape.anchors()[0].1;
        assert!((x - 100.0).abs() < 40.0 && (y - 50.0).abs() < 40.0, "{} {}", x, y);
        assert!(set_glyph_shape(&mut g, &shape, Some(&report)));
        let reshape = g.reshape.clone().expect("a reshaping");
        assert_eq!(reshape.from, "abc");
        assert_eq!(reshape.d, "M -0.5 0.25 L 0.5 -0.75");
        // And it's drawn while its glyph's the same, and not after.
        assert_eq!(glyph_shape(&g, Some(&report)), Some(shape));
        let changed = ObjectReport { glyph_hash: Some("def".into()), source: Some("M 0 0 L 1 0".into()), ..report.clone() };
        assert_eq!(glyph_shape(&g, Some(&changed)).map(|s| s.anchors().len()), Some(2));
        assert_ne!(glyph_shape(&g, Some(&changed)), glyph_shape(&g, Some(&report)));
    }

    #[test]
    fn a_glyph_held_whole_is_moved_not_reshaped() {
        let report = report("M -0.5 0.25 L 0.5 -0.75", "abc");
        let reports: BTreeMap<String, ObjectReport> = [("glyph".to_string(), report)].into_iter().collect();
        let mut object = Object::Glyph(placed(None));
        let all: Vec<Part> = editable_shape(&object, &reports).unwrap().anchors().into_iter().map(|(p, _)| p).collect();
        move_parts(&mut object, &all, [5.0, -2.0], true, &reports);
        let Object::Glyph(g) = &object else { unreachable!() };
        assert_eq!((g.at, g.reshape.is_none()), ([105.0, 48.0], true));
        move_parts(&mut object, &all[..1], [5.0, -2.0], true, &reports);
        let Object::Glyph(g) = &object else { unreachable!() };
        assert!(g.reshape.is_some());
    }
}
