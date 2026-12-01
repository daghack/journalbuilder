//! The plane's geometry the tools need: hit tests, path data, and how a
//! map of the page (a move, a resize, a turn, a skew) is taken by each
//! kind of placed object into its own fields.

use std::collections::BTreeMap;
use std::str::FromStr;

use parry2d::math::Vec2;
use scribe::journal::affine::Affine;
use scribe::journal::paths::{PathCmd, StrokePath};
use scribe::journal::rhaientries::{Frame, Object, ObjectReport, PageLayers};

/// A point, in page units unless said.
pub type P = [f32; 2];

pub fn v(p: P) -> Vec2 {
    Vec2::new(p[0], p[1])
}

pub fn p(v: Vec2) -> P {
    [v.x, v.y]
}

pub fn apply(affine: &Affine, q: P) -> P {
    p(affine.apply(v(q)))
}

/// Whether `q` is inside the polygon `points`.
pub fn inside(q: P, points: &[P]) -> bool {
    let mut inside = false;
    let mut j = points.len().wrapping_sub(1);
    for i in 0..points.len() {
        let (a, b) = (points[i], points[j]);
        if (a[1] > q[1]) != (b[1] > q[1]) && q[0] < (b[0] - a[0]) * (q[1] - a[1]) / (b[1] - a[1]) + a[0] {
            inside = !inside;
        }
        j = i;
    }
    inside
}

/// How far `q` is from the segment `a`–`b`.
pub fn to_segment(q: P, a: P, b: P) -> f32 {
    let (ab, aq) = ([b[0] - a[0], b[1] - a[1]], [q[0] - a[0], q[1] - a[1]]);
    let length = ab[0] * ab[0] + ab[1] * ab[1];
    let t = if length > 0.0 { ((aq[0] * ab[0] + aq[1] * ab[1]) / length).clamp(0.0, 1.0) } else { 0.0 };
    let (dx, dy) = (aq[0] - ab[0] * t, aq[1] - ab[1] * t);
    (dx * dx + dy * dy).sqrt()
}

/// `path`'s subpaths as lines, each curve cut into straight pieces, and
/// whether each is closed.
pub fn flatten(path: &StrokePath) -> Vec<(Vec<P>, bool)> {
    const PIECES: usize = 16;
    let mut out: Vec<(Vec<P>, bool)> = Vec::new();
    let mut at: P = [0.0, 0.0];
    let mut start: P = at;
    for command in path.commands() {
        match *command {
            PathCmd::MoveTo(x, y) => {
                at = [x, y];
                start = at;
                out.push((vec![at], false));
            }
            PathCmd::LineTo(x, y) => {
                at = [x, y];
                current(&mut out, start).push(at);
            }
            PathCmd::QuadraticCurveTo(cx, cy, x, y) => {
                let from = at;
                let line = current(&mut out, start);
                for i in 1..=PIECES {
                    let t = i as f32 / PIECES as f32;
                    let u = 1.0 - t;
                    line.push([u * u * from[0] + 2.0 * u * t * cx + t * t * x, u * u * from[1] + 2.0 * u * t * cy + t * t * y]);
                }
                at = [x, y];
            }
            PathCmd::CubicCurveTo(c1x, c1y, c2x, c2y, x, y) => {
                let from = at;
                let line = current(&mut out, start);
                for i in 1..=PIECES {
                    let t = i as f32 / PIECES as f32;
                    let u = 1.0 - t;
                    let (a, b, c, d) = (u * u * u, 3.0 * u * u * t, 3.0 * u * t * t, t * t * t);
                    line.push([a * from[0] + b * c1x + c * c2x + d * x, a * from[1] + b * c1y + c * c2y + d * y]);
                }
                at = [x, y];
            }
            PathCmd::ClosePath => {
                if let Some((line, closed)) = out.last_mut() {
                    line.push(start);
                    *closed = true;
                }
                at = start;
            }
        }
    }
    out
}

fn current(out: &mut Vec<(Vec<P>, bool)>, start: P) -> &mut Vec<P> {
    if out.is_empty() {
        out.push((vec![start], false));
    }
    &mut out.last_mut().expect("a subpath").0
}

/// How far `q` is from the lines.
pub fn to_lines(q: P, lines: &[(Vec<P>, bool)]) -> f32 {
    lines.iter().flat_map(|(line, _)| line.windows(2).map(|w| to_segment(q, w[0], w[1]))).fold(f32::INFINITY, f32::min)
}

/// The box round `points`, `[x, y, width, height]`.
pub fn bounds(points: impl IntoIterator<Item = P>) -> Option<[f32; 4]> {
    let mut b: Option<[f32; 4]> = None;
    for q in points {
        b = Some(match b {
            None => [q[0], q[1], q[0], q[1]],
            Some([x0, y0, x1, y1]) => [x0.min(q[0]), y0.min(q[1]), x1.max(q[0]), y1.max(q[1])],
        });
    }
    b.map(|[x0, y0, x1, y1]| [x0, y0, x1 - x0, y1 - y0])
}

/// A box's corners: top left, top right, bottom right, bottom left.
pub fn corners([x, y, w, h]: [f32; 4]) -> [P; 4] {
    [[x, y], [x + w, y], [x + w, y + h], [x, y + h]]
}

/// The map from the box `local` to where `corners` put it (its top left,
/// top right and bottom left corners), for a box of no width or height,
/// as if it had a little.
pub fn placing(local: [f32; 4], corners: &[P; 4]) -> Affine {
    let [x, y, w, h] = local;
    let (w, h) = (if w.abs() < 1e-6 { 1e-6 } else { w }, if h.abs() < 1e-6 { 1e-6 } else { h });
    let [tl, tr, _, bl] = *corners;
    let ax = [(tr[0] - tl[0]) / w, (tr[1] - tl[1]) / w];
    let ay = [(bl[0] - tl[0]) / h, (bl[1] - tl[1]) / h];
    let linear = Affine::linear(Vec2::new(ax[0], ax[1]), Vec2::new(ay[0], ay[1]));
    Affine::translate(Vec2::new(-x, -y)).then(&linear).then(&Affine::translate(v(tl)))
}

/// A linear map's turn, skew (degrees) and scale, as `placing` and the
/// engine compose them: scale, then skew, then turn. A mirroring is a
/// negative vertical scale.
pub fn decompose(affine: &Affine) -> (f32, f32, [f32; 2]) {
    let [a, b, c, d, _, _] = affine.0;
    let sx = (a * a + b * b).sqrt();
    if sx < 1e-9 {
        return (0.0, 0.0, [0.0, 0.0]);
    }
    let (cos, sin) = (a / sx, b / sx);
    let turn = sin.atan2(cos).to_degrees();
    // The second column, turned back: (tan(skew) sy, sy).
    let (u, w) = (cos * c + sin * d, -sin * c + cos * d);
    let sy = w;
    let skew = if sy.abs() < 1e-9 { 0.0 } else { (u / sy).atan().to_degrees() };
    (turn, skew, [sx, sy])
}

/// Path data as the files keep it: commands and numbers, two decimal
/// places at most.
pub fn path_data(path: &StrokePath) -> String {
    let n = |x: f32| {
        let rounded = (x * 100.0).round() / 100.0;
        if rounded == 0.0 {
            return "0".to_string();
        }
        format!("{:.2}", rounded).trim_end_matches('0').trim_end_matches('.').to_string()
    };
    let mut out = Vec::new();
    for command in path.commands() {
        out.push(match *command {
            PathCmd::MoveTo(x, y) => format!("M {} {}", n(x), n(y)),
            PathCmd::LineTo(x, y) => format!("L {} {}", n(x), n(y)),
            PathCmd::QuadraticCurveTo(a, b, x, y) => format!("Q {} {} {} {}", n(a), n(b), n(x), n(y)),
            PathCmd::CubicCurveTo(a, b, c, d, x, y) => format!("C {} {} {} {} {} {}", n(a), n(b), n(c), n(d), n(x), n(y)),
            PathCmd::ClosePath => "Z".to_string(),
        });
    }
    out.join(" ")
}

/// Path data `d` mapped by `affine`.
pub fn map_path(d: &str, affine: &Affine) -> Result<String, String> {
    let mut path = StrokePath::from_str(d)?;
    path.map_points(|q| affine.apply(q));
    Ok(path_data(&path))
}

/// Object `object` (as `report` says it was drawn), mapped by `affine` on
/// the page, as near as its fields can hold it: a path's points, a glyph's
/// or illustration's place, turn, skew and scale, a text frame's box,
/// turn and skew (its text keeps its size; a region keeps its margin, and
/// is found again where its point goes). A frame inside a path follows the
/// path, so it's moved by moving the path (see `map_objects`).
pub fn map_object(object: &mut Object, report: Option<&ObjectReport>, affine: &Affine) {
    let linear = Affine([affine.0[0], affine.0[1], affine.0[2], affine.0[3], 0.0, 0.0]);
    match object {
        Object::Path(path) => {
            if let Ok(d) = map_path(&path.d, affine) {
                path.d = d;
            }
        }
        Object::Glyph(glyph) => {
            let own = Affine::skew(glyph.skew).then(&Affine::rotate(glyph.turn));
            let scale = Affine::scale(glyph.scale[0], glyph.scale[1]);
            let (turn, skew, s) = decompose(&scale.then(&own).then(&linear));
            glyph.at = apply(affine, glyph.at);
            glyph.turn = tidy(turn);
            glyph.skew = tidy(skew);
            glyph.scale = [tidy(s[0]), tidy(s[1])];
        }
        Object::Illustration(illustration) => {
            let centre = report.and_then(|r| r.local).map_or([0.0, 0.0], |[x, y, w, h]| [x + w / 2.0, y + h / 2.0]);
            let at = illustration.at.unwrap_or(centre);
            let own = Affine::scale(illustration.scale[0], illustration.scale[1]).then(&Affine::skew(illustration.skew)).then(&Affine::rotate(illustration.turn));
            let (turn, skew, s) = decompose(&own.then(&linear));
            illustration.at = Some(apply(affine, at));
            illustration.turn = tidy(turn);
            illustration.skew = tidy(skew);
            illustration.scale = [tidy(s[0]), tidy(s[1])];
        }
        Object::Text(text) => {
            let own = Affine::skew(text.skew).then(&Affine::rotate(text.turn));
            let (turn, skew, s) = decompose(&own.then(&linear));
            match &mut text.frame {
                Frame::Box(b) => {
                    let centre = apply(affine, [b[0] + b[2] / 2.0, b[1] + b[3] / 2.0]);
                    let (w, h) = ((b[2] * s[0].abs()).max(1.0), (b[3] * s[1].abs()).max(1.0));
                    *b = [tidy(centre[0] - w / 2.0), tidy(centre[1] - h / 2.0), tidy(w), tidy(h)];
                }
                Frame::Region(region) => region.at = apply(affine, region.at).map(tidy),
                Frame::Path(_) => {}
            }
            text.turn = tidy(turn);
            text.skew = tidy(skew);
        }
    }
}

/// The objects `ids` of `page`, each mapped by `affine` (see
/// `map_object`); a frame inside a path moves its path, unless that's
/// among them.
pub fn map_objects(page: &mut PageLayers, ids: &[String], reports: &BTreeMap<String, ObjectReport>, affine: &Affine) {
    let mut paths: Vec<String> = Vec::new();
    for layer in &mut page.layers {
        for object in &mut layer.objects {
            if !ids.iter().any(|id| id == object.id()) {
                continue;
            }
            if let Object::Text(text) = object {
                if let Frame::Path(path) = &text.frame {
                    if !ids.contains(path) {
                        paths.push(path.clone());
                    }
                }
            }
            map_object(object, reports.get(object.id()), affine);
        }
    }
    for layer in &mut page.layers {
        for object in &mut layer.objects {
            if paths.iter().any(|id| id == object.id()) {
                map_object(object, None, affine);
            }
        }
    }
}

/// A number rid of float noise: to a thousandth.
pub fn tidy(x: f32) -> f32 {
    let rounded = (x * 1000.0).round() / 1000.0;
    if rounded == 0.0 { 0.0 } else { rounded }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn close(a: P, b: P) {
        assert!((a[0] - b[0]).abs() < 1e-3 && (a[1] - b[1]).abs() < 1e-3, "{:?} {:?}", a, b);
    }

    #[test]
    fn maps_decompose_into_turn_skew_and_scale() {
        for (turn, skew, sx, sy) in [(30.0, 10.0, 2.0, 0.5), (-120.0, -20.0, 1.0, 3.0), (0.0, 0.0, 1.0, -1.0), (170.0, 40.0, 2.0, -0.25)] {
            let m = Affine::scale(sx, sy).then(&Affine::skew(skew)).then(&Affine::rotate(turn));
            let (t, k, s) = decompose(&m);
            let back = Affine::scale(s[0], s[1]).then(&Affine::skew(k)).then(&Affine::rotate(t));
            for q in [[1.0, 0.0], [0.0, 1.0], [3.0, -2.0]] {
                close(apply(&back, q), apply(&m, q));
            }
        }
    }

    #[test]
    fn a_box_placed_maps_back_to_its_own() {
        let local = [10.0, 20.0, 100.0, 50.0];
        let turned = Affine::rotate(30.0).about(Vec2::new(60.0, 45.0));
        let placed = corners(local).map(|q| apply(&turned, q));
        let affine = placing(local, &placed);
        for q in corners(local) {
            close(apply(&affine, q), apply(&turned, q));
        }
    }

    #[test]
    fn objects_take_a_map_into_their_fields() {
        let mut page: PageLayers = serde_json::from_str(r#"{ "layers": [{ "id": "l", "objects": [
            { "kind": "text", "id": "t", "frame": { "box": [0, 0, 100, 50] }, "turn": 10, "text": { "body": "x" } },
            { "kind": "path", "id": "p", "d": "M 0 0 L 10 0" },
            { "kind": "glyph", "id": "g", "glyphset": "loche", "glyph": "A", "at": [5, 5] },
            { "kind": "text", "id": "in", "frame": { "path": "p" }, "text": { "body": "y" } }
        ] }] }"#).unwrap();
        let ids = ["t", "g", "in"].map(String::from);
        // Twice as wide about the text box's centre, turned with it.
        let stretch = Affine::scale(2.0, 1.0).then(&Affine::rotate(10.0)).about(Vec2::new(50.0, 25.0));
        let unturn = Affine::rotate(-10.0).about(Vec2::new(50.0, 25.0));
        map_objects(&mut page, &ids[..1], &BTreeMap::new(), &unturn.then(&stretch));
        let Object::Text(t) = &page.layers[0].objects[0] else { panic!() };
        assert_eq!((&t.frame, t.turn), (&Frame::Box([-50.0, 0.0, 200.0, 50.0]), 10.0));
        // A move takes the glyph and the path a frame's in.
        map_objects(&mut page, &ids[1..], &BTreeMap::new(), &Affine::translate(Vec2::new(3.0, 4.0)));
        let Object::Glyph(g) = &page.layers[0].objects[2] else { panic!() };
        assert_eq!(g.at, [8.0, 9.0]);
        let Object::Path(path) = &page.layers[0].objects[1] else { panic!() };
        assert_eq!(path.d, "M 3 4 L 13 4");
    }

    #[test]
    fn hits_are_inside_or_near() {
        let square = corners([0.0, 0.0, 10.0, 10.0]);
        assert!(inside([5.0, 5.0], &square) && !inside([11.0, 5.0], &square));
        let lines = flatten(&StrokePath::from_str("M 0 0 Q 50 50 100 0 Z").unwrap());
        assert!(lines[0].1, "it's closed");
        assert!(to_lines([50.0, 25.0], &lines) < 0.5);
        assert!(to_lines([50.0, 60.0], &lines) > 30.0);
    }
}
