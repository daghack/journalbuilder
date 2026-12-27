// Bat Country: a desert land that worships the moon as its queen, the
// stretch of it nobody crosses on the nights she's away, and somebody who
// did, and says they went alone. In teal on black, with Event 22's hands,
// eyes, red writing, snakes and tallies: bats on the wires over a painted
// road, a lake that isn't there, the Queen's court down her gown, doors
// within doors, two boxes in the ground, and the way up out of one. What's
// hidden, and how, is in lib/bat_country_story, and checks/bat_country
// reads it back. After the mood of Avenged Sevenfold's Bat Country,
// Nightmare and Buried Alive; none of their words are in it.
import "lib/bat_country" as bats;
import "lib/bat_country_story" as story;
import "lib/tell_the_bees" as bees;
import "lib/one_too_many" as otm;

const W = 1400.0;
const H = 1900.0;

fn stars(n, high, k) {
	seed(k);
	let out = new_path();
	for p in distribute_points("poisson_disk", n, new_rectangle(vec2(global::W / 2.0, 60.0 + high / 2.0), global::W - 140.0, high)) { out.append(new_circle(p, random_range(0.9, 2.5))); }
	new_canvas().add(out.flood(#{ color: "#7fa9a4" }, #{ fill_rule: "nonzero" }))
}

// ---- one: bat country ----
//
// Wires over the road out, and what's roosting on them, five and five. She's
// away: she's only the round place behind them where there are no stars.

seed(100);
let one = bats::night(30.0);
one.add(stars(170, 900.0, 101));
one.add(new_circle(vec2(700.0, 470.0), 350.0).flood(#{ color: "#0b1f25" }));
one.add(bats::beam(new_circle(vec2(700.0, 470.0), 350.0), 2.0, bats::DEEP));
const HORIZON = 1035.0;
// How far each side of its middle the road goes, `y` down the page.
fn verge(y) { 44.0 + (y - global::HORIZON) * 0.49 }
let hills = new_curve([vec2(40.0, HORIZON), vec2(120.0, 985.0), vec2(230.0, 975.0), vec2(262.0, 1018.0), vec2(420.0, 1024.0), vec2(700.0, HORIZON - 4.0), vec2(920.0, 1022.0), vec2(985.0, 968.0), vec2(1130.0, 962.0), vec2(1175.0, 1006.0), vec2(1360.0, 1012.0), vec2(1360.0, HORIZON + 10.0), vec2(40.0, HORIZON + 10.0)], #{ closed: true }).intersect(new_rectangle(vec2(700.0, 950.0), 1300.0, 170.0));
one.add(hills.flood(#{ color: bats::DUSK }));
one.add(new_polyline([vec2(700.0 - verge(HORIZON), HORIZON), vec2(700.0 + verge(HORIZON), HORIZON), vec2(700.0 + verge(1866.0), 1866.0), vec2(700.0 - verge(1866.0), 1866.0)], #{ closed: true }).flood(#{ color: "#0d1d27" }, #{ grain: 0.05 }).commit_to_editor("one.road"));
one.add(bats::beam(new_line(vec2(56.0, HORIZON), vec2(1344.0, HORIZON)), 2.4, bats::DEEP));
// The edges of the road, which they've written.
for side in [-1.0, 1.0] {
	let edge = new_line(vec2(700.0 + side * verge(1130.0), 1130.0), vec2(700.0 + side * verge(1850.0), 1850.0));
	one.add(bees::hum(edge, "you came back", 38.0, bats::RED).commit_to_editor(`one.edge.${side}`));
}
// What's painted on it, in rows that come towards you.
let y = 1064.0;
for (words, i) in ["FROM A", "DESERT LAND", "THAT WORSHIPS", "THE MOON AS", "THEIR QUEEN"] {
	seed(110 + i);
	let tall = [62.0, 92.0, 130.0, 170.0, 214.0][i];
	let flat = bats::row(words, otm::capitals(), 100.0, 13.0);
	let b = flat.bounds();
	let top = y;
	flat.warp(|p| {
		let v = (p.y - b.min.y) / b.height;
		let down = top + tall * (0.86 * v + 0.14 * v * v);
		vec2(700.0 + (p.x / b.width - 0.5) * 2.0 * (verge(down) * 0.84 - 6.0), down)
	});
	one.add(new_canvas().add(flat.flood(#{ color: bats::MOON }, #{ fill_rule: "nonzero", grain: 0.22 })).commit_to_editor(`one.painted.${i}`));
	y += tall + 14.0 + i * 6.0;
}
// Two poles, and five wires.
let poles = new_path();
for pole in [[112.0, 92.0], [1288.0, 1312.0]] { poles.append(new_tube([vec2(pole[0], 74.0), vec2(pole[1], 1070.0)], [15.0, 24.0])); }
let wires = new_path();
let wire_at = |n, x| 128.0 + n * 172.0 + 34.0 * (1.0 - ((x - 700.0) / 590.0) ** 2.0);
for n in 0..5 {
	for x in [112.0, 1288.0] { poles.append(new_tube([vec2(x - 56.0, 122.0 + n * 172.0), vec2(x + 56.0, 130.0 + n * 172.0)], 9.0)); }
	let points = [];
	for i in 0..=16 { let x = 112.0 + 1176.0 * i / 16.0; points.push(vec2(x, wire_at.call(n, x))); }
	wires.append(new_curve(points));
}
one.add(new_canvas().add(bats::beam(wires, 2.6, "#5d8f8b")).add(poles.flood(#{ color: "#28474c" }, #{ fill_rule: "nonzero" })).commit_to_editor("one.wires"));
for (five, i) in story::roosts() {
	let n = i / 2;
	let from = if i % 2 == 0 { 196.0 } else { 768.0 };
	for (open, m) in five {
		seed(130 + i * 5 + m);
		let x = from + m * 109.0;
		let y = wire_at.call(n, x);
		let hangs = PI() + random_range(-0.07, 0.07);
		one.add((if open { bats::bat(vec2(x, y + 27.0), 107.0, hangs, true, bats::TEAL, true) } else { bats::bat(vec2(x, y + 43.0), 88.0, hangs, false, bats::DEEP, false) }).commit_to_editor(`one.bat.${i}.${m}`));
	}
}
// One that's let go.
one.add(bats::bat(vec2(1010.0, 890.0), 330.0, 0.22, true, bats::TEAL, true).commit_to_editor("one.off"));
seed(180);
one.add(bats::lit(story::CROSSING, new_polyline([vec2(76.0, 1092.0), vec2(580.0, 1092.0), vec2(260.0, 1840.0), vec2(76.0, 1840.0)], #{ closed: true }), 44.0, "left", bats::MOON).commit_to_editor("one.crossing"));
seed(181);
one.add(bats::lit(story::COUNTING, new_polyline([vec2(820.0, 1092.0), vec2(1330.0, 1092.0), vec2(1330.0, 1840.0), vec2(1140.0, 1840.0)], #{ closed: true }), 44.0, "right", bats::MOON).commit_to_editor("one.counting"));
journal_entry.add(bats::leaf("bat_country_1", one, 1100));

// ---- two: the lake ----
//
// Five lines on the shore and the same five upside down in the water, or
// not quite the same.

seed(200);
let two = bats::night(30.0);
const SHORELINE = 985.0;
two.add(stars(120, 560.0, 201));
let far = new_curve([vec2(44.0, 640.0), vec2(170.0, 470.0), vec2(330.0, 452.0), vec2(382.0, 560.0), vec2(560.0, 590.0), vec2(700.0, 540.0), vec2(880.0, 380.0), vec2(1090.0, 366.0), vec2(1150.0, 500.0), vec2(1356.0, 540.0), vec2(1356.0, SHORELINE), vec2(44.0, SHORELINE)], #{ closed: true }).intersect(new_rectangle(vec2(700.0, 660.0), 1296.0, 650.0));
two.add(far.flood(#{ color: "#0c2228" }));
let water = new_rectangle(vec2(700.0, (SHORELINE + 1566.0) / 2.0), W - 88.0, 1566.0 - SHORELINE);
two.add(water.flood(#{ color: "#0f3b41" }, #{ ragged: 6.0 }).commit_to_editor("two.water"));
// She's a night short of gone, laid on her back.
two.add(new_canvas().add(bats::phase(vec2(0.0, 0.0), 120.0, 2).rotated(vec2(0.0, 0.0), 1.25).translated(vec2(1130.0, 215.0)).flood(#{ color: bats::MOON }, #{ fill_rule: "nonzero" })).commit_to_editor("two.moon"));
// Bats going over, thick as smoke.
for n in 0..96 {
	seed(2000 + n);
	let t = n / 96.0;
	let at = vec2(110.0 + 830.0 * t, 330.0 - 170.0 * (t * PI()).sin() + random_range(-1.0, 1.0) * (30.0 + 96.0 * t));
	two.add(bats::bat(at, 20.0 + 62.0 * t * random_range(0.6, 1.0), 1.1 + random_range(-0.6, 0.6), true, if n % 3 == 0 { bats::DEEP } else { bats::TEAL }, false));
}
let drowned = story::water();
let man = |x, wide| bees::man(vec2(0.0, 0.0), true).scaled(vec2(0.25 * wide, 0.25)).translated(vec2(x, SHORELINE - 326.0));
two.add(new_canvas().add(man.call(1212.0, 1.0).flood(#{ color: bats::TEAL }, #{ fill_rule: "nonzero" })).commit_to_editor("two.me"));
let seen = man.call(1166.0, 1.0).append(man.call(1284.0, -1.0)).scaled(vec2(1.0, -1.0)).translated(vec2(0.0, SHORELINE * 2.0));
seen.warp(|p| vec2(p.x + 5.0 * (p.y * 0.075).sin(), p.y));
two.add(new_canvas().add(seen.flood(#{ color: bats::DEEP }, #{ fill_rule: "nonzero" })).commit_to_editor("two.us"));
for i in 0..5 {
	let up = 74.0 + (4 - i) * 96.0;
	seed(210 + i);
	let said = bats::row(story::SHORE[i], otm::mixed(), 64.0, 5.5).translated(vec2(92.0, SHORELINE - up));
	two.add(new_canvas().add(said.flood(#{ color: bats::MOON }, #{ fill_rule: "nonzero" })).commit_to_editor(`two.shore.${i}`));
	seed(210 + i);
	let sunk = bats::row(drowned[i], otm::mixed(), 64.0, 5.5).scaled(vec2(1.0, -1.0)).translated(vec2(92.0, SHORELINE + up));
	sunk.warp(|p| vec2(p.x + 3.4 * (p.y * 0.09).sin(), p.y));
	two.add(new_canvas().add(sunk.flood(#{ color: bats::TEAL }, #{ fill_rule: "nonzero" })).commit_to_editor(`two.water.${i}`));
}
two.add(bats::beam(new_line(vec2(50.0, SHORELINE), vec2(1350.0, SHORELINE)), 3.0, bats::TEAL));
// Its ripples, which are snakes.
for (s, i) in [[270.0, 1524.0, 300.0], [700.0, 1512.0, 300.0], [1140.0, 1522.0, 300.0]] {
	let swims = art::snake(vec2(s[0] - s[2] * 0.42, s[1]), vec2(s[0] + s[2] * 0.42, s[1] + 6.0), s[2] * 1.12, #{ max_width: 17.0, seed: 20 + i });
	two.add(new_canvas().add(bats::beam(swims.outline, 2.4, bats::TEAL)).commit_to_editor(`two.snake.${i}`));
}
seed(240);
two.add(bats::lit(story::LAKE, new_rectangle(vec2(530.0, 1728.0), 900.0, 290.0), 50.0, "left", bats::MOON).commit_to_editor("two.lake"));
// Two cups, one of them over.
let cup = |at, angle| bees::placed(new_curve([vec2(-0.42, -0.5), vec2(-0.36, 0.2), vec2(-0.2, 0.5), vec2(0.2, 0.5), vec2(0.36, 0.2), vec2(0.42, -0.5)]).append(new_ellipse(vec2(0.0, -0.5), 0.42, 0.11)), at, 120.0, angle);
two.add(new_canvas().add(bats::beam(cup.call(vec2(1110.0, 1720.0), 0.04).append(cup.call(vec2(1258.0, 1738.0), 1.75)), 4.4, bats::TEAL)).commit_to_editor("two.cups"));
journal_entry.add(bats::leaf("bat_country_2", two, 1200));

// ---- three: the court ----
//
// The Queen of a bad dream, her gown let down to the floor in twelve pleats,
// and in each what one of them swore. Under each, the night they swore to.

seed(300);
let three = bats::night(30.0);
three.add(stars(110, 1000.0, 301));
let v = |x, y| vec2(700.0 + x, y);
const FACE = vec2(700.0, 356.0);
let rays = new_path();
for n in 0..32 {
	let to = vec2(0.0, -1.0).rotated(n * PI() / 16.0);
	rays.append(new_tube([FACE + to * 258.0, FACE + to * if n % 2 == 0 { 304.0 } else { 282.0 }], [8.0, 1.0]));
}
three.add(rays.flood(#{ color: bats::TEAL }, #{ fill_rule: "nonzero" }).commit_to_editor("three.rays"));
let halo = [];
for n in 0..=48 { let a = PI() * 0.62 + n * PI() * 1.76 / 48.0; halo.push(FACE + vec2(a.cos(), a.sin()) * 222.0); }
three.add(bees::hum(new_curve(halo), "we saw we saw", 46.0, bats::RED).commit_to_editor("three.halo"));
// Her sleeves, which are wings.
let sleeves = new_path();
for side in [-1.0, 1.0] {
	let p = |x, y| v.call(side * x, y);
	sleeves.append(new_path().move_to(p.call(40.0, 512.0)).quad_to(p.call(250.0, 520.0), p.call(420.0, 640.0)).quad_to(p.call(560.0, 700.0), p.call(626.0, 880.0)).quad_to(p.call(545.0, 800.0), p.call(478.0, 912.0)).quad_to(p.call(415.0, 800.0), p.call(330.0, 890.0)).quad_to(p.call(265.0, 790.0), p.call(176.0, 880.0)).line_to(p.call(40.0, 780.0)).close());
}
three.add(sleeves.flood(#{ color: bats::DEEP }, #{ fill_rule: "nonzero" }).commit_to_editor("three.sleeves"));
let struts = new_path();
for side in [-1.0, 1.0] {
	for to in [[626.0, 880.0], [478.0, 912.0], [330.0, 890.0], [176.0, 880.0]] {
		let end = v.call(side * to[0], to[1]);
		let from = v.call(side * 420.0, 640.0);
		struts.append(new_curve([from, (from + end) / 2.0 + vec2(side * 10.0, -12.0), end]));
	}
	struts.append(new_curve([v.call(side * 40.0, 512.0), v.call(side * 240.0, 540.0), v.call(side * 420.0, 640.0)]));
}
three.add(bats::beam(struts, 3.4, bats::NIGHT));
// The gown.
const WAIST = 700.0;
fn pleat(s) {
	new_curve([vec2(700.0 + s * 62.0, global::WAIST), vec2(700.0 + s * 190.0, 800.0), vec2(700.0 + s * 390.0, 1000.0), vec2(700.0 + s * 550.0, 1310.0), vec2(700.0 + s * 622.0, 1640.0 - 76.0 * s * s)])
}
for i in 0..12 {
	let points = pleat(-1.0 + i / 6.0).points_along(40).map(|p| p.position);
	let back = pleat(-1.0 + (i + 1) / 6.0).points_along(40).map(|p| p.position);
	back.reverse();
	points += back;
	three.add(new_polyline(points, #{ closed: true }).flood(#{ color: if i % 2 == 0 { "#0f3f43" } else { "#0a272d" } }).commit_to_editor(`three.pleat.${i}`));
}
three.add(new_curve([v.call(-34.0, 440.0), v.call(-40.0, 505.0), v.call(-104.0, 540.0), v.call(-80.0, 640.0), v.call(-64.0, WAIST + 6.0), v.call(64.0, WAIST + 6.0), v.call(80.0, 640.0), v.call(104.0, 540.0), v.call(40.0, 505.0), v.call(34.0, 440.0)], #{ closed: true }).flood(#{ color: "#0f3f43" }).commit_to_editor("three.bodice"));
// Her face, shut, and the horns of her crown.
let head = new_canvas();
let horns = [];
for i in 0..=30 { let a = PI() * (0.93 - 0.86 * (1.0 - i / 30.0)) + PI(); horns.push(FACE + vec2(0.0, -168.0) + vec2(-a.cos(), a.sin() * -1.0) * 84.0); }
for i in 0..=30 { let a = PI() * (0.93 - 0.86 * i / 30.0) + PI(); horns.push(FACE + vec2(0.0, -190.0) + vec2(-a.cos(), a.sin() * -1.0) * 76.0); }
head.add(new_curve([FACE + vec2(0.0, -146.0), FACE + vec2(118.0, -60.0), FACE + vec2(124.0, 90.0), FACE + vec2(150.0, 236.0), FACE + vec2(0.0, 200.0), FACE + vec2(-150.0, 236.0), FACE + vec2(-124.0, 90.0), FACE + vec2(-118.0, -60.0)], #{ closed: true }).flood(#{ color: "#0a272d" }));
head.add(new_ellipse(FACE, 96.0, 124.0).flood(#{ color: bats::MOON }, #{ ragged: 1.5 }));
head.add(new_polyline(horns, #{ closed: true }).flood(#{ color: bats::TEAL }, #{ fill_rule: "nonzero" }));
let features = new_path();
for side in [-1.0, 1.0] {
	let lid = FACE + vec2(side * 41.0, 6.0);
	features.append(new_curve([lid + vec2(-26.0, -4.0), lid + vec2(0.0, 12.0), lid + vec2(26.0, -4.0)]));
	for x in [-18.0, -9.0, 0.0, 9.0, 18.0] { features.append(new_line(lid + vec2(x, 9.0 - x.abs() * 0.3), lid + vec2(x * 1.3, 26.0 - x.abs() * 0.35))); }
}
features.append(new_curve([FACE + vec2(4.0, 10.0), FACE + vec2(-7.0, 48.0), FACE + vec2(5.0, 51.0)]));
features.append(new_curve([FACE + vec2(-20.0, 78.0), FACE + vec2(-6.0, 73.0), FACE + vec2(0.0, 76.0), FACE + vec2(6.0, 73.0), FACE + vec2(20.0, 78.0), FACE + vec2(0.0, 86.0), FACE + vec2(-20.0, 78.0)]));
head.add(features, new_style(bees::quill(2.3), new_handwriting_style(#{ passes: 2, pass_end_jitter: 2.0 })));
three.add(head.commit_to_editor("three.face"));
for (sworn, i) in story::SWORN {
	let s = -1.0 + (i + 0.5) / 6.0;
	let line = pleat(s);
	three.add(bats::along(line, sworn[0], 42.0, 172.0 + 120.0 * s * s, if i % 2 == 0 { bats::MOON } else { bats::TEAL }, 320 + i).commit_to_editor(`three.sworn.${i}`));
	let foot = vec2(700.0 + s * 636.0, 1692.0 - 76.0 * s * s);
	let night = new_canvas();
	night.add(new_circle(foot, 22.0).flood(#{ color: "#123037" }));
	night.add(bats::phase(foot, 22.0, sworn[1]).flood(#{ color: bats::MOON }, #{ fill_rule: "nonzero" }));
	night.add(bats::beam(bats::tallies(foot + vec2(0.0, 52.0), sworn[1]), 3.0, bats::TEAL));
	three.add(night.commit_to_editor(`three.night.${i}`));
}
seed(340);
three.add(bats::lit(story::DREAM, new_rectangle(vec2(226.0, 330.0), 320.0, 540.0), 42.0, "left", bats::MOON).commit_to_editor("three.dream"));
three.add(bats::lit(story::OATH, new_rectangle(vec2(1176.0, 330.0), 320.0, 540.0), 42.0, "right", bats::MOON).commit_to_editor("three.oath"));
journal_entry.add(bats::leaf("bat_country_3", three, 1300));

// ---- four: waking ----
//
// The doors of a bad dream, each inside the last and a little further over,
// and what's written over each. Whoever's at the end of them is awake.

seed(400);
let four = bats::night(30.0);
const EYE_AT = vec2(700.0, 868.0);
const INWARD = 0.845;
const LEAN = 0.075;
// Where `p` of the first door is on the n-th.
let on_door = |p, n| EYE_AT + (p * INWARD ** n).rotated(n * LEAN);
const DOOR_WIDE = 596.0;
const DOOR_TALL = 776.0;
let colours = ["#0a1c24", "#07131a", "#0f3f43", "#0a2a30", "#1b6a68", "#124c4e", "#46cdbb", "#2b9a8f", "#8fe0d0"];
for n in 0..9 {
	seed(410 + n);
	let corner = |x, y| on_door.call(vec2(x * DOOR_WIDE, y * DOOR_TALL), n);
	let frame = new_polyline([corner.call(-1.0, -1.0), corner.call(1.0, -1.0), corner.call(1.0, 1.0), corner.call(-1.0, 1.0)], #{ closed: true });
	let door = new_canvas();
	door.add(frame.flood(#{ color: colours[n] }, #{ ragged: 1.5 }));
	door.add(bats::beam(frame.append(new_line(corner.call(1.0, -1.0), corner.call(1.0, -1.0) + vec2(0.1, 0.1))), 5.0 * INWARD ** n + 0.8, if n > 5 { bats::NIGHT } else { bats::TEAL }));
	four.add(door.commit_to_editor(`four.door.${n}`));
	// Over it, what it says; the band there is what the next door leaves.
	let band = DOOR_TALL * (1.0 - INWARD);
	let said = bats::row(story::WAKINGS[n][0], otm::mixed(), 100.0, 8.6);
	let b = said.bounds();
	let much = (DOOR_WIDE * 2.0 * 0.84 / b.width).min(band * 0.62 / b.height).min(0.80);
	let across = -b.width / 2.0 - DOOR_WIDE * 0.02;
	said.warp(|p| on_door.call(vec2((p.x + across) * much, p.y * much - DOOR_TALL + band * 0.44), n));
	four.add(new_canvas().add(said.flood(#{ color: if n > 5 { bats::NIGHT } else if n % 2 == 0 { bats::MOON } else { "#8fe0d0" } }, #{ fill_rule: "nonzero" })).commit_to_editor(`four.waking.${n}`));
	// Down its sides, somebody trying.
	if n < 4 {
		for side in [-1.0, 1.0] {
			// The next door leans in on it low down on the left, and high on the right.
			let post = new_line(on_door.call(vec2(side * (DOOR_WIDE * 0.93), DOOR_TALL * if side < 0.0 { -0.70 } else { -0.26 }), n), on_door.call(vec2(side * (DOOR_WIDE * 0.93), DOOR_TALL * if side < 0.0 { 0.34 } else { 0.80 }), n));
			four.add(bees::hum(post, "wake up", 52.0 * INWARD ** n, bats::RED).commit_to_editor(`four.post.${n}.${side}`));
		}
	}
	// And along its sill, what came with you, going out.
	for m in 0..5 {
		let at = on_door.call(vec2((m - 2.2) * 196.0 + random_range(-20.0, 20.0), DOOR_TALL - band * 0.40 + random_range(-10.0, 10.0)), n);
		four.add(bats::bat(at, random_range(96.0, 140.0) * INWARD ** n, n * LEAN + random_range(-0.5, 0.5), true, if n > 5 { bats::NIGHT } else if n % 2 == 0 { bats::TEAL } else { "#2b9a8f" }, n < 6).commit_to_editor(`four.bat.${n}.${m}`));
	}
}
four.add(new_polyline([vec2(-1.0, -1.0), vec2(1.0, -1.0), vec2(1.0, 1.0), vec2(-1.0, 1.0)].map(|c| on_door.call(vec2(c.x * DOOR_WIDE, c.y * DOOR_TALL), 9)), #{ closed: true }).flood(#{ color: bats::NIGHT }));
four.add(bats::eye(EYE_AT, 220.0, EYE_AT + vec2(0.0, 1.0), 450).commit_to_editor("four.eye"));
seed(460);
four.add(bats::lit(story::MISSING, new_rectangle(vec2(700.0, 1772.0), 1140.0, 150.0), 50.0, "center", bats::MOON).commit_to_editor("four.missing"));
journal_entry.add(bats::leaf("bat_country_4", four, 1400));

// ---- five: buried alive ----
//
// Two boxes side by side in the ground, their lids off for looking at. One
// has somebody in it who can write. The other's knocking.

seed(500);
let five = bats::night(30.0);
const TURF = 236.0;
let turf = new_curve([vec2(57.0, TURF + 6.0), vec2(200.0, TURF - 4.0), vec2(290.0, TURF - 48.0), vec2(390.0, TURF - 60.0), vec2(490.0, TURF - 44.0), vec2(590.0, TURF), vec2(810.0, TURF), vec2(910.0, TURF - 30.0), vec2(1010.0, TURF - 38.0), vec2(1120.0, TURF - 26.0), vec2(1210.0, TURF), vec2(1343.0, TURF + 6.0)]).points_along(80).map(|p| p.position);
turf += [vec2(1343.0, 1844.0), vec2(57.0, 1844.0)];
let ground = new_polyline(turf, #{ closed: true });
five.add(ground.flood(#{ color: "#0c2a2f" }, #{ ragged: 8.0, grain: 0.05 }).commit_to_editor("five.ground"));
five.add(new_canvas().add(bats::phase(vec2(700.0, 128.0), 62.0, 15).flood(#{ color: bats::MOON }, #{ fill_rule: "nonzero", ragged: 1.0 })).commit_to_editor("five.moon"));
let stones = new_path();
for p in distribute_points("poisson_disk", 210, new_rectangle(vec2(700.0, 1060.0), 1240.0, 1540.0)) { stones.append(new_ellipse(p, random_range(3.0, 13.0), random_range(2.0, 7.0)).rotated(p, random_range(-0.5, 0.5))); }
five.add(stones.flood(#{ color: "#1b5355" }, #{ fill_rule: "nonzero" }));
// A box from above, its head up, `grown` out all round.
let box_at = |x, grown| new_polyline([vec2(x - 150.0 - grown * 0.7, 322.0 - grown), vec2(x + 150.0 + grown * 0.7, 322.0 - grown), vec2(x + 252.0 + grown, 640.0), vec2(x + 165.0 + grown * 0.9, 1500.0 + grown), vec2(x - 165.0 - grown * 0.9, 1500.0 + grown), vec2(x - 252.0 - grown, 640.0)], #{ closed: true });
const MINE = 368.0;
const HIS = 1032.0;
for (x, i) in [MINE, HIS] {
	seed(520 + i);
	let made = new_canvas();
	made.add(box_at.call(x, 26.0).flood(#{ color: bats::DEEP }, #{ ragged: 1.5 }));
	made.add(box_at.call(x, 0.0).flood(#{ color: "#04070d" }, #{ ragged: 1.5 }));
	// Its nails.
	let nails = new_path();
	for p in box_at.call(x, 13.0).points_along(38) { nails.append(new_circle(p.position, 3.6)); }
	made.add(nails.flood(#{ color: "#a8e6d6" }));
	five.add(made.commit_to_editor(`five.box.${i}`));
	five.add(bees::hum(box_at.call(x, 46.0), if i == 0 { "let me out" } else { "I can wait" }, 36.0, if i == 0 { bats::RED } else { "#2fa597" }).commit_to_editor(`five.round.${i}`));
}
for side in [-1.0, 1.0] { five.add(bats::eye(vec2(MINE + side * 76.0, 408.0), 132.0, vec2(MINE + 400.0, 520.0), 530 + if side > 0.0 { 1 } else { 0 }).commit_to_editor(`five.eye.${side}`)); }
seed(540);
five.add(bats::shouted(story::LID[0], new_rectangle(vec2(MINE, 770.0), 410.0, 600.0), 50.0, "center", bats::MOON).commit_to_editor("five.lid"));
seed(541);
five.add(bats::lit(story::LID[1], new_polyline([vec2(MINE - 196.0, 1100.0), vec2(MINE + 196.0, 1100.0), vec2(MINE + 158.0, 1480.0), vec2(MINE - 158.0, 1480.0)], #{ closed: true }), 46.0, "center", bats::TEAL).commit_to_editor("five.sorry"));
// What the lid's had from the inside: three goes, four fingers each.
let clawed = new_path();
for reach in 0..3 {
	seed(545 + reach);
	for finger in 0..4 {
		let from = vec2(MINE - 150.0 + reach * 98.0 + finger * 17.0, 930.0 + (finger - 1.5).abs() * 9.0 + random_range(-8.0, 8.0));
		let to = from + vec2(26.0 + random_range(-4.0, 4.0), 122.0 - (finger - 1.5).abs() * 14.0);
		clawed.append(new_tube([from, (from + to) / 2.0 + vec2(-5.0, 0.0), to], [1.5, 6.0, 1.0]));
	}
}
five.add(new_canvas().add(clawed.flood(#{ color: "#a8e6d6" }, #{ fill_rule: "nonzero", ragged: 1.2, grain: 0.2 })).commit_to_editor("five.clawed"));
// The knocks, a letter to a row: so many, and so many.
for (knock, i) in story::knocks() {
	seed(550 + i);
	let y = 402.0 + i * 65.0;
	let dents = new_path();
	let rings = new_path();
	let gap = 30.0;
	for (count, part) in knock {
		for n in 0..count {
			let at = vec2(HIS + if part == 0 { -26.0 - gap * (count - n - 1) } else { 26.0 + gap * n }, y + random_range(-4.0, 4.0));
			dents.append(new_circle(at, random_range(7.5, 10.0)));
		}
		let end = vec2(HIS + if part == 0 { -26.0 - gap * (count - 1) } else { 26.0 + gap * (count - 1) }, y);
		let way = if part == 0 { PI() } else { 0.0 };
		for m in 1..=2 { let arc = []; for q in -3..=3 { let a = way + q * 0.2; arc.push(end + vec2(a.cos(), a.sin()) * (12.0 + m * 9.0)); } rings.append(new_curve(arc)); }
	}
	five.add(new_canvas().add(dents.flood(#{ color: bats::TEAL }, #{ fill_rule: "nonzero", ragged: 1.0 })).add(bats::beam(rings, 2.0, bats::DEEP)).commit_to_editor(`five.knock.${i}`));
}
seed(580);
five.add(bats::lit(story::LID[2], new_rectangle(vec2(446.0, 1722.0), 740.0, 262.0), 42.0, "left", bats::MOON).commit_to_editor("five.next_door"));
// The plate off the lid.
let plate = new_canvas();
const PLATE = vec2(1094.0, 1692.0);
plate.add(new_rectangle(PLATE, 400.0, 196.0).flood(#{ color: "#a8e6d6" }, #{ ragged: 1.5 }));
for (row, i) in story::GRID {
	for (letter, m) in row.chars() {
		let cut = bats::row(letter + "", otm::capitals(), 33.0, 4.4);
		plate.add(cut.translated(PLATE + vec2(-138.0 + m * 69.0 - cut.bounds().width / 2.0, -72.0 + i * 36.0)).flood(#{ color: bats::NIGHT }, #{ fill_rule: "nonzero" }));
	}
}
five.add(plate.commit_to_editor("five.plate"));
seed(590);
five.add(bats::lit(story::PLATE, new_rectangle(vec2(1094.0, 1836.0), 490.0, 84.0), 31.0, "center", bats::TEAL).commit_to_editor("five.how"));
journal_entry.add(bats::leaf("bat_country_5", five, 1500));

// ---- six: up ----
//
// What came up out of the ground, going to her: the last of what they have
// to say is written on its wings.

seed(600);
let six = bats::night(30.0);
six.add(stars(190, 1200.0, 601));
const FULL = vec2(700.0, 292.0);
six.add(new_circle(FULL, 262.0).flood(#{ color: "#0f3f43" }, #{ ragged: 2.0 }));
let up = new_canvas().add(new_circle(FULL, 228.0).flood(#{ color: bats::MOON }, #{ ragged: 1.5 }));
for crater in [[-120.0, -120.0, 40.0], [130.0, -110.0, 28.0], [-150.0, 90.0, 26.0], [96.0, 130.0, 46.0], [0.0, -170.0, 20.0]] { up.add(new_circle(FULL + vec2(crater[0], crater[1]), crater[2]).flood(#{ color: "rgba(150, 128, 84, 0.24)" }, #{ texture: "wash" })); }
for side in [-1.0, 1.0] { up.add(otm::eye(FULL + vec2(side * 98.0, -10.0), 172.0, vec2(700.0, 900.0), 610 + if side > 0.0 { 1 } else { 0 })); }
six.add(up.commit_to_editor("six.moon"));
const HEART = vec2(700.0, 880.0);
let me = bats::mirrored([[0.0, -196.0], [16.0, -200.0], [40.0, -288.0], [66.0, -186.0], [62.0, -120.0, 78.0, -150.0], [110.0, -104.0], [372.0, -316.0, 230.0, -300.0], [392.0, -372.0], [412.0, -318.0], [622.0, 130.0, 610.0, -200.0], [474.0, 356.0, 520.0, 190.0], [290.0, 414.0, 372.0, 250.0], [112.0, 352.0, 190.0, 262.0], [0.0, 470.0, 52.0, 372.0]]).translated(HEART);
let bones = new_path();
for side in [-1.0, 1.0] {
	let p = |x, y| HEART + vec2(side * x, y);
	bones.append(new_curve([p.call(60.0, -70.0), p.call(200.0, -186.0), p.call(388.0, -300.0)]));
	bones.append(new_curve([p.call(388.0, -300.0), p.call(560.0, -40.0), p.call(618.0, 120.0)]));
}
let flown = new_canvas();
flown.add(me.flood(#{ color: bats::TEAL }, #{ fill_rule: "nonzero" }));
let trunk = new_curve([[0.0, -112.0], [46.0, -84.0], [70.0, 10.0], [60.0, 140.0], [34.0, 270.0], [0.0, 390.0], [-34.0, 270.0], [-60.0, 140.0], [-70.0, 10.0], [-46.0, -84.0]].map(|p| HEART + vec2(p[0], p[1])), #{ closed: true });
flown.add(trunk.flood(#{ color: "#2b9a8f" }, #{ ragged: 4.0 }));
// Its fur, its ears, and its face, which was somebody's.
let fur = new_path();
for p in distribute_points("poisson_disk", 260, trunk) { fur.append(new_curve([p, p + vec2((p.x - HEART.x) * 0.07, 13.0), p + vec2((p.x - HEART.x) * 0.10, 25.0)])); }
flown.add(fur, bees::line("#0d4a4b", 1.8));
let ears = new_path();
for side in [-1.0, 1.0] { ears.append(new_polyline([HEART + vec2(side * 30.0, -204.0), HEART + vec2(side * 40.0, -262.0), HEART + vec2(side * 55.0, -196.0)], #{ closed: true })); }
flown.add(ears.flood(#{ color: "#1b6a68" }));
let face = new_curve([HEART + vec2(-9.0, -140.0), HEART + vec2(0.0, -146.0), HEART + vec2(9.0, -140.0), HEART + vec2(0.0, -131.0), HEART + vec2(-9.0, -140.0)]);
face.append(new_curve([HEART + vec2(-30.0, -124.0), HEART + vec2(-14.0, -116.0), HEART + vec2(0.0, -122.0), HEART + vec2(14.0, -116.0), HEART + vec2(30.0, -124.0)]));
flown.add(face, bees::line(bats::NIGHT, 3.0));
let fangs = new_path();
for side in [-1.0, 1.0] { fangs.append(new_polyline([HEART + vec2(side * 9.0, -118.0), HEART + vec2(side * 18.0, -118.0), HEART + vec2(side * 13.0, -99.0)], #{ closed: true })); }
flown.add(fangs.flood(#{ color: bats::MOON }));
flown.add(bones, bees::line(bats::NIGHT, 4.0));
for side in [-1.0, 1.0] { flown.add(new_ellipse(HEART + vec2(side * 27.0, -164.0), 11.0, 8.0).flood(#{ color: "#c8301f" })); }
six.add(flown.commit_to_editor("six.bat"));
// Its left wing and then its right, as far as each has room.
let last = bees::hand(39.5, 1.0, 0.0);
last.remove("spans");
last.style.baseline_wander = 2.0;
last.paragraph = new_paragraph_style(#{ layout: "words", align: "center", line_height: 1.0 });
let words = story::RISING;
for (side, i) in [-1.0, 1.0] {
	seed(620 + i);
	let p = |x, y| HEART + vec2(side * x, y);
	let wing = new_polyline([p.call(100.0, -52.0), p.call(230.0, -170.0), p.call(372.0, -250.0), p.call(520.0, -66.0), p.call(596.0, 110.0), p.call(500.0, 200.0), p.call(470.0, 268.0), p.call(100.0, 268.0)], #{ closed: true });
	let written = write_inside_path(words, wing, last);
	six.add(written.canvas.commit_to_editor(`six.wing.${i}`));
	words = written.rest;
}
assert(words == "", `the wings haven't room for "${words}"`);
for (b, i) in [[210.0, 250.0, 120.0, 0.7], [330.0, 130.0, 80.0, 1.1], [1190.0, 220.0, 130.0, -0.8], [1070.0, 120.0, 74.0, -1.2], [160.0, 460.0, 90.0, 0.4], [1262.0, 440.0, 84.0, -0.5]] {
	six.add(bats::bat(vec2(b[0], b[1]), b[2], b[3], true, bats::DEEP, true).commit_to_editor(`six.other.${i}`));
}
seed(640);
six.add(bats::lit(story::UNNAMED, new_rectangle(vec2(340.0, 1590.0), 520.0, 380.0), 47.0, "left", bats::MOON).commit_to_editor("six.unnamed"));
// Five strings of moons, one for each night, a moon to a letter, and in each
// the one she's marked. Under them, where his name goes.
for (mark, i) in story::MARKED {
	let string = new_canvas();
	for n in 0..story::bare(story::TRUTHS[i]).len() {
		let at = vec2(700.0 + n * 38.0, 1420.0 + i * 52.0);
		if n + 1 == mark { string.add(new_circle(at, 16.0).flood(#{ color: "#c8301f" })); } else { string.add(bats::beam(new_circle(at, 12.0), 2.6, bats::TEAL)); }
	}
	six.add(string.commit_to_editor(`six.string.${i}`));
	six.add(new_canvas().add(bats::beam(new_line(vec2(690.0 + i * 104.0, 1750.0), vec2(764.0 + i * 104.0, 1748.0)), 4.0, bats::MOON)).commit_to_editor(`six.blank.${i}`));
}
six.add(bees::hum(new_line(vec2(90.0, 1828.0), vec2(1310.0, 1828.0)), story::NEXT, 56.0, bats::RED).commit_to_editor("six.next"));
journal_entry.add(bats::leaf("bat_country_6", six, 1600));
