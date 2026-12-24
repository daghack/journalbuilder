//! What text keeps clear of.
//!
//! An `AvoidanceTree` holds lines, each with a clearance (how close
//! anything may come to it), and polygons whose insides are out of bounds
//! too. Text placement asks it whether a glyph's footprint, the convex hull
//! of its strokes as placed, comes within any line's clearance or overlaps
//! a polygon; see `symbol::place_along_path`.
//!
//! Curves are flattened into short segments and kept in a grid, as are
//! polygons, so a query only looks at what's near it.

use parry2d::math::Vec2;
use std::collections::HashMap;
use std::hash::{BuildHasherDefault, Hasher};

use crate::journal::canvas::Canvas;
use crate::journal::paths::StrokePath;
use crate::journal::symbol::Symbol;

/// Curves are flattened to within this many canvas units of themselves.
const FLATTEN_TOLERANCE: f32 = 0.2;
/// The grid's cell size, in canvas units. Segments are cut to at most this
/// long. Everything is filed under each cell its box is over, so a query
/// needs only look in the cells it reaches.
const CELL: f32 = 24.0;

#[derive(Clone, Copy, Debug)]
struct Segment {
    a: Vec2,
    b: Vec2,
    clearance: f32,
}

/// A closed outline whose inside is out of bounds, and which nothing may
/// come within `clearance` of.
#[derive(Clone, Debug)]
struct Polygon {
    points: Vec<Vec2>,
    min: Vec2,
    max: Vec2,
    clearance: f32,
}

impl Polygon {
    /// Whether `shape` (with bounds `min` to `max`) comes within the
    /// polygon's clearance plus `padding` of it, or overlaps it: as
    /// `shapes_within`, with edges far from the shape skipped by their
    /// bounds.
    fn near(&self, shape: &[Vec2], min: Vec2, max: Vec2, padding: f32) -> bool {
        let limit = self.clearance + padding;
        if self.min.x - limit > max.x || self.min.y - limit > max.y || self.max.x + limit < min.x || self.max.y + limit < min.y {
            return false;
        }
        let n = self.points.len();
        (0..n).any(|i| {
            let (p, q) = (self.points[i], self.points[(i + 1) % n]);
            let (lo, hi) = (p.min(q) - Vec2::splat(limit), p.max(q) + Vec2::splat(limit));
            !(lo.x > max.x || lo.y > max.y || hi.x < min.x || hi.y < min.y) && shape_within(shape, p, q, limit)
        }) || (shape.len() > 2 && point_in_polygon(self.points[0], shape))
            || point_in_polygon(shape[0], &self.points)
    }
}

/// Polygons up to this far across, from their middles, are filed in the
/// grid; bigger ones are checked one by one.
const MAX_FILED_HALF: f32 = 2.0 * CELL;

type Cell = (i32, i32);

/// Hashes grid cells quickly: the default hasher resists attacks that don't
/// matter here and was much of the cost of building and asking a tree.
#[derive(Clone, Copy, Debug, Default)]
struct CellHasher(u64);

impl Hasher for CellHasher {
    fn write(&mut self, bytes: &[u8]) {
        for &b in bytes {
            self.write_u64(b as u64);
        }
    }
    fn write_i32(&mut self, n: i32) {
        self.write_u64(n as u32 as u64);
    }
    fn write_u64(&mut self, n: u64) {
        self.0 = (self.0.rotate_left(5) ^ n).wrapping_mul(0x51_7c_c1_b7_27_22_0a_95);
    }
    fn finish(&self) -> u64 {
        self.0
    }
}

type Grid = HashMap<Cell, Vec<u32>, BuildHasherDefault<CellHasher>>;

#[derive(Clone, Debug, Default)]
pub struct AvoidanceTree {
    segments: Vec<Segment>,
    polygons: Vec<Polygon>,
    /// Segments by the cells they're in.
    segment_cells: Grid,
    /// Polygons up to `MAX_FILED_HALF` across by the cells they're in.
    polygon_cells: Grid,
    /// Bigger polygons.
    large_polygons: Vec<u32>,
    /// The largest clearance of anything: how far past a query's bounds to
    /// look.
    max_clearance: f32,
}

fn cell_of(p: Vec2) -> Cell {
    ((p.x / CELL).floor() as i32, (p.y / CELL).floor() as i32)
}

/// The cells covering the box from `min` to `max`.
fn cells_over(min: Vec2, max: Vec2) -> impl Iterator<Item = Cell> {
    let (lo, hi) = (cell_of(min), cell_of(max));
    (lo.1..=hi.1).flat_map(move |y| (lo.0..=hi.0).map(move |x| (x, y)))
}

/// What's filed in `grid` within `reach` of the box from `min` to `max`:
/// something in several of the cells there comes up for each.
fn near(grid: &Grid, min: Vec2, max: Vec2, reach: f32) -> impl Iterator<Item = u32> + '_ {
    // A little further, as rounding might put something just out of reach.
    let reach = Vec2::splat(reach * 1.001 + 0.01);
    cells_over(min - reach, max + reach)
        .filter_map(|cell| grid.get(&cell))
        .flatten()
        .copied()
}

pub(crate) fn bounds(points: &[Vec2]) -> (Vec2, Vec2) {
    points.iter().fold((Vec2::splat(f32::MAX), Vec2::splat(f32::MIN)), |(min, max), p| (min.min(*p), max.max(*p)))
}

impl AvoidanceTree {
    pub fn new() -> Self {
        Self::default()
    }

    pub fn is_empty(&self) -> bool {
        self.segments.is_empty() && self.polygons.is_empty()
    }

    /// Keep `clearance` away from the line from `a` to `b`.
    pub fn add_segment(&mut self, a: Vec2, b: Vec2, clearance: f32) {
        if !(a.is_finite() && b.is_finite()) {
            return;
        }
        let clearance = clearance.max(0.0);
        self.max_clearance = self.max_clearance.max(clearance);
        let pieces = ((a.distance(b) / CELL).ceil() as usize).max(1);
        for k in 0..pieces {
            let (p, q) = (a.lerp(b, k as f32 / pieces as f32), a.lerp(b, (k + 1) as f32 / pieces as f32));
            let index = self.segments.len() as u32;
            self.segments.push(Segment { a: p, b: q, clearance });
            for cell in cells_over(p.min(q), p.max(q)) {
                self.segment_cells.entry(cell).or_default().push(index);
            }
        }
    }

    /// Keep `clearance` away from a polyline, closed or not. A single point
    /// is kept clear of too.
    pub fn add_polyline(&mut self, points: &[Vec2], closed: bool, clearance: f32) {
        match points {
            [] => {}
            [p] => self.add_segment(*p, *p, clearance),
            _ => {
                for pair in points.windows(2) {
                    self.add_segment(pair[0], pair[1], clearance);
                }
                if closed && points.len() > 2 {
                    self.add_segment(points[points.len() - 1], points[0], clearance);
                }
            }
        }
    }

    /// Keep `clearance` away from a path's lines.
    pub fn add_path(&mut self, path: &StrokePath, clearance: f32) {
        for (points, closed) in path.flattened(FLATTEN_TOLERANCE) {
            self.add_polyline(&points, closed, clearance);
        }
    }

    fn push_polygon(&mut self, polygon: Polygon) {
        let index = self.polygons.len() as u32;
        let half = (polygon.max - polygon.min).max_element() / 2.0;
        if half <= MAX_FILED_HALF {
            for cell in cells_over(polygon.min, polygon.max) {
                self.polygon_cells.entry(cell).or_default().push(index);
            }
        } else {
            self.large_polygons.push(index);
        }
        self.max_clearance = self.max_clearance.max(polygon.clearance);
        self.polygons.push(polygon);
    }

    /// Keep out of a closed outline, and `clearance` away from its edge.
    pub fn add_polygon(&mut self, points: &[Vec2], clearance: f32) {
        if points.len() < 3 || !points.iter().all(|p| p.is_finite()) {
            self.add_polyline(points, false, clearance);
            return;
        }
        let (min, max) = bounds(points);
        self.push_polygon(Polygon { points: points.to_vec(), min, max, clearance: clearance.max(0.0) });
    }

    /// Keep out of the inside of each of a path's subpaths (open ones are
    /// closed with a straight line), and `clearance` away from their edges.
    pub fn add_region(&mut self, path: &StrokePath, clearance: f32) {
        for (points, _) in path.flattened(FLATTEN_TOLERANCE) {
            self.add_polygon(&points, clearance);
        }
    }

    /// Keep out of the convex hull of `points`, and `clearance` away from
    /// it: everything inside a drawing's outline, gaps included.
    pub fn add_hull(&mut self, points: &[Vec2], clearance: f32) {
        match hull(points)[..] {
            [] => {}
            [point] => self.add_segment(point, point, clearance),
            [start, end] => self.add_segment(start, end, clearance),
            ref corners => self.add_polygon(corners, clearance),
        }
    }

    /// Keep `clearance` away from every stroke on a canvas, measured from
    /// the edges of its marks rather than the line down their middle, and
    /// out of what's flooded (as far as its edge reaches).
    pub fn add_canvas(&mut self, canvas: &Canvas, clearance: f32) {
        for stroke in canvas.strokes() {
            match stroke.fill {
                Some(fill) => self.add_region(&stroke.path.clone().translated_by(fill.offset), clearance + fill.soft / 2.0 + fill.ragged),
                None => self.add_path(&stroke.path, clearance + stroke.style.reach()),
            }
        }
    }

    /// Keep out of a glyph's footprint (the hull of its strokes, as
    /// placed), and `clearance` away from it. Blank glyphs take no room.
    pub fn add_symbol(&mut self, symbol: &Symbol, clearance: f32) {
        if !symbol.is_blank() {
            self.add_polygon(&symbol.footprint(), clearance);
        }
    }

    /// Everything in `other` too.
    pub fn merge(&mut self, other: &AvoidanceTree) {
        for s in &other.segments {
            self.add_segment(s.a, s.b, s.clearance);
        }
        for polygon in &other.polygons {
            self.push_polygon(polygon.clone());
        }
    }

    /// Whether a shape comes within a line's or polygon's clearance (plus
    /// `padding`) or overlaps a polygon. The shape is a point, a segment, or
    /// a convex polygon (closed, its inside included).
    pub fn blocks(&self, shape: &[Vec2], padding: f32) -> bool {
        if shape.is_empty() || self.is_empty() {
            return false;
        }
        let padding = padding.max(0.0);
        let (min, max) = bounds(shape);
        let mut segments = near(&self.segment_cells, min, max, self.max_clearance + padding);
        if segments.any(|index| {
            let s = &self.segments[index as usize];
            let limit = s.clearance + padding;
            let (smin, smax) = (s.a.min(s.b) - Vec2::splat(limit), s.a.max(s.b) + Vec2::splat(limit));
            !(smin.x > max.x || smin.y > max.y || smax.x < min.x || smax.y < min.y) && shape_within(shape, s.a, s.b, limit)
        }) {
            return true;
        }
        let near_polygon = |index: u32| self.polygons[index as usize].near(shape, min, max, padding);
        near(&self.polygon_cells, min, max, self.max_clearance + padding).any(near_polygon)
            || self.large_polygons.iter().any(|&index| near_polygon(index))
    }

    /// Whether each of a lattice's points, still wanted, is blocked, as
    /// `blocks` says of it alone: those that are, no longer wanted. The
    /// points are `columns` a row, at `at(column, row)`, which goes up evenly
    /// with both. Goes by what's avoided rather than by the points, each
    /// looked for only at the points it could reach.
    pub fn block_lattice(&self, wanted: &mut [bool], columns: usize, at: &dyn Fn(usize, usize) -> Vec2, padding: f32) {
        if columns == 0 || wanted.is_empty() || self.is_empty() {
            return;
        }
        let rows = wanted.len() / columns;
        let padding = padding.max(0.0);
        let (first, step) = (at(0, 0), at(1, 1) - at(0, 0));
        // The columns and rows from one place to another, and one more each
        // side for rounding.
        let over = |lo: Vec2, hi: Vec2| {
            let index = |v: f32, most: usize| if v > 0.0 { (v as usize).min(most) } else { 0 };
            let (from, to) = ((lo - first) / step - Vec2::ONE, (hi - first) / step + Vec2::splat(2.0));
            (index(from.x, columns)..index(to.x, columns), index(from.y, rows)..index(to.y, rows))
        };
        let mut lines = |a: Vec2, b: Vec2, limit: f32| {
            let (lo, hi) = (a.min(b) - Vec2::splat(limit), a.max(b) + Vec2::splat(limit));
            let (across, down) = over(lo, hi);
            for j in down {
                for i in across.clone() {
                    let wanted = &mut wanted[j * columns + i];
                    if !*wanted {
                        continue;
                    }
                    let p = at(i, j);
                    if !(lo.x > p.x || lo.y > p.y || hi.x < p.x || hi.y < p.y) && shape_within(&[p], a, b, limit) {
                        *wanted = false;
                    }
                }
            }
        };
        for s in &self.segments {
            lines(s.a, s.b, s.clearance + padding);
        }
        for polygon in &self.polygons {
            let n = polygon.points.len();
            for i in 0..n {
                lines(polygon.points[i], polygon.points[(i + 1) % n], polygon.clearance + padding);
            }
        }
        // Then the polygons' insides, a row at a time: only edges over the
        // row's height wind round its points.
        let mut winding = vec![0i32; columns];
        for polygon in &self.polygons {
            let (across, down) = over(polygon.min, polygon.max);
            let n = polygon.points.len();
            let mut edges: Vec<(usize, usize, usize)> = (0..n).map(|k| {
                let (a, b) = (polygon.points[k], polygon.points[(k + 1) % n]);
                let rows = over(a.min(b), a.max(b)).1;
                (rows.start, rows.end, k)
            }).collect();
            edges.sort_unstable();
            let mut next = 0;
            let mut here: Vec<(usize, usize)> = Vec::new();
            for j in down {
                while next < n && edges[next].0 <= j {
                    here.push((edges[next].1, edges[next].2));
                    next += 1;
                }
                here.retain(|&(end, _)| end > j);
                winding[across.clone()].fill(0);
                for &(_, k) in &here {
                    let (a, b) = (polygon.points[k], polygon.points[(k + 1) % n]);
                    let y = at(0, j).y;
                    let turn = if a.y <= y { if b.y > y { 1 } else { continue } } else if b.y <= y { -1 } else { continue };
                    for i in across.clone() {
                        if cross(a, b, at(i, j)) * turn as f32 > 0.0 {
                            winding[i] += turn;
                        }
                    }
                }
                for i in across.clone() {
                    if winding[i] != 0 {
                        wanted[j * columns + i] = false;
                    }
                }
            }
        }
    }

    /// Whether a point comes within a line's clearance or lies in a polygon.
    pub fn blocks_point(&self, point: Vec2) -> bool {
        self.blocks(&[point], 0.0)
    }
}

/// The corners of the convex hull of `points` (those that are finite): the
/// two ends of points all in a line, one of points all in one place (which
/// parry's hull panics on), none of none.
pub(crate) fn hull(points: &[Vec2]) -> Vec<Vec2> {
    let points: Vec<Vec2> = points.iter().copied().filter(|p| p.is_finite()).collect();
    let Some(&first) = points.first() else { return Vec::new() };
    let furthest = |from: Vec2| points.iter().copied().max_by(|a, b| a.distance_squared(from).total_cmp(&b.distance_squared(from))).unwrap_or(from);
    if points.iter().all(|p| p.distance_squared(first) == 0.0) {
        return vec![furthest(first)];
    }
    let corners = convex_hull(&points);
    if corners.len() >= 3 {
        return corners;
    }
    let start = furthest(first);
    vec![start, furthest(start)]
}

/// `parry2d::transformation::convex_hull`, corner for corner, without a
/// list of its own for each side it tries: text asks for the hulls of very
/// many small marks. `points` aren't all in one place.
fn convex_hull(points: &[Vec2]) -> Vec<Vec2> {
    /// A side of the hull so far, the points beyond it (from `from`, `count`
    /// of them, in the lists), and its neighbours.
    struct Side {
        ends: (u32, u32),
        normal: Vec2,
        standing: bool,
        before: usize,
        after: usize,
        from: usize,
        count: usize,
    }
    let side = |a: u32, b: u32, before: usize, after: usize| {
        let ab = points[b as usize] - points[a as usize];
        let normal = Vec2::new(ab.y, -ab.x);
        let length = normal.length();
        Side { ends: (a, b), normal: if length > 0.0 { normal / length } else { Vec2::ZERO }, standing: length != 0.0, before, after, from: 0, count: 0 }
    };
    let beyond = |side: &Side, p: u32| (points[p as usize] - points[side.ends.0 as usize]).dot(side.normal) > f32::EPSILON * 100.0;
    let furthest = |way: Vec2| {
        let (mut most, mut found) = (-f32::MAX, 0);
        for (i, p) in points.iter().enumerate() {
            let along = way.dot(*p);
            if along > most {
                (most, found) = (along, i as u32);
            }
        }
        found
    };
    let first = furthest(Vec2::X);
    let mut second = first;
    for way in [-Vec2::X, -Vec2::Y, Vec2::Y] {
        second = furthest(way);
        if (points[second as usize] - points[first as usize]).length_squared() != 0.0 {
            break;
        }
    }
    assert!(first != second, "a hull needs points in more than one place");

    // Points beyond each side, one list after another; and those in line
    // with the first two, which rounding might still put beyond some side.
    let mut lists: Vec<u32> = Vec::with_capacity(4 * points.len());
    let mut others: Vec<u32> = Vec::new();
    let mut inline: Vec<u32> = Vec::new();
    let mut sides = Vec::with_capacity(48);
    let (mut there, mut back) = (side(first, second, 1, 1), side(second, first, 0, 0));
    for p in (0..points.len() as u32).filter(|&p| p != first && p != second) {
        if beyond(&there, p) {
            lists.push(p);
        } else if beyond(&back, p) {
            others.push(p);
        } else {
            inline.push(p);
        }
    }
    let file = |lists: &mut Vec<u32>, others: &mut Vec<u32>, start: usize, one: &mut Side, two: &mut Side| {
        (one.from, one.count) = (start, lists.len() - start);
        (two.from, two.count) = (lists.len(), others.len());
        lists.append(others);
    };
    file(&mut lists, &mut others, 0, &mut there, &mut back);
    sides.push(there);
    sides.push(back);

    let mut k = 0;
    while k < sides.len() {
        let here = &sides[k];
        if !here.standing {
            k += 1;
            continue;
        }
        let (mut most, mut found) = (-f32::MAX, None);
        for &p in &lists[here.from..here.from + here.count] {
            let along = here.normal.dot(points[p as usize]);
            if along > most {
                (most, found) = (along, Some(p));
            }
        }
        // Out to the furthest point beyond it, by two sides in its place.
        if let Some(corner) = found {
            let (before, after, from, count) = (here.before, here.after, here.from, here.count);
            sides[k].standing = false;
            let n = sides.len();
            let (mut one, mut two) = (side(sides[before].ends.1, corner, before, n + 1), side(corner, sides[after].ends.0, n, after));
            sides[before].after = n;
            sides[after].before = n + 1;
            let start = lists.len();
            for i in from..from + count {
                let p = lists[i];
                if p == corner {
                    continue;
                }
                if beyond(&one, p) {
                    lists.push(p);
                } else if beyond(&two, p) {
                    others.push(p);
                }
            }
            let mut i = 0;
            while i < inline.len() {
                if beyond(&one, inline[i]) {
                    lists.push(inline.swap_remove(i));
                } else if beyond(&two, inline[i]) {
                    others.push(inline.swap_remove(i));
                } else {
                    i += 1;
                }
            }
            file(&mut lists, &mut others, start, &mut one, &mut two);
            sides.push(one);
            sides.push(two);
        }
        k += 1;
    }

    let start = sides.iter().position(|side| side.standing).expect("a hull has a side");
    let mut corners = Vec::with_capacity(sides.len() / 2 + 1);
    let mut at = start;
    loop {
        if sides[at].standing {
            corners.push(points[sides[at].ends.0 as usize]);
        }
        at = sides[at].after;
        if at == start {
            return corners;
        }
    }
}

/// Whether two polygons (or points, or segments) overlap or come within
/// `limit` of each other.
pub(crate) fn shapes_within(a: &[Vec2], b: &[Vec2], limit: f32) -> bool {
    bounded_shapes_within((a, bounds(a)), (b, bounds(b)), limit)
}

/// `shapes_within`, for shapes given with their least and greatest corners.
pub(crate) fn bounded_shapes_within((a, (amin, amax)): (&[Vec2], (Vec2, Vec2)), (b, (bmin, bmax)): (&[Vec2], (Vec2, Vec2)), limit: f32) -> bool {
    if a.is_empty() || b.is_empty() {
        return false;
    }
    if amin.x - limit > bmax.x || amin.y - limit > bmax.y || bmin.x - limit > amax.x || bmin.y - limit > amax.y {
        return false;
    }
    edges(b).any(|(p, q)| shape_within(a, p, q, limit))
        || (a.len() > 2 && point_in_polygon(b[0], a))
        || (b.len() > 2 && point_in_polygon(a[0], b))
}

/// A shape's edges: a point is one zero-length edge, two points one edge,
/// more a closed polygon's.
fn edges(shape: &[Vec2]) -> impl Iterator<Item = (Vec2, Vec2)> + '_ {
    let count = match shape.len() {
        0 => 0,
        1 | 2 => 1,
        n => n,
    };
    (0..count).map(move |i| (shape[i], shape[(i + 1) % shape.len()]))
}

/// Whether the segment from `a` to `b` comes within `limit` of a shape (see
/// `AvoidanceTree::blocks`), touching included.
fn shape_within(shape: &[Vec2], a: Vec2, b: Vec2, limit: f32) -> bool {
    if shape.len() > 2 && point_in_polygon(a, shape) {
        return true;
    }
    let limit2 = limit * limit;
    edges(shape).any(|(p, q)| segment_distance2(p, q, a, b) <= limit2)
}

fn cross(o: Vec2, a: Vec2, b: Vec2) -> f32 {
    (a.x - o.x) * (b.y - o.y) - (a.y - o.y) * (b.x - o.x)
}

fn point_segment_distance2(p: Vec2, a: Vec2, b: Vec2) -> f32 {
    let ab = b - a;
    let len2 = ab.length_squared();
    let t = if len2 > 0.0 { ((p - a).dot(ab) / len2).clamp(0.0, 1.0) } else { 0.0 };
    (a + ab * t).distance_squared(p)
}

fn segments_cross(p: Vec2, q: Vec2, a: Vec2, b: Vec2) -> bool {
    let (d1, d2) = (cross(a, b, p), cross(a, b, q));
    let (d3, d4) = (cross(p, q, a), cross(p, q, b));
    ((d1 > 0.0 && d2 < 0.0) || (d1 < 0.0 && d2 > 0.0)) && ((d3 > 0.0 && d4 < 0.0) || (d3 < 0.0 && d4 > 0.0))
}

/// The squared distance between two segments: 0 where they cross.
fn segment_distance2(p: Vec2, q: Vec2, a: Vec2, b: Vec2) -> f32 {
    if segments_cross(p, q, a, b) {
        return 0.0;
    }
    point_segment_distance2(p, a, b)
        .min(point_segment_distance2(q, a, b))
        .min(point_segment_distance2(a, p, q))
        .min(point_segment_distance2(b, p, q))
}

/// Whether a point is inside a polygon, by its winding number: outlines
/// that go round more than once (like `new_circle`'s, which overdraws to
/// close cleanly) still hold their insides.
fn point_in_polygon(p: Vec2, polygon: &[Vec2]) -> bool {
    let mut winding = 0;
    for (i, &a) in polygon.iter().enumerate() {
        let b = polygon[(i + 1) % polygon.len()];
        if a.y <= p.y {
            if b.y > p.y && cross(a, b, p) > 0.0 {
                winding += 1;
            }
        } else if b.y <= p.y && cross(a, b, p) < 0.0 {
            winding -= 1;
        }
    }
    winding != 0
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn hulls_are_parrys_corner_for_corner() {
        use rand::{Rng, SeedableRng};
        let mut rng = rand::rngs::StdRng::seed_from_u64(7);
        for round in 0..20_000 {
            let n = rng.random_range(2..60);
            // Whole numbers, so many are in line or in one place, or any.
            let whole = round % 2 == 0;
            let points: Vec<Vec2> = (0..n).map(|_| {
                let p = Vec2::new(rng.random_range(-9.0..9.0), rng.random_range(-9.0..9.0));
                if whole { p.round() } else { p }
            }).collect();
            if points.iter().all(|p| *p == points[0]) {
                continue;
            }
            assert_eq!(convex_hull(&points), parry2d::transformation::convex_hull(&points), "{points:?}");
        }
    }

    #[test]
    fn everything_in_reach_is_found_and_nothing_else() {
        use rand::{rngs::StdRng, Rng, SeedableRng};
        let mut rng = StdRng::seed_from_u64(11);
        let mut spot = |far: f32| Vec2::new(rng.random_range(-far..far), rng.random_range(-far..far));
        // Lines and shapes of all sizes, each with a clearance of its own.
        let mut tree = AvoidanceTree::new();
        let mut avoided: Vec<(Vec<Vec2>, f32)> = Vec::new();
        for k in 0..60 {
            let (middle, clearance) = (spot(400.0), spot(6.0).x.abs());
            let points: Vec<Vec2> = (0..if k % 2 == 0 { 2 } else { 6 }).map(|_| middle + spot([4.0, 30.0, 120.0][k % 3])).collect();
            if let [a, b] = points[..] { tree.add_segment(a, b, clearance) } else { tree.add_polygon(&points, clearance) }
            avoided.push((points, clearance));
        }
        for padding in [0.0, 2.5] {
            for _ in 0..3000 {
                let middle = spot(450.0);
                let shape: Vec<Vec2> = (0..3).map(|_| middle + spot(12.0)).collect();
                let near = avoided.iter().any(|(points, clearance)| shapes_within(points, &shape, clearance + padding));
                assert_eq!(tree.blocks(&shape, padding), near, "{:?}", shape);
            }
            let (columns, rows) = (190, 170);
            let at = |i: usize, j: usize| Vec2::new(-450.0 + i as f32 * 4.7, -400.0 + j as f32 * 4.7);
            // Some not wanted to begin with.
            let mut free: Vec<bool> = (0..columns * rows).map(|k| k % 7 != 0).collect();
            tree.block_lattice(&mut free, columns, &at, padding);
            for (k, free) in free.into_iter().enumerate() {
                let p = at(k % columns, k / columns);
                assert_eq!(free, k % 7 != 0 && !tree.blocks(&[p], padding), "{:?}", p);
            }
        }
    }

    fn square(center: Vec2, half: f32) -> Vec<Vec2> {
        vec![center + Vec2::new(-half, -half), center + Vec2::new(half, -half), center + Vec2::new(half, half), center + Vec2::new(-half, half)]
    }

    #[test]
    fn lines_block_within_their_clearance() {
        let mut tree = AvoidanceTree::new();
        tree.add_path(&StrokePath::line(Vec2::new(0.0, 0.0), Vec2::new(100.0, 0.0)), 5.0);
        assert!(tree.blocks_point(Vec2::new(50.0, 4.9)));
        assert!(!tree.blocks_point(Vec2::new(50.0, 5.1)));
        assert!(!tree.blocks_point(Vec2::new(106.0, 0.0)));
        // A box straddling the line, or with an edge within its clearance.
        assert!(tree.blocks(&square(Vec2::new(30.0, 0.0), 2.0), 0.0));
        assert!(tree.blocks(&square(Vec2::new(30.0, 8.0), 4.0), 0.0));
        assert!(!tree.blocks(&square(Vec2::new(30.0, 10.0), 4.0), 0.0));
        assert!(tree.blocks(&square(Vec2::new(30.0, 10.0), 4.0), 1.5));
        // A box much bigger than the line, around it.
        assert!(tree.blocks(&square(Vec2::new(50.0, 0.0), 500.0), 0.0));
    }

    #[test]
    fn regions_block_their_insides() {
        let mut tree = AvoidanceTree::new();
        tree.add_region(&StrokePath::circle(Vec2::ZERO, 100.0), 0.0);
        assert!(tree.blocks_point(Vec2::ZERO));
        assert!(tree.blocks(&square(Vec2::new(10.0, 10.0), 3.0), 0.0));
        assert!(!tree.blocks_point(Vec2::new(120.0, 0.0)));
        // Lines only block their edges.
        let mut ring = AvoidanceTree::new();
        ring.add_path(&StrokePath::circle(Vec2::ZERO, 100.0), 0.0);
        assert!(!ring.blocks_point(Vec2::ZERO));
        assert!(ring.blocks(&square(Vec2::new(100.0, 0.0), 3.0), 0.0));
    }

    #[test]
    fn long_curves_are_found_from_anywhere_along_them() {
        let mut tree = AvoidanceTree::new();
        tree.add_path(&StrokePath::arc(Vec2::ZERO, 1000.0, 0.0, 3.0), 2.0);
        for k in 0..30 {
            let angle = k as f32 / 10.0;
            let on = Vec2::new(angle.cos(), angle.sin()) * 1000.0;
            assert!(tree.blocks_point(on * 1.001), "{}", angle);
            assert!(!tree.blocks_point(on * 0.99), "{}", angle);
        }
    }

    #[test]
    fn merged_trees_block_like_both() {
        let (mut a, mut b) = (AvoidanceTree::new(), AvoidanceTree::new());
        a.add_path(&StrokePath::line(Vec2::ZERO, Vec2::new(10.0, 0.0)), 1.0);
        b.add_polygon(&square(Vec2::new(100.0, 100.0), 10.0), 0.0);
        a.merge(&b);
        assert!(a.blocks_point(Vec2::new(5.0, 0.5)) && a.blocks_point(Vec2::new(100.0, 100.0)));
        assert!(!a.blocks_point(Vec2::new(50.0, 50.0)));
    }

    #[test]
    fn shapes_within_checks_overlap_and_distance() {
        let a = square(Vec2::ZERO, 5.0);
        assert!(shapes_within(&a, &square(Vec2::new(9.0, 0.0), 5.0), 0.0));
        assert!(shapes_within(&a, &square(Vec2::ZERO, 1.0), 0.0));
        assert!(!shapes_within(&a, &square(Vec2::new(12.0, 0.0), 1.0), 0.0));
        assert!(shapes_within(&a, &square(Vec2::new(12.0, 0.0), 1.0), 6.5));
    }
}
