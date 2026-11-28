// The road. The moon laid on the Mere, low, and her standing at the far
// end of its road, her arms out; and up the road toward her, swimming, a
// ribbon of light that is what she sings: the road's secret, set letter
// on letter by a name (vigenere_cipher, its alphabet the silence and A to
// Z, keyed by the first of the choir to go under), read from its near
// end up to her.

import "lib/inks" as inks;
import "lib/chance" as chance;
import "lib/shapes" as shapes;
import "lib/leaves" as leaves;
import "lib/engraving" as engraving;
import "lib/moonwater" as mw;

const INK = mw::ink();
const TEAL = mw::teal();
seed(3101);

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
	letters.add(write_at(glyph, a, leaves::figures_hand(sizes[j], TEAL) + #{ turn: way.angle() + PI() }));
}
let ribbon = new_canvas();
ribbon.add(new_polyline(left), inks::contour(INK, 1.2));
ribbon.add(new_polyline(right), inks::contour(INK, 1.2));
// Its near end: a dot where to begin.
ribbon.add(new_circle(mid[0] + (mid[0] - mid[3]).normalized() * 18.0, 6), inks::contour(TEAL, 2.0));

// ---- the night: sky, the moon low, the water, the road ----

let sky_region = shapes::closed([vec2(X0, TOP), vec2(X1, TOP), vec2(X1, H), vec2(X0, H)]);
let sky = mw::night_sky(sky_region, new_path().append(moon.glow).append(her.shape).append(her.veil), 3.6, 31, #{ centre: C, near: 200.0, far: 360.0, stars: 50 });
let shore = mw::far_shore(H, X0, X1, 5, #{ spire: () });
let land = new_canvas();
engraving::mass(land, shore.erase_inside(her.veil, #{ fill_rule: "nonzero" }), new_path(), INK, 1.2);
let water = shapes::closed([vec2(X0, H), vec2(X1, H), vec2(X1, FOOT), vec2(X0, FOOT)]);
let road = mw::road(600.0, H + 8.0, FOOT - 10.0, 150.0, 0.0, 31);
let wet = new_canvas();
engraving::black_water(wet, water, new_path().append(road).append(band), INK, #{ gap: 2.8, weight: 2.0, seed: 31 });

let figure = new_canvas();
let sheer = her.veil.hatch(3.0, #{ angle: [0.9], roughness: 0.5 }).erase_inside(her.shape, #{ fill_rule: "nonzero" });
figure.add(sheer, inks::fine(INK, 0.8));
figure.add(her.veil.copy().erase_inside(her.shape, #{ fill_rule: "nonzero" }), inks::detail(INK, 0.9));
engraving::mass(figure, her.shape, new_path().append(her.light).append(her.eyes), INK, 1.1);

let frame = new_canvas();
frame.add(new_rectangle(vec2(600, (TOP + FOOT) / 2.0), X1 - X0, FOOT - TOP), inks::contour(INK, 2.4));
frame.add(new_rectangle(vec2(600, (TOP + FOOT) / 2.0), X1 - X0 + 22, FOOT - TOP + 22), inks::detail(INK, 1.1));

leaf.figures.add(sky).add(moon.canvas).add(land).add(wet).add(figure).add(ribbon).add(letters).add(frame);
leaves::clear(leaf, new_rectangle(vec2(600, (TOP + FOOT) / 2.0), X1 - X0 + 40, FOOT - TOP + 40), 0);

mw::jot(leaf, "On the nights the road is laid, what she sings swims up it to her, and I copied it as it rose, from the near end. Set each letter back by a letter of the name, the name over and over; her alphabet begins with the silence before A, twenty-seven to the round.", vec2(80, 1366), 1040, #{ size: 25.0, turn: -0.002 });

mw::folio(leaf, 3);
journal_entry.add(mw::bind(leaf));
