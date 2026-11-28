// The first page: the night she went out. Luned, the moon, is dead: a
// black disc, and from the wound where her light went out a smoke rises,
// long and short (Morse: FOLLOW MY SONG, the lit letters on every page).
// Everything she kept falls about her: rings, keys, masks, and letters
// never sent, sealed one letter each, read as they fall (GATHER ME: her
// pieces). Her body came down last, glass, and broke in eight: it lies on
// the bier on the drowned quay with eight holes in it, crown to feet, each
// the shape of a piece of the moon a mourner brings (their letters, laid
// in crown to feet, are the dawn's key). Round the bier the clock where
// each gift lies at its hour (the song): II the ribbon, IV the handbell,
// V the spool, VII the ring, VIII the glass eye, IX the mask, XI the
// glove, XII a shadow. The text is the book the Finder's tags count in,
// and it says how she counts: in the moon's faces, two to a letter.

import "lib/shapes" as shapes;
import "lib/chance" as chance;
import "lib/story" as story;
import "lib/wake" as wake;

seed(101);

const W = 1200.0;
const H = 1600.0;
const HORIZON = 1010.0;
let YSOLT = vec2(150, 1502);
const K = 1.8;
let MOON = vec2(800, 330);
const MOON_R = 150.0;
let DAIS = vec2(740, 1272);
const DAIS_R = 292.0;
const GIFT_R = 222.0;
const NUM_R = 262.0;

let secrets = chain("wake").run();
let smoke = secrets.get("smoke.marks").value();
let hour_angle = |h| -PI() / 2.0 + (h % 12) * PI() / 6.0;

// n of x.
fn rep(x, n) { let a = []; for i in 0..n { a.push(x); } a }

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

// A bell's outline about `c`, r its half-width.
fn bell_points(c, r) {
	let half = [vec2(0.0, -1.0), vec2(0.3, -0.98), vec2(0.46, -0.86), vec2(0.52, -0.55), vec2(0.56, -0.15), vec2(0.66, 0.2), vec2(0.86, 0.45), vec2(1.0, 0.6)];
	let pts = [];
	for p in half { pts.push(c + vec2(p.x, p.y) * r); }
	for k in 1..12 { let a = PI() * k / 12.0; pts.push(c + vec2(a.cos(), 0.6 + 0.14 * a.sin()) * r); }
	for j in 0..half.len() { let p = half[half.len() - 1 - j]; pts.push(c + vec2(-p.x, p.y) * r); }
	pts
}

// ---- her body, glass, lying crown to feet on the bier ----

let BODY0 = vec2(524, 1252);
let profile = [
	[6, -4], [0, -22], [8, -40], [22, -50], [32, -50], [40, -56], [42, -49], [46, -48], [54, -42], [60, -34], [70, -28], [88, -30],
	[110, -42], [124, -50], [136, -44], [152, -34], [180, -30], [206, -33], [236, -34], [262, -30], [306, -34], [346, -24], [372, -20],
	[380, -30], [388, -42], [394, -38], [396, -30], [394, -6], [390, 0], [340, 0], [300, 2], [250, 2], [220, 4], [160, 2], [96, 0], [70, -4], [30, -2],
];
let body_loop = profile.map(|q| BODY0 + vec2(q[0] * 1.1, q[1] * 1.7));
let body = shapes::closed(shapes::loop_curve(body_loop, 3));
let body_at = |g| shapes::closed(shapes::offset(shapes::loop_curve(body_loop, 3), -g));
// the holes, crown to feet, each a piece's shape
let hole_at = [[14, -26], [36, -34], [76, -16], [122, -28], [204, -17], [244, -17], [306, -17], [384, -16]].map(|q| BODY0 + vec2(q[0] * 1.1, q[1] * 1.7));
let HOLE = 28.0;

let bare_at = |g| body_at.call(g);

// ---- the night ----

let sky = new_canvas();
wake::wash_bare(sky, wake::rect(-30, -30, W + 30, HORIZON + 16), new_path(), bare_at, wake::indigo(), #{ w: 42.0 });
wake::wash_bare(sky, wake::rect(-30, -30, W + 30, 700), new_path(), bare_at, wake::night(), #{ w: 42.0, gap: 24.0, lo: 0.45, hi: 0.75 });
let stars = new_path();
for k in 0..150 {
	let p = vec2(W * chance::of(4, k, 1), 20 + 980 * chance::of(4, k, 2) * chance::of(4, k, 5));
	if p.x < 430 && p.y > 200 { continue; }
	if (p - MOON).length() < MOON_R * 1.6 { continue; }
	stars.append(new_circle(p, if chance::of(4, k, 3) > 0.9 { 1.8 } else { 1.0 }));
}
sky.add(stars, wake::even(wake::cold(), "Ink Pen", 1.6, 0.6, 0.9));
let moon = wake::dead_moon(sky, MOON, MOON_R, #{ wound_angle: -0.9 });

let water = new_canvas();
wake::wash_bare(water, wake::rect(-30, HORIZON + 2, W + 30, H + 30), new_path(), bare_at, wake::sea(), #{ w: 32.0 });
wake::wash(water, wake::rect(-30, 1420, W + 30, H + 30), new_path(), wake::night(), #{ w: 32.0, gap: 24.0, lo: 0.35, hi: 0.6 });
let ripples = new_path();
for k in 0..240 {
	let y = HORIZON + 6 + (H - HORIZON) * chance::of(6, k, 1);
	let depth = (y - HORIZON) / (H - HORIZON);
	let x = -20 + (W + 40) * chance::of(6, k, 2);
	let len = 8 + 50 * depth * chance::of(6, k, 3);
	ripples.append(new_line(vec2(x - len, y), vec2(x + len, y + 1)));
}
ripples.erase_inside(wake::disc(DAIS, DAIS_R + 4.0), #{ fill_rule: "nonzero" });
water.add(ripples, wake::tapered(wake::glow(), "Ink Pen", 1.4, 0.2, 0.8));
// her light on the water, a road to nowhere now
let road = new_path();
for k in 0..26 {
	let y = HORIZON + 10 + k * 15.0;
	let half = 14.0 + k * 3.0;
	road.append(new_line(vec2(800 - half * (0.6 + 0.4 * chance::of(8, k, 1)), y), vec2(800 + half * (0.6 + 0.4 * chance::of(8, k, 2)), y + 1)));
}
road.erase_inside(wake::disc(DAIS, DAIS_R + 4.0), #{ fill_rule: "nonzero" });
water.add(road, wake::tapered(wake::teal(), "Ink Pen", 1.0, 0.2, 0.6));

// ---- the smoke from her wound: a short puff a dot, a long one a dash ----

let smoke_c = new_canvas();
let path = shapes::curve([moon.wound, moon.wound + vec2(34, -60), vec2(940, 150), vec2(1030, 118), vec2(1110, 136), vec2(1156, 210), vec2(1140, 310), vec2(1104, 400), vec2(1112, 500), vec2(1146, 600), vec2(1132, 700), vec2(1100, 790), vec2(1114, 890), vec2(1140, 960)], 10);
let acc = walk(path);
let units = 0.0;
let zeros = 0;
for m in smoke { if m == 0 { units += if zeros == 0 { 2.0 } else { 3.0 }; zeros += 1; } else { units += if m == 1 { 2.0 } else { 4.4 }; zeros = 0; } }
let u = acc[acc.len() - 1] * 0.95 / units;
wake::haze(smoke_c, path, 26.0, wake::glow(), 0.1);
let puffs = new_path();
let s = u * 0.6;
zeros = 0;
for m in smoke {
	if m == 0 { s += if zeros == 0 { 2.0 * u } else { 3.0 * u }; zeros += 1; continue; }
	zeros = 0;
	let len = if m == 1 { u * 1.0 } else { u * 3.4 };
	let mid = at_dist(path, acc, s + len / 2.0);
	if m == 1 { puffs.append(wake::disc(mid[0], u * 0.5)); } else { puffs.append(wake::oval(mid[0], len * 0.5, 0.26).rotate_around(mid[0], mid[1].angle())); }
	s += len + u;
}
smoke_c.add(puffs.hatch(1.4, #{ angle: [0.5] }), wake::even(wake::song(), "Ink Pen", 1.1, 0.85, 0.95));
smoke_c.add(puffs, wake::even(wake::glow(), "Ink Pen", 0.5, 0.6, 0.85));

// ---- everything she kept, falling ----

let fall = new_canvas();
// the letters never sent, each sealed with a letter: read as they fall
let sealed = story::falling_words();
sealed.replace(" ", "");
let env_at = [vec2(500, 150), vec2(560, 286), vec2(498, 420), vec2(586, 548), vec2(520, 676), vec2(640, 748), vec2(770, 820), vec2(900, 874)];
let env_paper = new_path();
let env_lines = new_path();
for (at, i) in env_at {
	let turn = 0.5 * (chance::of(61, i, 1) - 0.5);
	let r = new_rectangle(at, 54.0, 36.0).rotate_around(at, turn);
	env_paper.append(r);
	let tl = at + vec2(-27, -18).rotated(turn);
	let tr = at + vec2(27, -18).rotated(turn);
	env_lines.append(new_polyline([tl, at + vec2(0, 2).rotated(turn), tr]));
	// a drift line where it fell from
	env_lines.append(new_polyline(shapes::curve([at + vec2(-8, -26), at + vec2(-18, -52), at + vec2(-10, -80)], 4)));
}
wake::velvet(fall, env_paper, new_path(), wake::bone(), #{ w: 3.0 });
fall.add(env_paper, wake::even("#2b343a", "Ink Pen", 0.5, 0.6, 0.85));
fall.add(env_lines, wake::tapered("#2b343a", "Ink Pen", 0.5, 0.4, 0.8));
for (at, i) in env_at {
	let seal = wake::disc(at + vec2(0, 3), 13.0);
	wake::gold_leaf(fall, seal, #{ leaf: 0.0, edge: 0.8 });
	fall.add(write_at(sealed.sub_string(i, 1), at + vec2(0, 4), #{ style: wake::even(wake::card_ink(), "Ink Pen", 1.1, 0.85, 0.95), type: new_type_style(glyphset("plain"), 17.0) }));
}
// rings, keys and faces
let rings = new_path();
let keys = new_path();
let masks = new_path();
let mask_holes = new_path();
let things = [[vec2(640, 110), 0], [vec2(1000, 470), 0], [vec2(470, 560), 1], [vec2(980, 620), 2], [vec2(700, 640), 1], [vec2(1010, 790), 0], [vec2(560, 860), 2], [vec2(1040, 300), 1], [vec2(470, 760), 0], [vec2(860, 700), 0], [vec2(620, 940), 1], [vec2(960, 950), 2]];
for (t, i) in things {
	let at = t[0];
	let turn = 2.0 * PI() * chance::of(63, i, 1);
	switch t[1] {
		0 => { rings.append(shapes::ring(at, 9.0, 13.0)); }
		1 => {
			let d = shapes::polar(turn);
			keys.append(shapes::ring(at, 4.0, 8.0));
			keys.append(shapes::closed(shapes::tube([at + d * 8.0, at + d * 34.0], [3.0, 3.0])));
			keys.append(shapes::closed([at + d * 26.0, at + d * 26.0 + d.rotated(PI() / 2.0) * 8.0, at + d * 32.0 + d.rotated(PI() / 2.0) * 8.0, at + d * 32.0]));
		}
		_ => {
			let m = wake::oval(at, 15.0, 1.25).rotate_around(at, turn * 0.2);
			masks.append(m);
			for sx in [-1.0, 1.0] { mask_holes.append(wake::oval(at + vec2(sx * 6.0, -3.0).rotated(turn * 0.2), 3.6, 0.6)); }
		}
	}
}
wake::gold_leaf(fall, rings, #{ leaf: 0.0, edge: 0.6 });
wake::gold_leaf(fall, keys, #{ dim: true, edge: 0.6 });
wake::velvet(fall, masks, mask_holes, wake::bone(), #{ w: 3.0 });
fall.add(mask_holes, wake::even(wake::card_ink(), "Ink Pen", 0.6, 0.7, 0.9));

// ---- the dais on the drowned quay, its clock of gifts ----

let dais = new_canvas();
let stone = wake::disc(DAIS, DAIS_R);
let bier = shapes::closed([BODY0 + vec2(-30, 6), BODY0 + vec2(466, 6), BODY0 + vec2(452, 58), BODY0 + vec2(-16, 58)]);
wake::velvet(dais, stone, new_path().append(body_at.call(6.0)), "#0b1418", #{ w: 8.0 });
let rims = new_path();
for r in [DAIS_R - 6.0, GIFT_R + 26.0, GIFT_R - 30.0] { rims.append(wake::disc(DAIS, r)); }
rims.erase_inside(body_at.call(8.0), #{ fill_rule: "nonzero" });
rims.erase_inside(bier, #{ fill_rule: "nonzero" });
dais.add(rims, wake::even(wake::gold(), "Ink Pen", 0.7, 0.6, 0.85));
let ticks = new_path();
for h in 0..60 {
	let a = -PI() / 2.0 + h * PI() / 30.0;
	let r0 = if h % 5 == 0 { DAIS_R - 22.0 } else { DAIS_R - 14.0 };
	ticks.append(new_line(DAIS + shapes::polar(a) * r0, DAIS + shapes::polar(a) * (DAIS_R - 8.0)));
}
dais.add(ticks, wake::even(wake::gilt(), "Ink Pen", 0.6, 0.6, 0.85));
let roman = ["XII", "I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X", "XI"];
for h in 0..12 { dais.add(write_at(roman[h], DAIS + shapes::polar(hour_angle.call(h)) * NUM_R, wake::gilt_hand(20.0))); }
wake::velvet(dais, bier, body_at.call(4.0), "#05080c", #{ w: 5.0 });
dais.add(new_polyline([BODY0 + vec2(-30, 6), BODY0 + vec2(466, 6)]), wake::even(wake::gold(), "Ink Pen", 1.0, 0.7, 0.9));
dais.add(bier, wake::tapered(wake::glow(), "Ink Pen", 0.6, 0.3, 0.7));
// her glass: its edge lit, its facets, the cracks it broke along, the holes
let glass = new_canvas();
wake::halo(glass, BODY0 + vec2(220, -40), 170.0, 280.0, 3, wake::teal(), 0.34, #{ strength: 0.22 });
glass.add(body, wake::even(wake::glow(), "Ink Pen", 0.9, 0.7, 0.9));
let facets = new_path();
for k in 0..26 {
	let a = BODY0 + vec2(20 + 400 * chance::of(67, k, 1), -6 - 60 * chance::of(67, k, 2));
	let b = a + shapes::polar(2.0 * PI() * chance::of(67, k, 3)) * (16 + 22 * chance::of(67, k, 4));
	facets.append(new_line(a, b));
}
let cracks = new_path();
for i in 0..7 {
	let a = hole_at[i];
	let b = hole_at[i + 1];
	let m = (a + b) / 2.0 + vec2(0, 8.0 * (chance::of(69, i, 1) - 0.5));
	cracks.append(new_polyline([a, (a + m) / 2.0 + vec2(0, -4), m, (m + b) / 2.0 + vec2(0, 4), b]));
}
let hair = new_path();
for k in 0..8 {
	let r = BODY0 + vec2(2, -60 + k * 7.0);
	let f = k / 7.0;
	hair.append(new_polyline(shapes::curve([r, r + vec2(-18 - 6.0 * f, 6.0), r + vec2(-30 - 10.0 * f, 26.0 + 8.0 * f), r + vec2(-26 - 22.0 * f, 52.0 + 10.0 * f)], 6)));
}
let holes = new_path();
for (at, k) in hole_at { holes.append(shapes::closed(wake::shard_points(k, at, HOLE, 0.0))); }
facets.erase_inside(holes, #{ fill_rule: "nonzero" });
facets.erase_outside(body, #{ fill_rule: "nonzero" });
cracks.erase_inside(holes, #{ fill_rule: "nonzero" });
glass.add(facets, wake::even(wake::teal(), "Ink Pen", 0.45, 0.4, 0.7));
glass.add(cracks, wake::even(wake::glow(), "Ink Pen", 0.6, 0.6, 0.85));
glass.add(hair, wake::tapered(wake::glow(), "Ink Pen", 0.6, 0.3, 0.8));
wake::velvet(glass, holes, new_path(), wake::night(), #{ w: 2.4 });
glass.add(holes, wake::even(wake::song(), "Ink Pen", 0.6, 0.6, 0.9));

// ---- the gifts, each at its hour ----

let gifts = new_canvas();
let at_hour = |h| DAIS + shapes::polar(hour_angle.call(h)) * GIFT_R;
// II the ribbon
let rb = at_hour.call(2);
wake::ribbon(gifts, [rb + vec2(-26, 12), rb + vec2(-8, -12), rb + vec2(12, 8), rb + vec2(28, -10)], #{ w: 9.0, turns: 1.5, twist: 1.0, end: "swallow", leaf: 0.0 });
// IV the handbell
let hb = at_hour.call(4);
let hb_body = shapes::closed(bell_points(hb, 17.0).map(|q| hb + (q - hb).rotated(0.4)));
wake::velvet(gifts, hb_body, new_path(), "#2f7d6d", #{ w: 2.6 });
gifts.add(hb_body, wake::even(wake::gold(), "Ink Pen", 0.6, 0.7, 0.9));
wake::gold_leaf(gifts, shapes::closed(shapes::tube([hb + vec2(-7, -17).rotated(0.4), hb + vec2(-10, -34).rotated(0.4)], [6.0, 7.0])), #{ leaf: 0.0, edge: 0.6 });
// V the spool, its black thread
let sp = at_hour.call(5);
let spool = new_path().append(wake::oval(sp + vec2(0, -15), 15.0, 0.34)).append(wake::oval(sp + vec2(0, 15), 15.0, 0.34));
let core = wake::rect(sp.x - 10, sp.y - 14, sp.x + 10, sp.y + 14);
wake::velvet(gifts, core, new_path(), wake::night(), #{ w: 2.4 });
gifts.add(core.hatch(2.4, #{ angle: [0.08] }), wake::even("#2b343a", "Ink Pen", 0.5, 0.6, 0.85));
wake::gold_leaf(gifts, spool, #{ leaf: 0.0, edge: 0.6 });
gifts.add(new_polyline(shapes::curve([sp + vec2(10, 4), sp + vec2(24, 16), sp + vec2(16, 32), sp + vec2(30, 44)], 6)), wake::tapered(wake::bone(), "Ink Pen", 0.6, 0.4, 0.9));
// VII the ring
let rg = at_hour.call(7);
wake::gold_leaf(gifts, shapes::ring(rg, 13.0, 20.0), #{ leaf: 2.0, edge: 0.8 });
// VIII the glass eye, warm
let ge = at_hour.call(8);
wake::halo(gifts, ge, 8.0, 34.0, 3, wake::gold(), 1.0, #{ strength: 0.35 });
wake::velvet(gifts, wake::disc(ge, 12.0), new_path(), wake::bone(), #{ w: 2.4 });
gifts.add(wake::disc(ge + vec2(3, -1), 5.5).hatch(1.2, #{ angle: [0.6] }), wake::even(wake::bronze(), "Ink Pen", 1.4, 0.8, 0.95));
gifts.add(wake::disc(ge + vec2(3.5, -1), 2.0), wake::even(wake::card_ink(), "Ink Pen", 1.4, 0.8, 0.95));
gifts.add(wake::disc(ge, 12.0), wake::even(wake::gold(), "Ink Pen", 0.5, 0.7, 0.9));
// IX the mask, her own face from when she was a girl
let mk = at_hour.call(9);
let mask = wake::oval(mk, 18.0, 1.25);
let mask_eyes = new_path().append(wake::oval(mk + vec2(-7, -4), 4.6, 0.55)).append(wake::oval(mk + vec2(7, -4), 4.6, 0.55));
wake::velvet(gifts, mask, mask_eyes, wake::bone(), #{ w: 3.0 });
gifts.add(mask_eyes, wake::even(wake::card_ink(), "Ink Pen", 0.6, 0.7, 0.9));
gifts.add(new_polyline(shapes::curve([mk + vec2(-6, 12), mk + vec2(0, 14), mk + vec2(6, 12)], 3)), wake::even(wake::card_ink(), "Ink Pen", 0.5, 0.7, 0.9));
gifts.add(new_polyline(shapes::curve([mk + vec2(17, -6), mk + vec2(30, 4), mk + vec2(24, 22)], 4)), wake::tapered(wake::blood(), "Ink Pen", 1.2, 0.5, 0.9));
// XI the glove
let gl = at_hour.call(11);
let glove = new_path();
glove.append(shapes::closed(shapes::tube([gl + vec2(0, 16), gl + vec2(0, 0)], [20.0, 22.0])));
for f in 0..4 { let x = -8.0 + f * 5.4; glove.append(shapes::closed(shapes::tube([gl + vec2(x, 0), gl + vec2(x * 1.1, -14 - 3.0 * (if f == 1 || f == 2 { 1.0 } else { 0.0 }))], [5.0, 4.0]))); }
glove.append(shapes::closed(shapes::tube([gl + vec2(10, 8), gl + vec2(18, -2)], [5.0, 4.0])));
wake::velvet(gifts, glove, new_path(), wake::bone(), #{ w: 2.4 });
gifts.add(glove, wake::even("#2b343a", "Ink Pen", 0.4, 0.6, 0.85));
// XII a shadow, lying where nothing was given
let sh = at_hour.call(12);
let shadow = shapes::closed(shapes::loop_curve(profile.map(|q| sh + vec2(-40.0 + q[0] * 0.2, 10.0 + q[1] * 0.2)), 3));
wake::velvet(gifts, shadow, new_path(), "#010203", #{ w: 2.4 });
gifts.add(shadow, wake::even(wake::glow(), "Ink Pen", 0.4, 0.4, 0.7));

// ---- Ysolt at the quay's end, keeping the wake ----

let quay = wake::quay(246.0, 1500.0);
let her = wake::ysolt(YSOLT, K);

// ---- her writing ----

let words = new_canvas();
words.add(wake::heading(story::night("dark"), story::name("dark"), vec2(80, 96)));
words.add(wake::notes(story::text("dark"), story::song("dark"), vec2(74, 248), 344, 23.0));
let folio = wake::folio(story::page_number("dark"), vec2(1128, 68));

let page = new_page(#{ name: "dark", size: vec2(W, H) });
let all = new_canvas();
all.add(sky).add(water).add(smoke_c).add(fall).add(dais).add(glass).add(gifts).add(quay).add(her).add(words).add(folio);
page.add(all);
journal_entry.add(page);
