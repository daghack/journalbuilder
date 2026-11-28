// The frontispiece: the window of the house on the Glass, at night. Four
// tall panes, and through them the full moon, the far shore, the black
// ice; and in the ice the moon's likeness, but not under the moon. Frost
// at the panes' corners; on one pane a frost fern, every fork two ways and
// a letter at every tip (the fern's Huffman code: the ice house's cries
// are read by it); on another a patch of frost written in from outside,
// so it reads backwards from in here. Snow falling past the glass in her
// letters (SHE LIES, read once the copybook's are learned).

import "lib/inks" as inks;
import "lib/shapes" as shapes;
import "lib/leaves" as leaves;
import "lib/engraving" as engraving;
import "lib/chance" as chance;
import "lib/story" as story;
import "lib/black_glass" as bg;

const INK = bg::ink();
const NIGHT = bg::night();
const DEEP = bg::deep();
seed(101);

let secrets = chain("black_glass").run();
let code = secrets.get("fern.code").value();

let leaf = bg::leaf("window", 3);

// ---- the title and her inscription ----

let words = new_canvas();
let title = write_line("BLACK GLASS", vec2(0, 0), leaves::title_hand(76.0, INK));
let tb = title.bounds();
title.translate_by(vec2(600 - (tb.min.x + tb.max.x) / 2.0, 148 - (tb.min.y + tb.max.y) / 2.0));
let sub = write_line("The winter book of Sela Vey", vec2(0, 0), bg::her_hand(36.0));
let sb = sub.bounds();
sub.translate_by(vec2(600 - (sb.min.x + sb.max.x) / 2.0, 236 - (sb.min.y + sb.max.y) / 2.0));
words.add(title).add(sub);
words.add(bg::note(story::text("window"), vec2(140, 1352), 920, 27.0));

// ---- the window ----

const X0 = 230.0;
const X1 = 970.0;
const Y0 = 290.0;
const Y1 = 1250.0;
const HORIZON = 846.0;
let panes = [[256.0, 316.0, 592.0, 762.0], [608.0, 316.0, 944.0, 762.0], [256.0, 778.0, 592.0, 1224.0], [608.0, 778.0, 944.0, 1224.0]];
let MOON = vec2(436, 470);
let RM = 58.0;
let ICE_MOON = vec2(806, 1120);

let sky = new_path();
let ice = new_path();
for p in panes {
	if p[1] < HORIZON { sky.append(bg::rect(p[0], p[1], p[2], min(p[3], HORIZON))); }
	if p[3] > HORIZON { ice.append(bg::rect(p[0], max(p[1], HORIZON), p[2], p[3])); }
}

// The far shore: low hills, and pines along them.
let ridge = [];
for j in 0..=60 {
	let x = 250.0 + 700.0 * j / 60.0;
	ridge.push(vec2(x, HORIZON - 22.0 - 18.0 * (x * 0.011 + 1.3).sin() - 10.0 * (x * 0.029).sin()));
}
let shore_pts = [vec2(250, HORIZON + 5)];
for q in ridge { shore_pts.push(q); }
shore_pts.push(vec2(950, HORIZON + 5));
let shore = shapes::closed(shore_pts);
let pines = new_path();
for k in 0..38 {
	let x = 262.0 + 676.0 * chance::of(7, k, 1);
	let base = ridge[((x - 250.0) / 700.0 * 60.0).to_int()].y + 4.0;
	let h = 24.0 + 40.0 * chance::of(7, k, 2);
	let w = h * 0.22;
	pines.append(shapes::closed([vec2(x - w, base), vec2(x - w * 0.5, base - h * 0.45), vec2(x - w * 0.8, base - h * 0.45), vec2(x, base - h), vec2(x + w * 0.8, base - h * 0.45), vec2(x + w * 0.5, base - h * 0.45), vec2(x + w, base)]));
}

// The snow, in her letters, falling past the right-hand panes.
let fall = bg::snow_line("SHE", vec2(664, 560), vec2(96, 58), 3) + bg::snow_line("LIES", vec2(650, 870), vec2(88, 50), 4);
let snow = new_path();
for f in fall { snow.append(bg::flake_holes(bg::flake(f[0], f[1], 28.0, f[2]), 3.6)); }

// The frost writing: a patch of frost on the upper right pane, written in
// with a finger from outside, so the lines show the night through it.
let PATCH = vec2(776, 420);
let patch_pts = [];
for j in 0..40 {
	let a = 2.0 * PI() * j / 40.0;
	let r = 1.0 + 0.06 * (a * 5.0).sin() + 0.04 * (a * 11.0 + 1.0).sin();
	patch_pts.push(PATCH + vec2(a.cos() * 136.0 * r, a.sin() * 74.0 * r));
}
let patch = shapes::closed(patch_pts);
let patch_frost = new_path();
for j in 0..22 {
	let a = 2.0 * PI() * j / 22.0 + 0.1;
	patch_frost.append(bg::frost(PATCH + vec2(a.cos() * 132.0, a.sin() * 71.0), a + 0.3 * chance::either_way(9, j, 1), 24.0 + 20.0 * chance::of(9, j, 2), 1, 40 + j));
}
let finger_hand = bg::ghost_hand(38.0);
finger_hand.style = new_style(new_brush_style(NIGHT, "Rough Ink", 1.25, #{ min_pressure: 0.6, max_pressure: 0.9, pressure_profile: "taper", color_jitter: 0.05 }), new_handwriting_style(#{ glyph_rotation_jitter: 0.05, glyph_position_jitter: [1.2, 1.6], baseline_wander: 4.0 }));
let writing = bg::backwards_in(story::ghost("window"), vec2(0, 0), 230, 0.0, finger_hand);
let wb = writing.bounds();
writing.translate_by(PATCH - (wb.min + wb.max) / 2.0);

// The fern on the lower left pane, from the pane's left edge.
let fern = bg::fern(code, vec2(268, 1048), 54.0, 24.0);
let fern_holes = new_path();
for b in fern.branches {
	let p = b[0];
	let q = b[1];
	let mid = [p, vec2(p.x + (q.x - p.x) * 0.45, p.y + (q.y - p.y) * 0.15), vec2(p.x + (q.x - p.x) * 0.8, q.y), q];
	let pts = shapes::curve(mid, 5);
	for j in 0..pts.len() - 1 { fern_holes.append(shapes::sliver([pts[j], (pts[j] + pts[j + 1]) / 2.0, pts[j + 1]], 6.6 - 0.7 * b[2])); }
	// barbs along it, as frost has
	for j in 2..pts.len() - 2 {
		if j % 3 != 0 { continue; }
		let u = (pts[j + 1] - pts[j]).normalized();
		let n = vec2(-u.y, u.x);
		for side in [-1.0, 1.0] { fern_holes.append(shapes::sliver([pts[j], pts[j] + (u * 0.75 + n * (0.65 * side)) * 5.0, pts[j] + (u * 0.75 + n * (0.65 * side)) * 10.0], 3.2)); }
	}
}
let buds = new_path();
let tip_letters = new_canvas();
for t in fern.tips {
	let at = t[0] + vec2(15, 0);
	buds.append(new_circle(at, 11.5));
	fern_holes.append(shapes::sliver([t[0], t[0] + vec2(2, 0), at], 4.4));
	let w = write_line(t[1], vec2(0, 0), bg::label_hand_in(17.0, NIGHT));
	let b = w.bounds();
	w.translate_by(at - (b.min + b.max) / 2.0);
	tip_letters.add(w);
}
fern_holes.append(buds.copy());

// Frost at the panes' corners, the plain kind, no letters in it.
let corner_frost = new_path();
corner_frost.append(bg::frost(vec2(258, 318), 0.62, 128.0, 2, 11));
corner_frost.append(bg::frost(vec2(258, 340), 1.25, 70.0, 1, 12));
corner_frost.append(bg::frost(vec2(258, 760), -0.7, 90.0, 1, 17));
corner_frost.append(bg::frost(vec2(942, 1222), -2.45, 120.0, 2, 14));
corner_frost.append(bg::frost(vec2(610, 1222), -0.9, 70.0, 1, 15));
corner_frost.append(bg::frost(vec2(590, 1222), -2.3, 64.0, 1, 16));

// ---- the night ----

let stars = new_path();
for k in 0..80 {
	let p = vec2(262 + 676 * chance::of(21, k, 1), 322 + (HORIZON - 380) * chance::of(21, k, 2));
	if (p - MOON).length() < RM + 26.0 || (p - PATCH).length() < 160.0 { continue; }
	stars.append(new_circle(p, if chance::of(21, k, 3) > 0.9 { 1.8 } else { 1.1 }));
}
let moon_disc = new_circle(MOON, RM);
let night = new_canvas();
let sky_holes = new_path().append(moon_disc.copy()).append(stars).append(snow.copy()).append(corner_frost.copy()).append(patch.copy()).append(patch_frost.copy());
bg::dark_about(night, sky, sky_holes, MOON, 1.0, [RM + 22.0, RM + 60.0, RM + 120.0, RM + 200.0], [0.3, 0.45, 0.6, 0.74, 0.86], bg::glow([[0.0, bg::glacier()], [0.3, DEEP], [0.7, NIGHT]], MOON, 620.0), 1.75);
let shore_ink = new_canvas();
engraving::mass(shore_ink, new_path().append(shore.copy()).append(pines.copy()), snow.copy(), NIGHT, 1.2);
let moon_ink = new_canvas();
moon_ink.add(moon_disc, inks::detail(INK, 0.9));
for m in [[vec2(-14, -16), 19.0, 13.0], [vec2(13, -6), 15.0, 10.0], [vec2(-4, 17), 17.0, 9.0], [vec2(22, 19), 8.0, 6.0]] {
	moon_ink.add(shapes::closed(shapes::ellipse_points(MOON + m[0], m[1], m[2], 20)).hatch(2.2, #{ angle: [0.7], roughness: 0.4 }), inks::fine(bg::shadow(), 0.7));
}

// The ice: black, and its light where the ice-moon lies, though no moon
// stands over it; under the true moon, nothing.
let ice_core = shapes::closed(shapes::ellipse_points(ICE_MOON, 56.0, 15.0, 40));
let glints = new_path().append(ice_core.copy());
for k in 0..14 {
	let y = ICE_MOON.y - 30.0 + 60.0 * chance::of(31, k, 1);
	let w = 30.0 + 70.0 * (1.0 - (y - ICE_MOON.y).abs() / 34.0) * chance::of(31, k, 2);
	let x = ICE_MOON.x + 30.0 * chance::either_way(31, k, 3);
	glints.append(shapes::sliver([vec2(x - w, y), vec2(x, y + 0.4), vec2(x + w, y)], 2.6));
}
let crack = bg::cracks(ICE_MOON + vec2(-36, 16), 8, 120.0, 41);
let ice_ink = new_canvas();
let ice_holes = new_path().append(glints).append(crack).append(fern_holes).append(snow.copy()).append(corner_frost.copy()).append(bg::bubbles(ice, buds.copy(), 26, 2.6, 51));
bg::dark_about(ice_ink, ice, ice_holes, ICE_MOON, 0.3, [90.0, 150.0, 230.0, 330.0], [0.28, 0.42, 0.58, 0.72, 0.84], bg::ice_glow(ICE_MOON, 460.0), 1.7);

// ---- the frame ----

let frame = new_canvas();
frame.add(bg::rect(X0, Y0, X1, Y1), inks::contour(INK, 1.6));
for p in panes { frame.add(bg::rect(p[0], p[1], p[2], p[3]), inks::detail(INK, 1.1)); }
let bevel = new_path();
for p in panes {
	bevel.append(bg::rect(p[0] - 9, p[1] - 9, p[2] + 9, p[1] - 2).hatch(2.2, #{ angle: [1.3], roughness: 0.5 }));
	bevel.append(bg::rect(p[2] + 2, p[1] - 9, p[2] + 9, p[3] + 9).hatch(2.4, #{ angle: [1.3], roughness: 0.5 }));
}
frame.add(bevel, inks::fine(bg::shadow(), 0.8));
let sill = bg::rect(X0 - 40, Y1, X1 + 40, Y1 + 30);
frame.add(sill, inks::contour(INK, 1.4));
frame.add(bg::rect(X0 - 40, Y1 + 30, X1 + 40, Y1 + 46).hatch(2.0, #{ angle: [0.0], roughness: 0.3 }), inks::fine(INK, 0.9));
for x in [X0 - 18.0, X1 + 18.0] { frame.add(new_line(vec2(x, Y0 - 16), vec2(x, Y1)), inks::detail(INK, 1.0)); }
frame.add(new_line(vec2(X0 - 18, Y0 - 16), vec2(X1 + 18, Y0 - 16)), inks::detail(INK, 1.0));

leaf.figures.add(night).add(moon_ink).add(shore_ink).add(ice_ink).add(writing).add(tip_letters).add(frame).add(words);
journal_entry.add(bg::page(leaf));
