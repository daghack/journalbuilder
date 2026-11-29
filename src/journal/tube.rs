//! Smooth curves through points, and tubes: bands along a spine, as wide
//! at each point of it as they're asked to be.

use i_overlay::core::fill_rule::FillRule as Fill;
use parry2d::math::Vec2;

use super::path_ops::{simplify, to_path};
use super::paths::{PathCmd, StrokePath};

/// A smooth curve through `points`, each span a cubic (Catmull and Rom's,
/// uniform: the curve `shapes::curve` samples). Closed, it goes on round
/// from the last point to the first and closes.
pub fn curve_through(points: &[Vec2], closed: bool) -> StrokePath {
    let n = points.len();
    let Some(first) = points.first() else { return StrokePath::new() };
    let mut path = StrokePath::new().move_to(first.x, first.y);
    if n == 1 {
        return path;
    }
    let at = |k: isize| -> Vec2 {
        if closed {
            points[k.rem_euclid(n as isize) as usize]
        } else {
            points[k.clamp(0, n as isize - 1) as usize]
        }
    };
    let spans = if closed { n } else { n - 1 };
    for k in 0..spans as isize {
        let (p0, p1, p2, p3) = (at(k - 1), at(k), at(k + 1), at(k + 2));
        let (c1, c2) = (p1 + (p2 - p0) / 6.0, p2 - (p3 - p1) / 6.0);
        path = path.cubic_curve_to(c1.x, c1.y, c2.x, c2.y, p2.x, p2.y);
    }
    if closed {
        path = path.close_path();
    }
    path
}

/// A point of a spine, sampled: where it is, the span it's in (from the
/// spine's `span`-th point to the next) and how far through that span (0
/// to 1), and how far along the spine.
#[derive(Clone, Copy, Debug)]
pub struct Sample {
    pub at: Vec2,
    pub span: usize,
    pub t: f32,
    pub along: f32,
}

/// A spine sampled for a tube.
pub struct Spine {
    pub samples: Vec<Sample>,
    /// Whether it closes back round to its start.
    pub closed: bool,
    /// How many points it goes through: its start and each span's end
    /// (on a closed spine, the end back at the start isn't counted again).
    pub points: usize,
}

/// `spine`, a path of one subpath, sampled at most `step` apart, and its
/// curves to within a tenth of a unit. `None` if it's more than one
/// subpath or none.
pub fn sample(spine: &StrokePath, step: f32) -> Option<Spine> {
    let commands = spine.commands();
    if spine.substroke_count() != 1 {
        return None;
    }
    let mut samples: Vec<Sample> = Vec::new();
    let (mut start, mut current) = (Vec2::ZERO, Vec2::ZERO);
    let (mut span, mut along, mut closed) = (0, 0.0, false);
    for cmd in commands {
        if let PathCmd::MoveTo(x, y) = *cmd {
            start = Vec2::new(x, y);
            current = start;
            samples.push(Sample { at: start, span: 0, t: 0.0, along: 0.0 });
            continue;
        }
        if samples.is_empty() {
            samples.push(Sample { at: current, span: 0, t: 0.0, along: 0.0 });
        }
        if let PathCmd::ClosePath = cmd {
            closed = true;
            if current.distance(start) < 1e-4 {
                break;
            }
        }
        // An upper bound on its length, from its control points.
        let hull: f32 = std::iter::once(current).chain(cmd.points_within()).chain(matches!(cmd, PathCmd::ClosePath).then_some(start))
            .collect::<Vec<_>>().windows(2).map(|w| w[0].distance(w[1])).sum();
        let pieces = ((hull / step).ceil() as usize).clamp(1, 4000);
        for k in 1..=pieces {
            let t = k as f32 / pieces as f32;
            let Some(p) = cmd.interpolate(start, current, t) else { continue };
            along += p.distance(samples.last().expect("started").at);
            samples.push(Sample { at: p, span, t, along });
        }
        current = cmd.ending_point().unwrap_or(start);
        span += 1;
    }
    // A closed spine's last sample is its start again.
    if closed && samples.len() > 1 && samples[samples.len() - 1].at.distance(samples[0].at) < 1e-4 {
        samples.pop();
    }
    let points = if closed { span } else { span + 1 };
    Some(Spine { samples, closed, points })
}

/// A tube along points, each with the width it's to be there: closed
/// round if `closed`, its ends round if `round_caps` (otherwise square
/// across). Its outline is one shape (or more, where it's pinched to
/// nothing), wound clockwise on the page, holes the other way.
pub fn tube(points: &[(Vec2, f32)], closed: bool, round_caps: bool) -> StrokePath {
    let n = points.len();
    if n < 2 {
        return match points.first() {
            Some(&(at, w)) if round_caps && w > 0.0 => StrokePath::circle(at, w / 2.0),
            _ => StrokePath::new(),
        };
    }
    let next = |i: usize| if closed { (i + 1) % n } else { (i + 1).min(n - 1) };
    let previous = |i: usize| if closed { (i + n - 1) % n } else { i.saturating_sub(1) };
    let sides: Vec<(Vec2, Vec2)> = (0..n).map(|i| {
        let (at, w) = points[i];
        let tangent = (points[next(i)].0 - points[previous(i)].0).normalize_or_zero();
        let normal = Vec2::new(-tangent.y, tangent.x) * (w.max(0.0) / 2.0);
        (at + normal, at - normal)
    }).collect();
    let as_point = |p: Vec2| [p.x as f64, p.y as f64];
    let mut pieces: Vec<Vec<[f64; 2]>> = Vec::new();
    let quads = if closed { n } else { n - 1 };
    for i in 0..quads {
        let j = (i + 1) % n;
        let quad = vec![as_point(sides[i].0), as_point(sides[j].0), as_point(sides[j].1), as_point(sides[i].1)];
        // Each piece filled on its own first, so one turned inside out (on
        // the inside of a tight bend) adds to the tube rather than cutting
        // it.
        pieces.extend(simplify(&[quad], Fill::NonZero).into_iter().flatten());
    }
    let disc = |at: Vec2, w: f32| -> Vec<[f64; 2]> {
        // Sides within a twentieth of a unit of the circle.
        let r = w / 2.0;
        let count = ((std::f32::consts::PI / (1.0 - 0.05 / r.max(0.05)).acos()).ceil() as usize).clamp(12, 256);
        (0..count).map(|k| {
            let a = std::f32::consts::TAU * k as f32 / count as f32;
            as_point(at + Vec2::new(a.cos(), a.sin()) * r)
        }).collect()
    };
    // Round at corners of the spine, so the band doesn't narrow there.
    for i in 0..n {
        if !closed && (i == 0 || i == n - 1) {
            continue;
        }
        let (a, b) = ((points[i].0 - points[previous(i)].0).normalize_or_zero(), (points[next(i)].0 - points[i].0).normalize_or_zero());
        if a.dot(b) < 0.97 && points[i].1 > 0.0 {
            pieces.push(disc(points[i].0, points[i].1));
        }
    }
    if round_caps && !closed {
        for &(at, w) in [&points[0], &points[n - 1]] {
            if w > 0.0 {
                pieces.push(disc(at, w));
            }
        }
    }
    to_path(simplify(&pieces, Fill::NonZero))
}

#[cfg(test)]
mod tests {
    use super::*;

    fn area(path: &StrokePath) -> f32 {
        path.flattened(0.1).iter().map(|(p, _)| {
            let n = p.len();
            (0..n).map(|i| p[i].x * p[(i + 1) % n].y - p[(i + 1) % n].x * p[i].y).sum::<f32>() / 2.0
        }).sum::<f32>()
    }

    #[test]
    fn curves_go_through_their_points() {
        let points = [Vec2::new(0.0, 0.0), Vec2::new(10.0, 5.0), Vec2::new(20.0, 0.0), Vec2::new(30.0, 8.0)];
        let curve = curve_through(&points, false);
        let ends: Vec<Vec2> = curve.commands().iter().filter_map(|c| c.ending_point()).collect();
        assert_eq!(ends, points.to_vec());
        // The same curve shapes::curve samples: at the middle of the second
        // span, (p1 + p2) * 9/16 - (p0 + p3) / 16.
        let middle = curve.commands()[2].interpolate(Vec2::ZERO, points[1], 0.5).unwrap();
        let expected = (points[1] + points[2]) * (9.0 / 16.0) - (points[0] + points[3]) / 16.0;
        assert!(middle.distance(expected) < 1e-4, "{:?} {:?}", middle, expected);
        let ring = curve_through(&points, true);
        assert!(matches!(ring.commands().last(), Some(PathCmd::ClosePath)) && ring.commands().len() == 6);
    }

    #[test]
    fn a_tube_is_as_wide_as_asked() {
        let spine = StrokePath::line(Vec2::ZERO, Vec2::new(100.0, 0.0));
        let sampled = sample(&spine, 1.0).unwrap();
        assert_eq!(sampled.points, 2);
        let band: Vec<(Vec2, f32)> = sampled.samples.iter().map(|s| (s.at, 10.0)).collect();
        let flat = tube(&band, false, false);
        assert!((area(&flat) - 1000.0).abs() < 1.0, "{}", area(&flat));
        let round = tube(&band, false, true);
        let expected = 1000.0 + std::f32::consts::PI * 25.0;
        assert!((area(&round) - expected).abs() < 3.0, "{}", area(&round));
        // Wound clockwise on the page: a positive area.
        assert!(area(&flat) > 0.0);
    }

    #[test]
    fn a_tight_bend_stays_filled() {
        // A hairpin narrower than the tube is wide.
        let spine = curve_through(&[Vec2::new(0.0, 0.0), Vec2::new(30.0, 0.0), Vec2::new(32.0, 3.0), Vec2::new(30.0, 6.0), Vec2::new(0.0, 6.0)], false);
        let sampled = sample(&spine, 0.5).unwrap();
        let band: Vec<(Vec2, f32)> = sampled.samples.iter().map(|s| (s.at, 8.0)).collect();
        let shape = tube(&band, false, false);
        // One outline, no holes in the bend.
        assert_eq!(shape.subpaths().len(), 1);
    }

    #[test]
    fn closed_spines_make_rings() {
        let round: Vec<Vec2> = (0..24).map(|k| {
            let a = std::f32::consts::TAU * k as f32 / 24.0;
            Vec2::new(a.cos(), a.sin()) * 20.0
        }).collect();
        let spine = curve_through(&round, true);
        let sampled = sample(&spine, 1.0).unwrap();
        assert_eq!(sampled.points, 24);
        assert!(sampled.closed);
        let band: Vec<(Vec2, f32)> = sampled.samples.iter().map(|s| (s.at, 4.0)).collect();
        let ring = tube(&band, true, false);
        // An outline and a hole.
        assert_eq!(ring.subpaths().len(), 2);
        let expected = std::f32::consts::PI * (22.0 * 22.0 - 18.0 * 18.0);
        assert!((area(&ring) - expected).abs() < 6.0, "{} {}", area(&ring), expected);
    }
}
