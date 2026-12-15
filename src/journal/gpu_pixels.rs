//! A canvas's render put together on the GPU: its passes laid one over
//! another (each coloured by its gradient, if it has one), filtered down from
//! a supersampled render, and only then read back, at the output's size.
//!
//! The same work as `render_canvas`'s CPU path (`gradient::colorize`,
//! `compose::over`, `darkly::downsample`), step for step and rounding where
//! it rounds, in WGSL on Darkly's own device. In a browser, where the CPU
//! path runs on one thread, this is most of what a page costs past its
//! strokes; natively it also saves reading back the whole supersampled
//! render for every pass.

use std::cell::RefCell;
use std::sync::{Arc, Mutex};

use image::RgbaImage;
use parry2d::math::Vec2;

use crate::journal::compose::Placed;
use crate::journal::darkly::DarklyEngine;
use crate::journal::parchment::{self, Sheet};
use crate::journal::gradient::{Along, Gradient, GradientKind};

/// How a pass is coloured: its gradient, how its pixels map to canvas units
/// (`page_origin + (pixel + offset) / ratio`), and its strokes' points.
pub struct Colorize<'a> {
    pub gradient: &'a Gradient,
    pub page_origin: Vec2,
    pub offset: (f32, f32),
    pub ratio: Vec2,
    pub along: Option<&'a Along>,
}

/// Filtering down from a supersampled render (see `darkly::downsample`):
/// the render's corner on the page's render grid, how many render pixels
/// each output pixel covers, and the output's corner and size.
pub struct Down {
    pub src_origin: (i64, i64),
    pub k: (f64, f64),
    pub out_origin: (i64, i64),
    pub out_size: (u32, u32),
}

struct Pipelines {
    device: wgpu::Device,
    layer: wgpu::ComputePipeline,
    place: wgpu::ComputePipeline,
    down: wgpu::ComputePipeline,
    sheet: wgpu::ComputePipeline,
}

thread_local! {
    /// Built once per device (one engine per thread, in practice).
    static PIPELINES: RefCell<Option<Arc<Pipelines>>> = const { RefCell::new(None) };
}

fn pipelines(device: &wgpu::Device) -> Arc<Pipelines> {
    PIPELINES.with_borrow_mut(|cached| {
        if let Some(p) = cached.as_ref().filter(|p| p.device == *device) {
            return p.clone();
        }
        let pipeline = |label: &str, source: &str, entry: &str| {
            let module = device.create_shader_module(wgpu::ShaderModuleDescriptor {
                label: Some(label),
                source: wgpu::ShaderSource::Wgsl(source.into()),
            });
            device.create_compute_pipeline(&wgpu::ComputePipelineDescriptor {
                label: Some(label),
                layout: None,
                module: &module,
                entry_point: Some(entry),
                compilation_options: Default::default(),
                cache: None,
            })
        };
        let p = Arc::new(Pipelines {
            device: device.clone(),
            layer: pipeline("journal-layer", include_str!("gpu_pixels.wgsl"), "layer_main"),
            place: pipeline("journal-place", include_str!("gpu_pixels.wgsl"), "place_main"),
            down: pipeline("journal-downsample", include_str!("gpu_downsample.wgsl"), "downsample_main"),
            sheet: pipeline("journal-parchment", include_str!("gpu_parchment.wgsl"), "sheet_main"),
        });
        *cached = Some(p.clone());
        p
    })
}

fn storage(device: &wgpu::Device, label: &str, bytes: &[u8]) -> wgpu::Buffer {
    use wgpu::util::DeviceExt;
    // An empty binding isn't allowed.
    let bytes = if bytes.is_empty() { &[0u8; 16][..] } else { bytes };
    device.create_buffer_init(&wgpu::util::BufferInitDescriptor {
        label: Some(label),
        contents: bytes,
        usage: wgpu::BufferUsages::STORAGE,
    })
}

fn uniform(device: &wgpu::Device, label: &str, words: &[u32]) -> wgpu::Buffer {
    use wgpu::util::DeviceExt;
    device.create_buffer_init(&wgpu::util::BufferInitDescriptor {
        label: Some(label),
        contents: &words.iter().flat_map(|w| w.to_le_bytes()).collect::<Vec<u8>>(),
        usage: wgpu::BufferUsages::UNIFORM,
    })
}

fn words(values: &[f32]) -> impl Iterator<Item = u32> + '_ {
    values.iter().map(|v| v.to_bits())
}

/// A canvas's passes so far, laid one over another on the GPU.
pub struct Layers {
    size: (u32, u32),
    acc: wgpu::Buffer,
    first: bool,
}

impl Layers {
    /// For a render of the engine's canvas size, or `None` if it's too big
    /// for the device to hold as one buffer (the CPU path takes those).
    pub fn new(engine: &DarklyEngine) -> Option<Layers> {
        let (device, _) = engine.wgpu();
        let size = engine.canvas_dimensions();
        let bytes = size.0 as u64 * size.1 as u64 * 4;
        let limits = device.limits();
        if bytes == 0 || bytes > limits.max_storage_buffer_binding_size || bytes > limits.max_buffer_size {
            return None;
        }
        let acc = device.create_buffer(&wgpu::BufferDescriptor {
            label: Some("journal-layers"),
            size: bytes,
            // COPY_DST to clear it, for a fill that comes first.
            usage: wgpu::BufferUsages::STORAGE | wgpu::BufferUsages::COPY_SRC | wgpu::BufferUsages::COPY_DST,
            mapped_at_creation: false,
        });
        Some(Layers { size, acc, first: true })
    }

    /// Composite the engine's document (one pass's layer) and lay it over
    /// the passes before it, coloured by `colour` if given.
    pub fn add(&mut self, engine: &mut DarklyEngine, colour: Option<&Colorize>) {
        let texture = engine.composite_now();
        assert_eq!(texture.format(), wgpu::TextureFormat::Rgba8Unorm, "Darkly composites to RGBA8");
        assert_eq!((texture.width(), texture.height()), self.size, "the composite is the canvas's size");
        let (device, queue) = engine.wgpu();
        let pipes = pipelines(device);

        let mut stops: Vec<f32> = Vec::new();
        let (mut mode, mut transformed, mut use_points) = (0u32, 0u32, 0u32);
        let (mut inv, mut g, mut grid, mut cell) = ([1.0, 0.0, 0.0, 1.0, 0.0, 0.0], [0.0f32; 4], [0i32; 4], 1.0f32);
        let (mut origin_offset, mut ratio) = ([0.0f32; 4], [1.0f32; 2]);
        let mut starts: Vec<u32> = vec![0, 0];
        let mut points: Vec<f32> = Vec::new();
        if let Some(c) = colour {
            for (at, rgba) in &c.gradient.stops {
                stops.extend([*at, 0.0, 0.0, 0.0]);
                stops.extend(rgba);
            }
            mode = match c.gradient.kind {
                GradientKind::Along | GradientKind::Vertical => 1,
                GradientKind::Linear { from, to } => {
                    g = [from.x, from.y, to.x, to.y];
                    2
                }
                GradientKind::Radial { center, radius } => {
                    g = [center.x, center.y, radius, 0.0];
                    3
                }
            };
            if !c.gradient.transform.is_identity()
                && let Some(back) = c.gradient.transform.inverse() {
                transformed = 1;
                inv = back.0;
            }
            origin_offset = [c.page_origin.x, c.page_origin.y, c.offset.0, c.offset.1];
            ratio = [c.ratio.x, c.ratio.y];
            if let Some(along) = c.along {
                use_points = 1;
                let packed = along.packed();
                cell = packed.cell;
                grid = [packed.origin.0, packed.origin.1, packed.size.0 as i32, packed.size.1 as i32];
                starts = packed.starts;
                points = packed.points;
            }
        }
        let first = std::mem::replace(&mut self.first, false) as u32;
        let mut params: Vec<u32> = vec![self.size.0, self.size.1, first, mode, (stops.len() / 8) as u32, transformed, use_points, 0];
        params.extend(words(&origin_offset));
        params.extend(words(&[ratio[0], ratio[1], cell, 0.0]));
        params.extend(words(&inv[..4]));
        params.extend(words(&[inv[4], inv[5], 0.0, 0.0]));
        params.extend(words(&g));
        params.extend(grid.map(|v| v as u32));

        let to_bytes = |v: &[f32]| v.iter().flat_map(|x| x.to_le_bytes()).collect::<Vec<u8>>();
        let params = uniform(device, "journal-layer-params", &params);
        let stops = storage(device, "journal-stops", &to_bytes(&stops));
        let starts = storage(device, "journal-cells", &starts.iter().flat_map(|x| x.to_le_bytes()).collect::<Vec<u8>>());
        let points = storage(device, "journal-points", &to_bytes(&points));
        let view = texture.create_view(&wgpu::TextureViewDescriptor::default());
        let bind = device.create_bind_group(&wgpu::BindGroupDescriptor {
            label: Some("journal-layer"),
            layout: &pipes.layer.get_bind_group_layout(0),
            entries: &[
                wgpu::BindGroupEntry { binding: 0, resource: params.as_entire_binding() },
                wgpu::BindGroupEntry { binding: 1, resource: wgpu::BindingResource::TextureView(&view) },
                wgpu::BindGroupEntry { binding: 2, resource: self.acc.as_entire_binding() },
                wgpu::BindGroupEntry { binding: 3, resource: stops.as_entire_binding() },
                wgpu::BindGroupEntry { binding: 4, resource: starts.as_entire_binding() },
                wgpu::BindGroupEntry { binding: 5, resource: points.as_entire_binding() },
            ],
        });
        let mut encoder = device.create_command_encoder(&wgpu::CommandEncoderDescriptor { label: Some("journal-layer") });
        {
            let mut pass = encoder.begin_compute_pass(&wgpu::ComputePassDescriptor { label: Some("journal-layer"), timestamp_writes: None });
            pass.set_pipeline(&pipes.layer);
            pass.set_bind_group(0, &bind, &[]);
            pass.dispatch_workgroups(self.size.0.div_ceil(16), self.size.1.div_ceil(16), 1);
        }
        queue.submit([encoder.finish()]);
    }

    /// Lay `image` (pixels worked out on the CPU, such as a fill's) over the
    /// passes before it, where it's placed on the render.
    pub fn place(&mut self, engine: &mut DarklyEngine, image: &Placed) {
        let (device, queue) = engine.wgpu();
        let pipes = pipelines(device);
        let mut encoder = device.create_command_encoder(&wgpu::CommandEncoderDescriptor { label: Some("journal-place") });
        if std::mem::replace(&mut self.first, false) {
            encoder.clear_buffer(&self.acc, 0, None);
        }
        let (w, h) = (image.image.width(), image.image.height());
        // In bands of rows, each as big as a binding may be.
        let band = ((device.limits().max_storage_buffer_binding_size / (w as u64 * 4).max(1)) as u32).clamp(1, h.max(1));
        let raw = image.image.as_raw();
        let mut row = 0;
        while row < h {
            let rows = band.min(h - row);
            let params = uniform(device, "journal-place-params", &[self.size.0, self.size.1, w, rows,
                image.at.0 as i32 as u32, (image.at.1 + row as i64) as i32 as u32, 0, 0]);
            let pixels = storage(device, "journal-placed", &raw[(row * w * 4) as usize..((row + rows) * w * 4) as usize]);
            let bind = device.create_bind_group(&wgpu::BindGroupDescriptor {
                label: Some("journal-place"),
                layout: &pipes.place.get_bind_group_layout(0),
                entries: &[
                    wgpu::BindGroupEntry { binding: 2, resource: self.acc.as_entire_binding() },
                    wgpu::BindGroupEntry { binding: 6, resource: params.as_entire_binding() },
                    wgpu::BindGroupEntry { binding: 7, resource: pixels.as_entire_binding() },
                ],
            });
            {
                let mut pass = encoder.begin_compute_pass(&wgpu::ComputePassDescriptor { label: Some("journal-place"), timestamp_writes: None });
                pass.set_pipeline(&pipes.place);
                pass.set_bind_group(0, &bind, &[]);
                pass.dispatch_workgroups(w.div_ceil(16), rows.div_ceil(16), 1);
            }
            row += rows;
        }
        queue.submit([encoder.finish()]);
    }

    /// The passes put together, filtered down by `down` if given, on their
    /// way back from the GPU.
    pub fn finish(self, engine: &mut DarklyEngine, down: Option<&Down>) -> Readback {
        let (device, queue) = engine.wgpu();
        let (device, queue) = (device.clone(), queue.clone());
        let Some(down) = down else {
            return Readback::start(&device, &queue, &self.acc, self.size);
        };
        let pipes = pipelines(&device);
        let (out_w, out_h) = down.out_size;
        let mut weights: Vec<f32> = Vec::new();
        let mut meta = |list: Vec<(i64, Vec<f32>)>| -> Vec<u8> {
            list.into_iter().flat_map(|(first, w)| {
                let entry = [first as i32, weights.len() as i32, w.len() as i32, 0];
                weights.extend(w);
                entry
            }).flat_map(|v| v.to_le_bytes()).collect()
        };
        let columns = meta(crate::journal::darkly::filter_weights(down.out_origin.0, out_w, down.k.0, down.src_origin.0));
        let rows = meta(crate::journal::darkly::filter_weights(down.out_origin.1, out_h, down.k.1, down.src_origin.1));
        let params = uniform(&device, "journal-downsample-params", &[self.size.0, self.size.1, out_w, out_h]);
        let columns = storage(&device, "journal-columns", &columns);
        let rows = storage(&device, "journal-rows", &rows);
        let weights = storage(&device, "journal-weights", &weights.iter().flat_map(|w| w.to_le_bytes()).collect::<Vec<u8>>());
        let out = device.create_buffer(&wgpu::BufferDescriptor {
            label: Some("journal-downsampled"),
            size: (out_w as u64 * out_h as u64 * 4).max(4),
            usage: wgpu::BufferUsages::STORAGE | wgpu::BufferUsages::COPY_SRC,
            mapped_at_creation: false,
        });
        let bind = device.create_bind_group(&wgpu::BindGroupDescriptor {
            label: Some("journal-downsample"),
            layout: &pipes.down.get_bind_group_layout(0),
            entries: &[
                wgpu::BindGroupEntry { binding: 0, resource: params.as_entire_binding() },
                wgpu::BindGroupEntry { binding: 1, resource: self.acc.as_entire_binding() },
                wgpu::BindGroupEntry { binding: 2, resource: out.as_entire_binding() },
                wgpu::BindGroupEntry { binding: 3, resource: columns.as_entire_binding() },
                wgpu::BindGroupEntry { binding: 4, resource: rows.as_entire_binding() },
                wgpu::BindGroupEntry { binding: 5, resource: weights.as_entire_binding() },
            ],
        });
        let mut encoder = device.create_command_encoder(&wgpu::CommandEncoderDescriptor { label: Some("journal-downsample") });
        {
            let mut pass = encoder.begin_compute_pass(&wgpu::ComputePassDescriptor { label: Some("journal-downsample"), timestamp_writes: None });
            pass.set_pipeline(&pipes.down);
            pass.set_bind_group(0, &bind, &[]);
            pass.dispatch_workgroups(out_w.div_ceil(16), out_h.div_ceil(16), 1);
        }
        queue.submit([encoder.finish()]);
        Readback::start(&device, &queue, &out, (out_w, out_h))
    }
}

/// `ink` on a sheet of parchment, as `publish::page_image_async` lays it on
/// the CPU (`parchment::soak`, `parchment::paint`, `compose::ink_on_paper`),
/// or `None` if the sheet or the ink is too big for the device to hold as
/// one buffer.
pub async fn on_parchment(engine: &DarklyEngine, ink: &Placed, sheet: &Sheet) -> Result<Option<RgbaImage>, String> {
    let (device, queue) = engine.wgpu();
    let (device, queue) = (device.clone(), queue.clone());
    let limits = device.limits();
    let fits = |w: u32, h: u32| {
        let bytes = w as u64 * h as u64 * 4;
        bytes > 0 && bytes <= limits.max_storage_buffer_binding_size && bytes <= limits.max_buffer_size
    };
    let (w, h) = sheet.size;
    if !fits(w, h) || !fits(ink.image.width(), ink.image.height()) {
        return Ok(None);
    }
    let texture = parchment::gpu_texture(sheet);
    let pipes = pipelines(&device);
    let mut params: Vec<u32> = [sheet.corner.0 as i32, sheet.corner.1 as i32, w as i32, h as i32,
        ink.at.0 as i32, ink.at.1 as i32, ink.image.width() as i32, ink.image.height() as i32]
        .map(|v| v as u32).to_vec();
    params.extend(words(&[sheet.scale, texture.min[0], texture.min[1], 0.0]));
    params.extend(words(&[texture.max[0], texture.max[1], 0.0, 0.0]));
    params.extend([texture.speck_origin.0, texture.speck_origin.1, texture.speck_size.0 as i32, texture.speck_size.1 as i32].map(|v| v as u32));
    let params = uniform(&device, "journal-parchment-params", &params);
    let tables = storage(&device, "journal-noise-tables", &texture.tables.iter().flat_map(|v| v.to_le_bytes()).collect::<Vec<u8>>());
    let specks = storage(&device, "journal-specks", &texture.specks.iter().flat_map(|v| v.to_le_bytes()).collect::<Vec<u8>>());
    let ink_buffer = storage(&device, "journal-ink", ink.image.as_raw());
    let out = device.create_buffer(&wgpu::BufferDescriptor {
        label: Some("journal-sheet"),
        size: w as u64 * h as u64 * 4,
        usage: wgpu::BufferUsages::STORAGE | wgpu::BufferUsages::COPY_SRC,
        mapped_at_creation: false,
    });
    let bind = device.create_bind_group(&wgpu::BindGroupDescriptor {
        label: Some("journal-parchment"),
        layout: &pipes.sheet.get_bind_group_layout(0),
        entries: &[
            wgpu::BindGroupEntry { binding: 0, resource: params.as_entire_binding() },
            wgpu::BindGroupEntry { binding: 1, resource: tables.as_entire_binding() },
            wgpu::BindGroupEntry { binding: 2, resource: specks.as_entire_binding() },
            wgpu::BindGroupEntry { binding: 3, resource: ink_buffer.as_entire_binding() },
            wgpu::BindGroupEntry { binding: 4, resource: out.as_entire_binding() },
        ],
    });
    let mut encoder = device.create_command_encoder(&wgpu::CommandEncoderDescriptor { label: Some("journal-parchment") });
    {
        let mut pass = encoder.begin_compute_pass(&wgpu::ComputePassDescriptor { label: Some("journal-parchment"), timestamp_writes: None });
        pass.set_pipeline(&pipes.sheet);
        pass.set_bind_group(0, &bind, &[]);
        pass.dispatch_workgroups(w.div_ceil(16), h.div_ceil(16), 1);
    }
    queue.submit([encoder.finish()]);
    let bytes = Readback::start(&device, &queue, &out, (0, 0)).bytes().await?;
    Ok(Some(RgbaImage::from_raw(w, h, bytes).expect("a pixel per position")))
}

/// An image on its way back from the GPU: copied out of its buffer and
/// mapped when the GPU gets to it, while the CPU goes on with other work.
pub struct Readback {
    #[cfg(not(target_arch = "wasm32"))]
    device: wgpu::Device,
    staging: wgpu::Buffer,
    size: (u32, u32),
    mapped: Arc<Mutex<Option<Result<(), wgpu::BufferAsyncError>>>>,
    #[cfg(target_arch = "wasm32")]
    ready: js_sys::Promise,
}

impl Readback {
    /// Start reading back `buffer`, an image `size` big (or `(0, 0)` for raw
    /// bytes, see `bytes`).
    fn start(device: &wgpu::Device, queue: &wgpu::Queue, buffer: &wgpu::Buffer, size: (u32, u32)) -> Readback {
        let staging = device.create_buffer(&wgpu::BufferDescriptor {
            label: Some("journal-readback"),
            size: buffer.size(),
            usage: wgpu::BufferUsages::COPY_DST | wgpu::BufferUsages::MAP_READ,
            mapped_at_creation: false,
        });
        let mut encoder = device.create_command_encoder(&wgpu::CommandEncoderDescriptor { label: Some("journal-readback") });
        encoder.copy_buffer_to_buffer(buffer, 0, &staging, 0, buffer.size());
        queue.submit([encoder.finish()]);
        let mapped: Arc<Mutex<Option<Result<(), wgpu::BufferAsyncError>>>> = Arc::default();
        let done = mapped.clone();
        #[cfg(target_arch = "wasm32")]
        let ready = {
            let slice = staging.slice(..);
            crate::journal::darkly::browser::when(|wake| slice.map_async(wgpu::MapMode::Read, move |result| {
                *done.lock().unwrap() = Some(result);
                wake();
            }))
        };
        #[cfg(not(target_arch = "wasm32"))]
        staging.slice(..).map_async(wgpu::MapMode::Read, move |result| {
            *done.lock().unwrap() = Some(result);
        });
        Readback {
            #[cfg(not(target_arch = "wasm32"))]
            device: device.clone(),
            staging,
            size,
            mapped,
            #[cfg(target_arch = "wasm32")]
            ready,
        }
    }

    /// The buffer's bytes, once they're back: in a browser, when the
    /// mapping's callback says so; natively, blocking until the GPU's done.
    async fn bytes(self) -> Result<Vec<u8>, String> {
        #[cfg(target_arch = "wasm32")]
        crate::journal::darkly::browser::until(self.ready).await?;
        #[cfg(not(target_arch = "wasm32"))]
        self.device.poll(wgpu::PollType::wait_indefinitely()).map_err(|e| format!("reading a render back failed: {}", e))?;
        let result = self.mapped.lock().unwrap().take().ok_or("reading a render back failed: the GPU never finished")?;
        result.map_err(|e| format!("reading a render back failed: {}", e))?;
        let bytes = self.staging.slice(..).get_mapped_range().to_vec();
        self.staging.unmap();
        Ok(bytes)
    }

    /// The image, once it's back.
    pub async fn image(self) -> Result<RgbaImage, String> {
        let (w, h) = self.size;
        let mut bytes = self.bytes().await?;
        bytes.truncate(w as usize * h as usize * 4);
        Ok(RgbaImage::from_raw(w, h, bytes).expect("a pixel per position"))
    }
}
