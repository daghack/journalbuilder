//! Water damage (`new_water_damage`, `page.add(water)`): what water does to
//! a written page where it lay, worked on the page's pixels once its ink is
//! drawn, since that's where water works: the ink lifts and browns, spreads
//! into the paper in a hairy halo and runs downhill, what it carried dries
//! at the water's edge in a tide line (darker where there was ink to
//! carry), the water dried back in fainter lines inside it, and the paper
//! cockles, carrying the ink with it and catching the light.
//!
//! Everything is worked out in canvas units, so it looks the same at any
//! scale. The region's outline is roughened by noise of its own, so a plain
//! circle comes out as a stain.
//!
//! The GPU does the same in `gpu_damage/water.wgsl`: keep the two in step.

use noise::{NoiseFn, Perlin};
use parry2d::math::Vec2;
use rayon::prelude::*;
use crate::journal::compose::Placed;

/// One wet patch and how it marked the page.
#[derive(Clone, Debug)]
pub struct Water {
    /// The region, as closed polygons (nonzero), in canvas units.
    pub outlines: Vec<Vec<Vec2>>,
    pub seed: u32,
    /// How far the edge wanders from the outline, in units.
    pub edge: f32,
    /// Tide lines inside the rim, where the water dried back.
    pub rings: u32,
    /// About how far apart they are, in units.
    pub ring_gap: f32,
    /// How dark the water's own mark (rim, rings, the stain inside) is.
    pub stain: f32,
    /// How much of the ink lifts, 0 to 1.
    pub lift: f32,
    /// How far the ink spreads, in units.
    pub bleed: f32,
    /// How strong the spread ink's halo is.
    pub halo: f32,
    /// How much ink runs downhill, 0 to 1, and how far, in units.
    pub runs: f32,
    pub run_length: f32,
    /// How much the paper buckles.
    pub cockle: f32,
    /// The colour of what the water left, and of the ink once wet.
    pub tide: [f32; 3],
    pub wet_ink: [f32; 3],
    /// How far the ink goes toward that colour: 0 keeps its own.
    pub browning: f32,
}

impl Water {
    pub fn new(outlines: Vec<Vec<Vec2>>) -> Self {
        Water {
            outlines, seed: 0, edge: 14.0, rings: 2, ring_gap: 30.0, stain: 1.0, lift: 0.4, bleed: 1.6, halo: 0.6,
            runs: 0.4, run_length: 40.0, cockle: 1.0, tide: [0.60, 0.47, 0.32], wet_ink: [0.33, 0.22, 0.14], browning: 1.0,
        }
    }
}

pub(super) fn smoothstep(e0: f32, e1: f32, x: f32) -> f32 {
    let t = ((x - e0) / (e1 - e0)).clamp(0.0, 1.0);
    t * t * (3.0 - 2.0 * t)
}

/// The noise a patch is made from: layers by what they're for.
pub(super) struct Noise {
    layers: Vec<Perlin>,
}

/// How many layers of noise there are. (Past them they come round again.)
const LAYERS: usize = 16;

impl Noise {
    pub(super) fn new(seed: u32) -> Self {
        Noise { layers: Self::seeds(seed).map(Perlin::new).collect() }
    }
    /// Each layer's own seed.
    fn seeds(seed: u32) -> impl Iterator<Item = u32> {
        (0..LAYERS as u32).map(move |k| seed.wrapping_mul(7919).wrapping_add(k * 104_729))
    }
    /// The layers' permutation tables, 256 numbers each, for the GPU to make
    /// the same noise from.
    pub(super) fn tables(seed: u32) -> Vec<u32> {
        use noise::permutationtable::{NoiseHasher, PermutationTable};
        Self::seeds(seed).flat_map(|seed| {
            let table = PermutationTable::new(seed);
            (0..256isize).map(move |v| table.hash(&[v]) as u32)
        }).collect()
    }
    fn at(&self, layer: usize, x: f32, y: f32) -> f32 {
        self.layers[layer % LAYERS].get([x as f64, y as f64]) as f32
    }
    /// Fractal noise of `octaves`, about -1 to 1, at `p / size`.
    pub(super) fn fbm(&self, layer: usize, p: Vec2, size: f32, octaves: u32) -> f32 {
        let (mut sum, mut amp, mut freq, mut norm) = (0.0, 1.0, 1.0 / size, 0.0);
        for o in 0..octaves {
            sum += amp * self.at(layer, p.x * freq + o as f32 * 17.3, p.y * freq - o as f32 * 9.1);
            norm += amp;
            amp *= 0.55;
            freq *= 2.03;
        }
        sum / norm * 1.6
    }
}

/// Per-pixel maps of a patch over a grid of pixels.
struct Maps {
    x0: i64,
    y0: i64,
    w: usize,
    h: usize,
    /// How far inside the (roughened) edge, in units: below 0 is dry.
    level: Vec<f32>,
    /// The water's own mark, 0 to about 1: tide lines and the stain.
    mark: Vec<f32>,
    /// The rim alone, for where ink is carried to.
    rim: Vec<f32>,
    /// How far the ink is pushed by the cockling, in pixels.
    shift: Vec<[f32; 2]>,
    /// The light on the cockled paper: 1 for none.
    light: Vec<f32>,
}

impl Maps {
    fn index(&self, x: i64, y: i64) -> Option<usize> {
        let (cx, cy) = (x - self.x0, y - self.y0);
        (cx >= 0 && cy >= 0 && (cx as usize) < self.w && (cy as usize) < self.h).then(|| cy as usize * self.w + cx as usize)
    }
}

/// The squared distance transform of a 1D row (Felzenszwalb and
/// Huttenlocher).
fn edt_1d(f: &[f64], out: &mut [f64]) {
    let n = f.len();
    let mut v = vec![0usize; n];
    let mut z = vec![0.0f64; n + 1];
    let mut k = 0;
    z[0] = f64::NEG_INFINITY;
    z[1] = f64::INFINITY;
    for q in 1..n {
        let qf = q as f64;
        let mut s;
        loop {
            let p = v[k] as f64;
            s = ((f[q] + qf * qf) - (f[v[k]] + p * p)) / (2.0 * qf - 2.0 * p);
            if s <= z[k] {
                k -= 1;
                continue;
            }
            break;
        }
        k += 1;
        v[k] = q;
        z[k] = s;
        z[k + 1] = f64::INFINITY;
    }
    k = 0;
    for (q, o) in out.iter_mut().enumerate() {
        while z[k + 1] < q as f64 {
            k += 1;
        }
        let d = q as f64 - v[k] as f64;
        *o = d * d + f[v[k]];
    }
}

/// Distance, in pixels, from each pixel to the nearest pixel where `source`
/// is true.
pub(super) fn distance(source: &[bool], w: usize, h: usize) -> Vec<f32> {
    const FAR: f64 = 1e10;
    // Columns (stored transposed), then rows.
    let mut cols = vec![0.0f64; w * h];
    cols.par_chunks_mut(h).enumerate().for_each(|(x, col)| {
        let f: Vec<f64> = (0..h).map(|y| if source[y * w + x] { 0.0 } else { FAR }).collect();
        edt_1d(&f, col);
    });
    let mut rows = vec![0.0f32; w * h];
    rows.par_chunks_mut(w).enumerate().for_each(|(y, row)| {
        let f: Vec<f64> = (0..w).map(|x| cols[x * h + y]).collect();
        let mut squared = vec![0.0f64; w];
        edt_1d(&f, &mut squared);
        for (v, d) in row.iter_mut().zip(squared) { *v = d.sqrt() as f32; }
    });
    rows
}

/// Which pixels' centres are inside the outlines (nonzero winding, so an
/// outline traced twice over is still inside).
pub(super) fn rasterize(outlines: &[Vec<Vec2>], x0: i64, y0: i64, w: usize, h: usize, scale: f32) -> Vec<bool> {
    let mut inside = vec![false; w * h];
    inside.par_chunks_mut(w).enumerate().for_each(|(row, cells)| {
        for (from, to) in spans(outlines, x0, y0 + row as i64, w, scale) {
            cells[from..to].fill(true);
        }
    });
    inside
}

/// The pixels of row `y` whose centres are inside the outlines, of the `w`
/// from `x0`: from each stretch's first to one past its last.
pub(super) fn spans(outlines: &[Vec<Vec2>], x0: i64, y: i64, w: usize, scale: f32) -> Vec<(usize, usize)> {
    let y = (y as f32 + 0.5) / scale;
    let mut xs: Vec<(f32, i32)> = Vec::new();
    for poly in outlines {
        for i in 0..poly.len() {
            let (a, b) = (poly[i], poly[(i + 1) % poly.len()]);
            if (a.y <= y) != (b.y <= y) {
                xs.push((a.x + (y - a.y) / (b.y - a.y) * (b.x - a.x), if b.y > a.y { 1 } else { -1 }));
            }
        }
    }
    xs.sort_by(|a, b| a.0.partial_cmp(&b.0).unwrap());
    let mut winding = 0;
    let mut spans = Vec::new();
    for pair in xs.windows(2) {
        winding += pair[0].1;
        if winding != 0 {
            let from = ((pair[0].0 * scale - 0.5).ceil() as i64 - x0).max(0) as usize;
            let to = ((pair[1].0 * scale - 0.5).floor() as i64 - x0 + 1).clamp(0, w as i64) as usize;
            if from < to {
                spans.push((from, to));
            }
        }
    }
    spans
}

/// The profile of a tide line across it, `t` units inside its edge: sharp
/// outside, falling away inside.
fn tide_line(t: f32) -> f32 {
    let edge = smoothstep(-0.5, 0.4, t);
    let t = t.max(0.0);
    edge * (0.7 * (-t / 1.6).exp() + 0.3 * (-t / 9.0).exp())
}

impl Water {
    /// How far past its outline it's worked out.
    pub(super) fn margin(&self) -> f32 {
        self.edge * 2.5 + 30.0
    }

    /// The pixels it can mark, of those in `clip`: left, top, right and
    /// bottom. `None` if there aren't any.
    pub(super) fn extent(&self, scale: f32, clip: (i64, i64, i64, i64)) -> Option<(i64, i64, i64, i64)> {
        let (mut min, mut max) = (Vec2::splat(f32::MAX), Vec2::splat(f32::MIN));
        for p in self.outlines.iter().flatten() {
            min = min.min(*p);
            max = max.max(*p);
        }
        if min.x > max.x {
            return None;
        }
        let margin = self.margin();
        let x0 = (((min.x - margin) * scale).floor() as i64).max(clip.0);
        let y0 = (((min.y - margin) * scale).floor() as i64).max(clip.1);
        let x1 = (((max.x + margin) * scale).ceil() as i64).min(clip.2);
        let y1 = (((max.y + margin) * scale).ceil() as i64).min(clip.3);
        (x0 < x1 && y0 < y1).then_some((x0, y0, x1, y1))
    }

    /// How far in from the rim each of its rings is, the first out.
    pub(super) fn ring_gaps(&self) -> Vec<f32> {
        let noise = Noise::new(self.seed);
        (1..=self.rings).map(|k| {
            let jitter = 0.5 + 0.5 * noise.at(15, k as f32 * 3.7, 0.5);
            self.ring_gap * (k as f32 - 0.35 + 0.6 * jitter)
        }).collect()
    }
}

fn maps(water: &Water, scale: f32, clip: (i64, i64, i64, i64)) -> Option<Maps> {
    let margin = water.margin();
    let (x0, y0, x1, y1) = water.extent(scale, clip)?;
    let (w, h) = ((x1 - x0) as usize, (y1 - y0) as usize);
    let inside = rasterize(&water.outlines, x0, y0, w, h, scale);
    let outside: Vec<bool> = inside.iter().map(|i| !i).collect();
    let to_out = distance(&outside, w, h);
    let to_in = distance(&inside, w, h);
    let noise = Noise::new(water.seed);
    let rings: Vec<(f32, u32)> = water.ring_gaps().into_iter().zip(1..).collect();
    let n = w * h;
    let mut level = vec![0.0; n];
    let mut mark = vec![0.0; n];
    let mut rim = vec![0.0; n];
    let mut shift = vec![[0.0, 0.0]; n];
    let mut light = vec![1.0; n];
    level.par_chunks_mut(w).zip(mark.par_chunks_mut(w)).zip(rim.par_chunks_mut(w)).zip(shift.par_chunks_mut(w)).zip(light.par_chunks_mut(w))
        .enumerate().for_each(|(row, ((((level, mark), rim), shift), light))| {
        for col in 0..w {
            let i = row * w + col;
            let p = Vec2::new(((x0 + col as i64) as f32 + 0.5) / scale, ((y0 + row as i64) as f32 + 0.5) / scale);
            let sd = if inside[i] { to_out[i] - 0.5 } else { -(to_in[i] - 0.5) } / scale;
            if sd < -margin {
                level[col] = -margin;
                continue;
            }
            // The edge: lobes (warped noise), and the paper's grain.
            let warp = Vec2::new(noise.fbm(0, p, 160.0, 3), noise.fbm(1, p, 160.0, 3)) * 40.0;
            let lobes = noise.fbm(2, p + warp, 90.0, 5);
            let grain = noise.fbm(3, p, 3.0, 2);
            let s = sd + water.edge * lobes + 0.8 * grain;
            level[col] = s;
            // Along the tide line it's darker and lighter in patches.
            let patchy = 0.6 + 0.4 * noise.fbm(4, p, 30.0, 3).clamp(-1.0, 1.0);
            let line = tide_line(s) * patchy;
            rim[col] = line;
            let mut m = 0.75 * line;
            for &(gap, k) in &rings {
                let wander = water.edge * 0.9 * noise.fbm(4 + k as usize, p + warp * 0.5, 110.0, 4);
                let t = s - gap + wander + 0.6 * grain;
                // Each a little fainter, and broken in places.
                let broken = smoothstep(-0.6, 0.3, noise.fbm(8 + k as usize, p, 70.0, 3));
                m += 0.45 / (k as f32).sqrt() * tide_line(t) * broken * patchy;
                // Where it stood longer the paper's a shade darker.
                m += 0.04 * smoothstep(-2.0, 6.0, t);
            }
            // The stain inside: faint, mottled, a little darker toward the rim.
            let wet = smoothstep(-0.3, 0.3, s);
            let mottle = 0.5 + 0.5 * noise.fbm(13, p, 45.0, 4);
            m += wet * (0.04 + 0.05 * mottle + 0.06 * (-s.max(0.0) / 40.0).exp());
            mark[col] = m * water.stain;
            // Cockling: a height field over the wet paper, gone flat at the edge.
            let inner = smoothstep(-4.0, 40.0, s);
            let height = |q: Vec2| noise.fbm(14, q, 140.0, 2);
            let d = 12.0;
            let gx = height(p + Vec2::new(d, 0.0)) - height(p - Vec2::new(d, 0.0));
            let gy = height(p + Vec2::new(0.0, d)) - height(p - Vec2::new(0.0, d));
            let amount = water.cockle * inner;
            shift[col] = [gx * 2.5 * amount * scale, gy * 2.5 * amount * scale];
            // Lit from the top left.
            light[col] = 1.0 + 0.1 * amount * (-(gx + gy) * 0.7);
        }
    });
    Some(Maps { x0, y0, w, h, level, mark, rim, shift, light })
}

/// Premultiplied ink of the grid, from `ink`'s pixels (none off it).
fn premultiplied(ink: &Placed, m: &Maps) -> Vec<[f32; 4]> {
    let (iw, ih) = (ink.image.width() as i64, ink.image.height() as i64);
    (0..m.w * m.h).into_par_iter().map(|i| {
        let (x, y) = (m.x0 + (i % m.w) as i64 - ink.at.0, m.y0 + (i / m.w) as i64 - ink.at.1);
        if x < 0 || y < 0 || x >= iw || y >= ih {
            return [0.0; 4];
        }
        let px = ink.image.get_pixel(x as u32, y as u32).0.map(|v| v as f32 / 255.0);
        [px[0] * px[3], px[1] * px[3], px[2] * px[3], px[3]]
    }).collect()
}

/// A bilinear sample of `grid` at pixel position (x, y).
pub(super) fn sample(grid: &[[f32; 4]], w: usize, h: usize, x: f32, y: f32) -> [f32; 4] {
    let (x, y) = (x.clamp(0.0, (w as f32 - 1.001).max(0.0)), y.clamp(0.0, (h as f32 - 1.001).max(0.0)));
    let (ix, iy) = (x.floor() as usize, y.floor() as usize);
    let (fx, fy) = (x - ix as f32, y - iy as f32);
    let at = |cx: usize, cy: usize| grid[cy.min(h - 1) * w + cx.min(w - 1)];
    let (a, b, c, d) = (at(ix, iy), at(ix + 1, iy), at(ix, iy + 1), at(ix + 1, iy + 1));
    std::array::from_fn(|k| (a[k] * (1.0 - fx) + b[k] * fx) * (1.0 - fy) + (c[k] * (1.0 - fx) + d[k] * fx) * fy)
}

fn transpose(grid: &[[f32; 4]], w: usize, h: usize) -> Vec<[f32; 4]> {
    (0..w * h).into_par_iter().map(|i| grid[(i % h) * w + i / h]).collect()
}

/// Each row box-blurred `r` pixels either way.
fn box_rows(grid: &mut [[f32; 4]], w: usize, r: usize) {
    if r == 0 {
        return;
    }
    grid.par_chunks_mut(w).for_each(|row| {
        let src = row.to_vec();
        let mut sum = [0.0f32; 4];
        let width = (2 * r + 1) as f32;
        let at = |i: isize| src[i.clamp(0, w as isize - 1) as usize];
        for i in -(r as isize)..=(r as isize) {
            let v = at(i);
            for k in 0..4 { sum[k] += v[k]; }
        }
        for x in 0..w {
            row[x] = sum.map(|s| s / width);
            let (add, sub) = (at(x as isize + r as isize + 1), at(x as isize - r as isize));
            for k in 0..4 { sum[k] += add[k] - sub[k]; }
        }
    });
}

/// How far either way three boxes reach to blur about `sigma` pixels.
pub(super) fn box_radius(sigma: f32) -> usize {
    ((((12.0 * sigma * sigma / 3.0) + 1.0).sqrt() - 1.0) / 2.0).round().max(0.0) as usize
}

/// `grid` blurred about `sigma` pixels (three boxes each way).
pub(super) fn blur(grid: &[[f32; 4]], w: usize, h: usize, sigma: f32) -> Vec<[f32; 4]> {
    let r = box_radius(sigma);
    let mut out = grid.to_vec();
    for _ in 0..3 { box_rows(&mut out, w, r); }
    let mut t = transpose(&out, w, h);
    for _ in 0..3 { box_rows(&mut t, h, r); }
    transpose(&t, h, w)
}

/// How much of what's above it a pixel keeps, for ink to run `length`.
pub(super) fn kept(length: f32) -> f32 {
    (-1.0 / length.max(1.0)).exp()
}

/// Ink carried downhill: each pixel what's above it, fading over `length`
/// pixels.
pub(super) fn run_down(grid: &[[f32; 4]], w: usize, h: usize, length: f32) -> Vec<[f32; 4]> {
    let keep = kept(length);
    let mut t = transpose(grid, w, h);
    t.par_chunks_mut(h).for_each(|col| {
        let mut acc = [0.0f32; 4];
        for v in col.iter_mut() {
            for k in 0..4 { acc[k] = acc[k] * keep + v[k] * (1.0 - keep); }
            *v = acc;
        }
    });
    transpose(&t, h, w)
}

/// What the water did to the ink, on `ink` in place. With `stain_in_ink`
/// (no paper to stain), the water's own mark goes into the ink too.
fn wet_ink(ink: &mut Placed, water: &Water, m: &Maps, scale: f32, stain_in_ink: bool) {
    let (w, h) = (m.w, m.h);
    let original = premultiplied(ink, m);
    // Moved by the cockling.
    let moved: Vec<[f32; 4]> = (0..w * h).into_par_iter().map(|i| {
        let [dx, dy] = m.shift[i];
        if dx == 0.0 && dy == 0.0 { original[i] } else { sample(&original, w, h, (i % w) as f32 - dx, (i / w) as f32 - dy) }
    }).collect();
    let near = blur(&moved, w, h, water.bleed * scale);
    let far = blur(&moved, w, h, water.bleed * 4.0 * scale);
    let carried = blur(&moved, w, h, 18.0 * scale);
    let runs = run_down(&near, w, h, water.run_length * scale);
    let noise = Noise::new(water.seed ^ 0x5eed);
    let brown = water.wet_ink;
    let browning = water.browning.min(1.0);
    let tide = water.tide;
    let out: Vec<[f32; 4]> = (0..w * h).into_par_iter().map(|i| {
        let s = m.level[i];
        if s < -2.0 {
            let mut o = original[i];
            if stain_in_ink { o = under(o, stain_colour(tide, m.mark[i])); }
            return o;
        }
        let p = Vec2::new(((m.x0 + (i % w) as i64) as f32 + 0.5) / scale, ((m.y0 + (i / w) as i64) as f32 + 0.5) / scale);
        let wet = smoothstep(-0.3, 0.3, s);
        let soaked = wet * smoothstep(-2.0, 25.0, s).max(0.35);
        let mottle = 0.5 + 0.5 * noise.fbm(0, p, 35.0, 4);
        // Lifted: thinned, softened.
        let soft = 0.45 * soaked;
        let thin = 1.0 - water.lift * soaked * (0.55 + 0.6 * mottle).min(1.0);
        let mut o: [f32; 4] = std::array::from_fn(|k| (moved[i][k] * (1.0 - soft) + near[i][k] * soft) * thin);
        // The halo, hairy along the paper's fibres.
        let angle = noise.at(1, p.x / 200.0, p.y / 200.0) * 3.0;
        let (c, sn) = (angle.cos(), angle.sin());
        let fibre = noise.fbm(2, Vec2::new((p.x * c + p.y * sn) / 1.2, (-p.x * sn + p.y * c) / 9.0), 1.0, 2);
        let hair = (0.55 + 0.9 * fibre).clamp(0.0, 1.6);
        let halo = water.halo * wet * hair;
        o = under(o, far[i].map(|v| v * halo));
        // Runs: in streaks, here and there.
        let streak = smoothstep(0.1, 0.7, noise.fbm(3, Vec2::new(p.x / 5.0, p.y / 90.0), 1.0, 2))
            * smoothstep(-0.2, 0.5, noise.fbm(4, p, 150.0, 2));
        o = under(o, runs[i].map(|v| v * water.runs * 1.6 * streak * wet));
        // Browned, as iron gall goes.
        let b = 0.55 * soaked * browning;
        for k in 0..3 { o[k] = o[k] * (1.0 - b) + brown[k] * o[3] * b; }
        // What it carried, dried at the rim.
        let carry = (m.rim[i] * carried[i][3] * 2.2).min(0.5);
        let own = if carried[i][3] > 0.0 { carried[i].map(|v| v / carried[i][3]) } else { [0.0; 4] };
        let dried = |k: usize| (own[k] * (1.0 - browning) + brown[k] * browning) * carry;
        o = under(o, [dried(0), dried(1), dried(2), carry]);
        if stain_in_ink { o = under(o, stain_colour(tide, m.mark[i])); }
        o
    }).collect();
    // Back into the ink, where it has pixels.
    let (iw, ih) = (ink.image.width() as i64, ink.image.height() as i64);
    for (i, o) in out.iter().enumerate() {
        let (x, y) = (m.x0 + (i % w) as i64 - ink.at.0, m.y0 + (i / w) as i64 - ink.at.1);
        if x < 0 || y < 0 || x >= iw || y >= ih {
            continue;
        }
        let a = o[3].clamp(0.0, 1.0);
        let px = if a > 0.0 { [o[0] / a, o[1] / a, o[2] / a, a] } else { [0.0; 4] };
        ink.image.put_pixel(x as u32, y as u32, image::Rgba(px.map(|v| (v.clamp(0.0, 1.0) * 255.0).round() as u8)));
    }
}

/// The water's mark as premultiplied ink, for pages with no paper.
fn stain_colour(tide: [f32; 3], mark: f32) -> [f32; 4] {
    let a = (mark * 0.55).clamp(0.0, 0.8);
    [tide[0] * 0.8 * a, tide[1] * 0.8 * a, tide[2] * 0.8 * a, a]
}

/// `bottom` with `top` laid under it (premultiplied).
pub(super) fn under(top: [f32; 4], bottom: [f32; 4]) -> [f32; 4] {
    let k = 1.0 - top[3].clamp(0.0, 1.0);
    std::array::from_fn(|i| top[i] + bottom[i] * k)
}

/// The water's mark on paper, in place: darkened toward its colour.
fn stain_paper(paper: &mut Placed, water: &Water, m: &Maps) {
    let width = paper.image.width() as usize;
    let at = paper.at;
    paper.image.par_chunks_mut(width * 4).enumerate().for_each(|(row, pixels)| {
        for (col, px) in pixels.chunks_mut(4).enumerate() {
            let Some(i) = m.index(at.0 + col as i64, at.1 + row as i64) else { continue };
            let s = m.mark[i].min(1.2);
            for k in 0..3 {
                let v = px[k] as f32 / 255.0;
                // Multiplied toward the tide's colour, and a little toward its hue.
                let to = v * (1.0 - s * (1.0 - water.tide[k] / 0.75).clamp(0.0, 1.0));
                px[k] = (to.clamp(0.0, 1.0) * 255.0).round() as u8;
            }
        }
    });
}

/// A page's water, worked out over the pixels that matter (`extent`:
/// left, top, right, bottom on the page's pixel grid), to be worked on its
/// ink and paper.
pub struct Wetted {
    patches: Vec<(Water, Maps)>,
    scale: f32,
}

impl Wetted {
    pub fn new(waters: &[Water], scale: f32, extent: (i64, i64, i64, i64)) -> Self {
        Wetted { patches: waters.iter().filter_map(|w| maps(w, scale, extent).map(|m| (w.clone(), m))).collect(), scale }
    }
    /// Over the pixels of `image`.
    pub fn over(waters: &[Water], scale: f32, image: &Placed) -> Self {
        let (w, h) = (image.image.width() as i64, image.image.height() as i64);
        Self::new(waters, scale, (image.at.0, image.at.1, image.at.0 + w, image.at.1 + h))
    }
    /// The ink as the water left it; with `stain`, the water's own mark
    /// goes into it too, under the ink (for ink with no paper under it).
    pub fn ink(&self, ink: &mut Placed, stain: bool) {
        for (water, m) in &self.patches {
            wet_ink(ink, water, m, self.scale, stain);
        }
    }
    /// The water's own mark on the paper.
    pub fn paper(&self, paper: &mut Placed) {
        for (water, m) in &self.patches {
            stain_paper(paper, water, m);
        }
    }
    /// How the cockled paper catches the light at a pixel of the page: 1
    /// for flat.
    pub fn light_at(&self, x: i64, y: i64) -> f32 {
        self.patches.iter().filter_map(|(_, m)| m.index(x, y).map(|i| m.light[i])).product()
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use image::{Rgba, RgbaImage};

    fn square(x0: f32, y0: f32, x1: f32, y1: f32) -> Vec<Vec2> {
        vec![Vec2::new(x0, y0), Vec2::new(x1, y0), Vec2::new(x1, y1), Vec2::new(x0, y1)]
    }

    #[test]
    fn distances_are_euclidean() {
        let (w, h) = (9, 7);
        let mut source = vec![false; w * h];
        source[3 * w + 4] = true;
        let d = distance(&source, w, h);
        for y in 0..h {
            for x in 0..w {
                let want = (((x as f32) - 4.0).powi(2) + ((y as f32) - 3.0).powi(2)).sqrt();
                assert!((d[y * w + x] - want).abs() < 1e-4, "({}, {}): {} not {}", x, y, d[y * w + x], want);
            }
        }
    }

    #[test]
    fn an_outline_traced_twice_is_still_inside() {
        let once = square(2.0, 2.0, 8.0, 8.0);
        let twice: Vec<Vec2> = once.iter().chain(once.iter()).copied().collect();
        let a = rasterize(&[once], 0, 0, 10, 10, 1.0);
        let b = rasterize(&[twice], 0, 0, 10, 10, 1.0);
        assert_eq!(a, b);
        assert!(a[5 * 10 + 5] && !a[0]);
    }

    #[test]
    fn ink_lifts_in_the_water_and_is_left_alone_far_from_it() {
        let mut ink = Placed { image: RgbaImage::from_pixel(400, 200, Rgba([20, 20, 20, 255])), at: (0, 0) };
        let mut water = Water::new(vec![square(20.0, 20.0, 180.0, 180.0)]);
        water.runs = 0.0;
        water.cockle = 0.0;
        Wetted::over(&[water], 1.0, &ink).ink(&mut ink, false);
        let inside = ink.image.get_pixel(100, 100).0[3];
        let outside = *ink.image.get_pixel(380, 100);
        assert!(inside < 230, "ink in the water should lift, alpha {}", inside);
        assert_eq!(outside, Rgba([20, 20, 20, 255]));
    }

    #[test]
    fn ink_keeps_its_own_colour_without_browning() {
        // Soaked all over, but for its rim: blue ink, in stripes for it to
        // spread between.
        let striped = RgbaImage::from_fn(300, 200, |x, _| if x / 10 % 2 == 0 { Rgba([20, 40, 200, 255]) } else { Rgba([0, 0, 0, 0]) });
        let reddest = |browning: f32| {
            let mut ink = Placed { image: striped.clone(), at: (0, 0) };
            let mut water = Water::new(vec![square(20.0, 20.0, 180.0, 180.0)]);
            water.browning = browning;
            Wetted::over(&[water], 1.0, &ink).ink(&mut ink, false);
            // Where there's enough ink for its colour to be more than rounding.
            ink.image.pixels().filter(|p| p.0[3] > 60).map(|p| p.0[0]).max().unwrap()
        };
        assert!(reddest(1.0) > 40, "wet ink should brown, reddest {}", reddest(1.0));
        assert!(reddest(0.0) <= 24, "it should stay blue, reddest {}", reddest(0.0));
    }

    #[test]
    fn the_stain_marks_paper_under_the_water_only() {
        let water = Water::new(vec![square(50.0, 50.0, 150.0, 150.0)]);
        let mut paper = Placed { image: RgbaImage::from_pixel(400, 200, Rgba([230, 220, 200, 255])), at: (0, 0) };
        let wet = Wetted::over(&[water], 1.0, &paper);
        wet.paper(&mut paper);
        // The rim, a little inside the outline's edge, wherever the noise puts it.
        let darkest = (40..160).map(|y| paper.image.get_pixel(100, y).0[0]).min().unwrap();
        assert!(darkest < 215, "the tide line should darken the paper, got {}", darkest);
        assert_eq!(*paper.image.get_pixel(380, 100), Rgba([230, 220, 200, 255]));
    }
}
