//! `maze::`: mazes of cells on any grid, carved into a tree, walked with a
//! hand on the wall, and the walls the hand goes along set out as runs to
//! write along.
//!
//! ```rhai
//! let m = maze::grid(10, 12, 80.0, #{ at: vec2(100, 200) }).carve(7);
//! m = m.gate(0, 0).gate(119, 2);
//! let w = m.walk(0, 0, 119, 2);               // #{ touched, dead }
//! let r = m.runs(w.touched, 26.0, 18.0);      // #{ path, runs }
//! page.add(r.path.write_along(text, hand).canvas);
//! page.add(m.walls(#{ thick: 12 }), ink);
//! ```
//!
//! A cell is a polygon (a grid's square, a hex, a ring's sector) whose
//! sides go clockwise round it; a side is a wall or opens into the next
//! cell. Carving opens sides into a tree, so there's one way between any
//! two cells.

use rhai::{Array, Dynamic, Engine, FnPtr, Map, Module, NativeCallContext, FLOAT, INT};

use super::callback::Callback;
use super::options::check_keys;
use super::{Path, Vec2};
use super::RhaiResult;
use crate::journal::hatch::FillRule;
use crate::journal::path_ops::{boolean, BoolOp};
use crate::journal::paths::StrokePath;

/// A point, in f64 as the scripts' own maths is.
#[derive(Clone, Copy, Debug, PartialEq)]
struct V {
    x: f64,
    y: f64,
}

impl V {
    fn new(x: f64, y: f64) -> V {
        V { x, y }
    }
    fn length(self) -> f64 {
        (self.x * self.x + self.y * self.y).sqrt()
    }
    fn normalized(self) -> V {
        let l = self.length();
        if l == 0.0 { self } else { V::new(self.x / l, self.y / l) }
    }
    fn dot(self, o: V) -> f64 {
        self.x * o.x + self.y * o.y
    }
    fn at_angle(c: V, t: f64, r: f64) -> V {
        c + V::new(t.cos(), t.sin()) * r
    }
}

impl std::ops::Add for V {
    type Output = V;
    fn add(self, o: V) -> V {
        V::new(self.x + o.x, self.y + o.y)
    }
}
impl std::ops::Sub for V {
    type Output = V;
    fn sub(self, o: V) -> V {
        V::new(self.x - o.x, self.y - o.y)
    }
}
impl std::ops::Mul<f64> for V {
    type Output = V;
    fn mul(self, k: f64) -> V {
        V::new(self.x * k, self.y * k)
    }
}
impl std::ops::Neg for V {
    type Output = V;
    fn neg(self) -> V {
        V::new(-self.x, -self.y)
    }
}

impl From<Vec2> for V {
    fn from(v: Vec2) -> V {
        V::new(v.x, v.y)
    }
}
impl From<V> for Vec2 {
    fn from(v: V) -> Vec2 {
        Vec2::new(v.x, v.y)
    }
}

/// A side along the circle about `c` of radius `r`, from the angle `t0` to
/// `t1`, up or down as the cell's clockwise order has it.
#[derive(Clone, Copy, Debug)]
struct Round {
    c: V,
    r: f64,
    t0: f64,
    t1: f64,
}

#[derive(Clone, Debug)]
struct Side {
    a: V,
    b: V,
    arc: Option<Round>,
    /// The cell it opens into, or -1 at the edge.
    to: i64,
    /// Which of that cell's sides it is.
    back: i64,
}

impl Side {
    fn line(a: V, b: V) -> Side {
        Side { a, b, arc: None, to: -1, back: -1 }
    }
    fn round(c: V, r: f64, t0: f64, t1: f64) -> Side {
        Side { a: V::at_angle(c, t0, r), b: V::at_angle(c, t1, r), arc: Some(Round { c, r, t0, t1 }), to: -1, back: -1 }
    }
    /// Its middle, and the way into its cell from there.
    fn middle(&self) -> (V, V) {
        match self.arc {
            None => {
                let u = (self.b - self.a).normalized();
                ((self.a + self.b) * 0.5, V::new(-u.y, u.x))
            }
            Some(o) => {
                let t = (o.t0 + o.t1) / 2.0;
                let out = V::new(t.cos(), t.sin());
                (V::at_angle(o.c, t, o.r), if o.t1 > o.t0 { -out } else { out })
            }
        }
    }
    /// The way it runs at its start (`end` false) or end.
    fn heading(&self, end: bool) -> V {
        match self.arc {
            None => (self.b - self.a).normalized(),
            Some(o) => {
                let t = if end { o.t1 } else { o.t0 };
                if o.t1 > o.t0 { V::new(-t.sin(), t.cos()) } else { V::new(t.sin(), -t.cos()) }
            }
        }
    }
    /// Points along it, about `step` apart.
    fn points(&self, step: f64) -> Vec<V> {
        match self.arc {
            None => vec![self.a, self.b],
            Some(o) => {
                let k = (((o.t1 - o.t0).abs() * o.r / step).ceil() as usize).max(2);
                (0..=k).map(|j| V::at_angle(o.c, o.t0 + (o.t1 - o.t0) * j as f64 / k as f64, o.r)).collect()
            }
        }
    }
}

#[derive(Clone, Debug)]
struct Cell {
    /// Left out of the maze.
    out: bool,
    centre: V,
    sides: Vec<Side>,
    open: Vec<bool>,
    /// Where it is on its grid: col and row, or ring, sector and split.
    tags: Vec<(&'static str, i64)>,
}

/// A maze of cells.
#[derive(Clone, Debug)]
pub struct CellMaze {
    cells: Vec<Cell>,
    /// Rings': the first cell of each ring.
    first: Vec<i64>,
}

fn num(caller: &str, what: &str, v: &Dynamic) -> RhaiResult<f64> {
    v.as_float().ok().or_else(|| v.as_int().ok().map(|i| i as FLOAT))
        .filter(|x| x.is_finite())
        .ok_or_else(|| format!("{}: {} should be a number, got {}", caller, what, v.type_name()).into())
}

fn whole(caller: &str, what: &str, v: &Dynamic) -> RhaiResult<i64> {
    v.as_int().map_err(|_| format!("{}: {} should be a whole number, got {}", caller, what, v.type_name()).into())
}

fn vec_of(caller: &str, what: &str, v: &Dynamic) -> RhaiResult<V> {
    v.clone().try_cast::<Vec2>().map(V::from).ok_or_else(|| format!("{}: {} should be a vec, got {}", caller, what, v.type_name()).into())
}

fn func(caller: &str, what: &str, v: &Dynamic) -> RhaiResult<FnPtr> {
    v.clone().try_cast::<FnPtr>().ok_or_else(|| format!("{}: {} should be a function, got {}", caller, what, v.type_name()).into())
}

fn keeps(ctx: &NativeCallContext, caller: &str, keep: &Option<FnPtr>, a: i64, b: i64) -> RhaiResult<bool> {
    match keep {
        None => Ok(true),
        Some(f) => {
            let k = f.call_within_context::<Dynamic>(ctx, (a as INT, b as INT))?;
            k.as_bool().map_err(|_| format!("{}: 'keep' should give true or false, got {}", caller, k.type_name()).into())
        }
    }
}

/// A grid's options: where it starts, and which cells it keeps.
fn place_options(ctx: &NativeCallContext, caller: &str, o: &Map, keys: &[&str]) -> RhaiResult<(V, Option<FnPtr>)> {
    check_keys(caller, o, keys)?;
    let at = match o.get("at") { Some(v) => vec_of(caller, "'at'", v)?, None => V::new(0.0, 0.0) };
    let keep = match o.get("keep") { Some(v) => Some(func(caller, "'keep'", v)?), None => None };
    let _ = ctx;
    Ok((at, keep))
}

fn size_of(caller: &str, cols: i64, rows: i64, cell: &Dynamic) -> RhaiResult<f64> {
    if cols < 1 || rows < 1 {
        return Err(format!("{}: a maze needs at least one column and one row, got {} by {}", caller, cols, rows).into());
    }
    let size = num(caller, "the cell", cell)?;
    if !(size > 0.0) {
        return Err(format!("{}: the cell should be positive, got {}", caller, size).into());
    }
    Ok(size)
}

/// Links each kept cell's sides to its neighbours by `next(cell, side)`:
/// the neighbour's (col, row) and side, if any.
fn link(cells: &mut [Cell], cols: i64, rows: i64, next: impl Fn(i64, i64, usize) -> Option<(i64, i64, usize)>) {
    for r in 0..rows {
        for c in 0..cols {
            let i = (r * cols + c) as usize;
            if cells[i].out {
                continue;
            }
            for s in 0..cells[i].sides.len() {
                if let Some((nc, nr, back)) = next(c, r, s) {
                    if nc < 0 || nr < 0 || nc >= cols || nr >= rows {
                        continue;
                    }
                    let j = nr * cols + nc;
                    if !cells[j as usize].out {
                        cells[i].sides[s].to = j;
                        cells[i].sides[s].back = back as i64;
                    }
                }
            }
        }
    }
}

const GRID_KEYS: [&str; 2] = ["at", "keep"];

/// `maze::grid(cols, rows, cell, options)`: square cells `cell` across,
/// numbered row by row; sides top, right, bottom, left.
fn grid(ctx: &NativeCallContext, cols: INT, rows: INT, cell: &Dynamic, o: &Map) -> RhaiResult<CellMaze> {
    const CALLER: &str = "maze::grid";
    let size = size_of(CALLER, cols, rows, cell)?;
    let (at, keep) = place_options(ctx, CALLER, o, &GRID_KEYS)?;
    let mut cells = Vec::new();
    for r in 0..rows {
        for c in 0..cols {
            let (x0, y0) = (at.x + c as f64 * size, at.y + r as f64 * size);
            let p = [V::new(x0, y0), V::new(x0 + size, y0), V::new(x0 + size, y0 + size), V::new(x0, y0 + size)];
            cells.push(Cell {
                out: !keeps(ctx, CALLER, &keep, c, r)?,
                centre: V::new(x0 + size / 2.0, y0 + size / 2.0),
                sides: (0..4).map(|k| Side::line(p[k], p[(k + 1) % 4])).collect(),
                open: vec![false; 4],
                tags: vec![("col", c), ("row", r)],
            });
        }
    }
    link(&mut cells, cols, rows, |c, r, s| match s {
        0 => Some((c, r - 1, 2)),
        1 => Some((c + 1, r, 3)),
        2 => Some((c, r + 1, 0)),
        _ => Some((c - 1, r, 1)),
    });
    Ok(CellMaze { cells, first: Vec::new() })
}

/// `maze::hex(cols, rows, cell, options)`: pointed-top hexes `cell` across
/// their flats, odd rows set half a cell right; sides from the top right
/// round clockwise.
fn hex(ctx: &NativeCallContext, cols: INT, rows: INT, cell: &Dynamic, o: &Map) -> RhaiResult<CellMaze> {
    const CALLER: &str = "maze::hex";
    let size = size_of(CALLER, cols, rows, cell)?;
    let (at, keep) = place_options(ctx, CALLER, o, &GRID_KEYS)?;
    let rad = size / 3f64.sqrt();
    let mut cells = Vec::new();
    for r in 0..rows {
        for c in 0..cols {
            let centre = at + V::new(size * (c as f64 + 0.5 + 0.5 * (r % 2) as f64), rad + r as f64 * 1.5 * rad);
            let corner = |k: usize| V::at_angle(centre, (-90.0 + 60.0 * k as f64).to_radians(), rad);
            cells.push(Cell {
                out: !keeps(ctx, CALLER, &keep, c, r)?,
                centre,
                sides: (0..6).map(|k| Side::line(corner(k), corner(k + 1))).collect(),
                open: vec![false; 6],
                tags: vec![("col", c), ("row", r)],
            });
        }
    }
    link(&mut cells, cols, rows, |c, r, s| {
        let odd = r % 2;
        let (dc, dr) = match s {
            0 => (odd, -1),
            1 => (1, 0),
            2 => (odd, 1),
            3 => (odd - 1, 1),
            4 => (-1, 0),
            _ => (odd - 1, -1),
        };
        Some((c + dc, r + dr, (s + 3) % 6))
    });
    Ok(CellMaze { cells, first: Vec::new() })
}

const RINGS_KEYS: [&str; 6] = ["at", "inner", "wide", "start", "keep", "rings"];

/// `maze::rings(counts, options)`: rings of cells about `at`, ring k cut
/// into counts[k] sectors, each count a whole multiple of the one inside.
/// A cell's sides go round it clockwise: its outer arc (cut in as many as
/// the cells outside it), its clockwise edge, its inner arc, its other edge.
fn rings(ctx: &NativeCallContext, counts: &Array, o: &Map) -> RhaiResult<CellMaze> {
    const CALLER: &str = "maze::rings";
    check_keys(CALLER, o, &RINGS_KEYS)?;
    let counts: Vec<i64> = counts.iter().map(|c| whole(CALLER, "each count", c)).collect::<RhaiResult<_>>()?;
    if counts.is_empty() || counts.iter().any(|&n| n < 1) {
        return Err(format!("{}: give each ring's count of cells, at least 1 each, got {:?}", CALLER, counts).into());
    }
    for k in 1..counts.len() {
        if counts[k] % counts[k - 1] != 0 {
            return Err(format!("{}: ring {}'s {} cells aren't a whole multiple of the {} inside them", CALLER, k, counts[k], counts[k - 1]).into());
        }
    }
    let centre = match o.get("at") { Some(v) => vec_of(CALLER, "'at'", v)?, None => V::new(0.0, 0.0) };
    let wide = match o.get("wide") { Some(v) => num(CALLER, "'wide'", v)?, None => 40.0 };
    let r0 = match o.get("inner") { Some(v) => num(CALLER, "'inner'", v)?, None => wide };
    let start = match o.get("start") { Some(v) => num(CALLER, "'start'", v)?, None => -std::f64::consts::FRAC_PI_2 };
    if !(wide > 0.0) || r0 < 0.0 {
        return Err(format!("{}: 'wide' should be positive and 'inner' not negative, got {} and {}", CALLER, wide, r0).into());
    }
    let keep = match o.get("keep") { Some(v) => Some(func(CALLER, "'keep'", v)?), None => None };
    let tau = std::f64::consts::TAU;
    let (mut cells, mut first) = (Vec::new(), Vec::new());
    for (k, &n) in counts.iter().enumerate() {
        first.push(cells.len() as i64);
        let ri = r0 + k as f64 * wide;
        let ro = ri + wide;
        let split = if k + 1 < counts.len() { counts[k + 1] / n } else { 1 };
        for s in 0..n {
            let t0 = start + tau * s as f64 / n as f64;
            let t1 = start + tau * (s + 1) as f64 / n as f64;
            let mut sides: Vec<Side> = (0..split)
                .map(|j| Side::round(centre, ro, t0 + (t1 - t0) * j as f64 / split as f64, t0 + (t1 - t0) * (j + 1) as f64 / split as f64))
                .collect();
            sides.push(Side::line(V::at_angle(centre, t1, ro), V::at_angle(centre, t1, ri)));
            sides.push(Side::round(centre, ri, t1, t0));
            sides.push(Side::line(V::at_angle(centre, t0, ri), V::at_angle(centre, t0, ro)));
            let tm = (t0 + t1) / 2.0;
            let n_sides = sides.len();
            cells.push(Cell {
                out: !keeps(&ctx, CALLER, &keep, k as i64, s)?,
                centre: V::at_angle(centre, tm, (ri + ro) / 2.0),
                sides,
                open: vec![false; n_sides],
                tags: vec![("ring", k as i64), ("sector", s), ("split", split)],
            });
        }
    }
    let split_of = |cells: &[Cell], i: usize| cells[i].tags[2].1 as usize;
    for (k, &n) in counts.iter().enumerate() {
        for s in 0..n {
            let i = (first[k] + s) as usize;
            let split = split_of(&cells, i);
            let j = (first[k] + (s + 1) % n) as usize;
            let last = cells[j].sides.len() - 1;
            if !cells[i].out && !cells[j].out {
                cells[i].sides[split].to = j as i64;
                cells[i].sides[split].back = last as i64;
                cells[j].sides[last].to = i as i64;
                cells[j].sides[last].back = split as i64;
            }
            if k + 1 < counts.len() {
                for jj in 0..split {
                    let o = (first[k + 1] as usize) + s as usize * split + jj;
                    let inner = split_of(&cells, o) + 1;
                    if !cells[i].out && !cells[o].out {
                        cells[i].sides[jj].to = o as i64;
                        cells[i].sides[jj].back = inner as i64;
                        cells[o].sides[inner].to = i as i64;
                        cells[o].sides[inner].back = jj as i64;
                    }
                }
            }
        }
    }
    Ok(CellMaze { cells, first })
}

/// A number from 0 up to 1 for thing k's n-th choice under seed, as
/// lib/chance's `of` gives it.
fn chance(seed: f64, k: f64, n: f64) -> f64 {
    let x = ((seed * 12.9898 + k * 78.233 + n * 37.719).sin() * 43758.5453).abs();
    x - x.floor()
}

const CARVE_KEYS: [&str; 6] = ["kind", "from", "branch", "straight", "hug", "gates"];

impl CellMaze {
    fn cell_index(&self, caller: &str, c: i64) -> RhaiResult<usize> {
        if c < 0 || c as usize >= self.cells.len() {
            return Err(format!("{}: there's no cell {}; the maze has {}", caller, c, self.cells.len()).into());
        }
        Ok(c as usize)
    }
    fn side_index(&self, caller: &str, c: i64, s: i64) -> RhaiResult<(usize, usize)> {
        let c = self.cell_index(caller, c)?;
        if s < 0 || s as usize >= self.cells[c].sides.len() {
            return Err(format!("{}: cell {} has no side {}; it has {}", caller, c, s, self.cells[c].sides.len()).into());
        }
        Ok((c, s as usize))
    }

    fn open_between(&mut self, c: usize, s: usize) {
        self.cells[c].open[s] = true;
        let side = &self.cells[c].sides[s];
        if side.to >= 0 {
            let (t, b) = (side.to as usize, side.back as usize);
            self.cells[t].open[b] = true;
        }
    }

    /// The sides of `c` into cells in the maze not yet `seen`.
    fn ways(&self, c: usize, seen: &[bool]) -> Vec<usize> {
        (0..self.cells[c].sides.len()).filter(|&s| {
            let t = self.cells[c].sides[s].to;
            t >= 0 && !seen[t as usize]
        }).collect()
    }

    /// `maze.carve(seed, options)`: a tree of open sides, the same every
    /// time for a seed.
    fn carve(&self, seed: f64, o: &Map) -> RhaiResult<CellMaze> {
        const CALLER: &str = "maze.carve";
        check_keys(CALLER, o, &CARVE_KEYS)?;
        let mut m = self.clone();
        let from = match o.get("from") {
            Some(v) => {
                let c = m.cell_index(CALLER, whole(CALLER, "'from'", v)?)?;
                if m.cells[c].out {
                    return Err(format!("{}: cell {}, 'from', is left out of the maze", CALLER, c).into());
                }
                c
            }
            None => match m.cells.iter().position(|c| !c.out) {
                Some(c) => c,
                None => return Err(format!("{}: every cell is left out of the maze", CALLER).into()),
            },
        };
        let number = |key: &str, default: f64| -> RhaiResult<f64> {
            match o.get(key) { Some(v) => num(CALLER, &format!("'{}'", key), v), None => Ok(default) }
        };
        let kind = o.get("kind").map(|v| v.to_string()).unwrap_or_else(|| "backtrack".into());
        match kind.as_str() {
            "backtrack" => m.backtrack(seed, from, number("branch", 0.1)?, number("straight", 0.3)?, number("hug", 0.0)?),
            "prim" => m.prim(seed, from),
            "wilson" => m.wilson(seed, from),
            other => return Err(format!("{}: 'kind' should be \"backtrack\", \"prim\" or \"wilson\", got '{}'", CALLER, other).into()),
        }
        if let Some(gates) = o.get("gates") {
            let gates = gates.clone().try_cast::<Array>().ok_or_else(|| format!("{}: 'gates' should be an array of [cell, side]", CALLER))?;
            for g in gates {
                let (c, s) = pair(CALLER, "each gate", &g)?;
                let (c, s) = m.side_index(CALLER, c, s)?;
                m.cells[c].open[s] = true;
            }
        }
        Ok(m)
    }

    /// Growing the tree from where it's carving most of the time and, by
    /// `branch`, from somewhere it has been; `straight`, how much a way
    /// would rather run on than turn; `hug`, how often it goes where
    /// there's least room left (Warnsdorff's rule).
    fn backtrack(&mut self, seed: f64, from: usize, branch: f64, straight: f64, hug: f64) {
        let mut seen: Vec<bool> = self.cells.iter().map(|c| c.out).collect();
        let (mut stack, mut came) = (vec![from], vec![-1i64]);
        seen[from] = true;
        let mut step = 0i64;
        while !stack.is_empty() {
            let mut at = stack.len() - 1;
            if chance(seed, step as f64, 2.0) < branch {
                at = (chance(seed, step as f64, 3.0) * stack.len() as f64).floor() as usize;
            }
            let c = stack[at];
            let ways = self.ways(c, &seen);
            step += 1;
            if ways.is_empty() {
                stack.remove(at);
                came.remove(at);
                continue;
            }
            let mut pick = ways[(chance(seed, step as f64, 1.0) * ways.len() as f64).floor() as usize];
            if chance(seed, step as f64, 5.0) < hug {
                let mut fewest = 99;
                for &s in &ways {
                    let t = self.cells[c].sides[s].to as usize;
                    let k = self.ways(t, &seen).len();
                    if k < fewest || (k == fewest && chance(seed, (step * 7 + s as i64) as f64, 6.0) < 0.5) {
                        fewest = k;
                        pick = s;
                    }
                }
            }
            let ahead = came[at];
            if ahead >= 0 && chance(seed, step as f64, 4.0) < straight {
                let n = self.cells[c].sides.len();
                for &s in &ways {
                    if (s + n - ahead as usize) % n == n / 2 {
                        pick = s;
                    }
                }
            }
            let t = self.cells[c].sides[pick].to as usize;
            self.open_between(c, pick);
            seen[t] = true;
            stack.push(t);
            came.push(self.cells[c].sides[pick].back);
        }
    }

    /// Prim's: the next side opened is any on the edge of what's carved,
    /// so the ways branch often and run short.
    fn prim(&mut self, seed: f64, from: usize) {
        let mut seen: Vec<bool> = self.cells.iter().map(|c| c.out).collect();
        seen[from] = true;
        let mut edge: Vec<(usize, usize)> = self.ways(from, &seen).into_iter().map(|s| (from, s)).collect();
        let mut step = 0;
        while !edge.is_empty() {
            let k = (chance(seed, step as f64, 1.0) * edge.len() as f64).floor() as usize;
            step += 1;
            let (c, s) = edge.remove(k.min(edge.len() - 1));
            let t = self.cells[c].sides[s].to as usize;
            if seen[t] {
                continue;
            }
            self.open_between(c, s);
            seen[t] = true;
            edge.extend(self.ways(t, &seen).into_iter().map(|s| (t, s)));
        }
    }

    /// Wilson's: walks at random from each cell not yet in the tree until
    /// they meet it, loops cut out: every tree equally likely.
    fn wilson(&mut self, seed: f64, from: usize) {
        let n = self.cells.len();
        let mut inside: Vec<bool> = vec![false; n];
        inside[from] = true;
        let mut leave: Vec<usize> = vec![usize::MAX; n];
        let mut step = 0;
        for start in 0..n {
            if inside[start] || self.cells[start].out {
                continue;
            }
            let mut c = start;
            let mut guard = 0;
            while !inside[c] {
                let ways: Vec<usize> = (0..self.cells[c].sides.len()).filter(|&s| self.cells[c].sides[s].to >= 0).collect();
                if ways.is_empty() || guard > 10_000_000 {
                    break;
                }
                let s = ways[(chance(seed, step as f64, 1.0) * ways.len() as f64).floor() as usize];
                step += 1;
                guard += 1;
                leave[c] = s;
                c = self.cells[c].sides[s].to as usize;
            }
            if !inside[c] {
                // cut off from the rest: a tree of its own
                inside[start] = true;
                continue;
            }
            let mut c = start;
            while !inside[c] {
                inside[c] = true;
                let s = leave[c];
                self.open_between(c, s);
                c = self.cells[c].sides[s].to as usize;
            }
        }
    }

    /// `maze.walk(cell, side, stop_cell, stop_side, options)`: in at side
    /// `side` of `cell`, a hand on the wall, until it comes to side
    /// `stop_side` of `stop_cell`.
    fn walk(&self, c: i64, e: i64, stop_cell: i64, stop_side: i64, o: &Map) -> RhaiResult<Map> {
        const CALLER: &str = "maze.walk";
        check_keys(CALLER, o, &["hand"])?;
        let left = match o.get("hand").map(|v| v.to_string()).as_deref() {
            None | Some("left") => true,
            Some("right") => false,
            Some(other) => return Err(format!("{}: 'hand' should be \"left\" or \"right\", got '{}'", CALLER, other).into()),
        };
        let (mut c, mut e) = self.side_index(CALLER, c, e)?;
        let (stop_cell, stop_side) = self.side_index(CALLER, stop_cell, stop_side)?;
        let (mut touched, mut dead): (Vec<(usize, usize)>, Vec<(usize, usize)>) = (Vec::new(), Vec::new());
        let mut guard = 0;
        loop {
            let n = self.cells[c].sides.len();
            let turn = |s: usize| if left { (s + 1) % n } else { (s + n - 1) % n };
            let mut s = turn(e);
            let mut count = 0;
            while !(self.cells[c].open[s] || (c == stop_cell && s == stop_side)) {
                touched.push((c, s));
                count += 1;
                s = turn(s);
                if count > n {
                    return Err(format!("{}: cell {} is walled in on every side", CALLER, c).into());
                }
            }
            if count == n - 1 {
                // the end wall: of those touched, the one furthest from the way in
                let from = self.cells[c].sides[e].middle().0;
                let (mut best, mut far) = (touched.len() - 1, -1.0);
                for k in 0..count {
                    let i = touched.len() - 1 - k;
                    let dd = (self.cells[c].sides[touched[i].1].middle().0 - from).length();
                    if dd > far + 0.5 {
                        far = dd;
                        best = i;
                    }
                }
                dead.push((c, best));
            }
            if c == stop_cell && s == stop_side {
                break;
            }
            let side = &self.cells[c].sides[s];
            if side.to < 0 {
                return Err(format!("{}: walked out of the maze at cell {}, side {}, before coming to the stop", CALLER, c, s).into());
            }
            (c, e) = (side.to as usize, side.back as usize);
            guard += 1;
            if guard > 2_000_000 {
                return Err(format!("{}: never came to the stop", CALLER).into());
            }
        }
        let mut out = Map::new();
        out.insert("touched".into(), Dynamic::from(touched.iter().map(|&(c, s)| Dynamic::from(vec![Dynamic::from(c as INT), Dynamic::from(s as INT)])).collect::<Array>()));
        out.insert("dead".into(), Dynamic::from(dead.iter().map(|&(c, at)| {
            let mut m = Map::new();
            m.insert("cell".into(), Dynamic::from(c as INT));
            m.insert("at".into(), Dynamic::from(at as INT));
            Dynamic::from(m)
        }).collect::<Array>()));
        Ok(out)
    }

    /// `maze.solve(a, b)`: the cells from `a` to `b` through open sides,
    /// or an empty array if there's no way.
    fn solve(&self, a: i64, b: i64) -> RhaiResult<Array> {
        const CALLER: &str = "maze.solve";
        let (a, b) = (self.cell_index(CALLER, a)?, self.cell_index(CALLER, b)?);
        let mut back = vec![usize::MAX; self.cells.len()];
        back[a] = a;
        let mut queue = std::collections::VecDeque::from([a]);
        while let Some(c) = queue.pop_front() {
            if c == b {
                break;
            }
            for (s, side) in self.cells[c].sides.iter().enumerate() {
                if self.cells[c].open[s] && side.to >= 0 && back[side.to as usize] == usize::MAX {
                    back[side.to as usize] = c;
                    queue.push_back(side.to as usize);
                }
            }
        }
        if back[b] == usize::MAX {
            return Ok(Array::new());
        }
        let mut way = vec![b];
        while *way.last().unwrap() != a {
            way.push(back[*way.last().unwrap()]);
        }
        way.reverse();
        Ok(way.into_iter().map(|c| Dynamic::from(c as INT)).collect())
    }

    /// `maze.runs(touched, offset, height, options)`: the walls touched as
    /// runs to write along.
    fn runs(&self, touched: &Array, d: f64, h: f64, o: &Map) -> RhaiResult<Map> {
        const CALLER: &str = "maze.runs";
        check_keys(CALLER, o, &["gap", "least", "bare", "room"])?;
        let number = |key: &str, default: f64| -> RhaiResult<f64> {
            match o.get(key) { Some(v) => num(CALLER, &format!("'{}'", key), v), None => Ok(default) }
        };
        let gap = number("gap", 3.0)?;
        let least = number("least", h * 1.3)?;
        let room = number("room", h)?;
        let bare: Vec<i64> = match o.get("bare") {
            None => Vec::new(),
            Some(v) => v.clone().try_cast::<Array>().ok_or_else(|| format!("{}: 'bare' should be an array of places in touched", CALLER))?
                .iter().map(|x| whole(CALLER, "each of 'bare'", x)).collect::<RhaiResult<_>>()?,
        };
        // Stretches of wall the hand goes along without turning, with the
        // places in touched they run over.
        let mut stretches: Vec<(Side, usize, usize)> = Vec::new();
        for (i, t) in touched.iter().enumerate() {
            let (c, s) = pair(CALLER, "each of touched", t)?;
            let (c, s) = self.side_index(CALLER, c, s)?;
            let side = self.cells[c].sides[s].clone();
            if let Some((last, _, end)) = stretches.last_mut() {
                if runs_on(last, &side) {
                    last.b = side.b;
                    if let (Some(l), Some(n)) = (last.arc.as_mut(), side.arc) {
                        // across the circle's seam the angles jump a whole
                        // turn: carry the stretch's on from where it is
                        l.t1 = n.t1 + (l.t1 - n.t0);
                    }
                    *end = i;
                    continue;
                }
            }
            stretches.push((side, i, i));
        }
        let n = stretches.len();
        // How each corner turns: 1 into a corner, -1 round a wall's end, 2
        // back on itself, 0 at the gates.
        let turns: Vec<i32> = (0..=n).map(|i| {
            if i == 0 || i == n {
                return 0;
            }
            let (u, v) = (stretches[i - 1].0.heading(true), stretches[i].0.heading(false));
            let cross = u.x * v.y - u.y * v.x;
            if cross > 0.05 { 1 } else if u.dot(v) < -0.9 { 2 } else { -1 }
        }).collect();
        let bare_at: Vec<bool> = stretches.iter().map(|(_, first, last)| bare.iter().any(|&k| k >= *first as i64 && k <= *last as i64)).collect();
        let trim = |t: i32| match t {
            1 => -(d + gap),
            -1 => d - h * 0.6 - gap,
            2 => -gap,
            _ => 0.0,
        };
        let (mut path, mut made) = (StrokePath::new(), Array::new());
        for i in 0..n {
            if bare_at[i] {
                continue;
            }
            let (s, first, last) = &stretches[i];
            let mut at_start = trim(turns[i]);
            let mut at_end = trim(turns[i + 1]);
            if i > 0 && bare_at[i - 1] {
                at_start -= room;
            }
            if i + 1 < n && bare_at[i + 1] {
                at_end -= room;
            }
            let run: Option<(Vec<V>, f64)> = match s.arc {
                None => {
                    let u = (s.b - s.a).normalized();
                    let nrm = V::new(-u.y, u.x);
                    let a = s.a + nrm * d - u * at_start;
                    let b = s.b + nrm * d + u * at_end;
                    let len = (b - a).dot(u);
                    (len >= least).then(|| (vec![a, b], len))
                }
                Some(o) => {
                    let up = o.t1 > o.t0;
                    let r = if up { o.r - d } else { o.r + d };
                    let sign = if up { 1.0 } else { -1.0 };
                    let t0 = o.t0 - sign * at_start / r;
                    let t1 = o.t1 + sign * at_end / r;
                    let len = (t1 - t0) * sign * r;
                    (len >= least).then(|| {
                        let k = ((len / 4.0).ceil() as usize).max(2);
                        ((0..=k).map(|j| V::at_angle(o.c, t0 + (t1 - t0) * j as f64 / k as f64, r)).collect(), len)
                    })
                }
            };
            if let Some((points, len)) = run {
                let piece = polyline(&points, false);
                path.append(piece.clone());
                let mut m = Map::new();
                m.insert("path".into(), Dynamic::from(Path::new(piece)));
                m.insert("start".into(), Dynamic::from(Vec2::from(points[0])));
                m.insert("end".into(), Dynamic::from(Vec2::from(*points.last().unwrap())));
                m.insert("length".into(), Dynamic::from_float(len));
                m.insert("first".into(), Dynamic::from(*first as INT));
                m.insert("last".into(), Dynamic::from(*last as INT));
                made.push(Dynamic::from(m));
            }
        }
        let mut out = Map::new();
        out.insert("path".into(), Dynamic::from(Path::new(path)));
        out.insert("runs".into(), Dynamic::from(made));
        Ok(out)
    }

    /// `maze.walls(options)`: every closed side once, gates left open: as
    /// lines, or with `thick`, as bands that wide, joined.
    fn walls(&self, o: &Map) -> RhaiResult<Path> {
        const CALLER: &str = "maze.walls";
        check_keys(CALLER, o, &["thick"])?;
        let thick = match o.get("thick") {
            None => None,
            Some(v) => {
                let t = num(CALLER, "'thick'", v)?;
                if !(t > 0.0) {
                    return Err(format!("{}: 'thick' should be positive, got {}", CALLER, t).into());
                }
                Some(t)
            }
        };
        let mut out = StrokePath::new();
        for (c, cell) in self.cells.iter().enumerate() {
            if cell.out {
                continue;
            }
            for (s, side) in cell.sides.iter().enumerate() {
                if cell.open[s] || (side.to >= 0 && (side.to as usize) < c) {
                    continue;
                }
                out.append(match thick {
                    None => polyline(&side.points(4.0), false),
                    Some(t) => band(side, t / 2.0),
                });
            }
        }
        if thick.is_some() && !out.commands().is_empty() {
            out = boolean(&out, &StrokePath::new(), BoolOp::Union, FillRule::NonZero);
        }
        Ok(Path::new(out))
    }

    /// `maze.warp(f)`: the cells' points moved where `f` takes them.
    fn warp(&self, ctx: &NativeCallContext, f: &FnPtr) -> RhaiResult<CellMaze> {
        const CALLER: &str = "maze.warp";
        let mut m = self.clone();
        let f = Callback::new(ctx, f);
        let call = |p: V| -> RhaiResult<V> {
            let to = f.call([Dynamic::from(Vec2::from(p))])?;
            vec_of(CALLER, "what the function gives", &to)
        };
        for cell in &mut m.cells {
            cell.centre = call(cell.centre)?;
            for side in &mut cell.sides {
                if side.arc.is_some() {
                    return Err(format!("{}: a ring's arcs can't be moved point by point; warp a grid's or hexes' cells", CALLER).into());
                }
                side.a = call(side.a)?;
                side.b = call(side.b)?;
            }
        }
        Ok(m)
    }

    fn cells_array(&self) -> Array {
        self.cells.iter().map(|cell| {
            let mut m = Map::new();
            m.insert("out".into(), Dynamic::from(cell.out));
            m.insert("centre".into(), Dynamic::from(Vec2::from(cell.centre)));
            for &(k, v) in &cell.tags {
                m.insert(k.into(), Dynamic::from(v as INT));
            }
            m.insert("open".into(), Dynamic::from(cell.open.iter().map(|&o| Dynamic::from(o)).collect::<Array>()));
            m.insert("sides".into(), Dynamic::from(cell.sides.iter().map(|side| {
                let mut s = Map::new();
                s.insert("a".into(), Dynamic::from(Vec2::from(side.a)));
                s.insert("b".into(), Dynamic::from(Vec2::from(side.b)));
                s.insert("to".into(), Dynamic::from(side.to as INT));
                s.insert("back".into(), Dynamic::from(side.back as INT));
                s.insert("arc".into(), Dynamic::from(side.arc.is_some()));
                if let Some(o) = side.arc {
                    s.insert("c".into(), Dynamic::from(Vec2::from(o.c)));
                    s.insert("r".into(), Dynamic::from_float(o.r));
                    s.insert("t0".into(), Dynamic::from_float(o.t0));
                    s.insert("t1".into(), Dynamic::from_float(o.t1));
                }
                let (at, inward) = side.middle();
                s.insert("middle".into(), Dynamic::from(Vec2::from(at)));
                s.insert("inward".into(), Dynamic::from(Vec2::from(inward)));
                Dynamic::from(s)
            }).collect::<Array>()));
            Dynamic::from(m)
        }).collect()
    }
}

/// Whether side `next` runs straight on from `last`, a stretch so far.
fn runs_on(last: &Side, next: &Side) -> bool {
    if last.arc.is_some() != next.arc.is_some() || (last.b - next.a).length() > 0.5 {
        return false;
    }
    match (last.arc, next.arc) {
        (Some(l), Some(n)) => (l.c - n.c).length() < 0.5 && (l.r - n.r).abs() < 0.5 && (l.t1 > l.t0) == (n.t1 > n.t0),
        _ => last.heading(true).dot(next.heading(false)) > 0.999,
    }
}

fn pair(caller: &str, what: &str, v: &Dynamic) -> RhaiResult<(i64, i64)> {
    let a = v.clone().try_cast::<Array>().filter(|a| a.len() == 2)
        .ok_or_else(|| format!("{}: {} should be [cell, side], got {}", caller, what, v.type_name()))?;
    Ok((whole(caller, what, &a[0])?, whole(caller, what, &a[1])?))
}

fn polyline(points: &[V], closed: bool) -> StrokePath {
    let mut p = StrokePath::new().move_to(points[0].x as f32, points[0].y as f32);
    for q in &points[1..] {
        p = p.line_to(q.x as f32, q.y as f32);
    }
    if closed { p.close_path() } else { p }
}

/// One side's wall, a band `half` either side of it, run on past its ends
/// by that, wound one way so that bands joined nonzero don't cancel.
fn band(side: &Side, half: f64) -> StrokePath {
    let mut pts = match side.arc {
        None => {
            let u = (side.b - side.a).normalized();
            let n = V::new(-u.y, u.x);
            let (a, b) = (side.a - u * half, side.b + u * half);
            vec![a + n * half, b + n * half, b - n * half, a - n * half]
        }
        Some(o) => {
            let lo = o.t0.min(o.t1) - half / o.r;
            let hi = o.t0.max(o.t1) + half / o.r;
            let k = (((hi - lo) * o.r / 4.0).ceil() as usize).max(2);
            let mut pts: Vec<V> = (0..=k).map(|j| V::at_angle(o.c, lo + (hi - lo) * j as f64 / k as f64, o.r + half)).collect();
            pts.extend((0..=k).map(|j| V::at_angle(o.c, hi - (hi - lo) * j as f64 / k as f64, o.r - half)));
            pts
        }
    };
    let area: f64 = (0..pts.len()).map(|i| {
        let (p, q) = (pts[i], pts[(i + 1) % pts.len()]);
        p.x * q.y - q.x * p.y
    }).sum();
    if area < 0.0 {
        pts.reverse();
    }
    polyline(&pts, true)
}

pub(super) fn register(engine: &mut Engine) {
    let mut m = Module::new();
    m.set_native_fn("grid", |ctx: NativeCallContext, cols: INT, rows: INT, cell: Dynamic| grid(&ctx, cols, rows, &cell, &Map::new()));
    m.set_native_fn("grid", |ctx: NativeCallContext, cols: INT, rows: INT, cell: Dynamic, o: Map| grid(&ctx, cols, rows, &cell, &o));
    m.set_native_fn("hex", |ctx: NativeCallContext, cols: INT, rows: INT, cell: Dynamic| hex(&ctx, cols, rows, &cell, &Map::new()));
    m.set_native_fn("hex", |ctx: NativeCallContext, cols: INT, rows: INT, cell: Dynamic, o: Map| hex(&ctx, cols, rows, &cell, &o));
    m.set_native_fn("rings", |ctx: NativeCallContext, counts: Array| rings(&ctx, &counts, &Map::new()));
    m.set_native_fn("rings", |ctx: NativeCallContext, counts: Array, o: Map| rings(&ctx, &counts, &o));
    engine.register_static_module("maze", m.into());

    let seed_of = |seed: &Dynamic| num("maze.carve", "the seed", seed);
    engine.register_type_with_name::<CellMaze>("CellMaze")
        .register_get("cells", |m: &mut CellMaze| m.cells_array())
        .register_get("first", |m: &mut CellMaze| m.first.iter().map(|&f| Dynamic::from(f as INT)).collect::<Array>())
        .register_fn("carve", move |m: &mut CellMaze, seed: Dynamic| m.carve(seed_of(&seed)?, &Map::new()))
        .register_fn("carve", move |m: &mut CellMaze, seed: Dynamic, o: Map| m.carve(seed_of(&seed)?, &o))
        .register_fn("gate", |m: &mut CellMaze, c: INT, s: INT| -> RhaiResult<CellMaze> {
            let (c, s) = m.side_index("maze.gate", c, s)?;
            let mut out = m.clone();
            out.cells[c].open[s] = true;
            Ok(out)
        })
        .register_fn("walk", |m: &mut CellMaze, c: INT, e: INT, sc: INT, ss: INT| m.walk(c, e, sc, ss, &Map::new()))
        .register_fn("walk", |m: &mut CellMaze, c: INT, e: INT, sc: INT, ss: INT, o: Map| m.walk(c, e, sc, ss, &o))
        .register_fn("solve", |m: &mut CellMaze, a: INT, b: INT| m.solve(a, b))
        .register_fn("runs", |m: &mut CellMaze, touched: Array, d: Dynamic, h: Dynamic| -> RhaiResult<Map> {
            m.runs(&touched, num("maze.runs", "the offset", &d)?, num("maze.runs", "the height", &h)?, &Map::new())
        })
        .register_fn("runs", |m: &mut CellMaze, touched: Array, d: Dynamic, h: Dynamic, o: Map| -> RhaiResult<Map> {
            m.runs(&touched, num("maze.runs", "the offset", &d)?, num("maze.runs", "the height", &h)?, &o)
        })
        .register_fn("walls", |m: &mut CellMaze| m.walls(&Map::new()))
        .register_fn("walls", |m: &mut CellMaze, o: Map| m.walls(&o))
        .register_fn("warp", |ctx: NativeCallContext, m: &mut CellMaze, f: FnPtr| m.warp(&ctx, &f))
        .register_fn("to_string", |m: &mut CellMaze| format!("maze of {} cells", m.cells.iter().filter(|c| !c.out).count()))
        .register_fn("to_debug", |m: &mut CellMaze| format!("maze of {} cells", m.cells.iter().filter(|c| !c.out).count()));
}

#[cfg(test)]
mod tests {
    use super::super::JournalEngine;
    use crate::journal::fonts::{FontBook, DEFAULT_GLYPHSETS};
    use std::rc::Rc;

    fn engine() -> JournalEngine {
        JournalEngine::new(Rc::new(FontBook::from_file(DEFAULT_GLYPHSETS).expect("fonts.json")))
    }
    fn eval_bool(script: &str) -> bool {
        engine().engine.eval::<bool>(script).unwrap_or_else(|e| panic!("{}\n{}", e, script))
    }
    fn fails(script: &str) -> String {
        engine().engine.run(script).expect_err("script should fail").to_string()
    }

    #[test]
    fn a_carved_maze_is_a_tree() {
        assert!(eval_bool(r#"
            let ok = true;
            for kind in ["backtrack", "prim", "wilson"] {
                for g in [maze::grid(6, 5, 10.0), maze::hex(5, 4, 10.0), maze::rings([4, 8, 8])] {
                    let m = g.carve(3, #{ kind: kind });
                    let n = m.cells.len();
                    let opened = 0;
                    for c in m.cells { for o in c.open { if o { opened += 1; } } }
                    // a tree of n cells has n - 1 ways, each open from both sides
                    if opened != 2 * (n - 1) { ok = false; }
                    if m.solve(0, n - 1).len() < 2 { ok = false; }
                }
            }
            ok
        "#));
    }

    #[test]
    fn a_hand_on_the_wall_comes_out_at_the_far_gate() {
        assert!(eval_bool(r#"
            let m = maze::grid(5, 5, 20.0).carve(9).gate(0, 0).gate(24, 2);
            let w = m.walk(0, 0, 24, 2);
            let r = m.runs(w.touched, 5.0, 6.0);
            let right = m.walk(0, 0, 24, 2, #{ hand: "right" });
            w.touched.len() > 10 && w.dead.len() > 0 && r.runs.len() > 3 && right.touched.len() > 10
                && m.walls().length() > 0.0 && m.walls(#{ thick: 4 }).area() > 0.0
        "#));
    }

    #[test]
    fn maze_mistakes_are_named() {
        for (script, want) in [
            ("maze::grid(0, 3, 10.0)", "maze::grid: a maze needs at least one column"),
            ("maze::rings([4, 6])", "maze::rings: ring 1's 6 cells aren't a whole multiple of the 4"),
            ("maze::grid(3, 3, 10.0).carve(1, #{ kind: \"eller\" })", "'kind' should be \"backtrack\", \"prim\" or \"wilson\""),
            ("maze::grid(3, 3, 10.0).gate(9, 0)", "maze.gate: there's no cell 9"),
            ("maze::rings([4]).warp(|p| p)", "maze.warp: a ring's arcs can't be moved"),
            ("maze::grid(3, 3, 10.0).walls(#{ thick: 0 })", "'thick' should be positive"),
        ] {
            let err = fails(&format!("{};", script));
            assert!(err.contains(want), "{}: {}", want, err);
        }
    }
}
