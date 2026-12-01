//! Glyph paths, as the web editor's glyphset editor has them
//! (`webapp/frontend/src/app/fonts/glyph-path.ts`): SVG path data read into
//! strokes of lines, quadratic and cubic curves, edited, and written back.
//! Reads what `src/journal/paths.rs` reads (M L H V C S Q T Z, absolute or
//! relative; no arcs), and writes absolute commands with numbers written
//! as glyphset files have them.

#[derive(Clone, Copy, Debug, Default, PartialEq)]
pub struct Pt {
    pub x: f64,
    pub y: f64,
}

pub const fn pt(x: f64, y: f64) -> Pt {
    Pt { x, y }
}

/// How a segment goes to its end: a line, a quadratic or a cubic.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Kind {
    L,
    Q,
    C,
}

#[derive(Clone, Copy, Debug, PartialEq)]
pub enum Segment {
    L { to: Pt },
    Q { c: Pt, to: Pt },
    C { c1: Pt, c2: Pt, to: Pt },
}

impl Segment {
    pub fn to(&self) -> Pt {
        match *self {
            Segment::L { to } | Segment::Q { to, .. } | Segment::C { to, .. } => to,
        }
    }

    pub fn kind(&self) -> Kind {
        match self {
            Segment::L { .. } => Kind::L,
            Segment::Q { .. } => Kind::Q,
            Segment::C { .. } => Kind::C,
        }
    }

    /// Its control points, then where it ends.
    pub fn controls_and_end(&self) -> Vec<Pt> {
        match *self {
            Segment::L { to } => vec![to],
            Segment::Q { c, to } => vec![c, to],
            Segment::C { c1, c2, to } => vec![c1, c2, to],
        }
    }

    /// It with every point put through `f`.
    pub fn map(&self, f: impl Fn(Pt) -> Pt) -> Segment {
        match *self {
            Segment::L { to } => Segment::L { to: f(to) },
            Segment::Q { c, to } => Segment::Q { c: f(c), to: f(to) },
            Segment::C { c1, c2, to } => Segment::C { c1: f(c1), c2: f(c2), to: f(to) },
        }
    }
}

/// A pen stroke: where it starts, its segments, and whether it closes back
/// to the start.
#[derive(Clone, Debug, PartialEq)]
pub struct Stroke {
    pub start: Pt,
    pub segments: Vec<Segment>,
    pub closed: bool,
}

pub type GlyphPath = Vec<Stroke>;

/// Read path data, failing as paths.rs does on what it can't read.
pub fn parse_path(d: &str) -> Result<GlyphPath, String> {
    let bytes = d.as_bytes();
    let mut strokes: Vec<Stroke> = Vec::new();
    let mut pos = 0;
    let mut current = Pt::default();
    let mut start = Pt::default();
    let mut last_cubic: Option<Pt> = None;
    let mut last_quad: Option<Pt> = None;
    let mut cmd: Option<u8> = None;

    let skip = |pos: &mut usize| {
        while *pos < bytes.len() && (bytes[*pos].is_ascii_whitespace() || bytes[*pos] == b',') {
            *pos += 1;
        }
    };
    let number = |pos: &mut usize, c: u8| -> Result<f64, String> {
        skip(pos);
        let begin = *pos;
        let mut at = begin;
        if at < bytes.len() && (bytes[at] == b'+' || bytes[at] == b'-') {
            at += 1;
        }
        let digits = |at: &mut usize| {
            let from = *at;
            while *at < bytes.len() && bytes[*at].is_ascii_digit() {
                *at += 1;
            }
            *at > from
        };
        let whole = digits(&mut at);
        let mut ok = whole;
        if at < bytes.len() && bytes[at] == b'.' {
            let point = at;
            at += 1;
            let fraction = digits(&mut at);
            if !whole && !fraction {
                at = point;
            }
            ok = whole || fraction;
        }
        if ok && at < bytes.len() && (bytes[at] == b'e' || bytes[at] == b'E') {
            let mut e = at + 1;
            if e < bytes.len() && (bytes[e] == b'+' || bytes[e] == b'-') {
                e += 1;
            }
            if digits(&mut e) {
                at = e;
            }
        }
        if !ok {
            return Err(if begin >= bytes.len() {
                format!("'{}' needs more numbers", c as char)
            } else {
                format!("expected a number for '{}' at byte {}", c as char, begin)
            });
        }
        *pos = at;
        d[begin..at].parse::<f64>().map_err(|_| format!("expected a number for '{}' at byte {}", c as char, begin))
    };

    loop {
        skip(&mut pos);
        if pos >= bytes.len() {
            break;
        }
        let next = bytes[pos];
        if next.is_ascii_alphabetic() {
            pos += 1;
            if cmd.is_none() && next != b'M' && next != b'm' {
                return Err(format!("path data must start with a moveto, not '{}'", next as char));
            }
            cmd = Some(next);
            if next == b'Z' || next == b'z' {
                if let Some(stroke) = strokes.last_mut() {
                    stroke.closed = true;
                }
                current = start;
                last_cubic = None;
                last_quad = None;
                continue;
            }
        } else if !(next.is_ascii_digit() || next == b'.' || next == b'+' || next == b'-') {
            return Err(format!("unexpected '{}' at byte {}", d[pos..].chars().next().unwrap_or('?'), pos));
        }
        let Some(c) = cmd else { return Err("path data must start with a moveto".into()) };
        let origin = if c.is_ascii_lowercase() { current } else { Pt::default() };
        let point = |pos: &mut usize, origin: Pt| -> Result<Pt, String> {
            let x = number(pos, c)?;
            let y = number(pos, c)?;
            Ok(pt(origin.x + x, origin.y + y))
        };
        // A segment after Z starts again from where the stroke began.
        let segment = |segment: Segment, strokes: &mut Vec<Stroke>| {
            if strokes.last().is_none_or(|s| s.closed) {
                strokes.push(Stroke { start, segments: Vec::new(), closed: false });
            }
            strokes.last_mut().expect("a stroke").segments.push(segment);
        };
        let mut cubic = None;
        let mut quad = None;
        match c.to_ascii_uppercase() {
            b'M' => {
                current = point(&mut pos, origin)?;
                start = current;
                strokes.push(Stroke { start: current, segments: Vec::new(), closed: false });
                cmd = Some(if c == b'm' { b'l' } else { b'L' });
            }
            b'L' => {
                current = point(&mut pos, origin)?;
                segment(Segment::L { to: current }, &mut strokes);
            }
            b'H' => {
                current = pt(origin.x + number(&mut pos, c)?, current.y);
                segment(Segment::L { to: current }, &mut strokes);
            }
            b'V' => {
                current = pt(current.x, origin.y + number(&mut pos, c)?);
                segment(Segment::L { to: current }, &mut strokes);
            }
            b'C' | b'S' => {
                let c1 = if c.to_ascii_uppercase() == b'C' { point(&mut pos, origin)? } else { reflect(last_cubic, current) };
                let c2 = point(&mut pos, origin)?;
                let to = point(&mut pos, origin)?;
                segment(Segment::C { c1, c2, to }, &mut strokes);
                current = to;
                cubic = Some(c2);
            }
            b'Q' | b'T' => {
                let control = if c.to_ascii_uppercase() == b'Q' { point(&mut pos, origin)? } else { reflect(last_quad, current) };
                let to = point(&mut pos, origin)?;
                segment(Segment::Q { c: control, to }, &mut strokes);
                current = to;
                quad = Some(control);
            }
            b'Z' => return Err(format!("unexpected number after '{}' at byte {}", c as char, pos)),
            b'A' => return Err("arcs ('A'/'a') aren't supported".into()),
            _ => return Err(format!("unknown path command '{}'", c as char)),
        }
        last_cubic = cubic;
        last_quad = quad;
    }
    Ok(strokes)
}

fn reflect(control: Option<Pt>, about: Pt) -> Pt {
    control.map_or(about, |c| pt(2.0 * about.x - c.x, 2.0 * about.y - c.y))
}

/// A number as glyphset files have it: four decimals at most, trailing
/// zeros and point dropped, never "-0". Exact halves round to even, as
/// Python's "%.4f" does (and Rust's `{:.4}`).
pub fn num(v: f64) -> String {
    let fixed = format!("{:.4}", v);
    let s = if fixed.contains('.') { fixed.trim_end_matches('0').trim_end_matches('.') } else { fixed.as_str() };
    if s == "-0" || s.is_empty() { "0".to_string() } else { s.to_string() }
}

fn point_text(p: Pt) -> String {
    format!("{} {}", num(p.x), num(p.y))
}

/// Path data for `path`: absolute commands, numbers as `num` writes them.
pub fn format_path(path: &[Stroke]) -> String {
    let mut parts = Vec::new();
    for stroke in path {
        parts.push(format!("M {}", point_text(stroke.start)));
        for s in &stroke.segments {
            parts.push(match *s {
                Segment::L { to } => format!("L {}", point_text(to)),
                Segment::Q { c, to } => format!("Q {} {}", point_text(c), point_text(to)),
                Segment::C { c1, c2, to } => format!("C {} {} {}", point_text(c1), point_text(c2), point_text(to)),
            });
        }
        if stroke.closed {
            parts.push("Z".into());
        }
    }
    parts.join(" ")
}

// ---- geometry ----

pub fn lerp(a: Pt, b: Pt, t: f64) -> Pt {
    pt(a.x + (b.x - a.x) * t, a.y + (b.y - a.y) * t)
}

pub fn dist(a: Pt, b: Pt) -> f64 {
    (a.x - b.x).hypot(a.y - b.y)
}

/// Where segment `index` of `stroke` starts.
pub fn segment_start(stroke: &Stroke, index: usize) -> Pt {
    if index == 0 { stroke.start } else { stroke.segments[index - 1].to() }
}

/// The point at `t` along a segment from `from`.
pub fn point_at(from: Pt, s: &Segment, t: f64) -> Pt {
    match *s {
        Segment::L { to } => lerp(from, to, t),
        Segment::Q { c, to } => lerp(lerp(from, c, t), lerp(c, to, t), t),
        Segment::C { c1, c2, to } => {
            let (a, b, c) = (lerp(from, c1, t), lerp(c1, c2, t), lerp(c2, to, t));
            lerp(lerp(a, b, t), lerp(b, c, t), t)
        }
    }
}

/// A segment from `from` split at `t` (de Casteljau): the two halves.
pub fn split_segment(from: Pt, s: &Segment, t: f64) -> (Segment, Segment) {
    match *s {
        Segment::L { to } => (Segment::L { to: lerp(from, to, t) }, Segment::L { to }),
        Segment::Q { c, to } => {
            let (a, b) = (lerp(from, c, t), lerp(c, to, t));
            (Segment::Q { c: a, to: lerp(a, b, t) }, Segment::Q { c: b, to })
        }
        Segment::C { c1, c2, to } => {
            let (a, b, c) = (lerp(from, c1, t), lerp(c1, c2, t), lerp(c2, to, t));
            let (ab, bc) = (lerp(a, b, t), lerp(b, c, t));
            (Segment::C { c1: a, c2: ab, to: lerp(ab, bc, t) }, Segment::C { c1: bc, c2: c, to })
        }
    }
}

/// A segment from `from` as another kind: exactly where it can be (L or Q
/// to C), else as near as it goes.
pub fn convert_segment(from: Pt, s: &Segment, kind: Kind) -> Segment {
    if s.kind() == kind {
        return *s;
    }
    let to = s.to();
    match kind {
        Kind::L => Segment::L { to },
        Kind::C => match *s {
            Segment::Q { c, .. } => Segment::C { c1: lerp(from, c, 2.0 / 3.0), c2: lerp(to, c, 2.0 / 3.0), to },
            _ => Segment::C { c1: lerp(from, to, 1.0 / 3.0), c2: lerp(from, to, 2.0 / 3.0), to },
        },
        Kind::Q => match *s {
            // A cubic's nearest quadratic: the control both its controls
            // point to, on average.
            Segment::C { c1, c2, .. } => Segment::Q { c: pt((3.0 * (c1.x + c2.x) - from.x - to.x) / 4.0, (3.0 * (c1.y + c2.y) - from.y - to.y) / 4.0), to },
            _ => Segment::Q { c: lerp(from, to, 0.5), to },
        },
    }
}

/// The nearest point on a segment to `p`: its `t`, and how far it is.
pub fn nearest_on_segment(from: Pt, s: &Segment, p: Pt) -> (f64, f64) {
    if let Segment::L { to } = *s {
        let (dx, dy) = (to.x - from.x, to.y - from.y);
        let len = dx * dx + dy * dy;
        let t = if len == 0.0 { 0.0 } else { (((p.x - from.x) * dx + (p.y - from.y) * dy) / len).clamp(0.0, 1.0) };
        return (t, dist(lerp(from, to, t), p));
    }
    let steps = 32;
    let mut best = (0.0, f64::INFINITY);
    for i in 0..=steps {
        let t = i as f64 / steps as f64;
        let d = dist(point_at(from, s, t), p);
        if d < best.1 {
            best = (t, d);
        }
    }
    // Refine round the best sample.
    let mut step = 1.0 / steps as f64;
    for _ in 0..12 {
        step /= 2.0;
        for t in [best.0 - step, best.0 + step] {
            if !(0.0..=1.0).contains(&t) {
                continue;
            }
            let d = dist(point_at(from, s, t), p);
            if d < best.1 {
                best = (t, d);
            }
        }
    }
    best
}

/// An ellipse as a stroke of four cubics, starting at angle `start_deg`
/// (0 is right, 90 down; the web editor's default is -90).
pub fn ellipse(cx: f64, cy: f64, rx: f64, ry: f64, start_deg: f64) -> Stroke {
    let rad = |a: f64| a.to_radians();
    let pieces = 4;
    let step = 360.0 / pieces as f64;
    let k = 4.0 / 3.0 * (rad(step) / 4.0).tan();
    let mut segments = Vec::new();
    for i in 0..pieces {
        let (t0, t1) = (rad(start_deg + i as f64 * step), rad(start_deg + (i + 1) as f64 * step));
        let p0 = pt(cx + rx * t0.cos(), cy + ry * t0.sin());
        let p1 = pt(cx + rx * t1.cos(), cy + ry * t1.sin());
        segments.push(Segment::C {
            c1: pt(p0.x - k * rx * t0.sin(), p0.y + k * ry * t0.cos()),
            c2: pt(p1.x + k * rx * t1.sin(), p1.y - k * ry * t1.cos()),
            to: p1,
        });
    }
    Stroke { start: pt(cx + rx * rad(start_deg).cos(), cy + ry * rad(start_deg).sin()), segments, closed: false }
}

/// A dot: a stroke too short to see as a line.
pub fn dot(at: Pt) -> Stroke {
    Stroke { start: pt(at.x, at.y - 0.035), segments: vec![Segment::L { to: pt(at.x, at.y + 0.035) }], closed: false }
}

/// The box round every point of a path, controls included: `[min_x,
/// min_y, max_x, max_y]`, none if it has none.
pub fn bounds(path: &[Stroke]) -> Option<[f64; 4]> {
    let mut points = path.iter().flat_map(|stroke| std::iter::once(stroke.start).chain(stroke.segments.iter().flat_map(|s| s.controls_and_end())));
    let first = points.next()?;
    Some(points.fold([first.x, first.y, first.x, first.y], |b, p| [b[0].min(p.x), b[1].min(p.y), b[2].max(p.x), b[3].max(p.y)]))
}

/// Where a path's ink goes, top and bottom, sampled along its curves
/// (controls left out).
pub fn ink_extent(path: &[Stroke]) -> Option<(f64, f64)> {
    let (mut top, mut bottom) = (f64::INFINITY, f64::NEG_INFINITY);
    for stroke in path {
        let mut from = stroke.start;
        top = top.min(from.y);
        bottom = bottom.max(from.y);
        for s in &stroke.segments {
            for i in 1..=8 {
                let p = point_at(from, s, i as f64 / 8.0);
                top = top.min(p.y);
                bottom = bottom.max(p.y);
            }
            from = s.to();
        }
    }
    top.is_finite().then_some((top, bottom))
}

#[cfg(test)]
mod tests {
    use super::*;

    /// Every point of a path, in order.
    fn points(path: &[Stroke]) -> Vec<Pt> {
        path.iter().flat_map(|s| std::iter::once(s.start).chain(s.segments.iter().flat_map(|g| g.controls_and_end()))).collect()
    }

    #[test]
    fn every_library_glyph_reads_and_writes() {
        let dir = std::path::Path::new(env!("CARGO_MANIFEST_DIR")).join("../webapp/library/glyphsets");
        let mut variants = 0;
        for entry in std::fs::read_dir(dir).unwrap() {
            let path = entry.unwrap().path();
            let name = path.file_stem().unwrap().to_string_lossy().to_string();
            let font = crate::glyph_file::parse_font(&name, &std::fs::read_to_string(&path).unwrap()).unwrap();
            for glyph in &font.glyphs {
                for d in &glyph.variants {
                    let path = parse_path(d).unwrap();
                    let again = parse_path(&format_path(&path)).unwrap();
                    let (a, b) = (points(&path), points(&again));
                    assert_eq!(a.len(), b.len());
                    for (p, q) in a.iter().zip(&b) {
                        assert!((p.x - q.x).abs() < 1e-4 && (p.y - q.y).abs() < 1e-4);
                    }
                    assert_eq!(path.iter().map(|s| s.closed).collect::<Vec<_>>(), again.iter().map(|s| s.closed).collect::<Vec<_>>());
                    variants += 1;
                }
            }
        }
        assert!(variants > 390, "{}", variants);
    }

    #[test]
    fn every_command_is_made_absolute() {
        let again = |d: &str| format_path(&parse_path(d).unwrap());
        assert_eq!(again("m 1 1 l 1 0 h 1 v 1 H 0 V 0 z"), "M 1 1 L 2 1 L 3 1 L 3 2 L 0 2 L 0 0 Z");
        assert_eq!(again("M 0 0 C 1 0 2 1 2 2 S 3 4 4 4"), "M 0 0 C 1 0 2 1 2 2 C 2 3 3 4 4 4");
        assert_eq!(again("M 0 0 Q 1 0 1 1 T 2 2"), "M 0 0 Q 1 0 1 1 Q 1 2 2 2");
        assert_eq!(again("M0,0 1,1 2,0"), "M 0 0 L 1 1 L 2 0");
        // A segment after Z starts again from the stroke's start.
        assert_eq!(again("M 0 0 L 1 0 Z L 0 1"), "M 0 0 L 1 0 Z M 0 0 L 0 1");
    }

    #[test]
    fn it_fails_as_paths_rs_does() {
        let fails = |d: &str| parse_path(d).unwrap_err();
        assert_eq!(fails("L 0 0"), "path data must start with a moveto, not 'L'");
        assert_eq!(fails("M 0 0 A 1 1 0 0 0 1 1"), "arcs ('A'/'a') aren't supported");
        assert_eq!(fails("M 0 0 L 1"), "'L' needs more numbers");
        assert_eq!(fails("M 0 0 # 1"), "unexpected '#' at byte 6");
    }

    #[test]
    fn numbers_are_written_as_num_writes_them() {
        let written: Vec<String> = [0.12345, -0.00001, 1.0, 0.1, -2.5, 0.03125, -0.03125, 0.04375, 2.00015].into_iter().map(num).collect();
        assert_eq!(written, ["0.1235", "0", "1", "0.1", "-2.5", "0.0312", "-0.0312", "0.0437", "2.0002"]);
    }

    #[test]
    fn curves_split_where_they_are() {
        let from = pt(0.0, 0.0);
        let cubic = Segment::C { c1: pt(0.0, 1.0), c2: pt(1.0, 1.0), to: pt(1.0, 0.0) };
        let (first, second) = split_segment(from, &cubic, 0.3);
        let mid = point_at(from, &cubic, 0.3);
        assert_eq!(first.to(), mid);
        for t in [0.25, 0.5, 0.75] {
            let (a, b) = (point_at(from, &first, t), point_at(from, &cubic, 0.3 * t));
            assert!((a.x - b.x).abs() + (a.y - b.y).abs() < 1e-9);
            let (c, d) = (point_at(mid, &second, t), point_at(from, &cubic, 0.3 + 0.7 * t));
            assert!((c.x - d.x).abs() + (c.y - d.y).abs() < 1e-9);
        }
    }

    #[test]
    fn lines_and_quadratics_make_the_same_cubics() {
        let from = pt(0.0, 0.0);
        let quad = Segment::Q { c: pt(1.0, 2.0), to: pt(2.0, 0.0) };
        let cubic = convert_segment(from, &quad, Kind::C);
        for t in [0.1, 0.5, 0.9] {
            let (a, b) = (point_at(from, &quad, t), point_at(from, &cubic, t));
            assert!((a.x - b.x).abs() + (a.y - b.y).abs() < 1e-9);
        }
        let back = convert_segment(from, &cubic, Kind::Q);
        let Segment::Q { c, to } = back else { panic!() };
        assert!((c.x - 1.0).abs() < 1e-12 && (c.y - 2.0).abs() < 1e-12 && to == pt(2.0, 0.0));
        assert!((nearest_on_segment(from, &quad, point_at(from, &quad, 0.4)).0 - 0.4).abs() < 1e-3);
    }

    #[test]
    fn ellipses_are_drawn_as_glyphsets_have_them() {
        assert_eq!(
            format_path(&[ellipse(0.0, 0.0, 0.5, 0.25, -90.0)]),
            "M 0 -0.25 C 0.2761 -0.25 0.5 -0.1381 0.5 0 C 0.5 0.1381 0.2761 0.25 0 0.25 C -0.2761 0.25 -0.5 0.1381 -0.5 0 C -0.5 -0.1381 -0.2761 -0.25 0 -0.25"
        );
    }
}
