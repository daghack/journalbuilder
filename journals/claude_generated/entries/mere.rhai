// The Black Mere: a mere-keeper's night-book of the black water below the
// hall that never stirs, the shapes that turn beneath it, the knives of
// black glass kept for what comes up, and the hunt along its banks by
// night. The accounts and the secrets are placeholders for your own.
//
// Once a journal of 5 entries (mere_title, mere_soundings, mere_blades,
// mere_hunt, mere_deep), now one: a section for each, each starting from
// its own seed, its constants carrying its name (MERE_TITLE_INK).

import "lib/inks" as inks;
import "lib/chance" as chance;
import "lib/shapes" as shapes;
import "lib/leaves" as leaves;
import "lib/engraving" as engraving;
import "lib/gothic" as gothic;
import "lib/mere" as mb;

// ==== mere_title ====

// The title: the mere-keeper's frontispiece. An engraved plate: the black
// mere at night under a full moon, the far shore and the hall on it, and
// a sword of black glass standing point down in the water, its hilt a
// cross against the moon. The water lies dead still, the moon's road on
// it unbroken but where the blade's reflection falls; under the surface,
// faint, the slow turning of things far larger. Under the plate a motto
// in two founts, plain and blackletter, which is Bacon's way of hiding a
// word (baconian, kinds 2: a letter to five of the motto's).

seed(3101);

const MERE_TITLE_INK = mb::ink();
const MERE_TITLE_BLOOD = mb::blood();
const MERE_TITLE_SEPIA = mb::sepia();


// ---- the secret (chains/mere_title) ----

let hidden = chain("mere_title").run().get("motto.marks").value();

let leaf = mb::leaf("title", 31, #{ stains: 2, foxing: 120 });
let C = 600.0;
let PLATE = [vec2(130, 262), vec2(1070, 1180)];
let plate = shapes::closed([PLATE[0], vec2(PLATE[1].x, PLATE[0].y), PLATE[1], vec2(PLATE[0].x, PLATE[1].y)]);
let SHORE = 780.0;
let MOON = vec2(C, 470);
let MR = 118.0;

// ---- the sword, first: the rest is drawn behind it ----

let blade = gothic::sword(vec2(C, 548), vec2(C, SHORE + 150), 30.0, MERE_TITLE_INK, #{ black: true, guard: 150.0, grip: 112.0 });
let sword_shape = blade.shape;

// ---- the sky ----

let scene = new_canvas().keep_bare(sword_shape, #{ fill_rule: "nonzero" });
let sky_box = shapes::closed([PLATE[0], vec2(PLATE[1].x, PLATE[0].y), vec2(PLATE[1].x, SHORE), vec2(PLATE[0].x, SHORE)]);
let halo = new_circle(MOON, MR + 34);
let sky = new_path();
let y = PLATE[0].y + 4.0;
while y < SHORE {
	sky.append(new_line(vec2(PLATE[0].x, y + 0.8 * (y * 0.3).sin()), vec2(PLATE[1].x, y - 0.8 * (y * 0.21).sin())));
	y += if y < 420.0 { 4.2 } else { 5.6 };
}
scene.add(sky.erase_outside(sky_box).erase_inside(halo), inks::detail(MERE_TITLE_INK, 0.9));
// Its few stars, bare.
for k in 0..26 {
	let at = vec2(PLATE[0].x + 30 + (PLATE[1].x - PLATE[0].x - 60) * chance::of(31, k, 1), PLATE[0].y + 20 + 400 * chance::of(31, k, 2));
	if (at - MOON).length() < MR + 60 || (at.x - C).abs() < 90.0 { continue; }
	scene.add(new_circle(at, 1.0 + 2.2 * chance::of(31, k, 3) ** 2.0), inks::fill(MERE_TITLE_INK, 1.0));
}
// The moon: a ring and its seas, faint.
let moon = new_canvas().keep_bare(sword_shape, #{ fill_rule: "nonzero" });
moon.add(new_circle(MOON, MR), inks::contour(MERE_TITLE_INK, 1.6));
for sea in [[-34, -28, 30, 22], [26, 10, 38, 26], [-12, 44, 22, 16], [40, -46, 16, 12]] {
	let s = shapes::shape(shapes::ellipse_points(MOON + vec2(sea[0], sea[1]), sea[2], sea[3], 20));
	moon.add(s.hatch(3.0, #{ angle: [0.5], roughness: 0.8 }), inks::fine(MERE_TITLE_SEPIA, 0.8));
}
leaf.figures.add(scene).add(moon);

// ---- the far shore: low land, dead trees, the hall ----

let land = (0..=30).map(|j| {
	let x = PLATE[0].x + (PLATE[1].x - PLATE[0].x) * j / 30.0;
	vec2(x, SHORE - 18.0 - 14.0 * (x * 0.011 + 1.0).sin() - 8.0 * (x * 0.037).sin() - if x < 380.0 { 30.0 } else { 0.0 })
});
let ground = shapes::shape(land + [vec2(PLATE[1].x, SHORE + 2), vec2(PLATE[0].x, SHORE + 2)]);
let hall = new_path();
// The hall: a gable, a tower, one window lit.
hall.append(shapes::closed([vec2(196, SHORE - 50), vec2(196, SHORE - 112), vec2(246, SHORE - 150), vec2(296, SHORE - 112), vec2(296, SHORE - 50)]));
hall.append(shapes::closed([vec2(300, SHORE - 50), vec2(300, SHORE - 176), vec2(318, SHORE - 206), vec2(336, SHORE - 176), vec2(336, SHORE - 50)]));
let lit = new_rectangle(vec2(246, SHORE - 96), 10, 16);
let far = new_canvas().keep_bare(sword_shape, #{ fill_rule: "nonzero" });
let limbs = new_path().append(ground).append(hall);
let twigs = new_path();
for t in [[880.0, 0.9, 120.0, 4], [970.0, -0.7, 90.0, 9], [430.0, 0.5, 70.0, 2]] {
	let tree = gothic::bare_tree(vec2(t[0], SHORE - 26), -PI() / 2.0 + t[1] * 0.2, t[2], 9.0, 4, t[3]);
	for l in tree.limbs { limbs.append(shapes::shape(l)); }
	for tw in tree.twigs { twigs.append(new_curve(tw[0])); }
}
far.add(engraving::mass(limbs, lit, MERE_TITLE_INK, 1.4));
far.add(twigs, inks::contour(MERE_TITLE_INK, 1.1));
leaf.figures.add(far);

// ---- the water ----

let water = shapes::closed([vec2(PLATE[0].x, SHORE), vec2(PLATE[1].x, SHORE), PLATE[1], vec2(PLATE[0].x, PLATE[1].y)]);
// The blade's reflection: a dark column the moon's road breaks round.
let reflection = new_rectangle(vec2(C, SHORE + 200), 40, 400);
let road = engraving::moon_road(C, SHORE + 8.0, PLATE[1].y - 20.0, 70.0, 31, #{ split: 18.0 });
// Under it, turning: whorls cut so fine they're more felt than seen.
let deep = new_path().append([[330.0, 1050.0, 120.0, 1.8, 0.0], [850.0, 1000.0, 150.0, 2.2, 1.4], [600.0, 1140.0, 90.0, 1.5, 2.6], [980.0, 1150.0, 60.0, 1.3, 0.4], [220.0, 900.0, 50.0, 1.2, 3.0]].map(|w| {
	shapes::sliver(shapes::whorl_points(vec2(w[0], w[1]), w[2] * 0.12, w[2], w[3], 0.32, w[4]), 3.4)
}));
// Rings where something rose, round the blade.
let rings = new_path().append([46.0, 74.0, 110.0].map(|r| shapes::sliver(shapes::ellipse_points(vec2(C, SHORE + 8), r, r * 0.12, 60) + [vec2(C + r, SHORE + 8)], 2.6)));
// The far shore's light lying along the water under it.
for k in 0..22 {
	let x = PLATE[0].x + 20 + (PLATE[1].x - PLATE[0].x - 40) * chance::of(32, k, 1);
	let y = SHORE + 5 + 34.0 * chance::of(32, k, 2) ** 1.5;
	let half = 24.0 + 70.0 * chance::of(32, k, 3);
	if (x - C).abs() < 40.0 { continue; }
	rings.append(shapes::sliver([vec2(x - half, y), vec2(x, y + 0.3), vec2(x + half, y)], 2.4));
}
let pale = new_path().append(road).append(deep).append(rings);
let wet = new_canvas();
wet.add(engraving::black_water(water, pale, MERE_TITLE_INK, #{ gap: 3.0, weight: 2.3, seed: 3 }));
leaf.figures.add(wet);
leaf.figures.add(blade.canvas);

// The plate's rules.
let rules = new_canvas();
rules.add(plate, inks::contour(MERE_TITLE_INK, 2.4));
rules.add(new_rectangle((PLATE[0] + PLATE[1]) / 2.0, PLATE[1].x - PLATE[0].x + 22, PLATE[1].y - PLATE[0].y + 22), inks::detail(MERE_TITLE_INK, 1.1));
leaves::place(leaf, rules, 12);

// ---- the title ----

let words = new_canvas();
for line in [["THE", 104.0, 44.0], ["BLACK MERE", 190.0, 96.0]] {
	let written = write_line(line[0], vec2(0, 0), leaves::title_hand(line[2], MERE_TITLE_INK));
	let b = written.bounds();
	words.add(written.translate_by(vec2(C, line[1]) - b.center));
	leaves::clear(leaf, new_rectangle(vec2(C, line[1]), b.max.x - b.min.x + 30, b.max.y - b.min.y + 20), 6);
}
leaf.figures.add(words);

// ---- the motto, in two founts ----

// Each letter plain where its mark is 0, blackletter where it's 1; what
// isn't a letter, and letters past the marks, plain.
let motto = new_canvas();
let k = 0;
for (line, row) in ["THE WATER IS STILL, AND THE STILL", "WATER IS DEEP."] {
	let set = new_canvas();
	let x = 0.0;
	for ch in line.chars() {
		if ch == ' ' { x += 18.0; continue; }
		let letter = ch >= 'A' && ch <= 'Z';
		let ornate = letter && k < hidden.len() && hidden[k] == 1;
		if letter { k += 1; }
		let hand = if ornate { leaves::title_hand(40.0, MERE_TITLE_INK) } else { leaves::figures_hand(34.0, MERE_TITLE_INK) };
		let g = write_line(ch.to_string(), vec2(0, 0), hand);
		let b = g.bounds();
		set.add(g.translate_by(vec2(x - b.min.x, -b.max.y)));
		x += b.max.x - b.min.x + 5.0;
	}
	let sb = set.bounds();
	motto.add(set.translate_by(vec2(C - (sb.min.x + sb.max.x) / 2.0, 1262 + row * 58)));
}
leaves::place(leaf, motto, 10);

leaves::jot(leaf, "The mere-keeper's book, of Hollin Fen.", vec2(340, 1384), 760, #{ size: 29 });
leaves::jot(leaf, "Do not go down to the water at night.", vec2(300, 1446), 800, #{ size: 32, ink: MERE_TITLE_BLOOD, turn: -0.012 });

journal_entry.add(leaves::bind(leaf, content("mere"), #{ size: 20.0 }));

// ==== mere_soundings ====

// The mere: its soundings. On the left, the mere cut through as a
// surveyor draws it: the punt on the dead-still surface, the keeper
// leaning out with the lantern, and the line let down into black water
// between the banks, the banks giving out before any bottom; the line
// tagged at every fathom and cut at its end. What the tags say is the
// night's soundings, put through the reckoning board
// (straddling_checkerboard, key FATHOM, blanks 2 and 6). Below, turning,
// the flank of something larger than the hall. On the right, the chart:
// the mere in plan, its depths, the course out to where the line was
// cut, the board itself, and under the chart's title a line in the old
// way (autokey, primer the motto's hidden word).

seed(4101);

const MERE_SOUNDINGS_INK = mb::ink();
const MERE_SOUNDINGS_BLOOD = mb::blood();
const MERE_SOUNDINGS_SEPIA = mb::sepia();


// ---- the secrets (chains/mere_soundings) ----

let puzzle = chain("mere_soundings");
let secrets = puzzle.run();
let solved = puzzle.unlock(secrets);
let marked = secrets.get("soundings.cipher_text").value();
let under_title = secrets.text("chart.cipher_text");

// ---- the left page: the line ----

let leaf = mb::leaf("mere", 41, #{ foxing: 110, stains: 1 });
let SURF = 520.0;
let DEPTH = 1372.0;
let LX = 566.0;

// The banks in section: the earth either side, giving out as it goes
// down, so the mere has no bottom drawn.
// Narrowing, then opening out again beneath them: wider below than above.
let bank_l = [vec2(-10, SURF - 30), vec2(150, SURF - 20), vec2(230, SURF), vec2(268, 700), vec2(330, 900), vec2(352, 1050), vec2(300, 1180), vec2(160, 1280), vec2(40, DEPTH - 10), vec2(-10, DEPTH + 40)];
let bank_r = [vec2(1210, SURF - 40), vec2(1040, SURF - 24), vec2(960, SURF), vec2(930, 680), vec2(880, 860), vec2(862, 1030), vec2(910, 1170), vec2(1050, 1280), vec2(1170, DEPTH - 10), vec2(1210, DEPTH + 40)];
let earth = new_path().append(shapes::closed(bank_l)).append(shapes::closed(bank_r));
// The water's cut face, ending ragged below, where the drawing gives up.
let face = [vec2(0, SURF), vec2(1200, SURF)];
for j in 0..=24 {
	let x = 1200.0 - j * 50.0;
	face.push(vec2(x, DEPTH + 18.0 * chance::either_way(42, j, 1) - 10.0 * (x * 0.01).sin()));
}
let water = shapes::closed(face);

// What's left bare in the black: the line, its tags, its cut end, the
// eddies, and the flank of what turns below.
let tags = marked.map(|d, k| {
	[vec2(LX + 24, SURF + 44 + k * 40), d]
});
let LINE_END = SURF + 44 + marked.len() * 40 + 6;
let bare = new_path();
bare.append(shapes::sliver([vec2(LX, SURF + 2), vec2(LX + 2, (SURF + LINE_END) / 2.0), vec2(LX + 5, LINE_END)], 3.4));
for t in tags {
	bare.append(shapes::closed([t[0] + vec2(-14, -12), t[0] + vec2(16, -12), t[0] + vec2(16, 12), t[0] + vec2(-14, 12)]));
	bare.append(shapes::sliver([vec2(LX + 1, t[0].y - 3), t[0] + vec2(-8, -2), t[0] + vec2(-14, 0)], 2.0));
}
// The end, cut: the strands splayed.
for s in [-1.0, 0.0, 1.0] {
	bare.append(shapes::sliver([vec2(LX + 5, LINE_END - 4), vec2(LX + 5 + s * 5, LINE_END + 10), vec2(LX + 5 + s * 11, LINE_END + 20)], 2.0));
}
for w in [[420.0, 980.0, 70.0, 1.6, 0.3], [740.0, 1150.0, 90.0, 1.9, 2.0], [480.0, 1260.0, 50.0, 1.3, 4.0], [760.0, 760.0, 46.0, 1.2, 1.1]] {
	bare.append(shapes::sliver(shapes::whorl_points(vec2(w[0], w[1]), w[2] * 0.1, w[2], w[3], 0.45, w[4]), 4.2));
}
// The flank: ridged, curving up out of the dark to the right, vast.
let FLANK = vec2(1180, 1530);
for k in 0..6 {
	let r = 430.0 + k * 22.0;
	let pts = (0..=40).map(|j| {
		let a = PI() * (1.02 + 0.42 * j / 40.0);
		FLANK + vec2(a.cos() * r, a.sin() * r * 0.9) + vec2(0, 6.0 * (j * 0.9 + k).sin())
	});
	bare.append(shapes::sliver(pts, if k == 0 { 6.0 } else { 3.6 }));
}
let wet = new_canvas();
wet.add(engraving::black_water(water, bare.copy().append(earth), MERE_SOUNDINGS_INK, #{ gap: 2.8, weight: 2.0, seed: 41 }));
// The earth either side, hatched, stones in it, roots near the top.
let ground = new_canvas();
let face_cut = |p| p.erase_outside(water, #{ fill_rule: "nonzero" });
let banks = earth.copy();
ground.add(face_cut.call(earth.hatch(3.4, #{ angle: [0.9], roughness: 1.2, fill_rule: "nonzero" })), inks::detail(MERE_SOUNDINGS_INK, 0.9));
ground.add(face_cut.call(earth.hatch(5.0, #{ angle: [2.4], roughness: 1.2, fill_rule: "nonzero" })), inks::fine(MERE_SOUNDINGS_SEPIA, 0.8));
let stones = new_path().append((0..34).map(|k| {
	let side = if k % 2 == 0 { 0 } else { 1 };
	let y = SURF + 40 + 560 * chance::of(43, k, 1);
	let x = if side == 0 { 30 + 180 * chance::of(43, k, 2) } else { 1000 + 170 * chance::of(43, k, 2) };
	shapes::closed(shapes::ellipse_points(vec2(x, y), 6 + 12 * chance::of(43, k, 3), 4 + 7 * chance::of(43, k, 4), 12))
}));
ground.add(engraving::mass(stones, new_path(), MERE_SOUNDINGS_INK, 1.2));
leaf.figures.add(ground).add(wet);
// The banks' edge against the water.
leaf.figures.add(new_canvas().add(new_curve(bank_l.extract(1, 8)), inks::contour(MERE_SOUNDINGS_INK, 2.0)).add(new_curve(bank_r.extract(1, 8)), inks::contour(MERE_SOUNDINGS_INK, 2.0)));

// What the tags read, in the red of the tally.
let tagged = new_canvas();
for t in tags {
	tagged.add(leaves::centred(t[1].to_string(), t[0] + vec2(1, 0), leaves::figures_hand(20.0, MERE_SOUNDINGS_BLOOD)));
}
leaf.figures.add(tagged);

// ---- above the water: the sky, the punt, the keeper, the lantern ----

let LANTERN = vec2(812, 318);
let punt = shapes::closed([vec2(330, SURF - 30), vec2(800, SURF - 30), vec2(782, SURF - 2), vec2(352, SURF - 2)]);
// The keeper, kneeling, cloaked, leaning out over the line.
let keeper = new_path();
keeper.append(new_tube([vec2(640, SURF - 30), vec2(628, SURF - 84), vec2(598, SURF - 124)], [64.0, 58.0, 40.0]));
keeper.append(shapes::closed(shapes::ellipse_points(vec2(584, SURF - 138), 22, 24, 20)));
keeper.append(new_tube([vec2(592, SURF - 146), vec2(608, SURF - 164), vec2(630, SURF - 172)], [34.0, 16.0, 2.0]));
keeper.append(new_tube([vec2(606, SURF - 112), vec2(584, SURF - 82), vec2(LX + 4, SURF - 52)], [16.0, 12.0, 10.0]));
let pole = new_tube([vec2(780, SURF - 30), vec2(800, SURF - 160), LANTERN + vec2(-4, -50)], [7.0, 6.0, 5.0]);
let lamp = shapes::closed([LANTERN + vec2(-13, -20), LANTERN + vec2(13, -20), LANTERN + vec2(16, 18), LANTERN + vec2(-16, 18)]);
let lit = new_rectangle(LANTERN + vec2(0, 1), 16, 22);
let shapes = new_path().append(punt).append(keeper).append(pole).append(lamp);
let sky = new_path();
let y = 40.0;
while y < SURF - 2.0 {
	sky.append(new_line(vec2(0, y + 0.8 * (y * 0.3).sin()), vec2(1200, y - 0.8 * (y * 0.21).sin())));
	y += if y < 260.0 { 4.6 } else { 6.0 };
}
let glow = new_circle(LANTERN, 120);
let MOON = vec2(1010, 150);
let moon = art::moon(MOON, 48, 0.18);
let said = leaves::note("Out to the middle, the night it was stillest. Sixty fathoms of line and nothing took it; and it came up cut, as by a blade.", vec2(70, 62), 760, #{ ink: MERE_SOUNDINGS_INK, size: 28, turn: 0.004 });
let sky_shape = shapes::closed([vec2(0, 30), vec2(1200, 30), vec2(1200, SURF - 2), vec2(0, SURF - 2)]);
// The night, behind the punt and the keeper.
let night = new_canvas().keep_bare(shapes, #{ fill_rule: "nonzero" });
night.add(sky.erase_outside(sky_shape).erase_inside(glow).erase_inside(said.hole).erase_inside(new_circle(MOON, 66)).erase_inside(banks, #{ fill_rule: "nonzero" }), inks::fine(MERE_SOUNDINGS_SEPIA, 0.8));
night.add(new_canvas().add(moon, #{ outline: inks::contour(MERE_SOUNDINGS_INK, 1.4), terminator: inks::contour(MERE_SOUNDINGS_INK, 1.2) }));
if !moon.dark.is_empty { night.add(inks::solid(moon.dark, 2.4), inks::fill(MERE_SOUNDINGS_INK, 2.4)); }
// The lantern's light: rays, the pane bare.
let rays = new_path().append((0..18).map(|j| {
	let a = 2.0 * PI() * j / 18.0;
	new_line(LANTERN + shapes::polar(a) * 34, LANTERN + shapes::polar(a) * (if j % 2 == 0 { 96.0 } else { 70.0 }))
}));
night.add(rays, inks::fine(MERE_SOUNDINGS_INK, 0.8));
leaf.figures.add(night);
let boat = new_canvas();
boat.add(engraving::mass(shapes, lit, MERE_SOUNDINGS_INK, 1.3));
// The line from the keeper's hand down to the water.
boat.add(new_line(vec2(LX + 4, SURF - 50), vec2(LX, SURF + 2)), inks::contour(MERE_SOUNDINGS_INK, 1.4));
leaf.figures.add(boat);
// Reeds on both banks, black against the sky.
let rushes = new_canvas();
rushes.add(engraving::mass(gothic::reeds(SURF - 18, 10, 220, 170, 26, 41).append(gothic::reeds(SURF - 22, 980, 1190, 190, 26, 42)), new_path(), MERE_SOUNDINGS_INK, 1.2));
leaf.figures.add(rushes);
leaf.figures.add(said.canvas);

leaves::jot(leaf, "Marked as it came up, a fathom at a time. Read it by the board.", vec2(80, 1430), 1040, #{ size: 28, ink: MERE_SOUNDINGS_BLOOD, turn: -0.004 });

journal_entry.add(leaves::bind(leaf, ""));

// ---- the right page: the chart ----

let leaf = mb::leaf("chart", 43, #{ foxing: 130, stains: 2 });
let O = vec2(600, 700);
let shore = (0..72).map(|j| {
	let a = 2.0 * PI() * j / 72.0;
	let r = 1.0 + 0.08 * (3.0 * a + 1.0).sin() + 0.05 * (5.0 * a).sin() + 0.025 * chance::either_way(44, j, 1);
	O + vec2(a.cos() * 430.0 * r, a.sin() * 400.0 * r)
});
let lake = shapes::closed(shore);
let DEEP = vec2(624, 734);
let deep_pts = (0..30).map(|j| {
	let a = 2.0 * PI() * j / 30.0;
	DEEP + vec2(a.cos(), a.sin() * 0.8) * (104.0 + 16.0 * (4.0 * a).sin() + 8.0 * chance::either_way(45, j, 1))
});
let deep = shapes::closed(deep_pts);
let JETTY = shore[44];
// The course out: dashes from the jetty to the deep's edge.
let course = new_path();
let from = JETTY + (O - JETTY).normalized() * 40.0;
let to = DEEP + (from - DEEP).normalized() * 124.0;
let steps = ((to - from).length() / 22.0).to_int();
for k in 0..steps {
	let a = from + (to - from) * (k * 1.0 / steps);
	course.append(new_line(a, a + (to - from).normalized() * 11.0));
}
// The soundings: depths rising toward the deep, kept off the course.
let depths = new_canvas();
let kept = new_path().append(deep);
let placed_at = [];
for k in 0..60 {
	let a = 2.0 * PI() * chance::of(46, k, 1);
	let f = 0.15 + 0.8 * chance::of(46, k, 2);
	let at = O + vec2(a.cos() * 400.0 * f, a.sin() * 370.0 * f);
	let near_course = false;
	for j in 0..=10 { if (at - (from + (to - from) * (j / 10.0))).length() < 34.0 { near_course = true; } }
	let crowded = false;
	for q in placed_at { if (at - q).length() < 46.0 { crowded = true; } }
	if (at - DEEP).length() < 150.0 || near_course || crowded { continue; }
	placed_at.push(at);
	let fathoms = (4.0 + 54.0 * (1.0 - ((at - DEEP).length() / 460.0)).max(0.0) ** 1.6 + 3.0 * chance::of(46, k, 3)).to_int();
	let placed = leaves::centred(fathoms.to_string(), at, leaves::figures_hand(18.0, MERE_SOUNDINGS_INK));
	let pb = placed.bounds();
	let box = new_rectangle(at, pb.max.x - pb.min.x + 10, pb.max.y - pb.min.y + 8);
	depths.add(placed);
	kept.append(box);
}
// The water ruled as a chart rules it; the deep left black.
let ruling = new_path();
let y = O.y - 440.0;
while y < O.y + 440.0 {
	ruling.append(new_line(vec2(O.x - 480, y), vec2(O.x + 480, y)));
	y += 7.0;
}
let chart = new_canvas();
chart.add(ruling.erase_outside(lake, #{ fill_rule: "nonzero" }).erase_inside(kept, #{ fill_rule: "nonzero" }), inks::fine(MERE_SOUNDINGS_SEPIA, 0.8));
let swirl = new_path().append([[DEEP + vec2(-30, -10), 50.0, 1.6, 0.0], [DEEP + vec2(40, 30), 36.0, 1.3, 2.0]].map(|w| {
	shapes::sliver(shapes::whorl_points(w[0], 4.0, w[1], w[2], 0.8, w[3]), 2.6)
}));
chart.add(engraving::black_water(deep, swirl, MERE_SOUNDINGS_INK, #{ gap: 2.6, weight: 1.9, seed: 43 }));
chart.add(deep, inks::contour(MERE_SOUNDINGS_INK, 1.6));
chart.add(lake, inks::contour(MERE_SOUNDINGS_INK, 2.2));
// Hachures round the shore, short strokes out from the water.
let hachures = new_path().append((0..216).map(|k| {
	let t = k / 216.0 * 72.0;
	let j = t.floor().to_int();
	let f = t - j;
	let p = shore[j % 72] + (shore[(j + 1) % 72] - shore[j % 72]) * f;
	let out = (p - O).normalized();
	new_line(p + out * 3, p + out * (10.0 + 10.0 * chance::of(47, k, 1)))
}));
chart.add(hachures, inks::detail(MERE_SOUNDINGS_INK, 0.9));
chart.add(depths);
chart.add(course, inks::contour(MERE_SOUNDINGS_INK, 1.4));
let cross = new_path().append(new_line(to + vec2(-12, -12), to + vec2(12, 12))).append(new_line(to + vec2(12, -12), to + vec2(-12, 12)));
chart.add(cross, inks::contour(MERE_SOUNDINGS_BLOOD, 2.2));
// The hall, in plan, and its stair down to the jetty.
let hall = shapes::closed([JETTY + vec2(-130, -150), JETTY + vec2(-30, -150), JETTY + vec2(-30, -70), JETTY + vec2(-130, -70)]);
chart.add(hall, inks::contour(MERE_SOUNDINGS_INK, 1.8));
chart.add(hall.hatch(3.0, #{ angle: [0.8] }), inks::detail(MERE_SOUNDINGS_INK, 0.8));
chart.add(new_line(JETTY + vec2(-80, -70), JETTY), inks::detail(MERE_SOUNDINGS_INK, 1.2));
chart.add(new_line(JETTY + vec2(-6, -6), JETTY + (O - JETTY).normalized() * 40.0 + vec2(-6, -6)), inks::contour(MERE_SOUNDINGS_INK, 1.6));
chart.add(new_line(JETTY + vec2(6, 6), JETTY + (O - JETTY).normalized() * 40.0 + vec2(6, 6)), inks::contour(MERE_SOUNDINGS_INK, 1.6));
// Tufts of reed round the margins.
let tufts = new_path();
for k in 0..70 {
	let j = (chance::of(48, k, 1) * 72.0).floor().to_int() % 72;
	let p = shore[j] + (shore[j] - O).normalized() * (20.0 + 30.0 * chance::of(48, k, 2));
	for d in [-1.0, 0.0, 1.0] { tufts.append(new_line(p, p + vec2(d * 4.0, -10.0 - 4.0 * chance::of(48, k, 3)))); }
}
chart.add(tufts.erase_inside(hall), inks::detail(MERE_SOUNDINGS_INK, 0.9));
leaves::place(leaf, chart, 10);

// A compass rose, its points half dark.
let rose = new_canvas();
let R = vec2(1060, 1240);
let dark_halves = new_path();
let points_out = new_path();
for k in 0..8 {
	let a = -PI() / 2.0 + k * PI() / 4.0;
	let len = if k % 2 == 0 { 86.0 } else { 50.0 };
	let way = shapes::polar(a);
	let side = vec2(-way.y, way.x);
	let tip = R + way * len;
	points_out.append(shapes::shape([R + side * 12.0, tip, R - side * 12.0]));
	dark_halves.append(shapes::closed([R, tip, R + side * 12.0]));
}
rose.add(points_out, inks::contour(MERE_SOUNDINGS_INK, 1.4));
rose.add(engraving::mass(dark_halves, new_path(), MERE_SOUNDINGS_INK, 1.2));
rose.add(new_circle(R, 30), inks::detail(MERE_SOUNDINGS_INK, 1.0));
let n = write_line("N", vec2(0, 0), leaves::figures_hand(24.0, MERE_SOUNDINGS_INK));
let nb_ = n.bounds();
rose.add(n.translate_by(R + vec2(0, -106) - nb_.center));
leaves::place(leaf, rose, 8);

// The reckoning board: ten columns, its top row's two blanks heading
// the rows below. A dash is a space.
let reckoning = new_canvas();
let order = [];
let all = solved.get("soundings.key").value();
for s in 0..27 { all.push(s); }
for s in all { if !order.contains(s) { order.push(s); } }
let cell = 34.0;
let B0 = vec2(780, 70);
let top_cols = [0, 1, 3, 4, 5, 7, 8, 9];
let put = |text, at, ink| leaves::centred(text, at, leaves::figures_hand(21.0, ink));
for d in 0..10 { reckoning.add(put.call(d.to_string(), B0 + vec2((d + 1.5) * cell, cell * 0.5), MERE_SOUNDINGS_INK)); }
for (name, row) in ["2", "6"] {
	reckoning.add(put.call(name, B0 + vec2(cell * 0.5, (row + 2.5) * cell), MERE_SOUNDINGS_INK));
}
for (s, n) in order {
	let at = if n < 8 { B0 + vec2((top_cols[n] + 1.5) * cell, 1.5 * cell) } else if n < 18 { B0 + vec2((n - 8 + 1.5) * cell, 2.5 * cell) } else { B0 + vec2((n - 18 + 1.5) * cell, 3.5 * cell) };
	let ch = if s == 0 { "-" } else { "-ABCDEFGHIJKLMNOPQRSTUVWXYZ".sub_string(s, 1) };
	reckoning.add(put.call(ch, at, MERE_SOUNDINGS_INK));
}
let grid = new_path().append((0..=4).map(|r| new_line(B0 + vec2(0, r * cell), B0 + vec2(11.0 * cell, r * cell))));
for c in 0..=11 { grid.append(new_line(B0 + vec2(c * cell, 0), B0 + vec2(c * cell, 4.0 * cell))); }
reckoning.add(grid, inks::detail(MERE_SOUNDINGS_INK, 1.0));
reckoning.add(new_rectangle(B0 + vec2(5.5 * cell, 2.0 * cell), 11.0 * cell + 10, 4.0 * cell + 10), inks::contour(MERE_SOUNDINGS_INK, 1.8));
leaves::place(leaf, reckoning, 10);

// The cartouche: the chart's title, and under it the line in the old way.
let cart = new_canvas();
let CC = vec2(560, 1262);
let scroll = new_path();
scroll.append(new_rectangle(CC, 700, 128));
for s in [-1.0, 1.0] {
	let end = CC + vec2(s * 350, 0);
	scroll.append(new_curve([end + vec2(0, -64), end + vec2(s * 30, -60), end + vec2(s * 34, -30), end + vec2(s * 14, -24), end + vec2(s * 10, -40)]));
	scroll.append(new_curve([end + vec2(0, 64), end + vec2(s * 30, 60), end + vec2(s * 34, 30), end + vec2(s * 14, 24), end + vec2(s * 10, 40)]));
}
cart.add(scroll, inks::contour(MERE_SOUNDINGS_INK, 1.8));
cart.add(new_rectangle(CC, 680, 108), inks::detail(MERE_SOUNDINGS_INK, 1.0));
let title = write_line("THE MERE AT HOLLIN", vec2(0, 0), leaves::title_hand(38.0, MERE_SOUNDINGS_INK));
let tb = title.bounds();
cart.add(title.translate_by(CC + vec2(0, -22) - tb.center));
cart.add(leaves::centred(under_title, CC + vec2(0, 30), leaves::figures_hand(28.0, MERE_SOUNDINGS_BLOOD)));
leaves::place(leaf, cart, 10);

leaves::jot(leaf, "From the hall stair. Where the cross is, the line went down and came up cut.", vec2(70, 64), 640, #{ size: 27, turn: 0.006 });
leaves::jot(leaf, "Under the title, in the old way: each letter keyed by the one before, the first by the word the motto hides.", vec2(70, 1366), 1060, #{ size: 27, ink: MERE_SOUNDINGS_BLOOD, turn: -0.004 });

journal_entry.add(leaves::bind(leaf, content("mere"), #{ size: 20.0 }));

// ==== mere_blades ====

// The blades. On the left, the rail in the passage where the blades hang:
// steel for the rest, black glass for what comes up out of the water. Cut
// along the rail in stabs and slashes, a word (morse_code); and pinned to
// the boards by a knife through it, the leather strip that was wound on
// his grandfather's grip, written while it was wound (scytale, a grip of
// four faces). On the right, the guard of that sword, pierced, and the
// plate it was made to lie on (turning_grille): laid on it notch up, its
// holes show nine letters; turned a quarter, nine more, and twice again.

seed(5101);

const MERE_BLADES_INK = mb::ink();
const MERE_BLADES_BLOOD = mb::blood();
const MERE_BLADES_SEPIA = mb::sepia();


// ---- the secrets (chains/mere_blades) ----

let secrets = chain("mere_blades").run();
let cut = secrets.get("rail.marks").value();
let strip = secrets.text("strip.cipher_text");
let plate_text = secrets.text("guard.cipher_text");
let holes = secrets.get("guard.grille").value().holes;

// Filled in red: a cut, a stab.
let red = |c, shapes| { c.add(inks::solid(shapes, 1.1), inks::fill(MERE_BLADES_BLOOD, 1.1)); c.add(shapes, inks::contour(MERE_BLADES_BLOOD, 1.0)); };

// ---- the left page: the rail ----

let leaf = mb::leaf("blades", 51, #{ foxing: 100, stains: 1 });
let RAIL = 252.0;
let SX = 300.0;
let SWORD_X = 820.0;

// What hangs, worked out first: the wall is drawn behind them.
let sword = gothic::sword(vec2(SWORD_X, 600), vec2(SWORD_X, 1330), 46.0, MERE_BLADES_INK, #{ guard: 170.0, grip: 150.0 });
let knives = [gothic::glass_knife(vec2(500, 420), vec2(500, 760), 58.0, 120.0, 3, MERE_BLADES_INK), gothic::glass_knife(vec2(610, 470), vec2(624, 840), 64.0, 130.0, 8, MERE_BLADES_INK)];
let pin = gothic::glass_knife(vec2(SX + 96, 330), vec2(SX - 4, 404), 40.0, 90.0, 5, MERE_BLADES_INK);
// The strip: a length of leather, notched at its end, a little twisted.
let STOP = 1250.0;
let left_edge = [];
let right_edge = [];
for j in 0..=20 {
	let y = 380.0 + (STOP - 380.0) * j / 20.0;
	let x = SX + 8.0 * (y * 0.008).sin();
	let half = 24.0 - 3.0 * (y * 0.011 + 1.0).sin();
	left_edge.push(vec2(x - half, y));
	right_edge.push(vec2(x + half, y));
}
let back = shapes::reversed(right_edge);
let leather = shapes::closed(left_edge + [vec2(SX, STOP - 22)] + back);
let hanging = new_path().append(sword.shape).append(leather).append(pin.shape);
for k in knives { hanging.append(k.shape); }

// The wall: boards, their grain, knots, the dark coming down from above,
// behind what hangs.
let wall = new_canvas().keep_bare(hanging, #{ fill_rule: "nonzero" });
let boards = new_path();
let grain = new_path();
for k in 0..11 {
	let x = 40.0 + k * 112.0;
	boards.append(new_line(vec2(x, RAIL + 40), vec2(x + 3, 1380)));
	for g in 0..5 {
		let gx = x + 18.0 + g * 19.0 + 6.0 * chance::either_way(52, k * 10 + g, 1);
		let pts = (0..=14).map(|j| {
			let y = RAIL + 40 + (1380 - RAIL - 40) * j / 14.0;
			vec2(gx + 3.0 * (y * 0.02 + g + k).sin(), y)
		});
		grain.append(new_polyline(pts));
	}
}
// Moonlight from the left: each blade's shadow on the boards.
let thrown = new_path().append([sword.shape, leather, knives[0].shape, knives[1].shape].map(|p| p.translated(vec2(30, 16))));
let shade = thrown.hatch(3.2, #{ angle: [2.2], roughness: 0.8, fill_rule: "nonzero" });
let wall_area = shapes::closed([vec2(20, RAIL + 30), vec2(1180, RAIL + 30), vec2(1180, 1390), vec2(20, 1390)]);
let on_wall = |p| p.erase_outside(wall_area);
wall.add(on_wall.call(boards), inks::detail(MERE_BLADES_INK, 1.2));
wall.add(on_wall.call(grain), inks::fine(MERE_BLADES_SEPIA, 0.8));
wall.add(on_wall.call(shade), inks::detail(MERE_BLADES_INK, 0.8));
// The dark coming up from the floor and in from the far side, in layers.
for layer in [[1000.0, 900.0, 5.6, 0.3], [1130.0, 980.0, 4.4, 2.0], [1250.0, 1060.0, 3.4, 1.2]] {
	let gloom = new_path();
	gloom.append(shapes::closed([vec2(20, layer[0]), vec2(1180, layer[0] - 120), vec2(1180, 1390), vec2(20, 1390)]));
	gloom.append(shapes::closed([vec2(layer[1] + 80, RAIL + 30), vec2(1180, RAIL + 30), vec2(1180, layer[0]), vec2(layer[1] + 160, layer[0])]));
	wall.add(on_wall.call(gloom.hatch(layer[2], #{ angle: [layer[3]], roughness: 1.0, fill_rule: "nonzero" })), inks::detail(MERE_BLADES_INK, 0.8));
}
leaf.figures.add(wall);

// The rail, with its pegs, and the word cut along it.
let rail = new_canvas();
let beam = new_rectangle(vec2(600, RAIL), 1060, 64);
rail.add(beam, inks::contour(MERE_BLADES_INK, 2.2));
let beam_grain = new_path().append((0..6).map(|g| {
	let pts = (0..=30).map(|j| {
		let x = 70.0 + 1060.0 * j / 30.0;
		vec2(x, RAIL - 26 + g * 10 + 2.0 * (x * 0.013 + g * 2.0).sin())
	});
	new_polyline(pts)
}));
rail.add(beam_grain, inks::fine(MERE_BLADES_SEPIA, 0.8));
rail.add(new_rectangle(vec2(600, RAIL + 30), 1060, 8).hatch(2.0, #{ angle: [0.0] }), inks::detail(MERE_BLADES_INK, 0.9));
let pegs = new_path().append([SWORD_X, 500.0, 616.0].map(|x| shapes::closed(shapes::ellipse_points(vec2(x, RAIL + 44), 9, 9, 12))));
rail.add(engraving::mass(pegs, new_path(), MERE_BLADES_INK, 1.2));
// The marks: a stab is a puncture, a slash a long cut, letters apart.
let widths = cut.map(|m| if m == 1 { 14.0 } else if m == 2 { 42.0 } else { 26.0 });
let total = 0.0;
for w in widths { total += w + 9.0; }
let x = 600.0 - total / 2.0;
let stabs = new_path();
for (m, k) in cut {
	let w = widths[k];
	let mid = vec2(x + w / 2.0, RAIL - 2 + 3.0 * chance::either_way(53, k, 1));
	if m == 1 {
		stabs.append(shapes::closed([mid + vec2(0, -9), mid + vec2(4, 0), mid + vec2(0, 9), mid + vec2(-4, 0)]));
	} else if m == 2 {
		stabs.append(shapes::sliver([mid + vec2(-w / 2.0, 5), mid + vec2(0, 0.5), mid + vec2(w / 2.0, -5)], 6.0));
	}
	x += w + 9.0;
}
red.call(rail, stabs);
leaf.figures.add(rail);

// The cords the blades hang by.
let cords = new_path();
cords.append(new_line(vec2(SWORD_X, RAIL + 50), sword.back + vec2(-12, 16))).append(new_line(vec2(SWORD_X, RAIL + 50), sword.back + vec2(12, 16)));
cords.append(new_line(vec2(500, RAIL + 50), vec2(496, 304))).append(new_line(vec2(616, RAIL + 50), vec2(604, 344)));
leaf.figures.add(new_canvas().add(cords, inks::contour(MERE_BLADES_INK, 1.2)));
leaf.figures.add(sword.canvas);
// The grip squared off: four faces, the groove the strip ran in.
let faces = new_path().append([-1.0, 1.0].map(|s| new_line(vec2(SWORD_X + s * 8, 600 - 6), vec2(SWORD_X + s * 8, 600 - 144))));
leaf.figures.add(new_canvas().add(faces, inks::detail(MERE_BLADES_INK, 1.0)));
for k in knives { leaf.figures.add(k.canvas); }

// The strip, its letters, and the knife through it.
let hide = new_canvas();
hide.add(leather, inks::contour(MERE_BLADES_INK, 1.6));
hide.add(leather.hatch(4.0, #{ angle: [1.4], roughness: 1.0 }).erase_inside(pin.shape, #{ fill_rule: "nonzero" }), inks::fine(MERE_BLADES_SEPIA, 0.9));
let letters = new_canvas();
for (ch, k) in strip.chars() {
	let g = write_line(ch.to_string(), vec2(0, 0), leaves::figures_hand(30.0, MERE_BLADES_BLOOD));
	let b = g.bounds();
	let at = vec2(SX + 8.0 * ((440.0 + k * 62.0) * 0.008).sin(), 440.0 + k * 62.0);
	letters.add(g.translate_by(at - b.center));
}
leaf.figures.add(hide).add(letters).add(pin.canvas);

leaves::jot(leaf, "Black glass for what comes up out of the water. Steel for the rest.", vec2(70, 64), 1060, #{ size: 28, turn: 0.004 });
leaves::jot(leaf, "The strip off his grip, written while it was wound: wind it on four faces and read along. The rail is cut in stabs and slashes.", vec2(70, 1420), 1060, #{ size: 27, ink: MERE_BLADES_BLOOD, turn: -0.004 });

journal_entry.add(leaves::bind(leaf, ""));

// ---- the right page: the guard and its plate ----

let leaf = mb::leaf("guard", 53, #{ foxing: 120, stains: 1 });
let G = vec2(600, 540);
let GR = 300.0;
let CELL = 60.0;
let cell_at = |n, centre, cell| centre + vec2((n % 6 - 2.5) * cell, (n / 6 - 2.5) * cell);
let guard = new_canvas();
let openings = new_path().append(holes.map(|n| {
	let at = cell_at.call(n, G, CELL);
	shapes::closed([at + vec2(-21, -21), at + vec2(21, -21), at + vec2(21, 21), at + vec2(-21, 21)])
}));
let disc = shapes::closed(shapes::ellipse_points(G, GR, GR, 120));
// The blade's slot, above the holes, where the tang went through.
let slot = shapes::closed([G + vec2(0, -268), G + vec2(22, -224), G + vec2(0, -200), G + vec2(-22, -224)]);
let through = new_path().append(openings).append(slot);
// The steel shaded across, the light off its upper left.
guard.add(disc.hatch(3.6, #{ angle: [0.0], roughness: 0.4 }).erase_inside(through, #{ fill_rule: "nonzero" }), inks::detail(MERE_BLADES_INK, 0.8));
// The ring inside the rim, darker.
let band = shapes::closed(shapes::ellipse_points(G, GR - 32, GR - 32, 120));
guard.add(disc.hatch(2.4, #{ angle: [0.8], roughness: 0.4 }).erase_inside(band, #{ fill_rule: "nonzero" }), inks::detail(MERE_BLADES_INK, 0.9));
// Ripples engraved on its face, round the holes.
let ripples = new_path().append([70.0, 120.0, 170.0, 220.0, 250.0].map(|r| new_circle(G, r)));
guard.add(ripples.erase_inside(through, #{ fill_rule: "nonzero" }).erase_inside(new_rectangle(G, 6.0 * CELL + 16, 6.0 * CELL + 16)), inks::fine(MERE_BLADES_SEPIA, 0.9));
// The rim: a band of waves breaking.
let rim = new_path().append((0..48).map(|k| {
	let a = 2.0 * PI() * k / 48.0;
	let way = shapes::polar(a);
	let along = vec2(-way.y, way.x);
	let at = G + way * (GR - 16);
	new_curve([at - along * 16 - way * 8, at - along * 4 + way * 6, at + along * 8 + way * 2, at + along * 4 - way * 4])
}));
guard.add(rim, inks::detail(MERE_BLADES_INK, 1.1));
guard.add(disc, inks::contour(MERE_BLADES_INK, 2.6));
guard.add(new_circle(G, GR - 32), inks::contour(MERE_BLADES_INK, 1.4));
// Each hole's inner walls, dark on two sides.
let walls = new_path();
for n in holes {
	let at = cell_at.call(n, G, CELL);
	walls.append(shapes::closed([at + vec2(-21, -21), at + vec2(21, -21), at + vec2(16, -16), at + vec2(-16, -16)]));
	walls.append(shapes::closed([at + vec2(-21, -21), at + vec2(-16, -16), at + vec2(-16, 21), at + vec2(-21, 21)]));
}
guard.add(engraving::mass(walls, new_path(), MERE_BLADES_INK, 1.0));
guard.add(openings, inks::contour(MERE_BLADES_INK, 1.3));
guard.add(engraving::mass(slot, new_path(), MERE_BLADES_INK, 1.2));
// The grid it was cut to, faint, as the smith scored it.
let scored = new_path();
for k in 0..=6 {
	scored.append(new_line(G + vec2(-3.0 * CELL, (k - 3) * CELL), G + vec2(3.0 * CELL, (k - 3) * CELL)));
	scored.append(new_line(G + vec2((k - 3) * CELL, -3.0 * CELL), G + vec2((k - 3) * CELL, 3.0 * CELL)));
}
guard.add(scored.erase_inside(through, #{ fill_rule: "nonzero" }), inks::pencil(MERE_BLADES_SEPIA, 0.9));
// The notch at its top, and the way it turns.
let notch = shapes::closed([G + vec2(-12, -GR - 22), G + vec2(12, -GR - 22), G + vec2(0, -GR + 2)]);
red.call(guard, notch);
let turning = new_polyline(shapes::arc_points(G, GR + 40, -PI() / 2.0 + 0.25, -PI() / 2.0 + 0.95, 20));
guard.add(turning, inks::contour(MERE_BLADES_BLOOD, 1.8));
let head_at = G + vec2((-PI() / 2.0 + 0.95).cos(), (-PI() / 2.0 + 0.95).sin()) * (GR + 40);
let along = vec2(-(-PI() / 2.0 + 0.95).sin(), (-PI() / 2.0 + 0.95).cos());
red.call(guard, shapes::closed([head_at + along * 16, head_at + (head_at - G).normalized() * 9, head_at - (head_at - G).normalized() * 9]));
leaves::place(leaf, guard, 14);

// The plate it lies on: steel, bevelled, the letters cut in rows.
let P = vec2(600, 1132);
let PC = 60.0;
let plate = new_canvas();
let face = new_rectangle(P, 6.0 * PC + 40, 6.0 * PC + 40);
plate.add(face, inks::contour(MERE_BLADES_INK, 2.4));
plate.add(new_rectangle(P, 6.0 * PC + 16, 6.0 * PC + 16), inks::contour(MERE_BLADES_INK, 1.2));
let bevel = shapes::closed([P + vec2(-3.0 * PC - 20, 3.0 * PC + 20), P + vec2(3.0 * PC + 20, 3.0 * PC + 20), P + vec2(3.0 * PC + 8, 3.0 * PC + 8), P + vec2(-3.0 * PC - 8, 3.0 * PC + 8)])
	.append(shapes::closed([P + vec2(3.0 * PC + 20, -3.0 * PC - 20), P + vec2(3.0 * PC + 20, 3.0 * PC + 20), P + vec2(3.0 * PC + 8, 3.0 * PC + 8), P + vec2(3.0 * PC + 8, -3.0 * PC - 8)]));
plate.add(bevel.hatch(2.2, #{ angle: [0.8], fill_rule: "nonzero" }), inks::detail(MERE_BLADES_INK, 0.9));
let rules = new_path();
for k in 1..6 {
	rules.append(new_line(P + vec2(-3.0 * PC, (k - 3) * PC), P + vec2(3.0 * PC, (k - 3) * PC)));
	rules.append(new_line(P + vec2((k - 3) * PC, -3.0 * PC), P + vec2((k - 3) * PC, 3.0 * PC)));
}
plate.add(rules, inks::fine(MERE_BLADES_INK, 0.9));
for (ch, n) in plate_text.chars() {
	if ch == ' ' { continue; }
	plate.add(leaves::centred(ch.to_string(), cell_at.call(n, P, PC), leaves::figures_hand(32.0, MERE_BLADES_BLOOD)));
}
leaves::place(leaf, plate, 12);

leaves::jot(leaf, "His guard. He said the holes were for luck, and the plate was for keeping it on.", vec2(70, 60), 640, #{ size: 27, turn: 0.006 });
leaves::jot(leaf, "Notch to the top, on the plate: read what shows, row by row. Then a quarter round the sun's way, and again, and again.", vec2(70, 1400), 1060, #{ size: 27, ink: MERE_BLADES_BLOOD, turn: -0.004 });

journal_entry.add(leaves::bind(leaf, content("mere"), #{ size: 20.0 }));

// ==== mere_hunt ====

// The hunt. On the left, the old flagged court below the hall, half sunk
// in the mere: six flags by six, a letter scored on most of them, and
// across them the hounds' tracks, every bound a knight's move, from where
// they came out of the reeds to where they went into the water
// (knights_tour). Over it, against the night, the pack that runs there
// still. On the right, the game-book: seven nights, what each took, in
// numbers (homophonic), and the roll that gives each name its many
// numbers.

seed(6101);

const MERE_HUNT_INK = mb::ink();
const MERE_HUNT_BLOOD = mb::blood();
const MERE_HUNT_SEPIA = mb::sepia();


// ---- the secrets (chains/mere_hunt) ----

let puzzle = chain("mere_hunt");
let secrets = puzzle.run();
let TRAIL = puzzle.unlock(secrets).text("court.plain_text");
let tour = secrets.get("court.tour").value().squares;
let numbers = secrets.get("game.cipher_text").value();
let roll = secrets.get("game.table").value().homophones;

// A hound running, as solid shapes: at its middle, s its size, facing
// 1 (right) or -1, stride 0 (gathered) to 1 (stretched out).
let hound = |at, s, facing, stride| {
	let p = |x, y| at + vec2(x * facing, y) * s;
	let st = stride;
	let shapes = new_path();
	shapes.append(new_tube([p.call(-58, 2), p.call(-20, -8), p.call(22, -10), p.call(42, -4)], [26.0 * s, 18.0 * s, 22.0 * s, 30.0 * s]));
	shapes.append(new_tube([p.call(40, -12), p.call(60, -30), p.call(84, -32), p.call(112, -24)], [22.0 * s, 15.0 * s, 13.0 * s, 4.0 * s]));
	shapes.append(new_tube([p.call(76, -36), p.call(70, -46), p.call(62, -50)], [9.0 * s, 6.0 * s, 1.0 * s]));
	shapes.append(new_tube([p.call(36, 8), p.call(54 + 10 * st, 28), p.call(76 + 24 * st, 34 - 8 * st)], [10.0 * s, 6.0 * s, 3.0 * s]));
	shapes.append(new_tube([p.call(30, 10), p.call(40 + 14 * st, 34), p.call(58 + 30 * st, 46 - 4 * st)], [9.0 * s, 6.0 * s, 3.0 * s]));
	shapes.append(new_tube([p.call(-50, 6), p.call(-74 - 6 * st, 24), p.call(-100 - 18 * st, 26 + 6 * st)], [14.0 * s, 7.0 * s, 3.0 * s]));
	shapes.append(new_tube([p.call(-44, 8), p.call(-58 - 4 * st, 32), p.call(-84 - 14 * st, 44)], [12.0 * s, 6.0 * s, 3.0 * s]));
	shapes.append(new_tube([p.call(-60, -4), p.call(-86, -18), p.call(-110, -12)], [7.0 * s, 4.0 * s, 1.0 * s]));
	shapes
};

// A hound's print, pointing along `way`.
let pawprint = |at, way, size| {
	let side = vec2(-way.y, way.x);
	let marks = new_path();
	marks.append(shapes::closed(shapes::ellipse_points(at - way * size * 0.25, size * 0.42, size * 0.36, 12)));
	for t in [[-0.5, 0.1], [-0.18, 0.42], [0.18, 0.42], [0.5, 0.1]] {
		marks.append(shapes::closed(shapes::ellipse_points(at + way * size * (0.25 + t[1] * 0.5) + side * size * t[0] * 0.8, size * 0.15, size * 0.15, 8)));
	}
	marks
};

// ---- the left page: the court ----

let leaf = mb::leaf("hunt", 61, #{ foxing: 100, stains: 1 });
let B = vec2(600, 770);
let CELL = 108.0;
let centre_of = |n| B + vec2((n % 6 - 2.5) * CELL, (n / 6 - 2.5) * CELL);
let WATER_Y = 1150.0;

// The sky, and the pack across it.
let pack = new_path().append([[220.0, 230.0, 0.9, 0.2], [430.0, 170.0, 1.05, 0.9], [640.0, 250.0, 0.95, 0.5], [860.0, 190.0, 1.1, 1.0], [1060.0, 260.0, 0.8, 0.1], [330.0, 300.0, 0.7, 0.7]].map(|h| {
	hound.call(vec2(h[0], h[1]), h[2], 1.0, h[3])
}));
let sky = new_path();
let y = 70.0;
while y < 370.0 {
	sky.append(new_line(vec2(20, y + 0.8 * (y * 0.3).sin()), vec2(1180, y - 0.8 * (y * 0.21).sin())));
	y += 4.4 + (y - 70.0) * 0.012;
}
let said = leaves::note("They run on the nights it is stillest, over the court and out across the water, and the hounds in the yard answer them.", vec2(70, 40), 1060, #{ ink: MERE_HUNT_INK, size: 27, turn: 0.004 });
let night = new_canvas();
night.add(sky.erase_inside(pack, #{ fill_rule: "nonzero" }).erase_inside(said.hole).erase_inside(new_circle(vec2(120, 150), 52)), inks::fine(MERE_HUNT_SEPIA, 0.8));
night.add(engraving::mass(pack, new_path(), MERE_HUNT_INK, 1.2));
let moon = art::moon(vec2(120, 150), 38, 0.62);
night.add(new_canvas().add(moon, #{ outline: inks::contour(MERE_HUNT_INK, 1.3), terminator: inks::contour(MERE_HUNT_INK, 1.1) }));
if !moon.dark.is_empty { night.add(inks::solid(moon.dark, 2.2), inks::fill(MERE_HUNT_INK, 2.2)); }
leaf.figures.add(night).add(said.canvas);

// The court: its flags a little out of true, the dark ones shaded,
// cracked here and there; round it, flags broken and gone to grass.
let court = new_canvas();
let flags = new_path();
let dark = new_path();
for n in 0..36 {
	let c = centre_of.call(n);
	let h = CELL / 2.0 - 3.0;
	let j = |q| 3.0 * chance::either_way(62, n * 4 + q, 1);
	let stone = shapes::closed([c + vec2(-h + j.call(0), -h + j.call(1)), c + vec2(h + j.call(2), -h + j.call(3)), c + vec2(h + j.call(1), h + j.call(0)), c + vec2(-h + j.call(3), h + j.call(2))]);
	flags.append(stone);
	if (n % 6 + n / 6) % 2 == 1 { dark.append(stone); }
}
court.add(flags, inks::contour(MERE_HUNT_INK, 1.3));
court.add(dark.hatch(4.6, #{ angle: [0.9], roughness: 0.8, fill_rule: "nonzero" }), inks::fine(MERE_HUNT_SEPIA, 0.9));
let cracks = new_path().append((0..9).map(|k| {
	let c = centre_of.call((chance::of(63, k, 1) * 36.0).floor().to_int());
	let a = c + vec2(-40, -10 + 30 * chance::either_way(63, k, 2));
	new_polyline([a, a + vec2(22, 8), a + vec2(36, -2), a + vec2(54, 12)])
}));
court.add(cracks, inks::detail(MERE_HUNT_INK, 0.9));
// The broken flags beyond the court, and the grass between.
let rubble = new_path();
for k in 0..40 {
	let a = 2.0 * PI() * chance::of(64, k, 1);
	let d = 3.6 + 1.6 * chance::of(64, k, 2);
	let c = B + vec2(a.cos() * d * CELL, a.sin() * d * CELL * 0.8);
	if c.y > WATER_Y - 30.0 || c.y < 400.0 || ((c.x - B.x).abs() < 3.5 * CELL && (c.y - B.y).abs() < 3.5 * CELL) { continue; }
	let w = 30.0 + 40.0 * chance::of(64, k, 3);
	rubble.append(shapes::closed([c + vec2(-w / 2.0, -w * 0.3), c + vec2(w / 2.0, -w * 0.35), c + vec2(w * 0.4, w * 0.3), c + vec2(-w * 0.45, w * 0.32)]));
}
court.add(rubble, inks::contour(MERE_HUNT_INK, 1.1));
court.add(rubble.hatch(4.0, #{ angle: [2.2], fill_rule: "nonzero" }), inks::fine(MERE_HUNT_SEPIA, 0.8));
leaf.figures.add(court);

// The letters scored on the flags the hounds crossed; a space is a flag
// they crossed with nothing on it.
let scored = new_canvas();
for (ch, k) in TRAIL.chars() {
	if ch == ' ' { continue; }
	scored.add(leaves::centred(ch.to_string(), centre_of.call(tour[k]), leaves::figures_hand(40.0, MERE_HUNT_BLOOD)));
}
// The tracks: a print at every bound, pointing on; in from the reeds
// to the first flag, and out from the last to the water.
let prints = new_path();
let L = TRAIL.len();
for k in 0..L - 1 {
	let a = centre_of.call(tour[k]);
	let b = centre_of.call(tour[k + 1]);
	prints.append(pawprint.call((a + b) / 2.0, (b - a).normalized(), 32.0));
}
let first = centre_of.call(tour[0]);
let enter = (first - B).normalized();
prints.append(pawprint.call(first + enter * 92.0, -enter, 32.0));
prints.append(pawprint.call(first + enter * 160.0, -enter, 32.0));
let last = centre_of.call(tour[L - 1]);
let to_water = vec2(last.x + 40.0, WATER_Y + 20.0);
let out = (to_water - last).normalized();
let steps = ((to_water - last).length() / 66.0).to_int();
for k in 1..steps {
	prints.append(pawprint.call(last + out * (k * 66.0), out, 32.0));
}
scored.add(engraving::mass(prints, new_path(), MERE_HUNT_INK, 0.9));
leaf.figures.add(scored);

// The water, come up over the court's foot, black.
let edge = (0..=24).map(|j| {
	let x = 1200.0 - j * 50.0;
	vec2(x, WATER_Y + 14.0 * (x * 0.013).sin() + 8.0 * chance::either_way(65, j, 1))
});
let water = shapes::closed(edge + [vec2(0, 1340), vec2(1200, 1340)]);
let wet = new_canvas();
let pale = new_path().append([[300.0, 1260.0, 70.0, 1.5, 0.4], [880.0, 1240.0, 90.0, 1.8, 2.2]].map(|w| {
	shapes::sliver(shapes::whorl_points(vec2(w[0], w[1]), w[2] * 0.1, w[2], w[3], 0.3, w[4]), 3.6)
}));
for r in [30.0, 54.0, 82.0] {
	pale.append(shapes::sliver(shapes::arc_points(vec2(to_water.x, WATER_Y + 24), r, 0.1, PI() - 0.1, 24).map(|p| vec2(p.x, WATER_Y + 24 + (p.y - WATER_Y - 24) * 0.25)), 3.0));
}
wet.add(engraving::black_water(water, pale, MERE_HUNT_INK, #{ gap: 2.8, weight: 2.0, seed: 61 }));
let rushes = new_canvas();
rushes.add(engraving::mass(gothic::reeds(WATER_Y + 6, 20, 260, 170, 24, 61).append(gothic::reeds(WATER_Y + 4, 980, 1190, 180, 22, 62)), new_path(), MERE_HUNT_INK, 1.2));
leaf.figures.add(wet).add(rushes);

leaves::jot(leaf, "In from the reeds to the first flag, every bound a knight's move, and out into the water. Read the flags in the order they were crossed.", vec2(70, 1380), 1060, #{ size: 27, ink: MERE_HUNT_BLOOD, turn: -0.004 });

journal_entry.add(leaves::bind(leaf, ""));

// ---- the right page: the game-book ----

let leaf = mb::leaf("tally", 63, #{ foxing: 130, stains: 2 });
let book = new_canvas();
book.add(leaves::centred("THE GAME-BOOK", vec2(540, 104), leaves::title_hand(46.0, MERE_HUNT_INK)));
// The ledger: night, what was taken, the tally.
let TOP = 170.0;
let ROW = 60.0;
let cols = [100.0, 320.0, 860.0, 1100.0];
let ruled = new_path().append((0..=8).map(|r| new_line(vec2(cols[0], TOP + r * ROW), vec2(cols[3], TOP + r * ROW))));
book.add(ruled, inks::detail(MERE_HUNT_INK, 1.0));
for x in cols { book.add(new_line(vec2(x, TOP), vec2(x, TOP + 8.0 * ROW)), inks::detail(MERE_HUNT_INK, 1.0)); }
book.add(new_line(vec2(cols[0], TOP + ROW - 4), vec2(cols[3], TOP + ROW - 4)), inks::contour(MERE_HUNT_BLOOD, 1.2));
for (h, k) in ["NIGHT", "TAKEN", "TALLY"] {
	book.add(leaves::centred(h, vec2((cols[k] + cols[k + 1]) / 2.0, TOP + ROW / 2.0), leaves::figures_hand(22.0, MERE_HUNT_INK)));
}
let nights = ["OCT 2", "OCT 19", "NOV 1", "NOV 13", "NOV 30", "DEC 21", "JAN 6"];
for (night, r) in nights {
	let mid_y = TOP + (r + 1.5) * ROW;
	book.add(leaves::centred(night, vec2((cols[0] + cols[1]) / 2.0, mid_y), leaves::figures_hand(24.0, MERE_HUNT_INK)));
	for q in 0..4 {
		let n = numbers[(r * 4 + q) * 2] * 10 + numbers[(r * 4 + q) * 2 + 1];
		let text = if n < 10 { `0${n}` } else { n.to_string() };
		book.add(leaves::centred(text, vec2(cols[1] + 70.0 + q * 128.0, mid_y), leaves::figures_hand(30.0, MERE_HUNT_BLOOD)));
	}
	// The tally: a stroke for each, struck through.
	let marks = new_path().append((0..4).map(|t| new_line(vec2(cols[2] + 40 + t * 16, mid_y - 16), vec2(cols[2] + 38 + t * 16, mid_y + 16))));
	marks.append(new_line(vec2(cols[2] + 30, mid_y + 12), vec2(cols[2] + 106, mid_y - 12)));
	book.add(marks, inks::contour(MERE_HUNT_INK, 1.6));
}
leaves::place(leaf, book, 10);

// The roll: each name and its numbers, three columns down the page.
let rolled = new_canvas();
rolled.add(leaves::centred("THE ROLL", vec2(600, 720), leaves::title_hand(36.0, MERE_HUNT_INK)));
let names = "-ABCDEFGHIJKLMNOPQRSTUVWXYZ";
for (list, s) in roll {
	let col = s / 9;
	let row = s % 9;
	let at = vec2(90.0 + col * 360.0, 780.0 + row * 62.0);
	rolled.add(leaves::centred(names.sub_string(s, 1), at + vec2(12, 14), leaves::figures_hand(26.0, MERE_HUNT_INK)));
	let said = list.map(|n| if n < 10 { `0${n}` } else { n.to_string() });
	let line = "";
	for (t, k) in said { line += if k == 0 { t } else { " " + t }; }
	rolled.add(write_block(line, at + vec2(36, 0), 300, leaves::figures_hand(16.0, MERE_HUNT_INK)).canvas);
}
let roll_rules = new_path().append((1..3).map(|c| new_line(vec2(80.0 + c * 360.0, 770), vec2(80.0 + c * 360.0, 1330))));
rolled.add(roll_rules, inks::detail(MERE_HUNT_INK, 0.9));
leaves::place(leaf, rolled, 8);

// A knife of black glass left lying across the book's foot.
let knife = gothic::glass_knife(vec2(760, 1350), vec2(1110, 1270), 56.0, 120.0, 11, MERE_HUNT_INK);
leaves::place(leaf, knife.canvas, 8);

leaves::jot(leaf, "Each name has many numbers, as many as it is common; find each in the roll.", vec2(70, 1430), 1060, #{ size: 27, ink: MERE_HUNT_BLOOD, turn: -0.004 });

journal_entry.add(leaves::bind(leaf, content("mere"), #{ size: 20.0 }));

// ==== mere_deep ====

// The deep. On the left, the shallows at the mere's foot, where three
// tablets of black glass lie on the shingle: the three squares of the
// cube, nine letters cut in each, in the order the word on the rail
// gives; and on the whetstone beside them, what they turn (trifid, key
// OBSIDIAN, in fives). On the right, the mere at its middle, where it
// opens without a sound: two whirls, each ringed with every letter, the
// left and the right wheels as they stood the night it began
// (chaocipher), and under them what they gave.

seed(7101);

const MERE_DEEP_INK = mb::ink();
const MERE_DEEP_BLOOD = mb::blood();
const MERE_DEEP_SEPIA = mb::sepia();


let ALPHA = "-ABCDEFGHIJKLMNOPQRSTUVWXYZ";
let spelled = |syms| { let t = ""; for s in syms { t += ALPHA.sub_string(s, 1); } t };

// ---- the secrets (chains/mere_deep) ----

let puzzle = chain("mere_deep");
let secrets = puzzle.run();
let solved = puzzle.unlock(secrets);
let turned = secrets.get("tablets.cipher_text").value();
let LEFT = solved.text("whirls.left");
let RIGHT = solved.text("whirls.right");
let given = secrets.get("whirls.cipher_text").value();

// The cube's order: the key's letters, then the rest.
let order = [];
let all = solved.get("tablets.key").value();
for s in 0..27 { all.push(s); }
for s in all { if !order.contains(s) { order.push(s); } }

// ---- the left page: the shallows ----

let leaf = mb::leaf("shallows", 71, #{ foxing: 100, stains: 1 });
let DEEP_EDGE = 560.0;
// The tablets, worked out first: everything is drawn round them.
let tablets = [[vec2(270, 830), -0.16], [vec2(612, 1004), 0.08], [vec2(944, 812), 0.2]];
let slabs = new_path();
let cells = new_path();
let cut_letters = new_canvas();
for (t, k) in tablets {
	let c = t[0];
	let a = t[1];
	let corner = |x, y| c + vec2(x, y).rotated(a);
	slabs.append(shapes::closed([corner.call(-118, -112), corner.call(112, -122), corner.call(124, 116), corner.call(-110, 120)]));
	for n in 0..9 {
		let at = corner.call((n % 3 - 1) * 66.0, (n / 3 - 1) * 66.0);
		cells.append(shapes::closed([at + vec2(-26, -26).rotated(a), at + vec2(26, -26).rotated(a), at + vec2(26, 26).rotated(a), at + vec2(-26, 26).rotated(a)]));
		let s = order[k * 9 + n];
		cut_letters.add(leaves::centred(if s == 0 { "-" } else { ALPHA.sub_string(s, 1) }, at, leaves::figures_hand(30.0, MERE_DEEP_INK)).rotate_around(at, a));
	}
	// Its number, I to III, on its upper edge.
	cut_letters.add(leaves::centred(["I", "II", "III"][k], corner.call(0, -150), leaves::figures_hand(24.0, MERE_DEEP_INK)).rotate_around(corner.call(0, -150), a));
}
// The whetstone, long, across the foot of the shingle.
let WHET = [vec2(150, 1236), vec2(1060, 1210)];
let whet = shapes::closed([WHET[0] + vec2(0, -34), WHET[1] + vec2(0, -30), WHET[1] + vec2(14, 30), WHET[0] + vec2(-10, 36)]);
let lying = new_path().append(slabs).append(whet);

// The sky and the far shore, small; the mere black below them, out to
// the deep's edge; then the shallows, pale, rippled, over shingle.
let SHORE = 196.0;
let top = new_canvas();
let sky = new_path();
let y = 40.0;
while y < SHORE { sky.append(new_line(vec2(20, y), vec2(1180, y + 1.5))); y += 4.6; }
let said = leaves::note("Three, lying where the water leaves the shingle at the dry end of summer. They were not there in spring.", vec2(70, 42), 1060, #{ ink: MERE_DEEP_INK, size: 27, turn: 0.004 });
top.add(sky.erase_inside(said.hole), inks::fine(MERE_DEEP_SEPIA, 0.8));
let land = (0..=24).map(|j| {
	let x = j * 50.0;
	vec2(x, SHORE - 12.0 - 10.0 * (x * 0.012 + 2.0).sin() - 6.0 * (x * 0.031).sin())
});
top.add(engraving::mass(shapes::shape(land + [vec2(1200, SHORE + 2), vec2(0, SHORE + 2)]).append(gothic::reeds(SHORE, 860, 1180, 90, 22, 71)), new_path(), MERE_DEEP_INK, 1.2));
let deep = [vec2(0, SHORE), vec2(1200, SHORE)];
for j in 0..=24 {
	let x = 1200.0 - j * 50.0;
	deep.push(vec2(x, DEEP_EDGE + 30.0 * (x * 0.006 + 1.0).sin() + 10.0 * chance::either_way(72, j, 1)));
}
let mere = shapes::closed(deep);
let pale = engraving::moon_road(780.0, SHORE + 8.0, DEEP_EDGE - 20.0, 50.0, 72);
for w in [[300.0, 420.0, 90.0, 1.7, 0.3], [600.0, 480.0, 60.0, 1.3, 2.4]] {
	pale.append(shapes::sliver(shapes::whorl_points(vec2(w[0], w[1]), w[2] * 0.1, w[2], w[3], 0.3, w[4]), 3.6));
}
top.add(engraving::black_water(mere, pale, MERE_DEEP_INK, #{ gap: 2.8, weight: 2.0, seed: 71 }));
leaf.figures.add(top).add(said.canvas);
// The shallows: ripples and shingle, round what lies on it.
let shallows = new_canvas().keep_bare(lying, #{ fill_rule: "nonzero" });
let ripples = new_path();
let y = DEEP_EDGE + 46.0;
while y < 1340.0 {
	let pts = (0..=40).map(|j| {
		let x = 20.0 + 1160.0 * j / 40.0;
		vec2(x, y + 4.0 * (x * 0.02 + y * 0.05).sin())
	});
	ripples.append(new_polyline(pts));
	y += 10.0 + (1340.0 - y) * 0.012;
}
shallows.add(ripples, inks::fine(MERE_DEEP_INK, 0.7));
let shingle = new_path().append((0..160).map(|k| {
	let at = vec2(30 + 1140 * chance::of(73, k, 1), DEEP_EDGE + 80 + 680 * chance::of(73, k, 2));
	let r = 5.0 + 12.0 * chance::of(73, k, 3) ** 2.0;
	let pts = (0..7).map(|j| {
		let a = j * 2.0 * PI() / 7.0;
		let q = r * (0.7 + 0.4 * chance::of(74, k, 10 + j));
		at + vec2(a.cos() * q, a.sin() * q * 0.6)
	});
	shapes::shape(pts)
}));
shallows.add(shingle, inks::detail(MERE_DEEP_INK, 1.0));
leaf.figures.add(shallows);
// The tablets: black, their cells bare, an edge catching the light.
let glass = new_canvas();
let shine = new_path().append(tablets.map(|t| {
	let c = t[0];
	let a = t[1];
	shapes::sliver([c + vec2(-112, -108).rotated(a), c + vec2(0, -114).rotated(a), c + vec2(106, -118).rotated(a)], 3.0)
}));
glass.add(engraving::mass(slabs, new_path().append(cells).append(shine), MERE_DEEP_INK, 1.3));
glass.add(cells, inks::detail(MERE_DEEP_INK, 1.0));
leaf.figures.add(glass).add(cut_letters);
// The whetstone, grey, the groups cut along it in red.
let stone = new_canvas();
stone.add(whet, inks::contour(MERE_DEEP_INK, 1.8));
stone.add(whet.hatch(3.2, #{ angle: [0.5], roughness: 0.8 }), inks::detail(MERE_DEEP_INK, 0.8));
let groups = "";
for (s, k) in turned {
	if k > 0 && k % 5 == 0 { groups += "  "; }
	groups += ALPHA.sub_string(s, 1);
}
let g = write_line(groups, vec2(0, 0), leaves::figures_hand(32.0, MERE_DEEP_BLOOD));
let gb = g.bounds();
let mid = (WHET[0] + WHET[1]) / 2.0;
stone.add(new_rectangle(mid, gb.max.x - gb.min.x + 30, 44).rotate_around(mid, -0.028), inks::detail(MERE_DEEP_INK, 0.8));
stone.add(g.translate_by(mid - gb.center).rotate_around(mid, -0.028));
leaf.figures.add(stone);

leaves::jot(leaf, "On the whetstone, in fives: write each as its tablet, row and column, all in one line; cut the line in three and read down.", vec2(70, 1400), 1060, #{ size: 27, ink: MERE_DEEP_BLOOD, turn: -0.004 });

journal_entry.add(leaves::bind(leaf, ""));

// ---- the right page: the whirls ----

let leaf = mb::leaf("churn", 73, #{ foxing: 110, stains: 1 });
let SHORE = 230.0;
let whirls = [[vec2(330, 620), LEFT, "LEFT"], [vec2(870, 1010), RIGHT, "RIGHT"]];
let R_IN = 236.0;
let R_OUT = 286.0;
let top = new_canvas();
let sky = new_path();
let y = 40.0;
while y < SHORE { sky.append(new_line(vec2(20, y), vec2(1180, y + 1.5))); y += 4.4; }
let said = leaves::note("Where it opens. Twice I have seen it, and the moon lie on it whole again after.", vec2(70, 46), 820, #{ ink: MERE_DEEP_INK, size: 27, turn: 0.004 });
let MOON = vec2(1090, 118);
top.add(sky.erase_inside(said.hole).erase_inside(new_circle(MOON, 52)), inks::fine(MERE_DEEP_SEPIA, 0.8));
let moon = art::moon(MOON, 34, 0.0);
top.add(new_canvas().add(moon, #{ outline: inks::contour(MERE_DEEP_INK, 1.3), terminator: inks::contour(MERE_DEEP_INK, 1.1) }));
let land = (0..=24).map(|j| {
	let x = j * 50.0;
	vec2(x, SHORE - 14.0 - 12.0 * (x * 0.009 + 0.5).sin() - (if x > 900.0 && x < 1010.0 { 50.0 } else { 0.0 }))
});
let lit = new_rectangle(vec2(950, SHORE - 50), 8, 12);
top.add(engraving::mass(shapes::shape(land + [vec2(1200, SHORE + 2), vec2(0, SHORE + 2)]), lit, MERE_DEEP_INK, 1.2));
leaf.figures.add(top).add(said.canvas);
// The water, and in it the two whirls, ringed.
let water = shapes::closed([vec2(0, SHORE), vec2(1200, SHORE), vec2(1200, 1352), vec2(0, 1352)]);
// The moon on it whole, as after; its road broken under it.
let bare = new_path().append([shapes::closed(shapes::ellipse_points(vec2(MOON.x, 400), 36, 12, 40)), engraving::moon_road(MOON.x, 432.0, 660.0, 40.0, 74)]);
let wheel_letters = new_canvas();
for w in whirls {
	let c = w[0];
	let outer = shapes::wound(shapes::ellipse_points(c, R_OUT, R_OUT, 120));
	let inner = shapes::wound(shapes::ellipse_points(c, R_IN, R_IN, 120));
	let back = shapes::reversed(inner);
	bare.append(shapes::shape(outer)).append(shapes::shape(back));
	for k in 0..3 {
		bare.append(shapes::sliver(shapes::whorl_points(c, 34.0, R_IN - 22.0, 1.15, 1.0, k * 2.0 * PI() / 3.0), 6.0));
		bare.append(shapes::sliver(shapes::whorl_points(c, 60.0, R_IN - 40.0, 0.8, 1.0, k * 2.0 * PI() / 3.0 + 1.0), 3.0));
	}
	bare.append(shapes::sliver(shapes::ellipse_points(c, 24, 24, 30) + [c + vec2(24, 0)], 2.4));
	// The wheel: every letter, from the top round clockwise.
	for (ch, k) in w[1].chars() {
		let a = -PI() / 2.0 + 2.0 * PI() * k / 27.0;
		let at = c + shapes::polar(a) * ((R_IN + R_OUT) / 2.0);
		wheel_letters.add(leaves::centred(if ch == ' ' { "-" } else { ch.to_string() }, at, leaves::figures_hand(28.0, MERE_DEEP_INK)).rotate_around(at, a + PI() / 2.0));
	}
}
let wet = new_canvas();
wet.add(engraving::black_water(water, bare, MERE_DEEP_INK, #{ gap: 2.8, weight: 2.0, seed: 73 }));
leaf.figures.add(wet).add(wheel_letters);
// Each wheel's top marked, and its halfway, in red; its name beside it.
let marks = new_canvas();
for w in whirls {
	let c = w[0];
	let tip = c + vec2(0, -R_OUT - 6);
	let notch = shapes::closed([tip + vec2(-11, -20), tip + vec2(11, -20), tip]);
	marks.add(inks::solid(notch, 1.1), inks::fill(MERE_DEEP_BLOOD, 1.1));
	let a = -PI() / 2.0 + 2.0 * PI() * 13.0 / 27.0;
	let half = c + shapes::polar(a) * (R_OUT + 16);
	marks.add(inks::solid(new_circle(half, 6), 1.0), inks::fill(MERE_DEEP_BLOOD, 1.0));
}
leaf.figures.add(marks);

// What they gave, in red, on the page below the water.
let line = spelled.call(given);
let gave = write_block(line, vec2(80, 1384), 1040, leaves::figures_hand(30.0, MERE_DEEP_BLOOD)).canvas;
leaf.figures.add(gave);
leaves::jot(leaf, "Find each on the left whirl and write the right's beside it; then turn both, as the water turns them.", vec2(70, 1446), 1060, #{ size: 27, ink: MERE_DEEP_BLOOD, turn: -0.004 });

journal_entry.add(leaves::bind(leaf, ""));
