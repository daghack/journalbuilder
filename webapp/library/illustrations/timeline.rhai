// timeline: lives, reigns or ages drawn as bars against a scale of years.
// Each entry is a bar from its from year to its to year, its name written
// at its start and its last year, in brackets, at its end; entries are
// laid side by side in as few lanes as they fit without touching, the
// earliest first. Its first year, in brackets, is under its name. An entry with no to is a moment: a dot and its name. The
// years go down the page with the lanes across it, or across the page with
// the lanes down it (direction), a year written every step along the
// scale's side, each with a rule across the lanes, and a dashed one
// halfway to the next, when ruled.
//
// Its input, entries, is an array of #{ name, from, to } maps (to left out
// for a moment), or text, an entry a line: "Catherine of Dalbrook: 612-698",
// "The Burning: 980" (a moment), "Ezra: 1020 to 1093". Lines starting #
// are comments.
//
// Its styles are TextStyles, each drawn whole: name_style writes the
// names (wrapped at lane, centred, when years go down), year_style the
// scale's years and the entries' last years, bar_style draws the bars and
// dots, and rule_style the scale and its rules. Unwired, they're red and
// near-black ink pens, in plain at name_size and year_size.
//
// from and to are the scale's ends (0 for the entries' own, rounded out to
// step); suffix is written after every year (an era's letter: "V" makes
// 1393V); length is how long the scale is on the page, lane how far apart
// the lanes are, gap the room kept between entries in a lane. The whole is
// scaled down to fit width by height.

fn options() {
	#{
		width: 1000.0, height: 1400.0, direction: "down", from: 0, to: 0, step: 100, suffix: "",
		length: 1250.0, lane: 84.0, gap: 8.0, bar: 2.5, ruled: true,
		name_size: 14.0, year_size: 14.0,
	}
}

fn inputs(o) {
	#{ entries: "Any", name_style: "TextStyle", year_style: "TextStyle", bar_style: "TextStyle", rule_style: "TextStyle" }
}

fn fallbacks(o) {
	let ink = "#2b1d12";
	let red = "#9b2318";
	let _hand = new_handwriting_style();
	let steady = |color, width| new_style(new_brush_style(color, "Ink Pen", #{ brush_size: width, min_pressure: 0.5, max_pressure: 0.9, pressure_profile: "constant" }), _hand);
	let plain = glyphset("plain");
	let centred = new_paragraph_style(#{ align: "center" });
	#{
		name_style: #{ style: steady.call(ink, 1.2), type: new_type_style(plain, o.name_size), paragraph: centred },
		year_style: #{ style: steady.call(ink, 1.1), type: new_type_style(plain, o.year_size), paragraph: centred },
		bar_style: #{ style: steady.call(red, 1.6) },
		rule_style: #{ style: steady.call(ink, 0.6) },
	}
}

// Entries as #{ name, from, to }, to () for a moment, from text or maps.
fn timeline_entries(given) {
	let out = [];
	if type_of(given) == "string" {
		for raw in given.split("\n") {
			let line = timeline_trimmed(raw);
			if line == "" || line.starts_with("#") { continue; }
			let colon = line.index_of(":");
			let found = colon;
			while found >= 0 {
				colon = found;
				found = line.index_of(":", colon + 1);
			}
			if colon < 0 { throw `timeline: '${line}' should be a name, a colon and its years, as Ezra: 1020-1093`; }
			let name = timeline_trimmed(line.sub_string(0, colon));
			let years = timeline_trimmed(line.sub_string(colon + 1));
			years.replace("–", "-");
			years.replace(" to ", "-");
			let parts = years.split("-");
			let from = timeline_year(parts[0], line);
			let to = if parts.len() > 1 { timeline_year(parts[1], line) } else { () };
			out.push(#{ name: name, from: from, to: to });
		}
	} else if type_of(given) == "array" {
		for e in given {
			if type_of(e) != "map" || !("name" in e) || !("from" in e) {
				throw "timeline: each entry should be a map #{ name, from, to }";
			}
			out.push(#{ name: e.name, from: e.from, to: e.to ?? () });
		}
	} else {
		throw "timeline: entries should be text, an entry a line, or an array of #{ name, from, to }";
	}
	for e in out {
		if type_of(e.from) != "i64" && type_of(e.from) != "f64" { throw `timeline: ${e.name}'s from should be a year`; }
		if e.to != () && e.to < e.from { throw `timeline: ${e.name} ends (${e.to}) before it starts (${e.from})`; }
	}
	out
}

// Text without spaces at either end.
fn timeline_trimmed(text) {
	let t = text;
	t.trim();
	t
}

// A year, written as a whole number.
fn timeline_year(text, line) {
	let year = timeline_trimmed(text);
	if year == "" || !year.to_chars().all(|c| c >= '0' && c <= '9' || c == '-') {
		throw `timeline: '${line}' should give its years as whole numbers, as Ezra: 1020-1093`;
	}
	parse_int(year)
}

// A canvas moved so what's on it is centred on (0, 0).
fn timeline_centred(c) {
	let b = c.bounds();
	c.translate_by(vec2(-b.center.x, -b.center.y))
}

fn render(o, i) {
	let down = o.direction == "down";
	if !down && o.direction != "across" {
		throw `timeline: 'direction' should be down or across, got ${o.direction}`;
	}
	let entries = timeline_entries(i.entries);
	if entries.len() == 0 { throw "timeline: there are no entries"; }
	let step = o.step.to_float();
	let first = o.from.to_float();
	let last = o.to.to_float();
	if o.from == 0 && o.to == 0 {
		first = entries.reduce(|least, e| min(least, e.from.to_float()), 1e12);
		last = entries.reduce(|most, e| max(most, (e.to ?? e.from).to_float()), -1e12);
		first = (first / step).floor() * step;
		last = (last / step).ceiling() * step;
		if last <= first { last = first + step; }
	}
	let per_year = o.length / (last - first);
	let _first = first;
	let _per_year = per_year;
	let along = |year| (year.to_float() - _first) * _per_year;
	// Each entry's name and last year about (0, 0), and the stretch of the
	// scale it takes, name and all.
	let sorted = entries;
	sorted.sort(|a, b| if a.from < b.from { -1 } else if a.from > b.from { 1 } else { 0 });
	let lanes = [];
	let placed = [];
	let name_room = o.lane - o.gap;
	for e in sorted {
		let name = write_block(markdown(e.name), vec2(0, 0), if down { name_room } else { 1000.0 }, i.name_style).canvas;
		// The start year in brackets, under the name.
		let nb = name.bounds();
		let first_year = write_line(`(${e.from}${o.suffix})`, vec2(0, 0), i.year_style);
		let fb = first_year.bounds();
		if down {
			name.add(first_year.translate_by(vec2(nb.center.x - fb.center.x, nb.max.y + o.gap / 3.0 - fb.min.y)));
		} else {
			name.add(first_year.translate_by(vec2(nb.max.x + o.gap / 2.0 - fb.min.x, nb.center.y - fb.center.y)));
		}
		name = timeline_centred(name);
		let nb = name.bounds();
		let end = ();
		let eb = #{ width: 0.0, height: 0.0 };
		if e.to != () {
			end = timeline_centred(write_line(`(${e.to}${o.suffix})`, vec2(0, 0), i.year_style));
			eb = end.bounds();
		}
		let start = along.call(e.from);
		let stop = along.call(e.to ?? e.from);
		let lo = 0.0;
		let hi = 0.0;
		if down {
			lo = start - nb.height - o.gap / 2.0;
			hi = stop + eb.height + o.gap / 2.0;
		} else {
			lo = start;
			hi = max(stop + eb.width + o.gap, start + nb.width);
		}
		// The first lane free from lo on.
		let lane = -1;
		for k in 0..lanes.len() {
			if lanes[k] + o.gap <= lo { lane = k; break; }
		}
		if lane < 0 { lanes.push(-1e12); lane = lanes.len() - 1; }
		lanes[lane] = hi;
		placed.push(#{ e: e, name: name, nb: nb, end: end, eb: eb, start: start, stop: stop, lane: lane });
	}
	let years = new_canvas();
	let art = new_canvas();
	// Room for the years' labels beside the scale.
	let label_room = 0.0;
	let labels = [];
	let year = first;
	while year <= last + 0.5 {
		let label = timeline_centred(write_line(`${year.to_int()}${o.suffix}`, vec2(0, 0), i.year_style));
		label_room = max(label_room, if down { label.bounds().width } else { label.bounds().height });
		labels.push([year, label]);
		year += step;
	}
	label_room += 2.0 * o.gap;
	let breadth = label_room + lanes.len().to_float() * o.lane;
	let rules = new_path();
	for pair in labels {
		let t = along.call(pair[0]);
		// A rule at each step, and a dashed one halfway to the next.
		let half = along.call(pair[0] + step / 2.0);
		if down {
			years.add(pair[1].translate_by(vec2(label_room / 2.0 - o.gap / 2.0, t)));
			if o.ruled {
				rules.append(new_line(vec2(label_room, t), vec2(breadth, t)));
				if pair[0] < last { rules.append(new_line(vec2(label_room, half), vec2(breadth, half)).dashed(4.0, 4.0)); }
			}
		} else {
			years.add(pair[1].translate_by(vec2(t, label_room / 2.0 - o.gap / 2.0)));
			if o.ruled {
				rules.append(new_line(vec2(t, label_room), vec2(t, breadth)));
				if pair[0] < last { rules.append(new_line(vec2(half, label_room), vec2(half, breadth)).dashed(4.0, 4.0)); }
			}
		}
	}
	art.add(rules, i.rule_style.style);
	let bars = new_path();
	let dots = new_path();
	for p in placed {
		let middle = label_room + (p.lane.to_float() + 0.5) * o.lane;
		if down {
			art.add(p.name.translate_by(vec2(middle, p.start - p.nb.height / 2.0 - o.gap / 4.0)));
			if p.e.to == () {
				dots.append(new_circle(vec2(middle, p.start + o.bar), o.bar));
			} else {
				bars.append(new_line(vec2(middle, p.start), vec2(middle, p.stop)));
				art.add(p.end.translate_by(vec2(middle, p.stop + p.eb.height / 2.0 + o.gap / 4.0)));
			}
		} else {
			let row = label_room + (p.lane.to_float() + 0.5) * o.lane;
			art.add(p.name.translate_by(vec2(p.start + p.nb.width / 2.0, row - o.bar - p.nb.height / 2.0)));
			if p.e.to == () {
				dots.append(new_circle(vec2(p.start, row), o.bar));
			} else {
				bars.append(new_line(vec2(p.start, row), vec2(p.stop, row)));
				art.add(p.end.translate_by(vec2(p.stop + o.gap / 2.0 + p.eb.width / 2.0, row)));
			}
		}
	}
	// Bars as thick as bar: each a narrow band laid flat.
	let bar_style = i.bar_style.style;
	art.add(bars.offset(o.bar / 2.0).flood(bar_style));
	art.add(bars, bar_style);
	art.add(dots.flood(bar_style));
	years.add(art);
	let size = if down { [breadth, o.length] } else { [o.length, breadth] };
	let shrink = min(1.0, min(o.width / size[0], o.height / (size[1] + 60.0)));
	if shrink < 1.0 { years.scale_by(vec2(shrink, shrink)); }
	// Room above (or left) for the first names.
	let _down = down;
	let first_name = placed.reduce(|most, p| max(most, if _down { p.nb.height } else { 0.0 }), 0.0);
	years.translate_by(if down { vec2(0, (first_name + o.gap) * shrink) } else { vec2(0, 0) })
}

fn example() {
	#{
		entries: "Catherine of Dalbrook: 612-698\nMarcus the Bloody: 655-731\nEverard the Kind: 690-770\n"
			+ "Alys the Younger: 720-760\nThe Burning: 790\nRonan the Pale: 760-840\nVeloria of Ewell: 805-880",
	}
}
