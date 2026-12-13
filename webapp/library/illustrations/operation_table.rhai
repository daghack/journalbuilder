// operation_table: an OperationTable ruled by hand, how a set's signs
// combine: the headers along the top and down the side, each cell the
// sign its row's and column's make, read row then column, and the
// operation's mark in the corner. Blank cells are left empty, smudged
// over or torn out (blanks). One canvas, its corner at the table's.
//
// The signs are symbol_set's (unwired, seven_signs: a table of 7), size
// across (the set's own unless given) in cells cell across (half as much
// again as the size unless given), in the set's own styles or with
// restyle_set in glyph_style's pen; the rules, the corner's mark and the
// blanks' smudges and tears are line_style's (unwired, ink pens in
// glyph_ink and line_ink). The headers are set off by a double rule. With
// editor, each sign is committed to the visual editor as EDITOR_ROW_COL
// (the headers' row or column -1).

fn options() {
	#{
		size: 0.0, cell: 0.0, blanks: "empty", seed: 0,
		editor: "", restyle_set: false, glyph_ink: "#2b1d12", line_ink: "#2b1d12",
	}
}

fn inputs(o) {
	#{ table: "OperationTable", symbol_set: "SymbolSet", glyph_style: "TextStyle", line_style: "TextStyle" }
}

fn fallbacks(o) {
	let hand = new_handwriting_style();
	#{
		symbol_set: symbol_set("seven_signs"),
		glyph_style: #{ style: new_style(new_brush_style(o.glyph_ink, "Ink Pen", #{ brush_size: 2.2, min_pressure: 0.4, max_pressure: 0.8 }), hand) },
		line_style: #{ style: new_style(new_brush_style(o.line_ink, "Ink Pen", #{ brush_size: 1.4, min_pressure: 0.4, max_pressure: 0.8 }), hand) },
	}
}

// A number from 0 up to 1 for k, the same for the same seed and k.
fn table_noise(seed, k) {
	let h = (k * 7919 + seed * 104729 + 12345) % 1000003;
	((h * h) % 1000) / 1000.0
}

// A ragged hole round a cell's middle, its edge picked by seed.
fn table_tear(at, r, seed) {
	let points = [];
	let steps = 11;
	for k in 0..=steps {
		let a = (k % steps) * 2.0 * PI() / steps;
		let reach = r * (0.72 + 0.28 * table_noise(seed, k % steps));
		points.push(at + vec2(a.cos(), a.sin()) * reach);
	}
	new_polyline(points)
}

fn render(o, i) {
	let t = i.table;
	let set = i.symbol_set;
	if !(o.blanks in ["empty", "smudged", "torn"]) {
		throw `operation_table: blanks is "empty", "smudged" or "torn", got "${o.blanks}"`;
	}
	if t.base > set.base {
		throw `operation_table: the table has ${t.base} signs, but the symbol set '${set.name}' has ${set.base}`;
	}
	let size = if o.size > 0.0 { o.size } else { set.size };
	let cell = if o.cell > 0.0 { o.cell } else { size * 1.5 };
	let n = t.base;
	let settings = #{ type: #{ glyph_scale: size } };
	if o.restyle_set { settings.style = i.glyph_style.style; }
	let pen = i.line_style.style;
	let c = new_canvas();
	let mark = |s, row, col| {
		let m = write_at(set.text([s]), vec2((col + 1.5) * cell, (row + 1.5) * cell), settings);
		if o.editor != "" { m = m.commit_to_editor(`${o.editor}_${row}_${col}`); }
		m
	};
	// The rules: every line, and a second beside the headers'.
	let side = (n + 1) * cell;
	let rules = new_path();
	for k in 0..=n + 1 {
		rules.append(new_line(vec2(0.0, k * cell), vec2(side, k * cell)));
		rules.append(new_line(vec2(k * cell, 0.0), vec2(k * cell, side)));
	}
	let gap = cell * 0.06;
	rules.append(new_line(vec2(0.0, cell + gap), vec2(side, cell + gap)));
	rules.append(new_line(vec2(cell + gap, 0.0), vec2(cell + gap, side)));
	c.add(rules, pen);
	// The corner: the operation's mark, a dot in a ring.
	let corner = vec2(cell / 2.0, cell / 2.0);
	c.add(new_circle(corner, cell * 0.16).append(new_circle(corner, cell * 0.04)), pen);
	for (s, k) in t.order {
		c.add(mark.call(s, -1, k));
		c.add(mark.call(s, k, -1));
	}
	for (row, r) in t.cells {
		for (v, k) in row {
			if v != () {
				c.add(mark.call(v, r, k));
				continue;
			}
			let middle = vec2((k + 1.5) * cell, (r + 1.5) * cell);
			if o.blanks == "smudged" {
				let blot = new_circle(middle, cell * (0.3 + 0.08 * table_noise(o.seed, r * n + k)));
				c.add(blot.hatch(cell * 0.07, #{ angle: 0.5 + table_noise(o.seed + 1, r * n + k) }), pen);
			} else if o.blanks == "torn" {
				c.add(table_tear(middle, cell * 0.42, o.seed * 1000 + r * n + k), pen);
			}
		}
	}
	c
}

fn example() {
	#{ table: tables::blank(tables::cyclic(7), [[1, 2], [3, 3], [4, 6], [6, 0]]) }
}
