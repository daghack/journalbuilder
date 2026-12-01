//! The Darkly worker: a thread of its own with a Darkly engine kept warm,
//! which renders a page as `journalbuild` does (at supersample 1) for the
//! quick preview. The render worker hands it a page's rendered canvases
//! (a page can't move between threads; its canvases can), and it answers
//! the app directly.

use std::panic::AssertUnwindSafe;
use std::time::{Duration, Instant};

use image::RgbaImage;
use scribe::journal::canvas::Canvas;
use scribe::journal::darkly::{self, DarklyEngine};
use scribe::journal::publish;
use smol::channel::Sender;

use crate::worker::{to_bgra, Reply};

/// A page to render.
pub struct Job {
    /// The app's number for the request, so it can tell the answer to its
    /// latest.
    pub request: u64,
    /// The run the page is of.
    pub generation: u64,
    pub entry: String,
    pub label: String,
    pub canvases: Vec<Canvas>,
    /// Pixels per page unit.
    pub scale: f32,
    pub parchment: bool,
    /// What the page drew (see `worker::fingerprint`), to tell later
    /// whether the render is out of date.
    pub fingerprint: u64,
}

pub struct Rendered {
    pub request: u64,
    pub generation: u64,
    pub entry: String,
    pub label: String,
    pub scale: f32,
    pub parchment: bool,
    pub fingerprint: u64,
    /// The image, in BGRA, and where its top left corner is, in page
    /// units; none if the page has nothing on it; or why there's no image.
    pub image: Result<Option<(RgbaImage, [f32; 2])>, String>,
    pub took: Duration,
}

/// How often it says how far through a render it is.
const PROGRESS_EVERY: Duration = Duration::from_millis(100);

/// Start the thread, which answers on `outbox`; jobs go to what it gives
/// back. Only the latest job waiting is done.
pub fn spawn(outbox: Sender<Reply>) -> Sender<Job> {
    let (jobs, inbox) = smol::channel::unbounded::<Job>();
    std::thread::Builder::new()
        .name("journaledit darkly".into())
        .spawn(move || {
            // Set the GPU up now, so the first render's quick.
            let mut engine: Option<Result<DarklyEngine, String>> = Some(darkly::block_on(darkly::new_engine_async(1, 1)));
            while let Ok(mut job) = inbox.recv_blocking() {
                while let Ok(newer) = inbox.try_recv() {
                    job = newer;
                }
                let started = Instant::now();
                let Job { request, generation, entry, label, canvases, scale, parchment, fingerprint } = job;
                let warm = engine.get_or_insert_with(|| darkly::block_on(darkly::new_engine_async(1, 1)));
                let image = match warm {
                    Err(err) => Err(format!("Darkly can't render here: {}", err)),
                    Ok(warm) => {
                        let rendered = std::panic::catch_unwind(AssertUnwindSafe(|| render(canvases, &label, scale, parchment, request, warm, &outbox)));
                        rendered.unwrap_or_else(|panic| {
                            // Start again with a fresh engine next time.
                            engine = None;
                            let why = panic.downcast_ref::<String>().cloned().or_else(|| panic.downcast_ref::<&str>().map(|s| s.to_string()));
                            Err(format!("Darkly failed: {}", why.unwrap_or_else(|| "it panicked".into())))
                        })
                    }
                };
                let rendered = Rendered { request, generation, entry, label, scale, parchment, fingerprint, image, took: started.elapsed() };
                if outbox.send_blocking(Reply::Darkly(rendered)).is_err() {
                    break;
                }
            }
        })
        .expect("the Darkly thread starts");
    jobs
}

fn render(canvases: Vec<Canvas>, label: &str, scale: f32, parchment: bool, request: u64, engine: &mut DarklyEngine, outbox: &Sender<Reply>) -> Result<Option<(RgbaImage, [f32; 2])>, String> {
    let settings = publish::Render { scale, supersample: 1.0, parchment };
    let mut said = Instant::now();
    let mut progress = |done: f32| {
        if said.elapsed() >= PROGRESS_EVERY {
            said = Instant::now();
            let _ = outbox.try_send(Reply::DarklyProgress { request, done });
        }
    };
    let placed = darkly::block_on(publish::page_image_placed(canvases, label, engine, &settings, &mut progress))?;
    Ok(placed.map(|(mut image, (x, y))| {
        to_bgra(&mut image);
        (image, [x as f32 / scale, y as f32 / scale])
    }))
}
