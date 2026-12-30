//! What's happened to a page since it was written (`page.add(effect)`):
//! water (`water`), ink bleeding into the paper, fire, folds and crumpling, tears, the sun, stains, and
//! how it was printed and bound: worn print, a gutter's shadow and deckled
//! edges. Each is
//! worked on the page's pixels once its ink is drawn, in the order they
//! were added: on the ink, on the paper, on how the paper catches the
//! light, and on how much of the paper is left.
//!
//! Everything is worked out in canvas units, so it looks the same at any
//! scale.
//!
//! This is the CPU's version. Pages are worked on the GPU (`gpu_damage`),
//! which does the same step for step, unless they're too big for it: a change
//! to an effect has to be made in both.

use image::RgbaImage;
use parry2d::bounding_volume::Aabb;
use parry2d::math::Vec2;
use rayon::prelude::*;
use crate::journal::compose::{self, Placed};
use crate::journal::parchment::{self, Sheet};
use crate::journal::water::{self, blur, distance, rasterize, run_down, smoothstep, under, Noise, Water, Wetted};

type Rgb = [f32; 3];

/// Where the light comes from: the top left.
const LIGHT: Vec2 = Vec2::new(-0.6, -0.8);

/// One thing that happened to the page.
#[derive(Clone, Debug)]
pub enum Effect {
    Water(Water),
    Bleed(Bleed),
    Fire(Fire),
    Fold(Fold),
    Crumple(Crumple),
    Tear(Tear),
    Sun(Sun),
    Wear(Wear),
    Stains(Stains),
    Gutter(Gutter),
    Deckle(Deckle),
}

impl Effect {
    /// How far from a pixel something that marks it can be, in units: how
    /// far past a tile's edges it has to be worked out for tiles to meet.
    fn reach(&self) -> f32 {
        match self {
            Effect::Water(water) => water.edge * 3.0 + water.ring_gap * water.rings as f32 + water.bleed * 12.0 + 60.0,
            // The halo goes four times as far, and its blur three times that;
            // runs have faded away by five of their lengths.
            Effect::Bleed(bleed) => bleed.bleed * 14.0 + if bleed.runs > 0.0 { bleed.run_length * 5.0 } else { 0.0 } + 8.0,
            Effect::Fire(fire) => {
                let smoke: f32 = if fire.soot > 0.0 { 520.0 } else { 0.0 };
                smoke.max(fire.brown * 8.0 + 60.0).max(fire.edge * 2.0 + 180.0)
            }
            Effect::Tear(tear) => tear.edge * 3.0 + tear.peel + tear.gap + 80.0,
            Effect::Sun(sun) => sun.drift + 60.0,
            Effect::Wear(_) => WEAR_SCATTER + 4.0,
            Effect::Stains(stains) => stains.size * 1.2 + stains.soft + 40.0,
            // Worked out at each point alone.
            Effect::Fold(_) | Effect::Crumple(_) | Effect::Gutter(_) | Effect::Deckle(_) => 0.0,
        }
    }
}

/// Ink bled into the paper, all over the page alike.
#[derive(Clone, Debug)]
pub struct Bleed {
    pub seed: u32,
    /// How far the ink spreads.
    pub bleed: f32,
    /// How strong the spread ink's halo is.
    pub halo: f32,
    /// How much ink runs downhill, and about how far.
    pub runs: f32,
    pub run_length: f32,
    /// How much the paper's fibres show in the halo and the runs, 0 to 1.
    pub grain: f32,
}

/// A region burnt away.
#[derive(Clone, Debug)]
pub struct Fire {
    pub outlines: Vec<Vec<Vec2>>,
    pub seed: u32,
    /// How far the burnt edge wanders from the outline.
    pub edge: f32,
    /// How wide the black edge is, about, and the browned paper beyond it.
    pub char: f32,
    pub brown: f32,
    /// Little holes burnt through near the edge, 0 for none.
    pub pinholes: f32,
    /// Smoke gone up the page from it.
    pub soot: f32,
    /// How much the edge curls, catching the light.
    pub curl: f32,
}

/// The page folded along lines and opened out again.
#[derive(Clone, Debug)]
pub struct Fold {
    pub lines: Vec<Vec<Vec2>>,
    pub seed: u32,
    /// How far from flat the folds still stand, and how far from the fold
    /// the paper bends.
    pub depth: f32,
    pub reach: f32,
    /// Ink and paper worn off along it, and dirt worn in.
    pub wear: f32,
    pub grime: f32,
    /// Folded toward the reader (a valley) or away (a ridge).
    pub valley: bool,
}

/// The page balled up and flattened out again.
#[derive(Clone, Debug)]
pub struct Crumple {
    pub seed: u32,
    pub depth: f32,
    /// About how big the biggest facets are.
    pub size: f32,
    pub wear: f32,
    pub grime: f32,
}

/// Paper torn away, or ripped along a line.
#[derive(Clone, Debug)]
pub struct Tear {
    pub outlines: Vec<Vec<Vec2>>,
    pub rips: Vec<Vec<Vec2>>,
    pub seed: u32,
    pub edge: f32,
    /// How wide the bare, fibrous strip along the torn edge is, at most.
    pub peel: f32,
    /// How far open a rip is at its start.
    pub gap: f32,
    pub lift: f32,
}

/// The page left in the sun with things lying on it.
#[derive(Clone, Debug)]
pub struct Sun {
    pub covered: Vec<Vec<Vec2>>,
    pub seed: u32,
    /// How much of the ink goes, and how far the paper bleaches, 0 to 1.
    pub fade: f32,
    pub bleach: f32,
    /// Where the light came from (radians), and how far the shadows moved.
    pub angle: f32,
    pub drift: f32,
    /// Dust gathered along the edges of what lay there.
    pub dust: f32,
}

/// The page's ink worn as old print, or a photocopy, gives it back.
#[derive(Clone, Debug)]
pub struct Wear {
    pub seed: u32,
    /// How much of the paper shows through the ink, in specks.
    pub wear: f32,
    /// How hard the ink is pushed to all or nothing: faint ink drops out,
    /// the rest goes solid. 0 to 1.
    pub contrast: f32,
    /// Toner scattered near the ink, 0 for none.
    pub scatter: f32,
}

/// Fire leaves no slivers of paper thinner than twice this, in units.
pub(super) const SLIVER: f32 = 3.5;

/// How far from the ink its scattered toner lands, at most, in units.
const WEAR_SCATTER: f32 = 7.0;

/// Stains soaked into the page: tea, watercolour, smoke.
#[derive(Clone, Debug)]
pub struct Stains {
    pub seed: u32,
    /// How many, and about how wide the biggest is.
    pub count: u32,
    pub size: f32,
    pub color: Rgb,
    /// How dark they are, how much darker their rims, and how far their
    /// edges fade over (0 for a dried edge).
    pub strength: f32,
    pub rim: f32,
    pub soft: f32,
    /// Where they fall; none for anywhere on the page.
    pub region: Vec<Vec<Vec2>>,
}

/// Which edge of a page.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Side {
    Left,
    Right,
    Top,
    Bottom,
}

impl Side {
    pub const NAMES: [&'static str; 4] = ["left", "right", "top", "bottom"];

    pub fn parse(name: &str) -> Option<Side> {
        match name {
            "left" => Some(Side::Left),
            "right" => Some(Side::Right),
            "top" => Some(Side::Top),
            "bottom" => Some(Side::Bottom),
            _ => None,
        }
    }

    /// How far in from this edge of `page` `p` is.
    fn depth(self, page: &Aabb, p: Vec2) -> f32 {
        match self {
            Side::Left => p.x - page.mins.x,
            Side::Right => page.maxs.x - p.x,
            Side::Top => p.y - page.mins.y,
            Side::Bottom => page.maxs.y - p.y,
        }
    }
}

/// The shadow of a book's binding, the page curving down into it.
#[derive(Clone, Debug)]
pub struct Gutter {
    pub side: Side,
    /// How far into the page it reaches, and how dark it is at the spine.
    pub width: f32,
    pub depth: f32,
}

/// The page's edges deckled: ragged and thinning to fibres, as handmade
/// paper's are.
#[derive(Clone, Debug)]
pub struct Deckle {
    pub seed: u32,
    pub sides: Vec<Side>,
    /// How far in its ragged edge wanders, and how far it thins over.
    pub width: f32,
    pub feather: f32,
}

impl Default for Wear {
    fn default() -> Self {
        Wear { seed: 0, wear: 0.25, contrast: 0.5, scatter: 0.4 }
    }
}

impl Default for Stains {
    fn default() -> Self {
        Stains { seed: 0, count: 5, size: 260.0, color: [0.6, 0.53, 0.43], strength: 0.45, rim: 0.6, soft: 0.0, region: Vec::new() }
    }
}

impl Default for Gutter {
    fn default() -> Self {
        Gutter { side: Side::Left, width: 160.0, depth: 0.45 }
    }
}

impl Default for Deckle {
    fn default() -> Self {
        Deckle { seed: 0, sides: vec![Side::Left, Side::Right, Side::Top, Side::Bottom], width: 9.0, feather: 4.0 }
    }
}

impl Fire {
    pub fn new(outlines: Vec<Vec<Vec2>>) -> Self {
        Fire { outlines, seed: 0, edge: 26.0, char: 9.0, brown: 38.0, pinholes: 1.0, soot: 0.5, curl: 1.0 }
    }
}

impl Fold {
    pub fn new(lines: Vec<Vec<Vec2>>) -> Self {
        Fold { lines, seed: 0, depth: 1.0, reach: 150.0, wear: 0.6, grime: 0.6, valley: true }
    }
}

impl Default for Bleed {
    fn default() -> Self {
        Bleed { seed: 0, bleed: 1.0, halo: 0.25, runs: 0.1, run_length: 40.0, grain: 1.0 }
    }
}

impl Default for Crumple {
    fn default() -> Self {
        Crumple { seed: 0, depth: 1.0, size: 260.0, wear: 0.6, grime: 0.6 }
    }
}

/// One fold of a crumple's packet: through `at`, everything on the far side
/// from `normal` turned over.
pub(super) struct PacketFold {
    pub at: Vec2,
    pub normal: Vec2,
    /// How deep a crease it leaves, 0 to 1.
    pub weight: f32,
    /// 1 where it creases the page's face up, -1 for down.
    pub ridge: f32,
}

/// The most folds a crumple has.
pub(super) const MOST_FOLDS: usize = 16;

impl Crumple {
    /// The folds the page is balled up with, in order.
    pub(super) fn folds(&self, page: &Aabb) -> Vec<PacketFold> {
        let (corner, size) = (page.mins, page.extents());
        // Enough big folds for the size asked for, then lighter ones.
        let big = ((size.x * size.y).max(1.0) / (self.size * self.size)).log2().clamp(1.0, 9.0).round() as u32 + 2;
        let chance = |k: u32, n: u32| cell_hash(k as i32, 71, self.seed, n);
        let mut folds: Vec<PacketFold> = Vec::new();
        for k in 0..big + 5 {
            // Through some point of the page, wherever it's got to.
            let mut at = corner + Vec2::new(size.x * chance(k, 0), size.y * chance(k, 1));
            for fold in &folds {
                let d = (at - fold.at).dot(fold.normal);
                if d < 0.0 { at -= fold.normal * 2.0 * d; }
            }
            let a = chance(k, 2) * std::f32::consts::TAU;
            let weight = if k < big { 0.55 + 0.45 * chance(k, 3) } else { 0.5 - 0.06 * (k - big) as f32 };
            let ridge = if chance(k, 4) < 0.5 { 1.0 } else { -1.0 };
            folds.push(PacketFold { at, normal: Vec2::new(a.cos(), a.sin()), weight, ridge });
        }
        folds
    }
}

impl Sun {
    /// How the shadows of what lay on the page moved as the light came round
    /// through the day.
    pub(super) fn moved(&self) -> [Vec2; 9] {
        std::array::from_fn(|k| {
            let t = k as f32 / 8.0;
            let a = self.angle + std::f32::consts::PI + (t - 0.5) * 1.5;
            Vec2::new(a.cos(), a.sin()) * self.drift * (0.15 + 0.85 * (2.0 * t - 1.0).abs())
        })
    }
}

impl Stains {
    /// Where each stain lies, and how big it is.
    pub(super) fn blots(&self, page: &Aabb) -> Vec<(Vec2, f32)> {
        let inside_region = |p: Vec2| self.region.is_empty() || self.region.iter().filter(|ring| winds(ring, p)).count() % 2 == 1;
        let (lo, hi) = match self.region.iter().flatten().fold(None, |b: Option<(Vec2, Vec2)>, p| Some(b.map_or((*p, *p), |(lo, hi)| (lo.min(*p), hi.max(*p))))) {
            Some(bounds) => bounds,
            None => (page.mins, page.maxs),
        };
        (0..self.count).filter_map(|k| {
            let chance = |n| cell_hash(k as i32, 7, self.seed, n);
            (0..24).map(|t| Vec2::new(mix(lo.x, hi.x, chance(2 * t)), mix(lo.y, hi.y, chance(2 * t + 1))))
                .find(|p| inside_region(*p))
                .map(|at| (at, self.size * 0.5 * (0.3 + 0.7 * chance(99).powf(0.7))))
        }).collect()
    }
}

impl Tear {
    pub fn new(outlines: Vec<Vec<Vec2>>, rips: Vec<Vec<Vec2>>) -> Self {
        Tear { outlines, rips, seed: 0, edge: 7.0, peel: 9.0, gap: 9.0, lift: 1.0 }
    }
}

impl Default for Sun {
    fn default() -> Self {
        Sun { covered: Vec::new(), seed: 0, fade: 0.65, bleach: 0.6, angle: -0.9, drift: 7.0, dust: 0.6 }
    }
}

fn mix(a: f32, b: f32, t: f32) -> f32 {
    a + (b - a) * t
}

fn mix3(a: Rgb, b: Rgb, t: f32) -> Rgb {
    std::array::from_fn(|k| mix(a[k], b[k], t))
}

/// Premultiplied ink turned toward `to` by `t`.
fn tint(ink: [f32; 4], to: Rgb, t: f32) -> [f32; 4] {
    [mix(ink[0], to[0] * ink[3], t), mix(ink[1], to[1] * ink[3], t), mix(ink[2], to[2] * ink[3], t), ink[3]]
}

fn thinned(ink: [f32; 4], by: f32) -> [f32; 4] {
    ink.map(|v| v * by)
}

fn as_ink(c: Rgb, a: f32) -> [f32; 4] {
    [c[0] * a, c[1] * a, c[2] * a, a]
}

/// A pixel of the page as it's worked on.
#[derive(Clone, Copy)]
struct Cell {
    /// Premultiplied.
    ink: [f32; 4],
    paper: Rgb,
    light: f32,
    /// How much of the paper is there.
    left: f32,
}

/// The pixels `effects` have to be worked out on, their corner and size, for
/// those of `image` (its corner and size): its own, and those of `page` round
/// it as far as `effects` reach.
pub(super) fn grid(effects: &[Effect], image: ((i64, i64), (u32, u32)), page: &Aabb, scale: f32) -> ((i64, i64), (usize, usize)) {
    let reach = effects.iter().map(Effect::reach).fold(0.0, f32::max) * scale;
    let span = |at: i64, size: u32, axis: usize| {
        let end = at + size as i64;
        let first = (page.mins[axis] * scale).round() as i64;
        let last = first + (page.extents()[axis] * scale) as i64;
        (at.min((at - reach as i64).max(first)), end.max((end + reach as i64).min(last)))
    };
    let (x0, x1) = span(image.0.0, image.1.0, 0);
    let (y0, y1) = span(image.0.1, image.1.1, 1);
    ((x0, y0), ((x1 - x0) as usize, (y1 - y0) as usize))
}

/// The page being worked on, a cell a pixel.
struct Work {
    at: (i64, i64),
    w: usize,
    h: usize,
    scale: f32,
    /// The whole page's region, in units, which this might be part of.
    page: Aabb,
    cells: Vec<Cell>,
    /// With no paper, what marks the paper is drawn into the ink (on a
    /// page's first canvas).
    marks_in_ink: bool,
}

impl Work {
    fn point(&self, i: usize) -> Vec2 {
        Vec2::new(
            ((self.at.0 + (i % self.w) as i64) as f32 + 0.5) / self.scale,
            ((self.at.1 + (i / self.w) as i64) as f32 + 0.5) / self.scale,
        )
    }

    /// `f(index, point, cell)` on every cell.
    fn each(&mut self, f: impl Fn(usize, Vec2, &mut Cell) + Sync) {
        let (w, at, scale) = (self.w, self.at, self.scale);
        self.cells.par_chunks_mut(w).enumerate().for_each(|(row, cells)| {
            for (col, cell) in cells.iter_mut().enumerate() {
                let p = Vec2::new(((at.0 + col as i64) as f32 + 0.5) / scale, ((at.1 + row as i64) as f32 + 0.5) / scale);
                f(row * w + col, p, cell);
            }
        });
    }

    fn map(&self, f: impl Fn(usize, Vec2) -> f32 + Sync) -> Vec<f32> {
        (0..self.cells.len()).into_par_iter().map(|i| f(i, self.point(i))).collect()
    }

    /// How far inside the outlines each pixel is, in units, below 0 outside.
    fn inside(&self, outlines: &[Vec<Vec2>]) -> Vec<f32> {
        self.signed(&rasterize(outlines, self.at.0, self.at.1, self.w, self.h, self.scale))
    }

    fn signed(&self, inside: &[bool]) -> Vec<f32> {
        let outside: Vec<bool> = inside.iter().map(|i| !i).collect();
        let (to_out, to_in) = (distance(&outside, self.w, self.h), distance(inside, self.w, self.h));
        (0..inside.len()).map(|i| if inside[i] { to_out[i] - 0.5 } else { 0.5 - to_in[i] } / self.scale).collect()
    }

    /// `f` sampled at `p`, the nearest pixel (or the grid's edge).
    fn nearest(&self, f: &[f32], p: Vec2) -> f32 {
        let x = ((p.x * self.scale).floor() as i64 - self.at.0).clamp(0, self.w as i64 - 1) as usize;
        let y = ((p.y * self.scale).floor() as i64 - self.at.1).clamp(0, self.h as i64 - 1) as usize;
        f[y * self.w + x]
    }

    /// Which way `f` rises at `p`, over `step` units either way; a unit
    /// vector, or nothing where it's flat.
    fn rise(&self, f: &[f32], p: Vec2, step: f32) -> Vec2 {
        let dx = self.nearest(f, p + Vec2::new(step, 0.0)) - self.nearest(f, p - Vec2::new(step, 0.0));
        let dy = self.nearest(f, p + Vec2::new(0.0, step)) - self.nearest(f, p - Vec2::new(0.0, step));
        let v = Vec2::new(dx, dy);
        let len = v.length();
        if len > 1e-5 { v / len } else { Vec2::ZERO }
    }

    fn placed_ink(&self) -> Placed {
        let mut image = RgbaImage::new(self.w as u32, self.h as u32);
        image.par_chunks_mut(4).zip(&self.cells).for_each(|(px, cell)| px.copy_from_slice(&straight(cell.ink)));
        Placed { image, at: self.at }
    }

    fn placed_paper(&self) -> Placed {
        let mut image = RgbaImage::new(self.w as u32, self.h as u32);
        image.par_chunks_mut(4).zip(&self.cells).for_each(|(px, cell)| {
            let [r, g, b] = cell.paper.map(byte);
            px.copy_from_slice(&[r, g, b, 255]);
        });
        Placed { image, at: self.at }
    }

    fn take_ink(&mut self, ink: &Placed) {
        let (w, at) = (self.w, self.at);
        let (iw, ih) = (ink.image.width() as i64, ink.image.height() as i64);
        self.cells.par_iter_mut().enumerate().for_each(|(i, cell)| {
            let (x, y) = (at.0 + (i % w) as i64 - ink.at.0, at.1 + (i / w) as i64 - ink.at.1);
            cell.ink = if x < 0 || y < 0 || x >= iw || y >= ih {
                [0.0; 4]
            } else {
                let [r, g, b, a] = ink.image.get_pixel(x as u32, y as u32).0.map(|v| v as f32 / 255.0);
                [r * a, g * a, b * a, a]
            };
        });
    }

    fn take_paper(&mut self, paper: &Placed) {
        let (w, at) = (self.w, self.at);
        let (pw, ph) = (paper.image.width() as i64, paper.image.height() as i64);
        self.cells.par_iter_mut().enumerate().for_each(|(i, cell)| {
            let (x, y) = (at.0 + (i % w) as i64 - paper.at.0, at.1 + (i / w) as i64 - paper.at.1);
            if x >= 0 && y >= 0 && x < pw && y < ph {
                let px = paper.image.get_pixel(x as u32, y as u32).0;
                cell.paper = [px[0], px[1], px[2]].map(|v| v as f32 / 255.0);
                cell.left *= px[3] as f32 / 255.0;
            }
        });
    }
}

fn byte(v: f32) -> u8 {
    (v.clamp(0.0, 1.0) * 255.0).round() as u8
}

fn straight(ink: [f32; 4]) -> [u8; 4] {
    let a = ink[3].clamp(0.0, 1.0);
    if a <= 0.0 { [0; 4] } else { [byte(ink[0] / a), byte(ink[1] / a), byte(ink[2] / a), byte(a)] }
}

/// `ink` on parchment, with everything that's happened to the page: what's
/// burnt or torn away is transparent. `page` is the whole page's region, in
/// units, whatever part of it `sheet` is. With `drawn_on`, an image as big
/// as the sheet, that's the paper in place of a bare one, and where it's
/// gone there's nothing to draw on.
pub fn on_parchment(effects: &[Effect], ink: &Placed, sheet: &Sheet, drawn_on: Option<RgbaImage>, page: Aabb) -> RgbaImage {
    let mut work = Work::new(effects, (sheet.corner, sheet.size), page, sheet.scale, false);
    work.take_ink(ink);
    work.take_paper(&Placed { image: drawn_on.unwrap_or_else(|| parchment::paint(sheet)), at: sheet.corner });
    work.apply(effects, true);
    let mut ink = work.placed_ink();
    parchment::soak(&mut ink, sheet);
    let mut paper = work.placed_paper();
    compose::draw(&mut paper, &ink, compose::ink_on_paper);
    work.cut_out(&paper.image, (sheet.corner, sheet.size), |px, cell| {
        let [r, g, b] = [px[0], px[1], px[2]].map(|v| byte(v as f32 / 255.0 * cell.light));
        [r, g, b, byte(cell.left)]
    })
}

/// `ink` with no paper under it, as what's happened to the page left it.
/// With `marks`, what marked the paper is drawn under the ink. `page` is
/// the whole page's region, in units, whatever part of it `ink` is.
pub fn on_ink(effects: &[Effect], ink: &Placed, page: Aabb, scale: f32, marks: bool) -> RgbaImage {
    let image = (ink.at, ink.image.dimensions());
    let mut work = Work::new(effects, image, page, scale, marks);
    work.take_ink(ink);
    work.apply(effects, false);
    work.cells.par_iter_mut().for_each(|cell| cell.ink = thinned(cell.ink, cell.left));
    work.cut_out(&work.placed_ink().image, image, |px, _| px)
}

impl Work {
    /// The pixels `effects` are worked out on for `image` (see `grid`).
    fn new(effects: &[Effect], image: ((i64, i64), (u32, u32)), page: Aabb, scale: f32, marks_in_ink: bool) -> Self {
        let ((x0, y0), (w, h)) = grid(effects, image, &page, scale);
        let blank = Cell { ink: [0.0; 4], paper: [1.0; 3], light: 1.0, left: 1.0 };
        Work { at: (x0, y0), w, h, scale, page, cells: vec![blank; w * h], marks_in_ink }
    }

    /// The part of `from`, as big as this, at `image`'s corner and size,
    /// each pixel as `f` gives it.
    fn cut_out(&self, from: &RgbaImage, image: ((i64, i64), (u32, u32)), f: impl Fn([u8; 4], &Cell) -> [u8; 4] + Sync) -> RgbaImage {
        let (left, top) = ((image.0.0 - self.at.0) as usize, (image.0.1 - self.at.1) as usize);
        let mut out = RgbaImage::new(image.1.0, image.1.1);
        if image.1.0 > 0 {
            out.par_chunks_mut(image.1.0 as usize * 4).enumerate().for_each(|(row, pixels)| {
                for (col, px) in pixels.chunks_mut(4).enumerate() {
                    let (x, y) = (left + col, top + row);
                    px.copy_from_slice(&f(from.get_pixel(x as u32, y as u32).0, &self.cells[y * self.w + x]));
                }
            });
        }
        out
    }

    fn apply(&mut self, effects: &[Effect], paper: bool) {
        if self.cells.is_empty() {
            return;
        }
        for effect in effects {
            match effect {
                Effect::Water(water) => self.water(water, paper),
                Effect::Bleed(bleed) => self.bleed(bleed),
                Effect::Fire(fire) => self.fire(fire),
                Effect::Fold(fold) => self.fold(fold),
                Effect::Crumple(crumple) => self.crumple(crumple),
                Effect::Tear(tear) => self.tear(tear),
                Effect::Sun(sun) => self.sun(sun),
                Effect::Wear(wear) => self.wear(wear),
                Effect::Stains(stains) => self.stains(stains),
                Effect::Gutter(gutter) => self.gutter(gutter),
                Effect::Deckle(deckle) => self.deckle(deckle),
            }
        }
    }

    fn water(&mut self, water: &Water, on_paper: bool) {
        let mut ink = self.placed_ink();
        let wet = Wetted::over(std::slice::from_ref(water), self.scale, &ink);
        wet.ink(&mut ink, self.marks_in_ink);
        self.take_ink(&ink);
        if on_paper {
            let mut paper = self.placed_paper();
            wet.paper(&mut paper);
            self.take_paper(&paper);
            let (w, at) = (self.w, self.at);
            self.cells.par_iter_mut().enumerate().for_each(|(i, cell)| {
                cell.light *= wet.light_at(at.0 + (i % w) as i64, at.1 + (i / w) as i64);
            });
        }
    }

    /// Every stroke bled alike: as wet ink spreads (`Water`), but with
    /// nothing that comes and goes over the page. The fibres only vary it
    /// from hair to hair, and never down to nothing.
    fn bleed(&mut self, bleed: &Bleed) {
        /// How much of the ink is softened.
        const SOFT: f32 = 0.45;
        /// The faintest a run is, between streaks, of the strongest.
        const FAINTEST: f32 = 0.35;
        let (w, h, scale) = (self.w, self.h, self.scale);
        let ink: Vec<[f32; 4]> = self.cells.iter().map(|cell| cell.ink).collect();
        let near = blur(&ink, w, h, bleed.bleed * scale);
        let far = blur(&ink, w, h, bleed.bleed * 4.0 * scale);
        let runs = if bleed.runs > 0.0 { run_down(&near, w, h, bleed.run_length * scale) } else { Vec::new() };
        let noise = Noise::new(bleed.seed ^ 0xb1eed);
        // `v`, `k` times as strong, but no more than opaque: past that it
        // would lighten rather than cover.
        let laid = |v: [f32; 4], k: f32| {
            let k = if v[3] * k > 1.0 { 1.0 / v[3] } else { k };
            v.map(|v| v * k)
        };
        let at = self.at;
        self.cells.par_iter_mut().enumerate().for_each(|(i, cell)| {
            if far[i][3] <= 0.0 && runs.get(i).is_none_or(|r| r[3] <= 0.0) {
                return;
            }
            let p = Vec2::new((at.0 + (i % w) as i64) as f32 + 0.5, (at.1 + (i / w) as i64) as f32 + 0.5) / scale;
            let mut o: [f32; 4] = std::array::from_fn(|k| ink[i][k] * (1.0 - SOFT) + near[i][k] * SOFT);
            // The halo, hairy along the paper's fibres.
            let (sin, cos) = (noise.fbm(1, p, 200.0, 1) * 1.9).sin_cos();
            let fibre = noise.fbm(2, Vec2::new((p.x * cos + p.y * sin) / 1.2, (p.y * cos - p.x * sin) / 9.0), 1.0, 2);
            o = under(o, laid(far[i], bleed.halo * (0.55 + 0.9 * bleed.grain * fibre).max(0.0)));
            if let Some(run) = runs.get(i) {
                let streak = smoothstep(0.0, 0.6, noise.fbm(3, Vec2::new(p.x / 5.0, p.y / 90.0), 1.0, 2));
                let streak = 1.0 - bleed.grain * (1.0 - FAINTEST) * (1.0 - streak);
                o = under(o, laid(*run, bleed.runs * 1.6 * streak));
            }
            cell.ink = o;
        });
    }

    /// `gone`, and the scraps of paper it has cut loose with it.
    fn without_scraps(&self, mut gone: Vec<bool>) -> Vec<bool> {
        let w = self.w;
        for (y, from, to) in scraps(w, self.h, self.scale, |y| stretches(&gone[y * w..(y + 1) * w])) {
            gone[y * w + from..y * w + to].fill(true);
        }
        gone
    }

    /// How much is left of the paper round what's gone, its edge smoothed
    /// over a pixel.
    fn cut(&self, gone: &[bool]) -> Vec<f32> {
        let (w, h) = (self.w as i64, self.h as i64);
        (0..gone.len()).into_par_iter().map(|i| {
            let (x, y) = (i as i64 % w, i as i64 / w);
            let mut sum = 0.0;
            for (dx, dy, k) in [(0, 0, 4.0), (1, 0, 2.0), (-1, 0, 2.0), (0, 1, 2.0), (0, -1, 2.0), (1, 1, 1.0), (1, -1, 1.0), (-1, 1, 1.0), (-1, -1, 1.0)] {
                let (cx, cy) = ((x + dx).clamp(0, w - 1), (y + dy).clamp(0, h - 1));
                if !gone[(cy * w + cx) as usize] { sum += k; }
            }
            sum / 16.0
        }).collect()
    }

    fn fire(&mut self, fire: &Fire) {
        let noise = Noise::new(fire.seed);
        let sd = self.inside(&fire.outlines);
        let far = fire.edge * 2.0 + 70.0;
        let burnt = |s: Vec<f32>| -> Vec<bool> { s.into_iter().map(|s| s > 0.0).collect() };
        let hole = burnt(self.map(|i, p| {
            let sd = sd[i];
            if sd.abs() > far { return sd; }
            let warp = Vec2::new(noise.fbm(0, p, 120.0, 2), noise.fbm(1, p, 120.0, 2)) * 25.0;
            // Fire eats in round bites that meet in points of paper.
            let bites = noise.fbm(2, p + warp, 85.0, 2).abs() * 1.9 - 0.45;
            let nibbles = noise.fbm(3, p, 17.0, 3).abs() * 1.6 - 0.35;
            sd + fire.edge * (bites + 0.15 * nibbles) + 0.4 * noise.fbm(4, p, 3.0, 2)
        }));
        // Slivers of paper burn away first.
        let core: Vec<bool> = self.signed(&hole).into_iter().map(|d| d < -SLIVER).collect();
        let hole = self.without_scraps(self.signed(&core).into_iter().map(|d| d < -SLIVER).collect());
        // A few sparks' holes, fewer and smaller farther off.
        let sparks = burnt(self.map(|i, p| {
            const CELL: f32 = 34.0;
            let off = (-sd[i]).max(0.0);
            if fire.pinholes <= 0.0 || off > 150.0 { return -1.0; }
            let (cx, cy) = ((p.x / CELL).floor() as i32, (p.y / CELL).floor() as i32);
            let ragged = 1.0 + 0.5 * noise.fbm(5, p, 4.5, 2);
            let mut s = -1.0f32;
            for y in cy - 1..=cy + 1 {
                for x in cx - 1..=cx + 1 {
                    let chance = |n| cell_hash(x, y, fire.seed, n);
                    let site = Vec2::new(x as f32 + chance(0), y as f32 + chance(1)) * CELL;
                    let far = (-self.nearest(&sd, site)).max(0.0);
                    if chance(2) > 0.22 * fire.pinholes * (1.0 - far / 130.0) { continue; }
                    // Mostly pricks, now and then a proper hole.
                    let r = (0.9 + 5.5 * chance(3).powi(3)) * (1.0 - far / 260.0);
                    s = s.max(r * ragged - p.distance(site));
                }
            }
            s
        }));
        let gone: Vec<bool> = hole.iter().zip(&sparks).map(|(a, b)| *a || *b).collect();
        let d: Vec<f32> = self.signed(&hole).into_par_iter().map(|d| -d).collect();
        let near_spark: Vec<f32> = self.signed(&sparks).into_par_iter().map(|d| -d).collect();
        let left = self.cut(&gone);
        let soot = if fire.soot > 0.0 { self.smoke(&gone) } else { Vec::new() };
        let toward = self.map(|_, p| self.rise(&d, p, 3.0).dot(LIGHT));
        let marks = self.marks_in_ink;
        self.each(|i, p, cell| {
            cell.left *= left[i];
            let d = d[i].max(0.0);
            let smoky = if soot.is_empty() { 0.0 } else {
                let wisps = 0.8 + 0.5 * noise.fbm(11, Vec2::new(p.x, p.y * 0.4), 90.0, 4);
                (soot[i] * wisps.clamp(0.0, 1.4) * fire.soot).min(0.6)
            };
            let spark = near_spark[i].max(0.0);
            if d > fire.brown * 9.0 + 60.0 && smoky < 0.004 && spark > 40.0 { return; }
            let broad = noise.fbm(6, p, 70.0, 3);
            let fine = noise.fbm(7, p, 9.0, 3);
            let grain = noise.fbm(8, p, 2.2, 2);
            // The black edge, uneven, crumbling into brown.
            let width = fire.char * (0.75 + 0.75 * noise.fbm(9, p, 38.0, 3)).max(0.12);
            let black = 1.0 - smoothstep(width * 0.45, width * 1.35 + 0.6, d + fine * width * 0.45 + grain * 0.8);
            // Browned: dark by the edge, quickly lighter, then a long faint scorch.
            let reach = fire.brown * (1.0 + 0.4 * broad).max(0.4);
            let off = (d - width * 0.6).max(0.0);
            let toast = (-(off / (reach * 0.52))).exp() * (1.0 + 0.22 * fine).min(1.0);
            let scorch = (-(off / (reach * 1.9))).exp() * (0.9 + 0.3 * broad);
            // A spark only singes what's round it.
            let spot = (spark + 0.5 * fine).max(0.0);
            let black = black.max(1.0 - smoothstep(0.3, (1.7 + grain).max(0.8), spot));
            let toast = toast.max(0.85 * (-(spot / 3.2)).exp());
            let mut paper = cell.paper;
            let to_scorch = [0.86, 0.70, 0.49];
            let to_toast = [0.36, 0.215, 0.125];
            for k in 0..3 {
                paper[k] *= mix(1.0, to_scorch[k], (scorch * 0.95).clamp(0.0, 1.0));
                paper[k] *= mix(1.0, to_toast[k], (toast * toast * 0.35 + toast * 0.62).clamp(0.0, 1.0));
            }
            // Char, with ash gone grey on its very edge here and there.
            let ash = smoothstep(0.15, 0.6, noise.fbm(10, p, 13.0, 3)) * (1.0 - smoothstep(0.8, width * 0.5 + 1.6, d));
            let coal = mix3([0.055, 0.045, 0.04], [0.46, 0.43, 0.40], (ash * (0.55 + 0.5 * grain)).clamp(0.0, 0.85));
            let coal = coal.map(|v| v * (1.0 + 0.5 * grain).max(0.3));
            paper = mix3(paper, coal, black);
            for (k, c) in [0.30, 0.26, 0.22].into_iter().enumerate() { paper[k] *= mix(1.0, c, smoky); }
            cell.paper = paper;
            // Ink goes to rust in the heat, and with the paper in the char.
            let mut ink = tint(cell.ink, [0.27, 0.13, 0.06], (toast * 0.75).clamp(0.0, 1.0));
            ink = thinned(ink, (1.0 - 0.35 * toast.clamp(0.0, 1.0)) * (1.0 - black));
            if marks {
                ink = under(ink, as_ink(coal, black));
                ink = under(ink, as_ink([0.36, 0.2, 0.09], (toast * 0.75).clamp(0.0, 1.0)));
                ink = under(ink, as_ink([0.55, 0.36, 0.16], (scorch * 0.28).clamp(0.0, 1.0)));
                ink = under(ink, as_ink([0.1, 0.09, 0.08], smoky));
            }
            cell.ink = ink;
            // The edge curls up, and the paper near it cockles in the heat.
            let curl = (-(d / 7.0)).exp() * 0.34 + (-(d / 30.0)).exp() * 0.10;
            let buckle = (noise.fbm(12, p + Vec2::splat(8.0), 95.0, 2) - noise.fbm(12, p - Vec2::splat(8.0), 95.0, 2)) * (-(d / 80.0)).exp();
            cell.light *= 1.0 + fire.curl * (curl * -toward[i] + buckle * 0.16);
        });
    }

    /// Smoke gone up the page from `gone`: thickest just over it.
    fn smoke(&self, gone: &[bool]) -> Vec<f32> {
        // Soft enough to be worked out in blocks of pixels, which fall in
        // the same places on every tile of a page.
        let block = ((4.0 * self.scale).round() as i64).max(1);
        let (left, top) = (self.at.0.div_euclid(block), self.at.1.div_euclid(block));
        let w = ((self.at.0 + self.w as i64 - 1).div_euclid(block) - left + 1) as usize;
        let h = ((self.at.1 + self.h as i64 - 1).div_euclid(block) - top + 1) as usize;
        let units = block as f32 / self.scale;
        let burnt = |x: usize, y: usize| {
            let px = ((left + x as i64) * block + block / 2 - self.at.0).clamp(0, self.w as i64 - 1) as usize;
            let py = ((top + y as i64) * block + block / 2 - self.at.1).clamp(0, self.h as i64 - 1) as usize;
            gone[py * self.w + px]
        };
        let keep = (-units / 110.0).exp();
        let mut grid = vec![[0.0f32; 4]; w * h];
        for x in 0..w {
            let mut held = 0.0;
            // From the foot up.
            for y in (0..h).rev() {
                held = if burnt(x, y) { (held + 0.03 * units).min(1.0) } else { held * keep };
                grid[y * w + x][0] = held;
            }
        }
        let soft = water::blur(&grid, w, h, 14.0 / units);
        (0..gone.len()).into_par_iter().map(|i| {
            let at = |v: i64, first: i64| (v as f32 + 0.5) / block as f32 - first as f32 - 0.5;
            let x = at(self.at.0 + (i % self.w) as i64, left);
            let y = at(self.at.1 + (i / self.w) as i64, top);
            water::sample(&soft, w, h, x, y)[0]
        }).collect()
    }

    fn fold(&mut self, fold: &Fold) {
        let noise = Noise::new(fold.seed);
        let marks = self.marks_in_ink;
        let turn = if fold.valley { 1.0 } else { -1.0 };
        self.each(|_, p, cell| {
            let mut crossing = 0.0;
            for (n, line) in fold.lines.iter().enumerate() {
                let Some((d, along, over)) = across(line, p) else { continue };
                let shift = n as f32 * 311.0;
                let q = p + Vec2::splat(shift);
                // Not quite straight, as paper folds.
                let d = d + 0.9 * noise.fbm(0, q, 55.0, 3) + 0.35 * noise.fbm(1, q, 6.0, 2);
                let ad = d.abs();
                let end = (-(over / 14.0).powi(2)).exp();
                if ad > fold.reach * 5.0 || end < 0.01 { continue; }
                // The panels either side tilt their own ways, and bend back
                // to flat away from it.
                let side = (d / 0.9).tanh();
                let normal = Vec2::new(-along.y, along.x);
                let uneven = 1.0 + 0.35 * noise.fbm(2, q, 130.0, 2);
                let tilt = side * (0.6 * (-(ad / fold.reach)).exp() + 0.75 * (-(ad / (fold.reach * 0.09))).exp());
                let shade = turn * tilt * normal.dot(LIGHT) * 0.15 * uneven;
                cell.light *= 1.0 + fold.depth * shade * end;
                // Down the crease itself.
                let patch = 0.5 + 0.5 * noise.fbm(3, q, 34.0, 3);
                let hair = (-(d / 0.85).powi(2)).exp();
                cell.light *= 1.0 - fold.depth * hair * end * if fold.valley { 0.30 } else { 0.12 } * (0.55 + 0.6 * patch);
                // Worn: the surface cracked and rubbed off in flakes, the
                // ink gone with it and pale fibre showing.
                let width = fold.wear * (0.8 + 6.0 * patch * patch);
                let flake = noise.fbm(4, q, 3.2, 3) + 0.5 * noise.fbm(5, q, 11.0, 2);
                let worn = (smoothstep(-0.12, 0.22, flake + 0.75 - 1.15 * ad / width.max(0.01)) * (1.0 - smoothstep(width * 1.2, width * 1.9, ad))) * end;
                let worn = if fold.wear > 0.0 { worn.clamp(0.0, 1.0) } else { 0.0 };
                cell.ink = thinned(cell.ink, 1.0 - 0.93 * worn);
                let fibre = 0.93 + 0.1 * noise.fbm(6, q, 1.6, 2);
                cell.paper = mix3(cell.paper, [0.93 * fibre, 0.875 * fibre, 0.755 * fibre], worn * 0.6);
                // Dirt worked in beside it.
                let dirt = fold.grime * end * (0.30 * (-(ad / 3.2)).exp() * (0.35 + 0.9 * patch) + 0.13 * (-(ad / 17.0)).exp() * (0.5 + 0.8 * patch)) * (1.0 - 0.7 * worn);
                let dirt = dirt.clamp(0.0, 0.8);
                for (k, c) in [0.42, 0.31, 0.2].into_iter().enumerate() { cell.paper[k] *= mix(1.0, c, dirt); }
                if marks { cell.ink = under(cell.ink, as_ink([0.36, 0.26, 0.16], dirt * 0.8)); }
                crossing += (-(ad / 8.0).powi(2)).exp() * end;
            }
            // Where folds cross, the paper wears right through.
            if fold.lines.len() > 1 && crossing > 1.0 {
                let through = crossing - (2.35 - 0.85 * fold.wear) + 0.22 * noise.fbm(7, p, 5.0, 3);
                cell.left *= 1.0 - smoothstep(-0.015, 0.03, through);
                cell.paper = mix3(cell.paper, [0.9, 0.84, 0.72], 0.5 * smoothstep(-0.25, 0.0, through));
                cell.ink = thinned(cell.ink, 1.0 - 0.8 * smoothstep(-0.25, 0.0, through));
            }
        });
    }

    /// Folded over and over into a packet, at random, and opened out: each
    /// fold after the first creases every layer it goes through, so its
    /// crease turns a corner wherever it meets an earlier one, up on one
    /// side and down on the other, as in paper.
    fn crumple(&mut self, crumple: &Crumple) {
        let noise = Noise::new(crumple.seed);
        let marks = self.marks_in_ink;
        let folds = crumple.folds(&self.page);
        self.each(|_, p, cell| {
            let patch = 0.5 + 0.5 * noise.fbm(2, p, 90.0, 3);
            // Where the packet's got to, how its axes lie on the page, and
            // which side up it is.
            let (mut q, mut ax, mut ay, mut up) = (p, Vec2::new(1.0, 0.0), Vec2::new(0.0, 1.0), 1.0f32);
            let (mut slope, mut lit) = (Vec2::ZERO, 1.0);
            for (n, PacketFold { at: o, normal, weight, ridge }) in folds.iter().enumerate() {
                let layer = n % 2;
                let drift = Vec2::splat(n as f32 * 173.0);
                // No fold of a crumple is straight for long.
                let d = (q - *o).dot(*normal) + 5.0 * noise.fbm(layer, p + drift, 240.0, 2) + 0.5 * noise.fbm(3, p + drift, 7.0, 2);
                let e = d.abs();
                let across = ax * normal.x + ay * normal.y;
                // Each crease is sharp in places and gone in others.
                let here = smoothstep(-0.38, 0.30, noise.fbm(4, p + drift, 230.0, 2)) * weight;
                let ridge = up * ridge;
                if here > 0.01 {
                    let reach = crumple.size * (0.16 + 0.35 * weight);
                    let bend = (d / 0.8).tanh() * (0.75 * (-(e / reach)).exp() + 0.5 * (-(e / 7.0)).exp());
                    slope += across * (bend * ridge * here);
                    let hair = (-(d / 0.7).powi(2)).exp() * here;
                    let beside = (-(e / 3.2)).exp() * here;
                    if ridge > 0.0 {
                        // Worn on the way up,
                        let width = (crumple.wear * here * (0.5 + 3.4 * patch * patch)).max(0.01);
                        let flake = noise.fbm(7, p, 3.0, 3) + 0.4 * noise.fbm(8, p, 14.0, 2);
                        let worn = smoothstep(0.0, 0.3, flake + 0.55 - e / width) * (1.0 - smoothstep(width, width * 1.8, e));
                        lit *= 1.0 + crumple.depth * 0.10 * hair;
                        cell.ink = thinned(cell.ink, 1.0 - 0.85 * worn);
                        cell.paper = mix3(cell.paper, [0.93, 0.88, 0.77], worn * 0.5);
                    } else {
                        // and dirty in the valleys.
                        lit *= 1.0 - crumple.depth * 0.17 * hair;
                        let dirt = (crumple.grime * (0.20 * beside + 0.14 * hair) * (0.3 + patch)).clamp(0.0, 0.6);
                        for (k, c) in [0.45, 0.34, 0.22].into_iter().enumerate() { cell.paper[k] *= mix(1.0, c, dirt); }
                        if marks { cell.ink = under(cell.ink, as_ink([0.36, 0.26, 0.16], dirt * 0.7)); }
                    }
                }
                if d < 0.0 {
                    q -= *normal * 2.0 * d;
                    // The page's axes turn over with it.
                    let flip = across * 2.0;
                    ax -= flip * normal.x;
                    ay -= flip * normal.y;
                    up = -up;
                }
            }
            let shade = slope.dot(LIGHT);
            cell.light *= lit * (1.0 + crumple.depth * 0.15 * shade / (1.0 + 0.45 * shade.abs()));
        });
    }

    fn tear(&mut self, tear: &Tear) {
        let noise = Noise::new(tear.seed);
        let sd = if tear.outlines.is_empty() { vec![f32::MIN; self.cells.len()] } else { self.inside(&tear.outlines) };
        // Roughly how far into what's gone each point is.
        let rough = |p: Vec2| {
            let wander = noise.fbm(0, p, 70.0, 4);
            let jag = noise.fbm(1, p, 11.0, 3);
            let fuzz = noise.fbm(2, p, 1.7, 2);
            (wander, jag, fuzz)
        };
        let level = self.map(|i, p| {
            let mut s = f32::MIN;
            let near = sd[i];
            let (wander, jag, fuzz) = rough(p);
            if near > -tear.edge * 2.5 - 8.0 {
                s = near + tear.edge * (wander + 0.22 * jag) + 0.7 * fuzz;
            }
            for rip in &tear.rips {
                let q = p + Vec2::new(wander, noise.fbm(3, p, 70.0, 4)) * tear.edge + Vec2::splat(jag) * tear.edge * 0.2;
                let (d, t) = along(rip, q);
                // Open at its start, closing to nothing at its tip.
                let half = tear.gap * 0.5 * (1.0 - t).max(0.0).powf(0.75);
                s = s.max(half - d + 0.5 * fuzz * (half / 1.5).min(1.0) - if t >= 1.0 { 1.0 } else { 0.0 });
            }
            s
        });
        let gone = self.without_scraps(level.iter().map(|s| *s > 0.0).collect());
        let d: Vec<f32> = self.signed(&gone).into_par_iter().map(|d| -d).collect();
        let left = self.cut(&gone);
        let toward = self.map(|i, p| if d[i] < 60.0 { self.rise(&d, p, 2.5).dot(LIGHT) } else { 0.0 });
        let marks = self.marks_in_ink;
        self.each(|i, p, cell| {
            cell.left *= left[i];
            let d = d[i].max(0.0);
            if d > 60.0 { return; }
            // The top layer peels back unevenly: wide in places, not at all in
            // others.
            let mut width = tear.peel * (0.42 + 0.95 * noise.fbm(4, p, 48.0, 3)).clamp(0.05, 1.3);
            // Along a rip it's one side or the other that shows it.
            if sd[i] < -60.0 - tear.edge * 3.0
                && let Some((side, _, _)) = tear.rips.iter().filter_map(|rip| across(rip, p)).min_by(|a, b| a.0.abs().total_cmp(&b.0.abs())) {
                let shows = noise.fbm(9, p, 170.0, 1) + 0.12;
                width *= if side * shows > 0.0 { 1.0 } else { 0.12 };
            }
            let ragged = width * (0.3 * noise.fbm(5, p, 7.0, 3)) + 0.6 * noise.fbm(6, p, 1.5, 2);
            let inner = d + ragged;
            let bare = 1.0 - smoothstep(width - 0.5, width + 0.5, inner);
            // Pulled fibres, matted every way.
            let angle = noise.fbm(7, p, 26.0, 2) * 2.5;
            let (s, c) = angle.sin_cos();
            let fibre = noise.fbm(8, Vec2::new((p.x * c + p.y * s) / 2.0, (p.y * c - p.x * s) / 11.0), 1.0, 3);
            let pale = 0.955 + 0.075 * fibre - 0.05 * smoothstep(0.0, width.max(0.5), d);
            let core = [0.97 * pale, 0.935 * pale, 0.845 * pale];
            cell.paper = mix3(cell.paper, core, bare * 0.88);
            cell.ink = thinned(cell.ink, 1.0 - bare * 0.97);
            if marks { cell.ink = under(cell.ink, as_ink(core.map(|v| v * 0.86), bare * 0.5)); }
            // The peeled layer's lip stands over the bare strip.
            let lip = (inner - width).abs();
            if inner < width { cell.light *= 1.0 - 0.17 * (-(lip / 1.1)).exp() * smoothstep(0.8, 2.5, width); }
            // The edge lifts off what's behind it.
            cell.light *= 1.0 - tear.lift * toward[i] * (0.16 * (-(d / 5.0)).exp() + 0.07 * (-(d / 24.0)).exp());
        });
    }

    fn sun(&mut self, sun: &Sun) {
        let noise = Noise::new(sun.seed);
        let sd = if sun.covered.is_empty() { vec![-1e6; self.cells.len()] } else { self.inside(&sun.covered) };
        // The light came round through the day, so the shadows it threw
        // moved: their edges are sharp where nothing moved and soft where
        // it did.
        let moved = sun.moved();
        let lit: Vec<f32> = self.map(|i, p| {
            let near = sd[i];
            if near < -sun.drift - 12.0 { return 1.0; }
            if near > sun.drift + 12.0 { return 0.0; }
            moved.iter().map(|m| smoothstep(-1.6, 1.6, -self.nearest(&sd, p - *m))).sum::<f32>() / moved.len() as f32
        });
        let from = Vec2::new(sun.angle.cos(), sun.angle.sin());
        let (middle, size) = (self.page.center(), self.page.extents());
        let marks = self.marks_in_ink;
        self.each(|i, p, cell| {
            // Stronger nearer the window, and never quite even.
            let across = (p - middle).dot(from) / (size.length() * 0.5).max(1.0);
            let e = lit[i] * (0.86 + 0.14 * across + 0.07 * noise.fbm(0, p, 260.0, 3)).clamp(0.0, 1.0);
            let under_it = 1.0 - lit[i];
            // The paper bleaches toward bone, its stains going first; under
            // what lay on it, it keeps its colour and yellows a little.
            let pale = cell.paper.iter().sum::<f32>() / 3.0;
            let bone = [0.965, 0.95, 0.895].map(|v| v * mix(1.0, pale.max(0.4) / 0.86, 0.35).min(1.02));
            cell.paper = mix3(cell.paper, bone, (sun.bleach * e).clamp(0.0, 1.0));
            for (k, c) in [0.975, 0.935, 0.85].into_iter().enumerate() { cell.paper[k] *= mix(1.0, c, under_it * sun.bleach.min(1.0)); }
            // Thin ink goes first, and what's left is brown.
            let gone = (sun.fade * e).clamp(0.0, 1.0);
            let a = cell.ink[3];
            if a > 0.0 {
                let kept = a.powf(1.0 + 0.9 * gone) * (1.0 - 0.86 * gone);
                cell.ink = tint(thinned(cell.ink, kept / a), [0.52, 0.31, 0.12], gone * 0.95);
            }
            // Dust along the edge of what lay there.
            let off = sd[i] + 1.5 + 0.8 * noise.fbm(1, p, 12.0, 2);
            let line = (-(off / 2.0).powi(2)).exp() * 0.7 + if off < 0.0 { 0.3 * (off / 7.0).exp() } else { 0.0 };
            let dust = (sun.dust * 0.30 * line * (0.5 + 0.8 * noise.fbm(2, p, 28.0, 3)).clamp(0.0, 1.2) * (1.0 + 0.5 * noise.fbm(3, p, 2.0, 2))).clamp(0.0, 0.7);
            for (k, c) in [0.5, 0.42, 0.32].into_iter().enumerate() { cell.paper[k] *= mix(1.0, c, dust); }
            if marks { cell.ink = under(cell.ink, as_ink([0.4, 0.32, 0.22], dust * 0.7)); }
        });
    }
}

impl Work {
    fn wear(&mut self, wear: &Wear) {
        let noise = Noise::new(wear.seed);
        let alpha: Vec<f32> = self.cells.iter().map(|cell| cell.ink[3]).collect();
        // How much ink is near, for toner to scatter from.
        let near: Vec<f32> = if wear.scatter > 0.0 {
            self.map(|i, p| {
                let mut most = alpha[i];
                for k in 0..8 {
                    let a = k as f32 * std::f32::consts::FRAC_PI_4;
                    for r in [WEAR_SCATTER * 0.4, WEAR_SCATTER] {
                        most = most.max(self.nearest(&alpha, p + Vec2::new(a.cos(), a.sin()) * r) * (1.2 - r / WEAR_SCATTER));
                    }
                }
                most.min(1.0)
            })
        } else {
            Vec::new()
        };
        self.each(|i, p, cell| {
            let a = cell.ink[3];
            if a > 0.0 {
                // Its edges roughened, faint ink dropping out and the rest
                // going solid.
                let rough = (a + 0.6 * wear.wear * noise.fbm(2, p, 1.1, 2) * 4.0 * a * (1.0 - a)).clamp(0.0, 1.0);
                let pushed = mix(rough, smoothstep(0.3, 0.6, rough), wear.contrast.min(1.0));
                // The paper showing through, in fine specks, more in places.
                let speck = noise.fbm(0, p, 1.2, 2) + 0.25 * noise.fbm(1, p, 45.0, 3);
                let threshold = 1.4 - 1.15 * wear.wear.min(1.0);
                let bare = smoothstep(threshold - 0.08, threshold + 0.08, speck);
                cell.ink = thinned(cell.ink, pushed * (1.0 - bare) / a);
            }
            if !near.is_empty() && near[i] > 0.0 {
                // Toner landing near the ink, in dots.
                const CELL: f32 = 3.2;
                let (cx, cy) = ((p.x / CELL).floor() as i32, (p.y / CELL).floor() as i32);
                let mut dot: f32 = 0.0;
                for y in cy - 1..=cy + 1 {
                    for x in cx - 1..=cx + 1 {
                        let chance = |n| cell_hash(x, y, wear.seed ^ 0x70e, n);
                        if chance(0) > 0.3 * wear.scatter * near[i] { continue; }
                        let site = Vec2::new(x as f32 + chance(1), y as f32 + chance(2)) * CELL;
                        let r = 0.3 + 0.6 * chance(3) * chance(3);
                        dot = dot.max(smoothstep(r + 0.35, r - 0.2, p.distance(site)));
                    }
                }
                cell.ink = under(cell.ink, as_ink([0.1, 0.095, 0.09], dot * 0.9));
            }
        });
    }

    fn stains(&mut self, stains: &Stains) {
        let noise = Noise::new(stains.seed);
        let blots = stains.blots(&self.page);
        let marks = self.marks_in_ink;
        self.each(|_, p, cell| {
            let mut clear = 1.0;
            for (k, (at, r)) in blots.iter().enumerate() {
                let (at, r) = (*at, *r);
                if p.distance(at) > r * 1.7 + stains.soft {
                    continue;
                }
                let layer = (k % 4) * 3;
                // A lobed blot, its edge wandering.
                let warp = Vec2::new(noise.fbm(layer, p, r * 0.8, 2), noise.fbm(layer + 1, p, r * 0.8, 2)) * (0.22 * r);
                let sd = (p + warp).distance(at) - r * (1.0 + 0.2 * noise.fbm(layer + 2, p, r * 0.3, 3));
                let edge = if stains.soft > 0.0 { smoothstep(stains.soft * 0.5, -stains.soft * 0.5, sd) } else { smoothstep(0.8, -0.8, sd) };
                if edge <= 0.0 {
                    continue;
                }
                // Mottled inside, darker where it dried at its rim.
                let body = (0.6 + 0.4 * noise.fbm(12 + k % 4, p, r * 0.35, 4)).clamp(0.15, 1.0);
                let rim = stains.rim * (-(-sd).max(0.0) / (2.0 + 0.012 * r)).exp();
                let dark = (edge * (0.65 * body + rim) * stains.strength).clamp(0.0, 1.0);
                clear *= 1.0 - dark;
            }
            let dark = 1.0 - clear;
            if dark <= 0.0 {
                return;
            }
            for k in 0..3 {
                cell.paper[k] *= mix(1.0, stains.color[k], dark);
                cell.ink[k] *= mix(1.0, stains.color[k], dark);
            }
            if marks {
                cell.ink = under(cell.ink, as_ink(stains.color.map(|c| c * 0.85), dark * 0.6));
            }
        });
    }

    fn gutter(&mut self, gutter: &Gutter) {
        let page = self.page;
        let marks = self.marks_in_ink;
        self.each(|_, p, cell| {
            let d = gutter.side.depth(&page, p).max(0.0);
            if d >= gutter.width {
                return;
            }
            let t = 1.0 - d / gutter.width;
            // Dark at the spine, falling away fast, then slowly.
            let shadow = gutter.depth * (0.75 * t.powi(4) + 0.25 * t * t);
            // Catching the light where the page turns down into it.
            let lift = 0.05 * gutter.depth * (-((t - 0.45) / 0.18).powi(2)).exp();
            cell.light *= (1.0 - shadow) * (1.0 + lift);
            if marks {
                cell.ink = under(cell.ink, as_ink([0.16, 0.14, 0.12], shadow * 0.8));
            }
        });
    }

    fn deckle(&mut self, deckle: &Deckle) {
        let noise = Noise::new(deckle.seed);
        let page = self.page;
        self.each(|_, p, cell| {
            let d = deckle.sides.iter().map(|side| side.depth(&page, p)).fold(f32::MAX, f32::min);
            let reach = deckle.width + deckle.feather + 2.0;
            if d > reach {
                return;
            }
            // Its edge wandering in and out, and its fibres thinning.
            let ragged = deckle.width * (0.5 + 0.5 * noise.fbm(0, p, deckle.width * 4.0 + 8.0, 4));
            let fibres = noise.fbm(1, p, 1.6, 2);
            let left = smoothstep(0.0, deckle.feather.max(0.5), d - ragged + 0.6 * deckle.feather * fibres);
            cell.left *= left;
            // Thinner toward its edge, so a little lighter.
            let thin = 1.0 - smoothstep(0.0, deckle.feather * 2.0 + 1.0, d - ragged);
            cell.paper = mix3(cell.paper, [1.0, 1.0, 1.0], 0.12 * thin);
        });
    }
}

/// Where a row of what's gone has paper: from each stretch's first pixel to
/// one past its last.
fn stretches(gone: &[bool]) -> Vec<(usize, usize)> {
    let mut paper = Vec::new();
    let mut x = 0;
    while let Some(from) = gone[x..].iter().position(|gone| !gone).map(|n| x + n) {
        x = gone[from..].iter().position(|gone| *gone).map_or(gone.len(), |n| from + n);
        paper.push((from, x));
    }
    paper
}

/// The scraps of paper cut loose on every side by what's gone from a grid
/// `w` by `h`, as stretches of its rows (the row, the first pixel, and one
/// past the last), from where each row has `paper` (see `stretches`).
pub(super) fn scraps(w: usize, h: usize, scale: f32, paper: impl Fn(usize) -> Vec<(usize, usize)> + Sync) -> Vec<(usize, usize, usize)> {
    // In square units; anything bigger was meant to be left.
    const SCRAP: f32 = 2500.0;
    let most = (SCRAP * scale * scale) as usize;
    let rows: Vec<Vec<(usize, usize)>> = (0..h).into_par_iter().map(&paper).collect();
    // Stretches that touch are one piece, which goes by the first of them:
    // how many pixels it has, and whether it's held at an edge of the grid.
    let mut pieces: Vec<(usize, usize, bool)> = Vec::new();
    fn first(pieces: &mut [(usize, usize, bool)], mut k: usize) -> usize {
        while pieces[k].0 != k {
            pieces[k].0 = pieces[pieces[k].0].0;
            k = pieces[k].0;
        }
        k
    }
    let mut above: &[(usize, usize)] = &[];
    for (y, row) in rows.iter().enumerate() {
        let (up, here) = (pieces.len() - above.len(), pieces.len());
        let mut next = 0;
        for (k, &(from, to)) in row.iter().enumerate() {
            pieces.push((here + k, to - from, y == 0 || y == h - 1 || from == 0 || to == w));
            while next < above.len() && above[next].1 <= from { next += 1; }
            let mut touching = next;
            while touching < above.len() && above[touching].0 < to {
                let (a, b) = (first(&mut pieces, up + touching), first(&mut pieces, here + k));
                if a != b {
                    let (a, b) = (a.min(b), a.max(b));
                    pieces[a] = (a, pieces[a].1 + pieces[b].1, pieces[a].2 || pieces[b].2);
                    pieces[b].0 = a;
                }
                touching += 1;
            }
        }
        above = row;
    }
    let mut scraps = Vec::new();
    let mut k = 0;
    for (y, row) in rows.iter().enumerate() {
        for &(from, to) in row {
            let piece = first(&mut pieces, k);
            let (_, size, held) = pieces[piece];
            if !held && size <= most {
                scraps.push((y, from, to));
            }
            k += 1;
        }
    }
    scraps
}

/// Whether `ring` winds round `p` (crossing count).
fn winds(ring: &[Vec2], p: Vec2) -> bool {
    let mut inside = false;
    for (a, b) in ring.iter().zip(ring.iter().cycle().skip(1)) {
        if (a.y > p.y) != (b.y > p.y) && p.x < a.x + (p.y - a.y) * (b.x - a.x) / (b.y - a.y) {
            inside = !inside;
        }
    }
    inside
}

/// `p` against a line of points: how far to its side (signed), which way
/// the line runs there, and how far past its ends.
fn across(line: &[Vec2], p: Vec2) -> Option<(f32, Vec2, f32)> {
    let mut best: Option<(f32, f32, Vec2, f32)> = None;
    let last = line.len().checked_sub(2)?;
    for (k, pair) in line.windows(2).enumerate() {
        let ab = pair[1] - pair[0];
        let len = ab.length();
        if len < 1e-4 { continue; }
        let dir = ab / len;
        let t = (p - pair[0]).dot(dir);
        let side = (p - pair[0]).dot(Vec2::new(-dir.y, dir.x));
        let over = if t < 0.0 { -t } else { (t - len).max(0.0) };
        let reach = side.hypot(over);
        if best.is_none_or(|b| reach < b.0) {
            let past = if (t < 0.0 && k == 0) || (t > len && k == last) { over } else { 0.0 };
            best = Some((reach, side, dir, past));
        }
    }
    best.map(|(_, side, dir, past)| (side, dir, past))
}

/// How far `p` is from a line of points, and how far along it, 0 to 1, the
/// nearest place is.
fn along(line: &[Vec2], p: Vec2) -> (f32, f32) {
    let total: f32 = line.windows(2).map(|s| s[0].distance(s[1])).sum();
    let (mut nearest, mut at, mut run) = (f32::MAX, 0.0, 0.0);
    for pair in line.windows(2) {
        let ab = pair[1] - pair[0];
        let len = ab.length();
        if len < 1e-4 { continue; }
        let t = ((p - pair[0]).dot(ab) / (len * len)).clamp(0.0, 1.0);
        let d = p.distance(pair[0] + ab * t);
        if d < nearest {
            nearest = d;
            at = run + t * len;
        }
        run += len;
    }
    (nearest, at / total.max(1e-4))
}

/// A number in [0, 1) for a cell.
fn cell_hash(x: i32, y: i32, seed: u32, n: u32) -> f32 {
    let mut h = (x as u32).wrapping_mul(0x8da6_b343) ^ (y as u32).wrapping_mul(0xd816_3841) ^ seed.wrapping_mul(0xcb1a_b31f) ^ n.wrapping_mul(0x9e37_79b9);
    h ^= h >> 16;
    h = h.wrapping_mul(0x7feb_352d);
    h ^= h >> 15;
    h = h.wrapping_mul(0x846c_a68b);
    h ^= h >> 16;
    h as f32 / 4_294_967_296.0
}

#[cfg(test)]
mod tests {
    use super::*;
    use image::Rgba;

    fn square(x0: f32, y0: f32, x1: f32, y1: f32) -> Vec<Vec2> {
        vec![Vec2::new(x0, y0), Vec2::new(x1, y0), Vec2::new(x1, y1), Vec2::new(x0, y1)]
    }

    const PAGE: (u32, u32) = (600, 400);

    fn page() -> Aabb {
        Aabb::new(Vec2::ZERO, Vec2::new(PAGE.0 as f32, PAGE.1 as f32))
    }

    fn all_ink(at: (i64, i64), size: (u32, u32)) -> Placed {
        Placed { image: RgbaImage::from_pixel(size.0, size.1, Rgba([40, 30, 20, 255])), at }
    }

    /// The whole page covered in ink, once `effect` has happened to it.
    fn inked(effect: Effect) -> RgbaImage {
        on_ink(&[effect], &all_ink((0, 0), PAGE), page(), 1.0, false)
    }

    fn sheet() -> Sheet {
        Sheet { corner: (0, 0), size: PAGE, scale: 1.0, seed: 1, paper: Default::default() }
    }

    /// The page's bare paper, once `effect` has happened to it.
    fn papered(effects: &[Effect]) -> RgbaImage {
        on_parchment(effects, &Placed { image: RgbaImage::new(1, 1), at: (0, 0) }, &sheet(), None, page())
    }

    fn brightness(image: &RgbaImage, x: u32, y: u32) -> i32 {
        // Averaged over a few pixels, past the paper's grain.
        (0..49).map(|k| image.get_pixel(x - 3 + k % 7, y - 3 + k / 7).0[..3].iter().map(|v| *v as i32).sum::<i32>()).sum::<i32>() / 49
    }

    #[test]
    fn fire_burns_a_hole_and_browns_the_paper_round_it() {
        let image = papered(&[Effect::Fire(Fire { soot: 0.0, brown: 16.0, ..Fire::new(vec![square(200.0, 150.0, 320.0, 260.0)]) })]);
        let plain = papered(&[]);
        assert_eq!(image.get_pixel(260, 205).0[3], 0, "burnt away");
        let edge = (200..500).find(|x| *x > 260 && image.get_pixel(*x, 205).0[3] == 255).expect("the hole has an edge");
        assert!(brightness(&image, edge + 5, 205) < 250, "charred at the edge");
        assert!(brightness(&image, edge + 16, 205) < brightness(&plain, edge + 16, 205) - 40, "browned beside it");
        assert_eq!(image.get_pixel(590, 10), plain.get_pixel(590, 10), "left alone far off");
    }

    #[test]
    fn a_fold_wears_ink_off_along_it_only() {
        let fold = Fold { wear: 1.0, ..Fold::new(vec![vec![Vec2::new(0.0, 200.0), Vec2::new(600.0, 200.0)]]) };
        let image = inked(Effect::Fold(fold));
        let worn = |row: u32| (0..PAGE.0).filter(|x| image.get_pixel(*x, row).0[3] < 128).count();
        assert!((197..204).map(worn).sum::<usize>() > 200, "ink gone along the crease");
        assert_eq!(worn(150) + worn(250), 0, "and not off it");
    }

    #[test]
    fn scraps_cut_loose_go_and_the_page_stays() {
        let work = Work::new(&[], ((0, 0), (60, 40)), Aabb::new(Vec2::ZERO, Vec2::new(60.0, 40.0)), 1.0, false);
        // A ring gone, with paper inside it and all round it.
        let ring = |x: usize, y: usize| (10..30).contains(&x) && (10..30).contains(&y) && !((15..25).contains(&x) && (15..25).contains(&y));
        let gone = work.without_scraps((0..60 * 40).map(|i| ring(i % 60, i / 60)).collect());
        assert!(gone[20 * 60 + 20], "the scrap in the ring went");
        assert_eq!(gone.iter().filter(|g| **g).count(), 400, "and nothing else");
    }

    #[test]
    fn ink_bleeds_alike_all_over_the_page() {
        // Short bars all over, each to bleed below itself.
        let bars = Placed { image: RgbaImage::from_fn(PAGE.0, PAGE.1, |x, y| Rgba([200, 30, 20, if x % 40 < 20 && y % 40 < 4 { 255 } else { 0 }])), at: (0, 0) };
        let bleed = Bleed { runs: 0.5, run_length: 10.0, ..Bleed::default() };
        let image = on_ink(&[Effect::Bleed(bleed)], &bars, page(), 1.0, false);
        // The ink in the gap under each bar.
        let bled: Vec<u32> = (0..10 * 15).map(|k| {
            let (left, top) = (k % 15 * 40, k / 15 * 40);
            (0..20 * 10).map(|i| image.get_pixel(left + i % 20, top + 6 + i / 20).0[3] as u32).sum()
        }).collect();
        let (least, most) = (*bled.iter().min().unwrap(), *bled.iter().max().unwrap());
        assert!(least > 0 && most < least * 2, "from {} to {}", least, most);
        // A canvas smaller than the page bleeds as the same ink on all of it.
        let block = |at: (i64, i64), size: (u32, u32)| Placed {
            image: RgbaImage::from_fn(size.0, size.1, |x, y| {
                let (x, y) = (x as i64 + at.0, y as i64 + at.1);
                Rgba([200, 30, 20, if (380..420).contains(&x) && (200..240).contains(&y) { 255 } else { 0 }])
            }),
            at,
        };
        let on = |ink: Placed| on_ink(&[Effect::Bleed(Bleed { runs: 0.5, ..Bleed::default() })], &ink, page(), 1.0, false);
        let (whole, part) = (on(block((0, 0), PAGE)), on(block((300, 100), (200, 250))));
        assert!(part.enumerate_pixels().all(|(x, y, p)| (p.0[3] as i32 - whole.get_pixel(x + 300, y + 100).0[3] as i32).abs() <= 1), "the same in part");
        // As strong as it gets, it's still the ink's own colour.
        let strong = on_ink(&[Effect::Bleed(Bleed { halo: 5.0, runs: 5.0, ..Bleed::default() })], &bars, page(), 1.0, false);
        assert!(strong.pixels().all(|p| p.0[3] < 40 || (p.0[0] as i32 - 200).abs() <= 6), "its colour kept");
    }

    #[test]
    fn folds_that_cross_wear_through() {
        let lines = || vec![vec![Vec2::new(0.0, 200.0), Vec2::new(600.0, 200.0)], vec![Vec2::new(300.0, 0.0), Vec2::new(300.0, 400.0)]];
        let holes = |wear: f32| papered(&[Effect::Fold(Fold { wear, ..Fold::new(lines()) })]).pixels().filter(|p| p.0[3] == 0).count();
        assert!(holes(1.3) > 10, "a hole where they cross");
        assert_eq!(holes(0.2), 0, "but not in a fold hardly worn");
    }

    #[test]
    fn a_page_drawn_on_is_the_paper_and_its_holes_stay_holes() {
        let mut under = RgbaImage::from_pixel(PAGE.0, PAGE.1, Rgba([200, 180, 150, 255]));
        for y in 0..50 {
            for x in 0..50 { under.put_pixel(x, y, Rgba([0, 0, 0, 0])); }
        }
        let ink = all_ink((0, 0), (100, 100));
        let image = on_parchment(&[], &ink, &sheet(), Some(under), page());
        assert_eq!(image.get_pixel(300, 200).0, [200, 180, 150, 255], "its paper as it was");
        assert_eq!(image.get_pixel(20, 20).0[3], 0, "no paper, so no ink on it");
        let inked = image.get_pixel(80, 80).0;
        assert!(inked[0] < 100 && inked[3] == 255, "ink on the rest: {:?}", inked);
    }

    #[test]
    fn crumpling_shades_the_paper_and_leaves_it_whole() {
        let image = papered(&[Effect::Crumple(Crumple::default())]);
        let plain = papered(&[]);
        assert!(image.pixels().all(|p| p.0[3] == 255));
        let changed = image.pixels().zip(plain.pixels()).filter(|(a, b)| (a.0[0] as i32 - b.0[0] as i32).abs() > 4).count();
        assert!(changed > image.pixels().len() / 4, "only {} pixels changed", changed);
    }

    #[test]
    fn a_tear_takes_a_piece_and_a_rip_opens_from_its_start() {
        let piece = inked(Effect::Tear(Tear::new(vec![square(400.0, -20.0, 640.0, 200.0)], vec![])));
        assert_eq!(piece.get_pixel(550, 60).0[3], 0);
        assert_eq!(piece.get_pixel(100, 300).0, [40, 30, 20, 255]);
        let rip = papered(&[Effect::Tear(Tear { gap: 14.0, ..Tear::new(vec![], vec![vec![Vec2::new(-5.0, 200.0), Vec2::new(300.0, 200.0)]]) })]);
        let open = |x: u32| (0..PAGE.1).filter(|y| rip.get_pixel(x, *y).0[3] < 128).count();
        assert!(open(15) > open(200) && open(200) > 0, "{} then {}", open(15), open(200));
        assert_eq!(open(340), 0, "whole past its tip");
    }

    #[test]
    fn the_sun_fades_ink_but_not_under_what_lay_on_it() {
        let image = inked(Effect::Sun(Sun { covered: vec![square(200.0, 100.0, 400.0, 300.0)], ..Sun::default() }));
        assert_eq!(image.get_pixel(300, 200).0, [40, 30, 20, 255]);
        assert!(image.get_pixel(60, 60).0[3] < 170);
    }

    /// A canvas of a dot, at any scale.
    #[test]
    fn the_smallest_image_can_be_damaged() {
        let over = || vec![square(-5.0, -5.0, 5.0, 5.0)];
        let effects = [
            Effect::Water(Water::new(over())), Effect::Bleed(Bleed::default()), Effect::Fire(Fire::new(over())), Effect::Fold(Fold::new(over())),
            Effect::Crumple(Crumple::default()), Effect::Tear(Tear::new(over(), over())), Effect::Sun(Sun { covered: over(), ..Sun::default() }),
        ];
        for scale in [0.1, 1.0, 3.0] {
            for size in [(1, 1), (40, 1), (1, 40)] {
                let dot = Aabb::new(Vec2::ZERO, Vec2::new(size.0 as f32, size.1 as f32) / scale);
                for effect in &effects {
                    let image = on_ink(std::slice::from_ref(effect), &all_ink((0, 0), size), dot, scale, true);
                    assert_eq!(image.dimensions(), size);
                }
            }
        }
    }

    /// Tiles of a page, and canvases smaller than it, are marked as the
    /// whole page is.
    #[test]
    fn a_part_of_a_page_is_marked_as_the_whole_is() {
        let covered = vec![square(250.0, 80.0, 350.0, 300.0)];
        let line = vec![vec![Vec2::new(0.0, 190.0), Vec2::new(600.0, 210.0)]];
        for effect in [
            Effect::Fire(Fire::new(vec![square(250.0, 150.0, 330.0, 260.0)])),
            Effect::Fold(Fold::new(line.clone())),
            Effect::Crumple(Crumple::default()),
            Effect::Tear(Tear::new(vec![square(260.0, -20.0, 640.0, 120.0)], line)),
            Effect::Sun(Sun { covered, ..Sun::default() }),
        ] {
            let name = format!("{:?}", effect).split('(').next().unwrap().to_string();
            let effects = [effect];
            let whole = on_ink(&effects, &all_ink((0, 0), PAGE), page(), 1.0, true);
            let part = on_ink(&effects, &all_ink((300, 100), (200, 250)), page(), 1.0, true);
            let worst = part.enumerate_pixels().map(|(x, y, p)| {
                let q = whole.get_pixel(x + 300, y + 100);
                // Colour matters as much as there's ink to show it.
                (0..4).map(|k| (p.0[k] as i32 - q.0[k] as i32).abs() * if k < 3 { q.0[3] as i32 } else { 255 } / 255).max().unwrap()
            }).max().unwrap();
            assert!(worst <= 3, "{}: off by {}", name, worst);
        }
    }
}
