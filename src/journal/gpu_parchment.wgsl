// A page on parchment, on the GPU: the sheet (`parchment::paint`), its ink
// soaked in (`parchment::soak`) and laid on it (`compose::ink_on_paper`).
// The same texture as `parchment.rs`, from the same noise tables, in f32
// rather than f64: it looks the same, and its bytes differ by a step here
// and there. Keep the two in step.

struct Params {
    // the sheet's corner on the page's pixel grid, and its size
    sheet: vec4<i32>,
    // the ink's corner, and its size
    ink: vec4<i32>,
    // pixels per unit, the sheet's corners in units
    scale_min: vec4<f32>,
    max_: vec4<f32>,
    // the specks' grid: first cell, cells across and down
    specks: vec4<i32>,
};

@group(0) @binding(0) var<uniform> p: Params;
// Six permutation tables of 256, one per noise layer.
@group(0) @binding(1) var<storage, read> perm: array<u32>;
// Per cell of `CELL` units: the speck's centre, radius and darkness, or a
// negative radius for none.
@group(0) @binding(2) var<storage, read> speck_cells: array<vec4<f32>>;
@group(0) @binding(3) var<storage, read> ink: array<u32>;
@group(0) @binding(4) var<storage, read_write> out: array<u32>;

const MOTTLE: u32 = 0u;
const CLOUD: u32 = 1u;
const GRAIN: u32 = 2u;
const FIBRE: u32 = 3u;
const EDGE: u32 = 4u;
const INK: u32 = 5u;
const SPECK_CELL: f32 = 14.0;
const INK_SOAK: f32 = 0.12;
const SOAK: f32 = 0.35;
const CLEAN_PAPER: f32 = 0.9;

// The noise crate's `floor_to_isize`: truncation, less one at and below 0.
fn corner(x: f32) -> i32 {
    let t = i32(trunc(x));
    return select(t, t - 1, x <= 0.0);
}

fn grad(layer: u32, cx: i32, cy: i32, d: vec2<f32>) -> f32 {
    let base = layer * 256u;
    let h = perm[base + (perm[base + u32(cx & 0xff)] ^ u32(cy & 0xff))] & 3u;
    switch h {
        case 0u: { return d.x + d.y; }
        case 1u: { return -d.x + d.y; }
        case 2u: { return d.x - d.y; }
        default: { return -d.x - d.y; }
    }
}

fn quintic(x_in: f32) -> f32 {
    let x = clamp(x_in, 0.0, 1.0);
    return x * x * x * (x * (x * 6.0 - 15.0) + 10.0);
}

fn lerp(a: f32, b: f32, t: f32) -> f32 {
    return b * t + a * (1.0 - t);
}

// The noise crate's 2D Perlin.
fn perlin(layer: u32, q: vec2<f32>) -> f32 {
    let cx = corner(q.x);
    let cy = corner(q.y);
    let d = q - vec2<f32>(f32(cx), f32(cy));
    let g00 = grad(layer, cx, cy, d);
    let g10 = grad(layer, cx + 1, cy, d - vec2<f32>(1.0, 0.0));
    let g01 = grad(layer, cx, cy + 1, d - vec2<f32>(0.0, 1.0));
    let g11 = grad(layer, cx + 1, cy + 1, d - vec2<f32>(1.0, 1.0));
    let r = lerp(lerp(g00, g01, quintic(d.y)), lerp(g10, g11, quintic(d.y)), quintic(d.x)) * (2.0 / sqrt(2.0));
    return clamp(r, -1.0, 1.0);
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

fn scale() -> f32 {
    return p.scale_min.x;
}

fn fine(period: f32) -> f32 {
    return max(period, 2.5 / scale());
}

fn smoothstep_(e0: f32, e1: f32, x: f32) -> f32 {
    let t = clamp((x - e0) / (e1 - e0), 0.0, 1.0);
    return t * t * (3.0 - 2.0 * t);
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
    let fade = min(2.0 * scale(), 1.0);
    return 1.0 + fade * (0.03 * grain + 0.022 * max(fibre, -0.15));
}

fn thinning(q: vec2<f32>) -> f32 {
    let broad = fbm(INK, vec2<f32>(q.x + 311.0, q.y - 97.0), 160.0, 2u);
    let blotch = fbm(INK, q, 40.0, 3u);
    let period = fine(3.0);
    let grain = min(2.0 * scale(), 1.0) * perlin(INK, vec2<f32>(q.x / period + 53.0, q.y / period - 29.0)) * 1.4;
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
            let s = speck_cells[u32(g.y * p.specks.z + g.x)];
            if (s.z < 0.0) {
                continue;
            }
            let d = distance(q, s.xy);
            darkest = max(darkest, s.w * smoothstep_(s.z + 0.5, s.z - 0.3, d));
        }
    }
    return darkest;
}

fn edge(q: vec2<f32>) -> vec2<f32> {
    let mn = p.scale_min.yz;
    let mx = p.max_.xy;
    let short = min(mx.x - mn.x, mx.y - mn.y);
    let width = clamp(0.07 * short, 25.0, 180.0);
    let d = min(min(q.x - mn.x, q.y - mn.y), min(mx.x - q.x, mx.y - q.y));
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

fn round_away(x: f32) -> f32 {
    return sign(x) * floor(abs(x) + 0.5);
}

fn to_byte(x: f32) -> u32 {
    return u32(clamp(round_away(x), 0.0, 255.0));
}

@compute @workgroup_size(16, 16)
fn sheet_main(@builtin(global_invocation_id) gid: vec3<u32>) {
    let size = vec2<u32>(p.sheet.zw);
    if (gid.x >= size.x || gid.y >= size.y) {
        return;
    }
    let px = p.sheet.xy + vec2<i32>(gid.xy);
    let q = (vec2<f32>(px) + 0.5) / scale();
    let paper_c = parchment(q);
    let paper = vec3<u32>(to_byte(clamp(paper_c.x, 0.0, 1.0) * 255.0), to_byte(clamp(paper_c.y, 0.0, 1.0) * 255.0), to_byte(clamp(paper_c.z, 0.0, 1.0) * 255.0));
    var result = paper;
    let ip = px - p.ink.xy;
    if (all(ip >= vec2<i32>(0)) && all(ip < p.ink.zw)) {
        let v = ink[u32(ip.y * p.ink.z + ip.x)];
        var a_byte = v >> 24u;
        if (a_byte != 0u) {
            a_byte = to_byte(f32(a_byte) * (1.0 - INK_SOAK * thinning(q)));
        }
        let a = f32(a_byte) / 255.0;
        if (a > 0.0) {
            let pc = vec3<f32>(paper) / 255.0;
            let tone = min((0.2126 * pc.x + 0.7152 * pc.y + 0.0722 * pc.z) / CLEAN_PAPER, 1.0);
            let soak = 1.0 - SOAK + SOAK * tone;
            let ic = vec3<f32>(f32(v & 0xffu), f32((v >> 8u) & 0xffu), f32((v >> 16u) & 0xffu)) / 255.0;
            let c = (ic * soak * a + pc * (1.0 - a)) * 255.0;
            result = vec3<u32>(to_byte(c.x), to_byte(c.y), to_byte(c.z));
        }
    }
    out[gid.y * size.x + gid.x] = result.x | (result.y << 8u) | (result.z << 16u) | (255u << 24u);
}
