// Balled up and flattened out (`damage::Work::crumple`): folded over and over
// into a packet, and opened out. After `fbm.wgsl` and `page.wgsl`.

struct Crease {
    at: vec2<f32>,
    normal: vec2<f32>,
    weight: f32,
    // 1 for up, -1 for down.
    ridge: f32,
    spare: vec2<f32>,
};

struct Crumple {
    depth: f32,
    size: f32,
    wear: f32,
    grime: f32,
    count: vec4<u32>,
    creases: array<Crease, 16>,
};

@group(0) @binding(1) var<uniform> crumple: Crumple;

@compute @workgroup_size(8, 8)
fn crumple_main(@builtin(global_invocation_id) g: vec3<u32>) {
    if (any(g.xy >= area.size)) {
        return;
    }
    let i = g.y * area.size.x + g.x;
    let p = point_of(g.xy);
    var ink = halves(inks[i]);
    let paper = halves(papers[i]);
    var colour = paper.rgb;
    let patchy = 0.5 + 0.5 * fbm(2u, p, 90.0, 3u);
    // Where the packet's got to, how its axes lie on the page, and which side
    // up it is.
    var q = p;
    var ax = vec2<f32>(1.0, 0.0);
    var ay = vec2<f32>(0.0, 1.0);
    var up = 1.0;
    var slope = vec2<f32>(0.0);
    var lit = 1.0;
    for (var n = 0u; n < crumple.count.x; n += 1u) {
        let crease = crumple.creases[n];
        let there = p + f32(n) * 173.0;
        // No fold of a crumple is straight for long.
        let d = dot(q - crease.at, crease.normal) + 5.0 * fbm(n % 2u, there, 240.0, 2u) + 0.5 * fbm(3u, there, 7.0, 2u);
        let e = abs(d);
        let across = ax * crease.normal.x + ay * crease.normal.y;
        // Each crease is sharp in places and gone in others.
        let here = smoothstep_(-0.38, 0.30, fbm(4u, there, 230.0, 2u)) * crease.weight;
        let ridge = up * crease.ridge;
        if (here > 0.01) {
            let reach = crumple.size * (0.16 + 0.35 * crease.weight);
            let bend = level_off(d / 0.8) * (0.75 * exp(-e / reach) + 0.5 * exp(-e / 7.0));
            slope += across * (bend * ridge * here);
            let hair = bell(d / 0.7) * here;
            if (ridge > 0.0) {
                // Worn on the way up,
                lit *= 1.0 + crumple.depth * 0.10 * hair;
                let width = max(crumple.wear * here * (0.5 + 3.4 * patchy * patchy), 0.01);
                if (e < width * 1.8) {
                    let flake = fbm(7u, p, 3.0, 3u) + 0.4 * fbm(8u, p, 14.0, 2u);
                    let worn = smoothstep_(0.0, 0.3, flake + 0.55 - e / width) * (1.0 - smoothstep_(width, width * 1.8, e));
                    ink *= 1.0 - 0.85 * worn;
                    colour = mix(colour, vec3<f32>(0.93, 0.88, 0.77), worn * 0.5);
                }
            } else {
                // and dirty in the valleys.
                lit *= 1.0 - crumple.depth * 0.17 * hair;
                let beside = exp(-e / 3.2) * here;
                let dirt = clamp(crumple.grime * (0.20 * beside + 0.14 * hair) * (0.3 + patchy), 0.0, 0.6);
                colour = darker(colour, vec3<f32>(0.45, 0.34, 0.22), dirt);
                if (area.marks == 1u) {
                    ink = under(ink, as_ink(vec3<f32>(0.36, 0.26, 0.16), dirt * 0.7));
                }
            }
        }
        if (d < 0.0) {
            q -= crease.normal * 2.0 * d;
            // The page's axes turn over with it.
            let flip = across * 2.0;
            ax -= flip * crease.normal.x;
            ay -= flip * crease.normal.y;
            up = -up;
        }
    }
    let shade = dot(slope, LIGHT);
    let light = paper.w * lit * (1.0 + crumple.depth * 0.15 * shade / (1.0 + 0.45 * abs(shade)));
    inks[i] = in_halves(ink);
    papers[i] = in_halves(vec4<f32>(colour, light));
}
