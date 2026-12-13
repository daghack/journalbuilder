// power_table: a table of a number's powers, counting round a prime, as
// the index_table lock shows one: the powers 0 to p - 2 along the top
// row, and under each what that power gives where the evidence says, the
// rest left blank for a reader to fill in. Rows of per_row columns, ruled
// by hand, each row's two lines labelled (labels: false leaves them off).
// One canvas, its top-left corner at the first row's labels.
//
// Draws powers (an Evidence of maps facts, power -> number, counted round
// its base) in number_style, rules in line_style (unwired, ink pens in
// ink, plain, number_size high); the words of the labels are power_word
// and value_word.

fn options() {
	#{
		per_row: 0, cell: 0.0, number_size: 20.0, labels: true,
		power_word: "power", value_word: "gives", ink: "#2b1d12",
	}
}

fn inputs(o) {
	#{ powers: "Evidence", line_style: "TextStyle", number_style: "TextStyle" }
}

fn fallbacks(o) {
	let hand = new_handwriting_style();
	#{
		line_style: #{ style: new_style(new_brush_style(o.ink, "Ink Pen", #{ brush_size: 1.1, min_pressure: 0.4, max_pressure: 0.8 }), hand) },
		number_style: #{
			style: new_style(new_brush_style(o.ink, "Ink Pen", #{ brush_size: 1.2, min_pressure: 0.5, max_pressure: 0.9, pressure_profile: "constant" }), hand),
			type: new_type_style(glyphset("plain"), o.number_size),
		},
	}
}

fn render(o, i) {
	let p = i.powers.base;
	let columns = p - 1;
	let shown = [];
	for k in 0..columns { shown.push(()); }
	for f in i.powers.facts {
		if f.fact != "maps" { throw `power_table: the powers should be maps facts, got '${f.fact}'`; }
		if f.symbols[0] < columns { shown[f.symbols[0]] = f.symbols[1]; }
	}
	let per_row = if o.per_row > 0 { o.per_row } else { columns };
	let cell = if o.cell > 0.0 { o.cell } else { o.number_size * 2.4 };
	let left = if o.labels { o.number_size * 4.0 } else { 0.0 };
	let rows = (columns + per_row - 1) / per_row;
	let c = new_canvas();
	let rules = new_path();
	for r in 0..rows {
		let top = r * cell * 2.6;
		let count = per_row.min(columns - r * per_row);
		let right = left + count * cell;
		for y in 0..=2 {
			rules.append(new_line(vec2(0.0, top + y * cell), vec2(right, top + y * cell)));
		}
		rules.append(new_line(vec2(0.0, top), vec2(0.0, top + 2.0 * cell)));
		for x in 0..=count {
			rules.append(new_line(vec2(left + x * cell, top), vec2(left + x * cell, top + 2.0 * cell)));
		}
		if o.labels {
			c.add(write_at(o.power_word, vec2(left * 0.5, top + cell * 0.5), i.number_style));
			c.add(write_at(o.value_word, vec2(left * 0.5, top + cell * 1.5), i.number_style));
		}
		for j in 0..count {
			let k = r * per_row + j;
			let x = left + (j + 0.5) * cell;
			c.add(write_at(`${k}`, vec2(x, top + cell * 0.5), i.number_style));
			if shown[k] != () {
				c.add(write_at(`${shown[k]}`, vec2(x, top + cell * 1.5), i.number_style));
			}
		}
	}
	c.add(rules, i.line_style.style);
	c
}

fn example() {
	#{ powers: #{ kind: "Evidence", base: 11, facts: [#{ fact: "maps", symbols: [1, 2] }, #{ fact: "maps", symbols: [7, 7] }] } }
}
