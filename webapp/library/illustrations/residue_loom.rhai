// residue_loom: a loom's cloth as the residue_loom lock shows it, rows of
// weft crossing columns of warp, over and under by turns, each crossing a
// cell; the cells whose numbers are shown left open with the number in
// them, the rest woven shut. Rows and columns are numbered from 0 along
// the left and the top (labels: false leaves them off). One canvas, its
// top-left corner at the labels' corner.
//
// Draws loom (an Evidence of maps facts, number -> cell, counted round
// rows × columns: rows and columns are the lock's p and q, or 0 for
// the squarest split sharing no factor) with the
// threads in thread_style's pen and the numbers in number_style
// (unwired, ink pens in thread_ink and ink, plain, number_size high).

fn options() {
	#{
		rows: 0, columns: 0, cell: 0.0, number_size: 18.0, labels: true,
		thread_ink: "#6b4a2b", ink: "#2b1d12",
	}
}

fn inputs(o) {
	#{ loom: "Evidence", thread_style: "TextStyle", number_style: "TextStyle" }
}

fn fallbacks(o) {
	let hand = new_handwriting_style();
	#{
		thread_style: #{ style: new_style(new_brush_style(o.thread_ink, "Ink Pen", #{ brush_size: 1.0, min_pressure: 0.4, max_pressure: 0.8 }), hand) },
		number_style: #{
			style: new_style(new_brush_style(o.ink, "Ink Pen", #{ brush_size: 1.2, min_pressure: 0.5, max_pressure: 0.9, pressure_profile: "constant" }), hand),
			type: new_type_style(glyphset("plain"), o.number_size),
		},
	}
}

fn render(o, i) {
	let p = o.rows;
	let q = o.columns;
	if p == 0 && q == 0 {
		// The squarest split of the cells into rows and columns sharing no factor.
		for r in 2..i.loom.base {
			if r * r > i.loom.base { break; }
			if i.loom.base % r == 0 && modular::gcd(r, i.loom.base / r) == 1 {
				p = r;
				q = i.loom.base / r;
			}
		}
	}
	if p < 2 || q < 2 || p * q != i.loom.base {
		throw `residue_loom: rows and columns should multiply to the loom's ${i.loom.base} cells, got ${p} and ${q}`;
	}
	let shown = [];
	for c in 0..(p * q) { shown.push(()); }
	for f in i.loom.facts {
		if f.fact != "maps" { throw `residue_loom: the loom should be maps facts, got '${f.fact}'`; }
		shown[f.symbols[1]] = f.symbols[0];
	}
	let cell = if o.cell > 0.0 { o.cell } else { o.number_size * 2.8 };
	let band = cell * 0.62;
	let half = band * 0.5;
	let fringe = cell * 0.35;
	let left = if o.labels { o.number_size * 1.8 } else { 0.0 } + fringe;
	let top = left;
	let width = q * cell;
	let height = p * cell;
	let centre = |r, c| vec2(left + (c + 0.5) * cell, top + (r + 0.5) * cell);
	let threads = new_path();
	// The warp, a pair of lines down each column, broken where the weft
	// runs over it or the cell is open.
	for c in 0..q {
		let x = left + (c + 0.5) * cell;
		for side in [-half, half] {
			let from = top - fringe;
			for r in 0..p {
				let y = top + (r + 0.5) * cell;
				let over = (r + c) % 2 == 0 && shown[r * q + c] == ();
				if !over {
					threads.append(new_line(vec2(x + side, from), vec2(x + side, y - half)));
					from = y + half;
				}
			}
			threads.append(new_line(vec2(x + side, from), vec2(x + side, top + height + fringe)));
		}
	}
	// The weft, a pair of lines across each row, likewise.
	for r in 0..p {
		let y = top + (r + 0.5) * cell;
		for side in [-half, half] {
			let from = left - fringe;
			for c in 0..q {
				let x = left + (c + 0.5) * cell;
				let over = (r + c) % 2 == 1 && shown[r * q + c] == ();
				if !over {
					threads.append(new_line(vec2(from, y + side), vec2(x - half, y + side)));
					from = x + half;
				}
			}
			threads.append(new_line(vec2(from, y + side), vec2(left + width + fringe, y + side)));
		}
	}
	let c0 = new_canvas();
	c0.add(threads, i.thread_style.style);
	for r in 0..p {
		for c in 0..q {
			if shown[r * q + c] != () {
				c0.add(write_at(`${shown[r * q + c]}`, centre.call(r, c), i.number_style));
			}
		}
	}
	if o.labels {
		for r in 0..p {
			c0.add(write_at(`${r}`, vec2(o.number_size * 0.7, top + (r + 0.5) * cell), i.number_style));
		}
		for c in 0..q {
			c0.add(write_at(`${c}`, vec2(left + (c + 0.5) * cell, o.number_size * 0.7), i.number_style));
		}
	}
	c0
}

fn example() {
	#{ loom: #{ kind: "Evidence", base: 28, facts: [#{ fact: "maps", symbols: [0, 27] }] } }
}
