// The noise crate's 2D Perlin, in f32 rather than f64.
//
// What includes this declares `permuted(table, i)`: number `i` (under 256) of
// one of its permutation tables, `PermutationTable::hash` of it.

// The noise crate's `floor_to_isize`: truncation, less one at and below 0.
fn corner(x: f32) -> i32 {
    let t = i32(trunc(x));
    return select(t, t - 1, x <= 0.0);
}

fn grad(table: u32, cx: i32, cy: i32, d: vec2<f32>) -> f32 {
    let h = permuted(table, permuted(table, u32(cx & 0xff)) ^ u32(cy & 0xff)) & 3u;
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
fn perlin(table: u32, q: vec2<f32>) -> f32 {
    let cx = corner(q.x);
    let cy = corner(q.y);
    let d = q - vec2<f32>(f32(cx), f32(cy));
    let g00 = grad(table, cx, cy, d);
    let g10 = grad(table, cx + 1, cy, d - vec2<f32>(1.0, 0.0));
    let g01 = grad(table, cx, cy + 1, d - vec2<f32>(0.0, 1.0));
    let g11 = grad(table, cx + 1, cy + 1, d - vec2<f32>(1.0, 1.0));
    let r = lerp(lerp(g00, g01, quintic(d.y)), lerp(g10, g11, quintic(d.y)), quintic(d.x)) * (2.0 / sqrt(2.0));
    return clamp(r, -1.0, 1.0);
}

fn smoothstep_(e0: f32, e1: f32, x: f32) -> f32 {
    let t = clamp((x - e0) / (e1 - e0), 0.0, 1.0);
    return t * t * (3.0 - 2.0 * t);
}

