// The second night: the Bell. A bell rings under the water and it climbs
// out onto the top of the drowned tower: its head a bell with eyes in its
// mouth, its tongue the clapper (a piece of the moon), eight arms in bell
// sleeves, a rope in every hand, and the ropes go up to eight bells
// hanging from nothing in the dark, drowned and green. Ringers number
// bells from the least: their sizes give their numbers, and each bears a
// letter (least to greatest, COMPLINE: the Witness's key). Every rope is
// written on, top to bottom; laid in the order its hour's row rings (row
// IV of the change on Ysolt's card: the handbell is at IV on the dark
// page's clock), they read across (I RANG FOR ALL THAT FELL BUT ONE...).
// It gives her a handbell that will not ring.

import "lib/shapes" as shapes;
import "lib/chance" as chance;
import "lib/story" as story;
import "lib/wake" as wake;

seed(744);

const W = 1200.0;
const H = 1600.0;
const HORIZON = 1320.0;
let YSOLT = vec2(150, 1502);
const K = 1.8;
let HEADC = vec2(806, 950);
const HEAD_R = 74.0;
const ROW0 = 540.0;
const ROW_STEP = 44.0;

// the bells left to right by number (1 the least), four each side of it
let order = [3, 7, 1, 5, 8, 2, 6, 4];
let rope_x = |p| if p < 4 { 474.0 + 78.0 * p } else { 904.0 + 78.0 * (p - 4) };
let bell_y = |p| if p % 2 == 0 { 250.0 } else { 410.0 };
let bell_r = |b| 18.0 + 5.5 * b;
// the rope's place out from the Bell: 0 the inmost, held highest
let out_of = |p| if p < 4 { 3 - p } else { p - 4 };
let hand_at = |p| vec2(if p < 4 { 474.0 + 78.0 * p } else { 904.0 + 78.0 * (p - 4) }, 880.0 + 32.0 * (if p < 4 { 3 - p } else { p - 4 }));
let ropes = story::ropes();
let key = story::bells_drowned();

// n of x.
fn rep(x, n) { let a = []; for i in 0..n { a.push(x); } a }

// A bell's outline about `c`, r its half-width: crown, shoulders, waist,
// the flare to its lip, and the near rim of its mouth, `sq` of r below
// the far. Gives the points.
fn bell_points(c, r, sq) {
	let half = [vec2(0.0, -1.0), vec2(0.3, -0.98), vec2(0.46, -0.86), vec2(0.52, -0.55), vec2(0.56, -0.15), vec2(0.66, 0.2), vec2(0.86, 0.45), vec2(1.0, 0.6)];
	let pts = [];
	for p in half { pts.push(c + vec2(p.x, p.y) * r); }
	for k in 1..12 {
		let a = PI() * k / 12.0;
		pts.push(c + vec2(a.cos(), 0.6 + sq * a.sin()) * r);
	}
	for j in 0..half.len() {
		let p = half[half.len() - 1 - j];
		pts.push(c + vec2(-p.x, p.y) * r);
	}
	pts
}

// The elbow of an arm from `sh` to `hand`: bent out and down.
fn elbow_of(sh, hand) {
	let d = hand - sh;
	let n = vec2(d.y, -d.x).normalized();
	if n.y < 0.0 { n = n * -1.0; }
	sh + d * 0.55 + n * (d.length() * 0.22)
}

// ---- what stays bare: her card of the change, the eyes in its mouth ----

let CARD = vec2(236, 1134);
let CARD_W = 320.0;
let CARD_H = 280.0;
let EYE_L = 26.0;
let eyes_at = [HEADC + vec2(-23, HEAD_R * 0.6 - 2.0), HEADC + vec2(23, HEAD_R * 0.6 - 2.0)];
let card_at = |g| new_rectangle(CARD, CARD_W + g * 2.0, CARD_H + g * 2.0).rotate_around(CARD, -0.03);
let eye_holes = |g| new_path().append(wake::oval(eyes_at[0], EYE_L * 0.62 + g, (EYE_L * 0.3 + g) / (EYE_L * 0.62 + g))).append(wake::oval(eyes_at[1], EYE_L * 0.62 + g, (EYE_L * 0.3 + g) / (EYE_L * 0.62 + g)));
let bare_at = |g| new_path().append(card_at.call(g)).append(eye_holes.call(g));

// ---- the night ----

let sky = new_canvas();
wake::wash_bare(sky, wake::rect(-30, -30, W + 30, HORIZON + 16), new_path(), bare_at, wake::indigo(), #{ w: 42.0 });
wake::wash_bare(sky, wake::rect(-30, -30, W + 30, 640), new_path(), bare_at, wake::night(), #{ w: 42.0, gap: 24.0, lo: 0.45, hi: 0.75 });
let stars = new_path();
for k in 0..90 {
	let p = vec2(W * chance::of(4, k, 1), 20 + 1260 * chance::of(4, k, 2) * chance::of(4, k, 5));
	if p.x < 440 && p.y > 200 { continue; }
	if p.x > 440 && p.y > 180 && p.y < 1000 && (p.x < 720 || p.x > 892) { continue; }
	if (p - HEADC).length() < 130 { continue; }
	stars.append(new_circle(p, if chance::of(4, k, 3) > 0.9 { 1.8 } else { 1.0 }));
}
sky.add(stars, wake::even(wake::cold(), "Ink Pen", 1.6, 0.6, 0.9));
wake::far_moon(sky, vec2(1110, 104), 30.0);

let water = new_canvas();
wake::wash_bare(water, wake::rect(-30, HORIZON + 2, W + 30, H + 30), new_path(), bare_at, wake::sea(), #{ w: 32.0 });
wake::wash(water, wake::rect(-30, 1440, W + 30, H + 30), new_path(), wake::night(), #{ w: 32.0, gap: 24.0, lo: 0.35, hi: 0.6 });
let ripples = new_path();
let green_ripples = new_path();
for k in 0..240 {
	let y = HORIZON + 8 + (H - HORIZON) * chance::of(6, k, 1);
	let depth = (y - HORIZON) / (H - HORIZON);
	let x = -20 + (W + 40) * chance::of(6, k, 2);
	let len = 8 + 50 * depth * chance::of(6, k, 3);
	if (x - 806).abs() < 170 && chance::of(6, k, 4) > 0.4 {
		green_ripples.append(new_line(vec2(x - len, y), vec2(x + len, y + 1)));
	} else {
		ripples.append(new_line(vec2(x - len, y), vec2(x + len, y + 1)));
	}
}
water.add(ripples, wake::tapered(wake::glow(), "Ink Pen", 1.6, 0.2, 0.8));
water.add(green_ripples, wake::tapered("#2f7d6d", "Ink Pen", 1.8, 0.3, 0.85));

// ---- the drowned tower's top, crystal grown on it ----

let green = "#2f7d6d";
let tower = new_canvas();
let stone = shapes::closed([vec2(650, H + 30), vec2(660, 1216), vec2(966, 1216), vec2(976, H + 30)]);
let merlons = new_path();
for i in 0..6 { merlons.append(wake::rect(656 + i * 54, 1186, 656 + i * 54 + 34, 1220)); }
let window = shapes::closed(shapes::arch_points(vec2(770, 1350), vec2(856, 1350), 0.9, 18) + [vec2(856, 1440), vec2(770, 1440)]);
wake::velvet(tower, new_path().append(stone).append(merlons), window, "#0b1418", #{ w: 7.0 });
wake::halo(tower, vec2(813, 1392), 14.0, 60.0, 3, wake::song(), 1.6, #{ strength: 0.35 });
tower.add(window, wake::even(wake::glow(), "Ink Pen", 0.9, 0.6, 0.85));
tower.add(new_line(vec2(813, 1318), vec2(813, 1440)), wake::even("#0b1418", "Ink Pen", 1.6, 0.8, 0.95));
let courses = new_path();
for y in [1252.0, 1290.0] { courses.append(new_line(vec2(662, y), vec2(964, y))); }
for i in 0..5 { courses.append(new_line(vec2(700 + i * 60, 1252), vec2(700 + i * 60, 1290))); }
tower.add(courses, wake::tapered(wake::teal(), "Ink Pen", 0.8, 0.3, 0.7));
tower.add(new_polyline([vec2(656, 1186), vec2(970, 1186)]), wake::tapered(wake::glow(), "Ink Pen", 1.0, 0.4, 0.85));
tower.add(wake::rect(640, HORIZON - 2, 990, HORIZON + 20).hatch(5.0, #{ angle: [0.02] }), wake::tapered(wake::glow(), "Ink Pen", 1.0, 0.3, 0.8));
// crystal at its corners: prisms out of the stone, lit from within
let prisms = new_path();
let facets = new_path();
for pair in [[vec2(664, 1236), -1.0], [vec2(962, 1240), 1.0], [vec2(668, 1300), -1.0], [vec2(958, 1310), 1.0]] {
	let base = pair[0];
	let side = pair[1];
	let sd = (base.x + base.y).to_int();
	for j in 0..5 {
		let a = -PI() / 2.0 + side * (0.25 + 1.1 * chance::of(sd, j, 1));
		let len = 16.0 + 48.0 * chance::of(sd, j, 2) * chance::of(sd, j, 4);
		let d = vec2(a.cos(), a.sin());
		let n = vec2(-d.y, d.x);
		let w0 = 3.5 + 5.0 * chance::of(sd, j, 3);
		let at = base + n * (8.0 * (chance::of(sd, j, 5) - 0.5));
		let tip = at + d * len + n * (w0 * 0.3);
		prisms.append(shapes::closed([at + n * w0, at + n * w0 + d * len * 0.78, tip, at - n * w0 + d * len * 0.84, at - n * w0]));
		facets.append(new_polyline([at + n * (w0 * 0.2), at + n * (w0 * 0.2) + d * len * 0.8, tip]));
	}
}
wake::velvet(tower, prisms, new_path(), "#0a3a40", #{ w: 3.0 });
tower.add(prisms, wake::even(wake::glow(), "Ink Pen", 0.6, 0.6, 0.85));
tower.add(facets, wake::tapered(wake::song(), "Ink Pen", 0.5, 0.3, 0.8));

// ---- the eight bells, hanging from nothing ----

let bells_c = new_canvas();
for (b, p) in order {
	let c = vec2(rope_x.call(p), bell_y.call(p));
	let r = bell_r.call(b);
	let pts = bell_points(c, r, 0.14);
	let body = shapes::closed(pts);
	wake::halo(bells_c, c, r * 0.8, r * 1.8, 3, wake::teal(), 1.0, #{ strength: 0.2 });
	wake::velvet(bells_c, body, new_path(), green, #{ w: max(r * 0.08, 3.0) });
	// its mouth's dark, its shading, its bands, its crown, the drowned weed at its lip
	let mouth = wake::oval(c + vec2(0, r * 0.6), r * 0.96, 0.16);
	wake::velvet(bells_c, mouth, new_path(), wake::night(), #{ w: 3.0 });
	let shade = shapes::closed(shapes::curve([c + vec2(0.18, -0.9) * r, c + vec2(0.4, -0.5) * r, c + vec2(0.5, 0.0) * r, c + vec2(0.8, 0.48) * r, c + vec2(0.94, 0.56) * r, c + vec2(0.52, 0.0) * r, c + vec2(0.4, -0.86) * r], 3));
	bells_c.add(shade.hatch(max(r * 0.05, 2.0), #{ angle: [1.2] }), wake::even("#0a201c", "Ink Pen", max(r * 0.02, 0.8), 0.6, 0.85));
	let bands = new_path();
	bands.append(new_polyline(shapes::curve([c + vec2(-0.5, -0.62) * r, c + vec2(0, -0.58) * r, c + vec2(0.5, -0.62) * r], 4)));
	bands.append(new_polyline(shapes::curve([c + vec2(-0.78, 0.36) * r, c + vec2(0, 0.44) * r, c + vec2(0.78, 0.36) * r], 4)));
	bells_c.add(bands, wake::even(wake::gold(), "Ink Pen", max(r * 0.012, 0.5), 0.7, 0.9));
	bells_c.add(body, wake::even("#0c2a26", "Ink Pen", 0.6, 0.7, 0.9));
	bells_c.add(new_polyline(shapes::curve([c + vec2(-0.3, -0.92) * r, c + vec2(-0.48, -0.6) * r, c + vec2(-0.54, -0.1) * r, c + vec2(-0.7, 0.3) * r, c + vec2(-0.9, 0.52) * r], 3)), wake::tapered(wake::glow(), "Ink Pen", max(r * 0.016, 0.6), 0.3, 0.85));
	let canon = shapes::closed(shapes::tube(shapes::ellipse_points(c + vec2(0, -r * 1.08), r * 0.16, r * 0.12, 16) + [c + vec2(r * 0.16, -r * 1.08)], rep(r * 0.06, 17)));
	wake::gold_leaf(bells_c, canon, #{ leaf: 0.0, edge: 0.5 });
	let weed = new_path();
	for k in 0..3 {
		let x0 = c.x + r * (-0.7 + 0.6 * k + 0.2 * chance::of(13, b * 3 + k, 1));
		weed.append(new_polyline(shapes::curve([vec2(x0, c.y + r * 0.62), vec2(x0 + 4, c.y + r * 0.9), vec2(x0 - 3, c.y + r * 1.2)], 4)));
	}
	bells_c.add(weed, wake::tapered(green, "Ink Pen", 0.6, 0.3, 0.9));
	bells_c.add(write_at(key.sub_string(b - 1, 1), c + vec2(0, -r * 0.1), wake::card_hand_in(r * 0.55, "#071512")));
}

// ---- the ropes, written on, down to its hands ----

let ropes_c = new_canvas();
let rope = new_path();
let beads = new_path();
let sallies = new_path();
let wool = new_path();
let letters_c = new_canvas();
for (b, p) in order {
	let x = rope_x.call(p);
	let hand = hand_at.call(p);
	let top = bell_y.call(p) + bell_r.call(b) * 0.62;
	rope.append(new_polyline([vec2(x, top), vec2(x + 0.5, hand.y + 30.0), vec2(x + 3.0, hand.y + 44.0)]));
	let s = ropes[b - 1];
	for i in 0..s.len() {
		let at = vec2(x + 0.3, ROW0 + ROW_STEP * i);
		beads.append(wake::disc(at, 14.0));
		letters_c.add(write_at(s.sub_string(i, 1), at, #{ style: wake::even(wake::gold(), "Ink Pen", 1.5, 0.85, 0.95), type: new_type_style(glyphset("plain"), 22.0) }));
	}
	// the sally, the woollen grip above the hand
	sallies.append(shapes::closed(shapes::tube([hand + vec2(0, -58), hand + vec2(0, -37), hand + vec2(0, -16)], [7.0, 11.0, 9.0])));
	for j in 0..9 { wool.append(new_line(hand + vec2(-4.5, -56 + j * 4.6), hand + vec2(4.5, -53 + j * 4.6))); }
}
ropes_c.add(rope, wake::even(wake::bronze(), "Ink Pen", 1.1, 0.7, 0.9));
wake::velvet(ropes_c, beads, new_path(), wake::night(), #{ w: 3.0 });
ropes_c.add(beads, wake::even(wake::bronze(), "Ink Pen", 0.35, 0.5, 0.7));
ropes_c.add(letters_c);
wake::velvet(ropes_c, sallies, new_path(), wake::blood(), #{ w: 3.0 });
ropes_c.add(wool, wake::even("#3a0806", "Ink Pen", 0.5, 0.6, 0.85));

// ---- the Bell ----

let bell_c = new_canvas();
let piece = wake::shard(story::shard_of("bell"), HEADC + vec2(0, 116), 40.0, 0.0, story::piece_letter("bell"));
let head = shapes::closed(bell_points(HEADC, HEAD_R, 0.29));
// its robe, out of the tower's top
let robe = shapes::closed(shapes::loop_curve([HEADC + vec2(-50, 62), HEADC + vec2(0, 56), HEADC + vec2(50, 62), HEADC + vec2(84, 150), HEADC + vec2(126, 242), HEADC + vec2(-126, 242), HEADC + vec2(-84, 150)], 5));
wake::velvet(bell_c, robe, new_path().append(piece.hole).append(shapes::closed(bell_points(HEADC, HEAD_R + 4.0, 0.29))), "#08100f", #{ w: 6.0 });
let folds = new_path();
for f in [-0.7, -0.35, 0.0, 0.35, 0.7] {
	folds.append(new_polyline(shapes::curve([HEADC + vec2(f * 60.0, 72), HEADC + vec2(f * 90.0 + 4.0, 160), HEADC + vec2(f * 122.0, 238)], 5)));
}
folds.erase_inside(piece.hole, #{ fill_rule: "nonzero" });
bell_c.add(folds, wake::tapered(wake::teal(), "Ink Pen", 0.8, 0.25, 0.75));
let hem = new_polyline(shapes::curve([HEADC + vec2(-126, 236), HEADC + vec2(0, 244), HEADC + vec2(126, 236)], 8));
bell_c.add(hem, wake::even(wake::gold(), "Ink Pen", 1.4, 0.7, 0.9));
bell_c.add(new_polyline(shapes::curve([HEADC + vec2(-50, 64), HEADC + vec2(0, 74), HEADC + vec2(50, 64)], 6)), wake::even(wake::gold(), "Ink Pen", 1.2, 0.7, 0.9));
// eight arms in bell sleeves, jointed, up to the ropes
let sleeves = new_path();
let forearms = new_path();
let fists = new_path();
let cuffs = new_path();
let lit = new_path();
let knuckles = new_path();
for p in 0..8 {
	let i = out_of.call(p);
	let s = if p < 4 { -1.0 } else { 1.0 };
	let sh = HEADC + vec2(s * (52.0 + 10.0 * i), 70.0 + 37.0 * i);
	let hand = hand_at.call(p);
	let el = elbow_of(sh, hand);
	let d = (el - sh).normalized();
	let n = vec2(-d.y, d.x);
	sleeves.append(shapes::closed(shapes::tube([sh, el + d * 6.0], [18.0, 26.0])));
	let up = if n.y > 0.0 { n * -1.0 } else { n };
	lit.append(new_line(sh + up * 8.0 + d * 8.0, el + up * 12.0));
	cuffs.append(new_line(el + d * 6.0 + n * 13.0, el + d * 6.0 - n * 13.0));
	forearms.append(shapes::closed(shapes::tube([el, hand + vec2(0, 8)], [13.0, 9.0])));
	let fd = (hand - el).normalized();
	let fn_ = vec2(-fd.y, fd.x);
	if fn_.y > 0.0 { fn_ = fn_ * -1.0; }
	lit.append(new_line(el + fn_ * 5.0 + fd * 10.0, hand + fn_ * 4.0 - fd * 12.0));
	fists.append(wake::oval(hand + vec2(0, 2), 10.0, 1.25));
	for j in 0..3 { knuckles.append(new_polyline(shapes::curve([hand + vec2(-7.5, -3.0 + j * 4.6), hand + vec2(0, -1.5 + j * 4.6), hand + vec2(7.5, -3.0 + j * 4.6)], 3))); }
	knuckles.append(new_polyline(shapes::curve([hand + vec2(-s * 9.0, -6.0), hand + vec2(-s * 3.0, -10.0), hand + vec2(s * 3.0, -9.0)], 3)));
}
wake::velvet(bell_c, sleeves, new_path(), "#08100f", #{ w: 5.0 });
wake::velvet(bell_c, new_path().append(forearms).append(fists), new_path(), green, #{ w: 4.0 });
bell_c.add(cuffs, wake::even(wake::gold(), "Ink Pen", 1.3, 0.7, 0.9));
bell_c.add(lit, wake::tapered(wake::glow(), "Ink Pen", 0.8, 0.3, 0.85));
bell_c.add(fists, wake::even("#0c2a26", "Ink Pen", 0.6, 0.6, 0.85));
bell_c.add(knuckles, wake::even("#0c2a26", "Ink Pen", 0.5, 0.6, 0.85));
// its head, a bell, eyes in the dark of its mouth; its tongue the clapper, a piece of the moon
wake::halo(bell_c, HEADC, 50.0, 140.0, 4, wake::teal(), 1.0, #{ strength: 0.25 });
wake::velvet(bell_c, head, new_path(), green, #{ w: 5.0 });
let mouth = wake::oval(HEADC + vec2(0, HEAD_R * 0.6), HEAD_R * 0.96, 0.3);
wake::velvet(bell_c, mouth, eye_holes.call(6.0), wake::night(), #{ w: 3.0 });
let shade = shapes::closed(shapes::curve([HEADC + vec2(0.18, -0.9) * HEAD_R, HEADC + vec2(0.4, -0.5) * HEAD_R, HEADC + vec2(0.5, 0.0) * HEAD_R, HEADC + vec2(0.8, 0.48) * HEAD_R, HEADC + vec2(0.94, 0.56) * HEAD_R, HEADC + vec2(0.52, 0.0) * HEAD_R, HEADC + vec2(0.4, -0.86) * HEAD_R], 3));
bell_c.add(shade.hatch(3.0, #{ angle: [1.2] }), wake::even("#0a201c", "Ink Pen", 1.0, 0.6, 0.85));
bell_c.add(head, wake::even("#0c2a26", "Ink Pen", 0.7, 0.7, 0.9));
bell_c.add(new_polyline(shapes::curve([HEADC + vec2(-0.3, -0.92) * HEAD_R, HEADC + vec2(-0.48, -0.6) * HEAD_R, HEADC + vec2(-0.54, -0.1) * HEAD_R, HEADC + vec2(-0.7, 0.3) * HEAD_R, HEADC + vec2(-0.9, 0.52) * HEAD_R], 3)), wake::tapered(wake::glow(), "Ink Pen", 1.1, 0.3, 0.85));
let hb = new_path();
hb.append(new_polyline(shapes::curve([HEADC + vec2(-37, -46), HEADC + vec2(0, -43), HEADC + vec2(37, -46)], 4)));
hb.append(new_polyline(shapes::curve([HEADC + vec2(-58, 27), HEADC + vec2(0, 33), HEADC + vec2(58, 27)], 4)));
bell_c.add(hb, wake::even(wake::gold(), "Ink Pen", 0.9, 0.7, 0.9));
let crown = shapes::closed(shapes::tube(shapes::ellipse_points(HEADC + vec2(0, -HEAD_R * 1.08), HEAD_R * 0.16, HEAD_R * 0.12, 16) + [HEADC + vec2(HEAD_R * 0.16, -HEAD_R * 1.08)], rep(HEAD_R * 0.06, 17)));
wake::gold_leaf(bell_c, crown, #{ leaf: 0.0, edge: 0.6 });
for (at, j) in eyes_at {
	let e = art::eye(at, EYE_L, #{ openness: 0.55, gaze_angle: (YSOLT + vec2(0, -170) - at).angle(), gaze: 0.7, seed: 31 + j, messiness: 0.15 });
	bell_c.add(e.wash, wake::even(wake::song(), "Ink Pen", max(e.iris_radius * 0.14, 0.5), 0.8, 0.95));
	bell_c.add(e.rim, wake::even(wake::glow(), "Ink Pen", max(e.iris_radius * 0.05, 0.4), 0.7, 0.9));
	bell_c.add(e.lines, wake::even(wake::card_ink(), "Ink Pen", 0.7, 0.75, 0.95));
}
bell_c.add(new_line(HEADC + vec2(0, -10), HEADC + vec2(0, 92)), wake::even(wake::bronze(), "Ink Pen", 1.6, 0.75, 0.9));
// the toll still in the air about it
let toll = new_path();
for k in 0..4 { toll.append(new_polyline(shapes::arc_points(HEADC + vec2(0, -20), 120.0 + k * 40.0, -PI() / 2.0 - 0.36, -PI() / 2.0 + 0.36, 12))); }
for k in 0..2 { toll.append(new_polyline(shapes::arc_points(HEADC + vec2(0, -20), 112.0 + k * 26.0, PI() - 0.9, PI() - 0.5, 6))); toll.append(new_polyline(shapes::arc_points(HEADC + vec2(0, -20), 112.0 + k * 26.0, 0.5, 0.9, 6))); }
bell_c.add(toll, wake::tapered(wake::song(), "Ink Pen", 0.8, 0.2, 0.7));

// ---- the change, as she wrote it down ----

let card_c = new_canvas();
card_c.add(card_at.call(0.0), wake::even(wake::card_ink(), "Ink Pen", 0.6, 0.7, 0.9));
card_c.add(card_at.call(-6.0), wake::even(wake::card_ink(), "Ink Pen", 0.3, 0.6, 0.8));
let hunt = story::plain_hunt(8);
let roman = ["I", "II", "III", "IV", "V", "VI", "VII", "VIII"];
let cell = |row, col| CARD + vec2(-CARD_W / 2.0 + 74.0 + col * 31.0, -CARD_H / 2.0 + 30.0 + row * 31.0).rotated(-0.03);
let treble = [];
for (row, i) in hunt {
	card_c.add(write_at(roman[i], cell.call(i, -1.5), wake::card_hand(15.0)));
	for (n, j) in row {
		card_c.add(write_at(n.to_string(), cell.call(i, j), wake::card_hand(18.0)));
		if n == 1 { treble.push(cell.call(i, j)); }
	}
}
card_c.add(new_polyline(treble), wake::tapered(wake::blood(), "Ink Pen", 0.8, 0.6, 0.9));

// ---- Ysolt at the quay's end, the handbell at her feet; no shadow ----

let quay = wake::quay(246.0, 1500.0);
let her = wake::ysolt(YSOLT, K);
let hand_bell = new_canvas();
let HB = vec2(212, 1482);
let hb_pts = bell_points(HB, 18.0, 0.14).map(|q| HB + (q - HB).rotated(1.25));
let hb_body = shapes::closed(hb_pts);
wake::velvet(hand_bell, hb_body, new_path(), green, #{ w: 2.6 });
hand_bell.add(hb_body, wake::even(wake::gold(), "Ink Pen", 0.6, 0.7, 0.9));
let handle = shapes::closed(shapes::tube([HB + vec2(-17, -6), HB + vec2(-40, -14)], [6.0, 7.5]));
wake::gold_leaf(hand_bell, handle, #{ leaf: 0.0, edge: 0.6 });

// ---- her writing ----

let words = new_canvas();
words.add(wake::heading(story::night("bell"), story::name("bell"), vec2(80, 96)));
words.add(wake::notes(story::text("bell"), story::song("bell"), vec2(74, 248), 360, 24.0));
let folio = wake::folio(story::page_number("bell"), vec2(1128, 68));

let page = new_page(#{ name: "bell", size: vec2(W, H) });
let all = new_canvas();
all.add(sky).add(water).add(tower).add(bells_c).add(ropes_c).add(bell_c).add(piece.canvas).add(card_c).add(quay).add(her).add(hand_bell).add(words).add(folio);
page.add(all);
journal_entry.add(page);
