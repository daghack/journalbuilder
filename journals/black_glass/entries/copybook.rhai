// Night the third: the snow caught on her black velvet, as their mother
// taught them, every flake one of the drowned girl's snow letters, falling
// in order like a child writing: I AM THE ONE WHO SANG. ASK AUREL WHY SHE
// NEVER SINGS NOW. Pinned over the velvet's corner, the twins' copybook
// leaf from when they were nine: the snow letters of their two names (the
// seven she knows), the name-cipher rule with Sela's worked under it, the
// two signatures (Sela's written backwards, as she wrote then, with her
// left hand), and their drawing of the two of them from behind, holding
// hands, one pair of red mittens between them, Sela the left and Ione the
// right.

import "lib/inks" as inks;
import "lib/shapes" as shapes;
import "lib/leaves" as leaves;
import "lib/chance" as chance;
import "lib/story" as story;
import "lib/black_glass" as bg;

const INK = bg::ink();
const CHILD = "#4a4038";
seed(131);

let leaf = bg::leaf("copybook", 21);
bg::heading(leaf, story::night("copybook"), 0.625, story::ice_moon("copybook"));
let words = new_canvas();
words.add(bg::note(story::text("copybook"), vec2(110, 196), 980, 25.0));

// ---- the copybook leaf, pinned over the velvet's corner ----

let SLIP = vec2(116, 880);
const SW = 720.0;
const SH = 640.0;
const TILT = -0.022;
let slip_centre = SLIP + vec2(SW / 2.0, SH / 2.0);
// its left edge a little torn where it came out of the book
let edge = [];
for j in 0..=30 { edge.push(vec2(SLIP.x + 3.0 * chance::either_way(7, j, 1) + 2.0 * (j % 2), SLIP.y + SH * j / 30.0)); }
let slip = shapes::closed([SLIP + vec2(SW, 0), SLIP + vec2(SW, SH)] + shapes::reversed(edge));
slip.rotate_around(slip_centre, TILT);

let page_bits = new_canvas();
let child = |text, at, size| { page_bits.add(write_line(text, at, bg::child_hand(size))); };
let child_block = |text, at, width, size| { page_bits.add(write_block(text, at, width, bg::child_hand(size)).canvas); };
let book = story::copybook();
// copybook ruling, faint, and a margin
let ruling = new_path();
for k in 1..23 { ruling.append(new_line(SLIP + vec2(8, 28.0 * k + 6.0), SLIP + vec2(SW - 6, 28.0 * k + 6.0))); }
page_bits.add(ruling, inks::fine("#a3b1bf", 0.42));
page_bits.add(new_line(SLIP + vec2(34, 6), SLIP + vec2(34, SH - 6)), inks::fine("#8496a8", 0.6));
child.call(book.title, SLIP + vec2(56, 58), 40.0);
child_block.call(book.snow, SLIP + vec2(56, 92), SW - 90, 22.0);
// the seven snow letters she knows, as their names
let known = [["SELA", 0.0], ["IONE", 344.0]];
for pair in known {
	for (ch, k) in pair[0].chars() {
		let c = SLIP + vec2(100.0 + pair[1] + 76.0 * k, 196.0);
		page_bits.add(bg::flake_ink(bg::flake(ch, c, 25.0, 0.08 * chance::either_way(3, k, 1)), CHILD, 1.5));
		page_bits.add(leaves::centred(ch.to_string(), c + vec2(0, 46), bg::child_hand(24.0)));
	}
}
child_block.call(book.cipher, SLIP + vec2(56, 284), SW - 90, 21.0);
// Sela's, worked under it
let plain = bg::ABC();
let keyed = story::key_alphabet(story::sister());
for k in 0..26 {
	let x = SLIP.x + 72.0 + 23.0 * k;
	page_bits.add(leaves::centred(plain.sub_string(k, 1), vec2(x, SLIP.y + 424), bg::child_hand(19.0)));
	page_bits.add(leaves::centred(keyed.sub_string(k, 1), vec2(x, SLIP.y + 454), bg::child_hand(19.0)));
}
page_bits.add(new_line(SLIP + vec2(60, 439), SLIP + vec2(670, 439)), inks::fine(CHILD, 0.6));
child.call("SELA", SLIP + vec2(56 + 23 * 26 + 14, 462), 15.0);

// the signatures: Sela's backwards, Ione's the right way round
let sig = |size| {
	let h = bg::her_hand(size);
	h.style = new_style(new_brush_style(CHILD, "Rough Ink", size * 0.04, #{ min_pressure: 0.45, max_pressure: 0.75, pressure_profile: "taper", color_jitter: 0.05 }),
		new_handwriting_style(#{ glyph_rotation_jitter: 0.07, glyph_position_jitter: [size * 0.04, size * 0.06], glyph_scale_jitter: 0.08, baseline_wander: size * 0.15 }));
	h
};
page_bits.add(bg::backwards_in(book.signed[0], SLIP + vec2(70, 520), 200, -0.04, sig.call(40.0)));
let ione = write_line(book.signed[1], vec2(0, 0), sig.call(40.0));
let ib = ione.bounds();
page_bits.add(ione.translate_by(SLIP + vec2(220, 526) - ib.min));

// their drawing: the two of them from behind, holding hands, on the ice
let D = SLIP + vec2(560, 600);
let doodle = new_canvas();
let pen = new_style(new_brush_style(CHILD, "Rough Ink", 1.5, #{ min_pressure: 0.5, max_pressure: 0.75, pressure_profile: "constant", color_jitter: 0.05 }), inks::hand(1, 1.2, 1.4));
let red = bg::red();
doodle.add(new_line(D + vec2(-150, 0), D + vec2(130, 0)), pen);
for g in [[-52.0, "SELA", -1.0], [52.0, "IONE", 1.0]] {
	let x = g[0];
	let c = D + vec2(x, -108);
	doodle.add(new_circle(c, 15.0), pen);
	// hair down the back, plaited
	for s in [-1.0, 1.0] {
		let plait = [];
		for j in 0..=6 { plait.push(c + vec2(s * (7.0 + (j % 2) * 3.0), 8.0 + 6.0 * j)); }
		doodle.add(new_polyline(plait), pen);
	}
	// a coat, wide at the hem
	doodle.add(shapes::closed([c + vec2(-13, 14), c + vec2(13, 14), c + vec2(26, 74), c + vec2(-26, 74)]), pen);
	doodle.add(new_line(c + vec2(0, 18), c + vec2(0, 74)), pen);
	// legs and boots
	for s in [-1.0, 1.0] {
		doodle.add(new_line(c + vec2(s * 9.0, 74), c + vec2(s * 9.0, 98)), pen);
		doodle.add(shapes::closed(shapes::ellipse_points(c + vec2(s * 11.0, 102), 7.0, 4.0, 12)), pen);
	}
	// the outer arm, its hand in a red mitten; the inner, bare, holding
	let side = g[2];
	let shoulder_out = c + vec2(side * 14.0, 20);
	let mitt = c + vec2(side * 34.0, 62);
	doodle.add(new_line(shoulder_out, mitt), pen);
	let mitten = shapes::closed([mitt + vec2(-6, -6), mitt + vec2(6, -6), mitt + vec2(7, 6), mitt + vec2(0, 11), mitt + vec2(-7, 6)]);
	let thumb = shapes::closed(shapes::ellipse_points(mitt + vec2(-side * 8.0, -1), 3.2, 4.5, 10));
	doodle.add(inks::solid(mitten.copy(), 1.1), inks::fill(red, 1.1));
	doodle.add(inks::solid(thumb.copy(), 1.1), inks::fill(red, 1.1));
	doodle.add(mitten, inks::detail(red, 1.0));
	doodle.add(thumb, inks::detail(red, 0.9));
	doodle.add(new_line(c + vec2(-side * 14.0, 20), D + vec2(0, -48)), pen);
	doodle.add(leaves::centred(g[1], D + vec2(x, 20), bg::child_hand(17.0)));
}
doodle.add(new_circle(D + vec2(0, -47), 4.0), pen);
// a child's snow over them
let stars = new_path();
for k in 0..6 {
	let at = D + vec2(-150 + 40 * chance::of(11, k, 1) + if k < 3 { 0.0 } else { 236.0 }, -150 + 90 * chance::of(11, k, 2));
	for a in [0.0, PI() / 3.0, 2.0 * PI() / 3.0] { stars.append(new_line(at - shapes::polar(a) * 8.0, at + shapes::polar(a) * 8.0)); }
}
doodle.add(stars, inks::detail(CHILD, 1.0));
page_bits.add(doodle);
page_bits.rotate_around(slip_centre, TILT);

// the leaf itself: its edge, its shadow, its pin
let slip_ink = new_canvas();
let shadow = shapes::closed([SLIP + vec2(SW, 8), SLIP + vec2(SW + 7, 14), SLIP + vec2(SW + 7, SH + 7), SLIP + vec2(14, SH + 7), SLIP + vec2(8, SH), SLIP + vec2(SW, SH)]);
shadow.rotate_around(slip_centre, TILT);
slip_ink.add(shadow.hatch(1.8, #{ angle: [0.8], roughness: 0.4 }), inks::fine(bg::shadow(), 0.7));
slip_ink.add(slip, inks::contour(INK, 1.0));
let pin = SLIP + vec2(SW / 2.0, 14);
slip_ink.add(new_line(pin + vec2(0, 0), pin + vec2(22, -30)), inks::detail(INK, 1.0));
slip_ink.add(new_circle(pin, 6.0).hatch(1.4, #{ angle: [0.7, 2.2] }), inks::fine(INK, 0.8));
slip_ink.add(new_circle(pin, 6.0), inks::detail(INK, 1.0));

// ---- the velvet, and her snow on it ----

let V0 = vec2(110, 352);
let V1 = vec2(1090, 884);
let vel_pts = [];
for j in 0..=40 { vel_pts.push(vec2(V0.x + (V1.x - V0.x) * j / 40.0, V0.y + 2.0 * chance::either_way(5, j, 1))); }
for j in 0..=30 { vel_pts.push(vec2(V1.x + 2.0 * chance::either_way(5, j, 2), V0.y + (V1.y - V0.y) * j / 30.0)); }
for j in 0..=40 { vel_pts.push(vec2(V1.x - (V1.x - V0.x) * j / 40.0, V1.y + 2.0 * chance::either_way(5, j, 3))); }
for j in 0..=30 { vel_pts.push(vec2(V0.x + 2.0 * chance::either_way(5, j, 4), V1.y - (V1.y - V0.y) * j / 30.0)); }
let velvet = shapes::closed(vel_pts);

let lines = ["I AM THE ONE", "WHO SANG.", "ASK AUREL", "WHY SHE NEVER", "SINGS NOW."];
let snow = new_path();
for (line, k) in lines {
	let start = vec2(178.0 + 24.0 * chance::either_way(9, k, 1) + if k % 2 == 1 { 44.0 } else { 0.0 }, 404.0 + 102.0 * k);
	for f in bg::snow_line(line, start, vec2(68, 0), 40 + k) {
		snow.append(bg::flake_holes(bg::flake(f[0], f[1], 28.0, f[2]), 3.7));
	}
}
// a few flakes broken, fallen out of order, off the rows: none; the snow
// fell clean. Only a little loose down in the pile.
let lint = new_path();
for k in 0..40 {
	let p = vec2(V0.x + 20 + (V1.x - V0.x - 40) * chance::of(13, k, 1), V0.y + 20 + (V1.y - V0.y - 40) * chance::of(13, k, 2));
	lint.append(new_circle(p, 0.9));
}
let vel = new_canvas();
let holes = new_path().append(snow).append(slip.copy()).append(lint);
// the nap: laid aslant, heavier away from the candle, a soft fold of
// light across it
let base = velvet.hatch(1.7, #{ angle: [1.15], roughness: 0.25 });
base.erase_inside(holes, #{ fill_rule: "nonzero" });
let candle = vec2(300, 440);
let radii = [160.0, 260.0, 360.0, 480.0, 620.0, 780.0];
let widths = [0.62, 0.7, 0.78, 0.86, 0.94, 1.02, 1.1];
for k in 0..=radii.len() {
	let l = base.copy();
	if k < radii.len() { l.erase_outside(new_circle(candle, radii[k]), #{ fill_rule: "nonzero" }); }
	if k > 0 { l.erase_inside(new_circle(candle, radii[k - 1]), #{ fill_rule: "nonzero" }); }
	if l.is_empty { continue; }
	vel.add(l, new_style(new_brush_style(bg::glow([[0.0, bg::deep()], [0.45, "#101a2c"], [1.0, bg::night()]], candle, 900.0), "Mezzotint", widths[k], #{ min_pressure: 0.8, max_pressure: 0.95, pressure_profile: "constant" }), new_handwriting_style()));
}
// the fold: the pile turned to the light along a long diagonal
vel.add(velvet, inks::detail(bg::night(), 1.0));

let ghost = bg::backwards(story::ghost("copybook"), vec2(866, 960), 220, 27.0, 0.05);

leaf.figures.add(vel).add(words).add(slip_ink).add(page_bits).add(ghost);
journal_entry.add(bg::page(leaf));
