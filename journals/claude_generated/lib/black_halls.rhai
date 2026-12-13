// The Black Halls: what only its last draft draws with: the web of
// threads hung through the halls, the spiral of writing wound in to the
// middle, the gold glosses and the turned binding. The halls themselves
// are iso:: scenes built with lib/halls; the inks, the notebook and the
// pens it shares with its drafts are in lib/black_halls_common.
// import "lib/black_halls" as halls;

import "lib/inks" as inks;
import "lib/chance" as chance;
import "lib/shapes" as shapes;
import "lib/engraving" as engraving;
import "lib/leaves" as leaves;
import "lib/black_halls_common" as common;

// ---- the web ----

// The traveller's thread: red, the one straight thing in the halls; and
// the others' threads, faded to what's left of their colours.
fn thread_red() { "#a8301e" }
fn faded() { ["#5e6f86", "#86793e", "#5c7a5a", "#7a5c76", "#8a6a4e", "#55625f", "#93644a"] }

// A thread's pen: a twisted cord `w` wide in `colour`.
fn thread_pen(colour, w) {
	new_style(new_brush_style(colour, "Twisted Cord", #{ brush_size: w, min_pressure: 0.75, max_pressure: 0.9, pressure_profile: "constant", color_jitter: 0.04 }),
		new_handwriting_style(#{ stroke_warp: 0.5, stroke_warp_length: 90.0 }))
}

// A thread hung through `points` (on the page): a smooth curve through
// them, each span sagging `sag` of its length (0.04) down the page.
fn hung(points, sag) {
	let pts = [points[0]];
	for i in 1..points.len() {
		let a = points[i - 1];
		let b = points[i];
		pts.push((a + b) / 2.0 + vec2(0.0, a.distance(b) * sag));
		pts.push(b);
	}
	new_curve(pts)
}

// Keeps what's on `canvas` inside the closed `region` alone. Gives it.
fn clip_to(canvas, region) {
	canvas.keep_bare(new_rectangle(vec2(600, 800), 8000, 8000).subtract(region))
}

// A text wound in toward `centre`, clockwise from straight up (o.start,
// radians clockwise from there, 0), its first turn `r` out, each turn
// inside the last and its glyphs smaller as the turn is: one long line,
// wrapped round by the logarithm, which keeps every glyph's shape.
// `parts` is an array of [text, ink]; `hand` a function |shrink, ink|
// giving the hand to write with where the glyphs come out `shrink` times
// their size (`o.size`, 40), so its pen can thin with them. It's written
// a few words at a time, each run with its own hand, until the turns are
// `o.least` (4) across. Gives #{ canvas, turns: how many turns it took,
// inner: the last turn's radius }.
fn spiral_in(parts, centre, r, hand, o) {
	let size = o.size ?? 40.0;
	let lh = size * (o.line_height ?? 1.25);
	let k = lh / (2.0 * PI() * r);
	let a0 = o.start ?? 0.0;
	let least = o.least ?? 4.0;
	let space = size * 0.32;
	// The spiral a turn a line height in from the last, the glyphs
	// shrinking with it: shrink, rho / r, falls as a line, s k / (r q),
	// with the length along it.
	let q = (1.0 + k * k).sqrt();
	let _per = k / (r * q);
	// out to where the hand turns fine, and in from there
	let outer = [];
	let inner = [];
	let x = 0.0;
	let step = 3.0;
	loop {
		let shrink = (-k * x / r).exp();
		if r * shrink < least { break; }
		let phi = a0 + x / r;
		let p = centre + vec2(phi.sin(), -phi.cos()) * (r * shrink);
		if shrink >= 0.25 { outer.push(p); } else { if inner.is_empty() { inner.push(outer[-1]); } inner.push(p); }
		x += step / shrink.sqrt();
	}
	let ways = [new_polyline(outer), new_polyline(inner)];
	let fine_from = ways[0].length();
	let scale = |d| 1.0 - d * _per;
	let inner_scale = |d| 1.0 - (d + fine_from) * _per;
	let out = new_canvas();
	let at = 0.0;
	for part in parts {
		let rest = part[0];
		// the outer turns, then the inner, the rest going on in
		if at < fine_from {
			let w = ways[0].write_along(rest, hand.call(true, part[1]) + #{ scale_along: scale, from: at });
			out.add(w.canvas);
			rest = w.rest;
			at = if rest == "" { w.length + space * (1.0 - w.length * _per) } else { fine_from };
		}
		if rest != "" {
			let w = ways[1].write_along(rest, hand.call(false, part[1]) + #{ scale_along: inner_scale, from: at - fine_from });
			out.add(w.canvas);
			at = fine_from + w.length + space * (1.0 - (fine_from + w.length) * _per);
		}
	}
	let shrink = max(1.0 - at * _per, 1e-3);
	let turns = -(r / k) * shrink.ln() / (2.0 * PI() * r);
	#{ canvas: out, turns: turns, inner: r * shrink }
}

// Gold that shows in the dark: a fine pen of lamp-gold, pressed hard.
fn gold_hand(size) {
	#{
		style: new_style(new_brush_style(common::gold(), "Ink Pen", #{ brush_size: size * 0.06, min_pressure: 0.7, max_pressure: 0.9, pressure_profile: "constant", color_jitter: 0.03 }),
			new_handwriting_style(#{ glyph_rotation_jitter: 0.02, glyph_position_jitter: [size * 0.02, size * 0.02] })),
		type: new_type_style(glyphset("plain"), size, #{ glyph_tracking: 0.12 }),
		paragraph: new_paragraph_style(#{ line_height: 1.3 }),
	}
}

// The halls' letters as the traveller learned them, a few to a page: each
// letter of `letters` (a string) in the halls' hand, "=", and the letter
// in the traveller's, in a column from `at` down, `size` high. As a canvas.
fn gloss(letters, at, size, ink) {
	let c = new_canvas();
	let y = at.y;
	for ch in letters.chars() {
		let l = `${ch}`;
		c.add(write_line(l, vec2(at.x, y), leaves::wall_hand(size, ink)));
		c.add(write_line("= " + l, vec2(at.x + size * 1.3, y), leaves::note_hand(size * 0.9, ink)));
		y += size * 1.5;
	}
	c
}

// The leaf bound as halls::bind binds it, then turned over: the page
// upside down, as the glass is turned when its sand has run.
fn bind_turned(leaf, account, o) {
	let oo = #{ size: 17.0, density: 0.5 } + o;
	let area = new_rectangle(leaf.size / 2.0, leaf.size.x - 100, leaf.size.y - 100);
	let page = new_canvas();
	page.add(leaf.under);
	if account != "" { page.add(leaves::wall(account, area, leaf.avoid, leaves::wall_hand(oo.size, leaf.ink), oo)); }
	page.add(leaf.figures);
	page.add(leaf.over);
	page.rotate_around(leaf.size / 2.0, PI());
	new_page(#{ name: leaf.name, size: leaf.size }).add(page)
}
