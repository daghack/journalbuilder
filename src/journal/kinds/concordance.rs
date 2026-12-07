//! Concordance: a logic grid. Things of a few facets (signs, names,
//! associations) stand in a row of places, one of each facet to a place,
//! and clues tie them: which is which, which stands before which. Facet 0
//! is the places themselves, so "the sign ◇ stands third" is the sign ◇
//! being the same as place 2.
//!
//! ```rhai
//! #{ kind: "Concordance", size: 3, facets: ["place", "sign", "name"],
//!    clues: [#{ clue: "same", items: [[1, 0], [2, 2]] },         // sign 0 is name 2
//!            #{ clue: "before", items: [[2, 2], [1, 1]] }] }     // name 2 stands before sign 1
//! ```
//!
//! An item is `[facet, value]`. The clues: `same` (a is b), `differ` (a
//! isn't b), `before` (a stands somewhere before b), `next_to` (a and b
//! stand side by side), `right_after` (b stands just after a), and
//! `either` (a is b or c, b and c of one facet). same and differ tie
//! items of two facets; the ordering clues items other than places.
//!
//! A solution is a list per facet of what stands at each place, place 0's
//! first; facet 0's is 0, 1, 2, ... `concordance::solve(c[, #{ limit }])`
//! finds them (at most `limit`, 2 unless given), `concordance::make(
//! solution[, #{ facets, kinds, seed, spare }])` the clues for one: true
//! clues added in an order the seed shuffles until one solution is left,
//! then each that can go taken away, then `spare` more.

use rand::seq::SliceRandom;
use rand::SeedableRng;
use rhai::{Array, Dynamic, Map, Module, NativeCallContext, INT};

use super::schema::{list, record, Schema};
use super::{fail, field, read_index, Label, Options, Sketch, ValueKind};

pub struct Concordance;

/// The kinds of clue.
pub const CLUES: [&str; 6] = ["same", "differ", "before", "next_to", "right_after", "either"];

/// The most places, and the most facets, places included: what the
/// solver proves unique in a moment.
const MOST_PLACES: usize = 12;
const MOST_FACETS: usize = 5;

type Item = (usize, usize);

#[derive(Clone, Debug, PartialEq)]
pub struct Clue {
    pub kind: usize,
    pub items: Vec<Item>,
}

impl Clue {
    fn name(&self) -> &'static str {
        CLUES[self.kind]
    }

    /// Whether it holds where each item stands (`at` gives an item's place).
    fn holds(&self, at: impl Fn(Item) -> usize) -> bool {
        let p: Vec<usize> = self.items.iter().map(|i| at(*i)).collect();
        match self.name() {
            "same" => p[0] == p[1],
            "differ" => p[0] != p[1],
            "before" => p[0] < p[1],
            "next_to" => p[0].abs_diff(p[1]) == 1,
            "right_after" => p[1] == p[0] + 1,
            _ => p[0] == p[1] || p[0] == p[2],
        }
    }

    fn value(&self) -> Dynamic {
        let mut map = Map::new();
        map.insert("clue".into(), self.name().into());
        map.insert("items".into(), Dynamic::from_array(self.items.iter()
            .map(|(f, v)| Dynamic::from_array(vec![Dynamic::from_int(*f as INT), Dynamic::from_int(*v as INT)])).collect()));
        Dynamic::from_map(map)
    }
}

/// A good Concordance's parts.
pub struct Grid {
    pub size: usize,
    pub facets: Vec<String>,
    pub clues: Vec<Clue>,
}

fn read_clue(value: &Dynamic, size: usize, facets: usize, at: &str) -> Result<Clue, String> {
    let map = value.read_lock::<Map>().ok_or_else(|| format!("{} should be a clue map", at))?;
    let name = field(&map, "clue").clone().into_string().map_err(|_| format!("{}.clue should be a string", at))?;
    let kind = CLUES.iter().position(|c| *c == name)
        .ok_or_else(|| format!("{}.clue '{}' isn't a clue; clues are {}", at, name, CLUES.join(", ")))?;
    let items: Vec<Item> = field(&map, "items").read_lock::<Array>().ok_or_else(|| format!("{}.items should be an array", at))?
        .iter().enumerate().map(|(k, item)| {
            let what = format!("{}.items[{}]", at, k);
            let fv = item.read_lock::<Array>().filter(|a| a.len() == 2).ok_or_else(|| format!("{} should be [facet, value]", what))?;
            let f = read_index(&fv[0], &what)?;
            let v = read_index(&fv[1], &what)?;
            if f >= facets {
                return Err(format!("{} is of facet {}, but there are {}", what, f, facets));
            }
            if v >= size {
                return Err(format!("{} is value {} of facet {}, but there are {} places", what, v, f, size));
            }
            Ok((f, v))
        }).collect::<Result<_, String>>()?;
    let wanted = if name == "either" { 3 } else { 2 };
    if items.len() != wanted {
        return Err(format!("{} ({}) should have {} items, got {}", at, name, wanted, items.len()));
    }
    match name.as_str() {
        "same" | "differ" if items[0].0 == items[1].0 => {
            Err(format!("{} ({}) ties two of facet {}: a clue of which is which ties two facets", at, name, items[0].0))
        }
        "before" | "next_to" | "right_after" if items.iter().any(|i| i.0 == 0) => {
            Err(format!("{} ({}) is of a place: places are where things stand, not what stands", at, name))
        }
        "before" | "next_to" | "right_after" if items[0] == items[1] => Err(format!("{} ({}) ties an item to itself", at, name)),
        "either" if items[1].0 != items[2].0 || items[1].1 == items[2].1 || items[0].0 == items[1].0 => {
            Err(format!("{} (either) should be an item, then two others of one other facet", at))
        }
        _ => Ok(Clue { kind, items }),
    }
}

/// A Concordance's parts, checked.
pub fn read(value: &Map) -> Result<Grid, String> {
    let size = read_index(field(value, "size"), "size")?;
    if !(2..=MOST_PLACES).contains(&size) {
        return Err(format!("size should be 2 to {} places, got {}", MOST_PLACES, size));
    }
    let facets: Vec<String> = field(value, "facets").read_lock::<Array>().ok_or("facets should be an array of names")?
        .iter().map(|f| f.clone().into_string().map_err(|_| "facets should be names".to_string())).collect::<Result<_, _>>()?;
    if !(2..=MOST_FACETS).contains(&facets.len()) {
        return Err(format!("facets should be 2 to {} names, the places' first, got {}", MOST_FACETS, facets.len()));
    }
    let clues = field(value, "clues").read_lock::<Array>().ok_or("clues should be an array")?
        .iter().enumerate().map(|(k, c)| read_clue(c, size, facets.len(), &format!("clues[{}]", k))).collect::<Result<_, _>>()?;
    Ok(Grid { size, facets, clues })
}

/// The Concordance value of these parts.
pub fn value(size: usize, facets: &[String], clues: &[Clue]) -> Map {
    let mut map = Map::new();
    map.insert("kind".into(), "Concordance".into());
    map.insert("size".into(), Dynamic::from_int(size as INT));
    map.insert("facets".into(), Dynamic::from_array(facets.iter().map(|f| f.as_str().into()).collect()));
    map.insert("clues".into(), Dynamic::from_array(clues.iter().map(|c| c.value()).collect()));
    map
}

// ---- the solver ----

/// Where each item stands, a facet's values each in a place of its own,
/// as many as `limit`. A solution here is `at[f][v]`, the place of value v
/// of facet f.
pub fn solve(size: usize, facets: usize, clues: &[Clue], limit: usize) -> Vec<Vec<Vec<usize>>> {
    const OPEN: usize = usize::MAX;
    let mut at: Vec<Vec<usize>> = (0..facets).map(|f| if f == 0 { (0..size).collect() } else { vec![OPEN; size] }).collect();
    let mut taken: Vec<Vec<bool>> = (0..facets).map(|f| vec![f == 0; size]).collect();
    // The unknowns, those clues tie most first; each with the clues to
    // check when it's set, those whose items it completes.
    let mut vars: Vec<Item> = (1..facets).flat_map(|f| (0..size).map(move |v| (f, v))).collect();
    let mentions = |i: &Item| clues.iter().filter(|c| c.items.contains(i)).count();
    vars.sort_by_key(|i| std::cmp::Reverse(mentions(i)));
    let order: Vec<usize> = {
        let mut rank = vec![vec![0; size]; facets];
        for (k, (f, v)) in vars.iter().enumerate() { rank[*f][*v] = k + 1; }
        clues.iter().map(|c| c.items.iter().map(|(f, v)| rank[*f][*v]).max().unwrap_or(0)).collect()
    };
    let checks: Vec<Vec<usize>> = (0..vars.len()).map(|k| (0..clues.len()).filter(|c| order[*c] == k + 1).collect()).collect();
    let before: Vec<usize> = (0..clues.len()).filter(|c| order[*c] == 0).collect();
    let mut found = Vec::new();
    if !before.iter().all(|c| clues[*c].holds(|(f, v)| at[f][v])) {
        return found;
    }
    fn go(k: usize, vars: &[Item], checks: &[Vec<usize>], clues: &[Clue], at: &mut Vec<Vec<usize>>, taken: &mut Vec<Vec<bool>>,
          found: &mut Vec<Vec<Vec<usize>>>, limit: usize) {
        if found.len() >= limit {
            return;
        }
        if k == vars.len() {
            found.push(at.clone());
            return;
        }
        let (f, v) = vars[k];
        for p in 0..at[0].len() {
            if taken[f][p] {
                continue;
            }
            at[f][v] = p;
            if checks[k].iter().all(|c| clues[*c].holds(|(g, w)| at[g][w])) {
                taken[f][p] = true;
                go(k + 1, vars, checks, clues, at, taken, found, limit);
                taken[f][p] = false;
            }
            at[f][v] = usize::MAX;
            if found.len() >= limit {
                return;
            }
        }
    }
    go(0, &vars, &checks, clues, &mut at, &mut taken, &mut found, limit);
    found
}

/// A solution as what stands at each place: `rows[f][p]`.
fn by_place(at: &[Vec<usize>]) -> Vec<Vec<usize>> {
    at.iter().map(|places| {
        let mut row = vec![0; places.len()];
        for (v, p) in places.iter().enumerate() { row[*p] = v; }
        row
    }).collect()
}

/// Every true clue of the kinds given, in a fixed order.
fn pool(at: &[Vec<usize>], kinds: &[usize]) -> Vec<Clue> {
    let facets = at.len();
    let size = at[0].len();
    let items: Vec<Item> = (0..facets).flat_map(|f| (0..size).map(move |v| (f, v))).collect();
    let things: Vec<Item> = items.iter().copied().filter(|i| i.0 > 0).collect();
    let place = |i: Item| at[i.0][i.1];
    let mut out = Vec::new();
    for &kind in kinds {
        match CLUES[kind] {
            "same" | "differ" => for a in &items {
                for b in &items {
                    if a.0 < b.0 && (place(*a) == place(*b)) == (CLUES[kind] == "same") {
                        out.push(Clue { kind, items: vec![*a, *b] });
                    }
                }
            },
            "either" => for a in &things {
                for g in 0..facets {
                    if g == a.0 {
                        continue;
                    }
                    let b = (g, (0..size).find(|w| at[g][*w] == place(*a)).expect("a value at every place"));
                    for w in 0..size {
                        if w != b.1 {
                            // b and c in a fixed order, whichever true.
                            let (x, y) = if b.1 < w { (b, (g, w)) } else { ((g, w), b) };
                            out.push(Clue { kind, items: vec![*a, x, y] });
                        }
                    }
                }
            },
            name => for a in &things {
                for b in &things {
                    let c = Clue { kind, items: vec![*a, *b] };
                    let tied = a != b && (name != "next_to" || a < b);
                    if tied && c.holds(place) {
                        out.push(c);
                    }
                }
            },
        }
    }
    out
}

/// Clues for a solution (`at[f][v]`): see the module's comment.
pub fn make(at: &[Vec<usize>], kinds: &[usize], seed: i64, spare: usize) -> Result<Vec<Clue>, String> {
    let size = at[0].len();
    let facets = at.len();
    let mut pool = pool(at, kinds);
    pool.shuffle(&mut rand::rngs::StdRng::seed_from_u64(seed as u64));
    let mut kept: Vec<Clue> = Vec::new();
    let mut rest = Vec::new();
    let mut alone = false;
    for c in pool {
        if alone {
            rest.push(c);
            continue;
        }
        kept.push(c);
        alone = solve(size, facets, &kept, 2).len() == 1;
    }
    if !alone {
        let names: Vec<&str> = kinds.iter().map(|k| CLUES[*k]).collect();
        return Err(format!("every true {} clue together leaves more than one solution; allow other kinds", names.join(", ")));
    }
    let mut k = 0;
    while k < kept.len() {
        let without: Vec<Clue> = kept.iter().enumerate().filter(|(j, _)| *j != k).map(|(_, c)| c.clone()).collect();
        if solve(size, facets, &without, 2).len() == 1 {
            rest.push(kept.remove(k));
        } else {
            k += 1;
        }
    }
    kept.extend(rest.into_iter().take(spare));
    Ok(kept)
}

impl ValueKind for Concordance {
    fn name(&self) -> &'static str {
        "Concordance"
    }

    fn module(&self) -> Option<&'static str> {
        Some("concordance")
    }

    fn schema(&self) -> Schema {
        record(&[
            ("kind", Schema::Kind("Concordance")),
            ("size", Schema::Int),
            ("facets", list(Schema::Text)),
            ("clues", list(record(&[("clue", Schema::Text), ("items", list(list(Schema::Int)))]))),
        ])
    }

    fn validate(&self, value: &Map) -> Result<(), String> {
        read(value).map(|_| ())
    }

    fn kernels(&self, module: &mut Module) {
        module.set_native_fn("solve", |ctx: NativeCallContext, c: Map| -> Result<Array, Box<rhai::EvalAltResult>> {
            solve_kernel(&ctx, &c, &Map::new())
        });
        module.set_native_fn("solve", |ctx: NativeCallContext, c: Map, options: Map| -> Result<Array, Box<rhai::EvalAltResult>> {
            solve_kernel(&ctx, &c, &options)
        });
        module.set_native_fn("make", |ctx: NativeCallContext, solution: Array| -> Result<Map, Box<rhai::EvalAltResult>> {
            make_kernel(&ctx, &solution, &Map::new())
        });
        module.set_native_fn("make", |ctx: NativeCallContext, solution: Array, options: Map| -> Result<Map, Box<rhai::EvalAltResult>> {
            make_kernel(&ctx, &solution, &options)
        });
    }

    /// A line per clue: "sign 0 = name 2", "name 2 < sign 1".
    fn sketch(&self, value: &Map) -> Option<Sketch> {
        let grid = read(value).ok()?;
        let item = |(f, v): Item| format!("{} {}", grid.facets[f], v);
        let labels = grid.clues.iter().enumerate().map(|(k, c)| {
            let i = &c.items;
            let text = match c.name() {
                "same" => format!("{} = {}", item(i[0]), item(i[1])),
                "differ" => format!("{} ≠ {}", item(i[0]), item(i[1])),
                "before" => format!("{} < {}", item(i[0]), item(i[1])),
                "next_to" => format!("{} beside {}", item(i[0]), item(i[1])),
                "right_after" => format!("{} then {}", item(i[0]), item(i[1])),
                _ => format!("{} = {} or {}", item(i[0]), item(i[1]), item(i[2])),
            };
            Label { at: parry2d::math::Vec2::new(0.0, k as f32 * 1.4), text }
        }).collect();
        Some(Sketch { parts: Vec::new(), labels, label_size: 1.0 })
    }

    fn example(&self) -> Option<&'static str> {
        Some(r#"concordance::make([[0, 1, 2], [2, 0, 1], [1, 2, 0]], #{ facets: ["place", "sign", "name"] })"#)
    }
}

fn checked(c: &Map) -> Result<Grid, String> {
    let value = Dynamic::from_map(c.clone());
    super::check(&Concordance, &value).map_err(|e| format!("a bad Concordance: {}", e))?;
    read(c)
}

/// `concordance::solve(c[, #{ limit }])`: its solutions, as what stands at
/// each place, facet by facet.
fn solve_kernel(ctx: &NativeCallContext, c: &Map, options: &Map) -> Result<Array, Box<rhai::EvalAltResult>> {
    let err = |m: String| fail(ctx, "concordance::solve", m);
    let limit = Options::new(options, &["limit"]).and_then(|o| o.index("limit", 2)).map_err(err)?;
    if limit == 0 {
        return Err(err("'limit' should be at least 1".into()));
    }
    let grid = checked(c).map_err(err)?;
    Ok(solve(grid.size, grid.facets.len(), &grid.clues, limit).iter().map(|at| {
        Dynamic::from_array(by_place(at).into_iter()
            .map(|row| Dynamic::from_array(row.into_iter().map(|v| Dynamic::from_int(v as INT)).collect())).collect())
    }).collect())
}

/// `concordance::make(solution[, #{ facets, kinds, seed, spare }])`.
fn make_kernel(ctx: &NativeCallContext, solution: &Array, options: &Map) -> Result<Map, Box<rhai::EvalAltResult>> {
    let err = |m: String| fail(ctx, "concordance::make", m);
    let o = Options::new(options, &["facets", "kinds", "seed", "spare"]).map_err(err)?;
    let rows: Vec<Vec<usize>> = solution.iter().enumerate().map(|(f, row)| {
        row.read_lock::<Array>().ok_or_else(|| format!("solution[{}] should be an array, what stands at each place", f))?
            .iter().map(|v| read_index(v, &format!("solution[{}]", f))).collect::<Result<Vec<_>, _>>()
    }).collect::<Result<_, String>>().map_err(err)?;
    let facets = rows.len();
    if !(2..=MOST_FACETS).contains(&facets) {
        return Err(err(format!("a solution has 2 to {} facets, the places' first, got {}", MOST_FACETS, facets)));
    }
    let size = rows[0].len();
    if !(2..=MOST_PLACES).contains(&size) {
        return Err(err(format!("a solution has 2 to {} places, got {}", MOST_PLACES, size)));
    }
    for (f, row) in rows.iter().enumerate() {
        let mut sorted = row.clone();
        sorted.sort();
        if sorted != (0..size).collect::<Vec<_>>() {
            return Err(err(format!("solution[{}] should hold each of 0 to {} once, got {:?}", f, size - 1, row)));
        }
    }
    if rows[0] != (0..size).collect::<Vec<_>>() {
        return Err(err(format!("solution[0] is the places, 0 to {} in order, got {:?}", size - 1, rows[0])));
    }
    let names: Vec<String> = match options.get("facets") {
        None => ["place", "sign", "name", "association", "colour"][..facets].iter().map(|s| s.to_string()).collect(),
        Some(f) => f.read_lock::<Array>().ok_or_else(|| err("'facets' should be an array of names".into()))?
            .iter().map(|n| n.clone().into_string().map_err(|_| err("'facets' should be names".into()))).collect::<Result<_, _>>()?,
    };
    if names.len() != facets {
        return Err(err(format!("'facets' names {}, the solution has {}", names.len(), facets)));
    }
    let kinds: Vec<usize> = match options.get("kinds") {
        None => (0..CLUES.len()).collect(),
        Some(k) => k.read_lock::<Array>().ok_or_else(|| err("'kinds' should be an array of clues".into()))?.iter().map(|k| {
            let name = k.clone().into_string().unwrap_or_default();
            CLUES.iter().position(|c| *c == name).ok_or_else(|| err(format!("'{}' isn't a clue; clues are {}", name, CLUES.join(", "))))
        }).collect::<Result<_, _>>()?,
    };
    if kinds.is_empty() {
        return Err(err("'kinds' needs at least one clue".into()));
    }
    let seed = match options.get("seed") {
        None => 0,
        Some(s) => s.as_int().map_err(|_| err("'seed' should be a whole number".into()))?,
    };
    let spare = o.index("spare", 0).map_err(err)?;
    // What stands at each place, as where each thing stands.
    let at: Vec<Vec<usize>> = rows.iter().map(|row| {
        let mut places = vec![0; size];
        for (p, v) in row.iter().enumerate() { places[*v] = p; }
        places
    }).collect();
    let clues = make(&at, &kinds, seed, spare).map_err(err)?;
    Ok(value(size, &names, &clues))
}

#[cfg(test)]
mod tests {
    use super::*;

    fn at_of(rows: &[Vec<usize>]) -> Vec<Vec<usize>> {
        rows.iter().map(|row| {
            let mut places = vec![0; row.len()];
            for (p, v) in row.iter().enumerate() { places[*v] = p; }
            places
        }).collect()
    }

    #[test]
    fn made_clues_leave_one_solution_and_none_can_go() {
        let rows = vec![vec![0, 1, 2, 3, 4, 5], vec![3, 0, 5, 1, 4, 2], vec![2, 4, 0, 5, 3, 1], vec![1, 5, 3, 0, 2, 4]];
        let at = at_of(&rows);
        for seed in 0..4 {
            let clues = make(&at, &(0..CLUES.len()).collect::<Vec<_>>(), seed, 0).unwrap();
            let found = solve(6, 4, &clues, 2);
            assert_eq!(found, vec![at.clone()]);
            for k in 0..clues.len() {
                let without: Vec<Clue> = clues.iter().enumerate().filter(|(j, _)| *j != k).map(|(_, c)| c.clone()).collect();
                assert!(solve(6, 4, &without, 2).len() > 1, "clue {} could go", k);
            }
            assert!(clues.iter().all(|c| c.holds(|(f, v)| at[f][v])));
        }
        let more = make(&at, &[0, 2], 1, 3).unwrap();
        assert!(more.iter().all(|c| c.holds(|(f, v)| at[f][v])));
        assert_eq!(more.len(), make(&at, &[0, 2], 1, 0).unwrap().len() + 3);
    }

    #[test]
    fn the_solver_counts_to_its_limit() {
        // No clues: 3! ways for each of two facets.
        assert_eq!(solve(3, 3, &[], 100).len(), 36);
        assert_eq!(solve(3, 3, &[], 5).len(), 5);
        let same = Clue { kind: 0, items: vec![(1, 0), (0, 2)] };
        assert_eq!(solve(3, 2, &[same], 100).len(), 2);
    }

    #[test]
    fn bad_clues_are_named() {
        let bad = |clue: &str, wanted: &str| {
            let mut engine = rhai::Engine::new();
            super::super::register(&mut engine, |_, _| {});
            let e = engine.eval::<Array>(&format!(r#"concordance::solve(#{{ kind: "Concordance", size: 3, facets: ["place", "sign"], clues: [{}] }})"#, clue))
                .unwrap_err().to_string();
            assert!(e.contains(wanted), "{} should say {}", e, wanted);
        };
        bad(r#"#{ clue: "loves", items: [[1, 0], [1, 1]] }"#, "isn't a clue");
        bad(r#"#{ clue: "same", items: [[1, 0], [1, 1]] }"#, "ties two facets");
        bad(r#"#{ clue: "before", items: [[0, 0], [1, 1]] }"#, "is of a place");
        bad(r#"#{ clue: "same", items: [[1, 0], [2, 1]] }"#, "there are 2");
        bad(r#"#{ clue: "same", items: [[1, 5], [0, 1]] }"#, "3 places");
        bad(r#"#{ clue: "either", items: [[1, 0], [0, 1]] }"#, "should have 3 items");
    }

    #[test]
    fn scripts_make_and_solve() {
        let mut engine = rhai::Engine::new();
        super::super::register(&mut engine, |_, _| {});
        let found: Array = engine.eval(r#"
            let c = concordance::make([[0, 1, 2, 3], [2, 0, 3, 1], [1, 3, 0, 2]], #{ facets: ["place", "sign", "name"], seed: 3 });
            concordance::solve(c, #{ limit: 5 })"#).unwrap();
        assert_eq!(found.len(), 1);
        assert_eq!(format!("{:?}", found[0]), "[[0, 1, 2, 3], [2, 0, 3, 1], [1, 3, 0, 2]]");
        let e = engine.eval::<Map>("concordance::make([[1, 0], [0, 1]])").unwrap_err().to_string();
        assert!(e.contains("the places"), "{}", e);
    }
}
