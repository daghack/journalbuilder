// The Black Halls: what its drafts share word for word, so it's kept once:
// the notebook's binding and grit, the ruled darks, the sand's pens and
// falls, and the second and third drafts' scenes. Each draft imports it
// beside its own lib.
// import "lib/black_halls_common" as common;

import "lib/inks" as inks;
import "lib/chance" as chance;
import "lib/shapes" as shapes;
import "lib/engraving" as engraving;
import "lib/leaves" as leaves;
import "lib/halls" as build;

// Lamp-black: the stone, the dark.
fn ink() { "#17120d" }

// The sand: ochre, a little dull.
fn sand() { "#8c6531" }

// Light: lamp-gold, and the paler gold of the sun far up a shaft.
fn gold() { "#d9a441" }

fn sun() { "#f0cf78" }

// The dark: indigo, deep, and the dark with no bottom.
fn indigo() { "#1b2148" }

fn deep() { "#12162e" }

// Umber: the dark near a light, warm.
fn umber() { "#3e2714" }

// The ink the halls are cut in near a light at `at` (on the page): umber
// close to it, going to indigo `r` away and the deepest dark past that.
// A gradient, to give stone as its ink.
fn dark_ink(at, r) { new_gradient([[0.0, umber()], [0.3, "#2a1c14"], [0.62, indigo()], [1.0, deep()]], #{ center: at, radius: r }) }

// The same, down the page from `top` to `bottom` (on the page's y).
fn dark_ink_down(top, bottom) { new_gradient([[0.0, umber()], [0.3, "#2a1c14"], [0.65, indigo()], [1.0, deep()]], #{ from: vec2(0, top), to: vec2(0, bottom) }) }

// A glaze of colour over the closed `region`: an airbrush laid across it
// in bands `gap` apart (14), pressing `strength` (0.4), so it builds up
// even and soft at its edges. As a canvas. o: gap, angle (0.3).
fn glaze(region, colour, strength, o) {
	let c = new_canvas();
	if region.is_empty { return c; }
	let gap = o.gap ?? 14.0;
	c.add(region.hatch(gap, #{ angle: o.angle ?? 0.3, fill_rule: "nonzero" }), new_style(new_brush_style(colour, "Airbrush", #{ brush_size: gap * 2.0, min_pressure: strength * 0.85, max_pressure: strength, pressure_profile: "constant" }), new_handwriting_style()));
	c
}

// A glow about `at` (on the page), `r` across, soft to nothing at its
// edge: airbrush rings, pressing `strength` at the middle. As a canvas.
fn glow(at, r, colour, strength) {
	let c = new_canvas();
	let n = 5;
	for k in 0..n {
		let f = (k + 0.5) / n;
		let rr = r * f;
		let ring = if rr < 4.0 { new_line(at - vec2(0.5, 0), at + vec2(0.5, 0)) } else { new_circle(at, rr) };
		c.add(ring, new_style(new_brush_style(colour, "Airbrush", #{ brush_size: r * 0.55, min_pressure: strength * (1.0 - f) * 0.9, max_pressure: strength * (1.0 - f), pressure_profile: "constant" }), new_handwriting_style()));
	}
	c
}

// A leaf of the notebook (leaves::leaf): tea-stained and foxed, never
// burnt, the grit of the halls in its gutter. o as leaves::leaf takes it,
// and grit (1, how much sand), fox_box ([x0, y0, x1, y1]: where alone it's
// foxed, off a plate printed dark).
fn leaf(name, seed, o) {
	let oo = #{
		ink: ink(), tea: [112, 84, 46], stain_size: [130, 90], stain_strength: [0.1, 0.07],
		fox: [122, 90, 46], foxing: 130, foxing_margin: 40, burn: 0.0,
	} + o;
	if o.fox_box != () { oo.foxing = 0; }
	let l = leaves::leaf(name, seed, oo);
	if o.fox_box != () { l.under.add(leaves::foxing(o.fox_box, 90, seed, [122, 90, 46])); }
	l.over.add(grit(l.size, seed, o.grit ?? 1.0));
	l
}

// Sand caught in the book: grains drifted along its foot and the gutter,
// a few strays over the rest, `amount` times as many (1 is a little).
fn grit(size, seed, amount) {
	let c = new_canvas();
	let dots = new_path();
	let n = (420.0 * amount).to_int();
	for k in 0..n {
		let f = chance::of(seed, k, 91);
		let y = size.y - 6.0 - (size.y * 0.22) * (f ** 3.0);
		let x = 10.0 + (size.x - 20.0) * chance::of(seed, k, 92);
		if k % 5 == 0 { y = 20.0 + (size.y - 40.0) * chance::of(seed, k, 93); }
		dots.append(new_circle(vec2(x, y), 0.6 + 1.2 * (chance::of(seed, k, 94) ** 2.0)));
	}
	c.add(dots, sand_pen("Ink Pen", 1.1, 0.6, 0.95, "constant", #{ ink: "rgba(140, 101, 49, 0.8)" }));
	c
}

// The leaf as a page, walled with the account (leaves::bind; o as it
// takes it, the wall's glyphs 17 across by default). o.buried, #{ canvas,
// shape }: what lies over the writing, the wall and the notes cut back out
// of its shape: a drift of sand across the page.
fn bind(leaf, account, o) {
	let oo = #{ size: 17.0, density: 0.5 } + o;
	if o.buried == () { return leaves::bind(leaf, account, oo); }
	let page = new_canvas();
	page.add(leaf.under);
	page.add(leaves::wall(account, new_rectangle(leaf.size / 2.0, leaf.size.x - 100, leaf.size.y - 100), leaf.avoid, leaves::wall_hand(oo.size, leaf.ink), oo));
	page.add(leaf.figures);
	page.add(o.buried.canvas, #{ covers: o.buried.shape });
	page.add(leaf.over);
	new_page(#{ name: leaf.name, size: leaf.size }).add(page)
}

// A note in the cursive, on the leaf (leaves::jot, o as it takes it;
// 30 across unless o.size says).
fn jot(leaf, text, at, width, o) { leaves::jot(leaf, text, at, width, #{ size: 30.0 } + o) }

// A plate's frame, round the closed `frame`: a rule, and a hair rule
// outside it. As a canvas.
fn border(frame) {
	let c = new_canvas();
	c.add(frame, edge_pen(ink(), 1.1));
	c.add(frame.offset(7.0, #{}), joint_pen(ink(), 0.4));
	c
}

// The pen the faces are hatched in, `w` wide.
fn hatch_pen(ink, w) {
	new_style(new_brush_style(ink, "Ink Pen", #{ brush_size: w, min_pressure: 0.8, max_pressure: 0.9, pressure_profile: "constant", pressure_wander: 0.08, color_jitter: 0.03 }),
		new_handwriting_style(#{ stroke_warp: 0.35, stroke_warp_length: 70.0 }))
}

// Hatching across the closed `shape`, lines `gap` apart at `angle`, on a
// grid the same for every shape (each line at a whole number of gaps from
// the page's corner), so shapes side by side are hatched as one.
fn ruled(shape, gap, angle) {
	let b = shape.bounds();
	let along = vec2(angle.cos(), angle.sin());
	let across = vec2(-along.y, along.x);
	let lo = 1e9;
	let hi = -1e9;
	let tlo = 1e9;
	let thi = -1e9;
	for p in [b.min, b.max, vec2(b.min.x, b.max.y), vec2(b.max.x, b.min.y)] {
		let d = p.dot(across);
		let t = p.dot(along);
		lo = min(lo, d);
		hi = max(hi, d);
		tlo = min(tlo, t);
		thi = max(thi, t);
	}
	let lines = new_path();
	let k = (lo / gap).floor().to_int();
	while k * gap <= hi {
		let d = k * gap;
		lines.append(new_line(across * d + along * (tlo - 2.0), across * d + along * (thi + 2.0)));
		k += 1;
	}
	lines.erase_outside(shape)
}

// t's way from a to b, 0 to 1, held there past them.
fn ramp(t, a, b) { max(0.0, min(1.0, (t - a) / (b - a))) }

// The pens the edges and joints are ruled in.
fn edge_pen(ink, w) {
	new_style(new_brush_style(ink, "Rough Ink", #{ brush_size: w, min_pressure: 0.5, max_pressure: 0.85, pressure_profile: "taper", pressure_wander: 0.12, color_jitter: 0.03 }),
		new_handwriting_style(#{ stroke_warp: w * 0.4, stroke_warp_length: 80.0 }))
}

fn joint_pen(ink, w) {
	new_style(new_brush_style(ink, "Ink Pen", #{ brush_size: w, min_pressure: 0.5, max_pressure: 0.8, pressure_profile: "taper", pressure_wander: 0.2, color_jitter: 0.03 }),
		new_handwriting_style(#{ stroke_warp: w * 0.5, stroke_warp_length: 40.0 }))
}

// The pen sand is drawn in: `brush` at `w`, pressing from lo to hi as
// `profile` has it. o: ink (sand()), warp (1.2).
fn sand_pen(brush, w, lo, hi, profile, o) {
	new_style(new_brush_style(o.ink ?? sand(), brush, #{ brush_size: w, min_pressure: lo, max_pressure: hi, pressure_profile: profile, color_jitter: 0.05 }),
		new_handwriting_style(#{ stroke_warp: o.warp ?? 1.2, stroke_warp_length: 50.0 }))
}

// Ink gone brown-grey: pencil, the paler lines.
fn dust() { "#5a4a3a" }

// Rust: the ink of the one note a page that matters.
fn rust() { "#7c2c17" }

// The notes' cursive (leaves::note_hand) as it's written at the end, by a
// hand that's failing: bigger, shaking, the lines running off level.
fn failing_hand(size, ink) {
	#{
		style: new_style(new_brush_style(ink, "Rough Ink", #{ brush_size: size * 0.036,
			min_pressure: 0.25, max_pressure: 0.7, pressure_profile: "taper", pressure_wander: 0.3, color_jitter: 0.06,
			ink_load: 0.5, redip_every: 90,
		}), new_handwriting_style(#{ glyph_rotation_jitter: 0.09, glyph_position_jitter: [size * 0.05, size * 0.07], glyph_scale_jitter: 0.1, baseline_wander: size * 0.3, stroke_warp: size * 0.04, stroke_warp_length: 30.0 })),
		type: new_type_style(glyphset("ayan"), size, #{ glyph_tracking: 0.04 }),
		paragraph: new_paragraph_style(#{ line_height: 1.4, line_start_jitter: size * 0.5, line_gap_jitter: size * 0.15 }),
	}
}

// How near p is to whoever looks: what's nearer is drawn over.
fn depth(p) { p.x + p.y + p.z }

// Which way a, b, c turn: positive one way, negative the other.
fn turn(a, b, c) { (b.x - a.x) * (c.y - a.y) - (b.y - a.y) * (c.x - a.x) }

// The unit vector down `down` ("z", "x" or "y": the way things fall),
// and two across it, as vec3s: #{ g, e1, e2 }.
fn fall(down) {
	if down == "x" { #{ g: vec3(-1, 0, 0), e1: vec3(0, 1, 0), e2: vec3(0, 0, 1) } }
	else if down == "y" { #{ g: vec3(0, -1, 0), e1: vec3(0, 0, 1), e2: vec3(1, 0, 0) } }
	else { #{ g: vec3(0, 0, -1), e1: vec3(1, 0, 0), e2: vec3(0, 1, 0) } }
}

// A stream of sand spilling from `from` and falling to `to` (vec3s),
// arcing out as far as `to` lies off straight down from it: strands that
// spread as they fall, loose grains about them; what the world hides of
// it left out. As #{ canvas, cover (the shape of what's seen of it, to
// cut what's behind it back from) }. o: down ("z"), w (0.35, how wide it
// leaves the hole, in cells), spread (0.6, how much wider it lands),
// strands (7), grains (1), seed (0), ink.
fn stream(v, zb, from, to, o) {
	let seed = o.seed ?? 0;
	let fr = fall(o.down ?? "z");
	let d = to - from;
	let drop = fr.g * d.dot(fr.g);
	let off = d - drop;
	let len = d.length() + off.length();
	let w = o.w ?? 0.35;
	let spread = o.spread ?? 0.6;
	let ns = o.strands ?? 7;
	// across the fall as the eye sees it, and along the eye's line
	let gg = fr.g;
	let lat = vec3(gg.y - gg.z, gg.z - gg.x, gg.x - gg.y);
	lat = lat * (1.0 / lat.length());
	let dep = vec3(gg.y * lat.z - gg.z * lat.y, gg.z * lat.x - gg.x * lat.z, gg.x * lat.y - gg.y * lat.x);
	let strands = [];
	let core = [];
	let steps = max((len / 0.15).to_int(), 4);
	for i in 0..=steps {
		let f = i * 1.0 / steps;
		core.push(from + off * f + drop * (f * f));
	}
	for k in 0..ns {
		let side = (k * 1.0 / max(ns - 1, 1) - 0.5) * 2.0;
		let ph = chance::of(seed, k, 11) * 6.28;
		let start = 0.02 * chance::of(seed, k, 16);
		let dz = chance::either_way(seed, k, 17);
		let pts = [];
		for i in 0..=steps {
			let f = i * 1.0 / steps;
			if f < start { continue; }
			let wid = w * (1.0 + spread * f * f);
			let wob = 0.05 * (f * 29.0 + ph).sin() * f;
			pts.push(core[i] + lat * (side * wid * 0.5 + wob) + dep * (dz * wid * 0.4));
		}
		strands.push(pts);
	}
	let c = new_canvas();
	let ink = o.ink ?? sand();
	let lines = zb.visible(v, strands, #{ eps: 0.2 });
	c.add(lines, sand_pen("Ink Pen", 0.42, 0.4, 0.85, "constant", #{ ink: ink, warp: 0.3 }));
	let gpts = [];
	let ng = ((o.grains ?? 1.0) * len * 5.0).to_int();
	for k in 0..ng {
		let f = chance::of(seed, k, 12);
		let i = (f * steps).to_int();
		let wid = w * (1.0 + spread * f * f) * 1.5;
		gpts.push(core[i] + lat * (wid * 0.5 * chance::either_way(seed, k, 13)) + dep * (wid * 0.5 * chance::either_way(seed, k, 14)));
	}
	let dots = new_path();
	for (q, k) in zb.visible_points(v, gpts, #{ eps: 0.2 }) { dots.append(new_circle(q, 0.35 + 0.45 * chance::of(seed, k, 15))); }
	c.add(dots, sand_pen("Ink Pen", 0.45, 0.7, 0.9, "constant", #{ ink: ink, warp: 0.0 }));
	let cover = zb.visible(v, [core], #{ eps: 0.2 });
	if !cover.is_empty { cover = cover.offset(w * v.cell * 0.45 + 0.8, #{ caps: "round" }); }
	#{ canvas: c, cover: cover }
}

// The points round a cone's base, n of them, as vec3s.
fn rim(at, r, e1, e2, n) {
	let out = [];
	for k in 0..n { out.push(at + e1 * (r * (k * 6.2831853 / n).cos()) + e2 * (r * (k * 6.2831853 / n).sin())); }
	out
}

// The convex hull of points on the page, as a closed shape.
fn hull(points) {
	let pts = points;
	pts.sort(|a, b| if a.x < b.x || (a.x == b.x && a.y < b.y) { -1 } else if a.x == b.x && a.y == b.y { 0 } else { 1 });
	let lower = [];
	for p in pts {
		while lower.len() >= 2 && turn(lower[lower.len() - 2], lower[lower.len() - 1], p) <= 0.0 { lower.pop(); }
		lower.push(p);
	}
	let upper = [];
	for i in 0..pts.len() {
		let p = pts[pts.len() - 1 - i];
		while upper.len() >= 2 && turn(upper[upper.len() - 2], upper[upper.len() - 1], p) <= 0.0 { upper.pop(); }
		upper.push(p);
	}
	lower.pop();
	upper.pop();
	new_polyline(lower + upper, #{ closed: true })
}

// A cone of sand heaped where a stream lands: its foot a circle `r`
// across about `at` (a vec3, on the ground), `h` high, lying the way
// o.down says; stippled thicker on its shaded side, a few lines down its
// slope, its foot's edge where it shows. As #{ canvas, cover }. o: down
// ("z"), seed (0), ink, light (a vec3 toward the light: straight up the
// way it lies).
fn cone(v, zb, at, r, h, o) {
	let seed = o.seed ?? 0;
	let fr = fall(o.down ?? "z");
	let apex = at - fr.g * h;
	let base = rim(at, r, fr.e1, fr.e2, 48);
	let flat = [v.point(apex)];
	for p in base { flat.push(v.point(p)); }
	let sil = hull(flat);
	let samples = [];
	let dots = [];
	let light = o.light ?? -fr.g;
	let eye = vec3(1, 1, 1) / 1.732;
	let n = (r * r * 30.0).to_int() + 40;
	for k in 0..n {
		let a = chance::of(seed, k, 21) * 6.2831853;
		let u = chance::of(seed, k, 22).sqrt();
		let ca = a.cos();
		let sa = a.sin();
		let p = apex + (at - apex) * u + (fr.e1 * ca + fr.e2 * sa) * (r * u);
		// its slope's outward normal
		let nrm = ((fr.e1 * ca + fr.e2 * sa) * h - fr.g * r).normalized();
		if nrm.dot(eye) <= 0.0 { continue; }
		samples.push(p);
		let lit = max(0.0, nrm.dot(light));
		if chance::of(seed, k, 23) < 0.25 + 0.75 * (1.0 - lit) { dots.push(p); }
	}
	let c = new_canvas();
	let ink = o.ink ?? sand();
	let dp = new_path();
	for (q, k) in zb.visible_points(v, dots, #{ eps: 0.08 }) { dp.append(new_circle(q, 0.35 + 0.45 * chance::of(seed, k, 24))); }
	c.add(dp, sand_pen("Ink Pen", 0.5, 0.7, 0.9, "constant", #{ ink: ink, warp: 0.0 }));
	// slope lines on its shaded side, and its foot
	let slopes = [];
	for k in 0..14 {
		let a = 6.2831853 * k / 14.0 + chance::of(seed, k, 25) * 0.2;
		let dir = fr.e1 * a.cos() + fr.e2 * a.sin();
		let nrm = (dir * h - fr.g * r).normalized();
		if nrm.dot(eye) <= 0.05 || nrm.dot(light) > 0.55 { continue; }
		let t0 = 0.12 + 0.2 * chance::of(seed, k, 26);
		let line = [];
		for i in 0..=10 { line.push(apex + (at + dir * r - apex) * (t0 + (0.97 - t0) * i / 10.0)); }
		slopes.push(line);
	}
	let foot = [];
	for k in 0..=48 {
		let a = 6.2831853 * k / 48.0;
		let dir = fr.e1 * a.cos() + fr.e2 * a.sin();
		if (dir * h - fr.g * r).normalized().dot(eye) > -0.2 { foot.push(at + dir * r); } else if foot.len() > 0 { slopes.push(foot); foot = []; }
	}
	if foot.len() > 1 { slopes.push(foot); }
	c.add(zb.visible(v, slopes, #{ eps: 0.1 }), sand_pen("Ink Pen", 0.5, 0.3, 0.75, "taper", #{ ink: ink, warp: 0.6 }));
	let hidden = zb.hiding(v, samples, #{ eps: 0.1 });
	let cover = if hidden.is_empty { sil } else { sil.copy().subtract(hidden) };
	#{ canvas: c, cover: cover }
}

// Ripples the wind left on a floor of sand, the top of the block `b`
// (whose top is sand): crests across it every `gap` cells, wandering,
// where they show. A path. o: seed (0), gap (0.7), along ("x": the way
// the crests run).
fn ripples(v, zb, b, o) {
	let seed = o.seed ?? 0;
	let gap = o.gap ?? 0.7;
	let z = (b.z + b.h) * 1.0;
	let strokes = [];
	let ax = (o.along ?? "x") == "x";
	let lo = if ax { b.y } else { b.x };
	let hi = if ax { b.y + b.d } else { b.x + b.w };
	let a0 = if ax { b.x } else { b.y };
	let a1 = if ax { b.x + b.w } else { b.y + b.h };
	if !ax { a1 = b.y + b.d; }
	let k = 0;
	let q = lo + gap * 0.5;
	while q < hi - 0.2 {
		let ph = chance::of(seed, k, 31) * 6.28;
		let amp = 0.12 + 0.12 * chance::of(seed, k, 32);
		let s0 = a0 + 0.3 + chance::of(seed, k, 33) * (a1 - a0) * 0.3;
		let s1 = a1 - 0.3 - chance::of(seed, k, 34) * (a1 - a0) * 0.3;
		let pts = [];
		let t = s0;
		while t <= s1 {
			let off = amp * (t * 1.3 + ph).sin() + 0.08 * (t * 3.1 + ph * 2.0).sin();
			let c = q + off;
			if c > lo && c < hi { pts.push(if ax { vec3(t, c, z) } else { vec3(c, t, z) }); }
			t += 0.2;
		}
		if pts.len() > 2 { strokes.push(pts); }
		q += gap * (0.8 + 0.4 * chance::of(seed, k, 35));
		k += 1;
	}
	zb.visible(v, strokes, #{ eps: 0.05 })
}

// Dust hanging in the shaft `sh` (shaft), `n` motes of it where they
// show: a path of dots.
fn motes(v, zb, sh, n, seed) {
	let pts = [];
	for k in 0..n {
		let an = chance::of(seed, k, 41) * 6.2831853;
		let rr = sh.r * chance::of(seed, k, 42).sqrt() * 0.95;
		let a = rr * an.cos();
		let b = rr * an.sin();
		let f = chance::of(seed, k, 43);
		let at = sh.at;
		pts.push(if sh.down == "x" { vec3(sh.floor + (at.x - sh.floor) * f, at.y + a, at.z + b) }
			else if sh.down == "y" { vec3(at.x + b, sh.floor + (at.y - sh.floor) * f, at.z + a) }
			else { vec3(at.x + a, at.y + b, sh.floor + (at.z - sh.floor) * f) });
	}
	let out = new_path();
	for (q, k) in zb.visible_points(v, pts, #{ eps: 0.0 }) { out.append(new_circle(q, 0.25 + 0.3 * chance::of(seed, k, 44))); }
	out
}

// Fingers come round from behind an edge and laid along a face: on the
// plane `pl` (as on takes it), their roots at (u, v) on it, reaching
// `reach` cells along `dir` (a vec2 on the plane, (u, v)), `n` of them
// side by side along `across` (another), each `w` cells thick; long,
// many-jointed, the middle ones longest, their tips hooked back. As
// #{ shape (closed, on the page), knuckles (points on the page) }.
// o: seed (0), spread (1.25: how far apart, in widths), hook (0.3).
fn fingers(v, pl, u, vv, dir, across, reach, n, w, o) {
	let seed = o.seed ?? 0;
	let spread = o.spread ?? 1.25;
	let hook = o.hook ?? 0.3;
	let shape = new_path();
	let knuckles = [];
	for i in 0..n {
		let mid = (i - (n - 1) / 2.0) / max(n * 0.5, 1.0);
		let len = reach * (1.0 - 0.35 * mid * mid) * (0.92 + 0.16 * chance::of(seed, i, 61));
		let base = vec2(u, vv) + across * (w * spread * (i - (n - 1) / 2.0));
		let spine = [];
		let widths = [];
		let steps = 14;
		for k in 0..=steps {
			let f = k * 1.0 / steps;
			let bend = hook * f * f * f * len;
			let q = base + dir * (len * f) - across * (bend * (0.5 + mid * 0.6));
			spine.push(v.point(build::on(pl, q.x, q.y)));
			let joint = 1.0 + 0.18 * ((f * 3.0 * 3.14159).sin()).abs();
			widths.push(w * v.cell * (1.0 - 0.6 * f * f) * joint);
			if k == 5 || k == 10 { knuckles.push(v.point(build::on(pl, q.x, q.y))); }
		}
		shape.append(new_tube(spine, widths, #{ caps: "round" }));
	}
	#{ shape: shape.copy().union(new_path(), #{ fill_rule: "nonzero" }), each: shape, knuckles: knuckles }
}

// A wash of colour over the closed `region`: watercolour laid thin.
// o: ink (sand()), strength (0.3).
fn tint(region, o) {
	let c = new_canvas();
	if region.is_empty { return c; }
	let st = o.strength ?? 0.3;
	c.add(region.hatch(3.0, #{ angle: 0.4, fill_rule: "nonzero" }), new_style(new_brush_style(o.ink ?? sand(), "Smooth Watercolor", #{ brush_size: 6.0, min_pressure: st * 0.8, max_pressure: st, pressure_profile: "constant" }), new_handwriting_style()));
	c
}

// The title: the halls cut open, a block of the desert lifted out with
// them in it: the dunes on top, a crack in them the sand goes down, and
// under it hall under hall, the stone cut back to show them: stairs down
// from one to the next, doors out of all of them into more, the sand
// going down through a hole in every floor to the bottom, where it's
// dark; and in one hall down is the wall.
fn title_world() {
	let m = #{ course: 2, stretch: 5, paving: 4 };
	let w = [iso::block(0, 0, 0, 40, 40, 44, m)];
	let rooms = [
		// under the dunes: a hall at the corner, a lesser one beside it
		iso::block(8, 21, 36, 33, 20, 7),
		iso::block(25, 3, 36, 16, 15, 6),
		iso::block(27, 18, 36, 4, 3, 4),
		// the long hall
		iso::block(3, 11, 25, 38, 30, 9),
		// the hall where down is the wall, and the room beside it
		iso::block(11, 19, 15, 30, 22, 8),
		iso::block(29, 2, 15, 12, 13, 8),
		// the bottom
		iso::block(5, 5, 3, 36, 36, 10),
	];
	let holes = [
		// the crack, the holes the sand goes down, and a stairwell
		iso::block(18, 27, 43, 4, 5, 1),
		iso::block(18, 27, 34, 4, 4, 2),
		iso::block(18, 27, 23, 4, 4, 2),
		iso::block(18, 27, 13, 4, 4, 2),
		iso::block(27, 31, 34, 13, 3, 2),
		// where the stairs cut by the block's sides go up through floors
		iso::block(11, 37, 34, 13, 3, 2),
		iso::block(37, 19, 23, 3, 13, 2),
		iso::block(18, 37, 13, 14, 3, 2),
	];
	w = iso::carve(w, rooms + holes);
	// the stair up from the long hall to the hall under the dunes
	w += build::flight([27, 31, 25], [0, 0, 1], [1, 0, 0], [0, 1, 0], 11, m + #{ wide: 3 });
	// pillars down the long hall
	for k in 0..3 { w.push(iso::block(8 + 10 * k, 15, 25, 2, 2, 9, m)); }
	// in the hall where down is the wall: a stair up its back wall the
	// wall's way, a door in its floor
	w += build::flight([11, 22, 17], [1, 0, 0], [0, 1, 0], [0, 0, 1], 12, m + #{ wide: 2, thick: 2, up: 0 });
	w = build::door(w, 11, 30, 15, "y", 4, 3, 2);
	// stairs cut through by the block's sides, the steps in profile
	w += build::flight([12, 37, 25], [0, 0, 1], [1, 0, 0], [0, 1, 0], 11, m + #{ wide: 3, thick: 2 });
	w += build::flight([37, 31, 15], [0, 0, 1], [0, -1, 0], [1, 0, 0], 10, m + #{ wide: 3, thick: 2 });
	w += build::flight([31, 37, 3], [0, 0, 1], [-1, 0, 0], [0, 1, 0], 12, m + #{ wide: 3, thick: 2 });
	// stairs down to the bottom, round its walls
	w += build::flight([5, 41, 3], [0, 0, 1], [0, -1, 0], [1, 0, 0], 10, m + #{ wide: 3, thick: 2 });
	// doors out of every hall into more
	w = build::door(w, 6, 25, 36, "y", 3, 4, 2);
	w = build::door(w, 13, 19, 36, "x", 3, 4, 2);
	w = build::door(w, 1, 20, 25, "y", 3, 5, 2);
	w = build::door(w, 1, 30, 25, "y", 3, 5, 2);
	w = build::door(w, 32, 1, 15, "x", 3, 5, 2);
	w = build::door(w, 20, 3, 3, "x", 4, 6, 2);
	w = build::door(w, 3, 14, 3, "y", 4, 6, 2);
	w = build::door(w, 31, 3, 3, "x", 3, 6, 2);
	// the dunes: the desert's floor over all of it, heaped in ridges
	// with their steep faces downwind, a cell at a time
	let dunes = [];
	for x in 0..40 {
		let run = 0;
		let start = 0;
		for y in 0..=40 {
			let h = -1;
			if y < 40 && !(x >= 18 && x < 22 && y >= 27 && y < 32) {
				let u = (x * 0.8 + y * 0.45) / 11.0;
				let t = u - u.floor();
				let pr = if t < 0.72 { t / 0.72 } else { (1.0 - t) / 0.28 };
				h = (1.6 + 3.6 * pr * (0.65 + 0.35 * (y * 0.19 + x * 0.05).sin())).round().to_int();
			}
			if y > 0 && (h != run || y == 40) {
				if run > 0 { dunes.push(iso::block(x, start, 44, 1, y - start, run, #{ mat: "sand" })); }
				start = y;
			}
			if y == 0 { start = 0; }
			run = h;
		}
	}
	// the sand that's come down, on every floor
	for d in [[14, 25, 36, 10, 8, 1], [16, 24, 25, 10, 12, 1], [15, 25, 15, 9, 10, 1], [10, 16, 3, 24, 22, 1], [16, 24, 4, 12, 12, 1]] {
		dunes.push(iso::block(d[0], d[1], d[2], d[3], d[4], d[5], #{ mat: "sand" }));
	}
	w + dunes
}

// How high the city stands at a cell of its plan (in levels), worked out
// from the plan's seed: a few broad swells and a little noise, no two
// cells side by side more than three levels apart.
fn city_levels(g, seed) {
	let h = [];
	for i in 0..g {
		for j in 0..g {
			let a = 4.0 + 2.2 * (i * 0.47 + 0.7).sin() + 2.0 * (j * 0.53 + 2.1).cos() + 1.4 * ((i - j) * 0.29).sin();
			h.push(max(0, min(10, (a + 2.0 * chance::either_way(seed, i * 31 + j, 1)).round().to_int())));
		}
	}
	for pass in 0..4 {
		for i in 0..g {
			for j in 0..g {
				for nb in [[i + 1, j], [i, j + 1]] {
					if nb[0] >= g || nb[1] >= g { continue; }
					let a = h[i * g + j];
					let b = h[nb[0] * g + nb[1]];
					if a - b > 3 { h[nb[0] * g + nb[1]] = a - 3; }
					if b - a > 3 { h[i * g + j] = b - 3; }
				}
			}
		}
	}
	h
}

// The beam that meets itself: along x, along y, back up z to where it
// began, its first few cells drawn over its last.
fn city_beam(x, y, z, l) {
	let o = #{ course: 2, stretch: 6, paving: 0 };
	[
		iso::block(x, y, z, l + 2, 2, 2, o),
		iso::block(x + l, y + 2, z, 2, l, 2, o),
		iso::block(x + l, y + l, z + 2, 2, 2, l - 2, o),
		iso::block(x, y, z, 4, 2, 2, o + #{ lift: 3 * l }),
	]
}

// The second hall: a stairwell, cut open, going down. Its stair goes
// round its four walls a flight to a wall, a door at every turn, the
// sand coming down the middle; the light from the top gives out a few
// turns down, and the stair goes on.
fn well_world(sides) {
	let m = #{ course: 2, stretch: 5, paving: 3 };
	let hgt = sides * 8 + 4;
	// the two far walls; the near two cut away, the stair left standing
	let w = [iso::block(0, 0, 0, 3, 23, hgt, m), iso::block(3, 0, 0, 20, 3, hgt, m)];
	let wm = m + #{ wide: 3, thick: 2, deep: 2 };
	let corners = [[3, 3], [20, 3], [20, 20], [3, 20]];
	let z = hgt;
	for k in 0..sides {
		let c = corners[k % 4];
		w.push(iso::block(c[0], c[1], z - 2, 3, 3, 2, m));
		let f = z - 8;
		w += if k % 4 == 0 { build::flight([20, 3, f], [0, 0, 1], [-1, 0, 0], [0, 1, 0], 7, wm) }
			else if k % 4 == 1 { build::flight([20, 20, f], [0, 0, 1], [0, -1, 0], [1, 0, 0], 7, wm) }
			else if k % 4 == 2 { build::flight([6, 20, f], [0, 0, 1], [1, 0, 0], [0, 1, 0], 7, wm) }
			else { build::flight([3, 6, f], [0, 0, 1], [0, 1, 0], [1, 0, 0], 7, wm) };
		// a door off every landing on the far walls
		if k % 4 == 0 { w = build::door(w, 3, 1, z, "x", 3, 5, 2); w = build::door(w, 1, 3, z, "y", 3, 5, 2); }
		if k % 4 == 1 { w = build::door(w, 20, 1, z, "x", 3, 5, 2); }
		if k % 4 == 3 { w = build::door(w, 1, 20, z, "y", 3, 5, 2); }
		z -= 8;
	}
	w
}

// One down's hall: what stands on the floor at z = 0, all of it lower
// than it is far from the two walls, so the hall turned onto either wall
// never meets it.
fn downs_world() {
	let w = [];
	let mason = #{ course: 2, stretch: 5, paving: 5 };
	// the dais, and steps up to it
	w.push(iso::block(22, 22, 0, 18, 18, 3, mason));
	w += build::flight([43, 25, 0], [0, 0, 1], [-1, 0, 0], [0, 1, 0], 3, mason + #{ wide: 12 });
	w += build::flight([25, 43, 0], [0, 0, 1], [0, -1, 0], [1, 0, 0], 3, mason + #{ wide: 12 });
	// the black door standing on it
	w.push(iso::block(28, 33, 3, 2, 2, 13, mason));
	w.push(iso::block(35, 33, 3, 2, 2, 13, mason));
	w.push(iso::block(27, 33, 16, 11, 2, 2, mason));
	w.push(iso::block(30, 33, 3, 5, 1, 13, #{ mat: "void" }));
	// an arcade along the dais's back
	for k in 0..4 { w.push(iso::block(23, 24 + k * 4, 3, 2, 2, 7, mason)); }
	w.push(iso::block(23, 24, 10, 2, 14, 2, mason));
	// the long stair up to the knot
	w += build::flight([12, 40, 0], [0, 0, 1], [0, -1, 0], [1, 0, 0], 20, mason + #{ wide: 4 });
	// a house with doors, at the far edge, and a stair to its roof
	let house = [iso::block(34, 6, 0, 11, 8, 7, mason)];
	house = build::door(house, 36, 12, 0, "x", 3, 3, 2);
	house = build::door(house, 41, 12, 0, "x", 3, 3, 2);
	house = build::door(house, 43, 8, 0, "y", 3, 3, 2);
	w += house;
	w += build::flight([27, 8, 0], [0, 0, 1], [1, 0, 0], [0, 1, 0], 7, mason + #{ wide: 3 });
	// a tower at the near corner, its door up where no floor reaches
	let tower = [iso::block(40, 40, 0, 5, 5, 22, mason)];
	tower = build::door(tower, 44, 41, 15, "y", 3, 4, 2);
	tower = build::door(tower, 41, 44, 3, "x", 3, 4, 2);
	w += tower;
	// a low wall along the near edge, doors through it
	let rim = [iso::block(6, 44, 0, 14, 2, 5, mason)];
	rim = build::door(rim, 9, 44, 0, "x", 3, 3, 2);
	rim = build::door(rim, 14, 44, 0, "x", 3, 3, 2);
	w += rim;
	w
}

// What's cut into each floor, below where the other halls can reach: a
// court sunk in it, sand lying in the bottom, and a stair down.
fn downs_floor() {
	let f = [iso::block(0, 0, -4, 48, 48, 4, #{ paving: 6, course: 2, stretch: 6 })];
	f = iso::carve(f, iso::block(6, 24, -3, 9, 10, 3));
	f.push(iso::block(6, 24, -3, 9, 10, 1, #{ mat: "sand" }));
	f += build::flight([6, 24, -2], [0, 0, 1], [1, 0, 0], [0, 1, 0], 2, #{ wide: 3, paving: 6 });
	f
}

fn map_rect(x0, y0, x1, y1) { shapes::closed([vec2(x0, y0), vec2(x1, y0), vec2(x1, y1), vec2(x0, y1)]) }

fn map_label(c, text, at, size) { c.add(leaves::centred(text, at, leaves::figures_hand(size, ink()))) }

fn map_arrow(a, b, head) {
	let d = (b - a).normalized();
	let s = vec2(-d.y, d.x);
	new_path().append(new_line(a, b)).append(new_polyline([b - d * head + s * (head * 0.5), b, b - d * head - s * (head * 0.5)]))
}

// Walls `t` thick round the closed `room`, cut through where `gaps` are.
fn map_walls(room, t, gaps) {
	let w = room.copy().offset(t, #{ join: "miter" });
	w.subtract(room);
	for g in gaps { w.subtract(g); }
	w
}
