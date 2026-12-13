// The Wake of the Moon. The book of her mourners, kept by Ysolt, who loved
// her, on the three nights the moon lay dead on the water. She kept
// everything that was ever lost, and when she went out it all fell into the
// sea, the old gods with it, for they are only gods their people lost. They
// came to her wake one by one, each in its own shape and each speaking in
// its own tongue: a ring, a ribbon, a shell of faces, a wheel of hands, a
// web, a bell, an eye in a tree, and last a mourner in black who wept the
// most. Each brought a gift and a piece of her. No page tells alone: each
// tongue is keyed on another page, her gifts tell their hours, her song
// lights the way through every page, and her pieces, put together, unlock
// her last words.
//
// Once a journal of 10 entries (dark, ringhead, unwound, chambered, finder,
// weaver, bell, witness, veiled, dawn), now one: a section for each, each
// starting from its own seed, its constants carrying its name (DARK_INK).

import "lib/shapes" as shapes;
import "lib/chance" as chance;
import "lib/moon_wake_story" as story;
import "lib/wake" as wake;

// ==== dark ====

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

seed(101);

const DARK_W = 1200.0;
const DARK_H = 1600.0;
const DARK_HORIZON = 1010.0;
let YSOLT = vec2(150, 1502);
const DARK_K = 1.8;
let MOON = vec2(800, 330);
const DARK_MOON_R = 150.0;
let DAIS = vec2(740, 1272);
const DARK_DAIS_R = 292.0;
const DARK_GIFT_R = 222.0;
const DARK_NUM_R = 262.0;

let secrets = chain("wake").run();
let smoke = secrets.get("smoke.marks").value();
let hour_angle = |h| -PI() / 2.0 + (h % 12) * PI() / 6.0;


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

let sky = wake::night_sky(DARK_W, DARK_HORIZON, 700, bare_at);
sky.add(wake::stars(4, 150, DARK_W, 20, 980, new_path().append([wake::rect(-100, 200, 430, 3000), new_circle(MOON, DARK_MOON_R * 1.6)])), wake::starlight());
let moon = wake::dead_moon(sky, MOON, DARK_MOON_R, #{ wound_angle: -0.9 });

let water = wake::night_sea(DARK_W, DARK_H, DARK_HORIZON, 1420, bare_at);
let ripples = wake::ripples(6, 240, DARK_W, DARK_HORIZON, DARK_H, 50, new_path(), 0.0).dark;
ripples.erase_inside(wake::disc(DAIS, DARK_DAIS_R + 4.0), #{ fill_rule: "nonzero" });
water.add(ripples, wake::tapered(wake::glow(), "Ink Pen", 1.4, 0.2, 0.8));
// her light on the water, a road to nowhere now
let road = new_path().append((0..26).map(|k| {
	let y = DARK_HORIZON + 10 + k * 15.0;
	let half = 14.0 + k * 3.0;
	new_line(vec2(800 - half * (0.6 + 0.4 * chance::of(8, k, 1)), y), vec2(800 + half * (0.6 + 0.4 * chance::of(8, k, 2)), y + 1))
}));
road.erase_inside(wake::disc(DAIS, DARK_DAIS_R + 4.0), #{ fill_rule: "nonzero" });
water.add(road, wake::tapered(wake::teal(), "Ink Pen", 1.0, 0.2, 0.6));

// ---- the smoke from her wound: a short puff a dot, a long one a dash ----

let smoke_c = new_canvas();
let path = shapes::curve([moon.wound, moon.wound + vec2(34, -60), vec2(940, 150), vec2(1030, 118), vec2(1110, 136), vec2(1156, 210), vec2(1140, 310), vec2(1104, 400), vec2(1112, 500), vec2(1146, 600), vec2(1132, 700), vec2(1100, 790), vec2(1114, 890), vec2(1140, 960)], 10);
// Fitted to the whole path: a dot a unit long, a dash 3.4, a unit
// between marks, three between letters and six between words.
smoke_c.add(wake::haze(path, 26.0, wake::glow(), 0.1));
let said = art::morse_along(new_polyline(path), smoke, #{ align: "fit", dot: 1.0, dash: 3.4, gaps: [1.0, 3.0, 6.0], draw: |m| {
	if m.kind == "dot" { wake::disc(m.position, m.length * 0.5) } else { wake::oval(m.position, m.length * 0.5, 0.26).rotate_around(m.position, m.angle) }
} });
let puffs = new_path().append([said.dots, said.dashes]);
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
	env_lines.append(new_curve([at + vec2(-8, -26), at + vec2(-18, -52), at + vec2(-10, -80)]));
}
fall.add(wake::velvet(env_paper, new_path(), wake::bone(), #{ w: 3.0 }));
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
			keys.append(new_tube([at + d * 8.0, at + d * 34.0], [3.0, 3.0]));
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
fall.add(wake::velvet(masks, mask_holes, wake::bone(), #{ w: 3.0 }));
fall.add(mask_holes, wake::even(wake::card_ink(), "Ink Pen", 0.6, 0.7, 0.9));

// ---- the dais on the drowned quay, its clock of gifts ----

let dais = new_canvas();
let stone = wake::disc(DAIS, DARK_DAIS_R);
let bier = shapes::closed([BODY0 + vec2(-30, 6), BODY0 + vec2(466, 6), BODY0 + vec2(452, 58), BODY0 + vec2(-16, 58)]);
dais.add(wake::velvet(stone, new_path().append(body_at.call(6.0)), "#0b1418", #{ w: 8.0 }));
let rims = new_path().append([DARK_DAIS_R - 6.0, DARK_GIFT_R + 26.0, DARK_GIFT_R - 30.0].map(|r| wake::disc(DAIS, r)));
rims.erase_inside(body_at.call(8.0), #{ fill_rule: "nonzero" });
rims.erase_inside(bier, #{ fill_rule: "nonzero" });
dais.add(rims, wake::even(wake::gold(), "Ink Pen", 0.7, 0.6, 0.85));
let ticks = new_path().append((0..60).map(|h| {
	let a = -PI() / 2.0 + h * PI() / 30.0;
	let r0 = if h % 5 == 0 { DARK_DAIS_R - 22.0 } else { DARK_DAIS_R - 14.0 };
	new_line(DAIS + shapes::polar(a) * r0, DAIS + shapes::polar(a) * (DARK_DAIS_R - 8.0))
}));
dais.add(ticks, wake::even(wake::gilt(), "Ink Pen", 0.6, 0.6, 0.85));
let roman = ["XII", "I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X", "XI"];
for h in 0..12 { dais.add(write_at(roman[h], DAIS + shapes::polar(hour_angle.call(h)) * DARK_NUM_R, wake::gilt_hand(20.0))); }
dais.add(wake::velvet(bier, body_at.call(4.0), "#05080c", #{ w: 5.0 }));
dais.add(new_polyline([BODY0 + vec2(-30, 6), BODY0 + vec2(466, 6)]), wake::even(wake::gold(), "Ink Pen", 1.0, 0.7, 0.9));
dais.add(bier, wake::tapered(wake::glow(), "Ink Pen", 0.6, 0.3, 0.7));
// her glass: its edge lit, its facets, the cracks it broke along, the holes
let glass = new_canvas();
glass.add(wake::halo(BODY0 + vec2(220, -40), 170.0, 280.0, 3, wake::teal(), 0.34, #{ strength: 0.22 }));
glass.add(body, wake::even(wake::glow(), "Ink Pen", 0.9, 0.7, 0.9));
let facets = new_path().append((0..26).map(|k| {
	let a = BODY0 + vec2(20 + 400 * chance::of(67, k, 1), -6 - 60 * chance::of(67, k, 2));
	let b = a + shapes::polar(2.0 * PI() * chance::of(67, k, 3)) * (16 + 22 * chance::of(67, k, 4));
	new_line(a, b)
}));
let cracks = new_path().append((0..7).map(|i| {
	let a = hole_at[i];
	let b = hole_at[i + 1];
	let m = (a + b) / 2.0 + vec2(0, 8.0 * (chance::of(69, i, 1) - 0.5));
	new_polyline([a, (a + m) / 2.0 + vec2(0, -4), m, (m + b) / 2.0 + vec2(0, 4), b])
}));
let hair = new_path().append((0..8).map(|k| {
	let r = BODY0 + vec2(2, -60 + k * 7.0);
	let f = k / 7.0;
	new_curve([r, r + vec2(-18 - 6.0 * f, 6.0), r + vec2(-30 - 10.0 * f, 26.0 + 8.0 * f), r + vec2(-26 - 22.0 * f, 52.0 + 10.0 * f)])
}));
let holes = new_path().append(hole_at.map(|at, k| shapes::closed(wake::shard_points(k, at, HOLE, 0.0))));
facets.erase_inside(holes, #{ fill_rule: "nonzero" });
facets.erase_outside(body, #{ fill_rule: "nonzero" });
cracks.erase_inside(holes, #{ fill_rule: "nonzero" });
glass.add(facets, wake::even(wake::teal(), "Ink Pen", 0.45, 0.4, 0.7));
glass.add(cracks, wake::even(wake::glow(), "Ink Pen", 0.6, 0.6, 0.85));
glass.add(hair, wake::tapered(wake::glow(), "Ink Pen", 0.6, 0.3, 0.8));
glass.add(wake::velvet(holes, new_path(), wake::night(), #{ w: 2.4 }));
glass.add(holes, wake::even(wake::song(), "Ink Pen", 0.6, 0.6, 0.9));

// ---- the gifts, each at its hour ----

let gifts = new_canvas();
let at_hour = |h| DAIS + shapes::polar(hour_angle.call(h)) * DARK_GIFT_R;
// II the ribbon
let rb = at_hour.call(2);
wake::ribbon(gifts, [rb + vec2(-26, 12), rb + vec2(-8, -12), rb + vec2(12, 8), rb + vec2(28, -10)], #{ w: 9.0, turns: 1.5, twist: 1.0, end: "swallow", leaf: 0.0 });
// IV the handbell
let hb = at_hour.call(4);
let hb_body = shapes::closed(bell_points(hb, 17.0, 0.14).map(|q| hb + (q - hb).rotated(0.4)));
gifts.add(wake::velvet(hb_body, new_path(), "#2f7d6d", #{ w: 2.6 }));
gifts.add(hb_body, wake::even(wake::gold(), "Ink Pen", 0.6, 0.7, 0.9));
wake::gold_leaf(gifts, new_tube([hb + vec2(-7, -17).rotated(0.4), hb + vec2(-10, -34).rotated(0.4)], [6.0, 7.0]), #{ leaf: 0.0, edge: 0.6 });
// V the spool, its black thread
let sp = at_hour.call(5);
let spool = new_path().append(wake::oval(sp + vec2(0, -15), 15.0, 0.34)).append(wake::oval(sp + vec2(0, 15), 15.0, 0.34));
let core = wake::rect(sp.x - 10, sp.y - 14, sp.x + 10, sp.y + 14);
gifts.add(wake::velvet(core, new_path(), wake::night(), #{ w: 2.4 }));
gifts.add(core.hatch(2.4, #{ angle: [0.08] }), wake::even("#2b343a", "Ink Pen", 0.5, 0.6, 0.85));
wake::gold_leaf(gifts, spool, #{ leaf: 0.0, edge: 0.6 });
gifts.add(new_curve([sp + vec2(10, 4), sp + vec2(24, 16), sp + vec2(16, 32), sp + vec2(30, 44)]), wake::tapered(wake::bone(), "Ink Pen", 0.6, 0.4, 0.9));
// VII the ring
let rg = at_hour.call(7);
wake::gold_leaf(gifts, shapes::ring(rg, 13.0, 20.0), #{ leaf: 2.0, edge: 0.8 });
// VIII the glass eye, warm
let ge = at_hour.call(8);
gifts.add(wake::halo(ge, 8.0, 34.0, 3, wake::gold(), 1.0, #{ strength: 0.35 }));
gifts.add(wake::velvet(wake::disc(ge, 12.0), new_path(), wake::bone(), #{ w: 2.4 }));
gifts.add(wake::disc(ge + vec2(3, -1), 5.5).hatch(1.2, #{ angle: [0.6] }), wake::even(wake::bronze(), "Ink Pen", 1.4, 0.8, 0.95));
gifts.add(wake::disc(ge + vec2(3.5, -1), 2.0), wake::even(wake::card_ink(), "Ink Pen", 1.4, 0.8, 0.95));
gifts.add(wake::disc(ge, 12.0), wake::even(wake::gold(), "Ink Pen", 0.5, 0.7, 0.9));
// IX the mask, her own face from when she was a girl
let mk = at_hour.call(9);
let mask = wake::oval(mk, 18.0, 1.25);
let mask_eyes = new_path().append(wake::oval(mk + vec2(-7, -4), 4.6, 0.55)).append(wake::oval(mk + vec2(7, -4), 4.6, 0.55));
gifts.add(wake::velvet(mask, mask_eyes, wake::bone(), #{ w: 3.0 }));
gifts.add(mask_eyes, wake::even(wake::card_ink(), "Ink Pen", 0.6, 0.7, 0.9));
gifts.add(new_curve([mk + vec2(-6, 12), mk + vec2(0, 14), mk + vec2(6, 12)]), wake::even(wake::card_ink(), "Ink Pen", 0.5, 0.7, 0.9));
gifts.add(new_curve([mk + vec2(17, -6), mk + vec2(30, 4), mk + vec2(24, 22)]), wake::tapered(wake::blood(), "Ink Pen", 1.2, 0.5, 0.9));
// XI the glove
let gl = at_hour.call(11);
let glove = new_path();
glove.append(new_tube([gl + vec2(0, 16), gl + vec2(0, 0)], [20.0, 22.0]));
for f in 0..4 { let x = -8.0 + f * 5.4; glove.append(new_tube([gl + vec2(x, 0), gl + vec2(x * 1.1, -14 - 3.0 * (f == 1 || f == 2).to_int())], [5.0, 4.0])); }
glove.append(new_tube([gl + vec2(10, 8), gl + vec2(18, -2)], [5.0, 4.0]));
gifts.add(wake::velvet(glove, new_path(), wake::bone(), #{ w: 2.4 }));
gifts.add(glove, wake::even("#2b343a", "Ink Pen", 0.4, 0.6, 0.85));
// XII a shadow, lying where nothing was given
let sh = at_hour.call(12);
let shadow = shapes::closed(shapes::loop_curve(profile.map(|q| sh + vec2(-40.0 + q[0] * 0.2, 10.0 + q[1] * 0.2)), 3));
gifts.add(wake::velvet(shadow, new_path(), "#010203", #{ w: 2.4 }));
gifts.add(shadow, wake::even(wake::glow(), "Ink Pen", 0.4, 0.4, 0.7));

// ---- Ysolt at the quay's end, keeping the wake ----

let quay = wake::quay(246.0, 1500.0);
let her = wake::ysolt(YSOLT, DARK_K);

// ---- her writing, over it all, and the page ----

journal_entry.add(story::page("dark", [sky, water, smoke_c, fall, dais, glass, gifts, quay, her], 344, 23.0));

// ==== ringhead ====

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

seed(211);

let secrets = chain("wake").run();
let cipher = secrets.text("posy.cipher_text");

const RINGHEAD_W = 1200.0;
const RINGHEAD_H = 1600.0;
const RINGHEAD_HORIZON = 1090.0;
const RINGHEAD_SHORE = 1352.0;
let RING = vec2(770, 350);
const RINGHEAD_R_OUT = 166.0;
const RINGHEAD_R_IN = 104.0;
const RINGHEAD_R_MOON = 80.0;
let YSOLT = vec2(176, 1566);
const RINGHEAD_K = 1.45;
let LAMP = YSOLT + vec2(-38, -30) * RINGHEAD_K;

// ---- the sky: night, deeper overhead, a cold glow along the horizon ----

let sky = new_canvas();
sky.add(wake::wash(wake::rect(-30, -30, RINGHEAD_W + 30, RINGHEAD_HORIZON + 16), new_path(), wake::indigo(), #{ w: 42.0 }));
sky.add(wake::wash(wake::rect(-30, -30, RINGHEAD_W + 30, 640), new_path(), wake::night(), #{ w: 42.0, gap: 24.0, lo: 0.45, hi: 0.75 }));
sky.add(wake::haze([vec2(-60, RINGHEAD_HORIZON - 40), vec2(RINGHEAD_W + 60, RINGHEAD_HORIZON - 36)], 170.0, wake::teal(), 0.5));
sky.add(wake::haze([vec2(-60, RINGHEAD_HORIZON - 12), vec2(RINGHEAD_W + 60, RINGHEAD_HORIZON - 10)], 54.0, wake::glow(), 0.4));
sky.add(wake::stars(3, 90, RINGHEAD_W, 30, 820, new_path().append([new_circle(RING, RINGHEAD_R_OUT + 110), wake::rect(-100, 200, 500, 1060)])), wake::starlight());

// ---- the far shore ----

let far = new_canvas();
let hills = [vec2(-30, RINGHEAD_HORIZON + 4)];
for j in 0..=80 {
	let x = -30 + (RINGHEAD_W + 60) * j / 80.0;
	hills.push(vec2(x, RINGHEAD_HORIZON - 4 - 8 * (x * 0.012).sin().abs() - 4 * (x * 0.041 + 1.3).sin()));
}
hills.push(vec2(RINGHEAD_W + 30, RINGHEAD_HORIZON + 4));
far.add(wake::velvet(shapes::closed(hills), new_path(), wake::night(), #{ w: 6.0 }));

// ---- the water: the bay, the ring's gold broken on it ----

let water = new_canvas();
water.add(wake::wash(wake::rect(-30, RINGHEAD_HORIZON + 2, RINGHEAD_W + 30, RINGHEAD_SHORE + 24), new_path(), wake::sea(), #{ w: 30.0 }));
let lit = shapes::closed([vec2(RING.x - 44, RINGHEAD_HORIZON), vec2(RING.x + 44, RINGHEAD_HORIZON), vec2(RING.x + 134, RINGHEAD_SHORE), vec2(RING.x - 134, RINGHEAD_SHORE)]);
let ripples = wake::ripples(5, 300, RINGHEAD_W, RINGHEAD_HORIZON, RINGHEAD_SHORE, 46, lit, 0.3);
water.add(ripples.dark, wake::ripple_pen()).add(ripples.gold, wake::gold_ripple_pen(2.2));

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
	masts.append(new_tube([foot, top], [7.0 * s, 3.4 * s]));
	let yard1 = [at.call(0.8) + vec2(-34 * s, 4 * s), at.call(0.82) + vec2(36 * s, -2 * s)];
	let yard2 = [at.call(0.54) + vec2(-24 * s, 6 * s), at.call(0.56) + vec2(28 * s, 2 * s)];
	masts.append(new_tube(yard1, [3.2 * s, 2.4 * s]));
	masts.append(new_tube(yard2, [3.0 * s, 2.2 * s]));
	rigging.append(new_line(top, foot + vec2(64 * s, -6)));
	rigging.append(new_line(yard1[0], foot + vec2(-44 * s, -6)));
	rigging.append(new_curve([yard1[1], (yard1[1] + yard2[1]) * 0.5 + vec2(6 * s, 10 * s), yard2[1]]));
	for j in 0..6 {
		let y = m[1] + 12 + j * 15;
		if y > RINGHEAD_SHORE - 6 { break; }
		mast_glass.append(new_line(vec2(m[0] - 3 + 5 * chance::either_way(9, j, 1), y), vec2(m[0] + 4, y + 6)));
	}
}
masts_c.add(wake::velvet(masts, new_path(), wake::night(), #{ w: 4.0 }));
masts_c.add(rigging, wake::tapered(wake::night(), "Rough Ink", 1.6, 0.4, 0.9));
masts_c.add(mast_glass, wake::tapered(wake::night(), "Rough Ink", 3.0));

// ---- the Ringhead ----

let parts = [];
// neck, long, from the ring's foot to the shoulders
parts.push(shapes::tube([vec2(770, RING.y + RINGHEAD_R_OUT - 10), vec2(771, 552), vec2(770, 594)], [22.0, 24.0, 46.0]));
// a gaunt trunk: sloped shoulders, the ribs' cage, a waist like a wasp's
parts.push(shapes::tube([vec2(770, 580), vec2(770, 642), vec2(770, 730), vec2(770, 812), vec2(770, 872)], [60.0, 156.0, 126.0, 78.0, 104.0]));
// legs, long as a heron's, knees knotted, wading wide
parts.push(shapes::tube([vec2(746, 858), vec2(734, 950), vec2(722, 1050), vec2(713, 1136), vec2(705, 1222), vec2(698, 1322)], [50.0, 36.0, 29.0, 30.0, 20.0, 16.0]));
parts.push(shapes::tube([vec2(794, 858), vec2(807, 952), vec2(820, 1052), vec2(829, 1138), vec2(836, 1224), vec2(842, 1324)], [50.0, 36.0, 29.0, 30.0, 20.0, 16.0]));
// arms hanging past its knees
parts.push(shapes::tube([vec2(707, 618), vec2(692, 700), vec2(680, 790), vec2(670, 880), vec2(662, 958)], [36.0, 24.0, 21.0, 19.0, 13.0]));
parts.push(shapes::tube([vec2(833, 618), vec2(848, 700), vec2(860, 788), vec2(870, 878), vec2(878, 956)], [36.0, 24.0, 21.0, 19.0, 13.0]));
let body = new_path().append(parts.map(|p| shapes::shape(p)));
for j in [vec2(722, 1050), vec2(820, 1052), vec2(680, 790), vec2(860, 788)] { body.append(wake::oval(j, 16.0, 1.15)); }
// hands: long palms, long fingers hanging, each finger stacked with rings
let hands = new_path();
let ringed = new_path();
for hand in [[vec2(662, 958), -1.0], [vec2(878, 956), 1.0]] {
	let wrist = hand[0];
	let side = hand[1];
	hands.append(new_tube([wrist, wrist + vec2(side * 1.0, 18), wrist + vec2(side * 2.0, 38)], [14.0, 21.0, 19.0]));
	let lengths = [92.0, 112.0, 118.0, 100.0];
	for (dx, j) in [-9.0, -3.0, 3.0, 9.0] {
		let root = wrist + vec2(side * 2.0 + dx, 36);
		let len = lengths[j];
		let tip = root + vec2(dx * 1.5 + side * 3.0, len);
		let pts = [root, root + vec2(dx * 0.45, len * 0.36), root + vec2(dx * 1.0 + side * 1.0, len * 0.7), tip];
		hands.append(new_tube(pts, [5.4, 4.8, 4.0, 2.2]));
		let finger = shapes::curve(pts, 10);
		for r in 0..(1 + (j + 1) % 3) {
			let q = finger[5 + r * 7];
			let half = 3.0 - r * 0.3;
			ringed.append(new_curve([q + vec2(-half, -1.0), q + vec2(0, 0.7), q + vec2(half, -1.0)]));
		}
	}
	hands.append(new_tube([wrist + vec2(-side * 7, 16), wrist + vec2(-side * 15, 42), wrist + vec2(-side * 17, 66)], [6.0, 4.8, 2.8]));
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
giant.add(wake::velvet(body, new_path(), wake::night(), #{ w: 8.0 }));
giant.add(wake::velvet(hands, new_path(), wake::night(), #{ w: 3.2 }));
// ribs, sternum and collarbones, faint in the cold light
let ribs = new_path();
for j in 0..6 {
	let y = 630 + j * 21;
	let half = 52 - j * 4;
	ribs.append(new_curve([vec2(770 - half, y + 14), vec2(748, y + 2), vec2(768, y - 3)]));
	ribs.append(new_curve([vec2(772, y - 3), vec2(792, y + 2), vec2(770 + half, y + 14)]));
}
ribs.append(new_line(vec2(770, 614), vec2(771, 744)));
giant.add(ribs, wake::tapered(wake::teal(), "Ink Pen", 1.5, 0.2, 0.7));
let collar = new_path();
collar.append(new_curve([vec2(712, 614), vec2(744, 606), vec2(766, 612)]));
collar.append(new_curve([vec2(774, 612), vec2(796, 606), vec2(828, 614)]));
giant.add(collar, wake::tapered(wake::bronze(), "Ink Pen", 1.8, 0.3, 0.8));
giant.add(ringed, wake::even(wake::gold(), "Ink Pen", 1.7, 0.8, 0.95));

// mist on the bay, over his shins and the masts' feet
let mist = new_canvas();
for k in 0..9 {
	let y = 1176 + k * 18 + 8 * chance::either_way(37, k, 1);
	let x0 = -40 + 300 * chance::of(37, k, 2);
	let x1 = RINGHEAD_W + 40 - 300 * chance::of(37, k, 3);
	mist.add(new_curve([vec2(x0, y), vec2((x0 + x1) / 2.0, y - 8), vec2(x1, y + 4)]), wake::even(wake::glow(), "Shroud", 46.0, 0.25, 0.45));
}
mist.add(wake::haze([vec2(560, 1300), vec2(980, 1296)], 80.0, wake::teal(), 0.45));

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
let wedge = [RING + shapes::polar((gap_from + gap_to) / 2.0) * (RINGHEAD_R_IN - 30)];
for j in 0..=8 {
	let r = RINGHEAD_R_IN - 12 + (RINGHEAD_R_OUT - RINGHEAD_R_IN + 30) * j / 8.0;
	wedge.push(RING + shapes::polar(gap_from + 0.03 * chance::either_way(13, j, 1)) * r);
}
for j in 0..=8 {
	let r = RINGHEAD_R_IN - 12 + (RINGHEAD_R_OUT - RINGHEAD_R_IN + 30) * (8 - j) / 8.0;
	wedge.push(RING + shapes::polar(gap_to + 0.03 * chance::either_way(17, j, 1)) * r);
}
let wedge_shape = shapes::closed(wedge);
let head = new_canvas();
// it burns like a black sun: a corona of gold, the dead moon its heart
head.add(wake::halo(RING, RINGHEAD_R_OUT * 0.95, RINGHEAD_R_OUT * 1.8, 6, wake::gilt(), 1.0, #{ strength: 0.3 }));
let rays = new_path().append((0..120).map(|k| {
	let ang = k * 2.0 * PI() / 120.0 + 0.02 * chance::either_way(41, k, 1);
	let r0 = RINGHEAD_R_OUT + 6 + 4 * chance::of(41, k, 2);
	let r1 = RINGHEAD_R_OUT + 24 + 70 * chance::of(41, k, 3) * chance::of(41, k, 4);
	let bend = 0.06 * chance::either_way(41, k, 5);
	new_curve([RING + shapes::polar(ang) * r0, RING + shapes::polar(ang + bend * 0.5) * ((r0 + r1) / 2.0), RING + shapes::polar(ang + bend) * r1])
}));
head.add(rays, wake::tapered(wake::gold(), "Feathered Ink", 1.8, 0.2, 0.8));
wake::dead_moon(head, RING, RINGHEAD_R_MOON, #{ wound_angle: 2.3 });
// the band, gold leaf over a gold ground, the break cut out of it
let band = shapes::ring(RING, RINGHEAD_R_IN, RINGHEAD_R_OUT);
let band_c = new_canvas().keep_bare(wedge_shape, #{ reach: 0.0 });
band_c.add(band.hatch(1.7, #{ angle: [0.3], roughness: 0.5 }), wake::even(wake::gold(), "Ink Pen", 2.4, 0.8, 0.95));
band_c.add(band.hatch(5.0, #{ angle: [0.9], roughness: 1.6 }), wake::even(wake::gilt(), "Gilt", 6.0, 0.6, 0.85));
// claws from the band's inner edge, gripping the moon as a stone is held
let claws = new_path();
let beads = new_path();
for j in 0..6 {
	let ang = 0.2 + j * PI() / 3.0;
	if ang > gap_from - 0.25 && ang < gap_to + 0.25 { continue; }
	let base = RING + shapes::polar(ang) * (RINGHEAD_R_IN - 2);
	let mid = RING + shapes::polar(ang + 0.04) * (RINGHEAD_R_MOON + 12);
	let tip = RING + shapes::polar(ang + 0.12) * (RINGHEAD_R_MOON - 8);
	claws.append(new_tube([base, mid, tip], [20.0, 11.0, 3.0]));
	beads.append(new_circle(RING + shapes::polar(ang) * (RINGHEAD_R_IN + 2), 5.0));
}
band_c.add(claws.hatch(1.5, #{ angle: [0.6] }), wake::even(wake::gold(), "Ink Pen", 2.2, 0.8, 0.95));
band_c.add(claws, wake::even("#3a2408", "Ink Pen", 1.4, 0.6, 0.9));
band_c.add(beads, wake::even("#3a2408", "Ink Pen", 1.4, 0.6, 0.9));
let rims = new_path().append([RINGHEAD_R_IN, RINGHEAD_R_OUT].map(|r| new_circle(RING, r)));
band_c.add(rims, wake::even("#3a2408", "Rough Ink", 2.0, 0.6, 0.9));
let fillets = new_path().append([RINGHEAD_R_IN + 9.0, RINGHEAD_R_OUT - 9.0].map(|r| new_circle(RING, r)));
band_c.add(fillets, wake::even("#3a2408", "Ink Pen", 0.9, 0.5, 0.8));
head.add(band_c);
// the broken ends
let ends = new_path();
ends.append(new_polyline((0..=7).map(|j| RING + shapes::polar(gap_from + 0.03 * chance::either_way(13, j + 1, 1)) * (RINGHEAD_R_IN + (RINGHEAD_R_OUT - RINGHEAD_R_IN) * j / 7.0))));
ends.append(new_polyline((0..=7).map(|j| RING + shapes::polar(gap_to + 0.03 * chance::either_way(17, j + 1, 1)) * (RINGHEAD_R_IN + (RINGHEAD_R_OUT - RINGHEAD_R_IN) * j / 7.0))));
head.add(ends, wake::even("#3a2408", "Rough Ink", 2.4));
// the posy, engraved, its letters the cipher's in order
let engraved = #{ style: wake::even("#1c1006", "Ink Pen", 1.9, 0.85, 0.95), type: new_type_style(glyphset("plain"), 23.0) };
let ci = 0;
let rt = (RINGHEAD_R_IN + RINGHEAD_R_OUT) / 2.0;
for p in placed {
	let at = RING + shapes::polar(p[1]) * rt;
	let turn = p[1] + PI() / 2.0;
	if p[0] == "*" {
		let star = new_path().append((0..4).map(|q| new_line(at + shapes::polar(turn + q * PI() / 4.0) * 8.0, at - shapes::polar(turn + q * PI() / 4.0) * 8.0)));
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
head.add(wake::sparks([540, 100, 1010, 590], 40, wake::gold(), 2.2, 29, wake::disc(RING, RINGHEAD_R_OUT + 40)));
head.add(wake::sparks([520, 120, 1030, 620], 26, wake::glow(), 1.6, 31, wake::disc(RING, RINGHEAD_R_OUT + 40)));

// ---- the mud: low water, wet, her lantern's gold on it ----

let mud = new_canvas();
let edge = (0..=60).map(|j| {
	let x = -30 + (RINGHEAD_W + 60) * j / 60.0;
	vec2(x, RINGHEAD_SHORE + 7 * (x * 0.013 + 0.4).sin() + 4 * (x * 0.031).sin())
});
let flat = shapes::closed(edge + [vec2(RINGHEAD_W + 30, RINGHEAD_H + 30), vec2(-30, RINGHEAD_H + 30)]);
mud.add(wake::wash(flat, new_path(), "#101924", #{ w: 36.0 }));
mud.add(wake::wash(wake::rect(-30, RINGHEAD_SHORE + 120, RINGHEAD_W + 30, RINGHEAD_H + 30), new_path(), wake::night(), #{ w: 36.0, gap: 26.0, lo: 0.4, hi: 0.7 }));
let sheen = new_path().append((0..44).map(|k| {
	let y = RINGHEAD_SHORE + 12 + 230 * chance::of(7, k, 1) * chance::of(7, k, 4);
	let x = -20 + (RINGHEAD_W + 40) * chance::of(7, k, 2);
	let len = 26 + 110 * chance::of(7, k, 3);
	new_line(vec2(x - len, y), vec2(x + len, y + 2))
}));
mud.add(sheen, wake::tapered(wake::teal(), "Ink Pen", 2.0, 0.15, 0.7));
mud.add(wake::halo(LAMP + vec2(0, 44), 26.0, 210.0, 6, wake::gold(), 0.3, #{ strength: 0.42 }));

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
	lips.append(new_curve([ground.call(c0, len, -0.44, -0.16 * foot), ground.call(c0, len, -0.1, -0.2 * foot), ground.call(c0, len, 0.25, -0.24 * foot)]));
	glints.append(new_line(ground.call(c0, len, -0.2, 0.02), ground.call(c0, len, 0.1, -0.04)));
}
steps_c.add(wake::velvet(hollows, new_path(), wake::night(), #{ w: 5.0 }));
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
		posts.add(new_line(foot + away * (len * t0 + 2), foot + away * (len * t1)), new_style(new_brush_style(wake::night(), "Airbrush", #{ brush_size: wide, min_pressure: 0.85 * (1.0 - t0 * 0.8), max_pressure: 0.95 * (1.0 - t0 * 0.8), pressure_profile: "constant" }), new_handwriting_style()));
	}
	shadows.append(shapes::closed([foot + side * 6.0, foot - side * 6.0, foot + away * len * 0.3 - side * 8.0, foot + away * len * 0.3 + side * 8.0]));
}
posts.add(wake::ruled(shadows, new_path(), wake::night(), 2.6, 2.2, 0.05));
posts.add(wake::velvet(wood, new_path(), "#140f0c", #{ w: 4.0 }));
let wood_lit = new_path();
let bands = new_path();
for pst in POSTS {
	let toward = if pst[0].x < light_on.x { 6.0 } else { -6.0 };
	wood_lit.append(new_line(pst[0] + vec2(toward, -3), pst[0] + vec2(toward, -pst[1] + 6)));
	wood_lit.append(new_line(pst[0] + vec2(toward * 0.6, -6), pst[0] + vec2(toward * 0.6, -pst[1] + 10)));
	bands.append(new_curve([pst[0] + vec2(-8, -pst[1] * 0.62), pst[0] + vec2(0, -pst[1] * 0.62 + 3), pst[0] + vec2(8, -pst[1] * 0.62)]));
	bands.append(new_curve([pst[0] + vec2(-8, -pst[1] * 0.62 + 6), pst[0] + vec2(0, -pst[1] * 0.62 + 9), pst[0] + vec2(8, -pst[1] * 0.62 + 6)]));
}
posts.add(bands, wake::even(wake::bronze(), "Ink Pen", 1.8, 0.6, 0.9));
posts.add(wood_lit, wake::tapered(wake::bronze(), "Rough Ink", 2.4, 0.4, 0.9));
let rope = new_path();
rope.append(new_curve([POSTS[0][0] + vec2(6, -62), POSTS[0][0] + vec2(-26, -30), POSTS[0][0] + vec2(-70, -4)]));
posts.add(rope, wake::tapered(wake::bronze(), "Twisted Cord", 4.0, 0.5, 0.9));

// ---- Ysolt, small, her lantern low, his ring held up; she throws nothing ----

let her = new_canvas();
let f = YSOLT;
let at = |x, y| f + vec2(x, y) * RINGHEAD_K;
let dress = shapes::closed(shapes::loop_curve([at.call(-8, -86), at.call(8, -86), at.call(9, -64), at.call(16, -30), at.call(25, -2), at.call(0, 2), at.call(-27, 0), at.call(-17, -30), at.call(-9, -64)], 6));
let hair = shapes::closed(shapes::loop_curve([at.call(-8, -104), at.call(5, -106), at.call(9, -96), at.call(6, -86), at.call(1, -70), at.call(-5, -54), at.call(-11, -64), at.call(-11, -86)], 6));
let her_head = wake::oval(at.call(1, -96), 8.0 * RINGHEAD_K, 1.2);
let low_arm = new_tube([at.call(-7, -82), at.call(-19, -64), at.call(-35, -46)], [6.0 * RINGHEAD_K, 5.0 * RINGHEAD_K, 4.0 * RINGHEAD_K]);
let high_arm = new_tube([at.call(7, -82), at.call(19, -92), at.call(25, -110)], [6.0 * RINGHEAD_K, 5.0 * RINGHEAD_K, 3.8 * RINGHEAD_K]);
her.add(wake::velvet(new_path().append(dress).append(hair).append(her_head).append(low_arm).append(high_arm), new_path(), wake::night(), #{ w: 3.6 }));
let her_lit = new_path();
her_lit.append(new_curve([at.call(-17, -30), at.call(-27, -1)]));
her_lit.append(new_curve([at.call(-9, -64), at.call(-17, -30)]));
her_lit.append(new_curve([at.call(-11, -86), at.call(-11, -64), at.call(-5, -54)]));
her.add(her_lit, wake::tapered(wake::gold(), "Ink Pen", 1.8, 0.3, 0.85));
let strands = new_path().append((0..5).map(|j| new_curve([at.call(-6 + j * 2, -102), at.call(-8 + j * 2.5, -84), at.call(-6 + j * 1.6, -62)])));
her.add(strands, wake::tapered(wake::bronze(), "Strands", 1.4, 0.3, 0.7));
her.add(wake::halo(LAMP, 4.0, 46.0, 4, wake::gold(), 1.0, #{ strength: 0.75 }));
her.add(new_rectangle(LAMP, 10.0, 14.0), wake::even(wake::gold(), "Ink Pen", 2.6));
her.add(new_line(LAMP + vec2(0, -7), at.call(-36, -45)), wake::even(wake::night(), "Ink Pen", 1.4));
let held = at.call(26, -116);
her.add(wake::halo(held, 2.0, 10.0, 2, wake::gold(), 1.0, #{ strength: 0.4 }));
her.add(new_circle(held, 3.2), wake::even(wake::gold(), "Ink Pen", 1.6));

// ---- her writing, over it all, the ring and its mark, and the page ----

// the ring he gave her, drawn large, and the mark inside it copied out
let sketch = || {
	let drawn = new_canvas();
	let RS = vec2(150, 940);
	drawn.add(wake::oval(RS, 48.0, 0.42), wake::tapered(wake::gold(), "Iron Gall Quill", 2.4, 0.5, 0.9));
	drawn.add(wake::oval(RS + vec2(0, 3), 38.0, 0.34), wake::tapered(wake::gold(), "Iron Gall Quill", 1.9, 0.5, 0.9));
	drawn.add(new_curve([RS + vec2(46, 10), RS + vec2(70, 40), RS + vec2(80, 64)]), wake::tapered(wake::gold(), "Iron Gall Quill", 1.4, 0.3, 0.8));
	let mark = story::moon_digits(story::halo_key());
	let MX = vec2(70, 1030);
	let moons = new_canvas();
	for (d, i) in mark { moons.add(wake::moon_face(MX + vec2(26 + i * 35 + (i / 2) * 14, 0), 15.0, d, wake::gold())); }
	drawn.add(new_rectangle(MX + vec2(26 + 4.5 * 35 + 28, 0), 9.0 * 35 + 4 * 14 + 52.0, 48.0), wake::tapered(wake::gold(), "Iron Gall Quill", 1.6, 0.5, 0.9));
	drawn.add(moons)
};

journal_entry.add(story::page("ringhead", [sky, far, water, rim, giant, masts_c, mist, head, mud, steps_c, posts, her], 400, 25.0, #{ over: sketch }));

// ==== unwound ====

// The first night: the Unwound. A ribbon wound round and round on
// nothing, in the shape of a hooded woman, the night showing through it
// between the windings and the far side of its windings dim inside; where
// her face should be the ribbon is wound so tight it shows the face that
// is not there, and at its crown, wound in like a jewel, a piece of the
// moon. As it walks it comes undone: its end trails out over the water to
// Ysolt, written all along (a scytale's strip, to wind on the Weaver's
// spindle), and the very end, which it left her, is tied in five knots
// (the Weaver's hour).

seed(223);

let secrets = chain("wake").run();
// the piece of her wound in at its brow, in the hood's dark
let piece = wake::shard(story::shard_of("unwound"), vec2(781, 208), 50.0, -0.2, story::piece_letter("unwound"));
let strip_text = secrets.text("strip.cipher_text");

const UNWOUND_W = 1200.0;
const UNWOUND_H = 1600.0;
const UNWOUND_HORIZON = 1004.0;
const UNWOUND_CX = 780.0;
let FACE = vec2(780, 318);
const UNWOUND_FRX = 56.0;
const UNWOUND_FRY = 70.0;
let YSOLT = vec2(196, 1502);

// The figure's middle and half its width at a height.
fn mid_x(y) { global::UNWOUND_CX + 12.0 * (y / 210.0).sin() }
fn half_w(y) {
	let t = [[176.0, 0.0], [196.0, 42.0], [236.0, 80.0], [300.0, 94.0], [356.0, 100.0], [396.0, 140.0], [440.0, 150.0], [520.0, 138.0], [640.0, 106.0], [760.0, 126.0], [900.0, 148.0], [1000.0, 160.0], [1090.0, 172.0]];
	for k in 0..t.len() - 1 {
		if y <= t[k + 1][0] {
			let f = (y - t[k][0]) / (t[k + 1][0] - t[k][0]);
			return t[k][1] + (t[k + 1][1] - t[k][1]) * f;
		}
	}
	t[t.len() - 1][1]
}
// A winding's arc across the figure at height y, from x0 to x1 of its
// width (-1 to 1), its front bowed down (or the back, up), n points.
fn winding(y, x0, x1, front, n) {
	let c = mid_x(y);
	let w = half_w(y);
	let bow = if front { 0.2 } else { -0.16 };
	let tilt = if front { 7.0 } else { -5.0 };
	let pts = (0..=n).map(|j| {
		let u = x0 + (x1 - x0) * j / n;
		vec2(c + w * u, y + w * bow * (1.0 - u * u) + tilt * u)
	});
	pts
}

// ---- the night ----

let sky = new_canvas();
sky.add(wake::wash(wake::rect(-30, -30, UNWOUND_W + 30, UNWOUND_HORIZON + 16), new_path(), wake::indigo(), #{ w: 42.0 }));
sky.add(wake::wash(wake::rect(-30, -30, UNWOUND_W + 30, 560), new_path(), wake::night(), #{ w: 42.0, gap: 24.0, lo: 0.45, hi: 0.75 }));
sky.add(wake::haze([vec2(-60, UNWOUND_HORIZON - 36), vec2(UNWOUND_W + 60, UNWOUND_HORIZON - 30)], 150.0, wake::teal(), 0.45));
sky.add(wake::stars(4, 80, UNWOUND_W, 30, 900, new_path().append([wake::rect(-100, 200, 500, 820), wake::rect(UNWOUND_CX - 200, 150, UNWOUND_CX + 200, 3000)])), wake::starlight());
sky.add(wake::far_moon(vec2(330, 912), 40.0));

let far = new_canvas();
let hills = [vec2(-30, UNWOUND_HORIZON + 4)];
for j in 0..=80 {
	let x = -30 + (UNWOUND_W + 60) * j / 80.0;
	hills.push(vec2(x, UNWOUND_HORIZON - 3 - 10 * (x * 0.009 + 0.6).sin().abs() - 3 * (x * 0.05).sin()));
}
hills.push(vec2(UNWOUND_W + 30, UNWOUND_HORIZON + 4));
far.add(wake::velvet(shapes::closed(hills), new_path(), wake::night(), #{ w: 6.0 }));

// ---- the water ----

let water = new_canvas();
water.add(wake::wash(wake::rect(-30, UNWOUND_HORIZON + 2, UNWOUND_W + 30, UNWOUND_H + 30), new_path(), wake::sea(), #{ w: 32.0 }));
water.add(wake::wash(wake::rect(-30, 1300, UNWOUND_W + 30, UNWOUND_H + 30), new_path(), wake::night(), #{ w: 32.0, gap: 24.0, lo: 0.35, hi: 0.6 }));
let lit_d = 60 * (1300 - UNWOUND_HORIZON) / (UNWOUND_H - UNWOUND_HORIZON);
let lit = shapes::closed([vec2(UNWOUND_CX - 120, UNWOUND_HORIZON), vec2(UNWOUND_CX + 120, UNWOUND_HORIZON), vec2(UNWOUND_CX + 120 + lit_d, 1300), vec2(UNWOUND_CX - 120 - lit_d, 1300)]);
let ripples = wake::ripples(6, 340, UNWOUND_W, UNWOUND_HORIZON, UNWOUND_H, 50, lit, 0.35);
water.add(ripples.dark, wake::ripple_pen()).add(ripples.gold, wake::gold_ripple_pen(2.0));

// ---- the Unwound ----

let figure = new_canvas();
figure.add(wake::halo(vec2(UNWOUND_CX, 560), 120.0, 440.0, 6, wake::gilt(), 0.9, #{ strength: 0.14 }));
// the far side of its wrappings, dim, seen between the falls of ribbon
for b in [[676.0, 888.0, 556.0, 30.0], [624.0, 956.0, 878.0, 44.0], [560.0, 1000.0, 990.0, 40.0]] {
	let x0 = b[0]; let x1 = b[1]; let y0 = b[2]; let m = (x0 + x1) / 2.0; let h = (x1 - x0) / 2.0;
	wake::ribbon(figure, [vec2(x0, y0), vec2(m - h * 0.55, y0 - b[3] * 0.8), vec2(m, y0 - b[3]), vec2(m + h * 0.55, y0 - b[3] * 0.8), vec2(x1, y0)], #{ w: 24.0, dim: true });
}
// the hood's dark, the face wound in it
figure.add(wake::velvet(wake::oval(FACE + vec2(0, -12), UNWOUND_FRX + 30.0, (UNWOUND_FRY + 58.0) / (UNWOUND_FRX + 30.0)), new_path(), wake::night(), #{ w: 7.0 }));
// the falls of the gown: from the shoulders, gathered at the waist,
// flaring to the water
let falls = [
	[[vec2(740, 720), vec2(650, 860), vec2(540, 990), vec2(452, 1064)], 50.0, -1.1, 0.5],
	[[vec2(830, 720), vec2(924, 856), vec2(1030, 984), vec2(1108, 1060)], 50.0, 1.2, 0.6],
	[[vec2(688, 486), vec2(718, 600), vec2(738, 700), vec2(694, 860), vec2(604, 982), vec2(526, 1062)], 58.0, 0.8, 0.2],
	[[vec2(874, 486), vec2(846, 600), vec2(830, 700), vec2(878, 860), vec2(962, 980), vec2(1044, 1060)], 56.0, -0.7, 0.3],
	[[vec2(744, 470), vec2(754, 600), vec2(762, 700), vec2(742, 862), vec2(704, 982), vec2(662, 1068)], 50.0, -0.9, 0.1],
	[[vec2(818, 470), vec2(812, 600), vec2(806, 700), vec2(826, 862), vec2(852, 982), vec2(874, 1070)], 50.0, 1.0, -0.2],
];
for f in falls { wake::ribbon(figure, f[0], #{ w: f[1], turns: f[2], twist: f[3] }); }
// its wrappings round and round on nothing, the lowest coming loose
wake::ribbon(figure, [vec2(676, 556), vec2(730, 580), vec2(782, 588), vec2(836, 580), vec2(888, 556)], #{ w: 34.0, turns: 0.3 });
wake::ribbon(figure, [vec2(712, 694), vec2(748, 712), vec2(786, 718), vec2(824, 712), vec2(860, 694)], #{ w: 30.0, turns: -0.2 });
wake::ribbon(figure, [vec2(624, 878), vec2(704, 914), vec2(792, 926), vec2(880, 912), vec2(956, 872)], #{ w: 40.0, turns: -0.4 });
wake::ribbon(figure, [vec2(560, 990), vec2(672, 1030), vec2(792, 1040), vec2(910, 1024), vec2(990, 972), vec2(1024, 904)], #{ w: 34.0, turns: 0.9, end: "swallow" });
// the hood: two falls over the head, meeting at its peak, the peak's end
// streaming back
wake::ribbon(figure, [vec2(700, 540), vec2(674, 430), vec2(668, 320), vec2(688, 228), vec2(730, 176), vec2(778, 154)], #{ w: 62.0, turns: 0.22, twist: -0.3 });
wake::ribbon(figure, [vec2(866, 540), vec2(890, 430), vec2(894, 320), vec2(872, 230), vec2(828, 178), vec2(778, 154)], #{ w: 58.0, turns: -0.18, twist: 0.35 });
wake::ribbon(figure, [vec2(778, 156), vec2(806, 124), vec2(856, 108), vec2(916, 114), vec2(968, 96)], #{ w: 48.0, turns: 0.65, end: "swallow" });
// loose ends lifting off its shoulders like flame
for f in [
	[[vec2(690, 470), vec2(626, 430), vec2(582, 350), vec2(572, 262), vec2(606, 172)], 46.0, 0.9],
	[[vec2(676, 560), vec2(602, 560), vec2(544, 502), vec2(514, 424), vec2(524, 342)], 36.0, -1.2],
	[[vec2(876, 470), vec2(944, 420), vec2(990, 332), vec2(996, 240), vec2(1046, 168)], 46.0, -0.8],
	[[vec2(890, 580), vec2(980, 570), vec2(1050, 502), vec2(1090, 422), vec2(1098, 334)], 36.0, 1.3],
	[[vec2(884, 690), vec2(966, 700), vec2(1040, 662), vec2(1112, 620)], 28.0, 0.8],
] { wake::ribbon(figure, f[0], #{ w: f[1], turns: f[2], end: "swallow" }); }
// the face that is not there: the ribbon wound tight over brow, eyes,
// nose, lips and chin, each turn bent by what it covers
let face = new_path();
let shade = new_path();
let fy = FACE.y - UNWOUND_FRY + 6.0;
while fy < FACE.y + UNWOUND_FRY - 4.0 {
	let t = (fy - FACE.y) / UNWOUND_FRY;
	let rx = UNWOUND_FRX * (1.0 - t * t).max(0.0).sqrt() * (if t > 0.35 { 1.0 - (t - 0.35) * 0.5 } else { 1.0 });
	let pts = (0..=24).map(|j| {
		let u = -1.0 + j / 12.0;
		let x = rx * u;
		let d = rx * 0.12 * (1.0 - u * u);
		if t > -0.38 && t < -0.12 { d -= 5.0 * (-((x.abs() - 20.0) / 8.0) * ((x.abs() - 20.0) / 8.0)).exp(); }
		if t > -0.25 && t < 0.28 { d += 7.0 * (-(x / 7.0) * (x / 7.0)).exp() * (1.0 - ((t - 0.02) / 0.27).abs()); }
		if t > 0.38 && t < 0.56 { d += 3.0 * (-(x / 16.0) * (x / 16.0)).exp(); }
		vec2(FACE.x + x, fy + d)
	});
	face.append(new_tube(pts, 7.5));
	shade.append(new_polyline(pts.extract(0, 4)));
	shade.append(new_polyline(pts.extract(21, 4)));
	fy += 9.5;
}
wake::gold_leaf(figure, face, #{ leaf: 2.4, edge: 0.7 });
figure.add(shade, wake::even(wake::bronze(), "Ink Pen", 4.5, 0.55, 0.8));
// shut lids, the shadow under the brow, the line of the lips
let lids = new_path().append([-1.0, 1.0].map(|s| {
	let e = FACE + vec2(s * 22.0, -16.0);
	new_curve([e + vec2(-10, -1), e + vec2(0, 4), e + vec2(10, -1)])
}));
lids.append(new_curve([FACE + vec2(-11, 32), FACE + vec2(-4, 34), FACE + vec2(0, 33), FACE + vec2(4, 34), FACE + vec2(11, 32)]));
lids.append(new_curve([FACE + vec2(5, -8), FACE + vec2(7, 6), FACE + vec2(3, 14)]));
figure.add(lids, wake::tapered("#2a1606", "Ink Pen", 2.4, 0.4, 0.95));

// ---- its end over the water, written all along, to her hand ----

let ribbon_c = new_canvas();
wake::ribbon(ribbon_c, [vec2(650, 1058), vec2(606, 1120), vec2(566, 1200), vec2(592, 1268)], #{ w: 30.0, turns: 1.0, leaf: 0.0 });
let course = shapes::curve([vec2(592, 1268), vec2(660, 1326), vec2(860, 1362), vec2(1040, 1400), vec2(1090, 1478), vec2(960, 1540), vec2(700, 1530), vec2(480, 1500), vec2(330, 1470)], 18);
let course_line = new_polyline(course);
let total = course_line.length();
ribbon_c.add(new_polyline(course), wake::even(wake::night(), "Airbrush", 70.0, 0.3, 0.45));
let band = new_tube(course, 30.0);
wake::gold_leaf(ribbon_c, band, #{ leaf: 0.0, edge: 1.4 });
let hems = new_path();
hems.append(new_polyline(shapes::offset(course, 11.0)));
hems.append(new_polyline(shapes::offset(course, -11.0)));
ribbon_c.add(hems, wake::even(wake::bronze(), "Ink Pen", 0.9, 0.5, 0.75));
// the letters, from the knotted end (hers) back toward it, a step apart
let n = strip_text.len();
let step = 18.6;
let start = total - 40.0;
let letters = new_canvas();
let ink = #{ style: wake::even("#1c1006", "Ink Pen", 1.8, 0.85, 0.95), type: new_type_style(glyphset("plain"), 21.0) };
for i in 0..n {
	let q = course_line.point_at(start - i * step);
	letters.add(write_at(strip_text.sub_string(i, 1), q.position, ink + #{ turn: q.angle + PI() }));
}
ribbon_c.add(letters);
// the very end: narrowed to a cord, five knots, in her hand
let tail_at = [vec2(330, 1470), vec2(302, 1446), vec2(274, 1420), vec2(248, 1400), vec2(224, 1388)];
let tail = shapes::curve(tail_at, 8);
ribbon_c.add(new_tube(tail_at, [24.0, 14.0, 9.0, 8.0, 6.0]).hatch(1.6, #{ angle: [0.3] }), wake::even(wake::gold(), "Ink Pen", 2.0, 0.8, 0.95));
let knots = new_path();
for j in 0..5 {
	let q = tail[6 + j * 6];
	knots.append(wake::oval(q, 6.0, 0.9));
	knots.append(new_curve([q + vec2(-6, 4), q + vec2(0, -3), q + vec2(6, 4)]));
}
ribbon_c.add(knots, wake::even("#3a2408", "Ink Pen", 1.8, 0.7, 0.95));

// ---- Ysolt at the quay's foot, the end of it in her hand; no shadow ----

let quay = new_canvas();
let stone = shapes::closed([vec2(-30, 1500), vec2(246, 1494), vec2(284, 1540), vec2(266, UNWOUND_H + 30), vec2(-30, UNWOUND_H + 30)]);
quay.add(wake::velvet(stone, new_path(), "#0c1118", #{ w: 7.0 }));
let courses = new_path().append([1520.0, 1552.0, 1584.0].map(|yy| new_line(vec2(-30, yy), vec2(256 + (yy - 1500) * 0.3, yy - 2))));
quay.add(courses, wake::tapered(wake::teal(), "Ink Pen", 1.4, 0.3, 0.7));
quay.add(new_polyline([vec2(-30, 1501), vec2(246, 1495), vec2(284, 1540)]), wake::tapered(wake::glow(), "Ink Pen", 2.2, 0.5, 0.9));
// a bollard on the quay, its shadow thrown from the ribbon's gold
let bollard = shapes::closed(shapes::loop_curve([vec2(60, 1500), vec2(58, 1466), vec2(66, 1456), vec2(84, 1456), vec2(92, 1466), vec2(90, 1500)], 5));
quay.add(wake::velvet(bollard, new_path(), "#140f0c", #{ w: 4.0 }));
quay.add(new_line(vec2(88, 1494), vec2(88, 1462)), wake::tapered(wake::bronze(), "Rough Ink", 2.4, 0.4, 0.9));
for k in 0..5 {
	let t0 = k / 5.0;
	quay.add(new_line(vec2(70 - 120 * t0, 1500 + 6 * t0), vec2(70 - 120 * (t0 + 0.2), 1500 + 6 * (t0 + 0.2))), new_style(new_brush_style(wake::night(), "Airbrush", #{ brush_size: 22.0 + 10.0 * t0, min_pressure: 0.8 * (1.0 - t0 * 0.8), max_pressure: 0.9 * (1.0 - t0 * 0.8), pressure_profile: "constant" }), new_handwriting_style()));
}
let her = new_canvas();
let f = YSOLT;
let at = |x, y| f + vec2(x, y) * 1.8;
her.add(wake::halo(f + vec2(0, -90), 40.0, 170.0, 4, wake::glow(), 0.9, #{ strength: 0.3 }));
let dress = shapes::closed(shapes::loop_curve([at.call(-8, -86), at.call(8, -86), at.call(10, -64), at.call(18, -30), at.call(26, -2), at.call(0, 2), at.call(-25, 0), at.call(-15, -30), at.call(-9, -64)], 6));
let hair = shapes::closed(shapes::loop_curve([at.call(-8, -104), at.call(5, -106), at.call(9, -96), at.call(6, -86), at.call(1, -70), at.call(-5, -54), at.call(-11, -64), at.call(-11, -86)], 6));
let her_head = wake::oval(at.call(1, -96), 8.0 * 1.8, 1.2);
let arm = new_tube([at.call(7, -82), at.call(14, -68), at.call(15, -64)], [6.0 * 1.8, 5.0 * 1.8, 4.0 * 1.8]);
her.add(wake::velvet(new_path().append(dress).append(hair).append(her_head).append(arm), new_path(), wake::night(), #{ w: 3.6 }));
let lit_edge = new_path();
lit_edge.append(new_curve([at.call(10, -64), at.call(18, -30), at.call(26, -2)]));
lit_edge.append(new_curve([at.call(5, -106), at.call(9, -96), at.call(6, -86)]));
her.add(lit_edge, wake::tapered(wake::gold(), "Ink Pen", 1.8, 0.3, 0.85));

// ---- her writing, over it all, and the page ----

journal_entry.add(story::page("unwound", [sky, far, water, figure, piece.canvas, ribbon_c, quay, her], 410, 25.0));

// ==== chambered ====

// The first night: the Chambered. A shell as big as a house, coiled like a
// ram's horn, risen out of the bay on the horizon and cut open: chamber by
// chamber a face in each, a woman's at its mouth and each further in less
// like one, its top turned to the shell's heart. Some watch Ysolt and some
// will not: their eyes, open and shut, are Bacon's two kinds, read from
// the mouth in, the eye nearer the mouth first (NO FACE). Past the last
// face, in the first chamber of the whorl inside, a piece of the moon. Its
// outer wall is striped short and long from the mouth in, Morse (PEARLS,
// the Finder's, which show how to read the eyes). Out of its mouth come
// two white arms: one gives Ysolt a mask, the other holds down to her a
// ladder of words, FACE to a rung drowned (the posy's lost word).

seed(331);

let secrets = chain("wake").run();
let eyes = secrets.get("faces.marks").value();
let stripes = secrets.get("stripes.marks").value();

const CHAMBERED_W = 1200.0;
const CHAMBERED_H = 1600.0;
const CHAMBERED_HORIZON = 1010.0;
const CHAMBERED_CX = 770.0;
const CHAMBERED_CY = 560.0;
const CHAMBERED_R = 500.0;
const CHAMBERED_B = 0.12549;
const CHAMBERED_TM = 2.25;
const CHAMBERED_BODY = 1.0;
let C = vec2(CHAMBERED_CX, CHAMBERED_CY);
let YSOLT = vec2(150, 1502);
const CHAMBERED_K = 1.8;
let LOOK = YSOLT + vec2(2, -173);

// The shell: a spiral growing 2.2 times a turn, its mouth at angle TM.
fn rad(t) { global::CHAMBERED_R * (global::CHAMBERED_B * (t - global::CHAMBERED_TM)).exp() }
fn chambered_sp(t, f) { vec2(global::CHAMBERED_CX, global::CHAMBERED_CY) + shapes::polar(t) * (rad(t) * f) }

// A face in its chamber at `at`, its frame turned phi (its top toward the
// shell's heart), hw half its width and hh half its height, a its
// strangeness (0 a woman's, 1 nothing there is a word for), its eyes
// [nearer the mouth, further] (0 open, 1 shut) looking toward `look`.
// Draws into c: ink on the bare paper, irises in her song. Gives the hair
// (gold, for the dark about it).
fn chamber_face(c, at, phi, hw, hh, a, eyes, look, sd) {
	let P = |x, y| at + vec2(x, y).rotated(phi);
	let lw = max(hw * 0.014, 0.5);
	let ink = new_path();
	let rim = (0..64).map(|j| {
		let s = 2.0 * PI() * j / 64.0;
		let up = s.cos();
		let frill = 1.0 + max(a - 0.6, 0.0) * 0.22 * (s * 9.0).cos();
		let x = hw * s.sin() * frill * (if up < 0.0 { 1.0 - (0.34 - 0.22 * a) * up * up } else { 1.0 + 0.16 * a * up });
		let y = -hh * up * frill * (if up > 0.0 { 1.0 + 0.22 * a } else { 1.0 - 0.08 * a });
		P.call(x, y)
	});
	ink.append(shapes::shape(rim));
	// the strangest: a second skin inside the first
	if a > 0.62 {
		let inner = (0..48).map(|j| {
			let s = 2.0 * PI() * j / 48.0;
			P.call(hw * 0.82 * s.sin(), -hh * 0.86 * s.cos() * (if s.cos() > 0.0 { 1.0 + 0.22 * a } else { 0.92 }))
		});
		ink.append(shapes::shape(inner));
	}
	let ex = hw * (0.40 + 0.04 * a);
	let ey = -hh * (0.10 + 0.06 * a);
	let L = hw * (0.50 + 0.30 * a);
	let lids = new_path();
	for s in [-1.0, 1.0] {
		let which = if s < 0.0 { 0 } else { 1 };
		let tilt = -s * 0.32 * a;
		let E = |u, v| P.call(s * ex + u * tilt.cos() - v * tilt.sin(), ey + u * tilt.sin() + v * tilt.cos());
		if eyes[which] == 0 {
			let e_at = P.call(s * ex, ey);
			let e = art::eye(e_at, L, #{ angle: phi + tilt, openness: 0.36 + 0.1 * a, gaze_angle: (look - e_at).angle(), gaze: 0.6, seed: sd * 2 + which, messiness: 0.15 });
			c.add(e.wash, wake::even(wake::song(), "Ink Pen", max(e.iris_radius * 0.14, 0.5), 0.8, 0.95));
			c.add(e.rim, wake::even(wake::glow(), "Ink Pen", max(e.iris_radius * 0.05, 0.4), 0.7, 0.9));
			c.add(e.lines, wake::even(wake::card_ink(), "Ink Pen", lw * 1.1, 0.75, 0.95));
		} else {
			let lid = (0..=10).map(|j| {
				let u = -L / 2.0 + L * j / 10.0;
				E.call(u, (1.0 - (2.0 * u / L) * (2.0 * u / L)) * L * 0.13)
			});
			lids.append(new_polyline(lid));
			for u in [-0.3, -0.1, 0.1, 0.3] {
				let v = (1.0 - 4.0 * u * u) * L * 0.13;
				lids.append(new_line(E.call(u * L, v), E.call(u * L * 1.12, v + L * 0.13)));
			}
			let crease = (0..=8).map(|j| {
				let u = -0.4 * L + 0.8 * L * j / 8.0;
				E.call(u, -(1.0 - (2.0 * u / L) * (2.0 * u / L)) * L * 0.1 - L * 0.06)
			});
			ink.append(new_polyline(crease));
		}
		// a woman's brows
		if a < 0.45 { ink.append(new_curve([P.call(s * (ex - L * 0.55), ey - L * 0.36), P.call(s * ex, ey - L * 0.52), P.call(s * (ex + L * 0.46), ey - L * 0.4)])); }
		// further in, ridges down the cheeks, and the jaw parting
		if a > 0.5 { ink.append(new_curve([P.call(s * hw * 0.64, ey + L * 0.22), P.call(s * hw * 0.5, hh * 0.18), P.call(s * hw * 0.3, hh * 0.46)])); }
		if a > 0.84 { ink.append(new_curve([P.call(s * hw * 0.46, hh * 0.56), P.call(s * hw * 0.3, hh * 0.8), P.call(s * hw * 0.1, hh * 1.0)])); }
	}
	c.add(lids, wake::tapered(wake::card_ink(), "Ink Pen", lw * 1.2, 0.5, 0.95));
	// the nose: a woman's, then only its slits, then none
	if a < 0.3 {
		ink.append(new_curve([P.call(hw * 0.04, ey + L * 0.18), P.call(hw * 0.1, hh * 0.22), P.call(hw * 0.03, hh * 0.32), P.call(-hw * 0.08, hh * 0.3)]));
	} else if a < 0.76 {
		for s in [-1.0, 1.0] { ink.append(new_line(P.call(s * hw * 0.05, hh * 0.27), P.call(s * hw * 0.12, hh * 0.31))); }
	}
	// the mouth: lips, then a slit, then gills where it was
	if a < 0.4 {
		ink.append(new_curve([P.call(-hw * 0.3, hh * 0.5), P.call(-hw * 0.12, hh * 0.45), P.call(0, hh * 0.48), P.call(hw * 0.12, hh * 0.45), P.call(hw * 0.3, hh * 0.5)]));
		ink.append(new_curve([P.call(-hw * 0.28, hh * 0.505), P.call(0, hh * 0.525), P.call(hw * 0.28, hh * 0.505)]));
		ink.append(new_curve([P.call(-hw * 0.2, hh * 0.56), P.call(0, hh * 0.63), P.call(hw * 0.2, hh * 0.56)]));
	} else if a < 0.76 {
		ink.append(new_curve([P.call(-hw * 0.22, hh * 0.52), P.call(0, hh * 0.545), P.call(hw * 0.22, hh * 0.52)]));
		for s in [-1.0, 1.0] { ink.append(new_line(P.call(s * hw * 0.22, hh * 0.47), P.call(s * hw * 0.22, hh * 0.58))); }
	} else {
		for y in [0.3, 0.42, 0.54] {
			for s in [-1.0, 1.0] { ink.append(new_curve([P.call(s * hw * 0.1, hh * y), P.call(s * hw * 0.26, hh * (y - 0.03)), P.call(s * hw * 0.42, hh * (y + 0.04))])); }
		}
	}
	// the brow drawing up into ridges, more of them the further in
	if a > 0.28 {
		let n = 1 + ((a - 0.28) * 6.0).floor().to_int();
		for i in 0..n {
			let y = -hh * (0.42 + 0.13 * i);
			let wdt = 0.62 - 0.06 * i;
			ink.append(new_curve([P.call(-hw * wdt, y + hh * 0.07), P.call(0, y - hh * 0.04), P.call(hw * wdt, y + hh * 0.07)]));
		}
	}
	c.add(ink, wake::even(wake::card_ink(), "Ink Pen", lw, 0.7, 0.92));
	// a woman's hair, loose in the dark
	let hair = new_path();
	if a < 0.2 {
		let n = if a < 0.01 { 11 } else { 5 };
		for i in 0..n {
			let s = -1.25 + 2.5 * i / (n - 1);
			let base = vec2(hw * s.sin() * 0.98, -hh * s.cos() * 0.98);
			let out = vec2(s.sin(), -s.cos());
			let side = vec2(-out.y, out.x);
			let len = hh * (0.7 + 0.5 * chance::of(sd, i, 1)) * (if a < 0.01 { 1.4 } else { 0.8 });
			hair.append(new_curve([P.call(base.x, base.y), P.call(base.x + out.x * len * 0.35 + side.x * 8.0, base.y + out.y * len * 0.35 + side.y * 8.0), P.call(base.x + out.x * len * 0.7 - side.x * 10.0, base.y + out.y * len * 0.7 - side.y * 10.0), P.call(base.x + out.x * len + side.x * 6.0, base.y + out.y * len + side.y * 6.0)]));
		}
	}
	hair
}

// The outline of a face as chamber_face draws it, grown by g: a hole to
// keep the dark off it.
fn face_hole(at, phi, hw, hh, a, g) {
	let rim = (0..48).map(|j| {
		let s = 2.0 * PI() * j / 48.0;
		let up = s.cos();
		let frill = 1.0 + max(a - 0.6, 0.0) * 0.22 * (s * 9.0).cos();
		let x = (hw * frill + g) * s.sin() * (if up < 0.0 { 1.0 - (0.34 - 0.22 * a) * up * up } else { 1.0 + 0.16 * a * up });
		let y = -(hh * frill + g) * up * (if up > 0.0 { 1.0 + 0.22 * a } else { 1.0 - 0.08 * a });
		at + vec2(x, y).rotated(phi)
	});
	shapes::closed(rim)
}

// ---- where everything is ----

let DT = (2.0 * PI() - CHAMBERED_BODY) / 14.0;
// the faces: the woman's in the body chamber, fourteen more inward
let faces = (0..15).map(|k| {
	let t = if k == 0 { CHAMBERED_TM - CHAMBERED_BODY * 0.5 } else { CHAMBERED_TM - CHAMBERED_BODY - (k - 0.5) * DT - 0.28 * DT };
	let r_out = rad(t);
	let r_in = r_out / 2.2;
	let r_mid = (r_out + r_in) / 2.0;
	let hh = if k == 0 { 76.0 } else { 0.31 * (r_out - r_in) };
	let hw = if k == 0 { 60.0 } else { min(0.33 * r_mid * DT, 0.8 * hh) };
	let at = C + shapes::polar(t) * (r_mid + (if k == 0 { 6.0 } else { 0.0 }));
	#{ at: at, phi: t - PI() / 2.0, hw: hw, hh: hh, a: k / 14.0, eyes: [eyes[2 * k], eyes[2 * k + 1]] }
});
// the piece of her, past the last face
let t_piece = CHAMBERED_TM - 2.0 * PI() - DT * 0.62;
let r_po = rad(t_piece);
let piece_at = C + shapes::polar(t_piece) * ((r_po + r_po / 2.2) / 2.0);
let piece = wake::shard(story::shard_of("chambered"), piece_at, 44.0, t_piece, story::piece_letter("chambered"));

// the arms: one out of the mouth and down to her with the mask, one over
// the lip, holding the ladder
let MASK = vec2(234, 1318);
let arm_a = [vec2(604, 798), vec2(522, 846), vec2(432, 920), vec2(372, 1000), vec2(330, 1100), vec2(298, 1186), vec2(276, 1246)];
let arm_a_w = [36.0, 34.0, 30.0, 27.0, 25.0, 22.0, 19.0];
let arm_b = [vec2(566, 878), vec2(528, 920), vec2(502, 966), vec2(492, 1004)];
let arm_b_w = [30.0, 27.0, 24.0, 20.0];
let fingers_a = (0..4).map(|i| {
	let x = -16.0 + 11.0 * i;
	[MASK + vec2(x + 14.0, -64.0), MASK + vec2(x + 8.0, -50.0), MASK + vec2(x + 2.0, -38.0)]
});
let thumb_a = [MASK + vec2(40, -40), MASK + vec2(38, -22), MASK + vec2(30, -6)];
let fingers_b = (0..3).map(|i| [vec2(486, 1002 + i * 11), vec2(470, 1006 + i * 11), vec2(460, 1012 + i * 11)]);
let arm_shape = |g| {
	let p = new_path();
	p.append(new_tube(arm_a, arm_a_w.map(|w| w + g * 2.0)));
	p.append(new_tube(arm_b, arm_b_w.map(|w| w + g * 2.0)));
	for f in fingers_a { p.append(new_tube(f, [9.0 + g * 2.0, 8.0 + g * 2.0, 7.0 + g * 2.0])); }
	p.append(new_tube(thumb_a, [10.0 + g * 2.0, 9.0 + g * 2.0, 7.0 + g * 2.0]));
	for f in fingers_b { p.append(new_tube(f, [9.0 + g * 2.0, 8.5 + g * 2.0, 7.0 + g * 2.0])); }
	p
};
let mask_shape = |g| wake::oval(MASK, 34.0 + g, (44.0 + g) / (34.0 + g));
// the shell's outline, grown by g
let outline_at = |g| {
	let pts = (0..=240).map(|j| {
		let t = CHAMBERED_TM - 2.0 * PI() + 2.0 * PI() * j / 240.0;
		chambered_sp(t, 1.04) + shapes::polar(t) * g
	});
	shapes::closed(pts)
};
let outline = outline_at.call(0.0);
// what the washes keep off: the shell (its own dark is laid in it), the
// arms and the mask (bare paper)
let bare_at = |g| outline_at.call(g).append(arm_shape.call(g)).append(mask_shape.call(g));

// ---- the night ----

let sky = wake::night_sky(CHAMBERED_W, CHAMBERED_HORIZON, 560, bare_at);
sky.add(wake::stars(4, 90, CHAMBERED_W, 20, 940, new_path().append([wake::rect(-100, 200, 500, 860), new_path().append(wake::oval(C, CHAMBERED_R * 0.8, 1.0)).append(outline).append(arm_shape.call(10.0))])), wake::starlight());
sky.add(wake::far_moon(vec2(990, 150), 38.0));

// ---- the bay ----

let water = wake::night_sea(CHAMBERED_W, CHAMBERED_H, CHAMBERED_HORIZON, 1300, bare_at, #{ bare: true });
let ripples = wake::ripples(6, 340, CHAMBERED_W, CHAMBERED_HORIZON, CHAMBERED_H, 50, wake::rect(520, CHAMBERED_HORIZON, 1110, 1170), 0.3);
let keep_clear = arm_shape.call(6.0).append(mask_shape.call(4.0)).append(outline);
water.add(ripples.dark.erase_inside(keep_clear, #{ fill_rule: "nonzero" }), wake::ripple_pen());
water.add(ripples.gold.erase_inside(keep_clear, #{ fill_rule: "nonzero" }), wake::gold_ripple_pen(1.8));

// ---- the shell ----

let shell = new_canvas();
// its chambers' dark, the faces, the piece and the arms left bare
let bare = new_path().append(piece.hole);
for f in faces { bare.append(face_hole(f.at, f.phi, f.hw, f.hh, f.a, 10.0)); }
bare.append(arm_shape.call(10.0));
shell.add(wake::velvet(outline, bare, wake::night(), #{ w: 6.0 }));
// the nacre's cold sheen along each chamber's floor
let sheen = new_path();
let sheen_pts = (0..=300).map(|j| chambered_sp(CHAMBERED_TM - 4.5 * PI() + 4.5 * PI() * j / 300.0, 0.93));
sheen.append(new_polyline(sheen_pts));
shell.add(sheen, wake::tapered(wake::glow(), "Ink Pen", 2.4, 0.3, 0.75));
// the faces
let hair = new_path().append(faces.map(|f, k| {
	chamber_face(shell, f.at, f.phi, f.hw, f.hh, f.a, f.eyes, LOOK, 40 + k)
}));
hair.erase_inside(arm_shape.call(4.0), #{ fill_rule: "nonzero" });
shell.add(hair, wake::tapered(wake::gold(), "Ink Pen", 1.5, 0.3, 0.9));
// the septa, each bowed back from the mouth, and the siphuncle threading them
let septa = new_path();
let siph = [];
let septa_t = (0..15).map(|k| CHAMBERED_TM - CHAMBERED_BODY - k * DT);
let j = 1;
while rad(CHAMBERED_TM - 2.0 * PI() - j * DT * 1.3) > 30.0 { septa_t.push(CHAMBERED_TM - 2.0 * PI() - j * DT * 1.3); j += 1; }
for t in septa_t {
	let ro = rad(t);
	let ri = ro / 2.2;
	let p0 = C + shapes::polar(t) * (ri * 1.02);
	let p1 = C + shapes::polar(t) * (ro * 0.98);
	let mid = C + shapes::polar(t - DT * 0.3) * ((ri + ro) / 2.0);
	septa.append(new_tube([p0, mid, p1], [max(ro * 0.022, 2.0), max(ro * 0.016, 1.6), max(ro * 0.022, 2.0)]));
	siph.push(C + shapes::polar(t - DT * 0.26) * (ri + (ro - ri) * 0.3));
}
septa.erase_inside(arm_shape.call(2.0), #{ fill_rule: "nonzero" });
wake::gold_leaf(shell, septa, #{ leaf: 0.0, edge: 0.6 });
let siph_clear = new_path().append(arm_shape.call(4.0)).append(piece.hole);
for f in faces { siph_clear.append(face_hole(f.at, f.phi, f.hw, f.hh, f.a, 6.0)); }
shell.add(new_polyline(siph).erase_inside(siph_clear, #{ fill_rule: "nonzero" }), wake::even(wake::glow(), "Ink Pen", 0.9, 0.6, 0.85));
// the wall, spiralling in from the mouth's lip to the heart, its outer turn
// striped short and long
let wall_pts = [];
let wall_w = [];
let n_wall = 260;
for j in 0..=n_wall {
	let t = CHAMBERED_TM - 5.5 * PI() + 5.5 * PI() * j / n_wall;
	wall_pts.push(chambered_sp(t, 1.0));
	wall_w.push(max(rad(t) * 0.068, 2.0));
}
let wall = new_tube(wall_pts, wall_w);
let wall_c = new_path().append(wall);
wall_c.erase_inside(arm_shape.call(2.0), #{ fill_rule: "nonzero" });
wake::gold_leaf(shell, wall_c, #{ leaf: 2.2, edge: 0.9 });
// the stripes: from the lip inward, a short one a dot, a long one a dash
let unit = 15.0;
let marks_at = [];
let s = 60.0;
let prev = -1;
for m in stripes {
	if m == 0 { s += unit * 2.0; } else {
		marks_at.push([s, m]);
		s += unit * 2.0;
	}
}
let stripe_p = new_path().append(marks_at.map(|q| {
	// the angle at arc length q[0] in from the lip: the spiral's arc is r dt
	// nearly
	let t = CHAMBERED_TM;
	let d = 0.0;
	while d < q[0] { t -= 0.002; d += rad(t) * 0.002 * 1.008; }
	let w = rad(t) * 0.068;
	let outer = C + shapes::polar(t) * (rad(t) + w * 0.5);
	let reach = if q[1] == 1 { 0.45 } else { 1.0 };
	let inner = C + shapes::polar(t) * (rad(t) + w * 0.5 - w * reach);
	new_line(outer, inner)
}));
shell.add(stripe_p, wake::even("#2a1606", "Rough Ink", 3.2, 0.85, 0.95));
// the bay about its foot
let foot = new_path().append((0..9).map(|k| {
	let y = CHAMBERED_HORIZON + 2 + k * 2.4;
	let x0 = 600 + 40 * chance::of(8, k, 1);
	new_line(vec2(x0, y), vec2(x0 + 140 + 200 * chance::of(8, k, 2), y + 1))
}));
shell.add(foot, wake::tapered(wake::glow(), "Ink Pen", 1.6, 0.3, 0.8));

// ---- the white arms, the mask ----

let arms = new_canvas();
let contour = new_path();
contour.append(new_tube(arm_a, arm_a_w));
contour.append(new_tube(arm_b, arm_b_w));
let skin = contour.copy();
arms.add(skin.hatch(9.0, #{ angle: [0.9], roughness: 1.5 }), wake::even(wake::bone(), "Ink Pen", 0.3, 0.3, 0.5));
let shade = new_path();
for pair in [[arm_a, arm_a_w], [arm_b, arm_b_w]] {
	let aw = pair[1];
	let mid = shapes::curve(pair[0], 6);
	for j in 1..mid.len() - 1 {
		if j % 2 == 1 { continue; }
		let tan = (mid[j + 1] - mid[j - 1]).normalized();
		let side = vec2(-tan.y, tan.x);
		let w = 0.5 * (aw[0] + (aw[aw.len() - 1] - aw[0]) * j / (mid.len() - 1));
		shade.append(new_curve([mid[j] + side * (w * 0.92), mid[j] + side * (w * 0.55) + tan * 2.0, mid[j] + side * (w * 0.15)]));
	}
}
arms.add(shade, wake::tapered(wake::bone(), "Ink Pen", 0.6, 0.3, 0.85));
arms.add(contour, wake::tapered(wake::card_ink(), "Ink Pen", 0.9, 0.5, 0.95));
// bone under the skin: the shade on the side from the moon, the elbow
let bone = new_path();
bone.append(new_curve(shapes::offset(arm_a, 8.0)));
bone.append(new_curve([vec2(380, 988), vec2(366, 1004), vec2(352, 1012)]));
bone.append(new_curve(shapes::offset(arm_b, 6.0)));
arms.add(bone, wake::tapered(wake::bone(), "Ink Pen", 1.4, 0.3, 0.85));
// the mask: her own face as a girl, its eyes holes onto the dark
let mask = new_path();
mask.append(mask_shape.call(0.0));
mask.append(new_curve([MASK + vec2(3, -6), MASK + vec2(5, 8), MASK + vec2(1, 12)]));
mask.append(new_curve([MASK + vec2(-9, 22), MASK + vec2(0, 25), MASK + vec2(9, 22)]));
mask.append(new_curve([MASK + vec2(-6, 27), MASK + vec2(0, 30), MASK + vec2(6, 27)]));
arms.add(mask, wake::even(wake::card_ink(), "Ink Pen", 0.8, 0.7, 0.92));
let holes_m = new_path().append([-1.0, 1.0].map(|s| wake::oval(MASK + vec2(s * 13.0, -8.0), 7.5, 0.5)));
arms.add(wake::velvet(holes_m, new_path(), wake::night(), #{ w: 2.4 }));
// a ribbon through it, tied behind
arms.add(new_curve([MASK + vec2(-34, -10), MASK + vec2(-46, -2), MASK + vec2(-52, 14), MASK + vec2(-46, 30)]), wake::tapered(wake::blood(), "Ink Pen", 1.6, 0.4, 0.9));
// her fingers over its rim, the thumb along its side
let hand = new_path().append(fingers_a.map(|f| new_tube(f, [9.0, 8.0, 7.0])));
hand.append(new_tube(thumb_a, [10.0, 9.0, 7.0]));
for f in fingers_b { hand.append(new_tube(f, [9.0, 8.5, 7.0])); }
arms.add(hand, wake::even(wake::card_ink(), "Ink Pen", 0.7, 0.7, 0.92));

// ---- the ladder of words, its last rung drowned ----

let ladder = new_canvas();
let LT = vec2(410, 958);
let RT = vec2(500, 968);
let LF = vec2(300, 1590);
let RF = vec2(470, 1598);
let SURFACE = 1468.0;
let rails = new_path();
rails.append(new_tube([LT, LF], [10.0, 14.0]));
rails.append(new_tube([RT, RF], [10.0, 14.0]));
let words = story::ladder();
let shown = story::ladder_shown();
let rungs_up = new_path();
let rungs_under = new_path();
let stubs = new_path();
let words_c = new_canvas();
for i in 0..7 {
	let t = 0.1 + 0.125 * i;
	let l = LT + (LF - LT) * t;
	let r = RT + (RF - RT) * t;
	let thick = 18.0 + 10.0 * t;
	let rung = new_tube([l, r], [thick, thick]);
	if i == 6 {
		rungs_under.append(rung);
	} else if shown[i] {
		rungs_up.append(rung);
		words_c.add(write_at(words[i], (l + r) / 2.0 + vec2(0, 1), wake::card_hand(13.0 + 8.0 * t) + #{ turn: (r - l).angle() }));
	} else {
		// broken off: a stub at each rail
		stubs.append(new_tube([l, l + (r - l) * 0.16], [thick, thick * 0.8]));
		stubs.append(new_tube([r, r + (l - r) * 0.12], [thick, thick * 0.8]));
	}
}
let rails_up = rails.copy().erase_inside(wake::rect(-30, SURFACE, CHAMBERED_W + 30, CHAMBERED_H + 40), #{ fill_rule: "nonzero" });
let rails_under = rails.copy().erase_inside(wake::rect(-30, -30, CHAMBERED_W + 30, SURFACE), #{ fill_rule: "nonzero" });
let grip = new_path().append(fingers_b.map(|f| new_tube(f, [11.0, 10.5, 9.0])));
rails_up.erase_inside(grip, #{ fill_rule: "nonzero" });
wake::gold_leaf(ladder, rails_under.append(rungs_under), #{ dim: true, edge: 0.6 });
wake::gold_leaf(ladder, rails_up, #{ leaf: 0.0, edge: 0.8 });
wake::gold_leaf(ladder, rungs_up, #{ leaf: 0.0, edge: 0.8 });
wake::gold_leaf(ladder, stubs, #{ leaf: 0.0, edge: 0.8 });
ladder.add(words_c);
// the surface where it goes under, rippling over the drowned rung
let under = new_path().append((0..14).map(|k| {
	let y = SURFACE + 4.0 + k * 9.0;
	let x0 = 280 + 30 * chance::of(9, k, 1);
	new_line(vec2(x0, y), vec2(x0 + 150 + 60 * chance::of(9, k, 2), y + 1))
}));
ladder.add(under, wake::tapered(wake::glow(), "Ink Pen", 1.8, 0.3, 0.85));

// ---- Ysolt at the quay's end, the mask held out to her; no shadow ----

let quay = wake::quay(246.0, 1500.0);
let her = wake::ysolt(YSOLT, CHAMBERED_K);

// ---- her writing, over it all, and the page ----

journal_entry.add(story::page("chambered", [sky, water, shell, piece.canvas, ladder, arms, quay, her], 400, 25.0));

// ==== finder ====

// The second night: the Finder, who is all hands. A wheel of black arms
// turning slowly on the water, and in every hand a thing that was lost,
// on each a tag on a string in Ysolt's own hand: WORD.LETTER into her
// first page, read round from the top as it turns (IT HELD ON TO YOU).
// Its topmost hand holds up the piece broken out of the Ringhead's ring,
// the posy's lost word on it still moved on (SVZA, back seven: LOST); one
// holds a piece of the moon; one is empty. Strings of pearls drift by,
// black and white, five of five (Bacon's two kinds: SEVEN, the Ringhead's
// shift). Its longest arm gives her the glove she lost at nine.

seed(512);

let secrets = chain("wake").run();
let tags = secrets.text("tags.references").split(" ");
let pearls = secrets.get("pearls.marks").value();
let posy = secrets.text("posy.cipher_text");
let lost = posy.sub_string(29, 4);

const FINDER_W = 1200.0;
const FINDER_H = 1600.0;
const FINDER_HORIZON = 1080.0;
const FINDER_CX = 810.0;
const FINDER_CY = 690.0;
let C = vec2(FINDER_CX, FINDER_CY);
let YSOLT = vec2(150, 1502);
const FINDER_K = 1.8;
const FINDER_N_ARMS = 16;

// A hand at `at`, its fingers toward the angle `dir`, s across, curled
// by `curl`: palm, four fingers, a thumb. Gives the closed shapes.
fn hand_shape(at, dir, s, curl, thumb_side) {
	let p = new_path();
	let f = shapes::polar(dir);
	let side = vec2(-f.y, f.x);
	p.append(shapes::closed(shapes::ellipse_points(at, s * 0.42, s * 0.36, 24).map(|q| at + (q - at).rotated(dir))));
	for i in 0..4 {
		let base = at + f * (s * 0.3) + side * (s * (-0.27 + 0.18 * i));
		let len = s * (0.62 + 0.1 * (i == 1 || i == 2).to_int());
		let mid = base + shapes::polar(dir + curl * 0.5) * (len * 0.55);
		let tip = mid + shapes::polar(dir + curl * 1.3) * (len * 0.5);
		p.append(new_tube([base, mid, tip], [s * 0.17, s * 0.15, s * 0.11]));
	}
	let tb = at + side * (thumb_side * s * 0.32) - f * (s * 0.05);
	let tm = tb + shapes::polar(dir + thumb_side * 1.1) * (s * 0.32);
	let tt = tm + shapes::polar(dir + thumb_side * 0.4) * (s * 0.26);
	p.append(new_tube([tb, tm, tt], [s * 0.2, s * 0.16, s * 0.12]));
	p
}

// n of x.

// A lost thing, upright at `at`, about s high: its gold, and its lines.
fn lost_thing(kind, at, s) {
	let gold = new_path();
	let lines = new_path();
	let u = s / 46.0;
	let q = |x, y| at + vec2(x, y) * u;
	switch kind {
		0 => {
			// a key
			gold.append(new_tube([q.call(0, -16), q.call(0, 20)], [5.0 * u, 5.0 * u]));
			gold.append(new_tube(shapes::ellipse_points(q.call(0, -22), 9.0 * u, 9.0 * u, 20) + [q.call(9, -22)], 4.0 * u));
			gold.append(shapes::closed([q.call(2, 10), q.call(10, 10), q.call(10, 14), q.call(2, 14)]));
			gold.append(shapes::closed([q.call(2, 16), q.call(8, 16), q.call(8, 20), q.call(2, 20)]));
		}
		1 => {
			// a shoe
			gold.append(shapes::closed(shapes::loop_curve([q.call(-8, -22), q.call(6, -22), q.call(7, 4), q.call(22, 10), q.call(24, 18), q.call(-10, 18), q.call(-12, 4)], 5)));
			lines.append(new_polyline([q.call(-8, -14), q.call(6, -14)]));
			lines.append(new_curve([q.call(-11, 12), q.call(6, 13), q.call(23, 14)]));
		}
		2 => {
			// a letter never sent, sealed
			gold.append(shapes::closed([q.call(-22, -14), q.call(22, -14), q.call(22, 14), q.call(-22, 14)]));
			lines.append(new_polyline([q.call(-22, -14), q.call(0, 4), q.call(22, -14)]));
		}
		3 => {
			// a doll
			gold.append(wake::disc(q.call(0, -16), 7.0 * u));
			gold.append(shapes::closed([q.call(-4, -9), q.call(4, -9), q.call(13, 20), q.call(-13, 20)]));
			lines.append(new_polyline([q.call(-4, -4), q.call(-13, 4)]));
			lines.append(new_polyline([q.call(4, -4), q.call(13, 4)]));
			lines.append(new_polyline([q.call(-3, -17), q.call(-1, -17)]));
			lines.append(new_polyline([q.call(1, -17), q.call(3, -17)]));
		}
		4 => {
			// a comb
			gold.append(shapes::closed([q.call(-22, -12), q.call(22, -12), q.call(22, -4), q.call(-22, -4)]));
			for i in 0..10 { gold.append(new_tube([q.call(-20 + 4.4 * i, -5), q.call(-20 + 4.4 * i, 12)], [2.2 * u, 1.6 * u])); }
		}
		5 => {
			// spectacles
			for x in [-11.0, 11.0] { gold.append(new_tube(shapes::ellipse_points(q.call(x, 0), 9.0 * u, 8.0 * u, 20) + [q.call(x + 9.0, 0)], 3.0 * u)); }
			gold.append(new_tube([q.call(-3, -1), q.call(0, -4), q.call(3, -1)], [2.4 * u, 2.4 * u, 2.4 * u]));
		}
		_ => {
			// a locket on its chain
			gold.append(wake::oval(q.call(0, 6), 11.0 * u, 1.25));
			lines.append(new_curve([q.call(-8, -2), q.call(-14, -20), q.call(0, -28), q.call(14, -20), q.call(8, -2)]));
			lines.append(new_curve([q.call(0, 12), q.call(-6, 4), q.call(-3, 0), q.call(0, 3), q.call(3, 0), q.call(6, 4), q.call(0, 12)]));
		}
	}
	#{ gold: gold, lines: lines }
}

// ---- where everything is ----

let angle_of = |j| -PI() / 2.0 + 2.0 * PI() * j / FINDER_N_ARMS;
let R_HUB = 64.0;
let R_WRIST = 232.0;
let R_HAND = 258.0;
let R_THING = 296.0;
let R_TAG = 362.0;
let kinds = [0, 1, 2, 3, 4, 5, 6, 0, 2, 1, 4, 3, 6];
// the tags, read round from the top: arms 1 to 13
let tag_at = (0..13).map(|i| C + shapes::polar(angle_of.call(i + 1)) * R_TAG);
let TAG_W = 74.0;
let TAG_H = 34.0;
let tag_rect = |at, g| new_rectangle(at, TAG_W + g * 2.0, TAG_H + g * 2.0);
// the pearls: five strings of five drifting on the bay
let pearl_at = [];
for st in 0..5 {
	let y0 = 1160.0 + st * 66.0;
	let x0 = 700.0 + 20.0 * chance::of(3, st, 1);
	for k in 0..5 {
		let u = (k + 0.5) / 5.0;
		pearl_at.push(vec2(x0 + 360.0 * u, y0 + 46.0 * (1.0 - (2.0 * u - 1.0) * (2.0 * u - 1.0)) + 6.0 * u));
	}
}
let R_PEARL = 13.0;
// the glove, on its longest arm's palm, held out to her
let GLOVE = vec2(272, 1286);
let glove_pts = [vec2(-14, 22), vec2(-16, 0), vec2(-22, -12), vec2(-20, -16), vec2(-12, -6), vec2(-11, -24), vec2(-7, -26), vec2(-5, -8), vec2(-3, -28), vec2(1, -28), vec2(2, -8), vec2(5, -26), vec2(9, -25), vec2(8, -6), vec2(12, -20), vec2(16, -18), vec2(12, 2), vec2(12, 22)];
let glove_shape = |g| shapes::closed(shapes::loop_curve(glove_pts.map(|p| GLOVE + p.rotated(-0.5) * (1.6 + g * 0.06)), 3));
let bare_at = |g| {
	let p = new_path().append(tag_at.map(|t| tag_rect.call(t, g)));
	for (b, i) in pearls { if b == 0 { p.append(wake::disc(pearl_at[i], R_PEARL + g)); } }
	p.append(glove_shape.call(g));
	p
};

// ---- the night ----

let sky = wake::night_sky(FINDER_W, FINDER_HORIZON, 600, bare_at);
sky.add(wake::stars(4, 110, FINDER_W, 20, 1040, new_path().append([wake::rect(-100, 200, 460, 900), new_circle(C, 410.0)])), wake::starlight());
sky.add(wake::far_moon(vec2(1080, 150), 36.0));

let water = wake::night_sea(FINDER_W, FINDER_H, FINDER_HORIZON, 1330, bare_at, #{ bare: true });
let ripples = wake::ripples(6, 320, FINDER_W, FINDER_HORIZON, FINDER_H, 50, wake::rect(FINDER_CX - 200, FINDER_HORIZON, FINDER_CX + 200, 1150), 0.35);
water.add(ripples.dark.erase_inside(bare_at.call(6.0), #{ fill_rule: "nonzero" }), wake::ripple_pen());
water.add(ripples.gold, wake::gold_ripple_pen(1.8));

// ---- the Finder ----

let finder = new_canvas();
finder.add(wake::halo(C, 80.0, 300.0, 5, wake::teal(), 1.0, #{ strength: 0.16 }));
let limbs = new_path();
let rims = new_path();
let bands = new_path();
let held_gold = new_path();
let held_lines = new_path();
let strings = new_path();
let tag_hooks = [];
for j in 0..FINDER_N_ARMS {
	let a = angle_of.call(j);
	let reach = if j == 0 { 1.22 } else { 1.0 };
	// each arm swept back a little, as a wheel turning
	let pts = [C + shapes::polar(a - 0.16) * R_HUB, C + shapes::polar(a - 0.2) * 130.0, C + shapes::polar(a - 0.1) * 190.0, C + shapes::polar(a) * (R_WRIST * reach)];
	limbs.append(new_tube(pts, [30.0, 24.0, 19.0, 16.0]));
	rims.append(new_polyline(shapes::offset(shapes::curve(pts, 6), 8.0)));
	let wrist = C + shapes::polar(a) * (R_WRIST * reach - 14.0);
	let across = shapes::polar(a + PI() / 2.0);
	bands.append(new_tube([wrist - across * 11.0, wrist + across * 11.0], [7.0, 7.0]));
	if j >= 1 && j <= 13 {
		let t = lost_thing(kinds[j - 1], C + shapes::polar(a) * R_THING, 40.0);
		held_gold.append(t.gold);
		held_lines.append(t.lines);
		let d = shapes::polar(a);
		let edge = min((TAG_W / 2.0) / max(d.x.abs(), 0.01), (TAG_H / 2.0) / max(d.y.abs(), 0.01));
		let hook = tag_at[j - 1] - d * (edge - 6.0);
		let from = C + d * (R_THING + 22.0);
		strings.append(new_curve([from, (from + hook) / 2.0 + vec2(0, 5), hook]));
		tag_hooks.push(hook);
	}
}
// the hub: rings of gold about a dark heart, the arms' roots
let hub = new_path().append(wake::disc(C, R_HUB + 6.0));
finder.add(wake::velvet(hub, new_path(), wake::night(), #{ w: 6.0 }));
let hands = new_path().append((0..FINDER_N_ARMS).map(|j| {
	let a = angle_of.call(j);
	let reach = if j == 0 { 1.22 } else { 1.0 };
	hand_shape(C + shapes::polar(a) * (R_HAND * reach), a, 46.0, if j == 15 { -0.15 } else { 0.55 }, 1.0)
}));
finder.add(wake::velvet(limbs, hands, wake::night(), #{ w: 5.0 }));
finder.add(wake::velvet(hands, new_path(), wake::bone(), #{ w: 3.0 }));
finder.add(hands, wake::even(wake::card_ink(), "Ink Pen", 0.5, 0.7, 0.9));
finder.add(rims, wake::tapered(wake::glow(), "Ink Pen", 1.2, 0.3, 0.9));
finder.add(limbs, wake::even("#0a2a30", "Ink Pen", 0.7, 0.6, 0.85));
let hub_gold = new_path().append(shapes::ring(C, R_HUB - 4.0, R_HUB + 6.0)).append(shapes::ring(C, R_HUB * 0.52, R_HUB * 0.62));
wake::gold_leaf(finder, hub_gold, #{ leaf: 2.4, edge: 0.8 });
finder.add(wake::halo(C, 6.0, R_HUB * 0.45, 3, wake::song(), 1.0, #{ strength: 0.4 }));
wake::gold_leaf(finder, bands, #{ leaf: 0.0, edge: 0.6 });
wake::gold_leaf(finder, held_gold, #{ leaf: 2.0, edge: 0.7 });
finder.add(held_lines, wake::even("#2a1606", "Ink Pen", 0.8, 0.7, 0.9));
finder.add(strings, wake::tapered(wake::bone(), "Ink Pen", 0.6, 0.5, 0.85));
// the tags, in her hand
let tag_c = new_canvas();
let tag_ink = new_path();
for (t, i) in tags {
	let at = tag_at[i];
	tag_ink.append(tag_rect.call(at, 0.0));
	tag_ink.append(new_circle(tag_hooks[i], 2.4));
	tag_c.add(write_at(t, at + vec2(0, 2), wake::card_hand(19.0)));
}
tag_c.add(tag_ink, wake::even(wake::card_ink(), "Ink Pen", 0.6, 0.7, 0.9));
// held up highest, the piece broken out of a ring, the lost word on it
let up = C + shapes::polar(angle_of.call(0)) * (R_THING * 1.22 + 24.0);
let arc_c = up + vec2(0, 118);
let a0 = -PI() / 2.0 - 0.36;
let a1 = -PI() / 2.0 + 0.36;
let band_pts = shapes::arc_points(arc_c, 132.0, a0, a1, 24) + [arc_c + shapes::polar(a1 + 0.03) * 112.0, arc_c + shapes::polar(a1 - 0.02) * 102.0] + shapes::reversed(shapes::arc_points(arc_c, 90.0, a0, a1, 24)) + [arc_c + shapes::polar(a0 + 0.04) * 104.0, arc_c + shapes::polar(a0 - 0.03) * 116.0];
let ring_piece = shapes::closed(band_pts);
wake::gold_leaf(finder, ring_piece, #{ leaf: 3.0, edge: 1.0 });
for (ch, i) in lost.chars() {
	let a = a0 + (a1 - a0) * (i + 0.5) / 4.0;
	tag_c.add(write_at(ch.to_string(), arc_c + shapes::polar(a) * 111.0, #{ style: wake::even("#1c1006", "Ink Pen", 1.9, 0.85, 0.95), type: new_type_style(glyphset("plain"), 23.0) } + #{ turn: a + PI() / 2.0 }));
}
// a piece of her in the hand up on the left
let piece = wake::shard(story::shard_of("finder"), C + shapes::polar(angle_of.call(14)) * (R_THING + 4.0), 46.0, 0.3, story::piece_letter("finder"));

// ---- the pearls ----

let pearl_c = new_canvas();
let threads = new_path().append((0..5).map(|st| {
	let first = pearl_at[st * 5];
	let last = pearl_at[st * 5 + 4];
	new_curve([first - vec2(46, 18), first, pearl_at[st * 5 + 2], last, last + vec2(50, -16)])
}));
threads.erase_inside(bare_at.call(2.0), #{ fill_rule: "nonzero" });
pearl_c.add(threads, wake::tapered(wake::bone(), "Ink Pen", 0.6, 0.4, 0.85));
let black = new_path();
let white = new_path();
for (b, i) in pearls { if b == 1 { black.append(wake::disc(pearl_at[i], R_PEARL)); } else { white.append(wake::disc(pearl_at[i], R_PEARL)); } }
pearl_c.add(wake::velvet(black, new_path(), wake::night(), #{ w: 4.0 }));
pearl_c.add(black, wake::even(wake::glow(), "Ink Pen", 0.5, 0.6, 0.85));
pearl_c.add(white, wake::even(wake::bone(), "Ink Pen", 0.5, 0.6, 0.85));
let glints = new_path().append(pearl_at.map(|p| new_polyline(shapes::arc_points(p, R_PEARL * 0.6, -2.6, -1.7, 5))));
pearl_c.add(glints, wake::tapered(wake::glow(), "Ink Pen", 0.8, 0.4, 0.9));

// ---- its longest arm, out over the water to her with the glove ----

let long_c = new_canvas();
let long_arm = [C + shapes::polar(2.4) * R_HUB, vec2(560, 850), vec2(440, 1000), vec2(350, 1140), vec2(298, 1256)];
let long_shape = new_tube(long_arm, [30.0, 26.0, 22.0, 19.0, 16.0]);
let palm = hand_shape(GLOVE + vec2(18, -6), 2.3, 52.0, -0.25, -1.0);
long_c.add(wake::velvet(new_path().append(long_shape).append(palm), glove_shape.call(12.0), wake::night(), #{ w: 5.0 }));
long_c.add(new_polyline(shapes::offset(shapes::curve(long_arm, 6), 9.0)), wake::tapered(wake::glow(), "Ink Pen", 1.2, 0.3, 0.9));
let gl = new_path().append(glove_shape.call(0.0));
gl.append(new_polyline([GLOVE + vec2(-14, 18).rotated(-0.5) * 1.6, GLOVE + vec2(12, 18).rotated(-0.5) * 1.6]));
long_c.add(gl, wake::even(wake::card_ink(), "Ink Pen", 0.6, 0.7, 0.9));
let lace = new_path().append((0..5).map(|i| new_circle(GLOVE + vec2(-12 + 6 * i, 26).rotated(-0.5) * 1.6, 1.6)));
long_c.add(lace, wake::even(wake::bone(), "Ink Pen", 0.5, 0.6, 0.85));

// ---- Ysolt at the quay's end; no shadow ----

let quay = wake::quay(246.0, 1500.0);
let her = wake::ysolt(YSOLT, FINDER_K);

// ---- her writing, over it all, and the page ----

journal_entry.add(story::page("finder", [sky, water, pearl_c, long_c, finder, tag_c, piece.canvas, quay, her], 330, 24.0));

// ==== weaver ====

// The second night: the Weaver. She lets herself down out of the dark on
// a thread between the masts of two drowned ships and hangs head down: a
// woman as far as her waist, pale, and the rest of her legs, black, long
// as oars and edged like knives. Her hair hangs down into the sea. She
// spins on a spindle cut from crystal, six-sided (the Unwound's rod), and
// her web is a clock: the hours round its edge, and where its threads
// cross, letters, laid from her hour's radial (V: the Unwound's five
// knots, the spool at V on the first page's clock) round as the hours go
// and ring by ring inward (THE ONE IN BLACK IS TIED TO YOUR HEEL BY ONE
// THREAD); dew stands in the crossings left empty. A piece of the moon is
// caught at its hub. She gives Ysolt a spool of black thread.

seed(655);

const WEAVER_W = 1200.0;
const WEAVER_H = 1600.0;
const WEAVER_HORIZON = 1180.0;
let WEB = vec2(822, 900);
let RINGS = [300.0, 240.0, 180.0, 120.0];
let WAIST = vec2(716, 292);
let HEAD = vec2(716, 512);
let YSOLT = vec2(150, 1502);
const WEAVER_K = 1.8;
let MAST_L = 472.0;
let MAST_R = 1150.0;

let hour_angle = |h| -PI() / 2.0 + (h % 12) * PI() / 6.0;
let web_text = letters(story::web_words());
let places = story::web_places();

// ---- her pale half, kept bare: torso, arms, head ----

let TORSO_W = [46.0, 60.0, 92.0, 98.0, 40.0];
let torso_pts = [WAIST + vec2(-26, 0), WAIST + vec2(26, 0), WAIST + vec2(34, 40), WAIST + vec2(44, 110), WAIST + vec2(52, 136), WAIST + vec2(30, 150), WAIST + vec2(10, 160), WAIST + vec2(-10, 160), WAIST + vec2(-30, 150), WAIST + vec2(-52, 136), WAIST + vec2(-44, 110), WAIST + vec2(-34, 40)];
let arm_l = [WAIST + vec2(-44, 132), WAIST + vec2(-72, 178), WAIST + vec2(-88, 226), WAIST + vec2(-62, 304)];
let arm_r = [WAIST + vec2(44, 132), WAIST + vec2(72, 178), WAIST + vec2(88, 226), WAIST + vec2(62, 304)];
let body_at = |g| {
	let p = new_path();
	p.append(new_tube([WAIST + vec2(0, -g), WAIST + vec2(0, 40), WAIST + vec2(0, 110), WAIST + vec2(0, 136), WAIST + vec2(0, 162 + g)], TORSO_W.map(|w| w + g * 2.0)));
	p.append(new_tube([WAIST + vec2(0, 150), WAIST + vec2(0, 178)], [26.0 + g * 2.0, 24.0 + g * 2.0]));
	p.append(wake::oval(HEAD, 31.0 + g, (40.0 + g) / (31.0 + g)));
	p.append(new_tube(arm_l, [17.0 + g * 2.0, 14.0 + g * 2.0, 12.0 + g * 2.0, 11.0 + g * 2.0]));
	p.append(new_tube(arm_r, [17.0 + g * 2.0, 14.0 + g * 2.0, 12.0 + g * 2.0, 11.0 + g * 2.0]));
	p
};

// ---- the night ----

let sky = wake::night_sky(WEAVER_W, WEAVER_HORIZON, 620, body_at);
sky.add(wake::stars(4, 90, WEAVER_W, 20, 1120, new_path().append([wake::rect(-100, 200, 440, 860), new_circle(WEB, 360.0), new_circle(HEAD, 140.0)])), wake::starlight());
sky.add(wake::far_moon(vec2(1010, 120), 34.0));

let water = new_canvas();
water.add(wake::wash(wake::rect(-30, WEAVER_HORIZON + 2, WEAVER_W + 30, WEAVER_H + 30), new_path(), wake::sea(), #{ w: 32.0 }));
water.add(wake::wash(wake::rect(-30, 1380, WEAVER_W + 30, WEAVER_H + 30), new_path(), wake::night(), #{ w: 32.0, gap: 24.0, lo: 0.35, hi: 0.6 }));
// the two drowned hulls, dark under the water
let hulls = new_path();
hulls.append(shapes::closed(shapes::loop_curve([vec2(300, 1250), vec2(640, 1236), vec2(700, 1290), vec2(620, 1350), vec2(360, 1356), vec2(280, 1300)], 5)));
hulls.append(shapes::closed(shapes::loop_curve([vec2(960, 1230), vec2(1240, 1226), vec2(1240, 1330), vec2(1030, 1334), vec2(940, 1280)], 5)));
water.add(wake::velvet(hulls, new_path(), "#06161c", #{ w: 8.0 }));
let ripples = wake::ripples(6, 300, WEAVER_W, WEAVER_HORIZON, WEAVER_H, 50, new_path(), 0.0).dark;
water.add(ripples, wake::ripple_pen());

// ---- the masts and their rigging ----

let masts = new_canvas();
let spars = new_path();
spars.append(new_tube([vec2(MAST_L + 6, WEAVER_H + 20), vec2(MAST_L, 640), vec2(MAST_L - 4, 228)], [22.0, 18.0, 12.0]));
spars.append(new_tube([vec2(MAST_R - 4, WEAVER_H + 20), vec2(MAST_R, 600), vec2(MAST_R + 6, 168)], [24.0, 19.0, 12.0]));
spars.append(new_tube([vec2(MAST_L - 70, 352), vec2(MAST_L + 84, 330)], [9.0, 8.0]));
spars.append(new_tube([vec2(MAST_L - 56, 600), vec2(MAST_L + 30, 570)], [10.0, 9.0]));
spars.append(new_tube([vec2(MAST_R - 92, 290), vec2(MAST_R + 60, 262)], [10.0, 9.0]));
spars.append(new_tube([vec2(MAST_R - 40, 520), vec2(MAST_R + 70, 548)], [10.0, 9.0]));
masts.add(wake::velvet(spars, new_path(), "#0a0e14", #{ w: 5.0 }));
let lit_spar = new_path();
lit_spar.append(new_polyline([vec2(MAST_L + 14, WEAVER_H), vec2(MAST_L + 8, 640), vec2(MAST_L + 2, 230)]));
lit_spar.append(new_polyline([vec2(MAST_R - 13, WEAVER_H), vec2(MAST_R - 9, 600), vec2(MAST_R - 3, 172)]));
masts.add(lit_spar, wake::tapered(wake::glow(), "Ink Pen", 1.2, 0.3, 0.85));
let rigging = new_path().append([[vec2(MAST_L - 4, 236), vec2(330, WEAVER_HORIZON + 40)], [vec2(MAST_L - 70, 352), vec2(360, WEAVER_HORIZON + 30)], [vec2(MAST_L + 84, 330), vec2(640, WEAVER_HORIZON + 50)], [vec2(MAST_R + 6, 176), vec2(1200, 700)], [vec2(MAST_R - 92, 290), vec2(990, WEAVER_HORIZON + 40)], [vec2(MAST_R + 60, 262), vec2(1210, 900)]].map(|q| {
	let a = q[0];
	let b = q[1];
	new_curve([a, (a + b) / 2.0 + vec2(0, 22), b])
}));
masts.add(rigging, wake::tapered(wake::bone(), "Ink Pen", 0.6, 0.3, 0.75));

// ---- her hair, hanging down into the sea, behind her web ----

let hair_c = new_canvas();
let hair = new_path().append((0..16).map(|i| {
	let u = (i + 0.5) / 16.0;
	let x0 = HEAD.x - 26.0 + 52.0 * u;
	let sway = 30.0 * (u - 0.5) + 20.0 * chance::of(11, i, 1);
	let end = vec2(x0 + sway * 2.2 - 40.0 + 70.0 * chance::of(11, i, 2), WEAVER_HORIZON + 6.0 + 30.0 * chance::of(11, i, 3));
	new_curve([HEAD + vec2(x0 - HEAD.x, 30), vec2(x0 + sway * 0.4, HEAD.y + 160), vec2(x0 + sway, HEAD.y + 380), vec2(x0 + sway * 1.6 - 20.0, HEAD.y + 560), end])
}));
hair_c.add(hair, wake::tapered(wake::bone(), "Ink Pen", 0.7, 0.3, 0.85));
hair_c.add(hair.copy().erase_inside(wake::rect(-30, -30, WEAVER_W + 30, HEAD.y + 220), #{ fill_rule: "nonzero" }), wake::tapered(wake::glow(), "Ink Pen", 0.5, 0.2, 0.7));
// where it goes into the sea
let ring_ripples = new_path().append((0..4).map(|k| wake::oval(vec2(HEAD.x - 10, WEAVER_HORIZON + 16), 50.0 + k * 26.0, 0.12)));
hair_c.add(ring_ripples, wake::tapered(wake::glow(), "Ink Pen", 1.0, 0.3, 0.8));

// ---- the web, a clock ----

let web = new_canvas();
let threads = new_path();
// radials out to the rim, and anchor lines to the masts and yards
for h in 1..=12 {
	threads.append(new_line(WEB + shapes::polar(hour_angle.call(h)) * 18.0, WEB + shapes::polar(hour_angle.call(h)) * (RINGS[0] + 18.0)));
}
for q in [[11, vec2(MAST_L + 2, 520)], [9, vec2(MAST_L + 4, 900)], [7, vec2(MAST_L + 6, 1150)], [1, vec2(MAST_R - 4, 470)], [3, vec2(MAST_R - 2, 900)], [5, vec2(MAST_R - 2, 1160)], [12, vec2(MAST_R - 88, 292)]] {
	threads.append(new_line(WEB + shapes::polar(hour_angle.call(q[0])) * (RINGS[0] + 18.0), q[1]));
}
// the rings, each thread sagging a little between radials, finer rings
// between (no letters on them)
let ring_line = |r| {
	let pts = [];
	for h in 0..=12 {
		let a0 = hour_angle.call(h);
		pts.push(WEB + shapes::polar(a0) * r);
		if h < 12 { pts.push(WEB + shapes::polar(a0 + PI() / 12.0) * (r * 0.965)); }
	}
	new_polyline(pts)
};
let fine = new_path();
for r in RINGS { threads.append(ring_line.call(r)); }
for r in [330.0, 270.0, 210.0, 150.0, 92.0, 66.0] { fine.append(ring_line.call(r)); }
web.add(fine, wake::even(wake::bone(), "Ink Pen", 0.3, 0.4, 0.6));
web.add(threads, wake::even(wake::bone(), "Ink Pen", 0.45, 0.55, 0.8));
web.add(threads, wake::even(wake::glow(), "Ink Pen", 0.18, 0.3, 0.5));
// the hours round its edge
let numerals = ["XII", "I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X", "XI"];
let hours_c = new_canvas();
for h in 1..=12 {
	let at = WEB + shapes::polar(hour_angle.call(h)) * (RINGS[0] + 44.0);
	hours_c.add(write_at(numerals[h % 12], at, wake::gilt_hand(26.0)));
}
// the letters where the threads cross
let letters_c = new_canvas();
let beads = new_path();
let used = [];
for (pl, k) in places {
	let ring = pl[0];
	let at = WEB + shapes::polar(hour_angle.call(pl[1])) * RINGS[ring];
	used.push(ring * 12 + pl[1]);
	let size = 26.0 - ring * 2.5;
	beads.append(wake::disc(at, size * 0.62));
	letters_c.add(write_at(web_text.sub_string(k, 1), at, #{ style: wake::even(wake::gold(), "Ink Pen", 1.5, 0.85, 0.95), type: new_type_style(glyphset("plain"), size) }));
}
web.add(wake::velvet(beads, new_path(), wake::night(), #{ w: 3.0 }));
web.add(beads, wake::even(wake::bone(), "Ink Pen", 0.3, 0.5, 0.7));
// dew in the crossings no letter took
let dew = new_path();
for ring in 0..RINGS.len() {
	for h in 1..=12 {
		if !used.contains(ring * 12 + h) { dew.append(new_circle(WEB + shapes::polar(hour_angle.call(h)) * RINGS[ring], 4.5)); }
	}
}
web.add(dew, wake::even(wake::song(), "Ink Pen", 1.4, 0.8, 0.95));
web.add(wake::halo(WEB, 4.0, 50.0, 3, wake::glow(), 1.0, #{ strength: 0.25 }));
let piece = wake::shard(story::shard_of("weaver"), WEB, 46.0, 0.5, story::piece_letter("weaver"));

// ---- the Weaver ----

let her_c = new_canvas();
// the thread she let herself down on
her_c.add(new_line(WAIST + vec2(0, -14), vec2(WAIST.x - 6.0, -10)), wake::even(wake::bone(), "Ink Pen", 0.5, 0.6, 0.85));
// her legs, black, jointed, edged like knives, splayed up about the thread
let blades = new_path();
let edges = new_path();
let backs = new_path();
for i in 0..8 {
	let s = if i < 4 { -1.0 } else { 1.0 };
	let k = i % 4;
	let a = -PI() / 2.0 + s * (0.42 + 0.36 * k);
	let hip = WAIST + vec2(s * 14.0, 6.0);
	let knee = hip + shapes::polar(a) * (150.0 + 30.0 * k);
	let a2 = a + s * (0.55 + 0.12 * k);
	let tip = knee + shapes::polar(a2) * (200.0 + 26.0 * k);
	blades.append(new_tube([hip, (hip + knee) / 2.0, knee], [17.0, 14.0, 12.0]));
	let side = shapes::polar(a2 + PI() / 2.0) * s;
	blades.append(shapes::closed([knee + side * 9.0, knee + shapes::polar(a2) * 70.0 + side * 19.0, tip, knee + shapes::polar(a2) * 60.0 - side * 6.0, knee - side * 7.0]));
	edges.append(new_polyline([knee + side * 9.0, knee + shapes::polar(a2) * 70.0 + side * 19.0, tip]));
	edges.append(wake::disc(knee, 8.0));
	backs.append(new_polyline([knee - side * 7.0, knee + shapes::polar(a2) * 60.0 - side * 6.0, tip]));
	backs.append(new_polyline(shapes::offset([hip, (hip + knee) / 2.0, knee], 7.0 * s)));
}
her_c.add(wake::velvet(blades, new_path(), "#07090e", #{ w: 4.0 }));
her_c.add(edges, wake::tapered(wake::gold(), "Ink Pen", 1.3, 0.5, 0.95));
her_c.add(backs, wake::tapered(wake::glow(), "Ink Pen", 0.8, 0.3, 0.85));
// her waist where the woman ends: a girdle of gold
let girdle = new_tube([WAIST + vec2(-30, 2), WAIST + vec2(0, -4), WAIST + vec2(30, 2)], [14.0, 14.0, 14.0]);
wake::gold_leaf(her_c, girdle, #{ leaf: 2.0, edge: 0.7 });
// her pale half, upside down: ink on the bare paper
let ink = new_path();
ink.append(new_tube([WAIST, WAIST + vec2(0, 40), WAIST + vec2(0, 110), WAIST + vec2(0, 136), WAIST + vec2(0, 162)], TORSO_W));
ink.append(new_tube(arm_l, [17.0, 14.0, 12.0, 11.0]));
ink.append(new_tube(arm_r, [17.0, 14.0, 12.0, 11.0]));
for s in [-1.0, 1.0] {
	// her breasts, the curve beneath each now above it
	ink.append(new_curve([WAIST + vec2(s * 6, 112), WAIST + vec2(s * 20, 94), WAIST + vec2(s * 36, 104)]));
	// collarbone, and the line of the neck
	ink.append(new_curve([WAIST + vec2(s * 40, 140), WAIST + vec2(s * 22, 146), WAIST + vec2(s * 8, 142)]));
	ink.append(new_curve([WAIST + vec2(s * 14, 160), WAIST + vec2(s * 12, 172), WAIST + vec2(s * 16, 184)]));
	// the ribs' edge
	ink.append(new_curve([WAIST + vec2(s * 12, 70), WAIST + vec2(s * 22, 80), WAIST + vec2(s * 30, 76)]));
}
ink.append(new_circle(WAIST + vec2(0, 38), 2.0));
ink.append(wake::oval(HEAD, 31.0, 40.0 / 31.0));
// her face, upside down: chin up, brows below the eyes
for s in [-1.0, 1.0] {
	let e = HEAD + vec2(s * 12.0, 6.0);
	ink.append(new_curve([e + vec2(-8, 0), e + vec2(0, -3), e + vec2(8, 0)]));
	ink.append(new_curve([e + vec2(-9, 9), e + vec2(0, 12), e + vec2(9, 8)]));
}
ink.append(new_curve([HEAD + vec2(-2, -2), HEAD + vec2(-4, -10), HEAD + vec2(1, -14)]));
ink.append(new_curve([HEAD + vec2(-8, -24), HEAD + vec2(0, -21), HEAD + vec2(8, -24)]));
ink.append(new_curve([HEAD + vec2(-6, -19), HEAD + vec2(0, -17), HEAD + vec2(6, -19)]));
her_c.add(ink, wake::even(wake::card_ink(), "Ink Pen", 0.6, 0.7, 0.92));
let shade = new_path().append((0..6).map(|k| new_line(WAIST + vec2(30 + k * 2, 30 + k * 18), WAIST + vec2(40 + k * 2, 36 + k * 18))));
her_c.add(shade, wake::tapered(wake::bone(), "Ink Pen", 0.4, 0.3, 0.7));
// the spindle she spins on, crystal, six-sided: seen end on, its six
// faces; the black thread wound on it
let SPIN = WAIST + vec2(0, 318);
let hexagon = (0..6).map(|k| SPIN + vec2(-70, 0) + shapes::polar(PI() / 6.0 + k * PI() / 3.0) * 15.0);
let rod = shapes::closed([SPIN + vec2(-70, -13), SPIN + vec2(70, -13), SPIN + vec2(84, 0), SPIN + vec2(70, 13), SPIN + vec2(-70, 13)]);
her_c.add(rod.hatch(1.6, #{ angle: [0.6] }), wake::even(wake::song(), "Ink Pen", 1.1, 0.75, 0.9));
her_c.add(rod, wake::even("#04232a", "Ink Pen", 0.5, 0.7, 0.9));
her_c.add(new_line(SPIN + vec2(-70, -6.5), SPIN + vec2(70, -6.5)), wake::even(wake::glow(), "Ink Pen", 0.35, 0.6, 0.85));
her_c.add(new_line(SPIN + vec2(-70, 6.5), SPIN + vec2(70, 6.5)), wake::even(wake::glow(), "Ink Pen", 0.35, 0.6, 0.85));
let cap = shapes::closed(hexagon);
her_c.add(cap.hatch(1.2, #{ angle: [1.4] }), wake::even(wake::song(), "Ink Pen", 1.0, 0.8, 0.95));
let spokes = new_path().append(cap);
for p in hexagon { spokes.append(new_line(SPIN + vec2(-70, 0), p)); }
her_c.add(spokes, wake::even("#04232a", "Ink Pen", 0.5, 0.7, 0.9));
let wound = new_path().append((0..9).map(|k| new_line(SPIN + vec2(-20 + k * 5, -12), SPIN + vec2(-16 + k * 5, 12))));
her_c.add(wound, wake::even(wake::card_ink(), "Ink Pen", 0.8, 0.8, 0.95));
her_c.add(wake::halo(SPIN, 20.0, 80.0, 3, wake::glow(), 0.5, #{ strength: 0.25 }));
// its thread, out of her hands into the web
her_c.add(new_curve([SPIN + vec2(20, 10), SPIN + vec2(60, 80), WEB + shapes::polar(hour_angle.call(11)) * RINGS[0]]), wake::even(wake::card_ink(), "Ink Pen", 0.4, 0.7, 0.9));

// ---- Ysolt at the quay's end, the spool at her feet; no shadow ----

let quay = wake::quay(246.0, 1500.0);
let her = wake::ysolt(YSOLT, WEAVER_K);
let SPOOL = vec2(224, 1478);
let spool_c = new_canvas();
let spool = new_path().append(shapes::closed([SPOOL + vec2(-12, -16), SPOOL + vec2(12, -16), SPOOL + vec2(12, 16), SPOOL + vec2(-12, 16)]));
spool_c.add(wake::velvet(spool, new_path(), wake::night(), #{ w: 3.0 }));
let flanges = new_path();
flanges.append(new_tube([SPOOL + vec2(-17, -18), SPOOL + vec2(17, -18)], [6.0, 6.0]));
flanges.append(new_tube([SPOOL + vec2(-17, 18), SPOOL + vec2(17, 18)], [6.0, 6.0]));
wake::gold_leaf(spool_c, flanges, #{ leaf: 0.0, edge: 0.6 });
spool_c.add(new_curve([SPOOL + vec2(12, 6), SPOOL + vec2(30, 18), SPOOL + vec2(24, 26)]), wake::tapered(wake::card_ink(), "Ink Pen", 0.6, 0.5, 0.9));

// ---- her writing, over it all, and the page ----

journal_entry.add(story::page("weaver", [sky, water, masts, hair_c, web, hours_c, letters_c, piece.canvas, her_c, quay, her, spool_c], 340, 24.0));

// ==== bell ====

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

seed(744);

const BELL_W = 1200.0;
const BELL_H = 1600.0;
const BELL_HORIZON = 1320.0;
let YSOLT = vec2(150, 1502);
const BELL_K = 1.8;
let HEADC = vec2(806, 950);
const BELL_HEAD_R = 74.0;
const BELL_ROW0 = 540.0;
const BELL_ROW_STEP = 44.0;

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

// A bell's outline about `c`, r its half-width: crown, shoulders, waist,
// the flare to its lip, and the near rim of its mouth, `sq` of r below
// the far. Gives the points.
fn bell_points(c, r, sq) {
	let half = [vec2(0.0, -1.0), vec2(0.3, -0.98), vec2(0.46, -0.86), vec2(0.52, -0.55), vec2(0.56, -0.15), vec2(0.66, 0.2), vec2(0.86, 0.45), vec2(1.0, 0.6)];
	let pts = half.map(|p| c + vec2(p.x, p.y) * r);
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
let eyes_at = [HEADC + vec2(-23, BELL_HEAD_R * 0.6 - 2.0), HEADC + vec2(23, BELL_HEAD_R * 0.6 - 2.0)];
let card_at = |g| new_rectangle(CARD, CARD_W + g * 2.0, CARD_H + g * 2.0).rotate_around(CARD, -0.03);
let eye_holes = |g| new_path().append(wake::oval(eyes_at[0], EYE_L * 0.62 + g, (EYE_L * 0.3 + g) / (EYE_L * 0.62 + g))).append(wake::oval(eyes_at[1], EYE_L * 0.62 + g, (EYE_L * 0.3 + g) / (EYE_L * 0.62 + g)));
let bare_at = |g| new_path().append(card_at.call(g)).append(eye_holes.call(g));

// ---- the night ----

let sky = wake::night_sky(BELL_W, BELL_HORIZON, 640, bare_at);
sky.add(wake::stars(4, 90, BELL_W, 20, 1260, new_path().append([wake::rect(-100, 200, 440, 3000), wake::rect(440, 180, 720, 1000), wake::rect(892, 180, 3000, 1000), new_circle(HEADC, 130)])), wake::starlight());
sky.add(wake::far_moon(vec2(1110, 104), 30.0));

let water = wake::night_sea(BELL_W, BELL_H, BELL_HORIZON, 1440, bare_at);
let ripples = wake::ripples(6, 240, BELL_W, BELL_HORIZON, BELL_H, 50, wake::rect(636, BELL_HORIZON, 976, BELL_H), 0.4);
water.add(ripples.dark, wake::ripple_pen()).add(ripples.gold, wake::tapered("#2f7d6d", "Ink Pen", 1.8, 0.3, 0.85));

// ---- the drowned tower's top, crystal grown on it ----

let green = "#2f7d6d";
let tower = new_canvas();
let stone = shapes::closed([vec2(650, BELL_H + 30), vec2(660, 1216), vec2(966, 1216), vec2(976, BELL_H + 30)]);
let merlons = new_path().append((0..6).map(|i| wake::rect(656 + i * 54, 1186, 656 + i * 54 + 34, 1220)));
let window = shapes::closed(shapes::arch_points(vec2(770, 1350), vec2(856, 1350), 0.9, 18) + [vec2(856, 1440), vec2(770, 1440)]);
tower.add(wake::velvet(new_path().append(stone).append(merlons), window, "#0b1418", #{ w: 7.0 }));
tower.add(wake::halo(vec2(813, 1392), 14.0, 60.0, 3, wake::song(), 1.6, #{ strength: 0.35 }));
tower.add(window, wake::even(wake::glow(), "Ink Pen", 0.9, 0.6, 0.85));
tower.add(new_line(vec2(813, 1318), vec2(813, 1440)), wake::even("#0b1418", "Ink Pen", 1.6, 0.8, 0.95));
let courses = new_path().append([1252.0, 1290.0].map(|y| new_line(vec2(662, y), vec2(964, y))));
for i in 0..5 { courses.append(new_line(vec2(700 + i * 60, 1252), vec2(700 + i * 60, 1290))); }
tower.add(courses, wake::tapered(wake::teal(), "Ink Pen", 0.8, 0.3, 0.7));
tower.add(new_polyline([vec2(656, 1186), vec2(970, 1186)]), wake::tapered(wake::glow(), "Ink Pen", 1.0, 0.4, 0.85));
tower.add(wake::rect(640, BELL_HORIZON - 2, 990, BELL_HORIZON + 20).hatch(5.0, #{ angle: [0.02] }), wake::tapered(wake::glow(), "Ink Pen", 1.0, 0.3, 0.8));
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
tower.add(wake::velvet(prisms, new_path(), "#0a3a40", #{ w: 3.0 }));
tower.add(prisms, wake::even(wake::glow(), "Ink Pen", 0.6, 0.6, 0.85));
tower.add(facets, wake::tapered(wake::song(), "Ink Pen", 0.5, 0.3, 0.8));

// ---- the eight bells, hanging from nothing ----

let bells_c = new_canvas();
for (b, p) in order {
	let c = vec2(rope_x.call(p), bell_y.call(p));
	let r = bell_r.call(b);
	let pts = bell_points(c, r, 0.14);
	let body = shapes::closed(pts);
	bells_c.add(wake::halo(c, r * 0.8, r * 1.8, 3, wake::teal(), 1.0, #{ strength: 0.2 }));
	bells_c.add(wake::velvet(body, new_path(), green, #{ w: max(r * 0.08, 3.0) }));
	// its mouth's dark, its shading, its bands, its crown, the drowned weed at its lip
	let mouth = wake::oval(c + vec2(0, r * 0.6), r * 0.96, 0.16);
	bells_c.add(wake::velvet(mouth, new_path(), wake::night(), #{ w: 3.0 }));
	let shade = shapes::closed(shapes::curve([c + vec2(0.18, -0.9) * r, c + vec2(0.4, -0.5) * r, c + vec2(0.5, 0.0) * r, c + vec2(0.8, 0.48) * r, c + vec2(0.94, 0.56) * r, c + vec2(0.52, 0.0) * r, c + vec2(0.4, -0.86) * r], 3));
	bells_c.add(shade.hatch(max(r * 0.05, 2.0), #{ angle: [1.2] }), wake::even("#0a201c", "Ink Pen", max(r * 0.02, 0.8), 0.6, 0.85));
	let bands = new_path();
	bands.append(new_curve([c + vec2(-0.5, -0.62) * r, c + vec2(0, -0.58) * r, c + vec2(0.5, -0.62) * r]));
	bands.append(new_curve([c + vec2(-0.78, 0.36) * r, c + vec2(0, 0.44) * r, c + vec2(0.78, 0.36) * r]));
	bells_c.add(bands, wake::even(wake::gold(), "Ink Pen", max(r * 0.012, 0.5), 0.7, 0.9));
	bells_c.add(body, wake::even("#0c2a26", "Ink Pen", 0.6, 0.7, 0.9));
	bells_c.add(new_curve([c + vec2(-0.3, -0.92) * r, c + vec2(-0.48, -0.6) * r, c + vec2(-0.54, -0.1) * r, c + vec2(-0.7, 0.3) * r, c + vec2(-0.9, 0.52) * r]), wake::tapered(wake::glow(), "Ink Pen", max(r * 0.016, 0.6), 0.3, 0.85));
	let canon = new_tube(shapes::ellipse_points(c + vec2(0, -r * 1.08), r * 0.16, r * 0.12, 16) + [c + vec2(r * 0.16, -r * 1.08)], r * 0.06);
	wake::gold_leaf(bells_c, canon, #{ leaf: 0.0, edge: 0.5 });
	let weed = new_path().append((0..3).map(|k| {
		let x0 = c.x + r * (-0.7 + 0.6 * k + 0.2 * chance::of(13, b * 3 + k, 1));
		new_curve([vec2(x0, c.y + r * 0.62), vec2(x0 + 4, c.y + r * 0.9), vec2(x0 - 3, c.y + r * 1.2)])
	}));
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
		let at = vec2(x + 0.3, BELL_ROW0 + BELL_ROW_STEP * i);
		beads.append(wake::disc(at, 14.0));
		letters_c.add(write_at(s.sub_string(i, 1), at, #{ style: wake::even(wake::gold(), "Ink Pen", 1.5, 0.85, 0.95), type: new_type_style(glyphset("plain"), 22.0) }));
	}
	// the sally, the woollen grip above the hand
	sallies.append(new_tube([hand + vec2(0, -58), hand + vec2(0, -37), hand + vec2(0, -16)], [7.0, 11.0, 9.0]));
	for j in 0..9 { wool.append(new_line(hand + vec2(-4.5, -56 + j * 4.6), hand + vec2(4.5, -53 + j * 4.6))); }
}
ropes_c.add(rope, wake::even(wake::bronze(), "Ink Pen", 1.1, 0.7, 0.9));
ropes_c.add(wake::velvet(beads, new_path(), wake::night(), #{ w: 3.0 }));
ropes_c.add(beads, wake::even(wake::bronze(), "Ink Pen", 0.35, 0.5, 0.7));
ropes_c.add(letters_c);
ropes_c.add(wake::velvet(sallies, new_path(), wake::blood(), #{ w: 3.0 }));
ropes_c.add(wool, wake::even("#3a0806", "Ink Pen", 0.5, 0.6, 0.85));

// ---- the Bell ----

let bell_c = new_canvas();
let piece = wake::shard(story::shard_of("bell"), HEADC + vec2(0, 116), 40.0, 0.0, story::piece_letter("bell"));
let head = shapes::closed(bell_points(HEADC, BELL_HEAD_R, 0.29));
// its robe, out of the tower's top
let robe = shapes::closed(shapes::loop_curve([HEADC + vec2(-50, 62), HEADC + vec2(0, 56), HEADC + vec2(50, 62), HEADC + vec2(84, 150), HEADC + vec2(126, 242), HEADC + vec2(-126, 242), HEADC + vec2(-84, 150)], 5));
bell_c.add(wake::velvet(robe, new_path().append(piece.hole).append(shapes::closed(bell_points(HEADC, BELL_HEAD_R + 4.0, 0.29))), "#08100f", #{ w: 6.0 }));
let folds = new_path().append([-0.7, -0.35, 0.0, 0.35, 0.7].map(|f| {
	new_curve([HEADC + vec2(f * 60.0, 72), HEADC + vec2(f * 90.0 + 4.0, 160), HEADC + vec2(f * 122.0, 238)])
}));
folds.erase_inside(piece.hole, #{ fill_rule: "nonzero" });
bell_c.add(folds, wake::tapered(wake::teal(), "Ink Pen", 0.8, 0.25, 0.75));
let hem = new_curve([HEADC + vec2(-126, 236), HEADC + vec2(0, 244), HEADC + vec2(126, 236)]);
bell_c.add(hem, wake::even(wake::gold(), "Ink Pen", 1.4, 0.7, 0.9));
bell_c.add(new_curve([HEADC + vec2(-50, 64), HEADC + vec2(0, 74), HEADC + vec2(50, 64)]), wake::even(wake::gold(), "Ink Pen", 1.2, 0.7, 0.9));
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
	sleeves.append(new_tube([sh, el + d * 6.0], [18.0, 26.0]));
	let up = if n.y > 0.0 { n * -1.0 } else { n };
	lit.append(new_line(sh + up * 8.0 + d * 8.0, el + up * 12.0));
	cuffs.append(new_line(el + d * 6.0 + n * 13.0, el + d * 6.0 - n * 13.0));
	forearms.append(new_tube([el, hand + vec2(0, 8)], [13.0, 9.0]));
	let fd = (hand - el).normalized();
	let fn_ = vec2(-fd.y, fd.x);
	if fn_.y > 0.0 { fn_ = fn_ * -1.0; }
	lit.append(new_line(el + fn_ * 5.0 + fd * 10.0, hand + fn_ * 4.0 - fd * 12.0));
	fists.append(wake::oval(hand + vec2(0, 2), 10.0, 1.25));
	for j in 0..3 { knuckles.append(new_curve([hand + vec2(-7.5, -3.0 + j * 4.6), hand + vec2(0, -1.5 + j * 4.6), hand + vec2(7.5, -3.0 + j * 4.6)])); }
	knuckles.append(new_curve([hand + vec2(-s * 9.0, -6.0), hand + vec2(-s * 3.0, -10.0), hand + vec2(s * 3.0, -9.0)]));
}
bell_c.add(wake::velvet(sleeves, new_path(), "#08100f", #{ w: 5.0 }));
bell_c.add(wake::velvet(new_path().append(forearms).append(fists), new_path(), green, #{ w: 4.0 }));
bell_c.add(cuffs, wake::even(wake::gold(), "Ink Pen", 1.3, 0.7, 0.9));
bell_c.add(lit, wake::tapered(wake::glow(), "Ink Pen", 0.8, 0.3, 0.85));
bell_c.add(fists, wake::even("#0c2a26", "Ink Pen", 0.6, 0.6, 0.85));
bell_c.add(knuckles, wake::even("#0c2a26", "Ink Pen", 0.5, 0.6, 0.85));
// its head, a bell, eyes in the dark of its mouth; its tongue the clapper, a piece of the moon
bell_c.add(wake::halo(HEADC, 50.0, 140.0, 4, wake::teal(), 1.0, #{ strength: 0.25 }));
bell_c.add(wake::velvet(head, new_path(), green, #{ w: 5.0 }));
let mouth = wake::oval(HEADC + vec2(0, BELL_HEAD_R * 0.6), BELL_HEAD_R * 0.96, 0.3);
bell_c.add(wake::velvet(mouth, eye_holes.call(6.0), wake::night(), #{ w: 3.0 }));
let shade = shapes::closed(shapes::curve([HEADC + vec2(0.18, -0.9) * BELL_HEAD_R, HEADC + vec2(0.4, -0.5) * BELL_HEAD_R, HEADC + vec2(0.5, 0.0) * BELL_HEAD_R, HEADC + vec2(0.8, 0.48) * BELL_HEAD_R, HEADC + vec2(0.94, 0.56) * BELL_HEAD_R, HEADC + vec2(0.52, 0.0) * BELL_HEAD_R, HEADC + vec2(0.4, -0.86) * BELL_HEAD_R], 3));
bell_c.add(shade.hatch(3.0, #{ angle: [1.2] }), wake::even("#0a201c", "Ink Pen", 1.0, 0.6, 0.85));
bell_c.add(head, wake::even("#0c2a26", "Ink Pen", 0.7, 0.7, 0.9));
bell_c.add(new_curve([HEADC + vec2(-0.3, -0.92) * BELL_HEAD_R, HEADC + vec2(-0.48, -0.6) * BELL_HEAD_R, HEADC + vec2(-0.54, -0.1) * BELL_HEAD_R, HEADC + vec2(-0.7, 0.3) * BELL_HEAD_R, HEADC + vec2(-0.9, 0.52) * BELL_HEAD_R]), wake::tapered(wake::glow(), "Ink Pen", 1.1, 0.3, 0.85));
let hb = new_path();
hb.append(new_curve([HEADC + vec2(-37, -46), HEADC + vec2(0, -43), HEADC + vec2(37, -46)]));
hb.append(new_curve([HEADC + vec2(-58, 27), HEADC + vec2(0, 33), HEADC + vec2(58, 27)]));
bell_c.add(hb, wake::even(wake::gold(), "Ink Pen", 0.9, 0.7, 0.9));
let crown = new_tube(shapes::ellipse_points(HEADC + vec2(0, -BELL_HEAD_R * 1.08), BELL_HEAD_R * 0.16, BELL_HEAD_R * 0.12, 16) + [HEADC + vec2(BELL_HEAD_R * 0.16, -BELL_HEAD_R * 1.08)], BELL_HEAD_R * 0.06);
wake::gold_leaf(bell_c, crown, #{ leaf: 0.0, edge: 0.6 });
for (at, j) in eyes_at {
	let e = art::eye(at, EYE_L, #{ openness: 0.55, gaze_angle: (YSOLT + vec2(0, -170) - at).angle(), gaze: 0.7, seed: 31 + j, messiness: 0.15 });
	bell_c.add(e.wash, wake::even(wake::song(), "Ink Pen", max(e.iris_radius * 0.14, 0.5), 0.8, 0.95));
	bell_c.add(e.rim, wake::even(wake::glow(), "Ink Pen", max(e.iris_radius * 0.05, 0.4), 0.7, 0.9));
	bell_c.add(e.lines, wake::even(wake::card_ink(), "Ink Pen", 0.7, 0.75, 0.95));
}
bell_c.add(new_line(HEADC + vec2(0, -10), HEADC + vec2(0, 92)), wake::even(wake::bronze(), "Ink Pen", 1.6, 0.75, 0.9));
// the toll still in the air about it
let toll = new_path().append((0..4).map(|k| new_polyline(shapes::arc_points(HEADC + vec2(0, -20), 120.0 + k * 40.0, -PI() / 2.0 - 0.36, -PI() / 2.0 + 0.36, 12))));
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
let her = wake::ysolt(YSOLT, BELL_K);
let hand_bell = new_canvas();
let HB = vec2(212, 1482);
let hb_pts = bell_points(HB, 18.0, 0.14).map(|q| HB + (q - HB).rotated(1.25));
let hb_body = shapes::closed(hb_pts);
hand_bell.add(wake::velvet(hb_body, new_path(), green, #{ w: 2.6 }));
hand_bell.add(hb_body, wake::even(wake::gold(), "Ink Pen", 0.6, 0.7, 0.9));
let handle = new_tube([HB + vec2(-17, -6), HB + vec2(-40, -14)], [6.0, 7.5]);
wake::gold_leaf(hand_bell, handle, #{ leaf: 0.0, edge: 0.6 });

// ---- her writing, over it all, and the page ----

journal_entry.add(story::page("bell", [sky, water, tower, bells_c, ropes_c, bell_c, piece.canvas, card_c, quay, her, hand_bell], 360, 24.0));

// ==== witness ====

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

seed(812);

const WITNESS_W = 1200.0;
const WITNESS_H = 1600.0;
const WITNESS_HORIZON = 1150.0;
let YSOLT = vec2(150, 1502);
const WITNESS_K = 1.8;
let MOON = vec2(1062, 248);
const WITNESS_MOON_R = 88.0;
let EYE = vec2(662, 640);
const WITNESS_EYE_L = 236.0;
const WITNESS_EYE_OPEN = 0.46;

let secrets = chain("wake").run();
let stairs = secrets.text("stairs.cipher_text");
let breath = secrets.get("wolves.marks").value();

// ---- shapes ----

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
fn witness_lid(at, L, tilt) {
	let seam = [];
	let fold = [];
	for j in 0..=8 {
		let u = -0.5 + j / 8.0;
		let bow = 1.0 - 4.0 * u * u;
		seam.push(at + vec2(u * L, bow * L * 0.15).rotated(tilt));
		fold.push(at + vec2(u * L * 0.8, -L * 0.06 - bow * L * 0.1).rotated(tilt));
	}
	let lashes = new_path().append((1..6).map(|j| {
		let u = -0.5 + j / 6.0;
		let bow = 1.0 - 4.0 * u * u;
		let base = vec2(u * L, bow * L * 0.15);
		new_line(at + base.rotated(tilt), at + (base + vec2(u * L * 0.25, L * 0.13)).rotated(tilt))
	}));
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
let eye_hole = |g| wake::oval(EYE, WITNESS_EYE_L * 0.54 + g, (WITNESS_EYE_L * WITNESS_EYE_OPEN * 0.5 + 10.0 + g) / (WITNESS_EYE_L * 0.54 + g));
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

let sky = wake::night_sky(WITNESS_W, WITNESS_HORIZON, 620, bare_at);
sky.add(wake::stars(4, 110, WITNESS_W, 20, 1100, new_path().append([wake::rect(-100, 200, 430, 3000), new_circle(MOON, WITNESS_MOON_R * 1.5), wake::rect(470, 300, 860, 3000), wake::rect(860, 430, 1090, 990)])), wake::starlight());
let moon = wake::dead_moon(sky, MOON, WITNESS_MOON_R, #{ wound_angle: 2.5 });

let water = wake::night_sea(WITNESS_W, WITNESS_H, WITNESS_HORIZON, 1380, bare_at);

// ---- the church drowned under the stairs, its clock stopped at VIII ----

let church = new_canvas();
let tower = shapes::closed([vec2(398, 1500), vec2(398, 1334), vec2(430, 1262), vec2(462, 1334), vec2(462, 1500)]);
let nave = shapes::closed([vec2(462, 1500), vec2(462, 1396), vec2(590, 1352), vec2(718, 1396), vec2(718, 1500)]);
church.add(wake::velvet(new_path().append(tower).append(nave), new_path(), "#0b2a30", #{ w: 5.0, gap: 3.0 }));
church.add(new_path().append(tower).append(nave), wake::even(wake::glow(), "Ink Pen", 0.6, 0.4, 0.7));
let windows = new_path().append([500.0, 560.0, 620.0, 680.0].map(|x| {
	shapes::closed(shapes::lancet_points(vec2(x, 1470), 22.0, if (x - 590.0).abs() < 40.0 { 32.0 } else { 26.0 }, 0.9))
}));
for w in [vec2(530, 1450), vec2(650, 1450)] { church.add(wake::halo(w, 8.0, 34.0, 3, wake::song(), 1.4, #{ strength: 0.3 })); }
church.add(windows, wake::even(wake::song(), "Ink Pen", 0.6, 0.5, 0.8));
let CLOCK = vec2(430, 1366);
church.add(wake::disc(CLOCK, 17.0), wake::even(wake::bronze(), "Ink Pen", 0.8, 0.6, 0.85));
let hours = new_path().append((1..=12).map(|h| {
	let a = -PI() / 2.0 + h * PI() / 6.0;
	new_line(CLOCK + shapes::polar(a) * 13.0, CLOCK + shapes::polar(a) * 16.0)
}));
church.add(hours, wake::even(wake::bronze(), "Ink Pen", 0.5, 0.6, 0.85));
let hands = new_path();
hands.append(new_line(CLOCK, CLOCK + shapes::polar(-PI() / 2.0 + 8.0 * PI() / 6.0) * 9.0));
hands.append(new_line(CLOCK, CLOCK + shapes::polar(-PI() / 2.0) * 13.0));
church.add(hands, wake::even(wake::gold(), "Ink Pen", 1.0, 0.7, 0.9));

// ---- the tree, its bark all shut eyelids ----

let tree = new_canvas();
let wood = new_path();
wood.append(new_tube(trunk_pts, trunk_w));
for l in limbs { wood.append(new_tube(l[0], l[1])); }
for r in roots { wood.append(new_tube(r[0], r[1])); }
tree.add(wake::velvet(wood, new_path().append(eye_hole.call(4.0)).append(risers_at.call(4.0)), "#090d12", #{ w: 8.0 }));
// What's drawn on it kept clear of the eye and the stairs.
let on_tree = new_canvas().keep_bare(bare_at.call(0.0), #{ fill_rule: "nonzero", reach: 8.0 });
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
on_tree.add(lit, wake::tapered(wake::glow(), "Ink Pen", 1.1, 0.3, 0.85));
// the eyelids
let lids = new_path();
let lashes = new_path();
let placed = [];
let risers = risers_at.call(10.0);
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
	let e = vec2((p.x - EYE.x) / (WITNESS_EYE_L * 0.66), (p.y - EYE.y) / (WITNESS_EYE_L * 0.42));
	if e.length() < 1.0 { continue; }
	if p.y > 700 && (p.x - 640).abs() < 26 { continue; }
	let L = 14.0 + 22.0 * chance::of(21, k, 3);
	let ok = true;
	for q in placed { if (q[0] - p).length() < (q[1] + L) * 0.62 { ok = false; break; } }
	if !ok { continue; }
	// none wholly on the risers
	if p.y > 840 && risers.contains(p, #{ fill_rule: "nonzero" }) && risers.distance_to(p) > L * 0.7 { continue; }
	placed.push([p, L]);
	let parts = witness_lid(p, L, 0.3 * (chance::of(21, k, 4) - 0.5));
	lids.append(parts[0]);
	lashes.append(parts[1]);
}
for l in limbs {
	let spine = new_curve(l[0]);
	let length = spine.length();
	let n = (length / 46.0).to_int();
	for i in 0..n {
		let f = (i + 0.5) / max(n, 1);
		let q = spine.point_at(length * f);
		let w = l[1][0] + (l[1][l[1].len() - 1] - l[1][0]) * f;
		if w < 14.0 { continue; }
		let parts = witness_lid(q.position, w * 0.5, q.angle);
		lids.append(parts[0]);
		lashes.append(parts[1]);
	}
}
for r in roots {
	let spine = new_curve(r[0]);
	let length = spine.length();
	let n = (length / 50.0).to_int();
	for i in 1..n {
		let q = spine.point_at(length * i / n);
		if q.position.y > WITNESS_HORIZON - 10 { continue; }
		let L = 16.0 + 10.0 * chance::of(23, i, 1);
		let parts = witness_lid(q.position, L, q.angle);
		lids.append(parts[0]);
		lashes.append(parts[1]);
	}
}
on_tree.add(lids, wake::even(wake::glow(), "Ink Pen", 0.55, 0.5, 0.85));
on_tree.add(lashes, wake::even(wake::teal(), "Ink Pen", 0.4, 0.5, 0.8));
// drowned weed hanging from the limbs
let weed = new_path();
for (l, i) in limbs {
	if l[1][0] < 20.0 { continue; }
	let q = l[0][1];
	let len = 50.0 + 90.0 * chance::of(29, i, 1);
	let sway = 10.0 * (chance::of(29, i, 2) - 0.5);
	weed.append(new_curve([q, q + vec2(sway, len * 0.4), q + vec2(-sway, len * 0.75), q + vec2(sway * 0.5, len)]));
	weed.append(new_curve([q + vec2(6, 0), q + vec2(6 - sway, len * 0.3), q + vec2(8 + sway, len * 0.55)]));
}
on_tree.add(weed, wake::tapered(wake::bone(), "Ink Pen", 0.7, 0.3, 0.75));
tree.add(on_tree);

// ---- the eye, open; its pupil a piece of the moon ----

let eye_c = new_canvas();
let e = art::eye(EYE, WITNESS_EYE_L, #{ openness: WITNESS_EYE_OPEN, gaze: 0.0, seed: 77, messiness: 0.2 });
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
	up_fold.push(EYE + vec2(u * WITNESS_EYE_L * 1.08, -WITNESS_EYE_L * WITNESS_EYE_OPEN * 0.5 * bow - 26.0 * bow - 6.0));
	low_fold.push(EYE + vec2(u * WITNESS_EYE_L * 1.02, WITNESS_EYE_L * WITNESS_EYE_OPEN * 0.5 * bow + 16.0 * bow + 4.0));
}
big.append(new_polyline(up_fold)).append(new_polyline(low_fold));
eye_c.add(big, wake::tapered(wake::glow(), "Ink Pen", 1.2, 0.4, 0.9));
let big_lashes = new_path().append((1..14).map(|j| {
	let u = -0.5 + j / 14.0;
	let bow = 1.0 - 4.0 * u * u;
	let base = EYE + vec2(u * WITNESS_EYE_L * 0.96, -WITNESS_EYE_L * WITNESS_EYE_OPEN * 0.5 * bow - 8.0 * bow);
	let dir = vec2(u * 1.3, -1.0).normalized();
	new_curve([base, base + dir * 16.0, base + dir * 30.0 + vec2(u * 18.0, 4.0)])
}));
eye_c.add(big_lashes, wake::tapered(wake::card_ink(), "Ink Pen", 1.0, 0.5, 0.9));
// its sap, out of the eye's corner and down to the stairs
let sap = [EYE + vec2(-34, WITNESS_EYE_L * WITNESS_EYE_OPEN * 0.5 + 6.0), EYE + vec2(-40, 110), vec2(620, 790), vec2(608, 842)];
eye_c.add(new_curve(sap), wake::tapered(wake::gold(), "Ink Pen", 2.2, 0.5, 0.95));
eye_c.add(new_curve([sap[1] + vec2(6, 6), sap[1] + vec2(10, 40), sap[1] + vec2(9, 66)]), wake::tapered(wake::gold(), "Ink Pen", 1.2, 0.3, 0.85));

// ---- the stairs: what it saw, four letters to a step ----

let steps_c = new_canvas();
for i in 0..11 {
	let c = step_at.call(i);
	let drowned = c.y > WITNESS_HORIZON;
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
		let ripple = new_path().append([c.y - 6.0, c.y + 9.0].map(|y| new_line(vec2(c.x - STEP_W * 0.6, y), vec2(c.x + STEP_W * 0.6, y + 1.0))));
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
wolves_c.add(wake::halo(A + vec2(-4, -46), 20.0, 70.0, 3, wake::cold(), 1.2, #{ strength: 0.18 }));
wolves_c.add(wake::halo(B + vec2(-4, -52), 20.0, 76.0, 3, wake::cold(), 1.2, #{ strength: 0.18 }));
for w in pale { wolves_c.add(wake::velvet(w, new_path(), wake::bone(), #{ w: 4.0 })); }
let fur = new_path();
let eyes = new_path();
for pair in [[A, hA], [B, hB]] {
	let at = pair[0];
	let h = pair[1];
	fur.append(new_curve([at + vec2(-0.06, -0.04) * h, at + vec2(-0.16, -0.3) * h, at + vec2(-0.36, -0.32) * h]));
	fur.append(new_curve([at + vec2(-0.38, -0.47) * h, at + vec2(-0.14, -0.64) * h, at + vec2(-0.03, -0.88) * h, at + vec2(0.0, -0.97) * h]));
	eyes.append(wake::disc(at + vec2(0.14, -1.07) * h, 1.8));
}
fur.append(new_curve([C + vec2(-0.5, -0.64) * hC, C + vec2(0.1, -0.67) * hC, C + vec2(0.27, -0.76) * hC, C + vec2(0.5, -0.36) * hC]));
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
let rings = new_path().append((0..3).map(|k| wake::oval(C + vec2(0.66, 0.0) * hC + vec2(0, 2), 8.0 + k * 9.0, 0.28)));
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
for (word, wi) in words {
	if wi > 1 { break; }
	let pts = shapes::curve(streams[wi], 10);
	wolves_c.add(wake::haze(pts, 30.0, wake::cold(), 0.1));
	let said = art::morse_along(new_polyline(pts), word, #{ dot: 10.0, dash: 28.0, gaps: [10.0, 38.0, 38.0], draw: |m| {
		if m.kind == "dot" { wake::disc(m.position, m.length * 0.5) } else { wake::oval(m.position, m.length * 0.5, 0.2).rotate_around(m.position, m.angle) }
	} });
	puffs.append([said.dots, said.dashes]);
}
wolves_c.add(puffs.hatch(1.4, #{ angle: [0.5] }), wake::even(wake::song(), "Ink Pen", 1.1, 0.85, 0.95));
wolves_c.add(puffs, wake::even(wake::glow(), "Ink Pen", 0.5, 0.6, 0.85));

// ---- the water about its roots ----

let shallows = new_canvas();
let ripples = wake::ripples(6, 220, WITNESS_W, WITNESS_HORIZON, WITNESS_H, 50, new_path(), 0.0).dark;
for r in roots { let q = r[0][r[0].len() - 1]; for k in 0..3 { ripples.append(wake::oval(vec2(q.x, WITNESS_HORIZON + 6), r[1][r[1].len() - 1] * 0.8 + k * 14.0, 0.2)); } }
ripples.erase_inside(bare_at.call(4.0), #{ fill_rule: "nonzero" });
shallows.add(ripples, wake::tapered(wake::glow(), "Ink Pen", 1.4, 0.2, 0.8));

// ---- Ysolt at the quay's end, the glass eye at her feet, warm ----

let quay = wake::quay(246.0, 1500.0);
let her = wake::ysolt(YSOLT, WITNESS_K);
let glass = new_canvas();
let GE = vec2(216, 1484);
glass.add(wake::halo(GE, 8.0, 34.0, 3, wake::gold(), 1.0, #{ strength: 0.35 }));
glass.add(wake::velvet(wake::disc(GE, 11.0), new_path(), wake::bone(), #{ w: 2.4 }));
glass.add(wake::disc(GE + vec2(3, -1), 5.0).hatch(1.2, #{ angle: [0.6] }), wake::even(wake::bronze(), "Ink Pen", 1.4, 0.8, 0.95));
glass.add(wake::disc(GE + vec2(3.5, -1), 1.8), wake::even(wake::card_ink(), "Ink Pen", 1.4, 0.8, 0.95));
glass.add(wake::disc(GE, 11.0), wake::even(wake::gold(), "Ink Pen", 0.5, 0.7, 0.9));

// ---- her writing, over it all, and the page ----

journal_entry.add(story::page("witness", [sky, water, church, shallows, tree, eye_c, piece.canvas, steps_c, wolves_c, quay, her, glass], 330, 24.0));

// ==== veiled ====

// The last night, the twelfth hour: the Veiled. A woman made of the dark
// between the stars, veiled and weeping, crowned with black glass (its
// jewel a piece of the moon, LOOKDOWN's K), threaded with light like veins
// that all run to her heart; her heart is Luned's, clear as ice and
// turning: a circular maze, the way in from the gap in its rim (a gold
// vein runs to it) to the eye at its middle spelling what she says,
// Vigenere under her halo's key. Her halo is of moons: ten faces, two a
// letter as the first page counts (YSOLT; the song says her halo is the
// key; the wolves said HER HEART). She brings nothing. Her train runs back
// over the water and ends at Ysolt's heels.

seed(1212);

const VEILED_W = 1200.0;
const VEILED_H = 1600.0;
const VEILED_HORIZON = 1190.0;
let YSOLT = vec2(150, 1502);
const VEILED_K = 1.8;
let HEAD = vec2(790, 300);
let HEART = vec2(790, 640);
const VEILED_MAZE = 340.0;
const VEILED_MAZE_R = 163.0;

let secrets = chain("wake").run();
let maze = secrets.get("maze.maze").value();
let moons = story::moon_digits(story::halo_key());

// ---- her shape ----

let body_pts = [
	vec2(768, 352), vec2(764, 394), vec2(700, 406), vec2(612, 426), vec2(586, 474), vec2(600, 566), vec2(646, 700), vec2(690, 806),
	vec2(672, 884), vec2(620, 1000), vec2(560, 1120), vec2(516, 1198), vec2(1064, 1198), vec2(1012, 1100), vec2(952, 982),
	vec2(906, 884), vec2(890, 806), vec2(934, 700), vec2(980, 566), vec2(994, 474), vec2(968, 426), vec2(880, 406), vec2(816, 394), vec2(812, 352),
];
let body = shapes::closed(shapes::loop_curve(body_pts, 4));
// her arms down, her hands held either side of her heart
let arm_l = [vec2(606, 440), vec2(570, 560), vec2(590, 680), vec2(648, 770)];
let arm_r = [vec2(974, 440), vec2(1010, 560), vec2(990, 680), vec2(932, 770)];
let arm_w = [44.0, 36.0, 30.0, 24.0];
let arms = new_path().append(new_tube(arm_l, arm_w)).append(new_tube(arm_r, arm_w));
// hands, fingers reaching toward her heart but not into it
fn veiled_hand(at, toward_, side) {
	let d = (toward_ - at).normalized();
	let n = vec2(-d.y, d.x) * side;
	let p = new_path();
	p.append(wake::oval(at, 16.0, 0.8).rotate_around(at, d.angle()));
	for f in 0..4 {
		let base = at + d * 10.0 + n * (-9.0 + 6.0 * f);
		let tip = base + d.rotated(side * (0.25 - 0.14 * f)) * (if f == 1 || f == 2 { 30.0 } else { 24.0 });
		p.append(new_tube([base, (base + tip) / 2.0 + n * 2.0, tip], [6.0, 5.0, 3.0]));
	}
	p.append(new_tube([at - n * 10.0, at - n * 16.0 + d * 12.0, at - n * 14.0 + d * 22.0], [7.0, 6.0, 3.5]));
	p
}
let hands = new_path().append(veiled_hand(arm_l[3], HEART, 1.0)).append(veiled_hand(arm_r[3], HEART, -1.0));
let face = wake::oval(HEAD, 50.0, 1.3);
let neck = new_tube([HEAD + vec2(0, 40), HEAD + vec2(0, 100)], [44.0, 52.0]);

// the train, back over the water to Ysolt's heels
let train_top = [vec2(560, 1186), vec2(430, 1252), vec2(318, 1346), vec2(226, 1446), vec2(150, 1500), vec2(126, 1506)];
let train_bottom = [vec2(140, 1510), vec2(238, 1478), vec2(330, 1430), vec2(500, 1350), vec2(720, 1282), vec2(960, 1222), vec2(1062, 1196)];
let train = shapes::closed(shapes::curve(train_top, 6) + shapes::curve(train_bottom, 6));

let heart_at = |g| wake::disc(HEART, VEILED_MAZE_R + 8.0 + g);
let bare_at = |g| heart_at.call(g);

// ---- the night ----

let sky = wake::night_sky(VEILED_W, VEILED_HORIZON, 660, bare_at);
sky.add(wake::stars(4, 140, VEILED_W, 20, 1140, new_path().append([wake::rect(-100, 200, 430, 3000), heart_at.call(30.0)])), wake::starlight());
sky.add(wake::far_moon(vec2(1110, 1110), 26.0));

let water = wake::night_sea(VEILED_W, VEILED_H, VEILED_HORIZON, 1400, bare_at);
let ripples = wake::ripples(6, 220, VEILED_W, VEILED_HORIZON, VEILED_H, 50, new_path(), 0.0).dark;
ripples.erase_inside(train, #{ fill_rule: "nonzero" });
water.add(ripples, wake::tapered(wake::glow(), "Ink Pen", 1.4, 0.2, 0.8));

// ---- her halo of moons, two faces a letter, read left to right ----

let halo_c = new_canvas();
let HC = HEAD + vec2(0, -20);
let HR = 205.0;
halo_c.add(wake::halo(HC, HR - 30.0, HR + 30.0, 3, wake::teal(), 1.0, #{ strength: 0.2 }));
halo_c.add(new_polyline(shapes::arc_points(HC, HR, PI() + 0.12, 2.0 * PI() - 0.12, 60)), wake::even(wake::gold(), "Ink Pen", 0.7, 0.6, 0.85));
halo_c.add(new_polyline(shapes::arc_points(HC, HR + 26.0, PI() + 0.2, 2.0 * PI() - 0.2, 60)), wake::tapered(wake::gilt(), "Ink Pen", 0.5, 0.3, 0.75));
for (d, i) in moons {
	let a = PI() + 0.22 + (PI() - 0.44) * i / (moons.len() - 1);
	let at = HC + shapes::polar(a) * HR;
	halo_c.add(wake::halo(at, 24.0, 40.0, 2, wake::glow(), 1.0, #{ strength: 0.3 }));
	halo_c.add(wake::moon_face(at, 24.0, d, wake::gold()));
}

// ---- her crown of black glass ----

let crown = new_canvas();
let spikes = new_path();
let facets = new_path();
for j in 0..11 {
	if j == 5 { continue; }
	let a = -PI() / 2.0 + (j - 5) * 0.19;
	let base = HEAD + shapes::polar(a) * 44.0 + vec2(0, -14);
	let len = 60.0 + 90.0 * (1.0 - ((j - 5).abs() / 5.0)) * (0.7 + 0.3 * chance::of(41, j, 1));
	let d = shapes::polar(a + 0.06 * (chance::of(41, j, 2) - 0.5));
	let n = vec2(-d.y, d.x);
	let w = 8.0 + 6.0 * (1.0 - (j - 5).abs() / 5.0);
	let tip = base + d * len;
	spikes.append(shapes::closed([base + n * w, base + d * (len * 0.7) + n * (w * 0.7), tip, base + d * (len * 0.6) - n * (w * 0.8), base - n * w]));
	facets.append(new_polyline([base + n * (w * 0.15), base + d * (len * 0.66) + n * (w * 0.1), tip]));
}
let band = new_tube(shapes::arc_points(HEAD + vec2(0, -14), 46.0, -PI() / 2.0 - 1.05, -PI() / 2.0 + 1.05, 16), 12.0);
crown.add(wake::velvet(new_path().append(spikes).append(band), new_path(), wake::night(), #{ w: 4.0 }));
crown.add(spikes, wake::even(wake::glow(), "Ink Pen", 0.6, 0.6, 0.85));
crown.add(facets, wake::tapered(wake::song(), "Ink Pen", 0.5, 0.3, 0.8));
crown.add(band, wake::even(wake::gold(), "Ink Pen", 0.7, 0.7, 0.9));
let piece = wake::shard(story::shard_of("veiled"), HEAD + vec2(0, -122), 44.0, 0.0, story::piece_letter("veiled"));

// ---- her, the dark between the stars ----

let her_c = new_canvas();
let all_of_her = new_path().append(body).append(arms).append(hands).append(neck).append(face).append(train);
her_c.add(wake::velvet(all_of_her, heart_at.call(6.0), "#04060a", #{ w: 7.0 }));
// the stars in her
let in_her = new_path();
let her_body = new_path().append(body).append(arms);
for k in 0..420 {
	let p = vec2(500 + 600 * chance::of(43, k, 1), 340 + 880 * chance::of(43, k, 2));
	if (p - HEART).length() < VEILED_MAZE_R + 24.0 { continue; }
	if !her_body.contains(p, #{ fill_rule: "nonzero" }) { continue; }
	in_her.append(new_circle(p, if chance::of(43, k, 3) > 0.92 { 1.8 } else { 0.9 }));
}
for k in 0..90 {
	let t = chance::of(47, k, 1);
	let a = shapes::curve(train_top, 6);
	let b = shapes::curve(train_bottom, 6);
	let i = (t * (a.len() - 1)).to_int();
	let top = a[i];
	let bottom = b[b.len() - 1 - ((t * (b.len() - 1)).to_int())];
	let p = top + (bottom - top) * (0.15 + 0.7 * chance::of(47, k, 2));
	in_her.append(new_circle(p, if chance::of(47, k, 3) > 0.9 { 1.6 } else { 0.8 }));
}
her_c.add(in_her, wake::even(wake::cold(), "Ink Pen", 1.4, 0.6, 0.9));
// her edge, faintly lit, and the train's
let edge = new_path().append(new_curve(train_top)).append(body).append(arms).append(hands).append(face).append(neck);
edge.erase_inside(heart_at.call(2.0), #{ fill_rule: "nonzero" });
her_c.add(edge, wake::even(wake::glow(), "Ink Pen", 0.7, 0.4, 0.8));
her_c.add(wake::halo(HEAD, 60.0, 120.0, 3, wake::teal(), 1.2, #{ strength: 0.16 }));
// the veins of light, all running to her heart
let veins = new_path();
let starts = [arm_l[3] + vec2(-8, 16), arm_r[3] + vec2(8, 16), vec2(600, 1170), vec2(700, 1180), vec2(880, 1180), vec2(1010, 1170), HEAD + vec2(0, 60), vec2(640, 470)];
for (s0, i) in starts {
	let end = HEART + (s0 - HEART).normalized() * (VEILED_MAZE_R + 10.0);
	let mid = (s0 + end) / 2.0 + vec2(30.0 * (chance::of(53, i, 1) - 0.5), 20.0 * (chance::of(53, i, 2) - 0.5));
	let pts = shapes::curve([s0, mid, end], 8);
	veins.append(new_polyline(pts));
	for b in 0..3 {
		let q = pts[2 + b * 4];
		let off = vec2(18.0 * (chance::of(53, i * 3 + b, 3) - 0.5), 26.0 * (chance::of(53, i * 3 + b, 4) - 0.2));
		veins.append(new_curve([q, q + off * 0.5 + vec2(6, 0), q + off]));
	}
}
veins.erase_inside(heart_at.call(4.0), #{ fill_rule: "nonzero" });
her_c.add(veins, wake::tapered(wake::song(), "Ink Pen", 0.9, 0.2, 0.85));
// the gold vein, from her left shoulder into the gap in her heart's rim
let gap_turn = (maze.entrance + 0.5) / maze.sectors[maze.sectors.len() - 1];
let gap_a = -PI() / 2.0 + 2.0 * PI() * gap_turn;
let gap_at = HEART + shapes::polar(gap_a) * (VEILED_MAZE_R + 4.0);
let gold_vein = shapes::curve([arm_r[0] + vec2(-14, 6), vec2(930, 470), gap_at + shapes::polar(gap_a) * 30.0, gap_at], 8);
her_c.add(new_polyline(gold_vein), wake::tapered(wake::gold(), "Ink Pen", 1.3, 0.4, 0.95));

// her face under the veil: shut eyes, weeping
let face_c = new_canvas();
let feat = new_path();
for s in [-1.0, 1.0] {
	let e = HEAD + vec2(s * 19.0, -6.0);
	feat.append(new_curve([e + vec2(-13, 0), e + vec2(0, 5), e + vec2(13, 0)]));
	for l in 0..5 { feat.append(new_line(e + vec2(-8 + l * 4, 4.0), e + vec2(-9 + l * 4.4, 10))); }
	feat.append(new_curve([e + vec2(-14, -12), e + vec2(0, -17), e + vec2(14, -12)]));
}
feat.append(new_curve([HEAD + vec2(-2, 2), HEAD + vec2(-4, 24), HEAD + vec2(3, 28)]));
feat.append(new_curve([HEAD + vec2(-13, 44), HEAD + vec2(0, 48), HEAD + vec2(13, 44)]));
feat.append(new_curve([HEAD + vec2(-9, 41), HEAD + vec2(0, 39), HEAD + vec2(9, 41)]));
face_c.add(feat, wake::even(wake::glow(), "Ink Pen", 0.6, 0.6, 0.85));
let tears = new_path();
for s in [-1.0, 1.0] {
	let e = HEAD + vec2(s * 19.0, 4.0);
	tears.append(new_curve([e, e + vec2(s * 2.0, 22), e + vec2(s * 1.0, 46), e + vec2(s * 4.0, 70)]));
	tears.append(wake::disc(e + vec2(s * 4.0, 78), 2.2));
}
face_c.add(tears, wake::tapered(wake::song(), "Ink Pen", 0.9, 0.4, 0.95));
// the veil, fine as smoke, over her face and down to her shoulders, and
// behind her heart
let veil = new_canvas().keep_bare(heart_at.call(0.0), #{ fill_rule: "nonzero", reach: 4.0 });
let veil_top = HEAD + vec2(0, -30);
let folds = new_path().append((0..34).map(|k| {
	let u = -1.0 + 2.0 * k / 33.0;
	let top = veil_top + vec2(u * 46.0, 0);
	let low = vec2(HEAD.x + u * 176.0, 470.0 - 26.0 * (1.0 - u * u) + 8.0 * (k % 2));
	new_curve([top, (top + low) / 2.0 + vec2(u * 16.0, 0), low])
}));
veil.add(folds, wake::tapered(wake::bone(), "Ink Pen", 0.45, 0.25, 0.6));
let hem = (0..=40).map(|k| {
	let u = -1.0 + 2.0 * k / 40.0;
	vec2(HEAD.x + u * 176.0, 470.0 - 26.0 * (1.0 - u * u) + 8.0 * ((k * 34 / 40) % 2))
});
veil.add(new_curve(hem), wake::even(wake::glow(), "Ink Pen", 0.7, 0.5, 0.85));

// ---- her heart, Luned's: clear as ice, turning; the way in spells it ----

let heart_c = new_canvas();
heart_c.add(wake::halo(HEART, VEILED_MAZE_R + 12.0, VEILED_MAZE_R + 70.0, 4, wake::song(), 1.0, #{ strength: 0.3 }));
let drawn = illustration("circular_maze", #{ size: VEILED_MAZE, glyph_size: 22.0 }).run(#{
	maze: maze,
	wall_style: #{ style: wake::even(wake::teal(), "Ink Pen", 0.9, 0.75, 0.9) },
	heart_style: #{ style: wake::even(wake::glow(), "Ink Pen", 0.9, 0.75, 0.9) },
	symbol_set: symbol_set("heart_letters", #{ color: wake::card_ink(), size: 22.0 }),
})[0];
heart_c.add(drawn.translate_by(HEART - vec2(VEILED_MAZE / 2.0, VEILED_MAZE / 2.0)));
heart_c.add(wake::disc(HEART, VEILED_MAZE_R + 8.0), wake::even(wake::glow(), "Ink Pen", 0.8, 0.6, 0.85));
// turning
let turning = new_path().append((0..6).map(|k| {
	let a = k * PI() / 3.0 + 0.3;
	new_polyline(shapes::arc_points(HEART, VEILED_MAZE_R + 22.0 + 6.0 * (k % 2), a, a + 0.5, 8))
}));
heart_c.add(turning, wake::tapered(wake::song(), "Ink Pen", 0.8, 0.2, 0.8));

// ---- Ysolt at the quay's end; the train ends at her heels ----

let quay = wake::quay(246.0, 1500.0);
let train_end = new_canvas();
let tail = shapes::closed(shapes::curve([vec2(262, 1466), vec2(200, 1490), vec2(150, 1500), vec2(126, 1506), vec2(140, 1510), vec2(206, 1500), vec2(270, 1484)], 4));
train_end.add(wake::velvet(tail, new_path(), "#04060a", #{ w: 4.0 }));
let her = wake::ysolt(YSOLT, VEILED_K);

// ---- her writing, over it all, and the page ----

journal_entry.add(story::page("veiled", [sky, water, halo_c, her_c, face_c, veil, crown, piece.canvas, heart_c, quay, train_end, her], 330, 24.0));

// ==== dawn ====

// Dawn: they are gone and the sea is only the sea. Her last words come up
// with the light, written on the water in the last of hers, row on row out
// to the horizon: Vigenere under her pieces put together (each mourner's
// piece laid into the first page's body, crown to feet: LOOKDOWN; the song
// says to put them together, and the words are on the water: look down).
// Ysolt's ledger of the wake lists who came, what each gave, and the shape
// of the piece each brought, with the hours left for her to fill from the
// clock. The sun comes up behind her and her shadow comes back, lying out
// over the water from her heels: long and black, and crowned in black
// glass, the Veiled's. It was not hers for a moment.

seed(1600);

const DAWN_W = 1200.0;
const DAWN_H = 1600.0;
const DAWN_HORIZON = 900.0;
let YSOLT = vec2(150, 1502);
const DAWN_K = 1.8;

let secrets = chain("wake").run();
let last = secrets.text("last.cipher_text");

// ---- the ledger: bare paper, so the dark keeps off it ----

let LEDGER = vec2(900, 330);
let LW = 470.0;
let LH = 420.0;
let ledger_at = |g| new_rectangle(LEDGER, LW + g * 2.0, LH + g * 2.0).rotate_around(LEDGER, 0.025);
let bare_at = |g| ledger_at.call(g);

// ---- the sky going grey, the sun coming up behind her ----

let sky = new_canvas();
sky.add(wake::wash_bare(wake::rect(-30, -30, DAWN_W + 30, DAWN_HORIZON + 16), new_path(), bare_at, wake::indigo(), #{ w: 42.0 }));
sky.add(wake::wash_bare(wake::rect(-30, -30, DAWN_W + 30, 420), new_path(), bare_at, wake::night(), #{ w: 42.0, gap: 24.0, lo: 0.4, hi: 0.7 }));
sky.add(wake::halo(vec2(-60, DAWN_HORIZON - 4), 60.0, 520.0, 6, wake::gold(), 0.16, #{ strength: 0.26 }));
sky.add(wake::halo(vec2(-60, DAWN_HORIZON - 4), 200.0, 760.0, 4, wake::teal(), 0.14, #{ strength: 0.16 }));
let stars = new_path().append((0..40).map(|k| {
	let p = vec2(500 + 700 * chance::of(4, k, 1), 20 + 500 * chance::of(4, k, 2) * chance::of(4, k, 5));
	new_circle(p, 1.0)
}));
stars.erase_inside(bare_at.call(20.0), #{ fill_rule: "nonzero" });
sky.add(stars, wake::even(wake::cold(), "Ink Pen", 1.4, 0.5, 0.8));
sky.add(new_line(vec2(-20, DAWN_HORIZON), vec2(DAWN_W + 20, DAWN_HORIZON + 1)), wake::tapered(wake::gold(), "Ink Pen", 1.2, 0.3, 0.8));

let water = new_canvas();
water.add(wake::wash(wake::rect(-30, DAWN_HORIZON + 2, DAWN_W + 30, DAWN_H + 30), new_path(), wake::sea(), #{ w: 32.0 }));
water.add(wake::wash(wake::rect(-30, 1470, DAWN_W + 30, DAWN_H + 30), new_path(), wake::night(), #{ w: 32.0, gap: 24.0, lo: 0.35, hi: 0.6 }));
water.add(wake::halo(vec2(-60, DAWN_HORIZON + 14), 60.0, 420.0, 4, wake::gold(), 0.1, #{ strength: 0.18 }));

// ---- her shadow, back: from Ysolt's heels out over the water, crowned ----

let FEET = YSOLT + vec2(14, 8);
let L = 940.0;
let along = |f, w| FEET + vec2(f * L, w * 0.56 + f * 22.0);
let side_a = [];
let side_b = [];
for pair in [[0.0, 6.0], [0.2, 26.0], [0.45, 64.0], [0.58, 70.0], [0.64, 44.0], [0.7, 50.0], [0.78, 84.0], [0.83, 80.0], [0.86, 26.0], [0.89, 30.0], [0.92, 52.0], [0.955, 50.0]] {
	side_a.push(along.call(pair[0], -pair[1]));
	side_b.push(along.call(pair[0], pair[1]));
}
let shadow_shape = shapes::closed(shapes::curve(side_a, 4) + shapes::reversed(shapes::curve(side_b, 4)));
let crown_c = new_path();
let head = along.call(0.94, 0.0);
for j in 0..9 {
	let a = (j - 4) * 0.2;
	let d = vec2(a.cos(), a.sin() * 0.56);
	let n = vec2(-d.y, d.x);
	let len = 34.0 + 50.0 * (1.0 - (j - 4).abs() / 4.0);
	let base = head + d * 22.0;
	crown_c.append(shapes::closed([base + n * 5.0, base + d * len, base - n * 5.0]));
}
let shadow = new_path().append(shadow_shape).append(crown_c);

let ripples = wake::ripples(6, 240, DAWN_W, DAWN_HORIZON, DAWN_H, 50, new_path(), 0.0).dark;
ripples.erase_inside(shadow, #{ fill_rule: "nonzero" });
water.add(ripples, wake::tapered(wake::glow(), "Ink Pen", 1.3, 0.2, 0.7));
let shade = new_canvas();
shade.add(wake::velvet(shadow, new_path(), "#010203", #{ w: 6.0 }));
let shadow_edge = new_path().append(shadow);
shade.add(shadow_edge, wake::tapered("#0a1418", "Ink Pen", 0.6, 0.3, 0.7));

// ---- her last words on the water, row on row out to the horizon ----

let words_c = new_canvas();
let counts = [12, 13, 14, 15, 16, 17, 18, 19, 20, 20];
let n = 0;
for (count, i) in counts {
	let y = 944.0 + 40.0 * i + 1.8 * i * i;
	let size = 17.0 + 1.4 * i;
	let step = size * 1.22;
	let cx = 770.0 - 6.0 * i;
	let x0 = cx - step * (count - 1) / 2.0;
	let glint = new_path();
	glint.append(new_line(vec2(x0 - step * 0.6, y + size * 0.62), vec2(x0 + step * (count - 0.4), y + size * 0.62 + 1.0)));
	words_c.add(glint, wake::tapered(wake::teal(), "Ink Pen", 0.8, 0.2, 0.7));
	for j in 0..count {
		if n >= last.len() { break; }
		let at = vec2(x0 + step * j, y + size * 0.09 * (0.7 * j + 1.3 * i).sin());
		words_c.add(write_at(last.sub_string(n, 1), at, #{ style: wake::even(wake::song(), "Ink Pen", 0.9 + 0.04 * i, 0.85, 0.95), type: new_type_style(glyphset("plain"), size) }));
		n += 1;
	}
}

// ---- the ledger of the wake ----

let ledger = new_canvas();
ledger.add(ledger_at.call(0.0), wake::even(wake::card_ink(), "Ink Pen", 0.6, 0.7, 0.9));
ledger.add(ledger_at.call(-6.0), wake::even(wake::card_ink(), "Ink Pen", 0.3, 0.6, 0.8));
let at_l = |x, y| LEDGER + vec2(x - LW / 2.0, y - LH / 2.0).rotated(0.025);
ledger.add(write_at("The ledger of the wake", at_l.call(LW / 2.0, 34.0), wake::card_hand(22.0)));
let cols = [[70.0, "night"], [190.0, "who came"], [300.0, "hour"], [370.0, "gift"], [438.0, "piece"]];
for c in cols { ledger.add(write_at(c[1], at_l.call(c[0], 72.0), wake::card_hand(14.0))); }
let rules = new_path();
rules.append(new_line(at_l.call(20.0, 86.0), at_l.call(LW - 20.0, 86.0)));
let order = ["ringhead", "unwound", "chambered", "finder", "weaver", "bell", "witness", "veiled"];
let nights = #{ "The first night": "first", "The second night": "second", "The third night": "third" };
for (who, i) in order {
	let y = 116.0 + 38.0 * i;
	let m = [];
	for q in story::mourners() { if q[0] == who { m = q; } }
	ledger.add(write_at(nights[story::night(who)], at_l.call(70.0, y), wake::card_hand(14.0)));
	let name = story::name(who);
	name.replace("THE ", "");
	ledger.add(write_at(name, at_l.call(190.0, y), wake::card_hand(15.0)));
	rules.append(new_rectangle(at_l.call(300.0, y), 34.0, 24.0).rotate_around(at_l.call(300.0, y), 0.025));
	ledger.add(write_at(if m[2] == "" { "nothing" } else { m[2] }, at_l.call(370.0, y), wake::card_hand(14.0)));
	rules.append(shapes::closed(wake::shard_points(m[3], at_l.call(438.0, y), 26.0, 0.0)));
	rules.append(new_line(at_l.call(20.0, y + 19.0), at_l.call(LW - 20.0, y + 19.0)));
}
ledger.add(rules, wake::even(wake::card_ink(), "Ink Pen", 0.45, 0.6, 0.85));

// ---- Ysolt at the quay's end, the sun behind her ----

let quay = wake::quay(246.0, 1500.0);
let her = wake::ysolt(YSOLT, DAWN_K);

// ---- her writing, over it all, and the page ----

journal_entry.add(story::page("dawn", [sky, water, words_c, shade, ledger, quay, her], 330, 24.0));
