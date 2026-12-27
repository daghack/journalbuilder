// The Moon's Own Country: its inks and the ways its pictures are drawn, by
// brush and pen a mark at a time: washes laid loose first, then the drawing
// in ink over them, never quite on them, then the darks by a dry brush.
// import "lib/moons_own_country" as moon;

// Indigo to draw with, teal and terracotta across the wheel from each other,
// ochre between, gold and vermilion for a touch.
export const INK = "#161a33";
export const NIGHT = "#0a1420";
export const TEAL = "#157a78";
export const PALE = "#4fc0b0";
export const CLAY = "#b4502c";
export const SAND = "#d08a3a";
export const GOLD = "#d79a24";
export const PLUM = "#5b3358";
export const RED = "#c22e20";

// A hand going back over its line `times`, each go starting and ending
// somewhere else by about `astray`.
fn again(times, astray) { new_handwriting_style(#{ passes: times, pass_end_jitter: astray, stroke_warp: 1.0, stroke_warp_length: 140.0 }) }
fn loose() { again(1, 3.0) }
fn scratch(colour, size) { new_brush_style(colour, "Ink Pen", #{ brush_size: size, min_pressure: 0.12, max_pressure: 0.72, pressure_profile: "taper", pressure_wander: 0.25, pressure_wander_length: 80.0 }) }
fn flick(colour, size) {
	let out = new_style(scratch(colour, size * 0.62), again(2, 3.5));
	out.pressure_profile = "ramp";
	out
}
// From `from` to `to` along `at` (points evenly along a line, and which way
// it's going at each), `off` to one side of it to begin with and `then` by
// the end, run on straight past either end by `past`.
fn stretch(at, from, to, off, then, past) {
	let last = at.len() - 1;
	let i = from.max(0).min(last); let j = to.max(0).min(last);
	let every = ((j - i) / 9).max(1).min(2);
	let points = [];
	for k in i..=j { if (k - i) % every == 0 || k == j { let t = (k - i) / (j - i).max(1).to_float(); points.push(at[k].position + vec2(0.0, 1.0).rotated(at[k].angle) * (off + (then - off) * t)); } }
	if points.len() < 2 { return (); }
	points[0] -= vec2(1.0, 0.0).rotated(at[i].angle) * past;
	points[points.len() - 1] += vec2(1.0, 0.0).rotated(at[j].angle) * past;
	new_curve(points)
}
fn astray(k) { random_range(-1.0, 1.0) * k }
// `path` sketched: felt for in short goes that overlap, run on past each
// other and don't agree, a fainter one or two over the whole of it.
fn sketch(path, colour, size) {
	let out = new_canvas();
	for sub in path.subpaths() {
		let long = sub.length();
		if long < 1.0 { continue; }
		let n = (long / 7.0).to_int().max(6).min(220);
		let at = sub.points_along(n);
		let off = (0.7 + size * 0.62).min(4.2) * (long / 90.0).min(1.0).max(0.35);
		let thin = new_style(scratch(colour, (0.40 + size * 0.17).min(size)), loose());
		let firm = new_style(scratch(colour, (0.45 + size * 0.36).min(size)), loose());
		if long < 130.0 {
			for i in 0..2 { let l = stretch(at, 0, n, astray(off), astray(off), 1.0 + random() * long * 0.05); if l != () { out.add(l, if i == 0 { firm } else { thin }); } }
			continue;
		}
		let reach = (random_range(120.0, 190.0) / long * n).to_int().max(6);
		let from = -(reach * random() * 0.5).to_int();
		while from < n - 3 {
			let to = from + (reach * random_range(0.85, 1.35)).to_int();
			let l = stretch(at, from, to, astray(off), astray(off), random_range(3.0, 13.0));
			if l != () { out.add(l, firm); }
			if random() < 0.55 { let l = stretch(at, from + reach / 4, to + reach / 5, astray(off * 1.9), astray(off * 1.9), random_range(4.0, 18.0)); if l != () { out.add(l, thin); } }
			from = to - (reach * random_range(0.12, 0.34)).to_int().max(1);
		}
		if long < 700.0 { let l = stretch(at, 0, n, astray(off * 1.6), astray(off * 1.6), random_range(4.0, 16.0)); if l != () { out.add(l, thin); } }
	}
	out
}
// A dark `size` heavy down `path`, scrubbed in: quick strokes side by side,
// none the whole length, the page showing between.
fn scrub(path, colour, size) {
	let out = new_canvas();
	for sub in path.subpaths() {
		let long = sub.length();
		if long < 1.0 { continue; }
		let n = (long / 8.0).to_int().max(8).min(200);
		let at = sub.points_along(n);
		let across = (2.0 + size * 0.85).to_int().min(16);
		let wide = size * 3.0;
		for i in 0..across {
			let side = ((i + 0.5) / across - 0.5) * wide;
			let length = random_range(0.40, 0.80);
			let from = random() * (1.0 - length);
			let l = stretch(at, (from * n).to_int(), ((from + length) * n).to_int(), side + astray(wide * 0.10), side * random_range(0.5, 1.05) + astray(wide * 0.12), random_range(1.0, 5.0 + size * 0.5));
			if l != () { out.add(l, new_style(scratch(colour, (0.7 + size * 0.115 * random_range(0.6, 1.3)).min(size)), loose())); }
		}
	}
	out
}
fn strandy(path, colour, size) { scrub(path, colour, size * 0.55) }
// A hair or a feather from its root: pressed down, and lifted off to nothing.
fn hair(points, colour, size) {
	let back = [];
	for i in 0..points.len() { back.push(points[points.len() - 1 - i]); }
	new_canvas().add(new_curve(back), flick(colour, size))
}
fn bristles(colour, size) {
	new_brush_style(colour, "Flying White", #{ brush_size: size, min_pressure: 0.12, max_pressure: 0.72, pressure_profile: "taper", pressure_wander: 0.35, pressure_wander_length: 60.0 })
}
// Colour put on quickly, off its lines (laid), then scribbled over and past
// them (coloured), but where it's pale, which a pen would darken.
fn laid(shape, colour) {
	let box = shape.bounds();
	let k = (box.width.min(box.height) / 160.0).min(1.0);
	new_canvas().add(shape.flood(#{ color: colour }, #{ texture: "wash", ragged: 0.8 + 3.0 * k, offset: vec2(astray(1.0 + 6.0 * k), astray(1.0 + 5.0 * k)) }))
}
fn coloured(shape, colour) {
	let out = laid(shape, colour);
	let box = shape.bounds();
	let small = box.width.min(box.height);
	if type_of(colour) == "string" && (colour.starts_with("#e") || colour.starts_with("#f")) { return new_canvas().add(shape.flood(#{ color: colour }, #{ ragged: 1.5 })).add(out); }
	let gap = (small / 9.0).max(4.0).min(13.0);
	out.add(shape.hatch(gap, #{ angle: random_range(-1.15, -0.7), roughness: gap * 1.5, bow: gap * 0.5 }), new_style(scratch(colour, gap * 0.17), again(1, gap * 0.5)));
	out
}
fn pencil(path) { new_canvas().add(path, new_style(new_brush_style("#4c3f45", "Pencil", #{ brush_size: 2.4, min_pressure: 0.45, max_pressure: 0.76, pressure_profile: "taper", pressure_wander: 0.3 }), again(2, 9.0))) }
// Finding where something round goes: rings that miss each other, and the
// cross through them.
fn found(at, across, down, turn) {
	let out = new_canvas();
	for i in 0..3 {
		let from = random() * 6.0; let k = random_range(0.97, 1.06); let c = at + vec2(astray(5.0), astray(5.0)); let ring = [];
		for j in 0..=20 { let a = from + j * random_range(0.335, 0.340); ring.push(c + vec2(a.cos() * across, a.sin() * down).rotated(turn) * k); }
		out.add(pencil(new_curve(ring)));
	}
	for d in [vec2(across * 1.22, 0.0), vec2(0.0, down * 1.22)] { out.add(pencil(new_line(at - d.rotated(turn), at + d.rotated(turn)))); }
	out
}
// What of `shape` is left when it's moved by `lit`, toward the light, its
// shadow side, scratched across.
fn shade(shape, lit, gap, angle, colour) {
	let dark = shape.copy().subtract(shape.copy().translate_by(lit));
	new_canvas().add(dark.hatch(gap, #{ angle: angle, roughness: gap * 1.2, bow: gap * 0.4 }), new_style(new_brush_style(colour, "Ink Pen", #{ brush_size: 1.15, min_pressure: 0.35, max_pressure: 0.65, pressure_profile: "taper", pressure_wander: 0.3 }), again(1, 2.5)))
}
fn wash(colour, size) {
	new_style(new_brush_style(colour, "Rough Watercolor", #{ brush_size: size, min_pressure: 0.35, max_pressure: 0.75, pressure_profile: "taper", pressure_wander: 0.2 }), loose())
}
fn wet(colour, size) {
	let out = wash(colour, size);
	out.brush = "Smooth Watercolor";
	out
}

fn vecs(list) { list.map(|p| vec2(p[0], p[1])) }
fn line(list) { new_curve(vecs(list)) }
// Part of a curve, from `a` to `b` of the way along it.
fn part(path, a, b) {
	let n = 48;
	let all = path.points_along(n).map(|q| q.position);
	let i = (a.max(0.0) * (n - 1)).floor().to_int();
	let j = (b.min(1.0) * (n - 1)).ceiling().to_int();
	let some = [];
	for k in i..=j { if (k - i) % 4 == 0 || k == j { some.push(all[k]); } }
	if some.len() < 2 { some = [all[i], all[(i + 1).min(n - 1)]]; }
	new_curve(some)
}
// Where a line `t` of the way from line `a` to line `b` runs, both of as
// many points.
fn across(a, b, t) {
	let out = [];
	for i in 0..a.len() { out.push(vec2(a[i][0] + (b[i][0] - a[i][0]) * t, a[i][1] + (b[i][1] - a[i][1]) * t)); }
	new_curve(out)
}
// Folds: a line at each of `at`, running from `a` toward `b`, each begun
// and left off anywhere within `ragged` of its ends.
fn folds(a, b, at, ragged) {
	let out = [];
	for t in at { out.push(part(across(a, b, t), random() * ragged, 1.0 - random() * ragged)); }
	out
}
fn evenly(n, from, to, astray) {
	let out = [];
	for i in 0..n { out.push(from + (to - from) * (i + 0.5 + (random() - 0.5) * astray) / n); }
	out
}

// ---- things more than one page has ----

// Gold leaf along `spine`, as wide as `widths` says, its edges drawn on it
// after, not quite where it lies.
fn gilded(spine, widths) {
	let out = new_canvas();
	let band = new_tube(spine, widths, #{ caps: "round" });
	out.add(band.flood(#{ color: new_gradient(["#f0c65a", global::GOLD, "#a8641c"], #{ vertical: true }) }, #{ texture: "leaf", ragged: 0.6 }));
	out.add(sketch(band.copy().translate_by(vec2(1.5, -1.0)), global::INK, 2.2));
	out
}
// A disc of brushed black, a light down one side of it.
fn black_moon(at, r) {
	let out = new_canvas();
	let round = |k, from, to| { let ring = []; for j in 0..=20 { let a = from + (to - from) * j / 20.0; ring.push(at + vec2(a.cos(), a.sin()) * (r * (k + 0.012 * random()))); } new_curve(ring) };
	out.add(new_circle(at, r * 0.76).flood(#{ color: global::NIGHT }, #{ ragged: (r * 0.03).min(4.0), offset: vec2(astray(r * 0.03), astray(r * 0.03)) }));
	for (k, i) in [0.30, 0.62, 0.83, 0.90] { out.add(scrub(round.call(k, 2.3 + i * 0.7, 2.3 + i * 0.7 + PI() * 2.2), global::NIGHT, r * 0.088)); }
	for (k, i) in [0.95, 0.85, 0.74, 0.62, 0.52] { out.add(scrub(round.call(k, 2.25 + i * 0.13, 4.5 - i * 0.2), global::PALE, r * (0.020 - 0.002 * i))); }
	out
}
// Small moons, `n` of them, along from `at`.
fn moons(n, at, r) {
	let out = new_canvas();
	for i in 0..n {
		let c = at + vec2(i * r * 2.9, (random() - 0.5) * r * 0.5);
		out.add(new_circle(c, r * 0.72).flood(#{ color: global::NIGHT }));
		let ring = []; for j in 0..=12 { let a = 1.0 + random() * 0.05 + j * PI() * 2.2 / 12.0; ring.push(c + vec2(a.cos(), a.sin()) * r * 0.78); }
		out.add(scrub(new_curve(ring), global::NIGHT, r * 0.15));
		let lit = []; for j in 0..=6 { let a = 2.4 + j * 1.9 / 6.0; lit.push(c + vec2(a.cos(), a.sin()) * r * 0.7); }
		out.add(sketch(new_curve(lit), global::PALE, r * 0.09));
	}
	out
}
// A face, eyes cast down, a head high about `at`: `k` its height, leant `turn`.
fn face_at(at, k, turn) { |list| new_curve(list.map(|p| at + vec2(p[0], p[1]).rotated(turn) * k)) }
const JAW = [[-0.235, -0.46], [-0.30, -0.27], [-0.318, -0.14], [-0.282, -0.03], [-0.302, 0.07], [-0.265, 0.24], [-0.185, 0.39], [-0.09, 0.485], [0.015, 0.485], [0.18, 0.375], [0.33, 0.15]];
fn face_shape(at, k, turn) {
	let points = part(face_at(at, k, turn).call(global::JAW), 0.0, 1.0).points_along(30).map(|q| q.position);
	let over = [[0.33, 0.15], [0.41, -0.08], [0.37, -0.34], [0.22, -0.52], [0.02, -0.59], [-0.15, -0.55], [-0.235, -0.46]];
	for q in face_at(at, k, turn).call(over).points_along(30) { points.push(q.position); }
	new_polyline(points, #{ closed: true })
}
fn features(at, k, turn) {
	let out = new_canvas();
	let on = face_at(at, k, turn);
	let s = k / 340.0;
	let ink = global::INK;
	let put = |list, style| { out.add(on.call(list), style); };
	put.call([[0.24, -0.28], [0.29, 0.0], [0.22, 0.22], [0.08, 0.40]], wash(global::CLAY, 11.0 * s));
	put.call([[-0.10, -0.12], [-0.07, 0.02], [-0.08, 0.10]], wash(global::CLAY, 6.0 * s));
	put.call([[-0.27, -0.02], [-0.21, 0.0], [-0.15, -0.02]], wash(global::PLUM, 5.0 * s));
	put.call([[0.0, -0.03], [0.10, -0.01], [0.2, -0.04]], wash(global::PLUM, 6.0 * s));
	put.call([[0.27, 0.10], [0.18, 0.32], [0.04, 0.45]], wash(global::PLUM, 7.0 * s));
	out.add(sketch(on.call(global::JAW), ink, 4.0 * s));
	out.add(sketch(on.call([[-0.15, -0.10], [-0.145, 0.0], [-0.178, 0.11], [-0.180, 0.15], [-0.135, 0.175]]), ink, 2.6 * s));
	out.add(sketch(on.call([[-0.135, 0.172], [-0.105, 0.160], [-0.072, 0.172], [-0.052, 0.140], [-0.070, 0.110]]), ink, 2.2 * s));
	out.add(sketch(on.call([[-0.022, -0.015], [0.03, 0.022], [0.10, 0.036], [0.165, 0.016], [0.215, -0.030]]), ink, 4.8 * s));
	out.add(sketch(on.call([[-0.005, -0.060], [0.09, -0.095], [0.195, -0.055]]), ink, 1.9 * s));
	out.add(sketch(on.call([[-0.275, -0.008], [-0.225, 0.028], [-0.160, 0.000]]), ink, 4.0 * s));
	out.add(sketch(on.call([[-0.268, -0.050], [-0.218, -0.070], [-0.160, -0.042]]), ink, 1.7 * s));
	for i in 0..9 { let t = i / 8.0; let x = 0.01 + 0.205 * t; let y = 0.012 + 0.09 * t * (1.0 - t) - 0.02 * t; out.add(sketch(on.call([[x, y], [x + 0.008 + 0.018 * t, y + 0.026], [x + 0.022 + 0.04 * t, y + 0.042 - 0.01 * t]]), ink, 1.7 * s)); }
	for i in 0..6 { let t = i / 5.0; let x = -0.268 + 0.10 * t; let y = 0.004 + 0.07 * t * (1.0 - t); out.add(sketch(on.call([[x, y], [x - 0.012, y + 0.020], [x - 0.026 + 0.01 * t, y + 0.032]]), ink, 1.5 * s)); }
	out.add(scrub(on.call([[-0.03, -0.135], [0.08, -0.198], [0.25, -0.120]]), ink, 4.4 * s));
	out.add(scrub(on.call([[-0.155, -0.140], [-0.225, -0.182], [-0.300, -0.128]]), ink, 3.4 * s));
	put.call([[-0.180, 0.290], [-0.115, 0.275], [0.0, 0.292]], wet(global::RED, 3.4 * s));
	put.call([[-0.160, 0.313], [-0.105, 0.323], [-0.030, 0.311]], wash(global::RED, 4.6 * s));
	out.add(sketch(on.call([[-0.192, 0.286], [-0.142, 0.280], [-0.115, 0.290], [-0.085, 0.281], [0.022, 0.292]]), ink, 2.6 * s));
	out.add(sketch(on.call([[-0.178, 0.268], [-0.140, 0.250], [-0.115, 0.261], [-0.088, 0.249], [-0.03, 0.264]]), ink, 1.5 * s));
	out.add(sketch(on.call([[-0.150, 0.336], [-0.10, 0.348], [-0.045, 0.334]]), ink, 1.8 * s));
	for i in 0..13 { let t = i / 12.0; let x = 0.32 - 0.20 * t * t; let y = 0.04 + 0.33 * t; out.add(sketch(on.call([[x, y], [x - 0.045, y + 0.012], [x - 0.08 - 0.03 * random(), y + 0.004]]), ink, 1.3 * s)); }
	// The marks her people wear, in teal.
	for i in 0..3 { let x = -0.105 + (i - 1) * 0.026; out.add(sketch(on.call([[x, 0.375], [x + 0.004, 0.405], [x + 0.010, 0.448 - 0.018 * (i - 1).abs()]]), global::TEAL, 2.4 * s)); }
	for side in [[0.045, 0.085], [0.085, 0.098], [0.125, 0.092], [0.165, 0.076]] { out.add(new_circle(on.call([side, [side[0] + 0.01, side[1]]]).points_along(2)[0].position, 2.7 * s).flood(#{ color: global::TEAL })); }
	out.add(sketch(on.call([[-0.085, -0.300], [-0.088, -0.255], [-0.098, -0.200]]), global::TEAL, 3.0 * s));
	out
}
// Somebody walking, `h` tall, their feet at `at`: a robe in a few strokes, a
// staff, a lamp on it. `way` is 1 for right, -1 for left.
fn walker(at, h, way, robe, lit) {
	let out = new_canvas();
	let p = |x, y| at + vec2(x * way, -y) * h;
	if lit { out.add(new_circle(p.call(0.43, 0.83), h * 0.10).flood(#{ color: "rgba(233, 172, 52, 0.45)" }, #{ soft: h * 0.12 })); }
	for (x, i) in [-0.22, -0.13, -0.03, 0.08, 0.16] {
		let to = p.call(x, 0.02 + 0.03 * random());
		out.add(new_curve([p.call(0.02, 0.80), p.call(0.02 + x * 0.42, 0.50), to]), flick(if i % 3 == 1 { robe } else { global::INK }, h * 0.052));
	}
	out.add(sketch(new_curve([p.call(-0.10, 0.74), p.call(-0.055, 0.93), p.call(0.05, 1.0), p.call(0.115, 0.90), p.call(0.05, 0.78)]), robe, h * 0.050));
	out.add(sketch(new_curve([p.call(0.0, 0.70), p.call(0.12, 0.60), p.call(0.27, 0.62)]), robe, h * 0.030));
	out.add(sketch(new_curve([p.call(0.30, 0.0), p.call(0.27, 0.6), p.call(0.29, 1.08), p.call(0.38, 1.13), p.call(0.43, 1.02), p.call(0.43, 0.92)]), global::INK, h * 0.015));
	out.add(new_circle(p.call(0.43, 0.83), h * 0.062).flood(#{ color: "#f3c04a" }));
	out.add(sketch(new_circle(p.call(0.43, 0.83), h * 0.066), global::INK, h * 0.012));
	out
}
// Letters said in the picture, one at a place.
fn letters(size, colour) {
	let glyphs = glyphset("loche_upper");
	#{ style: new_style(new_brush_style(colour, "Ink Pen", #{ brush_size: size * 0.060, min_pressure: 0.35, max_pressure: 0.7, pressure_profile: "taper" }), new_handwriting_style(#{ glyph_rotation_jitter: 0.07, glyph_position_jitter: [size * 0.03, size * 0.03], glyph_scale_jitter: 0.05 })), type: new_type_style(glyphs, size, #{ glyph_outline_gap: 0.115 }), paragraph: new_paragraph_style(#{ align: "center" }) }
}
// How far down the page a line is where it's nearest `x`.
fn height_at(path, x) {
	let best = vec2(1e9, 0.0);
	for q in path.points_along(240) { if (q.position.x - x).abs() < (best.x - x).abs() { best = q.position; } }
	best.y
}
// A closed shape smooth through its points but for corners at those `sharp`
// names.
fn shape(list, sharp) {
	let points = [];
	let run = [];
	for (p, i) in list {
		run.push(vec2(p[0], p[1]));
		if sharp.contains(i) && run.len() > 1 { for q in new_curve(run).points_along(run.len() * 6) { points.push(q.position); } run = [run[run.len() - 1]]; }
	}
	if sharp.is_empty() { return new_curve(run, #{ closed: true }); }
	run.push(vec2(list[0][0], list[0][1]));
	for q in new_curve(run).points_along(run.len() * 6) { points.push(q.position); }
	new_polyline(points, #{ closed: true })
}
// A letter in the picture, laid in body colour so it shows on any ground.
fn cut_letter(letter, at, size, colour) {
	let glyph = glyphset("loche_upper").glyph(letter);
	let out = new_canvas();
	let turn = (random() - 0.5) * 0.14;
	for sub in glyph.path().subpaths() {
		let line = sub.scaled(vec2(size / 2.0, size / 2.0)).rotated(vec2(0.0, 0.0), turn).translated(at);
		out.add(new_tube(line, |t| size * 0.125 * (0.6 + 0.4 * (t * PI()).sin()), #{ caps: "round" }).flood(#{ color: colour }));
	}
	out
}
// A tower on its foot at `at`, `h` to its shoulder, a dome on it `r` round
// and a horned moon on that.
fn tower(at, h, r, wall, roof, ink, k) {
	let out = new_canvas();
	let w = r * 0.72;
	let c = vec2(at.x, at.y - h);
	let body = new_polyline([vec2(at.x - w * 1.08, at.y), vec2(at.x - w, c.y), vec2(at.x + w, c.y), vec2(at.x + w * 1.08, at.y)], #{ closed: true });
	out.add(coloured(body, wall));
	out.add(scrub(new_line(vec2(at.x + w * 0.62, c.y + r * 0.3), vec2(at.x + w * 0.70, at.y - 4.0)), ink, r * 0.17));
	for x in [-1.04, 1.04] { out.add(sketch(new_curve([vec2(c.x + w * x, c.y), vec2(c.x + w * x * 1.02, c.y + h * 0.5), vec2(c.x + w * x * 1.05, at.y)]), ink, k)); }
	let dome = [vec2(-0.80, 0.02), vec2(-1.02, -0.45), vec2(-0.86, -0.95), vec2(-0.36, -1.40), vec2(0.0, -2.0), vec2(0.36, -1.40), vec2(0.86, -0.95), vec2(1.02, -0.45), vec2(0.80, 0.02)].map(|p| c + p * r);
	out.add(coloured(new_polyline(new_curve(dome).points_along(36).map(|q| q.position), #{ closed: true }), roof));
	out.add(scrub(new_curve([c + vec2(0.22, -0.05) * r, c + vec2(0.62, -0.5) * r, c + vec2(0.42, -1.0) * r, c + vec2(0.06, -1.5) * r]), ink, r * 0.16));
	out.add(sketch(new_curve([c + vec2(-0.42, -0.1) * r, c + vec2(-0.62, -0.5) * r, c + vec2(-0.42, -1.0) * r]), "#f3e2b4", k * 0.9));
	out.add(sketch(new_curve(dome), ink, k * 1.15));
	for y in [0.02, 0.20] { out.add(sketch(new_curve([c + vec2(-0.92, y) * r, c + vec2(0.0, y + 0.06) * r, c + vec2(0.92, y) * r]), ink, k)); }
	out.add(sketch(new_curve([c + vec2(-0.26, -2.62) * r, c + vec2(-0.16, -2.26) * r, c + vec2(0.16, -2.26) * r, c + vec2(0.26, -2.62) * r]), ink, k * 0.9));
	let rows = ((h - r) / (r * 1.5)).floor().to_int().max(0).min(6);
	for i in 0..rows {
		let y = c.y + r * (0.95 + 1.5 * i);
		let lit = random() < 0.6;
		let arch = new_polyline([vec2(-0.17, 0.34), vec2(-0.17, -0.10), vec2(0.0, -0.36), vec2(0.17, -0.10), vec2(0.17, 0.34)].map(|p| vec2(c.x - r * 0.12, y) + p * r), #{ closed: true });
		out.add(arch.flood(#{ color: if lit { "#f6c64f" } else { global::INK } }));
		out.add(sketch(arch, ink, k * 0.6));
	}
	out
}
// A lamp hung at `at`, its cage drawn on its light.
fn lamp(at, r) {
	let out = new_canvas();
	let p = |x, y| at + vec2(x, y) * r;
	let glass = new_curve([p.call(-0.5, -0.8), p.call(-0.95, 0.0), p.call(-0.5, 0.85), p.call(0.5, 0.85), p.call(0.95, 0.0), p.call(0.5, -0.8)], #{ closed: true });
	out.add(glass.flood(#{ color: new_gradient(["#fff3c4", "#f6c64f", "#d9862c"], #{ center: at, radius: r * 1.1 }) }));
	out.add(sketch(glass, global::INK, r * 0.075));
	for x in [-0.42, 0.0, 0.42] { out.add(sketch(new_curve([p.call(x * 0.8, -0.82), p.call(x * 1.5, 0.0), p.call(x * 0.8, 0.86)]), global::INK, r * 0.055)); }
	for y in [-0.88, 0.92] { out.add(sketch(new_curve([p.call(-0.62, y), p.call(0.0, y * 1.12), p.call(0.62, y)]), global::INK, r * 0.12)); }
	out.add(sketch(new_curve([p.call(-0.45, -0.95), p.call(0.0, -1.45), p.call(0.45, -0.95)]), global::INK, r * 0.08));
	for i in 0..3 { out.add(sketch(new_curve([p.call(-0.12 + 0.12 * i, 1.0), p.call(-0.16 + 0.16 * i, 1.35), p.call(-0.12 + 0.12 * i, 1.7)]), global::RED, r * 0.06)); }
	out
}
// Something round along a spine, as thick as `wide` says at each of its
// points: its colour, a dry dark down its far side, its two edges.
fn limb(spine, wide, colour) {
	let out = new_canvas();
	let points = vecs(spine);
	let band = new_tube(points, wide);
	out.add(coloured(band, colour));
	let line = new_curve(points);
	let n = 40;
	let at = line.points_along(n);
	let m = wide.len() - 1;
	let thick = |i| { let u = i * m / (n - 1.0); let a = u.floor().to_int().min(m - 1); wide[a] + (wide[a + 1] - wide[a]) * (u - a) };
	let beside = |k| { let o = []; for i in 0..n { if i % 3 == 0 || i == n - 1 { o.push(at[i].position + vec2(0.0, 1.0).rotated(at[i].angle) * (thick.call(i) * 0.5 * k)); } } new_curve(o) };
	let most = wide[m / 2];
	out.add(scrub(part(beside.call(-0.45), 0.05, 0.95), global::INK, most * 0.085));
	out.add(shade(band, vec2(most * 0.34, -most * 0.10), 8.0, 0.5, global::INK));
	out.add(scrub(part(beside.call(0.55), 0.1, 0.8), global::SAND, most * 0.045));
	out.add(sketch(beside.call(1.0), global::INK, 3.8));
	out.add(sketch(beside.call(-1.02), global::INK, 5.4));
	out
}
// A long leg, hip to foot, its knee knuckled and its foot spread.
fn leg(spine, k, colour) {
	let p = vecs(spine);
	let out = limb([[p[0].x, p[0].y], [(p[0].x + p[1].x) / 2.0, (p[0].y + p[1].y) / 2.0], [p[1].x, p[1].y], [(p[1].x + p[2].x) / 2.0, (p[1].y + p[2].y) / 2.0 - 10.0], [p[2].x, p[2].y], [(p[2].x + p[3].x) / 2.0, (p[2].y + p[3].y) / 2.0], [p[3].x, p[3].y]], [128.0 * k, 74.0 * k, 52.0 * k, 34.0 * k, 42.0 * k, 25.0 * k, 27.0 * k], colour);
	let foot = p[3];
	let hoof = new_polyline([foot + vec2(-13.0, -8.0) * k, foot + vec2(-34.0, 34.0) * k, foot + vec2(-6.0, 40.0) * k, foot + vec2(2.0, 24.0) * k, foot + vec2(10.0, 40.0) * k, foot + vec2(34.0, 32.0) * k, foot + vec2(14.0, -8.0) * k], #{ closed: true });
	out.add(hoof.flood(#{ color: global::INK }));
	for i in 0..7 { out.add(new_curve([foot + vec2(-14.0 + i * 5.0, -30.0) * k, foot + vec2(-18.0 + i * 6.0, -8.0) * k, foot + vec2(-26.0 + i * 8.0, 10.0) * k]), flick(global::INK, 3.6 * k)); }
	for i in 0..3 { out.add(sketch(new_curve([p[1] + vec2(-22.0, -12.0 + i * 12.0) * k, p[1] + vec2(0.0, -4.0 + i * 12.0) * k, p[1] + vec2(20.0, -14.0 + i * 12.0) * k]), global::INK, 2.4 * k)); }
	out
}
// A stoppered bottle hung at `at`, what's in it light to dark, and what it
// is drawn on it.
fn phial(at, r, filled, name) {
	let out = new_canvas();
	let p = |x, y| at + vec2(x, y) * r;
	out.add(new_circle(at, r * 1.15).flood(#{ color: "rgba(150, 220, 205, 0.28)" }, #{ soft: r * 0.7 }));
	out.add(new_tube([p.call(0.0, -3.3), p.call(0.06, -2.4), p.call(0.0, -1.7)], r * 0.045).flood(#{ color: global::GOLD }));
	let glass = new_curve([p.call(-0.26, -1.25), p.call(-0.30, -0.95), p.call(-0.82, -0.45), p.call(-0.96, 0.22), p.call(-0.62, 0.86), p.call(0.0, 1.02), p.call(0.62, 0.86), p.call(0.96, 0.22), p.call(0.82, -0.45), p.call(0.30, -0.95), p.call(0.26, -1.25)], #{ closed: true });
	out.add(laid(glass, new_gradient(filled, #{ center: p.call(-0.3, -0.2), radius: r * 1.5 })));
	out.add(scrub(new_curve([p.call(0.78, -0.25), p.call(0.80, 0.30), p.call(0.45, 0.80), p.call(-0.1, 0.92)]), global::INK, r * 0.075));
	out.add(new_tube([p.call(-0.62, -0.38), p.call(-0.78, 0.05), p.call(-0.68, 0.42)], |t| r * 0.13 * (t * PI()).sin() + 0.4).flood(#{ color: "#fffbe8" }));
	out.add(sketch(glass, "#e9d9ac", 3.0));
	out.add(coloured(new_polyline([p.call(-0.24, -1.72), p.call(-0.19, -1.16), p.call(0.19, -1.16), p.call(0.24, -1.72)], #{ closed: true }), "#b0713a"));
	out.add(gilded([p.call(-0.32, -1.18), p.call(0.0, -1.12), p.call(0.32, -1.18)], r * 0.13));
	let ink = if name == "milk" || name == "smoke" { global::NIGHT } else { "#f8e8bc" };
	let mark = |list, w| { out.add(new_tube(new_curve(list.map(|q| p.call(q[0], q[1]))), |t| r * w * (0.25 + 0.75 * (t * PI()).sin()), #{ caps: "round" }).flood(#{ color: ink })); };
	if name == "milk" { out.add(new_circle(p.call(0.02, 0.12), r * 0.42).subtract(new_circle(p.call(0.20, 0.04), r * 0.36)).flood(#{ color: ink })); mark.call([[0.30, -0.06], [0.33, 0.04], [0.30, 0.14], [0.26, 0.04], [0.30, -0.06]], 0.09); }
	if name == "smoke" { for x in [-0.32, 0.0, 0.32] { mark.call([[x, 0.62], [x + 0.18, 0.40], [x - 0.12, 0.14], [x + 0.16, -0.12], [x + 0.02, -0.38]], 0.12); } }
	if name == "adder" { mark.call([[-0.50, 0.56], [-0.14, 0.62], [0.30, 0.46], [0.04, 0.22], [-0.30, 0.10], [0.04, -0.12], [0.38, -0.26]], 0.17); mark.call([[0.38, -0.26], [0.52, -0.34], [0.60, -0.30]], 0.06); mark.call([[0.50, -0.32], [0.56, -0.44]], 0.05); }
	if name == "rose" { mark.call([[0.02, 0.06], [0.12, -0.02], [0.02, -0.12], [-0.13, 0.0], [-0.02, 0.18], [0.24, 0.08], [0.18, -0.20], [-0.10, -0.26], [-0.32, 0.02], [-0.12, 0.34], [0.28, 0.30]], 0.09); mark.call([[0.0, 0.36], [0.04, 0.56], [-0.02, 0.76]], 0.08); mark.call([[0.03, 0.56], [0.22, 0.46], [0.32, 0.52]], 0.10); }
	out
}
// The far and near edges of a band along `spine`, `wide` at its points, `k`
// of the way out to them.
fn edge_of(spine, wide, k) {
	let n = 90; let m = wide.len() - 1;
	let out = [];
	for (q, i) in new_curve(vecs(spine)).points_along(n) {
		let u = i * m / (n - 1.0); let a = u.floor().to_int().min(m - 1);
		if i % 3 == 0 || i == n - 1 { out.push(q.position + vec2(0.0, 1.0).rotated(q.angle) * ((wide[a] + (wide[a + 1] - wide[a]) * (u - a)) * 0.5 * k)); }
	}
	new_curve(out)
}
// A snake from its tail to its head, as thick as `wide` says.
fn serpent(spine, wide) {
	let out = new_canvas();
	out.add(laid(new_tube(vecs(spine), wide), "#2a9d7e"));
	out.add(scrub(edge_of(spine, wide, 0.62), "#bfe3a4", 3.6));
	out.add(scrub(edge_of(spine, wide, -0.72), global::INK, 5.0));
	out.add(sketch(edge_of(spine, wide, 1.0), global::INK, 3.6));
	out.add(sketch(edge_of(spine, wide, -1.0), global::INK, 4.6));
	let points = vecs(spine);
	let line = new_curve(points);
	let n = (line.length() / 26.0).to_int();
	let at = line.points_along(n);
	let m = wide.len() - 1;
	for i in 3..n - 2 {
		let u = i * m / (n - 1.0); let a = u.floor().to_int().min(m - 1); let w = wide[a] + (wide[a + 1] - wide[a]) * (u - a);
		let q = at[i]; let along = vec2(1.0, 0.0).rotated(q.angle); let up = vec2(0.0, 1.0).rotated(q.angle);
		let c = q.position + up * (w * 0.12 * if i % 2 == 0 { 1.0 } else { -1.0 });
		out.add(new_polyline([c - along * 12.0, c + up * w * 0.24, c + along * 12.0, c - up * w * 0.24], #{ closed: true }).flood(#{ color: global::NIGHT }, #{ ragged: 0.6 }));
		out.add(sketch(new_curve([q.position + up * w * 0.46 - along * 6.0, q.position + up * w * 0.30 + along * 3.0, q.position + up * w * 0.42 + along * 11.0]), "#cfe9b8", 1.8));
	}
	let head = at[n - 1]; let w = wide[m] * 1.0;
	let p = |x, y| head.position + vec2(x, y).rotated(head.angle) * w;
	let skull = new_curve([p.call(-0.5, -0.50), p.call(0.25, -0.78), p.call(1.0, -0.52), p.call(1.55, -0.10), p.call(1.55, 0.14), p.call(1.0, 0.50), p.call(0.25, 0.76), p.call(-0.5, 0.50)], #{ closed: true });
	out.add(coloured(skull, "#1f8f74"));
	out.add(sketch(skull, global::INK, 3.6));
	out.add(scrub(new_curve([p.call(0.1, 0.0), p.call(0.6, -0.26), p.call(1.1, -0.12)]), global::INK, w * 0.09));
	out.add(new_circle(p.call(0.82, 0.24), w * 0.17).flood(#{ color: "#f6c64f" }));
	out.add(sketch(new_line(p.call(0.70, 0.24), p.call(0.94, 0.24)), global::INK, 2.6));
	out.add(sketch(new_curve([p.call(1.55, 0.02), p.call(2.0, 0.10), p.call(2.35, -0.02)]), global::RED, 3.0));
	out.add(sketch(new_curve([p.call(2.35, -0.02), p.call(2.55, -0.22), p.call(2.75, -0.24)]), global::RED, 2.2));
	out.add(sketch(new_curve([p.call(2.35, -0.02), p.call(2.60, 0.06), p.call(2.78, 0.20)]), global::RED, 2.2));
	out
}
// A pale long body, scaled along its belly.
fn scaled_body(spine, wide) {
	let out = new_canvas();
	out.add(new_tube(vecs(spine), wide).flood(#{ color: "#f1e2bd" }));
	let line = new_curve(vecs(spine)); let m = wide.len() - 1;
	let n = (line.length() / 21.0).to_int();
	for (q, i) in line.points_along(n) {
		let u = i * m / (n - 1.0); let a = u.floor().to_int().min(m - 1); let w = wide[a] + (wide[a + 1] - wide[a]) * (u - a);
		let p = |x, y| q.position + vec2(x, y).rotated(q.angle);
		if i < 3 { continue; }
		out.add(sketch(new_curve([p.call(-7.0, w * 0.48), p.call(9.0, w * 0.30), p.call(-3.0, w * 0.10)]), global::INK, 2.8));
		for (y, k) in [-0.06, -0.24, -0.40] { if w > 40.0 { let x = if k % 2 == 0 { 10.0 } else { 0.0 }; out.add(sketch(new_curve([p.call(x - 7.0, w * (y + 0.08)), p.call(x + 5.0, w * y), p.call(x - 7.0, w * (y - 0.08))]), if (i + k) % 4 == 0 { global::TEAL } else { global::CLAY }, 1.9)); } }
	}
	out.add(sketch(edge_of(spine, wide, 0.09), global::INK, 2.2));
	out.add(scrub(edge_of(spine, wide, 0.78), global::PLUM, 5.0));
	out.add(sketch(edge_of(spine, wide, 1.0), global::INK, 5.0));
	out.add(sketch(edge_of(spine, wide, -1.0), global::INK, 4.0));
	out
}
// A long horned head, turned left, its neck joining it about (318, 590).
fn beast_head(coat, warm, awake) {
	let out = new_canvas();
	out.add(scrub(line([[330, 520], [372, 516], [398, 540], [366, 552], [336, 544]]), warm, 9.0));
	out.add(sketch(line([[330, 520], [372, 512], [402, 540], [366, 554], [336, 544]]), global::INK, 2.8));
	let head = shape([[346, 560], [318, 512], [262, 520], [196, 574], [142, 632], [136, 668], [172, 684], [232, 662], [296, 640], [340, 616]], []);
	out.add(head.flood(#{ color: coat }));
	out.add(coloured(head, coat));
	out.add(line([[186, 604], [240, 562], [300, 544]]), wash(warm, 8.0));
	out.add(sketch(head, global::INK, 4.0));
	out.add(scrub(line([[196, 640], [246, 622], [296, 624]]), global::INK, 5.0));
	out.add(sketch(line([[142, 664], [178, 654], [212, 656]]), global::INK, 2.6));
	out.add(sketch(line([[152, 634], [162, 628], [170, 636]]), global::INK, 3.4));
	if awake {
		out.add(shape([[232, 584], [256, 566], [286, 574], [260, 592]], [0, 2]).flood(#{ color: "#f6c64f" }));
		out.add(new_ellipse(vec2(258.0, 579.0), 5.0, 11.0).flood(#{ color: global::NIGHT }));
		out.add(sketch(line([[228, 586], [256, 564], [292, 574]]), global::INK, 5.0));
		out.add(sketch(line([[232, 586], [260, 594], [286, 576]]), global::INK, 2.6));
	} else {
		out.add(sketch(line([[238, 578], [258, 590], [284, 574]]), global::INK, 5.0));
		out.add(sketch(line([[234, 562], [260, 556], [290, 560]]), global::INK, 2.6));
		for i in 0..5 { let x = 242.0 + i * 9.0; out.add(sketch(line([[x, 584 + (2 - (i - 2).abs()) * 2], [x - 5.0, 596], [x - 9.0, 604]]), global::INK, 1.7)); }
	}
	out.add(gilded(vecs([[292, 516], [240, 470], [232, 400], [282, 352]]), |t| 22.0 * (1.0 - t) ** 0.8 + 2.0));
	out.add(gilded(vecs([[322, 512], [372, 460], [372, 392], [318, 350]]), |t| 22.0 * (1.0 - t) ** 0.8 + 2.0));
	out
}
// A lamp at `at` with an eye where its flame would be, looking `look` (left
// to right, -1 to 1).
fn eyed_lamp(at, r, look) {
	let out = new_canvas();
	let p = |x, y| at + vec2(x, y) * r;
	let glass = new_curve([p.call(-0.42, -0.95), p.call(-1.0, -0.2), p.call(-0.86, 0.5), p.call(-0.36, 1.0), p.call(0.36, 1.0), p.call(0.86, 0.5), p.call(1.0, -0.2), p.call(0.42, -0.95)], #{ closed: true });
	out.add(coloured(glass, new_gradient(["#fff1bd", "#f4b93f", "#c4622a"], #{ center: at, radius: r * 1.12 })));
	for x in [-0.62, 0.62] { out.add(sketch(new_curve([p.call(x * 0.6, -0.95), p.call(x * 1.34, -0.1), p.call(x * 0.6, 0.98)]), global::INK, r * 0.05)); }
	let lid = |k| [p.call(-0.74, 0.06), p.call(-0.34, -0.36 * k), p.call(0.08, -0.46 * k), p.call(0.48, -0.26 * k), p.call(0.76, 0.02)];
	let under = [p.call(0.76, 0.02), p.call(0.40, 0.30), p.call(0.0, 0.38), p.call(-0.42, 0.28), p.call(-0.74, 0.06)];
	let white = []; for q in new_curve(lid.call(1.0)).points_along(20) { white.push(q.position); } for q in new_curve(under).points_along(20) { white.push(q.position); }
	let white = new_polyline(white, #{ closed: true });
	out.add(white.flood(#{ color: "#fdf3da" }));
	for i in 0..5 { let s = if i % 2 == 0 { -1.0 } else { 1.0 }; let y = -0.12 + 0.07 * i; out.add(sketch(new_curve([p.call(s * 0.66, 0.03 + y * 0.3), p.call(s * 0.50, y * 0.7), p.call(s * (0.36 + 0.08 * random()), y)]), global::RED, 1.5)); }
	let c = p.call(look * 0.18, -0.03);
	let iris = new_circle(c, r * 0.36).intersect(white);
	out.add(iris.flood(#{ color: new_gradient([global::PALE, global::TEAL, "#0b3a40"], #{ center: c, radius: r * 0.37 }) }));
	for i in 0..14 { let a = i * PI() / 7.0 + 0.1 * random(); let d = vec2(a.cos(), a.sin()); if white.contains(c + d * r * 0.33) { out.add(sketch(new_line(c + d * r * 0.17, c + d * r * (0.27 + 0.06 * random())), global::INK, 1.5)); } }
	out.add(new_ellipse(c, r * 0.085, r * 0.24).flood(#{ color: global::NIGHT }));
	out.add(new_circle(c + vec2(-0.12, -0.14) * r, r * 0.055).flood(#{ color: "#fffdf0" }));
	out.add(sketch(new_curve(lid.call(1.0)), global::INK, r * 0.085));
	out.add(sketch(new_curve(lid.call(1.5)).translated(vec2(0.0, r * 0.02)), global::INK, r * 0.034));
	out.add(sketch(new_curve(under), global::INK, r * 0.045));
	for y in [-1.0, 1.05] { out.add(gilded([p.call(-0.50, y), p.call(0.0, y * 1.05), p.call(0.50, y)], r * 0.15)); }
	out.add(gilded([p.call(-0.34, -1.08), p.call(-0.14, -1.34), p.call(0.0, -1.42)], r * 0.07)); out.add(gilded([p.call(0.34, -1.08), p.call(0.14, -1.34), p.call(0.0, -1.42)], r * 0.07));
	out
}
// A moth, `r` across a wing.
fn moth(at, r, turn) {
	let out = new_canvas();
	for side in [-1.0, 1.0] {
		let p = |x, y| at + vec2(x * side, y).rotated(turn) * r;
		for w in [[[0.05, 0.0], [0.5, -0.7], [1.15, -0.72], [0.95, -0.15], [0.3, 0.12]], [[0.05, 0.05], [0.5, 0.05], [0.82, 0.42], [0.5, 0.86], [0.18, 0.5]]] {
			let wing = new_curve(w.map(|q| p.call(q[0], q[1])), #{ closed: true });
			out.add(coloured(wing, "#ecd6a0"));
			out.add(sketch(wing, global::CLAY, r * 0.06));
		}
		out.add(new_circle(p.call(0.74, -0.42), r * 0.13).flood(#{ color: global::RED }));
		out.add(new_tube([p.call(0.02, -0.35), p.call(0.16, -0.62), p.call(0.34, -0.74)], 1.8).flood(#{ color: "#ecd6a0" }));
	}
	let p = |x, y| at + vec2(x, y).rotated(turn) * r;
	out.add(new_tube([p.call(0.0, -0.38), p.call(0.0, 0.1), p.call(0.0, 0.62)], [r * 0.18, r * 0.24, r * 0.05]).flood(#{ color: "#7a4a30" }));
	out
}
// Somebody sat on the ground with their back to you, their head tipped up,
// `r` across the shoulders, lamplight down their edges.
fn sitter(at, r, robe) {
	let out = new_canvas();
	let p = |x, y| at + vec2(x, y) * r;
	let back = [p.call(-1.05, 1.6), p.call(-0.98, 0.7), p.call(-0.74, 0.12), p.call(-0.34, -0.12), p.call(-0.30, -0.42), p.call(-0.16, -0.68), p.call(0.08, -0.72), p.call(0.30, -0.50), p.call(0.32, -0.16), p.call(0.72, 0.10), p.call(0.98, 0.7), p.call(1.05, 1.6)];
	out.add(coloured(new_polyline(new_curve(back).points_along(50).map(|q| q.position), #{ closed: true }), robe));
	for (x, i) in [-0.62, -0.30, 0.04, 0.36, 0.66] { out.add(scrub(new_curve([p.call(x * 0.22, -0.02), p.call(x * 0.75, 0.55), p.call(x * 1.08, 1.5)]), global::INK, r * (0.06 + 0.035 * (i % 2)))); }
	for x in [-0.8, -0.5, -0.15, 0.2, 0.52, 0.84] { out.add(sketch(new_curve([p.call(x * 0.35 + 0.05 * random(), 0.05), p.call(x * 0.8, 0.5), p.call(x, 1.0 + 0.4 * random())]), global::INK, 2.6)); }
	out.add(scrub(new_curve([p.call(-0.20, -0.52), p.call(0.0, -0.30), p.call(0.24, -0.40)]), global::INK, r * 0.05));
	out.add(scrub(new_curve([p.call(-0.26, -0.30), p.call(0.02, -0.08), p.call(0.28, -0.20)]), global::INK, r * 0.06));
	out.add(sketch(new_curve(back), global::INK, 5.0));
	out.add(scrub(part(new_curve(back).translated(vec2(2.0, 7.0)), 0.30, 0.62), "#f3c04a", 4.0));
	out
}
// The same face, a few lights on the dark.
fn ghost(at, k, turn, colour) {
	let out = new_canvas();
	let on = face_at(at, k, turn);
	for l in [
		[global::JAW, 5.0], [[[-0.15, -0.10], [-0.145, 0.0], [-0.178, 0.11], [-0.180, 0.15], [-0.135, 0.175]], 4.0], [[[-0.135, 0.172], [-0.105, 0.160], [-0.072, 0.172], [-0.052, 0.140]], 3.2],
		[[[-0.022, -0.015], [0.03, 0.022], [0.10, 0.036], [0.165, 0.016], [0.215, -0.030]], 7.0], [[[-0.275, -0.008], [-0.225, 0.028], [-0.160, 0.000]], 6.0],
		[[[-0.005, -0.060], [0.09, -0.095], [0.195, -0.055]], 2.6], [[[-0.268, -0.050], [-0.218, -0.070], [-0.160, -0.042]], 2.4],
		[[[-0.03, -0.135], [0.08, -0.198], [0.25, -0.120]], 6.0], [[[-0.155, -0.140], [-0.225, -0.182], [-0.300, -0.128]], 5.0],
		[[[-0.192, 0.286], [-0.142, 0.280], [-0.115, 0.290], [-0.085, 0.281], [0.022, 0.292]], 4.0], [[[-0.178, 0.268], [-0.140, 0.250], [-0.115, 0.261], [-0.088, 0.249], [-0.03, 0.264]], 2.2], [[[-0.150, 0.336], [-0.10, 0.348], [-0.045, 0.334]], 2.8],
		[[[-0.235, -0.46], [-0.05, -0.56], [0.20, -0.50], [0.36, -0.28], [0.40, 0.05], [0.30, 0.34], [0.12, 0.56]], 3.6],
	] { let w = l[1]; out.add(new_tube(on.call(l[0]), |t| 0.5 + w * (t * PI()).sin()).flood(#{ color: colour })); }
	for i in 0..8 { let t = i / 7.0; let x = 0.02 + 0.19 * t; let y = 0.014 + 0.09 * t * (1.0 - t) - 0.02 * t; out.add(new_tube(on.call([[x, y], [x + 0.008 + 0.018 * t, y + 0.026], [x + 0.022 + 0.04 * t, y + 0.042 - 0.01 * t]]), [3.0, 2.0, 0.4]).flood(#{ color: colour })); }
	out
}
