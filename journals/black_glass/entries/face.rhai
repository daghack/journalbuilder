// Night the fourth: she has come up under the Breather. Looked down on
// through the ice by lantern, in the Breather's ring of frost flowers: her
// face, upturned, eyes shut, lips parted, her hair spread about her in the
// water and frozen so; her left arm raised, its hand up against the ice in
// the red mitten, as though it were a window; her mark under her left eye,
// on our right as she looks up at us (the ice turns nothing round). From
// the corner of her mouth her last breath, frozen as it went out along the
// ice: four cells of her grandmother's dots, the first nearest her lips,
// IONE. Snow fallen on the ice over her, in her letters: FALL LOW RISE
// HIGH.

import "lib/inks" as inks;
import "lib/shapes" as shapes;
import "lib/leaves" as leaves;
import "lib/chance" as chance;
import "lib/story" as story;
import "lib/black_glass" as bg;

const INK = bg::ink();
const SHADOW = bg::shadow();
seed(141);

let leaf = bg::leaf("face", 36);
bg::heading(leaf, story::night("face"), 0.6875, story::ice_moon("face"));

let HOLE = vec2(600, 668);
const RH = 440.0;
let FC = vec2(592, 572);
const FS = 320.0;
const FT = -0.14;
let fp = |x, y| FC + (vec2(x, y) * FS).rotated(FT);
let curve = |list| { let pts = []; for q in list { pts.push(fp.call(q[0], q[1])); } shapes::curve(pts, 6) };
let breather = shapes::closed(shapes::ellipse_points(HOLE, RH, RH * 0.98, 120));

// ---- her face, bare in the black, and the ink on it ----

let face_list = [[0.0, -0.55], [0.17, -0.53], [0.27, -0.45], [0.32, -0.3], [0.335, -0.1], [0.315, 0.1], [0.26, 0.28], [0.17, 0.42], [0.07, 0.5], [0.0, 0.515],
	[-0.07, 0.5], [-0.17, 0.42], [-0.26, 0.28], [-0.315, 0.1], [-0.335, -0.1], [-0.32, -0.3], [-0.27, -0.45], [-0.17, -0.53]];
let face_pts = [];
for q in face_list { face_pts.push(fp.call(q[0], q[1])); }
let face = shapes::shape(shapes::loop_curve(face_pts, 6));
let neck = shapes::shape(shapes::loop_curve([fp.call(-0.12, 0.38), fp.call(0.12, 0.38), fp.call(0.125, 0.56), fp.call(0.17, 0.66), fp.call(0.0, 0.69), fp.call(-0.17, 0.66), fp.call(-0.125, 0.56)], 5));
let parting = shapes::closed(curve.call([[-0.09, 0.262], [-0.04, 0.257], [0.0, 0.261], [0.04, 0.257], [0.09, 0.262], [0.04, 0.272], [0.0, 0.275], [-0.04, 0.272]]));

let ink = new_canvas();
let line = |list, style| { ink.add(new_polyline(curve.call(list)), style); };
let tube = |list, widths| { let pts = []; for q in list { pts.push(fp.call(q[0], q[1])); } shapes::shape(shapes::tube(pts, widths)) };
for sd in [-1.0, 1.0] {
	// the eye's socket, shadowed under the brow
	ink.add(shapes::shape(shapes::loop_curve([fp.call(sd * 0.04, -0.1), fp.call(sd * 0.12, -0.135), fp.call(sd * 0.23, -0.115), fp.call(sd * 0.25, -0.07), fp.call(sd * 0.2, -0.09), fp.call(sd * 0.12, -0.1), fp.call(sd * 0.06, -0.085)], 5)).hatch(1.7, #{ angle: [FT + 0.9], roughness: 0.4 }), inks::fine(SHADOW, 0.55));
	// the shut eye: the lid's edge bowed down, long lashes, the crease above
	line.call([[sd * 0.055, -0.07], [sd * 0.1, -0.056], [sd * 0.15, -0.052], [sd * 0.2, -0.062], [sd * 0.232, -0.078]], inks::detail(INK, 1.6));
	let lashes = new_path();
	for k in 0..11 {
		let t = 0.12 + 0.86 * k / 10.0;
		let x = sd * (0.055 + 0.177 * t);
		let y = -0.07 + 0.018 * (PI() * t).sin() + 0.008 * t;
		let tip = fp.call(x + sd * (0.006 + 0.03 * t * t), y + 0.026 + 0.004 * (PI() * t).sin());
		lashes.append(new_polyline(shapes::curve([fp.call(x, y), (fp.call(x, y) + tip) / 2.0 + vec2(sd * 0.6, 0.8), tip], 3)));
	}
	ink.add(lashes, inks::fine(INK, 1.0));
	line.call([[sd * 0.06, -0.094], [sd * 0.13, -0.108], [sd * 0.21, -0.098], [sd * 0.235, -0.085]], inks::fine(INK, 0.7));
	// the brow, fine and arched
	ink.add(tube.call([[sd * 0.035, -0.145], [sd * 0.1, -0.172], [sd * 0.17, -0.178], [sd * 0.245, -0.152]], [1.6, 3.4, 2.4, 0.6]).hatch(0.9, #{ angle: [FT + 0.25] }), inks::fine(INK, 0.8));
	// cheekbone and the hollow under it
	ink.add(shapes::shape(shapes::loop_curve([fp.call(sd * 0.21, 0.02), fp.call(sd * 0.3, 0.0), fp.call(sd * 0.31, 0.12), fp.call(sd * 0.25, 0.24), fp.call(sd * 0.22, 0.14)], 5)).hatch(2.2, #{ angle: [FT + 1.1], roughness: 0.5 }), inks::fine(SHADOW, 0.5));
}
// the nose: the bridge's shadow down the far side, the tip, the wings
ink.add(tube.call([[-0.03, -0.1], [-0.038, 0.0], [-0.05, 0.08], [-0.068, 0.13]], [0.8, 3.0, 4.0, 2.0]).hatch(1.6, #{ angle: [FT + 1.0] }), inks::fine(SHADOW, 0.6));
line.call([[-0.075, 0.125], [-0.062, 0.147], [-0.03, 0.152]], inks::detail(INK, 1.1));
line.call([[0.072, 0.125], [0.06, 0.147], [0.03, 0.152]], inks::detail(INK, 1.0));
line.call([[-0.022, 0.158], [0.0, 0.162], [0.022, 0.158]], inks::fine(INK, 0.7));
for sd in [-1.0, 1.0] { ink.add(inks::solid(shapes::closed(shapes::ellipse_points(fp.call(sd * 0.035, 0.152), 3.4, 1.8, 10)), 0.9), inks::fill(INK, 0.9)); }
// the philtrum, faint
line.call([[-0.016, 0.168], [-0.02, 0.21], [-0.024, 0.236]], inks::fine(SHADOW, 0.5));
line.call([[0.016, 0.168], [0.02, 0.21], [0.024, 0.236]], inks::fine(SHADOW, 0.5));
// the lips, parted: the bow of the upper, the full lower, their shade
line.call([[-0.112, 0.262], [-0.065, 0.238], [-0.026, 0.228], [0.0, 0.237], [0.026, 0.228], [0.065, 0.238], [0.112, 0.262]], inks::detail(INK, 1.2));
line.call([[-0.088, 0.278], [-0.045, 0.306], [0.0, 0.315], [0.045, 0.306], [0.088, 0.278]], inks::detail(INK, 0.9));
ink.add(shapes::closed(curve.call([[-0.12, 0.261], [-0.06, 0.243], [0.0, 0.246], [0.06, 0.243], [0.12, 0.261], [0.05, 0.258], [0.0, 0.26], [-0.05, 0.258]])).hatch(1.3, #{ angle: [FT + 0.7] }), inks::fine(SHADOW, 0.7));
ink.add(shapes::closed(curve.call([[-0.095, 0.276], [0.0, 0.276], [0.095, 0.276], [0.05, 0.296], [0.0, 0.303], [-0.05, 0.296]])).hatch(1.8, #{ angle: [FT + 0.7] }), inks::fine(SHADOW, 0.55));
line.call([[-0.04, 0.345], [0.0, 0.352], [0.04, 0.345]], inks::fine(SHADOW, 0.7));
// her mark, under her left eye: on our right, as she looks up at us
let MARK = fp.call(0.16, 0.03);
ink.add(inks::solid(new_circle(MARK, 4.2), 0.9), inks::fill(INK, 0.9));
// the far side of her face and her jaw in the lantern's shadow
ink.add(face.hatch(2.8, #{ angle: [FT + 1.0], roughness: 0.6 }).erase_inside(shapes::closed(shapes::ellipse_points(fp.call(0.07, 0.02), FS * 0.31, FS * 0.56, 40)).rotate_around(fp.call(0.07, 0.02), FT), #{ fill_rule: "nonzero" }), inks::fine(SHADOW, 0.45));
line.call([[-0.27, 0.27], [-0.17, 0.42], [-0.07, 0.5], [0.0, 0.515]], inks::fine(INK, 0.8));
ink.add(neck.hatch(2.2, #{ angle: [FT + 1.0], roughness: 0.6 }).erase_inside(shapes::closed(shapes::ellipse_points(fp.call(0.06, 0.52), FS * 0.085, FS * 0.14, 20)), #{ fill_rule: "nonzero" }), inks::fine(SHADOW, 0.5));
line.call([[-0.06, 0.43], [-0.02, 0.46], [0.04, 0.45]], inks::fine(SHADOW, 0.55));
ink.add(neck.hatch(1.4, #{ angle: [FT + 0.2], roughness: 0.6 }).erase_outside(shapes::closed([fp.call(-0.3, 0.58), fp.call(0.3, 0.58), fp.call(0.3, 0.8), fp.call(-0.3, 0.8)]), #{ fill_rule: "nonzero" }), inks::fine(bg::deep(), 0.85));
// the hairline, the parting, the strands over her brow
line.call([[0.0, -0.545], [0.01, -0.5], [0.0, -0.46]], inks::fine(INK, 0.8));
for q in [[-0.02, -0.5, -0.16, -0.47, -0.28, -0.36, -0.33, -0.16], [0.02, -0.5, 0.17, -0.47, 0.28, -0.35, 0.33, -0.15], [-0.05, -0.49, -0.2, -0.42, -0.3, -0.26, -0.335, -0.05], [0.05, -0.49, 0.21, -0.42, 0.31, -0.25, 0.336, -0.04]] {
	line.call([[q[0], q[1]], [q[2], q[3]], [q[4], q[5]], [q[6], q[7]]], inks::fine(INK, 0.75));
}

// ---- her hair, spread about her in the water and frozen so ----

let hair = new_path();
let strands = new_path();
let BRAILLE_AT = fp.call(-0.56, 0.3);
let clear_of = BRAILLE_AT + vec2(-60, 10);
for c in 0..44 {
	// from the parting, round the face to below the jaw on both sides
	let side = if c < 22 { -1.0 } else { 1.0 };
	let u = (c % 22 + 0.5 + 0.3 * chance::either_way(17, c, 1)) / 22.0;
	let at = -PI() / 2.0 + side * (0.15 + 2.05 * u);
	let root = fp.call(0.29 * at.cos(), -0.1 + 0.45 * at.sin());
	let away = vec2(at.cos() * 1.15, at.sin() * 0.9).normalized().rotated(FT);
	let th = away.y.atan(away.x) + side * 0.35 * (1.0 - u);
	let curl = side * (0.5 + 0.9 * chance::of(17, c, 2)) * if chance::of(17, c, 3) > 0.3 { 1.0 } else { -1.0 };
	let len = FS * (0.62 + 0.8 * chance::of(17, c, 4));
	let waves = 1.5 + 1.5 * chance::of(17, c, 5);
	let phase = 6.0 * chance::of(17, c, 6);
	let w0 = 12.0 + 14.0 * chance::of(17, c, 7);
	let pts = [root];
	let p = root;
	let n = 26;
	for j in 1..=n {
		let t = j / n.to_float();
		let a = th + curl * t * t + 0.55 * (waves * PI() * t + phase).sin() * (0.25 + t);
		p += shapes::polar(a) * (len / n);
		pts.push(p);
	}
	let crosses = false;
	for q in pts { if (q - clear_of).length() < 112.0 { crosses = true; } }
	if crosses { continue; }
	let widths = [];
	for j in 0..=n { let t = j / n.to_float(); widths.push(0.5 + w0 * (1.0 - t) ** 0.9 * (0.75 + 0.25 * (t * 9.0 + c).sin())); }
	hair.append(shapes::shape(shapes::tube(pts, widths)));
	// its strands, drawn down the lit lock
	for d in [-0.32, 0.0, 0.3] { strands.append(new_polyline(shapes::offset(pts, w0 * d * 0.5).extract(1, 20))); }
	// a wisp or two off its end
	for k in 0..2 {
		let q = pts[n - 4 - k * 3];
		let a = th + curl + 0.6 * chance::either_way(19, c * 3 + k, 1);
		let wisp = [q];
		let r = q;
		for j in 1..=8 { r += shapes::polar(a + 0.5 * (j * 0.7 + k).sin()) * (len * 0.04); wisp.push(r); }
		let ok = true;
		for q2 in wisp { if (q2 - clear_of).length() < 112.0 { ok = false; } }
		if ok { hair.append(shapes::sliver(wisp, 2.2)); }
	}
}

// ---- her left arm raised, its hand against the ice in the red mitten ----

let HAND = fp.call(0.86, -0.18);
let HT = FT - 0.12;
let hp = |x, y| HAND + (vec2(x, y) * FS).rotated(HT);
let mitten = shapes::shape(shapes::loop_curve([hp.call(-0.085, 0.12), hp.call(-0.1, -0.02), hp.call(-0.09, -0.13), hp.call(-0.04, -0.19), hp.call(0.03, -0.19), hp.call(0.085, -0.13), hp.call(0.1, -0.02), hp.call(0.09, 0.12)], 6));
let thumb = shapes::shape(shapes::loop_curve([hp.call(-0.085, 0.07), hp.call(-0.16, 0.0), hp.call(-0.2, -0.07), hp.call(-0.17, -0.1), hp.call(-0.12, -0.05), hp.call(-0.09, -0.02)], 6));
let cuff = shapes::closed([hp.call(-0.1, 0.11), hp.call(0.1, 0.11), hp.call(0.11, 0.2), hp.call(-0.11, 0.2)]);
let red_ink = new_canvas();
let RED = bg::red();
red_ink.add(inks::solid(new_path().append(mitten.copy()).append(thumb.copy()), 1.0), inks::fill(RED, 1.0));
red_ink.add(inks::solid(cuff.copy(), 1.3), inks::fill(RED, 1.3));
let knit = new_path();
for r in 0..8 { for c in 0..5 {
	let at = hp.call(-0.07 + 0.035 * c, -0.14 + 0.032 * r);
	knit.append(new_polyline([at + vec2(-2.6, -2.0).rotated(HT), at + vec2(0, 2.2).rotated(HT), at + vec2(2.6, -2.0).rotated(HT)]));
} }
red_ink.add(knit, inks::fine("#4d0d0a", 0.6));
for k in 0..7 { red_ink.add(new_line(hp.call(-0.1 + 0.033 * k, 0.115), hp.call(-0.105 + 0.035 * k, 0.195)), inks::fine("#4d0d0a", 0.7)); }
red_ink.add(mitten, inks::detail(INK, 1.0));
red_ink.add(thumb, inks::detail(INK, 1.0));
red_ink.add(cuff, inks::detail(INK, 1.0));
// her coat: dark stuff in the dark, only the lantern on its edges, its
// collar's fur, the folds of the sleeve
let coat = new_path();
let rimlit = |list, w| { let pts = []; for q in list { pts.push(fp.call(q[0], q[1])); } coat.append(shapes::sliver(shapes::curve(pts, 6), w)); };
rimlit.call([[-0.17, 0.66], [-0.36, 0.71], [-0.56, 0.8], [-0.7, 0.98]], 5.0);
rimlit.call([[0.17, 0.66], [0.3, 0.69], [0.42, 0.66], [0.5, 0.58]], 4.6);
rimlit.call([[0.53, 0.5], [0.62, 0.3], [0.72, 0.1], [0.79, 0.0]], 4.0);
rimlit.call([[0.66, 0.6], [0.76, 0.35], [0.86, 0.12], [0.93, 0.02]], 3.2);
rimlit.call([[-0.3, 0.86], [-0.24, 1.02], [-0.25, 1.2]], 2.6);
rimlit.call([[0.22, 0.84], [0.3, 1.0], [0.28, 1.16]], 2.4);
for k in 0..26 {
	let t = k / 25.0;
	let at = fp.call(-0.46 + 0.92 * t, 0.66 + 0.06 * (PI() * t).sin() * -1.0 + 0.1 * (2.0 * t - 1.0).abs());
	let d = vec2(chance::either_way(27, k, 1) * 0.4, 1.0).normalized().rotated(FT);
	coat.append(shapes::sliver([at, at + d * 6.0, at + d * (10.0 + 8.0 * chance::of(27, k, 2))], 2.4));
}
let coat_ink = new_canvas();
// where the mitten presses the ice, a rim of frost
let press = new_path();
for k in 0..34 {
	let a = 2.0 * PI() * k / 34.0;
	let at = HAND + vec2(a.cos() * FS * 0.2, a.sin() * FS * 0.26).rotated(HT) + vec2(0, -FS * 0.01);
	press.append(bg::frost_w(at, a + HT, 10.0 + 10.0 * chance::of(23, k, 1), 1, 80 + k, 1.8));
}

// ---- her last breath: grandmother's dots, the first by her lips ----

let breath = new_path();
let word = story::last_breath();
for (ch, k) in word.chars() {
	let top = BRAILLE_AT + vec2(-46.0 * k, -12.0);
	for d in bg::braille_dots(ch) {
		let col = if d <= 3 { 0.0 } else { 1.0 };
		let row = ((d - 1) % 3).to_float();
		let at = top + vec2(col * 13.0, row * 13.0) + vec2(chance::either_way(29, k * 7 + d, 1), chance::either_way(29, k * 7 + d, 2)) * 0.6;
		breath.append(shapes::closed(shapes::ellipse_points(at, 4.2, 3.8, 12)));
	}
}
let mouth = fp.call(-0.12, 0.266);
for k in 0..8 {
	let t = k / 7.0;
	let at = mouth + (BRAILLE_AT + vec2(26, 2) - mouth) * t + vec2(0, -7.0 * (PI() * t).sin());
	breath.append(new_circle(at, 1.0 + 0.7 * t));
}

// ---- the ice over her ----

let snow = new_path();
for f in bg::snow_line("FALL LOW", vec2(388, 1006), vec2(56, 0), 61) { snow.append(bg::flake_holes(bg::flake(f[0], f[1], 21.0, f[2]), 3.5)); }
for f in bg::snow_line("RISE HIGH", vec2(366, 1082), vec2(56, 0), 62) { snow.append(bg::flake_holes(bg::flake(f[0], f[1], 21.0, f[2]), 3.5)); }
let flowers = new_path();
for k in 0..58 {
	let a = 2.0 * PI() * (k + 0.4 * chance::of(4, k, 1)) / 58.0;
	let at = HOLE + vec2(a.cos() * (RH - 4.0), a.sin() * (RH - 4.0) * 0.98);
	flowers.append(bg::frost_w(at, a + PI() + 0.5 * chance::either_way(4, k, 2), 22.0 + 26.0 * chance::of(4, k, 3), 1, 300 + k, 2.2));
}
let cracks = bg::cracks(HOLE + vec2(270, 300), 4, 170.0, 19, -2.6, 1.4);
cracks.append(bg::cracks(HOLE + vec2(-340, -140), 3, 120.0, 20, -0.6, 1.2));

let holes = new_path().append(face.copy()).append(neck.copy()).append(hair).append(mitten.copy()).append(thumb.copy()).append(cuff.copy())
	.append(coat).append(press).append(breath).append(snow).append(flowers).append(cracks);
holes.erase_inside(parting, #{ fill_rule: "nonzero" });
let black = new_canvas();
bg::dark_about(black, breather, holes, FC + vec2(30, 30), 0.92, [190.0, 235.0, 280.0, 325.0, 370.0, 410.0], [0.3, 0.38, 0.46, 0.55, 0.64, 0.74, 0.84], bg::ice_glow(FC, 540.0), 1.7);
black.add(parting.hatch(1.1, #{ angle: [0.0] }), inks::fine(bg::night(), 0.9));
let rim = new_canvas();
rim.add(strands, inks::fine(SHADOW, 0.45));
rim.add(breather, inks::contour(INK, 1.3));
rim.add(shapes::closed(shapes::ellipse_points(HOLE, RH + 7.0, (RH + 7.0) * 0.98, 120)), inks::fine(INK, 0.7));

// ---- the words ----

let words = new_canvas();
words.add(bg::note(story::text("face"), vec2(110, 1150), 980, 26.0));
let ghost = bg::backwards(story::ghost("face"), vec2(700, 1420), 380, 30.0, -0.03);

leaf.figures.add(black).add(coat_ink).add(ink).add(red_ink).add(rim).add(words).add(ghost);
journal_entry.add(bg::page(leaf));
