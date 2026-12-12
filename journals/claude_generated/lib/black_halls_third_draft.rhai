// The Black Halls: the inks a traveller's notebook of the halls is drawn
// in, and the engine its plates are drawn with. The halls are blocks of
// black stone in an isometric view, worked out face by face on the
// triangles the view's lattice cuts the page into, the nearest face of
// each kept: so whole buildings come out right, every face in front of
// what's behind it, and a block can be moved in front of what it ought to
// lie behind, for stairs that close on themselves and beams that meet
// themselves. The faces are engraved by how they take the light that comes
// down the shafts with the sand, the beams themselves lighten whatever lies
// behind them, and what's drawn over the stone (sand, prints, what
// watches) is hidden wherever stone stands in front of it.
// import "lib/black_halls_third_draft" as halls;
//
//   let v = halls::view(vec2(600, 500), 10.0);
//   let world = [halls::cube(0, 0, 0, 12, 8, 2, #{})];
//   let zb = halls::build(world, #{});
//   page.add(halls::stone(v, zb, #{ lights: [halls::shaft(vec3(6, 4, 40), 3.0, #{})] }).canvas);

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
// Rust: the other's ink. It's in the book from the first page.
fn rust() { "#7c2c17" }
// Light: lamp-gold, and the paler gold of the sun far up a shaft.
fn gold() { "#d9a441" }
fn sun() { "#f0cf78" }
// The dark: indigo, deep, and the dark with no bottom.
fn indigo() { "#1b2148" }
fn deep() { "#12162e" }
// Umber: the dark near a light, warm.
fn umber() { "#3e2714" }
// What lives in the dark: the pallor of something the sun's never
// touched, a little green; and the light along its edges.
fn pallid() { "#a7b1a0" }
fn pallid_edge() { "#e9e6cc" }
// Old bronze.
fn verdigris() { "#3f7a6a" }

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
	c.add(region.hatch(gap, #{ angle: o.angle ?? 0.3, fill_rule: "nonzero" }), new_style(new_brush_style(colour, "Airbrush", gap * 2.0, #{ min_pressure: strength * 0.85, max_pressure: strength, pressure_profile: "constant" }), new_handwriting_style()));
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
		c.add(ring, new_style(new_brush_style(colour, "Airbrush", r * 0.55, #{ min_pressure: strength * (1.0 - f) * 0.9, max_pressure: strength * (1.0 - f), pressure_profile: "constant" }), new_handwriting_style()));
	}
	c
}

// ---- the notebook ----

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

// A plate's frame, round the closed `frame`: a rule, and a hair rule
// outside it. As a canvas.
fn border(frame) {
	let c = new_canvas();
	c.add(frame, edge_pen(ink(), 1.1));
	c.add(frame.offset(7.0, #{}), joint_pen(ink(), 0.4));
	c
}

// ---- the view ----

// A view: where the world's origin is drawn and how long a block's edge
// is. x runs down to the right, y down to the left, z straight up; the
// faces that show are the tops, the faces toward +x (the right-hand
// faces) and toward +y (the left-hand ones). A step along x, y and z
// together lands where it started, which is all the halls need.
fn view(at, s) { #{ at: at, s: s } }

// Where the point p (a vec3) is drawn.
fn iso(v, p) { v.at + vec2((p.x - p.y) * 0.8660254, (p.x + p.y) * 0.5 - p.z) * v.s }

// How near p is to the eye: of two points drawn in the same place, the
// one with more is in front.
fn depth(p) { p.x + p.y + p.z }

// The closed shape through the points `pts` (vec3s), as drawn.
fn poly(v, pts) {
	let out = [];
	for p in pts { out.push(iso(v, p)); }
	new_polyline(out, #{ closed: true })
}

// The curve through `pts` (vec3s), as drawn.
fn line3(v, pts) {
	let out = [];
	for p in pts { out.push(iso(v, p)); }
	new_polyline(out, #{})
}

// ---- the world ----

// A block of whole cells, from (x, y, z) w along x, d along y and h up.
// o: mat ("stone", or "void": the dark inside a doorway, drawn black
// without edges; or "sand": a floor of sand, stippled), lift (0: how far
// in front of where it lies it's drawn, in steps of a cell along x, y and
// z together; a block lifted 2 is drawn over one that's 1 in front of it),
// top, xface, yface (true: which faces are drawn), dark (0, how much
// darker than its light makes it), shadow (true: whether it shades what's
// under it), joints (true: coursed; false: plain), course (2, cells to a
// course), stretch (4, cells to a block in it), paving (3, cells to a
// paving stone on its top; 0 for none).
fn cube(x, y, z, w, d, h, o) { #{ x: x, y: y, z: z, w: w, d: d, h: h } + o }
fn cube(x, y, z, w, d, h) { #{ x: x, y: y, z: z, w: w, d: d, h: h } }

// The blocks `list` moved by (dx, dy, dz).
fn moved(list, dx, dy, dz) {
	let out = [];
	for b in list { out.push(b + #{ x: b.x + dx, y: b.y + dy, z: b.z + dz }); }
	out
}

// The blocks `list` with `o` set on every one (o's keys over theirs).
fn every(list, o) {
	let out = [];
	for b in list { out.push(b + o); }
	out
}

// ---- building ----

// The blocks `list` with the block `hole` cut out of them: each block it
// cuts into split into the pieces of it left standing, each keeping the
// block's settings.
fn carve(list, hole) {
	let out = [];
	let hx0 = hole.x;
	let hy0 = hole.y;
	let hz0 = hole.z;
	let hx1 = hx0 + hole.w;
	let hy1 = hy0 + hole.d;
	let hz1 = hz0 + hole.h;
	for b in list {
		let bx0 = b.x;
		let by0 = b.y;
		let bz0 = b.z;
		let bx1 = bx0 + b.w;
		let by1 = by0 + b.d;
		let bz1 = bz0 + b.h;
		if bx1 <= hx0 || bx0 >= hx1 || by1 <= hy0 || by0 >= hy1 || bz1 <= hz0 || bz0 >= hz1 { out.push(b); continue; }
		let x0 = max(bx0, hx0);
		let x1 = min(bx1, hx1);
		let y0 = max(by0, hy0);
		let y1 = min(by1, hy1);
		let z0 = max(bz0, hz0);
		let z1 = min(bz1, hz1);
		if bx0 < x0 { out.push(b + #{ w: x0 - bx0 }); }
		if x1 < bx1 { out.push(b + #{ x: x1, w: bx1 - x1 }); }
		if by0 < y0 { out.push(b + #{ x: x0, w: x1 - x0, d: y0 - by0 }); }
		if y1 < by1 { out.push(b + #{ x: x0, w: x1 - x0, y: y1, d: by1 - y1 }); }
		if bz0 < z0 { out.push(b + #{ x: x0, w: x1 - x0, y: y0, d: y1 - y0, h: z0 - bz0 }); }
		if z1 < bz1 { out.push(b + #{ x: x0, w: x1 - x0, y: y0, d: y1 - y0, z: z1, h: bz1 - z1 }); }
	}
	out
}

// The blocks `list` with every block of `holes` cut out of them.
fn carve_all(list, holes) {
	let out = list;
	for h in holes { out = carve(out, h); }
	out
}

// A block in a frame of its own: from `foot` (an array of three whole
// numbers), u0 to u1 along `up`, r0 to r1 along `run` and a0 to a1 along
// `side` (each a whole-number unit vector as an array, [0, 0, 1] up the
// z axis, [-1, 0, 0] back along x), with o as cube takes it.
fn framed(foot, up, run, side, u0, u1, r0, r1, a0, a1, o) {
	let p = [0, 0, 0];
	let q = [0, 0, 0];
	for i in 0..3 {
		p[i] = foot[i] + up[i] * u0 + run[i] * r0 + side[i] * a0;
		q[i] = foot[i] + up[i] * u1 + run[i] * r1 + side[i] * a1;
	}
	cube(min(p[0], q[0]), min(p[1], q[1]), min(p[2], q[2]), (q[0] - p[0]).abs(), (q[1] - p[1]).abs(), (q[2] - p[2]).abs(), o)
}

// A flight of `n` steps from `foot`, each `rise` up `up` and `deep` along
// `run`, `wide` across along `side` (framed takes these): solid down to
// the foot's level, or o.thick cells thick under its treads, a flight
// with air under it. o: rise (1), deep (1), wide (3), thick (0: solid),
// and o as cube takes it.
fn flight(foot, up, run, side, n, o) {
	let rise = o.rise ?? 1;
	let deep = o.deep ?? 1;
	let wide = o.wide ?? 3;
	let thick = o.thick ?? 0;
	let out = [];
	for k in 0..n {
		let top = (k + 1) * rise;
		let bottom = if thick > 0 { max(0, top - thick - rise) } else { 0 };
		out.push(framed(foot, up, run, side, bottom, top, k * deep, (k + 1) * deep, 0, wide, o));
	}
	out
}

// A doorway's opening, to cut out of a wall: from (x, y, z), `w` wide
// along `along` ("x" or "y"), `t` through the wall, `h` high to the
// springing of its head, which closes in a cell from either side every
// cell up for `corbel` cells, as the oldest builders closed a door: a
// list of blocks to carve.
fn doorway(x, y, z, along, w, t, h, corbel) {
	let out = [];
	if along == "x" { out.push(cube(x, y, z, w, t, h)); } else { out.push(cube(x, y, z, t, w, h)); }
	for i in 1..=corbel {
		let ww = w - 2 * i;
		if ww <= 0 { break; }
		if along == "x" { out.push(cube(x + i, y, z + h + i - 1, ww, t, 1)); } else { out.push(cube(x, y + i, z + h + i - 1, t, ww, 1)); }
	}
	out
}

// A doorway into the dark: the opening (doorway, w wide and h to its
// head, its head corbelled a cell in) carved `deep` into the blocks
// `list` from (x, y, z), through along the axis that isn't `along`, and
// blacked at its back. Gives the blocks.
fn door(list, x, y, z, along, w, h, deep) {
	let out = carve_all(list, doorway(x, y, z, along, w, deep, h, 1));
	out += every(doorway(x, y, z, along, w, 1, h, 1), #{ mat: "void" });
	out
}

// A row of `n` doors (door) every `step` cells along a face: on the face
// toward +x at x = p (along "y") or toward +y at y = p (along "x"), from
// `from` along it, at height z. Gives the blocks.
fn doors(list, along, p, from, z, n, step, w, h) {
	let out = list;
	for k in 0..n {
		let a = from + k * step;
		out = if along == "x" { door(out, a, p - 2, z, "x", w, h, 2) } else { door(out, p - 2, a, z, "y", w, h, 2) };
	}
	out
}

// A point on a plane of the world: `pl` is #{ f, p }, the plane of the
// faces of kind f (0 tops, 1 right-hand, 2 left-hand) at p along their
// axis (z, x or y); (u, v) are along its other two axes in turn: x and y
// on a top, y and z on a right-hand face, x and z on a left-hand one.
fn on(pl, u, v) {
	if pl.f == 0 { vec3(u, v, pl.p) } else if pl.f == 1 { vec3(pl.p, u, v) } else { vec3(u, pl.p, v) }
}

// The blocks `list` turned a third of the way round the line the eye
// looks down: x becomes y, y becomes z and z becomes x, so what stood on
// the floor stands out from the wall at x = 0, and is drawn turned a
// third of the way round the page. Each block's way up turns with it.
fn turned(list) {
	let out = [];
	for b in list { out.push(b + #{ x: b.z, y: b.x, z: b.y, w: b.h, d: b.w, h: b.d, up: ((b.up ?? 2) + 1) % 3 }); }
	out
}

// The point p turned as turned turns blocks.
fn turned_point(p) { vec3(p.z, p.x, p.y) }

// The way down `down` ("z", "x" or "y") turned as turned turns blocks.
fn turned_down(down) { if down == "z" { "x" } else if down == "x" { "y" } else { "z" } }

// ---- the depth of every face ----

// Works out which face of which block shows on each triangle of the
// lattice the view cuts the page into, the nearest of all those drawn
// there: #{ key, face, plane, owner, ... } for stone, sand and what's drawn
// over them to look up. o: none yet.
fn build(boxes, o) {
	let m0 = 1000000;
	let m1 = -1000000;
	let n0 = 1000000;
	let n1 = -1000000;
	let hx0 = 1000000;
	let hx1 = -1000000;
	let hy0 = 1000000;
	let hy1 = -1000000;
	for b in boxes {
		m0 = min(m0, b.x - b.z - b.h - 2);
		m1 = max(m1, b.x + b.w - b.z + 2);
		n0 = min(n0, b.y - b.z - b.h - 2);
		n1 = max(n1, b.y + b.d - b.z + 2);
		hx0 = min(hx0, b.x);
		hx1 = max(hx1, b.x + b.w);
		hy0 = min(hy0, b.y);
		hy1 = max(hy1, b.y + b.d);
	}
	let wm = m1 - m0 + 1;
	let wn = n1 - n0 + 1;
	let size = wm * wn * 2;
	let key = [];
	key.pad(size, -1000000);
	let face = [];
	face.pad(size, -1);
	let plane = [];
	plane.pad(size, 0);
	let owner = [];
	owner.pad(size, -1);
	// the height of the highest top over every cell, for what shades what
	let hw = hx1 - hx0;
	let hd = hy1 - hy0;
	let hmap = [];
	hmap.pad(max(hw * hd, 1), -1000000);
	for (b, bi) in boxes {
		let x0 = b.x;
		let y0 = b.y;
		let z0 = b.z;
		let x1 = x0 + b.w;
		let y1 = y0 + b.d;
		let z1 = z0 + b.h;
		let lift = b.lift ?? 0;
		if b.shadow ?? true {
			for i in x0..x1 {
				for j in y0..y1 {
					let h = (i - hx0) * hd + (j - hy0);
					if z1 > hmap[h] { hmap[h] = z1; }
				}
			}
		}
		if b.top ?? true {
			let k = z1 - 1;
			for i in x0..x1 {
				for j in y0..y1 {
					let kk = i + j + k + lift;
					let t = ((i - k - 1 - m0) * wn + (j - k - 1 - n0)) * 2;
					if kk >= key[t] { key[t] = kk; face[t] = 0; plane[t] = z1; owner[t] = bi; }
					t += 1;
					if kk >= key[t] { key[t] = kk; face[t] = 0; plane[t] = z1; owner[t] = bi; }
				}
			}
		}
		if b.xface ?? true {
			let i = x1 - 1;
			for j in y0..y1 {
				for k in z0..z1 {
					let kk = i + j + k + lift;
					let t = ((i - k - m0) * wn + (j - k - 1 - n0)) * 2;
					if kk >= key[t] { key[t] = kk; face[t] = 1; plane[t] = x1; owner[t] = bi; }
					t = ((i - k - m0) * wn + (j - k - n0)) * 2 + 1;
					if kk >= key[t] { key[t] = kk; face[t] = 1; plane[t] = x1; owner[t] = bi; }
				}
			}
		}
		if b.yface ?? true {
			let j = y1 - 1;
			for i in x0..x1 {
				for k in z0..z1 {
					let kk = i + j + k + lift;
					let t = ((i - k - 1 - m0) * wn + (j - k - n0)) * 2 + 1;
					if kk >= key[t] { key[t] = kk; face[t] = 2; plane[t] = y1; owner[t] = bi; }
					t = ((i - k - m0) * wn + (j - k - n0)) * 2;
					if kk >= key[t] { key[t] = kk; face[t] = 2; plane[t] = y1; owner[t] = bi; }
				}
			}
		}
	}
	#{ key: key, face: face, plane: plane, owner: owner, m0: m0, n0: n0, wm: wm, wn: wn,
		hmap: hmap, hx0: hx0, hy0: hy0, hw: hw, hd: hd,
		mat: boxes.map(|b| b.mat ?? "stone"), dark: boxes.map(|b| b.dark ?? 0.0),
		joints: boxes.map(|b| b.joints ?? true), course: boxes.map(|b| b.course ?? 2), stretch: boxes.map(|b| b.stretch ?? 4),
		paving: boxes.map(|b| b.paving ?? 3), up: boxes.map(|b| b.up ?? 2) }
}

// ---- light ----

// A shaft of light falling through a hole, `r` across from its middle at
// `top` (a vec3, the hole), down to o.floor (0, how far along the way it
// falls it ends: a height, for light falling down z). It lights the
// faces it falls on, the walls beside them more dimly, and the air it
// comes through; falling down z, only the highest of what's under it.
// o: power (1), haze (1, how bright the air in it is), floor, down ("z",
// or "x" or "y": the way it falls, back along that axis), glow (0.45, how
// much it lights what's near where it lands), through (false: true, it
// lights all it falls through, down holes in floor under floor).
fn shaft(top, r, o) {
	let d = o.down ?? "z";
	let k = if d == "x" { 1 } else if d == "y" { 2 } else { 0 };
	// the hole's place across the shaft, and how far along it, in the
	// shaft's own frame: (a, b) across, c along
	let a = if k == 1 { top.y } else if k == 2 { top.z } else { top.x };
	let b = if k == 1 { top.z } else if k == 2 { top.x } else { top.y };
	let c = if k == 1 { top.x } else if k == 2 { top.y } else { top.z };
	#{ kind: k, a: a, b: b, top: c, x: top.x, y: top.y, z: top.z, r: r, power: o.power ?? 1.0, haze: o.haze ?? 1.0, floor: o.floor ?? 0.0, down: d, glow: o.glow ?? 0.45, through: o.through ?? false }
}

// A lamp at `at` (a vec3): light falling off to nothing `r` away, on
// the faces turned toward it, nothing shaded. o: power (1).
fn lamp(at, r, o) { #{ kind: 3, a: at.x, b: at.y, top: at.z, x: at.x, y: at.y, z: at.z, r: r, power: o.power ?? 1.0, haze: 0.0, floor: 0.0, glow: 0.0, through: false } }

// ---- the stone, engraved ----

// The pen the faces are hatched in, `w` wide.
fn hatch_pen(ink, w) {
	new_style(new_brush_style(ink, "Ink Pen", w, #{ min_pressure: 0.8, max_pressure: 0.9, pressure_profile: "constant", pressure_wander: 0.08, color_jitter: 0.03 }),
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

// The ways each kind of face is hatched, first lines first: the tops
// along y, the right-hand faces straight up, the left-hand faces along x;
// then across, then a third way for the deepest.
fn face_angles(f) {
	if f == 0 { [2.6179939, 0.5235988, 1.5707963] }
	else if f == 1 { [1.5707963, 2.6179939, 0.5235988] }
	else if f == 2 { [0.5235988, 1.5707963, 2.6179939] }
	else { [0.0, 0.5235988, 2.6179939] }
}

// t's way from a to b, 0 to 1, held there past them.
fn ramp(t, a, b) { max(0.0, min(1.0, (t - a) / (b - a))) }

// The closed `region` laid in a tone `t` (0 bare to 1 black) as a face of
// kind `f` is (0 a top, 1 a right-hand face, 2 a left-hand one): lines
// four gaps apart, then two, then one, thickening as they close; crossed
// from under half, crossed again past two thirds, solid at the last.
// Every spacing is a whole number of the closest, so lines run on from
// one tone into the next. As a canvas. o: ink (a colour or a gradient),
// gap (3.2).
fn engrave(region, t, f, o) {
	let c = new_canvas();
	let ink = o.ink ?? ink();
	let g = o.gap ?? 3.2;
	let a = face_angles(f);
	// how wide a pen draws a line covering `cover` of a spacing `sp`
	let k = 2.7;
	if t >= 0.92 {
		c.add(inks::solid(region, g * 0.8), inks::fill(ink, g * 0.8));
		return c;
	}
	if t > 0.04 {
		let c1 = min(t, 0.45);
		let sp = if t < 0.1 { g * 4.0 } else if t < 0.22 { g * 2.0 } else { g };
		c.add(ruled(region, sp, a[0]), hatch_pen(ink, c1 * sp / k));
	}
	if t > 0.47 {
		let c2 = min(1.0 - (1.0 - t) / 0.55, 0.45);
		let sp = if c2 < 0.2 { g * 2.0 } else { g };
		c.add(ruled(region, sp, a[1]), hatch_pen(ink, max(c2 * sp / k, 0.2)));
	}
	if t > 0.72 {
		let c3 = 1.0 - (1.0 - t) / 0.3;
		let sp = if c3 < 0.2 { g * 2.0 } else { g };
		c.add(ruled(region, sp, a[2]), hatch_pen(ink, max(c3 * sp / k, 0.2)));
	}
	c
}

// The lattice point (m, n) as drawn: m steps along x and n along y,
// both taken back down by however far up they've come.
fn lattice(v, m, n) { v.at + vec2((m - n) * 0.8660254, (m + n) * 0.5) * v.s }

// How dark each face is: in full light [top, right, left] and unlit.
fn lit_tones() { [0.03, 0.2, 0.4] }
fn dark_tones() { [0.58, 0.72, 0.86] }

// The world `zb` (build) engraved in view `v`: every face hatched in the
// tone its light leaves it; the edges and the masonry's joints ruled in
// ink where the stone's lit and cut bare, as a wood engraver cuts them,
// where it's dark. As #{ canvas, tones (the tone of every triangle, as
// zb's arrays are laid out), sand (the region of the sand's faces) }.
// o: lights (shafts; none: all in the dark), ambient (0, the light that's
// everywhere), haze (0.85, how much a beam brightens what's behind it),
// lit and unlit ([top, right, left] tones; lit_tones(), dark_tones()),
// gap (3.2), ink, edges (true), joints (true), levels (16), gloom
// ([x, y, r0, r1, k]: the dark closing in, k of the way to black past r1
// from (x, y) on the page, none within r0), clip ([x0, y0, x1, y1]: only
// what's on the page in there), black (2: no edge cut between faces
// darker than this, they're lost in the dark), joint_black (2: the same
// for the joints), section ([[f, p], ...]: the faces of kind f at p
// along their axis are where the block's cut, drawn in section_tone,
// 0.12), sand_ink (the dark of the sand's hatching, "#3b2c1c"). Gives
// with the canvas, for colouring it: lit and beam (for each light, the
// faces it lights and the stretch of its beam the eye sees, each closed
// regions [strong, faint]), dark (where it's darkest).
fn stone(v, zb, o) {
	let face = zb.face;
	let plane = zb.plane;
	let owner = zb.owner;
	let m0 = zb.m0;
	let n0 = zb.n0;
	let wm = zb.wm;
	let wn = zb.wn;
	let hmap = zb.hmap;
	let hx0 = zb.hx0;
	let hy0 = zb.hy0;
	let hw = zb.hw;
	let hd = zb.hd;
	let mat = zb.mat;
	let bdark = zb.dark;
	let lights = o.lights ?? [];
	let nl = lights.len();
	let lk = lights.map(|l| l.kind);
	let la = lights.map(|l| l.a);
	let lb = lights.map(|l| l.b);
	let ltop = lights.map(|l| l.top);
	let lfloor = lights.map(|l| l.floor);
	let lr = lights.map(|l| l.r);
	let lp = lights.map(|l| l.power);
	let lh = lights.map(|l| l.haze);
	let lgl = lights.map(|l| l.glow);
	let lthr = lights.map(|l| l.through);
	let sect = o.section ?? [];
	let sect_tone = o.section_tone ?? 0.12;
	let amb = o.ambient ?? 0.0;
	let tl = o.lit ?? lit_tones();
	let td = o.unlit ?? dark_tones();
	let haze_k = o.haze ?? 0.85;
	let levels = o.levels ?? 16;
	let s = v.s;
	let ax = v.at.x;
	let ay = v.at.y;
	let groups = #{};
	let sandr = new_path();
	let grains = new_path();
	let tones = [];
	tones.pad(face.len(), -1.0);
	let clip = o.clip ?? [-1e9, -1e9, 1e9, 1e9];
	let gl = o.gloom ?? [];
	// what each light lights, and its beam, strong and faint; the dark
	let lit_s = [];
	let lit_f = [];
	let beam_s = [];
	let beam_f = [];
	for li in 0..nl { lit_s.push(new_path()); lit_f.push(new_path()); beam_s.push(new_path()); beam_f.push(new_path()); }
	let darkr = new_path();
	let cl = [];
	cl.pad(nl, 0.0);
	let hz = [];
	hz.pad(nl, 0.0);
	for mi in 0..wm {
		for ni in 0..wn {
			let m = mi + m0;
			let n = ni + n0;
			let qx = ax + (m - n) * 0.8660254 * s;
			let qy = ay + (m + n) * 0.5 * s;
			if qx < clip[0] - s || qx > clip[2] + s || qy < clip[1] - s || qy > clip[3] + s { continue; }
			for side in 0..2 {
				let t = (mi * wn + ni) * 2 + side;
				let f = face[t];
				if f < 0 { continue; }
				let cm = if side == 0 { m + 0.3333 } else { m + 0.6667 };
				let cn = if side == 0 { n + 0.6667 } else { n + 0.3333 };
				let pl = plane[t] * 1.0;
				let x = 0.0;
				let y = 0.0;
				let z = 0.0;
				let cx = 0;
				let cy = 0;
				if f == 0 {
					z = pl;
					x = cm + z;
					y = cn + z;
					cx = x.floor().to_int();
					cy = y.floor().to_int();
				} else if f == 1 {
					x = pl;
					z = x - cm;
					y = cn + z;
					cx = plane[t];
					cy = y.floor().to_int();
				} else {
					y = pl;
					z = y - cn;
					x = cm + z;
					cx = x.floor().to_int();
					cy = plane[t];
				}
				// what's over the cell the face looks up into
				let over = -1000000;
				if cx >= hx0 && cx < hx0 + hw && cy >= hy0 && cy < hy0 + hd { over = hmap[(cx - hx0) * hd + (cy - hy0)]; }
				let open = z >= over - 0.01;
				let lit = amb;
				let haze = 0.0;
				for li in 0..nl {
					let kd = lk[li];
					let l0 = lit;
					let h0 = haze;
					if kd == 3 {
						let dx = la[li] - x;
						let dy = lb[li] - y;
						let dz = ltop[li] - z;
						let d = (dx * dx + dy * dy + dz * dz).sqrt();
						let nd = if f == 0 { dz } else if f == 1 { dx } else { dy };
						if nd > 0.0 && d < lr[li] {
							let fo = 1.0 - d / lr[li];
							lit += lp[li] * (0.3 + 0.7 * nd / d) * fo;
						}
						cl[li] = lit - l0;
						hz[li] = 0.0;
						continue;
					}
					// the face's place in the shaft's frame
					let pa = if kd == 1 { y } else if kd == 2 { z } else { x };
					let pb = if kd == 1 { z } else if kd == 2 { x } else { y };
					let pc = if kd == 1 { x } else if kd == 2 { y } else { z };
					let dx = pa - la[li];
					let dy = pb - lb[li];
					if (kd != 0 || open || lthr[li]) && pc <= ltop[li] && pc >= lfloor[li] - 0.01 {
						let d = (dx * dx + dy * dy).sqrt();
						let r = lr[li];
						if d < r * 1.25 {
							let k = if d <= r * 0.75 { 1.0 } else { 1.0 - (d - r * 0.75) / (r * 0.5) };
							lit += lp[li] * k * (if f == kd { 1.0 } else { 0.7 });
						}
					}
					// the glow off what the shaft lights, on what's near it
					let gz = lfloor[li];
					let gd = (dx * dx + dy * dy + (pc - gz) * (pc - gz)).sqrt();
					let gr = lr[li] * 3.5;
					if gd < gr { lit += lp[li] * lgl[li] * (1.0 - gd / gr) * (1.0 - gd / gr); }
					// the beam between this face and the eye
					let dm = ((dx - dy) * (dx - dy)) / 2.0;
					let r2 = lr[li] * lr[li];
					if dm < r2 {
						let tc = -(dx + dy) / 2.0;
						let hc = ((r2 - dm) / 2.0).sqrt();
						let t_in = max(max(0.0, tc - hc), lfloor[li] - pc);
						let t_out = min(tc + hc, ltop[li] - pc);
						if t_out > t_in { haze += lh[li] * (t_out - t_in) * 1.732 / (lr[li] * 2.0); }
					}
					cl[li] = lit - l0;
					hz[li] = haze - h0;
				}
				lit = min(lit, 1.0);
				let tone = td[f] + (tl[f] - td[f]) * lit;
				for sc in sect { if sc[0] == f && sc[1] == plane[t] { tone = sect_tone; lit = 1.0; } }
				let ow = owner[t];
				tone = min(tone + bdark[ow], 1.0);
				let mt = mat[ow];
				if mt == "void" { tone = 1.0; }
				if gl.len() > 0 {
					let gx = ax + (cm - cn) * 0.8660254 * s - gl[0];
					let gy = ay + (cm + cn) * 0.5 * s - gl[1];
					tone += (1.0 - tone) * gl[4] * ramp((gx * gx + gy * gy).sqrt(), gl[2], gl[3]) * (1.0 - 0.85 * lit);
				}
				if haze > 0.0 { tone = tone * (1.0 - haze_k * min(haze, 1.0)); }
				tones[t] = tone;
				let p0 = vec2(ax + (m - n) * 0.8660254 * s, ay + (m + n) * 0.5 * s);
				let tri = if side == 0 {
					new_polyline([p0, p0 + vec2(0.0, s), p0 + vec2(-0.8660254 * s, 0.5 * s)], #{ closed: true })
				} else {
					new_polyline([p0, p0 + vec2(0.8660254 * s, 0.5 * s), p0 + vec2(0.0, s)], #{ closed: true })
				};
				if mt != "void" {
					for li in 0..nl {
						if cl[li] > 0.55 { lit_s[li].append(tri); } else if cl[li] > 0.2 { lit_f[li].append(tri); }
						if hz[li] > 0.45 { beam_s[li].append(tri); } else if hz[li] > 0.1 { beam_f[li].append(tri); }
					}
				}
				if tone > 0.86 { darkr.append(tri); }
				if mt == "sand" {
					sandr.append(tri);
					// grains, more of them where it's darker
					let nd = (s * s * (0.05 + 0.16 * tone) * (1.0 - ramp(tone, 0.62, 0.8))).to_int();
					for k in 0..nd {
						let r1 = chance::of(t, k, 71);
						let r2 = chance::of(t, k, 72);
						if r1 + r2 > 1.0 { r1 = 1.0 - r1; r2 = 1.0 - r2; }
						let q = if side == 0 { p0 + vec2(0.0, s) * r1 + vec2(-0.8660254 * s, 0.5 * s) * r2 } else { p0 + vec2(0.8660254 * s, 0.5 * s) * r1 + vec2(0.0, s) * r2 };
						grains.append(new_circle(q, 0.35 + 0.35 * chance::of(t, k, 73)));
					}
					let lv = (tone * (0.62 + 0.38 * ramp(tone, 0.55, 0.95)) * levels + 0.5).floor().to_int();
					let gk = `3:${lv}`;
					if gk in groups { groups[gk].append(tri); } else { groups[gk] = tri; }
					continue;
				}
				let lv = (tone * levels + 0.5).floor().to_int();
				let gk = `${f}:${lv}`;
				if gk in groups { groups[gk].append(tri); } else { groups[gk] = tri; }
			}
		}
	}
	let hc = new_canvas();
	for gk in groups.keys() {
		let parts = gk.split(":");
		let f = parts[0].parse_int();
		let lv = parts[1].parse_int();
		let region = groups[gk].union(new_path(), #{ fill_rule: "nonzero" });
		hc.add(engrave(region, lv * 1.0 / levels, f, if f == 3 { o + #{ ink: if lv * 1.0 / levels > 0.78 { o.ink ?? ink() } else { o.sand_ink ?? "#3b2c1c" } } } else { o }));
	}
	let ink = o.ink ?? ink();
	if !grains.is_empty { hc.add(grains, sand_pen("Ink Pen", 0.5, 0.7, 0.9, "constant", #{ warp: 0.0 })); }
	let lines = new_canvas();
	let cut = new_path();
	if o.joints ?? true {
		let j = joint_lines(v, zb, tones, o);
		lines.add(j.black, joint_pen(ink, 0.32));
		cut.append(strips(j.white, 1.1));
	}
	if o.edges ?? true {
		let e = edge_lines(v, zb, tones, o);
		lines.add(e.crease, edge_pen(ink, 0.55));
		lines.add(e.out, edge_pen(ink, 0.95));
		cut.append(strips(e.crease_white, 1.3));
		cut.append(strips(e.out_white, 1.8));
	}
	if !cut.is_empty { hc.keep_bare(cut, #{ fill_rule: "nonzero", reach: 0.15 }); }
	let c = new_canvas();
	c.add(hc);
	c.add(lines);
	let merged = |p| if p.is_empty { p } else { p.union(new_path(), #{ fill_rule: "nonzero" }) };
	let lit = [];
	let beam = [];
	for li in 0..nl {
		lit.push([merged.call(lit_s[li]), merged.call(lit_f[li])]);
		beam.push([merged.call(beam_s[li]), merged.call(beam_f[li])]);
	}
	#{ canvas: c, tones: tones, sand: merged.call(sandr), lit: lit, beam: beam, dark: merged.call(darkr) }
}

// The pens the edges and joints are ruled in.
fn edge_pen(ink, w) {
	new_style(new_brush_style(ink, "Rough Ink", w, #{ min_pressure: 0.5, max_pressure: 0.85, pressure_profile: "taper", pressure_wander: 0.12, color_jitter: 0.03 }),
		new_handwriting_style(#{ stroke_warp: w * 0.4, stroke_warp_length: 80.0 }))
}
fn joint_pen(ink, w) {
	new_style(new_brush_style(ink, "Ink Pen", w, #{ min_pressure: 0.5, max_pressure: 0.8, pressure_profile: "taper", pressure_wander: 0.2, color_jitter: 0.03 }),
		new_handwriting_style(#{ stroke_warp: w * 0.5, stroke_warp_length: 40.0 }))
}

// Every line of `lines` (a path of two-point subpaths) as a strip `w`
// wide, to cut bare.
fn strips(lines, w) {
	let out = new_path();
	for sp in lines.subpaths() {
		let pts = sp.points;
		let a = pts[0];
		let b = pts[pts.len() - 1];
		let d = b - a;
		let len = d.length();
		if len < 0.01 { continue; }
		let u = d / len;
		let nrm = vec2(-u.y, u.x) * (w / 2.0);
		let a2 = a - u * (w * 0.3);
		let b2 = b + u * (w * 0.3);
		out.append(new_polyline([a2 + nrm, b2 + nrm, b2 - nrm, a2 - nrm], #{ closed: true }));
	}
	out
}

// a % b, never below 0
fn md(a, b) { ((a % b) + b) % b }

// How dark the tones either side of an edge are before it's cut bare
// rather than ruled.
fn cut_tone() { 0.6 }

// The edges of the world in view, merged end to end: #{ out (where a face
// ends against what's behind it or the open air), crease (where two faces
// meet at a corner), each in ink, and out_white, crease_white: those
// between faces both dark, to cut bare }.
fn edge_lines(v, zb, tones, o) {
	let clip = o.clip ?? [-1e9, -1e9, 1e9, 1e9];
	let face = zb.face;
	let plane = zb.plane;
	let owner = zb.owner;
	let mat = zb.mat;
	let m0 = zb.m0;
	let n0 = zb.n0;
	let wm = zb.wm;
	let wn = zb.wn;
	let blk = o.black ?? 2.0;
	let cutt = o.cut ?? cut_tone();
	let outs = [];
	let creases = [];
	let outs_w = [];
	let creases_w = [];
	for mi in 0..wm {
		for ni in 0..wn {
			let qx = v.at.x + (mi + m0 - ni - n0) * 0.8660254 * v.s;
			let qy = v.at.y + (mi + m0 + ni + n0) * 0.5 * v.s;
			if qx < clip[0] - v.s || qx > clip[2] + v.s || qy < clip[1] - v.s || qy > clip[3] + v.s { continue; }
			let ta = (mi * wn + ni) * 2;
			let m = mi + m0;
			let n = ni + n0;
			// the three neighbours of the left triangle: across its upright
			// edge, its edge along x, its edge along y
			for e in 0..3 {
				let tb = -1;
				let em = 0.0;
				let en = 0.0;
				let code = 0;
				if e == 0 {
					tb = ta + 1;
					em = m + 0.5;
					en = n + 0.5;
					code = (0 * 8192 + (m - n + 4096)) * 8192 + (m + 4096);
				} else if e == 1 {
					if ni + 1 >= wn { continue; }
					tb = (mi * wn + ni + 1) * 2 + 1;
					em = m + 0.5;
					en = n + 1.0;
					code = (1 * 8192 + (n + 1 + 4096)) * 8192 + (m + 4096);
				} else {
					if mi < 1 { continue; }
					tb = ((mi - 1) * wn + ni) * 2 + 1;
					em = m * 1.0;
					en = n + 0.5;
					code = (2 * 8192 + (m + 4096)) * 8192 + (n + 4096);
				}
				let fa = face[ta];
				let fb = face[tb];
				if fa < 0 && fb < 0 { continue; }
				if fa < 0 || fb < 0 {
					let ow = if fa < 0 { owner[tb] } else { owner[ta] };
					if mat[ow] != "void" { outs.push(code); }
					continue;
				}
				let va = mat[owner[ta]] == "void";
				let vb = mat[owner[tb]] == "void";
				if va && vb { continue; }
				if fa == fb && plane[ta] == plane[tb] { continue; }
				let pa = plane[ta];
				let pb = plane[tb];
				let da = if fa == 0 { em + en + 3 * pa } else if fa == 1 { 3 * pa + en - 2.0 * em } else { em + 3 * pa - 2.0 * en };
				let db = if fb == 0 { em + en + 3 * pb } else if fb == 1 { 3 * pb + en - 2.0 * em } else { em + 3 * pb - 2.0 * en };
				let white = min(tones[ta], tones[tb]) > cutt;
				if min(tones[ta], tones[tb]) > blk { continue; }
				if (da - db).abs() < 0.01 {
					if white { creases_w.push(code); } else { creases.push(code); }
				} else {
					if white { outs_w.push(code); } else { outs.push(code); }
				}
			}
		}
	}
	#{ out: runs(v, outs), crease: runs(v, creases), out_white: runs(v, outs_w), crease_white: runs(v, creases_w) }
}

// The masonry's joints, each block's by its own way up (o.up of its
// cube: 2 for z, 0 for x, 1 for y): courses on the faces it stands
// beside, the blocks in them staggered; paving on the faces it stands on;
// wherever its joints aren't false: #{ black (in ink, on stone that's
// lit), white (to cut bare in the dark) }.
fn joint_lines(v, zb, tones, o) {
	let clip = o.clip ?? [-1e9, -1e9, 1e9, 1e9];
	let face = zb.face;
	let plane = zb.plane;
	let owner = zb.owner;
	let mat = zb.mat;
	let bj = zb.joints;
	let bc = zb.course;
	let bs = zb.stretch;
	let bp = zb.paving;
	let bu = zb.up;
	let m0 = zb.m0;
	let n0 = zb.n0;
	let wm = zb.wm;
	let wn = zb.wn;
	let jblk = o.joint_black ?? 2.0;
	let cutt = o.cut ?? cut_tone();
	let js = [];
	let jw = [];
	for mi in 0..wm {
		for ni in 0..wn {
			let qx = v.at.x + (mi + m0 - ni - n0) * 0.8660254 * v.s;
			let qy = v.at.y + (mi + m0 + ni + n0) * 0.5 * v.s;
			if qx < clip[0] - v.s || qx > clip[2] + v.s || qy < clip[1] - v.s || qy > clip[3] + v.s { continue; }
			let ta = (mi * wn + ni) * 2;
			let fa = face[ta];
			if fa < 0 { continue; }
			let m = mi + m0;
			let n = ni + n0;
			for e in 0..3 {
				// the edge that runs inside a cell's face isn't a joint
				if (fa == 0 && e == 0) || (fa == 1 && e == 1) || (fa == 2 && e == 2) { continue; }
				let tb = -1;
				if e == 0 { tb = ta + 1; }
				else if e == 1 { if ni + 1 >= wn { continue; } tb = (mi * wn + ni + 1) * 2 + 1; }
				else { if mi < 1 { continue; } tb = ((mi - 1) * wn + ni) * 2 + 1; }
				if face[tb] != fa || plane[tb] != plane[ta] { continue; }
				let ow = owner[ta];
				if mat[ow] != "stone" || !bj[ow] { continue; }
				let p = plane[ta];
				// the line the edge lies on: axis K held at c, running along
				// axis A from a0 (axes 0 x, 1 y, 2 z)
				let kk = 0;
				let c = 0;
				let a0 = 0;
				let code = 0;
				if fa == 0 {
					if e == 1 { kk = 1; c = n + 1 + p; a0 = m + p; code = (1 * 8192 + (n + 1 + 4096)) * 8192 + (m + 4096); }
					else { kk = 0; c = m + p; a0 = n + p; code = (2 * 8192 + (m + 4096)) * 8192 + (n + 4096); }
				} else if fa == 1 {
					if e == 2 { kk = 2; c = p - m; a0 = n + p - m; code = (2 * 8192 + (m + 4096)) * 8192 + (n + 4096); }
					else { kk = 1; c = n + p - m; a0 = p - m - 1; code = (0 * 8192 + (m - n + 4096)) * 8192 + (m + 4096); }
				} else {
					if e == 1 { kk = 2; c = p - n - 1; a0 = m + p - n - 1; code = (1 * 8192 + (n + 1 + 4096)) * 8192 + (m + 4096); }
					else { kk = 0; c = m + p - n; a0 = p - n - 1; code = (0 * 8192 + (m - n + 4096)) * 8192 + (m + 4096); }
				}
				let nrm = if fa == 0 { 2 } else if fa == 1 { 0 } else { 1 };
				let up = bu[ow];
				let draw = false;
				if nrm == up {
					// paving: rows held along one axis, staggered joints across
					let pv = bp[ow];
					if pv <= 0 { continue; }
					let rowaxis = (nrm + 2) % 3;
					if kk == rowaxis { draw = md(c, pv) == 0; }
					else {
						let row = (a0 * 1.0 / pv).floor().to_int();
						draw = md(c + row * (pv / 2 + pv % 2), pv) == 0;
					}
				} else {
					let cs = bc[ow];
					let st = bs[ow];
					if kk == up { draw = md(c, cs) == 0; }
					else {
						let course = (a0 * 1.0 / cs).floor().to_int();
						draw = md(c + course * (st / 2), st) == 0;
					}
				}
				if draw && min(tones[ta], tones[tb]) <= jblk {
					if min(tones[ta], tones[tb]) > cutt { jw.push(code); } else { js.push(code); }
				}
			}
		}
	}
	#{ black: runs(v, js), white: runs(v, jw) }
}

// Unit edges of the lattice, coded (way, line, place along it), joined
// end to end into lines and drawn: a path.
fn runs(v, codes) {
	let out = new_path();
	if codes.is_empty { return out; }
	codes.sort();
	let start = codes[0];
	let prev = codes[0];
	codes.push(-1);
	for i in 1..codes.len() {
		let c = codes[i];
		if c == prev + 1 { prev = c; continue; }
		// a run from start to prev
		let p0 = start % 8192 - 4096;
		let p1 = prev % 8192 - 4096 + 1;
		let line = (start / 8192) % 8192 - 4096;
		let fam = start / (8192 * 8192);
		if fam == 0 {
			out.append(new_line(lattice(v, p0, p0 - line), lattice(v, p1, p1 - line)));
		} else if fam == 1 {
			out.append(new_line(lattice(v, p0, line), lattice(v, p1, line)));
		} else {
			out.append(new_line(lattice(v, line, p0), lattice(v, line, p1)));
		}
		start = c;
		prev = c;
	}
	out
}

// ---- seeing past the stone ----

// The parts of `strokes` (arrays of vec3s, points close together) that
// can be seen, nothing of the world `zb` in front of them (within eps:
// 0.05 for what lies on a face), drawn: a path of the runs left.
fn visible(v, zb, strokes, eps) {
	let face = zb.face;
	let plane = zb.plane;
	let m0 = zb.m0;
	let n0 = zb.n0;
	let wm = zb.wm;
	let wn = zb.wn;
	let out = new_path();
	for st in strokes {
		let run = [];
		for p in st {
			let mm = p.x - p.z;
			let nn = p.y - p.z;
			let fm = mm.floor();
			let fnn = nn.floor();
			let mi = fm.to_int() - m0;
			let ni = fnn.to_int() - n0;
			let ok = true;
			if mi >= 0 && ni >= 0 && mi < wm && ni < wn {
				let side = if mm - fm >= nn - fnn { 1 } else { 0 };
				let t = (mi * wn + ni) * 2 + side;
				let f = face[t];
				if f >= 0 {
					let pl = plane[t];
					let sd = if f == 0 { mm + nn + 3 * pl } else if f == 1 { 3 * pl + nn - 2.0 * mm } else { mm + 3 * pl - 2.0 * nn };
					ok = sd <= p.x + p.y + p.z + eps;
				}
			}
			if ok { run.push(iso(v, p)); }
			else {
				if run.len() >= 2 { out.append(new_polyline(run, #{})); }
				run = [];
			}
		}
		if run.len() >= 2 { out.append(new_polyline(run, #{})); }
	}
	out
}

// Of `points` (vec3s), those that can be seen, as visible has it: their
// places on the page, an array.
fn visible_points(v, zb, points, eps) {
	let face = zb.face;
	let plane = zb.plane;
	let m0 = zb.m0;
	let n0 = zb.n0;
	let wm = zb.wm;
	let wn = zb.wn;
	let out = [];
	for p in points {
		let mm = p.x - p.z;
		let nn = p.y - p.z;
		let fm = mm.floor();
		let fnn = nn.floor();
		let mi = fm.to_int() - m0;
		let ni = fnn.to_int() - n0;
		let ok = true;
		if mi >= 0 && ni >= 0 && mi < wm && ni < wn {
			let side = if mm - fm >= nn - fnn { 1 } else { 0 };
			let t = (mi * wn + ni) * 2 + side;
			let f = face[t];
			if f >= 0 {
				let pl = plane[t];
				let sd = if f == 0 { mm + nn + 3 * pl } else if f == 1 { 3 * pl + nn - 2.0 * mm } else { mm + 3 * pl - 2.0 * nn };
				ok = sd <= p.x + p.y + p.z + eps;
			}
		}
		if ok { out.push(iso(v, p)); }
	}
	out
}

// The triangles of the lattice in which any of `points` (vec3s) is
// hidden by the world, merged: what stands in front of a thing made of
// those points, to take out of its shape.
fn hiding(v, zb, points, eps) {
	let face = zb.face;
	let plane = zb.plane;
	let m0 = zb.m0;
	let n0 = zb.n0;
	let wm = zb.wm;
	let wn = zb.wn;
	let s = v.s;
	let seen_t = #{};
	let out = new_path();
	for p in points {
		let mm = p.x - p.z;
		let nn = p.y - p.z;
		let fm = mm.floor();
		let fnn = nn.floor();
		let mi = fm.to_int() - m0;
		let ni = fnn.to_int() - n0;
		let ok = true;
		if mi >= 0 && ni >= 0 && mi < wm && ni < wn {
			let side = if mm - fm >= nn - fnn { 1 } else { 0 };
			let t = (mi * wn + ni) * 2 + side;
			let f = face[t];
			if f >= 0 {
				let pl = plane[t];
				let sd = if f == 0 { mm + nn + 3 * pl } else if f == 1 { 3 * pl + nn - 2.0 * mm } else { mm + 3 * pl - 2.0 * nn };
				ok = sd <= p.x + p.y + p.z + eps;
			}
		}
		if ok { continue; }
		let m = mm.floor().to_int();
		let n = nn.floor().to_int();
		let side = if mm - m >= nn - n { 1 } else { 0 };
		let k = `${m}:${n}:${side}`;
		if k in seen_t { continue; }
		seen_t[k] = true;
		let p0 = lattice(v, m, n);
		out.append(if side == 0 {
			new_polyline([p0, p0 + vec2(0.0, s), p0 + vec2(-0.8660254 * s, 0.5 * s)], #{ closed: true })
		} else {
			new_polyline([p0, p0 + vec2(0.8660254 * s, 0.5 * s), p0 + vec2(0.0, s)], #{ closed: true })
		});
	}
	if out.is_empty { out } else { out.union(new_path(), #{ fill_rule: "nonzero" }) }
}

// The part of the plane `pl` (on takes it) that shows, from (u0, v0) to
// (u1, v1) on it: the triangles where its own faces are the nearest,
// merged. For a mark on a face to be cut to.
fn showing(v, zb, pl, u0, v0, u1, v1) {
	let face = zb.face;
	let plane = zb.plane;
	let m0 = zb.m0;
	let n0 = zb.n0;
	let wm = zb.wm;
	let wn = zb.wn;
	let s = v.s;
	let lo_m = 1000000;
	let hi_m = -1000000;
	let lo_n = 1000000;
	let hi_n = -1000000;
	for c in [on(pl, u0, v0), on(pl, u1, v0), on(pl, u0, v1), on(pl, u1, v1)] {
		lo_m = min(lo_m, (c.x - c.z).floor().to_int() - 1);
		hi_m = max(hi_m, (c.x - c.z).floor().to_int() + 1);
		lo_n = min(lo_n, (c.y - c.z).floor().to_int() - 1);
		hi_n = max(hi_n, (c.y - c.z).floor().to_int() + 1);
	}
	let out = new_path();
	for m in lo_m..=hi_m {
		for n in lo_n..=hi_n {
			let mi = m - m0;
			let ni = n - n0;
			if mi < 0 || ni < 0 || mi >= wm || ni >= wn { continue; }
			for side in 0..2 {
				let t = (mi * wn + ni) * 2 + side;
				if face[t] != pl.f || plane[t] != pl.p { continue; }
				let p0 = lattice(v, m, n);
				out.append(if side == 0 {
					new_polyline([p0, p0 + vec2(0.0, s), p0 + vec2(-0.8660254 * s, 0.5 * s)], #{ closed: true })
				} else {
					new_polyline([p0, p0 + vec2(0.8660254 * s, 0.5 * s), p0 + vec2(0.0, s)], #{ closed: true })
				});
			}
		}
	}
	if out.is_empty { out } else { out.union(new_path(), #{ fill_rule: "nonzero" }) }
}

// ---- sand ----

// The pen sand is drawn in: `brush` at `w`, pressing from lo to hi as
// `profile` has it. o: ink (sand()), warp (1.2).
fn sand_pen(brush, w, lo, hi, profile, o) {
	new_style(new_brush_style(o.ink ?? sand(), brush, w, #{ min_pressure: lo, max_pressure: hi, pressure_profile: profile, color_jitter: 0.05 }),
		new_handwriting_style(#{ stroke_warp: o.warp ?? 1.2, stroke_warp_length: 50.0 }))
}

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
	let lines = visible(v, zb, strands, 0.2);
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
	for (q, k) in visible_points(v, zb, gpts, 0.2) { dots.append(new_circle(q, 0.35 + 0.45 * chance::of(seed, k, 15))); }
	c.add(dots, sand_pen("Ink Pen", 0.45, 0.7, 0.9, "constant", #{ ink: ink, warp: 0.0 }));
	let cover = visible(v, zb, [core], 0.2);
	if !cover.is_empty { cover = cover.offset(w * v.s * 0.45 + 0.8, #{ caps: "round" }); }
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
fn turn(a, b, c) { (b.x - a.x) * (c.y - a.y) - (b.y - a.y) * (c.x - a.x) }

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
	let flat = [iso(v, apex)];
	for p in base { flat.push(iso(v, p)); }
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
	for (q, k) in visible_points(v, zb, dots, 0.08) { dp.append(new_circle(q, 0.35 + 0.45 * chance::of(seed, k, 24))); }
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
	c.add(visible(v, zb, slopes, 0.1), sand_pen("Ink Pen", 0.5, 0.3, 0.75, "taper", #{ ink: ink, warp: 0.6 }));
	let hidden = hiding(v, zb, samples, 0.1);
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
	visible(v, zb, strokes, 0.05)
}

// Dust hanging in the shaft `sh` (shaft), `n` motes of it where they
// show: a path of dots.
fn motes(v, zb, sh, n, seed) {
	let pts = [];
	for k in 0..n {
		let an = chance::of(seed, k, 41) * 6.2831853;
		let rr = sh.r * chance::of(seed, k, 42).sqrt() * 0.95;
		let a = sh.a + rr * an.cos();
		let b = sh.b + rr * an.sin();
		let c = sh.floor + (sh.top - sh.floor) * chance::of(seed, k, 43);
		pts.push(if sh.kind == 1 { vec3(c, a, b) } else if sh.kind == 2 { vec3(b, c, a) } else { vec3(a, b, c) });
	}
	let out = new_path();
	for (q, k) in visible_points(v, zb, pts, 0.0) { out.append(new_circle(q, 0.25 + 0.3 * chance::of(seed, k, 44))); }
	out
}

// ---- what watches ----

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
			spine.push(iso(v, on(pl, q.x, q.y)));
			let joint = 1.0 + 0.18 * ((f * 3.0 * 3.14159).sin()).abs();
			widths.push(w * v.s * (1.0 - 0.6 * f * f) * joint);
			if k == 5 || k == 10 { knuckles.push(iso(v, on(pl, q.x, q.y))); }
		}
		shape.append(new_tube(spine, widths, #{ caps: "round" }));
	}
	#{ shape: shape.copy().union(new_path(), #{ fill_rule: "nonzero" }), each: shape, knuckles: knuckles }
}

// Something pale in the dark, barely: `shape` (on the page) laid solid
// in `colour` (a grey a little lighter than the dark it's in), edged
// thinly in a darker one, the points `glints` (knuckles, an eye's wet)
// left bare. Cut what's under it back from it first:
// canvas.keep_bare(shape). As a canvas. o: edge ("#2e2822"), each (the
// shape's parts, edged one by one), rim (a colour: their edges lit in it,
// the light along a wet skin, instead).
fn pale(shape, colour, glints, o) {
	let c = new_canvas();
	if shape.is_empty { return c; }
	c.add(inks::solid(shape, 1.4), inks::fill(colour, 1.4));
	c.add(o.each ?? shape, new_style(new_brush_style(o.rim ?? o.edge ?? "#2e2822", "Ink Pen", if o.rim != () { 0.3 } else { 0.35 }, #{ min_pressure: 0.4, max_pressure: 0.74, pressure_profile: "taper", pressure_wander: 0.3 }), new_handwriting_style(#{ stroke_warp: 0.3, stroke_warp_length: 30.0 })));
	let lit = new_path();
	for q in glints { lit.append(new_circle(q, 0.8)); }
	if !lit.is_empty { c.keep_bare(lit); }
	c
}

// A wash of colour over the closed `region`: watercolour laid thin.
// o: ink (sand()), strength (0.3).
fn tint(region, o) {
	let c = new_canvas();
	if region.is_empty { return c; }
	let st = o.strength ?? 0.3;
	c.add(region.hatch(3.0, #{ angle: 0.4, fill_rule: "nonzero" }), new_style(new_brush_style(o.ink ?? sand(), "Smooth Watercolor", 6.0, #{ min_pressure: st * 0.8, max_pressure: st, pressure_profile: "constant" }), new_handwriting_style()));
	c
}
