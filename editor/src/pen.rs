//! Paths drawn and reshaped: the pen (P) clicks corners and drags curves,
//! closes on its first anchor and finishes with Enter or Esc; direct
//! selection (A) takes hold of a path's anchors and handles to drag and
//! nudge them, deletes anchors and adds one with a double click on the
//! path. And the inspector's section for a path: its pen, whether it's
//! closed, and text on it.

use std::collections::BTreeMap;
use std::str::FromStr;

use gpui_kit::component::button::{Button, ButtonGroup, ButtonVariants};
use gpui_kit::component::checkbox::Checkbox;
use gpui_kit::component::input::{Input, InputEvent, InputState, Textarea};
use gpui_kit::component::select::{Select, SelectEvent, SelectState};
use gpui_kit::component::{h_flex, v_flex, ActiveTheme, Selectable, Sizable};
use gpui_kit::prelude::*;
use gpui_kit::*;
use scribe::journal::paths::StrokePath;
use scribe::journal::rhaientries::{Frame, Object, ObjectReport, PageLayers, PathObject, PathTextMode, Pen, TextBody};

use crate::app::Editor;
use crate::frames::Placing;
use crate::geometry::{self, P};
use crate::glyph_objects::{editable_shape, move_parts, set_editable_shape};
use crate::model::FileChange;
use crate::objects::{Tool, DRAG_START};
use crate::page_view::Mark;
use crate::select::{Keys, GRIP};
use crate::shape::{Part, Seg, Shape, Stroke};

/// How near the first anchor, in logical pixels, a press closes the path.
const CLOSE_REACH: f32 = 7.0;
/// How text on a path is set, as the inspector names it.
const MODES: [(&str, PathTextMode); 3] = [("Along", PathTextMode::Along), ("Fit", PathTextMode::Fit), ("Repeat", PathTextMode::Repeat)];

/// A path being drawn with the pen.
#[derive(Clone, Debug)]
pub struct PenPath {
    pub stroke: Stroke,
    /// The handle out of the last anchor, if it has one.
    pub out: Option<P>,
    /// Where the pointer is, for the segment it would add.
    pub pointer: Option<P>,
    pub press: Option<PenPress>,
}

/// A press of the pen: the anchor it made (or the first, closing), where
/// it started in the view, the handle out of the anchor before, and the
/// handle the drag's pulled out, once it's a drag.
#[derive(Clone, Debug)]
pub struct PenPress {
    pub at: P,
    pub from_view: [f32; 2],
    pub closing: bool,
    pub before: Option<P>,
    pub handle: Option<P>,
}

/// A press of direct selection, and the drag it's become.
pub struct DirectDrag {
    pub from: P,
    pub to: P,
    pub from_view: [f32; 2],
    pub keys: Keys,
    pub moved: bool,
    pub label: String,
    /// The pages and the edits file as they were.
    pub pages: BTreeMap<String, PageLayers>,
    pub text: Option<String>,
    /// A marquee, adding to the parts there were, or the parts dragged.
    pub marquee: Option<Vec<(String, Part)>>,
    /// A part of several taken hold of: held alone if it's a click.
    pub clicked: Option<(String, Part)>,
    /// An anchor pressed with ⌥ (path, stroke, anchor): a drag pulls
    /// handles out of it, a click makes it a corner.
    pub pull: Option<(String, usize, usize)>,
}

/// The inspector's fields for a path's pen.
pub struct PenFields {
    pub style: Entity<SelectState<Vec<String>>>,
    pub color: Entity<InputState>,
    pub brush: Entity<InputState>,
    pub showing: Option<String>,
    styles: Vec<String>,
    _subscriptions: Vec<Subscription>,
}

impl PenFields {
    pub fn new(window: &mut Window, cx: &mut Context<Editor>) -> PenFields {
        let style = cx.new(|cx| SelectState::new(Vec::<String>::new(), None, window, cx).searchable(true));
        let color = cx.new(|cx| InputState::new(window, cx).placeholder("style's"));
        let brush = cx.new(|cx| InputState::new(window, cx).placeholder("style's"));
        let mut subscriptions = vec![cx.subscribe_in(&style, window, |editor: &mut Editor, _, event: &SelectEvent<Vec<String>>, _, cx| {
            if let SelectEvent::Confirm(Some(name)) = event {
                let name = name.clone();
                editor.edit_pen("Change Pen", cx, |pen| pen.style = name);
            }
        })];
        for (state, brush) in [(&color, false), (&brush, true)] {
            subscriptions.push(cx.subscribe_in(state, window, move |editor: &mut Editor, state, event: &InputEvent, _, cx| {
                if matches!(event, InputEvent::PressEnter { .. } | InputEvent::Blur) {
                    let value = state.read(cx).value().trim().to_string();
                    editor.pen_field_entered(brush, value, cx);
                }
            }));
        }
        PenFields { style, color, brush, showing: None, styles: Vec::new(), _subscriptions: subscriptions }
    }
}

fn dist(a: P, b: P) -> f32 {
    (a[0] - b[0]).hypot(a[1] - b[1])
}

fn mirror(anchor: P, q: P) -> P {
    [2.0 * anchor[0] - q[0], 2.0 * anchor[1] - q[1]]
}

/// The handle into the first anchor a closing segment takes: across from
/// its handle out, if it has one.
fn first_in(stroke: &Stroke) -> Option<P> {
    match stroke.segs.first() {
        Some(Seg::Cubic(c1, _)) if dist(*c1, stroke.points[0]) > 1e-3 => Some(mirror(stroke.points[0], *c1)),
        _ => None,
    }
}

/// Path data's lines, as marks.
fn outline(shape: &Shape, color: Hsla, width: f32) -> Vec<Mark> {
    geometry::flatten(&shape.to_path()).into_iter().map(|(points, closed)| Mark::Line { points, closed, color, width }).collect()
}

impl Editor {
    // The pen.

    pub(crate) fn pen_down(&mut self, at: [f32; 2], window: &mut Window, cx: &mut Context<Editor>) {
        window.focus(&self.page_focus, cx);
        if self.page_label().is_none() || self.model.broken.is_some() {
            return;
        }
        let q = self.view.to_page(at);
        let reach = CLOSE_REACH / self.view.zoom;
        match &mut self.placing {
            Some(Placing::Pen(pen)) => {
                let (first, last) = (pen.stroke.points[0], *pen.stroke.points.last().expect("an anchor"));
                if pen.stroke.points.len() >= 2 && dist(q, first) <= reach {
                    let into = first_in(&pen.stroke);
                    pen.stroke.segs.push(Seg::between(last, pen.out, first, into));
                    pen.stroke.closed = true;
                    pen.press = Some(PenPress { at: first, from_view: at, closing: true, before: pen.out, handle: None });
                } else {
                    pen.stroke.segs.push(Seg::between(last, pen.out, q, None));
                    pen.stroke.points.push(q);
                    pen.press = Some(PenPress { at: q, from_view: at, closing: false, before: pen.out, handle: None });
                    pen.out = None;
                }
            }
            _ => {
                self.selection.clear();
                self.fields.dirty = true;
                let press = PenPress { at: q, from_view: at, closing: false, before: None, handle: None };
                self.placing = Some(Placing::Pen(PenPath { stroke: Stroke::at(q), out: None, pointer: Some(q), press: Some(press) }));
            }
        }
        cx.notify();
    }

    pub(crate) fn pen_move(&mut self, at: [f32; 2], cx: &mut Context<Editor>) {
        let q = self.view.to_page(at);
        let Some(Placing::Pen(pen)) = &mut self.placing else { return };
        pen.pointer = Some(q);
        if let Some(press) = &mut pen.press {
            if press.handle.is_some() || dist(at, press.from_view) >= DRAG_START {
                // A drag pulls a handle out of the anchor, and one across.
                press.handle = Some(q);
                let (anchor, across) = (press.at, mirror(press.at, q));
                let n = pen.stroke.segs.len();
                if press.closing {
                    let last = pen.stroke.points[n - 1];
                    pen.stroke.segs[n - 1] = Seg::between(last, press.before, anchor, Some(across));
                    let second = pen.stroke.points[1];
                    match &mut pen.stroke.segs[0] {
                        Seg::Cubic(c1, _) => *c1 = q,
                        seg @ Seg::Line => *seg = Seg::Cubic(q, second),
                        Seg::Quad(_) => {}
                    }
                } else {
                    if n > 0 {
                        let before = pen.stroke.points[n - 1];
                        pen.stroke.segs[n - 1] = Seg::between(before, press.before, anchor, Some(across));
                    }
                    pen.out = Some(q);
                }
            }
        }
        cx.notify();
    }

    pub(crate) fn pen_up(&mut self, at: [f32; 2], cx: &mut Context<Editor>) {
        self.pen_move(at, cx);
        let Some(Placing::Pen(pen)) = &mut self.placing else { return };
        if pen.press.take().is_some_and(|press| press.closing) {
            self.finish_pen(cx);
        }
        cx.notify();
    }

    fn pen_hover(&mut self, at: [f32; 2], cx: &mut Context<Editor>) {
        let q = self.view.to_page(at);
        let reach = CLOSE_REACH / self.view.zoom;
        let mut cursor = CursorStyle::Crosshair;
        if let Some(Placing::Pen(pen)) = &mut self.placing {
            pen.pointer = Some(q);
            if pen.stroke.points.len() >= 2 && dist(q, pen.stroke.points[0]) <= reach {
                cursor = CursorStyle::PointingHand;
            }
        }
        self.cursor = cursor;
        cx.notify();
    }

    /// Put the path being drawn on the page, if it has two anchors or
    /// more, and stop drawing it.
    pub(crate) fn finish_pen(&mut self, cx: &mut Context<Editor>) {
        let Some(Placing::Pen(pen)) = self.placing.take() else { return };
        cx.notify();
        if pen.stroke.points.len() < 2 {
            return;
        }
        let mut shape = Shape { strokes: vec![pen.stroke] };
        let tidy = |q: P| q.map(geometry::tidy);
        for stroke in &mut shape.strokes {
            for q in &mut stroke.points {
                *q = tidy(*q);
            }
        }
        let object = Object::Path(PathObject { id: self.model.new_id("path"), hidden: false, locked: false, d: shape.data(), pen: Pen::default(), drawn: true, text: None });
        self.put(object, "New Path", cx);
    }

    /// Take back the pen's last anchor, or the path, if it's the only one.
    pub(crate) fn pen_undo(&mut self, cx: &mut Context<Editor>) -> bool {
        let Some(Placing::Pen(pen)) = &mut self.placing else { return false };
        if pen.press.is_none() {
            if pen.stroke.points.len() <= 1 {
                self.placing = None;
            } else {
                pen.stroke.points.pop();
                let last = *pen.stroke.points.last().expect("an anchor");
                pen.out = match pen.stroke.segs.pop() {
                    Some(Seg::Cubic(c1, _)) if dist(c1, last) > 1e-3 => Some(c1),
                    _ => None,
                };
            }
            cx.notify();
        }
        true
    }

    pub(crate) fn pen_marks(&self, color: Hsla) -> Vec<Mark> {
        let Some(Placing::Pen(pen)) = &self.placing else { return Vec::new() };
        let faint = Hsla { a: 0.6, ..color };
        let mut marks = outline(&Shape { strokes: vec![pen.stroke.clone()] }, color, 1.5);
        let last = *pen.stroke.points.last().expect("an anchor");
        if let (None, Some(q), false) = (&pen.press, pen.pointer, pen.stroke.closed) {
            // The segment a click would add.
            let seg = Seg::between(last, pen.out, q, None);
            marks.push(Mark::Line { points: (0..=24).map(|i| seg.at(last, q, i as f32 / 24.0)).collect(), closed: false, color: faint, width: 1.0 });
        }
        let reach = CLOSE_REACH / self.view.zoom;
        let closable = pen.press.is_none() && pen.stroke.points.len() >= 2 && pen.pointer.is_some_and(|q| dist(q, pen.stroke.points[0]) <= reach);
        for (i, q) in pen.stroke.points.iter().enumerate() {
            let fill = if i == 0 && closable { color } else { white() };
            marks.push(Mark::Grip { at: *q, size: if i == 0 { 8.0 } else { 6.0 }, fill, border: color });
        }
        // The handles being pulled, or left out of the last anchor.
        let handle = pen.press.as_ref().and_then(|p| p.handle.map(|h| (p.at, h))).or(pen.out.map(|h| (last, h)));
        if let Some((anchor, h)) = handle {
            for end in [h, mirror(anchor, h)] {
                marks.push(Mark::Line { points: vec![anchor, end], closed: false, color: faint, width: 1.0 });
                marks.push(Mark::Dot { at: end, radius: 3.0, fill: white(), border: color });
            }
        }
        marks
    }

    // Direct selection.

    /// The paths and glyphs whose anchors direct selection shows: those
    /// selected, and the paths selected frames follow, that can be changed.
    pub(crate) fn shown_paths(&self) -> Vec<(String, Shape)> {
        let Some(label) = self.page_label() else { return Vec::new() };
        let Some(page) = self.model.page(&label) else { return Vec::new() };
        let mut ids: Vec<String> = Vec::new();
        for object in page.layers.iter().flat_map(|l| &l.objects).filter(|o| self.selection.iter().any(|id| id == o.id())) {
            match object {
                Object::Path(path) => ids.push(path.id.clone()),
                Object::Glyph(glyph) => ids.push(glyph.id.clone()),
                Object::Text(text) => {
                    if let Frame::Path(id) = &text.frame {
                        ids.push(id.clone());
                    }
                }
                _ => {}
            }
        }
        let mut shown = Vec::new();
        for layer in page.layers.iter().filter(|l| !l.locked && !l.hidden) {
            for object in &layer.objects {
                let id = object.id();
                if !ids.iter().any(|i| i == id) || object.locked() || object.hidden() || shown.iter().any(|(i, _): &(String, Shape)| i == id) {
                    continue;
                }
                if let Some(shape) = editable_shape(object, &self.reports) {
                    shown.push((id.to_string(), shape));
                }
            }
        }
        shown
    }

    /// The corners of the box frames selected that can be changed, as
    /// they're drawn.
    fn shown_boxes(&self) -> Vec<(String, [P; 4])> {
        let Some(label) = self.page_label() else { return Vec::new() };
        let Some(page) = self.model.page(&label) else { return Vec::new() };
        page.layers
            .iter()
            .filter(|l| !l.locked && !l.hidden)
            .flat_map(|l| &l.objects)
            .filter_map(|o| match o {
                Object::Text(t) if matches!(t.frame, Frame::Box(_)) && !t.locked && !t.hidden && self.selection.contains(&t.id) => {
                    self.reports.get(&t.id).and_then(|r| r.corners).map(|c| (t.id.clone(), c))
                }
                _ => None,
            })
            .collect()
    }

    /// Box frame `id` made a frame that follows a path of its own, a
    /// rectangle where the box was, put just beneath it; the path's id.
    fn reshape_box(&mut self, label: &str, id: &str, cx: &mut Context<Editor>) -> Option<String> {
        let Some((_, Object::Text(text))) = self.model.object(label, id) else { return None };
        let Frame::Box([x, y, w, h]) = text.frame else { return None };
        if text.turn != 0.0 || text.skew != 0.0 {
            self.status_note = Some("Its frame is turned or slanted: set Turn and Skew to 0 to reshape it".to_string());
            cx.notify();
            return None;
        }
        let path_id = self.model.new_id("path");
        let rectangle = Stroke { points: vec![[x, y], [x + w, y], [x + w, y + h], [x, y + h]], segs: vec![Seg::Line; 4], closed: true };
        let d = Shape { strokes: vec![rectangle] }.data();
        let (pid, tid) = (path_id.clone(), id.to_string());
        self.change_page(label, "Reshape Frame", None, cx, move |page| {
            for layer in &mut page.layers {
                if let Some(i) = layer.objects.iter().position(|o| o.id() == tid) {
                    if let Object::Text(text) = &mut layer.objects[i] {
                        text.frame = Frame::Path(pid.clone());
                    }
                    layer.objects.insert(i, Object::Path(PathObject { id: pid, hidden: false, locked: false, d, pen: Pen::default(), drawn: false, text: None }));
                    break;
                }
            }
        });
        Some(path_id)
    }

    /// The anchor or handle of a shown path at `q`, anchors first.
    fn part_at(&self, q: P) -> Option<(String, Part)> {
        let reach = GRIP / self.view.zoom;
        let mut best: Option<(f32, String, Part)> = None;
        for (id, shape) in self.shown_paths() {
            let handles = shape.controls().into_iter().filter(|(_, at, from)| !from.iter().any(|a| dist(*a, *at) < 1e-3)).map(|(part, at, _)| (part, at));
            let held: Vec<(Part, P)> = shape.anchors().into_iter().chain(handles).collect();
            for (part, at) in held {
                // Anchors win over handles on them.
                let d = dist(q, at) + if matches!(part, Part::Control(..)) { 0.01 * reach } else { 0.0 };
                if d <= reach && best.as_ref().is_none_or(|(b, ..)| d < *b) {
                    best = Some((d, id.clone(), part));
                }
            }
        }
        best.map(|(_, id, part)| (id, part))
    }

    /// The topmost path of the page that can be changed with its line at
    /// `q`: its id, and where on it (stroke, segment, how far along). Or,
    /// with `inside`, one closed round `q`.
    pub(crate) fn path_at(&self, q: P, inside: bool) -> Option<(String, Option<(usize, usize, f32)>)> {
        let label = self.page_label()?;
        let page = self.model.page(&label)?;
        let reach = GRIP / self.view.zoom;
        for layer in page.layers.iter().rev().filter(|l| !l.locked && !l.hidden) {
            for object in layer.objects.iter().rev() {
                let Object::Path(path) = object else { continue };
                if path.locked || path.hidden {
                    continue;
                }
                let Ok(shape) = Shape::parse(&path.d) else { continue };
                if let Some((s, g, t, d)) = shape.nearest(q) {
                    if d <= reach {
                        return Some((path.id.clone(), Some((s, g, t))));
                    }
                }
                if inside {
                    let Ok(d) = StrokePath::from_str(&path.d) else { continue };
                    if geometry::flatten(&d).iter().any(|(line, closed)| *closed && geometry::inside(q, line)) {
                        return Some((path.id.clone(), None));
                    }
                }
            }
        }
        None
    }

    /// The topmost path or glyph of the page that direct selection can
    /// reshape with its line at `q`: its id, and where on it (stroke,
    /// segment, how far along).
    fn shape_at(&self, q: P) -> Option<(String, (usize, usize, f32))> {
        let label = self.page_label()?;
        let page = self.model.page(&label)?;
        let reach = GRIP / self.view.zoom;
        for layer in page.layers.iter().rev().filter(|l| !l.locked && !l.hidden) {
            for object in layer.objects.iter().rev().filter(|o| !o.locked() && !o.hidden()) {
                let Some(shape) = editable_shape(object, &self.reports) else { continue };
                if let Some((s, g, t, d)) = shape.nearest(q) {
                    if d <= reach {
                        return Some((object.id().to_string(), (s, g, t)));
                    }
                }
            }
        }
        None
    }

    /// The last run's reports of objects `ids`.
    fn reports_of<'a>(&self, ids: impl IntoIterator<Item = &'a String>) -> BTreeMap<String, ObjectReport> {
        ids.into_iter().filter_map(|id| self.reports.get(id).map(|r| (id.clone(), r.clone()))).collect()
    }

    pub(crate) fn direct_down(&mut self, at: [f32; 2], keys: Keys, clicks: usize, window: &mut Window, cx: &mut Context<Editor>) {
        window.focus(&self.page_focus, cx);
        let Some(label) = self.page_label() else { return };
        if self.model.broken.is_some() {
            return;
        }
        let q = self.view.to_page(at);
        let mut marquee = None;
        let mut clicked = None;
        let mut pull = None;
        if let Some((id, part)) = self.part_at(q) {
            let held = (id.clone(), part);
            if let (true, Part::Anchor(s, i)) = (keys.alt, part) {
                pull = Some((id.clone(), s, i));
                self.parts = vec![held];
            } else if keys.shift {
                match self.parts.iter().position(|p| *p == held) {
                    Some(i) => {
                        self.parts.remove(i);
                    }
                    None => self.parts.push(held),
                }
            } else if self.parts.contains(&held) {
                clicked = Some(held);
            } else {
                self.parts = vec![held];
            }
        } else if let Some((id, corner)) = self.shown_boxes().into_iter().find_map(|(id, c)| (0..4).find(|i| dist(c[*i], q) <= GRIP / self.view.zoom).map(|i| (id, i))) {
            // A box frame's corner: the box becomes a path to reshape.
            let Some(path) = self.reshape_box(&label, &id, cx) else { return };
            self.parts = vec![(path, Part::Anchor(0, corner))];
        } else if let Some((id, (s, g, t))) = self.shape_at(q) {
            if clicks >= 2 && self.selection.contains(&id) {
                // A new anchor where it's double-clicked.
                let mut added = None;
                self.change_path_shape(&label, &id, "Add Anchor", None, cx, |shape| added = Some(shape.split(s, g, t)));
                self.parts = added.map(|part| vec![(id, part)]).unwrap_or_default();
                cx.notify();
                return;
            }
            if keys.shift {
                if !self.selection.contains(&id) {
                    self.selection.push(id.clone());
                }
            } else {
                self.selection = vec![id.clone()];
                self.parts.clear();
            }
            // The whole path held, to drag.
            let anchors = self.model.object(&label, &id).and_then(|(_, o)| editable_shape(o, &self.reports));
            for (part, _) in anchors.map(|s| s.anchors()).unwrap_or_default() {
                if !self.parts.contains(&(id.clone(), part)) {
                    self.parts.push((id.clone(), part));
                }
            }
        } else if let Some(id) = crate::select::pick(self.model.page(&label).unwrap_or(&PageLayers::default()), &self.reports, q, self.view.zoom) {
            self.selection = vec![id];
            self.parts.clear();
            self.fields.dirty = true;
            cx.notify();
            return;
        } else {
            if !keys.shift {
                self.parts.clear();
                self.selection.clear();
            }
            marquee = Some(self.parts.clone());
        }
        self.fields.dirty = true;
        self.direct = Some(DirectDrag {
            from: q,
            to: q,
            from_view: at,
            keys,
            moved: false,
            label,
            pages: self.model.pages.clone(),
            text: self.model.text().map(str::to_string),
            marquee,
            clicked,
            pull,
        });
        cx.notify();
    }

    pub(crate) fn direct_move(&mut self, at: [f32; 2], keys: Keys, cx: &mut Context<Editor>) {
        let q = self.view.to_page(at);
        let Some(drag) = &mut self.direct else { return };
        drag.to = q;
        drag.keys = keys;
        if !drag.moved {
            if dist(at, drag.from_view) < DRAG_START {
                return;
            }
            drag.moved = true;
            drag.clicked = None;
        }
        self.direct_update(cx);
    }

    /// Show what the drag's done: the parts a marquee takes hold of, or
    /// the parts where it's taken them, run.
    fn direct_update(&mut self, cx: &mut Context<Editor>) {
        let Some(drag) = &self.direct else { return };
        let Some(page) = drag.pages.get(&drag.label) else { return };
        if let Some(had) = &drag.marquee {
            let [x, y, w, h] = crate::objects::rect_between(drag.from, drag.to);
            let mut parts = had.clone();
            let mut selection = if drag.keys.shift { self.selection.clone() } else { Vec::new() };
            for layer in page.layers.iter().filter(|l| !l.locked && !l.hidden) {
                for object in layer.objects.iter().filter(|o| !o.locked() && !o.hidden()) {
                    let Some(shape) = editable_shape(object, &self.reports) else { continue };
                    let id = object.id().to_string();
                    for (part, q) in shape.anchors() {
                        if q[0] >= x && q[0] <= x + w && q[1] >= y && q[1] <= y + h {
                            let held = (id.clone(), part);
                            if !parts.contains(&held) {
                                parts.push(held);
                            }
                            if !selection.contains(&id) {
                                selection.push(id.clone());
                            }
                        }
                    }
                }
            }
            self.parts = parts;
            self.selection = selection;
            self.fields.dirty = true;
            cx.notify();
            return;
        }
        let by = [drag.to[0] - drag.from[0], drag.to[1] - drag.from[1]];
        let smooth = !drag.keys.alt;
        let (pull, to) = (drag.pull.clone(), drag.to);
        let mut pages = drag.pages.clone();
        let Some(page) = pages.get_mut(&drag.label) else { return };
        for object in page.layers.iter_mut().filter(|l| !l.locked).flat_map(|l| l.objects.iter_mut()) {
            let id = object.id().to_string();
            let held: Vec<Part> = self.parts.iter().filter(|(i, _)| *i == id).map(|(_, part)| *part).collect();
            if held.is_empty() || object.locked() {
                continue;
            }
            match &pull {
                Some((pulled, s, i)) if *pulled == id => {
                    let Some(mut shape) = editable_shape(object, &self.reports) else { continue };
                    shape.pull(*s, *i, to);
                    set_editable_shape(object, &shape, &self.reports);
                }
                Some(_) => {}
                None => move_parts(object, &held, by, smooth, &self.reports),
            }
        }
        if self.model.set_pages(pages).is_some() {
            self.run(cx);
        }
        cx.notify();
    }

    pub(crate) fn direct_up(&mut self, at: [f32; 2], keys: Keys, cx: &mut Context<Editor>) {
        if self.direct.as_ref().is_some_and(|d| d.moved) {
            self.direct_move(at, keys, cx);
        }
        let Some(drag) = self.direct.take() else { return };
        if let (false, Some((id, s, i))) = (drag.moved, &drag.pull) {
            let (s, i) = (*s, *i);
            self.change_path_shape(&drag.label, id, "Make Corner", None, cx, |shape| shape.corner(s, i));
        } else if drag.moved && drag.marquee.is_none() {
            let after = self.model.text().map(str::to_string);
            if after != drag.text {
                let step = if drag.pull.is_some() { "Make Smooth" } else { "Move Anchors" };
                self.history.push(step, vec![FileChange { path: self.model.path.clone(), before: drag.text, after }], None);
                self.schedule_save(cx);
                self.fields.dirty = true;
            }
        } else if let Some(held) = drag.clicked {
            self.parts = vec![held];
        }
        cx.notify();
    }

    /// Put back what a direct drag's moved, and stop it.
    pub(crate) fn cancel_direct(&mut self, cx: &mut Context<Editor>) -> bool {
        let Some(drag) = self.direct.take() else { return false };
        if drag.moved && drag.marquee.is_none() {
            self.model.restore(drag.text);
            self.run(cx);
        }
        cx.notify();
        true
    }

    /// Change path or glyph `id`'s shape on page `label` with `change`.
    fn change_path_shape(&mut self, label: &str, id: &str, step: &str, merge: Option<&str>, cx: &mut Context<Editor>, change: impl FnOnce(&mut Shape)) {
        let id = id.to_string();
        let reports = self.reports_of([&id]);
        self.change_page(label, step, merge, cx, |page| {
            if let Some(object) = page.layers.iter_mut().flat_map(|l| l.objects.iter_mut()).find(|o| o.id() == id) {
                if let Some(mut shape) = editable_shape(object, &reports) {
                    change(&mut shape);
                    set_editable_shape(object, &shape, &reports);
                }
            }
        });
    }

    /// Move the parts held `by`, as the arrows do.
    pub(crate) fn nudge_parts(&mut self, by: [f32; 2], cx: &mut Context<Editor>) -> bool {
        if self.tool != Tool::Direct || self.parts.is_empty() || self.direct.is_some() {
            return false;
        }
        let Some(label) = self.page_label() else { return true };
        let parts = self.parts.clone();
        let reports = self.reports_of(parts.iter().map(|(id, _)| id));
        self.change_page(&label, "Nudge Anchors", Some("nudge-anchors"), cx, |page| {
            for object in page.layers.iter_mut().filter(|l| !l.locked).flat_map(|l| l.objects.iter_mut()) {
                let id = object.id().to_string();
                let held: Vec<Part> = parts.iter().filter(|(i, _)| *i == id).map(|(_, part)| *part).collect();
                if !held.is_empty() && !object.locked() {
                    move_parts(object, &held, by, true, &reports);
                }
            }
        });
        true
    }

    /// Take away the anchors held: a path or glyph left with none goes.
    pub(crate) fn delete_parts(&mut self, cx: &mut Context<Editor>) -> bool {
        if self.tool != Tool::Direct || !self.parts.iter().any(|(_, p)| matches!(p, Part::Anchor(..))) || self.direct.is_some() {
            return false;
        }
        let Some(label) = self.page_label() else { return true };
        let parts = std::mem::take(&mut self.parts);
        let reports = self.reports_of(parts.iter().map(|(id, _)| id));
        let mut gone = Vec::new();
        self.change_page(&label, "Delete Anchors", None, cx, |page| {
            for layer in page.layers.iter_mut().filter(|l| !l.locked) {
                layer.objects.retain_mut(|object| {
                    let id = object.id().to_string();
                    let held: Vec<Part> = parts.iter().filter(|(i, _)| *i == id).map(|(_, part)| *part).collect();
                    if held.is_empty() || object.locked() {
                        return true;
                    }
                    let Some(shape) = editable_shape(object, &reports) else { return true };
                    let left = shape.without(&held);
                    if left.is_empty() {
                        gone.push(id);
                        return false;
                    }
                    set_editable_shape(object, &left, &reports);
                    true
                });
            }
        });
        self.selection.retain(|id| !gone.contains(id));
        true
    }

    /// Drop parts held of paths that aren't selected, or that are gone.
    pub(crate) fn keep_parts(&mut self) {
        let shown = self.shown_paths();
        self.parts.retain(|(id, part)| shown.iter().any(|(s, shape)| s == id && shape.get(*part).is_some()));
    }

    pub(crate) fn direct_marks(&self, color: Hsla) -> Vec<Mark> {
        let faint = Hsla { a: 0.55, ..color };
        let mut marks = Vec::new();
        for (_, corners) in self.shown_boxes() {
            marks.push(Mark::Line { points: corners.to_vec(), closed: true, color, width: 1.0 });
            for at in corners {
                marks.push(Mark::Grip { at, size: 6.0, fill: white(), border: color });
            }
        }
        for (id, shape) in self.shown_paths() {
            marks.extend(outline(&shape, color, 1.0));
            let held = |part: Part| self.parts.iter().any(|(i, p)| *i == id && *p == part);
            for (part, at, from) in shape.controls() {
                if from.iter().any(|a| dist(*a, at) < 1e-3) {
                    // A handle with no length: a corner's.
                    continue;
                }
                for anchor in from {
                    marks.push(Mark::Line { points: vec![anchor, at], closed: false, color: faint, width: 1.0 });
                }
                marks.push(Mark::Dot { at, radius: 3.0, fill: if held(part) { color } else { white() }, border: color });
            }
            for (part, at) in shape.anchors() {
                marks.push(Mark::Grip { at, size: 6.0, fill: if held(part) { color } else { white() }, border: color });
            }
        }
        if let Some(drag) = self.direct.as_ref().filter(|d| d.moved && d.marquee.is_some()) {
            marks.push(Mark::Box { rect: crate::objects::rect_between(drag.from, drag.to), fill: Hsla { a: 0.08, ..color }, border: faint });
        }
        marks
    }

    /// What the pen and direct selection do with the pointer.
    pub(crate) fn path_pointer(&mut self, pointer: &crate::page_view::Pointer, window: &mut Window, cx: &mut Context<Editor>) {
        use crate::page_view::Pointer;
        match (self.tool, pointer) {
            (Tool::Pen, Pointer::Down { at, .. }) => self.pen_down(*at, window, cx),
            (Tool::Pen, Pointer::Move { at, pressed: true, .. }) => self.pen_move(*at, cx),
            (Tool::Pen, Pointer::Move { at, pressed: false, .. }) => {
                if self.placing.as_ref().is_some_and(|p| matches!(p, Placing::Pen(PenPath { press: Some(_), .. }))) {
                    // Let go outside the window.
                    self.pen_up(*at, cx)
                } else {
                    self.pen_hover(*at, cx)
                }
            }
            (Tool::Pen, Pointer::Up { at, .. }) => self.pen_up(*at, cx),
            (_, Pointer::Down { at, keys, clicks }) => self.direct_down(*at, *keys, *clicks, window, cx),
            (_, Pointer::Move { at, keys, pressed: true }) => self.direct_move(*at, *keys, cx),
            (_, Pointer::Move { at, keys, pressed: false }) => {
                if self.direct.is_some() {
                    self.direct_up(*at, *keys, cx)
                } else if self.cursor != CursorStyle::Arrow {
                    self.cursor = CursorStyle::Arrow;
                    cx.notify();
                }
            }
            (_, Pointer::Up { at, keys }) => self.direct_up(*at, *keys, cx),
        }
    }

    // The inspector's section for a path.

    /// The path selected, if one alone is.
    pub(crate) fn selected_path(&self) -> Option<&PathObject> {
        let [id] = self.selection.as_slice() else { return None };
        let label = self.page_label()?;
        match self.model.object(&label, id)?.1 {
            Object::Path(path) => Some(path),
            _ => None,
        }
    }

    /// Change the selected path with `change`.
    pub(crate) fn edit_path(&mut self, step: &str, cx: &mut Context<Editor>, change: impl FnOnce(&mut PathObject)) {
        let Some(id) = self.selected_path().map(|p| p.id.clone()) else { return };
        let Some(label) = self.page_label() else { return };
        self.change_page(&label, step, None, cx, |page| {
            if let Some(Object::Path(path)) = page.layers.iter_mut().flat_map(|l| l.objects.iter_mut()).find(|o| o.id() == id) {
                change(path);
            }
        });
    }

    /// The pen of the path or glyph selected, if one alone is, and its id.
    pub(crate) fn selected_pen(&self) -> Option<(String, Pen)> {
        let [id] = self.selection.as_slice() else { return None };
        let label = self.page_label()?;
        match self.model.object(&label, id)?.1 {
            Object::Path(path) => Some((path.id.clone(), path.pen.clone())),
            Object::Glyph(glyph) => Some((glyph.id.clone(), glyph.pen.clone())),
            _ => None,
        }
    }

    /// Change the selected path's or glyph's pen with `change`.
    pub(crate) fn edit_pen(&mut self, step: &str, cx: &mut Context<Editor>, change: impl FnOnce(&mut Pen)) {
        let Some((id, _)) = self.selected_pen() else { return };
        let Some(label) = self.page_label() else { return };
        self.change_page(&label, step, None, cx, |page| match page.layers.iter_mut().flat_map(|l| l.objects.iter_mut()).find(|o| o.id() == id) {
            Some(Object::Path(path)) => change(&mut path.pen),
            Some(Object::Glyph(glyph)) => change(&mut glyph.pen),
            _ => {}
        });
    }

    fn pen_field_entered(&mut self, brush: bool, value: String, cx: &mut Context<Editor>) {
        let Some((_, pen)) = self.selected_pen() else { return };
        if brush {
            let now = pen.brush_size;
            match crate::frames::number_or_none(&value) {
                Ok(n) if n != now && n != Some(0.0) => self.edit_pen("Change Brush", cx, |p| p.brush_size = n),
                Ok(_) => {}
                Err(()) => self.pen_fields.showing = None,
            }
        } else {
            let now = pen.color.clone();
            match crate::frames::colour_or_none(&value) {
                Ok(c) if c != now => self.edit_pen("Change Ink", cx, |p| p.color = c),
                Ok(_) => {}
                Err(()) => self.pen_fields.showing = None,
            }
        }
        cx.notify();
    }

    /// Give the selected path text along it, ready to be typed over.
    pub(crate) fn add_path_text(&mut self, window: &mut Window, cx: &mut Context<Editor>) {
        if self.selected_path().is_none_or(|p| p.text.is_some()) {
            return;
        }
        self.edit_path("Text on Path", cx, |path| {
            path.text = Some(TextBody { body: Some(crate::frames::PLACEHOLDER.to_string()), ..TextBody::default() })
        });
        self.focus_body(window, cx);
    }

    /// Show the selected path's or glyph's pen in the fields that aren't
    /// being typed in, when it's another's or has changed.
    pub(crate) fn refresh_pen_fields(&mut self, window: &mut Window, cx: &mut Context<Editor>) {
        if self.pen_fields.styles != self.names.styles {
            let styles = self.names.styles.clone();
            self.pen_fields.style.update(cx, |state, cx| state.set_items(styles.clone(), window, cx));
            self.pen_fields.styles = styles;
            self.pen_fields.showing = None;
        }
        let Some((id, pen)) = self.selected_pen() else {
            self.pen_fields.showing = None;
            return;
        };
        let other = self.pen_fields.showing.as_deref() != Some(id.as_str());
        for (state, value) in [(self.pen_fields.color.clone(), pen.color.clone().unwrap_or_default()), (self.pen_fields.brush.clone(), pen.brush_size.map_or(String::new(), crate::frames::shown_number))] {
            let focused = Focusable::focus_handle(state.read(cx), cx).is_focused(window);
            if (other || !focused) && state.read(cx).value().as_ref() != value {
                state.update(cx, |state, cx| state.set_value(value, window, cx));
            }
        }
        let style = pen.style.clone();
        if self.pen_fields.style.read(cx).selected_value() != Some(&style) {
            self.pen_fields.style.update(cx, |state, cx| state.set_selected_value(&style, window, cx));
        }
        self.pen_fields.showing = Some(id);
    }

    /// The pen's fields: its style (with a button to edit it), ink and
    /// brush size.
    pub(crate) fn pen_rows(&self, style: String, cx: &mut Context<Editor>) -> Div {
        let muted = cx.theme().muted_foreground;
        let prefix = |text: &'static str| div().text_xs().text_color(muted).child(text);
        v_flex()
            .gap_2()
            .child(h_flex().gap_1().child(div().flex_1().min_w_0().child(Select::new(&self.pen_fields.style).small())).child(self.edit_style_button("edit-pen-style", style, cx)))
            .child(
                h_flex()
                    .gap_2()
                    .child(div().flex_1().child(Input::new(&self.pen_fields.color).small().prefix(prefix("Ink"))))
                    .child(div().flex_1().child(Input::new(&self.pen_fields.brush).small().prefix(prefix("Brush")))),
            )
    }

    pub(crate) fn path_section(&self, cx: &mut Context<Editor>) -> Option<AnyElement> {
        let path = self.selected_path()?;
        let theme = cx.theme();
        let (muted, border) = (theme.muted_foreground, theme.border);
        let label = |text: &'static str| div().text_xs().text_color(muted).child(text);
        let prefix = |text: &'static str| div().text_xs().text_color(muted).child(text);
        let (drawn, closed) = (path.drawn, Shape::parse(&path.d).is_ok_and(|s| s.closed()));
        let mut section = v_flex()
            .gap_2()
            .pt_2()
            .border_t_1()
            .border_color(border)
            .child(label("Pen"))
            .child(
                Checkbox::new("drawn").label("Drawn").checked(drawn).small().on_click(cx.listener(move |this, checked: &bool, _, cx| {
                    let checked = *checked;
                    this.edit_path(if checked { "Draw Path" } else { "Don't Draw Path" }, cx, |p| p.drawn = checked);
                })),
            )
            .child(self.pen_rows(path.pen.style.clone(), cx))
            .child(
                Checkbox::new("closed").label("Closed").checked(closed).small().on_click(cx.listener(move |this, checked: &bool, _, cx| {
                    let checked = *checked;
                    this.edit_path(if checked { "Close Path" } else { "Open Path" }, cx, |p| {
                        if let Ok(mut shape) = Shape::parse(&p.d) {
                            shape.set_closed(checked);
                            p.d = shape.data();
                        }
                    });
                })),
            );
        let mut text_part = v_flex().gap_2().pt_2().border_t_1().border_color(border).child(label("Text on it"));
        match &path.text {
            None => {
                text_part = text_part.child(
                    h_flex().child(
                        Button::new("add-path-text")
                            .label("Add text along it")
                            .small()
                            .outline()
                            .on_click(cx.listener(|this, _, window, cx| this.add_path_text(window, cx))),
                    ),
                );
            }
            Some(text) => {
                text_part = text_part.children(self.link_section(cx));
                if text.content.is_none() {
                    text_part = text_part.child(Textarea::new(&self.text_fields.body).small());
                }
                let mode = text.mode.unwrap_or(PathTextMode::Along);
                text_part = text_part
                    .child(h_flex().gap_1().child(div().flex_1().min_w_0().child(Select::new(&self.text_fields.style).small())).child(self.edit_style_button("edit-path-text-style", text.style.clone(), cx)))
                    .child(
                        h_flex()
                            .gap_2()
                            .child(div().flex_1().child(Input::new(&self.text_fields.size).small().prefix(prefix("Size"))))
                            .child(div().flex_1().child(Input::new(&self.text_fields.color).small().prefix(prefix("Ink")))),
                    )
                    .child(
                        ButtonGroup::new("mode")
                            .xsmall()
                            .outline()
                            .children(MODES.iter().enumerate().map(|(i, (name, value))| Button::new(("mode", i)).label(*name).selected(mode == *value)))
                            .on_click(cx.listener(|this, clicked: &Vec<usize>, _, cx| {
                                if let Some((_, value)) = clicked.first().and_then(|i| MODES.get(*i)) {
                                    let value = *value;
                                    this.edit_path("Text Mode", cx, |p| {
                                        if let Some(text) = &mut p.text {
                                            text.mode = (value != PathTextMode::Along).then_some(value);
                                        }
                                    });
                                }
                            })),
                    )
                    .child(
                        h_flex().child(
                            Button::new("remove-path-text")
                                .label("Take the text off")
                                .small()
                                .ghost()
                                .on_click(cx.listener(|this, _, _, cx| this.edit_path("Take Text Off", cx, |p| p.text = None))),
                        ),
                    );
            }
        }
        section = section.child(text_part);
        Some(section.into_any_element())
    }
}
