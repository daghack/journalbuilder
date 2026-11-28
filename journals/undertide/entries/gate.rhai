// VI, the Gate: a sea-gate cut into the cliff, colossal, its arch of pale
// stones lettered one to a stone, read from the foot of its left side up
// over the point and down the right; in its dark a ring of driftwood
// woven at the water, and pilgrims going out to it along the causeway.
// The letters are an autokey (autokey): her name opens it (the Drowned's
// threads), and then it opens itself, as the Angel says.

import "lib/inks" as inks;
import "lib/chance" as chance;
import "lib/shapes" as shapes;
import "lib/leaves" as leaves;
import "lib/engraving" as engraving;
import "lib/undertide" as ut;

const INK = ut::ink();
const INDIGO = ut::indigo();
const TEAL = ut::teal();
const SEA = ut::sea();
const BLOOD = ut::blood();
seed(6601);

let secrets = chain("undertide").run();
let carved = secrets.text("gate.cipher_text");

let leaf = ut::leaf("gate", 66);
ut::card(leaf, "VI", "THE GATE");
let B = ut::card_box();
let OUT = ut::outside();
let NZ = #{ fill_rule: "nonzero" };

fn limb(pts, widths) { shapes::shape(shapes::tube(pts, widths)) }

// ---- the arch ----

// Two-centred, pointed: each side an arc about a centre on the springing
// line, the left side's on the right and the right side's on the left.
let SPRING = 1060.0;
let L = 250.0;
let R = 950.0;
let MID = (L + R) / 2.0;
let RIN = 630.0;
let ROUT = 712.0;
let CL = vec2(L + RIN, SPRING);
// The point at angle f on the left side's arc of radius rr, or (side -1)
// the right's, mirrored.
fn on_arc(cl, mid, rr, f, sd) {
	let p = cl + vec2(rr * f.cos(), -rr * f.sin());
	if sd > 0.0 { p } else { vec2(2.0 * mid - p.x, p.y) }
}
// How far round the left side's arc of radius rr goes before it meets the
// right's at the point.
fn apex_angle(cl, mid, rr) { ((mid - cl.x) / rr).acos() }
let FIN = apex_angle(CL, MID, RIN);
let FOUT = apex_angle(CL, MID, ROUT);
let N = carved.len() / 2;
let stones = new_path();
let joints = new_path();
let letters = new_canvas();
let shade_lines = new_path();
for sd in [1.0, -1.0] {
	for k in 0..N {
		let fi0 = PI() - k * (PI() - FIN) / N;
		let fi1 = PI() - (k + 1) * (PI() - FIN) / N;
		let fo0 = PI() - k * (PI() - FOUT) / N;
		let fo1 = PI() - (k + 1) * (PI() - FOUT) / N;
		let corners = [on_arc(CL, MID, RIN, fi0, sd), on_arc(CL, MID, ROUT, fo0, sd), on_arc(CL, MID, ROUT, fo1, sd), on_arc(CL, MID, RIN, fi1, sd)];
		let stone = shapes::closed([corners[0]] + shapes::arc_points(vec2(0, 0), 1.0, 0.0, 0.0, 1).map(|q| corners[0]).extract(0, 0)
			+ shapes::steps(4, |j| on_arc(CL, MID, ROUT, fo0 + (fo1 - fo0) * j / 4.0, sd))
			+ shapes::steps(4, |j| on_arc(CL, MID, RIN, fi1 + (fi0 - fi1) * j / 4.0, sd)));
		stones.append(stone);
		joints.append(new_polyline([corners[0], corners[1]]));
		// Its letter, cut with its foot to the arch's inside.
		let idx = if sd > 0.0 { k } else { 2 * N - 1 - k };
		let ch = carved.sub_string(idx, 1);
		let fm = (fi0 + fi1 + fo0 + fo1) / 4.0;
		let at = on_arc(CL, MID, (RIN + ROUT) / 2.0, fm, sd);
		let turn = if sd > 0.0 { PI() / 2.0 - fm } else { -(PI() / 2.0 - fm) };
		letters.add(leaves::centred(ch, at, leaves::figures_hand(30.0, INK)).rotate_around(at, turn));
		// Shadow under its lower joint.
		let low = new_polyline([corners[0], corners[1]]);
		shade_lines.append(shapes::sliver([corners[0] + (corners[3] - corners[0]) * 0.1, (corners[0] + corners[1]) / 2.0 + (corners[3] - corners[0]) * 0.16, corners[1] + (corners[2] - corners[1]) * 0.1], 3.0));
	}
}
// The joint at the point.
joints.append(new_polyline([on_arc(CL, MID, RIN, FIN, 1.0), on_arc(CL, MID, ROUT, FOUT, 1.0)]));
// The band of the arch, whole: outside its extrados, inside its intrados.
fn arch_band(cl, mid, rin, rout, fin, fout) {
	let pts = [];
	for j in 0..=24 { pts.push(on_arc(cl, mid, rout, PI() - (PI() - fout) * j / 24.0, 1.0)); }
	for j in 0..=24 { pts.push(on_arc(cl, mid, rout, fout + (PI() - fout) * j / 24.0, -1.0)); }
	for j in 0..=24 { pts.push(on_arc(cl, mid, rin, PI() - (PI() - fin) * j / 24.0, -1.0)); }
	for j in 0..=24 { pts.push(on_arc(cl, mid, rin, fin + (PI() - fin) * j / 24.0, 1.0)); }
	shapes::closed(pts)
}
// The inside of an arch of radius rr, down to y.
fn arch_hole(cl, mid, rr, f, y) {
	let pts = [vec2(cl.x - rr, y)];
	for j in 0..=30 { pts.push(on_arc(cl, mid, rr, PI() - (PI() - f) * j / 30.0, 1.0)); }
	for j in 0..=30 { pts.push(on_arc(cl, mid, rr, f + (PI() - f) * j / 30.0, -1.0)); }
	pts.push(vec2(2.0 * mid - (cl.x - rr), y));
	shapes::closed(pts)
}
let WATER = 1250.0;
let band = arch_band(CL, MID, RIN, ROUT, FIN, FOUT);
// The jambs under it, coursed, down to the water.
let jambs = new_path();
let courses = new_path();
for sd in [1.0, -1.0] {
	let x0 = if sd > 0.0 { CL.x - ROUT } else { 2.0 * MID - (CL.x - RIN) };
	let x1 = if sd > 0.0 { CL.x - RIN } else { 2.0 * MID - (CL.x - ROUT) };
	jambs.append(shapes::closed([vec2(x0, SPRING), vec2(x1, SPRING), vec2(x1, WATER + 20.0), vec2(x0, WATER + 20.0)]));
	for k in 0..5 {
		let y = SPRING + 16.0 + k * 38.0;
		courses.append(new_line(vec2(x0, y), vec2(x1, y)));
		let xs = x0 + (x1 - x0) * (if k % 2 == 0 { 0.4 } else { 0.7 });
		courses.append(new_line(vec2(xs, y), vec2(xs, y + 38.0)));
	}
	// the impost at the springing
	courses.append(new_line(vec2(x0 - 8.0, SPRING), vec2(x1 + 8.0, SPRING))).append(new_line(vec2(x0 - 8.0, SPRING + 14.0), vec2(x1 + 8.0, SPRING + 14.0)));
}
let gate = band.copy().append(jambs.copy());
// Two orders stepping in, in shadow, and the dark of the gate itself.
let order1 = arch_band(CL, MID, RIN - 40.0, RIN, apex_angle(CL, MID, RIN - 40.0), FIN);
let order2 = arch_band(CL, MID, RIN - 72.0, RIN - 40.0, apex_angle(CL, MID, RIN - 72.0), apex_angle(CL, MID, RIN - 40.0));
let RDARK = RIN - 72.0;
let dark = arch_hole(CL, MID, RDARK, apex_angle(CL, MID, RDARK), WATER + 20.0);
let inner_jambs = new_path();
for sd in [1.0, -1.0] {
	let xa = if sd > 0.0 { CL.x - RIN } else { 2.0 * MID - (CL.x - RDARK) };
	let xb = if sd > 0.0 { CL.x - RDARK } else { 2.0 * MID - (CL.x - RIN) };
	inner_jambs.append(shapes::closed([vec2(xa, SPRING), vec2(xb, SPRING), vec2(xb, WATER + 20.0), vec2(xa, WATER + 20.0)]));
}

// ---- in the dark: the ring of driftwood ----

let RING = vec2(600, 1086);
let sticks = new_path();
for k in 0..64 {
	let a = 2.0 * PI() * (k + 0.5 * chance::either_way(67, k, 1)) / 64.0;
	let r = 150.0 + 40.0 * chance::of(67, k, 2);
	let at = RING + shapes::polar(a) * r;
	let lean = a + PI() / 2.0 + 0.5 * chance::either_way(67, k, 3);
	let len = 90.0 + 120.0 * chance::of(67, k, 4);
	let way = shapes::polar(lean);
	let w = 3.0 + 4.0 * chance::of(67, k, 5);
	sticks.append(shapes::sliver([at - way * (len / 2.0), at, at + way * (len / 2.0)], w));
}
sticks.erase_outside(dark, NZ);

// ---- the sea and the causeway ----

let sea = shapes::closed([vec2(B.px0 - 20, WATER), vec2(B.px1 + 20, WATER), vec2(B.px1 + 20, B.py1 + 20), vec2(B.px0 - 20, B.py1 + 20)]);
let causeway = shapes::closed([vec2(572, WATER - 2), vec2(628, WATER - 2), vec2(700, B.py1 + 10), vec2(500, B.py1 + 10)]);
let cobbles = new_path();
for k in 0..14 {
	let t = (k + 1.0) / 15.0;
	let y = WATER + (B.py1 - WATER) * t * t * 0.9 + (B.py1 - WATER) * 0.1 * t;
	let hw = 28.0 + 72.0 * ((y - WATER) / (B.py1 - WATER));
	cobbles.append(new_line(vec2(600 - hw, y), vec2(600 + hw, y)));
}
// Pilgrims going out along it, hooded, a lantern among them; the
// nearest lit down one side by the moon.
let pilgrims = new_path();
let rims = new_path();
let lanterns = new_path();
let lantern_glow = new_path();
for (q, k) in [[0.04, -9.0], [0.1, 10.0], [0.18, -10.0], [0.28, 13.0], [0.43, -18.0], [0.86, 46.0]] {
	let t = q[0];
	let y = WATER + 6.0 + (B.py1 - WATER - 6.0) * t;
	let h = 22.0 + 140.0 * t * t;
	let x = 600.0 + q[1] * (0.4 + t);
	let hood = vec2(x + 0.04 * h, y - h);
	let body = shapes::shape(shapes::loop_curve([hood, hood + vec2(0.13 * h, 0.1 * h), hood + vec2(0.15 * h, 0.26 * h), vec2(x + 0.2 * h, y - 0.5 * h), vec2(x + 0.27 * h, y),
		vec2(x - 0.25 * h, y), vec2(x - 0.2 * h, y - 0.5 * h), hood + vec2(-0.14 * h, 0.28 * h), hood + vec2(-0.1 * h, 0.08 * h)], 4));
	pilgrims.append(body);
	if h > 60.0 {
		rims.append(shapes::sliver(shapes::curve([hood + vec2(-0.07 * h, 0.06 * h), hood + vec2(-0.13 * h, 0.26 * h), vec2(x - 0.18 * h, y - 0.5 * h), vec2(x - 0.22 * h, y - 0.05 * h)], 6), max(2.0, 0.025 * h)));
		// and his staff
		pilgrims.append(limb([vec2(x - 0.34 * h, y + 0.02 * h), vec2(x - 0.32 * h, y - 0.6 * h), vec2(x - 0.3 * h, y - 1.15 * h)], [3.6, 3.0, 2.6]));
	}
	// Each but the nearest holds a lantern out before him, into the dark.
	if k < 5 {
		let lamp = vec2(x + 0.3 * h, y - 0.5 * h);
		pilgrims.append(limb([vec2(x + 0.12 * h, y - 0.62 * h), lamp + vec2(0, -0.04 * h)], [max(2.0, 0.05 * h), max(1.4, 0.03 * h)]));
		let lr = max(3.4, 0.07 * h);
		lanterns.append(new_circle(lamp + vec2(0, lr * 0.6), lr));
		lantern_glow.append(shapes::sliver(shapes::arc_points(lamp + vec2(0, lr * 0.6), lr * 2.4, 0.0, 2.0 * PI(), 18), 1.6));
	}
}

// ---- the cliff ----

// Basalt, in columns: each lit down its left edge, cracked across here
// and there; the gate cut through them. Crystals grow out at the water.
let portal = arch_hole(CL, MID, ROUT, FOUT, WATER + 20.0).append(jambs.copy());
let columns = [];
let x = B.px0 - 10.0;
let k = 0;
while x < B.px1 + 10.0 {
	let w = 40.0 + 34.0 * chance::of(68, k, 1);
	// Their tops stepped against the sky, higher toward the gate.
	let near = 1.0 - ((x + w / 2.0 - MID).abs() / 560.0).min(1.0);
	let top = 330.0 - 150.0 * near + 70.0 * chance::either_way(68, k, 5) * (0.4 + 0.6 * (1.0 - near));
	columns.push(#{ x0: x, x1: x + w, k: k, top: top });
	x += w;
	k += 1;
}
let cliff_pts = [vec2(B.px0 - 20, WATER)];
for c in columns {
	cliff_pts.push(vec2(c.x0, c.top + 8.0));
	cliff_pts.push(vec2(c.x0 + (c.x1 - c.x0) * 0.5, c.top));
	cliff_pts.push(vec2(c.x1, c.top + 10.0));
}
cliff_pts.push(vec2(B.px1 + 20, WATER));
let cliff = shapes::closed(cliff_pts);
let edges = new_path();
let cracks = new_path();
let faces = new_path();
let lids = new_path();
for c in columns {
	let lean = 4.0 * chance::either_way(68, c.k, 2);
	edges.append(shapes::sliver([vec2(c.x0 + 2.0, c.top + 10.0), vec2(c.x0 + 2.0 + lean * 0.5, 700.0), vec2(c.x0 + 2.0 + lean, WATER + 4.0)], 3.0));
	faces.append(shapes::closed([vec2(c.x0 + (c.x1 - c.x0) * 0.55, c.top), vec2(c.x1, c.top), vec2(c.x1 + lean, WATER + 4.0), vec2(c.x0 + (c.x1 - c.x0) * 0.55 + lean, WATER + 4.0)]));
	// its top, a facet catching the moon
	lids.append(shapes::closed([vec2(c.x0 + 3.0, c.top + 9.0), vec2(c.x0 + (c.x1 - c.x0) * 0.5, c.top + 2.0), vec2(c.x1 - 3.0, c.top + 10.0), vec2(c.x0 + (c.x1 - c.x0) * 0.5, c.top + 15.0)]));
	let y = c.top + 60.0 + 200.0 * chance::of(68, c.k, 3);
	while y < WATER - 40.0 {
		let tilt = 10.0 * chance::either_way(69, (y * 3.0).to_int() + c.k, 2);
		if chance::of(69, (y * 5.0).to_int() + c.k, 3) > 0.35 {
			cracks.append(shapes::sliver([vec2(c.x0 + 3.0, y), vec2((c.x0 + c.x1) / 2.0, y + tilt * 0.5 + 2.0), vec2(c.x1 - 2.0, y + tilt)], 2.2));
		}
		y += 140.0 + 260.0 * chance::of(69, (y * 7.0).to_int() + c.k, 1);
	}
}
// The sky over them, and the moon.
let MOON = vec2(300, 236);
let moon = new_circle(MOON, 64);
let sky = shapes::closed([vec2(B.px0 - 20, B.py0 - 20), vec2(B.px1 + 20, B.py0 - 20), vec2(B.px1 + 20, 700), vec2(B.px0 - 20, 700)]);
let crystals = new_path();
let facets = new_path();
for (c, k) in [[vec2(150, WATER + 4.0), -0.35, 1.25], [vec2(1050, WATER + 4.0), 0.35, 1.25], [vec2(1092, 760), 0.9, 0.8], [vec2(108, 640), -0.9, 0.8]] {
	for j in 0..7 {
		let way = shapes::polar(-PI() / 2.0 + c[1] + 0.26 * (j - 3.0));
		let foot = c[0] + vec2((j - 3.0) * 11.0, 0).rotated(c[1]);
		let len = c[2] * (70.0 + 70.0 * chance::of(71, k * 10 + j, 1) - (j - 3.0).abs() * 14.0);
		let across = vec2(-way.y, way.x);
		let hw = c[2] * (9.0 + 4.0 * chance::of(71, k * 10 + j, 2));
		crystals.append(shapes::closed([foot - across * hw, foot - across * hw + way * len * 0.76, foot + way * len + across * hw * 0.2, foot + across * hw + way * len * 0.72, foot + across * hw]));
		facets.append(new_polyline([foot - across * hw * 0.3 + way * len * 0.05, foot - across * hw * 0.3 + way * len * 0.75, foot + way * len + across * hw * 0.2]));
	}
}

// ---- the ink ----

let rock = new_canvas();
rock.add(ut::glow_rings(sky, cliff.copy().append(moon.copy()).append(portal.copy()).append(OUT.copy()), MOON, 76.0, 900.0, 3.0, [0.7, 1.1, 1.6, 2.1, 2.6], #{ seed: 6 }));
rock.add(engraving::shade(moon, 2.6, #{ angle: [0.5], roughness: 0.5, lit: vec2(-20, -12) }), inks::fine(TEAL, 0.7));
rock.add(moon, inks::detail(INK, 0.9));
let solid = portal.copy().append(sea.copy()).append(crystals.copy()).append(lids.copy()).append(OUT.copy());
engraving::mass(rock, cliff, solid.copy().append(edges.copy()).append(cracks.copy()), INK, 1.4);
rock.add(ut::hatched(cliff, solid.copy().append(faces.copy()).append(edges.copy()).append(cracks.copy()), 3.0, PI() / 2.0, #{ roughness: 0.8 }), inks::fine(INDIGO, 1.1));
rock.add(lids.hatch(3.0, #{ angle: [0.2], roughness: 0.5 }), inks::fine(TEAL, 0.7));
rock.add(lids.copy(), inks::fine(INK, 0.8));
rock.add(crystals.hatch(3.0, #{ angle: [0.4], roughness: 0.5 }), inks::fine(TEAL, 0.7));
rock.add(facets, inks::fine(SEA, 0.9));
rock.add(crystals.copy().erase_inside(OUT, NZ), inks::detail(INK, 1.0));

let arch = new_canvas();
arch.add(engraving::shade(band, 2.6, #{ angle: [0.6], roughness: 0.6, lit: vec2(-18, -10) }), inks::fine(TEAL, 0.7));
arch.add(engraving::shade(jambs, 2.6, #{ angle: [0.6], roughness: 0.6, lit: vec2(-18, 0) }), inks::fine(TEAL, 0.7));
arch.add(joints, inks::detail(INK, 1.2));
arch.add(courses, inks::detail(INK, 1.0));
arch.add(gate.copy(), inks::contour(INK, 1.5));
arch.add(letters);
// The orders in, in shadow: stone hatched dark, its joints darker.
let order_joints = new_path();
for sd in [1.0, -1.0] {
	for k in 0..N {
		let f = PI() - k * (PI() - FIN) / N;
		order_joints.append(new_polyline([on_arc(CL, MID, RIN - 40.0, f, sd), on_arc(CL, MID, RIN, f, sd)]));
	}
}
arch.add(order1.hatch(2.2, #{ angle: [0.6], roughness: 0.6 }).append(inner_jambs.hatch(2.2, #{ angle: [0.6], roughness: 0.6 })), inks::fine(INDIGO, 1.2));
arch.add(order1.hatch(3.0, #{ angle: [-0.7], roughness: 0.6 }), inks::fine(INK, 0.9));
arch.add(order_joints, inks::detail(INK, 1.1));
arch.add(order1.copy().append(inner_jambs.copy()), inks::detail(INK, 1.0));
engraving::mass(arch, order2, new_path(), INK, 1.5);
engraving::mass(arch, dark, sticks.copy().append(lanterns.copy()).append(lantern_glow.copy()).append(pilgrims.copy()), INK, 1.2);
arch.add(sticks.hatch(2.4, #{ angle: [1.0], roughness: 0.5 }), inks::fine(TEAL, 0.6));
arch.add(sticks, inks::fine(INK, 0.7));

let water = new_canvas();
let glints = new_path();
for k in 0..40 {
	let x = 180.0 + 840.0 * chance::of(70, k, 1);
	let y = WATER + 10.0 + 170.0 * chance::of(70, k, 2);
	let w = 10.0 + 40.0 * chance::of(70, k, 3);
	glints.append(shapes::sliver([vec2(x - w, y), vec2(x, y + 0.5), vec2(x + w, y)], 2.0));
}
engraving::black_water(water, sea, causeway.copy().append(glints.copy()).append(pilgrims.copy()).append(lanterns.copy()).append(lantern_glow.copy()).append(OUT.copy()), INK, #{ gap: 2.4, seed: 6 });
water.add(engraving::shade(causeway, 2.4, #{ angle: [0.2], roughness: 0.8, lit: vec2(0, -8) }).erase_inside(pilgrims, NZ), inks::fine(TEAL, 0.7));
water.add(cobbles.erase_inside(pilgrims, NZ), inks::fine(INK, 0.8));
water.add(causeway.copy().erase_inside(OUT.copy().append(pilgrims.copy()), NZ), inks::detail(INK, 1.0));
engraving::mass(water, pilgrims, lanterns.copy().append(rims.copy()), INK, 1.1);
water.add(lanterns, inks::detail(BLOOD, 1.0));
water.add(lantern_glow.copy().erase_inside(pilgrims, NZ), inks::fine(SEA, 0.6));

leaf.figures.add(rock).add(arch).add(water);
journal_entry.add(ut::page(leaf));
