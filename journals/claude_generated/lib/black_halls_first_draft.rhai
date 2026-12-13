// The Black Halls, first draft: the drawing tools its plates share. Blocks
// of stone in an isometric view, as iso:: blocks a quarter of a unit
// across, where a step up and a step away can look the same, so stairs
// close on themselves and a beam lies on itself; and the sand that pours
// into the halls through holes in the vaults, in streams, cones, drifts
// and ripples, that keeps whatever way down the floor under it has. The
// inks and the notebook it shares with the later drafts are in
// lib/black_halls_common.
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
import "lib/halls" as build;
import "lib/black_halls_common" as common;

// ---- the notebook ----

// A leaf of the notebook (leaves::leaf): tea-stained and foxed, never
// burnt, the grit of the halls in its gutter. o as leaves::leaf takes it.
fn leaf(name, seed, o) {
	let l = leaves::leaf(name, seed, #{
		ink: common::ink(), tea: [112, 84, 46], stain_size: [130, 90], stain_strength: [0.1, 0.07],
		fox: [122, 90, 46], foxing: 130, foxing_margin: 40, burn: 0.0,
	} + o);
	l.over.add(common::grit(l.size, seed, o.grit ?? 1.0));
	l
}

// ---- the isometric view ----

// A view: where the origin is drawn and how long a unit is. The x axis
// runs down to the right, y down to the left, z straight up; a step of
// (1, 1, 1) draws as nothing at all, which is what the halls are built on.
fn view(at, s) { #{ at: at, s: s } }

// Where the point p (a vec3) is drawn.
fn iso(v, p) { v.at + vec2((p.x - p.y) * 0.8660254, (p.x + p.y) * 0.5 - p.z) * v.s }

// A closed shape through the vec3s `pts`, drawn.
fn poly(v, pts) {
	let out = [];
	for p in pts { out.push(iso(v, p)); }
	new_polyline(out, #{ closed: true })
}

// The parallelogram from corner a along u and w (vec3s), drawn.
fn quad(v, a, u, w) { poly(v, [a, a + u, a + u + w, a + w]) }

// ---- blocks ----

// The blocks are iso:: blocks, of a quarter of a unit's cells, so a step
// can rise a quarter: the world's view, and a point in its cells.
fn cells() { 4.0 }
fn world_view(v) { iso::view(v.at, v.s / cells()) }
fn in_cells(p) { p * cells() }

// A block of stone from its least corner `m` (vec3), `d` (vec3) across,
// along and up, in units: a map the drawing calls take, as many quarters
// as it rounds to. o: what lies on its top (after, a canvas, hidden where
// stone stands in front of it), its faces going black down into a well
// (gloom, #{ face: "left" or "right", from: a height, fade: 0.5 }), and
// anything else it's to carry.
fn block(m, d) { #{ m: m, d: d } }
fn block(m, d, o) { #{ m: m, d: d } + o }

// The block as an iso:: block. o: course (1, how high a course of stone
// is, 0 for none), stone (1.5, how long a stone), and its faces shown
// (names: "top", "left", "right").
fn stone(b, o) {
	let k = cells();
	let r = |x| (x * k).round().to_int();
	let names = o.names ?? ["top", "left", "right"];
	let course = o.course ?? 1.0;
	iso::block(r.call(b.m.x), r.call(b.m.y), r.call(b.m.z), r.call(b.d.x), r.call(b.d.y), r.call(b.d.z), #{
		joints: course > 0.0, course: max(r.call(course), 1), stretch: r.call(o.stone ?? 1.5), paving: 0,
		top: "top" in names, xface: "right" in names, yface: "left" in names,
	})
}

// The three faces of a block that show: top (+z), right (+x) and left
// (+y), each with what spans it, #{ a, u, w }.
fn faces(b) {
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

// The pens: edges, joints and hatching.
fn edge_pen(ink, w) { inks::contour(ink, w) }
fn joint_pen(ink, w) { inks::detail(ink, w) }
fn hatch_pen(ink, w) {
	new_style(new_brush_style(ink, "Ink Pen", #{ brush_size: w, min_pressure: 0.55, max_pressure: 0.75, pressure_profile: "constant", pressure_wander: 0.15, color_jitter: 0.03 }),
		new_handwriting_style(#{ stroke_warp: w * 0.25, stroke_warp_length: 60.0 }))
}

// The closed `shape` laid in a tone `t`, 0 bare to 1 black, its lines at
// `angle`, as an engraver lays it. As a canvas. o: ink (common::ink()),
// weight (1), gap (2.1, how close its closest lines are).
fn toned(shape, t, angle, o) {
	shape.tone(t, hatch_pen(o.ink ?? common::ink(), 0.75 * (o.weight ?? 1.0)), #{ angle: angle, gap: o.gap ?? 2.1 })
}

// How the blocks are engraved: lit all over, the tops bare, the left
// faces a little dark and the right darker. o: ink (common::ink()), gap
// (4.2, the hatching's closest lines, in the page's units).
fn engraving_of(o) {
	#{ ambient: 1.0, lit: [0.0, 0.48, 0.22], ink: o.ink ?? common::ink(), gap: o.gap ?? 4.2 }
}

// The blocks as one iso:: world, engraved, each face hidden where another
// stands in front of it, and what lies on each block's top (its after)
// hidden the same way; a block's faces going down into a well (gloom)
// black below its from. As a canvas. o: ink, gap, course, stone.
fn draw_blocks(v, blocks, o) {
	let wv = world_view(v);
	let zb = new_iso_world();
	for b in blocks { zb.add(stone(b, o)); }
	let c = zb.engrave(wv, engraving_of(o)).canvas;
	let ink = o.ink ?? common::ink();
	for b in blocks {
		if b.gloom != () { c.add(gloom(zb, wv, b, ink)); }
	}
	for b in blocks {
		if b.after == () { continue; }
		// what of its top shows: a grid of points over it
		let top = in_cells(b.m + vec3(0, 0, b.d.z));
		let span = in_cells(b.d);
		let pts = [];
		for i in 0..span.x.to_int() {
			for j in 0..span.y.to_int() { pts.push(top + vec3(i + 0.5, j + 0.5, 0)); }
		}
		c.add(b.after.keep_bare(zb.hiding(wv, pts, #{ eps: 0.3 })));
	}
	c
}

// A block's face going down into the dark (b.gloom: face, "left" or
// "right"; from, a height; fade, 0.5): black below from, darkening over
// fade above it, where the face shows. As a canvas.
fn gloom(zb, wv, b, ink) {
	let c = new_canvas();
	let g = b.gloom;
	let m = in_cells(b.m);
	let e = in_cells(b.m + b.d);
	let from = g.from * cells();
	let fade = (g.fade ?? 0.5) * cells();
	let f = if g.face == "left" { 2 } else { 1 };
	let plane = if f == 2 { #{ f: 2, p: e.y } } else { #{ f: 1, p: e.x } };
	let a = if f == 2 { m.x } else { m.y };
	let z = if f == 2 { e.x } else { e.y };
	let black = zb.showing(wv, plane, a, m.z, z, min(from, e.z));
	if !black.is_empty { c.add(build::face_tone(black, 1.0, f, #{ ink: ink })); }
	if from < e.z {
		let band = zb.showing(wv, plane, a, from, z, min(from + fade, e.z));
		if !band.is_empty { c.add(build::face_tone(band, 0.8, f, #{ ink: ink })); }
	}
	c
}

// One block onto canvas `under` with only the faces named in `names`
// ("top", "left", "right") engraved, and only they lying over what's
// there: where the bars of a figure that can't be built meet, each lying
// on the next. Its after drawn over it, as part of it. o as draw_blocks
// takes it.
fn draw_faces(under, v, b, names, o) {
	let c = new_iso_world().add(stone(b, o + #{ names: names })).engrave(world_view(v), engraving_of(o)).canvas;
	if b.after != () { c.add(b.after); }
	let f = faces(b);
	let cover = new_path();
	for name in names { cover.append(quad(v, f[name].a, f[name].u, f[name].w)); }
	under.add(c, #{ covers: cover });
}

// ---- stairs that close on themselves ----

// A ring of stairs from `start` (a vec3), each flight [dx, dy, steps]
// along x or y, each step `h` higher than the last and `deep` deep: the
// blocks, each knowing its step and the way it goes (#{ step, way }). Its
// last step comes round to its first, a whole rise away along (1, 1, 1),
// so drawn where the first is.
fn stair_ring(start, flights, h, deep) {
	let out = [];
	let at = start;
	let k = 0;
	for fl in flights {
		for i in 0..fl[2] {
			let top = start.z + k * h;
			out.push(block(vec3(at.x, at.y, top - deep), vec3(1, 1, deep), #{ step: k, way: [fl[0], fl[1]] }));
			at = at + vec3(fl[0], fl[1], 0);
			k += 1;
		}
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

// A stream of sand falling from `from` to `to` (points on the page), `w`
// across where it leaves the hole and spreading as it falls, the loose
// grains about it, and a splash where it lands: as a canvas. o: ink
// (common::sand()), spread (1.5), grains (1, how many loose grains), splash (true),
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
		c.add(new_curve([a, (a + b) / 2.0 + across * (w * 0.06 * chance::either_way(seed, k, 2)), b]), common::sand_pen("Strands", width, 0.35, 0.95, "ramp", o));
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
	c.add(dots, common::sand_pen("Ink Pen", 1.0, 0.6, 0.9, "constant", o));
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
	c.add(dots, common::sand_pen("Ink Pen", 1.0, 0.6, 0.9, "constant", o));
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
	c.add(region.hatch(spacing, #{ angle: 0.15, roughness: gap * 0.5 }), common::sand_pen("Scatter", o.grain ?? 4.5, 0.3, 0.6, "constant", o));
	if o.edge ?? true {
		c.add(region.facing(vec2(0, 0) - _l, #{ spread: 1.3 }), common::sand_pen("Ink Pen", 0.9, 0.2, 0.6, "taper", o));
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
		while lower.len() >= 2 && common::turn(lower[lower.len() - 2], lower[lower.len() - 1], p) <= 0.0 { lower.pop(); }
		lower.push(p);
	}
	let upper = [];
	let n = pts.len();
	for i in 0..n {
		let p = pts[n - 1 - i];
		while upper.len() >= 2 && common::turn(upper[upper.len() - 2], upper[upper.len() - 1], p) <= 0.0 { upper.pop(); }
		upper.push(p);
	}
	lower.pop();
	upper.pop();
	lower + upper
}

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
	c.add(region.hatch(spacing, #{ angle: o.angle ?? 1.15, roughness: g * 0.6 }), new_style(new_brush_style(o.ink ?? common::ink(), "Mezzotint", #{ brush_size: g * 0.95,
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
