//! Evidence: what a page shows of a law, for a reader to work out which law
//! it is. A law rearranges a set's symbols, written as a table: `law[x]` is
//! what x becomes.
//!
//! ```rhai
//! #{ kind: "Evidence", base: 7, facts: [
//!     #{ fact: "maps", symbols: [2, 5] },              // 2 becomes 5
//!     #{ fact: "stays", symbols: [6] },                // 6 isn't moved
//!     #{ fact: "swaps", symbols: [1, 4] },             // 1 and 4 change places
//!     #{ fact: "returns", symbols: [3], times: 4 } ] } // the law 4 times over brings 3 back
//! ```
//!
//! A deduction lock shows a law's evidence and the text it coded, never
//! the law: `evidence::choose(law, laws)` picks the facts, the fewest (in
//! a seeded order) that leave `law` the only one of `laws` they fit, and
//! the lock's `candidates` checks with `evidence::fitting` that one law
//! fits what the page shows. The facts are in the order a reader can take
//! them, each ruling more laws out.
//!
//! A law can also be a table of how symbols combine, `law[a][b]` being
//! a·b (an operation table, full), whose facts are `product` [a, b, c]
//! (a·b is c), `identity` [e] (e leaves every symbol as it is), `undoes`
//! [a, b] (a·b is the identity) and `order` [a] with `times` (a, times
//! over, is the identity, and no fewer).

use rand::seq::SliceRandom;
use rand::SeedableRng;
use rhai::{Array, Dynamic, Map, Module, NativeCallContext, INT};

use super::schema::{list, optional, record, Schema};
use super::{fail, field, read_index, Label, Options, Sketch, ValueKind};

pub struct Evidence;

/// The most symbols a law of evidence moves (a symbol set's most).
const MOST: usize = 1024;

/// What a fact can say.
pub const FACT_KINDS: [&str; 10] = ["maps", "stays", "swaps", "returns", "product", "identity", "undoes", "order", "cycle", "class"];

/// The facts a table's law has.
const TABLE_KINDS: [&str; 4] = ["product", "identity", "undoes", "order"];

/// A law: a rearrangement, `law[x]` what x becomes, or a table of how
/// symbols combine, `law[a * n + b]` being a·b.
#[derive(Clone, Debug, PartialEq, Eq, Hash)]
pub enum Law {
    Rearranges(Vec<usize>),
    Combines(usize, Vec<usize>),
}

impl Law {
    pub fn n(&self) -> usize {
        match self {
            Law::Rearranges(l) => l.len(),
            Law::Combines(n, _) => *n,
        }
    }
    fn what(&self) -> &'static str {
        match self {
            Law::Rearranges(_) => "a rearrangement",
            Law::Combines(..) => "a table",
        }
    }
    fn identity(&self) -> Option<usize> {
        let Law::Combines(n, g) = self else { return None };
        (0..*n).find(|&e| (0..*n).all(|x| g[e * n + x] == x && g[x * n + e] == x))
    }
    fn order_of(&self, a: usize) -> Option<usize> {
        let Law::Combines(n, g) = self else { return None };
        let e = self.identity()?;
        let mut p = a;
        for k in 1..=*n {
            if p == e {
                return Some(k);
            }
            p = g[p * n + a];
        }
        None
    }
}

/// One thing the page shows of a law.
#[derive(Clone, Copy, Debug, PartialEq)]
pub enum Fact {
    /// x becomes y.
    Maps(usize, usize),
    /// x isn't moved.
    Stays(usize),
    /// x and y change places.
    Swaps(usize, usize),
    /// The law that many times over brings x back.
    Returns(usize, usize),
    /// a·b is c.
    Product(usize, usize, usize),
    /// e leaves every symbol as it is.
    Identity(usize),
    /// a·b is the identity.
    Undoes(usize, usize),
    /// a, that many times over, is the identity, and no fewer.
    Order(usize, usize),
    /// a becomes b, b becomes c, and c becomes a.
    Cycle(usize, usize, usize),
    /// x is labelled 1 or 0: a law that sorts symbols into two classes,
    /// law[x] being x's.
    Class(usize, usize),
}

impl Fact {
    pub fn kind(&self) -> &'static str {
        match self {
            Fact::Maps(..) => "maps",
            Fact::Stays(_) => "stays",
            Fact::Swaps(..) => "swaps",
            Fact::Returns(..) => "returns",
            Fact::Product(..) => "product",
            Fact::Identity(_) => "identity",
            Fact::Undoes(..) => "undoes",
            Fact::Order(..) => "order",
            Fact::Cycle(..) => "cycle",
            Fact::Class(..) => "class",
        }
    }

    /// Whether it's a fact about a table, rather than a rearrangement.
    pub fn of_tables(&self) -> bool {
        TABLE_KINDS.contains(&self.kind())
    }

    /// The symbols it's about.
    fn symbols(&self) -> Vec<usize> {
        match *self {
            Fact::Maps(x, y) | Fact::Swaps(x, y) | Fact::Undoes(x, y) => vec![x, y],
            Fact::Stays(x) | Fact::Returns(x, _) | Fact::Identity(x) | Fact::Order(x, _) | Fact::Class(x, _) => vec![x],
            Fact::Product(a, b, c) | Fact::Cycle(a, b, c) => vec![a, b, c],
        }
    }

    /// Whether it's true of `law`, whose symbols it must be about; a fact
    /// about the other sort of law is never true.
    pub fn holds(&self, law: &Law) -> bool {
        match (law, *self) {
            (Law::Rearranges(law), Fact::Maps(x, y)) => law[x] == y,
            (Law::Rearranges(law), Fact::Stays(x)) => law[x] == x,
            (Law::Rearranges(law), Fact::Swaps(x, y)) => law[x] == y && law[y] == x,
            (Law::Rearranges(law), Fact::Returns(x, times)) => (0..times).fold(x, |s, _| law[s]) == x,
            (Law::Rearranges(law), Fact::Cycle(a, b, c)) => law[a] == b && law[b] == c && law[c] == a,
            (Law::Rearranges(law), Fact::Class(x, label)) => law[x] == label,
            (Law::Combines(n, g), Fact::Product(a, b, c)) => g[a * n + b] == c,
            (Law::Combines(..), Fact::Identity(e)) => law.identity() == Some(e),
            (Law::Combines(n, g), Fact::Undoes(a, b)) => law.identity() == Some(g[a * n + b]),
            (Law::Combines(..), Fact::Order(a, times)) => law.order_of(a) == Some(times),
            _ => false,
        }
    }

    /// A fact as a value: `#{ fact, symbols }`, and `times` for `returns`.
    pub fn value(&self) -> Dynamic {
        let mut map = Map::new();
        map.insert("fact".into(), self.kind().into());
        map.insert("symbols".into(), Dynamic::from_array(self.symbols().into_iter().map(|s| Dynamic::from_int(s as INT)).collect()));
        if let Fact::Returns(_, times) | Fact::Order(_, times) | Fact::Class(_, times) = self {
            map.insert("times".into(), Dynamic::from_int(*times as INT));
        }
        Dynamic::from_map(map)
    }

    /// A fact read from a value `at` names in errors, its symbols below
    /// `base`.
    pub fn read(value: &Dynamic, at: &str, base: usize) -> Result<Fact, String> {
        let map = value.read_lock::<Map>().ok_or_else(|| format!("{} should be a map of fact, symbols and times", at))?;
        let kind = field(&map, "fact").clone().into_string().map_err(|_| format!("{}.fact should be one of {}", at, FACT_KINDS.join(", ")))?;
        let symbols = field(&map, "symbols").read_lock::<Array>().ok_or_else(|| format!("{}.symbols should be an array of symbols", at))?.clone();
        let symbols = symbols.iter().enumerate()
            .map(|(i, s)| read_index(s, &format!("{}.symbols[{}]", at, i)))
            .collect::<Result<Vec<usize>, String>>()?;
        if let Some((i, s)) = symbols.iter().enumerate().find(|(_, s)| **s >= base) {
            return Err(format!("{}.symbols[{}] is {}, outside base {}", at, i, s, base));
        }
        let times = field(&map, "times");
        let wanted = match kind.as_str() {
            "maps" | "swaps" | "undoes" => 2,
            "stays" | "returns" | "identity" | "order" | "class" => 1,
            "product" | "cycle" => 3,
            other => return Err(format!("{}.fact is '{}'; facts are {}", at, other, FACT_KINDS.join(", "))),
        };
        if symbols.len() != wanted {
            return Err(format!("{}.symbols should have {} symbol{} for a '{}' fact, got {}", at, wanted, if wanted == 1 { "" } else { "s" }, kind, symbols.len()));
        }
        if kind != "returns" && kind != "order" && kind != "class" && !times.is_unit() {
            return Err(format!("{}.times is only for 'returns', 'order' and 'class' facts", at));
        }
        Ok(match kind.as_str() {
            "maps" => Fact::Maps(symbols[0], symbols[1]),
            "stays" => Fact::Stays(symbols[0]),
            "swaps" if symbols[0] == symbols[1] => return Err(format!("{} swaps {} with itself: say it stays", at, symbols[0])),
            "swaps" => Fact::Swaps(symbols[0], symbols[1]),
            "product" => Fact::Product(symbols[0], symbols[1], symbols[2]),
            "cycle" if symbols[0] == symbols[1] || symbols[1] == symbols[2] || symbols[0] == symbols[2] => {
                return Err(format!("{}.symbols should be three different symbols for a 'cycle' fact, got {:?}", at, symbols))
            }
            "cycle" => Fact::Cycle(symbols[0], symbols[1], symbols[2]),
            "class" => {
                let label = times.as_int().ok().filter(|t| *t == 0 || *t == 1)
                    .ok_or_else(|| format!("{}.times should be the class, 1 or 0", at))?;
                Fact::Class(symbols[0], label as usize)
            }
            "identity" => Fact::Identity(symbols[0]),
            "undoes" => Fact::Undoes(symbols[0], symbols[1]),
            "order" => {
                let times = times.as_int().ok().filter(|t| *t >= 1)
                    .ok_or_else(|| format!("{}.times should be how many times over makes the identity, 1 or more", at))?;
                Fact::Order(symbols[0], times as usize)
            }
            _ => {
                let times = times.as_int().ok().filter(|t| *t >= 2)
                    .ok_or_else(|| format!("{}.times should be how many times over brings it back, 2 or more", at))?;
                Fact::Returns(symbols[0], times as usize)
            }
        })
    }

    /// As the sketch labels it: "2 -> 5".
    fn label(&self) -> String {
        match *self {
            Fact::Maps(x, y) => format!("{} -> {}", x, y),
            Fact::Stays(x) => format!("{} stays", x),
            Fact::Swaps(x, y) => format!("{} <-> {}", x, y),
            Fact::Returns(x, times) => format!("{} returns after {}", x, times),
            Fact::Product(a, b, c) => format!("{}.{} = {}", a, b, c),
            Fact::Identity(e) => format!("{} is the identity", e),
            Fact::Undoes(a, b) => format!("{} undoes {}", a, b),
            Fact::Order(a, times) => format!("{} has order {}", a, times),
            Fact::Cycle(a, b, c) => format!("{} -> {} -> {} -> {}", a, b, c, a),
            Fact::Class(x, label) => format!("{} is in class {}", x, label),
        }
    }
}

/// A checked Evidence's base and facts.
pub fn read(evidence: &Map) -> Result<(usize, Vec<Fact>), String> {
    let base = read_index(field(evidence, "base"), "base")?;
    if !(2..=MOST).contains(&base) {
        return Err(format!("base should be from 2 to {}, got {}", MOST, base));
    }
    let facts = field(evidence, "facts").read_lock::<Array>().ok_or("facts should be an array")?.clone();
    let facts = facts.iter().enumerate().map(|(i, f)| Fact::read(f, &format!("facts[{}]", i), base)).collect::<Result<_, _>>()?;
    Ok((base, facts))
}

/// Evidence of `base` showing `facts`.
pub fn value(base: usize, facts: &[Fact]) -> Map {
    let mut map = Map::new();
    map.insert("kind".into(), "Evidence".into());
    map.insert("base".into(), Dynamic::from_int(base as INT));
    map.insert("facts".into(), Dynamic::from_array(facts.iter().map(Fact::value).collect()));
    map
}

/// A law: a rearrangement, an array of symbols each below its length, or
/// a table, an array of rows as long as it is, its entries below that.
pub fn read_law(value: &Dynamic, what: &str) -> Result<Law, String> {
    let table = value.read_lock::<Array>().ok_or_else(|| format!("{} should be a law, an array giving what each symbol becomes, or a table of rows", what))?;
    let n = table.len();
    if !(2..=MOST).contains(&n) {
        return Err(format!("{} should be of 2 to {} symbols, got {}", what, MOST, n));
    }
    let symbol = |s: &Dynamic, at: String| -> Result<usize, String> {
        let s = read_index(s, &at)?;
        if s >= n {
            return Err(format!("{} is {}, outside the law's {} symbols", at, s, n));
        }
        Ok(s)
    };
    if table[0].is_array() {
        let mut g = Vec::with_capacity(n * n);
        for (a, row) in table.iter().enumerate() {
            let row = row.read_lock::<Array>().filter(|r| r.len() == n)
                .ok_or_else(|| format!("{}[{}] should be a row of {} symbols", what, a, n))?;
            for (b, c) in row.iter().enumerate() {
                g.push(symbol(c, format!("{}[{}][{}]", what, a, b))?);
            }
        }
        return Ok(Law::Combines(n, g));
    }
    table.iter().enumerate().map(|(i, s)| symbol(s, format!("{}[{}]", what, i))).collect::<Result<Vec<_>, _>>().map(Law::Rearranges)
}

fn read_laws(value: &Array, what: &str, n: Option<usize>) -> Result<Vec<Law>, String> {
    let laws = value.iter().enumerate().map(|(i, l)| read_law(l, &format!("{}[{}]", what, i))).collect::<Result<Vec<_>, _>>()?;
    let n = n.or_else(|| laws.first().map(Law::n));
    if let Some((i, l)) = laws.iter().enumerate().find(|(_, l)| Some(l.n()) != n) {
        return Err(format!("{}[{}] is of {} symbols, not {} as the rest", what, i, l.n(), n.unwrap_or(0)));
    }
    if let Some((i, l)) = laws.iter().enumerate().find(|(_, l)| l.what() != laws[0].what()) {
        return Err(format!("{}[{}] is {}, not {} as the first", what, i, l.what(), laws[0].what()));
    }
    Ok(laws)
}

/// Whether every fact holds of `law`.
pub fn fits(facts: &[Fact], law: &Law) -> bool {
    facts.iter().all(|f| f.holds(law))
}

/// Every true fact of `law` of the `kinds` given, in their order and
/// then symbol order.
fn true_facts(law: &Law, kinds: &[String]) -> Vec<Fact> {
    let n = law.n();
    let mut facts = Vec::new();
    match law {
        Law::Rearranges(law) => for kind in kinds {
            match kind.as_str() {
                "maps" => facts.extend((0..n).map(|x| Fact::Maps(x, law[x]))),
                "stays" => facts.extend((0..n).filter(|&x| law[x] == x).map(Fact::Stays)),
                "swaps" => facts.extend((0..n).filter(|&x| law[x] > x && law[law[x]] == x).map(|x| Fact::Swaps(x, law[x]))),
                "class" => facts.extend((0..n).filter(|&x| law[x] <= 1).map(|x| Fact::Class(x, law[x]))),
                // Each cycle of three, from its least symbol.
                "cycle" => facts.extend((0..n).filter(|&x| law[x] > x && law[law[x]] > x && law[law[law[x]]] == x).map(|x| Fact::Cycle(x, law[x], law[law[x]]))),
                _ => facts.extend((0..n).filter_map(|x| {
                    let mut s = law[x];
                    for times in 1..=n {
                        if s == x {
                            return (times >= 2).then_some(Fact::Returns(x, times));
                        }
                        s = law[s];
                    }
                    None
                })),
            }
        },
        Law::Combines(_, g) => {
            let e = law.identity();
            for kind in kinds {
                match kind.as_str() {
                    "product" => facts.extend((0..n * n).map(|i| Fact::Product(i / n, i % n, g[i]))),
                    "identity" => facts.extend(e.map(Fact::Identity)),
                    "undoes" => facts.extend((0..n * n).filter(|&i| i / n <= i % n && Some(g[i]) == e).map(|i| Fact::Undoes(i / n, i % n))),
                    _ => facts.extend((0..n).filter_map(|a| law.order_of(a).map(|k| Fact::Order(a, k)))),
                }
            }
        }
    }
    facts
}

/// The facts of `law` a page shows so that it alone of `laws` fits: the
/// true facts of the `kinds` given, shuffled by `seed`, each kept that
/// rules out a law still standing, until only `law` is; then `spare` more
/// that rule nothing out. Laws that don't fit what's `known` (facts a
/// reader has from elsewhere, such as a lexicon) are out from the start,
/// and known facts are never shown.
pub fn choose(law: &Law, laws: &[Law], kinds: &[String], seed: i64, spare: usize, known: &[Fact]) -> Result<Vec<Fact>, String> {
    if let Some(kind) = kinds.iter().find(|k| !FACT_KINDS.contains(&k.as_str())) {
        return Err(format!("'{}' isn't a kind of fact; they are {}", kind, FACT_KINDS.join(", ")));
    }
    if kinds.is_empty() {
        return Err(format!("give at least one kind of fact: {}", FACT_KINDS.join(", ")));
    }
    let table_kinds = matches!(law, Law::Combines(..));
    if let Some(kind) = kinds.iter().find(|k| TABLE_KINDS.contains(&k.as_str()) != table_kinds) {
        return Err(format!("a '{}' fact isn't about {}", kind, law.what()));
    }
    if let Some((i, l)) = laws.iter().enumerate().find(|(_, l)| l.n() != law.n() || l.what() != law.what()) {
        return Err(format!("laws[{}] is {} of {} symbols, not {} of {} as the law is", i, l.what(), l.n(), law.what(), law.n()));
    }
    let mut seen = std::collections::HashMap::new();
    for (i, l) in laws.iter().enumerate() {
        if let Some(earlier) = seen.insert(l, i) {
            return Err(format!("laws {} and {} are the same", earlier, i));
        }
    }
    if !seen.contains_key(law) {
        return Err("the law isn't one of the laws".into());
    }
    if let Some(f) = known.iter().find(|f| !f.holds(law)) {
        return Err(format!("the law doesn't keep what's known: {}", f.label()));
    }
    let mut pool: Vec<Fact> = true_facts(law, kinds).into_iter().filter(|f| !known.contains(f)).collect();
    pool.shuffle(&mut rand::rngs::StdRng::seed_from_u64(seed as u64));
    let mut standing: Vec<usize> = (0..laws.len()).filter(|&l| fits(known, &laws[l])).collect();
    let mut kept = Vec::new();
    let mut used = vec![false; pool.len()];
    for (i, fact) in pool.iter().enumerate() {
        if standing.len() == 1 {
            break;
        }
        let left: Vec<usize> = standing.iter().copied().filter(|&l| fact.holds(&laws[l])).collect();
        if left.len() < standing.len() {
            kept.push(fact.clone());
            used[i] = true;
            standing = left;
        }
    }
    if standing.len() > 1 {
        return Err(format!("{} laws still fit every {} fact; allow other kinds", standing.len(), kinds.join(" and ")));
    }
    let spares: Vec<Fact> = pool.iter().zip(&used).filter(|(_, u)| !**u).map(|(f, _)| f.clone()).take(spare).collect();
    if spares.len() < spare {
        return Err(format!("there are only {} more true facts to spare, not {}", spares.len(), spare));
    }
    kept.extend(spares);
    Ok(kept)
}

impl ValueKind for Evidence {
    fn name(&self) -> &'static str {
        "Evidence"
    }

    fn module(&self) -> Option<&'static str> {
        Some("evidence")
    }

    fn schema(&self) -> Schema {
        record(&[
            ("kind", Schema::Kind("Evidence")),
            ("base", Schema::Int),
            ("facts", list(record(&[("fact", Schema::Text), ("symbols", list(Schema::Int)), ("times", optional(Schema::Int))]))),
        ])
    }

    fn validate(&self, value: &Map) -> Result<(), String> {
        read(value).map(|_| ())
    }

    fn kernels(&self, module: &mut Module) {
        module.set_native_fn("holds", |ctx: NativeCallContext, fact: Dynamic, law: Dynamic| -> Result<bool, Box<rhai::EvalAltResult>> {
            let err = |m: String| fail(&ctx, "evidence::holds", m);
            let law = read_law(&law, "the law").map_err(err)?;
            let fact = Fact::read(&fact, "the fact", law.n()).map_err(err)?;
            if fact.of_tables() != matches!(law, Law::Combines(..)) {
                return Err(err(format!("a '{}' fact isn't about {}", fact.kind(), law.what())));
            }
            Ok(fact.holds(&law))
        });
        module.set_native_fn("fits", |ctx: NativeCallContext, evidence: Map, law: Dynamic| -> Result<bool, Box<rhai::EvalAltResult>> {
            let err = |m: String| fail(&ctx, "evidence::fits", m);
            let (base, facts) = checked(&evidence).map_err(err)?;
            let law = read_law(&law, "the law").map_err(err)?;
            if law.n() != base {
                return Err(err(format!("the law is of {} symbols, but the evidence is of {}", law.n(), base)));
            }
            Ok(fits(&facts, &law))
        });
        module.set_native_fn("fitting", |ctx: NativeCallContext, evidence: Map, laws: Array| -> Result<Array, Box<rhai::EvalAltResult>> {
            let err = |m: String| fail(&ctx, "evidence::fitting", m);
            let (base, facts) = checked(&evidence).map_err(err)?;
            let laws = read_laws(&laws, "laws", Some(base)).map_err(err)?;
            Ok(laws.iter().enumerate().filter(|(_, l)| fits(&facts, l)).map(|(i, _)| Dynamic::from_int(i as INT)).collect())
        });
        module.set_native_fn("choose", |ctx: NativeCallContext, law: Dynamic, laws: Array| -> Result<Map, Box<rhai::EvalAltResult>> {
            choose_kernel(&ctx, &law, &laws, &Map::new())
        });
        module.set_native_fn("choose", |ctx: NativeCallContext, law: Dynamic, laws: Array, options: Map| -> Result<Map, Box<rhai::EvalAltResult>> {
            choose_kernel(&ctx, &law, &laws, &options)
        });
    }

    /// A line per fact, in order: "2 -> 5", "6 stays", "1 <-> 4", "3
    /// returns after 4".
    fn sketch(&self, value: &Map) -> Option<Sketch> {
        let (_, facts) = read(value).ok()?;
        let labels = facts.iter().enumerate()
            .map(|(i, f)| Label { at: parry2d::math::Vec2::new(0.0, i as f32 * 1.4), text: f.label() })
            .collect();
        Some(Sketch { parts: Vec::new(), labels, label_size: 1.0 })
    }

    fn example(&self) -> Option<&'static str> {
        Some(r#"#{ kind: "Evidence", base: 7, facts: [#{ fact: "maps", symbols: [2, 5] }, #{ fact: "maps", symbols: [0, 3] }] }"#)
    }
}

/// A value checked as Evidence: its base and facts.
fn checked(evidence: &Map) -> Result<(usize, Vec<Fact>), String> {
    let value = Dynamic::from_map(evidence.clone());
    super::check(&Evidence, &value).map_err(|e| format!("a bad Evidence: {}", e))?;
    read(evidence)
}

/// `evidence::choose(law, laws[, #{ kinds, seed, spare }])`.
fn choose_kernel(ctx: &NativeCallContext, law: &Dynamic, laws: &Array, options: &Map) -> Result<Map, Box<rhai::EvalAltResult>> {
    let err = |m: String| fail(ctx, "evidence::choose", m);
    let given = Options::new(options, &["kinds", "seed", "spare", "known"]).map_err(err)?;
    let kinds = match options.get("kinds") {
        None => vec!["maps".to_string()],
        Some(kinds) => kinds.read_lock::<Array>().ok_or_else(|| err("'kinds' should be an array of kinds of fact".into()))?
            .iter().map(|k| k.clone().into_string().map_err(|_| err(format!("'kinds' should be kinds of fact: {}", FACT_KINDS.join(", ")))))
            .collect::<Result<Vec<String>, _>>()?,
    };
    let seed = match options.get("seed") {
        None => 0,
        Some(seed) => seed.as_int().map_err(|_| err("'seed' should be a whole number".into()))?,
    };
    let spare = given.index("spare", 0).map_err(err)?;
    let law = read_law(law, "the law").map_err(err)?;
    let laws = read_laws(laws, "laws", None).map_err(err)?;
    let known = match options.get("known") {
        None => Vec::new(),
        Some(known) => {
            let known = known.read_lock::<Map>().ok_or_else(|| err("'known' should be Evidence: what a reader knows from elsewhere".into()))?.clone();
            let (base, facts) = checked(&known).map_err(|e| err(format!("'known': {}", e)))?;
            if base != law.n() {
                return Err(err(format!("'known' is of {} symbols, the law of {}", base, law.n())));
            }
            facts
        }
    };
    let facts = choose(&law, &laws, &kinds, seed, spare, &known).map_err(err)?;
    Ok(value(law.n(), &facts))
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

    /// Every x -> ax + b of base n, a a unit, identity first.
    fn affine(n: usize) -> Vec<Law> {
        let mut laws = Vec::new();
        for a in (1..n).filter(|a| (1..n).any(|i| a * i % n == 1)) {
            for b in 0..n {
                laws.push(Law::Rearranges((0..n).map(|x| (a * x + b) % n).collect()));
            }
        }
        laws
    }

    #[test]
    fn values_are_checked_with_the_fact_named() {
        for (script, expected) in [
            (r#"#{ kind: "Evidence", base: 7, facts: [#{ fact: "maps", symbols: [2] }] }"#, "facts[0].symbols should have 2 symbols for a 'maps' fact, got 1"),
            (r#"#{ kind: "Evidence", base: 7, facts: [#{ fact: "stays", symbols: [7] }] }"#, "facts[0].symbols[0] is 7, outside base 7"),
            (r#"#{ kind: "Evidence", base: 7, facts: [#{ fact: "maps", symbols: [1, 2] }, #{ fact: "turns", symbols: [1] }] }"#, "facts[1].fact is 'turns'; facts are maps, stays, swaps, returns, product, identity, undoes, order, cycle, class"),
            (r#"#{ kind: "Evidence", base: 7, facts: [#{ fact: "swaps", symbols: [3, 3] }] }"#, "facts[0] swaps 3 with itself"),
            (r#"#{ kind: "Evidence", base: 7, facts: [#{ fact: "returns", symbols: [3] }] }"#, "facts[0].times should be how many times over brings it back"),
            (r#"#{ kind: "Evidence", base: 7, facts: [#{ fact: "maps", symbols: [1, 2], times: 3 }] }"#, "facts[0].times is only for 'returns', 'order' and 'class' facts"),
            (r#"#{ kind: "Evidence", base: 1, facts: [] }"#, "base should be from 2 to 1024, got 1"),
            (r#"#{ kind: "Evidence", base: 7, facts: [], key: 3 }"#, "key isn't a field"),
        ] {
            let err = super::super::check(&Evidence, &eval(script).unwrap()).unwrap_err();
            assert!(err.contains(expected), "{}: {}", script, err);
        }
        let good = eval(Evidence.example().unwrap()).unwrap();
        super::super::check(&Evidence, &good).unwrap();
        let sketch = Evidence.sketch(&good.cast::<Map>()).unwrap();
        assert_eq!(sketch.labels.iter().map(|l| l.text.as_str()).collect::<Vec<_>>(), ["2 -> 5", "0 -> 3"]);
    }

    #[test]
    fn facts_hold_or_not() {
        let law = Law::Rearranges(vec![1, 0, 2, 4, 5, 3]); // 0 <-> 1, 2 stays, 3 -> 4 -> 5 -> 3
        assert!(Fact::Maps(3, 4).holds(&law) && !Fact::Maps(3, 5).holds(&law));
        assert!(Fact::Stays(2).holds(&law) && !Fact::Stays(0).holds(&law));
        assert!(Fact::Swaps(0, 1).holds(&law) && Fact::Swaps(1, 0).holds(&law) && !Fact::Swaps(3, 4).holds(&law));
        assert!(Fact::Returns(3, 3).holds(&law) && Fact::Returns(3, 6).holds(&law) && !Fact::Returns(3, 2).holds(&law));
        assert_eq!(true_facts(&law, &["stays".into(), "swaps".into(), "returns".into()]),
            vec![Fact::Stays(2), Fact::Swaps(0, 1), Fact::Returns(0, 2), Fact::Returns(1, 2), Fact::Returns(3, 3), Fact::Returns(4, 3), Fact::Returns(5, 3)]);
    }

    #[test]
    fn choosing_leaves_one_law_standing() {
        let laws = affine(7);
        assert_eq!(laws.len(), 42);
        let maps = vec!["maps".to_string()];
        for (i, law) in laws.iter().enumerate().skip(1) {
            for seed in 0..5 {
                let facts = choose(law, &laws, &maps, seed, 0, &[]).unwrap();
                assert_eq!(facts.len(), 2, "two points fix a line mod 7");
                let fitting: Vec<usize> = (0..laws.len()).filter(|&l| fits(&facts, &laws[l])).collect();
                assert_eq!(fitting, vec![i]);
                // Each fact kept ruled a law out.
                assert!(laws.iter().filter(|l| fits(&facts[..1], l)).count() > 1);
            }
        }
        let law = &laws[20];
        assert_eq!(choose(law, &laws, &maps, 3, 0, &[]).unwrap(), choose(law, &laws, &maps, 3, 0, &[]).unwrap(), "the same for the same seed");
        assert!((0..20).any(|s| choose(law, &laws, &maps, s, 0, &[]).unwrap() != choose(law, &laws, &maps, 0, 0, &[]).unwrap()), "seeds differ");
        let spared = choose(law, &laws, &maps, 3, 2, &[]).unwrap();
        assert_eq!(spared.len(), 4);
        assert_eq!(&spared[..2], &choose(law, &laws, &maps, 3, 0, &[]).unwrap()[..], "spares come after");
        assert!(spared.iter().all(|f| f.holds(law)));
    }

    #[test]
    fn mistakes_in_choosing_are_named() {
        let laws = affine(5);
        let maps = vec!["maps".to_string()];
        // Without maps facts, a law with no fixed points, swaps or short cycles can't be told from others.
        let shifts: Vec<Law> = (0..5).map(|b| Law::Rearranges((0..5).map(|x| (x + b) % 5).collect())).collect();
        assert_eq!(choose(&shifts[1], &shifts, &["returns".into()], 0, 0, &[]).unwrap_err(), "5 laws still fit every returns fact; allow other kinds");
        assert_eq!(choose(&laws[1], &[laws[1].clone(), laws[2].clone(), laws[1].clone()], &maps, 0, 0, &[]).unwrap_err(), "laws 0 and 2 are the same");
        assert_eq!(choose(&laws[1], &laws[2..5], &maps, 0, 0, &[]).unwrap_err(), "the law isn't one of the laws");
        assert!(choose(&laws[1], &laws, &["moons".into()], 0, 0, &[]).unwrap_err().contains("'moons' isn't a kind of fact"));
        assert!(choose(&laws[1], &laws, &maps, 0, 9, &[]).unwrap_err().contains("there are only 3 more true facts to spare, not 9"));
    }

    #[test]
    fn scripts_choose_and_check() {
        let script = r#"
            let laws = [];
            for a in [1, 2, 3, 4, 5, 6] { for b in 0..7 { let law = []; for x in 0..7 { law.push((a * x + b) % 7); } laws.push(law); } }
            let law = laws[17];
            let ev = evidence::choose(law, laws, #{ seed: 4, kinds: ["maps", "stays"], spare: 1 });
            if ev.kind != "Evidence" || ev.base != 7 || ev.facts.len() < 3 { throw `odd evidence: ${ev}`; }
            if evidence::fitting(ev, laws) != [17] { throw "one law fits"; }
            if !evidence::fits(ev, law) || evidence::fits(ev, laws[3]) { throw "fits"; }
            if !evidence::holds(ev.facts[0], law) { throw "holds"; }
            evidence::choose(law, laws) == evidence::choose(law, laws, #{ seed: 0 })
        "#;
        assert!(eval(script).unwrap().as_bool().unwrap());
        for (script, expected) in [
            ("evidence::choose([1, 0], [[1, 0], [0, 1]], #{ colour: 1 })", "evidence::choose: unknown option 'colour'"),
            ("evidence::choose([1, 2], [[1, 0]])", "evidence::choose: the law[1] is 2, outside the law's 2 symbols"),
            ("evidence::fits(#{ kind: \"Evidence\", base: 3, facts: [] }, [0, 1])", "evidence::fits: the law is of 2 symbols, but the evidence is of 3"),
            ("evidence::fitting(#{ kind: \"Evidence\", base: 2, facts: [#{ fact: \"stays\", symbols: [5] }] }, [[0, 1]])", "evidence::fitting: a bad Evidence: facts[0].symbols[0] is 5, outside base 2"),
            ("evidence::holds(#{ fact: \"maps\", symbols: [0, 9] }, [0, 1])", "evidence::holds: the fact.symbols[1] is 9, outside base 2"),
        ] {
            let err = eval(script).unwrap_err();
            assert!(err.contains(expected), "{}: {}", script, err);
        }
    }

    #[test]
    fn classes_are_facts() {
        // Squares mod 7 (0, 1, 2, 4) against units, non-squares, non-units.
        let squares = Law::Rearranges(vec![1, 1, 1, 0, 1, 0, 0]);
        let units = Law::Rearranges(vec![0, 1, 1, 1, 1, 1, 1]);
        let others = Law::Rearranges(vec![0, 0, 0, 1, 0, 1, 1]);
        let zero = Law::Rearranges(vec![1, 0, 0, 0, 0, 0, 0]);
        let laws = [squares.clone(), units, others, zero];
        assert!(Fact::Class(3, 0).holds(&squares) && !Fact::Class(3, 1).holds(&squares));
        let chosen = choose(&squares, &laws, &["class".into()], 3, 0, &[]).unwrap();
        assert!(chosen.iter().all(|f| f.holds(&squares)));
        assert_eq!(laws.iter().filter(|l| fits(&chosen, l)).count(), 1);
        assert_eq!(Fact::Class(4, 1).label(), "4 is in class 1");
        let bad = Dynamic::from_map(rhai::Engine::new().eval::<Map>(r#"#{ fact: "class", symbols: [1], times: 2 }"#).unwrap());
        assert!(Fact::read(&bad, "facts[0]", 7).unwrap_err().contains("the class, 1 or 0"));
        let value = Fact::Class(4, 0).value();
        assert_eq!(Fact::read(&value, "f", 7).unwrap(), Fact::Class(4, 0));
    }

    #[test]
    fn known_facts_rule_laws_out_first_and_are_never_shown() {
        let laws = affine(7);
        let law = &laws[12];
        let known = vec![Fact::Maps(0, match law { Law::Rearranges(l) => l[0], _ => unreachable!() })];
        let chosen = choose(law, &laws, &["maps".into()], 0, 0, &known).unwrap();
        assert!(!chosen.contains(&known[0]));
        let standing: Vec<&Law> = laws.iter().filter(|l| fits(&known, l) && fits(&chosen, l)).collect();
        assert_eq!(standing, vec![law]);
        // The known fact does the work of one shown.
        assert!(chosen.len() <= choose(law, &laws, &["maps".into()], 0, 0, &[]).unwrap().len());
        let wrong = vec![Fact::Stays(0)];
        assert!(choose(&laws[12], &laws, &["maps".into()], 0, 0, &wrong).unwrap_err().contains("doesn't keep what's known"));
        let lex = r#"evidence::choose([1, 2, 0], [[0, 1, 2], [1, 2, 0], [2, 0, 1]], #{ known: #{ kind: "Evidence", base: 3, facts: [#{ fact: "maps", symbols: [0, 1] }] } }).facts.len()"#;
        assert_eq!(eval(lex).unwrap().as_int().unwrap(), 0);
    }

    #[test]
    fn cycles_of_three_are_facts() {
        // 0 -> 2 -> 5 -> 0, 1 <-> 3, 4 stays.
        let law = Law::Rearranges(vec![2, 3, 5, 1, 4, 0]);
        assert_eq!(true_facts(&law, &["cycle".into()]), vec![Fact::Cycle(0, 2, 5)]);
        assert!(Fact::Cycle(2, 5, 0).holds(&law));
        assert!(!Fact::Cycle(0, 5, 2).holds(&law));
        assert_eq!(Fact::Cycle(0, 2, 5).label(), "0 -> 2 -> 5 -> 0");
        let bad = Dynamic::from_map(rhai::Engine::new().eval::<Map>(r#"#{ fact: "cycle", symbols: [1, 1, 2] }"#).unwrap());
        assert!(Fact::read(&bad, "facts[0]", 6).unwrap_err().contains("three different symbols"));
        let cycles: Vec<Law> = (0..3).map(|k| Law::Rearranges((0..6).map(|x| if x < 3 { (x + k) % 3 } else { x }).collect())).collect();
        let chosen = choose(&cycles[1], &cycles, &["cycle".into()], 0, 0, &[]).unwrap();
        assert_eq!(chosen, vec![Fact::Cycle(0, 1, 2)]);
    }

    #[test]
    fn tables_have_facts_of_their_own() {
        let z6 = crate::journal::kinds::operation_table::cyclic(6).unwrap();
        let law = Law::Combines(6, z6.g.iter().map(|c| c.unwrap()).collect());
        assert!(Fact::Product(2, 3, 5).holds(&law) && !Fact::Product(2, 3, 4).holds(&law));
        assert!(Fact::Identity(0).holds(&law) && !Fact::Identity(1).holds(&law));
        assert!(Fact::Undoes(2, 4).holds(&law) && !Fact::Undoes(2, 3).holds(&law));
        assert!(Fact::Order(2, 3).holds(&law) && Fact::Order(1, 6).holds(&law) && !Fact::Order(2, 6).holds(&law));
        assert!(!Fact::Maps(0, 1).holds(&law), "a rearrangement's fact is never true of a table");
        let script = r#"
            let z = tables::cyclic(4);
            let as_law = |t| t.cells;
            let laws = [z.cells, tables::relabel(z, [0, 2, 1, 3]).cells, tables::relabel(z, [1, 0, 2, 3]).cells];
            let ev = evidence::choose(laws[1], laws, #{ kinds: ["identity", "product"], seed: 2 });
            if evidence::fitting(ev, laws) != [1] { throw "one table fits"; }
            evidence::holds(#{ fact: "order", symbols: [2], times: 4 }, laws[1])
        "#;
        assert!(eval(script).unwrap().as_bool().unwrap());
        for (script, expected) in [
            ("evidence::holds(#{ fact: \"maps\", symbols: [0, 1] }, tables::cyclic(3).cells)", "a 'maps' fact isn't about a table"),
            ("evidence::choose([1, 0], [[1, 0], [0, 1]], #{ kinds: [\"product\"] })", "a 'product' fact isn't about a rearrangement"),
            ("evidence::fitting(#{ kind: \"Evidence\", base: 2, facts: [] }, [[0, 1], [[0, 1], [1, 0]]])", "laws[1] is a table, not a rearrangement as the first"),
        ] {
            let err = eval(script).unwrap_err();
            assert!(err.contains(expected), "{}: {}", script, err);
        }
    }
}
