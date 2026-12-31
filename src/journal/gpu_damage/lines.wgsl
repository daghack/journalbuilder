// Lines of points, for effects to go by how far off they are. After
// `page.wgsl`.

struct Segment {
    start: vec2<f32>,
    // A unit vector.
    way: vec2<f32>,
    length: f32,
    // How far along its line it starts.
    run: f32,
    // How long its line is.
    whole: f32,
    // 1 for its line's first, 2 for its last, 3 for both.
    ends: u32,
};

// Each line's first segment, and one past its last.
@group(0) @binding(2) var<storage, read> lines: array<vec2<u32>>;
@group(0) @binding(3) var<storage, read> segments: array<Segment>;

// How far `q` is to a line's side (signed), and how far past its ends; and
// which way it runs there (`damage::across`).
struct Across {
    side: f32,
    past: f32,
    way: vec2<f32>,
};

fn across(line: u32, q: vec2<f32>) -> Across {
    var best = Across(1e9, 1e9, vec2<f32>(1.0, 0.0));
    var nearest = 1e30;
    let its = lines[line];
    for (var k = its.x; k < its.y; k += 1u) {
        let s = segments[k];
        let off = q - s.start;
        let t = dot(off, s.way);
        let side = dot(off, vec2<f32>(-s.way.y, s.way.x));
        let over = select(max(t - s.length, 0.0), -t, t < 0.0);
        let reach = side * side + over * over;
        if (reach < nearest) {
            nearest = reach;
            let ending = (t < 0.0 && (s.ends & 1u) != 0u) || (t > s.length && (s.ends & 2u) != 0u);
            best = Across(side, select(0.0, over, ending), s.way);
        }
    }
    return best;
}

// How far `q` is from a line, and how far along it, 0 to 1, the nearest place
// is (`damage::along`).
fn along(line: u32, q: vec2<f32>) -> vec2<f32> {
    var nearest = 1e30;
    var at = 0.0;
    let its = lines[line];
    for (var k = its.x; k < its.y; k += 1u) {
        let s = segments[k];
        let t = clamp(dot(q - s.start, s.way), 0.0, s.length);
        let d = distance(q, s.start + s.way * t);
        if (d < nearest) {
            nearest = d;
            at = (s.run + t) / max(s.whole, 1e-4);
        }
    }
    return vec2<f32>(nearest, at);
}
