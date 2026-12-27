import "lib/venom_kit" as kit;
import "lib/venom_book" as book;
import "lib/venom_bones" as bones;
import "lib/venom_spiders" as spiders;
import "lib/venom_serpents" as serpents;

// ---- inside the cover ----

fn frontispiece() {
	seed(101);
	let s = book::leaf("inside_cover", 11, #{ stains: 6 });
	let c = new_canvas();
	// got as far as the ink did: her left side, and down to the third coil
	let done = |p| 1.08 - 1.1 * kit::ramp(p.y + 0.30 * (p.x - 600.0), 850.0, 1130.0);
	let wing = |p| 1.10 - 1.1 * kit::ramp(p.x - 0.25 * (p.y - 400.0), 690.0, 900.0);
	// the staff
	bones::backbone(c, vec2(600, 600), vec2(600, 1332), 17, 34.0, #{ finish: done });
	// two serpents wound about it: where they cross, one goes over and one
	// under, by turns
	let cross = [720.0, 890.0, 1050.0, 1195.0, 1305.0];
	let ways = [];
	for m in [1, -1] {
		let pts = [vec2(600 + m * 158, 500), vec2(600 + m * 196, 556), vec2(600 + m * 226, 622), vec2(600 + m * 186, 684), vec2(600 + m * 90, 700), vec2(600, 720)];
		let reach = [172, 148, 118, 84];
		let side = -m;
		for i in 0..4 {
			let y0 = cross[i];
			let y1 = cross[i + 1];
			pts.push(vec2(600 + side * reach[i] * 0.80, y0 + (y1 - y0) * 0.24));
			pts.push(vec2(600 + side * reach[i], y0 + (y1 - y0) * 0.54));
			pts.push(vec2(600 + side * reach[i] * 0.70, y0 + (y1 - y0) * 0.84));
			pts.push(vec2(600, y1));
			side = -side;
		}
		pts += [vec2(600 + side * 44, 1334), vec2(600 + side * 82, 1352), vec2(600 + side * 118, 1346), vec2(600 + side * 128, 1318), vec2(600 + side * 108, 1304)];
		ways.push(new_curve(pts));
	}
	let H = 118.0;
	let bodies = ways.map(|w| kit::body(w, serpents::girth(w.length(), H, 43.0, 31.0), 3.0));
	for k in [0, 1] {
		let mine = bodies[k];
		let other = bodies[1 - k];
		let over = new_path();
		for (y, i) in cross {
			if (i + k) % 2 == 0 { continue; }
			// this one's under here: the staff and the other lie over it
			over.append(new_rectangle(vec2(600, y), 60, 120).intersect(new_rectangle(vec2(600, y), 58, 118)));
			let u0 = 0.0;
			let best = 0.0;
			let near = 9999.0;
			for j in 0..200 {
				let q = kit::at(other, other.len * j / 200.0);
				let d = q.p.distance(vec2(600, y));
				if d < near { near = d; best = j / 200.0; }
			}
			over.append(serpents::slice(other, best - 0.045, best + 0.045, 1.0));
		}
		let mark = if k == 0 { serpents::diamonds(74.0) } else { serpents::bands(62.0) };
		let b = serpents::serpent(c, ways[k], serpents::girth(ways[k].length(), H, 43.0, 31.0), #{ mark: mark, head: H, over: over, z: |u| 0.0, roll: |u| 0.0, finish: done, tint: if k == 0 { kit::wash_ochre() } else { kit::wash_umber() } });
		serpents::crown(c, b, H, #{ horns: if k == 0 { 0.62 } else { 0.0 }, set: [3, 1], iris: if k == 0 { "#b88a2e" } else { "#8e2416" } });
	}
	// and for its wings, a spider
	let wings = [
		#{ at: [46, -128], a: [-60, -62, -66, -42, -8, 26, 48], k: 1.06 },
		#{ at: [62, -98], a: [-34, -34, -44, -18, 14, 42, 62], k: 1.10 },
		#{ at: [64, -62], a: [-14, -16, -26, 0, 30, 54, 72], k: 1.0 },
		#{ at: [50, -30], a: [6, 8, 0, 26, 52, 72, 86], k: 0.98 },
	];
	spiders::gravewife(c, vec2(600, 430), 0.94, #{ stance: wings, finish: wing, order: [0, 1, 2, 3], lean: [[2, -3, 2, 0], [-2, 2, -3, 2]] });
	book::scrawl(c, "if found, please feed them", vec2(262, 1412), 760, 48.0, -0.02, #{ heavy: 0.85 });
	book::under(c, vec2(270, 1452), vec2(800, 1440), 1, kit::ink());
	book::scrawl(c, "my mark, if they ever give me a door to hang it on", vec2(76, 1000), 270, 25.0, -0.03);
	book::scrawl(c, "(they will not)", vec2(100, 1126), 260, 21.0, 0.02);
	book::scrawl(c, "she would not hold still for the right side", vec2(904, 930), 220, 23.0, 0.05, #{ pencil: true });
	book::scrawl(c, "I have tinted the venom green, wherever I found it.", vec2(296, 1504), 840, 28.0, -0.01, #{ color: kit::venom() });
	book::swatch(c, vec2(226, 1506), "rgba(64, 138, 98, 0.75)", 26.0);
	book::swatch(c, vec2(160, 1520), "rgba(64, 138, 98, 0.40)", 18.0);
	book::blot(c, vec2(300, 1270), 11.0, kit::ink());
	book::mug(c, vec2(1000, 1240), 84.0);
	book::bind(s, c)
}

// ---- the gravewife, by lantern ----

// A spider got down in a dozen strokes: its body and eight bent legs, from
// the side. legs: each pair's [knee x, knee y, foot x, foot y].
fn dash_spider(c, at, k, legs, tilt) {
	let ink = kit::ink();
	let d = new_canvas();
	for (g, i) in legs {
		let root = vec2(4.0 - i * 7.0, 0.0);
		d.add(new_polyline([root * k, vec2(g[0], g[1]) * k, vec2(g[2], g[3]) * k]), kit::quick(ink, if i % 2 == 0 { 1.1 } else { 0.7 }));
	}
	d.add(kit::black(new_ellipse(vec2(-36, -8) * k, 23 * k, 15 * k, #{ angle: tilt }), ink));
	d.add(kit::black(new_ellipse(vec2(0, -2) * k, 12 * k, 8 * k), ink));
	d.add(new_curve([vec2(10, 0) * k, vec2(19, 4) * k, vec2(16, 11) * k]), kit::quick(ink, 1.1));
	c.add(d.translate_by(at));
}

fn gravewife() {
	seed(202);
	let s = book::leaf("gravewife", 22, #{ gutter: "right", fold: new_line(vec2(-20, 812), vec2(1220, 796)) });
	let c = new_canvas();
	let ink = kit::ink();
	let at = vec2(640, 800);
	// finished where the lantern was, and only felt for where it wasn't
	let _at = at;
	let light = |p| {
		let d = (p - (_at + vec2(-90, 40)));
		let r = (d.x * d.x * (if d.x > 0.0 { 1.5 } else { 0.62 }) + d.y * d.y * (if d.y > 0.0 { 1.15 } else { 0.85 })).sqrt();
		1.06 - kit::ramp(r, 235.0, 500.0) * 1.1
	};
	let d = new_canvas();
	kit::gesture(d, kit::body([at + vec2(0, -270), at + vec2(0, 0), at + vec2(0, 340)], |u| 128.0 * (0.4 + 0.75 * (PI() * u).sin()), 6.0), #{ rings: 120.0, over: 70.0 });
	spiders::gravewife(d, at, 1.16, #{ finish: light });
	c.add(d.rotate_around(at, 0.13));
	book::day(c, "October 9, before light. Rain.", vec2(76, 84));
	book::scrawl(c, "gravewife", vec2(78, 164), 520, 60.0, -0.02, #{ heavy: 0.8 });
	book::under(c, vec2(82, 212), vec2(388, 202), 2, ink);
	book::scrawl(c, "(sexton's word for her)", vec2(120, 252), 400, 22.0, -0.03);
	book::scrawl(c, "in an open grave again. he says every grave gets one. digs them all a hand too deep, for her", vec2(66, 1120), 205, 23.0, 0.02);
	book::scrawl(c, "lay over both my hands like a glove. warm", vec2(800, 92), 330, 27.0, 0.05);
	book::scrawl(c, "she moved.", vec2(985, 1012), 200, 22.0, -0.12, #{ pencil: true });
	book::scrawl(c, "lost the light here", vec2(858, 1330), 240, 22.0, 0.08, #{ pencil: true });
	let y = book::scrawl(c, "not her own face. it is whoever she was last buried with, and changes when she sheds.", vec2(490, 1330), 360, 26.0, -0.015, #{ color: kit::blood() });
	book::struck(c, "I think I", vec2(496, y + 8), 26.0, 0.0, #{ color: kit::blood() });
	book::scrawl(c, "I knew this one.", vec2(606, y + 8), 300, 26.0, 0.0, #{ color: kit::blood() });
	book::scrawl(c, "folds her fangs in, politely", vec2(286, 320), 150, 23.0, -0.04);
	book::arrow(c, [vec2(400, 372), vec2(540, 420), vec2(642, 522)], #{});
	book::scrawl(c, "two claws & a comb to each", vec2(66, 984), 180, 21.0, 0.03);
	book::arrow(c, [vec2(100, 966), vec2(76, 948), vec2(62, 922)], #{});
	// how she stands
	for (g, i) in [
		[[[26, -20, 44, 16], [14, -26, 24, 18], [-20, -28, -34, 18], [-44, -26, -70, 16]], 0.1, "asleep"],
		[[[30, -46, 58, -66], [22, -40, 40, -70], [-16, -24, -26, 24], [-46, -24, -72, 24]], 0.45, "I coughed"],
		[[[36, -30, 70, 8], [24, -34, 46, 14], [-26, -34, -48, 14], [-52, -30, -88, 8]], 0.0, "I sang"],
	] {
		let p = vec2(130 + i * 132, 1444);
		dash_spider(c, p, 0.84, g[0], g[1]);
		c.add(write_at(g[2], p + vec2(-10, 46), book::hand(18.0)));
	}
	// eyes, numbered
	let e = vec2(796, 226);
	for (q, i) in [[-9, 0, 11], [16, 1, 11], [-36, 6, 7], [42, 7, 8], [-10, 27, 6], [15, 27, 6], [-32, 28, 8], [38, 29, 8]] {
		c.add(new_circle(e + vec2(q[0], q[1]) * 1.9, q[2] * 1.75), kit::quick(ink, 0.9));
		c.add(write_at(`${i + 1}`, e + vec2(q[0], q[1]) * 1.9, book::hand(16.0)));
	}
	book::scrawl(c, "no. 6 does not blink. do any of them?", vec2(728, 318), 215, 21.0, 0.03);
	book::measure(c, vec2(778, 905), vec2(742, 1178), "3 in. & a bit", #{ off: -16.0 });
	book::mug(c, vec2(1030, 1470), 92.0);
	book::blot(c, vec2(420, 1230), 7.0, ink);
	book::bind(s, c)
}

// ---- the gravewife, opened ----

// A round thing: an egg, a lobe, a bead.
fn ball(c, at, rx, ry, a, o) {
	if "finish" in o && o.finish != () && random() > o.finish.call(at) {
		if random() < 0.7 { c.add(new_ellipse(at, rx * 0.96, ry * 0.96, #{ angle: a }), kit::lead_once(1.0)); }
		return;
	}
	let t = kit::dir(a);
	let b = kit::body(new_line(at - t * rx, at + t * rx), |u| ry * max(0.0, 1.0 - (2.0 * u - 1.0) * (2.0 * u - 1.0)) ** 0.5 + 0.1, max(0.8, rx / 9.0));
	kit::lay(c, b, #{ gap: 2.0, pen: 0.42, rim: 0.65, cross: 0.75 } + o)
}
// A pin, driven in at `at` with its head thrown off along a.
fn pin(c, at, a, l) {
	let head = at + kit::dir(a) * l;
	c.add(new_line(at + vec2(3, 5), head + vec2(9, 13)), kit::hair("rgba(60, 40, 24, 0.55)", 1.6));
	c.add(new_line(at, head), kit::even(kit::ink(), 0.95));
	ball(c, head, 5.4, 5.4, 0.0, #{ tint: "rgba(142, 34, 20, 0.75)", gap: 1.6 });
	c.add(new_circle(at, 1.7).flood(#{ color: kit::ink() }));
}

fn opened() {
	seed(303);
	let s = book::leaf("gravewife_opened", 33, #{ stains: 5, wet: new_ellipse(vec2(1060, 1420), 190, 130) });
	let c = new_canvas();
	let ink = kit::ink();
	let at = vec2(600, 636);
	let k = 1.68;
	// one side of her done before the oil ran out
	let done = |p| 1.08 - 1.15 * kit::ramp(p.x + 0.35 * (p.y - 700.0), 610.0, 850.0);
	spiders::gravewife(c, at, k, #{ abdomen: false, cut: true, gap: 3.4, finish: done });
	let _at = at;
	let _k = k;
	let P = |x, y| _at + vec2(x, y) * _k;

	// ---- the belly: its hide cut from waist to spinners and pinned back
	let ry = 146.0;
	let mid = vec2(0, 150);
	let hull = kit::body([P.call(0, 4), P.call(0, 150), P.call(0, 296)], |u| { let e = 2.0 * (u ** 0.88) - 1.0; 112.0 * _k * max(0.0, 1.0 - e * e) ** 0.5 + 0.5 }, 2.5);
	// spinners below, whole
	for side in [-1, 1] {
		for g in [[9, 286, 17, 330, 9.0], [24, 276, 40, 312, 6.5]] {
			let sp = kit::body([P.call(g[0] * side, g[1]), P.call((g[0] + g[2]) * 0.52 * side, (g[1] + g[3]) / 2), P.call(g[2] * side, g[3])], |u| g[4] * _k * (1.0 - 0.45 * u), 2.0);
			kit::lay(c, sp, #{ gap: 2.6, extra: |s, v, p| 0.12, tint: kit::wash_umber() });
			c.add(kit::fur(sp, 260, #{ length: 17.0, extra: |s, v, p| 0.2 }), kit::fine(ink, 0.42));
		}
	}
	// the flaps
	for side in [1, -1] {
		let inked = side == -1;
		let hinge = [];
		let free = [];
		for i in 0..=8 {
			let u = 0.09 + 0.82 * i / 8.0;
			let q = kit::at(hull, hull.len * u);
			let edge = q.p - q.n * (q.w * (if side == 1 { 1.0 } else { -1.0 }));
			if side == 1 { edge = q.p + vec2(q.w, 0); } else { edge = q.p - vec2(q.w, 0); }
			hinge.push(edge);
			let pull = if i % 2 == 0 { 1.0 } else { 0.86 };
			let reach = 0.60 * (PI() * (0.10 + 0.80 * u)).sin() * pull;
			free.push(edge + vec2(side * reach * 112.0 * _k, (u - 0.5) * 70.0 * _k));
		}
		let back = hinge;
		back.reverse();
		let flap = new_curve(free).append(new_path());
		let ring = free + back;
		let shape = kit::blob(ring);
		if !inked {
			c.add(new_curve(free), kit::lead(1.5)).add(new_curve(hinge), kit::lead_once(1.2));
			for z in 0..9 { c.add(new_curve([hinge[z], (hinge[z] + free[z]) * 0.5 + vec2(kit::jit(8.0), kit::jit(8.0)), free[z] - vec2(18, 0)]), kit::lead_once(0.9)); }
			for z in [2, 6] { pin(c, free[z] - vec2(9.0, 0), -0.9 + z * 0.1, 40.0); }
			continue;
		}
		let d = new_canvas();
		// fur past its cut edge, seen from behind
		let rim = new_curve(free);
		let tufts = new_path();
		for q in rim.points_along(900) {
			let out = kit::dir(q.angle + (if side == 1 { -PI() / 2.0 } else { PI() / 2.0 }));
			let way = (out + vec2(kit::jit(0.5), 0.45 + kit::jit(0.4))).normalized();
			tufts.append(new_path().move_to(q.position + way * random_range(12.0, 32.0)).quad_to(q.position + way * 9.0 + vec2(kit::jit(3.0), 0), q.position - out * 2.0));
		}
		c.add(tufts, kit::fine(ink, 0.5));
		d.add(kit::wash(shape, "rgba(196, 128, 92, 0.42)", #{})).add(kit::wash(shape, kit::wash_bone(), #{}));
		// the inside of the hide: its veins, and the lie of the muscle
		let vein = new_path();
		for i in 0..15 {
			let u = (i + 0.5) / 15.0;
			let a = kit::mix(0.0, 8.0, u);
			let j = min(7, a.floor().to_int());
			let h = hinge[j] + (hinge[j + 1] - hinge[j]) * (a - j);
			let f = free[j] + (free[j + 1] - free[j]) * (a - j);
			let pts = [];
			for z in 0..=6 { pts.push(h + (f - h) * (z / 6.0 * 0.93) + vec2(kit::jit(3.0), kit::jit(5.0))); }
			vein.append(new_curve(pts));
			for z in 1..5 {
				let p = pts[z];
				let w = (f - h).normalized().rotated((if random() < 0.5 { 1 } else { -1 }) * random_range(0.4, 0.9));
				vein.append(new_curve([p, p + w * random_range(6.0, 12.0), p + w * random_range(14.0, 24.0) + vec2(kit::jit(5.0), kit::jit(5.0))]));
			}
		}
		d.add(shape.hatch(|p| 3.0 + 5.0 * kit::ramp((p.x - _at.x).abs() / _k, 118.0, 150.0), #{ angle: |p| 0.2 * side + (p.y - _at.y - 280.0) * 0.0024 * side, roughness: 6.0 }), kit::hair(ink, 0.42));
		d.add(vein.erase_outside(shape), kit::line(kit::blood(), 0.42));
		d.add(shape, kit::sketch(ink, 0.8));
		d.add(new_curve(free), kit::sketch(ink, 1.5));
		c.add(d, #{ covers: shape });
		for i in [0, 2, 4, 6, 8] { pin(c, free[i] - vec2(side * 9.0, 0), -PI() / 2.0 + side * (1.0 - 0.16 * i) + 0.0, 40.0); }
	}
	let hole = kit::outline(hull);
	let dusk = new_canvas().add(kit::wash(hole, "rgba(120, 66, 44, 0.30)", #{}));
	// blacked in as far as I got
	let edge = [P.call(-140, -10), P.call(40, -10)];
	for i in 0..14 { edge.push(P.call(44 - i * 9 + kit::jit(7.0), 8 + i * 22)); }
	edge.push(P.call(-150, 300));
	let deep = new_polyline(edge, #{ closed: true });
	dusk.add(kit::black(hole.copy().intersect(deep), "#1b100b"));
	c.add(dusk, #{ covers: hole });
	guts(c, P, k, done);
	c.add(hole, kit::sketch(ink, 1.5));

	// ---- the head: a window in the shield
	let win = kit::blob([P.call(-20, -170), P.call(20, -170), P.call(34, -138), P.call(40, -104), P.call(52, -70), P.call(38, -34), P.call(0, -20), P.call(-38, -34), P.call(-52, -70), P.call(-40, -104), P.call(-34, -138)]);
	c.add(new_canvas().add(kit::black(win, "#1b100b")), #{ covers: win });
	head_guts(c, P, k);
	c.add(win, kit::sketch(ink, 1.5));

	// ---- what they are
	let v = kit::venom();
	book::day(c, "October 11. she died on her own, I only waited", vec2(76, 74));
	book::point(c, "venom, two sacs", vec2(900, 176), P.call(26, -132), 1, #{ color: v, size: 27.0, pale: true, bend: 0.06 });
	book::point(c, "and down to the fangs", vec2(410, 196), P.call(-19, -204), -1, #{ color: v, size: 27.0, pale: true, bend: 0.12 });
	book::point(c, "brain?", vec2(214, 316), P.call(-10, -92), -1, #{ pale: true, bend: 0.1, size: 26.0 });
	book::point(c, "stomach", vec2(950, 466), P.call(12, -54), 1, #{ pale: true, bend: -0.06, size: 26.0 });
	book::scrawl(c, "sucks, like a bellows", vec2(962, 500), 200, 21.0, 0.03);
	book::point(c, "her heart", vec2(912, 610), P.call(6, 30), 1, #{ pale: true, size: 28.0, color: kit::blood(), bend: -0.08 });
	book::point(c, "lungs like a book. I turned a page", vec2(262, 1196), P.call(-60, 66), 1, #{ pale: true, bend: 0.28 });
	book::point(c, "silk", vec2(700, 1258), P.call(14, 268), 1, #{ pale: true, bend: -0.2 });
	book::scrawl(c, "liver, all through. same this side", vec2(870, 900), 200, 23.0, 0.04, #{ pencil: true });
	book::scrawl(c, "her heart is a long red thread. it went on under my lamp an hour after I had drawn it", vec2(80, 1290), 340, 26.0, 0.015);
	book::scrawl(c, "every egg has a face on it already. I do not know any of them yet.", vec2(470, 1370), 360, 28.0, -0.02, #{ color: kit::blood() });
	book::tally(c, 43, vec2(90, 1462), #{});
	book::scrawl(c, "eggs, then she needed the table", vec2(90, 1502), 420, 21.0, 0.0);
	book::scrawl(c, "whole, 3 oz. without the eggs, 1", vec2(886, 1400), 230, 23.0, 0.05);
	book::bind(s, c)
}

// What's in the belly. P puts a place on her on the page, k her size.
fn guts(c, P, k, done) {
	let ink = kit::ink();
	let inside = |x, y| { let a = x / 104.0; let d = (y - 152.0) / 138.0; a * a + d * d };
	// the liver: lobes on lobes, down both sides
	let lobes = [];
	for i in 0..5000 {
		let x = random_range(-104.0, 104.0);
		let y = random_range(18.0, 262.0);
		if inside.call(x, y) > 0.95 || x.abs() < 12.0 { continue; }
		let r = random_range(5.0, 12.5);
		let ok = true;
		for q in lobes { if (q[0] - x) * (q[0] - x) + (q[1] - y) * (q[1] - y) < (q[2] + r) * (q[2] + r) * 0.36 { ok = false; break; } }
		if ok { lobes.push([x, y, r]); }
	}
	for q in lobes {
		let deep = 0.35 * kit::ramp(inside.call(q[0], q[1]), 0.45, 0.95);
		ball(c, P.call(q[0], q[1]), q[2] * k, q[2] * k * random_range(0.72, 0.95), random_range(0.0, 3.0), #{ tint: ["rgba(150, 96, 40, 0.55)"], extra: |s, v, p| deep, gap: 2.2, finish: done });
	}
	// the lungs: leaves of a book, breathing
	for m in [1, -1] {
		for i in 0..13 {
			let y = 30.0 + i * 3.3;
			let leaf = kit::body([P.call(m * 22, y + 7), P.call(m * 52, y - 3 + i * 0.7), P.call(m * (86 - (i - 6).abs() * 1.4), y + 13)], |u| k * 4.4 * (PI() * (0.10 + 0.86 * u)).sin(), 2.5);
			kit::lay(c, leaf, #{ gap: 2.2, pen: 0.4, rim: 0.7, tint: ["rgba(226, 208, 176, 0.9)", "rgba(142, 60, 48, 0.42)"], finish: done });
		}
	}
	// eggs, each with its face
	let eggs = [];
	for i in 0..2600 {
		let m = if random() < 0.5 { 1 } else { -1 };
		let x = random_range(12.0, 86.0);
		let y = random_range(112.0, 226.0);
		let a = (x - 49.0) / 37.0;
		let d = (y - 168.0) / 56.0;
		if a * a + d * d > 1.0 || inside.call(x, y) > 0.86 { continue; }
		let ok = true;
		for q in eggs { let z = q[0] - x * m; let w = q[1] - y; if z * z + w * w < 150.0 { ok = false; break; } }
		if ok { eggs.push([x * m, y]); }
	}
	eggs.sort(|a, b| if a[1] < b[1] { -1 } else { 1 });
	for q in eggs {
		let p = P.call(q[0], q[1]);
		let r = 7.7 * k;
		if random() > done.call(p) { c.add(new_circle(p, r), kit::lead_once(1.1)); continue; }
		ball(c, p, r, r * 0.94, 1.57 + kit::jit(0.3), #{ tint: ["#ecdcb4"], gap: 2.0, gain: 0.85 });
		let turn = kit::jit(0.5);
		let f = |x, y| p + (vec2(x, y) * r).rotated(turn);
		let g = new_path();
		for z in [1, -1] { g.append(new_ellipse(f.call(0.30 * z, -0.02), r * 0.19, r * 0.22, #{ angle: turn })); }
		g.append(new_polyline([f.call(0.0, 0.20), f.call(0.08, 0.40), f.call(-0.08, 0.40)], #{ closed: true }));
		c.add(g.flood(#{ color: "rgba(60, 34, 20, 0.88)" }));
		c.add(new_line(f.call(-0.24, 0.58), f.call(0.24, 0.58)), kit::even(ink, 0.5));
		for z in [-0.14, 0.0, 0.14] { c.add(new_line(f.call(z, 0.50), f.call(z, 0.68)), kit::even(ink, 0.35)); }
	}
	// silk: flasks with long coiled necks, all going to the spinners
	for g in [[-58, 226, 9.0, 13.0], [56, 230, 9.5, 14.0], [-34, 246, 7.0, 11.0], [36, 250, 7.5, 11.0], [-10, 240, 6.0, 10.0], [14, 236, 6.0, 10.0]] {
		let neck = [];
		for i in 0..=22 {
			let u = i / 22.0;
			let w = 3.6 * (1.0 - u);
			neck.push(P.call(kit::mix(g[0], g[0] * 0.16, u) + w * (u * 17.0).sin(), kit::mix(g[1] + 8.0, 292.0, u) + w * 0.6 * (u * 17.0).cos()));
		}
		let tube = kit::body(neck, |u| k * (2.5 - 0.8 * u), 1.8);
		kit::lay(c, tube, #{ gap: 2.0, pen: 0.4, rim: 0.7, tint: ["#e8dcc0"], covers: true, finish: |p| if g[0] > 20 { 0.0 } else { 1.0 } });
		ball(c, P.call(g[0], g[1]), g[3] * k, g[2] * k, 1.2 + g[0] * 0.006, #{ tint: ["#e6d8b8", "rgba(120, 140, 150, 0.25)"], gap: 2.2, finish: done });
	}
	// the heart, and its vessels
	let red = "rgba(158, 40, 26, 0.82)";
	for y in [46, 82, 118] {
		for m in [1, -1] {
			let v = kit::body([P.call(m * 5, y), P.call(m * 26, y + 5 + kit::jit(4.0)), P.call(m * 46, y + 20), P.call(m * 74, y + 24 + kit::jit(6.0))], |u| k * (2.6 - 2.1 * u), 2.0);
			kit::lay(c, v, #{ gap: 2.0, tint: [red], rim: 0.7 });
			let twig = new_path();
			for j in 1..6 {
				let q = kit::at(v, v.len * (0.3 + j * 0.12));
				let w = q.t.rotated((if j % 2 == 0 { 0.7 } else { -0.7 }));
				twig.append(new_curve([q.p, q.p + w * 12.0, q.p + w * 22.0 + vec2(kit::jit(6.0), kit::jit(6.0))]));
			}
			c.add(twig, kit::line(kit::blood(), 0.9));
		}
	}
	let heart = kit::body([P.call(0, 8), P.call(1, 70), P.call(-1, 140), P.call(0, 214)], |u| k * (3.0 + 7.5 * (PI() * (u ** 0.7)).sin() + 1.2 * (u * 38.0).sin() * (1.0 - u)), 2.0);
	kit::lay(c, heart, #{ gap: 2.2, tint: ["#d9a58a", red], rim: 1.2, extra: |s, v, p| 0.05 });
	c.add(kit::grain(heart, 9, #{ dash: 22.0 }), kit::hair(ink, 0.45));
	for y in [44, 80, 116] { for m in [1, -1] {
		let slit = new_ellipse(P.call(m * 5.0, y), 2.4 * k, 1.0 * k, #{ angle: m * 0.9 });
		c.add(slit.flood(#{ color: ink }));
	} }
}

// What's in the head.
fn head_guts(c, P, k) {
	let ink = kit::ink();
	// muscle fanned out from the middle to the legs
	for m in [1, -1] {
		for i in 0..9 {
			let a = -1.05 + i * 0.27;
			let from = P.call(m * 13, -74 + i * 2);
			let to = P.call(m * (13 + 40 * a.cos()), -72 + 42 * a.sin());
			let b = kit::body([from, (from + to) * 0.5, to], |u| k * (2.2 + 2.4 * (PI() * u).sin()), 2.0);
			kit::lay(c, b, #{ gap: 2.4, tint: ["rgba(186, 86, 62, 0.85)"], rim: 0.7 });
			c.add(kit::grain(b, 5, #{ dash: 26.0 }), kit::hair(ink, 0.4));
		}
	}
	// the stomach: a purse of muscle hung in the pit
	let purse = kit::body([P.call(0, -34), P.call(0, -52), P.call(0, -74)], |u| k * (5.0 + 14.0 * (PI() * u).sin()), 2.0);
	kit::lay(c, purse, #{ gap: 2.2, tint: ["#dcb48e", "rgba(150, 70, 44, 0.5)"], rim: 1.1 });
	c.add(kit::grain(purse, 13, #{ dash: 40.0 }), kit::hair(ink, 0.45));
	// the brain, and its nerves going out
	for m in [1, -1] { for i in 0..5 {
		let a = -1.3 + i * 0.52;
		let q = P.call(m * 7, -94);
		let nerve = kit::body([q, q + vec2(m * a.cos(), a.sin()) * (16 * k) + vec2(0, 4), q + vec2(m * a.cos(), a.sin()) * (31 * k)], |u| k * (1.7 - 1.0 * u), 2.0);
		kit::lay(c, nerve, #{ gap: 2.0, tint: ["#e9d9b0"], rim: 0.6 });
	} }
	for m in [1, -1] {
		ball(c, P.call(m * 7.5, -93), 11.0 * k, 9.0 * k, m * 0.5, #{ tint: ["#e4cfa6", "rgba(170, 90, 80, 0.25)"], gap: 2.0 });
		let fold = new_path();
		for i in 0..5 { fold.append(new_curve([P.call(m * (2 + i * 3.2), -100 + i), P.call(m * (4 + i * 3.0), -95), P.call(m * (2.5 + i * 3.2), -89), P.call(m * (5 + i * 2.4), -85)])); }
		c.add(fold, kit::hair(ink, 0.8));
	}
	// venom: two sacs wound about with muscle, and a duct from each
	for m in [1, -1] {
		let duct = kit::body([P.call(m * 16, -148), P.call(m * 9, -172), P.call(m * 18, -196), P.call(m * 20, -222), P.call(m * 10, -240)], |u| k * (2.4 - 1.3 * u), 2.0);
		kit::lay(c, duct, #{ gap: 2.0, tint: ["#cfe0bf", "rgba(46, 130, 88, 0.75)"], rim: 0.9 });
		let sac = kit::body([P.call(m * 21, -106), P.call(m * 24, -128), P.call(m * 15, -152)], |u| k * (1.5 + 10.5 * (PI() * (0.08 + 0.84 * u)).sin()), 2.0);
		kit::lay(c, sac, #{ gap: 2.2, tint: ["#c9dcb4", "rgba(46, 130, 88, 0.80)"], rim: 1.2 });
		c.add(kit::engrave(sac, #{ gap: 7.0, slant: 1.1, bulge: 0.5, levels: [0.05, 0.12] }), kit::even(ink, 0.6));
	}
}

// ---- her face, by one candle ----

fn face() {
	seed(404);
	let s = book::leaf("gravewife_face", 44, #{ gutter: "right", stains: 3 });
	let c = new_canvas();
	let night = "#170e0a";
	let lit = kit::bare();
	// the page blacked with a wide brush, as far across as the ink went
	let ring = [vec2(110, 160)];
	let y = 150.0;
	while y < 1290.0 {
		let h = random_range(38.0, 66.0);
		let x = 850.0 + 70.0 * (y / 170.0).sin() + kit::jit(62.0);
		ring.push(vec2(x - 26, y + 3));
		ring.push(vec2(x, y + h * 0.4));
		ring.push(vec2(x - random_range(8.0, 40.0), y + h * 0.92));
		ring.push(vec2(x - random_range(60.0, 130.0), y + h));
		y += h;
	}
	ring.push(vec2(420, y + 16));
	ring.push(vec2(120, y - 10));
	while y > 200.0 { ring.push(vec2(72 + kit::jit(16.0), y - 30)); y -= random_range(40.0, 70.0); }
	let plate = new_polyline(ring, #{ closed: true });
	let rough = new_canvas();
	let d = new_canvas();
	let P = |x, y| vec2(600.0 + x, 40.0 + y);
	let far = #{ ground: night, gap: 4.2, w: 0.9, rim: 1.0 };
	// the legs behind, up over her and down out of the light
	for m in [1, -1] {
		for (g, i) in [
			[[300, 560], [420, 300], [500, 110], [560, -60], 40.0, 0.55],
			[[290, 640], [470, 470], [560, 420], [700, 640], 44.0, 0.38],
			[[250, 760], [430, 720], [500, 860], [540, 1240], 46.0, 0.20],
		] {
			let _g = g;
			let _dim = g[5];
			let j = kit::body([P.call(g[0][0] * m, g[0][1]), P.call(g[1][0] * m, g[1][1]), P.call(g[2][0] * m, g[2][1]), P.call(g[3][0] * m, g[3][1])], |u| _g[4] * (0.92 + 0.12 * (u * 9.4).sin()) * (1.0 - 0.25 * u), 4.0);
			if m == 1 { kit::gesture(rough, j, #{ rings: 90.0, w: 1.6 }); }
			kit::lay_lit(d, j, far + #{ lines: false, extra: |s, v, p| _dim + 0.25 * kit::ramp(p.y, 700.0, 1250.0), fur: 4200, length: 34.0, w: 0.9, lay: 0.9, edge: 0.22 });
		}
	}
	// the palps, close in
	for m in [1, -1] {
		let j = kit::body([P.call(214 * m, 700), P.call(306 * m, 760), P.call(338 * m, 920), P.call(296 * m, 1120), P.call(280 * m, 1250)], |u| 56.0 * (0.95 + 0.14 * (u * 12.0).sin()) * (1.0 - 0.15 * u), 4.0);
		if m == 1 { kit::gesture(rough, j, #{ rings: 90.0, w: 1.6 }); }
		kit::lay_lit(d, j, far + #{ lines: false, extra: |s, v, p| 0.12 + 0.45 * kit::ramp(p.y, 850.0, 1300.0), fur: 6500, length: 38.0, edge: 0.3, w: 1.1 });
	}
	// the shield of her head
	let wide = [20, 128, 188, 224, 246, 258, 262, 258, 246, 226, 180];
	let head = kit::body([P.call(0, 190), P.call(0, 420), P.call(0, 700)], |u| kit::along(wide, u) * 1.0, 4.0);
	let sockets = [[-76, 480, 74.0], [76, 480, 74.0], [-204, 470, 43.0], [204, 470, 43.0], [-70, 352, 32.0], [70, 352, 32.0], [-184, 356, 41.0], [184, 356, 41.0]];
	let brow = |s, v, p| {
		let g = 0.27;
		for e in sockets {
			let r = p.distance(P.call(e[0], e[1])) / e[2];
			if r < 2.1 { g = max(g, 0.27 + 0.75 * (1.0 - kit::ramp(r, 1.10, 2.1))); }
		}
		// a furrow down the middle, and dark under the brow
		g += 0.4 * (1.0 - kit::ramp((p.x - 600.0).abs(), 2.0, 26.0)) * kit::ramp(p.y, 260.0, 420.0);
		g + 0.35 * kit::ramp(p.y, 590.0, 720.0)
	};
	kit::lay_lit(d, head, #{ ground: night, gap: 4.0, w: 0.8, extra: brow, lines: false, rim: 0.0 });
	d.add(kit::lit(kit::glow_fur(head, 21000, #{ length: 25.0, extra: brow, lay: -0.55, w: 0.95, power: 1.75, edge: 0.05, curl: 0.3 }), lit));
	d.add(kit::lit(kit::glow_fur(head, 1500, #{ length: 62.0, lay: -0.8, w: 1.3, edge: 1.0, power: 0.7, thin: 0.25, curl: 0.18 }), lit));

	kit::gesture(rough, head, #{ rings: 130.0, w: 1.6 });
	rough.add(kit::fur(head, 260, #{ length: 60.0, edge: 1.0, lay: -0.8 }), kit::lead_once(1.0));
	for e in sockets { if e[0] > 0 { rough.add(new_circle(P.call(e[0], e[1]), e[2]), kit::lead(1.6)); } }
	c.add(rough);
	c.add(plate.flood(#{ color: night }, #{ ragged: 5.0 }));
	for y in [236, 262, 402, 418, 645, 700, 712, 905, 1108, 1122] { let q = vec2(800, y + kit::jit(8.0)); c.add(new_curve([q - vec2(60, 0), q + vec2(60, kit::jit(4.0)), q + vec2(random_range(80.0, 230.0), kit::jit(9.0))]), kit::line(night, random_range(1.0, 3.4))); }

	// the fangs
	for m in [1, -1] {
		let fang = kit::body([P.call(126 * m, 985), P.call(150 * m, 1075), P.call(112 * m, 1170), P.call(5 * m, 1222)], |u| 47.0 * (1.0 - u) ** 0.66 + 0.9, 2.5);
		let gloss = |s, v, p| {
			let x = v * (if m == 1 { 1.0 } else { -1.0 });
			// one long light down its shoulder, and a glimmer thrown up inside
			let shine = 1.0 - kit::ramp((x - 0.42).abs(), 0.02, 0.20);
			let low = 0.45 * (1.0 - kit::ramp((x + 0.72).abs(), 0.04, 0.24));
			0.42 - 0.95 * shine - low
		};
		kit::lay_lit(d, fang, #{ ground: new_gradient(["#241009", "#5a2a14", "#8a4a22"], #{ from: P.call(0, 1010), to: P.call(0, 1225) }), lines: false, rim: 2.4 });
		d.add(kit::lit(kit::scrape(kit::engrave(fang, #{ gap: 2.1, bulge: 0.45, extra: gloss, light: true, levels: [0.40, 0.72, 0.55, 0.86], n: 26 }), 1.05), lit));
		d.add(kit::lit(new_tube(kit::edge(fang, 0.42 * m, 0.16, 0.74), |t| 0.6 + 6.5 * (PI() * t).sin() * (1.0 - 0.5 * t)), "#fbf1d2"));
		d.add(kit::lit(new_tube(kit::edge(fang, -0.30 * m, 0.42, 0.97), |t| 0.8 + 4.2 * (PI() * t).sin()), "#5fae83"));
		let tip = P.call(5 * m, 1222);
		if m == 1 {
			let drop = kit::blob([tip + vec2(-4, 0), tip + vec2(5, 17), tip + vec2(-4, 30), tip + vec2(-13, 17)]);
			d.add(drop.flood(#{ color: "#4f9c74" })).add(new_ellipse(tip + vec2(-6.4, 16), 1.8, 4.0).flood(#{ color: "#d8efd0" }));
		}
	}
	// the jaws, two great furred columns
	for m in [-1, 1] {
		let jaw = kit::body([P.call(88 * m, 600), P.call(112 * m, 780), P.call(122 * m, 920), P.call(128 * m, 1040)], |u| 101.0 * (0.80 + 0.22 * (PI() * (u * 0.9 + 0.05)).sin()) * (1.0 - 0.50 * kit::ramp(u, 0.80, 1.0)), 4.0);
		let under = |s, v, p| 0.30 + 0.45 * (1.0 - kit::ramp(s, 0.0, 120.0)) + 0.30 * kit::ramp(s, 270.0, 440.0) + 0.20 * (s / 24.0 + v * v * 2.4).sin() + 0.25 * kit::ramp(v * m, 0.0, 1.0) * (1.0 - kit::ramp(s, 200.0, 420.0));
		kit::lay_lit(d, jaw, #{ ground: night, lines: false, rim: 0.0, extra: under });
		d.add(kit::lit(kit::glow_fur(jaw, 13000, #{ length: 34.0, extra: under, lay: 1.3, w: 1.0, power: 1.6, edge: 0.06, curl: 0.25 }), lit));
		d.add(kit::lit(kit::glow_fur(jaw, 1100, #{ length: 66.0, extra: under, lay: 1.2, w: 1.5, power: 0.8, edge: 0.5, curl: 0.2 }), lit));
		// a fringe of red hair over the fang's root, as the big ones have
		d.add(kit::lit(kit::glow_fur(jaw, 620, #{ from: jaw.len * 0.95, to: jaw.len, length: 50.0, lay: 1.8, w: 1.2, thin: 0.35, power: 1.2, edge: 0.1 }), "#8e2f1c"));
	}
	// eyes, and in every eye the window, the candle, and me
	for (e, i) in sockets {
		watcher(d, P.call(e[0], e[1]), e[2] * 0.95, night, i);
	}
	d.keep_bare(new_rectangle(vec2(600, 700), 2600, 2600).append(plate), #{ reach: 0.0 });
	c.add(d);
	book::day(c, "October 12. one candle", vec2(76, 74));
	book::scrawl(c, "too dark to draw her. so I blacked the page and scratched her out of it with a pin", vec2(560, 70), 560, 25.0, 0.01);
	book::point(c, "me", vec2(1010, 470), P.call(76 + 34, 500), 1, #{ size: 34.0, pale: true, color: kit::blood(), bend: -0.18 });
	book::scrawl(c, "I am in all eight", vec2(980, 506), 180, 24.0, 0.04, #{ color: kit::blood() });
	book::scrawl(c, "same again, this side", vec2(950, 880), 200, 23.0, 0.08, #{ pencil: true });
	book::point(c, "one drop. I have it in a jar", vec2(850, 1330), P.call(12, 1250), 1, #{ color: "#3f7a5c", size: 26.0, bend: 0.14 });
	book::scrawl(c, "she held quite still for this, longer than I could. I believe she was drawing me.", vec2(120, 1400), 640, 33.0, -0.012);
	book::blot(c, vec2(1050, 1240), 13.0, kit::ink());
	book::bind(s, c)
}

// An eye as big as r, shining: black, a rim of light, and in it a window's
// four panes, a candle flame, and somebody leaning in to look.
fn watcher(c, at, r, night, i) {
	let pale = kit::bare();
	c.add(new_circle(at, r * 1.10).flood(#{ color: night }));
	// ring of the socket
	let ring = new_circle(at, r * 1.06).append(new_circle(at, r * 0.985));
	c.add(ring.flood(#{ color: "#6d5438" }));
	c.add(new_circle(at, r * 0.985).flood(#{ color: new_gradient([[0.0, "#3a2415"], [0.55, "#130b08"], [1.0, "#0c0705"]], #{ center: at + vec2(r * 0.25, r * 0.45), radius: r * 1.2 }) }));
	// light thrown back along the lower edge
	let crescent = new_circle(at, r * 0.93).subtract(new_circle(at + vec2(-r * 0.10, -r * 0.13), r * 0.93));
	c.add(crescent.flood(#{ color: "#80603c" }));
	let up = new_circle(at, r * 0.95).subtract(new_circle(at + vec2(r * 0.03, r * 0.045), r * 0.95));
	c.add(up.flood(#{ color: "#d9c491" }));
	let k = r * 0.30;
	// the window, bent by the eye
	let w = at + vec2(-0.40, -0.40) * r;
	for a in [0, 1] { for b in [0, 1] {
		let q = |x, y| w + vec2(x + a * 1.08 - 1.04, (y + b * 1.12 - 1.06) - 0.14 * (x + a - 1.0) * (x + a - 1.0) * (1 - b)) * (k * 0.72);
		let pane = new_path();
		pane.move_to(q.call(0.0, 0.0));
		pane.quad_to(q.call(0.5, -0.08), q.call(1.0, 0.02));
		pane.line_to(q.call(1.0, 1.0));
		pane.line_to(q.call(0.0, 1.0));
		pane.close();
		c.add(pane.flood(#{ color: if a + b == 2 { "#c9b27c" } else { "#f3e9c8" } }));
	} }
	if r < 24.0 { return; }
	// somebody, a shape against the candle
	let z = r * 0.0105;
	let me = at + vec2(r * 0.30, r * 0.30);
	let glow = new_circle(me + vec2(20 * z, -8 * z), 34 * z);
	c.add(glow.flood(#{ color: "rgba(196, 120, 44, 0.42)" }, #{ soft: 22 * z }));
	let body = kit::blob(kit::put([[-24, 44], [-23, 16], [-12, 4], [-7, -4], [-10, -15], [-6, -27], [2, -29], [9, -22], [9, -11], [6, -3], [12, 5], [20, 18], [22, 44]], me, z, 0.10));
	c.add(body.flood(#{ color: "#0a0503" }));
	c.add(kit::lit(kit::scrape(new_curve(kit::put([[6, -26], [10, -19], [9, -10], [7, -3], [13, 5], [20, 17]], me, z, 0.10)), 2.0 * z), "#dba85a"));
	let flame = kit::blob(kit::put([[33, -26], [37, -13], [33, -6], [29, -13]], me, z, 0.0));
	c.add(flame.flood(#{ color: "#fbe9ad" }));
	c.add(new_rectangle(me + vec2(33, 8) * z, 6 * z, 26 * z).flood(#{ color: "#cdb27e" }));
}

// ---- the old king ----

fn old_king() {
	seed(505);
	let s = book::leaf("old_king", 55, #{ stains: 3 });
	let c = new_canvas();
	let ink = kit::ink();
	let at = vec2(610, 720);
	// a knot he ties himself in: three times round, eight lobes, over and
	// under by turns
	let p = 3.0;
	let q = 8.0;
	let R = 296.0;
	let e = 0.40;
	let t0 = p * PI() / q;
	let turn = PI() / 2.0 + 2.35 - t0;
	let spin = |t, r| at + vec2((t + turn).cos() * r * 1.05, (t + turn).sin() * r * 1.02);
	let pts = [spin.call(t0 - 2.35 + PI(), 104.0), spin.call(t0 - 2.35 + PI(), 34.0), spin.call(t0 - 2.35, 46.0), spin.call(t0 - 1.60, 92.0), spin.call(t0 - 0.95, 132.0), spin.call(t0 - 0.42, 162.0)];
	let t1 = t0 + 2.0 * PI() * p - p * PI() / q;
	for i in 0..=75 {
		let t = t0 + (t1 - t0) * i / 75.0;
		pts.push(spin.call(t, R * (1.0 + e * (q * t / p).cos())));
	}
	for g in [[0.26, 432.0], [0.55, 452.0], [0.86, 470.0], [1.16, 492.0], [1.42, 506.0], [1.66, 512.0], [1.88, 508.0], [2.08, 486.0], [2.20, 456.0]] { pts.push(spin.call(t1 + g[0], g[1])); }
	let way = new_curve(pts);
	let len = way.length();
	let H = 176.0;
	let lead = new_curve(pts.extract(0, 7)).length() / len;
	let line = kit::body(way, |u| 1.0, 6.0);
	let highs = (0..=400).map(|i| { let g = kit::at(line, len * i / 400.0).p - at; vec2(g.x / 1.05, g.y / 1.02).length() / R });
	// going out it's over, coming in it's under
	let high = |u| {
		if u < lead * 0.9 { return 3.0; }
		let i = min(399, (u * 400.0).to_int());
		let r = highs[i];
		(if highs[i + 1] > r { 1.0 } else { -1.0 }) * (1.0 - ((r - 1.0) / e) * ((r - 1.0) / e)).abs() ** 0.5
	};
	// worked up from the head outward to the left; the rest got its edges, a
	// few scales, or nothing
	let done = |g| {
		let d = g - (at + vec2(-120, -40));
		let r = (d.x * d.x * (if d.x > 0.0 { 1.25 } else { 0.55 }) + d.y * d.y * (if d.y > 0.0 { 1.5 } else { 0.62 })).sqrt();
		1.08 - 1.08 * kit::ramp(r, 205.0, 430.0)
	};
	let wide = serpents::girth(len, H, 68.0, 38.0);
	let b = serpents::serpent(c, way, |u| if u > 0.80 { max(wide.call(u), 8.5 * (1.0 - kit::ramp(u, 0.985, 1.0)) + 1.0) } else { wide.call(u) }, #{ mark: serpents::diamonds(116.0), head: H, z: high, tint: "rgba(176, 124, 52, 0.22)", rows: 23, roll: |u| 0.16 * (u * 60.0).sin(), finish: done });
	serpents::crown(c, b, H, #{ horns: 1.12 });
	// the rings on his tail
	for i in 0..11 {
		let g = kit::at(b, len * (0.934 + i * 0.0031));
		let r = g.w + 5.6;
		let a = g.t.angle() + kit::jit(0.12);
		let band = new_ellipse(g.p, 5.6, r + 2.0, #{ angle: a });
		let gold = ["#c99a3a", "#b7832c", "#d4ad55", "#a9a190"][i % 4];
		c.add(new_canvas().add(band.flood(#{ color: gold }, #{ ragged: 1.0, offset: vec2(1, 1) })).add(band, kit::quick(ink, 0.9)), #{ covers: band });
		if i % 3 == 1 {
			let stone = new_polygon(g.p + g.n * (r + 5.0), 6.4, 6);
			c.add(new_canvas().add(stone.flood(#{ color: ["#7c1f18", "#2f6b52", "#2b3f66"][(i / 3) % 3] })).add(stone, kit::quick(ink, 0.7)), #{ covers: stone });
		}
	}
	book::day(c, "October 14, salt mine, lower gallery", vec2(76, 80));
	book::scrawl(c, "old king", vec2(800, 130), 500, 60.0, -0.03, #{ heavy: 0.8 });
	book::under(c, vec2(806, 178), vec2(1050, 168), 2, ink);
	book::scrawl(c, "crowned adder. fourteen feet, or he let me think so", vec2(884, 226), 250, 23.0, 0.03);
	book::scrawl(c, "ties himself in this to sleep. never the same knot twice. nine nights sat up with him to get one", vec2(84, 1250), 330, 26.0, 0.025);
	// how it's tied, as far as I could follow
	for (g, i) in [0.75, 1.5, 2.3, 3.0] {
		let m = vec2(500 + i * 128, 1290);
		let k = 0.115;
		let path = [];
		let n = 14 + i * 14;
		for j in 0..=n {
			let t = t0 + (2.0 * PI() * g) * j / n;
			let r = R * (1.0 + e * (q * t / p).cos()) * k;
			path.push(m + vec2((t + turn).cos(), (t + turn).sin()) * r);
		}
		let loop_ = new_curve(path);
		c.add(loop_, kit::quick(ink, 1.1));
		book::arrow(c, [path[path.len() - 3], path[path.len() - 2], path[path.len() - 1]], #{ head: 8.0 });
		c.add(write_at(`${i + 1}`, m + vec2(0, 66), book::hand(22.0)));
	}
	book::scrawl(c, "and then I lose him", vec2(960, 1376), 220, 21.0, -0.06);
	book::point(c, "eleven rings", vec2(92, 196), kit::at(b, len * 0.942).p + vec2(-20, -14), 1, #{ color: kit::blood(), bend: 0.2, size: 26.0 });
	book::scrawl(c, "I tried one on. he opened an eye. I put it back.", vec2(500, 1450), 480, 27.0, -0.01, #{ color: kit::blood() });
	book::point(c, "horn, not bone. grows like a nail", vec2(810, 1192), vec2(706, 752), 1, #{ bend: 0.12, size: 22.0, pale: true });
	book::scrawl(c, "too brown", vec2(1010, 1106), 180, 20.0, 0.05);
	book::swatch(c, vec2(1030, 1060), "rgba(176, 124, 52, 0.5)", 20.0);
	book::swatch(c, vec2(1092, 1066), "rgba(150, 110, 40, 0.65)", 20.0);
	book::blot(c, vec2(1080, 1482), 9.0, ink);
	book::bind(s, c)
}

// ---- the bite ----

fn bite() {
	seed(606);
	let s = book::leaf("the_bite", 66, #{ gutter: "right", stains: 3, wet: new_ellipse(vec2(120, 1000), 170, 120) });
	let c = new_canvas();
	let ink = kit::ink();
	let v = kit::venom();
	let done = |p| 1.05 - 1.1 * kit::ramp(p.distance(vec2(520, 480)), 420.0, 760.0);
	serpents::agape(c, done);
	// my arm, with a line round it for every hour
	let arm = kit::body([vec2(-30, 1428), vec2(160, 1404), vec2(340, 1358), vec2(500, 1322), vec2(640, 1306)], |u| kit::knots([[0.0, 92.0], [0.3, 88.0], [0.7, 62.0], [0.86, 52.0], [1.0, 60.0]], u), 4.0);
	let bare = |p| 1.0 - 0.95 * kit::ramp(p.x, 470.0, 640.0);
	kit::lay(c, arm, #{ gap: 4.4, tint: ["rgba(206, 150, 112, 0.38)"], finish: bare, cross: 0.8, extra: |s, v, p| -0.08 });
	c.add(kit::fur(arm, 220, #{ length: 15.0, lay: -1.0, thin: 0.2, edge: 0.1 }), kit::fine(ink, 0.35));
	// the hand on the end of it, only felt for
	kit::gesture(c, kit::body([vec2(640, 1306), vec2(700, 1300), vec2(760, 1300)], |u| 60.0 + 10.0 * (PI() * u).sin(), 4.0), #{});
	for g in [[700, 1246, 760, 1216, 812, 1222, 16.0], [764, 1256, 830, 1250, 884, 1270, 15.0], [768, 1286, 846, 1284, 906, 1306, 16.0], [766, 1316, 838, 1322, 890, 1344, 15.0], [756, 1346, 810, 1360, 850, 1382, 13.0]] {
		kit::gesture(c, kit::body([vec2(g[0], g[1]), vec2(g[2], g[3]), vec2(g[4], g[5])], |u| g[6] * (1.0 - 0.25 * u) * (1.0 - 0.8 * kit::ramp(u, 0.86, 1.0)), 3.0), #{ over: 4.0, rings: 36.0 });
	}
	for (g, i) in [[0.70, "noon"], [0.56, "1"], [0.415, "2"], [0.27, "3"], [0.165, "4, cold"]] {
		let u0 = g[0];
		// what's green by each hour, fainter as it goes
		let reach = serpents::slice(arm, u0 - 0.02, 0.80, -8.0);
		c.add(reach.flood(#{ color: `rgba(64, 138, 98, ${0.17 - i * 0.02})` }, #{ texture: "wash", ragged: 8.0, soft: 14.0 }));
		let a = kit::at(arm, arm.len * u0);
		let ring = [];
		for j in 0..=8 { let x = -1.0 + j / 4.0; ring.push(a.p + a.n * (x * a.w) - a.t * ((1.0 - x * x).sqrt() * a.w * 0.24)); }
		c.add(new_curve(ring), kit::sketch(ink, 0.95));
		c.add(write_at(g[1], a.p + a.n * (a.w + 20.0), book::hand(23.0)));
	}
	for x in [-9, 13] {
		let h = kit::at(arm, arm.len * 0.775 + x);
		c.add(new_circle(h.p + h.n * 8.0, 4.6).flood(#{ color: "#3a120c" })).add(new_circle(h.p + h.n * 8.0, 8.5), kit::quick(kit::blood(), 0.9));
	}
	let vein = new_path();
	for g in [0.25, -0.12, -0.45] {
		vein.append(new_curve((0..=12).map(|j| { let u = 0.76 - j * 0.058; let a = kit::at(arm, arm.len * u); a.p + a.n * (a.w * (g * (1.0 - 0.5 * (j / 12.0 - 0.3).abs()) + kit::jit(0.05))) })));
	}
	c.add(vein, kit::sketch(v, 0.95));
	book::day(c, "October 16. he is awake", vec2(76, 80));
	book::scrawl(c, "I let him.", vec2(80, 160), 500, 56.0, -0.03, #{ heavy: 0.8 });
	book::scrawl(c, "one has to know.", vec2(108, 222), 400, 25.0, -0.03);
	book::point(c, "here is where he keeps it", vec2(908, 226), vec2(690, 452), 1, #{ color: v, size: 26.0, bend: -0.12, pale: true });
	book::point(c, "under his eye", vec2(206, 516), vec2(346, 494), -1, #{ color: v, size: 24.0, bend: -0.10, pale: true });
	book::point(c, "and out", vec2(232, 742), vec2(388, 780), -1, #{ color: v, size: 26.0, bend: -0.2 });
	book::point(c, "smells warmth with this", vec2(278, 336), vec2(364, 436), -1, #{ size: 22.0, bend: 0.12 });
	book::scrawl(c, "folds away like a clasp knife", vec2(70, 610), 190, 23.0, 0.03);
	book::measure(c, vec2(270, 510), vec2(290, 800), "2 in.", #{ off: 18.0 });
	book::scrawl(c, "squeezes with these. looks like chewing", vec2(930, 372), 220, 23.0, 0.05);
	let y = book::scrawl(c, "a line for each hour it climbed. at three I could not feel the pencil. at four I could hear him, in the box, from across the room. thinking.", vec2(90, 1110), 500, 24.0, 0.0);
	book::scrawl(c, "the fever broke on the fourth day. he had not moved from the foot of the bed", vec2(740, 1430), 390, 26.0, -0.02, #{ color: kit::blood() });
	book::bind(s, c)
}

// ---- the bones ----

fn bones_page() {
	seed(707);
	let s = book::leaf("bones", 77, #{ stains: 4 });
	let c = new_canvas();
	let ink = kit::ink();
	let at = vec2(606, 700);
	let a0 = PI() / 2.0 + 0.42;
	let turns = 3.05;
	let pts = (0..=72).map(|i| { let u = i / 72.0; at + kit::dir(a0 + u * turns * 2.0 * PI()) * (472.0 - 412.0 * (u ** 0.92)) });
	let b = kit::body(pts, |u| kit::knots([[0.0, 15.0], [0.03, 34.0], [0.25, 55.0], [0.6, 44.0], [0.85, 22.0], [1.0, 3.0]], u), 3.0);
	// the outer ring set down properly, then only felt for
	let done = |p| { let d = p - at; 1.05 - 1.15 * kit::ramp(d.length() - 40.0 * (d.angle() + 0.6).cos(), 350.0, 215.0) };
	bones::cage(c, b, #{ step: 14.0, finish: done, sweep: 0.95, bone: |u| 1.6 + 7.4 * (1.0 - u) ** 0.8 });
	let first = kit::at(b, 0.0);
	bones::viper_skull(c, first.p - first.t * 168.0 + first.n * 10.0, 172.0, first.t.angle() + PI());
	// counted, and counted again
	for i in 1..=12 {
		let q = kit::at(b, 14.0 * 9.4 * i);
		let away = (q.p - at).normalized();
		c.add(write_at(`${i * 10}`, q.p + away * (q.w + 17.0), book::hand(19.0)));
	}
	for i in 1..=9 {
		let q = kit::at(b, 14.0 * 9.4 * (i + 12.6));
		let away = (q.p - at).normalized();
		c.add(write_at(`${i * 10}`, q.p + away * (q.w + 14.0), book::hand(17.0, #{ color: kit::blood() })));
	}
	book::day(c, "October 17. his grandfather, by the look of it", vec2(76, 74));
	book::scrawl(c, "all in one piece, wound up under a flagstone. nobody had moved him. I did not either, I lay on the floor", vec2(740, 80), 390, 23.0, 0.02);
	book::scrawl(c, "ribs, a pair to a bone. no breast to him, nothing shut. he walks on the ends of them", vec2(70, 1250), 300, 25.0, 0.015);
	book::scrawl(c, "lost count at 126. she walked across the page", vec2(430, 1290), 270, 26.0, -0.02);
	book::scrawl(c, "began again. lost count at 94. I think she does it on purpose", vec2(430, 1392), 290, 26.0, -0.01, #{ color: kit::blood() });
	book::struck(c, "220", vec2(90, 1440), 34.0, 0.0, #{});
	book::struck(c, "214", vec2(176, 1448), 34.0, 0.0, #{});
	book::scrawl(c, "a great many", vec2(90, 1500), 300, 34.0, -0.02);
	// where she walked, her feet inked
	let walk = new_curve([vec2(1190, 1130), vec2(1010, 1230), vec2(890, 1300), vec2(850, 1420), vec2(960, 1500), vec2(1080, 1620)]);
	for (q, i) in walk.points_along(24) {
		let t = kit::dir(q.angle);
		let n = vec2(t.y, -t.x);
		for g in [[-1, 34, 9], [-1, 44, -8], [1, 38, 2], [1, 46, 15]] {
			let e = q.position + n * (g[0] * g[1] + kit::jit(4.0)) + t * (g[2] + kit::jit(5.0));
			let w = 1.0 - i / 30.0;
			c.add(new_line(e, e + t * (7.0 * w) + n * (g[0] * 3.0)), kit::quick(ink, 0.5 + 1.1 * w));
			c.add(new_circle(e, 0.8 + 1.6 * w).flood(#{ color: ink }));
		}
	}
	book::blot(c, vec2(1080, 1186), 8.0, ink);
	book::bind(s, c)
}

// ---- what he had eaten ----

fn eaten() {
	seed(808);
	let s = book::leaf("eaten", 88, #{ gutter: "right", stains: 4 });
	let c = new_canvas();
	let ink = kit::ink();
	let way = new_curve([vec2(150, 356), vec2(196, 286), vec2(280, 236), vec2(390, 250), vec2(490, 340), vec2(560, 480), vec2(600, 640), vec2(612, 800), vec2(600, 960), vec2(560, 1100), vec2(560, 1230), vec2(650, 1340), vec2(800, 1370), vec2(920, 1300), vec2(960, 1180), vec2(900, 1090)]);
	let len = way.length();
	let H = 178.0;
	let slim = serpents::girth(len, H, 66.0, 62.0);
	let hump = |s| 128.0 * (-((s - 890.0) / 150.0) * ((s - 890.0) / 150.0)).exp();
	let done = |p| 1.08 - 1.15 * kit::ramp(p.y + 0.25 * p.x, 1190.0, 1440.0);
	let b = serpents::serpent(c, way, |u| slim.call(u) + hump.call(u * len), #{ mark: serpents::zigzag(84.0), head: H, rows: 25, tint: kit::wash_ochre(), finish: done });
	serpents::crown(c, b, H, #{ horns: 0.0, iris: "#7d8a3c" });
	// the cut, and the hide laid back either side of it
	let s0 = 500.0;
	let s1 = 1330.0;
	let gape = |j| (min(1.0, (PI() * j / 48.0).sin() * 2.4)) ** 0.7;
	let rim = |v, out| (0..=48).map(|j| { let q = kit::at(b, s0 + (s1 - s0) * j / 48.0); let e = gape.call(j); q.p + q.n * (v * e * (q.w * 0.84 + out * (0.84 + 0.10 * (j * 0.7).sin() + 0.06 * (j * 2.9).sin()))) });
	for m in [1.0, -1.0] {
		let inner = rim.call(m, 0.0);
		let outer = rim.call(m, 58.0);
		let ring = outer;
		let back = inner;
		back.reverse();
		ring += back;
		let shape = new_polyline(ring, #{ closed: true });
		let d = new_canvas();
		d.add(kit::wash(shape, "rgba(206, 132, 98, 0.55)", #{}));
		let vein = new_path();
		for j in 2..47 {
			let a = inner[j];
			let z = outer[j];
			vein.append(new_curve([a, (a + z) * 0.5 + vec2(kit::jit(2.0), 5.0 + kit::jit(3.0)), z]));
			vein.append(new_curve([a, a + (z - a) * 0.3 + vec2(kit::jit(2.0), 3), a + (z - a) * random_range(0.4, 0.8) + vec2(0, 7)]));
		}
		d.add(vein, kit::fine(ink, 0.5));
		d.add(new_curve(outer), kit::sketch(ink, 1.5)).add(new_curve(inner), kit::sketch(ink, 0.9));
		c.add(d, #{ covers: shape });
		for j in [6, 15, 24, 33, 42] { pin(c, outer[j] - (outer[j] - inner[j]) * 0.16, (outer[j] - inner[j]).angle() - 0.35, 42.0); }
	}
	let left = rim.call(1.0, 0.0);
	let right = rim.call(-1.0, 0.0);
	right.reverse();
	let hole = new_polyline(left + right, #{ closed: true });
	let pit = new_canvas().add(hole.flood(#{ color: "#38170f" }));
	let ticks = new_path();
	for j in 3..46 { for m in [1.0, -1.0] {
		let q = kit::at(b, s0 + (s1 - s0) * j / 48.0);
		let e = q.w * 0.84 * gape.call(j);
		let r = q.p + q.n * (m * e);
		ticks.append(new_tube(new_curve([r, r - q.n * (m * 9.0) + q.t * 3.0, r - q.n * (m * 17.0) + q.t * 8.0]), |t| 3.0 - 1.6 * t));
	} }
	pit.add(ticks.flood(#{ color: "#e6d2a4" }, #{ fill_rule: "nonzero" }));
	c.add(pit, #{ covers: hole });
	let Q = |x, v| kit::spot(b, x, v);
	let red = "rgba(158, 40, 26, 0.82)";
	// windpipe, lung, heart, liver
	let lung = kit::body([Q.call(640, -0.36), Q.call(700, -0.44), Q.call(780, -0.55), Q.call(850, -0.66)], |u| 5.0 + 20.0 * (PI() * (u ** 0.8)).sin(), 3.0);
	kit::lay(c, lung, #{ gap: 2.6, tint: ["#e3b9a0", "rgba(170, 70, 60, 0.35)"], extra: |s, v, p| 0.25 * (s / 5.0 + v * 4.0).sin() * (s / 5.0 - v * 4.0).sin() });
	let pipe = kit::body([Q.call(524, 0.1), Q.call(580, -0.20), Q.call(650, -0.36)], |u| 8.5, 2.0);
	kit::lay(c, pipe, #{ gap: 2.0, tint: ["#ecdcb4"], extra: |s, v, p| if (s % 8.0) < 3.0 { 0.7 } else { 0.0 } });
	let liver = kit::body([Q.call(690, 0.42), Q.call(760, 0.58), Q.call(850, 0.70), Q.call(930, 0.72)], |u| 24.0 * (PI() * (0.08 + 0.88 * u)).sin(), 3.0);
	kit::lay(c, liver, #{ gap: 2.6, tint: ["#b98a55", "rgba(110, 50, 24, 0.7)"], extra: |s, v, p| 0.1 });
	let heart = kit::body([Q.call(612, 0.20), Q.call(640, 0.26), Q.call(676, 0.16)], |u| 23.0 * (PI() * (0.12 + 0.80 * (u ** 0.8))).sin(), 2.0);
	for g in [[0.12, 560, 0.34], [0.3, 562, 0.05], [0.1, 720, 0.05]] { kit::lay(c, kit::body([Q.call(640, 0.24), Q.call((640 + g[1]) / 2, g[0]), Q.call(g[1], g[2])], |u| 4.6 - 2.0 * u, 2.0), #{ gap: 2.0, tint: ["#d9a58a", red], rim: 0.8 }); }
	kit::lay(c, heart, #{ gap: 2.4, tint: ["#d9a58a", red], rim: 1.2 });
	// guts, past the stomach
	let coil = (0..=26).map(|j| Q.call(1050 + j * 9.6, 0.52 * (j * 1.25).sin() * (1.0 - j / 40.0)));
	kit::lay(c, kit::body(coil, |u| 11.0 - 4.0 * u, 2.0), #{ gap: 2.4, tint: ["#e6c3a0", "rgba(180, 96, 70, 0.4)"] });
	// the stomach, thin enough to see into
	let sac = kit::body([Q.call(708, 0.0), Q.call(800, 0.0), Q.call(890, 0.0), Q.call(980, 0.0), Q.call(1066, 0.04)], |u| 6.0 + 136.0 * (PI() * (0.02 + 0.96 * u)).sin(), 3.0);
	let skin = kit::outline(sac);
	let bag = new_canvas().add(skin.flood(#{ color: "#e9cfae" })).add(kit::wash(skin, "rgba(190, 100, 74, 0.28)", #{}));
	bag.add(kit::engrave(sac, #{ gap: 3.4, levels: [0.62, 0.9, 0.75, 1.0] }), kit::fine(ink, 0.5));
	c.add(bag, #{ covers: skin });
	let curl = [
		#{ at: [46, -128], a: [-50, -56, -78, -120, -168, -196, -220], k: 0.80 },
		#{ at: [62, -98], a: [-16, -20, -34, -84, -138, -160, -190], k: 0.82 },
		#{ at: [64, -62], a: [18, 20, 30, 74, 128, 150, 176], k: 0.80 },
		#{ at: [50, -30], a: [40, 44, 56, 86, 120, 142, 170], k: 0.94 },
	];
	let den = kit::at(b, 890.0).p;
	let guest = new_canvas();
	spiders::gravewife(guest, den + vec2(4, -10), 0.47, #{ stance: curl, gap: 2.4, lean: [[3, -4, 5, -3], [-5, 4, -3, 6]] });
	c.add(guest.rotate_around(den, -0.32));
	let net = new_path();
	for m in [1.0, -1.0] { for j in 0..9 {
		let x = sac.len * (0.14 + j * 0.09);
		let trunk = kit::at(sac, x);
		let p = trunk.p + trunk.n * (m * trunk.w);
		for z in [-0.5, 0.1, 0.6] { net.append(new_curve([p, p - trunk.n * (m * trunk.w * 0.18) + trunk.t * (z * 22.0), p - trunk.n * (m * trunk.w * random_range(0.22, 0.32)) + trunk.t * (z * 40.0 + kit::jit(8.0))])); }
	} }
	c.add(net, kit::quick(kit::blood(), 0.6));
	for v in [0.62, 0.5] { c.add(new_tube(kit::edge(sac, v, 0.30, 0.56), |t| 0.4 + 2.6 * (PI() * t).sin()).flood(#{ color: "rgba(255, 246, 224, 0.75)" })); }
	c.add(skin, kit::sketch(ink, 1.3));
	book::day(c, "October 19. millrace snake. heavy in the middle", vec2(76, 74));
	book::scrawl(c, "something in there knocked.", vec2(800, 170), 330, 40.0, -0.04, #{ heavy: 0.85 });
	book::scrawl(c, "I knocked back.", vec2(850, 292), 300, 40.0, 0.02, #{ heavy: 0.85, color: kit::blood() });
	book::point(c, "heart, still at it", vec2(270, 560), kit::at(heart, 30.0).p + vec2(-6, 6), -1, #{ pale: true, color: kit::blood(), size: 25.0, bend: 0.12 });
	book::scrawl(c, "one lung. the other never came to anything", vec2(84, 660), 230, 23.0, 0.03);
	book::arrow(c, [vec2(300, 668), vec2(420, 660), kit::at(lung, 60.0).p], #{});
	book::point(c, "liver", vec2(890, 560), kit::at(liver, 70.0).p, 1, #{ pale: true, size: 26.0, bend: 0.1 });
	book::point(c, "not digested. not even cross", vec2(890, 850), den + vec2(100, 30), 1, #{ pale: true, size: 24.0, bend: 0.12 });
	book::scrawl(c, "cut him from here to here, no deeper than the hide", vec2(80, 930), 210, 23.0, 0.02);
	book::scrawl(c, "she went under the stove. he let me sew him up again", vec2(80, 1240), 320, 29.0, -0.015);
	book::scrawl(c, "eleven stitches. sulking", vec2(80, 1370), 330, 25.0, 0.01, #{ color: kit::blood() });
	let seam = [];
	for i in 0..=11 { seam.push(vec2(90 + i * 26, 1462 + 7.0 * (i * 0.6).sin())); }
	c.add(new_curve(seam), kit::sketch(ink, 0.9));
	for i in 0..11 { let q = (seam[i] + seam[i + 1]) * 0.5; c.add(new_line(q + vec2(-5 + kit::jit(2.0), -13), q + vec2(5, 13 + kit::jit(3.0))), kit::quick(ink, 1.1)); }
	book::bind(s, c)
}

// ---- the hooded one ----

fn hooded() {
	seed(909);
	let s = book::leaf("hooded", 99, #{ stains: 5 });
	let c = new_canvas();
	let ink = kit::ink();
	let way = new_curve([vec2(604, 196), vec2(600, 270), vec2(598, 370), vec2(600, 520), vec2(604, 690), vec2(616, 850), vec2(680, 980), vec2(800, 1060), vec2(850, 1160), vec2(760, 1262), vec2(570, 1296), vec2(380, 1250), vec2(312, 1140), vec2(400, 1052), vec2(560, 1050), vec2(700, 1130), vec2(860, 1290), vec2(1010, 1330), vec2(1100, 1270)]);
	let len = way.length();
	let H = 160.0;
	let slim = |s| if s < H { 58.0 * kit::knots([[0.0, 0.05], [0.04, 0.42], [0.14, 0.62], [0.35, 0.80], [0.62, 1.0], [0.85, 0.94], [1.0, 0.86]], s / H) } else { 50.0 + 10.0 * kit::ramp(s, 700.0, 1000.0) - 58.0 * kit::ramp(s, len * 0.60, len) };
	let flare = |s| kit::knots([[H * 0.8, 0.0], [230.0, 70.0], [330.0, 170.0], [420.0, 188.0], [510.0, 150.0], [640.0, 44.0], [760.0, 0.0]], s);
	let done = |p| {
		if p.y < 780.0 && p.y > 344.0 && p.x > 626.0 + 12.0 * (p.y / 17.0).sin() { return 0.0; }
		1.06 - 1.12 * kit::ramp(p.y + 0.35 * (p.x - 600.0), 1040.0, 1300.0)
	};
	let stare = |s, a, w| {
		if s < H { 0.25 } else if s < 640.0 { 0.40 } else if (s / 90.0) % 1.0 < 0.4 { 0.95 } else { 0.5 }
	};
	let b = serpents::serpent(c, way, |u| slim.call(u * len) + flare.call(u * len), #{ mark: stare, head: H, rows: 43, pitch: 1.3, longest: 21.0, tint: kit::wash_umber(), finish: done });
	// one of the two eyes on the back of it, painted over the scales
	let e = kit::at(b, 424.0).p + vec2(-104, 0);
	let lid = |k, up| new_curve([e + vec2(-84, 14) * k, e + vec2(-44, -26 * up) * k, e + vec2(4, -46 * up) * k, e + vec2(48, -30 * up) * k, e + vec2(82, -8) * k]);
	let almond = kit::blob([e + vec2(-78, 14), e + vec2(-44, -24), e + vec2(2, -42), e + vec2(46, -28), e + vec2(76, -8), e + vec2(44, 24), e + vec2(0, 40), e + vec2(-42, 34)]);
	let halo = almond.copy().offset(17.0);
	c.add(halo.flood(#{ color: "rgba(30, 17, 11, 0.86)" }, #{ ragged: 3.0 }));
	let gaze = new_canvas().add(almond.flood(#{ color: "#dcc48c" }));
	gaze.add(almond.hatch(4.0, #{ angle: 0.3, roughness: 5.0 }), kit::hair(ink, 0.5));
	let iris = new_circle(e + vec2(12, 2), 33.0);
	gaze.add(iris.copy().intersect(almond).flood(#{ color: "#a8702a" }));
	let ray = new_path();
	for i in 0..44 { let a = i * 0.143; ray.append(new_line(e + vec2(12, 2) + kit::dir(a) * 32.0, e + vec2(12, 2) + kit::dir(a) * random_range(15.0, 24.0))); }
	gaze.add(ray, kit::fine(ink, 0.7)).add(iris, kit::sketch(ink, 0.9));
	gaze.add(new_ellipse(e + vec2(12, 2), 14.0, 15.0).flood(#{ color: ink }));
	gaze.add(new_ellipse(e + vec2(4, -9), 6.0, 4.0, #{ angle: -0.5 }).flood(#{ color: "#f6ecd2" }));
	c.add(gaze, #{ covers: almond });
	c.add(lid.call(1.0, 1.0), kit::sketch(ink, 1.8)).add(lid.call(1.22, 1.15), kit::sketch(ink, 0.7));
	// the hide left off the other half
	let side = [];
	for j in 0..=60 { let q = kit::at(b, 176.0 + 560.0 * j / 60.0); side.push(q.p + q.n * (q.w - 2.0)); }
	for j in 0..=60 { let q = kit::at(b, 736.0 - 560.0 * j / 60.0); side.push(q.p + q.n * (6.0 + 5.0 * (j * 1.7).sin() + kit::jit(3.0))); }
	let open = new_polyline(side, #{ closed: true });
	let raw = new_canvas().add(kit::wash(open, "rgba(196, 116, 84, 0.40)", #{}));
	raw.add(open.hatch(|p| 4.0 + 0.03 * (p.x - 600.0).abs(), #{ angle: 0.16, roughness: 6.0 }), kit::hair(ink, 0.5));
	raw.add(open, kit::sketch(ink, 1.0));
	c.add(raw, #{ covers: open });
	bones::cage(c, b, #{ from: 184.0 / len, to: 742.0 / len, step: 17.0, sides: [1], sweep: 0.26, spread: 1.35, bone: |u| 11.0 });
	serpents::crown(c, b, H, #{ horns: 0.0, iris: "#a8441c" });
	book::day(c, "October 21. the hooded one, from behind", vec2(76, 74));
	book::scrawl(c, "she has eyes painted on the back of her neck", vec2(74, 200), 260, 30.0, -0.02);
	book::scrawl(c, "waited till she turned away, to be safe. the painted ones followed the pencil", vec2(74, 640), 270, 25.0, 0.02);
	book::scrawl(c, "one of them has just shut", vec2(80, 850), 290, 32.0, -0.03, #{ color: kit::blood() });
	book::scrawl(c, "hide off this side, so I can see how it's done. she lifts her ribs, all at once, like opening an umbrella", vec2(880, 190), 260, 25.0, 0.025);
	book::arrow(c, [vec2(930, 372), vec2(890, 440), vec2(806, 478)], #{});
	book::scrawl(c, "a neck, the rest of the time", vec2(890, 710), 240, 23.0, -0.03);
	// the umbrella, shut and opening
	for (g, i) in [[0.10, 0.0], [0.55, 0.0], [1.0, 0.0]] {
		let p = vec2(908 + i * 88, 800);
		for m in [1, -1] {
			c.add(new_curve([p, p + vec2(m * (8 + 30 * g[0]), 26), p + vec2(m * (7 + 22 * g[0]), 62), p + vec2(m * 6, 104)]), kit::quick(ink, 1.2));
			for z in 0..5 { let y = 22 + z * 14; c.add(new_line(p + vec2(0, y - 4 * g[0]), p + vec2(m * (6 + 28 * g[0] * (1.0 - 0.12 * (z - 1).abs())), y + 6 - 6 * g[0])), kit::quick(ink, 0.6)); }
		}
		c.add(new_line(p, p + vec2(0, 104)), kit::quick(ink, 0.7));
		c.add(kit::black(new_ellipse(p + vec2(0, -9), 8, 12), ink));
	}
	book::scrawl(c, "ran out of evening", vec2(76, 1190), 210, 23.0, -0.05, #{ pencil: true });
	book::scrawl(c, "spits. both eyes, three paces. washed them in milk. most of this page was drawn from memory", vec2(90, 1390), 520, 27.0, 0.0);
	book::swatch(c, vec2(760, 1440), "rgba(64, 138, 98, 0.75)", 22.0);
	for i in 0..16 { c.add(new_circle(vec2(790 + i * 14 + kit::jit(16.0), 1430 - i * 3 + kit::jit(20.0)), random_range(1.4, 6.0)).flood(#{ color: "rgba(64, 138, 98, 0.62)" }, #{ texture: "wash" })); }
	book::bind(s, c)
}

// ---- the hand ----

// A bone with a knuckle at each end.
fn knuckled(c, a, b, w, fin) {
	let m = (a + b) * 0.5 + vec2(kit::jit(2.0), 0);
	kit::lay(c, kit::body([a, m, b], |u| w * (0.52 + 0.48 * ((2.0 * u - 1.0).abs() ** 2.6)) * (1.0 - 0.75 * kit::ramp((u - 0.5).abs(), 0.46, 0.50)), 2.0), #{ gap: 2.6, tint: ["rgba(240, 226, 190, 0.95)", kit::wash_bone()], rim: 1.0, finish: fin });
}

fn own_hand() {
	seed(1010);
	let s = book::leaf("the_hand", 110, #{ gutter: "right", stains: 5, wet: new_ellipse(vec2(1010, 1500), 230, 130) });
	let c = new_canvas();
	let ink = kit::ink();
	let v = kit::venom();
	let done = |p| 1.10 - 1.1 * kit::ramp(p.distance(vec2(590, 940)), 480.0, 800.0);
	// my left, flat on the table: each finger's knuckle, two joints and tip
	let rays = [
		[[486, 648], [440, 510], [414, 424], [398, 356], 31.0],
		[[552, 616], [534, 440], [526, 326], [522, 244], 34.0],
		[[622, 612], [632, 420], [638, 296], [642, 206], 35.0],
		[[690, 638], [730, 466], [754, 356], [772, 276], 34.0],
		[[742, 836], [850, 742], [918, 664], [964, 604], 37.0],
	];
	let flesh = ();
	let palm = kit::blob([vec2(500, 1070), vec2(486, 960), vec2(452, 830), vec2(446, 700), vec2(480, 620), vec2(560, 584), vec2(640, 580), vec2(716, 610), vec2(736, 720), vec2(764, 800), vec2(752, 900), vec2(704, 980), vec2(696, 1070), vec2(600, 1090)]);
	flesh = palm.copy();
	for r in rays {
		let w = r[4];
		let f = kit::body([vec2(r[0][0], r[0][1]), vec2(r[1][0], r[1][1]), vec2(r[2][0], r[2][1]), vec2(r[3][0], r[3][1])], |u| w * (1.06 - 0.16 * u + 0.06 * (u * 12.0).sin()) * max(0.30, (1.0 - (kit::clamp((u - 0.915) / 0.085, 0.0, 1.0)) ** 2.0) ** 0.5), 3.0);
		flesh = flesh.union(kit::outline(f));
	}
	let arm = kit::body([vec2(598, 1030), vec2(596, 1180), vec2(590, 1380), vec2(580, 1640)], |u| 98.0 + 42.0 * kit::ramp(u, 0.0, 0.8), 6.0);
	flesh = flesh.union(kit::outline(arm));
	c.add(kit::wash(flesh, "rgba(206, 150, 112, 0.30)", #{ ragged: 5.0 }));
	c.add(flesh, kit::lead(1.8));
	let shade = flesh.copy().subtract(flesh.translated(vec2(-15, -9)));
	c.add(shade.hatch(3.4, #{ angle: 0.75, roughness: 7.0 }), kit::fine(ink, 0.6));
	c.add(flesh, kit::sketch(ink, 0.72));
	c.add(flesh.facing(vec2(0.6, 0.75), #{ spread: 1.0 }), kit::sketch(ink, 0.8));
	// the arm's two bones, and what's wound about them
	knuckled(c, vec2(548, 1110), vec2(520, 1660), 30.0, ());
	knuckled(c, vec2(650, 1110), vec2(660, 1660), 34.0, ());
	let ways = [];
	for m in [1, -1] {
		ways.push(new_curve([vec2(600 + m * 74, 1064), vec2(599 + m * 80, 1100), vec2(598 + m * 82, 1150), vec2(598 + m * 52, 1200), vec2(596 - m * 30, 1236), vec2(594 - m * 82, 1290), vec2(592 - m * 34, 1346), vec2(590 + m * 36, 1380), vec2(588 + m * 90, 1440), vec2(586 + m * 36, 1500), vec2(584 - m * 40, 1536), vec2(580 - m * 92, 1600), vec2(576 - m * 60, 1680)]));
	}
	let H = 84.0;
	let over = kit::body(ways[0], serpents::girth(ways[0].length(), H, 30.0, 36.0), 3.0);
	let green = "rgba(64, 138, 98, 0.62)";
	let a = serpents::serpent(c, ways[0], serpents::girth(ways[0].length(), H, 30.0, 36.0), #{ mark: serpents::diamonds(52.0), head: H, tint: green, rows: 17 });
	serpents::crown(c, a, H, #{ horns: 0.0 });
	let lid = serpents::slice(over, 0.40, 0.62, 1.0);
	let z = serpents::serpent(c, ways[1], serpents::girth(ways[1].length(), H, 30.0, 36.0), #{ mark: serpents::bands(44.0), head: H, tint: green, rows: 17, over: lid });
	serpents::crown(c, z, H, #{ horns: 0.0, iris: "#8e2416" });
	// fingers
	let tree = new_path();
	for (r, i) in rays {
		let p = r.extract(0, 4).map(|q| vec2(q[0], q[1]));
		let root = [vec2(546, 900), vec2(572, 876), vec2(610, 872), vec2(646, 886), vec2(668, 926)][i];
		if i < 4 { knuckled(c, root, p[0] + (root - p[0]) * 0.03, 21.0, done); } else { knuckled(c, root, p[0], 22.0, done); }
		for j in 0..(if i == 4 { 2 } else { 3 }) {
			let far = if i == 4 && j == 1 { p[3] + (p[2] - p[3]) * 0.4 } else if j == 2 { p[3] + (p[2] - p[3]) * 0.30 } else { p[j + 1] };
			knuckled(c, p[j] + (far - p[j]) * 0.05, p[j] + (far - p[j]) * 0.95, r[4] * [0.56, 0.48, 0.40][j], done);
		}
		// a nail, and the creases at each joint
		let t = (p[3] - p[2]).normalized();
		c.add(new_ellipse(p[3] - t * 27.0, 21.0, r[4] * 0.46, #{ angle: t.angle() }), kit::sketch(ink, 0.55));
		for j in [1, 2] { for z in [-5, 3] {
			let n = vec2(t.y, -t.x);
			let q = p[j] + t * z;
			c.add(new_curve([q - n * (r[4] * 0.7), q + t * 4.0, q + n * (r[4] * 0.7)]), kit::quick(ink, 0.5));
		} }
		let off = vec2(12, 5);
		let wob = |q| q + vec2(kit::jit(6.0), kit::jit(6.0));
		let trunk = new_curve([vec2(600, 1010), wob.call(root + off), wob.call((root + p[0]) * 0.5 + off * 1.5), wob.call(p[0] + off * 1.5), wob.call((p[0] + p[1]) * 0.5 + off * 0.4), wob.call(p[1] + off * 1.2), wob.call((p[1] + p[2]) * 0.5 + off * 0.3), wob.call(p[2] + off * 0.9), p[3] + vec2(2, 16)]);
		tree.append(new_tube(trunk, |u| 6.0 * (1.0 - 0.70 * u)));
		for j in 0..9 {
			let q = trunk.point_at(trunk.length() * (0.16 + j * 0.09));
			let w = kit::dir(q.angle + (if j % 2 == 0 { 0.7 } else { -0.7 }));
			let l = random_range(20.0, 44.0) * (if i == 4 { 0.8 } else { 1.0 });
			tree.append(new_tube(new_curve([q.position, q.position + w * (l * 0.5) + kit::dir(q.angle) * 6.0, q.position + w * (l * 0.7) + kit::dir(q.angle) * l]), |u| 3.2 * (1.0 - 0.75 * u)));
		}
	}
	c.add(tree.flood(#{ color: "rgba(52, 134, 92, 0.80)" }, #{ fill_rule: "nonzero", ragged: 0.8 }));
	// the eight small bones of the wrist
	let nest = [
		#{ at: [46, -128], a: [-70, -72, -78, -84, -86, -88, -90], k: 1.16 },
		#{ at: [62, -98], a: [-52, -54, -62, -74, -80, -84, -88], k: 1.02 },
		#{ at: [64, -62], a: [18, 24, 64, 84, 92, 94, 96], k: 0.72 },
		#{ at: [50, -30], a: [40, 48, 78, 90, 96, 98, 100], k: 0.84 },
	];
	let web = new_canvas();
	spiders::gravewife(web, vec2(604, 1000), 0.50, #{ stance: nest, gap: 2.6, lean: [[2, -5, 4, -2], [-3, 4, -5, 3]] });
	c.add(web);
	for x in [704, 730] { c.add(new_circle(vec2(x - 20, 1004 + (x - 704) * 0.4), 4.8).flood(#{ color: "#3a120c" })).add(new_circle(vec2(x - 20, 1004 + (x - 704) * 0.4), 9.5), kit::quick(kit::blood(), 1.0)); }
	let sh = 1.9;
	book::scrawl(c, "November. I do not know the day", vec2(76, 84), 330, 28.0, 0.03, #{ shake: sh });
	book::scrawl(c, "drawn with the wrong hand. the other is busy", vec2(76, 200), 250, 28.0, -0.04, #{ shake: sh });
	book::scrawl(c, "held it up to the lamp", vec2(900, 160), 220, 27.0, 0.05, #{ shake: sh });
	book::scrawl(c, "there are eight small bones in the wrist. there have always been eight", vec2(76, 900), 280, 29.0, -0.02, #{ shake: sh });
	book::arrow(c, [vec2(346, 960), vec2(420, 990), vec2(500, 985)], #{});
	book::scrawl(c, "it does not hurt. they are very careful", vec2(850, 960), 280, 29.0, 0.03, #{ shake: sh });
	book::scrawl(c, "I have tinted the venom green, wherever I found it.", vec2(850, 1190), 270, 31.0, -0.02, #{ color: v, shake: sh });
	book::scrawl(c, "she would like the pencil now", vec2(110, 1390), 310, 40.0, -0.05, #{ color: kit::blood(), shake: sh, heavy: 0.85 });
	book::blot(c, vec2(330, 1260), 9.0, ink);
	book::bind(s, c)
}

journal_entry.add(frontispiece());
journal_entry.add(gravewife());
journal_entry.add(opened());
journal_entry.add(face());
journal_entry.add(old_king());
journal_entry.add(bite());
journal_entry.add(bones_page());
journal_entry.add(eaten());
journal_entry.add(hooded());
journal_entry.add(own_hand());
