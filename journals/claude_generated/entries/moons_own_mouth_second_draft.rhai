// The Moon's Own Mouth, as drawn the second time: the six stops of The Moon's Own Country, gone back
// over from the last to the first by somebody who left too much there, and
// each with what was in it all along come out. It's their own book: quill,
// burnt stick and chalk, on paper that's been wet, folded and slept on.
// What's hidden, and how, is in lib/moons_own_mouth_story, and
// checks/moons_own_mouth reads it back.
import "lib/moons_own_mouth_life_second_draft" as life;
import "lib/moons_own_mouth_second_draft" as mouth;
import "lib/moons_own_mouth_story" as story;
import "lib/one_too_many" as otm;

const W = 1400.0;
const H = 1900.0;

fn leaf(name, drawn, k, side, through, down, wet) { life::leaf(name, drawn, k, side, through, down, mouth::script(46.0, "rgba(94, 62, 36, 0.15)", 0.040), wet) }
fn across(a, b, t) { let p = new_curve(life::pts(a)).points_along(12); let q = new_curve(life::pts(b)).points_along(12); let o = []; for i in 0..12 { o.push(p[i].position + (q[i].position - p[i].position) * t); } o }
fn soft(path, colour, wide) { path.flood(#{ color: colour }, #{ soft: wide }) }
// The burnt stick, rubbed on broad.
fn rubbed(points, size) { let out = new_canvas(); out.add(new_curve(points), life::stick(life::SOOT, size)); out }

// ======== one: the one that hangs ========

let one = new_canvas();
// The left as it's drawn; the right the same, folded closer in.
fn one_w(side, x, y) { if side < 0.0 { vec2(x * 1.0, y * 1.0) } else { vec2(930.0 + (930.0 - x) * 0.50, y * 1.0) } }
seed(110);
one.add(mouth::seal(vec2(930.0, 1098.0), 236.0, 7, 3, PI() / 2.0));
one.add(soft(new_ellipse(vec2(940.0, 640.0), 420.0, 480.0), "rgba(48, 29, 17, 0.45)", 300.0));
seed(120);
// What it hangs from.
one.add(life::limb(life::pts([[520, 74], [800, 90], [1080, 82], [1460, 62]]), [30.0, 27.0, 28.0, 30.0], "#6d5133", #{ gap: 3.6, veins: 0 }));
for side in [-1.0, 1.0] {
	let m = |list| list.map(|p| one_w(side, p[0], p[1]));
	let along = |list, n| new_curve(m.call(list)).points_along(n).map(|q| q.position);
	let edge = along.call([[850, 800], [740, 880], [640, 905], [470, 870], [330, 790], [190, 730], [70, 640]], 30);
	for l in [[[70, 640], [150, 520], [118, 420], [95, 330]], [[95, 330], [214, 296], [262, 212], [300, 110]], [[300, 110], [470, 236], [700, 246], [880, 150]]] { for q in along.call(l, 18) { edge.push(q); } }
	for q in along.call([[880, 150], [858, 330], [846, 560], [850, 800]], 14) { edge.push(q); }
	let skin = life::sharp(edge);
	for t in [[236, 640, 15], [760, 742, 19], [214, 420, 9]] { let c = one_w(side, t[0], t[1]); let o = []; for i in 0..9 { let a = i * 0.698; o.push(c + vec2(a.cos() * 0.6, a.sin() * 1.5) * t[2] * random_range(0.6, 1.2)); } skin = skin.subtract(life::closed(o)); }
	let bones = [[[330, 790], [180, 740], [70, 640]], [[330, 790], [205, 590], [95, 330]], [[330, 790], [345, 420], [300, 110]], [[850, 800], [852, 480], [880, 150]]];
	let dark = [life::sweep(m.call([[850, 790], [640, 890], [470, 850], [330, 780]]), 130.0, 0.9), life::sweep(m.call([[850, 200], [830, 500], [840, 780]]), 110.0, 0.9), life::sweep(m.call([[310, 130], [590, 226], [860, 160]]), 46.0, 0.55)];
	let pale = [];
	for i in 0..3 { let n = if i == 2 { 6 } else { 3 }; for j in 0..n { let t = (j + 0.5) / n + life::off(0.05); let l = across(bones[i].map(|p| { let q = one_w(side, p[0], p[1]); [q.x, q.y] }), bones[i + 1].map(|p| { let q = one_w(side, p[0], p[1]); [q.x, q.y] }), t); dark.push(life::sweep(l, 46.0 * (if side > 0.0 { 0.6 } else { 1.0 }), random_range(0.55, 0.85))); pale.push(life::sweep(l.extract(4..12).map(|q| q - vec2(30.0, 6.0) * (if side > 0.0 { 0.5 } else { 1.0 })), 8.0, 0.20)); } }
	for b in bones.extract(0..3) { let l = m.call(b); dark.push(life::sweep(l.map(|q| q + vec2(14.0, 10.0)), 40.0, 0.85)); }
	one.add(life::drawn(skin, new_gradient(["#5a4a3a", "#2b4a48", "#1d2f30"], #{ vertical: true }), dark, #{ gap: 4.6, chalk: pale, soil: 9, lie: |p| (p - one_w(side, 330.0, 790.0)).angle() + 1.35 }));
	// Its veins, let up through it.
	let veins = new_canvas(); for i in 0..26 { let b = bones[1 + (random() * 2.0).to_int()]; let l = m.call(b); let c = new_curve(l); let q = c.point_at(c.length() * random_range(0.2, 0.9)); let d = vec2(if side < 0.0 { 1.0 } else { -1.0 }, random_range(-0.7, 0.3)).normalized(); let at = q.position; let o = [at]; for j in 0..7 { d = d.rotated(life::off(0.5)); at += d * random_range(14.0, 30.0); o.push(at); } veins.add(new_curve(o), life::nib("#140c0a", random_range(0.5, 1.1))); } one.add(life::within(veins, skin));
	one.add(life::edged(skin, 3.0));
	let k = if side > 0.0 { 0.72 } else { 1.0 };
	for (b, i) in bones.extract(0..3) { let l = m.call(b); let c = new_curve(l); let p = [l[0], c.point_at(c.length() * 0.45).position, c.point_at(c.length() * 0.78).position, l[2]]; one.add(life::finger(p, 32.0 * k, mouth::HIDE, 20.0, #{})); }
	one.add(life::limb(m.call([[866, 806], [760, 876], [640, 902], [480, 864], [326, 784]]), [92.0 * k, 84.0 * k, 50.0 * k, 46.0 * k, 34.0 * k], mouth::HIDE, #{ veins: 3 }));
	one.add(life::finger(m.call([[338, 788], [306, 834], [318, 884]]), 32.0 * k, mouth::HIDE, 48.0, #{}));
	// Hair on the arm.
	let roots = []; for q in new_curve(m.call([[866, 836], [760, 906], [640, 924], [500, 886]])).points_along(90) { roots.push([q.position - vec2(0.0, 30.0 * random()), vec2(-side * 0.25, 1.0).normalized()]); } one.add(life::fur(roots, 38.0, life::PEN, 0.9));
}
seed(130);
{
	for s in [-1.0, 1.0] {
		one.add(life::limb(life::pts([[930 + s * 40, 480], [930 + s * 66, 350], [930 + s * 40, 236], [930 + s * 50, 116]]), [112.0, 82.0, 40.0, 34.0], mouth::HIDE, #{ veins: 3 }));
		for i in 0..4 { let x = 930.0 + s * 50.0 + (i - 1.5) * 25.0; one.add(life::finger([vec2(930.0 + s * 50.0 + (i - 1.5) * 10.0, 134.0), vec2(x, 98.0), vec2(x + 3.0, 62.0)], 19.0, mouth::HIDE, 0.0, #{})); one.add(life::claw(vec2(x + 3.0, 60.0), vec2(x + 9.0, 84.0), vec2(x + 3.0, 116.0), 13.0)); }
	}
	let body = life::closed(life::pts([[862, 404], [930, 380], [998, 404], [1014, 560], [1046, 720], [1026, 850], [930, 910], [834, 850], [814, 720], [846, 560]]));
	let dark = [life::turning(body, 90.0, 0.95), life::sweep(life::pts([[930, 420], [926, 620], [932, 850]]), 26.0, 0.8), life::sweep(life::pts([[850, 560], [846, 700], [870, 840]]), 30.0, 0.5)]; let pale = [];
	for i in 0..8 { let y = 510.0 + i * 43.0; let w = 74.0 + i * 5.0; for s in [-1.0, 1.0] { let r = |d| [vec2(930.0 + s * 8.0, y + 20.0 + d), vec2(930.0 + s * w * 0.6, y + 6.0 + d), vec2(930.0 + s * w * 1.05, y - 30.0 + d)]; dark.push(life::sweep(r.call(10.0), 17.0, 0.85)); pale.push(life::sweep(r.call(-8.0), 7.0, if s < 0.0 { 0.6 } else { 0.3 })); } }
	one.add(life::drawn(body, mouth::HIDE, dark, #{ gap: 4.0, chalk: pale, lie: 0.15, soil: 6 })); one.add(life::edged(body, 3.4));
	// Its fur, hanging the wrong way up.
	let roots = []; for i in 0..620 { let y = random_range(390.0, 500.0); let x = 930.0 + life::off(70.0); if random() < 0.55 { y = random_range(800.0, 905.0); x = 930.0 + life::off(98.0); } else if random() < 0.3 { y = random_range(480.0, 800.0); x = 930.0 + (if random() < 0.5 { -1.0 } else { 1.0 }) * random_range(76.0, 104.0); } roots.push([vec2(x, y), vec2((x - 930.0) * 0.003, 1.0).normalized()]); }
	one.add(life::fur(roots.extract(0..380), 74.0, life::PEN, 1.1)); one.add(life::fur(roots.extract(380..620), 60.0, "#5c4130", 1.0));
}
seed(140);
one.add(soft(new_ellipse(vec2(938.0, 960.0), 150.0, 150.0), "rgba(14, 9, 8, 0.6)", 120.0));
one.add(life::skull(vec2(930.0, 1052.0), 330.0, PI() + 0.06, [[0.115, -0.36], [0.22, -0.58], [0.42, -0.70], [0.62, -0.62], [0.70, -0.40]], 0.05, "#6fcfb8"));
seed(150);
// Everybody it's been, by a cord each.
for (d, i) in [[1062, 356, 176, -0.07], [1214, 402, 186, 0.09], [1092, 600, 172, 0.12], [1236, 640, 168, -0.11]] {
	let at = vec2(d[0], d[1]); let k = d[2] * 1.0; let m = |side, x, y| at + vec2(side * x * k * 0.36, y * k).rotated(d[3]);
	one.add(mouth::rope([m.call(1.0, 0.0, -0.44), m.call(1.0, 0.04, -0.62), vec2(d[0] + 3.0, 196.0 + i * 5.0)], 5.0, "#8d7244"));
	one.add(soft(new_ellipse(at + vec2(12.0, 14.0), k * 0.38, k * 0.52), "rgba(8, 5, 5, 0.7)", 30.0));
	// Where it was cut round, dried.
	let drip = []; for j in 0..26 { let a = 0.35 + j * 0.095; let e = m.call(1.0, a.cos() * 0.80, a.sin() * 0.44); drip.push([e, vec2(life::off(0.1), 1.0).normalized()]); } one.add(life::fur(drip, k * 0.20, "#3d1410", 1.5));
	one.add(life::visage(m, k, #{ eyes: ["shut", "shut"], whole: true, colour: ["#c9ad82", "#b8976c", "#cdb48a", "#b0926e"][i], gap: 2.7, soil: 3 }));
	let hook = m.call(1.0, 0.0, -0.44); one.add(new_circle(hook, 4.5).flood(#{ color: life::SOOT }));
	for s in [-1.0, 1.0] { for j in 0..4 { let e = m.call(s, 0.14 + 0.13 * j, 0.282); one.add(new_line(e + vec2(-1.0, -8.0), e + vec2(1.5, 8.0)), life::nib(life::PEN, 1.0)); } }
}
seed(160);
{
	// The square, sewn on the wing.
	for (ch, i) in story::square() {
		let c = vec2(432.0 + (i % 4) * 108.0, 330.0 + (i / 4) * 108.0) + vec2(life::off(4.0), life::off(4.0)); let turn = life::off(0.05);
		one.add(mouth::scrap(c, 88.0, 88.0, turn)); one.add(mouth::cut(ch, c, 62.0, "#1c100b"));
		for q in [[-1, -1], [1, -1], [1, 1], [-1, 1]] { let e = c + vec2(q[0], q[1]) * 38.0; one.add(mouth::stitch(e, e + vec2(q[0], q[1]) * 15.0)); }
	}
	// And the hide that goes on it, on its sticks, horns up.
	let o = vec2(112.0, 1046.0); let s = 62.0; let big = s * 4.0;
	one.add(soft(new_rectangle(o + vec2(big, big) * 0.5 + vec2(10.0, 14.0), big, big), "rgba(20, 12, 9, 0.55)", 40.0));
	for l in [[[-0.13, -0.05], [1.13, -0.03]], [[-0.12, 1.04], [1.13, 1.05]], [[-0.05, -0.13], [-0.04, 1.13]], [[1.04, -0.12], [1.05, 1.13]]] { let a = o + vec2(l[0][0], l[0][1]) * big; let b = o + vec2(l[1][0], l[1][1]) * big; one.add(life::limb([a, (a + b) * 0.5 + vec2(life::off(4.0), life::off(4.0)), b], [16.0, 14.0, 15.0], "#6d5133", #{ gap: 2.8, veins: 0, soil: 2 })); }
	let edge = []; for q in [[0, 0, 1, 0], [1, 0, 1, 1], [1, 1, 0, 1], [0, 1, 0, 0]] { for i in 0..6 { let t = i / 6.0; let sag = 0.035 * (t * PI() * 2.0).sin().abs(); let n = vec2(q[1] - q[3], q[2] - q[0]); edge.push(o + (vec2(q[0] + (q[2] - q[0]) * t, q[1] + (q[3] - q[1]) * t) + n * (sag - 0.02)) * big); } }
	let hide = life::closed(edge); let dark = [life::turning(hide, 46.0, 0.8)]; for i in 0..7 { let a = o + vec2(random(), random()) * big; dark.push(life::sweep([a, a + vec2(life::off(50.0), life::off(50.0)), a + vec2(life::off(90.0), life::off(90.0))], 18.0, 0.42)); }
	one.add(life::drawn(hide, "#a5835a", dark, #{ gap: 4.0, soil: 6, lie: 0.5 })); one.add(life::edged(hide, 2.8));
	for i in 0..6 { let t = (i + 0.5) / 6.0; for e in [[vec2(t, 0.05), vec2(t + 0.03, -0.055)], [vec2(t, 0.95), vec2(t - 0.03, 1.055)], [vec2(0.05, t), vec2(-0.055, t + 0.03)], [vec2(0.95, t), vec2(1.055, t - 0.03)]] { one.add(mouth::stitch(o + e[0] * big, o + e[1] * big)); } }
	for x in [0.34, 0.66] { let w = if x < 0.5 { -1.0 } else { 1.0 }; one.add(life::horn([o + vec2(x * big, -4.0), o + vec2(x * big + w * 24.0, -30.0), o + vec2(x * big + w * 26.0, -58.0), o + vec2(x * big + w * 10.0, -82.0)], 24.0, "#5a4638", 2.8)); }
	for h in story::HOLES { let c = o + vec2((h[1] + 0.5) * s, (h[0] + 0.5) * s); let r = []; for i in 0..14 { let a = i * 0.4488; r.push(c + vec2(a.cos(), a.sin()) * 23.0 * random_range(0.84, 1.12)); } let hole = life::closed(r); one.add(new_tube(hole, 6.0).flood(#{ color: "#5b4128" }, #{ ragged: 1.0 })); one.add(hole.flood(#{ color: "#0d0807" })); one.add(hole, life::nib(life::PEN, 1.9)); for i in 0..7 { let a = i * 0.9 + 0.3; let d = vec2(a.cos(), a.sin()); one.add(life::line([c + d * 23.0, c + d * random_range(28.0, 38.0)], 2.0)); } }
}
seed(165);
one.add(new_line(vec2(930.0, 20.0), vec2(934.0, 1400.0)), life::lead(1.8)); one.add(new_ellipse(vec2(930.0, 1080.0), 130.0, 190.0), life::lead(1.8));
one.add(new_line(vec2(70.0, 1000.0), vec2(1330.0, 1004.0)), life::lead(1.4)); for x in [70.0, 930.0, 1330.0] { one.add(new_line(vec2(x, 988.0), vec2(x, 1018.0)), life::nib("#4a2c1a", 1.0)); }
seed(170);
let title = otm::hand(otm::capitals(), 116.0, new_brush_style("#1a0f0b", "Rough Ink", #{ brush_size: 3.4, min_pressure: 0.12, max_pressure: 0.66, pressure_profile: "taper", pressure_wander: 0.4, pressure_wander_length: 24.0 }), 0.92, 0.1);
title.style.passes = 5; title.style.pass_end_jitter = 9.0; title.style.stroke_point_jitter = 1.6; title.paragraph = new_paragraph_style(#{ line_height: 0.94 });
one.add(write_block("THE MOON'S OWN MOUTH", vec2(90.0, 1450.0), 520.0, title).canvas.commit_to_editor("one.title"));
one.add(write_block(story::HANGS, vec2(690.0, 1480.0), 610.0, mouth::account(43.0)).canvas.commit_to_editor("one.hangs"));
one.add(write_block("lay it on, horns up, then turn it with the sun", vec2(410.0, 1080.0), 230.0, mouth::red_hand(39.0)).canvas.commit_to_editor("one.aside"));
one.add(mouth::moons(5, vec2(1110.0, 1408.0), 17.0).commit_to_editor("one.moons"));
one.add(mouth::jotted("nine ells tip to tip, and that's folded", vec2(64.0, 850.0), 200.0, 25.0, -0.05));
one.add(mouth::jotted("the third one down is mine", vec2(1206.0, 960.0), 150.0, 25.0, 0.06));
one.add(mouth::jotted("breathes once an hour", vec2(520.0, 950.0), 160.0, 25.0, 0.05));
journal_entry.add(leaf("moons_own_mouth_second_draft_1", one, 9800, "left", "Went back. Nobody goes back. Slept in the wall with the bees gone quiet and my hands under me so they'd stay where they were. Eleven days of water if I don't talk. I've started talking.", 130.0, [new_circle(vec2(120.0, 1880.0), 260.0)]));

// ======== two: what holds the lamps ========

let two = new_canvas();
seed(210);
{
	// The dark, rubbed on till the stick gave out.
	let night = []; for i in 0..=28 { night.push(vec2(-60.0 + i * 54.0, 640.0 + 90.0 * (i * 0.9).sin() + life::off(60.0))); } night.push(vec2(1500.0, -60.0)); night.push(vec2(-60.0, -60.0));
	two.add(life::sharp(night).flood(#{ color: "rgba(13, 9, 9, 0.90)" }, #{ soft: 210.0 }));
	two.add(new_rectangle(vec2(700.0, 130.0), 1520.0, 560.0).flood(#{ color: "#0f0a0a" }, #{ soft: 160.0 }));
	for i in 0..46 { let x = random_range(-30.0, 1430.0); let y = random_range(300.0, 640.0); two.add(rubbed([vec2(x, y - 120.0), vec2(x + life::off(24.0), y + 60.0), vec2(x + life::off(40.0), y + random_range(140.0, 300.0))], random_range(9.0, 26.0))); }
	for i in 0..60 { let x = random_range(-20.0, 1400.0); let y = random_range(-20.0, 560.0); let c = new_curve([vec2(x, y), vec2(x - 26.0, y + 60.0), vec2(x - 60.0, y + random_range(110.0, 200.0))]); two.add(new_tube(c, |t| 1.5 * (t * PI()).sin()).flood(#{ color: "rgba(120, 150, 140, 0.16)" }, #{ grain: 0.4 })); }
	two.add(soft(new_ellipse(vec2(700.0, 250.0), 460.0, 260.0), "rgba(120, 66, 34, 0.38)", 260.0));
}
seed(220);
let tips = [];
{
	let fingers = [
		[[440, 170], [200, 132], [112, 372], [150, 556]], [[486, 262], [300, 336], [276, 556], [345, 682]], [[568, 322], [452, 484], [498, 652], [500, 768]],
		[[676, 348], [640, 524], [712, 684], [702, 818]], [[800, 330], [904, 474], [866, 640], [880, 752]], [[906, 262], [1094, 330], [1116, 556], [1060, 676]], [[958, 170], [1208, 126], [1306, 360], [1250, 540]],
	];
	for f in fingers { let p = life::pts(f); let on = (p[3] - p[2]).normalized(); tips.push(p[3] + on * 72.0); }
	two.add(life::limb(life::pts([[706, -120], [700, -20], [704, 60], [700, 150]]), [330.0, 290.0, 300.0, 420.0], mouth::SKIN, #{ gap: 4.8, veins: 3, soil: 7 }));
	for i in [0, 6, 1, 5, 2, 4, 3] { two.add(life::finger(life::pts(fingers[i]), 92.0, [mouth::HIDE, mouth::SKIN, "#94705a"][[0, 1, 2, 2, 2, 1, 0][i]], 78.0, #{ gap: 4.4, soil: 5 })); }
	let palm = life::closed(life::pts([[540, 30], [452, 84], [396, 160], [440, 268], [552, 354], [690, 384], [828, 356], [950, 266], [1000, 156], [946, 84], [860, 30], [704, 10]]));
	let dark = [life::turning(palm, 120.0, 0.95), life::sweep(life::pts([[560, 260], [720, 292], [880, 254]]), 46.0, 0.7)]; let pale = []; let cords = new_canvas();
	for f in fingers { let r = vec2(f[0][0], f[0][1]); let a = vec2(700.0 + (r.x - 700.0) * 0.46, 20.0); let m = (a + r) * 0.5 + vec2((r.x - 700.0) * 0.10, 0.0); dark.push(life::sweep([a + vec2(18.0, 10.0), m + vec2(18.0, 12.0), r + vec2(12.0, 10.0)], 34.0, 0.85)); pale.push(life::sweep([a, m, r], 13.0, 0.55)); cords.add(life::line([a + vec2(9.0, 6.0), m + vec2(9.0, 7.0), r + vec2(4.0, 4.0)], 3.4)); pale.push(life::sweep([r - vec2(20.0, 22.0), r + vec2(8.0, -26.0)], 16.0, 0.6)); dark.push(life::sweep([r + vec2(-30.0, 26.0), r + vec2(10.0, 36.0), r + vec2(36.0, 14.0)], 22.0, 0.8)); }
	two.add(life::drawn(palm, mouth::SKIN, dark, #{ gap: 4.6, chalk: pale, lie: 0.25, soil: 9 })); two.add(life::within(cords, palm));
	two.add(new_curve(life::pts([[396, 160], [440, 268], [552, 354], [690, 384], [828, 356], [950, 266], [1000, 156]])), life::nib(life::PEN, 2.6));
	// It has a mouth on the back of it, and it's humming.
	let lip = |k| life::closed(life::pts([[548, 190], [630, 132], [720, 116], [810, 132], [892, 184], [810, 246], [720, 264], [630, 250]]).map(|q| vec2(720.0, 190.0) + (q - vec2(720.0, 190.0)) * k));
	two.add(soft(lip.call(1.22), "rgba(40, 14, 11, 0.75)", 40.0));
	let around = lip.call(1.10); let e = around.points_along(40).map(|q| q.position); 
	two.add(lip.call(1.04).flood(#{ color: "#0c0606" }));
	for i in 0..10 { let x = 576.0 + i * 29.0; let u = ((x + 14.0 - 720.0) / 172.0) ** 2; two.add(life::tooth(vec2(x, 124.0 + 50.0 * u), vec2(x + 27.0, 124.0 + 50.0 * u), vec2(x + 14.0 + life::off(4.0), 196.0 + life::off(8.0) - 14.0 * u), mouth::IVORY)); if i < 9 { two.add(life::tooth(vec2(x + 14.0, 254.0 - 50.0 * u), vec2(x + 41.0, 254.0 - 50.0 * u), vec2(x + 28.0 + life::off(4.0), 188.0 + life::off(8.0) + 14.0 * u), mouth::IVORY)); } }
	two.add(mouth::gum(e, 38.0));
	for i in 0..5 { let x = 640.0 + i * 36.0 + life::off(8.0); two.add(new_tube([vec2(x, 176.0), vec2(x + life::off(4.0), 214.0)], 1.0).flood(#{ color: "rgba(214, 200, 170, 0.5)" })); }
	// Lamplight rings, brass, on three of them.
	for i in [0, 2, 4, 6] { let a = vec2(fingers[i][0][0], fingers[i][0][1]); let b = vec2(fingers[i][1][0], fingers[i][1][1]); let on = (b - a).normalized(); let up = vec2(-on.y, on.x); let c = a + (b - a) * 0.55; let ring = new_tube([c - up * 37.0, c + on * 7.0, c + up * 37.0], 15.0, #{ caps: "round" }); two.add(life::drawn(ring, mouth::BRASS, [life::turning(ring, 16.0, 0.95), life::sweep([c + up * 6.0, c + up * 37.0], 18.0, 0.8)], #{ gap: 2.6, soil: 1, chalk: [life::sweep([c - up * 24.0, c - up * 10.0], 6.0, 0.9)] })); two.add(life::edged(ring, 2.2)); }
}
seed(230);
{
	let strung = story::strung(); let robes = [mouth::TEAL, mouth::RUST, mouth::PLUM, mouth::OXBLOOD, mouth::OCHRE, mouth::TEAL, mouth::RUST];
	// The sand they've grown into.
	two.add(soft(new_ellipse(vec2(700.0, 1606.0), 760.0, 44.0), "rgba(16, 10, 8, 0.72)", 70.0));
	for i in 0..7 {
		let at = vec2(130.0 + i * 190.0, 1424.0 + 14.0 * (i % 2)); two.add(mouth::sitter(at, 106.0, robes[i]));
		two.add(mouth::scrap(at + vec2(0.0, 84.0), 74.0, 142.0, life::off(0.04))); for r in 0..2 { two.add(mouth::cut(strung[i][r], at + vec2(0.0, 52.0 + r * 64.0), 58.0, "#1c100b")); }
		two.add(mouth::stitch(at + vec2(-26.0, 20.0), at + vec2(-20.0, 6.0))); two.add(mouth::stitch(at + vec2(26.0, 20.0), at + vec2(21.0, 5.0)));
	}
	let roots = []; for i in 0..260 { roots.push([vec2(random_range(0.0, 1400.0), 1602.0 + life::off(12.0)), vec2(life::off(0.8), -1.0).normalized()]); } two.add(life::fur(roots, 22.0, life::PEN, 0.9));
	for i in 0..60 { let c = vec2(random_range(0.0, 1400.0), 1618.0 + 26.0 * random()); two.add(new_ellipse(c, 2.0 + 5.0 * random() ** 2, 1.5 + 2.0 * random()).flood(#{ color: "rgba(24, 14, 10, 0.8)" })); }
	for i in 0..16 { let x = 90.0 * i + life::off(40.0); two.add(life::line([vec2(x - 80.0, 1618.0 + 24.0 * random()), vec2(x, 1612.0 + 24.0 * random()), vec2(x + 90.0, 1620.0 + 24.0 * random())], 1.8)); }
	for (who, i) in story::CORDS {
		let a = tips[i]; let b = vec2(130.0 + who * 190.0, 1424.0 + 14.0 * (who % 2) - 38.0);
		let line = [a, vec2(a.x + life::off(6.0), a.y + (980.0 - a.y) * 0.62), vec2(a.x + (b.x - a.x) * 0.16, 985.0), vec2((a.x + b.x) / 2.0, 1090.0), vec2(b.x - (b.x - a.x) * 0.14, 1200.0), vec2(b.x, 1290.0), b];
		two.add(mouth::rope(line, 9.0, ["#b0822c", "#97291d", "#3b8579", "#cdb78a", "#b0822c", "#97291d", "#3b8579"][i]));
		for t in 0..3 { two.add(new_ellipse(a - vec2(0.0, 8.0 + t * 7.0), 12.0, 5.0), life::nib(life::PEN, 2.0)); }
	}
}
seed(240);
two.add(write_block(story::HOLDS, vec2(90.0, 1668.0), 1210.0, mouth::account(43.0)).canvas.commit_to_editor("two.holds"));
two.add(write_line("take its fingers from the left, twice", vec2(90.0, 1862.0), mouth::red_hand(40.0)).commit_to_editor("two.aside"));
two.add(mouth::moons(4, vec2(1130.0, 1846.0), 17.0).commit_to_editor("two.moons"));
two.add(mouth::jotted("no lamps. there were never any lamps", vec2(1226.0, 990.0), 150.0, 26.0, 0.05));
two.add(mouth::jotted("don't look round when it stops", vec2(54.0, 1010.0), 140.0, 26.0, -0.06));
journal_entry.add(leaf("moons_own_mouth_second_draft_2", two, 9831, "right", "Went back. Nobody goes back. Slept in the wall with the bees gone quiet and my hands under me so they'd stay where they were. Eleven days of water if I don't talk. I've started talking.", 1120.0, [new_circle(vec2(1330.0, 1240.0), 190.0)]));

// ======== three: the buyer ========

let three = new_canvas();
const THREE_AT = vec2(700.0, 1290.0);
let back_of_it = "It didn't have a price on it. I should have asked. You always ask. My mother sold teeth on the coast road and she'd have asked. It counted me twice and then it counted what was behind me.";
seed(310);
three.add(mouth::seal(vec2(700.0, 1090.0), 470.0, 9, 4, -PI() / 2.0));
three.add(soft(new_ellipse(vec2(710.0, 1240.0), 420.0, 660.0), "rgba(44, 26, 15, 0.60)", 340.0));
seed(320);
let flip = |list, side| if side < 0.0 { life::pts(list) } else { list.map(|p| vec2(1400.0 - p[0], p[1])) };
let cuff = |at, wide, turn| { let out = new_canvas(); let c = |x, y| at + vec2(x, y).rotated(turn) * wide; let ring = new_tube([c.call(-0.62, 0.0), c.call(0.0, 0.10), c.call(0.62, 0.0)], wide * 0.32, #{ caps: "round" }); out.add(life::drawn(ring, mouth::BRASS, [life::turning(ring, wide * 0.3, 0.9), life::sweep([c.call(0.3, 0.05), c.call(0.62, 0.0)], wide * 0.4, 0.9)], #{ gap: 2.6, soil: 1, chalk: [life::sweep([c.call(-0.42, 0.0), c.call(-0.15, 0.04)], wide * 0.10, 0.9)] })); out.add(life::edged(ring, 2.0)); out };
{
	// The arms behind.
	for n in [[2, -1.0], [11, 1.0]] {
		let side = n[1];
		three.add(life::limb(flip.call([[590, 960], [450, 1090], [330, 1220], [252, 1176], [236, 1050]], side), [104.0, 86.0, 58.0, 62.0, 36.0], mouth::HIDE, #{ veins: 3 }));
		three.add(life::hand(vec2(700.0 + side * 466.0, 1072.0), n[0], 236.0, if n[0] == 2 { 0.34 } else { 1.26 }, side * 0.05, mouth::HIDE, 0.0));
		three.add(cuff.call(vec2(700.0 + side * 464.0, 1092.0), 50.0, 0.04 * side));
	}
	let robe = life::closed(life::pts([[600, 800], [520, 960], [450, 1240], [392, 1560], [330, 1826], [520, 1862], [700, 1846], [880, 1862], [1070, 1826], [1008, 1560], [950, 1240], [880, 960], [800, 800]]));
	let folds = []; for side in [-1.0, 1.0] { for t in [0.06, 0.24, 0.42, 0.60, 0.80, 0.98] { let a = new_curve(flip.call([[604, 830], [530, 1000], [470, 1240], [410, 1560], [352, 1830]], side)).points_along(6); let b = new_curve(flip.call([[660, 830], [590, 960], [540, 1240], [600, 1600], [660, 1836]], side)).points_along(6); let l = []; for i in 0..6 { l.push(a[i].position + (b[i].position - a[i].position) * (t + life::off(0.04))); } folds.push(l); } }
	three.add(life::cloth(robe, new_gradient(["#7c3f26", "#63301f", "#3d1f1a"], #{ vertical: true }), folds, #{ deep: 46.0, gap: 4.8, soil: 12, edge: 3.6 }));
	let hem = []; for i in 0..150 { hem.push([vec2(336.0 + i * 4.9, 1830.0 + 24.0 * random()), vec2(life::off(0.2), 1.0).normalized()]); } three.add(life::fur(hem, 40.0, life::PEN, 1.2));
}
seed(330);
{
	// Where the others went: a door, and inside it a door, and back and back.
	let far = THREE_AT + vec2(0.0, 40.0);
	let arch = |k| new_curve([[-128.0, 296.0], [-142.0, 40.0], [-138.0, -150.0], [-92.0, -290.0], [0.0, -390.0], [92.0, -290.0], [138.0, -150.0], [142.0, 40.0], [128.0, 296.0]].map(|q| far + vec2(q[0], q[1]) * k)).points_along(54).map(|q| q.position);
	let hole = life::sharp(arch.call(1.0));
	// The meat round it.
	three.add(soft(life::sharp(arch.call(1.22)), "rgba(30, 9, 8, 0.85)", 50.0)); three.add(mouth::gum(arch.call(1.07), 34.0));
	three.add(hole.flood(#{ color: "#0a0606" }));
	let k = 0.93; let stones = ["#241912", "#33241a", "#463121", "#5e4127", "#7b542d", "#a06f34", "#c4903f", "#e0b658"];
	for d in 0..8 {
		let frame = arch.call(k); let inner = arch.call(k * 0.86); let ring = life::sharp(frame); let gap = (4.4 * k).max(2.4);
		three.add(life::drawn(ring, stones[d], [life::turning(ring, 60.0 * k, 0.9), life::sweep(frame.extract(0..54), 16.0 * k, 0.85)], #{ gap: gap, soil: if d < 5 { 3 } else { 0 }, smoke: 0.9 - d * 0.09, lie: 1.45 }));
		// Its stones.
		for j in 0..20 { let q = 1 + (j * 2.65).to_int(); three.add(life::line([frame[q], inner[q]], (2.6 * k).max(0.9))); }
		three.add(new_polyline(frame), life::nib(life::PEN, (2.6 * k).max(0.9))); three.add(new_polyline(inner), life::nib(life::PEN, (1.8 * k).max(0.8)));
		three.add(life::sharp(inner).flood(#{ color: "#0d0807" }, #{ soft: 5.0 * k }));
		// Every one of them has teeth over it.
		if d < 5 { for j in 0..9 { let q = 13 + j * 3; let a = inner[q]; let b = inner[q + 2]; let m = (a + b) * 0.5; three.add(mouth::fang(a, b, m + (far + vec2(0.0, -60.0 * k) - m).normalized() * (40.0 + life::off(8.0)) * k, ["#8f7a52", "#a08a5e", "#b0905a", "#bf9a58", "#cda75c"][d])); } }
		k *= 0.745;
	}
	three.add(soft(new_ellipse(far + vec2(0.0, 6.0), 60.0, 90.0), "rgba(226, 128, 40, 0.55)", 70.0)); three.add(soft(new_ellipse(far + vec2(0.0, 2.0), 15.0, 34.0), "#f7dc8c", 12.0));
	three.add(mouth::walker(far + vec2(-4.0, 62.0), 66.0, 1.0, "#8c1a10", true));
	// Its ribs, swung open like doors.
	for side in [-1.0, 1.0] { for i in 0..8 {
		let y = -0.72 + i * 0.205; let w = if y < -0.4 { 96.0 + 46.0 * (y + 0.72) / 0.32 } else { 140.0 }; let a = THREE_AT + vec2(side * (w + 6.0), y * 372.0); let l = 122.0 + 36.0 * (1.0 - (i - 3.5).abs() / 4.0) + life::off(8.0); let ragged = [a, a + vec2(side * l * 0.42, -38.0), a + vec2(side * l * 0.88, -20.0), a + vec2(side * l, 34.0)];
		three.add(soft(new_tube(ragged.map(|q| q + vec2(6.0, 18.0)), 20.0), "rgba(8, 4, 4, 0.8)", 18.0));
		three.add(life::limb(ragged, [20.0, 25.0, 19.0, 9.0], life::BONE, #{ gap: 3.0, veins: 0, soil: 3 }));
		if random() < 0.7 { let c = new_curve(ragged).point_at(l * random_range(0.3, 0.7)).position; three.add(life::line([c + vec2(-3.0, -11.0), c + vec2(3.0, 0.0), c + vec2(-2.0, 11.0)], 2.0)); }
		let sinew = []; for j in 0..5 { let q = new_curve(ragged).point_at(l * (0.05 + 0.10 * j)).position; sinew.push([q + vec2(0.0, 8.0), vec2(-side * 0.4, 1.0).normalized()]); } three.add(life::fur(sinew, 24.0, "#4b1813", 1.5));
	} }
}
seed(340);
{
	// The arms before: two held up, two holding it open.
	for n in [[1, -1.0], [3, 1.0]] {
		let side = n[1];
		three.add(life::limb(flip.call([[606, 850], [500, 906], [404, 884], [366, 790], [384, 668]], side), [112.0, 96.0, 64.0, 66.0, 38.0], mouth::SKIN, #{ veins: 3 }));
		three.add(life::hand(vec2(700.0 + side * 316.0, 684.0), n[0], 240.0, 0.40, side * 0.04, mouth::SKIN, 0.0));
		three.add(cuff.call(vec2(700.0 + side * 315.0, 704.0), 52.0, 0.03 * side));
	}
	for side in [-1.0, 1.0] {
		three.add(life::limb(flip.call([[588, 1010], [450, 1130], [404, 1290], [466, 1374], [528, 1356]], side), [92.0, 78.0, 52.0, 52.0, 40.0], mouth::HIDE, #{ veins: 3 }));
		for i in 0..4 { three.add(life::finger(flip.call([[514, 1334 + i * 14], [554, 1318 + i * 21], [590, 1338 + i * 21]], side), 23.0, mouth::HIDE, 22.0, #{})); }
	}
	// The hood.
	for side in [-1.0, 1.0] { three.add(life::horn(flip.call([[640, 540], [574, 484], [542, 410], [576, 340], [642, 336]], side), 56.0, "#5a4638", 3.6)); }
	let hood = life::closed(life::pts([[548, 884], [540, 740], [562, 610], [616, 510], [700, 436], [784, 510], [838, 610], [860, 740], [852, 884], [700, 946]]));
	let folds = []; for side in [-1.0, 1.0] { for l in [[[684, 452], [604, 556], [570, 720], [572, 880]], [[690, 476], [626, 566], [592, 700], [600, 900]], [[640, 860], [620, 890], [628, 926]]] { folds.push(flip.call(l, side)); } }
	three.add(life::cloth(hood, new_gradient(["#7c3f26", "#5a2b1d"], #{ vertical: true }), folds, #{ deep: 40.0, gap: 4.2, soil: 6, edge: 3.6 }));
	let dark = life::closed(life::pts([[700, 512], [628, 588], [602, 700], [628, 824], [700, 886], [772, 824], [798, 700], [772, 588]]));
	three.add(soft(dark, "#070404", 16.0)); three.add(dark, life::nib(life::PEN, 3.0));
	let trim = life::flank(new_curve(life::pts([[604, 838], [586, 700], [616, 580], [700, 498], [784, 580], [814, 700], [796, 838]])), |t| 1.0, 0.0);
	three.add(new_curve(trim), life::nib("#a07a34", 2.2));
	// Three mouths, and nothing to go with them.
	three.add(mouth::grin(vec2(700.0, 612.0), 46.0)); three.add(mouth::grin(vec2(700.0, 704.0), 74.0)); three.add(mouth::grin(vec2(700.0, 806.0), 54.0));
}
seed(345);
three.add(new_line(vec2(700.0, 330.0), vec2(702.0, 1880.0)), life::lead(1.6)); three.add(new_ellipse(vec2(700.0, 700.0), 150.0, 236.0), life::lead(1.8));
seed(350);
three.add(write_block(story::BUYS, vec2(90.0, 104.0), 1210.0, mouth::account(43.0)).canvas.commit_to_editor("three.buys"));
three.add(write_block("count them, from the left. count again", vec2(90.0, 1430.0), 230.0, mouth::red_hand(43.0)).canvas.commit_to_editor("three.aside"));
three.add(mouth::moons(3, vec2(1180.0, 1800.0), 19.0).commit_to_editor("three.moons"));
three.add(mouth::jotted("warm air coming out of it. smells of bread", vec2(1130.0, 1440.0), 190.0, 26.0, 0.04));
journal_entry.add(leaf("moons_own_mouth_second_draft_3", three, 9862, "left", back_of_it, 300.0, [new_ellipse(vec2(1340.0, 260.0), 180.0, 260.0)]));

// ======== four: the city, over ========

let four = new_canvas();
const SUN = vec2(770.0, 640.0);
seed(410);
{
	// The sun, looking.
	four.add(soft(new_circle(SUN, 420.0), "rgba(96, 26, 14, 0.55)", 240.0));
	let ball = new_circle(SUN, 322.0); four.add(life::drawn(ball, new_gradient(["#7a2614", "#8c2b16", "#4a1510"], #{ center: SUN, radius: 330.0 }), [life::sweep(new_arc(SUN, 312.0, 0.0, 6.25).points_along(40).map(|q| q.position), 60.0, 0.85)], #{ gap: 5.0, soil: 8, lie: |p| (p - SUN).angle() }));
	let iris = new_circle(SUN, 226.0); four.add(soft(iris, "#120806", 26.0)); four.add(new_circle(SUN, 214.0).flood(#{ color: new_gradient(["#d79a3c", "#a8551d", "#5a1a10"], #{ center: SUN, radius: 220.0 }) }, #{ ragged: 4.0 }));
	for set in [["#e6bb62", 90, 0.8], ["#5a160d", 150, 1.2], [life::PEN, 170, 1.1]] { let ray = new_path(); for i in 0..set[1] { let a = random() * 6.283; let d = vec2(a.cos(), a.sin()); let r0 = random_range(60.0, 150.0); let r1 = r0 + random_range(30.0, 90.0); ray.append(new_curve([SUN + d * r0, SUN + d.rotated(life::off(0.05)) * (r0 + r1) / 2.0, SUN + d.rotated(life::off(0.03)) * r1.min(212.0)])); } if set[0] == "#e6bb62" { for l in ray.subpaths() { four.add(new_tube(l, |t| 2.6 * (t * PI()).sin()).flood(#{ color: "rgba(230, 187, 98, 0.7)" })); } } else { four.add(ray, life::nib(set[0], set[2])); } }
	let vein = new_canvas(); for i in 0..34 { let a = i * 0.1848; let d = vec2(a.cos(), a.sin()); let at = SUN + d * 316.0; let way = d * -1.0; let o = [at]; for j in 0..6 { way = way.rotated(life::off(0.6)); at += way * 14.0; o.push(at); } vein.add(new_curve(o), life::nib("#2c0b08", random_range(0.7, 1.5))); } four.add(vein);
	let slit = life::sharp(new_curve([SUN + vec2(0.0, -208.0), SUN + vec2(40.0, -80.0), SUN + vec2(42.0, 70.0), SUN + vec2(0.0, 208.0)]).points_along(20).map(|q| q.position) + new_curve([SUN + vec2(0.0, 208.0), SUN + vec2(-42.0, 70.0), SUN + vec2(-40.0, -80.0), SUN + vec2(0.0, -208.0)]).points_along(20).map(|q| q.position));
	four.add(soft(slit, "#070303", 16.0)); four.add(slit.flood(#{ color: "#070303" }));
	four.add(new_ellipse(SUN + vec2(-92.0, -104.0), 30.0, 15.0, #{ angle: -0.7 }).flood(#{ color: "rgba(240, 220, 178, 0.75)" }, #{ soft: 12.0 }));
	// Lids, of a sort.
	for r in [330.0, 344.0, 366.0] { for i in 0..5 { let a = i * 1.26 + random(); four.add(new_arc(SUN, r + life::off(5.0), a, a + random_range(0.7, 1.3)), life::nib(life::PEN, random_range(1.0, 2.2))); } }
	let burn = []; for i in 0..220 { let a = random() * 6.283; burn.push([SUN + vec2(a.cos(), a.sin()) * random_range(330.0, 380.0), vec2(a.cos(), a.sin())]); } four.add(life::fur(burn, 64.0, "#3a120b", 1.1));
}
seed(420);
{
	four.add(soft(new_rectangle(vec2(700.0, 1700.0), 1700.0, 560.0), "rgba(110, 70, 38, 0.42)", 160.0));
	let far = [[-60, 1420], [300, 1396], [700, 1430], [1080, 1400], [1460, 1424]]; let by = [[-60, 1960], [300, 1930], [700, 1950], [1080, 1900], [1460, 1930]];
	four.add(new_curve(life::pts(far)), life::nib(life::PEN, 2.2)); four.add(rubbed(across(far, by, 0.02), 7.0));
	for i in 0..54 { let t = random() ** 1.4 * 0.62; let l = across(far, by, t); let a = (random() * 8.0).to_int(); four.add(life::line(l.extract(a..a + 3), 1.2 + 1.8 * t)); }
	for i in 0..120 { let c = vec2(random_range(0.0, 1400.0), random_range(1430.0, 1770.0)); four.add(new_ellipse(c, 1.0 + 3.6 * random() ** 3, 1.0 + 1.4 * random()).flood(#{ color: "rgba(26, 15, 10, 0.75)" })); }
}
// A leg that's an arm, over its own back and down on its hand.
let arm = |l, k, colour| {
	let out = new_canvas(); let p = life::pts(l); let f = p[3];
	out.add(soft(new_ellipse(f + vec2(10.0, 40.0) * k, 84.0 * k, 16.0 * k), "rgba(10, 6, 5, 0.75)", 26.0));
	for i in [0, 4, 1, 3, 2] { let s = i - 2.0; out.add(life::finger([f + vec2(s * 9.0, -6.0) * k, f + vec2(s * 25.0, 8.0) * k, f + vec2(s * 38.0, 40.0 - s.abs() * 3.0) * k], 21.0 * k, colour, 20.0 * k, #{ soil: 1 })); }
	let mid = |a, b, t| a + (b - a) * t;
	out.add(life::finger([p[0], p[1], p[2], p[3] + vec2(0.0, 8.0) * k], 82.0 * k, colour, 0.0, #{ soil: 7, gap: 4.4 }));
	let hair = []; for i in 0..36 { let t = random(); let e = mid.call(p[1], p[2], t); hair.push([e + vec2(life::off(24.0) * k, 0.0), vec2(life::off(0.8), 1.0).normalized()]); } out.add(life::fur(hair, 26.0 * k, life::PEN, 0.8));
	// Where it goes in.
	let tuft = []; for i in 0..130 { let a = random() * 6.283; let e = p[0] + vec2(a.cos() * 48.0, a.sin() * 40.0 - 6.0) * k * random(); tuft.push([e, vec2(life::off(0.35), 1.0).normalized()]); } out.add(life::fur(tuft, 60.0 * k, life::PEN, 1.0)); out.add(life::fur(tuft.extract(0..40), 46.0 * k, "#5c4130", 1.0));
	out
};
seed(430);
for l in [[[540, 820], [420, 520], [372, 1010], [350, 1390]], [[680, 820], [590, 440], [470, 960], [500, 1408]], [[880, 820], [980, 440], [1060, 960], [1010, 1404]], [[1040, 820], [1140, 520], [1180, 1010], [1205, 1390]]] { four.add(arm.call(l, 0.78, "#4d3730")); }
seed(440);
{
	// The city, by its roots.
	let lit = story::windows();
	four.add(soft(new_rectangle(vec2(740.0, 1000.0), 640.0, 260.0), "rgba(10, 6, 6, 0.75)", 130.0));
	for d in [[508, 330], [618, 380], [736, 390], [858, 380], [970, 330]] { four.add(mouth::hung_tower(vec2(d[0] + 58.0, 880.0), d[1] - 70.0, 25.0, "#5c4b3a", mouth::PLUM, [])); }
	for (d, i) in [[508, 352, mouth::TEAL], [622, 392, mouth::OCHRE], [738, 414, mouth::TEAL], [854, 392, mouth::OCHRE], [968, 352, mouth::TEAL]] { four.add(mouth::hung_tower(vec2(d[0] * 1.0, 880.0), d[1] * 1.0, 46.0, "#a08a66", d[2], lit[i])); }
}
seed(450);
{
	let body = life::closed(life::pts([[330, 860], [390, 770], [520, 730], [700, 716], [900, 722], [1060, 752], [1150, 830], [1120, 910], [960, 940], [740, 948], [520, 940], [380, 920]]));
	let dark = [life::sweep(life::pts([[360, 920], [560, 940], [760, 944], [980, 936], [1130, 890]]), 110.0, 0.98), life::turning(body, 80.0, 0.9)]; let pale = [];
	for i in 0..12 { let x = 420.0 + i * 60.0; dark.push(life::sweep([vec2(x + 10.0, 742.0), vec2(x + 24.0, 820.0), vec2(x + 8.0, 900.0)], 24.0, 0.7)); pale.push(life::sweep([vec2(x - 12.0, 752.0), vec2(x + 2.0, 810.0), vec2(x - 6.0, 850.0)], 9.0, 0.45)); }
	// Its back, all spine.
	for q in new_curve(life::pts([[372, 806], [520, 744], [700, 728], [900, 736], [1060, 768], [1140, 832]])).points_along(19) { let up = vec2(0.0, -1.0).rotated(q.angle); let on = vec2(1.0, 0.0).rotated(q.angle); four.add(life::tooth(q.position - on * 19.0 - up * 8.0, q.position + on * 19.0 - up * 8.0, q.position + up * (48.0 + 20.0 * random()) + on * 15.0, "#a8916a")); }
	four.add(life::drawn(body, mouth::HIDE, dark, #{ gap: 4.6, chalk: pale, soil: 12, lie: 1.3 })); four.add(life::edged(body, 3.2));
	let roots = []; for i in 0..420 { let t = random(); let q = new_curve(life::pts([[350, 900], [520, 936], [740, 946], [960, 938], [1130, 896]])).points_along(60)[(t * 59.0).to_int()]; roots.push([q.position - vec2(0.0, 70.0 * random()), vec2(life::off(0.3), 1.0).normalized()]); }
	four.add(life::fur(roots, 38.0, life::PEN, 1.0));
}
seed(460);
for l in [[[430, 850], [336, 380], [262, 1010], [196, 1470]], [[610, 860], [520, 330], [400, 1040], [420, 1500]], [[950, 860], [1040, 330], [1150, 1040], [1108, 1500]], [[1100, 850], [1236, 390], [1290, 1010], [1310, 1460]]] { four.add(arm.call(l, 1.0, mouth::SKIN)); }
seed(470);
{
	four.add(life::limb(life::pts([[450, 850], [350, 872], [280, 850], [244, 800]]), [160.0, 122.0, 92.0, 80.0], mouth::HIDE, #{ soil: 5, veins: 3 }));
	let roots = []; for i in 0..220 { let q = new_curve(life::pts([[440, 900], [340, 910], [250, 880], [190, 820]])).points_along(40)[(random() * 39.0).to_int()]; roots.push([q.position + vec2(life::off(14.0), -50.0 * random()), vec2(life::off(0.25), 1.0).normalized()]); } for i in 0..260 { roots.push([vec2(440.0 + life::off(80.0), 838.0 + life::off(64.0)), vec2(life::off(0.3) - 0.2, 1.0).normalized()]); } four.add(life::fur(roots, 84.0, life::PEN, 1.1)); four.add(life::fur(roots.extract(180..320), 66.0, "#5c4130", 1.0));
	four.add(life::skull(vec2(222.0, 760.0), 300.0, 0.14, [[0.12, -0.34], [0.34, -0.52], [0.60, -0.48], [0.70, -0.20], [0.60, 0.06], [0.42, 0.10], [0.40, -0.06]], 0.06, "#6fcfb8"));
}
seed(480);
for (x, i) in [540, 790, 1050] { let at = vec2(x, 1694.0 - i * 24.0); four.add(mouth::crawling(at + vec2(4.0, -8.0), 215.0 + i * 20.0, 1.0)); four.add(mouth::walker(at, 92.0, -1.0, if i == 2 { "#8c1a10" } else { mouth::TEAL }, true)); }
four.add(write_block(story::OVER, vec2(90.0, 96.0), 1210.0, mouth::account(42.0)).canvas.commit_to_editor("four.over"));
four.add(write_block("the window by the root is worth one, and each one on is twice the last", vec2(90.0, 1770.0), 960.0, mouth::red_hand(43.0)).canvas.commit_to_editor("four.aside"));
four.add(mouth::moons(2, vec2(1220.0, 1814.0), 19.0).commit_to_editor("four.moons"));
four.add(mouth::jotted("they wave from the windows", vec2(720.0, 1828.0), 420.0, 28.0, -0.02));
journal_entry.add(leaf("moons_own_mouth_second_draft_4", four, 9893, "right", "I had friends here. I counted them on the way through and I've counted them again and there's the right number, only they're not in the right order any more.", 1100.0, [new_ellipse(vec2(60.0, 1240.0), 200.0, 150.0)]));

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
five.add(soft(new_circle(crown, 330.0), "rgba(96, 30, 14, 0.50)", 230.0));
{ let ray = []; for i in 0..260 { let a = -PI() * random(); ray.push([crown + vec2(a.cos(), a.sin()) * random_range(176.0, 230.0), vec2(a.cos(), a.sin())]); } five.add(life::fur(ray, 110.0, life::PEN, 1.0)); five.add(life::fur(ray.extract(0..90), 170.0, "#7c1b11", 1.1)); }
five.add(soft(new_circle(crown, 172.0), "rgba(222, 170, 90, 0.75)", 22.0)); five.add(new_circle(crown, 160.0).flood(#{ color: "#0b0707" }, #{ ragged: 3.0 }));
let hems = [[[700, 330], [470, 400], [318, 640], [262, 900], [330, 1180], [250, 1420], [-80, 1590]], [[700, 230], [430, 268], [212, 520], [110, 800], [70, 1050], [0, 1210], [-120, 1290]]];
seed(520);
five.add(soft(new_ellipse(vec2(700.0, 900.0), 560.0, 640.0), "rgba(40, 23, 14, 0.62)", 260.0));
for side in [-1.0, 1.0] {
	let h = hems.map(|e| e.map(|p| [700 + side * (700 - p[0]), p[1]]));
	let shape = life::sharp(across(h[0], h[1], 1.02) + { let q = across(h[0], h[1], -0.02); q.reverse(); q }); let folds = []; for t in [0.10, 0.25, 0.41, 0.58, 0.74, 0.90] { folds.push(across(h[0], h[1], t + life::off(0.03)).extract(1..12)); }
	five.add(life::cloth(shape, new_gradient(["#1c3836", "#1f3f3d", "#31403a", "#6a4c2e"], #{ vertical: true }), folds, #{ deep: 44.0, gap: 4.8, soil: 9, edge: 3.4, lie: side * -0.5 }));
	for q in new_curve(across(h[0], h[1], 0.06).extract(1..9)).points_along(46) { let n = vec2(0.0, 1.0).rotated(q.angle); five.add(new_tube([q.position - n * 8.0, q.position + vec2(3.0, 0.0).rotated(q.angle), q.position + n * 8.0], 2.6).flood(#{ color: "#a07a34" })); }
}
seed(530);
{
	// What's in there.
	let rim = []; for i in 0..=40 { rim.push(five_f(-1.0, 0.0, -0.5 + i / 40.0)); } for i in 0..=40 { rim.push(five_f(1.0, 0.0, 0.5 - i / 40.0)); }
	let maw = life::sharp(rim); five.add(maw.flood(#{ color: "#080404" }));
	let deep = new_canvas();
	for (k, i) in [0.84, 0.64, 0.46, 0.30] { let o = []; for j in 0..=26 { let a = j * PI() / 13.0 + 0.3 * i; o.push(FIVE_AT + vec2(a.cos() * 180.0 * k, a.sin() * 480.0 * k) + vec2(life::off(4.0), life::off(4.0))); } deep.add(mouth::gum(o, 24.0 - i * 4.0)); }
	five.add(life::within(deep, maw)); five.add(soft(new_ellipse(FIVE_AT, 170.0, 460.0), "rgba(8, 4, 4, 0.55)", 60.0));
	five.add(soft(new_ellipse(FIVE_AT, 30.0, 110.0), "rgba(214, 96, 30, 0.7)", 60.0));
	for i in 0..70 { let u = random_range(-0.42, 0.42); five.add(new_circle(FIVE_AT + vec2(life::off(five_gap(u) * 0.75), u * FIVE_K), 0.8 + 2.0 * random() ** 3).flood(#{ color: "#e2c890" })); }
	// Her tongue, and who's come up it.
	let l = life::pts([[700, 900], [690, 1080], [716, 1260], [668, 1420], [560, 1530], [440, 1546]]); let c = new_curve(l); let wide = [40.0, 92.0, 126.0, 138.0, 112.0, 40.0]; let thick = |t| life::eased(wide, t);
	five.add(soft(new_tube(c.translated(vec2(16.0, 22.0)), thick), "rgba(10, 5, 5, 0.7)", 36.0));
	let road = new_tube(c, thick, #{ caps: "round" });
	five.add(life::drawn(road, "#7a2a24", [life::sweep(life::flank(c, thick, 0.42), 62.0, 0.95), life::sweep(life::flank(c, thick, 0.0), 13.0, 0.85), life::sweep(life::flank(c, thick, -0.5), 20.0, 0.6)], #{ gap: 4.2, soil: 5, lie: life::round_it(c, 1.3), chalk: [life::sweep(life::flank(c, thick, -0.24).extract(4..15), 8.0, 0.55), life::sweep(life::flank(c, thick, 0.13).extract(5..14), 5.0, 0.35)] }));
	let bump = new_canvas(); for q in c.points_along(130) { let up = vec2(0.0, 1.0).rotated(q.angle); let e = q.position + up * life::off(58.0); bump.add(new_circle(e, 2.0 + 2.0 * random()), life::nib("#2c0c0a", 0.8)); } five.add(life::within(bump, road)); five.add(life::edged(road, 3.2));
	seed(535);
	let at = |side, x, y| five_f(side, x, y);
	five.add(life::visage(at, FIVE_K, #{ eyes: ["shut", "open"], colour: "#bfa379", gap: 4.6, soil: 7, iris: new_gradient(["#e0a03a", "#8c2a14"], #{ vertical: true }) }));
	for side in [-1.0, 1.0] {
		// What's run out of the eyes.
		for x in [0.30, 0.44, 0.60] { let long = 0.10 + 0.16 * random(); let e = [at.call(side, x, 0.022), at.call(side, x + 0.02, 0.07), at.call(side, x + life::off(0.03), 0.05 + long)]; five.add(new_tube(e, [3.0, 7.0, 4.0], #{ caps: "round" }).flood(#{ color: "rgba(14, 7, 6, 0.88)" }, #{ soft: 2.5 })); }
		for i in 0..4 { five.add(new_tube([at.call(side, 0.10 + 0.13 * i, 0.360 - 0.012 * i), at.call(side, 0.12 + 0.13 * i, 0.398 - 0.016 * i)], 5.0).flood(#{ color: "rgba(24, 62, 60, 0.85)" })); }
		// Where she's split: skin peeled back, and gum.
		let g = []; for i in 0..=24 { g.push(at.call(side, 0.0, -0.47 + 0.94 * i / 24.0)); }
		five.add(soft(new_tube(g.map(|q| q + vec2(side * 16.0, 0.0)), 40.0), "rgba(60, 14, 11, 0.55)", 30.0)); five.add(mouth::gum(g, 34.0));
		for i in 0..15 { let y = -0.42 + i * 0.06; let e = at.call(side, 0.06, y); five.add(life::line([e, e + vec2(side * random_range(14.0, 34.0), life::off(9.0))], 2.4)); }
	}
	seed(540);
	for (row, r) in story::teeth() { let side = if r == 0 { -1.0 } else { 1.0 };
		for (ch, i) in row {
			let y = 442.0 + 77.0 * i + 38.5 * r; let u = |y| (y - FIVE_AT.y) / FIVE_K; let long = (five_gap(u.call(y)) * 0.94).max(96.0);
			let a = five_f(side, 0.0, u.call(y - 35.0)); let b = five_f(side, 0.0, u.call(y + 35.0)); let root = (a + b) * 0.5;
			five.add(life::tooth(a, b, vec2(root.x - side * long, y + 8.0), "#cdb684")); five.add(soft(new_ellipse(vec2(root.x - side * 40.0, y), 26.0, 25.0), "rgba(216, 196, 150, 0.85)", 14.0));
			five.add(mouth::cut(ch, vec2(root.x - side * 40.0, y), 48.0, "#160c08"));
		}
	}
	for (d, i) in [[690, 1330, 54], [664, 1440, 74], [402, 1612, 116]] { five.add(mouth::walker(vec2(d[0], d[1]), d[2] * 1.0, 1.0, if i == 2 { "#8c1a10" } else { mouth::TEAL }, true)); }
}
seed(550);
for side in [-1.0, 1.0] { five.add(life::horn([[128, 330], [262, 296], [342, 186], [300, 66], [196, 40]].map(|q| vec2(700.0 + side * q[0], q[1] * 1.0)), 84.0, "#5a4638", 4.4)); }
{
	let brow = []; for i in 0..=14 { let t = i / 7.0 - 1.0; brow.push(vec2(700.0 + t * 326.0, 330.0 + 150.0 * t * t)); }
	let c = new_curve(brow); let thick = |t| 14.0 + 24.0 * (t * PI()).sin(); let band = new_tube(c, thick, #{ caps: "round" });
	for q in c.points_along(21) { let l = 16.0 + 16.0 * random(); five.add(new_line(q.position + vec2(0.0, 10.0), q.position + vec2(0.0, 14.0 + l)), life::nib(life::PEN, 1.2)); five.add(life::tooth(q.position + vec2(-8.0, 13.0 + l), q.position + vec2(8.0, 13.0 + l), q.position + vec2(1.0, 42.0 + l), mouth::IVORY)); }
	five.add(life::drawn(band, mouth::BRASS, [life::sweep(life::flank(c, thick, 0.40), 20.0, 0.95), life::sweep(brow.extract(10..15), 44.0, 0.8)], #{ gap: 3.0, soil: 5, lie: 1.4, chalk: [life::sweep(life::flank(c, thick, -0.25).extract(2..8), 6.0, 0.85)] })); five.add(life::edged(band, 2.8));
	for q in c.points_along(15) { five.add(new_circle(q.position, 6.0).flood(#{ color: "#1d0e0a" })); five.add(new_circle(q.position - vec2(1.6, 1.6), 1.7).flood(#{ color: "#d9c088" })); }
}
seed(555);
five.add(new_line(vec2(120.0, 790.0), vec2(1280.0, 790.0)), life::lead(1.4));
five.add(write_block(story::LOOKED, vec2(170.0, 1650.0), 1080.0, mouth::account(42.0)).canvas.commit_to_editor("five.looked"));
five.add(write_block("shut her, and read down", vec2(860.0, 1500.0), 320.0, mouth::red_hand(43.0)).canvas.commit_to_editor("five.aside"));
five.add(mouth::moons(1, vec2(1296.0, 1830.0), 20.0).commit_to_editor("five.moons"));
journal_entry.add(leaf("moons_own_mouth_second_draft_5", five, 9924, "left", "Don't. Don't. I've written it on my hands and on the inside of the tent and it's here now as well. Don't.", 130.0, [new_ellipse(vec2(1330.0, 1700.0), 210.0, 170.0)]));

// ======== six: the moon ========

let six = new_canvas();
const SIX_AT = vec2(700.0, 700.0);
fn six_p(a, r) { global::SIX_AT + vec2(a.cos(), a.sin()) * r }
fn six_ring(r, from, long, wag) { let o = []; let n = (long * 9.0).to_int().max(6); for j in 0..=n { o.push(six_p(from + long * j / n, r * (1.0 + life::off(wag)))); } o }
seed(610);
six.add(soft(new_circle(SIX_AT, 690.0), "rgba(40, 23, 14, 0.66)", 200.0));
{ let ray = []; for i in 0..900 { let a = random() * 6.283; ray.push([six_p(a, random_range(584.0, 640.0)), vec2(a.cos(), a.sin())]); } six.add(life::fur(ray, 60.0, life::PEN, 0.62)); }
{
	// Its shell, and then what it was shut on.
	let crust = life::closed(six_ring(586.0, 0.0, 6.2, 0.004)); let dark = [life::turning(crust, 90.0, 0.95)]; let pale = [];
	let pits = []; for i in 0..54 { pits.push([six_p(random() * 6.283, random_range(528.0, 584.0)), 5.0 + 24.0 * random() ** 2]); }
	for p in pits { let c = p[0]; let r = p[1]; dark.push(life::sweep([c + vec2(-0.75, 0.25) * r, c + vec2(-0.45, -0.55) * r, c + vec2(0.35, -0.72) * r], r * 0.75, 0.8)); pale.push(life::sweep([c + vec2(0.85, -0.30) * r, c + vec2(0.62, 0.62) * r, c + vec2(-0.30, 0.90) * r], r * 0.24, 0.7)); }
	six.add(life::drawn(crust, "#b3a07c", dark, #{ gap: 4.8, chalk: pale, soil: 14, lie: 0.7 }));
	for p in pits { if p[1] > 8.0 { six.add(new_arc(p[0], p[1], 2.6, 5.4), life::nib(life::PEN, 1.4)); six.add(new_arc(p[0], p[1] * 1.12, 5.9, 8.2), life::nib(life::PEN, 0.8)); } }
	six.add(life::edged(crust, 3.6));
	// Broken in, like an egg.
	let lip = []; for j in 0..46 { let a = j * 0.1366; lip.push(six_p(a + life::off(0.03), 516.0 + (if j % 2 == 0 { 15.0 } else { -4.0 }) + life::off(9.0))); }
	let gullet = life::sharp(lip); six.add(new_tube(gullet, 13.0).flood(#{ color: "#7d6a4c" }, #{ ragged: 1.5 })); six.add(gullet.flood(#{ color: "#070404" })); six.add(gullet, life::nib(life::PEN, 2.6));
	for j in 0..40 { let a = random() * 6.283; let r = 520.0; let o = [six_p(a, r)]; for i in 0..4 { r += random_range(8.0, 18.0); a += life::off(0.03); o.push(six_p(a, r)); } six.add(new_polyline(o), life::nib(life::PEN, 1.6)); }
}
seed(620);
{
	let radii = [486.0, 398.0, 316.0, 238.0, 164.0];
	for i in 0..5 { let r = radii[i]; let next = if i < 4 { radii[i + 1] } else { 96.0 }; six.add(new_circle(SIX_AT, r + 10.0).flood(#{ color: ["#2a0f0d", "#270d0b", "#240c0a", "#200a09", "#1c0908"][i] }, #{ soft: 14.0 })); let crease = new_path(); for j in 0..150 { let a = random() * 6.283; let d = random_range(0.1, 0.9); crease.append(new_curve([six_p(a, r - (r - next) * d * 0.3), six_p(a + life::off(0.02), r - (r - next) * d)])); } six.add(crease, life::nib("#070303", 1.3)); six.add(soft(new_circle(SIX_AT, next + 22.0), "rgba(6, 3, 3, 0.8)", 26.0)); }
	for i in 0..5 {
		let word = story::WORDS[i]; let r = radii[i]; let n = word.len(); let deep = [118.0, 108.0, 100.0, 84.0, 68.0][i]; let wide = [88.0, 82.0, 78.0, 60.0, 50.0][i] / r;
		let small = (r * 0.30).to_int();
		for j in 0..small { let a = -PI() / 2.0 + (j + life::off(0.3)) * 2.0 * PI() / small; let w = 9.0 / r; six.add(new_tube([six_p(a, r + 2.0), six_p(a + life::off(0.02), r - 14.0), six_p(a + life::off(0.02), r - 26.0 - 12.0 * random())], [9.0, 6.0, 0.6]).flood(#{ color: ["#6f5d40", "#574630", "#80694a"][j % 3] })); }
		for j in 0..n {
			let a = -PI() / 2.0 + (j + 0.5) * 2.0 * PI() / n; let gold = j + 1 == story::GILT[i];
			six.add(life::tooth(six_p(a - wide / 2.0, r + 8.0), six_p(a + wide / 2.0, r + 8.0), six_p(a + 0.05, r - deep), if gold { "#cf931b" } else { "#e2cf9e" }));
			if gold { six.add(new_tube([six_p(a - wide * 0.16, r - 12.0), six_p(a - wide * 0.05, r - deep * 0.62)], [11.0, 2.0], #{ caps: "round" }).flood(#{ color: "#f4d272" }, #{ soft: 3.0 })); six.add(soft(new_circle(six_p(a, r - deep * 0.4), deep * 0.5), "rgba(222, 160, 40, 0.28)", deep * 0.6)); }
		}
		for j in 0..4 { six.add(mouth::gum(six_ring(r + 8.0, j * PI() / 2.0 - 0.03, PI() / 2.0 + 0.06, 0.006), [34.0, 31.0, 28.0, 25.0, 22.0][i])); }
	}
	// The bottom of it.
	six.add(soft(new_circle(SIX_AT, 120.0), "rgba(196, 82, 26, 0.75)", 90.0)); six.add(soft(new_circle(SIX_AT, 56.0), "#f0cf7c", 34.0));
	six.add(mouth::walker(SIX_AT + vec2(-14.0, 44.0), 92.0, 1.0, "#8c1a10", false));
	// The crack it started with.
	let crack = life::pts([[706, 92], [690, 150], [716, 196], [694, 236], [712, 292], [692, 340], [710, 390], [694, 440], [706, 500], [700, 580]]);
	six.add(new_tube(new_polyline(crack), |t| 30.0 * (1.0 - t) + 6.0).flood(#{ color: "rgba(232, 160, 60, 0.4)" }, #{ soft: 22.0 })); six.add(new_tube(new_polyline(crack), |t| 17.0 * (1.0 - t) + 5.0).flood(#{ color: "#1a0a07" }, #{ ragged: 2.5 })); six.add(new_tube(new_polyline(crack), |t| 7.5 * (1.0 - t) + 1.8).flood(#{ color: "#dcae5c" }, #{ ragged: 1.6 }));
	for (q, i) in crack { if i < 7 { let s = if i % 2 == 0 { 1.0 } else { -1.0 }; six.add(new_tube([q, q + vec2(s * 14.0, 6.0), q + vec2(s * 32.0, -8.0)], [5.0, 3.0, 0.6]).flood(#{ color: "#1a0a07" })); } }
}
seed(630);
// And whatever's opening it, from the inside.
for (d, i) in [[0.02, 1], [0.16, 1], [0.30, 1], [0.44, 1], [1.00, 1], [1.14, 1], [1.27, 1], [2.14, -1], [2.00, -1], [1.87, -1], [2.70, -1], [2.84, -1], [2.98, -1], [3.12, -1], [3.66, -1], [3.81, -1], [3.96, -1], [5.47, 1], [5.62, 1], [5.77, 1]] {
	let a = d[0]; let s = d[1] * 0.02 + life::off(0.012); let r = 634.0 + life::off(14.0); let p = [six_p(a - s, 472.0), six_p(a + s * 1.4, 552.0), six_p(a + s, r)];
	six.add(soft(new_tube(p.map(|q| q + vec2(12.0, 14.0)), 46.0), "rgba(8, 4, 4, 0.75)", 26.0));
	six.add(life::finger(p, 50.0, [mouth::HIDE, mouth::SKIN, mouth::DEAD][i % 3], 36.0, #{ soil: 3 }));
}
seed(635);
for i in 0..5 { let c = vec2(826.0 + i * 116.0, 1800.0); for r in [46.0, 43.0, 47.5] { let o = []; for j in 0..=20 { let a = j * 0.33 + r; o.push(c + vec2(a.cos(), a.sin()) * r * (1.0 + life::off(0.012))); } six.add(new_curve(o), life::nib(life::PEN, 2.6)); } six.add(new_line(c + vec2(-24.0, 26.0), c + vec2(24.0, 26.0)), life::nib("#4a2c1a", 1.2)); }
seed(640);
six.add(write_block(story::SHUT, vec2(90.0, 1476.0), 610.0, mouth::account(43.0)).canvas.commit_to_editor("six.shut"));
six.add(write_block("one moon is outermost. go in from the crack, round with the sun, as far as the gold", vec2(790.0, 1476.0), 530.0, mouth::red_hand(42.0)).canvas.commit_to_editor("six.aside"));
six.add(write_line("and now she is", vec2(800.0, 1716.0), mouth::red_hand(42.0)).commit_to_editor("six.is"));
journal_entry.add(leaf("moons_own_mouth_second_draft_6", six, 9955, "right", "If you find this don't bring it back. If you've brought it back then put it down. If you've put it down I'm sorry, it knows where that is now.", 130.0, [new_ellipse(vec2(90.0, 1500.0), 180.0, 280.0)]));
