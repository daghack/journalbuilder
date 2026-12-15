// Labels for a figure, as diagrams in the old books carry them: a column
// of names, each at the height of what it names, pushed apart so none
// overlap; labels set round their points wherever they're clear of each
// other and of the drawing (an avoidance tree), with leader lines; rules
// across a page that break round the figure, labelled at their ends; and
// rows of colour swatches. Each takes its pens and text in o: pen
// (near-black ink, for leaders, rules and outlines) and text (text
// settings: plain, near-black).
// import "lib/callouts" as callouts;
//   page.add(callouts::aligned([vec2(300, 120), vec2(310, 140)], ["Spirit", "Wisdom"], 120, #{}));

// The pens and text the rest draw with, over what o gives.
fn pens(o) {
	let _ink = o.ink ?? "#2b1d12";
	let _hand = new_handwriting_style();
	let steady = |width| new_style(new_brush_style(_ink, "Ink Pen", #{ brush_size: width, min_pressure: 0.6, max_pressure: 0.9, pressure_profile: "constant" }), _hand);
	#{
		pen: o.pen ?? steady.call(1.0),
		text: o.text ?? #{ style: steady.call(1.1), type: new_type_style(glyphset("plain"), 18.0) },
	}
}

// A text's canvas, centred on (0, 0).
fn written(text, settings) {
	let c = write_line(text, vec2(0, 0), settings);
	let b = c.bounds();
	c.translate_by(vec2(-b.center.x, -b.center.y))
}

// aligned: labels in a column at x, each as high as its point (points[k] for
// labels[k]) as the others let it be: none closer than o.gap (6) to the
// next, the lot moved as little as they can be. Set by o.align: "right"
// ends each at x, "left" starts each there. With o.leaders (false), a line
// from each label's end, o.gap clear of it, to its point, stopping
// o.clear (4) short. A canvas.
fn aligned(points, labels, x, o) {
	let o = #{ gap: 6.0, align: "right", leaders: false, clear: 4.0 } + o;
	if points.len() != labels.len() { throw `callouts::aligned: ${points.len()} points for ${labels.len()} labels`; }
	let p = pens(o);
	let items = [];
	for k in 0..labels.len() {
		let c = written(labels[k], p.text);
		let b = c.bounds();
		items.push(#{ k: k, c: c, h: b.height, w: b.width, want: points[k].y, y: points[k].y });
	}
	items.sort(|a, b| if a.want < b.want { -1 } else if a.want > b.want { 1 } else { 0 });
	// Spread: clusters that overlap are moved together, each to the mean
	// of where its labels want to be, until none overlap.
	let moved = true;
	let rounds = 0;
	while moved && rounds < 200 {
		moved = false;
		rounds += 1;
		for k in 1..items.len() {
			let a = items[k - 1];
			let b = items[k];
			let need = (a.h + b.h) / 2.0 + o.gap;
			let have = b.y - a.y;
			if have < need - 0.01 {
				let push = (need - have) / 2.0;
				items[k - 1].y -= push;
				items[k].y += push;
				moved = true;
			}
		}
	}
	let c = new_canvas();
	let leaders = new_path();
	for it in items {
		let dx = if o.align == "left" { x + it.w / 2.0 } else { x - it.w / 2.0 };
		c.add(it.c.translate_by(vec2(dx, it.y)));
		if o.leaders {
			let target = points[it.k];
			let from = if o.align == "left" { vec2(x - o.gap, it.y) } else { vec2(x + o.gap, it.y) };
			let d = target - from;
			if d.length() > o.clear {
				leaders.append(new_line(from, target - d.normalized() * o.clear));
			}
		}
	}
	if o.leaders { c.add(leaders, p.pen); }
	c
}

// Whether a box (its middle, half its width and height) is clear of the
// tree: its corners, edges' middles and middle all unblocked.
fn clear_box(tree, at, half) {
	for u in [-1.0, 0.0, 1.0] {
		for v in [-1.0, 0.0, 1.0] {
			if tree.blocks(at + vec2(u * half.x, v * half.y)) { return false; }
		}
	}
	true
}

// around: labels round their points (points[k] for labels[k]), each set at the
// first of eight places round its point, o.distance (26) off, then twice
// as far, whose box is clear of `tree` (an avoidance tree: the figure, and
// what else to keep clear of) and of the labels set before it, which are
// added to the tree as they're set. With o.leaders (true), a line from
// each point toward its label, stopping o.clear (3) short of both. A
// label with no clear place is set to the point's right. A canvas.
fn around(points, labels, tree, o) {
	let o = #{ distance: 26.0, leaders: true, clear: 3.0, margin: 4.0 } + o;
	if points.len() != labels.len() { throw `callouts::around: ${points.len()} points for ${labels.len()} labels`; }
	let p = pens(o);
	let c = new_canvas();
	let leaders = new_path();
	// Right first, then the other sides, then the corners.
	let ways = [vec2(1, 0), vec2(-1, 0), vec2(0, -1), vec2(0, 1), vec2(1, -1), vec2(-1, -1), vec2(1, 1), vec2(-1, 1)];
	for k in 0..labels.len() {
		let label = written(labels[k], p.text);
		let b = label.bounds();
		let half = vec2(b.width / 2.0 + o.margin, b.height / 2.0 + o.margin);
		let at = ();
		for reach in [o.distance, o.distance * 2.0] {
			for w in ways {
				// The box's edge reach away from the point, along w.
				let place = points[k] + vec2(w.x * (reach + half.x), w.y * (reach + half.y));
				if clear_box(tree, place, half) { at = place; break; }
			}
			if at != () { break; }
		}
		if at == () { at = points[k] + vec2(o.distance + half.x, 0); }
		let placed = label.translate_by(at);
		c.add(placed);
		tree.add(placed, #{ margin: o.margin });
		if o.leaders {
			// From the point to the box's nearest edge.
			let edge = vec2(max(at.x - half.x, min(points[k].x, at.x + half.x)), max(at.y - half.y, min(points[k].y, at.y + half.y)));
			let d = edge - points[k];
			if d.length() > 2.0 * o.clear {
				leaders.append(new_line(points[k] + d.normalized() * o.clear, edge - d.normalized() * o.clear));
			}
		}
	}
	if o.leaders {
		c.add(leaders, p.pen);
		tree.add(leaders, #{ margin: o.margin });
	}
	c
}

// across: a rule from x0 to x1 at y, broken where it would cross o.avoid (a
// closed path, or (), kept o.clear (8) away from), labelled: o.left and
// o.right (text) under its ends, o.over (text, in o.small: plain at 11)
// on it at its start. A canvas.
fn across(y, x0, x1, o) {
	let o = #{ clear: 8.0, gap: 5.0 } + o;
	let p = pens(o);
	let line = new_line(vec2(x0, y), vec2(x1, y));
	if o.avoid != () {
		line.erase_inside(o.avoid.copy().offset(o.clear));
	}
	let c = new_canvas().add(line, p.pen);
	if o.left != () {
		let t = written(o.left, p.text);
		let b = t.bounds();
		c.add(t.translate_by(vec2(x0 + b.width / 2.0, y + o.gap + b.height / 2.0)));
	}
	if o.right != () {
		let t = written(o.right, p.text);
		let b = t.bounds();
		c.add(t.translate_by(vec2(x1 - b.width / 2.0, y + o.gap + b.height / 2.0)));
	}
	if o.over != () {
		let small = o.small ?? (p.text + #{ type: new_type_style(glyphset("plain"), 11.0) });
		let t = written(o.over, small);
		let b = t.bounds();
		c.add(t.translate_by(vec2(x0 + o.gap + b.width / 2.0, y - o.gap / 2.0 - b.height / 2.0)));
	}
	c
}

// swatches: a row of colour swatches from `at` (the first's top left): a square
// o.size (24) across for each colour (a colour, as brush styles take),
// o.gap (6) apart, laid flat in it and outlined in o.pen, each colour's
// name (o.names, an array, or none; "" for none) under it, the row spread
// to fit the widest. With o.across (true) the row runs right, else down,
// the names beside the squares. A canvas.
fn swatches(colors, at, o) {
	let o = #{ size: 24.0, gap: 6.0, across: true } + o;
	let p = pens(o);
	let c = new_canvas();
	// Names first: a row runs wide enough apart for the widest.
	let names = [];
	let room = o.size;
	for k in 0..colors.len() {
		let name = ();
		if o.names != () && k < o.names.len() && o.names[k] != "" {
			name = written(o.names[k], p.text);
			if o.across { room = max(room, name.bounds().width); }
		}
		names.push(name);
	}
	for k in 0..colors.len() {
		let step = k * (room + o.gap);
		let corner = if o.across { at + vec2(step + (room - o.size) / 2.0, 0) } else { at + vec2(0, step * (o.size + o.gap) / (room + o.gap)) };
		let middle = corner + vec2(o.size / 2.0, o.size / 2.0);
		let square = new_rectangle(middle, o.size, o.size);
		let wash = new_style(new_brush_style(colors[k], "Ink Pen", #{ brush_size: 1.0 }), new_handwriting_style());
		c.add(square.flood(wash));
		c.add(square, p.pen);
		if names[k] != () {
			let b = names[k].bounds();
			if o.across {
				c.add(names[k].translate_by(middle + vec2(0, o.size / 2.0 + o.gap / 2.0 + b.height / 2.0)));
			} else {
				c.add(names[k].translate_by(middle + vec2(o.size / 2.0 + o.gap + b.width / 2.0, 0)));
			}
		}
	}
	c
}
