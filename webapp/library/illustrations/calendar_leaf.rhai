// calendar_leaf: a leaf torn from an odd calendar, as the
// calendar_reckoning lock gives one: the anchor's month ruled out in
// weeks, the week's signs across the top, the days numbered in their
// places and the anchor ringed; above it the month and year, and below
// the months' lengths (lengths: false leaves them off). One canvas, its
// top-left corner at the heading.
//
// Draws months (the lengths, spaces between, a String), anchor
// ("day/month/year") and anchor_day (its weekday: a lock value of one
// symbol, or an array or number), the week's days the base of
// symbol_set's marks (unwired, seven_signs), in the set's own styles or
// with restyle_set in glyph_style's pen; the rules and ring in
// line_style's, the numbers and words in number_style (unwired, ink pens
// in line_ink, plain, number_size high). leap is the lock's: every
// leap-th year's last month a day longer.

fn options() {
	#{
		leap: 0, size: 0.0, cell: 0.0, lengths: true, number_size: 18.0, editor: "",
		restyle_set: false, glyph_ink: "#2b1d12", line_ink: "#2b1d12", ring_ink: "#8b1a1a",
	}
}

fn inputs(o) {
	#{
		months: "String", anchor: "String", anchor_day: "Any",
		symbol_set: "SymbolSet", glyph_style: "TextStyle", line_style: "TextStyle", ring_style: "TextStyle", number_style: "TextStyle",
	}
}

fn fallbacks(o) {
	let hand = new_handwriting_style();
	#{
		symbol_set: symbol_set("seven_signs"),
		glyph_style: #{ style: new_style(new_brush_style(o.glyph_ink, "Ink Pen", #{ brush_size: 2.2, min_pressure: 0.4, max_pressure: 0.8 }), hand) },
		line_style: #{ style: new_style(new_brush_style(o.line_ink, "Ink Pen", #{ brush_size: 1.1, min_pressure: 0.4, max_pressure: 0.8 }), hand) },
		ring_style: #{ style: new_style(new_brush_style(o.ring_ink, "Ink Pen", #{ brush_size: 1.6, min_pressure: 0.5, max_pressure: 0.9 }), hand) },
		number_style: #{
			style: new_style(new_brush_style(o.line_ink, "Ink Pen", #{ brush_size: 1.2, min_pressure: 0.5, max_pressure: 0.9, pressure_profile: "constant" }), hand),
			type: new_type_style(glyphset("plain"), o.number_size),
		},
	}
}

fn render(o, i) {
	let set = i.symbol_set;
	let n = set.base;
	let lengths = [];
	for w in i.months.split(" ") {
		if w != "" { lengths.push(parse_int(w)); }
	}
	let parts = i.anchor.split("/");
	if parts.len() != 3 { throw `calendar_leaf: the anchor should be day/month/year, got '${i.anchor}'`; }
	let day = parse_int(parts[0]);
	let month = parse_int(parts[1]);
	let year = parse_int(parts[2]);
	if month < 1 || month > lengths.len() {
		throw `calendar_leaf: the anchor's month ${month} isn't one of the ${lengths.len()}`;
	}
	let length = lengths[month - 1];
	if o.leap > 0 && year % o.leap == 0 && month == lengths.len() { length += 1; }
	let weekday = if type_of(i.anchor_day) == "i64" { i.anchor_day } else { i.anchor_day[0] };
	// The weekday the month's first day fell on.
	let first = (weekday - (day - 1)) % n;
	if first < 0 { first += n; }
	let size = if o.size > 0.0 { o.size } else { set.size };
	let cell = if o.cell > 0.0 { o.cell } else { (size * 1.5).max(o.number_size * 2.0) };
	let weeks = (first + length + n - 1) / n;
	let top = o.number_size * 2.8;
	let c = new_canvas();
	c.add(write_at(`Month ${month}, year ${year}`, vec2(n * cell * 0.5, o.number_size * 0.9), i.number_style));
	let settings = #{ type: #{ glyph_scale: size } };
	if o.restyle_set { settings.style = i.glyph_style.style; }
	for w in 0..n {
		let mark = write_at(set.text([w]), vec2((w + 0.5) * cell, top + cell * 0.5), settings);
		if o.editor != "" { mark = mark.commit_to_editor(`${o.editor}_${w}`); }
		c.add(mark);
	}
	let rules = new_path();
	let bottom = top + cell * (weeks + 1);
	for r in 0..=(weeks + 1) {
		rules.append(new_line(vec2(0.0, top + r * cell), vec2(n * cell, top + r * cell)));
	}
	for w in 0..=n {
		rules.append(new_line(vec2(w * cell, top), vec2(w * cell, bottom)));
	}
	c.add(rules, i.line_style.style);
	let ring = new_path();
	for d in 1..=length {
		let place = first + d - 1;
		let at = vec2((place % n + 0.5) * cell, top + (place / n + 1.5) * cell);
		c.add(write_at(`${d}`, at, i.number_style));
		if d == day { ring.append(new_circle(at, cell * 0.42)); }
	}
	c.add(ring, i.ring_style.style);
	if o.lengths {
		let said = "";
		for l in lengths { said += if said == "" { `${l}` } else { `, ${l}` }; }
		said = `The months, in days: ${said}`;
		c.add(write_at(said, vec2(n * cell * 0.5, bottom + o.number_size * 1.5), i.number_style));
	}
	c
}

fn example() {
	#{ months: "31 28 31 30", anchor: "17/2/1", anchor_day: 4 }
}
