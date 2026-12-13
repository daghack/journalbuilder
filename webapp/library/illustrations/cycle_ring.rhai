// cycle_ring: a rearrangement drawn as its signs round a ring, an arrow
// from each sign to the one it becomes, bowed so two signs that trade
// places get an arrow each. A sign that stays has a small ring beside it.
// The cycles' arrows alternate between two inks, so each cycle reads as
// one. One canvas, the ring's top-left corner at its origin.
//
// Draws rearrangement (what each sign becomes, sign 0's first: a lock
// value of symbols or an array) with symbol_set's marks (unwired,
// seven_signs; an error when it has more signs than the set), in the
// set's own styles or with restyle_set in glyph_style's pen, the arrows
// in line_style's and alt_style's (unwired, ink pens in line_ink and
// alt_ink). radius is the ring's, 0 for one from the size and signs.

import "lib/symbol_rings" as rings;

fn options() {
	#{
		radius: 0.0, size: 0.0, bend: 0.2, editor: "",
		restyle_set: false, glyph_ink: "#2b1d12", line_ink: "#2b1d12", alt_ink: "#8b1a1a",
	}
}

fn inputs(o) {
	#{ rearrangement: "Any", symbol_set: "SymbolSet", glyph_style: "TextStyle", line_style: "TextStyle", alt_style: "TextStyle" }
}

fn fallbacks(o) {
	let hand = new_handwriting_style();
	#{
		symbol_set: symbol_set("seven_signs"),
		glyph_style: #{ style: new_style(new_brush_style(o.glyph_ink, "Ink Pen", #{ brush_size: 2.2, min_pressure: 0.4, max_pressure: 0.8 }), hand) },
		line_style: #{ style: new_style(new_brush_style(o.line_ink, "Ink Pen", #{ brush_size: 1.4, min_pressure: 0.4, max_pressure: 0.8 }), hand) },
		alt_style: #{ style: new_style(new_brush_style(o.alt_ink, "Ink Pen", #{ brush_size: 1.4, min_pressure: 0.4, max_pressure: 0.8 }), hand) },
	}
}

// An arrow from p to q, bowed to its left by bend of its length, its ends
// drawn back a little so arrows meeting at a sign don't touch.
fn cycle_arrow(from, to, bend, head) {
	let p = from + (to - from) * 0.1;
	let q = to - (to - from) * 0.1;
	let d = q - p;
	let side = vec2(d.y, -d.x) * bend;
	let control = (p + q) * 0.5 + side;
	let along = (q - control).normalized();
	new_path().move_to(p).quad_to(control, q).append(rings::arrowhead(q, along, head))
}

fn render(o, i) {
	let set = i.symbol_set;
	let sigma = [];
	for k in 0..i.rearrangement.len() { sigma.push(i.rearrangement[k]); }
	let n = sigma.len();
	if n < 2 || n > set.base {
		throw `cycle_ring: a rearrangement of 2 signs or more, at most the set's ${set.base}, got ${n}`;
	}
	let cycles = permutation::cycles(sigma);
	let size = if o.size > 0.0 { o.size } else { set.size };
	let radius = if o.radius > 0.0 { o.radius } else { (size * 1.8 * n / (2.0 * PI())).max(size * 2.0) };
	let settings = #{ type: #{ glyph_scale: size } };
	if o.restyle_set { settings.style = i.glyph_style.style; }
	let middle = vec2(radius + size, radius + size);
	let c = new_canvas();
	let toward = |x| { let a = x * 2.0 * PI() / n - PI() / 2.0; vec2(a.cos(), a.sin()) };
	for x in 0..n {
		let mark = write_at(set.text([x]), middle + toward.call(x) * radius, settings);
		if o.editor != "" { mark = mark.commit_to_editor(`${o.editor}_${x}`); }
		c.add(mark);
	}
	let inner = radius - size * 0.75;
	let pens = [i.line_style.style, i.alt_style.style];
	let moved = 0;
	for cycle in cycles {
		if cycle.len() == 1 {
			let x = cycle[0];
			c.add(new_circle(middle + toward.call(x) * (inner - size * 0.1), size * 0.16), pens[0]);
			continue;
		}
		let arrows = new_path();
		for x in cycle {
			let p = middle + toward.call(x) * inner;
			let q = middle + toward.call(sigma[x]) * inner;
			arrows.append(cycle_arrow(p, q, o.bend, size * 0.28));
		}
		c.add(arrows, pens[moved % 2]);
		moved += 1;
	}
	c
}

fn example() {
	#{ rearrangement: [2, 6, 1, 5, 4, 3, 0] }
}
