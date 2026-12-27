// One Too Many: the inks, hands and marks its pages are drawn with, after
// Event 22: navy loche for the keeper, red copper for everybody else, eyes,
// lines struck through, tallies, and the snow getting in.
// import "lib/one_too_many" as otm;

export const W = 1400.0;
export const H = 1900.0;

const NAVY = "#2b4184";
const DARK_NAVY = "#0b1433";

// ---- inks and pens ----

// Running darker down each letter, as the ink pools.
fn navy() { new_gradient([global::NAVY, global::DARK_NAVY], #{ vertical: true }) }
fn red() { new_gradient(["#b8291c", "#6e130c"], #{ vertical: true }) }
fn emerald() { new_gradient(["#0a6b46", "#012a1b"], #{ vertical: true }) }

// The pen the journal is kept in, `size` wide, in `ink`.
fn pen(ink, size) {
	new_brush_style(ink, "Rough Ink", #{ brush_size: size, max_pressure: 0.6, pressure_profile: "taper", pressure_wander: 0.15, pool: 0.5, pool_depth: 0.4, color_jitter: 0.04 })
}
// Darker and wider, pressed on.
fn manic_pen(size) {
	new_brush_style(new_gradient(["#1c2f6b", "#04081a"], #{ vertical: true }), "Rough Ink", #{ brush_size: size, min_pressure: 0.2, max_pressure: 0.6, pressure_profile: "taper", pressure_wander: 0.1, pool: 0.6, pool_depth: 0.5, color_jitter: 0.02 })
}
fn steady(brush) { new_style(brush, new_handwriting_style()) }
// A line gone over `passes` times, not quite in the same place.
fn over(brush, passes, stray) {
	new_style(brush, new_handwriting_style(#{ passes: passes, pass_end_jitter: stray, stroke_warp: stray * 0.4, stroke_warp_length: 60.0 }))
}

// ---- hands ----

// Loche, mixed: its lower case, falling back on its capitals.
fn mixed() {
	let glyphs = glyphset("loche_lower");
	glyphs.space_width = 0.38;
	glyphs
}
fn capitals() { glyphset("loche_upper") }
fn sharp() {
	let glyphs = glyphset("sharp_lower");
	glyphs.fallback = glyphset("loche_upper");
	glyphs.space_width = 0.45;
	glyphs
}
fn copper() {
	let glyphs = glyphset("copper");
	glyphs.space_width = 0.38;
	glyphs
}

// A hand writing in `glyphs` at `size` in `brush`, `wild` from 0, a loose
// hand's, up: letters turned, shifted and sized further off true.
fn hand(glyphs, size, brush, leading, wild) {
	#{
		style: new_style(brush, new_handwriting_style(#{
			glyph_rotation_jitter: 0.08 + 0.08 * wild,
			glyph_position_jitter: [size * (0.045 + 0.02 * wild), size * (0.08 + 0.05 * wild)],
			glyph_scale_jitter: 0.08 + 0.09 * wild,
			baseline_wander: size * (0.18 + 0.12 * wild),
			stroke_point_jitter: size * (0.012 + 0.02 * wild),
			pass_end_jitter: size * 0.03 * wild,
		})),
		type: new_type_style(glyphs, size, #{ glyph_outline_gap: 0.115 }),
		paragraph: new_paragraph_style(#{ line_height: leading, line_start_jitter: size * (0.9 + 0.4 * wild) }),
	}
}
// The keeper's asides, small.
fn aside(size) { hand(mixed(), size, pen(navy(), 1.6), 1.0, 0.0) }
// The other hand, in red.
fn theirs(size) { hand(copper(), size, pen(red(), 2.0), 1.1, 0.6) }

// ---- marks ----

// A number from 0 up to 1 for a key, the same every run.
fn hashed(k) {
	let x = (k * 7919 + 104729) % 1000003;
	x = (x * x + 12345) % 1000003;
	x / 1000003.0
}

const INKS = #{
	blue: ["#2a5cc4", "#173a8a"],
	green: ["#2f6b3a", "#163d1e"],
	black: ["#121212", "#000000"],
};
fn ink(name) {
	let shades = global::INKS[name];
	new_gradient([shades[0], [0.45, shades[0]], shades[1]], #{ vertical: true })
}

// A line in `brush` drawn through what `b` bounds, tilted and bowed.
fn cross(b, name, size, k) {
	let reach = 14.0 + hashed(k) * 18.0;
	let tilt = (0.06 + hashed(k + 1) * 0.1) * b.height * if hashed(k + 4) < 0.7 { 1.0 } else { -1.0 };
	let cy = b.center.y + (hashed(k + 2) - 0.5) * b.height * 0.15;
	let left = vec2(b.min.x - reach, cy + tilt);
	let right = vec2(b.max.x + reach * 0.7, cy - tilt);
	let mid = (left + right) / 2.0 + vec2(0.0, (hashed(k + 3) - 0.5) * 14.0);
	let brush = new_brush_style(ink(name), "Rough Ink", #{ brush_size: size, min_pressure: 0.3, max_pressure: 0.75, pressure_profile: "taper", pressure_wander: 0.2, pool: 0.6, pool_depth: 0.4, color_jitter: 0.04 });
	new_canvas().add(new_curve([left, mid, right]), steady(brush))
}

// A light scribble over what `b` bounds, up and down along it, far enough
// apart that it still shows through.
fn scribble(b, k) {
	let points = [];
	let x = b.min.x - 12.0;
	let i = 0;
	while x < b.max.x + 12.0 {
		let up = i % 2 == 0;
		let reach = b.height * (0.3 + hashed(k + i) * 0.3);
		points.push(vec2(x + if up { 10.0 } else { -6.0 } + (hashed(k + i + 90) - 0.5) * 10.0, b.center.y + if up { -reach } else { reach }));
		x += 14.0 + hashed(k + i + 50) * 20.0;
		i += 1;
	}
	let brush = new_brush_style("rgba(43, 65, 132, 0.8)", "Rough Ink", #{ brush_size: 1.6, min_pressure: 0.15, max_pressure: 0.45, pressure_profile: "taper", pressure_wander: 0.3, color_jitter: 0.05 });
	new_canvas().add(new_curve(points), new_style(brush, new_handwriting_style(#{ stroke_point_jitter: 1.5 })))
}

// `n` scratched as a tally from `at` (its left, half way down), strokes
// `size` tall, every fifth across the four before it: #{ canvas, width }.
fn tally(n, at, size, brush, k) {
	let path = new_path();
	let gap = size * 0.26;
	let x = 0.0;
	let wobble = |i| (hashed(k + i) - 0.5) * size;
	let i = 0;
	while i < n {
		if i % 5 == 4 {
			// Across the four, from below the first to above the last.
			path.append(new_line(at + vec2(x - gap * 4.5 + wobble.call(i) * 0.1, size * 0.3 + wobble.call(i + 31) * 0.15), at + vec2(x - gap * 0.4, -size * 0.32 + wobble.call(i + 47) * 0.15)));
			x += size * 0.42;
		} else {
			let foot = at + vec2(x + wobble.call(i) * 0.09, size * 0.5 + wobble.call(i + 13) * 0.16);
			let head = at + vec2(x + wobble.call(i + 29) * 0.12, -size * 0.5 + wobble.call(i + 61) * 0.16);
			path.append(new_line(head, foot));
			x += gap;
		}
		i += 1;
	}
	#{ canvas: new_canvas().add(path, new_style(brush, new_handwriting_style(#{ stroke_warp: size * 0.02, stroke_warp_length: size }))), width: x }
}

// A bowl seen from the side, its rim an ellipse, `size` across.
fn bowl(at, size, brush, k) {
	let r = size / 2.0;
	let path = new_ellipse(at, r, r * 0.26);
	path.append(new_curve([at + vec2(-r, 2.0), at + vec2(-r * 0.72, r * 0.62), at + vec2(0.0, r * 0.86), at + vec2(r * 0.72, r * 0.62), at + vec2(r, 2.0)]));
	path.append(new_line(at + vec2(-r * 0.36, r * 0.98), at + vec2(r * 0.36, r * 0.98)));
	seed(k);
	new_canvas().add(path, new_style(brush, new_handwriting_style(#{ passes: 2, pass_end_jitter: size * 0.05, stroke_warp: size * 0.03, stroke_warp_length: size * 0.5 })))
		.rotate_around(at, (hashed(k) - 0.5) * 0.16)
}

// ---- eyes ----
//
// As Event 22 draws them: a thin wash of colour, jittered copies of it each
// its own shade, then the lines gone over several times.

const EYE_TEAL = "46, 232, 214";
const EYE_NAVY = "43, 65, 132";

// A path cut into strokes about `length` long, one after another along
// each of its subpaths.
fn short_strokes(path, length) {
	let out = new_path();
	for sub in path.subpaths() {
		let b = sub.bounds();
		let count = ((b.width + b.height) * 3.0 / length).max(4.0).to_int();
		let points = sub.points_along(count * 4).map(|p| p.position);
		let i = 0;
		while i + 1 < points.len() {
			let end = (i + 5).min(points.len() - 1);
			out.append(new_polyline(points.extract(i, end - i + 1)));
			i = end;
		}
	}
	out
}

// An eye at `center`, `length` across, looking at `look_at`. What's set in
// units is for an eye 310 long, and goes with its length.
fn eye(center, length, look_at, k) {
	seed(k);
	let much = length / 310.0;
	let to = look_at - center;
	let drawn = art::eye(center, length, #{
		flat: true, seed: k, messiness: 0.0, openness: 0.42,
		gaze_angle: to.angle(), gaze: (to.length() / 400.0).min(1.0),
	});
	let r = drawn.iris_radius;
	let iris = drawn.wash.bounds().center;
	let colour = |alpha| new_gradient([`rgba(${global::EYE_TEAL}, ${alpha})`, `rgba(${global::EYE_NAVY}, ${alpha})`], #{ center: iris, radius: r });
	let wash_brush = pen(navy(), 2.0 * much.sqrt());
	wash_brush.color_jitter = 0.06;
	let inked = |paint, brush| { brush.color = paint; steady(brush) };
	let wash = short_strokes(drawn.wash, 14.0);
	let rim = short_strokes(drawn.rim, 14.0);
	let smear = new_brush_style("black", "Liquify", #{ brush_size: r * 0.25, min_pressure: 0.1, max_pressure: 0.6, pressure_profile: "taper", pressure_wander: 0.6 });
	let canvas = new_canvas();
	canvas.add(wash, inked.call(colour.call(0.3), wash_brush));
	canvas.add(drawn.wash, steady(smear));
	for c in 0..5 {
		let off = vec2(random_range(-1.0, 1.0), random_range(-1.0, 1.0)) * (r * 0.08);
		canvas.add(wash.translated(off), inked.call(colour.call(0.4), wash_brush));
		canvas.add(rim.translated(off), inked.call(colour.call(0.4), wash_brush));
		canvas.add(drawn.wash.translated(off), steady(smear));
	}
	canvas.add(drawn.accent, steady(new_brush_style(colour.call(0.6), "Ink Pen", #{ brush_size: 1.2, min_pressure: 0.2, max_pressure: 0.6, color_jitter: 0.06 })));
	let lids = new_brush_style(new_gradient([global::NAVY, "#000000"], #{ vertical: true }), "Rough Ink", #{ brush_size: 2.0 * much.sqrt(), max_pressure: 0.6, pressure_profile: "taper", pressure_wander: 0.15, pool: 0.85, pool_depth: 0.6, color_jitter: 0.04 });
	let line = new_style(lids, new_handwriting_style(#{ stroke_point_jitter: 10.0 * much }));
	for p in 0..5 {
		let lines = drawn.lines.copy();
		let grown = 1.0 + random_range(-0.08, 0.08);
		lines.translate_by(-center).scale_by(vec2(grown, grown)).translate_by(center);
		lines.rotate_around(center, random_range(-0.04, 0.04));
		lines.translate_by(vec2(random_range(-1.0, 1.0), random_range(-1.0, 1.0)) * (8.0 * much));
		canvas.add(lines, line);
	}
	canvas
}

// ---- over and over ----

fn red_hand() { |size| theirs(size) }

// `text`, in the hand `hand_at` gives for a size (red_hand(), the others'),
// over and over, in what's left bare of the page: a random
// angle, a random size, the largest space, as large as fits it, until it
// fits none. `taken` is what it keeps off, and gets what's written added;
// `most`, how many times at most.
fn over_and_over(text, hand_at, taken, size, from, to, smallest, most) {
	let all = new_canvas();
	let sheet = new_rectangle(vec2(global::W, global::H) / 2.0, global::W - 24.0, global::H - 24.0);
	let ask = |region, angle, scale| {
		let settings = hand_at.call(size * scale);
		settings.style.passes = 1;
		settings.paragraph = new_paragraph_style(#{ layout: "words", angle: angle, align: "center", valign: "center" });
		let asked = write_inside_path(text, region, settings);
		if asked.rest == "" { asked.canvas } else { () }
	};
	for time in 0..most {
		let scale = random_range(from, to);
		let regions = free_regions(sheet, taken, #{ resolution: 6.0, min_width: 30.0 });
		let written = ();
		for n in 0..8 {
			let angle = random_range(0.0, 2.0 * PI());
			for region in regions {
				written = ask.call(region, angle, smallest);
				if written == () { continue; }
				while scale > smallest {
					let larger = ask.call(region, angle, scale);
					if larger != () { written = larger; break; }
					scale -= 0.05;
				}
				break;
			}
			if written != () { break; }
		}
		if written == () { break; }
		all.add(written);
		taken.add_hull(written, #{ margin: 10.0, parts: true });
	}
	all
}

// ---- where the snow got in ----

// One side of the page, "left", "right", "top" or "bottom": a band all along
// it, swelling further in at places along the way; `much` times as far in.
fn side(which, _seed, much) {
	seed(_seed);
	let across = which == "left" || which == "right";
	let long = if across { global::H } else { global::W };
	let region = new_path();
	// Along the side, and in from it.
	let place = |along, deep| switch which + "" {
		"left" => vec2(deep, along),
		"right" => vec2(global::W - deep, along),
		"top" => vec2(along, deep),
		_ => vec2(along, global::H - deep),
	};
	let swells = (long / 270.0).to_int();
	let deep = 85.0 * much;
	let middle = place.call(long / 2.0, 0.0);
	region.append(new_rectangle(middle, if across { deep * 2.0 } else { long + 200.0 }, if across { long + 200.0 } else { deep * 2.0 }));
	for n in 0..swells {
		let at = place.call(long * (n + random_range(0.1, 0.9)) / swells, deep);
		let in_by = random_range(120.0, 400.0) * much;
		let wide = random_range(170.0, 330.0);
		region.append(new_ellipse(at, if across { in_by } else { wide }, if across { wide } else { in_by }));
	}
	region
}

// The page as it goes in: its ink bled as it was written, then wet along a
// side, the ink bleeding again nearer the edge.
fn snowed(page, which, k, much) {
	page.add(new_ink_bleed(#{ seed: k, bleed: 1.0, halo: 0.25, runs: 0.1, run_length: 7.0 }));
	page.add(new_water_damage(side(which, k, much), #{ seed: k, rings: 2, ring_gap: 26.0, edge: 18.0, lift: 0.35, runs: 0.4 }));
	for again in [0.5, 0.33] {
		page.add(new_water_damage(side(which, k, much * again), #{ seed: k + (again * 200.0).to_int(), stain: 0.0, rings: 0, edge: 18.0, lift: 0.0, runs: 0.0, cockle: 0.0, browning: 0.0 }));
	}
	page
}
