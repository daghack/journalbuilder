// Night the eighth: no night at all, only the letter she keeps. Aurel's,
// from the glassworks, on his stationery (the cones at Varn by their
// furnace light, in a little oval at the head), opened out along its
// folds, its red seal broken in two at the edge. He writes to his Sela
// what only Sela would know: the mark under her left eye, the dots she
// pricked for him in the dark, the hand she wrote with, that she sang. In
// the margin he has drawn her singing, the mark where he kissed it (from
// in front, as he saw her: on our right). Laid by it, a snowdrop, pressed.
// In the other hand: he kissed my cheek, not hers.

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
const IRON = "#2a1d16";
seed(181);

let leaf = bg::leaf("letter", 71);
bg::heading(leaf, story::night("letter"), 0.9375, story::ice_moon("letter"));
let a = story::letter();

let S0 = vec2(176, 232);
const SW = 840.0;
const SH = 1050.0;
const TILT = 0.021;
let centre = S0 + vec2(SW / 2.0, SH / 2.0);

// ---- the sheet: laid paper, its deckle, its folds ----

let edge = [];
for j in 0..=24 { edge.push(S0 + vec2(SW * j / 24.0, 1.6 * chance::either_way(5, j, 1))); }
for j in 1..=30 { edge.push(S0 + vec2(SW + 1.8 * chance::either_way(5, 30 + j, 1), SH * j / 30.0)); }
for j in 1..=24 { edge.push(S0 + vec2(SW - SW * j / 24.0, SH + 1.6 * chance::either_way(5, 60 + j, 1))); }
for j in 1..30 { edge.push(S0 + vec2(1.8 * chance::either_way(5, 90 + j, 1), SH - SH * j / 30.0)); }
let sheet = shapes::closed(edge);
let paper = new_canvas();
// the shadow it casts on the page, and the page under its corner
let shade = shapes::closed([S0 + vec2(SW, 10), S0 + vec2(SW + 9, 18), S0 + vec2(SW + 9, SH + 9), S0 + vec2(18, SH + 9), S0 + vec2(10, SH), S0 + vec2(SW, SH)]);
paper.add(shade.hatch(1.8, #{ angle: [0.8], roughness: 0.4 }), inks::fine(SHADOW, 0.7));
paper.add(sheet.copy(), inks::detail(IRON, 0.6));
// its folds, in three
for f in [1.0, 2.0] {
	let y = SH * f / 3.0;
	paper.add(new_polyline([S0 + vec2(2, y), S0 + vec2(SW / 2.0, y + 1.2), S0 + vec2(SW - 2, y - 0.6)]), inks::fine(SHADOW, 0.55));
	paper.add(bg::rect(S0.x + 2, S0.y + y + 1, S0.x + SW - 2, S0.y + y + 12).hatch(2.4, #{ angle: [0.02], roughness: 0.5 }), inks::fine("#b8ad9a", 0.3));
}
paper.add(new_line(S0 + vec2(SW / 2.0, 2), S0 + vec2(SW / 2.0 + 0.8, SH - 2)), inks::fine("#b8ad9a", 0.4));

// ---- the head of his paper: the cones at Varn, by their furnaces ----

let V = S0 + vec2(SW / 2.0, 116);
const VX = 176.0;
const VY = 70.0;
let oval = shapes::closed(shapes::ellipse_points(V, VX, VY, 72));
let GROUND = V.y + 40.0;
fn cone(foot, h, w) {
	shapes::closed([foot + vec2(-w / 2.0, 0), foot + vec2(-w * 0.32, -h * 0.55), foot + vec2(-w * 0.16, -h), foot + vec2(w * 0.16, -h), foot + vec2(w * 0.32, -h * 0.55), foot + vec2(w / 2.0, 0)])
}
let c1 = vec2(V.x - 58, GROUND);
let c2 = vec2(V.x + 46, GROUND);
let cones = new_path().append(cone(c1, 84.0, 66.0)).append(cone(c2, 100.0, 78.0));
cones.append(bg::rect(V.x - 140, GROUND - 16, V.x + 146, GROUND + 40));
cones.append(shapes::closed([vec2(V.x - 10, GROUND - 16), vec2(V.x - 4, GROUND - 30), vec2(V.x + 4, GROUND - 30), vec2(V.x + 10, GROUND - 16)]));
let mouths = new_path();
for (c, k) in [c1, c2] {
	let w = if k == 0 { 13.0 } else { 15.0 };
	mouths.append(shapes::closed([c + vec2(-w, 0)] + shapes::arc_points(c + vec2(0, -18), w, PI(), 2.0 * PI(), 10) + [c + vec2(w, 0)]));
}
let windows = new_path();
for k in 0..6 { windows.append(bg::rect(V.x - 128 + 46.0 * k + (if k > 2 { 30.0 } else { 0.0 }), GROUND - 4, V.x - 120 + 46.0 * k + (if k > 2 { 30.0 } else { 0.0 }), GROUND + 6)); }
let sparks = new_path();
for k in 0..34 {
	let base = if k % 2 == 0 { c1 + vec2(0, -84) } else { c2 + vec2(0, -100) };
	let p = base + vec2(26.0 * chance::either_way(9, k, 1), -6.0 - 40.0 * chance::of(9, k, 2));
	sparks.append(new_circle(p, 1.4 + 0.8 * chance::of(9, k, 3)));
}
// the smoke off the cones, lit from below where it leaves them
let smoke = new_path();
let smoke_lit = new_path();
for (top, k) in [c1 + vec2(0, -84), c2 + vec2(0, -100)] {
	for s in 0..3 {
		let pts = [];
		for j in 0..=16 {
			let t = j / 16.0;
			pts.push(top + vec2(-4.0 + 4.0 * s + 70.0 * t * t + 7.0 * (t * 9.0 + s + k).sin(), -44.0 * t - 8.0 * t * t));
		}
		smoke.append(new_polyline(pts));
		if s == 1 { smoke_lit.append(shapes::sliver(pts.extract(0, 6), 3.2)); }
	}
}
let vignette = new_canvas();
let sky_holes = new_path().append(cones.copy()).append(sparks).append(smoke_lit);
bg::dark_about(vignette, oval, sky_holes, vec2(V.x, GROUND), 0.6, [40.0, 80.0, 120.0, 170.0], [0.3, 0.42, 0.54, 0.66, 0.78], bg::glow([[0.0, "#6a3b22"], [0.35, bg::deep()], [1.0, NIGHT]], vec2(V.x, GROUND), 200.0), 1.5);
let cone_mass = cones.copy().erase_outside(oval.copy(), #{ fill_rule: "nonzero" });
engraving::mass(vignette, cone_mass, new_path().append(mouths.copy()).append(windows.copy()), NIGHT, 1.3);
for (c, k) in [c1, c2] {
	for r in 0..9 {
		let ang = PI() + PI() * (r + 0.5) / 9.0;
		let d = shapes::polar(ang);
		vignette.add(new_line(c + vec2(0, -10) + d * 6.0, c + vec2(0, -10) + d * 12.0), inks::fine("#6a3b22", 0.5));
	}
}
vignette.add(smoke.erase_outside(oval.copy(), #{ fill_rule: "nonzero" }), inks::fine(SHADOW, 0.55));
vignette.add(oval.copy(), inks::detail(IRON, 1.1));
vignette.add(shapes::closed(shapes::ellipse_points(V, VX + 7.0, VY + 7.0, 72)), inks::fine(IRON, 0.6));
let head = write_line("VARN  GLASSWORKS", vec2(0, 0), bg::label_hand_in(17.0, IRON));
let hb = head.bounds();
vignette.add(head.translate_by(vec2(V.x - (hb.min.x + hb.max.x) / 2.0, V.y + VY + 30.0 - hb.max.y)));
vignette.add(new_line(vec2(V.x - 90, V.y + VY + 40), vec2(V.x + 90, V.y + VY + 40)), inks::fine(IRON, 0.6));

// ---- his letter ----

let words = new_canvas();
let date = write_line(a.from, vec2(0, 0), bg::aurel_hand(25.0));
let db = date.bounds();
words.add(date.translate_by(S0 + vec2(SW - 70.0 - db.max.x, 300.0 - db.max.y)));
words.add(write_line(a.to, S0 + vec2(76, 362), bg::aurel_hand(27.0)));
let body = write_block(a.body, S0 + vec2(96, 420), SW - 150.0, bg::aurel_hand(27.0));
words.add(body.canvas);
let sign = write_line(a.sign, vec2(0, 0), bg::aurel_hand(34.0));
let sb = sign.bounds();
let sign_y = body.bottom + 24.0;
words.add(sign.translate_by(vec2(S0.x + SW - 150.0 - sb.max.x, sign_y - sb.max.y)));

// his drawing of her in the margin, singing, the mark under her left eye
let F = vec2(S0.x + 150.0, sign_y + 34.0);
let doodle = new_canvas();
let pen = inks::fine(IRON, 0.9);
let face = [];
for j in 0..=26 {
	let t = PI() * 2.0 * j / 26.0;
	face.push(F + vec2(t.sin() * 30.0 * (1.0 - 0.18 * (t.cos() + 1.0) * 0.5), -t.cos() * 40.0));
}
doodle.add(new_polyline(shapes::curve(face, 3)), pen);
doodle.add(new_polyline(shapes::curve([F + vec2(-34, -10), F + vec2(-40, -40), F + vec2(-20, -58), F + vec2(10, -58), F + vec2(34, -40), F + vec2(36, -6)], 4)), pen);
for s in [-1.0, 1.0] {
	doodle.add(new_polyline(shapes::curve([F + vec2(s * 38, -20), F + vec2(s * 46, 20), F + vec2(s * 40, 52)], 4)), pen);
	doodle.add(new_polyline(shapes::arc_points(F + vec2(s * 12, -8), 6.0, PI() + 0.4, 2.0 * PI() - 0.4, 6)), pen);
}
doodle.add(new_circle(F + vec2(10, 7), 1.6), inks::detail(IRON, 1.6));
doodle.add(new_polyline([F + vec2(0, 2), F + vec2(-2, 11), F + vec2(2, 12)]), pen);
doodle.add(shapes::closed(shapes::ellipse_points(F + vec2(0, 24), 5.0, 6.5, 12)), pen);
let notes = [[F + vec2(62, -18), 0.0], [F + vec2(88, -44), 1.0], [F + vec2(118, -30), 2.0]];
for q in notes {
	let p = q[0];
	doodle.add(shapes::closed(shapes::ellipse_points(p, 5.0, 3.6, 10)).hatch(1.0, #{ angle: [0.5] }), pen);
	doodle.add(new_line(p + vec2(4.6, -1), p + vec2(4.6, -26)), pen);
	doodle.add(new_polyline([p + vec2(4.6, -26), p + vec2(12, -20), p + vec2(13, -12)]), pen);
}
doodle.add(write_line("you, singing", F + vec2(58, 30), bg::aurel_hand(22.0)));

// ---- his seal, broken in two at the edge ----

let W = S0 + vec2(SW - 6, SH * 2.0 / 3.0 + 4.0);
let blob = [];
for j in 0..30 {
	let t = 2.0 * PI() * j / 30.0;
	blob.push(W + shapes::polar(t) * (27.0 + 3.0 * chance::either_way(13, j, 1)));
}
let crack = [W + vec2(-4, -34), W + vec2(2, -16), W + vec2(-3, -2), W + vec2(4, 12), W + vec2(-1, 34)];
let left_half = shapes::closed(blob).erase_outside(shapes::closed([W + vec2(-60, -60), W + vec2(-4, -60)] + crack + [W + vec2(-1, 60), W + vec2(-60, 60)]), #{ fill_rule: "nonzero" });
let right_half = shapes::closed(blob).erase_outside(shapes::closed([W + vec2(60, -60), W + vec2(-4, -60)] + crack + [W + vec2(-1, 60), W + vec2(60, 60)]), #{ fill_rule: "nonzero" });
right_half.translate_by(vec2(9, 5));
let seal = new_canvas();
for h in [left_half, right_half] {
	seal.add(h.copy().hatch(1.1, #{ angle: [0.7, 2.2], roughness: 0.3 }), inks::fine(RED, 0.8));
	seal.add(h, inks::detail(RED, 1.0));
}
seal.add(shapes::sliver(shapes::arc_points(W + vec2(-2, 0), 17.0, 0.9 * PI(), 1.6 * PI(), 10), 1.6), inks::fine("#5a0f0c", 0.8));
seal.add(new_polyline([W + vec2(-12, 12), W + vec2(-6, -10), W + vec2(-2, 0)]), inks::detail("#5a0f0c", 1.2));
seal.add(new_polyline([W + vec2(10, -6), W + vec2(15, 13)]), inks::detail("#5a0f0c", 1.2));

// the sheet's things turn with it
let sheet_canvas = new_canvas().add(paper).add(vignette).add(words).add(doodle).add(seal);
sheet_canvas.rotate_around(centre, TILT);

// ---- a snowdrop, pressed, laid by it ----

let P = vec2(1000, 1080);
let drop = new_canvas();
let stem = shapes::curve([P + vec2(40, 250), P + vec2(30, 140), P + vec2(10, 40), P + vec2(-12, -8), P + vec2(-34, 4), P + vec2(-40, 22)], 6);
drop.add(new_polyline(stem), inks::detail("#4e5a48", 1.6));
drop.add(new_polyline(shapes::offset(stem, 1.6)), inks::fine("#4e5a48", 0.6));
for side in [-1.0, 1.0] {
	let leaf_pts = shapes::curve([P + vec2(40, 250), P + vec2(40 + side * 18, 170), P + vec2(36 + side * 30, 90), P + vec2(34 + side * 34, 40)], 6);
	let back = shapes::curve([P + vec2(34 + side * 34, 40), P + vec2(40 + side * 26, 110), P + vec2(42 + side * 10, 190), P + vec2(40, 250)], 6);
	let blade = shapes::closed(leaf_pts + back);
	drop.add(blade.copy().hatch(1.6, #{ angle: [1.45] }), inks::fine("#5d6b55", 0.5));
	drop.add(blade, inks::fine("#4e5a48", 0.8));
}
// the flower hanging from the stem's end: three long petals and the
// little cup inside, its notch marked
let H = P + vec2(-40, 24);
drop.add(shapes::closed(shapes::ellipse_points(H + vec2(0, -2), 6.0, 5.0, 10)).hatch(1.0, #{ angle: [0.3] }), inks::fine("#4e5a48", 0.7));
for (q, k) in [[-14.0, 0.18], [0.0, 0.0], [14.0, -0.18]] {
	let tip = H + vec2(q[0] * 1.3, 62);
	let petal = shapes::closed(shapes::curve([H + vec2(q[0] * 0.3, 2), H + vec2(q[0] + 10.0, 24), tip + vec2(4, -6), tip, tip + vec2(-4, -6), H + vec2(q[0] - 10.0, 24)], 4));
	drop.add(petal.copy(), inks::fine(INK, 0.8));
	drop.add(new_polyline([H + vec2(q[0] * 0.3, 6), H + vec2(q[0] * 0.9, 30), tip + vec2(0, -10)]), inks::fine(SHADOW, 0.5));
}
drop.add(new_polyline([H + vec2(-7, 42), H + vec2(0, 48), H + vec2(7, 42)]), inks::detail("#4e5a48", 1.2));
// a strip of paper pasted over its stem
let strip = shapes::closed([P + vec2(4, 130), P + vec2(74, 118), P + vec2(78, 146), P + vec2(8, 158)]);
drop.add(strip.copy().hatch(2.0, #{ angle: [0.6], roughness: 0.4 }), inks::fine("#c9bfae", 0.5));
drop.add(strip, inks::fine(SHADOW, 0.7));

drop.translate_by(P * -1.0).scale_by(vec2(1.45, 1.45)).translate_by(vec2(985, 1010));

let notes_canvas = new_canvas();
notes_canvas.add(bg::note(story::text("letter"), vec2(110, 1350), 760, 26.0));
let ghost = bg::backwards(story::ghost("letter"), vec2(700, 1460), 380, 30.0, -0.04);

leaf.figures.add(sheet_canvas).add(drop).add(notes_canvas).add(ghost);
journal_entry.add(bg::page(leaf));
