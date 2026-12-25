// Strokes of Darkly's watercolour for `quick_up.wgsl`, after `quick.wgsl`.
// Each dab is one colour all over, made from its own and what was under it
// (`wet_looks.wgsl` finds that), and covers those before it.
//
// Washes over washes go by the last bit of what's under them: where halves
// round the other way, they come out another colour. So where a dab covers
// all of a sample, this works out what it comes to just as Darkly does.

// What a stroke has laid on each of a cell's samples, times how much: in
// each colour, and how much.
var<private> red_0: vec3<f32>;
var<private> red_1: vec3<f32>;
var<private> red_2: vec3<f32>;
var<private> green_0: vec3<f32>;
var<private> green_1: vec3<f32>;
var<private> green_2: vec3<f32>;
var<private> blue_0: vec3<f32>;
var<private> blue_1: vec3<f32>;
var<private> blue_2: vec3<f32>;
var<private> laid_0: vec3<f32>;
var<private> laid_1: vec3<f32>;
var<private> laid_2: vec3<f32>;

// What a dab makes of some samples, as eight bits hold it.
fn covered(dab: f32, a: vec3<f32>, under: vec3<f32>) -> vec3<f32> {
    return floor((dab * a + under * (1.0 - a)) * 255.0 + 0.5) / 255.0;
}

// Lay a dab of a colour on them all, as much of it as there is.
fn lay_dab(colour: vec3<f32>, strength: vec2<f32>) {
    let a_0 = cover_0 * strength.x * strength.y;
    let a_1 = cover_1 * strength.x * strength.y;
    let a_2 = cover_2 * strength.x * strength.y;
    red_0 = covered(colour.r, a_0, red_0);
    red_1 = covered(colour.r, a_1, red_1);
    red_2 = covered(colour.r, a_2, red_2);
    green_0 = covered(colour.g, a_0, green_0);
    green_1 = covered(colour.g, a_1, green_1);
    green_2 = covered(colour.g, a_2, green_2);
    blue_0 = covered(colour.b, a_0, blue_0);
    blue_1 = covered(colour.b, a_1, blue_1);
    blue_2 = covered(colour.b, a_2, blue_2);
    laid_0 = covered(1.0, a_0, laid_0);
    laid_1 = covered(1.0, a_1, laid_1);
    laid_2 = covered(1.0, a_2, laid_2);
}

fn sample_laid(laid: vec4<f32>, opacity: f32, was: vec4<f32>) -> vec4<f32> {
    if (laid.a == 0.0) {
        return was;
    }
    return eight_bits(ink_over(eight_bits(laid) * opacity, was));
}

// Draw a stroke on the cell round `middle`, from the runs of its entries
// from `from_` up to `to`.
fn stroke_on_ink(stroke: vec4<u32>, from_: u32, to: u32, middle: vec2<f32>) {
    red_0 = vec3<f32>(0.0);
    red_1 = red_0;
    red_2 = red_0;
    green_0 = red_0;
    green_1 = red_0;
    green_2 = red_0;
    blue_0 = red_0;
    blue_1 = red_0;
    blue_2 = red_0;
    laid_0 = red_0;
    laid_1 = red_0;
    laid_2 = red_0;
    var any = false;
    let lays = bitcast<vec2<f32>>(stroke.zw);
    let own = stroke_colour(middle);
    for (var e = from_; e < to; e += 1u) {
        let entry = data[e];
        for (var r = entry.y; r < entry.y + entry.z; r += 1u) {
            let run = runs[r];
            let reached = reaching(run, middle);
            for (var k = reached.x; k <= reached.y; k += 1.0) {
                let d = dab_of(run, k);
                cover(dab_tip(d), dab_band(d), middle - d.pos, d.inv_radius_target_px);
                let slot = 2u * (entry.w + run.first + u32(k));
                let ink = unpack4x8unorm(found[slot]);
                let prior = unpack4x8unorm(found[slot + 1u]).x;
                let rate = dab_flow(d) * lays.x;
                let much = prior + (1.0 - prior) * rate;
                lay_dab(mix(select(own.rgb, ink.rgb, ink.a > 0.05), own.rgb, much), vec2<f32>(dab_wetness(d), mix(ink.a, own.a, much)));
                any = true;
            }
        }
    }
    if (!any) {
        return;
    }
    ink[0] = sample_laid(vec4<f32>(red_0.x, green_0.x, blue_0.x, laid_0.x), lays.y, ink[0]);
    ink[1] = sample_laid(vec4<f32>(red_0.y, green_0.y, blue_0.y, laid_0.y), lays.y, ink[1]);
    ink[2] = sample_laid(vec4<f32>(red_0.z, green_0.z, blue_0.z, laid_0.z), lays.y, ink[2]);
    ink[3] = sample_laid(vec4<f32>(red_1.x, green_1.x, blue_1.x, laid_1.x), lays.y, ink[3]);
    ink[4] = sample_laid(vec4<f32>(red_1.y, green_1.y, blue_1.y, laid_1.y), lays.y, ink[4]);
    ink[5] = sample_laid(vec4<f32>(red_1.z, green_1.z, blue_1.z, laid_1.z), lays.y, ink[5]);
    ink[6] = sample_laid(vec4<f32>(red_2.x, green_2.x, blue_2.x, laid_2.x), lays.y, ink[6]);
    ink[7] = sample_laid(vec4<f32>(red_2.y, green_2.y, blue_2.y, laid_2.y), lays.y, ink[7]);
    ink[8] = sample_laid(vec4<f32>(red_2.z, green_2.z, blue_2.z, laid_2.z), lays.y, ink[8]);
}
