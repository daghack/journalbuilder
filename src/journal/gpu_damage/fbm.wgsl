// The noise an effect is made from (`water::Noise`): sixteen layers, each a
// permutation table of 256. After `noise.wgsl`.

@group(0) @binding(0) var<uniform> tables: array<vec4<u32>, 1024>;

fn permuted(table: u32, i: u32) -> u32 {
    let k = table * 256u + i;
    return tables[k >> 2u][k & 3u];
}

// Fractal noise of `octaves`, about -1 to 1, at `q / size` (`Noise::fbm`).
fn fbm(layer: u32, q: vec2<f32>, size: f32, octaves: u32) -> f32 {
    var sum = 0.0;
    var amp = 1.0;
    var freq = 1.0 / size;
    var norm = 0.0;
    for (var o = 0u; o < octaves; o += 1u) {
        sum += amp * perlin(layer, vec2<f32>(q.x * freq + f32(o) * 17.3, q.y * freq - f32(o) * 9.1));
        norm += amp;
        amp *= 0.55;
        freq *= 2.03;
    }
    return sum / norm * 1.6;
}

// A number in [0, 1) for a cell (`damage::cell_hash`).
fn cell_hash(x: i32, y: i32, seed: u32, n: u32) -> f32 {
    var h = (u32(x) * 0x8da6b343u) ^ (u32(y) * 0xd8163841u) ^ (seed * 0xcb1ab31fu) ^ (n * 0x9e3779b9u);
    h ^= h >> 16u;
    h *= 0x7feb352du;
    h ^= h >> 15u;
    h *= 0x846ca68bu;
    h ^= h >> 16u;
    return f32(h) / 4294967296.0;
}
