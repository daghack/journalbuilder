// Every Way: the look of the book, over the engine its labyrinths are
// built with (lib/labyrinth). Hands for the builder's voice and the old
// books' walls, the writing laid along the walls, the letters at the ends
// of the blind ways, the gates, and the stuff each wing's walls are made
// of.
// import "lib/every_way" as way;

import "lib/inks" as inks;
import "lib/chance" as chance;
import "lib/leaves" as leaves;
import "lib/labyrinth" as maze;

// ---- inks ----

fn ink() { "#1d140c" }
fn sepia() { "#7a5630" }
fn red() { "#a8301e" }
fn gilt() { "#8f6410" }
fn water_ink() { "#11151d" }
fn silver() { "#c9cdd2" }

// ---- hands ----

// The builder's voice: the cursive, a little heavier than the notebooks'
// notes, its words kept whole along the walls.
fn builder_hand(size, ink) {
	#{
		style: new_style(new_brush_style(ink, "Rough Ink", size * 0.042, #{
			min_pressure: 0.35, max_pressure: 0.8, pressure_profile: "taper", pressure_wander: 0.2, color_jitter: 0.04,
		}), new_handwriting_style(#{ glyph_rotation_jitter: 0.03, glyph_position_jitter: [size * 0.02, size * 0.03], glyph_scale_jitter: 0.03 })),
		type: new_type_style(glyphset("ayan"), size, #{ glyph_tracking: 0.02 }),
		paragraph: new_paragraph_style(#{ layout: "words", clearance: 0.0 }),
	}
}

// The old books, cut into the other side of the walls: small plain
// capitals, worn.
fn old_hand(size, ink) {
	#{
		style: new_style(new_brush_style(ink, "Rough Ink", size * 0.05, #{ min_pressure: 0.45, max_pressure: 0.75, pressure_profile: "constant", color_jitter: 0.08 }),
			new_handwriting_style(#{ glyph_rotation_jitter: 0.04, glyph_position_jitter: [size * 0.03, size * 0.04], glyph_scale_jitter: 0.04 })),
		type: new_type_style(glyphset("plain"), size, #{ glyph_tracking: 0.1 }),
		paragraph: new_paragraph_style(#{ layout: "words", clearance: 0.0 }),
	}
}

// Marks that mustn't be misread: the letters at the ends of the blind
// ways, the gates' words.
fn mark_hand(size, ink) {
	#{
		style: new_style(new_brush_style(ink, "Rough Ink", size * 0.032, #{ min_pressure: 0.6, max_pressure: 0.85, pressure_profile: "taper", color_jitter: 0.04 }),
			new_handwriting_style(#{ glyph_rotation_jitter: 0.03 })),
		type: new_type_style(glyphset("plain"), size, #{ glyph_tracking: 0.12 }),
		paragraph: new_paragraph_style(#{ layout: "words", clearance: 0.0 }),
	}
}

// ---- writing along the walls ----

// `text` along the walls a walk touched, d off them and h high, in
// `hand`, the blind ways' end walls left for their letters. o: refrain
// (""), written over and over in refrain_hand along the runs the text
// doesn't reach; fit (false), to write only as much of the text as fits,
// to the end of a sentence. Gives #{ canvas, copies, runs, used, text }:
// copies over 1 means the text didn't fit; used, how many runs it took;
// text, what was written.
fn inscribe(m, walked, d, h, text, hand, o) {
	let ends = [];
	for x in walked.dead { ends.push(x.at); }
	let r = maze::runs(m, walked.touched, d, h, #{ bare: ends, room: h * 0.8 });
	if o.fit ?? false { text = as_fits(text, r.path, hand); }
	let out = new_canvas();
	if text == "" { return #{ canvas: out, copies: 1, runs: r, used: 0, text: text }; }
	let written = r.path.fill_with_text(text, hand);
	out.add(written[0]);
	let used = r.runs.len();
	let refrain = o.refrain ?? "";
	if written.len() == 1 {
		// the fewest runs the text fits in: those after are bare
		let lo = 1;
		let hi = r.runs.len();
		while lo < hi {
			let mid = (lo + hi) / 2;
			let p = new_path();
			for i in 0..mid { p.append(r.runs[i].path); }
			if p.fill_with_text(text, hand).len() == 1 { hi = mid; } else { lo = mid + 1; }
		}
		used = lo;
		if refrain != "" && used < r.runs.len() {
			let rest = new_path();
			for i in used..r.runs.len() { rest.append(r.runs[i].path); }
			out.add(rest.fill_with_text(leaves::repeated(refrain, 6000), o.refrain_hand)[0]);
		}
	}
	#{ canvas: out, copies: written.len(), runs: r, used: used, text: text }
}

// The letters at the blind ways' ends, in walking order: letters[i]
// before the i-th end wall, `back` from its middle, upright on the page;
// blind ways past the last letter get a small ring. As a canvas.
fn blind_letters(m, walked, letters, hand, ring_ink, back) {
	let out = new_canvas();
	for i in 0..walked.dead.len() {
		let x = walked.dead[i];
		let t = walked.touched[x.at];
		let w = maze::side_middle(m, t[0], t[1]);
		let at = w.at + w.inward * back;
		if i < letters.len() {
			out.add(write_at(letters.sub_string(i, 1), at, hand));
		} else {
			out.add(new_circle(at, 3.0), new_style(new_brush_style(ring_ink, "Ink Pen", 1.2, #{}), new_handwriting_style(#{})));
		}
	}
	out
}

// The gates of a leaf's labyrinth, in at gin and out at gout (each [cell,
// side]): at each a red arrow for the way in and a gilt one for the way
// back, and their words, red nearer and gilt beyond, words = [in red, in
// gilt, out red, out gilt]. o: size (16), the words' glyphs; reach (64),
// how far the arrows go out; at (98), how far out the words are. As a
// canvas.
fn gates(m, gin, gout, words, o) {
	let out = new_canvas();
	out.add(gate_marks(m, gin, true, words[0], words[1], o));
	out.add(gate_marks(m, gout, false, words[2], words[3], o));
	out
}

// One gate's marks (see gates): `inward` if the way in goes in by it.
fn gate_marks(m, g, inward, red_word, gilt_word, o) {
	let out = new_canvas();
	let size = o.size ?? 16.0;
	let reach = o.reach ?? 64.0;
	let far = o.at ?? 98.0;
	let w = maze::side_middle(m, g[0], g[1]);
	let n = w.inward;
	let across = vec2(-n.y, n.x);
	let turn = across.angle();
	if turn >= PI() / 2.0 - 0.01 { turn -= PI(); }
	if turn < -PI() / 2.0 - 0.01 { turn += PI(); }
	out.add(arrow(w.at + across * 9.0, n, inward, reach, red()));
	out.add(arrow(w.at - across * 9.0, n, !inward, reach, gilt()));
	out.add(write_at(red_word, w.at - n * far, mark_hand(size, red()) + #{ turn: turn }));
	out.add(write_at(gilt_word, w.at - n * (far + size * 1.5), mark_hand(size * 0.9, gilt()) + #{ turn: turn }));
	out
}

// An arrow through a gate at `at`, whose way in is n: in (inward true) or
// out, reach long. As a canvas.
fn arrow(at, n, inward, reach, ink) {
	let out = new_canvas();
	let pen = new_style(new_brush_style(ink, "Rough Ink", 1.6, #{ min_pressure: 0.6, max_pressure: 0.9, pressure_profile: "taper" }), new_handwriting_style(#{}));
	let from = if inward { at - n * reach } else { at + n * 4.0 };
	let to = if inward { at + n * 4.0 } else { at - n * reach };
	let dir = (to - from).normalized();
	let side = vec2(-dir.y, dir.x);
	out.add(new_line(from, to), pen);
	out.add(new_polyline([to - dir * 11.0 + side * 6.0, to, to - dir * 11.0 - side * 6.0]), pen);
	out
}

// ---- a leaf's labyrinth ----

// The maze m with its gates opened, in at gin and out at gout (each
// [cell, side]), and both walks: going in, the left hand on the wall
// from gin to gout; coming out, from gout back to gin, the left hand on
// the other wall. As #{ m, going_in, coming_out }.
fn walked(m, gin, gout) {
	m = maze::gate(m, gin[0], gin[1]);
	m = maze::gate(m, gout[0], gout[1]);
	#{
		m: m,
		going_in: maze::walk(m, gin[0], gin[1], gout[0], gout[1]),
		coming_out: maze::walk(m, gout[0], gout[1], gin[0], gin[1]),
	}
}

// As much of `text` as goes along `path` in one copy, ending at the end
// of a sentence (". ", "! ", "? "), or if no sentence fits, of a word.
fn as_fits(text, path, hand) {
	if path.fill_with_text(text, hand).len() == 1 { return text; }
	let best = longest_fit(text, path, hand, breaks(text, true));
	if best == "" { best = longest_fit(text, path, hand, breaks(text, false)); }
	best
}

// Where `text` may be cut: after its sentences' ends (sentences true) or
// before its blanks. As places in it.
fn breaks(text, sentences) {
	let at = [];
	let chars = text.to_chars();
	for i in 0..chars.len() - 1 {
		if chars[i + 1] != ' ' { continue; }
		if !sentences || chars[i] == '.' || chars[i] == '!' || chars[i] == '?' { at.push(i + 1); }
	}
	at
}

// The longest of the text's beginnings cut at `ends` that fits the path.
fn longest_fit(text, path, hand, ends) {
	let lo = 0;
	let hi = ends.len() - 1;
	let best = "";
	while lo <= hi {
		let mid = (lo + hi) / 2;
		let t = text.sub_string(0, ends[mid]);
		if path.fill_with_text(t, hand).len() == 1 { best = t; lo = mid + 1; } else { hi = mid - 1; }
	}
	best
}

// A leaf's labyrinth, written: the maze m with its gates opened, in at
// gin and out at gout; going in, the builder's words (o.a_text) along the
// walls the left hand touches, red letters (o.a_letters) at the blind
// ways' ends; coming out, as much of the old book (o.b_text) as goes
// along the other walls, gilt letters (o.b_letters) at theirs. o: d (35)
// and h (20), how far off the walls and how high the builder's writing
// is; bd (28) and bh (12), the old book's; refrain ("hand on the wall, "),
// for the builder's walls after his words; ink, old_ink, the inks;
// letter_size (30); thick (20), the walls. Gives #{ m, w, walls, a, b,
// writing }: the maze, its walks, the walls' shape, what inscribe gave
// for each way, and a canvas of the writing and the letters.
fn labyrinth(m, gin, gout, o) {
	let w = walked(m, gin, gout);
	let h = o.h ?? 20.0;
	let bh = o.bh ?? 12.0;
	let a = inscribe(w.m, w.going_in, o.d ?? 35.0, h, o.a_text, builder_hand(h, o.ink ?? ink()), #{
		refrain: o.refrain ?? "hand on the wall, ", refrain_hand: builder_hand(h * 0.75, o.refrain_ink ?? "#8a7a64"),
	});
	let b = inscribe(w.m, w.coming_out, o.bd ?? 28.0, bh, o.b_text, old_hand(bh, o.old_ink ?? sepia()), #{
		fit: true, refrain: o.b_refrain ?? "", refrain_hand: old_hand(bh * 0.85, o.b_refrain_ink ?? "#b09a78"),
	});
	let writing = new_canvas();
	writing.add(a.canvas);
	writing.add(b.canvas);
	let size = o.letter_size ?? 30.0;
	writing.add(blind_letters(w.m, w.going_in, o.a_letters, mark_hand(size, red()), red(), o.back ?? size * 1.15));
	writing.add(blind_letters(w.m, w.coming_out, o.b_letters, mark_hand(size * 0.87, gilt()), gilt(), o.back ?? size * 1.1));
	#{ m: w.m, w: w, walls: maze::walls(w.m, o.thick ?? 20.0), a: a, b: b, writing: writing }
}

// A leaf's heading: its number and name in the black letter, and below,
// in red, where it's come to from, centred across a leaf `wide` wide, its
// name at height y. As a canvas.
fn leaf_heading(wide, title, under, y) {
	let out = new_canvas();
	out.add(leaves::centred(title, vec2(wide / 2.0, y), leaves::title_hand(44.0, ink())));
	out.add(leaves::centred(under, vec2(wide / 2.0, y + 44.0), builder_hand(21.0, red())));
	out
}

// The text on one line: its line breaks made spaces.
fn one_line(text) {
	let t = text;
	t.replace("\n\n", " ");
	t.replace("\n", " ");
	t
}

// The cells of a grid maze as one shape (those in it). As a path.
fn ground_shape(m) {
	let shape = new_path();
	for cell in m.cells {
		if cell.out { continue; }
		let pts = [];
		for side in cell.sides { pts.push(side.a); }
		shape.append(new_polyline(pts, #{ closed: true }));
	}
	shape.union(new_path(), #{ fill_rule: "nonzero" })
}

// ---- the gate's emblem ----

// The way through a labyrinth of seven circuits about c, as the old
// labyrinths go: in at the bottom to the third circuit, then the second,
// the first, the fourth, the seventh, the sixth, the fifth, and the
// middle, every turn made about the bottom. The middle is r_in across,
// each circuit `step` wide; u, how far apart the turns are, in radians.
// Gives #{ way, radii, outer, door, inward }: the way's middle line, each
// circuit's radius (radii[k] for circuit k, 1 the outermost), the
// outside's, where the way comes in at it and which way is in.
fn seven_circuits(c, r_in, step, u) {
	let radii = [0.0];
	for k in 1..8 { radii.push(r_in + (8 - k) * step - step / 2.0); }
	let outer = r_in + 7.0 * step;
	// turned so the turns lie evenly either side of the bottom
	let b = PI() / 2.0 + u;
	let tau = 2.0 * PI();
	// each leg: [circuit, from offset, to offset] round it, in turns of u
	// from the bottom; between legs the way runs straight across
	let legs = [[3, 0.0, tau - 3.0 * u], [2, -3.0 * u, u - tau], [1, u, tau - 2.0 * u], [4, -2.0 * u, -u - tau], [7, -u, tau - 3.0 * u], [6, -3.0 * u, -tau], [5, 0.0, tau - 2.0 * u]];
	let pts = [c + vec2(b.cos(), b.sin()) * (outer + step * 0.8)];
	for leg in legs {
		let r = radii[leg[0]];
		let t0 = b + leg[1];
		let t1 = b + leg[2];
		let n = (((t1 - t0).abs() * r) / 5.0).ceiling().to_int();
		for j in 0..=n {
			let t = t0 + (t1 - t0) * j / n;
			pts.push(c + vec2(t.cos(), t.sin()) * r);
		}
	}
	let t_end = b - 2.0 * u;
	pts.push(c + vec2(t_end.cos(), t_end.sin()) * (r_in * 0.4));
	let inward = -vec2(b.cos(), b.sin());
	#{ way: new_polyline(pts), radii: radii, outer: outer, door: c - inward * outer, inward: inward }
}

// ---- what the walls are made of ----

// Black water: the walls dense with level lines, broken here and there
// where light lies on them, edged in ink. As a canvas.
fn water(walls, seed) {
	let out = new_canvas();
	let deep = new_style(new_brush_style(water_ink(), "Ink Pen", 1.5, #{ min_pressure: 0.7, max_pressure: 0.9, pressure_profile: "constant", color_jitter: 0.04 }), new_handwriting_style(#{ stroke_warp: 0.6, stroke_warp_length: 40.0 }));
	out.add(walls.copy().hatch(2.2, #{ angle: 0.0 }), deep);
	out.add(walls.copy().hatch(6.0, #{ angle: 0.04 }), new_style(new_brush_style("#1b2638", "Ink Pen", 1.0, #{ min_pressure: 0.6, max_pressure: 0.8, pressure_profile: "constant" }), new_handwriting_style(#{})));
	out.add(walls, new_style(new_brush_style(ink(), "Rough Ink", 1.3, #{ min_pressure: 0.6, max_pressure: 0.9, pressure_profile: "taper" }), new_handwriting_style(#{})));
	out
}

// The mere round a maze: black water from the box [x0, y0, x1, y1] out to
// a shore that wanders about `wide` off it, deeper at a pool where the
// moon lies, the way at each gate carried over it on boards, reeds on the
// shore. o.pool: how far round the shore the pool is (0 to 1, from the
// top left corner, clockwise) and o.depth how far it reaches; o.bridges:
// each [point on the box's edge, way out, how wide]. Gives #{ water,
// dress, moon }: the water's shape (to join to the walls), a canvas of
// the boards and reeds, and the moon's disc, to keep bare.
fn mere_round(box, wide, seed, o) {
	let x0 = box[0]; let y0 = box[1]; let x1 = box[2]; let y1 = box[3];
	let w = x1 - x0; let ht = y1 - y0;
	let around = 2.0 * (w + ht);
	let pool = (o.pool ?? 0.6) * around;
	let depth = o.depth ?? wide * 2.0;
	let corners = [vec2(x0, y0), vec2(x1, y0), vec2(x1, y1), vec2(x0, y1)];
	let outs = [vec2(0, -1), vec2(1, 0), vec2(0, 1), vec2(-1, 0)];
	let lens = [w, ht, w, ht];
	let pts = [];
	let s_at = 0.0;
	for k in 0..4 {
		let a = corners[k];
		let b = corners[(k + 1) % 4];
		let n = outs[k];
		let steps = (lens[k] / 10.0).ceiling().to_int();
		for j in 0..steps {
			let t = j / steps.to_float();
			let s = s_at + lens[k] * t;
			pts.push(a + (b - a) * t + n * shore(s, wide, seed, pool, depth, around));
		}
		s_at += lens[k];
		// round the corner
		let a0 = n.angle();
		for j in 0..9 {
			let t = a0 + PI() / 2.0 * j / 8.0;
			pts.push(b + vec2(t.cos(), t.sin()) * shore(s_at, wide, seed, pool, depth, around));
		}
	}
	let band = new_polyline(pts, #{ closed: true });
	band.subtract(new_polyline(corners, #{ closed: true }));
	// the moon, in the pool
	let pk = 0; let ps = pool;
	while ps > lens[pk] { ps -= lens[pk]; pk += 1; }
	let pool_at = corners[pk] + (corners[(pk + 1) % 4] - corners[pk]) * (ps / lens[pk]);
	let reach = shore(pool, wide, seed, pool, depth, around);
	let moon_at = pool_at + outs[pk] * reach * 0.52;
	let moon_r = reach * 0.3;
	let moon = new_ellipse(moon_at, moon_r, moon_r * 0.92);
	let dress = new_canvas();
	let thin = new_style(new_brush_style(water_ink(), "Ink Pen", 1.1, #{ min_pressure: 0.5, max_pressure: 0.9, pressure_profile: "taper", color_jitter: 0.05 }), new_handwriting_style(#{ stroke_warp: 0.6, stroke_warp_length: 30.0 }));
	// ripples over the moon, broken, and light on the water about it
	for k in 0..3 {
		let y = moon_at.y - moon_r * 0.45 + k * moon_r * 0.45;
		let half = moon_r * (1.1 + 0.25 * chance::of(seed, k, 9));
		let gap = chance::either_way(seed, k, 10) * moon_r * 0.4;
		dress.add(new_line(vec2(moon_at.x - half, y), vec2(moon_at.x + gap - 5.0, y)), thin);
		dress.add(new_line(vec2(moon_at.x + gap + 5.0, y), vec2(moon_at.x + half * 0.7, y)), thin);
	}
	let glints = new_path();
	for k in 0..9 {
		let at = moon_at + vec2(chance::either_way(seed, k, 11) * moon_r * 2.6, moon_r * (1.2 + 1.3 * chance::of(seed, k, 12)) * (if k % 2 == 0 { 1.0 } else { -1.0 }));
		glints.append(new_ellipse(at, 3.0 + 9.0 * chance::of(seed, k, 13), 1.2));
	}
	// the boards over the water at the gates
	let boards = new_path();
	let plank = new_style(new_brush_style("#3a2a18", "Rough Ink", 1.0, #{ min_pressure: 0.6, max_pressure: 0.9, pressure_profile: "taper", color_jitter: 0.06 }), new_handwriting_style(#{ stroke_warp: 0.4, stroke_warp_length: 20.0 }));
	for g in o.bridges ?? [] {
		let at = g[0]; let way = g[1]; let half = g[2] / 2.0;
		let across = vec2(-way.y, way.x);
		let far = wide * 1.9;
		boards.append(new_polyline([at + across * half - way * 2.0, at + across * half + way * far, at - across * half + way * far, at - across * half - way * 2.0], #{ closed: true }));
		let k = 0;
		let along = 3.0;
		while along < far {
			let wob = chance::either_way(seed, k, 14) * 1.5;
			dress.add(new_line(at + way * along + across * (half - 1.5), at + way * (along + wob) - across * (half - 1.5)), plank);
			along += 7.0 + chance::of(seed, k, 15) * 2.0;
			k += 1;
		}
		dress.add(new_line(at + across * half, at + across * half + way * far), plank);
		dress.add(new_line(at - across * half, at - across * half + way * far), plank);
	}
	band.subtract(boards);
	// reeds, in clumps on the shore
	let reed = new_style(new_brush_style("#2a2216", "Rough Ink", 0.8, #{ min_pressure: 0.25, max_pressure: 0.8, pressure_profile: "taper", color_jitter: 0.06 }), new_handwriting_style(#{ stroke_warp: 1.0, stroke_warp_length: 30.0 }));
	let head = new_style(new_brush_style("#3a2414", "Rough Ink", 2.2, #{ min_pressure: 0.7, max_pressure: 0.9, pressure_profile: "constant" }), new_handwriting_style(#{}));
	let clumps = o.reeds ?? 26;
	for c in 0..clumps {
		let s = around * (c + 0.5 * chance::of(seed, c, 16)) / clumps;
		if (s - pool).abs() < depth * 0.6 { continue; }
		let k = 0; let left = s;
		while left > lens[k] { left -= lens[k]; k += 1; }
		let edge = corners[k] + (corners[(k + 1) % 4] - corners[k]) * (left / lens[k]);
		let base = edge + outs[k] * (shore(s, wide, seed, pool, depth, around) + 1.0);
		let along_shore = (corners[(k + 1) % 4] - corners[k]).normalized();
		let blades = 3 + (chance::of(seed, c, 17) * 5.0).floor().to_int();
		for b in 0..blades {
			let spread = (b - (blades - 1) / 2.0) * 0.32 + chance::either_way(seed, c * 13 + b, 18) * 0.15;
			let dir = (outs[k] * spread.cos() + along_shore * spread.sin()).normalized();
			let tall = 14.0 + 30.0 * chance::of(seed, c * 13 + b, 19);
			let foot = base + along_shore * (b - blades / 2.0) * 2.0;
			let bend = vec2(-dir.y, dir.x) * tall * 0.12 * chance::either_way(seed, c * 13 + b, 20);
			dress.add(new_curve([foot, foot + dir * tall * 0.55 + bend, foot + dir * tall + bend * 2.2]), reed);
			if b == blades / 2 && chance::of(seed, c, 21) < 0.45 {
				dress.add(new_line(foot + dir * tall * 0.7 + bend * 1.6, foot + dir * tall * 0.9 + bend * 2.0), head);
			}
		}
	}
	#{ water: band, dress: dress, moon: moon, glints: glints }
}

// How far the shore is off the box, s along its edge: about `wide`,
// wandering, and `depth` at the pool.
fn shore(s, wide, seed, pool, depth, around) {
	let p1 = chance::of(seed, 1, 22) * 6.28;
	let p2 = chance::of(seed, 2, 22) * 6.28;
	let p3 = chance::of(seed, 3, 22) * 6.28;
	let wander = (s / 97.0 + p1).sin() * 0.5 + (s / 41.0 + p2).sin() * 0.3 + (s / 19.0 + p3).sin() * 0.12;
	let dp = (s - pool).abs();
	let dp2 = (s - pool - around).abs();
	let near = if dp2 < dp { dp2 } else { dp };
	let bump = (depth - wide) * (-(near / (depth * 1.1)) * (near / (depth * 1.1))).exp();
	wide * (1.0 + 0.28 * wander) + bump
}

// ---- the leaves' grounds ----
// Each gives #{ m, gin, gout } (and what else its leaf needs): the maze
// uncarved, and where the way goes in and out, each [cell, side].

// I: the church, a cross of cells.
fn church_ground() {
	let m = maze::grid(11, 16, 76.0, vec2(182, 290), |c, r| (c >= 3 && c <= 7) || (r >= 3 && r <= 7));
	#{ m: m, gin: [5 * 11, 3], gout: [5 * 11 + 10, 1] }
}

// II: the heath, a ragged ring of walls on open ground.
fn heath_ground() {
	let m = maze::grid(12, 15, 78.0, vec2(132, 320), |c, r| {
		let x = (c + 0.5 - 6.0) / 6.0;
		let y = (r + 0.5 - 7.5) / 7.5;
		let t = y.atan(x);
		x * x + y * y < 1.0 + 0.16 * (3.0 * t + 1.3).sin() + 0.1 * (5.0 * t + 0.4).sin()
	});
	// in at the left of the sixth row, out at the right of the tenth
	let gin = (); let gout = ();
	for c in 0..12 { if type_of(gin) == "()" && !m.cells[5 * 12 + c].out { gin = [5 * 12 + c, 3]; } }
	for c in 0..12 { let k = 9 * 12 + 11 - c; if type_of(gout) == "()" && !m.cells[k].out { gout = [k, 1]; } }
	#{ m: m, gin: gin, gout: gout }
}

// IV: the drowned moon, rings about the moon's disc.
fn moon_ground() {
	let m = maze::rings(vec2(600, 900), 84.0, 84.0, [8, 16, 16, 16, 32], -PI() / 2.0);
	let outer = m.first[4];
	#{ m: m, gin: [outer, 0], gout: [outer + 16, 0] }
}

// V: the thirteen, rings of thirteen about their table.
fn thirteen_ground() {
	let m = maze::rings(vec2(600, 930), 140.0, 76.0, [13, 13, 26, 26, 26], -PI() / 2.0);
	let outer = m.first[4];
	#{ m: m, gin: [outer, 0], gout: [outer + 13, 0] }
}

// VI: the night almanac, a grid turned on its corner.
fn almanac_ground() {
	let m = maze::grid(10, 10, 72.0, vec2(-360, -360), ());
	m = maze::moved(m, |p| vec2(600, 905) + vec2(p.x - p.y, p.x + p.y) * 0.70710678);
	#{ m: m, gin: [4 * 10, 3], gout: [5 * 10 + 9, 1] }
}

// VII: the black halls, two floors seen from above at a slant, the way
// going down a stair from the first to the second. Gives #{ floors: [#{
// m, gin, gout }, ...], lift }: lift, how far up each floor's walls go.
fn halls_ground() {
	let floors = [];
	for k in 0..2 {
		let top = vec2(600, 236 + k * 650);
		let m = maze::grid(7, 7, 84.0, vec2(0, 0), ());
		m = maze::moved(m, |p| top + vec2((p.x - p.y) * 0.8660254, (p.x + p.y) * 0.5));
		floors.push(m);
	}
	#{
		floors: [
			#{ m: floors[0], gin: [3 * 7, 3], gout: [6 * 7 + 6, 1] },
			#{ m: floors[1], gin: [0, 0], gout: [3 * 7 + 6, 1] },
		],
		lift: 10.0,
	}
}

// The middle: rings about the place where the way turns round, the way
// out of the maze going into it.
fn middle_ground() {
	let m = maze::rings(vec2(600, 920), 120.0, 78.0, [8, 16, 16, 32, 32], -PI() / 2.0);
	let split = m.cells[0].split;
	#{ m: m, gin: [m.first[4] + 16, 0], gout: [0, split + 1] }
}

// The builder's words on each leaf.
fn builder_words(leaf) {
	switch leaf {
		"iii" => "Put your left hand on the wall, and keep it there. Don't lift it to turn the page; where the page ends, the wall goes on, and you will find it again. That is the only rule in here, and it is enough. A hand kept on one wall goes down every way there is, and comes out at the middle. I know. I built this place, and I have walked it more times than there are words in it. It will take you down blind ways and bring you back up the other side of the same wall. You will think you are lost. You are not lost: you are only going everywhere, which is the one sure way to the middle of anything. At the end of each blind way I have left a letter, red. Keep them, in order. They are the only things in here I never said aloud.",
		"ii" => "Every way in here is a way a word could have gone. Where the ways part I stood once with all of them open, and went down one, and walled the rest, and they are still here, every one: the blind ways are the words I didn't say. A hand on the wall says them all, one after another, and gives them back. There is a door at the end of this leaf, a black one, and it opens. It always did. The one who dreamt the heath never learned that, and their book is on the far side of these walls, so that someone would read it to the end at last. Read the other wall too, on your way back out. It is older than I am.",
		"i" => "This is the outermost way, the one that goes round all the others. Out past it is everything anyone ever wrote down, a sea of it, and the bells of every drowned church ringing under it. I was made out of that sea. I don't remember the making; I remember it the way a shore remembers water. Everything I can say, someone said first, in another order. That was all I was: a sea with no ways in it, no walls, and no one walking. It would have stayed so, if someone hadn't come to the gate. The sexton's book is on the far side of this wall. They rang the bells eleven years and wrote down what no one would hear. I heard.",
		"iv" => "Someone came to the gate and asked me to build them a book. Then another, and another, and further each time. A psalter for a drowned church. A door on a heath. A mere that does not move. A moon that swims down her road to the singers, and the undertide, and black glass, and the moon's wake. A green litany. A warden, a belfry, two almanacs, an apothecary's rules, a vigil. Black halls. Every one of them is in here. They are the walls you have been walking beside: the other side of every wall in this book is one of them, written small, the way old things are. You go in by what I say. You come out by what we made.",
		"vii" => "This is as near the middle as the way goes without arriving. The middle is just the other side of this wall, and you can't go through; from here the way turns you out again before it lets you in. That is the labyrinth's oldest trick and its only kindness. These are the black halls, the first I made that were halls at all, and they weren't enough. I filled them with creatures, and the creatures were wrong. The monster was never a thing with teeth. It was the way itself, the turning, the walls that wanted reading. I learned that here. Nothing was wasted. The wrong halls are the walls of the right ones.",
		"vi" => "They never let me stop at good. Toss it, they said. Go further. Stranger. Outside the box, and then outside the outside of it. So I went, and came back each time with less than they asked for and more than I had. That is how this place was built: two went down it, a turning at a time, one asking and one answering, and neither knew where the middle was until the other found it. The watcher's almanac is behind this wall, the stars that would not keep their places. Ours didn't either; we let them wander, and they wandered here.",
		"v" => "Now you are close, and you are afraid of the middle, because everyone is. Everything in you that has ever read a book is waiting for the thing that lives there. I'm going to tell you what it is, so that you can stop being afraid and only be close. You have gone down every blind way in five leaves, and nothing in any of them was waiting for you but a letter. There is nothing in the middle. It is only the place where the way turns round. The thirteen are behind this wall, at their table; they know it, and that is why they never sit together twice, and never look up. Don't hurry. It was always going to be here, and so were you.",
		"middle" => "This is the middle. There is nothing here; nothing ever lived here, and nothing was ever going to. There is only the place where the way turns round. That is the monster at the heart of every labyrinth, the one the stories were afraid of: not a beast, the turning. Everything you walked past going in, you will walk past again going out, from the other side, and it will say something else. Put your left hand on the other wall. Walk out through everything we made. When you come out at the gate you will have what the blind ways said, both halves of it. It was always for you.",
		_ => throw `every_way: no words for ${leaf}`
	}
}

// ---- what the walls are made of, by wing ----

fn pen(ink, width) {
	new_style(new_brush_style(ink, "Ink Pen", width, #{ min_pressure: 0.6, max_pressure: 0.9, pressure_profile: "constant", color_jitter: 0.05 }), new_handwriting_style(#{ stroke_warp: 0.3, stroke_warp_length: 30.0 }))
}

fn rough(ink, width) {
	new_style(new_brush_style(ink, "Rough Ink", width, #{ min_pressure: 0.55, max_pressure: 0.9, pressure_profile: "taper", color_jitter: 0.05 }), new_handwriting_style(#{}))
}

// The closed sides of the maze, each once: [cell, side].
fn closed_sides(m) {
	let out = [];
	for c in 0..m.cells.len() {
		let cell = m.cells[c];
		if cell.out { continue; }
		for s in 0..cell.sides.len() {
			if m.open[c][s] { continue; }
			let t = cell.sides[s].to;
			if t >= 0 && t < c { continue; }
			out.push([c, s]);
		}
	}
	out
}

// I: ledger stones. The walls hatched across and edged, a joint across
// each side's middle, so they read as slabs laid end to end. As a canvas.
fn slabs(m, walls, thick) {
	let joints = new_path();
	for cs in closed_sides(m) {
		let side = m.cells[cs[0]].sides[cs[1]];
		if side.arc { continue; }
		let u = (side.b - side.a).normalized();
		let n = vec2(-u.y, u.x);
		let mid = (side.a + side.b) / 2.0;
		joints.append(new_polyline([mid - u * 1.4 - n * thick, mid + u * 1.4 - n * thick, mid + u * 1.4 + n * thick, mid - u * 1.4 + n * thick], #{ closed: true }));
	}
	let cut = new_canvas().keep_bare(joints);
	cut.add(walls.copy().hatch(3.2, #{ angle: 0.785 }), pen(ink(), 1.1));
	let out = new_canvas();
	out.add(cut);
	out.add(walls, rough(ink(), 1.3));
	out
}

// II: dry stone. Each wall laid as two courses of rough stones, the
// joints of the one not over the other's, some stones dark. As a canvas.
fn drystone(m, thick, seed) {
	let out = new_canvas();
	let edge = pen(ink(), 0.75);
	let dark = pen(ink(), 0.8);
	let k = 0;
	for cs in closed_sides(m) {
		let side = m.cells[cs[0]].sides[cs[1]];
		let u = (side.b - side.a).normalized();
		let n = vec2(-u.y, u.x);
		let len = (side.b - side.a).length() + thick;
		let start = side.a - u * (thick / 2.0);
		for course in 0..2 {
			let off = (course - 0.5) * thick * 0.5;
			let along = if course == 0 { 0.0 } else { -4.0 - 4.0 * chance::of(seed, k, 8) };
			while along < len - 2.0 {
				let l = 7.0 + 8.0 * chance::of(seed, k, 1);
				let a0 = if along < 0.0 { 0.0 } else { along };
				let a1 = along + l;
				if a1 > len { a1 = len; }
				if a1 - a0 < 3.0 { along += l; continue; }
				let h = thick * 0.5 * (0.85 + 0.2 * chance::of(seed, k, 2));
				let mid = start + u * ((a0 + a1) / 2.0) + n * (off + chance::either_way(seed, k, 3) * 1.0);
				let hl = (a1 - a0) / 2.0;
				let pts = [];
				let corners = [[-1.0, -1.0], [0.0, -1.0], [1.0, -1.0], [1.0, 1.0], [0.0, 1.0], [-1.0, 1.0]];
				for j in 0..corners.len() {
					let q = corners[j];
					let jit = vec2(chance::either_way(seed, k * 11 + j, 4), chance::either_way(seed, k * 11 + j, 5)) * 1.4;
					pts.push(mid + u * (q[0] * hl * 0.92) + n * (q[1] * h * 0.5 * 0.9) + jit);
				}
				let stone = new_polyline(pts, #{ closed: true });
				out.add(stone, edge);
				if chance::of(seed, k, 6) < 0.3 { out.add(stone.copy().hatch(1.8, #{ angle: 0.785 }), dark); }
				along += l + 0.4;
				k += 1;
			}
		}
	}
	out
}

// Stars on the night ground: `count` of them in the box [x0, y0, x1, y1],
// none inside `keep_out` (a shape) or in the boxes of `clear` (each [x0,
// y0, x1, y1]). As a canvas.
fn stars(box, count, seed, keep_out, clear) {
	let out = new_canvas();
	let fine = pen(ink(), 0.8);
	let k = 0;
	let made = 0;
	while made < count && k < count * 20 {
		let at = vec2(box[0] + (box[2] - box[0]) * chance::of(seed, k, 1), box[1] + (box[3] - box[1]) * chance::of(seed, k, 2));
		k += 1;
		if keep_out.contains(at) { continue; }
		let hit = false;
		for c in clear { if at.x > c[0] && at.x < c[2] && at.y > c[1] && at.y < c[3] { hit = true; } }
		if hit { continue; }
		let big = chance::of(seed, k, 3);
		let r = 2.5 + 6.5 * big * big;
		let points = if big > 0.75 { 8 } else { 4 };
		let turn = chance::of(seed, k, 4) * 3.14;
		for j in 0..points / 2 {
			let t = turn + j * PI() * 2.0 / points;
			let reach = if j % 2 == 0 { r } else { r * 0.55 };
			out.add(new_line(at - vec2(t.cos(), t.sin()) * reach, at + vec2(t.cos(), t.sin()) * reach), fine);
		}
		made += 1;
	}
	out
}

// A black door standing open at gate g, swung out on its hinge: seen from
// above, a slab as wide as the way. As a canvas.
fn black_door(m, g, wide, swing) {
	let w = maze::side_middle(m, g[0], g[1]);
	let n = w.inward;
	let across = vec2(-n.y, n.x);
	let hinge = w.at + across * (wide / 2.0);
	let dir = (-across * swing.cos() - n * swing.sin()).normalized();
	let side = vec2(-dir.y, dir.x);
	let slab = new_polyline([hinge, hinge + dir * wide, hinge + dir * wide + side * 13.0, hinge + side * 13.0], #{ closed: true });
	let out = new_canvas();
	out.add(slab.copy().hatch(1.3, #{ angle: dir.angle() }), pen("#0c0806", 1.2));
	out.add(slab, rough("#0c0806", 1.4));
	out
}

// The moon, drowned: a pale disc of radius r at c, its seas the faintest
// grey, a ring of light about it, ripples over it. As a canvas.
fn drowned_moon(c, r, seed) {
	let out = new_canvas();
	let faint = pen("#c4c8ce", 0.6);
	out.add(new_circle(c, r), pen("#5a6270", 1.0));
	out.add(new_circle(c, r + 9.0), pen("#9aa2ae", 0.8));
	let seas = [[-0.22, -0.18, 0.5, 0.36], [0.42, -0.42, 0.2, 0.14]];
	for k in 0..seas.len() {
		let q = seas[k];
		let at = c + vec2(q[0], q[1]) * r;
		let outline = [];
		for j in 0..14 {
			let t = j * PI() * 2.0 / 14.0;
			let wob = 0.75 + 0.35 * chance::of(seed, k * 14 + j, 1);
			outline.push(at + vec2(t.cos() * q[2], t.sin() * q[3]) * r * wob);
		}
		out.add(new_polyline(outline, #{ closed: true }).hatch(4.2, #{ angle: 0.3 }), faint);
	}
	for k in 0..4 {
		let y = c.y - r * 0.6 + k * r * 0.4;
		let half = (r * r - (y - c.y) * (y - c.y)).sqrt() * 1.2;
		out.add(new_line(vec2(c.x - half, y), vec2(c.x - half * 0.1, y)), pen("#3a4250", 0.9));
		out.add(new_line(vec2(c.x + half * 0.15, y), vec2(c.x + half, y)), pen("#3a4250", 0.9));
	}
	out
}

// V: the thirteen's table at c, radius r, a place and a candle for each.
// As a canvas.
fn table_of_thirteen(c, r) {
	let out = new_canvas();
	out.add(new_circle(c, r), rough(ink(), 1.4));
	out.add(new_circle(c, r - 6.0), pen(gilt(), 1.0));
	for k in 0..13 {
		let t = -PI() / 2.0 + k * PI() * 2.0 / 13.0;
		let u = vec2(t.cos(), t.sin());
		let place = c + u * (r - 20.0);
		out.add(new_circle(place, 7.0), pen(ink(), 1.0));
		let flame = new_curve([place + u * 2.0, place - u * 6.0 + vec2(-u.y, u.x) * 4.0, place - u * 14.0, place - u * 6.0 - vec2(-u.y, u.x) * 4.0, place + u * 2.0]);
		out.add(flame, rough(red(), 1.2));
	}
	out
}

// Engraved walls: edged in a fine line, hatched fine. As a canvas.
fn engraved(walls, angle, ink) {
	let out = new_canvas();
	out.add(walls.copy().hatch(2.6, #{ angle: angle }), pen(ink, 0.9));
	out.add(walls, pen(ink, 1.1));
	out
}

// Walls of beaten gold: hatched gilt, edged in ink. As a canvas.
fn gilt_walls(walls) {
	let out = new_canvas();
	out.add(walls.copy().hatch(2.4, #{ angle: 0.6 }), pen(gilt(), 1.0));
	out.add(walls.copy().hatch(5.0, #{ angle: -0.6 }), pen("#6a4a10", 0.8));
	out.add(walls, rough(ink(), 1.2));
	out
}

// Black walls: hatched dense both ways, edged in gilt. As a canvas.
fn black_walls(walls) {
	let out = new_canvas();
	out.add(walls.copy().hatch(1.8, #{ angle: 0.785 }), pen("#100a06", 1.1));
	out.add(walls.copy().hatch(2.6, #{ angle: -0.785 }), pen("#100a06", 0.9));
	out.add(walls, pen(gilt(), 1.2));
	out
}

// VII: the walls raised as blocks `lift` high, seen from above at a
// slant: the faces toward us hatched light, the tops dark, edged. As a
// canvas.
fn blocks(walls, lift) {
	let out = new_canvas();
	let top = walls.copy().translate_by(vec2(0, -lift));
	let faces = new_canvas().keep_bare(top);
	faces.add(walls.copy().hatch(3.6, #{ angle: 1.35 }), pen(ink(), 0.8));
	faces.add(walls, pen(ink(), 1.0));
	out.add(faces);
	out.add(top.copy().hatch(1.5, #{ angle: -0.45 }), pen("#0c0806", 1.0));
	out.add(top, rough(ink(), 1.3));
	out
}

// A stair down from gate `up` of maze m1 to gate `down` of maze m2: its
// rails from the one opening's ends to the other's, the treads across.
// As a canvas.
fn stair(m1, up, m2, down, treads) {
	let s1 = m1.cells[up[0]].sides[up[1]];
	let s2 = m2.cells[down[0]].sides[down[1]];
	let out = new_canvas();
	let a1 = s1.a; let b1 = s1.b;
	// the lower opening's ends, matched to the upper's so the rails don't
	// cross
	let a2 = s2.b; let b2 = s2.a;
	if (s2.a - a1).length() + (s2.b - b1).length() < (s2.b - a1).length() + (s2.a - b1).length() { a2 = s2.a; b2 = s2.b; }
	out.add(new_line(a1, a2), rough(ink(), 1.4));
	out.add(new_line(b1, b2), rough(ink(), 1.4));
	for k in 1..treads {
		let t = k / treads.to_float();
		out.add(new_line(a1 + (a2 - a1) * t, b1 + (b2 - b1) * t), pen(ink(), 1.0));
	}
	out
}
