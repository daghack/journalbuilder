// The Venom Physic: its pages. A field notebook, kept by someone who sits up
// at night with animals: the hand, what's crossed out, arrows to what's
// meant, measurements, swatches, blots and the rings a mug leaves.
// import "lib/venom_book" as book;

import "lib/venom_kit" as kit;

fn wide() { 1200.0 }
fn tall() { 1600.0 }

// The hand: a cursive, quick, not level. heavy (1): how hard it presses.
fn hand(size, o) {
	let o = #{ color: kit::ink(), heavy: 1.0, shake: 1.0 } + o;
	#{
		style: new_style(new_brush_style(o.color, "Ink Pen", #{ brush_size: size * 0.034 * o.heavy, min_pressure: 0.32, max_pressure: 0.85, pressure_wander: 0.3, pool: 0.3, ink_load: 0.14, redip_every: 46 }), new_handwriting_style(#{ glyph_rotation_jitter: 0.035 * o.shake, glyph_position_jitter: size * 0.02 * o.shake, glyph_scale_jitter: 0.05 * o.shake, baseline_wander: size * 0.16 * o.shake, stroke_warp: size * 0.012 * o.shake })),
		type: new_type_style(glyphset("ayan"), size, #{ joined: true }),
		paragraph: new_paragraph_style(#{ line_height: 1.22, line_start_jitter: size * 0.5, line_gap_jitter: size * 0.12 }),
	}
}
// The same hand in pencil.
fn lead_hand(size) {
	let h = hand(size);
	h.style = new_style(new_brush_style(kit::graphite(), "Pencil", #{ brush_size: size * 0.15, min_pressure: 0.66, max_pressure: 0.78, pressure_wander: 0.2 }), new_handwriting_style(#{ glyph_rotation_jitter: 0.04, baseline_wander: size * 0.18 }));
	h
}

// Words written onto c from `at`, `width` across, the lot turned `a`; gives
// where the next line would start (before it's turned). o: hand's, and
// pencil (false).
fn scrawl(c, words, at, width, size, a, o) {
	let o = #{ pencil: false } + o;
	let h = if o.pencil { lead_hand(size) } else { let q = o; q.remove("pencil"); hand(size, q) };
	let b = write_block(words, at, width, h);
	c.add(b.canvas.rotate_around(at, a * 1.0));
	b.bottom
}
// A word, crossed out: from `at`. Gives how wide it was.
fn struck(c, words, at, size, a, o) {
	let t = write_line(words, vec2(0, 0), hand(size, o));
	let b = t.bounds();
	let d = new_canvas().add(t);
	let pen = kit::sketch(if "color" in o { o.color } else { kit::ink() }, size * 0.040);
	for k in 0..2 {
		let y = b.center.y + kit::jit(size * 0.12) + size * 0.06;
		let pts = [];
		for i in 0..=7 { pts.push(vec2(b.min.x - 4.0 + (b.width + 8.0) * i / 7.0, y + (if i % 2 == 0 { 1 } else { -1 }) * size * random_range(0.02, 0.16))); }
		d.add(new_curve(pts), pen);
	}
	d.rotate_around(vec2(0, 0), a * 1.0).translate_by(at);
	c.add(d);
	b.width
}
// A line under something, gone over; n of them.
fn under(c, from, to, n, color) {
	for i in 0..n {
		let d = vec2(0, i * 6.0);
		let m = (from + to) * 0.5 + d + vec2(kit::jit(10.0), kit::jit(4.0));
		c.add(new_curve([from + d + vec2(kit::jit(6.0), 0), m, to + d + vec2(kit::jit(12.0), kit::jit(3.0))]), kit::sketch(color, 0.8));
	}
}
// An arrow along points, drawn quick.
fn arrow(c, pts, o) {
	let o = #{ color: kit::ink(), w: 0.62, head: 10.0 } + o;
	let way = new_curve(pts);
	c.add(way, kit::sketch(o.color, o.w).changed(#{ passes: 1 }));
	let e = way.point_at(way.length());
	let t = kit::dir(e.angle);
	for m in [0.45, -0.5] { c.add(new_line(e.position - t.rotated(m + kit::jit(0.1)) * o.head * random_range(0.9, 1.3), e.position), kit::line(o.color, o.w * 1.1)); }
}
// A word for a part, and an arrow to it. `at` is the word's near end; side 1
// if the word runs on right of `at`, -1 if it ends there; bend how far the
// arrow bows.
fn point(c, words, at, to, side, o) {
	let o = #{ size: 23.0, color: kit::ink(), bend: 0.16, turn: kit::jit(0.05), pale: false } + o;
	let t = write_line(words, vec2(0, 0), hand(o.size, #{ color: o.color }));
	let b = t.bounds();
	t.translate_by(vec2(if side == 1 { -b.min.x + 8.0 } else { -b.max.x - 8.0 }, -b.center.y)).rotate_around(vec2(0, 0), o.turn).translate_by(at);
	let b = t.bounds();
	let off = vec2(max(0.0, 56.0 - b.min.x) - max(0.0, b.max.x - 1144.0), 0);
	c.add(t.translate_by(off));
	let d = to - at;
	let mid = at + d * 0.5 + vec2(d.y, -d.x) * o.bend;
	let end = to - d.normalized() * 2.0;
	if o.pale { c.add(new_tube(new_curve([at, mid, end]), 4.0).flood(#{ color: "rgba(238, 222, 184, 0.9)" })); }
	arrow(c, [at, mid, end], #{ color: o.color });
}
// A length measured: ticks at each end, and what it came to.
fn measure(c, a, b, words, o) {
	let o = #{ size: 20.0, off: 14.0, color: kit::graphite() } + o;
	let t = (b - a).normalized();
	let n = vec2(t.y, -t.x);
	c.add(new_line(a, b), kit::lead_once(1.3));
	for p in [a, b] { c.add(new_line(p - n * 8, p + n * 8), kit::lead_once(1.5)); }
	let ang = t.angle();
	if ang > PI() / 2.0 { ang -= PI(); } else if ang < -PI() / 2.0 { ang += PI(); }
	c.add(write_at(words, (a + b) * 0.5 + n * o.off, lead_hand(o.size) + #{ turn: ang }));
}
// Strokes in fives.
fn tally(c, n, at, o) {
	let o = #{ color: kit::ink(), h: 22.0 } + o;
	let x = 0.0;
	for i in 0..n {
		if i % 5 == 4 {
			c.add(new_line(at + vec2(x - 30, o.h * 0.8), at + vec2(x + 2, o.h * 0.1)), kit::line(o.color, 0.7));
			x += 14.0;
		} else {
			c.add(new_line(at + vec2(x + kit::jit(1.5), kit::jit(2.0)), at + vec2(x + kit::jit(2.0), o.h + kit::jit(3.0))), kit::line(o.color, 0.7));
			x += 7.0;
		}
	}
}
// A colour tried on the page.
fn swatch(c, at, color, r) {
	let pts = [];
	for i in 0..9 { let a = i * 2.0 * PI() / 9.0; pts.push(at + kit::dir(a) * (r * random_range(0.75, 1.2)) * vec2(1.35, 0.85)); }
	c.add(kit::wash(kit::blob(pts), color, #{ ragged: 3.0 }));
}
// A blot: a splash with a few drops about it.
fn blot(c, at, r, color) {
	let pts = [];
	for i in 0..13 { let a = i * 2.0 * PI() / 13.0; pts.push(at + kit::dir(a) * (r * random_range(0.72, 1.22))); }
	c.add(kit::blob(pts).flood(#{ color: color }, #{ ragged: 1.0 }));
	for i in 0..5 { c.add(new_circle(at + kit::dir(random_range(0.0, 6.28)) * r * random_range(1.5, 3.2), r * random_range(0.05, 0.2)).flood(#{ color: color })); }
}
// The ring a tin mug leaves.
fn mug(c, at, r) {
	let col = "rgba(120, 80, 38, 0.30)";
	let a0 = random_range(0.0, 6.0);
	let out = new_curve((0..=40).map(|i| at + kit::dir(a0 + i * 0.135) * (r + 1.5 * (i * 0.9).sin())));
	c.add(new_tube(out, |t| 3.0 + 7.0 * ((t * 7.0).sin()).abs()).flood(#{ color: col }, #{ texture: "wash", ragged: 1.6 }));
	c.add(new_tube(out.scaled(vec2(0.965, 0.965)).translated(at * 0.035 + vec2(1, 2)), 1.6).flood(#{ color: "rgba(100, 62, 28, 0.30)" }, #{ ragged: 1.0 }));
}

// A leaf: the day in its corner. o: stains (4), fold (none, or a line), wet
// (none, or a region), gutter ("left").
fn leaf(name, n, o) {
	#{ page: new_page(#{ name: name, size: vec2(wide(), tall()) }), seed: n, o: #{ stains: 4, fold: (), wet: (), gutter: "left" } + o }
}
fn day(c, words, at) {
	scrawl(c, words, at, 700.0, 25.0, kit::jit(0.02));
	under(c, at + vec2(-6, 24), at + vec2(words.len() * 9.4, 22), 1, kit::ink());
}
fn bind(leaf, c) {
	let p = leaf.page;
	p.add(c);
	if leaf.o.wet != () { p.add(new_water_damage(leaf.o.wet, #{ seed: leaf.seed, lift: 0.25, runs: 0.25, stain: 0.8, bleed: 1.2 })); }
	p.add(new_stains(#{ seed: leaf.seed, count: leaf.o.stains, size: 420, strength: 0.18, color: "#8a6f4c", rim: 0.8 }));
	if leaf.o.fold != () { p.add(new_fold(leaf.o.fold)); }
	p.add(new_gutter(#{ side: leaf.o.gutter, width: 130, depth: 0.32 }));
	p
}
