// A page on paper, on the GPU: the sheet, with its ink soaked in and laid on
// it. After `noise.wgsl` and `gpu_paper.wgsl`.

@group(0) @binding(3) var<storage, read> ink: array<u32>;
@group(0) @binding(4) var<storage, read_write> out: array<u32>;

@compute @workgroup_size(16, 16)
fn sheet_main(@builtin(global_invocation_id) gid: vec3<u32>) {
    let size = vec2<u32>(p.sheet.zw);
    if (gid.x >= size.x || gid.y >= size.y) {
        return;
    }
    let px = p.sheet.xy + vec2<i32>(gid.xy);
    let q = (vec2<f32>(px) + 0.5) / p.scale;
    var result = sheet_at(q);
    let ip = px - p.ink.xy;
    if (all(ip >= vec2<i32>(0)) && all(ip < p.ink.zw)) {
        result = ink_laid(ink[u32(ip.y * p.ink.z + ip.x)], result, q);
    }
    out[gid.y * size.x + gid.x] = result.x | (result.y << 8u) | (result.z << 16u) | (255u << 24u);
}
