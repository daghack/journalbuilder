// A canvas's passes laid one over another on the GPU, as `render_canvas`
// does on the CPU: each pass's composite, coloured by its gradient if it has
// one, drawn over the passes before it. After `gpu_colour.wgsl`.

@group(0) @binding(0) var<uniform> p: LayerParams;
@group(0) @binding(1) var src: texture_2d<f32>;
@group(0) @binding(2) var<storage, read_write> acc: array<u32>;
@group(0) @binding(3) var<storage, read> stops: array<vec4<f32>>;
@group(0) @binding(4) var<storage, read> cells: array<u32>;
@group(0) @binding(5) var<storage, read> points: array<vec4<f32>>;

fn stop(i: u32) -> vec4<f32> {
    return stops[i];
}

fn cell(i: u32) -> u32 {
    return cells[i];
}

fn point(i: u32) -> vec4<f32> {
    return points[i];
}

@compute @workgroup_size(16, 16)
fn layer_main(@builtin(global_invocation_id) gid: vec3<u32>) {
    if (gid.x >= p.a.x || gid.y >= p.a.y) {
        return;
    }
    let texel = textureLoad(src, vec2<i32>(gid.xy), 0);
    var top = vec4<u32>(
        to_byte(texel.x * 255.0),
        to_byte(texel.y * 255.0),
        to_byte(texel.z * 255.0),
        to_byte(texel.w * 255.0),
    );
    if (p.a.w != 0u && top.w != 0u) {
        top = colorize(vec4<f32>(top), gid.x, gid.y);
    }
    let i = gid.y * p.a.x + gid.x;
    if (p.a.z != 0u) {
        acc[i] = pack(top);
    } else {
        acc[i] = pack(over(top, vec4<u32>(bytes(acc[i]))));
    }
}

// An image worked out on the CPU (a fill's pixels) laid over the passes
// before it, `compose::draw` with `compose::over`: its size, and where its
// top-left pixel falls on the render.
struct PlaceParams {
    // render size.x, size.y, image size.x, size.y
    a: vec4<u32>,
    // image corner x, y (as i32), _, _
    b: vec4<u32>,
};

@group(0) @binding(6) var<uniform> pp: PlaceParams;
@group(0) @binding(7) var<storage, read> placed: array<u32>;

@compute @workgroup_size(16, 16)
fn place_main(@builtin(global_invocation_id) gid: vec3<u32>) {
    if (gid.x >= pp.a.z || gid.y >= pp.a.w) {
        return;
    }
    let x = i32(gid.x) + bitcast<i32>(pp.b.x);
    let y = i32(gid.y) + bitcast<i32>(pp.b.y);
    if (x < 0 || y < 0 || x >= i32(pp.a.x) || y >= i32(pp.a.y)) {
        return;
    }
    let top = vec4<u32>(bytes(placed[gid.y * pp.a.z + gid.x]));
    let i = u32(y) * pp.a.x + u32(x);
    acc[i] = pack(over(top, vec4<u32>(bytes(acc[i]))));
}
