// The shadow of a book's binding (`damage::Work::gutter`). After `page.wgsl`.

struct Gutter {
    // How far in from its side a point is: its place along these, and more.
    way: vec2<f32>,
    more: f32,
    width: f32,
    depth: f32,
};

@group(0) @binding(0) var<uniform> gutter: Gutter;

@compute @workgroup_size(8, 8)
fn gutter_main(@builtin(global_invocation_id) g: vec3<u32>) {
    if (any(g.xy >= area.size)) {
        return;
    }
    let d = max(dot(point_of(g.xy), gutter.way) + gutter.more, 0.0);
    if (d >= gutter.width) {
        return;
    }
    let i = g.y * area.size.x + g.x;
    let t = 1.0 - d / gutter.width;
    // Dark at the spine, falling away fast, then slowly.
    let shadow = gutter.depth * (0.75 * t * t * t * t + 0.25 * t * t);
    // Catching the light where the page turns down into it.
    let lift = 0.05 * gutter.depth * bell((t - 0.45) / 0.18);
    let paper = halves(papers[i]);
    papers[i] = in_halves(vec4<f32>(paper.rgb, paper.w * (1.0 - shadow) * (1.0 + lift)));
    if (area.marks == 1u) {
        inks[i] = in_halves(under(halves(inks[i]), as_ink(vec3<f32>(0.16, 0.14, 0.12), shadow * 0.8)));
    }
}
