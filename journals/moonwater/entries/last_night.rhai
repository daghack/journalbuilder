// The last night. The book closes as it opened, on an arched window on
// the Mere under the haunted moon: the veiled one stands in the moon's
// road with her arms held out, and floating to her down it, face up among
// the reeds and the flowers, her white hair spread on the black water, the
// last of the choir, one arm raised to her. At the window's edge the jetty,
// the writer's lantern left on it. Below the window, the jetty's boards
// as she found them in the morning, with what was written on them in
// blood (book_cipher: a word of the hymn, by the lake's secret, and a
// letter of it, a pair to a letter).

import "lib/inks" as inks;
import "lib/chance" as chance;
import "lib/shapes" as shapes;
import "lib/leaves" as leaves;
import "lib/engraving" as engraving;
import "lib/moonwater" as mw;

const INK = mw::ink();
const TEAL = mw::teal();
const BLOOD = mw::blood();
const INDIGO = mw::indigo();
seed(9101);

let puzzle = chain("moonwater");
let secrets = puzzle.run();
let written = secrets.text("last.references");

let leaf = mw::leaf("last_night", 91, #{ stains: 3 });
mw::heading(leaf, "THE LAST NIGHT", vec2(600, 88), 60.0);

// ---- the window ----

let L = 140.0;
let R = 1060.0;
let SPRING = 610.0;
let SILL = 960.0;
let arch = shapes::arch_points(vec2(L, SPRING), vec2(R, SPRING), 0.5, 40);
let window = shapes::closed([vec2(L, SILL)] + arch + [vec2(R, SILL)]);
let frame = new_canvas();
frame.add(window, inks::contour(INK, 2.6));
frame.add(shapes::shape([vec2(L - 14, SILL + 14)] + shapes::arch_points(vec2(L - 14, SPRING), vec2(R + 14, SPRING), 0.5, 40) + [vec2(R + 14, SILL + 14)]), inks::detail(INK, 1.2));
frame.add(new_line(vec2(L - 30, SILL + 14), vec2(R + 30, SILL + 14)), inks::contour(INK, 2.0));
leaves::clear(leaf, shapes::closed([vec2(L - 30, SILL + 20)] + shapes::arch_points(vec2(L - 30, SPRING), vec2(R + 30, SPRING), 0.5, 40) + [vec2(R + 30, SILL + 20)]), 4);
let OUT = #{ fill_rule: "nonzero" };

// ---- the night: the moon, her in its road, the far shore ----

let C = vec2(600, 392);
let moon = mw::haunted_moon(C, 132.0, 91);
let her = mw::bride(vec2(600, 704), 330.0);
let WATER = her.waterline;
let shore = mw::far_shore(WATER, L, R, 7, #{ spire: 312.0 });

// ---- the last of them, floating to her ----

// The moon again, in the water, whole: the Mere lies still under it.
let GLASS = vec2(600, 850);
let GRX = 320.0;
let GRY = 66.0;
let reflection = shapes::closed(shapes::ellipse_points(GLASS, GRX, GRY, 80));

// The last of the choir, face up across it, head to the left, `LF` from
// the back of her head to her toes, black against the moon's light: the
// line of her above the water, and her reflection under it.
let LF = 480.0;
let HEAD = vec2(GLASS.x - LF * 0.42, GLASS.y);
let lie = |x, y| HEAD + vec2(x, -y * 1.2) * LF;
let above_water = [[-0.01, 0.0], [0.004, 0.028], [0.016, 0.05], [0.034, 0.06], [0.05, 0.064], [0.057, 0.058], [0.064, 0.063], [0.077, 0.084], [0.082, 0.068],
	[0.087, 0.071], [0.092, 0.065], [0.097, 0.07], [0.104, 0.061], [0.113, 0.064], [0.124, 0.042], [0.142, 0.033], [0.168, 0.04], [0.2, 0.068],
	[0.222, 0.085], [0.245, 0.07], [0.265, 0.05], [0.31, 0.042], [0.36, 0.038], [0.41, 0.048], [0.45, 0.052], [0.49, 0.042], [0.56, 0.044],
	[0.64, 0.054], [0.69, 0.066], [0.74, 0.055], [0.83, 0.038], [0.9, 0.03], [0.93, 0.048], [0.955, 0.068], [0.968, 0.064], [0.972, 0.03], [0.98, 0.0]];
let line_of_her = above_water.map(|q| lie.call(q[0], q[1]));
let her_above = shapes::closed(line_of_her);
// Her far arm lifted from the water at the elbow, the hand open to the moon.
let arm = shapes::closed(shapes::tube([lie.call(0.235, 0.03), lie.call(0.265, 0.075), lie.call(0.292, 0.112), lie.call(0.3, 0.122)], [0.026 * LF, 0.022 * LF, 0.017 * LF, 0.015 * LF]));
let hand = new_path();
let palm = lie.call(0.306, 0.132);
hand.append(shapes::closed(shapes::ellipse_points(palm, 0.017 * LF, 0.011 * LF, 20).map(|q| palm + (q - palm).rotated(-1.3))));
for k in 0..4 {
	let a = -1.95 + k * 0.34;
	let base = palm + shapes::polar(a) * 0.012 * LF;
	let long = (0.034 + 0.008 * (if k == 1 || k == 2 { 1.0 } else { 0.0 })) * LF;
	hand.append(shapes::closed(shapes::tube([base, base + shapes::polar(a + 0.12) * long * 0.5, base + shapes::polar(a + 0.24) * long], [0.006 * LF, 0.005 * LF, 0.0026 * LF])));
}
hand.append(shapes::closed(shapes::tube([palm + shapes::polar(-0.4) * 0.008 * LF, palm + shapes::polar(-0.7) * 0.03 * LF], [0.0065 * LF, 0.003 * LF])));
let her_shape = new_path().append(her_above).append(arm).append(hand);
// Her reflection, broken by the ripple: her line mirrored under the water.
let mirrored = shapes::closed(above_water.map(|q| HEAD + vec2(q[0], q[1] * 0.8) * LF));
let her_echo = mirrored.hatch(2.6, #{ angle: [0.0], roughness: 0.6 });
let breaks = new_path();
for k in 0..14 {
	let y = GLASS.y + 4.0 + k * 3.0;
	let x = HEAD.x + LF * chance::of(97, k, 1);
	breaks.append(new_rectangle(vec2(x, y), 30.0 + 60.0 * chance::of(97, k, 2), 1.6));
}
her_echo.erase_inside(breaks);
// Her hair, spread on the water about her head: black across the light,
// and white where it lies out on the dark.
let hair = new_path();
let white_hair = new_path();
for j in 0..48 {
	let a = PI() * (0.42 + 1.16 * (j + 0.5 * chance::of(96, j, 1)) / 48.0);
	let way = vec2(a.cos(), a.sin() * 0.36);
	let athwart = vec2(-way.y, way.x).normalized();
	let len = 120.0 + 190.0 * chance::of(96, j, 2);
	let from = lie.call(0.012 + 0.02 * chance::of(96, j, 4), 0.012 + 0.03 * chance::of(96, j, 5));
	let pts = shapes::steps(16, |k| { let t = k / 16.0; from + way * len * t + athwart * (14.0 * (t * 6.0 + j * 1.3).sin() * t) });
	hair.append(new_polyline(pts));
	white_hair.append(shapes::sliver(pts, 1.6 + 2.4 * chance::of(96, j, 3)));
}
// The flowers she went in with, floating about her.
let flowers = new_path();
for (q, k) in [vec2(420, 872), vec2(470, 826), vec2(560, 888), vec2(650, 824), vec2(730, 880), vec2(820, 832), vec2(860, 884), vec2(510, 904)] {
	for p in 0..5 {
		let a = 2.0 * PI() * p / 5.0 + k;
		let c = q + vec2(a.cos() * 7.0, a.sin() * 3.0);
		flowers.append(shapes::closed(shapes::ellipse_points(c, 5.5, 2.8, 12).map(|e| c + (e - c).rotated(a * 0.3))));
	}
}
// Lily pads on the dark about the light, and the ripples she makes.
let pads = new_path();
for (q, k) in [vec2(250, 920), vec2(330, 946), vec2(870, 940), vec2(980, 904), vec2(200, 870), vec2(940, 850)] {
	let rx = 28.0 + 8.0 * chance::of(98, k, 1);
	let notch = 0.4 + 0.5 * chance::of(98, k, 2);
	let pts = [q];
	for j in 0..=24 {
		let a = notch + (2.0 * PI() - 0.5) * j / 24.0;
		pts.push(q + vec2(a.cos() * rx, a.sin() * rx * 0.34));
	}
	pads.append(shapes::closed(pts));
}
let ripples = new_path();
for k in 0..3 {
	let rx = GRX + 34.0 + k * 34.0;
	let ry = GRY + 12.0 + k * 10.0;
	ripples.append(shapes::sliver(shapes::ellipse_points(GLASS, rx, ry, 90).filter(|p| p.y > GLASS.y - ry * 0.3), 3.6 - k * 0.8));
}

// ---- the reeds either side, and the jetty with her lantern ----

let reeds = new_path();
let heads = new_path();
for (x, k) in [156.0, 172.0, 190.0, 210.0, 230.0, 980.0, 996.0, 1014.0, 1032.0, 1048.0] {
	let top = 400.0 + 150.0 * chance::of(99, k, 1);
	let lean = 30.0 * chance::either_way(99, k, 2);
	let pts = [vec2(x, SILL + 10), vec2(x + lean * 0.3, (SILL + top) / 2.0), vec2(x + lean, top)];
	reeds.append(shapes::sliver(shapes::curve(pts, 6), 4.0 + 2.0 * chance::of(99, k, 3)));
	if k % 2 == 0 {
		heads.append(shapes::closed(shapes::tube([vec2(x + lean, top + 34), vec2(x + lean * 1.01, top + 14), vec2(x + lean * 1.02, top - 6)], [7.0, 9.0, 7.0])));
	} else {
		// A blade, bent over.
		let b = vec2(x + lean * 0.6, (SILL + top) / 2.0 - 40.0);
		reeds.append(shapes::sliver(shapes::curve([b, b + vec2(26.0 * chance::either_way(99, k, 4), -90), b + vec2(60.0 * chance::either_way(99, k, 4), -120)], 6), 4.0));
	}
}
let DECK = 712.0;
let deck = shapes::closed([vec2(L - 10, DECK - 18), vec2(352, DECK - 6), vec2(354, DECK + 4), vec2(L - 10, DECK - 4)]);
let posts = new_path();
for x in [176.0, 248.0, 318.0] { posts.append(shapes::closed([vec2(x - 5, DECK), vec2(x + 5, DECK), vec2(x + 5, DECK + 60), vec2(x - 5, DECK + 60)])); }
let LANTERN = vec2(334, DECK - 28);
let glow = new_circle(LANTERN, 30);

// ---- drawn: the sky, the shore, the water, and them ----

let sky_region = shapes::closed([vec2(L, WATER)] + arch.filter(|q| q.y < WATER) + [vec2(R, WATER)]);
let sky = mw::night_sky(sky_region, new_path().append(moon.glow).append(her.shape).append(shore).append(reeds).append(heads), 3.6, 91, #{ centre: C, near: 240.0, far: 400.0, stars: 40 });
let land = new_canvas();
engraving::mass(land, shore.copy().erase_inside(her.veil, OUT), new_path(), INK, 1.2);

let water_region = shapes::closed([vec2(L, WATER), vec2(R, WATER), vec2(R, SILL), vec2(L, SILL)]);
let road = mw::road(600.0, WATER + 10.0, GLASS.y - GRY + 10.0, 130.0, 34.0, 91);
let bare = new_path().append(road).append(reflection).append(white_hair).append(pads).append(ripples).append(deck).append(glow);
let wet = new_canvas();
engraving::black_water(wet, water_region, bare, INK, #{ gap: 2.8, weight: 2.0, seed: 91 });

// Her in the road: black, the moon behind her; her veil sheer.
let standing = new_canvas();
standing.add(her.veil.hatch(3.2, #{ angle: [0.9], roughness: 0.5 }).erase_inside(her.shape, OUT), inks::fine(INK, 0.9));
standing.add(her.veil.copy().erase_inside(her.shape, OUT), inks::detail(INK, 1.0));
standing.add(her.lace, inks::detail(INK, 0.9));
engraving::mass(standing, her.shape, new_path().append(her.light).append(her.eyes), INK, 1.3);

// The moon in the water: its light broken by the ripple in level
// lines, its seas faint; on it, her, black, and her reflection, her hair
// and the flowers.
let girl = new_canvas();
let ripple_lines = new_path();
for k in 0..9 {
	let y = GLASS.y - GRY + 10.0 + k * (2.0 * GRY - 20.0) / 8.0;
	let x0 = GLASS.x - GRX * 0.95 + 80.0 * chance::of(95, k, 1);
	let x1 = GLASS.x + GRX * 0.95 - 80.0 * chance::of(95, k, 2);
	ripple_lines.append(new_polyline(shapes::steps(30, |j| { let x = x0 + (x1 - x0) * j / 30.0; vec2(x, y + 1.4 * (x * 0.05 + k).sin()) })));
}
girl.add(ripple_lines.erase_outside(reflection, OUT).erase_inside(her_shape, OUT), inks::fine(INK, 0.6));
girl.add(reflection, inks::detail(INK, 1.0));
engraving::mass(girl, her_shape, new_path(), INK, 1.1);
girl.add(her_echo.erase_inside(her_shape, OUT).erase_outside(reflection, OUT), inks::detail(INK, 1.0));
girl.add(hair.erase_outside(reflection, OUT), mw::strand_pen(INK, 2.2));
engraving::dark(girl, flowers, INK, 1.0);
girl.add(pads, inks::detail(INK, 1.0));
girl.add(pads.hatch(3.0, #{ angle: [0.2] }).erase_inside(pads.copy().translate_by(vec2(-6, -3)), OUT), inks::fine(INK, 0.6));

// The reeds, black, either side; the jetty, its lantern still lit.
let edge = new_canvas();
engraving::mass(edge, new_path().append(reeds).append(heads), new_path(), INK, 1.2);
edge.add(deck, inks::contour(INK, 1.4));
let planks = new_path();
for k in 1..8 { let x = L + (352.0 - L) * k / 8.0; planks.append(new_line(vec2(x, DECK - 17.0 + 11.0 * (x - L) / (352.0 - L)), vec2(x, DECK - 4.0 + 8.0 * (x - L) / (352.0 - L)))); }
edge.add(planks, inks::fine(INK, 0.8));
engraving::mass(edge, posts, new_path(), INK, 1.1);
edge.add(mw::lost("lantern", LANTERN, 34.0, 0.0));

let scene = new_canvas();
scene.add(sky).add(moon.canvas).add(land).add(wet).add(standing).add(girl).add(edge);
leaf.figures.add(scene).add(frame);

// ---- the jetty's boards, as she found them ----

mw::jot(leaf, "Found on the jetty boards in the morning, in what I took for her hand, as if written with a wet finger: pairs, a word and a letter of it, I think. I have copied them as they lay, board by board. I have not read them. I will not.", vec2(80, 992), 1040, #{ size: 25.0, turn: 0.002 });

let BX0 = 96.0;
let BX1 = 1104.0;
let BY = 1088.0;
let BOARD = 64.0;
let GAP = 10.0;
let finger = leaves::figures_hand(30.0, BLOOD);
finger.style = new_style(new_brush_style(BLOOD, "Rough Ink", 2.4, #{ min_pressure: 0.5, max_pressure: 0.95, pressure_profile: "taper", pressure_wander: 0.3, color_jitter: 0.08, ink_load: 0.5, redip_every: 14 }),
	new_handwriting_style(#{ glyph_rotation_jitter: 0.07, glyph_position_jitter: [1.6, 2.4], glyph_scale_jitter: 0.08, baseline_wander: 2.0 }));
// The writing, as many pairs to a board as go, a word's pairs kept
// together and the words parted as they were.
let groups = written.split(" / ");
let board_lines = [];
let current = "";
for g in groups {
	let trial = if current == "" { g } else { current + " / " + g };
	let wb = write_line(trial, vec2(0, 0), finger).bounds();
	if wb.max.x - wb.min.x > BX1 - BX0 - 90.0 && current != "" {
		board_lines.push(current + " /");
		current = g;
	} else {
		current = trial;
	}
}
if current != "" { board_lines.push(current); }
let rows = board_lines.len();
let boards = new_canvas();
let grain = new_path();
let nails = new_path();
let slats = new_path();
for k in 0..rows {
	let y0 = BY + k * (BOARD + GAP);
	let lean = 1.5 * chance::either_way(96, k, 1);
	let plank = shapes::closed([vec2(BX0, y0 + lean), vec2(BX1, y0 - lean), vec2(BX1, y0 + BOARD - lean), vec2(BX0, y0 + BOARD + lean)]);
	slats.append(plank);
	for g in 0..5 {
		let gy = y0 + 9.0 + g * 11.5;
		grain.append(new_polyline(shapes::steps(50, |j| { let x = BX0 + 4.0 + (BX1 - BX0 - 8.0) * j / 50.0; vec2(x, gy + lean * (1.0 - 2.0 * (x - BX0) / (BX1 - BX0)) + 1.6 * (x * 0.013 + g * 2.0 + k).sin()) })));
	}
	let knot = vec2(BX0 + 120.0 + 760.0 * chance::of(96, k, 2), y0 + BOARD * (0.35 + 0.3 * chance::of(96, k, 3)));
	grain.append(new_ellipse(knot, 14, 5)).append(new_ellipse(knot, 8, 2.5));
	for x in [BX0 + 16.0, BX1 - 16.0] { nails.append(new_circle(vec2(x, y0 + 18), 3.2)).append(new_circle(vec2(x, y0 + BOARD - 18), 3.2)); }
}
boards.add(grain, inks::fine(INK, 0.55));
boards.add(slats, inks::contour(INK, 1.6));
engraving::dark(boards, nails, INK, 1.0);
// The gaps between the boards, black.
for k in 0..(rows - 1) {
	let y = BY + (k + 1) * (BOARD + GAP) - GAP;
	engraving::dark(boards, shapes::closed([vec2(BX0 + 4, y + 2), vec2(BX1 - 4, y + 2), vec2(BX1 - 4, y + GAP - 2), vec2(BX0 + 4, y + GAP - 2)]), INK, 1.4);
}
let blood = new_canvas();
for (text, k) in board_lines {
	let y0 = BY + k * (BOARD + GAP);
	let line = write_line(text, vec2(0, 0), finger);
	let wb = line.bounds();
	blood.add(line.translate_by(vec2(BX0 + 40.0 - wb.min.x, y0 + BOARD / 2.0 - (wb.min.y + wb.max.y) / 2.0)));
}
leaf.figures.add(boards).add(blood);
leaves::clear(leaf, new_rectangle(vec2((BX0 + BX1) / 2.0, BY + rows * (BOARD + GAP) / 2.0), BX1 - BX0 + 24, rows * (BOARD + GAP) + 16), 0);

mw::folio(leaf, 9);
let page = mw::bind(leaf);
journal_entry.add(page);
