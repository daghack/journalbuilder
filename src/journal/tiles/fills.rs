//! Fills in tiles: what `fill::raster` works out on the CPU, on the GPU
//! (`fills.wgsl`).
//!
//! The CPU says which of a tile's pixels are inside a fill's shape, just as
//! it does there, and which of the shape's edges could be the nearest to any
//! of them. The GPU finds how far each pixel is from those, and so how much
//! of the fill's there, and what its colour and its texture are.

use noise::permutationtable::{NoiseHasher, PermutationTable};
use parry2d::math::Vec2;

use super::TILE;
use crate::journal::canvas::{ColoredStroke, StrokeColor};
use crate::journal::darkly::{self, View};
use crate::journal::fill::{self, to_segment, Fill, Shape, Texture};
use crate::journal::gradient::GradientKind;

/// How many bytes a fill's uniforms take. What it needs more room for, its
/// gradient's stops and its noises' tables, goes after them, in as many more
/// of the same size as it takes.
pub const UNIFORMS: usize = 128;

/// And each of a tile's records: first which pixels are inside, a row of
/// them to a word, and then an edge each.
pub const RECORD: usize = 16;

/// How many of its records say which of a tile's pixels are inside.
const INSIDE: usize = TILE as usize / 4;

/// How far a tile's pixels are from its middle, at most.
const HALF: f32 = (TILE - 1) as f32 * 0.5 * std::f32::consts::SQRT_2;

/// What draws them.
pub const SHADER: &str = concat!(include_str!("../gpu_colour.wgsl"), include_str!("passes.wgsl"), include_str!("../noise.wgsl"), include_str!("fills.wgsl"));

/// Whether this can draw a fill: any but those coloured by a picture.
pub fn takes(stroke: &ColoredStroke) -> bool {
    !matches!(stroke.style.color, StrokeColor::Image(_))
}

/// A noise's table, four numbers to a word.
fn table(seed: u32) -> impl Iterator<Item = u32> {
    let table = PermutationTable::new(seed);
    (0..64).map(move |word| (0..4).fold(0, |four, i| four | (table.hash(&[word * 4 + i]) as u32) << (8 * i)))
}

/// What every fill's grain is made from, the same for all: the paper's
/// noise's table, and how high it is across a stretch of it.
pub fn paper() -> Vec<u32> {
    table(fill::GRAIN_SEED).chain(fill::grain_spread().iter().map(|height| height.to_bits())).collect()
}

/// A fill ready to draw.
pub struct Laid {
    shape: Shape,
    pub uniforms: Vec<u8>,
}

impl Laid {
    /// `stroke`, laid as `fill` says. `None` if none of it falls in a render
    /// of `size` pixels.
    pub fn new(stroke: &ColoredStroke, fill: &Fill, seed: u32, size: (u32, u32), view: &View) -> Option<Laid> {
        let grid = view.grid();
        let (rings, top, bottom) = darkly::fill_rings(stroke, grid);
        let shape = Shape::new(&rings, fill, size, grid)?;

        // Its colour's gradient, if it has one: how far through it a point
        // is, is how far across it's moved to by `to`, or how far from the
        // corner.
        let gradient = stroke.style.color.gradient();
        let (mut to, mut round, mut shift, mut colour) = ([0.0; 6], false, [0.0; 3], [0.0; 4]);
        if let Some(gradient) = gradient {
            let back = gradient.transform.inverse().map_or([1.0, 0.0, 0.0, 1.0, 0.0, 0.0], |back| back.0);
            let after = |across: Vec2, down: Vec2, at: Vec2| {
                let [a, b, c, d, e, f] = back;
                let to = |x: f32, y: f32| across * x + down * y;
                let (x, y, o) = (to(a, b), to(c, d), to(e, f) + at);
                [x.x, x.y, y.x, y.y, o.x, o.y]
            };
            to = match gradient.kind {
                GradientKind::Along | GradientKind::Vertical if bottom > top => [0.0, 0.0, 1.0 / (bottom - top), 0.0, -top / (bottom - top), 0.0],
                GradientKind::Along | GradientKind::Vertical => [0.0, 0.0, 0.0, 0.0, 0.5, 0.0],
                GradientKind::Linear { from, to } => {
                    let d = (to - from) / (to - from).length_squared().max(1e-12);
                    after(Vec2::new(d.x, 0.0), Vec2::new(d.y, 0.0), Vec2::new(-from.dot(d), 0.0))
                }
                GradientKind::Radial { center, radius } => {
                    round = true;
                    let k = 1.0 / radius.max(1e-6);
                    after(Vec2::new(k, 0.0), Vec2::new(0.0, k), -center * k)
                }
            };
            shift = stroke.style.color_jitter.map_or(shift, |jitter| jitter.shift(0));
        } else {
            colour = stroke.style.fill_colour_at(Vec2::ZERO, top, bottom);
        }

        // (What a fill has no use for is left out, so that one after another
        // laid the same way share their uniforms.)
        let textured = fill.texture != Texture::Flat;
        let texture = match fill.texture {
            Texture::Flat => 0,
            Texture::Leaf => 1,
            Texture::Wash => 2,
        };
        let stops = gradient.map_or(&[][..], |gradient| &gradient.stops);
        let numbers = |numbers: [f32; 4]| numbers.map(f32::to_bits);
        let mut words: Vec<u32> = [
            numbers([grid.origin.x, grid.origin.y, grid.ratio.x, grid.ratio.y]),
            numbers([fill.offset.x, fill.offset.y, shape.scale, shape.band]),
            numbers([shape.soft, shape.ragged, fill.ragged, fill.grain.clamp(0.0, 1.0)]),
            [fill.wear.clamp(0.0, 1.0).to_bits(), texture, if textured { seed } else { 0 }, stops.len() as u32],
            numbers([to[0], to[1], to[2], to[3]]),
            [to[4].to_bits(), to[5].to_bits(), round as u32, 0],
            numbers([shift[0], shift[1], shift[2], 0.0]),
            numbers(colour),
        ].concat();
        for (at, rgba) in stops {
            words.extend(numbers([*at, 0.0, 0.0, 0.0]));
            words.extend(numbers(*rgba));
        }
        if fill.ragged > 0.0 {
            words.extend(table(seed));
        }
        if textured {
            words.extend(fill::TEXTURE_SEEDS.into_iter().flat_map(|own| table(seed ^ own)));
        }
        words.resize(words.len().next_multiple_of(UNIFORMS / 4), 0);
        Some(Laid { shape, uniforms: bytemuck::cast_slice(&words).to_vec() })
    }

    /// The tiles it's on, `each` called with the column and row of one after
    /// another, and its records: none, if all of it's inside, and too far
    /// from any edge for that to matter.
    pub fn tiles(&self, mut each: impl FnMut(u32, u32, &[[u32; 4]])) {
        let Shape { edges, soft, ragged, band, from, to, .. } = &self.shape;
        let side = TILE as i64;
        let first = [from.0 / side, from.1 / side];
        let [columns, rows] = [(to.0 - 1) / side + 1 - first[0], (to.1 - 1) / side + 1 - first[1]].map(|n| n as usize);
        let corner = first.map(|i| i * side);

        // The edges near enough each tile to matter to it, and how far each
        // is from its middle.
        let mut near: Vec<Vec<(u32, f32)>> = vec![Vec::new(); columns * rows];
        let far = band + HALF;
        let middle = |x: usize, y: usize| Vec2::new((corner[0] + x as i64 * side) as f32, (corner[1] + y as i64 * side) as f32) + Vec2::splat(TILE as f32 * 0.5);
        // The tiles whose middles are from `lo` to `hi`, along one side.
        let span = |lo: f32, hi: f32, corner: i64, count: usize| {
            let at = |v: f32| (v - corner as f32) / TILE as f32 - 0.5;
            at(lo).ceil().max(0.0) as usize..((at(hi).floor() + 1.0).max(0.0) as usize).min(count)
        };
        for (i, (a, b)) in edges.iter().enumerate() {
            let (lo, hi) = (a.min(*b), a.max(*b));
            for y in span(lo.y - far, hi.y + far, corner[1], rows) {
                for x in span(lo.x - far, hi.x + far, corner[0], columns) {
                    let away = to_segment(middle(x, y), *a, *b);
                    if away < far {
                        near[y * columns + x].push((i as u32, away));
                    }
                }
            }
        }

        // How far out from its edge it's laid.
        let out = soft * 0.5 + ragged + 0.5;
        let crossed = self.shape.rows(corner[1], corner[1] + rows as i64 * side);
        let width = (columns * TILE as usize) as i32;
        let mut crossings: Vec<(i32, i32)> = Vec::new();
        let mut inside = vec![[0u32; TILE as usize]; columns];
        let mut records: Vec<[u32; 4]> = Vec::new();
        for (y, near) in near.chunks_exact(columns).enumerate() {
            inside.fill([0; TILE as usize]);
            for (row, crossed) in crossed[y * TILE as usize..][..TILE as usize].iter().enumerate() {
                // The first pixel whose middle is past each of the edges the
                // row crosses, and which way that goes.
                crossings.clear();
                crossings.extend(crossed.iter().map(|&edge| {
                    let (x, way) = self.shape.crossing(corner[1] + (y as i64 * side) + row as i64, edge);
                    let whole = x.floor();
                    ((whole as i64 + (x >= whole + 0.5) as i64 - corner[0]).clamp(0, width as i64) as i32, way)
                }));
                crossings.sort_unstable_by_key(|(x, _)| *x);
                let (mut winding, mut start) = (0, 0);
                for &(x, way) in &crossings {
                    if winding == 0 {
                        start = x;
                    }
                    winding += way;
                    if winding == 0 && x > start {
                        let side = TILE as i32;
                        for column in start / side..=(x - 1) / side {
                            let (lo, hi) = ((start - column * side).max(0), (x - column * side).min(side));
                            inside[column as usize][row] |= ((1 << (hi - lo)) - 1) << lo;
                        }
                    }
                }
            }
            for (x, (near, inside)) in near.iter().zip(&inside).enumerate() {
                let nearest = near.iter().fold(f32::MAX, |nearest, (_, away)| nearest.min(*away));
                records.clear();
                if inside.iter().all(|row| *row == 0) && nearest >= out + HALF {
                    continue;
                }
                if !near.is_empty() || inside.iter().any(|row| *row != (1 << TILE) - 1) {
                    records.extend(inside.chunks_exact(4).map(|rows| [rows[0], rows[1], rows[2], rows[3]]));
                    // None farther off than this from the middle can be the
                    // nearest to any pixel.
                    records.extend(near.iter().filter(|(_, away)| *away <= nearest + 2.0 * HALF).map(|(edge, _)| {
                        let (a, b) = edges[*edge as usize];
                        [a.x, a.y, b.x, b.y].map(f32::to_bits)
                    }));
                }
                each((first[0] + x as i64) as u32, (first[1] + y as i64) as u32, &records);
            }
        }
    }
}

const _: () = assert!(INSIDE == 6, "as `fills.wgsl` has it");
