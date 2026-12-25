// A pass's ink taken out of its tiles into a picture Darkly can draw on, and
// put back (`singly.rs`).

// The render's size, and the first tile's column and row.
@group(0) @binding(0) var<uniform> place: vec4<u32>;
@group(0) @binding(1) var<storage, read_write> waiting: array<u32>;
// A bit for each tile of the render: whether it has any ink.
@group(0) @binding(2) var<storage, read> has: array<u32>;
@group(0) @binding(3) var picture_out: texture_storage_2d<rgba8unorm, write>;
@group(0) @binding(4) var picture: texture_2d<f32>;

// (Each takes three workgroups to a tile, one above another.)
@compute @workgroup_size(24, 8)
fn out_main(@builtin(workgroup_id) wg: vec3<u32>, @builtin(global_invocation_id) gid: vec3<u32>) {
    if (any(gid.xy >= place.xy)) {
        return;
    }
    let tile = wg.y / 3u * ((place.x + 23u) / 24u) + wg.x;
    var ink = 0u;
    // (Browsers want the shift in brackets, though wgpu doesn't.)
    if (((has[tile >> 5u] >> (tile & 31u)) & 1u) != 0u) {
        ink = waiting[gid.y * place.x + gid.x];
    }
    textureStore(picture_out, gid.xy, unpack4x8unorm(ink));
}

@compute @workgroup_size(24, 8)
fn back_main(@builtin(global_invocation_id) gid: vec3<u32>) {
    let px = place.zw * 24u + gid.xy;
    if (any(px >= place.xy)) {
        return;
    }
    waiting[px.y * place.x + px.x] = pack4x8unorm(textureLoad(picture, px, 0));
}
