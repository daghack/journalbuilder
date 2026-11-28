// II, the Drowned: her face, eyes shut, going down through the water with
// the moon's light coming after her, her hair spread up toward it, her red
// scarf at her throat. Six threads come down to her from the surface and
// over her face, and on each, below her, its knots: her name, a thread to
// a letter, a knot for A (the gate's key, by the angel's hint).

import "lib/inks" as inks;
import "lib/chance" as chance;
import "lib/shapes" as shapes;
import "lib/leaves" as leaves;
import "lib/engraving" as engraving;
import "lib/story" as story;
import "lib/undertide" as ut;

const INK = ut::ink();
const TEAL = ut::teal();
const SEA = ut::sea();
const BLOOD = ut::blood();
seed(2201);

let leaf = ut::leaf("drowned", 22);
ut::card(leaf, "II", "THE DROWNED");
let B = ut::card_box();

// Her face's frame: face units (x right, y down, a unit her face's
// height) to the page.
let F = vec2(600, 700);
let H = 500.0;
let TURN = -0.16;
let fp = |x, y| F + (vec2(x, y) * H).rotated(TURN);

// ---- her hair, spread up through the water ----

let hair = new_path();
let shine = new_path();
// The back of her head.
hair.append(shapes::closed(shapes::ellipse_points(fp.call(0.0, -0.1), H * 0.5, H * 0.58, 40).map(|q| fp.call(0.0, -0.1) + (q - fp.call(0.0, -0.1)).rotated(TURN))));
// Locks: each leaves her head round its crown and sides and goes up and
// out in long slow waves, as hair does under water, broad at the root,
// so they close into one dark cloud about her and part only at the ends.
for k in 0..24 {
	let u = k / 23.0;
	let a = -PI() - 0.1 + (PI() + 0.2) * u;
	let root = fp.call(0.4 * a.cos(), -0.1 + 0.46 * a.sin());
	let out = shapes::polar(a).rotated(TURN);
	let reach = H * (0.62 + 0.5 * chance::of(22, k, 1)) * (0.8 + 0.4 * (1.0 - (u - 0.5).abs() * 2.0));
	let phase = chance::of(22, k, 2) * 6.0;
	let pts = [];
	for j in 0..=18 {
		let t = j / 18.0;
		let dir = (out + vec2(0, -0.35) * t).normalized();
		let wave = (t * 5.2 + phase).sin() * 0.2 * reach * t;
		pts.push(root + dir * (reach * t) + vec2(-dir.y, dir.x) * wave);
	}
	let w0 = 92.0 + 40.0 * chance::of(22, k, 3);
	hair.append(shapes::shape(shapes::tube(pts, shapes::steps(18, |j| w0 * (1.0 - j / 18.0) ** 1.6 + 2.5))));
	if k % 3 == 0 { shine.append(shapes::sliver(pts.extract(3, 9), 1.6)); }
	// A finer strand or two off it, wandering further.
	let fine_pts = [];
	for j in 0..=14 {
		let t = j / 14.0;
		let dir = (out + vec2(0, -0.2) * t).normalized();
		fine_pts.push(root + dir * (reach * (0.4 + 0.85 * t)) + vec2(-dir.y, dir.x) * ((t * 7.0 + phase + 1.0).sin() * 0.12 * reach));
	}
	hair.append(shapes::shape(shapes::tube(fine_pts, shapes::steps(14, |j| 9.0 * (1.0 - j / 14.0) + 1.5))));
}
// The locks that fall past her cheeks and drift out, framing her face.
for side in [-1.0, 1.0] {
	for k in 0..4 {
		let root = fp.call(side * (0.37 + k * 0.025), -0.22 + k * 0.07);
		let pts = [];
		for j in 0..=12 {
			let t = j / 12.0;
			pts.push(root + vec2(side * ((50.0 + k * 30.0) * t + 34.0 * (t * 4.0 + k).sin() * t), H * (0.5 + k * 0.1) * t - 60.0 * t * t));
		}
		hair.append(shapes::shape(shapes::tube(pts, shapes::steps(12, |j| 30.0 * (1.0 - j / 12.0) + 3.0))));
		shine.append(shapes::sliver(pts.extract(2, 7), 1.6));
	}
}

// ---- her face ----

let face_pts = [[0.0, -0.47], [0.2, -0.45], [0.33, -0.36], [0.39, -0.2], [0.41, -0.03], [0.38, 0.12], [0.3, 0.3], [0.17, 0.43], [0.0, 0.49],
	[-0.17, 0.43], [-0.3, 0.3], [-0.38, 0.12], [-0.41, -0.03], [-0.39, -0.2], [-0.33, -0.36], [-0.2, -0.45]];
let face = shapes::shape(shapes::loop_curve(face_pts.map(|q| fp.call(q[0], q[1])), 6));
// Her neck, going down into the scarf.
let neck = shapes::shape(shapes::loop_curve([fp.call(-0.17, 0.38), fp.call(0.17, 0.38), fp.call(0.19, 0.62), fp.call(0.0, 0.66), fp.call(-0.2, 0.62)], 5));

let features = new_canvas();
// Shut eyes, lashes down.
for side in [-1.0, 1.0] {
	// The shut lid: a low curve, the lashes hanging off it.
	let lid = shapes::curve([fp.call(side * 0.075, -0.045), fp.call(side * 0.13, -0.022), fp.call(side * 0.2, -0.02), fp.call(side * 0.255, -0.05)], 6);
	features.add(new_polyline(lid), inks::contour(INK, 1.6));
	let lashes = new_path();
	for j in 0..9 {
		let t = 0.15 + 0.75 * j / 8.0;
		let q = fp.call(side * (0.075 + 0.18 * t), -0.045 + 0.025 * (t * PI()).sin() + 0.0);
		lashes.append(new_line(q, q + (vec2(side * (0.012 + 0.02 * t), 0.03) * H).rotated(TURN)));
	}
	features.add(lashes, inks::fine(INK, 1.0));
	let brow = shapes::curve([fp.call(side * 0.07, -0.12), fp.call(side * 0.18, -0.155), fp.call(side * 0.29, -0.11)], 8);
	features.add(new_polyline(brow), inks::contour(INK, 1.3));
	// The lid's crease, faint.
	features.add(new_polyline(shapes::curve([fp.call(side * 0.09, -0.07), fp.call(side * 0.17, -0.095), fp.call(side * 0.25, -0.065)], 6)), inks::fine(INK, 0.7));
}
// Her nose: its bridge in shadow, the wings of it, the tip.
features.add(new_polyline(shapes::curve([fp.call(0.045, -0.04), fp.call(0.055, 0.06), fp.call(0.06, 0.15)], 6)), inks::fine(INK, 0.9));
features.add(new_polyline(shapes::curve([fp.call(-0.07, 0.165), fp.call(-0.045, 0.185), fp.call(-0.015, 0.18)], 5)), inks::detail(INK, 1.1));
features.add(new_polyline(shapes::curve([fp.call(0.07, 0.165), fp.call(0.045, 0.185), fp.call(0.015, 0.18)], 5)), inks::detail(INK, 1.1));
// Her mouth, a little open, the last of her breath going up from it.
let lips = shapes::shape(shapes::loop_curve([fp.call(-0.12, 0.282), fp.call(-0.05, 0.255), fp.call(0.0, 0.266), fp.call(0.05, 0.255), fp.call(0.12, 0.282),
	fp.call(0.06, 0.322), fp.call(0.0, 0.332), fp.call(-0.06, 0.322)], 6));
let parting = shapes::sliver([fp.call(-0.1, 0.284), fp.call(0.0, 0.29), fp.call(0.1, 0.284)], 4.0);
engraving::mass(features, lips, parting, BLOOD, 1.1);
features.add(lips, inks::detail(INK, 1.0));
// Shadow down the far side of her face, under her jaw, in her sockets.
let shadow = new_canvas();
shadow.add(engraving::shade(face, 2.6, #{ angle: [TURN + 0.9], roughness: 0.5, lit: vec2(-34, -40) }).erase_inside(lips), inks::fine(TEAL, 0.7));
for side in [-1.0, 1.0] {
	let socket = shapes::closed(shapes::ellipse_points(fp.call(side * 0.165, -0.06), H * 0.12, H * 0.055, 20).map(|q| fp.call(side * 0.165, -0.06) + (q - fp.call(side * 0.165, -0.06)).rotated(TURN)));
	shadow.add(socket.hatch(3.2, #{ angle: [TURN + 0.5], roughness: 0.6 }), inks::fine(TEAL, 0.5));
}

// ---- her scarf ----

// Wound once tight round her throat under her jaw, knotted at the side,
// its two ends trailing away down through the water.
let wrap = shapes::shape(shapes::loop_curve([fp.call(-0.27, 0.42), fp.call(-0.1, 0.5), fp.call(0.12, 0.49), fp.call(0.3, 0.44), fp.call(0.33, 0.55), fp.call(0.12, 0.62), fp.call(-0.1, 0.63), fp.call(-0.28, 0.55)], 6));
let knot = shapes::shape(shapes::loop_curve([fp.call(0.26, 0.42), fp.call(0.4, 0.43), fp.call(0.44, 0.55), fp.call(0.34, 0.62), fp.call(0.25, 0.56)], 6));
let ends = new_path();
let folds = new_path();
for e in 0..2 {
	let pts = [];
	for j in 0..=10 {
		let t = j / 10.0;
		let sway = (t * 4.2 + e * 2.0).sin() * 0.08;
		pts.push(fp.call(0.38 + (0.36 + 0.2 * e) * t + sway, 0.55 + (0.62 - 0.12 * e) * t));
	}
	let widths = shapes::steps(10, |j| (40.0 - 8.0 * e) * (0.7 + 0.45 * (j * 1.1 + e).sin().abs()) * (1.0 - j / 14.0));
	ends.append(shapes::shape(shapes::tube(pts, widths)));
	folds.append(shapes::sliver(shapes::offset(pts.extract(1, 9), 6.0), 2.4));
	folds.append(shapes::sliver(shapes::offset(pts.extract(2, 8), -5.0), 1.6));
}
for k in 0..4 { folds.append(shapes::sliver(shapes::curve([fp.call(-0.22 + k * 0.12, 0.47 + k * 0.004), fp.call(-0.16 + k * 0.12, 0.56), fp.call(-0.12 + k * 0.12, 0.6)], 5), 2.2)); }
let scarf = new_path().append(wrap.copy()).append(knot.copy()).append(ends.copy());

// ---- the threads, and their knots ----

let names = story::quipu();
let CORD = B.py0 + 46.0;
let threads = new_path();
let knots = new_path();
let sinkers = new_path();
let xs = [318.0, 430.0, 540.0, 660.0, 772.0, 884.0];
for (n, k) in names {
	let x0 = xs[k];
	let pts = [];
	for j in 0..=40 {
		let t = j / 40.0;
		let y = CORD + t * (B.py1 - 76.0 - CORD);
		pts.push(vec2(x0 + 14.0 * (t * 5.0 + k * 1.3).sin() + 22.0 * t * (k - 2.5) / 2.5, y));
	}
	threads.append(new_polyline(pts));
	// Its knots, in fives, up from its end.
	let along = new_polyline(pts);
	let total = 40;
	let y_end = B.py1 - 96.0;
	let groups = [];
	let left = n;
	while left > 0 { groups.push(min(5, left)); left -= 5; }
	let y = y_end;
	for g in groups {
		for i in 0..g {
			let t = (y - CORD) / (B.py1 - 76.0 - CORD);
			let p = vec2(x0 + 14.0 * (t * 5.0 + k * 1.3).sin() + 22.0 * t * (k - 2.5) / 2.5, y);
			knots.append(new_ellipse(p, 5.2, 4.0));
			y -= 14.0;
		}
		y -= 16.0;
	}
	let tip = pts[40];
	sinkers.append(shapes::closed([tip + vec2(0, -2), tip + vec2(6, 8), tip + vec2(0, 20), tip + vec2(-6, 8)]));
}
// The cord at the surface they hang from.
let cord = new_polyline(shapes::steps(30, |j| vec2(xs[0] - 40.0 + (xs[5] - xs[0] + 80.0) * j / 30.0, CORD + 6.0 * (j * 0.7).sin())));

// ---- the water, lit from above ----

let water = ut::picture();
let surface = new_path();
for k in 0..16 {
	let x = B.px0 + 30.0 + k * 64.0 + 20.0 * chance::of(23, k, 1);
	surface.append(shapes::sliver([vec2(x, B.py0 + 18 + 8 * chance::of(23, k, 2)), vec2(x + 26, B.py0 + 14), vec2(x + 54, B.py0 + 20)], 3.0));
}
// Shafts of the moon's light coming down through it.
let shafts = new_path();
for k in 0..7 {
	let top = vec2(380.0 + k * 74.0, B.py0);
	let foot = vec2(240.0 + k * 120.0 + 30.0 * chance::of(24, k, 1), B.py1 - 200.0);
	shafts.append(shapes::sliver([top, top + (foot - top) * 0.5, foot], 10.0 + 8.0 * chance::of(24, k, 2)));
}
// Her last breath, rising off her lips.
let bubbles = new_path();
for k in 0..14 {
	let t = k / 13.0;
	let p = fp.call(0.02, 0.27) + vec2(30.0 * (k * 1.9).sin() + 60.0 * t, -t * 560.0 - 40.0);
	bubbles.append(new_circle(p, 3.0 + 9.0 * chance::of(25, k, 1) * (1.0 - t * 0.5)));
}

let figure = new_path().append(hair.copy()).append(face.copy()).append(neck.copy()).append(scarf.copy());
let bare = new_path().append(surface.copy()).append(shafts.copy()).append(figure.copy()).append(bubbles.copy()).append(knots.copy()).append(sinkers.copy()).append(ut::outside());
let depth = ut::glow([[0.0, SEA], [0.35, TEAL], [0.7, ut::indigo()], [1.0, INK]], vec2(600, B.py0 - 120), 1500.0);
let dark = new_canvas();
dark.add(ut::hatched(water, bare, 3.0, 0.04), new_style(new_brush_style(depth, "Ink Pen", 2.2, #{ min_pressure: 0.6, max_pressure: 0.9, pressure_profile: "constant", color_jitter: 0.04 }), inks::hand(1, 0.0, 0.0)));
dark.add(ut::hatched(water, bare.copy().append(new_circle(vec2(600, B.py0), 520)), 3.4, 0.62), new_style(new_brush_style(depth, "Ink Pen", 1.6, #{ min_pressure: 0.55, max_pressure: 0.85, pressure_profile: "constant" }), inks::hand(1, 0.0, 0.0)));
// The shafts' and the surface's edges, faint.
dark.add(shafts.copy().erase_inside(figure), inks::fine(SEA, 0.5));

let hair_ink = new_canvas();
engraving::mass(hair_ink, hair, new_path().append(shine).append(face.copy()).append(neck.copy()).append(scarf.copy()).append(ut::outside()), INK, 1.2);
let skin = new_canvas();
skin.add(face, inks::contour(INK, 1.1));
skin.add(neck.copy().erase_inside(scarf), inks::detail(INK, 1.0));
let cloth = new_canvas();
engraving::mass(cloth, scarf, folds.append(ut::outside()), BLOOD, 1.2);
cloth.add(engraving::shade(ends, 2.4, #{ angle: [0.9], roughness: 0.5, lit: vec2(-10, -12) }), inks::fine(INK, 0.8));
cloth.add(wrap, inks::contour(INK, 1.0));
cloth.add(knot, inks::contour(INK, 1.0));
cloth.add(ends, inks::contour(INK, 1.0));
let lines = new_canvas();
lines.add(threads.erase_inside(ut::outside(), #{ fill_rule: "nonzero" }), inks::detail(SEA, 1.3));
lines.add(threads.copy().erase_outside(figure), inks::detail(TEAL, 1.3));
lines.add(cord, inks::contour(SEA, 1.6));
lines.add(knots, inks::contour(SEA, 1.5));
lines.add(sinkers, inks::contour(SEA, 1.3));
lines.add(bubbles, inks::fine(SEA, 0.9));

leaf.figures.add(dark).add(hair_ink).add(skin).add(shadow).add(features).add(cloth).add(lines);
journal_entry.add(ut::page(leaf));
