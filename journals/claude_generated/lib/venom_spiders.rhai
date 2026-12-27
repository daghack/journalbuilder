// The Venom Physic: its spiders. A leg is seven bodies end to end, as a
// spider's is: hip, ring, thigh, knee, shin, foot and toe.
// import "lib/venom_spiders" as spiders;

import "lib/venom_kit" as kit;

// Where a leg's joints fall: from `at`, `angles` (seven, one a segment) and
// `lengths`, all times `k`.
fn joints(at, angles, lengths, k) {
	let out = [at];
	let p = at;
	for i in 0..angles.len() {
		p += kit::dir(angles[i]) * (lengths[i] * k);
		out.push(p);
	}
	out
}
fn lengths() { [30.0, 13.0, 150.0, 56.0, 128.0, 128.0, 66.0] }

// A leg through its joints (eight points), `w` its thigh's half width,
// drawn onto c from its toe in to its hip. o: hair (1), bands (true),
// spines (10), gap, bow (0.05: how far each segment bends), tint.
fn leg(c, js, w, o) {
	let o = #{ hair: 1.0, bands: true, spines: 9, gap: 3.0, bow: 0.05, tint: (), ink: kit::ink(), claws: true, dark: 0.10, cut: false, finish: () } + o;
	let fin = o.finish;
	let fat = [1.08, 0.95, 1.06, 0.92, 0.80, 0.55, 0.38];
	let i = if o.cut { 2 } else { 6 };
	let ink = o.ink;
	if o.cut { js[3] = js[2] + (js[3] - js[2]) * 0.62; }
	while i >= 0 {
		let a = js[i];
		let b = js[i + 1];
		let d = b - a;
		let l = d.length();
		let out = vec2(d.y, -d.x) / l;
		let side = if i > 0 { let e = a - js[i - 1]; if e.x * d.y - e.y * d.x > 0.0 { 1.0 } else { -1.0 } } else { 1.0 };
		let _w = w * fat[i];
		let _i = i;
		let width = |u| {
			let swell = if _i == 2 { 0.80 + 0.28 * (PI() * (u ** 0.75)).sin() } else if _i == 3 { 0.80 + 0.26 * u } else if _i == 4 { 0.92 + 0.18 * (PI() * (u ** 0.6)).sin() - 0.12 * u } else if _i > 4 { 1.0 - 0.18 * u } else { 1.0 };
			let foot = 0.62 + 0.38 * kit::ramp(u, 0.0, 0.10);
			let head = 0.66 + 0.34 * kit::ramp(1.0 - u, 0.0, if _i == 6 { 0.3 } else { 0.07 });
			_w * swell * foot * head
		};
		let seg = kit::body([a, a + d * 0.5 + out * (side * o.bow * l), b], width, 3.0);
		let bands = ();
		if o.bands && i >= 2 {
			let _l = seg.len;
			bands = |s, v, p| {
				let u = s / _l;
				let ring = kit::ramp(u, 0.62, 0.74) * (1.0 - kit::ramp(u, 0.90, 0.95));
				let foot = 1.0 - kit::ramp(u, 0.05, 0.14);
				let stripe = 0.30 * (1.0 - kit::ramp((v.abs() - 0.38).abs(), 0.04, 0.16));
				o.dark + 0.75 * ring + 0.40 * foot + stripe * (1.0 - ring)
			};
		} else if o.dark > 0.0 { bands = |s, v, p| o.dark; }
		let done = if fin == () { 1.0 } else { fin.call(seg.find.call(seg.len * 0.5).p) };
		if done < 0.12 {
			// only felt for: a line to each joint and a ring at it
			kit::gesture(c, seg, #{ rings: 38.0, over: 8.0 });
			c.add(new_circle(a, _w * 0.9), kit::lead_once(1.0));
			i -= 1;
			continue;
		}
		// claws first, under the toe
		if i == 6 && o.claws {
			let t = d / l;
			let n = vec2(t.y, -t.x) * side;
			for k in [0.75, -0.35] {
				let root = b - t * 2.0 + n * (k * _w * 0.5);
				let hook = kit::body([root, root + t * (w * 0.75) + n * (k * w * 0.35), root + t * (w * 1.15) - n * (w * 0.42)], |u| w * 0.17 * (1.0 - u) + 0.3, 1.5);
				c.add(kit::black(kit::outline(hook), ink), #{ covers: kit::outline(hook) });
			}
			c.add(kit::fur(kit::body([a + d * 0.7, b + t * (w * 0.25)], |u| _w * 0.8, 2.0), (110 * o.hair).to_int(), #{ length: w * 0.75, lay: 1.4, edge: 0.5, extra: |s, v, p| 0.4 }), kit::fine(ink, 0.42));
		}
		let shape = kit::lay(c, seg, #{ gap: o.gap, extra: bands, tint: o.tint, ink: ink, rim: 0.85, finish: fin });
		// the membrane at the joint, and a groove or two along
		if l > 40.0 {
			c.add(kit::grain(seg, 7, #{ dash: 26.0, levels: [0.35, 0.7, 0.5], finish: fin }), kit::hair(ink, 0.35));
		}
		if o.hair > 0.0 && l > 12.0 {
			let thick = (l * _w * 0.20 * o.hair).to_int();
			c.add(kit::fur(seg, thick, #{ length: w * 0.62, extra: bands, edge: 0.42, lay: 1.1, finish: fin }), kit::fine(ink, 0.40));
			c.add(kit::fur(seg, (l * 0.22 * o.hair).to_int(), #{ length: w * 1.25, edge: 0.85, lay: 0.75, curl: 0.2, finish: fin }), kit::fine(ink, 0.34));
		}
		if o.cut && i == 2 { stump(c, seg, ink); }
		// spines
		if i >= 3 && i <= 5 && o.spines > 0 && done > 0.4 {
			let sp = new_path();
			for k in 0..o.spines {
				let s = seg.len * (0.12 + 0.82 * (k + random()) / o.spines);
				let v = if k % 2 == 0 { 0.92 } else { -0.92 };
				let q = kit::at(seg, s);
				let p = q.p + q.n * (v * q.w);
				let way = (q.t * 0.9 + q.n * v).normalized();
				let ll = w * random_range(0.8, 1.25);
				sp.append(new_path().move_to(p + way * ll + q.t * (ll * 0.2)).quad_to(p + way * (ll * 0.5), p));
			}
			c.add(sp, kit::fine(ink, 1.15));
		}
		i -= 1;
	}
}

// Where a leg's been cut through: the shell's ring, the bundles of muscle
// in it and the nerve between them.
fn stump(c, seg, ink) {
	let q = kit::at(seg, seg.len);
	let r = kit::at(seg, seg.len * 0.8).w * 1.02;
	let a = q.t.angle();
	let face = new_ellipse(q.p, r * 0.52, r, #{ angle: a });
	c.add(new_canvas().add(kit::wash(face, "rgba(160, 58, 40, 0.6)", #{})).add(face, kit::even(ink, 1.2)), #{ covers: face });
	c.add(new_ellipse(q.p, r * 0.42, r * 0.84, #{ angle: a }), kit::even(ink, 0.5));
	for g in [[0.0, -0.50, 0.24], [0.1, 0.46, 0.27], [-0.18, 0.0, 0.18], [0.20, -0.06, 0.15]] {
		let p = q.p + q.t * (g[0] * r) + q.n * (g[1] * r);
		let m = new_ellipse(p, g[2] * r * 0.62, g[2] * r, #{ angle: a });
		c.add(m, kit::even(ink, 0.45)).add(m.hatch(1.8, #{ angle: a + 0.5 }), kit::hair(ink, 0.35));
	}
}

// The eight legs' angles from the waist, in degrees up from level, right
// side; front pair first. Each has where it leaves the carapace too.
fn stance() {
	[
		#{ at: [46, -128], a: [-52, -52, -40, -62, -88, -104, -116], k: 1.04 },
		#{ at: [62, -98], a: [-24, -24, -14, -28, -52, -66, -80], k: 0.97 },
		#{ at: [64, -62], a: [6, 8, 2, 20, 44, 60, 74], k: 0.90 },
		#{ at: [50, -30], a: [38, 40, 30, 50, 76, 88, 100], k: 1.10 },
	]
}

// The gravewife from above, onto c, head up the page, her waist at `at`, k
// her size (1: about 440 long, legs aside). o: legs (true), gap (3), tint,
// abdomen (true), stance (as stance() gives it), lean (how many degrees
// each leg is off it, a side at a time), order (which pair's drawn first),
// cut (false: her legs cut short, the stumps showing).
fn gravewife(c, at, k, o) {
	let o = #{ legs: true, gap: 3.0, stance: stance(), lean: [[4, -8, 5, -4], [-6, 3, -9, 7]], tint: kit::wash_umber(), abdomen: true, order: [3, 2, 1, 0], cut: false, finish: () } + o;
	let fin = o.finish;
	let ink = kit::ink();
	let _at = at;
	let _k = k;
	let P = |x, y| _at + vec2(x, y) * _k;
	let w = 18.5 * k;
	let D = PI() / 180.0;
	if o.legs {
		let set = o.stance;
		// living things don't stand square: each side has its own lean
		let lean = o.lean;
		for i in o.order {
			for side in [1, -1] {
				let g = set[i];
				let turn = lean[if side == 1 { 0 } else { 1 }][i];
				let angles = [];
				for (a, j) in g.a {
					let deg = a + turn * (0.4 + j * 0.16) + (if side == 1 { 0 } else { (j % 3 - 1) * 4 });
					angles.push(if side == 1 { deg * D } else { PI() - deg * D });
				}
				let from = P.call(g.at[0] * side, g.at[1]);
				leg(c, joints(from, angles, lengths(), k * g.k), w, #{ gap: o.gap, tint: o.tint, cut: o.cut, finish: fin });
			}
		}
		// palps
		for side in [-1, 1] {
			let angles = [];
			for a in [-70, -72, -58, -82, -100, -112] { angles.push(if side == 1 { a * D } else { PI() - (a - 5) * D }); }
			let js = joints(P.call(27 * side, -150), angles, [16.0, 8.0, 62.0, 30.0, 44.0, 52.0], k);
			let pts = js + [js[6] + kit::dir(angles[5]) * (6.0 * k)];
			leg(c, pts, w * 0.74, #{ gap: o.gap, claws: false, spines: 4, tint: o.tint, cut: o.cut, finish: fin });
		}
	}
	// the jaws, and the fangs folded under showing past them
	for side in [-1, 1] {
		let fang = kit::body([P.call(20 * side, -214), P.call(22 * side, -232), P.call(8 * side, -244)], |u| 6.5 * _k * (1.0 - u) + 0.4, 2.0);
		kit::lay(c, fang, #{ gap: 2.2, extra: |s, v, p| 0.45, rim: 0.8 });
		let jaw = kit::body([P.call(17 * side, -150), P.call(21 * side, -188), P.call(18 * side, -222)], |u| 19.0 * _k * (0.86 + 0.25 * (u * PI()).sin()) * (1.0 - 0.75 * kit::ramp(u, 0.75, 1.0)), 2.5);
		kit::lay(c, jaw, #{ gap: o.gap, extra: |s, v, p| 0.12, finish: fin });
		c.add(kit::fur(jaw, (900 * k).to_int(), #{ length: 15 * k, extra: |s, v, p| 0.25, finish: fin }), kit::fine(ink, 0.42));
	}
	carapace(c, at, k, o.gap, fin);
	if o.abdomen { abdomen(c, at, k, o.gap, fin); }
}

// The shield over her head and chest: eight furrows running in to the pit at
// its middle, and the eyes on their hump.
fn carapace(c, at, k, gap, fin) {
	let ink = kit::ink();
	let _at = at;
	let _k = k;
	let P = |x, y| _at + vec2(x, y) * _k;
	let wide = [6, 40, 58, 71, 76, 75, 68, 56, 45, 41, 38, 30, 6];
	let b = kit::body([P.call(0, -4), P.call(0, -90), P.call(0, -180)], |u| kit::along(wide, u) * _k, 2.5);
	let pit = P.call(0, -72);
	// furrows: darker along eight lines out of the pit
	let furrow = |s, v, p| {
		let d = p - pit;
		let r = d.length() / _k;
		let a = d.angle();
		let deep = 0.0;
		for g in [-0.95, -0.38, 0.22, 0.86] {
			for m in [0, 1] {
				let ga = if m == 0 { g } else { PI() - g };
				let off = a - ga;
				if off > PI() { off -= 2.0 * PI(); }
				if off < -PI() { off += 2.0 * PI(); }
				let across = off.abs() * r;
				if across < 9.0 { deep = max(deep, (1.0 - across / 9.0) * 0.75 * (1.0 - kit::ramp(r, 52.0, 84.0))); }
			}
		}
		// the head stands up from the chest
		let head = (p.y - (P.call(0, -118).y + 0.012 * (p.x - _at.x) * (p.x - _at.x) / _k)).abs() / _k;
		if head < 7.0 && r > 14.0 { deep = max(deep, 0.5 * (1.0 - head / 7.0)); }
		if r < 9.0 { deep = 1.2; }
		deep + 0.10
	};
	let shape = kit::lay(c, b, #{ gap: gap * 0.85, extra: furrow, rim: 1.1, finish: fin });
	c.add(kit::fur(b, (3000 * k).to_int(), #{ length: 13 * k, extra: |s, v, p| furrow.call(s, v, p) - 0.05, edge: 0.22, lay: 0.6, back: true, finish: fin }), kit::fine(ink, 0.38));
	c.add(kit::fur(b, (420 * k).to_int(), #{ length: 27 * k, edge: 1.0, lay: 0.5, back: true, curl: 0.25, finish: fin }), kit::fine(ink, 0.4));
	// eyes: two rows of four, black, each with its window of light
	let hump = new_ellipse(P.call(0, -158), 27.0 * k, 17.0 * k);
	c.add(hump.tone(0.55, kit::fine(ink, 0.5), #{ gap: 2.0 }), #{ covers: hump });
	for e in [[-8, -164, 6.4], [8, -164, 6.4], [-20, -161, 4.4], [20, -161, 4.4], [-6.5, -150.5, 3.6], [6.5, -150.5, 3.6], [-17, -150, 4.6], [17, -150, 4.6]] {
		eye(c, P.call(e[0], e[1]), e[2] * k, ink);
	}
}

// A spider's eye: a black bead, ringed, a light in it.
fn eye(c, at, r, ink) {
	let ring = new_circle(at, r * 1.28);
	c.add(new_canvas().add(ring, kit::even(ink, max(0.3, r * 0.05))), #{ covers: ring });
	let glint = new_ellipse(at + vec2(-0.34, -0.38) * r, r * 0.30, r * 0.20, #{ angle: -0.7 });
	c.add(new_circle(at, r).flood(#{ color: ink }, #{ holes: glint }));
	c.add(new_arc(at, r * 0.72, 0.3, 1.4), kit::even("#8a745c", max(0.25, r * 0.05)));
}

// The edge of the face on her back, in a frame a unit from its middle to its
// crown; and how dark a place in that frame is: 0 for bone in the light, 1
// for black fur.
fn face_edge() {
	let half = [[0, -1.02], [0.32, -0.98], [0.58, -0.80], [0.73, -0.50], [0.745, -0.20], [0.66, 0.02], [0.67, 0.16], [0.61, 0.32], [0.46, 0.46], [0.40, 0.66], [0.33, 0.90], [0.18, 1.03], [0, 1.05]];
	let pts = half;
	for i in 1..12 { let q = half[12 - i]; pts.push([-q[0], q[1]]); }
	pts
}
fn face_tone(q) {
	let x = q.x.abs();
	let y = q.y;
	let near = |cx, cy, rx, ry| { let a = (x - cx) / rx; let d = (y - cy) / ry; (a * a + d * d).sqrt() };
	// how wide the bone is at this height
	let wide = kit::along([0.0, 0.50, 0.66, 0.73, 0.745, 0.70, 0.665, 0.62, 0.47, 0.41, 0.34, 0.0], (y + 1.02) / 2.07);
	if y < -1.02 || y > 1.05 { return 1.3; }
	let out = x - wide;
	if out > 0.03 { return 1.3; }
	// sockets, sloping down and out, heavy browed
	let s = near.call(0.315, 0.045 + (x - 0.31) * 0.30, 0.205, 0.195 - 0.04 * kit::ramp(-y, 0.0, 0.12));
	if s < 1.0 { return 1.35; }
	// the nose, an upturned heart
	let n = near.call(0.062, 0.395, 0.062, 0.125);
	if n < 1.0 && y < 0.50 { return 1.3; }
	let t = 0.12;
	t += 0.85 * (1.0 - kit::ramp(s, 0.98, 1.38));
	t += 0.60 * (1.0 - kit::ramp(n, 0.95, 1.7));
	// temples, the hollows of the cheeks, the gap behind the jaw
	t += 0.75 * (1.0 - kit::ramp(near.call(0.68, -0.14, 0.13, 0.26), 0.2, 1.3));
	t += 1.0 * (1.0 - kit::ramp(near.call(0.47, 0.52, 0.11, 0.17), 0.3, 1.35));
	t += 0.35 * kit::ramp(out, -0.14, 0.02);
	// it's lit from the upper left like the rest of her
	t += 0.42 * kit::ramp(q.x * 0.8 + y * 0.35, 0.15, 0.85);
	t -= 0.25 * (1.0 - kit::ramp(near.call(0.30, -0.24, 0.26, 0.07), 0.4, 1.3));
	t -= 0.25 * (1.0 - kit::ramp(near.call(0.52, 0.27, 0.14, 0.05), 0.4, 1.4));
	// teeth: long, uneven, clenched
	if x < 0.33 && y > 0.56 && y < 0.93 {
		let bow = 0.05 * x * x * 4.0;
		let yy = y + bow;
		let cell = q.x / 0.074 + 0.5 + 0.10 * (yy * 9.0).sin();
		let f = cell - cell.floor();
		let gap = min(f, 1.0 - f);
		let len = 0.020 * (cell.floor() * 2.3).sin();
		if yy > 0.59 && yy < 0.90 {
			if gap < 0.13 + 0.10 * kit::ramp((yy - 0.745).abs(), 0.06, 0.16) { t += 1.0; }
			if (yy - 0.745 - len).abs() < 0.013 { t += 1.1; }
			t -= 0.10;
		}
		if yy <= 0.60 || yy >= 0.88 { t += 0.30 * (1.0 - gap * 2.0); }
	}
	// a crack from the crown
	let line = 0.17 + 0.05 * (y * 23.0).sin() + 0.02 * (y * 61.0).sin();
	if y < -0.36 && (q.x - line).abs() < 0.013 { t += 0.9; }
	kit::clamp(t, 0.0, 1.4)
}

// Her abdomen, the skull on it.
fn abdomen(c, at, k, gap, fin) {
	let ink = kit::ink();
	let _k = k;
	let A = |x, y| at + vec2(x, y) * _k;
	// spinnerets
	for side in [-1, 1] {
		let sp = kit::body([A.call(9 * side, 262), A.call(15 * side, 286), A.call(20 * side, 314)], |u| (7.5 - 5.0 * u) * _k, 2.0);
		kit::lay(c, sp, #{ gap: 2.4, extra: |s, v, p| 0.2 });
		c.add(kit::fur(sp, 160, #{ length: 9 * k, extra: |s, v, p| 0.3 }), kit::fine(ink, 0.36));
	}
	// the waist
	let waist = kit::body([A.call(0, -12), A.call(0, 16)], |u| 9.0 * _k, 2.0);
	kit::lay(c, waist, #{ gap: 2.4, extra: |s, v, p| 0.35 });
	let b = kit::body([A.call(0, 6), A.call(0, 140), A.call(0, 280)], |u| {
		let e = 2.0 * (u ** 0.86) - 1.0;
		106.0 * _k * (max(0.0, 1.0 - e * e) ** 0.5) + 0.5
	}, 2.0);
	let m = A.call(0, 128);
	let r = 74.0 * k;
	let mark = |s, v, p| {
		let d = p.distance(m) / r;
		0.42 + 0.35 * (1.0 - kit::ramp(d, 0.9, 1.5)) + 0.18 * (p.y / (6.0 * _k)).sin()
	};
	let shape = kit::lay(c, b, #{ gap: gap * 0.72, pen: 0.55, extra: mark, rim: 1.1, cross: 0.8, tint: kit::wash_umber(), finish: fin });
	c.add(kit::fur(b, (12000 * k * k).to_int(), #{ length: 15 * k, extra: mark, edge: 0.10, lay: 1.2, thin: 0.02, finish: fin }), kit::fine(ink, 0.42));
	// The face: no drawing of a skull but the lie of her hair, pale where
	// it's bone and black where it isn't, every hair laid down the way her
	// fur runs.
	let h = 97.0 * k;
	let mask = kit::blob(kit::put(face_edge(), m, h, 0.0));
	c.add(mask.flood(#{ color: "rgba(242, 228, 190, 0.86)" }, #{ ragged: 3.0 * k, soft: 5.0 * k }));
	c.add(kit::wash(mask, "rgba(150, 100, 48, 0.10)", #{ ragged: 3.0 }));
	let down = new_path();
	for i in 0..(30000 * k * k).to_int() {
		let q = vec2(random_range(-0.86, 0.86), random_range(-1.12, 1.16));
		let t = face_tone(q);
		let e = (q.y * h + 6.0 * _k) / (137.0 * _k);
		let f = q.x * h / (106.0 * _k);
		if e * e + f * f > 0.93 { continue; }
		if t < 0.02 || random() > t * t * 1.15 + 0.02 { continue; }
		let p = m + q * h;
		if fin != () && random() > fin.call(p) { continue; }
		let way = vec2(q.x * 0.35 + kit::jit(0.22), 1.0 + kit::jit(0.15)).normalized();
		let l = (4.2 + 4.0 * random()) * k * (if t > 1.0 { 0.8 } else { 1.0 });
		down.append(new_path().move_to(p + way * l).quad_to(p + way * (l * 0.5) + vec2(kit::jit(0.8), 0), p));
	}
	c.add(down, kit::fine(ink, 0.40));
	c.add(kit::fur(b, (1300 * k).to_int(), #{ length: 33 * k, edge: 1.0, lay: 0.8, curl: 0.25, thin: 1.0, finish: fin }), kit::fine(ink, 0.42));

	// small, the hairs are too coarse to make a face of: it's inked in
	if k < 0.8 {
		let F = |x, y| m + vec2(x, y) * h;
		let holes = new_path();
		for z in [1, -1] { holes.append(kit::blob([F.call(0.13 * z, 0.06), F.call(0.20 * z, -0.10), F.call(0.40 * z, -0.12), F.call(0.52 * z, 0.04), F.call(0.44 * z, 0.21), F.call(0.24 * z, 0.22)])); }
		holes.append(new_polyline([F.call(0, 0.28), F.call(0.11, 0.48), F.call(-0.11, 0.48)], #{ closed: true }));
		c.add(holes.flood(#{ color: ink }, #{ ragged: 0.8 }));
		let teeth = new_path();
		teeth.append(new_curve([F.call(-0.32, 0.70), F.call(0, 0.75), F.call(0.32, 0.70)]));
		for j in 0..8 { let x = -0.28 + j * 0.08; teeth.append(new_line(F.call(x, 0.60), F.call(x, 0.88))); }
		c.add(teeth, kit::quick(ink, 0.8));
	}
}
