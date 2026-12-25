//! Strokes drawn in tiles, on the GPU: what `Darkly`'s engine draws, without
//! a job on the GPU for each stroke or a pass over the page for each
//! gradient.
//!
//! The page is cut into squares of `TILE` pixels. The CPU works out where
//! every stroke's dabs go (`brush`, `dabs`), and from them what each tile
//! has to draw, in order (`schedule`); the GPU then draws a whole batch of
//! strokes in a few jobs, each tile going through its own strokes (`draw`).
//! A pass of strokes with a gradient is drawn in white and coloured pixel by
//! pixel, as ever, but only in the tiles it reaches, as they're drawn.
//!
//! There are two ways to draw a tile. The exact way runs the brush's own
//! shader, compiled by Darkly from its graph, and comes out as Darkly's
//! engine does to the pixel. The quick way (`quick`) has shaders of its own
//! for the brushes most strokes are drawn with, which take the same dabs
//! many at a time (`runs`): many times as fast, and so near that it takes a
//! comparison of the pixels to tell. Any other brush is drawn the exact way.
//!
//! Strokes of brushes that go by the ink they're drawn on (the
//! watercolours, Liquify) are drawn the quick way in groups: any number that
//! are clear of each other together, once those they go by are done. What
//! the quick way hasn't learnt of those (Smudge, Blur) Darkly draws, a
//! stroke at a time, on the ink the tiles have (`singly`).
//!
//! Fills are drawn in tiles too (`fills`), among the strokes.

mod brush;
mod dabs;
mod draw;
mod fills;
mod quick;
mod runs;
mod schedule;
mod singly;

use std::cell::RefCell;
use std::collections::{HashMap, VecDeque};
use std::sync::{Arc, Mutex};

use parry2d::math::Vec2;
use rayon::prelude::*;

use brush::Law;
use dabs::{Ready, Row, Scene};
use draw::{Batch, Loaded, Painter};
use schedule::{schedule, Passes, Start};
use singly::{AnyBrush, Sized};

use super::brushes::BrushGraph;
use super::canvas::color_jitter::Shift;
use super::canvas::ColoredStroke;
use super::darkly::{self, DarklyEngine, PassColour, Trace, View};
use super::gpu_pixels::{Colorize, Colouring, Layers};
use super::gradient::PackedAlong;

/// Pixels along a tile's side. (The shaders have it too.) Drawn exactly, a
/// tile is three workgroups of 24 pixels by 8, and the quick way one of 8
/// cells by 8, each of 3 pixels by 3.
const TILE: u32 = 24;

/// Rows of tiles sorted by a thread at a time.
const BAND: u32 = 4;

/// Strokes placed at a time by all threads, and by one.
const GROUP: usize = 2048;
const CHUNK: usize = 32;

/// About how many bytes of dabs to send the GPU at a time.
const BATCH_BYTES: usize = 24 << 20;

/// How a brush's strokes are drawn.
#[derive(Clone)]
enum Way {
    /// In tiles, any number at a time.
    Tiles(Arc<Loaded>),
    /// One at a time, by Darkly.
    Singly(Arc<AnyBrush>),
}

/// A stroke to draw in tiles: its seed, its brush's number, and its pass's.
#[derive(Clone, Copy)]
struct Stroke<'a> {
    stroke: &'a ColoredStroke,
    seed: u32,
    brush: u32,
    pass: u32,
}

thread_local! {
    /// What the last canvas on this thread was drawn with.
    static PAINTER: RefCell<Option<Painter>> = const { RefCell::new(None) };
}

/// Draws a canvas's strokes in tiles.
pub(super) struct Tiles {
    painter: Option<Painter>,
    view: View,
    size: (u32, u32),
    dpi: f32,
    /// Whether to draw the quick way, in brushes that have one.
    quick: bool,
    /// The canvas's brushes, where its strokes hold them.
    brushes: HashMap<*const BrushGraph, (Arc<BrushGraph>, Option<Way>)>,
    /// How its fills are drawn, once there's been one.
    fills: Option<Way>,
}

impl Drop for Tiles {
    fn drop(&mut self) {
        if let Some(mut painter) = self.painter.take() {
            painter.finish();
            PAINTER.set(Some(painter));
        }
    }
}

/// The points a pass is coloured from (see `darkly::coloured_from`).
type Points = Vec<(Vec2, f32, Shift)>;

/// Passes part way through being drawn.
struct Drawing<'a> {
    painter: &'a mut Painter,
    brushes: &'a [Arc<Loaded>],
    colours: &'a [PassColour<'a>],
    view: View,
    size: (u32, u32),
    page: &'a wgpu::Buffer,
    /// How many passes are on the page; the next may be part drawn, with ink
    /// waiting in some tiles, and points it's to be coloured from.
    closed: u32,
    waiting: Vec<bool>,
    open: Points,
    /// Whether any of its brushes go by the ink that's waiting.
    reads: bool,
}

impl Drawing<'_> {
    /// Draw strokes after those drawn so far, and lay the passes before
    /// `closed` on the page. Gives back false if they're too big for the GPU.
    fn batch(&mut self, ready: &[Ready], closed: u32) -> bool {
        let first = std::mem::replace(&mut self.closed, closed);
        let starts = Start::of_each(ready);
        let rows: Vec<Row> = ready.iter().zip(&starts)
            .flat_map(|(ready, start)| ready.rows.iter().map(|row| Row { uniforms: row.uniforms + start.uniforms[row.brush as usize], ..*row }))
            .collect();
        let mut waits = self.waiting.iter().any(|w| *w) || ready.iter().any(|r| !r.readers.is_empty());
        let across = self.size.0.div_ceil(TILE);
        let laws: Vec<Law> = self.brushes.iter().map(|b| b.law()).collect();
        let Drawing { brushes, colours, view, size, waiting, open, reads, .. } = self;
        let (schedule, colourings) = rayon::join(
            || schedule(ready, &starts, &rows, &laws, Passes { waiting, first, closed, clears: *reads }, across),
            || {
                let mut points: Vec<Points> = (first..closed.max(first + 1)).map(|_| Vec::new()).collect();
                points[0] = std::mem::take(open);
                for (pass, more) in ready.iter().flat_map(|r| &r.points) {
                    match points.get_mut((pass - first) as usize) {
                        Some(points) => points.extend(more),
                        None => open.extend(more),
                    }
                }
                if first == closed {
                    *open = points.remove(0);
                }
                points.into_par_iter().zip(&colours[first as usize..closed as usize]).map(|(points, colour)| {
                    Colouring::new(*size, false, colour.gradient.map(|gradient| {
                        let along = colour.near.map(|reach| PackedAlong::new(&points, reach, gradient));
                        Colorize { gradient, view: *view, along }
                    }))
                }).collect::<Vec<_>>()
            },
        );
        waits |= schedule.waits;
        let batch = Batch { brushes, ready, rows: &rows, schedule: &schedule, first_pass: first, passes: &colourings, waits, page: self.page, size: *size };
        schedule.jobs.is_empty() || self.painter.draw(&batch)
    }

    /// Have Darkly draw strokes of pass `closed`, one after another, after
    /// those drawn so far.
    fn singly(&mut self, strokes: &[(Arc<Sized>, Vec<Trace>)]) {
        let colour = &self.colours[self.closed as usize];
        if let Some(gradient) = colour.gradient.filter(|_| colour.near.is_some()) {
            self.open.extend(strokes.iter().flat_map(|(_, traces)| darkly::coloured_from(traces, gradient)));
        }
        self.painter.draw_singly(self.size, &mut self.waiting, strokes);
    }
}

impl Tiles {
    /// For a render of the engine's canvas size, drawn the quick way where
    /// there is one, if `quick`.
    pub fn new(engine: &DarklyEngine, view: View, quick: bool) -> Tiles {
        let (device, queue) = engine.wgpu();
        let painter = PAINTER.take().filter(|p| p.is_on(device)).unwrap_or_else(|| Painter::new(device, queue));
        Tiles { painter: Some(painter), view, size: engine.canvas_dimensions(), dpi: engine.document_dpi(), quick, brushes: HashMap::new(), fills: None }
    }

    /// How a stroke's drawn, or `None` if it can't be here.
    fn way(&mut self, stroke: &ColoredStroke) -> Option<&Way> {
        let painter = self.painter.as_mut().expect("held until it's dropped");
        if stroke.fill.is_some() {
            return (self.quick && fills::takes(stroke)).then(|| &*self.fills.get_or_insert_with(|| Way::Tiles(painter.fills())));
        }
        let graph = &darkly::stroke_brush(stroke).graph;
        self.brushes.entry(Arc::as_ptr(graph)).or_insert_with(|| {
            let way = painter.load(graph, self.view.brush_scale, self.dpi, self.quick).map(Way::Tiles)
                .or_else(|| AnyBrush::new(&graph.graph_at(self.view.brush_scale), self.dpi).map(|brush| Way::Singly(Arc::new(brush))));
            (graph.clone(), way)
        }).1.as_ref()
    }

    /// Whether this can draw a pass.
    pub fn takes(&mut self, pass: &[(&ColoredStroke, u32)]) -> bool {
        pass.iter().all(|(stroke, _)| self.way(stroke).is_some())
    }

    /// Draw passes it takes, one over another, over those before them, with
    /// `progress` called with how many of their strokes are drawn. Gives
    /// back false if they're too big for the GPU, with some of them drawn.
    pub async fn draw(&mut self, engine: &mut DarklyEngine, layers: &mut Layers, passes: &[&[(&ColoredStroke, u32)]], progress: &mut dyn FnMut(usize)) -> Result<bool, String> {
        let (view, size) = (self.view, self.size);
        // The strokes in runs drawn in the same way, each of the second way's
        // all of one pass.
        enum Run<'a> {
            Tiles(Vec<Stroke<'a>>),
            Singly(u32, Vec<(Arc<AnyBrush>, &'a ColoredStroke, u32)>),
        }
        let mut brushes: Vec<Arc<Loaded>> = Vec::new();
        let mut runs: Vec<Run> = Vec::new();
        for (pass, strokes) in passes.iter().enumerate() {
            let pass = pass as u32;
            for &(stroke, seed) in *strokes {
                match (self.way(stroke).expect("it takes these passes"), runs.last_mut()) {
                    (Way::Tiles(loaded), last) => {
                        let brush = brushes.iter().position(|b| Arc::ptr_eq(b, loaded)).unwrap_or_else(|| {
                            brushes.push(loaded.clone());
                            brushes.len() - 1
                        }) as u32;
                        let stroke = Stroke { stroke, seed, brush, pass };
                        match last {
                            Some(Run::Tiles(run)) => run.push(stroke),
                            _ => runs.push(Run::Tiles(vec![stroke])),
                        }
                    }
                    (Way::Singly(brush), Some(Run::Singly(of, run))) if *of == pass => run.push((brush.clone(), stroke, seed)),
                    (Way::Singly(brush), _) => runs.push(Run::Singly(pass, vec![(brush.clone(), stroke, seed)])),
                }
            }
        }
        let colours: Vec<_> = passes.iter().map(|pass| PassColour::new(pass, view.brush_scale)).collect();
        let painter = self.painter.as_mut().expect("held until it's dropped");
        painter.compile(&brushes, colours.iter().any(|c| c.gradient.is_some()));
        let scene = Scene {
            brushes: &brushes.iter().map(|b| (b.brush.as_ref(), b.is_quick())).collect::<Vec<_>>(),
            gradients: &colours.iter().map(|c| c.gradient.filter(|_| c.near.is_some())).collect::<Vec<_>>(),
            white: &colours.iter().map(|c| c.gradient.is_some()).collect::<Vec<_>>(),
            view,
            size,
            rooms: Mutex::default(),
        };

        let reads = brushes.iter().any(|b| b.law().reads());
        if reads {
            painter.clear_waiting(size);
        }
        let tiles = (size.0.div_ceil(TILE) * size.1.div_ceil(TILE)) as usize;
        let mut drawing = Drawing { painter, brushes: &brushes, colours: &colours, view, size, page: layers.under(), closed: 0, waiting: vec![false; tiles], open: Vec::new(), reads };
        let mut done = 0;
        for (i, run) in runs.iter().enumerate() {
            match run {
                Run::Tiles(strokes) => {
                    // The pass that's still to go on after these.
                    let after = match runs.get(i + 1) {
                        Some(Run::Tiles(strokes)) => strokes[0].pass,
                        Some(Run::Singly(pass, _)) => *pass,
                        None => passes.len() as u32,
                    };
                    // Strokes placed, and not drawn yet, each part with how
                    // many of them end in it.
                    let mut queue: VecDeque<(Ready, usize)> = VecDeque::new();
                    let (mut placed, mut drawn) = (0, 0);
                    while drawn < strokes.len() {
                        while placed < strokes.len() && queue.iter().map(|(ready, _)| ready.bytes()).sum::<usize>() < BATCH_BYTES {
                            let group = &strokes[placed..strokes.len().min(placed + GROUP)];
                            queue.extend(group.par_chunks(CHUNK).map(|strokes| scene.place(strokes)).collect::<Vec<_>>().into_iter().flatten());
                            placed += group.len();
                        }
                        let (mut ready, mut bytes) = (Vec::new(), 0);
                        while bytes < BATCH_BYTES && let Some((next, ended)) = queue.pop_front() {
                            bytes += next.bytes();
                            drawn += ended;
                            ready.push(next);
                        }
                        if !drawing.batch(&ready, strokes.get(drawn).map_or(after, |stroke| stroke.pass)) {
                            return Ok(false);
                        }
                        darkly::catch_up(engine).await?;
                        progress(done + drawn);
                    }
                    done += drawn;
                }
                Run::Singly(pass, strokes) => {
                    if drawing.closed < *pass && !drawing.batch(&[], *pass) {
                        return Ok(false);
                    }
                    let mut sizes: HashMap<(*const AnyBrush, u32), Arc<Sized>> = HashMap::new();
                    let ready: Vec<_> = strokes.iter().map(|(brush, stroke, seed)| {
                        let across = darkly::stroke_brush(stroke).size * view.brush_scale;
                        let sized = sizes.entry((Arc::as_ptr(brush), across.to_bits())).or_insert_with(|| Arc::new(brush.sized(across)));
                        (sized.clone(), darkly::trace(stroke, *seed, scene.white[*pass as usize], &view))
                    }).collect();
                    drawing.singly(&ready);
                    darkly::catch_up(engine).await?;
                    done += strokes.len();
                    progress(done);
                }
            }
        }
        // The last pass, if Darkly drew the end of it.
        Ok(drawing.closed == passes.len() as u32 || drawing.batch(&[], passes.len() as u32))
    }
}
