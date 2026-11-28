// The first night: the Ringhead. A colossus wading out in the bay among
// the masts of the drowned boats, gaunt as a heron, its arms hanging past
// its knees, its fingers stacked with all the lost wedding rings it has
// wed; and for a head a wedding ring as wide as a cart wheel, gold and
// broken, burning like a black sun, its posy round its face (each letter
// moved on by the hour it came), and set in it on claws, as a stone is
// set, the dead moon. Its seven steps up the mud to her are still full of
// water, and in one of them lies a piece of the moon. The word missing
// from the ring broke away with it: the Finder has it. The ring it gave
// her bears a maker's mark in the moon's faces. Her lantern throws the
// mooring posts' shadows across the mud; she throws none.

import "lib/shapes" as shapes;
import "lib/chance" as chance;
import "lib/story" as story;
import "lib/wake" as wake;

seed(211);

let secrets = chain("wake").run();
let cipher = secrets.text("posy.cipher_text");

const W = 1200.0;
const H = 1600.0;
const HORIZON = 1090.0;
const SHORE = 1352.0;
let RING = vec2(770, 350);
const R_OUT = 166.0;
const R_IN = 104.0;
const R_MOON = 80.0;
let YSOLT = vec2(176, 1566);
const K = 1.45;
let LAMP = YSOLT + vec2(-38, -30) * K;

// ---- the sky: night, deeper overhead, a cold glow along the horizon ----

let sky = new_canvas();
wake::wash(sky, wake::rect(-30, -30, W + 30, HORIZON + 16), new_path(), wake::indigo(), #{ w: 42.0 });
wake::wash(sky, wake::rect(-30, -30, W + 30, 640), new_path(), wake::night(), #{ w: 42.0, gap: 24.0, lo: 0.45, hi: 0.75 });
wake::haze(sky, [vec2(-60, HORIZON - 40), vec2(W + 60, HORIZON - 36)], 170.0, wake::teal(), 0.5);
wake::haze(sky, [vec2(-60, HORIZON - 12), vec2(W + 60, HORIZON - 10)], 54.0, wake::glow(), 0.4);
let stars = new_path();
for k in 0..90 {
	let p = vec2(W * chance::of(3, k, 1), 30 + 820 * chance::of(3, k, 2) * chance::of(3, k, 5));
	if (p - RING).length() < R_OUT + 110 { continue; }
	if p.x < 500 && p.y > 200 && p.y < 1060 { continue; }
	stars.append(new_circle(p, if chance::of(3, k, 3) > 0.9 { 1.8 } else { 1.0 }));
}
sky.add(stars, wake::even(wake::cold(), "Ink Pen", 1.6, 0.6, 0.9));

// ---- the far shore ----

let far = new_canvas();
let hills = [vec2(-30, HORIZON + 4)];
for j in 0..=80 {
	let x = -30 + (W + 60) * j / 80.0;
	hills.push(vec2(x, HORIZON - 4 - 8 * (x * 0.012).sin().abs() - 4 * (x * 0.041 + 1.3).sin()));
}
hills.push(vec2(W + 30, HORIZON + 4));
wake::velvet(far, shapes::closed(hills), new_path(), wake::night(), #{ w: 6.0 });

// ---- the water: the bay, the ring's gold broken on it ----

let water = new_canvas();
wake::wash(water, wake::rect(-30, HORIZON + 2, W + 30, SHORE + 24), new_path(), wake::sea(), #{ w: 30.0 });
let ripples = new_path();
let gold_ripples = new_path();
for k in 0..300 {
	let y = HORIZON + 8 + (SHORE - HORIZON - 10) * chance::of(5, k, 1);
	let depth = (y - HORIZON) / (SHORE - HORIZON);
	let x = -20 + (W + 40) * chance::of(5, k, 2);
	let len = 8 + 46 * depth * chance::of(5, k, 3);
	if (x - RING.x).abs() < 44 + 90 * depth && chance::of(5, k, 4) > 0.3 {
		gold_ripples.append(new_line(vec2(x - len, y), vec2(x + len, y + 1)));
	} else {
		ripples.append(new_line(vec2(x - len, y), vec2(x + len, y + 1)));
	}
}
water.add(ripples, wake::tapered(wake::glow(), "Ink Pen", 1.6, 0.2, 0.8));
water.add(gold_ripples, wake::tapered(wake::gold(), "Ink Pen", 2.2, 0.3, 0.95));

// ---- the drowned boats' masts, about his knees ----

// [x at the water, y there, top, lean, size]
let MASTS = [[508.0, 1222.0, 1000.0, -0.04, 1.0], [604.0, 1176.0, 1036.0, 0.06, 0.7], [948.0, 1240.0, 984.0, 0.05, 1.1], [1062.0, 1186.0, 1032.0, -0.07, 0.75], [1150.0, 1212.0, 1010.0, 0.03, 0.9], [396.0, 1150.0, 1050.0, 0.08, 0.5]];
let masts_c = new_canvas();
let masts = new_path();
let rigging = new_path();
let mast_glass = new_path();
for m in MASTS {
	let foot = vec2(m[0], m[1]);
	let top = vec2(m[0] + (m[1] - m[2]) * m[3], m[2]);
	let s = m[4];
	let at = |t| foot + (top - foot) * t;
	masts.append(shapes::shape(shapes::tube([foot, top], [7.0 * s, 3.4 * s])));
	let yard1 = [at.call(0.8) + vec2(-34 * s, 4 * s), at.call(0.82) + vec2(36 * s, -2 * s)];
	let yard2 = [at.call(0.54) + vec2(-24 * s, 6 * s), at.call(0.56) + vec2(28 * s, 2 * s)];
	masts.append(shapes::shape(shapes::tube(yard1, [3.2 * s, 2.4 * s])));
	masts.append(shapes::shape(shapes::tube(yard2, [3.0 * s, 2.2 * s])));
	rigging.append(new_line(top, foot + vec2(64 * s, -6)));
	rigging.append(new_line(yard1[0], foot + vec2(-44 * s, -6)));
	rigging.append(new_polyline(shapes::curve([yard1[1], (yard1[1] + yard2[1]) * 0.5 + vec2(6 * s, 10 * s), yard2[1]], 6)));
	for j in 0..6 {
		let y = m[1] + 12 + j * 15;
		if y > SHORE - 6 { break; }
		mast_glass.append(new_line(vec2(m[0] - 3 + 5 * chance::either_way(9, j, 1), y), vec2(m[0] + 4, y + 6)));
	}
}
wake::velvet(masts_c, masts, new_path(), wake::night(), #{ w: 4.0 });
masts_c.add(rigging, wake::tapered(wake::night(), "Rough Ink", 1.6, 0.4, 0.9));
masts_c.add(mast_glass, wake::tapered(wake::night(), "Rough Ink", 3.0));

// ---- the Ringhead ----

let parts = [];
// neck, long, from the ring's foot to the shoulders
parts.push(shapes::tube([vec2(770, RING.y + R_OUT - 10), vec2(771, 552), vec2(770, 594)], [22.0, 24.0, 46.0]));
// a gaunt trunk: sloped shoulders, the ribs' cage, a waist like a wasp's
parts.push(shapes::tube([vec2(770, 580), vec2(770, 642), vec2(770, 730), vec2(770, 812), vec2(770, 872)], [60.0, 156.0, 126.0, 78.0, 104.0]));
// legs, long as a heron's, knees knotted, wading wide
parts.push(shapes::tube([vec2(746, 858), vec2(734, 950), vec2(722, 1050), vec2(713, 1136), vec2(705, 1222), vec2(698, 1322)], [50.0, 36.0, 29.0, 30.0, 20.0, 16.0]));
parts.push(shapes::tube([vec2(794, 858), vec2(807, 952), vec2(820, 1052), vec2(829, 1138), vec2(836, 1224), vec2(842, 1324)], [50.0, 36.0, 29.0, 30.0, 20.0, 16.0]));
// arms hanging past its knees
parts.push(shapes::tube([vec2(707, 618), vec2(692, 700), vec2(680, 790), vec2(670, 880), vec2(662, 958)], [36.0, 24.0, 21.0, 19.0, 13.0]));
parts.push(shapes::tube([vec2(833, 618), vec2(848, 700), vec2(860, 788), vec2(870, 878), vec2(878, 956)], [36.0, 24.0, 21.0, 19.0, 13.0]));
let body = new_path();
for p in parts { body.append(shapes::shape(p)); }
for j in [vec2(722, 1050), vec2(820, 1052), vec2(680, 790), vec2(860, 788)] { body.append(wake::oval(j, 16.0, 1.15)); }
// hands: long palms, long fingers hanging, each finger stacked with rings
let hands = new_path();
let ringed = new_path();
for hand in [[vec2(662, 958), -1.0], [vec2(878, 956), 1.0]] {
	let wrist = hand[0];
	let side = hand[1];
	hands.append(shapes::shape(shapes::tube([wrist, wrist + vec2(side * 1.0, 18), wrist + vec2(side * 2.0, 38)], [14.0, 21.0, 19.0])));
	let lengths = [92.0, 112.0, 118.0, 100.0];
	for (dx, j) in [-9.0, -3.0, 3.0, 9.0] {
		let root = wrist + vec2(side * 2.0 + dx, 36);
		let len = lengths[j];
		let tip = root + vec2(dx * 1.5 + side * 3.0, len);
		let pts = [root, root + vec2(dx * 0.45, len * 0.36), root + vec2(dx * 1.0 + side * 1.0, len * 0.7), tip];
		hands.append(shapes::shape(shapes::tube(pts, [5.4, 4.8, 4.0, 2.2])));
		let finger = shapes::curve(pts, 10);
		for r in 0..(1 + (j + 1) % 3) {
			let q = finger[5 + r * 7];
			let half = 3.0 - r * 0.3;
			ringed.append(new_polyline(shapes::curve([q + vec2(-half, -1.0), q + vec2(0, 0.7), q + vec2(half, -1.0)], 3)));
		}
	}
	hands.append(shapes::shape(shapes::tube([wrist + vec2(-side * 7, 16), wrist + vec2(-side * 15, 42), wrist + vec2(-side * 17, 66)], [6.0, 4.8, 2.8])));
}
// the light on it: gold from the ring above, cold from the bay behind
let rim = new_canvas();
let lit = body.copy();
lit.translate_by(vec2(0, -10));
rim.add(lit.hatch(1.8, #{ angle: [0.0], fill_rule: "nonzero" }), wake::even(wake::gold(), "Ink Pen", 2.2, 0.6, 0.85));
let cold_side = body.copy();
cold_side.translate_by(vec2(-10, 2));
rim.add(cold_side.hatch(1.8, #{ angle: [1.57], fill_rule: "nonzero" }), wake::even(wake::glow(), "Ink Pen", 2.2, 0.6, 0.85));
let giant = new_canvas();
wake::velvet(giant, body, new_path(), wake::night(), #{ w: 8.0 });
wake::velvet(giant, hands, new_path(), wake::night(), #{ w: 3.2 });
// ribs, sternum and collarbones, faint in the cold light
let ribs = new_path();
for j in 0..6 {
	let y = 630 + j * 21;
	let half = 52 - j * 4;
	ribs.append(new_polyline(shapes::curve([vec2(770 - half, y + 14), vec2(748, y + 2), vec2(768, y - 3)], 6)));
	ribs.append(new_polyline(shapes::curve([vec2(772, y - 3), vec2(792, y + 2), vec2(770 + half, y + 14)], 6)));
}
ribs.append(new_line(vec2(770, 614), vec2(771, 744)));
giant.add(ribs, wake::tapered(wake::teal(), "Ink Pen", 1.5, 0.2, 0.7));
let collar = new_path();
collar.append(new_polyline(shapes::curve([vec2(712, 614), vec2(744, 606), vec2(766, 612)], 6)));
collar.append(new_polyline(shapes::curve([vec2(774, 612), vec2(796, 606), vec2(828, 614)], 6)));
giant.add(collar, wake::tapered(wake::bronze(), "Ink Pen", 1.8, 0.3, 0.8));
giant.add(ringed, wake::even(wake::gold(), "Ink Pen", 1.7, 0.8, 0.95));

// mist on the bay, over his shins and the masts' feet
let mist = new_canvas();
for k in 0..9 {
	let y = 1176 + k * 18 + 8 * chance::either_way(37, k, 1);
	let x0 = -40 + 300 * chance::of(37, k, 2);
	let x1 = W + 40 - 300 * chance::of(37, k, 3);
	mist.add(new_polyline(shapes::curve([vec2(x0, y), vec2((x0 + x1) / 2.0, y - 8), vec2(x1, y + 4)], 10)), wake::even(wake::glow(), "Shroud", 46.0, 0.25, 0.45));
}
wake::haze(mist, [vec2(560, 1300), vec2(980, 1296)], 80.0, wake::teal(), 0.45);

// ---- his head: the ring, broken, its posy round it, the dead moon set in it ----

let words = story::posy().split(" ");
// slots round the ring, clockwise from the star: each word's letters, a
// dot between words
let slots = [];
slots.push(["*", 15.0, -1]);
for (w, i) in words {
	if i > 0 { slots.push([".", 7.0, -1]); }
	for ch in w.chars() { slots.push([ch.to_string(), 16.5, i]); }
}
let total = 0.0;
for s in slots { total += s[1]; }
let a = 0.54;
let placed = [];
let gap_from = 0.0;
let gap_to = 0.0;
for s in slots {
	let span = s[1] / total * 2.0 * PI();
	if s[2] == story::posy_gap() && gap_from == 0.0 { gap_from = a - 0.04; }
	if s[2] == story::posy_gap() { gap_to = a + span + 0.04; }
	placed.push([s[0], a + span / 2.0, s[2]]);
	a += span;
}
// the break: a jagged wedge where the lost word was
let wedge = [RING + shapes::polar((gap_from + gap_to) / 2.0) * (R_IN - 30)];
for j in 0..=8 {
	let r = R_IN - 12 + (R_OUT - R_IN + 30) * j / 8.0;
	wedge.push(RING + shapes::polar(gap_from + 0.03 * chance::either_way(13, j, 1)) * r);
}
for j in 0..=8 {
	let r = R_IN - 12 + (R_OUT - R_IN + 30) * (8 - j) / 8.0;
	wedge.push(RING + shapes::polar(gap_to + 0.03 * chance::either_way(17, j, 1)) * r);
}
let wedge_shape = shapes::closed(wedge);
let head = new_canvas();
// it burns like a black sun: a corona of gold, the dead moon its heart
wake::halo(head, RING, R_OUT * 0.95, R_OUT * 1.8, 6, wake::gilt(), 1.0, #{ strength: 0.3 });
let rays = new_path();
for k in 0..120 {
	let ang = k * 2.0 * PI() / 120.0 + 0.02 * chance::either_way(41, k, 1);
	let r0 = R_OUT + 6 + 4 * chance::of(41, k, 2);
	let r1 = R_OUT + 24 + 70 * chance::of(41, k, 3) * chance::of(41, k, 4);
	let bend = 0.06 * chance::either_way(41, k, 5);
	rays.append(new_polyline(shapes::curve([RING + shapes::polar(ang) * r0, RING + shapes::polar(ang + bend * 0.5) * ((r0 + r1) / 2.0), RING + shapes::polar(ang + bend) * r1], 4)));
}
head.add(rays, wake::tapered(wake::gold(), "Feathered Ink", 1.8, 0.2, 0.8));
wake::dead_moon(head, RING, R_MOON, #{ wound_angle: 2.3 });
// the band, gold leaf over a gold ground, the break cut out of it
let band = shapes::ring(RING, R_IN, R_OUT);
let ground = band.hatch(1.7, #{ angle: [0.3], roughness: 0.5 });
ground.erase_inside(wedge_shape);
head.add(ground, wake::even(wake::gold(), "Ink Pen", 2.4, 0.8, 0.95));
let leaf = band.hatch(5.0, #{ angle: [0.9], roughness: 1.6 });
leaf.erase_inside(wedge_shape);
head.add(leaf, wake::even(wake::gilt(), "Gilt", 6.0, 0.6, 0.85));
// claws from the band's inner edge, gripping the moon as a stone is held
let claws = new_path();
let beads = new_path();
for j in 0..6 {
	let ang = 0.2 + j * PI() / 3.0;
	if ang > gap_from - 0.25 && ang < gap_to + 0.25 { continue; }
	let base = RING + shapes::polar(ang) * (R_IN - 2);
	let mid = RING + shapes::polar(ang + 0.04) * (R_MOON + 12);
	let tip = RING + shapes::polar(ang + 0.12) * (R_MOON - 8);
	claws.append(shapes::shape(shapes::tube([base, mid, tip], [20.0, 11.0, 3.0])));
	beads.append(new_circle(RING + shapes::polar(ang) * (R_IN + 2), 5.0));
}
head.add(claws.hatch(1.5, #{ angle: [0.6] }), wake::even(wake::gold(), "Ink Pen", 2.2, 0.8, 0.95));
head.add(claws, wake::even("#3a2408", "Ink Pen", 1.4, 0.6, 0.9));
head.add(beads, wake::even("#3a2408", "Ink Pen", 1.4, 0.6, 0.9));
let rims = new_path();
for r in [R_IN, R_OUT] { rims.append(new_circle(RING, r)); }
rims.erase_inside(wedge_shape);
head.add(rims, wake::even("#3a2408", "Rough Ink", 2.0, 0.6, 0.9));
let fillets = new_path();
for r in [R_IN + 9.0, R_OUT - 9.0] { fillets.append(new_circle(RING, r)); }
fillets.erase_inside(wedge_shape);
head.add(fillets, wake::even("#3a2408", "Ink Pen", 0.9, 0.5, 0.8));
// the broken ends
let ends = new_path();
ends.append(new_polyline(shapes::steps(7, |j| RING + shapes::polar(gap_from + 0.03 * chance::either_way(13, j + 1, 1)) * (R_IN + (R_OUT - R_IN) * j / 7.0))));
ends.append(new_polyline(shapes::steps(7, |j| RING + shapes::polar(gap_to + 0.03 * chance::either_way(17, j + 1, 1)) * (R_IN + (R_OUT - R_IN) * j / 7.0))));
head.add(ends, wake::even("#3a2408", "Rough Ink", 2.4));
// the posy, engraved, its letters the cipher's in order
let engraved = #{ style: wake::even("#1c1006", "Ink Pen", 1.9, 0.85, 0.95), type: new_type_style(glyphset("plain"), 23.0) };
let ci = 0;
let rt = (R_IN + R_OUT) / 2.0;
for p in placed {
	let at = RING + shapes::polar(p[1]) * rt;
	let turn = p[1] + PI() / 2.0;
	if p[0] == "*" {
		let star = new_path();
		for q in 0..4 { star.append(new_line(at + shapes::polar(turn + q * PI() / 4.0) * 8.0, at - shapes::polar(turn + q * PI() / 4.0) * 8.0)); }
		head.add(star, wake::even("#1c1006", "Ink Pen", 2.0));
		continue;
	}
	if p[0] == "." {
		if p[1] > gap_from && p[1] < gap_to { continue; }
		head.add(new_circle(at, 2.0), wake::even("#1c1006", "Ink Pen", 2.6));
		continue;
	}
	let ch = cipher.sub_string(ci, 1);
	ci += 1;
	if p[2] == story::posy_gap() { continue; }
	head.add(write_at(ch, at, engraved + #{ turn: turn }));
}
// embers off the ring
wake::sparks(head, [540, 100, 1010, 590], 40, wake::gold(), 2.2, 29, wake::disc(RING, R_OUT + 40));
wake::sparks(head, [520, 120, 1030, 620], 26, wake::glow(), 1.6, 31, wake::disc(RING, R_OUT + 40));

// ---- the mud: low water, wet, her lantern's gold on it ----

let mud = new_canvas();
let edge = [];
for j in 0..=60 {
	let x = -30 + (W + 60) * j / 60.0;
	edge.push(vec2(x, SHORE + 7 * (x * 0.013 + 0.4).sin() + 4 * (x * 0.031).sin()));
}
let flat = shapes::closed(edge + [vec2(W + 30, H + 30), vec2(-30, H + 30)]);
wake::wash(mud, flat, new_path(), "#101924", #{ w: 36.0 });
wake::wash(mud, wake::rect(-30, SHORE + 120, W + 30, H + 30), new_path(), wake::night(), #{ w: 36.0, gap: 26.0, lo: 0.4, hi: 0.7 });
let sheen = new_path();
for k in 0..44 {
	let y = SHORE + 12 + 230 * chance::of(7, k, 1) * chance::of(7, k, 4);
	let x = -20 + (W + 40) * chance::of(7, k, 2);
	let len = 26 + 110 * chance::of(7, k, 3);
	sheen.append(new_line(vec2(x - len, y), vec2(x + len, y + 2)));
}
mud.add(sheen, wake::tapered(wake::teal(), "Ink Pen", 2.0, 0.15, 0.7));
wake::halo(mud, LAMP + vec2(0, 44), 26.0, 210.0, 6, wake::gold(), 0.3, #{ strength: 0.42 });

// ---- his seven steps up the mud to her, full of water; a piece of her ----

// Each print drawn on the ground and seen low: along is the way he walked
// (to her), across the other way, and the ground's depth squashed.
let along = vec2(-0.546, 0.838);
let across = vec2(0.838, 0.546);
let sq = 0.34;
let ground = |c0, len, u, v| { let g = (along * u + across * v) * len; c0 + vec2(g.x, g.y * sq) };
// [centre, length, which foot]
let STEPS = [[vec2(748, 1372), 44.0, 1.0], [vec2(700, 1388), 52.0, -1.0], [vec2(648, 1408), 62.0, 1.0], [vec2(584, 1434), 74.0, -1.0], [vec2(522, 1466), 88.0, 1.0], [vec2(448, 1504), 104.0, -1.0], [vec2(366, 1554), 124.0, 1.0]];
let SOLE = [[-0.5, 0.0], [-0.46, 0.12], [-0.3, 0.14], [-0.06, 0.12], [0.14, 0.16], [0.3, 0.19], [0.39, 0.11], [0.41, -0.02], [0.37, -0.14], [0.2, -0.18], [0.0, -0.15], [-0.25, -0.12], [-0.45, -0.11]];
let steps_c = new_canvas();
let hollows = new_path();
let pools = new_path();
let lips = new_path();
let glints = new_path();
for st in STEPS {
	let len = st[1];
	let foot = st[2];
	let c0 = ground.call(st[0], len, 0.0, 0.26 * foot);
	let sole = shapes::loop_curve(SOLE.map(|uv| ground.call(c0, len, uv[0], uv[1] * foot)), 5);
	hollows.append(shapes::closed(sole));
	for t in 0..5 {
		let v = (-0.15 + t * 0.075) * foot;
		let r = 0.06 - t * 0.005 + if t == 0 { 0.014 } else { 0.0 };
		let toe = shapes::ellipse_points(vec2(0, 0), 1.0, 1.0, 16).map(|p| ground.call(c0, len, 0.54 - (t - 2).abs() * 0.02 + p.x * r * 1.2, v + p.y * r));
		hollows.append(shapes::closed(toe));
		let tc = (toe[0] + toe[8]) * 0.5;
		pools.append(shapes::closed(toe.map(|p| tc + (p - tc) * 0.7)));
	}
	let inner = shapes::loop_curve(SOLE.map(|uv| ground.call(c0, len, uv[0] * 0.8 + 0.01, uv[1] * foot * 0.72)), 5);
	pools.append(shapes::closed(inner));
	lips.append(new_polyline(shapes::curve([ground.call(c0, len, -0.44, -0.16 * foot), ground.call(c0, len, -0.1, -0.2 * foot), ground.call(c0, len, 0.25, -0.24 * foot)], 6)));
	glints.append(new_line(ground.call(c0, len, -0.2, 0.02), ground.call(c0, len, 0.1, -0.04)));
}
wake::velvet(steps_c, hollows, new_path(), wake::night(), #{ w: 5.0 });
steps_c.add(pools.hatch(2.6, #{ angle: [0.02] }), wake::tapered(wake::teal(), "Ink Pen", 1.6, 0.3, 0.75));
steps_c.add(pools, wake::even(wake::glow(), "Smooth Watercolor", 5.0, 0.35, 0.6));
steps_c.add(glints, wake::tapered(wake::gold(), "Ink Pen", 2.2, 0.3, 0.9));
steps_c.add(lips, wake::tapered(wake::bronze(), "Ink Pen", 2.0, 0.2, 0.8));
let piece = wake::shard(story::shard_of("ringhead"), ground.call(STEPS[3][0], STEPS[3][1], 0.0, -0.26) + vec2(2, -6), 46.0, 0.35, story::piece_letter("ringhead"));
steps_c.add(piece.canvas);

// ---- the quay's posts, their shadows thrown by her lantern ----

let posts = new_canvas();
let POSTS = [[vec2(58, 1500), 104.0], [vec2(300, 1450), 76.0]];
let wood = new_path();
let shadows = new_path();
let light_on = LAMP + vec2(0, 44);
for pst in POSTS {
	let foot = pst[0];
	let tall = pst[1];
	wood.append(shapes::closed(shapes::loop_curve([foot + vec2(-8, 0), foot + vec2(-7, -tall * 0.5), foot + vec2(-8, -tall + 5), foot + vec2(-3, -tall - 3), foot + vec2(4, -tall - 2), foot + vec2(8, -tall + 4), foot + vec2(7, -tall * 0.5), foot + vec2(8, 1)], 5)));
	let d = foot - light_on;
	let g = vec2(d.x, d.y / 0.34).normalized();
	let away = vec2(g.x, g.y * 0.34).normalized();
	let side = vec2(-away.y, away.x);
	let len = tall * 2.0;
	for k in 0..6 {
		let t0 = k / 6.0;
		let t1 = (k + 1) / 6.0;
		let wide = 14.0 + 12.0 * t0;
		posts.add(new_line(foot + away * (len * t0 + 2), foot + away * (len * t1)), new_style(new_brush_style(wake::night(), "Airbrush", wide, #{ min_pressure: 0.85 * (1.0 - t0 * 0.8), max_pressure: 0.95 * (1.0 - t0 * 0.8), pressure_profile: "constant" }), new_handwriting_style()));
	}
	shadows.append(shapes::closed([foot + side * 6.0, foot - side * 6.0, foot + away * len * 0.3 - side * 8.0, foot + away * len * 0.3 + side * 8.0]));
}
wake::ruled(posts, shadows, new_path(), wake::night(), 2.6, 2.2, 0.05);
wake::velvet(posts, wood, new_path(), "#140f0c", #{ w: 4.0 });
let wood_lit = new_path();
let bands = new_path();
for pst in POSTS {
	let toward = if pst[0].x < light_on.x { 6.0 } else { -6.0 };
	wood_lit.append(new_line(pst[0] + vec2(toward, -3), pst[0] + vec2(toward, -pst[1] + 6)));
	wood_lit.append(new_line(pst[0] + vec2(toward * 0.6, -6), pst[0] + vec2(toward * 0.6, -pst[1] + 10)));
	bands.append(new_polyline(shapes::curve([pst[0] + vec2(-8, -pst[1] * 0.62), pst[0] + vec2(0, -pst[1] * 0.62 + 3), pst[0] + vec2(8, -pst[1] * 0.62)], 4)));
	bands.append(new_polyline(shapes::curve([pst[0] + vec2(-8, -pst[1] * 0.62 + 6), pst[0] + vec2(0, -pst[1] * 0.62 + 9), pst[0] + vec2(8, -pst[1] * 0.62 + 6)], 4)));
}
posts.add(bands, wake::even(wake::bronze(), "Ink Pen", 1.8, 0.6, 0.9));
posts.add(wood_lit, wake::tapered(wake::bronze(), "Rough Ink", 2.4, 0.4, 0.9));
let rope = new_path();
rope.append(new_polyline(shapes::curve([POSTS[0][0] + vec2(6, -62), POSTS[0][0] + vec2(-26, -30), POSTS[0][0] + vec2(-70, -4)], 8)));
posts.add(rope, wake::tapered(wake::bronze(), "Twisted Cord", 4.0, 0.5, 0.9));

// ---- Ysolt, small, her lantern low, his ring held up; she throws nothing ----

let her = new_canvas();
let f = YSOLT;
let at = |x, y| f + vec2(x, y) * K;
let dress = shapes::closed(shapes::loop_curve([at.call(-8, -86), at.call(8, -86), at.call(9, -64), at.call(16, -30), at.call(25, -2), at.call(0, 2), at.call(-27, 0), at.call(-17, -30), at.call(-9, -64)], 6));
let hair = shapes::closed(shapes::loop_curve([at.call(-8, -104), at.call(5, -106), at.call(9, -96), at.call(6, -86), at.call(1, -70), at.call(-5, -54), at.call(-11, -64), at.call(-11, -86)], 6));
let her_head = wake::oval(at.call(1, -96), 8.0 * K, 1.2);
let low_arm = shapes::shape(shapes::tube([at.call(-7, -82), at.call(-19, -64), at.call(-35, -46)], [6.0 * K, 5.0 * K, 4.0 * K]));
let high_arm = shapes::shape(shapes::tube([at.call(7, -82), at.call(19, -92), at.call(25, -110)], [6.0 * K, 5.0 * K, 3.8 * K]));
wake::velvet(her, new_path().append(dress).append(hair).append(her_head).append(low_arm).append(high_arm), new_path(), wake::night(), #{ w: 3.6 });
let her_lit = new_path();
her_lit.append(new_polyline(shapes::curve([at.call(-17, -30), at.call(-27, -1)], 4)));
her_lit.append(new_polyline(shapes::curve([at.call(-9, -64), at.call(-17, -30)], 4)));
her_lit.append(new_polyline(shapes::curve([at.call(-11, -86), at.call(-11, -64), at.call(-5, -54)], 4)));
her.add(her_lit, wake::tapered(wake::gold(), "Ink Pen", 1.8, 0.3, 0.85));
let strands = new_path();
for j in 0..5 { strands.append(new_polyline(shapes::curve([at.call(-6 + j * 2, -102), at.call(-8 + j * 2.5, -84), at.call(-6 + j * 1.6, -62)], 5))); }
her.add(strands, wake::tapered(wake::bronze(), "Strands", 1.4, 0.3, 0.7));
wake::halo(her, LAMP, 4.0, 46.0, 4, wake::gold(), 1.0, #{ strength: 0.75 });
her.add(new_rectangle(LAMP, 10.0, 14.0), wake::even(wake::gold(), "Ink Pen", 2.6));
her.add(new_line(LAMP + vec2(0, -7), at.call(-36, -45)), wake::even(wake::night(), "Ink Pen", 1.4));
let held = at.call(26, -116);
wake::halo(her, held, 2.0, 10.0, 2, wake::gold(), 1.0, #{ strength: 0.4 });
her.add(new_circle(held, 3.2), wake::even(wake::gold(), "Ink Pen", 1.6));

// ---- her writing: the heading, her notes, the ring and its mark ----

let words_c = new_canvas();
words_c.add(wake::heading(story::night("ringhead"), story::name("ringhead"), vec2(80, 96)));
words_c.add(wake::notes(story::text("ringhead"), story::song("ringhead"), vec2(74, 248), 400, 25.0));
// the ring he gave her, drawn large, and the mark inside it copied out
let sketch = new_canvas();
let RS = vec2(150, 940);
sketch.add(wake::oval(RS, 48.0, 0.42), wake::tapered(wake::gold(), "Iron Gall Quill", 2.4, 0.5, 0.9));
sketch.add(wake::oval(RS + vec2(0, 3), 38.0, 0.34), wake::tapered(wake::gold(), "Iron Gall Quill", 1.9, 0.5, 0.9));
sketch.add(new_polyline(shapes::curve([RS + vec2(46, 10), RS + vec2(70, 40), RS + vec2(80, 64)], 6)), wake::tapered(wake::gold(), "Iron Gall Quill", 1.4, 0.3, 0.8));
let mark = story::moon_digits(story::halo_key());
let MX = vec2(70, 1030);
let moons = new_canvas();
for (d, i) in mark { wake::moon_face(moons, MX + vec2(26 + i * 35 + (i / 2) * 14, 0), 15.0, d, wake::gold()); }
sketch.add(new_rectangle(MX + vec2(26 + 4.5 * 35 + 28, 0), 9.0 * 35 + 4 * 14 + 52.0, 48.0), wake::tapered(wake::gold(), "Iron Gall Quill", 1.6, 0.5, 0.9));
sketch.add(moons);

// ---- the page's number, in the moon's faces ----

let folio = wake::folio(story::page_number("ringhead"), vec2(1128, 68));

let page = new_page(#{ name: "ringhead", size: vec2(W, H) });
let all = new_canvas();
all.add(sky).add(far).add(water).add(rim).add(giant).add(masts_c).add(mist).add(head).add(mud).add(steps_c).add(posts).add(her).add(words_c).add(sketch).add(folio);
page.add(all);
journal_entry.add(page);
