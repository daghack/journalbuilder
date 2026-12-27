// The Venom Physic: its bones, a person's and a serpent's.
// import "lib/venom_bones" as bones;

import "lib/venom_kit" as kit;

// A person's backbone from the front, from `top` down to `foot`, `n` bones
// of it, `w` the half width of the lowest, drawn onto c from the foot up.
fn backbone(c, top, foot, n, w, o) {
	let o = #{ ink: kit::ink(), gap: 2.6, finish: () } + o;
	let step = (foot - top) / n;
	let l = step.length();
	let t = step / l;
	let r = vec2(-t.y, t.x);
	let i = n - 1;
	while i >= 0 {
		let u = i * 1.0 / (n - 1);
		let _w = w * (0.50 + 0.50 * u);
		let a = top + step * i;
		// the wings either side
		for m in [1, -1] {
			let root = a + t * (l * 0.42) + r * (m * _w * 0.7);
			let far = root + r * (m * _w * (1.15 - 0.25 * u)) - t * (l * (0.28 - 0.1 * u));
			let wing = kit::body([root, root + (far - root) * 0.55 + t * (l * 0.08), far], |x| l * (0.17 - 0.07 * (x * PI()).sin() + 0.05 * kit::ramp(x, 0.7, 1.0)) * (1.0 - 0.6 * kit::ramp(x, 0.9, 1.0)), 2.0);
			kit::lay(c, wing, #{ gap: o.gap, tint: kit::wash_bone(), finish: o.finish, extra: |s, v, p| 0.10 });
		}
		// the disc under it, and the bone
		let disc = kit::body([a + t * (l * 0.80), a + t * (l * 1.02)], |x| _w * (0.90 + 0.10 * (x * PI()).sin()), 1.5);
		kit::lay(c, disc, #{ gap: 1.8, extra: |s, v, p| 0.45, tint: kit::wash_flesh(), finish: o.finish, rim: 0.6 });
		let bone = kit::body([a, a + t * (l * 0.42), a + t * (l * 0.84)], |x| _w * (1.0 - 0.24 * (x * PI()).sin()) * (0.90 + 0.10 * kit::ramp(kit::clamp(min(x, 1.0 - x), 0.0, 1.0), 0.0, 0.08)), 1.5);
		kit::lay(c, bone, #{ gap: o.gap * 0.9, tint: kit::wash_bone(), finish: o.finish, extra: |s, v, p| if s < 3.0 || s > bone.len - 3.0 { 0.3 } else { 0.0 } });
		let pore = a + t * (l * 0.46) + r * (_w * 0.12);
		c.add(new_ellipse(pore, _w * 0.07, l * 0.05).flood(#{ color: o.ink }));
		i -= 1;
	}
}

// A serpent's backbone and ribs along b, whose half width is how far its
// ribs reach, its head end first. Drawn onto c. o: step (13, between
// bones), sides ([1, -1]), sweep (0.8, how far a rib trails, in half
// widths), from and to (0 and 1), finish, spread (1: how thick a rib is),
// bone (|u| a bone's half width).
fn cage(c, b, o) {
	let o = #{ step: 13.0, sides: [1, -1], sweep: 0.8, from: 0.0, to: 1.0, finish: (), spread: 1.0, bone: |u| 8.0 } + o;
	let ink = kit::ink();
	let ribs = new_path();
	let faint = new_path();
	let shade = new_path();
	let core = new_path();
	let dark = new_path();
	let s = b.len * o.from;
	while s < b.len * o.to {
		let a = kit::at(b, s);
		let f = if o.finish == () { 1.0 } else { o.finish.call(a.p) };
		let on = random() < f * 1.5;
		let w = o.bone.call(a.u);
		for m in o.sides {
			if a.w < w * 1.3 { continue; }
			let n = a.n * m;
			let j = kit::jit(0.05);
			let way = new_curve([a.p + n * (w * 0.5), a.p + n * (a.w * 0.55) + a.t * (a.w * o.sweep * (0.10 + j)), a.p + n * (a.w * 0.94) + a.t * (a.w * o.sweep * (0.48 + j)), a.p + n * (a.w * (0.96 + j)) + a.t * (a.w * o.sweep * (0.98 + j))]);
			if on {
				let k = o.spread;
				ribs.append(new_tube(way, |t| k * (0.5 + 2.3 * (1.0 - t) ** 0.6 + 0.9 * (PI() * t).sin())));
				shade.append(way.translated(vec2(0.7, 0.9) * k));
			} else { faint.append(way); }
		}
		let t = a.t;
		let n = a.n;
		let h = o.step * 0.46;
		let pts = [[-1.0, 0.0], [-0.8, 0.5], [-0.25, 0.42], [0.1, 1.0], [0.55, 0.72], [1.0, 0.36], [1.12, 0.0]];
		let ring = [];
		for q in pts { ring.push(a.p + t * (q[0] * h) + n * (q[1] * w)); }
		for i in 1..6 { let q = pts[6 - i]; ring.push(a.p + t * (q[0] * h) - n * (q[1] * w)); }
		let one = new_polyline(ring, #{ closed: true });
		if on { core.append(one); dark.append(new_line(a.p - t * (h * 0.9), a.p + t * (h * 0.7))); dark.append(new_curve([a.p + t * (h * 0.9) + n * (w * 0.4), a.p + t * (h * 0.4), a.p + t * (h * 0.9) - n * (w * 0.4)])); } else { faint.append(one); }
		s += o.step;
	}
	c.add(faint, kit::lead_once(0.95));
	let pale = "rgba(238, 224, 186, 0.92)";
	c.add(ribs.flood(#{ color: pale }, #{ fill_rule: "nonzero" }));
	c.add(shade, kit::fine(ink, 0.55));
	c.add(ribs, kit::quick(ink, 0.55));
	c.add(core.flood(#{ color: pale }, #{ fill_rule: "nonzero" }));
	c.add(core.hatch(2.2, #{ angle: 0.7 }), kit::hair(ink, 0.45));
	c.add(core, kit::quick(ink, 0.7));
	c.add(dark, kit::quick(ink, 0.7));
}

// A serpent's skull from above, its nose h from the back of it, onto c: nose
// at `at`, pointing along a. The jaws lie either side, joined to nothing.
fn viper_skull(c, at, h, a) {
	let ink = kit::ink();
	let t = kit::dir(a + PI());
	let n = vec2(t.y, -t.x);
	let P = |x, y| at + n * (x * h) + t * (y * h);
	let tint = ["rgba(238, 224, 186, 0.95)", kit::wash_bone()];
	for m in [1, -1] {
		let jaw = kit::body([P.call(m * 0.07, -0.02), P.call(m * 0.27, 0.28), P.call(m * 0.43, 0.70), P.call(m * 0.38, 1.12)], |u| h * (0.022 + 0.028 * (PI() * (u ** 1.6)).sin()), 2.0);
		kit::lay(c, jaw, #{ gap: 2.2, tint: tint, extra: |s, v, p| 0.12 });
		for i in 0..9 {
			let q = kit::at(jaw, jaw.len * (0.08 + i * 0.06));
			let r = q.p - q.n * (q.w * m * 0.6);
			c.add(kit::black(new_tube(new_curve([r, r - q.n * (m * h * 0.03) + q.t * (h * 0.015), r - q.n * (m * h * 0.035) + q.t * (h * 0.05)]), |u| h * 0.009 * (1.0 - u) + 0.2), ink));
		}
		let rod = kit::body([P.call(m * 0.08, 0.20), P.call(m * 0.15, 0.55), P.call(m * 0.33, 1.02)], |u| h * 0.022 * (1.1 - 0.5 * u), 2.0);
		kit::lay(c, rod, #{ gap: 2.0, tint: tint });
		let hinge = kit::body([P.call(m * 0.13, 0.80), P.call(m * 0.26, 0.92), P.call(m * 0.38, 1.12)], |u| h * (0.030 + 0.018 * (u - 0.5).abs()), 2.0);
		kit::lay(c, hinge, #{ gap: 2.0, tint: tint, extra: |s, v, p| 0.1 });
		let fang = kit::body([P.call(m * 0.15, 0.16), P.call(m * 0.25, 0.22), P.call(m * 0.27, 0.36), P.call(m * 0.23, 0.50)], |u| h * 0.036 * (1.0 - u) ** 0.8 + 0.3, 1.5);
		kit::lay(c, fang, #{ gap: 1.8, tint: ["#f0e4c4"], rim: 0.9 });
		c.add(new_tube(kit::edge(fang, 0.1, 0.1, 0.9), 1.1).flood(#{ color: "rgba(52, 134, 92, 0.85)" }));
	}
	let wide = [0.03, 0.085, 0.10, 0.12, 0.15, 0.125, 0.10, 0.125, 0.155, 0.15, 0.11, 0.05];
	let case_ = kit::body([P.call(0, 0), P.call(0, 0.5), P.call(0, 0.98)], |u| h * kit::along(wide, u), 2.0);
	kit::lay(c, case_, #{ gap: 2.2, tint: tint, extra: |s, v, p| 0.05 + 0.5 * (1.0 - kit::ramp(v.abs(), 0.0, 0.10)) * kit::ramp(s, 0.3 * h, 0.6 * h) });
	for m in [1, -1] {
		let hole = kit::blob([P.call(m * 0.07, 0.30), P.call(m * 0.14, 0.27), P.call(m * 0.16, 0.38), P.call(m * 0.11, 0.46), P.call(m * 0.07, 0.40)]);
		c.add(kit::black(hole, ink));
		c.add(kit::black(new_ellipse(P.call(m * 0.045, 0.09), h * 0.030, h * 0.014, #{ angle: a }), ink));
	}
	let seam = [];
	for i in 0..=14 { seam.push(P.call(if i % 2 == 0 { 0.008 } else { -0.008 }, 0.30 + i * 0.045)); }
	c.add(new_polyline(seam), kit::quick(ink, 0.5));
}
