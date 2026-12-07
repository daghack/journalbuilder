//! The answer key: every chain a journal ran, what it was given and what
//! it shows, and how a reader solves each deduction lock in it, as
//! markdown for `journalbuild --answers`.

use super::{LockResult, LockValue};
use crate::lockbuilder::{InfoVar, InfoVarSet};
use rhai::{Dynamic, Map};
use std::cell::RefCell;
use std::fmt::Write;
use std::rc::Rc;

/// One `run`: the chain's name, what it was given and what came of it.
pub struct RunRecord {
    pub chain: String,
    pub given: InfoVarSet,
    pub result: LockResult,
}

/// The runs so far, shared between the engine and its chains.
pub type Answers = Rc<RefCell<Vec<RunRecord>>>;

/// The answer key to `runs`, `None` when there were none.
pub fn markdown(runs: &[RunRecord]) -> Option<String> {
    if runs.is_empty() {
        return None;
    }
    let mut out = String::from("# Answers\n");
    for run in runs {
        let _ = write!(out, "\n## {}\n\nGiven:\n\n", run.chain);
        values(&mut out, &run.given);
        out.push_str("\nShows:\n\n");
        values(&mut out, &run.result.values);
        let mut ids: Vec<&String> = run.result.parts.keys().collect();
        ids.sort();
        for id in ids {
            match run.result.part_solution(id) {
                Ok(None) => {}
                Ok(Some(solution)) => solved(&mut out, id, &run.result.parts[id].description(), &solution),
                Err(e) => { let _ = write!(out, "\n### {}\n\nIts solution failed: {}\n", id, e); }
            }
        }
    }
    Some(out)
}

/// A line per value, in name order.
fn values(out: &mut String, set: &InfoVarSet) {
    let mut names: Vec<&String> = set.keys().collect();
    names.sort();
    for name in names {
        let _ = writeln!(out, "- `{}`: {}", name, shown(&set[name]));
    }
}

/// Symbols as their text, anything else as compact JSON, cut at 200
/// characters.
fn shown(var: &InfoVar) -> String {
    if let Ok(text) = (LockValue { var: var.clone() }).text() {
        return format!("\"{}\"", text);
    }
    let json = serde_json::to_string(&var.data).unwrap_or_else(|_| format!("{}", var.data));
    if json.chars().count() > 200 {
        format!("{}…", json.chars().take(200).collect::<String>())
    } else {
        json
    }
}

fn text(value: &Dynamic) -> String {
    value.clone().into_string().unwrap_or_else(|_| value.to_string())
}

fn solved(out: &mut String, id: &str, type_name: &str, solution: &Map) {
    let _ = write!(out, "\n### {} ({})\n\n", id, type_name);
    for (n, step) in solution["steps"].clone().into_array().unwrap_or_default().iter().enumerate() {
        let step = step.clone().cast::<Map>();
        let _ = writeln!(out, "{}. **{}**: {}", n + 1, text(&step["rule"]), text(&step["text"]));
    }
    out.push_str("\nHints, vaguest first:\n\n");
    for (n, hint) in solution["hints"].clone().into_array().unwrap_or_default().iter().enumerate() {
        let _ = writeln!(out, "{}. {}", n + 1, text(hint));
    }
    let effort = solution["effort"].clone().cast::<Map>();
    let counts: Vec<String> = effort.iter().map(|(k, v)| format!("{} {}", k.replace('_', " "), v)).collect();
    let _ = writeln!(out, "\nEffort: {}.", counts.join(", "));
}
