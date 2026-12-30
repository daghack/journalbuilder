// Folded along lines and opened out (`damage::Work::fold`). After `fbm.wgsl`,
// `page.wgsl` and `lines.wgsl`.

struct Fold {
    depth: f32,
    reach: f32,
    wear: f32,
    grime: f32,
    // 1 for a valley, -1 for a ridge.
    turn: f32,
    count: u32,
};

@group(0) @binding(1) var<uniform> fold: Fold;

@compute @workgroup_size(8, 8)
fn fold_main(@builtin(global_invocation_id) g: vec3<u32>) {
    if (any(g.xy >= area.size)) {
        return;
    }
    let i = g.y * area.size.x + g.x;
    let p = point_of(g.xy);
    var ink = halves(inks[i]);
    let paper = halves(papers[i]);
    var colour = paper.rgb;
    var light = paper.w;
    var crossing = 0.0;
    for (var n = 0u; n < fold.count; n += 1u) {
        if (lines[n].x == lines[n].y) {
            continue;
        }
        let off = across(n, p);
        let end = bell(off.past / 14.0);
        // (The noise moves it by less than 2.)
        if (abs(off.side) > fold.reach * 5.0 + 3.0 || end < 0.01) {
            continue;
        }
        let q = p + f32(n) * 311.0;
        // Not quite straight, as paper folds.
        let d = off.side + 0.9 * fbm(0u, q, 55.0, 3u) + 0.35 * fbm(1u, q, 6.0, 2u);
        let ad = abs(d);
        if (ad > fold.reach * 5.0) {
            continue;
        }
        // The panels either side tilt their own ways, and bend back to flat
        // away from it.
        let normal = vec2<f32>(-off.way.y, off.way.x);
        let uneven = 1.0 + 0.35 * fbm(2u, q, 130.0, 2u);
        let tilt = level_off(d / 0.9) * (0.6 * exp(-ad / fold.reach) + 0.75 * exp(-ad / (fold.reach * 0.09)));
        let shade = fold.turn * tilt * dot(normal, LIGHT) * 0.15 * uneven;
        light *= 1.0 + fold.depth * shade * end;
        // Down the crease itself.
        let patchy = 0.5 + 0.5 * fbm(3u, q, 34.0, 3u);
        let hair = bell(d / 0.85);
        light *= 1.0 - fold.depth * hair * end * select(0.12, 0.30, fold.turn > 0.0) * (0.55 + 0.6 * patchy);
        // Worn: the surface cracked and rubbed off in flakes, the ink gone
        // with it and pale fibre showing.
        let width = fold.wear * (0.8 + 6.0 * patchy * patchy);
        var worn = 0.0;
        if (fold.wear > 0.0 && ad < width * 1.9) {
            let flake = fbm(4u, q, 3.2, 3u) + 0.5 * fbm(5u, q, 11.0, 2u);
            worn = clamp(smoothstep_(-0.12, 0.22, flake + 0.75 - 1.15 * ad / max(width, 0.01)) * (1.0 - smoothstep_(width * 1.2, width * 1.9, ad)) * end, 0.0, 1.0);
            ink *= 1.0 - 0.93 * worn;
            let fibre = 0.93 + 0.1 * fbm(6u, q, 1.6, 2u);
            colour = mix(colour, vec3<f32>(0.93, 0.875, 0.755) * fibre, worn * 0.6);
        }
        // Dirt worked in beside it.
        let dirt = clamp(fold.grime * end * (0.30 * exp(-ad / 3.2) * (0.35 + 0.9 * patchy) + 0.13 * exp(-ad / 17.0) * (0.5 + 0.8 * patchy)) * (1.0 - 0.7 * worn), 0.0, 0.8);
        colour = darker(colour, vec3<f32>(0.42, 0.31, 0.2), dirt);
        if (area.marks == 1u) {
            ink = under(ink, as_ink(vec3<f32>(0.36, 0.26, 0.16), dirt * 0.8));
        }
        crossing += bell(ad / 8.0) * end;
    }
    // Where folds cross, the paper wears right through.
    if (fold.count > 1u && crossing > 1.0) {
        let through = crossing - (2.35 - 0.85 * fold.wear) + 0.22 * fbm(7u, p, 5.0, 3u);
        lefts[i] *= 1.0 - smoothstep_(-0.015, 0.03, through);
        let thin = smoothstep_(-0.25, 0.0, through);
        colour = mix(colour, vec3<f32>(0.9, 0.84, 0.72), 0.5 * thin);
        ink *= 1.0 - 0.8 * thin;
    }
    inks[i] = in_halves(ink);
    papers[i] = in_halves(vec4<f32>(colour, light));
}
