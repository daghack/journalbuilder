// Fills, drawn in tiles: `fill::raster`, in f32 where that's in f64, so its
// bytes differ by a step here and there. Keep the two in step. After
// `gpu_colour.wgsl`, `passes.wgsl` and `noise.wgsl`.

// Each fill's uniforms (`fills::Laid`), eight vectors, and what goes after
// them: its gradient's stops, two vectors each, where it is and its colour;
// then its noises' tables, sixteen each, its edge's and its texture's three.
@group(0) @binding(0) var<storage, read> fills: array<vec4<u32>>;
// What each tile of a fill has, if it's not all inside: which of its pixels
// are, a row to a word, and then the edges near it.
@group(1) @binding(0) var<storage, read> records: array<vec4<u32>>;
// The paper's grain: its noise's table, then the heights it has, sorted.
@group(1) @binding(1) var<storage, read> paper: array<u32>;

const WIDE: u32 = 8u;
const INSIDE: u32 = 6u;
const PAPER: u32 = 0xffffffffu;
const HEIGHTS: u32 = 4096u;

const LEAF: u32 = 1u;
const WASH: u32 = 2u;

// The fill being drawn: its uniforms.
var<private> origin_ratio: vec4<f32>;
// Its offset, how many pixels a unit is, and its band.
var<private> placed: vec4<f32>;
// How soft its edge is, how ragged in pixels and in units, and its grain.
var<private> laid: vec4<f32>;
// How worn it is, its texture, its seed, and how many stops it has.
var<private> look: vec4<u32>;
// Where the rest is.
var<private> stops: u32;
var<private> ragged_table: u32;
var<private> texture_tables: u32;

fn permuted(table: u32, i: u32) -> u32 {
    let word = i >> 2u;
    var four = 0u;
    if (table == PAPER) {
        four = paper[word];
    } else {
        four = fills[table + (word >> 2u)][word & 3u];
    }
    return (four >> (8u * (i & 3u))) & 0xffu;
}

// One of the sizes of noise `fill::octaves` adds up, before its weight.
fn octave(table: u32, at: vec2<f32>, size: f32, number: f32) -> f32 {
    let q = at / max(size, 0.05);
    let shift = 37.1 * number;
    return 1.6 * perlin(table, vec2<f32>(q.x + shift, q.y - shift));
}

fn to_segment(q: vec2<f32>, a: vec2<f32>, b: vec2<f32>) -> f32 {
    let ab = b - a;
    let t = clamp(dot(q - a, ab) / max(dot(ab, ab), 1e-12), 0.0, 1.0);
    return distance(q, a + ab * t);
}

fn hash(x: i32, y: i32) -> u32 {
    var h = (bitcast<u32>(x) * 0x8da6b343u) ^ (bitcast<u32>(y) * 0xd8163841u) ^ 0x9a1eu;
    h ^= h >> 13u;
    h *= 0x5bd1e995u;
    return h ^ (h >> 15u);
}

// Where in its cell a hash puts a point.
fn scattered(h: u32) -> vec2<f32> {
    return vec2<f32>(f32(h & 0xffffu), f32(h >> 16u)) / 65536.0;
}

// How high the paper's grain stands somewhere, from 0 to 1.
fn tooth(at: vec2<f32>) -> f32 {
    let q = at / 2.6;
    let c = floor(q);
    var nearest = 1e30;
    for (var dy = -1; dy <= 1; dy += 1) {
        for (var dx = -1; dx <= 1; dx += 1) {
            let pit = vec2<f32>(f32(dx), f32(dy)) + scattered(hash(i32(c.x) + dx, i32(c.y) + dy));
            let off = q - c - pit;
            nearest = min(nearest, dot(off, off));
        }
    }
    let height = 0.6 * sqrt(nearest) + (0.25 * octave(PAPER, at, 1.3, 0.0) + 0.15 * octave(PAPER, at, 0.6, 1.0)) / 1.6;
    // How many of those it has are lower.
    var low = 0u;
    var high = HEIGHTS;
    while (low < high) {
        let half = (low + high) / 2u;
        if (bitcast<f32>(paper[64u + half]) < height) {
            low = half + 1u;
        } else {
            high = half;
        }
    }
    return f32(low) / f32(HEIGHTS);
}

// The facet somewhere lies in, of those scattered so far apart: how it's
// tilted, and how far it is from the next one's edge.
fn facet(at: vec2<f32>, size: f32, salt: u32) -> vec2<f32> {
    let q = at / size;
    let c = floor(q);
    var first = 1e30;
    var second = 1e30;
    var nearest = 0u;
    for (var dy = -1; dy <= 1; dy += 1) {
        for (var dx = -1; dx <= 1; dx += 1) {
            var h = hash(i32(c.x) + dx, i32(c.y) + dy) ^ (look.z * 0x9e3779b9u) ^ salt;
            h ^= (h >> 16u) * 0x7feb352du;
            let d = distance(q - c, vec2<f32>(f32(dx), f32(dy)) + scattered(h));
            if (d < first) {
                second = first;
                first = d;
                nearest = h;
            } else if (d < second) {
                second = d;
            }
        }
    }
    return vec2<f32>(f32((nearest * 0x2c1b3c6du) >> 8u) / 16777216.0 * 2.0 - 1.0, second - first);
}

// Metal leaf (`Textured::leaf`) somewhere so deep in from its edge: its
// colour, and how much of it's there.
fn leaf(at: vec2<f32>, depth: f32, rgb: vec3<f32>) -> vec4<f32> {
    let broad = texture_tables;
    let patches = broad + 16u;
    let fine = patches + 16u;
    let big = facet(at, 12.0 * 1.6, 0x0b16u).x;
    let small = facet(at, 12.0 * 0.55, 0x5a11u);
    let fold = 1.0 - smoothstep_(0.0, 0.06, small.y);
    let sheen = 0.6 * octave(broad, at, 55.0, 0.0) + 0.4 * octave(broad, at, 55.0 * 0.4, 1.0);
    let wrinkle = octave(fine, at, 3.0, 0.0);
    var shade = 0.42 * sheen + 0.2 * big + 0.13 * small.x + 0.04 * wrinkle - 0.06 * fold;
    if (shade > 0.2) {
        shade += (shade - 0.2) * 0.9;
    }
    shade -= 0.35 * exp(-depth / 1.2);
    var there = 1.0;
    let wear = bitcast<f32>(look.x);
    if (wear > 0.0) {
        if (fold > 0.6 && octave(patches, at, 55.0 / 3.0, 0.0) > 1.0 - 1.4 * wear) {
            shade = -0.75;
        }
        let lost = 0.7 * octave(patches, at + 311.0, 9.0, 0.0) + 0.3 * octave(patches, at + 311.0, 9.0 * 0.4, 1.0) + 0.6 * exp(-depth / 2.5);
        let threshold = 1.25 - 0.85 * wear;
        there = 1.0 - smoothstep_(threshold - 0.04, threshold + 0.04, lost);
    }
    shade = clamp(shade, -0.85, 0.75);
    if (shade >= 0.0) {
        return vec4<f32>(rgb + (1.0 - rgb) * shade * 0.85, there);
    }
    return vec4<f32>(rgb * max(1.0 + shade * vec3<f32>(0.75, 0.9, 1.1), vec3<f32>(0.05)), there);
}

// A watercolour wash (`Textured::wash`), the same, on paper so high there.
fn wash(at: vec2<f32>, depth: f32, height: f32, rgb: vec3<f32>) -> vec4<f32> {
    let broad = texture_tables;
    let patches = broad + 16u;
    let fine = patches + 16u;
    var density = 1.0 + 0.7 * exp(-depth / 1.4) + 0.25 * exp(-depth / 5.0);
    density *= 1.0 + 0.4 * octave(fine, at + 517.0, 160.0, 0.0);
    density *= 1.0 + 0.35 * (0.55 * octave(broad, at, 55.0, 0.0) + 0.3 * octave(broad, at, 55.0 * 0.35, 1.0) + 0.15 * octave(broad, at, 55.0 * 0.12, 2.0));
    let bloom = 0.65 * octave(patches, at, 40.0, 0.0) + 0.35 * octave(patches, at, 40.0 * 0.35, 1.0);
    if (bloom > 0.4) {
        density *= 0.8;
    }
    let stopped = (bloom - 0.4) / 0.03;
    density *= 1.0 + 0.45 * exp(-stopped * stopped);
    density *= 0.85 + 0.3 * (1.0 - height);
    let drift = 0.07 * octave(fine, at, 160.0, 0.0);
    return vec4<f32>(rgb * vec3<f32>(1.0 + drift, 1.0, 1.0 - drift), max(density, 0.0));
}

// Get ready to draw a fill.
fn take_up(fill: u32) {
    let first = WIDE * fill;
    origin_ratio = bitcast<vec4<f32>>(fills[first]);
    placed = bitcast<vec4<f32>>(fills[first + 1u]);
    laid = bitcast<vec4<f32>>(fills[first + 2u]);
    look = fills[first + 3u];
    stops = first + WIDE;
    ragged_table = stops + 2u * look.w;
    texture_tables = ragged_table + select(0u, 16u, laid.z > 0.0);
}

// Its colour somewhere in its shape's own place.
fn colour_at(at: vec2<f32>) -> vec4<f32> {
    if (look.w == 0u) {
        return bitcast<vec4<f32>>(fills[stops - 1u]);
    }
    let m = bitcast<vec4<f32>>(fills[stops - 4u]);
    let to = fills[stops - 3u];
    let across = m.xy * at.x + m.zw * at.y + bitcast<vec2<f32>>(to.xy);
    let t = clamp(select(across.x, length(across), to.z != 0u), 0.0, 1.0);
    var next = look.w - 1u;
    for (var i = 0u; i < look.w; i += 1u) {
        if (bitcast<f32>(fills[stops + 2u * i].x) >= t) {
            next = i;
            break;
        }
    }
    var colour = bitcast<vec4<f32>>(fills[stops + 2u * next + 1u]);
    if (next > 0u) {
        let a = bitcast<f32>(fills[stops + 2u * next - 2u].x);
        let b = bitcast<f32>(fills[stops + 2u * next].x);
        let before = bitcast<vec4<f32>>(fills[stops + 2u * next - 1u]);
        colour = before + (colour - before) * select(1.0, (t - a) / (b - a), b > a);
    }
    return shifted(colour, bitcast<vec4<f32>>(fills[stops - 2u]).xyz);
}

// What's laid on a pixel by the fill taken up, `entry` its tile's.
fn fill_ink(entry: vec4<u32>, px: vec2<u32>) -> u32 {
    let q = vec2<f32>(px) + 0.5;
    let band = placed.w;
    // How far it is from the edge, in pixels: below 0 inside.
    var from_edge = -band;
    if (entry.z > 0u) {
        let own = px % 24u;
        let inside = ((records[entry.y + (own.y >> 2u)][own.y & 3u] >> own.x) & 1u) != 0u;
        var nearest = band;
        for (var i = entry.y + INSIDE; i < entry.y + entry.z; i += 1u) {
            let edge = bitcast<vec4<f32>>(records[i]);
            nearest = min(nearest, to_segment(q, edge.xy, edge.zw));
        }
        from_edge = select(nearest, -nearest, inside);
    }
    let on_canvas = origin_ratio.xy + q / origin_ratio.zw;
    let at = on_canvas - placed.xy;
    if (laid.z > 0.0 && abs(from_edge) < band) {
        let wander = 0.55 * octave(ragged_table, at, 4.0 * laid.z, 0.0) + 0.3 * octave(ragged_table, at, 1.6 * laid.z, 1.0) + 0.15 * octave(ragged_table, at, 0.6 * laid.z, 2.0);
        from_edge += laid.y * wander;
    }
    var there = clamp(0.5 - from_edge, 0.0, 1.0);
    if (laid.x > 0.0) {
        there = smoothstep_(laid.x * 0.5, -laid.x * 0.5, from_edge);
    }
    if (there <= 0.0) {
        return 0u;
    }
    let grain = laid.w;
    var height = 0.5;
    if (grain > 0.0 || look.y == WASH) {
        height = tooth(on_canvas);
    }
    if (grain > 0.0) {
        there *= smoothstep_(grain - 0.05, grain + 0.05, height);
        if (there <= 0.0) {
            return 0u;
        }
    }
    var colour = colour_at(at);
    if (look.y != 0u) {
        let depth = max(-from_edge / placed.z, 0.0);
        var made: vec4<f32>;
        if (look.y == LEAF) {
            made = leaf(at, depth, colour.rgb);
        } else {
            made = wash(at, depth, height, colour.rgb);
        }
        colour = vec4<f32>(made.rgb, colour.a * made.a);
    }
    let ink = clamp(vec4<f32>(colour.rgb, colour.a * there), vec4<f32>(0.0), vec4<f32>(1.0)) * 255.0;
    return pack(vec4<u32>(to_byte(ink.x), to_byte(ink.y), to_byte(ink.z), to_byte(ink.w)));
}

@compute @workgroup_size(24, 8)
fn tiles_main(@builtin(workgroup_id) wg: vec3<u32>, @builtin(local_invocation_id) lid: vec3<u32>) {
    // A tile takes three workgroups, one above another.
    let n = wg.x / 3u + wg.y * job.across;
    if (n >= job.tiles) {
        return;
    }
    let tile = data[job.first + n];
    let px = vec2<u32>(tile.x & 0xffffu, tile.x >> 16u) * 24u + vec2<u32>(lid.x, wg.x % 3u * 8u + lid.y);
    if (any(px >= job.size)) {
        return;
    }
    let at = px.y * job.size.x + px.x;
    let page_was = page[at];
    var page_now = page_was;
    var pass_now = tile.w >> PASS_SHIFT;
    var ink = 0u;
    if ((tile.w & CONTINUES) != 0u) {
        ink = waiting[at];
    }
    let first = job.entries + tile.y;
    for (var e = first; e < first + tile.z; e += 1u) {
        let entry = data[e];
        let stroke = data[job.strokes + entry.x];
        if (stroke.y != pass_now) {
            page_now = pass_laid(pass_now, ink, page_now, px);
            ink = 0u;
            pass_now = stroke.y;
        }
        take_up(stroke.x);
        let more = fill_ink(entry, px);
        if (more >= 0xff000000u || ink == 0u) {
            ink = select(ink, more, more >= 0x01000000u);
        } else if (more >= 0x01000000u) {
            ink = pack(over(vec4<u32>(bytes(more)), vec4<u32>(bytes(ink))));
        }
    }
    if ((tile.w & CLOSES) != 0u) {
        page_now = pass_laid(pass_now, ink, page_now, px);
        if ((tile.w & CLEARS) != 0u) {
            waiting[at] = 0u;
        }
    } else {
        waiting[at] = ink;
    }
    if (page_now != page_was) {
        page[at] = page_now;
    }
}
