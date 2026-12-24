//! Draws canvases with Darkly's engine and in tiles (`journalbuild
//! --renderer tiles`) and compares them, pixel by pixel. Needs a GPU, and
//! passes without checking anything where there isn't one.

use scribe::journal::canvas::Canvas;
use scribe::journal::darkly;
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

/// Draw canvases both ways, each at some scales and supersampled, and check
/// that no more than `few` pixels of one differ, by no more than `most` of
/// 255. `batched` is whether Darkly's strokes share its work, as they do
/// outside of tests.
fn check(name: &str, canvases: &[Canvas], scales: &[(f32, f32)], batched: bool, few: usize, most: u8) {
    if let Err(err) = darkly::check_gpu() {
        println!("skipped: {err}");
        return;
    }
    let mut engine = darkly::new_engine(64, 64);
    engine.set_batch_painting(batched);
    for (i, canvas) in canvases.iter().enumerate() {
        for &(scale, supersample) in scales {
            let [darklys, tiles] = [false, true].map(|tiles| darkly::render(canvas, &mut engine, scale, supersample, tiles));
            assert_eq!(darklys.dimensions(), tiles.dimensions());
            let inked = darklys.pixels().filter(|p| p.0[3] > 0).count();
            assert!(inked > 100, "{name}, canvas {i}: only {inked} pixels have ink");
            let off: Vec<u8> = darklys.pixels().zip(tiles.pixels()).map(|(a, b)| apart(a, b)).filter(|d| *d > 0).collect();
            let furthest = off.iter().max().copied().unwrap_or(0);
            assert!(off.len() <= few && furthest <= most,
                "{name}, canvas {i} at {scale}, {supersample} times as fine: {} of {inked} inked pixels differ, by up to {furthest}", off.len());
        }
    }
}

const SCALES: [(f32, f32); 2] = [(1.0, 1.0), (1.3, 2.0)];

#[test]
fn the_smoke_fixture() {
    let journal = Journal::open(concat!(env!("CARGO_MANIFEST_DIR"), "/tests/smoke_journals/smoke")).unwrap();
    let mut engine = journal.engine(Resources::library()).unwrap();
    let entry = journal.build_entry(&mut engine, "smoke").unwrap();
    check("smoke", &on(entry.finished(None)), &[(1.0, 2.0)], true, 5, 1);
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
    check("brushes", &canvases(script), &SCALES, true, 10, 1);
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
    check("gradients", &canvases(script), &SCALES, true, 20, 1);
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
    check("reading", &canvases(script), &SCALES, false, 300, 6);
}

#[test]
fn fills_between_strokes_and_strokes_past_the_edges() {
    let script = r#"
        for k in 0..6 {
            page.add(wave(-20 + k * 60, 20 + k * 45, 460, 60), pen([RED, GREEN, GOLD][k % 3], "Rough Ink", 14, 0));
            page.add(#{ fill: new_rectangle(vec2(60 + k * 55, 150), 40, 220) }, #{ fill: pen("rgba(35, 64, 122, 0.3)", "Ink Pen", 2, 0) });
        }
    "#;
    check("fills", &canvases(script), &SCALES, true, 0, 0);
}
