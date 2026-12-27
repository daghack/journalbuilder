// The Moon's Own Mouth: the six stops of The Moon's Own Country, gone back
// over from the last to the first by somebody who left too much there, and
// each with what was in it all along come out. It's their own sketchbook:
// pen and ink, done in front of the thing, on paper that's been wet, folded
// and slept on. What's hidden, and how, is in lib/moons_own_mouth_story, and
// checks/moons_own_mouth reads it back.
import "lib/moons_own_mouth_life" as life;
import "lib/moons_own_mouth" as mouth;
import "lib/moons_own_mouth_story" as story;
import "lib/one_too_many" as otm;

const W = 1400.0;
const H = 1900.0;

fn leaf(name, drawn, k, side, through, down, wet) { life::leaf(name, drawn, k, side, through, down, mouth::script(46.0, "rgba(94, 62, 36, 0.15)", 0.040), wet) }
fn across(a, b, t) { let p = new_curve(life::pts(a)).points_along(12); let q = new_curve(life::pts(b)).points_along(12); let o = []; for i in 0..12 { o.push(p[i].position + (q[i].position - p[i].position) * t); } o }
// What's been drawn on its own, put down over what's behind it.
fn put(x) { this.add(x.c, #{ covers: x.s, reach: 0.0 }); }
// The way a finger's bent: which side of it is the inside.
fn inside(p) { let a = p[1] - p[0]; let b = p[p.len() - 1] - p[1]; if a.x * b.y - a.y * b.x > 0.0 { 1.0 } else { -1.0 } }

// ======== one: the one that hangs ========

let one = new_canvas();
// The left as it's drawn; the right the same, folded closer in.
fn one_w(side, x, y) { if side < 0.0 { vec2(x * 1.0, y * 1.0) } else { vec2(930.0 + (930.0 - x) * 0.50, y * 1.0) } }
seed(110);
one.add(mouth::seal(vec2(930.0, 1098.0), 236.0, 7, 3, PI() / 2.0));
one.add(life::ground(vec2(930.0, 560.0), 700.0, 760.0, 0.8));
seed(120);
// What it hangs from.
one.put(life::limb(life::pts([[520, 74], [800, 90], [1080, 82], [1460, 62]]), [30.0, 27.0, 28.0, 30.0], life::SKIN, #{ cords: 3 }));
for side in [-1.0, 1.0] {
	let m = |list| list.map(|p| one_w(side, p[0], p[1]));
	let along = |list, n| new_curve(m.call(list)).points_along(n).map(|q| q.position);
	let edge = along.call([[850, 800], [740, 880], [640, 905], [470, 870], [330, 790], [190, 730], [70, 640]], 30);
	for l in [[[70, 640], [150, 520], [118, 420], [95, 330]], [[95, 330], [214, 296], [262, 212], [300, 110]], [[300, 110], [470, 236], [700, 246], [880, 150]]] { for q in along.call(l, 18) { edge.push(q); } }
	for q in along.call([[880, 150], [858, 330], [846, 560], [850, 800]], 14) { edge.push(q); }
	let skin = life::sharp(edge);
	for t in [[236, 640, 15], [760, 742, 19], [214, 420, 9]] { let c = one_w(side, t[0], t[1]); let o = []; for i in 0..9 { let a = i * 0.698; o.push(c + vec2(a.cos() * 0.6, a.sin() * 1.5) * t[2] * random_range(0.6, 1.2)); } skin = skin.subtract(life::closed(o)); }
	let bones = [[[330, 790], [180, 740], [70, 640]], [[330, 790], [205, 590], [95, 330]], [[330, 790], [345, 420], [300, 110]], [[850, 800], [852, 480], [880, 150]]];
	let dark = [life::sweep(m.call([[850, 790], [640, 890], [470, 850], [330, 780]]), 95.0, 0.86), life::sweep(m.call([[850, 200], [830, 500], [840, 780]]), 80.0, 0.8), life::sweep(m.call([[310, 130], [590, 226], [860, 160]]), 60.0, 0.7)];
	let creases = [];
	for i in 0..3 { let n = if i == 2 { 6 } else { 3 }; for j in 0..n { let t = (j + 0.5) / n + life::off(0.05); let l = across(bones[i].map(|p| { let q = one_w(side, p[0], p[1]); [q.x, q.y] }), bones[i + 1].map(|p| { let q = one_w(side, p[0], p[1]); [q.x, q.y] }), t); dark.push(life::sweep(l.extract(0..6 + (random() * 6.0).to_int()), 46.0 * (if side > 0.0 { 0.6 } else { 1.0 }), random_range(0.62, 0.90))); creases.push(l.extract((random() * 3.0).to_int()..9 + (random() * 3.0).to_int())); } }
	for b in bones.extract(0..3) { let l = m.call(b); dark.push(life::sweep(l.map(|q| q + vec2(14.0, 10.0)), 40.0, 0.85)); }
	let wing = life::study(skin, mouth::TEAL_INK, dark, #{ gap: 5.2, wash: 0.13, lie: |p| (p - one_w(side, 330.0, 790.0)).angle() + 1.35 }, 2.4);
	for l in creases { wing.c.add(life::line(l, 1.5)); }
	one.put(wing);
	// Its veins, let up through it.
	let veins = new_canvas(); for i in 0..26 { let b = bones[1 + (random() * 2.0).to_int()]; let l = m.call(b); let c = new_curve(l); let q = c.point_at(c.length() * random_range(0.2, 0.9)); let d = vec2(if side < 0.0 { 1.0 } else { -1.0 }, random_range(-0.7, 0.3)).normalized(); let at = q.position; let o = [at]; for j in 0..7 { d = d.rotated(life::off(0.5)); at += d * random_range(14.0, 30.0); o.push(at); } veins.add(new_curve(o), life::nib(life::PEN, random_range(0.35, 0.6))); } one.add(life::within(veins, skin));
	let k = if side > 0.0 { 0.72 } else { 1.0 };
	for b in bones.extract(0..3) { let l = m.call(b); let c = new_curve(l); let p = [l[0], c.point_at(c.length() * 0.45).position, c.point_at(c.length() * 0.78).position, l[2]]; one.put(life::finger(p, 27.0 * k, inside(p), #{ nail: -1.0 })); }
	let p = m.call([[866, 806], [610, 930], [326, 784]]); one.put(life::arm(p[0], p[1], p[2], 104.0 * k, #{}));
	let p = m.call([[338, 788], [306, 834], [318, 884]]); one.put(life::finger(p, 30.0 * k, inside(p), #{ nail: -1.0 }));
	// Hair on the arm.
	let roots = []; for q in new_curve(m.call([[866, 836], [760, 906], [640, 924], [500, 886]])).points_along(90) { roots.push([q.position - vec2(0.0, 30.0 * random()), vec2(-side * 0.25, 1.0).normalized()]); } one.add(life::fur(roots, 30.0, life::PEN, 0.8));
}
seed(130);
{
	for s in [-1.0, 1.0] {
		one.put(life::limb(life::pts([[930 + s * 40, 480], [930 + s * 66, 350], [930 + s * 40, 236], [930 + s * 50, 116]]), [104.0, 88.0, 48.0, 40.0, 34.0, 28.0, 36.0], life::HIDE, #{ cords: 3 }));
		for i in 0..4 { let x = 930.0 + s * 50.0 + (i - 1.5) * 25.0; one.put(life::finger([vec2(930.0 + s * 50.0 + (i - 1.5) * 12.0, 138.0), vec2(x, 98.0), vec2(x + 3.0, 60.0)], 19.0, 1.0, #{ nail: 0.0 })); one.put(life::claw(vec2(x + 3.0, 60.0), vec2(x + 9.0, 84.0), vec2(x + 3.0, 116.0), 13.0)); }
	}
	let body = life::closed(life::pts([[862, 404], [930, 380], [998, 404], [1014, 540], [1050, 660], [1030, 790], [1000, 880], [930, 910], [860, 880], [830, 790], [810, 660], [846, 540]]));
	let dark = [life::turning(body, 78.0, 0.92), life::sweep(life::pts([[930, 420], [926, 620], [932, 850]]), 20.0, 0.6), life::sweep(life::pts([[872, 470], [930, 500], [990, 470]]), 40.0, 0.8)]; let ribs = new_canvas();
	for i in 0..8 { let y = 520.0 + i * 41.0; let w = 74.0 + i * 5.0; for s in [-1.0, 1.0] { let r = |d| [vec2(930.0 + s * 8.0, y + 20.0 + d), vec2(930.0 + s * w * 0.6, y + 6.0 + d), vec2(930.0 + s * w * 1.05, y - 30.0 + d)]; dark.push(life::sweep(r.call(12.0), 14.0, 0.7)); ribs.add(life::line(r.call(0.0), 2.0)); ribs.add(life::line(r.call(18.0), 1.2)); } }
	let q = life::study(body, life::HIDE, dark, #{ gap: 4.4, lie: 0.15 }, 2.4); q.c.add(life::within(ribs, body)); one.put(q);
	// Its fur, hanging the wrong way up.
	let roots = []; for i in 0..620 { let y = random_range(390.0, 500.0); let x = 930.0 + life::off(70.0); if random() < 0.55 { y = random_range(800.0, 905.0); x = 930.0 + life::off(98.0); } else if random() < 0.3 { y = random_range(480.0, 800.0); x = 930.0 + (if random() < 0.5 { -1.0 } else { 1.0 }) * random_range(76.0, 104.0); } roots.push([vec2(x, y), vec2((x - 930.0) * 0.003, 1.0).normalized()]); }
	one.add(life::fur(roots.extract(0..460), 66.0, life::PEN, 0.9));
}
seed(140);
one.put(life::skull(vec2(930.0, 1052.0), 330.0, PI() + 0.06, [[0.115, -0.36], [0.22, -0.58], [0.42, -0.70], [0.62, -0.62], [0.70, -0.40]], 0.05));
seed(150);
// Everybody it's been, by a cord each.
for (d, i) in [[1062, 356, 176, -0.07], [1214, 402, 186, 0.09], [1092, 600, 172, 0.12], [1236, 640, 168, -0.11]] {
	let at = vec2(d[0], d[1]); let k = d[2] * 1.0; let m = |side, x, y| at + vec2(side * x * k * 0.36, y * k).rotated(d[3]);
	one.put(mouth::rope([m.call(1.0, 0.0, -0.44), m.call(1.0, 0.04, -0.62), vec2(d[0] + 3.0, 196.0 + i * 5.0)], 5.0, ()));
	let face = life::visage(m, k, #{ eyes: ["shut", "shut"], gap: 3.0 });
	// Where it was cut round, dried.
	let drip = []; for j in 0..26 { let a = 0.35 + j * 0.095; let e = m.call(1.0, a.cos() * 0.80, a.sin() * 0.44); drip.push([e, vec2(life::off(0.1), 1.0).normalized()]); }
	one.put(#{ c: life::fur(drip, k * 0.18, life::PEN, 0.9), s: face.s }); one.put(face); one.add(life::edged(face.s, 2.4));
	let hook = m.call(1.0, 0.0, -0.44); one.add(new_circle(hook, 4.5).flood(#{ color: life::SOOT }));
	for s in [-1.0, 1.0] { for j in 0..4 { let e = m.call(s, 0.14 + 0.13 * j, 0.282); one.add(new_line(e + vec2(-1.0, -8.0), e + vec2(1.5, 8.0)), life::nib(life::PEN, 0.6)); } }
}
seed(160);
{
	// The square, sewn on the wing.
	for (ch, i) in story::square() {
		let c = vec2(432.0 + (i % 4) * 108.0, 330.0 + (i / 4) * 108.0) + vec2(life::off(4.0), life::off(4.0)); let turn = life::off(0.05);
		one.put(mouth::scrap(c, 88.0, 88.0, turn)); one.add(mouth::cut(ch, c, 62.0, "#1c100b"));
		for q in [[-1, -1], [1, -1], [1, 1], [-1, 1]] { let e = c + vec2(q[0], q[1]) * 38.0; one.add(mouth::stitch(e, e + vec2(q[0], q[1]) * 15.0)); }
	}
	// And the hide that goes on it, on its sticks, horns up.
	let o = vec2(112.0, 1046.0); let s = 62.0; let big = s * 4.0;
	one.add(life::ground(o + vec2(big, big) * 0.5 + vec2(26.0, 30.0), big * 1.45, big * 1.45, 0.7));
	for l in [[[-0.13, -0.05], [1.13, -0.03]], [[-0.12, 1.04], [1.13, 1.05]], [[-0.05, -0.13], [-0.04, 1.13]], [[1.04, -0.12], [1.05, 1.13]]] { let a = o + vec2(l[0][0], l[0][1]) * big; let b = o + vec2(l[1][0], l[1][1]) * big; one.put(life::limb([a, (a + b) * 0.5 + vec2(life::off(4.0), life::off(4.0)), b], [16.0, 14.0, 15.0], life::SKIN, #{ gap: 3.0, cords: 1 })); }
	let edge = []; for q in [[0, 0, 1, 0], [1, 0, 1, 1], [1, 1, 0, 1], [0, 1, 0, 0]] { for i in 0..6 { let t = i / 6.0; let sag = 0.035 * (t * PI() * 2.0).sin().abs(); let n = vec2(q[1] - q[3], q[2] - q[0]); edge.push(o + (vec2(q[0] + (q[2] - q[0]) * t, q[1] + (q[3] - q[1]) * t) + n * (sag - 0.02)) * big); } }
	let hide = life::closed(edge); let dark = [life::turning(hide, 46.0, 0.8)]; for i in 0..7 { let a = o + vec2(random(), random()) * big; dark.push(life::sweep([a, a + vec2(life::off(50.0), life::off(50.0)), a + vec2(life::off(90.0), life::off(90.0))], 18.0, 0.55)); }
	one.put(life::study(hide, life::SKIN, dark, #{ gap: 4.2, lie: 0.5 }, 2.2));
	for i in 0..6 { let t = (i + 0.5) / 6.0; for e in [[vec2(t, 0.05), vec2(t + 0.03, -0.055)], [vec2(t, 0.95), vec2(t - 0.03, 1.055)], [vec2(0.05, t), vec2(-0.055, t + 0.03)], [vec2(0.95, t), vec2(1.055, t - 0.03)]] { one.add(mouth::stitch(o + e[0] * big, o + e[1] * big)); } }
	for x in [0.34, 0.66] { let w = if x < 0.5 { -1.0 } else { 1.0 }; one.put(life::horn([o + vec2(x * big, -4.0), o + vec2(x * big + w * 24.0, -30.0), o + vec2(x * big + w * 26.0, -58.0), o + vec2(x * big + w * 10.0, -82.0)], 24.0, life::HORN, 2.8)); }
	for h in story::HOLES { let c = o + vec2((h[1] + 0.5) * s, (h[0] + 0.5) * s); let r = []; for i in 0..14 { let a = i * 0.4488; r.push(c + vec2(a.cos(), a.sin()) * 23.0 * random_range(0.84, 1.12)); } let hole = life::closed(r); one.add(hole.flood(#{ color: life::PEN }, #{ ragged: 1.2 })); one.add(new_tube(hole, 8.0), life::nib(life::PEN, 0.6)); for i in 0..7 { let a = i * 0.9 + 0.3; let d = vec2(a.cos(), a.sin()); one.add(life::line([c + d * 23.0, c + d * random_range(28.0, 38.0)], 2.0)); } }
}
seed(165);
one.add(new_line(vec2(930.0, 20.0), vec2(934.0, 1400.0)), life::lead(1.8)); one.add(new_ellipse(vec2(930.0, 1080.0), 130.0, 190.0), life::lead(1.8));
one.add(new_line(vec2(70.0, 1000.0), vec2(1330.0, 1004.0)), life::lead(1.4)); for x in [70.0, 930.0, 1330.0] { one.add(new_line(vec2(x, 988.0), vec2(x, 1018.0)), life::nib(life::PEN, 0.6)); }
seed(170);
let title = otm::hand(otm::capitals(), 116.0, new_brush_style("#1a0f0b", "Rough Ink", #{ brush_size: 3.4, min_pressure: 0.12, max_pressure: 0.66, pressure_profile: "taper", pressure_wander: 0.4, pressure_wander_length: 24.0 }), 0.92, 0.1);
title.style.passes = 5; title.style.pass_end_jitter = 9.0; title.style.stroke_point_jitter = 1.6; title.paragraph = new_paragraph_style(#{ line_height: 0.94 });
one.add(write_block("THE MOON'S OWN MOUTH", vec2(90.0, 1450.0), 520.0, title).canvas.commit_to_editor("one.title"));
one.add(write_block(story::HANGS, vec2(690.0, 1480.0), 610.0, mouth::account(43.0)).canvas.commit_to_editor("one.hangs"));
one.add(write_block("lay it on, horns up, then turn it with the sun", vec2(410.0, 1080.0), 230.0, mouth::red_hand(39.0)).canvas.commit_to_editor("one.aside"));
one.add(mouth::moons(5, vec2(1110.0, 1408.0), 17.0).commit_to_editor("one.moons"));
one.add(mouth::jotted("nine ells tip to tip, and that's folded", vec2(64.0, 850.0), 200.0, 25.0, -0.05));
one.add(mouth::jotted("the third one down is mine", vec2(1206.0, 960.0), 150.0, 25.0, 0.06));
one.add(mouth::jotted("breathes once an hour", vec2(470.0, 1004.0), 160.0, 25.0, 0.05));
// And one bit of it, closer.
{ let p = life::pts([[1196, 1120], [1262, 1152], [1290, 1224], [1268, 1300]]); one.put(life::finger(p, 44.0, inside(p), #{ nail: -1.0 })); one.add(mouth::jotted("its thumb", vec2(1244.0, 1104.0), 160.0, 25.0, -0.03)); }
journal_entry.add(leaf("moons_own_mouth_1", one, 9800, "left", "Went back. Nobody goes back. Slept in the wall with the bees gone quiet and my hands under me so they'd stay where they were. Eleven days of water if I don't talk. I've started talking.", 130.0, [new_circle(vec2(120.0, 1880.0), 260.0)]));

// ======== two: what holds the lamps ========

let two = new_canvas();
seed(210);
{
	// The dark, till the nib crossed.
	two.add(life::ground(vec2(700.0, 200.0), 1700.0, 980.0, 1.25)); two.add(life::ground(vec2(700.0, 60.0), 1800.0, 560.0, 1.3).rotated(vec2(700.0, 100.0), 0.5));
}
seed(220);
let tips = [];
{
	let fingers = [
		[[440, 170], [200, 132], [112, 372], [150, 556]], [[486, 262], [300, 336], [276, 556], [345, 682]], [[568, 322], [452, 484], [498, 652], [500, 768]],
		[[676, 348], [640, 524], [712, 684], [702, 818]], [[800, 330], [904, 474], [866, 640], [880, 752]], [[906, 262], [1094, 330], [1116, 556], [1060, 676]], [[958, 170], [1208, 126], [1306, 360], [1250, 540]],
	];
	for f in fingers { let p = life::pts(f); let on = (p[3] - p[2]).normalized(); tips.push(p[3] + on * 72.0); }
	two.put(life::limb(life::pts([[706, -120], [700, -20], [704, 60], [700, 150]]), [330.0, 290.0, 300.0, 420.0], life::SKIN, #{ gap: 5.0, cords: 3 }));
	for i in [0, 6, 1, 5, 2, 4, 3] { let p = life::pts(fingers[i]); two.put(life::finger(p, 96.0, inside(p), #{ gap: 5.0, nail: 0.55 })); }
	let palm = life::closed(life::pts([[540, 30], [452, 84], [396, 160], [440, 268], [552, 354], [690, 384], [828, 356], [950, 266], [1000, 156], [946, 84], [860, 30], [704, 10]]));
	let dark = [life::turning(palm, 100.0, 0.9), life::sweep(life::pts([[560, 260], [720, 292], [880, 254]]), 46.0, 0.7)]; let cords = new_canvas();
	for f in fingers { let r = vec2(f[0][0], f[0][1]); let a = vec2(700.0 + (r.x - 700.0) * 0.46, 20.0); let m = (a + r) * 0.5 + vec2((r.x - 700.0) * 0.10, 0.0); dark.push(life::sweep([a + vec2(18.0, 10.0), m + vec2(18.0, 12.0), r + vec2(12.0, 10.0)], 34.0, 0.85)); cords.add(life::line([a + vec2(9.0, 6.0), m + vec2(9.0, 7.0), r + vec2(4.0, 4.0)], 3.4)); for j in 0..4 { cords.add(life::line([r + vec2(-24.0, -20.0 + j * 9.0), r + vec2(2.0, -26.0 + j * 9.0), r + vec2(26.0, -18.0 + j * 9.0)], 1.2)); } dark.push(life::sweep([r + vec2(-30.0, 26.0), r + vec2(10.0, 36.0), r + vec2(36.0, 14.0)], 22.0, 0.8)); }
	two.add(life::drawn(palm, life::SKIN, dark, #{ gap: 4.8, lie: 0.25 }), #{ covers: palm, reach: 0.0 }); two.add(life::within(cords, palm));
	two.add(new_curve(life::pts([[396, 160], [440, 268], [552, 354], [690, 384], [828, 356], [950, 266], [1000, 156]])), life::nib(life::PEN, 1.0));
	// It has a mouth on the back of it, and it's humming.
	let lip = |k| life::closed(life::pts([[548, 190], [630, 132], [720, 116], [810, 132], [892, 184], [810, 246], [720, 264], [630, 250]]).map(|q| vec2(720.0, 190.0) + (q - vec2(720.0, 190.0)) * k));
	let e = lip.call(1.10).points_along(40).map(|q| q.position); two.put(#{ c: new_canvas(), s: lip.call(1.16) });
	two.add(lip.call(1.04).flood(#{ color: life::PEN }, #{ ragged: 1.5 }));
	for i in 0..34 { let q = lip.call(1.24).points_along(34)[i].position; let d = (q - vec2(720.0, 190.0)).normalized(); two.add(life::line([q, q + d * random_range(12.0, 34.0)], 1.3)); }
	for i in 0..10 { let x = 576.0 + i * 29.0; let u = ((x + 14.0 - 720.0) / 172.0) ** 2; two.put(life::tooth(vec2(x, 124.0 + 50.0 * u), vec2(x + 27.0, 124.0 + 50.0 * u), vec2(x + 14.0 + life::off(4.0), 196.0 + life::off(8.0) - 14.0 * u), false)); if i < 9 { two.put(life::tooth(vec2(x + 14.0, 254.0 - 50.0 * u), vec2(x + 41.0, 254.0 - 50.0 * u), vec2(x + 28.0 + life::off(4.0), 188.0 + life::off(8.0) + 14.0 * u), false)); } }
	two.put(mouth::gum(e, 34.0));
	// Lamplight rings, brass, on three of them.
	for i in [0, 2, 4, 6] { let a = vec2(fingers[i][0][0], fingers[i][0][1]); let b = vec2(fingers[i][1][0], fingers[i][1][1]); let on = (b - a).normalized(); let up = vec2(-on.y, on.x); let c = a + (b - a) * 0.55; let ring = new_tube([c - up * 37.0, c + on * 7.0, c + up * 37.0], 15.0, #{ caps: "round" }); two.put(life::study(ring, mouth::OCHRE_INK, [life::turning(ring, 9.0, 0.9)], #{ gap: 2.8, wash: 0.4 }, 1.8)); }
}
seed(230);
{
	let strung = story::strung();
	// The sand they've grown into.
	two.add(life::ground(vec2(700.0, 1590.0), 1500.0, 130.0, 0.9));
	for i in 0..7 {
		let at = vec2(130.0 + i * 190.0, 1424.0 + 14.0 * (i % 2)); two.put(mouth::sitter(at, 106.0, life::HIDE));
		two.put(mouth::scrap(at + vec2(0.0, 84.0), 74.0, 142.0, life::off(0.04))); for r in 0..2 { two.add(mouth::cut(strung[i][r], at + vec2(0.0, 52.0 + r * 64.0), 58.0, "#1c100b")); }
		two.add(mouth::stitch(at + vec2(-26.0, 20.0), at + vec2(-20.0, 6.0))); two.add(mouth::stitch(at + vec2(26.0, 20.0), at + vec2(21.0, 5.0)));
	}
	let roots = []; for i in 0..260 { roots.push([vec2(random_range(0.0, 1400.0), 1602.0 + life::off(12.0)), vec2(life::off(0.8), -1.0).normalized()]); } two.add(life::fur(roots, 22.0, life::PEN, 0.9));
	for i in 0..60 { let c = vec2(random_range(0.0, 1400.0), 1618.0 + 26.0 * random()); two.add(new_ellipse(c, 2.0 + 5.0 * random() ** 2, 1.5 + 2.0 * random()).flood(#{ color: "rgba(24, 14, 10, 0.8)" })); }
	for i in 0..16 { let x = 90.0 * i + life::off(40.0); two.add(life::line([vec2(x - 80.0, 1618.0 + 24.0 * random()), vec2(x, 1612.0 + 24.0 * random()), vec2(x + 90.0, 1620.0 + 24.0 * random())], 1.8)); }
	for (who, i) in story::CORDS {
		let a = tips[i]; let b = vec2(130.0 + who * 190.0, 1424.0 + 14.0 * (who % 2) - 38.0);
		let line = [a, vec2(a.x + life::off(6.0), a.y + (980.0 - a.y) * 0.62), vec2(a.x + (b.x - a.x) * 0.16, 985.0), vec2((a.x + b.x) / 2.0, 1090.0), vec2(b.x - (b.x - a.x) * 0.14, 1200.0), vec2(b.x, 1290.0), b];
		two.put(mouth::rope(line, 9.0, [mouth::OCHRE_INK, mouth::RED_INK, mouth::TEAL_INK, (), mouth::OCHRE_INK, mouth::RED_INK, mouth::TEAL_INK][i]));
		for t in 0..3 { two.add(new_ellipse(a - vec2(0.0, 8.0 + t * 7.0), 14.0, 5.0), life::nib(life::PEN, 0.8)); }
	}
}
seed(240);
two.add(write_block(story::HOLDS, vec2(90.0, 1668.0), 1210.0, mouth::account(43.0)).canvas.commit_to_editor("two.holds"));
two.add(write_line("take its fingers from the left, twice", vec2(90.0, 1862.0), mouth::red_hand(40.0)).commit_to_editor("two.aside"));
two.add(mouth::moons(4, vec2(1130.0, 1846.0), 17.0).commit_to_editor("two.moons"));
two.add(mouth::jotted("no lamps. there were never any lamps", vec2(1226.0, 990.0), 150.0, 26.0, 0.05));
two.add(mouth::jotted("don't look round when it stops", vec2(54.0, 1010.0), 140.0, 26.0, -0.06));
journal_entry.add(leaf("moons_own_mouth_2", two, 9831, "right", "Went back. Nobody goes back. Slept in the wall with the bees gone quiet and my hands under me so they'd stay where they were. Eleven days of water if I don't talk. I've started talking.", 1120.0, [new_circle(vec2(1330.0, 1240.0), 190.0)]));

// ======== three: the buyer ========

let three = new_canvas();
const THREE_AT = vec2(700.0, 1290.0);
let back_of_it = "It didn't have a price on it. I should have asked. You always ask. My mother sold teeth on the coast road and she'd have asked. It counted me twice and then it counted what was behind me.";
seed(310);
three.add(mouth::seal(vec2(700.0, 1090.0), 470.0, 9, 4, -PI() / 2.0));
three.add(life::ground(vec2(740.0, 1180.0), 860.0, 1300.0, 0.85));
seed(320);
let flip = |list, side| if side < 0.0 { life::pts(list) } else { list.map(|p| vec2(1400.0 - p[0], p[1])) };
let cuff = |at, wide, turn| { let c = |x, y| at + vec2(x, y).rotated(turn) * wide; let ring = new_tube([c.call(-0.62, 0.0), c.call(0.0, 0.10), c.call(0.62, 0.0)], wide * 0.28, #{ caps: "round" }); life::study(ring, mouth::OCHRE_INK, [life::turning(ring, wide * 0.16, 0.9), life::sweep([c.call(0.3, 0.05), c.call(0.62, 0.0)], wide * 0.2, 0.9)], #{ gap: 2.8, wash: 0.4 }, 1.8) };
// Hands held up for counting: the rest of the fingers folded.
let k4 = [[-0.15, -0.46], [-0.05, -0.50], [0.05, -0.485], [0.14, -0.44]];
let held = |at, n, reach, turn| {
	if n > 4 { let f = []; for i in 0..n { let a = (i * 2.0 / (n - 1) - 1.0) * 1.30; f.push([0.31 * a.sin(), -0.30 - 0.17 * a.cos(), a, 0.56 - 0.10 * a.abs(), a * 0.4]); } life::hand(at, turn, reach, f, [], #{ w: 0.062 }) }
	else { let f = []; for i in 0..n { let x = i - (n - 1) / 2.0; f.push([k4[i][0], k4[i][1], x * 0.16 - 0.03, [0.47, 0.53, 0.49][i], 0.2 + x * 0.4]); } life::hand(at, turn, reach, f, k4.extract(n..4), #{}) }
};
{
	// The arms behind.
	for n in [[2, -1.0], [11, 1.0]] {
		let side = n[1];
		// The one with too many fingers is held lower, where they can be counted.
		let y = if n[0] > 4 { 84.0 } else { 0.0 }; let p = flip.call([[590, 960], [310, 1236 + y * 0.7], [226, 1062 + y]], side); three.put(life::arm(p[0], p[1], p[2], 100.0, #{}));
		three.put(held.call(vec2(700.0 + side * 474.0, 1072.0 + y), n[0], if n[0] > 4 { 226.0 } else { 250.0 }, side * 0.05)); three.put(cuff.call(vec2(700.0 + side * 472.0, 1086.0 + y), 50.0, 0.04 * side));
	}
	let robe = life::closed(life::pts([[600, 800], [520, 960], [450, 1240], [392, 1560], [330, 1826], [520, 1862], [700, 1846], [880, 1862], [1070, 1826], [1008, 1560], [950, 1240], [880, 960], [800, 800]]));
	let folds = []; for side in [-1.0, 1.0] { for t in [0.06, 0.24, 0.42, 0.60, 0.80, 0.98] { let a = new_curve(flip.call([[604, 830], [530, 1000], [470, 1240], [410, 1560], [352, 1830]], side)).points_along(6); let b = new_curve(flip.call([[660, 830], [590, 960], [540, 1240], [600, 1600], [660, 1836]], side)).points_along(6); let l = []; for i in 0..6 { l.push(a[i].position + (b[i].position - a[i].position) * (t + life::off(0.04))); } folds.push(l); } }
	three.put(life::cloth(robe, life::HIDE, folds, #{ deep: 42.0, gap: 5.0, edge: 2.4 }));
	let hem = []; for i in 0..150 { hem.push([vec2(336.0 + i * 4.9, 1830.0 + 24.0 * random()), vec2(life::off(0.2), 1.0).normalized()]); } three.add(life::fur(hem, 34.0, life::PEN, 0.9));
}
seed(330);
{
	// Where the others went: a door, and inside it a door, and back and back.
	let far = THREE_AT + vec2(0.0, 40.0);
	let arch = |k| new_curve([[-128.0, 296.0], [-142.0, 40.0], [-138.0, -150.0], [-92.0, -290.0], [0.0, -390.0], [92.0, -290.0], [138.0, -150.0], [142.0, 40.0], [128.0, 296.0]].map(|q| far + vec2(q[0], q[1]) * k)).points_along(54).map(|q| q.position);
	// The meat round it.
	three.put(#{ c: new_canvas(), s: life::sharp(arch.call(1.16)) }); three.put(mouth::gum(arch.call(1.07), 30.0));
	let k = 0.98;
	for d in 0..9 {
		let frame = arch.call(k); let inner = arch.call(k * 0.87); let ring = life::sharp(frame); let deep = (1.0 - d * 0.105).max(0.0);
		three.add(life::drawn(ring, life::HIDE, [life::sweep(frame, 40.0 * k, deep), life::sweep(inner, 30.0 * k, deep)], #{ gap: (5.4 * k).max(3.0), wash: if d < 5 { 0.16 } else { 0.0 }, lie: 1.45 + d * 0.3 }), #{ covers: ring, reach: 0.0 });
		// Its stones.
		for j in 0..20 { let q = 1 + (j * 2.65).to_int(); three.add(life::line([frame[q], inner[q]], (2.0 * k).max(0.8))); }
		three.add(new_polyline(frame), life::nib(life::PEN, (0.9 * k).max(0.4))); three.add(new_polyline(inner), life::nib(life::PEN, (0.7 * k).max(0.4)));
		three.put(#{ c: new_canvas(), s: life::sharp(inner) });
		// Every one of them has teeth over it.
		if d < 5 { for j in 0..9 { let q = 13 + j * 3; let a = inner[q]; let b = inner[q + 2]; let m = (a + b) * 0.5; three.add(mouth::fang(a, b, m + (far + vec2(0.0, -60.0 * k) - m).normalized() * (40.0 + life::off(8.0)) * k)); } }
		k *= 0.775;
	}
	three.put(mouth::walker(far + vec2(-4.0, 62.0), 66.0, 1.0, mouth::RED_INK, true));
	// Its ribs, swung open like doors.
	for side in [-1.0, 1.0] { for i in 0..8 {
		let y = -0.72 + i * 0.205; let w = if y < -0.4 { 96.0 + 46.0 * (y + 0.72) / 0.32 } else { 140.0 }; let a = THREE_AT + vec2(side * (w + 6.0), y * 372.0); let l = 122.0 + 36.0 * (1.0 - (i - 3.5).abs() / 4.0) + life::off(8.0); let ragged = [a, a + vec2(side * l * 0.42, -38.0), a + vec2(side * l * 0.88, -20.0), a + vec2(side * l, 34.0)];
		three.put(life::limb(ragged, [20.0, 25.0, 19.0, 9.0], life::BONE, #{ gap: 3.2 }));
		if random() < 0.7 { let c = new_curve(ragged).point_at(l * random_range(0.3, 0.7)).position; three.add(life::line([c + vec2(-3.0, -11.0), c + vec2(3.0, 0.0), c + vec2(-2.0, 11.0)], 2.0)); }
		let sinew = []; for j in 0..5 { let q = new_curve(ragged).point_at(l * (0.05 + 0.10 * j)).position; sinew.push([q + vec2(0.0, 8.0), vec2(-side * 0.4, 1.0).normalized()]); } three.add(life::fur(sinew, 24.0, life::PEN, 0.9));
	} }
}
seed(340);
{
	// The arms before: two held up, two holding it open.
	for n in [[1, -1.0], [3, 1.0]] {
		let side = n[1];
		let p = flip.call([[606, 850], [390, 922], [384, 676]], side); three.put(life::arm(p[0], p[1], p[2], 104.0, #{}));
		three.put(held.call(vec2(700.0 + side * 316.0, 684.0), n[0], 262.0, side * 0.04)); three.put(cuff.call(vec2(700.0 + side * 315.0, 698.0), 54.0, 0.03 * side));
	}
	for side in [-1.0, 1.0] {
		let p = flip.call([[588, 1010], [404, 1282], [522, 1366]], side); three.put(life::arm(p[0], p[1], p[2], 88.0, #{}));
		for i in 0..4 { let p = flip.call([[504, 1338 + i * 15], [556, 1316 + i * 22], [594, 1340 + i * 22]], side); three.put(life::finger(p, 25.0, inside(p), #{ nail: 0.3 })); }
	}
	// The hood.
	for side in [-1.0, 1.0] { three.put(life::horn(flip.call([[640, 540], [574, 484], [542, 410], [576, 340], [642, 336]], side), 56.0, life::HORN, 3.6)); }
	let hood = life::closed(life::pts([[548, 884], [540, 740], [562, 610], [616, 510], [700, 436], [784, 510], [838, 610], [860, 740], [852, 884], [700, 946]]));
	let folds = []; for side in [-1.0, 1.0] { for l in [[[684, 452], [604, 556], [570, 720], [572, 880]], [[690, 476], [626, 566], [592, 700], [600, 900]], [[640, 860], [620, 890], [628, 926]]] { folds.push(flip.call(l, side)); } }
	three.put(life::cloth(hood, life::HIDE, folds, #{ deep: 36.0, gap: 4.4, edge: 2.4 }));
	let dark = life::closed(life::pts([[700, 512], [628, 588], [602, 700], [628, 824], [700, 886], [772, 824], [798, 700], [772, 588]]));
	three.put(life::study(dark, mouth::PLAIN, [life::sweep(life::pts([[700, 512], [700, 886]]), 260.0, 1.0)], #{ gap: 4.0, wash: 0.5 }, 2.2)); three.add(life::toned(dark, [life::sweep(life::pts([[700, 512], [700, 886]]), 260.0, 1.0)], 4.6, 0.1, life::PEN));
	let trim = life::flank(new_curve(life::pts([[604, 838], [586, 700], [616, 580], [700, 498], [784, 580], [814, 700], [796, 838]])), |t| 1.0, 0.0);
	three.add(new_curve(trim), life::nib(life::PEN, 0.9));
	// Three mouths, and nothing to go with them.
	three.put(mouth::grin(vec2(700.0, 612.0), 46.0)); three.put(mouth::grin(vec2(700.0, 704.0), 76.0)); three.put(mouth::grin(vec2(700.0, 806.0), 54.0));
}
seed(345);
three.add(new_line(vec2(700.0, 330.0), vec2(702.0, 1880.0)), life::lead(1.6)); three.add(new_ellipse(vec2(700.0, 700.0), 150.0, 236.0), life::lead(1.8));
seed(350);
three.add(write_block(story::BUYS, vec2(90.0, 104.0), 1210.0, mouth::account(43.0)).canvas.commit_to_editor("three.buys"));
three.add(write_block("count them, from the left. count again", vec2(90.0, 1430.0), 230.0, mouth::red_hand(43.0)).canvas.commit_to_editor("three.aside"));
three.add(mouth::moons(3, vec2(1180.0, 1800.0), 19.0).commit_to_editor("three.moons"));
three.add(mouth::jotted("warm air coming out of it. smells of bread", vec2(1130.0, 1440.0), 190.0, 26.0, 0.04));
three.put(mouth::grin(vec2(1236.0, 1624.0), 78.0)); three.add(mouth::jotted("the lowest one. they're mine, I know the chip", vec2(1140.0, 1690.0), 200.0, 25.0, -0.03));
journal_entry.add(leaf("moons_own_mouth_3", three, 9862, "left", back_of_it, 300.0, [new_ellipse(vec2(1340.0, 260.0), 180.0, 260.0)]));

// ======== four: the city, over ========

let four = new_canvas();
const SUN = vec2(770.0, 640.0);
seed(410);
{
	// The sun, looking.
	let ball = new_circle(SUN, 322.0); four.add(life::drawn(ball, life::HIDE, [life::sweep(new_arc(SUN, 312.0, 3.6, 5.9).points_along(40).map(|q| q.position), 70.0, 0.95), life::sweep(new_arc(SUN, 318.0, 0.0, 6.25).points_along(40).map(|q| q.position), 36.0, 0.6)], #{ gap: 5.0, lie: |p| (p - SUN).angle() + 0.3 })); four.add(life::edged(ball, 2.4));
	let iris = new_circle(SUN, 218.0); four.add(new_tube(iris, 90.0).intersect(iris).flood(#{ color: `rgba(${mouth::OCHRE_INK}, 0.40)` }, #{ texture: "wash", ragged: 3.0 }));
	for set in [[230, 0.7, 212.0, 60.0], [170, 0.5, 130.0, 70.0]] { let ray = new_path(); for i in 0..set[0] { let a = i * 6.283 / set[0] + life::off(0.02); let d = vec2(a.cos(), a.sin()); let r1 = set[2] - 6.0 * random(); let r0 = r1 - set[3] * random_range(0.5, 1.3); ray.append(new_curve([SUN + d * r1, SUN + d.rotated(life::off(0.03)) * (r0 + r1) / 2.0, SUN + d.rotated(life::off(0.04)) * r0])); } four.add(ray, life::nib(life::PEN, set[1])); }
	four.add(life::edged(iris, 3.0));
	let vein = new_canvas(); for i in 0..30 { let a = i * 0.2094; let d = vec2(a.cos(), a.sin()); let at = SUN + d * 316.0; let way = d * -1.0; let o = [at]; for j in 0..6 { way = way.rotated(life::off(0.6)); at += way * 14.0; o.push(at); } vein.add(new_curve(o), life::nib(if i % 3 == 0 { mouth::RED } else { life::PEN }, random_range(0.4, 0.7))); } four.add(vein);
	let slit = life::sharp(new_curve([SUN + vec2(0.0, -208.0), SUN + vec2(40.0, -80.0), SUN + vec2(42.0, 70.0), SUN + vec2(0.0, 208.0)]).points_along(20).map(|q| q.position) + new_curve([SUN + vec2(0.0, 208.0), SUN + vec2(-42.0, 70.0), SUN + vec2(-40.0, -80.0), SUN + vec2(0.0, -208.0)]).points_along(20).map(|q| q.position));
	four.add(slit.flood(#{ color: life::PEN }, #{ ragged: 2.0 })); let glint = new_ellipse(SUN + vec2(-92.0, -104.0), 30.0, 15.0, #{ angle: -0.7 }); four.add(glint, life::nib(life::PEN, 0.6), #{ covers: true });
	// Lids, of a sort.
	for r in [330.0, 344.0, 366.0] { for i in 0..5 { let a = i * 1.26 + random(); four.add(new_arc(SUN, r + life::off(5.0), a, a + random_range(0.7, 1.3)), life::nib(life::PEN, random_range(0.5, 1.0))); } }
	let burn = []; for i in 0..220 { let a = random() * 6.283; burn.push([SUN + vec2(a.cos(), a.sin()) * random_range(330.0, 380.0), vec2(a.cos(), a.sin())]); } four.add(life::fur(burn, 64.0, life::PEN, 1.0));
}
seed(420);
{
	let far = [[-60, 1420], [300, 1396], [700, 1430], [1080, 1400], [1460, 1424]]; let by = [[-60, 1960], [300, 1930], [700, 1950], [1080, 1900], [1460, 1930]];
	four.add(new_curve(life::pts(far)), life::nib(life::PEN, 0.9)); four.add(new_curve(across(far, by, 0.008)), life::nib(life::PEN, 0.5));
	for i in 0..54 { let t = random() ** 1.4 * 0.62; let l = across(far, by, t); let a = (random() * 8.0).to_int(); four.add(life::line(l.extract(a..a + 3), 1.2 + 1.8 * t)); }
	for i in 0..120 { let c = vec2(random_range(0.0, 1400.0), random_range(1430.0, 1770.0)); four.add(new_ellipse(c, 1.0 + 3.6 * random() ** 3, 1.0 + 1.4 * random()).flood(#{ color: "rgba(26, 15, 10, 0.75)" })); }
}
// A leg that's an arm, over its own back and down on its hand.
let arm = |l, k| {
	let p = life::pts(l); let f = p[3]; let w = 74.0 * k; let out = new_canvas(); let whole = ();
	for j in 0..9 { out.add(life::line([f + vec2(-90.0 + 12.0 * j, 34.0 + 3.0 * j) * k, f + vec2(120.0 - 4.0 * j + life::off(20.0), 32.0 + 3.0 * j) * k], 1.2)); }
	for i in [0, 4, 1, 3, 2] { let s = i - 2.0; let q = life::finger([f + vec2(s * 8.0, -22.0) * k, f + vec2(s * 27.0, 0.0) * k, f + vec2(s * 40.0, 24.0) * k, f + vec2(s * 47.0, 48.0 - s.abs() * 4.0) * k], 21.0 * k, if s > 0.0 { 1.0 } else { -1.0 }, #{ nail: 0.5 }); out.add(q.c, #{ covers: q.s, reach: 0.0 }); whole = if whole == () { q.s } else { whole.union(q.s) }; }
	let a = life::limb([p[0], (p[0] + p[1]) * 0.5 + vec2(8.0, 6.0), p[1]], [w * 1.15, w * 1.0, w * 0.74, w * 0.70, w * 0.86], life::SKIN, #{ gap: 4.4, cords: 2 }); out.add(a.c, #{ covers: a.s, reach: 0.0 });
	let b = life::limb([p[1], (p[1] + p[2]) * 0.5 + (p[2] - p[1]).normalized().rotated(1.57) * w * 0.12, p[2], p[3] + vec2(0.0, 4.0) * k], [w * 0.94, w * 0.72, w * 0.94, w * 0.90, w * 0.68, w * 0.56, w * 0.50, w * 0.47, w * 0.52, w * 0.72, w * 0.66], life::SKIN, #{ gap: 4.4, cords: 5 }); out.add(b.c, #{ covers: b.s, reach: 0.0 });
	// The elbow.
	for j in 0..5 { let y = -w * 0.28 + j * w * 0.15; out.add(life::line([p[1] + vec2(-w * (0.30 - 0.03 * j), y + 5.0), p[1] + vec2(0.0, y - 4.0), p[1] + vec2(w * (0.28 - 0.02 * j), y + 6.0)], 1.4)); }
	// Where it goes in.
	let tuft = []; for i in 0..90 { let a = random() * 6.283; let e = p[0] + vec2(a.cos() * 48.0, a.sin() * 40.0 - 6.0) * k * random(); tuft.push([e, vec2(life::off(0.35), 1.0).normalized()]); } out.add(life::fur(tuft, 56.0 * k, life::PEN, 0.9));
	#{ c: out, s: whole.union(a.s).union(b.s) }
};
seed(430);
for l in [[[540, 820], [420, 520], [372, 1010], [350, 1390]], [[680, 820], [590, 440], [470, 960], [500, 1408]], [[880, 820], [980, 440], [1060, 960], [1010, 1404]], [[1040, 820], [1140, 520], [1180, 1010], [1205, 1390]]] { four.put(arm.call(l, 0.78)); }
seed(440);
{
	// The city, by its roots.
	let lit = story::windows();
	four.add(life::ground(vec2(740.0, 1010.0), 760.0, 330.0, 1.1));
	for d in [[508, 330], [618, 380], [736, 390], [858, 380], [970, 330]] { four.put(mouth::hung_tower(vec2(d[0] + 58.0, 880.0), d[1] - 70.0, 25.0, life::HIDE, [], true)); }
	for (d, i) in [[508, 352, mouth::TEAL_INK], [622, 392, life::HIDE], [738, 414, mouth::TEAL_INK], [854, 392, life::HIDE], [968, 352, mouth::TEAL_INK]] { four.put(mouth::hung_tower(vec2(d[0] * 1.0, 880.0), d[1] * 1.0, 46.0, d[2], lit[i], false)); }
}
seed(450);
{
	let body = life::closed(life::pts([[330, 860], [390, 770], [520, 730], [700, 716], [900, 722], [1060, 752], [1150, 830], [1120, 910], [960, 940], [740, 948], [520, 940], [380, 920]]));
	let dark = [life::sweep(life::pts([[360, 920], [560, 940], [760, 944], [980, 936], [1130, 890]]), 84.0, 0.95), life::turning(body, 60.0, 0.8), life::sweep(life::pts([[420, 770], [700, 756], [1080, 800]]), 40.0, 0.55)]; let ribs = new_canvas();
	for i in 0..12 { let x = 420.0 + i * 60.0; dark.push(life::sweep([vec2(x + 10.0, 742.0), vec2(x + 24.0, 820.0), vec2(x + 8.0, 900.0)], 26.0, 0.72)); ribs.add(life::line([vec2(x, 744.0), vec2(x + 14.0, 810.0), vec2(x, 880.0)], 1.8)); }
	// Its back, all spine.
	for q in new_curve(life::pts([[372, 806], [520, 744], [700, 728], [900, 736], [1060, 768], [1140, 832]])).points_along(19) { let up = vec2(0.0, -1.0).rotated(q.angle); let on = vec2(1.0, 0.0).rotated(q.angle); four.put(life::tooth(q.position - on * 19.0 - up * 8.0, q.position + on * 19.0 - up * 8.0, q.position + up * (48.0 + 20.0 * random()) + on * 15.0, false)); }
	let q = life::study(body, life::HIDE, dark, #{ gap: 5.0, lie: 1.3 }, 2.4); q.c.add(life::within(ribs, body)); four.put(q);
	let roots = []; for i in 0..420 { let t = random(); let q = new_curve(life::pts([[350, 900], [520, 936], [740, 946], [960, 938], [1130, 896]])).points_along(60)[(t * 59.0).to_int()]; roots.push([q.position - vec2(0.0, 70.0 * random()), vec2(life::off(0.3), 1.0).normalized()]); }
	four.add(life::fur(roots, 38.0, life::PEN, 1.0));
}
seed(460);
for l in [[[430, 850], [336, 380], [262, 1010], [196, 1470]], [[610, 860], [520, 330], [400, 1040], [420, 1500]], [[950, 860], [1040, 330], [1150, 1040], [1108, 1500]], [[1100, 850], [1236, 390], [1290, 1010], [1310, 1460]]] { four.put(arm.call(l, 1.0)); }
seed(470);
{
	four.put(life::limb(life::pts([[450, 850], [350, 872], [280, 850], [244, 800]]), [160.0, 122.0, 92.0, 80.0], life::HIDE, #{ gap: 5.0, cords: 3 }));
	let roots = []; for i in 0..220 { let q = new_curve(life::pts([[440, 900], [340, 910], [250, 880], [190, 820]])).points_along(40)[(random() * 39.0).to_int()]; roots.push([q.position + vec2(life::off(14.0), -50.0 * random()), vec2(life::off(0.25), 1.0).normalized()]); } for i in 0..260 { roots.push([vec2(440.0 + life::off(80.0), 838.0 + life::off(64.0)), vec2(life::off(0.3) - 0.2, 1.0).normalized()]); } four.add(life::fur(roots.extract(0..360), 74.0, life::PEN, 0.95));
	four.put(life::skull(vec2(222.0, 760.0), 300.0, 0.14, [[0.12, -0.34], [0.34, -0.52], [0.60, -0.48], [0.70, -0.20], [0.60, 0.06], [0.42, 0.10], [0.40, -0.06]], 0.06));
}
seed(480);
for (x, i) in [540, 790, 1050] { let at = vec2(x, 1694.0 - i * 24.0); four.add(mouth::crawling(at + vec2(4.0, -8.0), 215.0 + i * 20.0, 1.0)); four.put(mouth::walker(at, 92.0, -1.0, if i == 2 { mouth::RED_INK } else { mouth::TEAL_INK }, true)); }
four.add(write_block(story::OVER, vec2(90.0, 96.0), 1210.0, mouth::account(42.0)).canvas.commit_to_editor("four.over"));
four.add(write_block("the window by the root is worth one, and each one on is twice the last", vec2(90.0, 1770.0), 960.0, mouth::red_hand(43.0)).canvas.commit_to_editor("four.aside"));
four.add(mouth::moons(2, vec2(1220.0, 1814.0), 19.0).commit_to_editor("four.moons"));
four.add(mouth::jotted("they wave from the windows", vec2(720.0, 1828.0), 420.0, 28.0, -0.02));
journal_entry.add(leaf("moons_own_mouth_4", four, 9893, "right", "I had friends here. I counted them on the way through and I've counted them again and there's the right number, only they're not in the right order any more.", 1100.0, [new_ellipse(vec2(60.0, 1240.0), 200.0, 150.0)]));

// ======== five: who it was ========

let five = new_canvas();
const FIVE_AT = vec2(700.0, 790.0);
const FIVE_K = 1020.0;
// How far open she is, `u` of the way down from the middle (-0.5 to 0.5).
fn five_gap(u) { 196.0 * ((u * PI()).cos().max(0.0)) ** 0.62 }
// A place on half her face, `x` out from where it's split.
fn five_f(side, x, u) { global::FIVE_AT + vec2(side * (five_gap(u) + x * 236.0), u * global::FIVE_K) }
seed(510);
let crown = vec2(700.0, 236.0);
{ let ray = []; for i in 0..260 { let a = -PI() * random(); ray.push([crown + vec2(a.cos(), a.sin()) * random_range(176.0, 230.0), vec2(a.cos(), a.sin())]); } five.add(life::fur(ray, 110.0, life::PEN, 0.9)); five.add(life::fur(ray.extract(0..60), 160.0, mouth::RED, 0.9)); }
for a in [0.2, 0.95, -0.6] { let sun = new_circle(crown, 158.0); five.add(life::toned(sun, [life::sweep([crown - vec2(200.0, 0.0), crown + vec2(200.0, 0.0)], 400.0, 1.0)], 5.0, a, life::PEN)); } five.add(new_circle(crown, 160.0).flood(#{ color: "rgba(30, 20, 14, 0.55)" }, #{ texture: "wash", ragged: 3.0 })); five.add(life::edged(new_circle(crown, 160.0), 2.6));
let hems = [[[700, 330], [470, 400], [318, 640], [262, 900], [330, 1180], [250, 1420], [-80, 1590]], [[700, 230], [430, 268], [212, 520], [110, 800], [70, 1050], [0, 1210], [-120, 1290]]];
seed(520);
five.add(life::ground(vec2(700.0, 1190.0), 900.0, 560.0, 1.0));
for side in [-1.0, 1.0] {
	let h = hems.map(|e| e.map(|p| [700 + side * (700 - p[0]), p[1]]));
	let shape = life::sharp(across(h[0], h[1], 1.02) + { let q = across(h[0], h[1], -0.02); q.reverse(); q }); let folds = []; for t in [0.10, 0.25, 0.41, 0.58, 0.74, 0.90] { folds.push(across(h[0], h[1], t + life::off(0.03)).extract(1..12)); }
	five.put(life::cloth(shape, mouth::TEAL_INK, folds, #{ deep: 40.0, gap: 5.0, wash: 0.20, edge: 2.4, lie: side * -0.5 }));
	for q in new_curve(across(h[0], h[1], 0.06).extract(1..9)).points_along(46) { let n = vec2(0.0, 1.0).rotated(q.angle); five.add(life::line([q.position - n * 8.0, q.position + vec2(3.0, 0.0).rotated(q.angle), q.position + n * 8.0], 1.5)); }
}
seed(530);
{
	// What's in there.
	let rim = []; for i in 0..=40 { rim.push(five_f(-1.0, 0.0, -0.5 + i / 40.0)); } for i in 0..=40 { rim.push(five_f(1.0, 0.0, 0.5 - i / 40.0)); }
	let maw = life::sharp(rim); let all = [life::sweep([FIVE_AT - vec2(0.0, 520.0), FIVE_AT + vec2(0.0, 520.0)], 600.0, 1.0)];
	five.add(life::drawn(maw, mouth::PLAIN, all, #{ gap: 4.6, wash: 0.5, lie: 0.3 }), #{ covers: maw, reach: 0.0 }); five.add(life::toned(maw, all, 5.0, 1.0, life::PEN));
	let deep = new_canvas();
	for (k, i) in [0.84, 0.62, 0.42] { let o = []; for j in 0..=26 { let a = j * PI() / 13.0 + 0.3 * i; o.push(FIVE_AT + vec2(a.cos() * 180.0 * k, a.sin() * 480.0 * k) + vec2(life::off(4.0), life::off(4.0))); } deep.put(mouth::gum(o, 22.0 - i * 4.0)); }
	five.add(life::within(deep, maw));
	// Her tongue, and who's come up it.
	let l = life::pts([[700, 900], [690, 1080], [716, 1260], [668, 1420], [560, 1530], [440, 1546]]); let c = new_curve(l); let wide = [40.0, 92.0, 126.0, 138.0, 112.0, 40.0]; let thick = |t| life::eased(wide, t);
	let road = new_tube(c, thick, #{ caps: "round" });
	five.add(life::drawn(road, mouth::RED_INK, [life::sweep(life::flank(c, thick, 0.42), 50.0, 0.9), life::sweep(life::flank(c, thick, 0.0), 10.0, 0.8), life::sweep(life::flank(c, thick, -0.5), 14.0, 0.5)], #{ gap: 4.6, wash: 0.24, lie: life::round_it(c, 1.3) }), #{ covers: road, reach: 0.0 });
	let bump = new_canvas(); for q in c.points_along(130) { let up = vec2(0.0, 1.0).rotated(q.angle); let e = q.position + up * life::off(58.0); bump.add(new_circle(e, 2.0 + 2.0 * random()), life::nib(life::PEN, 0.4)); } five.add(life::within(bump, road)); five.add(life::edged(road, 2.4));
	seed(535);
	let at = |side, x, y| five_f(side, x, y);
	{ let f = life::visage(at, FIVE_K, #{ eyes: ["shut", "open"], gap: 5.0, iris: `rgba(${mouth::OCHRE_INK}, 0.6)` }); five.add(f.c, #{ covers: f.s.subtract(maw), reach: 0.0 }); }
	for side in [-1.0, 1.0] {
		// What's run out of the eyes.
		for x in [0.30, 0.44, 0.60] { let long = 0.10 + 0.16 * random(); let e = [at.call(side, x, 0.022), at.call(side, x + 0.02, 0.07), at.call(side, x + life::off(0.03), 0.05 + long)]; five.add(new_tube(e, [2.0, 5.0, 3.0], #{ caps: "round" }).flood(#{ color: life::PEN }, #{ ragged: 1.0 })); }
		for i in 0..4 { five.add(new_tube([at.call(side, 0.10 + 0.13 * i, 0.360 - 0.012 * i), at.call(side, 0.12 + 0.13 * i, 0.398 - 0.016 * i)], 5.0).flood(#{ color: `rgba(${mouth::TEAL_INK}, 0.7)` }, #{ ragged: 1.0 })); }
		// Where she's split: skin peeled back, and gum.
		let g = []; for i in 0..=24 { g.push(at.call(side, 0.0, -0.47 + 0.94 * i / 24.0)); }
		{ let q = mouth::gum(g, 32.0); q.c.add(q.s.flood(#{ color: `rgba(${mouth::RED_INK}, 0.22)` }, #{ texture: "wash" })); five.put(q); }
		for i in 0..15 { let y = -0.42 + i * 0.06; let e = at.call(side, 0.06, y); five.add(life::line([e, e + vec2(side * random_range(14.0, 34.0), life::off(9.0))], 2.4)); }
	}
	seed(540);
	for (row, r) in story::teeth() { let side = if r == 0 { -1.0 } else { 1.0 };
		for (ch, i) in row {
			let y = 442.0 + 77.0 * i + 38.5 * r; let u = |y| (y - FIVE_AT.y) / FIVE_K; let long = (five_gap(u.call(y)) * 0.94).max(96.0);
			let a = five_f(side, 0.0, u.call(y - 35.0)); let b = five_f(side, 0.0, u.call(y + 35.0)); let root = (a + b) * 0.5;
			five.put(life::tooth(a, b, vec2(root.x - side * long, y + 8.0), true));
			five.add(mouth::cut(ch, vec2(root.x - side * 40.0, y), 48.0, "#160c08"));
		}
	}
	for (d, i) in [[690, 1330, 54], [664, 1440, 74], [402, 1612, 116]] { five.put(mouth::walker(vec2(d[0], d[1]), d[2] * 1.0, 1.0, if i == 2 { mouth::RED_INK } else { mouth::TEAL_INK }, true)); }
}
seed(550);
for side in [-1.0, 1.0] { five.put(life::horn([[128, 330], [262, 296], [342, 186], [300, 66], [196, 40]].map(|q| vec2(700.0 + side * q[0], q[1] * 1.0)), 84.0, life::HORN, 4.4)); }
{
	let brow = []; for i in 0..=14 { let t = i / 7.0 - 1.0; brow.push(vec2(700.0 + t * 326.0, 330.0 + 150.0 * t * t)); }
	let c = new_curve(brow); let thick = |t| 14.0 + 24.0 * (t * PI()).sin(); let band = new_tube(c, thick, #{ caps: "round" });
	for q in c.points_along(21) { let l = 16.0 + 16.0 * random(); five.add(new_line(q.position + vec2(0.0, 10.0), q.position + vec2(0.0, 14.0 + l)), life::nib(life::PEN, 1.2)); five.put(life::tooth(q.position + vec2(-8.0, 13.0 + l), q.position + vec2(8.0, 13.0 + l), q.position + vec2(1.0, 42.0 + l), false)); }
	five.put(life::study(band, mouth::OCHRE_INK, [life::sweep(life::flank(c, thick, 0.40), 16.0, 0.9), life::sweep(brow.extract(10..15), 30.0, 0.7)], #{ gap: 3.2, lie: 1.4, wash: 0.40 }, 2.0));
	for q in c.points_along(15) { five.add(new_circle(q.position, 6.0), life::nib(life::PEN, 0.7)); five.add(life::line([q.position + vec2(-3.0, 4.0), q.position + vec2(3.0, 3.0)], 1.2)); }
}
seed(555);
five.add(new_line(vec2(120.0, 790.0), vec2(1280.0, 790.0)), life::lead(1.4));
five.add(write_block(story::LOOKED, vec2(170.0, 1650.0), 1080.0, mouth::account(42.0)).canvas.commit_to_editor("five.looked"));
five.add(write_block("shut her, and read down", vec2(860.0, 1500.0), 320.0, mouth::red_hand(43.0)).canvas.commit_to_editor("five.aside"));
five.add(mouth::moons(1, vec2(1296.0, 1830.0), 20.0).commit_to_editor("five.moons"));
journal_entry.add(leaf("moons_own_mouth_5", five, 9924, "left", "Don't. Don't. I've written it on my hands and on the inside of the tent and it's here now as well. Don't.", 130.0, [new_ellipse(vec2(1330.0, 1700.0), 210.0, 170.0)]));

// ======== six: the moon ========

let six = new_canvas();
const SIX_AT = vec2(700.0, 700.0);
fn six_p(a, r) { global::SIX_AT + vec2(a.cos(), a.sin()) * r }
fn six_ring(r, from, long, wag) { let o = []; let n = (long * 9.0).to_int().max(6); for j in 0..=n { o.push(six_p(from + long * j / n, r * (1.0 + life::off(wag)))); } o }
seed(610);
six.add(life::ground(SIX_AT + vec2(20.0, 30.0), 1460.0, 1400.0, 0.7));
{ let ray = []; for i in 0..900 { let a = random() * 6.283; ray.push([six_p(a, random_range(584.0, 640.0)), vec2(a.cos(), a.sin())]); } six.add(life::fur(ray, 60.0, life::PEN, 0.62)); }
{
	// Its shell, and then what it was shut on.
	let crust = life::closed(six_ring(586.0, 0.0, 6.2, 0.004)); let dark = [life::turning(crust, 70.0, 0.9)];
	let pits = []; for i in 0..54 { pits.push([six_p(random() * 6.283, random_range(528.0, 584.0)), 7.0 + 26.0 * random() ** 1.5]); }
	for p in pits { let c = p[0]; let r = p[1]; dark.push(life::sweep([c + vec2(-0.75, 0.25) * r, c + vec2(-0.45, -0.55) * r, c + vec2(0.35, -0.72) * r], r * 0.75, 0.8)); }
	six.add(life::drawn(crust, life::BONE, dark, #{ gap: 5.0, lie: 0.7 }), #{ covers: crust, reach: 0.0 });
	for p in pits { if p[1] > 8.0 { six.add(new_arc(p[0], p[1], 2.6, 5.4), life::nib(life::PEN, 0.7)); six.add(new_arc(p[0], p[1] * 1.12, 5.9, 8.2), life::nib(life::PEN, 0.5)); } }
	six.add(life::edged(crust, 2.6)); six.add(life::edged(crust, 2.0));
	for i in 0..700 { let a = random() * 6.283; let e = six_p(a, random_range(526.0, 582.0)); if random() < 0.55 + 0.45 * (a - 0.9).cos() { six.add(new_circle(e, 0.9 + 0.9 * random()).flood(#{ color: life::PEN })); } }
	// Broken in, like an egg.
	let lip = []; for j in 0..46 { let a = j * 0.1366; lip.push(six_p(a + life::off(0.03), 516.0 + (if j % 2 == 0 { 15.0 } else { -4.0 }) + life::off(9.0))); }
	let gullet = life::sharp(lip); six.put(#{ c: new_canvas(), s: gullet }); six.add(gullet, life::nib(life::PEN, 1.0)); six.add(new_tube(gullet, 12.0), life::nib(life::PEN, 0.5));
	for j in 0..40 { let a = random() * 6.283; let r = 520.0; let o = [six_p(a, r)]; for i in 0..4 { r += random_range(8.0, 18.0); a += life::off(0.03); o.push(six_p(a, r)); } six.add(new_polyline(o), life::nib(life::PEN, 0.8)); }
}
seed(620);
{
	let radii = [486.0, 398.0, 316.0, 238.0, 164.0];
	for i in 0..5 { let r = radii[i]; let next = if i < 4 { radii[i + 1] } else { 96.0 }; let ring = new_circle(SIX_AT, r + 10.0); let round = |r| new_arc(SIX_AT, r, 0.0, 6.25).points_along(60).map(|q| q.position); let dark = [life::sweep(round.call((r + next) / 2.0), (r - next) * 1.6, 1.0)];
		six.add(life::drawn(ring, mouth::PLAIN, dark, #{ gap: 4.6, wash: 0.34, lie: |p| (p - SIX_AT).angle() }), #{ covers: ring, reach: 0.0 }); six.put(#{ c: new_canvas(), s: new_circle(SIX_AT, next - 4.0) }); }
	// The nearest ring last, over the ones it's in front of.
	for i in [4, 3, 2, 1, 0] {
		let word = story::WORDS[i]; let r = radii[i]; let n = word.len(); let deep = [100.0, 94.0, 88.0, 80.0, 60.0][i]; let wide = [72.0, 68.0, 64.0, 54.0, 46.0][i] / r;
		let small = (r * 0.19).to_int();
		for j in 0..small { let a = -PI() / 2.0 + (j + life::off(0.3)) * 2.0 * PI() / small; let w = 17.0 / r; six.add(new_polyline([six_p(a - w * 0.5, r + 2.0), six_p(a, r - 34.0 - 14.0 * random()), six_p(a + w * 0.5, r + 2.0)]), life::nib(life::PEN, 0.5), #{ covers: true, reach: 0.0 }); }
		for j in 0..n {
			let a = -PI() / 2.0 + (j + 0.5) * 2.0 * PI() / n; let gold = j + 1 == story::GILT[i];
			let q = life::tooth(six_p(a - wide / 2.0, r + 8.0), six_p(a + wide / 2.0, r + 8.0), six_p(a + 0.05, r - deep), true); if gold { q.c.add(q.s.flood(#{ color: `rgba(${mouth::OCHRE_INK}, 0.72)` }, #{ texture: "wash" })); } six.put(q);
		}
		for j in 0..4 { six.put(mouth::gum(six_ring(r + 8.0, j * PI() / 2.0 - 0.03, PI() / 2.0 + 0.06, 0.006), [34.0, 31.0, 28.0, 25.0, 22.0][i])); }
	}
	// The bottom of it.
	{ let ray = []; for i in 0..70 { let a = i * 0.0898; ray.push([six_p(a, 90.0), vec2(a.cos(), a.sin()) * -1.0]); } six.add(life::fur(ray, 26.0, life::PEN, 0.7)); }
	six.put(mouth::walker(SIX_AT + vec2(-6.0, 44.0), 92.0, 1.0, mouth::RED_INK, false));
	// The crack it started with.
	let crack = life::pts([[706, 92], [690, 150], [716, 196], [694, 236], [712, 292], [692, 340], [710, 390], [694, 440], [706, 500], [700, 580]]);
	let split = new_tube(new_polyline(crack), |t| 17.0 * (1.0 - t) + 5.0); six.add(split.flood(#{ color: life::PEN }, #{ ragged: 2.0 }), #{ covers: split, reach: 0.0 }); six.add(new_tube(new_polyline(crack).translated(vec2(14.0, 3.0)), 3.0), life::nib(life::PEN, 0.5));
	for (q, i) in crack { if i < 7 { let s = if i % 2 == 0 { 1.0 } else { -1.0 }; six.add(new_tube([q, q + vec2(s * 14.0, 6.0), q + vec2(s * 32.0, -8.0)], [5.0, 3.0, 0.6]).flood(#{ color: life::PEN })); } }
}
seed(630);
// And whatever's opening it, from the inside.
for (d, i) in [[0.02, 1], [0.16, 1], [0.30, 1], [0.44, 1], [1.00, 1], [1.14, 1], [1.27, 1], [2.14, -1], [2.00, -1], [1.87, -1], [2.70, -1], [2.84, -1], [2.98, -1], [3.12, -1], [3.66, -1], [3.81, -1], [3.96, -1], [5.47, 1], [5.62, 1], [5.77, 1]] {
	let a = d[0]; let s = d[1] * 0.02 + life::off(0.012); let r = 634.0 + life::off(14.0); let p = [six_p(a - s, 472.0), six_p(a + s * 1.4, 552.0), six_p(a + s, r)];
	six.put(life::finger([p[0], p[1], (p[1] + p[2]) * 0.5 + vec2(life::off(3.0), life::off(3.0)), p[2]], 52.0, 1.0, #{ gap: 4.2, nail: 0.5 }));
}
seed(635);
for i in 0..5 { let c = vec2(826.0 + i * 116.0, 1800.0); for r in [46.0, 43.0, 47.5] { let o = []; for j in 0..=20 { let a = j * 0.33 + r; o.push(c + vec2(a.cos(), a.sin()) * r * (1.0 + life::off(0.012))); } six.add(new_curve(o), life::nib(life::PEN, 1.1)); } six.add(new_line(c + vec2(-24.0, 26.0), c + vec2(24.0, 26.0)), life::nib(life::PEN, 0.8)); }
seed(640);
six.add(write_block(story::SHUT, vec2(90.0, 1476.0), 610.0, mouth::account(43.0)).canvas.commit_to_editor("six.shut"));
six.add(write_block("one moon is outermost. go in from the crack, round with the sun, as far as the gold", vec2(790.0, 1476.0), 530.0, mouth::red_hand(42.0)).canvas.commit_to_editor("six.aside"));
six.add(write_line("and now she is", vec2(800.0, 1716.0), mouth::red_hand(42.0)).commit_to_editor("six.is"));
journal_entry.add(leaf("moons_own_mouth_6", six, 9955, "right", "If you find this don't bring it back. If you've brought it back then put it down. If you've put it down I'm sorry, it knows where that is now.", 130.0, [new_ellipse(vec2(90.0, 1500.0), 180.0, 280.0)]));
