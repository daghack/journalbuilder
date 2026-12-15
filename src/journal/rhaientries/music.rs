//! `music::staff`: music written as text (ABC notation's commonest parts)
//! engraved on staves, as a map of parts to draw with
//! `canvas.add(parts, styles)` (see `crate::journal::music`).

use std::rc::Rc;

use rhai::{Dynamic, Engine, Map, Module, NativeCallContext};

use super::art::{error, number_arg, parts_map};
use super::options::{check_keys, number};
use super::{RhaiResult, Vec2};
use crate::journal::fonts::{Font, FontBook};
use crate::journal::music::{engrave, Settings};

const KEYS: [&str; 4] = ["space", "spacing", "justify", "glyphs"];

fn staff(ctx: &NativeCallContext, book: &FontBook, text: &str, at: Vec2, width: &Dynamic, options: &Map) -> RhaiResult<Map> {
    const CALLER: &str = "music::staff";
    check_keys(CALLER, options, &KEYS).map_err(|err| error(ctx, err.to_string()))?;
    let width = number_arg(ctx, CALLER, "the width", width)?;
    if !(width > 0.0 && width.is_finite()) {
        return Err(error(ctx, format!("{}: the width should be above zero, got {}", CALLER, width)));
    }
    let space = number(CALLER, options, "space").map_err(|err| error(ctx, err.to_string()))?.unwrap_or(8.0);
    if !(space > 0.0 && space.is_finite()) {
        return Err(error(ctx, format!("{}: 'space' should be above zero, got {}", CALLER, space)));
    }
    let spacing = number(CALLER, options, "spacing").map_err(|err| error(ctx, err.to_string()))?.unwrap_or(10.0 * space);
    if !(spacing >= 0.0 && spacing.is_finite()) {
        return Err(error(ctx, format!("{}: 'spacing' should be at least zero, got {}", CALLER, spacing)));
    }
    let justify = match options.get("justify") {
        None => true,
        Some(v) => v.as_bool().map_err(|_| error(ctx, format!("{}: 'justify' should be true or false, got {}", CALLER, v)))?,
    };
    let font: Font = match options.get("glyphs") {
        None => book.font("music").ok_or_else(|| error(ctx, format!("{}: there's no music glyphset to draw with", CALLER)))?,
        Some(v) => v.clone().try_cast::<Font>().ok_or_else(|| error(ctx, format!("{}: 'glyphs' should be a glyphset, got {}", CALLER, v.type_name())))?,
    };
    let glyph = |name: &str| font.variants(name).and_then(|v| v.into_iter().next());
    let settings = Settings { space, spacing, justify };
    let parts = engrave(text, at.into(), width, &settings, &glyph).map_err(|err| error(ctx, format!("{}: {}", CALLER, err)))?;
    Ok(parts_map(parts))
}

pub fn register(engine: &mut Engine, book: Rc<FontBook>) {
    let mut module = Module::new();
    let b = book.clone();
    module.set_native_fn("staff", move |ctx: NativeCallContext, text: &str, at: Vec2, width: Dynamic| staff(&ctx, &b, text, at, &width, &Map::new()));
    let b = book;
    module.set_native_fn("staff", move |ctx: NativeCallContext, text: &str, at: Vec2, width: Dynamic, options: Map| staff(&ctx, &b, text, at, &width, &options));
    engine.register_static_module("music", module.into());
}
