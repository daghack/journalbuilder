//! Glyphsets, edited: the Glyphs tab lists the journal's glyphsets and the
//! library's, and the open one's glyphs; the middle shows the glyph editor
//! (`glyph_view.rs`) and the right panel its options, the glyph's key and
//! variants, its link and its reference picture. A port of the web
//! editor's glyphset editor (`webapp/frontend/src/app/fonts/`), without its
//! path-data field.
//!
//! Every change that leaves the glyphsets valid is written at once to the
//! journal's `glyphsets/NAME.json`, as a step of the one history: changing
//! a library glyphset gives the journal a copy that stands in for it, and
//! undoing that first change takes the copy away again. A change that
//! fonts.rs would reject is kept here, with what's wrong with it, and the
//! journal keeps its last good file until it's put right.

use std::cell::Cell;
use std::collections::{BTreeMap, HashMap};
use std::path::PathBuf;
use std::rc::Rc;
use std::sync::Arc;
use std::time::Duration;

use gpui_kit::component::button::{Button, ButtonVariants};
use gpui_kit::component::input::{Input, InputEvent, InputState, TextareaState};
use gpui_kit::component::select::{Select, SelectEvent, SelectState};
use gpui_kit::component::slider::{Slider, SliderEvent, SliderState};
use gpui_kit::component::{h_flex, v_flex, ActiveTheme, Disableable, IconName, Sizable};
use gpui_kit::prelude::*;
use gpui_kit::*;
use scribe::journal::fonts::FontBook;
use scribe::journal::rhaientries::{Edits, Object, PageLayers, Resources};

use crate::app::Editor;
use crate::glyph_edit::{self as edit, PointRef, SegmentRef};
use crate::glyph_file::{self as file, Drawn, Font, FontProblem, Glyph, GlyphLink, Placement, Reference};
use crate::glyph_path::{self as gp, GlyphPath, Kind, Pt};
use crate::model::{self, FileChange};
use crate::styles::Origin;
use crate::worker::{Level, PreviewOf, Request};

/// How long the text preview waits after a change before it's drawn
/// again.
const PREVIEW_AFTER: Duration = Duration::from_millis(250);
/// How often, at most, a drag on the canvas is written, so pages and the
/// preview follow it.
pub const LIVE_EVERY: Duration = Duration::from_millis(200);
/// The placement fields' parts: what each is, how it steps, and its tip.
pub const PLACEMENT_PARTS: [(&str, &str); 6] = [
    ("move x", "How far right it goes, in glyph units"),
    ("move y", "How far down it goes, in glyph units"),
    ("scale x", "How much wider it is (negative mirrors it)"),
    ("scale y", "How much taller it is (negative mirrors it)"),
    ("turn °", "How far it turns clockwise, in degrees"),
    ("skew °", "How far it leans, in degrees: further down goes further right"),
];

/// What the glyph canvas does when it's pressed.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum GlyphTool {
    Select,
    Stroke,
    Line,
    Quad,
    Cubic,
    Dot,
    Ellipse,
    /// A linked glyph's parent, moved, turned and scaled.
    Parent,
    /// The reference picture, moved, turned and scaled.
    Reference,
}

impl GlyphTool {
    /// The drawing tools: each, its name, its key and its tip.
    pub const ALL: [(GlyphTool, &'static str, &'static str, &'static str); 7] = [
        (GlyphTool::Select, "Select", "v", "Pick points and curves; drag them; drag across empty space to pick several (V)"),
        (GlyphTool::Stroke, "Stroke", "m", "Begin a new pen stroke where you click (M)"),
        (GlyphTool::Line, "Line", "l", "Add a straight line to the stroke, to where you click (L)"),
        (GlyphTool::Quad, "Quad", "q", "Add a quadratic curve to the stroke (Q)"),
        (GlyphTool::Cubic, "Cubic", "c", "Add a cubic curve to the stroke (C)"),
        (GlyphTool::Dot, "Dot", "d", "Add a dot: a stroke too short to see as a line (D)"),
        (GlyphTool::Ellipse, "Ellipse", "e", "Drag out an ellipse from its centre; Shift for a circle (E)"),
    ];

    pub fn kind(self) -> Option<Kind> {
        match self {
            GlyphTool::Line => Some(Kind::L),
            GlyphTool::Quad => Some(Kind::Q),
            GlyphTool::Cubic => Some(Kind::C),
            _ => None,
        }
    }
}

/// A glyphset in the Glyphs tab.
#[derive(Clone, Debug, PartialEq)]
pub struct GlyphsetItem {
    pub name: String,
    pub origin: Origin,
    pub glyphs: usize,
}

/// Which part of the parent or reference tool's box is held.
#[derive(Clone, Copy, Debug, PartialEq)]
pub enum Handle {
    Move,
    Turn,
    Corner(usize),
}

/// What a press on the canvas is doing as it's dragged.
#[derive(Clone, Debug)]
pub enum GlyphDrag {
    /// Points held, moved from where they are in `base`, the one grabbed
    /// (`lead`) snapped.
    Points { from: Pt, base: GlyphPath, refs: Vec<PointRef>, lead: Pt, moved: bool },
    Marquee { from: Pt, to: Pt, add: bool },
    Ellipse { centre: Pt, base: GlyphPath, to: Pt },
    /// The view moved: where the pointer was pressed (logical pixels), and
    /// the view's centre then.
    Pan { at: [f32; 2], centre: Pt },
    /// The parent or reference tool's: moved, turned about the box's
    /// centre, or scaled from a corner; `start` is the placement's map
    /// when it began.
    Place { how: Handle, from: Pt, start: file::Aff, frame: [Pt; 4], centre: Pt, key: String },
}

/// The glyph editor's view of the canvas: the middle of the view in glyph
/// units, and logical pixels per unit.
pub struct GlyphCanvas {
    pub centre: Pt,
    pub scale: f64,
    /// The canvas's bounds when it was last laid out.
    pub bounds: Rc<Cell<Bounds<Pixels>>>,
    /// Fit the glyph to the view when it's next laid out.
    pub fit_wanted: bool,
}

impl GlyphCanvas {
    /// Where glyph point `p` is, in logical pixels from the canvas's top
    /// left.
    pub fn to_view(&self, p: Pt) -> [f32; 2] {
        let size = self.bounds.get().size;
        [((p.x - self.centre.x) * self.scale) as f32 + f32::from(size.width) / 2.0, ((p.y - self.centre.y) * self.scale) as f32 + f32::from(size.height) / 2.0]
    }

    /// The glyph point at `q`, logical pixels from the canvas's top left.
    pub fn to_glyph(&self, q: [f32; 2]) -> Pt {
        let size = self.bounds.get().size;
        Pt { x: self.centre.x + (q[0] - f32::from(size.width) / 2.0) as f64 / self.scale, y: self.centre.y + (q[1] - f32::from(size.height) / 2.0) as f64 / self.scale }
    }

    /// The part of the glyph plane in view: `[x, y, width, height]`.
    pub fn frame(&self) -> [f64; 4] {
        let size = self.bounds.get().size;
        let (w, h) = (f32::from(size.width) as f64 / self.scale, f32::from(size.height) as f64 / self.scale);
        [self.centre.x - w / 2.0, self.centre.y - h / 2.0, w, h]
    }

    pub fn zoom(&mut self, factor: f64) {
        self.scale = (self.scale * factor).clamp(20.0, 5000.0);
    }
}

/// The glyph editor's state.
pub struct GlyphPanel {
    pub items: Vec<GlyphsetItem>,
    /// Every glyphset, read: the journal's over the library's.
    pub fonts: Vec<Font>,
    /// Each glyphset file's text as last read or written, by name: a file
    /// that still holds it hasn't changed.
    texts: BTreeMap<String, String>,
    /// Why a glyphset file couldn't be read, if one couldn't.
    pub load_error: Option<String>,
    pub open: Option<String>,
    /// Whether the middle shows the glyph editor, not the page.
    pub showing: bool,
    /// Whether the right panel shows the open glyphset, not the inspector.
    pub showing_panel: bool,
    /// The open glyphset's glyphs as they're drawn, by key.
    pub drawn: HashMap<String, Drawn>,
    pub problems: Vec<FontProblem>,
    /// What fonts.rs says of the open glyphset, where the checks here find
    /// nothing wrong.
    pub engine_problem: Option<String>,
    /// The glyph and variant shown, by index.
    pub selection: Option<(usize, usize)>,
    left_on: HashMap<String, (usize, usize)>,
    pub tool: GlyphTool,
    pub snap: bool,
    pub onion: bool,
    pub show_reference: bool,
    pub picked: Vec<PointRef>,
    pub picked_segment: Option<SegmentRef>,
    pub drag: Option<GlyphDrag>,
    /// Where a stroke begun with the stroke tool starts, until its first
    /// segment's added.
    pub pending_start: Option<Pt>,
    /// The path while it's dragged, before it's written.
    pub draft: Option<GlyphPath>,
    /// When the drag was last written, to follow it live.
    pub draft_written: Option<std::time::Instant>,
    /// A drag's going on: changes are written no more often than
    /// `LIVE_EVERY`, and when it ends.
    pub live: bool,
    /// The step a drag's last change is to be written as, if it hasn't
    /// been yet.
    pub unwritten: Option<(String, Option<String>)>,
    /// How many drags there have been, to give each its own history key.
    pub drags: u64,
    /// The drag's history key and step.
    pub drag_key: String,
    pub drag_step: &'static str,
    /// Give the canvas the keyboard when it's next drawn.
    pub focus_wanted: bool,
    pub cursor: Option<Pt>,
    pub canvas: GlyphCanvas,
    /// The last reference shown, and its glyph's key, for the next glyph
    /// to take up.
    pub last_reference: Option<(String, Reference)>,
    /// Files changed: read them again.
    pub stale: bool,
    pub focus: FocusHandle,
    pub list_scroll: UniformListScrollHandle,
    /// The glyph the list was last scrolled to.
    pub scrolled_to: Option<usize>,
    pub find: Entity<InputState>,
    pub find_problem: Option<String>,
    pub key: Entity<InputState>,
    pub copy_key: Entity<InputState>,
    pub glyph_problem: Option<String>,
    pub padding: Entity<InputState>,
    pub space: Entity<InputState>,
    pub fallback: Entity<SelectState<Vec<String>>>,
    pub link_from: Entity<SelectState<Vec<String>>>,
    pub link_problem: Option<String>,
    pub link_fields: Vec<Entity<InputState>>,
    pub reference_fields: Vec<Entity<InputState>>,
    pub opacity: Entity<SliderState>,
    pub picture: Entity<SelectState<Vec<String>>>,
    pub reference_problem: Option<String>,
    pub rename: Option<(String, Entity<InputState>, Subscription)>,
    pub preview_text: Entity<TextareaState>,
    pub preview_size: Entity<InputState>,
    pub preview_seed: Entity<InputState>,
    pub preview: Option<Arc<RenderImage>>,
    pub preview_error: Option<String>,
    pub preview_missing: Option<String>,
    pub preview_request: u64,
    pub preview_busy: bool,
    pub preview_soon: Option<Task<()>>,
    /// Reference pictures read, by name: none for one that's missing or
    /// doesn't read.
    pub pictures: HashMap<String, Option<Arc<image::RgbaImage>>>,
    /// The reference picture as placed: what it was made for, the image,
    /// and the box it covers in glyph units, `[x, y, width, height]`.
    pub warped: Option<(String, Arc<RenderImage>, [f64; 4])>,
    pub retired: Vec<Arc<RenderImage>>,
    /// What the fields were last set from, to set them again when it
    /// changes.
    pub fields_from: Option<String>,
    _subscriptions: Vec<Subscription>,
}

impl GlyphPanel {
    pub fn new(window: &mut Window, cx: &mut Context<Editor>) -> GlyphPanel {
        let input = |window: &mut Window, cx: &mut Context<Editor>, placeholder: &'static str| cx.new(|cx| InputState::new(window, cx).placeholder(placeholder));
        let select = |window: &mut Window, cx: &mut Context<Editor>| cx.new(|cx| SelectState::new(Vec::<String>::new(), None, window, cx).searchable(true));
        let find = input(window, cx, "Find or add a glyph");
        let key = input(window, cx, "key");
        let copy_key = input(window, cx, "copy's key");
        let padding = input(window, cx, "0");
        let space = input(window, cx, "0.5");
        let fallback = select(window, cx);
        let link_from = select(window, cx);
        let picture = select(window, cx);
        let link_fields: Vec<Entity<InputState>> = (0..6).map(|_| input(window, cx, "")).collect();
        let reference_fields: Vec<Entity<InputState>> = (0..6).map(|_| input(window, cx, "")).collect();
        let opacity = cx.new(|_| SliderState::new().min(0.05).max(1.0).step(0.05));
        let preview_text = cx.new(|cx| {
            let mut state = TextareaState::new(window, cx).placeholder("Type to see it in the glyphset");
            state.set_auto_grow(2, 4, cx);
            state
        });
        preview_text.update(cx, |state, cx| state.set_value("The quick brown fox\njumps over the lazy dog 0123456789", window, cx));
        let preview_size = cx.new(|cx| InputState::new(window, cx).default_value("60"));
        let preview_seed = cx.new(|cx| InputState::new(window, cx).default_value("0"));
        let entered = |event: &InputEvent| matches!(event, InputEvent::PressEnter { .. } | InputEvent::Blur);
        let mut subscriptions = vec![
            cx.subscribe_in(&find, window, move |editor: &mut Editor, state, event: &InputEvent, window, cx| {
                if matches!(event, InputEvent::PressEnter { .. }) {
                    let key = state.read(cx).value().to_string();
                    editor.add_glyph(&key, window, cx);
                } else if matches!(event, InputEvent::Change) {
                    editor.glyphs.find_problem = None;
                    cx.notify();
                }
            }),
            cx.subscribe_in(&key, window, move |editor: &mut Editor, state, event: &InputEvent, window, cx| {
                if entered(event) {
                    let key = state.read(cx).value().to_string();
                    editor.rename_glyph(&key, window, cx);
                }
            }),
            cx.subscribe_in(&copy_key, window, move |editor: &mut Editor, _, event: &InputEvent, window, cx| {
                if matches!(event, InputEvent::PressEnter { .. }) {
                    editor.duplicate_glyph(true, window, cx);
                }
            }),
            cx.subscribe_in(&padding, window, move |editor: &mut Editor, state, event: &InputEvent, _, cx| {
                if entered(event) {
                    let text = state.read(cx).value().to_string();
                    editor.set_glyph_number("character_padding", &text, cx);
                }
            }),
            cx.subscribe_in(&space, window, move |editor: &mut Editor, state, event: &InputEvent, _, cx| {
                if entered(event) {
                    let text = state.read(cx).value().to_string();
                    editor.set_glyph_number("space_width", &text, cx);
                }
            }),
            cx.subscribe_in(&fallback, window, |editor: &mut Editor, _, event: &SelectEvent<Vec<String>>, _, cx| {
                let SelectEvent::Confirm(choice) = event;
                editor.set_fallback(choice.clone(), cx);
            }),
            cx.subscribe_in(&link_from, window, |editor: &mut Editor, _, event: &SelectEvent<Vec<String>>, _, cx| {
                if let SelectEvent::Confirm(Some(from)) = event {
                    editor.relink_glyph(from, cx);
                }
            }),
            cx.subscribe_in(&picture, window, |editor: &mut Editor, _, event: &SelectEvent<Vec<String>>, _, cx| {
                if let SelectEvent::Confirm(Some(name)) = event {
                    editor.use_picture(name, cx);
                }
            }),
            cx.subscribe_in(&opacity, window, |editor: &mut Editor, _, event: &SliderEvent, _, cx| {
                let SliderEvent::Change(value) = event else { return };
                let opacity = (value.start() as f64).clamp(0.05, 1.0);
                editor.update_reference("Picture Opacity", Some("reference-opacity"), |r| Reference { opacity: Some(gp::num(opacity).parse().unwrap_or(opacity)), ..r.clone() }, cx);
            }),
            cx.subscribe_in(&preview_text, window, |editor: &mut Editor, _, event: &InputEvent, _, cx| {
                if matches!(event, InputEvent::Change) {
                    editor.glyph_preview_soon(cx);
                }
            }),
            cx.subscribe_in(&preview_size, window, move |editor: &mut Editor, _, event: &InputEvent, _, cx| {
                if entered(event) {
                    editor.glyph_preview_soon(cx);
                }
            }),
            cx.subscribe_in(&preview_seed, window, move |editor: &mut Editor, _, event: &InputEvent, _, cx| {
                if entered(event) {
                    editor.glyph_preview_soon(cx);
                }
            }),
        ];
        for (part, field) in link_fields.iter().enumerate() {
            subscriptions.push(cx.subscribe_in(field, window, move |editor: &mut Editor, state, event: &InputEvent, _, cx| {
                if entered(event) {
                    let text = state.read(cx).value().to_string();
                    editor.set_placement_part(false, part, &text, cx);
                }
            }));
        }
        for (part, field) in reference_fields.iter().enumerate() {
            subscriptions.push(cx.subscribe_in(field, window, move |editor: &mut Editor, state, event: &InputEvent, _, cx| {
                if entered(event) {
                    let text = state.read(cx).value().to_string();
                    editor.set_placement_part(true, part, &text, cx);
                }
            }));
        }
        GlyphPanel {
            items: Vec::new(),
            fonts: Vec::new(),
            texts: BTreeMap::new(),
            load_error: None,
            open: None,
            showing: false,
            showing_panel: false,
            drawn: HashMap::new(),
            problems: Vec::new(),
            engine_problem: None,
            selection: None,
            left_on: HashMap::new(),
            tool: GlyphTool::Select,
            snap: true,
            onion: true,
            show_reference: true,
            picked: Vec::new(),
            picked_segment: None,
            drag: None,
            pending_start: None,
            draft: None,
            draft_written: None,
            live: false,
            unwritten: None,
            drags: 0,
            drag_key: String::new(),
            drag_step: "Move Points",
            focus_wanted: false,
            cursor: None,
            canvas: GlyphCanvas { centre: Pt::default(), scale: 200.0, bounds: Rc::new(Cell::new(Bounds::default())), fit_wanted: true },
            last_reference: None,
            stale: true,
            focus: cx.focus_handle(),
            list_scroll: UniformListScrollHandle::new(),
            scrolled_to: None,
            find,
            find_problem: None,
            key,
            copy_key,
            glyph_problem: None,
            padding,
            space,
            fallback,
            link_from,
            link_problem: None,
            link_fields,
            reference_fields,
            opacity,
            picture,
            reference_problem: None,
            rename: None,
            preview_text,
            preview_size,
            preview_seed,
            preview: None,
            preview_error: None,
            preview_missing: None,
            preview_request: 0,
            preview_busy: false,
            preview_soon: None,
            pictures: HashMap::new(),
            warped: None,
            retired: Vec::new(),
            fields_from: None,
            _subscriptions: subscriptions,
        }
    }

    pub fn item(&self, name: &str) -> Option<&GlyphsetItem> {
        self.items.iter().find(|i| i.name == name)
    }

    pub fn font_index(&self) -> Option<usize> {
        let open = self.open.as_deref()?;
        self.fonts.iter().position(|f| f.name == open)
    }

    /// The open glyphset.
    pub fn font(&self) -> Option<&Font> {
        self.font_index().map(|i| &self.fonts[i])
    }

    /// The glyph shown.
    pub fn glyph(&self) -> Option<&Glyph> {
        let (glyph, _) = self.selection?;
        self.font()?.glyphs.get(glyph)
    }

    pub fn link(&self) -> Option<&GlyphLink> {
        self.glyph()?.link.as_ref()
    }

    /// How many variants the glyph shown has: a linked glyph has its
    /// parent's.
    pub fn variant_count(&self) -> usize {
        let Some(glyph) = self.glyph() else { return 0 };
        match &glyph.link {
            Some(link) => self.drawn.get(&link.from).and_then(|d| d.as_ref().ok()).map_or(1, Vec::len),
            None => glyph.variants.len(),
        }
    }

    /// The path data drawn on: the variant shown, or a linked glyph's own
    /// strokes.
    pub fn variant_text(&self) -> Option<String> {
        let (_, variant) = self.selection?;
        let glyph = self.glyph()?;
        match &glyph.link {
            Some(link) => Some(link.add.clone().unwrap_or_default()),
            None => glyph.variants.get(variant).cloned(),
        }
    }

    /// The variant shown, read; or why it can't be.
    pub fn current(&self) -> Option<Result<GlyphPath, String>> {
        self.variant_text().map(|d| gp::parse_path(&d))
    }

    /// The path the canvas shows: the one being dragged, or the variant.
    pub fn shown(&self) -> Option<GlyphPath> {
        self.draft.clone().or_else(|| self.current().and_then(Result::ok))
    }

    /// A linked glyph's parent's variant shown, before its link places it.
    pub fn parent_path(&self) -> Option<GlyphPath> {
        let link = self.link()?;
        let (_, variant) = self.selection?;
        let parent = self.drawn.get(&link.from)?.as_ref().ok()?;
        parent.get(variant.min(parent.len().saturating_sub(1))).cloned()
    }

    /// The parent's variant as the link places it: drawn, not edited.
    pub fn inherited(&self) -> Option<GlyphPath> {
        let link = self.link()?;
        Some(file::place_path(&self.parent_path()?, &file::placement_affine(&link.place)))
    }

    /// Why the glyph shown can't be drawn, if it's linked and can't be.
    pub fn draw_error(&self) -> Option<String> {
        let glyph = self.glyph()?;
        glyph.link.as_ref()?;
        self.drawn.get(&glyph.key)?.as_ref().err().cloned()
    }

    /// The glyph shown's variants as drawn.
    pub fn drawn_variants(&self, key: &str) -> Vec<GlyphPath> {
        self.drawn.get(key).and_then(|d| d.as_ref().ok()).cloned().unwrap_or_default()
    }

    /// Where the glyphset's capitals, x-height, baseline and descenders
    /// sit, from its glyphs: each guide's name and height.
    pub fn guides(&self) -> Vec<(&'static str, f64)> {
        let extent = |key: char| self.drawn.get(&key.to_string()).and_then(|d| d.as_ref().ok()).and_then(|paths| paths.first()).and_then(|p| gp::ink_extent(p));
        let median = |mut values: Vec<f64>| -> Option<f64> {
            if values.is_empty() {
                return None;
            }
            values.sort_by(f64::total_cmp);
            Some(values[values.len() / 2])
        };
        let capitals: Vec<(f64, f64)> = "ABDEFHIKLMNPRTUVWXZ".chars().filter_map(extent).collect();
        let lower: Vec<(f64, f64)> = "acemnorsuvwxz".chars().filter_map(extent).collect();
        let descending: Vec<(f64, f64)> = "gjpqy".chars().filter_map(extent).collect();
        [
            ("cap height", median(capitals.iter().map(|e| e.0).collect())),
            ("x-height", median(lower.iter().map(|e| e.0).collect())),
            ("baseline", median(capitals.iter().chain(&lower).map(|e| e.1).collect())),
            ("descender", median(descending.iter().map(|e| e.1).collect())),
        ]
        .into_iter()
        .filter_map(|(name, y)| y.map(|y| (name, y)))
        .collect()
    }

    /// The glyphs drawn straight from the one shown.
    pub fn children(&self) -> Vec<String> {
        let (Some(font), Some(glyph)) = (self.font(), self.glyph()) else { return Vec::new() };
        font.glyphs.iter().filter(|g| g.link.as_ref().is_some_and(|l| l.from == glyph.key)).map(|g| g.key.clone()).collect()
    }

    /// The glyphs the one shown could be drawn from: any not drawn from
    /// it.
    pub fn parent_choices(&self) -> Vec<String> {
        let (Some(font), Some(glyph)) = (self.font(), self.glyph()) else { return Vec::new() };
        let own = file::linked_to(font, &glyph.key);
        font.glyphs.iter().filter(|g| !own.contains(&g.key)).map(|g| g.key.clone()).collect()
    }

    /// Work out again what follows from the glyphsets: how the open one's
    /// glyphs are drawn, and what's wrong with any of them.
    fn recompute(&mut self) {
        self.drawn = self.font().map(file::drawn_glyphs).unwrap_or_default();
        self.problems = file::check_fonts(&self.fonts);
        self.keep_selection();
    }

    /// Keep the selection inside the glyphset (it may have lost glyphs or
    /// variants).
    fn keep_selection(&mut self) {
        let Some(font) = self.font() else {
            self.selection = None;
            return;
        };
        let count = font.glyphs.len();
        let Some((glyph, variant)) = self.selection else {
            if count > 0 {
                self.selection = Some((0, 0));
            }
            return;
        };
        if count == 0 {
            self.selection = None;
            return;
        }
        let glyph = glyph.min(count - 1);
        self.selection = Some((glyph, 0));
        let variants = self.variant_count().max(1);
        self.selection = Some((glyph, variant.min(variants - 1)));
    }

    fn unpick(&mut self) {
        self.picked.clear();
        self.picked_segment = None;
        self.pending_start = None;
        self.draft = None;
        self.drag = None;
    }
}

/// `p`'s six parts as the placement fields show them.
pub fn placement_values(p: &Placement) -> [f64; 6] {
    let [mx, my] = p.moved.unwrap_or([0.0, 0.0]);
    let [sx, sy] = p.scale.unwrap_or([1.0, 1.0]);
    [mx, my, sx, sy, p.turn.unwrap_or(0.0), p.skew.unwrap_or(0.0)]
}

/// `p` with part `part` (as `placement_values` orders them) set to `v`.
pub fn with_part(p: &Placement, part: usize, v: f64) -> Placement {
    let [mut mx, mut my, mut sx, mut sy, mut turn, mut skew] = placement_values(p);
    match part {
        0 => mx = v,
        1 => my = v,
        2 => sx = if v == 0.0 { 0.0001 } else { v },
        3 => sy = if v == 0.0 { 0.0001 } else { v },
        4 => turn = v,
        _ => skew = v,
    }
    file::clean_placement(&Placement { moved: Some([mx, my]), scale: Some([sx, sy]), turn: Some(turn), skew: Some(skew) })
}

/// A glyph object's glyphset renamed: whether any were.
fn reglyph(pages: &mut BTreeMap<String, PageLayers>, from: &str, to: &str) -> bool {
    let mut changed = false;
    for page in pages.values_mut() {
        for layer in &mut page.layers {
            for object in &mut layer.objects {
                if let Object::Glyph(g) = object
                    && g.glyphset == from {
                    g.glyphset = to.to_string();
                    changed = true;
                }
            }
        }
    }
    changed
}

/// A script for the text preview: `text` set in glyphset `font`, a line of
/// it to a line of the page, as journals set it (write_line). As the web
/// editor's preview is.
pub fn preview_script(font: &str, ternary: bool, text: &str, size: f64, seed: i64) -> String {
    use crate::style_form::{rhai_float, rhai_string};
    let mut lines = vec![
        format!("seed({});", seed),
        format!(
            "let hand = #{{ type: new_type_style({}({}), {}), style: new_style(new_brush_style(\"#2b1d12\", \"Ink Pen\", 2.2, #{{ min_pressure: 0.4, max_pressure: 0.8 }}), new_handwriting_style()) }};",
            if ternary { "ternary_glyphset" } else { "glyphset" },
            rhai_string(font),
            rhai_float(size)
        ),
        "let page = new_page();".to_string(),
    ];
    for (i, line) in text.split('\n').enumerate() {
        if line.trim().is_empty() {
            continue;
        }
        lines.push(format!("page.add(write_line({}, vec2(0.0, {}), hand));", rhai_string(line), rhai_float(i as f64 * size * 2.4)));
    }
    lines.push("journal_entry.add(page);".into());
    lines.join("\n") + "\n"
}

impl Editor {
    fn own_glyphset_path(&self, name: &str) -> PathBuf {
        self.journal.dir.join("glyphsets").join(format!("{}.json", name))
    }

    fn library_glyphset_path(&self, name: &str) -> PathBuf {
        self.library_dir.join("glyphsets").join(format!("{}.json", name))
    }

    /// Read the glyphsets again where their files have changed; list them.
    pub(crate) fn refresh_glyphsets(&mut self) {
        self.glyphs.stale = false;
        let resources = self.journal.resources(Resources::dir(&self.library_dir));
        let names = resources.glyphsets.names().unwrap_or_default();
        let mut load_error = None;
        let mut fonts = Vec::new();
        for name in &names {
            let path = resources.glyphsets.path(name);
            let Ok(text) = std::fs::read_to_string(&path) else { continue };
            let known = self.glyphs.fonts.iter().find(|f| f.name == *name);
            if let Some(font) = known.filter(|_| self.glyphs.texts.get(name) == Some(&text)) {
                fonts.push(font.clone());
                continue;
            }
            match file::parse_font(name, &text) {
                Ok(font) => {
                    self.glyphs.texts.insert(name.clone(), text);
                    fonts.push(font);
                }
                Err(err) => load_error = Some(format!("{} isn't a glyphset: {}", path.display(), err)),
            }
        }
        self.glyphs.texts.retain(|name, _| names.contains(name));
        self.glyphs.fonts = fonts;
        self.glyphs.load_error = load_error;
        self.glyphs.items = names
            .iter()
            .map(|name| {
                let origin = match (self.own_glyphset_path(name).exists(), self.library_glyphset_path(name).exists()) {
                    (true, true) => Origin::Copy,
                    (true, false) => Origin::Own,
                    _ => Origin::Library,
                };
                GlyphsetItem { name: name.clone(), origin, glyphs: self.glyphs.fonts.iter().find(|f| f.name == *name).map_or(0, |f| f.glyphs.len()) }
            })
            .collect();
        if self.glyphs.open.as_ref().is_some_and(|name| self.glyphs.font().is_none() && !names.contains(name)) {
            self.close_glyphset();
        }
        self.glyphs.recompute();
        self.glyphs.fields_from = None;
    }

    /// Files changed (from the journal's directory or the library's), or
    /// everything did: the glyphsets are read again, and the pictures, if
    /// any of theirs did.
    pub(crate) fn glyph_files_changed(&mut self, everything: bool, files: &[String]) {
        if everything || files.iter().any(|f| f.starts_with("glyphsets/")) {
            self.glyphs.stale = true;
        }
        if everything || files.iter().any(|f| f.starts_with("images/")) {
            self.glyphs.pictures.clear();
            if let Some((_, old, _)) = self.glyphs.warped.take() {
                self.glyphs.retired.push(old);
            }
        }
    }

    /// Show glyphset `name` in the glyph editor.
    pub(crate) fn open_glyphset(&mut self, name: &str, cx: &mut Context<Editor>) {
        if self.glyphs.stale || self.glyphs.fonts.is_empty() {
            self.refresh_glyphsets();
        }
        if !self.glyphs.fonts.iter().any(|f| f.name == name) {
            return;
        }
        if let (Some(open), Some(selection)) = (self.glyphs.open.clone(), self.glyphs.selection) {
            self.glyphs.left_on.insert(open, selection);
        }
        self.glyphs.open = Some(name.to_string());
        self.glyphs.selection = self.glyphs.left_on.get(name).copied().or(Some((0, 0)));
        self.glyphs.recompute();
        self.glyphs.unpick();
        self.glyphs.showing = true;
        self.glyphs.showing_panel = true;
        self.glyphs.focus_wanted = true;
        self.styles.showing_editor = false;
        self.glyphs.canvas.fit_wanted = true;
        self.glyphs.fields_from = None;
        self.glyphs.glyph_problem = None;
        self.glyphs.scrolled_to = None;
        self.glyph_preview_soon(cx);
        cx.notify();
    }

    pub(crate) fn close_glyphset(&mut self) {
        self.glyphs.open = None;
        self.glyphs.showing = false;
        self.glyphs.showing_panel = false;
        self.glyphs.selection = None;
        self.glyphs.unpick();
        self.glyphs.fields_from = None;
    }

    /// Show glyph `glyph`'s variant `variant`.
    pub(crate) fn select_glyph(&mut self, glyph: usize, variant: usize, cx: &mut Context<Editor>) {
        if self.glyphs.selection == Some((glyph, variant)) {
            return;
        }
        self.glyphs.selection = Some((glyph, variant));
        self.glyphs.keep_selection();
        self.glyphs.unpick();
        self.glyphs.canvas.fit_wanted = true;
        self.glyphs.fields_from = None;
        self.glyphs.glyph_problem = None;
        self.glyphs.link_problem = None;
        self.glyphs.reference_problem = None;
        if let Some(glyph) = self.glyphs.glyph()
            && let Some(reference) = &glyph.reference {
            self.glyphs.last_reference = Some((glyph.key.clone(), reference.clone()));
        }
        // A tool for what the glyph hasn't got: back to selecting.
        if (self.glyphs.tool == GlyphTool::Parent && self.glyphs.link().is_none()) || (self.glyphs.tool == GlyphTool::Reference && self.glyphs.glyph().is_none_or(|g| g.reference.is_none())) {
            self.glyphs.tool = GlyphTool::Select;
        }
        cx.notify();
    }

    // ---- changes ----

    /// The open glyphset changed by `change` (none if it doesn't change
    /// it), as step `step` of the history (or part of the last, under the
    /// same `merge` key), written if nothing's wrong with it.
    pub(crate) fn change_glyphset(&mut self, step: &str, merge: Option<&str>, change: impl FnOnce(&Font) -> Option<Font>, cx: &mut Context<Editor>) -> bool {
        let Some(at) = self.glyphs.font_index() else { return false };
        let Some(next) = change(&self.glyphs.fonts[at]) else { return false };
        if next == self.glyphs.fonts[at] {
            return false;
        }
        self.glyphs.fonts[at] = next;
        // While a drag's going on, written now and then.
        if self.glyphs.live {
            if self.glyphs.draft_written.is_some_and(|t| t.elapsed() < LIVE_EVERY) {
                self.glyphs.unwritten = Some((step.to_string(), merge.map(str::to_string)));
                cx.notify();
                return true;
            }
            self.glyphs.draft_written = Some(std::time::Instant::now());
        }
        self.glyphs.unwritten = None;
        self.glyphs.recompute();
        self.glyphs.fields_from = None;
        self.write_glyphset(step, merge, cx);
        cx.notify();
        true
    }

    /// A drag's over: write what it left unwritten.
    pub(crate) fn finish_live(&mut self, cx: &mut Context<Editor>) {
        self.glyphs.live = false;
        self.glyphs.draft_written = None;
        if let Some((step, merge)) = self.glyphs.unwritten.take() {
            self.glyphs.recompute();
            self.glyphs.fields_from = None;
            self.write_glyphset(&step, merge.as_deref(), cx);
            cx.notify();
        }
    }

    /// Write the open glyphset, if nothing's wrong with it.
    fn write_glyphset(&mut self, step: &str, merge: Option<&str>, cx: &mut Context<Editor>) {
        let Some(font) = self.glyphs.font().cloned() else { return };
        self.glyphs.engine_problem = None;
        if self.glyphs.problems.iter().any(|p| p.font == font.name) {
            return;
        }
        let text = file::serialize_font(&font);
        // As fonts.rs reads it, with the glyphsets it falls back to.
        let mut files = vec![(font.name.clone(), format!("glyphsets/{}.json", font.name), text.clone())];
        let mut next = file::fallback_of(&font);
        while let Some(name) = next.filter(|n| !files.iter().any(|(f, ..)| f == n)) {
            let Some(other) = self.glyphs.fonts.iter().find(|f| f.name == name) else { break };
            files.push((name.clone(), format!("glyphsets/{}.json", name), file::serialize_font(other)));
            next = file::fallback_of(other);
        }
        if let Err(err) = FontBook::from_files(files) {
            self.glyphs.engine_problem = Some(err);
            return;
        }
        let path = self.own_glyphset_path(&font.name);
        let before = std::fs::read_to_string(&path).ok();
        if before.as_deref() == Some(text.as_str()) {
            return;
        }
        if before.is_none() && std::fs::read_to_string(self.library_glyphset_path(&font.name)).ok().as_deref() == Some(text.as_str()) {
            return;
        }
        if let Err(err) = model::write_file(&path, Some(&text)) {
            self.say(Level::Error, format!("couldn't save the glyphset {}: {}", font.name, err), cx);
            return;
        }
        self.glyphs.texts.insert(font.name.clone(), text.clone());
        self.history.push(step, vec![FileChange { path: path.clone(), before, after: Some(text.clone()) }], merge);
        if let Some(item) = self.glyphs.items.iter_mut().find(|i| i.name == font.name) {
            if item.origin == Origin::Library {
                item.origin = Origin::Copy;
            }
            item.glyphs = font.glyphs.len();
        }
        self.wrote(vec![(path, Some(text))], None, cx);
        self.glyphs.stale = false;
        self.run_soon(cx);
        self.glyph_preview_soon(cx);
    }

    /// The glyph shown changed by `change`.
    fn change_glyph(&mut self, step: &str, merge: Option<&str>, change: impl FnOnce(&Glyph) -> Glyph, cx: &mut Context<Editor>) -> bool {
        let Some((at, _)) = self.glyphs.selection else { return false };
        self.change_glyphset(step, merge, |font| {
            let mut font = font.clone();
            let glyph = font.glyphs.get(at)?;
            font.glyphs[at] = change(glyph);
            Some(font)
        }, cx)
    }

    /// The variant shown set to `path` (a linked glyph's own strokes).
    pub(crate) fn set_glyph_path(&mut self, path: &[gp::Stroke], step: &str, merge: Option<&str>, cx: &mut Context<Editor>) {
        let Some((_, variant)) = self.glyphs.selection else { return };
        let d = gp::format_path(path);
        self.change_glyph(step, merge, |glyph| {
            let mut glyph = glyph.clone();
            match &mut glyph.link {
                Some(link) => link.add = (!d.trim().is_empty()).then(|| d.clone()),
                None => {
                    if let Some(v) = glyph.variants.get_mut(variant) {
                        *v = d.clone();
                    }
                }
            }
            glyph
        }, cx);
    }

    /// The variant shown changed by `change`, if it reads.
    pub(crate) fn edit_glyph_path(&mut self, step: &str, merge: Option<&str>, change: impl FnOnce(&GlyphPath) -> GlyphPath, cx: &mut Context<Editor>) {
        let Some(Ok(path)) = self.glyphs.current() else { return };
        let next = change(&path);
        self.set_glyph_path(&next, step, merge, cx);
    }

    pub(crate) fn delete_picked(&mut self, cx: &mut Context<Editor>) {
        if let Some(segment) = self.glyphs.picked_segment {
            self.edit_glyph_path("Delete Curve", None, |p| edit::delete_segment(p, segment), cx);
        } else if !self.glyphs.picked.is_empty() {
            let refs = self.glyphs.picked.clone();
            self.edit_glyph_path("Delete Points", None, |p| edit::delete_points(p, &refs), cx);
        }
        self.glyphs.picked.clear();
        self.glyphs.picked_segment = None;
    }

    pub(crate) fn convert_picked(&mut self, kind: Kind, cx: &mut Context<Editor>) {
        if let Some(segment) = self.glyphs.picked_segment {
            let step = match kind {
                Kind::L => "Make a Line",
                Kind::Q => "Make a Quadratic",
                Kind::C => "Make a Cubic",
            };
            self.edit_glyph_path(step, None, |p| edit::convert(p, segment, kind), cx);
        }
    }

    /// Split the picked segment in half, picking the anchor added.
    pub(crate) fn split_picked(&mut self, cx: &mut Context<Editor>) {
        let (Some(segment), Some(Ok(path))) = (self.glyphs.picked_segment, self.glyphs.current()) else { return };
        let (split, anchor) = edit::split_at(&path, segment, 0.5);
        self.set_glyph_path(&split, "Split Curve", None, cx);
        self.glyphs.picked_segment = None;
        self.glyphs.picked = vec![anchor];
    }

    /// The stroke what's picked belongs to.
    pub(crate) fn picked_stroke(&self) -> Option<usize> {
        self.glyphs.picked_segment.map(|s| s.s).or_else(|| self.glyphs.picked.first().map(|r| r.s))
    }

    pub(crate) fn toggle_closed(&mut self, cx: &mut Context<Editor>) {
        let (Some(s), Some(Ok(path))) = (self.picked_stroke(), self.glyphs.current()) else { return };
        let Some(stroke) = path.get(s) else { return };
        let closed = !stroke.closed;
        self.set_glyph_path(&edit::set_closed(&path, s, closed), if closed { "Close Stroke" } else { "Open Stroke" }, None, cx);
    }

    pub(crate) fn reverse_picked(&mut self, cx: &mut Context<Editor>) {
        let Some(s) = self.picked_stroke() else { return };
        self.edit_glyph_path("Reverse Stroke", None, |p| edit::reverse(p, s), cx);
        self.glyphs.picked.clear();
        self.glyphs.picked_segment = None;
    }

    /// Move what's picked by (dx, dy), presses in a row undoing as one.
    pub(crate) fn nudge_picked(&mut self, dx: f64, dy: f64, cx: &mut Context<Editor>) {
        let refs = self.glyphs.picked.clone();
        if refs.is_empty() {
            return;
        }
        self.edit_glyph_path("Nudge", Some("glyph-nudge"), |p| edit::move_points(p, &refs, Pt { x: dx, y: dy }), cx);
    }

    /// Add a glyph keyed `key` (a short line, to draw over), and show it.
    pub(crate) fn add_glyph(&mut self, key: &str, window: &mut Window, cx: &mut Context<Editor>) {
        let problem = match self.glyphs.font() {
            None => Some("no glyphset is open".to_string()),
            Some(_) if key.is_empty() => Some("a glyph needs a key: a character, or a name".to_string()),
            Some(font) if font.glyphs.iter().any(|g| g.key == key) => Some(format!("{} already has '{}'", font.name, key)),
            _ => None,
        };
        self.glyphs.find_problem = problem.clone();
        if problem.is_some() {
            cx.notify();
            return;
        }
        let at = self.glyphs.font().map_or(0, |f| f.glyphs.len());
        if self.change_glyphset(&format!("Add Glyph {}", key), None, |font| {
            let mut font = font.clone();
            font.glyphs.push(Glyph::blank(key));
            Some(font)
        }, cx)
        {
            self.glyphs.find.update(cx, |state, cx| state.set_value("", window, cx));
            self.select_glyph(at, 0, cx);
        }
    }

    pub(crate) fn rename_glyph(&mut self, key: &str, window: &mut Window, cx: &mut Context<Editor>) {
        let (Some(font), Some(glyph)) = (self.glyphs.font(), self.glyphs.glyph()) else { return };
        let key = key.to_string();
        let old = glyph.key.clone();
        if key == old {
            return;
        }
        let problem = if key.is_empty() {
            Some("a glyph needs a key".to_string())
        } else if font.glyphs.iter().any(|g| g.key == key) {
            Some(format!("{} already has '{}'", font.name, key))
        } else {
            None
        };
        if let Some(problem) = problem {
            self.glyphs.glyph_problem = Some(problem);
            self.glyphs.key.update(cx, |state, cx| state.set_value(old.clone(), window, cx));
            cx.notify();
            return;
        }
        self.glyphs.glyph_problem = None;
        // Glyphs linked to it follow it to its new key.
        self.change_glyphset(&format!("Rename Glyph {}", old), None, |font| {
            let mut font = font.clone();
            for g in &mut font.glyphs {
                if g.key == old {
                    g.key = key.clone();
                }
                if let Some(link) = g.link.as_mut().filter(|l| l.from == old) {
                    link.from = key.clone();
                }
            }
            Some(font)
        }, cx);
    }

    /// Delete the glyph shown; glyphs linked to it keep what they draw, as
    /// paths of their own.
    pub(crate) fn delete_glyph(&mut self, cx: &mut Context<Editor>) {
        let (Some((at, _)), Some(glyph)) = (self.glyphs.selection, self.glyphs.glyph().cloned()) else { return };
        let drawn = self.glyphs.drawn.clone();
        self.change_glyphset(&format!("Delete Glyph {}", glyph.key), None, |font| {
            let mut font = font.clone();
            font.glyphs.remove(at);
            for g in &mut font.glyphs {
                if g.link.as_ref().is_some_and(|l| l.from == glyph.key) {
                    *g = detached(g, &drawn);
                }
            }
            Some(font)
        }, cx);
        self.glyphs.unpick();
        self.glyphs.fields_from = None;
    }

    /// A copy of the glyph shown, keyed as the copy's key says, shown:
    /// linked, drawn from it as it changes; or a glyph of its own, as it
    /// is.
    pub(crate) fn duplicate_glyph(&mut self, linked: bool, window: &mut Window, cx: &mut Context<Editor>) {
        let key = self.glyphs.copy_key.read(cx).value().trim().to_string();
        let (Some(font), Some(glyph), Some((at, _))) = (self.glyphs.font(), self.glyphs.glyph().cloned(), self.glyphs.selection) else { return };
        let problem = if key.is_empty() {
            Some("the copy needs a key: a character, or a name".to_string())
        } else if font.glyphs.iter().any(|g| g.key == key) {
            Some(format!("{} already has '{}'", font.name, key))
        } else {
            None
        };
        self.glyphs.glyph_problem = problem.clone();
        if problem.is_some() {
            cx.notify();
            return;
        }
        let copy = if linked {
            Glyph { key: key.clone(), variants: Vec::new(), list: false, link: Some(GlyphLink { from: glyph.key.clone(), place: Placement::default(), add: None }), reference: None }
        } else {
            Glyph { key: key.clone(), variants: glyph.variants.clone(), list: glyph.list, link: glyph.link.clone(), reference: None }
        };
        let step = if linked { format!("Linked Copy of {}", glyph.key) } else { format!("Duplicate {}", glyph.key) };
        if self.change_glyphset(&step, None, |font| {
            let mut font = font.clone();
            font.glyphs.insert(at + 1, copy);
            Some(font)
        }, cx)
        {
            self.glyphs.copy_key.update(cx, |state, cx| state.set_value("", window, cx));
            self.select_glyph(at + 1, 0, cx);
        }
    }

    /// Draw the linked glyph shown with paths of its own, as it's drawn
    /// now: it no longer follows its parent.
    pub(crate) fn detach_glyph(&mut self, cx: &mut Context<Editor>) {
        if self.glyphs.link().is_none() || self.glyphs.draw_error().is_some() {
            return;
        }
        let drawn = self.glyphs.drawn.clone();
        self.change_glyph("Detach Glyph", None, |g| detached(g, &drawn), cx);
    }

    /// Link the glyph shown to `from` instead.
    pub(crate) fn relink_glyph(&mut self, from: &str, cx: &mut Context<Editor>) {
        let (Some(font), Some(glyph)) = (self.glyphs.font(), self.glyphs.glyph()) else { return };
        if glyph.link.as_ref().is_none_or(|l| l.from == from) {
            return;
        }
        if file::linked_to(font, &glyph.key).contains(from) {
            self.glyphs.link_problem = Some(format!("'{}' is drawn from '{}': they'd loop", from, glyph.key));
            cx.notify();
            return;
        }
        self.glyphs.link_problem = None;
        let from = from.to_string();
        self.change_glyph("Link Glyph", None, |g| {
            let mut g = g.clone();
            if let Some(link) = &mut g.link {
                link.from = from;
            }
            g
        }, cx);
    }

    /// The linked glyph shown's placement changed by `change`.
    pub(crate) fn set_link_placement(&mut self, step: &str, merge: Option<&str>, change: impl FnOnce(&Placement) -> Placement, cx: &mut Context<Editor>) {
        if self.glyphs.link().is_none() {
            return;
        }
        self.change_glyph(step, merge, |g| {
            let mut g = g.clone();
            if let Some(link) = &mut g.link {
                link.place = change(&link.place);
            }
            g
        }, cx);
    }

    /// Set the glyph shown's reference, or take it away.
    pub(crate) fn set_reference(&mut self, reference: Option<Reference>, step: &str, merge: Option<&str>, cx: &mut Context<Editor>) {
        if let (Some(r), Some(glyph)) = (&reference, self.glyphs.glyph()) {
            self.glyphs.last_reference = Some((glyph.key.clone(), r.clone()));
        }
        self.change_glyph(step, merge, |g| Glyph { reference: reference.clone(), ..g.clone() }, cx);
    }

    /// The glyph shown's reference changed by `change`.
    pub(crate) fn update_reference(&mut self, step: &str, merge: Option<&str>, change: impl FnOnce(&Reference) -> Reference, cx: &mut Context<Editor>) {
        let Some(reference) = self.glyphs.glyph().and_then(|g| g.reference.clone()) else { return };
        self.set_reference(Some(change(&reference)), step, merge, cx);
    }

    /// Part `part` of a placement (the link's, or the reference's) set to
    /// what's typed.
    pub(crate) fn set_placement_part(&mut self, reference: bool, part: usize, text: &str, cx: &mut Context<Editor>) {
        let Ok(v) = text.trim().parse::<f64>() else {
            self.glyphs.fields_from = None;
            cx.notify();
            return;
        };
        if !v.is_finite() {
            return;
        }
        if reference {
            self.update_reference("Place Picture", None, |r| Reference { place: with_part(&r.place, part, v), ..r.clone() }, cx);
        } else {
            self.set_link_placement("Place Parent", None, |p| with_part(p, part, v), cx);
        }
    }

    /// A placement (the link's, or the reference's) put through `t` after
    /// where it is: a mirror, a quarter turn; or, for none, put back where
    /// it started.
    pub(crate) fn transform_placement(&mut self, reference: bool, t: Option<file::Aff>, step: &str, cx: &mut Context<Editor>) {
        let change = |p: &Placement| match &t {
            Some(t) => {
                let m = file::then(&file::placement_affine(p), t);
                file::with_placement(p, &m)
            }
            None => Placement::default(),
        };
        if reference {
            self.update_reference(step, None, |r| Reference { place: change(&r.place), ..r.clone() }, cx);
        } else {
            self.set_link_placement(step, None, change, cx);
        }
    }

    /// Picture `name` behind the glyph: in place of the one it has, or
    /// fitted in -1..1, faint.
    pub(crate) fn use_picture(&mut self, name: &str, cx: &mut Context<Editor>) {
        let reference = match self.glyphs.glyph().and_then(|g| g.reference.clone()) {
            Some(r) if r.image == name => return,
            Some(r) => Reference { image: name.to_string(), ..r },
            None => Reference { image: name.to_string(), place: Placement::default(), opacity: Some(file::NEW_REFERENCE_OPACITY) },
        };
        self.glyphs.reference_problem = None;
        self.set_reference(Some(reference), "Reference Picture", None, cx);
    }

    /// Every picture the journal can use, its own and the library's, by
    /// name.
    pub(crate) fn picture_names(&self) -> Vec<String> {
        let resources = self.journal.resources(Resources::dir(&self.library_dir));
        let mut names = resources.png_images.names().unwrap_or_default();
        names.extend(resources.jpg_images.names().unwrap_or_default());
        names.sort();
        names.dedup();
        names
    }

    /// Picture `name`'s file, the journal's or the library's.
    pub(crate) fn picture_path(&self, name: &str) -> Option<PathBuf> {
        let resources = self.journal.resources(Resources::dir(&self.library_dir));
        [&resources.png_images, &resources.jpg_images].into_iter().find(|s| s.has(name)).map(|s| s.path(name))
    }

    /// A PNG or JPEG of the user's, added to the journal's pictures (named
    /// for its file), behind the glyph.
    pub(crate) fn import_picture(&mut self, cx: &mut Context<Editor>) {
        let chosen = cx.prompt_for_paths(PathPromptOptions { files: true, directories: false, multiple: false, prompt: Some("Use as the reference".into()) });
        cx.spawn(async move |this, cx| {
            let Ok(Ok(Some(paths))) = chosen.await else { return };
            let Some(path) = paths.into_iter().next() else { return };
            let _ = this.update(cx, |editor, cx| editor.add_picture(&path, cx));
        })
        .detach();
    }

    fn add_picture(&mut self, from: &std::path::Path, cx: &mut Context<Editor>) {
        let ext = match from.extension().and_then(|e| e.to_str()).map(str::to_ascii_lowercase).as_deref() {
            Some("png") => "png",
            Some("jpg" | "jpeg") => "jpg",
            _ => {
                self.glyphs.reference_problem = Some("A reference picture is a PNG or a JPEG.".into());
                cx.notify();
                return;
            }
        };
        let stem: String = from.file_stem().and_then(|s| s.to_str()).unwrap_or("reference").chars().map(|c| if c.is_ascii_alphanumeric() { c.to_ascii_lowercase() } else { '_' }).collect();
        let stem = if stem.trim_matches('_').is_empty() { "reference".to_string() } else { stem };
        let taken = self.picture_names();
        let name = std::iter::once(stem.clone()).chain((2..).map(|n| format!("{}_{}", stem, n))).find(|n| !taken.contains(n)).expect("a free name");
        let to = self.journal.dir.join("images").join(format!("{}.{}", name, ext));
        let copied = to.parent().map_or(Ok(()), std::fs::create_dir_all).and_then(|_| std::fs::copy(from, &to).map(|_| ()));
        if let Err(err) = copied {
            self.glyphs.reference_problem = Some(format!("couldn't copy the picture in: {}", err));
            cx.notify();
            return;
        }
        self.glyphs.pictures.remove(&name);
        self.use_picture(&name, cx);
    }

    /// Copy the variant shown as a new variant, and show it.
    pub(crate) fn duplicate_variant(&mut self, cx: &mut Context<Editor>) {
        let (Some((at, variant)), Some(glyph)) = (self.glyphs.selection, self.glyphs.glyph().cloned()) else { return };
        if glyph.link.is_some() {
            return;
        }
        let count = glyph.variants.len();
        if self.change_glyph("Duplicate Variant", None, |g| {
            let mut g = g.clone();
            g.list = true;
            g.variants.push(g.variants[variant].clone());
            g
        }, cx)
        {
            self.select_glyph(at, count, cx);
        }
    }

    pub(crate) fn delete_variant(&mut self, cx: &mut Context<Editor>) {
        let (Some((at, variant)), Some(glyph)) = (self.glyphs.selection, self.glyphs.glyph().cloned()) else { return };
        if glyph.link.is_some() || glyph.variants.len() <= 1 {
            return;
        }
        if self.change_glyph("Delete Variant", None, |g| {
            let mut g = g.clone();
            g.variants.remove(variant);
            g
        }, cx)
        {
            self.glyphs.selection = None;
            self.select_glyph(at, variant.saturating_sub(1), cx);
        }
    }

    /// Option `key` set to what's typed, a number, or taken off when it's
    /// cleared.
    pub(crate) fn set_glyph_number(&mut self, key: &str, text: &str, cx: &mut Context<Editor>) {
        let text = text.trim();
        let raw = if text.is_empty() {
            None
        } else {
            match text.parse::<f64>() {
                Ok(v) if v.is_finite() => Some(gp::num(v)),
                _ => {
                    self.glyphs.fields_from = None;
                    cx.notify();
                    return;
                }
            }
        };
        let label = if key == "space_width" { "Space Width" } else { "Character Padding" };
        let key = key.to_string();
        self.change_glyphset(label, None, |font| Some(file::with_option(font, &key, raw.clone())), cx);
    }

    pub(crate) fn set_fallback(&mut self, choice: Option<String>, cx: &mut Context<Editor>) {
        let name = choice.filter(|c| c != "none").map(|c| c.trim_end_matches(" (loops)").to_string());
        let raw = name.as_ref().map(|n| file::json_string(n, false));
        self.change_glyphset("Fallback", None, |font| Some(file::with_option(font, "fallback", raw.clone())), cx);
    }

    // ---- glyphsets ----

    fn free_glyphset_name(&self, wanted: &str) -> String {
        let taken = |name: &str| self.glyphs.item(name).is_some();
        if !taken(wanted) {
            return wanted.to_string();
        }
        (2..).map(|n| format!("{}_{}", wanted, n)).find(|name| !taken(name)).expect("a free name")
    }

    /// Make the glyphset files `changes` say, as one step.
    fn change_glyphset_files(&mut self, step: &str, changes: Vec<FileChange>, pages: Option<BTreeMap<String, PageLayers>>, window: &mut Window, cx: &mut Context<Editor>) -> bool {
        let done = self.change_files(step, changes, pages, window, cx);
        self.refresh_glyphsets();
        done
    }

    /// A new, empty glyphset of the journal's own, shown.
    pub(crate) fn new_glyphset(&mut self, window: &mut Window, cx: &mut Context<Editor>) {
        let name = self.free_glyphset_name("untitled");
        let text = file::serialize_font(&Font { name: name.clone(), options: Vec::new(), glyphs: Vec::new() });
        let path = self.own_glyphset_path(&name);
        if self.change_glyphset_files("New Glyphset", vec![FileChange { path, before: None, after: Some(text) }], None, window, cx) {
            self.open_glyphset(&name, cx);
            self.start_glyphset_rename(&name, window, cx);
        }
    }

    /// A copy of the open glyphset, of the journal's own.
    pub(crate) fn duplicate_glyphset(&mut self, window: &mut Window, cx: &mut Context<Editor>) {
        let Some(font) = self.glyphs.font().cloned() else { return };
        let copy = crate::style_form::copy_name(&font.name, |n| self.glyphs.item(n).is_some());
        let text = file::serialize_font(&Font { name: copy.clone(), ..font.clone() });
        let path = self.own_glyphset_path(&copy);
        if self.change_glyphset_files(&format!("Duplicate {}", font.name), vec![FileChange { path, before: None, after: Some(text) }], None, window, cx) {
            self.open_glyphset(&copy, cx);
            self.start_glyphset_rename(&copy, window, cx);
        }
    }

    /// Glyphset `name`'s file of the journal's own taken away: a glyphset
    /// of its own deleted, or its copy of the library's dropped.
    pub(crate) fn delete_glyphset(&mut self, name: &str, window: &mut Window, cx: &mut Context<Editor>) {
        let Some(item) = self.glyphs.item(name).cloned().filter(|i| i.origin != Origin::Library) else { return };
        let path = self.own_glyphset_path(name);
        let before = std::fs::read_to_string(&path).ok();
        let step = if item.origin == Origin::Copy { format!("Use the Library's {}", name) } else { format!("Delete {}", name) };
        let fallen_back = self.glyphs.fonts.iter().filter(|f| file::fallback_of(f).as_deref() == Some(name)).map(|f| f.name.clone()).collect::<Vec<_>>();
        if item.origin == Origin::Own && !fallen_back.is_empty() {
            self.say(Level::Warning, format!("{} fall{} back to {}: take that off first", fallen_back.join(", "), if fallen_back.len() == 1 { "s" } else { "" }, name), cx);
            return;
        }
        if self.change_glyphset_files(&step, vec![FileChange { path, before, after: None }], None, window, cx) && item.origin == Origin::Own {
            if self.glyphs.open.as_deref() == Some(name) {
                self.close_glyphset();
            }
            let used = self.model.pages.values().flat_map(|p| &p.layers).flat_map(|l| &l.objects).filter(|o| matches!(o, Object::Glyph(g) if g.glyphset == name)).count();
            if used > 0 {
                self.say(Level::Warning, format!("{} glyph{} here {} from {}, which is gone; undo to have it back", used, if used == 1 { "" } else { "s" }, if used == 1 { "is" } else { "are" }, name), cx);
            }
        }
    }

    pub(crate) fn start_glyphset_rename(&mut self, name: &str, window: &mut Window, cx: &mut Context<Editor>) {
        let state = cx.new(|cx| InputState::new(window, cx).default_value(name.to_string()));
        let subscription = cx.subscribe_in(&state, window, |editor: &mut Editor, _, event: &InputEvent, window, cx| {
            if matches!(event, InputEvent::PressEnter { .. } | InputEvent::Blur) {
                editor.finish_glyphset_rename(window, cx);
            }
        });
        state.update(cx, |state, cx| {
            state.focus(window, cx);
            state.select_all(window, cx);
        });
        self.glyphs.rename = Some((name.to_string(), state, subscription));
        cx.notify();
    }

    fn finish_glyphset_rename(&mut self, window: &mut Window, cx: &mut Context<Editor>) {
        let Some((old, state, _)) = self.glyphs.rename.take() else { return };
        let new = state.read(cx).value().trim().to_string();
        cx.notify();
        if new == old || new.is_empty() {
            return;
        }
        if !new.chars().all(|c| c.is_ascii_alphanumeric() || c == '_') {
            self.say(Level::Warning, format!("a glyphset's name is letters, digits and _ only, so not \"{}\"", new), cx);
            return;
        }
        if self.glyphs.item(&new).is_some() {
            self.say(Level::Warning, format!("there's a glyphset called {} already", new), cx);
            return;
        }
        self.rename_glyphset(&old, &new, window, cx);
    }

    /// Glyphset `old`, the journal's own, named `new`: what falls back to
    /// it, and the glyphs placed from it, follow it.
    pub(crate) fn rename_glyphset(&mut self, old: &str, new: &str, window: &mut Window, cx: &mut Context<Editor>) {
        let Some(item) = self.glyphs.item(old).cloned() else { return };
        if item.origin != Origin::Own {
            self.say(Level::Warning, format!("the library has {}: duplicate it under the new name instead", old), cx);
            return;
        }
        let Some(font) = self.glyphs.fonts.iter().find(|f| f.name == old).cloned() else { return };
        let path = self.own_glyphset_path(old);
        let before = std::fs::read_to_string(&path).ok();
        let mut changes = vec![
            FileChange { path, before, after: None },
            FileChange { path: self.own_glyphset_path(new), before: None, after: Some(file::serialize_font(&Font { name: new.to_string(), ..font })) },
        ];
        let raw = file::json_string(old, false);
        for other in self.glyphs.fonts.iter().filter(|f| f.name != old && file::option_raw(f, "fallback") == Some(raw.as_str())) {
            let path = self.own_glyphset_path(&other.name);
            if let Ok(before) = std::fs::read_to_string(&path) {
                changes.push(FileChange { path, before: Some(before), after: Some(file::serialize_font(&file::with_option(other, "fallback", Some(file::json_string(new, false))))) });
            }
        }
        let this_entry = self.entry_name();
        for entry in self.journal.manifest.entries.clone() {
            if entry == this_entry {
                continue;
            }
            let path = self.journal.edits_path(&entry);
            let Ok(text) = std::fs::read_to_string(&path) else { continue };
            let Ok(edits) = Edits::parse(&text) else { continue };
            let mut pages = edits.pages.clone();
            if reglyph(&mut pages, old, new)
                && let Ok(Some(after)) = model::splice(Some(&text), &pages) {
                changes.push(FileChange { path, before: Some(text), after: Some(after) });
            }
        }
        let mut pages = self.model.pages.clone();
        let pages = reglyph(&mut pages, old, new).then_some(pages);
        let was_open = self.glyphs.open.as_deref() == Some(old);
        if self.change_glyphset_files(&format!("Rename {}", old), changes, pages, window, cx) {
            if was_open {
                self.glyphs.open = None;
                self.open_glyphset(new, cx);
            }
            let named = self.journal.manifest.entries.iter().any(|entry| std::fs::read_to_string(self.journal.entry_path(entry)).is_ok_and(|s| s.contains(&format!("\"{}\"", old))));
            if named {
                self.say(Level::Warning, format!("scripts that name \"{}\" still name it that: they need changing to \"{}\"", old, new), cx);
            }
        }
    }

    // ---- the text preview ----

    pub(crate) fn glyph_preview_soon(&mut self, cx: &mut Context<Editor>) {
        self.glyphs.preview_soon = Some(cx.spawn(async move |this, cx| {
            cx.background_executor().timer(PREVIEW_AFTER).await;
            let _ = this.update(cx, |editor, cx| editor.request_glyph_preview(cx));
        }));
    }

    fn request_glyph_preview(&mut self, cx: &mut Context<Editor>) {
        let Some(font) = self.glyphs.font() else { return };
        // A glyphset with something wrong isn't written: the preview would
        // show the last good one.
        let text = self.glyphs.preview_text.read(cx).value().to_string();
        let size = self.glyphs.preview_size.read(cx).value().trim().parse::<f64>().ok().filter(|s| (4.0..=400.0).contains(s)).unwrap_or(60.0);
        let seed = self.glyphs.preview_seed.read(cx).value().trim().parse::<i64>().unwrap_or(0);
        let script = preview_script(&font.name, file::is_ternary(font), &text, size, seed);
        self.glyphs.preview_request += 1;
        self.glyphs.preview_busy = true;
        let px_per_unit = 0.5 * self.view.scale_factor.max(1.0);
        let _ = self.worker.try_send(Request::Preview { of: PreviewOf::Glyphs, request: self.glyphs.preview_request, script, px_per_unit });
        cx.notify();
    }

    pub(crate) fn on_glyph_preview(&mut self, request: u64, image: Result<image::RgbaImage, String>, missing: Option<String>, cx: &mut Context<Editor>) {
        if request != self.glyphs.preview_request {
            return;
        }
        self.glyphs.preview_busy = false;
        match image {
            Ok(image) => {
                if let Some(old) = self.glyphs.preview.replace(crate::page_view::render_image(image)) {
                    self.glyphs.retired.push(old);
                }
                self.glyphs.preview_error = None;
            }
            Err(err) => self.glyphs.preview_error = Some(err),
        }
        self.glyphs.preview_missing = missing;
        cx.notify();
    }

    /// Pick other variants in the preview.
    pub(crate) fn reroll_preview(&mut self, window: &mut Window, cx: &mut Context<Editor>) {
        let seed = self.glyphs.preview_seed.read(cx).value().trim().parse::<i64>().unwrap_or(0) + 1;
        self.glyphs.preview_seed.update(cx, |state, cx| state.set_value(seed.to_string(), window, cx));
        self.request_glyph_preview(cx);
    }

    // ---- the fields ----

    /// Show what's open in the fields, if it's changed since they were
    /// set (leaving the one being typed in alone).
    pub(crate) fn refresh_glyph_fields(&mut self, window: &mut Window, cx: &mut Context<Editor>) {
        for image in self.glyphs.retired.drain(..) {
            let _ = window.drop_image(image);
        }
        if self.glyphs.stale {
            self.refresh_glyphsets();
        }
        let Some(font) = self.glyphs.font().cloned() else { return };
        let glyph = self.glyphs.glyph().cloned();
        let from = format!("{}|{:?}|{:?}|{:?}", font.name, self.glyphs.selection, font.options, glyph);
        if self.glyphs.fields_from.as_deref() == Some(from.as_str()) {
            return;
        }
        self.glyphs.fields_from = Some(from);
        let show = |state: &Entity<InputState>, value: String, window: &mut Window, cx: &mut Context<Editor>| {
            if Focusable::focus_handle(state.read(cx), cx).is_focused(window) || state.read(cx).value().as_ref() == value {
                return;
            }
            state.update(cx, |state, cx| state.set_value(value, window, cx));
        };
        show(&self.glyphs.padding.clone(), file::option_raw(&font, "character_padding").unwrap_or("").to_string(), window, cx);
        show(&self.glyphs.space.clone(), file::option_raw(&font, "space_width").unwrap_or("").to_string(), window, cx);
        // The fallbacks: any other glyphset, marked if it would loop.
        let fallback = file::fallback_of(&font);
        let mut choices = vec!["none".to_string()];
        for other in self.glyphs.fonts.iter().filter(|f| f.name != font.name) {
            let tried: Vec<Font> = self.glyphs.fonts.iter().map(|f| if f.name == font.name { file::with_option(f, "fallback", Some(file::json_string(&other.name, false))) } else { f.clone() }).collect();
            let loops = file::fallback_loop(&tried, &font.name).is_some();
            choices.push(if loops { format!("{} (loops)", other.name) } else { other.name.clone() });
        }
        let chosen = fallback.clone().unwrap_or_else(|| "none".to_string());
        self.glyphs.fallback.update(cx, |state, cx| {
            state.set_items(choices, window, cx);
            state.set_selected_value(&chosen, window, cx);
        });
        let Some(glyph) = glyph else { return };
        show(&self.glyphs.key.clone(), glyph.key.clone(), window, cx);
        if let Some(link) = &glyph.link {
            let mut choices = self.glyphs.parent_choices();
            if !choices.contains(&link.from) {
                choices.push(link.from.clone());
            }
            let from = link.from.clone();
            self.glyphs.link_from.update(cx, |state, cx| {
                state.set_items(choices, window, cx);
                state.set_selected_value(&from, window, cx);
            });
            for (field, v) in self.glyphs.link_fields.clone().iter().zip(placement_values(&link.place)) {
                show(field, gp::num(v), window, cx);
            }
        }
        let pictures = self.picture_names();
        let chosen = glyph.reference.as_ref().map(|r| r.image.clone());
        self.glyphs.picture.update(cx, |state, cx| {
            state.set_items(pictures, window, cx);
            match &chosen {
                Some(name) => state.set_selected_value(name, window, cx),
                None => state.set_selected_index(None, window, cx),
            }
        });
        if let Some(reference) = &glyph.reference {
            for (field, v) in self.glyphs.reference_fields.clone().iter().zip(placement_values(&reference.place)) {
                show(field, gp::num(v), window, cx);
            }
            let opacity = reference.opacity.unwrap_or(1.0) as f32;
            self.glyphs.opacity.update(cx, |state, cx| state.set_value(opacity, window, cx));
        }
    }

    // ---- the panels ----

    /// The Glyphs tab: the glyphsets, and the open one's glyphs.
    pub(crate) fn glyphs_panel(&self, cx: &mut Context<Editor>) -> impl IntoElement + use<> {
        let theme = cx.theme();
        let (active, hover, muted, warning, border) = (theme.list_active, theme.list_hover, theme.muted_foreground, theme.warning, theme.border);
        let mut sets = v_flex().id("glyphsets").max_h(px(260.)).overflow_y_scroll().p_2().gap_0p5();
        sets = sets.child(
            h_flex()
                .px_1()
                .pb_1()
                .justify_between()
                .child(div().text_xs().text_color(muted).child("Glyphsets"))
                .child(Button::new("new-glyphset").icon(IconName::Plus).ghost().xsmall().tooltip("New glyphset").on_click(cx.listener(|this, _, window, cx| this.new_glyphset(window, cx)))),
        );
        let used: Vec<String> = self.model.pages.values().flat_map(|p| &p.layers).flat_map(|l| &l.objects).filter_map(|o| if let Object::Glyph(g) = o { Some(g.glyphset.clone()) } else { None }).collect();
        for (index, item) in self.glyphs.items.iter().enumerate() {
            let open = self.glyphs.open.as_deref() == Some(item.name.as_str());
            let origin = item.origin;
            let here = used.iter().filter(|n| **n == item.name).count();
            let from = match origin {
                Origin::Own => "journal",
                Origin::Library => "library",
                Origin::Copy => "journal's copy",
            };
            let mut about = format!("{} · {} glyph{}", from, item.glyphs, if item.glyphs == 1 { "" } else { "s" });
            if here > 0 {
                about.push_str(&format!(" · {} here", here));
            }
            let title: AnyElement = match &self.glyphs.rename {
                Some((renaming, state, _)) if *renaming == item.name => Input::new(state).xsmall().into_any_element(),
                _ => h_flex()
                    .gap_1()
                    .min_w_0()
                    .child(div().truncate().text_sm().when(open, |d| d.font_weight(FontWeight::SEMIBOLD)).child(item.name.clone()))
                    .when(origin == Origin::Copy, |d| d.child(div().text_xs().text_color(warning).child("⚠")))
                    .into_any_element(),
            };
            let (open_name, rename_name, delete_name) = (item.name.clone(), item.name.clone(), item.name.clone());
            sets = sets.child(
                h_flex()
                    .id(("glyphset-item", index))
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
                            Button::new(("glyphset-delete", index))
                                .icon(icon)
                                .ghost()
                                .xsmall()
                                .tooltip(tip)
                                .on_click(cx.listener(move |this, _, window, cx| this.delete_glyphset(&delete_name, window, cx))),
                        )
                    })
                    .on_click(cx.listener(move |this, event: &ClickEvent, window, cx| {
                        if event.click_count() >= 2 && origin == Origin::Own {
                            this.start_glyphset_rename(&rename_name, window, cx);
                        } else {
                            this.open_glyphset(&open_name, cx);
                        }
                    })),
            );
        }
        let glyphs = self.glyphs.font().map(|_| self.glyph_list(cx));
        v_flex().size_full().child(sets).children(glyphs.map(|list| v_flex().flex_1().min_h_0().border_t_1().border_color(border).child(list)))
    }

    /// The open glyphset's glyphs: a row each, its key and its variants
    /// drawn, to pick one; and a field to find or add one.
    fn glyph_list(&self, cx: &mut Context<Editor>) -> AnyElement {
        let theme = cx.theme();
        let (active, hover, muted, danger, foreground, linked, border) = (theme.list_active, theme.list_hover, theme.muted_foreground, theme.danger, theme.foreground, hsla(0.58, 0.53, 0.35, 1.0), theme.border);
        let filter = self.glyphs.find.read(cx).value().trim().to_string();
        let font = self.glyphs.font().expect("an open glyphset");
        let can_add = !filter.is_empty() && !font.glyphs.iter().any(|g| g.key == filter);
        // One frame for every glyph's drawing, so they keep their sizes
        // against each other.
        let mut b = [-1.0f64, -1.0, 1.0, 1.0];
        for glyph in &font.glyphs {
            if let Some(first) = self.glyphs.drawn_variants(&glyph.key).first()
                && let Some(g) = gp::bounds(first) {
                b = [b[0].min(g[0]), b[1].min(g[1]), b[2].max(g[2]), b[3].max(g[3])];
            }
        }
        let side = (b[2] - b[0]).max(b[3] - b[1]) + 0.2;
        let frame = [(b[0] + b[2]) / 2.0 - side / 2.0, (b[1] + b[3]) / 2.0 - side / 2.0, side];
        let rows: Rc<Vec<(usize, String, Option<String>, Vec<GlyphPath>)>> = Rc::new(
            font.glyphs.iter().enumerate().filter(|(_, g)| filter.is_empty() || g.key.contains(&filter)).map(|(i, g)| (i, g.key.clone(), g.link.as_ref().map(|l| l.from.clone()), self.glyphs.drawn_variants(&g.key))).collect(),
        );
        let selection = self.glyphs.selection;
        let editor = cx.entity().downgrade();
        let count = rows.len();
        let list = uniform_list("glyph-rows", count, move |range, _, _| {
            range
                .map(|row| {
                    let (index, key, from, variants) = rows[row].clone();
                    let selected = selection.is_some_and(|(g, _)| g == index);
                    let color = if from.is_some() { linked } else { foreground };
                    let thumbs = variants.into_iter().enumerate().map(|(v, path)| {
                        let on = selection == Some((index, v));
                        let editor = editor.clone();
                        div()
                            .id(SharedString::from(format!("glyph-{}-{}", index, v)))
                            .size(px(30.))
                            .flex_none()
                            .rounded_sm()
                            .border_1()
                            .border_color(if on { danger } else { border })
                            .bg(white())
                            .child(thumbnail(path, frame, color))
                            .on_click(move |_, _, cx| {
                                let _ = editor.update(cx, |this, cx| this.select_glyph(index, v, cx));
                            })
                    });
                    h_flex()
                        .id(("glyph-row", row))
                        .h(px(38.))
                        .px_2()
                        .gap_2()
                        .when(selected, move |d| d.bg(active))
                        .hover(move |s| s.bg(hover))
                        .child(
                            v_flex()
                                .w(px(44.))
                                .flex_none()
                                .child(div().text_sm().truncate().child(key.clone()))
                                .children(from.map(|f| div().text_xs().text_color(muted).truncate().child(format!("↳{}", f)))),
                        )
                        .child(h_flex().gap_1().overflow_hidden().children(thumbs))
                })
                .collect::<Vec<_>>()
        })
        .track_scroll(&self.glyphs.list_scroll)
        .flex_1();
        v_flex()
            .size_full()
            .child(
                h_flex()
                    .p_2()
                    .gap_1()
                    .child(div().flex_1().child(Input::new(&self.glyphs.find).xsmall()))
                    .child(
                        Button::new("add-glyph")
                            .label("Add")
                            .xsmall()
                            .disabled(!can_add)
                            .tooltip(if can_add { format!("Add the glyph {}", filter) } else { "Type a key the glyphset hasn't got to add it".to_string() })
                            .on_click(cx.listener(move |this, _, window, cx| {
                                let key = this.glyphs.find.read(cx).value().to_string();
                                this.add_glyph(&key, window, cx);
                            })),
                    ),
            )
            .children(self.glyphs.find_problem.clone().map(|p| div().px_2().text_xs().text_color(danger).child(p)))
            .child(if count == 0 { div().p_2().text_xs().text_color(muted).child(if filter.is_empty() { "No glyphs yet" } else { "No glyphs match" }).into_any_element() } else { list.into_any_element() })
            .into_any_element()
    }

    /// The right panel's glyphset tab: its options, the glyph shown, its
    /// link and reference picture, and anything wrong.
    pub(crate) fn glyphset_editor(&self, cx: &mut Context<Editor>) -> Option<AnyElement> {
        let font = self.glyphs.font()?;
        let item = self.glyphs.item(&font.name)?;
        let theme = cx.theme();
        let (muted, danger, warning, border) = (theme.muted_foreground, theme.danger, theme.warning, theme.border);
        let section = |title: &'static str| v_flex().gap_1p5().pt_3().mt_1().border_t_1().border_color(border).child(div().text_sm().font_weight(FontWeight::SEMIBOLD).child(title));
        let hint = |text: String| div().text_xs().text_color(muted).whitespace_normal().child(text);
        let problem = |text: String| div().text_xs().text_color(danger).whitespace_normal().child(text);
        let row = |label: &'static str, control: AnyElement| h_flex().gap_2().child(div().w(px(112.)).flex_none().text_xs().text_color(muted).child(label)).child(div().flex_1().min_w_0().child(control));
        let origin = match item.origin {
            Origin::Own => "The journal's own.",
            Origin::Library => "The library's: a change gives the journal a copy, which stands in for it.",
            Origin::Copy => "The journal's copy of the library's.",
        };
        let option_problem = |key: &str| self.glyphs.problems.iter().find(|p| p.font == font.name && p.option.as_deref() == Some(key)).map(|p| p.message.clone());
        let mut panel = v_flex().id("glyphset-editor").size_full().overflow_y_scroll().p_3().gap_1().child(
            h_flex()
                .justify_between()
                .child(v_flex().min_w_0().child(div().font_weight(FontWeight::SEMIBOLD).truncate().child(font.name.clone())).child(hint(origin.to_string())))
                .child(
                    h_flex()
                        .gap_0p5()
                        .child(Button::new("duplicate-glyphset").icon(gpui_kit::assets::IconName::Copy).ghost().xsmall().tooltip("Duplicate it, as the journal's own").on_click(cx.listener(|this, _, window, cx| this.duplicate_glyphset(window, cx))))
                        .child(Button::new("close-glyphset").icon(IconName::Close).ghost().xsmall().tooltip("Close it").on_click(cx.listener(|this, _, _, cx| {
                            this.close_glyphset();
                            cx.notify();
                        }))),
                ),
        );
        if item.origin == Origin::Copy {
            let name = font.name.clone();
            panel = panel.child(Button::new("use-library-glyphset").label("Use the library's").xsmall().tooltip("Drop the journal's copy").on_click(cx.listener(move |this, _, window, cx| this.delete_glyphset(&name, window, cx))));
        }
        if let Some(err) = &self.glyphs.load_error {
            panel = panel.child(problem(err.clone()));
        }
        let wrong = self.glyphs.problems.iter().any(|p| p.font == font.name) || self.glyphs.engine_problem.is_some();
        panel = panel.child(hint(if wrong {
            "Something's wrong with it (see Notes): the journal keeps its last good glyphset until it's put right.".to_string()
        } else {
            "Pages use it as you edit it: every change is written to the journal's glyphsets/ at once.".to_string()
        }));

        // Options.
        let mut options = section("Options")
            .child(row("character_padding", Input::new(&self.glyphs.padding).xsmall().into_any_element()))
            .child(hint("Room between neighbouring glyphs' outlines, in font sizes.".into()))
            .children(option_problem("character_padding").map(problem))
            .child(row("space_width", Input::new(&self.glyphs.space).xsmall().into_any_element()))
            .child(hint(format!("A space's width, in font sizes ({} if not set).", file::DEFAULT_SPACE_WIDTH)))
            .children(option_problem("space_width").map(problem))
            .child(row("fallback", Select::new(&self.glyphs.fallback).xsmall().placeholder("none").into_any_element()))
            .child(hint("Where to look for characters this glyphset hasn't got.".into()))
            .children(option_problem("fallback").map(problem));
        for (key, raw) in font.options.iter().filter(|(k, _)| !["character_padding", "space_width", "fallback"].contains(&k.as_str())) {
            options = options.child(hint(format!("{} is set ({} characters of it); it's kept as it is.", key, raw.len())));
        }
        panel = panel.child(options);

        // The glyph.
        if let Some(glyph) = self.glyphs.glyph() {
            let (_, variant) = self.glyphs.selection.unwrap_or((0, 0));
            let children = self.glyphs.children();
            let linked = glyph.link.is_some();
            let mut part = section("Glyph")
                .child(row("key", Input::new(&self.glyphs.key).xsmall().into_any_element()))
                .child(hint(format!("Variant {} of {}. Press Enter to rename it; glyphs linked to it follow.", variant + 1, self.glyphs.variant_count())))
                .children(self.glyphs.glyph_problem.clone().map(problem))
                .child(
                    h_flex()
                        .gap_1()
                        .child(div().flex_1().child(Input::new(&self.glyphs.copy_key).xsmall()))
                        .child(Button::new("duplicate-glyph").label("Duplicate").xsmall().tooltip("A copy of this glyph under the key typed, to change on its own").on_click(cx.listener(|this, _, window, cx| this.duplicate_glyph(false, window, cx))))
                        .child(Button::new("linked-copy").label("Linked copy").xsmall().tooltip("A glyph drawn from this one and kept in step with it: move, turn, mirror or scale it, and give it strokes of its own").on_click(cx.listener(|this, _, window, cx| this.duplicate_glyph(true, window, cx)))),
                );
            if !children.is_empty() {
                part = part.child(hint(format!("Drawn from it, and changed with it: {}.", children.join(", "))));
            }
            part = part.child(
                h_flex()
                    .gap_1()
                    .flex_wrap()
                    .child(Button::new("duplicate-variant").label("Duplicate variant").xsmall().disabled(linked).tooltip(if linked { "A linked glyph has its parent's variants" } else { "Add a copy of this variant to draw differently" }).on_click(cx.listener(|this, _, _, cx| this.duplicate_variant(cx))))
                    .child(Button::new("delete-variant").label("Delete variant").xsmall().disabled(linked || glyph.variants.len() < 2).on_click(cx.listener(|this, _, _, cx| this.delete_variant(cx))))
                    .child(
                        Button::new("delete-glyph")
                            .label("Delete glyph")
                            .xsmall()
                            .tooltip(if children.is_empty() { "Delete it" } else { "Delete it: the glyphs drawn from it keep what they draw, as paths of their own" })
                            .on_click(cx.listener(|this, _, _, cx| this.delete_glyph(cx))),
                    ),
            );
            if let Some(Err(err)) = self.glyphs.current() {
                part = part.child(problem(format!("This variant's path data doesn't read: {}", err)));
            }
            panel = panel.child(part);

            // Its link.
            if let Some(link) = &glyph.link {
                let mut part = section("Linked")
                    .child(hint("Drawn from another glyph as that is now, placed as here, about the origin, with its own strokes over it. The Parent tool (P) moves, turns and scales it on the canvas.".into()))
                    .child(row("from", Select::new(&self.glyphs.link_from).xsmall().into_any_element()))
                    .children(self.glyphs.link_problem.clone().map(problem))
                    .children(self.glyphs.draw_error().map(problem))
                    .child(self.placement_fields(false, cx));
                part = part.child(
                    Button::new("detach-glyph")
                        .label("Detach")
                        .xsmall()
                        .disabled(self.glyphs.draw_error().is_some())
                        .tooltip(format!("Draw it with paths of its own, as it is now: it no longer follows {}", link.from))
                        .on_click(cx.listener(|this, _, _, cx| this.detach_glyph(cx))),
                );
                panel = panel.child(part);
            }

            // Its reference picture.
            let mut part = section("Reference picture");
            match &glyph.reference {
                Some(reference) => {
                    let missing = self.picture_path(&reference.image).is_none();
                    part = part.child(row("picture", Select::new(&self.glyphs.picture).xsmall().placeholder(reference.image.clone()).into_any_element()));
                    if missing {
                        part = part.child(problem(format!("There's no picture images/{}.png or .jpg.", reference.image)));
                    }
                    part = part
                        .child(row("opacity", Slider::new(&self.glyphs.opacity).into_any_element()))
                        .child(self.placement_fields(true, cx))
                        .child(
                            h_flex()
                                .gap_1()
                                .child(Button::new("import-picture").label("Import another…").xsmall().tooltip("Use a PNG or JPEG of yours instead, added to the journal's images").on_click(cx.listener(|this, _, _, cx| this.import_picture(cx))))
                                .child(Button::new("remove-picture").label("Remove").xsmall().tooltip("Take the picture away from this glyph (the picture stays in the journal's images)").on_click(cx.listener(|this, _, _, cx| this.set_reference(None, "Remove Picture", None, cx)))),
                        );
                }
                None => {
                    part = part
                        .child(hint("A picture behind the glyph to draw over: fitted in −1 to 1, then moved, turned and scaled with the Reference tool (R). It's kept in the glyphset file; the drawing ignores it.".into()))
                        .child(
                            h_flex()
                                .gap_1()
                                .child(Button::new("import-picture").label("Import picture…").xsmall().tooltip("A PNG or JPEG of yours, added to the journal's images").on_click(cx.listener(|this, _, _, cx| this.import_picture(cx))))
                                .child(div().flex_1().child(Select::new(&self.glyphs.picture).xsmall().placeholder("or a picture of the journal's…"))),
                        );
                    if let Some((key, reference)) = self.glyphs.last_reference.clone().filter(|(key, _)| *key != glyph.key) {
                        part = part.child(
                            Button::new("same-picture")
                                .label(format!("Same as {}'s", key))
                                .xsmall()
                                .tooltip(format!("The picture {} has, where it has it", key))
                                .on_click(cx.listener(move |this, _, _, cx| this.set_reference(Some(reference.clone()), "Reference Picture", None, cx))),
                        );
                    }
                }
            }
            panel = panel.children(self.glyphs.reference_problem.clone().map(problem)).child(part);
        }

        // Notes.
        let mut notes: Vec<(bool, String)> = self.glyphs.problems.iter().map(|p| (true, format!("{}{}: {}", p.font, p.glyph.as_ref().map(|g| format!(" {}", g)).unwrap_or_default(), p.message))).collect();
        if let Some(err) = &self.glyphs.engine_problem {
            notes.push((true, err.clone()));
        }
        let (fallback_font, fallback_key) = file::FALLBACK_GLYPH;
        if !self.glyphs.fonts.iter().any(|f| f.name == fallback_font && f.glyphs.iter().any(|g| g.key == fallback_key)) {
            notes.push((false, format!("Characters no glyphset has are drawn with {}'s {}, which isn't there: the engine will fail on them.", fallback_font, fallback_key)));
        }
        if !notes.is_empty() {
            let mut part = section("Notes");
            for (error, note) in notes {
                part = part.child(div().text_xs().whitespace_normal().text_color(if error { danger } else { warning }).child(note));
            }
            panel = panel.child(part);
        }
        Some(panel.into_any_element())
    }

    /// A placement's numbers to type (the link's, or the reference's),
    /// and quick turns and mirrors.
    fn placement_fields(&self, reference: bool, cx: &mut Context<Editor>) -> AnyElement {
        let muted = cx.theme().muted_foreground;
        let fields = if reference { &self.glyphs.reference_fields } else { &self.glyphs.link_fields };
        let what = if reference { "picture" } else { "parent" };
        let mut grid = div().grid().grid_cols(2).gap_x_2().gap_y_1();
        for (i, (label, tip)) in PLACEMENT_PARTS.iter().enumerate() {
            grid = grid.child(
                h_flex()
                    .id(SharedString::from(format!("{}-part-{}", what, i)))
                    .gap_1()
                    .tooltip(move |window, cx| gpui_kit::component::tooltip::Tooltip::new(*tip).build(window, cx))
                    .child(div().w(px(44.)).flex_none().text_xs().text_color(muted).child(*label))
                    .child(div().flex_1().min_w_0().child(Input::new(&fields[i]).xsmall())),
            );
        }
        let button = |id: &'static str, label: &'static str, tip: &'static str, t: Option<file::Aff>, step: &'static str, cx: &mut Context<Editor>| {
            Button::new(SharedString::from(format!("{}-{}", what, id))).label(label).xsmall().tooltip(tip).on_click(cx.listener(move |this, _, _, cx| this.transform_placement(reference, t, step, cx)))
        };
        v_flex()
            .gap_1()
            .child(grid)
            .child(
                h_flex()
                    .gap_1()
                    .flex_wrap()
                    .child(button("mirror-x", "Mirror ↔", "Mirror it left to right, across the glyph's middle line (x = 0)", Some(file::scale(-1.0, 1.0)), "Mirror", cx))
                    .child(button("mirror-y", "Mirror ↕", "Mirror it top to bottom, across the glyph's middle line (y = 0)", Some(file::scale(1.0, -1.0)), "Mirror", cx))
                    .child(button("quarter", "Turn 90°", "Turn it a quarter turn clockwise about the glyph's middle", Some(file::rotate(90.0)), "Turn", cx))
                    .child(button("reset", "Reset", "Put it back where it started: not moved, turned, scaled or skewed", None, "Reset Placement", cx)),
            )
            .into_any_element()
    }

    // ---- scripts ----

    /// A `glyphs` step of a script: what the glyph editor's buttons and
    /// fields do, and pointer steps on the canvas, in glyph units.
    pub(crate) fn script_glyphs(&mut self, what: &str, value: &str, window: &mut Window, cx: &mut Context<Editor>) -> Result<(), String> {
        let words: Vec<&str> = value.split_whitespace().collect();
        let number = |i: usize| words.get(i).and_then(|w| w.parse::<f64>().ok()).ok_or_else(|| format!("'{}' needs numbers", value));
        let keys = || crate::select::Keys { shift: words.contains(&"shift"), alt: words.contains(&"alt"), cmd: words.contains(&"cmd") };
        match what {
            "open" => {
                if self.glyphs.stale || self.glyphs.fonts.is_empty() {
                    self.refresh_glyphsets();
                }
                if self.glyphs.item(value).is_none() {
                    return Err(format!("no glyphset {}", value));
                }
                self.open_glyphset(value, cx);
            }
            "glyph" => {
                let (key, variant) = match value.rsplit_once(' ') {
                    Some((key, v)) if v.parse::<usize>().is_ok() => (key, v.parse().unwrap_or(0)),
                    _ => (value, 0),
                };
                let at = self.glyphs.font().and_then(|f| f.glyphs.iter().position(|g| g.key == key)).ok_or_else(|| format!("no glyph {}", key))?;
                self.select_glyph(at, variant, cx);
            }
            "tool" => {
                let tool = match value {
                    "parent" => GlyphTool::Parent,
                    "reference" => GlyphTool::Reference,
                    _ => GlyphTool::ALL.iter().find(|(_, name, ..)| name.eq_ignore_ascii_case(value)).map(|(t, ..)| *t).ok_or_else(|| format!("no tool {}", value))?,
                };
                self.glyph_tool(tool, cx);
            }
            "down" | "drag" | "up" => {
                let at = Pt { x: number(0)?, y: number(1)? };
                let q = self.glyphs.canvas.to_view(at);
                match what {
                    "down" => self.glyph_down(q, keys(), if words.contains(&"double") { 2 } else { 1 }, false, window, cx),
                    "drag" => self.glyph_move(q, keys(), true, cx),
                    _ => self.glyph_up(q, keys(), cx),
                }
            }
            "key" => {
                let (shift, key) = value.strip_prefix("shift ").map_or((false, value), |k| (true, k));
                self.glyph_key(key, crate::select::Keys { shift, ..Default::default() }, cx);
            }
            "add" => self.add_glyph(value, window, cx),
            "rename" => self.rename_glyph(value, window, cx),
            "copy" | "link" => {
                self.glyphs.copy_key.update(cx, |state, cx| state.set_value(value.to_string(), window, cx));
                self.duplicate_glyph(what == "link", window, cx);
            }
            "option" => {
                let (key, raw) = value.split_once(' ').ok_or("option KEY VALUE")?;
                match key {
                    "fallback" => self.set_fallback(Some(raw.to_string()), cx),
                    _ => self.set_glyph_number(key, if raw == "-" { "" } else { raw }, cx),
                }
            }
            "place" | "picture-place" => {
                let part = PLACEMENT_PARTS.iter().position(|(label, _)| label.split(' ').collect::<Vec<_>>().join("_").trim_end_matches("_°") == words.first().copied().unwrap_or("")).ok_or("place move_x|move_y|scale_x|scale_y|turn|skew VALUE")?;
                self.set_placement_part(what == "picture-place", part, words.get(1).copied().unwrap_or(""), cx);
            }
            "mirror" => self.transform_placement(false, Some(file::scale(-1.0, 1.0)), "Mirror", cx),
            "detach" => self.detach_glyph(cx),
            "relink" => self.relink_glyph(value, cx),
            "picture" => self.use_picture(value, cx),
            "preview" => {
                let text = value.replace("\\n", "\n");
                self.glyphs.preview_text.update(cx, |state, cx| state.set_value(text, window, cx));
                self.request_glyph_preview(cx);
            }
            "convert" => self.convert_picked(match value {
                "L" | "line" => Kind::L,
                "Q" | "quad" => Kind::Q,
                _ => Kind::C,
            }, cx),
            "split" => self.split_picked(cx),
            "close-stroke" => self.toggle_closed(cx),
            "reverse" => self.reverse_picked(cx),
            "delete" => self.delete_picked(cx),
            "delete-glyph" => self.delete_glyph(cx),
            "variant" => match value {
                "duplicate" => self.duplicate_variant(cx),
                "delete" => self.delete_variant(cx),
                _ => return Err("variant duplicate|delete".into()),
            },
            "new" => self.new_glyphset(window, cx),
            "duplicate" => self.duplicate_glyphset(window, cx),
            "rename-set" => {
                let old = self.glyphs.open.clone().ok_or("no glyphset is open")?;
                self.rename_glyphset(&old, value, window, cx);
            }
            "delete-set" => {
                let name = self.glyphs.open.clone().ok_or("no glyphset is open")?;
                self.delete_glyphset(&name, window, cx);
            }
            "close" => {
                self.close_glyphset();
                cx.notify();
            }
            "back" => {
                self.glyphs.showing = false;
                cx.notify();
            }
            "zoom" => {
                self.glyphs.canvas.zoom(number(0)?);
                cx.notify();
            }
            "fit" => {
                self.glyphs.canvas.fit_wanted = true;
                cx.notify();
            }
            _ => return Err(format!("no glyphs step {}", what)),
        }
        Ok(())
    }
}

/// `glyph`, linked, with paths of its own: what it's drawn as in `drawn`
/// (unchanged if it can't be drawn).
fn detached(glyph: &Glyph, drawn: &HashMap<String, Drawn>) -> Glyph {
    let Some(Ok(paths)) = drawn.get(&glyph.key) else { return glyph.clone() };
    if glyph.link.is_none() {
        return glyph.clone();
    }
    Glyph { key: glyph.key.clone(), variants: paths.iter().map(|p| gp::format_path(p)).collect(), list: paths.len() > 1, link: None, reference: glyph.reference.clone() }
}

/// A glyph's drawing in a thumbnail: `path` in the square `frame` (`[x, y,
/// side]`, glyph units), filling the element it's in.
pub(crate) fn thumbnail(path: GlyphPath, frame: [f64; 3], color: Hsla) -> impl IntoElement {
    canvas(
        |_, _, _| {},
        move |bounds, _, window, _| {
            let k = f64::from(f32::from(bounds.size.width).min(f32::from(bounds.size.height))) / frame[2];
            let at = |p: Pt| point(bounds.origin.x + px(((p.x - frame[0]) * k) as f32), bounds.origin.y + px(((p.y - frame[1]) * k) as f32));
            if let Some(built) = crate::glyph_view::stroke_path(&path, &at, 1.0, None) {
                window.paint_path(built, color);
            }
        },
    )
    .size_full()
}
