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

import "lib/inks" as inks;
import "lib/chance" as chance;
import "lib/shapes" as shapes;
import "lib/leaves" as leaves;
import "lib/engraving" as engraving;
import "lib/story" as story;
import "lib/moonwater" as mw;

const INK = mw::ink();
const TEAL = mw::teal();
const BLOOD = mw::blood();
const INDIGO = mw::indigo();
seed(7101);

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
let full = [];
for q in brow + [[0.175, 0.6], [0.17, 1.3], [-0.09, 1.3], [-0.11, 0.62]] + nape { full.push(p.call(q[0], q[1])); }
let head = [];
for q in brow + [[0.17, 0.56], [0.06, 0.63], [-0.06, 0.6]] + nape { head.push(p.call(q[0], q[1])); }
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
	let name = leaves::centred(singer.name, at + across * 50.0 + way * 6.0, leaves::figures_hand(19.0, BLOOD));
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
		marks.add(leaves::centred(digits[first + j].to_string(), q, leaves::figures_hand(size, TEAL)));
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
	marks.add(dots, inks::detail(TEAL, 1.2));
	let tip = D + way * (r1 - 22.0);
	marks.add(new_polyline([tip + way * 9.0 + vec2(-way.y, way.x) * 6.0, tip, tip + way * 9.0 - vec2(-way.y, way.x) * 6.0]), inks::contour(TEAL, 1.3));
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
church.add(dashes_of(plan_pts, 7.0, 4.0), inks::contour(INK, 1.4));
church.add(new_line(church_at + vec2(0, -9), church_at + vec2(0, 9)), inks::contour(INK, 1.4));
church.add(new_line(church_at + vec2(-6, -3), church_at + vec2(6, -3)), inks::contour(INK, 1.4));
let said = leaves::note("the old church, under, and its bells", church_at + vec2(-70, 40), 150, #{ ink: INK, size: 19.0, turn: -0.02 });
church.add(said.canvas);
kept.append(new_circle(church_at, 52)).append(said.hole);

// ---- the water: lined close along the shore, the deeps dotted, and in
// the deepest her face again, black ----

let water = new_canvas();
let lining = new_path();
for f in [0.984, 0.966, 0.946, 0.922, 0.894, 0.862] { lining.append(shapes::closed(drawn_toward(shore, D, f))); }
lining.erase_outside(lake, OUT).erase_inside(kept, OUT).erase_inside(outside, OUT);
water.add(lining, inks::fine(INDIGO, 0.8));
let deeps = new_path().append(dashes_of(drawn_toward(skull, D, 0.7), 1.2, 8.0)).append(dashes_of(drawn_toward(skull, D, 0.5), 9.0, 6.0));
deeps.erase_inside(kept, #{ fill_rule: "nonzero" });
water.add(deeps, inks::detail(INDIGO, 1.0));
let deep = shapes::closed(drawn_toward(skull, D, 0.21));
water.add(shapes::closed(drawn_toward(skull, D, 0.245)), inks::fine(INK, 0.7));
engraving::dark(water, deep, INK, 1.6);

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
	let pts = [];
	for i in a..b {
		let t = (i - a) * 1.0 / (b - a);
		pts.push(line_of_it[i] + shapes::side(line_of_it, i) * (d0 + drift * t + wave * (i * freq + j).sin()));
	}
	let w = if j % 3 == 0 { 4.2 } else { 1.4 + 1.8 * chance::of(71, j, 4) };
	strands.append(shapes::sliver(pts, w));
}
let land = new_canvas();
engraving::mass(land, hair, new_path().append(lake).append(strands).append(outside), INK, 1.2);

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
let houses = new_path();
for j in 0..16 {
	let k = 3 + (j * (street.len() - 6)) / 16;
	let a = street[k];
	let along = (street[k + 1] - street[k - 1]).normalized();
	let off = vec2(-along.y, along.x) * (if j % 2 == 0 { 14.0 } else { -14.0 }) * (1.0 + 0.4 * chance::of(73, j, 1));
	let hw = 6.0 + 4.0 * chance::of(73, j, 2);
	let hh = 4.0 + 2.0 * chance::of(73, j, 3);
	let c = a + off;
	houses.append(shapes::closed([c + along * hw + vec2(-along.y, along.x) * hh, c - along * hw + vec2(-along.y, along.x) * hh, c - along * hw - vec2(-along.y, along.x) * hh, c + along * hw - vec2(-along.y, along.x) * hh]));
}
let village = new_canvas();
village.add(new_polyline(street).erase_inside(outside, OUT), inks::detail(INK, 1.0));
village.add(new_polyline(shapes::offset(street, 4.0)).erase_inside(outside, OUT), inks::fine(INK, 0.7));
engraving::dark(village, houses, INK, 1.4);
engraving::mass(village, jetty, new_path(), INK, 1.0);
let names = new_canvas();
names.add(leaves::centred("the jetty", jetty_foot + vec2(-62, -34), leaves::note_hand(20.0, INK)));
names.add(leaves::centred("the village", vec2(210, 1036), leaves::note_hand(20.0, INK)));
names.add(leaves::centred("the wood", vec2(850, 940), leaves::note_hand(21.0, INK)));
names.add(leaves::centred("the reeds", p.call(0.02, 0.5) + vec2(0, 0), leaves::note_hand(20.0, INK)));

// The compass: its north a moon.
let rose_at = vec2(190, 440);
let rose = new_canvas();
rose.add(new_circle(rose_at, 62), inks::detail(INK, 1.0));
rose.add(new_circle(rose_at, 68), inks::contour(INK, 1.6));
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
engraving::dark(rose, dark_halves, INK, 1.2);
rose.add(light_halves, inks::detail(INK, 1.0));
engraving::dark(rose, art::moon(rose_at + vec2(0, -84), 12, 0.25).lit, INK, 1.2);

// The cartouche.
let card_at = vec2(236, 222);
let card = new_canvas();
card.add(new_rectangle(card_at, 270, 118), inks::contour(INK, 1.8));
card.add(new_rectangle(card_at, 258, 106), inks::detail(INK, 0.9));
card.add(leaves::centred("SOUNDINGS", card_at + vec2(0, -20), leaves::title_hand(34.0, INK)));
card.add(leaves::centred("of the Mere, by night,", card_at + vec2(0, 18), leaves::note_hand(21.0, INK)));
card.add(leaves::centred("a figure a fathom", card_at + vec2(0, 42), leaves::note_hand(21.0, INK)));

// What she said of it, on the shore before her face.
let aside = leaves::note("I drew it as the soundings gave it. I did not mean to give it her face.", vec2(96, 560), 176, #{ ink: INK, size: 22.0, turn: -0.015 });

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
land.add(reeds.erase_inside(outside, OUT), inks::detail(INK, 0.9));
land.add(banks.erase_inside(hair, OUT).erase_inside(outside, OUT), inks::fine(INK, 0.8));
land.add(trees, inks::detail(INK, 0.9));
land.add(shade, inks::fine(INK, 0.6));
land.add(lake.copy().erase_inside(outside, OUT), inks::contour(INK, 2.0));

// The chart's edge: ruled twice, the band between them barred.
let edge = new_canvas();
edge.add(frame_box, inks::contour(INK, 2.4));
edge.add(new_rectangle(vec2((X0 + X1) / 2.0, (TOP + FOOT) / 2.0), X1 - X0 - 18, FOOT - TOP - 18), inks::detail(INK, 1.1));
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
engraving::dark(edge, bars, INK, 1.4);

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
let rules = new_path();
for j in 0..=10 { rules.append(new_line(vec2(BX + j * CELL, BY), vec2(BX + j * CELL, BY + 3.0 * CELL))); }
for j in 0..=3 { rules.append(new_line(vec2(BX, BY + j * CELL), vec2(BX + 10.0 * CELL, BY + j * CELL))); }
board.add(rules, inks::detail(INK, 1.1));
for j in 0..10 { board.add(leaves::centred(j.to_string(), vec2(BX + (j + 0.5) * CELL, BY - 18.0), leaves::figures_hand(21.0, INK))); }
board.add(leaves::centred("2", vec2(BX - 18.0, BY + 1.5 * CELL), leaves::figures_hand(21.0, INK)));
board.add(leaves::centred("6", vec2(BX - 18.0, BY + 2.5 * CELL), leaves::figures_hand(21.0, INK)));
for j in [2, 6] {
	let cell = new_rectangle(vec2(BX + (j + 0.5) * CELL, BY + 0.5 * CELL), CELL - 8.0, CELL - 8.0);
	board.add(cell.hatch(4.0, #{ angle: [0.8] }), inks::fine(INK, 0.8));
}
leaves::place(leaf, board, 12);
mw::jot(leaf, "My mother's board for the soundings, ruled as she ruled it: eight to its first row, the third and seventh left bare to head the rows under. Fill it with the name that keys it, then the silence, then the letters left, in their order.", vec2(590, 1236), 530, #{ size: 25.0, turn: -0.004 });

mw::folio(leaf, 7);
journal_entry.add(mw::bind(leaf));
