// The Moon's Own Country: six stops across a desert whose people keep no god
// but the moon. Drawn by brush: teal and terracotta across from each other,
// ochre between, indigo to draw with, gold and vermilion for a touch, and
// the page itself for the light. Written in Event 22's hands. What's hidden,
// and how, is in lib/moons_own_country_story, and checks/moons_own_country
// reads it back. After the mood of Avenged Sevenfold's Bat Country; none of
// its words are in it.
import "lib/moons_own_country" as moon;
import "lib/moons_own_country_story" as story;
import "lib/tell_the_bees" as bees;
import "lib/one_too_many" as otm;

const W = 1400.0;
const H = 1900.0;
const INK = "#161a33";

fn leaf(name, drawn, k) { bees::soaked(new_page(#{ name: name, size: vec2(global::W, global::H) }).add(drawn), k) }
// The other hand, in red, under and round what it's about.
fn aside(size) { otm::hand(otm::copper(), size, otm::pen(otm::red(), size * 0.036), 1.0, 0.3) }

// ======== one: the hem ========

let one = new_canvas();
const ONE_AT = vec2(890.0, 770.0);
const ONE_K = 340.0;
fn one_f(x, y) { global::ONE_AT + vec2(x, y).rotated(-0.17) * global::ONE_K }
seed(110);
{
	// The city she keeps, along the sky, as faint as it was.
	for d in [[70, 1180, 13], [118, 1150, 19], [172, 1172, 12], [226, 1128, 23], [288, 1160, 15], [340, 1140, 19], [398, 1166, 13]] {
		one.add(moon::tower(vec2(d[0], 1262.0), 1262.0 - d[1], d[2] * 1.0, "#e6d3a4", "#8fbdb0", moon::TEAL, 1.5));
	}
}
let m = one_f(0.06, -1.27);
let mr = 200.0;
seed(120);
one.add(moon::black_moon(m, mr));
for i in 0..9 {
	let r = mr * (1.20 + i * 0.075); let a = 3.0 + random() * 1.6; let l = 1.6 + random() * 2.2;
	let ring = []; for j in 0..=14 { let b = a + l * j / 14.0; ring.push(m + vec2(b.cos(), b.sin()) * r); }
	one.add(moon::sketch(new_curve(ring), if i % 3 == 1 { moon::TEAL } else { global::INK }, 2.4 - i * 0.16));
}

// Her veil, running down into the sand.
let one_top = [[748, 1040], [640, 1165], [440, 1280], [210, 1330], [-60, 1345]];
let one_low = [[1200, 880], [1440, 1220], [1270, 1620], [760, 1860], [-60, 1960]];
let washes = new_canvas();
washes.keep_bare(moon::face_shape(ONE_AT, ONE_K, -0.17), #{ reach: 14.0 });
washes.keep_bare(new_circle(m, mr * 0.96), #{ reach: 10.0 });
seed(130);
for t in moon::evenly(9, 0.10, 0.88, 0.4) { washes.add(moon::part(moon::across(one_top, one_low, t), 0.0, 0.5), moon::wash(moon::TEAL, 27.0)); }
for t in moon::evenly(10, 0.07, 1.0, 0.4) { washes.add(moon::part(moon::across(one_top, one_low, t), 0.44, 1.0), moon::wash(moon::SAND, 27.0)); }
for t in [0.24, 0.47, 0.70, 0.90] { washes.add(moon::part(moon::across(one_top, one_low, t + 0.02), 0.4, 1.0), moon::wash(moon::CLAY, 17.0)); }
for t in [0.22, 0.45, 0.68] { washes.add(moon::part(moon::across(one_top, one_low, t), 0.02, 0.5), moon::wash(global::INK, 15.0)); }
let inner = [[-0.30, -0.47], [0.02, -0.60], [0.33, -0.42], [0.45, -0.02], [0.39, 0.36], [0.16, 0.66], [-0.16, 0.86]];
let outer = [[-0.36, -0.52], [0.02, -0.86], [0.60, -0.70], [0.93, -0.12], [1.02, 0.44], [0.86, 0.86], [0.44, 1.18]];
let hood = |t| new_curve(moon::across(inner, outer, t).points_along(14).map(|p| one_f(p.position.x, p.position.y)));
for t in [0.24, 0.42, 0.6, 0.78] { washes.add(moon::part(hood.call(t), 0.16, 0.96), moon::wash(moon::TEAL, 20.0)); }
for t in [0.16, 0.55] { washes.add(moon::part(hood.call(t), 0.3, 1.0), moon::wash(global::INK, 14.0)); }
one.add(washes);
seed(140);
let ridges = [0.2, 0.42, 0.64, 0.86];
for (t, i) in ridges {
	one.add(moon::sketch(moon::across(one_top, one_low, t), global::INK, 6.0));
	one.add(moon::scrub(moon::part(moon::across(one_top, one_low, t + 0.015), 0.04, 0.42 + 0.05 * i), global::INK, 12.0));
	one.add(moon::strandy(moon::part(moon::across(one_top, one_low, t + 0.05), 0.08, 0.62), global::INK, 12.0));
}
one.add(moon::sketch(moon::across(one_top, one_low, 0.0), global::INK, 3.4));
for t in moon::evenly(40, 0.0, 1.0, 0.9) { one.add(moon::sketch(moon::part(moon::across(one_top, one_low, t), random() * 0.3, 0.40 + 0.22 * random()), global::INK, 1.5 + 1.5 * random())); }
for t in moon::evenly(22, 0.02, 1.0, 0.9) { let a = 0.6 + random() * 0.3; one.add(moon::sketch(moon::part(moon::across(one_top, one_low, t), a, a + 0.08 + 0.14 * random()), moon::CLAY, 1.8)); }

seed(150);
one.add(moon::sketch(hood.call(0.0), global::INK, 4.6));
one.add(moon::sketch(hood.call(1.0), global::INK, 6.0));
for t in [0.17, 0.42, 0.68] {
	one.add(moon::scrub(moon::part(hood.call(t), 0.25, 0.9), global::INK, 10.5));
	one.add(moon::strandy(moon::part(hood.call(t + 0.1), 0.15, 0.88), global::INK, 10.0));
}
for t in moon::evenly(17, 0.12, 1.0, 0.9) { one.add(moon::sketch(moon::part(hood.call(t), 0.5 * random(), 0.94 - 0.4 * random()), global::INK, 1.3 + 1.5 * random())); }
// Its border, in gold thread.
for q in moon::part(hood.call(0.055), 0.17, 1.0).points_along(38) {
	let n = vec2(0.0, 1.0).rotated(q.angle);
	one.add(moon::sketch(new_curve([q.position - n * 9.0, q.position + vec2(3.0, 0.0).rotated(q.angle), q.position + n * 9.0]), "#e0a83c", 3.0));
}
one.add(moon::sketch(moon::part(hood.call(0.105), 0.17, 1.0), "#e0a83c", 2.6));

seed(160);
one.add(moon::features(ONE_AT, ONE_K, -0.17));
// Her horns, and what she wears across her brow.
let horns = []; for j in 0..=16 { let a = PI() / 2.0 - 0.17 - 2.15 + 4.3 * j / 16.0; horns.push(m + vec2(a.cos(), a.sin()) * mr * 1.13); }
one.add(moon::gilded(horns, |t| 1.0 + 38.0 * (t * PI()).sin() ** 1.4));
let brow = [one_f(-0.312, -0.33), one_f(-0.12, -0.352), one_f(0.10, -0.335), one_f(0.355, -0.225)];
one.add(moon::gilded(brow, 17.0));
for q in new_curve(brow).points_along(12) {
	let l = 10.0 + 9.0 * random();
	one.add(moon::sketch(new_line(q.position + vec2(0.0, 9.0), q.position + vec2(0.0, 9.0 + l)), global::INK, 1.4));
	one.add(new_circle(q.position + vec2(0.0, 13.0 + l), 6.0).flood(#{ color: "#e3a93a" }));
	one.add(moon::sketch(new_circle(q.position + vec2(0.7, 13.0 + l), 6.2), global::INK, 1.3));
}

// Where it was all felt for first.
seed(165);
one.add(moon::found(one_f(0.03, -0.02), ONE_K * 0.37, ONE_K * 0.53, -0.17));
one.add(moon::found(m, mr * 1.02, mr * 1.02, 0.0));
// The lamp bearers, last of them whoever this is.
seed(170);
let edge = moon::across(one_top, one_low, 0.0);
for (t, i) in [0.95, 0.875, 0.80, 0.73, 0.655] { one.add(moon::walker(edge.point_at(edge.length() * t).position + vec2(0.0, 6.0), 92.0 + 4.0 * i, -1.0, if i == 4 { moon::RED } else { moon::TEAL }, true)); }

// What they walked, over three ridges.
seed(180);
let said = story::walked();
for (w, i) in said {
	let x = 62.0 + i * 33.5;
	let ridge = moon::across(one_top, one_low, [0.31, 0.53, 0.76][w[1]]);
	one.add(moon::cut_letter(w[0], vec2(x, moon::height_at(ridge, x)), 64.0, if i < 15 { global::INK } else { "#f6e7bd" }));
}

// What's written.
seed(190);
let title = otm::hand(otm::capitals(), 118.0, moon::bristles(global::INK, 5.4), 0.92, 0.2);
title.paragraph = new_paragraph_style(#{ line_height: 0.92 });
one.add(write_block("THE MOON'S OWN COUNTRY", vec2(84.0, 170.0), 470.0, title).canvas.commit_to_editor("one.title"));
one.add(write_block(story::HEM, vec2(84.0, 640.0), 520.0, bees::hand(46.0, 0.98, 0.0)).canvas.commit_to_editor("one.hem"));
one.add(moon::moons(3, vec2(1180.0, 1760.0), 25.0).commit_to_editor("one.moons"));
one.add(write_line("read it as they walked", vec2(850.0, 1846.0), aside(42.0)).commit_to_editor("one.aside"));
journal_entry.add(leaf("moons_own_country_1", one, 9700));

// ======== two: the city that walks ========

let two = new_canvas();
seed(210);
{
	// The day going down behind it.
	for (y, i) in [1120, 1210, 1300, 1385, 1450] { two.add(moon::line([[-80.0 + 260.0 * random(), y + 12], [600, y - 24], [1000, y + 4], [1480 - (300.0 * random()).to_int(), y - 14]]), moon::wash([moon::SAND, moon::SAND, moon::CLAY, moon::CLAY, moon::PLUM][i], 19.0 + i * 2.0)); }
	let sun = vec2(815.0, 640.0);
	let sr = 335.0;
	two.add(new_circle(sun, sr * 0.80).flood(#{ color: moon::RED }, #{ ragged: 4.0 }));
	for (k, i) in [0.40, 0.66, 0.84, 0.91] { let ring = []; for j in 0..=22 { let a = 1.9 + i * 0.8 + j * PI() * 2.15 / 22.0; ring.push(sun + vec2(a.cos(), a.sin()) * (sr * (k + 0.012 * random()))); } two.add(moon::scrub(new_curve(ring), if i == 3 { "#d4472a" } else { moon::RED }, 27.0)); }
	for i in 0..7 { let r = sr * (1.10 + i * 0.065); let a = 5.5 + random() * 0.35; let l = 0.9 + random() * 0.8; let ring = []; for j in 0..=12 { let b = a + l * j / 12.0; ring.push(sun + vec2(b.cos(), b.sin()) * r); } two.add(moon::sketch(new_curve(ring), if i % 2 == 0 { moon::RED } else { moon::SAND }, 3.0 - i * 0.25)); }
}
seed(220);
{
	// The sand it crosses.
	let far = [[-60, 1500], [300, 1470], [700, 1512], [1080, 1476], [1460, 1500]];
	let by = [[-60, 1960], [300, 1930], [700, 1950], [1080, 1900], [1460, 1930]];
	two.add(moon::laid(moon::shape([[-60, 1500], [300, 1470], [700, 1512], [1080, 1476], [1460, 1500], [1460, 1960], [-60, 1960]], [5, 6]), new_gradient(["#b06a4a", "#dba258", "#e6b970"], #{ vertical: true })));
	for (t, i) in [0.0, 0.16, 0.36, 0.62, 0.86] {
		two.add(moon::sketch(moon::across(far, by, t), global::INK, 2.6 + i * 0.9));
		two.add(moon::scrub(moon::part(moon::across(far, by, t + 0.03), 0.1 * i, 0.5 + 0.1 * i), moon::PLUM, 4.0 + i * 2.2));
	}
	for t in moon::evenly(40, 0.0, 1.0, 0.9) { let a = random() * 0.8; two.add(moon::sketch(moon::part(moon::across(far, by, t), a, a + 0.12 + 0.2 * random()), if random() < 0.5 { global::INK } else { moon::CLAY }, 1.2 + 1.8 * t)); }
}
seed(230);
two.add(moon::leg([[610, 1010], [575, 1250], [650, 1470], [612, 1700]], 0.86, "#8d4a43"));
two.add(moon::leg([[950, 1010], [1012, 1240], [935, 1470], [985, 1690]], 0.86, "#8d4a43"));
seed(240);
{
	// The city, back to front.
	let set = |list, wall, roof, k| { for d in list { two.add(moon::tower(vec2(d[0], 790.0), 790.0 - d[1], d[2] * 1.0, wall, roof, global::INK, k)); } };
	for (d, i) in [[640, 486, 0.9], [900, 452, 1.2], [1010, 520, 0.8]] {
		let p = vec2(d[0], d[1] - 78.0);
		for j in 0..3 { two.add(moon::scrub(new_curve([p + vec2(0.0, j * 8.0), p + vec2(60.0 * d[2], -14.0 + j * 12.0), p + vec2(118.0 * d[2], 8.0 + j * 8.0), p + vec2(190.0 * d[2], -10.0 + j * 14.0)]), moon::RED, 3.4 - j * 0.7)); }
	}
	set.call([[640, 500, 26], [716, 490, 28], [900, 470, 32], [1010, 545, 26]], "#c98f62", "#41605f", 2.0);
	set.call([[590, 610, 27], [668, 560, 32], [806, 440, 44], [962, 530, 34], [1050, 640, 22]], "#e4bd80", moon::TEAL, 2.4);
	set.call([[620, 680, 24], [738, 600, 38], [872, 590, 40], [1004, 670, 28]], "#f2dba6", moon::GOLD, 2.8);
	set.call([[566, 726, 17], [684, 700, 24], [802, 690, 30], [936, 700, 24], [1062, 730, 16]], "#e4bd80", moon::CLAY, 2.4);
}
seed(250);
{
	// Its neck, and its head with a lamp to go by.
	two.add(moon::limb([[600, 930], [430, 930], [318, 830], [292, 700], [318, 590]], [215.0, 150.0, 92.0, 66.0, 56.0], "#a5563f"));
	for i in 0..30 { let t = i / 29.0; let q = moon::line([[540, 1010], [400, 985], [285, 870], [258, 740], [286, 610]]).points_along(30)[i].position; two.add(moon::hair([q, q + vec2(-10.0, 34.0 + 30.0 * (1.0 - t)), q + vec2(4.0 - 16.0 * random(), 70.0 + 62.0 * (1.0 - t))], if i % 3 == 0 { moon::CLAY } else { global::INK }, 4.4)); }
	two.add(moon::beast_head("#a5563f", moon::CLAY, false));
	two.add(new_circle(vec2(150.0, 800.0), 64.0).flood(#{ color: "rgba(240, 186, 70, 0.5)" }, #{ soft: 40.0 }));
	two.add(moon::sketch(moon::line([[176, 682], [156, 716], [150, 762]]), global::INK, 2.6));
	two.add(moon::lamp(vec2(150.0, 800.0), 34.0));
}
seed(255);
two.add(moon::leg([[545, 1000], [450, 1250], [490, 1500], [408, 1790]], 1.0, "#a5563f"));
two.add(moon::leg([[1060, 980], [1140, 1230], [1062, 1500], [1128, 1800]], 1.0, "#a5563f"));
seed(260);
{
	let body = moon::shape([[470, 850], [540, 790], [660, 772], [810, 766], [970, 772], [1080, 812], [1130, 920], [1096, 1050], [960, 1112], [780, 1126], [600, 1100], [492, 1010]], []);
	two.add(moon::coloured(body, new_gradient(["#c2683f", "#a14e3c", "#6e3547"], #{ vertical: true })));
	two.add(moon::shade(body, vec2(-90.0, -110.0), 10.0, 1.1, global::INK)); two.add(moon::shade(body, vec2(-34.0, -46.0), 8.0, 0.35, global::INK));
	two.add(moon::sketch(body, global::INK, 5.0));
	// Hair, hanging off its belly and its flank.
	let under = moon::line([[492, 1000], [600, 1090], [780, 1118], [960, 1104], [1096, 1044], [1128, 930]]);
	for (q, i) in under.points_along(64) { let l = 60.0 + 80.0 * random(); two.add(moon::hair([q.position - vec2(0.0, 50.0 * random()), q.position + vec2(-6.0, l * 0.5), q.position + vec2(-20.0 + 18.0 * random(), l)], [global::INK, moon::PLUM, moon::CLAY, global::INK][i % 4], 5.0 + 3.0 * random())); }
	for i in 0..26 { let a = vec2(990.0 + 125.0 * random(), 800.0 + 190.0 * random()); two.add(moon::sketch(new_curve([a, a + vec2(14.0, 34.0), a + vec2(10.0, 76.0)]), global::INK, 1.8 + 1.6 * random())); }
	for i in 0..18 { let a = vec2(500.0 + 70.0 * random(), 830.0 + 190.0 * random()); two.add(moon::sketch(new_curve([a, a + vec2(-8.0, 30.0), a + vec2(6.0, 66.0)]), global::INK, 1.8 + 1.6 * random())); }
	two.add(moon::sketch(moon::line([[1118, 850], [1176, 880], [1196, 980], [1172, 1100]]), global::INK, 6.0));
	for i in 0..7 { two.add(moon::hair(moon::vecs([[1174, 1092], [1184 - i * 7, 1140], [1200 - i * 12, 1196]]), global::INK, 5.0)); }
}
seed(265);
two.add(moon::found(vec2(800.0, 945.0), 338.0, 188.0, 0.03));
two.add(moon::found(vec2(248.0, 598.0), 112.0, 72.0, -0.55));
for j in [[575, 1250, 40], [650, 1470, 32], [1012, 1240, 40], [935, 1470, 32], [450, 1250, 46], [490, 1500, 36], [1140, 1230, 46], [1062, 1500, 36]] { two.add(moon::found(vec2(j[0], j[1]), j[2] * 1.0, j[2] * 1.0, 0.4)); }
seed(270);
{
	// The cloth, and its going sewn on it.
	let c = |u, v| vec2(612.0 + 364.0 * u + 10.0 * (v * 5.0).sin() * (1.0 - u), 772.0 + 390.0 * v + 14.0 * (u * PI()).sin());
	let edge = []; for i in 0..=10 { edge.push(c.call(i / 10.0, 0.0)); } for i in 1..=10 { edge.push(c.call(1.0, i / 10.0)); } for i in 1..=10 { edge.push(c.call(1.0 - i / 10.0, 1.0)); } for i in 1..10 { edge.push(c.call(0.0, 1.0 - i / 10.0)); }
	let cloth = new_polyline(edge, #{ closed: true });
	for i in 0..=30 { let p = c.call(i / 30.0, 1.0); two.add(moon::sketch(new_curve([p, p + vec2(3.0, 20.0), p + vec2(-3.0 + 6.0 * random(), 40.0 + 8.0 * random())]), if i % 2 == 0 { "#e0a83c" } else { moon::RED }, 4.0)); }
	two.add(cloth.flood(#{ color: moon::NIGHT }));
	two.add(moon::gilded(edge.extract(0..=20), 9.0)); two.add(moon::gilded(edge.extract(20..=39) + [edge[0]], 9.0));
	let rows = story::cloth();
	for r in 0..5 { for k in 0..5 {
		let u = |x| 0.045 + 0.182 * (k + x); let v = |y| 0.045 + 0.182 * (r + y);
		let box = [c.call(u.call(0.05), v.call(0.05)), c.call(u.call(0.95), v.call(0.05)), c.call(u.call(0.95), v.call(0.95)), c.call(u.call(0.05), v.call(0.95))];
		if (r + k) % 2 == 0 { two.add(new_polyline(box, #{ closed: true }).flood(#{ color: "#0f3f45" }, #{ ragged: 1.0 })); }
		for i in 0..4 { two.add(new_tube([box[i], box[(i + 1) % 4]], 1.8).flood(#{ color: "#2c8a84" })); }
		two.add(moon::cut_letter(rows[r][k], c.call(u.call(0.5), v.call(0.5)), 54.0, "#f3e2b4"));
		if story::STEPS[r][k] == 0 { two.add(new_circle(c.call(u.call(0.5), v.call(0.5)), 30.0).flood(#{ color: "rgba(0,0,0,0)" })); two.add(new_tube(new_circle(c.call(u.call(0.5), v.call(0.5)), 31.0), 4.0).flood(#{ color: "#e3a93a" })); }
	} }
}
seed(280);
for (x, i) in [205, 262, 330] { two.add(moon::walker(vec2(x, 1842.0 - i * 5.0), 74.0, 1.0, if i == 2 { moon::RED } else { moon::TEAL }, i != 1)); }
two.add(write_block(story::CITY, vec2(84.0, 112.0), 1230.0, bees::hand(44.0, 0.98, 0.0)).canvas.commit_to_editor("two.city"));
two.add(moon::moons(5, vec2(690.0, 1846.0), 20.0).commit_to_editor("two.moons"));
two.add(write_block("it starts on the ringed one", vec2(84.0, 1090.0), 250.0, aside(46.0)).canvas.commit_to_editor("two.aside"));
journal_entry.add(leaf("moons_own_country_2", two, 9701));

// ======== three: the draught ========

let three = new_canvas();
seed(310);
{
	// The pedlar, holding their coat open on what they sell.
	let flip = |list, side| if side < 0.0 { list } else { list.map(|p| [1180 - p[0], p[1]]) };
	for side in [-1.0, 1.0] {
		let flap = moon::shape(flip.call([[522, 740], [410, 800], [262, 952], [196, 1190], [146, 1480], [112, 1716], [268, 1776], [446, 1764], [462, 1400], [490, 1040]], side), [0, 2, 5, 7]);
		three.add(moon::coloured(flap, new_gradient([moon::NIGHT, "#0b2630", "#14585b"], #{ vertical: true })));
		for i in 0..46 {
			let v = random(); let u = random();
			let p = vec2(300.0 - 150.0 * v + (180.0 + 130.0 * v) * u, 1010.0 + 690.0 * v);
			if side > 0.0 { p.x = 1180.0 - p.x; }
			let r = 1.2 + 2.4 * random() ** 3;
			three.add(new_circle(p, r).flood(#{ color: "#dff1df" }));
			if i % 11 == 0 { for d in [vec2(13.0, 0.0), vec2(0.0, 17.0)] { three.add(new_tube([p - d, p, p + d], [0.3, 2.6, 0.3]).flood(#{ color: "#dff1df" })); } }
		}
		let near = flip.call([[262, 965], [206, 1190], [156, 1480], [122, 1710]], side); let by = flip.call([[510, 760], [484, 1050], [458, 1400], [440, 1760]], side);
		for t in [0.16, 0.36, 0.56, 0.78] { three.add(moon::scrub(moon::part(moon::across(near, by, t), 0.12, 0.98), global::INK, 9.0)); three.add(new_tube(moon::part(moon::across(near, by, t - 0.035), 0.2, 0.96), |u| 0.6 + 3.4 * (u * PI()).sin()).flood(#{ color: "#2a8783" })); }
		three.add(moon::sketch(flap, global::INK, 5.4));
		three.add(moon::shade(flap, vec2(-70.0 * side, -60.0), 13.0, 0.8 * side, global::INK));
		three.add(moon::gilded(moon::vecs(flip.call([[262, 968], [198, 1190], [148, 1480], [114, 1706]], side)), 11.0));
	}
	// What's between, and a sash on it.
	let robe = moon::shape([[530, 730], [492, 1000], [462, 1400], [440, 1800], [590, 1822], [740, 1800], [718, 1400], [688, 1000], [650, 730]], [0, 3, 5, 8]);
	three.add(moon::coloured(robe, new_gradient(["#d98a4a", moon::CLAY, "#6d2f35"], #{ vertical: true })));
	three.add(moon::shade(robe, vec2(-120.0, -40.0), 11.0, 0.75, global::INK));
	for (t, i) in [0.12, 0.30, 0.52, 0.74, 0.90] { three.add(moon::scrub(moon::part(moon::across([[540, 740], [496, 1080], [470, 1420], [448, 1800]], [[640, 740], [684, 1080], [710, 1420], [734, 1800]], t), 0.04 * i, 0.98), global::INK, 6.0 + 2.5 * (i % 3))); }
	for t in moon::evenly(12, 0.0, 1.0, 0.9) { three.add(moon::sketch(moon::part(moon::across([[540, 740], [496, 1080], [470, 1420], [448, 1800]], [[640, 740], [684, 1080], [710, 1420], [734, 1800]], t), 0.5 * random(), 0.6 + 0.4 * random()), if random() < 0.4 { "#e8a85c" } else { global::INK }, 1.6 + 1.6 * random())); }
	three.add(moon::sketch(robe, global::INK, 4.4));
	for i in 0..4 { three.add(moon::scrub(moon::line([[496 - i, 1056 + i * 15], [590, 1078 + i * 15], [684 + i, 1052 + i * 15]]), if i % 2 == 0 { moon::RED } else { "#8c1f2a" }, 8.0)); }
	for x in [566, 590, 612] { three.add(moon::scrub(moon::line([[588, 1110], [x - 6, 1220], [x + 4, 1330 + (x % 7) * 6]]), moon::RED, 8.0)); }
	for y in [1048, 1112] { three.add(moon::sketch(moon::line([[494, y], [590, y + 22], [686, y - 2]]), global::INK, 3.2)); }
	// Arms out, and hands on the edge of it.
	for side in [-1.0, 1.0] {
		three.add(moon::limb(flip.call([[520, 790], [450, 812], [360, 872], [286, 940]], side), [104.0, 112.0, 96.0, 78.0], "#c2683f"));
		three.add(moon::gilded(moon::vecs(flip.call([[312, 906], [296, 938], [306, 978]], side)), 16.0));
		let hand = moon::shape(flip.call([[300, 926], [262, 922], [228, 940], [214, 968], [226, 1000], [262, 1006], [302, 986]], side), []);
		three.add(moon::coloured(hand, "#e9c48e")); three.add(moon::sketch(hand, global::INK, 3.4));
		for i in 0..4 { three.add(moon::sketch(moon::line(flip.call([[222 + i * 17, 954 + (i - 2).abs() * 3], [226 + i * 17, 976], [220 + i * 17, 1000 - (i - 1).abs() * 3]], side)), global::INK, 2.6)); }
		three.add(moon::scrub(moon::line(flip.call([[296, 936], [262, 946], [240, 962]], side)), moon::CLAY, 3.0));
	}
	// The hood, and nobody in it but what's looking.
	let hood = moon::shape([[446, 770], [440, 650], [470, 540], [540, 462], [636, 420], [730, 426], [796, 478], [812, 548], [768, 508], [716, 508], [724, 580], [742, 670], [734, 770], [590, 822]], [7]);
	three.add(moon::coloured(hood, new_gradient(["#d98a4a", moon::CLAY], #{ vertical: true })));
	three.add(moon::shade(hood, vec2(-60.0, -70.0), 9.0, 0.9, global::INK));
	let dark = moon::shape([[590, 556], [528, 590], [502, 660], [520, 730], [590, 776], [660, 730], [678, 660], [652, 590]], []);
	three.add(dark.flood(#{ color: moon::NIGHT }));
	three.add(moon::scrub(dark, global::INK, 6.0));
	for (d, i) in [[[498, 600], [540, 520], [640, 462], [740, 462]], [[566, 552], [640, 500], [720, 476], [780, 500]], [[474, 690], [470, 610], [512, 520], [600, 460]], [[660, 584], [690, 530], [722, 500]]] { three.add(moon::scrub(moon::line(d), global::INK, [8.0, 5.0, 9.0, 5.0][i])); }
	for i in 0..9 { let t = i / 8.0; three.add(moon::sketch(moon::line([[500 + (t * 170.0).to_int(), 790 - ((t - 0.5).abs() * 60.0).to_int()], [492 + (t * 190.0).to_int(), 806], [470 + (t * 236.0).to_int(), 812 + (14.0 * random()).to_int()]]), global::INK, 2.6)); }
	three.add(moon::sketch(hood, global::INK, 5.4));
	three.add(moon::gilded(moon::vecs([[590, 552], [524, 588], [496, 660], [516, 736], [590, 784], [664, 736], [684, 660], [656, 588], [592, 552]]), 7.0));
	for x in [552, 628] { three.add(moon::shape([[x - 21, 652], [x, 638], [x + 21, 650], [x, 664]], [0, 2]).flood(#{ color: moon::PALE })); three.add(new_ellipse(vec2(x * 1.0, 651.0), 4.0, 10.0).flood(#{ color: moon::NIGHT })); }
	three.add(new_tube(moon::vecs([[550, 716], [590, 730], [634, 712]]), |t| 0.5 + 5.0 * (t * PI()).sin()).flood(#{ color: moon::PALE }));
}
seed(320);
{
	// What it sells.
	let at = [[330, 1216], [850, 1216], [278, 1548], [902, 1548]];
	let filled = [["#fff6da", "#d9d2bb"], ["#9fb3b6", "#48616a"], ["#53c3a2", "#0c5a4c"], ["#e4553c", "#7b1520"]];
	for (a, i) in at { three.add(moon::phial(vec2(a[0], a[1]), 62.0, filled[i], ["milk", "smoke", "adder", "rose"][i])); }
}
seed(325);
three.add(moon::found(vec2(590.0, 640.0), 146.0, 196.0, 0.0));
for l in [[[600, 380], [340, 1040], [84, 1740]], [[580, 380], [840, 1040], [1096, 1740]], [[70, 1770], [590, 1800], [1110, 1770]], [[590, 360], [592, 1100], [590, 1850]]] { three.add(moon::pencil(moon::line(l))); }
seed(330);
{
	// The measuring glass, a rung to a letter, and what's been at it.
	let x0 = 1112.0; let x1 = 1258.0; let y0 = 1748.0; let step = 59.0;
	let glass = new_polyline([vec2(x0, 200.0), vec2(x0 + 4.0, y0), vec2(x0 + 30.0, y0 + 34.0), vec2(x1 - 30.0, y0 + 34.0), vec2(x1 - 4.0, y0), vec2(x1, 200.0)]);
	let fill = |from, to, c| { let a = y0 - from * step; let b = y0 - to * step; three.add(moon::coloured(new_polyline([vec2(x0 + 6.0, b), vec2((x0 + x1) / 2.0, b + 7.0), vec2(x1 - 6.0, b), vec2(x1 - 6.0, a), vec2(x0 + 6.0, a)], #{ closed: true }), c)); };
	fill.call(-0.4, 3.0, "#8c1f2a"); fill.call(3.0, 7.0, "#1e8a72"); fill.call(7.0, 12.0, "#6f8b92"); fill.call(12.0, 14.6, "#f3e6c0");
	three.add(new_tube(new_line(vec2(x0 + 24.0, 980.0), vec2(x0 + 26.0, 1690.0)), |t| 1.0 + 8.0 * (t * PI()).sin()).flood(#{ color: "rgba(255, 250, 230, 0.55)" }));
	three.add(moon::serpent([[1206, 1764], [1150, 1660], [1204, 1500], [1158, 1320], [1206, 1140], [1160, 950], [1200, 760], [1172, 560], [1194, 380], [1160, 210], [1090, 128], [1010, 142]], [6.0, 24.0, 36.0, 42.0, 46.0, 46.0, 44.0, 40.0, 36.0, 32.0, 28.0, 32.0]));
	three.add(moon::sketch(glass, global::INK, 5.0));
	three.add(moon::sketch(glass.translated(vec2(5.0, -2.0)), moon::TEAL, 2.2));
	three.add(moon::sketch(moon::shape([[x0 - 14, 200], [1185, 182], [x1 + 14, 200], [1185, 220]], [0, 2]), global::INK, 4.0));
	three.add(moon::scrub(moon::line([[x0 - 40, y0 + 62], [1185, y0 + 34], [x1 + 40, y0 + 62]]), global::INK, 12.0));
	for i in 0..26 {
		let y = y0 - (i + 0.5) * step + step * 0.5;
		let long = if i % 5 == 4 { 62.0 } else { 40.0 };
		three.add(moon::sketch(new_curve([vec2(x1 - long, y + 2.0), vec2(x1 - long / 2.0, y), vec2(x1 + 6.0, y - 1.0)]), global::INK, 3.4));
		three.add(moon::cut_letter("ABCDEFGHIJKLMNOPQRSTUVWXYZ"[i], vec2(x1 + 44.0, y), 54.0, if i % 5 == 4 { moon::RED } else { global::INK }));
	}
}
seed(340);
three.add(write_block(markdown(story::DRAUGHT), vec2(84.0, 128.0), 860.0, bees::hand(46.0, 0.98, 0.0)).canvas.commit_to_editor("three.draught"));
let three_spots = [[84, 490, 300], [836, 490, 270], [886, 690, 220], [84, 650, 290]];
for (said, i) in story::STRENGTHS { let a = three_spots[i]; three.add(write_block(said, vec2(a[0], a[1]), a[2] * 1.0, aside(45.0)).canvas.commit_to_editor(`three.says.${i}`)); }
three.add(moon::moons(1, vec2(88.0, 1830.0), 24.0).commit_to_editor("three.moons"));
journal_entry.add(leaf("moons_own_country_3", three, 9702));

// ======== four: the lamps ========

let four = new_canvas();
seed(410);
// The dark, brushed down the page and let run dry.
four.add(new_polyline(moon::vecs([[-40, -40], [1440, -40], [1440, 560], [-40, 560]]), #{ closed: true }).flood(#{ color: moon::NIGHT }, #{ ragged: 6.0 }));
for i in 0..17 { let x = -20.0 + i * 90.0; let l = 760.0 + 330.0 * random(); four.add(new_curve([vec2(x, -60.0), vec2(x + 14.0 * random(), l * 0.5), vec2(x - 10.0 + 20.0 * random(), l)]), new_style(new_brush_style(if i % 5 == 3 { "#0d2b38" } else { moon::NIGHT }, "Flying White", #{ brush_size: 38.0, min_pressure: 0.05, max_pressure: 0.75, pressure_profile: "taper" }), new_handwriting_style(#{ stroke_warp: 2.0, stroke_warp_length: 120.0 }))); }
four.add(new_polyline(moon::vecs([[-40, -40], [1440, -40], [1440, 610], [-40, 610]]), #{ closed: true }).hatch(17.0, #{ angle: -1.05, roughness: 60.0, bow: 14.0 }), new_style(moon::scratch("#10303b", 1.7), moon::again(2, 9.0)));
for i in 0..11 { let x = 40.0 + i * 134.0; four.add(new_tube([vec2(x, 0.0), vec2(x + 8.0, 330.0), vec2(x - 6.0, 560.0 + 260.0 * random())], |t| 0.4 + 5.0 * (t * PI()).sin()).flood(#{ color: "#175257" })); }
seed(420);
{
	let hung = story::hung();
	for (rank, i) in story::CORDS {
		let x = 160.0 + i * 216.0;
		let y = 196.0 + rank * 116.0;
		four.add(new_tube([vec2(x + 5.0, -20.0), vec2(x - 3.0, y * 0.5), vec2(x, y - 116.0)], 5.0).flood(#{ color: "#dcae52" }));
		four.add(new_circle(vec2(x, y), 150.0).flood(#{ color: "rgba(243, 176, 66, 0.42)" }, #{ soft: 85.0 }));
		four.add(moon::eyed_lamp(vec2(x, y), 84.0, [1.0, 0.5, -0.4, 0.4, -0.5, -1.0][i]));
		let tag = [vec2(x, y + 104.0), vec2(x + 7.0, y + 210.0), vec2(x - 5.0, y + 320.0), vec2(x + 5.0, y + 396.0)];
		let strip = new_tube(tag, 72.0);
		four.add(moon::coloured(strip, "#f0dcae"));
		four.add(moon::scrub(moon::part(new_curve(tag).translated(vec2(27.0, 0.0)), 0.05, 0.95), moon::CLAY, 4.0));
		four.add(moon::sketch(strip, global::INK, 3.0));
		for k in 0..7 { four.add(moon::sketch(moon::line([[(x - 28.0 + k * 9.5), y + 396.0], [(x - 28.0 + k * 9.5) + 4.0, y + 412.0], [(x - 30.0 + k * 10.5), y + 432.0]]), moon::RED, 3.0)); }
		for r in 0..4 { four.add(moon::cut_letter(hung[i][r], vec2(x, y + 146.0 + r * 70.0), 70.0, global::INK)); }
	}
}
seed(430);
for m in [[262, 470, 34, 0.5], [566, 170, 26, -0.6], [905, 150, 30, 0.3], [1165, 640, 30, -0.4], [700, 690, 24, 0.9]] { four.add(moon::moth(vec2(m[0], m[1]), m[2] * 1.0, m[3])); }
seed(440);
{
	// Everyone who came for an hour, looking up.
	for (d, i) in [[60, 1720, 128], [1330, 1700, 136], [330, 1748, 118], [1080, 1742, 122], [700, 1735, 126], [190, 1832, 140], [510, 1836, 136], [900, 1832, 142], [1220, 1836, 136]] {
		four.add(moon::sitter(vec2(d[0], d[1]), d[2] * 1.0, [moon::TEAL, moon::CLAY, moon::PLUM, moon::SAND, moon::RED, moon::PLUM, moon::TEAL, moon::CLAY, moon::PLUM][i]));
	}
}
four.add(write_block(story::LAMPS, vec2(84.0, 1306.0), 1230.0, bees::hand(47.0, 0.98, 0.0)).canvas.commit_to_editor("four.lamps"));
four.add(write_line(markdown("~~Osk~~  ~~Vey~~  ~~Marrow~~  ~~the twins~~  me"), vec2(110.0, 1560.0), bees::hand(56.0, 1.0, 0.3)).commit_to_editor("four.guests"));
four.add(write_line("shortest cord first, then across", vec2(84.0, 1206.0), aside(42.0)).commit_to_editor("four.aside"));
four.add(moon::moons(4, vec2(1120.0, 1500.0), 20.0).commit_to_editor("four.moons"));
journal_entry.add(leaf("moons_own_country_4", four, 9703));

// ======== five: the shedding ========

let five = new_canvas();
const FIVE_X = 700.0;
fn five_p(side, x, y) { vec2(global::FIVE_X + side * x, y * 1.0) }
seed(510);
for i in 0..7 { let r = [474.0, 502.0, 612.0, 638.0, 662.0, 684.0, 704.0][i]; let a = 3.5 + 0.5 * random(); let ring = []; for j in 0..=14 { let b = a + (1.5 + random() * 0.06) * j / 14.0; ring.push(vec2(700.0, 720.0) + vec2(b.cos(), b.sin()) * r); } five.add(moon::sketch(new_curve(ring), [moon::RED, moon::SAND, moon::CLAY][i % 3], 3.6 - i * 0.3)); }
for l in [[[330, 700], [520, 420], [880, 420], [1070, 700]], [[250, 860], [420, 520], [980, 520], [1150, 860]]] { five.add(moon::line(l), moon::wash(moon::SAND, 40.0)); }
seed(520);
for side in [-1.0, 1.0] {
	let q = |x, y| five_p(side, x, y);
	let tips = [[650, 560], [640, 905], [470, 1150], [262, 1250], [58, 1200]];
	let rim = [q.call(50, 640), q.call(120, 560), q.call(205, 500), q.call(270, 440), q.call(330, 392), q.call(480, 440), q.call(650, 560)];
	let edge = new_curve(rim).points_along(30).map(|a| a.position);
	for (sag, i) in [[575, 742], [520, 975], [352, 1130], [150, 1150]] { for a in new_curve([q.call(tips[i][0], tips[i][1]), q.call(sag[0], sag[1]), q.call(tips[i + 1][0], tips[i + 1][1])]).points_along(14) { edge.push(a.position); } }
	let skin = new_polyline(edge, #{ closed: true });
	five.add(moon::coloured(skin, new_gradient(["#1a6f70", "#0c2f3b", moon::NIGHT], #{ center: q.call(330, 420), radius: 900.0 })));
	// Its skin, drawn tight between the fingers.
	let bones = [[[330, 392], [500, 470], [650, 560]], [[330, 392], [520, 640], [640, 905]], [[330, 392], [446, 760], [470, 1150]], [[330, 392], [322, 800], [262, 1250]], [[50, 660], [66, 900], [58, 1200]]];
	for i in 0..4 { for t in moon::evenly(9, 0.05, 0.95, 0.7) {
		let l = moon::across(bones[i].map(|b| [five_p(side, b[0], b[1]).x, b[1]]), bones[i + 1].map(|b| [five_p(side, b[0], b[1]).x, b[1]]), t);
		let a = 0.12 + 0.3 * random();
		if random() < 0.5 { five.add(moon::scrub(moon::part(l, a, a + 0.2 + 0.3 * random()), global::INK, 5.0)); } else { five.add(new_tube(moon::part(l, 0.62 + 0.2 * random(), 0.93), |u| 0.4 + 2.6 * (u * PI()).sin()).flood(#{ color: "#2f8f8a" })); }
	} }
	for (b, i) in bones { if i < 4 {
		let line = b.map(|p| q.call(p[0], p[1]));
		five.add(new_tube(line, [17.0, 12.0, 3.0]).flood(#{ color: "#c2683f" }));
		five.add(moon::sketch(new_tube(line, [19.0, 14.0, 3.0]), global::INK, 3.0));
	} }
	five.add(moon::sketch(skin, global::INK, 5.0));
	let arm = [q.call(40, 660), q.call(120, 575), q.call(205, 512), q.call(330, 396)];
	five.add(moon::coloured(new_tube(arm, [62.0, 48.0, 34.0, 24.0]), "#a5563f"));
	five.add(moon::scrub(new_curve(arm).translated(vec2(0.0, 11.0)), global::INK, 6.0));
	five.add(moon::sketch(new_tube(arm, [62.0, 48.0, 34.0, 24.0]), global::INK, 4.0));
	five.add(moon::gilded([q.call(330, 392), q.call(334, 350), q.call(308, 316)], |t| 17.0 * (1.0 - t) + 1.0));
	for t in [0.30, 0.38, 0.72] { let c = new_curve(arm).point_at(new_curve(arm).length() * t); let n = vec2(0.0, 1.0).rotated(c.angle); five.add(moon::gilded([c.position - n * 25.0, c.position, c.position + n * 25.0], 8.0)); }
	// Half of what's said, on either.
	let at = [[184, 890], [362, 985], [512, 850], [548, 650]];
	for (h, i) in story::HALVES {
		for stroke in if side < 0.0 { h.left } else { h.right } {
			let line = stroke.map(|p| q.call(at[i][0] + (p[0] - 0.5) * 82.0, at[i][1] + (p[1] - 1.0) * 66.0));
			five.add(new_tube(if line.len() > 2 { new_curve(line) } else { new_line(line[0], line[1]) }, 13.0, #{ caps: "round" }).flood(#{ color: "#f4d27a" }));
		}
	}
}
seed(530);
{
	// Who it is now: ears first.
	let robe = moon::shape([[640, 660], [612, 860], [590, 1120], [540, 1430], [700, 1470], [860, 1430], [810, 1120], [788, 860], [760, 660]], [3, 5]);
	five.add(moon::sketch(robe, global::INK, 5.0));
	five.add(moon::coloured(robe, new_gradient(["#7c2a2a", moon::RED, "#6d1f33"], #{ vertical: true })));
	five.add(moon::shade(robe, vec2(-90.0, -30.0), 10.0, 0.7, global::INK));
	for (t, i) in [0.08, 0.26, 0.44, 0.62, 0.80, 0.94] { five.add(moon::scrub(moon::part(moon::across([[646, 700], [612, 960], [584, 1200], [536, 1450]], [[754, 700], [788, 960], [816, 1200], [864, 1450]], t), 0.1 * random(), 1.0), global::INK, 6.0 + 3.0 * (i % 2))); }
	for t in moon::evenly(14, 0.0, 1.0, 0.9) { five.add(moon::sketch(moon::part(moon::across([[646, 700], [612, 960], [584, 1200], [530, 1490]], [[754, 700], [788, 960], [816, 1200], [870, 1490]], t), 0.6 * random(), 1.0), if random() < 0.35 { moon::SAND } else { global::INK }, 2.0 + 2.0 * random())); }
	five.add(moon::gilded(moon::vecs([[540, 1424], [610, 1450], [700, 1462], [790, 1450], [860, 1424]]), 17.0));
	for i in 0..23 { let x = 546.0 + i * 14.0; let y = 1436.0 + 28.0 * (1.0 - ((x - 700.0) / 160.0) ** 2); five.add(moon::hair([vec2(x, y), vec2(x + 2.0, y + 16.0), vec2(x - 3.0 + 6.0 * random(), y + 34.0 + 12.0 * random())], if i % 2 == 0 { moon::RED } else { global::INK }, 4.4)); }
	for side in [-1.0, 1.0] {
		let q = |x, y| five_p(side, x, y);
		let ear = moon::shape([[26, 470], [58, 380], [112, 268], [146, 236], [150, 330], [128, 430], [92, 510]].map(|p| [700 + p[0] * side.to_int(), p[1]]), [3]);
		five.add(moon::coloured(ear, "#8d4a43"));
		five.add(moon::scrub(new_curve([q.call(66, 470), q.call(98, 380), q.call(136, 272)]), "#d98a6a", 11.0));
		for i in 0..4 { five.add(moon::sketch(new_curve([q.call(84 + i * 9, 480 - i * 12), q.call(102 + i * 9, 424 - i * 20), q.call(130 + i * 5, 380 - i * 30)]), global::INK, 2.6)); }
		five.add(moon::sketch(ear, global::INK, 5.0));
		five.add(moon::gilded([q.call(136, 392), q.call(152, 402), q.call(148, 420)], 6.0));
	}
	let head = moon::shape([[700, 420], [626, 440], [592, 510], [614, 590], [660, 650], [700, 668], [740, 650], [786, 590], [808, 510], [774, 440]], []);
	five.add(moon::coloured(head, "#8d4a43"));
	five.add(moon::shade(head, vec2(-46.0, -40.0), 8.0, 0.9, global::INK)); five.add(moon::shade(head, vec2(-20.0, -16.0), 7.0, 2.2, global::INK));
	five.add(moon::sketch(head, global::INK, 4.6));
	for side in [-1.0, 1.0] {
		let q = |x, y| five_p(side, x, y);
		five.add(moon::sketch(new_curve([q.call(18, 520), q.call(44, 540), q.call(80, 514)]), global::INK, 6.4));
		five.add(moon::sketch(new_curve([q.call(16, 494), q.call(48, 484), q.call(84, 494)]), global::INK, 3.0));
		for i in 0..5 { five.add(moon::sketch(new_curve([q.call(28 + i * 11, 532 + (2 - (i - 2).abs()) * 3), q.call(32 + i * 13, 546), q.call(38 + i * 15, 552)]), global::INK, 2.2)); }
		five.add(moon::sketch(new_curve([q.call(4, 586), q.call(26, 582), q.call(22, 604), q.call(6, 600)]), global::INK, 4.0));
		five.add(moon::sketch(new_curve([q.call(0, 624), q.call(22, 634), q.call(48, 620)]), global::INK, 3.2));
		five.add(new_tube([q.call(18, 632), q.call(17, 642), q.call(13, 654)], [7.0, 5.0, 0.8]).flood(#{ color: "#fff3d2" }));
		for i in 0..16 { let a = random(); five.add(moon::hair([q.call(20 + (80.0 * a), 650 - (70.0 * a)), q.call(30 + (92.0 * a), 690 - (64.0 * a)), q.call(26 + (112.0 * a), 736 - (52.0 * a))], [global::INK, "#8d4a43", moon::CLAY][i % 3], 5.0)); }
		for i in 0..7 { five.add(moon::sketch(new_curve([q.call(6 + i * 9, 432 + i * 2), q.call(8 + i * 10, 452 + i * 2), q.call(6 + i * 10, 474)]), global::INK, 2.4)); }
	}
	five.add(moon::black_moon(vec2(700.0, 462.0), 17.0));
}
seed(540);
{
	// And who it was, off in one piece.
	let at = vec2(704.0, 990.0); let k = 262.0;
	for i in 0..15 { let t = i / 14.0; five.add(new_tube([vec2(664.0 + 74.0 * t, 676.0 + 16.0 * random()), vec2(648.0 + 116.0 * t + 14.0 * random(), 770.0), vec2(618.0 + 164.0 * t, 850.0 + 60.0 * (t - 0.5).abs())], [1.0, 6.0 + 3.0 * random(), 9.0]).flood(#{ color: ["#f3dcae", "#e2a57c", "#f7e8c6"][i % 3] })); if i % 2 == 0 { five.add(moon::sketch(new_curve([vec2(667.0 + 74.0 * t, 690.0), vec2(653.0 + 116.0 * t, 780.0), vec2(622.0 + 164.0 * t, 856.0)]), global::INK, 2.2)); } }
	let mask = moon::face_shape(at, k, -0.10);
	five.add(moon::coloured(mask, "#f1dcb0"));
	five.add(moon::shade(mask, vec2(-44.0, -30.0), 9.0, 0.9, moon::CLAY));
	five.add(moon::features(at, k, -0.10));
	five.add(moon::sketch(mask, global::INK, 3.4));
	five.add(moon::scrub(moon::line([[676, 1004], [668, 1040], [676, 1082]]), moon::TEAL, 2.6));
	for side in [-1.0, 1.0] { let q = |x, y| five_p(side, x, y); for i in 0..4 {
		let f = [q.call(110 - i * 8, 1012 + i * 25), q.call(116 - i * 9, 1020 + i * 25), q.call(102 - i * 9, 1030 + i * 24), q.call(84 - i * 9, 1034 + i * 23)];
		five.add(moon::coloured(new_tube(f, [20.0, 22.0, 18.0, 13.0], #{ caps: "round" }), "#a5563f"));
		five.add(moon::sketch(new_tube(f, [20.0, 22.0, 18.0, 13.0], #{ caps: "round" }), global::INK, 2.8));
		five.add(new_tube([q.call(88 - i * 9, 1033 + i * 23), q.call(74 - i * 9, 1038 + i * 23), q.call(62 - i * 9, 1046 + i * 22)], [12.0, 9.0, 0.6]).flood(#{ color: global::INK }));
	} }
}
seed(545);
five.add(moon::found(vec2(700.0, 542.0), 112.0, 128.0, 0.0));
five.add(moon::found(vec2(704.0, 985.0), 98.0, 140.0, -0.10));
for side in [-1.0, 1.0] { for t in [[710, 590], [705, 960], [496, 1235], [252, 1330]] { five.add(moon::pencil(new_line(five_p(side, 322, 376), five_p(side, t[0], t[1])))); } }
five.add(moon::pencil(new_line(vec2(700.0, 190.0), vec2(700.0, 1540.0))));
seed(550);
five.add(write_block(story::SHED, vec2(84.0, 1592.0), 1230.0, bees::hand(49.0, 0.98, 0.0)).canvas.commit_to_editor("five.shed"));
five.add(write_line("fold it shut, left over right", vec2(780.0, 1846.0), aside(44.0)).commit_to_editor("five.aside"));
five.add(moon::moons(2, vec2(1240.0, 130.0), 26.0).commit_to_editor("five.moons"));
five.add(bees::hum(moon::line([[60, 470], [330, 290], [540, 190], [700, 172], [860, 190], [1070, 290], [1340, 470]]), "it doesn't hurt", 46.0, otm::red()).commit_to_editor("five.hum"));
journal_entry.add(leaf("moons_own_country_5", five, 9704));

// ======== six: her own ========

let six = new_canvas();
const SIX_AT = vec2(772.0, 630.0);
seed(610);
six.add(moon::black_moon(SIX_AT, 268.0));
six.add(moon::ghost(SIX_AT + vec2(20.0, 6.0), 330.0, -0.12, "#4fb9ab"));
for i in 0..4 { let ring = []; for j in 0..=20 { let b = 0.6 + i + (4.4 + random() * 0.04) * j / 20.0; ring.push(global::SIX_AT + vec2(b.cos(), b.sin()) * (292.0 + i * 13.0)); } six.add(moon::sketch(new_curve(ring), [moon::TEAL, global::INK, moon::GOLD, moon::TEAL][i], 2.8 - i * 0.3)); }
seed(620);
{
	// Round the moon once and a bit, tail to head.
	let spine = []; let wide = [];
	for j in 0..=22 { let t = j / 22.0; let a = 2.75 + t * 6.55; let r = 372.0 + 78.0 * t + 14.0 * (t * 21.0).sin(); let p = global::SIX_AT + vec2(a.cos() * 1.06, a.sin()) * r; spine.push([p.x, p.y]); wide.push(8.0 + 86.0 * (t * 2.6).min(1.0) ** 0.8 * (1.0 - 0.30 * t)); }
	let line = moon::line(spine);
	for layer in 0..2 { for i in 0..58 { let t = 0.05 + 0.93 * (i + 0.5 * layer) / 58.0; let q = line.point_at(line.length() * t); let away = (q.position - global::SIX_AT).normalized(); let back = vec2(-1.0, 0.0).rotated(q.angle); let l = (74.0 + 62.0 * (t * PI()).sin() + 30.0 * random()) * if layer == 0 { 1.15 } else { 0.8 }; let o = q.position + away * 24.0; let bend = [o, o + away * l * 0.62 + back * l * 0.12, o + away * l * 0.92 + back * l * 0.62, o + away * l * 0.86 + back * l * 1.22];
		six.add(moon::hair(bend, if layer == 0 { [moon::TEAL, global::INK, moon::PLUM][i % 3] } else { [moon::PALE, moon::TEAL, moon::RED, moon::TEAL, moon::SAND][i % 5] }, if layer == 0 { 8.0 } else { 6.4 }));
		if i % 4 == 1 { six.add(new_curve(bend), new_style(new_brush_style(global::INK, "Plume", #{ brush_size: 7.0, min_pressure: 0.2, max_pressure: 0.6, pressure_profile: "taper" }), new_handwriting_style())); }
	} }
	for l in moon::evenly(4, 0.05, 1.0, 0.3) { six.add(moon::part(line, l - 0.12, l + 0.14), moon::wash(moon::SAND, 13.0)); }
	six.add(moon::scaled_body(spine, wide));
	let end = spine[spine.len() - 1];
	six.add(moon::beast_head("#f1e2bd", moon::SAND, true).translate_by(vec2(-318.0, -590.0)).scale_by(vec2(1.08, 1.08)).rotate_around(vec2(0.0, 0.0), 0.10).translate_by(vec2(end[0] - 6.0, end[1] + 6.0)));
}
seed(625);
six.add(moon::found(SIX_AT, 446.0, 420.0, 0.0));
six.add(moon::found(SIX_AT, 268.0, 268.0, 0.3));
six.add(moon::found(vec2(210.0, 690.0), 124.0, 78.0, -0.5));
seed(630);
six.add(moon::walker(vec2(800.0, 1016.0), 92.0, 1.0, moon::RED, true));
{
	// The five of them, where their moons say, and what's ringed.
	for (word, i) in story::WORDS {
		let y = 1258.0 + i * 88.0;
		six.add(moon::moons(i + 1, vec2(100.0, y), 17.0));
		for k in 0..word.len() {
			let c = vec2(392.0 + k * 74.0, y);
			six.add(moon::scrub(new_curve([c + vec2(-29.0, 31.0), c + vec2(0.0, 34.0), c + vec2(29.0, 30.0)]), global::INK, 3.4));
			if k + 1 == story::RINGED[i] { let ring = []; for j in 0..=14 { let a = 2.0 + j * PI() * 2.25 / 14.0; ring.push(c + vec2(a.cos() * 38.0, a.sin() * 36.0) * (1.0 + 0.008 * j)); } six.add(moon::sketch(new_curve(ring), moon::RED, 3.4)); }
		}
	}
	for k in 0..5 {
		let c = vec2(826.0 + k * 116.0, 1788.0);
		six.add(moon::black_moon(c, 50.0));
		six.add(new_circle(c, 34.0).flood(#{ color: "#f1e2bd" }, #{ ragged: 1.5 }));
	}
}
six.add(write_block(story::ONLY, vec2(960.0, 1258.0), 370.0, bees::hand(42.0, 0.97, 0.0)).canvas.commit_to_editor("six.only"));
six.add(write_line("the little moons know the order", vec2(100.0, 1742.0), aside(41.0)).commit_to_editor("six.aside"));
six.add(write_line("and this is where it sleeps", vec2(100.0, 1812.0), aside(41.0)).commit_to_editor("six.sleeps"));
journal_entry.add(leaf("moons_own_country_6", six, 9705));
