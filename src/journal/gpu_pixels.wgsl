// A canvas's passes laid one over another on the GPU, as `render_canvas`
// does on the CPU: each pass's composite, coloured by its gradient if it has
// one (`gradient::colorize`), drawn over the passes before it
// (`compose::over`). Pixels are kept as RGBA8 packed in a `u32`, as the CPU
// keeps them, so every step rounds where the CPU's does.

struct LayerParams {
    // size.x, size.y, first pass, mode (0 none, 1 per stroke, 2 linear, 3 radial)
    a: vec4<u32>,
    // stop count, transformed, points to search, _
    b: vec4<u32>,
    // page origin, offset
    origin_offset: vec4<f32>,
    // ratio, cell, _
    ratio_cell: vec4<f32>,
    // the gradient's inverse transform: a, b, c, d, then e, f
    inv: vec4<f32>,
    inv2: vec4<f32>,
    // linear: from, to; radial: centre, radius
    g: vec4<f32>,
    // the points' grid: first cell, cells across and down
    grid: vec4<i32>,
};

@group(0) @binding(0) var<uniform> p: LayerParams;
@group(0) @binding(1) var src: texture_2d<f32>;
@group(0) @binding(2) var<storage, read_write> acc: array<u32>;
// Two per stop: (position, _, _, _), then its colour.
@group(0) @binding(3) var<storage, read> stops: array<vec4<f32>>;
// The first point of each cell, and one past the last cell's.
@group(0) @binding(4) var<storage, read> cell_start: array<u32>;
// Two per point: (x, y, t, _), then (its stroke's shift, _).
@group(0) @binding(5) var<storage, read> points: array<vec4<f32>>;

fn bytes(v: u32) -> vec4<f32> {
    return vec4<f32>(f32(v & 0xffu), f32((v >> 8u) & 0xffu), f32((v >> 16u) & 0xffu), f32(v >> 24u));
}

// Rust's `round`: halves away from zero.
fn round_away(x: f32) -> f32 {
    return sign(x) * floor(abs(x) + 0.5);
}

// Rust's float-to-`u8` cast after rounding: saturating.
fn to_byte(x: f32) -> u32 {
    return u32(clamp(round_away(x), 0.0, 255.0));
}

fn pack(c: vec4<u32>) -> u32 {
    return c.x | (c.y << 8u) | (c.z << 16u) | (c.w << 24u);
}

fn is_finite(x: f32) -> bool {
    return (bitcast<u32>(x) & 0x7f800000u) != 0x7f800000u;
}

// `Gradient::at`.
fn gradient_at(t_in: f32) -> vec4<f32> {
    var t = 0.0;
    if (is_finite(t_in)) {
        t = clamp(t_in, 0.0, 1.0);
    }
    let n = p.b.x;
    var next = n - 1u;
    for (var i = 0u; i < n; i += 1u) {
        if (stops[2u * i].x >= t) {
            next = i;
            break;
        }
    }
    if (next == 0u) {
        return stops[1u];
    }
    let a = stops[2u * (next - 1u)].x;
    let ca = stops[2u * (next - 1u) + 1u];
    let b = stops[2u * next].x;
    let cb = stops[2u * next + 1u];
    var k = 1.0;
    if (b > a) {
        k = (t - a) / (b - a);
    }
    return ca + (cb - ca) * k;
}

fn to_linear(c: f32) -> f32 {
    if (c <= 0.04045) {
        return c / 12.92;
    }
    return pow((c + 0.055) / 1.055, 2.4);
}

fn from_linear(c_in: f32) -> f32 {
    let c = clamp(c_in, 0.0, 1.0);
    if (c <= 0.0031308) {
        return c * 12.92;
    }
    return 1.055 * pow(c, 1.0 / 2.4) - 0.055;
}

fn cbrt(x: f32) -> f32 {
    return sign(x) * pow(abs(x), 1.0 / 3.0);
}

// `color_jitter::shifted`, through OKLab.
fn shifted(rgba: vec4<f32>, shift: vec3<f32>) -> vec4<f32> {
    if (all(shift == vec3<f32>(0.0))) {
        return rgba;
    }
    let r = to_linear(rgba.x);
    let g = to_linear(rgba.y);
    let b = to_linear(rgba.z);
    let l0 = cbrt(0.41222147 * r + 0.53633255 * g + 0.05144599 * b);
    let m0 = cbrt(0.2119035 * r + 0.6806995 * g + 0.10739696 * b);
    let s0 = cbrt(0.08830246 * r + 0.28171885 * g + 0.6299787 * b);
    let l = 0.21045426 * l0 + 0.7936178 * m0 - 0.004072047 * s0;
    let a = 1.9779985 * l0 - 2.4285922 * m0 + 0.4505937 * s0;
    let bb = 0.025904037 * l0 + 0.78277177 * m0 - 0.80867577 * s0;
    let L = l + shift.x;
    let A = a + shift.y * l;
    let B = bb + shift.z * l;
    let l1 = L + 0.39633778 * A + 0.21580376 * B;
    let m1 = L - 0.105561346 * A - 0.06385417 * B;
    let s1 = L - 0.08948418 * A - 1.2914855 * B;
    let l_ = l1 * l1 * l1;
    let m_ = m1 * m1 * m1;
    let s_ = s1 * s1 * s1;
    return vec4<f32>(
        from_linear(4.0767417 * l_ - 3.3077116 * m_ + 0.23096994 * s_),
        from_linear(-1.268438 * l_ + 2.6097574 * m_ - 0.34131938 * s_),
        from_linear(-0.0041960863 * l_ - 0.7034186 * m_ + 1.7076147 * s_),
        rgba.w,
    );
}

// `Along::near`: the nearest point's t and shift, searching rings of cells
// outwards until nothing in the next could be nearer.
fn near(q: vec2<f32>) -> vec4<f32> {
    let cell = p.ratio_cell.z;
    let c = vec2<i32>(floor(q / cell));
    var best_d = 0.0;
    var best = vec4<f32>(0.0);
    var found = false;
    for (var ring = 0; ring < 6; ring += 1) {
        if (found && best_d < (f32(ring) - 1.0) * cell) {
            break;
        }
        for (var dx = -ring; dx <= ring; dx += 1) {
            for (var dy = -ring; dy <= ring; dy += 1) {
                if (abs(dx) != ring && abs(dy) != ring) {
                    continue;
                }
                let g = c + vec2<i32>(dx, dy) - p.grid.xy;
                if (any(g < vec2<i32>(0)) || any(g >= p.grid.zw)) {
                    continue;
                }
                let k = u32(g.y * p.grid.z + g.x);
                for (var i = cell_start[k]; i < cell_start[k + 1u]; i += 1u) {
                    let pt = points[2u * i];
                    let d = distance(pt.xy, q);
                    if (!found || d < best_d) {
                        found = true;
                        best_d = d;
                        best = vec4<f32>(pt.z, points[2u * i + 1u].xyz);
                    }
                }
            }
        }
    }
    return best;
}

// `gradient::colorize` for one pixel that has ink.
fn colorize(px: vec4<f32>, x: u32, y: u32) -> vec4<u32> {
    let centre = vec2<f32>(f32(x) + 0.5, f32(y) + 0.5);
    var t = 0.0;
    var shift = vec3<f32>(0.0);
    if (p.b.z != 0u) {
        let n = near(centre);
        t = n.x;
        shift = n.yzw;
    }
    let mode = p.a.w;
    if (mode >= 2u) {
        var q = p.origin_offset.xy + vec2<f32>(
            (centre.x + p.origin_offset.z) / p.ratio_cell.x,
            (centre.y + p.origin_offset.w) / p.ratio_cell.y,
        );
        if (p.b.y != 0u) {
            q = vec2<f32>(
                p.inv.x * q.x + p.inv.z * q.y + p.inv2.x,
                p.inv.y * q.x + p.inv.w * q.y + p.inv2.y,
            );
        }
        if (mode == 2u) {
            let d = p.g.zw - p.g.xy;
            let r = q - p.g.xy;
            t = (r.x * d.x + r.y * d.y) / max(d.x * d.x + d.y * d.y, 1e-12);
        } else {
            t = distance(q, p.g.xy) / max(p.g.z, 1e-6);
        }
    }
    let colour = shifted(gradient_at(t), shift);
    return vec4<u32>(
        to_byte(px.x * colour.x),
        to_byte(px.y * colour.y),
        to_byte(px.z * colour.z),
        to_byte(px.w * colour.w),
    );
}

// `compose::over`, in straight alpha.
fn over(top: vec4<u32>, bottom: vec4<u32>) -> vec4<u32> {
    let t = vec4<f32>(top) / 255.0;
    let b = vec4<f32>(bottom) / 255.0;
    let a = t.w + b.w * (1.0 - t.w);
    if (a <= 0.0) {
        return vec4<u32>(0u);
    }
    let c = ((t.xyz * t.w + b.xyz * b.w * (1.0 - t.w)) / a) * 255.0;
    return vec4<u32>(to_byte(c.x), to_byte(c.y), to_byte(c.z), to_byte(a * 255.0));
}

@compute @workgroup_size(16, 16)
fn layer_main(@builtin(global_invocation_id) gid: vec3<u32>) {
    if (gid.x >= p.a.x || gid.y >= p.a.y) {
        return;
    }
    let texel = textureLoad(src, vec2<i32>(gid.xy), 0);
    var top = vec4<u32>(
        to_byte(texel.x * 255.0),
        to_byte(texel.y * 255.0),
        to_byte(texel.z * 255.0),
        to_byte(texel.w * 255.0),
    );
    if (p.a.w != 0u && top.w != 0u) {
        top = colorize(vec4<f32>(top), gid.x, gid.y);
    }
    let i = gid.y * p.a.x + gid.x;
    if (p.a.z != 0u) {
        acc[i] = pack(top);
    } else {
        acc[i] = pack(over(top, vec4<u32>(bytes(acc[i]))));
    }
}

// An image worked out on the CPU (a fill's pixels) laid over the passes
// before it, `compose::draw` with `compose::over`: its size, and where its
// top-left pixel falls on the render.
struct PlaceParams {
    // render size.x, size.y, image size.x, size.y
    a: vec4<u32>,
    // image corner x, y (as i32), _, _
    b: vec4<u32>,
};

@group(0) @binding(6) var<uniform> pp: PlaceParams;
@group(0) @binding(7) var<storage, read> placed: array<u32>;

@compute @workgroup_size(16, 16)
fn place_main(@builtin(global_invocation_id) gid: vec3<u32>) {
    if (gid.x >= pp.a.z || gid.y >= pp.a.w) {
        return;
    }
    let x = i32(gid.x) + bitcast<i32>(pp.b.x);
    let y = i32(gid.y) + bitcast<i32>(pp.b.y);
    if (x < 0 || y < 0 || x >= i32(pp.a.x) || y >= i32(pp.a.y)) {
        return;
    }
    let top = vec4<u32>(bytes(placed[gid.y * pp.a.z + gid.x]));
    let i = u32(y) * pp.a.x + u32(x);
    acc[i] = pack(over(top, vec4<u32>(bytes(acc[i]))));
}
