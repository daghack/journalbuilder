//! What's done to paths as shapes and as lines: union, intersection and
//! difference of the shapes they enclose, and moving their outlines out or
//! in (with i_overlay); measuring along them; the parts of an outline that
//! face a way; and bending them point by point.
//!
//! Shapes are a path's subpaths as rings, as hatching and erasing take
//! them (open ones closed back to their start), inside as a fill rule says.
//! Curves are flattened to lines within a tenth of a unit first (closer for
//! a glyph's own paths, which are drawn many times larger: see
//! `region_within`), and what comes out is closed lines.

use i_overlay::core::fill_rule::FillRule as Fill;
use i_overlay::core::overlay_rule::OverlayRule;
use i_overlay::float::overlay::{FloatOverlay, OverlayOptions};
use i_overlay::float::simplify::SimplifyShape;
use i_overlay::float::slice::FloatSlice;
use i_overlay::mesh::float::outline::offset::OutlineOffset;
use i_overlay::mesh::float::stroke::offset::StrokeOffset;
use i_overlay::mesh::float::style::{LineCap, LineJoin, OutlineStyle, StrokeStyle};
use parry2d::math::Vec2;

use super::hatch::FillRule;
use super::paths::{PathCmd, StrokePath};

/// How far curves may stray from the lines they're flattened to, in a path
/// in canvas units: a tenth of a pixel.
const TOLERANCE: f32 = 0.1;

/// How far they may in a glyph's own path, before the glyph is placed: a
/// tenth of a pixel in a glyph set at 1000 (a font size is 2 glyph units).
pub(crate) const GLYPH_TOLERANCE: f32 = 2e-4;

pub(crate) type Point = [f64; 2];
pub(crate) type Shapes = Vec<Vec<Vec<Point>>>;

/// Shapes as OGC wants them: each hole a contour of its own, never joined
/// to its outline by a slit (which a stroke along the outline would draw).
fn ogc() -> OverlayOptions<f64> {
    OverlayOptions::ogc()
}

/// The shapes `contours` make under `fill`, none overlapping another.
pub(crate) fn simplify(contours: &[Vec<Point>], fill: Fill) -> Shapes {
    contours.simplify_shape_custom(fill, ogc(), Default::default())
}

/// A boolean operation on two paths' shapes.
#[derive(Clone, Copy, Debug, PartialEq)]
pub enum BoolOp {
    Union,
    Intersect,
    Subtract,
}

/// How an offset outline turns a corner.
#[derive(Clone, Copy, Debug, PartialEq)]
pub enum Join {
    Round,
    Miter,
    Bevel,
}

impl Join {
    pub const NAMES: [&'static str; 3] = ["round", "miter", "bevel"];
    pub fn from_name(name: &str) -> Option<Self> {
        match name {
            "round" => Some(Join::Round),
            "miter" => Some(Join::Miter),
            "bevel" => Some(Join::Bevel),
            _ => None,
        }
    }
    fn line_join(self) -> LineJoin<f64> {
        match self {
            Join::Round => LineJoin::Round(0.1),
            Join::Miter => LineJoin::Miter(0.05 * std::f64::consts::PI),
            Join::Bevel => LineJoin::Bevel,
        }
    }
}

/// How an open line's band ends.
#[derive(Clone, Copy, Debug, PartialEq)]
pub enum Cap {
    Round,
    Flat,
    Square,
}

impl Cap {
    pub const NAMES: [&'static str; 3] = ["round", "flat", "square"];
    pub fn from_name(name: &str) -> Option<Self> {
        match name {
            "round" => Some(Cap::Round),
            "flat" => Some(Cap::Flat),
            "square" => Some(Cap::Square),
            _ => None,
        }
    }
    fn line_cap(self) -> LineCap<Point> {
        match self {
            Cap::Round => LineCap::Round(0.1),
            Cap::Flat => LineCap::Butt,
            Cap::Square => LineCap::Square,
        }
    }
}

fn point(p: Vec2) -> Point {
    [p.x as f64, p.y as f64]
}

/// Each subpath as a ring of points within `tolerance` of its curves, and
/// whether it was open.
fn rings(path: &StrokePath, tolerance: f32) -> Vec<(Vec<Point>, bool)> {
    path.flattened(tolerance).into_iter()
        .filter(|(points, _)| points.len() >= 2)
        .map(|(points, closed)| (points.into_iter().map(point).collect(), !closed))
        .collect()
}

/// The shapes a path's rings make under `rule`, as i_overlay gives them:
/// each an outline and its holes, none overlapping another, within
/// `tolerance` of its curves.
fn shapes(path: &StrokePath, rule: FillRule, tolerance: f32) -> Shapes {
    let rings: Vec<Vec<Point>> = rings(path, tolerance).into_iter().map(|(ring, _)| ring).filter(|ring| ring.len() >= 3).collect();
    match rule {
        FillRule::EvenOdd => simplify(&rings, Fill::EvenOdd),
        FillRule::NonZero => simplify(&rings, Fill::NonZero),
        // Each ring filled all over, then where they overlap left out.
        FillRule::Holes => {
            let filled: Vec<Vec<Point>> = rings.iter()
                .flat_map(|ring| simplify(std::slice::from_ref(ring), Fill::NonZero))
                .flatten()
                .collect();
            simplify(&filled, Fill::EvenOdd)
        }
    }
}

/// `path`'s inside under `rule` as closed rings, inside by the nonzero
/// rule (outlines one way round, holes the other): every subpath closed,
/// none crossing another.
pub fn region(path: &StrokePath, rule: FillRule) -> StrokePath {
    region_within(path, rule, TOLERANCE)
}

/// `region`, its lines within `tolerance` of the path's curves: for paths
/// that aren't in canvas units, as a glyph's own aren't (`GLYPH_TOLERANCE`).
pub fn region_within(path: &StrokePath, rule: FillRule, tolerance: f32) -> StrokePath {
    to_path(shapes(path, rule, tolerance))
}

/// The shapes rings cover together, each ring filled all over whichever
/// way round it runs, as closed lines (as `region` gives them).
pub fn union_of(rings: &[Vec<Vec2>]) -> StrokePath {
    let contours: Vec<Vec<Point>> = rings.iter().filter(|r| r.len() >= 3).map(|r| {
        let mut ring: Vec<Point> = r.iter().map(|&p| point(p)).collect();
        // All wound one way, so the nonzero rule fills each.
        let area: f64 = (0..ring.len()).map(|i| {
            let (a, b) = (ring[i], ring[(i + 1) % ring.len()]);
            a[0] * b[1] - b[0] * a[1]
        }).sum();
        if area < 0.0 {
            ring.reverse();
        }
        ring
    }).collect();
    to_path(simplify(&contours, Fill::NonZero))
}

/// The path in dashes, `dash` long and `gap` apart, along each subpath
/// from its start (a closed one round to its start again); with `fit`,
/// each subpath's dashes and gaps are stretched alike so it starts and
/// ends on a whole dash. Curves are followed to within TOLERANCE.
pub fn dashed(path: &StrokePath, dash: f32, gap: f32, fit: bool) -> StrokePath {
    let mut commands = Vec::new();
    for (mut points, closed) in path.flattened(TOLERANCE) {
        if closed && let Some(&first) = points.first() {
            points.push(first);
        }
        if points.len() < 2 {
            continue;
        }
        let mut along = vec![0.0f32];
        for w in points.windows(2) {
            along.push(along[along.len() - 1] + (w[1] - w[0]).length());
        }
        let total = along[along.len() - 1];
        if total <= 0.0 {
            continue;
        }
        let (dash, gap) = if fit && total > dash {
            let n = ((total + gap) / (dash + gap)).round().max(1.0);
            let stretch = total / (n * dash + (n - 1.0) * gap);
            (dash * stretch, gap * stretch)
        } else {
            (dash, gap)
        };
        let at = |d: f32| -> (usize, Vec2) {
            let k = along.partition_point(|&a| a <= d).clamp(1, points.len() - 1);
            let (a, b) = (along[k - 1], along[k]);
            let t = if b > a { (d - a) / (b - a) } else { 0.0 };
            (k, points[k - 1] + (points[k] - points[k - 1]) * t.clamp(0.0, 1.0))
        };
        let mut start = 0.0f32;
        while start < total - 1e-4 {
            let end = (start + dash).min(total);
            let (k0, p0) = at(start);
            let (k1, p1) = at(end);
            commands.push(PathCmd::MoveTo(p0.x, p0.y));
            for p in &points[k0..k1] {
                commands.push(PathCmd::LineTo(p.x, p.y));
            }
            commands.push(PathCmd::LineTo(p1.x, p1.y));
            start += dash + gap.max(1e-4);
        }
    }
    StrokePath::from_commands(commands)
}

/// The faces a path's lines part the page into: every region its lines
/// close all round (lines that end inside one don't part it), each as a
/// path of closed lines (its outline, and its holes), none smaller than
/// `min_area`. They come outward from the middle of the drawing, those
/// about as far out clockwise from the top: every other petal of a rose
/// is every other face of its ring.
pub fn faces(path: &StrokePath, min_area: f32) -> Vec<StrokePath> {
    let lines: Vec<Vec<Point>> = path.flattened(TOLERANCE).into_iter()
        .filter(|(points, _)| points.len() >= 2)
        .map(|(mut points, mut closed)| {
            // A circle goes round twice, the second time as a polygon, to
            // close cleanly under a brush: once round is enough here.
            if let Some(back) = (2..points.len()).find(|&k| (points[k] - points[0]).length() < 1e-3) {
                points.truncate(back);
                closed = true;
            }
            let mut line: Vec<Point> = points.into_iter().map(point).collect();
            if closed {
                line.push(line[0]);
            }
            line
        })
        .collect();
    let all = || lines.iter().flatten();
    let (Some(x0), Some(x1)) = (all().map(|p| p[0]).reduce(f64::min), all().map(|p| p[0]).reduce(f64::max)) else { return Vec::new() };
    let (y0, y1) = (all().map(|p| p[1]).fold(f64::MAX, f64::min), all().map(|p| p[1]).fold(f64::MIN, f64::max));
    // A frame round it all, cut up by the lines: the faces are the pieces
    // that don't reach the frame.
    let margin = (x1 - x0 + y1 - y0) * 0.05 + 1.0;
    let frame = vec![[x0 - margin, y0 - margin], [x0 - margin, y1 + margin], [x1 + margin, y1 + margin], [x1 + margin, y0 - margin]];
    let pieces = frame.slice_custom_by(&lines, Fill::NonZero, ogc(), Default::default());
    let inside = |shape: &Vec<Vec<Point>>| shape.first().is_some_and(|outline| outline.iter().all(|p| {
        p[0] > x0 - margin * 0.5 && p[0] < x1 + margin * 0.5 && p[1] > y0 - margin * 0.5 && p[1] < y1 + margin * 0.5
    }));
    let middle = [(x0 + x1) / 2.0, (y0 + y1) / 2.0];
    let mut faces: Vec<(f64, f64, Vec<Vec<Point>>)> = pieces.into_iter()
        .filter(inside)
        .filter(|shape| shape.iter().map(|ring| signed_area(ring)).sum::<f64>().abs() >= min_area as f64)
        .map(|shape| {
            let c = centroid(&shape[0]);
            let (dx, dy) = (c[0] - middle[0], c[1] - middle[1]);
            // How far out: its middle's distance and its reach, so a ring
            // round a disc, centred alike, comes after it.
            let reach = shape[0].iter().map(|p| (p[0] - middle[0]).hypot(p[1] - middle[1])).fold(0.0, f64::max);
            // Clockwise from the top, y down.
            (dx.hypot(dy) + reach, dx.atan2(-dy).rem_euclid(std::f64::consts::TAU), shape)
        })
        .collect();
    faces.sort_by(|a, b| a.0.total_cmp(&b.0));
    // Those about as far out, a ring, clockwise from the top.
    let near = (x1 - x0 + y1 - y0) * 1e-3;
    let mut start = 0;
    while start < faces.len() {
        let end = (start..faces.len()).find(|&k| faces[k].0 - faces[start].0 > near).unwrap_or(faces.len());
        faces[start..end].sort_by(|a, b| a.1.total_cmp(&b.1));
        start = end;
    }
    faces.into_iter().map(|(_, _, shape)| to_path(vec![shape])).collect()
}

/// A ring's area, positive one way round and negative the other.
fn signed_area(ring: &[Point]) -> f64 {
    (0..ring.len()).map(|i| {
        let (a, b) = (ring[i], ring[(i + 1) % ring.len()]);
        a[0] * b[1] - b[0] * a[1]
    }).sum::<f64>() / 2.0
}

/// The middle of the area a ring encloses.
fn centroid(ring: &[Point]) -> Point {
    let area = signed_area(ring);
    if area.abs() < 1e-12 {
        let n = ring.len().max(1) as f64;
        return [ring.iter().map(|p| p[0]).sum::<f64>() / n, ring.iter().map(|p| p[1]).sum::<f64>() / n];
    }
    let (mut x, mut y) = (0.0, 0.0);
    for i in 0..ring.len() {
        let (a, b) = (ring[i], ring[(i + 1) % ring.len()]);
        let cross = a[0] * b[1] - b[0] * a[1];
        x += (a[0] + b[0]) * cross;
        y += (a[1] + b[1]) * cross;
    }
    [x / (6.0 * area), y / (6.0 * area)]
}

/// Shapes as a path of closed lines.
pub(crate) fn to_path(shapes: Shapes) -> StrokePath {
    let mut commands = Vec::new();
    for contour in shapes.into_iter().flatten() {
        let Some(first) = contour.first() else { continue };
        commands.push(PathCmd::MoveTo(first[0] as f32, first[1] as f32));
        commands.extend(contour[1..].iter().map(|p| PathCmd::LineTo(p[0] as f32, p[1] as f32)));
        commands.push(PathCmd::ClosePath);
    }
    StrokePath::from_commands(commands)
}

/// `a`'s shapes with `b`'s, each inside as `rule` says.
pub fn boolean(a: &StrokePath, b: &StrokePath, op: BoolOp, rule: FillRule) -> StrokePath {
    let (a, b) = (shapes(a, rule, TOLERANCE), shapes(b, rule, TOLERANCE));
    let rule = match op {
        BoolOp::Union => OverlayRule::Union,
        BoolOp::Intersect => OverlayRule::Intersect,
        BoolOp::Subtract => OverlayRule::Difference,
    };
    to_path(FloatOverlay::with_subj_and_clip_custom(&a, &b, ogc(), Default::default()).overlay(rule, Fill::NonZero))
}

/// `path`'s closed subpaths' shapes (inside as `rule` says) grown by `d`,
/// or shrunk by it if it's negative, and its open subpaths made bands `d`
/// out to either side: one shape of them all.
pub fn offset(path: &StrokePath, d: f32, rule: FillRule, join: Join, cap: Cap) -> StrokePath {
    Offsetter::new(path, rule).by(d, join, cap)
}

/// A path made ready to be `offset`, by as many distances as it's asked to
/// be.
pub struct Offsetter {
    /// Its closed subpaths' shapes, and its open subpaths.
    shapes: Shapes,
    lines: Vec<Vec<Point>>,
}

impl Offsetter {
    pub fn new(path: &StrokePath, rule: FillRule) -> Self {
        let closed = StrokePath::from_commands(path.subpaths().into_iter().filter(|p| is_closed(p)).flat_map(|p| p.commands().to_vec()).collect());
        Offsetter { shapes: shapes(&closed, rule, TOLERANCE), lines: rings(path, TOLERANCE).into_iter().filter(|(_, open)| *open).map(|(line, _)| line).collect() }
    }

    /// The path as `offset` gives it.
    pub fn by(&self, d: f32, join: Join, cap: Cap) -> StrokePath {
        let mut out: Shapes = if self.shapes.is_empty() || d == 0.0 {
            self.shapes.clone()
        } else {
            self.shapes.outline_custom(&OutlineStyle::new(d as f64).line_join(join.line_join()), ogc())
        };
        if d != 0.0 {
            for line in &self.lines {
                let style = StrokeStyle::new(2.0 * d.abs() as f64).line_join(join.line_join()).start_cap(cap.line_cap()).end_cap(cap.line_cap());
                out.extend(line.stroke_custom(style, false, ogc()));
            }
        }
        let all: Vec<Vec<Point>> = out.into_iter().flatten().collect();
        to_path(simplify(&all, Fill::NonZero))
    }
}

/// Whether a subpath ends by closing.
fn is_closed(subpath: &StrokePath) -> bool {
    subpath.commands().last().is_some_and(|cmd| matches!(cmd, PathCmd::ClosePath))
}

/// The point `distance` along `path` (its subpaths in turn, closing lines
/// included, as `StrokePath::length` measures it), and the way it runs
/// there: the nearest end past either end. `None` for an empty path.
pub fn point_at(path: &StrokePath, distance: f32) -> Option<(Vec2, Vec2)> {
    let mut last = None;
    let mut gone = 0.0;
    for (mut points, closed) in path.flattened(TOLERANCE) {
        if closed && let Some(&first) = points.first() {
            points.push(first);
        }
        for w in points.windows(2) {
            let length = w[0].distance(w[1]);
            if length <= 0.0 {
                continue;
            }
            let way = (w[1] - w[0]) / length;
            if distance <= gone + length {
                let t = ((distance - gone) / length).clamp(0.0, 1.0);
                return Some((w[0].lerp(w[1], t), way));
            }
            gone += length;
            last = Some((w[1], way));
        }
    }
    last.or_else(|| path.flattened(TOLERANCE).first().and_then(|(points, _)| points.first()).map(|&p| (p, Vec2::X)))
}

/// The part of `path` from `from` along it to `to` (as `point_at`
/// measures), as lines: one subpath, or more where it runs over the end of
/// one of `path`'s subpaths into the next.
pub fn piece(path: &StrokePath, from: f32, to: f32) -> StrokePath {
    let mut commands = Vec::new();
    let mut gone = 0.0;
    for (mut points, closed) in path.flattened(TOLERANCE) {
        if closed && let Some(&first) = points.first() {
            points.push(first);
        }
        let mut drawing = false;
        for w in points.windows(2) {
            let length = w[0].distance(w[1]);
            let (a, b) = (gone, gone + length);
            gone = b;
            if b < from || a > to || length <= 0.0 {
                continue;
            }
            let start = w[0].lerp(w[1], ((from - a) / length).clamp(0.0, 1.0));
            let end = w[0].lerp(w[1], ((to - a) / length).clamp(0.0, 1.0));
            if !drawing {
                commands.push(PathCmd::MoveTo(start.x, start.y));
                drawing = true;
            }
            commands.push(PathCmd::LineTo(end.x, end.y));
        }
    }
    StrokePath::from_commands(commands)
}

/// The parts of `path`'s outline that face `toward`: those whose outward
/// side is within `spread` of it. A ring's outside is the side away from
/// what it encloses; an open subpath's is as if it were closed back to its
/// start. The parts are lines, each kept part a subpath.
pub fn facing(path: &StrokePath, toward: Vec2, spread: f32) -> StrokePath {
    let toward = toward.normalize_or_zero();
    let least = spread.cos();
    let mut commands = Vec::new();
    for (points, closed) in path.flattened(TOLERANCE) {
        let n = points.len();
        if n < 2 {
            continue;
        }
        // Clockwise on the page (y down) when this is positive.
        let winding: f32 = (0..n).map(|i| {
            let (a, b) = (points[i], points[(i + 1) % n]);
            a.x * b.y - b.x * a.y
        }).sum();
        let segments = if closed { n } else { n - 1 };
        let faces = |i: usize| {
            let (a, b) = (points[i], points[(i + 1) % n]);
            let way = (b - a).normalize_or_zero();
            let outward = if winding >= 0.0 { Vec2::new(way.y, -way.x) } else { Vec2::new(-way.y, way.x) };
            way != Vec2::ZERO && outward.dot(toward) >= least
        };
        let kept: Vec<bool> = (0..segments).map(faces).collect();
        if kept.iter().all(|&k| k) && closed {
            commands.push(PathCmd::MoveTo(points[0].x, points[0].y));
            commands.extend(points[1..].iter().map(|p| PathCmd::LineTo(p.x, p.y)));
            commands.push(PathCmd::ClosePath);
            continue;
        }
        // Runs of kept segments; on a ring, one running over its start is
        // one run.
        let start = if closed { kept.iter().position(|&k| !k).map_or(0, |i| i + 1) } else { 0 };
        let mut run: Vec<Vec2> = Vec::new();
        let flush = |run: &mut Vec<Vec2>, commands: &mut Vec<PathCmd>| {
            if run.len() >= 2 {
                commands.push(PathCmd::MoveTo(run[0].x, run[0].y));
                commands.extend(run[1..].iter().map(|p| PathCmd::LineTo(p.x, p.y)));
            }
            run.clear();
        };
        for k in 0..segments {
            let i = (start + k) % segments;
            if kept[i] {
                if run.is_empty() {
                    run.push(points[i]);
                }
                run.push(points[(i + 1) % n]);
            } else {
                flush(&mut run, &mut commands);
            }
        }
        flush(&mut run, &mut commands);
    }
    StrokePath::from_commands(commands)
}

/// `path` as lines at most `step` long, each point put where `f` takes it:
/// straight lines bend as curves do. A closed subpath stays closed.
pub fn warp<E>(path: &StrokePath, step: f32, mut f: impl FnMut(Vec2) -> Result<Vec2, E>) -> Result<StrokePath, E> {
    let step = step.max(1e-3);
    let mut commands = Vec::new();
    for (mut points, closed) in path.flattened(TOLERANCE) {
        let Some(&first) = points.first() else { continue };
        if closed {
            points.push(first);
        }
        let start = f(first)?;
        commands.push(PathCmd::MoveTo(start.x, start.y));
        let last = points.len() - 1;
        for i in 0..last {
            let (a, b) = (points[i], points[i + 1]);
            let pieces = ((a.distance(b) / step).ceil() as usize).clamp(1, 100_000);
            // The last point back at the start is the close.
            let end = if closed && i + 1 == last { pieces - 1 } else { pieces };
            for k in 1..=end {
                let p = f(a.lerp(b, k as f32 / pieces as f32))?;
                commands.push(PathCmd::LineTo(p.x, p.y));
            }
        }
        if closed {
            commands.push(PathCmd::ClosePath);
        }
    }
    Ok(StrokePath::from_commands(commands))
}

#[cfg(test)]
mod tests {
    use super::*;

    fn square(x: f32, y: f32, side: f32) -> StrokePath {
        StrokePath::rectangle(Vec2::new(x, y), side, side)
    }

    fn area(path: &StrokePath) -> f32 {
        path.flattened(TOLERANCE).iter().map(|(p, _)| {
            let n = p.len();
            (0..n).map(|i| p[i].x * p[(i + 1) % n].y - p[(i + 1) % n].x * p[i].y).sum::<f32>() / 2.0
        }).sum::<f32>().abs()
    }

    #[test]
    fn dashes_go_along_and_fit_whole() {
        let line = StrokePath::line(Vec2::new(0.0, 0.0), Vec2::new(100.0, 0.0));
        let plain = dashed(&line, 10.0, 5.0, false);
        assert_eq!(plain.subpaths().len(), 7, "0-10, 15-25, ... 90-100");
        let fitted = dashed(&StrokePath::line(Vec2::new(0.0, 0.0), Vec2::new(103.0, 0.0)), 10.0, 5.0, true);
        let mut last = 0.0f32;
        fitted.for_each_point(|p| last = last.max(p.x));
        assert!((last - 103.0).abs() < 1e-3, "fitted dashes end on the end");
    }

    #[test]
    fn lines_part_the_page_into_faces() {
        // A square with a cross through it: four faces, the cross's ends
        // past the square parting nothing more.
        let mut drawing = square(0.0, 0.0, 10.0);
        drawing.append(StrokePath::line(Vec2::new(-8.0, 0.0), Vec2::new(8.0, 0.0)));
        drawing.append(StrokePath::line(Vec2::new(0.0, -8.0), Vec2::new(0.0, 8.0)));
        let cells = faces(&drawing, 0.01);
        assert_eq!(cells.len(), 4);
        for cell in &cells {
            assert!((area(cell) - 25.0).abs() < 0.01);
        }
        // A circle is one face, however it goes round; a ring in it two.
        let mut target = StrokePath::circle(Vec2::ZERO, 20.0);
        assert_eq!(faces(&target, 1.0).len(), 1);
        target.append(StrokePath::circle(Vec2::ZERO, 10.0));
        let rings = faces(&target, 1.0);
        assert_eq!(rings.len(), 2);
        // Outward from the middle: the disc, then the ring round it, with
        // the disc as its hole.
        assert_eq!(rings[1].subpaths().len(), 2);
        assert!(area(&rings[0]) < area(&rings[1]));
    }

    #[test]
    fn booleans_combine_shapes() {
        let (a, b) = (square(0.0, 0.0, 10.0), square(5.0, 0.0, 10.0));
        assert!((area(&boolean(&a, &b, BoolOp::Union, FillRule::Holes)) - 150.0).abs() < 0.5);
        assert!((area(&boolean(&a, &b, BoolOp::Intersect, FillRule::Holes)) - 50.0).abs() < 0.5);
        assert!((area(&boolean(&a, &b, BoolOp::Subtract, FillRule::Holes)) - 50.0).abs() < 0.5);
        // A union is one outline.
        assert_eq!(boolean(&a, &b, BoolOp::Union, FillRule::Holes).subpaths().len(), 1);
    }

    #[test]
    fn offsets_grow_and_shrink_shapes_and_band_lines() {
        let a = square(0.0, 0.0, 10.0);
        let grown = offset(&a, 2.0, FillRule::Holes, Join::Miter, Cap::Round);
        assert!((area(&grown) - 196.0).abs() < 1.0, "{}", area(&grown));
        let shrunk = offset(&a, -2.0, FillRule::Holes, Join::Miter, Cap::Round);
        assert!((area(&shrunk) - 36.0).abs() < 1.0, "{}", area(&shrunk));
        let band = offset(&StrokePath::line(Vec2::ZERO, Vec2::new(10.0, 0.0)), 1.0, FillRule::Holes, Join::Round, Cap::Flat);
        assert!((area(&band) - 20.0).abs() < 0.5, "{}", area(&band));
    }

    #[test]
    fn points_along_and_the_way_they_run() {
        let path = StrokePath::line(Vec2::ZERO, Vec2::new(10.0, 0.0)) + StrokePath::line(Vec2::new(0.0, 5.0), Vec2::new(0.0, 15.0));
        let (p, way) = point_at(&path, 4.0).unwrap();
        assert!(p.distance(Vec2::new(4.0, 0.0)) < 1e-4 && way.distance(Vec2::X) < 1e-4);
        let (p, way) = point_at(&path, 13.0).unwrap();
        assert!(p.distance(Vec2::new(0.0, 8.0)) < 1e-4 && way.distance(Vec2::Y) < 1e-4);
        assert!(point_at(&path, 100.0).unwrap().0.distance(Vec2::new(0.0, 15.0)) < 1e-4);
        assert!(point_at(&StrokePath::new(), 1.0).is_none());
    }

    #[test]
    fn facing_keeps_the_side_toward_a_way() {
        // Light from the left: a square's left side, whichever way it winds.
        let backwards = StrokePath::new().move_to(-5.0, -5.0).line_to(-5.0, 5.0).line_to(5.0, 5.0).line_to(5.0, -5.0).close_path();
        for path in [square(0.0, 0.0, 10.0), backwards] {
            let lit = facing(&path, Vec2::new(-1.0, 0.0), 0.5);
            let points: Vec<Vec2> = lit.flattened(TOLERANCE).into_iter().flat_map(|(p, _)| p).collect();
            assert!(!points.is_empty() && points.iter().all(|p| (p.x + 5.0).abs() < 1e-3), "{:?}", points);
        }
    }

    #[test]
    fn warping_bends_straight_lines() {
        let line = StrokePath::line(Vec2::ZERO, Vec2::new(10.0, 0.0));
        let bent = warp::<()>(&line, 1.0, |p| Ok(Vec2::new(p.x, p.x * p.x))).unwrap();
        let points: Vec<Vec2> = bent.flattened(TOLERANCE).into_iter().flat_map(|(p, _)| p).collect();
        assert_eq!(points.len(), 11);
        assert!(points.iter().all(|p| (p.y - p.x * p.x).abs() < 1e-3));
        let ring = warp::<()>(&square(0.0, 0.0, 4.0), 1.0, Ok).unwrap();
        assert!(is_closed(&ring) && (area(&ring) - 16.0).abs() < 1e-3);
    }
}
