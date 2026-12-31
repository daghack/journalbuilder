// A sheet of paper on the GPU: its texture (`parchment::paint`), and ink
// soaked into it (`parchment::soak`) and laid on it (`compose::ink_on_paper`).
// The same textures as `parchment.rs`, from the same noise tables, in f32
// rather than f64: they look the same, and their bytes differ by a step here
// and there. Keep the two in step. After `noise.wgsl`.

struct Params {
    // the sheet's corner on the page's pixel grid, and its size
    sheet: vec4<i32>,
    // the ink's corner, and its size
    ink: vec4<i32>,
    // the sheet's corners in units
    low: vec2<f32>,
    high: vec2<f32>,
    // the grids of its marks: first cell, cells across and down
    specks: vec4<i32>,
    long_creases: vec4<i32>,
    short_creases: vec4<i32>,
    // pixels per unit
    scale: f32,
    // 0 for parchment, 1 for cream, 2 for a photocopy
    paper: u32,
};

@group(0) @binding(0) var<uniform> p: Params;
// Six permutation tables of 256, one per noise layer.
@group(0) @binding(1) var<storage, read> perm: array<u32>;
// Each grid's marks, cell by cell. A cell's speck: its centre, radius and
// darkness, or a negative radius for none. Its creases, two each: the middle
// and which way it runs; half its length and how dark it is.
@group(0) @binding(2) var<storage, read> marks: array<vec4<f32>>;

const MOTTLE: u32 = 0u;
const CLOUD: u32 = 1u;
const GRAIN: u32 = 2u;
const FIBRE: u32 = 3u;
const EDGE: u32 = 4u;
const INK: u32 = 5u;
const SPECK_CELL: f32 = 14.0;
const LONG_CELL: f32 = 300.0;
const LONG_PER_CELL: u32 = 5u;
const SHORT_CELL: f32 = 110.0;
const SHORT_PER_CELL: u32 = 3u;
const BENT: f32 = 9.0;
const INK_SOAK: f32 = 0.12;
const SOAK: f32 = 0.35;
const CLEAN_PAPER: f32 = 0.9;

fn permuted(table: u32, i: u32) -> u32 {
    return perm[table * 256u + i];
}

fn fbm(layer: u32, q: vec2<f32>, period: f32, octaves: u32) -> f32 {
    var sum = 0.0;
    var amplitude = 1.0;
    var frequency = 1.0 / period;
    var total = 0.0;
    for (var octave = 0u; octave < octaves; octave += 1u) {
        let shift = 17.3 * f32(octave);
        sum += amplitude * perlin(layer, vec2<f32>(q.x * frequency + shift, q.y * frequency - shift));
        total += amplitude;
        amplitude *= 0.5;
        frequency *= 2.0;
    }
    return sum / total * 1.4;
}

fn fine(period: f32) -> f32 {
    return max(period, 2.5 / p.scale);
}

fn mix_(a: vec3<f32>, b: vec3<f32>, t: f32) -> vec3<f32> {
    let k = clamp(t, 0.0, 1.0);
    return a + (b - a) * k;
}

fn rgb(hex: u32) -> vec3<f32> {
    return vec3<f32>(f32(hex >> 16u), f32((hex >> 8u) & 0xffu), f32(hex & 0xffu)) / 255.0;
}

fn tooth(q: vec2<f32>) -> f32 {
    let grain_period = fine(2.2);
    let grain = perlin(GRAIN, q / grain_period);
    let angle = 0.6 + 0.5 * perlin(FIBRE, q / 900.0);
    let c = cos(angle);
    let s = sin(angle);
    let along = q.x * c + q.y * s;
    let across = -q.x * s + q.y * c;
    let fibre = perlin(FIBRE, vec2<f32>(along / fine(28.0) + 40.0, across / fine(1.4)));
    let fade = min(2.0 * p.scale, 1.0);
    return 1.0 + fade * (0.03 * grain + 0.022 * max(fibre, -0.15));
}

fn thinning(q: vec2<f32>) -> f32 {
    let broad = fbm(INK, vec2<f32>(q.x + 311.0, q.y - 97.0), 160.0, 2u);
    let blotch = fbm(INK, q, 40.0, 3u);
    let period = fine(3.0);
    let grain = min(2.0 * p.scale, 1.0) * perlin(INK, vec2<f32>(q.x / period + 53.0, q.y / period - 29.0)) * 1.4;
    return clamp(0.5 + 0.5 * (0.3 * broad + 0.45 * blotch + 0.25 * grain), 0.0, 1.0);
}

fn specks(q: vec2<f32>) -> f32 {
    let c = vec2<i32>(floor(q / SPECK_CELL));
    var darkest = 0.0;
    for (var dx = -1; dx <= 1; dx += 1) {
        for (var dy = -1; dy <= 1; dy += 1) {
            let g = c + vec2<i32>(dx, dy) - p.specks.xy;
            if (any(g < vec2<i32>(0)) || any(g >= p.specks.zw)) {
                continue;
            }
            let s = marks[u32(g.y * p.specks.z + g.x)];
            if (s.z < 0.0) {
                continue;
            }
            let d = distance(q, s.xy);
            darkest = max(darkest, s.w * smoothstep_(s.z + 0.5, s.z - 0.3, d));
        }
    }
    return darkest;
}

// How far in from the sheet's roughened edge, and how wide its border is.
fn edge(q: vec2<f32>) -> vec2<f32> {
    let short = min(p.high.x - p.low.x, p.high.y - p.low.y);
    let width = clamp(0.07 * short, 25.0, 180.0);
    let d = min(min(q.x - p.low.x, q.y - p.low.y), min(p.high.x - q.x, p.high.y - q.y));
    return vec2<f32>(d + width * 0.5 * fbm(EDGE, q, width * 1.4, 5u), width);
}

fn parchment(q: vec2<f32>) -> vec3<f32> {
    let cream = rgb(0xEFE4C8u);
    let light = rgb(0xF8F2E2u);
    let tan = rgb(0xDCC293u);
    let mottle = fbm(MOTTLE, q, 420.0, 5u);
    let cloud = fbm(CLOUD, q, 110.0, 5u);
    var c = mix_(cream, tan, 0.5 * smoothstep_(-0.2, 0.9, mottle) + 0.3 * smoothstep_(0.25, 1.0, cloud));
    c = mix_(c, light, 0.55 * smoothstep_(0.0, -0.8, mottle));
    c = c * tooth(q);
    let e = edge(q);
    let into = e.x;
    let width = e.y;
    let browned = smoothstep_(width * 1.6, 0.0, into);
    c = mix_(c, rgb(0xC8A06Au), 0.55 * browned * browned);
    c = mix_(c, rgb(0x9C6C3Cu), 0.45 * smoothstep_(width * 0.3, -width * 0.1, into));
    return mix_(c, rgb(0x5A3A1Eu), specks(q));
}

fn cream(q: vec2<f32>) -> vec3<f32> {
    let cream = rgb(0xE2D8BFu);
    let grey = rgb(0xC9BC9Eu);
    let light = rgb(0xEDE6D3u);
    let mottle = fbm(MOTTLE, q, 380.0, 5u);
    let cloud = fbm(CLOUD, q, 90.0, 5u);
    var c = mix_(cream, grey, 0.45 * smoothstep_(-0.1, 0.9, mottle) + 0.25 * smoothstep_(0.3, 1.0, cloud));
    c = mix_(c, light, 0.4 * smoothstep_(0.0, -0.8, mottle));
    c = c * tooth(q);
    let e = edge(q);
    c = mix_(c, rgb(0xB9AA88u), 0.35 * smoothstep_(e.y * 0.6, -e.y * 0.1, e.x));
    return mix_(c, rgb(0x4A3E30u), specks(q));
}

// How dark a photocopy's creases are, of those in `grid`, whose marks start at
// `start`: `per_cell` to a cell `cell` units across, `width` units wide.
fn creases(q: vec2<f32>, grid: vec4<i32>, start: i32, cell: f32, per_cell: u32, width: f32) -> f32 {
    let wide = max(width, 1.1 / p.scale);
    let c = vec2<i32>(floor(q / cell));
    var darkest = 0.0;
    for (var dx = -1; dx <= 1; dx += 1) {
        for (var dy = -1; dy <= 1; dy += 1) {
            let g = c + vec2<i32>(dx, dy) - grid.xy;
            if (any(g < vec2<i32>(0)) || any(g >= grid.zw)) {
                continue;
            }
            let first = u32(start) + u32(g.y * grid.z + g.x) * per_cell * 2u;
            for (var k = 0u; k < per_cell; k += 1u) {
                let runs = marks[first + k * 2u];
                let is = marks[first + k * 2u + 1u];
                let r = q - runs.xy;
                let along = clamp(dot(r, runs.zw), -is.x, is.x);
                let d = distance(r, along * runs.zw);
                let ends = smoothstep_(is.x, is.x * 0.6, abs(along));
                darkest = max(darkest, is.y * ends * smoothstep_(wide, 0.0, d));
            }
        }
    }
    return darkest * width / wide;
}

fn photocopy(q: vec2<f32>) -> vec3<f32> {
    let white = rgb(0xF3F2EFu);
    let grey = rgb(0xAFADAAu);
    let cloud = fbm(MOTTLE, q, 330.0, 5u);
    var c = mix_(white, grey, 0.6 * smoothstep_(0.1, 1.0, cloud) + 0.14 * smoothstep_(-0.4, 0.6, fbm(CLOUD, q, 70.0, 4u)));
    let bent = q + BENT * vec2<f32>(fbm(FIBRE, q, 90.0, 2u), fbm(FIBRE, vec2<f32>(q.x + 211.0, q.y - 73.0), 90.0, 2u));
    let long_start = p.specks.z * p.specks.w;
    let short_start = long_start + p.long_creases.z * p.long_creases.w * i32(LONG_PER_CELL) * 2;
    let long = creases(bent, p.long_creases, long_start, LONG_CELL, LONG_PER_CELL, 1.1);
    let short = creases(bent, p.short_creases, short_start, SHORT_CELL, SHORT_PER_CELL, 0.8);
    c = mix_(c, rgb(0x7C7A78u), 0.7 * max(long, 0.7 * short));
    c = c * (1.0 + 0.6 * (tooth(q) - 1.0));
    // A grey shadow along its edges, where the lid didn't close.
    let width = edge(q).y;
    let into = min(min(q.x - p.low.x, q.y - p.low.y), min(p.high.x - q.x, p.high.y - q.y));
    c = mix_(c, rgb(0xA19F9Cu), 0.35 * smoothstep_(width * 0.3, 0.0, into) * (0.6 + 0.4 * fbm(EDGE, q, 120.0, 3u)));
    // Toner grit, in patches and toward its edges, and specks.
    let gritty = min(smoothstep_(0.2, 1.0, fbm(INK, vec2<f32>(q.x + 733.0, q.y - 211.0), 240.0, 3u)) + 0.7 * smoothstep_(width * 1.8, 0.0, into), 1.0);
    let period = fine(1.5);
    let n = 1.4 * perlin(GRAIN, vec2<f32>(q.x / period + 91.0, q.y / period - 37.0));
    let threshold = 1.15 - 0.45 * gritty;
    let fade = min(1.5 * p.scale, 1.0);
    c = mix_(c, rgb(0x2A2928u), fade * (0.2 + 0.5 * gritty) * smoothstep_(threshold, threshold + 0.1, n));
    return mix_(c, rgb(0x1C1B1Au), specks(q));
}

fn round_away(x: f32) -> f32 {
    return sign(x) * floor(abs(x) + 0.5);
}

fn to_byte(x: f32) -> u32 {
    return u32(clamp(round_away(x), 0.0, 255.0));
}

// Colour from 0 to 1 as bytes.
fn to_bytes(c: vec3<f32>) -> vec3<u32> {
    let v = clamp(c, vec3<f32>(0.0), vec3<f32>(1.0)) * 255.0;
    return vec3<u32>(to_byte(v.x), to_byte(v.y), to_byte(v.z));
}

// The bare sheet, where `q` is on it.
fn sheet_at(q: vec2<f32>) -> vec3<u32> {
    if (p.paper == 1u) {
        return to_bytes(cream(q));
    }
    if (p.paper == 2u) {
        return to_bytes(photocopy(q));
    }
    return to_bytes(parchment(q));
}

// Ink (straight, a byte a channel) soaked in and laid on the sheet at `q`.
fn ink_laid(v: u32, paper: vec3<u32>, q: vec2<f32>) -> vec3<u32> {
    var a_byte = v >> 24u;
    if (a_byte != 0u) {
        a_byte = to_byte(f32(a_byte) * (1.0 - INK_SOAK * thinning(q)));
    }
    let a = f32(a_byte) / 255.0;
    if (a <= 0.0) {
        return paper;
    }
    let pc = vec3<f32>(paper) / 255.0;
    let tone = min((0.2126 * pc.x + 0.7152 * pc.y + 0.0722 * pc.z) / CLEAN_PAPER, 1.0);
    let soak = 1.0 - SOAK + SOAK * tone;
    let ic = vec3<f32>(f32(v & 0xffu), f32((v >> 8u) & 0xffu), f32((v >> 16u) & 0xffu)) / 255.0;
    return to_bytes(ic * soak * a + pc * (1.0 - a));
}
