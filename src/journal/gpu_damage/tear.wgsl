// Torn away, or ripped along a line (`damage::Work::tear`). After `fbm.wgsl`,
// `page.wgsl` and `lines.wgsl`, which the rips are.

struct Tear {
    edge: f32,
    peel: f32,
    gap: f32,
    lift: f32,
    // 1 with any outlines, and how many rips.
    outlined: u32,
    rips: u32,
};

@group(0) @binding(1) var<uniform> tear: Tear;
// How far in each pixel is from the outlines, if there are any.
@group(0) @binding(4) var<storage, read> outline: array<f32>;
@group(0) @binding(5) var<storage, read_write> made: array<f32>;

fn inside(i: u32) -> f32 {
    if (tear.outlined == 0u) {
        return -1e30;
    }
    return outline[i];
}

// Above 0 for what's torn away, before the scraps it cuts loose.
@compute @workgroup_size(8, 8)
fn gap_main(@builtin(global_invocation_id) g: vec3<u32>) {
    if (any(g.xy >= area.size)) {
        return;
    }
    let i = g.y * area.size.x + g.x;
    let p = point_of(g.xy);
    let near = inside(i);
    let edged = near > -tear.edge * 2.5 - 8.0;
    // Whether a rip could open this far off: its line's moved by less.
    var close = false;
    for (var n = 0u; n < tear.rips; n += 1u) {
        close = close || along(n, p).x < tear.gap * 0.5 + tear.edge * 4.0 + 2.0;
    }
    var s = -1.0;
    if (edged || close) {
        let wander = fbm(0u, p, 70.0, 4u);
        let jag = fbm(1u, p, 11.0, 3u);
        let fuzz = fbm(2u, p, 1.7, 2u);
        if (edged) {
            s = near + tear.edge * (wander + 0.22 * jag) + 0.7 * fuzz;
        }
        if (close) {
            let q = p + vec2<f32>(wander, fbm(3u, p, 70.0, 4u)) * tear.edge + jag * tear.edge * 0.2;
            for (var n = 0u; n < tear.rips; n += 1u) {
                let off = along(n, q);
                // Open at its start, closing to nothing at its tip.
                let half_gap = tear.gap * 0.5 * pow(max(1.0 - off.y, 0.0), 0.75);
                s = max(s, half_gap - off.x + 0.5 * fuzz * min(half_gap / 1.5, 1.0) - select(0.0, 1.0, off.y >= 1.0));
            }
        }
    }
    made[i] = s;
}

// How far into what's gone each pixel is.
@group(0) @binding(6) var<storage, read> gone: array<f32>;

fn paper_by(g: vec2<u32>, by: vec2<i32>) -> f32 {
    let c = vec2<u32>(clamp(vec2<i32>(g) + by, vec2<i32>(0), vec2<i32>(area.size) - 1));
    return select(1.0, 0.0, gone[c.y * area.size.x + c.x] > 0.0);
}

@compute @workgroup_size(8, 8)
fn tear_main(@builtin(global_invocation_id) g: vec3<u32>) {
    if (any(g.xy >= area.size)) {
        return;
    }
    let i = g.y * area.size.x + g.x;
    let d = max(-gone[i], 0.0);
    if (d > 60.0) {
        return;
    }
    // The edge smoothed over a pixel.
    if (d * area.scale < 3.0) {
        lefts[i] *= (4.0 * paper_by(g.xy, vec2<i32>(0, 0))
            + 2.0 * (paper_by(g.xy, vec2<i32>(1, 0)) + paper_by(g.xy, vec2<i32>(-1, 0)) + paper_by(g.xy, vec2<i32>(0, 1)) + paper_by(g.xy, vec2<i32>(0, -1)))
            + paper_by(g.xy, vec2<i32>(1, 1)) + paper_by(g.xy, vec2<i32>(1, -1)) + paper_by(g.xy, vec2<i32>(-1, 1)) + paper_by(g.xy, vec2<i32>(-1, -1))) / 16.0;
    }
    let p = point_of(g.xy);
    // The top layer peels back unevenly: wide in places, not at all in others.
    var width = tear.peel * clamp(0.42 + 0.95 * fbm(4u, p, 48.0, 3u), 0.05, 1.3);
    // Along a rip it's one side or the other that shows it.
    if (tear.rips > 0u && inside(i) < -60.0 - tear.edge * 3.0) {
        var side = 1e30;
        for (var n = 0u; n < tear.rips; n += 1u) {
            if (lines[n].x != lines[n].y) {
                let its = across(n, p).side;
                side = select(side, its, abs(its) < abs(side));
            }
        }
        if (side < 1e30) {
            width *= select(0.12, 1.0, side * (fbm(9u, p, 170.0, 1u) + 0.12) > 0.0);
        }
    }
    let ragged = width * 0.3 * fbm(5u, p, 7.0, 3u) + 0.6 * fbm(6u, p, 1.5, 2u);
    let inner = d + ragged;
    let bare = 1.0 - smoothstep_(width - 0.5, width + 0.5, inner);
    let paper = halves(papers[i]);
    var colour = paper.rgb;
    if (bare > 0.0) {
        // Pulled fibres, matted every way.
        let angle = fbm(7u, p, 26.0, 2u) * 2.5;
        let c = cos(angle);
        let s = sin(angle);
        let fibre = fbm(8u, vec2<f32>((p.x * c + p.y * s) / 2.0, (p.y * c - p.x * s) / 11.0), 1.0, 3u);
        let pale = 0.955 + 0.075 * fibre - 0.05 * smoothstep_(0.0, max(width, 0.5), d);
        let core = vec3<f32>(0.97, 0.935, 0.845) * pale;
        colour = mix(colour, core, bare * 0.88);
        var ink = halves(inks[i]) * (1.0 - bare * 0.97);
        if (area.marks == 1u) {
            ink = under(ink, as_ink(core * 0.86, bare * 0.5));
        }
        inks[i] = in_halves(ink);
    }
    var light = paper.w;
    // The peeled layer's lip stands over the bare strip.
    if (inner < width) {
        light *= 1.0 - 0.17 * exp((inner - width) / 1.1) * smoothstep_(0.8, 2.5, width);
    }
    // The edge lifts off what's behind it.
    let rise = vec2<f32>(gone[cell_near(p - vec2<f32>(2.5, 0.0))] - gone[cell_near(p + vec2<f32>(2.5, 0.0))],
        gone[cell_near(p - vec2<f32>(0.0, 2.5))] - gone[cell_near(p + vec2<f32>(0.0, 2.5))]);
    let steep = length(rise);
    let toward = select(0.0, dot(rise, LIGHT) / max(steep, 1e-5), steep > 1e-5);
    light *= 1.0 - tear.lift * toward * (0.16 * exp(-d / 5.0) + 0.07 * exp(-d / 24.0));
    papers[i] = in_halves(vec4<f32>(colour, light));
}
