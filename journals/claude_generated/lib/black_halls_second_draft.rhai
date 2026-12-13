// The Black Halls, second draft: what only it draws with: its leaf of the
// notebook and what watches, pale in the dark. The halls themselves are
// iso:: scenes built with lib/halls; the inks, the sand and the scenes it
// shares with the third draft are in lib/black_halls_common.
// import "lib/black_halls_second_draft" as halls;

import "lib/inks" as inks;
import "lib/chance" as chance;
import "lib/shapes" as shapes;
import "lib/engraving" as engraving;
import "lib/leaves" as leaves;
import "lib/halls" as build;
import "lib/black_halls_common" as common;

// ---- the notebook ----

// A leaf of the notebook (leaves::leaf): tea-stained and foxed, never
// burnt, the grit of the halls in its gutter. o as leaves::leaf takes it,
// and grit (1, how much sand).
fn leaf(name, seed, o) {
	let l = leaves::leaf(name, seed, #{
		ink: common::ink(), tea: [112, 84, 46], stain_size: [130, 90], stain_strength: [0.1, 0.07],
		fox: [122, 90, 46], foxing: 130, foxing_margin: 40, burn: 0.0,
	} + o);
	l.over.add(common::grit(l.size, seed, o.grit ?? 1.0));
	l
}

// ---- what watches ----

// Something pale in the dark, barely: `shape` (on the page) laid solid
// in `colour` (a grey a little lighter than the dark it's in), edged
// thinly in a darker one, the points `glints` (knuckles, an eye's wet)
// left bare. Cut what's under it back from it first:
// canvas.keep_bare(shape). As a canvas. o: edge ("#2e2822").
fn pale(shape, colour, glints, o) {
	let c = new_canvas();
	c.add(inks::solid(shape, 1.4), inks::fill(colour, 1.4));
	c.add(o.each ?? shape, new_style(new_brush_style(o.edge ?? "#2e2822", "Ink Pen", #{ brush_size: 0.35, min_pressure: 0.4, max_pressure: 0.74, pressure_profile: "taper", pressure_wander: 0.3 }), new_handwriting_style(#{ stroke_warp: 0.3, stroke_warp_length: 30.0 })));
	let lit = new_path();
	for q in glints { lit.append(new_circle(q, 0.8)); }
	if !lit.is_empty { c.keep_bare(lit); }
	c
}

