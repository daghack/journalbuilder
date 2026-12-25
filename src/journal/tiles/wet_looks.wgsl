// What each dab of some watercolour strokes finds under it before it's drawn
// (as `watercolor.rs`'s probe does, in Darkly), after `quick.wgsl`. A
// workgroup has a dab, and a thread one of eight by eight places in it.

var<workgroup> picked: array<vec4<f32>, 64>;
var<workgroup> under: array<f32, 64>;

@compute @workgroup_size(64)
fn tiles_main(@builtin(workgroup_id) wg: vec3<u32>, @builtin(local_invocation_index) i: u32) {
    let n = wg.x + wg.y * job.across;
    if (n >= job.tiles) {
        return;
    }
    // Where what it finds goes, its stroke's first run, the run it's in, and
    // which of that it is (with its stroke above).
    let which = data[job.first + n];
    let stroke = data[job.strokes + (which.w >> 8u)];
    let last = f32(which.w & 0xffu);
    let lays = bitcast<f32>(stroke.z);
    u = stroke_uniforms[stroke.x].v;
    let d = dab_of(runs[which.z], last);
    let radius = 1.0 / d.inv_radius_target_px;
    let cell = (vec2<f32>(vec2<u32>(i % 8u, i / 8u)) + 0.5) * 0.25 - 1.0;

    // The ink from before the stroke, from as far off as it picks it up.
    let from_ = d.pos + cell * max(PICKUP * radius, 0.5);
    var ink = vec4<f32>(0.0);
    if (all(from_ >= vec2<f32>(0.0)) && all(from_ <= vec2<f32>(job.size))) {
        let px = min(vec2<u32>(from_), job.size - 1u);
        ink = unpack4x8unorm(waiting[px.y * job.size.x + px.x]);
    }
    picked[i] = vec4<f32>(ink.rgb * ink.a, ink.a);

    // How much of the stroke's own colour the dabs before it have laid where
    // it's to go.
    let place = floor(clamp(d.pos + cell * radius * 0.5, vec2<f32>(0.0), vec2<f32>(job.size - 1u))) + 0.5;
    var laid = 0.0;
    for (var r = which.y; r <= which.z; r += 1u) {
        let before = runs[r];
        var reached = reaching(before, place);
        if (r == which.z) {
            reached.y = min(reached.y, last - 1.0);
        }
        for (var k = reached.x; k <= reached.y; k += 1.0) {
            let dab = dab_of(before, k);
            if (is_on(dab, place)) {
                let rate = dab_flow(dab) * lays;
                laid = floor((rate + laid * (1.0 - rate)) * 255.0 + 0.5) / 255.0;
            }
        }
    }
    under[i] = laid;
    workgroupBarrier();
    if (i != 0u) {
        return;
    }
    var sum = vec4<f32>(0.0);
    var before = 0.0;
    for (var j = 0u; j < 64u; j += 1u) {
        sum += picked[j];
        before += under[j];
    }
    let slot = 2u * which.x;
    found[slot] = pack4x8unorm(vec4<f32>(select(vec3<f32>(0.0), sum.rgb / sum.a, sum.a > 0.0001), sum.a / 64.0));
    found[slot + 1u] = pack4x8unorm(vec4<f32>(before / 64.0, 0.0, 0.0, 0.0));
}
