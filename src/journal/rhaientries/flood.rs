//! `path.flood(style)` and `path.flood(style, options)`: a closed path's
//! inside laid flat in its style's colour, as a canvas (see fill.rs).

use parry2d::math::Vec2 as PVec;
use rhai::{Dynamic, Engine, Map};

use super::options::{check_keys, number, one_of, Settings};
use super::path::{fill_rule, holes_option};
use super::random::SharedRng;
use super::RhaiResult;
use super::{check_finite, Canvas, CanvasData, Path, Style, Vec2};
use crate::journal::fill::{Fill, Texture};
use crate::journal::hatch::FillRule;
use crate::journal::path_ops::{boolean, offset, region, BoolOp, Cap, Join};

const CALLER: &str = "flood";
const KEYS: [&str; 9] = ["fill_rule", "holes", "inset", "offset", "soft", "ragged", "grain", "texture", "wear"];

/// How a flood is laid, and the shape it's laid in: `path`'s inside under
/// its `fill_rule`, shrunk by its `inset`, its `holes` cut out.
pub(super) fn flood_of(caller: &str, path: &crate::journal::paths::StrokePath, o: &Map) -> RhaiResult<(crate::journal::paths::StrokePath, Fill)> {
    check_keys(caller, o, &KEYS)?;
    let num = |key: &str, ok: fn(f32) -> bool, wanted: &str| -> RhaiResult<f32> {
        match number(caller, o, key)? {
            None => Ok(0.0),
            Some(n) if n.is_finite() && ok(n) => Ok(n),
            Some(n) => Err(format!("{}: '{}' should be {}, got {}", caller, key, wanted, n).into()),
        }
    };
    let at_least_zero = |key: &str| num(key, |n| n >= 0.0, "at least 0");
    let (inset, soft, ragged) = (at_least_zero("inset")?, at_least_zero("soft")?, at_least_zero("ragged")?);
    let grain = num("grain", |n| (0.0..=1.0).contains(&n), "from 0 to 1")?;
    let wear = num("wear", |n| (0.0..=1.0).contains(&n), "from 0 to 1")?;
    let texture = match o.get("texture") {
        None => Texture::Flat,
        Some(v) => match one_of(caller, "texture", v, &["flat", "leaf", "wash"])?.as_str() {
            "leaf" => Texture::Leaf,
            "wash" => Texture::Wash,
            _ => Texture::Flat,
        },
    };
    let shift = match o.get("offset") {
        None => PVec::ZERO,
        Some(v) => match v.read_lock::<Vec2>() {
            Some(v) if v.x.is_finite() && v.y.is_finite() => PVec::new(v.x as f32, v.y as f32),
            _ => return Err(format!("{}: 'offset' should be a finite vec2, how far the colour is shifted, got {}", caller, v.type_name()).into()),
        },
    };
    let rule = fill_rule(caller, o)?;
    let holes = holes_option(caller, o)?;
    check_finite(caller, path)?;
    let mut shape = region(path, rule);
    if inset > 0.0 {
        shape = offset(&shape, -inset, FillRule::NonZero, Join::Round, Cap::Round);
    }
    if let Some(holes) = holes {
        check_finite(caller, &holes)?;
        shape = boolean(&shape, &holes, BoolOp::Subtract, FillRule::NonZero);
    }
    Ok((shape, Fill { offset: shift, soft, ragged, grain, texture, wear }))
}

fn flood(path: &Path, style: &Dynamic, o: &Map, rng: &SharedRng) -> RhaiResult<Canvas> {
    let style = Style::given(&format!("{}'s style", CALLER), style, &Style::default_style())?;
    let (shape, fill) = flood_of(CALLER, &path.get(), o)?;
    let (mut canvas, mut r) = CanvasData::for_call(rng);
    if !shape.commands().is_empty() {
        canvas.add_fill(shape, &style, fill, &mut r);
    }
    Ok(Canvas::new(canvas))
}

pub(super) fn register(engine: &mut Engine, rng: SharedRng) {
    let r = rng.clone();
    engine.register_fn("flood", move |path: &mut Path, style: Dynamic| flood(path, &style, &Map::new(), &r));
    engine.register_fn("flood", move |path: &mut Path, style: Dynamic, options: Map| flood(path, &style, &options, &rng));
}

#[cfg(test)]
mod tests {
    use super::super::{Canvas, JournalEngine};
    use crate::journal::fonts::FontBook;
    use std::rc::Rc;

    fn flooded(script: &str) -> Result<Canvas, String> {
        let book = FontBook::from_file(crate::journal::fonts::DEFAULT_GLYPHSETS).expect("glyphsets");
        let setup = r#"let red = new_style(new_brush_style("red", "Ink Pen", #{ brush_size: 2.0 }), new_handwriting_style());
            let square = new_rectangle(vec2(50, 50), 100, 100);"#;
        JournalEngine::new(Rc::new(book)).engine.eval::<Canvas>(&format!("{}\n{}", setup, script)).map_err(|e| e.to_string())
    }

    /// The area of a canvas's fills.
    fn area(c: &Canvas) -> f32 {
        c.borrow().strokes.iter().filter(|s| s.fill.is_some()).flat_map(|s| s.path.flattened(0.1)).map(|(ring, _)| {
            ring.iter().zip(ring.iter().cycle().skip(1)).map(|(a, b)| a.x * b.y - b.x * a.y).sum::<f32>() / 2.0
        }).sum::<f32>().abs()
    }

    #[test]
    fn a_flood_fills_its_shape_less_its_inset_and_holes() {
        assert!((area(&flooded("square.flood(red)").unwrap()) - 10000.0).abs() < 1.0);
        let inset = area(&flooded("square.flood(red, #{ inset: 5 })").unwrap());
        assert!((inset - 8100.0).abs() < 2.0, "{}", inset);
        let holed = area(&flooded("square.flood(red, #{ holes: new_rectangle(vec2(50, 50), 20, 20) })").unwrap());
        assert!((holed - 9600.0).abs() < 2.0, "{}", holed);
        // A map of a style's settings will do.
        assert!((area(&flooded(r#"square.flood(#{ color: "blue" })"#).unwrap()) - 10000.0).abs() < 1.0);
    }

    #[test]
    fn flood_mistakes_are_named() {
        for (script, wanted) in [
            (r#"square.flood(red, #{ soft: -1 })"#, "flood: 'soft' should be at least 0"),
            (r#"square.flood(red, #{ grain: 2 })"#, "flood: 'grain' should be from 0 to 1"),
            (r#"square.flood(red, #{ offset: 3 })"#, "'offset' should be a finite vec2"),
            (r#"square.flood(red, #{ edge: "soft" })"#, "flood"),
        ] {
            let Err(err) = flooded(script) else { panic!("{} ran", script) };
            assert!(err.contains(wanted), "{}\n  wanted: {}\n  got: {}", script, wanted, err);
        }
    }
}
