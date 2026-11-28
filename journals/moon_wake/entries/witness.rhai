// The third night: the Witness. A tree walks out of the sea on its roots
// and stands in the shallows, drowned and bare: its bark all eyelids,
// shut, and in its trunk one eye open, as big as a millstone, a piece of
// the moon for its pupil (LOOKDOWN's N). Its sap runs from the eye down
// a root in terraces like stairs into the water, toward a drowned church
// whose clock stopped at VIII (the Witness's hour, where the glass eye
// lies on the dark page's clock): on the terraces, four letters to a
// step, what it saw, Vigenere under the bells' word (COMPLINE, from the
// Bell; the song says the bells know the key). Wolves came down with it:
// two howl at the dead moon and their breath is Morse (HER HEART: the
// Veiled's maze), the third looks down into the water.

import "lib/shapes" as shapes;
import "lib/chance" as chance;
import "lib/story" as story;
import "lib/wake" as wake;

seed(812);

const W = 1200.0;
const H = 1600.0;
const HORIZON = 1150.0;
let YSOLT = vec2(150, 1502);
const K = 1.8;
let MOON = vec2(1062, 248);
const MOON_R = 88.0;
let EYE = vec2(662, 640);
const EYE_L = 236.0;
const EYE_OPEN = 0.46;

let secrets = chain("wake").run();
let stairs = secrets.text("stairs.cipher_text");
let breath = secrets.get("wolves.marks").value();

// ---- shapes ----

// Cumulative lengths along `pts`, and the point and direction `s` along.
fn walk(pts) {
	let acc = [0.0];
	for j in 1..pts.len() { acc.push(acc[j - 1] + (pts[j] - pts[j - 1]).length()); }
	acc
}
fn at_dist(pts, acc, s) {
	let j = 1;
	while j < pts.len() - 1 && acc[j] < s { j += 1; }
	let t = (s - acc[j - 1]) / max(acc[j] - acc[j - 1], 0.001);
	[pts[j - 1] + (pts[j] - pts[j - 1]) * t, (pts[j] - pts[j - 1]).normalized()]
}

// A branch and the twigs off it, `depth` deep: [points, widths] pairs.
// Twigs that would end in `keep_clear` ([x0, y0, x1, y1]) aren't grown.
fn grow(pts, widths, depth, sd, keep_clear) {
	let out = [[pts, widths]];
	if depth == 0 { return out; }
	for j in 1..pts.len() - 1 {
		let a = pts[j];
		let d = (pts[j + 1] - a).normalized();
		let side = if (j + depth + sd) % 2 == 0 { 1.0 } else { -1.0 };
		let dir = d.rotated(side * (0.45 + 0.45 * chance::of(sd, j, 1)));
		let len = (pts[j + 1] - a).length() * (0.8 + 0.6 * chance::of(sd, j, 2));
		let w = widths[j] * 0.52;
		let n = vec2(-dir.y, dir.x);
		let bend = chance::of(sd, j, 3) - 0.5;
		let p1 = a + dir * (len * 0.34) + n * (len * bend * 0.22);
		let p2 = a + dir * (len * 0.68) - n * (len * bend * 0.16) + vec2(0, -len * 0.08);
		let p3 = a + dir * len + n * (len * bend * 0.12) + vec2(0, -len * 0.2);
		if p3.x > keep_clear[0] && p3.x < keep_clear[2] && p3.y > keep_clear[1] && p3.y < keep_clear[3] { continue; }
		out += grow([a, p1, p2, p3], [w, w * 0.7, w * 0.42, max(w * 0.15, 1.4)], depth - 1, sd * 3 + j, keep_clear);
	}
	out
}

// A shut eyelid at `at`, L from corner to corner, tilted: the seam and
// its lashes, and the fold above. Gives [seam and fold, lashes].
fn lid(at, L, tilt) {
	let seam = [];
	let fold = [];
	for j in 0..=8 {
		let u = -0.5 + j / 8.0;
		let bow = 1.0 - 4.0 * u * u;
		seam.push(at + vec2(u * L, bow * L * 0.15).rotated(tilt));
		fold.push(at + vec2(u * L * 0.8, -L * 0.06 - bow * L * 0.1).rotated(tilt));
	}
	let lashes = new_path();
	for j in 1..6 {
		let u = -0.5 + j / 6.0;
		let bow = 1.0 - 4.0 * u * u;
		let base = vec2(u * L, bow * L * 0.15);
		lashes.append(new_line(at + base.rotated(tilt), at + (base + vec2(u * L * 0.25, L * 0.13)).rotated(tilt)));
	}
	[new_path().append(new_polyline(seam)).append(new_polyline(fold)), lashes]
}

// A wolf sitting and howling, facing (1 right, -1 left), h tall to the
// nose, its paws at `base`: the outline's points.
fn wolf_howling(base, h, facing) {
	let u = [[-0.64, -0.02], [-0.56, -0.1], [-0.47, -0.2], [-0.45, -0.34], [-0.38, -0.47], [-0.26, -0.56], [-0.14, -0.64], [-0.07, -0.76], [-0.03, -0.88], [-0.02, -0.97], [-0.07, -1.06], [0.03, -1.0], [0.09, -1.04], [0.17, -1.1], [0.26, -1.17], [0.33, -1.22], [0.31, -1.16], [0.22, -1.09], [0.28, -1.06], [0.18, -1.0], [0.12, -0.9], [0.14, -0.78], [0.18, -0.62], [0.2, -0.46], [0.2, -0.3], [0.21, -0.06], [0.27, -0.02], [0.27, 0.0], [0.12, 0.0], [0.12, -0.22], [0.06, -0.24], [0.03, -0.04], [0.0, 0.0], [-0.36, 0.0], [-0.5, 0.0]];
	u.map(|q| base + vec2(q[0] * facing, q[1]) * h)
}
// A wolf standing with its head down to the water: the outline's points.
fn wolf_looking_down(base, h, facing) {
	let u = [[-0.52, -0.64], [-0.2, -0.69], [0.1, -0.67], [0.2, -0.7], [0.27, -0.76], [0.3, -0.66], [0.4, -0.5], [0.5, -0.36], [0.57, -0.27], [0.64, -0.12], [0.69, -0.04], [0.62, -0.03], [0.52, -0.12], [0.42, -0.26], [0.33, -0.34], [0.27, -0.3], [0.29, 0.0], [0.21, 0.0], [0.18, -0.27], [0.0, -0.33], [-0.3, -0.35], [-0.35, -0.28], [-0.33, 0.0], [-0.42, 0.0], [-0.48, -0.3], [-0.55, -0.46], [-0.66, -0.3], [-0.63, -0.5], [-0.57, -0.6]];
	u.map(|q| base + vec2(q[0] * facing, q[1]) * h)
}

// ---- the tree ----

// the trunk: its axis and width up from the roots
let trunk_pts = [vec2(650, 1010), vec2(656, 820), vec2(662, 640), vec2(660, 470), vec2(650, 330)];
let trunk_w = [330.0, 290.0, 320.0, 230.0, 160.0];
let keep_clear = [850.0, 160.0, 1200.0, 1010.0];
let limbs = [];
limbs += grow([vec2(640, 350), vec2(580, 280), vec2(574, 210), vec2(522, 140), vec2(510, 70), vec2(470, 10)], [80.0, 62.0, 48.0, 34.0, 20.0, 8.0], 2, 3, keep_clear);
limbs += grow([vec2(660, 340), vec2(700, 262), vec2(680, 182), vec2(712, 104), vec2(702, 30), vec2(724, -30)], [90.0, 70.0, 54.0, 38.0, 22.0, 9.0], 2, 5, keep_clear);
limbs += grow([vec2(672, 356), vec2(744, 318), vec2(790, 244), vec2(848, 206), vec2(860, 128), vec2(904, 56)], [76.0, 58.0, 42.0, 30.0, 18.0, 7.0], 2, 7, keep_clear);
limbs += grow([vec2(636, 392), vec2(574, 372), vec2(536, 318), vec2(486, 296), vec2(472, 236)], [56.0, 42.0, 30.0, 18.0, 6.0], 1, 11, keep_clear);
// the roots it walks on: one a ramp down into the water, the rest legs
let stair_root = [vec2(612, 940), vec2(544, 1036), vec2(470, 1118), vec2(410, 1196), vec2(372, 1262)];
let roots = [
	[stair_root, [140.0, 104.0, 84.0, 66.0, 50.0]],
	[[vec2(702, 930), vec2(790, 872), vec2(862, 888), vec2(902, 1004), vec2(914, 1168)], [96.0, 66.0, 52.0, 40.0, 30.0]],
	[[vec2(724, 976), vec2(852, 1004), vec2(962, 1030), vec2(1012, 1092), vec2(1030, 1172)], [84.0, 58.0, 46.0, 36.0, 26.0]],
	[[vec2(684, 1000), vec2(742, 1080), vec2(770, 1172)], [64.0, 44.0, 30.0]],
	[[vec2(618, 996), vec2(586, 1084), vec2(566, 1172)], [60.0, 40.0, 28.0]],
];

// the eye's opening, and the terraces of sap down the ramp root
let eye_hole = |g| wake::oval(EYE, EYE_L * 0.54 + g, (EYE_L * EYE_OPEN * 0.5 + 10.0 + g) / (EYE_L * 0.54 + g));
let STEP_W = 118.0;
let STEP_H = 36.0;
let step_at = |i| vec2(600.0 - 24.0 * i, 872.0 + 36.0 * i);
let riser = |i, g| {
	let c = step_at.call(i);
	let pts = [c + vec2(-STEP_W / 2.0 - g, -STEP_H / 2.0 - g), c + vec2(STEP_W / 2.0 + g, -STEP_H / 2.0 - g)];
	for j in 0..=10 {
		let u = 1.0 - j / 10.0;
		let drip = if j % 3 == 1 { 6.0 } else { 0.0 };
		pts.push(c + vec2(-STEP_W / 2.0 - g + (STEP_W + 2.0 * g) * u, STEP_H / 2.0 + g + drip * (1.0 - (2.0 * u - 1.0).abs() * 0.3)));
	}
	shapes::closed(pts)
};
let risers_at = |g| { let p = new_path(); for i in 0..11 { p.append(riser.call(i, g)); } p };
let bare_at = |g| new_path().append(eye_hole.call(g)).append(risers_at.call(g));

// ---- the night ----

let sky = new_canvas();
wake::wash_bare(sky, wake::rect(-30, -30, W + 30, HORIZON + 16), new_path(), bare_at, wake::indigo(), #{ w: 42.0 });
wake::wash_bare(sky, wake::rect(-30, -30, W + 30, 620), new_path(), bare_at, wake::night(), #{ w: 42.0, gap: 24.0, lo: 0.45, hi: 0.75 });
let stars = new_path();
for k in 0..110 {
	let p = vec2(W * chance::of(4, k, 1), 20 + 1100 * chance::of(4, k, 2) * chance::of(4, k, 5));
	if p.x < 430 && p.y > 200 { continue; }
	if (p - MOON).length() < MOON_R * 1.5 { continue; }
	if p.x > 470 && p.x < 860 && p.y > 300 { continue; }
	if p.x > 860 && p.x < 1090 && p.y > 430 && p.y < 990 { continue; }
	stars.append(new_circle(p, if chance::of(4, k, 3) > 0.9 { 1.8 } else { 1.0 }));
}
sky.add(stars, wake::even(wake::cold(), "Ink Pen", 1.6, 0.6, 0.9));
let moon = wake::dead_moon(sky, MOON, MOON_R, #{ wound_angle: 2.5 });

let water = new_canvas();
wake::wash_bare(water, wake::rect(-30, HORIZON + 2, W + 30, H + 30), new_path(), bare_at, wake::sea(), #{ w: 32.0 });
wake::wash(water, wake::rect(-30, 1380, W + 30, H + 30), new_path(), wake::night(), #{ w: 32.0, gap: 24.0, lo: 0.35, hi: 0.6 });

// ---- the church drowned under the stairs, its clock stopped at VIII ----

let church = new_canvas();
let tower = shapes::closed([vec2(398, 1500), vec2(398, 1334), vec2(430, 1262), vec2(462, 1334), vec2(462, 1500)]);
let nave = shapes::closed([vec2(462, 1500), vec2(462, 1396), vec2(590, 1352), vec2(718, 1396), vec2(718, 1500)]);
wake::velvet(church, new_path().append(tower).append(nave), new_path(), "#0b2a30", #{ w: 5.0, gap: 3.0 });
church.add(new_path().append(tower).append(nave), wake::even(wake::glow(), "Ink Pen", 0.6, 0.4, 0.7));
let windows = new_path();
for x in [500.0, 560.0, 620.0, 680.0] {
	windows.append(shapes::closed(shapes::lancet_points(vec2(x, 1470), 22.0, if (x - 590.0).abs() < 40.0 { 32.0 } else { 26.0 }, 0.9)));
}
for w in [vec2(530, 1450), vec2(650, 1450)] { wake::halo(church, w, 8.0, 34.0, 3, wake::song(), 1.4, #{ strength: 0.3 }); }
church.add(windows, wake::even(wake::song(), "Ink Pen", 0.6, 0.5, 0.8));
let CLOCK = vec2(430, 1366);
church.add(wake::disc(CLOCK, 17.0), wake::even(wake::bronze(), "Ink Pen", 0.8, 0.6, 0.85));
let hours = new_path();
for h in 1..=12 {
	let a = -PI() / 2.0 + h * PI() / 6.0;
	hours.append(new_line(CLOCK + shapes::polar(a) * 13.0, CLOCK + shapes::polar(a) * 16.0));
}
church.add(hours, wake::even(wake::bronze(), "Ink Pen", 0.5, 0.6, 0.85));
let hands = new_path();
hands.append(new_line(CLOCK, CLOCK + shapes::polar(-PI() / 2.0 + 8.0 * PI() / 6.0) * 9.0));
hands.append(new_line(CLOCK, CLOCK + shapes::polar(-PI() / 2.0) * 13.0));
church.add(hands, wake::even(wake::gold(), "Ink Pen", 1.0, 0.7, 0.9));

// ---- the tree, its bark all shut eyelids ----

let tree = new_canvas();
let wood = new_path();
wood.append(shapes::closed(shapes::tube(trunk_pts, trunk_w)));
for l in limbs { wood.append(shapes::closed(shapes::tube(l[0], l[1]))); }
for r in roots { wood.append(shapes::closed(shapes::tube(r[0], r[1]))); }
wake::velvet(tree, wood, new_path().append(eye_hole.call(4.0)).append(risers_at.call(4.0)), "#090d12", #{ w: 8.0 });
// moonlight on the right of every limb
let lit = new_path();
let toward = vec2(0.6, -0.8);
for l in limbs + roots + [[trunk_pts, trunk_w]] {
	let t = shapes::tube(l[0], l[1].map(|w| w * 0.9));
	let n = t.len() / 2;
	let a = t.extract(0, n);
	let b = t.extract(n, t.len() - n);
	let sa = 0.0;
	let sb = 0.0;
	for q in a { sa += q.dot(toward); }
	for q in b { sb += q.dot(toward); }
	lit.append(new_polyline(if sa / a.len() > sb / b.len() { a } else { b }));
}
lit.erase_inside(bare_at.call(6.0), #{ fill_rule: "nonzero" });
tree.add(lit, wake::tapered(wake::glow(), "Ink Pen", 1.1, 0.3, 0.85));
// the eyelids
let lids = new_path();
let lashes = new_path();
let placed = [];
for k in 0..260 {
	let p = vec2(480 + 360 * chance::of(21, k, 1), 350 + 650 * chance::of(21, k, 2));
	// inside the trunk, clear of the eye, the sap and each other
	let y = p.y;
	let j = 1;
	while j < trunk_pts.len() - 1 && trunk_pts[j].y > y { j += 1; }
	let t = (trunk_pts[j - 1].y - y) / (trunk_pts[j - 1].y - trunk_pts[j].y);
	let ax = trunk_pts[j - 1].x + (trunk_pts[j].x - trunk_pts[j - 1].x) * t;
	let hw = (trunk_w[j - 1] + (trunk_w[j] - trunk_w[j - 1]) * t) * 0.4;
	if (p.x - ax).abs() > hw { continue; }
	let e = vec2((p.x - EYE.x) / (EYE_L * 0.66), (p.y - EYE.y) / (EYE_L * 0.42));
	if e.length() < 1.0 { continue; }
	if p.y > 700 && (p.x - 640).abs() < 26 { continue; }
	let L = 14.0 + 22.0 * chance::of(21, k, 3);
	let ok = true;
	for q in placed { if (q[0] - p).length() < (q[1] + L) * 0.62 { ok = false; break; } }
	if !ok { continue; }
	if p.y > 840 && new_circle(p, L * 0.7).erase_inside(risers_at.call(10.0), #{ fill_rule: "nonzero" }).is_empty { continue; }
	placed.push([p, L]);
	let parts = lid(p, L, 0.3 * (chance::of(21, k, 4) - 0.5));
	lids.append(parts[0]);
	lashes.append(parts[1]);
}
for l in limbs {
	let pts = shapes::curve(l[0], 4);
	let acc = walk(pts);
	let n = (acc[acc.len() - 1] / 46.0).to_int();
	for i in 0..n {
		let f = (i + 0.5) / max(n, 1);
		let q = at_dist(pts, acc, acc[acc.len() - 1] * f);
		let w = l[1][0] + (l[1][l[1].len() - 1] - l[1][0]) * f;
		if w < 14.0 { continue; }
		let parts = lid(q[0], w * 0.5, q[1].angle() + PI() / 2.0 * 0.0);
		lids.append(parts[0]);
		lashes.append(parts[1]);
	}
}
for r in roots {
	let pts = shapes::curve(r[0], 4);
	let acc = walk(pts);
	let n = (acc[acc.len() - 1] / 50.0).to_int();
	for i in 1..n {
		let q = at_dist(pts, acc, acc[acc.len() - 1] * i / n);
		if q[0].y > HORIZON - 10 { continue; }
		let L = 16.0 + 10.0 * chance::of(23, i, 1);
		let parts = lid(q[0], L, q[1].angle());
		lids.append(parts[0]);
		lashes.append(parts[1]);
	}
}
lids.erase_inside(bare_at.call(8.0), #{ fill_rule: "nonzero" });
lashes.erase_inside(bare_at.call(8.0), #{ fill_rule: "nonzero" });
tree.add(lids, wake::even(wake::glow(), "Ink Pen", 0.55, 0.5, 0.85));
tree.add(lashes, wake::even(wake::teal(), "Ink Pen", 0.4, 0.5, 0.8));
// drowned weed hanging from the limbs
let weed = new_path();
for (l, i) in limbs {
	if l[1][0] < 20.0 { continue; }
	let q = l[0][1];
	let len = 50.0 + 90.0 * chance::of(29, i, 1);
	let sway = 10.0 * (chance::of(29, i, 2) - 0.5);
	weed.append(new_polyline(shapes::curve([q, q + vec2(sway, len * 0.4), q + vec2(-sway, len * 0.75), q + vec2(sway * 0.5, len)], 5)));
	weed.append(new_polyline(shapes::curve([q + vec2(6, 0), q + vec2(6 - sway, len * 0.3), q + vec2(8 + sway, len * 0.55)], 5)));
}
weed.erase_inside(bare_at.call(8.0), #{ fill_rule: "nonzero" });
tree.add(weed, wake::tapered(wake::bone(), "Ink Pen", 0.7, 0.3, 0.75));

// ---- the eye, open; its pupil a piece of the moon ----

let eye_c = new_canvas();
let e = art::eye(EYE, EYE_L, #{ openness: EYE_OPEN, gaze: 0.0, seed: 77, messiness: 0.2 });
eye_c.add(e.wash, wake::even(wake::teal(), "Ink Pen", max(e.iris_radius * 0.12, 0.6), 0.8, 0.95));
eye_c.add(e.rim, wake::even(wake::glow(), "Ink Pen", max(e.iris_radius * 0.04, 0.5), 0.7, 0.9));
eye_c.add(e.lines, wake::even(wake::card_ink(), "Ink Pen", 1.0, 0.75, 0.95));
let piece = wake::shard(story::shard_of("witness"), EYE, e.iris_radius * 1.2, 0.2, story::piece_letter("witness"));
// its lids, heavy, and its lashes
let big = new_path();
let up_fold = [];
let low_fold = [];
for j in 0..=16 {
	let u = -0.5 + j / 16.0;
	let bow = 1.0 - 4.0 * u * u;
	up_fold.push(EYE + vec2(u * EYE_L * 1.08, -EYE_L * EYE_OPEN * 0.5 * bow - 26.0 * bow - 6.0));
	low_fold.push(EYE + vec2(u * EYE_L * 1.02, EYE_L * EYE_OPEN * 0.5 * bow + 16.0 * bow + 4.0));
}
big.append(new_polyline(up_fold)).append(new_polyline(low_fold));
eye_c.add(big, wake::tapered(wake::glow(), "Ink Pen", 1.2, 0.4, 0.9));
let big_lashes = new_path();
for j in 1..14 {
	let u = -0.5 + j / 14.0;
	let bow = 1.0 - 4.0 * u * u;
	let base = EYE + vec2(u * EYE_L * 0.96, -EYE_L * EYE_OPEN * 0.5 * bow - 8.0 * bow);
	let dir = vec2(u * 1.3, -1.0).normalized();
	big_lashes.append(new_polyline(shapes::curve([base, base + dir * 16.0, base + dir * 30.0 + vec2(u * 18.0, 4.0)], 3)));
}
eye_c.add(big_lashes, wake::tapered(wake::card_ink(), "Ink Pen", 1.0, 0.5, 0.9));
// its sap, out of the eye's corner and down to the stairs
let sap = [EYE + vec2(-34, EYE_L * EYE_OPEN * 0.5 + 6.0), EYE + vec2(-40, 110), vec2(620, 790), vec2(608, 842)];
eye_c.add(new_polyline(shapes::curve(sap, 8)), wake::tapered(wake::gold(), "Ink Pen", 2.2, 0.5, 0.95));
eye_c.add(new_polyline(shapes::curve([sap[1] + vec2(6, 6), sap[1] + vec2(10, 40), sap[1] + vec2(9, 66)], 5)), wake::tapered(wake::gold(), "Ink Pen", 1.2, 0.3, 0.85));

// ---- the stairs: what it saw, four letters to a step ----

let steps_c = new_canvas();
for i in 0..11 {
	let c = step_at.call(i);
	let drowned = c.y > HORIZON;
	let face = riser.call(i, 0.0);
	let tread = wake::oval(c + vec2(0, -STEP_H / 2.0 - 2.0), STEP_W * 0.5, 0.1);
	wake::gold_leaf(steps_c, face, #{ leaf: if drowned { 0.0 } else { 2.2 }, edge: 0.8, dim: drowned });
	steps_c.add(tread, wake::even(if drowned { wake::teal() } else { wake::song() }, "Ink Pen", 0.6, 0.5, 0.85));
	for j in 0..4 {
		let n = i * 4 + j;
		if n >= stairs.len() { break; }
		steps_c.add(write_at(stairs.sub_string(n, 1), c + vec2(-39.0 + 26.0 * j, 1.0), #{ style: wake::even(wake::card_ink(), "Ink Pen", 1.25, 0.85, 0.95), type: new_type_style(glyphset("plain"), 24.0) }));
	}
	if drowned {
		let ripple = new_path();
		for y in [c.y - 6.0, c.y + 9.0] { ripple.append(new_line(vec2(c.x - STEP_W * 0.6, y), vec2(c.x + STEP_W * 0.6, y + 1.0))); }
		steps_c.add(ripple, wake::tapered(wake::glow(), "Ink Pen", 0.6, 0.2, 0.6));
	}
}

// ---- the wolves: two howl at the dead moon, breathing; one looks down ----

let wolves_c = new_canvas();
let A = vec2(848, 866);
let B = vec2(966, 1006);
let C = vec2(1092, 1150);
let hA = 112.0;
let hB = 124.0;
let hC = 100.0;
let pale = [shapes::closed(wolf_howling(A, hA, 1.0)), shapes::closed(wolf_howling(B, hB, 1.0)), shapes::closed(wolf_looking_down(C, hC, 1.0))];
wake::halo(wolves_c, A + vec2(-4, -46), 20.0, 70.0, 3, wake::cold(), 1.2, #{ strength: 0.18 });
wake::halo(wolves_c, B + vec2(-4, -52), 20.0, 76.0, 3, wake::cold(), 1.2, #{ strength: 0.18 });
for w in pale { wake::velvet(wolves_c, w, new_path(), wake::bone(), #{ w: 4.0 }); }
let fur = new_path();
let eyes = new_path();
for pair in [[A, hA], [B, hB]] {
	let at = pair[0];
	let h = pair[1];
	fur.append(new_polyline(shapes::curve([at + vec2(-0.06, -0.04) * h, at + vec2(-0.16, -0.3) * h, at + vec2(-0.36, -0.32) * h], 5)));
	fur.append(new_polyline(shapes::curve([at + vec2(-0.38, -0.47) * h, at + vec2(-0.14, -0.64) * h, at + vec2(-0.03, -0.88) * h, at + vec2(0.0, -0.97) * h], 5)));
	eyes.append(wake::disc(at + vec2(0.14, -1.07) * h, 1.8));
}
fur.append(new_polyline(shapes::curve([C + vec2(-0.5, -0.64) * hC, C + vec2(0.1, -0.67) * hC, C + vec2(0.27, -0.76) * hC, C + vec2(0.5, -0.36) * hC], 5)));
eyes.append(wake::disc(C + vec2(0.56, -0.2) * hC, 1.6));
wolves_c.add(fur, wake::tapered(wake::glow(), "Ink Pen", 0.9, 0.3, 0.85));
// fur at their edges, rough on the back, the ruff and the tail
let tufts = new_path();
for pts in [wolf_howling(A, hA, 1.0), wolf_howling(B, hB, 1.0), wolf_looking_down(C, hC, 1.0)] {
	let c0 = vec2(0, 0);
	for q in pts { c0 += q; }
	c0 = c0 / pts.len();
	for j in 0..pts.len() {
		let a = pts[j];
		let b = pts[(j + 1) % pts.len()];
		let d = b - a;
		if d.length() < 3.0 { continue; }
		let n = vec2(-d.y, d.x).normalized();
		if n.dot((a + b) / 2.0 - c0) < 0.0 { n = n * -1.0; }
		let k = (d.length() / 7.0).to_int();
		for i in 0..k {
			let q = a + d * ((i + 0.5) / k);
			let l = 4.0 + 5.0 * chance::of(37, j * 7 + i, 1);
			tufts.append(new_line(q - n * 2.0, q + n * l + d.normalized() * (l * 0.5)));
		}
	}
}
wolves_c.add(tufts, wake::tapered(wake::bone(), "Ink Pen", 0.6, 0.3, 0.8));
wolves_c.add(eyes, wake::even(wake::song(), "Ink Pen", 1.0, 0.8, 0.95));
// the third's face in the water, and the rings where it looks
let mirrored = wolf_looking_down(C, hC, 1.0).map(|q| vec2(q.x, 2.0 * C.y - q.y + 4.0));
let reflection = shapes::closed(mirrored);
wolves_c.add(reflection.hatch(3.5, #{ angle: [0.02], roughness: 1.2 }), wake::tapered(wake::bone(), "Ink Pen", 0.8, 0.2, 0.6));
let rings = new_path();
for k in 0..3 { rings.append(wake::oval(C + vec2(0.66, 0.0) * hC + vec2(0, 2), 8.0 + k * 9.0, 0.28)); }
wolves_c.add(rings, wake::tapered(wake::glow(), "Ink Pen", 0.6, 0.3, 0.7));

// their breath, rising to the moon: a short puff a dot, a long one a dash
let words = [[]];
let zeros = 0;
for m in breath {
	if m == 0 { zeros += 1; if zeros == 2 { words.push([]); } else { words[words.len() - 1].push(0); } continue; }
	zeros = 0;
	words[words.len() - 1].push(m);
}
let streams = [
	[A + vec2(0.37, -1.3) * hA, vec2(900, 640), vec2(930, 560), vec2(948, 470)],
	[B + vec2(0.37, -1.3) * hB, vec2(1004, 740), vec2(1030, 620), vec2(1040, 500), vec2(1046, 440)],
];
let puffs = new_path();
let DOT = 10.0;
let DASH = 28.0;
let GAP = 10.0;
let LETTER = 38.0;
for (word, wi) in words {
	if wi > 1 { break; }
	let pts = shapes::curve(streams[wi], 10);
	let acc = walk(pts);
	wake::haze(wolves_c, pts, 30.0, wake::cold(), 0.1);
	let s = 0.0;
	for m in word {
		if m == 0 { s += LETTER - GAP; continue; }
		let len = if m == 1 { DOT } else { DASH };
		let mid = at_dist(pts, acc, s + len / 2.0);
		if m == 1 {
			puffs.append(wake::disc(mid[0], DOT * 0.5));
		} else {
			puffs.append(wake::oval(mid[0], DASH * 0.5, 0.2).rotate_around(mid[0], mid[1].angle()));
		}
		s += len + GAP;
	}
}
wolves_c.add(puffs.hatch(1.4, #{ angle: [0.5] }), wake::even(wake::song(), "Ink Pen", 1.1, 0.85, 0.95));
wolves_c.add(puffs, wake::even(wake::glow(), "Ink Pen", 0.5, 0.6, 0.85));

// ---- the water about its roots ----

let shallows = new_canvas();
let ripples = new_path();
for k in 0..220 {
	let y = HORIZON + 6 + (H - HORIZON) * chance::of(6, k, 1);
	let depth = (y - HORIZON) / (H - HORIZON);
	let x = -20 + (W + 40) * chance::of(6, k, 2);
	let len = 8 + 50 * depth * chance::of(6, k, 3);
	ripples.append(new_line(vec2(x - len, y), vec2(x + len, y + 1)));
}
for r in roots { let q = r[0][r[0].len() - 1]; for k in 0..3 { ripples.append(wake::oval(vec2(q.x, HORIZON + 6), r[1][r[1].len() - 1] * 0.8 + k * 14.0, 0.2)); } }
ripples.erase_inside(bare_at.call(4.0), #{ fill_rule: "nonzero" });
shallows.add(ripples, wake::tapered(wake::glow(), "Ink Pen", 1.4, 0.2, 0.8));

// ---- Ysolt at the quay's end, the glass eye at her feet, warm ----

let quay = wake::quay(246.0, 1500.0);
let her = wake::ysolt(YSOLT, K);
let glass = new_canvas();
let GE = vec2(216, 1484);
wake::halo(glass, GE, 8.0, 34.0, 3, wake::gold(), 1.0, #{ strength: 0.35 });
wake::velvet(glass, wake::disc(GE, 11.0), new_path(), wake::bone(), #{ w: 2.4 });
glass.add(wake::disc(GE + vec2(3, -1), 5.0).hatch(1.2, #{ angle: [0.6] }), wake::even(wake::bronze(), "Ink Pen", 1.4, 0.8, 0.95));
glass.add(wake::disc(GE + vec2(3.5, -1), 1.8), wake::even(wake::card_ink(), "Ink Pen", 1.4, 0.8, 0.95));
glass.add(wake::disc(GE, 11.0), wake::even(wake::gold(), "Ink Pen", 0.5, 0.7, 0.9));

// ---- her writing ----

let words_c = new_canvas();
words_c.add(wake::heading(story::night("witness"), story::name("witness"), vec2(80, 96)));
words_c.add(wake::notes(story::text("witness"), story::song("witness"), vec2(74, 248), 330, 24.0));
let folio = wake::folio(story::page_number("witness"), vec2(1128, 68));

let page = new_page(#{ name: "witness", size: vec2(W, H) });
let all = new_canvas();
all.add(sky).add(water).add(church).add(shallows).add(tree).add(eye_c).add(piece.canvas).add(steps_c).add(wolves_c).add(quay).add(her).add(glass).add(words_c).add(folio);
page.add(all);
journal_entry.add(page);
