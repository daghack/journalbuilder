// Tiles drawn the quick way with a brush whose strokes come out by what's
// under them: a tile's are drawn from the first to the last, as `draw.wgsl`
// draws them, but for a cell of samples at a time. After `quick.wgsl` and
// the brush's `stroke_on_ink`, which draws one.

// The samples' ink of the pass being drawn, and the page's.
var<private> ink: array<vec4<f32>, 9>;
var<private> page_now: array<u32, 9>;

// Lay the pass's ink on the page, coloured, and start on the next's.
fn lay_pass(pass_: u32, corner: vec2<u32>) {
    var whole: array<u32, 9>;
    for (var i = 0u; i < 9u; i += 1u) {
        whole[i] = pack4x8unorm(ink[i]);
        ink[i] = vec4<f32>(0.0);
    }
    colour_cell(pass_, whole, corner);
    for (var i = 0u; i < 9u; i += 1u) {
        if (whole[i] != 0u) {
            page_now[i] = pack(over(vec4<u32>(coloured[i]), vec4<u32>(bytes(page_now[i]))));
        }
    }
}

@compute @workgroup_size(8, 8)
fn tiles_main(@builtin(workgroup_id) wg: vec3<u32>, @builtin(local_invocation_id) lid: vec3<u32>) {
    let n = wg.x + wg.y * job.across;
    if (n >= job.tiles) {
        return;
    }
    let tile = data[job.first + n];
    let corner = vec2<u32>(tile.x & 0xffffu, tile.x >> 16u) * 24u + lid.xy * 3u;
    if (any(corner >= job.size)) {
        return;
    }
    let middle = vec2<f32>(corner) + 1.5;
    var page_was: array<u32, 9>;
    for (var i = 0u; i < 9u; i += 1u) {
        let px = corner + vec2<u32>(i % 3u, i / 3u);
        if (all(px < job.size)) {
            let at = px.y * job.size.x + px.x;
            page_was[i] = page[at];
            page_now[i] = page_was[i];
            if ((tile.w & CONTINUES) != 0u) {
                ink[i] = unpack4x8unorm(waiting[at]);
            }
        }
    }
    var pass_now = tile.w >> PASS_SHIFT;
    let first = job.entries + tile.y;
    var e = first;
    while (e < first + tile.z) {
        // The entries of the next stroke.
        let from_ = e;
        let number = data[e].x;
        let stroke = data[job.strokes + number];
        e += 1u;
        while (e < first + tile.z && data[e].x == number) {
            e += 1u;
        }
        if (stroke.y != pass_now) {
            lay_pass(pass_now, corner);
            pass_now = stroke.y;
        }
        u = stroke_uniforms[stroke.x].v;
        stroke_on_ink(stroke, from_, e, middle);
    }
    if ((tile.w & CLOSES) != 0u) {
        lay_pass(pass_now, corner);
    }
    for (var i = 0u; i < 9u; i += 1u) {
        let px = corner + vec2<u32>(i % 3u, i / 3u);
        if (any(px >= job.size)) {
            continue;
        }
        let at = px.y * job.size.x + px.x;
        if ((tile.w & CLOSES) == 0u) {
            waiting[at] = pack4x8unorm(ink[i]);
        } else if ((tile.w & CLEARS) != 0u) {
            waiting[at] = 0u;
        }
        if (page_now[i] != page_was[i]) {
            page[at] = page_now[i];
        }
    }
}
