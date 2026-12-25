// `darkly::downsample` on the GPU: a supersampled render filtered down to
// output pixels with Lanczos-3 in premultiplied alpha, each output pixel
// summing across its rows first and then down, in the CPU's order, from the
// same weights.
//
// Pixels above and below each other sum across many of the same rows, so a
// workgroup adds up each of those once, for all of its pixels.

struct Params {
    // source width, height; output width, height
    size: vec4<u32>,
};

@group(0) @binding(0) var<uniform> p: Params;
@group(0) @binding(1) var<storage, read> src: array<u32>;
@group(0) @binding(2) var<storage, read_write> dst: array<u32>;
// Per output column, then per output row: (first source pixel, offset of its
// weights, how many).
@group(0) @binding(3) var<storage, read> columns: array<vec4<i32>>;
@group(0) @binding(4) var<storage, read> rows: array<vec4<i32>>;
@group(0) @binding(5) var<storage, read> weights: array<f32>;

// A workgroup's output pixels across and down, and the source's rows it has
// room for: enough to filter down from nearly six times the size.
const ACROSS: u32 = 8u;
const DOWN: u32 = 16u;
const ROOM: u32 = 128u;

// The sums across its rows, for each of its columns.
var<workgroup> sums: array<vec4<f32>, 1024>;

fn premultiplied(v: u32) -> vec4<f32> {
    let r = f32(v & 0xffu) / 255.0;
    let g = f32((v >> 8u) & 0xffu) / 255.0;
    let b = f32((v >> 16u) & 0xffu) / 255.0;
    let a = f32(v >> 24u) / 255.0;
    return vec4<f32>(r * a, g * a, b * a, a);
}

fn round_away(x: f32) -> f32 {
    return sign(x) * floor(abs(x) + 0.5);
}

// The sum across row `y` of the source for an output column.
fn across_row(col: vec4<i32>, y: i32) -> vec4<f32> {
    let sw = i32(p.size.x);
    var across = vec4<f32>(0.0);
    for (var k = clamp(-col.x, 0, col.z); k < col.z; k += 1) {
        let x = col.x + k;
        if (x >= sw) {
            break;
        }
        across += premultiplied(src[y * sw + x]) * weights[col.y + k];
    }
    return across;
}

@compute @workgroup_size(8, 16)
fn downsample_main(@builtin(workgroup_id) wg: vec3<u32>, @builtin(local_invocation_id) lid: vec3<u32>, @builtin(global_invocation_id) gid: vec3<u32>) {
    // The rows its pixels reach, and whether there's room for them all.
    let last = rows[min((wg.y + 1u) * DOWN, p.size.w) - 1u];
    let top = max(rows[wg.y * DOWN].x, 0);
    let bottom = min(last.x + last.z, i32(p.size.y));
    let shared_ = bottom - top <= i32(ROOM);
    let there = gid.x < p.size.z;
    if (shared_) {
        if (there) {
            let col = columns[gid.x];
            for (var y = top + i32(lid.y); y < bottom; y += i32(DOWN)) {
                sums[u32(y - top) * ACROSS + lid.x] = across_row(col, y);
            }
        }
        workgroupBarrier();
    }
    if (!there || gid.y >= p.size.w) {
        return;
    }
    let col = columns[gid.x];
    let row = rows[gid.y];
    var sum = vec4<f32>(0.0);
    for (var y = max(row.x, 0); y < min(row.x + row.z, i32(p.size.y)); y += 1) {
        var across: vec4<f32>;
        if (shared_) {
            across = sums[u32(y - top) * ACROSS + lid.x];
        } else {
            across = across_row(col, y);
        }
        sum += across * weights[row.y + y - row.x];
    }
    // Lanczos overshoots slightly; clamp alpha, and colour to at most alpha.
    let a = clamp(sum.w, 0.0, 1.0);
    var c = vec3<u32>(0u);
    if (a > 0.0) {
        c = vec3<u32>(
            u32(round_away(clamp(sum.x, 0.0, a) / a * 255.0)),
            u32(round_away(clamp(sum.y, 0.0, a) / a * 255.0)),
            u32(round_away(clamp(sum.z, 0.0, a) / a * 255.0)),
        );
    }
    let alpha = u32(round_away(a * 255.0));
    dst[gid.y * p.size.z + gid.x] = c.x | (c.y << 8u) | (c.z << 16u) | (alpha << 24u);
}
