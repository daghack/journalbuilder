// Builders for iso:: worlds: stairs, doorways and doors, blocks set
// along any way up, and planes to lay marks on. What The Black Halls is
// put together with.
// import "lib/halls" as halls;

// The blocks `list` with `o` set on every one.
fn every(list, o) {
	let out = [];
	for b in list { out.push(b.changed(o)); }
	out
}

// The blocks `list` moved by (dx, dy, dz) cells.
fn moved(list, dx, dy, dz) {
	let out = [];
	for b in list { out.push(b.changed(#{ x: b.x + dx, y: b.y + dy, z: b.z + dz })); }
	out
}

// The blocks `list` turned a third of the way round the corner toward
// the eye: x to y, y to z, z to x, so a hall built standing up runs out
// along x. Their masonry turns with them.
fn turned(list) {
	let out = [];
	for b in list { out.push(b.changed(#{ x: b.z, y: b.x, z: b.y, w: b.h, d: b.w, h: b.d, up: (b.up + 1) % 3 })); }
	out
}

// The point p turned as `turned` turns blocks.
fn turned_point(p) { vec3(p.z, p.x, p.y) }

// The way down `down` ("z", "x" or "y") turned as `turned` turns blocks.
fn turned_down(down) { if down == "z" { "x" } else if down == "x" { "y" } else { "z" } }

// A block in a frame of its own: from `foot`, `up`, `run` and `side`
// unit steps (arrays of three whole numbers, one of them ±1), u0 to u1
// up, r0 to r1 along the run and a0 to a1 to the side. With `o` set on it.
fn framed(foot, up, run, side, u0, u1, r0, r1, a0, a1, o) {
	let p = [0, 0, 0];
	let q = [0, 0, 0];
	for i in 0..3 {
		p[i] = foot[i] + up[i] * u0 + run[i] * r0 + side[i] * a0;
		q[i] = foot[i] + up[i] * u1 + run[i] * r1 + side[i] * a1;
	}
	iso::block(min(p[0], q[0]), min(p[1], q[1]), min(p[2], q[2]), (q[0] - p[0]).abs(), (q[1] - p[1]).abs(), (q[2] - p[2]).abs(), o)
}

// A flight of `n` stairs from `foot`, climbing `up` as it goes along
// `run`, `side` the way across it (framed's frame). o: rise (1 a step),
// deep (1), wide (3), thick (0: each step solid to the foot; more, a
// slab that thick under it), and any block options for its blocks.
fn flight(foot, up, run, side, n, o) {
	let rise = o.rise ?? 1;
	let deep = o.deep ?? 1;
	let wide = o.wide ?? 3;
	let thick = o.thick ?? 0;
	let bo = o;
	for k in ["rise", "deep", "wide", "thick"] { bo.remove(k); }
	let out = [];
	for k in 0..n {
		let top = (k + 1) * rise;
		let bottom = if thick > 0 { max(0, top - thick - rise) } else { 0 };
		out.push(framed(foot, up, run, side, bottom, top, k * deep, (k + 1) * deep, 0, wide, bo));
	}
	out
}

// A corbelled doorway's shape at (x, y, z), `w` wide along `along` ("x"
// or "y"), `t` through and `h` high, stepping in `corbel` cells over it:
// the blocks to cut away.
fn doorway(x, y, z, along, w, t, h, corbel) {
	let out = [];
	if along == "x" { out.push(iso::block(x, y, z, w, t, h)); } else { out.push(iso::block(x, y, z, t, w, h)); }
	for i in 1..=corbel {
		let ww = w - 2 * i;
		if ww <= 0 { break; }
		if along == "x" { out.push(iso::block(x + i, y, z + h + i - 1, ww, t, 1)); } else { out.push(iso::block(x, y + i, z + h + i - 1, t, ww, 1)); }
	}
	out
}

// The blocks `list` with a door cut through them: a corbelled doorway
// `deep` through, its far cell's depth dark (void), so the door's a hole
// into nothing.
fn door(list, x, y, z, along, w, h, deep) {
	let out = iso::carve(list, doorway(x, y, z, along, w, deep, h, 1));
	out += every(doorway(x, y, z, along, w, 1, h, 1), #{ mat: "void" });
	out
}

// `n` doors along a wall `p` along the other way (its face at p, two
// cells thick), from `from` every `step`, each `w` wide and `h` high.
fn doors(list, along, p, from, z, n, step, w, h) {
	let out = list;
	for k in 0..n {
		let a = from + k * step;
		out = if along == "x" { door(out, a, p - 2, z, "x", w, h, 2) } else { door(out, p - 2, a, z, "y", w, h, 2) };
	}
	out
}

// The point (u, v) on the plane `pl`, #{ f, p }: faces of kind f (0
// tops, 1 the right-hand faces, 2 the left-hand ones) at p along their
// axis, u and v the other two axes in order.
fn on(pl, u, v) {
	if pl.f == 0 { vec3(u, v, pl.p) } else if pl.f == 1 { vec3(pl.p, u, v) } else { vec3(u, pl.p, v) }
}

// The closed `region`, on faces of kind `f` (0 tops, 1 right-hand, 2
// left-hand, 3 sand), engraved in tone `t` as world.engrave engraves
// them: lines along the face first, crossed as it darkens, and from 0.92
// a mass of rough lines crossed close. o: ink ("#17120d"), gap (3.2). As
// a canvas.
fn face_tone(region, t, f, o) {
	let ink = o.ink ?? "#17120d";
	let gap = o.gap ?? 3.2;
	if t >= 0.92 {
		let g = gap * 0.8;
		let c = new_canvas();
		c.add(region.hatch(g, #{ angle: [0.6, 0.6 + PI() / 2.0], roughness: g * 0.4 }),
			new_style(new_brush_style(ink, "Rough Ink", #{ brush_size: g / 3.2, min_pressure: 0.75, max_pressure: 0.95, pressure_profile: "constant", color_jitter: 0.05 }), new_handwriting_style(#{ passes: 1, pass_end_jitter: 0.0, stroke_warp: 0.0, stroke_warp_length: 60.0 })));
		return c;
	}
	let angles = if f == 0 { [2.6179939, 0.5235988, 1.5707963] } else if f == 1 { [1.5707963, 2.6179939, 0.5235988] } else if f == 2 { [0.5235988, 1.5707963, 2.6179939] } else { [0.0, 0.5235988, 2.6179939] };
	let pen = new_style(new_brush_style(ink, "Ink Pen", #{ brush_size: 2.0, min_pressure: 0.8, max_pressure: 0.9, pressure_profile: "constant", pressure_wander: 0.08, color_jitter: 0.03 }),
		new_handwriting_style(#{ stroke_warp: 0.35, stroke_warp_length: 70.0 }));
	region.tone(t, pen, #{ angle: angles, gap: gap, levels: 1001 })
}
