//! Writing an entry's pages out: Darkly renders (an image per canvas, an
//! image per page, or one PDF of the pages) and SVG renders. Each shows its
//! progress, page by page, on the terminal (see `Progress`).

use ::darkly::engine::DarklyEngine;
pub use image::RgbaImage;
use parry2d::bounding_volume::{Aabb, BoundingVolume};
use rayon::prelude::*;

use super::parchment::{self, Sheet};
use super::damage::Effect;
use super::gpu_damage::{self, GpuDamage};
use super::paths::trim_decimals;
use super::canvas::{Frame, StrokeColor};
use super::compose::{self, Placed};
use super::darkly::{self, StrokesBy};
use super::pdf::PdfWriter;
#[cfg(not(target_arch = "wasm32"))]
use super::progress::Progress;
use super::rhaientries::FinishedPage;
use super::stable_hash;

/// How Darkly renders are made.
#[derive(Clone, Copy, Debug)]
pub struct Render {
    /// Output pixels per canvas unit (brushes included: their sizes are in
    /// units too).
    pub scale: f32,
    /// Rendered at this multiple of the size and filtered down (see
    /// `darkly::render`).
    pub supersample: f32,
    /// Whether page images and PDFs are drawn on parchment.
    pub parchment: bool,
    /// What draws strokes.
    pub strokes_by: StrokesBy,
}

/// Which pages go together in one image.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Stitch {
    /// Every so many of an entry's pages, side by side.
    Pages(usize),
    /// All of an entry's pages, side by side.
    Entry,
    /// All the pages of every entry, side by side, in the entries' order.
    Journal,
    /// All the pages of every entry, each entry's side by side on a row of
    /// its own.
    Rows,
}

impl std::str::FromStr for Stitch {
    type Err = String;
    fn from_str(text: &str) -> Result<Self, String> {
        match text {
            "entry" => Ok(Stitch::Entry),
            "journal" => Ok(Stitch::Journal),
            "rows" => Ok(Stitch::Rows),
            _ => text.parse().ok().filter(|n| *n >= 1).map(Stitch::Pages)
                .ok_or_else(|| format!("stitch takes a whole number of at least 1, entry, journal or rows, got '{}'", text)),
        }
    }
}

impl Stitch {
    /// Whether one image holds pages of several entries (see `joined`).
    pub fn joins_entries(self) -> bool {
        matches!(self, Stitch::Journal | Stitch::Rows)
    }
    /// How many of an entry's pages go in one image, at most.
    fn pages(self) -> usize {
        match self {
            Stitch::Pages(n) => n.max(1),
            Stitch::Entry | Stitch::Journal | Stitch::Rows => usize::MAX,
        }
    }
}

/// Canvas units to an inch in PDF output: a page 1100 units across is
/// about 7.3 inches.
pub const UNITS_PER_INCH: f32 = 150.0;

/// The longest side a PDF page can have, in points (200 inches): viewers cut
/// off or refuse longer ones.
const PDF_MAX_POINTS: f32 = 14400.0;

/// Paper round a page's strokes, as a fraction of its larger side, and at
/// least this many units.
const PAPER_BORDER: f32 = 0.06;
const PAPER_BORDER_MIN: f32 = 20.0;

#[cfg(not(target_arch = "wasm32"))]
fn write_error(path: &str, e: impl std::fmt::Display) -> String {
    format!("couldn't write {}: {}", path, e)
}

/// A Darkly render of each canvas of `pages`,
/// `darkly_{page}_{canvas}.png`.
#[cfg(not(target_arch = "wasm32"))]
pub fn canvas_images(pages: &[FinishedPage], engine: &mut DarklyEngine, dir: &str, render: &Render) -> Result<(), String> {
    let mut progress = Progress::new("Rendering", pages.len());
    // With anything having happened to the page, where the canvas's pixels
    // are, which of the page's canvases it is, what happened, and the page's
    // region.
    type Damaged<'a> = Option<((i64, i64), usize, &'a [Effect], Aabb)>;
    let scale = render.scale;
    let gpu = if pages.iter().all(|page| page.effects.is_empty()) { None } else { GpuDamage::new(engine) };
    let save = move |(filename, mut image, damaged): (String, RgbaImage, Damaged)| {
        if let Some((at, n, effects, region)) = damaged {
            // It happens to each canvas's ink; what marks the paper goes on
            // the first, under the rest.
            image = darkly::block_on(gpu_damage::on_ink(gpu.as_ref(), effects, &Placed { image, at }, region, scale, n == 0))?;
        }
        image.save(&filename).map_err(|e| write_error(&filename, e))
    };
    // Each canvas comes back from the GPU while the next one's strokes are
    // drawn, and is saved on a thread of its own.
    std::thread::scope(|scope| {
        let (to_save, images) = std::sync::mpsc::sync_channel(1);
        let saving = scope.spawn(move || images.into_iter().try_for_each(save));
        let finish = |(filename, rendered, damaged): (String, darkly::Rendered, _)| {
            let image = darkly::block_on(rendered.image())?;
            to_save.send((filename, image, damaged)).map_err(|_| "pages can't be saved".to_string())
        };
        let mut previous = None;
        let drawn = pages.iter().try_for_each(|page| {
            let region = if page.effects.is_empty() { None } else { page.region() };
            for (n, (label, canvas)) in page.canvases.iter().enumerate() {
                progress.start(&format!("{} {}", page.label, label));
                let filename = format!("{}/darkly_{}_{}.png", dir, page.label, label);
                let rendered = darkly::block_on(darkly::render_started(canvas, engine, render.scale, render.supersample, render.strokes_by, &mut |_| {}))?;
                let damaged = region.map(|region| (canvas.render_origin(render.scale), n, &page.effects[..], region));
                if let Some(before) = previous.replace((filename, rendered, damaged)) {
                    finish(before)?;
                }
            }
            progress.step();
            Ok(())
        }).and_then(|()| previous.map_or(Ok(()), &finish));
        drop(to_save);
        // Why one couldn't be saved comes first: it's what stopped the rest.
        saving.join().unwrap_or_else(|panic| std::panic::resume_unwind(panic)).and(drawn)
    })
}

/// Each page's image (see `page_image`) handed in turn to `each` with the
/// page's label: a page's image comes back from the GPU while the next
/// page's strokes are drawn.
#[cfg(not(target_arch = "wasm32"))]
fn each_page_image(pages: &[FinishedPage], engine: &mut DarklyEngine, render: &Render, mut each: impl FnMut(&str, Option<RgbaImage>) -> Result<(), String>) -> Result<(), String> {
    let mut progress = Progress::new("Rendering", pages.len());
    let mut previous: Option<(&str, StartedPage)> = None;
    for page in pages {
        progress.start(&page.label);
        let started = darkly::block_on(page_started(page, engine, render, &mut |_| {}))?;
        if let Some((label, before)) = previous.replace((&page.label, started)) {
            each(label, darkly::block_on(before.image(engine))?)?;
        }
        progress.step();
    }
    if let Some((label, last)) = previous {
        each(label, darkly::block_on(last.image(engine))?)?;
    }
    Ok(())
}

/// A Darkly render of each page, its canvases layered into one image (see
/// `page_image`), `darkly_{page}.png`; and with `stitch`, those that
/// go together side by side (see `stitched`), named for the pages it holds
/// (see `stitch_label`). A stitch that joins entries isn't written: the
/// pages' images are returned for it (see `joined`), and otherwise none are.
#[cfg(not(target_arch = "wasm32"))]
pub fn page_images(pages: &[FinishedPage], engine: &mut DarklyEngine, dir: &str, render: &Render, stitch: Option<Stitch>) -> Result<Vec<RgbaImage>, String> {
    let mut images = Vec::new();
    each_page_image(pages, engine, render, |label, image| {
        if let Some(image) = image {
            let filename = format!("{}/darkly_{}.png", dir, label);
            image.save(&filename).map_err(|e| write_error(&filename, e))?;
            if stitch.is_some() {
                images.push((label.to_string(), image));
            }
        }
        Ok(())
    })?;
    if let Some(stitch) = stitch {
        if stitch.joins_entries() {
            return Ok(images.into_iter().map(|(_, image)| image).collect());
        }
        for group in images.chunks(stitch.pages()) {
            // A page alone is its own image already.
            if group.len() < 2 {
                continue;
            }
            let (first, last) = (&group[0].0, &group[group.len() - 1].0);
            let filename = format!("{}/darkly_{}.png", dir, stitch_label(first, last));
            let images: Vec<RgbaImage> = group.iter().map(|(_, image)| image.clone()).collect();
            stitched(&images).save(&filename).map_err(|e| write_error(&filename, e))?;
        }
    }
    Ok(Vec::new())
}

/// Each selected page's image (see `page_image`), none written: for a
/// stitch that joins entries (see `joined`) to be put in a PDF.
#[cfg(not(target_arch = "wasm32"))]
pub fn drawn_pages(pages: &[FinishedPage], engine: &mut DarklyEngine, render: &Render) -> Result<Vec<RgbaImage>, String> {
    let mut images = Vec::new();
    each_page_image(pages, engine, render, |_, image| {
        images.extend(image);
        Ok(())
    })?;
    Ok(images)
}

/// The pages of several entries, a list of images each, as one image: side
/// by side, or with `Stitch::Rows`, a row for each entry (see `stitched`),
/// top to bottom. `None` if there are no images.
pub fn joined(entries: Vec<Vec<RgbaImage>>, stitch: Stitch) -> Option<RgbaImage> {
    if stitch != Stitch::Rows {
        let images = entries.concat();
        return (!images.is_empty()).then(|| stitched(&images));
    }
    let rows: Vec<RgbaImage> = entries.into_iter().filter(|images| !images.is_empty()).map(|images| stitched(&images)).collect();
    (!rows.is_empty()).then(|| stacked(&rows))
}

/// What a stitch of the pages from `first` to `last` is called: their
/// names with the numbers they end in as a range, page_0 to page_5 being
/// page_0-5; or, unless they differ only in that number, both names,
/// first-last.
pub fn stitch_label(first: &str, last: &str) -> String {
    let stem = |label: &str| label.trim_end_matches(|c: char| c.is_ascii_digit()).len();
    let (a, b) = (stem(first), stem(last));
    if a < first.len() && b < last.len() && first[..a] == last[..b] {
        format!("{}-{}", first, &last[b..])
    } else {
        format!("{}-{}", first, last)
    }
}

/// Images side by side, left to right in order, their tops level; where
/// one is shorter than the tallest, it's transparent below.
pub fn stitched(images: &[RgbaImage]) -> RgbaImage {
    let width = images.iter().map(|i| i.width()).sum();
    let height = images.iter().map(|i| i.height()).max().unwrap_or(0);
    let mut out = RgbaImage::new(width, height);
    let mut x = 0;
    for image in images {
        image::imageops::replace(&mut out, image, x as i64, 0);
        x += image.width();
    }
    out
}

/// Images one under another, top to bottom in order, their left edges
/// level; where one is narrower than the widest, it's transparent beside it.
fn stacked(images: &[RgbaImage]) -> RgbaImage {
    let width = images.iter().map(|i| i.width()).max().unwrap_or(0);
    let height = images.iter().map(|i| i.height()).sum();
    let mut out = RgbaImage::new(width, height);
    let mut y = 0;
    for image in images {
        image::imageops::replace(&mut out, image, 0, y as i64);
        y += image.height();
    }
    out
}

/// Images in a grid `columns` across, in order, each in a cell as big as
/// the biggest of them, `gap` pixels apart: a contact sheet.
pub fn sheet(images: &[RgbaImage], columns: usize, gap: u32) -> RgbaImage {
    let columns = columns.max(1).min(images.len().max(1));
    let rows = images.len().div_ceil(columns);
    let cell = (images.iter().map(|i| i.width()).max().unwrap_or(0), images.iter().map(|i| i.height()).max().unwrap_or(0));
    let size = |n: usize, cell: u32| n as u32 * cell + n.saturating_sub(1) as u32 * gap;
    let mut out = RgbaImage::new(size(columns, cell.0).max(1), size(rows, cell.1).max(1));
    for (k, image) in images.iter().enumerate() {
        let (column, row) = ((k % columns) as u32, (k / columns) as u32);
        image::imageops::replace(&mut out, image, (column * (cell.0 + gap)) as i64, (row * (cell.1 + gap)) as i64);
    }
    out
}

/// A page as its SVG renders draw it, with no GPU: its canvases' PNGs (as
/// `svgs` makes them at `scale`) layered where they are. `None` if nothing
/// is drawn.
#[cfg(not(target_arch = "wasm32"))]
pub fn page_svg_image(page: &FinishedPage, scale: f32) -> Option<RgbaImage> {
    let layers: Vec<Placed> = SvgRender::of_page(page, scale).into_par_iter().map(|render| {
        let [x, y, _, _] = render.canvas.svg_view_box(render.scale);
        let (_, png) = render.canvas.to_svg_and_png(render.scale, render.style, render.seed);
        let image = image::load_from_memory(&png).expect("our own PNG reads back").to_rgba8();
        Placed { image, at: ((x * render.scale).round() as i64, (y * render.scale).round() as i64) }
    }).collect();
    compose::flatten(layers).map(|placed| placed.image)
}

/// An entry's page images gathered into its stitches (see `stitched`), for
/// a PDF whose pages are stitches; with no stitch, each image alone.
pub struct Stitcher {
    n: usize,
    held: Vec<RgbaImage>,
}

impl Stitcher {
    pub fn new(stitch: Option<Stitch>) -> Self {
        Stitcher { n: stitch.map_or(1, Stitch::pages), held: Vec::new() }
    }
    /// Take the next image: a stitch, once it has `n`.
    pub fn push(&mut self, image: RgbaImage) -> Option<RgbaImage> {
        self.held.push(image);
        (self.held.len() >= self.n).then(|| self.take())
    }
    /// What's left after the last image: a stitch of fewer, or an image
    /// alone.
    pub fn finish(mut self) -> Option<RgbaImage> {
        (!self.held.is_empty()).then(|| self.take())
    }
    fn take(&mut self) -> RgbaImage {
        let held = std::mem::take(&mut self.held);
        if held.len() == 1 { held.into_iter().next().expect("one image") } else { stitched(&held) }
    }
}

/// An image as a PDF page, as big as it is at `UNITS_PER_INCH` canvas units
/// to the inch, whatever the render's scale; or, if that's longer than a PDF
/// page can be, as big as fits.
pub fn add_pdf_page<W: std::io::Write + std::io::Seek>(pdf: &mut PdfWriter<W>, image: &RgbaImage, scale: f32) -> std::io::Result<()> {
    let longest = image.width().max(image.height()) as f32;
    let points = (72.0 / UNITS_PER_INCH / scale).min(PDF_MAX_POINTS / longest);
    pdf.add_page(image, image.width() as f32 * points, image.height() as f32 * points)
}

/// The pages' images (see `page_image`) as the pages of one PDF at `path`,
/// titled `title`, or with `stitch`, those that go together side by side as
/// a page (see `Stitcher`). A page's size is its size in canvas units at
/// `UNITS_PER_INCH`, whatever the scale.
#[cfg(not(target_arch = "wasm32"))]
pub fn pdf(pages: &[FinishedPage], engine: &mut DarklyEngine, path: &str, title: &str, render: &Render, stitch: Option<Stitch>) -> Result<(), String> {
    let mut pdf = PdfWriter::create(path).map_err(|e| write_error(path, e))?;
    let mut stitcher = Stitcher::new(stitch);
    each_page_image(pages, engine, render, |_, image| {
        if let Some(sheet) = image.and_then(|image| stitcher.push(image)) {
            add_pdf_page(&mut pdf, &sheet, render.scale).map_err(|e| write_error(path, e))?;
        }
        Ok(())
    })?;
    if let Some(sheet) = stitcher.finish() {
        add_pdf_page(&mut pdf, &sheet, render.scale).map_err(|e| write_error(path, e))?;
    }
    if pdf.page_count() == 0 {
        return Err(format!("nothing to put in {}: every page is empty", path));
    }
    pdf.finish(title).map(|_| ()).map_err(|e| write_error(path, e))
}

/// A page rendered with Darkly as one image: its canvases layered in
/// order, each where it is on the page, on its paper (parchment, unless `page.paper` says) if the render is on it. On parchment, a page that isn't a tile (or
/// typeset) gets a border of paper round its strokes; each tile of a split
/// page is a sheet of its own, like a big drawing spread over several
/// pages. On parchment, light inks are drawn dark so they show (see
/// `StrokeColor::as_ink_on_paper`; fills keep their colours), and ink soaks in a little unevenly
/// (see `parchment::soak`). `None` if nothing is drawn.
#[cfg(not(target_arch = "wasm32"))]
pub fn page_image(page: &FinishedPage, engine: &mut DarklyEngine, render: &Render) -> Option<RgbaImage> {
    darkly::block_on(page_image_async(page, engine, render, &mut |_| {}))
        .unwrap_or_else(|e| panic!("{}", e))
}

/// `page_image`, giving the GPU time as it goes (see
/// `darkly::render_async`), with `progress` called with how far through the
/// page it is, from 0 to 1. Fails if the GPU does.
pub async fn page_image_async(page: &FinishedPage, engine: &mut DarklyEngine, render: &Render, progress: &mut dyn FnMut(f32)) -> Result<Option<RgbaImage>, String> {
    let started = page_started(page, engine, render, progress).await?;
    let image = started.image(engine).await?;
    progress(1.0);
    Ok(image)
}

/// A page whose strokes are drawn and whose canvases are on their way back
/// from the GPU (see `page_started`).
pub struct StartedPage {
    canvases: Vec<((i64, i64), darkly::Rendered)>,
    frame: Option<Frame>,
    label: String,
    scale: f32,
    parchment: bool,
    paper: parchment::Paper,
    /// The page it's drawn on, on its way back too.
    over: Option<Box<StartedPage>>,
    effects: Vec<Effect>,
    /// The colour behind it where its paper's gone.
    background: Option<[u8; 4]>,
    /// The whole page's region, which a tile is part of.
    region: Aabb,
}

/// The part of a page that another's drawn on: its corner and size in
/// pixels, and the whole page's region.
#[derive(Clone, Copy)]
struct PaperPart {
    corner: (i64, i64),
    size: (u32, u32),
    region: Aabb,
}

/// `page_image_async` up to its strokes being drawn: the rest comes back
/// from the GPU while the CPU draws the next page's (`StartedPage::image`).
/// `progress` stops short of 1.
pub async fn page_started(page: &FinishedPage, engine: &mut DarklyEngine, render: &Render, progress: &mut dyn FnMut(f32)) -> Result<StartedPage, String> {
    let scale = render.scale;
    let mut started = Vec::new();
    let mut frame = None;
    let mut region = Aabb::new_invalid();
    // The page it's drawn on comes first, and is as much of the work as its
    // canvases are.
    let below = page.over.as_deref().filter(|_| render.parchment);
    let count = page.canvases.len() + below.map_or(0, FinishedPage::canvas_count);
    let mut before = 0;
    let over = match below {
        None => None,
        Some(below) => {
            before = below.canvas_count();
            let mut below_progress = |done: f32| progress(done * before as f32 / count as f32);
            Some(Box::new(Box::pin(page_started(below, engine, render, &mut below_progress)).await?))
        }
    };
    for (n, (_, canvas)) in page.canvases.iter().enumerate() {
        let mut canvas = std::borrow::Cow::Borrowed(canvas);
        if render.parchment {
            canvas.to_mut().recolor(StrokeColor::as_ink_on_paper);
        }
        frame = frame.or(canvas.frame().copied());
        region.merge(&canvas.region());
        let mut canvas_progress = |done: f32| progress(((before + n) as f32 + done) / count as f32);
        let rendered = darkly::render_started(&canvas, engine, scale, render.supersample, render.strokes_by, &mut canvas_progress).await?;
        started.push((canvas.render_origin(scale), rendered));
    }
    Ok(StartedPage { canvases: started, frame, label: page.label.clone(), scale, parchment: render.parchment, paper: page.paper.unwrap_or_default(), over, effects: page.effects.clone(), background: page.background, region })
}

impl StartedPage {
    /// The page's image, once its canvases are back, `None` if nothing is
    /// drawn. Fails if the GPU does.
    pub async fn image(self, engine: &mut DarklyEngine) -> Result<Option<RgbaImage>, String> {
        // Behind the finished page only: a page drawn on another shows its
        // own background through the other's holes, not the other's.
        let background = self.background.filter(|_| self.parchment);
        let mut image = self.image_on(engine, None).await?;
        if let (Some(image), Some(colour)) = (&mut image, background) {
            compose::lay_behind(image, image::Rgba(colour));
        }
        Ok(image)
    }

    /// The bare sheet of paper at the bottom of it: whose it is, and what.
    fn bottom_sheet(&self) -> (u64, parchment::Paper) {
        self.over.as_ref().map_or_else(|| (stable_hash(&self.label), self.paper), |over| over.bottom_sheet())
    }

    /// `image`, or, for a page another is drawn on, the part of it under
    /// `sheet` (its corner and size, and the whole page's region): never
    /// `None` then, since a page with nothing on it is still paper.
    async fn image_on(self, engine: &mut DarklyEngine, sheet: Option<PaperPart>) -> Result<Option<RgbaImage>, String> {
        let (seed, bare) = self.bottom_sheet();
        let StartedPage { canvases, frame, scale, parchment, over, effects, region, .. } = self;
        let mut layers = Vec::new();
        for (at, rendered) in canvases {
            layers.push(Placed { at, image: rendered.image().await? });
        }
        let ink = match (compose::flatten(layers), sheet) {
            (Some(ink), _) => ink,
            (None, Some(sheet)) => Placed { at: sheet.corner, image: RgbaImage::new(1, 1) },
            (None, None) => return Ok(None),
        };
        if !parchment {
            if !effects.is_empty() {
                let gpu = GpuDamage::new(engine);
                return gpu_damage::on_ink(gpu.as_ref(), &effects, &ink, region, scale, true).await.map(Some);
            }
            return Ok(Some(ink.image));
        }
        // A tile or typeset page is a sheet as big as its frame; other pages get
        // a border of paper round their strokes.
        let (corner, size) = match (sheet, frame) {
            (Some(sheet), _) => (sheet.corner, sheet.size),
            (None, Some(frame)) => {
                let [x0, y0, x1, y1] = frame.pixels(frame.page_pixels(scale)).map(|v| v as i64);
                let page = ((frame.page.mins.x * scale).round() as i64, (frame.page.mins.y * scale).round() as i64);
                ((page.0 + x0, page.1 + y0), ((x1 - x0) as u32, (y1 - y0) as u32))
            }
            (None, None) => {
                let (w, h) = ink.image.dimensions();
                let border = (w.max(h) as f32 * PAPER_BORDER).max(PAPER_BORDER_MIN * scale).round() as u32;
                ((ink.at.0 - border as i64, ink.at.1 - border as i64), (w + 2 * border, h + 2 * border))
            }
        };
        let region = sheet.map_or(region, |sheet| sheet.region);
        let drawn_on = match over {
            None => None,
            Some(over) => Box::pin(over.image_on(engine, Some(PaperPart { corner, size, region }))).await?,
        };
        let sheet = Sheet { corner, size, scale, seed, paper: bare };
        if drawn_on.is_some() || !effects.is_empty() {
            let gpu = GpuDamage::new(engine);
            return gpu_damage::on_parchment(gpu.as_ref(), &effects, &ink, &sheet, drawn_on, region).await.map(Some);
        }
        // The GPU draws what it can; the rest is drawn here.
        if std::env::var_os("JOURNAL_CPU_PIXELS").is_none()
            && let Some(page) = crate::journal::gpu_pixels::on_parchment(engine, &ink, &sheet).await? {
            return Ok(Some(page));
        }
        let mut ink = ink;
        parchment::soak(&mut ink, &sheet);
        let mut sheet = Placed { image: parchment::paint(&sheet), at: corner };
        compose::draw(&mut sheet, &ink, compose::ink_on_paper);
        Ok(Some(sheet.image))
    }
}

/// `image` as a PNG file's bytes.
pub fn png_bytes(image: &RgbaImage) -> Result<Vec<u8>, String> {
    let mut png = std::io::Cursor::new(Vec::new());
    image.write_to(&mut png, image::ImageFormat::Png).map_err(|e| e.to_string())?;
    Ok(png.into_inner())
}

/// The pixels per unit page SVGs are laid out for, as `svgs` lays out
/// canvases at scale 1 (it matters only to where tiles' edges fall).
const PAGE_SVG_SCALE: f32 = 2.0;

/// A page as one SVG in canvas units, `[x, y, width, height]` of them
/// showing (`page_view`): its canvases' SVGs (as `svgs` makes them)
/// layered in order, each where it is on the page, with numbers to two
/// decimal places to keep it small. `None` if nothing is drawn.
pub fn page_svg(page: &FinishedPage) -> Option<(String, [f32; 4])> {
    let mut layers = String::new();
    let mut page_view = None;
    for (canvas_label, canvas) in &page.canvases {
        let seed = canvas_svg_seed(canvas, &format!("{}_{}", page.label, canvas_label));
        let (group, view) = canvas.to_svg_view(page.svg_style.as_ref(), seed, PAGE_SVG_SCALE);
        let [x, y, w, h] = view;
        layers.push_str(&trim_decimals(&format!("<svg x=\"{x}\" y=\"{y}\" width=\"{w}\" height=\"{h}\" viewBox=\"{x} {y} {w} {h}\">"), 2));
        layers.push_str(&group);
        layers.push_str("</svg>");
        page_view = Some(union(page_view, view));
    }
    let [x, y, w, h] = page_view?;
    let header = format!("<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"{w}\" height=\"{h}\" viewBox=\"{x} {y} {w} {h}\">");
    let mut svg = trim_decimals(&header, 2);
    svg.push_str(&layers);
    svg.push_str("</svg>");
    Some((svg, [x, y, w, h]))
}

/// The box of canvas units `page_svg` shows, without drawing it.
pub fn page_view(page: &FinishedPage) -> Option<[f32; 4]> {
    page.canvases.iter().fold(None, |view, (_, canvas)| Some(union(view, canvas.svg_view_box(PAGE_SVG_SCALE))))
}

/// The box `[x, y, width, height]` round `a` (if there is one) and `b`.
fn union(a: Option<[f32; 4]>, b: [f32; 4]) -> [f32; 4] {
    match a {
        None => b,
        Some([ax, ay, aw, ah]) => {
            let [bx, by, bw, bh] = b;
            let (x0, y0) = (ax.min(bx), ay.min(by));
            [x0, y0, (ax + aw).max(bx + bw) - x0, (ay + ah).max(by + bh) - y0]
        }
    }
}

/// The seed a canvas's SVG is roughened with, `name` being its file's name
/// (`{page}_{canvas}`): the same every run, but each canvas roughened
/// differently. Tiles use the whole page's.
fn canvas_svg_seed(canvas: &super::canvas::Canvas, name: &str) -> u64 {
    canvas.frame().filter(|frame| frame.is_tile()).map_or_else(|| stable_hash(name), |frame| frame.svg_seed)
}

/// SVG renders, one per canvas like the Darkly ones, each written as
/// `{page}_{canvas}.svg` and rasterised to `{page}_{canvas}.png`. Here a
/// style's width is the stroke's geometric width; in Darkly it scales the
/// brush's pressure instead (see `new_style`).
#[cfg(not(target_arch = "wasm32"))]
pub fn svgs(pages: &[FinishedPage], dir: &str, scale: f32) -> Result<(), String> {
    let renders: Vec<SvgRender> = pages.iter().flat_map(|page| SvgRender::of_page(page, scale)).collect();
    // Canvases don't depend on each other, so they're rendered at once. The
    // bar counts canvases rather than pages then.
    let progress = std::sync::Mutex::new(Progress::new("SVGs", renders.len()));
    renders.into_par_iter().try_for_each(|render| {
        let (svg, png) = render.canvas.to_svg_and_png(render.scale, render.style, render.seed);
        let (svg_file, png_file) = (format!("{}/{}.svg", dir, render.name), format!("{}/{}.png", dir, render.name));
        std::fs::write(&svg_file, svg).map_err(|e| write_error(&svg_file, e))?;
        std::fs::write(&png_file, png).map_err(|e| write_error(&png_file, e))?;
        let mut progress = progress.lock().expect("no render panics holding it");
        progress.start(&render.name);
        progress.step();
        Ok(())
    })
}

/// A canvas's SVG render to make.
struct SvgRender<'a> {
    name: String,
    canvas: &'a super::canvas::Canvas,
    scale: f32,
    style: Option<&'a super::canvas::SvgStyle>,
    seed: u64,
}

impl SvgRender<'_> {
    /// The canvases of a page, as `svgs` renders them.
    fn of_page(page: &FinishedPage, scale: f32) -> Vec<SvgRender<'_>> {
        page.canvases.iter().map(|(label, canvas)| {
            let name = format!("{}_{}", page.label, label);
            let seed = canvas_svg_seed(canvas, &name);
            SvgRender { name, canvas, scale: 2.0 * scale, style: page.svg_style.as_ref(), seed }
        }).collect()
    }
}

/// The SVG renders of a page's canvases as `svgs` writes them: each one's
/// file name (`{page}_{canvas}`), SVG and PNG. Needs no GPU, so tests
/// compare these (tests/svg_renders.rs).
pub fn page_svg_renders(page: &FinishedPage, scale: f32) -> Vec<(String, String, Vec<u8>)> {
    SvgRender::of_page(page, scale).into_par_iter().map(|render| {
        let (svg, png) = render.canvas.to_svg_and_png(render.scale, render.style, render.seed);
        (render.name, svg, png)
    }).collect()
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn stitches_are_named_for_their_pages() {
        assert_eq!(stitch_label("becoming_us_page_0", "becoming_us_page_5"), "becoming_us_page_0-5");
        assert_eq!(stitch_label("page_8", "page_11"), "page_8-11");
        assert_eq!(stitch_label("03_pens_brushes", "05_pens_0"), "03_pens_brushes-05_pens_0");
    }

    #[test]
    fn stitchers_gather_pages_and_keep_the_last_few() {
        let page = |w: u32| RgbaImage::new(w, 4);
        let mut three = Stitcher::new(Some(Stitch::Pages(3)));
        let sheets: Vec<u32> = [1, 2, 3, 4, 5].into_iter().filter_map(|w| three.push(page(w))).map(|s| s.width()).collect();
        assert_eq!(sheets, [6]);
        assert_eq!(three.finish().map(|s| s.width()), Some(9), "the last two together");
        let mut whole = Stitcher::new(Some(Stitch::Entry));
        assert!([1, 2, 3, 4, 5].into_iter().all(|w| whole.push(page(w)).is_none()));
        assert_eq!(whole.finish().map(|s| s.width()), Some(15), "every page together");
        let mut alone = Stitcher::new(None);
        assert_eq!(alone.push(page(7)).map(|s| s.width()), Some(7));
        assert!(alone.finish().is_none());
    }

    #[test]
    fn stitching_lays_images_side_by_side_tops_level() {
        let red = RgbaImage::from_pixel(2, 3, image::Rgba([255, 0, 0, 255]));
        let blue = RgbaImage::from_pixel(4, 1, image::Rgba([0, 0, 255, 255]));
        let both = stitched(&[red, blue]);
        assert_eq!((both.width(), both.height()), (6, 3));
        assert_eq!(both.get_pixel(1, 2).0, [255, 0, 0, 255]);
        assert_eq!(both.get_pixel(2, 0).0, [0, 0, 255, 255]);
        // Below the shorter image, nothing.
        assert_eq!(both.get_pixel(5, 2).0[3], 0);
    }

    #[test]
    fn entries_join_in_one_row_or_a_row_each() {
        let entries = || vec![vec![RgbaImage::new(2, 3)], vec![], vec![RgbaImage::new(4, 5), RgbaImage::new(1, 6)]];
        let size = |image: Option<RgbaImage>| image.map(|i| i.dimensions());
        assert_eq!(size(joined(entries(), Stitch::Journal)), Some((7, 6)));
        assert_eq!(size(joined(entries(), Stitch::Rows)), Some((5, 9)));
        assert_eq!(size(joined(vec![vec![]], Stitch::Rows)), None);
    }

    #[test]
    fn stitches_are_read_by_number_or_name() {
        assert_eq!("6".parse(), Ok(Stitch::Pages(6)));
        assert_eq!("entry".parse(), Ok(Stitch::Entry));
        assert_eq!("journal".parse(), Ok(Stitch::Journal));
        assert_eq!("rows".parse(), Ok(Stitch::Rows));
        for wrong in ["0", "-1", "1.5", "", "entries"] {
            assert!(wrong.parse::<Stitch>().is_err(), "{:?}", wrong);
        }
    }

    #[test]
    fn decimals_are_cut_and_nothing_else() {
        assert_eq!(
            trim_decimals(r#"<path d="M 100.2043 -91.21536 L 3 4.5" stroke-width="1.25" id="gradient_7"/>v1.x"#, 2),
            r#"<path d="M 100.20 -91.21 L 3 4.5" stroke-width="1.25" id="gradient_7"/>v1.x"#,
        );
    }
}
