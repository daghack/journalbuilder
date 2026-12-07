//! Lexicon: what a symbol set says its symbols are, as plain data a lock
//! can take: each symbol's name and associations, and the relations its
//! file states between them, each a fact a law can be held to.
//!
//! ```rhai
//! #{ kind: "Lexicon", base: 3,
//!    names: ["red", "gold", "white"],
//!    associations: [["blood"], ["the sun", "kings"], []],
//!    facts: [#{ fact: "maps", symbols: [0, 1], word: "becomes" },   // red becomes gold
//!            #{ fact: "stays", symbols: [2], word: "endures" }] }  // white endures
//! ```
//!
//! A set file gives the relations, each symbol's `relations` a list of
//! `[word, other]` (or `[word]` for a word about the symbol alone), and
//! the set's `words` its own words for the kinds of fact. The words every
//! set knows: becomes and follows (maps: the symbol becomes the other),
//! opposes and mirrors (swaps), endures and keeps (stays), unmakes
//! (undoes), and the kinds' own names, maps, stays, swaps, undoes and
//! identity.
//!
//! `set.lexicon` is a set's, a `lexicon` chain source a set file's; a
//! deduction lock steered by one (`steer: true`) chooses only laws that
//! keep every relation, and its page needn't show what the lexicon says
//! (`evidence::choose(..., #{ known: lexicon::evidence(lex) })`).

use rhai::{Array, Dynamic, Map, Module, NativeCallContext, INT};

use super::evidence::{self, Fact};
use super::schema::{list, record, Schema};
use super::{fail, field, read_index, Label, Options, Sketch, ValueKind};

pub struct Lexicon;

/// The most symbols a lexicon has (a symbol set's most).
const MOST: usize = 1024;

/// The kinds of fact a relation can be.
pub const RELATION_KINDS: [&str; 5] = ["maps", "stays", "swaps", "undoes", "identity"];

/// The words every set knows, and the kinds of fact they are.
pub const WORDS: [(&str, &str); 7] = [
    ("becomes", "maps"),
    ("follows", "maps"),
    ("opposes", "swaps"),
    ("mirrors", "swaps"),
    ("endures", "stays"),
    ("keeps", "stays"),
    ("unmakes", "undoes"),
];

/// A relation: a fact, and the word the set says it in.
#[derive(Clone, Debug, PartialEq)]
pub struct Relation {
    pub fact: Fact,
    pub word: String,
}

/// What a set says of its symbols.
#[derive(Clone, Debug, Default)]
pub struct Words {
    pub names: Vec<String>,
    pub associations: Vec<Vec<String>>,
    pub relations: Vec<Relation>,
}

impl Words {
    /// As a Lexicon value.
    pub fn value(&self) -> Map {
        let mut map = Map::new();
        map.insert("kind".into(), "Lexicon".into());
        map.insert("base".into(), Dynamic::from_int(self.names.len() as INT));
        map.insert("names".into(), Dynamic::from_array(self.names.iter().map(|n| n.as_str().into()).collect()));
        map.insert("associations".into(), Dynamic::from_array(self.associations.iter()
            .map(|a| Dynamic::from_array(a.iter().map(|s| s.as_str().into()).collect())).collect()));
        map.insert("facts".into(), Dynamic::from_array(self.relations.iter().map(|r| {
            let mut fact = r.fact.value().cast::<Map>();
            fact.insert("word".into(), r.word.as_str().into());
            Dynamic::from_map(fact)
        }).collect()));
        map
    }
}

/// The kind of fact `word` is, with the set's own `words` before the
/// words every set knows.
fn kind_of_word(word: &str, own: &[(String, String)]) -> Option<String> {
    if let Some((_, kind)) = own.iter().find(|(w, _)| w == word) {
        return Some(kind.clone());
    }
    WORDS.iter().find(|(w, _)| *w == word).map(|(_, k)| *k)
        .or_else(|| RELATION_KINDS.iter().find(|k| **k == word).copied())
        .map(str::to_string)
}

/// A set file's `words`: its own words for kinds of fact.
pub fn read_words(what: &str, words: Option<&Dynamic>) -> Result<Vec<(String, String)>, String> {
    let Some(words) = words else { return Ok(Vec::new()) };
    let map = words.read_lock::<Map>()
        .ok_or_else(|| format!("{}: 'words' should be a map of its words to kinds of fact: {}", what, RELATION_KINDS.join(", ")))?;
    let mut out: Vec<(String, String)> = Vec::new();
    for (word, kind) in map.iter() {
        let kind = kind.clone().into_string().ok().filter(|k| RELATION_KINDS.contains(&k.as_str()))
            .ok_or_else(|| format!("{}: word '{}' should name a kind of fact: {}", what, word, RELATION_KINDS.join(", ")))?;
        out.push((word.to_string(), kind));
    }
    out.sort();
    Ok(out)
}

/// The relations a set's symbols state: `relations[i]` symbol i's, each
/// `[word, other]` or `[word]`, others named among `names`.
pub fn read_relations(what: &str, names: &[String], relations: &[Option<Dynamic>], own: &[(String, String)]) -> Result<Vec<Relation>, String> {
    let known = || {
        let mut words: Vec<String> = own.iter().map(|(w, _)| w.clone()).collect();
        words.extend(WORDS.iter().map(|(w, _)| w.to_string()));
        words.extend(RELATION_KINDS.iter().map(|k| k.to_string()));
        words.join(", ")
    };
    let mut out = Vec::new();
    for (i, given) in relations.iter().enumerate() {
        let Some(given) = given else { continue };
        let it = format!("{}: symbol {} ('{}')", what, i, names[i]);
        let list = given.read_lock::<Array>()
            .ok_or_else(|| format!("{}: 'relations' should be a list of [word, other] or [word]", it))?.clone();
        for (k, relation) in list.iter().enumerate() {
            let at = format!("{}: relation {}", it, k);
            let parts = relation.read_lock::<Array>()
                .ok_or_else(|| format!("{} should be [word, other] or [word]", at))?.clone();
            let strings = parts.iter().map(|p| p.clone().into_string().map_err(|_| format!("{} should be words: [word, other] or [word]", at)))
                .collect::<Result<Vec<String>, String>>()?;
            if strings.is_empty() || strings.len() > 2 {
                return Err(format!("{} should be [word, other] or [word], got {} items", at, strings.len()));
            }
            let word = &strings[0];
            let kind = kind_of_word(word, own).ok_or_else(|| format!("{}: '{}' isn't a word it knows; words: {}", at, word, known()))?;
            let kind = kind.as_str();
            let alone = matches!(kind, "stays" | "identity");
            let fact = match (alone, strings.get(1)) {
                (true, None) => match kind {
                    "stays" => Fact::Stays(i),
                    _ => Fact::Identity(i),
                },
                (true, Some(other)) => return Err(format!("{}: '{}' is about the symbol alone ({}), so it takes no other, got '{}'", at, word, kind, other)),
                (false, None) => return Err(format!("{}: '{}' ({}) needs the symbol it's about: [\"{}\", other]", at, word, kind, word)),
                (false, Some(other)) => {
                    let j = names.iter().position(|n| n == other)
                        .ok_or_else(|| format!("{}: there's no symbol named '{}'; symbols: {}", at, other, names.join(", ")))?;
                    match kind {
                        "maps" => Fact::Maps(i, j),
                        "swaps" if i == j => return Err(format!("{}: '{}' can't swap a symbol with itself", at, word)),
                        "swaps" => Fact::Swaps(i.min(j), i.max(j)),
                        _ => Fact::Undoes(i, j),
                    }
                }
            };
            out.push(Relation { fact, word: word.clone() });
        }
    }
    // A law can't be held to two things at once: each symbol maps to one.
    for (a, r) in out.iter().enumerate() {
        for s in &out[a + 1..] {
            if let (Fact::Maps(x, y), Fact::Maps(x2, y2)) = (&r.fact, &s.fact)
                && x == x2 && y != y2 {
                return Err(format!("{}: '{}' can't become both '{}' and '{}'", what, names[*x], names[*y], names[*y2]));
            }
        }
    }
    Ok(out)
}

/// A checked Lexicon's names, associations and relations.
pub fn read(lexicon: &Map) -> Result<Words, String> {
    let base = read_index(field(lexicon, "base"), "base")?;
    if !(1..=MOST).contains(&base) {
        return Err(format!("base should be from 1 to {}, got {}", MOST, base));
    }
    let strings = |value: &Dynamic, what: &str| -> Result<Vec<String>, String> {
        value.read_lock::<Array>().ok_or_else(|| format!("{} should be an array of strings", what))?
            .iter().map(|s| s.clone().into_string().map_err(|_| format!("{} should be an array of strings", what))).collect()
    };
    let names = strings(field(lexicon, "names"), "names")?;
    if names.len() != base {
        return Err(format!("names should have one for each of the {} symbols, got {}", base, names.len()));
    }
    let associations = field(lexicon, "associations").read_lock::<Array>().ok_or("associations should be an array")?.clone();
    if associations.len() != base {
        return Err(format!("associations should have a list for each of the {} symbols, got {}", base, associations.len()));
    }
    let associations = associations.iter().enumerate().map(|(i, a)| strings(a, &format!("associations[{}]", i))).collect::<Result<_, _>>()?;
    let facts = field(lexicon, "facts").read_lock::<Array>().ok_or("facts should be an array")?.clone();
    let relations = facts.iter().enumerate().map(|(i, f)| {
        let at = format!("facts[{}]", i);
        let fact = Fact::read(f, &at, base)?;
        if !RELATION_KINDS.contains(&fact.kind()) {
            return Err(format!("{}.fact is '{}'; a relation is one of {}", at, fact.kind(), RELATION_KINDS.join(", ")));
        }
        let word = f.read_lock::<Map>().and_then(|m| m.get("word").and_then(|w| w.clone().into_string().ok()))
            .ok_or_else(|| format!("{}.word should be the word the set says it in", at))?;
        Ok(Relation { fact, word })
    }).collect::<Result<_, String>>()?;
    Ok(Words { names, associations, relations })
}

impl ValueKind for Lexicon {
    fn name(&self) -> &'static str {
        "Lexicon"
    }

    fn module(&self) -> Option<&'static str> {
        Some("lexicon")
    }

    fn schema(&self) -> Schema {
        record(&[
            ("kind", Schema::Kind("Lexicon")),
            ("base", Schema::Int),
            ("names", list(Schema::Text)),
            ("associations", list(list(Schema::Text))),
            ("facts", list(record(&[("fact", Schema::Text), ("symbols", list(Schema::Int)), ("word", Schema::Text)]))),
        ])
    }

    fn validate(&self, value: &Map) -> Result<(), String> {
        read(value).map(|_| ())
    }

    fn kernels(&self, module: &mut Module) {
        module.set_native_fn("evidence", |ctx: NativeCallContext, lexicon: Map| -> Result<Map, Box<rhai::EvalAltResult>> {
            evidence_kernel(&ctx, &lexicon, &Map::new())
        });
        module.set_native_fn("evidence", |ctx: NativeCallContext, lexicon: Map, options: Map| -> Result<Map, Box<rhai::EvalAltResult>> {
            evidence_kernel(&ctx, &lexicon, &options)
        });
        module.set_native_fn("named", |ctx: NativeCallContext, lexicon: Map, name: &str| -> Result<INT, Box<rhai::EvalAltResult>> {
            let err = |m: String| fail(&ctx, "lexicon::named", m);
            let words = checked(&lexicon).map_err(err)?;
            words.names.iter().position(|n| n == name).map(|i| i as INT)
                .ok_or_else(|| err(format!("there's no symbol named '{}'; symbols: {}", name, words.names.join(", "))))
        });
    }

    /// A line per symbol, its number and name, then a line per relation:
    /// "red becomes gold".
    fn sketch(&self, value: &Map) -> Option<Sketch> {
        let words = read(value).ok()?;
        let mut lines: Vec<String> = words.names.iter().enumerate().map(|(i, n)| format!("{} {}", i, n)).collect();
        for r in &words.relations {
            let syms = r.fact.value().cast::<Map>().get("symbols").cloned()?.cast::<Array>();
            let named: Vec<&str> = syms.iter().filter_map(|s| s.as_int().ok()).map(|s| words.names[s as usize].as_str()).collect();
            lines.push(match named.as_slice() {
                [x] => format!("{} {}", x, r.word),
                [x, y] => format!("{} {} {}", x, r.word, y),
                _ => continue,
            });
        }
        let labels = lines.into_iter().enumerate()
            .map(|(i, text)| Label { at: parry2d::math::Vec2::new(0.0, i as f32 * 1.4), text })
            .collect();
        Some(Sketch { parts: Vec::new(), labels, label_size: 1.0 })
    }

    fn example(&self) -> Option<&'static str> {
        Some(r#"#{ kind: "Lexicon", base: 3, names: ["red", "gold", "white"], associations: [["blood"], ["the sun"], []], facts: [#{ fact: "maps", symbols: [0, 1], word: "becomes" }] }"#)
    }
}

fn checked(lexicon: &Map) -> Result<Words, String> {
    let value = Dynamic::from_map(lexicon.clone());
    super::check(&Lexicon, &value).map_err(|e| format!("a bad Lexicon: {}", e))?;
    read(lexicon)
}

/// `lexicon::evidence(lexicon[, #{ kinds }])`: its relations as Evidence,
/// those of the kinds given (all of them unless given).
fn evidence_kernel(ctx: &NativeCallContext, lexicon: &Map, options: &Map) -> Result<Map, Box<rhai::EvalAltResult>> {
    let err = |m: String| fail(ctx, "lexicon::evidence", m);
    Options::new(options, &["kinds"]).map_err(err)?;
    let words = checked(lexicon).map_err(err)?;
    let kinds: Vec<String> = match options.get("kinds") {
        None => RELATION_KINDS.iter().map(|k| k.to_string()).collect(),
        Some(kinds) => kinds.read_lock::<Array>().ok_or_else(|| err("'kinds' should be an array of kinds of fact".into()))?
            .iter().map(|k| k.clone().into_string().map_err(|_| err(format!("'kinds' should be kinds of fact: {}", RELATION_KINDS.join(", ")))))
            .collect::<Result<_, _>>()?,
    };
    if words.names.len() < 2 {
        return Err(err("a lexicon of one symbol has no evidence: Evidence is of 2 symbols or more".into()));
    }
    let facts: Vec<Fact> = words.relations.iter().filter(|r| kinds.iter().any(|k| k == r.fact.kind())).map(|r| r.fact.clone()).collect();
    Ok(evidence::value(words.names.len(), &facts))
}

#[cfg(test)]
mod tests {
    use super::*;

    fn names() -> Vec<String> {
        ["red", "gold", "white"].iter().map(|s| s.to_string()).collect()
    }

    fn relation(parts: &[&str]) -> Option<Dynamic> {
        Some(Dynamic::from_array(vec![Dynamic::from_array(parts.iter().map(|p| (*p).into()).collect())]))
    }

    #[test]
    fn relations_are_read_as_facts() {
        let own = vec![("sours".to_string(), "maps".to_string())];
        let found = read_relations("set", &names(), &[relation(&["becomes", "gold"]), relation(&["sours", "white"]), relation(&["endures"])], &own).unwrap();
        assert_eq!(found.iter().map(|r| r.fact.clone()).collect::<Vec<_>>(), vec![Fact::Maps(0, 1), Fact::Maps(1, 2), Fact::Stays(2)]);
        assert_eq!(found[1].word, "sours");
        let words = Words { names: names(), associations: vec![vec![]; 3], relations: found };
        let back = read(&words.value()).unwrap();
        assert_eq!(back.relations, words.relations);
    }

    #[test]
    fn bad_relations_are_named() {
        let bad = |parts: &[&str], wanted: &str| {
            let e = read_relations("set", &names(), &[relation(parts), None, None], &[]).unwrap_err();
            assert!(e.contains(wanted), "{} should say {}", e, wanted);
        };
        bad(&["sings", "gold"], "isn't a word it knows");
        bad(&["becomes"], "needs the symbol");
        bad(&["endures", "gold"], "takes no other");
        bad(&["becomes", "blue"], "no symbol named 'blue'");
        bad(&["opposes", "red"], "itself");
        let twice = read_relations("set", &names(), &[Some(Dynamic::from_array(vec![
            Dynamic::from_array(vec!["becomes".into(), "gold".into()]),
            Dynamic::from_array(vec!["becomes".into(), "white".into()]),
        ])), None, None], &[]).unwrap_err();
        assert!(twice.contains("both"), "{}", twice);
        let words = read_words("set", Some(&Dynamic::from_map([("sours".into(), "turns".into())].into_iter().collect()))).unwrap_err();
        assert!(words.contains("should name a kind of fact"), "{}", words);
    }

    #[test]
    fn scripts_take_evidence_from_a_lexicon() {
        let mut engine = rhai::Engine::new();
        super::super::register(&mut engine, |_, _| {});
        let lex = r#"#{ kind: "Lexicon", base: 3, names: ["red", "gold", "white"], associations: [[], [], []],
            facts: [#{ fact: "maps", symbols: [0, 1], word: "becomes" }, #{ fact: "stays", symbols: [2], word: "endures" }] }"#;
        let n: INT = engine.eval(&format!("lexicon::evidence({}, #{{ kinds: [\"maps\"] }}).facts.len()", lex)).unwrap();
        assert_eq!(n, 1);
        let gold: INT = engine.eval(&format!("lexicon::named({}, \"gold\")", lex)).unwrap();
        assert_eq!(gold, 1);
        assert!(engine.eval::<INT>(&format!("lexicon::named({}, \"blue\")", lex)).unwrap_err().to_string().contains("no symbol named"));
    }
}
