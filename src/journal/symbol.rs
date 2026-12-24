use super::avoid::{shapes_within, AvoidanceTree};
use super::canvas::textbox::Region;
use super::paths::{PathCmd, StrokePath, Walk};
use parry2d::math::Vec2;

use std::cell::{Cell, OnceCell, RefCell};
use std::rc::Rc;
use std::collections::VecDeque;
use std::ops::Range;

#[derive(Debug, Clone)]
pub enum SymbolType {
    Blank(f32, f32),
    Pathed(StrokePath),
}

#[derive(Debug, Clone)]
pub struct SymbolBase {
    symbol_type: SymbolType,
    /// The convex hull of its strokes, worked out when it's first needed:
    /// most of a glyphset's glyphs never are.
    hull: OnceCell<Hull>,
    /// Outlines as it's been set, by what they're worked out from: text
    /// sets the same glyph the same way again and again.
    outlines: RefCell<Vec<(OutlineKey, Rc<Outline>)>>,
    /// How it joins its neighbours, in a glyphset that joins up.
    joins: Option<Joins>,
    /// Its named parts, in name order; none for a glyph of one part,
    /// "glyph". Its path is all of them but those laid flat.
    parts: Vec<(String, StrokePath)>,
    /// Its parts laid flat in its colour rather than drawn (see
    /// `is_fill_part`), as one path: empty for most glyphs.
    fills: StrokePath,
}

/// A glyph's convex hull.
#[derive(Debug, Clone)]
struct Hull {
    /// Its points, unplaced: what text keeps clear of.
    points: Vec<Vec2>,
    /// Their bounding box, which text layout reads for every glyph.
    aabb: parry2d::bounding_volume::Aabb,
}

/// The bits of a glyph's scale in text, padding, lean and turn: what its
/// outline is worked out from.
type OutlineKey = [u32; 4];

/// How many outlines a glyph remembers. Text in one size and lean needs one;
/// text whose size keeps changing has no use for any.
const REMEMBERED_OUTLINES: usize = 8;

/// How a glyph of a joined-up glyphset joins its neighbours (see
/// `fonts`): whether it joins the glyph before and the glyph after, whether
/// its first stroke starts high (nearer the x-height than the baseline),
/// and whether it's left high; and its glyphset's x-height, from the
/// baseline up, in glyph units, which joins are measured in.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct Joins {
    pub enters: bool,
    pub leaves: bool,
    pub entry_high: bool,
    pub exit_high: bool,
    pub x_height: f32,
}

impl SymbolBase {
    pub fn new(symbol_type: SymbolType) -> SymbolBase {
        SymbolBase { symbol_type, hull: OnceCell::new(), outlines: RefCell::default(), joins: None, parts: Vec::new(), fills: StrokePath::new() }
    }
    /// The glyph with named parts, its path being all of them but those
    /// laid flat (see `with_fills`).
    pub fn with_parts(mut self, parts: Vec<(String, StrokePath)>) -> SymbolBase {
        self.parts = parts;
        self
    }
    /// The glyph with parts laid flat in its colour (see `is_fill_part`),
    /// as one path: under its strokes, and in its hull.
    pub fn with_fills(mut self, fills: StrokePath) -> SymbolBase {
        self.fills = fills;
        self
    }
    fn hull(&self) -> &Hull {
        self.hull.get_or_init(|| {
            let hull = SymbolBase::generate_hull(&self.symbol_type, &self.fills);
            Hull { aabb: hull.local_aabb(), points: hull.points().to_vec() }
        })
    }
    pub fn with_joins(mut self, joins: Option<Joins>) -> SymbolBase {
        self.joins = joins;
        self
    }
    pub fn joins(&self) -> Option<Joins> {
        self.joins
    }
    pub fn is_blank(&self) -> bool {
        matches!(self.symbol_type, SymbolType::Blank(_, _))
    }
    /// What it is: a blank, or strokes.
    pub fn kind(&self) -> &SymbolType {
        &self.symbol_type
    }

    fn generate_hull(symbol_type: &SymbolType, fills: &StrokePath) -> parry2d::shape::ConvexPolygon {
        let points =
        match &symbol_type {
            SymbolType::Blank(w, h) => {
                let hw = w / 2.0;
                let hh = h / 2.0;
                vec![
                    Vec2::new(-hw, -hh),
                    Vec2::new(hw, -hh),
                    Vec2::new(hw, hh),
                    Vec2::new(-hw, hh),
                ]
            }
            SymbolType::Pathed(path) => {
                let mut points = path.get_hull_points();
                if !fills.commands().is_empty() {
                    points.extend(fills.get_hull_points());
                }
                points
            }
        };
        if points.len() >= 3
            && let Some(hull) = parry2d::shape::ConvexPolygon::from_convex_hull(&parry2d::transformation::convex_hull(&points)) {
            return hull;
        }
        // A straight line (or a point, or nothing) has no area to wrap, so
        // use its bounding box, padded so layout still sees a little width
        // and height.
        const PAD: f32 = 0.02;
        let (mut min, mut max) = (Vec2::splat(f32::MAX), Vec2::splat(f32::MIN));
        for p in &points {
            min = min.min(*p);
            max = max.max(*p);
        }
        if points.is_empty() {
            (min, max) = (Vec2::ZERO, Vec2::ZERO);
        }
        let (min, max) = (min - Vec2::splat(PAD), max + Vec2::splat(PAD));
        parry2d::shape::ConvexPolygon::from_convex_hull(&[min, Vec2::new(max.x, min.y), max, Vec2::new(min.x, max.y)])
            .expect("a padded box has area")
    }
}

/// Whether a glyph's part (or a part of any map of parts) is laid flat in
/// its colour rather than drawn: one named "fill", or starting "fill_".
pub fn is_fill_part(name: &str) -> bool {
    name == "fill" || name.starts_with("fill_")
}

#[derive(Debug, Clone)]
pub struct Symbol {
    base: Rc<SymbolBase>,
    scale: f32,
    position: Vec2,
    rotation_rad: f32,
    /// How far the glyph leans, as italics do, in radians: its top goes
    /// forward and its bottom back, about its centre, before it's turned.
    skew_rad: f32,
    /// Room between this glyph and its neighbours when text is set, in
    /// font sizes: its font's character padding, half each side.
    padding: f32,
    /// Whether it joins its neighbours, if its glyphset joins up.
    joined: bool,
    /// The symbol (a whole number of a symbol set) this glyph stands for,
    /// if it was made by one; every glyph a glyphset makes has none.
    stands_for: Option<u32>,
    /// How far above the baseline it's set, in glyph scales of the text
    /// it's in, as a note's marker is: page layouts' text lifts it.
    raise: f32,
}

impl Symbol {
    pub fn new_default_from_base_rc(base: Rc<SymbolBase>) -> Symbol {
        Symbol::new_from_base_rc(base, 1.0, Vec2::new(0.0, 0.0), 0.0)
    }
    pub fn new_from_base_rc(base: Rc<SymbolBase>, scale: f32, position: Vec2, rotation_rad: f32) -> Symbol {
        Symbol {
            base,
            scale,
            position,
            rotation_rad,
            skew_rad: 0.0,
            padding: 0.0,
            raise: 0.0,
            joined: false,
            stands_for: None,
        }
    }
    /// The same glyph standing for `symbol` of a symbol set.
    pub fn with_stands_for(mut self, symbol: u32) -> Symbol {
        self.stands_for = Some(symbol);
        self
    }
    /// The symbol it stands for, if it was made by a symbol set.
    pub fn stands_for(&self) -> Option<u32> {
        self.stands_for
    }
    /// The same glyph joining its neighbours or not, if its glyphset
    /// joins up.
    pub fn with_joined(mut self, joined: bool) -> Symbol {
        self.joined = joined;
        self
    }
    pub fn joined(&self) -> bool {
        self.joined
    }
    pub fn joins(&self) -> Option<Joins> {
        self.base.joins
    }
    /// The same glyph with `padding` (in font sizes) between it and its
    /// neighbours when text is set. What text keeps clear of is still its
    /// strokes' hull.
    pub fn with_padding(mut self, padding: f32) -> Symbol {
        self.padding = padding;
        self
    }
    /// The same glyph leant over by `skew` radians (see `skew_rad`).
    pub fn with_skew(mut self, skew: f32) -> Symbol {
        self.skew_rad = skew;
        self
    }
    pub fn position(&self) -> Vec2 {
        self.position
    }
    pub fn set_position(&mut self, position: Vec2) {
        self.position = position;
    }
    pub fn translate_by(&mut self, delta: Vec2) {
        self.position += delta;
    }
    pub fn scale_by(&mut self, scale: f32) {
        self.scale *= scale;
    }
    pub fn rotate_rad_by(&mut self, delta: f32) {
        self.rotation_rad += delta;
    }
    fn placed_path(&self, path: &StrokePath) -> StrokePath {
        let path = if self.skew_rad == 0.0 { path.clone() } else { path.clone().sheared_by(self.skew_rad.tan()) };
        path.rotated_by(self.rotation_rad)
            .scaled_by(self.scale / 2.0)
            .translated_by(self.position)
    }
    /// The hull's points leant and turned as the glyph is, but not scaled
    /// or moved: in glyph units, about its centre.
    fn shaped_hull(&self) -> impl Iterator<Item = Vec2> + '_ {
        let (shear, rotation) = (self.skew_rad.tan(), parry2d::math::Rot2::new(self.rotation_rad));
        self.base.hull().points.iter().map(move |p| rotation * Vec2::new(p.x - shear * p.y, p.y))
    }
    /// Its parts laid flat (see `is_fill_part`), placed, as one path, if
    /// it has any.
    pub fn placed_fills(&self) -> Option<StrokePath> {
        (!self.base.fills.commands().is_empty()).then(|| self.placed_path(&self.base.fills))
    }
    /// Its parts, placed, by name, in name order: one, "glyph", for a
    /// glyph without parts; none for a blank.
    pub fn placed_parts(&self) -> Vec<(String, StrokePath)> {
        if self.base.parts.is_empty() {
            return if self.is_blank() { Vec::new() } else { vec![("glyph".to_string(), self.placed_strokepath())] };
        }
        self.base.parts.iter().map(|(name, path)| (name.clone(), self.placed_path(path))).collect()
    }
    pub fn placed_strokepath(&self) -> StrokePath {
        let symbol_base = self.base.as_ref();
        match &symbol_base.symbol_type {
            SymbolType::Blank(_, _) => StrokePath::new(),
            SymbolType::Pathed(path) => self.placed_path(path),
        }
    }

    /// The bounding box of the glyph's hull, leant and turned as the glyph
    /// is but not scaled or moved (its path spans about -1..1), widened
    /// across by its padding. Half the padding goes each side, and a font
    /// size is 2 glyph units, so each side gains `padding` units.
    pub fn hull_aabb(&self) -> parry2d::bounding_volume::Aabb {
        let mut b = if self.skew_rad == 0.0 && self.rotation_rad == 0.0 {
            self.base.hull().aabb
        } else {
            let (min, max) = self.shaped_hull().fold((Vec2::splat(f32::MAX), Vec2::splat(f32::MIN)), |(min, max), p| (min.min(p), max.max(p)));
            parry2d::bounding_volume::Aabb::new(min, max)
        };
        b.mins.x -= self.padding;
        b.maxs.x += self.padding;
        b
    }
    /// The convex hull of the glyph's strokes as placed: the room it takes.
    pub fn footprint(&self) -> Vec<Vec2> {
        self.shaped_hull().map(|p| p * (self.scale / 2.0) + self.position).collect()
    }
    /// The glyph's outline as it would be drawn scaled up by `size` (as text
    /// layout scales glyphs), for setting it beside others.
    pub fn outline(&self, size: f32) -> Rc<Outline> {
        let s = self.scale * size / 2.0;
        let key = [s, self.padding, self.skew_rad, self.rotation_rad].map(f32::to_bits);
        let mut known = self.base.outlines.borrow_mut();
        if let Some((_, outline)) = known.iter().find(|(k, _)| *k == key) {
            return outline.clone();
        }
        let points: Vec<Vec2> = self.shaped_hull().map(|p| p * s).collect();
        let outline = Rc::new(Outline::new(&points, self.padding * s, self.skew_rad.tan()));
        if known.len() == REMEMBERED_OUTLINES {
            known.remove(0);
        }
        known.push((key, outline.clone()));
        outline
    }

    pub fn rotation_rad(&self) -> f32 {
        self.rotation_rad
    }
    pub fn set_rotation_rad(&mut self, rotation: f32) {
        self.rotation_rad = rotation;
    }
    pub fn skew_rad(&self) -> f32 {
        self.skew_rad
    }
    pub fn set_skew_rad(&mut self, skew: f32) {
        self.skew_rad = skew;
    }

    pub fn scale(&self) -> f32 {
        self.scale
    }
    pub fn set_scale(&mut self, scale: f32) {
        self.scale = scale;
    }
    pub fn raise(&self) -> f32 {
        self.raise
    }
    pub fn set_raise(&mut self, raise: f32) {
        self.raise = raise;
    }
    pub fn is_blank(&self) -> bool {
        self.base.is_blank()
    }
}

/// How far apart, in x-heights, a glyph's end and the next's start can be
/// and still be joined. Further, they've been set apart (at a line's end,
/// round something text avoids, by hand) and are written apart. Joins are
/// measured in the glyphset's x-height, not glyph scales, so they're the
/// same however large its glyphs are drawn in their box.
const JOIN_REACH: f32 = 2.6;

/// The x-height `a` and `b` are joined by, as drawn: the larger's.
fn join_unit(a: &Symbol, b: &Symbol) -> Option<f32> {
    let (ja, jb) = (a.joins()?, b.joins()?);
    // A font size is 2 glyph units.
    Some((a.scale * ja.x_height).max(b.scale * jb.x_height) / 2.0)
}

/// Whether `a` joins on to `b`, written after it: both join, `a` leaves
/// and `b` enters, and they're close enough.
fn join(a: &Symbol, b: &Symbol, from: Vec2, to: Vec2) -> bool {
    let (Some(ja), Some(jb), Some(unit)) = (a.joins(), b.joins(), join_unit(a, b)) else { return false };
    a.joined && b.joined && ja.leaves && jb.enters && from.distance(to) < JOIN_REACH * unit
}

/// A subpath's first and last points.
fn ends(subpath: &[PathCmd]) -> Option<(Vec2, Vec2)> {
    let start = subpath.first()?.ending_point()?;
    Some((start, subpath.iter().rev().find_map(|c| c.ending_point())?))
}

/// A drawing command's point `t` of the way along, from `p0`.
fn point_on(p0: Vec2, cmd: &PathCmd, t: f32) -> Vec2 {
    let u = 1.0 - t;
    match *cmd {
        PathCmd::CubicCurveTo(x1, y1, x2, y2, x, y) => {
            p0 * (u * u * u) + Vec2::new(x1, y1) * (3.0 * u * u * t) + Vec2::new(x2, y2) * (3.0 * u * t * t) + Vec2::new(x, y) * (t * t * t)
        }
        PathCmd::QuadraticCurveTo(x1, y1, x, y) => p0 * (u * u) + Vec2::new(x1, y1) * (2.0 * u * t) + Vec2::new(x, y) * (t * t),
        _ => cmd.ending_point().map_or(p0, |p| p0.lerp(p, t)),
    }
}

/// A drawing command split `t` of the way along, from `p0`: the part
/// before and the part after.
fn split_cmd(p0: Vec2, cmd: &PathCmd, t: f32) -> (PathCmd, PathCmd) {
    match *cmd {
        PathCmd::CubicCurveTo(x1, y1, x2, y2, x, y) => {
            let (p1, p2, p3) = (Vec2::new(x1, y1), Vec2::new(x2, y2), Vec2::new(x, y));
            let (a, b, c) = (p0.lerp(p1, t), p1.lerp(p2, t), p2.lerp(p3, t));
            let (d, e) = (a.lerp(b, t), b.lerp(c, t));
            let m = d.lerp(e, t);
            (PathCmd::CubicCurveTo(a.x, a.y, d.x, d.y, m.x, m.y), PathCmd::CubicCurveTo(e.x, e.y, c.x, c.y, x, y))
        }
        PathCmd::QuadraticCurveTo(x1, y1, x, y) => {
            let (p1, p2) = (Vec2::new(x1, y1), Vec2::new(x, y));
            let (a, b) = (p0.lerp(p1, t), p1.lerp(p2, t));
            let m = a.lerp(b, t);
            (PathCmd::QuadraticCurveTo(a.x, a.y, m.x, m.y), PathCmd::QuadraticCurveTo(b.x, b.y, x, y))
        }
        _ => {
            let m = point_on(p0, cmd, t);
            (PathCmd::LineTo(m.x, m.y), *cmd)
        }
    }
}

/// A place along a subpath: its command and how far along that.
#[derive(Clone, Copy)]
struct At {
    cmd: usize,
    t: f32,
    point: Vec2,
    /// Which way the subpath runs there.
    heading: Vec2,
    /// How far along the subpath it is.
    run: f32,
}

const SAMPLES_PER_CMD: usize = 12;

/// Places along a subpath, evenly in each command's `t`, its first and last
/// point included.
fn places(subpath: &[PathCmd]) -> Vec<At> {
    let Some(start) = subpath.first().and_then(|c| c.ending_point()) else { return Vec::new() };
    let mut out = vec![At { cmd: 1, t: 0.0, point: start, heading: Vec2::ZERO, run: 0.0 }];
    let mut p0 = start;
    for (i, cmd) in subpath.iter().enumerate().skip(1) {
        let Some(end) = cmd.ending_point() else { continue };
        for k in 1..=SAMPLES_PER_CMD {
            let t = k as f32 / SAMPLES_PER_CMD as f32;
            let point = point_on(p0, cmd, t);
            let last = out.last().unwrap();
            let run = last.run + last.point.distance(point);
            out.push(At { cmd: i, t, point, heading: Vec2::ZERO, run });
        }
        p0 = end;
    }
    // Each place's heading: along its neighbours.
    for k in 0..out.len() {
        let (a, b) = (out[k.saturating_sub(1)].point, out[(k + 1).min(out.len() - 1)].point);
        out[k].heading = (b - a).normalize_or_zero();
    }
    out
}

/// A subpath from `at` on.
fn from_place(subpath: &[PathCmd], at: &At) -> Vec<PathCmd> {
    let p0 = subpath[..at.cmd].iter().rev().find_map(|c| c.ending_point()).unwrap_or(at.point);
    let mut out = vec![PathCmd::MoveTo(at.point.x, at.point.y)];
    if at.t < 1.0 {
        out.push(split_cmd(p0, &subpath[at.cmd], at.t).1);
    }
    out.extend_from_slice(&subpath[at.cmd + 1..]);
    out
}

/// A subpath up to `at`.
fn up_to_place(subpath: &[PathCmd], at: &At) -> Vec<PathCmd> {
    let p0 = subpath[..at.cmd].iter().rev().find_map(|c| c.ending_point()).unwrap_or(at.point);
    let mut out = subpath[..at.cmd].to_vec();
    if at.t > 0.0 {
        out.push(split_cmd(p0, &subpath[at.cmd], at.t).0);
    }
    out
}

/// How sharply a line through `points` turns, setting off `from` and
/// arriving `to`: each turn's angle squared, summed. `None` as soon as
/// that's `too_much`, which it stays however much more there is.
fn turning(points: impl IntoIterator<Item = Vec2>, from: Vec2, to: Vec2, too_much: impl Fn(f32) -> bool) -> Option<f32> {
    let mut total = 0.0;
    let mut last: Option<Vec2> = None;
    let mut heading = from;
    for p in points {
        if let Some(q) = last {
            let d = (p - q).normalize_or_zero();
            if d != Vec2::ZERO {
                if heading != Vec2::ZERO {
                    total += heading.angle_to(d).powi(2);
                    if too_much(total) {
                        return None;
                    }
                }
                heading = d;
            }
        }
        last = Some(p);
    }
    if heading != Vec2::ZERO && to != Vec2::ZERO {
        total += heading.angle_to(to).powi(2);
    }
    Some(total)
}

/// The join from `from`, arriving that way, to `to`, setting off that
/// way: along both, a third of the way each. Where either turns back
/// against the way across, it's a sharp turn there, as a pen turns back
/// over its stroke, rather than a loop.
fn connector(from: &At, to: &At) -> PathCmd {
    let reach = from.point.distance(to.point) / 3.0;
    let across = (to.point - from.point).normalize_or_zero();
    let along = |d: Vec2| if d.dot(across) < 0.0 { across } else { d };
    let (c1, c2) = (from.point + along(from.heading) * reach, to.point - along(to.heading) * reach);
    PathCmd::CubicCurveTo(c1.x, c1.y, c2.x, c2.y, to.point.x, to.point.y)
}

/// How far back a join may take the stroke before it, and into the one
/// after, in x-heights: along an exit's tail and an entry's lead-in
/// (where they don't head down), and a little more, into a downstroke.
const JOIN_TRIM_BACK: f32 = 1.6;
const JOIN_TRIM_IN: f32 = 1.6;
const JOIN_TRIM_DOWN: (f32, f32) = (0.63, 0.16);
/// What trimming costs, in radians of turning per x-height trimmed.
const JOIN_TRIM_COST: f32 = 0.38;

/// Where to join `stroke` (as far as written) to `next`, the next glyph's
/// first stroke: the place on each to join at, and the join between them.
/// An exit's tail and an entry's lead-in are the same hairline in a
/// joined hand, and as each glyph has its own, they can run back over
/// each other (a blob where the pen doubles back) or kink (a hump).
/// So each may be trimmed a little, wherever the join turns least
/// smoothly (its turns squared, so a sharp turn costs more than a long
/// one), and a little for what's trimmed.
fn best_join(stroke: &[PathCmd], next: &[PathCmd], unit: f32, down: Vec2) -> Option<(At, At, PathCmd)> {
    let (tail, head) = (places(stroke), places(next));
    let (end, len) = (tail.last()?.run, head.last()?.run);
    // Places from an end inwards, given with how far in they are, within
    // `reach` and as far as the hairline goes: until it heads down, and a
    // little way on.
    let window = |inwards: Vec<(f32, At)>, reach: f32, past_down: f32| {
        let mut downstroke: Option<f32> = None;
        let mut out = Vec::new();
        for (d, a) in inwards {
            if d > reach || downstroke.is_some_and(|from| d - from > past_down * unit) {
                break;
            }
            if downstroke.is_none() && a.heading.dot(down) > 0.3 {
                downstroke = Some(d);
            }
            out.push((d, a));
        }
        out
    };
    let back = window(tail.iter().rev().map(|a| (end - a.run, *a)).collect(), (JOIN_TRIM_BACK * unit).min(end / 2.0), JOIN_TRIM_DOWN.0);
    let ahead = window(head.iter().map(|a| (a.run, *a)).collect(), (JOIN_TRIM_IN * unit).min(len / 2.0), JOIN_TRIM_DOWN.1);
    let mut best: Option<(f32, usize, usize)> = None;
    for (i, (cut, from)) in back.iter().enumerate() {
        for (j, (into, to)) in ahead.iter().enumerate() {
            // What's trimmed only grows from here on, and turns only add to
            // it, so a join that costs too much for either needn't be seen
            // through.
            let trim = JOIN_TRIM_COST * (cut + into) / unit;
            let worse = |cost: f32| best.is_some_and(|(b, ..)| cost >= b - 1e-4);
            if worse(trim) {
                break;
            }
            let join = connector(from, to);
            let points = (0..=SAMPLES_PER_CMD).map(|k| point_on(from.point, &join, k as f32 / SAMPLES_PER_CMD as f32));
            let Some(turns) = turning(points, from.heading, to.heading, |turns| worse(turns + trim)) else { continue };
            let cost = turns + trim;
            if best.is_none_or(|(b, ..)| cost < b - 1e-4) {
                best = Some((cost, i, j));
            }
        }
    }
    let (_, i, j) = best?;
    let (from, to) = (back[i].1, ahead[j].1);
    Some((from, to, connector(&from, &to)))
}

/// Glyphs' strokes as they're written: each glyph's own, unless it's
/// joined to its neighbours (see `fonts`), when a word is written in one
/// stroke: each glyph's first stroke and a stroke joining it to the next,
/// then their lifts (dots, crossbars) after. A glyph can't join the one
/// before where `breaks` says so (where the ink changes, say). Each path is
/// given with the glyphs it draws; blanks draw nothing.
pub fn joined_paths(glyphs: &[Symbol], breaks: impl Fn(usize) -> bool) -> Vec<(Range<usize>, StrokePath)> {
    let mut out = Vec::new();
    let mut i = 0;
    while i < glyphs.len() {
        if glyphs[i].is_blank() {
            i += 1;
            continue;
        }
        let start = i;
        let placed = glyphs[i].placed_strokepath();
        let mut subpaths = placed.subpaths().into_iter().map(|p| p.commands().to_vec());
        let mut stroke = subpaths.next().unwrap_or_default();
        let mut lifts: Vec<PathCmd> = subpaths.flatten().collect();
        while i + 1 < glyphs.len() && !breaks(i + 1) && !glyphs[i + 1].is_blank() {
            let next = glyphs[i + 1].placed_strokepath().subpaths().into_iter().map(|p| p.commands().to_vec()).collect::<Vec<_>>();
            let (Some((_, from)), Some((to, _))) = (ends(&stroke), next.first().and_then(|n| ends(n))) else { break };
            if !join(&glyphs[i], &glyphs[i + 1], from, to) {
                break;
            }
            let Some(unit) = join_unit(&glyphs[i], &glyphs[i + 1]) else { break };
            let down = Vec2::new(-glyphs[i].rotation_rad.sin(), glyphs[i].rotation_rad.cos());
            let Some((cut, into, join)) = best_join(&stroke, &next[0], unit, down) else { break };
            stroke = up_to_place(&stroke, &cut);
            stroke.push(join);
            stroke.extend_from_slice(&from_place(&next[0], &into)[1..]);
            lifts.extend(next[1..].iter().flatten());
            i += 1;
        }
        let path = if i == start { placed } else { StrokePath::from_commands(stroke.into_iter().chain(lifts).collect()) };
        out.push((start..i + 1, path));
        i += 1;
    }
    out
}

impl From<Symbol> for StrokePath {
    fn from(val: Symbol) -> Self {
        val.placed_strokepath()
    }
}

impl From<&Symbol> for StrokePath {
    fn from(val: &Symbol) -> Self {
        val.placed_strokepath()
    }
}

impl From<Vec<Symbol>> for StrokePath {
    fn from(val: Vec<Symbol>) -> Self {
        let mut combined_path = StrokePath::new();
        for symbol in val {
            let placed_path = symbol.placed_strokepath();
            combined_path = combined_path.merge_path(&placed_path);
        }
        combined_path
    }
}

/// How far a glyph may reach under or over its neighbour, for each unit
/// they're apart up and down. Each corner of an outline throws a cone up
/// and down at this slope (leant as the glyph leans), and glyphs keep
/// clear of each other's cones as well as their outlines: so glyphs that
/// share no height (an apostrophe after an `n`, a hyphen after a quote)
/// sit nearly side by side rather than slide past each other, and glyphs
/// tuck less into round shoulders than into straight sides. Leant cones
/// keep leant text spaced exactly as upright.
const TUCK: f32 = 0.3;

/// A glyph's outline across a line of text, for setting it beside others:
/// its hull as drawn (leant, turned and scaled as it will be), from its
/// position, x along the line and y down across it.
#[derive(Debug, Clone)]
pub struct Outline {
    /// The hull's left and right edges, top to bottom.
    left_edge: Vec<Vec2>,
    right_edge: Vec<Vec2>,
    /// The hull's bounding box.
    min: Vec2,
    max: Vec2,
    /// The room it keeps from its neighbours, each side.
    pad: f32,
    /// How far across the glyph leans for each unit up (see `TUCK`).
    lean: f32,
    /// Told apart from other outlines by this, in `advances`.
    id: u64,
    /// Its advance to outlines it's been set beside, by their ids: text
    /// sets the same few pairs of glyphs again and again.
    advances: RefCell<Vec<(u64, f32)>>,
}

/// How many other outlines an outline remembers its advance to: more than
/// an alphabet.
const REMEMBERED_ADVANCES: usize = 128;

thread_local! {
    static NEXT_OUTLINE_ID: Cell<u64> = const { Cell::new(0) };
}

fn new_outline_id() -> u64 {
    NEXT_OUTLINE_ID.with(|next| next.replace(next.get() + 1))
}

impl Outline {
    /// The outline of a convex `hull`, keeping `pad` from its neighbours.
    fn new(hull: &[Vec2], pad: f32, lean: f32) -> Outline {
        let mut sorted = hull.to_vec();
        sorted.sort_by(|a, b| a.y.total_cmp(&b.y).then(a.x.total_cmp(&b.x)));
        let (min, max) = sorted.iter().fold((Vec2::splat(f32::MAX), Vec2::splat(f32::MIN)), |(min, max), p| (min.min(*p), max.max(*p)));
        Outline {
            left_edge: edge(&sorted, |turn| turn < 0.0, f32::min),
            right_edge: edge(&sorted, |turn| turn > 0.0, f32::max),
            min,
            max,
            pad,
            lean,
            id: new_outline_id(),
            advances: RefCell::default(),
        }
    }
    /// Where its room starts across the line, from its position.
    pub fn left(&self) -> f32 {
        self.min.x - self.pad
    }
    /// Where its room ends across the line, from its position.
    pub fn right(&self) -> f32 {
        self.max.x + self.pad
    }
    pub fn width(&self) -> f32 {
        self.right() - self.left()
    }
    pub fn height(&self) -> f32 {
        self.max.y - self.min.y
    }
    /// How far it reaches across the line from its position, either way.
    pub fn reach(&self) -> f32 {
        self.min.y.abs().max(self.max.y.abs())
    }
    /// The outline `dy` further down across the line, as a glyph's is when
    /// it's set that far below the others.
    pub fn shifted(&self, dy: f32) -> Outline {
        let down = |edge: &[Vec2]| edge.iter().map(|p| Vec2::new(p.x, p.y + dy)).collect();
        Outline {
            left_edge: down(&self.left_edge),
            right_edge: down(&self.right_edge),
            min: self.min + Vec2::new(0.0, dy),
            max: self.max + Vec2::new(0.0, dy),
            pad: self.pad,
            lean: self.lean,
            id: new_outline_id(),
            advances: RefCell::default(),
        }
    }
    /// How far right it reaches at height `y`: its right edge, or the
    /// furthest of its corners' cones (see `TUCK`), which reach past it
    /// above and below, and past its flattest parts.
    fn reach_right(&self, y: f32) -> f32 {
        let (up, down) = (TUCK - self.lean, TUCK + self.lean);
        let cones = self.right_edge.iter().map(|c| c.x - if y < c.y { up * (c.y - y) } else { down * (y - c.y) }).fold(f32::MIN, f32::max);
        if (self.min.y..=self.max.y).contains(&y) { cones.max(x_at(&self.right_edge, y)) } else { cones }
    }
    /// How far left it reaches at height `y`, as `reach_right`.
    fn reach_left(&self, y: f32) -> f32 {
        let (up, down) = (TUCK + self.lean, TUCK - self.lean);
        let cones = self.left_edge.iter().map(|c| c.x + if y < c.y { up * (c.y - y) } else { down * (y - c.y) }).fold(f32::MAX, f32::min);
        if (self.min.y..=self.max.y).contains(&y) { cones.min(x_at(&self.left_edge, y)) } else { cones }
    }
    /// How far past this glyph's position `next`'s must be for `next` to
    /// clear it across, at every height, by both their paddings.
    pub fn advance(&self, next: &Outline) -> f32 {
        let mut known = self.advances.borrow_mut();
        if let Some((_, advance)) = known.iter().find(|(id, _)| *id == next.id) {
            return *advance;
        }
        // The reaches are made of straight pieces that bend only at the
        // corners' heights, so the closest they come is at one of those.
        let closest = self.right_edge.iter().chain(&next.left_edge)
            .map(|c| self.reach_right(c.y) - next.reach_left(c.y))
            .fold(f32::MIN, f32::max);
        let advance = closest + self.pad + next.pad;
        if known.len() == REMEMBERED_ADVANCES {
            known.clear();
        }
        known.push((next.id, advance));
        advance
    }
    /// At least `advance(next)`, from their bounding boxes alone, if that
    /// says anything: past the bounding boxes only leaning cones reach. The
    /// margin covers rounding, which can put an edge's reach a little past
    /// its corners.
    fn most_advance(&self, next: &Outline) -> Option<f32> {
        (self.lean.abs() <= TUCK && next.lean.abs() <= TUCK).then(|| {
            let (right, left) = (self.max.x, next.min.x);
            right - left + self.pad + next.pad + (right.abs() + left.abs()) * 1e-3
        })
    }
}

/// One side of a convex polygon, from its points sorted top to bottom: the
/// chain whose turns `keeps` (by their cross products), with the points at
/// one height (a flat top or bottom) merged into the outermost by `pick`.
fn edge(sorted: &[Vec2], keeps: impl Fn(f32) -> bool, pick: fn(f32, f32) -> f32) -> Vec<Vec2> {
    let mut chain: Vec<Vec2> = Vec::new();
    for &p in sorted {
        while let [.., a, b] = chain[..] {
            if keeps((b - a).perp_dot(p - a)) {
                break;
            }
            chain.pop();
        }
        chain.push(p);
    }
    let mut merged: Vec<Vec2> = Vec::new();
    for p in chain {
        match merged.last_mut() {
            Some(last) if last.y == p.y => last.x = pick(last.x, p.x),
            _ => merged.push(p),
        }
    }
    merged
}

/// Where an edge (from top to bottom) is across at height `y`, held at its
/// ends above and below it.
fn x_at(edge: &[Vec2], y: f32) -> f32 {
    let i = edge.partition_point(|p| p.y < y);
    if i == 0 {
        return edge[0].x;
    }
    if i == edge.len() {
        return edge[i - 1].x;
    }
    let (a, b) = (edge[i - 1], edge[i]);
    a.x + (b.x - a.x) * (y - a.y) / (b.y - a.y)
}

/// How many glyphs back a glyph keeps clear of: one tucked under its
/// neighbour mustn't let the next run into the glyph before.
const LOOKBACK: usize = 4;

/// The glyphs set so far along a line, for setting the next as close as
/// their outlines allow.
#[derive(Debug, Clone, Default)]
pub struct Spacing {
    /// The last few glyphs set, the latest last: their outlines, and where
    /// their positions are along the line.
    set: Vec<(Rc<Outline>, f32)>,
}

impl Spacing {
    /// Where `next`'s room starts when it's set as close after the glyphs
    /// set as their outlines allow, `gap` further than their paddings.
    /// `cursor` is where it would start set at their widths: past the last
    /// glyph's room, the gap, and whatever came between (spaces, say),
    /// which it keeps.
    pub fn start(&self, next: &Outline, cursor: f32, gap: f32) -> f32 {
        let Some(((last, _), earlier)) = self.set.split_last() else { return cursor };
        let mut start = cursor + last.advance(next) - (last.right() - next.left());
        // Nearest first: earlier glyphs seldom reach, and a glyph that can't
        // needn't be looked at closely.
        for (glyph, at) in earlier.iter().rev() {
            if glyph.most_advance(next).is_none_or(|most| at + most + gap + next.left() > start) {
                start = start.max(at + glyph.advance(next) + gap + next.left());
            }
        }
        start
    }
    /// Set a glyph, its room starting at `start`.
    pub fn push(&mut self, outline: Rc<Outline>, start: f32) {
        let at = start - outline.left();
        self.set.push((outline, at));
        if self.set.len() > LOOKBACK {
            self.set.remove(0);
        }
    }
}

/// Where and how glyphs go along a path.
#[derive(Debug, Clone)]
pub struct SymbolPlacementArgs<'a> {
    /// What the glyphs keep clear of, besides each other, and how much
    /// further than its own clearances they keep from it.
    pub avoid: Option<&'a AvoidanceTree>,
    pub padding: f32,
    pub symbol_scale: f32,
    /// Extra space between glyphs, as a fraction of `size`; 0 sets
    /// them as close as their outlines and paddings allow.
    pub spacing: f32,
    /// How far below the path each glyph's centre sits, as a fraction of
    /// its height: "below" being the glyph's own down, along the path's
    /// normal.
    pub baseline_shift: f32,
    /// Glyphs turned to this angle (radians, 0 upright) wherever they are,
    /// rather than to the path; they're still set along it, as close as
    /// their outlines at that angle allow.
    pub angle: Option<f32>,
    /// A shape each glyph's ink must lie wholly inside, as a text box's.
    pub within: Option<&'a Region>,
    /// How much bigger or smaller than `symbol_scale` a glyph is set, by
    /// how far along the path (its subpaths one after another) its room
    /// starts.
    pub scale_at: Option<ScaleField<'a>>,
    /// The longest any line the text goes on can be, if longer than this
    /// path (a text box's line in pieces): words kept whole are broken
    /// only if they're longer than this.
    pub longest_line: Option<f32>,
    /// Where the path bends, glyphs that would overlap the one before on
    /// the inside of the bend are set further on, clear of it.
    pub apart_on_bends: bool,
}

/// Glyphs' scale by how far along the walk they're set, a factor of the
/// symbol scale.
#[derive(Clone, Copy)]
pub struct ScaleField<'a>(pub &'a dyn Fn(f32) -> f32);

impl std::fmt::Debug for ScaleField<'_> {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        f.write_str("ScaleField")
    }
}

impl SymbolPlacementArgs<'_> {
    pub fn new(symbol_scale: f32) -> Self {
        SymbolPlacementArgs { avoid: None, padding: 0.0, symbol_scale, spacing: 0.0, baseline_shift: 0.0, angle: None, within: None, scale_at: None, longest_line: None, apart_on_bends: false }
    }
}

/// Breaking words round what text avoids: a word that something blocks
/// partway goes on in pieces either side of it, instead of moving past it
/// whole. Each piece is at least `min_piece` glyphs, and keeps `padding`
/// (a fraction of the symbol scale) further from what it's split round
/// than the clearance.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct WordSplit {
    pub min_piece: usize,
    pub padding: f32,
}

/// How words go on lines. They're kept whole unless `split` breaks them
/// round what they avoid, or `break_at_end` cuts one that doesn't fit at
/// the end of a line (or a piece of one), the rest going on the next: in
/// pieces of at least that many glyphs.
#[derive(Debug, Clone, Copy, Default, PartialEq)]
pub struct WordRules {
    pub split: Option<WordSplit>,
    pub break_at_end: Option<usize>,
}

/// The angle that turns an upright glyph to a path whose normal (its
/// glyphs' down) is `normal`.
fn path_turn(normal: Vec2) -> f32 {
    normal.y.atan2(normal.x) - std::f32::consts::FRAC_PI_2
}

/// Samples per curve when measuring a path to place glyphs along it.
const SAMPLES_PER_CURVE: usize = 20;
/// When a glyph is blocked, how far on to try next, as a fraction of the
/// symbol scale; then how many halvings close in on the first clear spot.
const SEARCH_STEP: f32 = 0.25;
const REFINE_STEPS: usize = 4;
/// Set apart on bends, how far on a glyph is moved at a time, as a fraction
/// of the symbol scale, and at most how many times; and how much of the
/// glyph before it may overlap, as a fraction of that glyph's size, so
/// glyphs set touching on the straight aren't moved.
const APART_STEP: f32 = 0.04;
const APART_TRIES: usize = 75;
const APART_SLACK: f32 = 0.04;

/// A glyph to place, and its outline at the size it's placed.
#[derive(Clone)]
struct Piece {
    symbol: Symbol,
    outline: Rc<Outline>,
    /// The scale it's placed at.
    scale: f32,
}

/// Places glyphs along walks, clear of the avoidance tree and of each
/// other.
struct Placer<'a> {
    args: &'a SymbolPlacementArgs<'a>,
    /// Glyphs placed so far, once the text has moved on from them.
    placed: AvoidanceTree,
    /// The latest glyphs' footprints, with how far along the text each
    /// ends. They're the next glyphs' neighbours, which may touch them (on a
    /// bend, overlap them), so they only join `placed` once the text is a
    /// glyph further on: only text that a path loops back over collides.
    recent: VecDeque<(Vec<Vec2>, f32)>,
    /// How far along the text the current walk starts.
    offset: f32,
    /// The glyphs set so far along the current walk, which the next is set
    /// beside.
    spacing: Spacing,
}

/// Glyphs placed one after another: the glyphs, where each starts and ends
/// along its walk, and the spacing after them.
struct Run {
    glyphs: Vec<Symbol>,
    spans: Vec<(f32, f32)>,
    spacing: Spacing,
}

impl<'a> Placer<'a> {
    fn new(args: &'a SymbolPlacementArgs<'a>) -> Self {
        Placer { args, placed: AvoidanceTree::new(), recent: VecDeque::new(), offset: 0.0, spacing: Spacing::default() }
    }

    fn piece(&self, symbol: Symbol) -> Piece {
        Piece { outline: symbol.outline(self.args.symbol_scale), symbol, scale: self.args.symbol_scale }
    }

    fn gap(&self) -> f32 {
        self.args.spacing * self.args.symbol_scale
    }

    /// The gap after `piece`, at the scale it's set: with a scale field,
    /// glyphs set smaller are set closer.
    fn gap_after(&self, piece: &Piece) -> f32 {
        self.args.spacing * piece.scale
    }

    /// `piece` as it's set from `at` along `walk`: at a fixed angle, its
    /// outline is turned as the glyph is against the path there, so it's
    /// set as close as it is at that angle; with a scale field, it's the
    /// size the field gives there. Otherwise it's as it was made.
    fn shaped(&self, walk: &Walk, at: f32, piece: &Piece) -> Piece {
        if self.args.angle.is_none() && self.args.scale_at.is_none() { return piece.clone(); }
        let at = at.clamp(0.0, walk.length());
        let Some(here) = walk.at(at) else { return piece.clone() };
        let scale = self.args.scale_at.map_or(1.0, |field| (field.0)(self.offset + at)) * self.args.symbol_scale;
        let mut turned = piece.symbol.clone();
        if let Some(angle) = self.args.angle {
            turned.rotate_rad_by(angle - path_turn(here.normal));
        }
        Piece { outline: turned.outline(scale), symbol: piece.symbol.clone(), scale }
    }

    /// Where `piece` starts set after `spacing`, `cursor` being where it
    /// would start set at their widths. Blanks start at the cursor; glyphs
    /// are set beside the glyphs before them, whatever blanks are between.
    fn start(&self, spacing: &Spacing, piece: &Piece, cursor: f32) -> f32 {
        if piece.symbol.is_blank() { cursor } else { spacing.start(&piece.outline, cursor, self.gap_after(piece)) }
    }

    /// `piece` placed with its room from `start` along `walk`, or `None` if
    /// it would run off the end: its room's middle halfway between the
    /// room's ends, turned to the path where it starts, and scaled up by the
    /// symbol scale.
    fn spot(&self, walk: &Walk, start: f32, piece: &Piece) -> Option<Symbol> {
        let outline = &piece.outline;
        let (l, r) = (walk.at(start)?, walk.at(start + outline.width())?);
        let turn = path_turn(l.normal);
        let middle = (outline.left() + outline.right()) / 2.0;
        let mut placed = piece.symbol.clone();
        placed.set_position(l.point.lerp(r.point, 0.5) - Vec2::new(turn.cos(), turn.sin()) * middle + l.normal * (self.args.baseline_shift * outline.height()));
        placed.rotate_rad_by(self.args.angle.unwrap_or(turn));
        placed.scale_by(piece.scale);
        Some(placed)
    }

    /// Like `spot`, but a glyph that would run off the end goes at the end.
    /// For spaces, which needn't fit.
    fn spot_or_end(&self, walk: &Walk, start: f32, piece: &Piece) -> Symbol {
        self.spot(walk, start, piece)
            .or_else(|| self.spot(walk, (walk.length() - piece.outline.width()).max(0.0), piece))
            .unwrap_or_else(|| {
                let mut placed = piece.symbol.clone();
                placed.scale_by(piece.scale);
                placed
            })
    }

    /// Where past `at` along `walk` `piece` must start to clear `before`,
    /// the glyph set before it, when they're set apart on bends: on the
    /// inside of a bend they'd overlap.
    fn clear_of(&self, walk: &Walk, at: f32, piece: &Piece, before: Option<&[Vec2]>) -> f32 {
        let Some(before) = before.filter(|b| !b.is_empty() && !piece.symbol.is_blank()) else { return at };
        let centre = before.iter().fold(Vec2::ZERO, |sum, &p| sum + p) / before.len() as f32;
        let shrunk: Vec<Vec2> = before.iter().map(|&p| centre + (p - centre) * (1.0 - APART_SLACK)).collect();
        let step = (self.args.symbol_scale * APART_STEP).max(1e-3);
        let mut at = at;
        for _ in 0..APART_TRIES {
            match self.spot(walk, at, piece) {
                Some(glyph) if shapes_within(&glyph.footprint(), &shrunk, 0.0) => at += step,
                _ => break,
            }
        }
        at
    }

    /// Whether a glyph placed starting `start` along the current walk hits
    /// anything, keeping `pad` further than the padding from what's avoided.
    fn blocked(&self, placed: &Symbol, start: f32, pad: f32) -> bool {
        if placed.is_blank() {
            return false;
        }
        let footprint = placed.footprint();
        let at = self.offset + start;
        self.args.within.is_some_and(|shape| !shape.holds(&footprint))
            || self.args.avoid.is_some_and(|tree| tree.blocks(&footprint, self.args.padding + pad))
            || self.placed.blocks(&footprint, 0.0)
            || self.recent.iter().any(|(other, end)| at - end > self.args.symbol_scale && shapes_within(&footprint, other, 0.0))
    }

    /// `run` glyph after glyph after `spacing`, the first from `start`:
    /// `Some(Err(()))` if one is blocked, `None` if they run off the end.
    fn try_run(&self, walk: &Walk, start: f32, run: &[Piece], spacing: &Spacing, pad: f32) -> Option<Result<Run, ()>> {
        let mut spacing = spacing.clone();
        let (mut glyphs, mut spans) = (Vec::new(), Vec::new());
        let mut at = start;
        // The glyph before, to keep clear of on bends.
        let mut before: Option<Vec<Vec2>> = self.args.apart_on_bends.then(|| self.recent.back().map(|(f, _)| f.clone())).flatten();
        for (k, piece) in run.iter().enumerate() {
            let piece = &self.shaped(walk, at, piece);
            if k > 0 {
                at = self.start(&spacing, piece, at);
            }
            at = self.clear_of(walk, at, piece, before.as_deref());
            let glyph = self.spot(walk, at, piece)?;
            if self.blocked(&glyph, at, pad) {
                return Some(Err(()));
            }
            let end = at + piece.outline.width();
            if !piece.symbol.is_blank() {
                spacing.push(piece.outline.clone(), at);
                if self.args.apart_on_bends {
                    before = Some(glyph.footprint());
                }
            }
            glyphs.push(glyph);
            spans.push((at, end));
            at = end + self.gap_after(piece);
        }
        Some(Ok(Run { glyphs, spans, spacing }))
    }

    /// `run` placed glyph after glyph after `spacing`, from the first spot
    /// at or after where it would be set (`from` being where it would start
    /// set at their widths) where it's all clear, or `None` if it runs off
    /// the end first.
    fn fit_run(&self, walk: &Walk, from: f32, run: &[Piece], spacing: &Spacing, pad: f32) -> Option<Run> {
        let step = (self.args.symbol_scale * SEARCH_STEP).max(1e-3);
        let mut start = self.start(spacing, &self.shaped(walk, from, &run[0]), from);
        let mut blocked_at = None;
        loop {
            match self.try_run(walk, start, run, spacing, pad)? {
                Ok(found) => {
                    let Some(mut low) = blocked_at else { return Some(found) };
                    // Close in on where the obstacle ends.
                    let (mut high, mut best) = (start, found);
                    for _ in 0..REFINE_STEPS {
                        let mid = (low + high) / 2.0;
                        match self.try_run(walk, mid, run, spacing, pad) {
                            Some(Ok(closer)) => (high, best) = (mid, closer),
                            _ => low = mid,
                        }
                    }
                    return Some(best);
                }
                Err(()) => {
                    blocked_at = Some(start);
                    start += step;
                }
            }
        }
    }

    /// `word` from the first spot at or after `from` where it's clear, as
    /// `fit_run`; with `split`, a word that something blocks partway is
    /// broken round it rather than moved past it, if it can be, or, if
    /// it fits nowhere further on whole, broken round it to fit at all.
    fn fit_word(&self, walk: &Walk, from: f32, word: &[Piece], spacing: &Spacing, split: Option<WordSplit>, pad: f32) -> Option<Run> {
        let whole = self.fit_run(walk, from, word, spacing, pad);
        match (split, whole) {
            (Some(split), None) => self.split_word(walk, from, word, spacing, split),
            (Some(split), Some(whole)) if whole.spans[0].0 > self.first_clear(walk, from, word, spacing, pad, split.min_piece) + 1e-3 => {
                Some(self.split_word(walk, from, word, spacing, split).unwrap_or(whole))
            }
            (_, whole) => whole,
        }
    }

    /// Where the word's first glyph starts: kept inside a shape (whose lines
    /// start outside it, so glyphs can reach its edge), the first spot from
    /// `from` it fits on its own. Otherwise where it would be set from
    /// `from`, unless something's in the way of its first `count` glyphs
    /// there (as the rest of a split word starts against what split it):
    /// then the first spot from there they fit.
    fn first_clear(&self, walk: &Walk, from: f32, word: &[Piece], spacing: &Spacing, pad: f32, count: usize) -> f32 {
        let set = self.start(spacing, &self.shaped(walk, from, &word[0]), from);
        let head = if self.args.within.is_some() { &word[..1] } else { &word[..count.clamp(1, word.len())] };
        if self.args.within.is_none() && matches!(self.try_run(walk, set, head, spacing, pad), Some(Ok(_))) {
            return set;
        }
        self.fit_run(walk, from, head, spacing, pad).map_or(set, |run| run.spans[0].0)
    }

    /// `word` in pieces: the longest first piece that fits from where its
    /// first glyphs start (see `first_clear`), and the rest past what stops
    /// it (broken again round whatever stops that, if need be, a piece in
    /// each gap with room for one), all `split.padding` further from what
    /// they avoid. `None` if no first piece fits, or the rest runs off the
    /// end.
    fn split_word(&self, walk: &Walk, from: f32, word: &[Piece], spacing: &Spacing, split: WordSplit) -> Option<Run> {
        let min = split.min_piece.max(1);
        let pad = split.padding * self.args.symbol_scale;
        let n = word.len();
        if n < 2 * min {
            return None;
        }
        let start = self.first_clear(walk, from, word, spacing, pad, min);
        for k in (min..=n - min).rev() {
            let Some(Ok(mut head)) = self.try_run(walk, start, &word[..k], spacing, pad) else { continue };
            let rest_from = head.spans.last().expect("a piece has glyphs").1 + self.gap();
            let rest = self.fit_word(walk, rest_from, &word[k..], &head.spacing, Some(split), pad)?;
            head.glyphs.extend(rest.glyphs);
            head.spans.extend(rest.spans);
            head.spacing = rest.spacing;
            return Some(head);
        }
        None
    }

    /// Keep a run's glyphs, and give them back.
    fn commit(&mut self, run: Run) -> Vec<Symbol> {
        for (placed, &(start, end)) in run.glyphs.iter().zip(&run.spans) {
            let at = self.offset + start;
            while self.recent.front().is_some_and(|(_, e)| at - e > self.args.symbol_scale) {
                let (footprint, _) = self.recent.pop_front().expect("checked");
                self.placed.add_polygon(&footprint, 0.0);
            }
            if !placed.is_blank() {
                self.recent.push_back((placed.footprint(), self.offset + end));
            }
        }
        self.spacing = run.spacing;
        run.glyphs
    }

    /// Done with a walk. The next one starts somewhere else, so every glyph
    /// so far is an obstacle to it.
    fn finish_walk(&mut self, walk: &Walk) {
        for (footprint, _) in self.recent.drain(..) {
            self.placed.add_polygon(&footprint, 0.0);
        }
        self.offset += walk.length();
        self.spacing = Spacing::default();
    }
}

/// Place glyphs one by one along a path's subpaths, each at the first spot
/// clear of `args.avoid` and of the glyphs before it, until the path runs
/// out. Returns the glyphs placed and those left over.
pub fn place_along_path(mut symbols: Vec<Symbol>, path: &StrokePath, args: &SymbolPlacementArgs) -> (Vec<Symbol>, Vec<Symbol>) {
    let placed = placed_along_path(&symbols, path, args);
    let unplaced = symbols.split_off(placed.len());
    (placed, unplaced)
}

/// The glyphs `place_along_path` places: as many as fit, from the first.
pub fn placed_along_path(symbols: &[Symbol], path: &StrokePath, args: &SymbolPlacementArgs) -> Vec<Symbol> {
    let mut placer = Placer::new(args);
    // Each glyph's outline is made when the path comes to it, so a line
    // costs what it holds, not all the text still to place.
    let mut pieces: Vec<Piece> = Vec::new();
    let mut placed = Vec::new();
    for substroke in path.to_substrokes() {
        if placed.len() == symbols.len() {
            break;
        }
        let walk = Walk::new(&substroke, SAMPLES_PER_CURVE);
        let mut cursor = 0.0;
        while placed.len() < symbols.len() {
            let next = placed.len();
            if pieces.len() == next {
                pieces.push(placer.piece(symbols[next].clone()));
            }
            let Some(run) = placer.fit_run(&walk, cursor, &pieces[next..=next], &placer.spacing, 0.0) else { break };
            cursor = run.spans[0].1 + placer.gap();
            placed.extend(placer.commit(run));
        }
        placer.finish_walk(&walk);
    }
    placed
}

/// Like `place_along_path`, but word by word: a word (the glyphs up to a
/// blank, which goes with it) is kept together on one subpath, the subpaths
/// being lines. A word longer than a whole line is split over lines; the
/// rules may break others (see `WordRules`).
pub fn place_words_along_path(mut symbols: Vec<Symbol>, path: &StrokePath, args: &SymbolPlacementArgs, rules: WordRules) -> (Vec<Symbol>, Vec<Symbol>) {
    let placed = placed_words_along_path(&symbols, path, args, rules);
    let unplaced = symbols.split_off(placed.len());
    (placed, unplaced)
}

/// The glyphs `place_words_along_path` places: as many as fit, from the
/// first.
pub fn placed_words_along_path(symbols: &[Symbol], path: &StrokePath, args: &SymbolPlacementArgs, rules: WordRules) -> Vec<Symbol> {
    let mut placer = Placer::new(args);
    // The next word off the rest, its glyphs' outlines made only when the
    // path comes to it, so a line costs what it holds, not all the text
    // still to place.
    let mut rest = symbols.iter();
    let next_word = |placer: &Placer, rest: &mut std::slice::Iter<Symbol>| {
        let mut word = Vec::new();
        for symbol in rest.by_ref() {
            let blank = symbol.is_blank();
            word.push(placer.piece(symbol.clone()));
            if blank {
                break;
            }
        }
        (!word.is_empty()).then_some(word)
    };
    let mut current: Option<Vec<Piece>> = None;

    let mut placed = Vec::new();
    for substroke in path.to_substrokes() {
        if current.is_none() && rest.as_slice().is_empty() {
            break;
        }
        let walk = Walk::new(&substroke, SAMPLES_PER_CURVE);
        let mut cursor = 0.0;
        let mut line_used = false;
        loop {
            if current.is_none() {
                current = next_word(&placer, &mut rest);
            }
            let Some(word) = current.as_mut() else { break };
            // Blanks after the word go wherever the word ends, even past
            // the end of the line.
            let letters = word.len() - word.iter().rev().take_while(|p| p.symbol.is_blank()).count();
            let fitted = if letters == 0 {
                Some(Run { glyphs: Vec::new(), spans: Vec::new(), spacing: placer.spacing.clone() })
            } else {
                placer.fit_word(&walk, cursor, &word[..letters], &placer.spacing, rules.split, 0.0)
            };
            match fitted {
                Some(run) => {
                    if let Some((_, end)) = run.spans.last() {
                        cursor = end + placer.gap();
                    }
                    placed.extend(placer.commit(run));
                    for blank in &word[letters..] {
                        let blank = &placer.shaped(&walk, cursor, blank);
                        placed.push(placer.spot_or_end(&walk, cursor, blank));
                        cursor += blank.outline.width() + placer.gap_after(blank);
                    }
                    current = None;
                    line_used = true;
                }
                None => {
                    let width: f32 = word[..letters].iter().map(|p| p.outline.width() + placer.gap()).sum::<f32>() - placer.gap();
                    if !line_used && width > args.longest_line.unwrap_or(0.0).max(walk.length()) {
                        // Too long for any line: as much as fits here, and
                        // the rest on the next.
                        let mut fitted = 0;
                        while fitted < letters {
                            let Some(run) = placer.fit_run(&walk, cursor, &word[fitted..=fitted], &placer.spacing, 0.0) else { break };
                            cursor = run.spans[0].1 + placer.gap();
                            placed.extend(placer.commit(run));
                            fitted += 1;
                        }
                        word.drain(..fitted);
                    } else if let Some(min) = rules.break_at_end.map(|min| min.max(1)).filter(|&min| letters >= 2 * min) {
                        // Cut at the end of the line: the longest head
                        // that fits, leaving enough for the next.
                        if let Some(run) = (min..=letters - min).rev().find_map(|k| placer.fit_run(&walk, cursor, &word[..k], &placer.spacing, 0.0)) {
                            let head = run.glyphs.len();
                            placed.extend(placer.commit(run));
                            word.drain(..head);
                        }
                    }
                    break;
                }
            }
        }
        placer.finish_walk(&walk);
    }
    placed
}

#[cfg(test)]
mod tests {
    use super::*;

    fn outline(points: &[(f32, f32)], pad: f32) -> Outline {
        Outline::new(&points.iter().map(|&(x, y)| Vec2::new(x, y)).collect::<Vec<_>>(), pad, 0.0)
    }

    /// An x-height that joins as the glyph scale: half a glyph scale apart.
    const X_HEIGHT: f32 = 2.0 * 0.5 / JOIN_REACH;

    fn glyph(svg: &str) -> Symbol {
        Symbol::new_default_from_base_rc(Rc::new(SymbolBase::new(SymbolType::Pathed(svg.parse().unwrap()))))
    }

    /// A joining glyph two units wide: a stroke across, entered and left,
    /// and a dot above it, at `x`.
    fn joining(x: f32) -> Symbol {
        let joins = Joins { enters: true, leaves: true, entry_high: false, exit_high: false, x_height: X_HEIGHT };
        let base = SymbolBase::new(SymbolType::Pathed("M -1 0 L 1 0 M 0 -1 L 0 -0.9".parse().unwrap())).with_joins(Some(joins));
        let mut glyph = Symbol::new_default_from_base_rc(Rc::new(base)).with_joined(true);
        glyph.set_position(Vec2::new(x, 0.0));
        glyph
    }

    #[test]
    fn joined_glyphs_are_one_stroke_then_their_lifts() {
        // Each glyph is a unit wide as placed, so 1.2 apart they're 0.2
        // from end to start: joined, a word of one stroke and two dots.
        let word = [joining(0.0), joining(1.2)];
        let paths = joined_paths(&word, |_| false);
        assert_eq!(paths.len(), 1);
        assert_eq!(paths[0].0, 0..2);
        let subpaths = paths[0].1.subpaths();
        assert_eq!(subpaths.len(), 3);
        let (start, end) = ends(subpaths[0].commands()).unwrap();
        assert!(start.distance(Vec2::new(-0.5, 0.0)) < 1e-6 && end.distance(Vec2::new(1.7, 0.0)) < 1e-6, "{:?} {:?}", start, end);
        // A glyph alone is drawn as it is.
        assert_eq!(joined_paths(&word[..1], |_| false)[0].1.commands().len(), word[0].placed_strokepath().commands().len());
    }

    #[test]
    fn joins_break_at_blanks_distances_breaks_and_unjoined_glyphs() {
        let blank = Symbol::new_default_from_base_rc(Rc::new(SymbolBase::new(SymbolType::Blank(0.2, 1.0))));
        let spans = |glyphs: &[Symbol], breaks: &dyn Fn(usize) -> bool| -> Vec<Range<usize>> {
            joined_paths(glyphs, breaks).into_iter().map(|(span, _)| span).collect()
        };
        assert_eq!(spans(&[joining(0.0), blank, joining(1.2)], &|_| false), [0..1, 2..3]);
        assert_eq!(spans(&[joining(0.0), joining(3.0)], &|_| false), [0..1, 1..2]);
        assert_eq!(spans(&[joining(0.0), joining(1.2), joining(2.4)], &|k| k == 2), [0..2, 2..3]);
        assert_eq!(spans(&[joining(0.0), joining(1.2).with_joined(false)], &|_| false), [0..1, 1..2]);
        let mut leaves_not = joining(0.0);
        leaves_not.base = Rc::new((*leaves_not.base).clone().with_joins(Some(Joins { leaves: false, ..leaves_not.joins().unwrap() })));
        assert_eq!(spans(&[leaves_not, joining(1.2)], &|_| false), [0..1, 1..2]);
    }

    #[test]
    fn joins_trim_lead_ins_that_start_behind_the_last_stroke() {
        // The second's lead-in starts a little behind where the first
        // ends, below it: joined as it is, the pen would double back over
        // itself there. The join trims the lead-in, and the word runs on.
        let joins = Joins { enters: true, leaves: true, entry_high: false, exit_high: false, x_height: X_HEIGHT };
        let base = SymbolBase::new(SymbolType::Pathed("M -1 0.1 L 1 -0.1".parse().unwrap())).with_joins(Some(joins));
        let mut second = Symbol::new_default_from_base_rc(Rc::new(base)).with_joined(true);
        second.set_position(Vec2::new(0.95, 0.0));
        let path = &joined_paths(&[joining(0.0), second], |_| false)[0].1;
        let samples = path.to_substrokes()[0].get_point_samples(0.01);
        assert!(samples.windows(2).all(|w| w[1].point.x > w[0].point.x - 1e-4), "{:?}", path.commands());
        assert!(samples.last().unwrap().point.distance(Vec2::new(1.45, -0.05)) < 0.02, "{:?}", path.commands());
    }

    #[test]
    fn joins_turn_sharply_rather_than_loop() {
        // The second glyph sets off back the way the join came: the join
        // runs straight in, its last handle on the line across.
        let back = Joins { enters: true, leaves: true, entry_high: false, exit_high: false, x_height: X_HEIGHT };
        let base = SymbolBase::new(SymbolType::Pathed("M 1 0 L -1 0".parse().unwrap())).with_joins(Some(back));
        let mut second = Symbol::new_default_from_base_rc(Rc::new(base)).with_joined(true);
        second.set_position(Vec2::new(0.2, 0.0));
        let path = &joined_paths(&[joining(0.0), second], |_| false)[0].1;
        let join = path.commands().iter().find_map(|c| match *c { PathCmd::CubicCurveTo(_, _, x2, y2, x, y) => Some((Vec2::new(x2, y2), Vec2::new(x, y))), _ => None }).unwrap();
        assert!(join.0.y.abs() < 1e-6 && join.0.x < join.1.x, "{:?}", join);
    }

    #[test]
    fn boxes_are_set_at_their_widths() {
        let a = outline(&[(-1.0, -1.0), (1.0, -1.0), (1.0, 1.0), (-1.0, 1.0)], 0.1);
        let b = outline(&[(-0.5, -1.0), (0.5, -1.0), (0.5, 1.0), (-0.5, 1.0)], 0.2);
        assert!((a.advance(&b) - 1.8).abs() < 1e-6, "{}", a.advance(&b));
        assert!((a.width() - 2.2).abs() < 1e-6 && (b.left() + 0.7).abs() < 1e-6);
    }

    #[test]
    fn glyphs_tuck_into_each_other_as_far_as_their_outlines_allow() {
        // A narrow A and V, their steep sides parallel, a quarter apart
        // across at every height: half what their widths would set them at.
        let a = outline(&[(0.0, -1.0), (0.25, 1.0), (-0.25, 1.0)], 0.0);
        let v = outline(&[(-0.25, -1.0), (0.25, -1.0), (0.0, 1.0)], 0.0);
        assert!((a.advance(&v) - 0.25).abs() < 1e-6, "{}", a.advance(&v));
        assert!((v.advance(&a) - 0.25).abs() < 1e-6, "{}", v.advance(&a));
        // Sides flatter than the cones are kept to the cones' slope: a
        // wide A and V tuck in less than their sides would let them.
        let a = outline(&[(0.0, -1.0), (1.0, 1.0), (-1.0, 1.0)], 0.0);
        let v = outline(&[(-1.0, -1.0), (1.0, -1.0), (0.0, 1.0)], 0.0);
        assert!((a.advance(&v) - (2.0 - 2.0 * TUCK)).abs() < 1e-6, "{}", a.advance(&v));
    }

    #[test]
    fn glyphs_that_share_no_height_tuck_only_a_little() {
        // A low box, and a mark half a unit above it: the mark comes in
        // over the box by TUCK of that half unit, not back over the box.
        let low = outline(&[(-1.0, 0.0), (1.0, 0.0), (1.0, 1.0), (-1.0, 1.0)], 0.0);
        let mark = outline(&[(-0.1, -1.0), (0.1, -1.0), (0.1, -0.5), (-0.1, -0.5)], 0.0);
        let side_by_side = 1.1;
        assert!((low.advance(&mark) - (side_by_side - TUCK * 0.5)).abs() < 1e-6, "{}", low.advance(&mark));
        assert!((mark.advance(&low) - (side_by_side - TUCK * 0.5)).abs() < 1e-6, "{}", mark.advance(&low));
    }

    #[test]
    fn leaning_glyphs_keeps_their_spacing() {
        const BAR: &str = "M -0.5 -1 L 0.5 -1 L 0.5 1 L -0.5 1 Z";
        let upright = glyph(BAR).outline(2.0);
        let leant = glyph(BAR).with_skew(0.4).outline(2.0);
        // Leant, it's wider by its lean, but set as close as it was.
        assert!((leant.width() - upright.width() - 2.0 * 0.4f32.tan()).abs() < 0.02, "{} -> {}", upright.width(), leant.width());
        assert!((leant.advance(&leant) - upright.advance(&upright)).abs() < 0.02, "{} -> {}", upright.advance(&upright), leant.advance(&leant));
        // So are glyphs that share no height, however far they lean.
        const LOW: &str = "M -0.8 0.2 L 0.8 0.2 L 0.8 1 L -0.8 1 Z";
        const MARK: &str = "M 0 -1 L 0 -0.4";
        for skew in [0.3, 1.0, -0.8] {
            let pair = |skew: f32| glyph(LOW).with_skew(skew).outline(2.0).advance(&glyph(MARK).with_skew(skew).outline(2.0));
            assert!((pair(skew) - pair(0.0)).abs() < 1e-4, "{}: {} -> {}", skew, pair(0.0), pair(skew));
        }
        // Its strokes and footprint lean with it, tops forward.
        let top = glyph(BAR).with_skew(0.4).footprint().into_iter().filter(|p| p.y < -0.4).map(|p| p.x).fold(f32::MIN, f32::max);
        assert!((top - (0.25 + 0.5 * 0.4f32.tan())).abs() < 0.01, "{}", top);
        let bounds = glyph(BAR).with_skew(0.4).placed_strokepath().points_within().iter().fold(f32::MIN, |m, p| m.max(p.x));
        assert!((bounds - (0.25 + 0.5 * 0.4f32.tan())).abs() < 1e-5, "{}", bounds);
    }

    #[test]
    fn glyphs_can_hold_an_angle_along_a_path() {
        // Wide bars up a steep line and round a bend, held upright: upright
        // wherever they are, each further along, and set as close as their
        // outlines allow at that angle, clear of each other but not far.
        const WIDE: &str = "M -1 -0.3 L 1 -0.3 L 1 0.3 L -1 0.3 Z";
        let path = StrokePath::new().move_to(0.0, 0.0).line_to(30.0, -40.0).cubic_curve_to(50.0, -66.0, 90.0, -66.0, 140.0, -40.0);
        let symbols = vec![glyph(WIDE); 12];
        for angle in [0.0, 0.3] {
            let args = SymbolPlacementArgs { angle: Some(angle), ..SymbolPlacementArgs::new(8.0) };
            let (placed, unplaced) = place_along_path(symbols.clone(), &path, &args);
            assert!(unplaced.is_empty() && placed.len() == 12);
            for pair in placed.windows(2) {
                assert_eq!(pair[1].rotation_rad(), angle);
                let shrunk = |g: &Symbol| { let c = g.position(); g.footprint().into_iter().map(|p| c + (p - c) * 0.98).collect::<Vec<_>>() };
                assert!(!shapes_within(&shrunk(&pair[0]), &shrunk(&pair[1]), 0.0), "{}: glyphs at {:?} and {:?} overlap", angle, pair[0].position(), pair[1].position());
                assert!(pair[0].position().distance(pair[1].position()) < 8.5, "{}: glyphs at {:?} and {:?} are set apart", angle, pair[0].position(), pair[1].position());
            }
        }
        // Turned to the line instead, they lie along it.
        let (placed, _) = place_along_path(symbols, &path, &SymbolPlacementArgs::new(8.0));
        assert!((placed[0].rotation_rad() - (-40.0f32).atan2(30.0)).abs() < 1e-3, "{}", placed[0].rotation_rad());
    }

    #[test]
    fn glyphs_move_apart_round_tight_bends_if_asked() {
        // Wide bars turned round a hairpin: spaced along the line, the ones
        // round its bend land on each other; asked to, each moves on till
        // it's clear of the one before.
        const WIDE: &str = "M -1 -0.3 L 1 -0.3 L 1 0.3 L -1 0.3 Z";
        let path = StrokePath::new().move_to(0.0, 0.0).line_to(60.0, 0.0).cubic_curve_to(72.0, 0.0, 72.0, -16.0, 60.0, -16.0).line_to(0.0, -16.0);
        let overlaps = |placed: &[Symbol]| {
            let shrunk = |g: &Symbol| { let c = g.position(); g.footprint().into_iter().map(|p| c + (p - c) * 0.98).collect::<Vec<_>>() };
            placed.windows(2).filter(|pair| shapes_within(&shrunk(&pair[0]), &shrunk(&pair[1]), 0.0)).count()
        };
        let (placed, _) = place_along_path(vec![glyph(WIDE); 10], &path, &SymbolPlacementArgs::new(8.0));
        assert!(overlaps(&placed) > 0, "the bend should crowd them");
        let args = SymbolPlacementArgs { apart_on_bends: true, ..SymbolPlacementArgs::new(8.0) };
        let (apart, _) = place_along_path(vec![glyph(WIDE); 10], &path, &args);
        assert!(apart.len() >= 6 && overlaps(&apart) == 0, "{} placed, {} overlapping", apart.len(), overlaps(&apart));
        // On the straight before the bend, they're set as before.
        assert_eq!(placed[0].position(), apart[0].position());
        assert_eq!(placed[1].position(), apart[1].position());
    }

    #[test]
    fn a_glyph_keeps_clear_of_the_one_before_its_neighbour() {
        // An L, a mark tucked over its foot, then a bar as tall as the L:
        // past the mark, the bar would land on the L's foot.
        let l = Rc::new(outline(&[(-1.0, -1.0), (-1.0, 1.0), (1.0, 1.0)], 0.0));
        let mark = Rc::new(outline(&[(-0.1, -1.0), (0.1, -1.0), (0.1, -0.6), (-0.1, -0.6)], 0.0));
        let bar = outline(&[(-0.5, -1.0), (0.5, -1.0), (0.5, 1.0), (-0.5, 1.0)], 0.0);
        let mut spacing = Spacing::default();
        spacing.push(l.clone(), l.left());
        let mark_at = spacing.start(&mark, l.right(), 0.0) - mark.left();
        assert!((mark_at - l.advance(&mark)).abs() < 1e-6 && mark_at < l.right(), "the mark is over the foot: {}", mark_at);
        spacing.push(mark.clone(), mark_at + mark.left());
        assert!(mark_at + mark.advance(&bar) < l.advance(&bar), "set beside the mark alone, the bar would hit the L");
        let bar_at = spacing.start(&bar, mark_at + mark.right(), 0.0) - bar.left();
        assert!((bar_at - l.advance(&bar)).abs() < 1e-6, "the bar clears the L: {}", bar_at);
    }
}
