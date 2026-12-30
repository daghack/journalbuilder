// The page's bare sheet to begin with, and the page on it at the end. After
// `gpu_paper.wgsl` (which is given where the sheet is) and `page.wgsl`.

@group(0) @binding(3) var<storage, read_write> image: array<u32>;

// The cell of a pixel of the sheet.
fn cell_of(g: vec2<u32>) -> u32 {
    let at = vec2<u32>(p.sheet.xy - area.corner) + g;
    return at.y * area.size.x + at.x;
}

@compute @workgroup_size(8, 8)
fn paint_main(@builtin(global_invocation_id) g: vec3<u32>) {
    if (any(g.xy >= vec2<u32>(p.sheet.zw))) {
        return;
    }
    let q = (vec2<f32>(p.sheet.xy + vec2<i32>(g.xy)) + 0.5) / p.scale;
    papers[cell_of(g.xy)] = in_halves(vec4<f32>(vec3<f32>(sheet_at(q)) / 255.0, 1.0));
}

// As `damage::on_parchment` puts it together, rounding where it does.
@compute @workgroup_size(8, 8)
fn finish_main(@builtin(global_invocation_id) g: vec3<u32>) {
    let size = vec2<u32>(p.sheet.zw);
    if (any(g.xy >= size)) {
        return;
    }
    let q = (vec2<f32>(p.sheet.xy + vec2<i32>(g.xy)) + 0.5) / p.scale;
    let i = cell_of(g.xy);
    let ink = halves(inks[i]);
    let a = clamp(ink.a, 0.0, 1.0);
    var straight = 0u;
    if (a > 0.0) {
        let c = to_bytes(ink.rgb / a);
        straight = c.x | (c.y << 8u) | (c.z << 16u) | (to_byte(a * 255.0) << 24u);
    }
    let paper = halves(papers[i]);
    let laid = ink_laid(straight, to_bytes(paper.rgb), q);
    let lit = to_bytes(vec3<f32>(laid) / 255.0 * paper.w);
    let left = to_byte(clamp(lefts[i], 0.0, 1.0) * 255.0);
    image[g.y * size.x + g.x] = lit.x | (lit.y << 8u) | (lit.z << 16u) | (left << 24u);
}
