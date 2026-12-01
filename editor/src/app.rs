//! The editor's window: the journal's entries and their pages on the left,
//! the page in the middle, and what the last run said along the bottom.
//! The page is drawn as its SVG renders draw it, or, on request, as Darkly
//! renders it.

use std::collections::BTreeMap;
use std::path::PathBuf;
use std::rc::Rc;
use std::time::Duration;

use gpui_kit::component::button::{Button, ButtonGroup, ButtonVariants};
use gpui_kit::component::tab::{Tab, TabBar};
use gpui_kit::component::{h_flex, h_resizable, resizable_panel, v_flex, ActiveTheme, Selectable, Sizable};
use gpui_kit::prelude::*;
use gpui_kit::*;
use scribe::journal::rhaientries::{Journal, LayerReport, ObjectReport};
use smol::channel::Sender;

use crate::darkly_worker::Rendered;
use crate::model::{History, Model};
use crate::objects::{Dragging, Fields, LeftTab, Tool};
use crate::page_view::{render_image, PageView, Pointer, Shown, ViewColors};
use crate::watch;
use crate::worker::{self, Changed, Level, Message, PageInfo, Purpose, Reply, Request, View};

actions!(journaledit, [Quit, FitPage, ZoomIn, ZoomOut, ActualSize, NextPage, PreviousPage, CloseWindow, RenderDarkly, ToggleDarkly]);

/// The scales Darkly can render at, in pixels per page unit, and how the
/// toolbar names them.
const DARKLY_SCALES: [(f32, &str); 3] = [(0.25, "¼"), (0.5, "½"), (1.0, "1")];

/// How long the view waits, once still, before asking for a sharper
/// raster of what's on screen.
const SETTLE: Duration = Duration::from_millis(120);
/// How long the page stays still, once it's changed, before Darkly renders
/// it again.
const DARKLY_AFTER: Duration = Duration::from_millis(600);
const ZOOM_STEP: f32 = 1.25;

/// A journal to open, and where to start in it.
pub struct Opened {
    pub journal: Journal,
    pub library_dir: PathBuf,
    pub entry: Option<String>,
    pub page: Option<String>,
    /// The zoom to open at, as a share of the page's units per logical
    /// pixel.
    pub zoom: Option<f32>,
    /// Where to save an image of the window once the page is drawn, and
    /// how long after opening, at the soonest.
    pub snapshot: Option<(PathBuf, Duration)>,
    /// Whether to open showing the page as Darkly renders it, at this
    /// scale, on parchment or not.
    pub darkly: Option<(f32, bool)>,
}

gpui_kit::assets::icon_assets!(ExtraIcons, [Lock, LockOpen, Trash, Copy, Undo2]);

/// The icons the components draw, and the editor's own.
pub struct Icons;

impl AssetSource for Icons {
    fn load(&self, path: &str) -> Result<Option<std::borrow::Cow<'static, [u8]>>> {
        match gpui_kit::assets::Assets.load(path) {
            Ok(Some(found)) => Ok(Some(found)),
            _ => ExtraIcons.load(path),
        }
    }

    fn list(&self, path: &str) -> Result<Vec<SharedString>> {
        let mut found = gpui_kit::assets::Assets.list(path).unwrap_or_default();
        found.extend(ExtraIcons.list(path)?);
        Ok(found)
    }
}

/// Set up the app's keys and menu, once.
pub fn init(cx: &mut App) {
    cx.bind_keys([
        KeyBinding::new("cmd-q", Quit, None),
        KeyBinding::new("cmd-w", CloseWindow, None),
        KeyBinding::new("cmd-0", FitPage, None),
        KeyBinding::new("cmd-=", ZoomIn, None),
        KeyBinding::new("cmd-+", ZoomIn, None),
        KeyBinding::new("cmd--", ZoomOut, None),
        KeyBinding::new("cmd-1", ActualSize, None),
        KeyBinding::new("pagedown", NextPage, None),
        KeyBinding::new("pageup", PreviousPage, None),
        KeyBinding::new("alt-down", NextPage, None),
        KeyBinding::new("alt-up", PreviousPage, None),
        KeyBinding::new("cmd-r", RenderDarkly, None),
        KeyBinding::new("cmd-shift-r", ToggleDarkly, None),
    ]);
    crate::objects::bind_keys(cx);
    cx.on_action(|_: &Quit, cx| cx.quit());
    cx.set_menus(vec![
        Menu { name: "journaledit".into(), items: vec![MenuItem::action("Quit journaledit", Quit)], disabled: false },
        crate::objects::edit_menu(),
        Menu {
            name: "View".into(),
            items: vec![
                MenuItem::action("Fit Page", FitPage),
                MenuItem::action("Actual Size", ActualSize),
                MenuItem::action("Zoom In", ZoomIn),
                MenuItem::action("Zoom Out", ZoomOut),
                MenuItem::separator(),
                MenuItem::action("Next Page", NextPage),
                MenuItem::action("Previous Page", PreviousPage),
                MenuItem::separator(),
                MenuItem::action("Render in Darkly", RenderDarkly),
                MenuItem::action("Switch Between SVG and Darkly", ToggleDarkly),
            ],
            disabled: false,
        },
    ]);
}

/// Open a window editing `opened`.
pub fn open(opened: Opened, cx: &mut App) {
    let title = format!("{} — journaledit", opened.journal.manifest.title);
    let options = WindowOptions {
        window_bounds: Some(WindowBounds::Windowed(Bounds::centered(None, size(px(1440.), px(940.)), cx))),
        titlebar: Some(TitlebarOptions { title: Some(title.into()), ..Default::default() }),
        ..Default::default()
    };
    if let Err(err) = gpui_kit::open_window(options, cx, |window, cx| cx.new(|cx| Editor::new(opened, window, cx))) {
        eprintln!("journaledit: couldn't open a window: {}", err);
        cx.quit();
    }
    cx.activate(true);
}

pub(crate) enum Status {
    Running,
    Ran { took: Duration, script_ran: bool },
}

/// The Darkly preview: a render of the page on screen, shown in place of
/// the SVG one while it's switched on, made when it's switched on, again a
/// moment after the page changes, and on request (⌘R).
pub(crate) struct Darkly {
    /// Whether the view shows the Darkly render.
    on: bool,
    /// Pixels per page unit.
    scale: f32,
    parchment: bool,
    /// Bumped at each render asked for; answers to older ones are dropped.
    request: u64,
    /// How far through the render asked for it is, until it comes.
    rendering: Option<f32>,
    shown: Option<DarklyShown>,
    /// What the latest run says the page on screen draws: its label, its
    /// fingerprint (none if it's gone) and the run's generation.
    current: Option<(String, Option<u64>, u64)>,
    error: Option<String>,
    /// The render that follows the page's changes, once they stop.
    soon: Option<Task<()>>,
}

struct DarklyShown {
    /// None if the page has nothing on it.
    shown: Option<Shown>,
    entry: String,
    label: String,
    scale: f32,
    parchment: bool,
    fingerprint: u64,
    /// The run it's of.
    generation: u64,
    took: Duration,
}

pub struct Editor {
    pub(crate) journal: Journal,
    /// The built-in library.
    pub(crate) library_dir: PathBuf,
    pub(crate) content: crate::content::ContentPanel,
    pub(crate) styles: crate::styles::StylePanel,
    pub(crate) glyphs: crate::glyphs::GlyphPanel,
    pub(crate) illustrations: crate::illustrations::IllustrationPanel,
    pub(crate) entry: usize,
    pub(crate) page: usize,
    /// The page asked for by name, until a run finds it.
    pub(crate) wanted_page: Option<String>,
    pub(crate) pages: Vec<PageInfo>,
    pub(crate) messages: Vec<Message>,
    /// Problems of the editor's own (saving), shown with the run's.
    pub(crate) own_messages: Vec<Message>,
    pub(crate) show_messages: bool,
    pub(crate) status: Status,
    /// Bumped at each run asked for.
    pub(crate) generation: u64,
    /// The run on screen: answers from runs before it are dropped.
    pub(crate) accepted: u64,
    /// The view each run in flight was asked to raster.
    pub(crate) views: BTreeMap<u64, Option<View>>,
    /// The generation of the rasters on screen.
    pub(crate) shown_generation: u64,
    pub(crate) worker: Sender<Request>,
    pub(crate) view: PageView,
    /// The window's, for keys that work anywhere.
    pub(crate) focus: FocusHandle,
    /// The page view's, for keys that act on what's on the page.
    pub(crate) page_focus: FocusHandle,
    /// The pages list's scrolling, to keep the page on screen in it.
    pub(crate) pages_scroll: ScrollHandle,
    pub(crate) settle: Option<Task<()>>,
    pub(crate) darkly: Darkly,
    /// What's placed on the entry's pages.
    pub(crate) model: Model,
    pub(crate) history: History,
    /// What the run on screen said of the placed objects, and of each by
    /// its id.
    pub(crate) report: LayerReport,
    pub(crate) reports: BTreeMap<String, ObjectReport>,
    /// The objects selected on the page, by id.
    pub(crate) selection: Vec<String>,
    /// The layer new objects go in.
    pub(crate) layer: Option<String>,
    pub(crate) tool: Tool,
    pub(crate) drag: Option<Dragging>,
    /// The cursor over the page view.
    pub(crate) cursor: CursorStyle,
    pub(crate) left_tab: LeftTab,
    pub(crate) fields: Fields,
    pub(crate) text_fields: crate::frames::TextFields,
    /// A frame being made with the text or region tool.
    pub(crate) placing: Option<crate::frames::Placing>,
    /// A region frame whose region the next press picks again, and the
    /// tool to go back to after.
    pub(crate) repick: Option<(String, Tool)>,
    /// The anchors and handles direct selection has hold of, by path.
    pub(crate) parts: Vec<(String, crate::shape::Part)>,
    pub(crate) direct: Option<crate::pen::DirectDrag>,
    pub(crate) pen_fields: crate::pen::PenFields,
    /// The glyph tool's glyph, and the fields for a placed glyph.
    pub(crate) glyph_picking: crate::glyph_objects::GlyphPicking,
    /// The path the pointer's over that a click of the tool would use.
    pub(crate) hover_path: Option<String>,
    /// Bumped at each region asked for; answers to older ones are dropped.
    pub(crate) region_request: u64,
    /// What objects can use, by name, as the last run found it.
    pub(crate) names: worker::Names,
    /// A note by the pointer (a region's margin), where in the view.
    pub(crate) tip: Option<([f32; 2], String)>,
    /// A note in the toolbar of what a tool couldn't do, until the next
    /// press.
    pub(crate) status_note: Option<String>,
    /// The edits file's save, a moment after the last change.
    pub(crate) save: Option<Task<()>>,
    /// The zoom to open at, until the page is first fitted.
    pub(crate) open_zoom: Option<f32>,
    pub(crate) snapshot: Option<Snapshot>,
    /// Input to play once the page is drawn (`JOURNALEDIT_INPUT`).
    pub(crate) script: Option<crate::script::Script>,
    pub(crate) _tasks: Vec<Task<()>>,
    pub(crate) _subscriptions: Vec<Subscription>,
    pub(crate) _watch: Option<watch::Watch>,
}

/// An image of the window to save, once the page is drawn: after this
/// many more frames, so the latest raster is on screen, and not before
/// `not_before`.
pub(crate) struct Snapshot {
    #[cfg_attr(not(feature = "snapshot"), allow(dead_code))]
    path: PathBuf,
    pub(crate) frames_left: Option<u32>,
    not_before: std::time::Instant,
    waiting: Option<Task<()>>,
}

impl Editor {
    fn new(opened: Opened, window: &mut Window, cx: &mut Context<Self>) -> Self {
        let Opened { journal, library_dir, entry, page, zoom, snapshot, darkly } = opened;
        let (worker, replies) = worker::spawn(journal.dir.clone(), library_dir.clone());
        let mut tasks = vec![cx.spawn(async move |this, cx| {
            while let Ok(reply) = replies.recv().await {
                if this.update(cx, |editor, cx| editor.on_reply(reply, cx)).is_err() {
                    break;
                }
            }
        })];
        let (changes, changed) = smol::channel::unbounded::<Vec<Changed>>();
        let mut messages = Vec::new();
        let watching = watch::start(&journal.dir, &library_dir, &journal.links(), move |found| {
            let _ = changes.try_send(found);
        });
        let watch = match watching {
            Ok(watch) => Some(watch),
            Err(err) => {
                messages.push(Message::new(Level::Warning, format!("{}; changes made outside journaledit won't show until it's opened again", err)));
                None
            }
        };
        tasks.push(cx.spawn(async move |this, cx| {
            while let Ok(mut found) = changed.recv().await {
                // A save is often several events: take them together.
                cx.background_executor().timer(Duration::from_millis(40)).await;
                while let Ok(more) = changed.try_recv() {
                    found.extend(more);
                }
                if this.update(cx, |editor, cx| editor.on_changed(found, cx)).is_err() {
                    break;
                }
            }
        }));
        let entry = entry.and_then(|name| journal.manifest.entries.iter().position(|e| *e == name)).unwrap_or(0);
        let focus = cx.focus_handle();
        let page_focus = cx.focus_handle();
        window.focus(&page_focus, cx);
        let entry_name = journal.manifest.entries.get(entry).cloned().unwrap_or_default();
        let model = Model::load(journal.edits_path(&entry_name));
        let fields = Fields::new(window, cx);
        let text_fields = crate::frames::TextFields::new(window, cx);
        let content = crate::content::ContentPanel::new(window, cx);
        let styles = crate::styles::StylePanel::new(window, cx);
        let glyphs = crate::glyphs::GlyphPanel::new(window, cx);
        let mut editor = Editor {
            journal,
            library_dir,
            content,
            styles,
            glyphs,
            illustrations: crate::illustrations::IllustrationPanel::new(),
            entry,
            page: 0,
            wanted_page: page,
            pages: Vec::new(),
            messages,
            own_messages: Vec::new(),
            show_messages: false,
            status: Status::Running,
            generation: 0,
            accepted: 0,
            views: BTreeMap::new(),
            shown_generation: 0,
            worker,
            view: PageView::new(),
            focus,
            page_focus,
            pages_scroll: ScrollHandle::new(),
            settle: None,
            model,
            history: History::default(),
            report: LayerReport::default(),
            reports: BTreeMap::new(),
            selection: Vec::new(),
            layer: None,
            tool: Tool::Select,
            drag: None,
            cursor: CursorStyle::Arrow,
            left_tab: LeftTab::Pages,
            fields,
            text_fields,
            placing: None,
            repick: None,
            parts: Vec::new(),
            direct: None,
            pen_fields: crate::pen::PenFields::new(window, cx),
            glyph_picking: crate::glyph_objects::GlyphPicking::new(window, cx),
            hover_path: None,
            region_request: 0,
            names: worker::Names::default(),
            tip: None,
            status_note: None,
            save: None,
            darkly: Darkly {
                on: darkly.is_some(),
                scale: darkly.map_or(0.5, |(scale, _)| scale),
                parchment: darkly.is_some_and(|(_, parchment)| parchment),
                request: 0,
                rendering: None,
                shown: None,
                current: None,
                error: None,
                soon: None,
            },
            open_zoom: zoom,
            script: std::env::var("JOURNALEDIT_INPUT").ok().and_then(|text| match crate::script::parse(&text) {
                Ok(steps) => Some(crate::script::Script { steps, started: false }),
                Err(err) => {
                    eprintln!("journaledit: JOURNALEDIT_INPUT: {}", err);
                    None
                }
            }),
            snapshot: snapshot.map(|(path, after)| Snapshot { path, frames_left: None, not_before: std::time::Instant::now() + after, waiting: None }),
            _tasks: tasks,
            // What's not saved yet is saved as the app quits or the window
            // goes.
            _subscriptions: vec![
                cx.on_app_quit(|editor, _| {
                    editor.flush_save();
                    async {}
                }),
                cx.on_release(|editor, _| editor.flush_save()),
                // A field that's gone (a frame's text, linked) takes the
                // focus with it: the page has it back, so keys still work.
                cx.on_focus_lost(window, |editor, window, cx| {
                    let to = if editor.glyphs.showing { &editor.glyphs.focus } else { &editor.page_focus };
                    window.focus(to, cx)
                }),
            ],
            _watch: watch,
        };
        editor.refresh_content();
        editor.refresh_styles();
        editor.run(cx);
        editor
    }

    pub(crate) fn entry_name(&self) -> String {
        self.journal.manifest.entries.get(self.entry).cloned().unwrap_or_default()
    }

    pub(crate) fn page_info(&self) -> Option<&PageInfo> {
        self.pages.get(self.page)
    }

    pub(crate) fn extent(&self) -> Option<[f32; 4]> {
        self.page_info().and_then(|p| p.extent)
    }

    /// Run the entry again, with the edits as the model has them, and
    /// raster the page as it's on screen.
    pub(crate) fn run(&mut self, cx: &mut Context<Self>) {
        self.generation += 1;
        self.status = Status::Running;
        // Once there's a Darkly render, each run says whether the page on
        // screen still draws what it shows.
        let darkly_used = self.darkly.shown.is_some() || self.darkly.rendering.is_some();
        let fingerprint = self.page_info().filter(|_| darkly_used).map(|page| page.label.clone());
        // A file that doesn't parse is read by the run, to say why.
        let edits = self.model.text().filter(|_| self.model.broken.is_none()).map(str::to_string);
        let view = self.view_request();
        self.views.insert(self.generation, view);
        let _ = self.worker.try_send(Request::Run { generation: self.generation, entry: self.entry_name(), edits, fingerprint, view });
        cx.notify();
    }

    /// The rasters a run should come back with: of the page on screen, as
    /// it's on screen.
    fn view_request(&self) -> Option<View> {
        let extent = self.extent()?;
        let whole = self.view.whole_px_per_unit(extent);
        let visible = self.visible_rect(extent, whole).map(|rect| (self.visible_px_per_unit(), rect));
        Some(View { page: self.page, whole, visible })
    }

    fn on_changed(&mut self, changed: Vec<Changed>, cx: &mut Context<Self>) {
        if changed.contains(&Changed::Everything) {
            if let Ok(journal) = Journal::open(&self.journal.dir) {
                let name = self.entry_name();
                self.entry = journal.manifest.entries.iter().position(|e| *e == name).unwrap_or(0);
                self.journal = journal;
            }
        }
        // The edits file: the editor's own save, unless it isn't.
        let edits = format!("edits/{}.json", self.entry_name());
        let mut changed = changed;
        if changed.iter().any(|c| *c == Changed::File(edits.clone())) {
            if !self.model.reload() {
                changed.retain(|c| *c != Changed::File(edits.clone()));
            }
        }
        self.own_writes(&mut changed);
        if changed.is_empty() {
            cx.notify();
            return;
        }
        let _ = self.worker.try_send(Request::Changed(changed));
        self.run(cx);
    }

    fn on_reply(&mut self, reply: Reply, cx: &mut Context<Self>) {
        match reply {
            Reply::Ran(ran) => {
                // Older than what's on screen; a newer one is shown even if
                // others are coming, so a drag's runs show as they come.
                if ran.generation <= self.accepted || ran.entry != self.entry_name() {
                    return;
                }
                self.accepted = ran.generation;
                let sent = self.views.remove(&ran.generation).flatten();
                self.views.retain(|generation, _| *generation > ran.generation);
                let before = self.extent();
                if std::env::var_os("JOURNALEDIT_TRACE").is_some() {
                    eprintln!("journaledit: {} {} in {} ms, {} message(s)", if ran.script_ran { "ran" } else { "drew the layers of" }, ran.entry, ran.took.as_millis(), ran.messages.len());
                }
                self.status = if ran.generation == self.generation { Status::Ran { took: ran.took, script_ran: ran.script_ran } } else { Status::Running };
                self.reports = ran.report.objects.iter().map(|r| (r.id.clone(), r.clone())).collect();
                let generation = ran.generation;
                self.names = ran.names;
                self.report = ran.report;
                if let Some(label) = self.page_info().map(|page| page.label.clone()) {
                    let now = ran.fingerprint.filter(|(asked, _)| *asked == label).map(|(_, value)| value);
                    if self.darkly.shown.is_some() || self.darkly.rendering.is_some() {
                        if std::env::var_os("JOURNALEDIT_TRACE").is_some() {
                            eprintln!("journaledit: {} draws {:?} now", label, now);
                        }
                        self.darkly.current = Some((label, now, ran.generation));
                    }
                }
                self.messages = ran.messages;
                if let Some(broken) = &self.model.broken {
                    self.messages.push(Message { level: Level::Error, text: format!("{}; nothing placed on its pages can be changed until it's mended", broken), file: Some(self.model.path.clone()), line: None });
                }
                self.messages.extend(self.own_messages.iter().cloned());
                self.pages = ran.pages;
                if let Some(name) = self.wanted_page.take() {
                    match self.pages.iter().position(|p| p.label == name).or_else(|| name.parse().ok()) {
                        Some(index) => self.page = index,
                        None => self.messages.push(Message::new(Level::Warning, format!("{} has no page '{}'", self.entry_name(), name))),
                    }
                }
                self.page = self.page.min(self.pages.len().saturating_sub(1));
                self.reveal_page();
                if self.messages.iter().any(|m| m.level == Level::Error) {
                    self.show_messages = true;
                }
                self.fit_placed_illustration(generation, cx);
                let extent = self.extent();
                if extent != before || self.view.whole.is_none() {
                    if let Some(extent) = extent.filter(|_| self.view.fitted) {
                        self.view.fit(extent);
                        if let Some(zoom) = self.open_zoom.take().filter(|_| self.view.size()[0] > 0.0) {
                            self.view.zoom_to(zoom);
                        }
                    }
                }
                // The run rastered the page, unless it was asked for
                // another or the page has moved since.
                if sent.is_none_or(|view| view.page != self.page) || extent != before {
                    self.request_rasters();
                }
                self.keep_selection();
                self.fields.dirty = true;
                if self.darkly.on && !self.darkly_here() && self.darkly.rendering.is_none() {
                    self.render_darkly(&RenderDarkly, cx);
                } else if self.darkly.on && self.darkly_stale() {
                    // Each run puts it off, so typing and dragging render
                    // once they stop.
                    self.darkly_soon(cx);
                }
                cx.notify();
            }
            Reply::Darkly(rendered) => self.on_darkly(rendered, cx),
            Reply::Region { request, outline } => self.on_region(request, outline, cx),
            Reply::Preview { of: worker::PreviewOf::Style, request, image, .. } => self.on_style_preview(request, image, cx),
            Reply::Preview { of: worker::PreviewOf::Glyphs, request, image, missing } => self.on_glyph_preview(request, image, missing, cx),
            Reply::Palette { request, items } => self.on_palette(request, items, cx),
            Reply::Described { request, name, options, form } => self.on_described(request, name, options, form, cx),
            Reply::DarklyProgress { request, done } => {
                if request == self.darkly.request && self.darkly.rendering.is_some() {
                    self.darkly.rendering = Some(done);
                    cx.notify();
                }
            }
            Reply::Raster(raster) => {
                if raster.generation != self.accepted || raster.page != self.page {
                    return;
                }
                let Some((image, [x, y])) = raster.image else {
                    if raster.purpose == Purpose::Whole {
                        self.view.clear();
                    }
                    cx.notify();
                    return;
                };
                let (w, h) = (image.width() as f32 / raster.px_per_unit, image.height() as f32 / raster.px_per_unit);
                let shown = Shown { image: render_image(image), rect: [x, y, w, h], px_per_unit: raster.px_per_unit, covers: raster.rect, generation: raster.generation };
                if raster.purpose == Purpose::Whole && self.shown_generation != self.accepted && raster.rect.is_none() {
                    // What's sharper on screen is of an older run, unless
                    // this run's own came first.
                    if self.view.visible.as_ref().is_some_and(|v| v.generation != self.accepted) {
                        self.view.drop_visible();
                    }
                }
                self.shown_generation = self.accepted;
                let whole = raster.purpose == Purpose::Whole;
                self.view.show(whole, shown);
                if let Some(snapshot) = &mut self.snapshot {
                    // The sharper raster, if one's coming, comes first.
                    if whole && !self.darkly.on {
                        snapshot.frames_left = Some(3);
                    }
                }
                cx.notify();
            }
        }
    }

    fn on_darkly(&mut self, rendered: Rendered, cx: &mut Context<Self>) {
        if rendered.request != self.darkly.request {
            return;
        }
        if std::env::var_os("JOURNALEDIT_TRACE").is_some() {
            eprintln!("journaledit: rendered {} ({}) in Darkly in {} ms{}", rendered.label, rendered.fingerprint, rendered.took.as_millis(), rendered.image.as_ref().err().map_or(String::new(), |e| format!(": {}", e)));
        }
        self.darkly.rendering = None;
        match rendered.image {
            Err(err) => self.darkly.error = Some(err),
            Ok(image) => {
                self.darkly.error = None;
                let scale = rendered.scale;
                let shown = image.map(|(image, [x, y])| {
                    let rect = [x, y, image.width() as f32 / scale, image.height() as f32 / scale];
                    Shown { image: render_image(image), rect, px_per_unit: scale, covers: None, generation: rendered.generation }
                });
                if let Some(old) = self.darkly.shown.take().and_then(|old| old.shown) {
                    self.view.retired.push(old.image);
                }
                let current = self.darkly.current.as_ref();
                if current.is_none_or(|(label, _, generation)| *label != rendered.label || *generation <= rendered.generation) {
                    self.darkly.current = Some((rendered.label.clone(), Some(rendered.fingerprint), rendered.generation));
                }
                self.darkly.shown = Some(DarklyShown {
                    shown,
                    entry: rendered.entry,
                    label: rendered.label,
                    scale,
                    parchment: rendered.parchment,
                    fingerprint: rendered.fingerprint,
                    generation: rendered.generation,
                    took: rendered.took,
                });
            }
        }
        // The page changed while it rendered.
        if self.darkly.on && self.darkly_stale() {
            self.darkly_soon(cx);
        }
        if let Some(snapshot) = &mut self.snapshot {
            if self.darkly.on {
                snapshot.frames_left = Some(3);
            }
        }
        cx.notify();
    }

    /// The Darkly render, if it's of the page on screen.
    fn darkly_of_page(&self) -> Option<&DarklyShown> {
        let label = &self.page_info()?.label;
        self.darkly.shown.as_ref().filter(|shown| shown.entry == self.entry_name() && shown.label == *label)
    }

    /// Whether there's a Darkly render of the page on screen, at the
    /// scale and paper asked for.
    fn darkly_here(&self) -> bool {
        self.darkly_of_page().is_some_and(|shown| shown.scale == self.darkly.scale && shown.parchment == self.darkly.parchment)
    }

    /// Whether the page on screen has changed since its Darkly render.
    fn darkly_stale(&self) -> bool {
        let Some(shown) = self.darkly_of_page() else { return false };
        match &self.darkly.current {
            Some((label, now, generation)) if *label == shown.label && *generation > shown.generation => *now != Some(shown.fingerprint),
            _ => false,
        }
    }

    /// Render the page in Darkly again a moment from now, if it's out of
    /// date then and no render's on its way. Anything in hand (a drag, a
    /// frame being made) puts it off until it's let go.
    fn darkly_soon(&mut self, cx: &mut Context<Self>) {
        self.darkly.soon = Some(cx.spawn(async move |this, cx| {
            cx.background_executor().timer(DARKLY_AFTER).await;
            let _ = this.update(cx, |editor, cx| {
                if !editor.darkly.on || editor.darkly.rendering.is_some() || !editor.darkly_stale() {
                    return;
                }
                if editor.drag.is_some() || editor.direct.is_some() || editor.placing.is_some() {
                    editor.darkly_soon(cx);
                } else {
                    editor.render_darkly(&RenderDarkly, cx);
                }
            });
        }));
    }

    /// Render the page on screen in Darkly, and show it.
    fn render_darkly(&mut self, _: &RenderDarkly, cx: &mut Context<Self>) {
        let Some(label) = self.page_info().map(|page| page.label.clone()) else { return };
        self.darkly.soon = None;
        self.darkly.on = true;
        self.darkly.request += 1;
        self.darkly.rendering = Some(0.0);
        self.darkly.error = None;
        let _ = self.worker.try_send(Request::Darkly { request: self.darkly.request, label, scale: self.darkly.scale, parchment: self.darkly.parchment });
        cx.notify();
    }

    /// Switch between the SVG view and the Darkly one, rendering the page
    /// if there's no render of it yet.
    fn toggle_darkly(&mut self, _: &ToggleDarkly, cx: &mut Context<Self>) {
        self.set_darkly(!self.darkly.on, cx);
    }

    fn set_darkly(&mut self, on: bool, cx: &mut Context<Self>) {
        self.darkly.on = on;
        if on && (!self.darkly_here() || self.darkly_stale()) && self.darkly.rendering.is_none() {
            self.render_darkly(&RenderDarkly, cx);
        }
        cx.notify();
    }

    /// Render at another scale, or on parchment or not, from now on.
    fn darkly_settings(&mut self, scale: f32, parchment: bool, cx: &mut Context<Self>) {
        if (scale, parchment) == (self.darkly.scale, self.darkly.parchment) {
            return;
        }
        self.darkly.scale = scale;
        self.darkly.parchment = parchment;
        self.render_darkly(&RenderDarkly, cx);
    }

    /// Ask for the page's rasters: the part on screen first, if zoomed in
    /// past the whole page's, then all of it.
    pub(crate) fn request_rasters(&mut self) {
        let Some(extent) = self.extent() else { return };
        let generation = self.accepted;
        let whole = self.view.whole_px_per_unit(extent);
        if let Some(rect) = self.visible_rect(extent, whole) {
            let _ = self.worker.try_send(Request::Raster { generation, page: self.page, px_per_unit: self.visible_px_per_unit(), rect: Some(rect), purpose: Purpose::Visible });
        }
        let _ = self.worker.try_send(Request::Raster { generation, page: self.page, px_per_unit: whole, rect: None, purpose: Purpose::Whole });
    }

    fn visible_px_per_unit(&self) -> f32 {
        self.view.zoom * self.view.scale_factor
    }

    /// The part of the page to raster sharper, a little more than what's on
    /// screen; none if the whole page's raster is sharp enough.
    fn visible_rect(&self, extent: [f32; 4], whole_px_per_unit: f32) -> Option<[f32; 4]> {
        if self.visible_px_per_unit() <= whole_px_per_unit * 1.15 {
            return None;
        }
        let [x, y, w, h] = self.view.on_screen(extent)?;
        let (pad_x, pad_y) = (w * 0.15, h * 0.15);
        let (x0, y0) = ((x - pad_x).max(extent[0]), (y - pad_y).max(extent[1]));
        let (x1, y1) = ((x + w + pad_x).min(extent[0] + extent[2]), (y + h + pad_y).min(extent[1] + extent[3]));
        Some([x0, y0, x1 - x0, y1 - y0])
    }

    /// The view moved: once it's still, ask for what's now on screen.
    fn view_changed(&mut self, cx: &mut Context<Self>) {
        cx.notify();
        let epoch = self.view.epoch;
        self.settle = Some(cx.spawn(async move |this, cx| {
            cx.background_executor().timer(SETTLE).await;
            let _ = this.update(cx, |editor, cx| {
                if editor.view.epoch == epoch {
                    editor.request_visible(cx);
                }
            });
        }));
    }

    fn request_visible(&mut self, cx: &mut Context<Self>) {
        let Some(extent) = self.extent() else { return };
        let whole = self.view.whole.as_ref().map_or(f32::MAX, |w| w.px_per_unit);
        let ppu = self.visible_px_per_unit();
        let Some(rect) = self.visible_rect(extent, whole) else {
            self.view.drop_visible();
            cx.notify();
            return;
        };
        // Already sharp enough for what's on screen.
        if let (Some(shown), Some(screen)) = (&self.view.visible, self.view.on_screen(extent)) {
            let covers = shown.rect[0] <= screen[0] && shown.rect[1] <= screen[1]
                && shown.rect[0] + shown.rect[2] >= screen[0] + screen[2]
                && shown.rect[1] + shown.rect[3] >= screen[1] + screen[3];
            if covers && (shown.px_per_unit - ppu).abs() < ppu * 0.05 {
                return;
            }
        }
        let _ = self.worker.try_send(Request::Raster { generation: self.accepted, page: self.page, px_per_unit: ppu, rect: Some(rect), purpose: Purpose::Visible });
    }

    /// Scroll the pages list to the page: its row comes after every
    /// entry's up to its own, and the pages before it.
    fn reveal_page(&self) {
        self.pages_scroll.scroll_to_item(self.entry + 1 + self.page);
    }

    fn select_entry(&mut self, entry: usize, cx: &mut Context<Self>) {
        if entry == self.entry {
            return;
        }
        self.finish_pen(cx);
        self.flush_save();
        self.entry = entry;
        self.page = 0;
        self.pages.clear();
        self.view.clear();
        self.view.fitted = true;
        let name = self.entry_name();
        self.model = Model::load(self.journal.edits_path(&name));
        self.selection.clear();
        self.drag = None;
        self.placing = None;
        self.repick = None;
        self.parts.clear();
        self.direct = None;
        self.hover_path = None;
        self.run(cx);
    }

    fn select_page(&mut self, page: usize, cx: &mut Context<Self>) {
        if self.glyphs.showing && page < self.pages.len() {
            self.glyphs.showing = false;
            cx.notify();
        }
        if page == self.page || page >= self.pages.len() {
            return;
        }
        self.finish_pen(cx);
        self.page = page;
        self.reveal_page();
        self.view.clear();
        self.selection.clear();
        self.drag = None;
        self.placing = None;
        self.repick = None;
        self.parts.clear();
        self.direct = None;
        self.hover_path = None;
        self.fields.dirty = true;
        if let Some(extent) = self.extent() {
            if self.view.fitted {
                self.view.fit(extent);
            }
        }
        self.request_rasters();
        if self.darkly.on {
            self.darkly.current = None;
            self.render_darkly(&RenderDarkly, cx);
        }
        cx.notify();
    }

    fn fit_page(&mut self, _: &FitPage, _: &mut Window, cx: &mut Context<Self>) {
        if let Some(extent) = self.extent() {
            self.view.fit(extent);
            self.view_changed(cx);
        }
    }

    fn zoom_in(&mut self, _: &ZoomIn, _: &mut Window, cx: &mut Context<Self>) {
        self.view.zoom_to(self.view.zoom * ZOOM_STEP);
        self.view_changed(cx);
    }

    fn zoom_out(&mut self, _: &ZoomOut, _: &mut Window, cx: &mut Context<Self>) {
        self.view.zoom_to(self.view.zoom / ZOOM_STEP);
        self.view_changed(cx);
    }

    fn actual_size(&mut self, _: &ActualSize, _: &mut Window, cx: &mut Context<Self>) {
        self.view.zoom_to(1.0);
        self.view_changed(cx);
    }

    fn next_page(&mut self, _: &NextPage, _: &mut Window, cx: &mut Context<Self>) {
        self.select_page(self.page + 1, cx);
    }

    fn previous_page(&mut self, _: &PreviousPage, _: &mut Window, cx: &mut Context<Self>) {
        if self.page > 0 {
            self.select_page(self.page - 1, cx);
        }
    }

    fn close_window(&mut self, _: &CloseWindow, window: &mut Window, _: &mut Context<Self>) {
        self.flush_save();
        window.remove_window();
    }

    fn on_scroll(&mut self, event: &ScrollEvent, window: &mut Window, cx: &mut Context<Self>) {
        let delta = event.delta.pixel_delta(window.line_height());
        let (dx, dy) = (f32::from(delta.x), f32::from(delta.y));
        if event.modifiers.platform || event.modifiers.control {
            let at = self.view.in_view(event.position);
            self.view.zoom_about((dy * 0.01).exp(), at);
        } else {
            self.view.pan_by(dx, dy);
        }
        self.view_changed(cx);
    }

    fn on_pinch(&mut self, event: &PinchEvent, cx: &mut Context<Self>) {
        let at = self.view.in_view(event.position);
        self.view.zoom_about(1.0 + event.delta, at);
        self.view_changed(cx);
    }

    fn toolbar(&self, cx: &mut Context<Self>) -> impl IntoElement {
        let theme = cx.theme();
        let place = match self.page_info() {
            Some(page) => format!("{} · {} ({} of {})", self.entry_name(), page.label, self.page + 1, self.pages.len()),
            None => self.entry_name(),
        };
        let status = match &self.status {
            Status::Running => "Running…".to_string(),
            Status::Ran { took, script_ran: true } => format!("Ran in {}", millis(*took)),
            Status::Ran { took, script_ran: false } => format!("Layers drawn in {}", millis(*took)),
        };
        let on = self.darkly.on;
        let views = ButtonGroup::new("views")
            .small()
            .outline()
            .child(Button::new("svg").label("SVG").selected(!on).tooltip_with_action("The page as its SVG renders draw it", &ToggleDarkly, None))
            .child(Button::new("darkly").label("Darkly").selected(on).tooltip_with_action("The page as Darkly renders it", &ToggleDarkly, None))
            .on_click(cx.listener(|this, clicked: &Vec<usize>, _, cx| this.set_darkly(clicked.contains(&1), cx)));
        let (scale, parchment) = (self.darkly.scale, self.darkly.parchment);
        let scales = ButtonGroup::new("darkly-scales")
            .small()
            .outline()
            .children(DARKLY_SCALES.iter().enumerate().map(|(i, (value, name))| {
                Button::new(("darkly-scale", i)).label(*name).selected(*value == scale).tooltip(format!("Darkly renders at {} pixel{} per page unit", name, if *value == 1.0 { "" } else { "s" }))
            }))
            .on_click(cx.listener(move |this, clicked: &Vec<usize>, _, cx| {
                if let Some((value, _)) = clicked.first().and_then(|i| DARKLY_SCALES.get(*i)) {
                    this.darkly_settings(*value, parchment, cx);
                }
            }));
        let paper = Button::new("parchment")
            .label("Parchment")
            .small()
            .outline()
            .selected(parchment)
            .on_click(cx.listener(move |this, _, _, cx| this.darkly_settings(scale, !parchment, cx)));
        let darkly_status = if !on {
            None
        } else if let Some(done) = self.darkly.rendering {
            Some(format!("Rendering {:.0}%", done * 100.0))
        } else if self.darkly_stale() {
            Some("Out of date".to_string())
        } else {
            self.darkly_of_page().map(|shown| format!("Rendered in {}", millis(shown.took)))
        };
        let tool = self.tool;
        let tools = ButtonGroup::new("tools")
            .small()
            .outline()
            .children(Tool::ALL.iter().enumerate().map(|(i, (t, name, tip))| Button::new(("tool", i)).label(*name).selected(*t == tool).tooltip(*tip)))
            .on_click(cx.listener(|this, clicked: &Vec<usize>, _, cx| {
                if let Some((t, _, _)) = clicked.first().and_then(|i| Tool::ALL.get(*i)) {
                    this.use_tool(*t, cx);
                }
            }));
        h_flex()
            .h(px(40.))
            .px_3()
            .gap_3()
            .border_b_1()
            .border_color(theme.border)
            .bg(theme.background)
            .child(div().font_weight(FontWeight::SEMIBOLD).child(self.journal.manifest.title.clone()))
            .child(div().text_color(theme.muted_foreground).child(place))
            .child(tools)
            .children(self.status_note.clone().map(|note| div().text_sm().text_color(theme.warning).child(note)))
            .child(div().flex_1())
            .child(views)
            .when(on, |bar| bar.child(scales).child(paper))
            .children(darkly_status.map(|text| div().text_sm().text_color(theme.muted_foreground).child(text)))
            .child(div().w(px(1.)).h(px(18.)).bg(theme.border))
            .child(div().text_sm().text_color(theme.muted_foreground).child(status))
            .child(
                h_flex()
                    .gap_1()
                    .child(Button::new("zoom-out").label("−").ghost().small().on_click(cx.listener(|this, _, window, cx| this.zoom_out(&ZoomOut, window, cx))))
                    .child(Button::new("fit").label(format!("{:.0}%", self.view.zoom * 100.0)).ghost().small().on_click(cx.listener(|this, _, window, cx| this.fit_page(&FitPage, window, cx))))
                    .child(Button::new("zoom-in").label("+").ghost().small().on_click(cx.listener(|this, _, window, cx| this.zoom_in(&ZoomIn, window, cx)))),
            )
    }

    fn pages_panel(&self, cx: &mut Context<Self>) -> impl IntoElement {
        let theme = cx.theme();
        let (active, hover, muted) = (theme.list_active, theme.list_hover, theme.muted_foreground);
        let mut list = v_flex().id("pages").size_full().track_scroll(&self.pages_scroll).overflow_y_scroll().p_2().gap_0p5().bg(theme.sidebar);
        for (index, name) in self.journal.manifest.entries.iter().enumerate() {
            let current = index == self.entry;
            list = list.child(
                div()
                    .id(("entry", index))
                    .px_2()
                    .py_1()
                    .rounded_md()
                    .text_sm()
                    .cursor_pointer()
                    .when(current, |d| d.font_weight(FontWeight::SEMIBOLD))
                    .hover(move |s| s.bg(hover))
                    .child(name.clone())
                    .on_click(cx.listener(move |this, _, _, cx| this.select_entry(index, cx))),
            );
            if current {
                for (page, info) in self.pages.iter().enumerate() {
                    let selected = page == self.page;
                    list = list.child(
                        div()
                            .id(("page", page))
                            .ml_3()
                            .px_2()
                            .py_0p5()
                            .rounded_md()
                            .text_xs()
                            .cursor_pointer()
                            .text_color(if selected { theme.foreground } else { muted })
                            .when(selected, move |d| d.bg(active))
                            .hover(move |s| s.bg(hover))
                            .child(info.label.clone())
                            .on_click(cx.listener(move |this, _, _, cx| this.select_page(page, cx))),
                    );
                }
            }
        }
        list
    }

    /// `text` with the journal's directory left out of the paths in it,
    /// and the library's shortened.
    pub(crate) fn short_paths(&self, text: &str) -> String {
        let library = format!("{}/", self.library_dir.display());
        let journal = format!("{}/", self.journal.dir.display());
        text.replace(&library, "library/").replace(&journal, "")
    }

    fn messages_bar(&self, cx: &mut Context<Self>) -> impl IntoElement {
        let theme = cx.theme();
        let count = |level| self.messages.iter().filter(|m| m.level == level).count();
        let (errors, warnings) = (count(Level::Error), count(Level::Warning));
        let summary = match (errors, warnings) {
            (0, 0) => "No problems".to_string(),
            _ => [(errors, "error"), (warnings, "warning")].iter()
                .filter(|(n, _)| *n > 0)
                .map(|(n, what)| format!("{} {}{}", n, what, if *n == 1 { "" } else { "s" }))
                .collect::<Vec<_>>()
                .join(", "),
        };
        let summary_color = if errors > 0 { theme.danger } else if warnings > 0 { theme.warning } else { theme.muted_foreground };
        let journal_dir = self.journal.dir.clone();
        let rows = self.messages.iter().enumerate().map(|(i, message)| {
            let (mark, color) = match message.level {
                Level::Error => ("●", theme.danger),
                Level::Warning => ("▲", theme.warning),
                Level::Note => ("·", theme.muted_foreground),
            };
            let place = message.file.as_ref().map(|file| {
                let shown = file.strip_prefix(&journal_dir).unwrap_or(file).display().to_string();
                match message.line {
                    Some(line) => format!("{}:{}", shown, line),
                    None => shown,
                }
            });
            h_flex()
                .id(("message", i))
                .gap_2()
                .items_start()
                .text_xs()
                .child(div().w(px(12.)).text_color(color).child(mark))
                .children(place.map(|place| div().text_color(theme.muted_foreground).flex_none().child(place)))
                .child(div().flex_1().child(self.short_paths(&message.text)))
        });
        v_flex()
            .border_t_1()
            .border_color(theme.border)
            .bg(theme.background)
            .child(
                h_flex()
                    .id("messages-toggle")
                    .h(px(28.))
                    .px_3()
                    .gap_2()
                    .text_xs()
                    .cursor_pointer()
                    .child(div().text_color(summary_color).child(summary))
                    .child(div().text_color(theme.muted_foreground).child(if self.show_messages { "▾" } else { "▸" }))
                    .on_click(cx.listener(|this, _, _, cx| {
                        this.show_messages = !this.show_messages;
                        cx.notify();
                    })),
            )
            .when(self.show_messages && !self.messages.is_empty(), |bar| {
                bar.child(v_flex().id("messages").max_h(px(220.)).overflow_y_scroll().px_3().pb_2().gap_1().children(rows))
            })
    }
}

impl Render for Editor {
    fn render(&mut self, window: &mut Window, cx: &mut Context<Self>) -> impl IntoElement {
        for image in self.view.retired.drain(..) {
            let _ = window.drop_image(image);
        }
        let scale_factor = window.scale_factor();
        if scale_factor != self.view.scale_factor {
            self.view.scale_factor = scale_factor;
            self.request_rasters();
        }
        if self.view.refit(self.extent()) {
            self.request_rasters();
        }
        self.play_script(window, cx);
        self.take_snapshot(window, cx);
        let theme = cx.theme();
        let colors = ViewColors { background: theme.muted, sheet: white(), shadow: hsla(0.0, 0.0, 0.0, 0.18) };
        let (background, foreground) = (theme.background, theme.foreground);
        let mut sheet = self.extent();
        let darkly = self.darkly_of_page().filter(|_| self.darkly.on);
        // On parchment, Darkly draws the paper itself.
        if darkly.is_some_and(|shown| shown.parchment) {
            sheet = None;
        }
        let instead = darkly.map(|shown| shown.shown.iter().cloned().collect());
        self.refresh_fields(window, cx);
        self.refresh_text_fields(window, cx);
        self.refresh_pen_fields(window, cx);
        self.refresh_glyph_object_fields(window, cx);
        self.refresh_illustration_fields(window, cx);
        self.refresh_link(window, cx);
        self.refresh_style_fields(window, cx);
        self.refresh_glyph_fields(window, cx);
        if self.content.stale {
            self.content.stale = false;
            self.reload_open(window, cx);
        }
        let this = cx.entity().downgrade();
        let input: Rc<dyn Fn(&Pointer, &mut Window, &mut App)> = Rc::new(move |pointer, window, cx| {
            let _ = this.update(cx, |editor, cx| editor.on_pointer(pointer, window, cx));
        });
        let view = self.view.element(sheet, colors, instead, self.marks(), self.cursor, input);
        let chip = self.darkly_chip(cx);
        let left = match self.left_tab {
            LeftTab::Pages => self.pages_panel(cx).into_any_element(),
            LeftTab::Layers => self.layers_panel(cx).into_any_element(),
            LeftTab::Content => self.content_panel(cx).into_any_element(),
            LeftTab::Styles => self.styles_panel(cx).into_any_element(),
            LeftTab::Glyphs => self.glyphs_panel(cx).into_any_element(),
            LeftTab::Illustrations => self.illustrations_panel(cx).into_any_element(),
        };
        let tabs = TabBar::new("left-tabs")
            .xsmall()
            .underline()
            .selected_index(match self.left_tab {
                LeftTab::Pages => 0,
                LeftTab::Layers => 1,
                LeftTab::Content => 2,
                LeftTab::Styles => 3,
                LeftTab::Glyphs => 4,
                LeftTab::Illustrations => 5,
            })
            .menu(true)
            .child(Tab::new().label("Pages"))
            .child(Tab::new().label("Layers"))
            .child(Tab::new().label("Content"))
            .child(Tab::new().label("Styles"))
            .child(Tab::new().label("Glyphs"))
            .child(Tab::new().label("Illustrations"))
            .on_click(cx.listener(|this, index: &usize, _, cx| {
                this.left_tab = match *index {
                    1 => LeftTab::Layers,
                    2 => LeftTab::Content,
                    3 => LeftTab::Styles,
                    4 => LeftTab::Glyphs,
                    5 => LeftTab::Illustrations,
                    _ => LeftTab::Pages,
                };
                cx.notify();
            }));
        let sidebar = cx.theme().sidebar;
        // With a style or a glyphset open, the right panel shows it or the
        // inspector.
        let mut panes = vec![(0u8, "Inspector".to_string())];
        if let Some(name) = self.styles.open.clone() {
            panes.push((1, name));
        }
        if let Some(name) = self.glyphs.open.clone() {
            panes.push((2, format!("{} (glyphs)", name)));
        }
        let showing_pane = if self.glyphs.showing_panel && self.glyphs.open.is_some() {
            2
        } else if self.styles.showing_editor && self.styles.open.is_some() {
            1
        } else {
            0
        };
        let right_tabs = (panes.len() > 1).then(|| {
            let kinds: Vec<u8> = panes.iter().map(|(kind, _)| *kind).collect();
            TabBar::new("right-tabs")
                .small()
                .underline()
                .selected_index(panes.iter().position(|(kind, _)| *kind == showing_pane).unwrap_or(0))
                .children(panes.iter().map(|(_, label)| Tab::new().label(label.clone())))
                .on_click(cx.listener(move |this, index: &usize, _, cx| {
                    let kind = kinds.get(*index).copied().unwrap_or(0);
                    this.styles.showing_editor = kind == 1;
                    this.glyphs.showing_panel = kind == 2;
                    this.styles.dirty = true;
                    cx.notify();
                }))
        });
        let style_editor = match showing_pane {
            1 => self.style_editor(cx),
            2 => self.glyphset_editor(cx),
            _ => None,
        };
        let right = match style_editor {
            Some(editor) => v_flex().size_full().bg(sidebar).children(right_tabs).child(div().flex_1().min_h_0().child(editor)),
            None => {
                let inspector = self.inspector(cx);
                let notes = self.inspector_notes(cx);
                let content_editor = self.content_editor(cx);
                v_flex().size_full().bg(sidebar).children(right_tabs).child(div().flex_1().min_h_0().child(inspector)).children(notes).children(content_editor)
            }
        };
        let badge_bg = crate::objects::selection_color();
        let badges: Vec<([f32; 2], String)> = if self.placing.is_none() && self.drag.is_none() {
            let (_, badges) = self.thread_marks(hsla(0.0, 0.0, 0.0, 1.0));
            badges.into_iter().map(|(q, text)| ([self.view.pan[0] + q[0] * self.view.zoom, self.view.pan[1] + q[1] * self.view.zoom], text)).collect()
        } else {
            Vec::new()
        };
        let page_view = div()
            .id("page-view")
            .relative()
            .size_full()
            .overflow_hidden()
            .track_focus(&self.page_focus)
            .key_context(if self.tool == Tool::Glyph { "PageView GlyphTool" } else { "PageView" })
            .on_key_down(cx.listener(Self::on_page_key_down))
            .child(view)
            .children(chip)
            .children(badges.into_iter().map(move |([x, y], text)| {
                div().absolute().left(px(x - 20.)).top(px(y - 20.)).min_w(px(18.)).h(px(18.)).px_1().rounded_full().flex().items_center().justify_center().text_xs().bg(badge_bg).text_color(white()).child(text)
            }))
            .children(self.tip.clone().map(|([x, y], text)| {
                div().absolute().left(px(x + 14.)).top(px(y + 12.)).px_1p5().py_0p5().rounded_sm().text_xs().bg(black().opacity(0.75)).text_color(white()).child(text)
            }))
            .on_scroll(cx.listener(Self::on_scroll))
            .on_pinch(cx.listener(|this, event: &PinchEvent, _, cx| this.on_pinch(event, cx)))
            .on_drop(cx.listener(|this, dragged: &crate::illustrations::DraggedIllustration, window, cx| this.drop_illustration(dragged.name.clone(), window, cx)));
        let page_view = Self::page_actions(page_view, cx);
        let middle = if self.glyphs.showing && self.glyphs.open.is_some() { self.glyph_editor_view(window, cx) } else { page_view.into_any_element() };
        v_flex()
            .size_full()
            .track_focus(&self.focus)
            .key_context("Editor")
            // Esc in a field it has no use for leaves it (which enters what
            // was typed), for the page or the glyph being edited.
            .on_action(cx.listener(|this, _: &gpui_kit::component::input::Escape, window, cx| {
                let to = if this.glyphs.showing && this.glyphs.open.is_some() { this.glyphs.focus.clone() } else { this.page_focus.clone() };
                window.focus(&to, cx);
            }))
            .on_action(cx.listener(Self::fit_page))
            .on_action(cx.listener(Self::zoom_in))
            .on_action(cx.listener(Self::zoom_out))
            .on_action(cx.listener(Self::actual_size))
            .on_action(cx.listener(Self::next_page))
            .on_action(cx.listener(Self::previous_page))
            .on_action(cx.listener(Self::close_window))
            .on_action(cx.listener(|this, action: &RenderDarkly, _, cx| this.render_darkly(action, cx)))
            .on_action(cx.listener(|this, action: &ToggleDarkly, _, cx| this.toggle_darkly(action, cx)))
            .on_action(cx.listener(Self::undo))
            .on_action(cx.listener(Self::redo))
            .on_action(cx.listener(Self::pick_region_again))
            .bg(background)
            .text_color(foreground)
            .child(self.toolbar(cx))
            .child(
                div().flex_1().min_h_0().child(
                    h_resizable("main")
                        .child(
                            resizable_panel()
                                .size(px(330.))
                                .size_range(px(180.)..px(480.))
                                .child(v_flex().size_full().bg(sidebar).child(tabs).child(div().flex_1().min_h_0().child(left))),
                        )
                        .child(resizable_panel().child(middle))
                        .child(
                            resizable_panel()
                                .size(px(300.))
                                .size_range(px(220.)..px(460.))
                                .child(right),
                        ),
                ),
            )
            .child(self.messages_bar(cx))
    }
}

impl Editor {
    /// What the Darkly view says over the page: that it's rendering, out of
    /// date or failed, or that this page's render is still to come.
    fn darkly_chip(&self, cx: &App) -> Option<impl IntoElement + use<>> {
        if !self.darkly.on {
            return None;
        }
        let theme = cx.theme();
        let (text, color) = if let Some(err) = &self.darkly.error {
            (format!("Darkly: {}", err), theme.danger)
        } else if let Some(done) = self.darkly.rendering {
            let what = if self.darkly_of_page().is_some() { "Rendering again" } else { "Rendering in Darkly; this is the SVG" };
            (format!("{}… {:.0}%", what, done * 100.0), theme.foreground)
        } else if self.darkly_stale() {
            ("The page has changed: it renders again in a moment, or now with ⌘R".to_string(), theme.warning)
        } else if self.darkly_of_page().is_some_and(|shown| shown.shown.is_none()) {
            ("Nothing on this page for Darkly to render".to_string(), theme.muted_foreground)
        } else {
            return None;
        };
        Some(
            h_flex().absolute().top_3().left_0().right_0().justify_center().child(
                div().px_3().py_1().rounded_full().text_xs().bg(theme.background).border_1().border_color(theme.border).text_color(color).shadow_sm().child(text),
            ),
        )
    }

    /// Save the window's image, once its frames are drawn, and quit.
    fn take_snapshot(&mut self, window: &mut Window, cx: &mut Context<Self>) {
        let Some(snapshot) = &mut self.snapshot else { return };
        let Some(left) = snapshot.frames_left else { return };
        if self.script.is_some() {
            // It's taken once the input's played.
            snapshot.frames_left = None;
            return;
        }
        if left > 0 {
            snapshot.frames_left = Some(left - 1);
            window.request_animation_frame();
            return;
        }
        let now = std::time::Instant::now();
        if now < snapshot.not_before {
            if snapshot.waiting.is_none() {
                let wait = snapshot.not_before - now;
                snapshot.waiting = Some(cx.spawn(async move |this, cx| {
                    cx.background_executor().timer(wait).await;
                    let _ = this.update(cx, |editor, cx| {
                        if let Some(snapshot) = &mut editor.snapshot {
                            snapshot.frames_left = Some(2);
                        }
                        cx.notify();
                    });
                }));
            }
            return;
        }
        #[cfg(feature = "snapshot")]
        match window.render_to_image() {
            Ok(image) => match image.save(&snapshot.path) {
                Ok(()) => println!("Saved {}", snapshot.path.display()),
                Err(err) => eprintln!("journaledit: couldn't save {}: {}", snapshot.path.display(), err),
            },
            Err(err) => eprintln!("journaledit: couldn't capture the window: {}", err),
        }
        self.snapshot = None;
        cx.quit();
    }
}

fn millis(took: Duration) -> String {
    if took.as_secs_f32() >= 1.0 {
        format!("{:.1} s", took.as_secs_f32())
    } else {
        format!("{} ms", took.as_millis())
    }
}
