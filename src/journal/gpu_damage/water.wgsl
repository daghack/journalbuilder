// Water (`water`): what it marks over its own part of the page, then what it
// does to the ink there. After `fbm.wgsl` and `page.wgsl`.

struct Water {
    // Its part of the page: its corner in the area, and its size.
    corner: vec2<u32>,
    size: vec2<u32>,
    margin: f32,
    edge: f32,
    stain: f32,
    lift: f32,
    halo: f32,
    runs: f32,
    cockle: f32,
    browning: f32,
    tide: vec3<f32>,
    rings: u32,
    wet_ink: vec3<f32>,
};

@group(0) @binding(1) var<uniform> water: Water;

fn cell_of(g: vec2<u32>) -> u32 {
    return (water.corner.y + g.y) * area.size.x + water.corner.x + g.x;
}

// How far in from its outline each pixel is.
@group(0) @binding(2) var<storage, read> outline: array<f32>;
// How far in each of its rings is.
@group(0) @binding(3) var<storage, read> gaps: array<f32>;
// How far inside the edge, the water's own mark, and the rim alone.
@group(0) @binding(4) var<storage, read_write> marked: array<vec2<u32>>;
// The ink as the cockling moved it.
@group(0) @binding(5) var<storage, read_write> moved: array<vec2<u32>>;

fn tide_line(t: f32) -> f32 {
    let into = max(t, 0.0);
    return smoothstep_(-0.5, 0.4, t) * (0.7 * exp(-into / 1.6) + 0.3 * exp(-into / 9.0));
}

fn height(q: vec2<f32>) -> f32 {
    return fbm(14u, q, 140.0, 2u);
}

fn ink_at(c: vec2<u32>) -> vec4<f32> {
    return halves(inks[cell_of(min(c, water.size - 1u))]);
}

@compute @workgroup_size(8, 8)
fn mark_main(@builtin(global_invocation_id) g: vec3<u32>) {
    if (any(g.xy >= water.size)) {
        return;
    }
    let i = g.y * water.size.x + g.x;
    let at = cell_of(g.xy);
    let sd = outline[i];
    if (sd < -water.margin) {
        marked[i] = in_halves(vec4<f32>(-water.margin, 0.0, 0.0, 0.0));
        moved[i] = inks[at];
        return;
    }
    let p = point_of(water.corner + g.xy);
    // The edge: lobes (warped noise), and the paper's grain.
    let warp = vec2<f32>(fbm(0u, p, 160.0, 3u), fbm(1u, p, 160.0, 3u)) * 40.0;
    let lobes = fbm(2u, p + warp, 90.0, 5u);
    let grain = fbm(3u, p, 3.0, 2u);
    let s = sd + water.edge * lobes + 0.8 * grain;
    // Along the tide line it's darker and lighter in patches.
    let patchy = 0.6 + 0.4 * clamp(fbm(4u, p, 30.0, 3u), -1.0, 1.0);
    let rim = tide_line(s) * patchy;
    var m = 0.75 * rim;
    for (var k = 1u; k <= water.rings; k += 1u) {
        let wander = water.edge * 0.9 * fbm((4u + k) % 16u, p + warp * 0.5, 110.0, 4u);
        let t = s - gaps[k - 1u] + wander + 0.6 * grain;
        // Each a little fainter, and broken in places.
        let broken = smoothstep_(-0.6, 0.3, fbm((8u + k) % 16u, p, 70.0, 3u));
        m += 0.45 / sqrt(f32(k)) * tide_line(t) * broken * patchy;
        // Where it stood longer the paper's a shade darker.
        m += 0.04 * smoothstep_(-2.0, 6.0, t);
    }
    // The stain inside: faint, mottled, a little darker toward the rim.
    let wet = smoothstep_(-0.3, 0.3, s);
    let mottle = 0.5 + 0.5 * fbm(13u, p, 45.0, 4u);
    m += wet * (0.04 + 0.05 * mottle + 0.06 * exp(-max(s, 0.0) / 40.0));
    let mark = m * water.stain;
    marked[i] = in_halves(vec4<f32>(s, mark, rim, 0.0));
    // Cockling: a height field over the wet paper, gone flat at the edge.
    let d = 12.0;
    let gx = height(p + vec2<f32>(d, 0.0)) - height(p - vec2<f32>(d, 0.0));
    let gy = height(p + vec2<f32>(0.0, d)) - height(p - vec2<f32>(0.0, d));
    let amount = water.cockle * smoothstep_(-4.0, 40.0, s);
    // It carries the ink with it,
    let shift = vec2<f32>(gx, gy) * 2.5 * amount * area.scale;
    if (all(shift == vec2<f32>(0.0))) {
        moved[i] = inks[at];
    } else {
        let q = clamp(vec2<f32>(g.xy) - shift, vec2<f32>(0.0), max(vec2<f32>(water.size) - 1.001, vec2<f32>(0.0)));
        let c = vec2<u32>(floor(q));
        let f = fract(q);
        moved[i] = in_halves(mix(mix(ink_at(c), ink_at(c + vec2<u32>(1u, 0u)), f.x),
            mix(ink_at(c + vec2<u32>(0u, 1u)), ink_at(c + vec2<u32>(1u, 1u)), f.x), f.y));
    }
    // and is lit from the top left; and what the water left darkens it, a
    // little toward its own colour.
    if (area.marks == 0u) {
        let paper = halves(papers[at]);
        let stained = paper.rgb * (1.0 - min(mark, 1.2) * clamp(1.0 - water.tide / 0.75, vec3<f32>(0.0), vec3<f32>(1.0)));
        papers[at] = in_halves(vec4<f32>(clamp(stained, vec3<f32>(0.0), vec3<f32>(1.0)), paper.w * (1.0 - 0.07 * amount * (gx + gy))));
    }
}

// The ink blurred a little, more, and as far as the water carried it; and run
// downhill.
@group(0) @binding(6) var<storage, read> near: array<vec2<u32>>;
@group(0) @binding(7) var<storage, read> far: array<vec2<u32>>;
@group(0) @binding(8) var<storage, read> carried: array<vec2<u32>>;
@group(0) @binding(9) var<storage, read> runs: array<vec2<u32>>;
@group(0) @binding(10) var<storage, read> levels: array<vec2<u32>>;
@group(0) @binding(11) var<storage, read> shifted: array<vec2<u32>>;

// The water's mark as premultiplied ink, for pages with no paper.
fn stain_colour(mark: f32) -> vec4<f32> {
    return as_ink(water.tide * 0.8, clamp(mark * 0.55, 0.0, 0.8));
}

@compute @workgroup_size(8, 8)
fn wet_main(@builtin(global_invocation_id) g: vec3<u32>) {
    if (any(g.xy >= water.size)) {
        return;
    }
    let i = g.y * water.size.x + g.x;
    let at = cell_of(g.xy);
    let level = halves(levels[i]);
    let s = level.x;
    var o = halves(inks[at]);
    if (s >= -2.0) {
        let p = point_of(water.corner + g.xy);
        let wet = smoothstep_(-0.3, 0.3, s);
        let soaked = wet * max(smoothstep_(-2.0, 25.0, s), 0.35);
        let mottle = 0.5 + 0.5 * fbm(0u, p, 35.0, 4u);
        // Lifted: thinned, softened.
        let thin = 1.0 - water.lift * soaked * min(0.55 + 0.6 * mottle, 1.0);
        o = mix(halves(shifted[i]), halves(near[i]), 0.45 * soaked) * thin;
        // The halo, hairy along the paper's fibres.
        let angle = perlin(1u, p / 200.0) * 3.0;
        let c = cos(angle);
        let sn = sin(angle);
        let fibre = fbm(2u, vec2<f32>((p.x * c + p.y * sn) / 1.2, (-p.x * sn + p.y * c) / 9.0), 1.0, 2u);
        o = under(o, halves(far[i]) * (water.halo * wet * clamp(0.55 + 0.9 * fibre, 0.0, 1.6)));
        // Runs: in streaks, here and there.
        let streak = smoothstep_(0.1, 0.7, fbm(3u, vec2<f32>(p.x / 5.0, p.y / 90.0), 1.0, 2u))
            * smoothstep_(-0.2, 0.5, fbm(4u, p, 150.0, 2u));
        o = under(o, halves(runs[i]) * (water.runs * 1.6 * streak * wet));
        // Browned, as iron gall goes.
        o = tint(o, water.wet_ink, 0.55 * soaked * water.browning);
        // What it carried, dried at the rim.
        let brought = halves(carried[i]);
        let carry = min(level.z * brought.a * 2.2, 0.5);
        var own = vec3<f32>(0.0);
        if (brought.a > 0.0) {
            own = brought.rgb / brought.a;
        }
        o = under(o, as_ink(mix(own, water.wet_ink, water.browning), carry));
    }
    if (area.marks == 1u) {
        o = under(o, stain_colour(level.y));
    }
    inks[at] = in_halves(o);
}
