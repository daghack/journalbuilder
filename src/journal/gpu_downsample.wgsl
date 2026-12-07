// `darkly::downsample` on the GPU: a supersampled render filtered down to
// output pixels with Lanczos-3 in premultiplied alpha, each output pixel
// summing across its rows first and then down, in the CPU's order, from the
// same weights.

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

@compute @workgroup_size(16, 16)
fn downsample_main(@builtin(global_invocation_id) gid: vec3<u32>) {
    let sw = i32(p.size.x);
    let sh = i32(p.size.y);
    if (gid.x >= p.size.z || gid.y >= p.size.w) {
        return;
    }
    let col = columns[gid.x];
    let row = rows[gid.y];
    let skip = clamp(-col.x, 0, col.z);
    var sum = vec4<f32>(0.0);
    for (var i = 0; i < row.z; i += 1) {
        let y = row.x + i;
        if (y < 0 || y >= sh) {
            continue;
        }
        var across = vec4<f32>(0.0);
        for (var k = skip; k < col.z; k += 1) {
            let x = col.x + k;
            if (x >= sw) {
                break;
            }
            across += premultiplied(src[y * sw + x]) * weights[col.y + k];
        }
        sum += across * weights[row.y + i];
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
