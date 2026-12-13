// seal_turnings: a seal of signs and the words that turn and flip it
// (seal_turnings's): the seal a ring with its signs round it, sign 0 at
// the top under a pointer and the rest clockwise, and under it each word
// as marks, a curved arrow for a turn clockwise (r) and a mirror for a
// flip (f), per_row words to a row. One canvas, its corner at the seal's.
//
// The signs are symbol_set's (unwired, seven_signs), signs of them (all
// of the set's, with 0) round a rim radius from the middle (big enough
// for them, with 0), size across (the set's own unless given), in the
// set's own styles or with restyle_set in glyph_style's pen; the ring,
// the pointer and the marks, mark across, are line_style's (unwired, ink
// pens in glyph_ink and line_ink). The words are gap apart, their marks
// mark_gap apart, the rows row_gap apart.

import "lib/symbol_rings" as rings;

fn options() {
	#{
		signs: 0, radius: 0.0, size: 0.0, mark: 30.0, mark_gap: 8.0, gap: 40.0, row_gap: 24.0, per_row: 4,
		restyle_set: false, glyph_ink: "#2b1d12", line_ink: "#2b1d12",
	}
}

fn inputs(o) {
	#{ turnings: "String", symbol_set: "SymbolSet", glyph_style: "TextStyle", line_style: "TextStyle" }
}

fn fallbacks(o) {
	let hand = new_handwriting_style();
	#{
		symbol_set: symbol_set("seven_signs"),
		glyph_style: #{ style: new_style(new_brush_style(o.glyph_ink, "Ink Pen", #{ brush_size: 2.2, min_pressure: 0.4, max_pressure: 0.8 }), hand) },
		line_style: #{ style: new_style(new_brush_style(o.line_ink, "Ink Pen", #{ brush_size: 1.6, min_pressure: 0.4, max_pressure: 0.8 }), hand) },
	}
}

// A turn: an arc most of the way round clockwise, an arrowhead at its end.
fn seal_turn_mark(at, w) {
	let r = w * 0.36;
	let start = -0.9;
	let end = 4.1;
	let tip = at + vec2(end.cos(), end.sin()) * r;
	let along = vec2(-end.sin(), end.cos());
	new_arc(at, r, start, end).append(rings::arrowhead(tip, along, w * 0.18))
}

// A flip: an upright mirror line, an arrow either side of it pointing out.
fn seal_flip_mark(at, w) {
	let h = w * 0.45;
	let marks = new_line(at - vec2(0.0, h), at + vec2(0.0, h));
	marks.append(new_line(at - vec2(w * 0.42, 0.0), at + vec2(w * 0.42, 0.0)));
	marks.append(rings::arrowhead(at + vec2(w * 0.42, 0.0), vec2(1.0, 0.0), w * 0.16));
	marks.append(rings::arrowhead(at - vec2(w * 0.42, 0.0), vec2(-1.0, 0.0), w * 0.16));
	marks
}

fn render(o, i) {
	let set = i.symbol_set;
	let k = if o.signs > 0 { o.signs } else { set.base };
	if k < 3 || k > set.base {
		throw `seal_turnings: a seal has 3 signs or more, at most the set's ${set.base}, got ${k}`;
	}
	if o.per_row < 1 {
		throw `seal_turnings: per_row should be 1 or more, got ${o.per_row}`;
	}
	let size = if o.size > 0.0 { o.size } else { set.size };
	let radius = if o.radius > 0.0 { o.radius } else { (size * 1.5 * k / (2.0 * PI())).max(size * 1.6) };
	let settings = #{ type: #{ glyph_scale: size } };
	if o.restyle_set { settings.style = i.glyph_style.style; }
	let pen = i.line_style.style;
	// The words' marks first, rows from y = 0, to know how wide they run.
	let words = [];
	for w in i.turnings.split(" ") {
		if w != "" { words.push(w); }
	}
	let y = 0.0;
	let x = 0.0;
	let widest = 0.0;
	let marks = new_path();
	for (w, n) in words {
		if n > 0 && n % o.per_row == 0 {
			x = 0.0;
			y += o.mark + o.row_gap;
		}
		if x > 0.0 { x += o.gap; }
		for (letter, m) in w.chars() {
			if m > 0 { x += o.mark_gap; }
			let at = vec2(x + o.mark / 2.0, y);
			if letter == 'r' {
				marks.append(seal_turn_mark(at, o.mark));
			} else if letter == 'f' {
				marks.append(seal_flip_mark(at, o.mark));
			} else {
				throw `seal_turnings: '${w}' should be r's and f's`;
			}
			x += o.mark;
		}
		widest = widest.max(x);
	}
	// The seal, centred over the marks.
	let half = radius + size;
	let middle = vec2(half.max(widest / 2.0), radius + size * 1.6);
	let c = new_canvas();
	let ring = new_circle(middle, radius + size * 0.8).append(new_circle(middle, radius - size * 0.8));
	for p in 0..k {
		let a = (p + 0.5) * 2.0 * PI() / k - PI() / 2.0;
		let dir = vec2(a.cos(), a.sin());
		ring.append(new_line(middle + dir * (radius - size * 0.8), middle + dir * (radius + size * 0.8)));
		let b = p * 2.0 * PI() / k - PI() / 2.0;
		c.add(write_at(set.text([p]), middle + vec2(b.cos(), b.sin()) * radius, settings));
	}
	// The pointer, over the top.
	let top = middle - vec2(0.0, radius + size * 0.85);
	ring.append(rings::arrowhead(top, vec2(0.0, 1.0), size * 0.5));
	c.add(ring, pen);
	marks.translate_by(vec2(middle.x - widest / 2.0, middle.y + radius + size * 1.2 + o.mark));
	c.add(marks, pen);
	c
}

fn example() {
	#{ turnings: "frrrfrfr rrfrr rrfr rfrffrr" }
}
