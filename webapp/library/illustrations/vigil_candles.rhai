// vigil_candles: candles at a vigil, as the vigil_candles lock leaves
// them: each a taper with its wick, a flame over the lit ones; in a grid
// (rows by columns) or round a ring (board "ring", the first at the top,
// clockwise), each numbered from 1 beneath (numbers: false leaves them
// off). One canvas, its top-left corner at the board's.
//
// Draws vigil (one vigil's candles, 1 lit and 0 dark, in reading order,
// a String) in candle_style's pen, the flames in flame_style's and the
// numbers in number_style (unwired, ink pens in ink and flame_ink, plain,
// number_size high).

fn options() {
	#{
		board: "grid", rows: 3, columns: 3, gap: 70.0, radius: 0.0, height: 46.0,
		numbers: true, number_size: 16.0, ink: "#2b1d12", flame_ink: "#8b1a1a",
	}
}

fn inputs(o) {
	#{ vigil: "String", candle_style: "TextStyle", flame_style: "TextStyle", number_style: "TextStyle" }
}

fn fallbacks(o) {
	let hand = new_handwriting_style();
	#{
		candle_style: #{ style: new_style(new_brush_style(o.ink, "Ink Pen", #{ brush_size: 1.3, min_pressure: 0.5, max_pressure: 0.85 }), hand) },
		flame_style: #{ style: new_style(new_brush_style(o.flame_ink, "Ink Pen", #{ brush_size: 1.4, min_pressure: 0.5, max_pressure: 0.9 }), hand) },
		number_style: #{
			style: new_style(new_brush_style(o.ink, "Ink Pen", #{ brush_size: 1.1, min_pressure: 0.5, max_pressure: 0.9, pressure_profile: "constant" }), hand),
			type: new_type_style(glyphset("plain"), o.number_size),
		},
	}
}

// A teardrop flame standing on `base`, h high and w wide.
fn vigil_flame(base, w, h) {
	let points = [];
	for k in 0..=24 {
		let a = k * PI() / 12.0;
		points.push(base + vec2(w * a.sin() * (a / 2.0).sin(), -h * 0.5 - h * 0.5 * a.cos()));
	}
	new_polyline(points)
}

fn render(o, i) {
	let lit = [];
	for ch in i.vigil.chars() {
		if ch == '1' { lit.push(true); } else if ch == '0' { lit.push(false); } else { throw `vigil_candles: a vigil is 0 and 1, got '${i.vigil}'`; }
	}
	let n = lit.len();
	let h = o.height;
	let w = h * 0.22;
	let places = [];
	if o.board == "ring" {
		let radius = if o.radius > 0.0 { o.radius } else { (o.gap * 1.4 * n / (2.0 * PI())).max(o.gap * 1.2) };
		let middle = vec2(radius + o.gap * 0.5, radius + h * 1.4);
		for k in 0..n {
			let a = k * 2.0 * PI() / n - PI() / 2.0;
			places.push(middle + vec2(a.cos(), a.sin()) * radius);
		}
	} else {
		if o.rows * o.columns != n {
			throw `vigil_candles: a ${o.rows} by ${o.columns} grid has ${o.rows * o.columns} candles, the vigil ${n}`;
		}
		for k in 0..n {
			places.push(vec2((k % o.columns + 0.5) * o.gap, (k / o.columns) * (h * 2.2 + o.number_size) + h * 1.4));
		}
	}
	let candles = new_path();
	let flames = new_path();
	let c0 = new_canvas();
	for (p, k) in places {
		// The taper, p its foot's middle: sides, foot, a shallow top, a wick.
		let top = p - vec2(0.0, h);
		candles.append(new_polyline([top - vec2(w, 0.0), p - vec2(w, 0.0), p + vec2(w, 0.0), top + vec2(w, 0.0)]));
		candles.append(new_arc(top, w, PI(), 2.0 * PI()));
		candles.append(new_line(top - vec2(0.0, w * 0.6), top - vec2(0.0, w * 0.6 + h * 0.12)));
		if lit[k] {
			let wick = top - vec2(0.0, w * 0.6 + h * 0.08);
			flames.append(vigil_flame(wick, w * 1.1, h * 0.55));
			flames.append(vigil_flame(wick - vec2(0.0, h * 0.04), w * 0.5, h * 0.3));
		}
		if o.numbers {
			c0.add(write_at(`${k + 1}`, p + vec2(0.0, o.number_size * 0.9), i.number_style));
		}
	}
	c0.add(candles, i.candle_style.style);
	c0.add(flames, i.flame_style.style);
	c0
}

fn example() {
	#{ vigil: "101110010" }
}
