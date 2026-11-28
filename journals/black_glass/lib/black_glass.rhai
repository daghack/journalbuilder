// Black Glass's look: a winter notebook, its leaves gone grey with damp and
// tide-lined by the thaw, written in a blue-black ink in her cursive, and
// in the night in another, backwards, in a teal like lake water. Its
// drawings are nocturnes in ink: black ice laid in level lines so close
// they close up, its cracks and frozen bubbles and frost and snow left as
// bare paper; the moon and whatever it lights bare paper too. One red,
// kept for what she meant to be found: a pair of mittens, a garnet, a seal.

import "lib/inks" as inks;
import "lib/shapes" as shapes;
import "lib/leaves" as leaves;
import "lib/engraving" as engraving;
import "lib/chance" as chance;

fn ink() { "#0e141c" }
fn night() { "#0a111d" }
fn deep() { "#172846" }
fn glacier() { "#1c5560" }
fn ghost_ink() { "#2a6b70" }
fn shadow() { "#6d8698" }
fn red() { "#8e1b16" }
fn ABC() { "ABCDEFGHIJKLMNOPQRSTUVWXYZ" }

// A radial gradient from `centre` out `reach`, colours nearest first.
fn glow(colours, centre, reach) { new_gradient(colours, #{ center: centre, radius: reach }) }
// The ice's own dark about a light: glacier teal close in, through indigo,
// to the night.
fn ice_glow(centre, reach) { glow([[0.0, glacier()], [0.4, deep()], [1.0, night()]], centre, reach) }

// ---- the leaf ----

fn leaf(name, seed) { leaf(name, seed, #{}) }
fn leaf(name, seed, o) {
	leaves::leaf(name, seed, #{
		ink: ink(), stains: 2, tea: [64, 84, 98], stain_size: [150, 110], stain_strength: [0.07, 0.06],
		fox: [84, 92, 100], foxing: 70, foxing_margin: 34, tide: 2, tide_ink: "rgba(56, 82, 98, 0.13)",
		burn: 0.22, char: "#2b3339", brown: "rgba(64, 78, 88, 0.28)", brown_width: 14.0, rim: "#39464d",
	} + o)
}
fn page(leaf) { leaves::bind(leaf, "") }

// ---- shapes ----

fn rect(x0, y0, x1, y1) { shapes::closed([vec2(x0, y0), vec2(x1, y0), vec2(x1, y1), vec2(x0, y1)]) }
fn hexagon_points(c, r, turn) {
	let pts = [];
	for k in 0..6 { pts.push(c + shapes::polar(turn + k * PI() / 3.0) * r); }
	pts
}
fn hexagon(c, r, turn) { shapes::closed(hexagon_points(c, r, turn)) }

// ---- the hands ----

// Hers: the cursive, in blue-black, a steady small pen.
fn her_hand(size) {
	#{
		style: new_style(new_brush_style(ink(), "Rough Ink", size * 0.032, #{
			min_pressure: 0.4, max_pressure: 0.74, pressure_profile: "taper", pressure_wander: 0.15, color_jitter: 0.04, ink_load: 0.28, redip_every: 70,
		}), new_handwriting_style(#{ glyph_rotation_jitter: 0.025, glyph_position_jitter: [size * 0.015, size * 0.025], glyph_scale_jitter: 0.03, baseline_wander: size * 0.08 })),
		type: new_type_style(glyphset("ayan"), size, #{ glyph_tracking: 0.0 }),
		paragraph: new_paragraph_style(#{ line_height: 1.32, line_start_jitter: size * 0.12, line_gap_jitter: size * 0.05 }),
	}
}
// The other hand: the same cursive, looser and wetter, in lake-water teal.
fn ghost_hand(size) {
	#{
		style: new_style(new_brush_style(ghost_ink(), "Ink Pen", size * 0.05, #{
			min_pressure: 0.3, max_pressure: 0.85, pressure_profile: "taper", pressure_wander: 0.35, color_jitter: 0.08,
		}), new_handwriting_style(#{ glyph_rotation_jitter: 0.05, glyph_position_jitter: [size * 0.03, size * 0.04], glyph_scale_jitter: 0.06, baseline_wander: size * 0.14 })),
		type: new_type_style(glyphset("ayan"), size, #{ glyph_tracking: 0.04 }),
		paragraph: new_paragraph_style(#{ line_height: 1.3, line_start_jitter: size * 0.3 }),
	}
}
// Labels and figures: plain, small, steady.
fn label_hand(size) { leaves::figures_hand(size, ink()) }
fn label_hand_in(size, colour) { leaves::figures_hand(size, colour) }
// A child's: plain capitals, big and wandering, in faded pencil-brown.
fn child_hand(size) {
	#{
		style: new_style(new_brush_style("#4a4038", "Rough Ink", size * 0.045, #{ min_pressure: 0.4, max_pressure: 0.7, pressure_profile: "constant", color_jitter: 0.06 }),
			new_handwriting_style(#{ glyph_rotation_jitter: 0.09, glyph_position_jitter: [size * 0.05, size * 0.08], glyph_scale_jitter: 0.12, baseline_wander: size * 0.2 })),
		type: new_type_style(glyphset("plain"), size, #{ glyph_tracking: 0.12 }),
		paragraph: new_paragraph_style(#{ line_height: 1.35, line_start_jitter: size * 0.3 }),
	}
}
// Aurel's: the cursive, bigger and slanted, a quill in brown-black.
fn aurel_hand(size) {
	let set = glyphset("ayan", #{ skew: 0.22 });
	#{
		style: new_style(new_brush_style("#2a1d16", "Iron Gall Quill", size * 0.072, #{
			min_pressure: 0.5, max_pressure: 0.92, pressure_profile: "taper", pressure_wander: 0.15, color_jitter: 0.05, ink_load: 0.25, redip_every: 90,
		}), new_handwriting_style(#{ glyph_rotation_jitter: 0.02, glyph_position_jitter: [size * 0.02, size * 0.03], glyph_scale_jitter: 0.04, baseline_wander: size * 0.1 })),
		type: new_type_style(set, size, #{ glyph_tracking: 0.02 }),
		paragraph: new_paragraph_style(#{ line_height: 1.36, line_start_jitter: size * 0.1 }),
	}
}

// A block of her cursive from `at`, `width` wide, `size` high. Gives the
// canvas.
fn note(text, at, width, size) { write_block(text, at, width, her_hand(size)).canvas }

// The other hand's words, backwards: written as she'd write them, then
// turned over left to right, so they read in a glass. Its top left at
// `at`, tilted `turn`. Gives the canvas.
fn backwards(text, at, width, size, turn) { backwards_in(text, at, width, turn, ghost_hand(size)) }
fn backwards_in(text, at, width, turn, hand) {
	let c = write_block(text, vec2(0, 0), width, hand).canvas;
	c.scale_by(vec2(-1, 1));
	let b = c.bounds();
	c.translate_by(at - b.min);
	if turn != 0.0 { c.rotate_around(at, turn); }
	c
}

// Words scratched into the ice, as a skate's edge would: `text` in plain
// letters `size` high, centred on `at`, turned `turn`, each stroke a sliver
// `w` wide. Gives the holes, to leave bare in a dark.
fn scratched(text, at, size, w, turn) {
	let set = glyphset("plain");
	let strokes = [];
	let x = 0.0;
	for g in set.glyphs(text) {
		if g.is_blank { x += size * 0.42; continue; }
		g.scale = size;
		let p = g.path();
		let b = p.bounds();
		p.translate_by(vec2(x - b.min.x, 0));
		strokes.push(p);
		x += (b.max.x - b.min.x) + size * 0.16;
	}
	let out = new_path();
	for p in strokes { out.append(p); }
	let b = out.bounds();
	let holes = new_path();
	for s in out.subpaths() {
		let sb = s.bounds();
		let n = max(3, ((sb.max.x - sb.min.x + sb.max.y - sb.min.y) / 2.5).to_int());
		let pts = [];
		for q in s.points_along(n) { pts.push(q.position); }
		holes.append(shapes::sliver(pts, w));
	}
	holes.translate_by(at - (b.min + b.max) / 2.0);
	if turn != 0.0 { holes.rotate_around(at, turn); }
	holes
}

// The night's heading at the top of the leaf: which night, in her hand;
// the moon's phase drawn small; where the ice-moon lay.
fn heading(leaf, title, phase, aside) {
	let c = new_canvas();
	c.add(write_line(title, vec2(110, 112), her_hand(40.0)));
	let at = vec2(1050, 98);
	let m = art::moon(at, 22.0, phase);
	c.add(inks::moon(m, ink(), 1.1, #{ gap: 2.4 }));
	let w = write_line(aside, vec2(0, 0), her_hand(24.0));
	let b = w.bounds();
	w.translate_by(vec2(1012 - b.max.x, 154));
	c.add(w);
	c.add(new_line(vec2(110, 176), vec2(1090, 176)), inks::fine(ink(), 0.8));
	leaf.figures.add(c);
	c
}

// ---- the snow letters ----

// A snow letter's three parts, three kinds of each, in the order of the
// alphabet: its heart (an open ring, a plate, a star of bare arms), its
// arms (one, two or three pairs of side branches) and its hands (points,
// plates, forks). The full stop is the last of the 27.
fn snow_parts(ch) {
	let n = if ch == '.' { 26 } else { ABC().index_of(ch) };
	[n / 9, (n / 3) % 3, n % 3]
}

// A snow letter at `c`, its arms `r` long, turned `turn`: #{ segs, plates },
// the lines it's drawn in as [from, to] pairs, the plates as point lists.
fn flake(ch, c, r, turn) {
	let parts = snow_parts(ch);
	let heart = parts[0];
	let pairs = parts[1] + 1;
	let hands = parts[2];
	let segs = [];
	let plates = [];
	let core = if heart == 0 { r * 0.22 } else if heart == 1 { r * 0.25 } else { 0.0 };
	if heart == 0 {
		let h = hexagon_points(c, core, turn);
		for k in 0..6 { segs.push([h[k], h[(k + 1) % 6]]); }
	}
	if heart == 1 { plates.push(hexagon_points(c, core, turn)); }
	let reach = if hands == 0 { r } else { r * 0.8 };
	for k in 0..6 {
		let a = turn + k * PI() / 3.0;
		let d = shapes::polar(a);
		let s = vec2(-d.y, d.x);
		let p0 = c + d * core;
		let p1 = c + d * reach;
		segs.push([p0, p1]);
		let from = if heart == 2 { 0.24 } else { core / r + 0.1 };
		for j in 0..pairs {
			let t = from + (reach / r - 0.12 - from) * j / max(pairs - 1, 1).to_float();
			let t = if pairs == 1 { (from + reach / r - 0.12) / 2.0 } else { t };
			let at = c + d * (r * t);
			let len = r * (0.36 - 0.07 * j);
			for side in [-1.0, 1.0] { segs.push([at, at + (d * 0.5 + s * (0.866 * side)) * len]); }
		}
		if hands == 1 { plates.push(hexagon_points(c + d * (r * 0.92), r * 0.13, turn)); }
		if hands == 2 {
			for side in [-1.0, 1.0] { segs.push([p1, p1 + (d * 0.866 + s * (0.5 * side)) * (r * 0.26)]); }
		}
	}
	#{ segs: segs, plates: plates }
}

// A snow letter drawn in ink on paper (a child's copy): its lines `w` wide.
fn flake_ink(f, colour, w) {
	let c = new_canvas();
	let lines = new_path();
	for s in f.segs { lines.append(new_line(s[0], s[1])); }
	c.add(lines, new_style(new_brush_style(colour, "Ink Pen", w, #{ min_pressure: 0.55, max_pressure: 0.8, pressure_profile: "constant", color_jitter: 0.04 }), inks::hand(1, 0.0, w * 0.6)));
	for p in f.plates { c.add(shapes::closed(p), new_style(new_brush_style(colour, "Ink Pen", w, #{ min_pressure: 0.6, max_pressure: 0.8, pressure_profile: "constant" }), inks::hand(1, 0.0, 0.0))); c.add(inks::solid(shapes::closed(p), 1.2), inks::fill(colour, 1.2)); }
	c
}

// A snow letter as bare paper in a dark: slivers `w` wide and its plates,
// a path of holes.
fn flake_holes(f, w) {
	let holes = new_path();
	for s in f.segs { holes.append(shapes::sliver([s[0], (s[0] + s[1]) / 2.0, s[1]], w)); }
	for p in f.plates { holes.append(shapes::closed(p)); }
	holes
}

// Where a line of snow letters falls: `text` from `start`, each letter
// `step` on (a vec) with a little drift, a word's gap one step and a
// half. Gives [[ch, centre, turn], ...] for the letters (spaces skipped).
fn snow_line(text, start, step, seed) {
	let out = [];
	let p = start;
	let k = 0;
	for ch in text.chars() {
		if ch == ' ' { p += step * 0.6; continue; }
		let drift = vec2(chance::either_way(seed, k, 1) * step.y * 0.18, chance::either_way(seed, k, 2) * step.x * 0.12);
		out.push([ch, p + drift, chance::of(seed, k, 3) * 0.5]);
		p += step;
		k += 1;
	}
	out
}

// ---- her breath, frozen: Braille ----

fn braille_dots(ch) {
	let table = ["1", "12", "14", "145", "15", "124", "1245", "125", "24", "245", "13", "123", "134", "1345", "135", "1234", "12345", "1235", "234", "2345", "136", "1236", "2456", "1346", "13456", "1356"];
	let dots = [];
	for d in table[ABC().index_of(ch)].chars() { dots.push(d.to_string().parse_int()); }
	dots
}
// The word's cells stacked from `base` upward (the first nearest her
// mouth), dots `pitch` apart, cells `gap` apart: #{ dots: [[centre, r]],
// cells: [[ch, centre]] }.
fn braille_column(word, base, pitch, gap, seed) {
	let dots = [];
	let cells = [];
	for (ch, k) in word.chars() {
		let top = base - vec2(0, gap * (k + 1));
		cells.push([ch, top + vec2(pitch * 0.5, pitch)]);
		for d in braille_dots(ch) {
			let col = if d <= 3 { 0 } else { 1 };
			let row = (d - 1) % 3;
			let at = top + vec2(col * pitch, row * pitch) + vec2(chance::either_way(seed, k * 7 + d, 1), chance::either_way(seed, k * 7 + d, 2)) * (pitch * 0.06);
			dots.push([at, pitch * (0.3 + 0.05 * chance::of(seed, k * 7 + d, 3))]);
		}
	}
	#{ dots: dots, cells: cells }
}

// ---- ice ----

// Black ice across `region`: dead-level lines `gap` apart, so close they
// close up, in `colour` (a gradient about a light, say), with `holes` left
// bare. Gives the path, drawn into c.
fn black_ice(c, region, holes, colour, o) {
	let gap = o.gap ?? 2.3;
	let lines = region.hatch(gap, #{ angle: [o.angle ?? 0.0], roughness: gap * 0.12 });
	if !holes.is_empty { lines.erase_inside(holes, #{ fill_rule: "nonzero" }); }
	c.add(lines, new_style(new_brush_style(colour, "Rough Ink", gap / (o.weight ?? 2.0), #{ min_pressure: 0.78, max_pressure: 0.95, pressure_profile: "constant", color_jitter: 0.03 }), new_handwriting_style()));
	lines
}

// Cracks in ice from `from`: `n` jagged runs, each `len` long or so, going
// off in all directions, branching; as slivers to leave bare. Gives the
// path.
fn cracks(from, n, len, seed) { cracks(from, n, len, seed, 0.0, 2.0 * PI()) }
fn cracks(from, n, len, seed, a0, spread) {
	let out = new_path();
	for k in 0..n {
		let a = a0 + spread * (k + 0.5 * chance::of(seed, k, 1)) / n;
		let p = from;
		let pts = [p];
		let steps = 5 + (4.0 * chance::of(seed, k, 2)).to_int();
		for j in 0..steps {
			a += 0.5 * chance::either_way(seed, k * 31 + j, 3);
			p += shapes::polar(a) * (len / steps * (0.6 + 0.8 * chance::of(seed, k * 31 + j, 4)));
			pts.push(p);
			if chance::of(seed, k * 31 + j, 5) > 0.72 {
				let b = a + 0.9 * chance::either_way(seed, k * 31 + j, 6);
				let q = p + shapes::polar(b) * (len * 0.25 * (0.5 + chance::of(seed, k * 31 + j, 7)));
				out.append(shapes::sliver([p, (p + q) / 2.0, q], 1.4));
			}
		}
		for j in 0..pts.len() - 1 { out.append(shapes::sliver([pts[j], (pts[j] + pts[j + 1]) / 2.0, pts[j + 1]], 2.2 - 1.2 * j / pts.len())); }
	}
	out
}

// Bubbles frozen in the ice: `count` small rounds inside `area`, clear of
// `avoid`, picked by seed. Gives the path, holes.
fn bubbles(area, avoid, count, r, seed) {
	let b = area.bounds();
	let out = new_path();
	let k = 0;
	let tries = 0;
	while k < count && tries < count * 10 {
		tries += 1;
		let p = vec2(b.min.x + (b.max.x - b.min.x) * chance::of(seed, tries, 1), b.min.y + (b.max.y - b.min.y) * chance::of(seed, tries, 2));
		let dot = new_circle(p, 1.0);
		if dot.copy().erase_outside(area, #{ fill_rule: "nonzero" }).is_empty { continue; }
		if !avoid.is_empty && dot.copy().erase_inside(avoid, #{ fill_rule: "nonzero" }).is_empty { continue; }
		let rr = r * (0.4 + 0.9 * chance::of(seed, tries, 3));
		out.append(shapes::closed(shapes::ellipse_points(p, rr, rr * 0.8, 10)));
		k += 1;
	}
	out
}

// A skater's track along `route`: the blades' strokes, one foot then the
// other, each a long arc swung out `reach` to its side and back, a stride
// `stride` long; as slivers `w` wide, to leave bare (blades scratch black
// ice white). Gives the path.
fn skate_track(route, stride, reach, w, seed) {
	let len = 0.0;
	for j in 0..route.len() - 1 { len += (route[j + 1] - route[j]).length(); }
	let n = max(8, (len / 3.0).to_int());
	let at = new_polyline(route).points_along(n);
	let per = max(3, (stride / (len / n)).to_int());
	let holes = new_path();
	let start = 0;
	let k = 0;
	while start + 3 < n {
		let side = if k % 2 == 0 { 1.0 } else { -1.0 };
		let span = (per * 1.4).to_int();
		let pts = [];
		for j in 0..=span {
			let i = start + j;
			if i >= n { break; }
			let u = j / span.to_float();
			let a = at[i].angle;
			let normal = vec2(-a.sin(), a.cos());
			pts.push(at[i].position + normal * (side * reach * (0.2 + 0.8 * (PI() * u).sin() + 0.12 * chance::either_way(seed, k, 1))));
		}
		if pts.len() >= 3 { holes.append(shapes::sliver(pts, w * (0.85 + 0.3 * chance::of(seed, k, 2)))); }
		start += per;
		k += 1;
	}
	holes
}

// ---- frost ----

// A frost fern growing from `root` along angle `a`, `len` long, branching
// `depth` times: slivers to leave bare on a dark pane. Gives the path.
fn frost(root, a, len, depth, seed) { frost_w(root, a, len, depth, seed, 1.0) }
// The same, its slivers `w` times as wide: for frost in the heaviest darks.
fn frost_w(root, a, len, depth, seed, w) {
	let out = new_path();
	let pts = [root];
	let p = root;
	let n = 7;
	for j in 0..n {
		a += 0.16 * chance::either_way(seed, j, 1);
		p += shapes::polar(a) * (len / n);
		pts.push(p);
	}
	for j in 0..n { out.append(shapes::sliver([pts[j], (pts[j] + pts[j + 1]) / 2.0, pts[j + 1]], w * (1.0 + 1.6 * depth * (1.0 - j / n.to_float()) / 3.0))); }
	if depth > 0 {
		for j in 1..n {
			let t = j / n.to_float();
			let sub = len * 0.5 * (1.0 - t * 0.8);
			for side in [-1.0, 1.0] {
				if chance::of(seed, j * 3 + side.to_int() + 9, 2) < 0.12 { continue; }
				out.append(frost_w(pts[j], a + side * (0.9 + 0.25 * chance::of(seed, j, 3)), sub, depth - 1, seed * 7 + j * 13 + side.to_int() + 5, w));
			}
		}
	}
	out
}

// ---- the frost fern: a Huffman code as a frost, every fork two ways ----

// The code's tree grown as a frost fern rightward from `root` (its x, and
// the middle of its leaves' height): each
// branch a step `dx` further across, its leaves spread `dy` apart down
// the fern in order, so no two branches cross, and at every fork the
// falling branch (digit 0, the falling cry) goes down and the rising one
// (digit 1) up. Gives #{ branches: [[from, to, depth]], tips: [[at,
// letter]] }.
fn fern(code, root, dx, dy) {
	let nodes = code.nodes;
	let kids = [];
	for i in 0..nodes.len() { kids.push([-1, -1]); }
	for (n, i) in nodes { if n.parent != () { kids[n.parent][n.digit] = i; } }
	// the leaves from the top down: rising sides first
	let order = [];
	let stack = [0];
	while stack.len() > 0 {
		let i = stack.pop();
		if nodes[i].symbol != () { order.push(i); continue; }
		stack.push(kids[i][0]);
		stack.push(kids[i][1]);
	}
	let y = [];
	let depth = [];
	for i in 0..nodes.len() { y.push(0.0); depth.push(0); }
	for i in 1..nodes.len() { depth[i] = depth[nodes[i].parent] + 1; }
	let top = root.y - dy * (order.len() - 1) / 2.0;
	for (i, k) in order { y[i] = top + dy * k; }
	let i = nodes.len() - 1;
	while i >= 0 {
		if nodes[i].symbol == () { y[i] = (y[kids[i][0]] + y[kids[i][1]]) / 2.0; }
		i -= 1;
	}
	let pos = [];
	for i in 0..nodes.len() { pos.push(vec2(root.x + dx * depth[i], y[i])); }
	let branches = [];
	let tips = [];
	for i in 1..nodes.len() { branches.push([pos[nodes[i].parent], pos[i], depth[i]]); }
	for i in order { tips.push([pos[i], ABC().sub_string(nodes[i].symbol, 1)]); }
	#{ branches: branches, tips: tips }
}

// The darks about a light: `region` in level lines `gap` apart, with
// `holes` bare, drawn in bands out from `centre` (ellipses of radii, their
// height `squash` of their width), the pen heavier band by band (widths,
// one more than radii, thinnest first) so the dark closes up away from
// the light. Draws into c.
fn dark_about(c, region, holes, centre, squash, radii, widths, colour, gap) { dark_about(c, region, holes, centre, squash, radii, widths, colour, gap, 0.0) }
// The same in lines at `angle` (PI() / 2.0 for upright grain).
fn dark_about(c, region, holes, centre, squash, radii, widths, colour, gap, angle) {
	let base = region.hatch(gap, #{ angle: [angle], roughness: gap * 0.12 });
	if !holes.is_empty { base.erase_inside(holes, #{ fill_rule: "nonzero" }); }
	for k in 0..=radii.len() {
		let lines = base.copy();
		if k < radii.len() { lines.erase_outside(shapes::closed(shapes::ellipse_points(centre, radii[k], radii[k] * squash, 72)), #{ fill_rule: "nonzero" }); }
		if k > 0 { lines.erase_inside(shapes::closed(shapes::ellipse_points(centre, radii[k - 1], radii[k - 1] * squash, 72)), #{ fill_rule: "nonzero" }); }
		if lines.is_empty { continue; }
		c.add(lines, new_style(new_brush_style(colour, "Rough Ink", widths[k], #{ min_pressure: 0.78, max_pressure: 0.95, pressure_profile: "constant", color_jitter: 0.03 }), new_handwriting_style()));
	}
}
