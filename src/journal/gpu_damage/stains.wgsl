// Stained (`damage::Work::stains`). After `fbm.wgsl` and `page.wgsl`.

struct Stains {
    colour: vec3<f32>,
    strength: f32,
    rim: f32,
    soft: f32,
    count: u32,
};

@group(0) @binding(1) var<uniform> stains: Stains;
// Where each lies, and how big it is.
@group(0) @binding(2) var<storage, read> blots: array<vec4<f32>>;

@compute @workgroup_size(8, 8)
fn stains_main(@builtin(global_invocation_id) g: vec3<u32>) {
    if (any(g.xy >= area.size)) {
        return;
    }
    let p = point_of(g.xy);
    var clear = 1.0;
    for (var k = 0u; k < stains.count; k += 1u) {
        let at = blots[k].xy;
        let r = blots[k].z;
        if (distance(p, at) > r * 1.7 + stains.soft) {
            continue;
        }
        let layer = (k % 4u) * 3u;
        // A lobed blot, its edge wandering.
        let warp = vec2<f32>(fbm(layer, p, r * 0.8, 2u), fbm(layer + 1u, p, r * 0.8, 2u)) * (0.22 * r);
        let sd = distance(p + warp, at) - r * (1.0 + 0.2 * fbm(layer + 2u, p, r * 0.3, 3u));
        let over = select(0.8, stains.soft * 0.5, stains.soft > 0.0);
        let edge = smoothstep_(over, -over, sd);
        if (edge <= 0.0) {
            continue;
        }
        // Mottled inside, darker where it dried at its rim.
        let body = clamp(0.6 + 0.4 * fbm(12u + k % 4u, p, r * 0.35, 4u), 0.15, 1.0);
        let rim = stains.rim * exp(-max(-sd, 0.0) / (2.0 + 0.012 * r));
        clear *= 1.0 - clamp(edge * (0.65 * body + rim) * stains.strength, 0.0, 1.0);
    }
    let dark = 1.0 - clear;
    if (dark <= 0.0) {
        return;
    }
    let i = g.y * area.size.x + g.x;
    let paper = halves(papers[i]);
    papers[i] = in_halves(vec4<f32>(darker(paper.rgb, stains.colour, dark), paper.w));
    var ink = halves(inks[i]);
    ink = vec4<f32>(darker(ink.rgb, stains.colour, dark), ink.a);
    if (area.marks == 1u) {
        ink = under(ink, as_ink(stains.colour * 0.85, dark * 0.6));
    }
    inks[i] = in_halves(ink);
}
