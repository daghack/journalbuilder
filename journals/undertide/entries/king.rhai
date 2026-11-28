// III, the King of Faces: five old faces in a fan on one body, grieving,
// their white hair rising off them like fire and their beards falling on
// his breastplate; pale armour under a red cloak; his crown hanging over
// them, cut from crystal. About him a ring of flames, broken where he
// stands: Morse (morse_code), read from the crown sunwise, a short flame a
// dot and a long one a dash, a bare gap between letters and a spark
// between words. It says the horn has seven faces (the Herald's scytale).

import "lib/inks" as inks;
import "lib/chance" as chance;
import "lib/shapes" as shapes;
import "lib/engraving" as engraving;
import "lib/undertide" as ut;

const INK = ut::ink();
const INDIGO = ut::indigo();
const TEAL = ut::teal();
const SEA = ut::sea();
const BLOOD = ut::blood();
seed(3301);

let secrets = chain("undertide").run();
let marks = secrets.get("king.marks").value();

let leaf = ut::leaf("king", 33);
ut::card(leaf, "III", "THE KING OF FACES");
let OUT = ut::outside();
let NZ = #{ fill_rule: "nonzero" };

// Rough ink laid close, to mass a small shape dark: the lines, and the pen.
fn massed(region, gap) { region.hatch(gap, #{ angle: [0.6, 0.6 + PI() / 2.0], roughness: gap * 0.4, fill_rule: "nonzero" }) }
fn rough(ink, gap) { new_style(new_brush_style(ink, "Rough Ink", gap / 2.5, #{ min_pressure: 0.8, max_pressure: 0.95, pressure_profile: "constant", color_jitter: 0.04 }), new_handwriting_style()) }

// A lock of hair: a tube along `pts`, `w` across at its root, pointed at
// its tip.
fn lock(pts, w) {
	let widths = [];
	let n = pts.len();
	for k in 0..n { let t = k / (n - 1.0); widths.push(w * ((1.0 - t) ** 0.9) + 0.5); }
	shapes::shape(shapes::tube(pts, widths))
}

// A face `fs` high about `fc`, turned `ft`: old and gaunt, its eyes sunk
// dark, its brows raised in grief and its mouth fallen at the corners.
// Gives #{ outline, parts }, the parts [path, style] pairs to draw.
fn face(fc, fs, ft) {
	let fp = |x, y| fc + (vec2(x, y) * fs).rotated(ft);
	let ink = ut::ink();
	let outline = shapes::shape(shapes::loop_curve([[0.0, -0.55], [0.25, -0.5], [0.33, -0.3], [0.34, -0.06], [0.3, 0.16], [0.23, 0.35], [0.12, 0.5], [0.0, 0.56],
		[-0.12, 0.5], [-0.23, 0.35], [-0.3, 0.16], [-0.34, -0.06], [-0.33, -0.3], [-0.25, -0.5]].map(|q| fp.call(q[0], q[1])), 6));
	let parts = [];
	parts.push([engraving::shade(outline, 2.6, #{ angle: [ft + 1.0], roughness: 0.5, lit: (vec2(-0.17, -0.1) * fs).rotated(ft) }), inks::fine(ut::teal(), 0.7)]);
	for sd in [-1.0, 1.0] {
		let socket = shapes::shape(shapes::loop_curve([fp.call(sd * 0.03, -0.12), fp.call(sd * 0.14, -0.2), fp.call(sd * 0.27, -0.13), fp.call(sd * 0.25, -0.03), fp.call(sd * 0.14, 0.0), fp.call(sd * 0.05, -0.05)], 5));
		parts.push([socket.hatch(1.8, #{ angle: [ft + 0.9], roughness: 0.4 }), inks::fine(ut::teal(), 0.8)]);
		let eye = shapes::shape(shapes::loop_curve([fp.call(sd * 0.06, -0.09), fp.call(sd * 0.15, -0.128), fp.call(sd * 0.24, -0.085), fp.call(sd * 0.15, -0.058)], 5));
		parts.push([massed(eye, 1.1), rough(ink, 1.1)]);
		parts.push([eye, inks::detail(ink, fs * 0.006)]);
		parts.push([new_polyline(shapes::curve([fp.call(sd * 0.04, -0.255), fp.call(sd * 0.13, -0.24), fp.call(sd * 0.28, -0.16)], 5)), inks::contour(ink, fs * 0.009)]);
		parts.push([new_polyline(shapes::curve([fp.call(sd * 0.07, -0.02), fp.call(sd * 0.15, 0.025), fp.call(sd * 0.25, -0.01)], 5)), inks::fine(ink, 0.7)]);
		parts.push([new_polyline(shapes::curve([fp.call(sd * 0.08, 0.12), fp.call(sd * 0.14, 0.24), fp.call(sd * 0.16, 0.34)], 5)), inks::fine(ink, 0.8)]);
		parts.push([new_polyline(shapes::curve([fp.call(sd * 0.29, 0.02), fp.call(sd * 0.24, 0.14), fp.call(sd * 0.22, 0.27)], 5)), inks::fine(ink, 0.7)]);
	}
	parts.push([new_polyline(shapes::curve([fp.call(0.015, -0.1), fp.call(0.035, 0.04), fp.call(0.05, 0.15)], 5)), inks::fine(ink, 0.9)]);
	parts.push([new_polyline(shapes::curve([fp.call(-0.06, 0.16), fp.call(-0.02, 0.19), fp.call(0.03, 0.19), fp.call(0.07, 0.16)], 5)), inks::detail(ink, fs * 0.007)]);
	parts.push([new_polyline(shapes::curve([fp.call(-0.13, 0.345), fp.call(-0.06, 0.295), fp.call(0.0, 0.3), fp.call(0.06, 0.295), fp.call(0.13, 0.345)], 5)), inks::contour(ink, fs * 0.009)]);
	parts.push([new_polyline(shapes::curve([fp.call(-0.06, 0.37), fp.call(0.0, 0.385), fp.call(0.06, 0.37)], 5)), inks::fine(ink, 0.7)]);
	for k in 0..3 { parts.push([new_polyline(shapes::curve([fp.call(-0.17, -0.31 - k * 0.05), fp.call(0.0, -0.335 - k * 0.05), fp.call(0.17, -0.31 - k * 0.05)], 5)), inks::fine(ink, 0.6)]); }
	parts.push([outline, inks::contour(ink, fs * 0.008)]);
	#{ outline: outline, parts: parts }
}

// A face's white hair, rising off it like fire, and its beard, falling:
// broad tufts and the thin wisps round them, locks to leave bare, and the
// fine strands down them. #{ locks, strands }.
fn hair(fc, fs, ft, sd) {
	let locks = new_path();
	let strands = new_path();
	// [count, first angle, last angle, root ellipse, how wide, how long, how far it curls, up or down]
	let kinds = [
		[7, -2.65, -0.5, 0.26, 0.2, [0.75, 0.45], 0.4, -1.0],
		[18, -3.0, -0.14, 0.3, 0.055, [0.45, 0.6], 0.34, -1.0],
		[6, 0.55, 2.6, 0.24, 0.2, [0.95, 0.5], 0.2, 1.0],
		[14, 0.3, 2.84, 0.27, 0.055, [0.7, 0.65], 0.16, 1.0],
	];
	for (kind, q) in kinds {
		let n = kind[0];
		for k in 0..n {
			let r = sd * 10 + q;
			let a = kind[1] + (kind[2] - kind[1]) * (k + 0.5 + 0.4 * chance::either_way(r, k, 4)) / n;
			let rt = fc + (vec2(kind[3] * 1.15 * a.cos(), kind[3] * 1.8 * a.sin()) * fs).rotated(ft);
			let wy = if kind[7] < 0.0 { vec2(a.cos() * 0.8, -1.0) } else { vec2(0.3 * a.cos(), 1.0) };
			let wy = wy.normalized().rotated(ft * 0.5);
			let reach = fs * (kind[5][0] + kind[5][1] * chance::of(r, k, 1));
			let fl = chance::either_way(r, k, 2) * kind[6];
			let pts = shapes::steps(10, |j| { let t = j / 10.0; rt + wy * (reach * t) + vec2(-wy.y, wy.x) * (reach * 0.1 * (t * 5.0 + k * 1.7).sin() * t + fl * reach * t * t * t) });
			let w = fs * kind[4] * (0.75 + 0.5 * chance::of(r, k, 3));
			locks.append(lock(pts, w));
			if kind[4] > 0.1 {
				for d in [-0.3, 0.0, 0.3] { strands.append(new_polyline(shapes::curve(shapes::offset(pts, w * d).extract(0, 8), 4))); }
			} else {
				strands.append(new_polyline(shapes::curve(pts.extract(2, 6), 4)));
			}
		}
	}
	#{ locks: locks, strands: strands }
}

// A flame from `base` out along `way`, `len` long and `w` across at its
// fullest, near its root; swaying, its tip drawn `lift` (a vec, a share of
// its length) the further out. A closed path.
fn flame(base, way, len, w, sway, sd, lift) {
	let across = vec2(-way.y, way.x);
	let mid = [];
	let widths = [];
	for j in 0..=10 {
		let t = j / 10.0;
		mid.push(base + way * (len * t) + across * (sway * len * ((t * 2.6 + sd * 0.7).sin() * t)) + lift * (len * t * t));
		let swell = if t < 0.25 { 0.62 + 0.38 * (t / 0.25) } else { ((1.0 - t) / 0.75) ** 1.15 };
		widths.push(w * swell + 0.6);
	}
	shapes::shape(shapes::tube(mid, widths))
}

// The points down a flame's core, as flame lays it out, to 0.8 of it.
fn flame_core(base, way, len, sway, sd, lift) {
	let across = vec2(-way.y, way.x);
	let pts = [];
	for j in 0..=8 {
		let t = j / 10.0;
		pts.push(base + way * (len * t) + across * (sway * len * ((t * 2.6 + sd * 0.7).sin() * t)) + lift * (len * t * t));
	}
	pts
}

// ---- his faces, back to front ----

let FACES = [
	#{ at: vec2(452, 548), size: 128.0, tilt: 0.32 },
	#{ at: vec2(752, 544), size: 124.0, tilt: -0.3 },
	#{ at: vec2(522, 590), size: 146.0, tilt: 0.15 },
	#{ at: vec2(682, 586), size: 150.0, tilt: -0.14 },
	#{ at: vec2(602, 572), size: 160.0, tilt: 0.02 },
];
let built = [];
for (f, i) in FACES {
	let fa = face(f.at, f.size, f.tilt);
	let hr = hair(f.at, f.size, f.tilt, 40 + i);
	built.push(#{ outline: fa.outline, parts: fa.parts, locks: hr.locks, strands: hr.strands });
}
let head_bare = new_path();
for b in built { head_bare.append(b.outline.copy()).append(b.locks.copy()); }

let heads = new_canvas();
let nf = built.len();
for i in 0..nf {
	let front = new_path();
	for j in (i + 1)..nf { front.append(built[j].outline.copy()).append(built[j].locks.copy()); }
	let own = built[i].outline.copy().append(front.copy());
	heads.add(built[i].strands.copy().erase_inside(own, NZ), inks::fine(TEAL, 0.6));
	for part in built[i].parts {
		let pth = part[0].copy();
		if !front.is_empty { pth.erase_inside(front, NZ); }
		heads.add(pth, part[1]);
	}
}

// ---- his armour and his cloak ----

let plate = shapes::shape(shapes::loop_curve([vec2(512, 752), vec2(600, 742), vec2(690, 752), vec2(700, 820), vec2(680, 900), vec2(660, 966), vec2(640, 998), vec2(600, 1004), vec2(560, 998), vec2(540, 966), vec2(520, 900), vec2(500, 820)], 6));
let armour = [plate];
// His right pauldron, three lames.
for k in 0..3 {
	let y = 760.0 + k * 26.0;
	armour.push(shapes::shape(shapes::loop_curve([vec2(470 + k * 4, y - 4), vec2(512 + k * 2, y - 14), vec2(552, y - 8), vec2(556, y + 14), vec2(514 + k * 2, y + 14), vec2(472 + k * 5, y + 22)], 4)));
}
for k in 0..3 {
	let y = 1000.0 + k * 38.0;
	let w = 58.0 + k * 9.0;
	armour.push(shapes::shape(shapes::loop_curve([vec2(600 - w - 4, y - 2), vec2(600, y + 8), vec2(600 + w + 4, y - 2), vec2(600 + w + 8, y + 40), vec2(600, y + 50), vec2(600 - w - 8, y + 40)], 4)));
}
let knees = [];
for sd in [-1.0, 1.0] {
	let x = 600 + sd * 34;
	armour.push(shapes::shape(shapes::loop_curve([vec2(x - 27, 1112), vec2(x + 27, 1112), vec2(x + 25, 1250), vec2(x + 21, 1446), vec2(x - 21, 1446), vec2(x - 25, 1250)], 4)));
	knees.push(new_ellipse(vec2(x, 1256), 30, 24));
}
let metal = new_path();
for a in armour { metal.append(a.copy()); }
for kn in knees { metal.append(kn.copy()); }

// The cloak hangs from his left shoulder and sweeps out wide; behind his
// right, a fall of it in shadow.
let cloak_front = shapes::shape(shapes::loop_curve([vec2(606, 728), vec2(690, 736), vec2(770, 786), vec2(822, 896), vec2(862, 1060), vec2(904, 1250), vec2(938, 1446),
	vec2(712, 1446), vec2(702, 1300), vec2(690, 1150), vec2(692, 1000), vec2(706, 880), vec2(672, 790)], 6));
let cloak_back = shapes::shape(shapes::loop_curve([vec2(560, 736), vec2(500, 772), vec2(474, 900), vec2(462, 1100), vec2(450, 1446), vec2(540, 1446), vec2(538, 1250), vec2(520, 1050), vec2(510, 900), vec2(520, 800)], 6));
// Its folds: lit ridges from the shoulder, fading part way down, and
// the creases between them, dark, all the way.
let folds_front = new_path();
let creases_front = new_path();
let fold_at = |t, y| { let u = (y - 782.0) / 654.0; vec2(694 + 64 * t + (12.0 + 104.0 * t) * u + 120.0 * t * u * u, y) };
for k in 0..5 {
	let t = (k + 0.3 + 0.3 * chance::either_way(34, k, 1)) / 5.0;
	let reach = 0.45 + 0.4 * chance::of(34, k, 2);
	let ys = [800.0, 800.0 + 300.0 * reach, 800.0 + 640.0 * reach];
	folds_front.append(shapes::sliver(shapes::curve(ys.map(|y| fold_at.call(t, y)), 8), 3.0 + 3.0 * chance::of(34, k, 3)));
}
for k in 0..6 {
	let t = (k + 0.85) / 5.6;
	creases_front.append(new_polyline(shapes::curve([fold_at.call(t, 800.0), fold_at.call(t, 1000.0), fold_at.call(t, 1220.0), fold_at.call(t, 1440.0)], 8)));
}
let folds_back = new_path();
folds_back.append(shapes::sliver(shapes::curve([vec2(516, 820), vec2(504, 990), vec2(494, 1160)], 6), 3.0));
let creases_back = new_polyline(shapes::curve([vec2(500, 800), vec2(488, 1100), vec2(476, 1440)], 6));
let body_bare = metal.copy().append(cloak_front.copy()).append(cloak_back.copy());

let body = new_canvas();
engraving::mass(body, cloak_back, metal.copy().append(head_bare.copy()).append(folds_back.copy()).append(OUT.copy()), BLOOD, 1.2);
body.add(engraving::shade(cloak_back, 1.8, #{ angle: [1.3], roughness: 0.5, lit: vec2(-10, -20) }).erase_inside(metal.copy().append(head_bare.copy()).append(OUT.copy()), NZ), inks::fine(INK, 0.9));
body.add(creases_back.erase_inside(metal.copy().append(head_bare.copy()).append(OUT.copy()), NZ), inks::detail(INK, 1.1));
body.add(cloak_back.copy().erase_inside(metal.copy().append(head_bare.copy()).append(OUT.copy()), NZ), inks::contour(INK, 1.2));
// The armour, pale: shaded, its ridge, the tree on its breast, its rivets.
let hide = cloak_front.copy().append(head_bare.copy()).append(OUT.copy());
// Its tone, all over but where the light catches it.
let gleam = new_path()
	.append(shapes::sliver(shapes::curve([vec2(546, 790), vec2(530, 870), vec2(540, 950)], 6), 12.0))
	.append(shapes::sliver(shapes::curve([vec2(618, 776), vec2(626, 820), vec2(622, 870)], 6), 6.0));
for k in 0..3 { gleam.append(shapes::sliver([vec2(560 - k * 6, 1012 + k * 38), vec2(578 - k * 4, 1010 + k * 38), vec2(596, 1012 + k * 38)], 5.0)); }
for sd in [-1.0, 1.0] {
	gleam.append(shapes::sliver(shapes::curve([vec2(600 + sd * 34 - 12, 1122), vec2(600 + sd * 34 - 13, 1180), vec2(600 + sd * 34 - 11, 1232)], 6), 6.0));
	gleam.append(shapes::sliver(shapes::curve([vec2(600 + sd * 34 - 10, 1286), vec2(600 + sd * 34 - 11, 1360), vec2(600 + sd * 34 - 9, 1436)], 6), 6.0));
	gleam.append(shapes::sliver(shapes::curve([vec2(600 + sd * 34 - 20, 1246), vec2(600 + sd * 34 - 8, 1240), vec2(600 + sd * 34 + 4, 1244)], 6), 5.0));
}
let tone = new_path();
for a in armour { tone.append(a.hatch(3.4, #{ angle: [1.35], roughness: 0.6 })); }
for kn in knees { tone.append(kn.hatch(3.0, #{ angle: [1.35], roughness: 0.6 })); }
body.add(tone.erase_inside(hide.copy().append(gleam.copy()), NZ), inks::fine(INDIGO, 0.75));
let shine = new_path();
for a in armour { shine.append(engraving::shade(a, 1.7, #{ angle: [0.75], roughness: 0.5, lit: vec2(-30, -16) })); }
for kn in knees { shine.append(engraving::shade(kn, 1.6, #{ angle: [0.75], roughness: 0.5, lit: vec2(-14, -9) })); }
body.add(shine.erase_inside(hide.copy().append(gleam.copy()), NZ), inks::fine(INK, 0.8));
let tree = new_path().append(new_polyline(shapes::curve([vec2(600, 790), vec2(601, 890), vec2(600, 985)], 6)))
	.append(new_polyline(shapes::curve([vec2(512, 762), vec2(560, 790), vec2(600, 796), vec2(640, 790), vec2(690, 762)], 6)));
for k in 0..4 {
	let y = 830.0 + k * 38.0;
	for sd in [-1.0, 1.0] {
		tree.append(new_polyline(shapes::curve([vec2(600, y + 14), vec2(600 + sd * 18, y), vec2(600 + sd * 34, y + 4), vec2(600 + sd * 34, y + 16), vec2(600 + sd * 24, y + 18)], 5)));
	}
}
body.add(tree.erase_inside(hide, NZ), inks::detail(INK, 1.5));
let rivets = new_path();
for k in 0..3 { for sd in [-1.0, 1.0] { rivets.append(new_circle(vec2(600 + sd * (54 + k * 9), 1010 + k * 38), 2.6)); } }
body.add(rivets.erase_inside(hide, NZ), inks::detail(INK, 0.9));
let edges = new_path();
for a in armour { edges.append(a.copy()); }
for kn in knees { edges.append(kn.copy()); }
body.add(edges.erase_inside(hide, NZ), inks::contour(INK, 1.3));
// The cloak over him, from his shoulder.
engraving::mass(body, cloak_front, head_bare.copy().append(folds_front.copy()).append(OUT.copy()), BLOOD, 1.2);
body.add(engraving::shade(cloak_front, 2.2, #{ angle: [1.2], roughness: 0.5, lit: vec2(-30, -20) }).erase_inside(head_bare.copy().append(OUT.copy()), NZ), inks::fine(INK, 0.9));
body.add(creases_front.erase_inside(head_bare.copy().append(folds_front.copy()).append(OUT.copy()), NZ), inks::detail(INK, 1.1));
body.add(cloak_front.copy().erase_inside(head_bare.copy().append(OUT.copy()), NZ), inks::contour(INK, 1.2));

// ---- his crown, hanging over them ----

let CROWN = vec2(600, 252);
let cx = CROWN.x;
let cy = CROWN.y;
let crown = shapes::closed([vec2(cx - 60, cy + 28), vec2(cx - 60, cy), vec2(cx - 50, cy - 34), vec2(cx - 36, cy - 6), vec2(cx - 26, cy - 46), vec2(cx - 12, cy - 8),
	vec2(cx, cy - 62), vec2(cx + 12, cy - 8), vec2(cx + 26, cy - 46), vec2(cx + 36, cy - 6), vec2(cx + 50, cy - 34), vec2(cx + 60, cy), vec2(cx + 60, cy + 28)]);
let facets = new_path().append(new_line(vec2(cx - 60, cy + 8), vec2(cx + 60, cy + 8)));
for q in [[-50.0, -34.0], [-26.0, -46.0], [0.0, -62.0], [26.0, -46.0], [50.0, -34.0]] {
	facets.append(new_polyline([vec2(cx + q[0], cy + q[1]), vec2(cx + q[0] * 0.8 - 6, cy + 8)]));
	facets.append(new_polyline([vec2(cx + q[0], cy + q[1]), vec2(cx + q[0] * 0.8 + 6, cy + 8)]));
}
let gems = new_path();
for k in 0..5 { gems.append(shapes::closed([vec2(cx - 44 + k * 22, cy + 12), vec2(cx - 39 + k * 22, cy + 18), vec2(cx - 44 + k * 22, cy + 24), vec2(cx - 49 + k * 22, cy + 18)])); }
let rays = new_path();
for k in 0..9 {
	let a = -PI() + 0.42 + (PI() - 0.84) * k / 8.0;
	rays.append(shapes::sliver([vec2(cx, cy + 6) + shapes::polar(a) * 80.0, vec2(cx, cy + 6) + shapes::polar(a) * 90.0, vec2(cx, cy + 6) + shapes::polar(a) * (100.0 + 8.0 * (k % 2))], 2.4));
}

// ---- the ring of flames ----

let RING = vec2(600, 660);
let RR = 370.0;
let UNIT = 3.4 * PI() / 180.0;
let START = 4.0;
// It breaks under him at the word's end nearest the middle: the right
// arc down from the crown, then the left arc up to it.
let half = marks.len() / 2;
let split = 0;
for k in 0..marks.len() - 1 {
	if marks[k] == 0 && marks[k + 1] == 0 && (k + 2 - half).abs() < (split - half).abs() { split = k + 2; }
}
let last_right = -PI() / 2.0 + (split - 1 + START) * UNIT;
let unit_angle = |u| if u < split { -PI() / 2.0 + (u + START) * UNIT } else { PI() - last_right + (u - split) * UNIT };
let flames = new_path();
let cores = new_path();
let sparks = new_path();
let k = 0;
while k < marks.len() {
	let m = marks[k];
	if m == 0 {
		if k + 1 < marks.len() && marks[k + 1] == 0 {
			let a = (unit_angle.call(k) + unit_angle.call(k + 1)) / 2.0;
			sparks.append(new_star(RING + shapes::polar(a) * (RR + 17.0), 9.0, 2.4, 4));
			k += 2;
		} else {
			k += 1;
		}
		continue;
	}
	let a = unit_angle.call(k);
	let way = shapes::polar(a);
	let base = RING + way * (RR + 1.0);
	if m == 1 {
		flames.append(flame(base, way, 32.0, 15.0, 0.08, k, shapes::polar(a + PI() / 2.0) * 0.2));
	} else {
		let lift = shapes::polar(a + PI() / 2.0) * 0.42 + vec2(0, -0.14);
		flames.append(flame(base, way, 108.0, 18.0, 0.14, k, lift));
		cores.append(new_polyline(flame_core(base, way, 108.0, 0.14, k, lift)));
	}
	k += 1;
}
// The band the flames rise off: wound one way outside and the other
// inside, so it leaves only itself bare.
let band = new_path().append(shapes::shape(shapes::arc_points(RING, RR + 3.0, 0.0, 2.0 * PI(), 240))).append(shapes::shape(shapes::arc_points(RING, RR - 4.0, 2.0 * PI(), 0.0, 240)));
let ring_lines = new_path().append(new_circle(RING, RR - 4.0)).append(new_circle(RING, RR + 3.0)).erase_inside(body_bare.copy().append(head_bare.copy()).append(flames.copy()), NZ);

// ---- the dark ----

let bare = new_path().append(head_bare.copy()).append(body_bare.copy()).append(flames.copy()).append(sparks.copy()).append(band.copy())
	.append(crown.copy()).append(rays.copy()).append(OUT.copy());
let GLOW = vec2(600, 530);
let night = ut::glow_rings(ut::picture(), bare, GLOW, 40.0, 1100.0, 3.1, [1.8, 2.2, 2.5, 2.8], #{ seed: 9, colour: ut::glow([[0.0, TEAL], [0.3, INDIGO], [0.75, INK], [1.0, INK]], GLOW, 860.0) });

let fire = new_canvas();
fire.add(ring_lines, inks::fine(SEA, 0.9));
fire.add(flames, inks::detail(INK, 1.0));
fire.add(cores, inks::fine(SEA, 0.8));
fire.add(sparks, inks::detail(INK, 1.0));

let crown_ink = new_canvas();
crown_ink.add(crown.hatch(3.4, #{ angle: [0.5], roughness: 0.5 }), inks::fine(TEAL, 0.6));
crown_ink.add(facets, inks::fine(SEA, 0.9));
crown_ink.add(gems, inks::detail(BLOOD, 1.0));
crown_ink.add(crown, inks::contour(INK, 1.4));
crown_ink.add(rays, inks::fine(SEA, 0.8));

leaf.figures.add(night).add(body).add(heads).add(fire).add(crown_ink);
journal_entry.add(ut::page(leaf));
