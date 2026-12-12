// The Black Halls: the inks a traveller's notebook of the halls is drawn
// in, and the drawing tools its plates share. Blocks of stone in an
// isometric view, where a step up and a step away can look the same, so
// stairs close on themselves and a beam meets itself; faces engraved by
// how they take the light, coursed in ashlar, opened by arches; and the
// sand that pours into the halls through holes in the vaults, in streams,
// cones, drifts and ripples, that keeps whatever way down the floor under
// it has.
// import "lib/black_halls_first_draft" as halls;
//
//   let v = halls::view(vec2(600, 500), 40.0);
//   let blocks = [halls::block(vec3(0, 0, 0), vec3(2, 1, 3))];
//   page.add(halls::draw_blocks(v, blocks, #{}));

import "lib/inks" as inks;
import "lib/chance" as chance;
import "lib/shapes" as shapes;
import "lib/engraving" as engraving;
import "lib/leaves" as leaves;

// ---- inks ----

// Lamp-black: the stone, the dark.
fn ink() { "#17120d" }
// The sand: ochre, a little dull.
fn sand() { "#8c6531" }
// Ink gone brown-grey: pencil, the paler lines.
fn dust() { "#5a4a3a" }

// ---- the notebook ----

// A leaf of the notebook (leaves::leaf): tea-stained and foxed, never
// burnt, the grit of the halls in its gutter. o as leaves::leaf takes it.
fn leaf(name, seed, o) {
	let l = leaves::leaf(name, seed, #{
		ink: ink(), tea: [112, 84, 46], stain_size: [130, 90], stain_strength: [0.1, 0.07],
		fox: [122, 90, 46], foxing: 130, foxing_margin: 40, burn: 0.0,
	} + o);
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

// Rust: the ink of the one note a page that matters.
fn rust() { "#7c2c17" }

// The notes' cursive (leaves::note_hand) as it's written at the end, by a
// hand that's failing: bigger, shaking, the lines running off level.
fn failing_hand(size, ink) {
	#{
		style: new_style(new_brush_style(ink, "Rough Ink", size * 0.036, #{
			min_pressure: 0.25, max_pressure: 0.7, pressure_profile: "taper", pressure_wander: 0.3, color_jitter: 0.06,
			ink_load: 0.5, redip_every: 90,
		}), new_handwriting_style(#{ glyph_rotation_jitter: 0.09, glyph_position_jitter: [size * 0.05, size * 0.07], glyph_scale_jitter: 0.1, baseline_wander: size * 0.3, stroke_warp: size * 0.04, stroke_warp_length: 30.0 })),
		type: new_type_style(glyphset("ayan"), size, #{ glyph_tracking: 0.04 }),
		paragraph: new_paragraph_style(#{ line_height: 1.4, line_start_jitter: size * 0.5, line_gap_jitter: size * 0.15 }),
	}
}

// ---- the isometric view ----

// A view: where the origin is drawn and how long a unit is. The x axis
// runs down to the right, y down to the left, z straight up; a step of
// (1, 1, 1) draws as nothing at all, which is what the halls are built on.
fn view(at, s) { #{ at: at, s: s } }

// Where the point p (a vec3) is drawn.
fn iso(v, p) { v.at + vec2((p.x - p.y) * 0.8660254, (p.x + p.y) * 0.5 - p.z) * v.s }

// How near p is to whoever looks: what's nearer is drawn over.
fn depth(p) { p.x + p.y + p.z }

// A closed shape through the vec3s `pts`, drawn.
fn poly(v, pts) {
	let out = [];
	for p in pts { out.push(iso(v, p)); }
	new_polyline(out, #{ closed: true })
}

// The parallelogram from corner a along u and w (vec3s), drawn.
fn quad(v, a, u, w) { poly(v, [a, a + u, a + u + w, a + w]) }

// ---- blocks ----

// A block of stone from its least corner `m` (vec3), `d` (vec3) across,
// along and up: a map the drawing calls take. o: tone (1, how dark its
// faces are hatched), courses (0, how high its courses of stone are, 0
// for none), top (true, whether its top is drawn), sand (0, how much sand
// lies on its top, 0 to 1).
fn block(m, d) { #{ m: m, d: d } }
fn block(m, d, o) { #{ m: m, d: d } + o }

// The three faces of a block that show: top (+z), right (+x) and left
// (+y), drawn, each with what spans it, #{ shape, a, u, w }.
fn faces(v, b) {
	let m = b.m;
	let d = b.d;
	#{
		top: #{ a: m + vec3(0, 0, d.z), u: vec3(d.x, 0, 0), w: vec3(0, d.y, 0) },
		right: #{ a: m + vec3(d.x, 0, 0), u: vec3(0, d.y, 0), w: vec3(0, 0, d.z) },
		left: #{ a: m + vec3(0, d.y, 0), u: vec3(d.x, 0, 0), w: vec3(0, 0, d.z) },
	}
}

// The block's outline, drawn: the six corners that show.
fn silhouette(v, b) {
	let m = b.m;
	let d = b.d;
	poly(v, [m + vec3(0, 0, d.z), m + vec3(d.x, 0, d.z), m + vec3(d.x, 0, 0), m + vec3(d.x, d.y, 0), m + vec3(0, d.y, 0), m + vec3(0, d.y, d.z)])
}

// A face's shape, drawn.
fn face_shape(v, f) { quad(v, f.a, f.u, f.w) }

// The point (s, t) of the way across a face, drawn.
fn on_face(v, f, s, t) { iso(v, f.a + f.u * s + f.w * t) }

// Lines across a face, `n` of them, evenly, each along u (or w, with
// along_w), as a path.
fn face_lines(v, f, n, along_w) {
	let p = new_path();
	for k in 1..n {
		let t = k * 1.0 / n;
		if along_w {
			p.append(new_line(on_face(v, f, t, 0.0), on_face(v, f, t, 1.0)));
		} else {
			p.append(new_line(on_face(v, f, 0.0, t), on_face(v, f, 1.0, t)));
		}
	}
	p
}

// The pens a block is drawn in, by how heavy: its edges, its joints, its
// hatching.
fn edge_pen(ink, w) { inks::contour(ink, w) }
fn joint_pen(ink, w) { inks::detail(ink, w) }
fn hatch_pen(ink, w) {
	new_style(new_brush_style(ink, "Ink Pen", w, #{ min_pressure: 0.55, max_pressure: 0.75, pressure_profile: "constant", pressure_wander: 0.15, color_jitter: 0.03 }),
		new_handwriting_style(#{ stroke_warp: w * 0.25, stroke_warp_length: 60.0 }))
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

// The closed `shape` (holes wound the other way) laid in a tone `t`, 0
// bare to 1 black: hatched at `angle`, crossed from 0.6, velvet from 0.92.
// As a canvas. o: ink (ink()), weight (1), gap (2.1, how far apart the
// lines are at a tone of 1).
fn tone(shape, t, angle, o) {
	let c = new_canvas();
	let ink = o.ink ?? ink();
	let wt = o.weight ?? 1.0;
	if t >= 0.92 { c.add(engraving::velvet(shape, ink, 2.6)); return c; }
	if t > 0.04 {
		let g = o.gap ?? 2.1;
		c.add(ruled(shape, g / t, angle), hatch_pen(ink, 0.75 * wt));
		if t > 0.6 { c.add(ruled(shape, g * 1.6 / t, angle + 1.05), hatch_pen(ink, 0.7 * wt)); }
	}
	c
}

// The blocks drawn, nearest last, each lying over what's behind it, as a
// canvas. o: ink (ink()), weight (1, how heavy the lines are), light
// ([0, 0.22, 0.48]: how dark the top, left and right faces are, 0 bare to 1
// black), gap (4.2, the hatching's gap at a tone of 0.5), course (1, how
// high a course of stone is, 0 for none), stone (1.5, how long a stone),
// order (by depth; or "given", as the array has them).
fn draw_blocks(v, blocks, o) {
	let c = new_canvas();
	let order = blocks;
	if (o.order ?? "depth") == "depth" {
		order.sort(|a, b| {
			let da = depth(a.m + a.d * 0.5);
			let db = depth(b.m + b.d * 0.5);
			if da < db { -1 } else if da > db { 1 } else { 0 }
		});
	}
	for b in order {
		draw_block(c, v, b, o);
	}
	c
}

// One block onto canvas c, over what's there. A block's own keys stand in
// for o's: tone (1, a factor on how dark its faces are), light, ink;
// joints, #{ e5, e6, e7 }: how high (z) its right, left and front upright
// edges run on into a neighbour's face, so are drawn as joints, not edges;
// after, a canvas drawn over it as part of it (what lies on its top);
// gloom, #{ face, from, fade }: its "left" or "right" face black below
// the height from, darkening over fade (0.5) above it.
fn draw_block(under, v, b, o) {
	let c = new_canvas();
	let ink = b.ink ?? (o.ink ?? ink());
	let wt = o.weight ?? 1.0;
	let light = b.light ?? (o.light ?? [0.0, 0.22, 0.48]);
	let gap = o.gap ?? 4.2;
	let tone = b.tone ?? 1.0;
	let f = faces(v, b);
	let m = b.m;
	let d = b.d;
	for (name, k) in ["top", "left", "right"] {
		let shade = min(light[k] * tone, 1.0);
		let face = f[name];
		let shape = face_shape(v, face);
		if shade > 0.04 {
			let spacing = gap * 0.5 / shade;
			let angle = if name == "top" { 0.5236 } else { PI() / 2.0 };
			c.add(ruled(shape, spacing, angle), hatch_pen(ink, 0.75 * wt));
			if shade > 0.75 {
				let across = if name == "right" { 2.618 } else { 0.5236 };
				c.add(ruled(shape, spacing * 1.5, across), hatch_pen(ink, 0.7 * wt));
			}
		}
		if name != "top" { c.add(masonry(v, face, o), joint_pen(ink, 0.75 * wt)); }
	}
	// A face going down into the dark: black below gloom.from (a z), the
	// dark gathering over gloom.fade above it.
	if b.gloom != () {
		let face = f[b.gloom.face];
		let z0 = face.a.z;
		let from = b.gloom.from;
		let fade = b.gloom.fade ?? 0.5;
		if from > z0 {
			let t = (from - z0) / face.w.z;
			let black = poly(v, [face.a, face.a + face.u, face.a + face.u + face.w * t, face.a + face.w * t]);
			c.add(engraving::velvet(black, ink, 2.6));
			let t1 = min((from + fade - z0) / face.w.z, 1.0);
			let band = poly(v, [face.a + face.w * t, face.a + face.u + face.w * t, face.a + face.u + face.w * t1, face.a + face.w * t1]);
			c.add(ruled(band, 2.2, PI() / 2.0 + 0.04), hatch_pen(ink, 0.9 * wt));
		}
	}
	// Edges: the tread all round, and the uprights, but where an upright
	// runs on into a neighbour's face, only above where the neighbour stops.
	let top = m.z + d.z;
	c.add(quad(v, f.top.a, f.top.u, f.top.w), edge_pen(ink, 1.4 * wt));
	let j = b.joints ?? #{};
	upright(c, v, vec3(m.x + d.x, m.y, m.z), j.e5 ?? m.z, top, edge_pen(ink, 1.3 * wt));
	upright(c, v, vec3(m.x, m.y + d.y, m.z), j.e6 ?? m.z, top, edge_pen(ink, 1.3 * wt));
	upright(c, v, vec3(m.x + d.x, m.y + d.y, m.z), j.e7 ?? m.z, top, edge_pen(ink, 1.3 * wt));
	if b.foot ?? true {
		c.add(new_polyline([iso(v, m + vec3(d.x, 0, 0)), iso(v, m + vec3(d.x, d.y, 0)), iso(v, m + vec3(0, d.y, 0))]), edge_pen(ink, 1.3 * wt));
	}
	if b.after != () { c.add(b.after); }
	under.add(c, #{ covers: silhouette(v, b), reach: o.reach ?? 0.0 });
}

// One block onto canvas `under` with only the faces named in `names`
// ("top", "left", "right") drawn, each outlined, and only they lying over
// what's there: where the bars of a figure that can't be built meet, each
// lying on the next. A block's keys as draw_block takes them (but joints
// and foot), o as draw_blocks takes it.
fn draw_faces(under, v, b, names, o) {
	let c = new_canvas();
	let ink = b.ink ?? (o.ink ?? ink());
	let light = b.light ?? (o.light ?? [0.0, 0.22, 0.48]);
	let f = faces(v, b);
	let cover = new_path();
	for name in names {
		let k = if name == "top" { 0 } else if name == "left" { 1 } else { 2 };
		let shape = face_shape(v, f[name]);
		c.add(tone(shape, light[k] * (b.tone ?? 1.0), if name == "top" { 0.5236 } else { PI() / 2.0 }, o));
		if name != "top" { c.add(masonry(v, f[name], o), joint_pen(ink, 0.75 * (o.weight ?? 1.0))); }
		cover.append(shape);
	}
	for name in names { c.add(face_shape(v, f[name]), edge_pen(ink, 1.4 * (o.weight ?? 1.0))); }
	if b.after != () { c.add(b.after); }
	under.add(c, #{ covers: cover });
}

// An upright edge at `foot` (a vec3) up to `top`, drawn from `from` up.
fn upright(c, v, foot, from, top, pen) {
	if from < top - 0.01 { c.add(new_line(iso(v, vec3(foot.x, foot.y, max(from, foot.z))), iso(v, vec3(foot.x, foot.y, top))), pen); }
}

// The joints of coursed stone across an upright face, as a path: a bed
// joint every course (o.course, 1) up, at heights the same on every face,
// so courses run on from block to block, and a joint up between stones
// every o.stone (1.5) along, each course's halfway along from the last's.
fn masonry(v, f, o) {
	let ch = o.course ?? 1.0;
	let sl = o.stone ?? 1.5;
	let p = new_path();
	if ch <= 0.0 { return p; }
	let z0 = f.a.z;
	let z1 = f.a.z + f.w.z;
	// Along: the face's u runs along x or along y.
	let ax = if f.u.x.abs() > 0.0 { "x" } else { "y" };
	let s0 = if ax == "x" { f.a.x } else { f.a.y };
	let len = if ax == "x" { f.u.x } else { f.u.y };
	let s1 = s0 + len;
	let lo = min(s0, s1);
	let hi = max(s0, s1);
	let _f = f;
	let _v = v;
	let _z0 = z0;
	let _ax = ax;
	let at = |s, z| {
		let q = _f.a + vec3(0, 0, z - _z0);
		if _ax == "x" { q.x = s; } else { q.y = s; }
		iso(_v, q)
	};
	let k = (z0 / ch).floor().to_int();
	while k * ch < z1 {
		let za = max(k * ch, z0);
		let zb = min((k + 1) * ch, z1);
		if k * ch > z0 + 0.02 { p.append(new_line(at.call(lo, k * ch), at.call(hi, k * ch))); }
		let off = if k % 2 == 0 { 0.0 } else { sl / 2.0 };
		let j = ((lo - off) / sl).ceiling().to_int();
		while j * sl + off < hi - 0.02 {
			let s = j * sl + off;
			if s > lo + 0.02 && zb - za > 0.05 { p.append(new_line(at.call(s, za), at.call(s, zb))); }
			j += 1;
		}
		k += 1;
	}
	p
}

// ---- stairs that close on themselves ----

// A ring of steps round a well, each a block `h` higher than the last, the
// way round set by `flights`, [[dx, dy, n], ...] (n steps each way): to
// close, the steps out (+x, +y) must outnumber the steps back by the rise
// all round, n * h, each way. Each step is a block `deep` tall from its
// tread down, from `start` (a vec3, the first step's least corner at its
// tread). Gives the blocks, with their joints set, each with step (its
// place round) and way (the flight's [dx, dy]).
fn stair_ring(start, flights, h, deep) {
	let cells = [];
	let at = start;
	let k = 0;
	for fl in flights {
		for i in 0..fl[2] {
			cells.push(#{ x: at.x, y: at.y, top: start.z + k * h, k: k, way: [fl[0], fl[1]] });
			at = at + vec3(fl[0], fl[1], 0);
			k += 1;
		}
	}
	let n = cells.len();
	let out = [];
	for (cell, i) in cells {
		let b = block(vec3(cell.x, cell.y, cell.top - deep), vec3(1, 1, deep), #{ step: cell.k, way: cell.way });
		let j = #{};
		// A neighbour in the ring: the one before and after, and the
		// first and last, which meet where the ring closes.
		for nb in [cells[(i + n - 1) % n], cells[(i + 1) % n]] {
			let dx = nb.x - cell.x;
			let dy = nb.y - cell.y;
			let ntop = nb.top;
			// Where the ring closes the neighbour is a whole rise away,
			// out of sight along (1, 1, 1): bring it back.
			if (dx.abs() + dy.abs()) > 1.5 {
				let r = n * h * (if i == 0 { 1.0 } else { -1.0 });
				dx = nb.x - r - cell.x;
				dy = nb.y - r - cell.y;
				ntop = nb.top - r;
			}
			let up = min(ntop, cell.top);
			if dx > 0.5 { j.e7 = up; }
			if dx < -0.5 { j.e6 = up; }
			if dy > 0.5 { j.e7 = up; }
			if dy < -0.5 { j.e5 = up; }
		}
		b.joints = j;
		out.push(b);
	}
	out
}

// The shape of everything the blocks cover, drawn: their outlines merged.
fn blocks_outline(v, blocks) {
	let out = new_path();
	for b in blocks { out.union(silhouette(v, b), #{ fill_rule: "nonzero" }); }
	out
}

// ---- sand ----

// A pen for sand: `brush` in the sand's ink (or o.ink), `w` wide, pressed
// from lo to hi as `profile` says.
fn sand_pen(brush, w, lo, hi, profile, o) {
	new_style(new_brush_style(o.ink ?? sand(), brush, w, #{ min_pressure: lo, max_pressure: hi, pressure_profile: profile, color_jitter: 0.05 }),
		new_handwriting_style(#{ stroke_warp: o.warp ?? 1.2, stroke_warp_length: 50.0 }))
}

// A stream of sand falling from `from` to `to` (points on the page), `w`
// across where it leaves the hole and spreading as it falls, the loose
// grains about it, and a splash where it lands: as a canvas. o: ink
// (sand()), spread (1.5), grains (1, how many loose grains), splash (true),
// seed (0).
fn stream(from, to, w, o) {
	let c = new_canvas();
	let seed = o.seed ?? 0;
	let spread = o.spread ?? 1.5;
	let len = (to - from).length();
	let dir = (to - from) / len;
	let across = vec2(-dir.y, dir.x);
	// The stream itself: locks of strands, the middle one longest and
	// heaviest, the outer ones breaking off and drifting a little wide.
	for (f, k) in [0.0, -0.28, 0.3, -0.12, 0.14] {
		let end = to - dir * (if k == 0 { 0.0 } else { len * 0.08 * chance::of(seed, k, 1) });
		let a = from + across * (f * w * 0.6);
		let b = end + across * (f * w * spread * 0.9);
		let width = if k == 0 { w * 0.8 } else { w * 0.45 };
		c.add(new_curve([a, (a + b) / 2.0 + across * (w * 0.06 * chance::either_way(seed, k, 2)), b]), sand_pen("Strands", width, 0.35, 0.95, "ramp", o));
	}
	// Loose grains falling with it, more toward its foot.
	let n = ((len / 9.0) * (o.grains ?? 1.0)).to_int();
	let dots = new_path();
	for k in 0..n {
		let t = chance::of(seed, k, 3) ** 0.7;
		let off = chance::either_way(seed, k, 4) * w * (0.6 + spread * 0.9 * t);
		let at = from + dir * (len * t) + across * off;
		dots.append(new_circle(at, 0.5 + 0.9 * chance::of(seed, k, 5)));
	}
	c.add(dots, sand_pen("Ink Pen", 1.0, 0.6, 0.9, "constant", o));
	if o.splash ?? true { c.add(splash(to, w * 1.6, seed, o)); }
	c
}

// Where a stream lands: grains thrown up and out from `at`, flattened, in
// a spread `r` across: as a canvas.
fn splash(at, r, seed, o) {
	let c = new_canvas();
	let dots = new_path();
	for k in 0..40 {
		let a = PI() + PI() * chance::of(seed, k, 11);
		let d = r * (0.2 + 0.8 * (chance::of(seed, k, 12) ** 0.6));
		let p = at + vec2(a.cos() * d, a.sin() * d * 0.45);
		dots.append(new_circle(p, 0.5 + 1.0 * chance::of(seed, k, 13)));
	}
	c.add(dots, sand_pen("Ink Pen", 1.0, 0.6, 0.9, "constant", o));
	c
}

// A heap of sand over the closed shape `region`: grains laid thick, thicker
// away from the light (o.light, a vec toward it, vec2(-1, -1)), and its
// shaded edge drawn finely. As a canvas. o: ink, gap (4.5, how far apart
// the rows of grains are where it's lit), grain (4.5, how big), edge (true).
fn heap(region, o) {
	let c = new_canvas();
	let gap = o.gap ?? 4.5;
	let b = region.bounds();
	let _l = (o.light ?? vec2(-1, -1)).normalized();
	let _mid = b.center;
	let _r = max(b.width, b.height) * 0.5 + 1.0;
	let _g = gap;
	let spacing = |p| {
		let f = ((p - _mid).dot(_l) / _r) * 0.5 + 0.5;
		_g * (0.55 + 0.9 * f)
	};
	c.add(region.hatch(spacing, #{ angle: 0.15, roughness: gap * 0.5 }), sand_pen("Scatter", o.grain ?? 4.5, 0.3, 0.6, "constant", o));
	if o.edge ?? true {
		c.add(region.facing(vec2(0, 0) - _l, #{ spread: 1.3 }), sand_pen("Ink Pen", 0.9, 0.2, 0.6, "taper", o));
	}
	c
}

// Ripples blown across the closed shape `region`: wavering lines `gap`
// apart (o.gap, 14), each a run of crests, as a path to draw in the sand's
// ink. o: angle (0, which way they run), wave (3, how far they waver), seed.
fn ripples(region, o) {
	let gap = o.gap ?? 14.0;
	let _wave = o.wave ?? 3.0;
	let _s = (o.seed ?? 0) * 1.0;
	let _a = o.angle ?? 0.0;
	let b = region.bounds();
	let _r = (b.width + b.height) * 0.75;
	let _c = b.center;
	let _along = vec2(_a.cos(), _a.sin());
	let _up = vec2(-_along.y, _along.x);
	let lines = new_path();
	let off = -_r;
	let k = 0;
	while off < _r {
		let _o = off;
		let pts = (0..=60).map(|j| {
			let t = -_r + 2.0 * _r * j / 60.0;
			_c + _along * t + _up * (_o + _wave * (t * 0.045 + _o * 0.11 + _s).sin() + _wave * 0.4 * (t * 0.13 - _o * 0.07).sin())
		});
		lines.append(new_polyline(pts));
		off += gap * (0.8 + 0.4 * chance::of(o.seed ?? 0, k, 21));
		k += 1;
	}
	lines.erase_outside(region, #{ fill_rule: "nonzero" })
}

// A cone of sand on a face of stone, as it heaps under a stream: its foot
// a ring `r` round `base` (a vec3) across the plane square to `axis` (a
// unit vec3 along x, y or z: which way is up for it), its top `h` up that
// way. Gives its outline drawn, as a closed path: the hull of the ring and
// the top.
fn cone(v, base, r, h, axis) {
	let u = if axis.z.abs() > 0.5 { vec3(1, 0, 0) } else { vec3(0, 0, 1) };
	let w = if axis.y.abs() > 0.5 { vec3(1, 0, 0) } else if axis.x.abs() > 0.5 { vec3(0, 1, 0) } else { vec3(0, 1, 0) };
	let pts = [iso(v, base + axis * h)];
	for k in 0..48 {
		let a = 2.0 * PI() * k / 48.0;
		pts.push(iso(v, base + u * (a.cos() * r) + w * (a.sin() * r)));
	}
	shapes::shape(hull(pts))
}

// The convex hull of the points, clockwise on the page.
fn hull(points) {
	let pts = points;
	pts.sort(|a, b| if a.x < b.x { -1 } else if a.x > b.x { 1 } else if a.y < b.y { -1 } else if a.y > b.y { 1 } else { 0 });
	let lower = [];
	for p in pts {
		while lower.len() >= 2 && turn(lower[lower.len() - 2], lower[lower.len() - 1], p) <= 0.0 { lower.pop(); }
		lower.push(p);
	}
	let upper = [];
	let n = pts.len();
	for i in 0..n {
		let p = pts[n - 1 - i];
		while upper.len() >= 2 && turn(upper[upper.len() - 2], upper[upper.len() - 1], p) <= 0.0 { upper.pop(); }
		upper.push(p);
	}
	lower.pop();
	upper.pop();
	lower + upper
}

// Which way a, b, c turn: positive one way, negative the other.
fn turn(a, b, c) { (b.x - a.x) * (c.y - a.y) - (b.y - a.y) * (c.x - a.x) }

// ---- tracks ----

// A shoe's print on level ground at `at` (a vec3), heading `way` (a unit
// vec3), `size` long, drawn: a sole and a heel. `up` (vec3(0, 0, 1)): the
// way up from the ground it's pressed in, for ground that's a wall.
fn shoe(v, at, way, size) { shoe(v, at, way, size, vec3(0, 0, 1)) }
fn shoe(v, at, way, size, up) {
	let side = across(up, way);
	let sole = [];
	for k in 0..14 {
		let a = 2.0 * PI() * k / 14.0;
		sole.push(at + way * (size * 0.18 + a.cos() * size * 0.3) + side * (a.sin() * size * 0.17));
	}
	let heel = [];
	for k in 0..10 {
		let a = 2.0 * PI() * k / 10.0;
		heel.push(at - way * (size * 0.3) + way * (a.cos() * size * 0.14) + side * (a.sin() * size * 0.13));
	}
	poly(v, sole).append(poly(v, heel))
}

// The way to the left of `way`, on ground whose way up is `up`.
fn across(up, way) { vec3(up.y * way.z - up.z * way.y, up.z * way.x - up.x * way.z, up.x * way.y - up.y * way.x) }

// Footprints along the level run through `points` (vec3s), left and right
// `stride` apart, each `size` long: a path, to draw in the ink, and to
// hatch for the shadow in each. `up` as shoe takes it.
fn footsteps(v, points, stride, size) { footsteps(v, points, stride, size, vec3(0, 0, 1)) }
fn footsteps(v, points, stride, size, up) {
	let out = new_path();
	let k = 0;
	for i in 0..points.len() - 1 {
		let a = points[i];
		let b = points[i + 1];
		let len = (b - a).length();
		let way = (b - a) / len;
		let side = across(up, way);
		let t = stride * 0.5;
		while t < len {
			let flip = if k % 2 == 0 { 1.0 } else { -1.0 };
			out.append(shoe(v, a + way * t + side * (size * 0.22 * flip), way, size, up));
			t += stride;
			k += 1;
		}
	}
	out
}

// What it leaves: a furrow dragged through the sand along the level run
// through `points` (vec3s), `w` wide, its edges heaped, and now and then
// beside it a rake of claws, three long gouges. Gives #{ furrow, claws },
// paths to draw: the furrow's edges in the sand's ink, the claws in ink.
// o: seed, reach (1.4, how far apart the rakes), start (0.6, the first's
// way along, in reaches), parity (which side it starts), up (vec3(0, 0,
// 1), the ground's up, for a wall).
fn drag(v, points, w, o) {
	let seed = o.seed ?? 0;
	let furrow = new_path();
	let claws = new_path();
	for flip in [-1.0, 1.0] {
		let edge = [];
		for i in 0..points.len() {
			let j = min(i + 1, points.len() - 1);
			let h = max(i - 1, 0);
			let way = (points[j] - points[h]).normalized();
			let side = across(o.up ?? vec3(0, 0, 1), way);
			edge.push(iso(v, points[i] + side * (flip * w * (0.5 + 0.1 * chance::either_way(seed, i, if flip > 0.0 { 31 } else { 32 })))));
		}
		furrow.append(new_curve(edge));
	}
	let k = o.parity ?? 0;
	for i in 0..points.len() - 1 {
		let a = points[i];
		let b = points[i + 1];
		let len = (b - a).length();
		let way = (b - a) / len;
		let side = across(o.up ?? vec3(0, 0, 1), way);
		let t = (o.reach ?? 1.4) * (o.start ?? 0.6);
		while t < len {
			let flip = if k % 2 == 0 { 1.0 } else { -1.0 };
			let at = a + way * t + side * (flip * w * 0.95);
			for c in [-1.0, 0.0, 1.0] {
				let foot = at + side * (c * w * 0.16) + way * (c * c * w * -0.12);
				let tip = foot - way * (w * (0.9 + 0.25 * chance::of(seed, k * 3 + c.to_int() + 1, 33))) + side * (flip * c * w * 0.08);
				claws.append(new_line(iso(v, foot), iso(v, tip)));
			}
			t += o.reach ?? 1.4;
			k += 1;
		}
	}
	#{ furrow: furrow, claws: claws }
}

// ---- dark ----

// The dark of the halls: velvet laid over the closed shape `region` (a
// mezzotint's black, in `ink`), thinning toward `lit` (a point) to bare
// paper within o.clear (0) of it, black from o.black (a distance) out:
// as a canvas. o: gap (3, at its blackest), clear, black, angle (1.15).
fn dark(region, lit, o) {
	let c = new_canvas();
	let g = o.gap ?? 3.0;
	let _clear = o.clear ?? 0.0;
	let _black = o.black ?? 600.0;
	let _lit = lit;
	let _g = g;
	let spacing = |p| {
		let d = (p - _lit).length();
		let f = if d >= _black { 0.0 } else if d <= _clear { 1.0 } else { 1.0 - (d - _clear) / (_black - _clear) };
		_g * (1.0 + 5.0 * f * f)
	};
	c.add(region.hatch(spacing, #{ angle: o.angle ?? 1.15, roughness: g * 0.6 }), new_style(new_brush_style(o.ink ?? ink(), "Mezzotint", g * 0.95, #{
		min_pressure: 0.7, max_pressure: 0.95, pressure_profile: "constant",
	}), new_handwriting_style()));
	c
}

// A rounded, uneven shape about `centre`, `rx` by `ry`, its edge wandering
// in and out by `wobble` of its size: the reach of a lamp, a vignette.
fn blob(centre, rx, ry, seed, wobble) {
	let pts = [];
	for k in 0..24 {
		let a = 2.0 * PI() * k / 24.0;
		let f = 1.0 + wobble * chance::either_way(seed, k, 51);
		pts.push(centre + vec2(a.cos() * rx * f, a.sin() * ry * f));
	}
	shapes::closed(shapes::loop_curve(pts, 6))
}

// The mouth of the well a stair ring (stair_ring) goes round, drawn: the
// treads' inner edges in turn, each at its own height, as a closed shape.
fn stair_mouth(v, ring) {
	let n = ring.len();
	let pts = [];
	for (b, i) in ring {
		let w0 = ring[(i + n - 1) % n].way;
		let w1 = b.way;
		let top = b.m.z + b.d.z;
		let c = vec3(b.m.x + 0.5, b.m.y + 0.5, top);
		let prev = vec3(w0[0], w0[1], 0);
		let next = vec3(w1[0], w1[1], 0);
		if w0[0] == w1[0] && w0[1] == w1[1] {
			let inward = vec3(-next.y, next.x, 0);
			pts.push(iso(v, c - next * 0.5 + inward * 0.5));
			pts.push(iso(v, c + next * 0.5 + inward * 0.5));
		} else {
			pts.push(iso(v, c - prev * 0.5 + next * 0.5));
		}
	}
	new_polyline(pts, #{ closed: true })
}
