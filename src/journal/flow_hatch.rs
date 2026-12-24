//! Hatching whose angle or spacing changes across a shape: lines that run
//! the way `angle(p)` says wherever they are, `spacing(p)` apart, filling
//! the shape evenly (Jobard and Lefer's evenly spaced streamlines). Where
//! the spacing shrinks new lines start in the gaps, and where it grows
//! lines end as they crowd, as an engraver's do.
//!
//! Lines grow from a seed both ways until they leave the shape or come
//! within half the spacing of another line; new seeds are tried a spacing
//! to either side of every line, then wherever room is left.

use std::collections::{HashMap, VecDeque};

use parry2d::math::Vec2;
use rand::{Rng, RngCore};

use crate::journal::clip::Region;
use crate::journal::hatch::FillRule;
use crate::journal::path_ops::{self, Cap, Join};
use crate::journal::paths::StrokePath;

/// What else flow hatching takes, as straight hatching does.
#[derive(Clone, Debug, PartialEq)]
pub struct FlowOptions {
    /// How far each end of a line is jittered, along the line and across.
    pub roughness: f32,
    /// How far each line bends away from its course, at most.
    pub bow: f32,
    /// How far inside the outline lines stop.
    pub inset: f32,
    pub fill_rule: FillRule,
}

/// Lines shorter than this fraction of the spacing are left out.
const MIN_LINE: f32 = 0.25;
/// More points than this in all is a mistake, not a picture.
const MAX_POINTS: usize = 4_000_000;

/// A point of a line, for nearness tests: where it is, its line, and how
/// far along its line.
struct Mark {
    at: Vec2,
    line: usize,
    along: f32,
}

/// The lines' points in square cells, to find those near a point.
struct Grid {
    cell: f32,
    cells: HashMap<(i32, i32), Vec<usize>>,
    marks: Vec<Mark>,
}

impl Grid {
    fn key(&self, p: Vec2) -> (i32, i32) {
        ((p.x / self.cell).floor() as i32, (p.y / self.cell).floor() as i32)
    }
    fn add(&mut self, at: Vec2, line: usize, along: f32) {
        let key = self.key(at);
        self.cells.entry(key).or_default().push(self.marks.len());
        self.marks.push(Mark { at, line, along });
    }
    /// Whether a point of another line is within `d` of `p`, or one of
    /// `line`'s own more than twice `d` along it from `along`.
    fn near(&self, p: Vec2, d: f32, line: usize, along: f32) -> bool {
        let reach = (d / self.cell).ceil() as i32;
        let (cx, cy) = self.key(p);
        for x in cx - reach..=cx + reach {
            for y in cy - reach..=cy + reach {
                let Some(ids) = self.cells.get(&(x, y)) else { continue };
                for &id in ids {
                    let mark = &self.marks[id];
                    if mark.at.distance_squared(p) < d * d && (mark.line != line || (mark.along - along).abs() > 2.0 * d) {
                        return true;
                    }
                }
            }
        }
        false
    }
    /// Forget the points from `first` on (a line too short to keep).
    fn truncate(&mut self, first: usize) {
        for id in first..self.marks.len() {
            let key = self.key(self.marks[id].at);
            if let Some(ids) = self.cells.get_mut(&key) {
                ids.retain(|&i| i != id);
            }
        }
        self.marks.truncate(first);
    }
}

/// The field: the spacing and the way lines run at a point, checked.
struct Field<'a, E> {
    spacing: &'a mut dyn FnMut(Vec2) -> Result<f32, E>,
    angle: &'a mut dyn FnMut(Vec2) -> Result<f32, E>,
    bad: &'a dyn Fn(String) -> E,
}

impl<E> Field<'_, E> {
    fn spacing(&mut self, p: Vec2) -> Result<f32, E> {
        let s = (self.spacing)(p)?;
        if s > 0.0 && s.is_finite() {
            Ok(s)
        } else {
            Err((self.bad)(format!("the spacing at vec2({}, {}) is {}; it must be above 0", p.x, p.y, s)))
        }
    }
    fn way(&mut self, p: Vec2) -> Result<Vec2, E> {
        let a = (self.angle)(p)?;
        if a.is_finite() {
            Ok(Vec2::new(a.cos(), a.sin()))
        } else {
            Err((self.bad)(format!("the angle at vec2({}, {}) is {}", p.x, p.y, a)))
        }
    }
}

/// `shape`'s inside hatched with lines that run as `angle` says, `spacing`
/// apart, both given at each point; `bad` makes an error of a message.
/// The lines come as they're grown: `finish` jitters and bows them, as
/// `options` say, into a path (apart, so the field's functions are done
/// with before `rng` is taken).
pub fn flow_lines<E>(
    shape: &StrokePath,
    options: &FlowOptions,
    spacing: &mut dyn FnMut(Vec2) -> Result<f32, E>,
    angle: &mut dyn FnMut(Vec2) -> Result<f32, E>,
    bad: &dyn Fn(String) -> E,
) -> Result<Vec<Vec<Vec2>>, E> {
    let region = if options.inset > 0.0 {
        Region::new(&path_ops::offset(shape, -options.inset, options.fill_rule, Join::Round, Cap::Round), FillRule::NonZero)
    } else {
        Region::new(shape, options.fill_rule)
    };
    let Some((min, max)) = region.bounds() else { return Ok(Vec::new()) };
    let mut field = Field { spacing, angle, bad };

    // The finest spacing, near enough: the grid's cells and where seeds
    // are tried when the lines leave room.
    let mut finest = f32::MAX;
    let mut lattice: Vec<Vec2> = Vec::new();
    const SAMPLES: usize = 16;
    for i in 0..SAMPLES {
        for j in 0..SAMPLES {
            let p = min + (max - min) * Vec2::new((i as f32 + 0.5) / SAMPLES as f32, (j as f32 + 0.5) / SAMPLES as f32);
            if region.contains(p) {
                finest = finest.min(field.spacing(p)?);
            }
        }
    }
    if finest == f32::MAX {
        finest = field.spacing((min + max) / 2.0)?;
    }
    let size = max - min;
    if (size.x / finest) * (size.y / finest) > 1e7 {
        return Err((field.bad)(format!("a spacing of {} is too fine for a shape {} by {}", finest, size.x, size.y)));
    }
    let centre = (min + max) / 2.0;
    let (across, down) = ((size.x / finest).ceil() as usize + 1, (size.y / finest).ceil() as usize + 1);
    for i in 0..across {
        for j in 0..down {
            lattice.push(min + Vec2::new(i as f32, j as f32) * finest);
        }
    }
    // From the middle out, so the lines spread from it.
    lattice.sort_by(|a, b| a.distance_squared(centre).total_cmp(&b.distance_squared(centre)));

    let mut grid = Grid { cell: finest.max(0.05), cells: HashMap::new(), marks: Vec::new() };
    let mut lines: Vec<Vec<Vec2>> = Vec::new();
    let mut queue: VecDeque<usize> = VecDeque::new();
    let mut next_seed = 0;
    loop {
        // Seeds beside the lines made so far, then wherever room is left.
        let seed = if let Some(&line) = queue.front() {
            queue.pop_front();
            let points = lines[line].clone();
            let mut gone = 0.0;
            let mut next_at = 0.0;
            for k in 0..points.len() {
                if k > 0 {
                    gone += points[k].distance(points[k - 1]);
                }
                if gone < next_at {
                    continue;
                }
                let p = points[k];
                let d = field.spacing(p)?;
                next_at = gone + d / 2.0;
                let tangent = (points[(k + 1).min(points.len() - 1)] - points[k.saturating_sub(1)]).normalize_or_zero();
                let normal = Vec2::new(-tangent.y, tangent.x);
                for side in [1.0, -1.0] {
                    let q = p + normal * d * side;
                    if let Some(made) = grow(q, &region, &mut field, &mut grid, lines.len())? {
                        lines.push(made);
                        queue.push_back(lines.len() - 1);
                    }
                }
            }
            continue;
        } else {
            let mut found = None;
            while next_seed < lattice.len() {
                let p = lattice[next_seed];
                next_seed += 1;
                if let Some(made) = grow(p, &region, &mut field, &mut grid, lines.len())? {
                    found = Some(made);
                    break;
                }
            }
            found
        };
        match seed {
            Some(made) => {
                lines.push(made);
                queue.push_back(lines.len() - 1);
            }
            None => break,
        }
        if grid.marks.len() > MAX_POINTS {
            return Err((field.bad)("too many lines: make the spacing wider".to_string()));
        }
    }

    Ok(lines)
}

/// Flow lines as a path, each line a stroke, thinned where they run
/// straight and jittered and bowed as `options` say.
pub fn finish(lines: Vec<Vec<Vec2>>, options: &FlowOptions, rng: &mut dyn RngCore) -> StrokePath {
    let mut hatching = StrokePath::new();
    for line in lines {
        let line = finish_line(line, options, rng);
        let Some(first) = line.first() else { continue };
        hatching = hatching.move_to(first.x, first.y);
        for p in &line[1..] {
            hatching = hatching.line_to(p.x, p.y);
        }
    }
    hatching
}

/// A line grown both ways from `seed`, or `None` if there's no room for
/// one there.
fn grow<E>(seed: Vec2, region: &Region, field: &mut Field<E>, grid: &mut Grid, line: usize) -> Result<Option<Vec<Vec2>>, E> {
    if !region.contains(seed) {
        return Ok(None);
    }
    let d = field.spacing(seed)?;
    if grid.near(seed, d * 0.99, line, 0.0) {
        return Ok(None);
    }
    let first = grid.marks.len();
    grid.add(seed, line, 0.0);
    let start = field.way(seed)?;
    let mut halves = Vec::new();
    for sign in [1.0, -1.0] {
        let mut points = Vec::new();
        let (mut p, mut way, mut along) = (seed, start * sign, 0.0);
        // The spacing where the line has got to, kept from when it was
        // asked for the step before.
        let mut here = d;
        loop {
            let d = here;
            let step = (d * 0.25).clamp(0.05, 8.0);
            // The way at the middle of the step, turned to go on as the
            // line was going.
            let mut mid = field.way(p + way * step / 2.0)?;
            if mid.dot(way) < 0.0 {
                mid = -mid;
            }
            let q = p + mid * step;
            if !region.contains(q) {
                // On to the outline.
                let (mut inside, mut outside) = (p, q);
                for _ in 0..12 {
                    let m = (inside + outside) / 2.0;
                    if region.contains(m) {
                        inside = m;
                    } else {
                        outside = m;
                    }
                }
                if inside.distance(p) > 1e-4 {
                    points.push(inside);
                }
                break;
            }
            along += step * sign;
            here = field.spacing(q)?;
            if grid.near(q, here * 0.5, line, along) || points.len() > MAX_POINTS / 8 {
                break;
            }
            // Back where it started: a closed loop.
            if (along.abs() > 2.0 * d) && q.distance(seed) < step {
                break;
            }
            grid.add(q, line, along);
            points.push(q);
            p = q;
            way = mid;
        }
        halves.push(points);
    }
    let mut points: Vec<Vec2> = halves.pop().expect("two halves").into_iter().rev().collect();
    points.push(seed);
    points.extend(halves.pop().expect("two halves"));
    let length: f32 = points.windows(2).map(|w| w[0].distance(w[1])).sum();
    if points.len() < 2 || length < d * MIN_LINE {
        grid.truncate(first);
        return Ok(None);
    }
    Ok(Some(points))
}

/// A line's points thinned where it runs straight, its ends jittered and
/// its course bowed as `options` say.
fn finish_line(points: Vec<Vec2>, options: &FlowOptions, rng: &mut dyn RngCore) -> Vec<Vec2> {
    let mut points = simplify(&points, 0.02);
    let n = points.len();
    if n < 2 {
        return points;
    }
    if options.bow > 0.0 {
        let bend = rng.random_range(-options.bow..=options.bow);
        let length: f32 = points.windows(2).map(|w| w[0].distance(w[1])).sum();
        let mut gone = 0.0;
        let original = points.clone();
        for k in 0..n {
            if k > 0 {
                gone += original[k].distance(original[k - 1]);
            }
            let tangent = (original[(k + 1).min(n - 1)] - original[k.saturating_sub(1)]).normalize_or_zero();
            let normal = Vec2::new(-tangent.y, tangent.x);
            points[k] = original[k] + normal * bend * (std::f32::consts::PI * gone / length.max(1e-6)).sin();
        }
    }
    let r = options.roughness;
    if r > 0.0 {
        for k in [0, n - 1] {
            let other = if k == 0 { points[1] } else { points[n - 2] };
            let along = (points[k] - other).normalize_or_zero();
            let across = Vec2::new(-along.y, along.x);
            points[k] += along * rng.random_range(-r..=r) + across * (rng.random_range(-r..=r) / 2.0);
        }
    }
    points
}

/// `points` with those within `tolerance` of the line between their
/// neighbours left out (Douglas and Peucker).
fn simplify(points: &[Vec2], tolerance: f32) -> Vec<Vec2> {
    if points.len() < 3 {
        return points.to_vec();
    }
    let mut keep = vec![false; points.len()];
    keep[0] = true;
    keep[points.len() - 1] = true;
    let mut stack = vec![(0, points.len() - 1)];
    while let Some((a, b)) = stack.pop() {
        let (p, q) = (points[a], points[b]);
        let chord = q - p;
        let length = chord.length();
        let (mut far, mut farthest) = (0.0, a);
        for (k, &x) in points.iter().enumerate().take(b).skip(a + 1) {
            let off = if length > 0.0 { chord.perp_dot(x - p).abs() / length } else { x.distance(p) };
            if off > far {
                far = off;
                farthest = k;
            }
        }
        if far > tolerance {
            keep[farthest] = true;
            stack.push((a, farthest));
            stack.push((farthest, b));
        }
    }
    points.iter().zip(keep).filter(|(_, k)| *k).map(|(p, _)| *p).collect()
}

#[cfg(test)]
mod tests {
    use super::*;
    use rand::SeedableRng;
    use rand::rngs::StdRng;

    fn options() -> FlowOptions {
        FlowOptions { roughness: 0.0, bow: 0.0, inset: 0.0, fill_rule: FillRule::Holes }
    }

    fn lines(path: &StrokePath, spacing: &mut dyn FnMut(Vec2) -> Result<f32, String>, angle: &mut dyn FnMut(Vec2) -> Result<f32, String>) -> Vec<Vec<Vec2>> {
        let hatching = finish(flow_lines(path, &options(), spacing, angle, &|m| m).unwrap(), &options(), &mut StdRng::seed_from_u64(1));
        hatching.flattened(0.01).into_iter().map(|(p, _)| p).collect()
    }

    #[test]
    fn a_constant_field_makes_even_straight_lines() {
        let square = StrokePath::rectangle(Vec2::ZERO, 40.0, 40.0);
        let lines = lines(&square, &mut |_| Ok(4.0), &mut |_| Ok(0.0));
        // About 40 / 4 of them across, level, each reaching both sides.
        assert!((9..=11).contains(&lines.len()), "{}", lines.len());
        for line in &lines {
            assert!(line.iter().all(|p| (p.y - line[0].y).abs() < 1e-3));
            let (a, b) = (line[0].x.min(line[line.len() - 1].x), line[0].x.max(line[line.len() - 1].x));
            assert!(a < -19.5 && b > 19.5, "{} to {}", a, b);
        }
    }

    #[test]
    fn lines_follow_a_turning_field_and_keep_apart() {
        // Round a centre: rings.
        let disc = StrokePath::circle(Vec2::ZERO, 30.0);
        let lines = lines(&disc, &mut |_| Ok(3.0), &mut |p| Ok(p.y.atan2(p.x) + std::f32::consts::FRAC_PI_2));
        assert!(!lines.is_empty());
        let points: Vec<(usize, Vec2)> = lines.iter().enumerate().flat_map(|(i, l)| l.iter().map(move |p| (i, *p))).collect();
        for line in &lines {
            // Each stays near one radius.
            let r0 = line[0].length();
            assert!(line.iter().all(|p| (p.length() - r0).abs() < 1.5), "a ring strays");
        }
        // No two lines closer than a third of the spacing.
        for (i, p) in &points {
            assert!(points.iter().all(|(j, q)| i == j || p.distance(*q) > 1.0));
        }
    }

    #[test]
    fn spacing_can_change_across_a_shape() {
        let square = StrokePath::rectangle(Vec2::new(50.0, 0.0), 100.0, 40.0);
        // Lines run down, closer on the left.
        let lines = lines(&square, &mut |p| Ok(2.0 + p.x / 10.0), &mut |_| Ok(std::f32::consts::FRAC_PI_2));
        let left = lines.iter().filter(|l| l[0].x < 50.0).count();
        let right = lines.len() - left;
        assert!(left > 2 * right, "{} left, {} right", left, right);
    }

    #[test]
    fn bad_spacing_is_an_error() {
        let square = StrokePath::rectangle(Vec2::ZERO, 10.0, 10.0);
        let err = flow_lines(&square, &options(), &mut |_| Ok(0.0), &mut |_| Ok(0.0), &|m| m).unwrap_err();
        assert!(err.contains("above 0"), "{}", err);
    }
}
