// The page before anything's happened to it: its ink's pixels, and with paper
// that's drawn on already, its paper's. After `page.wgsl`.

struct Images {
    // Each one's corner in the area, and its size.
    ink: vec4<i32>,
    paper: vec4<i32>,
};

@group(0) @binding(0) var<uniform> images: Images;
@group(0) @binding(1) var<storage, read> ink_image: array<u32>;
@group(0) @binding(2) var<storage, read> paper_image: array<u32>;

fn within(at: vec2<i32>, size: vec2<i32>) -> bool {
    return all(at >= vec2<i32>(0)) && all(at < size);
}

@compute @workgroup_size(8, 8)
fn take_main(@builtin(global_invocation_id) g: vec3<u32>) {
    if (any(g.xy >= area.size)) {
        return;
    }
    let i = g.y * area.size.x + g.x;
    let at_ink = vec2<i32>(g.xy) - images.ink.xy;
    var ink = vec4<f32>(0.0);
    if (within(at_ink, images.ink.zw)) {
        let c = unpack4x8unorm(ink_image[u32(at_ink.y * images.ink.z + at_ink.x)]);
        ink = vec4<f32>(c.rgb * c.a, c.a);
    }
    inks[i] = in_halves(ink);
    let at_paper = vec2<i32>(g.xy) - images.paper.xy;
    var paper = vec4<f32>(1.0);
    if (within(at_paper, images.paper.zw)) {
        paper = unpack4x8unorm(paper_image[u32(at_paper.y * images.paper.z + at_paper.x)]);
    }
    papers[i] = in_halves(vec4<f32>(paper.rgb, 1.0));
    lefts[i] = paper.a;
}
