// The Moon's Own Mouth, as first drawn: the six stops of The Moon's Own Country, gone back
// over from the last to the first by somebody who left too much there, and
// each with what was in it all along come out. The same inks, sketched the
// same way. What's hidden, and how, is in lib/moons_own_mouth_story, and
// checks/moons_own_mouth reads it back.
import "lib/moons_own_country" as moon;
import "lib/moons_own_mouth_first_draft" as mouth;
import "lib/moons_own_mouth_story" as story;
import "lib/tell_the_bees" as bees;
import "lib/one_too_many" as otm;

const W = 1400.0;
const H = 1900.0;
const INK = "#161a33";
const NIGHT = "#0a1420";

fn leaf(name, drawn, k) { bees::soaked(new_page(#{ name: name, size: vec2(global::W, global::H) }).add(drawn), k) }
// The other hand, in red, under and round what it's about.
fn aside(size) { otm::hand(otm::copper(), size, otm::pen(otm::red(), size * 0.036), 1.0, 0.3) }
fn ring(at, r, from, long) { let o = []; let n = (long * 4.0).to_int().max(6); for j in 0..=n { let b = from + long * j / n; o.push(at + vec2(b.cos(), b.sin()) * r * (1.0 + 0.006 * random())); } new_curve(o) }

// ======== one: the one that hangs ========

let one = new_canvas();
// The left as it's drawn; the right the same, folded closer in.
fn one_w(side, x, y) { if side < 0.0 { vec2(x * 1.0, y * 1.0) } else { vec2(930.0 + (930.0 - x) * 0.50, y * 1.0) } }
seed(110);
for l in [[[560, 900], [760, 1080], [1100, 1080], [1330, 880]], [[600, 1060], [820, 1200], [1080, 1190], [1300, 1040]], [[700, 1210], [900, 1290], [1150, 1240]]] { one.add(moon::line(l), moon::wash(moon::SAND, 36.0)); }
one.add(moon::line([[620, 1130], [900, 1010], [1240, 1120]]), moon::wash(moon::CLAY, 30.0));
one.add(mouth::seal(vec2(930.0, 1090.0), 232.0, 7, 3, PI() / 2.0));
seed(120);
// What it hangs from.
one.add(moon::scrub(moon::line([[560, 70], [800, 88], [1050, 80], [1420, 62]]), global::INK, 11.0));
one.add(moon::gilded(moon::vecs([[640, 82], [900, 96], [1240, 80]]), |t| 6.0 + 20.0 * (t * PI()).sin()));
for side in [-1.0, 1.0] {
	let m = |list| list.map(|p| one_w(side, p[0], p[1]));
	let edge = mouth::along(m.call([[850, 800], [740, 880], [640, 905], [470, 870], [330, 790], [190, 730], [70, 640]]), 30);
	for l in [[[70, 640], [172, 492], [95, 330]], [[95, 330], [250, 272], [300, 110]], [[300, 110], [590, 226], [880, 150]]] { for q in mouth::along(m.call(l), 14) { edge.push(q); } }
	for q in mouth::along(m.call([[880, 150], [858, 330], [846, 560], [850, 800]]), 14) { edge.push(q); }
	let skin = new_polyline(edge, #{ closed: true });
	one.add(moon::coloured(skin, new_gradient([moon::NIGHT, "#0c2f3b", "#1a6f70"], #{ vertical: true })));
	one.add(moon::shade(skin, vec2(0.0, 90.0), 12.0, 1.0, global::INK));
	let bones = [[[330, 790], [180, 740], [70, 640]], [[330, 790], [205, 590], [95, 330]], [[330, 790], [345, 420], [300, 110]], [[850, 800], [852, 480], [880, 150]]];
	for i in 0..3 { for t in moon::evenly(if i == 2 { 13 } else { 7 }, 0.06, 0.94, 0.7) {
		let row = |b| b.map(|p| { let q = one_w(side, p[0], p[1]); [q.x, q.y] });
		let l = moon::across(row.call(bones[i]), row.call(bones[i + 1]), t); let a = 0.05 + 0.25 * random();
		if random() < 0.45 { one.add(moon::scrub(moon::part(l, a, a + 0.18 + 0.2 * random()), global::INK, 5.0)); } else { one.add(new_tube(moon::part(l, 0.66 + 0.2 * random(), 0.95), |u| 0.4 + 2.6 * (u * PI()).sin()).flood(#{ color: "#2f8f8a" })); }
	} }
	for i in 0..3 { let l = m.call(bones[i]); one.add(new_tube(l, [20.0, 13.0, 3.0]).flood(#{ color: "#c2683f" })); one.add(moon::sketch(new_tube(l, [21.0, 14.0, 3.0]), global::INK, 3.0)); }
	one.add(moon::sketch(skin, global::INK, 5.0));
	one.add(moon::limb(m.call([[860, 800], [750, 872], [640, 900], [480, 862], [335, 786]]).map(|q| [q.x, q.y]), [74.0, 56.0, 50.0, 36.0, 26.0], mouth::FLESH));
	one.add(mouth::finger(m.call([[338, 796], [312, 850], [330, 900]]), [24.0, 20.0, 12.0], mouth::FLESH, 46.0));
}
seed(130);
{
	// Its feet round the bar, its body, all its ribs.
	for s in [-1.0, 1.0] {
		one.add(moon::limb([[930 + s * 34, 470], [930 + s * 62, 350], [930 + s * 36, 230], [930 + s * 48, 118]], [96.0, 74.0, 40.0, 30.0], mouth::HIDE));
		for i in 0..4 { let x = 930.0 + s * 48.0 + (i - 1.5) * 24.0; one.add(mouth::finger([vec2(930.0 + s * 48.0 + (i - 1.5) * 9.0, 132.0), vec2(x, 100.0), vec2(x + 3.0, 66.0), vec2(x + 2.0, 54.0)], [16.0, 17.0, 14.0, 10.0], mouth::HIDE, 5.0)); one.add(new_tube([vec2(x, 62.0), vec2(x + 5.0, 90.0), vec2(x + 1.0, 122.0)], [13.0, 9.0, 0.6]).flood(#{ color: global::NIGHT })); }
	}
	let body = moon::shape([[862, 400], [930, 372], [998, 400], [1020, 560], [1042, 720], [1020, 850], [930, 900], [840, 850], [818, 720], [840, 560]], []);
	one.add(body.flood(#{ color: mouth::HIDE })); one.add(moon::coloured(body, new_gradient(["#6e3547", mouth::HIDE, "#c2683f"], #{ vertical: true })));
	one.add(moon::shade(body, vec2(-64.0, 30.0), 8.0, 0.8, global::INK)); one.add(moon::shade(body, vec2(-26.0, 10.0), 7.0, 2.3, global::INK));
	for i in 0..7 { let y = 520.0 + i * 46.0; let w = 74.0 + i * 5.0; for s in [-1.0, 1.0] { one.add(moon::scrub(new_curve([vec2(930.0 + s * 8.0, y + 26.0), vec2(930.0 + s * w * 0.6, y + 14.0), vec2(930.0 + s * w, y - 22.0)]), global::INK, 5.0)); one.add(moon::sketch(new_curve([vec2(930.0 + s * 8.0, y + 12.0), vec2(930.0 + s * w * 0.6, y), vec2(930.0 + s * w, y - 36.0)]), "#d98a6a", 3.0)); } }
	one.add(moon::scrub(moon::line([[930, 420], [926, 620], [932, 850]]), global::INK, 5.0));
	one.add(moon::sketch(body, global::INK, 5.0));
	for i in 0..34 { let t = i / 33.0; let x = 872.0 + 116.0 * t; one.add(moon::hair([vec2(x, 384.0 + 24.0 * random()), vec2(x + moon::astray(6.0), 430.0), vec2(x + (t - 0.5) * 30.0, 470.0 + 40.0 * random())], [global::INK, mouth::HIDE, moon::PLUM][i % 3], 6.0)); }
	for i in 0..58 { let t = i / 57.0; let x = 838.0 + 184.0 * t; let y = 842.0 + 46.0 * (t * PI()).sin(); one.add(moon::hair([vec2(x, y - 50.0 * random()), vec2(x - 12.0 + 24.0 * t, y + 40.0), vec2(x + (t - 0.5) * 60.0, y + 92.0 + 40.0 * random())], [global::INK, mouth::HIDE, moon::CLAY, moon::PLUM][i % 4], 6.0)); }
}
seed(140);
one.add(new_circle(vec2(930.0, 1020.0), 190.0).flood(#{ color: "rgba(79, 192, 176, 0.25)" }, #{ soft: 80.0 }));
one.add(mouth::skull(vec2(930.0, 1010.0), 300.0, PI() + 0.07, "tall", moon::PALE));
seed(150);
// Everybody it's been, by a thread each.
for (d, i) in [[1056, 402, 112, -0.05], [1188, 470, 122, 0.10], [1122, 622, 108, 0.16], [1250, 684, 100, -0.12]] {
	let at = vec2(d[0], d[1]); let k = d[2] * 1.0;
	one.add(new_tube([at + vec2(4.0, -k * 0.55), at + vec2(-3.0, -k * 0.9), vec2(d[0] + 3.0, 208.0)], 3.0).flood(#{ color: "#e0a83c" }));
	let mask = moon::face_shape(at, k, d[3]);
	one.add(moon::coloured(mask, ["#f1dcb0", "#e9c48e", "#f3e6c0", "#e4bd80"][i]));
	one.add(moon::features(at, k, d[3])); one.add(moon::sketch(mask, global::INK, 3.0));
	for y in [0.52, 0.56] { one.add(moon::hair([at + vec2(-0.05, y - 0.06) * k, at + vec2(-0.02, y + 0.10) * k, at + vec2(-0.06, y + 0.30) * k], moon::RED, 3.0)); }
}
seed(160);
{
	// The square, sewn on the wing.
	for (letter, i) in story::square() {
		let c = vec2(432.0 + (i % 4) * 108.0, 330.0 + (i / 4) * 108.0);
		let box = [c + vec2(-50.0, -50.0), c + vec2(50.0, -50.0), c + vec2(50.0, 50.0), c + vec2(-50.0, 50.0)].map(|q| q + vec2(moon::astray(3.0), moon::astray(3.0)));
		if (i + i / 4) % 2 == 0 { one.add(new_polyline(box, #{ closed: true }).flood(#{ color: "#10474c" }, #{ ragged: 2.0 })); } else { one.add(new_polyline(box, #{ closed: true }).flood(#{ color: moon::NIGHT }, #{ ragged: 2.0 })); }
		for j in 0..4 { one.add(new_tube([box[j], box[(j + 1) % 4]], 1.8).flood(#{ color: "#3a9a92" })); }
		one.add(moon::cut_letter(letter, c, 66.0, "#f4d27a"));
	}
	// And the hide that goes on it, on its sticks, horns up.
	let o = vec2(112.0, 1050.0); let s = 62.0; let big = s * 4.0;
	let hide = mouth::closed([[0.02, 0.03], [0.5, -0.03], [0.98, 0.02], [1.03, 0.5], [0.98, 0.97], [0.5, 1.03], [0.03, 0.98], [-0.03, 0.5]].map(|q| o + vec2(q[0], q[1]) * big));
	for l in [[[-0.12, 0.0], [1.12, 0.0]], [[-0.12, 1.0], [1.12, 1.0]], [[0.0, -0.12], [0.0, 1.12]], [[1.0, -0.12], [1.0, 1.12]]] { let b = new_tube(l.map(|q| o + vec2(q[0], q[1]) * big), 11.0); one.add(b.flood(#{ color: "#7a4a30" })); one.add(moon::sketch(b, global::INK, 2.6)); }
	one.add(moon::coloured(hide, "#d9a26c")); one.add(moon::shade(hide, vec2(-26.0, -22.0), 7.0, 0.8, global::INK)); one.add(moon::sketch(hide, global::INK, 3.6));
	for x in [0.34, 0.66] { let w = if x < 0.5 { -1.0 } else { 1.0 }; one.add(mouth::horn([o + vec2(x * big, -4.0), o + vec2(x * big + w * 26.0, -34.0), o + vec2(x * big + w * 20.0, -70.0)], 20.0, "#6a4236")); }
	for h in story::HOLES { let c = o + vec2((h[1] + 0.5) * s, (h[0] + 0.5) * s); let hole = mouth::closed([c + vec2(-25.0, 2.0), c + vec2(-3.0, -23.0), c + vec2(25.0, -2.0), c + vec2(2.0, 23.0)]); one.add(hole.flood(#{ color: global::NIGHT }, #{ ragged: 1.5 })); one.add(moon::sketch(hole, global::INK, 3.2)); for j in 0..4 { let a = j * PI() / 2.0 + 0.7; one.add(moon::sketch(new_line(c + vec2(a.cos(), a.sin()) * 22.0, c + vec2(a.cos(), a.sin()) * 33.0), global::INK, 2.0)); } }
}
seed(165);
one.add(moon::found(vec2(930.0, 1020.0), 118.0, 156.0, 0.07));
for t in [[70, 640], [95, 330], [300, 110], [880, 150]] { for side in [-1.0, 1.0] { one.add(moon::pencil(new_line(one_w(side, 330, 790), one_w(side, t[0], t[1])))); } }
one.add(moon::pencil(moon::line([[930, 30], [928, 800], [934, 1420]])));
seed(170);
let title = otm::hand(otm::capitals(), 118.0, moon::bristles(global::INK, 5.4), 0.92, 0.2);
title.paragraph = new_paragraph_style(#{ line_height: 0.92 });
one.add(write_block("THE MOON'S OWN MOUTH", vec2(84.0, 1470.0), 520.0, title).canvas.commit_to_editor("one.title"));
one.add(write_block(story::HANGS, vec2(690.0, 1480.0), 620.0, bees::hand(46.0, 0.98, 0.0)).canvas.commit_to_editor("one.hangs"));
one.add(write_block("lay it on, horns up, then turn it with the sun", vec2(400.0, 1090.0), 230.0, aside(41.0)).canvas.commit_to_editor("one.aside"));
one.add(moon::moons(5, vec2(1100.0, 1378.0), 20.0).commit_to_editor("one.moons"));
journal_entry.add(leaf("moons_own_mouth_first_draft_1", one, 9800));

// ======== two: what holds the lamps ========

let two = new_canvas();
seed(210);
two.add(new_polyline(moon::vecs([[-40, -40], [1440, -40], [1440, 560], [-40, 560]]), #{ closed: true }).flood(#{ color: moon::NIGHT }, #{ ragged: 6.0 }));
for i in 0..17 { let x = -20.0 + i * 90.0; let l = 740.0 + 300.0 * random(); two.add(new_curve([vec2(x, -60.0), vec2(x + 14.0 * random(), l * 0.5), vec2(x - 10.0 + 20.0 * random(), l)]), new_style(new_brush_style(if i % 5 == 3 { "#0d2b38" } else { moon::NIGHT }, "Flying White", #{ brush_size: 38.0, min_pressure: 0.05, max_pressure: 0.75, pressure_profile: "taper" }), moon::loose())); }
two.add(new_polyline(moon::vecs([[-40, -40], [1440, -40], [1440, 600], [-40, 600]]), #{ closed: true }).hatch(17.0, #{ angle: -1.05, roughness: 60.0, bow: 14.0 }), new_style(moon::scratch("#15505a", 1.7), moon::again(2, 9.0)));
seed(220);
let tips = [];
{
	// The hand.
	two.add(new_circle(vec2(720.0, 260.0), 420.0).flood(#{ color: "rgba(180, 80, 44, 0.38)" }, #{ soft: 200.0 }));
	let fingers = [
		[[440, 170], [196, 128], [112, 372], [150, 556]], [[486, 262], [300, 336], [282, 556], [345, 682]], [[568, 322], [452, 484], [506, 652], [500, 768]],
		[[676, 348], [636, 524], [716, 684], [702, 818]], [[800, 330], [904, 474], [862, 640], [880, 752]], [[906, 262], [1094, 330], [1112, 556], [1060, 676]], [[958, 170], [1212, 122], [1306, 360], [1250, 540]],
	];
	for f in fingers { let p = moon::vecs(f); tips.push(p[3] + (p[3] - p[2]).normalized() * 74.0); }
	// The arm first, two bones and a wrist, down out of the dark.
	two.add(moon::limb([[620, -80], [640, 20], [622, 130]], [120.0, 84.0, 110.0], "#7c3f3c")); two.add(moon::limb([[800, -80], [776, 20], [800, 130]], [120.0, 84.0, 110.0], "#7c3f3c"));
	let palm = moon::shape([[560, 60], [470, 92], [404, 160], [446, 262], [560, 352], [690, 380], [820, 356], [946, 262], [992, 156], [930, 88], [850, 56], [704, 84]], []);
	two.add(palm.flood(#{ color: "#a5563f" })); two.add(moon::coloured(palm, new_gradient(["#5b2c3c", "#a5563f", "#c2683f"], #{ vertical: true })));
	two.add(moon::shade(palm, vec2(-110.0, -70.0), 11.0, 0.8, global::INK)); two.add(moon::shade(palm, vec2(-40.0, -30.0), 8.0, 2.2, global::INK));
	// Its cords, wrist to knuckle.
	for l in [[[560, 90], [500, 130], [446, 166]], [[590, 90], [540, 180], [492, 256]], [[640, 100], [596, 220], [570, 316]], [[704, 100], [696, 240], [680, 340]], [[770, 100], [800, 220], [802, 322]], [[820, 90], [870, 180], [902, 256]], [[850, 86], [910, 126], [956, 164]]] { two.add(moon::scrub(moon::line(l), global::INK, 8.0)); two.add(moon::scrub(moon::line(l).translated(vec2(-15.0, -3.0)), "#d98a6a", 5.0)); }
	two.add(moon::sketch(palm, global::INK, 5.0));
	for i in [0, 6, 1, 5, 2, 4, 3] { two.add(mouth::bony(moon::vecs(fingers[i]), 80.0, ["#7c3f3c", "#a5563f", "#b9603f", "#c2683f", "#b9603f", "#a5563f", "#7c3f3c"][i], 78.0)); }
	for f in fingers { let c = vec2(f[0][0], f[0][1]); let knob = mouth::closed([c + vec2(-36.0, 6.0), c + vec2(-20.0, -31.0), c + vec2(18.0, -34.0), c + vec2(37.0, 0.0), c + vec2(16.0, 32.0), c + vec2(-22.0, 34.0)]); two.add(knob.flood(#{ color: "#a5563f" })); two.add(moon::coloured(knob, "#a5563f")); two.add(moon::shade(knob, vec2(-18.0, -13.0), 5.0, 0.8, global::INK)); two.add(moon::sketch(knob, global::INK, 4.0)); }
	// It has a mouth for its palm's back, and it's humming.
	let lips = mouth::closed(moon::vecs([[560, 186], [640, 132], [720, 120], [800, 132], [880, 180], [800, 238], [720, 254], [640, 240]]));
	two.add(lips.flood(#{ color: global::NIGHT })); two.add(moon::scrub(lips, moon::RED, 6.0));
	for i in 0..9 { let x = 590.0 + i * 29.0; let u = ((x + 14.0 - 720.0) / 170.0) ** 2; two.add(mouth::tooth(vec2(x, 128.0 + 44.0 * u), vec2(x + 28.0, 128.0 + 44.0 * u), vec2(x + 14.0, 186.0), mouth::BONE)); two.add(mouth::tooth(vec2(x + 6.0, 246.0 - 44.0 * u), vec2(x + 32.0, 246.0 - 44.0 * u), vec2(x + 20.0, 196.0), mouth::BONE)); }
	two.add(moon::sketch(lips, global::INK, 5.0));
	for (f, i) in fingers { let p = moon::vecs(f); let q = #{ position: p[0] + (p[1] - p[0]) * 0.52, angle: (p[1] - p[0]).angle() }; let n = vec2(0.0, 1.0).rotated(q.angle); if i % 2 == 0 { two.add(moon::gilded([q.position - n * 27.0, q.position + vec2(6.0, 0.0).rotated(q.angle), q.position + n * 27.0], 15.0)); } }
}
seed(230);
{
	// Who they're tied to, their cords last over them.
	let strung = story::strung();
	let robes = [moon::TEAL, moon::CLAY, moon::PLUM, moon::RED, moon::SAND, moon::TEAL, moon::CLAY];
	for i in 0..7 {
		let at = vec2(130.0 + i * 190.0, 1424.0 + 14.0 * (i % 2)); let r = 106.0; let p = |x, y| at + vec2(x, y) * r;
		for s in [-1.0, 1.0] { two.add(mouth::horn([p.call(s * 0.20, -0.50), p.call(s * 0.46, -0.74), p.call(s * 0.44, -1.06)], 19.0, "#6a4236")); }
		two.add(moon::sitter(at, r, robes[i]));
		// The back of the head, open.
		let gape = mouth::closed([p.call(-0.19, -0.40), p.call(0.0, -0.60), p.call(0.21, -0.40), p.call(0.0, -0.16)]);
		two.add(gape.flood(#{ color: global::NIGHT }));
		for t in 0..4 { let x = -0.13 + t * 0.075; two.add(mouth::tooth(p.call(x, -0.47), p.call(x + 0.07, -0.47), p.call(x + 0.035, -0.36), mouth::BONE)); two.add(mouth::tooth(p.call(x, -0.26), p.call(x + 0.07, -0.26), p.call(x + 0.035, -0.35), mouth::BONE)); }
		two.add(moon::sketch(gape, global::INK, 3.0));
		let tag = [at + vec2(0.0, 12.0), at + vec2(4.0, 82.0), at + vec2(-3.0, 148.0)];
		let strip = new_tube(tag, 70.0);
		two.add(moon::coloured(strip, "#f0dcae")); two.add(moon::sketch(strip, global::INK, 3.0));
		for r in 0..2 { two.add(moon::cut_letter(strung[i][r], at + vec2(0.0, 46.0 + r * 66.0), 66.0, global::INK)); }
	}
	for i in 0..5 { two.add(moon::scrub(moon::line([[-60 + i * 280, 1598 + (i % 2) * 10], [120 + i * 280, 1590 + (i % 3) * 7], [330 + i * 280, 1602 - (i % 2) * 8]]), [global::INK, moon::PLUM][i % 2], 9.0)); }
	for i in 0..14 { let x = 100.0 * i + moon::astray(40.0); two.add(moon::sketch(new_curve([vec2(x - 80.0, 1600.0 + 14.0 * random()), vec2(x, 1594.0 + 14.0 * random()), vec2(x + 90.0, 1602.0 + 14.0 * random())]), if i % 3 == 0 { moon::CLAY } else { global::INK }, 2.6)); }
	for (who, i) in story::CORDS {
		let a = tips[i]; let b = vec2(130.0 + who * 190.0, 1424.0 + 14.0 * (who % 2) - 62.0);
		let line = new_curve([a, vec2(a.x + moon::astray(6.0), a.y + (980.0 - a.y) * 0.62), vec2(a.x + (b.x - a.x) * 0.16, 985.0), vec2((a.x + b.x) / 2.0, 1090.0), vec2(b.x - (b.x - a.x) * 0.14, 1200.0), vec2(b.x, 1290.0), b]);
		two.add(new_tube(line, 13.0, #{ caps: "round" }).flood(#{ color: global::INK }, #{ ragged: 1.6 }));
		two.add(new_tube(line, 7.0, #{ caps: "round" }).flood(#{ color: ["#e8b84a", "#d8492e", "#4fc0b0", "#f0dcae", "#e8b84a", "#d8492e", "#4fc0b0"][i] }));
		for q in line.points_along((line.length() / 15.0).to_int()) { two.add(new_line(q.position - vec2(3.0, 3.0).rotated(q.angle), q.position + vec2(3.0, 3.0).rotated(q.angle)), new_style(moon::scratch(global::INK, 1.4), moon::loose())); }
		for t in 0..2 { two.add(moon::sketch(ring(a - vec2(0.0, 8.0 + t * 7.0), 12.0, 0.2, 5.6), global::INK, 2.4)); }
	}
}
seed(240);
for f in [[440, 170, 196, 128], [486, 262, 300, 336], [568, 322, 452, 484], [676, 348, 636, 524], [800, 330, 904, 474], [906, 262, 1094, 330], [958, 170, 1212, 122]] { two.add(moon::pencil(new_line(vec2(f[0], f[1]), vec2(f[2], f[3])))); two.add(moon::found(vec2(f[2], f[3]), 44.0, 44.0, 0.5)); }
two.add(write_block(story::HOLDS, vec2(84.0, 1676.0), 1230.0, bees::hand(46.0, 0.98, 0.0)).canvas.commit_to_editor("two.holds"));
two.add(write_line("take its fingers from the left, twice", vec2(84.0, 1858.0), aside(41.0)).commit_to_editor("two.aside"));
two.add(moon::moons(4, vec2(1120.0, 1850.0), 20.0).commit_to_editor("two.moons"));
journal_entry.add(leaf("moons_own_mouth_first_draft_2", two, 9801));

// ======== three: the buyer ========

let three = new_canvas();
const THREE_AT = vec2(700.0, 1290.0);
seed(310);
for l in [[[260, 900], [500, 700], [900, 700], [1140, 900]], [[240, 1240], [420, 960], [980, 960], [1160, 1240]], [[260, 1560], [400, 1300], [1000, 1300], [1140, 1560]]] { three.add(moon::line(l), moon::wash(moon::SAND, 40.0)); }
three.add(mouth::seal(vec2(700.0, 1090.0), 470.0, 9, 4, -PI() / 2.0));
seed(320);
{
	let flip = |list, side| if side < 0.0 { list } else { list.map(|p| [1400 - p[0], p[1]]) };
	// The arms behind.
	for (n, i) in [[2, -1.0], [11, 1.0]] {
		let side = n[1];
		three.add(moon::limb(flip.call([[590, 960], [450, 1090], [330, 1220], [250, 1170], [236, 1060]], side), [96.0, 74.0, 60.0, 46.0, 36.0], mouth::HIDE));
		three.add(mouth::hand(vec2(700.0 + side * 466.0, 1066.0), n[0], 200.0, if n[0] == 2 { 0.34 } else { 1.28 }, side * 0.05, mouth::HIDE));
		three.add(moon::gilded(moon::vecs(flip.call([[204, 1082], [236, 1092], [270, 1078]], side)), 15.0));
	}
	let robe = moon::shape([[600, 800], [520, 960], [450, 1240], [392, 1560], [340, 1818], [520, 1850], [700, 1838], [880, 1850], [1060, 1818], [1008, 1560], [950, 1240], [880, 960], [800, 800]], [0, 4, 8, 12]);
	three.add(robe.flood(#{ color: moon::CLAY })); three.add(moon::coloured(robe, new_gradient(["#d98a4a", moon::CLAY, "#6d2f35"], #{ vertical: true })));
	three.add(moon::shade(robe, vec2(-150.0, -60.0), 12.0, 0.75, global::INK)); three.add(moon::shade(robe, vec2(-60.0, -30.0), 9.0, 2.3, global::INK));
	for side in [-1.0, 1.0] { for (t, i) in moon::evenly(9, 0.02, 0.98, 0.6) { let l = moon::across(flip.call([[604, 830], [530, 1000], [470, 1240], [410, 1560], [362, 1810]], side), flip.call([[660, 830], [590, 960], [540, 1240], [590, 1600], [640, 1830]], side), t); if i % 2 == 0 { three.add(moon::scrub(moon::part(l, 0.1 * random(), 0.98), global::INK, 8.0)); } else { three.add(moon::sketch(moon::part(l, 0.4 * random(), 1.0), if i % 4 == 1 { "#e8a85c" } else { global::INK }, 2.6)); } } }
	three.add(moon::sketch(robe, global::INK, 5.4));
	for i in 0..64 { let x = 344.0 + i * 11.3; three.add(moon::hair([vec2(x, 1816.0 + 16.0 * random()), vec2(x + moon::astray(5.0), 1846.0), vec2(x + moon::astray(14.0), 1862.0 + 26.0 * random())], [global::INK, moon::PLUM, moon::CLAY][i % 3], 5.0)); }
}
seed(330);
{
	// Where the others went: ribs, and inside them ribs, and back and back.
	let far = global::THREE_AT + vec2(0.0, 40.0);
	let arch = |k| [[-128.0, 296.0], [-142.0, 40.0], [-138.0, -150.0], [-92.0, -290.0], [0.0, -390.0], [92.0, -290.0], [138.0, -150.0], [142.0, 40.0], [128.0, 296.0]].map(|q| far + vec2(q[0], q[1]) * k);
	let hole = new_polyline(mouth::along(arch.call(1.0), 50), #{ closed: true });
	three.add(hole.flood(#{ color: global::NIGHT }, #{ ragged: 3.0 }));
	let k = 0.90;
	for d in 0..8 {
		let frame = mouth::along(arch.call(k), 50); let ink = ["#4fc0b0", "#2f8f8a"][d % 2];
		three.add(new_polyline(frame, #{ closed: true }).flood(#{ color: ["#0f3a45", moon::NIGHT][d % 2] }, #{ ragged: 2.0 * k }));
		three.add(moon::sketch(new_polyline(frame, #{ closed: true }), ink, 4.0 * k + 0.6));
		// Each of its doorways has teeth over it.
		for j in 0..11 { let q = 8 + j * 3; let a = frame[q]; let b = frame[q + 2]; let m = (a + b) * 0.5; three.add(new_polyline([a, b, m + (far + vec2(0.0, -90.0 * k) - m).normalized() * 34.0 * k], #{ closed: true }).flood(#{ color: ink })); }
		for x in [-1.0, -0.5, 0.0, 0.5, 1.0] { three.add(new_tube([far + vec2(x * 128.0, 296.0) * k, far + vec2(x * 128.0, 296.0) * k * 0.80], [2.6 * k, 1.2 * k]).flood(#{ color: "#2f8f8a" })); }
		k *= 0.74;
	}
	three.add(new_circle(far + vec2(0.0, 6.0), 46.0).flood(#{ color: "rgba(240, 130, 50, 0.75)" }, #{ soft: 32.0 }));
	three.add(new_ellipse(far + vec2(0.0, 0.0), 17.0, 40.0).flood(#{ color: "#f6c64f" }, #{ soft: 5.0 }));
	three.add(moon::walker(far + vec2(-4.0, 60.0), 66.0, 1.0, moon::RED, true));
	three.add(moon::sketch(hole, global::INK, 5.0));
	// Its own ribs, swung open like doors.
	for side in [-1.0, 1.0] { for i in 0..8 {
		let y = -0.72 + i * 0.205; let w = if y < -0.4 { 96.0 + 46.0 * (y + 0.72) / 0.32 } else { 140.0 }; let a = global::THREE_AT + vec2(side * (w + 2.0), y * 372.0); let l = 116.0 + 36.0 * (1.0 - (i - 3.5).abs() / 4.0);
		let rib = [a, a + vec2(side * l * 0.42, -34.0), a + vec2(side * l * 0.88, -18.0), a + vec2(side * l, 30.0)];
		let bone = new_tube(rib, [19.0, 22.0, 17.0, 5.0], #{ caps: "round" });
		three.add(bone.flood(#{ color: mouth::BONE }, #{ ragged: 1.0 })); three.add(moon::shade(bone, vec2(-3.0, -8.0), 5.0, 1.2, moon::CLAY)); three.add(moon::sketch(bone, global::INK, 3.0));
	} }
}
seed(340);
{
	let flip = |list, side| if side < 0.0 { list } else { list.map(|p| [1400 - p[0], p[1]]) };
	// The arms before: two held up, two holding it open.
	for (n, i) in [[1, -1.0], [3, 1.0]] {
		let side = n[1];
		three.add(moon::limb(flip.call([[606, 850], [500, 900], [404, 880], [372, 780], [384, 672]], side), [104.0, 84.0, 66.0, 50.0, 38.0], mouth::FLESH));
		three.add(mouth::hand(vec2(700.0 + side * 317.0, 676.0), n[0], 206.0, 0.40, side * 0.04, mouth::FLESH));
		three.add(moon::gilded(moon::vecs(flip.call([[350, 692], [384, 702], [418, 688]], side)), 16.0));
	}
	for side in [-1.0, 1.0] {
		three.add(moon::limb(flip.call([[588, 1010], [450, 1130], [404, 1290], [470, 1370], [528, 1352]], side), [82.0, 70.0, 56.0, 42.0, 34.0], "#7c3f3c"));
		for i in 0..4 { three.add(mouth::finger(moon::vecs(flip.call([[520, 1338 + i * 12], [552, 1322 + i * 19], [580, 1328 + i * 21], [592, 1342 + i * 21]], side)), [18.0, 17.0, 14.0, 10.0], "#7c3f3c", 20.0)); }
	}
	// The hood.
	for side in [-1.0, 1.0] { three.add(mouth::horn(moon::vecs(flip.call([[634, 520], [570, 476], [546, 412], [586, 352], [640, 356]], side)), 46.0, "#6a4236")); }
	let hood = moon::shape([[560, 880], [548, 740], [570, 610], [622, 510], [700, 436], [778, 510], [830, 610], [852, 740], [840, 880], [700, 936]], [0, 4, 8]);
	three.add(hood.flood(#{ color: moon::CLAY })); three.add(moon::coloured(hood, new_gradient(["#d98a4a", moon::CLAY], #{ vertical: true })));
	three.add(moon::shade(hood, vec2(-70.0, -50.0), 9.0, 0.9, global::INK)); three.add(moon::shade(hood, vec2(-26.0, -20.0), 8.0, 2.3, global::INK));
	for side in [-1.0, 1.0] { for (l, i) in [[[690, 470], [610, 560], [578, 720], [576, 860]], [[694, 500], [632, 570], [600, 700], [596, 880]]] { three.add(moon::scrub(moon::line(flip.call(l, side)), global::INK, [9.0, 6.0][i])); } }
	three.add(moon::sketch(hood, global::INK, 5.4));
	let dark = moon::shape([[700, 520], [630, 590], [606, 700], [630, 820], [700, 880], [770, 820], [794, 700], [770, 590]], []);
	three.add(dark.flood(#{ color: global::NIGHT })); three.add(moon::gilded(mouth::along(moon::vecs([[700, 516], [628, 588], [602, 700], [626, 822], [700, 886], [774, 822], [798, 700], [772, 588], [702, 516]]), 24), 9.0));
	// Three mouths, and nothing to go with them.
	for (d, i) in [[596, 48], [690, 74], [786, 54]] {
		let c = vec2(700.0, d[0]); let w = d[1] * 1.0;
		let up = mouth::along([c + vec2(-w, -8.0), c + vec2(0.0, 6.0), c + vec2(w, -10.0)], 9); let low = mouth::along([c + vec2(-w, -6.0), c + vec2(0.0, 44.0), c + vec2(w, -8.0)], 9);
		for j in 0..8 { three.add(new_polyline([up[j], up[j + 1], (up[j] + up[j + 1]) * 0.5 + vec2(0.0, 25.0 * (1.0 - ((j - 3.5) / 4.6) ** 2))], #{ closed: true }).flood(#{ color: moon::PALE })); if j > 0 && j < 7 { three.add(new_polyline([low[j], low[j + 1], (low[j] + low[j + 1]) * 0.5 + vec2(3.0, -19.0 * (1.0 - ((j - 3.5) / 4.6) ** 2))], #{ closed: true }).flood(#{ color: "#bfe8dc" })); } }
		for l in [up, low] { three.add(new_tube(l, |t| 0.6 + 4.6 * (t * PI()).sin()).flood(#{ color: moon::PALE })); }
	}
}
seed(345);
three.add(moon::found(vec2(700.0, 690.0), 138.0, 220.0, 0.0));
three.add(moon::pencil(moon::line([[700, 380], [702, 1100], [698, 1880]])));
for side in [-1.0, 1.0] { three.add(moon::found(vec2(700.0 + side * 370.0, 1220.0), 44.0, 44.0, 0.4)); three.add(moon::pencil(new_line(vec2(700.0 + side * 40.0, 500.0), vec2(700.0 + side * 390.0, 1840.0)))); }
seed(350);
three.add(write_block(story::BUYS, vec2(84.0, 112.0), 1230.0, bees::hand(46.0, 0.98, 0.0)).canvas.commit_to_editor("three.buys"));
three.add(write_block("count them, from the left. count again", vec2(84.0, 1420.0), 230.0, aside(43.0)).canvas.commit_to_editor("three.aside"));
three.add(moon::moons(3, vec2(1190.0, 1790.0), 24.0).commit_to_editor("three.moons"));
journal_entry.add(leaf("moons_own_mouth_first_draft_3", three, 9802));

// ======== four: the city, over ========

let four = new_canvas();
const SUN = vec2(770.0, 640.0);
seed(410);
{
	for (y, i) in [1130, 1220, 1310, 1390] { four.add(moon::line([[-80.0 + 200.0 * random(), y + 12], [600, y - 24], [1000, y + 4], [1480 - (240.0 * random()).to_int(), y - 14]]), moon::wash([moon::SAND, moon::CLAY, moon::CLAY, moon::PLUM][i], 20.0 + i * 2.0)); }
	// The sun, looking.
	four.add(new_circle(SUN, 318.0).flood(#{ color: moon::RED }, #{ ragged: 5.0 }));
	for (k, i) in [0.86, 0.97, 1.04] { four.add(moon::scrub(ring(SUN, 318.0 * k, 1.0 + i, PI() * 2.1), if i == 2 { "#d4472a" } else { moon::RED }, 26.0)); }
	four.add(new_circle(SUN, 220.0).flood(#{ color: new_gradient(["#f6c64f", moon::SAND, moon::CLAY], #{ center: SUN, radius: 230.0 }) }, #{ ragged: 4.0 }));
	for i in 0..76 { let a = i * PI() / 38.0 + moon::astray(0.04); let d = vec2(a.cos(), a.sin()); four.add(moon::sketch(new_line(SUN + d * (70.0 + 50.0 * random()), SUN + d * (190.0 + 34.0 * random())), [moon::RED, "#8c1f2a", global::INK][i % 3], 3.2)); }
	for i in 0..60 { let a = i * PI() / 30.0 + moon::astray(0.05); let d = vec2(a.cos(), a.sin()); four.add(moon::hair([SUN + d * 340.0, SUN + d.rotated(0.05) * 372.0, SUN + d.rotated(0.02) * (396.0 + 40.0 * random())], [moon::RED, moon::SAND, moon::CLAY][i % 3], 7.0)); }
	let slit = new_polyline(mouth::along([SUN + vec2(0.0, -206.0), SUN + vec2(46.0, -70.0), SUN + vec2(48.0, 70.0), SUN + vec2(0.0, 206.0)], 20) + mouth::along([SUN + vec2(0.0, 206.0), SUN + vec2(-48.0, 70.0), SUN + vec2(-46.0, -70.0), SUN + vec2(0.0, -206.0)], 20), #{ closed: true });
	four.add(slit.flood(#{ color: global::NIGHT }, #{ ragged: 2.0 })); four.add(moon::sketch(slit, global::INK, 5.0));
	four.add(moon::sketch(ring(SUN, 222.0, 0.3, 6.4), global::INK, 5.0));
}
seed(420);
{
	let far = [[-60, 1420], [300, 1396], [700, 1430], [1080, 1400], [1460, 1424]]; let by = [[-60, 1960], [300, 1930], [700, 1950], [1080, 1900], [1460, 1930]];
	four.add(moon::laid(moon::shape([[-60, 1420], [300, 1396], [700, 1430], [1080, 1400], [1460, 1424], [1460, 1960], [-60, 1960]], [5, 6]), new_gradient(["#b06a4a", "#dba258", "#ecc98c"], #{ vertical: true })));
	for (t, i) in [0.0, 0.10, 0.22] { four.add(moon::sketch(moon::across(far, by, t), global::INK, 2.6 + i * 0.9)); four.add(moon::scrub(moon::part(moon::across(far, by, t + 0.02), 0.1 * i, 0.5 + 0.1 * i), moon::PLUM, 5.0 + i * 2.2)); }
	for t in moon::evenly(20, 0.0, 0.42, 0.9) { let a = random() * 0.8; four.add(moon::sketch(moon::part(moon::across(far, by, t), a, a + 0.12 + 0.2 * random()), if random() < 0.5 { global::INK } else { moon::CLAY }, 1.4 + 1.8 * t)); }
}
// A leg over its own back and down to a hand.
let four_leg = |l, k, colour| {
	let out = new_canvas(); let p = moon::vecs(l); let f = p[3];
	for i in 0..5 { let s = i - 2.0; out.add(mouth::finger([f + vec2(s * 7.0, 2.0) * k, f + vec2(s * 20.0, 22.0) * k, f + vec2(s * 31.0, 46.0 - s.abs() * 4.0) * k], [17.0 * k, 15.0 * k, 10.0 * k], colour, 24.0 * k)); }
	let mid = |a, b, t| [a.x + (b.x - a.x) * t, a.y + (b.y - a.y) * t];
	out.add(moon::limb([l[0], mid.call(p[0], p[1], 0.5), l[1]], [84.0 * k, 58.0 * k, 50.0 * k], colour));
	out.add(moon::limb([l[1], mid.call(p[1], p[2], 0.5), l[2]], [52.0 * k, 36.0 * k, 40.0 * k], colour));
	out.add(moon::limb([l[2], mid.call(p[2], p[3], 0.5), l[3]], [40.0 * k, 25.0 * k, 28.0 * k], colour));
	for (j, r) in [[1, 34.0], [2, 26.0]] { let c = p[j[0]]; let knob = mouth::closed([c + vec2(-j[1], 0.0) * k, c + vec2(0.0, -j[1] * 1.1) * k, c + vec2(j[1], 2.0) * k, c + vec2(2.0, j[1]) * k]); out.add(moon::coloured(knob, colour)); out.add(moon::shade(knob, vec2(-9.0, -7.0) * k, 5.0, 0.8, global::INK)); out.add(moon::sketch(knob, global::INK, 3.6)); for i in 0..4 { let a = -2.6 + i * 0.7; let d = vec2(a.cos(), a.sin()); if j[0] == 1 { out.add(moon::hair([c + d * j[1] * 0.9 * k, c + d * (j[1] + 24.0) * k], global::INK, 5.0)); } } }
	out
};
seed(430);
for l in [[[540, 820], [420, 520], [372, 1010], [350, 1390]], [[680, 820], [590, 440], [470, 960], [500, 1408]], [[880, 820], [980, 440], [1060, 960], [1010, 1404]], [[1040, 820], [1140, 520], [1180, 1010], [1205, 1390]]] { four.add(four_leg.call(l, 0.80, "#6e3547")); }
seed(440);
{
	// The city, by its roots.
	let lit = story::windows();
	for (d, i) in [[508, 330, 24, "#c98f62", moon::PLUM], [618, 380, 24, "#c98f62", moon::PLUM], [736, 390, 26, "#c98f62", moon::CLAY], [858, 380, 24, "#c98f62", moon::PLUM], [970, 330, 24, "#c98f62", moon::PLUM]] { four.add(mouth::hung_tower(vec2(d[0] + 58.0, 880.0), d[1] - 70.0, d[2] * 1.0, d[3], d[4], [])); }
	for (d, i) in [[508, 352, moon::TEAL], [622, 392, moon::GOLD], [738, 414, moon::TEAL], [854, 392, moon::GOLD], [968, 352, moon::TEAL]] { four.add(mouth::hung_tower(vec2(d[0] * 1.0, 880.0), d[1] * 1.0, 46.0, "#eed3a0", d[2], lit[i])); }
}
seed(450);
{
	let body = moon::shape([[330, 860], [390, 770], [520, 730], [700, 716], [900, 722], [1060, 752], [1150, 830], [1120, 910], [960, 940], [740, 948], [520, 940], [380, 920]], []);
	four.add(body.flood(#{ color: "#a14e3c" })); four.add(moon::coloured(body, new_gradient(["#c2683f", "#a14e3c", "#6e3547"], #{ vertical: true })));
	four.add(moon::shade(body, vec2(-40.0, -90.0), 10.0, 1.1, global::INK)); four.add(moon::shade(body, vec2(-20.0, -40.0), 8.0, 0.35, global::INK)); four.add(moon::sketch(body, global::INK, 5.0));
	// Its back, all knuckles.
	for (q, i) in moon::line([[372, 800], [520, 734], [700, 720], [900, 726], [1060, 758], [1140, 826]]).points_along(17) { let up = vec2(0.0, -1.0).rotated(q.angle); let on = vec2(1.0, 0.0).rotated(q.angle); four.add(mouth::tooth(q.position - on * 20.0 - up * 6.0, q.position + on * 20.0 - up * 6.0, q.position + up * (42.0 + 16.0 * random()) + on * 14.0, "#e3cfa2")); }
	for (q, i) in moon::line([[350, 900], [520, 936], [740, 946], [960, 938], [1130, 896]]).points_along(70) { let l = if i > 12 && i < 58 { 12.0 + 16.0 * random() } else { 26.0 + 40.0 * random() }; four.add(moon::hair([q.position - vec2(0.0, 46.0 * random()), q.position + vec2(-4.0, l * 0.5), q.position + vec2(moon::astray(12.0), l)], [global::INK, moon::PLUM, moon::CLAY, global::INK][i % 4], 5.0)); }
}
seed(460);
for l in [[[430, 850], [336, 380], [262, 1010], [196, 1470]], [[610, 860], [520, 330], [400, 1040], [420, 1500]], [[950, 860], [1040, 330], [1150, 1040], [1108, 1500]], [[1100, 850], [1236, 390], [1290, 1010], [1316, 1460]]] { four.add(four_leg.call(l, 1.0, mouth::FLESH)); }
seed(470);
{
	four.add(moon::limb([[440, 850], [340, 868], [276, 850], [246, 806]], [150.0, 110.0, 84.0, 70.0], "#a14e3c"));
	for i in 0..26 { let t = i / 25.0; let q = moon::line([[420, 910], [330, 920], [240, 896], [170, 840]]).points_along(26)[i].position; four.add(moon::hair([q, q + vec2(-6.0, 40.0), q + vec2(moon::astray(12.0), 80.0 + 50.0 * random())], [global::INK, moon::CLAY, global::INK, moon::PLUM][i % 4], 5.0)); }
	four.add(new_circle(vec2(236.0, 790.0), 130.0).flood(#{ color: "rgba(79, 192, 176, 0.25)" }, #{ soft: 70.0 }));
	four.add(mouth::skull(vec2(232.0, 806.0), 250.0, 0.16, "ram", moon::PALE));
}
seed(475);
four.add(moon::found(SUN, 326.0, 326.0, 0.2)); four.add(moon::found(vec2(740.0, 836.0), 418.0, 118.0, 0.0));
seed(480);
for (x, i) in [560, 800, 1050] { let at = vec2(x, 1690.0 - i * 26.0); four.add(mouth::crawling(at + vec2(4.0, -4.0), 205.0 + i * 24.0, 1.0)); four.add(moon::walker(at, 84.0, -1.0, if i == 2 { moon::RED } else { moon::TEAL }, true)); }
four.add(write_block(story::OVER, vec2(84.0, 100.0), 1230.0, bees::hand(44.0, 0.98, 0.0)).canvas.commit_to_editor("four.over"));
four.add(write_block("the window by the root is worth one, and each one on is twice the last", vec2(84.0, 1782.0), 960.0, aside(45.0)).canvas.commit_to_editor("four.aside"));
four.add(moon::moons(2, vec2(1230.0, 1810.0), 24.0).commit_to_editor("four.moons"));
journal_entry.add(leaf("moons_own_mouth_first_draft_4", four, 9803));

// ======== five: who it was ========

let five = new_canvas();
const FIVE_AT = vec2(700.0, 790.0);
const FIVE_K = 1020.0;
// How far open she is, `u` of the way down from the middle (-0.5 to 0.5).
fn five_gap(u) { 196.0 * ((u * PI()).cos().max(0.0)) ** 0.62 }
// A place on half her face, `x` out from where it's split.
fn five_f(side, x, u) { global::FIVE_AT + vec2(side * (five_gap(u) + x * 236.0 * (1.0 - (1.96 * u) ** 2).max(0.0) ** 0.42), u * global::FIVE_K) }
seed(510);
let crown = vec2(700.0, 236.0);
for i in 0..34 { let a = -PI() + (i + 0.5) * PI() / 34.0 + moon::astray(0.03); let d = vec2(a.cos(), a.sin()); five.add(moon::sketch(new_line(crown + d * (196.0 + 14.0 * random()), crown + d * (250.0 + 200.0 * random())), [moon::RED, moon::SAND, global::INK][i % 3], 4.0)); }
five.add(moon::black_moon(crown, 158.0));
let five_wash = new_canvas(); five_wash.keep_bare(new_circle(crown, 150.0), #{ reach: 10.0 });
let hems = [[[700, 330], [470, 400], [318, 640], [262, 900], [330, 1180], [250, 1420], [-80, 1590]], [[700, 230], [430, 268], [212, 520], [110, 800], [70, 1050], [0, 1210], [-120, 1290]]];
let veil = |side, t| moon::across(hems[0].map(|p| [700 + side * (700 - p[0]), p[1]]), hems[1].map(|p| [700 + side * (700 - p[0]), p[1]]), t);
seed(520);
for side in [-1.0, 1.0] {
	for t in moon::evenly(7, 0.10, 0.94, 0.3) { five_wash.add(moon::part(veil.call(side, t), 0.0, 0.72), moon::wash(moon::TEAL, 25.0)); five_wash.add(moon::part(veil.call(side, t), 0.66, 1.0), moon::wash(moon::SAND, 25.0)); }
	for t in [0.3, 0.7] { five_wash.add(moon::part(veil.call(side, t), 0.1, 0.7), moon::wash(global::INK, 15.0)); five_wash.add(moon::part(veil.call(side, t), 0.72, 1.0), moon::wash(moon::CLAY, 16.0)); }
}
five.add(five_wash);
for side in [-1.0, 1.0] {
	for t in [0.05, 0.22, 0.42, 0.62, 0.82, 0.96] { five.add(moon::scrub(moon::part(veil.call(side, t), 0.05 + 0.1 * random(), 0.66 + 0.2 * random()), global::INK, 11.0)); }
	for t in moon::evenly(26, 0.0, 1.0, 0.9) { let a = 0.3 * random(); five.add(moon::sketch(moon::part(veil.call(side, t), a, a + 0.4 + 0.3 * random()), global::INK, 1.8 + 1.6 * random())); }
	for t in moon::evenly(10, 0.0, 1.0, 0.9) { five.add(moon::sketch(moon::part(veil.call(side, t), 0.72 + 0.1 * random(), 1.0), moon::CLAY, 2.2)); }
	for t in [0.0, 1.0] { five.add(moon::sketch(veil.call(side, t), global::INK, 5.4)); }
	for q in moon::part(veil.call(side, 0.05), 0.10, 0.78).points_along(54) { let n = vec2(0.0, 1.0).rotated(q.angle); five.add(moon::sketch(new_curve([q.position - n * 9.0, q.position + vec2(3.0, 0.0).rotated(q.angle), q.position + n * 9.0]), "#e0a83c", 3.2)); }
}
seed(530);
{
	// What's in there.
	let rim = []; for i in 0..=40 { let u = -0.5 + i / 40.0; rim.push(five_f(-1.0, 0.0, u)); } for i in 0..=40 { let u = 0.5 - i / 40.0; rim.push(five_f(1.0, 0.0, u)); }
	let maw = new_polyline(rim, #{ closed: true });
	five.add(maw.flood(#{ color: global::NIGHT }));
	five.add(maw.hatch(13.0, #{ angle: 1.3, roughness: 40.0, bow: 10.0 }), new_style(moon::scratch("#12424c", 1.6), moon::again(2, 7.0)));
	for (k, i) in [0.80, 0.60, 0.42, 0.26] { let o = []; for j in 0..=26 { let a = j * PI() / 13.0 + 0.3 * i; o.push(FIVE_AT + vec2(a.cos() * 180.0 * k, a.sin() * 480.0 * k)); } five.add(moon::sketch(new_curve(o), ["#1d6b6c", "#2a8783", "#8c1f2a", moon::RED][i], 5.0)); }
	five.add(new_ellipse(FIVE_AT, 34.0, 100.0).flood(#{ color: "rgba(230, 90, 40, 0.75)" }, #{ soft: 30.0 }));
	for i in 0..60 { let u = random_range(-0.44, 0.44); let p = FIVE_AT + vec2(moon::astray(five_gap(u) * 0.8), u * FIVE_K); five.add(new_circle(p, 1.0 + 2.2 * random() ** 3).flood(#{ color: "#dff1df" })); }
	// Her tongue, and who's come up it.
	let l = [[700, 900], [690, 1080], [716, 1260], [668, 1420], [560, 1530], [440, 1540]];
	let wide = [40.0, 92.0, 126.0, 138.0, 112.0, 24.0];
	let road = new_tube(moon::vecs(l), wide, #{ caps: "round" });
	five.add(road.flood(#{ color: "#a8272a" })); five.add(moon::coloured(road, new_gradient(["#5a1626", moon::RED, "#d4603e"], #{ vertical: true })));
	five.add(moon::shade(road, vec2(-34.0, -20.0), 8.0, 0.7, global::INK));
	five.add(moon::scrub(moon::edge_of(l, wide, 0.0), "#5a1626", 7.0));
	five.add(moon::sketch(road, global::INK, 4.6));
	for q in moon::line(l).points_along(26) { let n = vec2(0.0, 1.0).rotated(q.angle); for s in [-1.0, 1.0] { five.add(moon::sketch(new_curve([q.position + n * s * 18.0, q.position + n * s * 32.0 + vec2(6.0, 0.0).rotated(q.angle), q.position + n * s * 46.0]), "#5a1626", 2.2)); } }
	seed(535);
	for side in [-1.0, 1.0] {
		let q = |x, u| five_f(side, x, u);
		// Half her face, on its hinge.
		let edge = []; for i in 0..=40 { edge.push(q.call(0.0, -0.5 + i / 40.0)); } for i in 0..=40 { edge.push(q.call(1.0, 0.5 - i / 40.0)); }
		let half = new_polyline(edge, #{ closed: true });
		five.add(half.flood(#{ color: "#f1dcb0" }, #{ ragged: 1.5 })); 
		five.add(new_curve([q.call(0.86, -0.24), q.call(0.90, 0.02), q.call(0.78, 0.24)]), moon::wash(moon::CLAY, 15.0));
		five.add(new_curve([q.call(0.30, -0.30), q.call(0.62, -0.26)]), moon::wash(moon::SAND, 14.0));
		five.add(new_curve([q.call(0.18, -0.10), q.call(0.52, -0.115), q.call(0.84, -0.09)]), moon::wash(moon::PLUM, 12.0));
		five.add(new_curve([q.call(0.20, 0.36), q.call(0.50, 0.30), q.call(0.80, 0.18)]), moon::wash(moon::PLUM, 11.0));
		five.add(moon::shade(half, vec2(-side * 52.0, -26.0), 9.0, 0.7 * side, moon::CLAY)); five.add(moon::shade(half, vec2(-side * 24.0, -10.0), 7.0, -0.9 * side, global::INK));
		for i in 0..30 { let u = -0.42 + 0.84 * i / 29.0; five.add(moon::hair([q.call(1.0, u), q.call(0.82, u + 0.008), q.call(0.66 - 0.16 * random(), u + 0.002)], global::INK, 2.8)); }
		// An eye: one down still, the other not.
		if side < 0.0 {
			five.add(moon::sketch(new_curve([q.call(0.16, -0.075), q.call(0.34, -0.052), q.call(0.60, -0.052), q.call(0.86, -0.088)]), global::INK, 7.0));
			for i in 0..11 { let t = i / 10.0; let u = -0.072 + 0.10 * t * (1.0 - t); five.add(moon::hair([q.call(0.18 + 0.66 * t, u), q.call(0.16 + 0.72 * t, u + 0.020), q.call(0.12 + 0.82 * t, u + 0.034)], global::INK, 4.4)); }
		} else {
			let up = [q.call(0.14, -0.070), q.call(0.32, -0.112), q.call(0.60, -0.118), q.call(0.88, -0.086)]; let low = [q.call(0.88, -0.086), q.call(0.62, -0.050), q.call(0.34, -0.044), q.call(0.14, -0.070)];
			let white = new_polyline(mouth::along(up, 16) + mouth::along(low, 16), #{ closed: true });
			five.add(white.flood(#{ color: global::NIGHT }));
			let c = q.call(0.50, -0.082); let iris = new_circle(c, 32.0).intersect(white);
			five.add(iris.flood(#{ color: new_gradient(["#ffe58a", "#f0a030", moon::RED], #{ center: c, radius: 34.0 }) }));
			for i in 0..18 { let a = i * PI() / 9.0; let d = vec2(a.cos(), a.sin()); if white.contains(c + d * 29.0) { five.add(moon::sketch(new_line(c + d * 13.0, c + d * 28.0), "#8c1f2a", 1.8)); } }
			five.add(new_ellipse(c, 6.0, 27.0).flood(#{ color: global::NIGHT }));
			five.add(moon::sketch(new_curve(up), global::INK, 7.0)); five.add(moon::sketch(new_curve(low), global::INK, 3.6));
		}
		five.add(moon::sketch(new_curve([q.call(0.20, -0.128), q.call(0.52, -0.146), q.call(0.84, -0.120)]), global::INK, 2.6));
		five.add(moon::scrub(new_curve([q.call(0.10, -0.158), q.call(0.46, -0.200), q.call(0.92, -0.160)]), global::INK, 8.0));
		five.add(moon::sketch(new_curve([q.call(0.12, -0.03), q.call(0.10, 0.03), q.call(0.22, 0.066), q.call(0.17, 0.092), q.call(0.02, 0.086)]), global::INK, 4.0));
		five.add(new_curve([q.call(0.02, 0.196), q.call(0.20, 0.200), q.call(0.42, 0.212)]), moon::wet(moon::RED, 8.0));
		five.add(new_curve([q.call(0.02, 0.226), q.call(0.18, 0.230), q.call(0.36, 0.220)]), moon::wash(moon::RED, 9.0));
		five.add(moon::sketch(new_curve([q.call(0.0, 0.208), q.call(0.20, 0.210), q.call(0.46, 0.212)]), global::INK, 4.0));
		five.add(moon::sketch(new_curve([q.call(0.0, 0.178), q.call(0.14, 0.180), q.call(0.44, 0.208)]), global::INK, 2.4));
		five.add(moon::sketch(new_curve([q.call(0.04, 0.248), q.call(0.18, 0.250), q.call(0.32, 0.240)]), global::INK, 2.6));
		for i in 0..4 { five.add(moon::sketch(new_curve([q.call(0.10 + 0.13 * i, 0.300 - 0.012 * i), q.call(0.12 + 0.13 * i, 0.335 - 0.016 * i)]), moon::TEAL, 4.4)); }
		// What's run out of the eyes.
		for x in [0.34, 0.50, 0.64] { let long = 0.10 + 0.14 * random(); five.add(new_tube([q.call(x, -0.040), q.call(x + 0.02, 0.02), q.call(x, long)], [2.0, 5.0, 7.0], #{ caps: "round" }).flood(#{ color: global::NIGHT })); }
		five.add(moon::sketch(new_polyline(edge.extract(41..=81)), global::INK, 5.0));
		// The gum she's split along.
		let gum = []; for i in 0..=24 { gum.push(q.call(0.0, -0.47 + 0.94 * i / 24.0)); }
		five.add(new_tube(gum, 24.0).flood(#{ color: "#8c1f2a" }, #{ ragged: 2.5 })); five.add(moon::scrub(new_curve(gum), "#5a1626", 7.0)); five.add(moon::sketch(new_curve(gum).translated(vec2(side * 12.0, 0.0)), global::INK, 3.6));
	}
	seed(540);
	let rows = story::teeth();
	for (row, r) in rows { let side = if r == 0 { -1.0 } else { 1.0 };
		for (letter, i) in row {
			let y = 442.0 + 77.0 * i + 38.5 * r; let u = |y| (y - FIVE_AT.y) / FIVE_K; let long = (five_gap(u.call(y)) * 0.94).max(96.0);
			let a = five_f(side, 0.0, u.call(y - 36.0)); let b = five_f(side, 0.0, u.call(y + 36.0)); let root = (a + b) * 0.5;
			five.add(mouth::clean_tooth(a, b, vec2(root.x - side * long, y + 8.0), mouth::BONE));
			five.add(moon::cut_letter(letter, vec2(root.x - side * 42.0, y + 1.0), 56.0, global::INK));
		}
	}
	for (d, i) in [[690, 1330, 50], [664, 1440, 70], [402, 1606, 104]] { five.add(moon::walker(vec2(d[0], d[1]), d[2] * 1.0, 1.0, if i == 2 { moon::RED } else { moon::PALE }, true)); }
}
seed(550);
for side in [-1.0, 1.0] { five.add(mouth::horn(moon::vecs([[128, 318], [270, 290], [340, 172], [280, 56], [186, 46]]).map(|q| vec2(700.0 + side * q.x, q.y)), 74.0, "#6a4236")); for x in [150.0, 178.0] { five.add(moon::gilded([vec2(700.0 + side * x, 276.0 + (x - 150.0) * -0.2), vec2(700.0 + side * (x + 7.0), 314.0), vec2(700.0 + side * (x + 2.0), 352.0 - (x - 150.0) * 0.2)], 15.0)); } }
{ let brow = []; for i in 0..=14 { let t = i / 7.0 - 1.0; brow.push(vec2(700.0 + t * 300.0, 336.0 + 140.0 * t * t)); } five.add(moon::gilded(brow, |t| 12.0 + 22.0 * (t * PI()).sin())); for q in new_curve(brow).points_along(19) { let l = 12.0 + 14.0 * random(); five.add(moon::sketch(new_line(q.position + vec2(0.0, 12.0), q.position + vec2(0.0, 12.0 + l)), global::INK, 1.8)); five.add(mouth::tooth(q.position + vec2(-7.0, 12.0 + l), q.position + vec2(7.0, 12.0 + l), q.position + vec2(0.0, 36.0 + l), mouth::BONE)); } }
seed(555);
five.add(moon::found(FIVE_AT, 430.0, 512.0, 0.0)); five.add(moon::found(crown, 164.0, 164.0, 0.3));
five.add(write_block(story::LOOKED, vec2(170.0, 1640.0), 1070.0, bees::hand(46.0, 0.98, 0.0)).canvas.commit_to_editor("five.looked"));
five.add(write_block("shut her, and read down", vec2(850.0, 1462.0), 300.0, aside(45.0)).canvas.commit_to_editor("five.aside"));
five.add(moon::moons(1, vec2(1296.0, 1816.0), 25.0).commit_to_editor("five.moons"));
journal_entry.add(leaf("moons_own_mouth_first_draft_5", five, 9804));

// ======== six: the moon ========

let six = new_canvas();
const SIX_AT = vec2(700.0, 700.0);
fn six_p(a, r) { global::SIX_AT + vec2(a.cos(), a.sin()) * r }
seed(610);
for i in 0..6 { six.add(ring(SIX_AT, 600.0 + 14.0 * i, i * 1.1, 1.4), moon::wash([moon::SAND, moon::CLAY][i % 2], 26.0)); }
for i in 0..90 { let a = i * PI() / 45.0 + moon::astray(0.03); six.add(moon::sketch(new_line(six_p(a, 590.0 + 20.0 * random()), six_p(a, 625.0 + 60.0 * random())), [moon::RED, global::INK, moon::CLAY][i % 3], 3.0)); }
{
	// Its shell, and then what it was shut on.
	let crust = new_circle(SIX_AT, 584.0);
	six.add(crust.flood(#{ color: "#ecdcb4" }, #{ ragged: 5.0 }));
	for i in 0..5 { six.add(ring(SIX_AT, 552.0, i * 1.3 + 0.2, 1.0), moon::wash([moon::SAND, moon::TEAL, moon::PLUM][i % 3], 15.0)); }
	six.add(moon::shade(crust, vec2(-60.0, -50.0), 10.0, 0.8, global::INK)); six.add(moon::shade(crust, vec2(-22.0, -16.0), 8.0, 2.2, global::INK));
	for i in 0..26 { let a = random() * 6.28; let r = 8.0 + 16.0 * random(); let c = six_p(a, 552.0 + moon::astray(14.0)); six.add(moon::sketch(ring(c, r, 2.4, 4.6), global::INK, 2.6)); six.add(moon::scrub(ring(c, r * 0.7, 2.6, 2.4), moon::CLAY, 3.0)); }
	six.add(moon::sketch(ring(SIX_AT, 584.0, 0.4, 6.4), global::INK, 5.4));
	let lip = []; for j in 0..=52 { let a = j * PI() / 26.0; lip.push(six_p(a, 512.0 + 16.0 * (j % 2) + 10.0 * random())); }
	let gullet = new_polyline(lip, #{ closed: true });
	six.add(gullet.flood(#{ color: global::NIGHT })); six.add(moon::sketch(gullet, global::INK, 5.0));
	six.add(new_circle(SIX_AT, 500.0).hatch(15.0, #{ angle: -0.9, roughness: 60.0, bow: 14.0 }), new_style(moon::scratch("#12424c", 1.7), moon::again(2, 9.0)));
}
seed(620);
{
	let radii = [486.0, 398.0, 316.0, 238.0, 164.0];
	for i in [4, 3, 2, 1, 0] {
		let word = story::WORDS[i]; let r = radii[i]; let n = word.len(); let deep = [122.0, 112.0, 104.0, 86.0, 70.0][i]; let wide = [86.0, 80.0, 76.0, 58.0, 50.0][i] / r;
		// A gum, and the small ones nobody counts.
		six.add(moon::scrub(ring(SIX_AT, r + 6.0, i * 1.0, 6.5), ["#7a1f2c", "#5a1626"][i % 2], 9.0));
		six.add(moon::sketch(ring(SIX_AT, r - 8.0, i * 1.7, 6.3), [moon::RED, moon::TEAL][i % 2], 4.0));
		let small = (r * 0.42).to_int();
		for j in 0..small { let a = -PI() / 2.0 + j * 2.0 * PI() / small; six.add(new_tube([six_p(a, r + 4.0), six_p(a + 0.01, r - 12.0), six_p(a, r - 24.0 - 9.0 * random())], [6.0, 4.0, 0.5]).flood(#{ color: ["#2a8783", "#1d6b6c"][j % 2] })); }
		for j in 0..n {
			let a = -PI() / 2.0 + (j + 0.5) * 2.0 * PI() / n; let gold = j + 1 == story::GILT[i];
			six.add(mouth::clean_tooth(six_p(a - wide / 2.0, r + 6.0), six_p(a + wide / 2.0, r + 6.0), six_p(a + 0.05, r - deep), if gold { "#f0b429" } else { mouth::BONE }));
			if gold { six.add(new_tube([six_p(a - wide * 0.12, r - 6.0), six_p(a - wide * 0.05, r - deep * 0.5)], [7.0, 2.0], #{ caps: "round" }).flood(#{ color: "#fff3c4" })); }
		}
	}
	// The bottom of it.
	six.add(new_circle(SIX_AT, 92.0).flood(#{ color: "rgba(214, 72, 40, 0.8)" }, #{ soft: 50.0 }));
	for i in 0..3 { six.add(moon::sketch(ring(SIX_AT, 96.0 - 22.0 * i, i * 2.0, 5.6), [moon::RED, moon::GOLD, moon::RED][i], 4.0)); }
	six.add(new_circle(SIX_AT, 60.0).flood(#{ color: "#f6c64f" }, #{ ragged: 3.0 })); six.add(moon::sketch(ring(SIX_AT, 60.0, 1.0, 6.4), global::INK, 4.0));
	six.add(moon::walker(SIX_AT + vec2(-14.0, 44.0), 88.0, 1.0, moon::RED, false));
	// The crack it started with.
	let crack = moon::vecs([[706, 96], [690, 150], [716, 196], [694, 236], [712, 292], [692, 340], [710, 390], [694, 440], [706, 500], [700, 580]]);
	six.add(new_tube(new_polyline(crack), |t| 13.0 * (1.0 - t) + 2.5).flood(#{ color: "#ffe9a8" }, #{ ragged: 1.5 }));
	for (q, i) in crack { if i < 7 { let s = if i % 2 == 0 { 1.0 } else { -1.0 }; six.add(new_tube([q, q + vec2(s * 14.0, 6.0), q + vec2(s * 30.0, -8.0)], [4.0, 3.0, 0.6]).flood(#{ color: "#ffe9a8" })); } }
}
seed(630);
// And whatever's opening it, from the inside.
for (d, i) in [[0.02, 1], [0.16, 1], [0.30, 1], [0.44, 1], [1.00, 1], [1.14, 1], [1.27, 1], [2.14, -1], [2.00, -1], [1.87, -1], [2.70, -1], [2.84, -1], [2.98, -1], [3.12, -1], [3.66, -1], [3.81, -1], [3.96, -1], [5.47, 1], [5.62, 1], [5.77, 1]] {
	let a = d[0]; let s = d[1] * 0.02;
	six.add(mouth::finger([six_p(a - s, 478.0), six_p(a + s * 1.4, 540.0), six_p(a + s * 1.6, 598.0), six_p(a, 646.0)], [40.0, 45.0, 37.0, 25.0], ["#7c3f3c", mouth::FLESH, "#6e3547"][i % 3], 34.0));
}
seed(635);
six.add(moon::found(SIX_AT, 590.0, 590.0, 0.0)); six.add(moon::found(SIX_AT, 400.0, 400.0, 0.5));
for i in 0..5 { let c = vec2(826.0 + i * 116.0, 1800.0); six.add(moon::black_moon(c, 48.0)); six.add(new_circle(c, 33.0).flood(#{ color: "#f1e2bd" }, #{ ragged: 1.5 })); }
seed(640);
six.add(write_block(story::SHUT, vec2(84.0, 1470.0), 620.0, bees::hand(46.0, 0.98, 0.0)).canvas.commit_to_editor("six.shut"));
six.add(write_block("one moon is outermost. go in from the crack, round with the sun, as far as the gold", vec2(790.0, 1470.0), 530.0, aside(45.0)).canvas.commit_to_editor("six.aside"));
six.add(write_line("and now she is", vec2(800.0, 1720.0), aside(45.0)).commit_to_editor("six.is"));
journal_entry.add(leaf("moons_own_mouth_first_draft_6", six, 9805));
