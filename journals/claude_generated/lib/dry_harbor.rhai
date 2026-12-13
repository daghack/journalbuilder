// The Dry Harbor Tide Book: the book itself. A harbor master's tide book,
// its leaves ruled and printed with a form at the head of each, written
// over by three hands: the keeper's sepia dip pen, a finder's blue
// ballpoint and a child's orange crayon. Here are the inks, the pens and
// hands, the printed leaf, the big lettered headings, notes, arrows and
// what gets taped, pinned and spilt on a working notebook.
// import "lib/dry_harbor" as book;
//
//   let leaf = book::sheet("hermits", 3, #{});
//   book::header(leaf, #{ sheet: 3, date: "Thurs. Sept. 11", fathoms: "3" });
//   book::title(leaf, "HERMIT SHACKS", vec2(600, 250), 96.0, #{});
//   book::jot(leaf, "They walk in line.", vec2(160, 900), 500, book::keeper(30.0));
//   journal_entry.add(book::bind(leaf));

import "lib/chance" as chance;
import "lib/shapes" as shapes;

// ---- inks ----

// The keeper's ink: iron gall gone brown, and the paler brown her
// hatching thins to.
fn sepia() { "#3a2313" }
fn umber() { "#6b4626" }
// Red ink, for warnings and what matters.
fn red() { "#9c2b17" }
// The finder's ballpoint.
fn blue() { "#1e3c7c" }
// The child's crayon.
fn crayon() { "#e2681f" }
// The printer's ink of the ruled form, and its rules.
fn print_ink() { "#2f5b7a" }
fn rule_ink() { "rgba(58, 110, 146, 0.30)" }
fn margin_ink() { "rgba(178, 54, 40, 0.45)" }
// Graphite.
fn graphite() { "#55524c" }
// Tints laid under the ink in thin watercolour.
fn sea_tint() { "rgba(70, 118, 124, 0.4)" }
fn sky_tint() { "rgba(104, 140, 170, 0.35)" }
fn grass_tint() { "rgba(116, 132, 66, 0.38)" }
fn corn_tint() { "rgba(196, 160, 60, 0.42)" }
fn brick_tint() { "rgba(168, 74, 46, 0.36)" }
fn rust_tint() { "rgba(150, 82, 40, 0.4)" }
fn slate_tint() { "rgba(84, 92, 104, 0.3)" }
fn lamp_tint() { "rgba(236, 186, 70, 0.6)" }

// Paper keeps inks no lighter than a mid-tone (light ones are drawn dark
// on parchment), so what's lighter than the leaf is drawn in a picture's
// colour instead, which is kept: images/dry_harbor_NAME.png, one colour
// each. white, paper (a cream card), card (manila), tape (clear, yellowed),
// lamp (lamplight), glow (lamplight, faint).
fn paint(name) { new_image_paint(image(`dry_harbor_${name}`)) }

// ---- pens ----

// A hand that goes over each line `passes` times, the goings-over ending
// up to `stray` apart, every line wavering by up to `warp`.
fn hand(passes, stray, warp) {
	new_handwriting_style(#{ passes: passes, pass_end_jitter: stray, stroke_warp: warp, stroke_warp_length: 46.0 })
}

// The keeper's dip pen for a drawing's lines: swelling and thinning,
// pooling a little at the foot of a stroke, the hand not quite steady.
fn line(ink, w) {
	new_style(new_brush_style(ink, "Rough Ink", #{ brush_size: w,
		min_pressure: 0.3, max_pressure: 0.72, pressure_profile: "taper", pressure_wander: 0.18,
		pool: 0.3, pool_depth: 0.3, color_jitter: 0.03,
	}), hand(1, 0.0, w * 0.5))
}

// A line gone over twice, not quite on itself: a sketch's outline.
fn sketch(ink, w) {
	new_style(new_brush_style(ink, "Rough Ink", #{ brush_size: w,
		min_pressure: 0.25, max_pressure: 0.68, pressure_profile: "taper", pressure_wander: 0.2, color_jitter: 0.03,
	}), hand(2, w * 1.2, w * 0.8))
}

// The finest line: hatching, hairs, the grain of wood.
fn hair(ink, w) {
	new_style(new_brush_style(ink, "Ink Pen", #{ brush_size: w,
		min_pressure: 0.2, max_pressure: 0.6, pressure_profile: "taper", pressure_wander: 0.25,
	}), hand(1, 0.0, w * 0.4))
}

// A heavy even stroke: a solid dark's hatching, a heading's edge.
fn heavy(ink, w) {
	new_style(new_brush_style(ink, "Rough Ink", #{ brush_size: w,
		min_pressure: 0.7, max_pressure: 0.9, pressure_profile: "constant", pressure_wander: 0.1, color_jitter: 0.03,
	}), hand(1, 0.0, w * 0.2))
}

// The printer's line: ruled, even, a little faint.
fn printed_line(ink, w) {
	new_style(new_brush_style(ink, "Ink Pen", #{ brush_size: w, min_pressure: 0.6, max_pressure: 0.6, pressure_profile: "constant" }), hand(1, 0.0, 0.0))
}

// The finder's ballpoint: even, thin, skipping now and then.
fn ballpoint(w) {
	new_style(new_brush_style(blue(), "Ink Pen", #{ brush_size: w,
		min_pressure: 0.5, max_pressure: 0.66, pressure_profile: "constant", pressure_wander: 0.3, color_jitter: 0.05,
	}), hand(1, 0.0, w * 0.4))
}

// The child's crayon: waxy, broad, pressed hard.
fn crayon_pen(ink, w) {
	new_style(new_brush_style(ink, "Charcoal", #{ brush_size: w,
		min_pressure: 0.55, max_pressure: 0.85, pressure_profile: "taper", pressure_wander: 0.3,
	}), hand(1, 0.0, w * 0.6))
}

// A pencil's line.
fn pencil(w) {
	new_style(new_brush_style(graphite(), "Pencil", #{ brush_size: w, min_pressure: 0.3, max_pressure: 0.55, pressure_profile: "taper" }), hand(1, 0.0, w * 0.4))
}

// A wash of watercolour under the lines.
fn wash_pen(ink, w) {
	new_style(new_brush_style(ink, "Smooth Watercolor", #{ brush_size: w, min_pressure: 0.2, max_pressure: 0.4, pressure_profile: "taper", pressure_wander: 0.3 }), hand(1, 0.0, 0.0))
}

// A closed shape washed in `ink`: thin watercolour laid across it in
// strokes `gap` apart (o.gap, 16), wide enough to run together. As a
// canvas.
fn tint(region, ink, o) {
	let c = new_canvas();
	if region.is_empty { return c; }
	let gap = o.gap ?? 14.0;
	c.add(region.hatch(gap, #{ angle: o.angle ?? 0.5, roughness: gap * 0.3, inset: o.inset ?? gap * 0.85, fill_rule: "nonzero" }), new_style(new_brush_style(ink, "Rough Watercolor", #{ brush_size: gap * 0.8,
		min_pressure: 0.15, max_pressure: 0.32, pressure_profile: "taper", pressure_wander: 0.35,
	}), hand(1, 0.0, gap * 0.2)));
	c
}

// A closed shape filled with what a picture's colour paints (paint):
// strokes `gap` apart, wide enough to close up. As a canvas.
fn cover(region, name, gap) {
	let c = new_canvas();
	if region.is_empty { return c; }
	c.add(region.hatch(gap, #{ angle: 0.4, fill_rule: "nonzero" }), new_style(new_brush_style(paint(name), "Ink Pen", #{ brush_size: gap * 1.3,
		min_pressure: 1.0, max_pressure: 1.0, pressure_profile: "constant",
	}), hand(1, 0.0, 0.0)));
	c
}

// A closed shape filled solid in `ink`: hatched close two ways and
// stroked as wide as the gap. As a canvas.
fn solid(region, ink, gap) {
	let c = new_canvas();
	if region.is_empty { return c; }
	c.add(region.hatch(gap, #{ angle: [0.6, 0.6 + PI() / 2.0], roughness: gap * 0.4, fill_rule: "nonzero" }), new_style(new_brush_style(ink, "Rough Ink", #{ brush_size: gap / 2.6,
		min_pressure: 0.78, max_pressure: 0.95, pressure_profile: "constant", color_jitter: 0.04,
	}), hand(1, 0.0, 0.0)));
	c
}

// Shading: `region` hatched `gap` apart at `angle`, in hair. o.cross adds
// a second layer across; o.lit leaves bare what the region moved that far
// covers, so the hatching lies on the shadow side. As a path.
fn shading(region, gap, angle, o) {
	let angles = if o.cross ?? false { [angle, angle + 1.2] } else { [angle] };
	let lines = region.hatch(gap, #{ angle: angles, roughness: gap * 0.35, bow: gap * 0.15, inset: o.inset ?? 0.0, fill_rule: "nonzero" });
	if o.lit != () { lines.erase_inside(region.translated(o.lit), #{ fill_rule: "nonzero" }); }
	lines
}

// ---- hands ----

// The keeper's hand, nivelia's letters with plain figures, in her dip
// pen, dipped every so often, the lines not quite level.
fn keeper(size) { keeper_in(size, sepia()) }
fn keeper_in(size, ink) {
	#{
		style: new_style(new_brush_style(ink, "Rough Ink", #{ brush_size: size * 0.045,
			min_pressure: 0.35, max_pressure: 0.78, pressure_profile: "taper", pressure_wander: 0.2, color_jitter: 0.04,
			ink_load: 0.3, redip_every: 70,
		}), new_handwriting_style(#{ glyph_rotation_jitter: 0.035, glyph_position_jitter: [size * 0.02, size * 0.035], glyph_scale_jitter: 0.05, baseline_wander: size * 0.08 })),
		type: new_type_style(glyphset("nivelia", #{ fallback: "plain" }), size, #{ glyph_tracking: 0.03 }),
		paragraph: new_paragraph_style(#{ layout: "words", line_height: 1.42, line_start_jitter: size * 0.12, line_gap_jitter: size * 0.05, clearance: size * 0.25 }),
	}
}

// The finder's hand: the same letters, larger and upright, in ballpoint.
fn finder(size) {
	#{
		style: new_style(new_brush_style(blue(), "Ink Pen", #{ brush_size: size * 0.04,
			min_pressure: 0.5, max_pressure: 0.66, pressure_profile: "constant", pressure_wander: 0.3, color_jitter: 0.05,
		}), new_handwriting_style(#{ glyph_rotation_jitter: 0.05, glyph_position_jitter: [size * 0.03, size * 0.04], glyph_scale_jitter: 0.07, baseline_wander: size * 0.12 })),
		type: new_type_style(glyphset("nivelia", #{ fallback: "plain" }), size, #{ glyph_tracking: 0.05, skew: -0.04 }),
		paragraph: new_paragraph_style(#{ layout: "words", line_height: 1.38, line_start_jitter: size * 0.2, line_gap_jitter: size * 0.08, clearance: size * 0.25 }),
	}
}

// The child's hand: big plain capitals in crayon, wandering.
fn pip(size) {
	#{
		style: new_style(new_brush_style(crayon(), "Charcoal", #{ brush_size: size * 0.11,
			min_pressure: 0.6, max_pressure: 0.9, pressure_profile: "constant", pressure_wander: 0.3,
		}), new_handwriting_style(#{ glyph_rotation_jitter: 0.14, glyph_position_jitter: [size * 0.06, size * 0.1], glyph_scale_jitter: 0.16, baseline_wander: size * 0.18 })),
		type: new_type_style(glyphset("plain"), size, #{ glyph_tracking: 0.14 }),
		paragraph: new_paragraph_style(#{ layout: "words", line_height: 1.3, line_start_jitter: size * 0.3, clearance: size * 0.3 }),
	}
}

// The printer's type: plain capitals, crisp and even.
fn type_hand(size, ink) {
	#{
		style: new_style(new_brush_style(ink, "Ink Pen", #{ brush_size: size * 0.055, min_pressure: 0.62, max_pressure: 0.62, pressure_profile: "constant" }), new_handwriting_style()),
		type: new_type_style(glyphset("plain"), size, #{ glyph_tracking: 0.16 }),
		paragraph: new_paragraph_style(#{ layout: "words", line_height: 1.25, clearance: size * 0.2 }),
	}
}

// A typewriter's: plain letters struck unevenly, a little off the line.
fn typed(size, ink) {
	#{
		style: new_style(new_brush_style(ink, "Rough Ink", #{ brush_size: size * 0.05, min_pressure: 0.55, max_pressure: 0.8, pressure_profile: "constant", pressure_wander: 0.25, color_jitter: 0.08 }),
			new_handwriting_style(#{ glyph_position_jitter: [size * 0.012, size * 0.03], glyph_rotation_jitter: 0.012 })),
		type: new_type_style(glyphset("plain"), size, #{ glyph_tracking: 0.12 }),
		paragraph: new_paragraph_style(#{ layout: "words", line_height: 1.3, clearance: size * 0.2 }),
	}
}

// The keeper's block capitals: plain letters in her dip pen, careful,
// for what she means to be read.
fn capitals(size, ink) {
	#{
		style: new_style(new_brush_style(ink, "Rough Ink", #{ brush_size: size * 0.06,
			min_pressure: 0.45, max_pressure: 0.8, pressure_profile: "taper", pressure_wander: 0.15, color_jitter: 0.04,
		}), new_handwriting_style(#{ glyph_rotation_jitter: 0.03, glyph_position_jitter: [size * 0.02, size * 0.03], glyph_scale_jitter: 0.04, baseline_wander: size * 0.05 })),
		type: new_type_style(glyphset("plain"), size, #{ glyph_tracking: 0.2 }),
		paragraph: new_paragraph_style(#{ layout: "words", line_height: 1.4, clearance: size * 0.25 }),
	}
}

// ---- writing ----

// `text` written in `hand` on one line centred on `at`.
fn centred(text, at, hand) {
	let w = write_line(text, vec2(0, 0), hand);
	let b = w.bounds();
	w.translate_by(at - b.center)
}

// A note: `text` wrapped to `width` from `at` (its first line's top left)
// in `hand`, turned `turn` about `at`. Gives #{ canvas, hole, bottom }, the
// hole the box round what's written, to keep other writing out.
fn note(text, at, width, hand, turn) {
	let size = hand.type.glyph_scale;
	let block = write_block(text, at + vec2(0, size * 0.9), width, hand);
	let written = block.canvas;
	let b = written.bounds();
	let box = new_rectangle(b.center, b.width + size * 0.6, b.height + size * 0.5);
	#{ canvas: written.rotate_around(at, turn), hole: box.rotate_around(at, turn), bottom: block.bottom }
}

// ---- the leaf ----

// A leaf of the tide book: #{ name, size, seed, under, figures, over,
// avoid }. under is the printed form and what's soaked into the paper;
// figures the ink; over what's laid on top since (tape, tags, the photo).
// o: ruled (true), the form's rules; margin (true), its red rule; form
// (true), the printed head; stains (2) of coffee and tea; foxing (90).
fn sheet(name, seed, o) {
	let size = o.size ?? vec2(1200, 1600);
	let leaf = #{ name: name, size: size, seed: seed, under: new_canvas(), figures: new_canvas(), over: new_canvas(), avoid: new_avoidance_tree() };
	if o.ruled ?? true { leaf.under.add(rules(size, o)); }
	if o.form ?? true { leaf.under.add(form(size, o)); }
	leaf.under.add(foxing(size, seed, o.foxing ?? 90));
	for k in 0..(o.stains ?? 1) {
		let at = vec2(160 + (size.x - 320) * chance::of(seed, k, 11), 260 + (size.y - 420) * chance::of(seed, k, 12));
		leaf.under.add(stain(at, 50.0 + 70.0 * chance::of(seed, k, 13), seed * 10 + k));
	}
	leaf
}

// The printed rules: faint blue lines every 44 down the leaf below the
// head, and a red rule down the left margin.
fn rules(size, o) {
	let c = new_canvas();
	let top = o.rule_top ?? 252.0;
	let gap = o.rule_gap ?? 44.0;
	let lines = new_path();
	let y = top;
	while y < size.y - 60.0 {
		lines.append(new_line(vec2(56, y), vec2(size.x - 56, y)));
		y += gap;
	}
	c.add(lines, printed_line(rule_ink(), 1.3));
	if o.margin ?? true {
		c.add(new_line(vec2(150, 150), vec2(150, size.y - 50)), printed_line(margin_ink(), 1.4));
		c.add(new_line(vec2(156, 150), vec2(156, size.y - 50)), printed_line(margin_ink(), 0.9));
	}
	c
}

// The printed head of a leaf: the book's name and the boxes the keeper
// fills in each day.
fn form(size, o) {
	let c = new_canvas();
	let ink = "rgba(47, 91, 122, 0.78)";
	let t = type_hand(15.0, ink);
	let big = type_hand(20.0, ink);
	c.add(new_line(vec2(56, 96), vec2(size.x - 56, 96)), printed_line(ink, 2.4));
	c.add(new_line(vec2(56, 101), vec2(size.x - 56, 101)), printed_line(ink, 0.9));
	c.add(write_line("PORT OF DRY HARBOR  ~  TIDE BOOK", vec2(64, 80), big));
	c.add(write_line("SHEET No.", vec2(size.x - 250, 80), t));
	// the boxes: date, high water (time, fathoms), low water, wind, keeper
	let y = 150.0;
	let fields = [["DATE", 64.0, 290.0], ["HIGH WATER", 300.0, 520.0], ["FMS.", 530.0, 640.0], ["LOW WATER", 650.0, 840.0], ["WIND", 850.0, 980.0], ["KEEPER", 990.0, size.x - 56.0]];
	for f in fields {
		c.add(write_line(f[0], vec2(f[1], y - 26.0), t));
		c.add(new_line(vec2(f[1], y + 12.0), vec2(f[2], y + 12.0)), printed_line(ink, 0.9));
	}
	c.add(new_line(vec2(56, 198), vec2(size.x - 56, 198)), printed_line(ink, 0.9));
	c
}

// The keeper's entries in the head's boxes: o.sheet, date, time, fathoms,
// low, wind, each a string, in o.hand (keeper's, by size); the keeper's
// name, gone (a smear where the tide's taken it) unless o.keeper.
fn header(leaf, o) {
	let by = o.hand ?? |size| keeper(size);
	let h = by.call(25.0);
	let c = new_canvas();
	if o.sheet != () { c.add(write_line(o.sheet, vec2(leaf.size.x - 152, 78), by.call(34.0))); }
	if o.date != () { c.add(write_line(o.date, vec2(70, 156), h)); }
	if o.time != () { c.add(write_line(o.time, vec2(306, 156), h)); }
	if o.fathoms != () { c.add(write_line(o.fathoms, vec2(560, 154), by.call(36.0))); }
	if o.low != () { c.add(write_line(o.low, vec2(656, 156), h)); }
	if o.wind != () { c.add(write_line(o.wind, vec2(856, 156), by.call(21.0))); }
	// the keeper's name: there was writing here, unless o.keeper (a canvas)
	// says what's written there now
	if o.keeper != () { c.add(o.keeper); } else { c.add(smear(vec2(1010, 156), 120.0, leaf.seed)); }
	leaf.figures.add(c);
}

// Where writing was and the water took it: a pale blot, and in it the
// ghost of the loops that were there. As a canvas.
fn smear(at, width, seed) {
	let c = new_canvas();
	let blot = new_path();
	for k in 0..5 {
		let middle = at + vec2(width * (0.08 + 0.84 * k / 4.0), 3.0 * chance::either_way(seed, k, 61));
		let round = new_circle(middle, 13.0 + 7.0 * chance::of(seed, k, 62));
		blot = if blot.is_empty { round } else { blot.union(round) };
	}
	c.add(tint(blot, "rgba(150, 118, 72, 0.16)", #{ gap: 7.0, inset: 4.0 }));
	c.add(ghost(at, width, seed, "rgba(58, 35, 19, 0.18)"));
	c
}

// The ghost of writing gone pale: loops along from `at`, `width` long, in
// `ink`. As a canvas.
fn ghost(at, width, seed, ink) {
	let c = new_canvas();
	let pts = [];
	for j in 0..=84 {
		let t = j / 84.0;
		let a = t * 2.0 * PI() * (width / 15.0);
		pts.push(at + vec2(width * (0.06 + 0.86 * t) - 5.0 * a.sin(), -2.0 - 7.0 * a.cos() + 3.0 * (t * 5.0 + seed).sin()));
	}
	c.add(new_curve(pts), new_style(new_brush_style(ink, "Ink Pen", #{ brush_size: 1.3, min_pressure: 0.2, max_pressure: 0.6, pressure_profile: "taper", pressure_wander: 0.5 }), hand(1, 0.0, 1.5)));
	c
}

// Brown specks, a few hundred, in clouds.
fn foxing(size, seed, count) {
	let c = new_canvas();
	let clouds = [];
	for k in 0..4 { clouds.push(vec2(80 + (size.x - 160) * chance::of(seed, k, 40), 80 + (size.y - 160) * chance::of(seed, k, 41))); }
	let dots = new_path();
	for k in 0..count {
		let near = clouds[k % 4];
		let a = 6.283 * chance::of(seed, k, 43);
		let at = near + vec2(a.cos(), a.sin()) * (30.0 + 170.0 * chance::of(seed, k, 42)) * chance::of(seed, k, 44);
		dots.append(new_circle(at, 0.5 + 2.0 * (chance::of(seed, k, 45) ** 3.0)));
	}
	c.add(dots, new_style(new_brush_style("rgba(118, 70, 28, 0.35)", "Ink Pen", #{ brush_size: 2.0, min_pressure: 0.4, max_pressure: 0.7, pressure_profile: "constant" }), hand(1, 0.0, 0.0)));
	c
}

// A mug's ring: a thin brown rim, heavier where it sat heavier, and a
// fainter piece of another where it was put down again. As a canvas.
fn stain(at, r, seed) {
	let c = new_canvas();
	let pen = new_style(new_brush_style("rgba(122, 78, 36, 0.3)", "Rough Watercolor", #{ brush_size: 2.0 + r * 0.03, min_pressure: 0.15, max_pressure: 0.85, pressure_profile: "taper", pressure_wander: 0.6 }), hand(1, 0.0, r * 0.01));
	c.add(rim(at, r, 6.283 * chance::of(seed, 1, 1), 6.6, seed), pen);
	let again = at + vec2(r * 0.18, -r * 0.1).rotated(6.283 * chance::of(seed, 2, 1));
	c.add(rim(again, r * 0.99, 6.283 * chance::of(seed, 3, 1), 2.2 + 1.5 * chance::of(seed, 4, 1), seed + 7), new_style(new_brush_style("rgba(122, 78, 36, 0.18)", "Rough Watercolor", #{ brush_size: 1.5 + r * 0.02, min_pressure: 0.1, max_pressure: 0.7, pressure_profile: "taper", pressure_wander: 0.6 }), hand(1, 0.0, r * 0.01)));
	c
}

// An arc of a mug's rim about `at`, `r` across, from angle `from` round
// `span`, not quite round. As a path.
fn rim(at, r, from, span, seed) {
	let pts = [];
	for k in 0..=48 {
		let a = from + span * k / 48.0;
		pts.push(at + vec2(a.cos(), a.sin()) * r * (1.0 + 0.025 * (a * 3.0 + seed).sin()));
	}
	new_curve(pts)
}

// The leaf as a page: what's under, the ink, what's on top.
fn bind(leaf) {
	let page = new_canvas();
	page.add(leaf.under);
	page.add(leaf.figures);
	page.add(leaf.over);
	new_page(#{ name: leaf.name, size: leaf.size }).add(page)
}

// Puts `canvas` on the leaf and keeps notes `margin` off its hull. Gives
// the canvas.
fn place(leaf, canvas, margin) {
	leaf.figures.add(canvas);
	leaf.avoid.add_hull(canvas, #{ margin: margin });
	canvas
}

// A note on the leaf (note), kept clear of what's on it; o.turn (0).
// Gives the note.
fn jot(leaf, text, at, width, hand, o) {
	let h = hand;
	h.avoid = leaf.avoid;
	let n = ();
	try {
		n = note(text, at, width, h, o.turn ?? 0.0);
	} catch (e) {
		print(`jot: no room for "${text.sub_string(0, 24)}..." at ${at}`);
		n = note(text, at, width, hand, o.turn ?? 0.0);
	}
	leaf.figures.add(n.canvas);
	leaf.avoid.add_region(n.hole, #{ margin: o.margin ?? 4.0 });
	n
}

// The line at the foot of a leaf, in the keeper's capitals.
fn foot(leaf, text) {
	leaf.figures.add(centred(text, vec2(leaf.size.x / 2.0, leaf.size.y - 54.0), capitals(21.0, umber())));
}

// ---- headings ----

// Big lettered capitals, as the keeper heads a page: each letter's
// strokes thickened into a fat outline, inked round twice, with a shadow
// hatched down and to the right. `text` centred on `at`, `size` tall.
// o: weight (0.13 of the size, how fat), ink (sepia()), shadow (true),
// fill (none, or a tint for the letters' insides), tracking (0.08),
// glyphset ("plain"), lean (0). Gives #{ canvas, shape, hole }: the
// letters' outline, and a box round it all.
fn title(text, at, size, o) {
	let gs = glyphset(o.glyphset ?? "plain");
	let ink = o.ink ?? sepia();
	let weight = size * (o.weight ?? 0.13);
	let gap = size * (o.tracking ?? 0.08);
	let glyphs = gs.glyphs(text);
	let letters = new_path();
	let x = 0.0;
	for g in glyphs {
		if g.is_blank { x += size * 0.42; continue; }
		g.scale = size;
		g.skew = o.lean ?? 0.0;
		g.position = vec2(0, 0);
		let b = g.path().bounds();
		g.position = vec2(x - b.min.x + weight, 0);
		letters.append(g.path().offset(weight, #{ join: "round", caps: "round" }));
		x += b.width + weight * 2.0 + gap;
	}
	let shape = new_path();
	for s in letters.subpaths() {
		shape = if shape.is_empty { s.copy() } else { shape.union(s) };
	}
	let b = shape.bounds();
	shape.translate_by(at - b.center);
	let c = new_canvas();
	if o.fill != () { c.add(tint(shape, o.fill, #{ gap: max(weight * 0.9, 6.0) })); }
	if o.hatch ?? false { c.add(shading(shape, max(weight * 0.22, 2.2), 0.9, #{ inset: weight * 0.25 }), hair(ink, max(weight * 0.08, 0.8))); }
	if o.shadow ?? true {
		let off = vec2(weight * 0.9, weight * 0.9);
		let shadow = shape.copy().translate_by(off).subtract(shape);
		c.add(shading(shadow, max(weight * 0.28, 2.4), -0.8, #{}), hair(ink, max(weight * 0.09, 0.9)));
	}
	c.add(shape, sketch(ink, max(weight * 0.16, 1.4)));
	let bb = shape.bounds();
	#{ canvas: c, shape: shape, hole: new_rectangle(bb.center + vec2(weight * 0.45, weight * 0.45), bb.width + weight * 2.0, bb.height + weight * 2.0) }
}

// ---- marks ----

// A hand-drawn arrow from `from` to `to`, bowed `bend` to its left (a
// fraction of its length, negative to the right), its head two strokes.
// As a canvas in `pen`.
fn arrow(from, to, bend, pen) {
	let d = to - from;
	let len = d.length();
	let n = vec2(-d.y, d.x) / len;
	let mid = (from + to) / 2.0 + n * len * bend;
	let p = new_path().move_to(from).quad_to(mid, to);
	let back = (mid - to).normalized();
	let head = 10.0 + len * 0.04;
	let c = new_canvas();
	c.add(p, pen);
	c.add(new_path().move_to(to + back.rotated(0.45) * head).line_to(to).line_to(to + back.rotated(-0.45) * head), pen);
	c
}

// A loop drawn round something to mark it: an ellipse about `at`, gone
// round once and a bit more, not closing on itself. As a path.
fn ring_round(at, rx, ry, seed) {
	let pts = [];
	for k in 0..=40 {
		let a = -2.0 + k * (2.0 * PI() + 0.6) / 40.0;
		let wob = 1.0 + 0.05 * (a * 2.0 + seed).sin() + 0.04 * k / 40.0;
		pts.push(at + vec2(a.cos() * rx * wob, a.sin() * ry * wob));
	}
	new_curve(pts)
}

// An underline that wavers, from `a` along to `b`.
fn underline(a, b, seed) {
	let pts = [];
	for k in 0..=8 { pts.push(a + (b - a) * (k / 8.0) + vec2(0, 2.0 * (k * 1.3 + seed).sin())); }
	new_curve(pts)
}

// ---- what's stuck on ----

// A strip of tape `w` by `h` about `at`, turned `turn`: yellowed and
// clear, its ends torn. As a canvas.
fn tape(at, w, h, turn, seed) {
	let c = new_canvas();
	let pts = [];
	let n = 7;
	for k in 0..=n { pts.push(vec2(-w / 2.0 + w * k / n, -h / 2.0)); }
	for k in 0..=n { pts.push(vec2(w / 2.0 + 3.0 * chance::either_way(seed, k, 1), -h / 2.0 + h * k / n)); }
	for k in 0..=n { pts.push(vec2(w / 2.0 - w * k / n, h / 2.0)); }
	for k in 0..=n { pts.push(vec2(-w / 2.0 + 3.0 * chance::either_way(seed, k, 2), h / 2.0 - h * k / n)); }
	let outline = new_polyline(pts, #{ closed: true }).rotate_around(vec2(0, 0), turn).translate_by(at);
	c.add(cover(outline, "tape", 4.0));
	c.add(outline, new_style(new_brush_style("rgba(150, 120, 60, 0.35)", "Ink Pen", #{ brush_size: 1.0, min_pressure: 0.5, max_pressure: 0.5, pressure_profile: "constant" }), hand(1, 0.0, 0.0)));
	c
}

// A pin's head and its shadow at `at`.
fn pin(at, ink) {
	let c = new_canvas();
	c.add(new_circle(at + vec2(3, 4), 7.0), wash_pen("rgba(40, 30, 20, 0.3)", 6.0));
	c.add(solid(new_circle(at, 7.0), ink, 2.0));
	c.add(new_circle(at - vec2(2.5, 2.5), 1.6), new_style(new_brush_style(paint("white"), "Ink Pen", #{ brush_size: 1.6 }), hand(1, 0.0, 0.0)));
	c
}
