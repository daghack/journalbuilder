//! Sacred geometry: the figures ritual circles are built on (the Sri
//! Yantra, the flower of life, Metatron's cube, the vesica piscis and
//! polygons nested in circles), each as named parts to style apart.

use std::f32::consts::{FRAC_PI_2, PI, TAU};

use parry2d::math::Vec2;

use super::paths::{PathCmd, StrokePath};

/// A figure's parts, by name.
pub type Parts = Vec<(String, StrokePath)>;

/// The unit vec at angle `a` (y down, so turning clockwise).
fn polar(a: f32) -> Vec2 {
    Vec2::new(a.cos(), a.sin())
}

/// A closed path through `points`.
fn closed(points: &[Vec2]) -> StrokePath {
    let mut path = StrokePath::new();
    for (k, p) in points.iter().enumerate() {
        path = if k == 0 { path.move_to(p.x, p.y) } else { path.line_to(p.x, p.y) };
    }
    path.close_path()
}

/// A circle, as `new_circle` draws one.
fn ring(center: Vec2, radius: f32) -> StrokePath {
    StrokePath::circle(center, radius)
}

/// The arc's commands after its first move, to carry a subpath on round it.
fn arc_on(path: &mut Vec<PathCmd>, center: Vec2, radius: f32, from: f32, to: f32) {
    path.extend(StrokePath::arc(center, radius, from, to).commands().iter().skip(1).cloned());
}

/// The Sri Yantra's nine triangles in a circle of radius 1 about the
/// origin, y down: each `(apex, base, half width)`, its apex on the upright
/// through the middle and its base level. Four point up (apex above the
/// base), five down; where their sides cross, three lines meet at a point.
const SRI_TRIANGLES: [(f32, f32, f32); 9] = [
    (1.0, -0.267949, 0.963433),
    (-1.0, 0.242466, 0.970160),
    (-0.267949, 0.700383, 0.512818),
    (-0.718950, 0.479232, 0.717353),
    (0.106601, -0.718950, 0.595143),
    (0.700383, -0.468780, 0.690162),
    (-0.468780, 0.106601, 0.350511),
    (0.479232, -0.156924, 0.336486),
    (0.242466, -0.052022, 0.253881),
];

/// Lotus petals round a circle: `count` of them standing on radius `r0`,
/// their tips at `r1`, the first pointing at `angle`; each closed along its
/// circle, so its inside is its own.
fn petals(center: Vec2, r0: f32, r1: f32, count: usize, angle: f32) -> StrokePath {
    let half = PI / count as f32;
    let mut path = StrokePath::new();
    for k in 0..count {
        let a = angle + k as f32 * 2.0 * half;
        let (out, across) = (polar(a), polar(a + FRAC_PI_2));
        // A point of the petal, `along` its length from its base, `side`
        // of its half width across.
        let width = r0 * half.sin();
        let at = |along: f32, side: f32| center + out * (r0 * half.cos() + along * (r1 - r0 * half.cos())) + across * (side * width);
        let (left, right, tip) = (center + polar(a - half) * r0, center + polar(a + half) * r0, at(1.0, 0.0));
        let mut cmds = vec![PathCmd::MoveTo(left.x, left.y)];
        let (c1, c2) = (at(0.45, -1.08), at(0.8, -0.42));
        cmds.push(PathCmd::CubicCurveTo(c1.x, c1.y, c2.x, c2.y, tip.x, tip.y));
        let (c1, c2) = (at(0.8, 0.42), at(0.45, 1.08));
        cmds.push(PathCmd::CubicCurveTo(c1.x, c1.y, c2.x, c2.y, right.x, right.y));
        arc_on(&mut cmds, center, r0, a + half, a - half);
        cmds.push(PathCmd::ClosePath);
        path.append(StrokePath::from_commands(cmds));
    }
    path
}

/// The square gate round a yantra (its bhupura), as a closed line: a
/// square `side` from the middle each way, a T-shaped gate in the middle of
/// each side, its neck `neck` across each way of the middle and `out` long,
/// its head `head` across each way and reaching `reach` from the middle.
fn gate(side: f32, neck: f32, out: f32, head: f32, reach: f32) -> Vec<Vec2> {
    // The top side's half, left to right, as (across, from the middle); each
    // side is it turned.
    let top = [
        (-side, side), (-neck, side), (-neck, side + out), (-head, side + out), (-head, reach),
        (head, reach), (head, side + out), (neck, side + out), (neck, side),
    ];
    let mut points = Vec::new();
    for k in 0..4 {
        let turn = k as f32 * FRAC_PI_2;
        let (along, up) = (polar(turn), polar(turn - FRAC_PI_2));
        points.extend(top.iter().map(|&(x, y)| along * x + up * y));
    }
    points
}

/// The Sri Yantra about `center`, its triangles in a circle of `radius`,
/// turned by `angle` (0 with its first upward triangle's apex up the page):
/// the triangles, the bindu (a dot in the middle of the innermost), the
/// circles round the triangles and each ring of petals, the eight and
/// sixteen lotus petals, three girdles, and the square gate, three lines
/// of it, reaching 2.36 times the radius from the middle.
pub fn sri_yantra(center: Vec2, radius: f32, angle: f32) -> Parts {
    let place = |p: Vec2| center + rotate(p * radius, angle);
    let mut triangles = StrokePath::new();
    for &(apex, base, half) in &SRI_TRIANGLES {
        triangles.append(closed(&[place(Vec2::new(0.0, apex)), place(Vec2::new(half, base)), place(Vec2::new(-half, base))]));
    }
    // The innermost triangle's middle.
    let (apex, base, _) = SRI_TRIANGLES[8];
    let bindu = ring(place(Vec2::new(0.0, base + (apex - base) / 3.0)), radius * 0.03);
    let up = angle - FRAC_PI_2;
    let mut circles = StrokePath::new();
    for r in [1.0, 1.25, 1.5] {
        circles.append(ring(center, radius * r));
    }
    let mut lotus = petals(center, radius, radius * 1.25, 8, up);
    lotus.append(petals(center, radius * 1.25, radius * 1.5, 16, up));
    let mut girdles = StrokePath::new();
    for r in [1.58, 1.64, 1.7] {
        girdles.append(ring(center, radius * r));
    }
    let mut gates = StrokePath::new();
    for k in 0..3 {
        // Each line the one inside it moved out by t.
        let t = 0.06 * k as f32;
        let points: Vec<Vec2> = gate(1.82 + t, 0.2 + t, 0.3 - 2.0 * t, 0.4 + t, 2.24 + t).into_iter().map(place).collect();
        gates.append(closed(&points));
    }
    vec![
        ("bindu".into(), bindu),
        ("circles".into(), circles),
        ("gate".into(), gates),
        ("girdles".into(), girdles),
        ("lotus".into(), lotus),
        ("triangles".into(), triangles),
    ]
}

/// `p` turned by `angle` about the origin.
fn rotate(p: Vec2, angle: f32) -> Vec2 {
    let (s, c) = angle.sin_cos();
    Vec2::new(p.x * c - p.y * s, p.x * s + p.y * c)
}

/// The flower of life in a circle of `radius` about `center`: circles of
/// one size on a hexagonal lattice, `rings` of them round the middle one
/// (two, nineteen circles in all; one, the seed of life's seven), and the
/// arcs of the next ring that fall inside the border, which finish the
/// petals at the edge. The border is the circle round them all. Turned
/// by `angle` (0: the first circle round the middle straight up from it).
pub fn flower_of_life(center: Vec2, radius: f32, rings: usize, angle: f32) -> Parts {
    let r = radius / (rings + 1) as f32;
    let reach = rings as i64 + 1;
    let (e1, e2) = (polar(angle - FRAC_PI_2) * r, polar(angle - FRAC_PI_2 + PI / 3.0) * r);
    let mut circles = StrokePath::new();
    for a in -reach..=reach {
        for b in -reach..=reach {
            let distance = (a.abs() + b.abs() + (a + b).abs()) / 2;
            let c = center + e1 * a as f32 + e2 * b as f32;
            if distance < reach {
                circles.append(ring(c, r));
            } else if distance == reach {
                // The part of it inside the border: where it's nearer the
                // middle than radius.
                let offset = c - center;
                let d = offset.length();
                let k = (radius * radius - d * d - r * r) / (2.0 * r * d);
                if k > -1.0 {
                    let toward = offset.y.atan2(offset.x);
                    let spread = k.min(1.0).acos();
                    circles.append(StrokePath::arc(c, r, toward + spread, toward + TAU - spread));
                }
            }
        }
    }
    vec![("border".into(), ring(center, radius)), ("circles".into(), circles)]
}

/// Metatron's cube reaching `radius` from `center`: the thirteen circles of
/// the fruit of life (one in the middle, six touching it and six more
/// beyond those, each a fifth of the radius), and a line from every
/// circle's middle to every other's, seventy-eight. Turned by `angle` (0:
/// the first six straight up the page).
pub fn metatron(center: Vec2, radius: f32, angle: f32) -> Parts {
    let r = radius / 5.0;
    let mut middles = vec![center];
    for step in [2.0, 4.0] {
        for k in 0..6 {
            middles.push(center + polar(angle - FRAC_PI_2 + k as f32 * PI / 3.0) * (r * step));
        }
    }
    let mut circles = StrokePath::new();
    let mut lines = StrokePath::new();
    for (i, &a) in middles.iter().enumerate() {
        circles.append(ring(a, r));
        for &b in &middles[i + 1..] {
            lines.append(StrokePath::line(a, b));
        }
    }
    vec![("circles".into(), circles), ("lines".into(), lines)]
}

/// The vesica piscis of two circles through each other's middles, at `a`
/// and `b`: the circles, and the lens where they overlap, closed.
pub fn vesica(a: Vec2, b: Vec2) -> Parts {
    let r = (b - a).length();
    let toward = (b.y - a.y).atan2(b.x - a.x);
    let third = PI / 3.0;
    let start = a + polar(toward - third) * r;
    let mut cmds = vec![PathCmd::MoveTo(start.x, start.y)];
    arc_on(&mut cmds, a, r, toward - third, toward + third);
    arc_on(&mut cmds, b, r, toward + PI - third, toward + PI + third);
    cmds.push(PathCmd::ClosePath);
    let mut circles = ring(a, r);
    circles.append(ring(b, r));
    vec![("circles".into(), circles), ("lens".into(), StrokePath::from_commands(cmds))]
}

/// Regular polygons nested in circles about `center`: the first, of
/// `sides[0]` sides, in the circle of `radius`; each next in the circle
/// inside the one before (which touches its sides). The polygons, each
/// with a corner straight up the page turned by `angle`, and the circles,
/// from the outermost to the one inside the last polygon.
pub fn nested_polygons(center: Vec2, radius: f32, sides: &[usize], angle: f32) -> Parts {
    let angle = angle - FRAC_PI_2;
    let mut polygons = StrokePath::new();
    let mut circles = ring(center, radius);
    let mut r = radius;
    for &n in sides {
        let corners: Vec<Vec2> = (0..n).map(|k| center + polar(angle + k as f32 * TAU / n as f32) * r).collect();
        polygons.append(closed(&corners));
        r *= (PI / n as f32).cos();
        circles.append(ring(center, r));
    }
    vec![("circles".into(), circles), ("polygons".into(), polygons)]
}

#[cfg(test)]
mod tests {
    use super::*;

    fn part<'a>(parts: &'a Parts, name: &str) -> &'a StrokePath {
        &parts.iter().find(|(n, _)| n == name).unwrap().1
    }

    #[test]
    fn the_sri_yantra_has_nine_triangles_in_its_circle() {
        let parts = sri_yantra(Vec2::new(100.0, 100.0), 50.0, 0.0);
        let triangles = part(&parts, "triangles").subpaths();
        assert_eq!(triangles.len(), 9);
        for t in &triangles {
            for p in t.points_within() {
                assert!((p - Vec2::new(100.0, 100.0)).length() <= 50.01, "{:?} is outside the circle", p);
            }
        }
        assert_eq!(part(&parts, "lotus").subpaths().len(), 24);
        assert_eq!(part(&parts, "gate").subpaths().len(), 3);
    }

    #[test]
    fn the_flower_of_life_has_nineteen_circles_and_arcs_at_its_edge() {
        let parts = flower_of_life(Vec2::ZERO, 90.0, 2, 0.0);
        let circles = part(&parts, "circles").subpaths();
        // 19 whole circles and the 18 of the next ring cut at the border.
        assert_eq!(circles.len(), 37);
        for c in &circles {
            for (line, _) in c.flattened(0.05) {
                for p in line {
                    assert!(p.length() <= 90.5, "{:?} is outside the border", p);
                }
            }
        }
    }

    #[test]
    fn metatrons_cube_joins_thirteen_middles() {
        let parts = metatron(Vec2::ZERO, 100.0, 0.0);
        assert_eq!(part(&parts, "circles").subpaths().len(), 13);
        assert_eq!(part(&parts, "lines").subpaths().len(), 78);
    }

    #[test]
    fn nested_polygons_shrink_by_each_ones_inner_circle() {
        let parts = nested_polygons(Vec2::ZERO, 100.0, &[3, 4], 0.0);
        assert_eq!(part(&parts, "polygons").subpaths().len(), 2);
        assert_eq!(part(&parts, "circles").subpaths().len(), 3);
        // A triangle's inner circle is half its outer.
        let second = &part(&parts, "polygons").subpaths()[1];
        let reach = second.points_within().iter().map(|p| p.length()).fold(0.0, f32::max);
        assert!((reach - 50.0).abs() < 0.01, "{}", reach);
    }
}
