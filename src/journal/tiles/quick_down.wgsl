// Tiles drawn the quick way with a brush whose dabs build up (after
// `quick.wgsl`): from the last stroke to the first, so a cell stops where
// nothing underneath can show.
//
// A tile's strokes are in passes, as `draw.wgsl` has them. Those of a pass
// that ends here go under what's been drawn of the later ones: once they're
// coloured, if the pass has a gradient. The last pass may go on in a later
// job, and then its ink waits for that.

// What shows through what's been drawn of the pass, or of the page if
// nothing here is to be coloured, at each of a cell's samples; and its ink,
// times its alpha, in each colour.
var<private> shows_0: vec3<f32>;
var<private> shows_1: vec3<f32>;
var<private> shows_2: vec3<f32>;
var<private> red_0: vec3<f32>;
var<private> red_1: vec3<f32>;
var<private> red_2: vec3<f32>;
var<private> green_0: vec3<f32>;
var<private> green_1: vec3<f32>;
var<private> green_2: vec3<f32>;
var<private> blue_0: vec3<f32>;
var<private> blue_1: vec3<f32>;
var<private> blue_2: vec3<f32>;

// Less than this showing through can't be told from none.
const HIDDEN: f32 = 0.006;

fn bare() {
    shows_0 = vec3<f32>(1.0);
    shows_1 = shows_0;
    shows_2 = shows_0;
    red_0 = vec3<f32>(0.0);
    red_1 = red_0;
    red_2 = red_0;
    green_0 = red_0;
    green_1 = red_0;
    green_2 = red_0;
    blue_0 = red_0;
    blue_1 = red_0;
    blue_2 = red_0;
}

// Lay the stroke just drawn under what's there, so strong at each sample.
fn lay_under(a_0: vec3<f32>, a_1: vec3<f32>, a_2: vec3<f32>) {
    let seen_0 = shows_0 * a_0;
    let seen_1 = shows_1 * a_1;
    let seen_2 = shows_2 * a_2;
    let c_0 = row_colours(0u);
    let c_1 = row_colours(1u);
    let c_2 = row_colours(2u);
    red_0 += c_0[0] * seen_0;
    red_1 += c_1[0] * seen_1;
    red_2 += c_2[0] * seen_2;
    green_0 += c_0[1] * seen_0;
    green_1 += c_1[1] * seen_1;
    green_2 += c_2[1] * seen_2;
    blue_0 += c_0[2] * seen_0;
    blue_1 += c_1[2] * seen_1;
    blue_2 += c_2[2] * seen_2;
    shows_0 -= seen_0;
    shows_1 -= seen_1;
    shows_2 -= seen_2;
}

// Ink times its alpha, and what shows through it, over a pixel.
fn ink_on(ink: vec4<f32>, below: u32) -> u32 {
    if (ink.w >= 1.0) {
        return below;
    }
    let b = unpack4x8unorm(below);
    let under = ink.w * b.a;
    let a = 1.0 - ink.w + under;
    return pack4x8unorm(vec4<f32>((ink.rgb + under * b.rgb) / max(a, 1e-6), a));
}

// The ink of the samples, row by row, what shows through each last.
fn all_ink() -> array<vec4<f32>, 9> {
    return array<vec4<f32>, 9>(
        vec4<f32>(red_0.x, green_0.x, blue_0.x, shows_0.x), vec4<f32>(red_0.y, green_0.y, blue_0.y, shows_0.y), vec4<f32>(red_0.z, green_0.z, blue_0.z, shows_0.z),
        vec4<f32>(red_1.x, green_1.x, blue_1.x, shows_1.x), vec4<f32>(red_1.y, green_1.y, blue_1.y, shows_1.y), vec4<f32>(red_1.z, green_1.z, blue_1.z, shows_1.z),
        vec4<f32>(red_2.x, green_2.x, blue_2.x, shows_2.x), vec4<f32>(red_2.y, green_2.y, blue_2.y, shows_2.y), vec4<f32>(red_2.z, green_2.z, blue_2.z, shows_2.z),
    );
}

// What's to go on the page.
var<private> page_ink: array<vec4<f32>, 9>;
// The first pass's ink from before, if it has any.
var<private> older: array<u32, 9>;

// Where sample `i` of the cell from `corner` is.
fn sample_at(corner: vec2<u32>, i: u32) -> vec2<u32> {
    return corner + vec2<u32>(i % 3u, i / 3u);
}

// Put a pass's ink where it goes, once all its strokes here are drawn: to
// wait for a later job, or under what's to go on the page.
fn leave(pass_: u32, waits: bool, corner: vec2<u32>) {
    let ink = all_ink();
    if (PAINTED && !waits) {
        var whole: array<u32, 9>;
        for (var i = 0u; i < 9u; i += 1u) {
            if (page_ink[i].w > HIDDEN) {
                whole[i] = ink_on(ink[i], older[i]);
            }
        }
        colour_cell(pass_, whole, corner);
        for (var i = 0u; i < 9u; i += 1u) {
            let laid = coloured[i] / 255.0;
            page_ink[i] += page_ink[i].w * vec4<f32>(laid.rgb * laid.a, -laid.a);
        }
        return;
    }
    for (var i = 0u; i < 9u; i += 1u) {
        let px = sample_at(corner, i);
        if (!waits) {
            let below = unpack4x8unorm(older[i]);
            page_ink[i] = ink[i] + ink[i].w * vec4<f32>(below.rgb * below.a, -below.a);
        } else if (all(px < job.size)) {
            waiting[px.y * job.size.x + px.x] = ink_on(ink[i], older[i]);
        }
    }
}

fn nothing_shows() -> bool {
    var shows = 0.0;
    for (var i = 0u; i < 9u; i += 1u) {
        shows = max(shows, page_ink[i].w);
    }
    return shows < HIDDEN;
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
    // (Read before the last pass's ink can go in its place.)
    var held: array<u32, 9>;
    for (var i = 0u; i < 9u; i += 1u) {
        page_ink[i] = vec4<f32>(0.0, 0.0, 0.0, 1.0);
        older[i] = 0u;
        let px = sample_at(corner, i);
        if ((tile.w & CONTINUES) != 0u && all(px < job.size)) {
            held[i] = waiting[px.y * job.size.x + px.x];
        }
    }
    bare();
    let first = job.entries + tile.y;
    var e = first + tile.z;
    let opening = tile.w >> PASS_SHIFT;
    var pass_now = data[job.strokes + data[e - 1u].x].y;
    // Whether the pass being drawn, the last here, goes on in a later job.
    var waits = (tile.w & CLOSES) == 0u;
    // Whether nothing under what's drawn of it can show, or under what's
    // to go on the page.
    var hidden = false;
    var done = false;
    while (e > first && !done) {
        // The entries of the last stroke there is left.
        let number = data[e - 1u].x;
        let stroke = data[job.strokes + number];
        let to = e;
        e -= 1u;
        while (e > first && data[e - 1u].x == number) {
            e -= 1u;
        }
        if (stroke.y != pass_now) {
            if (waits || PAINTED) {
                leave(pass_now, waits, corner);
                bare();
                hidden = false;
                done = !waits && nothing_shows();
                waits = false;
            }
            pass_now = stroke.y;
        }
        if (hidden || done) {
            continue;
        }
        u = stroke_uniforms[stroke.x].v;
        if (stroke_drawn(e, to, middle)) {
            let strength = bitcast<f32>(stroke.w) / 255.0;
            find_colours(middle);
            lay_under(build_0 * strength, build_1 * strength, build_2 * strength);
            hidden = most(shows_0, shows_1, shows_2) < HIDDEN;
            done = hidden && !waits && !PAINTED;
        }
    }
    if (done && !PAINTED) {
        page_ink = all_ink();
    } else if (!done) {
        if (pass_now != opening) {
            // Its first pass ended before any of these strokes, but for
            // its ink.
            if (waits || PAINTED) {
                leave(pass_now, waits, corner);
                bare();
                waits = false;
            }
            pass_now = opening;
        }
        older = held;
        leave(pass_now, waits, corner);
    }
    for (var i = 0u; i < 9u; i += 1u) {
        let px = sample_at(corner, i);
        if (any(px >= job.size)) {
            continue;
        }
        let at = px.y * job.size.x + px.x;
        if (page_ink[i].w < 1.0) {
            page[at] = ink_on(page_ink[i], page[at]);
        }
        if ((tile.w & CLEARS) != 0u) {
            waiting[at] = 0u;
        }
    }
}
