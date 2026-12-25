//! Fills: colour laid flat inside a closed shape, as a printer's solid or a
//! colourist's wash, rather than built up from pen lines.
//!
//! A fill is a stroke whose path is its shape: closed rings, inside by the
//! nonzero rule (`path_ops::region` makes them). Darkly draws pen strokes;
//! a fill's pixels are worked out here, on the render's own pixel grid, and
//! laid over the strokes drawn before it (`darkly::render_canvas`). Or the
//! GPU works them out, where strokes are drawn in tiles: `tiles/fills.wgsl`
//! has the same as `raster`. Keep the two in step.

use image::RgbaImage;
use noise::{NoiseFn, Perlin};
use parry2d::math::Vec2;
use rayon::prelude::*;

use crate::journal::compose::Placed;

/// How a fill is laid. Lengths are in canvas units.
#[derive(Clone, Copy, Debug, Default, PartialEq)]
pub struct Fill {
    /// How far it's shifted from its shape, as a colour printed or laid
    /// out of register is.
    pub offset: Vec2,
    /// How wide its edge fades over, from all colour to none; 0 is crisp.
    pub soft: f32,
    /// How far its edge wanders in and out of its shape.
    pub ragged: f32,
    /// How much of the paper's grain shows through it, from 0 (none) to 1
    /// (nearly all).
    pub grain: f32,
    /// What it's laid as: flat colour, metal leaf or a watercolour wash.
    pub texture: Texture,
    /// How worn leaf is, from 0 (whole) to 1: its cracks and lost flakes.
    pub wear: f32,
}

/// What a fill is laid as.
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
pub enum Texture {
    /// Flat colour.
    #[default]
    Flat,
    /// Metal leaf in the fill's colour: crinkled into facets that catch the
    /// light, a broad sheen across it, its edge darker, and, as it wears,
    /// cracked and missing flakes.
    Leaf,
    /// A watercolour wash: its colour pooled at its edge, mottled, blooming
    /// where it dried unevenly, settled in the paper's pits.
    Wash,
}

impl Texture {
    /// How far in from its edge its look changes, in canvas units.
    fn depth(self) -> f32 {
        match self {
            Texture::Flat => 0.0,
            Texture::Leaf => 8.0,
            Texture::Wash => 6.0,
        }
    }
}

impl Fill {
    /// How far past its shape its colour can reach.
    pub fn reach(&self) -> f32 {
        self.offset.length() + self.soft / 2.0 + self.ragged
    }
}

/// How far apart the paper's pits are, in canvas units: where a fill's
/// grain bares it first.
const GRAIN_PITS: f32 = 2.6;
/// How much the pits count in the grain, and its rougher scales of noise,
/// in canvas units across a bump, and how much each counts.
const GRAIN_PIT_WEIGHT: f32 = 0.6;
const GRAIN_OCTAVES: [(f64, f64); 2] = [(1.3, 0.25), (0.6, 0.15)];
/// How wide the grain's threshold blurs, as a fraction of its range.
const GRAIN_BLUR: f32 = 0.05;
/// How many samples of the grain its spread is measured from.
const GRAIN_SAMPLES: usize = 64;
/// A ragged edge's scales of noise, as multiples of how ragged it is.
const RAGGED_OCTAVES: [(f64, f64); 3] = [(4.0, 0.55), (1.6, 0.3), (0.6, 0.15)];
/// The grain's own seed: the paper's, the same under every fill.
pub(crate) const GRAIN_SEED: u32 = 0x9a1e;
/// What a texture's noises' seeds are from its fill's: its sheen's or its
/// mottling's, its flakes' or its blooms', and its fine wrinkles' or its
/// drift of colour's.
pub(crate) const TEXTURE_SEEDS: [u32; 3] = [0x51ee_7a11, 0x0f1a_6e5d, 0x3c0d_d1f7];

/// How a fill's pixels map to the canvas: pixel `q`'s centre is at
/// `origin + (q + 0.5) / ratio` (in the shape's own place, before its
/// offset).
#[derive(Clone, Copy, Debug)]
pub struct Grid {
    pub origin: Vec2,
    pub ratio: Vec2,
}

impl Grid {
    pub fn to_pixels(&self, p: Vec2) -> Vec2 {
        (p - self.origin) * self.ratio
    }
    pub fn to_canvas(&self, q: Vec2) -> Vec2 {
        self.origin + q / self.ratio
    }
}

/// A fill's shape as a render has it, in the render's pixels.
pub(crate) struct Shape {
    /// Its edges, each from one of a ring's points to the next.
    pub edges: Vec<(Vec2, Vec2)>,
    /// Pixels per canvas unit; near enough the same across and down.
    pub scale: f32,
    /// How wide its edge fades over, and how far that wanders.
    pub soft: f32,
    pub ragged: f32,
    /// How far from the edge how far that is matters: its edge's reach, and
    /// as far in as its texture changes.
    pub band: f32,
    /// The pixels it could be on: the first across and down, and one past
    /// the last.
    pub from: (i64, i64),
    pub to: (i64, i64),
}

impl Shape {
    /// `rings` (closed rings, inside by the nonzero rule, in canvas units)
    /// laid as `fill` says on a render `size` pixels big on `grid`. `None` if
    /// none of it falls in the render.
    pub fn new(rings: &[Vec<Vec2>], fill: &Fill, size: (u32, u32), grid: Grid) -> Option<Shape> {
        let scale = (grid.ratio.x + grid.ratio.y) / 2.0;
        let rings: Vec<Vec<Vec2>> = rings.iter()
            .filter(|ring| ring.len() >= 3)
            .map(|ring| ring.iter().map(|p| grid.to_pixels(*p + fill.offset)).collect())
            .collect();
        let (soft, ragged) = (fill.soft * scale, fill.ragged * scale);
        let band = soft / 2.0 + ragged + 1.5 + fill.texture.depth() * scale;
        let (lo, hi) = rings.iter().flatten().fold((Vec2::splat(f32::MAX), Vec2::splat(f32::MIN)), |(lo, hi), p| (lo.min(*p), hi.max(*p)));
        if !(lo.is_finite() && hi.is_finite()) {
            return None;
        }
        let from = (((lo.x - band).floor() as i64).max(0), ((lo.y - band).floor() as i64).max(0));
        let to = (((hi.x + band).ceil() as i64).min(size.0 as i64), ((hi.y + band).ceil() as i64).min(size.1 as i64));
        if from.0 >= to.0 || from.1 >= to.1 {
            return None;
        }
        let edges = rings.iter()
            .flat_map(|ring| ring.iter().zip(ring.iter().cycle().skip(1)).map(|(a, b)| (*a, *b)))
            .filter(|(a, b)| a != b)
            .collect();
        Some(Shape { edges, scale, soft, ragged, band, from, to })
    }

    /// Each row of pixels from `first` up to `end`'s edges, those crossing
    /// its middle.
    pub fn rows(&self, first: i64, end: i64) -> Vec<Vec<u32>> {
        let mut rows: Vec<Vec<u32>> = vec![Vec::new(); (end - first) as usize];
        for (i, (a, b)) in self.edges.iter().enumerate() {
            let (top, bottom) = (a.y.min(b.y), a.y.max(b.y));
            for y in ((top - 0.5).ceil() as i64).max(first)..((bottom - 0.5).ceil() as i64).min(end) {
                rows[(y - first) as usize].push(i as u32);
            }
        }
        rows
    }

    /// Where the middle of row `y` crosses one of its edges, and which way.
    pub fn crossing(&self, y: i64, edge: u32) -> (f32, i32) {
        let (a, b) = self.edges[edge as usize];
        (a.x + (y as f32 + 0.5 - a.y) * (b.x - a.x) / (b.y - a.y), if b.y > a.y { 1 } else { -1 })
    }
}

/// A fill's pixels: `rings` its shape (closed rings, inside by the nonzero
/// rule, in canvas units), laid as `fill` says on a render `size` pixels
/// big on `grid`, its colour at each point (straight sRGB, 0-1) from
/// `colour`. `seed` is its stroke's, for its ragged edge. `None` if none of
/// it falls in the render.
pub fn raster(rings: &[Vec<Vec2>], fill: &Fill, seed: u32, size: (u32, u32), grid: Grid, colour: impl Fn(Vec2) -> [f32; 4] + Sync) -> Option<Placed> {
    let shape = Shape::new(rings, fill, size, grid)?;
    let &Shape { ref edges, scale, soft, ragged, band, from: (x0, y0), to: (x1, y1) } = &shape;
    let (w, h) = ((x1 - x0) as usize, (y1 - y0) as usize);
    let rows = shape.rows(y0, y1);
    // Cells of the fill's box, each with the edges within `band` of it.
    let cell = (2.0 * band).max(16.0).ceil() as usize;
    let (columns, cell_rows) = (w.div_ceil(cell), h.div_ceil(cell));
    let mut cells: Vec<Vec<u32>> = vec![Vec::new(); columns * cell_rows];
    for (i, (a, b)) in edges.iter().enumerate() {
        let corner = Vec2::new(x0 as f32, y0 as f32);
        let (elo, ehi) = ((a.min(*b) - corner - Vec2::splat(band)) / cell as f32, (a.max(*b) - corner + Vec2::splat(band)) / cell as f32);
        if elo.x >= columns as f32 || elo.y >= cell_rows as f32 || ehi.x < 0.0 || ehi.y < 0.0 {
            continue;
        }
        let (cx0, cy0) = (elo.x.max(0.0) as usize, elo.y.max(0.0) as usize);
        let (cx1, cy1) = ((ehi.x as usize).min(columns - 1), (ehi.y as usize).min(cell_rows - 1));
        for cy in cy0..=cy1 {
            for cx in cx0..=cx1 {
                cells[cy * columns + cx].push(i as u32);
            }
        }
    }
    let grain_noise = (fill.grain > 0.0 || fill.texture == Texture::Wash).then(|| Perlin::new(GRAIN_SEED));
    let ragged_noise = (fill.ragged > 0.0).then(|| Perlin::new(seed));
    let grain = fill.grain.clamp(0.0, 1.0);
    let texture = Textured::new(fill, seed);
    let mut pixels = vec![0u8; w * h * 4];
    pixels.par_chunks_mut(w * 4).enumerate().for_each_init(Vec::new, |crossings, (row, out)| {
        let y = y0 + row as i64;
        let yc = y as f32 + 0.5;
        // Where the row's middle crosses the edges, and which way.
        crossings.clear();
        crossings.extend(rows[row].iter().map(|&i| shape.crossing(y, i)));
        crossings.sort_by(|a: &(f32, i32), b| a.0.total_cmp(&b.0));
        let mut next = 0;
        let mut winding = 0;
        for (column, px) in out.chunks_exact_mut(4).enumerate() {
            let x = x0 + column as i64;
            let q = Vec2::new(x as f32 + 0.5, yc);
            while next < crossings.len() && crossings[next].0 < q.x {
                winding += crossings[next].1;
                next += 1;
            }
            let inside = winding != 0;
            // The distance to the nearest edge, if it's near.
            let near = &cells[(row / cell) * columns + column / cell];
            let distance = near.iter().fold(f32::MAX, |d, &i| {
                let (a, b) = edges[i as usize];
                d.min(to_segment(q, a, b))
            });
            // Where it is on the canvas, and in its shape's own place, before
            // its offset (its edge's wander and its texture move with it).
            let p = grid.to_canvas(q);
            let own = p - fill.offset;
            // Signed, in pixels: below 0 inside.
            let sd = if distance >= band {
                if inside { -band } else { band }
            } else {
                let sd = if inside { -distance } else { distance };
                match &ragged_noise {
                    Some(noise) => sd + ragged * octaves(noise, own, fill.ragged as f64, &RAGGED_OCTAVES),
                    None => sd,
                }
            };
            let coverage = if soft > 0.0 {
                smoothstep(soft / 2.0, -soft / 2.0, sd)
            } else {
                (0.5 - sd).clamp(0.0, 1.0)
            };
            if coverage <= 0.0 {
                continue;
            }
            let coverage = match &grain_noise {
                // The paper's own place, whatever the fill's offset.
                Some(noise) if grain > 0.0 => coverage * smoothstep(grain - GRAIN_BLUR, grain + GRAIN_BLUR, tooth(noise, p)),
                _ => coverage,
            };
            if coverage <= 0.0 {
                continue;
            }
            let [r, g, b, a] = colour(own);
            // How far in from its edge, in canvas units.
            let depth = (-sd / scale).max(0.0);
            let ([r, g, b], a) = match &texture {
                None => ([r, g, b], a * coverage),
                Some(t) => {
                    let paper = grain_noise.as_ref().map(|noise| tooth(noise, p));
                    let (rgb, cover) = t.at(own, depth, paper, [r, g, b]);
                    (rgb, a * coverage * cover)
                }
            };
            let byte = |v: f32| (v.clamp(0.0, 1.0) * 255.0).round() as u8;
            px.copy_from_slice(&[byte(r), byte(g), byte(b), byte(a)]);
        }
    });
    let image = RgbaImage::from_raw(w as u32, h as u32, pixels).expect("a pixel per position");
    Some(Placed { image, at: (x0, y0) })
}

/// Leaf's facets: how far apart its crinkles are, in canvas units.
const LEAF_FACETS: f32 = 12.0;
/// How far across leaf's sheen and the patches its flakes go from, in
/// canvas units.
const LEAF_SHEEN: f64 = 55.0;
const LEAF_FLAKES: f64 = 9.0;
/// How far across a wash's mottling, its blooms and its drift of colour
/// are, in canvas units.
const WASH_MOTTLE: f64 = 55.0;
const WASH_BLOOMS: f64 = 40.0;
const WASH_DRIFT: f64 = 160.0;

/// A fill's texture, ready to shade its pixels.
struct Textured {
    texture: Texture,
    wear: f32,
    seed: u32,
    // Its sheen or mottling; its flakes or blooms; its fine wrinkles or
    // drift of colour.
    broad: Perlin,
    patches: Perlin,
    fine: Perlin,
}

impl Textured {
    fn new(fill: &Fill, seed: u32) -> Option<Self> {
        (fill.texture != Texture::Flat).then(|| {
            let [broad, patches, fine] = TEXTURE_SEEDS.map(|own| Perlin::new(seed ^ own));
            Textured { texture: fill.texture, wear: fill.wear.clamp(0.0, 1.0), seed, broad, patches, fine }
        })
    }

    /// Its colour at `p` (in its shape's own place), `depth` in from its
    /// edge, laid on `rgb`, and how much of it is there; `paper` is the
    /// paper's tooth there (0 its pits), for a wash to settle in.
    fn at(&self, p: Vec2, depth: f32, paper: Option<f32>, rgb: [f32; 3]) -> ([f32; 3], f32) {
        match self.texture {
            Texture::Flat => (rgb, 1.0),
            Texture::Leaf => self.leaf(p, depth, rgb),
            Texture::Wash => self.wash(p, depth, paper.unwrap_or(0.5), rgb),
        }
    }

    /// The facet `p` lies in, of those scattered `size` apart: how it's
    /// tilted to the light, from -1 to 1, and how far it is from the next
    /// facet's edge, in facets.
    fn facet(&self, p: Vec2, size: f32, salt: u32) -> (f32, f32) {
        let q = p / size;
        let (cx, cy) = (q.x.floor() as i32, q.y.floor() as i32);
        let (mut first, mut second, mut nearest) = (f32::MAX, f32::MAX, 0u32);
        for dy in -1..=1 {
            for dx in -1..=1 {
                let h = hash(cx + dx, cy + dy) ^ self.seed.wrapping_mul(0x9e37_79b9) ^ salt;
                let h = h ^ (h >> 16).wrapping_mul(0x7feb_352d);
                let point = Vec2::new((cx + dx) as f32 + (h & 0xffff) as f32 / 65536.0, (cy + dy) as f32 + (h >> 16) as f32 / 65536.0);
                let d = q.distance(point);
                if d < first {
                    (second, first, nearest) = (first, d, h);
                } else if d < second {
                    second = d;
                }
            }
        }
        let tilt = (nearest.wrapping_mul(0x2c1b_3c6d) >> 8) as f32 / (1u32 << 24) as f32 * 2.0 - 1.0;
        (tilt, second - first)
    }

    fn leaf(&self, p: Vec2, depth: f32, rgb: [f32; 3]) -> ([f32; 3], f32) {
        // Crumpled into facets, large and small, each tilted its own way to
        // the light, under a broad sheen.
        let (big, _) = self.facet(p, LEAF_FACETS * 1.6, 0x0b16);
        let (small, gap) = self.facet(p, LEAF_FACETS * 0.55, 0x5a11);
        let fold = 1.0 - smoothstep(0.0, 0.06, gap);
        let sheen = octaves(&self.broad, p, LEAF_SHEEN, &[(1.0, 0.6), (0.4, 0.4)]);
        let wrinkle = octaves(&self.fine, p, 1.0, &[(3.0, 1.0)]);
        let mut shade = 0.42 * sheen + 0.2 * big + 0.13 * small + 0.04 * wrinkle - 0.06 * fold;
        // Its brightest catching the light.
        if shade > 0.2 {
            shade += (shade - 0.2) * 0.9;
        }
        // Its edge, burnished down darker.
        shade -= 0.35 * (-depth / 1.2).exp();
        let mut cover = 1.0;
        if self.wear > 0.0 {
            // Cracks along some folds, showing what it's laid on.
            let cracking = octaves(&self.patches, p, LEAF_SHEEN / 3.0, &[(1.0, 1.0)]);
            if fold > 0.6 && cracking > 1.0 - 1.4 * self.wear {
                shade = -0.75;
            }
            // Flakes lost, most at its edge.
            let lost = octaves(&self.patches, p + Vec2::splat(311.0), LEAF_FLAKES, &[(1.0, 0.7), (0.4, 0.3)]) + 0.6 * (-depth / 2.5).exp();
            let threshold = 1.25 - 0.85 * self.wear;
            cover = 1.0 - smoothstep(threshold - 0.04, threshold + 0.04, lost);
        }
        let shade = shade.clamp(-0.85, 0.75);
        let rgb = if shade >= 0.0 {
            // Toward a pale highlight of its own hue.
            rgb.map(|c| c + (1.0 - c) * shade * 0.85)
        } else {
            // Down toward a warm dark: blue first, red last.
            let warm = [0.75, 0.9, 1.1];
            [0, 1, 2].map(|k| rgb[k] * (1.0 + shade * warm[k]).max(0.05))
        };
        (rgb, cover)
    }

    fn wash(&self, p: Vec2, depth: f32, paper: f32, rgb: [f32; 3]) -> ([f32; 3], f32) {
        // Pooled where it dried at its edge.
        let mut density = 1.0 + 0.7 * (-depth / 1.4).exp() + 0.25 * (-depth / 5.0).exp();
        // Laid heavier here and lighter there, and mottled.
        density *= 1.0 + 0.4 * octaves(&self.fine, p + Vec2::splat(517.0), WASH_DRIFT, &[(1.0, 1.0)]);
        density *= 1.0 + 0.35 * octaves(&self.broad, p, WASH_MOTTLE, &[(1.0, 0.55), (0.35, 0.3), (0.12, 0.15)]);
        // Blooms: patches pushed paler, edged where the water stopped.
        let bloom = octaves(&self.patches, p, WASH_BLOOMS, &[(1.0, 0.65), (0.35, 0.35)]);
        if bloom > 0.4 {
            density *= 0.8;
        }
        density *= 1.0 + 0.45 * (-((bloom - 0.4) / 0.03).powi(2)).exp();
        // Settled in the paper's pits.
        density *= 0.85 + 0.3 * (1.0 - paper);
        // Its colour drifting a little, warmer and cooler.
        let drift = 0.07 * octaves(&self.fine, p, WASH_DRIFT, &[(1.0, 1.0)]);
        let rgb = [rgb[0] * (1.0 + drift), rgb[1], rgb[2] * (1.0 - drift)];
        (rgb, density.max(0.0))
    }
}

/// The distance from `p` to the segment from `a` to `b`.
pub(crate) fn to_segment(p: Vec2, a: Vec2, b: Vec2) -> f32 {
    let ab = b - a;
    let t = ((p - a).dot(ab) / ab.length_squared().max(1e-12)).clamp(0.0, 1.0);
    p.distance(a + ab * t)
}

fn smoothstep(edge0: f32, edge1: f32, x: f32) -> f32 {
    let t = ((x - edge0) / (edge1 - edge0)).clamp(0.0, 1.0);
    t * t * (3.0 - 2.0 * t)
}

/// Noise at `p` summed over `octaves` (sizes as multiples of `unit`, and
/// weights), from about -1 to 1.
fn octaves(noise: &Perlin, p: Vec2, unit: f64, octaves: &[(f64, f64)]) -> f32 {
    octaves.iter().enumerate().fold(0.0, |sum, (k, (size, weight))| {
        let size = (size * unit).max(0.05);
        // Each octave's noise from its own part of the plane.
        let shift = 37.1 * k as f64;
        sum + weight * noise.get([p.x as f64 / size + shift, p.y as f64 / size - shift])
    }) as f32 * 1.6
}

/// How high the paper's grain stands at `p`, from 0 to 1, spread evenly:
/// a fill with grain `g` leaves bare the lowest `g` of it.
fn tooth(noise: &Perlin, p: Vec2) -> f32 {
    let (n, spread) = (height(noise, p), grain_spread());
    spread.partition_point(|h| *h < n) as f32 / spread.len() as f32
}

/// The heights the grain has across a wide stretch of paper, sorted: a
/// height's rank among them is how much of the paper is lower.
pub(crate) fn grain_spread() -> &'static [f32] {
    static SPREAD: std::sync::OnceLock<Vec<f32>> = std::sync::OnceLock::new();
    SPREAD.get_or_init(|| {
        let noise = Perlin::new(GRAIN_SEED);
        let mut heights: Vec<f32> = (0..GRAIN_SAMPLES * GRAIN_SAMPLES).map(|i| {
            let (x, y) = ((i % GRAIN_SAMPLES) as f32, (i / GRAIN_SAMPLES) as f32);
            height(&noise, Vec2::new(x * 7.31 + 0.37, y * 6.97 + 0.71))
        }).collect();
        heights.sort_by(f32::total_cmp);
        heights
    })
}

/// The paper's height at `p`: low in its pits, scattered about a grid
/// `GRAIN_PITS` apart, and roughened.
fn height(noise: &Perlin, p: Vec2) -> f32 {
    let q = p / GRAIN_PITS;
    let (cx, cy) = (q.x.floor() as i32, q.y.floor() as i32);
    let mut nearest = f32::MAX;
    for dy in -1..=1 {
        for dx in -1..=1 {
            let (x, y) = (cx + dx, cy + dy);
            let h = hash(x, y);
            let pit = Vec2::new(x as f32 + (h & 0xffff) as f32 / 65536.0, y as f32 + (h >> 16) as f32 / 65536.0);
            nearest = nearest.min(q.distance_squared(pit));
        }
    }
    GRAIN_PIT_WEIGHT * nearest.sqrt() + octaves(noise, p, 1.0, &GRAIN_OCTAVES) / 1.6
}

/// A grid cell's random bits.
fn hash(x: i32, y: i32) -> u32 {
    let mut h = (x as u32).wrapping_mul(0x8da6_b343) ^ (y as u32).wrapping_mul(0xd816_3841) ^ GRAIN_SEED;
    h ^= h >> 13;
    h = h.wrapping_mul(0x5bd1_e995);
    h ^ (h >> 15)
}

#[cfg(test)]
mod tests {
    use super::*;

    fn square(at: Vec2, side: f32) -> Vec<Vec<Vec2>> {
        vec![vec![at, at + Vec2::new(side, 0.0), at + Vec2::new(side, side), at + Vec2::new(0.0, side)]]
    }

    /// The fill's alpha at a pixel of the page: 0 outside the image it's in.
    fn alpha(placed: &Placed, x: i64, y: i64) -> u8 {
        let (x, y) = (x - placed.at.0, y - placed.at.1);
        if x < 0 || y < 0 || x >= placed.image.width() as i64 || y >= placed.image.height() as i64 {
            return 0;
        }
        placed.image.get_pixel(x as u32, y as u32).0[3]
    }

    const GRID: Grid = Grid { origin: Vec2::ZERO, ratio: Vec2::ONE };

    #[test]
    fn a_crisp_fill_covers_its_shape() {
        let placed = raster(&square(Vec2::new(10.0, 10.0), 20.0), &Fill::default(), 0, (64, 64), GRID, |_| [0.0, 0.0, 0.0, 1.0]).unwrap();
        assert_eq!(alpha(&placed, 20, 20), 255);
        assert_eq!(alpha(&placed, 10, 20), 255, "the first column inside");
        assert_eq!(alpha(&placed, 9, 20), 0, "the column before it");
        assert_eq!(alpha(&placed, 30, 20), 0, "the column past it");
    }

    #[test]
    fn holes_wind_the_other_way() {
        let mut rings = square(Vec2::new(0.0, 0.0), 40.0);
        let mut hole = square(Vec2::new(10.0, 10.0), 20.0).remove(0);
        hole.reverse();
        rings.push(hole);
        let placed = raster(&rings, &Fill::default(), 0, (64, 64), GRID, |_| [0.0, 0.0, 0.0, 1.0]).unwrap();
        assert_eq!(alpha(&placed, 5, 5), 255);
        assert_eq!(alpha(&placed, 20, 20), 0);
    }

    #[test]
    fn a_soft_edge_fades_across_it() {
        let fill = Fill { soft: 8.0, ..Fill::default() };
        let placed = raster(&square(Vec2::new(10.0, 10.0), 40.0), &fill, 0, (64, 64), GRID, |_| [0.0, 0.0, 0.0, 1.0]).unwrap();
        let across: Vec<u8> = (4..18).map(|x| alpha(&placed, x, 30)).collect();
        assert!(across.windows(2).all(|w| w[0] <= w[1]), "rising into it: {:?}", across);
        assert!(alpha(&placed, 10, 30) > 100 && alpha(&placed, 10, 30) < 155, "half at the edge");
    }

    #[test]
    fn an_offset_moves_it_and_grain_bares_some() {
        let fill = Fill { offset: Vec2::new(5.0, 0.0), ..Fill::default() };
        let placed = raster(&square(Vec2::new(10.0, 10.0), 20.0), &fill, 0, (64, 64), GRID, |_| [0.0, 0.0, 0.0, 1.0]).unwrap();
        assert_eq!(alpha(&placed, 12, 20), 0);
        assert_eq!(alpha(&placed, 33, 20), 255);
        let bare = |grain: f32| {
            let fill = Fill { grain, ..Fill::default() };
            let placed = raster(&square(Vec2::new(0.0, 0.0), 60.0), &fill, 0, (64, 64), GRID, |_| [0.0, 0.0, 0.0, 1.0]).unwrap();
            placed.image.pixels().filter(|p| p.0[3] < 128).count() as f32 / (60.0 * 60.0)
        };
        let (some, more) = (bare(0.3), bare(0.7));
        assert!((0.15..0.45).contains(&some) && (0.55..0.85).contains(&more), "grain 0.3 bares {}, 0.7 bares {}", some, more);
    }
}
