//! What's placed on the page, and how it's changed: the select tool's
//! gestures, the marks drawn over the page, the Layers panel, the
//! inspector's fields, and the edits file's undo, redo and saving.

use std::collections::{BTreeMap, HashSet};
use std::time::Duration;

use gpui_kit::component::button::{Button, ButtonVariants};
use gpui_kit::component::input::{Input, InputEvent, InputState};
use gpui_kit::component::{h_flex, v_flex, ActiveTheme, Disableable, IconName, Sizable};
use gpui_kit::prelude::*;
use gpui_kit::*;
use scribe::journal::affine::Affine;
use scribe::journal::rhaientries::{Frame, Layer, Object, ObjectReport, PageLayers};

use crate::app::Editor;
use crate::geometry::{self, apply, map_objects, v, P};
use crate::model::{self, FileChange};
use crate::page_view::{Mark, Pointer};
use crate::select::{self, drag_map, grip_at, Gesture, Grip, Keys, SelectionFrame};
use crate::worker::{Level, Message};

actions!(
    journaledit,
    [
        Undo, Redo, Delete, Duplicate, SelectAll, Deselect, BringForward, SendBackward, BringToFront, SendToBack, NudgeLeft, NudgeRight, NudgeUp,
        NudgeDown, NudgeLeftFar, NudgeRightFar, NudgeUpFar, NudgeDownFar, FlipAcross, FlipDown, UseSelect, UseDirect, UsePen, UseText,
        UseRegion, UseGlyph, UseIllustration, PickRegionAgain, FinishPath
    ]
);

/// How long after a change the edits file is saved.
const SAVE_AFTER: Duration = Duration::from_millis(300);
/// How far the pointer goes, in logical pixels, before a press is a drag.
pub(crate) const DRAG_START: f32 = 3.0;
/// How far the arrows nudge, in page units, and with ⇧.
const NUDGE: f32 = 1.0;
const NUDGE_FAR: f32 = 10.0;
/// How far a copy is put from what it's a copy of, in page units.
const DUPLICATE_OFFSET: f32 = 10.0;

/// The selection's colour, over the page.
pub(crate) fn selection_color() -> Hsla {
    hsla(212.0 / 360.0, 0.9, 0.52, 1.0)
}

pub fn bind_keys(cx: &mut App) {
    let page = Some("PageView");
    // The glyph tool takes letters for glyphs.
    let letters = Some("PageView && !GlyphTool");
    cx.bind_keys([
        KeyBinding::new("cmd-z", Undo, Some("Editor")),
        KeyBinding::new("cmd-shift-z", Redo, Some("Editor")),
        KeyBinding::new("backspace", Delete, page),
        KeyBinding::new("delete", Delete, page),
        KeyBinding::new("cmd-d", Duplicate, page),
        KeyBinding::new("cmd-a", SelectAll, page),
        KeyBinding::new("escape", Deselect, page),
        KeyBinding::new("cmd-]", BringForward, page),
        KeyBinding::new("cmd-[", SendBackward, page),
        KeyBinding::new("cmd-shift-]", BringToFront, page),
        KeyBinding::new("cmd-shift-[", SendToBack, page),
        KeyBinding::new("left", NudgeLeft, page),
        KeyBinding::new("right", NudgeRight, page),
        KeyBinding::new("up", NudgeUp, page),
        KeyBinding::new("down", NudgeDown, page),
        KeyBinding::new("shift-left", NudgeLeftFar, page),
        KeyBinding::new("shift-right", NudgeRightFar, page),
        KeyBinding::new("shift-up", NudgeUpFar, page),
        KeyBinding::new("shift-down", NudgeDownFar, page),
        KeyBinding::new("v", UseSelect, letters),
        KeyBinding::new("a", UseDirect, letters),
        KeyBinding::new("p", UsePen, letters),
        KeyBinding::new("enter", FinishPath, page),
        KeyBinding::new("t", UseText, letters),
        KeyBinding::new("r", UseRegion, letters),
        KeyBinding::new("g", UseGlyph, letters),
        KeyBinding::new("i", UseIllustration, letters),
    ]);
}

pub fn edit_menu() -> Menu {
    Menu {
        name: "Edit".into(),
        items: vec![
            MenuItem::action("Undo", Undo),
            MenuItem::action("Redo", Redo),
            MenuItem::separator(),
            MenuItem::action("Duplicate", Duplicate),
            MenuItem::action("Delete", Delete),
            MenuItem::separator(),
            MenuItem::action("Select All", SelectAll),
            MenuItem::action("Deselect", Deselect),
            MenuItem::separator(),
            MenuItem::action("Bring Forward", BringForward),
            MenuItem::action("Bring to Front", BringToFront),
            MenuItem::action("Send Backward", SendBackward),
            MenuItem::action("Send to Back", SendToBack),
            MenuItem::separator(),
            MenuItem::action("Flip Left to Right", FlipAcross),
            MenuItem::action("Flip Top to Bottom", FlipDown),
        ],
        disabled: false,
    }
}

/// What the pointer does on the page.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Tool {
    /// Select, move, resize, turn and skew what's placed.
    Select,
    /// Take hold of a path's anchors and handles.
    Direct,
    /// Draw a path: click for corners, drag for curves.
    Pen,
    /// Drag a box for text, or click for one of a set size; click a path
    /// for text along it, inside a closed one for a frame that follows it.
    Text,
    /// Press on free space for a frame that fills it: drag right for more
    /// margin, left for less.
    Region,
    /// Click to place the glyph picked in the inspector; type a character
    /// to pick its glyph.
    Glyph,
    /// Click to place the illustration picked in the Illustrations tab.
    Illustration,
}

impl Tool {
    pub const ALL: [(Tool, &'static str, &'static str); 7] = [
        (Tool::Select, "Select", "Select (V): click or drag round what's placed; drag it to move it, its grips to resize, just outside a corner to turn it, ⌘ and an edge to slant it"),
        (Tool::Direct, "Direct", "Direct selection (A): drag a path's anchors and handles (⌥ breaks a smooth one), ⌥-drag an anchor for a curve, ⌥-click it for a corner, ⌫ takes anchors away, double-click the path to add one"),
        (Tool::Pen, "Pen", "Pen (P): click for corners, drag for curves; click the first anchor to close the path, Enter or Esc to finish it"),
        (Tool::Text, "Text", "Text (T): drag a box for text, or click for one; click a path for text along it, inside a closed path for text that fills it"),
        (Tool::Region, "Region", "Region (R): press on free space for a frame that fills it; drag right for more margin, left for less"),
        (Tool::Glyph, "Glyph", "Glyph (G): click to place the glyph picked in the inspector; type a character to pick its glyph, Esc to put the tool down"),
        (Tool::Illustration, "Illustration", "Illustration (I): click to place the illustration picked in the Illustrations tab"),
    ];
}

/// What the left panel shows.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum LeftTab {
    Pages,
    Layers,
    Content,
    Styles,
    Glyphs,
    Illustrations,
}

/// A press on the page, and the drag it's become.
pub struct Dragging {
    pub gesture: Gesture,
    /// Where it started and where it's got to, in page units; where it
    /// started in the view.
    pub from: P,
    pub to: P,
    pub from_view: [f32; 2],
    pub keys: Keys,
    /// Whether it's gone far enough to be a drag, not a click.
    pub moved: bool,
    /// The page it's on, and the pages and the edits file as they were.
    pub label: String,
    pub pages: BTreeMap<String, PageLayers>,
    pub text: Option<String>,
    /// The selection's frame, and what the run said of each object, as
    /// they were.
    pub frame: Option<SelectionFrame>,
    pub reports: BTreeMap<String, ObjectReport>,
    /// The selection as it was, for a marquee that adds to it.
    pub selected: Vec<String>,
    /// An object of several selected, pressed: selected alone if it's a
    /// click.
    pub clicked: Option<String>,
}

impl Dragging {
    /// The map of the page the drag makes of what it moves, if it moves
    /// anything.
    fn map(&self) -> Option<Affine> {
        if !self.moved || matches!(self.gesture, Gesture::Marquee { .. }) {
            return None;
        }
        Some(drag_map(&self.gesture, self.frame.as_ref()?, self.from, self.to, self.keys))
    }
}

/// The inspector's fields for where the selection is.
pub struct Fields {
    pub inputs: Vec<Entity<InputState>>,
    /// Set when the selection, or what it's drawn as, changes, so the
    /// fields show it at the next frame.
    pub dirty: bool,
    /// What they showed last, to tell what's changed.
    pub shown: Option<[f32; 6]>,
    /// The layer being renamed, and its name's field.
    pub rename: Option<(String, Entity<InputState>, Subscription)>,
    _subscriptions: Vec<Subscription>,
}

pub const FIELD_NAMES: [&str; 6] = ["X", "Y", "W", "H", "Turn", "Skew"];
const FIELD_TIPS: [&str; 6] = [
    "Where its top left corner is, across",
    "Where its top left corner is, down",
    "How wide it is, along its own top edge",
    "How tall it is, along its own side",
    "How far it's turned, in degrees, clockwise",
    "How far it's slanted, in degrees",
];

impl Fields {
    pub fn new(window: &mut Window, cx: &mut Context<Editor>) -> Fields {
        let mut subscriptions = Vec::new();
        let inputs = (0..FIELD_NAMES.len())
            .map(|i| {
                let state = cx.new(|cx| InputState::new(window, cx));
                subscriptions.push(cx.subscribe_in(&state, window, move |editor: &mut Editor, _, event: &InputEvent, window, cx| {
                    if matches!(event, InputEvent::PressEnter { .. } | InputEvent::Blur) {
                        editor.field_entered(i, window, cx);
                    }
                }));
                state
            })
            .collect();
        Fields { inputs, dirty: true, shown: None, rename: None, _subscriptions: subscriptions }
    }
}

/// A frame's place as the fields give it: its top left corner, its width
/// and height along its own sides, its turn and its skew.
fn frame_values(frame: &SelectionFrame) -> [f32; 6] {
    let (turn, skew, [sx, sy]) = geometry::decompose(&frame.placing());
    let [_, _, w, h] = frame.local;
    let [x, y] = frame.corners[0];
    [x, y, w * sx, h * sy, turn, skew]
}

/// The map that puts box `local` where `values` say.
fn placing_of(local: [f32; 4], values: [f32; 6]) -> Affine {
    let [x, y, w, h] = local;
    let [px, py, pw, ph, turn, skew] = values;
    let sx = if w.abs() < 1e-6 { 1.0 } else { pw / w };
    let sy = if h.abs() < 1e-6 { 1.0 } else { ph / h };
    Affine::translate(v([-x, -y]))
        .then(&Affine::scale(sx, sy))
        .then(&Affine::skew(skew))
        .then(&Affine::rotate(turn))
        .then(&Affine::translate(v([px, py])))
}

/// The map of the page that takes `frame` to where `values` say; turned
/// or skewed (field `changed` 4 or 5), about its middle.
fn field_map(frame: &SelectionFrame, values: [f32; 6], changed: usize) -> Option<Affine> {
    let placed = frame.placing();
    let target = placing_of(frame.local, values);
    let mut map = placed.inverse()?.then(&target);
    if changed >= 4 {
        let [x, y, w, h] = frame.local;
        let middle = [x + w / 2.0, y + h / 2.0];
        let (was, now) = (apply(&placed, middle), apply(&target, middle));
        map = map.then(&Affine::translate(v([was[0] - now[0], was[1] - now[1]])));
    }
    Some(map)
}

/// A field's number as it's shown: to a hundredth, without trailing
/// zeros.
fn number_text(x: f32) -> String {
    let rounded = (x * 100.0).round() / 100.0;
    let text = format!("{:.2}", if rounded == 0.0 { 0.0 } else { rounded });
    text.trim_end_matches('0').trim_end_matches('.').to_string()
}

/// A number typed into a field, a trailing unit (°) allowed.
fn parse_number(text: &str) -> Option<f32> {
    let n: f32 = text.trim().trim_end_matches('°').trim().parse().ok()?;
    n.is_finite().then_some(n)
}

/// An id none of `taken` is: `prefix` and the next number. It's taken.
fn fresh_id(taken: &mut HashSet<String>, prefix: &str) -> String {
    let id = (1..).map(|n| format!("{}{}", prefix, n)).find(|id| !taken.contains(id)).expect("a free id");
    taken.insert(id.clone());
    id
}

fn set_id(object: &mut Object, id: String) {
    match object {
        Object::Text(o) => o.id = id,
        Object::Path(o) => o.id = id,
        Object::Glyph(o) => o.id = id,
        Object::Illustration(o) => o.id = id,
    }
}

fn set_hidden(object: &mut Object, hidden: bool) {
    match object {
        Object::Text(o) => o.hidden = hidden,
        Object::Path(o) => o.hidden = hidden,
        Object::Glyph(o) => o.hidden = hidden,
        Object::Illustration(o) => o.hidden = hidden,
    }
}

fn set_locked(object: &mut Object, locked: bool) {
    match object {
        Object::Text(o) => o.locked = locked,
        Object::Path(o) => o.locked = locked,
        Object::Glyph(o) => o.locked = locked,
        Object::Illustration(o) => o.locked = locked,
    }
}

/// How the Layers panel names an object.
fn object_name(object: &Object) -> String {
    let short = |text: &str| {
        let line = text.lines().next().unwrap_or("").trim();
        if line.chars().count() > 28 { format!("{}…", line.chars().take(27).collect::<String>()) } else { line.to_string() }
    };
    match object {
        Object::Text(t) => {
            let frame = match &t.frame {
                Frame::Box(_) => "Text",
                Frame::Path(_) => "Text in a path",
                Frame::Region(_) => "Text in a region",
            };
            match (&t.text.content, &t.text.body) {
                (Some(content), _) => format!("{} · {}", frame, content),
                (None, Some(body)) if !body.trim().is_empty() => format!("{} · {}", frame, short(body)),
                _ => frame.to_string(),
            }
        }
        Object::Path(p) => match &p.text {
            Some(text) => format!("Path · text {}", text.mode.map_or("along", |m| m.name())),
            None => "Path".to_string(),
        },
        Object::Glyph(g) => format!("Glyph {} · {}", g.glyph, g.glyphset),
        Object::Illustration(i) => format!("Illustration · {}", i.name),
    }
}

/// The box between two points.
pub(crate) fn rect_between(a: P, b: P) -> [f32; 4] {
    [a[0].min(b[0]), a[1].min(b[1]), (a[0] - b[0]).abs(), (a[1] - b[1]).abs()]
}

impl Editor {
    pub(crate) fn page_label(&self) -> Option<String> {
        self.page_info().map(|page| page.label.clone())
    }

    /// The selection's frame, as the last run drew it.
    pub(crate) fn selection_frame(&self) -> Option<SelectionFrame> {
        select::frame(&self.selection, &self.reports)
    }

    /// Let go of what's selected that's gone, and of the layer to add to
    /// if it's gone.
    pub(crate) fn keep_selection(&mut self) {
        let label = self.page_label();
        let page = label.as_deref().and_then(|label| self.model.page(label));
        let has = |id: &str| page.is_some_and(|p| p.layers.iter().any(|l| l.objects.iter().any(|o| o.id() == id)));
        self.selection.retain(|id| has(id));
        if self.layer.as_ref().is_some_and(|layer| !page.is_some_and(|p| p.layers.iter().any(|l| l.id == *layer))) {
            self.layer = None;
        }
        self.keep_parts();
    }

    /// The selected objects that can be changed on the page: not locked,
    /// nor on a locked layer.
    fn movable(&self, page: &PageLayers) -> Vec<String> {
        page.layers
            .iter()
            .filter(|layer| !layer.locked)
            .flat_map(|layer| &layer.objects)
            .filter(|o| !o.locked() && self.selection.iter().any(|id| id == o.id()))
            .map(|o| o.id().to_string())
            .collect()
    }

    /// Change page `label`'s layers with `change`, as one step of the
    /// history named `step` (joined to the last if it has the same
    /// `merge` key and was moments ago), save it soon, and run.
    pub(crate) fn change_page(&mut self, label: &str, step: &str, merge: Option<&str>, cx: &mut Context<Editor>, change: impl FnOnce(&mut PageLayers)) {
        match self.model.edit_page(label, change) {
            Some(change) => {
                self.history.push(step, vec![change], merge);
                self.schedule_save(cx);
                self.keep_selection();
                self.fields.dirty = true;
                self.run(cx);
            }
            None => {
                if let Some(broken) = &self.model.broken {
                    self.say(Level::Error, format!("{}; nothing placed on its pages can be changed until it's mended", broken), cx);
                }
            }
        }
    }

    /// Show a problem of the editor's own.
    pub(crate) fn say(&mut self, level: Level, text: String, cx: &mut Context<Editor>) {
        let message = Message { level, text, file: Some(self.model.path.clone()), line: None };
        if !self.messages.iter().any(|m| m.text == message.text) {
            self.messages.push(message);
        }
        self.show_messages = true;
        cx.notify();
    }

    /// Save the edits file a moment from now, unless it's changed again.
    pub(crate) fn schedule_save(&mut self, cx: &mut Context<Editor>) {
        self.save = Some(cx.spawn(async move |this, cx| {
            cx.background_executor().timer(SAVE_AFTER).await;
            let _ = this.update(cx, |editor, cx| {
                editor.flush_save();
                cx.notify();
            });
        }));
    }

    /// Save the edits file now, if it's changed.
    pub(crate) fn flush_save(&mut self) {
        self.save = None;
        match self.model.save() {
            Ok(()) => self.own_messages.clear(),
            Err(err) => {
                let message = Message { level: Level::Error, text: format!("couldn't save it: {}", err), file: Some(self.model.path.clone()), line: None };
                self.messages.push(message.clone());
                self.own_messages = vec![message];
                self.show_messages = true;
            }
        }
    }

    pub(crate) fn undo(&mut self, _: &Undo, window: &mut Window, cx: &mut Context<Editor>) {
        if self.pen_undo(cx) || self.drag.is_some() || self.direct.is_some() {
            return;
        }
        let Some(step) = self.history.undo() else { return };
        let files: Vec<FileChange> = step.changes.clone();
        self.put_back(files.into_iter().map(|c| (c.path, c.before)).collect(), window, cx);
    }

    pub(crate) fn redo(&mut self, _: &Redo, window: &mut Window, cx: &mut Context<Editor>) {
        if self.drag.is_some() || self.direct.is_some() || self.placing.is_some() {
            return;
        }
        let Some(step) = self.history.redo() else { return };
        let files: Vec<FileChange> = step.changes.clone();
        self.put_back(files.into_iter().map(|c| (c.path, c.after)).collect(), window, cx);
    }

    /// Make each file as it says: the edits file through the model, others
    /// (content, another entry's edits) on disk.
    fn put_back(&mut self, files: Vec<(std::path::PathBuf, Option<String>)>, window: &mut Window, cx: &mut Context<Editor>) {
        let mut written = Vec::new();
        for (path, text) in files {
            if path == self.model.path {
                self.model.restore(text);
            } else if let Err(err) = model::write_file(&path, text.as_deref()) {
                self.say(Level::Error, format!("couldn't undo the change to {}: {}", path.display(), err), cx);
            } else {
                written.push((path, text));
            }
        }
        if !written.is_empty() {
            self.wrote(written, Some(window), cx);
        }
        self.keep_selection();
        self.fields.dirty = true;
        self.schedule_save(cx);
        self.run(cx);
    }

    /// Map what's selected by `affine` on the page.
    fn transform_selection(&mut self, affine: &Affine, step: &str, merge: Option<&str>, cx: &mut Context<Editor>) {
        let Some(label) = self.page_label() else { return };
        let Some(page) = self.model.page(&label) else { return };
        let ids = self.movable(page);
        if ids.is_empty() {
            return;
        }
        let reports = self.reports.clone();
        self.change_page(&label, step, merge, cx, |page| map_objects(page, &ids, &reports, affine));
    }

    /// The pointer over the page view.
    pub(crate) fn on_pointer(&mut self, pointer: &Pointer, window: &mut Window, cx: &mut Context<Editor>) {
        if let Pointer::Down { .. } = pointer {
            self.status_note = None;
        }
        if self.tool_pointer(pointer, window, cx) {
            return;
        }
        match *pointer {
            Pointer::Down { at, keys, .. } => self.pointer_down(at, keys, window, cx),
            Pointer::Move { at, keys, pressed } => self.pointer_move(at, keys, pressed, cx),
            Pointer::Up { at, keys } => self.pointer_up(at, keys, cx),
        }
    }

    fn pointer_down(&mut self, at: [f32; 2], keys: Keys, window: &mut Window, cx: &mut Context<Editor>) {
        window.focus(&self.page_focus, cx);
        let Some(label) = self.page_label() else { return };
        if self.model.broken.is_some() {
            return;
        }
        let (q, zoom) = (self.view.to_page(at), self.view.zoom);
        let grip = self.selection_frame().and_then(|frame| grip_at(&frame, q, zoom));
        let mut clicked = None;
        let gesture = match grip {
            Some(Grip::Turn(_)) => Gesture::Turn,
            Some(Grip::Edge(edge)) if keys.cmd && edge % 2 == 0 => Gesture::Skew(edge),
            Some(grip) => Gesture::Resize(grip),
            None => {
                let empty = PageLayers::default();
                let page = self.model.page(&label).unwrap_or(&empty);
                match select::pick(page, &self.reports, q, zoom) {
                    Some(id) => {
                        if keys.shift {
                            match self.selection.iter().position(|s| *s == id) {
                                Some(i) => {
                                    self.selection.remove(i);
                                }
                                None => self.selection.push(id),
                            }
                        } else if self.selection.contains(&id) {
                            clicked = Some(id);
                        } else {
                            self.selection = vec![id];
                        }
                        Gesture::Move
                    }
                    None => {
                        if !keys.shift {
                            self.selection.clear();
                        }
                        Gesture::Marquee { add: keys.shift }
                    }
                }
            }
        };
        if let Some(layer) = self.selection.last().and_then(|id| self.model.object(&label, id)).map(|(layer, _)| layer.id.clone()) {
            self.layer = Some(layer);
        }
        self.fields.dirty = true;
        self.drag = Some(Dragging {
            gesture,
            from: q,
            to: q,
            from_view: at,
            keys,
            moved: false,
            label,
            pages: self.model.pages.clone(),
            text: self.model.text().map(str::to_string),
            frame: self.selection_frame(),
            reports: self.reports.clone(),
            selected: self.selection.clone(),
            clicked,
        });
        cx.notify();
    }

    fn pointer_move(&mut self, at: [f32; 2], keys: Keys, pressed: bool, cx: &mut Context<Editor>) {
        let Some(drag) = &mut self.drag else {
            self.hover(at, keys, cx);
            return;
        };
        if !pressed {
            // Let go outside the window.
            self.pointer_up(at, keys, cx);
            return;
        }
        drag.to = self.view.to_page(at);
        drag.keys = keys;
        if !drag.moved {
            if (at[0] - drag.from_view[0]).hypot(at[1] - drag.from_view[1]) < DRAG_START {
                return;
            }
            drag.moved = true;
            drag.clicked = None;
        }
        self.drag_update(cx);
    }

    /// Show what the drag's done: the selection a marquee makes, or the
    /// objects where it's taken them, run.
    fn drag_update(&mut self, cx: &mut Context<Editor>) {
        let Some(drag) = &self.drag else { return };
        if let Gesture::Marquee { add } = drag.gesture {
            let rect = rect_between(drag.from, drag.to);
            let found = drag.pages.get(&drag.label).map_or_else(Vec::new, |page| select::in_box(page, &drag.reports, rect));
            let mut selection = if add { drag.selected.clone() } else { Vec::new() };
            for id in found {
                if !selection.contains(&id) {
                    selection.push(id);
                }
            }
            self.selection = selection;
            self.fields.dirty = true;
            cx.notify();
            return;
        }
        let Some(affine) = drag.map() else { return };
        let mut pages = drag.pages.clone();
        if let Some(page) = pages.get_mut(&drag.label) {
            let ids = self.movable(page);
            map_objects(page, &ids, &drag.reports, &affine);
        }
        if self.model.set_pages(pages).is_some() {
            self.run(cx);
        }
        cx.notify();
    }

    fn pointer_up(&mut self, at: [f32; 2], keys: Keys, cx: &mut Context<Editor>) {
        if let Some(drag) = &mut self.drag {
            if drag.moved {
                drag.to = self.view.to_page(at);
                drag.keys = keys;
            }
        }
        if self.drag.as_ref().is_some_and(|d| d.moved) {
            self.drag_update(cx);
        }
        let Some(drag) = self.drag.take() else { return };
        if drag.moved && !matches!(drag.gesture, Gesture::Marquee { .. }) {
            let after = self.model.text().map(str::to_string);
            if after != drag.text {
                let step = match drag.gesture {
                    Gesture::Resize(_) => "Resize",
                    Gesture::Turn => "Turn",
                    Gesture::Skew(_) => "Skew",
                    _ => "Move",
                };
                self.history.push(step, vec![FileChange { path: self.model.path.clone(), before: drag.text, after }], None);
                self.schedule_save(cx);
            }
        } else if let Some(id) = drag.clicked {
            self.selection = vec![id];
        }
        self.fields.dirty = true;
        cx.notify();
    }

    /// The cursor for what's under the pointer.
    fn hover(&mut self, at: [f32; 2], keys: Keys, cx: &mut Context<Editor>) {
        let [w, h] = self.view.size();
        let over = at[0] >= 0.0 && at[1] >= 0.0 && at[0] <= w && at[1] <= h;
        let grip = if over { self.selection_frame().and_then(|frame| grip_at(&frame, self.view.to_page(at), self.view.zoom)) } else { None };
        let cursor = match grip {
            Some(Grip::Corner(i)) if i % 2 == 0 => CursorStyle::ResizeUpLeftDownRight,
            Some(Grip::Corner(_)) => CursorStyle::ResizeUpRightDownLeft,
            Some(Grip::Edge(i)) if i % 2 == 0 && keys.cmd => CursorStyle::ResizeLeftRight,
            Some(Grip::Edge(i)) if i % 2 == 0 => CursorStyle::ResizeUpDown,
            Some(Grip::Edge(_)) => CursorStyle::ResizeLeftRight,
            Some(Grip::Turn(_)) => CursorStyle::Crosshair,
            None => CursorStyle::Arrow,
        };
        if cursor != self.cursor {
            self.cursor = cursor;
            cx.notify();
        }
    }

    /// What's drawn over the page: each selected object's outline, the
    /// selection's frame and its grips (where a drag is taking it), and a
    /// marquee.
    pub(crate) fn marks(&self) -> Vec<Mark> {
        let mut marks = Vec::new();
        let Some(label) = self.page_label() else { return marks };
        let color = selection_color();
        let faint = Hsla { a: 0.55, ..color };
        let live = self.drag.as_ref().and_then(Dragging::map);
        let reports = self.drag.as_ref().filter(|_| live.is_some()).map_or(&self.reports, |d| &d.reports);
        let placed = |q: P| live.as_ref().map_or(q, |affine| apply(affine, q));
        // Paths as they are now (the model has them where the drag's taken
        // them); everything else as it was drawn, taken along.
        if let Some(page) = self.model.page(&label) {
            for object in page.layers.iter().flat_map(|l| &l.objects).filter(|o| self.selection.iter().any(|id| id == o.id())) {
                match object {
                    Object::Path(path) => {
                        if let Ok(d) = path.d.parse::<scribe::journal::paths::StrokePath>() {
                            for (points, closed) in geometry::flatten(&d) {
                                marks.push(Mark::Line { points, closed, color, width: 1.0 });
                            }
                        }
                    }
                    _ if self.selection.len() > 1 => {
                        if let Some(c) = reports.get(object.id()).and_then(|r| r.corners) {
                            marks.push(Mark::Line { points: c.iter().map(|q| placed(*q)).collect(), closed: true, color: faint, width: 1.0 });
                        }
                    }
                    _ => {}
                }
            }
        }
        let frame = match &self.drag {
            Some(drag) if live.is_some() => drag.frame.clone(),
            _ if self.tool == Tool::Direct => None,
            _ => self.selection_frame(),
        };
        if self.tool == Tool::Direct {
            marks.extend(self.direct_marks(color));
        }
        if let Some(id) = &self.hover_path {
            if let Some((_, Object::Path(path))) = self.model.object(&label, id) {
                if let Ok(d) = path.d.parse::<scribe::journal::paths::StrokePath>() {
                    for (points, closed) in geometry::flatten(&d) {
                        marks.push(Mark::Line { points, closed, color, width: 2.0 });
                    }
                }
            }
        }
        if let Some(frame) = frame {
            let points: Vec<P> = frame.corners.iter().map(|q| placed(*q)).collect();
            marks.push(Mark::Line { points: points.clone(), closed: true, color, width: 1.0 });
            for (_, at) in select::grips(&points, self.view.zoom) {
                marks.push(Mark::Grip { at, size: 7.0, fill: white(), border: color });
            }
        }
        if let Some(drag) = self.drag.as_ref().filter(|d| d.moved && matches!(d.gesture, Gesture::Marquee { .. })) {
            marks.push(Mark::Box { rect: rect_between(drag.from, drag.to), fill: Hsla { a: 0.08, ..color }, border: faint });
        }
        // A selected frame's region or path, as the run found it, turned
        // as the frame is.
        if live.is_none() {
            for id in &self.selection {
                let Some(report) = self.reports.get(id) else { continue };
                let (Some(outline), Some(local), Some(corners)) = (&report.outline, report.local, report.corners) else { continue };
                let Ok(path) = outline.parse::<scribe::journal::paths::StrokePath>() else { continue };
                let placing = geometry::placing(local, &corners);
                for (points, closed) in geometry::flatten(&path) {
                    marks.push(Mark::Line { points: points.into_iter().map(|q| apply(&placing, q)).collect(), closed, color: faint, width: 1.0 });
                }
            }
        }
        // Text that doesn't fit its frame.
        for report in self.report.objects.iter().filter(|r| r.page == label && r.overflow.is_some_and(|n| n > 0)) {
            if let Some(corners) = report.corners {
                marks.push(Mark::Overflow { at: corners[2] });
            }
        }
        // Glyphs whose reshaping was dropped, their glyph having changed.
        for report in self.report.objects.iter().filter(|r| r.page == label && r.reshape_dropped) {
            if let Some(corners) = report.corners {
                marks.push(Mark::Flag { at: corners[1] });
            }
        }
        match &self.placing {
            Some(crate::frames::Placing::Box { from, to, moved: true, .. }) => {
                marks.push(Mark::Box { rect: rect_between(*from, *to), fill: Hsla { a: 0.05, ..color }, border: color });
            }
            Some(crate::frames::Placing::Pen(_)) => marks.extend(self.pen_marks(color)),
            None => marks.extend(self.thread_marks(color).0),
            Some(crate::frames::Placing::Region { at, outline, .. }) => {
                if let Some(path) = outline.as_ref().and_then(|d| d.parse::<scribe::journal::paths::StrokePath>().ok()) {
                    for (points, closed) in geometry::flatten(&path) {
                        marks.push(Mark::Line { points, closed, color, width: 1.5 });
                    }
                }
                marks.push(Mark::Grip { at: *at, size: 6.0, fill: color, border: white() });
            }
            _ => {}
        }
        marks
    }

    pub(crate) fn delete(&mut self, _: &Delete, _: &mut Window, cx: &mut Context<Editor>) {
        if self.delete_parts(cx) {
            return;
        }
        let Some(label) = self.page_label() else { return };
        let Some(page) = self.model.page(&label) else { return };
        let ids = self.movable(page);
        if ids.is_empty() || self.drag.is_some() {
            return;
        }
        self.change_page(&label, "Delete", None, cx, |page| {
            for layer in &mut page.layers {
                layer.objects.retain(|o| !ids.iter().any(|id| id == o.id()));
            }
        });
        self.selection.retain(|id| !ids.contains(id));
    }

    pub(crate) fn duplicate(&mut self, _: &Duplicate, _: &mut Window, cx: &mut Context<Editor>) {
        let Some(label) = self.page_label() else { return };
        let Some(page) = self.model.page(&label) else { return };
        let ids = self.movable(page);
        if ids.is_empty() || self.drag.is_some() {
            return;
        }
        let mut taken: HashSet<String> = self.model.ids().map(str::to_string).collect();
        let mut copies = Vec::new();
        let reports = self.reports.clone();
        self.change_page(&label, "Duplicate", None, cx, |page| {
            for layer in &mut page.layers {
                let mut i = 0;
                while i < layer.objects.len() {
                    let object = &layer.objects[i];
                    if ids.iter().any(|id| id == object.id()) {
                        let mut copy = object.clone();
                        let id = fresh_id(&mut taken, copy.kind());
                        set_id(&mut copy, id.clone());
                        geometry::map_object(&mut copy, reports.get(object.id()), &Affine::translate(v([DUPLICATE_OFFSET, DUPLICATE_OFFSET])));
                        layer.objects.insert(i + 1, copy);
                        copies.push(id);
                        i += 1;
                    }
                    i += 1;
                }
            }
        });
        if !copies.is_empty() {
            self.selection = copies;
            self.fields.dirty = true;
        }
    }

    pub(crate) fn select_all(&mut self, _: &SelectAll, _: &mut Window, cx: &mut Context<Editor>) {
        let Some(label) = self.page_label() else { return };
        let Some(page) = self.model.page(&label) else { return };
        let everything = select::in_box(page, &self.reports, [f32::MIN / 4.0, f32::MIN / 4.0, f32::MAX / 2.0, f32::MAX / 2.0]);
        self.selection = page
            .layers
            .iter()
            .filter(|l| !l.hidden && !l.locked)
            .flat_map(|l| &l.objects)
            .filter(|o| !o.hidden() && !o.locked() && (everything.iter().any(|id| id == o.id()) || matches!(o, Object::Path(_))))
            .map(|o| o.id().to_string())
            .collect();
        self.fields.dirty = true;
        cx.notify();
    }

    pub(crate) fn deselect(&mut self, _: &Deselect, _: &mut Window, cx: &mut Context<Editor>) {
        if matches!(self.placing, Some(crate::frames::Placing::Pen(_))) {
            self.finish_pen(cx);
            return;
        }
        if self.cancel_direct(cx) {
            return;
        }
        if !self.parts.is_empty() {
            self.parts.clear();
            cx.notify();
            return;
        }
        if self.placing.take().is_some() {
            // Make nothing.
            self.tip = None;
            cx.notify();
            return;
        }
        if let Some((_, back)) = self.repick.take() {
            self.status_note = None;
            self.use_tool(back, cx);
            return;
        }
        if self.tool == Tool::Glyph && self.drag.is_none() {
            // Put the glyph tool down, keeping what it placed selected.
            self.status_note = None;
            self.use_tool(Tool::Select, cx);
            return;
        }
        if let Some(drag) = self.drag.take() {
            // Put back what the drag moved.
            if drag.moved && !matches!(drag.gesture, Gesture::Marquee { .. }) {
                self.model.restore(drag.text);
                self.run(cx);
            } else {
                self.selection = drag.selected;
            }
        } else {
            self.selection.clear();
        }
        self.fields.dirty = true;
        cx.notify();
    }

    /// Move each selected object `by` places up its layer (down for a
    /// negative number), as far as it goes.
    fn restack(&mut self, by: isize, step: &str, cx: &mut Context<Editor>) {
        let Some(label) = self.page_label() else { return };
        let Some(page) = self.model.page(&label) else { return };
        let ids = self.movable(page);
        if ids.is_empty() || self.drag.is_some() {
            return;
        }
        self.change_page(&label, step, None, cx, |page| {
            for layer in &mut page.layers {
                let chosen = |o: &Object| ids.iter().any(|id| id == o.id());
                let n = layer.objects.len();
                let mut order: Vec<usize> = (0..n).collect();
                // One place at a time, the furthest along first, so
                // neighbours selected together keep their order.
                for _ in 0..by.unsigned_abs().min(n) {
                    if by > 0 {
                        for i in (0..n.saturating_sub(1)).rev() {
                            if chosen(&layer.objects[order[i]]) && !chosen(&layer.objects[order[i + 1]]) {
                                order.swap(i, i + 1);
                            }
                        }
                    } else {
                        for i in 1..n {
                            if chosen(&layer.objects[order[i]]) && !chosen(&layer.objects[order[i - 1]]) {
                                order.swap(i, i - 1);
                            }
                        }
                    }
                }
                let mut objects: Vec<Option<Object>> = std::mem::take(&mut layer.objects).into_iter().map(Some).collect();
                layer.objects = order.into_iter().filter_map(|i| objects[i].take()).collect();
            }
        });
    }

    pub(crate) fn bring_forward(&mut self, _: &BringForward, _: &mut Window, cx: &mut Context<Editor>) {
        self.restack(1, "Bring Forward", cx);
    }

    pub(crate) fn send_backward(&mut self, _: &SendBackward, _: &mut Window, cx: &mut Context<Editor>) {
        self.restack(-1, "Send Backward", cx);
    }

    pub(crate) fn bring_to_front(&mut self, _: &BringToFront, _: &mut Window, cx: &mut Context<Editor>) {
        self.restack(isize::MAX, "Bring to Front", cx);
    }

    pub(crate) fn send_to_back(&mut self, _: &SendToBack, _: &mut Window, cx: &mut Context<Editor>) {
        self.restack(-isize::MAX, "Send to Back", cx);
    }

    /// Mirror what's selected across its frame's middle: left to right, or
    /// top to bottom.
    fn flip(&mut self, across: bool, cx: &mut Context<Editor>) {
        // Text can't be mirrored: a frame only turns and slants.
        let label = self.page_label();
        let text = label.as_deref().and_then(|label| self.model.page(label)).is_some_and(|page| {
            page.layers.iter().flat_map(|l| &l.objects).any(|o| matches!(o, Object::Text(_)) && self.selection.iter().any(|id| id == o.id()))
        });
        if text {
            return;
        }
        let Some(frame) = self.selection_frame() else { return };
        let placed = frame.placing();
        let Some(back) = placed.inverse() else { return };
        let [x, y, w, h] = frame.local;
        let mirror = if across { Affine::scale(-1.0, 1.0) } else { Affine::scale(1.0, -1.0) };
        let map = back.then(&mirror.about(v([x + w / 2.0, y + h / 2.0]))).then(&placed);
        self.transform_selection(&map, "Flip", None, cx);
    }

    pub(crate) fn use_tool(&mut self, tool: Tool, cx: &mut Context<Editor>) {
        if matches!(self.placing, Some(crate::frames::Placing::Pen(_))) {
            self.finish_pen(cx);
        }
        if self.drag.is_some() || self.placing.is_some() || self.direct.is_some() {
            return;
        }
        if tool != Tool::Direct {
            self.parts.clear();
        }
        self.hover_path = None;
        self.tip = None;
        if self.repick.take().is_some() {
            self.status_note = None;
        }
        self.tool = tool;
        self.cursor = match tool {
            Tool::Select | Tool::Direct => CursorStyle::Arrow,
            Tool::Text => CursorStyle::IBeam,
            Tool::Pen | Tool::Region | Tool::Glyph | Tool::Illustration => CursorStyle::Crosshair,
        };
        match tool {
            // Their pickers: the Illustrations tab, and the inspector.
            Tool::Illustration => self.left_tab = LeftTab::Illustrations,
            Tool::Glyph => {
                self.styles.showing_editor = false;
                self.glyphs.showing_panel = false;
            }
            _ => {}
        }
        cx.notify();
    }

    fn nudge(&mut self, dx: f32, dy: f32, cx: &mut Context<Editor>) {
        if self.nudge_parts([dx, dy], cx) {
            return;
        }
        if self.drag.is_none() {
            self.transform_selection(&Affine::translate(v([dx, dy])), "Nudge", Some("nudge"), cx);
        }
    }

    /// The page view's own actions, on the element that has its focus.
    pub(crate) fn page_actions<E: InteractiveElement>(element: E, cx: &mut Context<Editor>) -> E {
        let nudge = |dx: f32, dy: f32| move |this: &mut Editor, cx: &mut Context<Editor>| this.nudge(dx, dy, cx);
        let (left, right, up, down) = (nudge(-NUDGE, 0.0), nudge(NUDGE, 0.0), nudge(0.0, -NUDGE), nudge(0.0, NUDGE));
        let (left_far, right_far, up_far, down_far) = (nudge(-NUDGE_FAR, 0.0), nudge(NUDGE_FAR, 0.0), nudge(0.0, -NUDGE_FAR), nudge(0.0, NUDGE_FAR));
        element
            .on_action(cx.listener(Self::delete))
            .on_action(cx.listener(Self::duplicate))
            .on_action(cx.listener(Self::select_all))
            .on_action(cx.listener(Self::deselect))
            .on_action(cx.listener(Self::bring_forward))
            .on_action(cx.listener(Self::send_backward))
            .on_action(cx.listener(Self::bring_to_front))
            .on_action(cx.listener(Self::send_to_back))
            .on_action(cx.listener(|this, _: &FlipAcross, _, cx| this.flip(true, cx)))
            .on_action(cx.listener(|this, _: &UseSelect, _, cx| this.use_tool(Tool::Select, cx)))
            .on_action(cx.listener(|this, _: &UseDirect, _, cx| this.use_tool(Tool::Direct, cx)))
            .on_action(cx.listener(|this, _: &UsePen, _, cx| this.use_tool(Tool::Pen, cx)))
            .on_action(cx.listener(|this, _: &FinishPath, _, cx| this.finish_pen(cx)))
            .on_action(cx.listener(|this, _: &UseText, _, cx| this.use_tool(Tool::Text, cx)))
            .on_action(cx.listener(|this, _: &UseRegion, _, cx| this.use_tool(Tool::Region, cx)))
            .on_action(cx.listener(|this, _: &UseGlyph, _, cx| this.use_tool(Tool::Glyph, cx)))
            .on_action(cx.listener(|this, _: &UseIllustration, _, cx| this.use_tool(Tool::Illustration, cx)))
            .on_action(cx.listener(|this, _: &FlipDown, _, cx| this.flip(false, cx)))
            .on_action(cx.listener(move |this, _: &NudgeLeft, _, cx| left(this, cx)))
            .on_action(cx.listener(move |this, _: &NudgeRight, _, cx| right(this, cx)))
            .on_action(cx.listener(move |this, _: &NudgeUp, _, cx| up(this, cx)))
            .on_action(cx.listener(move |this, _: &NudgeDown, _, cx| down(this, cx)))
            .on_action(cx.listener(move |this, _: &NudgeLeftFar, _, cx| left_far(this, cx)))
            .on_action(cx.listener(move |this, _: &NudgeRightFar, _, cx| right_far(this, cx)))
            .on_action(cx.listener(move |this, _: &NudgeUpFar, _, cx| up_far(this, cx)))
            .on_action(cx.listener(move |this, _: &NudgeDownFar, _, cx| down_far(this, cx)))
    }

    /// Show the selection in the fields, those that aren't being typed in.
    pub(crate) fn refresh_fields(&mut self, window: &mut Window, cx: &mut Context<Editor>) {
        if !self.fields.dirty {
            return;
        }
        self.fields.dirty = false;
        let values = self.selection_frame().map(|frame| frame_values(&frame));
        self.fields.shown = values;
        for (i, state) in self.fields.inputs.iter().enumerate() {
            if Focusable::focus_handle(state.read(cx), cx).is_focused(window) {
                continue;
            }
            let text = values.map_or(String::new(), |values| number_text(values[i]));
            if state.read(cx).value().as_ref() != text {
                state.update(cx, |state, cx| state.set_value(text, window, cx));
            }
        }
    }

    /// Field `i` was typed in: put the selection where it says.
    pub(crate) fn field_entered(&mut self, i: usize, _: &mut Window, cx: &mut Context<Editor>) {
        let (Some(frame), Some(shown)) = (self.selection_frame(), self.fields.shown) else { return };
        let text = self.fields.inputs[i].read(cx).value().to_string();
        let Some(value) = parse_number(&text) else {
            self.fields.dirty = true;
            cx.notify();
            return;
        };
        if (value - shown[i]).abs() < 1e-3 {
            return;
        }
        let mut values = shown;
        values[i] = value;
        if (i == 2 || i == 3) && value.abs() < 1e-3 {
            self.fields.dirty = true;
            cx.notify();
            return;
        }
        if let Some(affine) = field_map(&frame, values, i) {
            let step = ["Move", "Move", "Resize", "Resize", "Turn", "Skew"][i];
            self.transform_selection(&affine, step, None, cx);
        }
        self.fields.shown = Some(values);
        self.fields.dirty = true;
    }

    // The Layers panel.

    fn add_layer(&mut self, cx: &mut Context<Editor>) {
        let Some(label) = self.page_label() else { return };
        let id = self.model.new_id("layer");
        let n = self.model.page(&label).map_or(0, |p| p.layers.len()) + 1;
        let layer = Layer { id: id.clone(), name: format!("Layer {}", n), hidden: false, locked: false, objects: Vec::new() };
        // Above the one objects go in, or on top.
        let above = self.layer.clone();
        self.change_page(&label, "Add Layer", None, cx, |page| {
            let at = above.and_then(|above| page.layers.iter().position(|l| l.id == above)).map_or(page.layers.len(), |i| i + 1);
            page.layers.insert(at, layer);
        });
        self.layer = Some(id);
    }

    fn edit_layer(&mut self, id: &str, step: &str, cx: &mut Context<Editor>, change: impl FnOnce(&mut Layer)) {
        let Some(label) = self.page_label() else { return };
        self.change_page(&label, step, None, cx, |page| {
            if let Some(layer) = page.layers.iter_mut().find(|l| l.id == id) {
                change(layer);
            }
        });
    }

    fn edit_object(&mut self, id: &str, step: &str, cx: &mut Context<Editor>, change: impl FnOnce(&mut Object)) {
        let Some(label) = self.page_label() else { return };
        self.change_page(&label, step, None, cx, |page| {
            if let Some(object) = page.layers.iter_mut().flat_map(|l| l.objects.iter_mut()).find(|o| o.id() == id) {
                change(object);
            }
        });
    }

    /// Move layer `id` `by` places up (towards the top).
    fn move_layer(&mut self, id: &str, by: isize, cx: &mut Context<Editor>) {
        let Some(label) = self.page_label() else { return };
        self.change_page(&label, if by > 0 { "Move Layer Up" } else { "Move Layer Down" }, None, cx, |page| {
            if let Some(i) = page.layers.iter().position(|l| l.id == id) {
                let j = (i as isize + by).clamp(0, page.layers.len() as isize - 1) as usize;
                let layer = page.layers.remove(i);
                page.layers.insert(j, layer);
            }
        });
    }

    fn delete_layer(&mut self, id: &str, cx: &mut Context<Editor>) {
        let Some(label) = self.page_label() else { return };
        self.change_page(&label, "Delete Layer", None, cx, |page| page.layers.retain(|l| l.id != id));
    }

    /// Move what's selected to layer `id`, on top of what's there.
    fn move_to_layer(&mut self, id: &str, cx: &mut Context<Editor>) {
        let Some(label) = self.page_label() else { return };
        let Some(page) = self.model.page(&label) else { return };
        let ids = self.movable(page);
        if ids.is_empty() {
            return;
        }
        self.change_page(&label, "Move to Layer", None, cx, |page| {
            let mut moving = Vec::new();
            for layer in &mut page.layers {
                let (going, staying): (Vec<Object>, Vec<Object>) = std::mem::take(&mut layer.objects).into_iter().partition(|o| ids.iter().any(|i| i == o.id()));
                layer.objects = staying;
                moving.extend(going);
            }
            if let Some(layer) = page.layers.iter_mut().find(|l| l.id == id) {
                layer.objects.extend(moving);
            }
        });
        self.layer = Some(id.to_string());
    }

    fn start_rename(&mut self, id: &str, name: &str, window: &mut Window, cx: &mut Context<Editor>) {
        let state = cx.new(|cx| InputState::new(window, cx).default_value(name.to_string()));
        let subscription = cx.subscribe_in(&state, window, |editor: &mut Editor, _, event: &InputEvent, window, cx| {
            if matches!(event, InputEvent::PressEnter { .. } | InputEvent::Blur) {
                editor.finish_rename(window, cx);
            }
        });
        state.update(cx, |state, cx| state.focus(window, cx));
        self.fields.rename = Some((id.to_string(), state, subscription));
        cx.notify();
    }

    fn finish_rename(&mut self, window: &mut Window, cx: &mut Context<Editor>) {
        let Some((id, state, _subscription)) = self.fields.rename.take() else { return };
        let name = state.read(cx).value().trim().to_string();
        if !name.is_empty() {
            self.edit_layer(&id, "Rename Layer", cx, |layer| layer.name = name);
        }
        window.focus(&self.page_focus, cx);
        cx.notify();
    }

    fn select_from_panel(&mut self, id: &str, layer: &str, add: bool, cx: &mut Context<Editor>) {
        if add {
            match self.selection.iter().position(|s| s == id) {
                Some(i) => {
                    self.selection.remove(i);
                }
                None => self.selection.push(id.to_string()),
            }
        } else {
            self.selection = vec![id.to_string()];
        }
        self.layer = Some(layer.to_string());
        self.fields.dirty = true;
        cx.notify();
    }

    pub(crate) fn layers_panel(&self, cx: &mut Context<Editor>) -> impl IntoElement + use<> {
        let theme = cx.theme();
        let (active, hover, muted, foreground) = (theme.list_active, theme.list_hover, theme.muted_foreground, theme.foreground);
        let label = self.page_label();
        let page = label.as_deref().and_then(|label| self.model.page(label));
        let mut list = v_flex().id("layers").size_full().overflow_y_scroll().p_2().gap_0p5();
        list = list.child(
            h_flex()
                .px_1()
                .pb_1()
                .justify_between()
                .child(div().text_xs().text_color(muted).child(label.clone().map_or("No page".to_string(), |label| format!("Layers of {}", label))))
                .child(Button::new("add-layer").icon(IconName::Plus).ghost().xsmall().tooltip("Add a layer").on_click(cx.listener(|this, _, _, cx| this.add_layer(cx)))),
        );
        let Some(page) = page.filter(|p| !p.layers.is_empty()) else {
            return list.child(div().px_1().text_xs().text_color(muted).child("Nothing's placed on this page. Add a layer to start one."));
        };
        let any_selected = !self.selection.is_empty();
        let count = page.layers.len();
        for (index, layer) in page.layers.iter().enumerate().rev() {
            let id = layer.id.clone();
            let current = self.layer.as_deref() == Some(layer.id.as_str());
            let name: AnyElement = match &self.fields.rename {
                Some((renaming, state, _)) if *renaming == layer.id => Input::new(state).xsmall().into_any_element(),
                _ => {
                    let shown = if layer.name.is_empty() { layer.id.clone() } else { layer.name.clone() };
                    let (id, name) = (id.clone(), shown.clone());
                    div()
                        .id(ElementId::Name(format!("layer-name-{}", layer.id).into()))
                        .flex_1()
                        .min_w_0()
                        .truncate()
                        .text_sm()
                        .when(current, |d| d.font_weight(FontWeight::SEMIBOLD))
                        .child(shown)
                        .on_click(cx.listener(move |this, event: &ClickEvent, window, cx| {
                            if event.click_count() >= 2 {
                                this.start_rename(&id, &name, window, cx);
                            } else {
                                this.layer = Some(id.clone());
                                cx.notify();
                            }
                        }))
                        .into_any_element()
                }
            };
            let hidden = layer.hidden;
            let locked = layer.locked;
            let all_here = any_selected && self.selection.iter().all(|s| layer.objects.iter().any(|o| o.id() == s));
            let (eye_id, lock_id, up_id, down_id, delete_id, here_id) = (id.clone(), id.clone(), id.clone(), id.clone(), id.clone(), id.clone());
            list = list.child(
                h_flex()
                    .id(ElementId::Name(format!("layer-{}", layer.id).into()))
                    .gap_1()
                    .px_1()
                    .py_0p5()
                    .rounded_md()
                    .when(current, move |d| d.bg(active))
                    .hover(move |s| s.bg(hover))
                    .child(
                        Button::new(ElementId::Name(format!("layer-eye-{}", layer.id).into()))
                            .icon(if hidden { IconName::EyeOff } else { IconName::Eye })
                            .ghost()
                            .xsmall()
                            .tooltip(if hidden { "Show this layer" } else { "Hide this layer (what's on it stays where it is)" })
                            .on_click(cx.listener(move |this, _, _, cx| this.edit_layer(&eye_id, if hidden { "Show Layer" } else { "Hide Layer" }, cx, |l| l.hidden = !hidden))),
                    )
                    .child(
                        Button::new(ElementId::Name(format!("layer-lock-{}", layer.id).into()))
                            .icon(if locked { gpui_kit::assets::IconName::Lock } else { gpui_kit::assets::IconName::LockOpen })
                            .ghost()
                            .xsmall()
                            .tooltip(if locked { "Unlock this layer" } else { "Lock this layer, so what's on it can't be picked on the page" })
                            .on_click(cx.listener(move |this, _, _, cx| this.edit_layer(&lock_id, if locked { "Unlock Layer" } else { "Lock Layer" }, cx, |l| l.locked = !locked))),
                    )
                    .child(name)
                    .child(div().text_xs().text_color(muted).child(layer.objects.len().to_string()))
                    .when(any_selected && !all_here, |row| {
                        row.child(
                            Button::new(ElementId::Name(format!("layer-here-{}", layer.id).into()))
                                .label("⇥")
                                .ghost()
                                .xsmall()
                                .tooltip("Move what's selected to this layer")
                                .on_click(cx.listener(move |this, _, _, cx| this.move_to_layer(&here_id, cx))),
                        )
                    })
                    .child(
                        Button::new(ElementId::Name(format!("layer-up-{}", layer.id).into()))
                            .icon(IconName::ChevronUp)
                            .ghost()
                            .xsmall()
                            .disabled(index + 1 == count)
                            .on_click(cx.listener(move |this, _, _, cx| this.move_layer(&up_id, 1, cx))),
                    )
                    .child(
                        Button::new(ElementId::Name(format!("layer-down-{}", layer.id).into()))
                            .icon(IconName::ChevronDown)
                            .ghost()
                            .xsmall()
                            .disabled(index == 0)
                            .on_click(cx.listener(move |this, _, _, cx| this.move_layer(&down_id, -1, cx))),
                    )
                    .child(
                        Button::new(ElementId::Name(format!("layer-delete-{}", layer.id).into()))
                            .icon(gpui_kit::assets::IconName::Trash)
                            .ghost()
                            .xsmall()
                            .tooltip("Delete this layer and what's on it")
                            .on_click(cx.listener(move |this, _, _, cx| this.delete_layer(&delete_id, cx))),
                    ),
            );
            for object in layer.objects.iter().rev() {
                let oid = object.id().to_string();
                let selected = self.selection.iter().any(|s| *s == oid);
                let problem = self.reports.get(&oid).and_then(|r| r.problem.clone());
                let (hidden, locked) = (object.hidden(), object.locked());
                let (click_id, layer_id, eye_id, lock_id) = (oid.clone(), id.clone(), oid.clone(), oid.clone());
                list = list.child(
                    h_flex()
                        .id(ElementId::Name(format!("object-{}", oid).into()))
                        .ml_4()
                        .gap_1()
                        .px_1()
                        .rounded_md()
                        .text_xs()
                        .text_color(if hidden { muted } else { foreground })
                        .when(selected, move |d| d.bg(active))
                        .hover(move |s| s.bg(hover))
                        .child(
                            Button::new(ElementId::Name(format!("object-eye-{}", oid).into()))
                                .icon(if hidden { IconName::EyeOff } else { IconName::Eye })
                                .ghost()
                                .xsmall()
                                .on_click(cx.listener(move |this, _, _, cx| this.edit_object(&eye_id, if hidden { "Show" } else { "Hide" }, cx, |o| set_hidden(o, !hidden)))),
                        )
                        .child(
                            Button::new(ElementId::Name(format!("object-lock-{}", oid).into()))
                                .icon(if locked { gpui_kit::assets::IconName::Lock } else { gpui_kit::assets::IconName::LockOpen })
                                .ghost()
                                .xsmall()
                                .on_click(cx.listener(move |this, _, _, cx| this.edit_object(&lock_id, if locked { "Unlock" } else { "Lock" }, cx, |o| set_locked(o, !locked)))),
                        )
                        .child(div().flex_1().min_w_0().truncate().child(object_name(object)))
                        .children(problem.map(|problem| div().text_color(cx.theme().warning).child("▲").id(ElementId::Name(format!("object-problem-{}", oid).into())).tooltip(move |window, cx| gpui_kit::component::tooltip::Tooltip::new(problem.clone()).build(window, cx))))
                        .on_click(cx.listener(move |this, event: &ClickEvent, _, cx| this.select_from_panel(&click_id, &layer_id, event.modifiers().shift, cx))),
                );
            }
        }
        list
    }

    /// The right panel: what's selected, and where it is.
    pub(crate) fn inspector(&self, cx: &mut Context<Editor>) -> impl IntoElement + use<> {
        let theme = cx.theme();
        let muted = theme.muted_foreground;
        let label = self.page_label();
        let page = label.as_deref().and_then(|label| self.model.page(label));
        let selected: Vec<(&Layer, &Object)> = page.map_or_else(Vec::new, |page| {
            page.layers.iter().flat_map(|layer| layer.objects.iter().map(move |o| (layer, o))).filter(|(_, o)| self.selection.iter().any(|id| id == o.id())).collect()
        });
        let picker = self.glyph_picker(cx);
        let mut panel = v_flex().id("inspector").size_full().overflow_y_scroll().p_3().gap_3().children(picker);
        let heading = |text: String| div().text_sm().font_weight(FontWeight::SEMIBOLD).child(text);
        match selected.as_slice() {
            [] => {
                let page_text = match self.page_info() {
                    Some(info) => match info.extent {
                        Some([_, _, w, h]) if info.sized => format!("{} · {} × {}", info.label, number_text(w), number_text(h)),
                        _ => info.label.clone(),
                    },
                    None => "No page".to_string(),
                };
                return panel
                    .child(heading("Nothing selected".to_string()))
                    .child(div().text_xs().text_color(muted).child(page_text))
                    .child(div().text_xs().text_color(muted).child("Click something placed on the page to select it, ⇧-click to add to the selection, or drag round several."));
            }
            [(layer, object)] => {
                panel = panel.child(heading(object_name(object))).child(div().text_xs().text_color(muted).child(format!(
                    "{} '{}' on {}",
                    object.kind(),
                    object.id(),
                    if layer.name.is_empty() { layer.id.clone() } else { layer.name.clone() }
                )));
            }
            many => panel = panel.child(heading(format!("{} objects", many.len()))),
        }
        let text_section = self.text_section(cx);
        let path_section = self.path_section(cx);
        let glyph_section = self.glyph_section(cx);
        let illustration_section = self.illustration_section(cx);
        // Text can't be mirrored: a frame only turns and slants.
        let flippable = selected.iter().all(|(_, o)| !matches!(o, Object::Text(_)));
        let mut buttons = h_flex()
            .gap_1()
            .flex_wrap()
            .child(Button::new("flip-across").label("Flip ↔").small().outline().disabled(!flippable).on_click(cx.listener(|this, _, _, cx| this.flip(true, cx))))
            .child(Button::new("flip-down").label("Flip ↕").small().outline().disabled(!flippable).on_click(cx.listener(|this, _, _, cx| this.flip(false, cx))));
        if let [(_, object)] = selected.as_slice() {
            let (id, hidden, locked) = (object.id().to_string(), object.hidden(), object.locked());
            let lock_id = id.clone();
            buttons = buttons
                .child(
                    Button::new("object-hide")
                        .label(if hidden { "Show" } else { "Hide" })
                        .small()
                        .outline()
                        .on_click(cx.listener(move |this, _, _, cx| this.edit_object(&id, if hidden { "Show" } else { "Hide" }, cx, |o| set_hidden(o, !hidden)))),
                )
                .child(
                    Button::new("object-lock")
                        .label(if locked { "Unlock" } else { "Lock" })
                        .small()
                        .outline()
                        .on_click(cx.listener(move |this, _, _, cx| this.edit_object(&lock_id, if locked { "Unlock" } else { "Lock" }, cx, |o| set_locked(o, !locked)))),
                );
        }
        // While what's selected isn't drawn (an illustration that fails,
        // say), its fields stay where they are, empty and off, so nothing
        // under them moves; the notes under the inspector say why.
        let undrawn = self.selection_frame().is_none();
        let field = |i: usize| {
            Input::new(&self.fields.inputs[i])
                .small()
                .disabled(undrawn)
                .prefix(div().w(px(36.)).flex_none().whitespace_nowrap().text_xs().text_color(muted).child(FIELD_NAMES[i]))
                .suffix(div().text_xs().text_color(muted).child(if i >= 4 { "°" } else { "" }))
        };
        let row = |a: usize, b: usize| h_flex().gap_2().child(div().flex_1().id(("field", a)).tooltip(move |window, cx| gpui_kit::component::tooltip::Tooltip::new(FIELD_TIPS[a]).build(window, cx)).child(field(a))).child(div().flex_1().id(("field", b)).tooltip(move |window, cx| gpui_kit::component::tooltip::Tooltip::new(FIELD_TIPS[b]).build(window, cx)).child(field(b)));
        panel = panel.child(v_flex().gap_2().child(row(0, 1)).child(row(2, 3)).child(row(4, 5)));
        panel.child(buttons).children(text_section).children(path_section).children(glyph_section).children(illustration_section)
    }

    /// What the run said is wrong with the object selected, if one alone
    /// is, and whether what's selected is drawn: under the inspector, not
    /// in it, so a note coming or going doesn't move what's being clicked
    /// or typed in, and it's in sight however far the inspector's scrolled.
    pub(crate) fn inspector_notes(&self, cx: &mut Context<Editor>) -> Option<impl IntoElement + use<>> {
        if self.selection.is_empty() {
            return None;
        }
        let theme = cx.theme();
        let (warning, muted) = (theme.warning, theme.muted_foreground);
        let mut notes: Vec<(String, Hsla)> = Vec::new();
        if let Some(report) = self.selection.first().filter(|_| self.selection.len() == 1).and_then(|id| self.reports.get(id)) {
            if let Some(problem) = &report.problem {
                notes.push((format!("▲ {}", self.short_paths(problem)), warning));
            }
            if let Some(overflow) = report.overflow.filter(|n| *n > 0) {
                notes.push((format!("{} character{} don't fit", overflow, if overflow == 1 { "" } else { "s" }), warning));
            }
        }
        if self.selection_frame().is_none() {
            notes.push(("It hasn't been drawn yet.".to_string(), muted));
        }
        if notes.is_empty() {
            return None;
        }
        Some(
            v_flex()
                .id("inspector-notes")
                .flex_none()
                .max_h(px(160.))
                .overflow_y_scroll()
                .px_3()
                .py_2()
                .gap_1()
                .border_t_1()
                .border_color(theme.border)
                .text_xs()
                .children(notes.into_iter().map(|(note, color)| div().whitespace_normal().text_color(color).child(note))),
        )
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    // gpui_kit's glob brings gpui's test macro; the built-in one is meant.
    use std::prelude::v1::test;
    use crate::geometry::corners;

    fn close(a: [f32; 6], b: [f32; 6]) {
        assert!(a.iter().zip(&b).all(|(x, y)| (x - y).abs() < 1e-3), "{:?} {:?}", a, b);
    }

    #[test]
    fn the_fields_put_a_frame_where_they_say() {
        let frame = SelectionFrame { local: [10.0, 20.0, 100.0, 50.0], corners: corners([10.0, 20.0, 100.0, 50.0]) };
        close(frame_values(&frame), [10.0, 20.0, 100.0, 50.0, 0.0, 0.0]);
        for (changed, values) in [(0, [40.0, 20.0, 100.0, 50.0, 0.0, 0.0]), (2, [10.0, 20.0, 200.0, 50.0, 0.0, 0.0]), (4, [0.0, 0.0, 100.0, 50.0, 30.0, 0.0]), (5, [0.0, 0.0, 100.0, 50.0, 0.0, 20.0])] {
            let map = field_map(&frame, values, changed).expect("a map");
            let moved = SelectionFrame { local: frame.local, corners: frame.corners.map(|q| apply(&map, q)) };
            let got = frame_values(&moved);
            if changed < 4 {
                close(got, values);
            } else {
                // Turned and skewed about its middle, which stays.
                assert!((got[changed] - values[changed]).abs() < 1e-3, "{:?}", got);
                assert!((moved.centre()[0] - frame.centre()[0]).abs() < 1e-3 && (moved.centre()[1] - frame.centre()[1]).abs() < 1e-3);
            }
        }
    }

    #[test]
    fn numbers_are_shown_and_read_plainly() {
        assert_eq!(number_text(12.0), "12");
        assert_eq!(number_text(-0.001), "0");
        assert_eq!(number_text(3.14159), "3.14");
        assert_eq!(parse_number(" 15° "), Some(15.0));
        assert_eq!(parse_number("x"), None);
    }
}
