pub use darkly::engine::DarklyEngine;
use darkly::engine::{types::StrokeOp, ExportImageResult};
use darkly::layer::LayerId;
use darkly::gpu::context::GpuContext;
use darkly::coord::CanvasRect;
use darkly::config::ConfigValue;
use image::{ImageBuffer, Rgba};
use parry2d::math::Vec2;
use rayon::prelude::*;
use crate::journal::paths::{CurveSample};
use crate::journal::canvas::{Brush, Canvas, ColoredStroke, InkAlong, StrokeColor, StrokeStyle};
use crate::journal::compose::{self, Placed};
use crate::journal::canvas::color_jitter::{shifted, Shift};
use crate::journal::gradient::{colorize, Along, Gradient, GradientKind, PackedAlong};
use crate::journal::gpu_pixels::{Colorize, Down, Layers, Readback};
use crate::journal::tiles::Tiles;
use crate::journal::fill::{self, Grid};
use std::collections::HashSet;
use std::sync::Arc;
use crate::journal::brushes::BrushGraph;

#[cfg(not(target_arch = "wasm32"))]
pub fn new_engine(width: u32, height: u32) -> DarklyEngine {
    block_on(new_engine_async(width, height)).unwrap_or_else(|e| panic!("{}", e))
}

/// Whether Darkly can render here: a GPU adapter wgpu can use, or why not.
#[cfg(not(target_arch = "wasm32"))]
pub fn check_gpu() -> Result<(), String> {
    block_on(new_engine_async(1, 1)).map(|_| ())
}

/// A headless engine on the first GPU adapter (WebGPU in a browser), or
/// why there isn't one.
pub async fn new_engine_async(width: u32, height: u32) -> Result<DarklyEngine, String> {
    // Stroke prediction extrapolates and re-renders a tail ahead of the pen
    // to hide input latency; offline it only costs time. (Config is
    // thread-local, so this applies to engines used on this thread.)
    darkly::config::set("input.predictionHorizon", ConfigValue::Float(0.0));
    let instance_desc = wgpu::InstanceDescriptor::new_without_display_handle();
    let instance = wgpu::Instance::new(instance_desc);
    let adapter = instance.request_adapter(&wgpu::RequestAdapterOptions::default()).await
        .map_err(|e| format!("Request for adapter failed: {}", e))?;
    // Darkly grows a layer past its canvas for strokes that reach past it,
    // to 16,384 pixels, and a page's pixels go in one buffer (`Layers`).
    // Most GPUs take both; wgpu stops at 8,192 pixels, and at buffers of
    // 128 MB for a shader, unless it's asked for more.
    let wgpu::Limits { max_texture_dimension_2d, max_storage_buffer_binding_size, max_buffer_size, .. } = adapter.limits();
    let limits = wgpu::Limits { max_texture_dimension_2d, max_storage_buffer_binding_size, max_buffer_size, ..Default::default() };
    let (device, queue) = adapter.request_device(&wgpu::DeviceDescriptor { required_limits: limits, ..Default::default() }).await
        .map_err(|e| format!("Request for device failed: {}", e))?;
    #[cfg(target_arch = "wasm32")]
    browser::watch(&device, &queue);
    let gpu = GpuContext::new_headless(device, queue);
    let mut engine = DarklyEngine::new(gpu, width, height);
    // Renders are read back whole and never undone.
    engine.set_batch_painting(true);
    engine.add_raster_layer(None);
    Ok(engine)
}

/// Run a render to the end on this thread.
#[cfg(not(target_arch = "wasm32"))]
pub fn block_on<T>(future: impl Future<Output = T>) -> T {
    smol::block_on(future)
}

/// Give the GPU time to finish work the engine is waiting on. Natively
/// that's a short sleep; in a browser, readbacks only complete once control
/// goes back to its event loop, so it waits for a timer there.
pub(crate) async fn wait_for_gpu() {
    #[cfg(not(target_arch = "wasm32"))]
    std::thread::sleep(std::time::Duration::from_millis(2));
    #[cfg(target_arch = "wasm32")]
    browser_pause().await;
}

/// Send the GPU the strokes drawn so far. In a browser, also wait for it to
/// finish the strokes sent the time before: there nothing else holds back
/// how far the strokes run ahead of the GPU, and the GPU memory the work
/// holds grows until the browser's GPU process gives out. Waiting a batch
/// behind keeps the GPU drawing one batch while the next is placed. Fails if
/// the GPU has (see `gpu_failure`).
pub(crate) async fn catch_up(engine: &mut DarklyEngine) -> Result<(), String> {
    engine.submit_batched_strokes();
    #[cfg(target_arch = "wasm32")]
    browser::one_in_flight().await?;
    gpu_failure()
}

/// Why the GPU can't go on, if it can't: in a browser, if it's been lost
/// or has reported an error. Natively those panic instead, as wgpu does by
/// default.
pub(crate) fn gpu_failure() -> Result<(), String> {
    #[cfg(target_arch = "wasm32")]
    if let Some(failure) = browser::failure() {
        return Err(failure);
    }
    Ok(())
}

/// The browser's GPU: whether it's failed, and waiting for it.
#[cfg(target_arch = "wasm32")]
pub(crate) mod browser {
    use std::cell::{Cell, RefCell};
    use std::collections::HashMap;
    use std::sync::{Arc, Mutex};

    struct Watch {
        queue: wgpu::Queue,
        failure: Arc<Mutex<Option<String>>>,
    }

    thread_local! {
        /// The GPU of the engine last made on this thread (one per worker).
        static GPU: RefCell<Option<Watch>> = const { RefCell::new(None) };
        /// What resolves the promises `until` waits on, by number. (The
        /// callbacks wgpu takes must be `Send`, which a JS function isn't,
        /// but they're called on this thread.)
        static WAITING: RefCell<HashMap<u64, js_sys::Function>> = RefCell::new(HashMap::new());
        static NEXT: Cell<u64> = const { Cell::new(0) };
        /// Done when the GPU has done the strokes sent last time.
        static IN_FLIGHT: RefCell<Option<js_sys::Promise>> = const { RefCell::new(None) };
    }

    /// A promise resolved when the callback `register` hands wgpu is called.
    pub(crate) fn when(register: impl FnOnce(Box<dyn FnOnce() + Send>)) -> js_sys::Promise {
        let id = NEXT.replace(NEXT.get() + 1);
        let promise = js_sys::Promise::new(&mut |resolve, _| {
            WAITING.with_borrow_mut(|waiting| waiting.insert(id, resolve));
        });
        register(Box::new(move || {
            if let Some(resolve) = WAITING.with_borrow_mut(|waiting| waiting.remove(&id)) {
                let _ = resolve.call0(&wasm_bindgen::JsValue::NULL);
            }
        }));
        promise
    }

    /// Wait for the promise `when` gave, then say whether the GPU has failed.
    pub(crate) async fn until(promise: js_sys::Promise) -> Result<(), String> {
        let _ = wasm_bindgen_futures::JsFuture::from(promise).await;
        failure().map_or(Ok(()), Err)
    }

    pub(super) fn watch(device: &wgpu::Device, queue: &wgpu::Queue) {
        let failure: Arc<Mutex<Option<String>>> = Arc::default();
        let lost = failure.clone();
        device.set_device_lost_callback(move |reason, message| {
            lost.lock().unwrap().get_or_insert_with(|| format!("the GPU was lost ({:?}): {}", reason, message));
        });
        let errored = failure.clone();
        device.on_uncaptured_error(Arc::new(move |error: wgpu::Error| {
            errored.lock().unwrap().get_or_insert_with(|| format!("the GPU reported an error: {}", error));
        }));
        GPU.set(Some(Watch { queue: queue.clone(), failure }));
    }

    pub(super) fn failure() -> Option<String> {
        GPU.with_borrow(|gpu| gpu.as_ref().and_then(|gpu| gpu.failure.lock().unwrap().clone()))
    }

    /// Wait until the GPU has done the work sent to it up to the last time
    /// this was called, leaving the work sent since to run.
    pub(super) async fn one_in_flight() -> Result<(), String> {
        let Some(queue) = GPU.with_borrow(|gpu| gpu.as_ref().map(|gpu| gpu.queue.clone())) else {
            return Ok(());
        };
        let sent = when(|done| queue.on_submitted_work_done(done));
        match IN_FLIGHT.replace(Some(sent)) {
            Some(before) => until(before).await,
            None => failure().map_or(Ok(()), Err),
        }
    }
}

#[cfg(target_arch = "wasm32")]
async fn browser_pause() {
    use wasm_bindgen::{JsCast, JsValue};
    let promise = js_sys::Promise::new(&mut |resolve, _| {
        let global = js_sys::global();
        let set_timeout = js_sys::Reflect::get(&global, &JsValue::from_str("setTimeout"))
            .ok()
            .and_then(|f| f.dyn_into::<js_sys::Function>().ok());
        match set_timeout {
            Some(set_timeout) => { let _ = set_timeout.call2(&global, &resolve, &JsValue::from(0)); }
            None => { let _ = resolve.call0(&JsValue::NULL); }
        }
    });
    let _ = wasm_bindgen_futures::JsFuture::from(promise).await;
}

/// Resize the engine's canvas window so a single engine can be reused across
/// canvases of different sizes. Panics if Darkly rejects the size (zero or
/// over its max dimension), rather than silently rendering at the old size.
pub fn resize_canvas(engine: &mut DarklyEngine, width: u32, height: u32) {
    engine.resize_canvas(CanvasRect::from_xywh(0, 0, width, height));
    let actual = engine.canvas_dimensions();
    assert_eq!(actual, (width, height), "Darkly rejected canvas resize to {}x{}", width, height);
}

/// Distance between points fed to Darkly, in output pixels. Darkly's
/// stabilizer needs dense input in pixel space: sparser spacing breaks up
/// strokes, while denser spacing only costs time. Measuring in pixels keeps
/// the work proportional to the output size, so smaller renders are faster.
const SAMPLE_SPACING_PX: f32 = 1.0;
/// Simulated pen speed used to timestamp points (250 px/s, i.e. one sample
/// every 4ms at 1px spacing, roughly a 250Hz tablet). Darkly's stabilizer
/// reads `time_ms`, so feeding all zeros gives it no cadence to work with.
const PEN_SPEED_PX_PER_MS: f64 = 0.25;

/// How much of `render_async`'s progress is drawing strokes.
const STROKES_SHARE: f32 = 0.85;

/// How many strokes to draw between sending them to the GPU (see
/// `catch_up`). In a browser, where each send waits for the GPU, it's also how
/// often a render lets go of the thread.
#[cfg(not(target_arch = "wasm32"))]
const SUBMIT_EVERY_STROKES: u32 = 800;
#[cfg(target_arch = "wasm32")]
const SUBMIT_EVERY_STROKES: u32 = 400;

/// The largest canvas Darkly takes, across or down.
const MAX_CANVAS_PX: f32 = 8192.0;

/// Output pixels rendered past a tile's edges when supersampling, for the
/// filter back down to read: Lanczos-3 reaches 3 output pixels.
const BLEED_PX: i64 = 4;

/// What draws strokes.
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
pub enum StrokesBy {
    /// `tiles`, many at a time: the quick way, in brushes it has one for,
    /// which can't be told from Darkly's, though it isn't the same to the
    /// pixel.
    #[default]
    Tiles,
    /// `tiles`, with every stroke the same as Darkly draws it.
    ExactTiles,
    /// Darkly's engine, one at a time.
    Darkly,
}

/// Render a canvas with Darkly at `scale` pixels per canvas unit (brushes
/// included: their sizes are in units too).
///
/// The image covers the canvas's bounds, or for a tile of a page (see
/// `Frame`) its share of the page's pixels: tiles render on the grid of a
/// render of the whole page, strokes reaching in from outside included, so
/// they fit together into exactly that render.
///
/// With `supersample` > 1 the canvas is rendered at that multiple of the
/// size (brushes included), or as near as Darkly's largest canvas allows, and
/// filtered back down, which smooths the aliasing Darkly produces for brush
/// marks thinner than about a pixel.
///
/// Strokes are drawn by `by`, where it can draw them, and the rest by
/// Darkly's engine.
///
/// Each stroke is drawn with its own brush; panics if a stroke has none.
#[cfg(not(target_arch = "wasm32"))]
pub fn render(canvas: &Canvas, engine: &mut DarklyEngine, scale: f32, supersample: f32, by: StrokesBy) -> ImageBuffer<Rgba<u8>, Vec<u8>> {
    block_on(render_async(canvas, engine, scale, supersample, by, &mut |_| {}))
        .unwrap_or_else(|e| panic!("{}", e))
}

/// `render`, giving the GPU time as it goes (see `wait_for_gpu`), with
/// `progress` called with how far through it is, from 0 to 1: drawing the
/// strokes takes it to `STROKES_SHARE`, reading back and filtering the rest.
/// Fails if the GPU does (see `gpu_failure`).
pub async fn render_async(canvas: &Canvas, engine: &mut DarklyEngine, scale: f32, supersample: f32, by: StrokesBy, progress: &mut dyn FnMut(f32)) -> Result<ImageBuffer<Rgba<u8>, Vec<u8>>, String> {
    let rendered = render_started(canvas, engine, scale, supersample, by, progress).await?.image().await?;
    progress(1.0);
    Ok(rendered)
}

/// A canvas's render, ready or on its way back from the GPU.
pub enum Rendered {
    Ready(ImageBuffer<Rgba<u8>, Vec<u8>>),
    Reading(Readback),
}

impl Rendered {
    /// The image, once it's back. Fails if the GPU does.
    pub async fn image(self) -> Result<ImageBuffer<Rgba<u8>, Vec<u8>>, String> {
        match self {
            Rendered::Ready(image) => Ok(image),
            Rendered::Reading(readback) => readback.image().await,
        }
    }
}

/// `render_async` up to its strokes being drawn and the GPU being sent the
/// rest: the image comes back while the CPU gets on with the next thing.
/// `progress` goes up to `STROKES_SHARE`.
pub async fn render_started(canvas: &Canvas, engine: &mut DarklyEngine, scale: f32, supersample: f32, by: StrokesBy, progress: &mut dyn FnMut(f32)) -> Result<Rendered, String> {
    // The page this canvas is (a tile of), as its own render would size it.
    let (page_origin, extents, tile) = match canvas.frame() {
        Some(frame) => (frame.page.mins, frame.page_extents(), Some(frame)),
        None => (canvas.bounds().mins, canvas.render_extents(), None),
    };
    let size = (((extents.x * scale) as u32).max(1), ((extents.y * scale) as u32).max(1));
    // Fractional factors are fine: the render rounds to whole pixels, and
    // the filter scales back down by any ratio. One that would take a tile
    // past Darkly's largest canvas, with its bleed, stops short of it, the
    // same for all a page's tiles.
    let (columns, rows) = tile.map_or((1, 1), |frame| (frame.columns, frame.rows));
    let largest = size.0.div_ceil(columns).max(size.1.div_ceil(rows)) as f32 + (2 * BLEED_PX + 2) as f32;
    let k = supersample.min(MAX_CANVAS_PX / largest).max(1.0);
    let render_size = ((size.0 as f32 * k).round() as u32, (size.1 as f32 * k).round() as u32);
    let k = (render_size.0 as f64 / size.0 as f64, render_size.1 as f64 / size.1 as f64);
    // Render pixels per canvas unit.
    let ratio = Vec2::new(render_size.0 as f32 / extents.x, render_size.1 as f32 / extents.y);
    let [x0, y0, x1, y1] = tile.map_or([0, 0, size.0, size.1], |frame| frame.pixels(size)).map(|v| v as i64);
    let supersampled = k != (1.0, 1.0);
    let bleed = if supersampled { BLEED_PX } else { 0 };
    // The render pixels covering the tile and its bleed.
    let rx0 = ((x0 - bleed) as f64 * k.0).floor() as i64;
    let ry0 = ((y0 - bleed) as f64 * k.1).floor() as i64;
    let rx1 = ((x1 + bleed) as f64 * k.0).ceil() as i64;
    let ry1 = ((y1 + bleed) as f64 * k.1).ceil() as i64;
    resize_canvas(engine, (rx1 - rx0) as u32, (ry1 - ry0) as u32);
    let down = supersampled.then(|| Down { src_origin: (rx0, ry0), k, out_origin: (x0, y0), out_size: ((x1 - x0) as u32, (y1 - y0) as u32) });
    let view = View { page_origin, offset: (rx0 as f32, ry0 as f32), ratio, brush_scale: scale * k.0.max(k.1) as f32 };
    if by != StrokesBy::Darkly && let Some(rendered) = render_canvas(canvas, engine, view, down.as_ref(), by, progress).await? {
        return Ok(rendered);
    }
    Ok(render_canvas(canvas, engine, view, down.as_ref(), StrokesBy::Darkly, progress).await?.expect("Darkly draws whatever it's given"))
}

/// The Lanczos-3 kernel.
fn lanczos3(t: f64) -> f64 {
    if t == 0.0 {
        1.0
    } else if t.abs() < 3.0 {
        let pt = std::f64::consts::PI * t;
        3.0 * pt.sin() * (pt / 3.0).sin() / (pt * pt)
    } else {
        0.0
    }
}

/// For each of `count` output pixels from `out_origin`, the first source
/// pixel its filter reads and the weights. Output pixel `x` covers source
/// pixels `x * k` to `(x + 1) * k`, both counted from the page's corner;
/// the source starts at `src_origin`. Pixels past the source are
/// transparent, but still count in the weights' total.
pub(crate) fn filter_weights(out_origin: i64, count: u32, k: f64, src_origin: i64) -> Vec<(i64, Vec<f32>)> {
    (0..count as i64).map(|j| {
        let center = (out_origin + j) as f64 * k + k / 2.0 - src_origin as f64;
        let (first, last) = ((center - 3.0 * k).floor() as i64, (center + 3.0 * k).ceil() as i64);
        let weights: Vec<f64> = (first..=last).map(|i| lanczos3((i as f64 + 0.5 - center) / k)).collect();
        let total: f64 = weights.iter().sum();
        (first, weights.into_iter().map(|w| (w / total) as f32).collect())
    }).collect()
}

/// Filter a supersampled render down to output pixels with Lanczos-3, in
/// premultiplied alpha so the transparent background's color doesn't bleed
/// into stroke edges. `src` holds the render pixels from `src_origin` on a
/// grid `k` times as fine as the output's; the result is the output pixels
/// from `out_origin`, `out_size` of them. Both are counted from the page's
/// corner, so tiles of a page filter exactly as the whole page would.
fn downsample(src: &ImageBuffer<Rgba<u8>, Vec<u8>>, src_origin: (i64, i64), k: (f64, f64), out_origin: (i64, i64), out_size: (u32, u32)) -> ImageBuffer<Rgba<u8>, Vec<u8>> {
    let (sw, sh) = (src.width() as usize, src.height() as usize);
    let columns = filter_weights(out_origin.0, out_size.0, k.0, src_origin.0);
    let rows = filter_weights(out_origin.1, out_size.1, k.1, src_origin.1);
    let width = out_size.0 as usize;
    // Across first, every source row to output columns; a row with no ink
    // stays clear, and most are on a page of writing, more the finer it's drawn...
    let mut across = vec![[0.0f32; 4]; width * sh];
    let inked: Vec<bool> = across.par_chunks_mut(width.max(1)).zip(src.as_raw().par_chunks(sw * 4)).map_init(Vec::new, |row, (out, texels)| {
        if texels.chunks_exact(4).all(|p| p[3] == 0) {
            return false;
        }
        row.clear();
        row.extend(texels.chunks_exact(4).map(|p| {
            let [r, g, b, a] = [p[0], p[1], p[2], p[3]].map(|v| v as f32 / 255.0);
            [r * a, g * a, b * a, a]
        }));
        for (out, (first, weights)) in out.iter_mut().zip(&columns) {
            let mut sum = [0.0f32; 4];
            let skip = (-first).clamp(0, weights.len() as i64) as usize;
            for (p, w) in row[(first + skip as i64).min(sw as i64) as usize..].iter().zip(&weights[skip..]) {
                for c in 0..4 {
                    sum[c] += p[c] * w;
                }
            }
            *out = sum;
        }
        true
    }).collect();
    // ...then down.
    let mut pixels = vec![0u8; width * out_size.1 as usize * 4];
    pixels.par_chunks_mut((width * 4).max(1)).zip(&rows).for_each_init(|| vec![[0.0f32; 4]; width], |sums, (out, (first, weights))| {
        sums.fill([0.0; 4]);
        let mut any = false;
        for (i, w) in weights.iter().enumerate() {
            let y = first + i as i64;
            if (0..sh as i64).contains(&y) && inked[y as usize] {
                any = true;
                let row = &across[y as usize * width..][..width];
                for (sum, p) in sums.iter_mut().zip(row) {
                    for c in 0..4 {
                        sum[c] += p[c] * w;
                    }
                }
            }
        }
        if !any {
            return;
        }
        for (out, sum) in out.chunks_exact_mut(4).zip(sums.iter()) {
            // Lanczos overshoots slightly; clamp alpha, and color to at most alpha.
            let a = sum[3].clamp(0.0, 1.0);
            let unpremultiply = |c: f32| if a > 0.0 { (c.clamp(0.0, a) / a * 255.0).round() as u8 } else { 0 };
            out.copy_from_slice(&[unpremultiply(sum[0]), unpremultiply(sum[1]), unpremultiply(sum[2]), (a * 255.0).round() as u8]);
        }
    });
    ImageBuffer::from_raw(out_size.0, out_size.1, pixels).expect("one pixel per output position")
}

/// Render a canvas into the engine's current canvas size, which shows `view`
/// of it. Strokes that can't reach it are skipped.
///
/// Darkly draws a stroke in one colour, so strokes with a gradient are drawn
/// in white on a layer of their own (with any strokes next to them sharing
/// the gradient), then coloured pixel by pixel and laid over what's below.
/// Fills aren't Darkly's: their pixels are worked out on the CPU (see
/// `fill::raster`) and laid over what's below in turn. Brushes that move ink
/// (Smudge, Blur) don't reach across those layers.
///
/// The render is filtered down by `down` if given (see `downsample`). The
/// passes are put together and filtered on the GPU (`gpu_pixels`), and on
/// the CPU only for a render too big for that, or with `JOURNAL_CPU_PIXELS`
/// set. Unless `by` is Darkly, strokes are drawn in tiles, their passes laid
/// straight onto the ones before (see `tiles`): `None` if there are more in
/// one than the GPU can take, when it's all to be done again without.
async fn render_canvas(canvas: &Canvas, engine: &mut DarklyEngine, view: View, down: Option<&Down>, by: StrokesBy, progress: &mut dyn FnMut(f32)) -> Result<Option<Rendered>, String> {
    let View { page_origin, offset, ratio, brush_scale } = view;
    let size = engine.canvas_dimensions();
    let origin = view.grid().origin;
    let view_max = origin + Vec2::new(size.0 as f32 / ratio.x, size.1 as f32 / ratio.y);
    let strokes: Vec<(&ColoredStroke, u32)> = canvas.strokes().iter().zip(canvas.stroke_seeds())
        .filter(|(stroke, _)| Canvas::stroke_reaches(stroke, origin, view_max, 0.0))
        .collect();
    let cpu = std::env::var_os("JOURNAL_CPU_PIXELS").is_some();
    let mut layers = if cpu { None } else { Layers::new(engine) };
    let mut tiles = (by != StrokesBy::Darkly && layers.is_some()).then(|| Tiles::new(engine, view, by == StrokesBy::Tiles));
    let mut pen = Pen { engine, view, loaded: None, loaded_size: None, drawn: 0, warned_colors: HashSet::new(), warned_saturation: HashSet::new() };
    let mut rendered: Option<Placed> = None;
    let mut passes = 0;
    let mut done = 0;
    let all: Vec<_> = strokes.chunk_by(|a, b| a.0.fill.is_some() == b.0.fill.is_some()
        && (a.0.fill.is_some() || a.0.style.color.gradient() == b.0.style.color.gradient())).collect();
    let mut next = 0;
    while let Some(&pass) = all.get(next) {
        if let (Some(tiles), Some(layers)) = (&mut tiles, &mut layers) {
            let run = &all[next..next + all[next..].iter().take_while(|pass| tiles.takes(pass)).count()];
            if !run.is_empty() {
                for (stroke, _) in run.iter().copied().flatten().filter(|(stroke, _)| stroke.fill.is_none()) {
                    pen.check(stroke, stroke.style.color.gradient().is_some());
                }
                let drawn = tiles.draw(pen.engine, layers, run, &mut |drawn| progress(STROKES_SHARE * (done + drawn) as f32 / strokes.len() as f32)).await?;
                if !drawn {
                    return Ok(None);
                }
                done += run.iter().map(|pass| pass.len()).sum::<usize>();
                passes += run.len();
                next += run.len();
                continue;
            }
        }
        next += 1;
        if pass[0].0.fill.is_some() {
            for &(stroke, seed) in pass {
                if let Some(placed) = fill_pixels(stroke, seed, view.grid(), size) {
                    match layers.as_mut() {
                        Some(layers) => layers.place(pen.engine, &placed),
                        None => {
                            let below = rendered.get_or_insert_with(|| Placed { image: image::RgbaImage::new(size.0, size.1), at: (0, 0) });
                            compose::draw(below, &placed, compose::over);
                        }
                    }
                }
                done += 1;
                progress(STROKES_SHARE * done as f32 / strokes.len() as f32);
            }
            continue;
        }
        let PassColour { gradient, near } = PassColour::new(pass, brush_scale);
        let layer = pen.engine.add_raster_layer(None);
        let mut along = Vec::new();
        for &(stroke, seed) in pass {
            let traces = pen.draw(layer, stroke, seed, gradient.is_some()).await?;
            done += 1;
            progress(STROKES_SHARE * done as f32 / strokes.len() as f32);
            if let Some(g) = gradient.filter(|_| near.is_some()) {
                along.extend(coloured_from(&traces, g));
            }
        }
        passes += 1;
        if let Some(layers) = layers.as_mut() {
            layers.add(pen.engine, gradient.map(|gradient| {
                let along = near.map(|reach| PackedAlong::new(&along, reach, gradient));
                Colorize { gradient, view, along }
            }));
            pen.engine.remove_layer(layer).expect("Failed to remove layer");
            continue;
        }
        let mut image = export(pen.engine, layer).await?;
        if let Some(gradient) = gradient {
            let to_canvas = |x: f32, y: f32| page_origin + Vec2::new((x + offset.0) / ratio.x, (y + offset.1) / ratio.y);
            let along = near.map(|reach| Along::new(along, reach));
            colorize(&mut image, gradient, to_canvas, along.as_ref());
        }
        let image = Placed { image, at: (0, 0) };
        match &mut rendered {
            None => rendered = Some(image),
            Some(below) => compose::draw(below, &image, compose::over),
        }
    }
    if let Some(mut layers) = layers {
        // Nothing reaches it: an empty render.
        if passes == 0 {
            let layer = pen.engine.add_raster_layer(None);
            layers.add(pen.engine, None);
            pen.engine.remove_layer(layer).expect("Failed to remove layer");
        }
        return Ok(Some(Rendered::Reading(layers.finish(pen.engine, down))));
    }
    let rendered = match rendered {
        Some(rendered) => rendered.image,
        // Nothing reaches it: an empty render.
        None => {
            let layer = pen.engine.add_raster_layer(None);
            export(pen.engine, layer).await?
        }
    };
    Ok(Some(Rendered::Ready(match down {
        Some(d) => downsample(&rendered, d.src_origin, d.k, d.out_origin, d.out_size),
        None => rendered,
    })))
}

/// How a pass of strokes is coloured once they're drawn, in white, if it is.
pub(crate) struct PassColour<'a> {
    pub gradient: Option<&'a Gradient>,
    /// How far across its strokes are, at most, if a pixel's colour depends
    /// on which is nearest it, and where along it.
    pub near: Option<f32>,
}

impl<'a> PassColour<'a> {
    pub fn new(pass: &[(&'a ColoredStroke, u32)], brush_scale: f32) -> PassColour<'a> {
        // (Fills are never drawn in white.)
        let gradient = pass[0].0.style.color.gradient().filter(|_| pass[0].0.fill.is_none());
        // A gradient across the canvas only needs its strokes' points to
        // find their colours' jitter.
        let near = gradient.filter(|g| g.per_stroke() || pass.iter().any(|(stroke, _)| stroke.style.color_jitter.is_some()))
            .map(|_| pass.iter().map(|(stroke, _)| stroke_brush(stroke).size * brush_scale).fold(0.0, f32::max));
        PassColour { gradient, near }
    }
}

/// A fill's pixels in a render of `size` pixels on `grid`.
fn fill_pixels(stroke: &ColoredStroke, seed: u32, grid: Grid, size: (u32, u32)) -> Option<Placed> {
    let fill = stroke.fill.as_ref()?;
    let (rings, top, bottom) = fill_rings(stroke, grid);
    fill::raster(&rings, fill, seed, size, grid, |p| stroke.style.fill_colour_at(p, top, bottom))
}

/// A fill's shape as rings of points, near enough together for `grid`, and
/// its top and bottom.
pub(crate) fn fill_rings(stroke: &ColoredStroke, grid: Grid) -> (Vec<Vec<Vec2>>, f32, f32) {
    let rings: Vec<Vec<Vec2>> = stroke.path.flattened(0.1 / grid.ratio.x.max(grid.ratio.y)).into_iter().map(|(points, _)| points).collect();
    let (top, bottom) = rings.iter().flatten().fold((f32::MAX, f32::MIN), |(top, bottom), p| (top.min(p.y), bottom.max(p.y)));
    (rings, top, bottom)
}

/// How a render sees its canvas: the pixels from `offset` on of a render of
/// the page at `page_origin`, with `ratio` pixels per unit across and down
/// and brushes `brush_scale` times their size.
#[derive(Clone, Copy)]
pub(crate) struct View {
    pub page_origin: Vec2,
    pub offset: (f32, f32),
    pub ratio: Vec2,
    pub brush_scale: f32,
}

impl View {
    /// Where its pixels are on the canvas.
    pub fn grid(&self) -> Grid {
        let View { page_origin, offset, ratio, .. } = *self;
        Grid { origin: page_origin + Vec2::new(offset.0 / ratio.x, offset.1 / ratio.y), ratio }
    }
}

/// One subpath of a stroke, as its pen draws it.
pub(crate) struct Trace {
    /// What its brush's random texture is made from.
    pub seed: u32,
    /// The colour it's drawn in: white, if it's to be coloured after.
    pub colour: [f32; 4],
    /// How its colour is jittered (already in `colour`, unless it's white).
    pub shift: Shift,
    pub points: Vec<TracePoint>,
}

/// A point the pen passes, `SAMPLE_SPACING_PX` on from the last.
#[derive(Clone, Copy)]
pub(crate) struct TracePoint {
    /// Where it is, in render pixels.
    pub at: Vec2,
    pub pressure: f32,
    /// How strong its ink is, if its pen runs dry: on its pressure already,
    /// and for its opacity.
    pub strength: f32,
    /// How far along its subpath it is, and how far down the whole path,
    /// from 0 to 1.
    pub along: f32,
    pub down: f32,
}

/// When the pen passes a trace's point `i`.
pub(crate) fn time_ms(i: usize) -> f64 {
    i as f64 * SAMPLE_SPACING_PX as f64 / PEN_SPEED_PX_PER_MS
}

/// How many subpaths a stroke needs before threads share them out.
const MANY_SUBPATHS: usize = 32;

/// `each` of some subpaths, with which it is, by several threads at once if
/// there are a lot of them.
fn of_each<T: Send, R: Send>(subpaths: Vec<T>, each: impl Fn(usize, T) -> R + Sync) -> Vec<R> {
    if subpaths.len() < MANY_SUBPATHS {
        return subpaths.into_iter().enumerate().map(|(i, subpath)| each(i, subpath)).collect();
    }
    subpaths.into_par_iter().enumerate().with_min_len(MANY_SUBPATHS / 4).map(|(i, subpath)| each(i, subpath)).collect()
}

/// What a stroke's drawn in, before any jitter: white if `white`, and black
/// if its colour can't be read (`Pen::check` says so).
fn stroke_colour(style: &StrokeStyle, white: bool) -> [f32; 4] {
    if white { [1.0; 4] } else { style.rgba().unwrap_or([0.0, 0.0, 0.0, 1.0]) }
}

/// A stroke's subpaths as its pen draws them, in white if `white` (to be
/// coloured after), and otherwise each in its own jittered colour.
pub(crate) fn trace(stroke: &ColoredStroke, seed: u32, white: bool, view: &View) -> Vec<Trace> {
    let ColoredStroke { path, style, .. } = stroke;
    let brush = stroke_brush(stroke);
    let pressure_range = brush.max_pressure - brush.min_pressure;
    let colour = stroke_colour(style, white);
    let sample_spacing = SAMPLE_SPACING_PX / view.ratio.x.max(view.ratio.y);
    let reach = |(top, bottom): (f32, f32), (above, below): (f32, f32)| (top.min(above), bottom.max(below));
    let nowhere = (f32::MAX, f32::MIN);
    let (substrokes, reaches): (Vec<Vec<CurveSample>>, Vec<_>) = of_each(path.to_substrokes(), |_, subpath| {
        let samples = subpath.get_point_samples(sample_spacing);
        let reaches = samples.iter().map(|s| (s.point.y, s.point.y)).fold(nowhere, reach);
        (samples, reaches)
    }).into_iter().unzip();
    // The whole path's top and bottom, which it pools toward and its
    // vertical gradient runs between.
    let (top, bottom) = reaches.into_iter().fold(nowhere, reach);
    // How strong its ink is along it, if its pen runs dry: its pressure
    // and opacity both.
    let ink = InkAlong::new(stroke.ink, &substrokes);
    of_each(substrokes, |subpath, samples| {
        // In a picture, each substroke is the picture's colour halfway
        // along it.
        let colour = match &style.color {
            StrokeColor::Image(paint) if !white => paint.stroke_colour(samples.iter().map(|s| s.point)),
            _ => colour,
        };
        // Darkly seeds each stroke's random brush texture from the wall
        // clock by default; numbering the strokes instead makes renders
        // reproducible while keeping neighbouring strokes distinct. (A
        // tile's strokes keep their numbers from the whole page.)
        let seed = seed.wrapping_add(subpath as u32);
        let variation = brush.variation(seed);
        let shift = style.color_jitter.map_or([0.0; 3], |j| j.shift(subpath));
        let sample_count = samples.len();
        let mut distance = 0.0;
        let mut last = samples.first().map(|s| s.point);
        let points = samples.into_iter().enumerate().map(|(i, CurveSample { point, normal, .. })| {
            distance += last.map_or(0.0, |l| l.distance(point));
            last = Some(point);
            let t_param = i as f32 / sample_count as f32;
            let strength = ink.at(subpath, distance);
            let pressure = (brush.pressure_profile.at(t_param, normal) * pressure_range + brush.min_pressure)
                * brush.pooling(point.y, top, bottom)
                * variation.as_ref().map_or(1.0, |v| v.at(distance))
                * strength;
            // Where it is in the whole page's render, less the offset:
            // a whole number, so a tile's strokes land exactly where the
            // page's would.
            let at = Vec2::new((point.x - view.page_origin.x) * view.ratio.x - view.offset.0,
                (point.y - view.page_origin.y) * view.ratio.y - view.offset.1);
            let down = if bottom > top { (point.y - top) / (bottom - top) } else { 0.5 };
            TracePoint { at, pressure, strength, along: i as f32 / (sample_count - 1).max(1) as f32, down }
        }).collect();
        Trace { seed, colour: if white { colour } else { shifted(colour, shift) }, shift, points }
    })
}

/// The points a stroke is coloured from, in a gradient laid over it (or for
/// its jitter): each with how far through the gradient it is, and how its
/// subpath's colour is jittered.
pub(crate) fn coloured_from<'a>(traces: &'a [Trace], gradient: &Gradient) -> impl Iterator<Item = (Vec2, f32, Shift)> + use<'a> {
    let vertical = gradient.kind == GradientKind::Vertical;
    traces.iter().flat_map(move |trace| trace.points.iter().map(move |p| (p.at, if vertical { p.down } else { p.along }, trace.shift)))
}

/// The brush a stroke's drawn with.
pub(crate) fn stroke_brush(stroke: &ColoredStroke) -> &Brush {
    stroke.style.brush.as_ref().expect("Darkly strokes need a brush (rhai stroke styles always have one)")
}

/// Draws strokes into the engine, keeping track of the brush it has
/// loaded and what it's warned about.
struct Pen<'a> {
    engine: &'a mut DarklyEngine,
    view: View,
    /// Only reload the brush / reset its size when they change between
    /// strokes.
    loaded: Option<Arc<BrushGraph>>,
    loaded_size: Option<f32>,
    drawn: u32,
    warned_colors: HashSet<String>,
    warned_saturation: HashSet<(String, u32)>,
}

impl Pen<'_> {
    /// Say what a stroke's settings ask for that it won't get, once each.
    fn check(&mut self, stroke: &ColoredStroke, white: bool) {
        let brush = stroke_brush(stroke);
        // Past pressure 1, ink gets no stronger, so pooling and variation
        // do nothing there unless the brush's marks go on widening.
        let peak_pressure = brush.max_pressure * brush.heaviest();
        if peak_pressure > 1.0 && !brush.graph.widens_past_full() && self.warned_saturation.insert((brush.name().to_string(), peak_pressure.to_bits())) {
            eprintln!(
                "warning: strokes with brush '{}' (pressure {}-{}, pooled and varied up to {:.2}x) reach pressure {:.2}, but this brush gets no heavier past 1, so their heaviest parts look the same",
                brush.name(), brush.min_pressure, brush.max_pressure, brush.heaviest(), peak_pressure,
            );
        }
        if !white
            && let Err(err) = stroke.style.rgba()
            && let StrokeColor::Solid(color) = &stroke.style.color
            && self.warned_colors.insert(color.clone()) {
            eprintln!("{}; drawing in black.", err);
        }
    }

    /// Draw a stroke on `layer`, in white if `white` (to be coloured
    /// after), and give back its subpaths.
    async fn draw(&mut self, layer: LayerId, stroke: &ColoredStroke, seed: u32, white: bool) -> Result<Vec<Trace>, String> {
        let brush = stroke_brush(stroke);
        if self.loaded.as_ref().is_none_or(|loaded| !Arc::ptr_eq(loaded, &brush.graph) && **loaded != *brush.graph) {
            self.engine.set_brush_graph(&brush.graph.graph_at(self.view.brush_scale))
                .unwrap_or_else(|e| panic!("Failed to load brush '{}': {}", brush.name(), e));
            self.loaded = Some(brush.graph.clone());
            self.loaded_size = None;
            // Stabilization smooths a hand's jitter, and these points are
            // already smooth curves. Darkly also tunes it to screen pixels,
            // which on a headless engine smooths glyph-sized strokes into
            // short straight lines.
            self.engine.brush_set_exposed_port("brush_settings", "stabilize", 0.0)
                .unwrap_or_else(|e| panic!("Unable to turn off stabilization for brush '{}': {}", brush.name(), e));
        }
        let size = brush.size * self.view.brush_scale;
        if self.loaded_size != Some(size) {
            self.engine.brush_set_exposed_port("brush_settings", "size", size).expect("Unable to set brush size");
            self.loaded_size = Some(size);
        }
        self.check(stroke, white);
        let traces = trace(stroke, seed, white, &self.view);
        for Trace { seed, colour: [cr, cg, cb, ca], points, .. } in &traces {
            self.engine.set_stroke_seed(Some(*seed));
            self.drawn = self.drawn.wrapping_add(1);
            // One Darkly stroke per substroke. With no frame drawn between
            // its points, Darkly draws the whole stroke at once when it ends.
            self.engine.begin_stroke(layer).expect("begin_stroke failed");
            for (i, point) in points.iter().enumerate() {
                self.engine.stroke_to(StrokeOp::BrushStroke {
                    x: point.at.x,
                    y: point.at.y,
                    pressure: point.pressure,
                    x_tilt: 0.0,
                    y_tilt: 0.0,
                    rotation: 0.0,
                    tangential_pressure: 0.0,
                    time_ms: time_ms(i),
                    cr: *cr,
                    cg: *cg,
                    cb: *cb,
                    ca: ca * point.strength,
                });
            }
            self.engine.end_stroke();
            if self.drawn.is_multiple_of(SUBMIT_EVERY_STROKES) {
                catch_up(self.engine).await?;
            }
        }
        Ok(traces)
    }
}

/// Composite the document and read back `layer`'s render, then remove the
/// layer.
async fn export(engine: &mut DarklyEngine, layer: LayerId) -> Result<ImageBuffer<Rgba<u8>, Vec<u8>>, String> {
    // Composite the document to the surface. Call once per frame; the arg is the
    // animation clock in seconds (drives time-based veils). Returns whether it drew.
    engine.start_export();
    loop {
        engine.render(0.0);
        match engine.poll_export_result() {
            Some(ExportImageResult { width, height, rgba }) => {
                let buff: ImageBuffer<Rgba<u8>, Vec<u8>> = ImageBuffer::from_raw(width, height, rgba)
                    .expect("could not build image buffer");
                engine.remove_layer(layer).expect("Failed to remove layer");
                return Ok(buff);
            }
            None => {
                wait_for_gpu().await;
                gpu_failure()?;
            }
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    /// A render's worth of pixels from `origin`: a pattern defined on the
    /// whole page's render grid.
    fn pattern(origin: (i64, i64), size: (u32, u32)) -> ImageBuffer<Rgba<u8>, Vec<u8>> {
        ImageBuffer::from_fn(size.0, size.1, |x, y| {
            let (gx, gy) = (origin.0 + x as i64, origin.1 + y as i64);
            if (0..39).contains(&gx) && (0..30).contains(&gy) {
                Rgba([(gx * 7 % 256) as u8, (gy * 11 % 256) as u8, 90, ((gx * gy) % 200 + 55) as u8])
            } else {
                Rgba([0, 0, 0, 0])
            }
        })
    }

    #[test]
    fn tiles_downsample_exactly_as_the_whole_page() {
        // A page 26 x 20 output pixels, rendered 1.5 times as fine (the
        // pattern covers it, 39 x 30), filtered down whole and in tiles.
        let k = (1.5, 1.5);
        let whole = downsample(&pattern((0, 0), (39, 30)), (0, 0), k, (0, 0), (26, 20));
        for (x0, y0, x1, y1) in [(0, 0, 9, 7), (9, 0, 26, 7), (0, 7, 13, 20), (13, 7, 26, 20)] {
            let (rx0, ry0) = (((x0 - BLEED_PX) as f64 * k.0).floor() as i64, ((y0 - BLEED_PX) as f64 * k.1).floor() as i64);
            let (rx1, ry1) = (((x1 + BLEED_PX) as f64 * k.0).ceil() as i64, ((y1 + BLEED_PX) as f64 * k.1).ceil() as i64);
            let src = pattern((rx0, ry0), ((rx1 - rx0) as u32, (ry1 - ry0) as u32));
            let tile = downsample(&src, (rx0, ry0), k, (x0, y0), ((x1 - x0) as u32, (y1 - y0) as u32));
            for (x, y, p) in tile.enumerate_pixels() {
                assert_eq!(p, whole.get_pixel(x + x0 as u32, y + y0 as u32), "tile at {},{}: pixel {},{}", x0, y0, x, y);
            }
        }
    }

    #[test]
    fn downsampling_keeps_flat_color() {
        let src = ImageBuffer::from_pixel(30, 30, Rgba([200, 100, 50, 255]));
        let out = downsample(&src, (0, 0), (1.5, 1.5), (0, 0), (20, 20));
        // Away from the edges, where the transparency past them reaches.
        for y in 4..16 {
            for x in 4..16 {
                assert_eq!(out.get_pixel(x, y), &Rgba([200, 100, 50, 255]));
            }
        }
    }
}
