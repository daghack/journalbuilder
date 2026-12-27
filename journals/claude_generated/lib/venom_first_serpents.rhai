// The Venom Physic: its serpents. A serpent is one body from snout to tail,
// covered scale by scale: rows of keeled scales about its back, broad plates
// under its belly, and where a coil lies over a coil the lower is cut away
// and darkened.
// import "lib/venom_first_serpents" as serpents;

import "lib/venom_first_kit" as kit;

// A serpent's half width along it: a head `head` long (0 for none) and
// `jaw` half as wide, a neck, a body `wide` at its fullest, drawn out to a
// tail. Gives |u|, for a body `len` long.
fn girth(len, head, jaw, wide) {
	let shape = [0.20, 0.44, 0.56, 0.62, 0.72, 0.90, 1.0, 0.98, 0.84, 0.66, 0.54];
	|u| {
		let s = u * len;
		let trunk = wide * (0.52 + 0.48 * kit::ramp(u, 0.0, 0.30)) * (1.0 - kit::ramp(u, 0.50, 1.02) * 0.97);
		if s < head { kit::along(shape, s / head) * jaw } else {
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
// smaller), ink, tint, belly_tint, over (a path that lies over all of it),
// skip (|s, a| true where it's not skinned). Gives its body.
fn serpent(c, points, width, o) {
	let o = #{ rows: 21, pitch: 1.35, mark: |s, a, w| 0.15, roll: |u| 0.0, z: |u| -u, head: 0.0, ink: kit::ink(), tint: (), belly_tint: (), over: (), skip: (), step: 3.0, pen: 0.5, shade: 0.0, from: 0.0, to: 1.0, covers: true } + o;
	let b = kit::body(points, width, o.step);
	let ink = o.ink;
	let half = PI() / 2.0;
	let back = 1.95;                       // how far round the back's scales reach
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
	for i in 0..chunks { into.push(#{ thin: new_path(), bold: new_path(), lines: new_path(), fills: new_path() }); }
	let s = b.len * o.from + 1.0;
	let m = 0;
	while s < b.len * o.to {
		let q = kit::at(b, s);
		let small = if s < o.head { 0.60 + 0.30 * s / o.head } else { 1.0 };
		let P = max(3.2, 2.0 * da * q.w * o.pitch * small);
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
			one_scale(into[i], q, [v, v0, v1], P, d, mark);
		}
		// the belly's plates
		for side in [1.0, -1.0] {
			let lo = back * side - roll;
			let hi = (2.0 * PI() - back) * side - roll;
			let a0 = kit::clamp(min(lo, hi), -half, half);
			let a1 = kit::clamp(max(lo, hi), -half, half);
			if a1 - a0 < 0.05 || (m % 2 != 0) { continue; }
			one_plate(into[i], q, a0, a1, P, |p| gloom.call(i, p) + o.shade);
		}
		s += P * 0.5;
		m += 1;
	}
	if o.tint != () || o.belly_tint != () {
		if o.tint != () { part.add(kit::wash(whole, o.tint, if o.over == () { #{ fill_rule: "nonzero" } } else { #{ fill_rule: "nonzero", holes: o.over } })); }
	}
	for i in 0..chunks {
		let lid = above[i].shape;
		let bare = lid.is_empty;
		let l = (i - 0.02) * 1.0 / chunks;
		let r = (i + 1.02) / chunks;
		if r < o.from || l > o.to { continue; }
		let rimL = kit::edge(b, 1.0, l, r);
		let rimR = kit::edge(b, -1.0, l, r);
		let deep = kit::engrave(b, #{ gap: 2.5, from: i * long, to: (i + 1) * long, bulge: 0.25, levels: [0.74, 1.00, 0.86, 1.12], extra: |s, v, p| gloom.call(i, p) + o.shade });
		for path in [into[i].thin, into[i].bold, into[i].lines, rimL, rimR, deep] { if !bare { path.erase_inside(lid, #{ fill_rule: "nonzero" }); } }
		if !into[i].fills.is_empty {
			part.add(into[i].fills.flood(#{ color: ink }, if bare { #{} } else { #{ holes: lid } }));
		}
		part.add(into[i].thin, kit::even(ink, o.pen * 0.62));
		part.add(into[i].bold, kit::even(ink, o.pen * 1.05));
		part.add(into[i].lines, kit::fine(ink, o.pen * 0.80));
		part.add(deep, kit::fine(ink, o.pen * 1.0));
		let lit = kit::at(b, (i + 0.5) * long).n;
		let left_lit = lit.x * -0.5 + lit.y * -0.62 > 0.0;
		part.add(rimL, kit::even(ink, if left_lit { 0.75 } else { 1.7 }));
		part.add(rimR, kit::even(ink, if left_lit { 1.7 } else { 0.75 }));
	}
	if o.covers {
		let lid = whole;
		if o.over != () { lid = whole.copy().subtract(o.over, #{ fill_rule: "nonzero" }); }
		if !lid.is_empty { c.add(part, #{ covers: lid, fill_rule: "nonzero" }); } else { c.add(part); }
	} else { c.add(part); }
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
				let s0 = [0.50, 0.47, 0.44, 0.52, 0.62][k];
				let l = h * [0.40, 0.56, 0.64, 0.46, 0.30][k] * o.horns;
				let a = kit::at(b, h * s0);
				let root = a.p + a.n * (v * a.w);
				let out = a.t * (1.0 - k * 0.10) + a.n * (side * (0.16 + 0.22 * k));
				out = out.normalized();
				let horn = kit::body([root, root + out * (l * 0.55) + a.n * (side * l * 0.05), root + out * l - a.n * (side * l * 0.10)], |u| h * 0.036 * (1.0 - u) ** 0.8 + 0.25, 1.5);
				let ribs = |s, v, p| if (s % 5.0) < 1.7 && s < horn.len * 0.7 { 0.5 } else { 0.0 };
				kit::lay(c, horn, #{ gap: 1.7, pen: 0.42, extra: ribs, rim: 0.8 });
			}
		}
	}
}
