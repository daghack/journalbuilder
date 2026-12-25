// Tiles where a pass ends with nothing more drawn in it: its ink, waiting
// from before, is coloured and laid on the page. After `passes.wgsl`.

@compute @workgroup_size(24, 8)
fn tiles_main(@builtin(workgroup_id) wg: vec3<u32>, @builtin(local_invocation_id) lid: vec3<u32>) {
    // A tile takes three workgroups, one above another.
    let n = wg.x / 3u + wg.y * job.across;
    if (n >= job.tiles) {
        return;
    }
    let tile = data[job.first + n];
    let px = vec2<u32>(tile.x & 0xffffu, tile.x >> 16u) * 24u + vec2<u32>(lid.x, wg.x % 3u * 8u + lid.y);
    if (any(px >= job.size)) {
        return;
    }
    let at = px.y * job.size.x + px.x;
    page[at] = pass_laid(tile.w >> PASS_SHIFT, waiting[at], page[at], px);
    if ((tile.w & CLEARS) != 0u) {
        waiting[at] = 0u;
    }
}
