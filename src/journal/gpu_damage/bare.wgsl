// The page's ink with no paper under it, as what's happened left it
// (`damage::on_ink`). After `page.wgsl`.

struct Cut {
    // The image's corner in the area, and its size.
    corner: vec2<u32>,
    size: vec2<u32>,
};

@group(0) @binding(0) var<uniform> cut: Cut;
@group(0) @binding(1) var<storage, read_write> image: array<u32>;

@compute @workgroup_size(8, 8)
fn bare_main(@builtin(global_invocation_id) g: vec3<u32>) {
    if (any(g.xy >= cut.size)) {
        return;
    }
    let i = (cut.corner.y + g.y) * area.size.x + cut.corner.x + g.x;
    let ink = halves(inks[i]) * lefts[i];
    let a = clamp(ink.a, 0.0, 1.0);
    var straight = vec4<f32>(0.0);
    if (a > 0.0) {
        straight = vec4<f32>(ink.rgb / a, a);
    }
    image[g.y * cut.size.x + g.x] = pack4x8unorm(straight);
}
