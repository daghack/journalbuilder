//! What's happened to a page (`damage`), worked on the GPU: the same effects,
//! step for step, in WGSL on Darkly's own device. A page's ink goes up once
//! and stays there with its paper, in half floats, while each effect is
//! worked on them in turn; then the page is put together and comes back.
//!
//! What's no work for a GPU is still done on the CPU, by the same code as
//! `damage` runs: filling outlines in, where a crumple's folds and stains
//! fall, and finding the scraps that fires and tears cut loose (for which
//! what's gone has to come back, and go up again if there are any).
//!
//! It looks the same as the CPU's, but isn't the same to the byte: the noise
//! is worked out in f32 rather than f64, and ink and paper aren't rounded to
//! bytes between one effect and the next. `tests/gpu_damage.rs` checks how far
//! apart they are.

use std::cell::RefCell;
use std::collections::HashMap;
use std::sync::{Arc, Mutex};

use image::RgbaImage;
use parry2d::bounding_volume::Aabb;
use parry2d::math::Vec2;

use super::compose::Placed;
use super::damage::{self, Bleed, Crumple, Deckle, Effect, Fire, Fold, Gutter, Side, Stains, Sun, Tear, Wear};
use super::darkly::DarklyEngine;
use super::gpu_pixels::{self, storage, uniform, Readback};
use super::parchment::Sheet;
use super::water::{self, Noise, Water};

/// What a pass binds, by its binding's number.
#[derive(Clone, Copy)]
enum Bound {
    Uniform(u32),
    Read(u32),
    Write(u32),
}
use Bound::{Read, Uniform, Write};

/// What of the page a pass works on.
#[derive(Clone, Copy, PartialEq)]
enum On {
    /// Nothing, only grids of its own.
    Grids,
    Ink,
    /// Its ink, its paper and how much of it is left.
    Page,
}

/// A shader over some pixels.
struct Pass {
    entry: &'static str,
    source: &'static str,
    /// What it binds of its own, in order.
    own: &'static [Bound],
    on: On,
    /// How many pixels a workgroup does, across and down.
    group: (u32, u32),
}

macro_rules! shader {
    ($($file:literal),+) => { concat!($(include_str!($file)),+) };
}

/// Lines go one to an invocation, as far as they go.
const LINE: u32 = u32::MAX;

const SHEET: &str = shader!("../noise.wgsl", "../gpu_paper.wgsl", "halves.wgsl", "page.wgsl", "sheet.wgsl");
const DISTANCE: &str = include_str!("distance.wgsl");
const BLUR: &str = shader!("halves.wgsl", "blur.wgsl");
const WATER: &str = shader!("../noise.wgsl", "fbm.wgsl", "halves.wgsl", "page.wgsl", "water.wgsl");
const FIRE: &str = shader!("../noise.wgsl", "fbm.wgsl", "halves.wgsl", "page.wgsl", "fire.wgsl");
const TEAR: &str = shader!("../noise.wgsl", "fbm.wgsl", "halves.wgsl", "page.wgsl", "lines.wgsl", "tear.wgsl");
const WEAR: &str = shader!("../noise.wgsl", "fbm.wgsl", "halves.wgsl", "page.wgsl", "wear.wgsl");

static TAKE: Pass = Pass { entry: "take_main", source: shader!("halves.wgsl", "page.wgsl", "take.wgsl"), own: &[Uniform(0), Read(1), Read(2)], on: On::Page, group: (8, 8) };
static PAINT: Pass = Pass { entry: "paint_main", source: SHEET, own: &[Uniform(0), Read(1), Read(2)], on: On::Page, group: (8, 8) };
static FINISH: Pass = Pass { entry: "finish_main", source: SHEET, own: &[Uniform(0), Read(1), Read(2), Write(3)], on: On::Page, group: (8, 8) };
static BARE: Pass = Pass { entry: "bare_main", source: shader!("halves.wgsl", "page.wgsl", "bare.wgsl"), own: &[Uniform(0), Write(1)], on: On::Page, group: (8, 8) };

static COLUMNS: Pass = Pass { entry: "columns_main", source: DISTANCE, own: &[Uniform(0), Read(1), Write(2)], on: On::Grids, group: (32, LINE) };
static ROWS: Pass = Pass { entry: "rows_main", source: DISTANCE, own: &[Uniform(0), Write(2), Write(3), Write(4)], on: On::Grids, group: (32, LINE) };
static BITS: Pass = Pass { entry: "bits_main", source: DISTANCE, own: &[Uniform(0), Read(1), Write(5)], on: On::Grids, group: (8 * 32, 8) };
static BOX: Pass = Pass { entry: "box_main", source: BLUR, own: &[Uniform(0), Read(1), Write(2)], on: On::Grids, group: (32, 64) };
static DOWN: Pass = Pass { entry: "down_main", source: BLUR, own: &[Uniform(0), Read(1), Write(2)], on: On::Grids, group: (32, LINE) };

static WATER_MARK: Pass = Pass { entry: "mark_main", source: WATER, own: &[Uniform(0), Uniform(1), Read(2), Read(3), Write(4), Write(5)], on: On::Page, group: (8, 8) };
static WATER_WET: Pass = Pass { entry: "wet_main", source: WATER, own: &[Uniform(0), Uniform(1), Read(6), Read(7), Read(8), Read(9), Read(10), Read(11)], on: On::Ink, group: (8, 8) };
static BLEED: Pass = Pass { entry: "bleed_main", source: shader!("../noise.wgsl", "fbm.wgsl", "halves.wgsl", "page.wgsl", "bleed.wgsl"), own: &[Uniform(0), Uniform(1), Read(2), Read(3), Read(4)], on: On::Ink, group: (8, 8) };
static FIRE_HOLE: Pass = Pass { entry: "hole_main", source: FIRE, own: &[Uniform(0), Uniform(1), Read(2), Write(3)], on: On::Ink, group: (8, 8) };
static FIRE_SPARKS: Pass = Pass { entry: "sparks_main", source: FIRE, own: &[Uniform(0), Uniform(1), Read(2), Write(3)], on: On::Ink, group: (8, 8) };
static FIRE_SMOKE: Pass = Pass { entry: "smoke_main", source: FIRE, own: &[Uniform(1), Read(4), Read(5), Write(6)], on: On::Ink, group: (32, LINE) };
static FIRE_BURN: Pass = Pass { entry: "fire_main", source: FIRE, own: &[Uniform(0), Uniform(1), Read(4), Read(5), Read(7)], on: On::Page, group: (8, 8) };
static FOLD: Pass = Pass { entry: "fold_main", source: shader!("../noise.wgsl", "fbm.wgsl", "halves.wgsl", "page.wgsl", "lines.wgsl", "fold.wgsl"), own: &[Uniform(0), Uniform(1), Read(2), Read(3)], on: On::Page, group: (8, 8) };
static CRUMPLE: Pass = Pass { entry: "crumple_main", source: shader!("../noise.wgsl", "fbm.wgsl", "halves.wgsl", "page.wgsl", "crumple.wgsl"), own: &[Uniform(0), Uniform(1)], on: On::Page, group: (8, 8) };
static TEAR_GAP: Pass = Pass { entry: "gap_main", source: TEAR, own: &[Uniform(0), Uniform(1), Read(2), Read(3), Read(4), Write(5)], on: On::Ink, group: (8, 8) };
static TEAR_EDGE: Pass = Pass { entry: "tear_main", source: TEAR, own: &[Uniform(0), Uniform(1), Read(2), Read(3), Read(4), Read(6)], on: On::Page, group: (8, 8) };
static SUN: Pass = Pass { entry: "sun_main", source: shader!("../noise.wgsl", "fbm.wgsl", "halves.wgsl", "page.wgsl", "sun.wgsl"), own: &[Uniform(0), Uniform(1), Read(2)], on: On::Page, group: (8, 8) };
static WEAR_NEAR: Pass = Pass { entry: "near_main", source: WEAR, own: &[Uniform(1), Write(2)], on: On::Ink, group: (8, 8) };
static WEAR_WORN: Pass = Pass { entry: "wear_main", source: WEAR, own: &[Uniform(0), Uniform(1), Read(3)], on: On::Ink, group: (8, 8) };
static STAINS: Pass = Pass { entry: "stains_main", source: shader!("../noise.wgsl", "fbm.wgsl", "halves.wgsl", "page.wgsl", "stains.wgsl"), own: &[Uniform(0), Uniform(1), Read(2)], on: On::Page, group: (8, 8) };
static GUTTER: Pass = Pass { entry: "gutter_main", source: shader!("halves.wgsl", "page.wgsl", "gutter.wgsl"), own: &[Uniform(0)], on: On::Page, group: (8, 8) };
static DECKLE: Pass = Pass { entry: "deckle_main", source: shader!("../noise.wgsl", "fbm.wgsl", "halves.wgsl", "page.wgsl", "deckle.wgsl"), own: &[Uniform(0), Uniform(1)], on: On::Page, group: (8, 8) };

/// The passes `effect` takes.
fn passes(effect: &Effect) -> Vec<&'static Pass> {
    match effect {
        Effect::Water(_) => vec![&COLUMNS, &ROWS, &BOX, &DOWN, &WATER_MARK, &WATER_WET],
        Effect::Bleed(_) => vec![&BOX, &DOWN, &BLEED],
        Effect::Fire(_) => vec![&COLUMNS, &ROWS, &BITS, &BOX, &FIRE_HOLE, &FIRE_SPARKS, &FIRE_SMOKE, &FIRE_BURN],
        Effect::Fold(_) => vec![&FOLD],
        Effect::Crumple(_) => vec![&CRUMPLE],
        Effect::Tear(_) => vec![&COLUMNS, &ROWS, &BITS, &TEAR_GAP, &TEAR_EDGE],
        Effect::Sun(_) => vec![&COLUMNS, &ROWS, &SUN],
        Effect::Wear(_) => vec![&WEAR_NEAR, &WEAR_WORN],
        Effect::Stains(_) => vec![&STAINS],
        Effect::Gutter(_) => vec![&GUTTER],
        Effect::Deckle(_) => vec![&DECKLE],
    }
}

/// A pass made ready to run.
struct Ready {
    own: wgpu::BindGroupLayout,
    pipeline: wgpu::ComputePipeline,
}

/// The passes made ready so far on a device, and how they're given the page.
struct Tools {
    device: wgpu::Device,
    ink: wgpu::BindGroupLayout,
    paper: wgpu::BindGroupLayout,
    ready: Mutex<HashMap<&'static str, Arc<Ready>>>,
}

fn layout(device: &wgpu::Device, bound: &[Bound]) -> wgpu::BindGroupLayout {
    let entries: Vec<_> = bound.iter().map(|bound| {
        let (binding, ty) = match *bound {
            Uniform(n) => (n, wgpu::BufferBindingType::Uniform),
            Read(n) => (n, wgpu::BufferBindingType::Storage { read_only: true }),
            Write(n) => (n, wgpu::BufferBindingType::Storage { read_only: false }),
        };
        wgpu::BindGroupLayoutEntry {
            binding,
            visibility: wgpu::ShaderStages::COMPUTE,
            ty: wgpu::BindingType::Buffer { ty, has_dynamic_offset: false, min_binding_size: None },
            count: None,
        }
    }).collect();
    device.create_bind_group_layout(&wgpu::BindGroupLayoutDescriptor { label: Some("journal-damage"), entries: &entries })
}

fn bind(device: &wgpu::Device, layout: &wgpu::BindGroupLayout, bound: &[Bound], buffers: &[&wgpu::Buffer]) -> wgpu::BindGroup {
    assert_eq!(bound.len(), buffers.len(), "a buffer for everything it binds");
    let entries: Vec<_> = bound.iter().zip(buffers).map(|(bound, buffer)| {
        let (Uniform(binding) | Read(binding) | Write(binding)) = *bound;
        wgpu::BindGroupEntry { binding, resource: buffer.as_entire_binding() }
    }).collect();
    device.create_bind_group(&wgpu::BindGroupDescriptor { label: Some("journal-damage"), layout, entries: &entries })
}

impl Tools {
    fn new(device: &wgpu::Device) -> Tools {
        Tools {
            device: device.clone(),
            ink: layout(device, &[Uniform(0), Write(1)]),
            paper: layout(device, &[Write(0), Write(1)]),
            ready: Mutex::default(),
        }
    }

    fn make(&self, pass: &Pass) -> Ready {
        let own = layout(&self.device, pass.own);
        let groups = match pass.on {
            On::Grids => vec![Some(&own)],
            On::Ink => vec![Some(&own), Some(&self.ink)],
            On::Page => vec![Some(&own), Some(&self.ink), Some(&self.paper)],
        };
        let module = self.device.create_shader_module(wgpu::ShaderModuleDescriptor {
            label: Some(pass.entry),
            source: wgpu::ShaderSource::Wgsl(pass.source.into()),
        });
        let layout = self.device.create_pipeline_layout(&wgpu::PipelineLayoutDescriptor { label: Some(pass.entry), bind_group_layouts: &groups, immediate_size: 0 });
        let pipeline = self.device.create_compute_pipeline(&wgpu::ComputePipelineDescriptor {
            label: Some(pass.entry),
            layout: Some(&layout),
            module: &module,
            entry_point: Some(pass.entry),
            compilation_options: Default::default(),
            cache: None,
        });
        Ready { own, pipeline }
    }

    /// Make ready what of `passes` isn't, all at the same time where there
    /// are threads to.
    fn prepare(&self, passes: &[&'static Pass]) {
        let mut missing: Vec<&'static Pass> = {
            let ready = self.ready.lock().unwrap();
            passes.iter().copied().filter(|pass| !ready.contains_key(pass.entry)).collect()
        };
        missing.sort_by_key(|pass| pass.entry);
        missing.dedup_by_key(|pass| pass.entry);
        // Not with the lock held: a thread waiting for these can be handed
        // another page in the meantime, which would wait for it forever.
        #[cfg(not(target_arch = "wasm32"))]
        let made: Vec<_> = {
            use rayon::prelude::*;
            missing.par_iter().map(|pass| (pass.entry, Arc::new(self.make(pass)))).collect()
        };
        #[cfg(target_arch = "wasm32")]
        let made: Vec<_> = missing.iter().map(|pass| (pass.entry, Arc::new(self.make(pass)))).collect();
        if !made.is_empty() {
            self.ready.lock().unwrap().extend(made);
        }
    }

    fn ready(&self, pass: &'static Pass) -> Arc<Ready> {
        self.prepare(&[pass]);
        self.ready.lock().unwrap()[pass.entry].clone()
    }
}

thread_local! {
    /// Made once per device (one engine per thread, in practice).
    static TOOLS: RefCell<Option<Arc<Tools>>> = const { RefCell::new(None) };
}

/// The GPU, to work what's happened to pages on: Darkly's own, but for any
/// thread to use.
#[derive(Clone)]
pub struct GpuDamage {
    device: wgpu::Device,
    queue: wgpu::Queue,
    tools: Arc<Tools>,
}

impl GpuDamage {
    /// On the engine's GPU, or `None` if it's to be left to the CPU
    /// (`JOURNAL_CPU_PIXELS` set).
    pub fn new(engine: &DarklyEngine) -> Option<GpuDamage> {
        if std::env::var_os("JOURNAL_CPU_PIXELS").is_some() {
            return None;
        }
        let (device, queue) = engine.wgpu();
        let tools = TOOLS.with_borrow_mut(|cached| match cached {
            Some(tools) if tools.device == *device => tools.clone(),
            _ => cached.insert(Arc::new(Tools::new(device))).clone(),
        });
        Some(GpuDamage { device: device.clone(), queue: queue.clone(), tools })
    }

    /// Make ready what `effects` take, and what's done before and after them.
    fn prepare(&self, effects: &[Effect], around: &[&'static Pass]) {
        let mut wanted = around.to_vec();
        wanted.extend(effects.iter().flat_map(passes));
        self.tools.prepare(&wanted);
    }

    /// `damage::on_parchment`, or `None` if the page is too big for the
    /// device to hold.
    pub async fn on_parchment(&self, effects: &[Effect], ink: &Placed, sheet: &Sheet, drawn_on: Option<&RgbaImage>, page: Aabb) -> Result<Option<RgbaImage>, String> {
        self.prepare(effects, &[&TAKE, &PAINT, &FINISH]);
        let Some(mut work) = Work::start(self, effects, (sheet.corner, sheet.size), page, sheet.scale, false, ink, drawn_on) else {
            return Ok(None);
        };
        let [params, tables, marks] = gpu_pixels::sheet_buffers(&self.device, sheet, (ink.at, ink.image.dimensions()));
        if drawn_on.is_none() {
            work.run(&PAINT, &[&params, &tables, &marks], sheet.size);
        }
        work.apply(effects).await?;
        let image = work.image(sheet.size);
        work.run(&FINISH, &[&params, &tables, &marks, &image], sheet.size);
        Ok(Some(work.read(&image, sheet.size).await?))
    }

    /// `damage::on_ink`, or `None` if the page is too big for the device to
    /// hold.
    pub async fn on_ink(&self, effects: &[Effect], ink: &Placed, page: Aabb, scale: f32, marks: bool) -> Result<Option<RgbaImage>, String> {
        self.prepare(effects, &[&TAKE, &BARE]);
        let size = ink.image.dimensions();
        let Some(mut work) = Work::start(self, effects, (ink.at, size), page, scale, marks, ink, None) else {
            return Ok(None);
        };
        work.apply(effects).await?;
        let image = work.image(size);
        let corner = [ink.at.0 - work.at.0, ink.at.1 - work.at.1].map(|v| v as u32);
        let cut = work.uniform(&[corner[0], corner[1], size.0, size.1]);
        work.run(&BARE, &[&cut, &image], size);
        Ok(Some(work.read(&image, size).await?))
    }
}

/// `damage::on_parchment` on `gpu`, or on the CPU if there's none or the page
/// is too big for it.
pub async fn on_parchment(gpu: Option<&GpuDamage>, effects: &[Effect], ink: &Placed, sheet: &Sheet, drawn_on: Option<RgbaImage>, page: Aabb) -> Result<RgbaImage, String> {
    if let Some(gpu) = gpu && let Some(image) = gpu.on_parchment(effects, ink, sheet, drawn_on.as_ref(), page).await? {
        return Ok(image);
    }
    Ok(damage::on_parchment(effects, ink, sheet, drawn_on, page))
}

/// `damage::on_ink` on `gpu`, or on the CPU if there's none or the page is
/// too big for it.
pub async fn on_ink(gpu: Option<&GpuDamage>, effects: &[Effect], ink: &Placed, page: Aabb, scale: f32, marks: bool) -> Result<RgbaImage, String> {
    if let Some(gpu) = gpu && let Some(image) = gpu.on_ink(effects, ink, page, scale, marks).await? {
        return Ok(image);
    }
    Ok(damage::on_ink(effects, ink, page, scale, marks))
}

/// What's inside an outline: a bit a pixel, or wherever a grid's numbers,
/// times the first, are over the second.
#[derive(Clone, Copy)]
enum Inside<'a> {
    Bits(&'a wgpu::Buffer),
    Over(&'a wgpu::Buffer, f32, f32),
}

/// A page being worked on, as `damage::Work` is on the CPU.
struct Work<'a> {
    gpu: &'a GpuDamage,
    encoder: wgpu::CommandEncoder,
    at: (i64, i64),
    size: (u32, u32),
    scale: f32,
    page: Aabb,
    inks: wgpu::Buffer,
    /// What passes on the page are given of it.
    given: [wgpu::BindGroup; 2],
    /// Grids done with, for what's next.
    spare: Vec<wgpu::Buffer>,
}

impl<'a> Work<'a> {
    /// The pixels `effects` are worked out on for `image`, a corner and size,
    /// with the ink, and any paper that's drawn on already, taken up. `None`
    /// if they're too many for the device.
    #[allow(clippy::too_many_arguments)]
    fn start(gpu: &'a GpuDamage, effects: &[Effect], image: ((i64, i64), (u32, u32)), page: Aabb, scale: f32, marks: bool, ink: &Placed, paper: Option<&RgbaImage>) -> Option<Self> {
        let (at, (w, h)) = damage::grid(effects, image, &page, scale);
        let limits = gpu.device.limits();
        let most = limits.max_storage_buffer_binding_size.min(limits.max_buffer_size);
        // (`distance.wgsl` holds two places along a row in a word.)
        let fits = |w: u64, h: u64, each: u64| w > 0 && h > 0 && w < 1 << 16 && h < 1 << 16 && w * h * each <= most;
        let image_fits = |image: &RgbaImage| fits(image.width() as u64, image.height() as u64, 4);
        if !fits(w as u64 + 1, h as u64 + 1, 8) || !image_fits(&ink.image) || !paper.is_none_or(image_fits) {
            return None;
        }
        let (n, size) = (w as u64 * h as u64, (w as u32, h as u32));
        let room = |bytes| room(&gpu.device, bytes);
        let (inks, papers, lefts) = (room(n * 8), room(n * 8), room(n * 4));
        let area = uniform(&gpu.device, "journal-damage", &[size.0, size.1, at.0 as i32 as u32, at.1 as i32 as u32, scale.to_bits(), marks as u32, 0, 0]);
        let given = [
            bind(&gpu.device, &gpu.tools.ink, &[Uniform(0), Write(1)], &[&area, &inks]),
            bind(&gpu.device, &gpu.tools.paper, &[Write(0), Write(1)], &[&papers, &lefts]),
        ];
        let encoder = gpu.device.create_command_encoder(&wgpu::CommandEncoderDescriptor { label: Some("journal-damage") });
        let mut work = Work { gpu, encoder, at, size, scale, page, inks, given, spare: Vec::new() };
        let place = |at: (i64, i64), image: (u32, u32)| [(at.0 - work.at.0) as i32 as u32, (at.1 - work.at.1) as i32 as u32, image.0, image.1];
        let paper_size = paper.map_or((0, 0), RgbaImage::dimensions);
        let images = work.uniform(&[place(ink.at, ink.image.dimensions()), place(image.0, paper_size)].concat());
        let ink = storage(&gpu.device, "journal-damage-ink", ink.image.as_raw());
        let paper = storage(&gpu.device, "journal-damage-paper", paper.map_or(&[], |paper| paper.as_raw()));
        work.run(&TAKE, &[&images, &ink, &paper], size);
        Some(work)
    }

    fn uniform(&self, words: &[u32]) -> wgpu::Buffer {
        uniform(&self.gpu.device, "journal-damage", words)
    }

    /// The noise effects seeded with `seed` are made from.
    fn noise(&self, seed: u32) -> wgpu::Buffer {
        self.uniform(&Noise::tables(seed))
    }

    /// A grid of `each` bytes a pixel for `size`, with anything in it.
    fn grid(&mut self, size: (u32, u32), each: u64) -> wgpu::Buffer {
        let bytes = size.0 as u64 * size.1 as u64 * each;
        let fits = (0..self.spare.len()).filter(|k| self.spare[*k].size() >= bytes).min_by_key(|k| self.spare[*k].size());
        match fits {
            Some(k) => self.spare.swap_remove(k),
            None => room(&self.gpu.device, bytes),
        }
    }

    /// An image to read back, just as big as it is.
    fn image(&self, size: (u32, u32)) -> wgpu::Buffer {
        room(&self.gpu.device, size.0 as u64 * size.1 as u64 * 4)
    }

    /// Run a pass over `size` pixels, with `own` for what it binds.
    fn run(&mut self, pass: &'static Pass, own: &[&wgpu::Buffer], size: (u32, u32)) {
        let ready = self.gpu.tools.ready(pass);
        let own = bind(&self.gpu.device, &ready.own, pass.own, own);
        let mut running = self.encoder.begin_compute_pass(&wgpu::ComputePassDescriptor { label: Some(pass.entry), timestamp_writes: None });
        running.set_pipeline(&ready.pipeline);
        running.set_bind_group(0, &own, &[]);
        if pass.on != On::Grids {
            running.set_bind_group(1, &self.given[0], &[]);
        }
        if pass.on == On::Page {
            running.set_bind_group(2, &self.given[1], &[]);
        }
        running.dispatch_workgroups(size.0.div_ceil(pass.group.0), size.1.div_ceil(pass.group.1), 1);
    }

    /// Send the GPU what there is so far.
    fn submit(&mut self) {
        let next = self.gpu.device.create_command_encoder(&wgpu::CommandEncoderDescriptor { label: Some("journal-damage") });
        self.gpu.queue.submit([std::mem::replace(&mut self.encoder, next).finish()]);
    }

    async fn read(&mut self, image: &wgpu::Buffer, size: (u32, u32)) -> Result<RgbaImage, String> {
        self.submit();
        Readback::start(&self.gpu.device, &self.gpu.queue, image, size).image().await
    }

    /// Which of the pixels from `corner` are inside `outlines`, a bit each.
    fn fill(&self, outlines: &[Vec<Vec2>], corner: (i64, i64), size: (u32, u32)) -> wgpu::Buffer {
        use rayon::prelude::*;
        let scale = self.scale;
        let stride = size.0.div_ceil(32) as usize;
        let mut bits = vec![0u32; stride * size.1 as usize];
        bits.par_chunks_mut(stride).enumerate().for_each(|(y, row)| {
            for (from, to) in water::spans(outlines, corner.0, corner.1 + y as i64, size.0 as usize, scale) {
                set(row, from, to);
            }
        });
        storage(&self.gpu.device, "journal-damage-bits", bytemuck::cast_slice(&bits))
    }

    /// How `distance.wgsl` is told what's inside.
    fn inside(&self, inside: Inside, size: (u32, u32)) -> wgpu::Buffer {
        let (stride, way, over) = match inside {
            Inside::Bits(_) => (size.0.div_ceil(32), 0.0, 0.0),
            Inside::Over(_, way, over) => (0, way, over),
        };
        self.uniform(&[size.0, size.1, stride, self.scale.to_bits(), way.to_bits(), over.to_bits(), 0, 0])
    }

    /// `damage::Work::signed`: how far inside each pixel is, in units, below 0
    /// outside.
    fn signed(&mut self, inside: Inside, size: (u32, u32)) -> wgpu::Buffer {
        let grid = self.inside(inside, size);
        let (Inside::Bits(field) | Inside::Over(field, ..)) = inside;
        let columns = self.grid(size, 4);
        let pieces = self.grid((size.0 + 1, size.1), 4);
        let signed = self.grid(size, 4);
        self.run(&COLUMNS, &[&grid, field, &columns], (size.0, 1));
        self.run(&ROWS, &[&grid, &columns, &pieces, &signed], (size.1, 1));
        self.spare.extend([columns, pieces]);
        signed
    }

    /// Where it's inside, and the scraps of paper that cuts loose, a bit a
    /// pixel (`damage::Work::without_scraps`).
    async fn without_scraps(&mut self, inside: Inside<'_>) -> Result<wgpu::Buffer, String> {
        let size = self.size;
        let stride = size.0.div_ceil(32);
        let grid = self.inside(inside, size);
        let (Inside::Bits(field) | Inside::Over(field, ..)) = inside;
        let bits = self.image((stride, size.1));
        self.run(&BITS, &[&grid, field, &bits], size);
        self.submit();
        let bytes = Readback::start(&self.gpu.device, &self.gpu.queue, &bits, (0, 0)).bytes().await?;
        let mut gone: Vec<u32> = bytemuck::pod_collect_to_vec(&bytes);
        let row = |y: usize| y * stride as usize..(y + 1) * stride as usize;
        let scraps = damage::scraps(size.0 as usize, size.1 as usize, self.scale, |y| clear(&gone[row(y)], size.0 as usize));
        if scraps.is_empty() {
            return Ok(bits);
        }
        for (y, from, to) in scraps {
            set(&mut gone[row(y)], from, to);
        }
        Ok(storage(&self.gpu.device, "journal-damage-bits", bytemuck::cast_slice(&gone)))
    }

    /// `water::blur`: a grid of half floats blurred about `sigma` pixels.
    fn blur(&mut self, from: &wgpu::Buffer, size: (u32, u32), sigma: f32) -> wgpu::Buffer {
        let r = water::box_radius(sigma) as u32;
        let (w, h) = size;
        let (mut now, mut next) = (self.grid(size, 8), self.grid(size, 8));
        if r == 0 {
            self.encoder.copy_buffer_to_buffer(from, 0, &now, 0, w as u64 * h as u64 * 8);
        }
        // Down each column, three times, the last time turning it; then the
        // same across.
        let mut first = true;
        for (w, h) in [(w, h), (h, w)].into_iter().filter(|_| r > 0) {
            for turned in [0, 0, 1] {
                let grid = self.uniform(&[w, h, r, turned, 0, 0, 0, 0]);
                self.run(&BOX, &[&grid, if first { from } else { &now }, &next], (w, h));
                std::mem::swap(&mut now, &mut next);
                first = false;
            }
        }
        self.spare.push(next);
        now
    }

    /// `water::run_down`: a grid of half floats carried downhill, fading over
    /// `length` pixels.
    fn run_down(&mut self, from: &wgpu::Buffer, size: (u32, u32), length: f32) -> wgpu::Buffer {
        let run = self.grid(size, 8);
        let grid = self.uniform(&[size.0, size.1, 0, 0, water::kept(length).to_bits(), 0, 0, 0]);
        self.run(&DOWN, &[&grid, from, &run], (size.0, 1));
        run
    }

    async fn apply(&mut self, effects: &[Effect]) -> Result<(), String> {
        for effect in effects {
            match effect {
                Effect::Water(water) => self.water(water),
                Effect::Bleed(bleed) => self.bleed(bleed),
                Effect::Fire(fire) => self.fire(fire).await?,
                Effect::Fold(fold) => self.fold(fold),
                Effect::Crumple(crumple) => self.crumple(crumple),
                Effect::Tear(tear) => self.tear(tear).await?,
                Effect::Sun(sun) => self.sun(sun),
                Effect::Wear(wear) => self.wear(wear),
                Effect::Stains(stains) => self.stains(stains),
                Effect::Gutter(gutter) => self.gutter(gutter),
                Effect::Deckle(deckle) => self.deckle(deckle),
            }
        }
        Ok(())
    }

    fn water(&mut self, water: &Water) {
        let (x, y) = self.at;
        let Some((x0, y0, x1, y1)) = water.extent(self.scale, (x, y, x + self.size.0 as i64, y + self.size.1 as i64)) else { return };
        let size = ((x1 - x0) as u32, (y1 - y0) as u32);
        let inside = self.fill(&water.outlines, (x0, y0), size);
        let outline = self.signed(Inside::Bits(&inside), size);
        let mut params = vec![(x0 - x) as u32, (y0 - y) as u32, size.0, size.1];
        params.extend([water.margin(), water.edge, water.stain, water.lift, water.halo, water.runs, water.cockle, water.browning.min(1.0)].map(f32::to_bits));
        params.extend(water.tide.map(f32::to_bits));
        params.push(water.rings);
        params.extend(water.wet_ink.map(f32::to_bits));
        params.push(0);
        let params = self.uniform(&params);
        let gaps = storage(&self.gpu.device, "journal-damage", bytemuck::cast_slice(&water.ring_gaps()));
        let (marked, moved) = (self.grid(size, 8), self.grid(size, 8));
        let noise = self.noise(water.seed);
        self.run(&WATER_MARK, &[&noise, &params, &outline, &gaps, &marked, &moved], size);
        let near = self.blur(&moved, size, water.bleed * self.scale);
        let far = self.blur(&moved, size, water.bleed * 4.0 * self.scale);
        let carried = self.blur(&moved, size, 18.0 * self.scale);
        let runs = self.run_down(&near, size, water.run_length * self.scale);
        let noise = self.noise(water.seed ^ 0x5eed);
        self.run(&WATER_WET, &[&noise, &params, &near, &far, &carried, &runs, &marked, &moved], size);
        self.spare.extend([outline, marked, moved, near, far, carried, runs]);
    }

    fn bleed(&mut self, bleed: &Bleed) {
        let (size, inks) = (self.size, self.inks.clone());
        let near = self.blur(&inks, size, bleed.bleed * self.scale);
        let far = self.blur(&inks, size, bleed.bleed * 4.0 * self.scale);
        let runs = (bleed.runs > 0.0).then(|| self.run_down(&near, size, bleed.run_length * self.scale));
        let params = self.uniform(&[bleed.halo.to_bits(), bleed.runs.to_bits(), bleed.grain.to_bits(), 0]);
        let noise = self.noise(bleed.seed ^ 0xb1eed);
        self.run(&BLEED, &[&noise, &params, &near, &far, runs.as_ref().unwrap_or(&near)], size);
        self.spare.extend([near, far]);
        self.spare.extend(runs);
    }

    async fn fire(&mut self, fire: &Fire) -> Result<(), String> {
        let size = self.size;
        // The smoke is worked out in blocks of pixels, which fall in the same
        // places on every tile of a page.
        let block = ((4.0 * self.scale).round() as i64).max(1);
        let first = [self.at.0.div_euclid(block), self.at.1.div_euclid(block)];
        let blocks = ((self.at.0 + size.0 as i64 - 1).div_euclid(block) - first[0] + 1, (self.at.1 + size.1 as i64 - 1).div_euclid(block) - first[1] + 1);
        let blocks = (blocks.0 as u32, blocks.1 as u32);
        let units = block as f32 / self.scale;
        let mut params: Vec<u32> = [fire.edge, fire.char, fire.brown, fire.pinholes, fire.soot, fire.curl].map(f32::to_bits).to_vec();
        params.extend([fire.seed, block as u32, first[0] as i32 as u32, first[1] as i32 as u32, blocks.0, blocks.1]);
        params.extend([(-units / 110.0).exp().to_bits(), (0.03 * units).to_bits(), 0, 0]);
        let params = self.uniform(&params);
        let noise = self.noise(fire.seed);

        let inside = self.fill(&fire.outlines, self.at, size);
        let outline = self.signed(Inside::Bits(&inside), size);
        let hole = self.grid(size, 4);
        self.run(&FIRE_HOLE, &[&noise, &params, &outline, &hole], size);
        // Slivers of paper burn away first.
        let core = self.signed(Inside::Over(&hole, 1.0, 0.0), size);
        let thick = self.signed(Inside::Over(&core, -1.0, damage::SLIVER), size);
        let burnt = self.without_scraps(Inside::Over(&thick, -1.0, damage::SLIVER)).await?;
        self.spare.extend([hole, core, thick]);
        let hole = self.signed(Inside::Bits(&burnt), size);
        // A few sparks' holes, fewer and smaller farther off.
        let spark = self.grid(size, 4);
        self.run(&FIRE_SPARKS, &[&noise, &params, &outline, &spark], size);
        let sparks = self.signed(Inside::Over(&spark, 1.0, 0.0), size);
        self.spare.extend([outline, spark]);
        let soft = if fire.soot > 0.0 {
            let smoke = self.grid(blocks, 8);
            self.run(&FIRE_SMOKE, &[&params, &hole, &sparks, &smoke], (blocks.0, 1));
            let soft = self.blur(&smoke, blocks, 14.0 / units);
            self.spare.push(smoke);
            soft
        } else {
            self.grid((1, 1), 8)
        };
        self.run(&FIRE_BURN, &[&noise, &params, &hole, &sparks, &soft], size);
        self.spare.extend([hole, sparks, soft]);
        Ok(())
    }

    /// Lines of points as `lines.wgsl` reads them: each one's segments, and
    /// the segments.
    fn lines(&self, lines: &[Vec<Vec2>]) -> [wgpu::Buffer; 2] {
        let (mut of, mut segments): (Vec<u32>, Vec<f32>) = (Vec::new(), Vec::new());
        for line in lines {
            of.push(segments.len() as u32 / 8);
            let whole: f32 = line.windows(2).map(|s| s[0].distance(s[1])).sum();
            let mut run = 0.0;
            for (k, pair) in line.windows(2).enumerate() {
                let ab = pair[1] - pair[0];
                let length = ab.length();
                if length < 1e-4 { continue; }
                let ends = (k == 0) as u32 | ((k + 2 == line.len()) as u32) << 1;
                segments.extend([pair[0].x, pair[0].y, ab.x / length, ab.y / length, length, run, whole, f32::from_bits(ends)]);
                run += length;
            }
            of.push(segments.len() as u32 / 8);
        }
        // There has to be room for one, even with none to read.
        segments.resize(segments.len().max(8), 0.0);
        [storage(&self.gpu.device, "journal-damage", bytemuck::cast_slice(&of)), storage(&self.gpu.device, "journal-damage", bytemuck::cast_slice(&segments))]
    }

    fn fold(&mut self, fold: &Fold) {
        let [lines, segments] = self.lines(&fold.lines);
        let mut params: Vec<u32> = [fold.depth, fold.reach, fold.wear, fold.grime, if fold.valley { 1.0 } else { -1.0 }].map(f32::to_bits).to_vec();
        params.extend([fold.lines.len() as u32, 0, 0]);
        let (params, noise) = (self.uniform(&params), self.noise(fold.seed));
        self.run(&FOLD, &[&noise, &params, &lines, &segments], self.size);
    }

    fn crumple(&mut self, crumple: &Crumple) {
        let folds = crumple.folds(&self.page);
        let mut params: Vec<u32> = [crumple.depth, crumple.size, crumple.wear, crumple.grime].map(f32::to_bits).to_vec();
        params.extend([folds.len() as u32, 0, 0, 0]);
        for fold in &folds {
            params.extend([fold.at.x, fold.at.y, fold.normal.x, fold.normal.y, fold.weight, fold.ridge, 0.0, 0.0].map(f32::to_bits));
        }
        params.resize(8 + 8 * damage::MOST_FOLDS, 0);
        let (params, noise) = (self.uniform(&params), self.noise(crumple.seed));
        self.run(&CRUMPLE, &[&noise, &params], self.size);
    }

    async fn tear(&mut self, tear: &Tear) -> Result<(), String> {
        let size = self.size;
        let mut params: Vec<u32> = [tear.edge, tear.peel, tear.gap, tear.lift].map(f32::to_bits).to_vec();
        params.extend([!tear.outlines.is_empty() as u32, tear.rips.len() as u32, 0, 0]);
        let (params, noise) = (self.uniform(&params), self.noise(tear.seed));
        let [lines, segments] = self.lines(&tear.rips);
        let outline = if tear.outlines.is_empty() {
            self.grid((1, 1), 4)
        } else {
            let inside = self.fill(&tear.outlines, self.at, size);
            self.signed(Inside::Bits(&inside), size)
        };
        let gap = self.grid(size, 4);
        self.run(&TEAR_GAP, &[&noise, &params, &lines, &segments, &outline, &gap], size);
        let gone = self.without_scraps(Inside::Over(&gap, 1.0, 0.0)).await?;
        self.spare.push(gap);
        let gone = self.signed(Inside::Bits(&gone), size);
        self.run(&TEAR_EDGE, &[&noise, &params, &lines, &segments, &outline, &gone], size);
        self.spare.extend([outline, gone]);
        Ok(())
    }

    fn sun(&mut self, sun: &Sun) {
        let size = self.size;
        let cover = if sun.covered.is_empty() {
            self.grid((1, 1), 4)
        } else {
            let inside = self.fill(&sun.covered, self.at, size);
            self.signed(Inside::Bits(&inside), size)
        };
        let middle = self.page.center();
        let mut params: Vec<u32> = [sun.angle.cos(), sun.angle.sin(), middle.x, middle.y, (self.page.extents().length() * 0.5).max(1.0), sun.fade, sun.bleach, sun.drift, sun.dust]
            .map(f32::to_bits).to_vec();
        params.extend([!sun.covered.is_empty() as u32, 0, 0]);
        for moved in sun.moved() {
            params.extend([moved.x.to_bits(), moved.y.to_bits(), 0, 0]);
        }
        let (params, noise) = (self.uniform(&params), self.noise(sun.seed));
        self.run(&SUN, &[&noise, &params, &cover], size);
        self.spare.push(cover);
    }

    fn wear(&mut self, wear: &Wear) {
        let size = self.size;
        let params = self.uniform(&[wear.wear.to_bits(), wear.contrast.to_bits(), wear.scatter.to_bits(), wear.seed ^ 0x70e]);
        let noise = self.noise(wear.seed);
        let near = self.grid(if wear.scatter > 0.0 { size } else { (1, 1) }, 4);
        if wear.scatter > 0.0 {
            self.run(&WEAR_NEAR, &[&params, &near], size);
        }
        self.run(&WEAR_WORN, &[&noise, &params, &near], size);
        self.spare.push(near);
    }

    fn stains(&mut self, stains: &Stains) {
        let blots: Vec<f32> = stains.blots(&self.page).into_iter().flat_map(|(at, r)| [at.x, at.y, r, 0.0]).collect();
        let mut params: Vec<u32> = stains.color.map(f32::to_bits).to_vec();
        params.extend([stains.strength, stains.rim, stains.soft].map(f32::to_bits));
        params.extend([blots.len() as u32 / 4, 0]);
        let (params, noise) = (self.uniform(&params), self.noise(stains.seed));
        let blots = storage(&self.gpu.device, "journal-damage", bytemuck::cast_slice(&blots));
        self.run(&STAINS, &[&noise, &params, &blots], self.size);
    }

    fn gutter(&mut self, gutter: &Gutter) {
        let (way, more) = match gutter.side {
            Side::Left => ([1.0, 0.0], -self.page.mins.x),
            Side::Right => ([-1.0, 0.0], self.page.maxs.x),
            Side::Top => ([0.0, 1.0], -self.page.mins.y),
            Side::Bottom => ([0.0, -1.0], self.page.maxs.y),
        };
        let params = self.uniform(&[way[0], way[1], more, gutter.width, gutter.depth, 0.0, 0.0, 0.0].map(f32::to_bits));
        self.run(&GUTTER, &[&params], self.size);
    }

    fn deckle(&mut self, deckle: &Deckle) {
        let sides = deckle.sides.iter().map(|side| match side {
            Side::Left => 1,
            Side::Right => 2,
            Side::Top => 4,
            Side::Bottom => 8,
        }).fold(0, |all, side| all | side);
        let (lo, hi) = (self.page.mins, self.page.maxs);
        let mut params: Vec<u32> = [lo.x, lo.y, hi.x, hi.y, deckle.width, deckle.feather].map(f32::to_bits).to_vec();
        params.extend([sides, 0]);
        let (params, noise) = (self.uniform(&params), self.noise(deckle.seed));
        self.run(&DECKLE, &[&noise, &params], self.size);
    }
}

fn room(device: &wgpu::Device, bytes: u64) -> wgpu::Buffer {
    device.create_buffer(&wgpu::BufferDescriptor {
        label: Some("journal-damage"),
        size: bytes.max(16),
        usage: wgpu::BufferUsages::STORAGE | wgpu::BufferUsages::COPY_SRC | wgpu::BufferUsages::COPY_DST,
        mapped_at_creation: false,
    })
}

/// Set a row's bits from one to just before another.
fn set(row: &mut [u32], from: usize, to: usize) {
    for (k, word) in row.iter_mut().enumerate().take(to.div_ceil(32)).skip(from / 32) {
        let first = from.saturating_sub(k * 32);
        let past = (to - k * 32).min(32);
        *word |= (u32::MAX >> (32 - (past - first))) << first;
    }
}

/// Where a row of `w` bits has none set: from each stretch's first to one
/// past its last.
fn clear(row: &[u32], w: usize) -> Vec<(usize, usize)> {
    // The next bit from `x` on that's `set`, or not.
    let next = |x: usize, set: bool| {
        let mut k = x / 32;
        let mut skip = x % 32;
        while k < row.len() {
            let word = if set { row[k] } else { !row[k] } >> skip << skip;
            if word != 0 {
                return (k * 32 + word.trailing_zeros() as usize).min(w);
            }
            (k, skip) = (k + 1, 0);
        }
        w
    };
    let mut stretches = Vec::new();
    let mut x = next(0, false);
    while x < w {
        let past = next(x, true);
        stretches.push((x, past));
        x = next(past, false);
    }
    stretches
}

#[cfg(test)]
mod tests {
    use super::{clear, set};

    #[test]
    fn stretches_of_bits_come_back_as_they_were_set() {
        for w in [1usize, 31, 32, 33, 64, 100] {
            for (from, to) in (0..w).flat_map(|from| (from + 1..=w).map(move |to| (from, to))) {
                let mut row = vec![0u32; w.div_ceil(32)];
                set(&mut row, from, to);
                let is = |x: usize| row[x / 32] >> (x % 32) & 1 == 1;
                assert!((0..w).all(|x| is(x) == (from..to).contains(&x)), "{from} to {to} of {w}");
                let around: Vec<_> = [(0, from), (to, w)].into_iter().filter(|(a, b)| a < b).collect();
                assert_eq!(clear(&row, w), around, "{from} to {to} of {w}");
            }
        }
    }
}
