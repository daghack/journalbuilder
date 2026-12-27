import "lib/venom_first_kit" as kit;
import "lib/venom_first_book" as book;
import "lib/venom_first_bones" as bones;
import "lib/venom_first_spiders" as spiders;
import "lib/venom_first_serpents" as serpents;

// ---- the frontispiece: a physician's staff ----

fn frontispiece() {
	seed(101);
	let s = book::sheet("frontispiece", 11);
	let c = new_canvas();
	book::construction(c, vec2(600, 620), [300, 308, 520], 40, 1420);
	// the staff
	bones::backbone(c, vec2(600, 600), vec2(600, 1332), 17, 34.0, #{});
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
		let b = serpents::serpent(c, ways[k], serpents::girth(ways[k].length(), H, 43.0, 31.0), #{ mark: mark, head: H, over: over, z: |u| 0.0, roll: |u| 0.0, tint: if k == 0 { kit::wash_ochre() } else { kit::wash_umber() } });
		serpents::crown(c, b, H, #{ horns: if k == 0 { 0.62 } else { 0.0 }, set: [3, 1], iris: if k == 0 { "#b88a2e" } else { "#8e2416" } });
	}
	// and for its wings, a spider
	let wings = [
		#{ at: [46, -128], a: [-60, -62, -66, -42, -8, 26, 48], k: 1.06 },
		#{ at: [62, -98], a: [-34, -34, -44, -18, 14, 42, 62], k: 1.10 },
		#{ at: [64, -62], a: [-14, -16, -26, 0, 30, 54, 72], k: 1.0 },
		#{ at: [50, -30], a: [6, 8, 0, 26, 52, 72, 86], k: 0.98 },
	];
	spiders::gravewife(c, vec2(600, 430), 0.94, #{ stance: wings, order: [0, 1, 2, 3], lean: [[2, -3, 2, 0], [-2, 2, -3, 2]] });
	book::centred(c, "The Venom Physic", vec2(600, 1452), book::black_letter(96.0, kit::ink()));
	book::centred(c, "an anatomy of spiders and serpents, taken from the living", vec2(600, 1524), book::small(29.0));
	book::flourish(c, vec2(600, 1556), 210, kit::blood());
	book::bind(s, c)
}

// ---- the gravewife, whole ----

fn gravewife() {
	seed(202);
	let s = book::sheet("gravewife", 22, #{ gutter: "right" });
	let c = new_canvas();
	let at = vec2(604, 826);
	book::construction(c, at, [336, 560, 568], 330, 1400);
	spiders::gravewife(c, at, 1.22, #{});
	book::centred(c, "The Gravewife", vec2(604, 128), book::black_letter(62.0, kit::ink()));
	book::centred(c, "from above, as large as she lives", vec2(604, 184), book::small(23.0));
	book::note(c, "She lies over my two hands like a glove, and is warm.", vec2(498, 244), 250, book::hand(24.0));
	let y = book::note(c, "I had her out of an open grave the morning of a funeral. Every grave has one, says the sexton. He digs them all a hand too deep, for her.", vec2(420, 1256), 400, book::hand(24.0));
	book::note(c, "Her face is not hers. Each time she sheds her skin it is the face of whoever she was last buried with. I knew this one.", vec2(420, y + 14), 400, book::hand_in(24.0, kit::blood()));
	// what's what
	book::name(c, "fang", vec2(582, 536), vec2(490, 500), #{});
	book::name(c, "palp", vec2(700, 470), vec2(772, 430), #{});
	book::name(c, "thigh", vec2(836, 740), vec2(900, 690), #{});
	book::name(c, "knee", vec2(922, 790), vec2(972, 745), #{});
	book::name(c, "shin", vec2(1000, 868), vec2(1046, 822), #{});
	book::name(c, "foot", vec2(1064, 962), vec2(1102, 916), #{});
	book::name(c, "the waist", vec2(600, 822), vec2(330, 868), #{ via: [vec2(520, 838)] });
	book::name(c, "spinners", vec2(632, 1200), vec2(716, 1214), #{});
	claw(c, vec2(158, 1330), 92.0);
	hair_barb(c, vec2(1104, 1292), 66.0);
	book::plate(c, "I", vec2(1096, 1530));
	book::bind(s, c)
}

// A roundel to look closely in: a ring, and its name under it.
fn lens(c, at, r, words) {
	let ring = new_circle(at, r);
	c.add(ring, kit::even(kit::ink(), 1.5), #{ covers: true }).add(new_circle(at, r + 5.0), kit::even(kit::ink(), 0.45));
	book::centred(c, words, at + vec2(0, r + 28), book::small(20.0));
	ring
}
// Her foot's claws, close to.
fn claw(c, at, r) {
	let ring = lens(c, at, r, "the claws of a foot");
	let d = new_canvas();
	let toe = kit::body([at + vec2(-r * 1.3, -r * 0.62), at + vec2(-r * 0.6, -r * 0.42), at + vec2(-r * 0.02, -r * 0.08)], |u| r * (0.36 - 0.10 * u), 2.0);
	for (g, i) in [[-0.10, 0.72, 0.0], [0.30, 0.30, -0.35], [0.12, 0.62, 0.18]] {
		let root = at + vec2(r * (-0.12 + g[0] * 0.3), r * (-0.10 + 0.10 * i));
		let hook = kit::body([root, root + vec2(r * 0.40, r * 0.02 + r * g[0]), root + vec2(r * 0.66, r * 0.34 + r * g[0]), root + vec2(r * 0.46, r * 0.72 + r * g[0] * 0.6)], |u| r * 0.135 * (1.0 - u) ** 0.7 + 0.4, 1.5);
		// a comb of teeth along the inside of each
		for j in 0..9 {
			let q = kit::at(hook, hook.len * (0.12 + j * 0.062));
			let tooth = kit::body([q.p - q.n * (q.w * 0.8), q.p - q.n * (q.w + r * 0.15 * (1.0 - j * 0.07)) + q.t * (r * 0.07)], |u| r * 0.022 * (1.0 - u) + 0.25, 1.0);
			d.add(kit::black(kit::outline(tooth), kit::ink()));
		}
		kit::lay(d, hook, #{ gap: 2.0, extra: |s, v, p| 0.10 + 0.3 * s / hook.len, tint: kit::wash_umber() });
	}
	kit::lay(d, toe, #{ gap: 2.4, tint: kit::wash_umber() });
	d.add(kit::fur(toe, 900, #{ length: 24.0, extra: |s, v, p| 0.2 }), kit::fine(kit::ink(), 0.5));
	d.keep_bare(outside(at, r), #{ reach: 0.5 });
	c.add(d);
}
// All that's not in a circle, near it.
fn outside(at, r) { new_rectangle(at, r * 5.0, r * 5.0).append(new_circle(at, r)) }
// One of the hairs she throws, barbed.
fn hair_barb(c, at, r) {
	lens(c, at, r, "a hair, barbed");
	let d = new_canvas();
	for g in [[-0.42, 0.95, -0.15, -1.1, 0.052], [0.1, 1.1, 0.34, -0.72, 0.075], [0.62, 1.0, 0.55, -0.9, 0.04]] {
		let shaft = kit::body([at + vec2(g[0], g[1]) * r, at + vec2((g[0] + g[2]) / 2.0 + 0.08, (g[1] + g[3]) / 2.0) * r, at + vec2(g[2], g[3]) * r], |u| r * g[4] * (1.0 - 0.8 * u) + 0.4, 2.0);
		let n = 13;
		for j in 0..n {
			let q = kit::at(shaft, shaft.len * (j + 0.5) / n);
			for m in [1, -1] {
				let root = q.p + q.n * (m * q.w * 0.6);
				let barb = kit::body([root, root + q.n * (m * r * 0.10) - q.t * (r * 0.03), root + q.n * (m * r * 0.17) - q.t * (r * 0.24)], |u| r * 0.026 * (1.0 - u) + 0.2, 1.0);
				d.add(kit::black(kit::outline(barb), kit::ink()));
			}
		}
		kit::lay(d, shaft, #{ gap: 2.0, tint: kit::wash_umber() });
	}
	d.keep_bare(outside(at, r), #{ reach: 0.5 });
	c.add(d);
}

// ---- the gravewife, opened ----

// A round thing: an egg, a lobe, a bead.
fn ball(c, at, rx, ry, a, o) {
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
	let s = book::sheet("gravewife_opened", 33);
	let c = new_canvas();
	let ink = kit::ink();
	let at = vec2(600, 636);
	let k = 1.68;
	book::construction(c, at, [410], 130, 1360);
	spiders::gravewife(c, at, k, #{ abdomen: false, cut: true, gap: 3.4 });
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
		d.add(shape, kit::firm(ink, 0.8));
		d.add(new_curve(free), kit::firm(ink, 1.7));
		c.add(d, #{ covers: shape });
		for i in [0, 2, 4, 6, 8] { pin(c, free[i] - vec2(side * 9.0, 0), -PI() / 2.0 + side * (1.0 - 0.16 * i) + 0.0, 40.0); }
	}
	let hole = kit::outline(hull);
	c.add(new_canvas().add(kit::black(hole, "#1b100b")), #{ covers: hole });
	guts(c, P, k);
	c.add(hole, kit::firm(ink, 1.6));

	// ---- the head: a window in the shield
	let win = kit::blob([P.call(-20, -170), P.call(20, -170), P.call(34, -138), P.call(40, -104), P.call(52, -70), P.call(38, -34), P.call(0, -20), P.call(-38, -34), P.call(-52, -70), P.call(-40, -104), P.call(-34, -138)]);
	c.add(new_canvas().add(kit::black(win, "#1b100b")), #{ covers: win });
	head_guts(c, P, k);
	c.add(win, kit::firm(ink, 1.5));
	c.add(win.copy().offset(4.0), kit::even(ink, 0.5));

	// ---- what they are
	let R = 1006.0;
	let L = 194.0;
	let v = kit::venom();
	book::name(c, "the venom, in two sacs", P.call(26, -128), vec2(900, 208), #{ color: v, size: 25.0, halo: true, via: [vec2(760, 208)] });
	book::name(c, "its ducts, down to the fangs", P.call(-19, -205), vec2(410, 172), #{ color: v, size: 25.0, halo: true, via: [vec2(520, 172)] });
	book::name(c, "the brain", P.call(-10, -92), vec2(250, 330), #{ halo: true, via: [vec2(400, 330)] });
	book::name(c, "the sucking stomach", P.call(8, -54), vec2(966, 420), #{ halo: true, via: [vec2(800, 420)] });
	book::name(c, "her heart", P.call(4, 24), vec2(946, 618), #{ halo: true, via: [vec2(800, 618)] });
	book::name(c, "book lungs", P.call(-58, 52), vec2(228, 618), #{ halo: true, via: [vec2(360, 618)] });
	book::name(c, "liver", P.call(88, 200), vec2(972, 1130), #{ halo: true, via: [vec2(900, 1130)] });
	book::name(c, "eggs", P.call(-52, 196), vec2(232, 1130), #{ halo: true, via: [vec2(300, 1130)] });
	book::name(c, "silk", P.call(30, 262), vec2(800, 1214), #{ halo: true, via: [vec2(740, 1214)] });
	book::centred(c, "The Gravewife, opened", vec2(600, 92), book::black_letter(54.0, ink));
	book::note(c, "Her heart is a long red thread, and went on beating under my lamp for an hour after I had drawn it.", vec2(92, 1290), 360, book::hand(25.0));
	book::note(c, "I counted eighty eggs. Every egg has a face on it already. I do not know any of them yet.", vec2(770, 1290), 350, book::hand_in(25.0, kit::blood()));
	book::centred(c, "I have tinted the venom green, wherever I found it.", vec2(600, 1520), book::small_in(27.0, v));
	book::plate(c, "II", vec2(1110, 1530));
	book::bind(s, c)
}

// What's in the belly. P puts a place on her on the page, k her size.
fn guts(c, P, k) {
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
		ball(c, P.call(q[0], q[1]), q[2] * k, q[2] * k * random_range(0.72, 0.95), random_range(0.0, 3.0), #{ tint: ["rgba(150, 96, 40, 0.55)"], extra: |s, v, p| deep, gap: 2.2 });
	}
	// the lungs: leaves of a book, breathing
	for m in [1, -1] {
		for i in 0..13 {
			let y = 30.0 + i * 3.3;
			let leaf = kit::body([P.call(m * 22, y + 7), P.call(m * 52, y - 3 + i * 0.7), P.call(m * (86 - (i - 6).abs() * 1.4), y + 13)], |u| k * 4.4 * (PI() * (0.10 + 0.86 * u)).sin(), 2.5);
			kit::lay(c, leaf, #{ gap: 2.2, pen: 0.4, rim: 0.7, tint: ["rgba(226, 208, 176, 0.9)", "rgba(142, 60, 48, 0.42)"] });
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
		kit::lay(c, tube, #{ gap: 2.0, pen: 0.4, rim: 0.7, tint: ["#e8dcc0"], covers: true });
		ball(c, P.call(g[0], g[1]), g[3] * k, g[2] * k, 1.2 + g[0] * 0.006, #{ tint: ["#e6d8b8", "rgba(120, 140, 150, 0.25)"], gap: 2.2 });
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
	let s = book::sheet("gravewife_face", 44, #{ gutter: "right" });
	let c = new_canvas();
	let night = "#170e0a";
	let lit = kit::bare();
	let plate = new_rectangle(vec2(600, 700), 1048, 1236);
	c.add(plate.flood(#{ color: night }, #{ ragged: 1.6 }));
	let d = new_canvas();
	let X = 600.0;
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
			kit::lay_lit(d, j, far + #{ lines: false, extra: |s, v, p| _dim + 0.25 * kit::ramp(p.y, 700.0, 1250.0), fur: 4200, length: 34.0, w: 0.9, lay: 0.9, edge: 0.22 });
		}
	}
	// the palps, close in
	for m in [1, -1] {
		let j = kit::body([P.call(214 * m, 700), P.call(306 * m, 760), P.call(338 * m, 920), P.call(296 * m, 1120), P.call(280 * m, 1250)], |u| 56.0 * (0.95 + 0.14 * (u * 12.0).sin()) * (1.0 - 0.15 * u), 4.0);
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
	c.add(plate.copy().offset(7.0, #{ join: "miter" }), kit::even(kit::ink(), 0.8));
	book::centred(c, "Her face, by one candle", vec2(600, 1378), book::black_letter(46.0, kit::ink()));
	book::note(c, "She held quite still for this. I believe she was drawing me.", vec2(322, 1442), 600, book::hand(27.0));
	book::plate(c, "III", vec2(1100, 1530));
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

// ---- the old king, whole ----

fn old_king() {
	seed(505);
	let s = book::sheet("old_king", 55);
	let c = new_canvas();
	let ink = kit::ink();
	let at = vec2(600, 742);
	// a knot he ties himself in: three times round, eight lobes, over and
	// under by turns
	let p = 3.0;
	let q = 8.0;
	let R = 292.0;
	let e = 0.40;
	let t0 = p * PI() / q;
	let turn = PI() / 2.0 + 2.35 - t0;
	let spin = |t, r| at + vec2((t + turn).cos() * r * 1.05, (t + turn).sin() * r * 1.02);
	let pts = [spin.call(t0 - 2.35 + PI(), 104.0), spin.call(t0 - 2.35 + PI(), 34.0), spin.call(t0 - 2.35, 46.0), spin.call(t0 - 1.60, 88.0), spin.call(t0 - 0.80, 128.0)];
	let end = 2.0 * PI() * p - 2.0 * PI() * p / q + t0 * 2.0 - 0.0;
	let n = 150;
	let t1 = t0 + 2.0 * PI() * p - p * PI() / q;
	for i in 0..=n {
		let t = t0 + (t1 - t0) * i / n;
		pts.push(spin.call(t, R * (1.0 + e * (q * t / p).cos())));
	}
	for g in [[0.26, 432.0], [0.55, 452.0], [0.86, 470.0], [1.16, 492.0], [1.42, 520.0], [1.64, 560.0]] { pts.push(spin.call(t1 + g[0], g[1])); }
	let way = new_curve(pts);
	let len = way.length();
	let H = 172.0;
	let lead = new_curve(pts.extract(0, 6)).length() / len;
	let span = 1.0 - lead;
	let _q = q;
	let _p = p;
	let z = |u| {
		if u < lead { return 3.0; }
		let k = (u - lead) / (1.0 - lead);
		// where it's got to round the knot
		if k > 0.93 { return -2.0; }
		0.0
	};
	// how high it lies follows the knot's own angle, measured along it
	let marks = [];
	let b0 = kit::body(way, |u| 1.0, 6.0);
	let highs = [];
	for i in 0..=400 {
		let g = kit::at(b0, len * i / 400.0).p - at;
		highs.push(vec2(g.x / 1.05, g.y / 1.02).length() / R);
	}
	let high = |u| {
		if u < lead * 0.9 { return 3.0; }
		let i = min(399, (u * 400.0).to_int());
		let r = highs[i];
		let r2 = highs[i + 1];
		// going out it's over, coming in it's under
		(if r2 > r { 1.0 } else { -1.0 }) * (1.0 - ((r - 1.0) / e) * ((r - 1.0) / e)).abs() ** 0.5
	};
	book::construction(c, at, [R * (1.0 - e), R, R * (1.0 + e) + 46.0], 250, 1240);
	let wide = serpents::girth(len, H, 66.0, 38.0);
	let b = serpents::serpent(c, way, |u| if u > 0.80 { max(wide.call(u), 4.0) } else { wide.call(u) }, #{ mark: serpents::diamonds(116.0), head: H, z: high, tint: kit::wash_ochre(), rows: 23, roll: |u| 0.16 * (u * 60.0).sin() });
	serpents::crown(c, b, H, #{ horns: 1.05 });
	// the rings on his tail
	for i in 0..11 {
		let g = kit::at(b, len * (0.948 + i * 0.0046));
		let r = g.w + 5.2;
		let a = g.t.angle();
		let band = new_ellipse(g.p, 4.6, r + 2.6, #{ angle: a });
		let gold = ["#c99a3a", "#b7832c", "#d4ad55", "#a9a190"][i % 4];
		c.add(new_canvas().add(band.flood(#{ color: gold }, #{ texture: "leaf", wear: 0.1 })).add(band, kit::even(ink, 0.8)), #{ covers: band });
		c.add(new_curve([g.p - g.n * (r * 0.8) + g.t * 1.6, g.p + g.t * 2.6, g.p + g.n * (r * 0.8) + g.t * 1.6]), kit::even(ink, 0.5));
		if i % 3 == 1 {
			let j = g.p + g.n * (r + 4.0);
			let stone = new_polygon(j, 5.6, 6);
			c.add(new_canvas().add(stone.flood(#{ color: ["#7c1f18", "#2f6b52", "#2b3f66"][(i / 3) % 3] })).add(stone, kit::even(ink, 0.7)), #{ covers: stone });
		}
	}
	book::centred(c, "The Old King", vec2(600, 122), book::black_letter(76.0, ink));
	book::centred(c, "crowned adder of the salt mines, fourteen feet and some", vec2(600, 186), book::small(24.0));
	let y = book::note(c, "He knots himself to sleep, and is never the same knot twice. I sat up nine nights with him to get this one.", vec2(84, 1330), 400, book::hand(26.0));
	book::note(c, "Eleven rings on his tail. I tried one. He opened an eye, and I put it back.", vec2(748, 1376), 370, book::hand_in(26.0, kit::blood()));
	book::plate(c, "IV", vec2(600, 1540));
	book::bind(s, c)
}

journal_entry.add(frontispiece());
journal_entry.add(gravewife());
journal_entry.add(opened());
journal_entry.add(face());
journal_entry.add(old_king());
