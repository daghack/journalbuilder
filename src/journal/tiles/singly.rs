//! Strokes drawn one at a time, by Darkly's own stroke engine: those whose
//! brushes tiles can't draw, because they read the page as they're drawn
//! (Smudge, Liquify, the watercolours). They go on a picture of their pass's
//! ink so far, taken out of its tiles and put back after, so strokes drawn
//! in tiles can come before and after them.

use std::sync::Arc;

use darkly::brush::eval::BrushGraphRunner;
use darkly::brush::gpu_context::{BrushGpuContext, BrushPerfCounters, DabBatch, StrokeResources};
use darkly::brush::node::Lifecycle;
use darkly::brush::nodes::brush_settings;
use darkly::brush::paint_info::PaintInformation;
use darkly::brush::pipeline::BrushPipelines;
use darkly::brush::stabilizer::PassThrough;
use darkly::brush::stroke_buffer::StrokeBuffer;
use darkly::brush::stroke_engine::{StrokeEngine, DIVERGENCE_EPSILON};
use darkly::brush::wire::BrushWireType;
use darkly::coord::{CanvasRect, LayerRect};
use darkly::document::canvas_per_reference_px;
use darkly::gpu::paint_target::GpuPaintTarget;
use darkly::gpu::selection::selection_mask_bgl;
use darkly::nodegraph::{Graph, UnitType};
use wgpu::util::DeviceExt;

use super::brush::size_unit;
use super::TILE;
use crate::journal::darkly::{time_ms, Trace};

const PICTURE: wgpu::TextureFormat = wgpu::TextureFormat::Rgba8Unorm;

/// A brush for Darkly to draw with, at any size.
pub struct AnyBrush {
    graph: Graph<BrushWireType>,
    unit: UnitType,
    dpi: f32,
    lifecycle: Lifecycle,
}

/// It at one size.
pub struct Sized {
    runner: BrushGraphRunner,
    graph: Graph<BrushWireType>,
    dpi: f32,
    lifecycle: Lifecycle,
}

impl AnyBrush {
    /// The brush whose graph is `json`, in a document of `dpi`, or `None` if
    /// Darkly can't draw with it.
    pub fn new(json: &str, dpi: f32) -> Option<AnyBrush> {
        let graph: Graph<BrushWireType> = serde_json::from_str(json).ok()?;
        let unit = size_unit(&graph)?;
        let runner = darkly::brush::compile_graph(&graph).ok()?;
        let paint = runner.plan().steps.iter().find(|s| s.is_terminal)?;
        let lifecycle = darkly::brush::registry().get(&paint.type_id)?.lifecycle;
        Some(AnyBrush { graph, unit, dpi, lifecycle })
    }

    /// It `size` pixels across.
    pub fn sized(&self, size: f32) -> Sized {
        let mut graph = self.graph.clone();
        let settings = brush_settings::node_id(&graph).expect("its size has a unit, so it has settings");
        graph.set_port_default(&settings, "size", self.unit.from_display(size)).expect("its settings have a size");
        let runner = darkly::brush::compile_graph(&graph).expect("it did at another size");
        Sized { runner, graph, dpi: self.dpi, lifecycle: self.lifecycle }
    }
}

/// Darkly's working copies of a picture, for strokes of brushes that work in
/// the same way, and so leave them as the next expects to find them.
struct Copies {
    buffer: StrokeBuffer,
    lifecycle: Lifecycle,
    /// Where the picture has changed since it was copied, and where the last
    /// stroke's own pixels still are: everywhere, before the first.
    stale: Option<CanvasRect>,
    used: Option<CanvasRect>,
    new: bool,
}

/// A picture of a pass's ink, the size of a render, and Darkly's copies of
/// it.
struct Picture {
    size: (u32, u32),
    texture: wgpu::Texture,
    view: wgpu::TextureView,
    copies: Vec<Copies>,
}

/// What Darkly needs to draw on a picture.
pub struct Easel {
    device: wgpu::Device,
    queue: wgpu::Queue,
    pipelines: BrushPipelines,
    out: wgpu::ComputePipeline,
    back: wgpu::ComputePipeline,
    picture: Option<Picture>,
}

fn joined(a: Option<CanvasRect>, b: Option<CanvasRect>) -> Option<CanvasRect> {
    match (a, b) {
        (Some(a), Some(b)) => Some(a.union(b)),
        (a, b) => a.or(b),
    }
}

impl Picture {
    fn new(device: &wgpu::Device, size: (u32, u32)) -> Picture {
        let texture = device.create_texture(&wgpu::TextureDescriptor {
            label: Some("tiles-picture"),
            size: wgpu::Extent3d { width: size.0, height: size.1, depth_or_array_layers: 1 },
            mip_level_count: 1,
            sample_count: 1,
            dimension: wgpu::TextureDimension::D2,
            format: PICTURE,
            usage: wgpu::TextureUsages::RENDER_ATTACHMENT | wgpu::TextureUsages::COPY_SRC | wgpu::TextureUsages::COPY_DST
                | wgpu::TextureUsages::TEXTURE_BINDING | wgpu::TextureUsages::STORAGE_BINDING,
            view_formats: &[],
        });
        Picture { size, view: texture.create_view(&Default::default()), texture, copies: Vec::new() }
    }
}

impl Easel {
    pub fn new(device: &wgpu::Device, queue: &wgpu::Queue) -> Easel {
        let module = device.create_shader_module(wgpu::ShaderModuleDescriptor {
            label: Some("tiles-picture"),
            source: wgpu::ShaderSource::Wgsl(include_str!("singly.wgsl").into()),
        });
        let pipeline = |entry| device.create_compute_pipeline(&wgpu::ComputePipelineDescriptor {
            label: Some("tiles-picture"),
            layout: None,
            module: &module,
            entry_point: Some(entry),
            compilation_options: Default::default(),
            cache: None,
        });
        Easel {
            pipelines: BrushPipelines::new(device, queue, &selection_mask_bgl(device)),
            out: pipeline("out_main"),
            back: pipeline("back_main"),
            picture: None,
            device: device.clone(),
            queue: queue.clone(),
        }
    }

    /// Let go of the picture, which is as big as a render, several times
    /// over.
    pub fn clear(&mut self) {
        self.picture = None;
    }

    /// Move ink between tiles and the picture: the tiles from column `x` and
    /// row `y` on, `across` and `down`.
    fn carry(&self, picture: &Picture, pipeline: &wgpu::ComputePipeline, waiting: &wgpu::Buffer, has: Option<&[u32]>, [x, y, across, down]: [u32; 4]) {
        let buffer = |words: &[u32], usage| self.device.create_buffer_init(&wgpu::util::BufferInitDescriptor {
            label: Some("tiles-picture"),
            contents: bytemuck::cast_slice(words),
            usage,
        });
        let place = buffer(&[picture.size.0, picture.size.1, x, y], wgpu::BufferUsages::UNIFORM);
        let has = has.map(|has| buffer(has, wgpu::BufferUsages::STORAGE));
        let entry = |binding, resource| wgpu::BindGroupEntry { binding, resource };
        let picture = wgpu::BindingResource::TextureView(&picture.view);
        let mut entries = vec![entry(0, place.as_entire_binding()), entry(1, waiting.as_entire_binding())];
        match &has {
            Some(has) => entries.extend([entry(2, has.as_entire_binding()), entry(3, picture)]),
            None => entries.push(entry(4, picture)),
        }
        let bind = self.device.create_bind_group(&wgpu::BindGroupDescriptor { label: Some("tiles-picture"), layout: &pipeline.get_bind_group_layout(0), entries: &entries });
        let mut encoder = self.device.create_command_encoder(&wgpu::CommandEncoderDescriptor { label: Some("tiles-picture") });
        {
            let mut pass = encoder.begin_compute_pass(&wgpu::ComputePassDescriptor { label: Some("tiles-picture"), timestamp_writes: None });
            pass.set_pipeline(pipeline);
            pass.set_bind_group(0, &bind, &[]);
            pass.dispatch_workgroups(across, down * 3, 1);
        }
        self.queue.submit([encoder.finish()]);
    }

    /// Draw strokes one after another on the ink of a pass of a render of
    /// `size`: `waiting`, in the tiles `has` says have some, and in any more
    /// the strokes reach once they're drawn.
    pub fn draw(&mut self, size: (u32, u32), waiting: &wgpu::Buffer, has: &mut [bool], strokes: &[(Arc<Sized>, Vec<Trace>)]) {
        let across = size.0.div_ceil(TILE);
        let mut bits = vec![0u32; has.len().div_ceil(32)];
        for (tile, _) in has.iter().enumerate().filter(|(_, has)| **has) {
            bits[tile / 32] |= 1 << (tile % 32);
        }
        let mut picture = self.picture.take().filter(|p| p.size == size).unwrap_or_else(|| Picture::new(&self.device, size));
        self.carry(&picture, &self.out, waiting, Some(&bits), [0, 0, across, size.1.div_ceil(TILE)]);
        for copies in &mut picture.copies {
            copies.new = true;
        }
        let drawn = strokes.iter().flat_map(|(brush, traces)| traces.iter().map(move |trace| (brush, trace)))
            .fold(None, |drawn, (brush, trace)| joined(drawn, self.stroke(&mut picture, brush, trace)));
        if let Some(drawn) = drawn.and_then(|r| r.intersect(CanvasRect::from_xywh(0, 0, size.0, size.1))).filter(|r| !r.is_empty()) {
            let (x0, y0) = (drawn.x0() as u32 / TILE, drawn.y0() as u32 / TILE);
            let (x1, y1) = ((drawn.x1() as u32).div_ceil(TILE), (drawn.y1() as u32).div_ceil(TILE));
            self.carry(&picture, &self.back, waiting, None, [x0, y0, x1 - x0, y1 - y0]);
            for y in y0..y1 {
                has[(y * across + x0) as usize..(y * across + x1) as usize].fill(true);
            }
        }
        self.picture = Some(picture);
    }

    /// Draw a stroke on the picture, as `DarklyEngine` does one it has all
    /// of when it ends, and give back where it may have changed it.
    fn stroke(&self, picture: &mut Picture, brush: &Sized, trace: &Trace) -> Option<CanvasRect> {
        let first = trace.points.first()?;
        // With nowhere to copy from, a clone brush draws nothing.
        if brush.runner.samples_source() {
            return None;
        }
        let [r, g, b, a] = trace.colour;
        let mut engine = StrokeEngine::new(
            brush.runner.clone(),
            [r, g, b, a * first.strength],
            brush_settings::spacing_config(&brush.graph, canvas_per_reference_px(brush.dpi)),
            brush_settings::base_size(&brush.graph),
            Box::new(PassThrough::new()),
            DIVERGENCE_EPSILON,
            None,
            trace.seed,
            brush_settings::stamp_angle_rate(&brush.graph),
            brush.dpi,
        );
        for (i, point) in trace.points.iter().enumerate() {
            let time = engine.stroke_seconds(time_ms(i));
            engine.stabilize(PaintInformation { pos: [point.at.x, point.at.y], pressure: point.pressure, time, ..Default::default() });
        }
        engine.take_divergence();
        let end = engine.stabilizer_len().checked_sub(1)?;

        let Picture { size: (width, height), texture, view, copies: all } = picture;
        let (width, height) = (*width, *height);
        let (format, pass) = (engine.scratch_format(), engine.dab_pass());
        let at = all.iter().position(|c| c.lifecycle == brush.lifecycle && c.buffer.fits(width, height, format, pass)).unwrap_or_else(|| {
            let buffer = StrokeBuffer::new(&self.device, width, height, &self.pipelines, format, pass);
            all.push(Copies { buffer, lifecycle: brush.lifecycle, stale: None, used: None, new: true });
            all.len() - 1
        });
        let target = GpuPaintTarget::from_canvas_texture(texture, view, PICTURE, CanvasRect::from_xywh(0, 0, width, height));
        let mut encoder = self.device.create_command_encoder(&wgpu::CommandEncoderDescriptor { label: Some("tiles-singly") });
        let copies = &mut all[at];
        let local = |rect: CanvasRect| target.canvas_frame().canvas_to_layer_rect(rect);
        let reset = if std::mem::take(&mut copies.new) {
            copies.buffer.save_pre_stroke(&self.device, &mut encoder, &self.pipelines, &target);
            None
        } else {
            if let Some(stale) = copies.stale.and_then(local) {
                let at = (stale.x0(), stale.y0());
                darkly::gpu::blit_region(&mut encoder, texture, at, copies.buffer.pre_stroke_texture(), at, stale.width, stale.height);
            }
            Some(joined(copies.stale, copies.used).and_then(local).unwrap_or(LayerRect::from_xywh(0, 0, 0, 0)))
        };
        (copies.stale, copies.used) = (None, None);

        self.pipelines.reset_uniform_rings();
        let (scratch, pre_stroke_texture, pre_stroke_bind_group, source_override) = copies.buffer.parts_for_brush_ctx();
        let mut gpu = BrushGpuContext {
            encoder,
            device: &self.device,
            queue: &self.queue,
            pipelines: &self.pipelines,
            selection_bind_group: self.pipelines.default_selection_bind_group(),
            canvas_width: width,
            canvas_height: height,
            canvas_origin: [0, 0],
            blend_mode: 0,
            view_rotation: 0.0,
            dpi_factor: canvas_per_reference_px(brush.dpi),
            perf: BrushPerfCounters::default(),
            stroke: Some(StrokeResources { scratch, paint_target: target, pre_stroke_texture, pre_stroke_bind_group, source_override }),
            preview: None,
            dab_batch: DabBatch::default(),
            batch: None,
        };
        engine.begin_stroke(&mut gpu, reset);
        engine.render_from_stabilized_range_to(&mut gpu, 0, end);
        let changed = engine.save_points.full_bbox().filter(|r| !r.is_empty());
        if let (Some(changed), Some(stroke)) = (changed, &mut gpu.stroke) {
            stroke.paint_target = target.limited_to(changed);
            engine.commit(&mut gpu);
        }
        gpu.submit_final();
        for copies in all.iter_mut() {
            copies.stale = joined(copies.stale, changed);
        }
        all[at].used = changed;
        changed
    }
}
