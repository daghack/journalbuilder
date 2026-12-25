//! Gradients: strokes whose colour changes along them, or across the page.

use image::RgbaImage;
use parry2d::math::Vec2;
use rayon::prelude::*;
use std::collections::HashMap;

use crate::journal::affine::Affine;
use crate::journal::canvas::color_jitter::{shifted, Shift};

/// A run of colours, and how it's laid over strokes.
#[derive(Clone, Debug, PartialEq)]
pub struct Gradient {
    /// Where each colour is, from 0 to 1 in order, as sRGB RGBA in 0-1.
    pub stops: Vec<(f32, [f32; 4])>,
    pub kind: GradientKind,
    /// How a gradient across the canvas has been moved since it was laid
    /// (from where `kind` places it to where it is), as the visual editor
    /// moves it with the strokes it colours. Gradients over each stroke
    /// follow their strokes anyway.
    pub transform: Affine,
}

#[derive(Clone, Copy, Debug, PartialEq)]
pub enum GradientKind {
    /// Along each stroke (each subpath of a path), from its start to its
    /// end.
    Along,
    /// Down each path (each glyph, for text), from its top to its bottom.
    Vertical,
    /// Across the canvas from `from` to `to`, the same all along lines at
    /// right angles to it; before `from` and past `to`, the end colours.
    Linear { from: Vec2, to: Vec2 },
    /// Out from `center` to `radius`, and the last colour beyond.
    Radial { center: Vec2, radius: f32 },
}

impl Gradient {
    /// The colour `t` of the way through, from 0 to 1.
    pub fn at(&self, t: f32) -> [f32; 4] {
        let t = if t.is_finite() { t.clamp(0.0, 1.0) } else { 0.0 };
        let stops = &self.stops;
        let next = stops.iter().position(|(at, _)| *at >= t).unwrap_or(stops.len() - 1);
        if next == 0 {
            return stops[0].1;
        }
        let ((a, ca), (b, cb)) = (stops[next - 1], stops[next]);
        let k = if b > a { (t - a) / (b - a) } else { 1.0 };
        std::array::from_fn(|i| ca[i] + (cb[i] - ca[i]) * k)
    }

    /// Whether it's laid over each stroke on its own (along it, or down
    /// it) rather than across the canvas.
    pub fn per_stroke(&self) -> bool {
        matches!(self.kind, GradientKind::Along | GradientKind::Vertical)
    }

    /// How far through the gradient a point is, for gradients laid across
    /// the canvas; `None` for gradients laid over each stroke.
    pub fn t_at(&self, p: Vec2) -> Option<f32> {
        let p = match self.transform.is_identity() {
            true => p,
            false => self.transform.inverse().map_or(p, |back| back.apply(p)),
        };
        match self.kind {
            GradientKind::Along | GradientKind::Vertical => None,
            GradientKind::Linear { from, to } => {
                let d = to - from;
                Some((p - from).dot(d) / d.length_squared().max(1e-12))
            }
            GradientKind::Radial { center, radius } => Some(p.distance(center) / radius.max(1e-6)),
        }
    }

    /// The colour at a point, for gradients laid across the canvas.
    pub fn at_point(&self, p: Vec2) -> Option<[f32; 4]> {
        self.t_at(p).map(|t| self.at(t))
    }

    /// The first colour: where an along gradient starts.
    pub fn first(&self) -> [f32; 4] {
        self.stops[0].1
    }

    /// The gradient moved by `m` as well, as the strokes it colours are.
    pub fn moved(&self, m: &Affine) -> Gradient {
        let transform = if self.per_stroke() { self.transform } else { self.transform.then(m) };
        Gradient { transform, ..self.clone() }
    }
}

/// Points along strokes, each with how far through the gradient it is (0
/// to 1: along its stroke, or down it) and how its stroke's colour is
/// jittered, for finding both for any nearby pixel.
pub struct Along {
    cell: f32,
    rings: i32,
    cells: HashMap<(i32, i32), Vec<(Vec2, f32, Shift)>>,
}

/// The size of the cells to sort points into, on strokes about `reach`
/// across, to find the nearest to a pixel, and how many rings of them to
/// look in, counting the pixel's own: small ones, so there are few points to
/// look at, but not many more than there are points.
fn grid(points: &[(Vec2, f32, Shift)], reach: f32) -> (f32, i32) {
    let most = reach.max(4.0);
    let (least, last) = points.iter().fold((Vec2::MAX, Vec2::MIN), |(a, b), (p, ..)| (a.min(*p), b.max(*p)));
    let area = if points.is_empty() { 0.0 } else { (last.x - least.x) * (last.y - least.y) };
    let cell = (area / (4 * points.len().max(1)) as f32).sqrt().max(reach / 6.0).max(4.0).min(most);
    (cell, (6.0 * most / cell).ceil() as i32)
}

impl Along {
    /// For points about `spacing` apart, on strokes about `reach` across.
    pub fn new(points: Vec<(Vec2, f32, Shift)>, reach: f32) -> Self {
        let (cell, rings) = grid(&points, reach);
        let mut cells: HashMap<(i32, i32), Vec<(Vec2, f32, Shift)>> = HashMap::new();
        for (p, t, shift) in points {
            cells.entry(Self::key(p, cell)).or_default().push((p, t, shift));
        }
        Along { cell, rings, cells }
    }

    fn key(p: Vec2, cell: f32) -> (i32, i32) {
        ((p.x / cell).floor() as i32, (p.y / cell).floor() as i32)
    }

    /// How far along its stroke the nearest point to `p` is, and its
    /// stroke's jitter; 0 and none if there are none nearby (within a few
    /// cells).
    pub fn near(&self, p: Vec2) -> (f32, Shift) {
        let (cx, cy) = Self::key(p, self.cell);
        let mut best: Option<(f32, f32, Shift)> = None;
        // Rings of cells outwards, until nothing in the next ring could be
        // nearer than what's been found.
        for ring in 0..self.rings {
            if let Some((distance, _, _)) = best
                && distance < (ring as f32 - 1.0) * self.cell {
                break;
            }
            for dx in -ring..=ring {
                for dy in -ring..=ring {
                    if dx.abs() != ring && dy.abs() != ring {
                        continue;
                    }
                    for &(q, t, shift) in self.cells.get(&(cx + dx, cy + dy)).into_iter().flatten() {
                        let d = q.distance(p);
                        if best.is_none_or(|(bd, _, _)| d < bd) {
                            best = Some((d, t, shift));
                        }
                    }
                }
            }
        }
        best.map_or((0.0, [0.0; 3]), |(_, t, shift)| (t, shift))
    }
}

/// An `Along` laid out for searching on the GPU as `near` does: its cell
/// size and rings, its first row of cells and how many, then for each row
/// its first cell, how many cells, and where in `cells` their entries begin,
/// and those entries, where each cell's points start (and one more a row,
/// where the last cell's end). A row's cells run from its first point's to
/// its last's, so one long stroke doesn't take a whole page of them. Then
/// the points, each cell's in the order `near` meets them, eight numbers
/// each: x, y, 0, 0, then the colour of a pixel it's nearest, or for a
/// gradient across the canvas, which only its place can say, the shift and
/// 0.
pub struct PackedAlong {
    pub cell: f32,
    pub rings: i32,
    pub first_row: i32,
    pub rows: u32,
    pub cells: Vec<u32>,
    pub points: Vec<f32>,
}

impl PackedAlong {
    /// As `Along::new`, for strokes coloured by `gradient`.
    pub fn new(points: &[(Vec2, f32, Shift)], reach: f32, gradient: &Gradient) -> Self {
        let (cell, rings) = grid(points, reach);
        let keys: Vec<(i32, i32)> = points.iter().map(|(p, _, _)| Along::key(*p, cell)).collect();
        let Some((first_row, last_row)) = keys.iter().map(|(_, y)| (*y, *y)).reduce(|a, b| (a.0.min(b.0), a.1.max(b.1))) else {
            return PackedAlong { cell, rings, first_row: 0, rows: 0, cells: Vec::new(), points: Vec::new() };
        };
        let rows = (last_row - first_row + 1) as usize;
        let mut spans = vec![(i32::MAX, i32::MIN); rows];
        for (x, y) in &keys {
            let span = &mut spans[(y - first_row) as usize];
            *span = (span.0.min(*x), span.1.max(*x));
        }
        let mut cells = Vec::with_capacity(rows * 3);
        let mut next = rows as u32 * 3;
        for (first, last) in spans {
            let (first, across) = if last < first { (0, 0) } else { (first, (last - first + 1) as u32) };
            cells.extend([first as u32, across, next]);
            next += across + 1;
        }
        // How many points each cell has, then where they start.
        cells.resize(next as usize, 0);
        let entry = |cells: &[u32], (x, y): (i32, i32)| {
            let row = (y - first_row) as usize * 3;
            cells[row + 2] as usize + (x - cells[row] as i32) as usize
        };
        for key in &keys {
            let at = entry(&cells, *key);
            cells[at] += 1;
        }
        let mut start = 0;
        for count in &mut cells[rows * 3..] {
            start += std::mem::replace(count, start);
        }
        let mut packed = vec![0.0; points.len() * 8];
        let mut placed = cells.clone();
        let along = gradient.per_stroke();
        for (key, (p, t, shift)) in keys.iter().zip(points) {
            let at = &mut placed[entry(&cells, *key)];
            let [a, b, c, d] = if along { shifted(gradient.at(*t), *shift) } else { [shift[0], shift[1], shift[2], 0.0] };
            packed[*at as usize * 8..][..8].copy_from_slice(&[p.x, p.y, 0.0, 0.0, a, b, c, d]);
            *at += 1;
        }
        PackedAlong { cell, rings, first_row, rows: rows as u32, cells, points: packed }
    }
}

/// Colour a render of strokes drawn in white with `gradient`, in place:
/// each pixel takes the gradient's colour where it is, times its own (so a
/// brush's shading stays), with the gradient's alpha on top of its own.
/// `to_canvas` turns a pixel's centre into canvas units, for gradients
/// across the canvas; `along` gives how far through the gradient a pixel
/// is, for gradients laid over each stroke, and how the nearest stroke's
/// colour is jittered, for any gradient.
pub fn colorize(image: &mut RgbaImage, gradient: &Gradient, to_canvas: impl Fn(f32, f32) -> Vec2 + Sync, along: Option<&Along>) {
    let width = image.width() as usize;
    image.par_chunks_mut(width * 4).enumerate().for_each(|(y, row)| {
        for x in 0..width {
            let px = &mut row[x * 4..x * 4 + 4];
            if px[3] == 0 {
                continue;
            }
            let centre = (x as f32 + 0.5, y as f32 + 0.5);
            let (t, shift) = along.map_or((0.0, [0.0; 3]), |a| a.near(Vec2::new(centre.0, centre.1)));
            let colour = shifted(match gradient.kind {
                GradientKind::Along | GradientKind::Vertical => gradient.at(t),
                _ => gradient.at_point(to_canvas(centre.0, centre.1)).expect("a gradient across the canvas"),
            }, shift);
            for (c, g) in px[..3].iter_mut().zip(colour) {
                *c = (*c as f32 * g).round().clamp(0.0, 255.0) as u8;
            }
            px[3] = (px[3] as f32 * colour[3]).round() as u8;
        }
    });
}

#[cfg(test)]
mod tests {
    use super::*;

    fn red_to_blue(kind: GradientKind) -> Gradient {
        Gradient { stops: vec![(0.0, [1.0, 0.0, 0.0, 1.0]), (1.0, [0.0, 0.0, 1.0, 0.5])], kind, transform: Default::default() }
    }

    #[test]
    fn colours_blend_between_stops() {
        let g = Gradient { stops: vec![(0.0, [1.0, 0.0, 0.0, 1.0]), (0.25, [0.0, 1.0, 0.0, 1.0]), (1.0, [0.0, 0.0, 1.0, 1.0])], kind: GradientKind::Along, transform: Default::default() };
        assert_eq!(g.at(0.0), [1.0, 0.0, 0.0, 1.0]);
        assert_eq!(g.at(-3.0), [1.0, 0.0, 0.0, 1.0]);
        assert_eq!(g.at(0.25), [0.0, 1.0, 0.0, 1.0]);
        let mid = g.at(0.625);
        assert!((mid[1] - 0.5).abs() < 1e-6 && (mid[2] - 0.5).abs() < 1e-6);
        assert_eq!(g.at(7.0), [0.0, 0.0, 1.0, 1.0]);
        assert_eq!(g.at(f32::NAN), [1.0, 0.0, 0.0, 1.0]);
    }

    #[test]
    fn linear_and_radial_gradients_follow_position() {
        let linear = red_to_blue(GradientKind::Linear { from: Vec2::new(0.0, 0.0), to: Vec2::new(10.0, 0.0) });
        assert_eq!(linear.t_at(Vec2::new(5.0, 30.0)), Some(0.5));
        assert_eq!(linear.at_point(Vec2::new(-4.0, 0.0)), Some([1.0, 0.0, 0.0, 1.0]));
        let radial = red_to_blue(GradientKind::Radial { center: Vec2::new(1.0, 1.0), radius: 4.0 });
        assert_eq!(radial.t_at(Vec2::new(1.0, 3.0)), Some(0.5));
        assert_eq!(red_to_blue(GradientKind::Along).t_at(Vec2::ZERO), None);
        assert_eq!(red_to_blue(GradientKind::Vertical).t_at(Vec2::ZERO), None);
    }

    #[test]
    fn along_finds_the_nearest_point() {
        let points = (0..=100).map(|i| (Vec2::new(i as f32, 0.0), i as f32 / 100.0, [i as f32, 0.0, 0.0])).collect();
        let along = Along::new(points, 6.0);
        assert!((along.near(Vec2::new(30.2, 3.0)).0 - 0.3).abs() < 1e-6);
        assert_eq!(along.near(Vec2::new(30.2, 3.0)).1, [30.0, 0.0, 0.0], "the nearest point's jitter");
        assert!((along.near(Vec2::new(99.0, -2.0)).0 - 0.99).abs() < 1e-6);
        assert_eq!(Along::new(Vec::new(), 6.0).near(Vec2::ZERO), (0.0, [0.0; 3]));
    }

    #[test]
    fn packed_points_are_in_the_cells_they_would_be_and_in_order() {
        // Two strokes crossing each other, and a stray point far off.
        let mut points: Vec<(Vec2, f32, Shift)> = (0..400).map(|i| (Vec2::new(i as f32 * 0.9 - 50.0, i as f32 * 0.4), i as f32 / 400.0, [1.0, 0.0, 0.0])).collect();
        points.extend((0..300).map(|i| (Vec2::new(200.0 - i as f32 * 0.7, i as f32 - 40.0), i as f32 / 300.0, [2.0, 0.5, 0.0])));
        points.push((Vec2::new(-300.0, 900.0), 0.25, [3.0, 0.0, 0.0]));
        let across = red_to_blue(GradientKind::Linear { from: Vec2::ZERO, to: Vec2::X });
        let (along, packed) = (Along::new(points.clone(), 9.0), PackedAlong::new(&points, 9.0, &across));
        assert_eq!((along.cell, along.rings), (packed.cell, packed.rings));
        let mut found = 0;
        for y in -20..240 {
            for x in -80..100 {
                let row = y - packed.first_row;
                let mut here = Vec::new();
                if (0..packed.rows as i32).contains(&row) {
                    let [first, across, at] = packed.cells[row as usize * 3..][..3] else { unreachable!() };
                    let i = x - first as i32;
                    if (0..across as i32).contains(&i) {
                        let at = (at as i32 + i) as usize;
                        here = packed.points[packed.cells[at] as usize * 8..packed.cells[at + 1] as usize * 8].to_vec();
                    }
                }
                let expected: Vec<f32> = along.cells.get(&(x, y)).into_iter().flatten()
                    .flat_map(|(p, _, shift)| [p.x, p.y, 0.0, 0.0, shift[0], shift[1], shift[2], 0.0]).collect();
                assert_eq!(here, expected, "cell {x}, {y}");
                found += expected.len() / 8;
            }
        }
        assert_eq!(found, points.len());
        assert!(packed.cells.len() < 3000, "no cells for the empty page between, but {}", packed.cells.len());
        assert_eq!(PackedAlong::new(&[], 9.0, &across).rows, 0);
        // Along strokes, each has the colour there.
        let packed = PackedAlong::new(&points[..1], 9.0, &red_to_blue(GradientKind::Along));
        assert_eq!(packed.points[4..], shifted([1.0, 0.0, 0.0, 1.0], [1.0, 0.0, 0.0]));
    }

    #[test]
    fn colorizing_keeps_shading_and_multiplies_alpha() {
        let mut image = RgbaImage::from_pixel(10, 1, image::Rgba([255, 255, 255, 255]));
        image.put_pixel(9, 0, image::Rgba([128, 128, 128, 100]));
        image.put_pixel(4, 0, image::Rgba([255, 255, 255, 0]));
        let g = red_to_blue(GradientKind::Linear { from: Vec2::new(0.5, 0.0), to: Vec2::new(9.5, 0.0) });
        colorize(&mut image, &g, Vec2::new, None);
        assert_eq!(image.get_pixel(0, 0).0, [255, 0, 0, 255]);
        assert_eq!(image.get_pixel(9, 0).0, [0, 0, 128, 50]);
        assert_eq!(image.get_pixel(4, 0).0, [255, 255, 255, 0], "untouched where nothing is drawn");
    }
}
