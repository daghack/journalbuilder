//! `iso::`, worlds of blocks seen from above at a corner and engraved:
//! what The Black Halls is built of.
//!
//! A world is whole cells: blocks from (x, y, z), w along x, d along y and
//! h up z. A view draws the point (x, y, z) at `at + ((x - y) cos 30°,
//! (x + y) sin 30° - z) * cell`, so the faces that show are the tops, the
//! faces toward +x (the right-hand ones) and toward +y (the left-hand
//! ones), and a step along x, y and z together lands where it started:
//! the page is cut into a lattice of triangles, each showing one face of
//! one block, the nearest of all drawn there (a block's `lift` draws it
//! nearer, for joins that can't be). `world.engrave(view)` hatches every
//! face in the tone its light leaves it (shafts of light falling through
//! holes, lamps), rules its edges and the masonry's joints in ink where
//! the stone's lit and cuts them bare where it's dark, as a wood engraver
//! does.

use parry2d::math::Vec2 as PVec;
use rand::rngs::StdRng;
use rhai::{Array, Dynamic, Engine, Map, Module, NativeCallContext, FLOAT, INT};
use std::cell::RefCell;
use std::collections::BTreeMap;
use std::rc::Rc;

use super::canvas::Bare;
use super::options::{apply_props, check_keys, Settings};
use super::random::SharedRng;
use super::tone::engrave_into;
use super::vec::Vec3;
use super::{Canvas, CanvasData, Path, Style, Vec2};
use super::RhaiResult;
use crate::journal::hatch::{hatch, FillRule, HatchOptions};
use crate::journal::path_ops::{boolean, BoolOp};
use crate::journal::paths::StrokePath;

const COS30: f64 = 0.8660254;
/// Far below anything: where nothing is.
const NOWHERE: i64 = -1_000_000;

// ---- views ----

/// How a world is seen: where (0, 0, 0) is drawn, and how long a cell's
/// edge is on the page.
#[derive(Clone, Debug)]
pub struct View {
    at: PVec,
    s: f64,
}

impl View {
    fn point(&self, x: f64, y: f64, z: f64) -> PVec {
        PVec::new((self.at.x as f64 + (x - y) * COS30 * self.s) as f32, (self.at.y as f64 + ((x + y) * 0.5 - z) * self.s) as f32)
    }
    fn of(&self, p: &Vec3) -> PVec {
        self.point(p.x, p.y, p.z)
    }
    /// The lattice point (m, n): m steps along x and n along y, both taken
    /// back down by however far up they've come.
    fn lattice(&self, m: i64, n: i64) -> PVec {
        self.point(m as f64, n as f64, 0.0)
    }
    /// The lattice triangle `side` of (m, n), as a closed path.
    fn triangle(&self, m: i64, n: i64, side: usize) -> StrokePath {
        let p0 = self.lattice(m, n);
        let s = self.s as f32;
        let (b, c) = if side == 0 {
            (p0 + PVec::new(0.0, s), p0 + PVec::new(-COS30 as f32 * s, 0.5 * s))
        } else {
            (p0 + PVec::new(COS30 as f32 * s, 0.5 * s), p0 + PVec::new(0.0, s))
        };
        StrokePath::new().move_to(p0.x, p0.y).line_to(b.x, b.y).line_to(c.x, c.y).close_path()
    }
}

fn vec3s(caller: &str, points: &Array) -> RhaiResult<Vec<Vec3>> {
    points.iter().map(|p| p.read_lock::<Vec3>().map(|p| p.clone())
        .ok_or_else(|| format!("{}: points should be vec3s, got {}", caller, p.type_name()).into())).collect()
}

fn polyline(points: &[PVec], closed: bool) -> StrokePath {
    let mut path = StrokePath::new();
    for (i, p) in points.iter().enumerate() {
        path = if i == 0 { path.move_to(p.x, p.y) } else { path.line_to(p.x, p.y) };
    }
    if closed { path.close_path() } else { path }
}

// ---- blocks ----

/// A block of whole cells, and how it's drawn.
#[derive(Clone, Debug)]
pub struct Block {
    x: i64,
    y: i64,
    z: i64,
    w: i64,
    d: i64,
    h: i64,
    mat: String,
    lift: i64,
    top: bool,
    xface: bool,
    yface: bool,
    dark: f64,
    shadow: bool,
    joints: bool,
    course: i64,
    stretch: i64,
    paving: i64,
    up: i64,
}

const BLOCK_PROPS: [&str; 18] = [
    "x", "y", "z", "w", "d", "h", "mat", "lift", "top", "xface", "yface", "dark", "shadow", "joints", "course", "stretch", "paving", "up",
];
const MATS: [&str; 3] = ["stone", "void", "sand"];

impl Block {
    fn new(x: i64, y: i64, z: i64, w: i64, d: i64, h: i64) -> Block {
        Block { x, y, z, w, d, h, mat: "stone".into(), lift: 0, top: true, xface: true, yface: true, dark: 0.0, shadow: true, joints: true, course: 2, stretch: 4, paving: 3, up: 2 }
    }
    fn overlaps(&self, o: &Block) -> bool {
        !(self.x + self.w <= o.x || self.x >= o.x + o.w || self.y + self.d <= o.y || self.y >= o.y + o.d || self.z + self.h <= o.z || self.z >= o.z + o.h)
    }
}

/// A whole number of cells, given as an int or a whole float.
fn whole(caller: &str, what: &str, v: &Dynamic) -> RhaiResult<i64> {
    if let Ok(i) = v.as_int() {
        return Ok(i);
    }
    match v.as_float() {
        Ok(f) if f.fract() == 0.0 && f.abs() < 1e9 => Ok(f as i64),
        _ => Err(format!("{}: {} should be a whole number of cells, got {}", caller, what, v).into()),
    }
}

fn set_block(b: &mut Block, key: &str, v: &Dynamic) -> RhaiResult<()> {
    let caller = "iso block";
    let positive = |n: i64| -> RhaiResult<i64> { if n > 0 { Ok(n) } else { Err(format!("{}: '{}' should be at least 1, got {}", caller, key, n).into()) } };
    // A block of no size is nothing, drawn as nothing.
    let size = |n: i64| -> RhaiResult<i64> { if n >= 0 { Ok(n) } else { Err(format!("{}: '{}' should be at least 0, got {}", caller, key, n).into()) } };
    let flag = || v.as_bool().map_err(|_| -> Box<rhai::EvalAltResult> { format!("{}: '{}' should be true or false, got {}", caller, key, v.type_name()).into() });
    match key {
        "x" => b.x = whole(caller, "'x'", v)?,
        "y" => b.y = whole(caller, "'y'", v)?,
        "z" => b.z = whole(caller, "'z'", v)?,
        "w" => b.w = size(whole(caller, "'w'", v)?)?,
        "d" => b.d = size(whole(caller, "'d'", v)?)?,
        "h" => b.h = size(whole(caller, "'h'", v)?)?,
        "lift" => b.lift = whole(caller, "'lift'", v)?,
        "course" => b.course = positive(whole(caller, "'course'", v)?)?,
        "stretch" => b.stretch = positive(whole(caller, "'stretch'", v)?)?,
        "paving" => {
            let n = whole(caller, "'paving'", v)?;
            if n < 0 {
                return Err(format!("{}: 'paving' should be at least 0 (0 for none), got {}", caller, n).into());
            }
            b.paving = n;
        }
        "up" => {
            let n = whole(caller, "'up'", v)?;
            if !(0..=2).contains(&n) {
                return Err(format!("{}: 'up' is its way up, 0 (x), 1 (y) or 2 (z), got {}", caller, n).into());
            }
            b.up = n;
        }
        "mat" => {
            let m = v.to_string();
            if !MATS.contains(&m.as_str()) {
                return Err(format!("{}: 'mat' should be one of {}, got '{}'", caller, MATS.join(", "), m).into());
            }
            b.mat = m;
        }
        "dark" => {
            let n = v.as_float().ok().or_else(|| v.as_int().ok().map(|i| i as f64))
                .ok_or_else(|| format!("{}: 'dark' should be a number, got {}", caller, v.type_name()))?;
            b.dark = n;
        }
        "top" => b.top = flag()?,
        "xface" => b.xface = flag()?,
        "yface" => b.yface = flag()?,
        "shadow" => b.shadow = flag()?,
        "joints" => b.joints = flag()?,
        _ => unreachable!("a block's property"),
    }
    Ok(())
}

fn get_block(b: &Block, key: &str) -> Dynamic {
    match key {
        "x" => b.x.into(),
        "y" => b.y.into(),
        "z" => b.z.into(),
        "w" => b.w.into(),
        "d" => b.d.into(),
        "h" => b.h.into(),
        "mat" => b.mat.clone().into(),
        "lift" => b.lift.into(),
        "top" => b.top.into(),
        "xface" => b.xface.into(),
        "yface" => b.yface.into(),
        "dark" => b.dark.into(),
        "shadow" => b.shadow.into(),
        "joints" => b.joints.into(),
        "course" => b.course.into(),
        "stretch" => b.stretch.into(),
        "paving" => b.paving.into(),
        "up" => b.up.into(),
        _ => Dynamic::UNIT,
    }
}

/// A block, or an array of them, as a list.
fn blocks(caller: &str, v: &Dynamic) -> RhaiResult<Vec<Block>> {
    if let Some(b) = v.read_lock::<Block>() {
        return Ok(vec![b.clone()]);
    }
    if let Some(list) = v.read_lock::<Array>() {
        return list.iter().map(|b| blocks(caller, b)).collect::<RhaiResult<Vec<_>>>().map(|l| l.concat());
    }
    Err(format!("{}: should be a block or an array of them, got {}", caller, v.type_name()).into())
}

/// `list` with `hole` cut out: each block it cuts into split into the
/// pieces of it left standing, each keeping the block's settings.
fn carve(list: Vec<Block>, hole: &Block) -> Vec<Block> {
    let mut out = Vec::with_capacity(list.len());
    let (hx1, hy1, hz1) = (hole.x + hole.w, hole.y + hole.d, hole.z + hole.h);
    for b in list {
        if !b.overlaps(hole) {
            out.push(b);
            continue;
        }
        let (bx1, by1, bz1) = (b.x + b.w, b.y + b.d, b.z + b.h);
        let (x0, x1) = (b.x.max(hole.x), bx1.min(hx1));
        let (y0, y1) = (b.y.max(hole.y), by1.min(hy1));
        let (z0, z1) = (b.z.max(hole.z), bz1.min(hz1));
        let piece = |x: i64, w: i64, y: i64, d: i64, z: i64, h: i64| Block { x, y, z, w, d, h, ..b.clone() };
        if b.x < x0 { out.push(piece(b.x, x0 - b.x, b.y, b.d, b.z, b.h)); }
        if x1 < bx1 { out.push(piece(x1, bx1 - x1, b.y, b.d, b.z, b.h)); }
        if b.y < y0 { out.push(piece(x0, x1 - x0, b.y, y0 - b.y, b.z, b.h)); }
        if y1 < by1 { out.push(piece(x0, x1 - x0, y1, by1 - y1, b.z, b.h)); }
        if b.z < z0 { out.push(piece(x0, x1 - x0, y0, y1 - y0, b.z, z0 - b.z)); }
        if z1 < bz1 { out.push(piece(x0, x1 - x0, y0, y1 - y0, z1, bz1 - z1)); }
    }
    out
}

fn to_array(list: Vec<Block>) -> Array {
    list.into_iter().map(Dynamic::from).collect()
}

// ---- lights ----

/// A shaft of light falling through a hole (kind 0 down z, 1 back along
/// x, 2 along y), or a lamp (kind 3), in the shaft's own frame: (a, b)
/// across it, `top` along it.
#[derive(Clone, Debug)]
pub struct Light {
    kind: u8,
    /// Where it's given: the top of a shaft's hole, a lamp's place.
    at: Vec3,
    a: f64,
    b: f64,
    top: f64,
    r: f64,
    power: f64,
    haze: f64,
    floor: f64,
    glow: f64,
    through: bool,
}

fn number(caller: &str, o: &Map, key: &str, default: f64) -> RhaiResult<f64> {
    match o.get(key) {
        None => Ok(default),
        Some(v) => v.as_float().ok().or_else(|| v.as_int().ok().map(|i| i as f64)).filter(|n| n.is_finite())
            .ok_or_else(|| format!("{}: '{}' should be a number, got {}", caller, key, v).into()),
    }
}

fn shaft(top: &Vec3, r: f64, o: &Map) -> RhaiResult<Light> {
    const CALLER: &str = "iso::shaft";
    check_keys(CALLER, o, &["power", "haze", "floor", "down", "glow", "through"])?;
    let kind = match o.get("down").map(|d| d.to_string()).as_deref() {
        None | Some("z") => 0,
        Some("x") => 1,
        Some("y") => 2,
        Some(other) => return Err(format!("{}: 'down' is the way it falls, \"z\", \"x\" or \"y\", got '{}'", CALLER, other).into()),
    };
    let (a, b, c) = match kind {
        1 => (top.y, top.z, top.x),
        2 => (top.z, top.x, top.y),
        _ => (top.x, top.y, top.z),
    };
    let through = match o.get("through") {
        None => false,
        Some(t) => t.as_bool().map_err(|_| format!("{}: 'through' should be true or false", CALLER))?,
    };
    if !(r > 0.0) {
        return Err(format!("{}: the radius should be positive, got {}", CALLER, r).into());
    }
    Ok(Light {
        kind,
        at: top.clone(),
        a,
        b,
        top: c,
        r,
        power: number(CALLER, o, "power", 1.0)?,
        haze: number(CALLER, o, "haze", 1.0)?,
        floor: number(CALLER, o, "floor", 0.0)?,
        glow: number(CALLER, o, "glow", 0.45)?,
        through,
    })
}

fn lamp(at: &Vec3, r: f64, o: &Map) -> RhaiResult<Light> {
    const CALLER: &str = "iso::lamp";
    check_keys(CALLER, o, &["power"])?;
    if !(r > 0.0) {
        return Err(format!("{}: the radius should be positive, got {}", CALLER, r).into());
    }
    Ok(Light { kind: 3, at: at.clone(), a: at.x, b: at.y, top: at.z, r, power: number(CALLER, o, "power", 1.0)?, haze: 0.0, floor: 0.0, glow: 0.0, through: false })
}

// ---- worlds ----

/// Which face of which block shows on each lattice triangle: two to each
/// (m, n), m from m0 and n from n0; and the highest top over every cell.
struct Depths {
    face: Vec<i8>,
    plane: Vec<i64>,
    owner: Vec<i64>,
    m0: i64,
    n0: i64,
    wm: i64,
    wn: i64,
    hmap: Vec<i64>,
    hx0: i64,
    hy0: i64,
    hw: i64,
    hd: i64,
}

impl Depths {
    fn build(boxes: &[Block]) -> Depths {
        let (mut m0, mut m1, mut n0, mut n1) = (i64::MAX, i64::MIN, i64::MAX, i64::MIN);
        let (mut hx0, mut hx1, mut hy0, mut hy1) = (i64::MAX, i64::MIN, i64::MAX, i64::MIN);
        for b in boxes {
            m0 = m0.min(b.x - b.z - b.h - 2);
            m1 = m1.max(b.x + b.w - b.z + 2);
            n0 = n0.min(b.y - b.z - b.h - 2);
            n1 = n1.max(b.y + b.d - b.z + 2);
            hx0 = hx0.min(b.x);
            hx1 = hx1.max(b.x + b.w);
            hy0 = hy0.min(b.y);
            hy1 = hy1.max(b.y + b.d);
        }
        if boxes.is_empty() {
            (m0, m1, n0, n1, hx0, hx1, hy0, hy1) = (0, 0, 0, 0, 0, 0, 0, 0);
        }
        let (wm, wn) = (m1 - m0 + 1, n1 - n0 + 1);
        let size = (wm * wn * 2) as usize;
        let (mut key, mut face, mut plane, mut owner) = (vec![NOWHERE; size], vec![-1i8; size], vec![0i64; size], vec![-1i64; size]);
        let (hw, hd) = (hx1 - hx0, hy1 - hy0);
        let mut hmap = vec![NOWHERE; (hw * hd).max(1) as usize];
        for (bi, b) in boxes.iter().enumerate() {
            let (x0, y0, z0) = (b.x, b.y, b.z);
            let (x1, y1, z1) = (x0 + b.w, y0 + b.d, z0 + b.h);
            if b.shadow {
                for i in x0..x1 {
                    for j in y0..y1 {
                        let h = ((i - hx0) * hd + (j - hy0)) as usize;
                        hmap[h] = hmap[h].max(z1);
                    }
                }
            }
            let mut put = |t: i64, kk: i64, f: i8, p: i64| {
                let t = t as usize;
                if kk >= key[t] {
                    key[t] = kk;
                    face[t] = f;
                    plane[t] = p;
                    owner[t] = bi as i64;
                }
            };
            if b.top {
                let k = z1 - 1;
                for i in x0..x1 {
                    for j in y0..y1 {
                        let kk = i + j + k + b.lift;
                        let t = ((i - k - 1 - m0) * wn + (j - k - 1 - n0)) * 2;
                        put(t, kk, 0, z1);
                        put(t + 1, kk, 0, z1);
                    }
                }
            }
            if b.xface {
                let i = x1 - 1;
                for j in y0..y1 {
                    for k in z0..z1 {
                        let kk = i + j + k + b.lift;
                        put(((i - k - m0) * wn + (j - k - 1 - n0)) * 2, kk, 1, x1);
                        put(((i - k - m0) * wn + (j - k - n0)) * 2 + 1, kk, 1, x1);
                    }
                }
            }
            if b.yface {
                let j = y1 - 1;
                for i in x0..x1 {
                    for k in z0..z1 {
                        let kk = i + j + k + b.lift;
                        put(((i - k - 1 - m0) * wn + (j - k - n0)) * 2 + 1, kk, 2, y1);
                        put(((i - k - m0) * wn + (j - k - n0)) * 2, kk, 2, y1);
                    }
                }
            }
        }
        Depths { face, plane, owner, m0, n0, wm, wn, hmap, hx0, hy0, hw, hd }
    }

    /// The triangle under the lattice point (mm, nn), if it's in the
    /// world's lattice.
    fn triangle_at(&self, mm: f64, nn: f64) -> Option<usize> {
        let (fm, fnn) = (mm.floor(), nn.floor());
        let (mi, ni) = (fm as i64 - self.m0, fnn as i64 - self.n0);
        if mi < 0 || ni < 0 || mi >= self.wm || ni >= self.wn {
            return None;
        }
        let side = if mm - fm >= nn - fnn { 1 } else { 0 };
        Some(((mi * self.wn + ni) * 2 + side) as usize)
    }

    /// Whether the point `p` shows: nothing of the world in front of it
    /// (within eps).
    fn shows(&self, p: &Vec3, eps: f64) -> bool {
        let (mm, nn) = (p.x - p.z, p.y - p.z);
        let Some(t) = self.triangle_at(mm, nn) else { return true };
        let f = self.face[t];
        if f < 0 {
            return true;
        }
        let pl = self.plane[t] as f64;
        let sd = match f {
            0 => mm + nn + 3.0 * pl,
            1 => 3.0 * pl + nn - 2.0 * mm,
            _ => mm + 3.0 * pl - 2.0 * nn,
        };
        sd <= p.x + p.y + p.z + eps
    }
}

/// Blocks, and their depths once they're needed.
#[derive(Clone)]
pub struct World {
    blocks: Vec<Block>,
    depths: Rc<RefCell<Option<Rc<Depths>>>>,
}

impl World {
    fn new() -> World {
        World { blocks: Vec::new(), depths: Rc::new(RefCell::new(None)) }
    }
    fn changed(&mut self) {
        // A copy of the world keeps its own.
        self.depths = Rc::new(RefCell::new(None));
    }
    fn depths(&self) -> Rc<Depths> {
        self.depths.borrow_mut().get_or_insert_with(|| Rc::new(Depths::build(&self.blocks))).clone()
    }
}

// ---- engraving ----

/// The ways a face of kind `f` is hatched: tops along y, right-hand faces
/// straight up, left-hand faces along x; then across, then a third way.
fn face_angles(f: usize) -> Vec<f32> {
    match f {
        0 => vec![2.6179939, 0.5235988, 1.5707963],
        1 => vec![1.5707963, 2.6179939, 0.5235988],
        2 => vec![0.5235988, 1.5707963, 2.6179939],
        _ => vec![0.0, 0.5235988, 2.6179939],
    }
}

fn ramp(t: f64, a: f64, b: f64) -> f64 {
    ((t - a) / (b - a)).clamp(0.0, 1.0)
}

/// A number from 0 up to 1 for thing k's n-th choice under seed, as
/// lib/chance's `of` picks it.
fn chance(seed: f64, k: f64, n: f64) -> f64 {
    let x = ((seed * 12.9898 + k * 78.233 + n * 37.719).sin() * 43758.5453).abs();
    x - x.floor()
}

/// A pen: `brush` in `ink`, `w` wide.
#[allow(clippy::too_many_arguments)]
fn pen(ink: &Dynamic, brush: &str, w: f64, lo: f64, hi: f64, profile: &str, wander: f64, jitter: f64, warp: f64, warp_length: f64) -> RhaiResult<Style> {
    let caller = "iso engrave";
    let mut s = Style::default_style();
    let f = |n: f64| Dynamic::from_float(n as FLOAT);
    s.set(caller, "brush", &brush.into())?;
    s.set(caller, "color", ink)?;
    s.set(caller, "brush_size", &f(w))?;
    s.set(caller, "min_pressure", &f(lo))?;
    s.set(caller, "max_pressure", &f(hi))?;
    s.set(caller, "pressure_profile", &profile.into())?;
    s.set(caller, "pressure_wander", &f(wander))?;
    s.set(caller, "color_jitter", &f(jitter))?;
    s.set(caller, "stroke_warp", &f(warp))?;
    s.set(caller, "stroke_warp_length", &f(warp_length))?;
    Ok(s)
}

const ENGRAVE_KEYS: [&str; 18] = [
    "lights", "ambient", "haze", "lit", "unlit", "gap", "ink", "edges", "joints", "levels", "gloom", "clip", "black", "joint_black", "section", "section_tone", "sand_ink", "cut",
];

fn floats(caller: &str, key: &str, v: &Dynamic, n: usize) -> RhaiResult<Vec<f64>> {
    let list = v.read_lock::<Array>().ok_or_else(|| format!("{}: '{}' should be an array of {} numbers", caller, key, n))?;
    let out: Vec<f64> = list.iter().filter_map(|x| x.as_float().ok().or_else(|| x.as_int().ok().map(|i| i as f64))).collect();
    if out.len() != n || list.len() != n {
        return Err(format!("{}: '{}' should be an array of {} numbers", caller, key, n).into());
    }
    Ok(out)
}

struct Engraving {
    lights: Vec<Light>,
    ambient: f64,
    haze_k: f64,
    lit: Vec<f64>,
    unlit: Vec<f64>,
    gap: f32,
    ink: Dynamic,
    sand_ink: Dynamic,
    edges: bool,
    joints: bool,
    levels: i64,
    gloom: Option<Vec<f64>>,
    clip: Vec<f64>,
    black: f64,
    joint_black: f64,
    section: Vec<(i8, i64)>,
    section_tone: f64,
    cut: f64,
}

fn engraving(o: &Map) -> RhaiResult<Engraving> {
    const CALLER: &str = "world.engrave";
    check_keys(CALLER, o, &ENGRAVE_KEYS)?;
    let flag = |key: &str| -> RhaiResult<bool> {
        match o.get(key) {
            None => Ok(true),
            Some(v) => v.as_bool().map_err(|_| format!("{}: '{}' should be true or false", CALLER, key).into()),
        }
    };
    let lights = match o.get("lights") {
        None => Vec::new(),
        Some(v) => v.read_lock::<Array>().ok_or_else(|| format!("{}: 'lights' should be an array of shafts and lamps", CALLER))?
            .iter().map(|l| l.read_lock::<Light>().map(|l| l.clone()).ok_or_else(|| format!("{}: 'lights' should hold shafts and lamps (iso::shaft, iso::lamp), got {}", CALLER, l.type_name()).into()))
            .collect::<RhaiResult<Vec<_>>>()?,
    };
    let section = match o.get("section") {
        None => Vec::new(),
        Some(v) => v.read_lock::<Array>().ok_or_else(|| format!("{}: 'section' should be an array of [face, place] pairs", CALLER))?
            .iter().map(|pair| {
                let p = floats(CALLER, "section", pair, 2)?;
                Ok((p[0] as i8, p[1] as i64))
            }).collect::<RhaiResult<Vec<_>>>()?,
    };
    let levels = number(CALLER, o, "levels", 16.0)?;
    if levels < 2.0 || levels.fract() != 0.0 {
        return Err(format!("{}: 'levels' should be a whole number of at least 2, got {}", CALLER, levels).into());
    }
    let gap = number(CALLER, o, "gap", 3.2)?;
    if gap <= 0.0 {
        return Err(format!("{}: 'gap' should be positive, got {}", CALLER, gap).into());
    }
    Ok(Engraving {
        lights,
        ambient: number(CALLER, o, "ambient", 0.0)?,
        haze_k: number(CALLER, o, "haze", 0.85)?,
        lit: o.get("lit").map_or(Ok(vec![0.03, 0.2, 0.4]), |v| floats(CALLER, "lit", v, 3))?,
        unlit: o.get("unlit").map_or(Ok(vec![0.58, 0.72, 0.86]), |v| floats(CALLER, "unlit", v, 3))?,
        gap: gap as f32,
        ink: o.get("ink").cloned().unwrap_or_else(|| "#17120d".into()),
        sand_ink: o.get("sand_ink").cloned().unwrap_or_else(|| "#3b2c1c".into()),
        edges: flag("edges")?,
        joints: flag("joints")?,
        levels: levels as i64,
        gloom: o.get("gloom").map(|v| floats(CALLER, "gloom", v, 5)).transpose()?,
        clip: o.get("clip").map_or(Ok(vec![-1e9, -1e9, 1e9, 1e9]), |v| floats(CALLER, "clip", v, 4))?,
        black: number(CALLER, o, "black", 2.0)?,
        joint_black: number(CALLER, o, "joint_black", 2.0)?,
        section,
        section_tone: number(CALLER, o, "section_tone", 0.12)?,
        cut: number(CALLER, o, "cut", 0.6)?,
    })
}

/// Whether the lattice point (m, n) is within the clip, give or take a
/// cell.
fn in_clip(v: &View, e: &Engraving, m: i64, n: i64) -> bool {
    let q = v.lattice(m, n);
    let (qx, qy, s) = (q.x as f64, q.y as f64, v.s);
    !(qx < e.clip[0] - s || qx > e.clip[2] + s || qy < e.clip[1] - s || qy > e.clip[3] + s)
}

/// Unit edges of the lattice, coded (way, line, place along it), joined end
/// to end into lines.
fn runs(v: &View, mut codes: Vec<i64>) -> StrokePath {
    let mut out = StrokePath::new();
    if codes.is_empty() {
        return out;
    }
    codes.sort_unstable();
    const K: i64 = 8192;
    let (mut start, mut prev) = (codes[0], codes[0]);
    codes.push(-1);
    for &c in &codes[1..] {
        if c == prev + 1 {
            prev = c;
            continue;
        }
        let p0 = start % K - 4096;
        let p1 = prev % K - 4096 + 1;
        let line = (start / K) % K - 4096;
        let (a, b) = match start / (K * K) {
            0 => (v.lattice(p0, p0 - line), v.lattice(p1, p1 - line)),
            1 => (v.lattice(p0, line), v.lattice(p1, line)),
            _ => (v.lattice(line, p0), v.lattice(line, p1)),
        };
        out.append(StrokePath::new().move_to(a.x, a.y).line_to(b.x, b.y));
        start = c;
        prev = c;
    }
    out
}

fn code(family: i64, line: i64, place: i64) -> i64 {
    (family * 8192 + (line + 4096)) * 8192 + (place + 4096)
}

/// The neighbour of the left triangle of (mi, ni) across edge e (its
/// upright edge, its edge along x, its edge along y), and the edge's code
/// and middle.
fn neighbour(z: &Depths, mi: i64, ni: i64, e: usize) -> Option<(usize, i64, f64, f64)> {
    let ta = (mi * z.wn + ni) * 2;
    let (m, n) = (mi + z.m0, ni + z.n0);
    match e {
        0 => Some(((ta + 1) as usize, code(0, m - n, m), m as f64 + 0.5, n as f64 + 0.5)),
        1 if ni + 1 < z.wn => Some((((mi * z.wn + ni + 1) * 2 + 1) as usize, code(1, n + 1, m), m as f64 + 0.5, n as f64 + 1.0)),
        2 if mi >= 1 => Some(((((mi - 1) * z.wn + ni) * 2 + 1) as usize, code(2, m, n), m as f64, n as f64 + 0.5)),
        _ => None,
    }
}

struct Edges {
    out: StrokePath,
    crease: StrokePath,
    out_white: StrokePath,
    crease_white: StrokePath,
}

fn edge_lines(v: &View, z: &Depths, blocks: &[Block], tones: &[f64], e: &Engraving) -> Edges {
    let (mut outs, mut creases, mut outs_w, mut creases_w) = (Vec::new(), Vec::new(), Vec::new(), Vec::new());
    let void = |t: usize| blocks[z.owner[t] as usize].mat == "void";
    for mi in 0..z.wm {
        for ni in 0..z.wn {
            if !in_clip(v, e, mi + z.m0, ni + z.n0) {
                continue;
            }
            let ta = ((mi * z.wn + ni) * 2) as usize;
            for edge in 0..3 {
                let Some((tb, code, em, en)) = neighbour(z, mi, ni, edge) else { continue };
                let (fa, fb) = (z.face[ta], z.face[tb]);
                if fa < 0 && fb < 0 {
                    continue;
                }
                if fa < 0 || fb < 0 {
                    if !void(if fa < 0 { tb } else { ta }) {
                        outs.push(code);
                    }
                    continue;
                }
                if void(ta) && void(tb) {
                    continue;
                }
                let (pa, pb) = (z.plane[ta], z.plane[tb]);
                if fa == fb && pa == pb {
                    continue;
                }
                let depth = |f: i8, p: i64| {
                    let p = p as f64;
                    match f {
                        0 => em + en + 3.0 * p,
                        1 => 3.0 * p + en - 2.0 * em,
                        _ => em + 3.0 * p - 2.0 * en,
                    }
                };
                let least = tones[ta].min(tones[tb]);
                let white = least > e.cut;
                if least > e.black {
                    continue;
                }
                let crease = (depth(fa, pa) - depth(fb, pb)).abs() < 0.01;
                match (crease, white) {
                    (true, true) => creases_w.push(code),
                    (true, false) => creases.push(code),
                    (false, true) => outs_w.push(code),
                    (false, false) => outs.push(code),
                }
            }
        }
    }
    Edges { out: runs(v, outs), crease: runs(v, creases), out_white: runs(v, outs_w), crease_white: runs(v, creases_w) }
}

fn md(a: i64, b: i64) -> i64 {
    a.rem_euclid(b)
}

/// The masonry's joints, each block's by its own way up: courses on the
/// faces it stands beside, staggered; paving on the faces it stands on.
fn joint_lines(v: &View, z: &Depths, blocks: &[Block], tones: &[f64], e: &Engraving) -> (StrokePath, StrokePath) {
    let (mut js, mut jw) = (Vec::new(), Vec::new());
    for mi in 0..z.wm {
        for ni in 0..z.wn {
            if !in_clip(v, e, mi + z.m0, ni + z.n0) {
                continue;
            }
            let ta = ((mi * z.wn + ni) * 2) as usize;
            let fa = z.face[ta];
            if fa < 0 {
                continue;
            }
            let (m, n) = (mi + z.m0, ni + z.n0);
            for edge in 0..3usize {
                // The edge that runs inside a cell's face isn't a joint.
                if fa as usize == edge {
                    continue;
                }
                let Some((tb, _, _, _)) = neighbour(z, mi, ni, edge) else { continue };
                if z.face[tb] != fa || z.plane[tb] != z.plane[ta] {
                    continue;
                }
                let b = &blocks[z.owner[ta] as usize];
                if b.mat != "stone" || !b.joints {
                    continue;
                }
                let p = z.plane[ta];
                // The line the edge lies on: axis kk held at c, running
                // along another from a0.
                let (kk, c, a0, code) = match (fa, edge) {
                    (0, 1) => (1, n + 1 + p, m + p, code(1, n + 1, m)),
                    (0, _) => (0, m + p, n + p, code(2, m, n)),
                    (1, 2) => (2, p - m, n + p - m, code(2, m, n)),
                    (1, _) => (1, n + p - m, p - m - 1, code(0, m - n, m)),
                    (_, 1) => (2, p - n - 1, m + p - n - 1, code(1, n + 1, m)),
                    _ => (0, m + p - n, p - n - 1, code(0, m - n, m)),
                };
                let normal = match fa { 0 => 2, 1 => 0, _ => 1 };
                let draw = if normal == b.up {
                    let pv = b.paving;
                    if pv <= 0 {
                        continue;
                    }
                    if kk == (normal + 2) % 3 {
                        md(c, pv) == 0
                    } else {
                        let row = (a0 as f64 / pv as f64).floor() as i64;
                        md(c + row * (pv / 2 + pv % 2), pv) == 0
                    }
                } else if kk == b.up {
                    md(c, b.course) == 0
                } else {
                    let course = (a0 as f64 / b.course as f64).floor() as i64;
                    md(c + course * (b.stretch / 2), b.stretch) == 0
                };
                let least = tones[ta].min(tones[tb]);
                if draw && least <= e.joint_black {
                    if least > e.cut { jw.push(code) } else { js.push(code) }
                }
            }
        }
    }
    (runs(v, js), runs(v, jw))
}

/// Every line of `lines` as a strip `w` wide, to cut bare.
fn strips(lines: &StrokePath, w: f32) -> StrokePath {
    let mut out = StrokePath::new();
    for (points, _) in lines.flattened(0.1) {
        let (Some(&a), Some(&b)) = (points.first(), points.last()) else { continue };
        let d = b - a;
        let len = d.length();
        if len < 0.01 {
            continue;
        }
        let u = d / len;
        let normal = PVec::new(-u.y, u.x) * (w / 2.0);
        let (a2, b2) = (a - u * (w * 0.3), b + u * (w * 0.3));
        out.append(polyline(&[a2 + normal, b2 + normal, b2 - normal, a2 - normal], true));
    }
    out
}

fn merged(p: StrokePath) -> StrokePath {
    if p.commands().is_empty() { p } else { boolean(&p, &StrokePath::new(), BoolOp::Union, FillRule::NonZero) }
}

fn path(p: StrokePath) -> Dynamic {
    Dynamic::from(Path::new(p))
}

fn engrave(world: &World, v: &View, o: &Map, rng: &SharedRng) -> RhaiResult<Map> {
    let e = engraving(o)?;
    let z = world.depths();
    let blocks = &world.blocks;
    let nl = e.lights.len();
    let s = v.s;
    let levels = e.levels;
    let mut groups: BTreeMap<(usize, i64), StrokePath> = BTreeMap::new();
    let (mut sand, mut grains, mut dark) = (StrokePath::new(), StrokePath::new(), StrokePath::new());
    let mut tones = vec![-1.0f64; z.face.len()];
    let (mut lit_s, mut lit_f, mut beam_s, mut beam_f) = (vec![StrokePath::new(); nl], vec![StrokePath::new(); nl], vec![StrokePath::new(); nl], vec![StrokePath::new(); nl]);
    let (mut cl, mut hz) = (vec![0.0f64; nl], vec![0.0f64; nl]);
    for mi in 0..z.wm {
        for ni in 0..z.wn {
            let (m, n) = (mi + z.m0, ni + z.n0);
            let q = v.lattice(m, n);
            let (qx, qy) = (q.x as f64, q.y as f64);
            if qx < e.clip[0] - s || qx > e.clip[2] + s || qy < e.clip[1] - s || qy > e.clip[3] + s {
                continue;
            }
            for side in 0..2usize {
                let t = ((mi * z.wn + ni) * 2) as usize + side;
                let f = z.face[t];
                if f < 0 {
                    continue;
                }
                let (cm, cn) = if side == 0 { (m as f64 + 0.3333, n as f64 + 0.6667) } else { (m as f64 + 0.6667, n as f64 + 0.3333) };
                let pl = z.plane[t] as f64;
                let (x, y, zz, cx, cy) = match f {
                    0 => {
                        let (x, y) = (cm + pl, cn + pl);
                        (x, y, pl, x.floor() as i64, y.floor() as i64)
                    }
                    1 => {
                        let zz = pl - cm;
                        let y = cn + zz;
                        (pl, y, zz, z.plane[t], y.floor() as i64)
                    }
                    _ => {
                        let zz = pl - cn;
                        let x = cm + zz;
                        (x, pl, zz, x.floor() as i64, z.plane[t])
                    }
                };
                // What's over the cell the face looks up into.
                let over = if cx >= z.hx0 && cx < z.hx0 + z.hw && cy >= z.hy0 && cy < z.hy0 + z.hd {
                    z.hmap[((cx - z.hx0) * z.hd + (cy - z.hy0)) as usize]
                } else {
                    NOWHERE
                };
                let open = zz >= over as f64 - 0.01;
                let mut lit = e.ambient;
                let mut haze = 0.0;
                for (li, l) in e.lights.iter().enumerate() {
                    let (l0, h0) = (lit, haze);
                    if l.kind == 3 {
                        let (dx, dy, dz) = (l.a - x, l.b - y, l.top - zz);
                        let d = (dx * dx + dy * dy + dz * dz).sqrt();
                        let nd = match f { 0 => dz, 1 => dx, _ => dy };
                        if nd > 0.0 && d < l.r {
                            lit += l.power * (0.3 + 0.7 * nd / d) * (1.0 - d / l.r);
                        }
                        cl[li] = lit - l0;
                        hz[li] = 0.0;
                        continue;
                    }
                    // The face's place in the shaft's frame.
                    let (pa, pb, pc) = match l.kind { 1 => (y, zz, x), 2 => (zz, x, y), _ => (x, y, zz) };
                    let (dx, dy) = (pa - l.a, pb - l.b);
                    if (l.kind != 0 || open || l.through) && pc <= l.top && pc >= l.floor - 0.01 {
                        let d = (dx * dx + dy * dy).sqrt();
                        if d < l.r * 1.25 {
                            let k = if d <= l.r * 0.75 { 1.0 } else { 1.0 - (d - l.r * 0.75) / (l.r * 0.5) };
                            lit += l.power * k * if f as u8 == l.kind { 1.0 } else { 0.7 };
                        }
                    }
                    // The glow off what the shaft lights, on what's near it.
                    let gd = (dx * dx + dy * dy + (pc - l.floor) * (pc - l.floor)).sqrt();
                    let gr = l.r * 3.5;
                    if gd < gr {
                        lit += l.power * l.glow * (1.0 - gd / gr) * (1.0 - gd / gr);
                    }
                    // The beam between this face and the eye.
                    let dm = (dx - dy) * (dx - dy) / 2.0;
                    let r2 = l.r * l.r;
                    if dm < r2 {
                        let tc = -(dx + dy) / 2.0;
                        let hc = ((r2 - dm) / 2.0).sqrt();
                        let t_in = (tc - hc).max(0.0).max(l.floor - pc);
                        let t_out = (tc + hc).min(l.top - pc);
                        if t_out > t_in {
                            haze += l.haze * (t_out - t_in) * 1.732 / (l.r * 2.0);
                        }
                    }
                    cl[li] = lit - l0;
                    hz[li] = haze - h0;
                }
                lit = lit.min(1.0);
                let fu = f as usize;
                let mut tone = e.unlit[fu] + (e.lit[fu] - e.unlit[fu]) * lit;
                if e.section.iter().any(|&(sf, sp)| sf == f && sp == z.plane[t]) {
                    tone = e.section_tone;
                    lit = 1.0;
                }
                let b = &blocks[z.owner[t] as usize];
                tone = (tone + b.dark).min(1.0);
                if b.mat == "void" {
                    tone = 1.0;
                }
                if let Some(g) = &e.gloom {
                    let gx = v.at.x as f64 + (cm - cn) * COS30 * s - g[0];
                    let gy = v.at.y as f64 + (cm + cn) * 0.5 * s - g[1];
                    tone += (1.0 - tone) * g[4] * ramp((gx * gx + gy * gy).sqrt(), g[2], g[3]) * (1.0 - 0.85 * lit);
                }
                if haze > 0.0 {
                    tone *= 1.0 - e.haze_k * haze.min(1.0);
                }
                tones[t] = tone;
                let tri = v.triangle(m, n, side);
                if b.mat != "void" {
                    for li in 0..nl {
                        if cl[li] > 0.55 { lit_s[li].append(tri.clone()) } else if cl[li] > 0.2 { lit_f[li].append(tri.clone()) }
                        if hz[li] > 0.45 { beam_s[li].append(tri.clone()) } else if hz[li] > 0.1 { beam_f[li].append(tri.clone()) }
                    }
                }
                if tone > 0.86 {
                    dark.append(tri.clone());
                }
                if b.mat == "sand" {
                    sand.append(tri.clone());
                    // Grains, more of them where it's darker.
                    let count = (s * s * (0.05 + 0.16 * tone) * (1.0 - ramp(tone, 0.62, 0.8))) as i64;
                    let p0 = v.lattice(m, n);
                    let sf = s as f32;
                    for k in 0..count {
                        let (mut r1, mut r2) = (chance(t as f64, k as f64, 71.0) as f32, chance(t as f64, k as f64, 72.0) as f32);
                        if r1 + r2 > 1.0 {
                            (r1, r2) = (1.0 - r1, 1.0 - r2);
                        }
                        let q = if side == 0 {
                            p0 + PVec::new(0.0, sf) * r1 + PVec::new(-COS30 as f32 * sf, 0.5 * sf) * r2
                        } else {
                            p0 + PVec::new(COS30 as f32 * sf, 0.5 * sf) * r1 + PVec::new(0.0, sf) * r2
                        };
                        grains.append(StrokePath::circle(q, 0.35 + 0.35 * chance(t as f64, k as f64, 73.0) as f32));
                    }
                    let lv = (tone * (0.62 + 0.38 * ramp(tone, 0.55, 0.95)) * levels as f64 + 0.5).floor() as i64;
                    groups.entry((3, lv)).or_default().append(tri);
                    continue;
                }
                let lv = (tone * levels as f64 + 0.5).floor() as i64;
                groups.entry((fu, lv)).or_default().append(tri);
            }
        }
    }
    let (mut hc, mut r): (CanvasData, StdRng) = CanvasData::for_call(rng);
    for ((f, lv), tris) in groups {
        let region = merged(tris);
        let t = lv as f64 / levels as f64;
        let ink = if f == 3 && t <= 0.78 { &e.sand_ink } else { &e.ink };
        if t >= 0.92 {
            // A mass of dark: rough lines crossed close, as a fill pen
            // draws them, ragged at the edge.
            let gap = e.gap * 0.8;
            let mut o = HatchOptions::new(gap, 0.6);
            o.angles.push(0.6 + std::f32::consts::FRAC_PI_2);
            o.roughness = gap * 0.4;
            let lines = hatch(&region, &o, &mut r);
            hc.add_path(lines, &pen(ink, "Rough Ink", gap as f64 / 3.2, 0.75, 0.95, "constant", 0.0, 0.05, 0.0, 70.0)?, &mut r);
            continue;
        }
        let style = pen(ink, "Ink Pen", 2.0, 0.8, 0.9, "constant", 0.08, 0.03, 0.35, 70.0)?;
        engrave_into(&mut hc, &mut r, &region, t as f32, face_angles(f), e.gap, &style)?;
    }
    if !grains.commands().is_empty() {
        hc.add_path(grains, &pen(&"#8c6531".into(), "Ink Pen", 0.5, 0.7, 0.9, "constant", 0.0, 0.05, 0.0, 50.0)?, &mut r);
    }
    let mut lines: Vec<(StrokePath, Style)> = Vec::new();
    let mut cut = StrokePath::new();
    if e.joints {
        let (black, white) = joint_lines(v, &z, blocks, &tones, &e);
        lines.push((black, pen(&e.ink, "Ink Pen", 0.32, 0.5, 0.8, "taper", 0.2, 0.03, 0.16, 40.0)?));
        cut.append(strips(&white, 1.1));
    }
    if e.edges {
        let edges = edge_lines(v, &z, blocks, &tones, &e);
        lines.push((edges.crease, pen(&e.ink, "Rough Ink", 0.55, 0.5, 0.85, "taper", 0.12, 0.03, 0.22, 80.0)?));
        lines.push((edges.out, pen(&e.ink, "Rough Ink", 0.95, 0.5, 0.85, "taper", 0.12, 0.03, 0.38, 80.0)?));
        cut.append(strips(&edges.crease_white, 1.3));
        cut.append(strips(&edges.out_white, 1.8));
    }
    // The hatching cut where the lines in the dark are, then the lines
    // over it.
    if !cut.commands().is_empty() {
        hc.keep_bare(Bare::new(cut, FillRule::NonZero, Some(0.15)));
        hc.bare.clear();
    }
    for (path, style) in lines {
        if !path.commands().is_empty() {
            hc.add_path(path, &style, &mut r);
        }
    }
    let canvas = hc;
    let pair = |strong: StrokePath, faint: StrokePath| Dynamic::from_array(vec![path(merged(strong)), path(merged(faint))]);
    let mut out = Map::new();
    out.insert("canvas".into(), Dynamic::from(Canvas::new(canvas)));
    out.insert("sand".into(), path(merged(sand)));
    out.insert("dark".into(), path(merged(dark)));
    out.insert("lit".into(), Dynamic::from_array(lit_s.into_iter().zip(lit_f).map(|(a, b)| pair(a, b)).collect()));
    out.insert("beam".into(), Dynamic::from_array(beam_s.into_iter().zip(beam_f).map(|(a, b)| pair(a, b)).collect()));
    Ok(out)
}

// ---- seeing past the stone ----

fn eps(caller: &str, o: &Map, default: f64) -> RhaiResult<f64> {
    check_keys(caller, o, &["eps"])?;
    number(caller, o, "eps", default)
}

/// The parts of `strokes` (arrays of vec3s, points close together) that
/// show, drawn: a path of the runs left.
fn visible(world: &World, v: &View, strokes: &Array, o: &Map) -> RhaiResult<StrokePath> {
    const CALLER: &str = "world.visible";
    let eps = eps(CALLER, o, 0.05)?;
    let z = world.depths();
    let mut out = StrokePath::new();
    for stroke in strokes {
        let points = stroke.read_lock::<Array>().ok_or_else(|| format!("{}: strokes should be arrays of vec3s, got {}", CALLER, stroke.type_name()))?;
        let mut run: Vec<PVec> = Vec::new();
        for p in vec3s(CALLER, &points)? {
            if z.shows(&p, eps) {
                run.push(v.of(&p));
            } else {
                if run.len() >= 2 {
                    out.append(polyline(&run, false));
                }
                run.clear();
            }
        }
        if run.len() >= 2 {
            out.append(polyline(&run, false));
        }
    }
    Ok(out)
}

/// The triangles over the parts of the plane `pl` from (u0, v0) to
/// (u1, v1) where its own faces show, merged.
fn showing(world: &World, v: &View, pl: &Map, u0: f64, v0: f64, u1: f64, v1: f64) -> RhaiResult<StrokePath> {
    const CALLER: &str = "world.showing";
    let num = |key: &str| -> RhaiResult<i64> {
        pl.get(key).ok_or_else(|| format!("{}: the plane should be #{{ f, p }}: its faces' kind (0 tops, 1 right-hand, 2 left-hand) and where along their axis", CALLER).into())
            .and_then(|v| whole(CALLER, &format!("the plane's '{}'", key), v))
    };
    let (f, p) = (num("f")?, num("p")?);
    let on = |u: f64, w: f64| -> (f64, f64, f64) {
        let p = p as f64;
        match f { 0 => (u, w, p), 1 => (p, u, w), _ => (u, p, w) }
    };
    let z = world.depths();
    let (mut lo_m, mut hi_m, mut lo_n, mut hi_n) = (i64::MAX, i64::MIN, i64::MAX, i64::MIN);
    for (x, y, zz) in [on(u0, v0), on(u1, v0), on(u0, v1), on(u1, v1)] {
        lo_m = lo_m.min((x - zz).floor() as i64 - 1);
        hi_m = hi_m.max((x - zz).floor() as i64 + 1);
        lo_n = lo_n.min((y - zz).floor() as i64 - 1);
        hi_n = hi_n.max((y - zz).floor() as i64 + 1);
    }
    let mut out = StrokePath::new();
    for m in lo_m..=hi_m {
        for n in lo_n..=hi_n {
            let (mi, ni) = (m - z.m0, n - z.n0);
            if mi < 0 || ni < 0 || mi >= z.wm || ni >= z.wn {
                continue;
            }
            for side in 0..2 {
                let t = ((mi * z.wn + ni) * 2 + side as i64) as usize;
                if z.face[t] as i64 == f && z.plane[t] == p {
                    out.append(v.triangle(m, n, side));
                }
            }
        }
    }
    Ok(merged(out))
}

/// The triangles over the points of `points` that don't show, merged:
/// where something stands in front of them.
fn hiding(world: &World, v: &View, points: &Array, o: &Map) -> RhaiResult<StrokePath> {
    const CALLER: &str = "world.hiding";
    let eps = eps(CALLER, o, 0.05)?;
    let z = world.depths();
    let mut seen = std::collections::BTreeSet::new();
    let mut out = StrokePath::new();
    for p in vec3s(CALLER, points)? {
        if z.shows(&p, eps) {
            continue;
        }
        let (mm, nn) = (p.x - p.z, p.y - p.z);
        let (m, n) = (mm.floor() as i64, nn.floor() as i64);
        let side = if mm - m as f64 >= nn - n as f64 { 1 } else { 0 };
        if seen.insert((m, n, side)) {
            out.append(v.triangle(m, n, side));
        }
    }
    Ok(merged(out))
}

/// A flat canvas laid on a plane of the world: its x taken along `along`
/// and its y down `up` from `origin`, a cell to every `cell` page units,
/// so what's written along x from (0, 0) is written on the plane from
/// `origin`. In place; gives the canvas.
fn lay_on(v: &View, mut canvas: Canvas, origin: &Vec3, along: &Vec3, up: &Vec3) -> RhaiResult<Canvas> {
    let s = v.s;
    let at = |p: PVec| -> RhaiResult<PVec> {
        let (a, b) = (p.x as f64 / s, p.y as f64 / s);
        Ok(v.point(origin.x + along.x * a - up.x * b, origin.y + along.y * a - up.y * b, origin.z + along.z * a - up.z * b))
    };
    super::path_tools::warp_canvas_by(&mut canvas, 2.0, at)
}

// ---- registering ----

pub(super) fn register(engine: &mut Engine, rng: SharedRng) {
    let mut m = Module::new();
    m.set_native_fn("view", |at: Vec2, cell: Dynamic| -> RhaiResult<View> {
        let s = cell.as_float().ok().or_else(|| cell.as_int().ok().map(|i| i as f64)).filter(|s| *s > 0.0 && s.is_finite())
            .ok_or_else(|| format!("iso::view: the cell should be a positive number, its edge's length on the page, got {}", cell))?;
        Ok(View { at: PVec::new(at.x as f32, at.y as f32), s })
    });
    let block = |ctx: &NativeCallContext, x: &Dynamic, y: &Dynamic, z: &Dynamic, w: &Dynamic, d: &Dynamic, h: &Dynamic, o: Map| -> RhaiResult<Block> {
        let mut b = Block::new(0, 0, 0, 1, 1, 1);
        for (key, v) in [("x", x), ("y", y), ("z", z), ("w", w), ("d", d), ("h", h)] {
            set_block(&mut b, key, v)?;
        }
        apply_props(ctx, "iso::block", b, o, &BLOCK_PROPS)
    };
    m.set_native_fn("block", move |ctx: NativeCallContext, x: Dynamic, y: Dynamic, z: Dynamic, w: Dynamic, d: Dynamic, h: Dynamic| block(&ctx, &x, &y, &z, &w, &d, &h, Map::new()));
    m.set_native_fn("block", move |ctx: NativeCallContext, x: Dynamic, y: Dynamic, z: Dynamic, w: Dynamic, d: Dynamic, h: Dynamic, o: Map| block(&ctx, &x, &y, &z, &w, &d, &h, o));
    m.set_native_fn("carve", |list: Dynamic, holes: Dynamic| -> RhaiResult<Array> {
        let mut out = blocks("iso::carve", &list)?;
        for hole in blocks("iso::carve", &holes)? {
            out = carve(out, &hole);
        }
        Ok(to_array(out))
    });
    m.set_native_fn("shaft", |top: Vec3, r: Dynamic| shaft(&top, r.as_float().or_else(|_| r.as_int().map(|i| i as f64)).unwrap_or(f64::NAN), &Map::new()));
    m.set_native_fn("shaft", |top: Vec3, r: Dynamic, o: Map| shaft(&top, r.as_float().or_else(|_| r.as_int().map(|i| i as f64)).unwrap_or(f64::NAN), &o));
    m.set_native_fn("lamp", |at: Vec3, r: Dynamic| lamp(&at, r.as_float().or_else(|_| r.as_int().map(|i| i as f64)).unwrap_or(f64::NAN), &Map::new()));
    m.set_native_fn("lamp", |at: Vec3, r: Dynamic, o: Map| lamp(&at, r.as_float().or_else(|_| r.as_int().map(|i| i as f64)).unwrap_or(f64::NAN), &o));
    engine.register_static_module("iso", m.into());

    engine.register_type_with_name::<View>("IsoView")
        .register_get("at", |v: &mut View| Vec2::new(v.at.x as f64, v.at.y as f64))
        .register_get("cell", |v: &mut View| v.s)
        .register_fn("point", |v: &mut View, p: Vec3| { let q = v.of(&p); Vec2::new(q.x as f64, q.y as f64) })
        .register_fn("shape", |v: &mut View, points: Array| -> RhaiResult<Path> {
            Ok(Path::new(polyline(&vec3s("view.shape", &points)?.iter().map(|p| v.of(p)).collect::<Vec<_>>(), true)))
        })
        .register_fn("curve", |v: &mut View, points: Array| -> RhaiResult<Path> {
            Ok(Path::new(polyline(&vec3s("view.curve", &points)?.iter().map(|p| v.of(p)).collect::<Vec<_>>(), false)))
        })
        .register_fn("lay_on", |v: &mut View, canvas: Canvas, origin: Vec3, along: Vec3, up: Vec3| lay_on(v, canvas, &origin, &along, &up));

    engine.register_type_with_name::<Block>("IsoBlock")
        .register_fn("changed", |ctx: NativeCallContext, b: &mut Block, o: Map| apply_props(&ctx, "block.changed", b.clone(), o, &BLOCK_PROPS))
        .register_fn("to_string", |b: &mut Block| format!("iso::block({}, {}, {}, {}, {}, {})", b.x, b.y, b.z, b.w, b.d, b.h))
        .register_fn("to_debug", |b: &mut Block| format!("{:?}", b));
    for key in BLOCK_PROPS {
        engine.register_get(key, move |b: &mut Block| get_block(b, key));
        engine.register_set(key, move |b: &mut Block, v: Dynamic| set_block(b, key, &v));
    }

    engine.register_type_with_name::<Light>("IsoLight")
        .register_get("kind", |l: &mut Light| if l.kind == 3 { "lamp" } else { "shaft" }.to_string())
        .register_get("at", |l: &mut Light| l.at.clone())
        .register_get("r", |l: &mut Light| l.r)
        .register_get("down", |l: &mut Light| match l.kind { 0 => "z", 1 => "x", 2 => "y", _ => "" }.to_string())
        .register_get("floor", |l: &mut Light| l.floor)
        .register_get("power", |l: &mut Light| l.power)
        .register_get("haze", |l: &mut Light| l.haze)
        .register_get("glow", |l: &mut Light| l.glow)
        .register_get("through", |l: &mut Light| l.through);

    engine.register_type_with_name::<World>("IsoWorld")
        .register_fn("new_iso_world", World::new)
        .register_fn("add", |w: &mut World, b: Dynamic| -> RhaiResult<World> {
            w.blocks.extend(blocks("world.add", &b)?);
            w.changed();
            Ok(w.clone())
        })
        .register_fn("carve", |w: &mut World, holes: Dynamic| -> RhaiResult<World> {
            for hole in blocks("world.carve", &holes)? {
                w.blocks = carve(std::mem::take(&mut w.blocks), &hole);
            }
            w.changed();
            Ok(w.clone())
        })
        .register_get("blocks", |w: &mut World| to_array(w.blocks.clone()))
        .register_fn("visible", |w: &mut World, v: View, strokes: Array| visible(w, &v, &strokes, &Map::new()).map(Path::new))
        .register_fn("visible", |w: &mut World, v: View, strokes: Array, o: Map| visible(w, &v, &strokes, &o).map(Path::new))
        .register_fn("visible_points", |w: &mut World, v: View, points: Array| -> RhaiResult<Array> {
            let z = w.depths();
            Ok(vec3s("world.visible_points", &points)?.iter().filter(|p| z.shows(p, 0.05)).map(|p| { let q = v.of(p); Dynamic::from(Vec2::new(q.x as f64, q.y as f64)) }).collect())
        })
        .register_fn("visible_points", |w: &mut World, v: View, points: Array, o: Map| -> RhaiResult<Array> {
            let eps = eps("world.visible_points", &o, 0.05)?;
            let z = w.depths();
            Ok(vec3s("world.visible_points", &points)?.iter().filter(|p| z.shows(p, eps)).map(|p| { let q = v.of(p); Dynamic::from(Vec2::new(q.x as f64, q.y as f64)) }).collect())
        })
        .register_fn("hiding", |w: &mut World, v: View, points: Array| hiding(w, &v, &points, &Map::new()).map(Path::new))
        .register_fn("hiding", |w: &mut World, v: View, points: Array, o: Map| hiding(w, &v, &points, &o).map(Path::new))
        .register_fn("showing", |w: &mut World, v: View, pl: Map, u0: FLOAT, v0: FLOAT, u1: FLOAT, v1: FLOAT| showing(w, &v, &pl, u0, v0, u1, v1).map(Path::new))
        .register_fn("showing", |w: &mut World, v: View, pl: Map, u0: INT, v0: INT, u1: INT, v1: INT| showing(w, &v, &pl, u0 as f64, v0 as f64, u1 as f64, v1 as f64).map(Path::new));
    let r = rng.clone();
    engine.register_fn("engrave", move |w: &mut World, v: View| engrave(w, &v, &Map::new(), &r));
    engine.register_fn("engrave", move |w: &mut World, v: View, o: Map| engrave(w, &v, &o, &rng));
}

#[cfg(test)]
mod tests {
    use super::super::options::Settings;
    use super::super::{Canvas, JournalEngine};
    use crate::journal::fonts::FontBook;
    use rhai::Dynamic;
    use std::rc::Rc;

    fn run(script: &str) -> Result<Dynamic, String> {
        let book = FontBook::from_file(crate::journal::fonts::DEFAULT_GLYPHSETS).expect("glyphsets");
        JournalEngine::new(Rc::new(book)).engine.eval::<Dynamic>(script).map_err(|e| e.to_string())
    }

    #[test]
    fn carving_leaves_the_rest_of_a_block_standing() {
        // A 4 x 4 x 4 block with a 2 x 2 hole through it, top to bottom:
        // 64 - 16 cells left, in pieces keeping the block's settings.
        let left = run(r#"
            let rest = iso::carve(iso::block(0, 0, 0, 4, 4, 4, #{ course: 3 }), iso::block(1, 1, -1, 2, 2, 6));
            let cells = 0;
            for b in rest { cells += b.w * b.d * b.h; if b.course != 3 { throw "lost its course"; } }
            [cells, rest.len()]
        "#).unwrap().into_typed_array::<i64>().unwrap();
        assert_eq!(left, vec![48, 4]);
    }

    #[test]
    fn what_stands_in_front_hides_what_is_behind() {
        let seen = run(r#"
            let v = iso::view(vec2(0, 0), 10.0);
            let w = new_iso_world().add(iso::block(0, 0, 0, 2, 2, 4));
            // a point behind the block, one on its top, one in front
            [w.visible_points(v, [vec3(-1.0, -1.0, 1.0)]).len(),
             w.visible_points(v, [vec3(1.0, 1.0, 4.0)]).len(),
             w.visible_points(v, [vec3(3.0, 3.0, 1.0)]).len()]
        "#).unwrap().into_typed_array::<i64>().unwrap();
        assert_eq!(seen, vec![0, 1, 1]);
    }

    #[test]
    fn a_world_engraves_darker_in_the_dark() {
        let ink = |lit: bool| -> f32 {
            let c = run(&format!(r#"
                let v = iso::view(vec2(300, 100), 12.0);
                let w = new_iso_world().add([iso::block(0, 0, 0, 12, 12, 1), iso::block(0, 0, 1, 12, 1, 8), iso::block(0, 1, 1, 1, 11, 8)]);
                let lights = if {} {{ [iso::shaft(vec3(6, 6, 30), 20.0)] }} else {{ [] }};
                w.engrave(v, #{{ lights: lights }}).canvas
            "#, lit)).unwrap().cast::<Canvas>();
            let c = c.borrow();
            c.strokes.iter().map(|s| s.path.length() * s.style.get("brush_size").as_float().unwrap() as f32).sum()
        };
        let (lit, dark) = (ink(true), ink(false));
        assert!(0.0 < lit && lit < dark, "{} < {}", lit, dark);
    }

    #[test]
    fn iso_mistakes_are_named() {
        for (script, says) in [
            ("iso::block(0, 0, 0, 1, 1, 1, #{ colour: 1 })", "unknown option 'colour'"),
            ("iso::block(0, 0, 0, -1, 1, 1)", "'w' should be at least 0"),
            ("iso::block(0.5, 0, 0, 1, 1, 1)", "whole number of cells"),
            ("iso::block(0, 0, 0, 1, 1, 1, #{ mat: \"glass\" })", "'mat' should be one of stone, void, sand"),
            ("iso::shaft(vec3(0, 0, 9), 2.0, #{ down: \"up\" })", "'down' is the way it falls"),
            ("new_iso_world().engrave(iso::view(vec2(0, 0), 10.0), #{ lit: [1, 2] })", "'lit' should be an array of 3 numbers"),
        ] {
            let err = run(script).expect_err(script);
            assert!(err.contains(says), "{}: {}", script, err);
        }
    }
}
