// The Venom Physic: its serpents. A serpent is one body from snout to tail,
// covered scale by scale: rows of keeled scales about its back, broad plates
// under its belly, and where a coil lies over a coil the lower is cut away
// and darkened.
// import "lib/venom_serpents" as serpents;

import "lib/venom_kit" as kit;

// A serpent's half width along it: a head `head` long (0 for none) and
// `jaw` half as wide, a neck, a body `wide` at its fullest, drawn out to a
// tail. Gives |u|, for a body `len` long.
fn girth(len, head, jaw, wide) {
	let shape = [0.20, 0.44, 0.56, 0.62, 0.72, 0.90, 1.0, 0.98, 0.84, 0.66, 0.54];
	|u| {
		let s = u * len;
		let trunk = wide * (0.52 + 0.48 * kit::ramp(u, 0.0, 0.30)) * (1.0 - kit::ramp(u, 0.50, 1.02) * 0.97);
		if s < head { let r = 1.0 - kit::clamp(s / (head * 0.13), 0.0, 1.0); (kit::along(shape, s / head) + 0.16 * (1.0 - s / head) ** 3.0) * jaw * (1.0 - r * r) ** 0.5 } else {
			let neck = jaw * 0.54;
			kit::mix(neck, trunk, kit::ramp(s - head, 0.0, head * 1.3))
		}
	}
}

// The part of a body from u0 to u1 along it, grown by `grow`, as a closed
// shape: what covers what it lies over.
fn slice(b, u0, u1, grow) {
	let l = [];
	let r = [];
	for j in 0..=24 {
		let q = kit::at(b, kit::mix(u0, u1, j / 24.0) * b.len);
		l.push(q.p + q.n * (q.w + grow));
		r.push(q.p - q.n * (q.w + grow));
	}
	r.reverse();
	new_polyline(l + r, #{ closed: true })
}

// Markings, each |s, a, w| giving how dark the hide is at s along it and a
// round it from the middle of the back (radians), w its half width there.
fn diamonds(pitch) {
	|s, a, w| {
		let L = pitch * (0.35 + 0.65 * w / 40.0);
		let x = ((s / pitch) % 1.0 - 0.5).abs() * 2.0;
		let d = x + a.abs() / 1.25;
		if d < 0.34 { 0.12 } else if d < 0.86 { 1.0 } else if d < 1.08 { -0.3 } else if a.abs() > 1.15 && x > 0.55 { 0.8 } else { 0.18 }
	}
}
fn bands(pitch) {
	|s, a, w| {
		let x = (s / pitch) % 1.0;
		if x < 0.46 { 1.0 } else if x < 0.54 || x > 0.94 { -0.3 } else { 0.1 }
	}
}
fn zigzag(pitch) {
	|s, a, w| {
		let x = ((s / pitch) % 1.0 - 0.5).abs() * 4.0 - 1.0;
		let d = (a - x * 0.62).abs();
		if d < 0.42 { 1.0 } else if d < 0.66 { -0.25 } else if a.abs() > 1.2 && ((s / pitch * 2.0) % 1.0) < 0.5 { 0.7 } else { 0.15 }
	}
}

// A scale's free edge, one half of it, and all of it; `push` how far its
// sides bow toward its tip.
fn lip_of(a, tip, b, push) {
	let p = new_path();
	p.move_to(a);
	p.quad_to(a + (tip - a) * 0.5 + push, tip);
	p.quad_to(b + (tip - b) * 0.5 + push, b);
	p
}
fn sliver(root, a, tip, push) {
	let p = new_path();
	p.move_to(root);
	p.line_to(a);
	p.quad_to(a + (tip - a) * 0.55 + push, tip);
	p.close();
	p
}
fn plate(root, a, tip, b, push) {
	let p = new_path();
	p.move_to(root);
	p.line_to(a);
	p.quad_to(a + (tip - a) * 0.55 + push, tip);
	p.quad_to(b + (tip - b) * 0.55 + push, b);
	p.close();
	p
}

// One scale of the back, into the paths `into`: q where it is (kit::at),
// `vs` its middle and its two sides across, P its length, d how dark it is
// there, `mark` how dark the hide is.
fn one_scale(into, q, vs, P, d, mark) {
	let v = vs[0];
	let mid = q.p + q.n * (v * q.w);
	let root = mid - q.t * (P * 0.55);
	let tip = mid + q.t * (P * 0.60);
	let left = q.p + q.n * (vs[2] * q.w);
	let right = q.p + q.n * (vs[1] * q.w);
	let wide = (vs[2] - vs[1]) * q.w;
	let full = d + mark * 0.5;
	let lip = lip_of(left, tip, right, q.t * (P * 0.13));
	if full > 0.55 { into.bold.append(lip); } else { into.thin.append(lip); }
	if wide <= 2.2 { return; }
	if mark > 0.55 {
		// a dark scale: solid, with a pale rim to its tip and a lit keel
		let core = mid - q.t * (P * 0.03);
		let A = core + (left - core) * 0.80;
		let B = core + (right - core) * 0.80;
		let T = core + (tip - core) * 0.74;
		let R = core + (root - core) * 0.80;
		let push = q.t * (P * 0.08);
		if d < 0.62 && wide > 5.0 {
			let kl = q.n * kit::clamp(wide * 0.05, 0.25, 1.1);
			into.fills.append(sliver(R + kl, A, T + kl, push));
			into.fills.append(sliver(R - kl, B, T - kl, push));
		} else {
			into.fills.append(plate(R, A, T, B, push));
		}
		return;
	}
	// a pale one: its keel, and strokes out of its root as it's darker
	if wide > 3.4 { into.lines.append(new_line(tip - q.t * (P * 0.12), root + q.t * (P * 0.35))); }
	let count = (kit::clamp(full, 0.0, 1.2) * wide / 1.9).to_int();
	for h in 0..count {
		let x = (h + 0.5) / count * 2.0 - 1.0;
		let e = if x > 0.0 { kit::mix(v, vs[2], x) } else { kit::mix(v, vs[1], -x) };
		let near = q.p + q.n * (e * q.w) - q.t * (P * 0.42 * (1.0 - x.abs()));
		let l = P * (0.30 + 0.62 * kit::clamp(full, 0.0, 1.0));
		l *= (1.0 - 0.45 * x.abs()) * random_range(0.75, 1.1);
		into.lines.append(new_line(near + q.t * l, near));
	}
}

// One plate of the belly, from a0 to a1 round it; `gloom` (|p|) more dark.
fn one_plate(into, q, a0, a1, P, gloom) {
	let pts = [];
	for j in 0..=8 {
		let th = kit::mix(a0, a1, j / 8.0);
		let v = th.sin();
		let p = q.p + q.n * (v * q.w) + q.t * (th.cos() * q.w * 0.22);
		pts.push(p);
		let d = kit::dark_at(q, v) + gloom.call(p);
		if d > 0.42 {
			let l = P * 1.5 * kit::clamp(d - 0.25, 0.0, 0.85);
			for z in 0..3 {
				let y = p + q.n * (q.w * 0.055 * z);
				into.lines.append(new_line(y - q.t * (l * random_range(0.7, 1.1)), y));
			}
		}
	}
	into.bold.append(new_polyline(pts));
	into.lines.append(new_polyline(pts).translated(q.t * (P * 0.22)));
}

// A serpent drawn onto c along `points`, `width` its girth (|u|). o:
// rows (17, of scales about its back), pitch (1.35, a scale's length over
// its width), mark (a marking), roll (|u| 0: how far it's rolled about its
// spine, in radians, showing its belly), z (|u| -u: which part lies over
// which where it crosses itself), head (how long its head is, its scales
// smaller), ink, tint, finish (|p| how
// finished it is at a place on the page: 1 every scale, 0 only pencil),
// over (a path that lies over all of it),
// skip (|s, a| true where it's not skinned), back (1.95: how far
// round it from the middle of the back its scales reach, in radians), longest (none: the longest a scale gets).
// Gives its body.
fn serpent(c, points, width, o) {
	let o = #{ rows: 21, pitch: 1.35, mark: |s, a, w| 0.15, roll: |u| 0.0, z: |u| -u, head: 0.0, ink: kit::ink(), tint: (), belly_tint: (), over: (), skip: (), step: 3.0, pen: 0.5, shade: 0.0, from: 0.0, to: 1.0, covers: true, finish: (), back: 1.95, longest: 999.0 } + o;
	let fin = o.finish;
	let b = kit::body(points, width, o.step);
	let ink = o.ink;
	let half = PI() / 2.0;
	let back = o.back;
	let da = 2.0 * back / (o.rows - 1);
	// chunks, for what lies over what
	let long = 34.0;
	let chunks = max(1, (b.len / long).ceiling().to_int());
	long = b.len / chunks;
	let info = [];
	for i in 0..chunks {
		let mid = kit::at(b, (i + 0.5) * long);
		info.push(#{ p: mid.p, w: mid.w, z: o.z.call((i + 0.5) / chunks), shape: () });
	}
	let piece = |i, grow| {
		let l = [];
		let r = [];
		for j in 0..=6 {
			let q = kit::at(b, (i - 0.04 + 1.08 * j / 6.0) * long);
			l.push(q.p + q.n * (q.w + grow));
			r.push(q.p - q.n * (q.w + grow));
		}
		r.reverse();
		new_polyline(l + r, #{ closed: true })
	};
	let above = [];
	for i in 0..chunks {
		let shape = new_path();
		let near = [];
		let me = info[i];
		for j in 0..chunks {
			let other = info[j];
			if other.z <= me.z { continue; }
			let gap = ((i - j).abs() - 1) * long;
			if gap < 2.6 * max(me.w, other.w) { continue; }
			let d = me.p.distance(other.p);
			if d > me.w + other.w * 1.9 + long * 1.2 { continue; }
			near.push(j);
			if d < me.w + other.w + long * 1.2 { shape.append(piece.call(j, 1.2)); }
		}
		if o.over != () { shape.append(o.over); }
		above.push(#{ shape: shape, near: near });
	}
	// how dark a coil's own shadow makes a place in chunk i
	let gloom = |i, p| {
		let g = 0.0;
		for j in above[i].near {
			let q = info[j];
			let d = p.distance(q.p + vec2(5, 7)) - q.w;
			if d < q.w * 0.8 { g = max(g, 0.75 * (1.0 - kit::ramp(d, 0.0, q.w * 0.8))); }
		}
		g
	};
	let whole = kit::outline(b);
	let part = new_canvas();
	let into = [];
	let strays = new_canvas();
	for i in 0..chunks { into.push(#{ thin: new_path(), bold: new_path(), lines: new_path(), fills: new_path() }); }
	let s = b.len * o.from + 1.0;
	let m = 0;
	while s < b.len * o.to {
		let q = kit::at(b, s);
		let small = if s < o.head { 0.60 + 0.30 * s / o.head } else { 1.0 };
		let P = min(o.longest, max(3.2, 2.0 * da * q.w * o.pitch * small));
		let i = min(chunks - 1, (s / long).to_int());
		let roll = o.roll.call(q.u);
		// the back
		for r in 0..o.rows {
			if (r + m) % 2 != 0 { continue; }
			let a = -back + r * da;
			let th = a - roll;
			if th.abs() > half + da * 0.6 { continue; }
			if o.skip != () && o.skip.call(s, a) { continue; }
			let v = kit::clamp(th, -half, half).sin();
			let v0 = kit::clamp(th - da, -half, half).sin();
			let v1 = kit::clamp(th + da, -half, half).sin();
			let mark = o.mark.call(s, a, q.w);
			let d = kit::dark_at(q, v) + gloom.call(i, q.p + q.n * (v * q.w)) + o.shade + 0.30 * kit::ramp(v.abs(), 0.55, 1.0);
			if fin != () { let g = q.p + q.n * (v * q.w); let f = fin.call(g); if s > o.head { f -= 0.34 * kit::ramp((g.x / 41.0 + g.y / 90.0).sin() * (g.y / 33.0 - g.x / 120.0).sin(), 0.45, 0.95); } if f < 0.98 && random() > f { continue; } d -= 0.35 * (1.0 - f); }
			one_scale(into[i], q, [v, v0, v1], P, d, mark);
		}
		// the belly's plates
		for side in [1.0, -1.0] {
			let lo = back * side - roll;
			let hi = (2.0 * PI() - back) * side - roll;
			let a0 = kit::clamp(min(lo, hi), -half, half);
			let a1 = kit::clamp(max(lo, hi), -half, half);
			if a1 - a0 < 0.05 || (m % 2 != 0) { continue; }
			if fin != () && random() > fin.call(q.p) { continue; }
			one_plate(into[i], q, a0, a1, P, |p| gloom.call(i, p) + o.shade);
		}
		s += P * 0.5;
		m += 1;
	}
	if o.tint != () { part.add(kit::wash(whole, o.tint, if o.over == () { #{ fill_rule: "nonzero" } } else { #{ fill_rule: "nonzero", holes: o.over } })); }
	// roughed out first, straight through whatever lies over it
	kit::gesture(part, b, #{ rings: 74.0, w: 1.1, over: 0.0, edges: fin != () });
	for i in 0..chunks {
		let lid = above[i].shape;
		let bare = lid.is_empty;
		let l = (i - 0.16) * 1.0 / chunks;
		let r = (i + 1.16) / chunks;
		if r < o.from || l > o.to { continue; }
		let mid = kit::at(b, (i + 0.5) * long);
		let f = if fin == () { 1.0 } else { fin.call(mid.p) };
		if f < 0.10 { continue; }
		let rimL = kit::edge(b, 1.0, l, r);
		let rimR = kit::edge(b, -1.0, l, r);
		let deep = kit::engrave(b, #{ gap: 2.5, from: i * long, to: (i + 1) * long, bulge: 0.25, levels: [0.74, 1.00, 0.86, 1.12], extra: |s, v, p| gloom.call(i, p) + o.shade, finish: fin, rough: 0.14 });
		for path in [into[i].thin, into[i].bold, into[i].lines, rimL, rimR, deep] { if !bare { path.erase_inside(lid, #{ fill_rule: "nonzero" }); } }
		if !into[i].fills.is_empty {
			part.add(into[i].fills.flood(#{ color: ink }, if bare { #{ ragged: 0.5 } } else { #{ holes: lid, ragged: 0.5 } }));
		}
		part.add(into[i].thin, kit::even(ink, o.pen * 0.62));
		part.add(into[i].bold, kit::even(ink, o.pen * 1.05));
		part.add(into[i].lines, kit::fine(ink, o.pen * 0.80));
		part.add(deep, kit::fine(ink, o.pen * 1.0));
		let left_lit = mid.n.x * -0.5 + mid.n.y * -0.62 > 0.0;
		let thick = 0.35 + 0.65 * f;
		part.add(rimL, kit::sketch(ink, (if left_lit { 0.55 } else { 1.05 }) * thick));
		part.add(rimR, kit::sketch(ink, (if left_lit { 1.05 } else { 0.55 }) * thick));
		if fin != () && bare {
			for v in [1.0, -1.0] {
				if random() < 0.3 { continue; }
				let stray = kit::edge(b, v * random_range(1.03, 1.10), l + kit::jit(0.4 / chunks), r + kit::jit(0.6 / chunks));
				if !stray.is_empty { strays.add(stray, kit::quick(ink, 0.42)); }
			}
		}
	}
	if o.covers {
		let lid = whole;
		if o.over != () { lid = whole.copy().subtract(o.over, #{ fill_rule: "nonzero" }); }
		if !lid.is_empty { c.add(part, #{ covers: lid, fill_rule: "nonzero" }); } else { c.add(part); }
	} else { c.add(part); }
	c.add(strays);
	b
}

// What stands on a viper's head seen from above, once its scales are drawn:
// brows, eyes, nostrils, and `crown` (0 to 1) how much of a crown of horns.
// `b` its body, `h` its head's length.
fn crown(c, b, h, o) {
	let o = #{ horns: 1.0, ink: kit::ink(), iris: "#b88a2e", set: [4, 3, 2, 1, 0] } + o;
	let ink = o.ink;
	let q = kit::at(b, h * 0.36);
	let P = |s, v| { let a = kit::at(b, h * s); a.p + a.n * (v * a.w) };
	for side in [1.0, -1.0] {
		// nostril
		let n = P.call(0.09, 0.50 * side);
		c.add(new_ellipse(n, h * 0.020, h * 0.012, #{ angle: q.t.angle() + 0.5 * side }).flood(#{ color: ink }));
		// eye: a bead bulging at the edge, a slit in it, under a brow
		let e = P.call(0.33, 0.86 * side);
		let r = h * 0.062;
		let ball = new_ellipse(e, r * 1.15, r * 0.86, #{ angle: q.t.angle() });
		let bead = new_canvas().add(ball.flood(#{ color: o.iris })).add(ball, kit::even(ink, 0.9));
		bead.add(new_ellipse(e, r * 0.92, r * 0.17, #{ angle: q.t.angle() + 0.12 * side }).flood(#{ color: ink }));
		c.add(bead, #{ covers: ball });
		let brow = kit::body([P.call(0.17, 0.62 * side), P.call(0.30, 0.66 * side), P.call(0.46, 0.60 * side)], |u| h * 0.040 * ((PI() * (0.12 + 0.80 * u)).sin()) + 0.3, 1.5);
		kit::lay(c, brow, #{ gap: 2.0, pen: 0.4, extra: |s, v, p| 0.34, tint: kit::wash_umber() });
		if o.horns > 0.0 {
			// from the middle out, longest in the middle of each side
			for k in o.set {
				let v = [0.16, 0.36, 0.56, 0.74, 0.90][k] * side;
				let s0 = [0.66, 0.65, 0.62, 0.57, 0.50][k];
				let l = h * [0.30, 0.27, 0.31, 0.25, 0.20][k] * o.horns;
				let a = kit::at(b, h * s0);
				let root = a.p + a.n * (v * a.w);
				let turn = [0.14, 0.46, 0.80, 1.16, 1.52][k];
				let out = a.t * turn.cos() + a.n * (side * turn.sin());
				out = out.normalized();
				let horn = kit::body([root, root + out * (l * 0.5) - a.t * (l * 0.03), root + out * l], |u| h * 0.046 * (1.0 - u) ** 0.7 + 0.25, 1.5);
				let ribs = |s, v, p| if (s % 5.0) < 1.7 && s < horn.len * 0.7 { 0.5 } else { 0.0 };
				kit::lay(c, horn, #{ gap: 1.7, pen: 0.42, extra: ribs, rim: 0.8, tint: ["#e8d8b0"], clean: true });
			}
		}
	}
}

// A viper's head from the side, facing left, its mouth as wide as it goes and
// the hide off its cheek, onto c, drawn where it falls on a page: its snout
// about (250, 452), its neck leaving by (960, 1250). finish as serpent has
// it. The venom's green from the gland to the point of the fang.
fn agape(c, finish) {
	let ink = kit::ink();
	let V = |x, y| vec2(x, y);
	let flesh = ["rgba(196, 108, 84, 0.55)"];
	// ---- inside the mouth
	let gape = kit::blob([V.call(812, 655), V.call(700, 572), V.call(588, 542), V.call(648, 620), V.call(670, 700), V.call(648, 784), V.call(588, 868), V.call(690, 790), V.call(770, 726)]);
	c.add(kit::wash(gape, "rgba(150, 52, 40, 0.62)", #{}));
	let fold = new_path();
	for i in 0..17 {
		let u = i / 16.0;
		let a = V.call(812, 655) + kit::dir(3.62 - u * 1.34) * 26.0;
		let b = V.call(668.0 - 78.0 * ((u * 2.0 - 1.0).abs() ** 1.7), kit::mix(546, 864, u));
		let m = (a + b) * 0.5 + vec2(-8.0 + 6.0 * (i % 3), (u - 0.5) * 24.0);
		fold.append(new_curve([b + vec2(kit::jit(14.0), 0), m, a]));
	}
	c.add(fold, kit::fine(ink, 0.9));
	c.add(gape.hatch(|p| 2.6 + 0.030 * p.distance(vec2(770, 670)), #{ angle: 1.1, roughness: 14.0 }), kit::fine(ink, 0.75));
	// ---- the lower jaw
	let low = [V.call(388, 1012), V.call(452, 985), V.call(560, 905), V.call(670, 812), V.call(770, 724), V.call(850, 640)];
	let jaw = |u| kit::knots([[0.0, 9.0], [0.05, 24.0], [0.25, 34.0], [0.55, 45.0], [0.8, 56.0], [1.0, 62.0]], u);
	serpent(c, low, jaw, #{ rows: 17, mark: |s, a, w| if (s / 46.0) % 1.0 < 0.4 && a.abs() > 0.5 { 0.9 } else { 0.1 }, roll: |u| -0.75, tint: kit::wash_ochre(), finish: finish });
	let floor = kit::body([V.call(400, 984), V.call(470, 945), V.call(575, 858), V.call(690, 756)], |u| 15.0 * (0.5 + 0.8 * (PI() * u).sin()), 3.0);
	kit::lay(c, floor, #{ tint: flesh, gap: 2.6, extra: |s, v, p| 0.12 });
	for i in 0..9 {
		let q = kit::at(floor, floor.len * (0.08 + i * 0.085));
		let r = q.p + q.n * (q.w * 0.7);
		let l = 27.0 - i * 1.5;
		let t = kit::body([r, r + q.n * (l * 0.55) + q.t * (l * 0.05), r + q.n * l + q.t * (l * 0.42)], |u| 4.0 * (1.0 - u) + 0.3, 1.5);
		kit::lay(c, t, #{ tint: ["#ead9b4"], gap: 2.0, clean: true, rim: 0.8 });
	}
	// ---- the tongue, out of its sheath
	let tongue = kit::body([V.call(640, 780), V.call(540, 800), V.call(420, 850), V.call(310, 836), V.call(214, 868)], |u| 9.5 - 3.5 * u, 2.5);
	for g in [[[214, 868], [160, 876], [118, 846], [84, 850]], [[214, 868], [168, 902], [136, 906], [108, 940]]] {
		kit::lay(c, kit::body(g.map(|q| vec2(q[0], q[1])), |u| 5.6 * (1.0 - u) + 0.4, 2.0), #{ tint: ["rgba(96, 24, 22, 0.85)"], gap: 2.2, clean: true });
	}
	kit::lay(c, tongue, #{ tint: ["rgba(96, 24, 22, 0.8)"], gap: 2.4, extra: |s, v, p| 0.2 });
	// ---- the far fang, then the roof of the mouth, then the near one
	fang(c, [V.call(404, 508), V.call(396, 590), V.call(424, 676), V.call(470, 732)], 17.0, 0.35);
	let roof = kit::body([V.call(276, 484), V.call(380, 512), V.call(500, 536), V.call(620, 552), V.call(716, 584)], |u| 19.0 * (0.7 + 0.5 * (PI() * u).sin()), 3.0);
	kit::lay(c, roof, #{ tint: flesh, gap: 2.8, extra: |s, v, p| 0.15 + 0.25 * (s / 9.0).sin() });
	fang(c, [V.call(334, 498), V.call(316, 606), V.call(344, 716), V.call(408, 792)], 25.0, 0.0);
	let sheath = kit::body([V.call(338, 470), V.call(332, 520), V.call(322, 566)], |u| 37.0 * (1.0 - 0.32 * u) * (1.0 - 0.6 * kit::ramp(u, 0.85, 1.0)), 2.5);
	kit::lay(c, sheath, #{ tint: flesh, gap: 2.6, extra: |s, v, p| 0.12 + 0.3 * kit::ramp(s, 60.0, 96.0) });
	c.add(kit::grain(sheath, 9, #{ dash: 28.0 }), kit::hair(ink, 0.6));
	// ---- the head and the neck, one hide
	let spine = [V.call(246, 452), V.call(275, 454), V.call(350, 447), V.call(450, 428), V.call(560, 418), V.call(670, 428), V.call(780, 462), V.call(870, 520), V.call(940, 610), V.call(985, 730), V.call(1010, 880), V.call(1000, 1040), V.call(960, 1250)];
	let way = new_curve(spine);
	let len = way.length();
	let half = |u| kit::knots([[0, 10], [14, 26], [40, 40], [104, 60], [205, 84], [315, 104], [425, 118], [540, 116], [645, 98], [760, 90], [890, 94], [1040, 104], [1200, 112], [1420, 112]], u * len);
	let hide = |s, a, w| {
		let x = ((s / 150.0) % 1.0 - 0.5).abs() * 2.0;
		let d = x + a.abs() / 1.25;
		if s > 180.0 && s < 520.0 && (a + 1.35 + 0.0006 * s).abs() < 0.16 { return 1.0; }
		if s < 560.0 { return 0.12; }
		if d < 0.34 { 0.12 } else if d < 0.86 { 1.0 } else if d < 1.08 { -0.3 } else { 0.18 }
	};
	let b = serpent(c, way, half, #{ rows: 25, mark: hide, roll: |u| -1.02, head: 520.0, tint: kit::wash_ochre(), finish: finish, pen: 0.6 });
	// ---- the hide off the cheek
	let cut = kit::blob([V.call(512, 414), V.call(590, 352), V.call(700, 338), V.call(806, 388), V.call(862, 478), V.call(850, 566), V.call(770, 588), V.call(668, 556), V.call(576, 520), V.call(520, 470)]);
	let inner = new_canvas();
	inner.add(kit::wash(cut, "rgba(188, 92, 68, 0.60)", #{ ragged: 1.0 }));
	inner.add(cut.hatch(3.4, #{ angle: 0.5, roughness: 10.0 }), kit::fine(ink, 0.7));
	c.add(inner, #{ covers: cut });
	for g in [[596, 372, 690, 420, 812, 556, 17], [630, 352, 736, 402, 838, 540, 17], [672, 346, 776, 396, 852, 506, 15], [566, 398, 640, 452, 776, 572, 15]] {
		let m = kit::body([V.call(g[0], g[1]), V.call(g[2], g[3]), V.call(g[4], g[5])], |u| g[6] * (0.35 + 0.85 * (PI() * u).sin()), 3.0);
		kit::lay(c, m, #{ tint: ["rgba(170, 62, 46, 0.75)"], gap: 3.2, cross: 2.0 });
		c.add(kit::grain(m, 8, #{ dash: 50.0, levels: [0.1, 0.5, 0.3] }), kit::hair(ink, 0.7));
	}
	let quad = kit::body([V.call(806, 424), V.call(838, 510), V.call(808, 640)], |u| 11.0 + 9.0 * ((u - 0.5).abs() * 2.0) ** 2.0, 2.5);
	kit::lay(c, quad, #{ tint: ["#e6d5ac"], gap: 2.6 });
	// the duct shows through, all the way forward
	let duct = kit::body([V.call(560, 474), V.call(500, 492), V.call(430, 494), V.call(372, 484), V.call(338, 500)], |u| 6.5 - 1.5 * u, 2.5);
	kit::lay(c, duct, #{ tint: ["#c4d8b2", "rgba(46, 130, 88, 0.75)"], gap: 2.4 });
	let gland = kit::body([V.call(546, 470), V.call(630, 452), V.call(716, 474), V.call(796, 540)], |u| 3.0 + 43.0 * (PI() * (0.04 + 0.90 * (u ** 0.85))).sin(), 3.0);
	kit::lay(c, gland, #{ tint: ["#c4d8b2", "rgba(46, 130, 88, 0.80)"], gap: 3.0, rim: 1.3 });
	c.add(kit::engrave(gland, #{ gap: 12.0, slant: 1.0, bulge: 0.5, levels: [0.05, 0.14] }), kit::fine(ink, 1.0));
	c.add(cut, kit::sketch(ink, 1.1));
	c.add(cut.copy().offset(6.0), kit::quick(ink, 0.6));
	// ---- eye, nostril, pit, lips
	c.add(new_ellipse(V.call(287, 438), 7.0, 4.4, #{ angle: 0.6 }).flood(#{ color: ink }));
	let pit = new_ellipse(V.call(372, 446), 11.0, 8.0, #{ angle: 0.4 });
	c.add(pit.flood(#{ color: ink })).add(pit.copy().offset(4.0), kit::quick(ink, 0.7));
	let e = V.call(446, 392);
	let ball = new_ellipse(e, 34.0, 30.0);
	let bead = new_canvas().add(ball.flood(#{ color: new_gradient([[0.0, "#8c5a1c"], [0.5, "#c8992f"], [1.0, "#7a4a16"]], #{ center: e + vec2(4, 6), radius: 36 }) }));
	let ray = new_path();
	for i in 0..60 { let a = i * 0.1047 + kit::jit(0.04); ray.append(new_line(e + kit::dir(a) * vec2(31, 27), e + kit::dir(a) * vec2(1, 1) * random_range(12.0, 23.0))); }
	bead.add(ray, kit::fine("#4a2a10", 0.7));
	bead.add(new_ellipse(e, 5.4, 26.0, #{ angle: 0.12 }).flood(#{ color: "#120a06" }));
	bead.add(new_ellipse(e + vec2(-11, -12), 6.5, 4.4, #{ angle: -0.6 }).flood(#{ color: "#f4ead0" }));
	bead.add(ball, kit::sketch(ink, 1.6));
	c.add(bead, #{ covers: ball });
	let brow = kit::body([V.call(384, 376), V.call(440, 350), V.call(520, 366)], |u| 14.0 * (PI() * (0.1 + 0.8 * u)).sin(), 2.0);
	kit::lay(c, brow, #{ gap: 2.6, extra: |s, v, p| 0.25, tint: kit::wash_umber(), rim: 1.4 });
	// ---- his crown
	for g in [[770, 356, 118, 0.20], [716, 326, 168, 0.02], [656, 312, 214, -0.12], [594, 312, 236, -0.24], [534, 324, 196, -0.38], [482, 342, 128, -0.52]] {
		let root = V.call(g[0], g[1]);
		let d = kit::dir(g[3] - 0.32);
		let up = vec2(d.y, -d.x);
		let horn = kit::body([root - d * 6.0 + vec2(0, 10), root + d * (g[2] * 0.5) + up * (g[2] * 0.10), root + d * g[2] - up * (g[2] * 0.10)], |u| g[2] * 0.075 * (1.0 - u) ** 0.75 + 4.0 * (1.0 - u) + 0.3, 2.0);
		let ribs = |s, v, p| if (s % 9.0) < 3.0 && s < horn.len * 0.72 { 0.55 } else { 0.05 };
		kit::lay(c, horn, #{ gap: 2.2, extra: ribs, tint: ["rgba(222, 204, 160, 0.8)"], rim: 1.2, finish: finish });
	}
	b
}

// A fang along points, `w` half its width at the root, its canal green and a
// drop at its point; dim (0): how much darker, for one that's further off.
fn fang(c, points, w, dim) {
	let b = kit::body(points, |u| w * (1.0 - u) ** 0.72 + 0.5, 2.0);
	kit::lay(c, b, #{ tint: ["#efe2c0"], gap: 2.8, extra: |s, v, p| dim - 0.05, rim: 1.4 });
	let canal = kit::edge(b, 0.12, 0.06, 0.93);
	c.add(new_tube(canal, |t| w * 0.20 * (1.0 - 0.6 * t)).flood(#{ color: "rgba(52, 134, 92, 0.85)" }));
	c.add(canal, kit::quick(kit::ink(), 0.35));
	let q = kit::at(b, b.len);
	c.add(new_ellipse(q.p + q.t * 3.0 + vec2(0, 11), w * 0.22, w * 0.40).flood(#{ color: "rgba(46, 130, 88, 0.92)" }));
}
