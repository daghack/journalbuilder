// `water::blur` and `water::run_down`: a grid of four numbers a pixel blurred
// down its columns, or carried downhill. After `halves.wgsl`.

struct Grid {
    size: vec2<u32>,
    // How far the box reaches either way.
    r: u32,
    // 1 to write it turned, rows as columns: then the same goes across.
    turned: u32,
    // How much `down_main` keeps from the pixel above.
    keep: f32,
};

@group(0) @binding(0) var<uniform> grid: Grid;
@group(0) @binding(1) var<storage, read> before: array<vec2<u32>>;
@group(0) @binding(2) var<storage, read_write> after: array<vec2<u32>>;

fn cell(x: u32, y: i32) -> vec4<f32> {
    return halves(before[u32(clamp(y, 0, i32(grid.size.y) - 1)) * grid.size.x + x]);
}

fn put(x: u32, y: u32, v: vec4<f32>) {
    after[select(y * grid.size.x + x, x * grid.size.y + y, grid.turned == 1u)] = in_halves(v);
}

// A box down each column, a stretch at a time: its first pixel's is added
// up, the rest go by what comes in and what drops out.
const STRETCH: u32 = 32u;

@compute @workgroup_size(32, 2)
fn box_main(@builtin(global_invocation_id) g: vec3<u32>) {
    let x = g.x;
    let first = g.y * STRETCH;
    if (x >= grid.size.x || first >= grid.size.y) {
        return;
    }
    let r = i32(grid.r);
    let share = 1.0 / f32(2 * r + 1);
    var sum = vec4<f32>(0.0);
    for (var k = -r; k <= r; k += 1) {
        sum += cell(x, i32(first) + k);
    }
    let end = min(first + STRETCH, grid.size.y);
    for (var y = first; y < end; y += 1u) {
        put(x, y, sum * share);
        sum += cell(x, i32(y) + r + 1) - cell(x, i32(y) - r);
    }
}

// Each pixel what's above it, fading.
@compute @workgroup_size(32)
fn down_main(@builtin(global_invocation_id) g: vec3<u32>) {
    if (g.x >= grid.size.x) {
        return;
    }
    var held = vec4<f32>(0.0);
    for (var y = 0u; y < grid.size.y; y += 1u) {
        let i = y * grid.size.x + g.x;
        held = held * grid.keep + halves(before[i]) * (1.0 - grid.keep);
        after[i] = in_halves(held);
    }
}
