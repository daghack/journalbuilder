//! Tiles drawn on the GPU: a shader for each brush, made from Darkly's own,
//! and the buffers its jobs read.

use std::collections::HashMap;
use std::sync::Arc;

use darkly::brush::wgsl::{pack_intrinsic_uniforms, CompiledBrush, IntrinsicUniforms, INTRINSIC_UNIFORMS_SIZE};
use darkly::gpu::baked_source_cache::BakedSourceCache;
use darkly::gpu::texture_registry::TextureRegistry;
use wgpu::util::DeviceExt;

use super::brush::{Law, TileBrush};
use super::dabs::{Ready, Row};
use super::fills;
use super::quick::{Outline, Quick};
use super::runs::Run;
use super::schedule::Schedule;
use super::singly::{Easel, Sized};
use crate::journal::brushes::BrushGraph;
use crate::journal::darkly::Trace;
use crate::journal::gpu_pixels::Colouring;

/// Tiles in a row of a dispatch.
const ACROSS: u32 = 256;

/// The most brushes to keep between canvases.
const BRUSHES: usize = 200;

/// A brush that can be drawn in tiles, or fills, and what draws it.
pub struct Loaded {
    /// The brush, or `None` for fills, which have none.
    pub brush: Option<TileBrush>,
    shaders: Shaders,
    /// Its images and baked noise, if it has any.
    textures: Option<(Arc<wgpu::BindGroupLayout>, wgpu::BindGroup)>,
}

enum Shaders {
    /// Darkly's own.
    Exact(String),
    /// Those of the quick way, and its tip's outline, if that isn't round.
    Quick(Quick, Option<wgpu::Buffer>),
    /// The one for fills, and what the paper's like.
    Fills(wgpu::Buffer),
}

impl Loaded {
    pub fn is_quick(&self) -> bool {
        matches!(self.shaders, Shaders::Quick(..))
    }

    pub fn law(&self) -> Law {
        self.brush.as_ref().map_or(Law::Paint { buildup: 1.0 }, |brush| brush.law)
    }

    /// How many bytes each of its dabs takes in a buffer of them, or each
    /// run of them, or what else it's drawn from.
    fn record_size(&self) -> usize {
        match &self.brush {
            None => fills::RECORD,
            Some(_) if self.is_quick() => size_of::<Run>(),
            Some(brush) => brush.compiled.dab_record_size,
        }
    }

    /// How many bytes a stroke's uniforms take in a buffer of them, and how
    /// many of those are Darkly's own, before the brush's.
    fn uniforms_size(&self) -> (usize, usize) {
        self.brush.as_ref().map_or((fills::UNIFORMS, 0), |brush| (uniforms_size(&brush.compiled), INTRINSIC_UNIFORMS_SIZE))
    }

    /// What draws a job, and how many workgroups a tile (or anything else
    /// it's for) takes: one that `looks` at the ink there is, or draws it
    /// where some passes are to be `coloured`, or none are.
    fn shader(&self, looks: bool, coloured: bool) -> (&str, u32) {
        match &self.shaders {
            Shaders::Exact(shader) => (shader, 3),
            Shaders::Quick(quick, _) if looks => (quick.looks.as_deref().expect("it goes by the ink"), quick.look_groups),
            Shaders::Quick(quick, _) => (if coloured { &quick.painted } else { &quick.plain }, quick.groups),
            Shaders::Fills(_) => (fills::SHADER, 3),
        }
    }
}

/// How many bytes a brush's strokes' uniforms each take in a buffer of them.
fn uniforms_size(brush: &CompiledBrush) -> usize {
    (INTRINSIC_UNIFORMS_SIZE + brush.uniform_size).next_multiple_of(16)
}

/// A brush's shader from Darkly up to `end`, its strokes' uniforms read from
/// a buffer of many, and bound to nothing else of Darkly's but its images
/// (and `dabs`). `None` if it isn't put together as this knows it.
pub fn darklys(brush: &TileBrush, end: &str, dabs: &str) -> Option<String> {
    let compiled = &brush.compiled;
    let (text, _) = compiled.stroke_wgsl.split_once(end)?;
    let mut found = 0;
    let mut out = String::new();
    for line in text.lines() {
        if line == "@group(0) @binding(0) var<uniform> u: Uniforms;" {
            found += 1;
            out += &format!("struct StrokeUniforms {{ @size({}) v: Uniforms }};\n", uniforms_size(compiled));
            out += "@group(0) @binding(0) var<storage, read> stroke_uniforms: array<StrokeUniforms>;\nvar<private> u: Uniforms;";
        } else if line == "@group(1) @binding(0) var<storage, read> dabs: array<DabRecord>;" {
            found += 1;
            out += dabs;
        } else if !line.starts_with("@group(") || line.starts_with("@group(3)") && !line.contains(" wc_") {
            out += line;
        }
        out += "\n";
    }
    (found == 2).then_some(out)
}

/// A brush's shader from Darkly, which draws one dab over the texture its
/// stroke is drawn on, made to draw tiles instead (`draw.wgsl`): its ink is
/// kept in variables rather than textures, and there's no selection. `None`
/// if it isn't put together as this knows it.
fn shader(brush: &TileBrush) -> Option<String> {
    if brush.law.reads() {
        return None;
    }
    let compiled = &brush.compiled;
    let mut out = darklys(brush, "@compute", "@group(1) @binding(0) var<storage, read> dabs: array<DabRecord>;")?;
    let selection = "textureSampleLevel(sel_tex, sel_smp, plane_to_selection_uv(target_pos, canvas_origin, canvas_size), 0.0).r";
    if !out.contains(selection) || compiled.channels.len() > 1 {
        return None;
    }
    out = out.replace(selection, "1.0");
    let mut build = "ground_texel";
    if let Some(channel) = compiled.channels.first() {
        build = "channel_texel";
        let (load, store) = (format!("textureLoad({}, layer_px)", channel.name), format!("textureStore({0}, layer_px, {0}_now)", channel.name));
        if !out.contains(&load) || !out.contains(&store) {
            return None;
        }
        out = out.replace(&load, build).replace(&store, &format!("{build} = {}_now", channel.name));
        out += "var<private> channel_texel: vec4<u32>;\n";
    }
    out += &format!("fn wash_ink() -> u32 {{ return ground_texel.r; }}\nfn build_ink() -> u32 {{ return {build}.r; }}\n");
    out += &format!("fn clear_ink() {{ ground_texel = vec4<u32>(0u); {build} = vec4<u32>(0u); }}\n");
    out += &match &brush.one_colour {
        Some(colour) if compiled.channels.is_empty() => format!("const ONE_COLOUR: bool = true;\nfn solid_ink() -> u32 {{ return pack4x8unorm(vec4<f32>(u.{colour}.rgb, 1.0)); }}\n"),
        _ => "const ONE_COLOUR: bool = false;\nfn solid_ink() -> u32 { return 0u; }\n".to_string(),
    };
    out += concat!(include_str!("../gpu_colour.wgsl"), include_str!("passes.wgsl"), include_str!("draw.wgsl"));
    Some(out)
}

/// The shader of a job with no brush, for passes that end with nothing more
/// to draw.
const CLOSE: &str = concat!(include_str!("../gpu_colour.wgsl"), include_str!("passes.wgsl"), include_str!("close.wgsl"));

/// A buffer made again when more has to go in it.
struct Held {
    label: &'static str,
    usage: wgpu::BufferUsages,
    buffer: Option<wgpu::Buffer>,
}

impl Held {
    fn new(label: &'static str, usage: wgpu::BufferUsages) -> Held {
        Held { label, usage, buffer: None }
    }

    /// It, `bytes` long at least.
    fn of(&mut self, device: &wgpu::Device, bytes: u64) -> &wgpu::Buffer {
        if self.buffer.as_ref().is_none_or(|b| b.size() < bytes) {
            let size = bytes.next_power_of_two().clamp(1 << 16, device.limits().max_buffer_size.max(bytes));
            self.buffer = Some(device.create_buffer(&wgpu::BufferDescriptor { label: Some(self.label), size, usage: self.usage, mapped_at_creation: false }));
        }
        self.buffer.as_ref().expect("just made")
    }

    /// It, with `parts` in it one after another.
    fn filled<'a>(&mut self, gpu: (&wgpu::Device, &wgpu::Queue), parts: impl Iterator<Item = &'a [u8]> + Clone) -> &wgpu::Buffer {
        let bytes: usize = parts.clone().map(<[u8]>::len).sum();
        let buffer = self.of(gpu.0, bytes as u64);
        if let Some(size) = wgpu::BufferSize::new(bytes as u64) {
            let mut view = gpu.1.write_buffer_with(buffer, 0, size).expect("it's big enough");
            let mut at = 0;
            for part in parts {
                view.slice(at..at + part.len()).copy_from_slice(part);
                at += part.len();
            }
        }
        buffer
    }
}

/// Some strokes to draw: a run of a canvas's, one after another.
pub struct Batch<'a> {
    pub brushes: &'a [Arc<Loaded>],
    pub ready: &'a [Ready],
    /// All their strokes, in order, their uniforms numbered from their
    /// brush's first here.
    pub rows: &'a [Row],
    pub schedule: &'a Schedule,
    /// The first pass here, and how each from it on that ends here is
    /// coloured, if it's to be.
    pub first_pass: u32,
    pub passes: &'a [Colouring],
    /// Whether any tile's ink waits for this from before, or after it, or
    /// for some of it.
    pub waits: bool,
    /// The render and its size.
    pub page: &'a wgpu::Buffer,
    pub size: (u32, u32),
}

/// Draws tiles on a device, and keeps what it's made to do so.
pub struct Painter {
    device: wgpu::Device,
    queue: wgpu::Queue,
    limits: wgpu::Limits,
    textures: Option<(TextureRegistry, BakedSourceCache)>,
    /// The brushes it's been given, each at a scale (see
    /// `BrushGraph::graph_at`), and drawn the quick way or not.
    brushes: Vec<(Arc<BrushGraph>, u32, bool, Option<Arc<Loaded>>)>,
    /// The outlines of their tips.
    outlines: Vec<(Outline, wgpu::Buffer)>,
    /// And what draws fills.
    fills: Option<Arc<Loaded>>,
    pipelines: HashMap<String, wgpu::ComputePipeline>,
    /// A buffer to read, two, and what every brush's jobs have.
    one: wgpu::BindGroupLayout,
    two: wgpu::BindGroupLayout,
    shared: wgpu::BindGroupLayout,
    jobs: Held,
    data: Held,
    dabs: Held,
    uniforms: Held,
    waiting: Held,
    found: Held,
    /// What's bound in place of `waiting` when nothing does, and of a tip's
    /// outline when it's round.
    nothing: Held,
    round: Held,
    easel: Option<Easel>,
}

impl Painter {
    pub fn new(device: &wgpu::Device, queue: &wgpu::Queue) -> Painter {
        let entry = |binding, ty, has_dynamic_offset| wgpu::BindGroupLayoutEntry {
            binding,
            visibility: wgpu::ShaderStages::COMPUTE,
            ty: wgpu::BindingType::Buffer { ty, has_dynamic_offset, min_binding_size: None },
            count: None,
        };
        let layout = |label, entries: &[_]| device.create_bind_group_layout(&wgpu::BindGroupLayoutDescriptor { label: Some(label), entries });
        let read = wgpu::BufferBindingType::Storage { read_only: true };
        let write = wgpu::BufferBindingType::Storage { read_only: false };
        let storage = wgpu::BufferUsages::STORAGE | wgpu::BufferUsages::COPY_DST;
        Painter {
            limits: device.limits(),
            textures: None,
            brushes: Vec::new(),
            outlines: Vec::new(),
            fills: None,
            pipelines: HashMap::new(),
            one: layout("tiles-one", &[entry(0, read, false)]),
            two: layout("tiles-two", &[entry(0, read, false), entry(1, read, false)]),
            shared: layout("tiles-shared", &[entry(0, wgpu::BufferBindingType::Uniform, true), entry(1, read, false), entry(2, write, false), entry(3, write, false), entry(4, write, false)]),
            jobs: Held::new("tiles-jobs", wgpu::BufferUsages::UNIFORM | wgpu::BufferUsages::COPY_DST),
            data: Held::new("tiles-data", storage),
            dabs: Held::new("tiles-dabs", storage),
            uniforms: Held::new("tiles-uniforms", storage),
            waiting: Held::new("tiles-waiting", storage),
            found: Held::new("tiles-found", storage),
            nothing: Held::new("tiles-nothing", storage),
            round: Held::new("tiles-round", storage),
            easel: None,
            device: device.clone(),
            queue: queue.clone(),
        }
    }

    pub fn is_on(&self, device: &wgpu::Device) -> bool {
        self.device == *device
    }

    /// The brush of `graph` at a scale, in a document of `dpi`, drawn the
    /// quick way if `quick` and it has one, or `None` if it can't be drawn in
    /// tiles.
    pub fn load(&mut self, graph: &Arc<BrushGraph>, scale: f32, dpi: f32, quick: bool) -> Option<Arc<Loaded>> {
        let known = self.brushes.iter().find(|(g, s, q, _)| *s == scale.to_bits() && *q == quick && (Arc::ptr_eq(g, graph) || **g == **graph));
        if let Some((.., loaded)) = known {
            return loaded.clone();
        }
        let loaded = TileBrush::new(&graph.graph_at(scale), dpi).and_then(|brush| {
            let shaders = match quick.then(|| Quick::new(&brush)).flatten() {
                Some(quick) => {
                    let outline = quick.outline.map(|outline| self.outline(outline));
                    Shaders::Quick(quick, outline)
                }
                None => Shaders::Exact(shader(&brush)?),
            };
            let sources = &brush.compiled.graph_sources;
            let textures = (!sources.is_empty()).then(|| {
                let (textures, baked) = self.textures.get_or_insert_with(|| (TextureRegistry::new(&self.device, &self.queue), BakedSourceCache::new()));
                textures.make_bind_group(&self.device, &self.queue, baked, sources, &[])
            });
            Some(Arc::new(Loaded { brush: Some(brush), shaders, textures }))
        });
        if self.brushes.len() >= BRUSHES {
            self.brushes.clear();
            self.outlines.clear();
            self.pipelines.clear();
        }
        self.brushes.push((graph.clone(), scale.to_bits(), quick, loaded.clone()));
        loaded
    }

    /// A buffer of a tip's outline (`Outline::baked`).
    fn outline(&mut self, outline: Outline) -> wgpu::Buffer {
        if let Some((_, buffer)) = self.outlines.iter().find(|(known, _)| *known == outline) {
            return buffer.clone();
        }
        let buffer = self.holding("tiles-outline", &outline.baked());
        self.outlines.push((outline, buffer.clone()));
        buffer
    }

    fn holding(&self, label: &str, words: &[u32]) -> wgpu::Buffer {
        self.device.create_buffer_init(&wgpu::util::BufferInitDescriptor {
            label: Some(label),
            contents: bytemuck::cast_slice(words),
            usage: wgpu::BufferUsages::STORAGE,
        })
    }

    /// What draws fills.
    pub fn fills(&mut self) -> Arc<Loaded> {
        if let Some(fills) = &self.fills {
            return fills.clone();
        }
        let shaders = Shaders::Fills(self.holding("tiles-paper", &fills::paper()));
        self.fills.insert(Arc::new(Loaded { brush: None, shaders, textures: None })).clone()
    }

    /// Get brushes' pipelines ready, all at the same time where there are
    /// threads to: those that colour their strokes too, if any passes are
    /// `coloured`.
    pub fn compile(&mut self, brushes: &[Arc<Loaded>], coloured: bool) {
        type Groups<'a> = Vec<Option<&'a wgpu::BindGroupLayout>>;
        let mut missing: Vec<(&str, Groups)> = brushes.iter().flat_map(|b| {
            let groups = |own| [&self.one, own, &self.shared].into_iter().chain(b.textures.iter().map(|(layout, _)| &**layout)).map(Some).collect::<Groups>();
            match &b.shaders {
                Shaders::Quick(quick, _) => [Some(&quick.plain), Some(&quick.painted).filter(|_| coloured), quick.looks.as_ref()].into_iter().flatten()
                    .map(|shader| (shader.as_str(), groups(&self.two))).collect::<Vec<_>>(),
                Shaders::Exact(shader) => vec![(shader.as_str(), groups(&self.one))],
                Shaders::Fills(_) => vec![(fills::SHADER, groups(&self.two))],
            }
        }).chain([(CLOSE, vec![None, None, Some(&self.shared)])]).collect();
        missing.sort_by_key(|(shader, _)| *shader);
        missing.dedup_by_key(|(shader, _)| *shader);
        missing.retain(|(shader, _)| !self.pipelines.contains_key(*shader));
        let compile = |(shader, groups): &(&str, Groups)| {
            let module = self.device.create_shader_module(wgpu::ShaderModuleDescriptor {
                label: Some("tiles"),
                source: wgpu::ShaderSource::Wgsl((*shader).into()),
            });
            let layout = self.device.create_pipeline_layout(&wgpu::PipelineLayoutDescriptor { label: Some("tiles"), bind_group_layouts: groups, immediate_size: 0 });
            let pipeline = self.device.create_compute_pipeline(&wgpu::ComputePipelineDescriptor {
                label: Some("tiles"),
                layout: Some(&layout),
                module: &module,
                entry_point: Some("tiles_main"),
                compilation_options: Default::default(),
                cache: None,
            });
            (shader.to_string(), pipeline)
        };
        #[cfg(not(target_arch = "wasm32"))]
        let made: Vec<_> = {
            use rayon::prelude::*;
            missing.par_iter().map(compile).collect()
        };
        #[cfg(target_arch = "wasm32")]
        let made: Vec<_> = missing.iter().map(compile).collect();
        self.pipelines.extend(made);
    }

    /// Have no ink left waiting from anything drawn before, for a render of
    /// `size`.
    pub fn clear_waiting(&mut self, size: (u32, u32)) {
        let mut encoder = self.device.create_command_encoder(&wgpu::CommandEncoderDescriptor { label: Some("tiles") });
        encoder.clear_buffer(self.waiting.of(&self.device, size.0 as u64 * size.1 as u64 * 4), 0, None);
        self.queue.submit([encoder.finish()]);
    }

    /// Draw strokes one at a time on the ink of a pass that's waiting, in
    /// the tiles of a render of `size` that `has` says (see `Easel::draw`).
    pub fn draw_singly(&mut self, size: (u32, u32), has: &mut [bool], strokes: &[(Arc<Sized>, Vec<Trace>)]) {
        let waiting = self.waiting.of(&self.device, size.0 as u64 * size.1 as u64 * 4);
        self.easel.get_or_insert_with(|| Easel::new(&self.device, &self.queue)).draw(size, waiting, has, strokes);
    }

    /// Let go of what only the canvas just drawn needs.
    pub fn finish(&mut self) {
        if let Some(easel) = &mut self.easel {
            easel.clear();
        }
    }

    /// Draw a batch, all of whose brushes have been compiled, and send it to
    /// the GPU; or nothing, giving back false, if it's too big for it.
    pub fn draw(&mut self, batch: &Batch) -> bool {
        let gpu = (&self.device, &self.queue);
        let limits = &self.limits;
        let (tiles, entries, rows) = (&batch.schedule.tiles, &batch.schedule.entries, batch.rows);

        // The tiles, entries, strokes and passes, then the passes' colouring.
        let starts = [tiles.len(), entries.len(), rows.len(), 9 * batch.passes.len()].iter().scan(0, |at, n| {
            *at += n;
            Some(*at as u32)
        }).collect::<Vec<u32>>();
        let mut next = starts[3];
        let mut after = |words: usize| {
            let at = next;
            next += words.div_ceil(4) as u32;
            at
        };
        let passes: Vec<[u32; 36]> = batch.passes.iter().map(|c| {
            let mut pass = [0; 36];
            pass[..32].copy_from_slice(&c.params);
            pass[32..].copy_from_slice(&[after(c.stops.len()), after(c.cells.len()), after(c.points.len()), 0]);
            pass
        }).collect();
        let strokes: Vec<[u32; 4]> = rows.iter().map(|row| [row.uniforms, row.pass - batch.first_pass, row.laid[0].to_bits(), row.laid[1].to_bits()]).collect();
        let data_bytes = next as u64 * 16;

        // Each brush's dabs and uniforms, in a part of a buffer of its own.
        let align = limits.min_storage_buffer_offset_alignment as u64;
        let used: Vec<bool> = (0..batch.brushes.len() as u32).map(|b| batch.schedule.jobs.iter().any(|job| job.brush == b)).collect();
        let (mut dab_bytes, mut uniform_bytes) = (0, 0);
        let parts: Vec<Option<[(u64, u64); 2]>> = batch.brushes.iter().enumerate().map(|(b, loaded)| used[b].then(|| {
            let part = |at: &mut u64, count: u32, size: usize| {
                let bytes = count.max(1) as u64 * size as u64;
                let start = *at;
                *at = (start + bytes).next_multiple_of(align);
                (start, bytes)
            };
            let (dabs, uniforms) = batch.ready.iter().map(|r| &r.shares[b]).fold((0, 0), |(d, u), share| (d + share.dabs, u + share.rows));
            [part(&mut dab_bytes, dabs, loaded.record_size()), part(&mut uniform_bytes, uniforms, loaded.uniforms_size().0)]
        })).collect();
        let found_bytes = batch.schedule.found as u64 * 4;
        let widest = parts.iter().flatten().flatten().map(|(_, bytes)| *bytes).max().unwrap_or(0).max(data_bytes).max(found_bytes);
        let most = batch.schedule.jobs.iter().map(|job| job.tiles.div_ceil(ACROSS)).max().unwrap_or(0);
        if widest > limits.max_storage_buffer_binding_size || data_bytes.max(dab_bytes).max(uniform_bytes) > limits.max_buffer_size || most > limits.max_compute_workgroups_per_dimension {
            return false;
        }

        let padding = [0u8; 12];
        let colouring: Vec<&[u8]> = batch.passes.iter().flat_map(|c| {
            let cells: &[u8] = bytemuck::cast_slice(&c.cells);
            [bytemuck::cast_slice(&c.stops), cells, &padding[..cells.len().next_multiple_of(16) - cells.len()], bytemuck::cast_slice(&c.points)]
        }).collect();
        let heads: [&[u8]; 4] = [bytemuck::cast_slice(tiles), bytemuck::cast_slice(entries), bytemuck::cast_slice(&strokes), bytemuck::cast_slice(&passes)];
        self.data.filled(gpu, heads.into_iter().chain(colouring.iter().copied()));

        let write = |held: &mut Held, bytes: u64, each: &mut dyn FnMut(&mut wgpu::QueueWriteBufferView)| {
            let buffer = held.of(gpu.0, bytes.max(16)).clone();
            if let Some(size) = wgpu::BufferSize::new(bytes) {
                each(&mut self.queue.write_buffer_with(&buffer, 0, size).expect("it's big enough"));
            }
            buffer
        };
        let dabs = write(&mut self.dabs, dab_bytes, &mut |view| {
            for (b, part) in parts.iter().enumerate() {
                let Some([(mut at, _), _]) = *part else { continue };
                for records in batch.ready.iter().map(|r| &r.shares[b].records) {
                    view.slice(at as usize..at as usize + records.len()).copy_from_slice(records);
                    at += records.len() as u64;
                }
            }
        });
        let mut intrinsic = Vec::new();
        let size = [batch.size.0, batch.size.1];
        pack_intrinsic_uniforms(&mut intrinsic, IntrinsicUniforms {
            layer_size: size,
            canvas_size: size,
            dabs_per_pass: 1.0,
            dpi_factor: 1.0,
            ..bytemuck::Zeroable::zeroed()
        });
        let uniforms = write(&mut self.uniforms, uniform_bytes, &mut |view| {
            for (b, part) in parts.iter().enumerate() {
                let Some([_, (at, bytes)]) = *part else { continue };
                let (stride, head) = batch.brushes[b].uniforms_size();
                let mut all = vec![0u8; bytes as usize];
                let mut rows = all.chunks_exact_mut(stride);
                for share in batch.ready.iter().map(|r| &r.shares[b]).filter(|share| share.rows > 0) {
                    let each = share.uniforms.len() / share.rows as usize;
                    for i in 0..share.rows as usize {
                        let row = rows.next().expect("a row for each");
                        row[..head].copy_from_slice(&intrinsic[..head]);
                        row[head..][..each].copy_from_slice(&share.uniforms[i * each..][..each]);
                    }
                }
                view.slice(at as usize..(at + bytes) as usize).copy_from_slice(&all);
            }
        });
        let stride = (limits.min_uniform_buffer_offset_alignment as usize).max(32);
        let mut jobs = vec![0u8; batch.schedule.jobs.len() * stride];
        for (job, bytes) in batch.schedule.jobs.iter().zip(jobs.chunks_exact_mut(stride)) {
            let words = [job.first, job.tiles, size[0], size[1], starts[0], starts[1], starts[2], ACROSS];
            bytes[..32].copy_from_slice(bytemuck::bytes_of(&words));
        }
        let jobs = self.jobs.filled(gpu, [&jobs[..]].into_iter()).clone();
        let data = self.data.of(gpu.0, 16).clone();
        let waiting = if batch.waits {
            self.waiting.of(gpu.0, batch.page.size())
        } else {
            self.nothing.of(gpu.0, 16)
        };

        let part = |buffer, (offset, bytes)| wgpu::BindingResource::Buffer(wgpu::BufferBinding { buffer, offset, size: wgpu::BufferSize::new(bytes) });
        let group = |layout, resources: &[wgpu::BindingResource]| {
            let entries: Vec<_> = resources.iter().enumerate().map(|(i, resource)| wgpu::BindGroupEntry { binding: i as u32, resource: resource.clone() }).collect();
            self.device.create_bind_group(&wgpu::BindGroupDescriptor { label: Some("tiles"), layout, entries: &entries })
        };
        let found = self.found.of(gpu.0, found_bytes.max(16));
        let shared = group(&self.shared, &[part(&jobs, (0, 32)), part(&data, (0, data_bytes.max(16))), waiting.as_entire_binding(), batch.page.as_entire_binding(), found.as_entire_binding()]);
        let round = self.round.of(gpu.0, 16);
        let own: Vec<_> = parts.iter().zip(batch.brushes).map(|(part_, loaded)| part_.map(|[d, u]| {
            let dabs = match &loaded.shaders {
                Shaders::Quick(_, outline) => group(&self.two, &[part(&dabs, d), outline.as_ref().unwrap_or(round).as_entire_binding()]),
                Shaders::Fills(paper) => group(&self.two, &[part(&dabs, d), paper.as_entire_binding()]),
                Shaders::Exact(_) => group(&self.one, &[part(&dabs, d)]),
            };
            [group(&self.one, &[part(&uniforms, u)]), dabs]
        })).collect();
        // Whether any passes here are to be coloured, in tiles drawn quickly.
        let coloured = batch.passes.iter().any(|c| c.params[3] != 0);

        let mut encoder = self.device.create_command_encoder(&wgpu::CommandEncoderDescriptor { label: Some("tiles") });
        {
            let mut pass = encoder.begin_compute_pass(&wgpu::ComputePassDescriptor { label: Some("tiles"), timestamp_writes: None });
            for (i, job) in batch.schedule.jobs.iter().enumerate() {
                let loaded = batch.brushes.get(job.brush as usize);
                let (shader, groups) = loaded.map_or((CLOSE, 3), |loaded| loaded.shader(job.looks, coloured));
                pass.set_pipeline(&self.pipelines[shader]);
                pass.set_bind_group(2, &shared, &[(i * stride) as u32]);
                if let Some(loaded) = loaded {
                    let [uniforms, dabs] = own[job.brush as usize].as_ref().expect("its brush is used");
                    pass.set_bind_group(0, uniforms, &[]);
                    pass.set_bind_group(1, dabs, &[]);
                    if let Some((_, textures)) = &loaded.textures {
                        pass.set_bind_group(3, textures, &[]);
                    }
                }
                pass.dispatch_workgroups(job.tiles.min(ACROSS) * groups, job.tiles.div_ceil(ACROSS), 1);
            }
        }
        self.queue.submit([encoder.finish()]);
        true
    }
}

#[cfg(test)]
mod tests {
    use wgpu::naga;

    use super::*;
    use crate::journal::tiles::brush::tests::brushes;

    /// Whether a shader's sound, as wgpu checks it.
    fn check(name: &str, shader: &str) {
        let module = naga::front::wgsl::parse_str(shader).unwrap_or_else(|e| panic!("{name}: {}", e.emit_to_string(shader)));
        naga::valid::Validator::new(naga::valid::ValidationFlags::all(), naga::valid::Capabilities::default()).validate(&module)
            .unwrap_or_else(|e| panic!("{name}: {}", e.emit_to_string(shader)));
        assert!(module.entry_points.iter().any(|entry| entry.name == "tiles_main"), "{name}");
    }

    /// The brushes most of what journals draw is in, which are to be drawn
    /// the quick way. (Any that isn't has something in its shader that
    /// `quick.rs` doesn't know, or no longer does.)
    const QUICK: [&str; 15] = [
        "airbrush", "calligraphy", "crowquill", "fraktur", "gilt", "ink_pen", "iron_gall_quill", "liquify",
        "mezzotint", "obsidian", "rough_ink", "rough_watercolor", "scorch", "smooth_watercolor", "veinwork",
    ];

    #[test]
    fn every_brush_tiles_can_draw_has_a_sound_shader() {
        check("no brush", CLOSE);
        check("fills", fills::SHADER);
        let mut quickly = Vec::new();
        for (name, graph) in brushes() {
            let Some(brush) = TileBrush::new(&graph.graph_at(1.7), 100.0) else { continue };
            if !brush.law.reads() {
                check(&name, &shader(&brush).unwrap_or_else(|| panic!("{name}'s shader isn't put together as expected")));
            }
            if let Some(quick) = Quick::new(&brush) {
                check(&format!("{name}, quickly"), &quick.plain);
                check(&format!("{name}, quickly, coloured"), &quick.painted);
                assert_eq!(quick.looks.is_some(), brush.law.reads(), "{name}");
                quick.looks.inspect(|looks| check(&format!("{name}, looking"), looks));
                quickly.push(name);
            }
        }
        println!("{} drawn quickly: {quickly:?}", quickly.len());
        for name in QUICK {
            assert!(quickly.iter().any(|path| path.ends_with(&format!("/{name}.yaml"))), "{name} is drawn slowly");
        }
    }
}
