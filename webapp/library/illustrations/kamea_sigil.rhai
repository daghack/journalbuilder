// kamea_sigil: a sigil drawn over a planetary square, as the
// magic_square lock gives one: the square ruled out with the numbers it
// still shows, each in its cell's upper left (show_square: false leaves the square off, the sigil
// alone), and one line from cell centre to cell centre, starting in a
// small circle and ending in a bar across it. Each corner is a dot, so a
// line passing over a cell is told from one turning there; a cell twice
// running is a small loop. One canvas, the square's top-left corner at
// its origin.
//
// Draws square (rows parted by "/", numbers by spaces, "." for a gone
// number) and trace (cells from 0 along the rows, spaces between), the
// square in line_style's pen and number_style (unwired, an ink pen in
// ink, plain, number_size high), the sigil in sigil_style's (unwired, an
// ink pen in sigil_ink).

fn options() {
	#{
		cell: 0.0, number_size: 22.0, show_square: true, dot: 0.0,
		ink: "#2b1d12", sigil_ink: "#8b1a1a",
	}
}

fn inputs(o) {
	#{ square: "String", trace: "String", line_style: "TextStyle", sigil_style: "TextStyle", number_style: "TextStyle" }
}

fn fallbacks(o) {
	let hand = new_handwriting_style();
	#{
		line_style: #{ style: new_style(new_brush_style(o.ink, "Ink Pen", #{ brush_size: 1.1, min_pressure: 0.4, max_pressure: 0.8 }), hand) },
		sigil_style: #{ style: new_style(new_brush_style(o.sigil_ink, "Ink Pen", #{ brush_size: 2.0, min_pressure: 0.6, max_pressure: 0.95 }), hand) },
		number_style: #{
			style: new_style(new_brush_style(o.ink, "Ink Pen", #{ brush_size: 1.2, min_pressure: 0.5, max_pressure: 0.9, pressure_profile: "constant" }), hand),
			type: new_type_style(glyphset("plain"), o.number_size),
		},
	}
}

fn render(o, i) {
	let rows = i.square.split("/");
	let n = rows.len();
	let cells = [];
	for r in rows {
		for w in r.split(" ") {
			if w != "" { cells.push(w); }
		}
	}
	if n < 2 || cells.len() != n * n {
		throw `kamea_sigil: the square should be n rows of n, got ${cells.len()} numbers in ${n} rows`;
	}
	let trace = [];
	for w in i.trace.split(" ") {
		if w == "" { continue; }
		let c = parse_int(w);
		if c < 0 || c >= n * n { throw `kamea_sigil: the trace names cell ${c}, but the square has ${n * n}`; }
		trace.push(c);
	}
	let cell = if o.cell > 0.0 { o.cell } else { o.number_size * 3.2 };
	let dot = if o.dot > 0.0 { o.dot } else { cell * 0.06 };
	let centre = |c| vec2((c % n + 0.5) * cell, (c / n + 0.5) * cell);
	let c0 = new_canvas();
	if o.show_square {
		let rules = new_path();
		for k in 0..=n {
			rules.append(new_line(vec2(0.0, k * cell), vec2(n * cell, k * cell)));
			rules.append(new_line(vec2(k * cell, 0.0), vec2(k * cell, n * cell)));
		}
		c0.add(rules, i.line_style.style);
		for (w, c) in cells {
			// In the cell's upper corner, clear of the sigil's corners.
			if w != "." { c0.add(write_at(w, centre.call(c) - vec2(cell * 0.22, cell * 0.22), i.number_style)); }
		}
	}
	if trace.len() == 0 { return c0; }
	let sigil = new_path();
	let points = [];
	for c in trace { points.push(centre.call(c)); }
	// The circle it starts in, off the first corner, away from where it goes.
	let first = points[0];
	let away = if points.len() > 1 && points[1] != first { (first - points[1]).normalized() } else { vec2(0.0, -1.0) };
	let ring = cell * 0.12;
	sigil.append(new_circle(first + away * ring, ring));
	let run = [first];
	for k in 1..points.len() {
		if points[k] == points[k - 1] {
			// The same cell again: a small loop off it.
			sigil.append(new_polyline(run));
			run = [points[k]];
			sigil.append(new_circle(points[k] + vec2(cell * 0.14, cell * 0.14), cell * 0.14 * 1.41));
		} else {
			run.push(points[k]);
		}
	}
	if run.len() > 1 { sigil.append(new_polyline(run)); }
	for p in points { sigil.append(new_circle(p, dot)); }
	// The bar it ends in, across its last stroke.
	let last = points[points.len() - 1];
	let before = points.len() - 2;
	while before >= 0 && points[before] == last { before -= 1; }
	let along = if before >= 0 { (last - points[before]).normalized() } else { vec2(1.0, 0.0) };
	let across = vec2(-along.y, along.x) * (cell * 0.18);
	sigil.append(new_line(last - across, last + across));
	c0.add(sigil, i.sigil_style.style);
	c0
}

fn example() {
	#{ square: ". . ./7 . ./6 1 .", trace: "3 7 1 5" }
}
