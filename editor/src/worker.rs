//! The render worker: a thread of its own that holds the journal and its
//! engines (rhai engines can't move between threads). It runs entries,
//! draws their layers and rasterises their pages as the app asks, and
//! answers with plain data.
//!
//! A run notes every file the script read. When only other files changed
//! (the layers' edits, a style or content item only placed objects use),
//! the layers are drawn again over the script's last pages, without
//! running the script.

use std::cell::RefCell;
use std::collections::BTreeSet;
use std::path::{Path, PathBuf};
use std::rc::Rc;
use std::time::{Duration, Instant};

use image::RgbaImage;
use scribe::journal::fonts::FontBook;
use scribe::journal::publish;
use scribe::journal::rhaientries::{region_at, Edits, Entry, Journal, JournalEngine, LayerReport, Page, Resources};
use smol::channel::{Receiver, Sender};

use crate::darkly_worker::{self, Job, Rendered};

/// What the app asks the worker for.
pub enum Request {
    /// Files changed, each a path from the journal's directory or the
    /// library's (`styles/plain_hand.json`), or `Changed::Everything` (the
    /// manifest, a linked file).
    Changed(Vec<Changed>),
    /// Run entry `entry`, with `edits` as its edits file's text (`None` for
    /// the file on disk), say what page `fingerprint` (a label) draws now,
    /// if asked, and raster what `view` shows of the run's pages.
    Run { generation: u64, entry: String, edits: Option<String>, fingerprint: Option<String>, view: Option<View> },
    /// Page `page` of the last run, at `px_per_unit` pixels per page unit:
    /// the part `rect` covers (`[x, y, width, height]`, page units), or all
    /// of it.
    Raster { generation: u64, page: usize, px_per_unit: f32, rect: Option<[f32; 4]>, purpose: Purpose },
    /// A Darkly render of the last run's page `label`, at `scale` pixels
    /// per page unit, on parchment or not. The Darkly worker answers.
    Darkly { request: u64, label: String, scale: f32, parchment: bool },
    /// The free region a region frame would find, put on page `label` in
    /// layer `layer` before object `before` (on top of it for none), at
    /// `at`, `margin` from what's beneath, parted where narrower than
    /// `min_width`.
    Region(RegionAsk),
    /// Preview `request`, of a style or a glyphset: entry script `script`
    /// (which writes with it), its first page at `px_per_unit` pixels per
    /// page unit.
    Preview { of: PreviewOf, request: u64, script: String, px_per_unit: f32 },
    /// Every illustration, described, for the palette.
    Palette { request: u64 },
    /// Illustration `name`'s form, with `options` (a JSON object) over its
    /// defaults.
    Describe { request: u64, name: String, options: serde_json::Value },
}

/// An illustration in the palette.
#[derive(Clone, Debug, PartialEq)]
pub struct PaletteItem {
    pub name: String,
    pub description: String,
    /// Whether it has an `example()` to draw with.
    pub example: bool,
    /// Why it can't be described, if it can't.
    pub problem: Option<String>,
}

/// An illustration as the inspector's form shows it.
#[derive(Clone, Debug, PartialEq)]
pub struct IllustrationForm {
    pub description: String,
    /// Its options' defaults, by name.
    pub defaults: serde_json::Map<String, serde_json::Value>,
    /// The inputs it takes with the options asked about: each one's name
    /// and type (`TextStyle`, `String`, `Base27Symbol`).
    pub inputs: Vec<(String, String)>,
    /// The inputs it draws with fallbacks of its own when nothing's wired
    /// to them.
    pub fallbacks: Vec<String>,
    pub example: bool,
}

/// What a preview is of: each kind's newest is drawn, the others' passed
/// over.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord)]
pub enum PreviewOf {
    Style,
    Glyphs,
}

#[derive(Clone, Debug, PartialEq)]
pub struct RegionAsk {
    pub request: u64,
    pub label: String,
    pub layer: String,
    pub before: Option<String>,
    pub at: [f32; 2],
    pub margin: f32,
    pub min_width: f32,
}

/// The rasters a run's answered with: page `page`'s, all of it at
/// `whole` pixels per page unit and the part on screen, if it's to be
/// sharper, at its own.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct View {
    pub page: usize,
    pub whole: f32,
    pub visible: Option<(f32, [f32; 4])>,
}

#[derive(Clone, Debug, PartialEq, Eq, PartialOrd, Ord)]
pub enum Changed {
    /// A file, as a path from the journal's or the library's directory.
    File(String),
    /// Something every run depends on.
    Everything,
}

/// What a raster is for: the whole page, under everything, or the part on
/// screen, sharper, over it.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Purpose {
    Whole,
    Visible,
}

pub enum Reply {
    Ran(Ran),
    Raster(Raster),
    Darkly(Rendered),
    /// How far through Darkly request `request` is, from 0 to 1.
    DarklyProgress { request: u64, done: f32 },
    /// The region asked for, as path data, none if the point isn't in
    /// free space, or why it can't be found.
    Region { request: u64, outline: Result<Option<String>, String> },
    /// The preview asked for, in BGRA, or why it can't be drawn, with the
    /// characters it drew with the fallback glyph, if any.
    Preview { of: PreviewOf, request: u64, image: Result<RgbaImage, String>, missing: Option<String> },
    Palette { request: u64, items: Result<Vec<PaletteItem>, String> },
    /// Illustration `name`'s form with `options`, as asked.
    Described { request: u64, name: String, options: serde_json::Value, form: Result<IllustrationForm, String> },
}

/// The names of what objects can use, as the last run found them.
#[derive(Clone, Debug, Default, PartialEq)]
pub struct Names {
    pub styles: Vec<String>,
    pub content: Vec<String>,
    pub brushes: Vec<String>,
    pub glyphsets: Vec<String>,
    pub illustrations: Vec<String>,
    pub layouts: Vec<String>,
    pub symbol_sets: Vec<String>,
}

/// An entry's run.
pub struct Ran {
    pub generation: u64,
    pub entry: String,
    pub pages: Vec<PageInfo>,
    pub messages: Vec<Message>,
    pub report: LayerReport,
    /// Whether the script ran, or only its layers were drawn again.
    pub script_ran: bool,
    pub took: Duration,
    /// The page asked about and what it draws now (see `fingerprint`), if
    /// it's still there.
    pub fingerprint: Option<(String, u64)>,
    pub names: Names,
}

pub struct PageInfo {
    /// Its name, or `page_N`.
    pub label: String,
    /// What it covers, `[x, y, width, height]` in page units: its size from
    /// the origin if it has one set, otherwise its ink's bounds. None for a
    /// page with nothing on it.
    pub extent: Option<[f32; 4]>,
    /// Whether its size is set (`page.size`), so it's a sheet of paper.
    pub sized: bool,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Level {
    Error,
    Warning,
    Note,
}

#[derive(Clone, Debug)]
pub struct Message {
    pub level: Level,
    pub text: String,
    /// The file it's about, and the line, where it says.
    pub file: Option<PathBuf>,
    pub line: Option<usize>,
}

impl Message {
    pub fn new(level: Level, text: impl Into<String>) -> Self {
        Message { level, text: text.into(), file: None, line: None }
    }
}

pub struct Raster {
    pub generation: u64,
    pub page: usize,
    pub purpose: Purpose,
    pub px_per_unit: f32,
    /// The part of the page asked for, or none for all of it.
    pub rect: Option<[f32; 4]>,
    /// The image, and where its top left corner is, in page units.
    pub image: Option<(RgbaImage, [f32; 2])>,
}

/// Start the worker for the journal in `journal_dir`, over the library in
/// `library_dir`.
pub fn spawn(journal_dir: PathBuf, library_dir: PathBuf) -> (Sender<Request>, Receiver<Reply>) {
    let (requests, inbox) = smol::channel::unbounded::<Request>();
    let (outbox, replies) = smol::channel::unbounded::<Reply>();
    let darkly = darkly_worker::spawn(outbox.clone());
    let (to_render, render_inbox) = smol::channel::unbounded::<Request>();
    let (to_preview, preview_inbox) = smol::channel::unbounded::<Request>();
    let (render_dirs, render_outbox) = ((journal_dir.clone(), library_dir.clone()), outbox.clone());
    std::thread::Builder::new()
        .name("journaledit render".into())
        // Scripts recurse deeply.
        .stack_size(64 << 20)
        .spawn(move || {
            let mut worker = Worker::new(render_dirs.0, render_dirs.1);
            worker.darkly = Some(darkly);
            while let Ok(first) = render_inbox.recv_blocking() {
                let mut batch = vec![first];
                while let Ok(more) = render_inbox.try_recv() {
                    batch.push(more);
                }
                if worker.handle(batch, &render_outbox).is_err() {
                    break;
                }
            }
        })
        .expect("the render thread starts");
    // Style previews have a thread of their own, so they don't wait for
    // a long run.
    std::thread::Builder::new()
        .name("journaledit previews".into())
        .stack_size(64 << 20)
        .spawn(move || {
            let mut previewer = Previewer { journal: Journal::open(&journal_dir), journal_dir, library_dir, book: None };
            while let Ok(first) = preview_inbox.recv_blocking() {
                let mut batch = vec![first];
                while let Ok(more) = preview_inbox.try_recv() {
                    batch.push(more);
                }
                if previewer.handle(batch, &outbox).is_err() {
                    break;
                }
            }
        })
        .expect("the preview thread starts");
    // What's asked goes to the thread that answers it; both hear of
    // changed files.
    std::thread::Builder::new()
        .name("journaledit requests".into())
        .spawn(move || {
            while let Ok(request) = inbox.recv_blocking() {
                let sent = match request {
                    Request::Preview { .. } | Request::Palette { .. } | Request::Describe { .. } => to_preview.send_blocking(request),
                    Request::Changed(changed) => to_preview.send_blocking(Request::Changed(changed.clone())).and_then(|_| to_render.send_blocking(Request::Changed(changed))),
                    other => to_render.send_blocking(other),
                };
                if sent.is_err() {
                    break;
                }
            }
        })
        .expect("the request thread starts");
    (requests, replies)
}

/// The style previews' thread: a journal of its own, and its glyphsets.
struct Previewer {
    journal_dir: PathBuf,
    library_dir: PathBuf,
    journal: Result<Journal, String>,
    book: Option<Rc<FontBook>>,
}

impl Previewer {
    fn handle(&mut self, batch: Vec<Request>, outbox: &Sender<Reply>) -> Result<(), ()> {
        let mut latest = std::collections::BTreeMap::new();
        let (mut palette, mut describe) = (None, None);
        for request in batch {
            match request {
                Request::Changed(changed) => {
                    for change in changed {
                        match change {
                            Changed::Everything => {
                                self.journal = Journal::open(&self.journal_dir);
                                self.book = None;
                            }
                            Changed::File(path) if path.starts_with("glyphsets/") => self.book = None,
                            Changed::File(_) => {}
                        }
                    }
                }
                Request::Preview { of, request, script, px_per_unit } => {
                    latest.insert(of, (request, script, px_per_unit));
                }
                Request::Palette { request } => palette = Some(request),
                Request::Describe { request, name, options } => describe = Some((request, name, options)),
                _ => {}
            }
        }
        if let Some(request) = palette {
            let items = self.engine().map(|engine| {
                engine
                    .illustration_names()
                    .into_iter()
                    .map(|name| match engine.describe_illustration(&name) {
                        Ok(info) => PaletteItem { name, description: info.description, example: info.example, problem: None },
                        Err(err) => PaletteItem { name, description: String::new(), example: false, problem: Some(err) },
                    })
                    .collect()
            });
            outbox.send_blocking(Reply::Palette { request, items }).map_err(|_| ())?;
        }
        if let Some((request, name, options)) = describe {
            let form = self.engine().and_then(|engine| {
                let info = engine.describe_illustration(&name)?;
                Ok(IllustrationForm {
                    description: info.description,
                    defaults: info.options.as_object().cloned().unwrap_or_default(),
                    inputs: engine.illustration_inputs(&name, &options)?,
                    fallbacks: engine.illustration_fallbacks(&name, &options)?,
                    example: info.example,
                })
            });
            outbox.send_blocking(Reply::Described { request, name, options, form }).map_err(|_| ())?;
        }
        for (of, (request, script, px_per_unit)) in latest {
            let (image, missing) = match self.preview(&script, px_per_unit) {
                Ok((image, missing)) => (Ok(image), missing),
                Err(err) => (Err(err), None),
            };
            outbox.send_blocking(Reply::Preview { of, request, image, missing }).map_err(|_| ())?;
        }
        Ok(())
    }

    /// The glyphsets, loaded until one changes.
    fn book(&mut self) -> Result<Rc<FontBook>, String> {
        if let Some(book) = &self.book {
            return Ok(book.clone());
        }
        let journal = self.journal.as_ref().map_err(Clone::clone)?;
        let book = Rc::new(journal.resources(Resources::dir(&self.library_dir)).glyphset_book().map_err(|e| format!("the glyphsets don't load: {}", e))?);
        self.book = Some(book.clone());
        Ok(book)
    }

    /// An engine of its own, reading the journal's files as they are now.
    fn engine(&mut self) -> Result<JournalEngine, String> {
        let book = self.book()?;
        let journal = self.journal.as_ref().map_err(Clone::clone)?;
        Ok(JournalEngine::with_resources(book, journal.resources(Resources::dir(&self.library_dir))))
    }

    /// What preview script `script` draws, its first page rastered at
    /// `px_per_unit`, in an engine of its own (so it reads the styles as
    /// they are now), and the characters it drew with the fallback glyph.
    fn preview(&mut self, script: &str, px_per_unit: f32) -> Result<(RgbaImage, Option<String>), String> {
        let journal = self.journal.as_ref().map_err(Clone::clone)?;
        let book = match &self.book {
            Some(book) => book.clone(),
            None => {
                let book = Rc::new(journal.resources(Resources::dir(&self.library_dir)).glyphset_book().map_err(|e| format!("the glyphsets don't load: {}", e))?);
                self.book = Some(book.clone());
                book
            }
        };
        book.forget_lookups();
        let mut engine = JournalEngine::with_resources(book.clone(), journal.resources(Resources::dir(&self.library_dir)));
        let entry = engine.run_script(script).map_err(|err| err.message)?;
        let (index, page) = entry.selected_pages(None).next().ok_or("it draws nothing")?;
        let image = raster(page, index, px_per_unit, None).map(|(image, _)| image).ok_or_else(|| "it draws nothing".to_string())?;
        Ok((image, book.missing_glyph_report()))
    }
}

struct Worker {
    journal_dir: PathBuf,
    library_dir: PathBuf,
    journal: Result<Journal, String>,
    /// The glyphsets, loaded until one changes.
    book: Option<Rc<FontBook>>,
    last: Option<Last>,
    /// Files changed since the last run.
    dirty: BTreeSet<Changed>,
    /// Where Darkly renders are asked for.
    darkly: Option<Sender<Job>>,
    /// What's beneath a place in a page's layers (see `Request::Region`),
    /// for the run, page, layer and object it's beneath, kept while a
    /// region's picked.
    beneath: Option<((u64, String, String, Option<String>), Option<Page>)>,
}

/// The last run, kept to draw its layers again.
struct Last {
    generation: u64,
    entry: String,
    source: String,
    /// The edits file's `canvases`, which the script applies as it runs.
    canvases: String,
    /// What drew the script's pages, and then the layers.
    engine: JournalEngine,
    /// The book `engine` was made with.
    book: Rc<FontBook>,
    /// The script's pages, before the layers; none if it failed.
    script: Option<Entry>,
    script_messages: Vec<Message>,
    /// The files the script read, as paths from their directory.
    read: BTreeSet<String>,
    /// The glyphsets the script looked up.
    glyphsets: BTreeSet<String>,
    /// The pages with their layers.
    drawn: Option<Entry>,
}

impl Worker {
    fn new(journal_dir: PathBuf, library_dir: PathBuf) -> Self {
        let journal = Journal::open(&journal_dir);
        Worker { journal_dir, library_dir, journal, book: None, last: None, dirty: BTreeSet::new(), darkly: None, beneath: None }
    }

    fn handle(&mut self, batch: Vec<Request>, outbox: &Sender<Reply>) -> Result<(), ()> {
        let mut run = None;
        let mut darkly = None;
        let mut region = None;
        let mut rasters: Vec<(u64, usize, f32, Option<[f32; 4]>, Purpose)> = Vec::new();
        for request in batch {
            match request {
                Request::Changed(changed) => self.dirty.extend(changed),
                // Only the latest run matters, and only rasters of what it
                // draws.
                Request::Run { generation, entry, edits, fingerprint, view } => {
                    run = Some((generation, entry, edits, fingerprint));
                    rasters.clear();
                    if let Some(View { page, whole, visible }) = view {
                        if let Some((px_per_unit, rect)) = visible {
                            rasters.push((generation, page, px_per_unit, Some(rect), Purpose::Visible));
                        }
                        rasters.push((generation, page, whole, None, Purpose::Whole));
                    }
                }
                Request::Raster { generation, page, px_per_unit, rect, purpose } => {
                    rasters.retain(|r| r.4 != purpose);
                    rasters.push((generation, page, px_per_unit, rect, purpose));
                }
                Request::Darkly { request, label, scale, parchment } => darkly = Some((request, label, scale, parchment)),
                Request::Region(ask) => region = Some(ask),
                // The preview thread answers these.
                Request::Preview { .. } | Request::Palette { .. } | Request::Describe { .. } => {}
            }
        }
        if let Some((generation, entry, edits, asked)) = run {
            let mut ran = self.run(generation, &entry, edits);
            if let Some(label) = asked {
                ran.fingerprint = self.page(&label).map(|page| (label, fingerprint(page)));
            }
            outbox.send_blocking(Reply::Ran(ran)).map_err(|_| ())?;
        }
        if let Some((request, label, scale, parchment)) = darkly {
            let (generation, entry) = self.last.as_ref().map_or((0, String::new()), |last| (last.generation, last.entry.clone()));
            match self.page(&label) {
                Some(page) => {
                    let job = Job { request, generation, entry, canvases: page.rendered_canvases().map(|(_, canvas)| canvas).collect(), fingerprint: fingerprint(page), label, scale, parchment };
                    if let Some(darkly) = &self.darkly {
                        let _ = darkly.try_send(job);
                    }
                }
                None => {
                    let gone = Rendered { request, generation, entry, image: Err(format!("there's no page {} now", label)), label, scale, parchment, fingerprint: 0, took: Duration::ZERO };
                    outbox.send_blocking(Reply::Darkly(gone)).map_err(|_| ())?;
                }
            }
        }
        if let Some(ask) = region {
            let outline = self.region(&ask);
            outbox.send_blocking(Reply::Region { request: ask.request, outline }).map_err(|_| ())?;
        }

        for (generation, page, px_per_unit, rect, purpose) in rasters {
            let Some(last) = &self.last else { continue };
            if last.generation != generation {
                continue;
            }
            let image = last.drawn.as_ref().and_then(|entry| entry.selected_pages(None).nth(page)).and_then(|(index, page)| raster(page, index, px_per_unit, rect));
            outbox.send_blocking(Reply::Raster(Raster { generation, page, purpose, px_per_unit, rect, image })).map_err(|_| ())?;
        }
        Ok(())
    }

    /// Run entry `entry`: its script if anything it read changed, then its
    /// layers.
    fn run(&mut self, generation: u64, entry: &str, edits_text: Option<String>) -> Ran {
        let started = Instant::now();
        let dirty = std::mem::take(&mut self.dirty);
        if dirty.contains(&Changed::Everything) {
            self.journal = Journal::open(&self.journal_dir);
            self.book = None;
            self.last = None;
        }
        let changed: BTreeSet<&str> = dirty.iter().filter_map(|c| match c {
            Changed::File(path) => Some(path.as_str()),
            Changed::Everything => None,
        }).collect();
        let glyphsets_changed: BTreeSet<String> = changed.iter()
            .filter_map(|path| path.strip_prefix("glyphsets/").and_then(|name| name.strip_suffix(".json")))
            .map(str::to_string)
            .collect();
        // Brushes and glyphsets are loaded with the engine.
        let brushes_changed = changed.iter().any(|path| path.starts_with("brushes/"));
        if !glyphsets_changed.is_empty() {
            self.book = None;
        }
        self.beneath = None;
        let mut ran = Ran { generation, entry: entry.to_string(), pages: Vec::new(), messages: Vec::new(), report: LayerReport::default(), script_ran: false, took: Duration::ZERO, fingerprint: None, names: Names::default() };
        let journal = match &self.journal {
            Ok(journal) => journal,
            Err(err) => {
                ran.messages.push(Message::new(Level::Error, err.clone()));
                return ran;
            }
        };
        let book = match &self.book {
            Some(book) => book.clone(),
            None => match journal.resources(Resources::dir(&self.library_dir)).glyphset_book() {
                Ok(book) => {
                    let book = Rc::new(book);
                    self.book = Some(book.clone());
                    book
                }
                Err(err) => {
                    ran.messages.push(Message::new(Level::Error, format!("the glyphsets don't load: {}", err)));
                    return ran;
                }
            },
        };
        let source = match journal.entry_source(entry) {
            Ok(source) => source,
            Err(err) => {
                ran.messages.push(Message::new(Level::Error, err));
                return ran;
            }
        };
        let edits_path = journal.edits_path(entry);
        let edits_text = match edits_text {
            Some(text) => Some(text),
            None => match std::fs::read_to_string(&edits_path) {
                Ok(text) => Some(text),
                Err(e) if e.kind() == std::io::ErrorKind::NotFound => None,
                Err(e) => {
                    ran.messages.push(at_file(Level::Error, format!("couldn't read it: {}", e), &edits_path));
                    None
                }
            },
        };
        let edits = match edits_text.as_deref().map(Edits::parse) {
            None => Edits::default(),
            Some(Ok(edits)) => edits,
            Some(Err(err)) => {
                ran.messages.push(at_file(Level::Error, format!("{}; its edits aren't applied", err), &edits_path));
                Edits::default()
            }
        };
        let canvases = format!("{:?}", edits.canvases);
        let rerun = match &self.last {
            None => true,
            Some(last) => last.entry != entry
                || last.source != source
                || last.canvases != canvases
                || brushes_changed
                || changed.iter().any(|path| last.read.contains(*path))
                || glyphsets_changed.iter().any(|name| last.glyphsets.contains(name)),
        };
        if rerun {
            self.last = Some(self.run_script(generation, journal, entry, source, canvases, &edits, book.clone()));
            ran.script_ran = true;
        }
        let last = self.last.as_mut().expect("a run");
        last.generation = generation;
        // The engine keeps the styles (and more) it's read: a file of the
        // journal's or the library's that changed, other than the edits and
        // content (read afresh each time), needs a new one for the layers.
        let reread = !rerun && changed.iter().any(|path| !path.starts_with("edits/") && !path.starts_with("content/"));
        if !Rc::ptr_eq(&last.book, &book) || reread {
            // A glyphset changed that the script didn't use: the layers are
            // drawn with the new ones.
            last.engine = JournalEngine::with_resources(book.clone(), journal.resources(Resources::dir(&self.library_dir)));
            last.book = book.clone();
        }
        ran.messages.extend(last.script_messages.iter().cloned());
        last.drawn = None;
        if let Some(script) = &last.script {
            let mut drawn = script.clone();
            book.forget_lookups();
            last.engine.clear_warnings();
            last.engine.set_edits(edits);
            ran.report = last.engine.apply_layers(&mut drawn);
            for warning in last.engine.warnings() {
                ran.messages.push(Message::new(Level::Warning, warning));
            }
            if let Some(report) = book.missing_glyph_report() {
                ran.messages.push(Message::new(Level::Warning, format!("page layers: {}", report)));
            }
            ran.pages = drawn.selected_pages(None).map(|(index, page)| page_info(page, index)).collect();
            last.drawn = Some(drawn);
        }
        ran.names = Names {
            styles: last.engine.text_style_names(),
            content: journal.resources(Resources::dir(&self.library_dir)).content_names(),
            brushes: last.engine.brush_names(),
            glyphsets: book.names(),
            illustrations: last.engine.illustration_names(),
            layouts: last.engine.layout_names(),
            symbol_sets: last.engine.symbol_set_names(),
        };
        ran.took = started.elapsed();
        ran
    }

    /// The region `ask` asks for, from what's beneath where it's put.
    fn region(&mut self, ask: &RegionAsk) -> Result<Option<String>, String> {
        let last = self.last.as_mut().ok_or("nothing's run yet")?;
        let key = (last.generation, ask.label.clone(), ask.layer.clone(), ask.before.clone());
        if self.beneath.as_ref().is_none_or(|(kept, _)| *kept != key) {
            let script = last.script.as_ref().ok_or("the script didn't run")?;
            let page = last.engine.page_beneath(script, &ask.label, &ask.layer, ask.before.as_deref());
            self.beneath = Some((key, page));
        }
        let page = self.beneath.as_ref().and_then(|(_, page)| page.as_ref()).ok_or_else(|| format!("there's no page {}", ask.label))?;
        let found = region_at(page, parry2d::math::Vec2::new(ask.at[0], ask.at[1]), ask.margin, ask.min_width)?;
        Ok(found.map(|path| crate::geometry::path_data(&path)))
    }

    /// The last run's page labelled `label`, with its layers.
    fn page(&self, label: &str) -> Option<&Page> {
        let entry = self.last.as_ref()?.drawn.as_ref()?;
        entry.selected_pages(None).find(|(index, page)| page.label(*index) == label).map(|(_, page)| page)
    }

    /// Run entry `entry`'s script in an engine of its own, noting what it
    /// reads.
    fn run_script(&self, generation: u64, journal: &Journal, entry: &str, source: String, canvases: String, edits: &Edits, book: Rc<FontBook>) -> Last {
        let (library, library_read) = Resources::dir(&self.library_dir).recording();
        let (own, own_read) = Resources::dir(&journal.dir).with_palette(&journal.manifest.palette).recording();
        let resources = own.over(library).with_linked_content(&journal.links());
        let mut engine = JournalEngine::with_resources(book.clone(), resources);
        let printed: Rc<RefCell<Vec<String>>> = Rc::default();
        let into = printed.clone();
        engine.on_print(move |text| into.borrow_mut().push(text.to_string()));
        engine.set_edits(edits.clone());
        book.forget_lookups();
        let entry_path = journal.entry_path(entry);
        let mut messages = Vec::new();
        let script = match engine.run_script(&source) {
            Ok(script) => Some(script),
            Err(err) => {
                messages.push(Message { level: Level::Error, text: err.message.clone(), file: Some(entry_path.clone()), line: err.line });
                None
            }
        };
        for text in printed.borrow().iter() {
            messages.push(Message::new(Level::Note, text.clone()));
        }
        for warning in engine.warnings() {
            messages.push(Message::new(Level::Warning, warning));
        }
        // A script that failed didn't get as far as committing them.
        if script.is_some() {
            for unused in engine.unused_edits() {
                messages.push(at_file(Level::Warning, format!("an edit for '{}', which the entry doesn't commit to the editor", unused), &journal.edits_path(entry)));
            }
        }
        if let Some(report) = book.missing_glyph_report() {
            messages.push(Message::new(Level::Warning, report));
        }
        if script.as_ref().is_some_and(|s| s.page_count() == 0) {
            messages.push(Message { level: Level::Error, text: "it adds no pages; add them with journal_entry.add(page)".into(), file: Some(entry_path), line: None });
        }
        let mut read = library_read.paths(None);
        read.extend(own_read.paths(None));
        engine.clear_warnings();
        Last {
            generation,
            entry: entry.to_string(),
            source,
            canvases,
            engine,
            glyphsets: book.used(),
            book,
            script,
            script_messages: messages,
            read,
            drawn: None,
        }
    }
}

fn at_file(level: Level, text: String, path: &Path) -> Message {
    Message { level, text, file: Some(path.to_path_buf()), line: None }
}

fn page_info(page: &Page, index: usize) -> PageInfo {
    let label = page.label(index);
    if let Some([w, h]) = page.fixed_size() {
        return PageInfo { label, extent: Some([0.0, 0.0, w, h]), sized: true };
    }
    let mut extent: Option<[f32; 4]> = None;
    for (_, canvas) in page.rendered_canvases() {
        let [x, y, w, h] = canvas.svg_view_box(1.0);
        if !(w > 0.0 && h > 0.0) {
            continue;
        }
        extent = Some(match extent {
            None => [x, y, w, h],
            Some([ex, ey, ew, eh]) => {
                let (x0, y0) = (ex.min(x), ey.min(y));
                let (x1, y1) = ((ex + ew).max(x + w), (ey + eh).max(y + h));
                [x0, y0, x1 - x0, y1 - y0]
            }
        });
    }
    PageInfo { label, extent, sized: false }
}

/// Page `page` rasterised as its SVG renders draw it, cut to `rect` if
/// given, in BGRA (as gpui takes it), and where the image's top left
/// corner is, in page units.
fn raster(page: &Page, index: usize, px_per_unit: f32, rect: Option<[f32; 4]>) -> Option<(RgbaImage, [f32; 2])> {
    let cropped;
    let page = match rect {
        Some([x, y, w, h]) => {
            let mut copy = page.clone();
            copy.set_crop(Some((parry2d::math::Vec2::new(x, y), parry2d::math::Vec2::new(x + w, y + h))));
            cropped = copy;
            &cropped
        }
        None => page,
    };
    publish::page_raster(page, index, px_per_unit).map(|(mut image, (x, y))| {
        to_bgra(&mut image);
        (image, [x as f32 / px_per_unit, y as f32 / px_per_unit])
    })
}

/// RGBA pixels as BGRA, as gpui takes them.
pub fn to_bgra(image: &mut RgbaImage) {
    for pixel in image.chunks_exact_mut(4) {
        pixel.swap(0, 2);
    }
}

/// A hash of everything page `page` draws, to tell whether a render of it
/// is out of date.
pub fn fingerprint(page: &Page) -> u64 {
    use std::hash::Hasher;
    let mut state = std::collections::hash_map::DefaultHasher::new();
    for (label, canvas) in page.rendered_canvases() {
        state.write(label.as_bytes());
        canvas.fingerprint(&mut state);
    }
    state.finish()
}

#[cfg(test)]
mod tests {
    use super::*;
    use scribe::journal::rhaientries::DEFAULT_LIBRARY_DIR;

    /// A journal of one entry whose script writes content item `story`,
    /// and whose layers write `other`.
    fn journal(name: &str) -> PathBuf {
        let dir = std::env::temp_dir().join(format!("journaledit-worker-{}-{}", name, std::process::id()));
        let _ = std::fs::remove_dir_all(&dir);
        for sub in ["entries", "content", "edits"] {
            std::fs::create_dir_all(dir.join(sub)).unwrap();
        }
        std::fs::write(dir.join("journal.json"), r#"{ "version": 1, "title": "T", "entries": ["e"] }"#).unwrap();
        std::fs::write(dir.join("entries/e.rhai"), r#"
            let page = new_page(#{ size: vec2(400, 300) });
            page.add(new_canvas().add(write_line(content("story"), vec2(20, 40), text_style("plain_hand"))));
            journal_entry.add(page);
        "#).unwrap();
        std::fs::write(dir.join("content/story.txt"), "lorem ipsum").unwrap();
        std::fs::write(dir.join("content/other.txt"), "dolor sit amet").unwrap();
        dir
    }

    const LAYERS: &str = r#"{ "version": 1, "pages": { "page_0": { "layers": [{ "id": "l", "objects": [
        { "kind": "text", "id": "t", "frame": { "box": [20, 100, 300, 100] }, "text": { "content": "other" } }
    ] }] } } }"#;

    #[test]
    fn the_script_runs_again_only_when_what_it_read_changes() {
        let dir = journal("rerun");
        let mut worker = Worker::new(dir.clone(), PathBuf::from(DEFAULT_LIBRARY_DIR));
        let run = |worker: &mut Worker, generation: u64, edits: &str, changed: &[&str]| {
            worker.dirty.extend(changed.iter().map(|path| Changed::File(path.to_string())));
            let ran = worker.run(generation, "e", Some(edits.to_string()));
            assert!(ran.messages.iter().all(|m| m.level != Level::Error), "{:?}", ran.messages);
            ran
        };
        let first = run(&mut worker, 1, LAYERS, &[]);
        assert!(first.script_ran);
        assert_eq!(first.pages.len(), 1);
        assert!(first.report.object("t").is_some_and(|t| t.problem.is_none()), "the layer's text is drawn");
        assert!(!run(&mut worker, 2, LAYERS, &["content/other.txt"]).script_ran, "only the layers read it");
        assert!(run(&mut worker, 3, LAYERS, &["content/story.txt"]).script_ran, "the script read it");
        assert!(!run(&mut worker, 4, &LAYERS.replace("300, 100", "320, 100"), &[]).script_ran, "the layers changed");
        assert!(run(&mut worker, 5, r#"{ "version": 1, "canvases": { "x": {} } }"#, &[]).script_ran, "the script applies canvases' edits");
        assert!(run(&mut worker, 6, LAYERS, &["styles/plain_hand.json"]).script_ran, "the script read the style");
        std::fs::write(dir.join("entries/e.rhai"), std::fs::read_to_string(dir.join("entries/e.rhai")).unwrap() + "\n// changed\n").unwrap();
        assert!(run(&mut worker, 7, LAYERS, &[]).script_ran, "the script changed");
        let _ = std::fs::remove_dir_all(&dir);
    }

    #[test]
    fn rasters_come_back_in_bgra_where_the_page_is() {
        let dir = journal("raster");
        let mut worker = Worker::new(dir.clone(), PathBuf::from(DEFAULT_LIBRARY_DIR));
        let ran = worker.run(1, "e", Some(LAYERS.to_string()));
        assert_eq!(ran.pages[0].extent, Some([0.0, 0.0, 400.0, 300.0]));
        let entry = worker.last.as_ref().and_then(|last| last.drawn.as_ref()).unwrap();
        let (_, page) = entry.selected_pages(None).next().unwrap();
        let (image, [x, y]) = raster(page, 0, 2.0, None).expect("ink");
        assert_eq!((x, y), (0.0, 0.0), "a sized page's raster starts at its corner");
        assert_eq!((image.width(), image.height()), (800, 600));
        let (part, [px, py]) = raster(page, 0, 2.0, Some([100.0, 50.0, 100.0, 100.0])).expect("ink there");
        assert!(px >= 100.0 - 0.5 && py >= 50.0 - 0.5 && part.width() <= 202, "{} {} {}", px, py, part.width());
        let _ = std::fs::remove_dir_all(&dir);
    }
}
