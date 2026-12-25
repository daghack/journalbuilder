// The ink of passes in the tiles of a render, and the page it's laid on when
// they end: what every job on tiles shares (`draw.wgsl`, and below), after
// `gpu_colour.wgsl`.

struct Job {
    // Its tiles among all there are, and how many.
    first: u32,
    tiles: u32,
    // The render's size.
    size: vec2<u32>,
    // Where in `data` the tiles' entries, the strokes and the passes start.
    entries: u32,
    strokes: u32,
    passes: u32,
    // Tiles in a row of workgroups.
    across: u32,
};

@group(2) @binding(0) var<uniform> job: Job;
// From the start, the tiles (`Schedule::tiles`): where each is, its first
// entry, how many it has, and what it does with the passes at either end.
// Then the entries: a stroke, its first dab here, and how many. The strokes:
// their uniforms, their pass, and how they're laid down (`dabs::Row`). The
// passes: `LayerParams`, then where the rest of their colouring is. And
// that.
@group(2) @binding(1) var<storage, read> data: array<vec4<u32>>;
// The ink of passes that go on in a later job.
@group(2) @binding(2) var<storage, read_write> waiting: array<u32>;
@group(2) @binding(3) var<storage, read_write> page: array<u32>;
// What a job that looks at the ink there is leaves for the one after it.
@group(2) @binding(4) var<storage, read_write> found: array<u32>;

const CONTINUES: u32 = 1u;
const CLOSES: u32 = 2u;
const CLEARS: u32 = 4u;
const PASS_SHIFT: u32 = 3u;

var<private> p: LayerParams;
var<private> colouring: vec4<u32>;

fn stop(i: u32) -> vec4<f32> {
    return bitcast<vec4<f32>>(data[colouring.x + i]);
}

fn cell(i: u32) -> u32 {
    return data[colouring.y + (i >> 2u)][i & 3u];
}

fn point(i: u32) -> vec4<f32> {
    return bitcast<vec4<f32>>(data[colouring.z + i]);
}

// Get ready to colour a pass (`p`, and where the rest is), if it's to be.
fn pass_colours(pass_: u32) -> bool {
    let at = job.passes + 9u * pass_;
    let a = data[at];
    if (a.w == 0u) {
        return false;
    }
    p = LayerParams(
        a,
        data[at + 1u],
        bitcast<vec4<f32>>(data[at + 2u]),
        bitcast<vec4<f32>>(data[at + 3u]),
        bitcast<vec4<f32>>(data[at + 4u]),
        bitcast<vec4<f32>>(data[at + 5u]),
        bitcast<vec4<f32>>(data[at + 6u]),
        bitcast<vec4<i32>>(data[at + 7u]),
    );
    colouring = data[at + 8u];
    return true;
}

// A pass's pixel, coloured and laid on the page's.
fn pass_laid(pass_: u32, ink: u32, below: u32, px: vec2<u32>) -> u32 {
    if (ink == 0u) {
        return below;
    }
    var top = vec4<u32>(bytes(ink));
    if (top.w != 0u && pass_colours(pass_)) {
        top = colorize(vec4<f32>(top), px.x, px.y);
    }
    return pack(over(top, vec4<u32>(bytes(below))));
}
