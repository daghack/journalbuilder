// The lid of the deck's box: the black moon over her bier. A black sun in
// a corona of pale flame, smoke going up off it and a ring in it like a
// pupil; under it the drowned town on the black water, and the bier with
// her laid on it in her shroud. On the bier's face her riddle, and under
// it, cut in red, who killed her (vigenere_cipher, keyed by the riddle's
// answers: where she lies, what killed her, whom she sang for, the last
// words of the gate's, the herald's and justice's truths). Pinned to the
// lid, the note of whoever found it.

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
seed(1201);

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
	let along = [];
	for j in 0..=6 { along.push(base + way * (len * 0.8 * j / 6.0) + vec2(0, -0.32 * side) * (len * 0.8 * (j / 6.0) * (j / 6.0)) + vec2(-way.y, way.x) * (0.22 * len * ((j / 6.0) * 2.6 + k * 0.7).sin() * (j / 6.0))); }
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
	let along = [];
	for i in 0..=8 {
		let t = i / 8.0 * 0.85;
		along.push(base + way * (len * t) + lift * (len * t * t) + vec2(-way.y, way.x) * (0.16 * len * ((t * 2.6 + (k + 3) * 0.7).sin() * t)));
	}
	flame_lines.append(new_polyline(along));
	flame_lines.append(new_polyline(shapes::offset(along, 5.0)));
}
// Smoke off its top: long thin wisps going up, parting and curling.
let wisps = new_path();
for k in 0..7 {
	let x0 = C.x - 70.0 + k * 23.0;
	let pts = [];
	for j in 0..=24 {
		let t = j / 24.0;
		let y = C.y - R * 0.86 - t * (C.y - B.py0 - R * 0.6);
		let x = x0 + (40.0 + k * 9.0) * (t * (3.0 + k * 0.4) + k).sin() * t + (k - 3.0) * 38.0 * t * t;
		pts.push(vec2(x, y));
	}
	wisps.append(shapes::sliver(pts, 6.0 - k * 0.4));
}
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
let stars = ut::star_holes(sky, new_path().append(new_circle(C, R + 260)).append(note_box.copy()), 70, 7);
let bare = new_path().append(new_circle(C, R + 14.0)).append(tongues.copy()).append(wisps.copy()).append(lozenge.copy()).append(stars).append(note_box.copy());
let night = ut::glow_rings(sky, bare, C, R + 10.0, 1060.0, 3.1, [0.7, 1.1, 1.6, 2.2, 2.7], #{ seed: 3 });

let moon = new_canvas();
let pupil = shapes::ring(pupil_at, 13.0, 21.0);
let inside_stars = new_path();
for k in 0..16 {
	let p = C + shapes::polar(2.0 * PI() * chance::of(3, k, 1)) * (R * 0.85 * chance::of(3, k, 2).sqrt());
	if (p - pupil_at).length() > 34.0 { inside_stars.append(new_circle(p, if k % 5 == 0 { 1.8 } else { 1.0 })); }
}
engraving::mass(moon, disc, new_path().append(pupil.copy()).append(inside_stars), INK, 1.1);
moon.add(pupil, inks::fine(SEA, 0.8));
moon.add(flame_lines.erase_inside(note_box), inks::fine(SEA, 0.7));
moon.add(tongues.copy().erase_inside(disc).erase_inside(note_box), inks::fine(TEAL, 0.6));
moon.add(new_circle(C, R + 14.0), inks::fine(TEAL, 0.7));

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
let bands = new_path();
for k in 0..38 {
	let x = 268.0 + k * 17.6 + 5.0 * (k * 1.3).sin();
	bands.append(new_polyline([vec2(x - 10, T + 6), vec2(x, T - 36), vec2(x + 12, T - 84)]));
}
bands.erase_outside(body);
// Her scarf, red: wound once round her throat, its end over the slab's
// edge and hanging down its face.
let wrap = shapes::shape(shapes::loop_curve([vec2(338, T - 56), vec2(356, T - 48), vec2(362, T - 34), vec2(350, T - 30), vec2(336, T - 40)], 6));
let tail = shapes::shape(shapes::tube([vec2(352, T - 36), vec2(366, T - 8), vec2(374, FRONT + 4), vec2(384, FRONT + 40), vec2(380, FRONT + 76)], [10.0, 12.0, 12.0, 14.0, 16.0]));
let fringe = new_path();
for k in 0..5 { let f = vec2(372 + k * 4.0, FRONT + 82); fringe.append(new_line(f, f + vec2(1.0 + k * 0.6, 16))); }
let scarf = new_path().append(wrap).append(tail);
let bier_shape = new_path().append(slab_top.copy()).append(slab_front.copy()).append(body.copy()).append(plinth.copy());

let stone = new_canvas();
stone.add(slab_front.hatch(2.2, #{ angle: [0.0], roughness: 0.5 }).erase_inside(field).erase_inside(scarf), inks::fine(INK, 1.1));
stone.add(slab_front.hatch(3.0, #{ angle: [0.9], roughness: 0.6 }).erase_inside(field).erase_inside(scarf), inks::fine(ut::indigo(), 0.9));
stone.add(field.hatch(3.4, #{ angle: [0.0], roughness: 0.5 }).erase_inside(scarf), inks::fine(ut::teal(), 0.45));
stone.add(engraving::shade(slab_top, 2.0, #{ angle: [0.0], roughness: 0.4 }).erase_inside(body).erase_inside(scarf), inks::fine(INK, 0.7));
engraving::mass(stone, plinth, new_path(), INK, 1.4);
stone.add(slab_top.copy().erase_inside(body), inks::contour(INK, 1.3));
stone.add(slab_front.copy().erase_inside(scarf), inks::contour(INK, 1.5));
stone.add(field, inks::detail(INK, 1.0));
stone.add(engraving::shade(body, 2.6, #{ angle: [0.15], roughness: 0.5, lit: vec2(0, -16) }).erase_inside(scarf), inks::fine(TEAL, 0.7));
stone.add(body, inks::contour(INK, 1.3));
stone.add(bands, inks::fine(TEAL, 0.8));
engraving::mass(stone, scarf, new_path(), BLOOD, 1.2);
stone.add(fringe, inks::detail(BLOOD, 1.2));
// Her riddle, and under it what she cut in red.
stone.add(ut::spaced(story::riddle(), vec2(600, FRONT + 50), leaves::figures_hand(19.0, INK), 2.0));
let half = carved.len() / 2;
stone.add(ut::spaced(carved.sub_string(0, half + 1), vec2(600, FRONT + 104), leaves::figures_hand(30.0, BLOOD), 4.0));
stone.add(ut::spaced(carved.sub_string(half + 1), vec2(600, FRONT + 148), leaves::figures_hand(30.0, BLOOD), 4.0));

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
engraving::black_water(sea_ink, water, glints.append(bier_shape.copy()), INK, #{ gap: 2.5, seed: 5 });
let town_ink = new_canvas();
engraving::mass(town_ink, town, new_path(), INK, 1.2);

// The ground under the bier, black to the frame.
let ground = shapes::closed([vec2(B.px0, FOOT + 22), vec2(B.px1, FOOT + 22), vec2(B.px1, B.py1), vec2(B.px0, B.py1)]);
let ground_ink = new_canvas();
engraving::mass(ground_ink, ground, plinth.copy(), INK, 1.3);

// ---- the note pinned to the lid ----

let note = new_canvas();
note.add(note_box, inks::detail(INK, 1.0));
note.add(write_block("Nine cards and the lid of their box, dredged up in her oilcloth the morning after the black moon. She read the cards for the harbour; at the last, I think, they read her. It is all in them, if they are read together.", note_at + vec2(-150, -74), 300, leaves::note_hand(21.0, INK)).canvas.rotate_around(note_at, -0.045));
note.add(new_circle(note_at + vec2(-140, -80).rotated(-0.045), 4.0), inks::contour(BLOOD, 1.6));

leaf.figures.add(night).add(town_ink).add(moon).add(sea_ink).add(ground_ink).add(stone).add(note);
journal_entry.add(ut::page(leaf));
