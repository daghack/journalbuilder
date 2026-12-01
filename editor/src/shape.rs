//! Paths as the pen and the direct-selection tool edit them: strokes of
//! anchors joined by lines and curves, read from path data and written
//! back to it.

use std::collections::BTreeSet;
use std::str::FromStr;

use scribe::journal::paths::{PathCmd, StrokePath};

use crate::geometry::{path_data, P};

/// How a stroke goes from one anchor to the next.
#[derive(Clone, Copy, Debug, PartialEq)]
pub enum Seg {
    Line,
    /// A quadratic curve, by its control point.
    Quad(P),
    /// A cubic curve, by its control points: the one out of the anchor it
    /// leaves, and the one into the anchor it reaches.
    Cubic(P, P),
}

/// Anchors, each joined to the next by a segment; a closed stroke's last
/// segment goes back to its first anchor.
#[derive(Clone, Debug, PartialEq)]
pub struct Stroke {
    pub points: Vec<P>,
    /// `segs[i]` goes from `points[i]` to the anchor after it.
    pub segs: Vec<Seg>,
    pub closed: bool,
}

/// A path, as its strokes.
#[derive(Clone, Debug, Default, PartialEq)]
pub struct Shape {
    pub strokes: Vec<Stroke>,
}

/// A point of a shape that can be taken hold of: an anchor (stroke,
/// anchor), or a curve's control point (stroke, segment, which: 0 or 1).
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum Part {
    Anchor(usize, usize),
    Control(usize, usize, usize),
}

/// Points this close are the same point.
const SAME: f32 = 1e-3;
/// Handles this near a straight line through their anchor make it smooth
/// (the cosine of the angle between them).
const SMOOTH: f32 = 0.9985;

fn lerp(a: P, b: P, t: f32) -> P {
    [a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t]
}

fn dist(a: P, b: P) -> f32 {
    (a[0] - b[0]).hypot(a[1] - b[1])
}

impl Seg {
    /// The point `t` of the way along it, from anchor `a` to anchor `b`.
    pub fn at(&self, a: P, b: P, t: f32) -> P {
        match *self {
            Seg::Line => lerp(a, b, t),
            Seg::Quad(c) => lerp(lerp(a, c, t), lerp(c, b, t), t),
            Seg::Cubic(c1, c2) => {
                let (ab, bc, cd) = (lerp(a, c1, t), lerp(c1, c2, t), lerp(c2, b, t));
                lerp(lerp(ab, bc, t), lerp(bc, cd, t), t)
            }
        }
    }

    /// It cut at `t`: the first part, the anchor between, the second.
    pub fn split(&self, a: P, b: P, t: f32) -> (Seg, P, Seg) {
        match *self {
            Seg::Line => (Seg::Line, lerp(a, b, t), Seg::Line),
            Seg::Quad(c) => {
                let (ac, cb) = (lerp(a, c, t), lerp(c, b, t));
                (Seg::Quad(ac), lerp(ac, cb, t), Seg::Quad(cb))
            }
            Seg::Cubic(c1, c2) => {
                let (ab, bc, cd) = (lerp(a, c1, t), lerp(c1, c2, t), lerp(c2, b, t));
                let (abc, bcd) = (lerp(ab, bc, t), lerp(bc, cd, t));
                (Seg::Cubic(ab, abc), lerp(abc, bcd, t), Seg::Cubic(bcd, cd))
            }
        }
    }

    /// Its control points as a cubic's, from `a` to `b`: a line's are its
    /// ends.
    pub fn as_cubic(&self, a: P, b: P) -> (P, P) {
        match *self {
            Seg::Line => (a, b),
            Seg::Quad(c) => (lerp(a, c, 2.0 / 3.0), lerp(b, c, 2.0 / 3.0)),
            Seg::Cubic(c1, c2) => (c1, c2),
        }
    }

    pub fn controls(&self) -> Vec<P> {
        match *self {
            Seg::Line => Vec::new(),
            Seg::Quad(c) => vec![c],
            Seg::Cubic(c1, c2) => vec![c1, c2],
        }
    }

    /// The segment from `a`, with a handle `out` of it or none, to `b`,
    /// with a handle `into` it or none.
    pub fn between(a: P, out: Option<P>, b: P, into: Option<P>) -> Seg {
        match (out, into) {
            (None, None) => Seg::Line,
            (Some(o), None) => Seg::Cubic(o, b),
            (None, Some(i)) => Seg::Cubic(a, i),
            (Some(o), Some(i)) => Seg::Cubic(o, i),
        }
    }
}

impl Stroke {
    /// A stroke of one anchor, to go on from.
    pub fn at(q: P) -> Stroke {
        Stroke { points: vec![q], segs: Vec::new(), closed: false }
    }

    /// The anchor segment `seg` reaches.
    pub fn end_of(&self, seg: usize) -> usize {
        (seg + 1) % self.points.len()
    }

    /// The segment into anchor `point`, if there's one.
    pub fn seg_into(&self, point: usize) -> Option<usize> {
        if point > 0 {
            Some(point - 1)
        } else if self.closed {
            self.segs.len().checked_sub(1)
        } else {
            None
        }
    }

    /// The segment out of anchor `point`, if there's one.
    pub fn seg_out_of(&self, point: usize) -> Option<usize> {
        (point < self.segs.len()).then_some(point)
    }

    /// Segment `seg`'s anchors.
    pub fn ends(&self, seg: usize) -> (P, P) {
        (self.points[seg], self.points[self.end_of(seg)])
    }
}

impl Shape {
    pub fn parse(d: &str) -> Result<Shape, String> {
        Ok(Shape::from_path(&StrokePath::from_str(d)?))
    }

    pub fn from_path(path: &StrokePath) -> Shape {
        let mut strokes = Vec::new();
        let mut open: Option<Stroke> = None;
        let mut at: P = [0.0, 0.0];
        for command in path.commands() {
            let (seg, to) = match *command {
                PathCmd::MoveTo(x, y) => {
                    strokes.extend(open.take());
                    at = [x, y];
                    open = Some(Stroke::at(at));
                    continue;
                }
                PathCmd::LineTo(x, y) => (Seg::Line, [x, y]),
                PathCmd::QuadraticCurveTo(cx, cy, x, y) => (Seg::Quad([cx, cy]), [x, y]),
                PathCmd::CubicCurveTo(ax, ay, bx, by, x, y) => (Seg::Cubic([ax, ay], [bx, by]), [x, y]),
                PathCmd::ClosePath => {
                    if let Some(mut stroke) = open.take() {
                        let back = stroke.points.len() > 1 && stroke.points.last().is_some_and(|q| dist(*q, stroke.points[0]) < SAME);
                        if back {
                            // Its last segment comes back to the start:
                            // that's the one that closes it.
                            stroke.points.pop();
                        } else {
                            stroke.segs.push(Seg::Line);
                        }
                        stroke.closed = true;
                        at = stroke.points[0];
                        strokes.push(stroke);
                    }
                    continue;
                }
            };
            let stroke = open.get_or_insert_with(|| Stroke::at(at));
            stroke.segs.push(seg);
            stroke.points.push(to);
            at = to;
        }
        strokes.extend(open.take());
        Shape { strokes }
    }

    pub fn to_path(&self) -> StrokePath {
        let mut commands = Vec::new();
        for stroke in &self.strokes {
            let Some(&first) = stroke.points.first() else { continue };
            commands.push(PathCmd::MoveTo(first[0], first[1]));
            for (i, seg) in stroke.segs.iter().enumerate() {
                let to = stroke.points[stroke.end_of(i)];
                let closing = stroke.closed && i + 1 == stroke.segs.len();
                match *seg {
                    // Closing draws it.
                    Seg::Line if closing => {}
                    Seg::Line => commands.push(PathCmd::LineTo(to[0], to[1])),
                    Seg::Quad(c) => commands.push(PathCmd::QuadraticCurveTo(c[0], c[1], to[0], to[1])),
                    Seg::Cubic(a, b) => commands.push(PathCmd::CubicCurveTo(a[0], a[1], b[0], b[1], to[0], to[1])),
                }
            }
            if stroke.closed {
                commands.push(PathCmd::ClosePath);
            }
        }
        StrokePath::from_commands(commands)
    }

    /// Its path data, as the files keep it.
    pub fn data(&self) -> String {
        path_data(&self.to_path())
    }

    pub fn is_empty(&self) -> bool {
        self.strokes.iter().all(|s| s.points.is_empty())
    }

    /// Every anchor.
    pub fn anchors(&self) -> Vec<(Part, P)> {
        self.strokes.iter().enumerate().flat_map(|(s, stroke)| stroke.points.iter().enumerate().map(move |(i, q)| (Part::Anchor(s, i), *q))).collect()
    }

    /// Every control point, with the anchors its handle is drawn from (a
    /// cubic's from the anchor it belongs to, a quadratic's from both).
    pub fn controls(&self) -> Vec<(Part, P, Vec<P>)> {
        let mut out = Vec::new();
        for (s, stroke) in self.strokes.iter().enumerate() {
            for (g, seg) in stroke.segs.iter().enumerate() {
                let (a, b) = stroke.ends(g);
                match *seg {
                    Seg::Line => {}
                    Seg::Quad(c) => out.push((Part::Control(s, g, 0), c, vec![a, b])),
                    Seg::Cubic(c1, c2) => {
                        out.push((Part::Control(s, g, 0), c1, vec![a]));
                        out.push((Part::Control(s, g, 1), c2, vec![b]));
                    }
                }
            }
        }
        out
    }

    pub fn get(&self, part: Part) -> Option<P> {
        match part {
            Part::Anchor(s, i) => self.strokes.get(s)?.points.get(i).copied(),
            Part::Control(s, g, w) => self.strokes.get(s)?.segs.get(g)?.controls().get(w).copied(),
        }
    }

    fn set(&mut self, part: Part, q: P) {
        match part {
            Part::Anchor(s, i) => self.strokes[s].points[i] = q,
            Part::Control(s, g, w) => match &mut self.strokes[s].segs[g] {
                Seg::Quad(c) => *c = q,
                Seg::Cubic(a, b) => {
                    if w == 0 {
                        *a = q
                    } else {
                        *b = q
                    }
                }
                Seg::Line => {}
            },
        }
    }

    /// The handles that go with anchor `point` of stroke `s`: a cubic's
    /// control points beside it.
    fn handles_of(&self, s: usize, point: usize) -> Vec<Part> {
        let stroke = &self.strokes[s];
        let mut handles = Vec::new();
        if let Some(g) = stroke.seg_into(point).filter(|g| matches!(stroke.segs[*g], Seg::Cubic(..))) {
            handles.push(Part::Control(s, g, 1));
        }
        if let Some(g) = stroke.seg_out_of(point).filter(|g| matches!(stroke.segs[*g], Seg::Cubic(..))) {
            handles.push(Part::Control(s, g, 0));
        }
        handles
    }

    /// The handle across anchor from control `part`, and that anchor: a
    /// cubic's, for a cubic's control.
    fn across(&self, part: Part) -> Option<(Part, P)> {
        let Part::Control(s, g, w) = part else { return None };
        let stroke = self.strokes.get(s)?;
        let Seg::Cubic(..) = stroke.segs.get(g)? else { return None };
        let (anchor, other) = if w == 0 {
            (g, stroke.seg_into(g).map(|o| Part::Control(s, o, 1)))
        } else {
            let anchor = stroke.end_of(g);
            (anchor, stroke.seg_out_of(anchor).map(|o| Part::Control(s, o, 0)))
        };
        let other = other.filter(|o| matches!(o, Part::Control(_, o, _) if matches!(stroke.segs[*o], Seg::Cubic(..))))?;
        (other != part).then_some((other, stroke.points[anchor]))
    }

    /// It with `parts` moved `by`: an anchor's handles go with it, and a
    /// handle dragged alone keeps the one across its anchor in line with
    /// it, if it was, when `smooth`.
    pub fn moved(&self, parts: &[Part], by: [f32; 2], smooth: bool) -> Shape {
        let mut moving: BTreeSet<Part> = parts.iter().copied().filter(|p| self.get(*p).is_some()).collect();
        for part in parts {
            if let Part::Anchor(s, i) = *part {
                if self.get(*part).is_some() {
                    moving.extend(self.handles_of(s, i));
                }
            }
        }
        let mut out = self.clone();
        for part in &moving {
            if let Some(q) = self.get(*part) {
                out.set(*part, [q[0] + by[0], q[1] + by[1]]);
            }
        }
        if let [part @ Part::Control(..)] = parts {
            if smooth {
                if let (Some((other, anchor)), Some(was), Some(now)) = (self.across(*part), self.get(*part), out.get(*part)) {
                    let o = self.get(other).expect("a handle");
                    let (u, w) = ([anchor[0] - was[0], anchor[1] - was[1]], [o[0] - anchor[0], o[1] - anchor[1]]);
                    let (lu, lw) = (u[0].hypot(u[1]), w[0].hypot(w[1]));
                    let pull = [anchor[0] - now[0], anchor[1] - now[1]];
                    let lp = pull[0].hypot(pull[1]);
                    if lu > SAME && lw > SAME && lp > SAME && (u[0] * w[0] + u[1] * w[1]) / (lu * lw) > SMOOTH {
                        out.set(other, [anchor[0] + pull[0] / lp * lw, anchor[1] + pull[1] / lp * lw]);
                    }
                }
            }
        }
        out
    }

    /// The segment nearest `q`: its stroke, its index, how far along it,
    /// and how far from `q`.
    pub fn nearest(&self, q: P) -> Option<(usize, usize, f32, f32)> {
        const STEPS: usize = 48;
        let mut best: Option<(usize, usize, f32, f32)> = None;
        for (s, stroke) in self.strokes.iter().enumerate() {
            for (g, seg) in stroke.segs.iter().enumerate() {
                let (a, b) = stroke.ends(g);
                let (mut t_best, mut d_best) = (0.0, f32::INFINITY);
                for k in 0..=STEPS {
                    let t = k as f32 / STEPS as f32;
                    let d = dist(seg.at(a, b, t), q);
                    if d < d_best {
                        (t_best, d_best) = (t, d);
                    }
                }
                let mut step = 1.0 / STEPS as f32;
                for _ in 0..12 {
                    step /= 2.0;
                    for t in [t_best - step, t_best + step] {
                        if (0.0..=1.0).contains(&t) {
                            let d = dist(seg.at(a, b, t), q);
                            if d < d_best {
                                (t_best, d_best) = (t, d);
                            }
                        }
                    }
                }
                if best.is_none_or(|(.., d)| d_best < d) {
                    best = Some((s, g, t_best, d_best));
                }
            }
        }
        best
    }

    /// Segment `g` of stroke `s` cut at `t` by a new anchor, which it
    /// gives.
    pub fn split(&mut self, s: usize, g: usize, t: f32) -> Part {
        let stroke = &mut self.strokes[s];
        let (a, b) = stroke.ends(g);
        let (first, q, second) = stroke.segs[g].split(a, b, t);
        stroke.segs[g] = first;
        stroke.segs.insert(g + 1, second);
        stroke.points.insert(g + 1, q);
        Part::Anchor(s, g + 1)
    }

    /// It without the anchors among `parts`: the segments either side of
    /// each join into one, and strokes left with fewer than two anchors go.
    pub fn without(&self, parts: &[Part]) -> Shape {
        let mut anchors: Vec<(usize, usize)> = parts.iter().filter_map(|p| if let Part::Anchor(s, i) = *p { Some((s, i)) } else { None }).collect();
        anchors.sort_unstable();
        anchors.dedup();
        let mut out = self.clone();
        for &(s, i) in anchors.iter().rev() {
            if out.strokes.get(s).is_some_and(|stroke| i < stroke.points.len()) {
                out.remove_anchor(s, i);
            }
        }
        out.strokes.retain(|stroke| stroke.points.len() >= 2);
        out
    }

    fn remove_anchor(&mut self, s: usize, i: usize) {
        let stroke = &mut self.strokes[s];
        match (stroke.seg_into(i), stroke.seg_out_of(i)) {
            (Some(into), Some(out)) if into != out => {
                let (before, here, after) = (stroke.points[into], stroke.points[i], stroke.points[stroke.end_of(out)]);
                let joined = match (stroke.segs[into], stroke.segs[out]) {
                    (Seg::Line, Seg::Line) => Seg::Line,
                    (x, y) => Seg::Cubic(x.as_cubic(before, here).0, y.as_cubic(here, after).1),
                };
                stroke.segs[into] = joined;
                stroke.segs.remove(out);
                stroke.points.remove(i);
            }
            (None, Some(out)) => {
                stroke.segs.remove(out);
                stroke.points.remove(i);
            }
            (Some(into), _) => {
                stroke.segs.remove(into);
                stroke.points.remove(i);
                if stroke.closed && stroke.points.len() < 2 {
                    stroke.closed = false;
                    stroke.segs.clear();
                }
            }
            (None, None) => {
                stroke.points.remove(i);
            }
        }
    }

    /// Anchor `i` of stroke `s` made smooth: its handle out of it at
    /// `out`, and the one into it across from that.
    pub fn pull(&mut self, s: usize, i: usize, out: P) {
        let stroke = &mut self.strokes[s];
        let anchor = stroke.points[i];
        let into = [2.0 * anchor[0] - out[0], 2.0 * anchor[1] - out[1]];
        if let Some(g) = stroke.seg_out_of(i) {
            let (a, b) = stroke.ends(g);
            let (_, c2) = stroke.segs[g].as_cubic(a, b);
            stroke.segs[g] = Seg::Cubic(out, c2);
        }
        if let Some(g) = stroke.seg_into(i) {
            let (a, b) = stroke.ends(g);
            let (c1, _) = stroke.segs[g].as_cubic(a, b);
            stroke.segs[g] = Seg::Cubic(c1, into);
        }
    }

    /// Anchor `i` of stroke `s` made a corner: its handles taken back into
    /// it, and a curve left with none a line.
    pub fn corner(&mut self, s: usize, i: usize) {
        let stroke = &mut self.strokes[s];
        let anchor = stroke.points[i];
        for (g, out) in [(stroke.seg_out_of(i), true), (stroke.seg_into(i), false)] {
            let Some(g) = g else { continue };
            let (a, b) = stroke.ends(g);
            let (mut c1, mut c2) = stroke.segs[g].as_cubic(a, b);
            if out {
                c1 = anchor;
            } else {
                c2 = anchor;
            }
            stroke.segs[g] = if dist(c1, a) < SAME && dist(c2, b) < SAME { Seg::Line } else { Seg::Cubic(c1, c2) };
        }
    }

    /// Whether every stroke is closed.
    pub fn closed(&self) -> bool {
        !self.strokes.is_empty() && self.strokes.iter().all(|s| s.closed)
    }

    /// Every stroke closed with a line back to its start, or opened where
    /// it closed.
    pub fn set_closed(&mut self, closed: bool) {
        for stroke in &mut self.strokes {
            if stroke.closed == closed || stroke.points.len() < 2 {
                continue;
            }
            if closed {
                stroke.segs.push(Seg::Line);
            } else {
                stroke.segs.pop();
            }
            stroke.closed = closed;
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn same_drawing(a: &str, b: &str) {
        let (a, b) = (Shape::parse(a).expect("a"), Shape::parse(b).expect("b"));
        let flat = |s: &Shape| crate::geometry::flatten(&s.to_path());
        assert_eq!(flat(&a), flat(&b));
    }

    #[test]
    fn paths_come_back_as_they_went() {
        for d in ["M 0 0 L 10 0 L 10 10", "M 0 0 C 5 0 10 5 10 10 Q 20 20 30 10 Z", "M 0 0 L 10 0 L 10 10 Z M 20 20 L 30 30", "M 1.5 2 Q 4 8 9 2"] {
            let shape = Shape::parse(d).expect("parses");
            assert_eq!(shape.data(), d);
        }
        // A curve back to the start is what closes it.
        let shape = Shape::parse("M 0 0 L 10 0 C 10 10 0 10 0 0 Z").expect("parses");
        assert_eq!(shape.strokes[0].points.len(), 2);
        assert_eq!(shape.data(), "M 0 0 L 10 0 C 10 10 0 10 0 0 Z");
        same_drawing("M 0 0 L 10 0 L 0 0 Z", "M 0 0 L 10 0 Z");
    }

    #[test]
    fn anchors_take_their_handles_with_them() {
        let shape = Shape::parse("M 0 0 C 0 5 5 10 10 10 C 15 10 20 5 20 0").expect("parses");
        let moved = shape.moved(&[Part::Anchor(0, 1)], [1.0, 2.0], true);
        assert_eq!(moved.data(), "M 0 0 C 0 5 6 12 11 12 C 16 12 20 5 20 0");
    }

    #[test]
    fn a_smooth_anchor_keeps_its_handles_in_line() {
        let shape = Shape::parse("M 0 0 C 0 5 5 10 10 10 C 15 10 20 5 20 0").expect("parses");
        // Its handle out pulled up: the one in turns to match, as long as
        // it was.
        let moved = shape.moved(&[Part::Control(0, 1, 0)], [0.0, -5.0], true);
        let (c2, c1) = (moved.get(Part::Control(0, 0, 1)).expect("in"), moved.get(Part::Control(0, 1, 0)).expect("out"));
        assert!(((c2[0] - 10.0) * (c1[1] - 10.0) - (c2[1] - 10.0) * (c1[0] - 10.0)).abs() < 1e-3, "in line: {:?} {:?}", c2, c1);
        assert!((dist(c2, [10.0, 10.0]) - 5.0).abs() < 1e-3, "the same length");
        // With smooth off it stays.
        assert_eq!(shape.moved(&[Part::Control(0, 1, 0)], [0.0, -5.0], false).get(Part::Control(0, 0, 1)), Some([5.0, 10.0]));
    }

    #[test]
    fn anchors_are_added_and_taken_away() {
        let mut shape = Shape::parse("M 0 0 L 10 0 L 10 10 Z").expect("parses");
        assert_eq!(shape.split(0, 0, 0.5), Part::Anchor(0, 1));
        assert_eq!(shape.data(), "M 0 0 L 5 0 L 10 0 L 10 10 Z");
        // The closing segment cut.
        let mut closing = Shape::parse("M 0 0 L 10 0 L 10 10 Z").expect("parses");
        closing.split(0, 2, 0.5);
        assert_eq!(closing.data(), "M 0 0 L 10 0 L 10 10 L 5 5 Z");
        // Taken away: lines join into a line, a curve and a line into a
        // curve keeping the outer handles.
        assert_eq!(shape.without(&[Part::Anchor(0, 1)]).data(), "M 0 0 L 10 0 L 10 10 Z");
        assert_eq!(shape.without(&[Part::Anchor(0, 0)]).data(), "M 5 0 L 10 0 L 10 10 Z");
        let curve = Shape::parse("M 0 0 C 0 5 5 10 10 10 L 20 0").expect("parses");
        assert_eq!(curve.without(&[Part::Anchor(0, 1)]).data(), "M 0 0 C 0 5 20 0 20 0");
        // Too few anchors left, and it's gone.
        assert!(Shape::parse("M 0 0 L 10 0").expect("parses").without(&[Part::Anchor(0, 0)]).is_empty());
    }

    #[test]
    fn the_nearest_point_is_found() {
        let shape = Shape::parse("M 0 0 L 10 0 Q 20 0 20 10").expect("parses");
        let (s, g, t, d) = shape.nearest([4.0, 1.0]).expect("near");
        assert_eq!((s, g), (0, 0));
        assert!((t - 0.4).abs() < 1e-3 && (d - 1.0).abs() < 1e-3);
        assert_eq!(shape.nearest([20.0, 10.5]).map(|n| n.1), Some(1));
    }

    #[test]
    fn anchors_turn_smooth_and_back() {
        let mut shape = Shape::parse("M 0 0 L 10 0 L 20 0").expect("parses");
        shape.pull(0, 1, [15.0, 5.0]);
        assert_eq!(shape.data(), "M 0 0 C 0 0 5 -5 10 0 C 15 5 20 0 20 0");
        shape.corner(0, 1);
        assert_eq!(shape.data(), "M 0 0 L 10 0 L 20 0");
    }

    #[test]
    fn strokes_open_and_close() {
        let mut shape = Shape::parse("M 0 0 L 10 0 L 10 10").expect("parses");
        assert!(!shape.closed());
        shape.set_closed(true);
        assert_eq!(shape.data(), "M 0 0 L 10 0 L 10 10 Z");
        shape.set_closed(false);
        assert_eq!(shape.data(), "M 0 0 L 10 0 L 10 10");
    }
}
