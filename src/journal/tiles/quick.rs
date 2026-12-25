//! Brushes drawn the quick way: shaders, made from Darkly's, that lay a
//! stroke's dabs on nine of the render's pixels at a time (`quick.wgsl`).
//!
//! It's for brushes with one tip, whose dabs differ in where they are, how
//! big they are, how hard they're pressed and what's random for each, and
//! no more: then a run of them takes a few numbers (`runs`), and most of
//! what goes into drawing one is the same for pixels side by side. What
//! they draw isn't Darkly's to the bit, as `exact` drawing is, but the
//! edges are where Darkly puts them, near enough that they can't be told
//! apart.
//!
//! What a brush does is read off the text of its own shader, a line at a
//! time. A brush with anything in it that this doesn't know is drawn the
//! exact way.
//!
//! Brushes that go by the ink that's under them (`Law::reads`) are only
//! drawn here in the quick way. They have two shaders: one that looks at the
//! ink, and one that draws by what it found.

use super::brush::{Law, TileBrush};
use super::draw::darklys;

/// How much of a tip's radius its edge fades over, for its dabs to lay ink
/// too thin for eight bits to hold its colour.
const SOFT: f32 = 0.5;

/// What draws a brush's strokes the quick way.
pub struct Quick {
    /// The shader for tiles where nothing's to be coloured by a gradient,
    /// and the one for the rest.
    pub plain: String,
    pub painted: String,
    /// The one that looks at the ink first, if it goes by that.
    pub looks: Option<String>,
    /// How many workgroups each takes for a tile, or looking, for a tile or
    /// a dab.
    pub groups: u32,
    pub look_groups: u32,
    /// The outline of its tip, if that isn't round.
    pub outline: Option<Outline>,
}

/// What every shader on tiles has.
const PASSES: &str = concat!(include_str!("../gpu_colour.wgsl"), include_str!("passes.wgsl"), include_str!("run.wgsl"));

impl Quick {
    /// The shaders of a brush, or `None` if it can't be drawn the quick way.
    pub fn new(brush: &TileBrush) -> Option<Quick> {
        match brush.law {
            Law::Paint { .. } => Quick::laying(brush),
            Law::Wet { pickup, .. } => Quick::wetting(brush, pickup),
            Law::Warp { strength, softness } => {
                let draws = format!("{PASSES}{}", include_str!("warp.wgsl"));
                let looks = format!("{PASSES}const STRENGTH: f32 = {strength:?};\nconst SOFTNESS: f32 = {softness:?};\n{}", include_str!("warp_looks.wgsl"));
                Some(Quick { plain: draws.clone(), painted: draws, looks: Some(looks), groups: 3, look_groups: 3, outline: None })
            }
        }
    }

    /// Those of a brush that lays ink.
    fn laying(brush: &TileBrush) -> Option<Quick> {
        let Laying { tip, shows, colour, wash, build } = Laying::read(&brush.compiled.stroke_wgsl, brush.compiled.channels.first().map(|c| &*c.name))?;
        let (tip, shape, outline) = tip.shaped()?;
        let mask = tip.mask.as_str();
        // Whether its colour changes from dab to dab, or goes by where in the
        // stroke it is, and nothing else does that shouldn't.
        let goes_by = |of: &str, name: &str| Some(tip.needs(of, "")?.iter().any(|text| mentions(text, name)));
        let changes = goes_by(&colour, mask)?;
        let varied = changes || goes_by(&colour, "target_pos")?;
        let (washes, builds) = (wash.is_some(), build.is_some());
        if changes && washes {
            return None;
        }
        if varied {
            let (_, alpha) = split(colour.strip_prefix("vec4<f32>(")?.strip_suffix(')')?)?;
            if goes_by(alpha, mask)? || goes_by(alpha, "target_pos")? {
                return None;
            }
        }
        let tinted = !washes && (changes || constant(&tip.band)? >= SOFT);

        // Each part of how a dab's laid as a function, if it's made from no
        // more than it should be.
        let flow = |of: &Option<String>| of.as_deref().map_or(Some("return 0.0;".to_string()), |flow| tip.of_dab(flow));
        let switches = [("GRAINY", shows.is_some()), ("TINTED", tinted), ("VARIED", varied), ("WASHES", washes), ("BUILDS", builds)]
            .map(|(name, on)| format!("const {name}: bool = {on};\n")).concat();
        let made = format!(
            "{}{shape}{switches}\
             fn dab_wash(d: DabRecord) -> f32 {{\n{}}}\n\
             fn dab_build(d: DabRecord) -> f32 {{\n{}}}\n\
             {}\
             fn dab_colour(target_pos: vec2<f32>, {mask}: f32) -> vec4<f32> {{\n{}}}\n",
            tip.functions(brush, "\nfn dab_pixel(")?,
            flow(&wash)?,
            flow(&build)?,
            shows.map_or(Some(ALL_SHOWS.to_string()), |shows| shows.functions(&tip, brush))?,
            tip.body(&colour, &["d"], "")?,
        );
        let shared = [&made, PASSES, include_str!("quick.wgsl")].concat();
        // (How a stroke that isn't one colour throughout comes out goes by
        // what's under it too, when eight bits can't hold how little a dab
        // of it lays.)
        if washes || tinted {
            let draws = [&shared, include_str!("quick_wash.wgsl"), include_str!("quick_up.wgsl")].concat();
            return Some(Quick { plain: draws.clone(), painted: draws, looks: None, groups: 1, look_groups: 0, outline });
        }
        let draws = |painted: bool| format!("{shared}const PAINTED: bool = {painted};\n{}", include_str!("quick_down.wgsl"));
        Some(Quick { plain: draws(false), painted: draws(true), looks: None, groups: 1, look_groups: 0, outline })
    }

    /// Those of a wet brush, which picks up what's within so much of its
    /// dabs' radius.
    fn wetting(brush: &TileBrush, pickup: f32) -> Option<Quick> {
        let Wetting { tip, flow, colour, wetness } = Wetting::read(&brush.compiled.stroke_wgsl)?;
        let (tip, shape, outline) = tip.shaped()?;
        let mask = tip.mask.as_str();
        let made = format!(
            "{}{shape}const GRAINY: bool = false;\nconst TINTED: bool = false;\nconst VARIED: bool = false;\nconst WASHES: bool = false;\nconst BUILDS: bool = false;\n\
             const PICKUP: f32 = {pickup:?};\n\
             fn dab_wash(d: DabRecord) -> f32 {{\n    return 0.0;\n}}\n\
             fn dab_build(d: DabRecord) -> f32 {{\n    return 0.0;\n}}\n\
             {ALL_SHOWS}\
             fn dab_flow(d: DabRecord) -> f32 {{\n{}}}\n\
             fn dab_wetness(d: DabRecord) -> f32 {{\n{}}}\n\
             fn dab_colour(target_pos: vec2<f32>, {mask}: f32) -> vec4<f32> {{\n{}}}\n",
            tip.functions(brush, "\nconst WC_GRID")?,
            tip.of_dab(&flow)?,
            tip.of_dab(&wetness)?,
            tip.body(&colour, &["d", "target_pos", mask], "")?,
        );
        let shared = [&made, PASSES, include_str!("quick.wgsl")].concat();
        let draws = [&shared, include_str!("quick_wet.wgsl"), include_str!("quick_up.wgsl")].concat();
        let looks = [&shared, include_str!("wet_looks.wgsl")].concat();
        Some(Quick { plain: draws.clone(), painted: draws, looks: Some(looks), groups: 1, look_groups: 1, outline })
    }
}

/// `let NAME = VALUE;`, or with a type.
fn named(line: &str) -> Option<(String, String)> {
    let (name, value) = line.strip_prefix("let ")?.strip_suffix(';')?.split_once(" = ")?;
    Some((name.split(':').next()?.to_string(), value.to_string()))
}

/// How much of a brush's tip is on a pixel, as its shader's text has it: the
/// expressions it's made from, and the lines that name what's in them, and
/// in what else is made for a dab.
struct Tip {
    /// What the tip's outline is made from, as `ShapeParams` takes it, and
    /// how much of its radius its edge fades over.
    shape: Vec<String>,
    band: String,
    /// What names how much of it's on a pixel.
    mask: String,
    lines: Vec<(String, String)>,
}

impl Tip {
    /// From the lines of a shader's `function`, up to the one that starts
    /// with `until`: the rest of that, and the lines after it, come too.
    fn read<'a>(shader: &'a str, function: &str, until: &str) -> Option<(Tip, &'a str, impl Iterator<Item = &'a str>)> {
        let body = shader.split_once(function)?.1.split_once("\n}\n")?.0;
        let mut text = body.lines().map(str::trim).skip_while(|line| !line.starts_with("let sel = ")).skip(1);
        let (mut lines, mut tip) = (Vec::new(), None);
        loop {
            let line = text.next()?;
            if line.ends_with(": ShapeParams = ShapeParams(") && tip.is_none() {
                let shape: Vec<String> = text.by_ref().take_while(|line| *line != ");").map(|line| line.trim_end_matches(',').to_string()).collect();
                let band = named(text.next()?)?.1;
                let (mask, value) = named(text.next()?)?;
                let of = mask.strip_prefix("circle_")?;
                if value != format!("shape_coverage(circle_params_{of}, theta, local_dist, circle_{of}_band)") || shape.len() != 11 {
                    return None;
                }
                tip = Some((shape, band, mask));
            } else if let Some(rest) = line.strip_prefix(until) {
                let (shape, band, mask) = tip?;
                return Some((Tip { shape, band, mask, lines }, rest, text));
            } else {
                lines.push(named(line)?);
            }
        }
    }

    /// The tip as `quick.wgsl` has it: what says so, and its outline, if it
    /// isn't round. `None` if it isn't one that can.
    fn shaped(mut self) -> Option<(Tip, String, Option<Outline>)> {
        let number = |i: usize| constant(&self.shape[i]);
        let (algorithm, aspect) = (number(0)? as u32, number(10)?);
        let outline = match algorithm {
            0 if number(1) == Some(0.0) => None,
            0 => Some(Outline::Wave { frequency: number(2)? }),
            1 => Some(Outline::Bumps { frequency: number(2)? as u32, octaves: number(6)? as u32, persistence: number(4)? }),
            _ => Some(Outline::Formula { frequency: number(2)?, powers: [number(7)?, number(8)?, number(9)?] }),
        };
        if outline.is_some_and(|outline| !outline.fits()) {
            return None;
        }
        // An oval is turned the same way throughout.
        let oval = aspect < 1.0;
        let rotation = if oval { number(3)? } else { 0.0 };
        if let Some(Outline::Formula { .. }) = outline {
            // (It isn't made any more or less of.)
            self.shape[1] = "1.0".to_string();
        }
        let [seeds, turns] = outline.map_or([1, 1], |outline| outline.size());
        let numbers = [("STRETCH", 1.0 / (aspect * aspect)), ("LONGER", 1.0 / aspect), ("TIP_COS", rotation.cos()), ("TIP_SIN", rotation.sin())]
            .map(|(name, number)| format!("const {name}: f32 = {number:?};\n")).concat();
        let text = format!(
            "const OVAL: bool = {oval};\nconst BUMPY: bool = {};\nconst CURVED: bool = {};\nconst SEEDS: u32 = {seeds}u;\nconst TURNS: u32 = {turns}u;\n{numbers}\
             fn dab_tip(d: DabRecord) -> ShapeParams {{\n{}}}\n\
             fn dab_band(d: DabRecord) -> f32 {{\n{}}}\n\
             fn stroke_colour(target_pos: vec2<f32>) -> vec4<f32> {{\n    return dab_colour(target_pos, 1.0);\n}}\n",
            outline.is_some(),
            matches!(outline, Some(Outline::Bumps { .. })),
            self.of_dab(&format!("ShapeParams({})", self.shape.join(", ")))?,
            self.of_dab(&self.band)?,
        );
        Some((self, text, outline))
    }

    /// Darkly's own functions for a brush, which its shader has before
    /// `end`, and one that makes a dab's record from the run it's in.
    fn functions(&self, brush: &TileBrush, end: &str) -> Option<String> {
        if brush.compiled.brush_extent_extra_px != 0.0 {
            return None;
        }
        Some(format!(
            "{}\nconst REACH: f32 = {:?};\n\
             fn dab_record(run: Run, dab: u32, at: vec2<f32>, radius: f32, pressure: f32) -> DabRecord {{\n    return DabRecord(at, radius * REACH, 1.0 / radius, {});\n}}\n",
            darklys(brush, end, "")?,
            brush.compiled.brush_extent_factor,
            brush.from_run()?.join(", "),
        ))
    }

    /// An expression, and those of the lines it needs, last first, but the
    /// one that names what's `given`. `None` if any is made from what's only
    /// there for a pixel of a dab.
    fn needs<'a>(&'a self, expression: &'a str, given: &str) -> Option<Vec<&'a str>> {
        let mut needed = vec![expression];
        for (name, value) in self.lines.iter().rev() {
            if name != given && needed.iter().any(|text| mentions(text, name)) {
                needed.push(value);
            }
        }
        let missing = ["theta", "local", "local_dist", "local_dist_px", "local_uv", "layer_px", "canvas_size", "canvas_origin", "sel"];
        (!needed.iter().any(|text| missing.iter().any(|name| mentions(text, name)))).then_some(needed)
    }

    /// The body of a function that gives back an expression, from what's
    /// `given` it, or `None` if that's made from any of what's named.
    fn body(&self, expression: &str, but: &[&str], given: &str) -> Option<String> {
        let needed = self.needs(expression, given)?;
        if needed.iter().any(|text| but.iter().any(|name| mentions(text, name))) {
            return None;
        }
        let lines: String = self.lines.iter().filter(|(_, value)| needed[1..].iter().any(|text| std::ptr::eq(*text, value.as_str())))
            .map(|(name, value)| format!("    let {name} = {value};\n")).collect();
        Some(format!("{lines}    return {expression};\n"))
    }

    /// The body of one that's the same all over a dab.
    fn of_dab(&self, expression: &str) -> Option<String> {
        self.body(expression, &["target_pos", &self.mask], "")
    }
}

/// How much of a dab shows somewhere, if it's not just how much of its tip
/// is there.
struct Shows {
    /// What it goes by that's the same for all of a stroke's dabs: a grain
    /// in the paper. What names that, and what it is.
    paper: String,
    grain: String,
    /// How much shows, by that and how much of the tip's there.
    much: String,
}

/// `Shows::functions`, for a brush whose tip all shows.
const ALL_SHOWS: &str = "\
    fn grain(d: DabRecord, target_pos: vec2<f32>) -> f32 {\n    return 1.0;\n}\n\
    fn dab_shows(d: DabRecord, tip: f32, paper: f32) -> f32 {\n    return tip;\n}\n";

impl Shows {
    /// From how much of a dab its shader stamps, once that's not just its
    /// tip.
    fn read(tip: &Tip, stamped: &str) -> Option<Shows> {
        if let Some(grain) = stamped.strip_prefix(&format!("(({}) * (", tip.mask)).and_then(|rest| rest.strip_suffix("))")).filter(|grain| balanced(grain)) {
            return Some(Shows { paper: "paper".to_string(), grain: grain.to_string(), much: format!("{} * paper", tip.mask) });
        }
        // The one noise it's made from, if there's any.
        let needed = tip.needs(stamped, "")?;
        let mut noises = tip.lines.iter().filter(|(_, value)| value.starts_with("(textureSampleLevel(") && value.ends_with(").r") && needed.contains(&value.as_str()));
        let (paper, grain) = noises.next().map_or(("paper".to_string(), "1.0".to_string()), Clone::clone);
        noises.next().is_none().then(|| Shows { paper, grain, much: stamped.to_string() })
    }

    /// The functions that work both out, or `None` if either's made from
    /// anything it shouldn't be.
    fn functions(&self, tip: &Tip, brush: &TileBrush) -> Option<String> {
        let Shows { paper, grain, much } = self;
        // The grain can go by nothing of a dab's own.
        let own = brush.of_a_dab()?;
        let own: Vec<String> = own.iter().map(|name| format!("d.{name}")).collect();
        if tip.needs(grain, "")?.iter().any(|text| mentions(text, &tip.mask) || own.iter().any(|name| mentions(text, name)) || text.contains("d.pos") || text.contains("d.bbox") || text.contains("d.inv")) {
            return None;
        }
        Some(format!(
            "fn grain(d: DabRecord, target_pos: vec2<f32>) -> f32 {{\n{}}}\n\
             fn dab_shows(d: DabRecord, {}: f32, {paper}: f32) -> f32 {{\n{}}}\n",
            tip.body(grain, &[], "")?,
            tip.mask,
            tip.body(much, &["target_pos"], paper)?,
        ))
    }
}

/// How a brush's shader lays a dab of ink.
struct Laying {
    tip: Tip,
    shows: Option<Shows>,
    colour: String,
    /// How strongly a dab's wash and its build-up are laid, if they are.
    wash: Option<String>,
    build: Option<String>,
}

impl Laying {
    /// From the whole text of a brush's shader, which has its build-up in
    /// `channel` if it lays a wash too. `None` if anything in it isn't as
    /// expected.
    fn read(shader: &str, channel: Option<&str>) -> Option<Laying> {
        let (tip, stamp, mut text) = Tip::read(shader, "\nfn dab_pixel(", "let rgba = stamp_stamp(")?;
        let (stamped, colour) = split(stamp.strip_suffix(");")?)?;
        let shows = if stamped == tip.mask { None } else { Some(Shows::read(&tip, stamped)?) };

        if [text.next()?, text.next()?, text.next()?] != ["if (rgba.a * sel == 0.0) {", "return;", "}"] {
            return None;
        }
        let rest: Vec<&str> = text.collect();
        let flows: Vec<(String, String)> = rest.iter().map_while(|line| named(line).filter(|(name, _)| name.ends_with("_flow"))).collect();
        let flow = |law: &str| flows.iter().find(|(name, _)| *name == format!("{law}_flow")).map(|(_, value)| value.as_str());
        let laid = |law: &str, of: &str| format!("ground_texel = pack_ground(accumulate_{law}({of}, unpack_ground(ground_texel)));");
        let rest = &rest[flows.len()..];
        let (wash, build) = match rest {
            [src, lay] if *src == "let src = rgba * build_flow * sel;" && *lay == laid("build", "src") => (None, Some(flow("build")?.to_string())),
            [src, lay] if *src == "let src = rgba * wash_flow * sel;" && *lay == laid("wash", "src") => (Some(flow("wash")?.to_string()), None),
            [wash, build, lay, was, now, "if (build_now.r != build_was.r) {", store, "}"]
                if *lay == laid("wash", "wash_src") && *was == format!("let build_was = textureLoad({}, layer_px);", channel?)
                    && *now == "let build_now = pack_ground(accumulate_build(build_src, unpack_ground(build_was)));"
                    && *store == format!("textureStore({}, layer_px, build_now);", channel?) => {
                let share = |line: &str, law: &str| {
                    let share = line.strip_prefix(&format!("let {law}_src = rgba * {law}_flow * sel * "))?.strip_suffix(';')?;
                    constant(share)?;
                    Some(format!("({}) * {share}", flow(law)?))
                };
                (Some(share(wash, "wash")?), Some(share(build, "build")?))
            }
            _ => return None,
        };
        Some(Laying { tip, shows, colour: colour.to_string(), wash, build })
    }
}

/// How a wet brush's shader makes a dab: what multiplies how much of its own
/// colour it lays, that colour, and how much of what's under it it covers.
struct Wetting {
    tip: Tip,
    flow: String,
    colour: String,
    wetness: String,
}

impl Wetting {
    /// From the whole text of its shader, or `None` if anything in that
    /// isn't as expected.
    fn read(shader: &str) -> Option<Wetting> {
        let (tip, mask, text) = Tip::read(shader, "\nfn fs_main(", "let mask = clamp(")?;
        let text: Vec<&str> = text.collect();
        let [through, shut, flow, _, per_dab, per_pass, rate, colour, wetness, rest @ ..] = &text[..] else { return None };
        let known = mask.strip_suffix(", 0.0, 1.0);") == Some(&tip.mask)
            && [*through, *shut] == ["if (mask <= 0.0) { discard; }", "if (sel <= 0.0) { discard; }"]
            && [*per_dab, *per_pass] == ["let per_dab = 1.0 - pow(1.0 - deposit,", "1.0 / max(u.intrinsic.dabs_per_pass, 1.0));"]
            && *rate == "let rate = sel * flow * per_dab;"
            && rest == WETTED;
        let value = |line: &str, name: &str| named(line).filter(|(n, _)| n == name).map(|(_, value)| value);
        known.then_some(Wetting { flow: value(flow, "flow")?, colour: value(colour, "fg_color")?, wetness: value(wetness, "wetness")?, tip })
    }
}

/// What a wet brush's shader does with all that, which `wet_looks.wgsl` and
/// `quick_wet.wgsl` do.
const WETTED: [&str; 13] = [
    "let probe = wc_probe[in.dab_idx];",
    "let pickup = unpack4x8unorm(probe.x);",
    "let has_canvas = pickup.a > 0.05;",
    "let canvas_rgb = select(fg_color.rgb, pickup.rgb, has_canvas);",
    "let prior = unpack4x8unorm(probe.y).x;",
    "let laid = prior + (1.0 - prior) * rate;",
    "let load_rgb = mix(canvas_rgb, fg_color.rgb, laid);",
    "let load_alpha = mix(pickup.a, fg_color.a, laid);",
    "let fg_a = mask * sel * wetness * load_alpha;",
    "return FsOut(",
    "vec4<f32>(load_rgb * fg_a, fg_a),",
    "vec4<f32>(rate, 0.0, 0.0, rate),",
    ");",
];

/// Whether an expression has a name in it.
fn mentions(expression: &str, name: &str) -> bool {
    let of_name = |c: char| c.is_ascii_alphanumeric() || c == '_';
    expression.match_indices(name).any(|(i, _)| {
        // (`x.d` is a part of `x`, not `d`.)
        !expression[..i].ends_with(|c| of_name(c) || c == '.') && !expression[i + name.len()..].starts_with(of_name)
    })
}

/// Two expressions with a comma between them.
fn split(both: &str) -> Option<(&str, &str)> {
    let mut depth = 0;
    let at = both.char_indices().find(|(_, c)| {
        depth += match c {
            '(' | '<' => 1,
            ')' | '>' => -1,
            _ => 0,
        };
        depth == 0 && *c == ','
    })?.0;
    Some((&both[..at], both[at + 1..].trim_start()))
}

/// The value of an expression of numbers, or `None` if there's anything in
/// it but what Darkly writes round a number of a node's own.
fn constant(expression: &str) -> Option<f32> {
    let expression = expression.trim();
    if let Ok(number) = expression.trim_end_matches('u').parse() {
        return Some(number);
    }
    let call = |name: &str| expression.strip_prefix(name)?.strip_prefix('(')?.strip_suffix(')').filter(|inside| balanced(inside));
    if let Some(inside) = call("") {
        return constant(inside);
    }
    if let Some((a, b)) = call("max").and_then(split) {
        return Some(constant(a)?.max(constant(b)?));
    }
    if let Some((value, (least, most))) = call("clamp").and_then(split).and_then(|(value, ends)| Some((value, split(ends)?))) {
        return Some(constant(value)?.clamp(constant(least)?, constant(most)?));
    }
    if let Some(inside) = call("round").or(call("u32")) {
        return constant(inside).map(f32::round_ties_even);
    }
    let (a, b) = expression.split_once(") + (")?;
    Some(constant(a.strip_prefix('(')?)? + constant(b.strip_suffix(')')?)?)
}

/// Whether every bracket in some text is closed in it.
fn balanced(text: &str) -> bool {
    let mut depth = 0;
    text.chars().all(|c| {
        depth += i32::from(c == '(') - i32::from(c == ')');
        depth >= 0
    }) && depth == 0
}

/// How far out the edge of a tip that isn't round is each way, as Darkly's
/// `shape_r_theta` has it, but for what a dab has of its own: its seed, and
/// how far it's turned.
#[derive(Clone, Copy, Debug, PartialEq)]
pub enum Outline {
    /// In and out like a wave.
    Wave { frequency: f32 },
    /// Bumps, different for each seed.
    Bumps { frequency: u32, octaves: u32, persistence: f32 },
    /// Gielis's superformula.
    Formula { frequency: f32, powers: [f32; 3] },
}

impl Outline {
    /// How many seeds it's worked out for, and how many places round the
    /// edge.
    fn size(&self) -> [u32; 2] {
        match self {
            Outline::Bumps { frequency, octaves, .. } => [1024, frequency.max(&1) << (octaves - 1)],
            _ => [1, 4096],
        }
    }

    /// Whether `baked` can hold it: never farther out than twice as far as
    /// round, and not too many bumps.
    fn fits(&self) -> bool {
        let turns = self.size()[1];
        match self {
            Outline::Bumps { .. } => turns <= 512,
            _ => (0..turns).all(|i| self.at(i as f32 / turns as f32, 0) <= 1.0),
        }
    }

    /// How far out the edge is from round at each place for each seed, from
    /// -1 to 1, and at the next, in 16 bits each. Or for bumps, the cubic
    /// that it is from each to the next.
    pub fn baked(&self) -> Vec<u32> {
        let [seeds, turns] = self.size();
        let row = |seed: u32| {
            if let Outline::Bumps { .. } = self {
                return (0..turns).flat_map(|i| self.cubic(i, seed).map(f32::to_bits)).collect();
            }
            let far: Vec<f32> = (0..turns).map(|i| self.at(i as f32 / turns as f32, seed)).collect();
            let bits = |far: f32| (far.clamp(-1.0, 1.0) * 32767.0).round() as i16 as u16 as u32;
            (0..far.len()).map(|i| bits(far[i]) | bits(far[(i + 1) % far.len()]) << 16).collect::<Vec<_>>()
        };
        #[cfg(not(target_arch = "wasm32"))]
        {
            use rayon::prelude::*;
            (0..seeds).into_par_iter().flat_map_iter(row).collect()
        }
        #[cfg(target_arch = "wasm32")]
        (0..seeds).flat_map(row).collect()
    }

    /// Between two places where the finest of its bumps meet, all of them are
    /// cubics: what they come to there, from place `i`.
    fn cubic(&self, i: u32, seed: u32) -> [f32; 4] {
        let Outline::Bumps { frequency, octaves, persistence, .. } = *self else { return [0.0; 4] };
        let (mut sum, mut all, mut much) = ([0.0f64; 4], 0.0, 1.0);
        for octave in 0..octaves {
            let (steps, parts) = (frequency.max(1) << octave, 1 << (octaves - 1 - octave));
            let from = i / parts;
            let [a, b] = [(i % parts) as f64 / parts as f64, 1.0 / parts as f64];
            let ends = [hashed(from, seed), hashed((from + 1) % steps, seed)].map(f64::from);
            // (3 f^2 - 2 f^3, where f is a + b x.)
            let curve = [a * a * (3.0 - 2.0 * a), 6.0 * a * b * (1.0 - a), 3.0 * b * b * (1.0 - 2.0 * a), -2.0 * b * b * b];
            for (sum, part) in sum.iter_mut().zip(curve) {
                *sum += much * (ends[1] - ends[0]) * part;
            }
            sum[0] += much * ends[0];
            all += much;
            much *= persistence as f64;
        }
        let mut cubic = sum.map(|part| 2.0 * part / all);
        cubic[0] -= 1.0;
        cubic.map(|part| part as f32)
    }

    /// How far out it is so far round (from 0 to 1).
    fn at(&self, turn: f32, seed: u32) -> f32 {
        let angle = turn * std::f32::consts::TAU;
        match *self {
            Outline::Wave { frequency } => (frequency * angle).sin(),
            Outline::Bumps { frequency, octaves, persistence, .. } => {
                let (mut sum, mut all, mut much) = (0.0, 0.0, 1.0);
                for octave in 0..octaves {
                    let steps = frequency.max(1) << octave;
                    let x = turn * steps as f32;
                    let i = x.floor();
                    let f = x - i;
                    let s = f * f * (3.0 - 2.0 * f);
                    let i = i as u32 % steps;
                    sum += much * (hashed(i, seed) * (1.0 - s) + hashed((i + 1) % steps, seed) * s);
                    all += much;
                    much *= persistence;
                }
                if all > 0.0 { 2.0 * sum / all - 1.0 } else { 0.0 }
            }
            Outline::Formula { frequency, powers: [n1, n2, n3] } => {
                let quarter = frequency * angle * 0.25;
                let sum = quarter.cos().abs().powf(n2) + quarter.sin().abs().powf(n3);
                if sum > 0.0 { sum.powf(-1.0 / n1) - 1.0 } else { -1.0 }
            }
        }
    }
}

/// `shape_hash1d`.
fn hashed(x: u32, seed: u32) -> f32 {
    let mut h = x.wrapping_add(seed.wrapping_mul(2654435761));
    h ^= h >> 16;
    h = h.wrapping_mul(0x85eb_ca6b);
    h ^= h >> 13;
    h = h.wrapping_mul(0xc2b2_ae35);
    h ^= h >> 16;
    h as f32 / 4294967295.0
}
