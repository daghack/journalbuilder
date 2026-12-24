//! Path tools for scripts (see `path_ops`): booleans and offsets of the
//! shapes paths enclose, measuring along them, the parts of an outline
//! facing a way, bending paths and canvases point by point, and copies
//! moved as the in-place transforms move them.
//!
//! As with the other path functions, those that change a path change it
//! in place and return it; `facing` gives a new path, and `translated`,
//! `rotated` and `scaled` new copies.

use std::cell::RefCell;

use parry2d::math::Vec2 as PVec;
use rhai::{Array, Dynamic, Engine, EvalAltResult, FnPtr, Map, NativeCallContext};

use super::callback::Callback;
use super::options::{check_keys, float, number, one_of};
use super::path::{fill_rule, vecs};
use super::vec::scale_factors;
use super::{check_finite, Canvas, Path, RhaiResult, Vec2};
use crate::journal::ornament;
use crate::journal::path_ops::{self, BoolOp, Cap, Join};
use crate::journal::paths::StrokePath;
use crate::journal::tube;

/// How long the lines a warp bends are, at most, by default.
const WARP_STEP: f32 = 4.0;

fn boolean(path: &mut Path, other: &Path, options: &Map, op: BoolOp) -> RhaiResult<Path> {
    let caller = match op {
        BoolOp::Union => "union",
        BoolOp::Intersect => "intersect",
        BoolOp::Subtract => "subtract",
    };
    check_keys(caller, options, &["fill_rule"])?;
    let rule = fill_rule(caller, options)?;
    // Copy first: `p.union(p)` shares one value.
    let other = other.get();
    check_finite(caller, &other)?;
    check_finite(caller, &path.borrow())?;
    Ok(path.update(|p| *p = path_ops::boolean(p, &other, op, rule)))
}

fn offset(path: &mut Path, distance: &Dynamic, options: &Map) -> RhaiResult<Path> {
    const CALLER: &str = "offset";
    check_keys(CALLER, options, &["join", "caps", "fill_rule"])?;
    let d = float(CALLER, "the distance", distance)? as f32;
    let join = match options.get("join") {
        None => Join::Round,
        Some(v) => Join::from_name(&one_of(CALLER, "join", v, &Join::NAMES)?).expect("checked"),
    };
    let cap = match options.get("caps") {
        None => Cap::Round,
        Some(v) => Cap::from_name(&one_of(CALLER, "caps", v, &Cap::NAMES)?).expect("checked"),
    };
    let rule = fill_rule(CALLER, options)?;
    check_finite(CALLER, &path.borrow())?;
    Ok(path.update(|p| *p = path_ops::offset(p, d, rule, join, cap)))
}

fn point_at(path: &mut Path, distance: &Dynamic) -> RhaiResult<Map> {
    const CALLER: &str = "point_at";
    let distance = float(CALLER, "the distance", distance)? as f32;
    let (at, way) = path_ops::point_at(&path.borrow(), distance).ok_or_else(|| -> Box<EvalAltResult> {
        format!("{}: the path is empty", CALLER).into()
    })?;
    let mut map = Map::new();
    map.insert("position".into(), Dynamic::from(Vec2::new(at.x as f64, at.y as f64)));
    map.insert("angle".into(), Dynamic::from(way.y.atan2(way.x) as f64));
    Ok(map)
}

fn facing(path: &mut Path, toward: Vec2, options: &Map) -> RhaiResult<Path> {
    const CALLER: &str = "facing";
    check_keys(CALLER, options, &["spread"])?;
    let toward = PVec::from(toward);
    if toward.length() == 0.0 {
        return Err(format!("{}: the direction should be a vec of some length, not vec2(0, 0)", CALLER).into());
    }
    let spread = number(CALLER, options, "spread")?.unwrap_or(std::f32::consts::FRAC_PI_2);
    if !(0.0..=std::f32::consts::PI).contains(&spread) {
        return Err(format!("{}: 'spread' is an angle from 0 to PI, got {}", CALLER, spread).into());
    }
    Ok(Path::new(path_ops::facing(&path.borrow(), toward, spread)))
}

const BAND_KEYS: [&str; 5] = ["breadth", "count", "offset", "flip", "gap"];

/// `path.band(art[, #{ breadth, count, offset, flip, gap }])`: art repeated
/// along the path and bent to it (see `ornament::band`): a path for a
/// path, or parts for a glyph or a map of paths.
fn band(path: &mut Path, art: &Dynamic, options: &Map) -> RhaiResult<Dynamic> {
    const CALLER: &str = "path.band";
    check_keys(CALLER, options, &BAND_KEYS)?;
    let (art, lone) = super::art::art_of(CALLER, "the art", art)?;
    let breadth = match number(CALLER, options, "breadth")? {
        Some(b) if !(b > 0.0) => return Err(format!("{}: 'breadth' should be above 0, got {}", CALLER, b).into()),
        b => b,
    };
    let count = match options.get("count") {
        None => None,
        Some(v) => Some(v.as_int().ok().and_then(|n| usize::try_from(n).ok()).filter(|&n| n <= 100_000)
            .ok_or_else(|| -> Box<EvalAltResult> { format!("{}: 'count' should be a whole number from 0 to 100000, got {}", CALLER, v).into() })?),
    };
    let gap = number(CALLER, options, "gap")?.unwrap_or(0.0);
    if gap < 0.0 {
        return Err(format!("{}: 'gap' should be at least 0, got {}", CALLER, gap).into());
    }
    let settings = ornament::BandSettings {
        breadth,
        count,
        offset: number(CALLER, options, "offset")?.unwrap_or(0.0),
        flip: super::art::flag(CALLER, options, "flip", false)?,
        gap,
    };
    check_finite(CALLER, &path.borrow())?;
    let parts = ornament::band(&path.borrow(), &art, &settings);
    if lone {
        let lines = parts.into_iter().find(|(name, _)| name == "lines").map(|(_, p)| p).unwrap_or_default();
        return Ok(Dynamic::from(Path::new(lines)));
    }
    Ok(Dynamic::from_map(parts.into_iter().map(|(name, p)| (name.into(), Dynamic::from(Path::new(p)))).collect()))
}

/// `path.faces([#{ min_area }])`: the regions the path's lines part the
/// page into, each a path of closed lines, outward from the middle.
fn faces(p: &mut Path, options: &Map) -> RhaiResult<Array> {
    const CALLER: &str = "path.faces";
    check_keys(CALLER, options, &["min_area"])?;
    let min_area = number(CALLER, options, "min_area")?.unwrap_or(1.0);
    if !(min_area >= 0.0 && min_area.is_finite()) {
        return Err(format!("{}: 'min_area' should be a number from 0 up, got {}", CALLER, min_area).into());
    }
    let path = p.borrow();
    check_finite(CALLER, &path)?;
    Ok(path_ops::faces(&path, min_area).into_iter().map(|face| Dynamic::from(Path::new(face))).collect())
}

fn dashed(p: &mut Path, dash: &Dynamic, gap: &Dynamic, options: &Map) -> RhaiResult<Path> {
    const CALLER: &str = "path.dashed";
    check_keys(CALLER, options, &["fit"])?;
    let (dash, gap) = (float(CALLER, "the dash", dash)?, float(CALLER, "the gap", gap)?);
    if !(dash > 0.0 && dash.is_finite()) {
        return Err(format!("{}: the dash should be above zero, got {}", CALLER, dash).into());
    }
    if !(gap >= 0.0 && gap.is_finite()) {
        return Err(format!("{}: the gap should be at least zero, got {}", CALLER, gap).into());
    }
    let fit = match options.get("fit") {
        None => false,
        Some(v) => v.as_bool().map_err(|_| format!("{}: 'fit' should be true or false, got {}", CALLER, v))?,
    };
    let path = p.borrow();
    check_finite(CALLER, &path)?;
    Ok(Path::new(path_ops::dashed(&path, dash as f32, gap as f32, fit)))
}

/// What `radial` takes.
const RADIAL_KEYS: [&str; 4] = ["phase", "flip", "upright", "alternate"];

/// How `radial` sets copies round a centre.
struct Radial {
    center: PVec,
    count: usize,
    phase: f32,
    flip: bool,
    upright: bool,
}

impl Radial {
    fn new(caller: &str, center: Vec2, count: i64, options: &Map) -> RhaiResult<Radial> {
        check_keys(caller, options, &RADIAL_KEYS)?;
        if !(1..=10_000).contains(&count) {
            return Err(format!("{}: count should be a whole number from 1 to 10000, got {}", caller, count).into());
        }
        let phase = number(caller, options, "phase")?.unwrap_or(0.0);
        if !phase.is_finite() {
            return Err(format!("{}: 'phase' should be a number, got {}", caller, phase).into());
        }
        Ok(Radial {
            center: center.into(),
            count: count as usize,
            phase,
            flip: super::art::flag(caller, options, "flip", false)?,
            upright: super::art::flag(caller, options, "upright", false)?,
        })
    }
    /// How far round copy `k` is turned.
    fn angle(&self, k: usize) -> f32 {
        self.phase + k as f32 * std::f32::consts::TAU / self.count as f32
    }
    /// Which way the line from the centre through art whose middle is
    /// `middle` runs: what a flipped copy is mirrored across.
    fn spoke(&self, middle: Option<PVec>) -> f32 {
        match middle {
            Some(m) if (m - self.center).length() > 1e-6 => (m.y - self.center.y).atan2(m.x - self.center.x),
            _ => -std::f32::consts::FRAC_PI_2,
        }
    }
    /// Copy `k`'s moves, as `steps` takes them in turn: mirrored first, if
    /// it's flipped, then turned round the centre, or for upright copies
    /// moved as far round without turning.
    fn place(&self, k: usize, middle: Option<PVec>, steps: &mut dyn FnMut(Step)) {
        let c = self.center;
        if self.flip && k % 2 == 1 {
            let spoke = self.spoke(middle);
            steps(Step::Move(-c));
            steps(Step::Turn(-spoke));
            steps(Step::Scale(PVec::new(1.0, -1.0)));
            steps(Step::Turn(spoke));
            steps(Step::Move(c));
        }
        let angle = self.angle(k);
        if self.upright {
            let from = middle.unwrap_or(c) - c;
            let (s, co) = angle.sin_cos();
            let to = PVec::new(from.x * co - from.y * s, from.x * s + from.y * co);
            steps(Step::Move(to - from));
        } else {
            steps(Step::Move(-c));
            steps(Step::Turn(angle));
            steps(Step::Move(c));
        }
    }
}

/// One move of a copy `radial` makes, about the origin.
enum Step {
    Move(PVec),
    Turn(f32),
    Scale(PVec),
}

/// The middle of a path's box.
fn path_middle(path: &StrokePath) -> Option<PVec> {
    let points: Vec<PVec> = path.flattened(0.5).into_iter().flat_map(|(line, _)| line).collect();
    let first = *points.first()?;
    let (lo, hi) = points.iter().fold((first, first), |(lo, hi), &p| (lo.min(p), hi.max(p)));
    Some((lo + hi) / 2.0)
}

/// `path.radial(center, count[, #{ phase, flip, upright, alternate }])`:
/// `count` copies of the path round `center`, as one path.
fn radial_path(p: &mut Path, center: Vec2, count: i64, options: &Map) -> RhaiResult<Path> {
    const CALLER: &str = "path.radial";
    let radial = Radial::new(CALLER, center, count, options)?;
    let art = p.get();
    let alternate = match options.get("alternate") {
        None => None,
        Some(v) => Some(v.clone().try_cast::<Path>().map(|a| a.get())
            .ok_or_else(|| -> Box<EvalAltResult> { format!("{}: 'alternate' should be a path, got {}", CALLER, v.type_name()).into() })?),
    };
    let mut out = StrokePath::new();
    for k in 0..radial.count {
        let mut copy = match (&alternate, k % 2) {
            (Some(other), 1) => other.clone(),
            _ => art.clone(),
        };
        let middle = path_middle(&copy);
        radial.place(k, middle, &mut |step| match step {
            Step::Move(v) => copy.translate_by(v),
            Step::Turn(a) => copy.rotate_around(PVec::ZERO, a),
            Step::Scale(s) => copy.scale_by(s),
        });
        out.append(copy);
    }
    Ok(Path::new(out))
}

/// `canvas.radial(center, count[, options])`: `count` copies of the
/// canvas round `center`, on a new canvas; the canvas is left as it was.
fn radial_canvas(c: &mut Canvas, center: Vec2, count: i64, options: &Map) -> RhaiResult<Canvas> {
    const CALLER: &str = "canvas.radial";
    let radial = Radial::new(CALLER, center, count, options)?;
    let mut alternate = match options.get("alternate") {
        None => None,
        Some(v) => Some(v.clone().try_cast::<Canvas>()
            .ok_or_else(|| -> Box<EvalAltResult> { format!("{}: 'alternate' should be a canvas, got {}", CALLER, v.type_name()).into() })?),
    };
    let mut out: Option<Canvas> = None;
    for k in 0..radial.count {
        let mut copy = match (&mut alternate, k % 2) {
            (Some(other), 1) => super::canvas::copied(other),
            _ => super::canvas::copied(c),
        };
        let middle = super::canvas::stroke_bounds(&copy.borrow().strokes).map(|(lines, _)| lines.center());
        copy.update(|data| radial.place(k, middle, &mut |step| match step {
            Step::Move(v) => data.translate_by(v),
            Step::Turn(a) => data.rotate_around(PVec::ZERO, a),
            Step::Scale(s) => data.scale_by(s),
        }));
        match &mut out {
            None => out = Some(copy),
            Some(all) => {
                let copy = copy.get();
                all.update(|data| data.append(&copy));
            }
        }
    }
    Ok(out.expect("count is at least 1"))
}

/// The point `f` puts `p` at.
fn call_point(caller: &str, f: &Callback, p: PVec) -> RhaiResult<PVec> {
    let to = f.call([Dynamic::from(Vec2::new(p.x as f64, p.y as f64))])?;
    let type_name = to.type_name();
    let to = to.try_cast::<Vec2>().ok_or_else(|| -> Box<EvalAltResult> {
        format!("{}: the function should give a vec for each point, got {}", caller, type_name).into()
    })?;
    if !(to.x.is_finite() && to.y.is_finite()) {
        return Err(format!("{}: the function put a point at vec2({}, {})", caller, to.x, to.y).into());
    }
    Ok(to.into())
}

fn warp_step(caller: &str, options: &Map) -> RhaiResult<f32> {
    check_keys(caller, options, &["step"])?;
    match number(caller, options, "step")? {
        None => Ok(WARP_STEP),
        Some(step) if step > 0.0 && step.is_finite() => Ok(step),
        Some(step) => Err(format!("{}: 'step' should be above 0, got {}", caller, step).into()),
    }
}

fn warp_path(ctx: &NativeCallContext, path: &mut Path, f: &FnPtr, options: &Map) -> RhaiResult<Path> {
    const CALLER: &str = "path.warp";
    let step = warp_step(CALLER, options)?;
    // Copy first: the function may read the path.
    let f = Callback::new(ctx, f);
    let warped = path_ops::warp(&path.get(), step, |p| call_point(CALLER, &f, p))?;
    Ok(path.update(|p| *p = warped))
}

fn warp_canvas(ctx: &NativeCallContext, canvas: &mut Canvas, f: &FnPtr, options: &Map) -> RhaiResult<Canvas> {
    const CALLER: &str = "canvas.warp";
    let step = warp_step(CALLER, options)?;
    let f = Callback::new(ctx, f);
    warp_canvas_by(canvas, step, |q| call_point(CALLER, &f, q))
}

/// `canvas` with every point moved by `f`, its strokes `step` apart
/// first: in place, and given.
pub(super) fn warp_canvas_by(canvas: &mut Canvas, step: f32, f: impl Fn(PVec) -> RhaiResult<PVec>) -> RhaiResult<Canvas> {
    let mut data = canvas.get();
    let failed: RefCell<Option<Box<EvalAltResult>>> = RefCell::new(None);
    let warp = |p: &mut StrokePath| {
        if failed.borrow().is_some() {
            return;
        }
        match path_ops::warp(p, step, |q| f(q)) {
            Ok(warped) => *p = warped,
            Err(e) => *failed.borrow_mut() = Some(e),
        }
    };
    for stroke in &mut data.strokes {
        warp(&mut stroke.path);
    }
    // The committed canvases' corners go where their points do.
    for mark in &mut data.commits {
        for corner in &mut mark.corners {
            if failed.borrow().is_none() {
                match f(*corner) {
                    Ok(to) => *corner = to,
                    Err(e) => *failed.borrow_mut() = Some(e),
                }
            }
        }
    }
    if let Some(e) = failed.into_inner() {
        return Err(e);
    }
    // A bend can't be done again to other symbols: what the canvas holds
    // is strokes now.
    data.symbolics.clear();
    Ok(canvas.update(|c| *c = data))
}

fn append_all(path: &mut Path, paths: Array) -> RhaiResult<Path> {
    let mut all = StrokePath::new();
    for (i, p) in paths.into_iter().enumerate() {
        let type_name = p.type_name();
        let p = p.try_cast::<Path>().ok_or_else(|| -> Box<EvalAltResult> {
            format!("append: each of the paths should be a path, but [{}] is {}", i, type_name).into()
        })?;
        // Copied first: `p.append([p])` shares one value.
        all.append(p.get());
    }
    Ok(path.update(|p| p.append(all)))
}

/// `new_curve(points[, #{ closed }])`: a smooth curve through the points.
fn new_curve(points: &Array, options: &Map) -> RhaiResult<Path> {
    const CALLER: &str = "new_curve";
    check_keys(CALLER, options, &["closed"])?;
    let closed = match options.get("closed") {
        None => false,
        Some(c) => c.as_bool().map_err(|_| format!("{}: 'closed' should be true or false, got {}", CALLER, c))?,
    };
    Ok(Path::new(tube::curve_through(&vecs(CALLER, points)?, closed)))
}

/// `new_tube(spine, widths[, #{ caps }])`: a band along the spine (the
/// curve through an array of points, or a path of one subpath), as wide at
/// each point as `widths` says: a number all along, an array of one width
/// for each of the spine's points (eased between), or a function of how
/// far along it is, from 0 to 1.
fn new_tube(ctx: &NativeCallContext, spine: &Dynamic, widths: &Dynamic, options: &Map) -> RhaiResult<Path> {
    const CALLER: &str = "new_tube";
    check_keys(CALLER, options, &["caps"])?;
    let round = match options.get("caps") {
        None => false,
        Some(v) => one_of(CALLER, "caps", v, &["flat", "round"])? == "round",
    };
    let path = if let Some(points) = spine.clone().try_cast::<Array>() {
        tube::curve_through(&vecs(CALLER, &points)?, false)
    } else if let Some(path) = spine.clone().try_cast::<Path>() {
        path.get()
    } else {
        return Err(format!("{}: the spine should be an array of vec2s or a path, got {}", CALLER, spine.type_name()).into());
    };
    check_finite(CALLER, &path)?;
    let sampled = tube::sample(&path, 1.0).ok_or_else(|| -> Box<EvalAltResult> {
        format!("{}: the spine should be one line (one subpath), not {}", CALLER, path.substroke_count()).into()
    })?;
    let length = sampled.samples.last().map_or(0.0, |s| s.along);
    let checked = |w: f64, what: &str| -> RhaiResult<f32> {
        if w >= 0.0 && w.is_finite() {
            Ok(w as f32)
        } else {
            Err(format!("{}: {} should be 0 or more, got {}", CALLER, what, w).into())
        }
    };
    let mut points = Vec::with_capacity(sampled.samples.len());
    if let Some(f) = widths.clone().try_cast::<FnPtr>() {
        let f = Callback::new(ctx, &f);
        for s in &sampled.samples {
            let t = if length > 0.0 { s.along / length } else { 0.0 };
            let w = f.call([Dynamic::from(t as f64)])?;
            points.push((s.at, checked(float(CALLER, "the width function's value", &w)?, "each width")?));
        }
    } else if let Some(list) = widths.clone().try_cast::<Array>() {
        let list = list.iter().map(|w| checked(float(CALLER, "each width", w)?, "each width")).collect::<RhaiResult<Vec<f32>>>()?;
        if list.len() != sampled.points {
            return Err(format!("{}: there should be a width for each of the spine's {} points, got {}", CALLER, sampled.points, list.len()).into());
        }
        let n = list.len();
        for s in &sampled.samples {
            let (a, b) = (list[s.span % n], list[(s.span + 1) % n]);
            let e = s.t * s.t * (3.0 - 2.0 * s.t);
            points.push((s.at, a + (b - a) * e));
        }
    } else {
        let w = checked(float(CALLER, "the width", widths)?, "the width")?;
        points.extend(sampled.samples.iter().map(|s| (s.at, w)));
    }
    Ok(Path::new(tube::tube(&points, sampled.closed, round)))
}

pub(super) fn register(engine: &mut Engine) {
    engine
        .register_fn("new_curve", |points: Array| new_curve(&points, &Map::new()))
        .register_fn("new_curve", |points: Array, options: Map| new_curve(&points, &options))
        .register_fn("new_tube", |ctx: NativeCallContext, spine: Dynamic, widths: Dynamic| new_tube(&ctx, &spine, &widths, &Map::new()))
        .register_fn("new_tube", |ctx: NativeCallContext, spine: Dynamic, widths: Dynamic, options: Map| new_tube(&ctx, &spine, &widths, &options));
    engine
        .register_fn("union", |p: &mut Path, other: Path| boolean(p, &other, &Map::new(), BoolOp::Union))
        .register_fn("union", |p: &mut Path, other: Path, options: Map| boolean(p, &other, &options, BoolOp::Union))
        .register_fn("intersect", |p: &mut Path, other: Path| boolean(p, &other, &Map::new(), BoolOp::Intersect))
        .register_fn("intersect", |p: &mut Path, other: Path, options: Map| boolean(p, &other, &options, BoolOp::Intersect))
        .register_fn("subtract", |p: &mut Path, other: Path| boolean(p, &other, &Map::new(), BoolOp::Subtract))
        .register_fn("subtract", |p: &mut Path, other: Path, options: Map| boolean(p, &other, &options, BoolOp::Subtract))
        .register_fn("offset", |p: &mut Path, distance: Dynamic| offset(p, &distance, &Map::new()))
        .register_fn("offset", |p: &mut Path, distance: Dynamic, options: Map| offset(p, &distance, &options))
        .register_fn("length", |p: &mut Path| -> f64 { p.borrow().length() as f64 })
        .register_fn("point_at", |p: &mut Path, distance: Dynamic| point_at(p, &distance))
        .register_fn("band", |p: &mut Path, art: Dynamic| band(p, &art, &Map::new()))
        .register_fn("band", |p: &mut Path, art: Dynamic, options: Map| band(p, &art, &options))
        .register_fn("radial", |p: &mut Path, center: Vec2, count: i64| radial_path(p, center, count, &Map::new()))
        .register_fn("radial", |p: &mut Path, center: Vec2, count: i64, options: Map| radial_path(p, center, count, &options))
        .register_fn("radial", |c: &mut Canvas, center: Vec2, count: i64| radial_canvas(c, center, count, &Map::new()))
        .register_fn("radial", |c: &mut Canvas, center: Vec2, count: i64, options: Map| radial_canvas(c, center, count, &options))
        .register_fn("dashed", |p: &mut Path, dash: Dynamic, gap: Dynamic| dashed(p, &dash, &gap, &Map::new()))
        .register_fn("dashed", |p: &mut Path, dash: Dynamic, gap: Dynamic, options: Map| dashed(p, &dash, &gap, &options))
        .register_fn("faces", |p: &mut Path| faces(p, &Map::new()))
        .register_fn("faces", |p: &mut Path, options: Map| faces(p, &options))
        .register_fn("facing", |p: &mut Path, toward: Vec2| facing(p, toward, &Map::new()))
        .register_fn("facing", |p: &mut Path, toward: Vec2, options: Map| facing(p, toward, &options))
        // `path.points`: where its lines and curves end, in order (the
        // points it goes through, not its curves' control points).
        .register_get("points", |p: &mut Path| -> Array {
            p.borrow().commands().iter()
                .filter_map(|cmd| cmd.ending_point())
                .map(|at| Dynamic::from(Vec2::new(at.x as f64, at.y as f64)))
                .collect()
        })
        .register_fn("warp", |ctx: NativeCallContext, p: &mut Path, f: FnPtr| warp_path(&ctx, p, &f, &Map::new()))
        .register_fn("warp", |ctx: NativeCallContext, p: &mut Path, f: FnPtr, options: Map| warp_path(&ctx, p, &f, &options))
        .register_fn("warp", |ctx: NativeCallContext, c: &mut Canvas, f: FnPtr| warp_canvas(&ctx, c, &f, &Map::new()))
        .register_fn("warp", |ctx: NativeCallContext, c: &mut Canvas, f: FnPtr, options: Map| warp_canvas(&ctx, c, &f, &options))
        .register_fn("append", append_all)
        // Copies moved as `translate_by`, `rotate_around` and `scale_by`
        // move in place.
        .register_fn("translated", |p: &mut Path, v: Vec2| -> Path {
            Path::new(p.get().translated_by(v.into()))
        })
        .register_fn("rotated", |p: &mut Path, point: Vec2, angle: Dynamic| -> RhaiResult<Path> {
            let angle = float("rotated", "the angle", &angle)? as f32;
            Ok(Path::new(p.get().rotated_around(point.into(), angle)))
        })
        .register_fn("scaled", |p: &mut Path, scale: Dynamic| -> RhaiResult<Path> {
            let scale = scale_factors("path.scaled", scale)?;
            let mut copy = p.get();
            copy.scale_by(scale);
            Ok(Path::new(copy))
        })
        .register_fn("translated", |c: &mut Canvas, v: Vec2| -> Canvas {
            let mut copy = super::canvas::copied(c);
            copy.update(|data| data.translate_by(v.into()))
        })
        .register_fn("rotated", |c: &mut Canvas, point: Vec2, angle: Dynamic| -> RhaiResult<Canvas> {
            let angle = float("rotated", "the angle", &angle)? as f32;
            let mut copy = super::canvas::copied(c);
            Ok(copy.update(|data| data.rotate_around(point.into(), angle)))
        })
        .register_fn("scaled", |c: &mut Canvas, scale: Dynamic| -> RhaiResult<Canvas> {
            let scale = scale_factors("canvas.scaled", scale)?;
            let mut copy = super::canvas::copied(c);
            Ok(copy.update(|data| data.scale_by(scale)))
        });
}

#[cfg(test)]
mod tests {
    use crate::journal::fonts::{FontBook, DEFAULT_GLYPHSETS};
    use crate::journal::rhaientries::JournalEngine;
    use std::rc::Rc;

    fn eval_bool(script: &str) -> bool {
        let engine = JournalEngine::new(Rc::new(FontBook::from_file(DEFAULT_GLYPHSETS).expect("fonts.json")));
        engine.engine.eval::<bool>(script).unwrap_or_else(|e| panic!("{}\n{}", e, script))
    }

    #[test]
    fn booleans_and_offsets_change_the_path_in_place() {
        assert!(eval_bool(r#"
            let a = new_rectangle(vec2(0, 0), 10, 10);
            let b = new_rectangle(vec2(5, 0), 10, 10);
            let near = |x, y| (x - y).abs() < 0.5;
            near.call(a.copy().union(b).area(), 150.0)
                && near.call(a.copy().intersect(b).area(), 50.0)
                && near.call(a.copy().subtract(b, #{ fill_rule: "nonzero" }).area(), 50.0)
                && near.call(a.copy().offset(2, #{ join: "miter" }).area(), 196.0)
                && near.call(new_line(vec2(0, 0), vec2(10, 0)).offset(1, #{ caps: "flat" }).area(), 20.0)
                && a.area() > 99.0
        "#));
    }

    #[test]
    fn measuring_along_and_facing() {
        assert!(eval_bool(r#"
            let l = new_line(vec2(0, 0), vec2(10, 0)).line_to(vec2(10, 10));
            let at = l.point_at(15);
            let lit = new_rectangle(vec2(0, 0), 10, 10).facing(vec2(-1, 0), #{ spread: 0.5 });
            (l.length() - 20.0).abs() < 1e-4
                && (at.position - vec2(10, 5)).length() < 1e-4 && (at.angle - PI() / 2.0).abs() < 1e-4
                && l.points.len() == 3
                && lit.points.all(|p| (p.x + 5.0).abs() < 1e-3)
        "#));
    }

    #[test]
    fn warps_bend_paths_and_canvases() {
        assert!(eval_bool(r#"
            let p = new_line(vec2(0, 0), vec2(10, 0)).warp(|p| vec2(p.x, p.x * p.x), #{ step: 1 });
            let ink = new_style(new_brush_style("black", "Ink Pen", #{ brush_size: 1.0 }), new_handwriting_style());
            let c = new_canvas().add(new_line(vec2(0, 0), vec2(8, 0)), ink).warp(|p| p + vec2(0, 3));
            p.points.len() == 11 && p.points.all(|q| (q.y - q.x * q.x).abs() < 1e-3)
                && c.bounds().min.y > 2.0
        "#));
    }

    #[test]
    fn curves_and_tubes() {
        assert!(eval_bool(r#"
            let pts = [vec2(0, 0), vec2(50, 20), vec2(100, 0)];
            let c = new_curve(pts);
            let ring = new_curve(pts, #{ closed: true });
            let even = new_tube(pts, 10);
            let tapered = new_tube(new_line(vec2(0, 0), vec2(100, 0)), |t| 10.0 * (1.0 - t));
            let eased = new_tube(pts, [2, 12, 2], #{ caps: "round" });
            c.points.len() == 3 && ring.points.len() == 4
                && (tapered.area() - 500.0).abs() < 2.0
                && even.area() > 1000.0 && eased.bounds().height > 12.0
        "#));
    }

    #[test]
    fn hatching_can_follow_a_field() {
        assert!(eval_bool(r#"
            let square = new_rectangle(vec2(0, 0), 40, 40);
            let lines = square.hatch(|p| 2.0 + (p.x + 20.0) / 10.0, #{ angle: [|p| PI() / 2.0, 0.0] });
            let b = lines.bounds();
            lines.subpaths().len() > 10 && b.width <= 40.01 && b.height <= 40.01
        "#));
    }

    #[test]
    fn covering_and_keeping_bare() {
        assert!(eval_bool(r#"
            let ink = new_style(new_brush_style("black", "Ink Pen", #{ brush_size: 1.0 }), new_handwriting_style());
            let line = new_line(vec2(-50, 0), vec2(50, 0));
            let right = new_rectangle(vec2(30, 0), 60, 20);
            let kept = new_canvas().keep_bare(right, #{ reach: 0 }).add(line, ink);
            let covered = new_canvas().add(line, ink).add(new_path(), ink, #{ covers: right });
            let before = new_canvas().add(line, ink).keep_bare(right);
            kept.bounds().max.x < 2.0 && covered.bounds().max.x < 0.0 && before.bounds().max.x < 0.0
                && covered.bounds().min.x < -49.0
        "#));
    }

    #[test]
    fn copies_move_and_the_original_stays() {
        assert!(eval_bool(r#"
            let a = new_circle(vec2(0, 0), 5);
            let b = a.translated(vec2(10, 0)).scaled(vec2(2, 2)).rotated(vec2(0, 0), PI());
            let all = new_path().append([a, b]);
            (a.bounds().center - vec2(0, 0)).length() < 1e-3
                && (b.bounds().center - vec2(-20, 0)).length() < 1e-2
                && all.subpaths().len() == 2
        "#));
    }
}
