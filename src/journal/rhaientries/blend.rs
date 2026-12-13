//! `blend(a, b, t)`: a style, or settings, part way from `a` to `b`.
//!
//! Numbers, vecs and lists of numbers go between the two; colours go
//! between in linear light; what can't (a brush, a glyphset, a profile,
//! a gradient, a setting only one side has) is `a`'s below halfway and
//! `b`'s from halfway on. Two colours blend too. Maps (text settings, a text style's bundle, its
//! spans) are blended key by key; whole styles setting by setting.

use rhai::{Dynamic, Engine, Map};

use super::options::{setting_number, Settings};
use super::style::{BrushStyle, HandwritingStyle, Style};
use super::text_settings::{ParagraphStyle, TypeStyle};
use super::vec::{Vec2, Vec3, Vec4};
use super::RhaiResult;
use crate::journal::canvas::parse_color;

const CALLER: &str = "blend";

/// How far from `a` to `b` a blend is: from 0 to 1.
fn fraction(t: &Dynamic) -> RhaiResult<f64> {
    let t = setting_number(CALLER, "t", t)?;
    if !(0.0..=1.0).contains(&t) {
        return Err(format!("{}: t is how far from a to b, from 0 to 1, got {}", CALLER, t).into());
    }
    Ok(t)
}

fn switch(a: &Dynamic, b: &Dynamic, t: f64) -> Dynamic {
    if t < 0.5 { a.clone() } else { b.clone() }
}

fn lerp(a: f64, b: f64, t: f64) -> f64 {
    a + (b - a) * t
}

fn number(value: &Dynamic) -> Option<f64> {
    value.as_float().ok().or_else(|| value.as_int().ok().map(|n| n as f64))
}

fn linear(c: f32) -> f64 {
    let c = c as f64;
    if c <= 0.04045 { c / 12.92 } else { ((c + 0.055) / 1.055).powf(2.4) }
}

fn srgb(c: f64) -> u8 {
    let c = if c <= 0.0031308 { c * 12.92 } else { 1.055 * c.powf(1.0 / 2.4) - 0.055 };
    (c.clamp(0.0, 1.0) * 255.0).round() as u8
}

/// Two colours part way between, in linear light: `#rrggbb`, or `rgba()`
/// if it's not opaque.
fn colour(a: &str, b: &str, t: f64) -> Option<String> {
    let (a, b) = (parse_color(a).ok()?, parse_color(b).ok()?);
    let [r, g, bl] = [0, 1, 2].map(|i| srgb(lerp(linear(a[i]), linear(b[i]), t)));
    let alpha = lerp(a[3] as f64, b[3] as f64, t);
    Some(if alpha >= 0.999 {
        format!("#{:02x}{:02x}{:02x}", r, g, bl)
    } else {
        format!("rgba({}, {}, {}, {:.3})", r, g, bl, alpha)
    })
}

fn vec_between(a: &Dynamic, b: &Dynamic, t: f64) -> Option<Dynamic> {
    if let (Some(a), Some(b)) = (a.read_lock::<Vec2>(), b.read_lock::<Vec2>()) {
        return Some(Dynamic::from(Vec2::new(lerp(a.x, b.x, t), lerp(a.y, b.y, t))));
    }
    if let (Some(a), Some(b)) = (a.read_lock::<Vec3>(), b.read_lock::<Vec3>()) {
        let (a, b) = (a.coordinates(), b.coordinates());
        return Some(Dynamic::from(Vec3::new(lerp(a[0], b[0], t), lerp(a[1], b[1], t), lerp(a[2], b[2], t))));
    }
    if let (Some(a), Some(b)) = (a.read_lock::<Vec4>(), b.read_lock::<Vec4>()) {
        let (a, b) = (a.coordinates(), b.coordinates());
        return Some(Dynamic::from(Vec4::new(lerp(a[0], b[0], t), lerp(a[1], b[1], t), lerp(a[2], b[2], t), lerp(a[3], b[3], t))));
    }
    None
}

/// Two maps blended key by key; a key only one has is there on its side of
/// halfway.
fn maps(a: &Map, b: &Map, t: f64) -> RhaiResult<Map> {
    let mut out = Map::new();
    for (key, value) in a {
        match b.get(key) {
            Some(other) => {
                out.insert(key.clone(), value_between(value, other, t)?);
            }
            None if t < 0.5 => {
                out.insert(key.clone(), value.clone());
            }
            None => {}
        }
    }
    if t >= 0.5 {
        for (key, value) in b.iter().filter(|(key, _)| !a.contains_key(*key)) {
            out.insert(key.clone(), value.clone());
        }
    }
    Ok(out)
}

/// Two whole styles of one kind blended, setting by setting, from the
/// nearer one.
pub(super) fn settings<T: Settings>(a: &T, b: &T, t: f64) -> RhaiResult<T> {
    let mut out = if t < 0.5 { a.clone() } else { b.clone() };
    // A brush's inputs are its own: blended only if both are of one brush.
    let one_brush = T::KEYS.contains(&"brush") && a.get("brush").to_string() == b.get("brush").to_string();
    for &key in T::KEYS {
        if key == "brush" || (key == "inputs" && !one_brush) {
            continue;
        }
        let value = value_between(&a.get(key), &b.get(key), t)?;
        if !value.is_unit() {
            out.set(CALLER, key, &value)?;
        }
    }
    out.check(CALLER)?;
    Ok(out)
}

macro_rules! settings_between {
    ($a:expr, $b:expr, $t:expr, $($kind:ty),*) => {
        $(
            if let (Some(a), Some(b)) = ($a.read_lock::<$kind>(), $b.read_lock::<$kind>()) {
                return Ok(Dynamic::from(settings::<$kind>(&a, &b, $t)?));
            }
        )*
    };
}

/// Any two values part way between, as the module says.
fn value_between(a: &Dynamic, b: &Dynamic, t: f64) -> RhaiResult<Dynamic> {
    if let (Ok(a), Ok(b)) = (a.as_int(), b.as_int()) {
        return Ok(Dynamic::from_int(lerp(a as f64, b as f64, t).round() as rhai::INT));
    }
    if let (Some(a), Some(b)) = (number(a), number(b)) {
        return Ok(Dynamic::from_float(lerp(a, b, t) as rhai::FLOAT));
    }
    if let (Ok(a), Ok(b)) = (a.clone().into_immutable_string(), b.clone().into_immutable_string()) {
        if a == b {
            return Ok(a.into());
        }
        return Ok(colour(&a, &b, t).map_or_else(|| switch(&a.clone().into(), &b.clone().into(), t), Into::into));
    }
    if let Some(v) = vec_between(a, b, t) {
        return Ok(v);
    }
    if let (Some(xs), Some(ys)) = (a.read_lock::<rhai::Array>(), b.read_lock::<rhai::Array>()) {
        if xs.len() == ys.len() {
            return Ok(Dynamic::from_array(xs.iter().zip(ys.iter()).map(|(x, y)| value_between(x, y, t)).collect::<RhaiResult<_>>()?));
        }
        return Ok(switch(a, b, t));
    }
    if let (Some(x), Some(y)) = (a.read_lock::<Map>(), b.read_lock::<Map>()) {
        return Ok(Dynamic::from_map(maps(&x, &y, t)?));
    }
    settings_between!(a, b, t, Style, BrushStyle, HandwritingStyle, TypeStyle, ParagraphStyle);
    Ok(switch(a, b, t))
}

pub(super) fn register(engine: &mut Engine) {
    fn whole<T: Settings>(engine: &mut Engine) {
        engine.register_fn("blend", |a: T, b: T, t: Dynamic| -> RhaiResult<T> { settings(&a, &b, fraction(&t)?) });
    }
    whole::<Style>(engine);
    whole::<BrushStyle>(engine);
    whole::<HandwritingStyle>(engine);
    whole::<TypeStyle>(engine);
    whole::<ParagraphStyle>(engine);
    engine.register_fn("blend", |a: Map, b: Map, t: Dynamic| -> RhaiResult<Map> { maps(&a, &b, fraction(&t)?) });
    engine.register_fn("blend", |a: rhai::ImmutableString, b: rhai::ImmutableString, t: Dynamic| -> RhaiResult<String> {
        colour(&a, &b, fraction(&t)?).ok_or_else(|| format!("{}: '{}' and '{}' should be colours", CALLER, a, b).into())
    });
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn colours_go_between_in_linear_light() {
        assert_eq!(colour("#000000", "#ffffff", 0.0).unwrap(), "#000000");
        assert_eq!(colour("#000000", "#ffffff", 1.0).unwrap(), "#ffffff");
        // Halfway in linear light is lighter than halfway in sRGB.
        assert_eq!(colour("black", "white", 0.5).unwrap(), "#bcbcbc");
        assert!(colour("red", "not a colour", 0.5).is_none());
    }

    #[test]
    fn what_cant_go_between_switches_at_halfway() {
        let (a, b) = (Dynamic::from(true), Dynamic::from(false));
        assert!(value_between(&a, &b, 0.49).unwrap().as_bool().unwrap());
        assert!(!value_between(&a, &b, 0.5).unwrap().as_bool().unwrap());
        assert_eq!(value_between(&Dynamic::from_int(1), &Dynamic::from_int(4), 0.5).unwrap().as_int().unwrap(), 3);
    }
}
