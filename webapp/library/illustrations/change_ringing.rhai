// change_ringing: a method rung out as a ringing table, a row of the
// bells' signs for each change from rounds, row numbers down the side,
// and one bell's path through the rows drawn as a line (its "blue line")
// so its hunting can be seen. The rows run until rounds come back (shown
// once more at the foot), or rows of them, in columns of per_column.
// One canvas, its top-left corner at the first row's numbers.
//
// Draws method (place notation as the change_ringing lock writes it, a
// String) for bells many bells (0 for symbol_set's base), with
// symbol_set's marks (unwired, seven_signs), in the set's own styles or
// with restyle_set in glyph_style's pen; the numbers in number_style
// (plain), the line in line_style's (unwired, an ink pen in line_ink).

import "lib/symbol_rings" as rings;

fn options() {
	#{
		bells: 0, rows: 0, per_column: 0, size: 0.0, gap: 0.0, row_gap: 0.0, column_gap: 60.0,
		line_bell: 0, numbers: true, number_size: 18.0,
		restyle_set: false, glyph_ink: "#2b1d12", line_ink: "#8b1a1a",
	}
}

fn inputs(o) {
	#{ method: "String", symbol_set: "SymbolSet", glyph_style: "TextStyle", line_style: "TextStyle", number_style: "TextStyle" }
}

fn fallbacks(o) {
	let hand = new_handwriting_style();
	#{
		symbol_set: symbol_set("seven_signs"),
		glyph_style: #{ style: new_style(new_brush_style(o.glyph_ink, "Ink Pen", #{ brush_size: 2.2, min_pressure: 0.4, max_pressure: 0.8 }), hand) },
		line_style: #{ style: new_style(new_brush_style(o.line_ink, "Ink Pen", #{ brush_size: 1.6, min_pressure: 0.5, max_pressure: 0.9 }), hand) },
		number_style: #{
			style: new_style(new_brush_style(o.glyph_ink, "Ink Pen", #{ brush_size: 1.2, min_pressure: 0.5, max_pressure: 0.9, pressure_profile: "constant" }), hand),
			type: new_type_style(glyphset("plain"), o.number_size),
		},
	}
}

// The row after a change, the places in stays (from 0) staying, the rest
// swapping with their neighbours left to right.
fn ringing_change(row, stays) {
	let out = row;
	let p = 0;
	while p < row.len() {
		if p in stays { p += 1; continue; }
		if p + 1 >= row.len() || (p + 1) in stays {
			throw `change_ringing: a change leaves place ${p + 1} with no neighbour to swap with`;
		}
		out[p] = row[p + 1];
		out[p + 1] = row[p];
		p += 2;
	}
	out
}

fn render(o, i) {
	let set = i.symbol_set;
	let n = if o.bells > 0 { o.bells } else { set.base };
	if n < 3 || n > set.base {
		throw `change_ringing: 3 bells or more, at most the set's ${set.base}, got ${n}`;
	}
	let changes = [];
	for token in i.method.split(".") {
		let stays = [];
		if token != "x" {
			for ch in token.chars() {
				let p = parse_int(`${ch}`) - 1;
				if p < 0 || p >= n { throw `change_ringing: '${token}' names a place past ${n} bells`; }
				stays.push(p);
			}
		}
		changes.push(stays);
	}
	let rounds = [];
	for b in 0..n { rounds.push(b); }
	let rows = [rounds];
	let row = rounds;
	let k = 0;
	loop {
		row = ringing_change(row, changes[k % changes.len()]);
		k += 1;
		rows.push(row);
		if (row == rounds && k % changes.len() == 0) || (o.rows > 0 && rows.len() >= o.rows) || rows.len() > 2000 { break; }
	}
	let size = if o.size > 0.0 { o.size } else { set.size };
	let gap = if o.gap > 0.0 { o.gap } else { size * 1.25 };
	let row_gap = if o.row_gap > 0.0 { o.row_gap } else { size * 1.2 };
	let per_column = if o.per_column > 0 { o.per_column } else { rows.len() };
	let left = if o.numbers { o.number_size * 2.2 } else { 0.0 };
	let width = left + n * gap;
	let settings = #{ type: #{ glyph_scale: size } };
	if o.restyle_set { settings.style = i.glyph_style.style; }
	let c = new_canvas();
	let place = |r, p| vec2((r / per_column) * (width + o.column_gap) + left + (p + 0.5) * gap, (r % per_column + 0.5) * row_gap);
	// The line first, under the marks: through the line bell's place in
	// each row, a column at a time.
	let line = new_path();
	let points = [];
	for (rw, r) in rows {
		if r > 0 && r % per_column == 0 {
			line.append(new_polyline(points));
			points = [];
		}
		points.push(place.call(r, rw.index_of(o.line_bell)));
	}
	line.append(new_polyline(points));
	c.add(line, i.line_style.style);
	for (rw, r) in rows {
		for (b, p) in rw {
			c.add(write_at(set.text([b]), place.call(r, p), settings));
		}
		if o.numbers {
			let at = place.call(r, 0) - vec2(gap * 0.5 + o.number_size * 1.1, 0.0);
			c.add(write_at(`${r}`, at, i.number_style));
		}
	}
	c
}

fn example() {
	#{ method: "7.1" }
}
