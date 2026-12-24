//! Small things scripts kept writing for themselves: `map`, `filter` and
//! `reduce` on ranges (as arrays have them), a bool as 0 or 1, a string
//! with its matches replaced, and a text's letters.

use rhai::{Array, Dynamic, Engine, FnPtr, NativeCallContext, INT};

type ExclusiveRange = std::ops::Range<INT>;
type InclusiveRange = std::ops::RangeInclusive<INT>;

use super::callback::Callback;
use super::RhaiResult;

fn map(ctx: &NativeCallContext, items: impl Iterator<Item = INT>, f: &FnPtr) -> RhaiResult<Array> {
    let f = Callback::new(ctx, f);
    items.map(|k| f.call([k.into()])).collect()
}

fn filter(ctx: &NativeCallContext, items: impl Iterator<Item = INT>, f: &FnPtr) -> RhaiResult<Array> {
    let f = Callback::new(ctx, f);
    let mut kept = Array::new();
    for k in items {
        let keep = f.call([k.into()])?;
        let keep = keep.as_bool().map_err(|t| format!("filter: the function should give true or false, got {}", t))?;
        if keep {
            kept.push(Dynamic::from(k));
        }
    }
    Ok(kept)
}

fn reduce(ctx: &NativeCallContext, mut items: impl Iterator<Item = INT>, f: &FnPtr, initial: Dynamic) -> RhaiResult<Dynamic> {
    let f = Callback::new(ctx, f);
    items.try_fold(initial, |sum, k| f.call([sum, k.into()]))
}

/// `text`'s letters, as capitals, and nothing else: what a cipher reads.
fn letters(text: &str) -> String {
    text.chars().filter(|c| c.is_alphabetic()).flat_map(char::to_uppercase).collect()
}

/// Pure, so lock and chain files have them too (`locks::library`).
pub(crate) fn register(engine: &mut Engine) {
    engine
        .register_fn("map", |ctx: NativeCallContext, r: ExclusiveRange, f: FnPtr| map(&ctx, r, &f))
        .register_fn("map", |ctx: NativeCallContext, r: InclusiveRange, f: FnPtr| map(&ctx, r, &f))
        .register_fn("filter", |ctx: NativeCallContext, r: ExclusiveRange, f: FnPtr| filter(&ctx, r, &f))
        .register_fn("filter", |ctx: NativeCallContext, r: InclusiveRange, f: FnPtr| filter(&ctx, r, &f))
        .register_fn("reduce", |ctx: NativeCallContext, r: ExclusiveRange, f: FnPtr| reduce(&ctx, r, &f, Dynamic::UNIT))
        .register_fn("reduce", |ctx: NativeCallContext, r: InclusiveRange, f: FnPtr| reduce(&ctx, r, &f, Dynamic::UNIT))
        .register_fn("reduce", |ctx: NativeCallContext, r: ExclusiveRange, f: FnPtr, initial: Dynamic| reduce(&ctx, r, &f, initial))
        .register_fn("reduce", |ctx: NativeCallContext, r: InclusiveRange, f: FnPtr, initial: Dynamic| reduce(&ctx, r, &f, initial))
        .register_fn("to_int", |b: bool| -> INT { INT::from(b) })
        .register_fn("replaced", |text: &str, find: &str, with: &str| -> String { text.replace(find, with) })
        .register_fn("replaced", |text: &str, find: char, with: char| -> String { text.replace(find, &with.to_string()) })
        .register_fn("letters", letters);
}

#[cfg(test)]
mod tests {
    use crate::journal::fonts::{FontBook, DEFAULT_GLYPHSETS};
    use crate::journal::rhaientries::JournalEngine;
    use std::rc::Rc;

    #[test]
    fn small_gaps_are_filled() {
        let engine = JournalEngine::new(Rc::new(FontBook::from_file(DEFAULT_GLYPHSETS).expect("fonts.json")));
        let ok = engine.engine.eval::<bool>(r#"
            let squares = (0..4).map(|k| k * k);
            let odd = (1..=9).filter(|k| k % 2 == 1);
            let sum = (1..=4).reduce(|s, k| s + k, 0);
            let pen = new_brush_style("black", "Ink Pen", #{ brush_size: 1.0 });
            let wide = pen.changed(#{ brush_size: 3.0 });
            `${squares}` == "[0, 1, 4, 9]" && odd.len() == 5 && sum == 10
                && true.to_int() == 1 && false.to_int() == 0
                && "a b c".replaced(" ", "") == "abc" && "a-b".replaced('-', '+') == "a+b"
                && letters("She sang, for none!") == "SHESANGFORNONE"
                && wide.brush_size == 3.0 && pen.brush_size == 1.0
                && vec2(6, 8) / vec2(2, 4) == vec2(3, 2) && vec2(2, 3) * vec2(4, 5) == vec2(8, 15)
        "#).unwrap_or_else(|e| panic!("{}", e));
        assert!(ok);
    }
}
