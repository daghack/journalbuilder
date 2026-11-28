// Night the ninth: the new moon, and the Glass as dark as it: a black disc
// of ice, Father's grid scored on it, and in it the Breather cut open
// with his saw, a square of black water, one cell of the grid. In the
// water her face, as pale as breath, looking up, her hair spread out under
// the ice, and her red mitten come up over the edge, reaching for the
// skates left neatly side by side; the lantern burning down; the saw. On
// the ice the snow has written HER NAME. over it and NOT MINE. under it.
// Below, what she could not say, the old way, the name cipher, keyed by
// her own name (the snow says whose: the copybook's worked SELA is the
// wrong one): her confession, signed. In the other hand: come down to
// me; I will hold you.

import "lib/inks" as inks;
import "lib/shapes" as shapes;
import "lib/leaves" as leaves;
import "lib/engraving" as engraving;
import "lib/chance" as chance;
import "lib/story" as story;
import "lib/black_glass" as bg;

const INK = bg::ink();
const NIGHT = bg::night();
const SHADOW = bg::shadow();
const RED = bg::red();
const GLACIER = bg::glacier();
seed(191);

let secrets = chain("black_glass").run();
let sealed = secrets.text("last.cipher_text");

let leaf = bg::leaf("new_moon", 81);
bg::heading(leaf, story::night("new_moon"), 1.0, story::ice_moon("new_moon"));

let C = vec2(600, 526);
const R = 326.0;
const CELL = 172.0;
let H = C + vec2(-10, 12);
let L = H + vec2(118, -124);

// a line drawn as light: slivers along it `w` wide
fn light_lines(p, w) {
	let out = new_path();
	for s in p.subpaths() {
		let b = s.bounds();
		let n = max(3, ((b.max.x - b.min.x + b.max.y - b.min.y) / 2.5).to_int());
		let pts = [];
		for q in s.points_along(n) { pts.push(q.position); }
		out.append(shapes::sliver(pts, w));
	}
	out
}
fn old_way(size) {
	#{
		style: new_style(new_brush_style(bg::ink(), "Rough Ink", size * 0.04, #{ min_pressure: 0.5, max_pressure: 0.8, pressure_profile: "taper", pressure_wander: 0.15, color_jitter: 0.06 }),
			new_handwriting_style(#{ glyph_rotation_jitter: 0.07, glyph_position_jitter: [size * 0.04, size * 0.06], glyph_scale_jitter: 0.09, baseline_wander: size * 0.16 })),
		type: new_type_style(glyphset("plain"), size, #{ glyph_tracking: 0.16 }),
		paragraph: new_paragraph_style(#{ line_height: 1.6, line_start_jitter: size * 0.12 }),
	}
}

let disc = new_circle(C, R);
let half = CELL / 2.0;

// ---- the Breather, sawn open ----

let corner = [vec2(-1, -1), vec2(1, -1), vec2(1, 1), vec2(-1, 1)];
let hole_pts = [];
for e in 0..4 {
	let a = H + corner[e] * half;
	let b = H + corner[(e + 1) % 4] * half;
	for j in 0..8 { hole_pts.push(a + (b - a) * (j / 8.0) + vec2(chance::either_way(7, e * 8 + j, 1), chance::either_way(7, e * 8 + j, 2)) * 1.4); }
}
let hole = shapes::closed(hole_pts);
let ice_holes = new_path();
// the cut faces catch the lantern; the saw ran on past each corner
for e in 0..4 {
	let a = H + corner[e] * half;
	let b = H + corner[(e + 1) % 4] * half;
	let u = (b - a).normalized();
	let lit = 1.0 - ((a + b) / 2.0 - L).length() / 420.0;
	ice_holes.append(shapes::sliver([a + u * 2.0, (a + b) / 2.0, b - u * 2.0], 2.6 + 2.4 * max(lit, 0.0)));
	ice_holes.append(shapes::sliver([b, b + u * (10.0 + 10.0 * chance::of(11, e, 1)), b + u * (18.0 + 12.0 * chance::of(11, e, 2))], 2.6));
	ice_holes.append(shapes::sliver([a, a - u * (8.0 + 10.0 * chance::of(11, e, 3)), a - u * (16.0 + 10.0 * chance::of(11, e, 4))], 2.4));
}
// Father's grid, scored, the Breather one square of it
let grid = new_path();
for k in -3..=3 {
	let x = H.x - half + CELL * k;
	let y = H.y - half + CELL * k;
	grid.append(bg::rect(x - 1.6, C.y - R, x + 1.6, C.y + R));
	grid.append(bg::rect(C.x - R, y - 1.75, C.x + R, y + 1.75));
}
ice_holes.append(grid);
// cracks off the corners
let corner_angle = [-0.75 * PI(), -0.25 * PI(), 0.25 * PI(), 0.75 * PI()];
for (q, k) in corner {
	let a0 = corner_angle[k] - 0.5;
	ice_holes.append(bg::cracks(H + q * (half + 4.0), 3, 70.0 + 30.0 * chance::of(13, k, 1), 130 + k, a0, 1.0));
}
// the rim of the dark moon, just lit
ice_holes.append(shapes::sliver(shapes::arc_points(C, R - 4.0, 0.0, 2.0 * PI(), 120), 2.8));

// ---- her face in the water, and her hair out under the ice ----

let F = H + vec2(-4, 2);
let outline = [];
for j in 0..36 {
	let t = 2.0 * PI() * j / 36.0;
	let y = -t.cos() * 50.0;
	outline.push(F + vec2(t.sin() * 36.0 * (1.0 - 0.3 * max(0.0, y / 50.0)), y));
}
let face_shape = shapes::closed(outline);
let water_lit = new_path().append(face_shape.copy());
// her face, pale in the water: drawn in ink on the pale
let face_ink = new_canvas();
let inset = [];
for p in outline { inset.push(F + (p - F) * 0.78 + vec2(-3, -2)); }
face_ink.add(face_shape.copy().erase_inside(shapes::closed(inset), #{ fill_rule: "nonzero" }).hatch(1.9, #{ angle: [0.5], roughness: 0.4 }), inks::fine(GLACIER, 0.55));
for sd in [-1.0, 1.0] {
	let at = F + vec2(sd * 14.0, -9);
	face_ink.add(shapes::closed(shapes::ellipse_points(at + vec2(0, -2), 12.0, 8.0, 16)).hatch(1.6, #{ angle: [0.4] }), inks::fine(GLACIER, 0.45));
	let e = art::eye(at, 17.0, #{ seed: if sd < 0.0 { 21 } else { 22 }, openness: 0.4, gaze: 0.0, messiness: 0.05 });
	face_ink.add(e.lines, inks::detail(INK, 0.8));
	face_ink.add(inks::solid(new_circle(at + vec2(0, 0.5), e.iris_radius * 0.5), 0.7), inks::fill(NIGHT, 0.7));
	face_ink.add(new_polyline(shapes::curve([F + vec2(sd * 6, -21), F + vec2(sd * 14, -24), F + vec2(sd * 23, -20)], 4)), inks::fine(INK, 0.8));
}
face_ink.add(shapes::shape(shapes::tube([F + vec2(2, -8), F + vec2(3, 2), F + vec2(5, 10)], [0.6, 2.4, 1.6])).hatch(0.9, #{ angle: [0.9] }), inks::fine(GLACIER, 0.6));
face_ink.add(new_polyline([F + vec2(-5, 12), F + vec2(-1, 13.5), F + vec2(1, 13.5), F + vec2(5, 12)]), inks::fine(INK, 0.7));
face_ink.add(new_polyline(shapes::curve([F + vec2(-11, 24), F + vec2(-4, 22), F + vec2(0, 23), F + vec2(4, 22), F + vec2(11, 24)], 4)), inks::detail(INK, 0.8));
face_ink.add(shapes::closed(shapes::curve([F + vec2(-9, 25), F + vec2(0, 30), F + vec2(9, 25), F + vec2(0, 27)], 3)).hatch(1.0, #{ angle: [0.2] }), inks::fine(GLACIER, 0.5));
face_ink.add(inks::solid(new_circle(F + vec2(15, 5), 1.9), 0.6), inks::fill(INK, 0.6));
// her hair: strand by strand from her brow and temples, out every way the
// water took it, swaying, the ends under the ice
let strands_in = new_path();
let strands_out = new_path();
for k in 0..16 {
	let t = k / 15.0;
	let a = PI() * (0.88 + 1.24 * t) + 0.05 * chance::either_way(17, k, 1);
	let d = shapes::polar(a);
	let across = vec2(-d.y, d.x);
	let len = 90.0 + 120.0 * chance::of(17, k, 2);
	// the water lays the hair back and over to each side, in long waves
	let sweep = (t - 0.5) * 2.4;
	let phase = 6.28 * chance::of(17, k, 3);
	for s in 0..5 {
		let p = F + vec2(d.x * 34.0, d.y * 47.0) + across * (4.6 * (s - 2.0));
		let pts = [p];
		let n = 44;
		let mine = len * (0.75 + 0.12 * s * chance::of(17, k * 5 + s, 4));
		for j in 0..n {
			let u = j / n.to_float();
			let ang = a + sweep * 0.8 * u.sqrt() + 0.6 * (u * 4.2 + phase + 0.18 * s).sin() * u;
			p += shapes::polar(ang) * (mine / n);
			pts.push(p);
		}
		let strand = new_polyline(pts);
		if s % 2 == 1 { strands_in.append(strand.copy()); }
		strands_out.append(strand);
	}
}
strands_in.erase_outside(hole.copy(), #{ fill_rule: "nonzero" });
strands_in.erase_inside(shapes::closed(shapes::ellipse_points(F + vec2(0, -2), 50.0, 64.0, 40)), #{ fill_rule: "nonzero" });
strands_out.erase_inside(hole.copy(), #{ fill_rule: "nonzero" });
water_lit.append(light_lines(strands_in, 2.2));
ice_holes.append(light_lines(strands_out, 2.0));

// ---- on the ice: the saw, the lantern, her skates, her tracks ----

// the saw, put down
let SA = H + vec2(-236, -40);
let SB = H + vec2(-140, 140);
let along = (SB - SA).normalized();
let across = vec2(-along.y, along.x);
let blade_l = [];
let blade_r = [];
let teeth = [];
for j in 0..=30 {
	let t = j / 30.0;
	let c = SA + (SB - SA) * t;
	let w = 13.0 - 5.0 * t;
	blade_l.push(c - across * w);
	blade_r.push(c + across * w);
}
for j in 0..36 {
	let t = 0.03 + 0.95 * j / 36.0;
	let c = SA + (SB - SA) * t;
	let w = 13.0 - 5.0 * t;
	teeth.push(c + across * w);
	teeth.push(c + across * (w + 6.0) + along * 3.0);
}
let blade = shapes::closed(blade_l + shapes::reversed(blade_r));
let handle = shapes::shape(shapes::tube([SA + across * -24.0 - along * 20.0, SA - along * 22.0, SA + across * 24.0 - along * 24.0], [10.0, 11.0, 10.0]));
let shank = shapes::shape(shapes::tube([SA - along * 20.0, SA - along * 8.0, SA + along * 4.0], [6.0, 6.0, 8.0]));
let saw_holes = new_path().append(blade.copy()).append(handle.copy()).append(shank.copy()).append(shapes::closed(teeth + [SB + across * 8.0, SB + across * 3.0]));
ice_holes.append(saw_holes);

// the lantern, burning low
let lamp_holes = new_path();
lamp_holes.append(bg::rect(L.x - 14, L.y - 42, L.x + 14, L.y + 6));
lamp_holes.append(shapes::closed([L + vec2(-13, -46), L + vec2(-5, -59), L + vec2(5, -59), L + vec2(13, -46)]));
lamp_holes.append(bg::rect(L.x - 17, L.y + 6, L.x + 17, L.y + 14));
for k in 0..14 {
	let a = 2.0 * PI() * (k + 0.4 * chance::of(19, k, 1)) / 14.0;
	let d = shapes::polar(a);
	lamp_holes.append(shapes::sliver([L + vec2(0, -20) + d * 34.0, L + vec2(0, -20) + d * 42.0, L + vec2(0, -20) + d * (50.0 + 14.0 * chance::of(19, k, 2))], 2.6));
}
ice_holes.append(lamp_holes);

// her skates, side by side, lying as she left them, toes to the water
fn skate(heel, s) {
	let p = |x, y| heel + vec2(-x * s, y * s);
	let boot = shapes::closed(shapes::curve([p.call(0, 0), p.call(-2, -30), p.call(2, -62), p.call(16, -64), p.call(20, -34), p.call(30, -20), p.call(56, -14), p.call(70, -6), p.call(70, 0)], 4));
	let blade = shapes::sliver(shapes::curve([p.call(-4, 9), p.call(30, 10), p.call(66, 9), p.call(80, 4), p.call(84, -3)], 4), 3.4 * s);
	let laces = [];
	for j in 0..6 { laces.push([p.call(4 + 2 * j, -56 + 7 * j), p.call(14 + 2 * j, -54 + 7 * j)]); }
	#{ boot: boot, blade: blade, laces: laces }
}
let K = H + vec2(half + 36, 34);
let skates = [skate(K + vec2(116, 2), 0.95), skate(K + vec2(124, 52), 0.95)];
let skate_ink = new_canvas();
for sk in skates {
	ice_holes.append(sk.boot.copy());
	ice_holes.append(sk.blade.copy());
	skate_ink.add(sk.boot.copy().hatch(1.6, #{ angle: [0.9], roughness: 0.3 }), inks::fine(INK, 0.55));
	skate_ink.add(sk.boot.copy(), inks::detail(INK, 1.0));
	skate_ink.add(sk.blade.copy(), inks::fine(INK, 0.6));
}
// her tracks in, to them; none out
let track = bg::skate_track([C + vec2(236, 236), C + vec2(262, 180), C + vec2(268, 128)], 44.0, 6.0, 2.8, 23);
ice_holes.append(track);

// ---- the snow: her name over it, not mine under it ----

let words = story::last_snow();
let stop = words.index_of(". ");
let over = words.sub_string(0, stop + 1);
let under = words.sub_string(stop + 2);
fn arc_letters(text, centre, r, a_mid, step, up, seed) {
	let n = 0;
	for ch in text.chars() { n += if ch == ' ' { 0.6 } else { 1.0 }; }
	let span = step * (n - 1.0) / r;
	let a = if up { a_mid - span / 2.0 } else { a_mid + span / 2.0 };
	let out = [];
	let k = 0;
	for ch in text.chars() {
		if ch == ' ' { a += (if up { 1.0 } else { -1.0 }) * step * 0.6 / r; continue; }
		out.push([ch, centre + shapes::polar(a) * (r + 5.0 * chance::either_way(seed, k, 1)), chance::of(seed, k, 2) * 0.5]);
		a += (if up { 1.0 } else { -1.0 }) * step / r;
		k += 1;
	}
	out
}
let snow = new_path();
for f in arc_letters(over, C, R - 58.0, -PI() / 2.0, 54.0, true, 29) { snow.append(bg::flake_holes(bg::flake(f[0], f[1], 21.0, f[2]), 3.5)); }
for f in arc_letters(under, C, R - 58.0, PI() / 2.0, 54.0, false, 31) { snow.append(bg::flake_holes(bg::flake(f[0], f[1], 21.0, f[2]), 3.5)); }
ice_holes.append(snow);

// ---- the darks ----

let night = new_canvas();
let ice_region = disc.copy();
ice_holes.append(hole.copy());
bg::dark_about(night, ice_region, ice_holes, L + vec2(0, -20), 1.0, [70.0, 130.0, 200.0, 280.0, 370.0, 470.0, 580.0], [0.42, 0.5, 0.58, 0.66, 0.74, 0.82, 0.88, 0.94], bg::glow([[0.0, "#2c3b46"], [0.3, bg::deep()], [1.0, NIGHT]], L, 600.0), 1.7);
let water = new_canvas();
bg::dark_about(water, hole.copy(), water_lit, F, 1.1, [50.0, 74.0, 100.0], [0.62, 0.8, 0.98, 1.12], NIGHT, 1.45);

// ---- over it: the saw's steel, the lantern, the mitten at the edge ----

let things = new_canvas();
things.add(blade.copy().hatch(2.2, #{ angle: [1.16] }), inks::fine(SHADOW, 0.5));
things.add(new_polyline(blade_l), inks::detail(INK, 0.9));
things.add(new_polyline(teeth), inks::detail(INK, 0.8));
things.add(handle.copy(), inks::detail(INK, 0.9));
things.add(handle.copy().hatch(2.0, #{ angle: [0.3] }), inks::fine("#5b4a36", 0.5));
things.add(shank, inks::detail(INK, 0.9));
things.add(new_circle(L + vec2(0, -66), 7.0), inks::detail(INK, 1.0));
things.add(shapes::closed([L + vec2(-13, -46), L + vec2(-5, -59), L + vec2(5, -59), L + vec2(13, -46)]), inks::contour(INK, 1.1));
things.add(bg::rect(L.x - 15, L.y - 46, L.x + 15, L.y - 42), inks::detail(INK, 1.0));
things.add(bg::rect(L.x - 14, L.y - 42, L.x + 14, L.y + 6), inks::contour(INK, 1.0));
for xx in [-14.0, -5.0, 5.0, 14.0] { things.add(new_line(L + vec2(xx, -42), L + vec2(xx, 6)), inks::detail(INK, 0.8)); }
things.add(shapes::closed([L + vec2(0, -24), L + vec2(2, -19), L + vec2(2, -16), L + vec2(0, -14), L + vec2(-2, -16), L + vec2(-2, -19)]), inks::detail(INK, 0.8));
things.add(bg::rect(L.x - 17, L.y + 6, L.x + 17, L.y + 14).hatch(1.6, #{ angle: [0.0] }), inks::fine(INK, 0.7));
// her left hand, in its red mitten, come up over the edge of the ice
let M = H + vec2(half - 6, 22);
let mitten = shapes::closed(shapes::curve([M + vec2(-34, -14), M + vec2(-4, -17), M + vec2(16, -16), M + vec2(30, -10), M + vec2(34, 0), M + vec2(30, 10), M + vec2(14, 15), M + vec2(-4, 14), M + vec2(-34, 13)], 4));
let thumb = shapes::closed(shapes::curve([M + vec2(-2, -15), M + vec2(8, -26), M + vec2(18, -27), M + vec2(20, -20), M + vec2(12, -15)], 4));
for part in [mitten, thumb] {
	things.add(part.copy().hatch(1.2, #{ angle: [0.6, 2.1], roughness: 0.3 }), inks::fine(RED, 0.75));
	things.add(part.copy(), inks::detail("#5a0f0c", 1.0));
}
for j in 0..5 { things.add(new_line(M + vec2(-30 + 3 * j, -13), M + vec2(-30 + 3 * j, 12)), inks::fine("#5a0f0c", 0.6)); }
things.add(new_polyline([M + vec2(-44, -12), M + vec2(-34, -14)]), inks::fine(SHADOW, 0.6));
things.add(new_polyline([M + vec2(-44, 12), M + vec2(-34, 13)]), inks::fine(SHADOW, 0.6));
things.add(skate_ink);
for sk in skates { for l in sk.laces { things.add(new_line(l[0], l[1]), inks::fine(SHADOW, 0.5)); } }
things.add(disc.copy(), inks::contour(INK, 1.4));
things.add(new_circle(C, R + 8.0), inks::fine(INK, 0.6));

// ---- what she cannot say, the old way ----

let conf = story::confession();
let out = "";
let k = 0;
for ch in conf.chars() {
	let up = ch.to_upper();
	if bg::ABC().contains(up) { out += sealed[k]; k += 1; } else { out += ch; }
}
let text = new_canvas();
text.add(write_block(out, vec2(124, 912), 960, old_way(27.0)).canvas);
text.add(bg::note(story::text("new_moon"), vec2(110, 1196), 980, 26.0));
let ghost = bg::backwards(story::ghost("new_moon"), vec2(640, 1446), 440, 32.0, -0.03);

leaf.figures.add(night).add(water).add(face_ink).add(things).add(text).add(ghost);
journal_entry.add(bg::page(leaf));
