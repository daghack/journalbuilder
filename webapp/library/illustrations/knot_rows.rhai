// knot_rows: rows of knots on threads, as the weavers_rule lock writes
// them: each row a thread across, each knot on it tied (1, a heavy knot)
// or plain (0, a small ring), the knots of a row under the knots of the
// row above, the warp threads down through them; rows numbered down the
// left from first (numbers: false leaves them off). One canvas, its
// top-left corner at the first row's number.
//
// Draws rows (rows of 0 and 1, spaces between, a String) in
// thread_style's pen (unwired, an ink pen in thread_ink) and the knots in
// knot_style's (unwired, an ink pen in ink), the numbers in number_style
// (plain, number_size high).

fn options() {
	#{
		gap: 34.0, row_gap: 40.0, knot: 0.0, numbers: true, first: 1, number_size: 18.0,
		thread_ink: "#8a6a4a", ink: "#2b1d12",
	}
}

fn inputs(o) {
	#{ rows: "String", thread_style: "TextStyle", knot_style: "TextStyle", number_style: "TextStyle" }
}

fn fallbacks(o) {
	let hand = new_handwriting_style();
	#{
		thread_style: #{ style: new_style(new_brush_style(o.thread_ink, "Ink Pen", #{ brush_size: 0.9, min_pressure: 0.4, max_pressure: 0.7 }), hand) },
		knot_style: #{ style: new_style(new_brush_style(o.ink, "Ink Pen", #{ brush_size: 1.6, min_pressure: 0.6, max_pressure: 0.95 }), hand) },
		number_style: #{
			style: new_style(new_brush_style(o.ink, "Ink Pen", #{ brush_size: 1.2, min_pressure: 0.5, max_pressure: 0.9, pressure_profile: "constant" }), hand),
			type: new_type_style(glyphset("plain"), o.number_size),
		},
	}
}

fn render(o, i) {
	let rows = [];
	let width = 0;
	for w in i.rows.split(" ") {
		if w == "" { continue; }
		let row = [];
		for ch in w.chars() {
			if ch == '0' { row.push(0); } else if ch == '1' { row.push(1); } else { throw `knot_rows: rows of 0 and 1, got '${w}'`; }
		}
		width = width.max(row.len());
		rows.push(row);
	}
	let knot = if o.knot > 0.0 { o.knot } else { o.gap * 0.22 };
	let left = if o.numbers { o.number_size * 2.4 } else { 0.0 };
	let at = |r, k| vec2(left + (k + 0.5) * o.gap, (r + 0.5) * o.row_gap);
	let threads = new_path();
	let knots = new_path();
	let c0 = new_canvas();
	for k in 0..width {
		threads.append(new_line(at.call(0, k) - vec2(0.0, o.row_gap * 0.5), at.call(rows.len() - 1, k) + vec2(0.0, o.row_gap * 0.5)));
	}
	for (row, r) in rows {
		threads.append(new_line(at.call(r, 0) - vec2(o.gap * 0.5, 0.0), at.call(r, row.len() - 1) + vec2(o.gap * 0.5, 0.0)));
		for (x, k) in row {
			let p = at.call(r, k);
			if x == 1 {
				// A tied knot: a tight coil, heavy.
				knots.append(new_circle(p, knot));
				knots.append(new_circle(p, knot * 0.6));
				knots.append(new_circle(p, knot * 0.25));
			} else {
				knots.append(new_circle(p, knot * 0.4));
			}
		}
		if o.numbers {
			c0.add(write_at(`${o.first + r}`, vec2(o.number_size * 1.0, (r + 0.5) * o.row_gap), i.number_style));
		}
	}
	c0.add(threads, i.thread_style.style);
	c0.add(knots, i.knot_style.style);
	c0
}

fn example() {
	#{ rows: "01110100111 10111000011 11011011001" }
}
