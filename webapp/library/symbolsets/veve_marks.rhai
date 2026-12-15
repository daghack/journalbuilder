// veve_marks: eight marks from vévés (lib/veve), to set among words or
// round a sigil: a knobbed cross (0), a crow's foot (1), a fork (2), a
// fern (3), a ring hung with ticks (4), a dot (5), a cup hung with fringe
// (6) and a ring of dots (7), each drawn in heavy ink to fill its glyph's
// box, standing up it and turned as the glyph is. Option: ink.

import "lib/inks" as inks;
import "lib/veve" as veve;

fn options() {
	#{ ink: "#2b1d12" }
}

fn symbols(o) {
	#{ glyphset: "plain", glyph: "O", count: 8, size: 18.0 }
}

fn draw(o, symbol, glyph) {
	let r = glyph.scale / 2.0;
	let at = glyph.position;
	let a = glyph.rotation;
	// Up the glyph, and that way's angle.
	let up = vec2(a.sin(), -a.cos());
	let rise = a - PI() / 2.0;
	let c = new_canvas();
	let pen = inks::band(o.ink, max(r * 0.07, 0.6));
	if symbol == 0 {
		c.add(veve::cross(at, r * 1.9, a), pen);
	} else if symbol == 1 {
		c.add(veve::trefoil(at - up * (r * 0.85), r * 1.55, rise), pen);
	} else if symbol == 2 {
		c.add(veve::fork(at - up * r, r * 1.9, rise), pen);
	} else if symbol == 3 {
		c.add(veve::fern(at - up * r, at + up * r, #{ count: 4, length: r * 0.62, spread: 0.6, bare: 0.2 }), pen);
	} else if symbol == 4 {
		let ring = new_circle(at, r * 0.5);
		c.add(ring, pen).add(veve::fringe(ring, #{ gap: r * 0.42, length: r * 0.4 }), pen);
	} else if symbol == 5 {
		c.add(new_circle(at, r * 0.42).flood(pen));
	} else if symbol == 6 {
		let cup = new_arc(at - up * (r * 0.25), r * 0.6, a, a + PI());
		c.add(cup, pen).add(veve::fringe(cup, #{ gap: r * 0.3, length: r * 0.35 }), pen);
	} else {
		c.add(veve::dots(new_circle(at, r * 0.72), #{ gap: r * 0.38, size: r * 0.13 }).flood(pen));
	}
	c
}
