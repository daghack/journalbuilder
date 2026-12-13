// Moonwater. The hymnal of the last singer of the drowned choir of the
// Mere, where the moon goes under the black water and the choir go under
// after her, one each moon. She wrote it so that no page tells without
// another: its seven locks are woven through each other, each keyed or laid
// over by a page before or after it, so it is read jumping forward and back
// (the bells, the veil, the choir, the road, the crystals and the year's
// moons, the hymn, the choir again, the lake, the hymn again, the last
// night). The account and the secrets are placeholders for your own.
//
// Once a journal of 9 entries (title, choir, road, veil, hymn, bells, lake,
// crystals, last_night), now one: a section for each, each starting from
// its own seed, its constants carrying its name (TITLE_INK).

import "lib/inks" as inks;
import "lib/chance" as chance;
import "lib/shapes" as shapes;
import "lib/leaves" as leaves;
import "lib/engraving" as engraving;
import "lib/moonwater" as mw;
import "lib/moonwater_story" as story;

// ==== title ====

// The title page. Under the book's name, an arched window on the Mere at
// night: the haunted moon, and about it the year's ring of thirteen moons,
// each month's name by the moon it's drawn as (which the crystals' moons
// are read by, and the choir's dates ordered by); before the moon, as its
// halo, the veiled one, standing on the water where the road begins, her
// eyes the only light in her. In the water, the first instruction.

seed(1101);

const TITLE_INK = mw::ink();

let leaf = mw::leaf("title", 17, #{ stains: 2 });

// ---- the window ----

let L = 140.0;
let R = 1060.0;
let SPRING = 700.0;
let SILL = 1452.0;
let C = vec2(600, 640);
let arch_pts = [vec2(L, SILL)] + shapes::arch_points(vec2(L, SPRING), vec2(R, SPRING), 0.5, 40) + [vec2(R, SILL)];
let window = shapes::closed(arch_pts);
let frame = new_canvas();
frame.add(window, inks::contour(TITLE_INK, 2.6));
frame.add(shapes::shape([vec2(L - 14, SILL + 14)] + shapes::arch_points(vec2(L - 14, SPRING), vec2(R + 14, SPRING), 0.5, 40) + [vec2(R + 14, SILL + 14)]), inks::detail(TITLE_INK, 1.2));
frame.add(new_line(vec2(L - 30, SILL + 14), vec2(R + 30, SILL + 14)), inks::contour(TITLE_INK, 2.0));
leaves::clear(leaf, shapes::closed([vec2(L - 30, SILL + 20)] + shapes::arch_points(vec2(L - 30, SPRING), vec2(R + 30, SPRING), 0.5, 40) + [vec2(R + 30, SILL + 20)]), 4);

// ---- what's in it ----

let moon = mw::haunted_moon(C, 196.0, 11);
let ring = mw::year_ring(C, 330.0, 66.0, #{ from: PI() * 0.78, sweep: PI() * 1.44 });
let her = mw::bride(vec2(600, 1356), 760.0);
let WATER = her.waterline;

// The far shore behind her, and the drowned church's spire out in the water.
let shore = mw::far_shore(WATER, L, R, 3, #{ spire: 900.0 });
let land = new_canvas();
land.add(engraving::mass(shore, new_path().append(ring.holes), TITLE_INK, 1.2));

// The sky, down to the water, round the moon and the ring.
let sky_region = shapes::closed([vec2(L, WATER)] + shapes::arch_points(vec2(L, SPRING), vec2(R, SPRING), 0.5, 40) + [vec2(R, WATER)]);
let sky = mw::night_sky(sky_region, new_path().append(moon.glow).append(ring.holes).append(her.shape).append(shore), 3.6, 12, #{ centre: C, near: 250.0, far: 420.0, stars: 46 });

// Her: a mass of black, the moonlight on her edges and her eyes left bare,
// and the ring's medallions where it passes before her. Her veil and the
// loose strands of her hair fall behind her and the ring.
let strands = new_canvas().add(mw::strands(vec2(572, 612), vec2(440, 566), 6, 22.0, 11), inks::fine(TITLE_INK, 1.1));
let figure = mw::veiled(her, TITLE_INK, 3.2, #{ behind: strands, holes: ring.holes, widths: [0.9, 1.1, 1.0, 1.3] });


// The water: black, the moon's road broken where she stands in it, a ring
// of ripple about her, and the note left bare in it.
let water = shapes::closed([vec2(L, WATER), vec2(R, WATER), vec2(R, SILL), vec2(L, SILL)]);
let said = leaves::note("No page of this book tells without another. She reads over my shoulder in the dark, and she cannot bear to turn a page back. Begin where the bells went down.", vec2(200, 1296), 800, #{ ink: TITLE_INK, size: 28, turn: -0.006 });
let road = mw::road(600.0, WATER + 12.0, 1290.0, 120.0, 40.0, 13);
let ripples = new_path().append((0..3).map(|k| {
	let rx = 330.0 + k * 90.0;
	shapes::sliver(shapes::ellipse_points(vec2(600, WATER + 4 + k * 10), rx, 12 + k * 8, 60).filter(|p| p.y > WATER + 2.0), 6.0 - k * 1.2)
}));
let wet = new_canvas();
wet.add(engraving::black_water(water, new_path().append(road).append(ripples).append(said.hole), TITLE_INK, #{ gap: 2.8, weight: 2.0, seed: 11 }));

leaf.figures.add(sky).add(moon.canvas).add(land).add(wet).add(figure).add(ring.canvas).add(said.canvas).add(frame);

// ---- the book's name ----

mw::heading(leaf, "MOONWATER", vec2(600, 96), 78.0);
let sub = leaves::centred("the hymnal of the drowned choir of the Mere", vec2(600, 172), leaves::note_hand(28.0, TITLE_INK));
leaves::place(leaf, sub, 8);

mw::folio(leaf, 1);
journal_entry.add(mw::bind(leaf));

// ==== choir ====

// The choir. The Mere's eight singers as they stood in the loft, the
// highest voice first (story::choir): seven cut in silhouette as cameos,
// their faces black and their hair white, as it was when they were found,
// a shard of glass at each mouth; under each her name in blood, her voice,
// and the night she went under, by the year's moons (the title page's
// ring gives their order). The eighth frame is the writer's, and empty.
// The road is keyed by the first of them to go under, the lake by the
// third.

seed(2101);

const CHOIR_INK = mw::ink();
const CHOIR_TEAL = mw::teal();
const CHOIR_BLOOD = mw::blood();

let leaf = mw::leaf("choir", 21, #{ stains: 3 });
mw::heading(leaf, "THE CHOIR", vec2(600, 88), 64.0);
mw::jot(leaf, "As we stood in the loft, the highest voice first. They went under one a moon, in the order of the year, and each was found in the reeds at first light, her hair gone white and her mouth full of glass.", vec2(110, 126), 980, #{ size: 26.0, turn: 0.002 });

let ordinals = ["", "first", "second", "third", "fourth", "fifth", "sixth", "seventh", "eighth", "ninth", "tenth", "eleventh", "twelfth", "thirteenth", "fourteenth"];
let MONTHS = story::months();

let RX = 98.0;
let RY = 124.0;
let slots = [vec2(230, 384), vec2(600, 384), vec2(970, 384), vec2(230, 800), vec2(970, 800), vec2(230, 1216), vec2(600, 1216), vec2(970, 1216)];

// A cameo's frame: the oval, a bead round it, a ribbon tied at its head.
let frame_of = |c| {
	let f = new_canvas();
	f.add(new_ellipse(c, RX, RY), inks::contour(CHOIR_INK, 2.2));
	f.add(new_ellipse(c, RX + 10, RY + 10), inks::detail(CHOIR_INK, 1.2));
	f.add(new_ellipse(c, RX + 16, RY + 16), inks::contour(CHOIR_INK, 1.6));
	let beads = new_path().append((0..44).map(|k| {
		let a = 2.0 * PI() * k / 44.0;
		new_circle(c + vec2(a.cos() * (RX + 13), a.sin() * (RY + 13)), 2.0)
	}));
	f.add(beads, inks::detail(CHOIR_INK, 0.9));
	let top = c + vec2(0, -RY - 22);
	f.add(new_curve([top + vec2(-4, 2), top + vec2(-30, -16), top + vec2(-36, 4), top + vec2(-6, 4)]), inks::contour(CHOIR_INK, 1.4));
	f.add(new_curve([top + vec2(4, 2), top + vec2(30, -16), top + vec2(36, 4), top + vec2(6, 4)]), inks::contour(CHOIR_INK, 1.4));
	f.add(new_ellipse(top + vec2(0, 2), 6, 5), inks::contour(CHOIR_INK, 1.4));
	f
};

let cameos = new_canvas();
let labels = new_canvas();
for (singer, k) in story::choir() {
	let c = slots[k];
	let facing = if k % 2 == 0 { 1.0 } else { -1.0 };
	let head = c + vec2(-16.0 * facing, -36.0);
	let pr = mw::profile(head, 116.0, facing, singer.hair);
	let oval = new_ellipse(c, RX, RY);
	// The ground, faintly hatched; her, black; her hair, white, its
	// strands drawn in.
	cameos.add(frame_of.call(c));
	let ground = oval.hatch(4.0, #{ angle: [0.9], roughness: 0.4 }).erase_inside(pr.face, #{ fill_rule: "nonzero" }).erase_inside(pr.hair, #{ fill_rule: "nonzero" });
	cameos.add(ground, inks::fine(mw::indigo(), 0.6));
	let sil = new_canvas();
	sil.add(engraving::mass(pr.face, pr.hair, CHOIR_INK, 1.1));
	cameos.add(sil);
	let hb = pr.hair.bounds();
	let strands = new_path().append((0..16).map(|j| {
		let x = hb.min.x + (hb.max.x - hb.min.x) * (j + 0.5) / 16.0;
		new_curve([vec2(x, hb.min.y), vec2(x + 6 * chance::either_way(21, k * 20 + j, 1), (hb.min.y + hb.max.y) / 2.0), vec2(x + 10 * chance::either_way(21, k * 20 + j, 2), hb.max.y)])
	}));
	cameos.add(strands.erase_outside(pr.hair, #{ fill_rule: "nonzero" }), inks::fine(CHOIR_INK, 0.6));
	cameos.add(pr.hair, inks::detail(CHOIR_INK, 0.9));
	// The glass at her mouth.
	let way = vec2(facing, -0.15).normalized();
	let glass = mw::shard(pr.mouth, way, 34.0);
	cameos.add(glass, inks::contour(CHOIR_TEAL, 1.4));
	cameos.add(mw::crystal_facets(pr.mouth, way, 34.0), inks::fine(CHOIR_TEAL, 0.7));
	// Under it: her name in blood, her voice, the night she went under.
	labels.add(leaves::centred(singer.name, c + vec2(0, RY + 48), leaves::figures_hand(30.0, CHOIR_BLOOD)));
	labels.add(leaves::centred(singer.voice, c + vec2(0, RY + 80), leaves::note_hand(23.0, CHOIR_INK)));
	labels.add(leaves::centred(`under the ${ordinals[singer.night]} night`, c + vec2(0, RY + 108), leaves::note_hand(23.0, CHOIR_INK)));
	labels.add(leaves::centred(`of the ${MONTHS[singer.month]} Moon`, c + vec2(0, RY + 134), leaves::note_hand(23.0, CHOIR_INK)));
}

// The eighth frame, hers: empty, ruled in pencil, a profile begun and
// left off.
let mine = slots[7];
let empty = new_canvas();
let dashes = new_path();
for k in 0..60 {
	if k % 2 == 0 {
		dashes.append(new_polyline((0..=4).map(|j| { let a = 2.0 * PI() * (k + j / 4.0) / 60.0; mine + vec2(a.cos() * RX, a.sin() * RY) })));
		dashes.append(new_polyline((0..=4).map(|j| { let a = 2.0 * PI() * (k + j / 4.0) / 60.0; mine + vec2(a.cos() * (RX + 16), a.sin() * (RY + 16)) })));
	}
}
empty.add(dashes, inks::detail(CHOIR_INK, 1.0));
let begun = mw::profile(mine + vec2(16, -36), 116.0, -1.0, "loose");
empty.add(begun.face.copy().erase_outside(new_rectangle(mine + vec2(0, -70), 260, 110)), inks::pencil(CHOIR_INK, 1.4));
labels.add(leaves::centred("second alto", mine + vec2(0, RY + 80), leaves::note_hand(23.0, CHOIR_INK)));
labels.add(leaves::centred("not yet", mine + vec2(0, RY + 108), leaves::note_hand(23.0, CHOIR_INK)));

// In the middle, the loft's rail, and on it a crystal as they were found.
let mid = vec2(600, 790);
let loft = new_canvas();
let C2 = mid + vec2(0, 30);
let spires = [[vec2(0, -1), 120.0], [vec2(-0.5, -0.86), 86.0], [vec2(0.45, -0.9), 96.0], [vec2(-0.85, -0.5), 56.0], [vec2(0.8, -0.6), 60.0]];
for s in spires {
	let way = s[0].normalized();
	let g = mw::shard(C2, way, s[1]);
	loft.add(g, inks::contour(CHOIR_TEAL, 1.6));
	loft.add(mw::crystal_facets(C2, way, s[1]), inks::detail(CHOIR_TEAL, 0.9));
	loft.add(engraving::shade(g, 2.4, #{ angle: [1.2], lit: vec2(-way.y, way.x) * 9.0 }), inks::fine(CHOIR_TEAL, 0.7));
}
loft.add(new_line(mid + vec2(-150, 36), mid + vec2(150, 36)), inks::contour(CHOIR_INK, 2.0));
for x in [-150.0, -100.0, -50.0, 0.0, 50.0, 100.0, 150.0] {
	loft.add(new_line(mid + vec2(x, 36), mid + vec2(x, 110)), inks::detail(CHOIR_INK, 1.2));
}
loft.add(new_line(mid + vec2(-150, 110), mid + vec2(150, 110)), inks::contour(CHOIR_INK, 2.0));
let said = leaves::note("One of them. It sings if you breathe on it.", mid + vec2(-150, 130), 300, #{ ink: CHOIR_INK, size: 24.0 });
loft.add(said.canvas);

leaf.figures.add(cameos).add(labels).add(empty).add(loft);
for c in slots { leaves::clear(leaf, new_rectangle(c + vec2(0, 56), 2.0 * RX + 120, 2.0 * RY + 230), 0); }
leaves::clear(leaf, new_rectangle(mid + vec2(0, 30), 340, 300), 0);

mw::folio(leaf, 2);
journal_entry.add(mw::bind(leaf));

// ==== road ====

// The road. The moon laid on the Mere, low, and her standing at the far
// end of its road, her arms out; and up the road toward her, swimming, a
// ribbon of light that is what she sings: the road's secret, set letter
// on letter by a name (vigenere_cipher, its alphabet the silence and A to
// Z, keyed by the first of the choir to go under), read from its near
// end up to her.

seed(3101);

const ROAD_INK = mw::ink();
const ROAD_TEAL = mw::teal();

let puzzle = chain("moonwater");
let secrets = puzzle.run();
let sung = secrets.text("road.cipher_text");

let leaf = mw::leaf("road", 33, #{ stains: 2 });
mw::heading(leaf, "THE ROAD", vec2(600, 88), 64.0);

let X0 = 80.0;
let X1 = 1120.0;
let TOP = 150.0;
let FOOT = 1330.0;
let C = vec2(600, 392);

let her = mw::bride(vec2(600, 624), 250.0);
let H = her.waterline;
let moon = mw::haunted_moon(C, 118.0, 31);

// ---- the ribbon: what she sings, swimming up the road ----

// t runs from its near end (0) to her (1); d is how near, for size.
let n = 220;
let mid = [];
let half = [];
for j in 0..=n {
	let t = j * 1.0 / n;
	let d = 1.0 / (1.0 + 7.0 * t);
	let y = H + 10.0 + (FOOT - 30.0 - H - 10.0) * (d - 0.125) / 0.875;
	let x = 600.0 + 330.0 * d * (2.0 * PI() * 1.7 * t + 0.6).sin() + 30.0 * d * (2.0 * PI() * 4.0 * t).sin();
	mid.push(vec2(x, y));
	half.push(6.0 + 38.0 * d);
}
let left = [];
let right = [];
for j in 0..=n {
	let a = mid[if j == 0 { 0 } else { j - 1 }];
	let b = mid[if j == n { n } else { j + 1 }];
	let way = (b - a).normalized();
	let across = vec2(-way.y, way.x);
	let w = half[j] * (if j > n - 12 { (n - j) / 12.0 } else { 1.0 });
	left.push(mid[j] + across * w);
	right.push(mid[j] - across * w);
}
let band = shapes::closed(left + shapes::reversed(right));
// The letters: as big as the ribbon is near, and spaced by their size,
// so the near ones stand apart and the far ones crowd toward her.
let depth = |j| 1.0 / (1.0 + 7.0 * j / n);
let count = sung.len();
let last = n - 40;
// The largest near size at which the letters, each spaced 1.3 times its
// own size along the ribbon, all fit before its last stretch.
let big = 60.0;
let sizes = [];
let reach = [];
loop {
	sizes = [];
	for j in 0..=n { sizes.push(max(big * depth.call(j), 16.0).min(half[j] * 1.6)); }
	reach = [0.0];
	for j in 1..=n { reach.push(reach[j - 1] + (mid[j] - mid[j - 1]).length() / sizes[j]); }
	if reach[last] >= count * 1.3 || big < 20.0 { break; }
	big -= 2.0;
}
let usable = reach[last];
let letters = new_canvas();
let j = 0;
for (ch, k) in sung.chars() {
	let want = (k + 0.5) * usable / count;
	while j < last - 1 && reach[j + 1] < want { j += 1; }
	let a = mid[j];
	let way = mid[j + 1] - a;
	let glyph = if ch == ' ' { "-" } else { ch.to_string() };
	letters.add(write_at(glyph, a, leaves::figures_hand(sizes[j], ROAD_TEAL) + #{ turn: way.angle() + PI() }));
}
let ribbon = new_canvas();
ribbon.add(new_polyline(left), inks::contour(ROAD_INK, 1.2));
ribbon.add(new_polyline(right), inks::contour(ROAD_INK, 1.2));
// Its near end: a dot where to begin.
ribbon.add(new_circle(mid[0] + (mid[0] - mid[3]).normalized() * 18.0, 6), inks::contour(ROAD_TEAL, 2.0));

// ---- the night: sky, the moon low, the water, the road ----

let sky_region = shapes::closed([vec2(X0, TOP), vec2(X1, TOP), vec2(X1, H), vec2(X0, H)]);
let sky = mw::night_sky(sky_region, new_path().append(moon.glow).append(her.shape).append(her.veil), 3.6, 31, #{ centre: C, near: 200.0, far: 360.0, stars: 50 });
let shore = mw::far_shore(H, X0, X1, 5, #{ spire: () });
let land = new_canvas();
land.add(engraving::mass(shore.erase_inside(her.veil, #{ fill_rule: "nonzero" }), new_path(), ROAD_INK, 1.2));
let water = shapes::closed([vec2(X0, H), vec2(X1, H), vec2(X1, FOOT), vec2(X0, FOOT)]);
let road = mw::road(600.0, H + 8.0, FOOT - 10.0, 150.0, 0.0, 31);
let wet = new_canvas();
wet.add(engraving::black_water(water, new_path().append(road).append(band), ROAD_INK, #{ gap: 2.8, weight: 2.0, seed: 31 }));

// Her veil falls behind her.
let figure = mw::veiled(her, ROAD_INK, 3.0, #{ lace: false, widths: [0.8, 0.9, 0.9, 1.1] });

let frame = new_canvas();
frame.add(new_rectangle(vec2(600, (TOP + FOOT) / 2.0), X1 - X0, FOOT - TOP), inks::contour(ROAD_INK, 2.4));
frame.add(new_rectangle(vec2(600, (TOP + FOOT) / 2.0), X1 - X0 + 22, FOOT - TOP + 22), inks::detail(ROAD_INK, 1.1));

leaf.figures.add(sky).add(moon.canvas).add(land).add(wet).add(figure).add(ribbon).add(letters).add(frame);
leaves::clear(leaf, new_rectangle(vec2(600, (TOP + FOOT) / 2.0), X1 - X0 + 40, FOOT - TOP + 40), 0);

mw::jot(leaf, "On the nights the road is laid, what she sings swims up it to her, and I copied it as it rose, from the near end. Set each letter back by a letter of the name, the name over and over; her alphabet begins with the silence before A, twenty-seven to the round.", vec2(80, 1366), 1040, #{ size: 25.0, turn: -0.002 });

mw::folio(leaf, 3);
journal_entry.add(mw::bind(leaf));

// ==== veil ====

// Her veil. Come up out of the water off the jetty the night Maren went
// under, and pressed in the book: a long veil of tulle, sheer, folded on
// itself, its edges worked in lace, a lock of white hair caught in it and
// its crescent pin still through it; and sewn into it a square of black
// lace pierced with nine holes, a knot at its head (turning_grille's
// grille, as it first lies). Laid on the great bell's square (the bells
// page), the knot to the cross, and turned as the moon goes round, it
// reads what keys the road.

seed(4101);

const VEIL_INK = mw::ink();
const VEIL_TEAL = mw::teal();

let puzzle = chain("moonwater");
let secrets = puzzle.run();
let grille = secrets.get("veil.grille").value();

let leaf = mw::leaf("veil", 41, #{ stains: 3, fold: "across" });
mw::heading(leaf, "HER VEIL", vec2(600, 88), 64.0);


// ---- her, under it ----

let CELL = mw::grille_cell();
let N = grille.size;
let SIDE = CELL * N;
let P = vec2(600, 700);
let panel = new_rectangle(P, SIDE + 64, SIDE + 64);
let BLOOD = mw::blood();

// Her face: from the parting of her hair to her chin, the jaw narrowing.
let face_r = [[0.0, 440.0], [70.0, 462.0], [132.0, 540.0], [158.0, 660.0], [152.0, 790.0], [128.0, 900.0], [86.0, 978.0], [36.0, 1010.0], [0.0, 1016.0]];
let face_pts = face_r.map(|p| vec2(600.0 + p[0], p[1]));
let face_left = face_r.map(|p| vec2(600.0 - p[0], p[1]));
let face = shapes::closed(shapes::curve(face_pts, 6) + shapes::reversed(shapes::curve(face_left, 6)));
// Her neck, her shoulders and the hollow of her throat.
let neck = shapes::closed([vec2(538, 970), vec2(662, 970), vec2(676, 1140), vec2(860, 1210), vec2(1000, 1300), vec2(1040, 1430), vec2(160, 1430), vec2(200, 1300), vec2(340, 1210), vec2(524, 1140)]);
// Her hair: parted, falling either side of her face and over her
// shoulders, black, its strands lit.
let hair_left = shapes::closed(shapes::curve([vec2(598, 436), vec2(520, 452), vec2(452, 520), vec2(430, 640), vec2(440, 780), vec2(470, 930), vec2(500, 1050), vec2(470, 1180), vec2(400, 1320), vec2(370, 1430),
	vec2(220, 1430), vec2(250, 1300), vec2(290, 1120), vec2(300, 900), vec2(330, 640), vec2(400, 480), vec2(500, 410), vec2(598, 396)], 5));
let hair_right = shapes::closed(shapes::curve([vec2(602, 396), vec2(700, 410), vec2(800, 480), vec2(870, 640), vec2(900, 900), vec2(930, 1120), vec2(980, 1300), vec2(1000, 1430),
	vec2(850, 1430), vec2(820, 1320), vec2(740, 1180), vec2(700, 1050), vec2(730, 930), vec2(760, 780), vec2(770, 640), vec2(748, 520), vec2(680, 452), vec2(602, 436)], 5));
let hair = new_path().append(hair_left).append(hair_right);
let lit_strands = new_path();
for flip in [1.0, -1.0] {
	for k in 0..7 {
		let f = k / 6.0;
		let x0 = 600.0 - flip * (30.0 + 60.0 * f);
		let pts = [vec2(x0, 420.0 + 8.0 * f), vec2(600.0 - flip * (120.0 + 70.0 * f), 520.0), vec2(600.0 - flip * (180.0 + 60.0 * f), 760.0), vec2(600.0 - flip * (170.0 + 90.0 * f), 1000.0), vec2(600.0 - flip * (210.0 + 120.0 * f), 1260.0), vec2(600.0 - flip * (250.0 + 110.0 * f), 1440.0)];
		lit_strands.append(shapes::sliver(shapes::curve(pts, 6), 2.2 + 2.0 * chance::of(41, k, (flip * 3.0).to_int() + 3)));
	}
}

// The veil, put back from her face but for the lace across her eyes: a
// fall of sheer net from over her crown down past her shoulders, lace at
// its edges.
let veil_r = [[0.0, 300.0], [120.0, 312.0], [250.0, 400.0], [330.0, 600.0], [370.0, 860.0], [420.0, 1140.0], [470.0, 1430.0]];
let veil = shapes::closed(shapes::curve(veil_r.map(|p| vec2(600.0 + p[0], p[1])), 6) + shapes::reversed(shapes::curve(veil_r.map(|p| vec2(600.0 - p[0] * 1.06, p[1])), 6)));
// It falls behind her throat, and its net behind her face and hair and the
// lace across her eyes.
let net = new_canvas().keep_bare(neck, #{ fill_rule: "nonzero" });
net.add(new_canvas().keep_bare(face, #{ fill_rule: "nonzero" }).keep_bare(hair, #{ fill_rule: "nonzero" }).keep_bare(panel)
	.add(veil.hatch(9.0, #{ angle: [0.62, -0.62], roughness: 0.3 }), inks::fine(VEIL_INK, 0.55)));
let lace = new_path();
let picots = new_path();
for flip in [1.0, -1.06] {
	let edge = shapes::curve(veil_r.map(|p| vec2(600.0 + flip * p[0], p[1])), 10);
	for j in 0..(edge.len() - 1) {
		let a = edge[j];
		let b = edge[j + 1];
		let out = vec2(b.y - a.y, a.x - b.x).normalized() * (if flip > 0.0 { 1.0 } else { -1.0 });
		let mid = (a + b) / 2.0;
		let d = (b - a).length();
		lace.append(new_curve([a, mid + out * d * 0.45, b]));
		picots.append(new_circle(mid + out * (d * 0.45 + 4.0), 2.2));
	}
}
net.add(lace, inks::detail(VEIL_INK, 1.0));
net.add(picots, inks::detail(VEIL_INK, 0.8));

// Her, drawn: the face and throat bare in the moonlight, their far side
// shaded; her mouth dark as the lake; a trickle of the lake from under
// the lace down her cheek; the hollow of her throat and her collarbones.
let skin = new_canvas();
let bare_face = new_path().append(face).append(neck);
skin.add(engraving::shade(face, 3.0, #{ angle: [1.35], roughness: 0.5, lit: vec2(-70, -40) }).erase_inside(panel).erase_inside(hair, #{ fill_rule: "nonzero" }), inks::fine(VEIL_INK, 0.8));
skin.add(engraving::shade(neck, 3.2, #{ angle: [1.2], roughness: 0.5, lit: vec2(-60, -20) }).erase_inside(hair, #{ fill_rule: "nonzero" }), inks::fine(VEIL_INK, 0.8));
let under_chin = shapes::closed(shapes::curve([vec2(540, 1000), vec2(600, 1030), vec2(662, 1000), vec2(668, 1060), vec2(600, 1080), vec2(534, 1060)], 5));
skin.add(under_chin.hatch(2.6, #{ angle: [0.2], roughness: 0.4 }), inks::fine(VEIL_INK, 0.8));
skin.add(new_curve([vec2(560, 1186), vec2(600, 1172), vec2(640, 1186)]), inks::detail(VEIL_INK, 1.0));
skin.add(new_curve([vec2(470, 1214), vec2(530, 1196), vec2(580, 1206)]), inks::detail(VEIL_INK, 1.0));
skin.add(new_curve([vec2(620, 1206), vec2(670, 1196), vec2(730, 1214)]), inks::detail(VEIL_INK, 1.0));
skin.add(new_curve([vec2(538, 980), vec2(532, 1080), vec2(524, 1140)]), inks::detail(VEIL_INK, 1.1));
skin.add(new_curve([vec2(662, 980), vec2(668, 1080), vec2(676, 1140)]), inks::detail(VEIL_INK, 1.1));
// The tip of her nose, just showing under the lace.
skin.add(new_curve([vec2(580, 884), vec2(592, 892), vec2(608, 892), vec2(620, 884)]), inks::detail(VEIL_INK, 1.0));
// Her mouth.
let upper = shapes::closed(shapes::curve([vec2(548, 938), vec2(572, 922), vec2(592, 920), vec2(600, 926), vec2(608, 920), vec2(628, 922), vec2(652, 938), vec2(600, 942)], 6));
let lower = shapes::closed(shapes::curve([vec2(550, 940), vec2(600, 944), vec2(650, 940), vec2(628, 962), vec2(600, 968), vec2(572, 962)], 6));
let lips = new_path().append(upper).append(lower);
skin.add(lips.hatch(1.6, #{ angle: [0.15, 1.7], roughness: 0.3, holes: shapes::sliver([vec2(574, 952), vec2(600, 956), vec2(624, 952)], 4.0) }), inks::fine(BLOOD, 1.0));
skin.add(lips, inks::detail(BLOOD, 1.2));
skin.add(new_curve([vec2(548, 938), vec2(600, 942), vec2(652, 938)]), inks::contour(VEIL_INK, 1.3));
let trickle = new_tube([vec2(520, 872), vec2(516, 920), vec2(522, 980), vec2(530, 1040)], [6.0, 4.0, 3.0, 0.8]);
skin.add(engraving::dark(trickle, VEIL_INK, 1.0));
// The choker, and her crescent pin hung from it at her throat.
let PIN = vec2(600, 1128);
skin.add(new_curve([vec2(528, 1100), vec2(600, 1118), vec2(672, 1100)]), inks::contour(VEIL_INK, 3.0));
let m = art::moon(PIN, 20, 0.86);
skin.add(m.outline, inks::contour(VEIL_INK, 1.6));
skin.add(engraving::dark(m.dark, VEIL_INK, 1.2));

// Her hair over all but her face.
let locks = new_canvas();
locks.add(engraving::mass(hair, lit_strands, VEIL_INK, 1.3));
let loose = mw::strands(vec2(300, 1100), vec2(140, 1440), 10, 30.0, 41).append(mw::strands(vec2(900, 1100), vec2(1080, 1440), 10, 30.0, 42));
locks.add(loose, inks::fine(VEIL_INK, 0.9));


// ---- the lace across her eyes: black, pierced ----

let holes = new_path().append(grille.holes.map(|h| {
	let at = P + vec2(-SIDE / 2.0 + (h % N + 0.5) * CELL, -SIDE / 2.0 + (h / N + 0.5) * CELL);
	new_rectangle(at, CELL - 6, CELL - 6)
}));
let black = new_canvas();
// Its border: a band of lace, crescents and drops cut out of it.
let border_bare = new_path();
for k in 0..(4 * (N + 1)) {
	let t = k * 1.0 / (N + 1);
	let s = (k / (N + 1)).to_int();
	let f = t - s;
	let half = SIDE / 2.0 + 16.0;
	let at = if s == 0 { P + vec2(-half + 2.0 * half * f, -half) } else if s == 1 { P + vec2(half, -half + 2.0 * half * f) } else if s == 2 { P + vec2(half - 2.0 * half * f, half) } else { P + vec2(-half, half - 2.0 * half * f) };
	border_bare.append(new_circle(at, 4.0));
	let next = at + (if s == 0 { vec2(CELL / 2.0, 0) } else if s == 1 { vec2(0, CELL / 2.0) } else if s == 2 { vec2(-CELL / 2.0, 0) } else { vec2(0, -CELL / 2.0) });
	border_bare.append(shapes::sliver(shapes::arc_points(next, 6.0, 0.4, PI() * 1.6, 8).map(|p| p), 2.4));
}
black.add(engraving::mass(panel, new_path().append(holes).append(border_bare), VEIL_INK, 1.1));
// The holes' edges, oversewn, and the cells ruled faint across the black.
let stitch = new_path();
for h in grille.holes {
	let at = P + vec2(-SIDE / 2.0 + (h % N + 0.5) * CELL, -SIDE / 2.0 + (h / N + 0.5) * CELL);
	let r = (CELL - 6) / 2.0;
	for j in 0..8 {
		let f = -r + (2.0 * r) * (j + 0.5) / 8.0;
		stitch.append(new_line(at + vec2(f, -r - 3), at + vec2(f, -r + 1)));
		stitch.append(new_line(at + vec2(f, r - 1), at + vec2(f, r + 3)));
		stitch.append(new_line(at + vec2(-r - 3, f), at + vec2(-r + 1, f)));
		stitch.append(new_line(at + vec2(r - 1, f), at + vec2(r + 3, f)));
	}
}
black.add(stitch, inks::detail(VEIL_INK, 0.9));
black.add(new_rectangle(P, SIDE + 64, SIDE + 64), inks::contour(VEIL_INK, 1.6));
// The knot at its head, in teal: the end that lies to the bell's cross.
let K = P + vec2(0, -SIDE / 2.0 - 50);
let knot = new_canvas();
knot.add(new_ellipse(K, 11, 8), inks::contour(VEIL_TEAL, 2.0));
knot.add(new_curve([K + vec2(-8, 2), K + vec2(-40, -18), K + vec2(-52, 4), K + vec2(-10, 6)]), inks::contour(VEIL_TEAL, 1.8));
knot.add(new_curve([K + vec2(8, 2), K + vec2(40, -18), K + vec2(52, 4), K + vec2(10, 6)]), inks::contour(VEIL_TEAL, 1.8));
knot.add(new_curve([K + vec2(-4, 8), K + vec2(-14, 30), K + vec2(-22, 44)]), inks::contour(VEIL_TEAL, 1.6));
knot.add(new_curve([K + vec2(4, 8), K + vec2(16, 28), K + vec2(26, 40)]), inks::contour(VEIL_TEAL, 1.6));

// A few come loose across her face and the lace, as the wind has them.
let across = new_canvas();
across.add(mw::strands(vec2(470, 520), vec2(780, 1010), 5, 40.0, 43).erase_inside(holes), inks::fine(VEIL_INK, 1.0));
leaf.figures.add(net).add(skin).add(locks).add(black).add(knot).add(across);
leaves::clear(leaf, veil, 10);
leaves::clear(leaf, panel, 10);

mw::jot(leaf, "Her veil came up off the jetty the night Maren went under; I have seen it on her since. Lay it on the great bell's square, its knot to the cross, and read through it row by row; then turn it a quarter the way a clock's hands go, and read again, till it has come round.", vec2(80, 1446), 1040, #{ size: 25.0, turn: -0.003 });

mw::folio(leaf, 4);
journal_entry.add(mw::bind(leaf));

// ==== hymn ====

// The hymn. The Swimming Song as she taught it, under a lyre strung
// across the moon's horns: five staves of it, five notes to a bar, and in
// its two voices, the hollow notes and the full, the hymn's secret, a bar
// to a letter (baconian: the hollow 0, the full 1, five to a letter, the
// silence first and then A). Below, its words, which the last page's
// numbers are counted into (book_cipher, the hymn's words its book).

seed(5101);

const HYMN_INK = mw::ink();
const HYMN_TEAL = mw::teal();

let puzzle = chain("moonwater");
let secrets = puzzle.run();
let marks = secrets.get("hymn.marks").value();

let leaf = mw::leaf("hymn", 51, #{ stains: 2 });
mw::heading(leaf, "THE SWIMMING SONG", vec2(600, 88), 54.0);

// The lyre, and either side of it what she said of the song.
let lyre = mw::moon_lyre(vec2(600, 270), 112.0, 7);
leaves::place(leaf, lyre.canvas, 10);
mw::jot(leaf, "As she taught it me on the jetty, her mouth at my ear, her hand on my throat to feel it right.", vec2(90, 160), 340, #{ size: 25.0, turn: -0.01 });
mw::jot(leaf, "She sings it in two voices, the hollow and the full, five notes to a bar and a bar to each of her letters; and her letters begin with the silence, then A.", vec2(770, 160), 350, #{ size: 25.0, turn: 0.008 });

// ---- the staves ----

let S = 15.0;
let X0 = 110.0;
let X1 = 1090.0;
let bars_per = [7, 6, 6, 6, 6];
let music = new_canvas();
let letter = 0;
let pitch = 4;
for (bars, row) in bars_per {
	let bottom = 470.0 + row * 140.0;
	let lines = new_path().append((0..5).map(|l| new_line(vec2(X0, bottom - l * S), vec2(X1, bottom - l * S))));
	music.add(lines, inks::detail(HYMN_INK, 0.9));
	music.add(new_line(vec2(X0, bottom), vec2(X0, bottom - 4.0 * S)), inks::contour(HYMN_INK, 1.6));
	music.add(new_line(vec2(X1, bottom), vec2(X1, bottom - 4.0 * S)), inks::contour(HYMN_INK, 1.6));
	// Its clef: a crescent moon.
	music.add(inks::moon(art::moon(vec2(X0 + 30, bottom - 2.0 * S), 2.4 * S, 0.82), HYMN_INK, 1.2));
	let start = X0 + 80.0;
	let bar_w = (X1 - start) / bars;
	for b in 0..bars {
		let x_bar = start + b * bar_w;
		for k in 0..5 {
			let m = marks[letter * 5 + k];
			let step = (chance::of(51, letter * 5 + k, 1) * 5.0).floor().to_int() - 2;
			pitch = max(-2, min(10, pitch + step));
			let x = x_bar + bar_w * (k + 0.75) / 5.6;
			let y = bottom - pitch * S / 2.0;
			music.add(mw::note_head(vec2(x, y), S, m == 1, pitch < 4));
			// Ledger lines for notes off the stave.
			let ledger = new_path();
			if pitch <= -2 { ledger.append(new_line(vec2(x - S, bottom + S), vec2(x + S, bottom + S))); }
			if pitch >= 10 { ledger.append(new_line(vec2(x - S, bottom - 5.0 * S), vec2(x + S, bottom - 5.0 * S))); }
			if !ledger.is_empty { music.add(ledger, inks::detail(HYMN_INK, 1.0)); }
		}
		letter += 1;
		if b < bars - 1 || row == 4 {
			let xb = x_bar + bar_w;
			music.add(new_line(vec2(xb, bottom), vec2(xb, bottom - 4.0 * S)), inks::detail(HYMN_INK, 1.2));
		}
	}
	if row == 4 {
		music.add(new_line(vec2(X1 - 6, bottom), vec2(X1 - 6, bottom - 4.0 * S)), inks::contour(HYMN_INK, 3.0));
	}
}
leaves::place(leaf, music, 12);

// ---- its words ----

let words = content("hymn");
let verse = new_canvas();
let y = 1146.0;
for line in words.split("\n") {
	verse.add(leaves::centred(line, vec2(600, y), leaves::figures_hand(27.0, HYMN_INK)));
	y += 38.0;
}
let vb = verse.bounds();
let cartouche = new_rectangle((vb.min + vb.max) / 2.0, vb.max.x - vb.min.x + 80, vb.max.y - vb.min.y + 50);
verse.add(cartouche, inks::detail(HYMN_INK, 1.2));
verse.add(new_rectangle((vb.min + vb.max) / 2.0, vb.max.x - vb.min.x + 92, vb.max.y - vb.min.y + 62), inks::contour(HYMN_INK, 1.6));
leaves::place(leaf, verse, 10);

mw::folio(leaf, 5);
journal_entry.add(mw::bind(leaf));

// ==== bells ====

// The bells. The Mere cut through at the dark of the moon: her boat on
// the black water above, and on the bed below, the drowned church's six
// bells still hung in their frame, their ropes floating up to the
// surface, each knotted as its bell rang (morse_code: a short knot a
// short stroke, a long one a long, read upward, a rope a word, the first
// bell's first). Beside them the great bell, fallen from the frame, and
// cast on its waist a square of six by six letters, which her veil (the
// veil page) is laid on (turning_grille).

seed(6101);

const BELLS_INK = mw::ink();
const BELLS_TEAL = mw::teal();

let puzzle = chain("moonwater");
let secrets = puzzle.run();
let words = mw::morse_words(secrets.get("bells.marks").value());
let square = secrets.text("veil.cipher_text");

let leaf = mw::leaf("bells", 61, #{ stains: 2 });

let X0 = 70.0;
let X1 = 1130.0;
let SURFACE = 330.0;
let BED = 1440.0;

mw::heading(leaf, "THE BELLS", vec2(600, 88), 64.0);
mw::jot(leaf, "At the dark of the moon they ring under the boat. Their ropes float up to me, and I knotted each as its bell rang: a short knot for a short stroke, a long for a long. Read them upward, as the sound comes, the first bell to the sixth.", vec2(90, 118), 1020, #{ turn: 0.003, size: 26.0 });

// ---- the bells, hung in their frame on the bed ----

let BW = 70.0;
let BH = 80.0;
let BEAM = 1010.0;
let xs = (0..6).map(|k| 130.0 + k * 78.0);
let hung = xs.map(|x| mw::bell(vec2(x, BEAM + 40), BW, BH));
let frame = new_path();
frame.append(shapes::closed([vec2(92, BEAM - 12), vec2(560, BEAM - 14), vec2(560, BEAM + 12), vec2(92, BEAM + 12)]));
for x in [96.0, 548.0] {
	frame.append(shapes::closed([vec2(x - 10, BEAM), vec2(x + 10, BEAM), vec2(x + 12, BED + 4), vec2(x - 12, BED + 4)]));
}
// Braces, and the stocks the bells hang from.
frame.append(new_tube([vec2(104, BEAM + 140), vec2(170, BEAM + 14)], [12.0, 12.0]));
frame.append(new_tube([vec2(540, BEAM + 140), vec2(474, BEAM + 14)], [12.0, 12.0]));
let stocks = new_path().append(xs.map(|x| shapes::closed([vec2(x - 6, BEAM + 10), vec2(x + 6, BEAM + 10), vec2(x + 6, BEAM + 40), vec2(x - 6, BEAM + 40)])));
frame.append(stocks);
let bells_shape = new_path().append(hung.map(|b| b.shape));

// The great bell, fallen, standing on the bed.
let GREAT = mw::bell(vec2(852, 770), 540.0, 660.0);
let CELL = mw::grille_cell();
let PANEL = vec2(GREAT.waist.x, GREAT.waist.y + 10.0);
let SIDE = CELL * 6.0;
let panel = new_rectangle(PANEL, SIDE + 20, SIDE + 20);

// ---- the ropes: each a word, knotted letter by letter, rising ----

let ropes = new_path();
let knots = new_path();
for (word, k) in words {
	let x = xs[k];
	let foot = BEAM - 14.0;
	let sway = |y| x + 7.0 * ((y * 0.013) + k * 1.3).sin() + 4.0 * ((y * 0.031) + k).sin() + (foot - y) * 0.012 * chance::either_way(61, k, 1);
	let pts = (0..=40).map(|j| { let y = foot - (foot - SURFACE - 4.0) * j / 40.0; vec2(sway.call(y), y) });
	ropes.append(shapes::sliver(pts, 5.0));
	let y = foot - 34.0;
	for letter in word {
		for m in letter {
			let len = if m == 2 { 30.0 } else { 11.0 };
			let mid = y - len / 2.0;
			knots.append(new_ellipse(vec2(sway.call(mid), mid), 7.5, len / 2.0 + 1.0));
			y -= len + 9.0;
		}
		y -= 30.0;
	}
}

// ---- the water and the bed ----

let below = new_canvas();
let water = shapes::closed([vec2(X0, SURFACE), vec2(X1, SURFACE), vec2(X1, BED), vec2(X0, BED)]);
let wall_of_bell = new_path().append(GREAT.shape).append(GREAT.canon);
let said = leaves::note("The great bell fell from the frame the year the water came. This is cast on its waist, as the founder left it, the cross at its head.", vec2(640, 470), 430, #{ ink: BELLS_INK, size: 25, turn: -0.01 });
let bare = new_path().append(frame).append(bells_shape).append(ropes).append(knots).append(wall_of_bell);
// A few weeds standing up off the bed, and silt drifting.
let weed = new_path().append((0..14).map(|k| {
	let x = X0 + 30 + (X1 - X0 - 60) * chance::of(62, k, 1);
	let h = 60.0 + 140.0 * chance::of(62, k, 2);
	shapes::sliver(shapes::curve([vec2(x, BED), vec2(x + 10 * chance::either_way(62, k, 3), BED - h * 0.5), vec2(x + 24 * chance::either_way(62, k, 4), BED - h)], 4), 4.0)
}));
bare.append(weed);
// The sound coming up: bubbles off the bells as they ring, rising.
let bubbles = new_path().append((0..70).map(|k| {
	let x = 120.0 + 420.0 * chance::of(63, k, 1);
	let y = SURFACE + 40.0 + (BEAM - SURFACE - 60.0) * chance::of(63, k, 2) ** 0.7;
	new_circle(vec2(x, y), 1.5 + 4.0 * chance::of(63, k, 3) ** 2.0)
}));
bare.append(bubbles);
below.add(mw::deep_water(water, bare.append(said.hole), BELLS_INK, 3.0, #{ seed: 61, wave: 0.6, from: SURFACE, to: BED - 200.0 }));

// The bed: silt and stones, pale, under the water's foot.
let bed = new_canvas();
let silt = new_path();
let y = BED + 6.0;
while y < BED + 56.0 {
	let pts = (0..=30).map(|j| { let x = X0 + (X1 - X0) * j / 30.0; vec2(x, y + 2.0 * (x * 0.04 + y).sin()) });
	silt.append(new_polyline(pts));
	y += 7.0;
}
bed.add(silt, inks::fine(BELLS_INK, 0.8));
bed.add(new_line(vec2(X0, BED), vec2(X1, BED)), inks::contour(BELLS_INK, 2.0));

// The frame and the bells: bare timber and bronze in the dark, shaded.
let metal = new_canvas();
metal.add(frame, inks::contour(BELLS_INK, 1.4));
metal.add(engraving::shade(frame, 3.0, #{ angle: [0.0], lit: vec2(-6, -4) }), inks::detail(BELLS_INK, 0.7));
for (b, k) in hung {
	metal.add(b.shape, inks::contour(BELLS_INK, 1.4));
	metal.add(engraving::shade(b.shape, 2.6, #{ angle: [1.4], lit: vec2(-10, -6) }), inks::detail(BELLS_INK, 0.8));
	metal.add(b.mouth, inks::detail(BELLS_INK, 1.0));
	metal.add(leaves::centred(roman(k + 1), b.waist, leaves::figures_hand(15.0, BELLS_INK)));
}
metal.add(ropes, inks::detail(BELLS_INK, 0.6));
metal.add(knots, inks::contour(BELLS_INK, 1.1));
metal.add(weed, inks::fine(BELLS_INK, 0.6));

// The great bell: bronze, its bands, its shadow SIDE hatched deep, its
// mouth dark; on its waist the panel, the square in it in teal.
let great = new_canvas();
great.add(GREAT.shape, inks::contour(BELLS_INK, 2.4));
great.add(GREAT.canon, inks::contour(BELLS_INK, 2.0));
let shade_lines = engraving::shade(GREAT.shape, 3.0, #{ angle: [1.45], roughness: 0.5, lit: vec2(-120, -40) });
great.add(shade_lines.erase_inside(panel), inks::detail(BELLS_INK, 0.9));
let deep = engraving::shade(GREAT.shape, 2.2, #{ angle: [0.3], roughness: 0.5, lit: vec2(-200, -60) });
great.add(deep.erase_inside(panel), inks::detail(BELLS_INK, 0.8));
for y in [0.12, 0.15, 0.76, 0.79, 0.88] {
	let yy = 770.0 + 660.0 * y;
	great.add(new_line(vec2(500, yy), vec2(1200, yy)).erase_outside(GREAT.shape), inks::detail(BELLS_INK, 1.0));
}
great.add(engraving::dark(shapes::closed(shapes::ellipse_points(vec2(852, 770 + 660 * 0.975), 540 * 0.5, 540 * 0.06, 60)), BELLS_INK, 2.0));
great.add(panel, inks::contour(BELLS_INK, 2.0));
great.add(new_rectangle(PANEL, SIDE, SIDE), inks::detail(BELLS_INK, 1.2));
let cells = new_path();
for j in 1..6 {
	cells.append(new_line(PANEL + vec2(-SIDE / 2.0 + j * CELL, -SIDE / 2.0), PANEL + vec2(-SIDE / 2.0 + j * CELL, SIDE / 2.0)));
	cells.append(new_line(PANEL + vec2(-SIDE / 2.0, -SIDE / 2.0 + j * CELL), PANEL + vec2(SIDE / 2.0, -SIDE / 2.0 + j * CELL)));
}
great.add(cells, inks::pencil(BELLS_INK, 0.9));
for (ch, n) in square.chars() {
	let at = PANEL + vec2(-SIDE / 2.0 + (n % 6 + 0.5) * CELL, -SIDE / 2.0 + (n / 6 + 0.5) * CELL);
	great.add(leaves::centred(ch.to_string(), at, leaves::figures_hand(32.0, BELLS_TEAL)));
}
// The cross at its head, over the panel.
let cross = PANEL + vec2(0, -SIDE / 2.0 - 30);
great.add(new_line(cross + vec2(0, -12), cross + vec2(0, 12)), inks::contour(BELLS_TEAL, 2.0));
great.add(new_line(cross + vec2(-8, -4), cross + vec2(8, -4)), inks::contour(BELLS_TEAL, 2.0));

// ---- above: the moonless night, and her boat ----

let sky_region = shapes::closed([vec2(X0, 262), vec2(X1, 262), vec2(X1, SURFACE), vec2(X0, SURFACE)]);
let dark_moon = vec2(980, 286);
let boat = shapes::closed(shapes::curve([vec2(200, SURFACE - 6), vec2(260, SURFACE + 16), vec2(400, SURFACE + 20), vec2(520, SURFACE + 8), vec2(560, SURFACE - 14), vec2(400, SURFACE - 4)], 6));
let her = shapes::closed(shapes::curve([vec2(372, SURFACE - 4), vec2(368, SURFACE - 40), vec2(378, SURFACE - 62), vec2(392, SURFACE - 66), vec2(400, SURFACE - 50), vec2(406, SURFACE - 8)], 5));
let above = new_canvas();
let sky = mw::night_sky(sky_region, new_path().append(new_circle(dark_moon, 34)).append(boat).append(her), 3.4, 61, #{ centre: dark_moon, near: 2000.0, far: 3000.0, stars: 16 });
above.add(sky);
above.add(engraving::dark(new_circle(dark_moon, 28), BELLS_INK, 1.8));
above.add(new_circle(dark_moon, 31), inks::fine(BELLS_INK, 0.8));
above.add(engraving::mass(new_path().append(boat).append(her), new_path(), BELLS_INK, 1.2));
above.add(new_line(vec2(X0, SURFACE), vec2(X1, SURFACE)), inks::contour(BELLS_INK, 1.6));

leaf.figures.add(above).add(below).add(bed).add(metal).add(great).add(said.canvas);
leaves::clear(leaf, shapes::closed([vec2(X0, 258), vec2(X1, 258), vec2(X1, BED + 60), vec2(X0, BED + 60)]), 6);
leaves::clear(leaf, said.hole, 6);

mw::folio(leaf, 6);
journal_entry.add(mw::bind(leaf));

// ==== lake ====

// The lake. The Mere as she sounded it, by night: a chart, its shore
// drawn from her soundings, which came out as a woman's face in profile,
// the wood behind it her hair, and in its deep, small and black, the face
// again. On it, where each of the choir's things went down, the thing and
// its owner's name in blood, and a line of soundings from it to the deep
// in teal, a figure a fathom (straddling_checkerboard, keyed by the third
// of them to go under, as the hymn says). Read the lines in the order the
// water took them (the choir page, with the title page's ring, gives it),
// each from the thing to the deep. Under the chart her mother's board,
// ruled and left empty, and how to fill it.

seed(7101);

const LAKE_INK = mw::ink();
const LAKE_TEAL = mw::teal();
const LAKE_BLOOD = mw::blood();
const LAKE_INDIGO = mw::indigo();

let puzzle = chain("moonwater");
let secrets = puzzle.run();
let digits = secrets.get("lake.cipher_text").value();

// `pts` drawn toward `centre`, `f` of the way out.
fn drawn_toward(pts, centre, f) { pts.map(|q| centre + (q - centre) * f) }

// How far from `from` along `way` (a unit vec) the closed outline through
// `pts` first is.
fn reach_of(pts, from, way) {
	let best = 1.0e9;
	let n = pts.len();
	for j in 0..n {
		let a = pts[j];
		let e = pts[(j + 1) % n] - a;
		let den = way.x * e.y - way.y * e.x;
		if den.abs() < 1.0e-9 { continue; }
		let ad = a - from;
		let t = (ad.x * e.y - ad.y * e.x) / den;
		let u = (ad.x * way.y - ad.y * way.x) / den;
		if t > 0.0 && u >= 0.0 && u <= 1.0 && t < best { best = t; }
	}
	best
}

// Whether `q` is inside the closed outline through `pts`.
fn is_within(pts, q) {
	let n = pts.len();
	let within = false;
	for j in 0..n {
		let a = pts[j];
		let b = pts[(j + 1) % n];
		if (a.y > q.y) != (b.y > q.y) {
			let x = a.x + (q.y - a.y) * (b.x - a.x) / (b.y - a.y);
			if q.x < x { within = !within; }
		}
	}
	within
}

// The closed outline through `pts` broken into dashes `on` long, `off`
// apart (dots, when `on` is short).
fn dashes_of(pts, on, off) {
	let out = new_path();
	let n = pts.len();
	let run = [pts[0]];
	let drawing = true;
	let left = on;
	let prev = pts[0];
	for j in 1..=n {
		let q = pts[j % n];
		let at = prev;
		let rest = (q - prev).length();
		while rest > left {
			let m = at + (q - at).normalized() * left;
			if drawing { run.push(m); out.append(new_polyline(run)); run = []; } else { run = [m]; }
			drawing = !drawing;
			rest -= left;
			at = m;
			left = if drawing { on } else { off };
		}
		left -= rest;
		if drawing { run.push(q); }
		prev = q;
	}
	if drawing && run.len() > 1 { out.append(new_polyline(run)); }
	out
}

let leaf = mw::leaf("lake", 71, #{ stains: 3 });
mw::heading(leaf, "THE MERE", vec2(600, 88), 64.0);

let X0 = 80.0;
let X1 = 1120.0;
let TOP = 140.0;
let FOOT = 1070.0;
let frame_box = new_rectangle(vec2((X0 + X1) / 2.0, (TOP + FOOT) / 2.0), X1 - X0, FOOT - TOP);
// Everything beyond the chart's inner rule, to erase what runs past it.
let NX0 = X0 + 10.0;
let NX1 = X1 - 10.0;
let NY0 = TOP + 10.0;
let NY1 = FOOT - 10.0;
let outside = new_path().append(shapes::closed([vec2(-400, -400), vec2(1600, -400), vec2(1600, 2000), vec2(-400, 2000)]))
	.append(shapes::shape(shapes::reversed(shapes::wound([vec2(NX0, NY0), vec2(NX1, NY0), vec2(NX1, NY1), vec2(NX0, NY1)]))));
let OUT = #{ fill_rule: "nonzero" };

// ---- the shore: her face, turned to the west ----

let H = 820.0;
let AT = vec2(650, 600);
let p = |x, y| AT + vec2(-x, y) * H;
let brow = [[0.0, -0.5], [0.18, -0.47], [0.3, -0.38], [0.355, -0.25], [0.37, -0.13], [0.352, -0.075], [0.375, -0.02], [0.45, 0.075],
	[0.405, 0.115], [0.39, 0.14], [0.415, 0.178], [0.388, 0.212], [0.408, 0.242], [0.362, 0.29], [0.372, 0.345], [0.31, 0.415], [0.2, 0.45]];
let nape = [[-0.12, 0.52], [-0.24, 0.32], [-0.33, 0.06], [-0.31, -0.24], [-0.19, -0.44]];
// The shore itself runs out at the foot of the chart down her neck; the
// deeps inside it are her head alone, its neck cut short.
let full = (brow + [[0.175, 0.6], [0.17, 1.3], [-0.09, 1.3], [-0.11, 0.62]] + nape).map(|q| p.call(q[0], q[1]));
let head = (brow + [[0.17, 0.56], [0.06, 0.63], [-0.06, 0.6]] + nape).map(|q| p.call(q[0], q[1]));
let shore = shapes::loop_curve(full, 6);
let skull = shapes::loop_curve(head, 6);
let lake = shapes::closed(shore);
let D = p.call(0.04, -0.02);

// ---- where each of their things went down, and the soundings from it ----

let RUNS = [5, 4, 5, 4, 5, 4, 4];
let WHERE = #{ MAREN: [25.0, 1.0], CALLA: [200.0, -1.0], VESNA: [112.0, 1.0], LIORA: [340.0, 1.0], SABINE: [262.0, 1.0], ODILE: [70.0, -1.0], NERYS: [228.0, -1.0] };
let things = new_canvas();
let marks = new_canvas();
let kept = new_path();
let first = 0;
for (singer, k) in story::drowned_in_order() {
	let w = WHERE[singer.name];
	let way = shapes::polar(w[0] * PI() / 180.0);
	let across = vec2(-way.y, way.x) * w[1];
	let R = min(reach_of(skull, D, way), 440.0);
	let at = D + way * (R - 44.0);
	things.add(mw::lost(singer.lost, at, 52.0, w[0] * 0.013 + k * 0.9));
	kept.append(new_circle(at, 31));
	let name = leaves::centred(singer.name, at + across * 50.0 + way * 6.0, leaves::figures_hand(19.0, LAKE_BLOOD));
	things.add(name);
	let nb = name.bounds();
	kept.append(new_rectangle(nb.center, nb.max.x - nb.min.x + 14, nb.max.y - nb.min.y + 10));
	// The soundings, from the thing to the deep.
	let n = RUNS[k];
	let r0 = R - 44.0 - 50.0;
	let r1 = 0.21 * R + 36.0;
	let step = (r0 - r1) / (n - 1);
	let size = if step < 31.0 { 21.0 } else { 24.0 };
	for j in 0..n {
		let q = D + way * (r0 - j * step);
		marks.add(leaves::centred(digits[first + j].to_string(), q, leaves::figures_hand(size, LAKE_TEAL)));
		kept.append(new_circle(q, 15));
	}
	first += n;
	// The line it was sounded along, dotted, and where it goes.
	let dots = new_path();
	let r = R - 44.0 - 26.0;
	while r > r1 - 14.0 {
		let near = false;
		for j in 0..n { if (r - (r0 - j * step)).abs() < 13.0 { near = true; } }
		if !near { dots.append(new_circle(D + way * r, 1.2)); }
		r -= 7.0;
	}
	marks.add(dots, inks::detail(LAKE_TEAL, 1.2));
	let tip = D + way * (r1 - 22.0);
	marks.add(new_polyline([tip + way * 9.0 + vec2(-way.y, way.x) * 6.0, tip, tip + way * 9.0 - vec2(-way.y, way.x) * 6.0]), inks::contour(LAKE_TEAL, 1.3));
}

// The old church, under, and its bells.
let church_way = shapes::polar(-0.82);
let church_at = D + church_way * (0.76 * reach_of(skull, D, church_way));
let plan_pts = church_plan(church_at);
fn church_plan(c) {
	let u = 9.0;
	[[-4, -1], [-1.5, -1], [-1.5, -3], [1.5, -3], [1.5, -1], [4, -1], [4.6, -0.5], [5, 0], [4.6, 0.5], [4, 1], [1.5, 1], [1.5, 3], [-1.5, 3], [-1.5, 1], [-4, 1]].map(|q| c + vec2(q[0], q[1]).rotated(-0.5) * u)
}
let church = new_canvas();
church.add(dashes_of(plan_pts, 7.0, 4.0), inks::contour(LAKE_INK, 1.4));
church.add(new_line(church_at + vec2(0, -9), church_at + vec2(0, 9)), inks::contour(LAKE_INK, 1.4));
church.add(new_line(church_at + vec2(-6, -3), church_at + vec2(6, -3)), inks::contour(LAKE_INK, 1.4));
let said = leaves::note("the old church, under, and its bells", church_at + vec2(-70, 40), 150, #{ ink: LAKE_INK, size: 19.0, turn: -0.02 });
church.add(said.canvas);
kept.append(new_circle(church_at, 52)).append(said.hole);

// ---- the water: lined close along the shore, the deeps dotted, and in
// the deepest her face again, black ----

let water = new_canvas();
let lining = new_path().append([0.984, 0.966, 0.946, 0.922, 0.894, 0.862].map(|f| shapes::closed(drawn_toward(shore, D, f))));
lining.erase_outside(lake, OUT).erase_inside(kept, OUT).erase_inside(outside, OUT);
water.add(lining, inks::fine(LAKE_INDIGO, 0.8));
let deeps = new_path().append(dashes_of(drawn_toward(skull, D, 0.7), 1.2, 8.0)).append(dashes_of(drawn_toward(skull, D, 0.5), 9.0, 6.0));
deeps.erase_inside(kept, #{ fill_rule: "nonzero" });
water.add(deeps, inks::detail(LAKE_INDIGO, 1.0));
let deep = shapes::closed(drawn_toward(skull, D, 0.21));
water.add(shapes::closed(drawn_toward(skull, D, 0.245)), inks::fine(LAKE_INK, 0.7));
water.add(engraving::dark(deep, LAKE_INK, 1.6));

// ---- the land: the wood behind her, her hair; banks; trees ----

let hair_ctrl = [[0.2, -0.53], [0.0, -0.56], [-0.2, -0.54], [-0.36, -0.38], [-0.44, -0.16], [-0.48, 0.12], [-0.52, 0.42], [-0.58, 0.72], [-0.66, 1.0]].map(|q| p.call(q[0], q[1]));
let hair_w = [0.06, 0.2, 0.26, 0.32, 0.36, 0.38, 0.4, 0.44, 0.5].map(|w| w * H);
let hair_pts = shapes::tube(hair_ctrl, hair_w);
let hair = shapes::closed(hair_pts);
let line_of_it = shapes::curve(hair_ctrl, 8);
let strands = new_path();
let along = line_of_it.len();
for j in 0..40 {
	let d0 = -190.0 + 380.0 * chance::of(71, j, 1);
	let wave = 6.0 + 16.0 * chance::of(71, j, 5);
	let freq = 0.05 + 0.08 * chance::of(71, j, 6);
	let drift = 50.0 * chance::either_way(71, j, 7);
	let a = (chance::of(71, j, 2) * 0.45 * along).floor().to_int();
	let b = along - (chance::of(71, j, 3) * 0.4 * along).floor().to_int();
	if b - a < 6 { continue; }
	let pts = (a..b).map(|i| {
		let t = (i - a) * 1.0 / (b - a);
		line_of_it[i] + shapes::side(line_of_it, i) * (d0 + drift * t + wave * (i * freq + j).sin())
	});
	let w = if j % 3 == 0 { 4.2 } else { 1.4 + 1.8 * chance::of(71, j, 4) };
	strands.append(shapes::sliver(pts, w));
}
let land = new_canvas();
land.add(engraving::mass(hair, new_path().append(lake).append(strands).append(outside), LAKE_INK, 1.2));

// The banks: short strokes down from the shore, as a chart shows them.
let banks = new_path();
let m = shore.len();
for j in 0..m {
	if j % 2 != 0 { continue; }
	let q = shore[j];
	let s = shapes::side(shore, j);
	if (q - D).dot(s) < 0.0 { s = -s; }
	banks.append(new_line(q + s * 3.0, q + s * (9.0 + 12.0 * chance::of(72, j, 1))));
}

// The village by the jetty, on her chin, and the road out of it.
let jetty_way = (D - p.call(0.372, 0.345)).normalized();
let jetty_foot = p.call(0.372, 0.345) - jetty_way * 6.0;
let jetty = shapes::closed([jetty_foot + vec2(-jetty_way.y, jetty_way.x) * 5.0, jetty_foot + jetty_way * 70.0 + vec2(-jetty_way.y, jetty_way.x) * 5.0,
	jetty_foot + jetty_way * 70.0 - vec2(-jetty_way.y, jetty_way.x) * 5.0, jetty_foot - vec2(-jetty_way.y, jetty_way.x) * 5.0]);
let street = shapes::curve([jetty_foot, jetty_foot + vec2(-70, 60), vec2(200, 1000), vec2(80, 1040)], 8);
let houses = new_path().append((0..16).map(|j| {
	let k = 3 + (j * (street.len() - 6)) / 16;
	let a = street[k];
	let along = (street[k + 1] - street[k - 1]).normalized();
	let off = vec2(-along.y, along.x) * (if j % 2 == 0 { 14.0 } else { -14.0 }) * (1.0 + 0.4 * chance::of(73, j, 1));
	let hw = 6.0 + 4.0 * chance::of(73, j, 2);
	let hh = 4.0 + 2.0 * chance::of(73, j, 3);
	let c = a + off;
	shapes::closed([c + along * hw + vec2(-along.y, along.x) * hh, c - along * hw + vec2(-along.y, along.x) * hh, c - along * hw - vec2(-along.y, along.x) * hh, c + along * hw - vec2(-along.y, along.x) * hh])
}));
let village = new_canvas();
village.add(new_polyline(street).erase_inside(outside, OUT), inks::detail(LAKE_INK, 1.0));
village.add(new_polyline(shapes::offset(street, 4.0)).erase_inside(outside, OUT), inks::fine(LAKE_INK, 0.7));
village.add(engraving::dark(houses, LAKE_INK, 1.4));
village.add(engraving::mass(jetty, new_path(), LAKE_INK, 1.0));
let names = new_canvas();
names.add(leaves::centred("the jetty", jetty_foot + vec2(-62, -34), leaves::note_hand(20.0, LAKE_INK)));
names.add(leaves::centred("the village", vec2(210, 1036), leaves::note_hand(20.0, LAKE_INK)));
names.add(leaves::centred("the wood", vec2(850, 940), leaves::note_hand(21.0, LAKE_INK)));
names.add(leaves::centred("the reeds", p.call(0.02, 0.5) + vec2(0, 0), leaves::note_hand(20.0, LAKE_INK)));

// The compass: its north a moon.
let rose_at = vec2(190, 440);
let rose = new_canvas();
rose.add(new_circle(rose_at, 62), inks::detail(LAKE_INK, 1.0));
rose.add(new_circle(rose_at, 68), inks::contour(LAKE_INK, 1.6));
let dark_halves = new_path();
let light_halves = new_path();
for j in 0..8 {
	let a = -PI() / 2.0 + j * PI() / 4.0;
	let len = if j % 2 == 0 { 66.0 } else { 40.0 };
	let tip = rose_at + shapes::polar(a) * len;
	let l = rose_at + shapes::polar(a - PI() / 4.0) * 11.0;
	let r = rose_at + shapes::polar(a + PI() / 4.0) * 11.0;
	dark_halves.append(shapes::closed([rose_at, l, tip]));
	light_halves.append(shapes::closed([rose_at, tip, r]));
}
rose.add(engraving::dark(dark_halves, LAKE_INK, 1.2));
rose.add(light_halves, inks::detail(LAKE_INK, 1.0));
rose.add(engraving::dark(art::moon(rose_at + vec2(0, -84), 12, 0.25).lit, LAKE_INK, 1.2));

// The cartouche.
let card_at = vec2(236, 222);
let card = new_canvas();
card.add(new_rectangle(card_at, 270, 118), inks::contour(LAKE_INK, 1.8));
card.add(new_rectangle(card_at, 258, 106), inks::detail(LAKE_INK, 0.9));
card.add(leaves::centred("SOUNDINGS", card_at + vec2(0, -20), leaves::title_hand(34.0, LAKE_INK)));
card.add(leaves::centred("of the Mere, by night,", card_at + vec2(0, 18), leaves::note_hand(21.0, LAKE_INK)));
card.add(leaves::centred("a figure a fathom", card_at + vec2(0, 42), leaves::note_hand(21.0, LAKE_INK)));

// What she said of it, on the shore before her face.
let aside = leaves::note("I drew it as the soundings gave it. I did not mean to give it her face.", vec2(96, 560), 176, #{ ink: LAKE_INK, size: 22.0, turn: -0.015 });

// Trees on the land, where nothing else is.
let busy = new_path().append(new_rectangle(card_at, 300, 150)).append(new_circle(rose_at, 110)).append(aside.hole).append(hair)
	.append(new_rectangle(vec2(250, 990), 420, 150));
let trees = new_path();
let shade = new_path();
let copses = [];
for (c, k) in [vec2(165, 812), vec2(250, 868), vec2(130, 318), vec2(440, 176), vec2(860, 985), vec2(905, 1040), vec2(118, 900)] {
	for j in 0..9 { copses.push(c + shapes::polar(2.0 * PI() * chance::of(75, k * 20 + j, 1)) * 36.0 * chance::of(75, k * 20 + j, 2).sqrt()); }
}
for q in copses {
	if is_within(shore, q) || is_within(hair_pts, q) { continue; }
	let clear_of = true;
	for s in shore { if (s - q).length() < 26.0 { clear_of = false; break; } }
	if !clear_of { continue; }
	let ab = aside.hole.bounds();
	if ((q.x - card_at.x).abs() < 150.0 && (q.y - card_at.y).abs() < 75.0) || (q - rose_at).length() < 110.0 { continue; }
	if q.x > ab.min.x - 10.0 && q.x < ab.max.x + 10.0 && q.y > ab.min.y - 10.0 && q.y < ab.max.y + 10.0 { continue; }
	if q.y > 900.0 && q.x < 470.0 { continue; }
	let r = 6.5 + 2.5 * chance::of(74, (q.x * 7.0 + q.y).floor().to_int(), 1);
	let crown = new_circle(q, r);
	trees.append(crown);
	shade.append(engraving::shade(crown, 1.4, #{ angle: [0.8], lit: vec2(-r * 0.6, -r * 0.6) }));
	trees.append(new_line(q + vec2(0, r), q + vec2(0, r + 6.0)));
}
// The reeds they were found in, under her chin and down her throat.
let reeds = new_path();
for j in 0..m {
	let q = shore[j];
	if q.y < 880.0 || q.y > NY1 - 10.0 || j % 3 != 0 { continue; }
	if chance::of(76, j, 1) < 0.25 { continue; }
	let s = shapes::side(shore, j);
	if (q - D).dot(s) < 0.0 { s = -s; }
	let b = q - s * (12.0 + 10.0 * chance::of(76, j, 2));
	for t in [-5.0, -2.0, 1.5, 4.5] {
		reeds.append(new_polyline([b + vec2(t * 0.4, 0), b + vec2(t, -9.0 - 7.0 * chance::of(76, j * 4 + (t + 5.0).floor().to_int(), 3))]));
	}
	reeds.append(new_line(b + vec2(-6, 0.5), b + vec2(6, 0.5)));
}
land.add(reeds.erase_inside(outside, OUT), inks::detail(LAKE_INK, 0.9));
land.add(banks.erase_inside(hair, OUT).erase_inside(outside, OUT), inks::fine(LAKE_INK, 0.8));
land.add(trees, inks::detail(LAKE_INK, 0.9));
land.add(shade, inks::fine(LAKE_INK, 0.6));
land.add(lake.copy().erase_inside(outside, OUT), inks::contour(LAKE_INK, 2.0));

// The chart's edge: ruled twice, the band between them barred.
let edge = new_canvas();
edge.add(frame_box, inks::contour(LAKE_INK, 2.4));
edge.add(new_rectangle(vec2((X0 + X1) / 2.0, (TOP + FOOT) / 2.0), X1 - X0 - 18, FOOT - TOP - 18), inks::detail(LAKE_INK, 1.1));
let bars = new_path();
let x = X0;
let n = 0;
while x < X1 - 1.0 {
	let x2 = min(x + 40.0, X1);
	if n % 2 == 0 {
		bars.append(shapes::closed([vec2(x, TOP), vec2(x2, TOP), vec2(x2, TOP + 9), vec2(x, TOP + 9)]));
		bars.append(shapes::closed([vec2(x, FOOT - 9), vec2(x2, FOOT - 9), vec2(x2, FOOT), vec2(x, FOOT)]));
	}
	x = x2;
	n += 1;
}
let y = TOP;
n = 0;
while y < FOOT - 1.0 {
	let y2 = min(y + 40.0, FOOT);
	if n % 2 == 1 {
		bars.append(shapes::closed([vec2(X0, y), vec2(X0 + 9, y), vec2(X0 + 9, y2), vec2(X0, y2)]));
		bars.append(shapes::closed([vec2(X1 - 9, y), vec2(X1, y), vec2(X1, y2), vec2(X1 - 9, y2)]));
	}
	y = y2;
	n += 1;
}
edge.add(engraving::dark(bars, LAKE_INK, 1.4));

let chart = new_canvas();
chart.add(water).add(land).add(village).add(church).add(things).add(marks).add(names).add(rose).add(card).add(aside.canvas);
leaf.figures.add(chart).add(edge);
leaves::clear(leaf, new_rectangle(vec2((X0 + X1) / 2.0, (TOP + FOOT) / 2.0), X1 - X0 + 30, FOOT - TOP + 30), 0);

// ---- under it: how they're read, and her mother's board ----

mw::jot(leaf, "The night after each of them went under, I rowed out to where her thing had gone down and sounded from it to the deep. Read them so: each line from the thing to the deep, and the lines in the order the water took them.", vec2(80, 1100), 1040, #{ size: 25.0, turn: 0.002 });

let CELL = 42.0;
let BX = 128.0;
let BY = 1278.0;
let board = new_canvas();
let rules = new_path().append((0..=10).map(|j| new_line(vec2(BX + j * CELL, BY), vec2(BX + j * CELL, BY + 3.0 * CELL))));
for j in 0..=3 { rules.append(new_line(vec2(BX, BY + j * CELL), vec2(BX + 10.0 * CELL, BY + j * CELL))); }
board.add(rules, inks::detail(LAKE_INK, 1.1));
for j in 0..10 { board.add(leaves::centred(j.to_string(), vec2(BX + (j + 0.5) * CELL, BY - 18.0), leaves::figures_hand(21.0, LAKE_INK))); }
board.add(leaves::centred("2", vec2(BX - 18.0, BY + 1.5 * CELL), leaves::figures_hand(21.0, LAKE_INK)));
board.add(leaves::centred("6", vec2(BX - 18.0, BY + 2.5 * CELL), leaves::figures_hand(21.0, LAKE_INK)));
for j in [2, 6] {
	let cell = new_rectangle(vec2(BX + (j + 0.5) * CELL, BY + 0.5 * CELL), CELL - 8.0, CELL - 8.0);
	board.add(cell.hatch(4.0, #{ angle: [0.8] }), inks::fine(LAKE_INK, 0.8));
}
leaves::place(leaf, board, 12);
mw::jot(leaf, "My mother's board for the soundings, ruled as she ruled it: eight to its first row, the third and seventh left bare to head the rows under. Fill it with the name that keys it, then the silence, then the letters left, in their order.", vec2(590, 1236), 530, #{ size: 25.0, turn: -0.004 });

mw::folio(leaf, 7);
journal_entry.add(mw::bind(leaf));

// ==== crystals ====

// The crystals. What was in the choir's mouths when they were found, kept
// in her mother's specimen tray on black velvet, a piece to a box, read
// as they lie: each piece three points of glass growing from its stone,
// and in each point a moon (steiner_triples: a letter is three of the
// thirteen moons, the k-th moon of the title page's ring point k; three of
// one moon is the silence between words). The twenty-fourth box is empty,
// and labelled for her own.

seed(8101);

const CRYSTALS_INK = mw::ink();
const CRYSTALS_TEAL = mw::teal();
const CRYSTALS_BLOOD = mw::blood();

let puzzle = chain("moonwater");
let secrets = puzzle.run();
let points = secrets.get("crystals.points").value();
let pieces = points.len() / 3;

// A point of glass `len` long from `at` along `way`, `half` its half
// width: a six-sided prism seen from the side, its tip cut off-centre.
// Gives #{ shape, faces, axis }: the outline, the lines of its faces, and
// the way along it.
fn crystal_spire(at, way, len, half) {
	let across = vec2(-way.y, way.x);
	let shape = shapes::closed([at - across * half, at + way * len * 0.74 - across * half, at + way * len + across * half * 0.18,
		at + way * len * 0.7 + across * half, at + across * half]);
	let faces = new_path()
		.append(new_polyline([at - across * half * 0.42, at + way * len * 0.735 - across * half * 0.42, at + way * len + across * half * 0.18]))
		.append(new_polyline([at + across * half * 0.36, at + way * len * 0.71 + across * half * 0.36, at + way * len + across * half * 0.18]));
	#{ shape: shape, faces: faces, across: across }
}

let leaf = mw::leaf("crystals", 81, #{ stains: 2 });
mw::heading(leaf, "THE GLASS", vec2(600, 88), 64.0);
mw::jot(leaf, "What was in their mouths when they were found. I keep it in my mother's tray, on her velvet, as she kept her pins: a piece to a box. Each piece has three points, and a moon in each, and it sings if you breathe on it.", vec2(100, 122), 1000, #{ size: 25.0, turn: 0.002 });

// ---- the tray ----

let TX0 = 100.0;
let TX1 = 1100.0;
let TY0 = 236.0;
let TY1 = 1270.0;
let RIM = 30.0;
let SLAT = 8.0;
let COLS = 6;
let ROWS = 4;
let IX0 = TX0 + RIM;
let IY0 = TY0 + RIM;
let BW = (TX1 - TX0 - 2.0 * RIM - (COLS - 1) * SLAT) / COLS;
let BH = (TY1 - TY0 - 2.0 * RIM - (ROWS - 1) * SLAT) / ROWS;

let moons = symbol_set("drowned_moons", #{ phases: 13, ink: CRYSTALS_TEAL });
let velvet = new_canvas();
let glass = new_canvas();
let stones = new_canvas();
let tags = new_canvas();
for b in 0..(COLS * ROWS) {
	let col = b % COLS;
	let row = b / COLS;
	let c = vec2(IX0 + col * (BW + SLAT) + BW / 2.0, IY0 + row * (BH + SLAT) + BH / 2.0);
	let box_shape = new_rectangle(c, BW, BH);
	let bare = new_path();
	// Its tag, at the foot of the box: its number, or hers.
	let tag_at = c + vec2(0, BH / 2.0 - 22.0);
	let tag = shapes::closed([tag_at + vec2(-24, -11), tag_at + vec2(24, -11), tag_at + vec2(24, 11), tag_at + vec2(-24, 11)]);
	bare.append(tag);
	tags.add(tag, inks::detail(CRYSTALS_INK, 1.0));
	tags.add(new_circle(tag_at + vec2(-17, 0), 2.2), inks::fine(CRYSTALS_INK, 0.7));
	if b < pieces {
		tags.add(leaves::centred((b + 1).to_string(), tag_at + vec2(4, 0), leaves::figures_hand(17.0, CRYSTALS_INK)));
		// The stone it grew on.
		let base = c + vec2(0, BH / 2.0 - 64.0);
		let lump = (0..24).map(|j| {
			let a = 2.0 * PI() * j / 24.0;
			let r = 1.0 + 0.16 * chance::either_way(81, b * 40 + j, 1);
			base + vec2(a.cos() * 56.0 * r, a.sin() * 17.0 * r + (if a.sin() < 0.0 { -4.0 } else { 0.0 }))
		});
		let stone = shapes::closed(lump);
		bare.append(stone);
		stones.add(stone, inks::detail(CRYSTALS_INK, 1.0));
		stones.add(engraving::shade(stone, 2.0, #{ angle: [0.5], roughness: 0.6, lit: vec2(-14, -8) }), inks::fine(CRYSTALS_INK, 0.7));
		// Its three points, the middle in front, each with its moon.
		// Each grown its own way: the whole piece leaning a little, its
		// points longer or shorter.
		let tilt = 0.09 * chance::either_way(82, b, 6);
		let lean = 0.1 + 0.05 * chance::either_way(82, b, 1);
		let ways = [shapes::polar(-PI() / 2.0 - lean - 0.04 + tilt), shapes::polar(-PI() / 2.0 + 0.03 * chance::either_way(82, b, 2) + tilt), shapes::polar(-PI() / 2.0 + lean + tilt)];
		let feet = [base + vec2(-40, -4).rotated(tilt), base + vec2(2, 0), base + vec2(42, -4).rotated(tilt)];
		let lens = [108.0 + 22.0 * chance::either_way(82, b, 3), 148.0 + 18.0 * chance::either_way(82, b, 4), 104.0 + 22.0 * chance::either_way(82, b, 5)];
		let spires = (0..3).map(|j| crystal_spire(feet[j], ways[j], lens[j], 20.0));
		let front = spires[1].shape;
		for j in [0, 2, 1] {
			let s = spires[j];
			bare.append(s.shape);
			let at = feet[j] + ways[j] * lens[j] * (if j == 1 { 0.52 } else { 0.56 });
			let moon_hole = new_circle(at, 17);
			let lines = s.faces.copy().erase_inside(moon_hole);
			let dim = engraving::shade(s.shape, 2.2, #{ angle: [ways[j].angle()], roughness: 0.4, lit: -s.across * 27.0 }).erase_inside(moon_hole);
			if j != 1 {
				lines.erase_inside(front, #{ fill_rule: "nonzero" });
				dim.erase_inside(front, #{ fill_rule: "nonzero" });
			}
			glass.add(dim, inks::fine(CRYSTALS_INK, 0.6));
			glass.add(lines, inks::fine(CRYSTALS_INK, 0.8));
			glass.add(if j != 1 { s.shape.copy().erase_inside(front, #{ fill_rule: "nonzero" }) } else { s.shape }, inks::contour(CRYSTALS_INK, 1.2));
			glass.add(write_at(moons.text([points[b * 3 + j]]), at, #{ type: #{ glyph_scale: 31.0 } }));
		}
	} else {
		tags.add(leaves::centred("mine", tag_at + vec2(5, -1), leaves::note_hand(17.0, CRYSTALS_BLOOD)));
	}
	velvet.add(engraving::mass(box_shape, bare, CRYSTALS_INK, 1.1));
}

// The tray's wood: its rim, grained, mitred at the corners, and the
// slats between the boxes; on its front, a brass plate for its name.
let wood = new_canvas();
let outer = new_rectangle(vec2((TX0 + TX1) / 2.0, (TY0 + TY1) / 2.0), TX1 - TX0, TY1 - TY0);
let inner = new_rectangle(vec2((TX0 + TX1) / 2.0, (TY0 + TY1) / 2.0), TX1 - TX0 - 2.0 * RIM, TY1 - TY0 - 2.0 * RIM);
wood.add(outer, inks::contour(CRYSTALS_INK, 2.4));
wood.add(inner, inks::contour(CRYSTALS_INK, 1.6));
for q in [[vec2(TX0, TY0), vec2(IX0, IY0)], [vec2(TX1, TY0), vec2(TX1 - RIM, IY0)], [vec2(TX0, TY1), vec2(IX0, TY1 - RIM)], [vec2(TX1, TY1), vec2(TX1 - RIM, TY1 - RIM)]] {
	wood.add(new_line(q[0], q[1]), inks::detail(CRYSTALS_INK, 1.0));
}
let grain = new_path();
for k in 0..7 {
	let o = 4.0 + k * 3.6;
	let wob = |t, j| 1.4 * (t * 0.021 + j * 1.7 + k).sin();
	grain.append(new_polyline((0..=60).map(|j| { let x = TX0 + 4.0 + (TX1 - TX0 - 8.0) * j / 60.0; vec2(x, TY0 + o + wob.call(x, 1)) })));
	grain.append(new_polyline((0..=60).map(|j| { let x = TX0 + 4.0 + (TX1 - TX0 - 8.0) * j / 60.0; vec2(x, TY1 - o + wob.call(x, 2)) })));
	grain.append(new_polyline((0..=60).map(|j| { let y = TY0 + 4.0 + (TY1 - TY0 - 8.0) * j / 60.0; vec2(TX0 + o + wob.call(y, 3), y) })));
	grain.append(new_polyline((0..=60).map(|j| { let y = TY0 + 4.0 + (TY1 - TY0 - 8.0) * j / 60.0; vec2(TX1 - o + wob.call(y, 4), y) })));
}
let plate_at = vec2(600, TY1 - RIM / 2.0);
let plate = new_rectangle(plate_at, 230, 26);
wood.add(grain.erase_inside(plate), inks::fine(CRYSTALS_INK, 0.7));
let slats = new_path();
for col in 1..COLS {
	let x = IX0 + col * (BW + SLAT) - SLAT;
	slats.append(new_line(vec2(x, IY0), vec2(x, TY1 - RIM))).append(new_line(vec2(x + SLAT, IY0), vec2(x + SLAT, TY1 - RIM)));
}
for row in 1..ROWS {
	let y = IY0 + row * (BH + SLAT) - SLAT;
	slats.append(new_line(vec2(IX0, y), vec2(TX1 - RIM, y))).append(new_line(vec2(IX0, y + SLAT), vec2(TX1 - RIM, y + SLAT)));
}
wood.add(slats, inks::detail(CRYSTALS_INK, 0.9));
wood.add(plate, inks::contour(CRYSTALS_INK, 1.3));
wood.add(new_circle(plate_at + vec2(-104, 0), 2.5), inks::detail(CRYSTALS_INK, 0.9));
wood.add(new_circle(plate_at + vec2(104, 0), 2.5), inks::detail(CRYSTALS_INK, 0.9));
wood.add(leaves::centred("the Mere's glass", plate_at + vec2(0, -1), leaves::note_hand(19.0, CRYSTALS_INK)));

leaf.figures.add(velvet).add(stones).add(glass).add(tags).add(wood);
leaves::clear(leaf, new_rectangle(vec2((TX0 + TX1) / 2.0, (TY0 + TY1) / 2.0), TX1 - TX0 + 20, TY1 - TY0 + 20), 0);

mw::jot(leaf, "Count each piece by the year's thirteen moons, in the order of the ring: A is the first, second and fifth; B the second, third and sixth; and so on, a moon on for each letter, round past the thirteenth to the first again. N is the first, third and eighth, and on from there alike. Three of one moon is the silence between words. Read them as they lie, the boxes in their order.", vec2(80, 1296), 1040, #{ size: 25.0, turn: -0.002 });

mw::folio(leaf, 8);
journal_entry.add(mw::bind(leaf));

// ==== last_night ====

// The last night. The book closes as it opened, on an arched window on
// the Mere under the haunted moon: the veiled one stands in the moon's
// road with her arms held out, and floating to her down it, face up among
// the reeds and the flowers, her white hair spread on the black water, the
// last of the choir, one arm raised to her. At the window's edge the jetty,
// the writer's lantern left on it. Below the window, the jetty's boards
// as she found them in the morning, with what was written on them in
// blood (book_cipher: a word of the hymn, by the lake's secret, and a
// letter of it, a pair to a letter).

seed(9101);

const LAST_NIGHT_INK = mw::ink();
const LAST_NIGHT_TEAL = mw::teal();
const LAST_NIGHT_BLOOD = mw::blood();
const LAST_NIGHT_INDIGO = mw::indigo();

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
frame.add(window, inks::contour(LAST_NIGHT_INK, 2.6));
frame.add(shapes::shape([vec2(L - 14, SILL + 14)] + shapes::arch_points(vec2(L - 14, SPRING), vec2(R + 14, SPRING), 0.5, 40) + [vec2(R + 14, SILL + 14)]), inks::detail(LAST_NIGHT_INK, 1.2));
frame.add(new_line(vec2(L - 30, SILL + 14), vec2(R + 30, SILL + 14)), inks::contour(LAST_NIGHT_INK, 2.0));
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
let arm = new_tube([lie.call(0.235, 0.03), lie.call(0.265, 0.075), lie.call(0.292, 0.112), lie.call(0.3, 0.122)], [0.026 * LF, 0.022 * LF, 0.017 * LF, 0.015 * LF]);
let hand = new_path();
let palm = lie.call(0.306, 0.132);
hand.append(shapes::closed(shapes::ellipse_points(palm, 0.017 * LF, 0.011 * LF, 20).map(|q| palm + (q - palm).rotated(-1.3))));
for k in 0..4 {
	let a = -1.95 + k * 0.34;
	let base = palm + shapes::polar(a) * 0.012 * LF;
	let long = (0.034 + 0.008 * (k == 1 || k == 2).to_int()) * LF;
	hand.append(new_tube([base, base + shapes::polar(a + 0.12) * long * 0.5, base + shapes::polar(a + 0.24) * long], [0.006 * LF, 0.005 * LF, 0.0026 * LF]));
}
hand.append(new_tube([palm + shapes::polar(-0.4) * 0.008 * LF, palm + shapes::polar(-0.7) * 0.03 * LF], [0.0065 * LF, 0.003 * LF]));
let her_shape = new_path().append(her_above).append(arm).append(hand);
// Her reflection, broken by the ripple: her line mirrored under the water.
let mirrored = shapes::closed(above_water.map(|q| HEAD + vec2(q[0], q[1] * 0.8) * LF));
let her_echo = mirrored.hatch(2.6, #{ angle: [0.0], roughness: 0.6 });
let breaks = new_path().append((0..14).map(|k| {
	let y = GLASS.y + 4.0 + k * 3.0;
	let x = HEAD.x + LF * chance::of(97, k, 1);
	new_rectangle(vec2(x, y), 30.0 + 60.0 * chance::of(97, k, 2), 1.6)
}));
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
	let pts = (0..=16).map(|k| { let t = k / 16.0; from + way * len * t + athwart * (14.0 * (t * 6.0 + j * 1.3).sin() * t) });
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
let pads = new_path().append([vec2(250, 920), vec2(330, 946), vec2(870, 940), vec2(980, 904), vec2(200, 870), vec2(940, 850)].map(|q, k| {
	let rx = 28.0 + 8.0 * chance::of(98, k, 1);
	let notch = 0.4 + 0.5 * chance::of(98, k, 2);
	let pts = [q];
	for j in 0..=24 {
		let a = notch + (2.0 * PI() - 0.5) * j / 24.0;
		pts.push(q + vec2(a.cos() * rx, a.sin() * rx * 0.34));
	}
	shapes::closed(pts)
}));
let ripples = new_path().append((0..3).map(|k| {
	let rx = GRX + 34.0 + k * 34.0;
	let ry = GRY + 12.0 + k * 10.0;
	shapes::sliver(shapes::ellipse_points(GLASS, rx, ry, 90).filter(|p| p.y > GLASS.y - ry * 0.3), 3.6 - k * 0.8)
}));

// ---- the reeds either side, and the jetty with her lantern ----

let reeds = new_path();
let heads = new_path();
for (x, k) in [156.0, 172.0, 190.0, 210.0, 230.0, 980.0, 996.0, 1014.0, 1032.0, 1048.0] {
	let top = 400.0 + 150.0 * chance::of(99, k, 1);
	let lean = 30.0 * chance::either_way(99, k, 2);
	let pts = [vec2(x, SILL + 10), vec2(x + lean * 0.3, (SILL + top) / 2.0), vec2(x + lean, top)];
	reeds.append(shapes::sliver(shapes::curve(pts, 6), 4.0 + 2.0 * chance::of(99, k, 3)));
	if k % 2 == 0 {
		heads.append(new_tube([vec2(x + lean, top + 34), vec2(x + lean * 1.01, top + 14), vec2(x + lean * 1.02, top - 6)], [7.0, 9.0, 7.0]));
	} else {
		// A blade, bent over.
		let b = vec2(x + lean * 0.6, (SILL + top) / 2.0 - 40.0);
		reeds.append(shapes::sliver(shapes::curve([b, b + vec2(26.0 * chance::either_way(99, k, 4), -90), b + vec2(60.0 * chance::either_way(99, k, 4), -120)], 6), 4.0));
	}
}
let DECK = 712.0;
let deck = shapes::closed([vec2(L - 10, DECK - 18), vec2(352, DECK - 6), vec2(354, DECK + 4), vec2(L - 10, DECK - 4)]);
let posts = new_path().append([176.0, 248.0, 318.0].map(|x| shapes::closed([vec2(x - 5, DECK), vec2(x + 5, DECK), vec2(x + 5, DECK + 60), vec2(x - 5, DECK + 60)])));
let LANTERN = vec2(334, DECK - 28);
let glow = new_circle(LANTERN, 30);

// ---- drawn: the sky, the shore, the water, and them ----

let sky_region = shapes::closed([vec2(L, WATER)] + arch.filter(|q| q.y < WATER) + [vec2(R, WATER)]);
let sky = mw::night_sky(sky_region, new_path().append(moon.glow).append(her.shape).append(shore).append(reeds).append(heads), 3.6, 91, #{ centre: C, near: 240.0, far: 400.0, stars: 40 });
let land = new_canvas();
land.add(engraving::mass(shore.copy().erase_inside(her.veil, OUT), new_path(), LAST_NIGHT_INK, 1.2));

let water_region = shapes::closed([vec2(L, WATER), vec2(R, WATER), vec2(R, SILL), vec2(L, SILL)]);
let road = mw::road(600.0, WATER + 10.0, GLASS.y - GRY + 10.0, 130.0, 34.0, 91);
let bare = new_path().append(road).append(reflection).append(white_hair).append(pads).append(ripples).append(deck).append(glow);
let wet = new_canvas();
wet.add(engraving::black_water(water_region, bare, LAST_NIGHT_INK, #{ gap: 2.8, weight: 2.0, seed: 91 }));

// Her in the road: black, the moon behind her; her veil sheer.
let standing = mw::veiled(her, LAST_NIGHT_INK, 3.2, #{});

// The moon in the water: its light broken by the ripple in level
// lines, its seas faint; on it, her, black, and her reflection, her hair
// and the flowers.
let girl = new_canvas();
let ripple_lines = new_path().append((0..9).map(|k| {
	let y = GLASS.y - GRY + 10.0 + k * (2.0 * GRY - 20.0) / 8.0;
	let x0 = GLASS.x - GRX * 0.95 + 80.0 * chance::of(95, k, 1);
	let x1 = GLASS.x + GRX * 0.95 - 80.0 * chance::of(95, k, 2);
	new_polyline((0..=30).map(|j| { let x = x0 + (x1 - x0) * j / 30.0; vec2(x, y + 1.4 * (x * 0.05 + k).sin()) }))
}));
// The ripple and her reflection, in the moon's, lie behind her.
girl.add(new_canvas().keep_bare(her_shape, OUT)
	.add(ripple_lines.erase_outside(reflection, OUT), inks::fine(LAST_NIGHT_INK, 0.6))
	.add(her_echo.erase_outside(reflection, OUT), inks::detail(LAST_NIGHT_INK, 1.0)));
girl.add(reflection, inks::detail(LAST_NIGHT_INK, 1.0));
girl.add(engraving::mass(her_shape, new_path(), LAST_NIGHT_INK, 1.1));
girl.add(hair.erase_outside(reflection, OUT), mw::strand_pen(LAST_NIGHT_INK, 2.2));
girl.add(engraving::dark(flowers, LAST_NIGHT_INK, 1.0));
girl.add(pads, inks::detail(LAST_NIGHT_INK, 1.0));
girl.add(pads.hatch(3.0, #{ angle: [0.2] }).erase_inside(pads.translated(vec2(-6, -3)), OUT), inks::fine(LAST_NIGHT_INK, 0.6));

// The reeds, black, either side; the jetty, its lantern still lit.
let edge = new_canvas();
edge.add(engraving::mass(new_path().append(reeds).append(heads), new_path(), LAST_NIGHT_INK, 1.2));
edge.add(deck, inks::contour(LAST_NIGHT_INK, 1.4));
let planks = new_path().append((1..8).map(|k| { let x = L + (352.0 - L) * k / 8.0; new_line(vec2(x, DECK - 17.0 + 11.0 * (x - L) / (352.0 - L)), vec2(x, DECK - 4.0 + 8.0 * (x - L) / (352.0 - L))) }));
edge.add(planks, inks::fine(LAST_NIGHT_INK, 0.8));
edge.add(engraving::mass(posts, new_path(), LAST_NIGHT_INK, 1.1));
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
let finger = leaves::figures_hand(30.0, LAST_NIGHT_BLOOD);
finger.style = new_style(new_brush_style(LAST_NIGHT_BLOOD, "Rough Ink", #{ brush_size: 2.4, min_pressure: 0.5, max_pressure: 0.95, pressure_profile: "taper", pressure_wander: 0.3, color_jitter: 0.08, ink_load: 0.5, redip_every: 14 }),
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
		grain.append(new_polyline((0..=50).map(|j| { let x = BX0 + 4.0 + (BX1 - BX0 - 8.0) * j / 50.0; vec2(x, gy + lean * (1.0 - 2.0 * (x - BX0) / (BX1 - BX0)) + 1.6 * (x * 0.013 + g * 2.0 + k).sin()) })));
	}
	let knot = vec2(BX0 + 120.0 + 760.0 * chance::of(96, k, 2), y0 + BOARD * (0.35 + 0.3 * chance::of(96, k, 3)));
	grain.append(new_ellipse(knot, 14, 5)).append(new_ellipse(knot, 8, 2.5));
	for x in [BX0 + 16.0, BX1 - 16.0] { nails.append(new_circle(vec2(x, y0 + 18), 3.2)).append(new_circle(vec2(x, y0 + BOARD - 18), 3.2)); }
}
boards.add(grain, inks::fine(LAST_NIGHT_INK, 0.55));
boards.add(slats, inks::contour(LAST_NIGHT_INK, 1.6));
boards.add(engraving::dark(nails, LAST_NIGHT_INK, 1.0));
// The gaps between the boards, black.
for k in 0..(rows - 1) {
	let y = BY + (k + 1) * (BOARD + GAP) - GAP;
	boards.add(engraving::dark(shapes::closed([vec2(BX0 + 4, y + 2), vec2(BX1 - 4, y + 2), vec2(BX1 - 4, y + GAP - 2), vec2(BX0 + 4, y + GAP - 2)]), LAST_NIGHT_INK, 1.4));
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
