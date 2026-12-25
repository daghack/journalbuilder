// Tiles where a stroke has pushed the ink along: what `warp_looks.wgsl` found
// they come to. After `passes.wgsl`.

@compute @workgroup_size(24, 8)
fn tiles_main(@builtin(workgroup_id) wg: vec3<u32>, @builtin(local_invocation_id) lid: vec3<u32>) {
    // A tile takes three workgroups, one above another.
    let n = wg.x / 3u + wg.y * job.across;
    if (n >= job.tiles) {
        return;
    }
    let tile = data[job.first + n];
    let on = vec2<u32>(lid.x, wg.x % 3u * 8u + lid.y);
    let px = vec2<u32>(tile.x & 0xffffu, tile.x >> 16u) * 24u + on;
    if (any(px >= job.size)) {
        return;
    }
    let at = px.y * job.size.x + px.x;
    let ink = found[n * 576u + on.y * 24u + on.x];
    if ((tile.w & CLOSES) == 0u) {
        waiting[at] = ink;
        return;
    }
    page[at] = pass_laid(tile.w >> PASS_SHIFT, ink, page[at], px);
    if ((tile.w & CLEARS) != 0u) {
        waiting[at] = 0u;
    }
}
