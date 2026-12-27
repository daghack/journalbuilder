// Pen and ink, as in a sketchbook: how somebody who'd gone and looked would
// get it down, and what The Moon's Own Mouth is drawn with. A line's felt
// for more than once and left where it fell; tone is hatching and nothing
// else, one way, then across where it's darker; the light side is paper.
// What's nearer is left bare of what's behind it. A little thinned ink goes
// over a shadow, now and then, and coloured ink hardly ever. It's all lit
// from the upper left. A dark is a sweep, #{ path, wide, s }: where it runs,
// how broad, how deep. A drawing of a thing is a study, #{ c, s }: its
// canvas, and its outline, to keep what's behind it out of.
// import "lib/moons_own_mouth_life" as life;

export const PEN = "#1f130d";
export const SOOT = "#150e0c";
export const LEAD = "#4b423c";
// Thinned ink: a tint is its red, green and blue. These are the pen's own.
export const BONE = "88, 66, 48";
export const SKIN = "88, 66, 48";
export const HIDE = "78, 58, 44";
export const HORN = "70, 52, 40";
export const LIT = vec2(-0.62, -0.78);
const DARK = vec2(0.62, 0.78);
const FAR = 6000.0;

fn off(k) { (random() * 2.0 - 1.0) * k }
fn pts(list) { list.map(|p| vec2(p[0], p[1])) }
fn closed(points) { new_curve(points, #{ closed: true }) }
fn sharp(points) { new_polyline(points, #{ closed: true }) }
fn about(at, k, turn) { |x, y| at + vec2(x, y).rotated(turn) * k }

fn nib(ink, size) { new_style(new_brush_style(ink, "Rough Ink", #{ brush_size: size, min_pressure: 0.06, max_pressure: 0.62, pressure_profile: "taper", pressure_wander: 0.35, pressure_wander_length: 26.0 }), new_handwriting_style(#{ stroke_warp: 0.7, stroke_warp_length: 38.0 })) }
fn pencil(size, hard) { new_style(new_brush_style(global::LEAD, "Pencil", #{ brush_size: size, min_pressure: hard * 0.5, max_pressure: hard, pressure_wander: 0.3, pressure_wander_length: 50.0 }), new_handwriting_style(#{ stroke_warp: 0.9, stroke_warp_length: 60.0 })) }
fn lead(size) { new_style(new_brush_style(global::LEAD, "Pencil", #{ brush_size: size, min_pressure: 0.12, max_pressure: 0.5, pressure_wander: 0.4 }), new_handwriting_style(#{ passes: 2, pass_end_jitter: 9.0, stroke_warp: 1.6, stroke_warp_length: 90.0 })) }
fn stick(ink, size) { new_style(new_brush_style(ink, "Charcoal", #{ brush_size: size, min_pressure: 0.10, max_pressure: 0.5, pressure_profile: "taper", pressure_wander: 0.4, pressure_wander_length: 60.0 }), new_handwriting_style(#{ pass_end_jitter: 4.0, stroke_warp: 1.4, stroke_warp_length: 55.0 })) }

// `canvas` with whatever's outside `shape` gone.
fn within(canvas, shape) { let all = new_rectangle(vec2(700.0, 950.0), global::FAR, global::FAR).append(shape); canvas.keep_bare(all, #{ reach: 0.0 }); canvas }

fn sweep(points, wide, s) { #{ path: new_curve(points), wide: wide * 1.0, s: s * 1.0 } }
// The dark round the side of `shape` away from the light, `wide` in; it's
// a little paler again right at the edge, where light comes back.
fn turning(shape, wide, s) { #{ path: shape.facing(global::DARK, #{ spread: 1.25 }), wide: wide * 1.0, s: s * 1.0 } }

fn depth_at(sweeps, p) {
	let left = 1.0;
	for w in sweeps { let d = 1.0 - w.path.distance_to(p) / w.wide; if d > 0.0 { left *= 1.0 - w.s * d * d * (3.0 - 2.0 * d); } }
	1.0 - left
}

// The tone in `shape` over its `sweeps`, hatched `gap` or so apart along
// `lie` (an angle, or a function of where), across that where it's darker,
// and across again where it's darkest. The odd stroke runs over the edge.
fn toned(shape, sweeps, gap, lie, ink) {
	let out = new_canvas(); let box = shape.bounds(); if box.width.min(box.height) < 5.0 { return out; }
	let cell = (gap * 1.5).max(4.5); let across = (box.width / cell).to_int() + 2; let known = []; known.pad(across * ((box.height / cell).to_int() + 2), -1.0); let x0 = box.min.x; let y0 = box.min.y;
	let fine = [new_path(), new_path()];
	for layer in [[0.30, 1.55, 0.0], [0.60, 1.65, 0.55], [0.82, 1.6, -0.60]] {
		let turn = layer[2]; let way = if type_of(lie) == "Fn" { |p| lie.call(p) + turn } else { lie + turn };
		for l in shape.hatch(gap * layer[1], #{ angle: way, roughness: gap * 0.55 }).subpaths() {
			let long = l.length(); if long < gap { continue; }
			let n = (long / 7.0).to_int().max(2); let need = layer[0] + off(0.10); let run = []; let done = []; let miss = 0;
			for q in l.points_along(n) {
				let e = q.position; let at = ((e.x - x0) / cell).to_int() + across * ((e.y - y0) / cell).to_int(); let t = known[at];
				if t < 0.0 { t = depth_at(sweeps, e); known[at] = t; }
				if t > need { run.push(e); miss = 0; } else if run.len() > 0 { miss += 1; if miss > 1 { done.push(run); run = []; miss = 0; } }
			}
			if run.len() > 0 { done.push(run); }
			for r in done { let m = r.len(); if m < 2 { continue; } let a = r[0]; let b = r[m - 1]; let on = (b - a).normalized(); let o = [a - on * 3.5 * random()]; if m > 4 { o.push(r[m / 2] + vec2(-on.y, on.x) * off(1.0)); } o.push(b + on * (if random() < 0.12 { 9.0 } else { 3.5 }) * random()); fine[(random() * 2.0).to_int()].append(new_curve(o)); }
		}
	}
	for (p, i) in fine { if !p.is_empty { out.add(p, nib(ink, [0.40, 0.52][i])); } }
	out
}

// `shape` drawn: toned, and its deepest shadow gone over with thinned ink of
// `tint`. o: gap (4), lie (0.8), ink, wash (0.16, how strong; 0, none).
fn drawn(shape, tint, sweeps, o) {
	let out = new_canvas(); let a = o.wash ?? 0.16;
	if a > 0.0 { let wet = new_canvas(); for w in sweeps { if w.s < 0.78 { continue; } for l in w.path.subpaths() { if l.length() > 8.0 { wet.add(new_tube(l, w.wide * 0.95, #{ caps: "round" }).flood(#{ color: `rgba(${tint}, ${a})` }, #{ texture: "wash", ragged: 1.5 })); } } } out.add(within(wet, shape)); }
	out.add(toned(shape, sweeps, o.gap ?? 4.0, o.lie ?? 0.8, o.ink ?? global::PEN));
	out
}

// Its outline: gone round in short pulls that miss each other a little and
// run past the corners, again on the side in shadow, and here and there
// not at all in the light.
fn edged(shape, size) {
	let out = new_canvas(); let w = (size * 0.40).max(0.5).min(0.95);
	let pull = |l, slip, least, most, skip, heavy| {
		let long = l.length(); if long < 4.0 { return; }
		let n = (long / 6.0).to_int().max(3); let all = l.points_along(n); let i = 0;
		while i < n - 1 { let step = least + (random() * (most - least)).to_int(); let e = vec2(off(slip), off(slip)); let g = vec2(off(slip), off(slip)); let run = []; let last = (i + step).min(n); for j in i..last { let u = (j - i) / (last - i).max(1); run.push(all[j].position + e + (g - e) * u); }
			if run.len() > 1 && random() >= skip { let m = run.len(); let on = (run[m - 1] - run[m - 2]).normalized(); run.push(run[m - 1] + on * 6.0 * random()); out.add(new_curve(run), nib(global::PEN, heavy * random_range(0.75, 1.15))); }
			i += (step - 2).max(1); }
	};
	for l in shape.subpaths() { pull.call(l, 0.8, 10, 40, 0.05, w * 0.8); pull.call(l, 2.4, 8, 26, 0.62, w * 0.55); }
	for l in shape.facing(global::DARK, #{ spread: 1.2 }).subpaths() { pull.call(l, 1.2, 8, 30, 0.12, w * 1.35); }
	out
}
fn line(points, size) { new_canvas().add(new_curve(points), nib(global::PEN, size * 0.42)) }
// One thing made of `shape`, drawn and edged.
fn study(shape, tint, sweeps, o, size) { let c = drawn(shape, tint, sweeps, o); c.add(edged(shape, size)); #{ c: c, s: shape } }

// The dark behind something, hatched in fast and slanting, about `at`,
// `wide` by `high`; `k`, how dark.
fn ground(at, wide, high, k) {
	let out = new_canvas(); let sets = [new_path(), new_path()]; let way = vec2(0.60, -0.80); let side = vec2(0.80, 0.60);
	let reach = (wide + high) * 0.5; let v = -reach;
	while v < reach { let u = -reach; let row = at + side * v; while u < reach { let l = random_range(50.0, 150.0); let c = row + way * (u + l / 2.0); let d = (((c.x - at.x) / (wide * 0.5)) ** 2 + ((c.y - at.y) / (high * 0.5)) ** 2) ** 0.5; if d < random_range(0.65, 1.0) && random() < 0.55 + 0.45 * k { let e = way.rotated(off(0.05)) * l * 0.5; sets[(random() * 2.0).to_int()].append(new_curve([c - e, c + side * off(2.0), c + e])); } u += l * 0.92; } v += random_range(6.0, 9.0) / k; }
	for (p, i) in sets { if !p.is_empty { out.add(p, nib(global::PEN, [0.45, 0.60][i])); } }
	out
}

// ---- along a limb ----

// What `list` ([how far along, how much], ...) says at `t`.
fn told(list, t) { let was = list[0]; if t <= was[0] { return was[1]; } for e in list { if t <= e[0] { let u = (t - was[0]) / (e[0] - was[0]).max(0.0001); u = u * u * (3.0 - 2.0 * u); return was[1] + (e[1] - was[1]) * u; } was = e; } was[1] }
fn eased(wide, t) { let n = wide.len() - 1; let f = (t * n).max(0.0).min(n * 1.0); let i = f.to_int().min(n - 1); let u = f - i; u = u * u * (3.0 - 2.0 * u); wide[i] + (wide[i + 1] - wide[i]) * u }
// A band along `l`: `left` and `right`, how far out it goes either side at t.
fn band(l, left, right, n) {
	let a = []; let b = []; for (q, i) in l.points_along(n) { let up = vec2(0.0, 1.0).rotated(q.angle); let t = i / (n - 1.0); a.push(q.position - up * left.call(t)); b.push(q.position + up * right.call(t)); }
	b.reverse(); let end = l.point_at(l.length()); let on = vec2(1.0, 0.0).rotated(end.angle); let r = left.call(1.0).min(right.call(1.0)); let tip = [end.position + on * r * 0.75];
	closed(a + tip + b)
}
// Down it, `k` of its width off its middle toward the shadow, or below 0,
// the light.
fn flank(l, thick, k) {
	let out = [];
	for (q, i) in l.points_along(16) { let up = vec2(0.0, 1.0).rotated(q.angle); let w = thick.call(i / 15.0); let s = if up.dot(global::DARK) > 0.0 { 1.0 } else { -1.0 }; out.push(q.position + up * s * w * k); }
	out
}
// The way across it, bowed as something round is.
fn round_it(l, slant) {
	let at = l.points_along(8); let b = l.bounds(); let x0 = b.min.x - 160.0; let y0 = b.min.y - 160.0; let cell = 11.0; let across = ((b.width + 320.0) / cell).to_int() + 1; let down = ((b.height + 320.0) / cell).to_int() + 1;
	let known = []; known.pad(across * down, 99.0);
	|p| {
		let i = ((p.x - x0) / cell).to_int() + across * ((p.y - y0) / cell).to_int(); let a = if i >= 0 && i < across * down { known[i] } else { 99.0 };
		if a > 90.0 { let best = 1e9; for q in at { let d = q.position.distance(p); if d < best { best = d; a = q.angle; } } if i >= 0 && i < across * down { known[i] = a; } }
		a + slant
	}
}
// Joints, their corners taken off by `r`.
fn bent(joints, r) { let n = joints.len(); let o = [joints[0]]; for i in 1..n - 1 { let b = joints[i]; o.push(b + (joints[i - 1] - b).normalized() * r); o.push(b + (joints[i + 1] - b).normalized() * r); } o.push(joints[n - 1]); new_curve(o) }
fn how_far(l, p) { let best = 1e9; let t = 0.0; for (q, i) in l.points_along(61) { let d = q.position.distance(p); if d < best { best = d; t = i / 60.0; } } t }

// Something round along `spine`, `wide` along it: a pole, a rib, a shin. o:
// gap, wash, cords (0, how many run down it under the skin), hollow (a
// sweep or two more).
fn limb(spine, wide, tint, o) {
	let l = new_curve(spine); let w = 0.0; for x in wide { w = w.max(x); } let thick = |t| eased(wide, t);
	let shape = new_tube(l, thick, #{ caps: "round" }); let dark = [sweep(flank(l, thick, 0.40), w * 0.50, 0.92), sweep(flank(l, thick, -0.5), w * 0.12, 0.35)] + (o.hollow ?? []); let ins = new_canvas();
	for i in 0..(o.cords ?? 0) { let k = [0.10, -0.16, 0.26][i % 3]; let a = (random() * 4.0).to_int(); let r = flank(l, |t| thick.call(t) * (1.0 + 0.5 * (t * 7.0 + i).sin()), k).extract(a..a + 9 + (random() * 3.0).to_int()); dark.push(sweep(r.map(|q| q + global::DARK * w * 0.05), w * 0.13, 0.55)); ins.add(line(r, (w * 0.022).max(0.8).min(2.0))); }
	let c = drawn(shape, tint, dark, #{ gap: o.gap ?? 3.6, lie: round_it(l, 1.3), wash: o.wash ?? 0.34, lights: [sweep(flank(l, thick, -0.24), w * 0.08, 0.5)] });
	c.add(within(ins, shape)); c.add(edged(shape, (w * 0.04).max(1.0).min(2.2)));
	#{ c: c, s: shape }
}

// An arm with nothing much on it: shoulder, elbow, wrist, `w` across at the
// top. The cords in the forearm, the point of the elbow, the knob of the
// wrist. o: tint, thin (1), gap.
fn arm(shoulder, elbow, wrist, w, o) {
	let l = bent([shoulder, elbow, wrist], w * 0.42); let e = how_far(l, elbow); let thin = o.thin ?? 1.0;
	let outward = if (elbow - shoulder).x * (wrist - elbow).y - (elbow - shoulder).y * (wrist - elbow).x > 0.0 { true } else { false };
	let f = |u| e + (1.0 - e) * u;
	let outer = [[0.0, 0.50], [e * 0.38, 0.54 * thin], [e * 0.75, 0.40 * thin], [e * 0.95, 0.40], [f.call(0.04), 0.47], [f.call(0.16), 0.45 * thin], [f.call(0.34), 0.46 * thin], [f.call(0.66), 0.31 * thin], [f.call(0.88), 0.235], [f.call(0.95), 0.30], [1.0, 0.25]];
	let inner = [[0.0, 0.46], [e * 0.30, 0.44 * thin], [e * 0.62, 0.48 * thin], [e * 0.92, 0.34 * thin], [f.call(0.06), 0.34], [f.call(0.24), 0.45 * thin], [f.call(0.5), 0.36 * thin], [f.call(0.8), 0.24], [f.call(0.94), 0.25], [1.0, 0.23]];
	let o_at = |t| told(outer, t) * w; let i_at = |t| told(inner, t) * w; let left = if outward { o_at } else { i_at }; let right = if outward { i_at } else { o_at };
	let thick = |t| o_at.call(t) + i_at.call(t); let shape = band(l, left, right, 44);
	let run = |k0, k1, a, b| { let r = []; for i in 0..9 { let t = a + (b - a) * i / 8.0; let q = l.point_at(t * l.length()); let up = vec2(0.0, 1.0).rotated(q.angle) * (if outward { -1.0 } else { 1.0 }); let k = k0 + (k1 - k0) * i / 8.0; r.push(q.position + up * w * k); } r };
	let dark = [sweep(flank(l, thick, 0.37), w * 0.40, 0.92), sweep(run.call(0.10, 0.22, e * 0.15, e * 0.92), w * 0.12, 0.6), sweep(run.call(0.20, -0.06, f.call(0.05), f.call(0.72)), w * 0.10, 0.62), sweep(run.call(-0.16, -0.04, f.call(0.30), f.call(0.94)), w * 0.07, 0.5), sweep(run.call(0.30, 0.10, e * 0.96, f.call(0.10)), w * 0.13, 0.65)];
	let c = drawn(shape, o.tint ?? global::SKIN, dark, #{ gap: o.gap ?? 3.8, lie: round_it(l, 1.28), wash: o.wash ?? 0.34, lights: [sweep(run.call(0.36, 0.33, e * 0.97, f.call(0.10)), w * 0.06, 0.6), sweep(flank(l, thick, -0.25).extract(1..14), w * 0.05, 0.4)] });
	let ins = new_canvas();
	for r in [run.call(0.13, 0.24, e * 0.2, e * 0.9), run.call(0.23, -0.04, f.call(0.06), f.call(0.70)), run.call(-0.14, -0.03, f.call(0.45), f.call(0.96)), run.call(0.06, 0.05, f.call(0.68), f.call(0.98)), run.call(-0.10, 0.02, e * 0.1, e * 0.5)] { ins.add(line(r, (w * 0.022).max(0.9).min(2.2))); }
	for k in [0.12, -0.06] { let v = []; for i in 0..8 { let t = f.call(0.12 + 0.11 * i); let q = l.point_at(t * l.length()); v.push(q.position + vec2(0.0, 1.0).rotated(q.angle) * w * (k * (1.0 - i * 0.08) + 0.03 * (i * 1.9 + k * 9.0).sin())); } ins.add(line(v, 0.8)); }
	let el = l.point_at(e * l.length()); for i in 0..4 { let up = vec2(0.0, 1.0).rotated(el.angle) * (if outward { -1.0 } else { 1.0 }); let on = vec2(1.0, 0.0).rotated(el.angle); let m = el.position + up * w * (0.40 - 0.07 * i); ins.add(line([m - on * w * (0.13 + 0.02 * i), m + up * w * 0.03, m + on * w * (0.13 + 0.02 * i)], 1.0)); }
	c.add(within(ins, shape)); c.add(edged(shape, (w * 0.032).max(1.2).min(2.6)));
	#{ c: c, s: shape }
}

// ---- horn, bone and claw ----

// A horn along `spine`, `wide` at the root, ridged close by the root and
// wider further out.
fn horn(spine, wide, tint, gap) {
	let l = new_curve(spine); let long = l.length();
	let at = []; let d = wide * 0.14; let step = wide * 0.115; while d < long * 0.93 { at.push(d); step *= 1.05; d += step * (0.75 + 0.5 * random()); }
	let base = |t| wide * (1.0 - t) ** 0.72 + 0.8;
	let thick = |t| { let dd = t * long; let b = 0.0; for a in at { let x = (dd - a).abs() / (wide * 0.06); if x < 1.0 { b = 1.0 - x; } } (wide * (1.0 - t) ** 0.72 + 0.8) * (0.965 + 0.055 * b) };
	let shape = new_tube(l, thick, #{ caps: "round" }); let dark = [sweep(flank(l, base, 0.38), wide * 0.60, 0.95), sweep(flank(l, base, 0.2).extract(0..10), wide * 0.6, 0.35)]; let rings = new_canvas();
	for a in at { let q = l.point_at(a); let w = base.call(a / long); let up = vec2(0.0, 1.0).rotated(q.angle); let on = vec2(1.0, 0.0).rotated(q.angle); let c = |k| [q.position - up * w * 0.5 + on * k, q.position - up * w * 0.22 + on * (w * 0.09 + k + off(w * 0.02)), q.position + up * w * 0.2 + on * (w * 0.11 + k), q.position + up * w * 0.5 + on * k]; dark.push(sweep(c.call(w * 0.03), (w * 0.075).max(2.4), 0.45)); rings.add(line(c.call(0.0), (w * 0.026).max(0.8).min(2.0))); if w > 18.0 && random() < 0.6 { rings.add(line(c.call(w * 0.035), 0.7)); } }
	for i in 0..(long / 26.0).to_int() { let t = random() * 0.8; let q = l.point_at(t * long); let up = vec2(0.0, 1.0).rotated(q.angle) * off(base.call(t) * 0.36); let e = l.point_at((t + 0.05) * long); rings.add(line([q.position + up, e.position + up], 0.7)); }
	let c = drawn(shape, tint, dark, #{ gap: gap, lie: round_it(l, 1.35), wash: 0.42, lights: [sweep(flank(l, base, -0.24).extract(0..13), wide * 0.07, 0.42)] });
	c.add(within(rings, shape)); c.add(edged(shape, (wide * 0.026).max(1.1).min(2.4)));
	#{ c: c, s: shape }
}

fn claw(a, b, c, wide) {
	let l = new_curve([a, b, c]); let thick = |t| wide * (1.0 - t) ** 0.62 + 0.5; let shape = new_tube(l, thick, #{ caps: "round" });
	study(shape, global::HORN, [sweep(flank(l, thick, 0.28), wide * 0.55, 0.95), sweep([a, a + (b - a) * 0.12], wide * 0.4, 0.5)], #{ gap: 2.6, wash: 0.5, lie: (c - a).angle() + 0.1, lights: [sweep(flank(l, thick, -0.2), wide * 0.10, 0.75)] }, (wide * 0.06).max(1.0).min(2.0))
}

// A tooth on a gum from `a` to `b`, ending at `tip`. `plain`: with room on
// it to write.
fn tooth(a, b, tip, plain) {
	let mid = (a + b) * 0.5; let wide = (b - a).length(); let long = (tip - mid).length();
	let bow = |f| f + (tip - f) * 0.5 + (f - mid) * 0.36;
	let whole = sharp(new_curve([a, bow.call(a), tip]).points_along(12).map(|q| q.position) + new_curve([tip, bow.call(b), b]).points_along(12).map(|q| q.position));
	let shady = if (b - a).dot(global::DARK) > 0.0 { b } else { a }; let other = a + b - shady;
	let c = new_canvas(); c.add(drawn(whole, global::BONE, [sweep([shady, bow.call(shady), tip], wide * (if plain { 0.34 } else { 0.55 }), 0.85), sweep([a, b], long * (if plain { 0.10 } else { 0.24 }), 0.7)], #{ gap: (wide * 0.08).max(2.4).min(3.6), wash: 0.26, lie: (tip - mid).angle() + 0.12, lights: [sweep([mid + (other - mid) * 0.35 + (tip - mid) * 0.25, mid + (other - mid) * 0.28 + (tip - mid) * 0.75], wide * 0.10, 0.8)] }));
	for i in 0..(if wide > 24.0 { 3 } else { 1 }) { let f = a + (b - a) * (0.25 + 0.5 * random()); if !plain { c.add(line([f + (tip - f) * 0.05, f + (tip - f) * (0.3 + 0.35 * random()) + vec2(off(1.5), 0.0)], 0.8)); } }
	let size = (wide * 0.035).max(1.0).min(2.2); c.add(new_curve([shady, bow.call(shady), tip]), nib(global::PEN, size * 0.7)); c.add(new_curve([other, bow.call(other), tip]), nib(global::PEN, size * 0.4));
	#{ c: c, s: whole }
}

// A goat's skull from the front, `k` from the poll to its teeth, with
// `horns` as spines out from the right of its head; its jaw hung `gape`
// open and more teeth than a goat has.
fn skull(at, k, turn, horns, gape) {
	let out = new_canvas(); let p = about(at, k, turn); let gap = (k * 0.0085).max(3.0).min(4.4); let whole = new_path();
	let both = |half| { let all = half.map(|q| p.call(q[0], q[1])); for i in 0..half.len() { let q = half[half.len() - 1 - i]; if q[0] != 0.0 { all.push(p.call(-q[0], q[1])); } } all };
	let far = |side| if vec2(side, 0.0).rotated(turn).x > 0.0 { 1.0 } else { 0.62 };
	let sw = |list, side, wide, s| sweep(list.map(|q| p.call(q[0] * side, q[1])), wide * k, s * far.call(side));
	for side in [-1.0, 1.0] { let h = horn(horns.map(|q| p.call(q[0] * side, q[1])), k * 0.165, global::HORN, gap); out.add(h.c); whole = if side < 0.0 { h.s } else { whole.union(h.s) }; }
	// The jaw, behind.
	let g = gape;
	let jaw = closed(both.call([[0.0, 0.93 + g], [0.05, 0.94 + g], [0.085, 0.84 + g], [0.12, 0.62 + g * 0.7], [0.20, 0.30], [0.27, 0.16], [0.17, 0.30], [0.075, 0.60 + g * 0.6], [0.0, 0.70 + g]]));
	let throat = closed(both.call([[0.0, 0.72], [0.09, 0.62], [0.15, 0.42], [0.10, 0.66 + g * 0.7], [0.05, 0.80 + g], [0.0, 0.82 + g]]));
	out.add(throat.flood(#{ color: global::SOOT }, #{ ragged: 1.0 }));
	out.add(drawn(jaw, global::BONE, [turning(jaw, k * 0.07, 0.9), sw.call([[0.20, 0.30], [0.11, 0.62 + g * 0.7]], 1.0, 0.07, 0.8), sw.call([[0.20, 0.30], [0.11, 0.62 + g * 0.7]], -1.0, 0.07, 0.8)], #{ gap: gap, lie: turn + 0.5 }), #{ covers: jaw, reach: 0.0 });
	out.add(edged(jaw, k * 0.0055)); whole = whole.union(jaw).union(throat);
	for i in 0..6 { let x = -0.055 + 0.022 * i; { let t = tooth(p.call(x - 0.011, 0.865 + g), p.call(x + 0.011, 0.865 + g), p.call(x * 1.35, 0.79 + g - 0.02 * (i % 2)), false); out.add(t.c, #{ covers: t.s, reach: 0.0 }); whole = whole.union(t.s); } }
	for side in [-1.0, 1.0] { { let t = tooth(p.call(side * 0.062, 0.87 + g), p.call(side * 0.094, 0.84 + g), p.call(side * 0.125, 0.66 + g), false); out.add(t.c, #{ covers: t.s, reach: 0.0 }); whole = whole.union(t.s); } }
	// And the head.
	let head = closed(both.call([[0.0, -0.43], [0.13, -0.40], [0.235, -0.30], [0.235, -0.19], [0.315, -0.135], [0.350, -0.02], [0.325, 0.075], [0.265, 0.125], [0.235, 0.21], [0.215, 0.33], [0.155, 0.45], [0.118, 0.59], [0.112, 0.73], [0.080, 0.83], [0.032, 0.855], [0.0, 0.79]]));
	let dark = [turning(head, k * 0.13, 0.75), sw.call([[0.0, 0.30], [0.0, 0.46]], 1.0, 0.03, 0.5)];
	let pale = [];
	for side in [-1.0, 1.0] {
		for d in [
			[[[0.225, -0.31], [0.205, -0.21], [0.15, -0.16]], 0.085, 0.9], [[[0.10, -0.37], [0.16, -0.31], [0.13, -0.24]], 0.07, 0.55],
			[[[0.155, -0.10], [0.165, 0.02], [0.215, 0.115]], 0.055, 0.75], [[[0.10, -0.02], [0.115, 0.10], [0.105, 0.22]], 0.06, 0.45],
			[[[0.255, 0.14], [0.175, 0.20], [0.13, 0.34], [0.095, 0.46]], 0.075, 0.95], [[[0.21, 0.34], [0.15, 0.44], [0.105, 0.60], [0.10, 0.74]], 0.06, 0.8],
			[[[0.048, 0.10], [0.060, 0.28], [0.062, 0.44]], 0.035, 0.7], [[[0.32, 0.09], [0.24, 0.13]], 0.05, 0.6], [[[0.05, 0.78], [0.085, 0.80]], 0.04, 0.7],
		] { dark.push(sw.call(d[0], side, d[1], d[2])); }
		for c in [[[[0.27, -0.128], [0.325, -0.06], [0.325, 0.03]], 0.020, 0.85], [[[0.20, 0.135], [0.215, 0.24], [0.19, 0.33]], 0.016, 0.6], [[[0.028, 0.02], [0.034, 0.20], [0.030, 0.40]], 0.022, 0.75], [[[0.05, -0.33], [0.06, -0.20], [0.05, -0.10]], 0.05, 0.4], [[[0.082, 0.56], [0.092, 0.70]], 0.014, 0.6]] { let w = sw.call(c[0], side, c[1], c[2]); w.s = c[2] * (if far.call(side) == 1.0 { 0.55 } else { 1.0 }); pale.push(w); }
	}
	whole = whole.union(head);
	out.add(drawn(head, global::BONE, dark, #{ gap: gap, wash: 0.30, lights: pale, lie: |q| { let d = (q - at).rotated(-turn) / k; turn + 0.25 + d.x * 2.2 + (if d.y > 0.1 { 0.5 } else { 0.0 }) } }), #{ covers: head, reach: 0.0 });
	for side in [-1.0, 1.0] {
		let q = |x, y| p.call(x * side, y);
		// The sockets, and a rim to each.
		let rim = closed([q.call(0.185, -0.045), q.call(0.215, -0.115), q.call(0.278, -0.118), q.call(0.318, -0.045), q.call(0.305, 0.045), q.call(0.245, 0.080), q.call(0.195, 0.045)]);
		let hole = closed([q.call(0.202, -0.035), q.call(0.228, -0.092), q.call(0.275, -0.094), q.call(0.300, -0.035), q.call(0.288, 0.030), q.call(0.242, 0.058), q.call(0.206, 0.028)]);
		out.add(edged(rim, k * 0.0045));
		out.add(hole.flood(#{ color: global::SOOT }, #{ soft: k * 0.012 })); out.add(hole.flood(#{ color: global::SOOT }, #{ ragged: 1.0 }));
		out.add(new_curve([q.call(0.195, -0.03), q.call(0.225, -0.10), q.call(0.28, -0.10), q.call(0.31, -0.03)]), nib(global::PEN, k * 0.007));
		// The nose, and the bones either side of it.
		let nose = sharp(new_curve([q.call(0.0, 0.525), q.call(0.030, 0.465), q.call(0.062, 0.50), q.call(0.078, 0.60), q.call(0.066, 0.70), q.call(0.028, 0.765), q.call(0.0, 0.75)]).points_along(26).map(|e| e.position));
		out.add(nose.flood(#{ color: global::SOOT }, #{ ragged: 0.8 })); out.add(nose, nib(global::PEN, k * 0.006));
		out.add(new_tube([q.call(0.014, 0.57), q.call(0.030, 0.66), q.call(0.018, 0.73)], [k * 0.004, k * 0.013, k * 0.004]).flood(#{ color: "#8d7856" }, #{ grain: 0.4 }));
		// Sutures, holes for nerves, the crest of the cheek.
		let seam = |list, size, wag| { let c = new_curve(list.map(|e| q.call(e[0], e[1]))); let n = (c.length() / (k * 0.011)).to_int().max(4); let o = []; for (e, i) in c.points_along(n) { o.push(e.position + vec2(0.0, 1.0).rotated(e.angle) * k * wag * (if i % 2 == 0 { 1.0 } else { -1.0 }) * random()); } out.add(new_polyline(o), nib(global::PEN, k * size * 0.62)); };
		seam.call([[0.0, -0.13], [0.06, -0.15], [0.13, -0.19], [0.20, -0.22]], 0.0045, 0.006);
		seam.call([[0.0, 0.055], [0.040, 0.075], [0.052, 0.20], [0.060, 0.36], [0.040, 0.48]], 0.0042, 0.0018);
		seam.call([[0.052, 0.12], [0.12, 0.13], [0.17, 0.09], [0.19, 0.05]], 0.0038, 0.004);
		seam.call([[0.17, 0.10], [0.16, 0.22], [0.105, 0.34], [0.085, 0.47]], 0.0040, 0.003);
		for h in [[0.095, -0.035, 0.013], [0.155, 0.355, 0.011], [0.088, 0.62, 0.006]] { let c = q.call(h[0], h[1]); out.add(new_ellipse(c, k * h[2], k * h[2] * 0.7, #{ angle: turn + 0.6 }).flood(#{ color: global::SOOT }, #{ ragged: 0.6 })); out.add(line([c, c + (q.call(h[0] + 0.012, h[1] + 0.075) - c)], k * 0.006)); }
		for i in 0..4 { out.add(line([q.call(0.222 - 0.012 * i, 0.27 + 0.045 * i), q.call(0.206 - 0.012 * i, 0.285 + 0.045 * i), q.call(0.196 - 0.012 * i, 0.31 + 0.045 * i)], k * 0.006)); }
		// Fangs, up out of where a goat hasn't any.
		{ let t = tooth(q.call(0.060, 0.80), q.call(0.104, 0.745), q.call(0.128, 0.985), false); out.add(t.c, #{ covers: t.s, reach: 0.0 }); whole = whole.union(t.s); }
		{ let t = tooth(q.call(0.018, 0.835), q.call(0.046, 0.832), q.call(0.036, 0.925), false); out.add(t.c, #{ covers: t.s, reach: 0.0 }); whole = whole.union(t.s); }
	}
	let seam = []; for i in 0..=34 { let y = -0.42 + 0.475 * i / 34.0; seam.push(p.call(0.006 * (if i % 2 == 0 { 1.0 } else { -1.0 }) * random() + 0.004 * (i * 0.7).sin(), y)); } out.add(new_polyline(seam), nib(global::PEN, k * 0.0032));
	out.add(line([p.call(0.0, 0.06), p.call(0.003, 0.25), p.call(-0.002, 0.52)], k * 0.0055));
	// Cracks and pits.
	for c in [[[-0.05, -0.42], [-0.075, -0.34], [-0.055, -0.27], [-0.09, -0.20], [-0.08, -0.13]], [[-0.055, -0.27], [-0.02, -0.235], [-0.012, -0.19]], [[0.16, 0.30], [0.12, 0.36], [0.13, 0.42]]] { out.add(new_polyline(c.map(|e| p.call(e[0] + off(0.004), e[1]))), nib(global::PEN, k * 0.0034)); }
	for i in 0..70 { let x = off(0.22); let y = random_range(-0.36, 0.6); let e = p.call(x * (1.0 - 0.5 * y.max(0.0)), y); if head.contains(e) { out.add(new_circle(e, k * (0.0012 + 0.0024 * random())).flood(#{ color: "rgba(26, 16, 12, 0.6)" })); } }
	out.add(edged(head, k * 0.0065));
	#{ c: out, s: whole }
}

// ---- hands ----

// A finger from its knuckle through its joints to its tip, `w` across at
// the knuckle, the soft of it toward `inside` (1 or -1, which side of the
// way it's going). o: tint, nail (how far it's grown past the end, or -1
// for a claw), gap.
fn finger(joints, w, inside, o) {
	let l = bent(joints, w * 0.30); let long = l.length(); let n = joints.len(); let gap = o.gap ?? (w * 0.07).max(2.6).min(3.8);
	let at = []; for i in 1..n - 1 { at.push(how_far(l, joints[i])); } let a = at[0]; let b = if at.len() > 1 { at[1] } else { a + (1.0 - a) * 0.62 };
	let back = [[0.0, 0.50], [a * 0.5, 0.39], [a * 0.90, 0.46], [a, 0.485], [a + (b - a) * 0.5, 0.36], [b, 0.415], [b + (1.0 - b) * 0.5, 0.34], [1.0, 0.24]];
	let soft = [[0.0, 0.46], [a * 0.55, 0.50], [a, 0.40], [a + (b - a) * 0.5, 0.455], [b, 0.355], [b + (1.0 - b) * 0.55, 0.42], [1.0, 0.27]];
	let b_at = |t| told(back, t) * w; let s_at = |t| told(soft, t) * w; let left = if inside > 0.0 { b_at } else { s_at }; let right = if inside > 0.0 { s_at } else { b_at };
	let thick = |t| b_at.call(t) + s_at.call(t); let shape = band(l, left, right, 34); let whole = shape.copy(); let out = new_canvas();
	let end = l.point_at(long); let on = vec2(1.0, 0.0).rotated(end.angle); let up = vec2(0.0, 1.0).rotated(end.angle) * (inside * -1.0); let nail = o.nail ?? 0.3;
	if nail < 0.0 { let q = claw(end.position - on * w * 0.10, end.position + on * w * 0.55 + up * w * 0.10, end.position + on * w * 1.15 - up * w * 0.12, w * 0.42); out.add(q.c); whole = whole.union(q.s); }
	let dark = [sweep(flank(l, thick, 0.36), w * 0.36, 0.92)]; let ins = new_canvas(); let pale = [sweep(flank(l, thick, -0.22).extract(1..14), w * 0.06, 0.32)];
	for (t, i) in at { let q = l.point_at(t * long); let u = vec2(0.0, 1.0).rotated(q.angle) * (inside * -1.0); let g = vec2(1.0, 0.0).rotated(q.angle); let h = b_at.call(t);
		// The loose skin over it, and the hollow either side.
		let c = q.position + u * h * 0.30; for r in [0.34, 0.24, 0.13] { for s in [-1.0, 1.0] { ins.add(line([c + g * s * w * r + u * h * 0.62, c + g * s * w * (r + 0.05) + u * off(1.0), c + g * s * w * r - u * h * 0.62], (w * 0.018).max(0.7).min(1.5))); } }
		for s in [-1.0, 1.0] { dark.push(sweep([c + g * s * w * 0.44 + u * h * 0.5, c + g * s * w * 0.40 - u * h * 0.5], w * 0.15, 0.42)); }
		dark.push(sweep([q.position - u * w * 0.36 - g * w * 0.05, q.position - u * w * 0.14], w * 0.09, 0.7)); ins.add(line([q.position - u * w * 0.42, q.position - u * w * 0.16 + g * w * 0.03], (w * 0.03).max(0.9)));
		pale.push(sweep([c - g * w * 0.12 + global::LIT * w * 0.10, c + g * w * 0.12 + global::LIT * w * 0.10], w * 0.08, 0.6)); }
	out.add(drawn(shape, o.tint ?? global::SKIN, dark, #{ gap: gap, lie: round_it(l, 1.25), wash: o.wash ?? 0.34, lights: pale }), #{ covers: shape, reach: 0.0 });
	out.add(within(ins, shape));
	if nail >= 0.0 {
		// The nail, long and ridged and dirty under the end.
		let m = end.position - on * w * 0.30 + up * w * 0.05; let r = w * 0.23; let e = w * (0.42 + nail);
		let plate = closed([m - on * w * 0.10, m + up * r * 0.85, m + on * e * 0.7 + up * r, m + on * (e + off(w * 0.05)) + up * r * 0.35, m + on * (e - w * 0.02) - up * r * 0.45, m + on * e * 0.7 - up * r, m - up * r * 0.85]);
		out.add(drawn(plate, "150, 116, 74", [turning(plate, r * 0.9, 0.8), sweep([m + on * e * 0.62 + up * r, m + on * e * 0.62 - up * r], w * 0.09, 0.8)], #{ gap: 2.5, wash: 0.3, lie: end.angle + 0.05 }), #{ covers: plate, reach: 0.0 }); out.add(edged(plate, (w * 0.03).max(0.9).min(1.6)));
		whole = whole.union(plate);
	}
	out.add(edged(shape, (w * 0.035).max(1.7).min(2.4)));
	#{ c: out, s: whole }
}

// The back of a hand on its wrist at `at`, turned `turn` (0, fingers up),
// `reach` from the wrist to its longest tip. `fingers`: each [where its
// knuckle is, across and up; which way it points, 0 straight on; how long;
// how it bends], in order; `shut` the knuckles of those folded under. o:
// tint, w (0.105, how thick they are), wrist (0.105, half), nail.
fn hand(at, turn, reach, fingers, shut, o) {
	let out = new_canvas(); let p = |x, y| at + vec2(x, y).rotated(turn) * reach; let w = (o.w ?? 0.105) * reach; let half = o.wrist ?? 0.105; let tint = o.tint ?? global::SKIN; let whole = ();
	let all = fingers.map(|f| [f[0], f[1]]) + shut; all.sort(|a, b| if a[0] < b[0] { -1 } else { 1 });
	// Folded ones: the first bone of each, end on.
	for k in shut { let c = p.call(k[0], k[1] - 0.030); let o = []; for i in 0..8 { let a = i * 0.785; o.push(c + vec2(a.cos() * 0.050, a.sin() * 0.052).rotated(turn) * reach); } let bump = closed(o); let q = study(bump, tint, [turning(bump, reach * 0.05, 0.9), sweep([p.call(k[0] - 0.05, k[1]), p.call(k[0] + 0.05, k[1])], reach * 0.03, 0.8)], #{ gap: 2.8 }, 1.4); out.add(q.c, #{ covers: q.s, reach: 0.0 }); whole = if whole == () { q.s } else { whole.union(q.s) }; }
	let order = []; for i in 0..fingers.len() { if i % 2 == 0 { order.push(i); } } for i in 0..fingers.len() { if i % 2 == 1 { order.push(i); } }
	for i in order { let f = fingers[i]; let d = vec2(0.0, -1.0).rotated(turn + f[2]); let s = vec2(-d.y, d.x) * f[4]; let r = p.call(f[0], f[1]); let l = f[3] * reach;
		let q = finger([r, r + d * l * 0.45 + s * l * 0.10, r + d * l * 0.76 + s * l * 0.07, r + d * l - s * l * 0.03], w * (if f.len() > 5 { f[5] } else { 1.0 }), if f[4] < 0.0 { 1.0 } else { -1.0 }, #{ tint: tint, nail: o.nail ?? 0.3 });
		out.add(q.c, #{ covers: q.s, reach: 0.0 }); whole = if whole == () { q.s } else { whole.union(q.s) }; }
	let edge = [p.call(-half, 0.03), p.call(-half * 1.02, -0.06), p.call(-half * 1.45, -0.18)]; let first = all[0]; let last = all[all.len() - 1]; edge.push(p.call(first[0] - 0.062, first[1] + 0.10));
	for k in all { edge.push(p.call(k[0] - 0.045, k[1] + 0.004)); edge.push(p.call(k[0], k[1] - 0.030)); edge.push(p.call(k[0] + 0.045, k[1] + 0.004)); }
	edge.push(p.call(last[0] + 0.062, last[1] + 0.10)); for q in [[half * 1.40, -0.18], [half * 1.02, -0.06], [half, 0.03]] { edge.push(p.call(q[0], q[1])); }
	let back = closed(edge); let dark = [turning(back, reach * 0.11, 0.85), sweep([p.call(-half, -0.015), p.call(0.0, 0.0), p.call(half, -0.015)], reach * 0.035, 0.45)]; let ins = new_canvas(); let pale = [];
	for (k, i) in all { let r = p.call(k[0], k[1]); let f = p.call(k[0] * 0.40, -0.09); let m = (f + r) * 0.5 + (r - f).normalized().rotated(1.57) * reach * 0.010 * off(1.0); let side = global::DARK * reach * 0.016;
		dark.push(sweep([f + side, m + side, r + side], reach * 0.026, 0.55)); pale.push(sweep([f, m, r], reach * 0.007, 0.45)); ins.add(line([f + side * 0.4, m + side * 0.5, r + side * 0.4], (reach * 0.007).max(0.9).min(2.2)));
		if i + 1 < all.len() { let k2 = all[i + 1]; dark.push(sweep([p.call((k[0] + k2[0]) / 2.0, (k[1] + k2[1]) / 2.0 + 0.01), p.call((k[0] + k2[0]) * 0.36, (k[1] + k2[1]) / 2.0 + 0.15)], reach * 0.024, 0.7)); }
		for j in 0..3 { let c = r + vec2(0.0, 0.012 * j).rotated(turn) * reach; ins.add(line([c - vec2(0.034, 0.0).rotated(turn) * reach, c + vec2(0.0, 0.010 + 0.004 * j).rotated(turn) * reach, c + vec2(0.034, 0.0).rotated(turn) * reach], 0.9)); }
		pale.push(sweep([r + vec2(-0.02, -0.004).rotated(turn) * reach + global::LIT * reach * 0.012, r + vec2(0.02, -0.004).rotated(turn) * reach + global::LIT * reach * 0.012], reach * 0.012, 0.6)); }
	for i in 0..3 { let v = []; let x = -0.09 + 0.08 * i; for j in 0..6 { v.push(p.call(x * (1.0 + j * 0.16) + 0.014 * (j * 1.7 + i * 2.0).sin(), -0.08 - 0.052 * j)); } ins.add(line(v, 0.8)); }
	for i in 0..3 { ins.add(line([p.call(-half, -0.005 + 0.016 * i), p.call(0.0, 0.008 + 0.016 * i), p.call(half, -0.004 + 0.016 * i)], 0.9)); }
	out.add(drawn(back, tint, dark, #{ gap: (reach * 0.012).max(2.8).min(4.0), lie: turn + 0.35, wash: o.wash ?? 0.34, lights: pale }), #{ covers: back, reach: 0.0 }); out.add(within(ins, back));
	out.add(edged(new_curve(edge.extract(0..4)).append(new_curve(edge.extract(edge.len() - 4..))), 0.0 + (reach * 0.007).max(1.2).min(2.6)));
	#{ c: out, s: if whole == () { back } else { whole.union(back) } }
}

// Hair or fur: from every one of `roots` ([where, which way]) about `long`,
// in `ink`, `size`.
fn fur(roots, long, ink, size) {
	let out = new_canvas(); let sets = [new_path(), new_path()];
	for r in roots { let d = r[1].rotated(off(0.30)); let l = long * random_range(0.5, 1.2); let s = vec2(-d.y, d.x) * off(l * 0.14); sets[(random() * 2.0).to_int()].append(new_curve([r[0], r[0] + d * l * 0.5 + s, r[0] + d * l - s * 0.6])); }
	for (p, i) in sets { if !p.is_empty { out.add(p, nib(ink, size * [0.42, 0.7][i])); } }
	out
}

// ---- cloth ----

// `shape` as cloth, hanging in `folds` (each the line of a fold, the dark
// down the side of it away from the light). o as drawn's, and deep (30),
// how far a fold's dark goes.
fn cloth(shape, tint, folds, o) {
	let deep = o.deep ?? 30.0; let dark = [turning(shape, deep * 1.4, 0.8)] + (o.dark ?? []); let pale = []; let ins = new_canvas();
	for (f, nth) in folds {
		let l = new_curve(f); let n = 13; let a = (random() * 3.0).to_int(); let b = n - (random() * 4.0).to_int(); let far = []; let near = []; let crease = []; let big = random_range(0.6, 1.25);
		for (q, i) in l.points_along(n) { if i < a || i >= b { continue; } let up = vec2(0.0, 1.0).rotated(q.angle); if up.x < 0.0 { up = up * -1.0; } let u = (i - a) / (b - a - 1.0); let g = (0.25 + 0.9 * u) * big; let m = q.position + up * deep * 0.10 * (u * 9.0 + nth * 2.0).sin(); crease.push(m); far.push(m + up * deep * 0.36 * g); near.push(m - up * deep * 0.24 * g); }
		let half = crease.len() / 2; let hard = random_range(0.55, 0.95);
		dark.push(sweep(far.extract(0..half + 1), deep * 0.42 * big, hard)); dark.push(sweep(far.extract(half..), deep * 0.72 * big, hard)); dark.push(sweep(crease, deep * 0.20, 0.8)); pale.push(sweep(near, deep * 0.12, 0.34));
		ins.add(line(crease.map(|q| q + vec2(off(1.2), off(1.2))), (deep * 0.05).max(1.1).min(2.4)));
		// It forks, going down.
		if crease.len() > 7 { let r = 3 + (random() * 3.0).to_int(); let k = crease[r]; let e = crease[crease.len() - 1]; let s = if random() < 0.5 { -1.0 } else { 1.0 }; let y = [k, k + (e - k) * 0.4 + vec2(s * deep * 0.34, 0.0), k + (e - k) * random_range(0.6, 0.95) + vec2(s * deep * 0.62, 0.0)]; dark.push(sweep(y.map(|q| q + vec2(deep * 0.12, 0.0)), deep * 0.30, 0.65)); ins.add(line(y, (deep * 0.035).max(0.9).min(1.8))); }
	}
	let c = drawn(shape, tint, dark, #{ gap: o.gap ?? 4.0, lights: pale, lie: o.lie ?? 0.35, wash: o.wash ?? 0.42 });
	c.add(within(ins, shape)); c.add(edged(shape, o.edge ?? 2.2));
	#{ c: c, s: shape }
}

// ---- a face ----

// Half a face, or both: `at` puts (side, x, y) on the page, x from the
// middle of it out to 1, y from -0.5 at the hair to 0.5 at the chin; `k` is
// how long it is. o: eyes, "shut" or "open", for the left and the right;
// iris; colour; gap; mouth (true); halves ([-1, 1]).
fn visage(at, k, o) {
	let out = new_canvas(); let gap = o.gap ?? (k * 0.007).max(2.4).min(3.9); let colour = o.tint ?? global::SKIN; let outline = []; let halves = o.halves ?? [-1.0, 1.0];
	let rim = [[0.0, -0.5], [0.40, -0.47], [0.76, -0.36], [0.95, -0.20], [1.0, -0.05], [0.97, 0.07], [0.88, 0.18], [0.76, 0.29], [0.55, 0.40], [0.28, 0.480], [0.0, 0.5]];
	for side in halves {
		let q = |e| at.call(side, e[0], e[1]); let far = if (q.call([1.0, 0.0]) - q.call([0.0, 0.0])).x > 0.0 { 1.0 } else { 0.62 };
		let sw = |list, wide, s| sweep(list.map(q), wide * k, (s * far).min(0.98));
		let edge = new_curve(rim.map(q)).points_along(40).map(|e| e.position); let inner = []; for i in 0..=24 { inner.push(at.call(side, -0.004, 0.5 - i / 24.0)); }
		let half = sharp(edge + inner);
		let dark = []; for d in [
			[[[0.18, -0.050], [0.44, -0.066], [0.76, -0.040]], 0.042, 0.72], [[[0.17, -0.02], [0.20, 0.02]], 0.030, 0.7], [[[0.24, 0.030], [0.46, 0.046], [0.70, 0.028]], 0.024, 0.52],
			[[[0.15, -0.07], [0.13, 0.04], [0.17, 0.12]], 0.030, 0.62], [[[0.04, 0.172], [0.20, 0.166]], 0.018, 0.9], [[[0.98, 0.05], [0.72, 0.13], [0.56, 0.22], [0.52, 0.29]], 0.062, 0.86],
			[[[0.90, -0.30], [0.95, -0.17], [0.93, -0.05]], 0.060, 0.8], [[[0.0, 0.352], [0.22, 0.345]], 0.020, 0.72], [[[0.0, 0.264], [0.20, 0.262], [0.36, 0.274]], 0.014, 0.6], [[[0.36, 0.265], [0.42, 0.295]], 0.020, 0.6],
			[[[0.88, 0.16], [0.72, 0.31], [0.48, 0.42], [0.16, 0.492]], 0.058, 0.9], [[[0.26, 0.13], [0.40, 0.20], [0.44, 0.25]], 0.016, 0.45], [[[0.10, -0.46], [0.60, -0.42], [0.88, -0.28]], 0.050, 0.7],
		] { dark.push(sw.call(d[0], d[1], d[2])); }
		let pale = []; for d in [[[[0.24, -0.120], [0.48, -0.140], [0.70, -0.118]], 0.018, 0.5], [[[0.03, -0.06], [0.03, 0.06], [0.04, 0.125]], 0.013, 0.8], [[[0.50, 0.075], [0.68, 0.070], [0.80, 0.045]], 0.022, 0.55], [[[0.02, 0.308], [0.16, 0.308]], 0.009, 0.6], [[[0.02, 0.42], [0.14, 0.42]], 0.018, 0.45], [[[0.10, -0.33], [0.40, -0.32]], 0.05, 0.28], [[[0.30, -0.022], [0.46, -0.028], [0.60, -0.018]], 0.007, 0.5]] { let w = sw.call(d[0], d[1], 1.0); w.s = d[2] * (if far == 1.0 { 0.6 } else { 1.0 }); pale.push(w); }
		out.add(drawn(half, colour, dark, #{ gap: gap, wash: 0.0, lie: |p| { let d = p - at.call(side, 0.0, 0.0); side * (0.45 + d.y / k * 0.8) } }));
		let l = |list, size| line(list.map(q), (k * size * 0.6).max(1.0).min(2.6));
		// The lips, dry.
		let up = sharp(new_curve([[0.0, 0.246], [0.08, 0.240], [0.24, 0.258], [0.37, 0.279]].map(q)).points_along(10).map(|e| e.position) + new_curve([[0.37, 0.279], [0.18, 0.277], [0.0, 0.283]].map(q)).points_along(10).map(|e| e.position));
		let low = sharp(new_curve([[0.0, 0.284], [0.18, 0.279], [0.36, 0.281]].map(q)).points_along(10).map(|e| e.position) + new_curve([[0.36, 0.281], [0.20, 0.322], [0.0, 0.330]].map(q)).points_along(10).map(|e| e.position));
		out.add(up.flood(#{ color: "rgba(88, 60, 46, 0.30)" }, #{ grain: 0.2 })); out.add(low.flood(#{ color: "rgba(88, 60, 46, 0.16)" }, #{ grain: 0.25 }));
		out.add(l.call([[0.0, 0.283], [0.10, 0.279], [0.24, 0.281], [0.38, 0.277]], 0.0085)); out.add(l.call([[0.38, 0.277], [0.42, 0.292]], 0.006));
		for i in 0..6 { let x = 0.03 + i * 0.055; out.add(l.call([[x, 0.288], [x + 0.006, 0.314 - 0.004 * i]], 0.0022)); out.add(l.call([[x, 0.254 + 0.003 * i], [x, 0.276]], 0.0022)); }
		// Its nose.
		let nostril = closed([[0.045, 0.158], [0.10, 0.148], [0.155, 0.158], [0.10, 0.170]].map(q)); out.add(nostril.flood(#{ color: global::SOOT }, #{ soft: k * 0.004 }));
		out.add(l.call([[0.20, 0.118], [0.245, 0.140], [0.215, 0.168], [0.165, 0.165]], 0.0055)); out.add(l.call([[0.0, 0.178], [0.05, 0.176], [0.09, 0.168]], 0.0045));
		// The eye.
		let eye = o.eyes[if side < 0.0 { 0 } else { 1 }];
		if eye == "shut" {
			out.add(l.call([[0.19, 0.008], [0.32, 0.020], [0.50, 0.022], [0.70, 0.004]], 0.0095)); out.add(l.call([[0.20, -0.036], [0.42, -0.058], [0.72, -0.030]], 0.0050));
			let lash = []; for i in 0..22 { let t = i / 21.0; let y = 0.008 + 0.056 * t * (1.0 - t); lash.push([at.call(side, 0.21 + 0.49 * t, y), (at.call(side, 0.21 + 0.49 * t + 0.10 * (t - 0.35), y + 0.05) - at.call(side, 0.21 + 0.49 * t, y)).normalized()]); }
			out.add(fur(lash, k * 0.030, global::PEN, (k * 0.0024).max(0.6)));
		} else {
			let above = [[0.18, 0.006], [0.30, -0.026], [0.48, -0.036], [0.63, -0.020], [0.74, 0.004]]; let below = [[0.74, 0.004], [0.60, 0.022], [0.42, 0.026], [0.26, 0.016], [0.18, 0.006]];
			let ball = sharp(new_curve(above.map(q)).points_along(16).map(|e| e.position) + new_curve(below.map(q)).points_along(16).map(|e| e.position));
			let c = q.call([0.475, -0.008]); let r = k * 0.030;
			let iris = new_circle(c, r).intersect(ball); out.add(iris.flood(#{ color: o.iris ?? "#7a1d12" }));
			let ray = new_path(); for i in 0..46 { let a = i * PI() / 23.0; let d = vec2(a.cos(), a.sin()); ray.append(new_line(c + d * r * random_range(0.30, 0.5), c + d * r * random_range(0.80, 1.0))); } out.add(ray.erase_outside(ball), nib(global::PEN, (k * 0.0016).max(0.5)));
			out.add(new_circle(c, r).intersect(ball), nib(global::PEN, (k * 0.0030).max(0.8))); out.add(new_ellipse(c, r * 0.17, r * 0.80).intersect(ball).flood(#{ color: global::SOOT }));
			let lid = new_canvas(); lid.add(new_tube(above.map(q), k * 0.030).flood(#{ color: "rgba(16, 9, 8, 0.72)" }, #{ soft: k * 0.018 })); out.add(within(lid, ball));
			let red = new_path(); for i in 0..16 { let t = if i % 2 == 0 { random_range(0.20, 0.32) } else { random_range(0.62, 0.73) }; let a = q.call([t, random_range(-0.01, 0.014)]); red.append(new_curve([a, a + (c - a) * 0.25 + vec2(off(3.0), off(3.0)), a + (c - a) * 0.45])); } out.add(red.erase_outside(ball), nib("#6e130c", (k * 0.0013).max(0.45)));
			out.add(new_ellipse(c + vec2(-r * 0.32, -r * 0.36), r * 0.13, r * 0.09).flood(#{ color: "#f3ead2" }));
			out.add(l.call(above, 0.0100)); out.add(l.call(below, 0.0045)); out.add(l.call([[0.18, -0.030], [0.44, -0.066], [0.76, -0.030]], 0.0050));
			let lash = []; for i in 0..18 { let t = 0.15 + 0.85 * i / 17.0; let e = [0.18 + 0.56 * t, 0.006 - 0.16 * t * (1.0 - t)]; lash.push([q.call(e), (q.call([e[0] + 0.10 * (t - 0.3), e[1] - 0.05]) - q.call(e)).normalized()]); } out.add(fur(lash, k * 0.026, global::PEN, (k * 0.0022).max(0.6)));
		}
		for y in [0.040, 0.055] { out.add(l.call([[0.22, y - 0.006], [0.40, y + 0.012], [0.58, y + 0.006]], 0.0028)); }
		let brow = []; for i in 0..46 { let t = i / 45.0; let e = [0.17 + 0.66 * t, -0.088 - 0.040 * (t * 2.6).sin() + 0.024 * t + off(0.008)]; brow.push([q.call(e), (q.call([e[0] + 0.14, e[1] - 0.030 + 0.06 * t]) - q.call(e)).normalized()]); }
		out.add(fur(brow, k * 0.034, global::PEN, (k * 0.0022).max(0.6)));
		let skin = new_canvas(); for i in 0..(k * 0.05).to_int().min(90) { let e = q.call([random() * 0.95, random_range(-0.45, 0.45)]); skin.add(new_circle(e, 0.5 + k * 0.0013 * random()).flood(#{ color: "rgba(40, 22, 16, 0.6)" })); } out.add(within(skin, half));
		outline += if side < 0.0 { let r = edge.map(|e| e); r.reverse(); r } else { edge }; let rimmed = new_curve(edge); for i in 0..3 { let a = (random() * 14.0).to_int(); out.add(new_curve(edge.extract(a..40 - (random() * 12.0).to_int())).translated(vec2(off(2.0), off(2.0))), nib(global::PEN, [0.6, 0.5, 0.4][i])); } if far == 1.0 { out.add(new_curve(edge.extract(12..34)).translated(vec2(0.6, 0.6)), nib(global::PEN, (k * 0.0034).max(0.7))); }
	}
	let whole = sharp(outline); let c = new_canvas(); let a = o.wash ?? 0.16;
	let side = new_canvas(); for l in turning(whole, 1.0, 1.0).path.subpaths() { if l.length() > 4.0 { side.add(new_tube(l, k * 0.14).flood(#{ color: `rgba(${colour}, ${a})` }, #{ texture: "wash", ragged: 2.0 })); } } c.add(within(side, whole));
	c.add(out); #{ c: c, s: whole }
}

// ---- the paper ----

// A page of the book `drawn` is on: another page's writing coming through
// from the back of it, `down` the page, stained, thumbed, wet once at `wet` and shut damp;
// `side` is where it's sewn in.
fn leaf(name, drawn, k, side, through, down, hand, wet) {
	let size = vec2(1400.0, 1900.0);
	// What's written on the back, showing.
	let back = new_canvas(); back.add(write_block(through, vec2(110.0, down), 1180.0, hand).canvas); back.warp(|p| vec2(1400.0 - p.x, p.y));
	let old = new_page(#{ name: name + "_paper", size: size }).add(back)
		.add(new_stains(#{ seed: k + 1, count: 3, size: 4200.0, color: "#a8875c", strength: 0.62, rim: 0.0, soft: 60.0, region: new_circle(size / 2.0, 200.0) }))
		.add(new_stains(#{ seed: k + 2, count: 7, size: 460.0, color: "#8f6a3f", strength: 0.38, rim: 0.7 }))
		.add(new_stains(#{ seed: k + 3, count: 80, size: 12.0, color: "#6b4322", strength: 0.62, rim: 0.3 }));
	let page = new_page(#{ name: name, paper: old, size: size }).add(drawn);
	page.add(new_ink_bleed(#{ seed: k, bleed: 0.7, halo: 0.2, runs: 0.08, run_length: 9.0 }));
	for w in wet { page.add(new_water_damage(w, #{ seed: k + 5, rings: 3, ring_gap: 34.0, edge: 26.0, lift: 0.22, runs: 0.3, stain: 1.2, browning: 0.6 })); }
	page.add(new_crumple(#{ seed: k + 6, size: 520.0, depth: 0.42, wear: 0.16, grime: 0.45 }));
	page.add(new_fold(new_line(vec2(-10.0, 930.0 + k % 40), vec2(1410.0, 944.0 - k % 30)), #{ seed: k + 7, wear: 0.35, grime: 0.8, depth: 0.8, valley: k % 2 == 0 }));
	page.add(new_stains(#{ seed: k + 8, count: 7, size: 520.0, color: "#5f4327", strength: 0.40, rim: 0.0, soft: 150.0, region: new_rectangle(size / 2.0, 1400.0, 1900.0) }));
	for e in [[0.0, 0.0], [1400.0, 0.0], [0.0, 1900.0], [1400.0, 1900.0]] { page.add(new_stains(#{ seed: k + 9 + e[0].to_int(), count: 2, size: 760.0, color: "#3d2b1d", strength: 0.55, rim: 0.0, soft: 230.0, region: new_circle(vec2(e[0], e[1]), 90.0) })); }
	page.add(new_gutter(#{ side: side, width: 200.0, depth: 0.62 }));
	page.add(new_deckle(#{ seed: k, sides: ["top", "bottom", if side == "left" { "right" } else { "left" }], width: 13.0, feather: 4.0 }));
	page
}
