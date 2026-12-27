// The Only One Known: somebody driving a desert by night, writing to whoever
// ought to be in the other seat, and turning by drops into something that
// doesn't feel it. On parchment, in Event 22's hands and inks, with its
// eyes, ribbon, red writing, struck words, scribbles, snakes, tallies and
// water each put to some other use; teal on black only where what isn't so
// gets in: a dashboard, a sun, the last drop, the lights, an x-ray, a
// column of boxes. What's hidden, and how, is in lib/only_one_known_story,
// and checks/only_one_known reads it back. After what Avenged Sevenfold's
// Bat Country is about; none of its words are in it.
import "lib/only_one_known_story" as story;
import "lib/bat_country" as bats;
import "lib/tell_the_bees" as bees;
import "lib/one_too_many" as otm;

const W = 1400.0;
const H = 1900.0;
const SAND = "rgba(196, 150, 86, 0.40)";

fn leaf(name, drawn, k) { bees::soaked(new_page(#{ name: name, size: vec2(global::W, global::H) }).add(drawn), k) }
fn inked(size) { otm::steady(bees::quill(size)) }
// Her capitals, and figures with them; and a letter or a few at a place, in `brush`.
fn capitals() {
	let glyphs = otm::capitals();
	glyphs.fallback = glyphset("plain");
	glyphs
}
fn letters(size, brush) {
	#{ style: new_style(brush, new_handwriting_style(#{ glyph_rotation_jitter: 0.05, glyph_position_jitter: [size * 0.02, size * 0.03], glyph_scale_jitter: 0.04 })), type: new_type_style(capitals(), size, #{ glyph_outline_gap: 0.115 }) }
}
fn light(path, colour) { new_canvas().add(path.flood(#{ color: colour }, #{ fill_rule: "nonzero" })) }
// `text` in light, its middle at `at`.
fn lit_at(text, at, size, wide, colour) {
	let set = bats::row(text, capitals(), size, wide);
	light(set.translated(at - vec2(set.bounds().width / 2.0, 0.0)), colour)
}

// ---- one: driving ----
//
// Through the windscreen: the road, a sign at a time. The mirror's got
// somebody in it. The needle's at nothing.

seed(100);
let one = new_canvas();
const FAR = 612.0;
// Where the road's middle is at `y`, and how wide it is.
fn road_x(y) { let z = (y - global::FAR) / 800.0; 760.0 + (50.0 + 250.0 * z) * (3.1 / (z + 0.28)).sin() }
fn road_wide(y) { 12.0 + 215.0 * ((y - global::FAR) / 800.0) }
let going = [];
for i in 0..=60 { let y = FAR + 860.0 * (i / 60.0) ** 1.5; going.push(vec2(road_x(y), y)); }
let left_edge = new_curve(going.map(|p| p - vec2(road_wide(p.y) / 2.0, 0.0)));
let right_edge = new_curve(going.map(|p| p + vec2(road_wide(p.y) / 2.0, 0.0)));
let round = going.map(|p| p - vec2(road_wide(p.y) / 2.0, 0.0));
let back = going.map(|p| p + vec2(road_wide(p.y) / 2.0, 0.0));
back.reverse();
round += back;
// The sun, going down where the road does, gone over and over in red.
let sun = new_canvas();
sun.add(new_circle(vec2(road_x(FAR), FAR), 118.0).append(new_circle(vec2(road_x(FAR), FAR), 108.0)).erase_inside(new_rectangle(vec2(700.0, FAR + 200.0), 1400.0, 400.0)), otm::over(otm::pen(otm::red(), 3.0), 4, 9.0));
let heat = new_path();
for n in 0..13 { let to = vec2(-1.0, 0.0).rotated((n + 0.5) * PI() / 13.0); heat.append(new_line(vec2(road_x(FAR), FAR) + to * 136.0, vec2(road_x(FAR), FAR) + to * random_range(160.0, 192.0))); }
sun.add(heat, otm::steady(otm::pen(otm::red(), 3.0)));
one.add(sun.commit_to_editor("one.sun"));
let hills = new_curve([vec2(-20.0, FAR + 6.0), vec2(150.0, FAR - 30.0), vec2(300.0, FAR - 58.0), vec2(420.0, FAR - 52.0), vec2(470.0, FAR), vec2(700.0, FAR + 4.0), vec2(980.0, FAR + 2.0), vec2(1060.0, FAR - 44.0), vec2(1230.0, FAR - 50.0), vec2(1290.0, FAR - 6.0), vec2(1420.0, FAR)]);
one.add(hills, inked(2.6));
let way = new_canvas();
way.add(new_polyline(round, #{ closed: true }).flood(#{ color: "rgba(43, 65, 132, 0.30)" }, #{ texture: "wash", ragged: 2.0 }));
way.add(left_edge, inked(3.2)).add(right_edge, inked(3.2));
let middle = new_path();
for i in 0..15 { let a = 0.05 + i * 0.064; let at = |t| { let y = FAR + 860.0 * t ** 1.7; vec2(road_x(y), y) }; middle.append(new_line(at.call(a), at.call(a + 0.03))); }
way.add(middle, inked(3.0));
one.add(way.commit_to_editor("one.road"));
// The furthest first, so the near ones stand in front.
let speeds = story::drove();
for i in 0..speeds.len() {
	let k = speeds.len() - 1 - i;
	let speed = speeds[k];
	seed(120 + k);
	let near = 0.885 ** k;
	let y = FAR + 24.0 + 665.0 * near;
	let size = 34.0 + 112.0 * near;
	let side = if k % 2 == 0 { 1.0 } else { -1.0 };
	let foot = vec2(road_x(y) + side * (road_wide(y) / 2.0 + size * if side < 0.0 { 1.0 } else { 0.72 } + 8.0), y);
	let board = new_rectangle(foot - vec2(0.0, size * 1.05), size * 1.12, size * 0.74).rotated(foot, side * random_range(-0.01, 0.07));
	let sign = new_canvas();
	sign.add(new_line(foot, foot - vec2(0.0, size * 0.70)), inked(1.6 + 2.6 * near));
	sign.add(board.flood(#{ color: "#efe4c6" }, #{ ragged: 1.0 })).add(board, inked(1.4 + 1.8 * near));
	sign.add(write_at(`${speed}`, foot - vec2(0.0, size * 1.05), letters(size * 0.50, bees::quill(1.0 + 2.0 * near))));
	one.add(sign.commit_to_editor(`one.sign.${k}`));
}
for (s, i) in [[150.0, 1160.0, 64.0], [1180.0, 760.0, 34.0], [250.0, 700.0, 30.0], [1270.0, 1150.0, 70.0]] {
	seed(150 + i);
	let scrub = new_path();
	for n in 0..11 { let a = -PI() / 2.0 + (n - 5) * 0.24; scrub.append(new_curve([vec2(s[0], s[1]), vec2(s[0], s[1]) + vec2(a.cos() * 0.4, a.sin() * 0.7) * s[2], vec2(s[0], s[1]) + vec2(a.cos(), a.sin()) * (s[2] * random_range(0.8, 1.1))])); }
	one.add(new_canvas().add(scrub, otm::steady(otm::pen(otm::emerald(), 2.4))).commit_to_editor(`one.scrub.${i}`));
}
// The mirror, and who's in it.
let glass = new_curve([vec2(870.0, 70.0), vec2(1100.0, 56.0), vec2(1320.0, 74.0), vec2(1346.0, 140.0), vec2(1316.0, 212.0), vec2(1100.0, 224.0), vec2(872.0, 208.0), vec2(846.0, 138.0)], #{ closed: true });
let mirror = new_canvas();
mirror.add(new_tube([vec2(1096.0, -10.0), vec2(1098.0, 62.0)], 22.0).flood(#{ color: bats::NIGHT }));
mirror.add(glass.flood(#{ color: bats::NIGHT }, #{ ragged: 1.5 })).add(bats::beam(glass.scaled(vec2(0.95, 0.90)).translated(vec2(1096.0 * 0.05, 140.0 * 0.10)), 2.4, bats::DEEP));
for side in [-1.0, 1.0] { mirror.add(bats::eye(vec2(1096.0 + side * 108.0, 140.0), 172.0, vec2(700.0, 900.0), 160 + if side > 0.0 { 1 } else { 0 })); }
one.add(mirror.commit_to_editor("one.mirror"));
seed(170);
one.add(write_block(story::SETTING_OUT, vec2(80.0, 118.0), 720.0, bees::hand(47.0, 0.98, 0.0)).canvas.commit_to_editor("one.setting_out"));
// The dash.
let dash = new_curve([vec2(-60.0, 1960.0), vec2(-50.0, 1530.0), vec2(160.0, 1462.0), vec2(430.0, 1420.0), vec2(700.0, 1392.0), vec2(970.0, 1420.0), vec2(1240.0, 1462.0), vec2(1450.0, 1530.0), vec2(1460.0, 1960.0)], #{ closed: true });
one.add(dash.flood(#{ color: bats::NIGHT }, #{ ragged: 7.0, grain: 0.03 }).commit_to_editor("one.dash"));
const DIAL = vec2(700.0, 1642.0);
let turn = |speed| -2.45 + speed / 130.0 * 4.9;
let dial = new_canvas();
dial.add(new_circle(DIAL, 238.0).flood(#{ color: bats::DUSK })).add(bats::beam(new_circle(DIAL, 238.0), 4.0, bats::TEAL));
let marks = new_path();
for n in 1..=26 {
	let a = turn.call(n * 5.0);
	let out = vec2(0.0, -1.0).rotated(a);
	marks.append(new_line(DIAL + out * 172.0, DIAL + out * if n % 2 == 0 { 156.0 } else { 163.0 }));
	seed(200 + n);
	dial.add(lit_at("ABCDEFGHIJKLMNOPQRSTUVWXYZ"[n - 1] + "", DIAL + out * 204.0, 36.0, 4.4, bats::TEAL));
	if n % 2 == 0 { dial.add(lit_at(`${n * 5}`, DIAL + out * 128.0, 24.0, 2.8, "#a8e6d6")); }
}
dial.add(bats::beam(marks, 3.0, "#a8e6d6"));
let rest = vec2(0.0, -1.0).rotated(turn.call(0.0));
dial.add(new_tube([DIAL - rest * 30.0, DIAL + rest * 150.0], [11.0, 3.0]).flood(#{ color: "#d2452f" })).add(new_circle(DIAL, 15.0).flood(#{ color: "#d2452f" }));
one.add(dial.commit_to_editor("one.dial"));
// A clock that's stopped, and how hot the engine is.
for (g, i) in [[250.0, 1.9, 5.2], [1150.0, -1.05, -1.05]] {
	let at = vec2(g[0], 1690.0);
	let gauge = new_canvas().add(new_circle(at, 128.0).flood(#{ color: bats::DUSK })).add(bats::beam(new_circle(at, 128.0), 3.0, bats::DEEP));
	let ticks = new_path();
	if i == 0 {
		for n in 0..12 { let out = vec2(0.0, -1.0).rotated(n * PI() / 6.0); ticks.append(new_line(at + out * 112.0, at + out * 98.0)); }
		ticks.append(new_line(at, at + vec2(0.0, -1.0).rotated(g[1]) * 58.0)).append(new_line(at, at + vec2(0.0, -1.0).rotated(g[2]) * 88.0));
	} else {
		for n in 0..=6 { let out = vec2(0.0, -1.0).rotated(-1.05 + n * 0.35); ticks.append(new_line(at + out * 110.0, at + out * 94.0)); }
		gauge.add(lit_at("C", at + vec2(-70.0, 66.0), 34.0, 4.0, bats::TEAL)).add(lit_at("H", at + vec2(70.0, 66.0), 34.0, 4.0, bats::DEEP));
		gauge.add(new_tube([at + vec2(0.0, 40.0), at + vec2(0.0, 40.0) + vec2(0.0, -1.0).rotated(-1.05) * 112.0], [9.0, 2.5]).flood(#{ color: "#d2452f" }));
	}
	one.add(gauge.add(bats::beam(ticks, 3.6, bats::TEAL)).commit_to_editor(`one.gauge.${i}`));
}
journal_entry.add(leaf("only_one_known_1", one, 9100));

// ---- two: the sand ----
//
// Five dunes with their ripples blown into staves, and stones lying on them.

seed(200);
let two = new_canvas();
const SUN = vec2(1090.0, 300.0);
let burning = new_canvas();
let corona = new_path();
for n in 0..44 {
	let to = vec2(1.0, 0.0).rotated(n * PI() / 22.0 + random_range(-0.03, 0.03));
	corona.append(new_tube([SUN + to * 168.0, SUN + to.rotated(0.05) * (204.0 + random_range(0.0, 26.0)), SUN + to.rotated(-0.02) * (if n % 2 == 0 { 268.0 } else { 236.0 } + random_range(-12.0, 16.0))], [13.0, 8.0, 1.0]));
}
burning.add(corona.flood(#{ color: "#c43a24" }, #{ fill_rule: "nonzero" }));
burning.add(new_circle(SUN, 176.0).flood(#{ color: bats::NIGHT }, #{ ragged: 4.0 })).add(bats::beam(new_circle(SUN, 158.0), 4.0, bats::TEAL));
burning.add(bats::eye(SUN, 250.0, vec2(560.0, 1300.0), 210));
two.add(burning.commit_to_editor("two.sun"));
seed(212);
two.add(write_block(story::SINGING, vec2(80.0, 130.0), 690.0, bees::hand(51.0, 1.0, 0.0)).canvas.commit_to_editor("two.singing"));
const GAP = 27.0;
// How high dune `n`'s top line is at `x`.
fn crest(n, x) { 688.0 + n * 236.0 + 34.0 * (x / (170.0 + 22.0 * (n % 3)) + n * 2.1).sin() + 18.0 * (x / 83.0 + n).sin() }
for (word, n) in story::TRUTHS[1].split(" ") {
	seed(220 + n);
	let dune = new_canvas();
	let top = [];
	for i in 0..=50 { let x = -20.0 + 1440.0 * i / 50.0; top.push(vec2(x, crest(n, x) - 26.0)); }
	let body = top + [];
	body.push(vec2(1420.0, crest(n, 1420.0) + 330.0));
	body.push(vec2(-20.0, crest(n, -20.0) + 330.0));
	dune.add(new_polyline(body, #{ closed: true }).flood(#{ color: "#eadbb6" }));
	dune.add(new_polyline(body, #{ closed: true }).flood(#{ color: ["rgba(206, 160, 96, 0.42)", "rgba(188, 132, 84, 0.42)", "rgba(200, 160, 110, 0.42)"][n % 3] }, #{ texture: "wash" }));
	dune.add(new_curve(top), inked(3.4));
	let lines = new_path();
	for l in 0..5 {
		let points = [];
		for i in 0..=36 { let x = 70.0 + 1260.0 * i / 36.0; points.push(vec2(x, crest(n, x) + l * GAP)); }
		lines.append(new_curve(points));
	}
	dune.add(lines, otm::steady(otm::pen(otm::navy(), 2.0)));
	// The bar at each end, and the stones.
	let bars = new_path();
	for x in [70.0, 1318.0, 1330.0] { bars.append(new_line(vec2(x, crest(n, x)), vec2(x, crest(n, x) + 4.0 * GAP))); }
	dune.add(bars, inked(3.2));
	let notes = story::sung(word);
	let step = 1060.0 / notes.len();
	for (up, i) in notes {
		let x = 190.0 + step * (i + 0.5) - 20.0;
		let at = vec2(x, crest(n, x) + (4.0 - up / 2.0) * GAP);
		let lean = random_range(-0.42, -0.26);
		dune.add(new_ellipse(at, 18.5, 12.6).rotated(at, lean).flood(#{ color: bees::INK }, #{ ragged: 1.2 }));
		// Its stem is a grass.
		let high = if up > 3 { 1.0 } else { -1.0 };
		let from = at + vec2(-high * 16.0, high * 3.0);
		dune.add(new_curve([from, from + vec2(random_range(-3.0, 3.0), high * 44.0), from + vec2(random_range(-5.0, 9.0), high * 92.0)]), otm::steady(otm::pen(otm::emerald(), 3.2)));
	}
	let grit = new_path();
	for g in 0..90 { let x = random_range(20.0, 1380.0); let p = vec2(x, crest(n, x) + 4.0 * GAP + 30.0 + random_range(0.0, 60.0)); grit.append(new_line(p, p + vec2(random_range(3.0, 8.0), random_range(-1.0, 1.0)))); }
	dune.add(grit, bees::line("rgba(120, 84, 44, 0.6)", 1.6));
	two.add(dune.commit_to_editor(`two.dune.${n}`));
}
// What it says between the tunes, and what's gone through it.
for (r, i) in [[0, 90.0, 860.0, -72.0], [4, 90.0, 700.0, 164.0]] {
	let points = [];
	for q in 0..=16 { let x = r[1] + (r[2] - r[1]) * q / 16.0; points.push(vec2(x, crest(r[0], x) + r[3])); }
	two.add(bees::hum(new_curve(points), "lie down with us", 44.0, "#b8291c").commit_to_editor(`two.asks.${i}`));
}
two.add(new_canvas().add(art::snake(vec2(860.0, 1828.0), vec2(1260.0, 1812.0), 490.0, #{ max_width: 20.0, seed: 22 }).outline, otm::steady(otm::pen(otm::ink("green"), 2.6))).commit_to_editor("two.snake"));
journal_entry.add(leaf("only_one_known_2", two, 9200));

// ---- three: the drops ----
//
// Out of the neck of a bottle, four runs of them, a letter different each
// time. The last of each is the other thing altogether.

seed(300);
let three = new_canvas();
// One about a unit across the word in it: `w` half wide, `h` half tall.
let drop_at = |at, w, h| new_path().move_to(at + vec2(0.0, -h * 1.75)).cubic_to(at + vec2(w * 0.16, -h * 1.15), at + vec2(w, -h * 0.80), at + vec2(w, h * 0.08)).cubic_to(at + vec2(w, h * 1.24), at + vec2(-w, h * 1.24), at + vec2(-w, h * 0.08)).cubic_to(at + vec2(-w, -h * 0.80), at + vec2(-w * 0.16, -h * 1.15), at + vec2(0.0, -h * 1.75)).close();
// The bottle, over on its side.
let flask = new_canvas();
let glass_side = new_curve([vec2(1420.0, 96.0), vec2(1010.0, 92.0), vec2(930.0, 128.0), vec2(890.0, 196.0), vec2(780.0, 206.0), vec2(770.0, 178.0), vec2(728.0, 180.0), vec2(724.0, 330.0), vec2(768.0, 332.0), vec2(780.0, 304.0), vec2(890.0, 314.0), vec2(934.0, 384.0), vec2(1014.0, 418.0), vec2(1420.0, 414.0)]);
let flat = glass_side.points_along(120).map(|p| p.position);
flask.add(new_polyline(flat, #{ closed: true }).flood(#{ color: bats::NIGHT }, #{ ragged: 2.0 }));
flask.add(new_polyline([vec2(1420.0, 286.0), vec2(1200.0, 280.0), vec2(1000.0, 290.0), vec2(900.0, 284.0), vec2(760.0, 288.0), vec2(764.0, 300.0), vec2(888.0, 302.0), vec2(944.0, 372.0), vec2(1016.0, 402.0), vec2(1420.0, 398.0)], #{ closed: true }).flood(#{ color: bats::DEEP }));
flask.add(bats::bat(vec2(1160.0, 262.0), 330.0, 0.14, true, bats::TEAL, true));
three.add(flask.commit_to_editor("three.bottle"));
seed(310);
three.add(write_block(story::DROPS, vec2(80.0, 130.0), 600.0, bees::hand(46.0, 0.98, 0.0)).canvas.commit_to_editor("three.drops"));
const RUNS = [[208.0, 850.0], [540.0, 890.0], [862.0, 760.0], [1186.0, 850.0]];
for (ladder, n) in story::LADDERS {
	let x = RUNS[n][0];
	let from = RUNS[n][1];
	let count = ladder.len();
	let step = (1722.0 - from) / (count - 1);
	// The run it comes down, spilt from the neck.
	seed(320 + n);
	let run = new_path().move_to(vec2(712.0 + n * 7.0, 318.0)).line_to(vec2(712.0 + n * 7.0, 500.0)).cubic_to(vec2(712.0 + n * 7.0, 650.0), vec2(x, 540.0), vec2(x, from - 120.0)).line_to(vec2(x, 1660.0));
	three.add(new_canvas().add(run, otm::steady(otm::pen(otm::navy(), 2.4))).commit_to_editor(`three.run.${n}`));
	for (word, i) in ladder {
		seed(330 + n * 10 + i);
		let at = vec2(x + random_range(-8.0, 8.0), from + step * i);
		let last = i == count - 1;
		let missed = i == story::MISSED[n];
		let drop = drop_at.call(at, 148.0, 74.0);
		let one_drop = new_canvas();
		one_drop.add(drop.flood(#{ color: if last { bats::NIGHT } else { "#efe5ca" } }, #{ ragged: 1.0 }));
		if !last && !missed { one_drop.add(drop.flood(#{ color: "rgba(43, 65, 132, 0.16)" }, #{ texture: "wash" })); }
		one_drop.add(drop, if missed { otm::over(otm::pen(otm::red(), 2.0), 2, 5.0) } else { inked(2.8) });
		let wide = 46.0;
		let new_one = if i == 0 { -1 } else { story::changed(ladder[i - 1], word) };
		for k in 0..word.len() {
			let place = at + vec2((k - (word.len() - 1) / 2.0) * wide, 14.0);
			if missed { one_drop.add(new_line(place + vec2(-15.0, 27.0), place + vec2(15.0, 26.0)), inked(2.6)); continue; }
			if last { one_drop.add(lit_at(word[k] + "", place, 54.0, 6.4, if k == new_one { "#d2452f" } else { bats::TEAL })); continue; }
			one_drop.add(write_at(word[k] + "", place, letters(54.0, if k == new_one { otm::pen(otm::red(), 3.2) } else { bees::quill(2.6) })));
		}
		three.add(one_drop.commit_to_editor(`three.drop.${n}.${i}`));
	}
}
// How many they've had.
three.add(otm::tally(38, vec2(846.0, 512.0), 41.0, otm::pen(otm::red(), 2.6), 340).canvas.commit_to_editor("three.had"));
let spilt = new_path().append(new_ellipse(vec2(330.0, 1880.0), 330.0, 70.0)).append(new_ellipse(vec2(1020.0, 1886.0), 380.0, 66.0));
journal_entry.add(bees::wet(leaf("only_one_known_3", three, 9300), spilt, 9301, 0.1));

// ---- four: the lights ----
//
// Three signs on their poles, half gone out, over a row of rooms with the
// bolts on the wrong side.

seed(400);
let four = new_canvas();
const GROUND = 1500.0;
let poles = new_path();
for p in [[250.0, 800.0], [420.0, 800.0], [735.0, 480.0], [1030.0, 930.0], [1190.0, 930.0]] { poles.append(new_tube([vec2(p[0], p[1]), vec2(p[0] + 4.0, GROUND)], 17.0)); }
four.add(poles.flood(#{ color: "rgba(43, 65, 132, 0.40)" }, #{ fill_rule: "nonzero", texture: "wash" })).add(poles, inked(2.2));
// Each: its board, then where its lines go and how big.
let burst = [];
for n in 0..28 { let a = n * PI() / 14.0; let r = if n % 2 == 0 { 1.0 } else { 0.80 }; burst.push(vec2(735.0, 352.0) + vec2(a.cos() * 300.0, a.sin() * 236.0) * r); }
let boards = [
	new_polyline([vec2(70.0, 640.0), vec2(520.0, 610.0), vec2(520.0, 560.0), vec2(610.0, 760.0), vec2(520.0, 990.0), vec2(520.0, 936.0), vec2(70.0, 960.0)], #{ closed: true }),
	new_polyline(burst, #{ closed: true }),
	new_curve([vec2(850.0, 780.0), vec2(1100.0, 730.0), vec2(1340.0, 784.0), vec2(1352.0, 900.0), vec2(1330.0, 1010.0), vec2(1096.0, 1050.0), vec2(858.0, 1006.0), vec2(840.0, 896.0)], #{ closed: true }),
];
let places = [[vec2(300.0, 694.0), vec2(300.0, 784.0), vec2(300.0, 874.0)], [vec2(735.0, 308.0), vec2(735.0, 406.0)], [vec2(1096.0, 846.0), vec2(1096.0, 940.0)]];
for (sign, n) in story::SIGNS {
	seed(420 + n);
	let board = new_canvas();
	board.add(boards[n].flood(#{ color: bats::NIGHT }, #{ ragged: 1.5 })).add(boards[n], inked(3.0));
	let bulbs = new_path();
	let rim = boards[n].bounds().center;
	for p in boards[n].points_along(54) { let at = rim + (p.position - rim) * 0.93; if boards[n].contains(at) { bulbs.append(new_circle(at, 4.2)); } }
	board.add(bulbs.flood(#{ color: bats::DEEP }, #{ fill_rule: "nonzero" }));
	let on = story::still_lit(n);
	for (line, i) in sign {
		let wide = 49.0;
		for k in 0..line.len() {
			if line[k] == ' ' { continue; }
			let at = places[n][i] + vec2((k - (line.len() - 1) / 2.0) * wide, 0.0);
			if on[i][k] { board.add(lit_at(line[k] + "", at, 66.0, 15.0, "rgba(70, 205, 187, 0.22)")); }
			board.add(lit_at(line[k] + "", at, 66.0, if on[i][k] { 7.4 } else { 4.4 }, if on[i][k] { "#6ff0dc" } else { "#1d454b" }));
		}
	}
	four.add(board.commit_to_editor(`four.sign.${n}`));
}
// The rooms.
seed(440);
let rooms = new_canvas();
let front = new_polyline([vec2(90.0, 1264.0), vec2(1310.0, 1250.0), vec2(1310.0, GROUND), vec2(90.0, GROUND)], #{ closed: true });
rooms.add(front.flood(#{ color: "#eadbb6" })).add(front.flood(#{ color: SAND }, #{ texture: "wash" })).add(front, inked(3.0));
let roof = new_polyline([vec2(58.0, 1268.0), vec2(120.0, 1204.0), vec2(1286.0, 1190.0), vec2(1344.0, 1252.0)], #{ closed: true });
rooms.add(roof.flood(#{ color: "#e3cfa4" })).add(roof.flood(#{ color: "rgba(166, 60, 40, 0.42)" }, #{ texture: "wash" })).add(roof, inked(3.0));
for n in 0..6 {
	let x = 168.0 + n * 200.0;
	let door = new_rectangle(vec2(x, 1400.0), 92.0, 196.0);
	rooms.add(door.flood(#{ color: "rgba(43, 65, 132, 0.34)" }, #{ texture: "wash" })).add(door, inked(2.6));
	rooms.add(write_at(`${n + 1}`, vec2(x, 1340.0), letters(34.0, bees::quill(1.9))));
	// A bolt, shot across from this side.
	let bolt = new_rectangle(vec2(x + 26.0, 1412.0), 66.0, 13.0).append(new_rectangle(vec2(x + 58.0, 1412.0), 17.0, 32.0));
	rooms.add(bolt.flood(#{ color: "#b8291c" }, #{ fill_rule: "nonzero" }));
	let pane = new_rectangle(vec2(x + 98.0, 1376.0), 66.0, 84.0);
	if n == 3 {
		rooms.add(pane.flood(#{ color: bats::NIGHT }));
		rooms.add(bats::eye(vec2(x + 98.0, 1378.0), 62.0, vec2(700.0, 1700.0), 445));
	}
	rooms.add(pane, inked(2.4));
	let blind = new_path();
	if n != 3 { for l in 1..8 { blind.append(new_line(vec2(x + 66.0, 1334.0 + l * 10.5), vec2(x + 130.0, 1334.0 + l * 10.5))); } }
	rooms.add(blind, inked(1.4));
}
four.add(rooms.commit_to_editor("four.rooms"));
four.add(new_canvas().add(new_curve([vec2(-10.0, GROUND + 4.0), vec2(400.0, GROUND - 3.0), vec2(900.0, GROUND + 6.0), vec2(1410.0, GROUND)]), inked(3.2)).commit_to_editor("four.ground"));
// What comes to the lights.
for (b, i) in [[1000.0, 150.0, 96.0, 0.5], [1130.0, 250.0, 70.0, -0.4], [1230.0, 130.0, 118.0, 0.2], [1090.0, 520.0, 84.0, -0.7], [1270.0, 420.0, 64.0, 0.8], [440.0, 170.0, 60.0, 0.4], [360.0, 480.0, 84.0, -0.5], [1230.0, 620.0, 90.0, 0.3], [700.0, 700.0, 66.0, 0.6], [700.0, 1080.0, 78.0, -0.3]] {
	four.add(bats::bat(vec2(b[0], b[1]), b[2], b[3], true, "#1a2650", false).commit_to_editor(`four.moth.${i}`));
}
seed(460);
four.add(write_block(markdown("You can always tell it's a good place, it's got ~~nobody~~ lights."), vec2(80.0, 120.0), 330.0, bees::hand(46.0, 1.0, 0.0)).canvas.commit_to_editor("four.good_place"));
seed(461);
four.add(write_block(story::LIGHTS, vec2(90.0, 1586.0), 1220.0, bees::hand(51.0, 1.0, 0.0)).canvas.commit_to_editor("four.lights"));
journal_entry.add(leaf("only_one_known_4", four, 9400));

// ---- five: the hand ----
//
// Hers, held up and still going; and a picture of it from the other side.

seed(500);
let five = new_canvas();
const JOINTS = [
	[[-104.0, -128.0], [-196.0, -214.0], [-262.0, -304.0]],
	[[-86.0, -318.0], [-156.0, -500.0], [-196.0, -660.0], [-212.0, -806.0]],
	[[-20.0, -344.0], [-26.0, -570.0], [-8.0, -760.0], [26.0, -930.0]],
	[[50.0, -330.0], [116.0, -536.0], [190.0, -704.0], [282.0, -850.0]],
	[[108.0, -286.0], [220.0, -446.0], [334.0, -574.0], [456.0, -680.0]],
];
// The hand's bones and joints put at `at`, `much` as big, turned, and seen
// from behind if `flip`.
fn posed(p, at, much, turned, flip) { at + (vec2(p[0] * if flip { -1.0 } else { 1.0 }, p[1]) * much).rotated(turned) }
let hand_at = |p| posed(p, vec2(320.0, 1520.0), 0.94, 0.0, false);
let flesh = new_curve([[-104.0, 440.0], [-90.0, 120.0], [-94.0, -20.0], [-120.0, -120.0], [-108.0, -260.0], [-60.0, -350.0], [10.0, -366.0], [80.0, -340.0], [128.0, -270.0], [112.0, -120.0], [84.0, -20.0], [84.0, 120.0], [104.0, 440.0]].map(|p| hand_at.call(p)), #{ closed: true });
for (finger, f) in JOINTS {
	let points = [hand_at.call([finger[0][0] * 0.55, finger[0][1] * 0.72])];
	for p in finger { points.push(hand_at.call(p)); }
	let end = points[points.len() - 1];
	points.push(end + (end - points[points.len() - 2]).normalized() * 44.0);
	let widths = if f == 0 { [96.0, 92.0, 74.0, 58.0, 18.0] } else { [84.0, 80.0, 62.0, 50.0, 40.0, 9.0] };
	flesh = flesh.union(new_tube(points, widths, #{ caps: "round" }));
}
// The skin that's come between the fingers.
let web = new_path();
for f in 1..4 {
	let a = JOINTS[f];
	let b = JOINTS[f + 1];
	let v = |p| hand_at.call(p);
	let tip_a = v.call(a[3]);
	let tip_b = v.call(b[3]);
	let low = (v.call(a[2]) + v.call(b[2])) / 2.0 + vec2(-6.0, 26.0);
	web.append(new_path().move_to(v.call(a[0])).line_to(v.call(a[1])).line_to(v.call(a[2])).line_to(tip_a).quad_to(low, tip_b).line_to(v.call(b[2])).line_to(v.call(b[1])).line_to(v.call(b[0])).close());
}
let held = new_canvas();
held.add(web.flood(#{ color: "rgba(43, 65, 132, 0.42)" }, #{ texture: "wash", fill_rule: "nonzero" }));
let veins = new_path();
for f in 1..4 {
	for m in 0..2 {
		let a = hand_at.call(JOINTS[f][m + 1]);
		let b = hand_at.call(JOINTS[f + 1][m + 1]);
		veins.append(new_curve([a, (a + b) / 2.0 + vec2(-8.0, 24.0 + 8.0 * m), b]));
	}
	let tip_a = hand_at.call(JOINTS[f][3]);
	let tip_b = hand_at.call(JOINTS[f + 1][3]);
	veins.append(new_path().move_to(tip_a).quad_to((hand_at.call(JOINTS[f][2]) + hand_at.call(JOINTS[f + 1][2])) / 2.0 + vec2(-6.0, 26.0), tip_b));
}
held.add(veins, otm::steady(otm::pen(otm::navy(), 2.0)));
held.add(flesh.flood(#{ color: "#eddfbd" }, #{ fill_rule: "nonzero" })).add(flesh.flood(#{ color: "rgba(196, 120, 90, 0.22)" }, #{ texture: "wash", fill_rule: "nonzero" }));
held.add(flesh, otm::over(bees::quill(3.0), 2, 5.0));
let k = 0;
let says = story::lettered();
for finger in JOINTS {
	for p in finger {
		seed(520 + k);
		let at = hand_at.call(p);
		held.add(new_circle(at, 25.0).flood(#{ color: "#f3e9cf" })).add(new_circle(at, 25.0), otm::steady(otm::pen(otm::red(), 1.8)));
		held.add(write_at(says[k], at, letters(35.0, bees::quill(2.4))));
		k += 1;
	}
}
five.add(held.commit_to_editor("five.hand"));
// The picture.
const FILM = vec2(1072.0, 850.0);
let film = new_canvas();
let plate = new_rectangle(FILM, 500.0, 740.0).rotated(FILM, 0.07);
film.add(plate.flood(#{ color: bats::NIGHT }, #{ ragged: 1.5 }));
let bone_at = |p| posed(p, FILM + vec2(62.0, 312.0).rotated(0.07), 0.62, 0.07, true);
let bones = new_path();
for finger in JOINTS {
	let from = bone_at.call([finger[0][0] * 0.40, finger[0][1] * 0.24]);
	for p in finger {
		let to = bone_at.call(p);
		let along = (to - from).normalized();
		bones.append(new_tube([from + along * 13.0, from + along * 28.0, (from + to) / 2.0, to - along * 28.0, to - along * 13.0], [23.0, 14.0, 11.0, 14.0, 23.0], #{ caps: "round" }));
		from = to;
	}
}
for w in [[-34.0, 6.0], [2.0, 10.0], [36.0, 2.0], [-18.0, 40.0], [20.0, 42.0]] { bones.append(new_ellipse(bone_at.call(w), 13.0, 11.0)); }
film.add(bones.flood(#{ color: "rgba(70, 205, 187, 0.62)" }, #{ fill_rule: "nonzero" }));
k = 0;
for finger in JOINTS {
	for p in finger {
		seed(560 + k);
		let at = bone_at.call(p);
		film.add(new_circle(at, 17.5).flood(#{ color: bats::NIGHT }));
		film.add(lit_at(`${story::NUMBERS[k]}`, at, 25.0, 3.1, "#c9f7ec"));
		k += 1;
	}
}
let pins = new_path();
for c in [[-222.0, -342.0], [222.0, -342.0]] { pins.append(new_circle(FILM + vec2(c[0], c[1]).rotated(0.07), 9.0)); }
five.add(film.add(pins.flood(#{ color: "#c8301f" })).commit_to_editor("five.film"));
seed(590);
five.add(write_block(story::HAND, vec2(80.0, 130.0), 1240.0, bees::hand(54.0, 1.0, 0.0)).canvas.commit_to_editor("five.says"));
seed(591);
five.add(bees::hum(new_curve([vec2(790.0, 1300.0), vec2(1040.0, 1326.0), vec2(1330.0, 1336.0)]), "hold it still", 52.0, "#b8291c").commit_to_editor("five.still"));
// Matches, all struck.
for n in 0..9 {
	seed(600 + n);
	let at = vec2(random_range(690.0, 1230.0), 1470.0 + n * 40.0);
	let to = vec2(1.0, 0.0).rotated(random_range(0.0, PI() * 2.0));
	let match_stick = new_canvas().add(new_line(at, at + to * 96.0), otm::steady(otm::pen("#a98c5c", 4.6)));
	match_stick.add(new_ellipse(at + to * 101.0, 10.0, 6.5).rotated(at + to * 101.0, to.angle()).flood(#{ color: "#121212" }, #{ ragged: 1.5 }));
	five.add(match_stick.commit_to_editor(`five.match.${n}`));
}
journal_entry.add(leaf("only_one_known_5", five, 9500));

// ---- six: the only one ----
//
// Their plate of it, labelled in their hand, the days it's been in down the
// front of it like bars; and a last word from it.

seed(600);
let six = new_canvas();
const IT = vec2(700.0, 520.0);
let v = |x, y| IT + vec2(x, y);
let shape = bats::mirrored([[0.0, -190.0], [18.0, -194.0], [46.0, -286.0], [74.0, -176.0], [66.0, -104.0, 86.0, -136.0], [118.0, -86.0], [330.0, -250.0, 220.0, -236.0], [348.0, -306.0], [372.0, -252.0], [590.0, 60.0, 560.0, -190.0], [452.0, 246.0, 494.0, 104.0], [280.0, 292.0, 350.0, 158.0], [112.0, 258.0, 180.0, 180.0], [0.0, 350.0, 60.0, 284.0]]).translated(IT);
let it = new_canvas();
it.add(shape.flood(#{ color: "rgba(43, 65, 132, 0.40)" }, #{ texture: "wash", fill_rule: "nonzero" }));
let struts = new_path();
for side in [-1.0, 1.0] {
	let p = |x, y| v.call(side * x, y);
	struts.append(new_curve([p.call(64.0, -50.0), p.call(200.0, -150.0), p.call(350.0, -236.0)]));
	struts.append(new_curve([p.call(350.0, -236.0), p.call(500.0, -70.0), p.call(588.0, 56.0)]));
	struts.append(new_curve([p.call(350.0, -236.0), p.call(430.0, 0.0), p.call(452.0, 238.0)]));
	struts.append(new_curve([p.call(350.0, -236.0), p.call(322.0, 30.0), p.call(280.0, 284.0)]));
	struts.append(new_curve([p.call(350.0, -236.0), p.call(210.0, 0.0), p.call(114.0, 250.0)]));
}
it.add(struts, otm::over(bees::quill(3.0), 2, 4.0)).add(shape, otm::over(bees::quill(3.2), 2, 5.0));
// Its coat, which is still a coat.
let coat = new_curve([v.call(0.0, -96.0), v.call(58.0, -72.0), v.call(80.0, 30.0), v.call(74.0, 170.0), v.call(96.0, 262.0), v.call(0.0, 276.0), v.call(-96.0, 262.0), v.call(-74.0, 170.0), v.call(-80.0, 30.0), v.call(-58.0, -72.0)], #{ closed: true });
it.add(coat.flood(#{ color: "#e6d5ab" })).add(coat.flood(#{ color: "rgba(150, 90, 50, 0.45)" }, #{ texture: "wash" })).add(coat, inked(3.0));
let seams = new_line(v.call(0.0, -40.0), v.call(4.0, 272.0)).append(new_polyline([v.call(-46.0, -80.0), v.call(-4.0, 10.0), v.call(46.0, -80.0)]));
for y in [50.0, 110.0, 170.0] { seams.append(new_circle(v.call(16.0, y), 6.0)); }
it.add(seams, inked(2.4));
let head = new_ellipse(v.call(0.0, -138.0), 70.0, 60.0);
it.add(head.flood(#{ color: bats::NIGHT }, #{ ragged: 2.0 }));
for side in [-1.0, 1.0] { it.add(bats::eye(v.call(side * 34.0, -142.0), 62.0, vec2(700.0, 1400.0), 610 + if side > 0.0 { 1 } else { 0 })); }
six.add(it.commit_to_editor("six.it"));
// Every day they've had it: strokes as tall as it is.
let days = new_path();
for n in 0..12 {
	let x = 116.0 + n * 106.0;
	if n % 6 == 5 { continue; }
	days.append(new_line(vec2(x + random_range(-10.0, 10.0), 170.0 + random_range(-16.0, 16.0)), vec2(x + random_range(-10.0, 10.0), 880.0 + random_range(-16.0, 16.0))));
}
for from in [90.0, 726.0] { days.append(new_line(vec2(from, 800.0), vec2(from + 460.0, 250.0))); }
six.add(new_canvas().add(days, otm::over(otm::pen(otm::red(), 3.4), 2, 7.0)).commit_to_editor("six.days"));
let theirs = otm::hand(otm::copper(), 46.0, otm::pen(otm::red(), 2.0), 1.0, 0.2);
six.add(write_block(story::LABEL, vec2(80.0, 984.0), 1240.0, theirs).canvas.commit_to_editor("six.label"));
let small = otm::hand(otm::copper(), 40.0, otm::pen(otm::red(), 1.9), 1.0, 0.0);
for (r, i) in [[176.0, 112.0, 300.0, 330.0], [476.0, 84.0, 640.0, 392.0], [800.0, 108.0, 748.0, 252.0], [1170.0, 86.0, 776.0, 378.0]] {
	seed(640 + i);
	let note = write_at(story::REMARKS[i], vec2(r[0], r[1]), small);
	note.add(new_curve([vec2(r[0], r[1] + 28.0), (vec2(r[0], r[1]) + vec2(r[2], r[3])) / 2.0 + vec2(14.0, 0.0), vec2(r[2], r[3])]), otm::steady(otm::pen(otm::red(), 1.6)));
	six.add(note.commit_to_editor(`six.remark.${i}`));
}
// Five rows of boxes, a letter to a box, and one column that's black.
const BOX = 40.0;
let column = 90.0 + 14.5 * BOX;
for (mark, n) in story::DOWN {
	seed(650 + n);
	let row = new_canvas();
	let y = 1312.0 + n * (BOX + 9.0);
	let boxes = new_path();
	for i in 0..story::bare(story::TRUTHS[n]).len() {
		let at = vec2(column + (i + 1 - mark) * BOX, y);
		let one_box = new_rectangle(at, BOX, BOX);
		if i + 1 == mark { row.add(one_box.flood(#{ color: bats::NIGHT })).add(bats::beam(new_rectangle(at, BOX - 9.0, BOX - 9.0), 3.0, bats::TEAL)); } else { boxes.append(one_box); }
	}
	six.add(row.add(boxes, otm::steady(otm::pen(otm::navy(), 1.9))).commit_to_editor(`six.row.${n}`));
}
seed(670);
six.add(write_block(story::FIVE_TIMES, vec2(80.0, 1620.0), 1240.0, bees::hand(54.0, 1.0, 0.0)).canvas.commit_to_editor("six.five_times"));
journal_entry.add(leaf("only_one_known_6", six, 9600));
