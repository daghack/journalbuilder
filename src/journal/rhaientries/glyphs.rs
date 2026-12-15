//! Glyphsets and glyphs for rhai scripts.
//!
//! Glyphsets come from the glyphset files (a journal's `glyphsets/` over
//! the library's, see fonts.rs and resources.rs),
//! each with its glyphs and the settings text is set with by default (a
//! type style can override them). A glyphset is a value: changing one
//! changes that copy, not the glyphset everywhere.
//!
//! ```rhai
//! let copper = glyphset("copper");                  // as its file sets it
//! copper.glyph_outline_gap = 0.08;                  // room between glyphs' outlines, in glyph scales
//! copper.space_width = 0.4;                         // a space's width, in glyph scales
//! copper.skew = 0.2;                                // italics: glyphs lean 0.2 radians, tops forward
//! copper.fallback = glyphset("loche_upper");        // where missing characters are looked for; () for nowhere
//! let tight = glyphset("loche_lower", #{ glyph_outline_gap: 0.0 });   // settings as options
//! let italic = glyphset("plain", #{ skew: 0.25 });
//! let ternary = ternary_glyphset("balanced_ternary");   // a..m -> 1..13, n..z -> -13..-1
//! glyphset_names();                                 // every glyphset, sorted
//! copper.name;
//! copper.characters();                              // the characters it has glyphs for
//! copper.variants("a");                             // every variant of a glyph
//!
//! // Glyphs sit at the origin with scale 1 until moved. A glyph's path spans
//! // -1..1, drawn at half its scale, so scale is its size in canvas units.
//! for (g, i) in ternary.glyphs("abc") {
//!     g.scale = 30.0;
//!     g.position = vec2(i * 40.0, 0.0);
//!     g.rotate_by(0.1);
//!     g.skew = 0.3;                                 // leant about its centre, before it's turned
//!     canvas.add(g, style);
//! }
//! canvas.add(glyphset("symbols").glyph("basic_eye", #{ scale: 50.0, position: vec2(0, 0) }), style);
//! ternary.glyph(-13);                               // a glyph by its name (or number)
//! ternary.glyph(balanced_ternary("+--"));           // or balanced-ternary value
//! row.translate_by(vec2(0, 40)).rotate_around(vec2(0, 0), 0.1);   // an array of glyphs as one
//!
//! // Glyphs, like paths and canvases, are shared: every copy of one (a
//! // variable, an array element, a loop variable) is the same glyph, so
//! // chains and loops change it. `.copy()` makes an independent one.
//! g.translate_by(vec2(1.0, 0.0)).scale_by(2.0);
//! let word = copper.glyphs("ink");
//! for (g, i) in word { g.position = vec2(i * 20.0, 0.0); }
//! canvas.add(word, style);   // adds copies of the glyphs' strokes
//! ```
//!
//! A character is looked for as it is in the glyphset and its fallbacks,
//! then in the other case; variant picks come from the engine's seeded
//! generator.

use rhai::{Array, Dynamic, Engine, EvalAltResult, Map, NativeCallContext};
use std::rc::Rc;

use super::options::{apply_props, float};
use super::random::SharedRng;
use rand::rngs::StdRng;
use super::canvas::TextRun;
use super::{Canvas, CanvasData, Path, Shared, Style, Vec2};
use crate::journal::fonts::{Font, Mapping};
use crate::journal::symbol::{joined_paths, Symbol};
use crate::journal::fill::Fill;
use crate::journal::hatch::FillRule;
use crate::journal::path_ops::region;
use crate::journal::fonts::FontBook;

use super::RhaiResult;

/// One placed glyph: a symbol with a position, scale and rotation (radians,
/// around its own centre). Shared like paths and canvases (see `Shared`).
pub type Glyph = Shared<Symbol>;

fn register_glyph(engine: &mut Engine) {
    engine.register_type_with_name::<Glyph>("Glyph")
        .register_fn("copy", Glyph::copy)
        .register_get_set("position",
            |g: &mut Glyph| { let p = g.borrow().position(); Vec2::new(p.x as f64, p.y as f64) },
            |g: &mut Glyph, position: Vec2| g.borrow_mut().set_position(position.into()))
        .register_get_set("scale",
            |g: &mut Glyph| Dynamic::from(g.borrow().scale() as f64),
            |g: &mut Glyph, scale: Dynamic| -> RhaiResult<()> {
                g.borrow_mut().set_scale(float("glyph.scale", "the scale", &scale)? as f32);
                Ok(())
            })
        .register_get_set("rotation",
            |g: &mut Glyph| Dynamic::from(g.borrow().rotation_rad() as f64),
            |g: &mut Glyph, rotation: Dynamic| -> RhaiResult<()> {
                g.borrow_mut().set_rotation_rad(float("glyph.rotation", "the rotation", &rotation)? as f32);
                Ok(())
            })
        .register_get_set("skew",
            |g: &mut Glyph| Dynamic::from(g.borrow().skew_rad() as f64),
            |g: &mut Glyph, skew: Dynamic| -> RhaiResult<()> {
                g.borrow_mut().set_skew_rad(skew_angle("glyph.skew", &skew)?);
                Ok(())
            })
        .register_get("is_blank", |g: &mut Glyph| g.borrow().is_blank())
        // Like the path functions, these change the glyph and return it, so
        // they chain.
        .register_fn("translate_by", |g: &mut Glyph, delta: Vec2| g.update(|s| s.translate_by(delta.into())))
        .register_fn("scale_by", |g: &mut Glyph, factor: Dynamic| -> RhaiResult<Glyph> {
            let factor = float("scale_by", "the scale", &factor)? as f32;
            Ok(g.update(|s| s.scale_by(factor)))
        })
        .register_fn("rotate_by", |g: &mut Glyph, rad: Dynamic| -> RhaiResult<Glyph> {
            let rad = float("rotate_by", "the angle", &rad)? as f32;
            Ok(g.update(|s| s.rotate_rad_by(rad)))
        })
        // The glyph's strokes, placed, as a new path. Empty for blanks.
        .register_fn("path", |g: &mut Glyph| Path::new(g.borrow().placed_strokepath()))
        // Its parts, placed, as paths by name: "glyph" alone for a glyph
        // its glyphset gives no parts.
        .register_fn("parts", |g: &mut Glyph| -> Map { glyph_parts(&g.borrow()) });
}

/// A glyph's parts, placed, as paths by name.
fn glyph_parts(glyph: &Symbol) -> Map {
    glyph.placed_parts().into_iter().map(|(name, path)| (name.into(), Dynamic::from(Path::new(path)))).collect()
}

/// Add (a copy of) a glyph's strokes to a canvas, gone over as the style's
/// hand goes, from `rng`, over its parts laid flat (see `add_fills`);
/// blanks add nothing.
pub(super) fn add_glyph(canvas: &mut CanvasData, glyph: &Glyph, style: &Style, rng: &mut StdRng) -> RhaiResult<()> {
    let glyph = glyph.borrow();
    if !glyph.is_blank() {
        add_fills(canvas, std::slice::from_ref(&*glyph), style, rng)?;
        let path = glyph.placed_strokepath();
        super::check_finite("add_glyph", &path)?;
        if !path.commands().is_empty() {
            canvas.add_text_path(path, TextRun { glyphs: 1, mid_word: false }, style, rng);
        }
    }
    Ok(())
}

/// Add glyphs' strokes to a canvas, as `add_glyph` does, joined up where
/// their glyphset joins (see `symbol::joined_paths`), but not to a glyph
/// where `breaks` says so.
pub(super) fn add_glyphs(canvas: &mut CanvasData, glyphs: &[Symbol], breaks: impl Fn(usize) -> bool, style: &Style, rng: &mut StdRng) -> RhaiResult<()> {
    for (span, path) in joined_paths(glyphs, breaks) {
        add_fills(canvas, &glyphs[span.clone()], style, rng)?;
        super::check_finite("add_glyph", &path)?;
        if !path.commands().is_empty() {
            canvas.add_text_path(path, TextRun::of(glyphs, span), style, rng);
        }
    }
    Ok(())
}

/// Lay the glyphs' parts that are laid flat (see `symbol::is_fill_part`)
/// in `style`'s colour, each glyph's as one fill, before their strokes are
/// drawn over them. Their parts come as their insides (see `fonts::whole`),
/// which the nonzero rule lays together.
pub(super) fn add_fills(canvas: &mut CanvasData, glyphs: &[Symbol], style: &Style, rng: &mut StdRng) -> RhaiResult<()> {
    for fills in glyphs.iter().filter_map(Symbol::placed_fills) {
        super::check_finite("add_glyph", &fills)?;
        let shape = region(&fills, FillRule::NonZero);
        if !shape.commands().is_empty() {
            canvas.add_fill(shape, style, Fill::default(), rng);
        }
    }
    Ok(())
}

/// Glyphs from a rhai array, failing on anything that isn't one.
pub(super) fn glyph_array(caller: &str, glyphs: Array) -> RhaiResult<Vec<Glyph>> {
    glyphs.into_iter().enumerate().map(|(i, g)| {
        let type_name = g.type_name();
        g.try_cast::<Glyph>()
            .ok_or_else(|| format!("{}: item {} is a {}, not a Glyph", caller, i, type_name).into())
    }).collect()
}

/// A glyphset from the book, by name.
pub(super) fn named(book: &FontBook, caller: &str, name: &str) -> RhaiResult<Font> {
    book.font(name).ok_or_else(|| format!("{}: no glyphset named '{}'; glyphsets: {}", caller, name, book.names().join(", ")).into())
}

/// A glyphset, or a glyphset's name, as `fallback` takes; `()` for none.
fn fallback_font(book: &FontBook, caller: &str, value: Dynamic) -> RhaiResult<Option<Box<Font>>> {
    if value.is_unit() {
        return Ok(None);
    }
    if value.is::<Font>() {
        return Ok(Some(Box::new(value.cast::<Font>())));
    }
    let type_name = value.type_name();
    let name = value.into_immutable_string()
        .map_err(|_| -> Box<EvalAltResult> { format!("{}: a fallback is a glyphset, a glyphset's name or (), got {}", caller, type_name).into() })?;
    Ok(Some(Box::new(named(book, caller, &name)?)))
}

fn set_padding(font: &mut Font, caller: &str, value: &Dynamic) -> RhaiResult<()> {
    let padding = float(caller, "glyph_outline_gap", value)?;
    if padding < 0.0 {
        return Err(format!("{}: glyph_outline_gap can't be negative, got {}", caller, padding).into());
    }
    font.character_padding = padding as f32;
    Ok(())
}

/// A skew: an angle in radians short of a right angle either way.
pub(super) fn skew_angle(caller: &str, value: &Dynamic) -> RhaiResult<f32> {
    let skew = float(caller, "the skew", value)?;
    if !(skew.abs() < std::f64::consts::FRAC_PI_2) {
        return Err(format!("{}: skew must be an angle in radians between -PI() / 2 and PI() / 2, got {}", caller, skew).into());
    }
    Ok(skew as f32)
}

fn set_space(font: &mut Font, caller: &str, value: &Dynamic) -> RhaiResult<()> {
    let width = float(caller, "space_width", value)?;
    if !(width > 0.0) {
        return Err(format!("{}: space_width must be positive, got {}", caller, width).into());
    }
    font.space_width = width as f32;
    Ok(())
}

/// A setting as scripts read it: by way of its shortest decimal form, so
/// 0.3 reads back as 0.3 rather than 0.30000001192092896.
fn setting(value: f32) -> Dynamic {
    Dynamic::from(value.to_string().parse::<f64>().expect("a float's string form parses"))
}

/// A glyph's name, from a string, a number (as `ternary.glyph(-13)`) or a
/// balanced-ternary value (its number).
fn glyph_key(key: &Dynamic) -> String {
    match key.clone().try_cast::<super::generate::BalancedTernary>() {
        Some(bt) => bt.value().map_or_else(|| bt.to_string(), |n| n.to_string()),
        None => key.to_string(),
    }
}

/// The glyphset's own glyph for a character or name: its first variant.
/// (Its fallbacks aren't looked in; `glyphs` sets text as text is set.)
fn glyph(f: &Font, key: &Dynamic) -> RhaiResult<Glyph> {
    let key = glyph_key(key);
    f.variants(&key).and_then(|v| v.into_iter().next()).map(Glyph::new)
        .ok_or_else(|| format!("glyph: glyphset '{}' has no glyph '{}'", f.name(), key).into())
}

/// What `glyphset.block` takes, besides a glyph's properties.
const BLOCK_KEYS: [&str; 7] = ["rows", "frame", "corner", "inset", "gap", "squeeze", "aspect"];

/// `glyphset.block(text[, options])`: the glyphs of `text` (a string, each
/// character as `glyphs` picks it, or an array of glyph names, as `glyph`
/// takes them), spaces left out, composed into one glyph in a frame (see
/// `cartouche::block`).
fn block(ctx: &NativeCallContext, f: &Font, text: &Dynamic, options: Map, book: &FontBook, rng: &SharedRng) -> RhaiResult<Glyph> {
    use crate::journal::cartouche::{self, BlockSettings, Frame};
    use super::options::{check_keys, number, one_of};
    const CALLER: &str = "glyphset.block";
    let known: Vec<&str> = BLOCK_KEYS.iter().chain(GLYPH_PROPS.iter()).copied().collect();
    check_keys(CALLER, &options, &known)?;
    let glyphs: Vec<Symbol> = if text.is_string() {
        f.build(&text.clone().into_string()?, book, &mut *rng.borrow_mut())
    } else if text.is_array() {
        text.clone().into_array()?.iter().map(|key| glyph(f, key).map(|g| g.get())).collect::<RhaiResult<_>>()?
    } else {
        return Err(format!("{}: the text should be a string or an array of glyph names, got {}", CALLER, text.type_name()).into());
    };
    let glyphs: Vec<Symbol> = glyphs.into_iter().filter(|g| !g.is_blank()).collect();
    if !(1..=9).contains(&glyphs.len()) {
        return Err(format!("{}: a block holds from 1 to 9 glyphs, got {}", CALLER, glyphs.len()).into());
    }
    let rows = match options.get("rows") {
        None => cartouche::default_rows(glyphs.len()),
        Some(v) => {
            let rows = v.clone().into_array().ok()
                .and_then(|rows| rows.iter().map(|n| n.as_int().ok().filter(|&n| n >= 1).map(|n| n as usize)).collect::<Option<Vec<usize>>>())
                .filter(|rows| !rows.is_empty())
                .ok_or_else(|| format!("{}: 'rows' should be an array of whole numbers from 1, how many glyphs each row holds, got {}", CALLER, v))?;
            if rows.iter().sum::<usize>() != glyphs.len() {
                return Err(format!("{}: 'rows' should hold the block's {} glyphs between them, but holds {}", CALLER, glyphs.len(), rows.iter().sum::<usize>()).into());
            }
            rows
        }
    };
    let frame = match options.get("frame") {
        None => Frame::Round,
        Some(v) => Frame::from_name(&one_of(CALLER, "frame", v, &Frame::NAMES)?).expect("one of the names"),
    };
    let between = |key: &str, default: f32, lo: f32, hi: f32| -> RhaiResult<f32> {
        match number(CALLER, &options, key)? {
            None => Ok(default),
            Some(n) if n >= lo && n <= hi => Ok(n),
            Some(n) => Err(format!("{}: '{}' should be from {} to {}, got {}", CALLER, key, lo, hi, n).into()),
        }
    };
    let settings = BlockSettings {
        rows,
        frame,
        corner: between("corner", 0.35, 0.0, 1.0)?,
        inset: between("inset", 0.16, 0.0, 0.9)?,
        gap: between("gap", 0.08, 0.0, 1.0)?,
        squeeze: super::art::flag(CALLER, &options, "squeeze", true)?,
        aspect: between("aspect", 1.0, 0.1, 10.0)?,
    };
    let block = Glyph::new(cartouche::block(&glyphs, &settings, f.character_padding));
    let props: Map = options.into_iter().filter(|(k, _)| GLYPH_PROPS.contains(&k.as_str())).collect();
    apply_props(ctx, CALLER, block, props, &GLYPH_PROPS)
}

/// What `glyphset` and `ternary_glyphset` take, as a glyphset's properties.
const GLYPHSET_PROPS: [&str; 5] = ["glyph_outline_gap", "space_width", "skew", "joined", "fallback"];
/// What `glyphset.glyph` takes, as a glyph's properties.
pub(super) const GLYPH_PROPS: [&str; 4] = ["position", "scale", "rotation", "skew"];

pub fn register(engine: &mut Engine, symdict: Rc<FontBook>, rng: SharedRng) {
    engine.register_type_with_name::<Font>("Glyphset");
    register_glyph(engine);

    let book = symdict;
    let b = book.clone();
    engine.register_fn("glyphset", move |name: &str| named(&b, "glyphset", name));
    let b = book.clone();
    engine.register_fn("glyphset", move |ctx: NativeCallContext, name: &str, options: Map| -> RhaiResult<Font> {
        apply_props(&ctx, "glyphset", named(&b, "glyphset", name)?, options, &GLYPHSET_PROPS)
    });
    let ternary = |book: &FontBook, name: &str| -> RhaiResult<Font> {
        let mut font = named(book, "ternary_glyphset", name)?;
        font.mapping = Mapping::BalancedTernary;
        Ok(font)
    };
    let b = book.clone();
    engine.register_fn("ternary_glyphset", move |name: &str| ternary(&b, name));
    let b = book.clone();
    engine.register_fn("ternary_glyphset", move |ctx: NativeCallContext, name: &str, options: Map| -> RhaiResult<Font> {
        apply_props(&ctx, "ternary_glyphset", ternary(&b, name)?, options, &GLYPHSET_PROPS)
    });
    let b = book.clone();
    engine.register_fn("glyphset_names", move || -> Array { b.names().into_iter().map(Dynamic::from).collect() });

    engine.register_get("name", |f: &mut Font| f.name().to_string());
    engine.register_get_set("glyph_outline_gap",
        |f: &mut Font| setting(f.character_padding),
        |f: &mut Font, value: Dynamic| set_padding(f, "glyphset.glyph_outline_gap", &value));
    engine.register_get_set("space_width",
        |f: &mut Font| setting(f.space_width),
        |f: &mut Font, value: Dynamic| set_space(f, "glyphset.space_width", &value));
    engine.register_get_set("skew",
        |f: &mut Font| setting(f.skew),
        |f: &mut Font, value: Dynamic| -> RhaiResult<()> {
            f.skew = skew_angle("glyphset.skew", &value)?;
            Ok(())
        });
    // Whether a cursive glyphset's words are joined up: true from a file
    // with `joins`, and only ever true for one.
    engine.register_get_set("joined",
        |f: &mut Font| f.joined,
        |f: &mut Font, joined: bool| -> RhaiResult<()> {
            if joined && !f.joins() {
                return Err(format!("glyphset.joined: glyphset '{}' has no joins, so can't join up", f.name()).into());
            }
            f.joined = joined;
            Ok(())
        });
    let b = book.clone();
    engine.register_get_set("fallback",
        |f: &mut Font| f.fallback.as_deref().map_or(Dynamic::UNIT, |fallback| Dynamic::from(fallback.clone())),
        move |f: &mut Font, value: Dynamic| -> RhaiResult<()> {
            f.fallback = fallback_font(&b, "glyphset.fallback", value)?;
            Ok(())
        });
    engine.register_fn("characters", |f: &mut Font| -> Array { f.characters().into_iter().map(Dynamic::from).collect() });
    engine.register_fn("variants", |f: &mut Font, key: Dynamic| -> RhaiResult<Array> {
        let key = glyph_key(&key);
        let variants = f.variants(&key)
            .ok_or_else(|| format!("variants: glyphset '{}' has no glyph '{}'", f.name(), key))?;
        Ok(variants.into_iter().map(|symbol| Dynamic::from(Glyph::new(symbol))).collect())
    });
    engine.register_fn("glyph", |f: &mut Font, key: Dynamic| glyph(f, &key));
    engine.register_fn("glyph", |ctx: NativeCallContext, f: &mut Font, key: Dynamic, options: Map| -> RhaiResult<Glyph> {
        apply_props(&ctx, "glyph", glyph(f, &key)?, options, &GLYPH_PROPS)
    });
    let (b, r) = (book.clone(), rng.clone());
    engine.register_fn("block", move |ctx: NativeCallContext, f: &mut Font, text: Dynamic| -> RhaiResult<Glyph> {
        block(&ctx, f, &text, Map::new(), &b, &r)
    });
    let (b, r) = (book.clone(), rng.clone());
    engine.register_fn("block", move |ctx: NativeCallContext, f: &mut Font, text: Dynamic, options: Map| -> RhaiResult<Glyph> {
        block(&ctx, f, &text, options, &b, &r)
    });
    let b = book;
    let r = rng.clone();
    engine.register_fn("glyphs", move |font: &mut Font, text: &str| -> Array {
        font.build(text, &b, &mut *r.borrow_mut())
            .into_iter()
            .map(|symbol| Dynamic::from(Glyph::new(symbol)))
            .collect()
    });

    // Glyphs drawn on a canvas draw on its stream.
    engine.register_fn("add", |canvas: &mut Canvas, glyph: Glyph, style: Style| -> RhaiResult<Canvas> {
        canvas.borrow_mut().drawing(|data, rng| add_glyph(data, &glyph, &style, rng))?;
        Ok(canvas.clone())
    });
    // Each part in the style styles has under its name, as canvas.add(parts, styles).
    engine.register_fn("add", |canvas: &mut Canvas, glyph: Glyph, styles: Map| -> RhaiResult<Canvas> {
        let parts = glyph_parts(&glyph.borrow());
        super::canvas::add_parts(canvas, parts, styles)
    });
    engine.register_fn("add", |canvas: &mut Canvas, glyphs: Array, style: Style| -> RhaiResult<Canvas> {
        let glyphs = glyph_array("canvas.add", glyphs)?;
        let glyphs: Vec<Symbol> = glyphs.iter().map(|g| g.borrow().clone()).collect();
        canvas.borrow_mut().drawing(|data, rng| add_glyphs(data, &glyphs, |_| false, &style, rng))?;
        Ok(canvas.clone())
    });
    // An array of glyphs moved, scaled or turned as one: each glyph
    // changed in place, the array returned.
    engine.register_fn("translate_by", |glyphs: &mut Array, delta: Vec2| -> RhaiResult<Array> {
        let delta: parry2d::math::Vec2 = delta.into();
        for g in glyph_array("translate_by", glyphs.clone())? {
            g.borrow_mut().translate_by(delta);
        }
        Ok(glyphs.clone())
    });
    engine.register_fn("scale_by", |glyphs: &mut Array, factor: Dynamic| -> RhaiResult<Array> {
        let factor = float("scale_by", "the scale", &factor)? as f32;
        for g in glyph_array("scale_by", glyphs.clone())? {
            let mut s = g.borrow_mut();
            let p = s.position();
            s.set_position(p * factor);
            s.scale_by(factor);
        }
        Ok(glyphs.clone())
    });
    engine.register_fn("rotate_around", |glyphs: &mut Array, point: Vec2, rad: Dynamic| -> RhaiResult<Array> {
        let rad = float("rotate_around", "the angle", &rad)? as f32;
        let point: parry2d::math::Vec2 = point.into();
        let (sin, cos) = rad.sin_cos();
        for g in glyph_array("rotate_around", glyphs.clone())? {
            let mut s = g.borrow_mut();
            let d = s.position() - point;
            s.set_position(point + parry2d::math::Vec2::new(d.x * cos - d.y * sin, d.x * sin + d.y * cos));
            s.rotate_rad_by(rad);
        }
        Ok(glyphs.clone())
    });
}

#[cfg(test)]
mod tests {
    use super::super::JournalEngine;
    use super::*;

    fn engine() -> JournalEngine {
        let symd = FontBook::from_file(crate::journal::fonts::DEFAULT_GLYPHSETS).expect("Failed to load fonts.json");
        JournalEngine::new(Rc::new(symd))
    }

    fn eval<T: Clone + 'static>(script: &str) -> T {
        engine().engine.eval::<T>(script).expect("script should evaluate")
    }

    fn fails(script: &str) -> String {
        engine().engine.run(script).expect_err("script should fail").to_string()
    }

    #[test]
    fn ternary_font_maps_letters_to_balanced_symbols() {
        let ok: bool = eval(r#"
            let t = ternary_glyphset("balanced_ternary");
            let g = t.glyphs("aZ ");
            let want = [1, -1, 0];
            let same = true;
            for (key, i) in want {
                if g[i].path().to_string() != t.glyph(key).path().to_string() { same = false; }
            }
            same
        "#);
        assert!(ok);
    }

    #[test]
    fn fonts_list_their_glyphs() {
        let names: Array = eval(r#"glyphset("symbols").characters()"#);
        let names: Vec<String> = names.into_iter().map(|n| n.into_string().unwrap()).collect();
        let archangel: Vec<String> = (0..7).map(|i| format!("archangel_{}", i)).collect();
        assert!(archangel.iter().all(|name| names.contains(name)), "{:?}", names);
        let ok: bool = eval(r#"
            glyphset_names().contains("copper") && glyphset("copper").name == "copper"
                && glyphset("copper").variants("a").len() == 4 && glyphset("balanced_ternary").glyph(3).scale == 1.0 && glyphset("symbols").glyph("archangel_3").scale == 1.0
        "#);
        assert!(ok);
    }

    #[test]
    fn font_settings_can_be_changed() {
        let values: Array = eval(r#"
            let f = glyphset("loche_lower");
            let file = f.glyph_outline_gap;
            f.glyph_outline_gap = 0.3;
            f.space_width = 1;
            let g = glyphset("loche_lower", #{ glyph_outline_gap: 0, space_width: 0.2, fallback: "loche_upper" });
            let wide = f.glyphs("a")[0].path();
            [file, f.glyph_outline_gap, f.space_width, g.glyph_outline_gap, g.space_width, g.fallback.name, glyphset("loche_lower").glyph_outline_gap]
        "#);
        assert_eq!(values[1].as_float().unwrap(), 0.3);
        assert_eq!(values[2].as_float().unwrap(), 1.0);
        assert_eq!(values[3].as_float().unwrap(), 0.0);
        assert!((values[4].as_float().unwrap() - 0.2).abs() < 1e-6);
        assert_eq!(values[5].clone().into_string().unwrap(), "loche_upper");
        assert_eq!(values[0].as_float().unwrap(), values[6].as_float().unwrap(), "changing a copy leaves the font file's alone");
        // A fallback can be dropped.
        let ok: bool = eval(r#"let c = glyphset("copper"); c.fallback = (); c.fallback == ()"#);
        assert!(ok);
    }

    #[test]
    fn skew_leans_glyphs_tops_forward() {
        // The X's strokes run corner to corner, 1 unit apart at scale 1:
        // leant, its top corners move right and its bottom ones left, by
        // tan(skew) of half that each.
        let values: Array = eval(r#"
            let upright = glyphset("symbols").glyph("X").path().bounds();
            let g = glyphset("symbols").glyph("X");
            g.skew = 0.4;
            let leant = g.path().bounds();
            let f = glyphset("plain", #{ skew: 0.25 });
            let it = glyphset("plain");
            it.skew = -0.1;
            [upright.width, leant.width, g.skew, f.skew, f.glyphs("a b")[0].skew, f.glyphs("a b")[1].skew, it.skew, glyphset("plain").skew]
        "#);
        let f = |i: usize| values[i].as_float().unwrap();
        assert!((f(1) - f(0) - 0.4f64.tan()).abs() < 1e-3, "{} -> {}", f(0), f(1));
        assert!((f(2) - 0.4).abs() < 1e-6 && f(3) == 0.25 && (f(4) - 0.25).abs() < 1e-6);
        assert_eq!(f(5), 0.0, "spaces aren't leant");
        assert_eq!((f(6), f(7)), (-0.1, 0.0));
    }

    #[test]
    fn leant_text_along_a_path_is_set_as_closely_as_upright() {
        // Leaning glyphs mustn't open up the spaces between them: the line
        // is longer by about one glyph's lean, not every glyph's.
        let widths: Array = eval(r#"
            let s = new_style(new_brush_style("black", "Ink Pen", #{ brush_size: 1.0 }), new_handwriting_style());
            let line = new_line(vec2(0.0, 0.0), vec2(4000.0, 0.0));
            let text = "the quick brown fox jumps over the lazy dog";
            [line.fill_with_text(text, #{ style: s, type: new_type_style(glyphset("plain"), 20.0) })[0].bounds().width,
             line.fill_with_text(text, #{ style: s, type: new_type_style(glyphset("plain", #{ skew: 0.3 }), 20.0) })[0].bounds().width]
        "#);
        let (upright, leant) = (widths[0].as_float().unwrap(), widths[1].as_float().unwrap());
        assert!((leant - upright).abs() < 0.3f64.tan() * 20.0, "{} -> {}", upright, leant);
    }

    #[test]
    fn glyph_scale_is_its_size() {
        // Paths span -1..1 and are drawn at half the scale: a glyph at scale
        // 2 is its path as stored, 2 units across for a 2-unit wide path.
        let width: f64 = eval(r#"
            let p = glyphset("symbols").glyph("X").scale_by(2.0).path();
            p.bounds().width
        "#);
        assert!((width - 2.0).abs() < 1e-3, "{}", width);
    }

    #[test]
    fn glyph_properties_and_chained_transforms() {
        let values: Array = eval(r#"
            let g = glyphset("symbols").glyph("basic_eye");
            g.scale = 10.0;
            g.position = vec2(1.0, 2.0);
            g.rotation = 0.5;
            g = g.translate_by(vec2(1.0, 1.0)).scale_by(3.0).rotate_by(0.25);
            [g.scale, g.position.x, g.position.y, g.rotation]
        "#);
        let values: Vec<f64> = values.into_iter().map(|v| v.as_float().unwrap()).collect();
        assert_eq!(values, vec![30.0, 2.0, 3.0, 0.75]);
    }

    #[test]
    fn spaces_are_blank_glyphs_and_add_nothing() {
        let script = r#"
            let style = new_style(new_brush_style("black", "Ink Pen", #{ brush_size: 1.0 }), new_handwriting_style());
            let g = glyphset("loche_upper").glyphs("a b");
            if !g[1].is_blank || g[0].is_blank { throw "expected only the space to be blank"; }
            let canvas = new_canvas();
            canvas.add(g, style);
            let page = new_page();
            page.add(canvas);
            journal_entry.add(page);
        "#;
        let entry = engine().build_entry_str(script).expect("script should run");
        assert_eq!(entry.pages[0].canvases()[0].strokes.len(), 2);
    }

    #[test]
    fn fonts_fall_back_and_to_the_other_case() {
        // copper has no '?' but falls back to loche_upper, which has; it has
        // no capital Q, but has a q; loche_upper's capitals set lowercase.
        let missing: rhai::Map = eval(r#"
            glyphset("copper").glyphs("?Q");
            glyphset("loche_upper").glyphs("abc");
            missing_glyphs()
        "#);
        assert!(missing.is_empty(), "{:?}", missing);
        let missing: rhai::Map = eval(r#"
            let c = glyphset("copper");
            c.fallback = ();
            c.glyphs("?");
            missing_glyphs()
        "#);
        assert!(missing.contains_key("?"), "without its fallback copper has no '?'");
    }

    #[test]
    fn unknown_fonts_and_glyphs_fail_at_their_line() {
        for (script, want) in [
            ("let ok = 1;\nternary_glyphset(\"no_such_font\");", "ternary_glyphset: no glyphset named 'no_such_font'"),
            ("let ok = 1;\nglyphset(\"coper\");", "glyphset: no glyphset named 'coper'; glyphsets: "),
            ("let ok = 1;\nglyphset(\"copper\", #{ padding: 1 });", "glyphset: unknown option 'padding'"),
            ("let ok = 1;\nglyphset(\"copper\", #{ glyph_outline_gap: -1 });", "glyph_outline_gap can't be negative"),
            ("let ok = 1;\nlet f = glyphset(\"copper\"); f.space_width = 0;", "space_width must be positive"),
            ("let ok = 1;\nglyphset(\"copper\", #{ skew: 2 });", "glyphset: glyphset.skew: skew must be an angle in radians between"),
            ("let ok = 1;\nlet g = glyphset(\"copper\").glyph(\"a\"); g.skew = -1.6;", "glyph.skew: skew must be an angle"),
            ("let ok = 1;\nlet f = glyphset(\"copper\"); f.fallback = 3;", "a fallback is a glyphset, a glyphset's name or ()"),
            ("let ok = 1;\nglyphset(\"symbols\").glyph(\"no_such_glyph\");", "glyph: glyphset 'symbols' has no glyph 'no_such_glyph'"),
            ("let ok = 1;\nnew_canvas().add([glyphset(\"symbols\").glyph(\"X\"), 3], new_style(new_brush_style(\"black\", \"Ink Pen\", #{ brush_size: 1.0 }), new_handwriting_style()));", "canvas.add: item 1"),
        ] {
            let err = fails(script);
            assert!(err.contains(want) && err.contains("line 2"), "{}: {}", want, err);
        }
    }
}
