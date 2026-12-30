// Worn as old print is (`damage::Work::wear`). After `fbm.wgsl` and
// `page.wgsl`.

struct Wear {
    wear: f32,
    contrast: f32,
    scatter: f32,
    seed: u32,
};

@group(0) @binding(1) var<uniform> wear: Wear;
// How much ink is near each pixel, for toner to scatter from.
@group(0) @binding(2) var<storage, read_write> made: array<f32>;
@group(0) @binding(3) var<storage, read> near: array<f32>;

// How far from the ink its scattered toner lands, at most.
const SCATTER: f32 = 7.0;

fn alpha(i: u32) -> f32 {
    return unpack2x16float(inks[i].y).y;
}

@compute @workgroup_size(8, 8)
fn near_main(@builtin(global_invocation_id) g: vec3<u32>) {
    if (any(g.xy >= area.size)) {
        return;
    }
    let i = g.y * area.size.x + g.x;
    let p = point_of(g.xy);
    var most = alpha(i);
    for (var k = 0u; k < 8u; k += 1u) {
        let a = f32(k) * 0.78539816;
        let way = vec2<f32>(cos(a), sin(a)) * SCATTER;
        most = max(most, max(alpha(cell_near(p + way * 0.4)) * 0.8, alpha(cell_near(p + way)) * 0.2));
    }
    made[i] = min(most, 1.0);
}

const CELL: f32 = 3.2;

@compute @workgroup_size(8, 8)
fn wear_main(@builtin(global_invocation_id) g: vec3<u32>) {
    if (any(g.xy >= area.size)) {
        return;
    }
    let i = g.y * area.size.x + g.x;
    let p = point_of(g.xy);
    var ink = halves(inks[i]);
    let a = ink.a;
    if (a > 0.0) {
        // Its edges roughened, faint ink dropping out and the rest going
        // solid.
        let rough = clamp(a + 0.6 * wear.wear * fbm(2u, p, 1.1, 2u) * 4.0 * a * (1.0 - a), 0.0, 1.0);
        let pushed = mix(rough, smoothstep_(0.3, 0.6, rough), min(wear.contrast, 1.0));
        // The paper showing through, in fine specks, more in places.
        let speck = fbm(0u, p, 1.2, 2u) + 0.25 * fbm(1u, p, 45.0, 3u);
        let threshold = 1.4 - 1.15 * min(wear.wear, 1.0);
        ink *= pushed * (1.0 - smoothstep_(threshold - 0.08, threshold + 0.08, speck)) / a;
    }
    if (wear.scatter > 0.0) {
        let much = near[i];
        if (much > 0.0) {
            // Toner landing near the ink, in dots.
            let c = vec2<i32>(floor(p / CELL));
            var dot_ = 0.0;
            for (var y = c.y - 1; y <= c.y + 1; y += 1) {
                for (var x = c.x - 1; x <= c.x + 1; x += 1) {
                    if (cell_hash(x, y, wear.seed, 0u) > 0.3 * wear.scatter * much) {
                        continue;
                    }
                    let site = vec2<f32>(f32(x) + cell_hash(x, y, wear.seed, 1u), f32(y) + cell_hash(x, y, wear.seed, 2u)) * CELL;
                    let big = cell_hash(x, y, wear.seed, 3u);
                    let r = 0.3 + 0.6 * big * big;
                    dot_ = max(dot_, smoothstep_(r + 0.35, r - 0.2, distance(p, site)));
                }
            }
            ink = under(ink, as_ink(vec3<f32>(0.1, 0.095, 0.09), dot_ * 0.9));
        }
    }
    inks[i] = in_halves(ink);
}
