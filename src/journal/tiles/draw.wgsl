// Tiles of a render drawn with one brush, each with any number of its
// strokes, of any number of passes: after the brush's own shader, which
// `draw::shader` has made keep a pixel's ink in variables, and
// `passes.wgsl`.
//
// A pixel goes through its tile's strokes in order. Each is drawn by
// itself, by Darkly's code, then laid on its pass by Darkly's rule; and a
// pass that ends is coloured by its gradient and laid on the page, so only
// the tiles a pass reaches have any work for it. Every step rounds to eight
// bits where Darkly and `gpu_pixels.wgsl` do.

// Darkly's `source_over.wgsl`: ink times its alpha, over straight alpha.
fn ink_over(ink: vec4<f32>, under: vec4<f32>) -> vec4<f32> {
    let a = ink.a + under.a * (1.0 - ink.a);
    let rgb = select(vec3<f32>(0.0), (ink.rgb + (1.0 - ink.a) * under.a * under.rgb) / a, a > 0.001);
    return vec4<f32>(rgb, a);
}

// The pixel of the stroke just drawn, laid on its pass as Darkly's
// `lib/commit_law.wgsl` does for paint: its wash only as far as there's room
// for it, then its build-up.
fn stroke_laid(stroke: vec4<u32>, pass_ink: u32) -> u32 {
    if ((wash_ink() | build_ink()) == 0u) {
        return pass_ink;
    }
    let strength = bitcast<vec2<f32>>(stroke.zw);
    var ink = unpack4x8unorm(pass_ink);
    if (strength.x > 0.0) {
        let wash = unpack4x8unorm(wash_ink()) * strength.x;
        let t = ceiling_t(wash, vec4<f32>(ink.rgb * ink.a, ink.a));
        if (t > 0.0) {
            ink = ink_over(vec4<f32>(wash.rgb / wash.a * t, t), ink);
        }
    }
    if (strength.y > 0.0) {
        ink = ink_over(unpack4x8unorm(build_ink()) * strength.y, ink);
    }
    return pack4x8unorm(ink);
}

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
    let layer_px = vec2<i32>(px);
    let target_pos = vec2<f32>(layer_px) + vec2<f32>(0.5);
    let page_was = page[at];
    var page_now = page_was;
    var pass_now = tile.w >> PASS_SHIFT;
    var ink = 0u;
    if ((tile.w & CONTINUES) != 0u) {
        ink = waiting[at];
    }
    var stroke_now = 0xffffffffu;
    var stroke = vec4<u32>(0u);
    var solid = 0u;
    clear_ink();
    let first = job.entries + tile.y;
    for (var e = first; e < first + tile.z; e += 1u) {
        let entry = data[e];
        if (entry.x != stroke_now) {
            ink = stroke_laid(stroke, ink);
            stroke_now = entry.x;
            stroke = data[job.strokes + stroke_now];
            if (stroke.y != pass_now) {
                page_now = pass_laid(pass_now, ink, page_now, px);
                ink = 0u;
                pass_now = stroke.y;
            }
            u = stroke_uniforms[stroke.x].v;
            solid = solid_ink();
            clear_ink();
        }
        for (var i = entry.y; i < entry.y + entry.z; i += 1u) {
            if (ONE_COLOUR && ground_texel.r == solid) {
                break;
            }
            if (all(abs(target_pos - dabs[i].pos) < vec2<f32>(dabs[i].bbox_target_px))) {
                dab_pixel(i, layer_px, target_pos);
            }
        }
    }
    ink = stroke_laid(stroke, ink);
    if ((tile.w & CLOSES) != 0u) {
        page_now = pass_laid(pass_now, ink, page_now, px);
        if ((tile.w & CLEARS) != 0u) {
            waiting[at] = 0u;
        }
    } else {
        waiting[at] = ink;
    }
    if (page_now != page_was) {
        page[at] = page_now;
    }
}
