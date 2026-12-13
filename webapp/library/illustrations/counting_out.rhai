// counting_out: a ring of places, each a stone with a sign on it, as the
// counting_out lock lays a message out: the places numbered from 1
// clockwise, a pointer at the first, and an arrow inside the ring showing
// which way the count goes. One canvas, the ring's top-left corner at its
// origin.
//
// Draws ring (the signs round the ring, clockwise from the first place: a
// lock value of symbols or an array) with symbol_set's marks (unwired,
// letters, base 27), in the set's own styles or with restyle_set in
// glyph_style's pen; the stones, pointer and arrow in line_style's, the
// numbers in number_style (unwired, ink pens in line_ink, the numbers
// in plain, number_size high).

import "lib/symbol_rings" as rings;

fn options() {
	#{
		radius: 0.0, size: 0.0, numbers: true, number_size: 20.0, editor: "",
		restyle_set: false, glyph_ink: "#2b1d12", line_ink: "#2b1d12",
	}
}

fn inputs(o) {
	#{ ring: "Any", symbol_set: "SymbolSet", glyph_style: "TextStyle", line_style: "TextStyle", number_style: "TextStyle" }
}

fn fallbacks(o) {
	let hand = new_handwriting_style();
	#{
		symbol_set: symbol_set("letters"),
		glyph_style: #{ style: new_style(new_brush_style(o.glyph_ink, "Ink Pen", #{ brush_size: 2.2, min_pressure: 0.4, max_pressure: 0.8 }), hand) },
		line_style: #{ style: new_style(new_brush_style(o.line_ink, "Ink Pen", #{ brush_size: 1.4, min_pressure: 0.4, max_pressure: 0.8 }), hand) },
		number_style: #{
			style: new_style(new_brush_style(o.line_ink, "Ink Pen", #{ brush_size: 1.2, min_pressure: 0.5, max_pressure: 0.9, pressure_profile: "constant" }), hand),
			type: new_type_style(glyphset("plain"), o.number_size),
		},
	}
}

fn render(o, i) {
	let set = i.symbol_set;
	let signs = [];
	for k in 0..i.ring.len() { signs.push(i.ring[k]); }
	let n = signs.len();
	if n < 3 {
		throw `counting_out: a ring of 3 places or more, got ${n}`;
	}
	let size = if o.size > 0.0 { o.size } else { set.size };
	let radius = if o.radius > 0.0 { o.radius } else { (size * 1.9 * n / (2.0 * PI())).max(size * 2.2) };
	let settings = #{ type: #{ glyph_scale: size } };
	if o.restyle_set { settings.style = i.glyph_style.style; }
	let reach = radius + size * 0.75 + if o.numbers { o.number_size * 1.6 } else { 0.0 };
	let middle = vec2(reach, reach);
	let toward = |p| { let a = p * 2.0 * PI() / n - PI() / 2.0; vec2(a.cos(), a.sin()) };
	let c = new_canvas();
	let lines = new_path();
	for p in 0..n {
		let at = middle + toward.call(p) * radius;
		lines.append(new_circle(at, size * 0.62));
		let mark = write_at(set.text([signs[p]]), at, settings);
		if o.editor != "" { mark = mark.commit_to_editor(`${o.editor}_${p}`); }
		c.add(mark);
		if o.numbers {
			c.add(write_at(`${p + 1}`, middle + toward.call(p) * (radius + size * 0.62 + o.number_size), i.number_style));
		}
	}
	// The pointer at the first place, from inside the ring.
	let first = middle + toward.call(0) * (radius - size * 0.68);
	lines.append(new_line(middle + toward.call(0) * (radius - size * 1.5), first));
	lines.append(rings::arrowhead(first, toward.call(0), size * 0.25));
	// Which way the count goes: clockwise.
	let r = (radius - size * 1.6).max(size * 0.6);
	let start = -PI() / 2.0 + 0.5;
	let end = start + 1.6;
	let tip = middle + vec2(end.cos(), end.sin()) * r;
	lines.append(new_arc(middle, r, start, end));
	lines.append(rings::arrowhead(tip, vec2(-end.sin(), end.cos()), size * 0.25));
	c.add(lines, i.line_style.style);
	c
}

fn example() {
	#{ ring: [5, 8, 14, 5, 20, 9, 18, 20] }
}
