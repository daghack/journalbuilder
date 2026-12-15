//! Music engraved from text, as `music::staff` draws it: the commonest
//! parts of ABC notation, set on five-line staves, a staff for each line of
//! music, each justified to the width.
//!
//! A line that starts with a letter and a colon is a field: `K:` the key
//! (`K:A`, `K:Bb`, `K:F#m`, `K:Am`, `K:none`, and `bass` or `clef=bass` after
//! it for the bass clef), `M:` the time (`M:3/4`, `M:C`, `M:C|`,
//! `M:none`), `L:` the length a bare note has (`L:1/8`; 1/8 unless the time
//! is under 3/4, then 1/16). Other fields (`X:`, `T:` and the rest) are
//! passed over; `%` starts a comment. A field holds from where it's given:
//! each staff starts with its clef and key, and the time is shown on the
//! first staff and wherever it changes.
//!
//! In a line of music: a note is a letter, `C` to `B` from middle C up and
//! `c` to `b` the octave above, `'` raising it an octave and `,` lowering
//! it, `^` (sharp), `_` (flat), `=` (natural), `^^` or `__` before it; then
//! its length, times L: `2`, `3/2`, `/2` or `/`, `//`. `z` is a rest, `x` an
//! unseen one; `[CEG]` a chord. Notes of an eighth or less written with no
//! space between them are beamed. Bars: `|`, `||`, `|]`, `[|`, `|:`, `:|`,
//! `::` (a number after a bar, as `|1`, is passed over). `-` after a note
//! ties it to the next; `(` and `)` slur what's between them; `(3` makes a
//! triplet of the next three notes (`(2` to `(9` likewise); `{g}` grace
//! notes before a note; `>` and `<` dot one note and halve the next; `H` or
//! `!fermata!` a fermata, `!accent!` an accent, `.` staccato. Text in
//! quotes (chord names) is passed over.

use parry2d::math::Vec2;

use super::paths::{PathCmd, StrokePath};
use super::symbol::{is_fill_part, Symbol};

pub type Parts = Vec<(String, StrokePath)>;

/// How staves are set.
pub struct Settings {
    /// A staff space: from one staff line to the next.
    pub space: f32,
    /// From one staff's top line to the next's, at least.
    pub spacing: f32,
    /// Whether each staff's music is spread to fill the width.
    pub justify: bool,
}

#[derive(Clone, Copy, PartialEq, Debug)]
enum Clef {
    Treble,
    Bass,
}

#[derive(Clone, Copy, PartialEq, Debug)]
enum Meter {
    None,
    Common,
    Cut,
    Fraction(u32, u32),
}

#[derive(Clone, Copy, PartialEq, Debug)]
enum Accidental {
    Sharp,
    Flat,
    Natural,
    DoubleSharp,
    DoubleFlat,
}

#[derive(Clone, Copy, Debug)]
struct Pitch {
    /// Diatonic steps from middle C.
    step: i32,
    accidental: Option<Accidental>,
}

#[derive(Clone, Debug, Default)]
struct Note {
    /// None for a rest.
    pitches: Vec<Pitch>,
    invisible: bool,
    /// As written, in whole notes.
    length: f64,
    /// Its share of the time, tuplets counted: what it's spaced by.
    time: f64,
    tie: bool,
    slurs_open: u32,
    slurs_close: u32,
    grace: Vec<Pitch>,
    /// Written with no space after the note before it.
    joined: bool,
    /// Its tuplet: which, and its number.
    tuplet: Option<(usize, u32)>,
    fermata: bool,
    accent: bool,
    staccato: bool,
}

#[derive(Clone, Copy, PartialEq, Debug)]
enum Bar {
    Single,
    Double,
    End,
    Start,
    RepeatStart,
    RepeatEnd,
    RepeatBoth,
}

#[derive(Clone, Debug)]
enum Item {
    Note(Note),
    Bar(Bar),
}

#[derive(Clone, Debug)]
struct Line {
    number: usize,
    clef: Clef,
    key: i32,
    meter: Option<Meter>,
    items: Vec<Item>,
}

// ---- reading ----

fn key_of(text: &str) -> Result<(i32, Option<Clef>), String> {
    let mut words = text.split_whitespace();
    let name = words.next().unwrap_or("C");
    let mut clef = None;
    for word in words {
        clef = Some(match word {
            "bass" | "clef=bass" => Clef::Bass,
            "treble" | "clef=treble" => Clef::Treble,
            _ => return Err(format!("K: can't read '{}': a key is a note's name and maybe m (A, Bb, F#m), then bass or treble", word)),
        });
    }
    if name.eq_ignore_ascii_case("none") {
        return Ok((0, clef));
    }
    let lower = name.to_ascii_lowercase();
    let (tonic, minor) = if let Some(t) = lower.strip_suffix("min") {
        (t.to_string(), true)
    } else if let Some(t) = lower.strip_suffix("maj") {
        (t.to_string(), false)
    } else if lower.len() > 1 && lower.ends_with('m') {
        (lower[..lower.len() - 1].to_string(), true)
    } else {
        (lower.clone(), false)
    };
    const MAJOR: [(&str, i32); 15] = [("c", 0), ("g", 1), ("d", 2), ("a", 3), ("e", 4), ("b", 5), ("f#", 6), ("c#", 7), ("f", -1), ("bb", -2), ("eb", -3), ("ab", -4), ("db", -5), ("gb", -6), ("cb", -7)];
    const MINOR: [(&str, i32); 15] = [("a", 0), ("e", 1), ("b", 2), ("f#", 3), ("c#", 4), ("g#", 5), ("d#", 6), ("a#", 7), ("d", -1), ("g", -2), ("c", -3), ("f", -4), ("bb", -5), ("eb", -6), ("ab", -7)];
    let table = if minor { &MINOR } else { &MAJOR };
    table.iter().find(|(n, _)| *n == tonic).map(|&(_, k)| (k, clef)).ok_or_else(|| format!("K: there's no key '{}' (C, G, D, A, E, B, F#, C#, F, Bb, Eb, Ab, Db, Gb, Cb, each maybe minor with m)", name))
}

fn meter_of(text: &str) -> Result<Meter, String> {
    let text = text.trim();
    match text {
        "C" => return Ok(Meter::Common),
        "C|" => return Ok(Meter::Cut),
        "none" | "" => return Ok(Meter::None),
        _ => {}
    }
    let (n, d) = text.split_once('/').ok_or_else(|| format!("M: can't read '{}': a time is 3/4, C, C| or none", text))?;
    match (n.trim().parse::<u32>(), d.trim().parse::<u32>()) {
        (Ok(n), Ok(d)) if (1..=99).contains(&n) && [1, 2, 4, 8, 16, 32].contains(&d) => Ok(Meter::Fraction(n, d)),
        _ => Err(format!("M: can't read '{}': a time is 3/4, C, C| or none", text)),
    }
}

fn fraction_of(text: &str) -> Result<f64, String> {
    let (n, d) = text.trim().split_once('/').ok_or_else(|| format!("L: can't read '{}': a length is 1/8, 1/4, 1/16 and so on", text))?;
    match (n.trim().parse::<u32>(), d.trim().parse::<u32>()) {
        (Ok(n), Ok(d)) if n >= 1 && d >= 1 => Ok(n as f64 / d as f64),
        _ => Err(format!("L: can't read '{}': a length is 1/8, 1/4, 1/16 and so on", text)),
    }
}

fn parse(text: &str) -> Result<Vec<Line>, String> {
    let (mut clef, mut key, mut meter, mut unit) = (Clef::Treble, 0, Meter::None, None::<f64>);
    let mut meter_shown = false;
    let mut groups = 0;
    let mut lines = Vec::new();
    for (n, raw) in text.lines().enumerate() {
        let number = n + 1;
        let line = raw.split('%').next().unwrap_or("").trim();
        if line.is_empty() {
            continue;
        }
        let chars: Vec<char> = line.chars().collect();
        if chars.len() >= 2 && chars[1] == ':' && chars[0].is_ascii_alphabetic() {
            let value: String = chars[2..].iter().collect();
            let at = |err: String| format!("line {}: {}", number, err);
            match chars[0] {
                'K' => {
                    let (k, c) = key_of(&value).map_err(at)?;
                    key = k;
                    if let Some(c) = c {
                        clef = c;
                    }
                }
                'M' => {
                    meter = meter_of(&value).map_err(at)?;
                    meter_shown = false;
                }
                'L' => unit = Some(fraction_of(&value).map_err(at)?),
                _ => {}
            }
            continue;
        }
        let unit = unit.unwrap_or(match meter {
            Meter::Fraction(n, d) if (n as f64 / d as f64) < 0.75 => 1.0 / 16.0,
            _ => 1.0 / 8.0,
        });
        let items = parse_music(&chars, number, unit, &mut groups)?;
        let shown = if meter_shown || meter == Meter::None { None } else { Some(meter) };
        meter_shown = true;
        lines.push(Line { number, clef, key, meter: shown, items });
    }
    Ok(lines)
}

fn parse_pitch(line: &[char], mut i: usize) -> Option<(Pitch, usize)> {
    let mut accidental = None;
    match line.get(i) {
        Some('^') if line.get(i + 1) == Some(&'^') => (accidental, i) = (Some(Accidental::DoubleSharp), i + 2),
        Some('^') => (accidental, i) = (Some(Accidental::Sharp), i + 1),
        Some('_') if line.get(i + 1) == Some(&'_') => (accidental, i) = (Some(Accidental::DoubleFlat), i + 2),
        Some('_') => (accidental, i) = (Some(Accidental::Flat), i + 1),
        Some('=') => (accidental, i) = (Some(Accidental::Natural), i + 1),
        _ => {}
    }
    let letter = *line.get(i)?;
    let index = "CDEFGAB".find(letter.to_ascii_uppercase())? as i32;
    if !letter.is_ascii_alphabetic() {
        return None;
    }
    let mut step = index + if letter.is_ascii_lowercase() { 7 } else { 0 };
    i += 1;
    while let Some(&c) = line.get(i) {
        match c {
            '\'' => step += 7,
            ',' => step -= 7,
            _ => break,
        }
        i += 1;
    }
    Some((Pitch { step, accidental }, i))
}

/// A length after a note: `2`, `3/2`, `/2`, `/`, `//`, as a multiple of L.
fn parse_length(line: &[char], mut i: usize) -> (f64, usize) {
    let digits = |i: &mut usize| -> Option<u32> {
        let start = *i;
        while line.get(*i).is_some_and(|c| c.is_ascii_digit()) {
            *i += 1;
        }
        (*i > start).then(|| line[start..*i].iter().collect::<String>().parse().unwrap_or(1))
    };
    let numerator = digits(&mut i).unwrap_or(1).max(1);
    let mut denominator = 1u32;
    if line.get(i) == Some(&'/') {
        let mut slashes = 0;
        while line.get(i) == Some(&'/') {
            slashes += 1;
            i += 1;
        }
        denominator = match digits(&mut i) {
            Some(d) => d.max(1),
            None => 1 << slashes.min(5),
        };
    }
    (numerator as f64 / denominator as f64, i)
}

fn parse_music(line: &[char], number: usize, unit: f64, groups: &mut usize) -> Result<Vec<Item>, String> {
    let err = |i: usize, what: String| format!("line {}, column {}: {}", number, i + 1, what);
    let mut items: Vec<Item> = Vec::new();
    let mut i = 0;
    let mut joined = false;
    let mut slurs = 0;
    let mut grace: Vec<Pitch> = Vec::new();
    let (mut fermata, mut accent, mut staccato) = (false, false, false);
    // The tuplet the next notes are in: which, its number, its notes'
    // share of their written length, and how many notes it has left.
    let mut tuplet: Option<(usize, u32, f64, u32)> = None;
    let mut broken: Option<f64> = None;
    fn last_note(items: &mut [Item]) -> Option<&mut Note> {
        items.iter_mut().rev().find_map(|item| match item {
            Item::Note(n) => Some(n),
            Item::Bar(_) => None,
        })
    }
    while i < line.len() {
        let c = line[i];
        match c {
            ' ' | '\t' => {
                joined = false;
                i += 1;
            }
            '`' | '\\' => i += 1,
            '"' => {
                let end = line[i + 1..].iter().position(|&c| c == '"').ok_or_else(|| err(i, "a quote isn't closed".into()))?;
                i += end + 2;
            }
            '!' | '+' => {
                let end = line[i + 1..].iter().position(|&d| d == c).ok_or_else(|| err(i, format!("a decoration started with {} isn't closed", c)))?;
                let word: String = line[i + 1..i + 1 + end].iter().collect();
                match word.as_str() {
                    "fermata" => fermata = true,
                    "accent" | ">" | "emphasis" => accent = true,
                    "staccato" | "." => staccato = true,
                    _ => {}
                }
                i += end + 2;
            }
            'H' => {
                fermata = true;
                i += 1;
            }
            '.' => {
                staccato = true;
                i += 1;
            }
            '(' => {
                if let Some(n) = line.get(i + 1).and_then(|c| c.to_digit(10)).filter(|n| (2..=9).contains(n)) {
                    let p = if n.is_power_of_two() { 3 } else { 2 };
                    tuplet = Some((*groups, n, p as f64 / n as f64, n));
                    *groups += 1;
                    i += 2;
                } else {
                    slurs += 1;
                    i += 1;
                }
            }
            ')' => {
                last_note(&mut items).ok_or_else(|| err(i, "a slur closes before any note".into()))?.slurs_close += 1;
                i += 1;
            }
            '-' => {
                last_note(&mut items).ok_or_else(|| err(i, "a tie comes before any note".into()))?.tie = true;
                i += 1;
            }
            '>' | '<' => {
                let mut count = 0;
                while line.get(i) == Some(&c) {
                    count += 1;
                    i += 1;
                }
                let shortened = 0.5f64.powi(count);
                let (before, after) = if c == '>' { (2.0 - shortened, shortened) } else { (shortened, 2.0 - shortened) };
                let note = last_note(&mut items).ok_or_else(|| err(i, format!("{} comes before any note", c)))?;
                note.length *= before;
                note.time *= before;
                broken = Some(after);
            }
            '{' => {
                let end = line[i + 1..].iter().position(|&c| c == '}').ok_or_else(|| err(i, "grace notes started with { aren't closed".into()))?;
                let mut j = i + 1;
                while j < i + 1 + end {
                    match parse_pitch(line, j) {
                        Some((p, next)) => {
                            grace.push(p);
                            j = parse_length(line, next).1;
                        }
                        None if line[j] == ' ' => j += 1,
                        None => return Err(err(j, format!("grace notes are notes; can't read '{}'", line[j]))),
                    }
                }
                i += end + 2;
            }
            '[' if line.get(i + 1).is_some_and(|c| c.is_ascii_digit()) => i += 2,
            '|' | ':' | '[' if c != '[' || line.get(i + 1) == Some(&'|') => {
                let start = i;
                while i < line.len() && (matches!(line[i], '|' | ':') || (line[i] == '[' && i == start) || (line[i] == ']' && i > start && line[i - 1] == '|')) {
                    i += 1;
                }
                while line.get(i).is_some_and(|c| c.is_ascii_digit()) {
                    i += 1;
                }
                let sign: String = line[start..i].iter().filter(|c| !c.is_ascii_digit()).collect();
                let bar = match sign.as_str() {
                    "|" => Bar::Single,
                    "||" => Bar::Double,
                    "|]" => Bar::End,
                    "[|" => Bar::Start,
                    "|:" | "||:" | "[|:" => Bar::RepeatStart,
                    ":|" | ":||" | ":|]" => Bar::RepeatEnd,
                    "::" | ":|:" | ":||:" => Bar::RepeatBoth,
                    _ => return Err(err(start, format!("can't read the bar '{}' (|, ||, |], [|, |:, :| or ::)", sign))),
                };
                items.push(Item::Bar(bar));
                joined = false;
            }
            '[' | '^' | '_' | '=' | 'A'..='G' | 'a'..='g' | 'z' | 'x' => {
                let start = i;
                let (pitches, invisible) = if c == '[' {
                    let mut pitches = Vec::new();
                    i += 1;
                    while line.get(i) != Some(&']') {
                        let (p, next) = parse_pitch(line, i).ok_or_else(|| err(i, "a chord holds notes, then ]".into()))?;
                        pitches.push(p);
                        i = parse_length(line, next).1;
                    }
                    i += 1;
                    if pitches.is_empty() {
                        return Err(err(start, "a chord needs a note".into()));
                    }
                    (pitches, false)
                } else if c == 'z' || c == 'x' {
                    i += 1;
                    (Vec::new(), c == 'x')
                } else {
                    let (p, next) = parse_pitch(line, i).ok_or_else(|| err(i, format!("can't read a note at '{}'", c)))?;
                    i = next;
                    (vec![p], false)
                };
                let (factor, next) = parse_length(line, i);
                i = next;
                let length = unit * factor * broken.take().unwrap_or(1.0);
                let mut time = length;
                let mut in_tuplet = None;
                if let Some((group, n, share, left)) = tuplet {
                    time *= share;
                    in_tuplet = Some((group, n));
                    tuplet = (left > 1).then_some((group, n, share, left - 1));
                }
                items.push(Item::Note(Note {
                    pitches,
                    invisible,
                    length,
                    time,
                    tie: false,
                    slurs_open: std::mem::take(&mut slurs),
                    slurs_close: 0,
                    grace: std::mem::take(&mut grace),
                    joined,
                    tuplet: in_tuplet,
                    fermata: std::mem::take(&mut fermata),
                    accent: std::mem::take(&mut accent),
                    staccato: std::mem::take(&mut staccato),
                }));
                joined = true;
            }
            _ => return Err(err(i, format!("can't read '{}'", c))),
        }
    }
    if slurs > 0 {
        if let Some(note) = last_note(&mut items) {
            note.slurs_close += slurs;
        }
    }
    Ok(items)
}

/// How a length is written: its note (0 a whole note, 1 a half, 2 a
/// quarter, ... 5 a thirty-second) and its dots.
fn notation(length: f64) -> Option<(u32, u32)> {
    for base in 0..=5u32 {
        let b = 0.5f64.powi(base as i32);
        for dots in 0..=2u32 {
            let total = b * (2.0 - 0.5f64.powi(dots as i32));
            if (length - total).abs() < 1e-9 {
                return Some((base, dots));
            }
        }
    }
    None
}

// ---- engraving ----

const NAMES: [&str; 6] = ["staff", "bars", "signs", "notes", "fill", "fill_signs"];

struct Engraver<'a> {
    sp: f32,
    glyph: &'a dyn Fn(&str) -> Option<Symbol>,
    parts: [StrokePath; 6],
}

/// Where a note's heads and stem are, once placed.
#[derive(Clone, Debug, Default)]
struct Placed {
    item: usize,
    base: u32,
    dots: u32,
    /// Its heads' places on the staff, lowest first (0 the bottom line).
    places: Vec<i32>,
    rest: bool,
    /// Whether two of its heads are a second apart, so one sits beside
    /// the stem's other side.
    seconds: bool,
    /// Its head's middle (an unshifted head's).
    x: f32,
    /// Where its extras start, left of its heads.
    left: f32,
    up: bool,
    stem_x: f32,
    stem_end: f32,
    beamed: bool,
    /// The highest and lowest it reaches, stem and all.
    top: f32,
    bottom: f32,
}

fn polygon(points: &[Vec2]) -> StrokePath {
    let mut commands = vec![PathCmd::MoveTo(points[0].x, points[0].y)];
    commands.extend(points[1..].iter().map(|p| PathCmd::LineTo(p.x, p.y)));
    commands.push(PathCmd::ClosePath);
    StrokePath::from_commands(commands)
}

fn curve(a: Vec2, c1: Vec2, c2: Vec2, b: Vec2) -> StrokePath {
    StrokePath::from_commands(vec![PathCmd::MoveTo(a.x, a.y), PathCmd::CubicCurveTo(c1.x, c1.y, c2.x, c2.y, b.x, b.y)])
}

fn key_places(key: i32, clef: Clef) -> (&'static str, Vec<i32>) {
    const SHARPS: [i32; 7] = [8, 5, 9, 6, 3, 7, 4];
    const FLATS: [i32; 7] = [4, 7, 3, 6, 2, 5, 1];
    let shift = if clef == Clef::Bass { -2 } else { 0 };
    if key > 0 {
        ("sharp", SHARPS[..key as usize].iter().map(|p| p + shift).collect())
    } else {
        ("flat", FLATS[..(-key) as usize].iter().map(|p| p + shift).collect())
    }
}

impl<'a> Engraver<'a> {
    fn new(sp: f32, glyph: &'a dyn Fn(&str) -> Option<Symbol>) -> Self {
        Engraver { sp, glyph, parts: Default::default() }
    }

    fn add(&mut self, part: usize, path: StrokePath) {
        self.parts[part].append(path);
    }

    /// A staff place's height: 0 the bottom line, 8 the top; the top
    /// line is at 0.
    fn y(&self, place: i32) -> f32 {
        4.0 * self.sp - place as f32 * self.sp / 2.0
    }

    /// The music glyph `name` at `at`, `size` times a staff's scale; a
    /// sign's parts go apart from the notes'.
    fn put(&mut self, name: &str, at: Vec2, size: f32, sign: bool) -> Result<(), String> {
        let mut g = (self.glyph)(name).ok_or_else(|| format!("the glyphset has no glyph '{}', which music needs", name))?;
        g.set_scale(10.0 * self.sp * size);
        g.set_position(at);
        for (part, path) in g.placed_parts() {
            let index = match (is_fill_part(&part), sign) {
                (true, true) => 5,
                (true, false) => 4,
                (false, true) => 2,
                (false, false) => 3,
            };
            self.add(index, path);
        }
        Ok(())
    }

    fn meter(&mut self, meter: Meter, x: f32) -> Result<f32, String> {
        let sp = self.sp;
        Ok(match meter {
            Meter::None => x,
            Meter::Common | Meter::Cut => {
                let name = if meter == Meter::Common { "common" } else { "cut" };
                self.put(name, Vec2::new(x + 0.9 * sp, self.y(4)), 1.0, true)?;
                x + 2.0 * sp
            }
            Meter::Fraction(n, d) => {
                let (top, bottom) = (n.to_string(), d.to_string());
                let wide = top.len().max(bottom.len()) as f32 * 1.4 * sp;
                for (digits, place) in [(top, 6), (bottom, 2)] {
                    let start = x + (wide - digits.len() as f32 * 1.4 * sp) / 2.0;
                    for (k, digit) in digits.chars().enumerate() {
                        self.put(&digit.to_string(), Vec2::new(start + (k as f32 + 0.5) * 1.4 * sp, self.y(place)), 1.0, true)?;
                    }
                }
                x + wide + 0.6 * sp
            }
        })
    }

    /// A bar line's marks, its left at x; gives its width.
    fn bar(&mut self, bar: Bar, x: f32) -> f32 {
        let sp = self.sp;
        let (top, bottom) = (self.y(8), self.y(0));
        let thick = 0.5 * sp;
        let thin = |e: &mut Self, at: f32| e.add(1, StrokePath::line(Vec2::new(at, top), Vec2::new(at, bottom)));
        let heavy = |e: &mut Self, at: f32| e.add(4, polygon(&[Vec2::new(at, top), Vec2::new(at + thick, top), Vec2::new(at + thick, bottom), Vec2::new(at, bottom)]));
        let dots = |e: &mut Self, at: f32| {
            for place in [3, 5] {
                let y = e.y(place);
                e.add(4, StrokePath::circle(Vec2::new(at, y), 0.22 * sp));
            }
        };
        match bar {
            Bar::Single => {
                thin(self, x);
                0.0
            }
            Bar::Double => {
                thin(self, x);
                thin(self, x + 0.6 * sp);
                0.6 * sp
            }
            Bar::End => {
                thin(self, x);
                heavy(self, x + 0.6 * sp);
                0.6 * sp + thick
            }
            Bar::Start => {
                heavy(self, x);
                thin(self, x + thick + 0.6 * sp);
                thick + 0.6 * sp
            }
            Bar::RepeatStart => {
                heavy(self, x);
                thin(self, x + thick + 0.5 * sp);
                dots(self, x + thick + 1.2 * sp);
                thick + 1.45 * sp
            }
            Bar::RepeatEnd => {
                dots(self, x + 0.25 * sp);
                thin(self, x + 0.95 * sp);
                heavy(self, x + 1.45 * sp);
                1.45 * sp + thick
            }
            Bar::RepeatBoth => {
                dots(self, x + 0.25 * sp);
                thin(self, x + 0.95 * sp);
                heavy(self, x + 1.45 * sp);
                thin(self, x + 1.95 * sp + thick);
                dots(self, x + 2.65 * sp + thick);
                2.9 * sp + thick
            }
        }
    }

    /// A bar's width, before it's drawn.
    fn bar_width(&self, bar: Bar) -> f32 {
        let sp = self.sp;
        match bar {
            Bar::Single => 0.0,
            Bar::Double => 0.6 * sp,
            Bar::End | Bar::Start => 1.1 * sp,
            Bar::RepeatStart => 1.95 * sp,
            Bar::RepeatEnd => 1.95 * sp,
            Bar::RepeatBoth => 3.4 * sp,
        }
    }

    fn ledgers(&mut self, place: i32, x: f32, half: f32) {
        let mut lines = Vec::new();
        let mut q = -2;
        while q >= place {
            lines.push(q);
            q -= 2;
        }
        let mut q = 10;
        while q <= place {
            lines.push(q);
            q += 2;
        }
        for q in lines {
            let y = self.y(q);
            self.add(0, StrokePath::line(Vec2::new(x - half, y), Vec2::new(x + half, y)));
        }
    }

    fn line(&mut self, line: &Line, width: f32, justify: bool) -> Result<(), String> {
        let sp = self.sp;
        let at = |err: String| format!("line {}: {}", line.number, err);
        for k in 0..5 {
            let y = k as f32 * sp;
            self.add(0, StrokePath::line(Vec2::new(0.0, y), Vec2::new(width, y)));
        }
        let (clef, clef_place) = match line.clef {
            Clef::Treble => ("treble", 2),
            Clef::Bass => ("bass", 6),
        };
        self.put(clef, Vec2::new(1.7 * sp, self.y(clef_place)), 1.0, true)?;
        let mut x = 3.3 * sp;
        let (sign, places) = key_places(line.key, line.clef);
        // Sharps a little wider apart than flats, as they're wider.
        let apart = if sign == "sharp" { 1.3 * sp } else { 1.05 * sp };
        for (k, &place) in places.iter().enumerate() {
            self.put(sign, Vec2::new(x + 0.7 * sp + k as f32 * apart, self.y(place)), 1.0, true)?;
        }
        if !places.is_empty() {
            x += places.len() as f32 * apart + 0.8 * sp;
        }
        if let Some(meter) = line.meter {
            x = self.meter(meter, x)?;
        }
        x += 1.2 * sp;

        // Each item's room: before its heads, its heads, after them, and
        // its share of the time (stretched to fit).
        let mut placed: Vec<Placed> = Vec::new();
        let mut rooms: Vec<(f32, f32, f32, f32)> = Vec::new();
        for (index, item) in line.items.iter().enumerate() {
            match item {
                Item::Bar(bar) => {
                    let after = if index + 1 == line.items.len() { 0.0 } else { 1.2 * sp };
                    rooms.push((0.0, self.bar_width(*bar), after, 0.0));
                }
                Item::Note(note) => {
                    let (base, dots) = notation(note.length).ok_or_else(|| at(format!("a note {} of a whole note long can't be written as one note; tie two", fraction(note.length))))?;
                    let mut places: Vec<i32> = note.pitches.iter().map(|p| p.step - if line.clef == Clef::Treble { 2 } else { -10 }).collect();
                    places.sort();
                    places.dedup();
                    let rest = places.is_empty();
                    let seconds = places.windows(2).any(|w| w[1] - w[0] == 1);
                    let accidentals = note.pitches.iter().filter(|p| p.accidental.is_some()).count();
                    let mut before = if accidentals > 0 { (1.3 + 0.9 * (accidentals.min(3) as f32 - 1.0)) * sp } else { 0.0 };
                    if note.pitches.iter().any(|p| p.accidental == Some(Accidental::DoubleFlat)) {
                        before += 0.7 * sp;
                    }
                    if !note.grace.is_empty() {
                        before += note.grace.len() as f32 * 1.0 * sp + 0.5 * sp;
                    }
                    let head = if base == 0 { 1.7 * sp } else { 1.3 * sp } * if seconds { 2.0 } else { 1.0 };
                    let after = if dots > 0 { 0.35 * sp + dots as f32 * 0.5 * sp } else { 0.0 };
                    let flex = 3.2 * sp * (note.time.max(1.0 / 64.0) / 0.25).sqrt() as f32;
                    rooms.push((before, head, after, flex));
                    placed.push(Placed { item: index, base, dots, places, rest, seconds, ..Default::default() });
                }
            }
        }
        let fixed: f32 = x + rooms.iter().map(|r| r.0 + r.1 + r.2).sum::<f32>();
        let flex: f32 = rooms.iter().map(|r| r.3).sum();
        let room = width - fixed;
        let stretch = if flex <= 0.0 {
            1.0
        } else if justify {
            (room / flex).max(0.3)
        } else {
            (room / flex).clamp(0.3, 1.0)
        };
        let ends_in_bar = matches!(line.items.last(), Some(Item::Bar(_)));
        let mut next_note = 0;
        for (index, item) in line.items.iter().enumerate() {
            let (before, head, after, share) = rooms[index];
            match item {
                Item::Bar(bar) => {
                    let left = if index + 1 == line.items.len() && ends_in_bar && justify { width - head } else { x };
                    self.bar(*bar, left);
                    x = left + head + after;
                }
                Item::Note(_) => {
                    let p = &mut placed[next_note];
                    next_note += 1;
                    p.left = x;
                    // With seconds, unshifted heads take the left half: a
                    // down stem's move right once it's known.
                    p.x = x + before + head / if p.seconds { 4.0 } else { 2.0 };
                    x += before + head + after + share * stretch;
                }
            }
        }

        self.stems(line, &mut placed);
        for k in 0..placed.len() {
            self.note(line, &placed, k)?;
        }
        self.ties_and_slurs(line, &placed, width);
        self.tuplets(line, &placed)?;
        Ok(())
    }

    /// Stem directions, stems and beams.
    fn stems(&mut self, line: &Line, placed: &mut [Placed]) {
        let sp = self.sp;
        // Beamed groups: notes of an eighth or less, written together.
        let mut groups: Vec<Vec<usize>> = Vec::new();
        let mut current: Vec<usize> = Vec::new();
        for k in 0..placed.len() {
            let note = match &line.items[placed[k].item] {
                Item::Note(n) => n,
                Item::Bar(_) => unreachable!(),
            };
            let beamable = !placed[k].rest && placed[k].base >= 3;
            let follows = k > 0 && placed[k - 1].item + 1 == placed[k].item && note.joined;
            if beamable && follows && !current.is_empty() && *current.last().unwrap() == k - 1 {
                current.push(k);
            } else {
                if current.len() >= 2 {
                    groups.push(std::mem::take(&mut current));
                }
                current.clear();
                if beamable {
                    current.push(k);
                }
            }
        }
        if current.len() >= 2 {
            groups.push(current);
        }
        // Single notes: the farther head from the middle line decides.
        for p in placed.iter_mut() {
            if p.rest {
                p.top = self.y(6);
                p.bottom = self.y(2);
                continue;
            }
            let (low, high) = (p.places[0], *p.places.last().unwrap());
            p.up = (high - 4) < (4 - low);
            p.top = self.y(high) - 0.5 * sp;
            p.bottom = self.y(low) + 0.5 * sp;
        }
        for group in &groups {
            let (low, high) = group.iter().fold((i32::MAX, i32::MIN), |(lo, hi), &k| (lo.min(placed[k].places[0]), hi.max(*placed[k].places.last().unwrap())));
            let up = (high - 4) < (4 - low);
            for &k in group {
                placed[k].up = up;
                placed[k].beamed = true;
            }
        }
        for p in placed.iter_mut() {
            if p.rest {
                continue;
            }
            if p.seconds && !p.up {
                p.x += if p.base == 0 { 1.65 * sp } else { 1.25 * sp };
            }
            p.stem_x = if p.up { p.x + 0.6 * sp } else { p.x - 0.6 * sp };
            let (low, high) = (p.places[0], *p.places.last().unwrap());
            let flags = p.base.saturating_sub(3) as f32;
            if p.up {
                p.stem_end = (self.y(high) - (3.5 + 0.75 * flags) * sp).min(self.y(4));
            } else {
                p.stem_end = (self.y(low) + (3.5 + 0.75 * flags) * sp).max(self.y(4));
            }
        }
        // Beams: a line from the first stem to the last, sloping with the
        // heads at most a space, every stem at least three and a half long.
        let thick = 0.48 * sp;
        for group in &groups {
            let up = placed[group[0]].up;
            let levels = group.iter().map(|&k| placed[k].base - 2).max().unwrap_or(1);
            let (first, last) = (group[0], *group.last().unwrap());
            let head_y = |p: &Placed| if up { self.y(*p.places.last().unwrap()) } else { self.y(p.places[0]) };
            let (x0, x1) = (placed[first].stem_x, placed[last].stem_x);
            let rise = (head_y(&placed[last]) - head_y(&placed[first])).clamp(-sp, sp);
            let slope = if x1 > x0 { rise / (x1 - x0) } else { 0.0 };
            let reach = (3.25 + 0.75 * (levels as f32 - 1.0)) * sp;
            let edge = group.iter().map(|&k| {
                let p = &placed[k];
                let ideal = if up { head_y(p) - reach } else { head_y(p) + reach };
                ideal - slope * (p.stem_x - x0)
            });
            let c = if up { edge.fold(f32::MAX, f32::min) } else { edge.fold(f32::MIN, f32::max) };
            let at = |x: f32| c + slope * (x - x0);
            for &k in group {
                let x = placed[k].stem_x;
                placed[k].stem_end = at(x);
            }
            let toward = if up { 1.0 } else { -1.0 };
            let band = |e: &mut Self, from: f32, to: f32, level: u32| {
                let shift = toward * (level as f32 - 1.0) * 0.75 * sp;
                let (a, b) = (at(from) + shift, at(to) + shift);
                e.add(4, polygon(&[Vec2::new(from, a), Vec2::new(to, b), Vec2::new(to, b + toward * thick), Vec2::new(from, a + toward * thick)]));
            };
            band(self, x0, x1, 1);
            for level in 2..=levels {
                let short = |k: usize| placed[k].base >= level + 2;
                let mut i = 0;
                while i < group.len() {
                    if !short(group[i]) {
                        i += 1;
                        continue;
                    }
                    let mut j = i;
                    while j + 1 < group.len() && short(group[j + 1]) {
                        j += 1;
                    }
                    let (a, b) = (placed[group[i]].stem_x, placed[group[j]].stem_x);
                    if j > i {
                        band(self, a, b, level);
                    } else if i + 1 == group.len() {
                        band(self, a - 1.1 * sp, a, level);
                    } else {
                        band(self, a, a + 1.1 * sp, level);
                    }
                    i = j + 1;
                }
            }
        }
        for p in placed.iter_mut() {
            if p.rest {
                continue;
            }
            p.top = p.top.min(if p.up { p.stem_end } else { p.top });
            p.bottom = p.bottom.max(if p.up { p.bottom } else { p.stem_end });
        }
    }

    fn note(&mut self, line: &Line, placed: &[Placed], k: usize) -> Result<(), String> {
        let sp = self.sp;
        let p = &placed[k];
        let note = match &line.items[p.item] {
            Item::Note(n) => n,
            Item::Bar(_) => unreachable!(),
        };
        if note.invisible {
            return Ok(());
        }
        if p.rest {
            let name = ["rest_whole", "rest_half", "rest_quarter", "rest_eighth", "rest_sixteenth", "rest_sixteenth"][p.base as usize];
            self.put(name, Vec2::new(p.x, self.y(4)), 1.0, false)?;
            for d in 0..p.dots {
                let y = self.y(5);
                self.add(4, StrokePath::circle(Vec2::new(p.x + (0.9 + 0.5 * d as f32) * sp, y), 0.18 * sp));
            }
            return self.marks(note, p);
        }
        // Heads: a second's upper head goes right of an up stem, its lower
        // left of a down one.
        let head = match p.base {
            0 => "head_whole",
            1 => "head_open",
            _ => "head",
        };
        let width = if p.base == 0 { 1.65 * sp } else { 1.25 * sp };
        let mut shifted = vec![false; p.places.len()];
        if p.up {
            for i in 1..p.places.len() {
                shifted[i] = p.places[i] - p.places[i - 1] == 1 && !shifted[i - 1];
            }
        } else {
            for i in (0..p.places.len().saturating_sub(1)).rev() {
                shifted[i] = p.places[i + 1] - p.places[i] == 1 && !shifted[i + 1];
            }
        }
        for (i, &place) in p.places.iter().enumerate() {
            let x = if !shifted[i] { p.x } else if p.up { p.x + width - 0.05 * sp } else { p.x - width + 0.05 * sp };
            self.put(head, Vec2::new(x, self.y(place)), 1.0, false)?;
            self.ledgers(place, x, width / 2.0 + 0.45 * sp);
            for d in 0..p.dots {
                let dot_place = if place % 2 == 0 { place + 1 } else { place };
                let right = p.x + width / 2.0 + if shifted.iter().any(|&s| s) && p.up { width } else { 0.0 };
                let y = self.y(dot_place);
                self.add(4, StrokePath::circle(Vec2::new(right + (0.45 + 0.5 * d as f32) * sp, y), 0.18 * sp));
            }
        }
        // Accidentals, top down, each in the first column clear of those
        // near it.
        let mut columns: Vec<Vec<i32>> = Vec::new();
        let mut marked: Vec<(i32, Accidental)> = note.pitches.iter().filter_map(|pitch| {
            let place = pitch.step - if line.clef == Clef::Treble { 2 } else { -10 };
            pitch.accidental.map(|a| (place, a))
        }).collect();
        marked.sort_by(|a, b| b.0.cmp(&a.0));
        let left_of_heads = p.x - width / 2.0 - if !p.up && shifted.iter().any(|&s| s) { width } else { 0.0 };
        for (place, accidental) in marked {
            let column = (0..).find(|&c| columns.get(c).is_none_or(|placed: &Vec<i32>| placed.iter().all(|&q| (q - place).abs() >= 6))).unwrap();
            if columns.len() <= column {
                columns.push(Vec::new());
            }
            columns[column].push(place);
            let x = left_of_heads - (0.75 + 0.95 * column as f32) * sp;
            let y = self.y(place);
            match accidental {
                Accidental::Sharp => self.put("sharp", Vec2::new(x, y), 1.0, false)?,
                Accidental::Flat => self.put("flat", Vec2::new(x, y), 1.0, false)?,
                Accidental::Natural => self.put("natural", Vec2::new(x, y), 1.0, false)?,
                Accidental::DoubleSharp => self.put("double_sharp", Vec2::new(x, y), 1.0, false)?,
                Accidental::DoubleFlat => {
                    self.put("flat", Vec2::new(x, y), 1.0, false)?;
                    self.put("flat", Vec2::new(x - 0.7 * sp, y), 1.0, false)?;
                }
            }
        }
        // The stem, and flags if it isn't beamed.
        if p.base >= 1 {
            let (low, high) = (self.y(p.places[0]), self.y(*p.places.last().unwrap()));
            let from = if p.up { low - 0.2 * sp } else { high + 0.2 * sp };
            self.add(3, StrokePath::line(Vec2::new(p.stem_x, from), Vec2::new(p.stem_x, p.stem_end)));
            if !p.beamed && p.base >= 3 {
                for f in 0..p.base - 2 {
                    let shift = f as f32 * 0.75 * sp * if p.up { 1.0 } else { -1.0 };
                    let name = if p.up { "flag_up" } else { "flag_down" };
                    self.put(name, Vec2::new(p.stem_x, p.stem_end + shift), 1.0, false)?;
                }
            }
        }
        // Grace notes, small, stems up, flagged or beamed.
        if !note.grace.is_empty() {
            let small = 0.6;
            let n = note.grace.len();
            let mut stems = Vec::new();
            for (i, pitch) in note.grace.iter().enumerate() {
                let place = pitch.step - if line.clef == Clef::Treble { 2 } else { -10 };
                let x = p.left + (i as f32 + 0.5) * 1.0 * sp;
                let y = self.y(place);
                self.put("head", Vec2::new(x, y), small, false)?;
                self.ledgers(place, x, 0.6 * sp);
                let stem_x = x + 0.36 * sp;
                stems.push((stem_x, y - 0.1 * sp, y - 2.4 * sp));
            }
            if n == 1 {
                let (x, from, to) = stems[0];
                self.add(3, StrokePath::line(Vec2::new(x, from), Vec2::new(x, to)));
                self.put("flag_up", Vec2::new(x, to), small, false)?;
            } else {
                let top = stems.iter().map(|s| s.2).fold(f32::MAX, f32::min);
                for &(x, from, _) in &stems {
                    self.add(3, StrokePath::line(Vec2::new(x, from), Vec2::new(x, top)));
                }
                let (a, b) = (stems[0].0, stems[n - 1].0);
                let t = 0.3 * sp;
                self.add(4, polygon(&[Vec2::new(a, top), Vec2::new(b, top), Vec2::new(b, top + t), Vec2::new(a, top + t)]));
            }
        }
        self.marks(note, p)
    }

    /// A note's fermata, accent and staccato.
    fn marks(&mut self, note: &Note, p: &Placed) -> Result<(), String> {
        let sp = self.sp;
        if note.fermata {
            let y = p.top.min(0.0) - 0.8 * sp;
            self.put("fermata", Vec2::new(p.x, y), 1.0, false)?;
        }
        if p.rest {
            return Ok(());
        }
        let (low, high) = (self.y(p.places[0]), self.y(*p.places.last().unwrap()));
        // On the heads' side.
        let mut shift = 0.0;
        if note.staccato {
            let y = if p.up { low + 1.0 * sp } else { high - 1.0 * sp };
            self.add(4, StrokePath::circle(Vec2::new(p.x, y), 0.16 * sp));
            shift = 0.8 * sp;
        }
        if note.accent {
            let y = if p.up { low + 1.5 * sp + shift } else { high - 1.5 * sp - shift };
            self.put("accent", Vec2::new(p.x, y), 1.0, false)?;
        }
        Ok(())
    }

    fn ties_and_slurs(&mut self, line: &Line, placed: &[Placed], width: f32) {
        let sp = self.sp;
        let note_of = |p: &Placed| match &line.items[p.item] {
            Item::Note(n) => n.clone(),
            Item::Bar(_) => unreachable!(),
        };
        for k in 0..placed.len() {
            let p = &placed[k];
            let note = note_of(p);
            if !note.tie || p.rest {
                continue;
            }
            let next = placed.get(k + 1).filter(|q| !q.rest);
            let side = if p.up { 1.0 } else { -1.0 };
            for &place in &p.places {
                if let Some(q) = next {
                    if !q.places.contains(&place) {
                        continue;
                    }
                }
                let y = self.y(place) + side * 0.6 * sp;
                let a = Vec2::new(p.x + 0.7 * sp, y);
                let b = match next {
                    Some(q) => Vec2::new(q.x - 0.7 * sp, y),
                    None => Vec2::new(width - 0.3 * sp, y),
                };
                let bow = side * (0.6 * sp + 0.06 * (b.x - a.x)).min(1.4 * sp);
                let c1 = Vec2::new(a.x + (b.x - a.x) * 0.25, y + bow);
                let c2 = Vec2::new(a.x + (b.x - a.x) * 0.75, y + bow);
                self.add(3, curve(a, c1, c2, b));
            }
        }
        // Slurs: each ( to its ), over the heads if stems go down or mix.
        let mut open: Vec<usize> = Vec::new();
        for k in 0..placed.len() {
            let note = note_of(&placed[k]);
            for _ in 0..note.slurs_open {
                open.push(k);
            }
            for _ in 0..note.slurs_close {
                let Some(start) = open.pop() else { continue };
                if start == k {
                    continue;
                }
                let span = &placed[start..=k];
                let below = span.iter().all(|q| q.up || q.rest);
                let side = if below { 1.0 } else { -1.0 };
                let end_y = |q: &Placed| if q.rest { if below { q.bottom } else { q.top } } else if below { self.y(q.places[0]) + 0.9 * sp } else { self.y(*q.places.last().unwrap()) - 0.9 * sp };
                let (first, last) = (&placed[start], &placed[k]);
                let a = Vec2::new(first.x, end_y(first));
                let b = Vec2::new(last.x, end_y(last));
                // Clear the notes between: how far past the line a to b
                // their extremes reach.
                let mut clear: f32 = 0.0;
                for q in &span[1..span.len() - 1] {
                    let t = if b.x > a.x { (q.x - a.x) / (b.x - a.x) } else { 0.5 };
                    let line_y = a.y + (b.y - a.y) * t;
                    let reach = if below { q.bottom + 0.5 * sp - line_y } else { line_y - (q.top - 0.5 * sp) };
                    clear = clear.max(reach);
                }
                let height = (0.12 * (b.x - a.x)).clamp(sp, 3.0 * sp).max(clear + 0.5 * sp);
                let bow = side * height * 4.0 / 3.0;
                let c1 = Vec2::new(a.x + (b.x - a.x) * 0.2, a.y + (b.y - a.y) * 0.2 + bow);
                let c2 = Vec2::new(a.x + (b.x - a.x) * 0.8, a.y + (b.y - a.y) * 0.8 + bow);
                self.add(3, curve(a, c1, c2, b));
            }
        }
    }

    fn tuplets(&mut self, line: &Line, placed: &[Placed]) -> Result<(), String> {
        let sp = self.sp;
        let mut seen: Vec<usize> = Vec::new();
        for p in placed {
            let Item::Note(note) = &line.items[p.item] else { continue };
            let Some((group, number)) = note.tuplet else { continue };
            if seen.contains(&group) {
                continue;
            }
            seen.push(group);
            let members: Vec<&Placed> = placed.iter().filter(|q| matches!(&line.items[q.item], Item::Note(n) if n.tuplet.map(|t| t.0) == Some(group))).collect();
            let x = (members[0].x + members[members.len() - 1].x) / 2.0;
            let above = members.iter().any(|q| q.up || q.rest);
            let y = if above { members.iter().map(|q| q.top).fold(f32::MAX, f32::min).min(0.0) - 1.0 * sp } else { members.iter().map(|q| q.bottom).fold(f32::MIN, f32::max).max(4.0 * sp) + 1.0 * sp };
            self.put(&number.to_string(), Vec2::new(x, y), 0.6, false)?;
        }
        Ok(())
    }

    /// The highest and lowest the staff's marks reach, about its top line.
    fn extent(&self) -> (f32, f32) {
        let (mut lo, mut hi) = (0.0f32, 4.0 * self.sp);
        for part in &self.parts {
            part.for_each_point(|p| {
                lo = lo.min(p.y);
                hi = hi.max(p.y);
            });
        }
        (lo, hi)
    }
}

fn fraction(length: f64) -> String {
    for d in [1u32, 2, 4, 8, 16, 32, 64, 3, 6, 12, 24, 48] {
        let n = length * d as f64;
        if (n - n.round()).abs() < 1e-9 {
            return format!("{}/{}", n.round() as i64, d);
        }
    }
    format!("{:.3}", length)
}

/// The music `text` writes, set on staves from `at` (the first staff's top
/// line's left end), each `width` long, as parts: staff (the lines and
/// ledger lines), bars, signs (clefs, key and time signatures), notes
/// (stems, flags, accidentals, rests, ties, slurs and marks), fill (what
/// of the notes and bars is laid flat: heads, beams, dots, thick bars) and
/// fill_signs (the signs' flat parts). `glyph` gives the music glyphset's
/// glyphs by name.
pub fn engrave(text: &str, at: Vec2, width: f32, settings: &Settings, glyph: &dyn Fn(&str) -> Option<Symbol>) -> Result<Parts, String> {
    let lines = parse(text)?;
    if lines.is_empty() {
        return Err("there's no music in the text: only fields, comments or blank lines".into());
    }
    let sp = settings.space;
    let mut parts: [StrokePath; 6] = Default::default();
    let mut top = at.y;
    let mut last_bottom: Option<f32> = None;
    for line in &lines {
        let mut e = Engraver::new(sp, glyph);
        e.line(line, width, settings.justify)?;
        let (lo, hi) = e.extent();
        if let Some(bottom) = last_bottom {
            top = (top + settings.spacing).max(bottom + sp - lo);
        }
        last_bottom = Some(top + hi);
        for (k, part) in e.parts.into_iter().enumerate() {
            parts[k].append(part.translated_by(Vec2::new(at.x, top)));
        }
    }
    Ok(NAMES.iter().map(|n| n.to_string()).zip(parts).collect())
}

#[cfg(test)]
mod tests {
    use std::rc::Rc;

    use super::*;
    use crate::journal::symbol::{SymbolBase, SymbolType};

    fn glyph(_: &str) -> Option<Symbol> {
        let path = StrokePath::line(Vec2::new(-0.1, 0.0), Vec2::new(0.1, 0.0));
        Some(Symbol::new_default_from_base_rc(Rc::new(SymbolBase::new(SymbolType::Pathed(path)))))
    }

    fn notes(line: &Line) -> Vec<&Note> {
        line.items.iter().filter_map(|i| match i {
            Item::Note(n) => Some(n),
            Item::Bar(_) => None,
        }).collect()
    }

    #[test]
    fn reads_notes_lengths_and_fields() {
        let lines = parse("X:1\nT:Dirge\nM:3/4\nL:1/8\nK:A\ne2 A2 B2 | c2 e2- e>f |]\nK:F bass\n[CEG]4 z2 :|").unwrap();
        assert_eq!(lines.len(), 2);
        assert_eq!(lines[0].key, 3);
        assert_eq!(lines[0].meter, Some(Meter::Fraction(3, 4)));
        assert_eq!(lines[1].meter, None, "the time is shown once");
        assert_eq!(lines[1].clef, Clef::Bass);
        assert_eq!(lines[1].key, -1);
        let first = notes(&lines[0]);
        assert_eq!(first[0].pitches[0].step, 9, "e is the E above middle C's octave");
        assert!((first[0].length - 0.25).abs() < 1e-9);
        assert!(first[4].tie);
        // An eighth each, e dotted (3/16) and f halved (1/16).
        assert!((first[5].length - 0.1875).abs() < 1e-9 && (first[6].length - 0.0625).abs() < 1e-9, "e>f dots e and halves f");
        assert_eq!(notes(&lines[1])[0].pitches.len(), 3);
        assert!(notes(&lines[1])[1].pitches.is_empty());
    }

    #[test]
    fn beams_follow_spacing_and_errors_name_the_line() {
        let lines = parse("L:1/8\nK:C\ncd ef g a").unwrap();
        let n = notes(&lines[0]);
        assert!(!n[0].joined && n[1].joined && !n[2].joined && n[3].joined && !n[4].joined);
        assert!(parse("K:C\nc d @").unwrap_err().starts_with("line 2, column 5"));
        assert!(parse("K:Q").unwrap_err().contains("no key"));
    }

    #[test]
    fn notation_takes_dots_and_refuses_the_rest() {
        assert_eq!(notation(0.25), Some((2, 0)));
        assert_eq!(notation(0.375), Some((2, 1)));
        assert_eq!(notation(0.0625), Some((4, 0)));
        assert_eq!(notation(0.625), None);
    }

    #[test]
    fn engraves_staves_one_under_another() {
        let settings = Settings { space: 8.0, spacing: 80.0, justify: true };
        let parts = engrave("M:3/4\nK:D\nd2 cB A2 | G4 z2 |]\n(3ABc d2 {g}e2 |", Vec2::new(10.0, 20.0), 500.0, &settings, &glyph).unwrap();
        let names: Vec<&str> = parts.iter().map(|(n, _)| n.as_str()).collect();
        assert_eq!(names, NAMES.to_vec());
        let staff = &parts[0].1;
        let mut ys = Vec::new();
        staff.for_each_point(|p| ys.push(p.y));
        assert!(ys.iter().any(|&y| (y - 20.0).abs() < 1e-3), "the first staff's top line is at `at`");
        assert!(ys.iter().any(|&y| y >= 100.0 - 1e-3), "the second staff is a spacing lower");
        let mut xs = Vec::new();
        parts[1].1.for_each_point(|p| xs.push(p.x));
        assert!(xs.iter().any(|&x| (x - 510.0).abs() < 5.0), "the final bar ends the staff");
        assert!(engrave("K:C\nc5", Vec2::new(0.0, 0.0), 300.0, &settings, &glyph).unwrap_err().contains("5/8"));
    }
}
