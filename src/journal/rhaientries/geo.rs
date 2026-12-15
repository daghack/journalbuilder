//! `geo::`: sacred geometry, the figures ritual circles are built on, each
//! as a map of parts (paths) to draw with `canvas.add(parts, styles)`.

use rhai::{Dynamic, Engine, Map, Module, NativeCallContext};

use super::art::{error, number_arg, parts_map};
use super::options::{check_keys, number};
use super::{RhaiResult, Vec2};
use crate::journal::sacred;

/// The figure's turn, `angle` in its options: 0 unless given.
fn turn(ctx: &NativeCallContext, caller: &str, options: &Map) -> RhaiResult<f32> {
    let angle = number(caller, options, "angle").map_err(|err| error(ctx, err.to_string()))?.unwrap_or(0.0);
    if !angle.is_finite() {
        return Err(error(ctx, format!("{}: 'angle' should be a number, got {}", caller, angle)));
    }
    Ok(angle)
}

/// A size argument: a number above zero.
fn size(ctx: &NativeCallContext, caller: &str, what: &str, value: &Dynamic) -> RhaiResult<f32> {
    let size = number_arg(ctx, caller, what, value)?;
    if !(size > 0.0 && size.is_finite()) {
        return Err(error(ctx, format!("{}: {} should be above zero, got {}", caller, what, size)));
    }
    Ok(size)
}

fn sri_yantra(ctx: &NativeCallContext, center: Vec2, radius: &Dynamic, options: &Map) -> RhaiResult<Map> {
    const CALLER: &str = "geo::sri_yantra";
    check_keys(CALLER, options, &["angle"]).map_err(|err| error(ctx, err.to_string()))?;
    let radius = size(ctx, CALLER, "the radius", radius)?;
    Ok(parts_map(sacred::sri_yantra(center.into(), radius, turn(ctx, CALLER, options)?)))
}

fn flower_of_life(ctx: &NativeCallContext, center: Vec2, radius: &Dynamic, options: &Map) -> RhaiResult<Map> {
    const CALLER: &str = "geo::flower_of_life";
    check_keys(CALLER, options, &["rings", "angle"]).map_err(|err| error(ctx, err.to_string()))?;
    let radius = size(ctx, CALLER, "the radius", radius)?;
    let rings = match options.get("rings") {
        None => 2,
        Some(v) => v.as_int().ok().filter(|n| (1..=30).contains(n))
            .ok_or_else(|| error(ctx, format!("{}: 'rings' should be a whole number from 1 to 30, got {}", CALLER, v)))?,
    };
    Ok(parts_map(sacred::flower_of_life(center.into(), radius, rings as usize, turn(ctx, CALLER, options)?)))
}

fn metatron(ctx: &NativeCallContext, center: Vec2, radius: &Dynamic, options: &Map) -> RhaiResult<Map> {
    const CALLER: &str = "geo::metatron";
    check_keys(CALLER, options, &["angle"]).map_err(|err| error(ctx, err.to_string()))?;
    let radius = size(ctx, CALLER, "the radius", radius)?;
    Ok(parts_map(sacred::metatron(center.into(), radius, turn(ctx, CALLER, options)?)))
}

fn nested_polygons(ctx: &NativeCallContext, center: Vec2, radius: &Dynamic, sides: &rhai::Array, options: &Map) -> RhaiResult<Map> {
    const CALLER: &str = "geo::nested_polygons";
    check_keys(CALLER, options, &["angle"]).map_err(|err| error(ctx, err.to_string()))?;
    let radius = size(ctx, CALLER, "the radius", radius)?;
    if sides.is_empty() || sides.len() > 100 {
        return Err(error(ctx, format!("{}: sides should list from 1 to 100 polygons' sides, got {}", CALLER, sides.len())));
    }
    let sides = sides.iter().map(|n| n.as_int().ok().filter(|n| (3..=1000).contains(n)).map(|n| n as usize)
        .ok_or_else(|| error(ctx, format!("{}: each of sides should be a whole number from 3 to 1000, got {}", CALLER, n))))
        .collect::<RhaiResult<Vec<usize>>>()?;
    Ok(parts_map(sacred::nested_polygons(center.into(), radius, &sides, turn(ctx, CALLER, options)?)))
}

pub fn register(engine: &mut Engine) {
    let mut module = Module::new();
    module.set_native_fn("sri_yantra", |ctx: NativeCallContext, center: Vec2, radius: Dynamic| -> RhaiResult<Map> {
        sri_yantra(&ctx, center, &radius, &Map::new())
    });
    module.set_native_fn("sri_yantra", |ctx: NativeCallContext, center: Vec2, radius: Dynamic, options: Map| -> RhaiResult<Map> {
        sri_yantra(&ctx, center, &radius, &options)
    });
    module.set_native_fn("flower_of_life", |ctx: NativeCallContext, center: Vec2, radius: Dynamic| -> RhaiResult<Map> {
        flower_of_life(&ctx, center, &radius, &Map::new())
    });
    module.set_native_fn("flower_of_life", |ctx: NativeCallContext, center: Vec2, radius: Dynamic, options: Map| -> RhaiResult<Map> {
        flower_of_life(&ctx, center, &radius, &options)
    });
    module.set_native_fn("metatron", |ctx: NativeCallContext, center: Vec2, radius: Dynamic| -> RhaiResult<Map> {
        metatron(&ctx, center, &radius, &Map::new())
    });
    module.set_native_fn("metatron", |ctx: NativeCallContext, center: Vec2, radius: Dynamic, options: Map| -> RhaiResult<Map> {
        metatron(&ctx, center, &radius, &options)
    });
    module.set_native_fn("vesica", |ctx: NativeCallContext, a: Vec2, b: Vec2| -> RhaiResult<Map> {
        let (a, b): (parry2d::math::Vec2, parry2d::math::Vec2) = (a.into(), b.into());
        if !((b - a).length() > 0.0) {
            return Err(error(&ctx, "geo::vesica: the circles' middles should be apart".into()));
        }
        Ok(parts_map(sacred::vesica(a, b)))
    });
    module.set_native_fn("nested_polygons", |ctx: NativeCallContext, center: Vec2, radius: Dynamic, sides: rhai::Array| -> RhaiResult<Map> {
        nested_polygons(&ctx, center, &radius, &sides, &Map::new())
    });
    module.set_native_fn("nested_polygons", |ctx: NativeCallContext, center: Vec2, radius: Dynamic, sides: rhai::Array, options: Map| -> RhaiResult<Map> {
        nested_polygons(&ctx, center, &radius, &sides, &options)
    });
    engine.register_static_module("geo", module.into());
}
