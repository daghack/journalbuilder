//! Pen-work for page layouts, each a path to draw in a style:
//!
//! - `filigree`: a manuscript initial's pen-work. A bar down the margin
//!   beside it, a fine wavy line strung with beads with a rosette at each
//!   end, and sprigs reaching from it to the letter: all left of the
//!   letter, so text set beside it is clear of it.
//! - `crowned_box`: a frame round an initial, with a crown of knobbed bars
//!   standing on it.
//! - `rule`: a rule along a box, of a `RuleKind`: a line, two, a wave, or
//!   a line broken by a lozenge between two dots.
//!
//! Sizes follow the box they're drawn round, so pen-work scales with its
//! initial and a rule's waves with its breadth.

use parry2d::bounding_volume::Aabb;
use parry2d::math::Vec2;

use crate::journal::paths::StrokePath;

/// What a rule draws.
#[derive(Clone, Copy, Debug, Default, PartialEq)]
pub enum RuleKind {
    /// A line along its middle.
    #[default]
    Line,
    /// Two lines, a third of its breadth apart either side of its middle.
    Double,
    /// A wave across its breadth, in whole waves about two breadths long.
    Wave,
    /// A line broken at its middle by a lozenge between two dots.
    Ornament,
}

impl RuleKind {
    pub const NAMES: [&'static str; 4] = ["line", "double", "wave", "ornament"];

    pub fn parse(name: &str) -> Option<RuleKind> {
        match name {
            "line" => Some(RuleKind::Line),
            "double" => Some(RuleKind::Double),
            "wave" => Some(RuleKind::Wave),
            "ornament" => Some(RuleKind::Ornament),
            _ => None,
        }
    }
}

/// Points joined by straight lines.
fn polyline(points: impl IntoIterator<Item = Vec2>) -> StrokePath {
    let mut path = StrokePath::new();
    for (i, p) in points.into_iter().enumerate() {
        path = if i == 0 { path.move_to(p.x, p.y) } else { path.line_to(p.x, p.y) };
    }
    path
}

/// A closed loop of `n` points round an ellipse: `a` along `angle`, `b`
/// across it.
fn ellipse(center: Vec2, a: f32, b: f32, angle: f32, n: usize) -> StrokePath {
    let (s, c) = angle.sin_cos();
    polyline((0..=n).map(|i| {
        let t = i as f32 / n as f32 * std::f32::consts::TAU;
        let (x, y) = (a * t.cos(), b * t.sin());
        center + Vec2::new(x * c - y * s, x * s + y * c)
    }))
}

/// Six petals round a point, each a loop out from the centre.
fn rosette(center: Vec2, r: f32) -> StrokePath {
    let mut path = StrokePath::new();
    for k in 0..6 {
        let angle = k as f32 * std::f32::consts::TAU / 6.0 - std::f32::consts::FRAC_PI_2;
        let mid = center + Vec2::new(angle.cos(), angle.sin()) * (r * 0.55);
        path.append(ellipse(mid, r * 0.45, r * 0.2, angle, 16));
    }
    path.append(StrokePath::circle(center, r * 0.12));
    path
}

/// A spiral of `turns` turns, out from `center` to radius `r`, starting at
/// `start` radians; anticlockwise on the page if `sign` is -1.
fn spiral(center: Vec2, r: f32, turns: f32, start: f32, sign: f32) -> StrokePath {
    let n = (turns * 24.0).ceil() as usize;
    polyline((0..=n).map(|i| {
        let t = i as f32 / n as f32;
        let angle = start + sign * t * turns * std::f32::consts::TAU;
        center + Vec2::new(angle.cos(), angle.sin()) * (r * (0.15 + 0.85 * t))
    }))
}

/// An initial's pen-work, round `letter` (its box), the margin bar
/// running `length` down from its top.
pub fn filigree(letter: &Aabb, length: f32) -> StrokePath {
    let size = letter.extents();
    let s = size.x.min(size.y);
    let x = letter.mins.x - 0.24 * s;
    let (top, bottom) = (letter.mins.y - 0.06 * s, letter.mins.y + length.max(0.3 * s));
    let mut path = StrokePath::new();
    // the bar: a fine wave down the margin, a bead where it crosses its
    // middle every third wave
    let (amplitude, wave) = (0.035 * s, 0.24 * s);
    let (from, to) = (top + 0.16 * s, bottom - 0.16 * s);
    if to > from {
        let n = ((to - from) / wave * 16.0).ceil() as usize;
        path.append(polyline((0..=n).map(|i| {
            let y = from + (to - from) * i as f32 / n as f32;
            Vec2::new(x + amplitude * ((y - from) / wave * std::f32::consts::TAU).sin(), y)
        })));
        let mut y = from + 1.5 * wave;
        while y < to - wave {
            path.append(StrokePath::circle(Vec2::new(x, y), 0.032 * s));
            y += 3.0 * wave;
        }
    }
    path.append(rosette(Vec2::new(x, top), 0.11 * s));
    path.append(rosette(Vec2::new(x, bottom), 0.11 * s));
    // sprigs from the bar to the letter, each ending in a curl
    for k in [0.3, 0.75] {
        let y = letter.mins.y + k * size.y;
        let end = letter.mins.x - 0.07 * s;
        path.append(polyline((0..=12).map(|i| {
            let t = i as f32 / 12.0;
            Vec2::new(x + (end - x) * t, y - 0.03 * s * (t * std::f32::consts::PI).sin())
        })));
        path.append(spiral(Vec2::new(end - 0.035 * s, y + 0.035 * s), 0.035 * s, 0.9, -std::f32::consts::FRAC_PI_2, 1.0));
    }
    path
}

/// A frame round `outer`, with `crown` knobbed bars standing on its top.
pub fn crowned_box(outer: &Aabb, crown: usize) -> StrokePath {
    let size = outer.extents();
    let mut path = StrokePath::rectangle(outer.center(), size.x, size.y);
    if crown > 0 {
        let s = size.x.min(size.y);
        let (height, knob) = (0.26 * s, 0.035 * s);
        let inset = 0.1 * size.x;
        for k in 0..crown {
            let t = if crown == 1 { 0.5 } else { k as f32 / (crown - 1) as f32 };
            let x = outer.mins.x + inset + (size.x - 2.0 * inset) * t;
            let tip = Vec2::new(x, outer.mins.y - height);
            path.append(StrokePath::line(Vec2::new(x, outer.mins.y), tip));
            path.append(StrokePath::circle(tip - Vec2::new(0.0, knob), knob));
        }
    }
    path
}

/// A rule of `kind` along `inner`, the long way.
pub fn rule(inner: &Aabb, kind: RuleKind) -> StrokePath {
    let (center, size) = (inner.center(), inner.extents());
    let along_x = size.x >= size.y;
    let (length, breadth) = if along_x { (size.x, size.y) } else { (size.y, size.x) };
    // (along, across) from the box's start, at its middle, to the page
    let at = |u: f32, v: f32| if along_x { Vec2::new(inner.mins.x + u, center.y + v) } else { Vec2::new(center.x + v, inner.mins.y + u) };
    match kind {
        RuleKind::Line => StrokePath::line(at(0.0, 0.0), at(length, 0.0)),
        RuleKind::Double => {
            let mut path = StrokePath::line(at(0.0, -breadth / 3.0), at(length, -breadth / 3.0));
            path.append(StrokePath::line(at(0.0, breadth / 3.0), at(length, breadth / 3.0)));
            path
        }
        RuleKind::Wave => {
            let waves = (length / (2.2 * breadth.max(1e-3))).round().max(1.0);
            let n = (waves * 16.0) as usize;
            polyline((0..=n).map(|i| {
                let u = length * i as f32 / n as f32;
                at(u, 0.35 * breadth * (u / length * waves * std::f32::consts::TAU).sin())
            }))
        }
        RuleKind::Ornament => {
            let half = length / 2.0;
            let (lozenge, dot) = (0.5 * breadth, 0.1 * breadth);
            let gap = (lozenge + 4.0 * dot).min(half);
            let mut path = StrokePath::line(at(0.0, 0.0), at(half - gap, 0.0));
            path.append(StrokePath::line(at(half + gap, 0.0), at(length, 0.0)));
            path.append(polyline([at(half - lozenge, 0.0), at(half, -lozenge * 0.8), at(half + lozenge, 0.0), at(half, lozenge * 0.8), at(half - lozenge, 0.0)]));
            for side in [-1.0, 1.0] {
                path.append(StrokePath::circle(at(half + side * (lozenge + 2.0 * dot), 0.0), dot));
            }
            path
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn aabb(x0: f32, y0: f32, x1: f32, y1: f32) -> Aabb {
        Aabb::new(Vec2::new(x0, y0), Vec2::new(x1, y1))
    }

    fn bounds(path: &StrokePath) -> (Vec2, Vec2) {
        let points = path.points_within();
        let min = points.iter().fold(Vec2::splat(f32::MAX), |a, p| a.min(*p));
        let max = points.iter().fold(Vec2::splat(f32::MIN), |a, p| a.max(*p));
        (min, max)
    }

    #[test]
    fn rules_stay_in_their_box_and_turn_with_it() {
        for kind in RuleKind::NAMES.map(|n| RuleKind::parse(n).unwrap()) {
            let (min, max) = bounds(&rule(&aabb(0.0, 0.0, 300.0, 10.0), kind));
            assert!(min.x >= -0.01 && max.x <= 300.01 && min.y >= -0.01 && max.y <= 10.01, "{:?}: {:?} {:?}", kind, min, max);
            let (min, max) = bounds(&rule(&aabb(0.0, 0.0, 10.0, 300.0), kind));
            assert!(max.y > 290.0 && max.x <= 10.01, "{:?} upright: {:?} {:?}", kind, min, max);
        }
        assert_eq!(RuleKind::parse("zigzag"), None);
    }

    #[test]
    fn filigree_runs_down_the_margin_for_its_length() {
        let letter = aabb(100.0, 100.0, 200.0, 200.0);
        let (min, max) = bounds(&filigree(&letter, 400.0));
        assert!(min.x < 100.0 - 15.0, "the bar is left of the letter: {:?}", min);
        assert!((max.y - 500.0).abs() < 15.0, "down to the length: {:?}", max);
        assert!(max.x < 100.0, "all of it left of the letter: {:?}", max);
    }

    #[test]
    fn a_crown_stands_on_the_frame() {
        let outer = aabb(0.0, 100.0, 100.0, 200.0);
        let (min, _) = bounds(&crowned_box(&outer, 5));
        assert!(min.y < 80.0, "{:?}", min);
        let (min, _) = bounds(&crowned_box(&outer, 0));
        assert!((min.y - 100.0).abs() < 0.01);
    }
}
