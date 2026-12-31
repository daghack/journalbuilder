// Every stroke bled alike (`damage::Work::bleed`). After `fbm.wgsl` and
// `page.wgsl`.

struct Bleed {
    halo: f32,
    runs: f32,
    grain: f32,
};

@group(0) @binding(1) var<uniform> bleed: Bleed;
// The ink blurred a little, blurred more, and run downhill.
@group(0) @binding(2) var<storage, read> near: array<vec2<u32>>;
@group(0) @binding(3) var<storage, read> far: array<vec2<u32>>;
@group(0) @binding(4) var<storage, read> runs: array<vec2<u32>>;

// How much of the ink is softened.
const SOFT: f32 = 0.45;
// The faintest a run is, between streaks, of the strongest.
const FAINTEST: f32 = 0.35;

// `v`, `k` times as strong, but no more than opaque: past that it would
// lighten rather than cover.
fn laid(v: vec4<f32>, k: f32) -> vec4<f32> {
    if (v.a * k > 1.0) {
        return v / v.a;
    }
    return v * k;
}

@compute @workgroup_size(8, 8)
fn bleed_main(@builtin(global_invocation_id) g: vec3<u32>) {
    if (any(g.xy >= area.size)) {
        return;
    }
    let i = g.y * area.size.x + g.x;
    let spread = halves(far[i]);
    var run = vec4<f32>(0.0);
    if (bleed.runs > 0.0) {
        run = halves(runs[i]);
    }
    if (spread.a <= 0.0 && run.a <= 0.0) {
        return;
    }
    let p = point_of(g.xy);
    var o = mix(halves(inks[i]), halves(near[i]), SOFT);
    // The halo, hairy along the paper's fibres.
    let angle = fbm(1u, p, 200.0, 1u) * 1.9;
    let c = cos(angle);
    let s = sin(angle);
    let fibre = fbm(2u, vec2<f32>((p.x * c + p.y * s) / 1.2, (p.y * c - p.x * s) / 9.0), 1.0, 2u);
    o = under(o, laid(spread, bleed.halo * max(0.55 + 0.9 * bleed.grain * fibre, 0.0)));
    if (bleed.runs > 0.0) {
        let streak = smoothstep_(0.0, 0.6, fbm(3u, vec2<f32>(p.x / 5.0, p.y / 90.0), 1.0, 2u));
        o = under(o, laid(run, bleed.runs * 1.6 * (1.0 - bleed.grain * (1.0 - FAINTEST) * (1.0 - streak))));
    }
    inks[i] = in_halves(o);
}
