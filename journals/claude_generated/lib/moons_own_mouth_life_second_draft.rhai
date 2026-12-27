// Drawing from life, with a quill, a burnt stick and a bit of chalk, on
// paper that's been carried about: what The Moon's Own Mouth is drawn with.
// Everything's lit from the upper left. A dark is a sweep, #{ path, wide,
// s }: somewhere the stick was dragged, how broad, and how hard. Pen lines
// go in over the darks, more of them where it's darker, and crossed where
// it's darkest.
// import "lib/moons_own_mouth_life_second_draft" as life;

export const PEN = "#1a100c";
export const SOOT = "#120c0b";
export const BONE = "#cbb58a";
export const CHALK = "#efe2c2";
export const LIT = vec2(-0.62, -0.78);
const FAR = 6000.0;

fn steady() { new_handwriting_style(#{ stroke_warp: 0.8, stroke_warp_length: 40.0 }) }
fn hand_drawn(passes, stray) { new_handwriting_style(#{ passes: passes, pass_end_jitter: stray, stroke_warp: 0.6 + stray * 0.22, stroke_warp_length: 55.0 }) }
fn nib(ink, size) { new_style(new_brush_style(ink, "Rough Ink", #{ brush_size: size, min_pressure: 0.05, max_pressure: 0.62, pressure_profile: "taper", pressure_wander: 0.35, pressure_wander_length: 30.0 }), steady()) }
fn stick(ink, size) { new_style(new_brush_style(ink, "Charcoal", #{ brush_size: size, min_pressure: 0.12, max_pressure: 0.6, pressure_profile: "taper", pressure_wander: 0.4, pressure_wander_length: 60.0 }), hand_drawn(1, 4.0)) }
fn lead(size) { new_style(new_brush_style("#3a3230", "Pencil", #{ brush_size: size, min_pressure: 0.15, max_pressure: 0.55, pressure_wander: 0.4 }), hand_drawn(2, 9.0)) }

fn pts(list) { list.map(|p| vec2(p[0], p[1])) }
fn off(k) { (random() * 2.0 - 1.0) * k }
fn closed(points) { new_curve(points, #{ closed: true }) }
fn sharp(points) { new_polyline(points, #{ closed: true }) }

// `canvas` with whatever's outside `shape` gone.
fn within(canvas, shape) {
	let all = new_rectangle(vec2(700.0, 950.0), global::FAR, global::FAR).append(shape);
	canvas.keep_bare(all, #{ reach: 0.0 });
	canvas
}

fn sweep(points, wide, s) { #{ path: new_curve(points), wide: wide * 1.0, s: s * 1.0 } }
// The dark round the side of `shape` away from the light, `wide` in.
fn turning(shape, wide, s) { #{ path: shape.facing(vec2(0.62, 0.78), #{ spread: 1.25 }), wide: wide * 1.0, s: s * 1.0 } }

fn depth_at(sweeps, p) {
	let left = 1.0;
	for w in sweeps { let d = 1.0 - w.path.distance_to(p) / w.wide; if d > 0.0 { left *= 1.0 - w.s * d * d * (3.0 - 2.0 * d); } }
	1.0 - left
}

// Pen lines in `shape` over its `sweeps`: a first lot `gap` apart along
// `lie` (an angle, or a function of where), then more across them.
fn penned(shape, sweeps, gap, lie, ink) {
	let out = new_canvas();
	let light = new_path(); let mid = new_path(); let hard = new_path();
	// How dark it is, looked up a square at a time, and only once for each.
	let box = shape.bounds(); let cell = (gap * 1.5).max(4.5); let across = (box.width / cell).to_int() + 2; let known = []; known.pad(across * ((box.height / cell).to_int() + 2), -1.0); let x0 = box.min.x; let y0 = box.min.y;
	let turns = [0.0, 0.42, -0.55, 1.2]; let from = [0.13, 0.36, 0.58, 0.80];
	for k in 0..4 {
		let turn = turns[k];
		let way = if type_of(lie) == "Fn" { |p| lie.call(p) + turn } else { lie + turn };
		for l in shape.hatch(gap * (1.0 + 0.12 * k), #{ angle: way, roughness: gap * 0.6 }).subpaths() {
			let long = l.length(); if long < gap { continue; }
			let n = (long / 7.0).to_int().max(2); let need = from[k] + off(0.06); let run = []; let deep = 0.0;
			let done = |run, deep| { if run.len() > 1 { let c = new_polyline(run); let d = deep / run.len(); if d < 0.34 { light.append(c); } else if d < 0.62 { mid.append(c); } else { hard.append(c); } } };
			for q in l.points_along(n) {
				let e = q.position; let at = ((e.x - x0) / cell).to_int() + across * ((e.y - y0) / cell).to_int(); let t = known[at];
				if t < 0.0 { t = depth_at(sweeps, e); known[at] = t; }
				if t > need { run.push(q.position + vec2(off(0.5), off(0.5))); deep += t; if random() < 0.015 { done.call(run, deep); run = []; deep = 0.0; } }
				else if run.len() > 0 { done.call(run, deep); run = []; deep = 0.0; }
			}
			done.call(run, deep);
		}
	}
	let u = (gap / 5.0).max(0.62).min(1.4);
	for (path, i) in [light, mid, hard] { if !path.is_empty { out.add(path, nib(ink, [0.56, 0.84, 1.2][i] * u)); } }
	out
}

// `shape` drawn: laid in `colour`, dirtied, darkened along its sweeps, and
// penned. o: gap (5), lie (0.8), ink, smoke (0.85, how dark the stick is),
// under (true, laid opaque), wash (true), soil (5, blots of rust and
// damp), chalk (sweeps, where the light catches).
fn drawn(shape, colour, sweeps, o) {
	let out = new_canvas();
	let gap = o.gap ?? 5.0; let ink = o.ink ?? global::PEN; let smoke = o.smoke ?? 0.85;
	if o.under ?? true { out.add(shape.flood(#{ color: colour })); }
	if o.wash ?? true { out.add(shape.flood(#{ color: "rgba(52, 34, 24, 0.34)" }, #{ texture: "wash" })); }
	// What's got into it: rust, and damp.
	let b = shape.bounds(); let soil = new_canvas();
	for i in 0..(o.soil ?? 5) { let c = vec2(b.min.x + b.width * random(), b.min.y + b.height * random()); let r = (b.width + b.height) * (0.06 + 0.10 * random()); soil.add(new_ellipse(c, r, r * (0.5 + 0.5 * random()), #{ angle: random() * 3.0 }).flood(#{ color: ["rgba(116, 58, 26, 0.34)", "rgba(40, 52, 46, 0.30)", "rgba(66, 40, 26, 0.36)"][i % 3] }, #{ texture: "wash", ragged: 6.0, soft: r * 0.4 })); }
	out.add(within(soil, shape));
	let rub = new_canvas();
	for w in sweeps {
		let a = (w.s * smoke * 0.56).min(0.95);
		for l in w.path.subpaths() { if l.length() > 2.0 { rub.add(new_tube(l, w.wide * 1.15, #{ caps: "round" }).flood(#{ color: `rgba(20, 13, 12, ${a})` }, #{ soft: w.wide * 0.95, grain: 0.16 })); } }
	}
	out.add(within(rub, shape.copy().offset(-3.0)));
	out.add(penned(shape, sweeps, gap, o.lie ?? 0.8, ink));
	if "chalk" in o { let c = new_canvas(); for w in o.chalk { c.add(new_tube(w.path, |t| 0.5 + w.wide * (t * PI()).sin()).flood(#{ color: `rgba(239, 226, 194, ${w.s})` }, #{ soft: w.wide * 0.5, grain: 0.35 })); } out.add(within(c, shape)); }
	out
}

// Its outline: leaned on where it's in shadow, let go of where the light is.
fn edged(shape, size) {
	let out = new_canvas();
	for (wide, i) in [1.5, 0.9] { for l in shape.facing(vec2(0.62, 0.78), #{ spread: wide }).subpaths() { let long = l.length(); if long > size * 4.0 { let p = l.points_along((long / 7.0).to_int().max(3)).map(|q| q.position + vec2(off(0.7), off(0.7)) + vec2(0.5, 0.5) * i * size); out.add(new_curve(p), nib(global::PEN, size * [0.62, 0.95][i] * (long / 90.0).min(1.0).max(0.4))); } } }
	for l in shape.facing(global::LIT, #{ spread: 1.7 }).subpaths() {
		let long = l.length(); if long < 4.0 { continue; }
		let n = (long / 5.0).to_int().max(3); let all = l.points_along(n); let i = 0;
		while i < n - 1 { let step = 8 + (random() * 34.0).to_int(); let run = []; for j in i..(i + step).min(n) { run.push(all[j].position); } if run.len() > 1 { out.add(new_polyline(run), nib(global::PEN, size * (0.28 + 0.24 * random()))); } i += step - 1 + (if random() < 0.3 { 3 } else { 0 }); }
	}
	out
}
// A line scratched in, `size` at its thickest.
fn line(points, size) { new_canvas().add(new_curve(points), nib(global::PEN, size * 0.62)) }

// ---- horn and bone ----

// A horn along `spine`, `wide` at the root, ridged close by the root and
// wider further out.
fn horn(spine, wide, colour, gap) {
	let out = new_canvas();
	let l = new_curve(spine); let long = l.length();
	let at = []; let d = wide * 0.16; let step = wide * 0.13; while d < long * 0.93 { at.push(d); step *= 1.055; d += step * (0.8 + 0.4 * random()); }
	let base = |t| wide * (1.0 - t) ** 0.72 + 1.0;
	let thick = |t| { let w = wide * (1.0 - t) ** 0.72 + 1.0; let dd = t * long; let b = 0.0; for a in at { let x = (dd - a).abs() / (wide * 0.07); if x < 1.0 { b = 1.0 - x; } } w * (0.955 + 0.075 * b) };
	let band = new_tube(l, thick, #{ caps: "round" });
	let sweeps = [];
	// Round the far side of it, whichever that is here.
	let far = []; let near = [];
	for (q, i) in l.points_along(24) { let up = vec2(0.0, 1.0).rotated(q.angle); let w = base.call(i / 23.0); let s = if up.dot(vec2(0.62, 0.78)) > 0.0 { 1.0 } else { -1.0 }; far.push(q.position + up * s * w * 0.40); near.push(q.position - up * s * w * 0.20); }
	sweeps.push(sweep(far, wide * 0.62, 0.95));
	sweeps.push(sweep(far.extract(0..12), wide * 0.75, 0.5));
	for a in at { let q = l.point_at(a); let t = a / long; let w = base.call(t); let up = vec2(0.0, 1.0).rotated(q.angle); let on = vec2(1.0, 0.0).rotated(q.angle); sweeps.push(sweep([q.position - up * w * 0.52 + on * w * 0.05, q.position + on * w * 0.15, q.position + up * w * 0.52 + on * w * 0.05], (w * 0.10).max(3.0), 0.5)); }
	let rings = new_canvas();
	for a in at { let q = l.point_at(a); let t = a / long; let w = base.call(t); let up = vec2(0.0, 1.0).rotated(q.angle); let on = vec2(1.0, 0.0).rotated(q.angle);
		let c = |k| [q.position - up * w * 0.5 + on * k, q.position - up * w * 0.25 + on * (w * 0.10 + k) + vec2(off(1.0), off(1.0)), q.position + up * w * 0.2 + on * (w * 0.12 + k), q.position + up * w * 0.5 + on * k];
		rings.add(line(c.call(0.0), (w * 0.035).max(1.1).min(3.2))); if w > 16.0 { rings.add(line(c.call(w * 0.045), (w * 0.018).max(0.8))); }
		let s = if up.dot(vec2(0.62, 0.78)) > 0.0 { 1.0 } else { -1.0 };
		rings.add(new_tube([q.position - up * s * w * 0.38 - on * w * 0.05, q.position - up * s * w * 0.12 + on * w * 0.02], |t| 0.4 + w * 0.05 * (t * PI()).sin()).flood(#{ color: "rgba(226, 205, 165, 0.55)" }, #{ grain: 0.3 }));
	}
	out.add(drawn(band, colour, sweeps, #{ gap: gap, lie: round_it(l, 1.35) }));
	out.add(within(rings, band));
	out.add(edged(band, (wide * 0.035).max(1.8).min(3.6)));
	out
}

// Places in something `k` big about `at`, turned `turn`.
fn about(at, k, turn) { |x, y| at + vec2(x, y).rotated(turn) * k }

// A goat's skull from the front, `k` from the poll to its teeth, with
// `horns` as spines out from the right of its head; its jaw hung `gape`
// open and more teeth than a goat has.
fn skull(at, k, turn, horns, gape, glow) {
	let out = new_canvas(); let p = about(at, k, turn); let gap = (k * 0.0085).max(3.1);
	let both = |half| { let all = half.map(|q| p.call(q[0], q[1])); for i in 0..half.len() { let q = half[half.len() - 1 - i]; if q[0] != 0.0 { all.push(p.call(-q[0], q[1])); } } all };
	let far = |side| if vec2(side, 0.0).rotated(turn).x > 0.0 { 1.0 } else { 0.62 };
	let sw = |list, side, wide, s| sweep(list.map(|q| p.call(q[0] * side, q[1])), wide * k, s * far.call(side));
	for side in [-1.0, 1.0] { out.add(horn(horns.map(|q| p.call(q[0] * side, q[1])), k * 0.165, "#5d4a3c", gap)); }
	// The jaw, behind.
	let g = gape;
	let jaw = closed(both.call([[0.0, 0.93 + g], [0.05, 0.94 + g], [0.085, 0.84 + g], [0.12, 0.62 + g * 0.7], [0.20, 0.30], [0.27, 0.16], [0.17, 0.30], [0.075, 0.60 + g * 0.6], [0.0, 0.70 + g]]));
	let throat = closed(both.call([[0.0, 0.72], [0.09, 0.62], [0.15, 0.42], [0.10, 0.66 + g * 0.7], [0.05, 0.80 + g], [0.0, 0.82 + g]]));
	out.add(throat.flood(#{ color: global::SOOT }, #{ ragged: 1.0 }));
	out.add(drawn(jaw, "#a8916a", [turning(jaw, k * 0.07, 0.9), sw.call([[0.20, 0.30], [0.11, 0.62 + g * 0.7]], 1.0, 0.07, 0.8), sw.call([[0.20, 0.30], [0.11, 0.62 + g * 0.7]], -1.0, 0.07, 0.8)], #{ gap: gap, lie: turn + 0.5 }));
	out.add(edged(jaw, k * 0.0075));
	for i in 0..6 { let x = -0.055 + 0.022 * i; out.add(tooth(p.call(x - 0.011, 0.865 + g), p.call(x + 0.011, 0.865 + g), p.call(x * 1.35, 0.79 + g - 0.02 * (i % 2)), "#b59c6c")); }
	for side in [-1.0, 1.0] { out.add(tooth(p.call(side * 0.062, 0.87 + g), p.call(side * 0.094, 0.84 + g), p.call(side * 0.125, 0.66 + g), "#b59c6c")); }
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
	out.add(drawn(head, global::BONE, dark, #{ gap: gap, chalk: pale, lie: |q| { let d = (q - at).rotated(-turn) / k; turn + 0.25 + d.x * 2.2 + (if d.y > 0.1 { 0.5 } else { 0.0 }) } }));
	for side in [-1.0, 1.0] {
		let q = |x, y| p.call(x * side, y);
		// The sockets, and a rim to each.
		let rim = closed([q.call(0.185, -0.045), q.call(0.215, -0.115), q.call(0.278, -0.118), q.call(0.318, -0.045), q.call(0.305, 0.045), q.call(0.245, 0.080), q.call(0.195, 0.045)]);
		let hole = closed([q.call(0.202, -0.035), q.call(0.228, -0.092), q.call(0.275, -0.094), q.call(0.300, -0.035), q.call(0.288, 0.030), q.call(0.242, 0.058), q.call(0.206, 0.028)]);
		out.add(edged(rim, k * 0.005));
		out.add(hole.flood(#{ color: global::SOOT }, #{ soft: k * 0.012 })); out.add(hole.flood(#{ color: global::SOOT }, #{ ragged: 1.0 }));
		out.add(new_curve([q.call(0.195, -0.03), q.call(0.225, -0.10), q.call(0.28, -0.10), q.call(0.31, -0.03)]), nib(global::PEN, k * 0.007));
		out.add(new_circle(q.call(0.250, -0.018), k * 0.011).flood(#{ color: glow }, #{ soft: k * 0.018 })); out.add(new_circle(q.call(0.250, -0.018), k * 0.0035).flood(#{ color: "#f4ead0" }));
		// The nose, and the bones either side of it.
		let nose = sharp(new_curve([q.call(0.0, 0.525), q.call(0.030, 0.465), q.call(0.062, 0.50), q.call(0.078, 0.60), q.call(0.066, 0.70), q.call(0.028, 0.765), q.call(0.0, 0.75)]).points_along(26).map(|e| e.position));
		out.add(nose.flood(#{ color: global::SOOT }, #{ ragged: 0.8 })); out.add(nose, nib(global::PEN, k * 0.006));
		out.add(new_tube([q.call(0.014, 0.57), q.call(0.030, 0.66), q.call(0.018, 0.73)], [k * 0.004, k * 0.013, k * 0.004]).flood(#{ color: "#6d5a40" }, #{ grain: 0.3 }));
		// Sutures, holes for nerves, the crest of the cheek.
		let seam = |list, size, wag| { let c = new_curve(list.map(|e| q.call(e[0], e[1]))); let n = (c.length() / (k * 0.011)).to_int().max(4); let o = []; for (e, i) in c.points_along(n) { o.push(e.position + vec2(0.0, 1.0).rotated(e.angle) * k * wag * (if i % 2 == 0 { 1.0 } else { -1.0 }) * random()); } out.add(new_polyline(o), nib(global::PEN, k * size * 0.62)); };
		seam.call([[0.0, -0.13], [0.06, -0.15], [0.13, -0.19], [0.20, -0.22]], 0.0045, 0.006);
		seam.call([[0.0, 0.055], [0.040, 0.075], [0.052, 0.20], [0.060, 0.36], [0.040, 0.48]], 0.0042, 0.0018);
		seam.call([[0.052, 0.12], [0.12, 0.13], [0.17, 0.09], [0.19, 0.05]], 0.0038, 0.004);
		seam.call([[0.17, 0.10], [0.16, 0.22], [0.105, 0.34], [0.085, 0.47]], 0.0040, 0.003);
		for h in [[0.095, -0.035, 0.013], [0.155, 0.355, 0.011], [0.088, 0.62, 0.006]] { let c = q.call(h[0], h[1]); out.add(new_ellipse(c, k * h[2], k * h[2] * 0.7, #{ angle: turn + 0.6 }).flood(#{ color: global::SOOT }, #{ ragged: 0.6 })); out.add(line([c, c + (q.call(h[0] + 0.012, h[1] + 0.075) - c)], k * 0.006)); }
		for i in 0..4 { out.add(line([q.call(0.222 - 0.012 * i, 0.27 + 0.045 * i), q.call(0.206 - 0.012 * i, 0.285 + 0.045 * i), q.call(0.196 - 0.012 * i, 0.31 + 0.045 * i)], k * 0.006)); }
		// Fangs, up out of where a goat hasn't any.
		out.add(tooth(q.call(0.060, 0.80), q.call(0.104, 0.745), q.call(0.128, 0.985), "#c9b07c"));
		out.add(tooth(q.call(0.018, 0.835), q.call(0.046, 0.832), q.call(0.036, 0.925), "#c9b07c"));
	}
	let seam = []; for i in 0..=34 { let y = -0.42 + 0.475 * i / 34.0; seam.push(p.call(0.006 * (if i % 2 == 0 { 1.0 } else { -1.0 }) * random() + 0.004 * (i * 0.7).sin(), y)); } out.add(new_polyline(seam), nib(global::PEN, k * 0.0032));
	out.add(line([p.call(0.0, 0.06), p.call(0.003, 0.25), p.call(-0.002, 0.52)], k * 0.0055));
	// Cracks and pits.
	for c in [[[-0.05, -0.42], [-0.075, -0.34], [-0.055, -0.27], [-0.09, -0.20], [-0.08, -0.13]], [[-0.055, -0.27], [-0.02, -0.235], [-0.012, -0.19]], [[0.16, 0.30], [0.12, 0.36], [0.13, 0.42]]] { out.add(new_polyline(c.map(|e| p.call(e[0] + off(0.004), e[1]))), nib(global::PEN, k * 0.0034)); }
	for i in 0..70 { let x = off(0.22); let y = random_range(-0.36, 0.6); let e = p.call(x * (1.0 - 0.5 * y.max(0.0)), y); if head.contains(e) { out.add(new_circle(e, k * (0.0012 + 0.0024 * random())).flood(#{ color: "rgba(26, 16, 12, 0.75)" })); } }
	out.add(edged(head, k * 0.0085));
	out
}

// A tooth on a gum from `a` to `b`, ending at `tip`: ivory gone brown at
// the root and nicked.
fn tooth(a, b, tip, colour) {
	let out = new_canvas(); let mid = (a + b) * 0.5; let wide = (b - a).length(); let long = (tip - mid).length();
	let bow = |f| f + (tip - f) * 0.5 + (f - mid) * 0.38;
	let whole = sharp(new_curve([a, bow.call(a), tip]).points_along(12).map(|q| q.position) + new_curve([tip, bow.call(b), b]).points_along(12).map(|q| q.position));
	let shady = if (b - a).dot(vec2(0.62, 0.78)) > 0.0 { b } else { a }; let other = a + b - shady;
	let side = sweep([shady, bow.call(shady), tip], wide * 0.55, 0.8);
	out.add(drawn(whole, colour, [side, sweep([a, b], long * 0.30, 0.75)], #{ gap: (wide * 0.10).max(2.4).min(5.0), lie: (tip - mid).angle() + 0.12, chalk: [sweep([mid + (other - mid) * 0.35 + (tip - mid) * 0.25, mid + (other - mid) * 0.28 + (tip - mid) * 0.75], wide * 0.16, 0.8)] }));
	for i in 0..(if wide > 24.0 { 3 } else { 1 }) { let t = 0.25 + 0.5 * random(); let f = a + (b - a) * t; out.add(line([f + (tip - f) * 0.05, f + (tip - f) * (0.3 + 0.35 * random()) + vec2(off(1.5), 0.0)], (wide * 0.03).max(0.8))); }
	// Not across its root: that's in the gum.
	let size = (wide * 0.05).max(1.2).min(3.0); out.add(new_curve([shady, bow.call(shady), tip]), nib(global::PEN, size * 0.8)); out.add(new_curve([other, bow.call(other), tip]), nib(global::PEN, size * 0.5));
	out
}

// ---- flesh ----

// A width `t` along `wide`, eased between its numbers.
fn eased(wide, t) { let n = wide.len() - 1; let f = (t * n).max(0.0).min(n * 1.0); let i = f.to_int().min(n - 1); let u = f - i; u = u * u * (3.0 - 2.0 * u); wide[i] + (wide[i + 1] - wide[i]) * u }
// Down the side of a tube `thick` wide along `l`, `k` of its width off its
// middle: toward the shadow, or below 0, the light.
fn flank(l, thick, k) {
	let out = [];
	for (q, i) in l.points_along(16) { let up = vec2(0.0, 1.0).rotated(q.angle); let w = thick.call(i / 15.0); let s = if up.dot(vec2(0.62, 0.78)) > 0.0 { 1.0 } else { -1.0 }; out.push(q.position + up * s * w * k); }
	out
}
// The way across a tube along `l`, bowed as something round is.
fn round_it(l, slant) {
	let at = l.points_along(8); let b = l.bounds(); let x0 = b.min.x - 160.0; let y0 = b.min.y - 160.0; let cell = 11.0; let across = ((b.width + 320.0) / cell).to_int() + 1; let down = ((b.height + 320.0) / cell).to_int() + 1;
	let known = []; known.pad(across * down, 99.0);
	|p| {
		let i = ((p.x - x0) / cell).to_int() + across * ((p.y - y0) / cell).to_int(); let a = if i >= 0 && i < across * down { known[i] } else { 99.0 };
		if a > 90.0 { let best = 1e9; for q in at { let d = q.position.distance(p); if d < best { best = d; a = q.angle; } } if i >= 0 && i < across * down { known[i] = a; } }
		a + slant
	}
}

// An arm or a leg along `spine`, `wide` along it, with the cords and veins
// in it standing out. o: gap, soil, veins (2), smoke.
fn limb(spine, wide, colour, o) {
	let out = new_canvas(); let l = new_curve(spine); let w = 0.0; for x in wide { w = w.max(x); }
	let thick = |t| eased(wide, t); let shape = new_tube(l, thick, #{ caps: "round" }); let gap = o.gap ?? 4.0;
	let dark = [sweep(flank(l, thick, 0.42), w * 0.46, 0.95), sweep(flank(l, thick, -0.52), w * 0.12, 0.5)]; let pale = [sweep(flank(l, thick, -0.27), w * 0.13, 0.5)];
	let cords = [];
	for (k, i) in [0.10, -0.12, 0.26] { let c = flank(l, |t| eased(wide, t) * (0.9 + 0.5 * (t * 7.0 + i * 2.0).sin()), k); let a = 1 + i; dark.push(sweep(c.extract(a..15 - i), w * 0.085, 0.62)); pale.push(sweep(flank(l, |t| eased(wide, t) * (0.9 + 0.5 * (t * 7.0 + i * 2.0).sin()), k - 0.075).extract(a..15 - i), w * 0.030, 0.42)); cords.push(c.extract(a..14 - i)); }
	out.add(drawn(shape, colour, dark, #{ gap: gap, chalk: pale, lie: round_it(l, 1.32), soil: o.soil ?? 4, smoke: o.smoke ?? 0.85 }));
	let ins = new_canvas();
	for c in cords { ins.add(line(c, (w * 0.028).max(1.2).min(3.0))); }
	for i in 0..(o.veins ?? 2) { let at = 2 + (random() * 7.0).to_int(); let v = flank(l, |t| eased(wide, t) * (0.7 + 0.7 * (t * 19.0 + i).sin()), -0.14 + 0.2 * i).extract(at..at + 6); ins.add(new_tube(v, w * 0.035).flood(#{ color: "rgba(38, 44, 50, 0.55)" }, #{ soft: 3.0 })); ins.add(line(v, (w * 0.018).max(1.0))); }
	// Creases, and pores.
	for q in l.points_along((l.length() / (w * 0.30)).to_int().max(3)) { let up = vec2(0.0, 1.0).rotated(q.angle); let a = off(0.4); ins.add(line([q.position + up * w * (a - 0.10), q.position + up * w * a + vec2(1.0, 0.0).rotated(q.angle) * w * 0.05, q.position + up * w * (a + 0.10)], (w * 0.016).max(0.9))); }
	out.add(within(ins, shape));
	out.add(edged(shape, (w * 0.04).max(1.8).min(4.0)));
	out
}

// A claw from `a` (`wide` there) through `b` to `c`: horn, split and dirty.
fn claw(a, b, c, wide) {
	let out = new_canvas(); let l = new_curve([a, b, c]); let thick = |t| wide * (1.0 - t) ** 0.62 + 0.6; let shape = new_tube(l, thick, #{ caps: "round" });
	out.add(drawn(shape, "#4b3d32", [sweep(flank(l, thick, 0.30), wide * 0.55, 0.95), sweep([a, a + (b - a) * 0.12], wide * 0.5, 0.7)], #{ gap: (wide * 0.12).max(2.4).min(4.0), lie: (c - a).angle() + 0.1, soil: 1, chalk: [sweep(flank(l, thick, -0.22), wide * 0.13, 0.75)] }));
	out.add(edged(shape, (wide * 0.08).max(1.4).min(3.0)));
	out
}

// A finger from its knuckle through its joints to its tip, `wide` at the
// knuckle, a claw `nail` long on it. Nothing on it but skin and bone.
fn finger(joints, wide, colour, nail, o) {
	let out = new_canvas(); let n = joints.len(); let l = new_polyline(joints);
	let soft = []; for i in 0..n { if i == 0 || i == n - 1 { soft.push(joints[i]); } else { let a = joints[i - 1]; let b = joints[i]; let c = joints[i + 1]; soft.push(b + (a - b).normalized() * wide * 0.34); soft.push(b + (c - b).normalized() * wide * 0.34); } }
	let curve = new_curve(soft); let long = curve.length();
	let at = []; for i in 1..n - 1 { let best = 1e9; let t = 0.0; for (q, j) in curve.points_along(61) { let d = (q.position - joints[i]).length(); if d < best { best = d; t = j / 60.0; } } at.push(t); }
	let thick = |t| { let w = wide * (1.0 - 0.36 * t) * 0.76; let r = wide * 0.52 / long; for a in at { let x = (t - a) / r; w += wide * 0.25 * (1.0 - 0.3 * t) * (-x * x).exp(); } let x = t / r; w + wide * 0.20 * (-x * x).exp() };
	let shape = new_tube(curve, thick, #{ caps: "round" }); let gap = o.gap ?? (wide * 0.075).max(2.7).min(5.0);
	let end = joints[n - 1]; let on = (end - joints[n - 2]).normalized(); let side = vec2(-on.y, on.x); if side.y < 0.0 { side = side * -1.0; }
	if nail > 0.0 { out.add(claw(end - on * wide * 0.12, end + on * nail * 0.5 - side * nail * 0.10, end + on * nail + side * nail * 0.10, wide * 0.46)); }
	let dark = [sweep(flank(curve, thick, 0.40), wide * 0.44, 0.95), sweep(flank(curve, thick, -0.50), wide * 0.10, 0.45)]; let pale = [sweep(flank(curve, thick, -0.24), wide * 0.10, 0.38)];
	let ins = new_canvas();
	for t in at { let q = curve.point_at(t * long); let up = vec2(0.0, 1.0).rotated(q.angle); let along = vec2(1.0, 0.0).rotated(q.angle); let w = thick.call(t);
		for s in [-1.0, 1.0] { dark.push(sweep([q.position + along * s * wide * 0.42 - up * w * 0.4, q.position + along * s * wide * 0.36, q.position + along * s * wide * 0.42 + up * w * 0.4], wide * 0.16, 0.55)); }
		pale.push(sweep([q.position - vec2(0.62, 0.78) * w * 0.20 - along * wide * 0.14, q.position - vec2(0.62, 0.78) * w * 0.22 + along * wide * 0.14], wide * 0.13, 0.75));
		for j in -3..=3 { let c = q.position + along * j * wide * 0.075; let b = off(0.08); ins.add(line([c - up * w * (0.36 + b) + along * j * wide * 0.02, c + along * j * wide * 0.05 + vec2(off(1.0), off(1.0)), c + up * w * (0.36 - b) + along * j * wide * 0.02], (wide * 0.035).max(1.1).min(2.8))); }
	}
	// The cord down the back of it.
	let c = flank(curve, thick, 0.06); dark.push(sweep(c, wide * 0.10, 0.45)); ins.add(line(c.extract(1..14), (wide * 0.03).max(1.0).min(2.4)));
	out.add(drawn(shape, colour, dark, #{ gap: gap, chalk: pale, lie: round_it(curve, 1.30), soil: o.soil ?? 3, smoke: o.smoke ?? 0.85 }));
	if nail > 0.0 { let r = wide * 0.30; for k in [1.0, 1.45] { ins.add(line([end - on * r * k + side * r * 1.1, end - on * r * (k + 0.55), end - on * r * k - side * r * 1.1], (wide * 0.03).max(1.0))); } }
	out.add(within(ins, shape));
	out.add(edged(shape, (wide * 0.05).max(1.6).min(4.0)));
	out
}

// A hand on its wrist at `at`, seen from the back, `reach` long and
// turned `turn`: `n` fingers fanned `spread` either side, and a thumb if
// it's `thumbed` (-1 or 1, its side; 0 for none).
fn hand(at, n, reach, spread, turn, colour, thumbed) {
	let out = new_canvas(); let w = if n > 6 { reach * 0.088 } else { reach * 0.135 };
	let p = |x, y| at + vec2(x, y).rotated(turn) * reach;
	let order = []; for i in 0..n { if i % 2 == 0 { order.push(i); } } for i in 0..n { if i % 2 == 1 { order.push(i); } }
	let roots = [];
	for i in 0..n { let t = if n == 1 { 0.0 } else { i * 2.0 / (n - 1.0) - 1.0 }; let a = -PI() / 2.0 + t * spread * 0.62; roots.push(p.call(a.cos() * 0.24 + t * 0.06, -0.20 + a.sin() * 0.24)); }
	if thumbed != 0.0 { out.add(finger([p.call(thumbed * 0.14, -0.14), p.call(thumbed * 0.30, -0.28), p.call(thumbed * 0.34, -0.46)], w * 1.15, colour, reach * 0.13, #{})); }
	for i in order {
		let t = if n == 1 { 0.0 } else { i * 2.0 / (n - 1.0) - 1.0 }; let a = -PI() / 2.0 + turn + t * spread; let d = vec2(a.cos(), a.sin()); let s = vec2(-d.y, d.x) * (if t < 0.0 { -1.0 } else { 1.0 });
		let l = reach * (0.62 - 0.08 * t * t) * random_range(0.94, 1.05); let r = roots[i];
		out.add(finger([r, r + d * l * 0.42 + s * l * 0.05, r + d * l * 0.74 + s * l * 0.02, r + d * l - s * l * 0.05], w, colour, reach * 0.14, #{}));
	}
	let back = [p.call(-0.085, 0.10), p.call(-0.12, 0.0)]; back.push(p.call(-0.175, -0.18));
	let top = []; for r in roots { top.push(r); } if n < 4 { back.push(p.call(-0.185, -0.34)); for r in top { back.push(r + vec2(0.0, -0.05).rotated(turn) * reach); } back.push(p.call(0.185, -0.34)); } else { for r in top { back.push(r + (r - p.call(0.0, -0.2)).normalized() * reach * 0.04); } }
	for q in [[0.175, -0.18], [0.12, 0.0], [0.085, 0.10]] { back.push(p.call(q[0], q[1])); }
	let palm = closed(back); let dark = [turning(palm, reach * 0.14, 0.9), sweep([p.call(-0.10, 0.10), p.call(-0.16, -0.16), p.call(-0.17, -0.34)], reach * 0.055, 0.75), sweep([p.call(-0.14, 0.03), p.call(0.0, 0.06), p.call(0.14, 0.03)], reach * 0.05, 0.7)]; let pale = []; let ins = new_canvas();
	for i in 0..3 { let y = 0.015 + 0.025 * i; ins.add(line([p.call(-0.12, y), p.call(0.0, y + 0.018), p.call(0.12, y)], reach * 0.008)); }
	for r in roots { let from = p.call(0.0, 0.06) + (r - p.call(0.0, 0.06)) * 0.18; let m = (from + r) * 0.5; dark.push(sweep([from + vec2(6.0, 5.0) * reach / 200.0, m + vec2(6.0, 5.0) * reach / 200.0, r + vec2(5.0, 4.0) * reach / 200.0], reach * 0.035, 0.6)); pale.push(sweep([from, m, r], reach * 0.017, 0.5)); ins.add(line([from + vec2(4.0, 3.0) * reach / 200.0, m + vec2(3.0, 4.0) * reach / 200.0, r], reach * 0.010)); pale.push(sweep([r - vec2(w * 0.3, w * 0.25), r + vec2(w * 0.1, -w * 0.3)], w * 0.20, 0.6)); }
	for i in 0..2 { let v = []; for j in 0..6 { v.push(p.call(-0.10 + 0.16 * i + 0.03 * (j * 1.9 + i).sin(), 0.04 - 0.055 * j)); } ins.add(line(v, reach * 0.009)); }
	out.add(drawn(palm, colour, dark, #{ gap: (reach * 0.017).max(2.8).min(4.6), chalk: pale, lie: turn + 0.35, soil: 3 }));
	out.add(within(ins, palm));
	let o = back; out.add(new_curve(o.extract(0..3)), nib(global::PEN, reach * 0.008)); out.add(new_curve(o.extract(o.len() - 3..)), nib(global::PEN, reach * 0.013));
	out
}

// Hair or fur: from every one of `roots` ([where, which way]) about `long`,
// in `ink`, `size`.
fn fur(roots, long, ink, size) {
	let out = new_canvas(); let sets = [new_path(), new_path()];
	for r in roots { let d = r[1].rotated(off(0.35)); let l = long * random_range(0.55, 1.2); let s = vec2(-d.y, d.x) * off(l * 0.16); sets[(random() * 2.0).to_int()].append(new_curve([r[0], r[0] + d * l * 0.5 + s, r[0] + d * l - s * 0.6])); }
	for (p, i) in sets { if !p.is_empty { out.add(p, nib(ink, size * [0.7, 1.1][i])); } }
	out
}

// ---- cloth ----

// `shape` as cloth, hanging in `folds` (each the line of a fold, the dark
// down the side of it away from the light). o as drawn's, and deep (30),
// how far a fold's dark goes.
fn cloth(shape, colour, folds, o) {
	let out = new_canvas(); let deep = o.deep ?? 30.0; let dark = [turning(shape, deep * 1.5, 0.85)]; let pale = []; let ins = new_canvas();
	for f in folds {
		let l = new_curve(f); let far = []; let near = []; let n = 9;
		for q in l.points_along(n) { let up = vec2(0.0, 1.0).rotated(q.angle); if up.x < 0.0 { up = up * -1.0; } far.push(q.position + up * deep * 0.42); near.push(q.position - up * deep * 0.26); }
		dark.push(sweep(far, deep, random_range(0.72, 0.98))); pale.push(sweep(near, deep * 0.24, 0.34));
		ins.add(line(l.points_along(n).map(|q| q.position + vec2(off(1.5), off(1.5))), (deep * 0.09).max(1.5).min(4.2)));
		for i in 0..3 { let a = (random() * 5.0).to_int(); ins.add(line(far.extract(a..a + 4).map(|q| q + vec2(off(2.0) + deep * 0.16 * i, 0.0)), 1.6)); }
	}
	out.add(drawn(shape, colour, dark, #{ gap: o.gap ?? 5.0, chalk: pale, lie: o.lie ?? 0.35, soil: o.soil ?? 6, smoke: o.smoke ?? 0.95 }));
	out.add(within(ins, shape));
	out.add(edged(shape, o.edge ?? 3.4));
	out
}

// ---- a face ----

// Half a face, or both: `at` puts (side, x, y) on the page, x from the
// middle of it out to 1, y from -0.5 at the hair to 0.5 at the chin; `k` is
// how long it is. o: eyes, "shut" or "open", for the left and the right;
// iris; colour; gap; mouth (true); halves ([-1, 1]).
fn visage(at, k, o) {
	let out = new_canvas(); let gap = o.gap ?? (k * 0.008).max(2.4).min(4.8); let colour = o.colour ?? "#b79d78"; let halves = o.halves ?? [-1.0, 1.0];
	let rim = [[0.0, -0.5], [0.40, -0.47], [0.76, -0.36], [0.95, -0.20], [1.0, -0.05], [0.97, 0.07], [0.88, 0.18], [0.76, 0.29], [0.55, 0.40], [0.28, 0.480], [0.0, 0.5]];
	let whole = o.whole ?? false;
	if whole { let all = new_curve(rim.map(|e| at.call(1.0, e[0], e[1]))).points_along(30).map(|e| e.position); let left = new_curve(rim.map(|e| at.call(-1.0, e[0], e[1]))).points_along(30).map(|e| e.position); left.reverse(); out.add(drawn(sharp(all + left), colour, [], #{ gap: gap, soil: o.soil ?? 5 })); }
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
		out.add(drawn(half, colour, dark, #{ gap: gap, chalk: pale, soil: if whole { 0 } else { o.soil ?? 5 }, under: !whole, wash: !whole, lie: |p| { let d = p - at.call(side, 0.0, 0.0); side * (0.45 + d.y / k * 0.8) } }));
		let l = |list, size| line(list.map(q), (k * size).max(1.0));
		// The lips, dry.
		let up = sharp(new_curve([[0.0, 0.246], [0.08, 0.240], [0.24, 0.258], [0.37, 0.279]].map(q)).points_along(10).map(|e| e.position) + new_curve([[0.37, 0.279], [0.18, 0.277], [0.0, 0.283]].map(q)).points_along(10).map(|e| e.position));
		let low = sharp(new_curve([[0.0, 0.284], [0.18, 0.279], [0.36, 0.281]].map(q)).points_along(10).map(|e| e.position) + new_curve([[0.36, 0.281], [0.20, 0.322], [0.0, 0.330]].map(q)).points_along(10).map(|e| e.position));
		out.add(up.flood(#{ color: "rgba(72, 24, 22, 0.72)" }, #{ grain: 0.2 })); out.add(low.flood(#{ color: "rgba(104, 40, 32, 0.55)" }, #{ grain: 0.25 }));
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
			out.add(ball.flood(#{ color: "#a99a80" })); let c = q.call([0.475, -0.008]); let r = k * 0.030;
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
		let skin = new_canvas(); for i in 0..(k * 0.10).to_int().min(90) { let e = q.call([random() * 0.95, random_range(-0.45, 0.45)]); skin.add(new_circle(e, 0.5 + k * 0.0013 * random()).flood(#{ color: "rgba(40, 22, 16, 0.6)" })); } out.add(within(skin, half));
		let o = new_polyline(edge); out.add(new_curve(edge), nib(global::PEN, (k * 0.006).max(1.2) * far));
	}
	out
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
