// The Black Halls, third draft: what only it draws with: its pallid inks
// and what watches, pale in the dark. The halls themselves are iso::
// scenes built with lib/halls; the inks, the notebook, the sand and the
// scenes it shares with the second draft are in lib/black_halls_common.
// import "lib/black_halls_third_draft" as halls;

import "lib/inks" as inks;
import "lib/chance" as chance;
import "lib/shapes" as shapes;
import "lib/engraving" as engraving;
import "lib/leaves" as leaves;
import "lib/halls" as build;
import "lib/black_halls_common" as common;

// ---- inks ----

// What lives in the dark: the pallor of something the sun's never
// touched, a little green; and the light along its edges.
fn pallid() { "#a7b1a0" }
fn pallid_edge() { "#e9e6cc" }
// Old bronze.
fn verdigris() { "#3f7a6a" }

// ---- what watches ----

// Something pale in the dark, barely: `shape` (on the page) laid solid
// in `colour` (a grey a little lighter than the dark it's in), edged
// thinly in a darker one, the points `glints` (knuckles, an eye's wet)
// left bare. Cut what's under it back from it first:
// canvas.keep_bare(shape). As a canvas. o: edge ("#2e2822"), each (the
// shape's parts, edged one by one), rim (a colour: their edges lit in it,
// the light along a wet skin, instead).
fn pale(shape, colour, glints, o) {
	let c = new_canvas();
	if shape.is_empty { return c; }
	c.add(inks::solid(shape, 1.4), inks::fill(colour, 1.4));
	c.add(o.each ?? shape, new_style(new_brush_style(o.rim ?? o.edge ?? "#2e2822", "Ink Pen", #{ brush_size: if o.rim != () { 0.3 } else { 0.35 }, min_pressure: 0.4, max_pressure: 0.74, pressure_profile: "taper", pressure_wander: 0.3 }), new_handwriting_style(#{ stroke_warp: 0.3, stroke_warp_length: 30.0 })));
	let lit = new_path();
	for q in glints { lit.append(new_circle(q, 0.8)); }
	if !lit.is_empty { c.keep_bare(lit); }
	c
}

