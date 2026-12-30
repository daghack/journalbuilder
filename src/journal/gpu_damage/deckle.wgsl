// Its edges ragged and thinning to fibres (`damage::Work::deckle`). After
// `fbm.wgsl` and `page.wgsl`.

struct Deckle {
    // The page's corners.
    low: vec2<f32>,
    high: vec2<f32>,
    width: f32,
    feather: f32,
    // Which edges: 1 for the left, 2 the right, 4 the top, 8 the bottom.
    sides: u32,
};

@group(0) @binding(1) var<uniform> deckle: Deckle;

@compute @workgroup_size(8, 8)
fn deckle_main(@builtin(global_invocation_id) g: vec3<u32>) {
    if (any(g.xy >= area.size)) {
        return;
    }
    let p = point_of(g.xy);
    var d = 1e30;
    d = select(d, min(d, p.x - deckle.low.x), (deckle.sides & 1u) != 0u);
    d = select(d, min(d, deckle.high.x - p.x), (deckle.sides & 2u) != 0u);
    d = select(d, min(d, p.y - deckle.low.y), (deckle.sides & 4u) != 0u);
    d = select(d, min(d, deckle.high.y - p.y), (deckle.sides & 8u) != 0u);
    if (d > deckle.width + deckle.feather + 2.0) {
        return;
    }
    let i = g.y * area.size.x + g.x;
    // Its edge wandering in and out, and its fibres thinning.
    let ragged = deckle.width * (0.5 + 0.5 * fbm(0u, p, deckle.width * 4.0 + 8.0, 4u));
    let fibres = fbm(1u, p, 1.6, 2u);
    lefts[i] *= smoothstep_(0.0, max(deckle.feather, 0.5), d - ragged + 0.6 * deckle.feather * fibres);
    // Thinner toward its edge, so a little lighter.
    let thin = 1.0 - smoothstep_(0.0, deckle.feather * 2.0 + 1.0, d - ragged);
    let paper = halves(papers[i]);
    papers[i] = in_halves(vec4<f32>(mix(paper.rgb, vec3<f32>(1.0), 0.12 * thin), paper.w));
}
