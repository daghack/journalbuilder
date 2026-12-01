//! The select tool: what's under the pointer, the frame drawn round the
//! selection and its grips, and the map of the page a drag of them makes.

use std::collections::BTreeMap;
use std::str::FromStr;

use parry2d::math::Vec2;
use scribe::journal::affine::Affine;
use scribe::journal::paths::StrokePath;
use scribe::journal::rhaientries::{Object, ObjectReport, PageLayers};

use crate::geometry::{self, apply, corners, inside, placing, v, P};

/// How far, in logical pixels, a grip or a path reaches for the pointer.
pub const GRIP: f32 = 5.0;
/// How far out from a corner it turns rather than resizes.
pub const TURN_REACH: f32 = 22.0;

/// The frame drawn round the selection: one object's own box as it's
/// placed (turned, skewed), or, round several, the box round them all.
#[derive(Clone, Debug, PartialEq)]
pub struct SelectionFrame {
    pub local: [f32; 4],
    pub corners: [P; 4],
}

impl SelectionFrame {
    /// Where the frame takes a point of its box.
    pub fn placing(&self) -> Affine {
        placing(self.local, &self.corners)
    }

    pub fn centre(&self) -> P {
        let [a, _, c, _] = self.corners;
        [(a[0] + c[0]) / 2.0, (a[1] + c[1]) / 2.0]
    }
}

/// The frame round objects `ids`, from what the last run said of them.
pub fn frame(ids: &[String], reports: &BTreeMap<String, ObjectReport>) -> Option<SelectionFrame> {
    let placed: Vec<(&[f32; 4], &[P; 4])> = ids.iter().filter_map(|id| {
        let report = reports.get(id)?;
        Some((report.local.as_ref()?, report.corners.as_ref()?))
    }).collect();
    match placed.as_slice() {
        [] => None,
        [(local, corners)] => Some(SelectionFrame { local: **local, corners: **corners }),
        many => {
            let b = geometry::bounds(many.iter().flat_map(|(_, c)| c.iter().copied()))?;
            Some(SelectionFrame { local: b, corners: corners(b) })
        }
    }
}

/// A part of the selection's frame the pointer can take.
#[derive(Clone, Copy, Debug, PartialEq)]
pub enum Grip {
    /// A corner, from the top left clockwise: resizes.
    Corner(usize),
    /// An edge's middle, from the top clockwise: resizes one way, or
    /// skews (with ⌘, the top and bottom edges).
    Edge(usize),
    /// Just outside a corner: turns.
    Turn(usize),
}

/// How long, in logical pixels, an edge must be for a grip at its middle,
/// clear of its corners' grips.
pub const ROOMY: f32 = 4.0 * GRIP * 1.4;

/// Which edges of a frame with these corners (page units) are long enough
/// at `zoom` for a grip at their middle: top, right, bottom, left.
pub fn roomy_edges(corners: &[P], zoom: f32) -> [bool; 4] {
    std::array::from_fn(|i| {
        let (a, b) = (corners[i], corners[(i + 1) % 4]);
        (a[0] - b[0]).hypot(a[1] - b[1]) * zoom >= ROOMY
    })
}

/// Where a frame with these corners (page units) has its grips at `zoom`:
/// its corners, then the middles of its roomy edges. A frame too small on
/// screen for any edge grip has its corner grips just outside its corners,
/// clear of what it holds.
pub fn grips(corners: &[P], zoom: f32) -> Vec<(Grip, P)> {
    let roomy = roomy_edges(corners, zoom);
    let unit = |a: P, b: P| {
        let length = (b[0] - a[0]).hypot(b[1] - a[1]).max(1e-6);
        [(b[0] - a[0]) / length, (b[1] - a[1]) / length]
    };
    // Along the frame's own sides, so a turned frame's go outside it too.
    let (u, w) = (unit(corners[0], corners[1]), unit(corners[0], corners[3]));
    let out = if roomy.contains(&true) { 0.0 } else { GRIP * 0.9 / zoom };
    let mut found: Vec<(Grip, P)> = [(-1.0, -1.0), (1.0, -1.0), (1.0, 1.0), (-1.0, 1.0)]
        .iter()
        .enumerate()
        .map(|(i, (su, sw))| {
            let c = corners[i];
            (Grip::Corner(i), [c[0] + out * (su * u[0] + sw * w[0]), c[1] + out * (su * u[1] + sw * w[1])])
        })
        .collect();
    found.extend((0..4).filter(|&i| roomy[i]).map(|i| {
        let (a, b) = (corners[i], corners[(i + 1) % 4]);
        (Grip::Edge(i), [(a[0] + b[0]) / 2.0, (a[1] + b[1]) / 2.0])
    }));
    found
}

/// The grip at `q` (page units), `zoom` logical pixels to a unit. A frame
/// too small on screen for its grips to leave room inside it (a glyph,
/// zoomed out) is moved by a press inside it, and its grips are taken
/// from just outside.
pub fn grip_at(frame: &SelectionFrame, q: P, zoom: f32) -> Option<Grip> {
    let reach = GRIP * 1.4 / zoom;
    let near = |a: P| (a[0] - q[0]).hypot(a[1] - q[1]);
    let within = inside(q, &frame.corners);
    if !(within && !roomy_edges(&frame.corners, zoom).contains(&true)) {
        if let Some((grip, _)) = grips(&frame.corners, zoom).into_iter().find(|(_, at)| near(*at) <= reach) {
            return Some(grip);
        }
    }
    if !within {
        if let Some(i) = (0..4).find(|&i| near(frame.corners[i]) <= TURN_REACH / zoom) {
            return Some(Grip::Turn(i));
        }
    }
    None
}

/// The topmost object of `page` at `q` that can be picked (not hidden or
/// locked, nor on a layer that is): one whose frame holds `q`, or a
/// path near it (inside it, if it's closed and has text inside it).
pub fn pick(page: &PageLayers, reports: &BTreeMap<String, ObjectReport>, q: P, zoom: f32) -> Option<String> {
    let framed: Vec<&str> = page.layers.iter().flat_map(|l| &l.objects).filter_map(|o| match o {
        Object::Text(t) => match &t.frame {
            scribe::journal::rhaientries::Frame::Path(id) => Some(id.as_str()),
            _ => None,
        },
        _ => None,
    }).collect();
    for layer in page.layers.iter().rev() {
        if layer.hidden || layer.locked {
            continue;
        }
        for object in layer.objects.iter().rev() {
            if object.hidden() || object.locked() {
                continue;
            }
            if hits(object, reports.get(object.id()), q, zoom, framed.contains(&object.id())) {
                return Some(object.id().to_string());
            }
        }
    }
    None
}

fn hits(object: &Object, report: Option<&ObjectReport>, q: P, zoom: f32, holds_text: bool) -> bool {
    match object {
        Object::Path(path) => {
            let Ok(d) = StrokePath::from_str(&path.d) else { return false };
            let lines = geometry::flatten(&d);
            geometry::to_lines(q, &lines) <= GRIP / zoom
                || (holds_text && lines.iter().any(|(line, closed)| *closed && inside(q, line)))
        }
        _ => report.and_then(|r| r.corners).is_some_and(|c| inside(q, &c)),
    }
}

/// Objects of `page` whose frames meet the box `rect` (page units), that
/// can be picked.
pub fn in_box(page: &PageLayers, reports: &BTreeMap<String, ObjectReport>, rect: [f32; 4]) -> Vec<String> {
    let [x, y, w, h] = rect;
    let mut found = Vec::new();
    for layer in &page.layers {
        if layer.hidden || layer.locked {
            continue;
        }
        for object in &layer.objects {
            if object.hidden() || object.locked() {
                continue;
            }
            let Some(b) = reports.get(object.id()).and_then(|r| r.corners).and_then(|c| geometry::bounds(c)) else { continue };
            if b[0] <= x + w && b[0] + b[2] >= x && b[1] <= y + h && b[1] + b[3] >= y {
                found.push(object.id().to_string());
            }
        }
    }
    found
}

/// What a drag does.
#[derive(Clone, Debug, PartialEq)]
pub enum Gesture {
    Move,
    Resize(Grip),
    Turn,
    /// ⌘ and an edge.
    Skew(usize),
    /// A box of selecting, adding to what's selected or not.
    Marquee { add: bool },
}

/// The keys held through a drag.
#[derive(Clone, Copy, Debug, Default, PartialEq)]
pub struct Keys {
    pub shift: bool,
    pub alt: bool,
    pub cmd: bool,
}

/// The map of the page a drag from `from` to `to` (page units) makes of
/// the selection framed by `frame`.
pub fn drag_map(gesture: &Gesture, frame: &SelectionFrame, from: P, to: P, keys: Keys) -> Affine {
    match gesture {
        Gesture::Move | Gesture::Marquee { .. } => {
            let mut d = [to[0] - from[0], to[1] - from[1]];
            if keys.shift {
                // Along whichever way it's gone furthest.
                if d[0].abs() > d[1].abs() { d[1] = 0.0 } else { d[0] = 0.0 }
            }
            Affine::translate(v(d))
        }
        Gesture::Turn => {
            let c = frame.centre();
            let angle = |q: P| (q[1] - c[1]).atan2(q[0] - c[0]).to_degrees();
            let mut turn = angle(to) - angle(from);
            if keys.shift {
                turn = (turn / 15.0).round() * 15.0;
            }
            Affine::rotate(turn).about(v(c))
        }
        Gesture::Resize(grip) => {
            let placed = frame.placing();
            let Some(back) = placed.inverse() else { return Affine::IDENTITY };
            let [x, y, w, h] = frame.local;
            let box_corners = corners(frame.local);
            let (moving, fixed_x, fixed_y, along_x, along_y) = match *grip {
                Grip::Corner(i) => (box_corners[i], box_corners[(i + 2) % 4][0], box_corners[(i + 2) % 4][1], true, true),
                Grip::Edge(0) => ([x + w / 2.0, y], x, y + h, false, true),
                Grip::Edge(1) => ([x + w, y + h / 2.0], x, y, true, false),
                Grip::Edge(2) => ([x + w / 2.0, y + h], x, y, false, true),
                Grip::Edge(_) => ([x, y + h / 2.0], x + w, y, true, false),
                Grip::Turn(_) => return Affine::IDENTITY,
            };
            // The grip goes as far as the pointer has, rather than jumping
            // to it: it's taken from a little way off.
            let (start, now) = (apply(&back, from), apply(&back, to));
            let q = [moving[0] + now[0] - start[0], moving[1] + now[1] - start[1]];
            let (fx, fy) = if keys.alt { (x + w / 2.0, y + h / 2.0) } else { (fixed_x, fixed_y) };
            let factor = |q: f32, m: f32, f: f32| if (m - f).abs() < 1e-6 { 1.0 } else { (q - f) / (m - f) };
            let mut kx = if along_x { factor(q[0], moving[0], fx) } else { 1.0 };
            let mut ky = if along_y { factor(q[1], moving[1], fy) } else { 1.0 };
            // ⇧ keeps its proportions: by the way it's gone further, or for
            // an edge, the other way as much.
            if keys.shift {
                if along_x && along_y {
                    let k = kx.abs().max(ky.abs());
                    (kx, ky) = (k * kx.signum(), k * ky.signum());
                } else if along_x {
                    ky = kx.abs();
                } else {
                    kx = ky.abs();
                }
            }
            back.then(&Affine::scale(kx, ky).about(Vec2::new(fx, fy))).then(&placed)
        }
        Gesture::Skew(edge) => {
            let placed = frame.placing();
            let Some(back) = placed.inverse() else { return Affine::IDENTITY };
            let (a, b) = (apply(&back, from), apply(&back, to));
            let [_, y, _, h] = frame.local;
            // The edge opposite stays; the one dragged slides along itself.
            let (moving_y, fixed_y) = if *edge == 0 { (y, y + h) } else { (y + h, y) };
            let reach = moving_y - fixed_y;
            if reach.abs() < 1e-6 {
                return Affine::IDENTITY;
            }
            let k = (b[0] - a[0]) / reach;
            let shear = Affine([1.0, 0.0, k, 1.0, -k * fixed_y, 0.0]);
            back.then(&shear).then(&placed)
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn square() -> SelectionFrame {
        SelectionFrame { local: [0.0, 0.0, 100.0, 100.0], corners: corners([0.0, 0.0, 100.0, 100.0]) }
    }

    #[test]
    fn grips_are_found_where_they_are() {
        let f = square();
        assert_eq!(grip_at(&f, [101.0, 99.0], 1.0), Some(Grip::Corner(2)));
        assert_eq!(grip_at(&f, [50.0, 1.0], 1.0), Some(Grip::Edge(0)));
        assert_eq!(grip_at(&f, [112.0, 112.0], 1.0), Some(Grip::Turn(2)));
        assert_eq!(grip_at(&f, [50.0, 50.0], 1.0), None);
    }

    #[test]
    fn a_small_frame_is_moved_from_inside_and_resized_from_outside() {
        // 100 units at a tenth: 10 pixels a side, too small for edge grips.
        let (f, zoom) = (square(), 0.1);
        assert_eq!(roomy_edges(&f.corners, zoom), [false; 4]);
        let drawn = grips(&f.corners, zoom);
        assert_eq!(drawn.len(), 4);
        assert!(drawn[0].1[0] < 0.0 && drawn[0].1[1] < 0.0 && drawn[2].1[0] > 100.0 && drawn[2].1[1] > 100.0, "{:?}", drawn);
        assert_eq!(grip_at(&f, [10.0, 10.0], zoom), None);
        assert_eq!(grip_at(&f, [50.0, 1.0], zoom), None);
        assert_eq!(grip_at(&f, [-30.0, -30.0], zoom), Some(Grip::Corner(0)));
        // Long but thin: grips on its long edges only, taken from inside.
        let thin = SelectionFrame { local: [0.0, 0.0, 100.0, 10.0], corners: corners([0.0, 0.0, 100.0, 10.0]) };
        assert_eq!(roomy_edges(&thin.corners, 1.0), [true, false, true, false]);
        assert_eq!(grip_at(&thin, [50.0, 1.0], 1.0), Some(Grip::Edge(0)));
        assert_eq!(grip_at(&thin, [99.0, 5.0], 1.0), Some(Grip::Corner(1)));
    }

    #[test]
    fn a_corner_resizes_from_the_one_opposite() {
        let f = square();
        let m = drag_map(&Gesture::Resize(Grip::Corner(2)), &f, [100.0, 100.0], [200.0, 150.0], Keys::default());
        let close = |a: P, b: P| assert!((a[0] - b[0]).abs() < 1e-3 && (a[1] - b[1]).abs() < 1e-3, "{:?} {:?}", a, b);
        close(apply(&m, [0.0, 0.0]), [0.0, 0.0]);
        close(apply(&m, [100.0, 100.0]), [200.0, 150.0]);
        // Taken a little way off, it goes as far as the pointer, no jump.
        let off = drag_map(&Gesture::Resize(Grip::Corner(2)), &f, [104.0, 104.0], [204.0, 154.0], Keys::default());
        close(apply(&off, [100.0, 100.0]), [200.0, 150.0]);
        let even = drag_map(&Gesture::Resize(Grip::Corner(2)), &f, [100.0, 100.0], [200.0, 150.0], Keys { shift: true, ..Keys::default() });
        close(apply(&even, [100.0, 100.0]), [200.0, 200.0]);
        let turned = drag_map(&Gesture::Turn, &f, [100.0, 50.0], [50.0, 100.0], Keys::default());
        close(apply(&turned, [100.0, 50.0]), [50.0, 100.0]);
        let skewed = drag_map(&Gesture::Skew(2), &f, [50.0, 100.0], [70.0, 100.0], Keys::default());
        close(apply(&skewed, [0.0, 0.0]), [0.0, 0.0]);
        close(apply(&skewed, [0.0, 100.0]), [20.0, 100.0]);
    }
}
