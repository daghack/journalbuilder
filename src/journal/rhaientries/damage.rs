//! What can have happened to a page (`page.add(effect)`): water, bled ink, fire,
//! folds, crumpling, tears, the sun and stains, and how it was printed and
//! bound: worn print, a gutter and deckled edges (see `journal::damage`).

use rhai::{Engine, EvalAltResult, Map};
use parry2d::math::Vec2 as PVec;
use super::options::{check_keys, number};
use super::{Path, RhaiResult};
use crate::journal::canvas::parse_color;
use crate::journal::damage::{Bleed, Crumple, Deckle, Effect, Fire, Fold, Gutter, Side, Stains, Sun, Tear, Wear};
use crate::journal::water::Water;

/// Each of `fields` set from the option of its name, if it's given: a
/// number of at least 0.
fn amounts(caller: &str, options: &Map, fields: &mut [(&str, &mut f32)]) -> RhaiResult<()> {
    for (key, into) in fields {
        if let Some(v) = number(caller, options, key)? {
            if !(v >= 0.0 && v.is_finite()) {
                return Err(format!("{}: '{}' must be at least 0, got {}", caller, key, v).into());
            }
            **into = v;
        }
    }
    Ok(())
}

/// As `amounts`, for sizes that can't be 0.
fn sizes(caller: &str, options: &Map, fields: &mut [(&str, &mut f32)]) -> RhaiResult<()> {
    amounts(caller, options, fields)?;
    match fields.iter().find(|(_, v)| **v <= 0.0) {
        Some((key, v)) => Err(format!("{}: '{}' must be positive, got {}", caller, key, v).into()),
        None => Ok(()),
    }
}

fn whole(caller: &str, options: &Map, key: &str) -> RhaiResult<Option<u32>> {
    match number(caller, options, key)? {
        None => Ok(None),
        Some(v) if v >= 0.0 && v.fract() == 0.0 && v <= u32::MAX as f32 => Ok(Some(v as u32)),
        Some(v) => Err(format!("{}: '{}' must be a whole number of at least 0, got {}", caller, key, v).into()),
    }
}

fn seed(caller: &str, options: &Map) -> RhaiResult<u32> {
    Ok(whole(caller, options, "seed")?.unwrap_or(0))
}

/// `path`'s subpaths as points, followed as closely as `tolerance` asks,
/// and whether each is closed.
fn flattened(caller: &str, options: &Map, path: &Path) -> RhaiResult<Vec<(Vec<PVec>, bool)>> {
    let tolerance = number(caller, options, "tolerance")?.unwrap_or(0.5);
    if !(tolerance > 0.0) {
        return Err(format!("{}: 'tolerance' must be positive, got {}", caller, tolerance).into());
    }
    Ok(path.borrow().flattened(tolerance))
}

/// `path`'s subpaths, each taken as closed.
fn region(caller: &str, options: &Map, what: &str, path: &Path) -> RhaiResult<Vec<Vec<PVec>>> {
    let out: Vec<Vec<PVec>> = flattened(caller, options, path)?.into_iter().map(|(points, _)| points).filter(|p| p.len() >= 3).collect();
    if out.is_empty() {
        return Err(format!("{}: {} encloses nothing", caller, what).into());
    }
    Ok(out)
}

/// `new_water_damage(region[, options])`: water damage over a closed region.
fn water(wet: Path, options: Map) -> RhaiResult<Effect> {
    const CALLER: &str = "new_water_damage";
    check_keys(CALLER, &options, &["seed", "edge", "rings", "ring_gap", "stain", "lift", "bleed", "halo", "runs", "run_length", "cockle", "tide", "wet_ink", "browning", "tolerance"])?;
    let mut w = Water::new(region(CALLER, &options, "the region", &wet)?);
    w.seed = seed(CALLER, &options)?;
    if let Some(v) = whole(CALLER, &options, "rings")? { w.rings = v; }
    amounts(CALLER, &options, &mut [
        ("edge", &mut w.edge), ("ring_gap", &mut w.ring_gap), ("stain", &mut w.stain), ("lift", &mut w.lift), ("bleed", &mut w.bleed),
        ("halo", &mut w.halo), ("runs", &mut w.runs), ("run_length", &mut w.run_length), ("cockle", &mut w.cockle), ("browning", &mut w.browning),
    ])?;
    for (key, into) in [("tide", &mut w.tide), ("wet_ink", &mut w.wet_ink)] {
        if let Some(c) = options.get(key) {
            let c = c.clone().into_string().map_err(|t| -> Box<EvalAltResult> { format!("{}: '{}' should be a colour, got {}", CALLER, key, t).into() })?;
            let rgba = parse_color(&c).map_err(|e| -> Box<EvalAltResult> { format!("{}: {}", CALLER, e).into() })?;
            *into = [rgba[0], rgba[1], rgba[2]];
        }
    }
    Ok(Effect::Water(w))
}

/// `new_ink_bleed([options])`: the whole page's ink.
fn ink_bleed(options: Map) -> RhaiResult<Effect> {
    const CALLER: &str = "new_ink_bleed";
    check_keys(CALLER, &options, &["seed", "bleed", "halo", "runs", "run_length", "grain"])?;
    let mut b = Bleed { seed: seed(CALLER, &options)?, ..Bleed::default() };
    amounts(CALLER, &options, &mut [("bleed", &mut b.bleed), ("halo", &mut b.halo), ("runs", &mut b.runs), ("run_length", &mut b.run_length), ("grain", &mut b.grain)])?;
    if b.grain > 1.0 {
        return Err(format!("{}: 'grain' must be from 0 to 1, got {}", CALLER, b.grain).into());
    }
    Ok(Effect::Bleed(b))
}

/// `new_fire_damage(region[, options])`: a closed region burnt away.
fn fire(burnt: Path, options: Map) -> RhaiResult<Effect> {
    const CALLER: &str = "new_fire_damage";
    check_keys(CALLER, &options, &["seed", "edge", "char", "brown", "pinholes", "soot", "curl", "tolerance"])?;
    let mut f = Fire::new(region(CALLER, &options, "the region", &burnt)?);
    f.seed = seed(CALLER, &options)?;
    amounts(CALLER, &options, &mut [("edge", &mut f.edge), ("char", &mut f.char), ("brown", &mut f.brown), ("pinholes", &mut f.pinholes), ("soot", &mut f.soot), ("curl", &mut f.curl)])?;
    Ok(Effect::Fire(f))
}

/// `new_fold(lines[, options])`: folded along each subpath.
fn fold(lines: Path, options: Map) -> RhaiResult<Effect> {
    const CALLER: &str = "new_fold";
    check_keys(CALLER, &options, &["seed", "depth", "reach", "wear", "grime", "valley", "tolerance"])?;
    let lines: Vec<Vec<PVec>> = flattened(CALLER, &options, &lines)?.into_iter().map(|(points, _)| points).filter(|p| p.len() >= 2).collect();
    if lines.is_empty() {
        return Err(format!("{}: there's no line to fold along", CALLER).into());
    }
    let mut f = Fold::new(lines);
    f.seed = seed(CALLER, &options)?;
    amounts(CALLER, &options, &mut [("depth", &mut f.depth), ("wear", &mut f.wear), ("grime", &mut f.grime)])?;
    sizes(CALLER, &options, &mut [("reach", &mut f.reach)])?;
    if let Some(v) = options.get("valley") {
        f.valley = v.as_bool().map_err(|t| -> Box<EvalAltResult> { format!("{}: 'valley' should be true or false, got {}", CALLER, t).into() })?;
    }
    Ok(Effect::Fold(f))
}

/// `new_crumple([options])`: the whole page.
fn crumple(options: Map) -> RhaiResult<Effect> {
    const CALLER: &str = "new_crumple";
    check_keys(CALLER, &options, &["seed", "depth", "size", "wear", "grime"])?;
    let mut c = Crumple { seed: seed(CALLER, &options)?, ..Crumple::default() };
    amounts(CALLER, &options, &mut [("depth", &mut c.depth), ("wear", &mut c.wear), ("grime", &mut c.grime)])?;
    sizes(CALLER, &options, &mut [("size", &mut c.size)])?;
    Ok(Effect::Crumple(c))
}

/// `new_tear(path[, options])`: closed subpaths are torn away, open ones
/// ripped along from their start.
fn tear(path: Path, options: Map) -> RhaiResult<Effect> {
    const CALLER: &str = "new_tear";
    check_keys(CALLER, &options, &["seed", "edge", "peel", "gap", "lift", "tolerance"])?;
    let (mut outlines, mut rips) = (Vec::new(), Vec::new());
    for (points, closed) in flattened(CALLER, &options, &path)? {
        if closed && points.len() >= 3 { outlines.push(points) } else if points.len() >= 2 { rips.push(points) }
    }
    if outlines.is_empty() && rips.is_empty() {
        return Err(format!("{}: there's nothing to tear along", CALLER).into());
    }
    let mut t = Tear::new(outlines, rips);
    t.seed = seed(CALLER, &options)?;
    amounts(CALLER, &options, &mut [("edge", &mut t.edge), ("peel", &mut t.peel), ("gap", &mut t.gap), ("lift", &mut t.lift)])?;
    Ok(Effect::Tear(t))
}

/// `new_sun_fading([options])`: the whole page, but for what `covered` it.
fn sun(options: Map) -> RhaiResult<Effect> {
    const CALLER: &str = "new_sun_fading";
    check_keys(CALLER, &options, &["seed", "covered", "fade", "bleach", "angle", "drift", "dust", "tolerance"])?;
    let mut s = Sun { seed: seed(CALLER, &options)?, ..Sun::default() };
    if let Some(covered) = options.get("covered").filter(|v| !v.is_unit()) {
        let path = covered.clone().try_cast::<Path>()
            .ok_or_else(|| -> Box<EvalAltResult> { format!("{}: 'covered' should be a path, got {}", CALLER, covered.type_name()).into() })?;
        s.covered = region(CALLER, &options, "'covered'", &path)?;
    }
    amounts(CALLER, &options, &mut [("fade", &mut s.fade), ("bleach", &mut s.bleach), ("drift", &mut s.drift), ("dust", &mut s.dust)])?;
    if let Some(v) = number(CALLER, &options, "angle")? { s.angle = v; }
    Ok(Effect::Sun(s))
}

/// `new_print_wear([options])`: the whole page's ink.
fn print_wear(options: Map) -> RhaiResult<Effect> {
    const CALLER: &str = "new_print_wear";
    check_keys(CALLER, &options, &["seed", "wear", "contrast", "scatter"])?;
    let mut w = Wear { seed: seed(CALLER, &options)?, ..Wear::default() };
    amounts(CALLER, &options, &mut [("wear", &mut w.wear), ("contrast", &mut w.contrast), ("scatter", &mut w.scatter)])?;
    for (key, v) in [("wear", w.wear), ("contrast", w.contrast)] {
        if v > 1.0 {
            return Err(format!("{}: '{}' must be from 0 to 1, got {}", CALLER, key, v).into());
        }
    }
    Ok(Effect::Wear(w))
}

/// `new_stains([options])`: stains about the page, or a region of it.
fn stains(options: Map) -> RhaiResult<Effect> {
    const CALLER: &str = "new_stains";
    check_keys(CALLER, &options, &["seed", "count", "size", "color", "strength", "rim", "soft", "region", "tolerance"])?;
    let mut s = Stains { seed: seed(CALLER, &options)?, ..Stains::default() };
    if let Some(v) = whole(CALLER, &options, "count")? { s.count = v; }
    amounts(CALLER, &options, &mut [("strength", &mut s.strength), ("rim", &mut s.rim), ("soft", &mut s.soft)])?;
    sizes(CALLER, &options, &mut [("size", &mut s.size)])?;
    if let Some(c) = options.get("color") {
        let c = c.clone().into_string().map_err(|t| -> Box<EvalAltResult> { format!("{}: 'color' should be a colour, got {}", CALLER, t).into() })?;
        let rgba = parse_color(&c).map_err(|e| -> Box<EvalAltResult> { format!("{}: {}", CALLER, e).into() })?;
        s.color = [rgba[0], rgba[1], rgba[2]];
    }
    if let Some(region_path) = options.get("region").filter(|v| !v.is_unit()) {
        let path = region_path.clone().try_cast::<Path>()
            .ok_or_else(|| -> Box<EvalAltResult> { format!("{}: 'region' should be a path, got {}", CALLER, region_path.type_name()).into() })?;
        s.region = region(CALLER, &options, "'region'", &path)?;
    }
    Ok(Effect::Stains(s))
}

/// A side of the page, by name.
fn side(caller: &str, key: &str, v: &rhai::Dynamic) -> RhaiResult<Side> {
    let name = v.clone().into_string().map_err(|t| -> Box<EvalAltResult> { format!("{}: '{}' should be one of {}, got {}", caller, key, Side::NAMES.join(", "), t).into() })?;
    Side::parse(&name).ok_or_else(|| format!("{}: '{}' should be one of {}, got '{}'", caller, key, Side::NAMES.join(", "), name).into())
}

/// `new_gutter([options])`: the binding's shadow along one side.
fn gutter(options: Map) -> RhaiResult<Effect> {
    const CALLER: &str = "new_gutter";
    check_keys(CALLER, &options, &["side", "width", "depth"])?;
    let mut g = Gutter::default();
    if let Some(v) = options.get("side") { g.side = side(CALLER, "side", v)?; }
    amounts(CALLER, &options, &mut [("depth", &mut g.depth)])?;
    sizes(CALLER, &options, &mut [("width", &mut g.width)])?;
    if g.depth > 1.0 {
        return Err(format!("{}: 'depth' must be from 0 to 1, got {}", CALLER, g.depth).into());
    }
    Ok(Effect::Gutter(g))
}

/// `new_deckle([options])`: the page's edges, those `sides` names.
fn deckle(options: Map) -> RhaiResult<Effect> {
    const CALLER: &str = "new_deckle";
    check_keys(CALLER, &options, &["seed", "sides", "width", "feather"])?;
    let mut d = Deckle { seed: seed(CALLER, &options)?, ..Deckle::default() };
    amounts(CALLER, &options, &mut [("width", &mut d.width), ("feather", &mut d.feather)])?;
    if let Some(v) = options.get("sides") {
        let sides = v.clone().try_cast::<rhai::Array>()
            .ok_or_else(|| -> Box<EvalAltResult> { format!("{}: 'sides' should be an array of {}, got {}", CALLER, Side::NAMES.join(", "), v.type_name()).into() })?;
        d.sides = sides.iter().map(|s| side(CALLER, "sides", s)).collect::<RhaiResult<_>>()?;
        if d.sides.is_empty() {
            return Err(format!("{}: 'sides' names no side", CALLER).into());
        }
    }
    Ok(Effect::Deckle(d))
}

pub(super) fn register(engine: &mut Engine) {
    engine
        .register_type_with_name::<Effect>("PageEffect")
        .register_fn("new_water_damage", |region: Path| water(region, Map::new()))
        .register_fn("new_water_damage", water)
        .register_fn("new_ink_bleed", || ink_bleed(Map::new()))
        .register_fn("new_ink_bleed", ink_bleed)
        .register_fn("new_fire_damage", |region: Path| fire(region, Map::new()))
        .register_fn("new_fire_damage", fire)
        .register_fn("new_fold", |lines: Path| fold(lines, Map::new()))
        .register_fn("new_fold", fold)
        .register_fn("new_crumple", || crumple(Map::new()))
        .register_fn("new_crumple", crumple)
        .register_fn("new_tear", |path: Path| tear(path, Map::new()))
        .register_fn("new_tear", tear)
        .register_fn("new_sun_fading", || sun(Map::new()))
        .register_fn("new_sun_fading", sun)
        .register_fn("new_print_wear", || print_wear(Map::new()))
        .register_fn("new_print_wear", print_wear)
        .register_fn("new_stains", || stains(Map::new()))
        .register_fn("new_stains", stains)
        .register_fn("new_gutter", || gutter(Map::new()))
        .register_fn("new_gutter", gutter)
        .register_fn("new_deckle", || deckle(Map::new()))
        .register_fn("new_deckle", deckle);
}
