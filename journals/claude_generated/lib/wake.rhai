// The Wake of the Moon's look: nocturnes painted edge to edge, the night
// laid on in rough watercolour, the gods in mezzotint velvet, light as
// bare paper or as glows airbrushed over the dark in cold mid-tones (on
// parchment any ink lighter than a mid-tone is drawn dark, so nothing
// here is paler than that); gold for rings and crowns and for Ysolt's
// own hand, which writes in gold ink over the dark; the gods' words on
// black-bordered mourning cards; and the moon's song, which lights the
// letters it passes, in a luminous teal.

import "lib/inks" as inks;
import "lib/shapes" as shapes;
import "lib/chance" as chance;

// ---- inks ----

fn night() { "#060a12" }
fn indigo() { "#0d1730" }
fn deep() { "#14264a" }
fn sea() { "#0a262e" }
fn teal() { "#145e66" }
fn glow() { "#1d8790" }
fn song() { "#10c4c4" }
fn gold() { "#c79c3a" }
fn gilt() { "#b88f2c" }
fn bronze() { "#8a5a24" }
fn card_ink() { "#0b0f16" }
fn blood() { "#8a1712" }
fn cold() { "#35698a" }
fn bone() { "#6f7f86" }
fn ABC() { "ABCDEFGHIJKLMNOPQRSTUVWXYZ" }

// ---- pens ----

// A steady pen: `brush` in `colour`, `w` wide, at an even pressure.
fn even(colour, brush, w) { even(colour, brush, w, 0.7, 0.92) }
fn even(colour, brush, w, lo, hi) {
	new_style(new_brush_style(colour, brush, w, #{ min_pressure: lo, max_pressure: hi, pressure_profile: "constant", color_jitter: 0.03 }), new_handwriting_style())
}
// A pen that swells and tapers, as a line drawn quick.
fn tapered(colour, brush, w) { tapered(colour, brush, w, 0.35, 0.9) }
fn tapered(colour, brush, w, lo, hi) {
	new_style(new_brush_style(colour, brush, w, #{ min_pressure: lo, max_pressure: hi, pressure_profile: "taper", pressure_wander: 0.12, color_jitter: 0.03 }), new_handwriting_style())
}

// ---- the dark ----

// Night washed over `region` (closed subpaths, merged): level strokes of
// rough watercolour o.w (34) wide, o.gap (half that) apart, `holes` left
// bare. The brush spills about half its width into a hole, so a hole
// shows that much smaller than it's cut. o: w, gap, angle (0.02), brush,
// lo and hi pressure (0.6, 0.9). Gives the canvas.
fn wash(region, holes, colour, o) {
	let c = new_canvas();
	let w = o.w ?? 34.0;
	let gap = o.gap ?? w * 0.5;
	let lines = region.hatch(gap, #{ angle: [o.angle ?? 0.02], roughness: gap * 0.6, fill_rule: "nonzero" });
	if !holes.is_empty { lines.erase_inside(holes, #{ fill_rule: "nonzero" }); }
	if !lines.is_empty { c.add(lines, even(colour, o.brush ?? "Rough Watercolor", w, o.lo ?? 0.6, o.hi ?? 0.9)); }
	c
}

// A wash over `region`, `holes` bare as wash leaves them (shrunk by its
// spill), and the shapes bare_at.call(g) gives (grown by g) left bare to
// their edges: the wash kept clear of them by its spill, a fine wash of
// the same colour laid up to them. o as wash's. Gives the canvas.
fn wash_bare(region, holes, bare_at, colour, o) {
	let c = new_canvas();
	let w = o.w ?? 34.0;
	let reach = w * 3.4;
	c.add(wash(region, holes.copy().append(bare_at.call(reach)), colour, o));
	let fine = bare_at.call(reach + 12.0).hatch(5.0, #{ angle: [o.angle ?? 0.02], roughness: 3.0, fill_rule: "nonzero" });
	fine.erase_inside(holes.copy().append(bare_at.call(18.0)), #{ fill_rule: "nonzero" });
	fine.erase_outside(region, #{ fill_rule: "nonzero" });
	if !fine.is_empty { c.add(fine, even(colour, o.brush ?? "Rough Watercolor", 7.0, o.lo ?? 0.6, o.hi ?? 0.9)); }
	c
}

// A shape filled with mezzotint velvet, `holes` bare: strokes o.w (9)
// wide, close, at o.angle (1.15). Gives the canvas.
fn velvet(region, holes, colour, o) {
	let c = new_canvas();
	let w = o.w ?? 9.0;
	let gap = o.gap ?? w * 0.42;
	let lines = region.hatch(gap, #{ angle: [o.angle ?? 1.15], roughness: gap * 0.5, fill_rule: "nonzero" });
	if !holes.is_empty { lines.erase_inside(holes, #{ fill_rule: "nonzero" }); }
	if !lines.is_empty { c.add(lines, even(colour, "Mezzotint", w, 0.78, 0.96)); }
	c
}

// Fine level lines, `gap` apart, `w` wide, across `region` with `holes`
// bare: a dark that can be cut finely, as an engraver's. Gives the
// canvas.
fn ruled(region, holes, colour, gap, w, angle) {
	let c = new_canvas();
	let lines = region.hatch(gap, #{ angle: [angle], roughness: gap * 0.15, fill_rule: "nonzero" });
	if !holes.is_empty { lines.erase_inside(holes, #{ fill_rule: "nonzero" }); }
	if !lines.is_empty { c.add(lines, even(colour, "Rough Ink", w, 0.78, 0.95)); }
	c
}

// An ellipse about `c0`, r across and r * squash high, as a closed shape.
fn oval(c0, r, squash) { shapes::closed(shapes::ellipse_points(c0, r, r * squash, 96)) }
fn disc(c0, r) { oval(c0, r, 1.0) }
fn rect(x0, y0, x1, y1) { shapes::closed([vec2(x0, y0), vec2(x1, y0), vec2(x1, y1), vec2(x0, y1)]) }

// A page's night sky, `w` wide: indigo washed down to the horizon, and
// night over that down to `dark`, the shapes bare_at gives left bare as
// wash_bare leaves them. Gives the canvas.
fn night_sky(w, horizon, dark, bare_at) {
	new_canvas()
		.add(wash_bare(rect(-30, -30, w + 30, horizon + 16), new_path(), bare_at, indigo(), #{ w: 42.0 }))
		.add(wash_bare(rect(-30, -30, w + 30, dark), new_path(), bare_at, night(), #{ w: 42.0, gap: 24.0, lo: 0.45, hi: 0.75 }))
}
// The sea under it, from the horizon to the page's foot `h`, bare_at's
// shapes bare, and night over it from `dark` down (none if dark is h or
// more), a plain wash unless o.bare (false) keeps the shapes bare from it
// too. Gives the canvas.
fn night_sea(w, h, horizon, dark, bare_at) { night_sea(w, h, horizon, dark, bare_at, #{}) }
fn night_sea(w, h, horizon, dark, bare_at, o) {
	let c = new_canvas().add(wash_bare(rect(-30, horizon + 2, w + 30, h + 30), new_path(), bare_at, sea(), #{ w: 32.0 }));
	let region = rect(-30, dark, w + 30, h + 30);
	let look = #{ w: 32.0, gap: 24.0, lo: 0.35, hi: 0.6 };
	if dark < h { c.add(if o.bare ?? false { wash_bare(region, new_path(), bare_at, night(), look) } else { wash(region, new_path(), night(), look) }); }
	c
}

// A glow about `centre`: n airbrushed rings from r0 out to r1, squashed to
// `squash` of their width, in `colour`, strongest at r0 and fading out
// (o.strength, 0.6, at the inmost; o.w, the airbrush, (r1 - r0) / n * 2.2).
// Gives the canvas.
fn halo(centre, r0, r1, n, colour, squash, o) {
	let c = new_canvas();
	let w = o.w ?? (r1 - r0) / n * 2.2;
	let s = o.strength ?? 0.6;
	for k in 0..n {
		let t = k / max(n - 1, 1).to_float();
		let r = r0 + (r1 - r0) * t;
		let p = s * (1.0 - t * 0.85);
		c.add(oval(centre, r, squash), new_style(new_brush_style(colour, "Airbrush", w, #{ min_pressure: p * 0.9, max_pressure: p, pressure_profile: "constant" }), new_handwriting_style()));
	}
	c
}

// Airbrushed haze along `points`, w wide, in `colour` at `strength`, as a
// canvas.
fn haze(points, w, colour, strength) {
	let c = new_canvas();
	c.add(new_polyline(points), new_style(new_brush_style(colour, "Airbrush", w, #{ min_pressure: strength * 0.6, max_pressure: strength, pressure_profile: "taper" }), new_handwriting_style()));
	c
}

// ---- the dead moon ----

// The dead moon at `centre`, `r` across: a disc blacker than the night,
// its rim lit cold, and the wound near its edge where her light went out,
// a small ring still faintly lit. Draws into c. Gives #{ disc, wound }:
// the disc, and the wound's centre.
fn dead_moon(c, centre, r, o) {
	let wound = centre + shapes::polar(o.wound_angle ?? 0.7) * (r * 0.62);
	c.add(halo(centre, r * 1.02, r * 1.9, 7, o.rim ?? glow(), 1.0, #{ strength: 0.55 }));
	c.add(halo(centre, r * 1.0, r * 1.14, 3, song(), 1.0, #{ strength: 0.5, w: r * 0.09 }));
	c.add(velvet(disc(centre, r), new_path(), night(), #{ w: max(r * 0.09, 5.0) }));
	c.add(disc(centre, r * 1.005), even(o.rim ?? glow(), "Feathered Ink", max(r * 0.03, 1.2)));
	c.add(halo(wound, r * 0.05, r * 0.34, 4, song(), 1.0, #{ strength: 0.45 }));
	c.add(disc(wound, r * 0.11), even(song(), "Ink Pen", max(r * 0.035, 1.4)));
	#{ disc: disc(centre, r), wound: wound }
}

// ---- writing ----

// Ysolt's hand: nivelia in gold ink, a quill, its letters the song passes
// through lit in teal (the span `lit`).
fn her_hand(size) { her_hand_in(size, gold()) }
fn her_hand_in(size, colour) {
	#{
		style: new_style(new_brush_style(colour, "Iron Gall Quill", size * 0.07, #{
			min_pressure: 0.5, max_pressure: 0.9, pressure_profile: "taper", pressure_wander: 0.12, color_jitter: 0.04, ink_load: 0.2, redip_every: 80,
		}), new_handwriting_style(#{ glyph_rotation_jitter: 0.02, glyph_position_jitter: [size * 0.012, size * 0.02], glyph_scale_jitter: 0.03, baseline_wander: size * 0.06 })),
		type: new_type_style(glyphset("nivelia"), size, #{ glyph_tracking: 0.02 }),
		paragraph: new_paragraph_style(#{ line_height: 1.34, line_start_jitter: size * 0.08, line_gap_jitter: size * 0.04 }),
		spans: #{ lit: #{ style: #{ color: song(), passes: 2, pass_end_jitter: 0.4 } } },
	}
}
// Headings: loche capitals in gilt.
fn gilt_hand(size) {
	#{
		style: new_style(new_brush_style(gilt(), "Gilt", size * 0.035, #{ min_pressure: 0.75, max_pressure: 0.95, pressure_profile: "constant" }), new_handwriting_style(#{ glyph_rotation_jitter: 0.01, baseline_wander: size * 0.02 })),
		type: new_type_style(glyphset("loche_upper"), size, #{ glyph_tracking: 0.08 }),
		paragraph: new_paragraph_style(#{ line_height: 1.2 }),
	}
}
// The gods' words on their cards, and figures: plain capitals, dark ink.
fn card_hand(size) { card_hand_in(size, card_ink()) }
fn card_hand_in(size, colour) {
	#{
		style: new_style(new_brush_style(colour, "Rough Ink", size * 0.075, #{ min_pressure: 0.65, max_pressure: 0.9, pressure_profile: "constant", color_jitter: 0.03 }), new_handwriting_style(#{ glyph_rotation_jitter: 0.015, glyph_position_jitter: [size * 0.01, size * 0.015], baseline_wander: size * 0.03 })),
		type: new_type_style(glyphset("plain"), size, #{ glyph_tracking: 0.1 }),
		paragraph: new_paragraph_style(#{ line_height: 1.45 }),
	}
}

// `text` with the letters of `message`, in order, marked as the song
// lights them ([x]{lit}), spread through it: the k-th sought from about
// k / n of the way in. Gives the markdown text.
fn sung(text, message) {
	let want = letters(message);
	let chars = [];
	for ch in text.chars() { chars.push(ch); }
	let n = chars.len();
	let m = want.len();
	let picked = [];
	let from = 0;
	for k in 0..m {
		let target = max(from, n * k / (m + 1));
		let found = -1;
		for pass in 0..2 {
			let start = if pass == 0 { target } else { from };
			for i in start..n {
				if chars[i].to_upper() == want[k] { found = i; break; }
			}
			if found >= 0 { break; }
		}
		if found < 0 { throw `wake::sung: the text runs out before ${want.sub_string(k, m - k)} of ${message}`; }
		picked.push(found);
		from = found + 1;
	}
	let out = "";
	let j = 0;
	for i in 0..n {
		if j < m && picked[j] == i { out += "[" + chars[i] + "]{lit}"; j += 1; } else { out += chars[i]; }
	}
	markdown(out)
}

// A block of her writing, the song lighting `message` in it: the canvas,
// from `at`, `width` wide.
fn notes(text, message, at, width, size) { write_block(sung(text, message), at, width, her_hand(size)).canvas }

// The page's head: which night in her hand, and the mourner's name in
// gilt beneath, with a fine gold rule. Gives the canvas.
fn heading(night_text, name, at) {
	let c = new_canvas();
	c.add(write_line(night_text, at, her_hand(34.0)));
	c.add(write_line(name, at + vec2(0, 66), gilt_hand(50.0)));
	c
}

// ---- cards ----

// A mourning card, w by h, centred at `centre` and turned `turn`: cream,
// with a black border `band` wide. Gives #{ hole, inner, canvas }: the hole
// to leave in the darks (spill grown), where to write (inside the border),
// and the border, drawn.
fn card(centre, w, h, turn, band) {
	let outer = new_rectangle(centre, w, h).rotate_around(centre, turn);
	let hole = new_rectangle(centre, w + 34.0, h + 34.0).rotate_around(centre, turn);
	let inner = new_rectangle(centre, w - band * 2.6, h - band * 2.6).rotate_around(centre, turn);
	let c = new_canvas();
	let rim = new_path().append(new_rectangle(centre, w + 18.0, h + 18.0)).append(new_rectangle(centre, w - band * 2.0, h - band * 2.0));
	rim.rotate_around(centre, turn);
	c.add(rim.hatch(2.2, #{ angle: [0.5 + turn, 2.07 + turn] }), even(card_ink(), "Rough Ink", 1.9, 0.85, 0.95));
	c.add(new_rectangle(centre, w - band * 2.0 - 8.0, h - band * 2.0 - 8.0).rotate_around(centre, turn), even(card_ink(), "Ink Pen", 1.1));
	#{ hole: hole, outer: outer, inner: inner, canvas: c }
}

// ---- her pieces ----

// The eight shards her crystal body broke into, crown to feet: each an
// outline of points about its own middle, a unit or so across.
fn shard_outline(k) {
	switch k {
		0 => [vec2(-0.2, -1.0), vec2(0.55, -0.6), vec2(0.85, 0.1), vec2(0.3, 0.95), vec2(-0.6, 0.7), vec2(-0.85, -0.2)],
		1 => [vec2(0.0, -1.0), vec2(0.7, -0.35), vec2(0.45, 0.8), vec2(-0.25, 1.0), vec2(-0.75, 0.15)],
		2 => [vec2(-0.9, -0.5), vec2(0.1, -0.85), vec2(1.0, -0.3), vec2(0.6, 0.45), vec2(-0.2, 0.9), vec2(-0.75, 0.35)],
		3 => [vec2(0.0, -1.0), vec2(0.8, -0.2), vec2(0.35, 1.0), vec2(-0.4, 0.75), vec2(-0.8, -0.15)],
		4 => [vec2(-0.35, -1.0), vec2(0.4, -0.85), vec2(0.9, 0.0), vec2(0.15, 0.95), vec2(-0.85, 0.4)],
		5 => [vec2(-0.6, -0.9), vec2(0.65, -0.75), vec2(0.95, 0.35), vec2(0.0, 0.95), vec2(-0.95, 0.2)],
		6 => [vec2(0.1, -1.0), vec2(0.75, -0.1), vec2(0.5, 0.9), vec2(-0.55, 0.85), vec2(-0.65, -0.45)],
		7 => [vec2(-0.75, -0.75), vec2(0.0, -1.0), vec2(0.9, -0.55), vec2(0.7, 0.6), vec2(-0.3, 1.0), vec2(-0.95, 0.25)],
		_ => throw `wake::shard_outline: no shard ${k}`,
	}
}

// Shard k at `at`, `size` across, turned `turn`: its points.
fn shard_points(k, at, size, turn) {
	shard_outline(k).map(|p| at + p.rotated(turn) * (size / 2.0))
}

// Shard k as found: crystal lit with her song (a teal fill), its facets
// from its points to a heart off its middle, a dark edge, a glow about it,
// and its letter in the middle in dark ink. Gives #{ hole, shape, canvas }:
// the hole (grown for a brush's spill) to keep the darks off it, if wanted.
fn shard(k, at, size, turn, letter) {
	let pts = shard_points(k, at, size, turn);
	let c = new_canvas();
	let shape = shapes::closed(pts);
	let hole = shapes::closed(shard_outline(k).map(|p| at + p.rotated(turn) * (size / 2.0 + 16.0)));
	let heart = at + vec2(size * 0.08, -size * 0.1).rotated(turn);
	c.add(halo(at, size * 0.66, size * 1.1, 3, glow(), 1.0, #{ strength: 0.35, w: size * 0.3 }));
	let inside = shapes::closed(shard_outline(k).map(|p| at + p.rotated(turn) * (size * 0.38)));
	c.add(inside.hatch(max(size * 0.05, 1.5), #{ angle: [0.6 + turn] }), new_style(new_brush_style(song(), "Airbrush", max(size * 0.2, 5.0), #{ min_pressure: 0.9, max_pressure: 0.98, pressure_profile: "constant" }), new_handwriting_style()));
	let facets = new_path().append(pts.map(|p| new_line(heart * 0.6 + p * 0.4, p)));
	c.add(facets, even(glow(), "Ink Pen", max(size * 0.008, 0.5), 0.6, 0.85));
	c.add(shape, even("#04232a", "Ink Pen", max(size * 0.011, 0.6)));
	c.add(write_at(letter, at + vec2(0, size * 0.02), card_hand(size * 0.42)));
	#{ hole: hole, shape: shape, canvas: c }
}

// ---- the song ----

// The moon's song swimming through the dark along `points`: a soft glow
// and a fine bright thread, its head a little brighter. Gives the canvas.
fn song_thread(points, w) {
	let c = new_canvas();
	let pts = shapes::curve(points, 12);
	c.add(new_polyline(pts), new_style(new_brush_style(song(), "Airbrush", w * 5.0, #{ min_pressure: 0.12, max_pressure: 0.32, pressure_profile: "taper" }), new_handwriting_style()));
	c.add(new_polyline(pts), new_style(new_brush_style(song(), "Ink Pen", w, #{ min_pressure: 0.2, max_pressure: 0.9, pressure_profile: "taper", pressure_wander: 0.2 }), new_handwriting_style(#{ stroke_warp: 1.2 })));
	let head = pts[pts.len() - 1];
	c.add(halo(head, w, w * 5.0, 3, song(), 1.0, #{ strength: 0.5 }));
	c
}

// Sparks: count specks of `colour` drifting in `box` [x0, y0, x1, y1],
// those in `avoid` (read nonzero) left out, by seed. Gives the canvas.
fn sparks(box, count, colour, size, seed, avoid) {
	let area = new_rectangle(vec2((box[0] + box[2]) / 2.0, (box[1] + box[3]) / 2.0), box[2] - box[0], box[3] - box[1]);
	let p = new_path().append(distribute_points("uniform_random", count, area, #{ seed: seed, avoid: avoid, fill_rule: "nonzero" }).map(|at, k| {
		new_circle(at, size * (0.4 + 0.8 * chance::of(seed, k, 3)))
	}));
	new_canvas().add(p, even(colour, "Ink Pen", size * 0.7, 0.6, 0.9))
}

// ---- her count: the moon's faces ----

// The moon's face for `digit` (0 the dark, 4 full, 7 the last sliver) at
// `at`, r across: its lit side in `colour`, its rim fine and cold, so the
// face reads by the shape of its light. Gives the canvas.
fn moon_face(at, r, digit, colour) {
	let c = new_canvas();
	let m = art::moon(at, r, digit / 8.0);
	if !m.lit.is_empty { c.add(m.lit.hatch(max(r * 0.07, 0.9), #{ angle: [0.8] }), even(colour, "Ink Pen", max(r * 0.06, 0.8), 0.8, 0.95)); }
	// the dark side laid over the light's spill, so the terminator is sharp
	if !m.dark.is_empty { c.add(m.dark.hatch(max(r * 0.05, 0.7), #{ angle: [0.8] }), even(night(), "Ink Pen", max(r * 0.07, 0.9), 0.9, 0.98)); }
	if !m.terminator.is_empty { c.add(m.terminator, even(colour, "Ink Pen", max(r * 0.03, 0.5), 0.8, 0.95)); }
	c.add(m.outline, even(glow(), "Ink Pen", max(r * 0.07, 0.9), 0.6, 0.8));
	c
}

// The page's number as she counts, in eights, at the top right corner of
// a page w across: its faces from `at` leftward.
fn folio(n, at) {
	let c = new_canvas();
	let digits = if n < 8 { [n] } else { [n / 8, n % 8] };
	for (d, i) in digits { c.add(moon_face(at + vec2((i - digits.len() + 1) * 30.0, 0), 12.0, d, gold())); }
	c
}

// ---- gold ----

// Gold laid on `shape` (closed): a ground of fine gold lines, leaf over it,
// an edge in dark bronze. o: leaf (its width, shape-sized), edge (1.2),
// dim (true for gold seen in shadow: bronze, no leaf).
fn gold_leaf(c, shape, o) {
	if o.dim ?? false {
		c.add(shape.hatch(2.0, #{ angle: [0.3], roughness: 0.5 }), even(bronze(), "Ink Pen", 2.0, 0.6, 0.8));
		c.add(shape, even("#2a1a08", "Ink Pen", o.edge ?? 1.0, 0.6, 0.85));
		return;
	}
	c.add(shape.hatch(1.6, #{ angle: [0.3], roughness: 0.5 }), even(gold(), "Ink Pen", 2.2, 0.8, 0.95));
	let leaf = o.leaf ?? 0.0;
	if leaf > 0.0 { c.add(shape.hatch(leaf * 0.8, #{ angle: [0.9], roughness: leaf * 0.3 }), even(gilt(), "Gilt", leaf, 0.6, 0.85)); }
	c.add(shape, even("#3a2408", "Ink Pen", o.edge ?? 1.2, 0.6, 0.9));
}

// The dead moon small in a page's sky: the black disc, its cold rim, the
// wound still faintly lit. Gives the canvas.
fn far_moon(centre, r) { let c = new_canvas(); dead_moon(c, centre, r, #{ wound_angle: 0.8 }); c }

// A night's stars: n tried across `w`, from `top` down `span`, thinning
// as they go down; none inside `avoid` (a closed path, nonzero: the
// page's text, a moon, a figure); one in ten bigger. Seed `seed`.
fn stars(seed, n, w, top, span, avoid) {
	let stars = new_path();
	for k in 0..n {
		let p = vec2(w * chance::of(seed, k, 1), top + span * chance::of(seed, k, 2) * chance::of(seed, k, 5));
		if !avoid.contains(p, #{ fill_rule: "nonzero" }) { stars.append(new_circle(p, if chance::of(seed, k, 3) > 0.9 { 1.8 } else { 1.0 })); }
	}
	stars
}
// The pen stars are drawn in.
fn starlight() { even(cold(), "Ink Pen", 1.6, 0.6, 0.9) }

// The water's ripples: n level glints across `w`, from just under the
// horizon `top` to `bottom`, longer the nearer they lie (up to `reach`
// each side); in `lit` (a closed path, nonzero), all but `dark` of them
// (a chance, 0 to 1) catch the moon's gold. Seed `seed`. Gives
// #{ dark, gold }, the two sets of lines.
fn ripples(seed, n, w, top, bottom, reach, lit, dark) {
	let water = new_path();
	let gold = new_path();
	for k in 0..n {
		let y = top + 8 + (bottom - top - 8) * chance::of(seed, k, 1);
		let x = -20 + (w + 40) * chance::of(seed, k, 2);
		let len = 8 + reach * (y - top) / (bottom - top) * chance::of(seed, k, 3);
		let line = new_line(vec2(x - len, y), vec2(x + len, y + 1));
		if lit.contains(vec2(x, y), #{ fill_rule: "nonzero" }) && chance::of(seed, k, 4) > dark { gold.append(line); } else { water.append(line); }
	}
	#{ dark: water, gold: gold }
}
// The pen dark ripples are drawn in, and the gold's, `w` wide.
fn ripple_pen() { tapered(glow(), "Ink Pen", 1.6, 0.2, 0.8) }
fn gold_ripple_pen(w) { tapered(gold(), "Ink Pen", w, 0.3, 0.85 + (w - 1.8) * 0.25) }

// ---- ribbons ----

// A ribbon along `points` (smoothed), o.w (40) wide, turning about its
// length o.turns times (0) from o.twist (0, face on): its near side gold,
// its far side bronze, narrowing as it turns edge on, one edge shaded as
// it curls. o: end ("square", or "swallow" for a forked end), leaf (3, 0
// for none), dim (true: all of it in shadow), per (10). Draws into c;
// gives the centre line's points.
fn ribbon(c, points, o) {
	let w = o.w ?? 40.0;
	let pts = shapes::curve(points, o.per ?? 10);
	let n = pts.len();
	let along = [0.0];
	for j in 1..n { along.push(along[j - 1] + (pts[j] - pts[j - 1]).length()); }
	let total = along[n - 1];
	let left = [];
	let right = [];
	let cs = [];
	for j in 0..n {
		let a = if j == 0 { (pts[1] - pts[0]).angle() } else if j == n - 1 { (pts[n - 1] - pts[n - 2]).angle() } else { (pts[j + 1] - pts[j - 1]).angle() };
		let side = shapes::polar(a + PI() / 2.0);
		let cv = ((o.twist ?? 0.0) + 2.0 * PI() * (o.turns ?? 0.0) * along[j] / total).cos();
		cs.push(cv);
		left.push(pts[j] + side * (w * 0.5 * cv));
		right.push(pts[j] - side * (w * 0.5 * cv));
	}
	let near = new_path();
	let far = new_path();
	let curl = new_path();
	let run_l = [left[0]];
	let run_r = [right[0]];
	for j in 1..n {
		if (cs[j] >= 0.0) != (cs[j - 1] >= 0.0) {
			let f = cs[j - 1] / (cs[j - 1] - cs[j]);
			let p = pts[j - 1] + (pts[j] - pts[j - 1]) * f;
			run_l.push(p);
			run_r.push(p);
			let piece = shapes::closed(run_l + shapes::reversed(run_r));
			if cs[j - 1] >= 0.0 { near.append(piece); } else { far.append(piece); }
			curl.append(new_polyline(run_r));
			run_l = [p, left[j]];
			run_r = [p, right[j]];
		} else {
			run_l.push(left[j]);
			run_r.push(right[j]);
		}
	}
	let tip = if (o.end ?? "square") == "swallow" { [pts[n - 1] - shapes::polar((pts[n - 1] - pts[n - 2]).angle()) * (w * 0.45 * cs[n - 1].abs())] } else { [] };
	let piece = shapes::closed(run_l + tip + shapes::reversed(run_r));
	if cs[n - 1] >= 0.0 { near.append(piece); } else { far.append(piece); }
	curl.append(new_polyline(run_r));
	if o.dim ?? false {
		if !far.is_empty { gold_leaf(c, far, #{ dim: true, edge: 0.8 }); }
		if !near.is_empty { gold_leaf(c, near, #{ dim: true, edge: 0.8 }); }
		return pts;
	}
	if !far.is_empty {
		c.add(far.hatch(1.8, #{ angle: [1.2], roughness: 0.5 }), even("#4e3010", "Ink Pen", 2.3, 0.75, 0.92));
		c.add(far, even("#2a1a08", "Ink Pen", 1.0, 0.6, 0.85));
	}
	if !near.is_empty { gold_leaf(c, near, #{ leaf: o.leaf ?? 3.0, edge: 1.0 }); }
	c.add(curl, tapered(bronze(), "Ink Pen", max(w * 0.1, 2.0), 0.4, 0.85));
	pts
}

// ---- Ysolt, and the quay she keeps the wake on ----

// Ysolt standing at `at` (her feet), k her size (1.8 about 190 high):
// hooded, in black, her right side lit gold, her hand held out before her
// (at ysolt_hand(at, k)), the sea's glow behind her to show her by, and
// no shadow. Gives the canvas.
fn ysolt(at, k) {
	let c = new_canvas();
	let f = at;
	let p = |x, y| f + vec2(x, y) * k;
	c.add(halo(f + vec2(0, -52.0 * k), 20.0 * k, 64.0 * k, 4, glow(), 0.8, #{ strength: 0.3 }));
	let dress = shapes::closed(shapes::loop_curve([p.call(-8, -86), p.call(8, -86), p.call(10, -64), p.call(18, -30), p.call(26, -2), p.call(0, 2), p.call(-25, 0), p.call(-15, -30), p.call(-9, -64)], 6));
	let hair = shapes::closed(shapes::loop_curve([p.call(-8, -104), p.call(5, -106), p.call(9, -96), p.call(6, -86), p.call(1, -70), p.call(-5, -54), p.call(-11, -64), p.call(-11, -86)], 6));
	let head = oval(p.call(1, -96), 8.0 * k, 1.2);
	let arm = new_tube([p.call(7, -82), p.call(14, -68), p.call(15, -64)], [6.0 * k, 5.0 * k, 4.0 * k]);
	c.add(velvet(new_path().append(dress).append(hair).append(head).append(arm), new_path(), night(), #{ w: 3.6 }));
	let lit = new_path();
	lit.append(new_curve([p.call(10, -64), p.call(18, -30), p.call(26, -2)]));
	lit.append(new_curve([p.call(5, -106), p.call(9, -96), p.call(6, -86)]));
	c.add(lit, tapered(gold(), "Ink Pen", 1.8, 0.3, 0.85));
	c
}
fn ysolt_hand(at, k) { at + vec2(15, -64) * k }

// The end of the drowned quay at the foot of a page 1600 high, from the
// left edge out to x1 (its top at y0): velvet stone, its courses, its edge
// lit from the sea. Gives the canvas.
fn quay(x1, y0) {
	let c = new_canvas();
	let stone = shapes::closed([vec2(-30, y0), vec2(x1, y0 - 6), vec2(x1 + 38, y0 + 40), vec2(x1 + 20, 1630), vec2(-30, 1630)]);
	c.add(velvet(stone, new_path(), "#0c1118", #{ w: 7.0 }));
	let courses = new_path().append([y0 + 20.0, y0 + 52.0, y0 + 84.0].map(|yy| new_line(vec2(-30, yy), vec2(x1 + 10.0 + (yy - y0) * 0.3, yy - 2))));
	c.add(courses, tapered(teal(), "Ink Pen", 1.4, 0.3, 0.7));
	c.add(new_polyline([vec2(-30, y0 + 1), vec2(x1, y0 - 5), vec2(x1 + 38, y0 + 40)]), tapered(glow(), "Ink Pen", 2.2, 0.5, 0.9));
	c
}
