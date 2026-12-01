//! What the glyph canvas does to a path, as the web editor's
//! (`webapp/frontend/src/app/fonts/glyph-edit.ts`): points found, moved
//! and deleted, segments split, converted and deleted, strokes begun,
//! carried on and closed. Each takes a path and gives back a new one.

use std::collections::BTreeSet;

use crate::glyph_path::{convert_segment, segment_start, split_segment, GlyphPath, Kind, Pt, Segment, Stroke};

/// Which point of a segment, or a stroke's start.
#[derive(Clone, Copy, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum Role {
    Start,
    To,
    /// A quadratic's control.
    C,
    C1,
    C2,
}

/// A point of a path: stroke `s`'s start (`i` -1), or segment `i`'s end
/// or control.
#[derive(Clone, Copy, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct PointRef {
    pub s: usize,
    pub i: isize,
    pub role: Role,
}

/// A segment of a path: segment `i` of stroke `s`.
#[derive(Clone, Copy, Debug, PartialEq, Eq, Hash)]
pub struct SegmentRef {
    pub s: usize,
    pub i: usize,
}

pub fn is_anchor(r: &PointRef) -> bool {
    matches!(r.role, Role::Start | Role::To)
}

pub fn get_point(path: &[Stroke], r: &PointRef) -> Option<Pt> {
    let stroke = path.get(r.s)?;
    if r.role == Role::Start {
        return Some(stroke.start);
    }
    let segment = stroke.segments.get(usize::try_from(r.i).ok()?)?;
    match (r.role, *segment) {
        (Role::To, s) => Some(s.to()),
        (Role::C, Segment::Q { c, .. }) => Some(c),
        (Role::C1, Segment::C { c1, .. }) => Some(c1),
        (Role::C2, Segment::C { c2, .. }) => Some(c2),
        _ => None,
    }
}

fn set_point(path: &mut [Stroke], r: &PointRef, p: Pt) {
    let Some(stroke) = path.get_mut(r.s) else { return };
    if r.role == Role::Start {
        stroke.start = p;
        return;
    }
    let Some(segment) = usize::try_from(r.i).ok().and_then(|i| stroke.segments.get_mut(i)) else { return };
    match (r.role, segment) {
        (Role::To, Segment::L { to } | Segment::Q { to, .. } | Segment::C { to, .. }) => *to = p,
        (Role::C, Segment::Q { c, .. }) => *c = p,
        (Role::C1, Segment::C { c1, .. }) => *c1 = p,
        (Role::C2, Segment::C { c2, .. }) => *c2 = p,
        _ => {}
    }
}

/// Every point of a path, anchors and controls, with where it is.
pub fn all_points(path: &[Stroke]) -> Vec<(PointRef, Pt)> {
    let mut points = Vec::new();
    for (s, stroke) in path.iter().enumerate() {
        points.push((PointRef { s, i: -1, role: Role::Start }, stroke.start));
        for (i, segment) in stroke.segments.iter().enumerate() {
            let i = i as isize;
            match *segment {
                Segment::Q { c, .. } => points.push((PointRef { s, i, role: Role::C }, c)),
                Segment::C { c1, c2, .. } => {
                    points.push((PointRef { s, i, role: Role::C1 }, c1));
                    points.push((PointRef { s, i, role: Role::C2 }, c2));
                }
                Segment::L { .. } => {}
            }
            points.push((PointRef { s, i, role: Role::To }, segment.to()));
        }
    }
    points
}

/// The anchor at the end of segment `i` (or the start, for -1).
fn anchor(s: usize, i: isize) -> PointRef {
    if i < 0 { PointRef { s, i: -1, role: Role::Start } } else { PointRef { s, i, role: Role::To } }
}

/// The cubic controls beside an anchor, which move with it.
fn attached_controls(path: &[Stroke], r: &PointRef) -> Vec<PointRef> {
    let Some(stroke) = path.get(r.s) else { return Vec::new() };
    let at = if r.role == Role::Start { -1 } else { r.i };
    let is_cubic = |i: isize| usize::try_from(i).ok().and_then(|i| stroke.segments.get(i)).is_some_and(|s| s.kind() == Kind::C);
    let mut controls = Vec::new();
    if at >= 0 && is_cubic(at) {
        controls.push(PointRef { s: r.s, i: at, role: Role::C2 });
    }
    if is_cubic(at + 1) {
        controls.push(PointRef { s: r.s, i: at + 1, role: Role::C1 });
    }
    controls
}

/// `refs` moved by `delta` from where they are in `base`, anchors taking
/// their cubic controls along.
pub fn move_points(base: &[Stroke], refs: &[PointRef], delta: Pt) -> GlyphPath {
    let mut path = base.to_vec();
    let mut keys: BTreeSet<PointRef> = refs.iter().copied().collect();
    for r in refs {
        if is_anchor(r) {
            keys.extend(attached_controls(base, r));
        }
    }
    for r in keys {
        if let Some(p) = get_point(base, &r) {
            set_point(&mut path, &r, Pt { x: p.x + delta.x, y: p.y + delta.y });
        }
    }
    path
}

/// Points removed: an anchor joins the segments either side of it; a
/// control simplifies its segment.
pub fn delete_points(base: &[Stroke], refs: &[PointRef]) -> GlyphPath {
    let mut path = base.to_vec();
    // Last first, so earlier references still hold.
    let mut sorted = refs.to_vec();
    sorted.sort_by(|a, b| b.s.cmp(&a.s).then(b.i.cmp(&a.i)));
    for r in sorted {
        let Some(stroke) = path.get_mut(r.s) else { continue };
        match r.role {
            Role::Start => {
                if !stroke.segments.is_empty() {
                    let first = stroke.segments.remove(0);
                    stroke.start = first.to();
                }
            }
            Role::To => {
                let Ok(i) = usize::try_from(r.i) else { continue };
                if i >= stroke.segments.len() {
                    continue;
                }
                if i + 1 < stroke.segments.len() {
                    // This segment and the next as one: from this one's
                    // start to the next one's end.
                    let next = stroke.segments[i + 1];
                    stroke.segments.splice(i..i + 2, [next]);
                } else {
                    stroke.segments.remove(i);
                }
            }
            _ => {
                let Some(i) = usize::try_from(r.i).ok().filter(|i| *i < stroke.segments.len()) else { continue };
                let segment = stroke.segments[i];
                let from = segment_start(stroke, i);
                stroke.segments[i] = convert_segment(from, &segment, if segment.kind() == Kind::C { Kind::Q } else { Kind::L });
            }
        }
    }
    path.retain(|stroke| !stroke.segments.is_empty());
    path
}

/// A segment removed, its stroke broken in two there.
pub fn delete_segment(base: &[Stroke], r: SegmentRef) -> GlyphPath {
    let mut path = base.to_vec();
    let Some(stroke) = path.get(r.s).filter(|s| r.i < s.segments.len()).cloned() else { return path };
    let before = Stroke { start: stroke.start, segments: stroke.segments[..r.i].to_vec(), closed: false };
    let after = Stroke { start: stroke.segments[r.i].to(), segments: stroke.segments[r.i + 1..].to_vec(), closed: false };
    path.splice(r.s..r.s + 1, [before, after].into_iter().filter(|s| !s.segments.is_empty()));
    path
}

/// A segment split at `t`: the path, and the anchor added.
pub fn split_at(base: &[Stroke], r: SegmentRef, t: f64) -> (GlyphPath, PointRef) {
    let mut path = base.to_vec();
    let Some(stroke) = path.get_mut(r.s).filter(|s| r.i < s.segments.len()) else { return (path, anchor(r.s, r.i as isize)) };
    let (a, b) = split_segment(segment_start(stroke, r.i), &stroke.segments[r.i], t);
    stroke.segments.splice(r.i..r.i + 1, [a, b]);
    (path, PointRef { s: r.s, i: r.i as isize, role: Role::To })
}

pub fn convert(base: &[Stroke], r: SegmentRef, kind: Kind) -> GlyphPath {
    let mut path = base.to_vec();
    if let Some(stroke) = path.get_mut(r.s).filter(|s| r.i < s.segments.len()) {
        let from = segment_start(stroke, r.i);
        stroke.segments[r.i] = convert_segment(from, &stroke.segments[r.i], kind);
    }
    path
}

/// A new stroke begun at `p`.
pub fn begin_stroke(base: &[Stroke], p: Pt) -> (GlyphPath, PointRef) {
    let mut path = base.to_vec();
    path.push(Stroke { start: p, segments: Vec::new(), closed: false });
    let s = path.len() - 1;
    (path, PointRef { s, i: -1, role: Role::Start })
}

/// A segment of `kind` to `p` added to the end of stroke `s` (or a new
/// stroke begun, if there isn't one).
pub fn extend(base: &[Stroke], s: usize, kind: Kind, p: Pt) -> (GlyphPath, PointRef) {
    if s >= base.len() {
        return begin_stroke(base, p);
    }
    let mut path = base.to_vec();
    let stroke = &mut path[s];
    let from = stroke.segments.last().map_or(stroke.start, |g| g.to());
    stroke.segments.push(convert_segment(from, &Segment::L { to: p }, kind));
    let i = stroke.segments.len() as isize - 1;
    (path, PointRef { s, i, role: Role::To })
}

/// The stroke a pen tool carries on: the one whose last anchor is
/// selected, else the last.
pub fn stroke_to_extend(path: &[Stroke], selected: &[PointRef]) -> usize {
    for r in selected {
        let Some(stroke) = path.get(r.s) else { continue };
        if !is_anchor(r) {
            continue;
        }
        let last = stroke.segments.len() as isize - 1;
        if (r.role == Role::Start && last < 0) || (r.role == Role::To && r.i == last) {
            return r.s;
        }
    }
    path.len().saturating_sub(1)
}

pub fn set_closed(base: &[Stroke], s: usize, closed: bool) -> GlyphPath {
    let mut path = base.to_vec();
    if let Some(stroke) = path.get_mut(s) {
        stroke.closed = closed;
    }
    path
}

/// A stroke drawn the other way: pooling and pressure follow the pen.
pub fn reverse(base: &[Stroke], s: usize) -> GlyphPath {
    let mut path = base.to_vec();
    let Some(stroke) = path.get(s).cloned() else { return path };
    let anchors: Vec<Pt> = std::iter::once(stroke.start).chain(stroke.segments.iter().map(|g| g.to())).collect();
    let segments = (0..stroke.segments.len()).rev().map(|i| {
        let to = anchors[i];
        match stroke.segments[i] {
            Segment::L { .. } => Segment::L { to },
            Segment::Q { c, .. } => Segment::Q { c, to },
            Segment::C { c1, c2, .. } => Segment::C { c1: c2, c2: c1, to },
        }
    }).collect();
    path[s] = Stroke { start: anchors[anchors.len() - 1], segments, closed: stroke.closed };
    path
}

/// The segments of a path, each with where it starts, for drawing and
/// hit tests.
pub fn segments_of(path: &[Stroke]) -> Vec<(SegmentRef, Pt, Segment)> {
    path.iter().enumerate().flat_map(|(s, stroke)| stroke.segments.iter().enumerate().map(move |(i, g)| (SegmentRef { s, i }, segment_start(stroke, i), *g))).collect()
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::glyph_path::{format_path, parse_path, pt};

    fn path(d: &str) -> GlyphPath {
        parse_path(d).unwrap()
    }

    fn to(s: usize, i: isize) -> PointRef {
        PointRef { s, i, role: Role::To }
    }

    #[test]
    fn an_anchor_moves_with_the_cubic_controls_beside_it() {
        let base = path("M 0 0 C 0 1 1 1 1 0 C 1 -1 2 -1 2 0");
        let moved = move_points(&base, &[to(0, 0)], pt(0.5, 0.0));
        assert_eq!(format_path(&moved), "M 0 0 C 0 1 1.5 1 1.5 0 C 1.5 -1 2 -1 2 0");
        // A control picked too moves once, not twice.
        let both = move_points(&base, &[to(0, 0), PointRef { s: 0, i: 0, role: Role::C2 }], pt(0.5, 0.0));
        assert_eq!(format_path(&both), format_path(&moved));
    }

    #[test]
    fn deleting_an_anchor_joins_its_segments_and_a_control_simplifies_its_curve() {
        assert_eq!(format_path(&delete_points(&path("M 0 0 L 1 0 L 2 1"), &[to(0, 0)])), "M 0 0 L 2 1");
        assert_eq!(format_path(&delete_points(&path("M 0 0 L 1 0 L 2 1"), &[PointRef { s: 0, i: -1, role: Role::Start }])), "M 1 0 L 2 1");
        assert_eq!(format_path(&delete_points(&path("M 0 0 Q 1 1 2 0"), &[PointRef { s: 0, i: 0, role: Role::C }])), "M 0 0 L 2 0");
        // A stroke left with nothing to draw goes.
        assert_eq!(format_path(&delete_points(&path("M 0 0 L 1 0 M 5 5 L 6 6"), &[to(0, 0)])), "M 5 5 L 6 6");
    }

    #[test]
    fn deleting_a_segment_breaks_its_stroke() {
        assert_eq!(format_path(&delete_segment(&path("M 0 0 L 1 0 L 2 0 L 3 0"), SegmentRef { s: 0, i: 1 })), "M 0 0 L 1 0 M 2 0 L 3 0");
    }

    #[test]
    fn splitting_picks_the_anchor_added() {
        let (split, added) = split_at(&path("M 0 0 L 2 0"), SegmentRef { s: 0, i: 0 }, 0.5);
        assert_eq!(format_path(&split), "M 0 0 L 1 0 L 2 0");
        assert_eq!(added, to(0, 0));
    }

    #[test]
    fn the_stroke_whose_last_anchor_is_picked_goes_on() {
        let base = path("M 0 0 L 1 0 M 5 5 L 6 6");
        assert_eq!(stroke_to_extend(&base, &[to(0, 0)]), 0);
        assert_eq!(stroke_to_extend(&base, &[PointRef { s: 0, i: -1, role: Role::Start }]), 1);
        let (extended, added) = extend(&base, 0, Kind::C, pt(1.0, 3.0));
        assert_eq!(format_path(&extended), "M 0 0 L 1 0 C 1 1 1 2 1 3 M 5 5 L 6 6");
        assert_eq!(added, to(0, 1));
    }

    #[test]
    fn a_stroke_reverses_curves_and_all() {
        assert_eq!(format_path(&reverse(&path("M 0 0 L 1 0 C 1 1 2 1 2 0"), 0)), "M 2 0 C 2 1 1 1 1 0 L 0 0");
    }
}
