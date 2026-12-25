// Dabs laid the quick way: after a brush's own functions, what `quick.rs`
// makes of the way it lays a dab, and `run.wgsl`.
//
// A thread has a cell of three by three of the render's pixels. It gets a
// stroke's dabs in runs, works out which of a run's reach its cell, and lays
// each of those on all nine at once as Darkly would, rounding to eight bits.

// The bumps round a tip's edge, for each seed there is
// (`quick::Outline::baked`).
@group(1) @binding(1) var<storage, read> bumps: array<vec4<u32>>;

const TAU: f32 = 6.283185307179586;

// Where a cell's samples are from its middle one, across and down.
const ACROSS_CELL: vec3<f32> = vec3<f32>(-1.0, 0.0, 1.0);

// What of a dab lands on each of a cell's samples, a row at a time.
var<private> cover_0: vec3<f32>;
var<private> cover_1: vec3<f32>;
var<private> cover_2: vec3<f32>;

// `eval::prng_f32`.
fn random_number(seed: u32, index: u32) -> f32 {
    var h = seed + index * 2654435761u;
    h ^= h >> 16u;
    h *= 0x45d9f3bu;
    h ^= h >> 16u;
    h *= 0x45d9f3bu;
    h ^= h >> 16u;
    return f32(h & 0x00ffffffu) / 16777216.0;
}

// How far out a bumpy tip's edge is some way round it, from -1 to 1, and how
// much more by the next of the turns there are.
fn bump(seed: f32, turn: f32) -> vec2<f32> {
    let t = (turn - floor(turn)) * f32(TURNS);
    let i = min(u32(t), TURNS - 1u);
    let at = (u32(seed) % SEEDS) * TURNS + i;
    let f = t - f32(i);
    if (CURVED) {
        let c = bitcast<vec4<f32>>(bumps[at]);
        return vec2<f32>(c.x + f * (c.y + f * (c.z + f * c.w)), c.y + f * (2.0 * c.z + f * 3.0 * c.w));
    }
    let ends = unpack2x16snorm(bumps[at >> 2u][at & 3u]);
    return vec2<f32>(mix(ends.x, ends.y, f), ends.y - ends.x);
}

// `shape_coverage` for three samples: where they are along the tip's own
// axes, in its radii, how far out its edge is there before it's made an
// oval, and how fast that changes going round.
fn edge(x: vec3<f32>, y: vec3<f32>, out: vec3<f32>, slope: vec3<f32>, band: f32) -> vec3<f32> {
    let far = sqrt(x * x + y * y);
    var inside: vec3<f32>;
    if (OVAL) {
        let squash = max(x * x * STRETCH + y * y, vec3<f32>(1e-12));
        let lean = slope + x * y * (STRETCH - 1.0) / squash;
        inside = far * (out * inverseSqrt(squash) - 1.0) * inverseSqrt(1.0 + lean * lean);
    } else if (BUMPY) {
        inside = (out - far) * inverseSqrt(1.0 + slope * slope);
    } else {
        inside = 1.0 - far;
    }
    let t = clamp(inside / band, vec3<f32>(0.0), vec3<f32>(1.0));
    return t * t * (3.0 - 2.0 * t);
}

// What of a dab lands on each of a cell's samples, with its middle one
// `local` from the dab's.
fn cover(tip: ShapeParams, band: f32, local: vec2<f32>, inverse_radius: f32) {
    // (A hair off, as there's no way round from the very middle.)
    let c = TIP_COS * inverse_radius;
    let s = TIP_SIN * inverse_radius;
    let x = (local.x + 1e-6) * c + local.y * s + ACROSS_CELL * c;
    let y = local.y * c - local.x * s - ACROSS_CELL * s;
    if (!BUMPY) {
        cover_0 = edge(x - s, y - c, vec3<f32>(1.0), vec3<f32>(0.0), band);
        cover_1 = edge(x, y, vec3<f32>(1.0), vec3<f32>(0.0), band);
        cover_2 = edge(x + s, y + c, vec3<f32>(1.0), vec3<f32>(0.0), band);
        return;
    }
    // How far the tip's turned round, but for an oval, whose axes are.
    let turned = select(tip.rotation, 0.0, OVAL);
    cover_0 = bumpy_edge(tip, turned, x - s, y - c, band);
    cover_1 = bumpy_edge(tip, turned, x, y, band);
    cover_2 = bumpy_edge(tip, turned, x + s, y + c, band);
}

// `edge` with where a bumpy tip's edge is worked out for each sample.
fn bumpy_edge(tip: ShapeParams, turned: f32, x: vec3<f32>, y: vec3<f32>, band: f32) -> vec3<f32> {
    let turn = (atan2(y, x) - turned) / TAU;
    let a = bump(tip.seed, turn.x);
    let b = bump(tip.seed, turn.y);
    let c = bump(tip.seed, turn.z);
    let out = 1.0 + tip.amplitude * vec3<f32>(a.x, b.x, c.x);
    let slope = tip.amplitude * vec3<f32>(a.y, b.y, c.y) * (f32(TURNS) / TAU) / out;
    return edge(x, y, out, slope, band);
}

// Whether any of a dab is on a place.
fn is_on(d: DabRecord, place: vec2<f32>) -> bool {
    let local = (place - d.pos + vec2<f32>(1e-6, 0.0)) * d.inv_radius_target_px;
    let x = local.x * TIP_COS + local.y * TIP_SIN;
    let y = local.y * TIP_COS - local.x * TIP_SIN;
    var out = 1.0;
    if (BUMPY) {
        let tip = dab_tip(d);
        out += tip.amplitude * bump(tip.seed, (atan2(y, x) - select(tip.rotation, 0.0, OVAL)) / TAU).x;
    }
    return x * x * STRETCH + y * y < out * out;
}

// Dab `k` of a run.
fn dab_of(run: Run, k: f32) -> DabRecord {
    return dab_record(run, run.first + u32(k), run.at + run.step * k, run.radius + run.grows * k, run.pressure + run.presses * k);
}

// The first and last of a run's dabs that reach a cell; none do if the first
// is after the last.
fn reaching(run: Run, middle: vec2<f32>) -> vec2<f32> {
    // Along the tip's axes, stretched so it's round.
    let away = middle - run.at;
    let o = vec2<f32>(dot(away, vec2<f32>(TIP_COS, TIP_SIN)) * LONGER, dot(away, vec2<f32>(-(TIP_SIN), TIP_COS)));
    let d = vec2<f32>(dot(run.step, vec2<f32>(TIP_COS, TIP_SIN)) * LONGER, dot(run.step, vec2<f32>(-(TIP_SIN), TIP_COS)));
    let last = f32(run.count - 1u);
    let reach = max(run.radius, run.radius + run.grows * last) * REACH + 1.4143 * LONGER;
    let dd = max(dot(d, d), 1e-6);
    let nearest = dot(o, d) / dd;
    let off = o - d * nearest;
    let room = reach * reach - dot(off, off);
    if (room <= 0.0) {
        return vec2<f32>(1.0, 0.0);
    }
    let half = sqrt(room / dd);
    return vec2<f32>(max(ceil(nearest - half), 0.0), min(floor(nearest + half), last));
}

// A stroke's own ink, out of 255: its build-up and its wash.
var<private> build_0: vec3<f32>;
var<private> build_1: vec3<f32>;
var<private> build_2: vec3<f32>;
var<private> wash_0: vec3<f32>;
var<private> wash_1: vec3<f32>;
var<private> wash_2: vec3<f32>;

// Its colour, times its alpha, as its dabs build it up, if it's `TINTED`: if
// that changes from dab to dab, or the brush is so soft that a dab adds less
// than the eighth bit of a colour, and Darkly's rounding darkens it. It's
// the middle sample's, but for a brush that's `VARIED`, whose colour goes by
// where in the stroke it is: each sample of that has its own.
var<private> tint: array<vec4<f32>, 9>;

// The colour of each sample of the stroke just drawn, or only of the first
// if they're all the same.
var<private> colours: array<vec3<f32>, 9>;

// Where a cell's samples are from its middle one, in the order of its rows.
fn off_middle(i: u32) -> vec2<f32> {
    return vec2<f32>(f32(i % 3u), f32(i / 3u)) - 1.0;
}

fn find_colours(middle: vec2<f32>) {
    for (var i = 0u; i < select(1u, 9u, VARIED); i += 1u) {
        if (TINTED && tint[i].a > 0.0) {
            colours[i] = tint[i].rgb / tint[i].a;
        } else {
            colours[i] = stroke_colour(middle + select(vec2<f32>(0.0), off_middle(i), VARIED)).rgb;
        }
    }
}

// Those of a row, or of all three if they're the same: the reds, the greens
// and the blues.
fn row_colours(row: u32) -> mat3x3<f32> {
    let i = select(0u, 3u * row, VARIED);
    let next = select(0u, 1u, VARIED);
    return transpose(mat3x3<f32>(colours[i], colours[i + next], colours[i + 2u * next]));
}

// Build up the colour of sample `i`, with so much of a dab there.
fn add_tint(i: u32, at: vec2<f32>, tip: f32, a: f32) {
    tint[i] = floor(tint[i] + (vec4<f32>(dab_colour(at, tip).rgb, 1.0) * 255.0 - tint[i]) * a + 0.5);
}

fn add_tints(row: u32, at: vec2<f32>, tip: vec3<f32>, a: vec3<f32>) {
    add_tint(3u * row, at - vec2<f32>(1.0, 0.0), tip.x, a.x);
    add_tint(3u * row + 1u, at, tip.y, a.y);
    add_tint(3u * row + 2u, at + vec2<f32>(1.0, 0.0), tip.z, a.z);
}

// The paper's grain at each sample, if how much of a dab shows goes by it.
var<private> grain_0: vec3<f32>;
var<private> grain_1: vec3<f32>;
var<private> grain_2: vec3<f32>;

fn grain_row(d: DabRecord, at: vec2<f32>) -> vec3<f32> {
    return vec3<f32>(grain(d, at - vec2<f32>(1.0, 0.0)), grain(d, at), grain(d, at + vec2<f32>(1.0, 0.0)));
}

// How much of a dab shows on a row of samples.
fn row_shows(d: DabRecord, tip: vec3<f32>, paper: vec3<f32>) -> vec3<f32> {
    return vec3<f32>(dab_shows(d, tip.x, paper.x), dab_shows(d, tip.y, paper.y), dab_shows(d, tip.z, paper.z));
}

// Darkly's `source_over.wgsl`: ink times its alpha, over straight alpha.
fn ink_over(ink: vec4<f32>, under: vec4<f32>) -> vec4<f32> {
    let a = ink.a + under.a * (1.0 - ink.a);
    return vec4<f32>((ink.rgb + (1.0 - ink.a) * under.a * under.rgb) / max(a, 1e-6), a);
}

// Ink as eight bits hold it, rounded as the GPU rounds a colour it stores in
// a texture. (Any other way now and then comes to one more or less, and
// washes over washes come out another colour for it.)
fn eight_bits(ink: vec4<f32>) -> vec4<f32> {
    return unpack4x8unorm(pack4x8unorm(ink));
}

// Build a dab up on ink, out of 255 (`accumulate_build`), as eight bits hold
// it.
fn built(ink: vec3<f32>, dab: vec3<f32>) -> vec3<f32> {
    return floor(ink + dab * (255.0 - ink) + 0.5);
}

fn least(a: vec3<f32>, b: vec3<f32>, c: vec3<f32>) -> f32 {
    let m = min(min(a, b), c);
    return min(min(m.x, m.y), m.z);
}

fn most(a: vec3<f32>, b: vec3<f32>, c: vec3<f32>) -> f32 {
    let m = max(max(a, b), c);
    return max(max(m.x, m.y), m.z);
}

// Draw a stroke by itself, on the cell around `middle`, from the runs of its
// entries from `from_` up to `to`. Gives back whether any of it's there.
fn stroke_drawn(from_: u32, to: u32, middle: vec2<f32>) -> bool {
    build_0 = vec3<f32>(0.0);
    build_1 = build_0;
    build_2 = build_0;
    wash_0 = build_0;
    wash_1 = build_0;
    wash_2 = build_0;
    if (TINTED) {
        tint = array<vec4<f32>, 9>();
    }
    var any = false;
    let colour = stroke_colour(middle);
    for (var e = from_; e < to; e += 1u) {
        let entry = data[e];
        for (var r = entry.y; r < entry.y + entry.z; r += 1u) {
            let run = runs[r];
            let reached = reaching(run, middle);
            for (var k = reached.x; k <= reached.y; k += 1.0) {
                let d = dab_of(run, k);
                cover(dab_tip(d), dab_band(d), middle - d.pos, d.inv_radius_target_px);
                let tip_0 = cover_0;
                let tip_1 = cover_1;
                let tip_2 = cover_2;
                if (GRAINY) {
                    if (!any) {
                        grain_0 = grain_row(d, middle - vec2<f32>(0.0, 1.0));
                        grain_1 = grain_row(d, middle);
                        grain_2 = grain_row(d, middle + vec2<f32>(0.0, 1.0));
                    }
                    cover_0 = row_shows(d, cover_0, grain_0);
                    cover_1 = row_shows(d, cover_1, grain_1);
                    cover_2 = row_shows(d, cover_2, grain_2);
                }
                any = true;
                if (WASHES) {
                    // For one colour, Darkly's wash is the most any dab lays.
                    let flow = dab_wash(d) * colour.a * 255.0;
                    wash_0 = max(wash_0, floor(cover_0 * flow + 0.5));
                    wash_1 = max(wash_1, floor(cover_1 * flow + 0.5));
                    wash_2 = max(wash_2, floor(cover_2 * flow + 0.5));
                }
                if (BUILDS) {
                    let flow = dab_build(d) * colour.a;
                    build_0 = built(build_0, cover_0 * flow);
                    build_1 = built(build_1, cover_1 * flow);
                    build_2 = built(build_2, cover_2 * flow);
                    if (TINTED && VARIED) {
                        add_tints(0u, middle - vec2<f32>(0.0, 1.0), tip_0, cover_0 * flow);
                        add_tints(1u, middle, tip_1, cover_1 * flow);
                        add_tints(2u, middle + vec2<f32>(0.0, 1.0), tip_2, cover_2 * flow);
                    } else if (TINTED) {
                        add_tint(0u, middle, tip_1.y, cover_1.y * flow);
                    } else if (!WASHES && least(build_0, build_1, build_2) > 253.5) {
                        return true;
                    }
                }
            }
        }
    }
    return any;
}

// The ink of a cell's samples, coloured by its pass's gradient, out of
// 255.
var<private> coloured: array<vec4<f32>, 9>;

// How far off, squared, the nearest of a pass's points is from each sample,
// and which it is.
var<private> off_0: vec3<f32>;
var<private> off_1: vec3<f32>;
var<private> off_2: vec3<f32>;
var<private> nearest_0: vec3<i32>;
var<private> nearest_1: vec3<i32>;
var<private> nearest_2: vec3<i32>;

// `near` for a cell's samples all at once, but for those `off` nothing
// already.
fn near_cell(middle: vec2<f32>) {
    let across = p.ratio_cell.z;
    let c = vec2<i32>(floor(middle / across));
    nearest_0 = vec3<i32>(-1);
    nearest_1 = nearest_0;
    nearest_2 = nearest_0;
    // The farthest of the nearest, from the middle.
    var most_off = sqrt(most(off_0, off_1, off_2)) + 1.5;
    for (var ring = 0; ring < p.grid.z; ring += 1) {
        if (most_off < (f32(ring) - 1.0) * across) {
            break;
        }
        for (var dx = -ring; dx <= ring; dx += 1) {
            for (var dy = -ring; dy <= ring; dy += 1) {
                if (abs(dx) != ring && abs(dy) != ring) {
                    // Past the ones inside the ring.
                    dy = ring - 1;
                    continue;
                }
                let at = c + vec2<i32>(dx, dy);
                if (cell_distance(at, middle) > most_off) {
                    continue;
                }
                let here = cell_points(at);
                if (here.x == here.y) {
                    continue;
                }
                for (var i = here.x; i < here.y; i += 1u) {
                    let from_ = point(2u * i).xy - middle;
                    let x = from_.x - ACROSS_CELL;
                    let y = from_.y - ACROSS_CELL;
                    let row = x * x;
                    let new_0 = row + y.x * y.x;
                    let new_1 = row + y.y * y.y;
                    let new_2 = row + y.z * y.z;
                    nearest_0 = select(nearest_0, vec3<i32>(i32(i)), new_0 < off_0);
                    nearest_1 = select(nearest_1, vec3<i32>(i32(i)), new_1 < off_1);
                    nearest_2 = select(nearest_2, vec3<i32>(i32(i)), new_2 < off_2);
                    off_0 = min(off_0, new_0);
                    off_1 = min(off_1, new_1);
                    off_2 = min(off_2, new_2);
                }
                most_off = sqrt(most(off_0, off_1, off_2)) + 1.5;
            }
        }
    }
}

// Colour a cell's ink, as eight bits hold it, for the pass it's of. (Samples
// with none keep none, and don't take any looking up.)
fn colour_cell(pass_: u32, ink: array<u32, 9>, corner: vec2<u32>) {
    var inks = ink;
    var any_ink = 0u;
    for (var i = 0u; i < 9u; i += 1u) {
        any_ink |= inks[i];
        coloured[i] = bytes(inks[i]);
    }
    if (any_ink == 0u || !pass_colours(pass_)) {
        return;
    }
    if (p.b.z != 0u) {
        let far = vec3<f32>(1e12);
        off_0 = select(vec3<f32>(0.0), far, vec3<bool>(inks[0] != 0u, inks[1] != 0u, inks[2] != 0u));
        off_1 = select(vec3<f32>(0.0), far, vec3<bool>(inks[3] != 0u, inks[4] != 0u, inks[5] != 0u));
        off_2 = select(vec3<f32>(0.0), far, vec3<bool>(inks[6] != 0u, inks[7] != 0u, inks[8] != 0u));
        near_cell(vec2<f32>(corner) + 1.5);
    } else {
        nearest_0 = vec3<i32>(-1);
        nearest_1 = nearest_0;
        nearest_2 = nearest_0;
    }
    let nearest = array<i32, 9>(
        nearest_0.x, nearest_0.y, nearest_0.z,
        nearest_1.x, nearest_1.y, nearest_1.z,
        nearest_2.x, nearest_2.y, nearest_2.z,
    );
    for (var i = 0u; i < 9u; i += 1u) {
        if (inks[i] != 0u) {
            let centre = vec2<f32>(corner + vec2<u32>(i % 3u, i / 3u)) + 0.5;
            coloured[i] = vec4<f32>(coloured_from(coloured[i], nearest[i], centre));
        }
    }
}
