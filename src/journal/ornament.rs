//! Ornament: art set round a frame (corners mirrored or turned into place,
//! the sides filled with whole repeats), art repeated along any path and
//! bent to it, and bands woven over and under one another, as knotwork is.
//!
//! Art is named parts, as a glyph's are. A part named "fill" or "fill_..."
//! is a shape: each copy's inside by the holes rule, and every copy's
//! together one shape. The other parts are lines. Art is fitted by the
//! bounds of all its parts: their top left is (0, 0) and their bottom
//! right (1, 1).

use std::collections::{BTreeMap, VecDeque};

use i_overlay::core::fill_rule::FillRule as Fill;
use i_overlay::core::overlay_rule::OverlayRule;
use i_overlay::float::overlay::{FloatOverlay, OverlayOptions};
use i_overlay::mesh::float::stroke::offset::StrokeOffset;
use i_overlay::mesh::float::style::{LineCap, LineJoin, StrokeStyle};
use parry2d::math::Vec2;

use super::hatch::FillRule;
use super::path_ops::{self, Point, Shapes};
use super::paths::{PathCmd, StrokePath};
use super::symbol::is_fill_part;

/// How far curves may stray from the lines they're flattened to.
const TOLERANCE: f32 = 0.05;

/// Art to set: named parts, and the box they're fitted by.
#[derive(Clone, Debug)]
pub struct Art {
    parts: Vec<(String, StrokePath)>,
    min: Vec2,
    size: Vec2,
}

impl Art {
    /// Art of `parts`, fitted by their bounds; an error if those have no
    /// width or no height.
    pub fn new(parts: Vec<(String, StrokePath)>) -> Result<Art, String> {
        let (min, max) = parts.iter().filter_map(|(_, path)| path.bounds())
            .reduce(|(min, max), (lo, hi)| (min.min(lo), max.max(hi)))
            .unwrap_or_default();
        let size = max - min;
        if !(size.x > 0.0 && size.y > 0.0) {
            return Err("the art should have lines that span some width and some height".into());
        }
        Ok(Art { parts, min, size })
    }

    /// How long it is for how high.
    fn aspect(&self) -> f32 {
        self.size.x / self.size.y
    }

    /// Its height.
    pub fn height(&self) -> f32 {
        self.size.y
    }

    /// Its parts with every point (control points too) put where `f` takes
    /// it, given as a fraction of the art's box.
    fn mapped(&self, f: impl Fn(Vec2) -> Vec2) -> Vec<(String, StrokePath)> {
        self.parts.iter().map(|(name, path)| {
            let mut path = path.clone();
            path.map_points(|p| f((p - self.min) / self.size));
            (name.clone(), path)
        }).collect()
    }
}

/// Copies of art as one set of parts, by name: lines one after another,
/// and shapes (each copy's inside by the holes rule) as the one shape they
/// make together.
fn gather(copies: Vec<Vec<(String, StrokePath)>>) -> Vec<(String, StrokePath)> {
    let mut parts: BTreeMap<String, StrokePath> = BTreeMap::new();
    for copy in copies {
        for (name, path) in copy {
            let path = if is_fill_part(&name) { path_ops::region(&path, FillRule::Holes) } else { path };
            parts.entry(name).or_default().append(path);
        }
    }
    parts.into_iter().map(|(name, path)| {
        // Each copy's shape is wound as the nonzero rule fills it, so this
        // is their union.
        let path = if is_fill_part(&name) { path_ops::region(&path, FillRule::NonZero) } else { path };
        (name, path)
    }).collect()
}

/// A frame's sides, clockwise from the top.
pub const SIDES: [&str; 4] = ["top", "right", "bottom", "left"];

/// What `frame` draws.
pub struct FrameSettings {
    pub center: Vec2,
    pub width: f32,
    pub height: f32,
    /// How broad its border is.
    pub breadth: f32,
    /// Art for the corners, fitted to the top left's square and mirrored
    /// (or turned) into the others.
    pub corner: Option<Art>,
    /// Art for the sides, its top outward, repeated between the corners.
    pub edge: Option<Art>,
    /// Corners mirrored into place, not turned.
    pub mirror: bool,
    /// Which sides are drawn, as `SIDES`; a corner is drawn where a side
    /// it ends is.
    pub sides: [bool; 4],
    /// Room left between the side art's repeats.
    pub gap: f32,
    /// The border's outlines, as a part "rules".
    pub rules: bool,
}

/// A frame: its parts, as its art's are named, and "rules".
pub fn frame(s: &FrameSettings) -> Vec<(String, StrokePath)> {
    let v = Vec2::new;
    let b = s.breadth;
    let (x0, y0) = (s.center.x - s.width / 2.0, s.center.y - s.height / 2.0);
    let (x1, y1) = (x0 + s.width, y0 + s.height);
    let [top, right, bottom, left] = s.sides;
    let mut copies = Vec::new();
    if let Some(art) = &s.corner {
        let drawn = [top || left, top || right, bottom || right, bottom || left];
        for k in (0..4).filter(|&k| drawn[k]) {
            copies.push(art.mapped(|f| {
                // Across the art and down it, from its outer corner.
                let (a, d) = (f.x * b, f.y * b);
                match (k, s.mirror) {
                    (0, _) => v(x0 + a, y0 + d),
                    (1, true) => v(x1 - a, y0 + d),
                    (1, false) => v(x1 - d, y0 + a),
                    (2, _) => v(x1 - a, y1 - d),
                    (3, true) => v(x0 + a, y1 - d),
                    _ => v(x0 + d, y1 - a),
                }
            }));
        }
    }
    if let Some(art) = &s.edge {
        for k in (0..4).filter(|&k| s.sides[k]) {
            let length = if k % 2 == 0 { s.width } else { s.height } - 2.0 * b;
            if length <= 0.0 {
                continue;
            }
            let count = (length / (b * art.aspect() + s.gap)).round().max(1.0) as usize;
            let cell = length / count as f32;
            let long = (cell - s.gap).max(cell * 0.05);
            for i in 0..count {
                let start = i as f32 * cell + (cell - long) / 2.0;
                copies.push(art.mapped(|f| {
                    // Along the side, clockwise, and in from its outer edge.
                    let (a, d) = (start + f.x * long, f.y * b);
                    match k {
                        0 => v(x0 + b + a, y0 + d),
                        1 => v(x1 - d, y0 + b + a),
                        2 => v(x1 - b - a, y1 - d),
                        _ => v(x0 + d, y1 - b - a),
                    }
                }));
            }
        }
    }
    if s.rules {
        let rect = |a: Vec2, c: Vec2| vec![a, v(c.x, a.y), c, v(a.x, c.y)];
        let bands: Vec<Vec<Vec2>> = [
            (top, rect(v(x0, y0), v(x1, y0 + b))),
            (right, rect(v(x1 - b, y0), v(x1, y1))),
            (bottom, rect(v(x0, y1 - b), v(x1, y1))),
            (left, rect(v(x0, y0), v(x0 + b, y1))),
        ].into_iter().filter(|(drawn, _)| *drawn).map(|(_, r)| r).collect();
        copies.push(vec![("rules".to_string(), path_ops::union_of(&bands))]);
    }
    gather(copies)
}

/// What `band` draws.
pub struct BandSettings {
    /// How broad the band is; the art's own height if not given.
    pub breadth: Option<f32>,
    /// How many repeats along each subpath; as many whole ones as fit best
    /// if not given.
    pub count: Option<usize>,
    /// How far the band's middle is to the left of the path (to its right
    /// if negative).
    pub offset: f32,
    /// The art's top on the path's right, not its left.
    pub flip: bool,
    /// Room left between repeats.
    pub gap: f32,
}

/// Art repeated along each of `path`'s subpaths and bent to it, its top
/// on the path's left (outward on a path that runs clockwise, as circles
/// and rectangles do): its parts, as the art's are named.
pub fn band(path: &StrokePath, art: &Art, s: &BandSettings) -> Vec<(String, StrokePath)> {
    let b = s.breadth.unwrap_or(art.size.y);
    let step = (b / 8.0).clamp(0.2, 10.0);
    let mut copies = Vec::new();
    for spine in Spine::of(path) {
        let length = spine.length();
        let count = s.count.unwrap_or_else(|| (length / (b * art.aspect() + s.gap)).round().max(1.0) as usize);
        if count == 0 {
            continue;
        }
        let cell = length / count as f32;
        let long = (cell - s.gap).max(cell * 0.05);
        for i in 0..count {
            let start = i as f32 * cell + (cell - long) / 2.0;
            // Laid out straight, along x and out to the left in y...
            let straight = art.mapped(|f| {
                let out = if s.flip { f.y - 0.5 } else { 0.5 - f.y };
                Vec2::new(start + f.x * long, out * b + s.offset)
            });
            // ...then bent to the path.
            copies.push(straight.into_iter().map(|(name, p)| {
                let bent = path_ops::warp(&p, step, |q| Ok::<_, ()>(spine.place(q.x, q.y))).unwrap_or_default();
                (name, bent)
            }).collect());
        }
    }
    gather(copies)
}

/// A line to set art along or weave: its points (a ring's last is its
/// first again), how far along each is, and the way out to its left
/// there, longer at a corner as a mitre's point is.
struct Spine {
    points: Vec<Vec2>,
    at: Vec<f32>,
    left: Vec<Vec2>,
    ring: bool,
}

impl Spine {
    /// A spine for each of `path`'s subpaths with some length.
    fn of(path: &StrokePath) -> Vec<Spine> {
        path.flattened(TOLERANCE).into_iter().filter_map(|(points, closed)| Spine::new(points, closed)).collect()
    }

    /// A closed subpath is a ring, and so is one that comes back to its
    /// start (as circles do, drawn on a little past it), going round once.
    fn new(mut points: Vec<Vec2>, closed: bool) -> Option<Spine> {
        points.dedup_by(|a, b| a.distance(*b) < 1e-4);
        let back = (2..points.len()).find(|&k| points[k].distance(points[0]) < 1e-3);
        if let Some(k) = back {
            points.truncate(k);
        }
        let ring = closed || back.is_some();
        if ring && points.len() > 2 && points[points.len() - 1].distance(points[0]) < 1e-3 {
            points.pop();
        }
        if points.len() < 2 {
            return None;
        }
        if ring {
            points.push(points[0]);
        }
        let n = points.len();
        let mut at = vec![0.0];
        for w in points.windows(2) {
            at.push(at[at.len() - 1] + w[0].distance(w[1]));
        }
        if !(at[n - 1] > 0.0) {
            return None;
        }
        // Segment i's left: facing along it, the page's y down.
        let normal = |i: usize| {
            let d = (points[i + 1] - points[i]).normalize_or_zero();
            Vec2::new(d.y, -d.x)
        };
        let segments = n - 1;
        let left = (0..n).map(|i| {
            let before = if i > 0 { Some(normal(i - 1)) } else if ring { Some(normal(segments - 1)) } else { None };
            let after = if i < segments { Some(normal(i)) } else if ring { Some(normal(0)) } else { None };
            match (before, after) {
                (Some(a), Some(b)) => {
                    let m = (a + b).normalize_or(b);
                    m / m.dot(b).max(0.4)
                }
                (Some(a), None) => a,
                (None, Some(b)) => b,
                (None, None) => Vec2::ZERO,
            }
        }).collect();
        Some(Spine { points, at, left, ring })
    }

    fn length(&self) -> f32 {
        self.at[self.at.len() - 1]
    }

    /// The point `along` the spine and `out` to its left (to its right if
    /// negative): round and round a ring; straight on past an open line's
    /// ends.
    fn place(&self, along: f32, out: f32) -> Vec2 {
        let (length, n) = (self.length(), self.points.len());
        let s = if self.ring { along.rem_euclid(length) } else { along };
        if !self.ring && s < 0.0 {
            let d = (self.points[1] - self.points[0]).normalize_or_zero();
            return self.points[0] + d * s + self.left[0] * out;
        }
        if !self.ring && s > length {
            let d = (self.points[n - 1] - self.points[n - 2]).normalize_or_zero();
            return self.points[n - 1] + d * (s - length) + self.left[n - 1] * out;
        }
        let i = self.at.partition_point(|&a| a <= s).clamp(1, n - 1);
        let span = self.at[i] - self.at[i - 1];
        let t = if span > 0.0 { ((s - self.at[i - 1]) / span).clamp(0.0, 1.0) } else { 0.0 };
        self.points[i - 1].lerp(self.points[i], t) + self.left[i - 1].lerp(self.left[i], t) * out
    }

    /// How far apart two points along it are, the short way round a ring.
    fn apart(&self, a: f32, b: f32) -> f32 {
        let d = (a - b).abs();
        if self.ring { d.min(self.length() - d) } else { d }
    }

    /// Its line from `r` before `along` to `r` after (round a ring, no
    /// more than halfway either way; on an open line, no further than its
    /// ends).
    fn window(&self, along: f32, r: f32) -> Vec<Vec2> {
        let length = self.length();
        let (from, to) = if self.ring {
            let r = r.min(length / 2.0 * 0.999);
            (along - r, along + r)
        } else {
            ((along - r).max(0.0), (along + r).min(length))
        };
        let mut out = vec![self.place(from, 0.0)];
        let laps: &[f32] = if self.ring { &[-1.0, 0.0, 1.0] } else { &[0.0] };
        for &lap in laps {
            for (i, &a) in self.at.iter().enumerate() {
                let a = a + lap * length;
                if a > from && a < to {
                    out.push(self.points[i]);
                }
            }
        }
        out.push(self.place(to, 0.0));
        out.dedup_by(|a, b| a.distance(*b) < 1e-4);
        out
    }
}

/// Bands woven over and under one another: the shape they make, each cut
/// back a gap from the edges of those it goes under; their edges (an open
/// band's ends included); and their middles. Edges and middles break where
/// they go under.
pub struct Woven {
    pub fill: StrokePath,
    pub edges: StrokePath,
    pub middle: StrokePath,
}

/// Where two strands cross: which each is and how far along it, and the
/// sine of the angle between them.
struct Crossing {
    at: [(usize, f32); 2],
    sin: f32,
}

/// Where a strand goes under another: how far along it, how far along it
/// either way the crossing reaches, and the other's middle there.
struct Under {
    along: f32,
    reach: f32,
    window: Vec<Vec2>,
    min: Vec2,
    max: Vec2,
}

impl Under {
    /// Whether `q` is within `d` of the other's middle.
    fn covers(&self, q: Vec2, d: f32) -> bool {
        if q.x < self.min.x || q.y < self.min.y || q.x > self.max.x || q.y > self.max.y {
            return false;
        }
        self.window.windows(2).any(|w| distance_to_segment(q, w[0], w[1]) < d)
    }
}

fn distance_to_segment(q: Vec2, a: Vec2, b: Vec2) -> f32 {
    let ab = b - a;
    let t = if ab.length_squared() > 0.0 { ((q - a).dot(ab) / ab.length_squared()).clamp(0.0, 1.0) } else { 0.0 };
    q.distance(a + ab * t)
}

/// Each of `paths`' subpaths a band `width` across, woven: over and under
/// in turn along every strand, the first strand's first crossing over if
/// `start_over`. Where one goes under, it stops `gap` short of the other's
/// edges.
pub fn interlace(paths: &[StrokePath], width: f32, gap: f32, start_over: bool) -> Woven {
    let strands: Vec<Spine> = paths.iter().flat_map(Spine::of).collect();
    let crossings = crossings(&strands);
    let first_over = weave(&strands, &crossings, start_over);
    let half = width / 2.0;
    let clear = half + gap;
    let style = |w: f32| StrokeStyle::new(w as f64)
        .line_join(LineJoin::Miter(0.05 * std::f64::consts::PI))
        .start_cap(LineCap::Butt)
        .end_cap(LineCap::Butt);
    let stroke = |line: &[Vec2], w: f32, closed: bool| -> Shapes {
        let points: Vec<Point> = line.iter().map(|p| [p.x as f64, p.y as f64]).collect();
        points.stroke_custom(style(w), closed, OverlayOptions::ogc())
    };
    let mut unders: Vec<Vec<Under>> = (0..strands.len()).map(|_| Vec::new()).collect();
    // Where a band goes under, the gap either side of the one over it.
    let mut gaps: Shapes = Vec::new();
    for (c, &first) in crossings.iter().zip(&first_over) {
        let (top, under) = if first { (c.at[0], c.at[1]) } else { (c.at[1], c.at[0]) };
        // Far enough along either that the other's band (and the gap) is
        // crossed, however slant the crossing.
        let reach = clear * (1.0 / c.sin.max(0.25) + 1.0);
        let window = strands[top.0].window(top.1, reach);
        if gap > 0.0 {
            let sides = overlay(&stroke(&window, 2.0 * clear, false), &stroke(&window, width, false), OverlayRule::Difference);
            let below = stroke(&strands[under.0].window(under.1, reach), width, false);
            gaps.extend(overlay(&sides, &below, OverlayRule::Intersect));
        }
        let (mut min, mut max) = (Vec2::splat(f32::INFINITY), Vec2::splat(f32::NEG_INFINITY));
        for &p in &window {
            min = min.min(p);
            max = max.max(p);
        }
        unders[under.0].push(Under { along: under.1, reach, window, min: min - Vec2::splat(clear), max: max + Vec2::splat(clear) });
    }
    let mut bands: Shapes = Vec::new();
    let mut edges = StrokePath::new();
    let mut middle = StrokePath::new();
    let step = (width / 12.0).max(0.05);
    for (t, strand) in strands.iter().enumerate() {
        bands.extend(stroke(&strand.points[..strand.points.len() - usize::from(strand.ring)], width, strand.ring));
        // Its edges and middle, broken where they go under.
        let hidden = |q: Vec2, along: f32| unders[t].iter().any(|u| strand.apart(along, u.along) <= u.reach && u.covers(q, clear));
        for side in [1.0, -1.0] {
            let line: Vec<(Vec2, f32)> = strand.points.iter().zip(&strand.left).zip(&strand.at)
                .map(|((&p, &l), &a)| (p + l * half * side, a)).collect();
            push_runs(&mut edges, &line, strand.ring, step, &hidden);
        }
        let line: Vec<(Vec2, f32)> = strand.points.iter().zip(&strand.at).map(|(&p, &a)| (p, a)).collect();
        push_runs(&mut middle, &line, strand.ring, step, &hidden);
        if !strand.ring {
            let n = strand.points.len();
            for k in [0, n - 1] {
                let (p, l, a) = (strand.points[k], strand.left[k], strand.at[k]);
                push_runs(&mut edges, &[(p + l * half, a), (p - l * half, a)], false, step, &hidden);
            }
        }
    }
    let fill = path_ops::to_path(overlay(&bands, &gaps, OverlayRule::Difference));
    Woven { fill, edges, middle }
}

/// `a`'s shapes with `b`'s, as `rule` says, each inside by the nonzero rule.
fn overlay(a: &Shapes, b: &Shapes, rule: OverlayRule) -> Shapes {
    FloatOverlay::with_subj_and_clip_custom(a, b, OverlayOptions::ogc(), Default::default()).overlay(rule, Fill::NonZero)
}

/// Where the strands cross one another and themselves: each pair of
/// segments that cross (taken from their starts up to, not including,
/// their ends, so a crossing at a corner counts once), but not a segment
/// and the next.
fn crossings(strands: &[Spine]) -> Vec<Crossing> {
    struct Seg {
        strand: usize,
        i: usize,
        a: Vec2,
        b: Vec2,
        min: Vec2,
        max: Vec2,
    }
    let segs: Vec<Seg> = strands.iter().enumerate().flat_map(|(strand, spine)| {
        spine.points.windows(2).enumerate().map(move |(i, w)| Seg { strand, i, a: w[0], b: w[1], min: w[0].min(w[1]), max: w[0].max(w[1]) })
    }).collect();
    let mut out = Vec::new();
    for x in 0..segs.len() {
        for y in x + 1..segs.len() {
            let (p, q) = (&segs[x], &segs[y]);
            if p.max.x < q.min.x || q.max.x < p.min.x || p.max.y < q.min.y || q.max.y < p.min.y {
                continue;
            }
            if p.strand == q.strand {
                let last = strands[p.strand].points.len() - 2;
                if q.i == p.i + 1 || (strands[p.strand].ring && p.i == 0 && q.i == last) {
                    continue;
                }
            }
            let (r, s) = (p.b - p.a, q.b - q.a);
            let denom = r.perp_dot(s);
            let lengths = r.length() * s.length();
            if denom.abs() <= 1e-6 * lengths {
                continue;
            }
            let qp = q.a - p.a;
            let (t, u) = (qp.perp_dot(s) / denom, qp.perp_dot(r) / denom);
            if !(0.0..1.0).contains(&t) || !(0.0..1.0).contains(&u) {
                continue;
            }
            let along = |seg: &Seg, t: f32| {
                let at = &strands[seg.strand].at;
                at[seg.i] + t * (at[seg.i + 1] - at[seg.i])
            };
            out.push(Crossing { at: [(p.strand, along(p, t)), (q.strand, along(q, u))], sin: denom.abs() / lengths });
        }
    }
    out
}

/// Over or under at every crossing, in turn along each strand: whether
/// each crossing's first strand goes over. The first strand's first
/// crossing goes over if `start_over`, and so does the first crossing of
/// each set of strands not woven with those before.
fn weave(strands: &[Spine], crossings: &[Crossing], start_over: bool) -> Vec<bool> {
    // Each strand's passes through crossings in order along it: (how far
    // along, the crossing, which of its two strands this is).
    let mut passes: Vec<Vec<(f32, usize, usize)>> = (0..strands.len()).map(|_| Vec::new()).collect();
    for (c, crossing) in crossings.iter().enumerate() {
        for (side, &(strand, along)) in crossing.at.iter().enumerate() {
            passes[strand].push((along, c, side));
        }
    }
    for list in &mut passes {
        list.sort_by(|a, b| a.0.total_cmp(&b.0));
    }
    let mut place = vec![[(0usize, 0usize); 2]; crossings.len()];
    for (strand, list) in passes.iter().enumerate() {
        for (k, &(_, c, side)) in list.iter().enumerate() {
            place[c][side] = (strand, k);
        }
    }
    // Whether a crossing's `side` goes over, if its first does or not.
    let over = |first: bool, side: usize| first == (side == 0);
    let mut first_over: Vec<Option<bool>> = vec![None; crossings.len()];
    let mut queue = VecDeque::new();
    for list in &passes {
        for &(_, c, side) in list {
            if first_over[c].is_some() {
                continue;
            }
            first_over[c] = Some(over(start_over, side));
            queue.push_back(c);
            while let Some(c) = queue.pop_front() {
                let first = first_over[c].expect("set before queued");
                for side in 0..2 {
                    let goes_over = over(first, side);
                    let (strand, k) = place[c][side];
                    let list = &passes[strand];
                    let n = list.len();
                    let ring = strands[strand].ring && n > 1;
                    let next = if k + 1 < n { Some(k + 1) } else if ring { Some(0) } else { None };
                    let before = if k > 0 { Some(k - 1) } else if ring { Some(n - 1) } else { None };
                    for j in [next, before].into_iter().flatten() {
                        let (_, d, d_side) = list[j];
                        if first_over[d].is_none() {
                            // The next pass along goes the other way.
                            first_over[d] = Some(over(!goes_over, d_side));
                            queue.push_back(d);
                        }
                    }
                }
            }
        }
    }
    first_over.into_iter().map(|f| f.unwrap_or(true)).collect()
}

/// The runs of `line` (points, each with how far along its strand it is)
/// that `hidden` leaves showing, added to `out`: checked at most `step`
/// apart, each run's ends found between a point shown and one hidden. A
/// ring's line ends where it starts; shown all the way round, it's closed.
fn push_runs(out: &mut StrokePath, line: &[(Vec2, f32)], ring: bool, step: f32, hidden: &impl Fn(Vec2, f32) -> bool) {
    if line.len() < 2 {
        return;
    }
    // Points `step` apart at most, and whether each is one of the line's own.
    let mut samples: Vec<(Vec2, f32, bool)> = Vec::new();
    for w in line.windows(2) {
        let ((a, sa), (b, sb)) = (w[0], w[1]);
        let pieces = ((a.distance(b) / step).ceil() as usize).clamp(1, 100_000);
        for k in 0..pieces {
            let t = k as f32 / pieces as f32;
            samples.push((a.lerp(b, t), sa + (sb - sa) * t, k == 0));
        }
    }
    let (last, at) = line[line.len() - 1];
    samples.push((last, at, true));
    let shown: Vec<bool> = samples.iter().map(|&(q, s, _)| !hidden(q, s)).collect();
    let mut commands = Vec::new();
    if shown.iter().all(|&s| s) {
        let n = if ring { line.len() - 1 } else { line.len() };
        commands.push(PathCmd::MoveTo(line[0].0.x, line[0].0.y));
        commands.extend(line[1..n].iter().map(|(p, _)| PathCmd::LineTo(p.x, p.y)));
        if ring {
            commands.push(PathCmd::ClosePath);
        }
        out.append(StrokePath::from_commands(commands));
        return;
    }
    // Round a ring (whose last point is its first), from a hidden point, so
    // no run goes over its start.
    let n = samples.len();
    let order: Vec<usize> = if ring {
        let first = shown.iter().position(|&s| !s).expect("some hidden");
        (0..n - 1).map(|k| (first + k) % (n - 1)).chain(std::iter::once(first)).collect()
    } else {
        (0..n).collect()
    };
    // Where between `a`, shown, and `b`, hidden, the line goes under.
    let boundary = |a: (Vec2, f32, bool), b: (Vec2, f32, bool)| -> Vec2 {
        let (mut lo, mut hi) = (0.0f32, 1.0f32);
        for _ in 0..12 {
            let mid = (lo + hi) / 2.0;
            if hidden(a.0.lerp(b.0, mid), a.1 + (b.1 - a.1) * mid) {
                hi = mid;
            } else {
                lo = mid;
            }
        }
        a.0.lerp(b.0, lo)
    };
    let mut run: Vec<Vec2> = Vec::new();
    let mut flush = |run: &mut Vec<Vec2>| {
        if run.len() >= 2 {
            commands.push(PathCmd::MoveTo(run[0].x, run[0].y));
            commands.extend(run[1..].iter().map(|p| PathCmd::LineTo(p.x, p.y)));
        }
        run.clear();
    };
    for w in 0..order.len() {
        let i = order[w];
        if shown[i] {
            if run.is_empty() && w > 0 {
                run.push(boundary(samples[i], samples[order[w - 1]]));
            }
            if samples[i].2 || run.is_empty() {
                run.push(samples[i].0);
            }
        } else if !run.is_empty() {
            let end = boundary(samples[order[w - 1]], samples[i]);
            run.push(end);
            flush(&mut run);
        }
    }
    if let Some(&(p, _, _)) = order.last().map(|&i| &samples[i]) {
        if !run.is_empty() && run[run.len() - 1] != p {
            run.push(p);
        }
    }
    flush(&mut run);
    out.append(StrokePath::from_commands(commands));
}

#[cfg(test)]
mod tests {
    use super::*;

    fn bounds(path: &StrokePath) -> (Vec2, Vec2) {
        let (mut min, mut max) = (Vec2::splat(f32::INFINITY), Vec2::splat(f32::NEG_INFINITY));
        for (points, _) in path.flattened(0.1) {
            for p in points {
                min = min.min(p);
                max = max.max(p);
            }
        }
        (min, max)
    }

    #[test]
    fn a_frame_fills_its_sides_with_whole_repeats() {
        let tile = Art::new(vec![("lines".into(), StrokePath::rectangle(Vec2::ZERO, 2.0, 1.0))]).unwrap();
        let s = FrameSettings {
            center: Vec2::ZERO, width: 100.0, height: 60.0, breadth: 10.0,
            corner: None, edge: Some(tile), mirror: true, sides: [true; 4], gap: 0.0, rules: true,
        };
        let parts = frame(&s);
        let lines = &parts.iter().find(|(n, _)| n == "lines").unwrap().1;
        // 80 along the top for 20-long tiles: 4; 40 down the sides: 2.
        assert_eq!(lines.subpaths().len(), 2 * 4 + 2 * 2);
        let (min, max) = bounds(lines);
        assert!((min.x + 50.0).abs() < 0.01 && (max.x - 50.0).abs() < 0.01 && (min.y + 30.0).abs() < 0.01, "{:?} {:?}", min, max);
        let rules = &parts.iter().find(|(n, _)| n == "rules").unwrap().1;
        assert_eq!(rules.subpaths().len(), 2, "the outer and inner outlines");
    }

    #[test]
    fn small_art_fills_a_band_and_a_frame_as_its_curves_reach() {
        // An arch as small as a glyph's own units are, highest between its
        // ends: flattened as a page's lines are, it would come out 4% over.
        let arch = StrokePath::new().move_to(0.0, 0.0).cubic_curve_to(0.0, 1.0, 1.0, 1.0, 1.0, 0.0);
        let art = Art::new(vec![("lines".into(), arch)]).unwrap();
        assert!((art.height() - 0.75).abs() < 1e-6, "{}", art.height());
        let across = |parts: Vec<(String, StrokePath)>| {
            let (min, max) = bounds(&parts[0].1);
            max - min
        };
        let line = StrokePath::line(Vec2::ZERO, Vec2::new(4000.0, 0.0));
        let banded = across(band(&line, &art, &BandSettings { breadth: Some(1000.0), count: None, offset: 0.0, flip: false, gap: 0.0 }));
        assert!((banded.y - 1000.0).abs() < 0.5, "{:?}", banded);
        let framed = across(frame(&FrameSettings {
            center: Vec2::ZERO, width: 5000.0, height: 4000.0, breadth: 1000.0,
            corner: Some(art.clone()), edge: Some(art), mirror: true, sides: [true; 4], gap: 0.0, rules: false,
        }));
        assert!((framed - Vec2::new(5000.0, 4000.0)).length() < 0.5, "{:?}", framed);
    }

    #[test]
    fn a_band_bends_round_a_circle_with_its_top_outward() {
        let mark = Art::new(vec![("lines".into(), StrokePath::line(Vec2::new(0.0, 0.0), Vec2::new(2.0, 0.0)).merge_path(&StrokePath::line(Vec2::new(1.0, 0.0), Vec2::new(1.0, 1.0))))]).unwrap();
        let circle = StrokePath::circle(Vec2::ZERO, 50.0);
        let parts = band(&circle, &mark, &BandSettings { breadth: Some(10.0), count: None, offset: 0.0, flip: false, gap: 0.0 });
        let lines = &parts[0].1;
        // Round once (the circle is drawn on past its start), 314 long for
        // marks 20 long: 16 of them, two lines each.
        assert_eq!(lines.subpaths().len(), 32);
        // The art's top (its long line) is outward, at 55.
        let far = lines.flattened(0.1).iter().flat_map(|(p, _)| p.clone()).map(|p| p.length()).fold(0.0, f32::max);
        assert!((far - 55.0).abs() < 0.5, "{}", far);
    }

    #[test]
    fn woven_bands_go_over_and_under_in_turn() {
        // Two lines crossing twice: an X and back.
        let a = StrokePath::new().move_to(0.0, 0.0).line_to(100.0, 100.0).line_to(200.0, 0.0);
        let b = StrokePath::new().move_to(0.0, 100.0).line_to(100.0, 0.0).line_to(200.0, 100.0);
        let crossings = crossings(&[Spine::of(&a).remove(0), Spine::of(&b).remove(0)]);
        assert_eq!(crossings.len(), 2);
        let w = interlace(&[a.clone(), b.clone()], 10.0, 2.0, true);
        // Each strand goes under once, so its middle and both its edges
        // are broken in two; and the edges have the four ends.
        assert_eq!(w.middle.subpaths().len(), 4);
        assert_eq!(w.edges.subpaths().len(), 2 * 2 * 2 + 4);
        assert!(!w.fill.commands().is_empty());
    }
}
