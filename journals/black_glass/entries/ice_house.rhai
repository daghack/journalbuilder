// Night the seventh: the ice house, by her lantern set down in the snow.
// Its left door shut, black with tar, and on it in chalk the cries the ice
// gave, as they came, a stroke each, left to right and down as one writes:
// a falling cry falling, a rising cry rising (the frost fern on the window
// reads them, its falling branch for a falling cry: she held me under with
// the hook). Below them, rubbed and old, Father's tallies of the ice. The
// right door swung in on the dark, the stacked ice in its sawdust, and in
// front, dug out, the block they cut beside the Breather, glowing, frost
// growing off it, and something dark curled in it: a lock of hair, as it
// floated. On the wall to the left the paler shape where Father's hook
// hung, and the empty nail; to the right his saw, leant against the wall
// (it goes out to the Glass on the ninth night). In the other hand: the
// frost on the window knows what I cry.

import "lib/inks" as inks;
import "lib/shapes" as shapes;
import "lib/leaves" as leaves;
import "lib/chance" as chance;
import "lib/story" as story;
import "lib/black_glass" as bg;

const INK = bg::ink();
const NIGHT = bg::night();
const SHADOW = bg::shadow();
const GLACIER = bg::glacier();
const SAWDUST = "#5b4a36";
seed(171);

let secrets = chain("black_glass").run();
let cries = secrets.text("fern.cipher_text");

let leaf = bg::leaf("ice_house", 61);
bg::heading(leaf, story::night("ice_house"), 0.875, story::ice_moon("ice_house"));

const X0 = 170.0;
const XM = 592.0;
const X1 = 1030.0;
const Y0 = 250.0;
const Y1 = 1010.0;
const EAVE = 222.0;
const UP = PI() / 2.0;
let L = vec2(512, 1050);
let G = vec2(774, 852);
const GW = 104.0;
const GH = 64.0;

// a lock of hair as it floated, then froze: strands from where the saw cut
// it, spreading and curling at their ends
fn hair(root, toward, n, len, seed) {
	let out = new_path();
	for k in 0..n {
		let spread = chance::either_way(seed, k, 1);
		let a0 = toward + 0.45 * spread;
		let p = root + vec2(3.0 * chance::either_way(seed, k, 4), 9.0 * spread + 3.0 * chance::either_way(seed, k, 5));
		let pts = [p];
		let steps = 44 + (chance::of(seed, k, 6) * 30.0).to_int();
		let step = len / 60.0 * (0.7 + 0.5 * chance::of(seed, k, 7));
		let curl = if chance::of(seed, k, 3) > 0.45 { 1.0 } else { -1.0 };
		let from = 0.5 + 0.3 * chance::of(seed, k, 2);
		for j in 0..steps {
			let t = j / steps.to_float();
			// the lock sways as one, each strand a little out of step, and
			// curls at its end
			let a = a0 + 0.5 * (t * 7.0 + 0.5 * spread).sin() * (0.35 + t) + spread * 0.7 * t;
			if t > from { a += curl * 40.0 * (t - from) * (t - from); }
			p += shapes::polar(a) * step;
			pts.push(p);
		}
		out.append(new_polyline(pts));
	}
	out
}
// n bands out from r0 to r1, and their pens from w0 to w1, in small steps
// so the dark closes up without rings
fn band_radii(r0, r1, n) { let out = []; for k in 0..n { out.push(r0 + (r1 - r0) * k / (n - 1).to_float()); } out }
fn band_pens(w0, w1, n) { let out = []; for k in 0..=n { out.push(w0 + (w1 - w0) * k / n.to_float()); } out }
fn edge_glint(a, b, light, reach, seed, k) {
	let m = (a + b) / 2.0 + vec2(chance::either_way(seed, k, 1), chance::either_way(seed, k, 2)) * 1.5;
	let w = 4.6 * (1.0 - (m - light).length() / reach);
	if w < 2.5 { return new_path(); }
	shapes::sliver([a, m, b], w)
}

// ---- the eave, its snow, the icicles ----

let icicles = new_path();
let icicle_lines = new_path();
let x = 70.0;
let k = 0;
while x < 1130.0 {
	let over_chalk = x > X0 + 10.0 && x < XM - 10.0;
	let longest = if over_chalk { 64.0 } else { 120.0 };
	let len = 12.0 + (longest - 12.0) * chance::of(17, k, 1) * chance::of(17, k, 2);
	let w = 4.0 + 6.0 * chance::of(17, k, 3) + len * 0.04;
	let tip = vec2(x + 2.0 * chance::either_way(17, k, 4), EAVE + len);
	icicles.append(shapes::closed([vec2(x - w / 2.0, EAVE - 1.0), vec2(x + w / 2.0, EAVE - 1.0), vec2(x + w * 0.3, EAVE + len * 0.35), tip + vec2(0.6, 0), tip, vec2(x - w * 0.22, EAVE + len * 0.4)]));
	if len > 26.0 { icicle_lines.append(new_polyline([vec2(x + w * 0.18, EAVE + 2.0), vec2(x + w * 0.12, EAVE + len * 0.4), tip + vec2(0.2, -4.0)])); }
	x += 7.0 + 14.0 * chance::of(17, k, 5);
	k += 1;
}
let roof = new_canvas();
let fascia = bg::rect(60, 204, 1140, EAVE);
bg::dark_about(roof, fascia, new_path(), L, 0.9, [], [0.8], NIGHT, 1.6);
let cap = [];
for j in 0..=60 {
	let t = j / 60.0;
	cap.push(vec2(52.0 + 1096.0 * t, 190.0 - 5.0 * (t * 23.0).sin() * chance::of(19, j, 1) - 4.0 * (t * 7.0 + 1.0).sin()));
}
roof.add(new_polyline(shapes::curve([vec2(56, 206)] + cap + [vec2(1144, 206)], 3)), inks::detail(INK, 1.0));
for j in 0..9 {
	let at = cap[4 + j * 6];
	roof.add(shapes::closed(shapes::ellipse_points(at + vec2(0, 7), 14.0, 4.0, 12)).hatch(1.8, #{ angle: [0.0] }), inks::fine(SHADOW, 0.45));
}

// ---- the wall: Father's hook gone from its nail, his saw leant by ----

let NAIL = vec2(120, 436);
let ks = 1.7;
let ha = NAIL + vec2(-6, 300);
let hb = NAIL + vec2(-6, 26);
let u = (hb - ha).normalized();
let n = vec2(-u.y, u.x) * -1.0;
let hook_shape = shapes::shape(shapes::tube([ha, (ha + hb) / 2.0, hb], [4.2 * ks, 4.2 * ks, 4.2 * ks]));
hook_shape.append(shapes::shape(shapes::tube([hb - u * 2.0 * ks, hb + u * 3.0 * ks, hb + u * 8.0 * ks], [6.4 * ks, 6.4 * ks, 6.4 * ks])));
hook_shape.append(shapes::sliver([hb + u * 7.0 * ks, hb + u * 13.0 * ks, hb + u * 20.0 * ks], 4.0 * ks));
hook_shape.append(shapes::sliver(shapes::curve([hb + u * 5.0 * ks, hb + u * 7.0 * ks + n * 7.0 * ks, hb + u * 2.0 * ks + n * 13.0 * ks, hb - u * 5.0 * ks + n * 11.0 * ks, hb - u * 7.0 * ks + n * 6.0 * ks], 6), 4.0 * ks));
let SAW_TOP = vec2(1094, 404);
let SAW_FOOT = vec2(1074, 1030);
let along = (SAW_FOOT - SAW_TOP).normalized();
let across = vec2(-along.y, along.x);
let blade = [];
let teeth = [];
for j in 0..=40 {
	let t = j / 40.0;
	let c = SAW_TOP + (SAW_FOOT - SAW_TOP) * t;
	let half = 15.0 - 6.0 * t;
	blade.push([c - across * half, c + across * half]);
}
let blade_shape = shapes::closed(blade.map(|q| q[0]) + shapes::reversed(blade.map(|q| q[1])));
for j in 0..48 {
	let t = 0.04 + 0.95 * j / 48.0;
	let c = SAW_TOP + (SAW_FOOT - SAW_TOP) * t;
	let half = 15.0 - 6.0 * t;
	let side = across * half;
	let step = (SAW_FOOT - SAW_TOP).length() / 48.0 * 0.95;
	teeth.push(c + side);
	teeth.push(c + side + across * 8.0 + along * step * 0.35);
}
let handle = shapes::shape(shapes::tube([SAW_TOP + across * -30.0 - along * 26.0, SAW_TOP - along * 28.0, SAW_TOP + across * 30.0 - along * 30.0], [12.0, 13.0, 12.0]));
let shank = shapes::shape(shapes::tube([SAW_TOP - along * 26.0, SAW_TOP - along * 12.0, SAW_TOP + along * 4.0], [7.0, 7.0, 9.0]));
let saw_shape = new_path().append(blade_shape.copy()).append(shapes::closed(teeth + [SAW_FOOT + across * 9.0, SAW_FOOT + across * 2.0])).append(handle.copy()).append(shank.copy());

// the snow banked against the wall's foot, cleared at the doorway
let bank = [];
for j in 0..=50 {
	let xx = 70.0 + (XM - 70.0) * j / 50.0;
	bank.push(vec2(xx, Y1 - 20.0 - 7.0 * (xx * 0.05).sin() - 5.0 * chance::of(23, j, 1)));
}
let bank_left = shapes::closed(bank + [vec2(XM, Y1 + 30), vec2(70, Y1 + 30)]);
let bank_r = [];
for j in 0..=12 {
	let xx = X1 + (1130.0 - X1) * j / 12.0;
	bank_r.push(vec2(xx, Y1 - 16.0 - 6.0 * (xx * 0.07).sin() - 4.0 * chance::of(23, 60 + j, 1)));
}
let bank_right = shapes::closed(bank_r + [vec2(1130, Y1 + 30), vec2(X1, Y1 + 30)]);
let banks = new_path().append(bank_left.copy()).append(bank_right.copy());

let wall = bg::rect(80, EAVE, 1120, Y1);
let wall_holes = new_path().append(bg::rect(X0 - 24, EAVE, X1 + 24, Y1 + 10)).append(icicles.copy()).append(hook_shape.copy()).append(saw_shape.copy()).append(banks.copy());
wall_holes.append(new_circle(NAIL + vec2(-1.2, -1.2), 2.0));
let walls = new_canvas();
bg::dark_about(walls, wall, wall_holes, L, 0.9, band_radii(220.0, 900.0, 10), band_pens(0.46, 0.92, 10), NIGHT, 1.8, UP);
// paler wood where it hung all those winters
walls.add(hook_shape.copy().hatch(1.8, #{ angle: [UP], roughness: 0.4 }), inks::fine(INK, 0.42));
walls.add(new_circle(NAIL, 3.4), inks::detail(INK, 1.4));
// the saw: steel, and its teeth; its handle worn pale
walls.add(blade_shape.copy().hatch(2.4, #{ angle: [UP + 0.03] }), inks::fine(SHADOW, 0.5));
walls.add(new_polyline(blade.map(|q| q[1])), inks::detail(INK, 0.9));
walls.add(new_polyline(teeth), inks::detail(INK, 0.8));
walls.add(handle.copy(), inks::detail(INK, 0.9));
walls.add(handle.copy().hatch(2.0, #{ angle: [0.0] }), inks::fine(SAWDUST, 0.5));
walls.add(shank, inks::detail(INK, 0.9));
for t in [0.06, 0.1] { walls.add(new_circle(SAW_TOP + (SAW_FOOT - SAW_TOP) * t, 2.6), inks::detail(INK, 0.8)); }

// ---- the frame: the lintel and the jambs ----

let frame = new_canvas();
let frame_holes = new_path().append(icicles.copy()).append(banks.copy());
let lintel = bg::rect(X0 - 24, EAVE, X1 + 24, Y0);
bg::dark_about(frame, lintel, frame_holes, L, 0.9, band_radii(300.0, 900.0, 8), band_pens(0.5, 0.9, 8), NIGHT, 1.7);
let jambs = new_path().append(bg::rect(X0 - 24, Y0, X0, Y1)).append(bg::rect(X1, Y0, X1 + 24, Y1));
bg::dark_about(frame, jambs, frame_holes, L, 0.9, band_radii(200.0, 900.0, 10), band_pens(0.46, 0.9, 10), NIGHT, 1.7, UP);
frame.add(bg::rect(X0 - 24, EAVE, X1 + 24, Y1), inks::detail(INK, 1.0));

// ---- the shut door, and the cries chalked on it ----

let door = bg::rect(X0, Y0, XM, Y1);
let chalk = new_path();
let per_row = 11;
let count = 0;
for (b, i) in cries.chars() {
	let row = i / per_row;
	let col = i % per_row;
	let c = vec2(X0 + 40.0 + 34.5 * col + 2.0 * row, Y0 + 88.0 + 64.0 * row + 1.6 * col) + vec2(chance::either_way(3, i, 1) * 2.5, chance::either_way(3, i, 2) * 3.0);
	let rising = b == 'B';
	let h = vec2(10.0 + 2.0 * chance::of(3, i, 3), 0.0);
	let v = vec2(0.0, 16.0 + 3.0 * chance::of(3, i, 4));
	let from = if rising { c - h + v } else { c - h - v };
	let to = if rising { c + h - v } else { c + h + v };
	let bow = vec2(chance::either_way(3, i, 5), chance::either_way(3, i, 6)) * 1.2;
	chalk.append(shapes::sliver([from, (from + to) / 2.0 + bow, to], 4.6));
	chalk.append(shapes::sliver([from + vec2(1.4, 0.9), (from + to) / 2.0 + vec2(1.8, 0.8), to + vec2(0.7, 1.4)], 2.4));
	if chance::of(3, i, 7) > 0.6 { chalk.append(new_circle(to + vec2(2.0 + 3.0 * chance::of(3, i, 8), 3.0), 1.7)); }
	count += 1;
}
// Father's tallies of the ice, winters ago: in fives, rubbed
let tallies = new_path();
let rows = [38, 21];
for (total, r) in rows {
	let y = 858.0 + 54.0 * r;
	for j in 0..total {
		let gate = j / 5;
		let in_gate = j % 5;
		let gx = X0 + 44.0 + 46.0 * gate;
		if chance::of(29, r * 40 + j, 1) < 0.16 { continue; }
		if in_gate < 4 {
			let xx = gx + 6.5 * in_gate + chance::either_way(29, r * 40 + j, 2);
			tallies.append(shapes::sliver([vec2(xx, y - 11.0), vec2(xx + 0.4, y), vec2(xx + 0.2, y + 11.0)], 2.8));
		} else {
			tallies.append(shapes::sliver([vec2(gx - 5.0, y + 7.0), vec2(gx + 10.0, y + 1.0), vec2(gx + 25.0, y - 6.0)], 2.6));
		}
	}
}
let straps = new_path();
let strap_glints = new_path();
for y in [Y0 + 40.0, Y1 - 64.0] {
	straps.append(shapes::closed([vec2(X0 + 4, y - 10), vec2(XM - 64, y - 7), vec2(XM - 38, y), vec2(XM - 64, y + 7), vec2(X0 + 4, y + 10)]));
	strap_glints.append(shapes::sliver([vec2(X0 + 8, y - 9.5), vec2((X0 + XM) / 2.0, y - 8.0), vec2(XM - 66, y - 6.5)], 2.8));
	for xx in [X0 + 24.0, X0 + 120.0, X0 + 230.0, XM - 76.0] { strap_glints.append(new_circle(vec2(xx, y), 2.2)); }
}
let latch = new_path();
latch.append(shapes::sliver(shapes::arc_points(vec2(XM - 42, 640), 13.0, 0.5, 2.0 * PI() - 0.1, 20), 3.0));
latch.append(new_circle(vec2(XM - 42, 625), 2.4));
let door_holes = new_path().append(chalk).append(tallies).append(strap_glints.copy()).append(icicles.copy()).append(bank_left.copy()).append(latch);
door_holes.append(shapes::sliver([vec2(XM - 2.0, Y0 + 6.0), vec2(XM - 2.4, (Y0 + Y1) / 2.0), vec2(XM - 2.0, Y1 - 24.0)], 3.0));
let tar = new_canvas();
bg::dark_about(tar, door, door_holes, L, 0.9, band_radii(130.0, 860.0, 12), band_pens(0.36, 0.92, 12), bg::glow([[0.0, "#2c3b46"], [0.45, bg::deep()], [1.0, NIGHT]], L, 860.0), 1.7, UP);
tar.add(straps.copy().erase_inside(strap_glints.copy(), #{ fill_rule: "nonzero" }).hatch(1.5, #{ angle: [0.0], roughness: 0.3 }), inks::fine(NIGHT, 0.9));
for j in 1..6 { let xx = X0 + (XM - X0) * j / 6.0; tar.add(new_line(vec2(xx, Y0 + 2.0), vec2(xx + 0.6, Y1 - 24.0)), inks::fine(NIGHT, 1.3)); }

// ---- through the doorway: the stacked ice, and the block dug out ----

let doorway = bg::rect(XM, Y0, X1, Y1);
let swung = shapes::closed([vec2(X1, Y0), vec2(X1 - 62, Y0 + 28), vec2(X1 - 62, Y1 - 18), vec2(X1, Y1)]);
let block = shapes::closed([G + vec2(-GW + 6, -GH), G + vec2(GW - 4, -GH - 2), G + vec2(GW, -GH + 6), G + vec2(GW + 1, GH - 6), G + vec2(GW - 6, GH), G + vec2(-GW + 4, GH + 1), G + vec2(-GW, GH - 6), G + vec2(-GW - 1, -GH + 6)]);
let top_face = shapes::closed([G + vec2(-GW + 6, -GH), G + vec2(-GW + 22, -GH - 13), G + vec2(GW + 14, -GH - 15), G + vec2(GW - 4, -GH - 2)]);
let side_face = shapes::closed([G + vec2(GW - 4, -GH - 2), G + vec2(GW + 14, -GH - 15), G + vec2(GW + 16, GH - 18), G + vec2(GW + 1, GH - 6), G + vec2(GW, -GH + 6)]);
let lit = new_path().append(block.copy()).append(top_face.copy()).append(side_face.copy());
let joints = new_path();
for r in 0..6 {
	let y = 300.0 + 92.0 * r;
	let x = XM - 50.0 + (if r % 2 == 0 { 0.0 } else { 58.0 }) + 14.0 * chance::either_way(41, r, 1);
	let j = 0;
	while x < X1 - 40.0 {
		let w = 112.0 + 22.0 * chance::either_way(41, r * 20 + j, 2);
		let q = [vec2(x + 6.0, y + 5.0 + 3.0 * chance::either_way(41, r * 20 + j, 3)), vec2(x + w - 6.0, y + 5.0 + 3.0 * chance::either_way(41, r * 20 + j, 4)), vec2(x + w - 6.0, y + 86.0), vec2(x + 6.0, y + 86.0)];
		for e in 0..4 { lit.append(edge_glint(q[e], q[(e + 1) % 4], G, 430.0, 43, r * 80 + j * 4 + e)); }
		joints.append(shapes::closed(q));
		x += w;
		j += 1;
	}
}
// sawdust, the more the nearer the light; the frost growing off the block
for s in 0..900 {
	let p = vec2(XM + (X1 - 62.0 - XM) * chance::of(47, s, 1), Y0 + 20.0 + (Y1 - Y0 - 20.0) * chance::of(47, s, 2));
	let d = (p - G).length();
	if chance::of(47, s, 3) * 360.0 < d { continue; }
	if (p.y > G.y - GH - 16.0 && p.y < G.y + GH + 2.0 && p.x > G.x - GW - 2.0 && p.x < G.x + GW + 18.0) { continue; }
	lit.append(new_circle(p, 1.6 + 0.8 * chance::of(47, s, 4)));
}
let frosts = new_path();
for j in 0..12 {
	let t = j / 12.0;
	let a = 2.0 * PI() * t + 0.2 * chance::either_way(53, j, 1);
	let d = shapes::polar(a);
	let at = G + vec2(d.x * (GW + 6.0), d.y * (GH + 6.0));
	if at.y > G.y + GH { continue; }
	frosts.append(bg::frost_w(at, a, 40.0 + 30.0 * chance::of(53, j, 2), 1, 530 + j, 1.6));
}
lit.append(frosts);
lit.append(shapes::sliver([vec2(X1 - 62.0, Y0 + 30.0), vec2(X1 - 63.0, (Y0 + Y1) / 2.0), vec2(X1 - 62.0, Y1 - 20.0)], 3.2));
lit.append(icicles.copy());
lit.append(swung.copy());
let inside = new_canvas();
bg::dark_about(inside, doorway, lit, G + vec2(0, -10), 0.82, band_radii(110.0, 520.0, 14), band_pens(0.28, 0.92, 14), bg::ice_glow(G, 520.0), 1.7);
inside.add(joints.copy().erase_inside(new_path().append(block.copy()).append(top_face.copy()).append(side_face.copy()).append(swung.copy()), #{ fill_rule: "nonzero" }), inks::fine(NIGHT, 2.2));
// the door swung in: black, its straps in perspective
let swung_holes = new_path().append(icicles.copy());
for f in [0.06, 0.9] {
	let a0 = vec2(X1, Y0 + (Y1 - Y0) * f);
	let a1 = vec2(X1 - 62.0, Y0 + 28.0 + (Y1 - Y0 - 46.0) * f);
	swung_holes.append(edge_glint(a0 + vec2(-4, -6), a1 + vec2(4, -6), G, 520.0, 59, (f * 10.0).to_int()));
}
bg::dark_about(inside, swung, swung_holes, G, 1.0, [300.0], [0.8, 0.95], NIGHT, 1.6, UP - 0.12);

// the block: lit through, darker at its rim; bubbles and the old cracks in
// it; the hair
let ice = new_canvas();
let inner = shapes::closed([G + vec2(-GW + 22, -GH + 18), G + vec2(GW - 20, -GH + 16), G + vec2(GW - 18, GH - 18), G + vec2(-GW + 20, GH - 16)]);
ice.add(block.copy().erase_inside(inner, #{ fill_rule: "nonzero" }).hatch(2.6, #{ angle: [0.05], roughness: 0.4 }), inks::fine(GLACIER, 0.5));
ice.add(side_face.copy().hatch(1.9, #{ angle: [UP + 0.6], roughness: 0.3 }), inks::fine(GLACIER, 0.6));
ice.add(top_face.copy().hatch(3.4, #{ angle: [-0.2], roughness: 0.4 }), inks::fine(SAWDUST, 0.45));
ice.add(block.copy(), inks::detail(GLACIER, 0.8));
ice.add(top_face.copy(), inks::fine(GLACIER, 0.6));
ice.add(side_face.copy(), inks::fine(GLACIER, 0.6));
ice.add(bg::bubbles(inner, new_path(), 26, 1.8, 61), inks::fine(GLACIER, 0.6));
ice.add(bg::cracks(G + vec2(-40, -20), 4, 46.0, 67).erase_outside(block.copy(), #{ fill_rule: "nonzero" }), inks::fine(GLACIER, 0.5));
let lock = hair(G + vec2(GW - 14, -10), PI() + 0.05, 64, 190.0, 71);
lock.erase_outside(inner.copy(), #{ fill_rule: "nonzero" });
ice.add(lock, inks::fine(NIGHT, 0.55));
let thick = hair(G + vec2(GW - 14, -8), PI() + 0.05, 14, 170.0, 73);
thick.erase_outside(inner.copy(), #{ fill_rule: "nonzero" });
ice.add(thick, inks::fine(NIGHT, 1.0));
ice.add(icicle_lines, inks::fine(GLACIER, 0.6));

// ---- the snow: her steps, the lantern, the sawdust she spilt ----

let snow = new_canvas();
let night_snow = bg::rect(40, Y1 + 8, 1160, 1112).hatch(3.6, #{ angle: [0.0], roughness: 0.5 });
let ragged = [];
for j in 0..=40 { ragged.push(vec2(40.0 + 1120.0 * j / 40.0, 1086.0 + 18.0 * chance::of(79, j, 1))); }
night_snow.erase_outside(shapes::closed([vec2(40, Y1 + 8), vec2(1160, Y1 + 8)] + shapes::reversed(ragged)), #{ fill_rule: "nonzero" });
night_snow.erase_inside(shapes::closed(shapes::ellipse_points(L + vec2(0, 6), 150.0, 46.0, 40)), #{ fill_rule: "nonzero" });
night_snow.erase_inside(shapes::closed(shapes::ellipse_points(vec2(790, Y1 + 30), 170.0, 34.0, 40)), #{ fill_rule: "nonzero" });
snow.add(night_snow, inks::fine(GLACIER, 0.32));
snow.add(new_polyline(bank), inks::fine(INK, 0.8));
snow.add(new_polyline(bank_r), inks::fine(INK, 0.8));
snow.add(bg::rect(XM, Y1 - 4, X1, Y1 + 6).hatch(1.6, #{ angle: [0.0] }), inks::fine(INK, 0.8));
// her steps in from the house, and back, running
let step_ink = inks::fine(SHADOW, 0.6);
for j in 0..7 {
	let at = vec2(90.0 + 62.0 * j, 1078.0 - 3.5 * j + (if j % 2 == 0 { 7.0 } else { -7.0 }));
	snow.add(shapes::closed(shapes::ellipse_points(at, 9.0, 3.6, 12)).hatch(1.3, #{ angle: [0.0] }), step_ink);
}
for j in 0..5 {
	let at = vec2(600.0 + 48.0 * j, 1052.0 - 6.0 * j + (if j % 2 == 0 { 6.0 } else { -6.0 }));
	snow.add(shapes::closed(shapes::ellipse_points(at, 9.0, 3.6, 12)).hatch(1.3, #{ angle: [0.0] }), step_ink);
}
for j in 0..4 {
	let at = vec2(150.0 + 118.0 * j, 1098.0 + (if j % 2 == 0 { 5.0 } else { -5.0 }));
	snow.add(shapes::closed(shapes::ellipse_points(at, 12.0, 3.6, 12)).hatch(1.2, #{ angle: [0.1] }), step_ink);
	snow.add(new_line(at + vec2(12, 0), at + vec2(34, -1)), inks::fine(SHADOW, 0.5));
}
for s in 0..70 {
	let p = vec2(700.0 + 200.0 * chance::of(83, s, 1), Y1 + 8.0 + 30.0 * chance::of(83, s, 2) * chance::of(83, s, 3));
	snow.add(new_circle(p, 0.9 + 0.6 * chance::of(83, s, 4)), inks::detail(SAWDUST, 0.9));
}
// a stub of chalk where she dropped it
snow.add(shapes::closed([L + vec2(-68, 30), L + vec2(-52, 26), L + vec2(-51, 31), L + vec2(-67, 35)]), inks::fine(INK, 0.7));
let lamp = new_canvas();
lamp.add(new_circle(L + vec2(0, -66), 7.0), inks::detail(INK, 1.0));
lamp.add(shapes::closed([L + vec2(-13, -46), L + vec2(-5, -59), L + vec2(5, -59), L + vec2(13, -46)]), inks::contour(INK, 1.1));
lamp.add(bg::rect(L.x - 15, L.y - 46, L.x + 15, L.y - 42), inks::detail(INK, 1.0));
lamp.add(bg::rect(L.x - 14, L.y - 42, L.x + 14, L.y + 6), inks::contour(INK, 1.0));
for xx in [-14.0, -5.0, 5.0, 14.0] { lamp.add(new_line(L + vec2(xx, -42), L + vec2(xx, 6)), inks::detail(INK, 0.8)); }
lamp.add(shapes::closed([L + vec2(0, -30), L + vec2(3, -21), L + vec2(3, -16), L + vec2(0, -13), L + vec2(-3, -16), L + vec2(-3, -21)]), inks::detail(INK, 0.8));
lamp.add(bg::rect(L.x - 17, L.y + 6, L.x + 17, L.y + 14).hatch(1.6, #{ angle: [0.0] }), inks::fine(INK, 0.7));
lamp.add(shapes::closed(shapes::ellipse_points(L + vec2(0, 16), 22.0, 4.0, 16)).hatch(1.3, #{ angle: [0.0] }), inks::fine(SHADOW, 0.6));

let words = new_canvas();
words.add(bg::note(story::text("ice_house"), vec2(110, 1140), 980, 26.0));
let ghost = bg::backwards(story::ghost("ice_house"), vec2(660, 1430), 420, 30.0, -0.03);

leaf.figures.add(walls).add(frame).add(tar).add(inside).add(ice).add(roof).add(snow).add(lamp).add(words).add(ghost);
journal_entry.add(bg::page(leaf));
