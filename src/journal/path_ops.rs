//! What's done to paths as shapes and as lines: union, intersection and
//! difference of the shapes they enclose, and moving their outlines out or
//! in (with i_overlay); measuring along them; the parts of an outline that
//! face a way; and bending them point by point.
//!
//! Shapes are a path's subpaths as rings, as hatching and erasing take
//! them (open ones closed back to their start), inside as a fill rule says.
//! Curves are flattened to lines within a tenth of a unit first, and what
//! comes out is closed lines.

use i_overlay::core::fill_rule::FillRule as Fill;
use i_overlay::core::overlay_rule::OverlayRule;
use i_overlay::float::overlay::{FloatOverlay, OverlayOptions};
use i_overlay::float::simplify::SimplifyShape;
use i_overlay::mesh::float::outline::offset::OutlineOffset;
use i_overlay::mesh::float::stroke::offset::StrokeOffset;
use i_overlay::mesh::float::style::{LineCap, LineJoin, OutlineStyle, StrokeStyle};
use parry2d::math::Vec2;

use super::hatch::FillRule;
use super::paths::{PathCmd, StrokePath};

/// How far curves may stray from the lines they're flattened to.
const TOLERANCE: f32 = 0.1;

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

/// Each subpath as a ring of points, and whether it was open.
fn rings(path: &StrokePath) -> Vec<(Vec<Point>, bool)> {
    path.flattened(TOLERANCE).into_iter()
        .filter(|(points, _)| points.len() >= 2)
        .map(|(points, closed)| (points.into_iter().map(point).collect(), !closed))
        .collect()
}

/// The shapes a path's rings make under `rule`, as i_overlay gives them:
/// each an outline and its holes, none overlapping another.
fn shapes(path: &StrokePath, rule: FillRule) -> Shapes {
    let rings: Vec<Vec<Point>> = rings(path).into_iter().map(|(ring, _)| ring).filter(|ring| ring.len() >= 3).collect();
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
    let (a, b) = (shapes(a, rule), shapes(b, rule));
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
    let closed = StrokePath::from_commands(path.subpaths().into_iter().filter(|p| is_closed(p)).flat_map(|p| p.commands().to_vec()).collect());
    let mut out: Shapes = if closed.commands().is_empty() || d == 0.0 {
        shapes(&closed, rule)
    } else {
        shapes(&closed, rule).outline_custom(&OutlineStyle::new(d as f64).line_join(join.line_join()), ogc())
    };
    if d != 0.0 {
        for (line, open) in rings(path) {
            if !open {
                continue;
            }
            let style = StrokeStyle::new(2.0 * d.abs() as f64).line_join(join.line_join()).start_cap(cap.line_cap()).end_cap(cap.line_cap());
            out.extend(line.stroke_custom(style, false, ogc()));
        }
    }
    let all: Vec<Vec<Point>> = out.into_iter().flatten().collect();
    to_path(simplify(&all, Fill::NonZero))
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
