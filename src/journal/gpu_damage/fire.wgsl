// Burnt (`damage::Work::fire`): where it's burnt through, the sparks' holes
// round it, the smoke gone up from it, and what's left. After `fbm.wgsl` and
// `page.wgsl`.

struct Fire {
    edge: f32,
    char_: f32,
    brown: f32,
    pinholes: f32,
    soot: f32,
    curl: f32,
    seed: u32,
    // Pixels along a side of the smoke's blocks.
    block: i32,
    // The first block, and how many across and down.
    blocks: vec4<i32>,
    // What a block of smoke keeps from the one below, and what it takes up
    // where it's burnt.
    keep: f32,
    take: f32,
};

@group(0) @binding(1) var<uniform> fire: Fire;
// How far in each pixel is from the outline.
@group(0) @binding(2) var<storage, read> outline: array<f32>;
@group(0) @binding(3) var<storage, read_write> made: array<f32>;

// How far into what's burnt away each pixel is, before its slivers and scraps
// have gone too.
@compute @workgroup_size(8, 8)
fn hole_main(@builtin(global_invocation_id) g: vec3<u32>) {
    if (any(g.xy >= area.size)) {
        return;
    }
    let i = g.y * area.size.x + g.x;
    let p = point_of(g.xy);
    var s = outline[i];
    if (abs(s) <= fire.edge * 2.0 + 70.0) {
        let warp = vec2<f32>(fbm(0u, p, 120.0, 2u), fbm(1u, p, 120.0, 2u)) * 25.0;
        // Fire eats in round bites that meet in points of paper.
        let bites = abs(fbm(2u, p + warp, 85.0, 2u)) * 1.9 - 0.45;
        let nibbles = abs(fbm(3u, p, 17.0, 3u)) * 1.6 - 0.35;
        s += fire.edge * (bites + 0.15 * nibbles) + 0.4 * fbm(4u, p, 3.0, 2u);
    }
    made[i] = s;
}

const CELL: f32 = 34.0;

// A few sparks' holes, fewer and smaller farther off.
@compute @workgroup_size(8, 8)
fn sparks_main(@builtin(global_invocation_id) g: vec3<u32>) {
    if (any(g.xy >= area.size)) {
        return;
    }
    let i = g.y * area.size.x + g.x;
    var s = -1.0;
    if (-outline[i] <= 150.0) {
        let p = point_of(g.xy);
        let c = vec2<i32>(floor(p / CELL));
        let ragged = 1.0 + 0.5 * fbm(5u, p, 4.5, 2u);
        for (var y = c.y - 1; y <= c.y + 1; y += 1) {
            for (var x = c.x - 1; x <= c.x + 1; x += 1) {
                let site = vec2<f32>(f32(x) + cell_hash(x, y, fire.seed, 0u), f32(y) + cell_hash(x, y, fire.seed, 1u)) * CELL;
                let off = max(-outline[cell_near(site)], 0.0);
                if (cell_hash(x, y, fire.seed, 2u) > 0.22 * fire.pinholes * (1.0 - off / 130.0)) {
                    continue;
                }
                // Mostly pricks, now and then a proper hole.
                let big = cell_hash(x, y, fire.seed, 3u);
                let r = (0.9 + 5.5 * big * big * big) * (1.0 - off / 260.0);
                s = max(s, r * ragged - distance(p, site));
            }
        }
    }
    made[i] = s;
}

// How far into the hole each pixel is, and into a spark's.
@group(0) @binding(4) var<storage, read> hole: array<f32>;
@group(0) @binding(5) var<storage, read> sparks: array<f32>;

fn is_gone(i: u32) -> bool {
    return hole[i] > 0.0 || sparks[i] > 0.0;
}

@group(0) @binding(6) var<storage, read_write> smoke: array<vec2<u32>>;

// Smoke gone up the page from what's gone, gathered up each column of blocks
// from its foot.
@compute @workgroup_size(32)
fn smoke_main(@builtin(global_invocation_id) g: vec3<u32>) {
    if (g.x >= u32(fire.blocks.z)) {
        return;
    }
    let last = vec2<i32>(area.size) - 1;
    let x = clamp((fire.blocks.x + i32(g.x)) * fire.block + fire.block / 2 - area.corner.x, 0, last.x);
    var held = 0.0;
    for (var y = fire.blocks.w - 1; y >= 0; y -= 1) {
        let at = clamp((fire.blocks.y + y) * fire.block + fire.block / 2 - area.corner.y, 0, last.y);
        held = select(held * fire.keep, min(held + fire.take, 1.0), is_gone(u32(at) * area.size.x + u32(x)));
        smoke[u32(y * fire.blocks.z) + g.x] = in_halves(vec4<f32>(held, 0.0, 0.0, 0.0));
    }
}

// The smoke, softened.
@group(0) @binding(7) var<storage, read> soft: array<vec2<u32>>;

fn soot(c: vec2<i32>) -> f32 {
    let at = min(c, fire.blocks.zw - 1);
    return unpack2x16float(soft[u32(at.y * fire.blocks.z + at.x)].x).x;
}

fn soot_at(g: vec2<u32>) -> f32 {
    let most = max(vec2<f32>(fire.blocks.zw) - 1.001, vec2<f32>(0.0));
    let q = clamp((vec2<f32>(vec2<i32>(g) + area.corner) + 0.5) / f32(fire.block) - vec2<f32>(fire.blocks.xy) - 0.5, vec2<f32>(0.0), most);
    let c = vec2<i32>(floor(q));
    let f = fract(q);
    return mix(mix(soot(c), soot(c + vec2<i32>(1, 0)), f.x), mix(soot(c + vec2<i32>(0, 1)), soot(c + vec2<i32>(1, 1)), f.x), f.y);
}

// 1 where there's paper.
fn paper_by(g: vec2<u32>, by: vec2<i32>) -> f32 {
    let c = vec2<u32>(clamp(vec2<i32>(g) + by, vec2<i32>(0), vec2<i32>(area.size) - 1));
    return select(1.0, 0.0, is_gone(c.y * area.size.x + c.x));
}

@compute @workgroup_size(8, 8)
fn fire_main(@builtin(global_invocation_id) g: vec3<u32>) {
    if (any(g.xy >= area.size)) {
        return;
    }
    let i = g.y * area.size.x + g.x;
    let p = point_of(g.xy);
    let d = max(-hole[i], 0.0);
    let spark = max(-sparks[i], 0.0);
    // The edge smoothed over a pixel.
    if (min(d, spark) * area.scale < 3.0) {
        lefts[i] *= (4.0 * paper_by(g.xy, vec2<i32>(0, 0))
            + 2.0 * (paper_by(g.xy, vec2<i32>(1, 0)) + paper_by(g.xy, vec2<i32>(-1, 0)) + paper_by(g.xy, vec2<i32>(0, 1)) + paper_by(g.xy, vec2<i32>(0, -1)))
            + paper_by(g.xy, vec2<i32>(1, 1)) + paper_by(g.xy, vec2<i32>(1, -1)) + paper_by(g.xy, vec2<i32>(-1, 1)) + paper_by(g.xy, vec2<i32>(-1, -1))) / 16.0;
    }
    var smoky = 0.0;
    if (fire.soot > 0.0) {
        let risen = soot_at(g.xy);
        if (risen > 0.0) {
            let wisps = 0.8 + 0.5 * fbm(11u, vec2<f32>(p.x, p.y * 0.4), 90.0, 4u);
            smoky = min(risen * clamp(wisps, 0.0, 1.4) * fire.soot, 0.6);
        }
    }
    if (d > fire.brown * 9.0 + 60.0 && smoky < 0.004 && spark > 40.0) {
        return;
    }
    let broad = fbm(6u, p, 70.0, 3u);
    let fine = fbm(7u, p, 9.0, 3u);
    let grain = fbm(8u, p, 2.2, 2u);
    // The black edge, uneven, crumbling into brown.
    let width = fire.char_ * max(0.75 + 0.75 * fbm(9u, p, 38.0, 3u), 0.12);
    let edge = 1.0 - smoothstep_(width * 0.45, width * 1.35 + 0.6, d + fine * width * 0.45 + grain * 0.8);
    // Browned: dark by the edge, quickly lighter, then a long faint scorch.
    let reach = max(fire.brown * max(1.0 + 0.4 * broad, 0.4), 1e-3);
    let off = max(d - width * 0.6, 0.0);
    let scorch = exp(-off / (reach * 1.9)) * (0.9 + 0.3 * broad);
    // A spark only singes what's round it.
    let spot = max(spark + 0.5 * fine, 0.0);
    let black = max(edge, 1.0 - smoothstep_(0.3, max(1.7 + grain, 0.8), spot));
    let toast = max(exp(-off / (reach * 0.52)) * min(1.0 + 0.22 * fine, 1.0), 0.85 * exp(-spot / 3.2));
    let paper = halves(papers[i]);
    var colour = darker(paper.rgb, vec3<f32>(0.86, 0.70, 0.49), clamp(scorch * 0.95, 0.0, 1.0));
    colour = darker(colour, vec3<f32>(0.36, 0.215, 0.125), clamp(toast * toast * 0.35 + toast * 0.62, 0.0, 1.0));
    // Char, with ash gone grey on its very edge here and there.
    let ash = smoothstep_(0.15, 0.6, fbm(10u, p, 13.0, 3u)) * (1.0 - smoothstep_(0.8, width * 0.5 + 1.6, d));
    let coal = mix(vec3<f32>(0.055, 0.045, 0.04), vec3<f32>(0.46, 0.43, 0.40), clamp(ash * (0.55 + 0.5 * grain), 0.0, 0.85)) * max(1.0 + 0.5 * grain, 0.3);
    colour = mix(colour, coal, black);
    colour = darker(colour, vec3<f32>(0.30, 0.26, 0.22), smoky);
    // Ink goes to rust in the heat, and with the paper in the char.
    let hot = clamp(toast * 0.75, 0.0, 1.0);
    var ink = tint(halves(inks[i]), vec3<f32>(0.27, 0.13, 0.06), hot);
    ink *= (1.0 - 0.35 * clamp(toast, 0.0, 1.0)) * (1.0 - black);
    if (area.marks == 1u) {
        ink = under(ink, as_ink(coal, black));
        ink = under(ink, as_ink(vec3<f32>(0.36, 0.2, 0.09), hot));
        ink = under(ink, as_ink(vec3<f32>(0.55, 0.36, 0.16), clamp(scorch * 0.28, 0.0, 1.0)));
        ink = under(ink, as_ink(vec3<f32>(0.1, 0.09, 0.08), smoky));
    }
    inks[i] = in_halves(ink);
    // The edge curls up, and the paper near it cockles in the heat.
    let curl = exp(-d / 7.0) * 0.34 + exp(-d / 30.0) * 0.10;
    let rise = vec2<f32>(hole[cell_near(p - vec2<f32>(3.0, 0.0))] - hole[cell_near(p + vec2<f32>(3.0, 0.0))],
        hole[cell_near(p - vec2<f32>(0.0, 3.0))] - hole[cell_near(p + vec2<f32>(0.0, 3.0))]);
    let steep = length(rise);
    let toward = select(0.0, dot(rise, LIGHT) / max(steep, 1e-5), steep > 1e-5);
    let buckle = (fbm(12u, p + 8.0, 95.0, 2u) - fbm(12u, p - 8.0, 95.0, 2u)) * exp(-d / 80.0);
    papers[i] = in_halves(vec4<f32>(colour, paper.w * (1.0 + fire.curl * (buckle * 0.16 - curl * toward))));
}
