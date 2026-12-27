// The Venom Physic: its pages, the physician's hand, headings and labels.
// import "lib/venom_first_book" as book;

import "lib/venom_first_kit" as kit;

fn wide() { 1200.0 }
fn tall() { 1600.0 }

// The physician's hand: a cursive, a little hurried.
fn hand(size) { hand_in(size, kit::ink()) }
fn hand_in(size, c) {
	#{
		style: new_style(new_brush_style(c, "Ink Pen", #{ brush_size: size * 0.030, min_pressure: 0.35, max_pressure: 0.82, pressure_wander: 0.2, pool: 0.2, ink_load: 0.12, redip_every: 60 }), new_handwriting_style(#{ glyph_rotation_jitter: 0.015, baseline_wander: size * 0.09 })),
		type: new_type_style(glyphset("ayan"), size, #{ joined: true }),
		paragraph: new_paragraph_style(#{ line_height: 1.28, line_start_jitter: size * 0.25 }),
	}
}
// The engraver's lettering, for what's named in a figure.
fn small(size) { small_in(size, kit::ink()) }
fn small_in(size, c) {
	#{
		style: new_style(new_brush_style(c, "Ink Pen", #{ brush_size: size * 0.027, min_pressure: 0.5, max_pressure: 0.8, pressure_profile: "constant" }), new_handwriting_style(#{ glyph_rotation_jitter: 0.01 })),
		type: new_type_style(glyphset("missal_italic"), size),
		paragraph: new_paragraph_style(#{ line_height: 1.25 }),
	}
}
fn black_letter(size, c) { text_style("blackletter", #{ size: size, color: c }) }

// Words onto c: a note `width` wide from `at` (its first line's start),
// giving where the next line would be; and one line about a middle.
fn note(c, words, at, width, settings) {
	let b = write_block(words, at, width, settings);
	c.add(b.canvas);
	b.bottom
}
fn centred(c, words, at, settings) { c.add(write_at(words, at, settings)); }

// A name for a part: a hairline from the part (`from`, a ring on it) through
// any bends to `to`, the words after it (or before, if it runs left).
fn name(c, words, from, to, o) {
	let o = #{ size: 21.0, color: kit::ink(), side: (), via: [], halo: false } + o;
	let way = [from] + o.via + [to];
	if o.halo {
		c.add(new_tube(new_polyline(way), 2.6).flood(#{ color: "rgba(238, 224, 186, 0.85)" }));
		c.add(new_circle(from, 4.4).flood(#{ color: "rgba(238, 224, 186, 0.95)" }));
	}
	c.add(new_polyline(way), kit::even(o.color, 0.42));
	c.add(new_circle(from, 2.1).flood(#{ color: o.color }));
	let side = if o.side == () { if to.x >= from.x { 1 } else { -1 } } else { o.side };
	let t = write_line(words, vec2(0, 0), small_in(o.size, o.color));
	let b = t.bounds();
	let x = if side == 1 { to.x + 7.0 - b.min.x } else { to.x - 7.0 - b.max.x };
	c.add(t.translate_by(vec2(x, to.y)));
}

// A plate's number, at its foot or wherever it's put.
fn plate(c, n, at) { centred(c, `Plate ${n}`, at, small(24.0)); }

// A ruled line that swells at its middle, a lozenge on it.
fn flourish(c, at, half, color) {
	for m in [1, -1] {
		c.add(new_line(at + vec2(m * half, 0), at + vec2(m * 10, 0)), kit::fine(color, 1.3));
	}
	c.add(new_polygon(at, 6.0, 4).flood(#{ color: color }));
}

// A page to draw on, aged; seed says how. o: gutter ("left"), stains (3).
fn sheet(name, n, o) {
	let o = #{ gutter: "left", stains: 3 } + o;
	let p = new_page(#{ name: name, size: vec2(wide(), tall()) });
	#{ page: p, seed: n, o: o }
}
fn bind(sheet, c) {
	let p = sheet.page;
	p.add(c);
	p.add(new_stains(#{ seed: sheet.seed, count: sheet.o.stains, size: 420, strength: 0.16, color: "#8a6f4c", rim: 0.7 }));
	p.add(new_gutter(#{ side: sheet.o.gutter, width: 130, depth: 0.32 }));
	p
}

// What a figure's measured by before it's drawn, in faint pencil: an axis,
// rings about `at`, and ticks along the axis.
fn construction(c, at, radii, top, foot) {
	let g = "#8d7759";
	c.add(new_line(vec2(at.x, top), vec2(at.x, foot)), kit::pencil(g, 1.5));
	for r in radii { c.add(new_circle(at, r * 1.0), kit::pencil(g, 1.3)); }
	let y = top;
	let k = 0;
	while y < foot {
		let l = if k % 5 == 0 { 9 } else { 4 };
		c.add(new_line(vec2(at.x - l, y), vec2(at.x + l, y)), kit::pencil(g, 1.3));
		y += 18.0;
		k += 1;
	}
}
