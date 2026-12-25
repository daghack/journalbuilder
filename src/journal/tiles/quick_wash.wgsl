// Strokes of Darkly's paint for `quick_up.wgsl`, after `quick.wgsl`: how much
// of a wash shows depends on what's under it, and how much of dabs that lay
// next to nothing depends on what eight bits make of them.

// A sample of the stroke just drawn, its wash and build-up out of 255, laid
// on its pass's ink: `draw.wgsl`'s `stroke_laid`.
fn stroke_laid(strength: vec2<f32>, colour: vec3<f32>, wash: f32, build: f32, was: vec4<f32>) -> vec4<f32> {
    if (wash + build == 0.0) {
        return was;
    }
    var ink = was;
    let washed = wash * strength.x / 255.0;
    if (washed > 0.0) {
        let t = ceiling_t(vec4<f32>(colour * washed, washed), vec4<f32>(ink.rgb * ink.a, ink.a));
        if (t > 0.0) {
            ink = ink_over(vec4<f32>(colour * t, t), ink);
        }
    }
    let built = build * strength.y / 255.0;
    if (built > 0.0) {
        ink = ink_over(vec4<f32>(colour * built, built), ink);
    }
    return eight_bits(ink);
}

// Draw a stroke on the cell round `middle`, from the runs of its entries
// from `from_` up to `to`.
fn stroke_on_ink(stroke: vec4<u32>, from_: u32, to: u32, middle: vec2<f32>) {
    if (!stroke_drawn(from_, to, middle)) {
        return;
    }
    let strength = bitcast<vec2<f32>>(stroke.zw);
    find_colours(middle);
    let next = select(0u, 1u, VARIED);
    ink[0] = stroke_laid(strength, colours[0u], wash_0.x, build_0.x, ink[0]);
    ink[1] = stroke_laid(strength, colours[next], wash_0.y, build_0.y, ink[1]);
    ink[2] = stroke_laid(strength, colours[2u * next], wash_0.z, build_0.z, ink[2]);
    ink[3] = stroke_laid(strength, colours[3u * next], wash_1.x, build_1.x, ink[3]);
    ink[4] = stroke_laid(strength, colours[4u * next], wash_1.y, build_1.y, ink[4]);
    ink[5] = stroke_laid(strength, colours[5u * next], wash_1.z, build_1.z, ink[5]);
    ink[6] = stroke_laid(strength, colours[6u * next], wash_2.x, build_2.x, ink[6]);
    ink[7] = stroke_laid(strength, colours[7u * next], wash_2.y, build_2.y, ink[7]);
    ink[8] = stroke_laid(strength, colours[8u * next], wash_2.z, build_2.z, ink[8]);
}
