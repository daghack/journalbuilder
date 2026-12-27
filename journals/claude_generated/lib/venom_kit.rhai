// The Venom Physic: what its sketches are drawn with. Everything alive in the book, a leg,
// a coil, an abdomen, a fang, is a body: a spine with a half width at every
// step along it, taken as round and lit from the upper left. What's drawn on
// a body is worked out on that round, so hatching bends about it, fur stands
// off it and scales crowd toward its edge.
// import "lib/venom_kit" as kit;
//   let leg = kit::body([vec2(0, 0), vec2(90, -40), vec2(200, 0)], |u| 14.0 - 6.0 * u, 3.0);
//   page.add(kit::engrave(leg, #{ gap: 3.0 }), kit::fine(kit::ink(), 0.5));
//   page.add(kit::outline(leg), kit::line(kit::ink(), 0.8));

// ---- inks ----

fn ink() { "#241710" }
fn blood() { "#8e2416" }
// Venom, wherever it's found, on every plate.
fn venom() { "#3f7a5c" }
fn wash_flesh() { "rgba(178, 92, 66, 0.34)" }
fn wash_ochre() { "rgba(176, 124, 52, 0.30)" }
fn wash_umber() { "rgba(92, 60, 34, 0.34)" }
fn wash_bone() { "rgba(214, 190, 140, 0.35)" }

// ---- pens ----

fn hand(passes, stray, warp) {
	new_handwriting_style(#{ passes: passes, pass_end_jitter: stray, stroke_warp: warp, stroke_warp_length: 40.0 })
}
// An outline: swelling and thinning, a little unsteady.
fn line(c, w) {
	new_style(new_brush_style(c, "Rough Ink", #{ brush_size: w, min_pressure: 0.3, max_pressure: 0.75, pressure_profile: "taper", pressure_wander: 0.25, pressure_wander_length: 30.0, color_jitter: 0.02 }), hand(1, 0.0, w * 0.5))
}
// The same weight all along, for closed shapes and heavy edges.
fn firm(c, w) {
	new_style(new_brush_style(c, "Rough Ink", #{ brush_size: w, min_pressure: 0.5, max_pressure: 0.75, pressure_profile: "constant", pressure_wander: 0.3, pressure_wander_length: 26.0 }), hand(1, 0.0, w * 0.4))
}
// The graver's line: light to heavy along its way, so a line drawn from the
// light into the dark swells as it goes.
fn fine(c, w) {
	new_style(new_brush_style(c, "Ink Pen", #{ brush_size: w, min_pressure: 0.12, max_pressure: 0.75, pressure_profile: "ramp", pressure_wander: 0.15 }), hand(1, 0.0, 0.0))
}
// The finest: thin at both ends.
fn hair(c, w) {
	new_style(new_brush_style(c, "Ink Pen", #{ brush_size: w, min_pressure: 0.12, max_pressure: 0.6, pressure_profile: "taper", pressure_wander: 0.2 }), hand(1, 0.0, 0.0))
}
fn even(c, w) {
	new_style(new_brush_style(c, "Ink Pen", #{ brush_size: w, min_pressure: 0.6, max_pressure: 0.7, pressure_profile: "constant" }), hand(1, 0.0, 0.0))
}
// A line found by going over it: two passes that don't agree.
fn sketch(c, w) {
	new_style(new_brush_style(c, "Rough Ink", #{ brush_size: w, min_pressure: 0.22, max_pressure: 0.72, pressure_profile: "taper", pressure_wander: 0.35, pressure_wander_length: 34.0, color_jitter: 0.03 }), hand(2, 3.4, 2.6))
}
// Got down in one go, for small quick things.
fn quick(c, w) {
	new_style(new_brush_style(c, "Rough Ink", #{ brush_size: w, min_pressure: 0.3, max_pressure: 0.75, pressure_profile: "taper", pressure_wander: 0.3 }), hand(1, 0.0, 1.1))
}
// Graphite, for what's drawn before the ink and what never gets any.
fn graphite() { "#3b342d" }
fn lead(w) {
	new_style(new_brush_style(graphite(), "Pencil", #{ brush_size: w * 1.7, min_pressure: 0.42, max_pressure: 0.74, pressure_profile: "taper", pressure_wander: 0.3, pressure_wander_length: 40.0 }), hand(2, 3.2, 2.2))
}
fn lead_once(w) {
	new_style(new_brush_style(graphite(), "Pencil", #{ brush_size: w * 1.7, min_pressure: 0.4, max_pressure: 0.72, pressure_profile: "taper", pressure_wander: 0.3 }), hand(1, 1.5, 1.5))
}
// A colourist's wash inside a shape.
fn wash(shape, c, o) {
	shape.flood(#{ color: c }, #{ texture: "wash", ragged: 2.6, offset: vec2(2.5, 2.0) } + o)
}

// ---- numbers ----

fn clamp(x, a, b) { if x < a { a } else if x > b { b } else { x } }
fn mix(a, b, t) { a + (b - a) * t }
fn ease(x) { let t = clamp(x, 0.0, 1.0); t * t * (3.0 - 2.0 * t) }
fn ramp(x, a, b) { ease((x - a) / (b - a)) }
fn dir(a) { vec2(a.cos(), a.sin()) }
fn jit(r) { random_range(-r, r) }
// Linear between the values of a list, by u from 0 to 1.
fn along(list, u) {
	let x = clamp(u, 0.0, 1.0) * (list.len() - 1);
	let i = x.floor().to_int();
	if i >= list.len() - 1 { return list[list.len() - 1] * 1.0; }
	mix(list[i] * 1.0, list[i + 1] * 1.0, ease(x - i))
}

// Between the values of [[x, value], ...] at x, easing.
fn knots(list, x) {
	if x <= list[0][0] { return list[0][1] * 1.0; }
	for i in 1..list.len() {
		if x < list[i][0] { return mix(list[i - 1][1] * 1.0, list[i][1] * 1.0, ease((x - list[i - 1][0]) / (list[i][0] - list[i - 1][0]))); }
	}
	list[list.len() - 1][1] * 1.0
}

// ---- bodies ----

// A body along the curve through `points` (or a path), `width` (|u|) its
// half width at u of the way along, sampled about every `step`.
fn body(points, width, step) {
	let way = if type_of(points) == "array" { new_curve(points) } else { points };
	let len = way.length();
	let n = max(4, (len / step).ceiling().to_int());
	let sp = [];
	for (q, i) in way.points_along(n + 1) {
		let t = dir(q.angle);
		let u = i * 1.0 / n;
		sp.push(#{ p: q.position, t: t, n: vec2(t.y, -t.x), w: max(0.01, width.call(u) * 1.0), dw: 0.0, u: u });
	}
	let ds = len / n;
	for i in 0..=n {
		let a = max(0, i - 1);
		let b = min(n, i + 1);
		sp[i].dw = (sp[b].w - sp[a].w) / ((b - a) * ds);
	}
	// The samples are kept in closures, which share them: a body passed to a
	// function would have them all copied otherwise.
	let find = |s| {
		let x = s / ds;
		if x < 0.0 { x = 0.0; } else if x > n { x = n * 1.0; }
		let i = min(x.floor().to_int(), n - 1);
		let f = x - i;
		let p = sp[i];
		let q = sp[i + 1];
		#{ p: p.p + (q.p - p.p) * f, t: p.t + (q.t - p.t) * f, n: p.n + (q.n - p.n) * f, w: p.w + (q.w - p.w) * f, dw: p.dw + (q.dw - p.dw) * f, u: (i + f) / n }
	};
	#{ find: find, all: || sp, len: len, ds: ds, n: n }
}

// The body at `s` along it: #{ p, t, n, w, dw, u }, where its spine is, the
// way it runs, its left, its half width, how fast that's growing, and how
// far along it is from 0 to 1.
fn at(b, s) { b.find.call(s) }
// The point `v` of the way out from the spine, 1 its left edge, -1 its right.
fn spot(b, s, v) {
	let a = at(b, s);
	a.p + a.n * (v * a.w)
}

// How dark the body is where `a` (from at) is, v across: 0 lit, 1 black.
fn dark_at(a, v) {
	let nz = max(0.0, 1.0 - v * v).sqrt();
	let k = clamp(-a.dw, -3.0, 3.0);
	let nx = a.n.x * v + a.t.x * k;
	let ny = a.n.y * v + a.t.y * k;
	let l = (nx * nx + ny * ny + nz * nz).sqrt() + 0.0001;
	let d = (-0.50 * nx - 0.62 * ny + 0.60 * nz) / l;
	let dark = 0.80 - d * 0.88;
	// light thrown back into the shadow's edge
	if d < 0.0 { dark -= 0.22 * ramp(v.abs(), 0.82, 1.0); }
	dark
}

// Its outline, closed.
fn outline(b) {
	let pts = [];
	let sp = b.all.call();
	for a in sp { pts.push(a.p + a.n * a.w); }
	sp.reverse();
	for a in sp { pts.push(a.p - a.n * a.w); }
	new_polyline(pts, #{ closed: true })
}
// One edge: 1 the left as it runs, -1 the right; or any line v between.
fn edge(b, v, u0, u1) {
	let pts = [];
	for a in b.all.call() { if a.u >= u0 && a.u <= u1 { pts.push(a.p + a.n * (a.w * v)); } }
	if pts.len() < 2 { return new_path(); }
	new_polyline(pts)
}

// Engraving across a body, as a path: lines round it `gap` apart, each cut
// off where the light reaches it, by turns longer and shorter.
// o: bulge (0.35, how far the lines bend along it, in half widths; the
// sign says which way), slant (0), from and to (along it), levels (how dark
// it must be for a line to be there, by turns), extra (|s, v, p| more
// dark), gain (1), lift (0, added to the dark), n (14), light (false: lines
// where it's lit instead, for drawing on black).
fn engrave(b, o) {
	let o = #{ gap: 3.0, bulge: 0.35, slant: 0.0, from: 0.0, to: b.len, levels: [0.34, 0.68, 0.48, 0.84], extra: (), gain: 1.0, lift: 0.0, n: 14, rough: 0.05, reach: 1.0, light: false, finish: () } + o;
	let out = new_path();
	let k = 0;
	let s = o.from * 1.0;
	let count = o.levels.len();
	while s < o.to {
		let th = o.levels[k % count] + jit(o.rough);
		let run = [];
		let first = 0.0;
		let last = 0.0;
		let mid = at(b, s);
		let done = if o.finish == () { 1.0 } else { o.finish.call(mid.p) };
		th += 0.35 * (1.0 - done);
		if mid.w > 0.8 && (done >= 1.0 || random() < done * 1.3 - 0.1) {
			for j in 0..=o.n {
				let v = (-1.0 + 2.0 * j / o.n) * o.reach;
				let nz = max(0.0, 1.0 - v * v).sqrt();
				let ss = s + (o.bulge * nz + o.slant * v) * mid.w;
				let on = false;
				if ss >= 0.0 && ss <= b.len {
					let a = at(b, ss);
					let p = a.p + a.n * (v * a.w);
					let d = dark_at(a, v) * o.gain + o.lift;
					if o.extra != () { d += o.extra.call(ss, v, p); }
					if o.light { d = 1.0 - d; }
					if d > th {
						on = true;
						if run.is_empty() { first = d; }
						last = d;
						run.push(p);
					}
				}
				if !on || j == o.n {
					if run.len() > 1 {
						if first > last { run.reverse(); }
						out.append(new_polyline(run));
					}
					run = [];
				}
			}
		}
		s += o.gap * (1.0 + jit(0.12));
		k += 1;
	}
	out
}

// Lines along a body, `rows` of them across, where it's dark: muscle,
// grain, the lie of a hide. o: from, to, levels, extra, dash (40, about how
// long a line runs), wob (0.03).
fn grain(b, rows, o) {
	let o = #{ from: 0.0, to: b.len, levels: [0.25, 0.6, 0.4], extra: (), dash: 40.0, wob: 0.03, step: 4.0, lift: 0.0, finish: () } + o;
	let out = new_path();
	for r in 0..rows {
		let v0 = ((r + 0.5) / rows * PI() - PI() / 2.0).sin();
		let s = o.from + random() * o.dash * 0.5;
		while s < o.to {
			let end = min(o.to, s + o.dash * random_range(0.5, 1.5));
			let th = o.levels[r % o.levels.len()] + jit(0.08);
			let pts = [];
			let v = v0 + jit(o.wob);
			let drift = jit(o.wob) / 10.0;
			let q = s;
			while q < end {
				let a = at(b, q);
				let d = dark_at(a, clamp(v, -1.0, 1.0)) + o.lift;
				if o.extra != () { d += o.extra.call(q, v, a.p); }
				if d > th { pts.push(a.p + a.n * (clamp(v, -0.98, 0.98) * a.w)); } else if pts.len() > 1 { break; } else { pts = []; }
				v += drift;
				q += o.step;
			}
			if pts.len() > 1 && (o.finish == () || random() < o.finish.call(pts[0])) { out.append(new_polyline(pts)); }
			s = end + random_range(2.0, 9.0);
		}
	}
	out
}

// Fur, as a path of single hairs drawn tip to root (so the root is heavy):
// `count` tries. o: length (12), lay (1, how far it lies along the body
// rather than standing off it), thin (0.25, the chance of a hair in full
// light), extra, from, to, curl (0.35), edge (0.35, the share kept to the
// edges), back (false: lying toward the start).
fn fur(b, count, o) {
	let o = #{ length: 12.0, lay: 1.0, thin: 0.22, extra: (), from: 0.0, to: b.len, curl: 0.35, edge: 0.3, back: false, vary: 0.45, finish: () } + o;
	let out = new_path();
	for i in 0..count {
		let s = random_range(o.from, o.to);
		let v = if random() < o.edge { random_range(0.9, 1.0) * (if random() < 0.5 { 1.0 } else { -1.0 }) } else { (random_range(-1.0, 1.0) * PI() / 2.0).sin() };
		let a = at(b, s);
		let p = a.p + a.n * (v * a.w);
		if o.finish != () && random() > o.finish.call(p) { continue; }
		let d = dark_at(a, v);
		if o.extra != () { d += o.extra.call(s, v, p); }
		if v.abs() < 0.9 && random() > o.thin + d * 0.95 { continue; }
		let way = a.t * (if o.back { -o.lay } else { o.lay }) + a.n * (v * 1.1) + vec2(jit(0.3), jit(0.3));
		way = way.normalized();
		let l = o.length * (1.0 + jit(o.vary));
		let bend = vec2(way.y, -way.x) * (jit(o.curl) * l);
		let tip = p + way * l;
		out.append(new_path().move_to(tip).quad_to(p + way * (l * 0.5) + bend, p));
	}
	out
}

// How a thing's roughed out before it's drawn: its axis run past both ends,
// a few rings round it to find its roundness, its edges felt for. In
// pencil, onto c. o: w (1.3), rings (one every so far: 34), over (12, how
// far the axis runs on), edges (true).
fn gesture(c, b, o) {
	let o = #{ w: 1.3, rings: 34.0, over: 12.0, edges: true } + o;
	let sp = b.all.call();
	let axis = [sp[0].p - sp[0].t * o.over];
	let k = 0;
	for a in sp { if k % 4 == 0 { axis.push(a.p); } k += 1; }
	let z = sp[b.n];
	axis.push(z.p + z.t * o.over);
	c.add(new_curve(axis), lead_once(o.w * 0.8));
	let s = o.rings * random_range(0.3, 0.8);
	while s < b.len {
		let a = at(b, s);
		if a.w > 3.0 { c.add(new_ellipse(a.p, a.w * random_range(0.20, 0.34), a.w * random_range(0.98, 1.08), #{ angle: a.t.angle() + jit(0.08) }), lead_once(o.w * 0.7)); }
		s += o.rings * random_range(0.7, 1.4);
	}
	if o.edges { for v in [1.0, -1.0] { let e = edge(b, v * random_range(1.0, 1.05), 0.0, 1.0); if !e.is_empty { c.add(e, lead(o.w)); } } }
}

// A body drawn onto `c`, over what's there: its washes, its hatching and its
// outline, gone over. o: gap (3), pen (0.5), rim (0.9), ink, tint (none, or
// a colour, or a list of them), cross (0.66: how dark it's crossed from; 2
// for never), as engrave's besides; covers (true); finish (|p| how finished
// it is there, 1 worked up and 0 left in pencil); clean (false: a single
// firm outline, for small things).
fn lay(c, b, o) {
	let o = #{ gap: 3.0, pen: 0.5, rim: 0.9, ink: ink(), tint: (), cross: 0.66, bulge: 0.35, extra: (), covers: true, gain: 1.0, lift: 0.0, finish: (), clean: false } + o;
	let shape = outline(b);
	let part = new_canvas();
	let done = if o.finish == () { 1.0 } else { o.finish.call(at(b, b.len * 0.5).p) };
	if done < 0.12 {
		gesture(part, b, #{ rings: max(16.0, at(b, b.len * 0.5).w * 1.6) });
		c.add(part);
		return shape;
	}
	if o.tint != () && done > 0.55 {
		let tints = if type_of(o.tint) == "array" { o.tint } else { [o.tint] };
		for t in tints { part.add(wash(shape, t, if o.clean { #{ offset: vec2(0, 0), ragged: 0.8 } } else { #{} })); }
	}
	part.add(engrave(b, #{ gap: o.gap, bulge: o.bulge, extra: o.extra, gain: o.gain, lift: o.lift, rough: 0.12, finish: o.finish }), fine(o.ink, o.pen));
	if o.cross < 1.5 {
		part.add(engrave(b, #{ gap: o.gap * 1.15, bulge: -o.bulge * 0.6, slant: 0.7, extra: o.extra, gain: o.gain, lift: o.lift, levels: [o.cross, o.cross + 0.2], rough: 0.12, finish: o.finish }), fine(o.ink, o.pen * 0.8));
	}
	if o.clean { part.add(shape, firm(o.ink, o.rim * 0.55)); } else {
		if done < 0.75 { gesture(part, b, #{ edges: false, rings: 40.0 }); }
		for v in [1.0, -1.0] { let e = edge(b, v, 0.0, 1.0); if !e.is_empty { part.add(e, sketch(o.ink, o.rim * (0.45 + 0.35 * done))); } }
		for u in [0, b.n] {
			let q = at(b, u * b.ds);
			if q.w > 1.5 { part.add(new_curve([q.p + q.n * q.w, q.p + q.t * (q.w * (if u == 0 { -0.18 } else { 0.18 })), q.p - q.n * q.w]), sketch(o.ink, o.rim * 0.5)); }
		}
	}
	if done > 0.5 { part.add(shape.facing(vec2(0.6, 0.75), #{ spread: 1.0 }), line(o.ink, o.rim * 1.1 * done)); }
	if o.covers { c.add(part, #{ covers: shape }); } else { c.add(part); }
	shape
}

// A closed shape through points, smooth.
fn blob(points) { new_curve(points, #{ closed: true }) }
// The points of [[x, y], ...] scaled by k (a number, or a vec2 to mirror),
// turned by a, moved to `o`.
fn put(list, o, k, a) {
	let out = [];
	let kx = if type_of(k) == "f64" || type_of(k) == "i64" { k } else { k.x };
	let ky = if type_of(k) == "f64" || type_of(k) == "i64" { k } else { k.y };
	for q in list { out.push(o + vec2(q[0] * kx, q[1] * ky).rotated(a * 1.0)); }
	out
}
// Solid black in a shape, a little ragged.
fn black(shape, c) { shape.flood(#{ color: c }, #{ ragged: 0.5 }) }

// ---- scratchboard: light scraped out of black ----

fn bare() { "#eadbb4" }

// Lines as slivers of bare paper, to flood: each `w` wide at its end,
// drawn out from nothing.
fn scrape(lines, w) {
	let out = new_path();
	for l in lines.subpaths() {
		if l.length() < 1.2 { continue; }
		out.append(new_tube(l, |t| 0.10 + w * t * (1.25 - t) * 1.6));
	}
	out
}
// A flood of bare paper; c its colour.
fn lit(path, c) { path.flood(#{ color: c }, #{ fill_rule: "nonzero" }) }

// Fur catching the light, as slivers: as fur, but where it's lit.
fn glow_fur(b, count, o) {
	let o = #{ length: 14.0, lay: 1.0, extra: (), from: 0.0, to: b.len, curl: 0.35, edge: 0.15, w: 1.3, thin: 0.02, down: vec2(0, 0), power: 1.6 } + o;
	let out = new_path();
	for i in 0..count {
		let s = random_range(o.from, o.to);
		let v = if random() < o.edge { random_range(0.92, 1.0) * (if random() < 0.5 { 1.0 } else { -1.0 }) } else { (random_range(-1.0, 1.0) * PI() / 2.0).sin() };
		let a = at(b, s);
		let p = a.p + a.n * (v * a.w);
		let d = dark_at(a, v);
		if o.extra != () { d += o.extra.call(s, v, p); }
		let l = clamp(1.0 - d, 0.0, 1.0) ** o.power;
		if random() > o.thin + l { continue; }
		let way = (a.t * o.lay + a.n * (v * 1.1) + o.down + vec2(jit(0.3), jit(0.3))).normalized();
		let long = o.length * (1.0 + jit(0.45));
		let side = vec2(way.y, -way.x);
		let mid = p + way * (long * 0.5) + side * (jit(o.curl) * long);
		let w = o.w * (0.35 + 0.65 * l) * 0.5;
		let h = new_path();
		h.move_to(p + side * w);
		h.quad_to(mid + side * (w * 0.8), p + way * long);
		h.quad_to(mid - side * (w * 0.8), p - side * w);
		h.close();
		out.append(h);
	}
	out
}

// A body on black: its own black first, over what's behind it, then the
// light on it. o: gap (3), w (1.1), extra, fur (0: hairs), length (14),
// color, rim (1.2), lines (true).
fn lay_lit(c, b, o) {
	let o = #{ gap: 3.0, w: 1.1, extra: (), fur: 0, length: 14.0, color: bare(), rim: 1.2, lines: true, bulge: 0.35, lay: 1.0, down: vec2(0, 0), edge: 0.15, power: 1.6, ground: ink(), curl: 0.35 } + o;
	let shape = outline(b);
	c.add(shape.flood(#{ color: o.ground }));
	if o.lines { c.add(lit(scrape(engrave(b, #{ gap: o.gap, bulge: o.bulge, extra: o.extra, light: true, levels: [0.42, 0.78, 0.60, 0.90] }), o.w), o.color)); }
	if o.fur > 0 { c.add(lit(glow_fur(b, o.fur, #{ length: o.length, extra: o.extra, w: o.w * 1.25, lay: o.lay, down: o.down, edge: o.edge, power: o.power, curl: o.curl }), o.color)); }
	if o.rim > 0.0 { c.add(lit(scrape(shape.facing(vec2(-0.6, -0.75), #{ spread: 1.0 }), o.rim), o.color)); }
	shape
}
