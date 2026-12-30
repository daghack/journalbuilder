//! What's happened to a page, worked on the GPU (`gpu_damage`) and on the CPU
//! (`damage`): it has to look the same either way. Needs a GPU, and passes
//! without checking anything where there isn't one.

use image::{Rgba, RgbaImage};
use parry2d::bounding_volume::Aabb;
use parry2d::math::Vec2;
use rayon::prelude::*;
use scribe::journal::compose::Placed;
use scribe::journal::damage::{self, Bleed, Crumple, Deckle, Effect, Fire, Fold, Gutter, Side, Stains, Sun, Tear, Wear};
use scribe::journal::darkly;
use scribe::journal::gpu_damage::GpuDamage;
use scribe::journal::parchment::{Paper, Sheet};
use scribe::journal::water::Water;

/// The page's size, in units.
const PAGE: Vec2 = Vec2::new(420.0, 330.0);

fn page() -> Aabb {
    Aabb::new(Vec2::ZERO, PAGE)
}

fn square(x0: f32, y0: f32, x1: f32, y1: f32) -> Vec<Vec2> {
    vec![Vec2::new(x0, y0), Vec2::new(x1, y0), Vec2::new(x1, y1), Vec2::new(x0, y1)]
}

fn blob(x: f32, y: f32, across: f32, down: f32) -> Vec<Vec2> {
    (0..40).map(|k| k as f32 / 40.0 * std::f32::consts::TAU).map(|a| Vec2::new(x + across * a.cos(), y + down * a.sin())).collect()
}

/// Rows of marks in two inks, on the pixels from `at`: the same marks
/// wherever on the page those are.
fn ink(at: (i64, i64), size: (u32, u32), scale: f32) -> Placed {
    let image = RgbaImage::from_fn(size.0, size.1, |x, y| {
        let (x, y) = ((at.0 as f32 + x as f32 + 0.5) / scale, (at.1 as f32 + y as f32 + 0.5) / scale);
        let row = (y / 22.0).floor();
        let on = (6.0 - (y - row * 22.0 - 11.0).abs()).min(8.0 * ((x * 0.21).sin() + (x * 0.083 + row).cos() - 0.3)).clamp(0.0, 1.0);
        let within = x > 25.0 && x < PAGE.x - 25.0 && y > 20.0 && y < PAGE.y - 20.0;
        let colour = if row as i32 % 3 == 0 { [155, 35, 24] } else { [43, 29, 18] };
        Rgba([colour[0], colour[1], colour[2], if within { (on * 235.0) as u8 } else { 0 }])
    });
    Placed { image, at }
}

/// How a pixel looks on a white page.
fn seen(p: &Rgba<u8>, i: usize) -> f32 {
    255.0 + (p.0[i] as f32 - 255.0) * p.0[3] as f32 / 255.0
}

/// How far apart two pixels look, of 255.
fn apart(a: &Rgba<u8>, b: &Rgba<u8>) -> f32 {
    (0..3).map(|i| (seen(a, i) - seen(b, i)).abs()).fold(a.0[3].abs_diff(b.0[3]) as f32, f32::max)
}

/// The GPU's page has to look as the CPU's does: hardly off on average (each
/// effect rounds a little differently), no lighter or darker for it, and
/// plainly off only at a pixel here and there, where a speck or an edge falls
/// just one side of a line or the other.
fn check(what: &str, effects: &[Effect], cpu: &RgbaImage, gpu: &RgbaImage) {
    assert_eq!(cpu.dimensions(), gpu.dimensions(), "{what}");
    let pixels = (cpu.width() * cpu.height()) as f32;
    let off: Vec<f32> = cpu.pixels().zip(gpu.pixels()).map(|(a, b)| apart(a, b)).collect();
    let mean = off.iter().sum::<f32>() / pixels;
    let lean = cpu.pixels().zip(gpu.pixels()).map(|(a, b)| (0..3).map(|i| seen(b, i) - seen(a, i)).sum::<f32>() / 3.0).sum::<f32>() / pixels;
    let plainly = off.iter().filter(|d| **d > 6.0).count();
    assert!(mean <= 0.25 + 0.03 * effects.len() as f32 && lean.abs() <= 0.1 && plainly <= 3 + off.len() / 100_000,
        "{what}: off by {mean} of 255 on average ({lean} lighter), and {plainly} of {pixels} pixels plainly so");
}

fn gpu() -> Option<GpuDamage> {
    if let Err(err) = darkly::check_gpu() {
        println!("skipped: {err}");
        return None;
    }
    GpuDamage::new(&darkly::new_engine(1, 1))
}

/// Everything that can happen to a page, one way and another.
fn effects() -> Vec<(&'static str, Vec<Effect>)> {
    let lines = || vec![vec![Vec2::new(-5.0, 150.0), Vec2::new(210.0, 165.0), Vec2::new(425.0, 158.0)], vec![Vec2::new(200.0, 0.0), Vec2::new(200.0, 330.0)]];
    let rip = || vec![vec![Vec2::new(-5.0, 90.0), Vec2::new(120.0, 100.0), Vec2::new(240.0, 85.0)]];
    let corner = || vec![square(300.0, -20.0, 460.0, 120.0)];
    let water = || Water { seed: 7, ..Water::new(vec![blob(190.0, 160.0, 130.0, 100.0)]) };
    let fire = || Fire { seed: 4, ..Fire::new(vec![square(250.0, 190.0, 450.0, 360.0)]) };
    let sun = || Sun { seed: 6, ..Sun::default() };
    let gutter = |side| Effect::Gutter(Gutter { side, width: 90.0, ..Gutter::default() });
    vec![
        ("nothing", vec![]),
        ("water", vec![Effect::Water(water())]),
        ("water with many rings", vec![Effect::Water(Water { rings: 20, ring_gap: 6.0, ..water() })]),
        ("water with no ink moved", vec![Effect::Water(Water { bleed: 0.0, runs: 0.0, lift: 0.0, halo: 0.0, ..water() })]),
        ("water in two places", vec![Effect::Water(Water { browning: 0.3, ..Water::new(vec![blob(80.0, 80.0, 40.0, 60.0), blob(330.0, 200.0, 60.0, 40.0)]) })]),
        ("water off the page", vec![Effect::Water(Water::new(vec![square(900.0, 900.0, 950.0, 950.0)])), Effect::Water(Water::new(vec![]))]),
        ("a bleed", vec![Effect::Bleed(Bleed { seed: 2, ..Bleed::default() })]),
        ("a running bleed", vec![Effect::Bleed(Bleed { seed: 3, bleed: 3.0, halo: 1.5, runs: 0.7, ..Bleed::default() })]),
        ("a bleed going nowhere", vec![Effect::Bleed(Bleed { bleed: 0.0, ..Bleed::default() })]),
        ("a fire", vec![Effect::Fire(fire())]),
        ("a fire with sparks and smoke", vec![Effect::Fire(Fire { pinholes: 2.0, soot: 1.5, ..fire() })]),
        ("a clean fire", vec![Effect::Fire(Fire { pinholes: 0.0, soot: 0.0, curl: 0.0, ..fire() })]),
        ("a fire round the page", vec![Effect::Fire(Fire::new(vec![square(-30.0, -30.0, 450.0, 360.0), square(60.0, 60.0, 360.0, 270.0).into_iter().rev().collect()]))]),
        ("folds", vec![Effect::Fold(Fold { seed: 3, ..Fold::new(lines()) })]),
        ("a worn ridge", vec![Effect::Fold(Fold { valley: false, wear: 2.0, grime: 1.5, ..Fold::new(lines()) })]),
        ("a fold along nothing", vec![Effect::Fold(Fold::new(vec![])), Effect::Fold(Fold::new(vec![vec![Vec2::new(50.0, 50.0); 3]]))]),
        ("a crumple", vec![Effect::Crumple(Crumple { seed: 1, ..Crumple::default() })]),
        ("a small, dirty crumple", vec![Effect::Crumple(Crumple { seed: 2, size: 20.0, grime: 2.0, wear: 2.0, ..Crumple::default() })]),
        ("a corner torn off", vec![Effect::Tear(Tear { seed: 5, ..Tear::new(corner(), vec![]) })]),
        ("a rip", vec![Effect::Tear(Tear { gap: 20.0, ..Tear::new(vec![], rip()) })]),
        ("a corner torn off and a rip", vec![Effect::Tear(Tear::new(corner(), rip()))]),
        ("sun", vec![Effect::Sun(sun())]),
        ("sun on what's covered", vec![Effect::Sun(Sun { covered: vec![square(120.0, 80.0, 300.0, 250.0)], fade: 0.8, ..sun() })]),
        ("wear", vec![Effect::Wear(Wear::default())]),
        ("a poor photocopy", vec![Effect::Wear(Wear { seed: 8, wear: 0.6, contrast: 1.0, scatter: 1.0 })]),
        ("wear with no toner", vec![Effect::Wear(Wear { scatter: 0.0, ..Wear::default() })]),
        ("stains", vec![Effect::Stains(Stains::default())]),
        ("soft stains in one place", vec![Effect::Stains(Stains { count: 12, size: 80.0, soft: 30.0, region: vec![square(50.0, 50.0, 200.0, 280.0)], ..Stains::default() })]),
        ("no stains", vec![Effect::Stains(Stains { count: 0, ..Stains::default() })]),
        ("gutters", vec![gutter(Side::Left), gutter(Side::Right), gutter(Side::Top), gutter(Side::Bottom)]),
        ("deckled edges", vec![Effect::Deckle(Deckle::default())]),
        ("a deckled edge", vec![Effect::Deckle(Deckle { seed: 9, sides: vec![Side::Bottom], width: 25.0, feather: 12.0 })]),
        ("everything", vec![
            Effect::Stains(Stains::default()), Effect::Sun(sun()), Effect::Water(water()), Effect::Fold(Fold::new(lines())), Effect::Crumple(Crumple::default()),
            Effect::Bleed(Bleed::default()), Effect::Tear(Tear::new(corner(), rip())), Effect::Fire(fire()), Effect::Wear(Wear::default()), gutter(Side::Left), Effect::Deckle(Deckle::default()),
        ]),
    ]
}

fn sheet(corner: (i64, i64), size: (u32, u32), scale: f32, paper: Paper) -> Sheet {
    Sheet { corner, size, scale, seed: 3, paper }
}

/// Every effect, at a few scales: on parchment, and as what's left of the
/// ink, with and without what marks the paper.
#[test]
fn every_effect_looks_the_same_on_the_gpu() {
    let Some(gpu) = gpu() else { return };
    let mut cases = Vec::new();
    for (what, effects) in effects() {
        for scale in [0.4, 1.0, 1.7] {
            cases.push((what, effects.clone(), scale));
        }
    }
    cases.into_par_iter().for_each(|(what, effects, scale)| {
        let size = ((PAGE.x * scale) as u32, (PAGE.y * scale) as u32);
        let (ink, sheet) = (ink((0, 0), size, scale), sheet((0, 0), size, scale, Paper::Parchment));
        let on_gpu = darkly::block_on(gpu.on_parchment(&effects, &ink, &sheet, None, page())).unwrap().expect("it fits");
        check(&format!("{what} on parchment at {scale}"), &effects, &damage::on_parchment(&effects, &ink, &sheet, None, page()), &on_gpu);
        for marks in [true, false] {
            let on_gpu = darkly::block_on(gpu.on_ink(&effects, &ink, page(), scale, marks)).unwrap().expect("it fits");
            check(&format!("{what} on ink at {scale}, marks {marks}"), &effects, &damage::on_ink(&effects, &ink, page(), scale, marks), &on_gpu);
        }
    });
}

/// A tile of a page, with ink on only some of it, out past the page's edge
/// and on every paper; and a page that's drawn on something else already.
#[test]
fn parts_of_pages_and_other_papers_look_the_same_on_the_gpu() {
    let Some(gpu) = gpu() else { return };
    let scale = 1.3;
    let (corner, size) = ((-37, 90), (300, 361));
    let ink = ink((41, 103), (180, 222), scale);
    let drawn_on = RgbaImage::from_fn(size.0, size.1, |x, y| Rgba([200, 180 + (x % 40) as u8, 150, if (x / 50 + y / 60) % 3 == 0 { 0 } else { 255 }]));
    effects().into_par_iter().for_each(|(what, effects)| {
        for paper in [Paper::Parchment, Paper::Cream, Paper::Photocopy] {
            let sheet = sheet(corner, size, scale, paper);
            let on_gpu = darkly::block_on(gpu.on_parchment(&effects, &ink, &sheet, None, page())).unwrap().expect("it fits");
            check(&format!("{what} on part of a page of {paper:?}"), &effects, &damage::on_parchment(&effects, &ink, &sheet, None, page()), &on_gpu);
        }
        let sheet = sheet(corner, size, scale, Paper::Parchment);
        let on_gpu = darkly::block_on(gpu.on_parchment(&effects, &ink, &sheet, Some(&drawn_on), page())).unwrap().expect("it fits");
        check(&format!("{what} on a drawing"), &effects, &damage::on_parchment(&effects, &ink, &sheet, Some(drawn_on.clone()), page()), &on_gpu);
        let on_gpu = darkly::block_on(gpu.on_ink(&effects, &ink, page(), scale, true)).unwrap().expect("it fits");
        check(&format!("{what} on part of a page's ink"), &effects, &damage::on_ink(&effects, &ink, page(), scale, true), &on_gpu);
    });
}

/// Canvases of hardly anything, at any scale.
#[test]
fn the_smallest_image_can_be_damaged_on_the_gpu() {
    let Some(gpu) = gpu() else { return };
    for scale in [0.1, 1.0, 3.0] {
        for size in [(1, 1), (40, 1), (1, 40)] {
            let dot = Aabb::new(Vec2::ZERO, Vec2::new(size.0 as f32, size.1 as f32) / scale);
            let ink = Placed { image: RgbaImage::from_pixel(size.0, size.1, Rgba([40, 30, 20, 255])), at: (0, 0) };
            for (what, effects) in effects() {
                let image = darkly::block_on(gpu.on_ink(&effects, &ink, dot, scale, true)).unwrap().expect("it fits");
                assert_eq!(image.dimensions(), size, "{what}");
            }
        }
    }
}
