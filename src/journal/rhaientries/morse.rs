//! `art::morse_along(path, marks[, options])`: Morse marks (as the
//! morse_code lock gives them: 0 a gap, 1 a dot, 2 a dash; one gap ends a
//! letter, two a word) laid along a path, each drawn as a piece of the
//! path or by a function.

use rhai::{Array, Dynamic, EvalAltResult, FnPtr, Map, NativeCallContext};

use super::options::{check_keys, float, one_of};
use super::{check_finite, Path, RhaiResult, Vec2};
use crate::journal::path_ops;
use crate::journal::paths::StrokePath;

const KEYS: [&str; 5] = ["dot", "dash", "gaps", "align", "draw"];

/// A mark laid out: dot or dash, its index in the marks, where it starts
/// along the path and how long it is.
struct Laid {
    dash: bool,
    index: usize,
    at: f32,
    length: f32,
}

fn length_option(caller: &str, options: &Map, key: &str, default: f32) -> RhaiResult<f32> {
    match options.get(key) {
        None => Ok(default),
        Some(v) => {
            let n = float(caller, &format!("'{}'", key), v)? as f32;
            if n > 0.0 && n.is_finite() {
                Ok(n)
            } else {
                Err(format!("{}: '{}' should be above 0, got {}", caller, key, n).into())
            }
        }
    }
}

pub(super) fn morse_along(ctx: &NativeCallContext, path: &Path, marks: &Array, options: &Map) -> RhaiResult<Map> {
    const CALLER: &str = "art::morse_along";
    check_keys(CALLER, options, &KEYS)?;
    let dot = length_option(CALLER, options, "dot", 6.0)?;
    let dash = length_option(CALLER, options, "dash", 3.0 * dot)?;
    let gaps: [f32; 3] = match options.get("gaps") {
        None => [dot, 3.0 * dot, 7.0 * dot],
        Some(v) => {
            let list = v.clone().into_array().map_err(|t| format!("{}: 'gaps' should be [within a letter, between letters, between words], got {}", CALLER, t))?;
            let list = list.iter().map(|g| float(CALLER, "each gap", g).map(|g| g as f32)).collect::<RhaiResult<Vec<f32>>>()?;
            match list[..] {
                [a, b, c] if [a, b, c].iter().all(|g| *g >= 0.0 && g.is_finite()) => [a, b, c],
                _ => return Err(format!("{}: 'gaps' should be three lengths of 0 or more, got {:?}", CALLER, list).into()),
            }
        }
    };
    let align = match options.get("align") {
        None => "start".to_string(),
        Some(v) => one_of(CALLER, "align", v, &["start", "center", "end", "fit"])?,
    };
    let draw = match options.get("draw") {
        None => None,
        Some(f) => Some(f.clone().try_cast::<FnPtr>().ok_or_else(|| -> Box<EvalAltResult> {
            format!("{}: 'draw' should be a function of a mark, got {}", CALLER, f.type_name()).into()
        })?),
    };
    let spine = path.get();
    check_finite(CALLER, &spine)?;

    // Each mark's place, from 0, gaps counted between marks only.
    let mut laid: Vec<Laid> = Vec::new();
    let (mut at, mut zeros) = (0.0, 0);
    for (index, mark) in marks.iter().enumerate() {
        let mark = mark.as_int().map_err(|t| format!("{}: each mark should be 0, 1 or 2, got {}", CALLER, t))?;
        match mark {
            0 => zeros += 1,
            1 | 2 => {
                if !laid.is_empty() {
                    at += gaps[zeros.min(2)];
                }
                zeros = 0;
                let length = if mark == 1 { dot } else { dash };
                laid.push(Laid { dash: mark == 2, index, at, length });
                at += length;
            }
            _ => return Err(format!("{}: each mark should be 0 (a gap), 1 (a dot) or 2 (a dash), got {}", CALLER, mark).into()),
        }
    }
    let (total, room) = (at, spine.length());
    let (shift, scale) = match align.as_str() {
        "center" => ((room - total) / 2.0, 1.0),
        "end" => (room - total, 1.0),
        "fit" if total > 0.0 => (0.0, room / total),
        _ => (0.0, 1.0),
    };

    let (mut dots, mut dashes) = (StrokePath::new(), StrokePath::new());
    for mark in &laid {
        let (from, to) = (shift + mark.at * scale, shift + (mark.at + mark.length) * scale);
        let drawn = match &draw {
            None => path_ops::piece(&spine, from, to),
            Some(f) => {
                let vec = |p: parry2d::math::Vec2| Dynamic::from(Vec2::new(p.x as f64, p.y as f64));
                let (start, _) = path_ops::point_at(&spine, from).ok_or("art::morse_along: the path is empty")?;
                let (end, _) = path_ops::point_at(&spine, to).expect("not empty");
                let (middle, way) = path_ops::point_at(&spine, (from + to) / 2.0).expect("not empty");
                let mut info = Map::new();
                info.insert("kind".into(), Dynamic::from(if mark.dash { "dash" } else { "dot" }));
                info.insert("index".into(), Dynamic::from(mark.index as i64));
                info.insert("start".into(), vec(start));
                info.insert("end".into(), vec(end));
                info.insert("position".into(), vec(middle));
                info.insert("angle".into(), Dynamic::from(way.y.atan2(way.x) as f64));
                info.insert("length".into(), Dynamic::from((to - from) as f64));
                let made = f.call_within_context::<Dynamic>(ctx, (Dynamic::from_map(info),))?;
                let type_name = made.type_name();
                made.try_cast::<Path>().ok_or_else(|| -> Box<EvalAltResult> {
                    format!("{}: 'draw' should give a path for each mark, got {}", CALLER, type_name).into()
                })?.get()
            }
        };
        if mark.dash { dashes.append(drawn) } else { dots.append(drawn) }
    }
    let mut out = Map::new();
    out.insert("dots".into(), Dynamic::from(Path::new(dots)));
    out.insert("dashes".into(), Dynamic::from(Path::new(dashes)));
    Ok(out)
}

#[cfg(test)]
mod tests {
    use crate::journal::fonts::{FontBook, DEFAULT_GLYPHSETS};
    use crate::journal::rhaientries::JournalEngine;
    use std::rc::Rc;

    #[test]
    fn marks_are_laid_along_the_path() {
        let engine = JournalEngine::new(Rc::new(FontBook::from_file(DEFAULT_GLYPHSETS).expect("fonts.json")));
        let ok = engine.engine.eval::<bool>(r#"
            let line = new_line(vec2(0, 0), vec2(200, 0));
            // SOS: ... --- ...
            let sos = [1, 1, 1, 0, 2, 2, 2, 0, 1, 1, 1, 0];
            let m = art::morse_along(line, sos);
            let fit = art::morse_along(line, sos, #{ align: "fit" });
            let drawn = art::morse_along(line, sos, #{ align: "center", draw: |mark| new_circle(mark.position, if mark.kind == "dot" { 2 } else { 4 }) });
            m.dots.subpaths().len() == 6 && m.dashes.subpaths().len() == 3
                && (m.dashes.bounds().max.x - (6.0 * 3 + 6 * 2 + 18 + 18 * 3 + 6 * 2)).abs() < 1e-3
                && (fit.dots.bounds().max.x - 200.0).abs() < 1e-2
                && drawn.dashes.bounds().height > 7.0
        "#).unwrap_or_else(|e| panic!("{}", e));
        assert!(ok);
    }
}
