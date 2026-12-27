// Bat Country: teal and moonlight on black, and its bats. Its hands are
// Event 22's (lib/one_too_many), written in light: laid as floods, since
// parchment has a pen's light inks dark.
// import "lib/bat_country" as bats;
import "lib/tell_the_bees" as bees;
import "lib/one_too_many" as otm;

export const W = 1400.0;
export const H = 1900.0;
export const NIGHT = "#060b14";
export const DUSK = "#0e2c31";
export const DEEP = "#1b6a68";
export const TEAL = "#46cdbb";
export const MOON = "#eadcb4";
export const RED = "#d2452f";

// The dark a page is on, its edge torn away `in_by` in.
fn night(in_by) {
	new_canvas().add(new_rectangle(vec2(global::W, global::H) / 2.0, global::W - in_by * 2.0, global::H - in_by * 2.0).flood(#{ color: global::NIGHT }, #{ ragged: 16.0, grain: 0.025 }))
}
fn leaf(name, drawn, k) { bees::soaked(new_page(#{ name: name, size: vec2(global::W, global::H) }).add(drawn), k) }

// ---- writing in light ----

// `path`'s lines as light, `wide` across.
fn beam(path, wide, colour) {
	let out = new_path();
	for sub in path.subpaths() { if sub.length() >= 1.0 { out.append(new_tube(sub, |t| wide, #{ caps: "round" })); } }
	out.flood(#{ color: colour }, #{ fill_rule: "nonzero" })
}
// `text` as closed bands filling `shape` from its top, each letter knocked
// off true by `wild` (1 the keeper's hand).
fn bands(text, glyphs, shape, size, wide, align, wild) {
	let set = new_textbox(#{
		shape: shape, type: new_type_style(glyphs, size, #{ glyph_outline_gap: 0.115 }),
		style: new_style(bees::quill(1.0), new_handwriting_style()),
		paragraph: new_paragraph_style(#{ layout: "words", line_height: 1.02, align: align }),
	}).fill(glyphs.glyphs(text));
	assert(set.unplaced.is_empty(), `"${text}" doesn't fit in the dark at ${size}`);
	for glyph in set.placed {
		if !glyph.is_blank { glyph.translate_by(vec2(random_range(-1.0, 1.0) * size * 0.035, random_range(-1.0, 1.0) * size * 0.06) * wild); }
	}
	bees::as_bands(set.placed, wide)
}
fn lit(text, shape, size, align, colour) {
	new_canvas().add(bands(text, otm::mixed(), shape, size, size * 0.082, align, 1.0).flood(#{ color: colour }, #{ fill_rule: "nonzero" }))
}
fn shouted(text, shape, size, align, colour) {
	new_canvas().add(bands(text, otm::capitals(), shape, size, size * 0.105, align, 1.0).flood(#{ color: colour }, #{ fill_rule: "nonzero" }))
}
// `text` as bands in one line, `size` tall, its left end at 0 and its middle
// on y = 0.
fn row(text, glyphs, size, wide) {
	let set = new_textbox(#{
		center: vec2(3000.0, 0.0), width: 6000.0, height: size * 3.0, type: new_type_style(glyphs, size, #{ glyph_outline_gap: 0.115 }),
		style: new_style(bees::quill(1.0), new_handwriting_style()), paragraph: new_paragraph_style(#{ layout: "flat" }),
	}).fill(glyphs.glyphs(text));
	for glyph in set.placed {
		if !glyph.is_blank { glyph.translate_by(vec2(random_range(-1.0, 1.0) * size * 0.02, random_range(-1.0, 1.0) * size * 0.036)); }
	}
	let out = bees::as_bands(set.placed, wide);
	let b = out.bounds();
	out.translated(vec2(-b.min.x, -b.center.y))
}
// `text` along `line` from `from` in, in light, `size` tall, or
// as much less as lets it all on.
fn along(line, text, size, from, colour, k) {
	seed(k);
	let flat = row(text, otm::mixed(), size, size * 0.085);
	let long = line.length();
	let room = (long - from - 8.0) / flat.bounds().width;
	if room < 1.0 { flat = flat.scaled(vec2(room, room)); }
	let ways = line.points_along((long / 4.0).to_int());
	let last = ways.len() - 1;
	flat.warp(|p| {
		let t = ((p.x + from) / long * last).max(0.0).min(last - 0.001);
		let i = t.to_int();
		let a = ways[i];
		let b = ways[i + 1];
		a.position + (b.position - a.position) * (t - i) + vec2(0.0, p.y).rotated(a.angle)
	});
	new_canvas().add(flat.flood(#{ color: colour }, #{ fill_rule: "nonzero" }))
}

// ---- eyes ----

// One of Event 22's eyes in the dark, on its white.
fn eye(at, length, look, k) {
	let much = length / 178.0;
	let bare = new_curve([at + vec2(-98.0, 4.0) * much, at + vec2(0.0, -48.0) * much, at + vec2(98.0, 4.0) * much, at + vec2(0.0, 44.0) * much], #{ closed: true });
	new_canvas().add(bare.flood(#{ color: "#e6dfc6" }, #{ ragged: 1.5 })).add(otm::eye(at, length, look, k))
}

// ---- bats ----

// `points`, [x, y] or [x, y, cx, cy] curved to, and the same mirrored back.
fn mirrored(points) {
	let out = new_path().move_to(vec2(points[0][0], points[0][1]));
	for i in 1..points.len() {
		let p = points[i];
		if p.len() == 4 { out.quad_to(vec2(p[2], p[3]), vec2(p[0], p[1])); } else { out.line_to(vec2(p[0], p[1])); }
	}
	let i = points.len() - 1;
	while i > 0 {
		let p = points[i];
		let to = points[i - 1];
		if p.len() == 4 { out.quad_to(vec2(-p[2], p[3]), vec2(-to[0], to[1])); } else { out.line_to(vec2(-to[0], to[1])); }
		i -= 1;
	}
	out
}
// One with its wings out, a unit across, its head up, about its middle: its
// outline and its bones.
fn open_parts() {
	let shape = mirrored([[0.0, -0.105], [0.014, -0.11], [0.038, -0.185], [0.056, -0.10], [0.05, -0.05, 0.062, -0.07], [0.10, -0.055], [0.25, -0.18, 0.17, -0.15], [0.262, -0.215], [0.275, -0.18], [0.50, 0.05, 0.43, -0.15], [0.375, 0.145, 0.40, 0.045], [0.225, 0.175, 0.28, 0.075], [0.075, 0.165, 0.135, 0.09], [0.0, 0.25, 0.03, 0.18]]);
	let bones = new_path();
	for side in [-1.0, 1.0] {
		let p = |x, y| vec2(x * side, y);
		bones.append(new_curve([p.call(0.05, -0.02), p.call(0.15, -0.075), p.call(0.262, -0.165)]));
		bones.append(new_curve([p.call(0.262, -0.165), p.call(0.35, -0.03), p.call(0.375, 0.13)]));
		bones.append(new_curve([p.call(0.262, -0.165), p.call(0.265, 0.02), p.call(0.225, 0.16)]));
	}
	#{ shape: shape, bones: bones }
}
// One wrapped up in them, a unit from its feet to its ears, its head up.
fn shut_parts() {
	let shape = mirrored([[0.0, -0.42], [0.025, -0.42], [0.065, -0.52], [0.095, -0.40], [0.10, -0.32, 0.11, -0.36], [0.19, -0.18, 0.18, -0.28], [0.10, 0.28, 0.20, 0.08], [0.03, 0.40, 0.05, 0.36], [0.035, 0.50], [0.0, 0.46]]);
	let folds = new_path();
	for side in [-1.0, 1.0] { folds.append(new_curve([vec2(side * 0.13, -0.24), vec2(side * 0.035, -0.02), vec2(side * 0.03, 0.34)])); }
	folds.append(new_curve([vec2(-0.13, -0.24), vec2(0.0, -0.29), vec2(0.13, -0.24)]));
	#{ shape: shape, bones: folds }
}
// Either, `size` big at `at`, turned `angle` (0 head up), its eyes red if
// it's `watching`.
fn bat(at, size, angle, open, colour, watching) {
	let parts = if open { open_parts() } else { shut_parts() };
	let out = new_canvas();
	out.add(bees::placed(parts.shape, at, size, angle).flood(#{ color: colour }, #{ fill_rule: "nonzero" }));
	if size > 40.0 { out.add(beam(bees::placed(parts.bones, at, size, angle), (size * 0.012).max(1.3), global::NIGHT)); }
	if watching {
		let y = if open { -0.075 } else { -0.375 };
		let eyes = new_path();
		for side in [-1.0, 1.0] { eyes.append(new_circle(vec2(side * if open { 0.021 } else { 0.04 }, y), if open { 0.011 } else { 0.019 })); }
		out.add(bees::placed(eyes, at, size, angle).flood(#{ color: "#c8301f" }));
	}
	out
}

// ---- moons ----

// Her on a night of the month, 15 full, `r` across half: what's lit of her.
fn phase(at, r, day) {
	let out = [];
	let edge = (day / 15.0 * PI()).cos();
	for i in 0..=24 { let a = -PI() / 2.0 + PI() * i / 24.0; out.push(at + vec2(a.cos(), a.sin()) * r); }
	for i in 0..=24 { let a = PI() / 2.0 - PI() * i / 24.0; out.push(at + vec2(a.cos() * edge, a.sin()) * r); }
	new_polyline(out, #{ closed: true })
}
// `n` tallied in rows of five from `at`, the middle of the top one.
fn tallies(at, n) {
	let out = new_path();
	let left = n;
	let y = 0.0;
	while left > 0 {
		let here = left.min(5);
		let bars = here.min(4);
		let x0 = -(bars - 1) * 5.5;
		for i in 0..bars { out.append(new_line(at + vec2(x0 + i * 11.0 + random_range(-1.5, 1.5), y - 14.0 + random_range(-2.0, 2.0)), at + vec2(x0 + i * 11.0 + random_range(-1.5, 1.5), y + 14.0 + random_range(-2.0, 2.0)))); }
		if here == 5 { out.append(new_line(at + vec2(-27.0, y + 8.0), at + vec2(27.0, y - 9.0))); }
		left -= here;
		y += 40.0;
	}
	out
}
