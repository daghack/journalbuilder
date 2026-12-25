// A pass of strokes drawn in white, coloured by its gradient
// (`gradient::colorize`) and laid over the passes before it
// (`compose::over`), for a pixel at a time. Pixels are RGBA8 packed in a
// `u32`, as the CPU keeps them, so every step rounds where the CPU's does.
//
// What includes this declares `p`, the pass's `LayerParams`, and what its
// gradient is read from (`Colouring`): `stop(i)`, two per stop: (position,
// _, _, _), then its colour; `cell(i)`, `PackedAlong::cells`; and
// `point(i)`, two per point: (x, y, _, _), then the colour of what it's
// nearest, or for a gradient across the canvas, (its stroke's shift, _).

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
    // the points' cells: first row, rows, rings to search, _
    grid: vec4<i32>,
};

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
        if (stop(2u * i).x >= t) {
            next = i;
            break;
        }
    }
    if (next == 0u) {
        return stop(1u);
    }
    let a = stop(2u * (next - 1u)).x;
    let ca = stop(2u * (next - 1u) + 1u);
    let b = stop(2u * next).x;
    let cb = stop(2u * next + 1u);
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

// The points in a cell: the first, and one past the last (`PackedAlong`).
fn cell_points(at: vec2<i32>) -> vec2<u32> {
    let y = at.y - p.grid.x;
    if (y < 0 || y >= p.grid.y) {
        return vec2<u32>(0u);
    }
    let row = 3u * u32(y);
    let x = at.x - bitcast<i32>(cell(row));
    if (x < 0 || x >= i32(cell(row + 1u))) {
        return vec2<u32>(0u);
    }
    let k = cell(row + 2u) + u32(x);
    return vec2<u32>(cell(k), cell(k + 1u));
}

// How far a cell is from a point, at its nearest.
fn cell_distance(at: vec2<i32>, q: vec2<f32>) -> f32 {
    let across = p.ratio_cell.z;
    let corner = vec2<f32>(at) * across;
    return length(max(max(corner - q, q - corner - across), vec2<f32>(0.0)));
}

// `Along::near`: the nearest point's number, or -1 if there's none near,
// searching rings of cells outwards until nothing in the next could be
// nearer.
fn near(q: vec2<f32>) -> i32 {
    let across = p.ratio_cell.z;
    let c = vec2<i32>(floor(q / across));
    var best_d = 0.0;
    var best = -1;
    for (var ring = 0; ring < p.grid.z; ring += 1) {
        if (best >= 0 && best_d < (f32(ring) - 1.0) * across) {
            break;
        }
        for (var dx = -ring; dx <= ring; dx += 1) {
            for (var dy = -ring; dy <= ring; dy += 1) {
                if (abs(dx) != ring && abs(dy) != ring) {
                    // Past the ones inside the ring.
                    dy = ring - 1;
                    continue;
                }
                let at = c + vec2<i32>(dx, dy);
                if (best >= 0 && cell_distance(at, q) > best_d + 0.01) {
                    continue;
                }
                let here = cell_points(at);
                for (var i = here.x; i < here.y; i += 1u) {
                    let d = distance(point(2u * i).xy, q);
                    if (best < 0 || d < best_d) {
                        best_d = d;
                        best = i32(i);
                    }
                }
            }
        }
    }
    return best;
}

// How far through a gradient laid across the canvas somewhere in the render
// is.
fn across_canvas(centre: vec2<f32>) -> f32 {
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
    if (p.a.w == 2u) {
        let d = p.g.zw - p.g.xy;
        let r = q - p.g.xy;
        return (r.x * d.x + r.y * d.y) / max(d.x * d.x + d.y * d.y, 1e-12);
    }
    return distance(q, p.g.xy) / max(p.g.z, 1e-6);
}

// `gradient::colorize` for one pixel that has ink, whose nearest point is
// `nearest`, or -1 for none.
fn coloured_from(px: vec4<f32>, nearest: i32, centre: vec2<f32>) -> vec4<u32> {
    var held = vec4<f32>(0.0);
    if (nearest >= 0) {
        held = point(2u * u32(nearest) + 1u);
    }
    var colour = held;
    if (p.a.w >= 2u) {
        colour = shifted(gradient_at(across_canvas(centre)), held.xyz);
    } else if (nearest < 0) {
        colour = gradient_at(0.0);
    }
    return vec4<u32>(
        to_byte(px.x * colour.x),
        to_byte(px.y * colour.y),
        to_byte(px.z * colour.z),
        to_byte(px.w * colour.w),
    );
}

fn colorize(px: vec4<f32>, x: u32, y: u32) -> vec4<u32> {
    let centre = vec2<f32>(f32(x) + 0.5, f32(y) + 0.5);
    var nearest = -1;
    if (p.b.z != 0u) {
        nearest = near(centre);
    }
    return coloured_from(px, nearest, centre);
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
