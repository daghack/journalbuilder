//! `path.tone(t, style)` and `path.tone(t, style, options)`: a closed
//! path's inside drawn in a tone, from 0 (bare) to 1 (black), as a canvas.
//!
//! `t` is a number, or a function |p| giving one at each place: it's
//! sampled on a grid and taken in `levels` steps, each drawn as its tone
//! is. The engraver's ramp ("engrave", the default) lays lines four gaps
//! apart, then two, then one as the tone darkens, each spacing a whole
//! multiple of the closest so lines run on from one tone into the next,
//! the pen widening with the tone; a second layer crosses in at `cross`, a
//! third at `cross2`, and above `solid` it's black. Lines lie on a lattice
//! through the page's corner (`grid`), so regions toned apart meet as if
//! toned as one. The other kinds: "hatch" (one layer), "stipple" (dots,
//! as many as the tone), "contour" (rings following the outline inward)
//! and "mezzotint" (short strokes every way, as many as the tone).

use parry2d::math::{Rot2, Vec2 as PVec};
use rand::rngs::StdRng;
use rand::Rng;
use rhai::{Dynamic, Engine, FnPtr, Map, NativeCallContext};
use std::collections::BTreeMap;

use super::callback::Callback;
use super::options::{as_number, check_keys, number, Settings};
use super::path::{fill_rule, grid_option, holes_option};
use super::random::SharedRng;
use super::{Canvas, CanvasData, Path, Style, Vec2};
use super::RhaiResult;
use crate::journal::clip::{clip, Keep, Region};
use crate::journal::hatch::{rings, spans, FillRule};
use crate::journal::path_ops::{offset, Cap, Join};
use crate::journal::paths::StrokePath;

const CALLER: &str = "tone";
const KEYS: [&str; 13] = ["kind", "gap", "angle", "holes", "grid", "levels", "roughness", "bow", "inset", "fill_rule", "cross", "cross2", "solid"];
const KINDS: [&str; 5] = ["engrave", "hatch", "stipple", "contour", "mezzotint"];
/// A line covering `c` of a spacing `sp` is drawn with a pen `c * sp / PEN`
/// wide: a pen's ink spreads wider than its size.
const PEN: f32 = 2.7;
/// Below this, a tone is bare.
const BARE: f32 = 0.04;

#[derive(Clone, Copy, PartialEq)]
enum Kind {
    Engrave,
    Hatch,
    Stipple,
    Contour,
    Mezzotint,
}

struct Tone {
    kind: Kind,
    gap: f32,
    angles: Vec<f32>,
    levels: usize,
    roughness: f32,
    bow: f32,
    inset: f32,
    rule: FillRule,
    grid: Option<PVec>,
    holes: Option<StrokePath>,
    cross: f32,
    cross2: f32,
    solid: f32,
}

fn options(o: &Map) -> RhaiResult<Tone> {
    check_keys(CALLER, o, &KEYS)?;
    let kind = match o.get("kind") {
        None => Kind::Engrave,
        Some(k) => match k.to_string().as_str() {
            "engrave" => Kind::Engrave,
            "hatch" => Kind::Hatch,
            "stipple" => Kind::Stipple,
            "contour" => Kind::Contour,
            "mezzotint" => Kind::Mezzotint,
            other => return Err(format!("{}: unknown kind '{}'; expected one of {}", CALLER, other, KINDS.join(", ")).into()),
        },
    };
    let num = |key: &str, default: f32, ok: fn(f32) -> bool, wanted: &str| -> RhaiResult<f32> {
        match number(CALLER, o, key)? {
            None => Ok(default),
            Some(n) if n.is_finite() && ok(n) => Ok(n),
            Some(n) => Err(format!("{}: '{}' should be {}, got {}", CALLER, key, wanted, n).into()),
        }
    };
    let fraction = |key: &str, default: f32| num(key, default, |n| (0.0..=1.0).contains(&n), "from 0 to 1");
    let gap = num("gap", 3.0, |n| n > 0.0, "positive")?;
    let angles = match o.get("angle") {
        None if kind == Kind::Engrave => vec![std::f32::consts::FRAC_PI_4, 3.0 * std::f32::consts::FRAC_PI_4, 0.0],
        None => vec![std::f32::consts::FRAC_PI_4],
        Some(a) if a.is_array() => {
            let angles = a.clone().into_array().expect("checked").iter()
                .map(|a| as_number(CALLER, "each 'angle'", a))
                .collect::<RhaiResult<Vec<f32>>>()?;
            if angles.is_empty() || angles.iter().any(|a| !a.is_finite()) {
                return Err(format!("{}: 'angle' should be a number or an array of them, one a layer", CALLER).into());
            }
            angles
        }
        Some(a) => vec![as_number(CALLER, "'angle'", a)?],
    };
    let levels = num("levels", 16.0, |n| n >= 2.0 && n.fract() == 0.0, "a whole number of at least 2")? as usize;
    let at_least_zero = |key: &str| num(key, 0.0, |n| n >= 0.0, "at least 0");
    let grid = match o.get("grid") {
        None => Some(PVec::ZERO),
        Some(_) => grid_option(CALLER, o)?,
    };
    let (cross, cross2, solid) = (fraction("cross", 0.47)?, fraction("cross2", 0.72)?, fraction("solid", 0.92)?);
    if !(BARE < cross && cross < cross2 && cross2 < solid) {
        return Err(format!("{}: the tones a layer starts at should rise: 0.04 < cross ({}) < cross2 ({}) < solid ({})", CALLER, cross, cross2, solid).into());
    }
    Ok(Tone {
        kind,
        gap,
        angles,
        levels,
        roughness: at_least_zero("roughness")?,
        bow: at_least_zero("bow")?,
        inset: at_least_zero("inset")?,
        rule: fill_rule(CALLER, o)?,
        grid,
        holes: holes_option(CALLER, o)?,
        cross,
        cross2,
        solid,
    })
}

/// The tone at each place: one, or a function's sampled on a grid and
/// read between its points.
enum Field {
    Constant(f32),
    Sampled { origin: PVec, step: f32, cols: usize, rows: usize, values: Vec<f32> },
}

impl Field {
    fn of(ctx: &NativeCallContext, t: &Dynamic, low: PVec, high: PVec, step: f32) -> RhaiResult<Field> {
        let tone = |v: &Dynamic| -> RhaiResult<f32> {
            let t = as_number(CALLER, "the tone", v)?;
            if !t.is_finite() {
                return Err(format!("{}: the tone should be a number from 0 to 1, got {}", CALLER, t).into());
            }
            Ok(t.clamp(0.0, 1.0))
        };
        let Some(f) = t.clone().try_cast::<FnPtr>() else {
            return Ok(Field::Constant(tone(t)?));
        };
        let origin = low - PVec::splat(step);
        let cols = ((high.x - origin.x) / step).ceil() as usize + 2;
        let rows = ((high.y - origin.y) / step).ceil() as usize + 2;
        let mut values = Vec::with_capacity(cols * rows);
        let f = Callback::new(ctx, &f);
        for j in 0..rows {
            for i in 0..cols {
                let p = origin + PVec::new(i as f32, j as f32) * step;
                let v = f.call([Dynamic::from(Vec2::new(p.x as f64, p.y as f64))])?;
                values.push(tone(&v)?);
            }
        }
        Ok(Field::Sampled { origin, step, cols, rows, values })
    }

    fn at(&self, p: PVec) -> f32 {
        match self {
            Field::Constant(t) => *t,
            Field::Sampled { origin, step, cols, rows, values } => {
                let q = (p - *origin) / *step;
                let x = q.x.clamp(0.0, (*cols - 1) as f32);
                let y = q.y.clamp(0.0, (*rows - 1) as f32);
                let (i, j) = ((x.floor() as usize).min(cols - 2), (y.floor() as usize).min(rows - 2));
                let (fx, fy) = (x - i as f32, y - j as f32);
                let v = |i: usize, j: usize| values[j * cols + i];
                let top = v(i, j) * (1.0 - fx) + v(i + 1, j) * fx;
                let bottom = v(i, j + 1) * (1.0 - fx) + v(i + 1, j + 1) * fx;
                top * (1.0 - fy) + bottom * fy
            }
        }
    }

    fn is_constant(&self) -> bool {
        matches!(self, Field::Constant(_))
    }
}

impl Tone {
    /// The tone `t` taken to the nearest of its levels, and which that is.
    fn level(&self, t: f32) -> (usize, f32) {
        let k = (t * (self.levels - 1) as f32).round() as usize;
        (k, k as f32 / (self.levels - 1) as f32)
    }

    /// What layer `layer` of lines draws at tone `t`: none, or a line on
    /// every `every`th lattice line, `width` wide (before the pen's cap).
    fn lines(&self, layer: usize, t: f32) -> Option<(i64, f32, bool)> {
        let g = self.gap;
        if t >= self.solid {
            // Every line of the first layer, wide enough to close up.
            return (layer == 0).then_some((1, g * 1.15, true));
        }
        let every = |t: f32| if t < 0.1 { 4 } else if t < 0.22 { 2 } else { 1 };
        let (c, every) = match (self.kind, layer) {
            (Kind::Hatch | Kind::Contour, _) | (_, 0) => {
                if t <= BARE {
                    return None;
                }
                // One layer goes on darkening; the engraver's first stops
                // where the next crosses it.
                let c = if self.kind == Kind::Engrave { t.min(0.45) } else { t };
                (c, every(t))
            }
            (_, layer) => {
                let start = if layer == 1 { self.cross } else { self.cross2 };
                if t <= start {
                    return None;
                }
                let from = start - 0.02;
                let c = ((t - from) / (1.0 - from)).min(0.45);
                (c, if c < 0.2 { 2 } else { 1 })
            }
        };
        Some((every, (c * every as f32 * g / PEN).max(0.2), false))
    }

    fn layers(&self) -> usize {
        match self.kind {
            Kind::Engrave => 3,
            _ => 1,
        }
    }
}

/// What's drawn, in groups of one width: by layer and level, and the width.
type Drawn = BTreeMap<(usize, usize), (f32, bool, StrokePath)>;

/// A line from `a` to `b`, its ends jittered and its middle bowed.
fn line(o: &Tone, a: PVec, b: PVec, rng: &mut StdRng) -> StrokePath {
    let jitter = |p: PVec, rng: &mut StdRng| if o.roughness > 0.0 {
        p + PVec::new(rng.random_range(-o.roughness..=o.roughness), rng.random_range(-o.roughness..=o.roughness) / 2.0)
    } else {
        p
    };
    let (a, b) = (jitter(a, rng), jitter(b, rng));
    let path = StrokePath::new().move_to(a.x, a.y);
    if o.bow > 0.0 {
        let along = (b - a).normalize_or_zero();
        let across = PVec::new(-along.y, along.x);
        let control = (a + b) / 2.0 + across * (2.0 * rng.random_range(-o.bow..=o.bow));
        path.quadratic_curve_to(control.x, control.y, b.x, b.y)
    } else {
        path.line_to(b.x, b.y)
    }
}

/// The engraver's lines, and plain hatching's.
fn ruled(o: &Tone, rings: &[Vec<PVec>], field: &Field, rng: &mut StdRng) -> Drawn {
    let mut drawn = Drawn::new();
    for layer in 0..o.layers() {
        let angle = o.angles[layer % o.angles.len()];
        let from_line = Rot2::new(angle);
        for (k, y, x0, x1) in spans(rings, angle, o.gap, o.grid, o.rule) {
            let (x0, x1) = (x0 + o.inset, x1 - o.inset);
            if x1 - x0 < o.gap * 0.25 {
                continue;
            }
            let at = |x: f32| from_line * PVec::new(x, y);
            // Pieces of one level: the whole span at one tone, or each
            // gap's length of it at the tone there.
            let steps = if field.is_constant() { 1 } else { ((x1 - x0) / o.gap).ceil().max(1.0) as usize };
            let step = (x1 - x0) / steps as f32;
            let mut run: Option<(usize, f32)> = None;
            let finish = |run: Option<(usize, f32)>, end: f32, drawn: &mut Drawn, rng: &mut StdRng| {
                let Some((level, start)) = run else { return };
                let Some((every, width, solid)) = o.lines(layer, o.level(level as f32 / (o.levels - 1) as f32).1) else { return };
                if k.rem_euclid(every) != 0 || end - start < o.gap * 0.25 {
                    return;
                }
                drawn.entry((layer, level)).or_insert((width, solid, StrokePath::new())).2.append(line(o, at(start), at(end), rng));
            };
            for i in 0..steps {
                let x = x0 + i as f32 * step;
                let (level, _) = o.level(field.at(at(x + step / 2.0)));
                match run {
                    Some((l, _)) if l == level => {}
                    _ => {
                        finish(run, x, &mut drawn, rng);
                        run = Some((level, x));
                    }
                }
            }
            finish(run, x1, &mut drawn, rng);
        }
    }
    drawn
}

/// Rings following the outline inward, a gap apart.
fn contours(o: &Tone, path: &StrokePath, field: &Field) -> Drawn {
    let mut drawn = Drawn::new();
    for i in 0..4000usize {
        let ring = offset(path, -(i as f32 + 0.5) * o.gap, o.rule, Join::Round, Cap::Round);
        let outlines = ring.flattened((o.gap / 20.0).clamp(0.01, 0.25));
        if outlines.is_empty() {
            break;
        }
        for (points, _) in outlines {
            if points.len() < 2 {
                continue;
            }
            // Closed, in pieces of one level each.
            let mut closed = points.clone();
            closed.push(points[0]);
            let mut piece: Vec<PVec> = vec![closed[0]];
            let level_of = |a: PVec, b: PVec| o.level(field.at((a + b) / 2.0)).0;
            let mut level = level_of(closed[0], closed[1]);
            let flush = |piece: &[PVec], level: usize, drawn: &mut Drawn| {
                let Some((every, width, solid)) = o.lines(0, level as f32 / (o.levels - 1) as f32) else { return };
                if (i as i64).rem_euclid(every) != 0 || piece.len() < 2 {
                    return;
                }
                let mut p = StrokePath::new().move_to(piece[0].x, piece[0].y);
                for q in &piece[1..] {
                    p = p.line_to(q.x, q.y);
                }
                drawn.entry((0, level)).or_insert((width, solid, StrokePath::new())).2.append(p);
            };
            for w in closed.windows(2) {
                let l = level_of(w[0], w[1]);
                if l != level {
                    flush(&piece, level, &mut drawn);
                    piece = vec![w[0]];
                    level = l;
                }
                piece.push(w[1]);
            }
            flush(&piece, level, &mut drawn);
        }
    }
    drawn
}

/// Dots, or short strokes every way, on a jittered lattice, each there as
/// often as the tone.
fn scattered(o: &Tone, path: &StrokePath, low: PVec, high: PVec, field: &Field, pen: f32, rng: &mut StdRng) -> Drawn {
    let inside = Region::new(path, o.rule);
    let holes = o.holes.as_ref().map(|h| Region::new(h, FillRule::NonZero));
    // Short strokes, a third of a gap apart; dots, half a gap.
    let h = if o.kind == Kind::Mezzotint { o.gap / 3.0 } else { o.gap / 2.0 };
    let origin = o.grid.unwrap_or(low);
    let (i0, i1) = (((low.x - origin.x) / h).floor() as i64, ((high.x - origin.x) / h).ceil() as i64);
    let (j0, j1) = (((low.y - origin.y) / h).floor() as i64, ((high.y - origin.y) / h).ceil() as i64);
    // A dot's ink spreads about three times its pen: a third of a lattice
    // step wide, they close up at 1.
    let dot = pen.min(h / 3.0);
    let mut marks = StrokePath::new();
    for j in j0..=j1 {
        for i in i0..=i1 {
            let p = origin + PVec::new(i as f32, j as f32) * h + PVec::new(rng.random_range(-0.5..=0.5), rng.random_range(-0.5..=0.5)) * h;
            let keep = rng.random::<f32>();
            if !inside.contains(p) || holes.as_ref().is_some_and(|holes| holes.contains(p)) {
                continue;
            }
            let t = field.at(p);
            if t <= BARE || keep >= o.level(t).1 {
                continue;
            }
            marks.append(match o.kind {
                Kind::Mezzotint => {
                    let a = rng.random_range(0.0..std::f32::consts::PI);
                    let d = PVec::new(a.cos(), a.sin()) * o.gap * 0.45;
                    line(o, p - d, p + d, rng)
                }
                // A dot: a ring a pen wide closing up.
                _ => StrokePath::circle(p, dot / 4.0),
            });
        }
    }
    let width = if o.kind == Kind::Mezzotint { pen * 0.8 } else { dot };
    BTreeMap::from([((0, 0), (width, true, marks))])
}

fn tone(ctx: &NativeCallContext, path: &Path, t: &Dynamic, style: &Dynamic, o: &Map, rng: &SharedRng) -> RhaiResult<Canvas> {
    let o = options(o)?;
    let style = Style::given(&format!("{}'s style", CALLER), style, &Style::default_style())?;
    let path = path.get();
    let (mut canvas, mut r) = CanvasData::for_call(rng);
    let Some((low, high)) = extent(&path, o.gap)? else { return Ok(Canvas::new(canvas)) };
    let field = Field::of(ctx, t, low, high, o.gap * 2.0)?;
    draw(&mut canvas, &mut r, &path, &field, &style, &o)?;
    Ok(Canvas::new(canvas))
}

/// The corners of the box round `path`'s rings, or none if it has none.
fn extent(path: &StrokePath, gap: f32) -> RhaiResult<Option<(PVec, PVec)>> {
    let rings = rings(path, gap);
    if rings.is_empty() {
        return Ok(None);
    }
    let (low, high) = rings.iter().flatten().fold((PVec::splat(f32::MAX), PVec::splat(f32::MIN)), |(lo, hi), p| (lo.min(*p), hi.max(*p)));
    if !low.is_finite() || !high.is_finite() {
        return Err(format!("{}: the path has a non-finite (infinite or NaN) coordinate", CALLER).into());
    }
    Ok(Some((low, high)))
}

/// `region` in the engraver's tone `t`, its layers at `angles` (as many
/// as three), lines `gap` apart on the page's lattice, drawn on `canvas`
/// in `style`, as wide as the tone needs: the iso module's faces.
pub(super) fn engrave_into(canvas: &mut CanvasData, rng: &mut StdRng, region: &StrokePath, t: f32, angles: Vec<f32>, gap: f32, style: &Style) -> RhaiResult<()> {
    let o = Tone {
        kind: Kind::Engrave,
        gap,
        angles,
        // Fine enough to take t as it is.
        levels: 1001,
        roughness: 0.0,
        bow: 0.0,
        inset: 0.0,
        rule: FillRule::NonZero,
        grid: Some(PVec::ZERO),
        holes: None,
        cross: 0.47,
        cross2: 0.72,
        solid: 0.92,
    };
    if extent(region, gap)?.is_none() {
        return Ok(());
    }
    draw(canvas, rng, region, &Field::Constant(t.clamp(0.0, 1.0)), style, &o)
}

fn draw(canvas: &mut CanvasData, r: &mut StdRng, path: &StrokePath, field: &Field, style: &Style, o: &Tone) -> RhaiResult<()> {
    let path = path.clone();
    let rings = rings(&path, o.gap);
    let Some((low, high)) = extent(&path, o.gap)? else { return Ok(()) };
    let pen = style.get("brush_size").as_float().unwrap_or(1.2) as f32;
    let drawn = match o.kind {
        Kind::Engrave | Kind::Hatch => ruled(o, &rings, field, r),
        Kind::Contour => contours(o, &path, field),
        Kind::Stipple | Kind::Mezzotint => scattered(o, &path, low, high, field, pen, r),
    };
    let ruled_kind = matches!(o.kind, Kind::Engrave | Kind::Hatch);
    for (_, (width, solid, lines)) in drawn {
        // Black kept within the outline: its wide lines cut back from it by
        // half their width, and drawn round inside it, all of it black.
        let lines = if solid && ruled_kind {
            let shrunk = offset(&path, -width / 2.0, o.rule, Join::Round, Cap::Round);
            let mut lines = clip(&lines, &shrunk, FillRule::NonZero, Keep::Inside);
            if matches!(field, Field::Constant(t) if *t >= o.solid) {
                lines.append(shrunk);
            }
            lines
        } else {
            lines
        };
        let lines = match &o.holes {
            Some(holes) if !matches!(o.kind, Kind::Stipple | Kind::Mezzotint) => clip(&lines, holes, FillRule::NonZero, Keep::Outside),
            _ => lines,
        };
        if lines.commands().is_empty() {
            continue;
        }
        // The pen widens with the tone, as far as the style's brush size;
        // black closes up whatever the size.
        let width = if solid { width } else { width.min(pen) };
        let mut pen_style = style.clone();
        pen_style.set(CALLER, "brush_size", &Dynamic::from_float(width as rhai::FLOAT))?;
        if o.kind == Kind::Stipple {
            // Dots too short for a pressure to rise in.
            pen_style.set(CALLER, "pressure_profile", &"constant".into())?;
        }
        canvas.add_path(lines, &pen_style, r);
    }
    Ok(())
}

pub(super) fn register(engine: &mut Engine, rng: SharedRng) {
    let r = rng.clone();
    engine.register_fn("tone", move |ctx: NativeCallContext, path: &mut Path, t: Dynamic, style: Dynamic| tone(&ctx, path, &t, &style, &Map::new(), &r));
    engine.register_fn("tone", move |ctx: NativeCallContext, path: &mut Path, t: Dynamic, style: Dynamic, options: Map| tone(&ctx, path, &t, &style, &options, &rng));
}

#[cfg(test)]
mod tests {
    use super::super::options::Settings;
    use super::super::{Canvas, JournalEngine};
    use crate::journal::fonts::FontBook;
    use std::rc::Rc;

    /// The canvas `script` gives, after a pen and a square.
    fn toned(script: &str) -> Result<Canvas, String> {
        let book = FontBook::from_file(crate::journal::fonts::DEFAULT_GLYPHSETS).expect("glyphsets");
        let setup = r#"let ink = new_style(new_brush_style("black", "Ink Pen", #{ brush_size: 2.0 }), new_handwriting_style());
            let square = new_rectangle(vec2(50, 50), 100, 100);"#;
        JournalEngine::new(Rc::new(book)).engine.eval::<Canvas>(&format!("{}\n{}", setup, script)).map_err(|e| e.to_string())
    }

    /// How much ink a canvas lays: its strokes' lengths times their widths.
    fn ink(c: &Canvas) -> f32 {
        c.borrow().strokes.iter().map(|s| s.path.length() * s.style.get("brush_size").as_float().unwrap() as f32).sum()
    }

    #[test]
    fn darker_tones_lay_more_ink() {
        for kind in ["engrave", "hatch", "stipple", "contour", "mezzotint"] {
            let at = |t: f32| toned(&format!(r#"square.tone({}, ink, #{{ kind: "{}", levels: 64 }})"#, t, kind)).unwrap();
            assert_eq!(ink(&at(0.0)), 0.0, "{} at 0 is bare", kind);
            let (light, mid, dark) = (ink(&at(0.2)), ink(&at(0.5)), ink(&at(0.85)));
            assert!(0.0 < light && light < mid && mid < dark, "{}: {} < {} < {}", kind, light, mid, dark);
        }
    }

    #[test]
    fn a_tone_can_vary_and_regions_toned_apart_line_up() {
        // Dark on the right, bare on the left.
        let ramp = toned(r#"square.tone(|p| p.x / 100.0, ink)"#).unwrap();
        let xs: Vec<f32> = ramp.borrow().strokes.iter().flat_map(|s| s.path.flattened(0.1)).flat_map(|(points, _)| points).map(|p| p.x).collect();
        assert!(xs.iter().all(|&x| x > 3.0), "nothing where it's bare");
        // Two halves toned apart are a whole toned at once.
        let whole = toned(r#"square.tone(0.3, ink, #{ angle: 0.0, gap: 4.0 })"#).unwrap();
        let halves = toned(r#"let c = new_rectangle(vec2(25, 50), 50, 100).tone(0.3, ink, #{ angle: 0.0, gap: 4.0 });
            c.add(new_rectangle(vec2(75, 50), 50, 100).tone(0.3, ink, #{ angle: 0.0, gap: 4.0 }))"#).unwrap();
        let rows = |c: &Canvas| {
            let mut ys: Vec<i64> = c.borrow().strokes.iter().flat_map(|s| s.path.flattened(0.1)).map(|(points, _)| (points[0].y * 100.0).round() as i64).collect();
            ys.sort();
            ys.dedup();
            ys
        };
        assert_eq!(rows(&whole), rows(&halves));
    }

    #[test]
    fn tone_mistakes_are_named() {
        for (script, wanted) in [
            (r#"square.tone(0.5, ink, #{ kind: "wash" })"#, "tone: unknown kind 'wash'"),
            (r#"square.tone(0.5, ink, #{ gap: 0 })"#, "tone: 'gap' should be positive"),
            (r#"square.tone(0.5, ink, #{ cross: 0.8 })"#, "should rise"),
            (r#"square.tone(|p| "dark", ink)"#, "tone"),
            (r#"square.tone(0.5, ink, #{ holes: 3 })"#, "'holes' should be a path"),
        ] {
            let Err(err) = toned(script) else { panic!("{} ran", script) };
            assert!(err.contains(wanted), "{}\n  wanted: {}\n  got: {}", script, wanted, err);
        }
    }
}
