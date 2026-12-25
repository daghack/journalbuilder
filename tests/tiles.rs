//! Draws canvases with Darkly's engine and in tiles, the exact way and the
//! quick way (`journalbuild --renderer darkly`, `exact` and `tiles`), and
//! compares them, pixel by pixel. Needs a GPU, and passes without checking
//! anything where there isn't one.

use scribe::journal::canvas::Canvas;
use scribe::journal::darkly::{self, StrokesBy};
use scribe::journal::rhaientries::{FinishedPage, Journal, JournalEngine, Resources};
use std::rc::Rc;

/// What the scripts below draw with.
const PRELUDE: &str = r##"
	seed(7);
	const RED = "#9b2318"; const GOLD = "#c99a2e"; const BLUE = "#23407a"; const GREEN = "#2f6b3a"; const INK = "#2b1d12";
	let page = new_canvas();
	// The page's corners, so every page is the same size.
	page.add(new_path().move_to(vec2(0, 0)).line_to(vec2(400, 0)).line_to(vec2(400, 300)).line_to(vec2(0, 300)).close(), pen(INK, "Ink Pen", 2, 0));
	fn pen(colour, brush, size, jitter) {
		new_style(new_brush_style(colour, brush, #{ brush_size: size, min_pressure: 0.3, max_pressure: 0.9, color_jitter: jitter }), new_handwriting_style())
	}
	fn wave(x, y, w, h) {
		new_path().move_to(vec2(x, y)).cubic_to(vec2(x + w * 0.6, y - h), vec2(x + w * 0.4, y + h * 1.5), vec2(x + w, y + h * 0.4))
	}
"##;

fn canvases(script: &str) -> Vec<Canvas> {
    let library = Resources::library();
    let mut engine = JournalEngine::with_resources(Rc::new(library.glyphset_book().unwrap()), library);
    let script = format!("{PRELUDE}\n{script}\njournal_entry.add(new_page(#{{ name: \"page\", margin: 0 }}).add(page));\n");
    let entry = engine.build_entry_str(&script).unwrap_or_else(|e| panic!("{e}"));
    on(entry.finished(None))
}

fn on(pages: Vec<FinishedPage>) -> Vec<Canvas> {
    pages.into_iter().flat_map(|page| page.canvases).map(|(_, canvas)| canvas).collect()
}

/// How far apart two pixels look, of 255, on a white page.
fn apart(a: &image::Rgba<u8>, b: &image::Rgba<u8>) -> u8 {
    let seen = |p: &image::Rgba<u8>, i: usize| 255.0 + (p.0[i] as f32 - 255.0) * p.0[3] as f32 / 255.0;
    (0..3).map(|i| (seen(a, i) - seen(b, i)).abs()).fold(a.0[3].abs_diff(b.0[3]) as f32, f32::max).round() as u8
}

/// How far tiles may be from what Darkly draws.
struct Limits {
    /// Drawn the exact way: how many of a render's pixels may differ, and by
    /// how much of 255.
    few: usize,
    most: u8,
    /// Drawn the quick way: how many in a thousand of its inked pixels may
    /// differ by more than 8 of 255, and on average, how far off they may be,
    /// and how much lighter or darker.
    off: f32,
    mean: f32,
    lean: f32,
}

/// Draw canvases each way, each at some scales and supersampled, and check
/// that tiles come out near enough what Darkly draws. `batched` is whether
/// Darkly's strokes share its work, as they do outside of tests.
fn check(name: &str, canvases: &[Canvas], scales: &[(f32, f32)], batched: bool, limits: Limits) {
    if let Err(err) = darkly::check_gpu() {
        println!("skipped: {err}");
        return;
    }
    let mut engine = darkly::new_engine(64, 64);
    engine.set_batch_painting(batched);
    for (i, canvas) in canvases.iter().enumerate() {
        for &(scale, supersample) in scales {
            let [darklys, exact, quick] = [StrokesBy::Darkly, StrokesBy::ExactTiles, StrokesBy::Tiles].map(|by| darkly::render(canvas, &mut engine, scale, supersample, by));
            assert_eq!(darklys.dimensions(), exact.dimensions());
            assert_eq!(darklys.dimensions(), quick.dimensions());
            let inked = darklys.pixels().filter(|p| p.0[3] > 0).count();
            assert!(inked > 100, "{name}, canvas {i}: only {inked} pixels have ink");
            let at = format!("{name}, canvas {i} at {scale}, {supersample} times as fine");

            let off: Vec<u8> = darklys.pixels().zip(exact.pixels()).map(|(a, b)| apart(a, b)).filter(|d| *d > 0).collect();
            let furthest = off.iter().max().copied().unwrap_or(0);
            assert!(off.len() <= limits.few && furthest <= limits.most, "{at}: {} of {inked} inked pixels differ, by up to {furthest}", off.len());

            let light = |p: &image::Rgba<u8>| 255.0 + (p.0[..3].iter().map(|c| *c as f32).sum::<f32>() / 3.0 - 255.0) * p.0[3] as f32 / 255.0;
            let pairs = || darklys.pixels().zip(quick.pixels());
            let off = pairs().filter(|(a, b)| apart(a, b) > 8).count() as f32 * 1000.0 / inked as f32;
            let mean = pairs().map(|(a, b)| apart(a, b) as f32).sum::<f32>() / inked as f32;
            let lean = pairs().map(|(a, b)| light(b) - light(a)).sum::<f32>() / inked as f32;
            println!("{at}, quickly: {off:.2} in a thousand off by more than 8, {mean:.3} of 255 apart, {lean:+.3} lighter");
            assert!(off <= limits.off && mean <= limits.mean && lean.abs() <= limits.lean,
                "{at}, quickly: {off:.2} in a thousand off by more than 8, {mean:.3} of 255 apart, {lean:+.3} lighter");
        }
    }
}

const SCALES: [(f32, f32); 2] = [(1.0, 1.0), (1.3, 2.0)];

#[test]
fn the_smoke_fixture() {
    let journal = Journal::open(concat!(env!("CARGO_MANIFEST_DIR"), "/tests/smoke_journals/smoke")).unwrap();
    let mut engine = journal.engine(Resources::library()).unwrap();
    let entry = journal.build_entry(&mut engine, "smoke").unwrap();
    check("smoke", &on(entry.finished(None)), &[(1.0, 2.0)], true, Limits { few: 5, most: 1, off: 15.0, mean: 1.0, lean: 0.1 });
}

#[test]
fn plain_strokes_of_every_brush() {
    let script = r#"
        let reads = ["Blur", "Clone", "Harrow", "Liquify", "Rough Watercolor", "Sanguine", "Sepia Wash", "Smooth Watercolor", "Smudge"];
        let i = 0;
        for brush in brush_names() {
            if brush in reads { continue; }
            let y = 20 + (i / 3) * 24;
            for k in 0..3 {
                // Jitter makes colours that fall between the 256 levels.
                page.add(wave(20 + (i % 3) * 125 + k * 36, y, 40, 16), pen([RED, "rgba(35, 64, 122, 0.4)", GREEN][k], brush, 5 + k * 3, 0.1));
            }
            i += 1;
        }
    "#;
    check("brushes", &canvases(script), &SCALES, true, Limits { few: 10, most: 1, off: 4.0, mean: 0.5, lean: 0.1 });
}

#[test]
fn a_gradient_of_every_kind_on_every_stroke() {
    let script = r#"
        // Something underneath, to show through.
        page.add(new_rectangle(vec2(200, 150), 360, 260).hatch(12.0, #{ angle: 0.5 }), pen(INK, "Ink Pen", 3, 0));
        let gradients = [
            new_gradient([RED, [0.3, GOLD], [0.6, GREEN], BLUE]),
            new_gradient([GOLD, [0.5, RED], INK], #{ vertical: true }),
            new_gradient([GREEN, "rgba(155, 35, 24, 0.5)"], #{ from: vec2(20, 150), to: vec2(380, 200) }),
            new_gradient([INK, GOLD, "rgba(155, 35, 24, 0.3)"], #{ center: vec2(200, 240), radius: 120 }),
        ];
        for (gradient, i) in gradients {
            for (brush, k) in ["Ink Pen", "Rough Ink", "Airbrush"] {
                page.add(wave(20 + k * 60, 40 + i * 64 + k * 12, 220, 34), pen(gradient, brush, 6 + 3 * k, 0.1));
            }
        }
    "#;
    check("gradients", &canvases(script), &SCALES, true, Limits { few: 20, most: 1, off: 1.0, mean: 0.5, lean: 0.25 });
}

#[test]
fn strokes_that_read_the_page_among_others() {
    let script = r#"
        let along = new_gradient([RED, GOLD, BLUE]);
        for colour in [INK, along] {
            for (brush, i) in ["Smudge", "Liquify", "Blur", "Rough Watercolor", "Smooth Watercolor"] {
                let y = 50 + i * 36;
                for k in 0..3 { page.add(wave(30, y + k * 9, 330, 20), pen(colour, "Ink Pen", 5, 0)); }
                page.add(wave(120, y + 30, 90, -40), pen(colour, brush, 16, 0));
                page.add(wave(200, y - 8, 60, 50), pen(colour, brush, 24, 0));
                page.add(wave(220, y + 10, 100, 10), pen(colour, "Blur", 20, 0));
                page.add(wave(240, y + 20, 100, -10), pen(colour, brush, 12, 0));
                page.add(wave(60, y + 14, 300, 6), pen(colour, "Rough Ink", 4, 0));
            }
        }
    "#;
    // Batched, Darkly draws a watercolour after a Blur with some of what
    // the Blur left in the buffer they share.
    check("reading", &canvases(script), &SCALES, false, Limits { few: 300, most: 6, off: 6.0, mean: 0.5, lean: 0.1 });
}

#[test]
fn fills_between_strokes_and_strokes_past_the_edges() {
    let script = r#"
        for k in 0..6 {
            page.add(wave(-20 + k * 60, 20 + k * 45, 460, 60), pen([RED, GREEN, GOLD][k % 3], "Rough Ink", 14, 0));
            page.add(#{ fill: new_rectangle(vec2(60 + k * 55, 150), 40, 220) }, #{ fill: pen("rgba(35, 64, 122, 0.3)", "Ink Pen", 2, 0) });
        }
    "#;
    check("fills", &canvases(script), &SCALES, true, Limits { few: 0, most: 0, off: 0.5, mean: 0.75, lean: 0.4 });
}

#[test]
fn fills_of_every_kind() {
    let script = r#"
        let ways = [#{}, #{ soft: 9 }, #{ ragged: 2.5 }, #{ grain: 0.4 }, #{ soft: 4, ragged: 2, grain: 0.2, offset: vec2(3.3, -2.1) },
            #{ texture: "leaf", wear: 0.4 }, #{ texture: "wash" }, #{ texture: "wash", ragged: 1.5, grain: 0.3 }];
        let colours = [RED, "rgba(35, 64, 122, 0.4)",
            new_gradient([RED, [0.3, GOLD], [0.6, "rgba(47, 107, 58, 0.3)"], BLUE]),
            new_gradient([GREEN, "rgba(155, 35, 24, 0.5)"], #{ from: vec2(20, 150), to: vec2(380, 200) }),
            new_gradient([INK, GOLD, "rgba(155, 35, 24, 0.3)"], #{ center: vec2(200, 140), radius: 170 })];
        for (way, i) in ways {
            for (colour, k) in colours {
                // A star that goes over itself, a ring, and a sliver.
                let at = vec2(24 + i * 50, 30 + k * 58);
                page.add(new_polygon(at, 30, 7, #{ step: 3 }).flood(#{ color: colour, color_jitter: 0.1 * (k % 2) }, way));
                page.add(new_circle(at + vec2(22, 6), 17).flood(#{ color: colour }, way));
                page.add(new_rectangle(at + vec2(4, 27), 45, 0.8).flood(#{ color: colour }, way));
            }
        }
    "#;
    check("every fill", &canvases(script), &SCALES, true, Limits { few: 0, most: 0, off: 1.0, mean: 0.1, lean: 0.05 });
}
