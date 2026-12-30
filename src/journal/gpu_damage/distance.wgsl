// How far each pixel is from the nearest on the other side of an outline,
// exactly, as `damage::Work::signed` has it: in units, less half a pixel,
// above 0 inside and below it outside.
//
// First each column's own distances, scanned down and back up. Then, along
// each row, the least of its columns' (Meijster's lower envelope, in whole
// numbers). A pixel's nearest on the other side is never past the ends of the
// stretch of its own side it's in, so each stretch is done by itself.

struct Grid {
    size: vec2<u32>,
    // Words to a row of `field`, a bit a pixel; or 0, when it's a number a
    // pixel, inside where that times `way` is over `over`.
    stride: u32,
    scale: f32,
    way: f32,
    over: f32,
};

@group(0) @binding(0) var<uniform> grid: Grid;
@group(0) @binding(1) var<storage, read> field: array<u32>;
// How far up or down the other side is, and in the top bit which side it's on.
@group(0) @binding(2) var<storage, read_write> columns: array<u32>;
// A row's envelope so far: whose column each piece of it is, and where it
// starts.
@group(0) @binding(3) var<storage, read_write> pieces: array<u32>;
@group(0) @binding(4) var<storage, read_write> signed: array<f32>;

fn is_inside(x: u32, y: u32) -> u32 {
    if (grid.stride > 0u) {
        return (field[y * grid.stride + (x >> 5u)] >> (x & 31u)) & 1u;
    }
    return select(0u, 1u, bitcast<f32>(field[y * grid.size.x + x]) * grid.way > grid.over);
}

@compute @workgroup_size(32)
fn columns_main(@builtin(global_invocation_id) g: vec3<u32>) {
    let x = g.x;
    let h = grid.size.y;
    if (x >= grid.size.x) {
        return;
    }
    let none = grid.size.x + h;
    var far = none;
    var was = is_inside(x, 0u);
    columns[x] = far;
    for (var y = 1u; y < h; y += 1u) {
        let now = is_inside(x, y);
        far = select(min(far + 1u, none), 1u, now != was);
        was = now;
        columns[y * grid.size.x + x] = far;
    }
    far = none;
    for (var up = 0u; up < h; up += 1u) {
        let y = h - 1u - up;
        let now = is_inside(x, y);
        if (up > 0u) {
            far = select(min(far + 1u, none), 1u, now != was);
        }
        was = now;
        let i = y * grid.size.x + x;
        columns[i] = min(columns[i], far) | (now << 31u);
    }
}

@compute @workgroup_size(32)
fn rows_main(@builtin(global_invocation_id) g: vec3<u32>) {
    let y = g.x;
    let w = i32(grid.size.x);
    if (y >= grid.size.y) {
        return;
    }
    let row = y * grid.size.x;
    let stack = y * (grid.size.x + 1u);
    let none = i32(grid.size.x + grid.size.y);
    var first = 0;
    while (first < w) {
        let side = columns[row + u32(first)] >> 31u;
        // The piece the envelope ends with: its column, how far up or down it
        // starts from (squared), and where it's the nearest from.
        var column = 0;
        var off = 0;
        var start = 0;
        var held = 0u;
        if (first > 0) {
            column = first - 1;
            start = first;
            held = 1u;
        }
        var x = first;
        while (x < w) {
            let cell = columns[row + u32(x)];
            let past = (cell >> 31u) != side;
            let far = select(i32(cell & 0x7fffffffu), 0, past);
            let square = far * far;
            loop {
                if (held == 0u) {
                    column = x;
                    off = square;
                    start = first;
                    held = 1u;
                    break;
                }
                let a = start - column;
                let b = start - x;
                if (a * a + off > b * b + square) {
                    // Nowhere the nearest any more.
                    held -= 1u;
                    if (held > 0u) {
                        let piece = pieces[stack + held - 1u];
                        column = i32(piece & 0xffffu);
                        start = i32(piece >> 16u);
                        let its = columns[row + u32(column)];
                        let up = select(i32(its & 0x7fffffffu), 0, (its >> 31u) != side);
                        off = up * up;
                    }
                    continue;
                }
                let next = 1 + (x * x - column * column + square - off) / (2 * (x - column));
                if (next < w) {
                    pieces[stack + held - 1u] = u32(column) | (u32(start) << 16u);
                    column = x;
                    off = square;
                    start = next;
                    held += 1u;
                }
                break;
            }
            if (past) {
                break;
            }
            x += 1;
        }
        for (var back = x - 1; back >= first; back -= 1) {
            while (start > back) {
                held -= 1u;
                let piece = pieces[stack + held - 1u];
                column = i32(piece & 0xffffu);
                start = i32(piece >> 16u);
                let its = columns[row + u32(column)];
                let up = select(i32(its & 0x7fffffffu), 0, (its >> 31u) != side);
                off = up * up;
            }
            let d = back - column;
            let square = d * d + off;
            let far = select(sqrt(f32(square)), 1e5, square >= none * none);
            signed[row + u32(back)] = select(0.5 - far, far - 0.5, side == 1u) / grid.scale;
        }
        first = x;
    }
}

// Which pixels are inside, a bit each.
@group(0) @binding(5) var<storage, read_write> bits: array<u32>;

@compute @workgroup_size(8, 8)
fn bits_main(@builtin(global_invocation_id) g: vec3<u32>) {
    let stride = (grid.size.x + 31u) / 32u;
    if (g.x >= stride || g.y >= grid.size.y) {
        return;
    }
    var word = 0u;
    let first = g.x * 32u;
    for (var x = first; x < min(first + 32u, grid.size.x); x += 1u) {
        word |= is_inside(x, g.y) << (x - first);
    }
    bits[g.y * stride + g.x] = word;
}
