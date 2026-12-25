// The ink of tiles after a stroke of Darkly's liquify, which pushes along
// what's under it: each pixel's is what came from somewhere back along the
// stroke. After `run.wgsl`.
//
// Darkly keeps how far off that is for every pixel, and moves them all with
// each dab. Going back through the dabs from the last, with the place each
// has the ink from, comes to the same.

// `liquify.rs`'s `falloff`, for how softly it's pushed.
fn falloff(d: f32) -> f32 {
    let straight = 1.0 - d;
    let curved = 0.5 + 0.5 * cos(3.14159265 * d);
    let square = 1.0 - SOFTNESS;
    if (square <= 0.4) {
        return pow(max(straight, 0.0), mix(8.0, 1.0, square / 0.4));
    }
    if (square <= 0.5) {
        return mix(straight, curved, (square - 0.4) / 0.1);
    }
    return mix(curved, 1.0, (square - 0.5) / 0.5);
}

// Where the ink that ends up at a place was before a stroke, from its first
// run up to `to`.
fn came_from(first: u32, to: u32, place: vec2<f32>) -> vec2<f32> {
    var at = place;
    for (var r = to; r > first; r -= 1u) {
        let run = runs[r - 1u];
        // How far the first of them was from the last of the run before.
        var gone = run.step;
        if (r - 1u > first) {
            let before = runs[r - 2u];
            if (before.first + before.count == run.first) {
                gone = run.at - before.at - before.step * f32(before.count - 1u);
            }
        } else if (run.first == 0u) {
            gone = vec2<f32>(0.0);
        }
        // Past all of the run that's too far off to have touched it.
        let last = f32(run.count - 1u);
        let reach = max(run.radius, run.radius + run.grows * last);
        let away = at - run.at;
        let along = max(dot(run.step, run.step), 1e-6);
        let nearest = dot(away, run.step) / along;
        let off = away - run.step * nearest;
        let room = reach * reach - dot(off, off);
        if (room <= 0.0) {
            continue;
        }
        let half = sqrt(room / along);
        for (var k = min(floor(nearest + half), last); k >= 0.0; k -= 1.0) {
            let radius = run.radius + run.grows * k;
            let d = distance(at, run.at + run.step * k) / radius;
            if (d >= 1.0) {
                // (They only get farther off from here.)
                if (k < nearest - half) {
                    break;
                }
                continue;
            }
            at -= select(gone, run.step, k > 0.0) * STRENGTH * falloff(d);
        }
    }
    return at;
}

fn ink_in(px: vec2<i32>) -> vec4<f32> {
    let at = vec2<u32>(clamp(px, vec2<i32>(0), vec2<i32>(job.size) - 1));
    return unpack4x8unorm(waiting[at.y * job.size.x + at.x]);
}

@compute @workgroup_size(24, 8)
fn tiles_main(@builtin(workgroup_id) wg: vec3<u32>, @builtin(local_invocation_id) lid: vec3<u32>) {
    // A tile takes three workgroups, one above another.
    let n = wg.x / 3u + wg.y * job.across;
    if (n >= job.tiles) {
        return;
    }
    let tile = data[job.first + n];
    let on = vec2<u32>(lid.x, wg.x % 3u * 8u + lid.y);
    let px = vec2<u32>(tile.x & 0xffffu, tile.x >> 16u) * 24u + on;
    if (any(px >= job.size)) {
        return;
    }
    let entry = data[job.entries + tile.y];
    let place = vec2<f32>(px) + 0.5;
    let from_ = came_from(entry.y, entry.y + entry.z, place);
    var ink = waiting[px.y * job.size.x + px.x];
    if (any(from_ != place)) {
        let corner = floor(from_ - 0.5);
        let part = from_ - 0.5 - corner;
        let at = vec2<i32>(corner);
        ink = pack4x8unorm(mix(
            mix(ink_in(at), ink_in(at + vec2<i32>(1, 0)), part.x),
            mix(ink_in(at + vec2<i32>(0, 1)), ink_in(at + vec2<i32>(1, 1)), part.x),
            part.y,
        ));
    }
    found[n * 576u + on.y * 24u + on.x] = ink;
}
