// The Black Door: a sleeper's night-book of the black door without a knob
// that stands on the heath beneath the watching stars, the glasses that
// show it, and what knocks. The accounts and the secrets are placeholders
// for your own.
//
// Once a journal of 5 entries (door_title, door_heath, door_glass,
// door_chamber, door_threshold), now one: a section for each, each starting
// from its own seed, its constants carrying its name (DOOR_TITLE_INK).

import "lib/inks" as inks;
import "lib/chance" as chance;
import "lib/shapes" as shapes;
import "lib/leaves" as leaves;
import "lib/engraving" as engraving;
import "lib/gothic" as gothic;
import "lib/nocturne" as nb;
import "lib/plates" as plates;

// ==== door_title ====

// The title: the night-book's frontispiece. A looking-glass in a carved
// frame, crested with a star that watches; in the glass the heath at
// night, the black door on it with the light under it, the three that
// wander stood in their line over it at last, and behind whoever looks,
// standing close, something with no face. The title over it in
// blackletter, whose book it is under it, and her account walls the leaf.

seed(2001);

const DOOR_TITLE_INK = nb::ink();
const DOOR_TITLE_COLD = nb::cold();
const DOOR_TITLE_SEPIA = nb::sepia();


let leaf = nb::leaf("title", 21, #{ stains: 2, foxing: 130 });
let C = 600.0;
let G = vec2(C, 838);
let RX = 300.0;
let RY = 390.0;
let frame = gothic::looking_glass(G, RX, RY, DOOR_TITLE_INK, #{ seed: 11, width: 56.0 });
let glass = frame.glass;

// ---- what the glass shows ----

let HORIZON = 972.0;
let FOOT = 1062.0;
let DOOR = [vec2(C - 34, FOOT - 150), vec2(C + 34, FOOT)];

// Behind the one who looks: tall, close, faceless, its head bowed to the
// shoulder that's looked over.
let head = shapes::shape(shapes::ellipse_points(vec2(770, 930), 36, 60, 48)).rotate_around(vec2(774, 934), -0.34);
let body = shapes::closed(shapes::curve([vec2(640, 1260), vec2(662, 1134), vec2(700, 1074), vec2(752, 1050), vec2(770, 1002), vec2(792, 998), vec2(802, 1048), vec2(868, 1074), vec2(930, 1124), vec2(958, 1260)], 8));
let it = new_path().append(head).append(body);

let scene = new_canvas();
// The sky engraved, darker low, bare round every star.
let stars = [
	[392, 560, 20, "lashed"], [818, 548, 22, "lashed"], [726, 470, 13, "lashed"], [360, 790, 13, "lashed"], [868, 760, 12, "lashed"],
	[480, 476, 10, "needle"], [520, 730, 8, "needle"], [700, 640, 11, "spiral"], [430, 900, 8, "needle"], [880, 890, 8, "weeping"],
	[620, 448, 7, "needle"], [330, 680, 7, "needle"],
];
// The three that wander, in one line over the door: the night it opens.
let wanderers = [[C, 860, 15, "lashed"], [C, 760, 13, "lashed"], [C, 654, 14, "lashed"]];
let glare = new_path();
let lights = new_canvas();
for (s, k) in stars + wanderers {
	let at = vec2(s[0], s[1]);
	lights.add(gothic::watcher(at, s[2] * 1.0, 80 + k * 7, DOOR_TITLE_INK, #{ kind: s[3], reach: if s[3] == "lashed" { 1.9 } else { 2.6 } }));
	glare.append(new_circle(at, s[2] * 2.6));
}
for k in 0..40 {
	let at = vec2(310 + 580 * chance::of(21, k, 1), 450 + (HORIZON - 480) * chance::of(21, k, 2));
	let r = 1.4 + 2.6 * (chance::of(21, k, 3) ** 2.0);
	let near = false;
	for s in stars + wanderers { if (at - vec2(s[0], s[1])).length() < s[2] * 3.0 { near = true; } }
	if near { continue; }
	lights.add(new_circle(at, r * 0.5), inks::fill(DOOR_TITLE_INK, 1.0));
	glare.append(new_circle(at, r * 2.0));
}
let sky = new_path();
let y = 440.0;
while y < HORIZON + 30.0 {
	let pts = (0..=30).map(|j| {
		let x = 290.0 + 620.0 * j / 30.0;
		vec2(x, y + 1.4 * (x * 0.013 + y * 0.07).sin())
	});
	sky.append(new_polyline(pts));
	y += if y < 820.0 { 6.0 } else { 4.6 };
}
let hills = (0..=20).map(|j| {
	let x = 280.0 + 640.0 * j / 20.0;
	vec2(x, HORIZON - 12.0 * (x * 0.009 + 0.4).sin() - 6.0 * (x * 0.023).sin() + if (x - C).abs() < 120.0 { 8.0 } else { 0.0 })
});
let land = shapes::shape(hills + [vec2(920, 1260), vec2(280, 1260)]);
let spill = shapes::shape([vec2(DOOR[0].x, FOOT), vec2(DOOR[1].x, FOOT), vec2(C + 150, 1260), vec2(C - 150, 1260)]);
let door_box = new_rectangle(vec2(C, FOOT - 84), 110, 190);
// The heath, seen in the glass, behind the stars, the door and what
// stands there.
let in_glass = |p| p.erase_outside(glass);
let heath = new_canvas().keep_bare(glare).keep_bare(door_box).keep_bare(it, #{ fill_rule: "nonzero" });
heath.add(in_glass.call(sky.erase_inside(land)), inks::fine(DOOR_TITLE_SEPIA, 0.8));
heath.add(in_glass.call(land.hatch(3.6, #{ angle: [0.06], roughness: 1.2 }).erase_inside(spill)), inks::detail(DOOR_TITLE_INK, 0.7));
heath.add(in_glass.call(land.hatch(4.2, #{ angle: [2.5], roughness: 1.2 }).erase_inside(spill)), inks::fine(DOOR_TITLE_INK, 0.7));
heath.add(in_glass.call(new_polyline(hills)), inks::contour(DOOR_TITLE_INK, 1.4));
let rays = new_path().append((0..7).map(|j| {
	let f = j / 6.0;
	new_line(vec2(DOOR[0].x + 68.0 * f, FOOT + 6), vec2(C - 140 + 280 * f, 1250))
}));
heath.add(in_glass.call(rays), inks::fine(DOOR_TITLE_SEPIA, 0.8));
let tufts = new_path();
for k in 0..90 {
	let f = chance::of(22, k, 1);
	let at = vec2(290 + 620 * chance::of(22, k, 2), HORIZON + 14 + 260 * f * f);
	let h = 4.0 + 14.0 * f;
	if (at.x - C).abs() < 60.0 + 90.0 * f { continue; }
	for j in [-1.0, 0.0, 1.0] { tufts.append(new_line(at, at + vec2(j * h * 0.35, -h))); }
}
heath.add(in_glass.call(tufts), inks::detail(DOOR_TITLE_INK, 0.9));
scene.add(heath);
// The door itself, black, no knob, in its stones; light under it.
let stones = new_path();
stones.append(new_rectangle(vec2(C, DOOR[0].y - 9), 104, 18));
for side in [-1.0, 1.0] { stones.append(new_rectangle(vec2(C + side * 43, (DOOR[0].y + FOOT) / 2.0), 18, 150)); }
scene.add(stones, inks::contour(DOOR_TITLE_INK, 1.4));
scene.add(stones.hatch(2.6, #{ angle: [1.0] }), inks::detail(DOOR_TITLE_INK, 0.7));
let gap = shapes::sliver([vec2(DOOR[0].x + 2, FOOT - 5), vec2(C, FOOT - 6), vec2(DOOR[1].x - 2, FOOT - 5)], 4.0);
scene.add(engraving::mass(shapes::closed([DOOR[0], vec2(DOOR[1].x, DOOR[0].y), DOOR[1], vec2(DOOR[0].x, DOOR[1].y)]), gap, DOOR_TITLE_INK, 1.5));
// And what stands behind, in solid ink, the glass's sheen over all.
scene.add(engraving::mass(it.erase_outside(glass), new_path(), DOOR_TITLE_INK, 1.6));
leaf.figures.add(scene);
leaf.figures.add(lights);
leaf.figures.add(gothic::glints(glass, G, RX * 0.9, DOOR_TITLE_SEPIA));
leaves::place(leaf, frame.canvas, 12);
leaf.avoid.add_region(frame.outer, #{ margin: 12 });

// ---- the title ----

let words = new_canvas();
for line in [["THE", 98.0, 44.0], ["BLACK DOOR", 184.0, 96.0]] {
	let written = write_line(line[0], vec2(0, 0), leaves::title_hand(line[2], DOOR_TITLE_INK));
	let b = written.bounds();
	words.add(written.translate_by(vec2(C, line[1]) - b.center));
	leaves::clear(leaf, new_rectangle(vec2(C, line[1]), b.max.x - b.min.x + 30, b.max.y - b.min.y + 20), 6);
}
leaf.figures.add(words);

// ---- whose book ----

leaves::jot(leaf, "Her night-book: the dream, from the equinox, and what came of it.", vec2(96, 1404), 1010, #{ size: 29 });
leaves::jot(leaf, "Do not wake me if I walk.", vec2(410, 1462), 520, #{ size: 32, ink: DOOR_TITLE_COLD, turn: -0.015 });

journal_entry.add(leaves::bind(leaf, content("nights"), #{ size: 20.0 }));

// ==== door_heath ====

// The heath: the dream, every night since the equinox. On the left, the
// black door with no knob, alone in the heather in its frame of grey
// stone, light under it and nothing behind it, and the stars over it,
// which are not stars: they open, and watch. On the right, the three of
// them that wander, which the sleeper could only bear to watch in a
// hand-glass, the same month a year apart (star_alignment,
// star_sightings): the night they stand in one line over the door is the
// key to the knocking.

seed(2101);

const DOOR_HEATH_INK = nb::ink();
const DOOR_HEATH_COLD = nb::cold();
const DOOR_HEATH_SEPIA = nb::sepia();


// ---- the left page: the door ----

let leaf = nb::leaf("door", 71, #{ stains: 1, foxing: 110 });
let C = 600.0;
let HORIZON = 1120.0;
let FOOT = 1190.0;
let DOOR = [vec2(452, 640), vec2(748, FOOT)];

// The notes first: what's drawn keeps out of them.
let said = leaves::note("The heath, every night since the equinox. Nothing behind it but more heath.", vec2(70, 1430), 440, #{ ink: DOOR_HEATH_INK, size: 28, turn: -0.01 });
let warned = leaves::note("Three of them wander. The night they stand in one line over it, it opens.", vec2(690, 1430), 440, #{ size: 28, ink: DOOR_HEATH_COLD, turn: 0.01 });
let notes = new_path().append(said.hole).append(warned.hole);

// The stars that watch: eyes in lashes, and among them needles, a spiral
// or two, one that weeps. [x, y, radius, kind]
let stars = [
	[150, 170, 30, "lashed"], [330, 110, 18, "lashed"], [870, 150, 34, "lashed"], [1050, 260, 22, "lashed"],
	[230, 420, 22, "lashed"], [990, 470, 26, "lashed"], [120, 700, 16, "lashed"], [1080, 760, 18, "lashed"],
	[400, 300, 12, "needle"], [760, 380, 14, "spiral"], [300, 640, 13, "needle"], [880, 640, 12, "weeping"],
	[470, 520, 10, "needle"], [1100, 980, 12, "needle"], [90, 960, 11, "needle"], [780, 90, 10, "needle"],
];
// The three that wander, nearly in a line over the door.
let wanderers = [[574, 470, 24, "lashed"], [632, 300, 20, "lashed"], [588, 150, 22, "lashed"]];
let glare = new_path();
let sky_ink = new_canvas();
for (s, k) in stars + wanderers {
	let at = vec2(s[0], s[1]);
	sky_ink.add(gothic::watcher(at, s[2] * 1.0, 40 + k * 3, DOOR_HEATH_INK, #{ kind: s[3], reach: if s[3] == "lashed" { 1.9 } else { 2.6 } }));
	glare.append(new_circle(at, s[2] * 2.7));
}
// Glints too small to look back: the rest of the sky.
for k in 0..90 {
	let at = vec2(60 + 1080 * chance::of(71, k, 1), 70 + (HORIZON - 120) * (chance::of(71, k, 2) ** 1.3));
	let r = 1.5 + 4.0 * (chance::of(71, k, 3) ** 3.0);
	let near = false;
	for s in stars + wanderers { if (at - vec2(s[0], s[1])).length() < s[2] * 3.0 { near = true; } }
	if near || (at.x > 380 && at.x < 820 && at.y > 560) { continue; }
	let rays = new_path().append((0..4).map(|j| {
		let a = PI() * j / 2.0 + 0.3 * chance::of(71, k, 4);
		new_line(at, at + shapes::polar(a) * r * 2.6)
	}));
	sky_ink.add(rays, inks::fine(DOOR_HEATH_INK, 0.6));
	sky_ink.add(new_circle(at, r * 0.4), inks::fill(DOOR_HEATH_INK, 1.0));
	glare.append(new_circle(at, r * 2.2));
}
// Where they'll stand: a line pricked through from the lintel up, in
// pencil.
let pricked = new_path();
let y = 560.0;
while y > 80.0 { pricked.append(new_line(vec2(C + (y - 560) * 0.012, y), vec2(C + (y - 554) * 0.012, y - 8))); y -= 18.0; }
// It, the sky and the heath lie behind the stars, the door and its
// frame, and the notes.
let door_box = new_rectangle((DOOR[0] + DOOR[1]) / 2.0 + vec2(0, -20), 420, 650);
let heath = new_canvas().keep_bare(glare).keep_bare(door_box).keep_bare(notes);
heath.add(pricked, inks::detail(DOOR_HEATH_COLD, 1.2));

// The sky itself, engraved: close lines, a little wavering, darker low.
let sky = new_path();
let y = 64.0;
while y < HORIZON + 30.0 {
	let pts = (0..=40).map(|j| {
		let x = 30.0 + 1140.0 * j / 40.0;
		vec2(x, y + 1.6 * (x * 0.011 + y * 0.07).sin())
	});
	sky.append(new_polyline(pts));
	y += if y < 700.0 { 7.0 } else { 5.5 };
}

// The heath: rolling, and the path worn through the heather to the door.
let hills = (0..=24).map(|j| {
	let x = 20.0 + 1160.0 * j / 24.0;
	vec2(x, HORIZON - 18.0 * (x * 0.006 + 0.8).sin() - 10.0 * (x * 0.017).sin() + if (x - C).abs() < 220.0 { 14.0 } else { 0.0 })
});
let land = shapes::shape(hills + [vec2(1180, 1600), vec2(20, 1600)]);
sky = sky.erase_inside(land);
let path_shape = shapes::shape(shapes::curve([vec2(470, 1600), vec2(520, 1420), vec2(560, 1280), vec2(470, 1200), vec2(440, FOOT + 4)], 8)
	+ shapes::curve([vec2(760, FOOT + 4), vec2(700, 1220), vec2(660, 1300), vec2(700, 1430), vec2(780, 1600)], 8));
// The light under the door, fallen out over the heath.
let spill = shapes::shape([vec2(456, FOOT), vec2(744, FOOT), vec2(900, 1440), vec2(300, 1440)]);
let ground = land.hatch(4.2, #{ angle: [0.08], roughness: 1.6 }).erase_inside(path_shape).erase_inside(spill);
// The path's dust, lightly, but not where the light lies.
let dust = path_shape.hatch(6.0, #{ angle: [0.08], roughness: 1.2 }).erase_inside(spill);
let darker = land.hatch(4.6, #{ angle: [2.5], roughness: 1.4 }).erase_inside(path_shape).erase_inside(spill);
heath.add(sky, inks::fine(DOOR_HEATH_SEPIA, 0.8));
heath.add(ground, inks::detail(DOOR_HEATH_INK, 0.7));
heath.add(darker, inks::fine(DOOR_HEATH_INK, 0.7));
heath.add(new_polyline(hills), inks::contour(DOOR_HEATH_INK, 1.6));
// Heather: little tufts struck up, thick near, thin far.
let tufts = new_path();
for k in 0..240 {
	let f = chance::of(72, k, 1);
	let at = vec2(30 + 1140 * chance::of(72, k, 2), HORIZON + 20 + 440 * f * f);
	let h = 6.0 + 22.0 * f;
	if path_shape.bounds().min.y < at.y && (at.x - C).abs() < 160.0 + 120.0 * f { continue; }
	for j in [-1.0, 0.0, 1.0] {
		tufts.append(new_line(at, at + vec2(j * h * 0.35 + 2.0 * chance::either_way(72, k, 3), -h)));
	}
}
heath.add(tufts, inks::detail(DOOR_HEATH_INK, 1.0));
leaf.figures.add(heath);
// Before the door's foot, the path: its dust, its stones, the light's
// rays.
let scene = new_canvas().keep_bare(notes);
scene.add(dust, inks::fine(DOOR_HEATH_SEPIA, 0.7));
// Stones along the path.
let stones = new_path().append((0..16).map(|k| {
	let f = k / 16.0;
	let side = if k % 2 == 0 { -1.0 } else { 1.0 };
	let at = vec2(C + side * (70 + 150 * f) + 20 * chance::either_way(73, k, 1) - 20.0 * f, FOOT + 30 + 380 * f * f);
	new_ellipse(at, 6 + 14 * f, 3 + 7 * f)
}));
scene.add(stones, inks::contour(DOOR_HEATH_INK, 1.3));
// The light's rays on the ground.
let rays = new_path().append((0..9).map(|j| {
	let f = j / 8.0;
	new_line(vec2(470 + 260 * f, FOOT + 8), vec2(330 + 540 * f, 1420))
}));
scene.add(rays, inks::fine(DOOR_HEATH_SEPIA, 0.8));
leaf.figures.add(scene);
leaf.figures.add(sky_ink);

// The frame: grey stone, laid in blocks, a lintel across.
let frame = new_canvas();
let blocks = new_path();
let shade = new_path();
for side in [-1.0, 1.0] {
	let x0 = if side < 0.0 { DOOR[0].x - 44 } else { DOOR[1].x };
	let y = FOOT;
	let k = 0;
	while y > 640.0 {
		let h = if k % 2 == 0 { 92.0 } else { 70.0 };
		let w = if k % 2 == 0 { 44.0 } else { 58.0 };
		let x = if side < 0.0 { x0 + 44 - w } else { x0 };
		let block = new_rectangle(vec2(x + w / 2.0, y - h / 2.0), w, h);
		blocks.append(block);
		if side > 0.0 { shade.append(block.hatch(3.5, #{ angle: [0.9], roughness: 0.8 })); }
		y -= h;
		k += 1;
	}
}
let lintel = new_rectangle(vec2(C, 610), 420, 60);
blocks.append(lintel);
shade.append(shapes::shape([vec2(390, 640), vec2(810, 640), vec2(810, 626), vec2(390, 632)]).hatch(2.5, #{ angle: [0.0] }));
frame.add(blocks, inks::contour(DOOR_HEATH_INK, 1.6)).add(shade, inks::detail(DOOR_HEATH_INK, 0.8));
// Cracks and wear on the stone.
frame.add(new_polyline([vec2(560, 582), vec2(572, 600), vec2(566, 618), vec2(578, 638)]), inks::detail(DOOR_HEATH_INK, 1.0));
frame.add(new_polyline([vec2(420, 900), vec2(430, 912), vec2(426, 930)]), inks::detail(DOOR_HEATH_INK, 1.0));

// The door: black, with no knob, no keyhole, no hinge: its panels just
// there in the dark, and the light under it.
let door = shapes::closed([DOOR[0], vec2(DOOR[1].x, DOOR[0].y), DOOR[1], vec2(DOOR[0].x, DOOR[1].y)]);
let bare = new_path();
for col in [0, 1] {
	for row in [0, 1, 2] {
		let x0 = 478.0 + col * 140.0;
		let y0 = 668.0 + row * 168.0;
		let w = 104.0;
		let h = 136.0;
		for edge in [[x0, y0, w, 2.4], [x0, y0 + h, w, 2.4]] { bare.append(new_rectangle(vec2(edge[0] + edge[2] / 2.0, edge[1]), edge[2], edge[3])); }
		bare.append(new_rectangle(vec2(x0, y0 + h / 2.0), 2.4, h));
		bare.append(new_rectangle(vec2(x0 + w, y0 + h / 2.0), 2.4, h));
	}
}
bare.append(new_rectangle(vec2(C, FOOT - 6), DOOR[1].x - DOOR[0].x - 4, 12));
frame.add(engraving::mass(door, bare, DOOR_HEATH_INK, 2.0));
frame.add(new_line(DOOR[0] + vec2(0, 0), vec2(DOOR[0].x, FOOT)), inks::contour(DOOR_HEATH_INK, 2.0));
leaf.figures.add(frame);

// The sleeper, from behind, on the path, in her nightgown, her hair down.
let her = new_canvas();
let F = vec2(604, 1540);
let H = 330.0;
let at = |x, y| F + vec2(x, y) * H;
let gown = shapes::closed(shapes::curve([at.call(-0.09, -0.78), at.call(-0.12, -0.6), at.call(-0.13, -0.3), at.call(-0.18, -0.02), at.call(-0.1, 0.0), at.call(-0.04, -0.01), at.call(0.03, 0.01), at.call(0.11, -0.01), at.call(0.17, -0.02), at.call(0.12, -0.32), at.call(0.11, -0.6), at.call(0.09, -0.78)], 6));
her.add(gown, inks::contour(DOOR_HEATH_INK, 1.8));
her.add(engraving::shade(gown, 3.0, #{ angle: [1.3], roughness: 0.6, lit: vec2(-22, 0) }), inks::detail(DOOR_HEATH_INK, 0.8));
let folds = new_path().append([-0.07, -0.01, 0.06, 0.12].map(|x| new_curve([at.call(x * 0.6, -0.5), at.call(x * 0.85, -0.25), at.call(x, -0.02)])));
her.add(folds, inks::detail(DOOR_HEATH_INK, 0.9));
// Her arms, hanging, and her hair down her back.
for side in [-1.0, 1.0] {
	her.add(new_tube([at.call(side * 0.1, -0.76), at.call(side * 0.15, -0.6), at.call(side * 0.155, -0.44), at.call(side * 0.15, -0.4)], [12.0, 10.0, 8.0, 6.0]), inks::contour(DOOR_HEATH_INK, 1.5));
}
let hair = shapes::closed(shapes::curve([at.call(-0.06, -0.9), at.call(-0.07, -0.84), at.call(-0.1, -0.7), at.call(-0.08, -0.56), at.call(-0.03, -0.5), at.call(0.02, -0.52), at.call(0.07, -0.54), at.call(0.09, -0.7), at.call(0.07, -0.84), at.call(0.05, -0.92), at.call(0.0, -0.95)], 6));
her.add(engraving::dark(hair, DOOR_HEATH_INK, 1.6));
leaves::place(leaf, her, 6);

leaf.figures.add(said.canvas).add(warned.canvas);
journal_entry.add(leaves::bind(leaf, ""));

// ---- the right page: the watchers ----

let leaf = nb::leaf("watchers", 73, #{ foxing: 130 });

// Two sightings of the three, the same month a year apart: the month
// they'll stand in one line over the door is the secret (chains/door_heath).
let seen = chain("door_heath").run().get("watch.sightings");
let plates_of = |k, editor| illustration("star_sightings", #{ size: 390.0, seed: 4, splatter: 0, editor: editor, ink: DOOR_HEATH_INK, blood: DOOR_HEATH_COLD }).run(#{ sightings: seen })[k];

// A hand-glass, the plate in its glass, its handle turned.
let hand_glass = |centre, plate, way| {
	let g = gothic::looking_glass(centre, 292.0, 292.0, DOOR_HEATH_INK, #{ crest: false, drop: false, width: 44.0 });
	let c = new_canvas();
	let dir = shapes::polar(way);
	let across = vec2(-dir.y, dir.x);
	let start = centre + dir * 332;
	let pts = [];
	let widths = [];
	for p in [[-6, 60], [14, 30], [30, 44], [52, 26], [100, 22], [150, 28], [172, 40], [190, 24], [212, 46], [236, 20]] {
		pts.push(start + dir * p[0]);
		widths.push(p[1] * 1.0);
	}
	let handle = new_tube(pts, widths);
	c.add(handle, inks::contour(DOOR_HEATH_INK, 2.0));
	c.add(handle.hatch(3.0, #{ angle: [way + 1.2] }).erase_outside(shapes::shape([start - across * 2, start + dir * 260 - across * 2, start + dir * 260 + across * 30, start + across * 30])), inks::detail(DOOR_HEATH_INK, 0.8));
	for p in [14, 30, 52, 172, 190, 212] {
		let at = start + dir * p;
		c.add(new_line(at - across * 16, at + across * 16), inks::detail(DOOR_HEATH_INK, 1.1));
	}
	c.add(g.canvas);
	c.add(plate.translate_by(centre - vec2(195, 195)));
	c.add(gothic::glints(g.glass, centre, 292.0, DOOR_HEATH_SEPIA));
	c
};
let A = vec2(420, 470);
let B = vec2(780, 1090);
leaves::place(leaf, hand_glass.call(A, plates_of.call(0, "first"), 1.96), 10);
leaves::place(leaf, hand_glass.call(B, plates_of.call(1, "last"), -1.08), 10);

// How each one creeps: its houses in a ring, and the step it takes in a
// year (thirteen months round an orbit of five is three houses on).
for (period, k) in seen.value().periods {
	let at = vec2(100 + k * 125, 1190);
	let step = 13 % period;
	leaf.figures.add(new_circle(at, 42), inks::contour(DOOR_HEATH_INK, 1.4));
	leaf.figures.add(plates::ticks(at, period, 42, 51, 0, 0.0), inks::contour(DOOR_HEATH_INK, 1.5));
	leaf.figures.add(new_polygon(at, 40, period, #{ step: max(step, 1) }), inks::detail(DOOR_HEATH_COLD, 1.3));
	leaf.figures.add(write_line(`${step} of ${period}`, at + vec2(-28, 76), leaves::note_hand(23.0, DOOR_HEATH_COLD)));
	leaves::clear(leaf, new_circle(at + vec2(0, 18), 70), 4);
}

leaves::jot(leaf, "I could not look up at them. I watched them in the hand-glass, the same month, a year apart.", vec2(820, 70), 330, #{ size: 27, turn: 0.01 });
leaves::jot(leaf, "One line, all three, over the door: that night, its year and its month, is the key to the knocking.", vec2(64, 1450), 700, #{ size: 27, ink: DOOR_HEATH_COLD, turn: -0.005 });

journal_entry.add(leaves::bind(leaf, content("nights"), #{ size: 20.0 }));

// ==== door_glass ====

// The glass: the mirrors of the house. On the left, the long gallery's
// six pier glasses, the sleeper before them with a candle and in none of
// them, each glass holding a column of what the glasses said, written as
// a glass writes, backwards (columnar_transposition): the columns one after
// another in their key letters' order, a glass to each. One of them shows
// the door. On the right, the round convex glass over the stair, a
// girandole crested with a watcher, and in it, backwards and bowed, the
// way in to the eye (circular_maze_lock): what it says is the key word
// the six answer to.

seed(2201);

const DOOR_GLASS_INK = nb::ink();
const DOOR_GLASS_COLD = nb::cold();
const DOOR_GLASS_SEPIA = nb::sepia();


// ---- the secrets (chains/door_glass) ----

let puzzle = chain("door_glass");
let secrets = puzzle.run();
let solved = puzzle.unlock(secrets);
let word = solved.get("gallery.key");
let text = solved.get("gallery.plain_text");
let cut = secrets.get("gallery.cipher_text").value();
// The cipher text is the columns one after another, in their key letters'
// order: a glass to each.
let key = word.value();
let order = (0..(key.len())).map(|c| c);
for a in 1..order.len() {
	let c = order[a];
	let b = a;
	while b > 0 && key[order[b - 1]] > key[c] { order[b] = order[b - 1]; b -= 1; }
	order[b] = c;
}
let groups = [];
let from = 0;
for c in order {
	let n = (text.value().len() - c + key.len() - 1) / key.len();
	groups.push(cut.extract(from, n));
	from += n;
}

let maze = secrets.get("round.maze").value();

// ---- the left page: the gallery ----

let leaf = nb::leaf("gallery", 81, #{ foxing: 120, stains: 2 });
let C = 600.0;
let GX = |k| C + (k - 2.5) * 180.0;
let TOP = 340.0;
let BOTTOM = 940.0;
let GW = 104.0;
let DADO = 1000.0;
let FLOOR = 1150.0;
let letters = symbol_set("letters", #{ color: DOOR_GLASS_COLD, size: 48.0 });

// A pier glass's shape: upright sides and a round head, `grow` out from
// the glass itself.
let pier = |x, grow| {
	let half = GW / 2.0 + grow;
	shapes::shape([vec2(x - half, BOTTOM + grow)] + shapes::arc_points(vec2(x, TOP), half, PI(), 2.0 * PI(), 24) + [vec2(x + half, BOTTOM + grow)])
};
let frames = new_path().append((0..6).map(|k| pier.call(GX.call(k), 24.0)));

// The sleeper, from behind, her candle held up beside her.
let her = new_canvas();
let F = vec2(C, 1572);
let H = 560.0;
let at = |x, y| F + vec2(x, y) * H;
let gown = shapes::closed(shapes::curve([at.call(-0.09, -0.78), at.call(-0.12, -0.6), at.call(-0.13, -0.3), at.call(-0.18, -0.02), at.call(-0.1, 0.0), at.call(-0.04, -0.01), at.call(0.03, 0.01), at.call(0.11, -0.01), at.call(0.17, -0.02), at.call(0.12, -0.32), at.call(0.11, -0.6), at.call(0.09, -0.78)], 6));
let arm = new_tube([at.call(0.09, -0.76), at.call(0.16, -0.68), at.call(0.2, -0.74), at.call(0.215, -0.82)], [15.0, 12.0, 11.0, 10.0]);
let hang = new_tube([at.call(-0.1, -0.76), at.call(-0.15, -0.6), at.call(-0.155, -0.44), at.call(-0.15, -0.4)], [15.0, 12.0, 10.0, 8.0]);
let hair_pts = [[0.0, -0.95], [0.04, -0.93], [0.055, -0.87], [0.05, -0.81], [0.07, -0.76], [0.08, -0.68], [0.072, -0.6], [0.05, -0.565], [0.032, -0.6], [0.012, -0.555], [-0.01, -0.6], [-0.03, -0.56], [-0.05, -0.6], [-0.07, -0.62], [-0.08, -0.7], [-0.07, -0.77], [-0.05, -0.82], [-0.055, -0.88], [-0.04, -0.93]].map(|p| at.call(p[0], p[1]));
let hair = shapes::closed(shapes::loop_curve(hair_pts, 4));
// Behind her: the candle's light, and her other arm.
let hand = at.call(0.215, -0.83);
let glow = new_path().append((0..20).map(|j| {
	let a = 2.0 * PI() * j / 20.0;
	let way = shapes::polar(a);
	new_line(hand + vec2(0, -82) + way * 46, hand + vec2(0, -82) + way * (70 + 30 * (j % 3)))
}));
her.add(glow, inks::pencil(DOOR_GLASS_SEPIA, 1.0));
her.add(hang, inks::contour(DOOR_GLASS_INK, 1.8));
her.add(gown, inks::contour(DOOR_GLASS_INK, 2.2), #{ covers: new_path().append(gown).append(hair), fill_rule: "nonzero" });
her.add(engraving::shade(gown, 2.6, #{ angle: [1.3], roughness: 0.6, lit: vec2(-40, 0) }), inks::detail(DOOR_GLASS_INK, 1.0));
her.add(engraving::shade(gown, 3.4, #{ angle: [2.6], roughness: 0.6, lit: vec2(-70, 30) }), inks::detail(DOOR_GLASS_INK, 0.8));
her.add(new_curve([at.call(-0.07, -0.74), at.call(0.0, -0.7), at.call(0.075, -0.74)]), inks::detail(DOOR_GLASS_INK, 1.1));
let folds = new_path().append([-0.08, -0.02, 0.04, 0.1].map(|x| new_curve([at.call(x * 0.6, -0.55), at.call(x * 0.85, -0.28), at.call(x, -0.02)])));
her.add(folds, inks::detail(DOOR_GLASS_INK, 1.0));
her.add(arm, inks::contour(DOOR_GLASS_INK, 1.8));
her.add(engraving::dark(hair, DOOR_GLASS_INK, 1.8));
let locks = new_path().append((0..9).map(|j| {
	let x = -0.05 + j * 0.0125;
	new_curve([at.call(x * 1.1, -0.66), at.call(x * 1.2 + 0.003 * (j % 2), -0.6), at.call(x * 1.1 + 0.006 * (j % 3), -0.53 - 0.02 * (j % 4))])
}));
her.add(locks, new_style(new_brush_style(DOOR_GLASS_INK, "Strands", 3.0, #{ min_pressure: 0.4, max_pressure: 0.9, pressure_profile: "taper" }), new_handwriting_style()));
// The candle: a saucer, the stick, the flame.
her.add(new_ellipse(hand + vec2(0, -4), 26, 6), inks::contour(DOOR_GLASS_INK, 1.6));
let stick = shapes::closed([hand + vec2(-7, -6), hand + vec2(-7, -62), hand + vec2(7, -62), hand + vec2(7, -6)]);
her.add(stick, inks::contour(DOOR_GLASS_INK, 1.4));
her.add(new_tube([hand + vec2(5, -60), hand + vec2(8, -46), hand + vec2(7, -36)], [4.0, 4.0, 3.0]), inks::detail(DOOR_GLASS_INK, 1.0));
let lit_flame = new_tube([hand + vec2(0, -64), hand + vec2(1, -76), hand + vec2(-1, -90), hand + vec2(2, -104)], [7.0, 11.0, 7.0, 1.0]);
her.add(lit_flame, inks::contour(DOOR_GLASS_INK, 1.0));
her.add(new_line(hand + vec2(0, -62), hand + vec2(0, -70)), inks::contour(DOOR_GLASS_INK, 2.4));

let silhouette = new_path().append(gown).append(hair).append(arm);

// The room, behind her and the glasses.
let room = new_canvas().keep_bare(silhouette, #{ fill_rule: "nonzero" });
// The cornice, its dentils, and the shadow under it.
for y in [140.0, 150.0, 172.0, 198.0] { room.add(new_line(vec2(30, y), vec2(1170, y)), inks::contour(DOOR_GLASS_INK, if y == 198.0 { 2.0 } else { 1.3 })); }
let dentils = new_path();
let x = 40.0;
while x < 1160.0 { dentils.append(new_rectangle(vec2(x + 5, 185), 10, 22)); x += 18.0; }
room.add(dentils, inks::detail(DOOR_GLASS_INK, 1.0));
room.add(new_rectangle(vec2(C, 206), 1140, 14).hatch(2.6, #{ angle: [0.0] }), inks::fine(DOOR_GLASS_INK, 0.8));
// The paper: stripes, and a sprig between.
let stripes = new_path();
let x = 50.0;
while x < 1160.0 {
	stripes.append(new_line(vec2(x, 214), vec2(x, DADO - 4))).append(new_line(vec2(x + 5, 214), vec2(x + 5, DADO - 4)));
	x += 44.0;
}
let sprigs = new_path();
for row in 0..12 {
	for col in 0..26 {
		let at = vec2(72 + col * 44, 250 + row * 64 + (col % 2) * 32);
		sprigs.append(shapes::shape(shapes::foil_points(at, 5.0, 4, 0.5, 0.0)));
	}
}
room.keep_bare(frames);
room.add(stripes, inks::pencil(DOOR_GLASS_SEPIA, 0.9));
room.add(sprigs, inks::fine(DOOR_GLASS_SEPIA, 0.8));
// The dado and the wainscot under it.
for y in [DADO, DADO + 10.0, DADO + 18.0] { room.add(new_line(vec2(30, y), vec2(1170, y)), inks::contour(DOOR_GLASS_INK, 1.3)); }
for k in 0..6 {
	let x = GX.call(k);
	room.add(new_rectangle(vec2(x, 1075), 146, 82), inks::detail(DOOR_GLASS_INK, 1.1));
	room.add(new_rectangle(vec2(x, 1075), 132, 68), inks::detail(DOOR_GLASS_INK, 0.9));
}
room.add(engraving::mass(shapes::closed([vec2(30, 1122), vec2(1170, 1122), vec2(1170, FLOOR), vec2(30, FLOOR)]), new_path(), DOOR_GLASS_INK, 2.0));
// The floor, its boards running away from the candle into the dark.
let VP = vec2(C, 640);
let boards = new_path().append((-14..30).map(|j| {
	let foot = vec2(-700 + j * 70, 1700);
	let t = (FLOOR - VP.y) / (foot.y - VP.y);
	new_line(VP + (foot - VP) * t, foot)
}));
let joints = new_path().append((0..40).map(|k| {
	let j = (chance::of(81, k, 1) * 42).to_int() - 13;
	let depth = 0.1 + 0.9 * chance::of(81, k, 2);
	let y = FLOOR + (1600 - FLOOR) * depth;
	let x0 = VP.x + (-700 + j * 70 - VP.x) * (y - VP.y) / (1700 - VP.y);
	let x1 = VP.x + (-700 + (j + 1) * 70 - VP.x) * (y - VP.y) / (1700 - VP.y);
	new_line(vec2(x0, y), vec2(x1, y))
}));
let floor = new_rectangle(vec2(C, (FLOOR + 1600) / 2.0), 1200, 1600 - FLOOR);
let cleared_note = leaves::note("Set them under the round glass's word, the least letter first, and read across.", vec2(64, 1250), 400, #{ size: 28, ink: DOOR_GLASS_COLD, turn: 0.01 });
room.keep_bare(cleared_note.hole);
let lit = new_ellipse(vec2(C, 1500), 380, 150);
room.add(boards.erase_outside(floor), inks::detail(DOOR_GLASS_INK, 1.0)).add(joints, inks::detail(DOOR_GLASS_INK, 0.9));
room.add(floor.hatch(4.0, #{ angle: [0.05], roughness: 1.0 }).erase_inside(lit), inks::fine(DOOR_GLASS_INK, 0.8));
room.add(floor.hatch(5.0, #{ angle: [2.6], roughness: 1.0 }).erase_inside(new_ellipse(vec2(C, 1480), 520, 220)), inks::fine(DOOR_GLASS_INK, 0.8));
leaf.figures.add(room);

// The six glasses: their frames, what they show of the gallery (only
// the gallery), and what's written in them.
for (letters_here, k) in groups {
	let x = GX.call(k);
	let g = new_canvas();
	let glass = pier.call(x, 0.0);
	// What's in the glass: the gallery going on, glass in glass, toward a
	// point low down; no one in it.
	let far = vec2(x, 860);
	let echoes = new_path().append((1..5).map(|j| {
		let s = 1.0 - j * 0.19;
		glass.translated(vec2(-far.x, -far.y)).scale_by(vec2(s, s)).translate_by(far)
	}));
	for j in [-2.0, -1.0, 1.0, 2.0] { echoes.append(new_line(far, far + vec2(j * 30, 80))); }
	g.add(echoes.erase_outside(glass), inks::fine(DOOR_GLASS_SEPIA, 0.9));
	g.add(gothic::glints(glass, vec2(x, 640), 300.0, DOOR_GLASS_SEPIA));
	// The frame: carved, three mouldings, shaded on its right.
	g.add(pier.call(x, 24.0), inks::contour(DOOR_GLASS_INK, 2.2));
	g.add(pier.call(x, 17.0), inks::detail(DOOR_GLASS_INK, 1.0));
	g.add(pier.call(x, 10.0), inks::detail(DOOR_GLASS_INK, 1.2));
	g.add(glass, inks::contour(DOOR_GLASS_INK, 1.5));
	let band = pier.call(x, 24.0).hatch(3.0, #{ angle: [0.8], roughness: 0.6 }).erase_inside(pier.call(x, 0.0)).erase_inside(new_rectangle(vec2(x - 40, 600), 120, 1000));
	g.add(band, inks::detail(DOOR_GLASS_INK, 0.8));
	// Its cresting: two scrolls and a flame.
	let crest = vec2(x, TOP - GW / 2.0 - 24.0);
	for side in [-1.0, 1.0] {
		let pts = (0..=20).map(|j| {
			let t = j / 20.0;
			let a = -PI() / 2.0 + side * t * 5.2;
			let r = 18.0 * (1.0 - 0.75 * t);
			crest + vec2(side * 30, -8) + vec2(a.cos() * r * side, a.sin() * r)
		});
		g.add(new_polyline(pts), inks::contour(DOOR_GLASS_INK, 1.4));
	}
	let flame = new_tube([crest + vec2(0, 2), crest + vec2(0, -16), crest + vec2(4, -34), crest + vec2(-2, -50)], [10.0, 16.0, 10.0, 1.0]);
	g.add(flame, inks::contour(DOOR_GLASS_INK, 1.4));
	g.add(flame.hatch(2.6, #{ angle: [0.7] }), inks::detail(DOOR_GLASS_INK, 0.7));
	// What it says, as a glass would write it.
	for (s, j) in letters_here {
		g.add(gothic::reflected(new_canvas().add(write_at(letters.text([s]), vec2(x, 410 + j * 100), #{}))));
	}
	// The fourth shows the door, far down the gallery that isn't there.
	if k == 3 {
		let door = new_canvas();
		door.add(engraving::mass(shapes::closed([vec2(x - 22, 786), vec2(x + 22, 786), vec2(x + 22, 868), vec2(x - 22, 868)]), new_rectangle(vec2(x, 864), 40, 5), DOOR_GLASS_INK, 1.4));
		door.add(new_rectangle(vec2(x, 824), 58, 92), inks::detail(DOOR_GLASS_INK, 1.1));
		g.add(door);
	}
	leaves::place(leaf, g, 6);
}

leaves::place(leaf, her, 8);

leaves::jot(leaf, "The long gallery. Six glasses, and in not one of them was I.", vec2(130, 60), 960, #{ size: 28, turn: -0.004 });
leaf.figures.add(cleared_note.canvas);

journal_entry.add(leaves::bind(leaf, ""));

// ---- the right page: the round glass ----

let leaf = nb::leaf("round", 83, #{ foxing: 140 });
let O = vec2(600, 760);
let R = 330.0;
let glass = new_circle(O, R);

let girandole = new_canvas();
// The glass is convex: dark round its rim, darker to its lower right,
// and what it shows bowed: a window, and the stair going down.
girandole.add(glass.hatch(4.2, #{ angle: [2.4], roughness: 0.8 }).erase_inside(new_circle(O, R - 30)), inks::fine(DOOR_GLASS_INK, 0.8));
girandole.add(glass.hatch(3.6, #{ angle: [0.8], roughness: 0.8 }).erase_inside(new_circle(O + vec2(-44, -44), R)), inks::detail(DOOR_GLASS_INK, 0.8));
let window = new_path().append((0..3).map(|k| {
	let x = -230.0 + k * 54.0;
	new_curve([O + vec2(x, -210 + k * 6), O + vec2(x - 8, -150), O + vec2(x - 14, -90 + k * 4)])
}));
for y in [-214.0, -150.0, -88.0] { window.append(new_curve([O + vec2(-236, y), O + vec2(-200, y - 10), O + vec2(-124, y - 6)])); }
for k in 0..7 {
	let y = 150.0 + k * 22.0;
	window.append(new_curve([O + vec2(-280 + k * 12, y), O + vec2(0, y + 18 - k * 2), O + vec2(280 - k * 12, y)]));
}
girandole.add(window.erase_outside(glass), inks::pencil(DOOR_GLASS_SEPIA, 1.0));
// The way in, as the glass shows it.
let drawn = illustration("circular_maze", #{ size: 600.0, glyph_size: 34.0, editor: "round" }).run(#{
	maze: maze,
	wall_style: #{ style: inks::contour(DOOR_GLASS_INK, 2.4) },
	heart_style: #{ style: inks::contour(DOOR_GLASS_INK, 1.6) },
	symbol_set: symbol_set("letters", #{ color: DOOR_GLASS_COLD, size: 32.0 }),
})[0];
girandole.add(gothic::reflected(drawn.translate_by(O - vec2(300, 300))));
girandole.add(gothic::glints(glass, O, R, DOOR_GLASS_SEPIA));

// The frame: a reed, a dark hollow set with balls, the outer mouldings.
let hollow = new_path().append(shapes::closed(shapes::arc_points(O, R + 62, 0.0, 2.0 * PI(), 140)));
let balls = new_path().append(shapes::closed(shapes::arc_points(O, R + 16, 0.0, 2.0 * PI(), 140)));
let ball_ink = new_path();
for k in 0..32 {
	let a = -PI() / 2.0 + 2.0 * PI() * k / 32.0;
	let at = O + shapes::polar(a) * (R + 39);
	balls.append(new_circle(at, 15));
	ball_ink.append(new_circle(at, 15));
	ball_ink.append(new_circle(at, 15).hatch(2.4, #{ angle: [0.8] }).erase_inside(new_circle(at + vec2(-5, -5), 14)));
}
girandole.add(engraving::mass(hollow, balls, DOOR_GLASS_INK, 2.0));
girandole.add(ball_ink, inks::detail(DOOR_GLASS_INK, 1.0));
for r in [R + 4.0, R + 10.0] { girandole.add(new_circle(O, r), inks::detail(DOOR_GLASS_INK, 1.1)); }
girandole.add(glass, inks::contour(DOOR_GLASS_INK, 1.8));
girandole.add(new_circle(O, R + 70), inks::detail(DOOR_GLASS_INK, 1.2));
girandole.add(new_circle(O, R + 80), inks::contour(DOOR_GLASS_INK, 2.6));
girandole.add(new_circle(O, R + 80).hatch(3.2, #{ angle: [0.8] }).erase_inside(new_circle(O, R + 70)).erase_inside(new_circle(O + vec2(-14, -14), R + 80)), inks::detail(DOOR_GLASS_INK, 0.8));

// The crest: a watcher in a burst of rays, on a plinth, scrolls of
// acanthus either side.
let crown = vec2(C, O.y - R - 156);
let plinth = shapes::closed([crown + vec2(-38, 74), crown + vec2(38, 74), crown + vec2(30, 76 + 22), crown + vec2(-30, 76 + 22)]);
girandole.add(engraving::mass(plinth, new_path(), DOOR_GLASS_INK, 1.8));
let burst = new_path().append((0..32).map(|j| {
	let a = 2.0 * PI() * j / 32.0;
	let len = if j % 2 == 0 { 112.0 } else { 80.0 };
	new_line(crown + shapes::polar(a) * 56, crown + shapes::polar(a) * len)
}));
girandole.add(burst.erase_inside(new_rectangle(crown + vec2(0, 110), 300, 70)), inks::detail(DOOR_GLASS_INK, 1.1));
girandole.add(gothic::watcher(crown, 42.0, 9, DOOR_GLASS_INK, #{ reach: 1.3 }));
for side in [-1.0, 1.0] {
	let leaf_pts = shapes::curve([crown + vec2(side * 34, 94), crown + vec2(side * 90, 96), crown + vec2(side * 150, 60), crown + vec2(side * 170, 10), crown + vec2(side * 150, -24), crown + vec2(side * 118, -14), crown + vec2(side * 120, 14), crown + vec2(side * 140, 12)], 6);
	girandole.add(new_polyline(leaf_pts), inks::contour(DOOR_GLASS_INK, 2.2));
	let under_pts = shapes::curve([crown + vec2(side * 40, 104), crown + vec2(side * 110, 108), crown + vec2(side * 170, 80), crown + vec2(side * 196, 30)], 6);
	girandole.add(new_polyline(under_pts), inks::contour(DOOR_GLASS_INK, 1.6));
	for t in [0.3, 0.5, 0.7] {
		let p = crown + vec2(side * (60 + 120 * t), 100 - 70 * t * t);
		girandole.add(new_line(p, p + vec2(side * 8, -18)), inks::detail(DOOR_GLASS_INK, 1.0));
	}
}
// The drop under it.
let bottom = O + vec2(0, R + 80);
let drop = shapes::closed(shapes::curve([bottom + vec2(-34, -4), bottom + vec2(-26, 30), bottom + vec2(-8, 76), bottom + vec2(0, 110), bottom + vec2(8, 76), bottom + vec2(26, 30), bottom + vec2(34, -4)], 6));
girandole.add(drop, inks::contour(DOOR_GLASS_INK, 1.8));
girandole.add(drop.hatch(3.2, #{ angle: [0.9] }).erase_inside(new_circle(bottom + vec2(-10, 26), 20)), inks::detail(DOOR_GLASS_INK, 0.8));
for y in [16.0, 40.0] { girandole.add(new_line(bottom + vec2(-28, y), bottom + vec2(28, y)), inks::detail(DOOR_GLASS_INK, 1.0)); }
leaves::place(leaf, girandole, 12);

// The candle arms, curling out from under it, their candles lit.
for side in [-1.0, 1.0] {
	let arm = new_canvas();
	let a = PI() / 2.0 - side * 0.95;
	let start = O + shapes::polar(a) * (R + 76);
	let cup = vec2(C + side * 470, 1000);
	let pts = [start, start + vec2(side * 40, 40), cup + vec2(-side * 60, 40), cup + vec2(-side * 10, 24), cup + vec2(0, 10)];
	let limb = new_tube(pts, [16.0, 13.0, 11.0, 10.0, 14.0]);
	arm.add(limb, inks::contour(DOOR_GLASS_INK, 1.8));
	arm.add(engraving::shade(limb, 2.8, #{ angle: [0.6], lit: vec2(0, -6) }), inks::detail(DOOR_GLASS_INK, 0.8));
	let dish = shapes::closed([cup + vec2(-36, 0), cup + vec2(36, 0), cup + vec2(26, 14), cup + vec2(-26, 14)]);
	arm.add(engraving::mass(dish, new_path(), DOOR_GLASS_INK, 1.6));
	let glow = new_path().append((0..18).map(|j| {
		let g = 2.0 * PI() * j / 18.0;
		new_line(cup + vec2(0, -150) + shapes::polar(g) * 44, cup + vec2(0, -150) + shapes::polar(g) * (64 + 24 * (j % 3)))
	}));
	arm.add(glow, inks::pencil(DOOR_GLASS_SEPIA, 1.0));
	let candle = shapes::closed([cup + vec2(-11, 0), cup + vec2(-11, -120), cup + vec2(11, -120), cup + vec2(11, 0)]);
	arm.add(candle, inks::contour(DOOR_GLASS_INK, 1.5), #{ covers: true });
	arm.add(candle.hatch(3.0, #{ angle: [1.4] }).erase_inside(new_rectangle(cup + vec2(-6, -60), 12, 130)), inks::detail(DOOR_GLASS_INK, 0.7));
	arm.add(new_tube([cup + vec2(9, -118), cup + vec2(13, -100), cup + vec2(12, -84)], [5.0, 5.0, 3.0]), inks::detail(DOOR_GLASS_INK, 1.0));
	let flame = new_tube([cup + vec2(0, -124), cup + vec2(1, -140), cup + vec2(-2, -158), cup + vec2(2, -176)], [8.0, 13.0, 8.0, 1.0]);
	arm.add(flame, inks::contour(DOOR_GLASS_INK, 1.1));
	arm.add(new_line(cup + vec2(0, -120), cup + vec2(0, -130)), inks::contour(DOOR_GLASS_INK, 2.4));
	leaves::place(leaf, arm, 8);
}

leaves::jot(leaf, "The round glass over the stair. All in it is backwards, and bowed, and further off than it is.", vec2(110, 70), 980, #{ size: 28, turn: 0.005 });
leaves::jot(leaf, "From the rim in to the eye. What it says is the word the six glasses keep.", vec2(80, 1440), 1040, #{ size: 28, ink: DOOR_GLASS_COLD, turn: -0.005 });

journal_entry.add(leaves::bind(leaf, content("nights"), #{ size: 20.0 }));

// ==== door_chamber ====

// The chamber: her own room. On the left, the worst night: she lies in
// the four-poster, held down by what squats on her chest, its head turned
// to whoever looks; past it, between the curtains, the door, open a
// finger's width with light behind it; and on the bedpost, cut in her own
// hand that she doesn't remember, places in her account, a word and a
// letter each (book_cipher). On the right, the three glasses of her
// dressing table, one covered with a sheet, and written on them from the
// other side, backwards, a rail to a glass (rail_fence).

seed(2301);

const DOOR_CHAMBER_INK = nb::ink();
const DOOR_CHAMBER_COLD = nb::cold();
const DOOR_CHAMBER_SEPIA = nb::sepia();


// ---- the secrets (chains/door_chamber) ----

let secrets = chain("door_chamber").run();
let cut = secrets.text("post.references").split(" ");
let railed = secrets.get("glasses.cipher_text").value();
// How many letters each rail holds: down three rails and up again, a
// zigzag of four.
let counts = [0, 0, 0];
for i in 0..23 {
	let r = i % 4;
	counts[if r == 3 { 1 } else { r }] += 1;
}

// ---- the left page: the nightmare ----

let leaf = nb::leaf("nightmare", 91, #{ foxing: 120, stains: 1 });
let FLOOR = 1300.0;
let tube = |pts, ws| new_tube(pts, ws);

// What stands in front, worked out first so what's behind can be cut
// away from it.
let coverlet_top = shapes::curve([vec2(150, 905), vec2(250, 902), vec2(330, 876), vec2(430, 854), vec2(560, 872), vec2(680, 860), vec2(800, 870), vec2(880, 856), vec2(950, 870), vec2(990, 852), vec2(1000, 880)], 6);
let hem = (0..=40).map(|j| {
	let x = 1000.0 - 850.0 * j / 40.0;
	vec2(x + 6.0 * (j % 2), 1140 + 8.0 * (x * 0.05).sin())
});
let coverlet = shapes::closed(coverlet_top + [vec2(1006, 1120)] + hem);
let pillow = shapes::closed(shapes::loop_curve([vec2(168, 840), vec2(240, 818), vec2(330, 826), vec2(372, 850), vec2(350, 900), vec2(250, 908), vec2(172, 900)], 6));
// Her head on the pillow, face up, in profile.
let face_pts = shapes::curve([vec2(226, 846), vec2(240, 836), vec2(254, 832), vec2(262, 830), vec2(270, 816), vec2(276, 816), vec2(281, 830), vec2(289, 829), vec2(293, 826), vec2(298, 832), vec2(304, 831), vec2(312, 836), vec2(326, 848), vec2(346, 860)], 6);
let head = shapes::closed(face_pts + shapes::curve([vec2(350, 880), vec2(300, 892), vec2(246, 898), vec2(214, 888), vec2(206, 866), vec2(214, 850)], 6));
// Her arm, hanging over the side, the hand trailing.
let arm = tube.call([vec2(352, 882), vec2(364, 990), vec2(370, 1090), vec2(376, 1180), vec2(380, 1236)], [24.0, 22.0, 19.0, 15.0, 13.0]);
let fingers = new_path().append([-8.0, -3.0, 2.0, 7.0].map(|f| tube.call([vec2(380 + f, 1230), vec2(381 + f * 1.3, 1262), vec2(384 + f * 1.5, 1290 - f.abs())], [5.0, 4.0, 2.6])));

// What sits on her: gaunt, black, its knees up, a hand at her throat,
// its head turned round to look out of the page.
let it = new_path();
it.append(tube.call([vec2(492, 852), vec2(500, 790), vec2(486, 734), vec2(458, 702), vec2(436, 690)], [36.0, 44.0, 42.0, 34.0, 24.0]));
it.append(tube.call([vec2(488, 848), vec2(436, 772), vec2(424, 760)], [30.0, 22.0, 18.0]));
it.append(tube.call([vec2(424, 760), vec2(432, 820), vec2(444, 862)], [18.0, 13.0, 10.0]));
it.append(tube.call([vec2(444, 860), vec2(424, 866), vec2(408, 866)], [10.0, 6.0, 2.0]));
it.append(tube.call([vec2(452, 706), vec2(402, 762), vec2(372, 818), vec2(334, 846)], [18.0, 12.0, 10.0, 8.0]));
for f in [[-24, -8], [-26, 2], [-22, 10], [-14, 14]] {
	it.append(tube.call([vec2(334, 846), vec2(334 + f[0] * 0.6, 846 + f[1] * 0.6), vec2(334 + f[0], 846 + f[1])], [6.0, 3.0, 0.8]));
}
it.append(tube.call([vec2(470, 714), vec2(500, 760), vec2(520, 802), vec2(530, 846)], [16.0, 11.0, 9.0, 6.0]));
let skull = vec2(420, 650);
it.append(shapes::closed(shapes::loop_curve([skull + vec2(-26, 4), skull + vec2(-22, -26), skull + vec2(0, -38), skull + vec2(22, -32), skull + vec2(30, -6), skull + vec2(26, 22), skull + vec2(10, 48), skull + vec2(-8, 52), skull + vec2(-20, 30)], 6)));
// Knuckles of its spine, standing out along its back.
for j in 0..6 {
	let t = j / 5.0;
	let at = vec2(496 - 40 * t * t, 800 - 100 * t) + vec2(14, 0);
	it.append(new_circle(at, 7 - 2 * t));
}
it.append(tube.call([skull + vec2(4, 30), vec2(432, 698), vec2(440, 712)], [22.0, 20.0, 22.0]));
// What's left bare in it: its eyes, its grin, its ribs and spine.
let its_bare = new_path();
its_bare.append(shapes::sliver([skull + vec2(-18, -8), skull + vec2(-11, -4), skull + vec2(-4, -3)], 3.4));
its_bare.append(shapes::sliver([skull + vec2(5, -5), skull + vec2(12, -7), skull + vec2(19, -12)], 3.4));
its_bare.append(shapes::sliver(shapes::curve([skull + vec2(-16, 24), skull + vec2(-4, 34), skull + vec2(8, 32), skull + vec2(18, 20)], 4), 3.0));
for j in 0..4 {
	let y = 740.0 + j * 18.0;
	its_bare.append(shapes::sliver([vec2(478, y), vec2(490, y + 4), vec2(502, y + 2)], 2.2));
}
let PX = 1040.0;
let post_shape = new_path();
post_shape.append(shapes::closed(shapes::curve([vec2(PX - 12, 212), vec2(PX - 22, 300), vec2(PX - 30, 380), vec2(PX - 16, 450), vec2(PX - 22, 520), vec2(PX - 36, 580)], 6) + shapes::curve([vec2(PX + 36, 580), vec2(PX + 22, 520), vec2(PX + 16, 450), vec2(PX + 30, 380), vec2(PX + 22, 300), vec2(PX + 12, 212)], 6)));
post_shape.append(shapes::closed([vec2(PX - 36, 580), vec2(PX + 36, 580), vec2(PX + 36, 1110), vec2(PX - 36, 1110)]));
post_shape.append(shapes::closed(shapes::curve([vec2(PX - 36, 1110), vec2(PX - 46, 1170), vec2(PX - 30, 1230), vec2(PX - 20, FLOOR)], 6) + shapes::curve([vec2(PX + 20, FLOOR), vec2(PX + 30, 1230), vec2(PX + 46, 1170), vec2(PX + 36, 1110)], 6)));
let grip = vec2(334, 846);
it = it.translate_by(vec2(-grip.x, -grip.y)).scale_by(vec2(1.5, 1.5)).translate_by(grip);
its_bare = its_bare.translate_by(vec2(-grip.x, -grip.y)).scale_by(vec2(1.5, 1.5)).translate_by(grip);
let silhouette = new_path().append(coverlet).append(pillow).append(head).append(arm).append(fingers).append(it).append(post_shape);

// The room behind: the wall, close-hatched in the dark, and in it the
// door. All of it behind the bed and what's on it.
let back = new_canvas().keep_bare(silhouette, #{ fill_rule: "nonzero" });
let DOOR = [vec2(770, 366), vec2(906, 826)];
let architrave = new_rectangle((DOOR[0] + DOOR[1]) / 2.0 + vec2(0, -12), 186, 486);
let wall = new_rectangle(vec2(600, 600), 1080, 640);
back.add(wall.hatch(4.0, #{ angle: [0.0], roughness: 1.0 }), inks::fine(DOOR_CHAMBER_SEPIA, 0.8));
back.add(wall.hatch(5.0, #{ angle: [1.1], roughness: 1.0 }), inks::fine(DOOR_CHAMBER_SEPIA, 0.7));
back.add(architrave, inks::contour(DOOR_CHAMBER_INK, 1.8), #{ covers: true });
back.add(new_rectangle((DOOR[0] + DOOR[1]) / 2.0 + vec2(0, -6), 160, 472), inks::detail(DOOR_CHAMBER_INK, 1.0));
let door = shapes::closed([DOOR[0], vec2(DOOR[1].x, DOOR[0].y), DOOR[1], vec2(DOOR[0].x, DOOR[1].y)]);
// Open a finger's width, with light behind it.
let gap = new_rectangle(vec2(DOOR[0].x + 7, (DOOR[0].y + DOOR[1].y) / 2.0), 11, DOOR[1].y - DOOR[0].y - 4);
back.add(engraving::mass(door, gap, DOOR_CHAMBER_INK, 2.0));
let glow = new_path().append((0..14).map(|j| {
	let y = DOOR[0].y + 20 + j * 32.0;
	new_line(vec2(DOOR[0].x - 6, y), vec2(DOOR[0].x - 40 - 20 * (j % 2), y + 6 - 12 * (j % 3)))
}));
back.add(glow, inks::fine(DOOR_CHAMBER_SEPIA, 0.9));
leaf.figures.add(back);

// The bed's hangings: the tester, its scalloped valance, the curtains
// tied back, behind the bed.
let hangings = new_canvas().keep_bare(silhouette, #{ fill_rule: "nonzero" });
let drapes = new_path();
drapes.append(shapes::closed(shapes::curve([vec2(150, 270), vec2(420, 270), vec2(400, 520), vec2(330, 700), vec2(300, 730), vec2(360, 900), vec2(420, 1150), vec2(150, 1150)], 6)));
drapes.append(shapes::closed(shapes::curve([vec2(980, 270), vec2(1060, 270), vec2(1060, 1150), vec2(1000, 1150), vec2(990, 760), vec2(1000, 700), vec2(970, 420)], 6)));
let valance = [vec2(100, 214), vec2(1100, 214)];
for j in 0..=10 {
	let x = 1100.0 - 100.0 * j;
	valance.push(vec2(x, 270));
	if j < 10 { valance.push(vec2(x - 50, 296)); }
}
drapes.append(shapes::closed(valance));
let folds = new_path().append([190.0, 240.0, 300.0, 360.0].map(|x| {
	shapes::sliver(shapes::curve([vec2(x, 300), vec2(x + (330 - x) * 0.6, 640), vec2(318 + (x - 270) * 0.1, 730), vec2(x + 20, 1000), vec2(x + 30, 1140)], 6), 3.0)
}));
folds.append(shapes::sliver(shapes::curve([vec2(1020, 300), vec2(1012, 600), vec2(1018, 900), vec2(1026, 1140)], 6), 3.0));
for j in 0..10 { folds.append(shapes::sliver([vec2(150 + 100 * j, 228), vec2(150 + 100 * j, 260), vec2(150 + 100 * j, 286)], 2.6)); }
hangings.add(engraving::mass(drapes, folds, DOOR_CHAMBER_INK, 2.0));
hangings.add(new_rectangle(vec2(600, 186), 1020, 50), inks::contour(DOOR_CHAMBER_INK, 2.2));
hangings.add(new_rectangle(vec2(600, 186), 1020, 50).hatch(3.0, #{ angle: [0.0] }), inks::detail(DOOR_CHAMBER_INK, 0.8));
leaf.figures.add(hangings);
// The tieback, its cord and tassel, in front.
leaf.figures.add(new_canvas()
	.add(new_curve([vec2(296, 716), vec2(330, 722), vec2(350, 740), vec2(346, 790)]), inks::contour(DOOR_CHAMBER_INK, 2.2))
	.add(new_tube([vec2(346, 790), vec2(344, 820), vec2(346, 846)], [8.0, 16.0, 20.0]), inks::contour(DOOR_CHAMBER_INK, 1.4)));

// The posts: the head post behind, the foot post in front, turned, and
// cut into.
let wood = new_canvas().keep_bare(silhouette, #{ fill_rule: "nonzero" });
wood.add(engraving::mass(shapes::closed([vec2(116, 212), vec2(142, 212), vec2(142, FLOOR), vec2(116, FLOOR)]), new_path(), DOOR_CHAMBER_INK, 2.0));
let headboard = shapes::closed([vec2(130, 1150), vec2(130, 600), vec2(146, 560), vec2(162, 600), vec2(162, 1150)]);
wood.add(engraving::mass(headboard, new_path(), DOOR_CHAMBER_INK, 2.0));
leaf.figures.add(wood);

// The bed: the coverlet and its folds, the pillow, her, and under the
// bed the dark. All of it behind the foot post and the note on the floor.
let under_bed = shapes::closed([vec2(150, 1140), vec2(1000, 1140), vec2(1000, FLOOR), vec2(150, FLOOR)]);
leaf.figures.add(engraving::velvet(under_bed, DOOR_CHAMBER_INK, 2.4));
let floor = new_rectangle(vec2(600, 1450), 1160, 300);
let note = leaves::note("Cut in the foot-post in my own hand, that I do not remember: a word of this book and a letter of it, each.", vec2(80, 1420), 900, #{ size: 28, ink: DOOR_CHAMBER_COLD, turn: -0.006 });
let bed = new_canvas().keep_bare(post_shape, #{ fill_rule: "nonzero" }).keep_bare(note.hole);
bed.add(floor.hatch(4.0, #{ angle: [0.0], roughness: 1.0 }), inks::fine(DOOR_CHAMBER_INK, 0.8));
let planks = new_path().append((-8..24).map(|j| new_line(vec2(600 + j * 60 - 300, FLOOR), vec2(600 + (j * 60 - 300) * 1.6, 1600))));
bed.add(planks.erase_outside(floor), inks::detail(DOOR_CHAMBER_INK, 0.9));
for x in [180.0, 980.0] {
	let leg = new_tube([vec2(x, 1140), vec2(x - 4, 1200), vec2(x + 6, 1250), vec2(x, FLOOR)], [30.0, 22.0, 26.0, 16.0]);
	bed.add(engraving::mass(leg, new_path(), DOOR_CHAMBER_INK, 1.8));
}
bed.add(coverlet, inks::contour(DOOR_CHAMBER_INK, 2.0));
let cover_folds = new_path().append([240.0, 320.0, 470.0, 560.0, 650.0, 760.0, 860.0, 950.0].map(|x| {
	let top = coverlet_top[((x - 150.0) / 850.0 * (coverlet_top.len() - 1)).to_int()];
	new_curve([top + vec2(0, 14), vec2(x + 10, 1000), vec2(x - 6, 1080), vec2(x + 4, 1134)])
}));
bed.add(cover_folds, inks::detail(DOOR_CHAMBER_INK, 1.0));
bed.add(coverlet.hatch(3.2, #{ angle: [1.2], roughness: 0.8 }).erase_inside(shapes::shape(coverlet_top.map(|p| p + vec2(0, 60)) + [vec2(1000, 1000), vec2(150, 1000)])), inks::detail(DOOR_CHAMBER_INK, 0.8));
bed.add(coverlet.hatch(3.6, #{ angle: [0.3], roughness: 0.8 }).erase_inside(new_rectangle(vec2(575, 960), 900, 260)), inks::fine(DOOR_CHAMBER_INK, 0.8));
let fringe = new_path().append(hem.map(|p| new_line(p, p + vec2(0, 14))));
bed.add(fringe, inks::detail(DOOR_CHAMBER_INK, 1.0));
bed.add(pillow, inks::contour(DOOR_CHAMBER_INK, 1.6));
bed.add(pillow.hatch(3.0, #{ angle: [0.4] }).erase_inside(new_ellipse(vec2(270, 840), 110, 30)), inks::detail(DOOR_CHAMBER_INK, 0.8));
// Her: the profile, the closed eye, her hair spilt over the pillow and
// down the side, her arm over the coverlet.
bed.add(head, inks::contour(DOOR_CHAMBER_INK, 1.6), #{ covers: true });
bed.add(new_curve([vec2(252, 846), vec2(260, 850), vec2(268, 847)]), inks::detail(DOOR_CHAMBER_INK, 1.2));
bed.add(new_curve([vec2(250, 838), vec2(260, 836), vec2(268, 839)]), inks::detail(DOOR_CHAMBER_INK, 1.0));
let hair = new_path().append((0..16).map(|j| {
	let s = j / 15.0;
	new_curve([vec2(226 - 8 * s, 850 + 30 * s), vec2(196 - 20 * s, 880 + 20 * s), vec2(176 - 10 * s, 930 + 30 * s), vec2(170 + 14 * s, 1010 + 60 * s), vec2(186 + 20 * s, 1080 + 50 * s)])
}));
bed.add(hair, new_style(new_brush_style(DOOR_CHAMBER_INK, "Strands", 3.2, #{ min_pressure: 0.4, max_pressure: 0.9, pressure_profile: "taper" }), new_handwriting_style()));
bed.add(arm, inks::contour(DOOR_CHAMBER_INK, 1.6), #{ covers: true }).add(fingers, inks::contour(DOOR_CHAMBER_INK, 1.2));
bed.add(engraving::shade(arm, 2.8, #{ angle: [0.2], lit: vec2(-8, 0) }), inks::detail(DOOR_CHAMBER_INK, 0.8));
// It: black, all but its eyes and its grin and the light along its ribs.
bed.add(engraving::mass(it, its_bare, DOOR_CHAMBER_INK, 1.8));
leaf.figures.add(bed);

// The foot post, turned, square where it was cut into.
let post = new_canvas();
post.add(post_shape, inks::contour(DOOR_CHAMBER_INK, 1.8));
for y in [580.0, 600.0, 1090.0, 1110.0, 450.0, 1170.0] { post.add(new_line(vec2(PX - 40, y), vec2(PX + 40, y)), inks::detail(DOOR_CHAMBER_INK, 1.1)); }
// Where it was cut, the wood's shading pared away.
let carved = new_path().append(new_rectangle(vec2(PX - 18, 760), 44, 1200));
for (r, k) in cut {
	let written = write_line(r, vec2(0, 0), leaves::figures_hand(21.0, DOOR_CHAMBER_COLD));
	let b = written.bounds();
	carved.append(new_rectangle(vec2(PX, 660 + k * 84), b.max.x - b.min.x + 10, b.max.y - b.min.y + 8));
	post.add(written.translate_by(vec2(PX, 660 + k * 84) - b.center));
	post.add(new_line(vec2(PX - 24, 684 + k * 84), vec2(PX + 22, 686 + k * 84)), inks::fine(DOOR_CHAMBER_INK, 0.8));
}
post.add(post_shape.hatch(2.8, #{ angle: [1.5], roughness: 0.6, fill_rule: "nonzero" }).erase_inside(carved, #{ fill_rule: "nonzero" }), inks::detail(DOOR_CHAMBER_INK, 0.9));
leaf.figures.add(post);

leaves::jot(leaf, "The worst of them. I could not move or cry out. Over its shoulder, the door, and light behind it.", vec2(110, 64), 980, #{ size: 28, turn: 0.004 });
leaf.figures.add(note.canvas);

journal_entry.add(leaves::bind(leaf, ""));

// ---- the right page: the glasses on the table ----

let leaf = nb::leaf("vanity", 93, #{ foxing: 130, stains: 1 });
let lift = vec2(0, -40);
let TABLE = 1080.0;

// A glass with a round head: from x0 to x1, springing at `spring`, its
// foot at `foot`, `grow` out from the glass itself.
let pane = |x0, x1, spring, foot, grow| {
	let mid = (x0 + x1) / 2.0;
	let half = (x1 - x0) / 2.0 + grow;
	shapes::shape([vec2(mid - half, foot + grow)] + shapes::arc_points(vec2(mid, spring), half, PI(), 2.0 * PI(), 24) + [vec2(mid + half, foot + grow)])
};
let panes = [[270.0, 430.0, 640.0], [450.0, 750.0, 560.0], [770.0, 930.0, 640.0]];
let FOOT = 1050.0;
let frames = new_path().append(panes.map(|p| pane.call(p[0], p[1], p[2], FOOT, 20.0)));
// The sheet over the right-hand glass.
let sheet = shapes::closed(shapes::curve([vec2(752, 610), vec2(782, 552), vec2(850, 532), vec2(914, 546), vec2(956, 596), vec2(970, 700), vec2(978, 860), vec2(990, 1010), vec2(956, 1018), vec2(930, 900), vec2(900, 808), vec2(860, 770), vec2(816, 750), vec2(778, 742), vec2(756, 724)], 6));

// The wall: paper with a sprig, and the table under the glasses.
let room = new_canvas();
let wall = new_rectangle(vec2(600, 620), 1120, 920);
let sprigs = new_path();
for row in 0..14 {
	for col in 0..17 {
		let at = vec2(70 + col * 66, 190 + row * 64 + (col % 2) * 32);
		sprigs.append(shapes::shape(shapes::foil_points(at, 6.0, 4, 0.5, 0.0)));
	}
}
room.keep_bare(frames.translated(lift)).keep_bare(sheet.translated(lift), #{ fill_rule: "nonzero" });
room.add(wall.hatch(5.0, #{ angle: [0.0], roughness: 1.0 }), inks::fine(DOOR_CHAMBER_SEPIA, 0.7));
room.add(sprigs, inks::fine(DOOR_CHAMBER_SEPIA, 0.9));
leaf.figures.add(room);

// The glasses behind the sheet; what's written on them shows through.
let glasses = new_canvas().keep_bare(sheet, #{ fill_rule: "nonzero" });
let rails = new_canvas();
let letters = symbol_set("letters", #{ color: DOOR_CHAMBER_COLD, size: 42.0 });
let from = 0;
for (p, k) in panes {
	let glass = pane.call(p[0], p[1], p[2], FOOT, 0.0);
	let mid = (p[0] + p[1]) / 2.0;
	glasses.add(gothic::glints(glass, vec2(mid, 800), 300.0, DOOR_CHAMBER_SEPIA));
	glasses.add(pane.call(p[0], p[1], p[2], FOOT, 20.0), inks::contour(DOOR_CHAMBER_INK, 2.2));
	glasses.add(pane.call(p[0], p[1], p[2], FOOT, 13.0), inks::detail(DOOR_CHAMBER_INK, 1.0));
	glasses.add(glass, inks::contour(DOOR_CHAMBER_INK, 1.5));
	glasses.add(pane.call(p[0], p[1], p[2], FOOT, 20.0).hatch(3.0, #{ angle: [0.8] }).erase_inside(glass).erase_inside(new_rectangle(vec2(mid - 30, 700), (p[1] - p[0]) * 0.7, 1000)), inks::detail(DOOR_CHAMBER_INK, 0.8));
	// Its rail, as written from the far side.
	let n = counts[k];
	let these = railed.extract(from, n);
	from += n;
	let top = if k == 1 { 466.0 } else if k == 0 { 720.0 } else { 800.0 };
	let step = if k == 1 { 56.0 } else if k == 0 { 58.0 } else { 46.0 };
	for (s, j) in these {
		rails.add(gothic::reflected(new_canvas().add(write_at(letters.text([s]), vec2(mid, top + j * step), #{}))));
	}
}
// Hinges between them.
for x in [440.0, 760.0] {
	for y in [700.0, 960.0] { rails.add(new_rectangle(vec2(x, y), 10, 34), inks::contour(DOOR_CHAMBER_INK, 1.4)); }
}
leaves::place(leaf, new_canvas().add(glasses).add(rails).translate_by(lift), 8);

// The sheet, white, its folds, shaded where it falls away.
let cloth = new_canvas();
cloth.add(sheet, inks::contour(DOOR_CHAMBER_INK, 1.8));
let creases = new_path().append([[800.0, 560.0, 790.0, 730.0], [850.0, 540.0, 846.0, 760.0], [900.0, 552.0, 912.0, 820.0], [940.0, 590.0, 956.0, 980.0], [960.0, 700.0, 974.0, 1000.0]].map(|c| {
	new_curve([vec2(c[0], c[1]), vec2((c[0] + c[2]) / 2.0 + 6, (c[1] + c[3]) / 2.0), vec2(c[2], c[3])])
}));
cloth.add(creases, inks::detail(DOOR_CHAMBER_INK, 1.0));
cloth.add(sheet.hatch(3.2, #{ angle: [1.2], roughness: 0.6, fill_rule: "nonzero" }).erase_inside(new_ellipse(vec2(830, 640), 90, 120)), inks::detail(DOOR_CHAMBER_INK, 0.8));
leaves::place(leaf, cloth.translate_by(lift), 8);

// The table: its top, its drawers with their rings, its legs, and what's
// on it: a candle, a hand-glass laid face down, a brush, the drops she
// sleeps by.
let table = new_canvas();
let top_slab = shapes::closed([vec2(150, TABLE), vec2(1050, TABLE), vec2(1060, TABLE + 32), vec2(140, TABLE + 32)]);
table.add(top_slab, inks::contour(DOOR_CHAMBER_INK, 2.0));
table.add(new_rectangle(vec2(600, TABLE + 24), 916, 14).hatch(2.6, #{ angle: [0.0] }), inks::detail(DOOR_CHAMBER_INK, 0.8));
let apron = new_rectangle(vec2(600, TABLE + 82), 860, 96);
table.add(apron, inks::contour(DOOR_CHAMBER_INK, 1.8));
table.add(apron.hatch(3.4, #{ angle: [0.2] }), inks::fine(DOOR_CHAMBER_INK, 0.8));
for x in [380.0, 820.0] {
	table.add(new_rectangle(vec2(x, TABLE + 82), 300, 66), inks::detail(DOOR_CHAMBER_INK, 1.2), #{ covers: true });
	table.add(new_circle(vec2(x, TABLE + 82), 10), inks::contour(DOOR_CHAMBER_INK, 1.4));
	table.add(new_circle(vec2(x, TABLE + 70), 3), inks::fill(DOOR_CHAMBER_INK, 1.5));
}
let under = shapes::shape([vec2(190, TABLE + 130), vec2(1010, TABLE + 130), vec2(980, TABLE + 356), vec2(220, TABLE + 356)]);
table.add(under.hatch(4.0, #{ angle: [0.0] }), inks::fine(DOOR_CHAMBER_INK, 0.8));
for side in [-1.0, 1.0] {
	let x = 600.0 + side * 410;
	let leg = new_tube([vec2(x, TABLE + 130), vec2(x + side * 26, TABLE + 190), vec2(x + side * 4, TABLE + 270), vec2(x - side * 6, TABLE + 330), vec2(x + side * 14, TABLE + 356)], [40.0, 34.0, 20.0, 16.0, 24.0]);
	table.add(leg, inks::contour(DOOR_CHAMBER_INK, 1.8), #{ covers: true });
	table.add(engraving::shade(leg, 2.8, #{ angle: [0.6], lit: vec2(-side * 8, 0) }), inks::detail(DOOR_CHAMBER_INK, 0.8));
}
// The candle.
let cx = 200.0;
table.add(new_ellipse(vec2(cx, TABLE - 4), 34, 7), inks::contour(DOOR_CHAMBER_INK, 1.6));
let stick = shapes::closed([vec2(cx - 8, TABLE - 8), vec2(cx - 8, TABLE - 90), vec2(cx + 8, TABLE - 90), vec2(cx + 8, TABLE - 8)]);
table.add(stick, inks::contour(DOOR_CHAMBER_INK, 1.4));
table.add(new_ellipse(vec2(cx, TABLE - 92), 18, 5), inks::contour(DOOR_CHAMBER_INK, 1.4));
let glow = new_path().append((0..18).map(|j| {
	let a = 2.0 * PI() * j / 18.0;
	new_line(vec2(cx, TABLE - 206) + shapes::polar(a) * 40, vec2(cx, TABLE - 206) + shapes::polar(a) * (60 + 20 * (j % 3)))
}));
table.add(glow, inks::pencil(DOOR_CHAMBER_SEPIA, 1.0));
let candle = shapes::closed([vec2(cx - 9, TABLE - 94), vec2(cx - 9, TABLE - 180), vec2(cx + 9, TABLE - 180), vec2(cx + 9, TABLE - 94)]);
table.add(candle, inks::contour(DOOR_CHAMBER_INK, 1.4), #{ covers: true });
let flame = new_tube([vec2(cx, TABLE - 186), vec2(cx + 1, TABLE - 200), vec2(cx - 1, TABLE - 216), vec2(cx + 2, TABLE - 232)], [7.0, 11.0, 7.0, 1.0]);
table.add(flame, inks::contour(DOOR_CHAMBER_INK, 1.0));
table.add(new_line(vec2(cx, TABLE - 180), vec2(cx, TABLE - 188)), inks::contour(DOOR_CHAMBER_INK, 2.4));
// The hand-glass, face down.
let back = new_ellipse(vec2(330, TABLE - 10), 52, 12);
table.add(engraving::mass(shapes::closed(shapes::ellipse_points(vec2(330, TABLE - 10), 52, 12, 40)), new_path(), DOOR_CHAMBER_INK, 1.6));
table.add(new_tube([vec2(380, TABLE - 8), vec2(420, TABLE - 6), vec2(450, TABLE - 5)], [10.0, 8.0, 12.0]), inks::contour(DOOR_CHAMBER_INK, 1.4));
// A brush.
table.add(new_ellipse(vec2(860, TABLE - 9), 40, 9), inks::contour(DOOR_CHAMBER_INK, 1.4));
let bristles = new_path().append((0..12).map(|j| new_line(vec2(826 + j * 6, TABLE - 14), vec2(826 + j * 6, TABLE - 22))));
table.add(bristles, inks::detail(DOOR_CHAMBER_INK, 0.9));
table.add(new_tube([vec2(898, TABLE - 8), vec2(940, TABLE - 6), vec2(968, TABLE - 5)], [9.0, 8.0, 10.0]), inks::contour(DOOR_CHAMBER_INK, 1.3));
// The drops.
let bottle = shapes::closed(shapes::curve([vec2(978, TABLE), vec2(974, TABLE - 60), vec2(982, TABLE - 84), vec2(994, TABLE - 92), vec2(994, TABLE - 112), vec2(1006, TABLE - 112), vec2(1006, TABLE - 92), vec2(1018, TABLE - 84), vec2(1026, TABLE - 60), vec2(1022, TABLE)], 4));
table.add(bottle, inks::contour(DOOR_CHAMBER_INK, 1.5));
table.add(bottle.hatch(2.6, #{ angle: [1.3], fill_rule: "nonzero" }).erase_inside(new_rectangle(vec2(986, TABLE - 50), 8, 80)), inks::detail(DOOR_CHAMBER_INK, 0.9));
table.add(new_rectangle(vec2(1000, TABLE - 40), 40, 34), inks::detail(DOOR_CHAMBER_INK, 1.0), #{ covers: true });
table.add(shapes::closed([vec2(992, TABLE - 112), vec2(1008, TABLE - 112), vec2(1010, TABLE - 128), vec2(990, TABLE - 128)]), inks::contour(DOOR_CHAMBER_INK, 1.3));
table.add(leaves::centred("TINCT.", vec2(1000, TABLE - 46), leaves::figures_hand(9.0, DOOR_CHAMBER_INK)));
table.add(leaves::centred("OPII", vec2(1000, TABLE - 34), leaves::figures_hand(9.0, DOOR_CHAMBER_INK)));
leaves::place(leaf, table.translate_by(lift), 8);

leaves::jot(leaf, "The glasses on my table. I covered one with a sheet. It wrote beneath it all the same.", vec2(110, 70), 980, #{ size: 28, turn: 0.004 });
leaves::jot(leaf, "Written from the other side: a rail to each glass. Down the three and up again, as a snake goes.", vec2(80, 1452), 1040, #{ size: 27, ink: DOOR_CHAMBER_COLD, turn: -0.004 });

journal_entry.add(leaves::bind(leaf, content("nights"), #{ size: 20.0 }));

// ==== door_threshold ====

// The threshold: what knocks. On the left, the thirteen who watch, in a
// ring as the almanac sets them, and the shapes they make in threes, the
// 26 triples of the Steiner triple system S(2, 3, 13): a letter each, the
// key to the knocking. On the right, her own door the night it came to
// it: knocks of three scored into the wood from the other side
// (steiner_triples, points 3), each turned by the key the watchers' night
// gives (steiner_cipher, key the alignment's year and month, L C), and
// light under the door, and in the light two feet.

seed(2401);

const DOOR_THRESHOLD_INK = nb::ink();
const DOOR_THRESHOLD_COLD = nb::cold();
const DOOR_THRESHOLD_SEPIA = nb::sepia();


// ---- the secret (chains/door_threshold) ----

let secrets = chain("door_threshold").run();
let scored = secrets.get("knocks.cipher_text").value();
let alphabet = "ABCDEFGHIJKLMNOPQRSTUVWXYZ";
let every = secrets.get("asterisms.points");

// Which way place p of thirteen is from a ring's middle, clockwise from
// the top, as steiner_wheels sets them.
let toward = |p| {
	let a = -PI() / 2.0 + 2.0 * PI() * p / 13.0;
	shapes::polar(a)
};

// ---- the left page: the thirteen ----

let leaf = nb::leaf("thirteen", 101, #{ foxing: 120, stains: 1 });
let O = vec2(600, 536);
let R = 270.0;

// Behind the thirteen, every triple, faintly: the web they're caught in;
// and the inner ring.
let web = new_path();
for k in 0..13 {
	for t in [[0, 1, 4], [0, 2, 7]] {
		let corners = t.map(|d| O + toward.call((k + d) % 13) * R);
		web.append(new_polyline(corners, #{ closed: true }));
	}
}
let stars = new_path().append((0..13).map(|p| new_circle(O + toward.call(p) * R, 40)));
let behind = new_canvas().keep_bare(stars);
behind.add(web, inks::fine(DOOR_THRESHOLD_SEPIA, 0.8)).add(new_circle(O, R - 62), inks::detail(DOOR_THRESHOLD_INK, 1.0));
let ring = new_canvas().add(behind);
ring.add(new_circle(O, R + 70), inks::contour(DOOR_THRESHOLD_INK, 1.8));
ring.add(new_circle(O, R + 80), inks::detail(DOOR_THRESHOLD_INK, 1.0));
let degrees = new_path().append((0..104).map(|j| {
	let a = 2.0 * PI() * j / 104.0;
	let way = shapes::polar(a);
	new_line(O + way * (R + 70), O + way * (R + (if j % 8 == 0 { 58.0 } else { 64.0 })))
}));
ring.add(degrees, inks::detail(DOOR_THRESHOLD_INK, 1.0));
// The thirteen themselves, each with its number in the priests' signs.
let priests = symbol_set("priests", #{ color: DOOR_THRESHOLD_INK, size: 34.0 });
for p in 0..13 {
	let at = O + toward.call(p) * R;
	ring.add(gothic::watcher(at, 22.0, 60 + p * 5, DOOR_THRESHOLD_INK, #{ reach: 1.8 }));
	ring.add(write_at(priests.text([p]), O + toward.call(p) * (R + 106), #{}));
}
// Where they look: all of them, at the middle.
ring.add(gothic::watcher(O, 30.0, 7, DOOR_THRESHOLD_INK, #{ kind: "banded", reach: 2.4 }));
leaves::place(leaf, ring, 10);

let title = write_line("THE THIRTEEN WHO WATCH", vec2(0, 0), leaves::title_hand(44.0, DOOR_THRESHOLD_INK));
let tb = title.bounds();
leaf.figures.add(title.translate_by(vec2(600, 96) - tb.center));
leaves::clear(leaf, new_rectangle(vec2(600, 96), tb.max.x - tb.min.x + 40, 80), 4);

// The shapes in threes, a letter each, on a plate.
let plate = new_canvas();
let key = illustration("steiner_wheels", #{ per_row: 9, size: 76.0, gap: 26.0, row_gap: 10.0, label_size: 25.0 })
	.run(#{ points: every, labels: alphabet, ring_style: #{ style: inks::contour(DOOR_THRESHOLD_INK, 1.3) }, line_style: #{ style: inks::contour(DOOR_THRESHOLD_COLD, 1.7) }, label_style: leaves::figures_hand(25.0, DOOR_THRESHOLD_INK) })[0];
let kb = key.bounds();
let mid = vec2(600, 1170);
plate.add(key.translate_by(mid - kb.center));
plate.add(new_rectangle(mid, 960, 400), inks::contour(DOOR_THRESHOLD_INK, 2.0));
plate.add(new_rectangle(mid, 944, 384), inks::detail(DOOR_THRESHOLD_INK, 1.0));
for sx in [-1.0, 1.0] {
	for sy in [-1.0, 1.0] { plate.add(gothic::watcher(mid + vec2(sx * 480, sy * 200), 9.0, 30 + (sx + sy * 2.0).to_int(), DOOR_THRESHOLD_INK, #{ kind: "needle", reach: 2.6 })); }
}
leaves::place(leaf, plate, 10);

leaves::jot(leaf, "The thirteen who watch, and the shapes they make in threes, a letter to each, as the almanac has them.", vec2(80, 1394), 1040, #{ size: 27, turn: 0.004 });
leaves::jot(leaf, "Three knocks are three of them, and three of them are a letter.", vec2(80, 1482), 1040, #{ size: 27, ink: DOOR_THRESHOLD_COLD, turn: -0.004 });

journal_entry.add(leaves::bind(leaf, content("nights"), #{ size: 20.0 }));

// ---- the right page: the knocking ----

let leaf = nb::leaf("knocking", 103, #{ foxing: 110, stains: 1 });
let DOOR = [vec2(160, 20), vec2(1040, 1044)];
let SILL = 1078.0;
let VP = vec2(600, 560);

// What was scored into it: a ring to each knock of three, ticked for the
// thirteen, and the three it knocked joined, all cut pale out of the
// black.
let centres = (0..(scored.len() / 3)).map(|k| {
	let row = k / 5;
	let col = k % 5;
	vec2(600.0 + (col - 2) * 170.0 + 10.0 * chance::either_way(103, k, 1), 190 + row * 210 + 8.0 * chance::either_way(103, k, 2))
});
let outer = new_path();
let inner = new_path();
let cuts = new_path();
for (at, k) in centres {
	let r = 46.0;
	outer.append(new_circle(at, r));
	inner.append(new_circle(at, r - 4.5));
	for p in 0..13 {
		let way = toward.call(p);
		let long = if p == 0 { 1.42 } else { 1.22 };
		cuts.append(shapes::sliver([at + way * (r - 1), at + way * (r * (1.0 + long) / 2.0), at + way * r * long], 3.2));
	}
	let places = [];
	for p in scored.extract(k * 3, 3) {
		if !(p in places) { places.push(p); }
	}
	let corners = places.map(|p| at + toward.call(p) * (r - 4.5));
	for c in corners { cuts.append(new_circle(c, 7.5)); }
	if corners.len() > 1 {
		for j in 0..corners.len() {
			if corners.len() == 2 && j == 1 { break; }
			let a = corners[j];
			let b = corners[(j + 1) % corners.len()];
			cuts.append(shapes::sliver([a, (a + b) / 2.0, b], 5.2));
		}
	}
}
// And low down, where a hand would be, the marks of nails.
for g in [[300.0, 862.0, 4, 0.14], [846.0, 880.0, 3, -0.1]] {
	for n in 0..g[2] {
		let top = vec2(g[0] + n * 26.0 + 4.0 * chance::either_way(105, n, 1), g[1] + 14.0 * chance::either_way(105, n, 2) + abs(n - 1.5) * 10.0);
		let way = vec2(g[3], 1.0).normalized();
		let len = 150.0 + 30.0 * chance::either_way(105, n, 3);
		cuts.append(shapes::sliver([top, top + way * len * 0.5 + vec2(4.0, 0.0), top + way * len], 6.5));
	}
}
let door = shapes::closed([DOOR[0], vec2(DOOR[1].x, DOOR[0].y), DOOR[1], vec2(DOOR[0].x, DOOR[1].y)]);
// The door's own edges: a bevel all round, and its two leaves' meeting.
let bevel = new_path();
bevel.append(new_rectangle(vec2(600, DOOR[0].y + 30), 820, 3)).append(new_rectangle(vec2(600, DOOR[1].y - 30), 820, 3));
bevel.append(new_rectangle(vec2(DOOR[0].x + 30, 540), 3, 980)).append(new_rectangle(vec2(DOOR[1].x - 30, 540), 3, 980));
let gap = 2.0;
// (Erasing changes a path in place: each part hatched afresh.)
let grain = || door.hatch(gap, #{ angle: [0.6, 0.6 + PI() / 2.0], roughness: gap * 0.4, fill_rule: "nonzero" });
let black = new_style(new_brush_style(DOOR_THRESHOLD_INK, "Rough Ink", gap / 2.5, #{ min_pressure: 0.8, max_pressure: 0.95, pressure_profile: "constant", color_jitter: 0.04 }), new_handwriting_style());
let wood = new_canvas();
wood.add(grain.call().erase_inside(outer, #{ fill_rule: "nonzero" }).erase_inside(cuts, #{ fill_rule: "nonzero" }).erase_inside(bevel), black);
wood.add(grain.call().erase_outside(inner, #{ fill_rule: "nonzero" }).erase_inside(cuts, #{ fill_rule: "nonzero" }), black);
// The frame round it and the wall either side.
let wall = new_canvas();
let jambs = new_path().append(new_rectangle(vec2(130, 540), 44, 1080)).append(new_rectangle(vec2(1070, 540), 44, 1080));
wall.add(jambs, inks::contour(DOOR_THRESHOLD_INK, 1.8));
wall.add(jambs.hatch(3.0, #{ angle: [1.1] }), inks::detail(DOOR_THRESHOLD_INK, 0.8));
for x in [40.0, 1110.0] { wall.add(new_rectangle(vec2(x + 25, 540), 50, 1080).hatch(4.0, #{ angle: [0.0], roughness: 1.0 }), inks::fine(DOOR_THRESHOLD_SEPIA, 0.8)); }
leaf.figures.add(wall).add(wood);

// Under it, the light, and in the light two feet: whoever stands behind.
let under = new_canvas();
let feet = [[512.0, 584.0], [636.0, 706.0]];
for f in feet {
	under.add(engraving::mass(shapes::closed([vec2(f[0], DOOR[1].y), vec2(f[1], DOOR[1].y), vec2(f[1] - 4, SILL), vec2(f[0] + 4, SILL)]), new_path(), DOOR_THRESHOLD_INK, 1.4));
}
under.add(new_line(vec2(DOOR[0].x, SILL), vec2(DOOR[1].x, SILL)), inks::contour(DOOR_THRESHOLD_INK, 2.2));
under.add(new_line(vec2(110, SILL + 14), vec2(1090, SILL + 14)), inks::contour(DOOR_THRESHOLD_INK, 1.4));
// The floor in front, dark but for where the light falls out, and the
// feet's shadows long across it.
let said = leaves::note("The night it came to my own door. Twenty knocks of three, and every one scored into the wood from the other side.", vec2(80, 1380), 1040, #{ ink: DOOR_THRESHOLD_INK, size: 27, turn: 0.004 });
let warned = leaves::note("Undo each by the watchers' night, its year and its month by turns: a star and its key make the third.", vec2(80, 1468), 1040, #{ size: 27, ink: DOOR_THRESHOLD_COLD, turn: -0.004 });
under.keep_bare(said.hole).keep_bare(warned.hole);
let edge = [vec2(-20, SILL + 14), vec2(1220, SILL + 14)];
for j in 0..=24 {
	let x = 1220.0 - j * 1240.0 / 24.0;
		let off = (x - 600.0) / 620.0;
	edge.push(vec2(x, 1350.0 + 26.0 * chance::either_way(104, j, 1) - 60.0 * off * off));
}
let floor = shapes::closed(edge);
let fan = shapes::shape([vec2(DOOR[0].x, SILL + 14), vec2(DOOR[1].x, SILL + 14), vec2(1220, 1560), vec2(-20, 1560)]);
let boards = new_path().append((-10..26).map(|j| {
	let foot = vec2(-900 + j * 110, 1800);
	let t = (SILL + 14 - VP.y) / (foot.y - VP.y);
	new_line(VP + (foot - VP) * t, foot)
}));
under.add(boards.erase_outside(floor), inks::detail(DOOR_THRESHOLD_INK, 1.0));
let shadows = new_path().append(feet.map(|f| {
	shapes::closed([vec2(f[0] + 4, SILL + 14), vec2(f[1] - 4, SILL + 14), vec2(600 + (f[1] - 600) * 2.4, 1560), vec2(600 + (f[0] - 600) * 2.4, 1560)])
}));
under.add(floor.hatch(4.4, #{ angle: [0.02], roughness: 1.0 }).erase_inside(fan), inks::fine(DOOR_THRESHOLD_INK, 0.8));
under.add(floor.hatch(3.0, #{ angle: [0.02, 2.4], roughness: 1.0 }).erase_outside(shadows, #{ fill_rule: "nonzero" }), inks::detail(DOOR_THRESHOLD_INK, 0.9));
leaf.figures.add(under);
leaf.figures.add(said.canvas).add(warned.canvas);

journal_entry.add(leaves::bind(leaf, ""));
