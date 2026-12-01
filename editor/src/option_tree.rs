//! Options whose values are lists or maps, as the inspector sets them
//! without showing what they're written as: a value reached by a path of
//! list places and map keys, a line saying what one holds, text typed into
//! a field as the value it stands for, and the settings an item of a list
//! can be given.

use serde_json::{json, Value};

/// A value as a field shows it: whole numbers without a point.
pub fn shown(value: &Value) -> String {
    match value {
        Value::String(s) => s.clone(),
        Value::Number(n) => match n.as_f64() {
            Some(f) if !n.is_i64() && !n.is_u64() && f.fract() == 0.0 && f.abs() < 1e15 => format!("{}", f as i64),
            _ => n.to_string(),
        },
        other => summary(other),
    }
}

/// A path's steps, as fields name them: list places (from 0) and map
/// keys, joined with '/' ("3/ticks/0").
pub fn steps(path: &str) -> Vec<&str> {
    path.split('/').filter(|s| !s.is_empty()).collect()
}

/// `path` and then `step`.
pub fn join(path: &str, step: &str) -> String {
    if path.is_empty() {
        step.to_string()
    } else {
        format!("{}/{}", path, step)
    }
}

/// What `steps` reach in `value`.
pub fn at<'a>(value: &'a Value, steps: &[&str]) -> Option<&'a Value> {
    steps.iter().try_fold(value, |v, step| match v {
        Value::Array(items) => items.get(step.parse::<usize>().ok()?),
        Value::Object(map) => map.get(*step),
        _ => None,
    })
}

pub fn at_mut<'a>(value: &'a mut Value, steps: &[&str]) -> Option<&'a mut Value> {
    steps.iter().try_fold(value, |v, step| match v {
        Value::Array(items) => items.get_mut(step.parse::<usize>().ok()?),
        Value::Object(map) => map.get_mut(*step),
        _ => None,
    })
}

/// A line saying what `value` holds: numbers as fields show them, a
/// list's items with commas between, a map's settings with its switches
/// last, by name when they're on.
pub fn summary(value: &Value) -> String {
    match value {
        Value::Null => "nothing".to_string(),
        Value::Bool(on) => if *on { "on" } else { "off" }.to_string(),
        Value::String(s) if s.is_empty() => "blank".to_string(),
        Value::Number(_) | Value::String(_) => shown(value),
        Value::Array(items) if items.is_empty() => "none".to_string(),
        Value::Array(items) => items
            .iter()
            .map(|item| match item {
                Value::Array(_) | Value::Object(_) => format!("({})", summary(item)),
                _ => summary(item),
            })
            .collect::<Vec<_>>()
            .join(", "),
        Value::Object(map) if map.is_empty() => "nothing set".to_string(),
        Value::Object(map) => {
            let mut parts: Vec<String> = map.iter().filter(|(_, v)| !v.is_boolean()).map(|(k, v)| format!("{} {}", k, summary(v))).collect();
            parts.extend(map.iter().filter_map(|(k, v)| v.as_bool().map(|on| if on { k.clone() } else { format!("{} off", k) })));
            parts.join(" · ")
        }
    }
}

/// Whether a field is enough to set `value`: a number or text, or a short
/// list of them (set a field each).
pub fn is_fielded(value: &Value) -> bool {
    match value {
        Value::Number(_) | Value::String(_) | Value::Bool(_) => true,
        Value::Array(items) => !items.is_empty() && items.len() <= 4 && items.iter().all(|i| i.is_number() || i.is_string()),
        _ => false,
    }
}

/// `text`, typed into the field of what was `was`: a number for a number
/// (a whole one stays whole unless it's given a fraction), a colour for a
/// colour, text for text. None if it isn't one.
pub fn typed(text: &str, was: &Value) -> Option<Value> {
    let number = |text: &str| text.parse::<f64>().ok().filter(|v| v.is_finite()).map(|v| json!(v));
    match was {
        Value::Number(n) if n.is_i64() || n.is_u64() => text.parse::<i64>().ok().map(|v| json!(v)).or_else(|| number(text)),
        Value::Number(_) => number(text),
        Value::String(s) if crate::illustrations::is_colour(s) => crate::frames::colour_or_none(text).ok().flatten().map(Value::String),
        Value::String(_) => Some(Value::String(text.to_string())),
        _ => None,
    }
}

/// The settings maps among `others` have that map `item` hasn't, each
/// with the value the first of them gives it: what `item` can be given.
pub fn missing_settings<'a>(item: &Value, others: impl IntoIterator<Item = &'a Value>) -> Vec<(String, Value)> {
    let Value::Object(have) = item else { return Vec::new() };
    let mut found: Vec<(String, Value)> = Vec::new();
    for other in others {
        let Value::Object(map) = other else { continue };
        for (key, value) in map {
            if !have.contains_key(key) && !found.iter().any(|(k, _)| k == key) {
                found.push((key.clone(), value.clone()));
            }
        }
    }
    found
}

/// Whether `name` can name a setting: letters, digits and underscores,
/// not starting with a digit.
pub fn is_setting_name(name: &str) -> bool {
    name.chars().next().is_some_and(|c| c.is_ascii_alphabetic() || c == '_') && name.chars().all(|c| c.is_ascii_alphanumeric() || c == '_')
}

/// What a new item of a list can be when there's none to copy.
pub fn shapes() -> [(&'static str, Value); 3] {
    [("number", json!(0)), ("two numbers", json!([0, 0])), ("text", json!(""))]
}

#[cfg(test)]
mod tests {
    use super::*;
    // gpui's test macro, which `use gpui_kit::*` brings in elsewhere, isn't
    // wanted: the built-in one.
    use std::prelude::v1::test;

    /// Its maps' keys in order, as they come from rhai's.
    fn bands() -> Value {
        json!([{ "double": true, "rule": 0.97 }, { "long": 0.956, "ticks": [0.905, 0.944] }, { "red": true, "star": 0.437, "step": 3 }])
    }

    #[test]
    fn paths_reach_into_lists_and_maps() {
        let mut value = bands();
        assert_eq!(at(&value, &steps("1/ticks/0")), Some(&json!(0.905)));
        assert_eq!(at(&value, &steps("0/double")), Some(&json!(true)));
        assert_eq!(at(&value, &steps("")), Some(&value.clone()));
        assert_eq!(at(&value, &steps("5")), None);
        assert_eq!(at(&value, &steps("0/0")), None);
        *at_mut(&mut value, &steps("1/ticks/1")).unwrap() = json!(0.95);
        assert_eq!(value[1]["ticks"], json!([0.905, 0.95]));
        assert_eq!(join("", "3"), "3");
        assert_eq!(join("3", "ticks"), "3/ticks");
    }

    #[test]
    fn summaries_say_what_items_hold() {
        let value = bands();
        assert_eq!(summary(&value[0]), "rule 0.97 · double");
        assert_eq!(summary(&value[1]), "long 0.956 · ticks 0.905, 0.944");
        assert_eq!(summary(&value[2]), "star 0.437 · step 3 · red");
        assert_eq!(summary(&json!({ "double": false })), "double off");
        assert_eq!(summary(&json!([[3, 5], [7, 2]])), "(3, 5), (7, 2)");
        assert_eq!(summary(&json!([])), "none");
        assert_eq!(summary(&json!({ "editor": "" })), "editor blank");
        assert_eq!(summary(&json!(600.0)), "600");
    }

    #[test]
    fn typing_keeps_a_value_what_it_is() {
        assert_eq!(typed("4", &json!(3)), Some(json!(4)));
        assert_eq!(typed("2.5", &json!(3)), Some(json!(2.5)));
        assert_eq!(typed("0.5", &json!(0.437)), Some(json!(0.5)));
        assert_eq!(typed("1", &json!(0.437)), Some(json!(1.0)));
        assert_eq!(typed("lots", &json!(3)), None);
        assert_eq!(typed("#123456", &json!("#9b2318")), Some(json!("#123456")));
        assert_eq!(typed("red-ish", &json!("#9b2318")), None);
        assert_eq!(typed("anything", &json!("words")), Some(json!("anything")));
        assert_eq!(typed("1", &json!(true)), None);
    }

    #[test]
    fn an_item_can_be_given_what_others_have() {
        let value = bands();
        let items = value.as_array().unwrap();
        let missing = missing_settings(&items[2], items);
        let names: Vec<&str> = missing.iter().map(|(k, _)| k.as_str()).collect();
        assert_eq!(names, ["double", "rule", "long", "ticks"]);
        assert_eq!(missing[3].1, json!([0.905, 0.944]));
        assert!(missing_settings(&json!(3), items).is_empty());
        assert!(is_setting_name("count") && is_setting_name("_x1") && !is_setting_name("2x") && !is_setting_name("a b") && !is_setting_name(""));
        assert!(is_fielded(&json!([0.905, 0.944])) && is_fielded(&json!(true)) && !is_fielded(&json!([])) && !is_fielded(&json!({ "a": 1 })));
    }
}
