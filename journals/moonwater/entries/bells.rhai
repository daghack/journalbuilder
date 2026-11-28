// The bells. The Mere cut through at the dark of the moon: her boat on
// the black water above, and on the bed below, the drowned church's six
// bells still hung in their frame, their ropes floating up to the
// surface, each knotted as its bell rang (morse_code: a short knot a
// short stroke, a long one a long, read upward, a rope a word, the first
// bell's first). Beside them the great bell, fallen from the frame, and
// cast on its waist a square of six by six letters, which her veil (the
// veil page) is laid on (turning_grille).

import "lib/inks" as inks;
import "lib/chance" as chance;
import "lib/shapes" as shapes;
import "lib/leaves" as leaves;
import "lib/engraving" as engraving;
import "lib/moonwater" as mw;

const INK = mw::ink();
const TEAL = mw::teal();
seed(6101);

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
let xs = shapes::times(6, |k| 130.0 + k * 78.0);
let hung = xs.map(|x| mw::bell(vec2(x, BEAM + 40), BW, BH));
let frame = new_path();
frame.append(shapes::closed([vec2(92, BEAM - 12), vec2(560, BEAM - 14), vec2(560, BEAM + 12), vec2(92, BEAM + 12)]));
for x in [96.0, 548.0] {
	frame.append(shapes::closed([vec2(x - 10, BEAM), vec2(x + 10, BEAM), vec2(x + 12, BED + 4), vec2(x - 12, BED + 4)]));
}
// Braces, and the stocks the bells hang from.
frame.append(shapes::closed(shapes::tube([vec2(104, BEAM + 140), vec2(170, BEAM + 14)], [12.0, 12.0])));
frame.append(shapes::closed(shapes::tube([vec2(540, BEAM + 140), vec2(474, BEAM + 14)], [12.0, 12.0])));
let stocks = shapes::join(xs.map(|x| shapes::closed([vec2(x - 6, BEAM + 10), vec2(x + 6, BEAM + 10), vec2(x + 6, BEAM + 40), vec2(x - 6, BEAM + 40)])));
frame.append(stocks);
let bells_shape = shapes::join(hung.map(|b| b.shape));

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
	let pts = shapes::steps(40, |j| { let y = foot - (foot - SURFACE - 4.0) * j / 40.0; vec2(sway.call(y), y) });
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
let said = leaves::note("The great bell fell from the frame the year the water came. This is cast on its waist, as the founder left it, the cross at its head.", vec2(640, 470), 430, #{ ink: INK, size: 25, turn: -0.01 });
let bare = new_path().append(frame).append(bells_shape).append(ropes).append(knots).append(wall_of_bell);
// A few weeds standing up off the bed, and silt drifting.
let weed = shapes::join(shapes::times(14, |k| {
	let x = X0 + 30 + (X1 - X0 - 60) * chance::of(62, k, 1);
	let h = 60.0 + 140.0 * chance::of(62, k, 2);
	shapes::sliver(shapes::curve([vec2(x, BED), vec2(x + 10 * chance::either_way(62, k, 3), BED - h * 0.5), vec2(x + 24 * chance::either_way(62, k, 4), BED - h)], 4), 4.0)
}));
bare.append(weed);
// The sound coming up: bubbles off the bells as they ring, rising.
let bubbles = new_path();
for k in 0..70 {
	let x = 120.0 + 420.0 * chance::of(63, k, 1);
	let y = SURFACE + 40.0 + (BEAM - SURFACE - 60.0) * chance::of(63, k, 2) ** 0.7;
	bubbles.append(new_circle(vec2(x, y), 1.5 + 4.0 * chance::of(63, k, 3) ** 2.0));
}
bare.append(bubbles);
mw::deep_water(below, water, bare.append(said.hole), INK, 3.0, #{ seed: 61, wave: 0.6, from: SURFACE, to: BED - 200.0 });

// The bed: silt and stones, pale, under the water's foot.
let bed = new_canvas();
let silt = new_path();
let y = BED + 6.0;
while y < BED + 56.0 {
	let pts = shapes::steps(30, |j| { let x = X0 + (X1 - X0) * j / 30.0; vec2(x, y + 2.0 * (x * 0.04 + y).sin()) });
	silt.append(new_polyline(pts));
	y += 7.0;
}
bed.add(silt, inks::fine(INK, 0.8));
bed.add(new_line(vec2(X0, BED), vec2(X1, BED)), inks::contour(INK, 2.0));

// The frame and the bells: bare timber and bronze in the dark, shaded.
let metal = new_canvas();
metal.add(frame, inks::contour(INK, 1.4));
metal.add(engraving::shade(frame, 3.0, #{ angle: [0.0], lit: vec2(-6, -4) }), inks::detail(INK, 0.7));
for (b, k) in hung {
	metal.add(b.shape, inks::contour(INK, 1.4));
	metal.add(engraving::shade(b.shape, 2.6, #{ angle: [1.4], lit: vec2(-10, -6) }), inks::detail(INK, 0.8));
	metal.add(b.mouth, inks::detail(INK, 1.0));
	metal.add(leaves::centred(roman(k + 1), b.waist, leaves::figures_hand(15.0, INK)));
}
metal.add(ropes, inks::detail(INK, 0.6));
metal.add(knots, inks::contour(INK, 1.1));
metal.add(weed, inks::fine(INK, 0.6));

// The great bell: bronze, its bands, its shadow SIDE hatched deep, its
// mouth dark; on its waist the panel, the square in it in teal.
let great = new_canvas();
great.add(GREAT.shape, inks::contour(INK, 2.4));
great.add(GREAT.canon, inks::contour(INK, 2.0));
let shade_lines = engraving::shade(GREAT.shape, 3.0, #{ angle: [1.45], roughness: 0.5, lit: vec2(-120, -40) });
great.add(shade_lines.erase_inside(panel), inks::detail(INK, 0.9));
let deep = engraving::shade(GREAT.shape, 2.2, #{ angle: [0.3], roughness: 0.5, lit: vec2(-200, -60) });
great.add(deep.erase_inside(panel), inks::detail(INK, 0.8));
for y in [0.12, 0.15, 0.76, 0.79, 0.88] {
	let yy = 770.0 + 660.0 * y;
	great.add(new_line(vec2(500, yy), vec2(1200, yy)).erase_outside(GREAT.shape), inks::detail(INK, 1.0));
}
engraving::dark(great, shapes::closed(shapes::ellipse_points(vec2(852, 770 + 660 * 0.975), 540 * 0.5, 540 * 0.06, 60)), INK, 2.0);
great.add(panel, inks::contour(INK, 2.0));
great.add(new_rectangle(PANEL, SIDE, SIDE), inks::detail(INK, 1.2));
let cells = new_path();
for j in 1..6 {
	cells.append(new_line(PANEL + vec2(-SIDE / 2.0 + j * CELL, -SIDE / 2.0), PANEL + vec2(-SIDE / 2.0 + j * CELL, SIDE / 2.0)));
	cells.append(new_line(PANEL + vec2(-SIDE / 2.0, -SIDE / 2.0 + j * CELL), PANEL + vec2(SIDE / 2.0, -SIDE / 2.0 + j * CELL)));
}
great.add(cells, inks::pencil(INK, 0.9));
for (ch, n) in square.chars() {
	let at = PANEL + vec2(-SIDE / 2.0 + (n % 6 + 0.5) * CELL, -SIDE / 2.0 + (n / 6 + 0.5) * CELL);
	great.add(leaves::centred(ch.to_string(), at, leaves::figures_hand(32.0, TEAL)));
}
// The cross at its head, over the panel.
let cross = PANEL + vec2(0, -SIDE / 2.0 - 30);
great.add(new_line(cross + vec2(0, -12), cross + vec2(0, 12)), inks::contour(TEAL, 2.0));
great.add(new_line(cross + vec2(-8, -4), cross + vec2(8, -4)), inks::contour(TEAL, 2.0));

// ---- above: the moonless night, and her boat ----

let sky_region = shapes::closed([vec2(X0, 262), vec2(X1, 262), vec2(X1, SURFACE), vec2(X0, SURFACE)]);
let dark_moon = vec2(980, 286);
let boat = shapes::closed(shapes::curve([vec2(200, SURFACE - 6), vec2(260, SURFACE + 16), vec2(400, SURFACE + 20), vec2(520, SURFACE + 8), vec2(560, SURFACE - 14), vec2(400, SURFACE - 4)], 6));
let her = shapes::closed(shapes::curve([vec2(372, SURFACE - 4), vec2(368, SURFACE - 40), vec2(378, SURFACE - 62), vec2(392, SURFACE - 66), vec2(400, SURFACE - 50), vec2(406, SURFACE - 8)], 5));
let above = new_canvas();
let sky = mw::night_sky(sky_region, new_path().append(new_circle(dark_moon, 34)).append(boat).append(her), 3.4, 61, #{ centre: dark_moon, near: 2000.0, far: 3000.0, stars: 16 });
above.add(sky);
engraving::dark(above, new_circle(dark_moon, 28), INK, 1.8);
above.add(new_circle(dark_moon, 31), inks::fine(INK, 0.8));
engraving::mass(above, new_path().append(boat).append(her), new_path(), INK, 1.2);
above.add(new_line(vec2(X0, SURFACE), vec2(X1, SURFACE)), inks::contour(INK, 1.6));

leaf.figures.add(above).add(below).add(bed).add(metal).add(great).add(said.canvas);
leaves::clear(leaf, shapes::closed([vec2(X0, 258), vec2(X1, 258), vec2(X1, BED + 60), vec2(X0, BED + 60)]), 6);
leaves::clear(leaf, said.hole, 6);

mw::folio(leaf, 6);
journal_entry.add(mw::bind(leaf));
