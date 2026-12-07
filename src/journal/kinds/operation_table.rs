//! OperationTable: a table of how a base's symbols combine, as a page
//! draws it, a row and a column for each symbol, some cells blank.
//!
//! ```rhai
//! #{ kind: "OperationTable", base: 3, order: [0, 1, 2], cells: [
//!     [0, 1, 2],
//!     [1, (), 0],    // a blank: 1·1 isn't shown
//!     [2, 0, 1] ] }
//! ```
//!
//! `order` is the headers, rows' and columns' alike, as drawn: the cell in
//! row i and column j is `order[i]·order[j]`. The `tables::` kernels build
//! groups (cyclic, a modulus's units, a polygon's turnings and flips),
//! disguise them (relabel), blank cells, read their structure (identity,
//! inverses, orders, generators, subgroups) and find every way a table
//! with blanks can be filled to a group (completions), which is what the
//! operation_table lock checks a page by.

use rhai::{Array, Dynamic, Map, Module, NativeCallContext, INT};

use super::schema::{list, optional, record, Schema};
use super::{fail, field, read_index, Label, Options, Sketch, ValueKind};
use crate::journal::paths::StrokePath;
use parry2d::math::Vec2;

pub struct OperationTable;

/// The most symbols a table has: a lock's symbols' most.
pub const MOST: usize = 27;
/// The most symbols a table completions can search.
const MOST_COMPLETED: usize = 12;
/// The most symbols subgroups can search.
const MOST_SUBGROUPS: usize = 16;
/// How many choices completions tries before giving up.
const SEARCH_BUDGET: usize = 2_000_000;

type R<T> = Result<T, Box<rhai::EvalAltResult>>;

/// A table read: its headers, and each cell by symbol, `g[a * n + b]` being
/// a·b, or `None` for a blank.
#[derive(Clone, Debug, PartialEq)]
pub struct Table {
    pub n: usize,
    pub order: Vec<usize>,
    pub g: Vec<Option<usize>>,
}

impl Table {
    pub fn full(n: usize, op: impl Fn(usize, usize) -> usize) -> Table {
        let mut g = vec![None; n * n];
        for a in 0..n {
            for b in 0..n {
                g[a * n + b] = Some(op(a, b));
            }
        }
        Table { n, order: (0..n).collect(), g }
    }

    pub fn at(&self, a: usize, b: usize) -> Option<usize> {
        self.g[a * self.n + b]
    }

    /// The table as a value, its cells in header order.
    pub fn value(&self) -> Map {
        let n = self.n;
        let cells: Array = self.order.iter().map(|&a| {
            Dynamic::from_array(self.order.iter().map(|&b| match self.at(a, b) {
                Some(c) => Dynamic::from_int(c as INT),
                None => Dynamic::UNIT,
            }).collect())
        }).collect();
        let mut map = Map::new();
        map.insert("kind".into(), "OperationTable".into());
        map.insert("base".into(), Dynamic::from_int(n as INT));
        map.insert("order".into(), Dynamic::from_array(self.order.iter().map(|&s| Dynamic::from_int(s as INT)).collect()));
        map.insert("cells".into(), Dynamic::from_array(cells));
        map
    }

    pub fn blanks(&self) -> usize {
        self.g.iter().filter(|c| c.is_none()).count()
    }

    /// Whether no symbol comes twice in a row or a column.
    pub fn is_latin(&self) -> bool {
        let n = self.n;
        (0..n).all(|a| {
            let mut row = 0u32;
            let mut col = 0u32;
            (0..n).all(|b| {
                let r = self.at(a, b).map_or(true, |c| { let fresh = row & (1 << c) == 0; row |= 1 << c; fresh });
                let k = self.at(b, a).map_or(true, |c| { let fresh = col & (1 << c) == 0; col |= 1 << c; fresh });
                r && k
            })
        })
    }

    /// Why it isn't a group, if it isn't.
    pub fn group_fault(&self) -> Option<String> {
        let n = self.n;
        if self.blanks() > 0 {
            return Some(format!("it has {} blank cells", self.blanks()));
        }
        let t = |a: usize, b: usize| self.at(a, b).unwrap();
        for a in 0..n {
            for b in 0..n {
                for c in 0..n {
                    if t(t(a, b), c) != t(a, t(b, c)) {
                        return Some(format!("({}·{})·{} is {} but {}·({}·{}) is {}", a, b, c, t(t(a, b), c), a, b, c, t(a, t(b, c))));
                    }
                }
            }
        }
        let Some(e) = (0..n).find(|&e| (0..n).all(|x| t(e, x) == x && t(x, e) == x)) else {
            return Some("no symbol leaves every other as it is".into());
        };
        if let Some(a) = (0..n).find(|&a| !(0..n).any(|b| t(a, b) == e)) {
            return Some(format!("nothing undoes {}", a));
        }
        None
    }

    fn group(&self, caller: &str) -> Result<(), String> {
        match self.group_fault() {
            Some(fault) => Err(format!("the table isn't a group: {}", fault)),
            None => { let _ = caller; Ok(()) }
        }
    }

    pub fn identity(&self) -> Option<usize> {
        let n = self.n;
        (0..n).find(|&e| (0..n).all(|x| self.at(e, x) == Some(x) && self.at(x, e) == Some(x)))
    }

    /// a's powers until they come back to the identity: a, a², ..., e.
    fn powers(&self, a: usize, e: usize) -> Vec<usize> {
        let mut out = vec![a];
        let mut p = a;
        while p != e {
            p = self.at(p, a).unwrap();
            out.push(p);
        }
        out
    }

    /// The smallest subgroup holding `seed`.
    fn closure(&self, seed: &[usize]) -> Vec<usize> {
        let mut have = vec![false; self.n];
        let mut list: Vec<usize> = Vec::new();
        for &s in seed {
            if !have[s] { have[s] = true; list.push(s); }
        }
        let mut i = 0;
        while i < list.len() {
            for j in 0..=i {
                for (x, y) in [(list[i], list[j]), (list[j], list[i])] {
                    let p = self.at(x, y).unwrap();
                    if !have[p] { have[p] = true; list.push(p); }
                }
            }
            i += 1;
        }
        if list.is_empty() {
            if let Some(e) = self.identity() { list.push(e); }
        }
        list.sort();
        list
    }
}

/// A table read from a value already checked against the schema.
pub fn read(value: &Map) -> Result<Table, String> {
    let n = read_index(field(value, "base"), "base")?;
    if !(2..=MOST).contains(&n) {
        return Err(format!("base should be from 2 to {}, got {}", MOST, n));
    }
    let order = field(value, "order").read_lock::<Array>().ok_or("order should be an array")?
        .iter().enumerate().map(|(i, s)| read_index(s, &format!("order[{}]", i))).collect::<Result<Vec<usize>, _>>()?;
    if order.len() != n {
        return Err(format!("order should have the base's {} symbols, got {}", n, order.len()));
    }
    let mut seen = vec![false; n];
    for (i, &s) in order.iter().enumerate() {
        if s >= n {
            return Err(format!("order[{}] is {}, outside base {}", i, s, n));
        }
        if seen[s] {
            return Err(format!("order has {} twice: it should have each symbol once", s));
        }
        seen[s] = true;
    }
    let rows = field(value, "cells").read_lock::<Array>().ok_or("cells should be an array of rows")?.clone();
    if rows.len() != n {
        return Err(format!("cells should have {} rows, got {}", n, rows.len()));
    }
    let mut g = vec![None; n * n];
    for (i, row) in rows.iter().enumerate() {
        let row = row.read_lock::<Array>().ok_or_else(|| format!("cells[{}] should be a row", i))?.clone();
        if row.len() != n {
            return Err(format!("cells[{}] should have {} cells, got {}", i, n, row.len()));
        }
        for (j, cell) in row.iter().enumerate() {
            if cell.is_unit() {
                continue;
            }
            let c = read_index(cell, &format!("cells[{}][{}]", i, j))?;
            if c >= n {
                return Err(format!("cells[{}][{}] is {}, outside base {}", i, j, c, n));
            }
            g[order[i] * n + order[j]] = Some(c);
        }
    }
    Ok(Table { n, order, g })
}

/// A value checked as an OperationTable, read.
pub fn checked(value: &Dynamic) -> Result<Table, String> {
    super::check(&OperationTable, value).map_err(|e| format!("a bad OperationTable: {}", e))?;
    read(&value.read_lock::<Map>().unwrap())
}

fn gcd(a: usize, b: usize) -> usize {
    if b == 0 { a } else { gcd(b, a % b) }
}

/// Z/n under adding.
pub fn cyclic(n: usize) -> Result<Table, String> {
    check_base(n)?;
    Ok(Table::full(n, |a, b| (a + b) % n))
}

/// The units of m under multiplying, each numbered by its place among
/// them, ascending.
pub fn units(m: usize) -> Result<Table, String> {
    if m < 3 {
        return Err(format!("m should be 3 or more, to have 2 units or more, got {}", m));
    }
    let units: Vec<usize> = (1..m).filter(|&u| gcd(u, m) == 1).collect();
    if units.len() > MOST {
        return Err(format!("{} has {} units, more than a table's {}", m, units.len(), MOST));
    }
    let place = |u: usize| units.iter().position(|&v| v == u).unwrap();
    Ok(Table::full(units.len(), |a, b| place(units[a] * units[b] % m)))
}

/// The turnings and flips of a k-sided polygon: r^i numbered i, r^i·f
/// numbered k + i, f·r = r⁻¹·f, each read as "first the left, then the
/// right".
pub fn dihedral(k: usize) -> Result<Table, String> {
    if !(2..=MOST / 2).contains(&k) {
        return Err(format!("k should be from 2 to {}, for 2k symbols at most {}, got {}", MOST / 2, MOST, k));
    }
    // r^a f^s · r^b f^t = r^(a + (-1)^s b) f^(s + t)
    Ok(Table::full(2 * k, |x, y| {
        let (a, s) = (x % k, x / k);
        let (b, t) = (y % k, y / k);
        let turn = if s == 0 { (a + b) % k } else { (a + k - b) % k };
        turn + k * ((s + t) % 2)
    }))
}

fn check_base(n: usize) -> Result<(), String> {
    if (2..=MOST).contains(&n) { Ok(()) } else { Err(format!("the base should be from 2 to {}, got {}", MOST, n)) }
}

/// The table with each symbol x written σ[x], its headers in order again.
pub fn relabel(t: &Table, sigma: &[usize]) -> Result<Table, String> {
    let n = t.n;
    if sigma.len() != n {
        return Err(format!("the relabelling should give each of the {} symbols a new one, got {}", n, sigma.len()));
    }
    let mut seen = vec![false; n];
    for (i, &s) in sigma.iter().enumerate() {
        if s >= n || seen[s] {
            return Err(format!("the relabelling should use each symbol 0 to {} once; [{}] is {}", n - 1, i, s));
        }
        seen[s] = true;
    }
    let mut g = vec![None; n * n];
    for a in 0..n {
        for b in 0..n {
            g[sigma[a] * n + sigma[b]] = t.at(a, b).map(|c| sigma[c]);
        }
    }
    Ok(Table { n, order: (0..n).collect(), g })
}

/// Every way to fill the blanks that makes a group, up to `limit`.
pub fn completions(t: &Table, limit: usize) -> Result<Vec<Table>, String> {
    let n = t.n;
    if n > MOST_COMPLETED {
        return Err(format!("completing a table of {} symbols is too long a search; {} at most", n, MOST_COMPLETED));
    }
    if !t.is_latin() {
        return Ok(Vec::new());
    }
    let mut g = t.g.clone();
    let mut rows = vec![0u32; n];
    let mut cols = vec![0u32; n];
    for a in 0..n {
        for b in 0..n {
            if let Some(c) = g[a * n + b] {
                rows[a] |= 1 << c;
                cols[b] |= 1 << c;
            }
        }
    }
    // A table already contradicting itself has none.
    for a in 0..n {
        for b in 0..n {
            if g[a * n + b].is_some() && !associative_at(&g, n, a, b) {
                return Ok(Vec::new());
            }
        }
    }
    let mut found = Vec::new();
    let mut budget = SEARCH_BUDGET;
    search(&mut g, n, &mut rows, &mut cols, limit, &mut found, &mut budget, &t.order)?;
    Ok(found)
}

/// Whether every product the cell (a, b) takes part in agrees, where all
/// of it is known.
fn associative_at(g: &[Option<usize>], n: usize, a: usize, b: usize) -> bool {
    let at = |x: usize, y: usize| g[x * n + y];
    let Some(c) = at(a, b) else { return true };
    for z in 0..n {
        // (a·b)·z = a·(b·z)
        if let (Some(l), Some(bz)) = (at(c, z), at(b, z)) {
            if let Some(r) = at(a, bz) { if l != r { return false; } }
        }
        // (z·a)·b = z·(a·b)
        if let (Some(za), Some(r)) = (at(z, a), at(z, c)) {
            if let Some(l) = at(za, b) { if l != r { return false; } }
        }
    }
    for x in 0..n {
        for y in 0..n {
            // x·y = a: (x·y)·b = x·(y·b)
            if at(x, y) == Some(a) {
                if let Some(yb) = at(y, b) {
                    if let Some(r) = at(x, yb) { if r != c { return false; } }
                }
            }
            // x·y = b: (a·x)·y = a·(x·y)
            if at(x, y) == Some(b) {
                if let Some(ax) = at(a, x) {
                    if let Some(l) = at(ax, y) { if l != c { return false; } }
                }
            }
        }
    }
    true
}

#[allow(clippy::too_many_arguments)]
fn search(g: &mut Vec<Option<usize>>, n: usize, rows: &mut [u32], cols: &mut [u32], limit: usize, found: &mut Vec<Table>, budget: &mut usize, order: &[usize]) -> Result<(), String> {
    if found.len() >= limit {
        return Ok(());
    }
    // The blank with the fewest symbols it could hold.
    let full = (1u32 << n) - 1;
    let mut best: Option<(usize, u32)> = None;
    for cell in 0..n * n {
        if g[cell].is_none() {
            let free = full & !(rows[cell / n] | cols[cell % n]);
            if best.map_or(true, |(_, f)| free.count_ones() < f.count_ones()) {
                best = Some((cell, free));
                if free.count_ones() <= 1 { break; }
            }
        }
    }
    let Some((cell, free)) = best else {
        let t = Table { n, order: order.to_vec(), g: g.clone() };
        if t.group_fault().is_none() {
            found.push(t);
        }
        return Ok(());
    };
    let (a, b) = (cell / n, cell % n);
    for c in 0..n {
        if free & (1 << c) == 0 {
            continue;
        }
        if *budget == 0 {
            return Err("there are too many ways to try filling it; show more of the table".into());
        }
        *budget -= 1;
        g[cell] = Some(c);
        rows[a] |= 1 << c;
        cols[b] |= 1 << c;
        if associative_at(g, n, a, b) {
            search(g, n, rows, cols, limit, found, budget, order)?;
        }
        rows[a] &= !(1 << c);
        cols[b] &= !(1 << c);
        g[cell] = None;
        if found.len() >= limit {
            break;
        }
    }
    Ok(())
}

/// The cells a reader can fill by the latin rule alone, again and again: a
/// cell whose row and column leave one symbol. Gives the table so filled
/// and how many cells it took.
pub fn forced(t: &Table) -> (Table, usize) {
    let n = t.n;
    let mut t = t.clone();
    let mut filled = 0;
    let full = (1u32 << n) - 1;
    loop {
        let mut changed = false;
        for a in 0..n {
            for b in 0..n {
                if t.at(a, b).is_some() {
                    continue;
                }
                let mut used = 0u32;
                for x in 0..n {
                    if let Some(c) = t.at(a, x) { used |= 1 << c; }
                    if let Some(c) = t.at(x, b) { used |= 1 << c; }
                }
                let free = full & !used;
                if free.count_ones() == 1 {
                    t.g[a * n + b] = Some(free.trailing_zeros() as usize);
                    filled += 1;
                    changed = true;
                }
            }
        }
        if !changed {
            return (t, filled);
        }
    }
}

fn subgroups(t: &Table) -> Vec<Vec<usize>> {
    let mut found: Vec<Vec<usize>> = Vec::new();
    let add = |s: Vec<usize>, found: &mut Vec<Vec<usize>>| if !found.contains(&s) { found.push(s); true } else { false };
    for a in 0..t.n {
        add(t.closure(&[a]), &mut found);
    }
    loop {
        let mut grew = false;
        let now = found.clone();
        for i in 0..now.len() {
            for j in i + 1..now.len() {
                let joined: Vec<usize> = now[i].iter().chain(now[j].iter()).copied().collect();
                grew |= add(t.closure(&joined), &mut found);
            }
        }
        if !grew {
            break;
        }
    }
    found.sort_by(|x, y| x.len().cmp(&y.len()).then(x.cmp(y)));
    found
}

fn ints(values: &[usize]) -> Array {
    values.iter().map(|&v| Dynamic::from_int(v as INT)).collect()
}

fn index_arg(ctx: &NativeCallContext, caller: &str, value: INT, what: &str) -> R<usize> {
    usize::try_from(value).map_err(|_| fail(ctx, caller, format!("{} should be a whole number of at least 0, got {}", what, value)))
}

fn symbol_arg(ctx: &NativeCallContext, caller: &str, t: &Table, a: INT) -> R<usize> {
    match usize::try_from(a) {
        Ok(a) if a < t.n => Ok(a),
        _ => Err(fail(ctx, caller, format!("{} isn't a symbol of the table's base {}", a, t.n))),
    }
}

impl ValueKind for OperationTable {
    fn name(&self) -> &'static str {
        "OperationTable"
    }

    fn module(&self) -> Option<&'static str> {
        Some("tables")
    }

    fn schema(&self) -> Schema {
        record(&[
            ("kind", Schema::Kind("OperationTable")),
            ("base", Schema::Int),
            ("order", list(Schema::Int)),
            ("cells", list(list(optional(Schema::Int)))),
        ])
    }

    fn validate(&self, value: &Map) -> Result<(), String> {
        read(value).map(|_| ())
    }

    fn kernels(&self, module: &mut Module) {
        fn table(ctx: &NativeCallContext, caller: &str, value: Map) -> R<Table> {
            checked(&Dynamic::from_map(value)).map_err(|e| fail(ctx, caller, e))
        }
        fn group(ctx: &NativeCallContext, caller: &str, value: Map) -> R<Table> {
            let t = table(ctx, caller, value)?;
            t.group(caller).map_err(|e| fail(ctx, caller, e))?;
            Ok(t)
        }
        module.set_native_fn("cyclic", |ctx: NativeCallContext, n: INT| -> R<Map> {
            let n = index_arg(&ctx, "tables::cyclic", n, "n")?;
            cyclic(n).map(|t| t.value()).map_err(|e| fail(&ctx, "tables::cyclic", e))
        });
        module.set_native_fn("units", |ctx: NativeCallContext, m: INT| -> R<Map> {
            let m = index_arg(&ctx, "tables::units", m, "m")?;
            units(m).map(|t| t.value()).map_err(|e| fail(&ctx, "tables::units", e))
        });
        module.set_native_fn("dihedral", |ctx: NativeCallContext, k: INT| -> R<Map> {
            let k = index_arg(&ctx, "tables::dihedral", k, "k")?;
            dihedral(k).map(|t| t.value()).map_err(|e| fail(&ctx, "tables::dihedral", e))
        });
        module.set_native_fn("relabel", |ctx: NativeCallContext, t: Map, sigma: Array| -> R<Map> {
            let t = table(&ctx, "tables::relabel", t)?;
            let sigma = sigma.iter().enumerate().map(|(i, s)| read_index(s, &format!("the relabelling[{}]", i))).collect::<Result<Vec<_>, _>>()
                .map_err(|e| fail(&ctx, "tables::relabel", e))?;
            relabel(&t, &sigma).map(|t| t.value()).map_err(|e| fail(&ctx, "tables::relabel", e))
        });
        module.set_native_fn("blank", |ctx: NativeCallContext, t: Map, cells: Array| -> R<Map> {
            let mut t = table(&ctx, "tables::blank", t)?;
            let n = t.n;
            for (k, cell) in cells.iter().enumerate() {
                let rc = cell.read_lock::<Array>().filter(|rc| rc.len() == 2)
                    .and_then(|rc| Some((rc[0].as_int().ok()?, rc[1].as_int().ok()?)))
                    .filter(|&(r, c)| r >= 0 && c >= 0 && (r as usize) < n && (c as usize) < n)
                    .ok_or_else(|| fail(&ctx, "tables::blank", format!("cells[{}] should be [row, column], each 0 to {}", k, n - 1)))?;
                let (a, b) = (t.order[rc.0 as usize], t.order[rc.1 as usize]);
                t.g[a * n + b] = None;
            }
            Ok(t.value())
        });
        module.set_native_fn("identity", |ctx: NativeCallContext, t: Map| -> R<INT> {
            Ok(group(&ctx, "tables::identity", t)?.identity().unwrap() as INT)
        });
        module.set_native_fn("inverse", |ctx: NativeCallContext, t: Map, a: INT| -> R<INT> {
            let t = group(&ctx, "tables::inverse", t)?;
            let a = symbol_arg(&ctx, "tables::inverse", &t, a)?;
            let e = t.identity().unwrap();
            Ok((0..t.n).find(|&b| t.at(a, b) == Some(e)).unwrap() as INT)
        });
        module.set_native_fn("order", |ctx: NativeCallContext, t: Map, a: INT| -> R<INT> {
            let t = group(&ctx, "tables::order", t)?;
            let a = symbol_arg(&ctx, "tables::order", &t, a)?;
            Ok(t.powers(a, t.identity().unwrap()).len() as INT)
        });
        module.set_native_fn("is_group", |ctx: NativeCallContext, t: Map| -> R<bool> {
            Ok(table(&ctx, "tables::is_group", t)?.group_fault().is_none())
        });
        module.set_native_fn("is_commutative", |ctx: NativeCallContext, t: Map| -> R<bool> {
            let t = table(&ctx, "tables::is_commutative", t)?;
            Ok((0..t.n).all(|a| (0..t.n).all(|b| t.at(a, b).is_none() || t.at(b, a).is_none() || t.at(a, b) == t.at(b, a))))
        });
        module.set_native_fn("is_latin", |ctx: NativeCallContext, t: Map| -> R<bool> {
            Ok(table(&ctx, "tables::is_latin", t)?.is_latin())
        });
        module.set_native_fn("generators", |ctx: NativeCallContext, t: Map| -> R<Array> {
            let t = group(&ctx, "tables::generators", t)?;
            let e = t.identity().unwrap();
            Ok(ints(&(0..t.n).filter(|&a| t.powers(a, e).len() == t.n).collect::<Vec<_>>()))
        });
        module.set_native_fn("subgroups", |ctx: NativeCallContext, t: Map| -> R<Array> {
            let t = group(&ctx, "tables::subgroups", t)?;
            if t.n > MOST_SUBGROUPS {
                return Err(fail(&ctx, "tables::subgroups", format!("a table of {} symbols has too many subgroups to search; {} at most", t.n, MOST_SUBGROUPS)));
            }
            Ok(subgroups(&t).iter().map(|s| Dynamic::from_array(ints(s))).collect())
        });
        fn completions_kernel(ctx: &NativeCallContext, t: Map, options: &Map) -> R<Array> {
            let caller = "tables::completions";
            let given = Options::new(options, &["limit"]).map_err(|e| fail(ctx, caller, e))?;
            let limit = given.index("limit", 2).map_err(|e| fail(ctx, caller, e))?;
            let t = table(ctx, caller, t)?;
            let found = completions(&t, limit).map_err(|e| fail(ctx, caller, e))?;
            Ok(found.iter().map(|t| Dynamic::from_map(t.value())).collect())
        }
        module.set_native_fn("completions", |ctx: NativeCallContext, t: Map| -> R<Array> {
            completions_kernel(&ctx, t, &Map::new())
        });
        module.set_native_fn("completions", |ctx: NativeCallContext, t: Map, options: Map| -> R<Array> {
            completions_kernel(&ctx, t, &options)
        });
        module.set_native_fn("forced", |ctx: NativeCallContext, t: Map| -> R<Map> {
            let t = table(&ctx, "tables::forced", t)?;
            let (filled, count) = forced(&t);
            let mut out = Map::new();
            out.insert("table".into(), Dynamic::from_map(filled.value()));
            out.insert("filled".into(), Dynamic::from_int(count as INT));
            Ok(out)
        });
    }

    /// The grid, its headers along the top and down the side, each cell's
    /// symbol, blanks empty.
    fn sketch(&self, value: &Map) -> Option<Sketch> {
        let t = read(value).ok()?;
        let n = t.n as f32;
        let mut grid = StrokePath::new();
        for k in 0..=t.n + 1 {
            let k = k as f32;
            grid.append(StrokePath::line(Vec2::new(0.0, k), Vec2::new(n + 1.0, k)));
            grid.append(StrokePath::line(Vec2::new(k, 0.0), Vec2::new(k, n + 1.0)));
        }
        let mut labels = Vec::new();
        let middle = |col: usize, row: usize| Vec2::new(col as f32 + 0.5, row as f32 + 0.5);
        labels.push(Label { at: middle(0, 0), text: "·".into() });
        for (i, &a) in t.order.iter().enumerate() {
            labels.push(Label { at: middle(i + 1, 0), text: a.to_string() });
            labels.push(Label { at: middle(0, i + 1), text: a.to_string() });
            for (j, &b) in t.order.iter().enumerate() {
                if let Some(c) = t.at(a, b) {
                    labels.push(Label { at: middle(j + 1, i + 1), text: c.to_string() });
                }
            }
        }
        Some(Sketch { parts: vec![("grid".into(), grid)], labels, label_size: 0.5 })
    }

    fn example(&self) -> Option<&'static str> {
        Some(r#"tables::blank(tables::cyclic(5), [[1, 2], [3, 3]])"#)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn engine() -> rhai::Engine {
        let mut engine = rhai::Engine::new();
        super::super::register(&mut engine, |_, _| {});
        engine
    }

    fn eval(script: &str) -> Result<Dynamic, String> {
        engine().eval::<Dynamic>(script).map_err(|e| e.to_string())
    }

    #[test]
    fn the_builders_give_groups() {
        for n in 2..=27 {
            assert_eq!(cyclic(n).unwrap().group_fault(), None, "cyclic {}", n);
        }
        for m in 3..=40 {
            if let Ok(t) = units(m) {
                assert_eq!(t.group_fault(), None, "units {}", m);
            }
        }
        for k in 2..=13 {
            let t = dihedral(k).unwrap();
            assert_eq!(t.group_fault(), None, "dihedral {}", k);
            assert_eq!(t.identity(), Some(0));
            // f·r·f = r⁻¹, and k > 2 isn't commutative
            let (r, f) = (1, k);
            assert_eq!(t.at(t.at(f, r).unwrap(), f), Some(k - 1));
            assert_eq!(k == 2, (0..2 * k).all(|a| (0..2 * k).all(|b| t.at(a, b) == t.at(b, a))));
        }
        assert!(units(30).unwrap().n == 8 && units(2).is_err() && dihedral(14).is_err());
    }

    #[test]
    fn relabelled_tables_keep_their_shape() {
        let t = dihedral(3).unwrap();
        let sigma = [4, 2, 0, 5, 1, 3];
        let r = relabel(&t, &sigma).unwrap();
        assert_eq!(r.group_fault(), None);
        assert_eq!(r.identity(), Some(4));
        assert_eq!(r.order, (0..6).collect::<Vec<_>>());
        for a in 0..6 {
            for b in 0..6 {
                assert_eq!(r.at(sigma[a], sigma[b]), t.at(a, b).map(|c| sigma[c]));
            }
        }
        assert!(relabel(&t, &[0, 0, 1, 2, 3, 4]).is_err());
    }

    #[test]
    fn completions_are_found_and_counted() {
        let t = cyclic(5).unwrap();
        // A full group has one completion, itself.
        assert_eq!(completions(&t, 5).unwrap(), vec![t.clone()]);
        // One blank is filled by its row.
        let mut one = t.clone();
        one.g[7] = None;
        assert_eq!(completions(&one, 5).unwrap(), vec![t.clone()]);
        // Blank everything: every group of order 4 on four labels.
        let mut empty = cyclic(4).unwrap();
        empty.g = vec![None; 16];
        let all = completions(&empty, 100).unwrap();
        assert_eq!(all.len(), 16, "4! labellings: 12 of Z4 (2 automorphisms) and 4 of the Klein group (6)");
        assert!(all.iter().all(|t| t.group_fault().is_none()));
        // A table not latin has none.
        let mut bad = t.clone();
        bad.g[1] = Some(0);
        assert!(completions(&bad, 5).unwrap().is_empty());
        assert!(completions(&cyclic(13).unwrap(), 2).unwrap_err().contains("12 at most"));
    }

    #[test]
    fn forcing_fills_what_the_rows_and_columns_leave() {
        let t = cyclic(6).unwrap();
        let mut holes = t.clone();
        for cell in [0, 7, 14, 21] {
            holes.g[cell] = None;
        }
        let (filled, count) = forced(&holes);
        assert_eq!((filled, count), (t, 4));
    }

    #[test]
    fn scripts_build_and_read_tables() {
        let script = r#"
            let d = tables::dihedral(4);
            if !tables::is_group(d) || tables::is_commutative(d) { throw "D4"; }
            if tables::identity(d) != 0 || tables::inverse(d, 1) != 3 || tables::order(d, 1) != 4 || tables::order(d, 4) != 2 { throw "parts"; }
            if tables::generators(tables::cyclic(6)) != [1, 5] { throw "generators"; }
            if tables::subgroups(tables::cyclic(6)).len() != 4 { throw "subgroups"; }
            if tables::subgroups(d).len() != 10 { throw "D4 has ten subgroups"; }
            let holes = tables::blank(tables::units(7), [[0, 0], [2, 3], [5, 5]]);
            if tables::is_latin(holes) != true || tables::is_group(holes) { throw "blanks"; }
            let done = tables::completions(holes);
            if done.len() != 1 || done[0] != tables::units(7) { throw `completions: ${done.len()}`; }
            let f = tables::forced(holes);
            if f.filled != 3 { throw "forced"; }
            tables::relabel(tables::cyclic(3), [2, 0, 1]).cells
        "#;
        assert_eq!(eval(script).unwrap().to_string(), "[[1, 2, 0], [2, 0, 1], [0, 1, 2]]");
        for (script, expected) in [
            ("tables::identity(tables::blank(tables::cyclic(3), [[0, 0]]))", "tables::identity: the table isn't a group: it has 1 blank cells"),
            ("tables::inverse(tables::cyclic(3), 3)", "tables::inverse: 3 isn't a symbol of the table's base 3"),
            ("tables::cyclic(1)", "tables::cyclic: the base should be from 2 to 27, got 1"),
            ("tables::blank(tables::cyclic(3), [[0, 5]])", "tables::blank: cells[0] should be [row, column], each 0 to 2"),
            ("tables::completions(tables::cyclic(3), #{ most: 2 })", "tables::completions: unknown option 'most'"),
            (r#"tables::is_group(#{ kind: "OperationTable", base: 2, order: [0, 0], cells: [[0, 1], [1, 0]] })"#, "order has 0 twice"),
            (r#"tables::is_group(#{ kind: "OperationTable", base: 2, order: [0, 1], cells: [[0, 1], [1, 2]] })"#, "cells[1][1] is 2, outside base 2"),
        ] {
            let err = eval(script).unwrap_err();
            assert!(err.contains(expected), "{}: {}", script, err);
        }
        let not_group = Table::full(3, |a, b| (a + 2 * b) % 3);
        assert!(not_group.group_fault().unwrap().contains("·"));
    }
}
