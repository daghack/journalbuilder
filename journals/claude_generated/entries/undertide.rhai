// The Undertide. A drowned tarot: nine cards and the lid of their box,
// dredged up in the harbour reader's oilcloth the morning after the black
// moon. She painted the deck herself, its cards the old gods of the drowned
// moon, and hid in it who killed her. Small ciphers on some cards (Morse in
// a king's flames, semaphore in a pyre's dancers, letters in the stars,
// knots in a drowned woman's threads, a halo that is a cipher wheel) are
// hints for harder ones on others (an autokey carved on a sea-gate, a
// scytale on a herald's ribbon, a book cipher on Justice's sword into the
// Singer's song), and those three give the key to the riddle on the lid.
//
// Once a journal of 10 entries (lid, singer, drowned, king, pyre, watcher,
// gate, herald, justice, angel), now one: a section for each, each starting
// from its own seed, its constants carrying its name (LID_INK).

import "lib/inks" as inks;
import "lib/chance" as chance;
import "lib/shapes" as shapes;
import "lib/leaves" as leaves;
import "lib/engraving" as engraving;
import "lib/undertide_story" as story;
import "lib/undertide" as ut;

// ==== lid ====

// The lid of the deck's box: the black moon over her bier. A black sun in
// a corona of pale flame, smoke going up off it and a ring in it like a
// pupil; under it the drowned town on the black water, and the bier with
// her laid on it in her shroud. On the bier's face her riddle, and under
// it, cut in red, who killed her (vigenere_cipher, keyed by the riddle's
// answers: where she lies, what killed her, whom she sang for, the last
// words of the gate's, the herald's and justice's truths). Pinned to the
// lid, the note of whoever found it.

seed(1201);

const LID_INK = ut::ink();
const LID_TEAL = ut::teal();
const LID_SEA = ut::sea();
const LID_BLOOD = ut::blood();

let secrets = chain("undertide").run();
let carved = secrets.text("bier.cipher_text");

let leaf = ut::leaf("lid", 12);
let frame = ut::card(leaf, "NINE CARDS", "THE UNDERTIDE");
let B = ut::card_box();
let PIC = ut::picture();

let C = vec2(600, 486);
let R = 168.0;
let HORIZON = 930.0;

// ---- the black moon and its corona ----

let disc = new_circle(C, R);
let pupil_at = C + vec2(18, 58);
let tongues = new_path();
let flame_lines = new_path();
for k in 0..120 {
	let a = 2.0 * PI() * (k + 0.5 * chance::of(1, k, 1)) / 120.0;
	let way = shapes::polar(a);
	let side = (a.cos().abs() ** 1.4);
	let down = max(0.0, a.sin());
	let up = max(0.0, -a.sin());
	let len = (46.0 + 190.0 * side + 90.0 * down - 30.0 * up) * (0.55 + 0.7 * chance::of(1, k, 2));
	if up > 0.82 { continue; }
	let base = C + way * (R + 6.0);
	let t = ut::tongue(base, way, len, 9.0 + 7.0 * chance::of(1, k, 3), 0.22, k, vec2(0, -0.32 * side));
	tongues.append(t);
	// A hair or two along it, pale teal, so it reads as flame.
	let along = (0..=6).map(|j| base + way * (len * 0.8 * j / 6.0) + vec2(0, -0.32 * side) * (len * 0.8 * (j / 6.0) * (j / 6.0)) + vec2(-way.y, way.x) * (0.22 * len * ((j / 6.0) * 2.6 + k * 0.7).sin() * (j / 6.0)));
	flame_lines.append(new_polyline(along));
}
// Its wings: great tongues swept out either side and up, as the fire
// spreads off an eclipse in the old paintings.
for k in 0..36 {
	let side_sign = if k % 2 == 0 { 1.0 } else { -1.0 };
	let j = k / 2;
	let a0 = 0.62 - 1.05 * j / 17.0;
	let a = if side_sign > 0.0 { a0 } else { PI() - a0 };
	let way = shapes::polar(a);
	let len = (150.0 + 170.0 * (1.0 - (a0 - 0.05).abs() / 0.62)) * (0.75 + 0.5 * chance::of(8, k, 1));
	let base = C + way * (R + 4.0);
	let lift = vec2(side_sign * 0.12, -0.42);
	tongues.append(ut::tongue(base, way, len, 15.0 + 10.0 * chance::of(8, k, 2), 0.16, k + 3, lift));
	let along = (0..=8).map(|i| {
		let t = i / 8.0 * 0.85;
		base + way * (len * t) + lift * (len * t * t) + vec2(-way.y, way.x) * (0.16 * len * ((t * 2.6 + (k + 3) * 0.7).sin() * t))
	});
	flame_lines.append(new_polyline(along));
	flame_lines.append(new_polyline(shapes::offset(along, 5.0)));
}
// Smoke off its top: long thin wisps going up, parting and curling.
let wisps = new_path().append((0..7).map(|k| {
	let x0 = C.x - 70.0 + k * 23.0;
	let pts = (0..=24).map(|j| {
		let t = j / 24.0;
		let y = C.y - R * 0.86 - t * (C.y - B.py0 - R * 0.6);
		let x = x0 + (40.0 + k * 9.0) * (t * (3.0 + k * 0.4) + k).sin() * t + (k - 3.0) * 38.0 * t * t;
		vec2(x, y)
	});
	shapes::sliver(pts, 6.0 - k * 0.4)
}));
// The pale ring about the disc, where the corona's brightest.
let rim = shapes::ring(C, R, R + 14.0);

// The great lozenge she ruled across the sky, under the moon.
let lozenge = new_path();
let corners = [vec2(600, B.py0 + 4), vec2(B.px0 + 36, HORIZON - 4), vec2(600, 1404), vec2(B.px1 - 36, HORIZON - 4)];
for j in 0..4 { let a = corners[j]; let b = corners[(j + 1) % 4]; lozenge.append(shapes::sliver([a, a + (b - a) * 0.5, b], 1.8)); }

// ---- the drowned town on the horizon ----

let town = new_path();
let x = B.px0;
let h = 0;
while x < B.px1 {
	let w = 26.0 + 40.0 * chance::of(2, h, 1);
	let tall = 18.0 + 52.0 * chance::of(2, h, 2) * (1.0 - ((x - 600.0) / 560.0).abs() * 0.6);
	let roof = 10.0 + 22.0 * chance::of(2, h, 3);
	town.append(shapes::closed([vec2(x, HORIZON + 6), vec2(x, HORIZON - tall), vec2(x + w / 2.0, HORIZON - tall - roof), vec2(x + w, HORIZON - tall), vec2(x + w, HORIZON + 6)]));
	x += w - 3.0;
	h += 1;
}
// Its spires: the church's, the bell tower leaning, half gone under.
for s in [[310.0, 150.0, 0.0], [468.0, 96.0, 0.0], [812.0, 182.0, 0.08], [948.0, 84.0, -0.05]] {
	let base = vec2(s[0], HORIZON + 6);
	let tip = base + vec2(s[2] * s[1], -s[1]);
	let w = s[1] * 0.12 + 8.0;
	town.append(shapes::closed([base + vec2(-w, 0), base + vec2(-w, -s[1] * 0.55) + vec2(s[2] * s[1] * 0.55, 0), tip, base + vec2(w, -s[1] * 0.55) + vec2(s[2] * s[1] * 0.55, 0), base + vec2(w, 0)]));
}

// ---- the sky ----

let sky = shapes::closed([vec2(B.px0, B.py0), vec2(B.px1, B.py0), vec2(B.px1, HORIZON), vec2(B.px0, HORIZON)]);
let note_at = vec2(276, 262);
let note_box = shapes::closed([vec2(-168, -92), vec2(168, -92), vec2(168, 92), vec2(-168, 92)].map(|q| note_at + q.rotated(-0.045)));
let stars = ut::star_holes(sky, new_path().append(new_circle(C, R + 260)).append(note_box), 70, 7);
let bare = new_path().append(new_circle(C, R + 14.0)).append(tongues).append(wisps).append(lozenge).append(stars).append(note_box);
let night = ut::glow_rings(sky, bare, C, R + 10.0, 1060.0, 3.1, [0.7, 1.1, 1.6, 2.2, 2.7], #{ seed: 3 });

// The moon, behind the note.
let moon = new_canvas().keep_bare(note_box);
let pupil = shapes::ring(pupil_at, 13.0, 21.0);
let inside_stars = new_path();
for k in 0..16 {
	let p = C + shapes::polar(2.0 * PI() * chance::of(3, k, 1)) * (R * 0.85 * chance::of(3, k, 2).sqrt());
	if (p - pupil_at).length() > 34.0 { inside_stars.append(new_circle(p, if k % 5 == 0 { 1.8 } else { 1.0 })); }
}
moon.add(engraving::mass(disc, new_path().append(pupil).append(inside_stars), LID_INK, 1.1));
moon.add(pupil, inks::fine(LID_SEA, 0.8));
moon.add(flame_lines, inks::fine(LID_SEA, 0.7));
moon.add(tongues.copy().erase_inside(disc), inks::fine(LID_TEAL, 0.6));
moon.add(new_circle(C, R + 14.0), inks::fine(LID_TEAL, 0.7));

// ---- the bier, and her on it ----

let TOP = 1118.0;
let FRONT = 1150.0;
let FOOT = 1330.0;
let L = 212.0;
let Rt = 988.0;
let slab_top = shapes::closed([vec2(L + 26, TOP), vec2(Rt - 26, TOP), vec2(Rt, FRONT), vec2(L, FRONT)]);
let slab_front = shapes::closed([vec2(L, FRONT), vec2(Rt, FRONT), vec2(Rt, FOOT), vec2(L, FOOT)]);
let plinth = shapes::closed([vec2(L - 40, FOOT), vec2(Rt + 40, FOOT), vec2(Rt + 40, FOOT + 38), vec2(L - 40, FOOT + 38)]);
let field = shapes::closed([vec2(L + 30, FRONT + 22), vec2(Rt - 30, FRONT + 22), vec2(Rt - 30, FOOT - 20), vec2(L + 30, FOOT - 20)]);
// Her, in her shroud, head to the left, face up: a long pale shape, bound.
let T = TOP;
let body_pts = [vec2(262, T + 4), vec2(258, T - 22), vec2(270, T - 46), vec2(292, T - 58), vec2(312, T - 62), vec2(322, T - 70), vec2(332, T - 60), vec2(338, T - 52),
	vec2(352, T - 42), vec2(372, T - 50), vec2(410, T - 60), vec2(456, T - 62), vec2(500, T - 70), vec2(536, T - 74), vec2(572, T - 66), vec2(620, T - 58), vec2(680, T - 54),
	vec2(740, T - 52), vec2(790, T - 58), vec2(830, T - 52), vec2(872, T - 46), vec2(898, T - 58), vec2(914, T - 76), vec2(926, T - 72), vec2(930, T - 40), vec2(928, T + 4)];
let body = shapes::shape(shapes::curve(body_pts, 5));
let bands = new_path().append((0..38).map(|k| {
	let x = 268.0 + k * 17.6 + 5.0 * (k * 1.3).sin();
	new_polyline([vec2(x - 10, T + 6), vec2(x, T - 36), vec2(x + 12, T - 84)])
}));
bands.erase_outside(body);
// Her scarf, red: wound once round her throat, its end over the slab's
// edge and hanging down its face.
let wrap = new_curve([vec2(338, T - 56), vec2(356, T - 48), vec2(362, T - 34), vec2(350, T - 30), vec2(336, T - 40)], #{ closed: true });
let tail = new_tube([vec2(352, T - 36), vec2(366, T - 8), vec2(374, FRONT + 4), vec2(384, FRONT + 40), vec2(380, FRONT + 76)], [10.0, 12.0, 12.0, 14.0, 16.0]);
let fringe = new_path().append((0..5).map(|k| { let f = vec2(372 + k * 4.0, FRONT + 82); new_line(f, f + vec2(1.0 + k * 0.6, 16)) }));
let scarf = new_path().append(wrap).append(tail);
let bier_shape = new_path().append(slab_top).append(slab_front).append(body).append(plinth);

// The bier and her on it, all behind her scarf.
let bier = new_canvas().keep_bare(scarf);
bier.add(slab_front.hatch(2.2, #{ angle: [0.0], roughness: 0.5 }).erase_inside(field), inks::fine(LID_INK, 1.1));
bier.add(slab_front.hatch(3.0, #{ angle: [0.9], roughness: 0.6 }).erase_inside(field), inks::fine(ut::indigo(), 0.9));
bier.add(field.hatch(3.4, #{ angle: [0.0], roughness: 0.5 }), inks::fine(ut::teal(), 0.45));
bier.add(engraving::shade(slab_top, 2.0, #{ angle: [0.0], roughness: 0.4 }), inks::fine(LID_INK, 0.7));
bier.add(engraving::mass(plinth, new_path(), LID_INK, 1.4));
bier.add(slab_top.copy(), inks::contour(LID_INK, 1.3));
bier.add(slab_front.copy(), inks::contour(LID_INK, 1.5));
bier.add(field, inks::detail(LID_INK, 1.0));
bier.add(body, inks::contour(LID_INK, 1.3), #{ covers: true });
bier.add(engraving::shade(body, 2.6, #{ angle: [0.15], roughness: 0.5, lit: vec2(0, -16) }), inks::fine(LID_TEAL, 0.7));
bier.add(bands, inks::fine(LID_TEAL, 0.8));
let stone = new_canvas().add(bier);
stone.add(engraving::mass(scarf, new_path(), LID_BLOOD, 1.2));
stone.add(fringe, inks::detail(LID_BLOOD, 1.2));
// Her riddle, and under it what she cut in red.
stone.add(ut::spaced(story::riddle(), vec2(600, FRONT + 50), leaves::figures_hand(19.0, LID_INK), 2.0));
let half = carved.len() / 2;
stone.add(ut::spaced(carved.sub_string(0, half + 1), vec2(600, FRONT + 104), leaves::figures_hand(30.0, LID_BLOOD), 4.0));
stone.add(ut::spaced(carved.sub_string(half + 1), vec2(600, FRONT + 148), leaves::figures_hand(30.0, LID_BLOOD), 4.0));

// ---- the water ----

let water = shapes::closed([vec2(B.px0, HORIZON), vec2(B.px1, HORIZON), vec2(B.px1, B.py1), vec2(B.px0, B.py1)]);
let road = engraving::moon_road(600, HORIZON + 8, 1110, 150, 4);
let glints = new_path().append(road);
for k in 0..40 {
	let p = vec2(B.px0 + 30 + (B.px1 - B.px0 - 60) * chance::of(4, k, 1), HORIZON + 14 + 170 * chance::of(4, k, 2));
	let w = 6 + 14 * chance::of(4, k, 3);
	glints.append(shapes::sliver([p, p + vec2(w / 2.0, 0.3), p + vec2(w, 0)], 1.2));
}
let sea_ink = new_canvas();
sea_ink.add(engraving::black_water(water, glints.append(bier_shape), LID_INK, #{ gap: 2.5, seed: 5 }));
let town_ink = new_canvas();
town_ink.add(engraving::mass(town, new_path(), LID_INK, 1.2));

// The ground under the bier, black to the frame.
let ground = shapes::closed([vec2(B.px0, FOOT + 22), vec2(B.px1, FOOT + 22), vec2(B.px1, B.py1), vec2(B.px0, B.py1)]);
let ground_ink = new_canvas();
ground_ink.add(engraving::mass(ground, plinth.copy(), LID_INK, 1.3));

// ---- the note pinned to the lid ----

let note = new_canvas();
note.add(note_box, inks::detail(LID_INK, 1.0));
note.add(write_block("Nine cards and the lid of their box, dredged up in her oilcloth the morning after the black moon. She read the cards for the harbour; at the last, I think, they read her. It is all in them, if they are read together.", note_at + vec2(-150, -74), 300, leaves::note_hand(21.0, LID_INK)).canvas.rotate_around(note_at, -0.045));
note.add(new_circle(note_at + vec2(-140, -80).rotated(-0.045), 4.0), inks::contour(LID_BLOOD, 1.6));

leaf.figures.add(night).add(town_ink).add(moon).add(sea_ink).add(ground_ink).add(stone).add(note);
journal_entry.add(ut::page(leaf));

// ==== singer ====

// I, the Singer: hooded, faceless, six-armed, sitting on the steps before
// a lit door and playing a cello with a skull for its scroll. Her song is
// cut into the steps below her, a line to a step: the book the sword's
// numbers count into (word, then letter, as the Watcher's stars say),
// its words counted from the top step down.

seed(1501);

const SINGER_INK = ut::ink();
const SINGER_INDIGO = ut::indigo();
const SINGER_TEAL = ut::teal();
const SINGER_SEA = ut::sea();
const SINGER_BLOOD = ut::blood();

let leaf = ut::leaf("singer", 15);
ut::card(leaf, "I", "THE SINGER");
let B = ut::card_box();
let OUT = ut::outside();
let NZ = #{ fill_rule: "nonzero" };

// An ink pen in `colour` (a colour or a gradient), `width` wide.
fn pen(colour, width) { new_style(new_brush_style(colour, "Ink Pen", width, #{ min_pressure: 0.55, max_pressure: 0.9, pressure_profile: "constant", color_jitter: 0.04 }), inks::hand(1, 0.0, 0.0)) }

// ---- the wall, the door, the steps ----

let LAND = 1050.0;
let STEP0 = 1094.0;
let RISE = 43.0;
let GLOW = vec2(628, 520);
let DOOR = vec2(600, 476);
let RIN = 214.0;
let ROUT = 272.0;
let door = shapes::closed([vec2(DOOR.x - RIN, LAND)] + shapes::arc_points(DOOR, RIN, PI(), 2.0 * PI(), 36) + [vec2(DOOR.x + RIN, LAND)]);
let arch = shapes::closed(shapes::arc_points(DOOR, ROUT, PI(), 2.0 * PI(), 40) + shapes::arc_points(DOOR, RIN, 2.0 * PI(), PI(), 36));
let jambs = ut::rect(DOOR.x - ROUT, DOOR.y, DOOR.x - RIN, LAND).append(ut::rect(DOOR.x + RIN, DOOR.y, DOOR.x + ROUT, LAND));
let caps = ut::rect(DOOR.x - ROUT - 14, DOOR.y - 2, DOOR.x - RIN + 8, DOOR.y + 22).append(ut::rect(DOOR.x + RIN - 8, DOOR.y - 2, DOOR.x + ROUT + 14, DOOR.y + 22));
let frame = new_path().append(arch).append(jambs).append(caps);
// its joints and the lit edge round its opening
let joints = new_path().append((1..11).map(|k| {
	let a = PI() + PI() * k / 11.0;
	shapes::sliver([DOOR + shapes::polar(a) * (RIN + 2.0), DOOR + shapes::polar(a) * (ROUT - 2.0)], 2.6)
}));
for y in [560.0, 650.0, 740.0, 830.0, 920.0, 1000.0] {
	joints.append(shapes::sliver([vec2(DOOR.x - ROUT + 2, y), vec2(DOOR.x - RIN - 2, y)], 2.6)).append(shapes::sliver([vec2(DOOR.x + RIN + 2, y + 30), vec2(DOOR.x + ROUT - 2, y + 30)], 2.6));
}
let door_lip = shapes::sliver([vec2(DOOR.x - RIN - 5, LAND - 2)] + shapes::arc_points(DOOR, RIN + 5.0, PI(), 2.0 * PI(), 36) + [vec2(DOOR.x + RIN + 5, LAND - 2)], 3.2);
// the brick courses of the wall
let mortar = new_path();
let row = 0;
let y = B.py0 + 10.0;
while y < LAND {
	mortar.append(shapes::sliver([vec2(B.px0 - 10, y), vec2(B.px1 + 10, y + 1.5 * chance::either_way(52, row, 1))], 3.0));
	let x = B.px0 - 40.0 + (if row % 2 == 0 { 0.0 } else { 48.0 });
	while x < B.px1 + 10.0 {
		mortar.append(shapes::sliver([vec2(x, y + 2), vec2(x + 1.5 * chance::either_way(53, row * 30 + x.to_int(), 1), y + 34)], 2.8));
		x += 96.0;
	}
	row += 1;
	y += 36.0;
}
// the landing and the eight steps down, each with a line of her song
let landing = ut::rect(B.px0 - 10, LAND, B.px1 + 10, STEP0);
let treads = new_path();
let risers = new_path();
let song = content("song").split("\n");
let lines = [];
for l in song { if l.len() > 0 { lines.push(l.to_upper()); } }
let words = new_canvas();
let panels = new_path();
for (line, k) in lines {
	let top = STEP0 + RISE * k;
	treads.append(ut::rect(B.px0 - 10, top, B.px1 + 10, top + 7.0));
	risers.append(ut::rect(B.px0 - 10, top + 7.0, B.px1 + 10, top + RISE));
	let written = ut::spaced(line, vec2(600, top + 7.0 + (RISE - 7.0) / 2.0 + 1.0), leaves::figures_hand(21.0, SINGER_INK), 2.6);
	let wb = written.bounds();
	panels.append(ut::rect(wb.min.x - 16.0, top + 10.0, wb.max.x + 16.0, top + RISE - 3.0));
	words.add(written);
}

// ---- the braziers and their smoke ----

let braziers = new_path();
let embers = new_path();
let braziers_lit = new_path();
let smoke = new_path();
for (x, k) in [196.0, 1004.0] {
	let c = vec2(x, LAND - 44.0);
	braziers.append(shapes::closed(shapes::arc_points(c, 56.0, 0.0, PI(), 18).map(|q| vec2(q.x, c.y + (q.y - c.y) * 0.5))));
	for d in [-30.0, 0.0, 30.0] { braziers.append(new_tube([c + vec2(d * 0.8, 20), vec2(x + d * 1.2, LAND)], [7.0, 5.0])); }
	braziers_lit.append(shapes::sliver([c + vec2(-54, 2), c + vec2(54, 2)], 3.0));
	embers.append(new_curve([c + vec2(-46, 0), c + vec2(-24, -12), c + vec2(0, -16), c + vec2(26, -12), c + vec2(46, 0)], #{ closed: true }));
	let lean = if k == 0 { 70.0 } else { -70.0 };
	for j in 0..6 {
		let sd = k * 10 + j;
		let len = 300.0 + 160.0 * chance::of(54, sd, 1);
		let ph = 6.0 * chance::of(54, sd, 2);
		let x0 = x - 30.0 + 12.0 * j;
		let pts = (0..=40).map(|i| { let t = i / 40.0; vec2(x0 + (18.0 + 30.0 * t) * (t * 7.0 + ph).sin() * t + lean * t * t, c.y - 10.0 - len * t) });
		let ws = (0..=40).map(|i| { let t = i / 40.0; 1.4 + (3.6 + 6.0 * chance::of(54, sd, 3)) * (PI() * (t ** 0.6)).sin() * (0.6 + 0.4 * (t * 11.0 + ph).sin()) });
		smoke.append(new_tube(pts, ws));
	}
}

// ---- the singer ----

let hood_pts = shapes::loop_curve([vec2(636, 392), vec2(690, 430), vec2(714, 510), vec2(706, 592), vec2(560, 596), vec2(546, 510), vec2(578, 428)], 6);
let hood = shapes::shape(hood_pts);
let face = shapes::shape(shapes::ellipse_points(vec2(628, 516), 40.0, 56.0, 32));
let face_lip = shapes::sliver(shapes::ellipse_points(vec2(628, 514), 47.0, 64.0, 32).extract(14, 19), 2.4);
let robe_pts = shapes::loop_curve([vec2(560, 560), vec2(704, 560), vec2(770, 640), vec2(800, 780), vec2(840, 920), vec2(910, 1030), vec2(936, 1080), vec2(760, 1090), vec2(600, 1082), vec2(440, 1092), vec2(318, 1082), vec2(352, 1026), vec2(420, 910), vec2(460, 780), vec2(490, 640)], 6);
let robe = shapes::shape(robe_pts);
let robe_creases = new_path().append([[700.0, 640.0, 760.0, 1070.0], [520.0, 660.0, 420.0, 1060.0], [790.0, 860.0, 880.0, 1070.0], [450.0, 880.0, 380.0, 1068.0]].map(|q, k| {
	new_curve([vec2(q[0], q[1]), vec2((q[0] + q[2]) / 2.0 + 12.0, (q[1] + q[3]) / 2.0), vec2(q[2], q[3])])
}));

// The cello, leaning to her left: its own frame, up its neck and across.
let TILT = 0.16;
let CU = vec2(-TILT.sin(), -TILT.cos());
let CV = vec2(-CU.y, CU.x);
let CC = vec2(590, 852);
let cel = |x, y| CC + CV * x + CU * y;
let half = [[56.0, 186.0], [94.0, 162.0], [102.0, 124.0], [88.0, 78.0], [72.0, 44.0], [80.0, 8.0], [108.0, -36.0], [124.0, -86.0], [118.0, -134.0], [86.0, -166.0], [36.0, -180.0]];
let outline = [cel.call(0.0, 192.0)];
for q in half { outline.push(cel.call(q[0], q[1])); }
outline.push(cel.call(0.0, -184.0));
for k in 0..half.len() { let q = half[half.len() - 1 - k]; outline.push(cel.call(-q[0], q[1])); }
let cello_pts = shapes::loop_curve(outline, 4);
let cello = shapes::shape(cello_pts);
let purfling = new_polyline(shapes::offset(cello_pts, 8.0), #{ closed: true });
let neck = shapes::closed([cel.call(-15.0, 190.0), cel.call(15.0, 190.0), cel.call(12.0, 476.0), cel.call(-12.0, 476.0)]);
let board = shapes::closed([cel.call(-12.0, 470.0), cel.call(12.0, 470.0), cel.call(22.0, 24.0), cel.call(-22.0, 24.0)]);
let pegbox = shapes::closed([cel.call(-14.0, 470.0), cel.call(14.0, 470.0), cel.call(17.0, 522.0), cel.call(-17.0, 522.0)]);
let pegs = new_path().append((0..4).map(|k| {
	let yy = 482.0 + 11.0 * k;
	let sd = if k % 2 == 0 { -1.0 } else { 1.0 };
	new_tube([cel.call(sd * 12.0, yy), cel.call(sd * 34.0, yy + 3.0)], [6.0, 9.0])
}));
let sk_half = [[30.0, 598.0], [41.0, 574.0], [38.0, 552.0], [28.0, 540.0], [22.0, 524.0], [12.0, 513.0]];
let sk = [cel.call(0.0, 608.0)];
for q in sk_half { sk.push(cel.call(q[0], q[1])); }
sk.push(cel.call(0.0, 510.0));
for k in 0..sk_half.len() { let q = sk_half[sk_half.len() - 1 - k]; sk.push(cel.call(-q[0], q[1])); }
let skull = new_curve(sk, #{ closed: true });
let sockets = new_path().append([-1.0, 1.0].map(|sd| new_curve([cel.call(sd * 5.0, 566.0), cel.call(sd * 14.0, 575.0), cel.call(sd * 24.0, 567.0), cel.call(sd * 21.0, 554.0), cel.call(sd * 9.0, 554.0)], #{ closed: true })));
sockets.append(shapes::closed([cel.call(-5.0, 548.0), cel.call(5.0, 548.0), cel.call(0.0, 535.0)]));
let teeth = new_path().append(new_polyline([cel.call(-15.0, 524.0), cel.call(15.0, 524.0)]));
for k in 0..7 { let x = -13.5 + 4.5 * k; teeth.append(new_polyline([cel.call(x, 529.0), cel.call(x, 516.0)])); }
let strings = new_path();
let string_lights = new_path();
for k in 0..4 {
	let d = -1.5 + k;
	strings.append(new_polyline([cel.call(d * 15.0, -46.0), cel.call(d * 6.0, 470.0)]));
	string_lights.append(shapes::sliver([cel.call(d * 13.0, 30.0), cel.call(d * 6.0, 466.0)], 1.6));
}
let bridge = shapes::closed([cel.call(-34.0, -40.0), cel.call(34.0, -40.0), cel.call(28.0, -54.0), cel.call(-28.0, -54.0)]);
let tailpiece = shapes::closed([cel.call(-26.0, -68.0), cel.call(26.0, -68.0), cel.call(12.0, -152.0), cel.call(-12.0, -152.0)]);
let fholes = new_path();
for sd in [-1.0, 1.0] {
	fholes.append(shapes::sliver(shapes::curve([cel.call(sd * 46.0, 34.0), cel.call(sd * 58.0, 16.0), cel.call(sd * 56.0, -14.0), cel.call(sd * 64.0, -40.0)], 6), 5.0));
	for yy in [34.0, -40.0] { fholes.append(new_circle(cel.call(sd * (if yy > 0.0 { 46.0 } else { 64.0 }), yy), 4.6)); }
}
let endpin = new_tube([cel.call(0.0, -184.0), cel.call(0.0, -232.0)], [7.0, 3.0]);
let cello_all = new_path().append(cello).append(neck).append(pegbox).append(pegs).append(skull).append(endpin);
// the bow, across the strings by the bridge
let P0 = vec2(352, 890);
let P1 = vec2(884, 846);
let bow = new_tube([P0, P1], [5.0, 4.0]);
let bow_hair = new_polyline([P0 + vec2(8, 9), P1 + vec2(-24, 8)]);

// Her six arms: two raised, open-handed; one on the neck, one on the
// body; one at the bow, one steadying the cello.
let sleeves = new_path();
let drapes = new_path();
let hands = new_path();
let hand_lines = new_path();
let sleeve_rims = new_path();
let arms = [
	#{ path: [vec2(560, 624), vec2(430, 566), vec2(318, 474)], w: [58.0, 52.0, 62.0], wy: vec2(-0.45, -1.0), s: 1.4, spread: 0.6, curl: 0.06, th: 1.0 },
	#{ path: [vec2(700, 624), vec2(822, 552), vec2(930, 458)], w: [58.0, 52.0, 62.0], wy: vec2(0.42, -1.0), s: 1.4, spread: 0.6, curl: -0.06, th: -1.0 },
	#{ path: [vec2(566, 668), vec2(448, 694), vec2(470, 604)], w: [50.0, 46.0, 52.0], wy: vec2(0.9, -0.42), s: 1.2, spread: 0.2, curl: 0.34, th: -1.0 },
	#{ path: [vec2(694, 676), vec2(790, 708), vec2(716, 700)], w: [50.0, 46.0, 52.0], wy: vec2(-0.78, 0.5), s: 1.2, spread: 0.3, curl: 0.18, th: 1.0 },
	#{ path: [vec2(760, 800), vec2(880, 790), vec2(878, 832)], w: [48.0, 44.0, 50.0], wy: vec2(-0.5, 0.7), s: 1.15, spread: 0.2, curl: 0.4, th: 1.0 },
	#{ path: [vec2(476, 830), vec2(392, 884), vec2(430, 934)], w: [48.0, 44.0, 50.0], wy: vec2(0.88, 0.26), s: 1.15, spread: 0.3, curl: 0.12, th: -1.0 },
];
for (a, k) in arms {
	let pts = shapes::curve(a.path, 6);
	sleeves.append(new_tube(pts, (0..=(pts.len() - 1)).map(|j| { let t = j / (pts.len() - 1.0); a.w[0] * (1.0 - t) + a.w[2] * t - 6.0 * (PI() * t).sin() })));
	sleeve_rims.append(ut::rim(shapes::offset(pts, (if a.th > 0.0 { -1.0 } else { 1.0 }) * (a.w[1] / 2.0 - 3.0)), 2, pts.len() - 4, 2.4));
	let wrist = a.path[2];
	let h = ut::hand(wrist + a.wy.normalized() * 6.0, a.wy.normalized(), a.s, a.spread, a.curl, a.th, 60 + k);
	hands.append(h.shape);
	hand_lines.append(h.lines);
}
// the raised arms' sleeves hanging down from them like wings
for sd in [-1.0, 1.0] {
	let wx = 600.0 + sd * 316.0;
	drapes.append(new_curve([vec2(600 + sd * 50, 640), vec2(600 + sd * 170, 556), vec2(wx - sd * 6.0, 486), vec2(wx + sd * 18.0, 530), vec2(wx - sd * 6.0, 660), vec2(600 + sd * 250, 790), vec2(600 + sd * 150, 820)], #{ closed: true }));
}

// ---- the ink ----

let singer = new_path().append(robe).append(hood).append(sleeves).append(drapes).append(hands).append(cello_all).append(bow);
let fire = new_path().append(braziers).append(embers).append(smoke);
let below = new_path().append(landing).append(treads).append(risers);

let back = new_canvas();
// the wall, lit from the door
let wall_lines = ut::hatched(ut::picture(), mortar.copy().append(frame).append(door).append(singer).append(fire).append(below).append(OUT), 2.1, 0.05, #{ roughness: 0.5 });
back.add(wall_lines, pen(ut::glow([[0.0, SINGER_SEA], [0.28, SINGER_TEAL], [0.6, SINGER_INDIGO], [1.0, SINGER_INK]], GLOW, 900.0), 1.5));
let wall_dark = ut::hatched(ut::picture(), frame.copy().append(door).append(singer).append(fire).append(below).append(OUT), 3.4, -0.9, #{ roughness: 0.8 });
back.add(wall_dark, pen(ut::glow([[0.0, "rgba(10, 15, 23, 0.0)"], [0.4, "rgba(10, 15, 23, 0.0)"], [1.0, SINGER_INK]], GLOW, 760.0), 1.6));
// the door's stone, and the light in it
back.add(engraving::mass(frame, joints.copy().append(door_lip).append(singer).append(fire).append(OUT), SINGER_INDIGO, 1.6));
back.add(engraving::shade(frame, 2.4, #{ angle: [0.8], roughness: 0.6, lit: vec2(0, 0) }).erase_inside(singer.copy().append(fire).append(OUT), NZ), inks::fine(SINGER_INK, 1.0));
back.add(ut::glow_rings(door, singer.copy().append(fire), GLOW, 40.0, 640.0, 3.0, [0.7, 1.1, 1.6, 2.2], #{ seed: 15, colour: ut::glow([[0.0, SINGER_SEA], [0.34, SINGER_TEAL], [0.7, SINGER_INDIGO], [1.0, SINGER_INK]], GLOW, 560.0) }));

// the steps, and her song on them
let steps = new_canvas();
steps.add(engraving::mass(landing, singer.copy().append(fire).append(shapes::sliver([vec2(B.px0 - 10, STEP0 - 4), vec2(B.px1 + 10, STEP0 - 4)], 2.4)).append(OUT), SINGER_INDIGO, 1.6));
steps.add(engraving::mass(treads, singer.copy().append(OUT), SINGER_INK, 1.2));
steps.add(ut::hatched(risers, singer.copy().append(panels).append(OUT), 3.4, 1.2, #{ roughness: 0.7 }), inks::fine(SINGER_TEAL, 0.75));
steps.add(panels, inks::fine(SINGER_TEAL, 0.8));
steps.add(words);

// the braziers, the embers, the smoke
let flames = new_canvas();
flames.add(engraving::mass(braziers, braziers_lit.copy().append(OUT), SINGER_INK, 1.2));
flames.add(engraving::mass(embers, OUT.copy(), SINGER_BLOOD, 1.2));

// her robe, hood and sleeves, backlit, behind her hands, the cello and
// the bow
let figure = new_canvas().keep_bare(hands.copy().append(cello_all).append(bow), NZ);
let backlit = ut::rim(hood_pts, 36, 6, 2.4).append(ut::rim(hood_pts, 0, 24, 2.4)).append(ut::rim(robe_pts, 8, 30, 2.4)).append(ut::rim(robe_pts, 62, 26, 2.4));
figure.add(engraving::mass(drapes, robe.copy().append(OUT), SINGER_INDIGO, 1.4));
figure.add(drapes.copy().erase_inside(robe, NZ), inks::detail(SINGER_INK, 1.0));
figure.add(engraving::mass(robe.copy().append(hood), face.copy().append(face_lip).append(backlit), SINGER_INDIGO, 1.3));
figure.add(engraving::shade(robe.copy().append(hood), 2.0, #{ angle: [0.7], roughness: 0.5, lit: vec2(0, -40) }).erase_inside(face_lip.copy().append(backlit), NZ), inks::fine(SINGER_INK, 1.1));
figure.add(robe_creases, inks::fine(SINGER_INK, 1.4));
figure.add(engraving::mass(face, new_path(), SINGER_INK, 0.9));
figure.add(engraving::mass(sleeves, sleeve_rims, SINGER_INDIGO, 1.3));
figure.add(engraving::shade(sleeves, 2.0, #{ angle: [0.4], roughness: 0.5, lit: vec2(0, -30) }).erase_inside(sleeve_rims, NZ), inks::fine(SINGER_INK, 1.0));
figure.add(sleeves.copy(), inks::detail(SINGER_INK, 1.0));

// the cello, the skull, the bow, her hands
// The cello, behind the bow and her hands.
let cello_body = new_canvas().keep_bare(hands.copy().append(bow), NZ);
cello_body.add(engraving::shade(cello.copy().append(neck).append(pegbox), 2.2, #{ angle: [0.5], roughness: 0.5, lit: CV * 40.0 + CU * 60.0 }).erase_inside(board.copy().append(tailpiece).append(fholes), NZ), inks::fine(SINGER_TEAL, 0.9));
cello_body.add(purfling.erase_inside(board.copy().append(tailpiece), NZ), inks::fine(SINGER_INK, 0.9));
cello_body.add(engraving::mass(board.copy().append(tailpiece), string_lights, SINGER_INK, 1.0));
cello_body.add(engraving::mass(fholes, new_path(), SINGER_INK, 0.9));
cello_body.add(strings.erase_inside(board, NZ), inks::fine(SINGER_INK, 0.8));
cello_body.add(bridge, inks::detail(SINGER_INK, 1.0));
cello_body.add(cello.copy().append(neck).append(pegbox), inks::detail(SINGER_INK, 1.1));
cello_body.add(engraving::mass(pegs.copy().append(endpin), new_path(), SINGER_INK, 1.0));
let cello_ink = new_canvas().add(cello_body);
// The skull on it, the bow, and her hands over them.
cello_ink.add(skull, inks::detail(SINGER_INK, 1.1), #{ covers: true, fill_rule: "nonzero" });
cello_ink.add(engraving::shade(skull, 2.0, #{ angle: [0.6], roughness: 0.4, lit: CV * 10.0 + CU * 12.0 }), inks::fine(SINGER_TEAL, 0.7));
cello_ink.add(engraving::mass(sockets, new_path(), SINGER_INK, 0.9));
cello_ink.add(teeth, inks::fine(SINGER_INK, 0.9));
cello_ink.add(engraving::mass(bow, new_path(), SINGER_INK, 1.0));
cello_ink.add(bow_hair.erase_inside(cello, NZ), inks::fine(SINGER_TEAL, 0.9));
cello_ink.add(hands, inks::detail(SINGER_INK, 1.0), #{ covers: true, fill_rule: "nonzero" });
cello_ink.add(engraving::shade(hands, 2.0, #{ angle: [0.6], roughness: 0.4, lit: vec2(0, -10) }), inks::fine(SINGER_TEAL, 0.7));
cello_ink.add(hand_lines, inks::fine(SINGER_INK, 0.8));

leaf.figures.add(back).add(flames).add(steps).add(figure).add(cello_ink);
journal_entry.add(ut::page(leaf));

// ==== drowned ====

// II, the Drowned: her face, eyes shut, going down through the water with
// the moon's light coming after her, her hair spread up toward it, her red
// scarf at her throat. Six threads come down to her from the surface and
// over her face, and on each, below her, its knots: her name, a thread to
// a letter, a knot for A (the gate's key, by the angel's hint).

seed(2201);

const DROWNED_INK = ut::ink();
const DROWNED_TEAL = ut::teal();
const DROWNED_SEA = ut::sea();
const DROWNED_BLOOD = ut::blood();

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
	let pts = (0..=18).map(|j| {
		let t = j / 18.0;
		let dir = (out + vec2(0, -0.35) * t).normalized();
		let wave = (t * 5.2 + phase).sin() * 0.2 * reach * t;
		root + dir * (reach * t) + vec2(-dir.y, dir.x) * wave
	});
	let w0 = 92.0 + 40.0 * chance::of(22, k, 3);
	hair.append(new_tube(pts, (0..=18).map(|j| w0 * (1.0 - j / 18.0) ** 1.6 + 2.5)));
	if k % 3 == 0 { shine.append(shapes::sliver(pts.extract(3, 9), 1.6)); }
	// A finer strand or two off it, wandering further.
	let fine_pts = (0..=14).map(|j| {
		let t = j / 14.0;
		let dir = (out + vec2(0, -0.2) * t).normalized();
		root + dir * (reach * (0.4 + 0.85 * t)) + vec2(-dir.y, dir.x) * ((t * 7.0 + phase + 1.0).sin() * 0.12 * reach)
	});
	hair.append(new_tube(fine_pts, (0..=14).map(|j| 9.0 * (1.0 - j / 14.0) + 1.5)));
}
// The locks that fall past her cheeks and drift out, framing her face.
for side in [-1.0, 1.0] {
	for k in 0..4 {
		let root = fp.call(side * (0.37 + k * 0.025), -0.22 + k * 0.07);
		let pts = (0..=12).map(|j| {
			let t = j / 12.0;
			root + vec2(side * ((50.0 + k * 30.0) * t + 34.0 * (t * 4.0 + k).sin() * t), H * (0.5 + k * 0.1) * t - 60.0 * t * t)
		});
		hair.append(new_tube(pts, (0..=12).map(|j| 30.0 * (1.0 - j / 12.0) + 3.0)));
		shine.append(shapes::sliver(pts.extract(2, 7), 1.6));
	}
}

// ---- her face ----

let face_pts = [[0.0, -0.47], [0.2, -0.45], [0.33, -0.36], [0.39, -0.2], [0.41, -0.03], [0.38, 0.12], [0.3, 0.3], [0.17, 0.43], [0.0, 0.49],
	[-0.17, 0.43], [-0.3, 0.3], [-0.38, 0.12], [-0.41, -0.03], [-0.39, -0.2], [-0.33, -0.36], [-0.2, -0.45]];
let face = new_curve(face_pts.map(|q| fp.call(q[0], q[1])), #{ closed: true });
// Her neck, going down into the scarf.
let neck = new_curve([fp.call(-0.17, 0.38), fp.call(0.17, 0.38), fp.call(0.19, 0.62), fp.call(0.0, 0.66), fp.call(-0.2, 0.62)], #{ closed: true });

let features = new_canvas();
// Shut eyes, lashes down.
for side in [-1.0, 1.0] {
	// The shut lid: a low curve, the lashes hanging off it.
	let lid = shapes::curve([fp.call(side * 0.075, -0.045), fp.call(side * 0.13, -0.022), fp.call(side * 0.2, -0.02), fp.call(side * 0.255, -0.05)], 6);
	features.add(new_polyline(lid), inks::contour(DROWNED_INK, 1.6));
	let lashes = new_path().append((0..9).map(|j| {
		let t = 0.15 + 0.75 * j / 8.0;
		let q = fp.call(side * (0.075 + 0.18 * t), -0.045 + 0.025 * (t * PI()).sin() + 0.0);
		new_line(q, q + (vec2(side * (0.012 + 0.02 * t), 0.03) * H).rotated(TURN))
	}));
	features.add(lashes, inks::fine(DROWNED_INK, 1.0));
	let brow = shapes::curve([fp.call(side * 0.07, -0.12), fp.call(side * 0.18, -0.155), fp.call(side * 0.29, -0.11)], 8);
	features.add(new_polyline(brow), inks::contour(DROWNED_INK, 1.3));
	// The lid's crease, faint.
	features.add(new_curve([fp.call(side * 0.09, -0.07), fp.call(side * 0.17, -0.095), fp.call(side * 0.25, -0.065)]), inks::fine(DROWNED_INK, 0.7));
}
// Her nose: its bridge in shadow, the wings of it, the tip.
features.add(new_curve([fp.call(0.045, -0.04), fp.call(0.055, 0.06), fp.call(0.06, 0.15)]), inks::fine(DROWNED_INK, 0.9));
features.add(new_curve([fp.call(-0.07, 0.165), fp.call(-0.045, 0.185), fp.call(-0.015, 0.18)]), inks::detail(DROWNED_INK, 1.1));
features.add(new_curve([fp.call(0.07, 0.165), fp.call(0.045, 0.185), fp.call(0.015, 0.18)]), inks::detail(DROWNED_INK, 1.1));
// Her mouth, a little open, the last of her breath going up from it.
let lips = new_curve([fp.call(-0.12, 0.282), fp.call(-0.05, 0.255), fp.call(0.0, 0.266), fp.call(0.05, 0.255), fp.call(0.12, 0.282),
	fp.call(0.06, 0.322), fp.call(0.0, 0.332), fp.call(-0.06, 0.322)], #{ closed: true });
let parting = shapes::sliver([fp.call(-0.1, 0.284), fp.call(0.0, 0.29), fp.call(0.1, 0.284)], 4.0);
features.add(engraving::mass(lips, parting, DROWNED_BLOOD, 1.1));
features.add(lips, inks::detail(DROWNED_INK, 1.0));
// Shadow down the far side of her face, under her jaw, in her sockets.
let shadow = new_canvas();
shadow.add(engraving::shade(face, 2.6, #{ angle: [TURN + 0.9], roughness: 0.5, lit: vec2(-34, -40) }).erase_inside(lips), inks::fine(DROWNED_TEAL, 0.7));
for side in [-1.0, 1.0] {
	let socket = shapes::closed(shapes::ellipse_points(fp.call(side * 0.165, -0.06), H * 0.12, H * 0.055, 20).map(|q| fp.call(side * 0.165, -0.06) + (q - fp.call(side * 0.165, -0.06)).rotated(TURN)));
	shadow.add(socket.hatch(3.2, #{ angle: [TURN + 0.5], roughness: 0.6 }), inks::fine(DROWNED_TEAL, 0.5));
}

// ---- her scarf ----

// Wound once tight round her throat under her jaw, knotted at the side,
// its two ends trailing away down through the water.
let wrap = new_curve([fp.call(-0.27, 0.42), fp.call(-0.1, 0.5), fp.call(0.12, 0.49), fp.call(0.3, 0.44), fp.call(0.33, 0.55), fp.call(0.12, 0.62), fp.call(-0.1, 0.63), fp.call(-0.28, 0.55)], #{ closed: true });
let knot = new_curve([fp.call(0.26, 0.42), fp.call(0.4, 0.43), fp.call(0.44, 0.55), fp.call(0.34, 0.62), fp.call(0.25, 0.56)], #{ closed: true });
let ends = new_path();
let folds = new_path();
for e in 0..2 {
	let pts = (0..=10).map(|j| {
		let t = j / 10.0;
		let sway = (t * 4.2 + e * 2.0).sin() * 0.08;
		fp.call(0.38 + (0.36 + 0.2 * e) * t + sway, 0.55 + (0.62 - 0.12 * e) * t)
	});
	let widths = (0..=10).map(|j| (40.0 - 8.0 * e) * (0.7 + 0.45 * (j * 1.1 + e).sin().abs()) * (1.0 - j / 14.0));
	ends.append(new_tube(pts, widths));
	folds.append(shapes::sliver(shapes::offset(pts.extract(1, 9), 6.0), 2.4));
	folds.append(shapes::sliver(shapes::offset(pts.extract(2, 8), -5.0), 1.6));
}
for k in 0..4 { folds.append(shapes::sliver(shapes::curve([fp.call(-0.22 + k * 0.12, 0.47 + k * 0.004), fp.call(-0.16 + k * 0.12, 0.56), fp.call(-0.12 + k * 0.12, 0.6)], 5), 2.2)); }
let scarf = new_path().append(wrap).append(knot).append(ends);

// ---- the threads, and their knots ----

let names = story::quipu();
let CORD = B.py0 + 46.0;
let threads = new_path();
let knots = new_path();
let sinkers = new_path();
let xs = [318.0, 430.0, 540.0, 660.0, 772.0, 884.0];
for (n, k) in names {
	let x0 = xs[k];
	let pts = (0..=40).map(|j| {
		let t = j / 40.0;
		let y = CORD + t * (B.py1 - 76.0 - CORD);
		vec2(x0 + 14.0 * (t * 5.0 + k * 1.3).sin() + 22.0 * t * (k - 2.5) / 2.5, y)
	});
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
let cord = new_polyline((0..=30).map(|j| vec2(xs[0] - 40.0 + (xs[5] - xs[0] + 80.0) * j / 30.0, CORD + 6.0 * (j * 0.7).sin())));

// ---- the water, lit from above ----

let water = ut::picture();
let surface = new_path().append((0..16).map(|k| {
	let x = B.px0 + 30.0 + k * 64.0 + 20.0 * chance::of(23, k, 1);
	shapes::sliver([vec2(x, B.py0 + 18 + 8 * chance::of(23, k, 2)), vec2(x + 26, B.py0 + 14), vec2(x + 54, B.py0 + 20)], 3.0)
}));
// Shafts of the moon's light coming down through it.
let shafts = new_path().append((0..7).map(|k| {
	let top = vec2(380.0 + k * 74.0, B.py0);
	let foot = vec2(240.0 + k * 120.0 + 30.0 * chance::of(24, k, 1), B.py1 - 200.0);
	shapes::sliver([top, top + (foot - top) * 0.5, foot], 10.0 + 8.0 * chance::of(24, k, 2))
}));
// Her last breath, rising off her lips.
let bubbles = new_path().append((0..14).map(|k| {
	let t = k / 13.0;
	let p = fp.call(0.02, 0.27) + vec2(30.0 * (k * 1.9).sin() + 60.0 * t, -t * 560.0 - 40.0);
	new_circle(p, 3.0 + 9.0 * chance::of(25, k, 1) * (1.0 - t * 0.5))
}));

let figure = new_path().append(hair).append(face).append(neck).append(scarf);
let bare = new_path().append(surface).append(shafts).append(figure).append(bubbles).append(knots).append(sinkers).append(ut::outside());
let depth = ut::glow([[0.0, DROWNED_SEA], [0.35, DROWNED_TEAL], [0.7, ut::indigo()], [1.0, DROWNED_INK]], vec2(600, B.py0 - 120), 1500.0);
let dark = new_canvas();
dark.add(ut::hatched(water, bare, 3.0, 0.04), new_style(new_brush_style(depth, "Ink Pen", 2.2, #{ min_pressure: 0.6, max_pressure: 0.9, pressure_profile: "constant", color_jitter: 0.04 }), inks::hand(1, 0.0, 0.0)));
dark.add(ut::hatched(water, bare.copy().append(new_circle(vec2(600, B.py0), 520)), 3.4, 0.62), new_style(new_brush_style(depth, "Ink Pen", 1.6, #{ min_pressure: 0.55, max_pressure: 0.85, pressure_profile: "constant" }), inks::hand(1, 0.0, 0.0)));
// The shafts' and the surface's edges, faint.
dark.add(shafts.copy().erase_inside(figure), inks::fine(DROWNED_SEA, 0.5));

let hair_ink = new_canvas();
hair_ink.add(engraving::mass(hair, new_path().append(shine).append(face).append(neck).append(scarf).append(ut::outside()), DROWNED_INK, 1.2));
let skin = new_canvas();
skin.add(face, inks::contour(DROWNED_INK, 1.1));
skin.add(neck.copy().erase_inside(scarf), inks::detail(DROWNED_INK, 1.0));
let cloth = new_canvas();
cloth.add(engraving::mass(scarf, folds.append(ut::outside()), DROWNED_BLOOD, 1.2));
cloth.add(engraving::shade(ends, 2.4, #{ angle: [0.9], roughness: 0.5, lit: vec2(-10, -12) }), inks::fine(DROWNED_INK, 0.8));
cloth.add(wrap, inks::contour(DROWNED_INK, 1.0));
cloth.add(knot, inks::contour(DROWNED_INK, 1.0));
cloth.add(ends, inks::contour(DROWNED_INK, 1.0));
let lines = new_canvas();
lines.add(threads.erase_inside(ut::outside(), #{ fill_rule: "nonzero" }), inks::detail(DROWNED_SEA, 1.3));
lines.add(threads.copy().erase_outside(figure), inks::detail(DROWNED_TEAL, 1.3));
lines.add(cord, inks::contour(DROWNED_SEA, 1.6));
lines.add(knots, inks::contour(DROWNED_SEA, 1.5));
lines.add(sinkers, inks::contour(DROWNED_SEA, 1.3));
lines.add(bubbles, inks::fine(DROWNED_SEA, 0.9));

leaf.figures.add(dark).add(hair_ink).add(skin).add(shadow).add(features).add(cloth).add(lines);
journal_entry.add(ut::page(leaf));

// ==== king ====

// III, the King of Faces: five old faces in a fan on one body, grieving,
// their white hair rising off them like fire and their beards falling on
// his breastplate; pale armour under a red cloak; his crown hanging over
// them, cut from crystal. About him a ring of flames, broken where he
// stands: Morse (morse_code), read from the crown sunwise, a short flame a
// dot and a long one a dash, a bare gap between letters and a spark
// between words. It says the horn has seven faces (the Herald's scytale).

seed(3301);

const KING_INK = ut::ink();
const KING_INDIGO = ut::indigo();
const KING_TEAL = ut::teal();
const KING_SEA = ut::sea();
const KING_BLOOD = ut::blood();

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
	new_tube(pts, widths)
}

// A face `fs` high about `fc`, turned `ft`: old and gaunt, its eyes sunk
// dark, its brows raised in grief and its mouth fallen at the corners.
// Gives #{ outline, parts }, the parts [path, style] pairs to draw.
fn king_face(fc, fs, ft) {
	let fp = |x, y| fc + (vec2(x, y) * fs).rotated(ft);
	let ink = ut::ink();
	let outline = new_curve([[0.0, -0.55], [0.25, -0.5], [0.33, -0.3], [0.34, -0.06], [0.3, 0.16], [0.23, 0.35], [0.12, 0.5], [0.0, 0.56],
		[-0.12, 0.5], [-0.23, 0.35], [-0.3, 0.16], [-0.34, -0.06], [-0.33, -0.3], [-0.25, -0.5]].map(|q| fp.call(q[0], q[1])), #{ closed: true });
	let parts = [];
	parts.push([engraving::shade(outline, 2.6, #{ angle: [ft + 1.0], roughness: 0.5, lit: (vec2(-0.17, -0.1) * fs).rotated(ft) }), inks::fine(ut::teal(), 0.7)]);
	for sd in [-1.0, 1.0] {
		let socket = new_curve([fp.call(sd * 0.03, -0.12), fp.call(sd * 0.14, -0.2), fp.call(sd * 0.27, -0.13), fp.call(sd * 0.25, -0.03), fp.call(sd * 0.14, 0.0), fp.call(sd * 0.05, -0.05)], #{ closed: true });
		parts.push([socket.hatch(1.8, #{ angle: [ft + 0.9], roughness: 0.4 }), inks::fine(ut::teal(), 0.8)]);
		let eye = new_curve([fp.call(sd * 0.06, -0.09), fp.call(sd * 0.15, -0.128), fp.call(sd * 0.24, -0.085), fp.call(sd * 0.15, -0.058)], #{ closed: true });
		parts.push([massed(eye, 1.1), rough(ink, 1.1)]);
		parts.push([eye, inks::detail(ink, fs * 0.006)]);
		parts.push([new_curve([fp.call(sd * 0.04, -0.255), fp.call(sd * 0.13, -0.24), fp.call(sd * 0.28, -0.16)]), inks::contour(ink, fs * 0.009)]);
		parts.push([new_curve([fp.call(sd * 0.07, -0.02), fp.call(sd * 0.15, 0.025), fp.call(sd * 0.25, -0.01)]), inks::fine(ink, 0.7)]);
		parts.push([new_curve([fp.call(sd * 0.08, 0.12), fp.call(sd * 0.14, 0.24), fp.call(sd * 0.16, 0.34)]), inks::fine(ink, 0.8)]);
		parts.push([new_curve([fp.call(sd * 0.29, 0.02), fp.call(sd * 0.24, 0.14), fp.call(sd * 0.22, 0.27)]), inks::fine(ink, 0.7)]);
	}
	parts.push([new_curve([fp.call(0.015, -0.1), fp.call(0.035, 0.04), fp.call(0.05, 0.15)]), inks::fine(ink, 0.9)]);
	parts.push([new_curve([fp.call(-0.06, 0.16), fp.call(-0.02, 0.19), fp.call(0.03, 0.19), fp.call(0.07, 0.16)]), inks::detail(ink, fs * 0.007)]);
	parts.push([new_curve([fp.call(-0.13, 0.345), fp.call(-0.06, 0.295), fp.call(0.0, 0.3), fp.call(0.06, 0.295), fp.call(0.13, 0.345)]), inks::contour(ink, fs * 0.009)]);
	parts.push([new_curve([fp.call(-0.06, 0.37), fp.call(0.0, 0.385), fp.call(0.06, 0.37)]), inks::fine(ink, 0.7)]);
	for k in 0..3 { parts.push([new_curve([fp.call(-0.17, -0.31 - k * 0.05), fp.call(0.0, -0.335 - k * 0.05), fp.call(0.17, -0.31 - k * 0.05)]), inks::fine(ink, 0.6)]); }
	parts.push([outline, inks::contour(ink, fs * 0.008)]);
	#{ outline: outline, parts: parts }
}

// A face's white hair, rising off it like fire, and its beard, falling:
// broad tufts and the thin wisps round them, locks to leave bare, and the
// fine strands down them. #{ locks, strands }.
fn king_hair(fc, fs, ft, sd) {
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
			let pts = (0..=10).map(|j| { let t = j / 10.0; rt + wy * (reach * t) + vec2(-wy.y, wy.x) * (reach * 0.1 * (t * 5.0 + k * 1.7).sin() * t + fl * reach * t * t * t) });
			let w = fs * kind[4] * (0.75 + 0.5 * chance::of(r, k, 3));
			locks.append(lock(pts, w));
			if kind[4] > 0.1 {
				for d in [-0.3, 0.0, 0.3] { strands.append(new_curve(shapes::offset(pts, w * d).extract(0, 8))); }
			} else {
				strands.append(new_curve(pts.extract(2, 6)));
			}
		}
	}
	#{ locks: locks, strands: strands }
}

// A flame from `base` out along `way`, `len` long and `w` across at its
// fullest, near its root; swaying, its tip drawn `lift` (a vec, a share of
// its length) the further out. A closed path.
fn king_flame(base, way, len, w, sway, sd, lift) {
	let across = vec2(-way.y, way.x);
	let mid = [];
	let widths = [];
	for j in 0..=10 {
		let t = j / 10.0;
		mid.push(base + way * (len * t) + across * (sway * len * ((t * 2.6 + sd * 0.7).sin() * t)) + lift * (len * t * t));
		let swell = if t < 0.25 { 0.62 + 0.38 * (t / 0.25) } else { ((1.0 - t) / 0.75) ** 1.15 };
		widths.push(w * swell + 0.6);
	}
	new_tube(mid, widths)
}

// The points down a flame's core, as flame lays it out, to 0.8 of it.
fn flame_core(base, way, len, sway, sd, lift) {
	let across = vec2(-way.y, way.x);
	let pts = (0..=8).map(|j| {
		let t = j / 10.0;
		base + way * (len * t) + across * (sway * len * ((t * 2.6 + sd * 0.7).sin() * t)) + lift * (len * t * t)
	});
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
	let fa = king_face(f.at, f.size, f.tilt);
	let hr = king_hair(f.at, f.size, f.tilt, 40 + i);
	built.push(#{ outline: fa.outline, parts: fa.parts, locks: hr.locks, strands: hr.strands });
}
let head_bare = new_path();
for b in built { head_bare.append(b.outline).append(b.locks); }

let heads = new_canvas();
let nf = built.len();
for i in 0..nf {
	let front = new_path();
	for j in (i + 1)..nf { front.append(built[j].outline).append(built[j].locks); }
	// Each head behind those after it.
	let one = new_canvas();
	if !front.is_empty { one.keep_bare(front, NZ); }
	one.add(built[i].strands.copy().erase_inside(built[i].outline, NZ), inks::fine(KING_TEAL, 0.6));
	for part in built[i].parts { one.add(part[0], part[1]); }
	heads.add(one);
}

// ---- his armour and his cloak ----

let plate = new_curve([vec2(512, 752), vec2(600, 742), vec2(690, 752), vec2(700, 820), vec2(680, 900), vec2(660, 966), vec2(640, 998), vec2(600, 1004), vec2(560, 998), vec2(540, 966), vec2(520, 900), vec2(500, 820)], #{ closed: true });
let armour = [plate];
// His right pauldron, three lames.
for k in 0..3 {
	let y = 760.0 + k * 26.0;
	armour.push(new_curve([vec2(470 + k * 4, y - 4), vec2(512 + k * 2, y - 14), vec2(552, y - 8), vec2(556, y + 14), vec2(514 + k * 2, y + 14), vec2(472 + k * 5, y + 22)], #{ closed: true }));
}
for k in 0..3 {
	let y = 1000.0 + k * 38.0;
	let w = 58.0 + k * 9.0;
	armour.push(new_curve([vec2(600 - w - 4, y - 2), vec2(600, y + 8), vec2(600 + w + 4, y - 2), vec2(600 + w + 8, y + 40), vec2(600, y + 50), vec2(600 - w - 8, y + 40)], #{ closed: true }));
}
let knees = [];
for sd in [-1.0, 1.0] {
	let x = 600 + sd * 34;
	armour.push(new_curve([vec2(x - 27, 1112), vec2(x + 27, 1112), vec2(x + 25, 1250), vec2(x + 21, 1446), vec2(x - 21, 1446), vec2(x - 25, 1250)], #{ closed: true }));
	knees.push(new_ellipse(vec2(x, 1256), 30, 24));
}
let metal = new_path().append(armour.map(|a| a));
for kn in knees { metal.append(kn); }

// The cloak hangs from his left shoulder and sweeps out wide; behind his
// right, a fall of it in shadow.
let cloak_front = new_curve([vec2(606, 728), vec2(690, 736), vec2(770, 786), vec2(822, 896), vec2(862, 1060), vec2(904, 1250), vec2(938, 1446),
	vec2(712, 1446), vec2(702, 1300), vec2(690, 1150), vec2(692, 1000), vec2(706, 880), vec2(672, 790)], #{ closed: true });
let cloak_back = new_curve([vec2(560, 736), vec2(500, 772), vec2(474, 900), vec2(462, 1100), vec2(450, 1446), vec2(540, 1446), vec2(538, 1250), vec2(520, 1050), vec2(510, 900), vec2(520, 800)], #{ closed: true });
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
	creases_front.append(new_curve([fold_at.call(t, 800.0), fold_at.call(t, 1000.0), fold_at.call(t, 1220.0), fold_at.call(t, 1440.0)]));
}
let folds_back = new_path();
folds_back.append(shapes::sliver(shapes::curve([vec2(516, 820), vec2(504, 990), vec2(494, 1160)], 6), 3.0));
let creases_back = new_curve([vec2(500, 800), vec2(488, 1100), vec2(476, 1440)]);
let body_bare = metal.copy().append(cloak_front).append(cloak_back);

// All of him behind the heads: the back of his cloak, his armour over
// it, the cloak's front over that.
let body = new_canvas().keep_bare(head_bare.copy().append(OUT), NZ);
body.add(engraving::mass(cloak_back, folds_back, KING_BLOOD, 1.2));
body.add(engraving::shade(cloak_back, 1.8, #{ angle: [1.3], roughness: 0.5, lit: vec2(-10, -20) }), inks::fine(KING_INK, 0.9));
body.add(creases_back, inks::detail(KING_INK, 1.1));
body.add(cloak_back.copy(), inks::contour(KING_INK, 1.2));
// The armour, pale: its edges, shaded, its ridge, the tree on its breast,
// its rivets.
body.add(metal, inks::contour(KING_INK, 1.3), #{ covers: true, fill_rule: "nonzero" });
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
let tone = new_path().append(armour.map(|a| a.hatch(3.4, #{ angle: [1.35], roughness: 0.6 })));
for kn in knees { tone.append(kn.hatch(3.0, #{ angle: [1.35], roughness: 0.6 })); }
body.add(tone.erase_inside(gleam, NZ), inks::fine(KING_INDIGO, 0.75));
let shine = new_path().append(armour.map(|a| engraving::shade(a, 1.7, #{ angle: [0.75], roughness: 0.5, lit: vec2(-30, -16) })));
for kn in knees { shine.append(engraving::shade(kn, 1.6, #{ angle: [0.75], roughness: 0.5, lit: vec2(-14, -9) })); }
body.add(shine.erase_inside(gleam, NZ), inks::fine(KING_INK, 0.8));
let tree = new_path().append(new_curve([vec2(600, 790), vec2(601, 890), vec2(600, 985)]))
	.append(new_curve([vec2(512, 762), vec2(560, 790), vec2(600, 796), vec2(640, 790), vec2(690, 762)]));
for k in 0..4 {
	let y = 830.0 + k * 38.0;
	for sd in [-1.0, 1.0] {
		tree.append(new_curve([vec2(600, y + 14), vec2(600 + sd * 18, y), vec2(600 + sd * 34, y + 4), vec2(600 + sd * 34, y + 16), vec2(600 + sd * 24, y + 18)]));
	}
}
body.add(tree, inks::detail(KING_INK, 1.5));
let rivets = new_path();
for k in 0..3 { for sd in [-1.0, 1.0] { rivets.append(new_circle(vec2(600 + sd * (54 + k * 9), 1010 + k * 38), 2.6)); } }
body.add(rivets, inks::detail(KING_INK, 0.9));
// The cloak over him, from his shoulder.
body.add(cloak_front.copy(), inks::contour(KING_INK, 1.2), #{ covers: true, fill_rule: "nonzero" });
body.add(engraving::mass(cloak_front, folds_front, KING_BLOOD, 1.2));
body.add(engraving::shade(cloak_front, 2.2, #{ angle: [1.2], roughness: 0.5, lit: vec2(-30, -20) }), inks::fine(KING_INK, 0.9));
body.add(creases_front.erase_inside(folds_front, NZ), inks::detail(KING_INK, 1.1));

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
let gems = new_path().append((0..5).map(|k| shapes::closed([vec2(cx - 44 + k * 22, cy + 12), vec2(cx - 39 + k * 22, cy + 18), vec2(cx - 44 + k * 22, cy + 24), vec2(cx - 49 + k * 22, cy + 18)])));
let rays = new_path().append((0..9).map(|k| {
	let a = -PI() + 0.42 + (PI() - 0.84) * k / 8.0;
	shapes::sliver([vec2(cx, cy + 6) + shapes::polar(a) * 80.0, vec2(cx, cy + 6) + shapes::polar(a) * 90.0, vec2(cx, cy + 6) + shapes::polar(a) * (100.0 + 8.0 * (k % 2))], 2.4)
}));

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
		flames.append(king_flame(base, way, 32.0, 15.0, 0.08, k, shapes::polar(a + PI() / 2.0) * 0.2));
	} else {
		let lift = shapes::polar(a + PI() / 2.0) * 0.42 + vec2(0, -0.14);
		flames.append(king_flame(base, way, 108.0, 18.0, 0.14, k, lift));
		cores.append(new_polyline(flame_core(base, way, 108.0, 0.14, k, lift)));
	}
	k += 1;
}
// The band the flames rise off: wound one way outside and the other
// inside, so it leaves only itself bare.
let band = new_path().append(shapes::shape(shapes::arc_points(RING, RR + 3.0, 0.0, 2.0 * PI(), 240))).append(shapes::shape(shapes::arc_points(RING, RR - 4.0, 2.0 * PI(), 0.0, 240)));
let ring_lines = new_path().append(new_circle(RING, RR - 4.0)).append(new_circle(RING, RR + 3.0)).erase_inside(body_bare.copy().append(head_bare).append(flames), NZ);

// ---- the dark ----

let bare = new_path().append(head_bare).append(body_bare).append(flames).append(sparks).append(band)
	.append(crown).append(rays).append(OUT);
let GLOW = vec2(600, 530);
let night = ut::glow_rings(ut::picture(), bare, GLOW, 40.0, 1100.0, 3.1, [1.8, 2.2, 2.5, 2.8], #{ seed: 9, colour: ut::glow([[0.0, KING_TEAL], [0.3, KING_INDIGO], [0.75, KING_INK], [1.0, KING_INK]], GLOW, 860.0) });

let fire = new_canvas();
fire.add(ring_lines, inks::fine(KING_SEA, 0.9));
fire.add(flames, inks::detail(KING_INK, 1.0));
fire.add(cores, inks::fine(KING_SEA, 0.8));
fire.add(sparks, inks::detail(KING_INK, 1.0));

let crown_ink = new_canvas();
crown_ink.add(crown.hatch(3.4, #{ angle: [0.5], roughness: 0.5 }), inks::fine(KING_TEAL, 0.6));
crown_ink.add(facets, inks::fine(KING_SEA, 0.9));
crown_ink.add(gems, inks::detail(KING_BLOOD, 1.0));
crown_ink.add(crown, inks::contour(KING_INK, 1.4));
crown_ink.add(rays, inks::fine(KING_SEA, 0.8));

leaf.figures.add(night).add(body).add(heads).add(fire).add(crown_ink);
journal_entry.add(ut::page(leaf));

// ==== pyre ====

// IV, the Pyre: a stack of logs burning on the shore, its smoke a black
// cloud, and in the cloud a pale woman swimming up out of it, her red
// scarf trailing; under a black moon. Twelve women dance round the fire
// with a torch in each hand, and their arms say it in semaphore, letter by
// letter, a wider space between the words: judge her song (Justice reads
// the Singer's song).

seed(4401);

const PYRE_INK = ut::ink();
const PYRE_INDIGO = ut::indigo();
const PYRE_TEAL = ut::teal();
const PYRE_SEA = ut::sea();
const PYRE_BLOOD = ut::blood();

let leaf = ut::leaf("pyre", 44);
ut::card(leaf, "IV", "THE PYRE");
let B = ut::card_box();
let OUT = ut::outside();
let NZ = #{ fill_rule: "nonzero" };


// ---- the smoke ----

let SMOKE = vec2(600, 500);
let smoke = new_path().append(new_ellipse(SMOKE, 300, 240));
for j in 0..26 {
	let a = 2.0 * PI() * (j + 0.3 * chance::either_way(44, j, 1)) / 26.0;
	let r = 62.0 + 40.0 * chance::of(44, j, 2);
	smoke.append(new_circle(SMOKE + vec2(a.cos() * 312.0, a.sin() * 250.0), r));
}
// its column, down to the fire
smoke.append(new_tube([vec2(600, 960), vec2(594, 880), vec2(606, 790), vec2(600, 700)], [80.0, 150.0, 230.0, 330.0]));
// The wash round it, the grey of smoke thinning.
let wash = new_path().append(new_ellipse(SMOKE, 370, 300));
for j in 0..24 {
	let a = 2.0 * PI() * (j + 0.5) / 24.0;
	wash.append(new_circle(SMOKE + vec2(a.cos() * 372.0, a.sin() * 302.0), 52.0 + 30.0 * chance::of(45, j, 2)));
}
wash.append(new_tube([vec2(600, 1010), vec2(588, 900), vec2(612, 790), vec2(600, 700)], [150.0, 230.0, 300.0, 400.0]));
let curls = new_path();

// ---- the woman in it ----

// She swims up out of the smoke head first, her arms stretched out past
// her head and her hands together, her gown torn into tails behind her;
// her hair streams back along her, and her scarf. Laid out along her: s
// back from her hands, p across her, toward her back.
let D = vec2(-0.55, -0.835).normalized();
let P = vec2(-D.y, D.x);
let H0 = vec2(430, 210);
let ax = |sv, pv| H0 - D * sv + P * pv;
let HEADC = ax.call(112.0, 0.0);
let fp = |x, y| HEADC + P * (x * 24.0) - D * (y * 30.0);
let head = shapes::shape(shapes::ellipse_points(vec2(0, 0), 1.0, 1.0, 40).map(|q| fp.call(q.x, q.y)));
let neck = new_tube([ax.call(134.0, 0.0), ax.call(150.0, 0.0), ax.call(166.0, 0.0)], [16.0, 17.0, 22.0]);
let torso = new_tube([ax.call(160.0, 0.0), ax.call(205.0, -4.0), ax.call(270.0, 0.0), ax.call(322.0, 0.0)], [44.0, 50.0, 32.0, 52.0]);
let arms = new_path().append([1.0, -1.0].map(|sd| {
	new_tube([ax.call(168.0, sd * 16.0), ax.call(100.0, sd * 34.0), ax.call(40.0, sd * 20.0), ax.call(12.0, sd * 7.0), ax.call(0.0, sd * 4.0)], [13.0, 11.0, 9.0, 8.0, 6.0])
}));
let gown = new_tube([ax.call(300.0, 0.0), ax.call(360.0, 10.0), ax.call(420.0, 32.0), ax.call(470.0, 58.0)], [52.0, 70.0, 80.0, 84.0]);
let tails = new_path().append((0..4).map(|k| {
	let o = (k - 1.5) * 20.0;
	let pts = (0..=6).map(|j| { let u = j / 6.0; ax.call(455.0 + (110.0 + 50.0 * chance::of(55, k, 1)) * u, 58.0 + o + (50.0 + 26.0 * k) * u * u + 14.0 * (u * 5.0 + k * 1.7).sin() * u) });
	new_tube(pts, [30.0, 26.0, 20.0, 14.0, 9.0, 5.0, 1.5])
}));
let woman = new_path().append(head).append(neck).append(torso).append(arms).append(gown).append(tails);
let folds = new_path().append((0..5).map(|k| {
	let o = -30.0 + 15.0 * k;
	new_curve([ax.call(320.0, o * 0.45), ax.call(390.0, o * 0.8 + 12.0), ax.call(460.0, o + 50.0), ax.call(520.0 + 10.0 * k, o * 1.2 + 76.0 + 6.0 * k)])
}));
let hair = new_path();
let hair_lines = new_path();
for k in 0..16 {
	let t = k / 15.0;
	let ang = -0.4 + 2.2 * t;
	let rt = HEADC + P * (20.0 * ang.cos()) + D * (26.0 * ang.sin()) * 0.6;
	let wy = (-D * 0.92 + P * (0.42 - 0.2 * t)).normalized();
	let len = 160.0 + 110.0 * chance::of(47, k, 1);
	let pts = (0..=10).map(|j| { let u = j / 10.0; rt + wy * (len * u) + vec2(-wy.y, wy.x) * (len * 0.07 * (u * 6.0 + k * 0.9).sin() * u) });
	hair.append(shapes::sliver(pts, 7.0 + 6.0 * chance::of(47, k, 2)));
	hair_lines.append(new_curve(pts.extract(1, 8)));
}
let scarf = new_tube((0..=10).map(|j| { let u = j / 10.0; ax.call(150.0 + 320.0 * u, -22.0 - 44.0 * u + 22.0 * (u * 6.5).sin() * u) }), [15.0, 15.0, 14.0, 14.0, 13.0, 12.0, 11.0, 10.0, 8.0, 6.0, 3.0]);
let scarf_wrap = new_tube([ax.call(146.0, 14.0), ax.call(150.0, 0.0), ax.call(152.0, -16.0)], [12.0, 15.0, 13.0]);
let figure = woman.copy().append(hair).append(scarf).append(scarf_wrap);

// ---- the pyre ----

let HORIZON = 1150.0;
let APEX = vec2(600, 940);
let logs = (0..9).map(|k| {
	let foot = vec2(484.0 + k * 29.0, HORIZON + 6.0 * (k * 1.9).sin().abs());
	let top = APEX + vec2((k - 4.0) * 3.0, 0);
	let tip = top + (top - foot).normalized() * (34.0 + 14.0 * chance::of(52, k, 1));
	#{ shape: new_tube([foot, (foot + top) / 2.0, top, tip], [18.0, 16.0, 14.0, 12.0]), foot: foot, tip: tip }
});
let log_shapes = new_path().append(logs.map(|l| l.shape));
let bark = new_path().append(logs.map(|l| {
	let way = (l.tip - l.foot).normalized();
	let across = vec2(-way.y, way.x);
	shapes::sliver([l.foot + across * 3.0 + way * 20.0, (l.foot + l.tip) / 2.0 + across * 3.5, l.tip - way * 30.0 + across * 2.5], 2.2)
}));
// The fire: up the sides of the stack, roaring off its top, and licking
// out in front of it at its foot.
let flames = new_path();
for sd in [-1.0, 1.0] {
	for k in 0..7 {
		let t = (k + 0.5) / 7.0;
		let at = vec2(600.0 + sd * 120.0 * (1.0 - t), HORIZON - 210.0 * t) + vec2(sd * 8.0, 0);
		flames.append(ut::tongue(at, vec2(sd * (0.35 - 0.25 * t), -1.0).normalized(), 70.0 + 70.0 * chance::of(48, k + (if sd > 0.0 { 10 } else { 0 }), 1), 30.0, 0.24, k, vec2(0, 0)));
	}
}
for k in 0..8 {
	let x = 556.0 + k * 12.5;
	flames.append(ut::tongue(vec2(x, APEX.y + 6.0), vec2(0.2 * (k - 3.5) / 3.5, -1.0).normalized(), 110.0 + 90.0 * chance::of(49, k, 1), 32.0, 0.24, k, vec2(0, 0)));
}
let front_flames = new_path().append((0..9).map(|k| {
	let x = 486.0 + k * 28.5;
	ut::tongue(vec2(x, HORIZON + 2.0), vec2(0.1 * chance::either_way(53, k, 1), -1.0).normalized(), 34.0 + 40.0 * chance::of(53, k, 2), 18.0, 0.2, k, vec2(0, 0))
}));

// ---- the dancers ----

// Each a letter: her arms point to two of the eight ways, as a signaller
// holds the flags (seen from in front: o'clock), a torch in each hand.
let SEMAPHORE = #{
	A: [6.0, 7.5], B: [6.0, 9.0], C: [6.0, 10.5], D: [6.0, 12.0], E: [6.0, 1.5], F: [6.0, 3.0], G: [6.0, 4.5],
	H: [7.5, 9.0], I: [7.5, 10.5], K: [7.5, 12.0], L: [7.5, 1.5], M: [7.5, 3.0], N: [7.5, 4.5],
	O: [9.0, 10.5], P: [9.0, 12.0], Q: [9.0, 1.5], R: [9.0, 3.0], S: [9.0, 4.5],
	T: [10.5, 12.0], U: [10.5, 1.5], Y: [10.5, 3.0], J: [12.0, 3.0], V: [12.0, 4.5], W: [1.5, 3.0], X: [1.5, 4.5], Z: [3.0, 4.5],
};
let SC = 1.08;
let ARM = 36.0 * SC;
let TORCH = 13.0 * SC;
let GROUND = 1318.0;
let REACH = ARM + TORCH;
// How far out to each side her arms reach, as a share of REACH.
fn sideways(hours) {
	let left = 0.0;
	let right = 0.0;
	for h in hours {
		let x = (h * PI() / 6.0 - PI() / 2.0).cos();
		if x > 0.01 { right = max(right, x); }
		if x < -0.01 { left = max(left, -x); }
	}
	[left, right]
}
// Lay them out: each far enough from the next that their torches don't
// cross, a wider space between the words.
let words = story::pyre_text().split(" ");
let dancers = [];
let x = 0.0;
let prev_right = -1.0;
for (w, wi) in words {
	for ch in w.chars() {
		let hours = SEMAPHORE[ch.to_string()];
		let reach = sideways(hours);
		if prev_right >= 0.0 {
			x += max(50.0 * SC, REACH * (prev_right + reach[0]) + 15.0);
		}
		dancers.push(#{ x: x, hours: hours, word: wi });
		prev_right = reach[1];
	}
	x += 34.0 * SC;
}
x -= 34.0 * SC;
let span = x + REACH * (prev_right + sideways(dancers[0].hours)[0]);
let x0 = 600.0 - span / 2.0 + REACH * sideways(dancers[0].hours)[0];

let silhouettes = new_path();
let torches = new_path();
let torch_cores = new_path();
for (d, i) in dancers {
	let cx = x0 + d.x;
	let H = 128.0 * SC;
	let lean = 5.0 * chance::either_way(50, i, 1);
	let head = vec2(cx + lean, GROUND - H + 10.0 * SC);
	let shoulder = vec2(cx + lean * 0.8, GROUND - H + 28.0 * SC);
	let waist = vec2(cx + lean * 0.4, GROUND - H + 60.0 * SC);
	let hips = vec2(cx + lean * 0.2, GROUND - H + 70.0 * SC);
	silhouettes.append(new_ellipse(head, 8.5 * SC, 10.0 * SC));
	silhouettes.append(new_tube([head + vec2(0, 6), shoulder], [6.0 * SC, 7.0 * SC]));
	silhouettes.append(new_tube([shoulder, (shoulder + waist) / 2.0, waist], [17.0 * SC, 14.0 * SC, 11.0 * SC]));
	// Her skirt, swirled by the dance.
	let swirl = 10.0 * chance::either_way(50, i, 2);
	let hem = GROUND - 30.0 * SC;
	silhouettes.append(shapes::closed([waist + vec2(-6, 0), waist + vec2(6, 0), vec2(cx + 22.0 * SC + swirl, hem), vec2(cx + 10.0 + swirl * 0.5, hem + 5.0), vec2(cx - 4.0 + swirl * 0.5, hem - 3.0), vec2(cx - 22.0 * SC + swirl, hem + 4.0)]));
	// Her legs below it, a step of the dance.
	let pose = i % 3;
	let feet = if pose == 0 { [vec2(cx - 13, GROUND), vec2(cx + 12, GROUND)] } else if pose == 1 { [vec2(cx - 6, GROUND), vec2(cx + 20, GROUND - 22)] } else { [vec2(cx - 18, GROUND - 14), vec2(cx + 7, GROUND)] };
	for f in feet {
		let knee = (hips + f) / 2.0 + vec2(if f.x > cx { 5.0 } else { -5.0 }, 0);
		silhouettes.append(new_tube([hips + vec2(if f.x > cx { 4.0 } else { -4.0 }, 0), knee, f], [9.0 * SC, 6.5 * SC, 4.5 * SC]));
	}
	// Her hair down her back, flung a little.
	for k in 0..3 {
		let fling = vec2((if lean > 0.0 { -1.0 } else { 1.0 }) * (4.0 + 5.0 * k), 0);
		silhouettes.append(shapes::sliver([head + vec2(-3.0 + 3.0 * k, -2), head + vec2(0, 18.0 * SC) + fling * 0.6, head + vec2(0, 34.0 * SC) + fling], 4.0 * SC));
	}
	// Her arms and torches.
	for h in d.hours {
		let a = h * PI() / 6.0 - PI() / 2.0;
		let way = shapes::polar(a);
		// An arm straight up or down hangs beside her, not over her.
		let beside = if way.x.abs() < 0.01 { if way.y > 0.0 { 11.0 } else { -7.0 } } else { way.x * 5.0 };
		let root = shoulder + vec2(beside, 0);
		let hand = root + way * ARM;
		silhouettes.append(new_tube([root, (root + hand) / 2.0, hand], [5.5 * SC, 4.5 * SC, 4.0 * SC]));
		let flame = ut::tongue(hand - way * 2.0, way, TORCH + 4.0, 11.0 * SC, 0.12, i * 2, vec2(0, 0));
		torches.append(flame);
		torch_cores.append(ut::tongue(hand + way * 1.0, way, TORCH * 0.6, 5.0 * SC, 0.1, i * 2 + 1, vec2(0, 0)));
	}
}

// ---- the sky, the moon, the shore ----

let MOON = vec2(1024, 226);
let moon = new_circle(MOON, 38);
let moon_rim = shapes::sliver(shapes::arc_points(MOON, 38.0, PI() * 0.55, PI() * 1.15, 8), 3.0);
let earth_pts = [vec2(B.px0 - 10, GROUND + 4)];
for j in 0..=40 {
	let xx = B.px0 + (B.px1 - B.px0) * j / 40.0;
	earth_pts.push(vec2(xx, GROUND + 2.0 + 5.0 * chance::of(51, j, 1)));
}
earth_pts.push(vec2(B.px1 + 10, GROUND + 4));
earth_pts.push(vec2(B.px1 + 10, B.py1 + 10));
earth_pts.push(vec2(B.px0 - 10, B.py1 + 10));
let earth = shapes::closed(earth_pts);

// ---- the ink ----

let fire_all = flames.copy().append(front_flames);
let things = new_path().append(smoke).append(moon).append(figure).append(log_shapes).append(fire_all)
	.append(silhouettes).append(torches).append(earth).append(OUT);
let GLOW = vec2(600, 1000);
let night = ut::glow_rings(ut::picture(), things, GLOW, 60.0, 1200.0, 3.2, [0.55, 0.75, 1.0, 1.4, 1.9], #{ seed: 4, colour: ut::glow([[0.0, PYRE_SEA], [0.35, PYRE_TEAL], [0.7, PYRE_INDIGO], [1.0, PYRE_INK]], GLOW, 1100.0) });

let air = new_canvas();
let thin = smoke.copy().append(figure).append(moon).append(log_shapes).append(fire_all).append(OUT);
air.add(wash.hatch(2.6, #{ angle: [0.9], roughness: 0.8, fill_rule: "nonzero" }).erase_inside(thin, NZ), inks::fine(PYRE_TEAL, 0.7));
air.add(wash.hatch(3.6, #{ angle: [-0.5], roughness: 0.8, fill_rule: "nonzero" }).erase_inside(thin, NZ), inks::fine(PYRE_INDIGO, 0.6));
air.add(engraving::mass(smoke, figure.copy().append(curls).append(flames).append(OUT), PYRE_INK, 1.3));
air.add(engraving::mass(moon, moon_rim.copy(), PYRE_INK, 1.1));
air.add(moon, inks::detail(PYRE_INK, 1.0));

// Her, behind her hair and her scarf.
let body = new_canvas().keep_bare(hair.copy().append(scarf).append(scarf_wrap), NZ);
body.add(engraving::shade(woman, 2.2, #{ angle: [0.9], roughness: 0.5, lit: vec2(-16, -14) }), inks::fine(PYRE_TEAL, 0.7));
body.add(folds, inks::fine(PYRE_TEAL, 0.8));
body.add(woman.copy(), inks::detail(PYRE_INK, 1.0));
let her = new_canvas().add(body);
her.add(hair_lines, inks::fine(PYRE_SEA, 0.6));
her.add(engraving::mass(scarf.copy().append(scarf_wrap), new_path(), PYRE_BLOOD, 1.1));
// Her face, her eyes shut.
let face = new_path()
	.append(new_curve([fp.call(-0.55, -0.08), fp.call(-0.33, 0.02), fp.call(-0.12, -0.06)]))
	.append(new_curve([fp.call(0.12, -0.06), fp.call(0.33, 0.02), fp.call(0.55, -0.08)]))
	.append(new_curve([fp.call(0.02, 0.02), fp.call(0.07, 0.24), fp.call(0.0, 0.34)]))
	.append(new_curve([fp.call(-0.2, 0.56), fp.call(0.0, 0.6), fp.call(0.2, 0.56)]));
her.add(face, inks::fine(PYRE_INK, 1.0));
let brows = new_path()
	.append(new_curve([fp.call(-0.6, -0.3), fp.call(-0.34, -0.36), fp.call(-0.1, -0.28)]))
	.append(new_curve([fp.call(0.1, -0.28), fp.call(0.34, -0.36), fp.call(0.6, -0.3)]));
her.add(brows, inks::fine(PYRE_INK, 0.8));

// The flames behind the logs, the logs, and the flames before them.
let behind_logs = new_canvas().keep_bare(log_shapes, NZ);
behind_logs.add(flames.hatch(3.0, #{ angle: [1.2], roughness: 0.6 }), inks::fine(PYRE_BLOOD, 0.7));
behind_logs.add(flames.copy(), inks::detail(PYRE_INK, 0.9));
let fire = new_canvas().add(behind_logs);
fire.add(engraving::mass(log_shapes, bark.copy().append(front_flames), PYRE_INK, 1.2));
fire.add(front_flames.hatch(3.0, #{ angle: [1.2], roughness: 0.6 }), inks::fine(PYRE_BLOOD, 0.7));
fire.add(front_flames, inks::detail(PYRE_INK, 0.9));

let dance = new_canvas();
dance.add(engraving::mass(silhouettes, torches.copy(), PYRE_INK, 1.1));
dance.add(engraving::mass(earth, OUT.copy(), PYRE_INK, 1.3));
dance.add(torches, inks::detail(PYRE_INK, 0.9));
dance.add(engraving::mass(torch_cores, new_path(), PYRE_BLOOD, 0.9));

leaf.figures.add(night).add(air).add(her).add(fire).add(dance);
journal_entry.add(ut::page(leaf));

// ==== watcher ====

// V, the Watcher: a storm come in off the sea in the shape of a man, his
// head haloed, his eyes two lamps, reaching down a clawed hand of cloud
// for the lighthouse at the end of the coast road; the telegraph poles
// run out along the road to it. In the clear sky over the sea some of the
// stars are joined, as the old maps join them, and they spell in three
// rows: word then letter (how Justice's blade is to be read).

seed(5501);

const WATCHER_INK = ut::ink();
const WATCHER_INDIGO = ut::indigo();
const WATCHER_TEAL = ut::teal();
const WATCHER_SEA = ut::sea();
const WATCHER_BLOOD = ut::blood();

let leaf = ut::leaf("watcher", 55);
ut::card(leaf, "V", "THE WATCHER");
let B = ut::card_box();
let OUT = ut::outside();
let NZ = #{ fill_rule: "nonzero" };


// Hatching `gap` apart at `angle` across `region`, `holes` left bare, in
// an Ink Pen `width` wide coloured by `colour` (a gradient, say): a canvas.
fn streaked(region, holes, gap, angle, width, colour) {
	let lines = region.hatch(gap, #{ angle: [angle], roughness: gap * 0.35, fill_rule: "nonzero" });
	if !holes.is_empty { lines.erase_inside(holes, #{ fill_rule: "nonzero" }); }
	new_canvas().add(lines, new_style(new_brush_style(colour, "Ink Pen", width, #{ min_pressure: 0.55, max_pressure: 0.9, pressure_profile: "constant", color_jitter: 0.04 }), inks::hand(1, 0.0, 0.0)))
}

// ---- the stars that spell ----

// Each letter's strokes on a box 0.7 wide and 1 high.
let LETTERS = #{
	W: [[[0.0, 0.0], [0.17, 1.0], [0.35, 0.38], [0.53, 1.0], [0.7, 0.0]]],
	O: [[[0.35, 0.0], [0.68, 0.28], [0.62, 0.82], [0.3, 1.0], [0.02, 0.7], [0.08, 0.2], [0.35, 0.0]]],
	R: [[[0.0, 1.0], [0.0, 0.0], [0.52, 0.08], [0.6, 0.38], [0.04, 0.5], [0.64, 1.0]]],
	D: [[[0.0, 0.0], [0.0, 1.0], [0.46, 0.9], [0.68, 0.5], [0.46, 0.1], [0.0, 0.0]]],
	T: [[[0.0, 0.0], [0.35, 0.02], [0.7, 0.0]], [[0.35, 0.02], [0.35, 1.0]]],
	H: [[[0.0, 0.0], [0.0, 0.5], [0.0, 1.0]], [[0.7, 0.0], [0.7, 0.5], [0.7, 1.0]], [[0.0, 0.5], [0.7, 0.5]]],
	E: [[[0.64, 0.0], [0.0, 0.0], [0.0, 0.5], [0.0, 1.0], [0.64, 1.0]], [[0.0, 0.5], [0.48, 0.5]]],
	N: [[[0.0, 1.0], [0.0, 0.0], [0.7, 1.0], [0.7, 0.0]]],
	L: [[[0.0, 0.0], [0.0, 1.0], [0.6, 1.0]]],
};
let SIZE = 76.0;
let PITCH = 76.0;
let star_lines = new_path();
let star_points = new_path();
let spelled = new_path();
for (row, ri) in story::watcher_text().split(" ") {
	for (ch, ci) in row.chars() {
		let o = vec2(140.0 + ci * PITCH + 8.0 * chance::either_way(56, ri * 10 + ci, 1), 196.0 + ri * 118.0 + 8.0 * chance::either_way(56, ri * 10 + ci, 2));
		let turn = 0.09 * chance::either_way(56, ri * 10 + ci, 3);
		let seen = [];
		for stroke in LETTERS[ch.to_string()] {
			let pts = stroke.map(|q, qi| {
				let j = vec2(4.0 * chance::either_way(57, ri * 100 + ci * 10 + qi, 1), 4.0 * chance::either_way(57, ri * 100 + ci * 10 + qi, 2));
				o + (vec2(q[0], q[1]) * SIZE).rotated(turn) + j + vec2(q[0] * 3.0, q[1] * 2.0)
			});
			for k in 0..pts.len() - 1 {
				let a = pts[k];
				let b = pts[k + 1];
				let way = (b - a).normalized();
				let d = (b - a).length();
				if d > 26.0 { star_lines.append(new_polyline([a + way * 12.0, b - way * 12.0])); }
			}
			for p in pts {
				let dup = false;
				for s in seen { if (s - p).length() < 4.0 { dup = true; } }
				if dup { continue; }
				seen.push(p);
				let big = chance::of(58, star_points.subpaths().len(), 1);
				if big > 0.55 { star_points.append(new_star(p, 14.0, 3.6, 4)); } else { star_points.append(new_circle(p, 5.6 + 2.0 * big)); }
			}
		}
		spelled.append(new_rectangle(o + vec2(SIZE * 0.35, SIZE * 0.5), SIZE * 0.7 + 30.0, SIZE + 30.0));
	}
}

// ---- the watcher ----

let HALO = vec2(800, 540);
let body_line = new_curve([vec2(560, 1230), vec2(585, 960), vec2(612, 790), vec2(660, 694), vec2(722, 664), vec2(714, 590), vec2(730, 484), vec2(800, 434),
	vec2(870, 470), vec2(892, 560), vec2(880, 648), vec2(930, 672), vec2(1030, 700), vec2(1150, 760), vec2(1170, 1230)], #{ closed: true });
let arm = new_tube([vec2(650, 740), vec2(560, 790), vec2(470, 860), vec2(390, 950), vec2(338, 1010), vec2(304, 1046)], [150.0, 130.0, 108.0, 90.0, 76.0, 66.0]);
// Its billows: rounds along its edges.
let billows = new_path();
let lit = new_path();
let edge = new_path().append(body_line);
for e in [body_line, arm] {
	for (at, k) in e.points_along(56) {
		let r = 22.0 + 30.0 * chance::of(59, k + (if e.is_empty { 0 } else { 0 }), 1);
		let c = at.position;
		billows.append(new_circle(c, r));
		// the moon catches the upper and left side of each
		let a0 = PI() * (0.95 + 0.25 * chance::either_way(59, k, 2));
		lit.append(shapes::sliver(shapes::arc_points(c, r * 0.84, a0, a0 + 1.4, 8), 2.0 + 1.4 * chance::of(59, k, 3)));
	}
}
// Inside, the folds of the storm, scratched out finer.
for k in 0..70 {
	let c = vec2(560.0 + 560.0 * chance::of(60, k, 1), 460.0 + 760.0 * chance::of(60, k, 2));
	let r = 16.0 + 30.0 * chance::of(60, k, 3);
	let a0 = PI() * (0.9 + 0.4 * chance::either_way(60, k, 4));
	lit.append(shapes::sliver(shapes::arc_points(c, r, a0, a0 + 1.1 + 0.6 * chance::of(60, k, 5), 8), 1.2 + 0.9 * chance::of(60, k, 6)));
}
// Its claws: four, hooked down over the light.
let PALM = vec2(300, 1050);
let claws = new_path();
for k in 0..4 {
	let spread = -0.75 + 0.5 * k;
	let way = shapes::polar(PI() * 0.62 + spread);
	let root = PALM + way * 26.0;
	let len = 112.0 + 26.0 * (1.0 - (spread.abs() / 0.75));
	let hook = vec2(-way.y, way.x) * (if spread < 0.0 { -1.0 } else { 1.0 });
	let pts = (0..=6).map(|j| { let u = j / 6.0; root + way * (len * u) + hook * (len * 0.34 * u * u * u) });
	claws.append(new_tube(pts, [26.0, 22.0, 17.0, 12.0, 8.0, 4.0, 1.0]));
	lit.append(shapes::sliver(shapes::offset(pts, 6.0 * (if spread < 0.0 { 1.0 } else { -1.0 })).extract(0, 5), 2.2));
}
let watcher = new_path().append(body_line).append(arm).append(billows).append(claws);
// His eyes, two lamps.
let eyes = new_path();
let eye_rings = new_path();
for (e, k) in [vec2(768, 554), vec2(838, 550)] {
	let tilt = if k == 0 { 0.18 } else { -0.18 };
	eyes.append(shapes::shape(shapes::ellipse_points(vec2(0, 0), 15.0, 8.0, 24).map(|q| e + q.rotated(tilt))));
	eye_rings.append(shapes::sliver(shapes::arc_points(e, 24.0, PI() * 1.1, PI() * 1.9, 8), 1.8));
}

// ---- the coast ----

let HORIZON = 1196.0;
let coast_pts = [vec2(B.px1 + 20, 1236), vec2(900, 1250), vec2(700, 1268), vec2(520, 1286), vec2(380, 1298), vec2(292, 1304), vec2(240, 1318), vec2(180, 1328), vec2(B.px0 - 20, 1336)];
let land = shapes::closed(coast_pts + [vec2(B.px0 - 20, B.py1 + 20), vec2(B.px1 + 20, B.py1 + 20)]);
let sea = shapes::closed([vec2(B.px0 - 20, HORIZON), vec2(B.px1 + 20, HORIZON)] + shapes::reversed(coast_pts).map(|p| p) + []);
let road_mid = shapes::curve([vec2(1060, 1450), vec2(860, 1372), vec2(620, 1334), vec2(420, 1316), vec2(262, 1312)], 8);
let road_w = (0..road_mid.len()).map(|j| {
	let t = j / (road_mid.len() - 1.0);
	72.0 * (1.0 - t) + 8.0 * t
});
let road = new_tube(road_mid, road_w);
// The telegraph poles along it, and their wires.
let poles = new_path();
let bars = new_path();
let tops = [];
for k in 0..7 {
	let t = 0.06 + k * 0.135;
	let j = (t * (road_mid.len() - 1)).floor().to_int();
	let foot = road_mid[j] + vec2(0, -road_w[j] * 0.5 - 6.0);
	let tall = 176.0 * (1.0 - t) + 30.0 * t;
	let top = foot + vec2(0, -tall);
	poles.append(new_tube([foot, top], [max(2.0, tall * 0.028), max(1.4, tall * 0.018)]));
	let bw = tall * 0.2;
	bars.append(new_line(top + vec2(-bw, tall * 0.06), top + vec2(bw, tall * 0.06)));
	if tall > 120.0 { bars.append(new_line(top + vec2(-bw * 0.8, tall * 0.13), top + vec2(bw * 0.8, tall * 0.13))); }
	tops.push(#{ top: top, tall: tall, bw: bw });
}
let wires = new_path();
for k in 0..tops.len() - 1 {
	let a = tops[k];
	let b = tops[k + 1];
	for s in [-0.8, 0.0, 0.8] {
		let p0 = a.top + vec2(a.bw * s, a.tall * 0.06);
		let p1 = b.top + vec2(b.bw * s, b.tall * 0.06);
		let sag = 10.0 + 0.08 * (p1 - p0).length();
		wires.append(new_polyline((0..=12).map(|q| { let u = q / 12.0; p0 + (p1 - p0) * u + vec2(0, sag * 4.0 * u * (1.0 - u)) })));
	}
}

// ---- the lighthouse ----

let LH = vec2(214, 1312);
let tower = shapes::closed([LH + vec2(-20, 0), LH + vec2(-13, -150), LH + vec2(13, -150), LH + vec2(20, 0)]);
let gallery = new_rectangle(LH + vec2(0, -153), 40, 6);
let lantern = new_rectangle(LH + vec2(0, -170), 24, 28);
let cap = shapes::closed([LH + vec2(-15, -184), LH + vec2(0, -200), LH + vec2(15, -184)]);
let LAMP = LH + vec2(0, -170);
let lamp = new_circle(LAMP, 8);
let lamp_glow = new_path().append([16.0, 24.0, 33.0].map(|r| shapes::sliver(shapes::arc_points(LAMP, r, 0.0, 2.0 * PI(), 24), 2.2)));
let beams = new_path()
	.append(shapes::closed([LAMP + vec2(10, -3), LAMP + vec2(330, -22), LAMP + vec2(330, 12), LAMP + vec2(10, 3)]))
	.append(shapes::closed([LAMP + vec2(-10, -4), LAMP + vec2(-140, -26), LAMP + vec2(-140, 20), LAMP + vec2(-10, 4)]));
let bands = new_path()
	.append(shapes::closed([LH + vec2(-18.6, -30), LH + vec2(-17.2, -60), LH + vec2(17.2, -60), LH + vec2(18.6, -30)]))
	.append(shapes::closed([LH + vec2(-15.8, -90), LH + vec2(-14.4, -120), LH + vec2(14.4, -120), LH + vec2(15.8, -90)]));
let house = new_path().append(tower).append(gallery).append(lantern).append(cap);

// ---- the ink ----

let things = new_path().append(watcher).append(land).append(sea).append(OUT);
let halo_disc = new_circle(HALO, 186);
let stars = ut::star_holes(ut::picture(), things.copy().append(halo_disc).append(spelled), 70, 61);
let streaks = new_path().append((0..6).map(|k| {
	let a = vec2(700.0 + 420.0 * chance::of(62, k, 1), 150.0 + 200.0 * chance::of(62, k, 2));
	let way = shapes::polar(PI() * 0.82);
	shapes::sliver([a, a + way * 160.0, a + way * 340.0], 6.0 + 5.0 * chance::of(62, k, 3))
}));
streaks.erase_inside(spelled.copy().append(halo_disc), NZ);
let sky_bare = things.copy().append(halo_disc).append(stars).append(star_points).append(streaks).append(beams).append(house).append(lamp_glow);
// The sky, darkest overhead and lighter down to the sea; about the lamp,
// its light.
let LIGHT = 140.0;
let lamp_light = new_circle(LAMP, LIGHT);
let sky_colour = ut::glow([[0.0, WATCHER_SEA], [0.42, WATCHER_SEA], [0.56, WATCHER_TEAL], [0.74, WATCHER_INDIGO], [1.0, WATCHER_INK]], vec2(600, 2100), 1960.0);
let night = new_canvas();
let y0 = B.py0;
for band in [[880.0, 1.75], [1010.0, 1.45], [1110.0, 1.15], [HORIZON + 4.0, 0.85]] {
	let region = shapes::closed([vec2(B.px0, y0), vec2(B.px1, y0), vec2(B.px1, band[0]), vec2(B.px0, band[0])]);
	night.add(streaked(region, sky_bare.copy().append(lamp_light), 2.25, -0.38, band[1], sky_colour));
	y0 = band[0];
}
night.add(ut::glow_rings(lamp_light, sky_bare.copy().append(sea).append(land), LAMP, 30.0, LIGHT, 2.6, [0.45, 0.6, 0.8, 1.0], #{ seed: 2, colour: ut::glow([[0.0, WATCHER_SEA], [1.0, WATCHER_TEAL]], LAMP, LIGHT) }));
// The joins between the stars that spell, drawn in as the old maps draw them.
night.add(star_lines, inks::detail(WATCHER_SEA, 1.5));
// The halo: rings of it behind his head.
let halo = new_canvas();
let halo_rings = new_path().append((0..20).map(|k| new_circle(HALO, 120.0 + k * 3.4)));
halo_rings.append(new_circle(HALO, 186.0));
halo.add(halo_rings.erase_inside(watcher.copy().append(OUT), NZ), inks::fine(WATCHER_TEAL, 0.8));

let storm = new_canvas();
storm.add(engraving::mass(watcher, lit.copy().append(eyes).append(eye_rings).append(land).append(sea).append(OUT), WATCHER_INK, 1.25));

let coast = new_canvas();
let glints = engraving::moon_road(800.0, HORIZON + 4.0, 1300.0, 40.0, 5);
coast.add(engraving::black_water(sea, beams.copy().append(house).append(lamp_glow).append(watcher).append(glints).append(OUT), WATCHER_INK, #{ gap: 2.6, seed: 3 }));
// The shore in the moon: grass, combed by the wind, and the road pale.
coast.add(ut::hatched(land, road.copy().append(OUT), 2.4, 0.12, #{ roughness: 1.0 }), inks::fine(WATCHER_INDIGO, 1.5));
coast.add(ut::hatched(land, road.copy().append(OUT), 3.4, -0.5, #{ roughness: 1.4 }), inks::fine(WATCHER_INK, 1.1));
coast.add(road.copy().erase_inside(OUT, NZ), inks::detail(WATCHER_INK, 1.0));
coast.add(ut::hatched(road, OUT, 4.2, 0.0, #{ roughness: 1.0 }), inks::fine(WATCHER_TEAL, 0.6));
coast.add(engraving::mass(poles, new_path(), WATCHER_INK, 1.0));
coast.add(bars, inks::detail(WATCHER_INK, 1.4));
coast.add(wires, inks::fine(WATCHER_INK, 0.8));

let light = new_canvas();
light.add(engraving::shade(tower, 2.0, #{ angle: [1.1], roughness: 0.4, lit: vec2(-10, 0) }).erase_inside(bands, NZ), inks::fine(WATCHER_TEAL, 0.7));
light.add(engraving::mass(bands, new_path(), WATCHER_BLOOD, 1.0));
light.add(engraving::mass(lantern, lamp.copy(), WATCHER_INK, 1.0));
light.add(engraving::mass(cap, new_path(), WATCHER_INK, 1.0));
light.add(house, inks::detail(WATCHER_INK, 1.0));
light.add(beams.hatch(4.0, #{ angle: [0.0], roughness: 0.8 }).erase_inside(house, NZ), inks::fine(WATCHER_SEA, 0.5));

leaf.figures.add(night).add(halo).add(storm).add(coast).add(light);
journal_entry.add(ut::page(leaf));

// ==== gate ====

// VI, the Gate: a sea-gate cut into the cliff, colossal, its arch of pale
// stones lettered one to a stone, read from the foot of its left side up
// over the point and down the right; in its dark a ring of driftwood
// woven at the water, and pilgrims going out to it along the causeway.
// The letters are an autokey (autokey): her name opens it (the Drowned's
// threads), and then it opens itself, as the Angel says.

seed(6601);

const GATE_INK = ut::ink();
const GATE_INDIGO = ut::indigo();
const GATE_TEAL = ut::teal();
const GATE_SEA = ut::sea();
const GATE_BLOOD = ut::blood();

let secrets = chain("undertide").run();
let carved = secrets.text("gate.cipher_text");

let leaf = ut::leaf("gate", 66);
ut::card(leaf, "VI", "THE GATE");
let B = ut::card_box();
let OUT = ut::outside();
let NZ = #{ fill_rule: "nonzero" };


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
			+ (0..=4).map(|j| on_arc(CL, MID, ROUT, fo0 + (fo1 - fo0) * j / 4.0, sd))
			+ (0..=4).map(|j| on_arc(CL, MID, RIN, fi1 + (fi0 - fi1) * j / 4.0, sd)));
		stones.append(stone);
		joints.append(new_polyline([corners[0], corners[1]]));
		// Its letter, cut with its foot to the arch's inside.
		let idx = if sd > 0.0 { k } else { 2 * N - 1 - k };
		let ch = carved.sub_string(idx, 1);
		let fm = (fi0 + fi1 + fo0 + fo1) / 4.0;
		let at = on_arc(CL, MID, (RIN + ROUT) / 2.0, fm, sd);
		let turn = if sd > 0.0 { PI() / 2.0 - fm } else { -(PI() / 2.0 - fm) };
		letters.add(leaves::centred(ch, at, leaves::figures_hand(30.0, GATE_INK)).rotate_around(at, turn));
		// Shadow under its lower joint.
		let low = new_polyline([corners[0], corners[1]]);
		shade_lines.append(shapes::sliver([corners[0] + (corners[3] - corners[0]) * 0.1, (corners[0] + corners[1]) / 2.0 + (corners[3] - corners[0]) * 0.16, corners[1] + (corners[2] - corners[1]) * 0.1], 3.0));
	}
}
// The joint at the point.
joints.append(new_polyline([on_arc(CL, MID, RIN, FIN, 1.0), on_arc(CL, MID, ROUT, FOUT, 1.0)]));
// The band of the arch, whole: outside its extrados, inside its intrados.
fn arch_band(cl, mid, rin, rout, fin, fout) {
	let pts = (0..=24).map(|j| on_arc(cl, mid, rout, PI() - (PI() - fout) * j / 24.0, 1.0));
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
let gate = band.copy().append(jambs);
// Two orders stepping in, in shadow, and the dark of the gate itself.
let order1 = arch_band(CL, MID, RIN - 40.0, RIN, apex_angle(CL, MID, RIN - 40.0), FIN);
let order2 = arch_band(CL, MID, RIN - 72.0, RIN - 40.0, apex_angle(CL, MID, RIN - 72.0), apex_angle(CL, MID, RIN - 40.0));
let RDARK = RIN - 72.0;
let dark = arch_hole(CL, MID, RDARK, apex_angle(CL, MID, RDARK), WATER + 20.0);
let inner_jambs = new_path().append([1.0, -1.0].map(|sd| {
	let xa = if sd > 0.0 { CL.x - RIN } else { 2.0 * MID - (CL.x - RDARK) };
	let xb = if sd > 0.0 { CL.x - RDARK } else { 2.0 * MID - (CL.x - RIN) };
	shapes::closed([vec2(xa, SPRING), vec2(xb, SPRING), vec2(xb, WATER + 20.0), vec2(xa, WATER + 20.0)])
}));

// ---- in the dark: the ring of driftwood ----

let RING = vec2(600, 1086);
let sticks = new_path().append((0..64).map(|k| {
	let a = 2.0 * PI() * (k + 0.5 * chance::either_way(67, k, 1)) / 64.0;
	let r = 150.0 + 40.0 * chance::of(67, k, 2);
	let at = RING + shapes::polar(a) * r;
	let lean = a + PI() / 2.0 + 0.5 * chance::either_way(67, k, 3);
	let len = 90.0 + 120.0 * chance::of(67, k, 4);
	let way = shapes::polar(lean);
	let w = 3.0 + 4.0 * chance::of(67, k, 5);
	shapes::sliver([at - way * (len / 2.0), at, at + way * (len / 2.0)], w)
}));
sticks.erase_outside(dark, NZ);

// ---- the sea and the causeway ----

let sea = shapes::closed([vec2(B.px0 - 20, WATER), vec2(B.px1 + 20, WATER), vec2(B.px1 + 20, B.py1 + 20), vec2(B.px0 - 20, B.py1 + 20)]);
let causeway = shapes::closed([vec2(572, WATER - 2), vec2(628, WATER - 2), vec2(700, B.py1 + 10), vec2(500, B.py1 + 10)]);
let cobbles = new_path().append((0..14).map(|k| {
	let t = (k + 1.0) / 15.0;
	let y = WATER + (B.py1 - WATER) * t * t * 0.9 + (B.py1 - WATER) * 0.1 * t;
	let hw = 28.0 + 72.0 * ((y - WATER) / (B.py1 - WATER));
	new_line(vec2(600 - hw, y), vec2(600 + hw, y))
}));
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
	let body = new_curve([hood, hood + vec2(0.13 * h, 0.1 * h), hood + vec2(0.15 * h, 0.26 * h), vec2(x + 0.2 * h, y - 0.5 * h), vec2(x + 0.27 * h, y),
		vec2(x - 0.25 * h, y), vec2(x - 0.2 * h, y - 0.5 * h), hood + vec2(-0.14 * h, 0.28 * h), hood + vec2(-0.1 * h, 0.08 * h)], #{ closed: true });
	pilgrims.append(body);
	if h > 60.0 {
		rims.append(shapes::sliver(shapes::curve([hood + vec2(-0.07 * h, 0.06 * h), hood + vec2(-0.13 * h, 0.26 * h), vec2(x - 0.18 * h, y - 0.5 * h), vec2(x - 0.22 * h, y - 0.05 * h)], 6), max(2.0, 0.025 * h)));
		// and his staff
		pilgrims.append(new_tube([vec2(x - 0.34 * h, y + 0.02 * h), vec2(x - 0.32 * h, y - 0.6 * h), vec2(x - 0.3 * h, y - 1.15 * h)], [3.6, 3.0, 2.6]));
	}
	// Each but the nearest holds a lantern out before him, into the dark.
	if k < 5 {
		let lamp = vec2(x + 0.3 * h, y - 0.5 * h);
		pilgrims.append(new_tube([vec2(x + 0.12 * h, y - 0.62 * h), lamp + vec2(0, -0.04 * h)], [max(2.0, 0.05 * h), max(1.4, 0.03 * h)]));
		let lr = max(3.4, 0.07 * h);
		lanterns.append(new_circle(lamp + vec2(0, lr * 0.6), lr));
		lantern_glow.append(shapes::sliver(shapes::arc_points(lamp + vec2(0, lr * 0.6), lr * 2.4, 0.0, 2.0 * PI(), 18), 1.6));
	}
}

// ---- the cliff ----

// Basalt, in columns: each lit down its left edge, cracked across here
// and there; the gate cut through them. Crystals grow out at the water.
let portal = arch_hole(CL, MID, ROUT, FOUT, WATER + 20.0).append(jambs);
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
rock.add(ut::glow_rings(sky, cliff.copy().append(moon).append(portal).append(OUT), MOON, 76.0, 900.0, 3.0, [0.7, 1.1, 1.6, 2.1, 2.6], #{ seed: 6 }));
rock.add(engraving::shade(moon, 2.6, #{ angle: [0.5], roughness: 0.5, lit: vec2(-20, -12) }), inks::fine(GATE_TEAL, 0.7));
rock.add(moon, inks::detail(GATE_INK, 0.9));
let solid = portal.copy().append(sea).append(crystals).append(lids).append(OUT);
rock.add(engraving::mass(cliff, solid.copy().append(edges).append(cracks), GATE_INK, 1.4));
rock.add(ut::hatched(cliff, solid.copy().append(faces).append(edges).append(cracks), 3.0, PI() / 2.0, #{ roughness: 0.8 }), inks::fine(GATE_INDIGO, 1.1));
rock.add(lids.hatch(3.0, #{ angle: [0.2], roughness: 0.5 }), inks::fine(GATE_TEAL, 0.7));
rock.add(lids.copy(), inks::fine(GATE_INK, 0.8));
rock.add(crystals.hatch(3.0, #{ angle: [0.4], roughness: 0.5 }), inks::fine(GATE_TEAL, 0.7));
rock.add(facets, inks::fine(GATE_SEA, 0.9));
rock.add(crystals.copy().erase_inside(OUT, NZ), inks::detail(GATE_INK, 1.0));

let arch = new_canvas();
arch.add(engraving::shade(band, 2.6, #{ angle: [0.6], roughness: 0.6, lit: vec2(-18, -10) }), inks::fine(GATE_TEAL, 0.7));
arch.add(engraving::shade(jambs, 2.6, #{ angle: [0.6], roughness: 0.6, lit: vec2(-18, 0) }), inks::fine(GATE_TEAL, 0.7));
arch.add(joints, inks::detail(GATE_INK, 1.2));
arch.add(courses, inks::detail(GATE_INK, 1.0));
arch.add(gate.copy(), inks::contour(GATE_INK, 1.5));
arch.add(letters);
// The orders in, in shadow: stone hatched dark, its joints darker.
let order_joints = new_path();
for sd in [1.0, -1.0] {
	for k in 0..N {
		let f = PI() - k * (PI() - FIN) / N;
		order_joints.append(new_polyline([on_arc(CL, MID, RIN - 40.0, f, sd), on_arc(CL, MID, RIN, f, sd)]));
	}
}
arch.add(order1.hatch(2.2, #{ angle: [0.6], roughness: 0.6 }).append(inner_jambs.hatch(2.2, #{ angle: [0.6], roughness: 0.6 })), inks::fine(GATE_INDIGO, 1.2));
arch.add(order1.hatch(3.0, #{ angle: [-0.7], roughness: 0.6 }), inks::fine(GATE_INK, 0.9));
arch.add(order_joints, inks::detail(GATE_INK, 1.1));
arch.add(order1.copy().append(inner_jambs), inks::detail(GATE_INK, 1.0));
arch.add(engraving::mass(order2, new_path(), GATE_INK, 1.5));
arch.add(engraving::mass(dark, sticks.copy().append(lanterns).append(lantern_glow).append(pilgrims), GATE_INK, 1.2));
arch.add(sticks.hatch(2.4, #{ angle: [1.0], roughness: 0.5 }), inks::fine(GATE_TEAL, 0.6));
arch.add(sticks, inks::fine(GATE_INK, 0.7));

let water = new_canvas();
let glints = new_path().append((0..40).map(|k| {
	let x = 180.0 + 840.0 * chance::of(70, k, 1);
	let y = WATER + 10.0 + 170.0 * chance::of(70, k, 2);
	let w = 10.0 + 40.0 * chance::of(70, k, 3);
	shapes::sliver([vec2(x - w, y), vec2(x, y + 0.5), vec2(x + w, y)], 2.0)
}));
water.add(engraving::black_water(sea, causeway.copy().append(glints).append(pilgrims).append(lanterns).append(lantern_glow).append(OUT), GATE_INK, #{ gap: 2.4, seed: 6 }));
// The causeway and the lanterns' light, behind the pilgrims.
let road = new_canvas().keep_bare(pilgrims, NZ);
road.add(engraving::shade(causeway, 2.4, #{ angle: [0.2], roughness: 0.8, lit: vec2(0, -8) }), inks::fine(GATE_TEAL, 0.7));
road.add(cobbles, inks::fine(GATE_INK, 0.8));
road.add(causeway.copy().erase_inside(OUT, NZ), inks::detail(GATE_INK, 1.0));
road.add(lantern_glow, inks::fine(GATE_SEA, 0.6));
water.add(road);
water.add(engraving::mass(pilgrims, lanterns.copy().append(rims), GATE_INK, 1.1));
water.add(lanterns, inks::detail(GATE_BLOOD, 1.0));

leaf.figures.add(rock).add(arch).add(water);
journal_entry.add(ut::page(leaf));

// ==== herald ====

// VII, the Herald: hooded and masked, floating over the black water, his
// rags streaming, blowing a long horn of seven faces; from its bell
// streams a ribbon lettered all along, which is a scytale (scytale) and
// reads only wound about a rod of seven faces, as the King says. The
// drowned reach up for it out of the water, bones now; ravens on their tombs.

seed(7701);

const HERALD_INK = ut::ink();
const HERALD_INDIGO = ut::indigo();
const HERALD_TEAL = ut::teal();
const HERALD_SEA = ut::sea();
const HERALD_BLOOD = ut::blood();

let secrets = chain("undertide").run();
let strip = secrets.text("herald.cipher_text");

let leaf = ut::leaf("herald", 77);
ut::card(leaf, "VII", "THE HERALD");
let B = ut::card_box();
let OUT = ut::outside();
let NZ = #{ fill_rule: "nonzero" };


// ---- the herald ----

let MASK = vec2(604, 330);
let hood_pts = shapes::loop_curve([vec2(600, 222), vec2(660, 250), vec2(690, 320), vec2(676, 410), vec2(640, 452), vec2(560, 452), vec2(522, 400), vec2(516, 310), vec2(548, 246)], 6);
let hood = shapes::shape(hood_pts);
let robe_pts = shapes::loop_curve([vec2(560, 420), vec2(650, 420), vec2(706, 520), vec2(712, 660), vec2(690, 800), vec2(684, 884), vec2(656, 850), vec2(638, 904), vec2(606, 852), vec2(590, 910), vec2(560, 858), vec2(540, 892), vec2(520, 816), vec2(500, 660), vec2(506, 520)], 6);
let robe = shapes::shape(robe_pts);
// His rags: long streamers of cloth from his shoulders, broadening and
// then running out to a point, their trailing edges torn in notches.
fn breadth(t, w0, w1) { w0 * (1.0 - t) + w1 * ((PI() * (t ** 0.75)).sin() ** 0.8) }
fn notched(t, sd) {
	let cut = 0.0;
	for k in 0..4 {
		let tk = 0.3 + 0.16 * k + 0.05 * chance::either_way(sd, k, 1);
		cut = max(cut, (-(((t - tk) / 0.03) ** 2.0)).exp() * (0.25 + 0.2 * chance::of(sd, k, 2)));
	}
	1.0 - cut
}
fn streamer(pts, w0, w1, sd) {
	let n = pts.len();
	let left = [];
	let right = [];
	for j in 0..n {
		let t = j / (n - 1.0);
		let w = breadth(t, w0, w1) + 0.5;
		let side = shapes::side(pts, j);
		left.push(pts[j] + side * (w / 2.0));
		right.push(pts[j] - side * (w / 2.0 * notched(t, sd)));
	}
	shapes::closed(left + shapes::reversed(right))
}
// Points along a streamer's middle `pts`, `d` of its width aside.
fn herald_along(pts, d, w0, w1) {
	let out = [];
	let n = pts.len();
	for j in 0..n { let t = j / (n - 1.0); out.push(pts[j] + shapes::side(pts, j) * (d * breadth(t, w0, w1))); }
	out
}
let rags = new_path();
let rag_folds = new_path();
let rag_creases = new_path();
for sd in [-1.0, 1.0] {
	let tilt = if sd > 0.0 { 28.0 } else { -14.0 };
	let ways = [
		[[40.0, 300.0], [90.0, 206.0], [170.0, 130.0], [290.0, 84.0], [420.0, 70.0], [520.0, 90.0]],
		[[70.0, 420.0], [170.0, 360.0], [290.0, 330.0], [400.0, 300.0], [480.0, 240.0], [520.0, 180.0]],
	];
	if sd > 0.0 { ways.push([[80.0, 560.0], [180.0, 590.0], [300.0, 574.0], [400.0, 520.0], [470.0, 450.0], [500.0, 380.0]]); }
	for (cpx, k) in ways {
		let cp = cpx.map(|q, j| vec2(600.0 + sd * q[0], q[1] + tilt * j / 5.0));
		let pts = shapes::curve(cp, 8);
		let m = pts.len();
		let seedk = (if sd > 0.0 { 20 } else { 10 }) + k;
		let wide = [180.0, 150.0, 116.0][k];
		rags.append(streamer(pts, 60.0, wide, seedk));
		rag_folds.append(shapes::sliver(herald_along(pts, 0.14, 60.0, wide).extract(4, m - 14), 1.8));
		for d in [-0.28, 0.3] { rag_creases.append(new_polyline(herald_along(pts, d, 60.0, wide).extract(5, m - 16))); }
	}
}
let rag_holes = new_path();
let mask = shapes::shape(shapes::ellipse_points(MASK, 34.0, 46.0, 36));
let slits = new_path().append([-1.0, 1.0].map(|sd| new_curve([MASK + vec2(sd * 6, -8), MASK + vec2(sd * 16, -14), MASK + vec2(sd * 27, -9), MASK + vec2(sd * 16, -5)], #{ closed: true })));
// The horn: from his mask down and away to its bell, seven-faced.
let MOUTH = MASK + vec2(-4, 34);
let BELL = vec2(388, 744);
let horn_way = (BELL - MOUTH).normalized();
let horn_across = vec2(-horn_way.y, horn_way.x);
let horn_len = (BELL - MOUTH).length();
let horn_pts = (0..=10).map(|j| MOUTH + (BELL - MOUTH) * (j / 10.0));
let horn_w = (0..=10).map(|j| { let u = j / 10.0; 9.0 + 22.0 * u * u + 40.0 * (u ** 8.0) });
let horn = new_tube(horn_pts, horn_w);
let bell = shapes::shape(shapes::ellipse_points(vec2(0, 0), 16.0, 44.0, 30).map(|q| BELL + horn_way * q.x + horn_across * q.y));
let horn_faces = new_path().append([-0.28, 0.0, 0.28].map(|d| {
	new_polyline((0..=10).map(|j| { let u = j / 10.0; MOUTH + (BELL - MOUTH) * (u * 0.96) + horn_across * (d * (9.0 + 22.0 * u * u + 40.0 * (u ** 8.0))) }))
}));
let bands = new_path().append([0.3, 0.62, 0.86].map(|u| new_polyline([MOUTH + (BELL - MOUTH) * u - horn_across * 30.0, MOUTH + (BELL - MOUTH) * u + horn_across * 30.0])));
bands.erase_outside(horn, NZ);
// His hands on it.
let hands = new_path().append([0.12, 0.34].map(|u| {
	let at = MOUTH + (BELL - MOUTH) * u;
	new_curve([at - horn_across * 16.0 - horn_way * 12.0, at - horn_way * 16.0, at + horn_across * 15.0 - horn_way * 10.0, at + horn_across * 16.0 + horn_way * 14.0, at + horn_way * 18.0, at - horn_across * 14.0 + horn_way * 12.0], #{ closed: true })
}));
let herald = new_path().append(hood).append(robe).append(rags);
let herald_front = new_path().append(hood).append(robe);
// The folds of his robe.
let robe_folds = new_path();
// His feet, bare, hanging below his hem.
let feet = new_path().append([576.0, 626.0].map(|x, k| {
	let a = vec2(x, 866.0);
	let toe = if k == 0 { -6.0 } else { 8.0 };
	new_tube([a, a + vec2(-1, 30), a + vec2(1, 58), a + vec2(toe, 80)], [17.0, 14.5, 14.0, 6.0])
}));
let backlit = ut::rim(hood_pts, 40, 13, 2.2).append(ut::rim(hood_pts, 0, 16, 2.2)).append(ut::rim(robe_pts, 8, 16, 2.2)).append(ut::rim(robe_pts, 74, 14, 2.2));
let hood_rim = shapes::sliver(shapes::ellipse_points(MASK + vec2(0, -2), 46.0, 60.0, 40).extract(19, 21), 2.4);
let pale = new_path().append(mask).append(horn).append(bell).append(hands);

// ---- the ribbon ----

let ribbon_line = shapes::curve([BELL + horn_way * 20.0 + horn_across * 30.0, vec2(372, 860), vec2(430, 940), vec2(560, 980), vec2(730, 962), vec2(880, 906), vec2(1000, 830), vec2(1050, 720), vec2(1030, 610), vec2(960, 540)], 10);
let ribbon = new_tube(ribbon_line, ribbon_line.map(|p| 40.0));
let ribbon_path = new_polyline(ribbon_line);
let n = strip.len();
let marks = ribbon_path.points_along(n + 2);
let writing = new_canvas();
for k in 0..n {
	let at = marks[k + 1];
	writing.add(leaves::centred(strip.sub_string(k, 1), at.position, leaves::figures_hand(25.0, HERALD_INK)).rotate_around(at.position, at.angle));
}
// Its edges, and where it's tied on at the bell.
let ribbon_edges = new_polyline(shapes::offset(ribbon_line, 20.0)).append(new_polyline(shapes::offset(ribbon_line, -20.0)));
let tie = new_path().append((0..3).map(|k| new_ellipse(BELL + horn_way * (6.0 + 10.0 * k) + horn_across * 34.0, 7, 5)));

// ---- the water, the drowned, the tombs, the ravens ----

let WATER = 1236.0;
let sea = shapes::closed([vec2(B.px0 - 20, WATER), vec2(B.px1 + 20, WATER), vec2(B.px1 + 20, B.py1 + 20), vec2(B.px0 - 20, B.py1 + 20)]);
// A bone from `a` to `b`, `w` thick, knobbed at its ends.
fn bone(a, b, w) {
	let d = b - a;
	new_tube([a, a + d * 0.14, a + d * 0.5, a + d * 0.86, b], [w * 1.45, w * 0.95, w * 0.75, w * 0.95, w * 1.35])
}
// The drowned, bones now, up out of the water, reaching for it.
let drowned = new_path();
let ripples = new_path();
for (h, k) in [[300.0, 130.0, 0.2], [420.0, 176.0, -0.06], [548.0, 100.0, 0.1], [676.0, 150.0, -0.16], [806.0, 190.0, 0.04], [924.0, 116.0, -0.24]] {
	let foot = vec2(h[0], WATER + 14.0);
	let wy = vec2(h[2], -1.0).normalized();
	let across = vec2(-wy.y, wy.x);
	let wrist = foot + wy * h[1];
	drowned.append(bone(foot - across * 8.0, wrist - across * 5.0, 8.4));
	drowned.append(bone(foot + across * 8.0, wrist + across * 5.0, 7.0));
	for c in 0..4 { let p = wrist + wy * 11.0 + across * (-9.0 + 6.0 * c); drowned.append(new_tube([p - wy * 2.5, p + wy * 2.5], [6.4, 6.4])); }
	for f in 0..4 {
		let base = wrist + wy * 18.0 + across * (-9.0 + 6.0 * f);
		let knuck = wrist + wy * 50.0 + across * (-15.0 + 10.0 * f);
		drowned.append(bone(base, knuck, 5.0));
		let fw = (wy + across * (-0.32 + 0.21 * f)).normalized();
		let curl = across * (0.18 * chance::either_way(81, k * 10 + f, 1)) - wy * 0.12;
		let lens = [48.0, 58.0, 54.0, 42.0];
		let fl = lens[f] * (0.9 + 0.2 * chance::of(81, k * 10 + f, 2));
		let w2 = (fw + curl).normalized();
		let w3 = (fw + curl * 2.4).normalized();
		let j1 = knuck + fw * (fl * 0.45);
		let j2 = j1 + w2 * (fl * 0.33);
		let tip = j2 + w3 * (fl * 0.26);
		drowned.append(bone(knuck + fw * 3.5, j1 - fw * 1.5, 4.4));
		drowned.append(bone(j1 + w2 * 2.0, j2 - w2 * 1.5, 3.8));
		drowned.append(bone(j2 + w3 * 2.0, tip, 3.2));
	}
	let tw = (wy * 0.4 - across).normalized();
	let tw2 = (tw + wy * 0.8).normalized();
	let troot = wrist + wy * 14.0 - across * 12.0;
	let t1 = troot + tw * 24.0;
	drowned.append(bone(troot, t1, 5.0));
	drowned.append(bone(t1 + tw2 * 3.0, t1 + tw2 * 24.0, 4.0));
	for r in [22.0, 36.0] { ripples.append(shapes::sliver(shapes::ellipse_points(foot + vec2(0, -6), r, r * 0.22, 24), 3.0)); }
}
// Tombs of the drowned standing up out of the water, the faces toward him
// lit, a panel let into each; a raven on each, facing him.
let tombs = new_path();
let tomb_lit = new_path();
let lit_faces = new_path();
let ravens = new_path();
let rims = new_path();
let reflections = new_path();
for (q, k) in [[150.0, 930.0, 118.0], [1046.0, 960.0, 124.0]] {
	let x = q[0];
	let top = q[1];
	let w = q[2] / 2.0;
	let lit = if k == 0 { 1.0 } else { -1.0 };
	tombs.append(shapes::closed([vec2(x - w, top + 36), vec2(x + w, top + 36), vec2(x + w + 3, WATER + 8), vec2(x - w - 3, WATER + 8)]));
	tombs.append(shapes::closed([vec2(x - w - 16, top + 14), vec2(x + w + 16, top + 14), vec2(x + w + 12, top + 38), vec2(x - w - 12, top + 38)]));
	tombs.append(shapes::closed([vec2(x - w + 4, top), vec2(x + w - 4, top), vec2(x + w + 2, top + 16), vec2(x - w - 2, top + 16)]));
	let face = shapes::closed([vec2(x + lit * (w - 22), top + 40), vec2(x + lit * (w - 4), top + 40), vec2(x + lit * (w - 1), WATER + 4), vec2(x + lit * (w - 19), WATER + 4)]);
	lit_faces.append(face);
	tomb_lit.append(face);
	tomb_lit.append(shapes::sliver([vec2(x - w - 12, top + 17), vec2(x + w + 12, top + 17)], 3.0));
	tomb_lit.append(shapes::sliver([vec2(x - w + 2, top + 3), vec2(x + w - 2, top + 3)], 2.6));
	reflections.append(engraving::moon_road(x + lit * (w - 12), WATER + 10, WATER + 170, 26.0, 30 + k));
	for r in [w + 14, w + 34] { ripples.append(shapes::sliver(shapes::ellipse_points(vec2(x, WATER + 6), r, r * 0.12, 36).extract(1, 17), 2.6)); }
	let at = vec2(x - lit * 10.0, top);
	let s = lit;
	let body = shapes::loop_curve([at + vec2(-58 * s, 20), at + vec2(-44 * s, 4), at + vec2(-30 * s, -20), at + vec2(-18 * s, -46), at + vec2(2 * s, -64), at + vec2(14 * s, -70), at + vec2(24 * s, -66), at + vec2(40 * s, -61), at + vec2(26 * s, -54), at + vec2(20 * s, -44), at + vec2(22 * s, -24), at + vec2(10 * s, -4), at + vec2(4 * s, 0), at + vec2(-40 * s, 12)], 5);
	ravens.append(shapes::shape(body));
	ravens.append(shapes::closed([at + vec2(22 * s, -69), at + vec2(54 * s, -61), at + vec2(22 * s, -55)]));
	rims.append(ut::rim(body, 6, 22, 2.2));
}
// and some flying
fn flier(f, s) {
	shapes::loop_curve([f + vec2(-60, -30) * s, f + vec2(-20, -6) * s, f + vec2(0, -8) * s, f + vec2(14, -4) * s, f + vec2(60, -36) * s, f + vec2(28, 6) * s, f + vec2(10, 12) * s, f + vec2(-4, 12) * s, f + vec2(-24, 6) * s], 5)
}
for q in [[880.0, 470.0, 1.0], [300.0, 640.0, 0.7], [790.0, 1100.0, 0.62]] {
	let pts = flier(vec2(q[0], q[1]), q[2]);
	ravens.append(shapes::shape(pts));
	rims.append(ut::rim(pts, 1, 18, 2.2));
}

// ---- the ink ----

let bare = herald.copy().append(pale).append(feet).append(ribbon).append(sea).append(tombs).append(ravens).append(drowned).append(OUT);
let night = ut::glow_rings(ut::picture(), bare, MASK, 60.0, 1100.0, 3.1, [0.8, 1.3, 1.8, 2.3, 2.7], #{ seed: 7, colour: ut::glow([[0.0, HERALD_SEA], [0.3, HERALD_TEAL], [0.62, HERALD_INDIGO], [1.0, HERALD_INK]], MASK, 1150.0) });

let figure = new_canvas();
figure.add(engraving::mass(rags, rag_folds.copy().append(rag_holes).append(pale).append(ribbon).append(OUT), HERALD_INDIGO, 1.3));
figure.add(engraving::shade(rags, 2.0, #{ angle: [0.9], roughness: 0.5, lit: vec2(0, -20) }).erase_inside(pale.copy().append(ribbon).append(rag_holes).append(OUT), NZ), inks::fine(HERALD_INK, 1.0));
figure.add(rag_creases.erase_inside(herald_front.copy().append(pale).append(ribbon).append(OUT), NZ), inks::fine(HERALD_INK, 1.2));
figure.add(rags.copy().erase_inside(herald_front.copy().append(pale).append(ribbon).append(OUT), NZ), inks::detail(HERALD_INK, 1.0));
figure.add(engraving::shade(feet, 2.0, #{ angle: [0.6], roughness: 0.4, lit: vec2(-6, -6) }).erase_inside(robe.copy().append(ribbon), NZ), inks::fine(HERALD_TEAL, 0.7));
figure.add(feet.copy().erase_inside(robe.copy().append(ribbon), NZ), inks::detail(HERALD_INK, 1.0));
figure.add(engraving::mass(robe.copy().append(hood), pale.copy().append(ribbon).append(robe_folds).append(hood_rim).append(backlit), HERALD_INK, 1.3));
figure.add(engraving::shade(mask, 2.0, #{ angle: [0.6], roughness: 0.4, lit: vec2(-8, -8) }), inks::fine(HERALD_TEAL, 0.7));
figure.add(engraving::mass(slits, new_path(), HERALD_INK, 0.9));
figure.add(mask, inks::detail(HERALD_INK, 1.1));
figure.add(engraving::shade(horn.copy().append(bell), 2.2, #{ angle: [0.5], roughness: 0.4, lit: horn_across * 8.0 }), inks::fine(HERALD_TEAL, 0.7));
figure.add(horn_faces, inks::fine(HERALD_INK, 0.8));
figure.add(bands, inks::detail(HERALD_INK, 1.2));
figure.add(horn.copy().append(bell), inks::detail(HERALD_INK, 1.1));
figure.add(engraving::mass(bell.copy().erase_outside(new_ellipse(BELL + horn_way * 4.0, 10, 34).rotate_around(BELL, horn_way.angle()), NZ), new_path(), HERALD_INK, 1.0));
// The hands, over the horn.
figure.add(hands, inks::detail(HERALD_INK, 1.0), #{ covers: true, fill_rule: "nonzero" });
figure.add(engraving::shade(hands, 2.0, #{ angle: [0.6], roughness: 0.4, lit: vec2(-5, -5) }), inks::fine(HERALD_TEAL, 0.7));

let banner = new_canvas();
banner.add(engraving::shade(ribbon, 2.6, #{ angle: [1.2], roughness: 0.6, lit: vec2(0, -10) }), inks::fine(HERALD_TEAL, 0.6));
banner.add(ribbon_edges, inks::detail(HERALD_INK, 1.0));
banner.add(new_polyline([ribbon_line[0] + shapes::offset(ribbon_line, 20.0)[0] - ribbon_line[0], ribbon_line[0] + shapes::offset(ribbon_line, -20.0)[0] - ribbon_line[0]]), inks::detail(HERALD_INK, 1.0));
banner.add(writing);
banner.add(engraving::mass(tie, new_path(), HERALD_BLOOD, 1.0));

let below = new_canvas();
let glints = engraving::moon_road(604.0, WATER + 6.0, B.py1, 120.0, 9);
below.add(engraving::black_water(sea, drowned.copy().append(tombs).append(ribbon).append(ripples).append(glints).append(reflections).append(OUT), HERALD_INK, #{ gap: 2.4, seed: 8 }));
below.add(engraving::mass(tombs, ribbon.copy().append(tomb_lit).append(drowned).append(ravens).append(OUT), HERALD_INK, 1.3));
below.add(engraving::shade(lit_faces, 2.4, #{ angle: [1.1], roughness: 0.5, lit: vec2(0, -30) }).erase_inside(drowned.copy().append(ravens).append(ribbon), NZ), inks::fine(HERALD_TEAL, 0.8));
below.add(engraving::shade(drowned, 2.2, #{ angle: [0.8], roughness: 0.5, lit: vec2(-8, -10) }).erase_inside(ribbon, NZ), inks::fine(HERALD_TEAL, 0.7));
below.add(drowned.copy().erase_inside(ribbon.copy().append(sea), NZ), inks::detail(HERALD_INK, 0.9));
below.add(engraving::mass(ravens, rims, HERALD_INK, 1.0));

leaf.figures.add(night).add(below).add(figure).add(banner);
journal_entry.add(ut::page(leaf));

// ==== justice ====

// VIII, Justice: hooded, her face bound in grave-wrappings, standing in
// the black water before the moon; one bandaged hand on the pommel of a
// headsman's sword, point down, the other holding the scales. Along the
// blade, the numbers she judged by: word, then letter (the Watcher's
// hint), counted into the Singer's song (the Pyre's): "judge her song".

seed(808);

const JUSTICE_INK = ut::ink();
const JUSTICE_INDIGO = ut::indigo();
const JUSTICE_TEAL = ut::teal();
const JUSTICE_SEA = ut::sea();
const JUSTICE_BLOOD = ut::blood();

let secrets = chain("undertide").run();
let refs = secrets.text("justice.references");

let leaf = ut::leaf("justice", 88);
ut::card(leaf, "VIII", "JUSTICE");
let B = ut::card_box();
let OUT = ut::outside();
let NZ = #{ fill_rule: "nonzero" };

// Wrappings round a limb along `pts` (widths `ws`): the gaps between the
// turns, slanting, `gap` apart. Gives lines.
fn wrapped(pts, ws, gap, slant) {
	let lines = new_path();
	let path = new_polyline(pts);
	let total = 0.0;
	for k in 1..pts.len() { total += (pts[k] - pts[k - 1]).length(); }
	let n = (total / gap).floor().to_int();
	let marks = path.points_along(max(n, 2));
	for (m, k) in marks {
		let t = k / (marks.len() - 1.0);
		let w = ws[0] + (ws[ws.len() - 1] - ws[0]) * t;
		let a = m.angle + PI() / 2.0 + slant;
		lines.append(new_polyline([m.position - shapes::polar(a) * (w * 0.62), m.position + shapes::polar(a) * (w * 0.62)]));
	}
	lines
}

// ---- the moon, the water ----

let MOON = vec2(660, 500);
let RM = 300.0;
let moon = shapes::shape(shapes::ellipse_points(MOON, RM, RM, 120));
let maria = new_path().append([[-90.0, -120.0, 70.0, 40.0], [60.0, -40.0, 90.0, 56.0], [-130.0, 60.0, 54.0, 70.0], [110.0, 150.0, 70.0, 44.0], [-30.0, 190.0, 40.0, 30.0]].map(|q, k| {
	let c = MOON + vec2(q[0], q[1]);
	new_curve((0..=9).map(|j| { let a = 2.0 * PI() * j / 9.0; c + vec2(a.cos() * q[2], a.sin() * q[3]) * (0.8 + 0.3 * chance::of(90, k * 10 + j, 1)) }).extract(0, 9), #{ closed: true })
}));
let WATER = 1300.0;
let sea = ut::rect(B.px0 - 20, WATER, B.px1 + 20, B.py1 + 20);

// ---- the sword ----

let SX = 300.0;
let GUARD = 690.0;
let TIP = 1364.0;
let pommel = shapes::shape(shapes::ellipse_points(vec2(SX, 604), 18.0, 16.0, 20));
let grip = ut::rect(SX - 11, 616, SX + 11, GUARD);
let guard = new_curve([vec2(SX - 108, GUARD - 12), vec2(SX - 60, GUARD + 2), vec2(SX, GUARD + 4), vec2(SX + 60, GUARD + 2), vec2(SX + 108, GUARD - 12), vec2(SX + 112, GUARD + 2), vec2(SX + 60, GUARD + 20), vec2(SX, GUARD + 24), vec2(SX - 60, GUARD + 20), vec2(SX - 112, GUARD + 2)], #{ closed: true });
let BW = 42.0;
let blade = shapes::closed([vec2(SX - BW, GUARD + 18), vec2(SX + BW, GUARD + 18), vec2(SX + BW - 3, TIP - 40)] + shapes::arc_points(vec2(SX, TIP - 40), BW - 3.0, 0.0, PI(), 14) + [vec2(SX - BW + 3, TIP - 40)]);
let bevels = new_polyline([vec2(SX - BW + 9, GUARD + 26), vec2(SX - BW + 11, TIP - 44)]).append(new_polyline([vec2(SX + BW - 9, GUARD + 26), vec2(SX + BW - 11, TIP - 44)]));
let grip_wrap = new_path().append((0..6).map(|k| { let y = 622.0 + 11.0 * k; new_polyline([vec2(SX - 11, y + 6), vec2(SX + 11, y)]) }));
// the numbers along the blade, read from the hilt down
let groups = refs.split(" / ");
let rows = [];
let cur = "";
for g in groups {
	let next = if cur == "" { g } else { cur + " / " + g };
	if next.len() > 56 && cur != "" { rows.push(cur + " /"); cur = g; } else { cur = next; }
}
if cur != "" { rows.push(cur); }
let engraved = new_canvas();
let top_y = GUARD + 52.0;
for (r, k) in rows {
	let x = SX + 19.0 * (1.0 - k) - 2.0;
	let written = write_line(r, vec2(0, 0), leaves::figures_hand(18.0, JUSTICE_INK));
	let b = written.bounds();
	written.translate_by(vec2(-b.min.x, -(b.min.y + b.max.y) / 2.0));
	written.rotate_around(vec2(0, 0), PI() / 2.0);
	written.translate_by(vec2(x, top_y));
	engraved.add(written);
}

// ---- Justice ----

let hood_pts = shapes::loop_curve([vec2(604, 326), vec2(664, 344), vec2(704, 404), vec2(712, 480), vec2(690, 548), vec2(612, 566), vec2(556, 536), vec2(540, 470), vec2(556, 396)], 6);
let hood = shapes::shape(hood_pts);
let FACE = vec2(578, 458);
let face = shapes::shape(shapes::ellipse_points(vec2(0, 0), 30.0, 46.0, 30).map(|q| FACE + vec2(q.x * 0.94 + q.y * 0.2, q.y * 0.98 - q.x * 0.2)));
let face_wraps = new_path().append((0..9).map(|k| { let y = -44.0 + 11.0 * k; new_polyline([FACE + vec2(-40, y + 10), FACE + vec2(40, y - 12)]) }));
for k in 0..3 { let y = -10.0 + 22.0 * k; face_wraps.append(new_polyline([FACE + vec2(-36, y - 14), FACE + vec2(36, y + 18)])); }
face_wraps.erase_outside(face, NZ);
let robe_pts = shapes::loop_curve([vec2(612, 552), vec2(704, 560), vec2(740, 660), vec2(760, 820), vec2(770, 1000), vec2(790, 1180), vec2(806, 1304), vec2(700, 1316), vec2(600, 1318), vec2(480, 1322), vec2(330, 1326), vec2(220, 1318), vec2(300, 1260), vec2(420, 1180), vec2(500, 1040), vec2(530, 880), vec2(540, 720), vec2(536, 612)], 6);
let robe = shapes::shape(robe_pts);
let robe_folds = new_path();
let robe_creases = new_path().append([[600.0, 700.0, 560.0, 1310.0], [680.0, 720.0, 720.0, 1310.0], [640.0, 820.0, 640.0, 1316.0], [540.0, 960.0, 360.0, 1318.0], [520.0, 1060.0, 290.0, 1300.0]].map(|q, k| {
	new_curve([vec2(q[0], q[1]), vec2((q[0] + q[2]) / 2.0 + 14.0, (q[1] + q[3]) / 2.0), vec2(q[2], q[3])])
}));
// her arm out to the sword: the sleeve, hanging, and the bound forearm
let sleeve = new_curve([vec2(560, 580), vec2(500, 590), vec2(454, 600), vec2(440, 640), vec2(450, 760), vec2(494, 840), vec2(536, 780), vec2(560, 660)], #{ closed: true });
let fore_pts = [vec2(456, 616), vec2(414, 612), vec2(370, 606)];
let forearm = new_tube(fore_pts, [34.0, 30.0, 26.0]);
let fore_wraps = wrapped(fore_pts, [34.0, 26.0], 13.0, 0.5);
let h1 = ut::hand(vec2(364, 604), vec2(-1.0, -0.02).normalized(), 0.9, 0.25, -0.55, 1.0, 81);
// her other arm down at her side, bound, holding the scales
let arm2_pts = [vec2(744, 700), vec2(776, 790), vec2(772, 860)];
let arm2 = new_tube(arm2_pts, [32.0, 28.0, 24.0]);
let arm2_wraps = wrapped(arm2_pts, [32.0, 24.0], 13.0, -0.45);
let h2 = ut::hand(vec2(772, 862), vec2(0.0, 1.0), 0.85, 0.25, 0.5, -1.0, 82);
// bandage ends trailing from her wrist and the guard
let trails = new_path().append([[vec2(372, 622), 310.0, -30.0], [vec2(386, 630), 230.0, 20.0], [vec2(SX + 104, GUARD + 4), 300.0, 40.0]].map(|q, k| {
	let a = q[0];
	let pts = (0..=24).map(|i| { let t = i / 24.0; a + vec2(q[2] * t + 14.0 * (t * 9.0 + k).sin() * t, q[1] * t) });
	new_tube(pts, (0..=24).map(|i| 11.0 - 6.0 * (i / 24.0)))
}));

// ---- the scales ----

let RING = vec2(772, 928);
let L = vec2(648, 968);
let R = vec2(896, 940);
let beam = new_tube([L, (L + R) / 2.0, R], [7.0, 9.0, 7.0]);
let post = new_tube([RING + vec2(0, 6), (L + R) / 2.0 + vec2(0, -2)], [5.0, 6.0]);
let ring = shapes::sliver(shapes::ellipse_points(RING, 9.0, 9.0, 16), 4.0);
let chains = new_path();
let pans = new_path();
let pan_lit = new_path();
for (q, k) in [[L, 150.0], [R, 118.0]] {
	let end = q[0];
	let c = end + vec2(0, q[1]);
	for d in [-50.0, 0.0, 50.0] { chains.append(shapes::sliver([end + vec2(0, 4), c + vec2(d, if d == 0.0 { -8.0 } else { 0.0 })], 2.4)); }
	pans.append(shapes::closed([c + vec2(-58, 0)] + shapes::arc_points(c, 58.0, PI(), 0.0, 16).map(|p| vec2(p.x, c.y - (p.y - c.y) * 0.32)) + [c + vec2(58, 0)]));
	pan_lit.append(shapes::sliver([c + vec2(-56, 2), c + vec2(56, 2)], 2.6));
}
// in the lower pan, a crystal
let PC = L + vec2(0, 150);
let crystal = shapes::closed([PC + vec2(-14, -2), PC + vec2(-16, -40), PC + vec2(-4, -62), PC + vec2(10, -46), PC + vec2(14, -2)]);
let crystal_facets = new_polyline([PC + vec2(-4, -62), PC + vec2(-2, -40), PC + vec2(-16, -40)]).append(new_polyline([PC + vec2(-2, -40), PC + vec2(2, -2)]));

// ---- the ink ----

let pale = new_path().append(face).append(forearm).append(h1.shape).append(arm2).append(h2.shape).append(trails);
let sword = new_path().append(pommel).append(grip).append(guard).append(blade);
let scales_solid = new_path().append(beam).append(post).append(ring).append(pans).append(crystal);
let scales = scales_solid.copy().append(chains);
let figure_all = new_path().append(hood).append(robe).append(sleeve).append(pale);
let things = figure_all.copy().append(sword).append(scales);

let night = ut::glow_rings(ut::picture(), things.copy().append(moon).append(sea).append(OUT), MOON, RM + 6.0, 1300.0, 3.1, [0.9, 1.4, 1.9, 2.4, 2.8], #{ seed: 8, colour: ut::glow([[0.0, JUSTICE_SEA], [0.3, JUSTICE_TEAL], [0.55, JUSTICE_INDIGO], [1.0, JUSTICE_INK]], MOON, 1000.0) });
// The moon, behind her and what she holds.
let moon_ink = new_canvas().keep_bare(things, NZ);
moon_ink.add(engraving::shade(moon, 2.6, #{ angle: [0.7], roughness: 0.6, lit: vec2(-110, -120) }), inks::fine(JUSTICE_TEAL, 0.8));
moon_ink.add(ut::hatched(maria, new_path(), 3.0, -0.5, #{ roughness: 0.8 }), inks::fine(JUSTICE_SEA, 0.9));
moon_ink.add(moon.copy(), inks::detail(JUSTICE_TEAL, 1.0));

let water = new_canvas();
let ripples = new_path().append([BW + 12.0, BW + 30.0].map(|r| shapes::sliver(shapes::ellipse_points(vec2(SX, WATER + 4), r, r * 0.18, 36).extract(1, 17), 2.6)));
let glints = engraving::moon_road(MOON.x, WATER + 8.0, B.py1, 150.0, 18);
water.add(engraving::black_water(sea, things.copy().append(ripples).append(glints).append(OUT), JUSTICE_INK, #{ gap: 2.4, seed: 18 }));

let figure = new_canvas();
let backlit = ut::rim(hood_pts, 2, 24, 2.4).append(ut::rim(robe_pts, 6, 30, 2.4)).append(ut::rim(robe_pts, 74, 28, 2.4));
let front = pale.copy().append(sword).append(scales);
figure.add(engraving::mass(robe.copy().append(hood), front.copy().append(robe_folds).append(backlit).append(sleeve), JUSTICE_INDIGO, 1.3));
figure.add(robe_creases.erase_inside(front.copy().append(sleeve), NZ), inks::fine(JUSTICE_INK, 1.4));
figure.add(engraving::shade(robe.copy().append(hood), 2.0, #{ angle: [0.9], roughness: 0.5, lit: vec2(60, -60) }).erase_inside(front.copy().append(backlit).append(sleeve), NZ), inks::fine(JUSTICE_INK, 1.1));
figure.add(engraving::mass(sleeve, front.copy(), JUSTICE_INK, 1.3));
figure.add(ut::rim(shapes::loop_curve([vec2(560, 580), vec2(500, 590), vec2(454, 600), vec2(440, 640), vec2(450, 760), vec2(494, 840), vec2(536, 780), vec2(560, 660)], 6), 6, 20, 2.4), inks::detail(JUSTICE_TEAL, 1.2));
// the wrappings
figure.add(engraving::shade(pale, 2.2, #{ angle: [0.6], roughness: 0.4, lit: vec2(-20, -20) }).erase_inside(sword.copy().append(scales), NZ), inks::fine(JUSTICE_TEAL, 0.7));
figure.add(face_wraps, inks::fine(JUSTICE_INK, 0.9));
figure.add(fore_wraps.erase_inside(h1.shape.copy().append(sword), NZ).erase_outside(forearm, NZ), inks::fine(JUSTICE_INK, 0.9));
figure.add(arm2_wraps.erase_inside(h2.shape.copy(), NZ).erase_outside(arm2, NZ), inks::fine(JUSTICE_INK, 0.9));
figure.add(h1.lines.append(h2.lines), inks::fine(JUSTICE_INK, 0.8));
figure.add(pale.copy().erase_inside(sword.copy().append(scales), NZ), inks::detail(JUSTICE_INK, 1.0));

let eb = engraved.bounds();
let plate = ut::rect(SX - 31.0, eb.min.y - 10.0, SX + 30.0, eb.max.y + 10.0);
// The sword, behind the hand that holds it and the trails over it.
let held_sword = new_canvas().keep_bare(h1.shape.copy().append(trails), NZ);
held_sword.add(engraving::shade(blade.copy().append(guard).append(pommel), 2.2, #{ angle: [0.3], roughness: 0.4, lit: vec2(-30, -40) }).erase_inside(plate, NZ), inks::fine(JUSTICE_TEAL, 0.8));
held_sword.add(bevels.erase_inside(plate, NZ), inks::fine(JUSTICE_INK, 0.8));
held_sword.add(plate.copy(), inks::fine(JUSTICE_INK, 0.7));
held_sword.add(engraving::mass(grip, new_path(), JUSTICE_INK, 1.0));
held_sword.add(grip_wrap, inks::fine(JUSTICE_TEAL, 0.8));
held_sword.add(blade.copy().append(guard).append(pommel), inks::detail(JUSTICE_INK, 1.1));
// The scales, behind the other hand.
let held_scales = new_canvas().keep_bare(h2.shape, NZ);
held_scales.add(engraving::shade(pans.copy().append(beam).append(post), 2.2, #{ angle: [0.6], roughness: 0.4, lit: vec2(-10, -10) }), inks::fine(JUSTICE_TEAL, 0.8));
held_scales.add(scales_solid.copy(), inks::detail(JUSTICE_INK, 1.0));
let steel = new_canvas().add(held_sword).add(engraved).add(held_scales);
steel.add(crystal_facets, inks::fine(JUSTICE_TEAL, 0.9));

leaf.figures.add(night).add(moon_ink).add(water).add(figure).add(steel);
journal_entry.add(ut::page(leaf));

// ==== angel ====

// IX, the Angel: black-winged and red-eyed, crowned with thorns, hanging
// in the clouds; a censer swinging from one hand and from the other her
// message, unrolled, shifted. Behind her head her halo is a wheel of two
// rings of letters, the inner turned against the outer: find each of the
// scroll's letters on the inner ring and read the outer one beside it.

seed(909);

const ANGEL_INK = ut::ink();
const ANGEL_INDIGO = ut::indigo();
const ANGEL_TEAL = ut::teal();
const ANGEL_SEA = ut::sea();
const ANGEL_BLOOD = ut::blood();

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

fn circle_pts(c, r, n) { shapes::ellipse_points(c, r, r, n) }

// ---- the halo: a wheel of two rings ----

let HALO = vec2(640, 420);
let RH = 262.0;
let halo = shapes::shape(circle_pts(HALO, RH, 120));
let ring_lines = new_path().append([RH - 12.0, 214.0, 204.0, 152.0].map(|r| new_polyline(circle_pts(HALO, r, 120), #{ closed: true })));
let ABC = "ABCDEFGHIJKLMNOPQRSTUVWXYZ";
let SHIFT = story::angel_shift();
// ---- her wings ----

// A feather's middle: from `base` along `way`, `len` long, curving `sway`.
fn feather_mid(base, way, len, sway, sd) {
	let across = vec2(-way.y, way.x);
	(0..=10).map(|j| { let t = j / 10.0; base + way * (len * t) + across * (sway * len * ((t * 2.6 + sd * 0.7).sin() * t)) })
}
// A feather: broad, its tip tapering.
fn feather(base, way, len, w, sway, sd) {
	let mid = feather_mid(base, way, len, sway, sd);
	let ws = (0..=10).map(|j| { let t = j / 10.0; w * (0.5 + 0.5 * (PI() * (t ** 0.55)).sin()) * (1.0 - t ** 4.0) + 1.2 });
	new_tube(mid, ws)
}
let wings = new_path();
let quills = new_path();
for side in [-1.0, 1.0] {
	let s = if side < 0.0 { 1.0 } else { 0.8 };
	let root = vec2(640 + side * 76, 566);
	let arm = shapes::curve([root, root + vec2(side * 96, -96) * s, root + vec2(side * 216, -206) * s, root + vec2(side * 326, -316) * s, root + vec2(side * 416, -396) * s], 8);
	let arm_path = new_polyline(arm);
	wings.append(new_tube(arm, (0..=(arm.len() - 1)).map(|j| 70.0 * s * (1.0 - 0.6 * j / (arm.len() - 1.0)))));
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
let eyes = new_path().append([-1.0, 1.0].map(|sd| new_curve([HEAD + vec2(sd * 5, -2), HEAD + vec2(sd * 12, -6), HEAD + vec2(sd * 20, -2), HEAD + vec2(sd * 12, 1)], #{ closed: true })));
let thorns = new_path().append((0..9).map(|k| {
	let a = -PI() / 2.0 + (k - 4.0) * 0.3;
	let base = HEAD + vec2(a.cos() * 26.0, a.sin() * 34.0);
	shapes::closed([base + shapes::polar(a + PI() / 2.0) * 5.0, base + shapes::polar(a) * (20.0 + 12.0 * chance::of(92, k, 1)), base - shapes::polar(a + PI() / 2.0) * 5.0])
}));
let body_pts = shapes::loop_curve([vec2(620, 470), vec2(662, 470), vec2(672, 520), vec2(740, 552), vec2(752, 620), vec2(720, 760), vec2(702, 900), vec2(690, 1084), vec2(590, 1084), vec2(578, 900), vec2(560, 760), vec2(530, 620), vec2(544, 552), vec2(610, 520)], 6);
let body = shapes::shape(body_pts);
let legs = new_path();
legs.append(new_tube([vec2(616, 1060), vec2(606, 1150), vec2(600, 1236)], [42.0, 30.0, 18.0]));
legs.append(new_tube([vec2(668, 1060), vec2(676, 1140), vec2(670, 1214)], [40.0, 28.0, 17.0]));
let feet = new_path();
feet.append(new_tube([vec2(600, 1230), vec2(592, 1266), vec2(586, 1292)], [18.0, 12.0, 5.0]));
feet.append(new_tube([vec2(670, 1208), vec2(668, 1246), vec2(664, 1270)], [17.0, 11.0, 5.0]));
// arms: one down to the scroll, one out to the censer
let arm_l = [vec2(552, 578), vec2(488, 676), vec2(474, 768)];
let arm_r = [vec2(732, 578), vec2(800, 660), vec2(808, 744)];
let arms = new_tube(arm_l, [40.0, 30.0, 24.0]).append(new_tube(arm_r, [40.0, 30.0, 24.0]));
let hands = new_path();
hands.append(new_curve([vec2(462, 764), vec2(486, 762), vec2(492, 790), vec2(470, 800), vec2(456, 786)], #{ closed: true }));
hands.append(new_curve([vec2(796, 740), vec2(820, 740), vec2(824, 766), vec2(806, 776), vec2(792, 762)], #{ closed: true }));
// the toga, over her left shoulder and across, falling to her feet
let toga_pts = shapes::loop_curve([vec2(690, 540), vec2(748, 556), vec2(756, 626), vec2(740, 760), vec2(752, 900), vec2(776, 1040), vec2(770, 1100), vec2(700, 1086), vec2(620, 1104), vec2(520, 1090), vec2(486, 1060), vec2(520, 960), vec2(546, 820), vec2(600, 690)], 6);
let toga = shapes::shape(toga_pts);
let toga_folds = new_path().append([[706.0, 580.0, 560.0, 830.0], [730.0, 640.0, 580.0, 900.0], [720.0, 760.0, 610.0, 1090.0], [740.0, 880.0, 700.0, 1080.0], [560.0, 880.0, 520.0, 1080.0], [650.0, 860.0, 660.0, 1096.0]].map(|q, k| {
	new_curve([vec2(q[0], q[1]), vec2((q[0] + q[2]) / 2.0 - 16.0, (q[1] + q[3]) / 2.0 + 10.0), vec2(q[2], q[3])])
}));

// ---- the scroll and the censer ----

let SC0 = vec2(318, 790);
let SC1 = vec2(578, 776);
let roller = new_tube([SC0, SC1], [18.0, 18.0]).append(shapes::shape(circle_pts(SC0, 13.0, 14))).append(shapes::shape(circle_pts(SC1, 13.0, 14)));
let paper = new_curve([SC0 + vec2(12, 8), SC1 + vec2(-12, 8), SC1 + vec2(-4, 150), SC1 + vec2(-14, 330), SC0 + vec2(14, 340), SC0 + vec2(4, 160)], #{ closed: true });
let curl = new_tube([SC0 + vec2(10, 340), SC1 + vec2(-14, 330)], [26.0, 26.0]);
let curl_lip = shapes::sliver([SC0 + vec2(12, 332), SC1 + vec2(-16, 322)], 2.4);
let lines = [[words[0], words[1], words[2]], [words[3], words[4], words[5]], [words[6], words[7]], [words[8], words[9]]];
let message = new_canvas();
for (row, k) in lines {
	let text = "";
	for (w, j) in row { text += if j == 0 { w } else { " " + w }; }
	let y = 868.0 + 62.0 * k;
	let x = (SC0.x + SC1.x) / 2.0 + 2.0;
	message.add(ut::spaced(text, vec2(x, y - 4.0 * k), leaves::figures_hand(28.0, ANGEL_INK), 4.0));
}
let CEN = vec2(846, 1012);
let chain_line = shapes::sliver([vec2(810, 772), CEN + vec2(-8, -66)], 2.6).append(shapes::sliver([vec2(812, 772), CEN + vec2(20, -60)], 2.4));
let censer = new_curve([CEN + vec2(0, -70), CEN + vec2(26, -50), CEN + vec2(38, -10), CEN + vec2(36, 22), CEN + vec2(20, 44), CEN + vec2(14, 62), CEN + vec2(-14, 62), CEN + vec2(-20, 44), CEN + vec2(-36, 22), CEN + vec2(-38, -10), CEN + vec2(-26, -50)], #{ closed: true });
let piercings = new_path().append([[-14.0, -30.0], [0.0, -38.0], [14.0, -30.0], [-22.0, -8.0], [-7.0, -12.0], [8.0, -12.0], [22.0, -8.0]].map(|q, k| shapes::shape(shapes::ellipse_points(CEN + vec2(q[0], q[1]), 3.6, 5.6, 10))));
let censer_bands = new_polyline([CEN + vec2(-38, 6), CEN + vec2(38, 6)]).append(new_polyline([CEN + vec2(-30, 34), CEN + vec2(30, 34)]));
// its smoke, curling up beside her
let smoke = new_path().append((0..7).map(|j| {
	let len = 340.0 + 200.0 * chance::of(93, j, 1);
	let ph = 6.0 * chance::of(93, j, 2);
	let x0 = CEN.x - 18.0 + 6.0 * j;
	let pts = (0..=48).map(|i| { let t = i / 48.0; vec2(x0 + (20.0 + 46.0 * t) * (t * 6.0 + ph).sin() * t + 120.0 * t * t, CEN.y - 72.0 - len * t) });
	let ws = (0..=48).map(|i| { let t = i / 48.0; 1.4 + (4.0 + 6.0 * chance::of(93, j, 3)) * (PI() * (t ** 0.6)).sin() * (0.6 + 0.4 * (t * 9.0 + ph).sin()) });
	new_tube(pts, ws)
}));

// ---- the clouds ----

let clouds = new_path();
let cloud_rims = new_path();
for k in 0..13 {
	let c = vec2(B.px0 + 40.0 + 84.0 * k + 30.0 * chance::either_way(94, k, 1), 1290.0 + 60.0 * chance::of(94, k, 2) + (if k % 2 == 0 { 0.0 } else { 50.0 }));
	let r = 70.0 + 50.0 * chance::of(94, k, 3);
	clouds.append(shapes::shape(circle_pts(c, r, 40)));
	cloud_rims.append(shapes::sliver(shapes::arc_points(c, r - 5.0, PI() * 1.08, PI() * 1.85, 14), 3.0));
}
clouds.append(ut::rect(B.px0 - 20, 1380, B.px1 + 20, B.py1 + 20));

// ---- the wheel's letters, those not behind her ----

fn shown(at, hide) { !hide.contains(at, #{ fill_rule: "nonzero" }) && hide.distance_to(at) > 16.0 }
let hide = toga.copy().append(body).append(head).append(thorns).append(arms);
let wheel = new_canvas();
let ticks = new_path();
for i in 0..26 {
	let a = -PI() / 2.0 + 2.0 * PI() * i / 26.0;
	let outer_at = HALO + shapes::polar(a) * 230.0;
	let inner_at = HALO + shapes::polar(a) * 178.0;
	if shown(outer_at, hide) { wheel.add(leaves::centred(ABC.sub_string(i, 1), outer_at, leaves::figures_hand(30.0, ANGEL_BLOOD)).rotate_around(outer_at, a + PI() / 2.0)); }
	if shown(inner_at, hide) { wheel.add(leaves::centred(ABC.sub_string((i + SHIFT) % 26, 1), inner_at, leaves::figures_hand(26.0, ANGEL_BLOOD)).rotate_around(inner_at, a + PI() / 2.0)); }
	let b = a + PI() / 26.0;
	ticks.append(new_polyline([HALO + shapes::polar(b) * 152.0, HALO + shapes::polar(b) * 204.0])).append(new_polyline([HALO + shapes::polar(b) * 214.0, HALO + shapes::polar(b) * (RH - 12.0)]));
}

// ---- the ink ----

let figure_all = new_path().append(head).append(thorns).append(body).append(legs).append(feet).append(arms).append(hands).append(toga);
let held = new_path().append(roller).append(paper).append(curl).append(chain_line).append(censer);
let front = figure_all.copy().append(held);
let bare = front.copy().append(wings).append(halo).append(smoke).append(clouds).append(OUT);
let night = ut::glow_rings(ut::picture(), bare, HALO, RH + 4.0, 1300.0, 3.1, [0.9, 1.4, 1.9, 2.4, 2.8], #{ seed: 9, colour: ut::glow([[0.0, ANGEL_SEA], [0.26, ANGEL_TEAL], [0.55, ANGEL_INDIGO], [1.0, ANGEL_INK]], HALO, 1050.0) });

// Her wings and the clouds, behind her and the smoke.
let back = new_canvas().keep_bare(front.copy().append(smoke).append(OUT), NZ);
back.add(engraving::mass(wings, quills.copy().append(halo), ANGEL_INK, 1.2));
back.add(engraving::mass(clouds, cloud_rims.copy(), ANGEL_INDIGO, 1.5));
back.add(engraving::shade(clouds, 2.2, #{ angle: [0.5], roughness: 0.6, lit: vec2(0, -60) }).erase_inside(cloud_rims.copy(), NZ), inks::fine(ANGEL_INK, 1.0));

// The halo and its wheel, behind her.
let glory = new_canvas().keep_bare(front, NZ);
glory.add(ut::glow_rings(shapes::shape(circle_pts(HALO, 148.0, 80)), front.copy(), HALO, 60.0, 148.0, 4.0, [0.6, 0.8], #{ seed: 3, colour: ut::glow([[0.0, "#9fb9b0"], [1.0, ANGEL_SEA]], HALO, 148.0) }));
glory.add(ring_lines, inks::fine(ANGEL_BLOOD, 1.1));
glory.add(ticks, inks::fine(ANGEL_BLOOD, 0.9));
glory.add(wheel);
glory.add(halo.copy(), inks::detail(ANGEL_BLOOD, 1.4));

// Her, behind what she holds and her hands.
let angel = new_canvas().keep_bare(held.copy().append(hands), NZ);
let backlit = ut::rim(body_pts, 6, 24, 2.4).append(ut::rim(body_pts, 54, 24, 2.4)).append(ut::rim(head_pts, 0, 12, 2.4)).append(ut::rim(head_pts, 28, 12, 2.4));
angel.add(engraving::mass(body.copy().append(legs).append(feet).append(arms).append(head).append(thorns), toga.copy().append(eyes).append(backlit), ANGEL_INK, 1.1));
angel.add(engraving::mass(eyes, new_path(), ANGEL_BLOOD, 0.8));
angel.add(engraving::shade(toga, 2.0, #{ angle: [0.9], roughness: 0.5, lit: vec2(30, -60) }), inks::fine(ANGEL_TEAL, 0.8));
angel.add(toga_folds.erase_outside(toga, NZ), inks::fine(ANGEL_INK, 1.1));
angel.add(toga.copy(), inks::detail(ANGEL_INK, 1.0));
let her_hands = engraving::mass(hands, new_path(), ANGEL_INK, 1.0);

// What she holds, behind her hands.
let objects = new_canvas().keep_bare(hands, NZ);
objects.add(engraving::shade(paper.copy().append(curl), 2.6, #{ angle: [1.1], roughness: 0.5, lit: vec2(0, -200) }).erase_inside(roller.copy().append(ut::rect(SC0.x + 24, 820, SC1.x - 24, 1080)), NZ), inks::fine(ANGEL_TEAL, 0.7));
objects.add(paper.copy().erase_inside(roller.copy().append(curl), NZ), inks::detail(ANGEL_INK, 1.0));
objects.add(engraving::mass(curl, curl_lip.copy(), ANGEL_INDIGO, 1.2));
objects.add(curl, inks::detail(ANGEL_INK, 1.0));
objects.add(engraving::shade(roller, 2.0, #{ angle: [0.3], roughness: 0.4, lit: vec2(0, -20) }), inks::fine(ANGEL_TEAL, 0.8));
objects.add(roller.copy(), inks::detail(ANGEL_INK, 1.0));
objects.add(message);
objects.add(engraving::shade(censer, 2.0, #{ angle: [0.6], roughness: 0.4, lit: vec2(-20, -30) }).erase_inside(piercings.copy(), NZ), inks::fine(ANGEL_TEAL, 0.8));
objects.add(engraving::mass(piercings, new_path(), ANGEL_INK, 0.8));
objects.add(censer_bands, inks::fine(ANGEL_INK, 1.0));
objects.add(censer, inks::detail(ANGEL_INK, 1.1));

leaf.figures.add(night).add(back).add(glory).add(angel).add(objects).add(her_hands);
journal_entry.add(ut::page(leaf));
