// A page being worked on, a cell a pixel (`damage::Work`), and what effects
// work on it with. After `halves.wgsl`.
//
// Each effect's shader does what `damage.rs` or `water.rs` does on the CPU,
// from the same noise tables, in f32 rather than f64. Keep the two in step.

struct Area {
    // In pixels, and where its first falls on the page's pixel grid.
    size: vec2<u32>,
    corner: vec2<i32>,
    // Pixels per unit.
    scale: f32,
    // 1 with no paper, when what marks the paper is drawn into the ink.
    marks: u32,
};

@group(1) @binding(0) var<uniform> area: Area;
// Premultiplied.
@group(1) @binding(1) var<storage, read_write> inks: array<vec2<u32>>;
// The paper's colour, and the light on it.
@group(2) @binding(0) var<storage, read_write> papers: array<vec2<u32>>;
// How much of the paper is there.
@group(2) @binding(1) var<storage, read_write> lefts: array<f32>;

// Where the light comes from: the top left.
const LIGHT = vec2<f32>(-0.6, -0.8);

// Where a cell's middle is, in units.
fn point_of(g: vec2<u32>) -> vec2<f32> {
    return (vec2<f32>(vec2<i32>(g) + area.corner) + 0.5) / area.scale;
}

// The cell nearest a point, or the area's edge.
fn cell_near(q: vec2<f32>) -> u32 {
    let c = clamp(vec2<i32>(floor(q * area.scale)) - area.corner, vec2<i32>(0), vec2<i32>(area.size) - 1);
    return u32(c.y) * area.size.x + u32(c.x);
}

// `bottom` with `top` over it (premultiplied).
fn under(top: vec4<f32>, bottom: vec4<f32>) -> vec4<f32> {
    return top + bottom * (1.0 - clamp(top.a, 0.0, 1.0));
}

// Premultiplied ink turned toward `to` by `t`.
fn tint(ink: vec4<f32>, to: vec3<f32>, t: f32) -> vec4<f32> {
    return vec4<f32>(mix(ink.rgb, to * ink.a, t), ink.a);
}

fn as_ink(c: vec3<f32>, a: f32) -> vec4<f32> {
    return vec4<f32>(c * a, a);
}

// `c` some of the way, `t`, to being multiplied by `by`.
fn darker(c: vec3<f32>, by: vec3<f32>, t: f32) -> vec3<f32> {
    return c * mix(vec3<f32>(1.0), by, t);
}

// e to the minus x squared.
fn bell(x: f32) -> f32 {
    return exp(-x * x);
}

// (`tanh` itself is no number for a big x on some GPUs.)
fn level_off(x: f32) -> f32 {
    return tanh(clamp(x, -12.0, 12.0));
}
