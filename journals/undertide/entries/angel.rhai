// IX, the Angel: black-winged and red-eyed, crowned with thorns, hanging
// in the clouds; a censer swinging from one hand and from the other her
// message, unrolled, shifted. Behind her head her halo is a wheel of two
// rings of letters, the inner turned against the outer: find each of the
// scroll's letters on the inner ring and read the outer one beside it.

import "lib/inks" as inks;
import "lib/chance" as chance;
import "lib/shapes" as shapes;
import "lib/leaves" as leaves;
import "lib/engraving" as engraving;
import "lib/undertide" as ut;
import "lib/story" as story;

const INK = ut::ink();
const INDIGO = ut::indigo();
const TEAL = ut::teal();
const SEA = ut::sea();
const BLOOD = ut::blood();
seed(909);

let secrets = chain("undertide").run();
let cipher = secrets.text("angel.cipher_text");
// her message in its words, as the plain text has them
let words = [];
let at = 0;
for w in story::angel_text().split(" ") { words.push(cipher.sub_string(at, w.len())); at += w.len(); }

let leaf = ut::leaf("angel", 99);
ut::card(leaf, "IX", "THE ANGEL");
let B = ut::card_box();
let OUT = ut::outside();
let NZ = #{ fill_rule: "nonzero" };

fn limb(pts, widths) { shapes::shape(shapes::tube(pts, widths)) }
fn rect(x0, y0, x1, y1) { shapes::closed([vec2(x0, y0), vec2(x1, y0), vec2(x1, y1), vec2(x0, y1)]) }
fn circle_pts(c, r, n) { shapes::ellipse_points(c, r, r, n) }
// A pale line just inside an outline's points a..a+n.
fn rim(pts, a, n) {
	let c = vec2(0, 0);
	for p in pts { c = c + p; }
	c = c * (1.0 / pts.len());
	let inn = shapes::offset(pts, 3.0);
	let out = shapes::offset(pts, -3.0);
	let pick = if (inn[a] - c).length() < (out[a] - c).length() { inn } else { out };
	shapes::sliver(pick.extract(a, n), 2.4)
}

// ---- the halo: a wheel of two rings ----

let HALO = vec2(640, 420);
let RH = 262.0;
let halo = shapes::shape(circle_pts(HALO, RH, 120));
let ring_lines = new_path();
for r in [RH - 12.0, 214.0, 204.0, 152.0] { ring_lines.append(new_polyline(circle_pts(HALO, r, 120), #{ closed: true })); }
let ABC = "ABCDEFGHIJKLMNOPQRSTUVWXYZ";
let SHIFT = story::angel_shift();
// ---- her wings ----

// A feather's middle: from `base` along `way`, `len` long, curving `sway`.
fn feather_mid(base, way, len, sway, sd) {
	let across = vec2(-way.y, way.x);
	shapes::steps(10, |j| { let t = j / 10.0; base + way * (len * t) + across * (sway * len * ((t * 2.6 + sd * 0.7).sin() * t)) })
}
// A feather: broad, its tip tapering.
fn feather(base, way, len, w, sway, sd) {
	let mid = feather_mid(base, way, len, sway, sd);
	let ws = shapes::steps(10, |j| { let t = j / 10.0; w * (0.5 + 0.5 * (PI() * (t ** 0.55)).sin()) * (1.0 - t ** 4.0) + 1.2 });
	shapes::shape(shapes::tube(mid, ws))
}
let wings = new_path();
let quills = new_path();
for side in [-1.0, 1.0] {
	let s = if side < 0.0 { 1.0 } else { 0.8 };
	let root = vec2(640 + side * 76, 566);
	let arm = shapes::curve([root, root + vec2(side * 96, -96) * s, root + vec2(side * 216, -206) * s, root + vec2(side * 326, -316) * s, root + vec2(side * 416, -396) * s], 8);
	let arm_path = new_polyline(arm);
	wings.append(limb(arm, shapes::steps(arm.len() - 1, |j| 70.0 * s * (1.0 - 0.6 * j / (arm.len() - 1.0)))));
	let rows = [[26, 1.0, 58.0], [18, 0.5, 50.0], [12, 0.26, 44.0]];
	for (rw, ri) in rows {
		let n = rw[0];
		let marks = arm_path.points_along(n);
		for (m, k) in marks {
			let t = 0.04 + 0.96 * k / (n - 1.0);
			let ang = if t < 0.55 { 1.75 + (2.14 - 1.75) * (t - 0.04) / 0.51 } else { 2.14 + (3.67 - 2.14) * (t - 0.55) / 0.45 };
			let a = if side < 0.0 { ang } else { PI() - ang };
			let len = (if t < 0.55 { 300.0 + 60.0 * t / 0.55 } else { 360.0 - 30.0 * (t - 0.55) / 0.45 }) * rw[1] * s * (0.92 + 0.16 * chance::of(91, ri * 100 + k, 1));
			let way = shapes::polar(a);
			let sd = ri * 100 + k + (if side < 0.0 { 0 } else { 50 });
			let sway = 0.05 * side;
			wings.append(feather(m.position, way, len, rw[2] * s, sway, sd));
			let mid = feather_mid(m.position, way, len, sway, sd);
			quills.append(shapes::sliver(mid.extract(2, 6), 1.6));
			quills.append(shapes::sliver(shapes::offset(mid, rw[2] * s * 0.32).extract(2, 6), 1.4));
		}
	}
}

// ---- the angel ----

let HEAD = vec2(640, 432);
let head_pts = shapes::loop_curve([HEAD + vec2(0, -42), HEAD + vec2(26, -30), HEAD + vec2(30, 4), HEAD + vec2(16, 34), HEAD + vec2(0, 42), HEAD + vec2(-16, 34), HEAD + vec2(-30, 4), HEAD + vec2(-26, -30)], 5);
let head = shapes::shape(head_pts);
let eyes = new_path();
for sd in [-1.0, 1.0] { eyes.append(shapes::shape(shapes::loop_curve([HEAD + vec2(sd * 5, -2), HEAD + vec2(sd * 12, -6), HEAD + vec2(sd * 20, -2), HEAD + vec2(sd * 12, 1)], 4))); }
let thorns = new_path();
for k in 0..9 {
	let a = -PI() / 2.0 + (k - 4.0) * 0.3;
	let base = HEAD + vec2(a.cos() * 26.0, a.sin() * 34.0);
	thorns.append(shapes::closed([base + shapes::polar(a + PI() / 2.0) * 5.0, base + shapes::polar(a) * (20.0 + 12.0 * chance::of(92, k, 1)), base - shapes::polar(a + PI() / 2.0) * 5.0]));
}
let body_pts = shapes::loop_curve([vec2(620, 470), vec2(662, 470), vec2(672, 520), vec2(740, 552), vec2(752, 620), vec2(720, 760), vec2(702, 900), vec2(690, 1084), vec2(590, 1084), vec2(578, 900), vec2(560, 760), vec2(530, 620), vec2(544, 552), vec2(610, 520)], 6);
let body = shapes::shape(body_pts);
let legs = new_path();
legs.append(limb([vec2(616, 1060), vec2(606, 1150), vec2(600, 1236)], [42.0, 30.0, 18.0]));
legs.append(limb([vec2(668, 1060), vec2(676, 1140), vec2(670, 1214)], [40.0, 28.0, 17.0]));
let feet = new_path();
feet.append(limb([vec2(600, 1230), vec2(592, 1266), vec2(586, 1292)], [18.0, 12.0, 5.0]));
feet.append(limb([vec2(670, 1208), vec2(668, 1246), vec2(664, 1270)], [17.0, 11.0, 5.0]));
// arms: one down to the scroll, one out to the censer
let arm_l = [vec2(552, 578), vec2(488, 676), vec2(474, 768)];
let arm_r = [vec2(732, 578), vec2(800, 660), vec2(808, 744)];
let arms = limb(arm_l, [40.0, 30.0, 24.0]).append(limb(arm_r, [40.0, 30.0, 24.0]));
let hands = new_path();
hands.append(shapes::shape(shapes::loop_curve([vec2(462, 764), vec2(486, 762), vec2(492, 790), vec2(470, 800), vec2(456, 786)], 4)));
hands.append(shapes::shape(shapes::loop_curve([vec2(796, 740), vec2(820, 740), vec2(824, 766), vec2(806, 776), vec2(792, 762)], 4)));
// the toga, over her left shoulder and across, falling to her feet
let toga_pts = shapes::loop_curve([vec2(690, 540), vec2(748, 556), vec2(756, 626), vec2(740, 760), vec2(752, 900), vec2(776, 1040), vec2(770, 1100), vec2(700, 1086), vec2(620, 1104), vec2(520, 1090), vec2(486, 1060), vec2(520, 960), vec2(546, 820), vec2(600, 690)], 6);
let toga = shapes::shape(toga_pts);
let toga_folds = new_path();
for (q, k) in [[706.0, 580.0, 560.0, 830.0], [730.0, 640.0, 580.0, 900.0], [720.0, 760.0, 610.0, 1090.0], [740.0, 880.0, 700.0, 1080.0], [560.0, 880.0, 520.0, 1080.0], [650.0, 860.0, 660.0, 1096.0]] {
	toga_folds.append(new_polyline(shapes::curve([vec2(q[0], q[1]), vec2((q[0] + q[2]) / 2.0 - 16.0, (q[1] + q[3]) / 2.0 + 10.0), vec2(q[2], q[3])], 8)));
}

// ---- the scroll and the censer ----

let SC0 = vec2(318, 790);
let SC1 = vec2(578, 776);
let roller = limb([SC0, SC1], [18.0, 18.0]).append(shapes::shape(circle_pts(SC0, 13.0, 14))).append(shapes::shape(circle_pts(SC1, 13.0, 14)));
let paper = shapes::shape(shapes::loop_curve([SC0 + vec2(12, 8), SC1 + vec2(-12, 8), SC1 + vec2(-4, 150), SC1 + vec2(-14, 330), SC0 + vec2(14, 340), SC0 + vec2(4, 160)], 6));
let curl = limb([SC0 + vec2(10, 340), SC1 + vec2(-14, 330)], [26.0, 26.0]);
let curl_lip = shapes::sliver([SC0 + vec2(12, 332), SC1 + vec2(-16, 322)], 2.4);
let lines = [[words[0], words[1], words[2]], [words[3], words[4], words[5]], [words[6], words[7]], [words[8], words[9]]];
let message = new_canvas();
for (row, k) in lines {
	let text = "";
	for (w, j) in row { text += if j == 0 { w } else { " " + w }; }
	let y = 868.0 + 62.0 * k;
	let x = (SC0.x + SC1.x) / 2.0 + 2.0;
	message.add(ut::spaced(text, vec2(x, y - 4.0 * k), leaves::figures_hand(28.0, INK), 4.0));
}
let CEN = vec2(846, 1012);
let chain_line = shapes::sliver([vec2(810, 772), CEN + vec2(-8, -66)], 2.6).append(shapes::sliver([vec2(812, 772), CEN + vec2(20, -60)], 2.4));
let censer = shapes::shape(shapes::loop_curve([CEN + vec2(0, -70), CEN + vec2(26, -50), CEN + vec2(38, -10), CEN + vec2(36, 22), CEN + vec2(20, 44), CEN + vec2(14, 62), CEN + vec2(-14, 62), CEN + vec2(-20, 44), CEN + vec2(-36, 22), CEN + vec2(-38, -10), CEN + vec2(-26, -50)], 4));
let piercings = new_path();
for (q, k) in [[-14.0, -30.0], [0.0, -38.0], [14.0, -30.0], [-22.0, -8.0], [-7.0, -12.0], [8.0, -12.0], [22.0, -8.0]] { piercings.append(shapes::shape(shapes::ellipse_points(CEN + vec2(q[0], q[1]), 3.6, 5.6, 10))); }
let censer_bands = new_polyline([CEN + vec2(-38, 6), CEN + vec2(38, 6)]).append(new_polyline([CEN + vec2(-30, 34), CEN + vec2(30, 34)]));
// its smoke, curling up beside her
let smoke = new_path();
for j in 0..7 {
	let len = 340.0 + 200.0 * chance::of(93, j, 1);
	let ph = 6.0 * chance::of(93, j, 2);
	let x0 = CEN.x - 18.0 + 6.0 * j;
	let pts = shapes::steps(48, |i| { let t = i / 48.0; vec2(x0 + (20.0 + 46.0 * t) * (t * 6.0 + ph).sin() * t + 120.0 * t * t, CEN.y - 72.0 - len * t) });
	let ws = shapes::steps(48, |i| { let t = i / 48.0; 1.4 + (4.0 + 6.0 * chance::of(93, j, 3)) * (PI() * (t ** 0.6)).sin() * (0.6 + 0.4 * (t * 9.0 + ph).sin()) });
	smoke.append(shapes::shape(shapes::tube(pts, ws)));
}

// ---- the clouds ----

let clouds = new_path();
let cloud_rims = new_path();
for k in 0..13 {
	let c = vec2(B.px0 + 40.0 + 84.0 * k + 30.0 * chance::either_way(94, k, 1), 1290.0 + 60.0 * chance::of(94, k, 2) + (if k % 2 == 0 { 0.0 } else { 50.0 }));
	let r = 70.0 + 50.0 * chance::of(94, k, 3);
	clouds.append(shapes::shape(circle_pts(c, r, 40)));
	cloud_rims.append(shapes::sliver(shapes::arc_points(c, r - 5.0, PI() * 1.08, PI() * 1.85, 14), 3.0));
}
clouds.append(rect(B.px0 - 20, 1380, B.px1 + 20, B.py1 + 20));

// ---- the wheel's letters, those not behind her ----

fn shown(at, hide) { new_circle(at, 16.0).erase_outside(hide, #{ fill_rule: "nonzero" }).is_empty }
let hide = toga.copy().append(body.copy()).append(head.copy()).append(thorns.copy()).append(arms.copy());
let wheel = new_canvas();
let ticks = new_path();
for i in 0..26 {
	let a = -PI() / 2.0 + 2.0 * PI() * i / 26.0;
	let outer_at = HALO + shapes::polar(a) * 230.0;
	let inner_at = HALO + shapes::polar(a) * 178.0;
	if shown(outer_at, hide) { wheel.add(leaves::centred(ABC.sub_string(i, 1), outer_at, leaves::figures_hand(30.0, BLOOD)).rotate_around(outer_at, a + PI() / 2.0)); }
	if shown(inner_at, hide) { wheel.add(leaves::centred(ABC.sub_string((i + SHIFT) % 26, 1), inner_at, leaves::figures_hand(26.0, BLOOD)).rotate_around(inner_at, a + PI() / 2.0)); }
	let b = a + PI() / 26.0;
	ticks.append(new_polyline([HALO + shapes::polar(b) * 152.0, HALO + shapes::polar(b) * 204.0])).append(new_polyline([HALO + shapes::polar(b) * 214.0, HALO + shapes::polar(b) * (RH - 12.0)]));
}

// ---- the ink ----

let figure_all = new_path().append(head.copy()).append(thorns.copy()).append(body.copy()).append(legs.copy()).append(feet.copy()).append(arms.copy()).append(hands.copy()).append(toga.copy());
let held = new_path().append(roller.copy()).append(paper.copy()).append(curl.copy()).append(chain_line.copy()).append(censer.copy());
let front = figure_all.copy().append(held.copy());
let bare = front.copy().append(wings.copy()).append(halo.copy()).append(smoke.copy()).append(clouds.copy()).append(OUT.copy());
let night = ut::glow_rings(ut::picture(), bare, HALO, RH + 4.0, 1300.0, 3.1, [0.9, 1.4, 1.9, 2.4, 2.8], #{ seed: 9, colour: ut::glow([[0.0, SEA], [0.26, TEAL], [0.55, INDIGO], [1.0, INK]], HALO, 1050.0) });

let back = new_canvas();
engraving::mass(back, wings, quills.copy().append(halo.copy()).append(front.copy()).append(smoke.copy()).append(OUT.copy()), INK, 1.2);
engraving::mass(back, clouds, cloud_rims.copy().append(front.copy()).append(smoke.copy()).append(OUT.copy()), INDIGO, 1.5);
back.add(engraving::shade(clouds, 2.2, #{ angle: [0.5], roughness: 0.6, lit: vec2(0, -60) }).erase_inside(cloud_rims.copy().append(front.copy()).append(smoke.copy()).append(OUT.copy()), NZ), inks::fine(INK, 1.0));

let glory = new_canvas();
glory.add(ut::glow_rings(shapes::shape(circle_pts(HALO, 148.0, 80)), front.copy(), HALO, 60.0, 148.0, 4.0, [0.6, 0.8], #{ seed: 3, colour: ut::glow([[0.0, "#9fb9b0"], [1.0, SEA]], HALO, 148.0) }));
glory.add(ring_lines.erase_inside(front.copy(), NZ), inks::fine(BLOOD, 1.1));
glory.add(ticks.erase_inside(front.copy(), NZ), inks::fine(BLOOD, 0.9));
glory.add(wheel);
glory.add(halo.copy().erase_inside(front.copy(), NZ), inks::detail(BLOOD, 1.4));

let angel = new_canvas();
let backlit = rim(body_pts, 6, 24).append(rim(body_pts, 54, 24)).append(rim(head_pts, 0, 12)).append(rim(head_pts, 28, 12));
engraving::mass(angel, body.copy().append(legs.copy()).append(feet.copy()).append(arms.copy()).append(head.copy()).append(thorns.copy()), toga.copy().append(eyes.copy()).append(held.copy()).append(hands.copy()).append(backlit.copy()), INK, 1.1);
engraving::mass(angel, eyes, new_path(), BLOOD, 0.8);
angel.add(engraving::shade(toga, 2.0, #{ angle: [0.9], roughness: 0.5, lit: vec2(30, -60) }).erase_inside(held.copy().append(hands.copy()), NZ), inks::fine(TEAL, 0.8));
angel.add(toga_folds.erase_inside(held.copy().append(hands.copy()), NZ).erase_outside(toga, NZ), inks::fine(INK, 1.1));
angel.add(toga.copy().erase_inside(held.copy().append(hands.copy()), NZ), inks::detail(INK, 1.0));
engraving::mass(angel, hands, new_path(), INK, 1.0);

let objects = new_canvas();
objects.add(engraving::shade(paper.copy().append(curl.copy()), 2.6, #{ angle: [1.1], roughness: 0.5, lit: vec2(0, -200) }).erase_inside(roller.copy().append(hands.copy()).append(rect(SC0.x + 24, 820, SC1.x - 24, 1080)), NZ), inks::fine(TEAL, 0.7));
objects.add(paper.copy().erase_inside(roller.copy().append(curl.copy()).append(hands.copy()), NZ), inks::detail(INK, 1.0));
engraving::mass(objects, curl, curl_lip.copy(), INDIGO, 1.2);
objects.add(curl, inks::detail(INK, 1.0));
objects.add(engraving::shade(roller, 2.0, #{ angle: [0.3], roughness: 0.4, lit: vec2(0, -20) }).erase_inside(hands.copy(), NZ), inks::fine(TEAL, 0.8));
objects.add(roller.copy().erase_inside(hands.copy(), NZ), inks::detail(INK, 1.0));
objects.add(message);
objects.add(engraving::shade(censer, 2.0, #{ angle: [0.6], roughness: 0.4, lit: vec2(-20, -30) }).erase_inside(piercings.copy(), NZ), inks::fine(TEAL, 0.8));
engraving::mass(objects, piercings, new_path(), INK, 0.8);
objects.add(censer_bands, inks::fine(INK, 1.0));
objects.add(censer, inks::detail(INK, 1.1));

leaf.figures.add(night).add(back).add(glory).add(angel).add(objects);
journal_entry.add(ut::page(leaf));
