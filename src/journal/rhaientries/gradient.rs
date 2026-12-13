//! Gradients for rhai scripts: strokes whose colour changes along them or
//! across the page.
//!
//! ```rhai
//! // Along each stroke, from its start to its end: colours evenly spaced...
//! let fade = new_gradient(["#ff8a7a", "#e8c170", "#9ad0ff"]);
//! // ...or placed, as [position, colour] from 0 to 1 (mixing the two
//! // spaces the unplaced ones evenly between their neighbours).
//! let late = new_gradient(["gold", [0.8, "gold"], "red"]);
//! // Down each path (each glyph, for text), from its top to its bottom:
//! // ink darkening where it pools.
//! let pooled = new_gradient(["#9b2318", "#2b1d12"], #{ vertical: true });
//! // Across the page, from one point to another...
//! let across = new_gradient(["red", "blue"], #{ from: vec2(0.0, 0.0), to: vec2(500.0, 0.0) });
//! // ...or out from a centre.
//! let glow = new_gradient(["white", "rgba(255, 200, 0, 0)"], #{ center: vec2(0.0, 0.0), radius: 120.0 });
//!
//! let style = new_style(fade, brush);   // in place of a colour
//! style.color = across;                            // or set it later
//!
//! // A file's colour option takes one too, whole or as data (a map of
//! // `colors` and the options, points as [x, y]), as JSON has to write it.
//! text_style("plain_hand", #{ color: pooled });
//! text_style("plain_hand", #{ color: #{ colors: ["red", "blue"], from: [0, 0], to: [500, 0] } });
//! ```
//!
//! In Darkly renders a gradient stroke is drawn in white and coloured
//! after, keeping its brush's texture; brushes that move ink (Smudge, Blur)
//! don't reach across it. In SVG output a gradient along or down a stroke
//! is drawn in short pieces, each its own colour.

use rhai::{Array, Dynamic, Engine, EvalAltResult, ImmutableString, Map};
use serde_json::{json, Value};

use super::options::{as_number, check_keys, number};
use super::Vec2;
use crate::journal::canvas::{css, parse_color};
use crate::journal::gradient::{Gradient, GradientKind};

use super::RhaiResult;

const CALLER: &str = "new_gradient";

/// The colour stops: each a colour, or `[position, colour]`.
fn stops(colours: Array) -> RhaiResult<Vec<(f32, [f32; 4])>> {
    if colours.len() < 2 {
        return Err(format!("{}: needs at least two colours, got {}", CALLER, colours.len()).into());
    }
    let mut placed: Vec<(Option<f32>, [f32; 4])> = Vec::new();
    for (i, item) in colours.into_iter().enumerate() {
        let bad = |what: &str| -> Box<EvalAltResult> { format!("{}: colour {} {}", CALLER, i, what).into() };
        let (at, colour) = if item.is_array() {
            let pair = item.into_array().expect("checked");
            if pair.len() != 2 {
                return Err(bad("should be a colour or [position, colour]"));
            }
            let at = pair[0].as_float().map(|f| f as f32).or_else(|_| pair[0].as_int().map(|n| n as f32))
                .map_err(|_| bad("should have a number for its position"))?;
            if !(0.0..=1.0).contains(&at) {
                return Err(bad(&format!("is at {}; positions run from 0 to 1", at)));
            }
            (Some(at), pair[1].clone())
        } else {
            (None, item)
        };
        let colour = colour.into_immutable_string().map_err(|t| bad(&format!("is a {}, not a colour string", t)))?;
        let colour = parse_color(&colour).map_err(|e| -> Box<EvalAltResult> { format!("{}: colour {}: {}", CALLER, i, e).into() })?;
        placed.push((at, colour));
    }
    // Unplaced ends go at 0 and 1, and other unplaced stops evenly between
    // their placed neighbours.
    let last = placed.len() - 1;
    placed[0].0.get_or_insert(0.0);
    placed[last].0.get_or_insert(1.0);
    let mut i = 0;
    while i < last {
        let next = i + 1 + placed[i + 1..].iter().position(|(at, _)| at.is_some()).expect("the last is placed");
        let (a, b) = (placed[i].0.expect("placed"), placed[next].0.expect("placed"));
        if b < a {
            return Err(format!("{}: colour {} is at {}, before colour {} at {}; positions must not go back", CALLER, next, b, i, a).into());
        }
        for (k, stop) in placed[i + 1..next].iter_mut().enumerate() {
            stop.0 = Some(a + (b - a) * (k + 1) as f32 / (next - i) as f32);
        }
        i = next;
    }
    Ok(placed.into_iter().map(|(at, c)| (at.expect("placed"), c)).collect())
}

/// A point: a vec, or `[x, y]`, which JSON can write.
fn vec_option(options: &Map, key: &str) -> RhaiResult<Option<parry2d::math::Vec2>> {
    options.get(key).map(|v| {
        let bad = || -> Box<EvalAltResult> { format!("{}: '{}' should be a vec or [x, y]", CALLER, key).into() };
        if let Some(pair) = v.read_lock::<Array>() {
            let [x, y] = pair.as_slice() else { return Err(bad()) };
            let what = format!("'{}'", key);
            return Ok(parry2d::math::Vec2::new(as_number(CALLER, &what, x)?, as_number(CALLER, &what, y)?));
        }
        v.clone().try_cast::<Vec2>().map(Into::into).ok_or_else(bad)
    }).transpose()
}

/// `new_gradient(colours[, #{ from, to }, #{ center, radius } or #{ vertical: true }])`.
pub fn new_gradient(colours: Array, options: Map) -> RhaiResult<Gradient> {
    check_keys(CALLER, &options, &["from", "to", "center", "radius", "vertical"])?;
    let stops = stops(colours)?;
    let vertical = match options.get("vertical") {
        None => false,
        Some(v) => v.as_bool().map_err(|t| -> Box<EvalAltResult> { format!("{}: 'vertical' should be true or false, got {}", CALLER, t).into() })?,
    };
    if vertical {
        if options.len() > 1 {
            return Err(format!("{}: 'vertical' runs down each path, so it takes no 'from', 'to', 'center' or 'radius'", CALLER).into());
        }
        return Ok(Gradient { stops, kind: GradientKind::Vertical, transform: Default::default() });
    }
    let (from, to, center) = (vec_option(&options, "from")?, vec_option(&options, "to")?, vec_option(&options, "center")?);
    let radius = number(CALLER, &options, "radius")?;
    let kind = match (from, to, center, radius) {
        (None, None, None, None) => GradientKind::Along,
        (Some(from), Some(to), None, None) => {
            if from == to {
                return Err(format!("{}: 'from' and 'to' must be different points", CALLER).into());
            }
            GradientKind::Linear { from, to }
        }
        (None, None, Some(center), Some(radius)) => {
            if !(radius > 0.0 && radius.is_finite()) {
                return Err(format!("{}: 'radius' must be a positive number, got {}", CALLER, radius).into());
            }
            GradientKind::Radial { center, radius }
        }
        _ => return Err(format!("{}: give 'from' and 'to' (across the page), 'center' and 'radius' (out from a point), 'vertical: true' (down each path), or none (along each stroke)", CALLER).into()),
    };
    Ok(Gradient { stops, kind, transform: Default::default() })
}

fn describe(g: &mut Gradient) -> String {
    let kind = match g.kind {
        GradientKind::Along => "along strokes".to_string(),
        GradientKind::Vertical => "down each path".to_string(),
        GradientKind::Linear { from, to } => format!("from ({}, {}) to ({}, {})", from.x, from.y, to.x, to.y),
        GradientKind::Radial { center, radius } => format!("out from ({}, {}) to {}", center.x, center.y, radius),
    };
    format!("gradient of {} colours {}", g.stops.len(), kind)
}

pub fn register(engine: &mut Engine) {
    engine.register_type_with_name::<Gradient>("Gradient")
        .register_fn("new_gradient", |colours: Array| new_gradient(colours, Map::new()))
        .register_fn("new_gradient", new_gradient)
        .register_fn("to_string", describe)
        .register_fn("to_debug", describe);
}

/// A colour, a gradient or image paint, as `new_style` and `style.color`
/// take.
pub fn colour_or_gradient(caller: &str, value: Dynamic) -> RhaiResult<crate::journal::canvas::StrokeColor> {
    use crate::journal::canvas::StrokeColor;
    if value.is::<Gradient>() {
        return Ok(StrokeColor::Gradient(value.cast::<Gradient>()));
    }
    if value.is::<crate::journal::image_paint::ImagePaint>() {
        return Ok(StrokeColor::Image(value.cast()));
    }
    let type_name = value.type_name();
    let colour = value.into_immutable_string()
        .map_err(|_| -> Box<EvalAltResult> { format!("{}: expected a colour string, a gradient or image paint, got {}", caller, type_name).into() })?;
    parse_color(&colour).map_err(|e| -> Box<EvalAltResult> { format!("{}: {}", caller, e).into() })?;
    Ok(StrokeColor::Solid(colour.to_string()))
}

/// Whether an option with this default is a colour option: its default a
/// colour or a gradient.
pub(super) fn is_colour_option(default: &Dynamic) -> bool {
    default.is::<Gradient>() || default.read_lock::<ImmutableString>().is_some_and(|text| parse_color(&text).is_ok())
}

/// What a colour option is given, for its file to see: a gradient written
/// as data, `#{ colors, ...new_gradient's options }`, as a gradient; else
/// as it is.
pub(super) fn colour_option(given: &Dynamic) -> RhaiResult<Dynamic> {
    let Some(data) = given.read_lock::<Map>() else { return Ok(given.clone()) };
    let mut options = (*data).clone();
    let colours = options.remove("colors").ok_or_else(|| -> Box<EvalAltResult> { "a gradient written as a map needs 'colors'".into() })?;
    let colours = colours.into_array().map_err(|t| -> Box<EvalAltResult> { format!("a gradient's 'colors' should be an array, got {}", t).into() })?;
    new_gradient(colours, options).map(Dynamic::from)
}

/// A gradient as data, which `colour_option` reads: its colours placed,
/// `[position, colour]`, and its options.
pub fn to_json(g: &Gradient) -> Value {
    // JSON's numbers are doubles: without the noise of having been floats.
    let plain = |v: f32| (v as f64 * 1e4).round() / 1e4;
    let point = |p: parry2d::math::Vec2| json!([plain(p.x), plain(p.y)]);
    let colors: Vec<Value> = g.stops.iter().map(|(at, colour)| json!([plain(*at), css(*colour)])).collect();
    match g.kind {
        GradientKind::Along => json!({ "colors": colors }),
        GradientKind::Vertical => json!({ "colors": colors, "vertical": true }),
        GradientKind::Linear { from, to } => json!({ "colors": colors, "from": point(from), "to": point(to) }),
        GradientKind::Radial { center, radius } => json!({ "colors": colors, "center": point(center), "radius": plain(radius) }),
    }
}

#[cfg(test)]
mod tests {
    use super::super::JournalEngine;
    use crate::journal::gradient::{Gradient, GradientKind};
    use crate::journal::fonts::FontBook;
    use std::rc::Rc;

    fn engine() -> JournalEngine {
        JournalEngine::new(Rc::new(FontBook::from_file(crate::journal::fonts::DEFAULT_GLYPHSETS).unwrap()))
    }

    fn gradient(script: &str) -> Gradient {
        engine().engine.eval::<Gradient>(script).expect("script should run")
    }

    fn fails(script: &str) -> String {
        engine().engine.run(script).expect_err("script should fail").to_string()
    }

    #[test]
    fn stops_are_spaced_or_placed() {
        let g = gradient(r#"new_gradient(["red", "lime", "blue"])"#);
        assert_eq!(g.stops.iter().map(|s| s.0).collect::<Vec<_>>(), vec![0.0, 0.5, 1.0]);
        assert_eq!(g.stops[1].1, [0.0, 1.0, 0.0, 1.0]);
        assert_eq!(g.kind, GradientKind::Along);
        let g = gradient(r#"new_gradient(["red", [0.8, "red"], "white", "blue"])"#);
        let at: Vec<f32> = g.stops.iter().map(|s| s.0).collect();
        assert_eq!(at, vec![0.0, 0.8, 0.9, 1.0]);
    }

    #[test]
    fn options_lay_gradients_across_the_page() {
        let g = gradient(r#"new_gradient(["red", "blue"], #{ from: vec2(0.0, 0.0), to: vec2(10.0, 0.0) })"#);
        assert!(matches!(g.kind, GradientKind::Linear { .. }));
        let g = gradient(r#"new_gradient(["red", "blue"], #{ center: vec2(1.0, 1.0), radius: 5 })"#);
        assert!(matches!(g.kind, GradientKind::Radial { radius: 5.0, .. }));
        let g = gradient(r#"new_gradient(["red", "blue"], #{ vertical: true })"#);
        assert_eq!(g.kind, GradientKind::Vertical);
        let g = gradient(r#"new_gradient(["red", "blue"], #{ vertical: false })"#);
        assert_eq!(g.kind, GradientKind::Along);
        let g = gradient(r#"new_gradient(["red", "blue"], #{ from: [0, 0.5], to: vec2(10.0, 0.0) })"#);
        assert!(matches!(g.kind, GradientKind::Linear { from, .. } if from.y == 0.5));
    }

    #[test]
    fn gradients_as_data_come_back_the_same() {
        for script in [
            r#"new_gradient(["red", [0.8, "rgba(0, 0, 255, 0.5)"], "gold"])"#,
            r#"new_gradient(["red", "blue"], #{ vertical: true })"#,
            r#"new_gradient(["red", "blue"], #{ from: vec2(1.5, 2.0), to: vec2(10.0, 0.0) })"#,
            r#"new_gradient(["red", "blue"], #{ center: vec2(1.0, 1.0), radius: 5.25 })"#,
        ] {
            let g = gradient(script);
            let data = super::super::locks::from_json(&super::to_json(&g));
            let back = super::colour_option(&data).unwrap().cast::<Gradient>();
            assert_eq!(back.kind, g.kind, "{}", script);
            assert_eq!(back.stops.len(), g.stops.len(), "{}", script);
            for (a, b) in back.stops.iter().zip(&g.stops) {
                assert!((a.0 - b.0).abs() < 1e-3 && a.1.iter().zip(b.1).all(|(x, y)| (x - y).abs() < 1e-2), "{}: {:?} {:?}", script, a, b);
            }
        }
    }

    #[test]
    fn styles_take_gradients_as_colours() {
        let e = engine();
        let ok: bool = e.engine.eval(r#"
            let g = new_gradient(["red", "blue"]);
            let style = new_style(new_brush_style(g, "Ink Pen", #{ brush_size: 1.6, min_pressure: 0.4, max_pressure: 0.8 }), new_handwriting_style());
            let back = style.color;
            style.color = "gold";
            let solid = style.color == "gold";
            style.color = g;
            type_of(back) == "Gradient" && solid && type_of(style.color) == "Gradient"
        "#).unwrap();
        assert!(ok);
    }

    #[test]
    fn bad_gradients_fail_at_their_line() {
        for (script, want) in [
            (r#"new_gradient(["red"])"#, "needs at least two colours"),
            (r#"new_gradient(["red", "nope"])"#, "colour 1: Invalid color 'nope'"),
            (r#"new_gradient(["red", 3])"#, "colour 1 is a i64, not a colour string"),
            (r#"new_gradient([[0.6, "red"], [0.2, "blue"]])"#, "positions must not go back"),
            (r#"new_gradient([[1.5, "red"], "blue"])"#, "positions run from 0 to 1"),
            (r#"new_gradient(["red", "blue"], #{ from: vec2(0.0, 0.0) })"#, "give 'from' and 'to'"),
            (r#"new_gradient(["red", "blue"], #{ center: vec2(0.0, 0.0), radius: 0 })"#, "'radius' must be a positive"),
            (r#"new_gradient(["red", "blue"], #{ angle: 1 })"#, "unknown option 'angle'"),
            (r#"new_gradient(["red", "blue"], #{ vertical: 1 })"#, "'vertical' should be true or false"),
            (r#"new_gradient(["red", "blue"], #{ vertical: true, radius: 3 })"#, "'vertical' runs down each path"),
            (r#"new_gradient(["red", "blue"], #{ from: [0], to: vec2(1.0, 0.0) })"#, "'from' should be a vec or [x, y]"),
            (r#"new_gradient(["red", "blue"], #{ from: "here", to: vec2(1.0, 0.0) })"#, "'from' should be a vec or [x, y]"),
            (r#"new_brush_style(3, "Ink Pen", #{ brush_size: 1.6 })"#, "expected a colour string, a gradient or image paint"),
        ] {
            let err = fails(&format!("let ok = 1;\n{};", script));
            assert!(err.contains(want) && err.contains("line 2"), "{}: {}", want, err);
        }
    }
}
