// Left in the sun with things lying on it (`damage::Work::sun`). After
// `fbm.wgsl` and `page.wgsl`.

struct Sun {
    // Where the light came from, and the page's middle.
    window: vec2<f32>,
    middle: vec2<f32>,
    // Half the page's diagonal.
    half_across: f32,
    fade: f32,
    bleach: f32,
    drift: f32,
    dust: f32,
    // 1 with anything lying on it.
    covered: u32,
    // How the shadows moved.
    moved: array<vec4<f32>, 9>,
};

@group(0) @binding(1) var<uniform> sun: Sun;
// How far in under what lay on it each pixel is.
@group(0) @binding(2) var<storage, read> cover: array<f32>;

@compute @workgroup_size(8, 8)
fn sun_main(@builtin(global_invocation_id) g: vec3<u32>) {
    if (any(g.xy >= area.size)) {
        return;
    }
    let i = g.y * area.size.x + g.x;
    let p = point_of(g.xy);
    // The light came round through the day, so the shadows it threw moved:
    // their edges are sharp where nothing moved and soft where it did.
    var near = -1e6;
    var lit = 1.0;
    if (sun.covered == 1u) {
        near = cover[i];
        if (near > sun.drift + 12.0) {
            lit = 0.0;
        } else if (near >= -sun.drift - 12.0) {
            lit = 0.0;
            for (var k = 0u; k < 9u; k += 1u) {
                lit += smoothstep_(-1.6, 1.6, -cover[cell_near(p - sun.moved[k].xy)]) / 9.0;
            }
        }
    }
    // Stronger nearer the window, and never quite even.
    let nearer = dot(p - sun.middle, sun.window) / sun.half_across;
    let e = lit * clamp(0.86 + 0.14 * nearer + 0.07 * fbm(0u, p, 260.0, 3u), 0.0, 1.0);
    // The paper bleaches toward bone, its stains going first; under what lay
    // on it, it keeps its colour and yellows a little.
    let paper = halves(papers[i]);
    let pale = (paper.r + paper.g + paper.b) / 3.0;
    let bone = vec3<f32>(0.965, 0.95, 0.895) * min(mix(1.0, max(pale, 0.4) / 0.86, 0.35), 1.02);
    var colour = mix(paper.rgb, bone, clamp(sun.bleach * e, 0.0, 1.0));
    colour = darker(colour, vec3<f32>(0.975, 0.935, 0.85), (1.0 - lit) * min(sun.bleach, 1.0));
    // Thin ink goes first, and what's left is brown.
    let gone = clamp(sun.fade * e, 0.0, 1.0);
    var ink = halves(inks[i]);
    if (ink.a > 0.0) {
        let kept = pow(ink.a, 0.9 * gone) * (1.0 - 0.86 * gone);
        ink = tint(ink * kept, vec3<f32>(0.52, 0.31, 0.12), gone * 0.95);
    }
    // Dust along the edge of what lay there.
    if (abs(near) < 80.0) {
        let off = near + 1.5 + 0.8 * fbm(1u, p, 12.0, 2u);
        let line = bell(off / 2.0) * 0.7 + select(0.0, 0.3 * exp(min(off, 0.0) / 7.0), off < 0.0);
        let dust = clamp(sun.dust * 0.30 * line * clamp(0.5 + 0.8 * fbm(2u, p, 28.0, 3u), 0.0, 1.2) * (1.0 + 0.5 * fbm(3u, p, 2.0, 2u)), 0.0, 0.7);
        colour = darker(colour, vec3<f32>(0.5, 0.42, 0.32), dust);
        if (area.marks == 1u) {
            ink = under(ink, as_ink(vec3<f32>(0.4, 0.32, 0.22), dust * 0.7));
        }
    }
    inks[i] = in_halves(ink);
    papers[i] = in_halves(vec4<f32>(colour, paper.w));
}
