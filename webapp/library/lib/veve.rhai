// Vévés: sigils drawn in one heavy ink, a left half and its mirror image.
// Their strokes: combs of ticks along one side of a line (fringe), rows
// of dots (dots, small circles to fill), and what their lines end in: a
// cross with knobbed arms (cross), a crow's foot (trefoil), a fork, a
// fern, a ring; a line ending in one (ray); a half and its mirror image
// (mirror); and a whole sigil, picked by a seed (sigil).
// import "lib/veve" as veve;
//   let cup = new_arc(vec2(600, 500), 120, PI(), 2.0 * PI());
//   page.add(new_canvas().add(cup, heavy).add(veve::fringe(cup), heavy));
//   page.add(new_canvas().add(veve::dots(new_circle(vec2(600, 700), 200)).flood(ink)));
//   page.add(new_canvas().add(veve::sigil(vec2(600, 800), 300, #{ seed: 3 }), #{ lines: heavy, fill: ink }));

import "lib/chance" as chance;

// The unit vec at angle a (0 along +x; y down, so turning clockwise).
fn dir(a) { vec2(a.cos(), a.sin()) }

// ---- strokes ----

// Ticks along one side of `path`, from one end to the other, or once
// round a closed one: the comb vévés hang on their arcs, as a path. o:
// gap (8, from one tick to the next), length (10), side (1, to the left
// of the way it runs: outward round a circle or round an arc drawn
// clockwise, as new_arc draws one from a smaller angle to a larger; -1 to
// the right; 0 across it, half each way).
fn fringe(path, o) {
	let o = #{ gap: 8.0, length: 10.0, side: 1 } + o;
	let ticks = new_path();
	for sub in path.subpaths() {
		let n = (sub.length() / o.gap).floor().to_int();
		if n < 1 { continue; }
		let closed = sub.to_string().contains("Z");
		for p in sub.points_along(if closed { n } else { n + 1 }) {
			let d = dir(p.angle);
			let left = vec2(d.y, -d.x);
			if o.side == 0 {
				ticks.append(new_line(p.position - left * (o.length / 2.0), p.position + left * (o.length / 2.0)));
			} else {
				ticks.append(new_line(p.position, p.position + left * (o.length * o.side)));
			}
		}
	}
	ticks
}

// Dots along `path`, from end to end or once round, as small circles to
// fill (path.flood, or a "fill" part): a vévé's dotted lines and rings. o:
// gap (10, about, fitted to the length), size (2.5, each dot's radius).
fn dots(path, o) {
	let o = #{ gap: 10.0, size: 2.5 } + o;
	let all = new_path();
	for sub in path.subpaths() {
		let n = (sub.length() / o.gap).round().to_int();
		if n < 1 { continue; }
		let closed = sub.to_string().contains("Z");
		for p in sub.points_along(if closed { n } else { n + 1 }) {
			all.append(new_circle(p.position, o.size));
		}
	}
	all
}

// ---- terminals ----
// Each a path, `size` long, at `at`, pointing toward `angle`.

// Three knobs round the tip of an arm running `d`: small circles, one past
// the tip and one each side, about `k` across in all.
fn knobs(tip, d, k) {
	let side = vec2(-d.y, d.x);
	new_path()
		.append(new_circle(tip + d * (k * 0.5), k * 0.17))
		.append(new_circle(tip - d * (k * 0.08) + side * (k * 0.55), k * 0.17))
		.append(new_circle(tip - d * (k * 0.08) - side * (k * 0.55), k * 0.17))
}

// A cross `size` across centred on `at`, its arms ending in three knobs
// each (a cross botonnée), turned by `angle`: the crosses vévés scatter.
fn cross(at, size, angle) {
	let p = new_path();
	for k in 0..4 {
		let d = dir(angle + k * PI() / 2.0);
		let tip = at + d * (size * 0.3);
		p.append(new_line(at, tip));
		p.append(knobs(tip, d, size * 0.36));
	}
	p
}

// A crow's foot: three prongs fanning from `at` toward `angle`, the middle
// one `size` long, each with a knob.
fn trefoil(at, size, angle) {
	let p = new_path();
	for spread in [-0.65, 0.0, 0.65] {
		let d = dir(angle + spread);
		let tip = at + d * (if spread == 0.0 { size } else { size * 0.75 });
		p.append(new_line(at, tip));
		p.append(new_circle(tip + d * (size * 0.08), size * 0.08));
	}
	p
}

// A fork: a prong straight on from `at` toward `angle`, `size` long, and
// two that swing out and up beside it, curling out at their tips.
fn fork(at, size, angle) {
	let d = dir(angle);
	let side = vec2(-d.y, d.x);
	let p = new_path().append(new_line(at, at + d * size));
	for s in [-1.0, 1.0] {
		p.append(new_curve([
			at + d * (size * 0.12),
			at + side * (s * size * 0.36) + d * (size * 0.3),
			at + side * (s * size * 0.42) + d * (size * 0.72),
			at + side * (s * size * 0.62) + d * (size * 0.92),
		]));
	}
	p
}

// A fern: a stem from `from` to `to` with barbs in pairs, leaning toward
// `to` and shorter toward it: a vévé's sprays, and the plumes on its rays.
// o: count (8 pairs), length (a quarter of the stem, the first barbs'),
// spread (0.6, how far each leans off the stem, in radians), taper (0.4,
// the last barbs' length over the first's), bare (0.15, how much of the
// stem from `from` has none).
fn fern(from, to, o) {
	let stem = (to - from).length();
	let o = #{ count: 8, length: stem / 4.0, spread: 0.6, taper: 0.4, bare: 0.15 } + o;
	let d = (to - from) / stem;
	let p = new_path().append(new_line(from, to));
	for k in 0..o.count {
		let t = o.bare + (1.0 - o.bare) * (k * 1.0 / o.count);
		let at = from + (to - from) * t;
		let len = o.length * (1.0 - (1.0 - o.taper) * k / max(o.count - 1, 1));
		for s in [-1.0, 1.0] {
			p.append(new_line(at, at + d.rotated(s * o.spread) * len));
		}
	}
	p
}

// A ring at the end of a line: a circle `size` across just past `at`
// toward `angle`, with ticks round it.
fn ring(at, size, angle) {
	let r = size / 2.0;
	let circle = new_circle(at + dir(angle) * r, r);
	new_path().append(circle).append(fringe(circle, #{ gap: size * 0.32, length: size * 0.22 }))
}

// What a line ends in, by name: "cross", "trefoil", "fork", "fern",
// "ring" or "none"; at `at`, pointing toward `angle`, `size` long.
fn terminal(kind, at, size, angle) {
	let d = dir(angle);
	switch kind {
		"cross" => cross(at + d * (size * 0.5), size, angle),
		"trefoil" => trefoil(at, size * 0.6, angle),
		"fork" => fork(at, size, angle),
		"fern" => fern(at - d * size, at + d * (size * 0.1), #{ count: 5, length: size * 0.45, spread: 0.7, bare: 0.0 }),
		"ring" => ring(at, size * 0.7, angle),
		"none" => new_path(),
		_ => { throw `veve::terminal: the kind should be "cross", "trefoil", "fork", "fern", "ring" or "none", got "${kind}"`; }
	}
}

// A line from `from` to `to` ending in a terminal of `kind`, `size` long.
fn ray(from, to, kind, size) {
	new_path().append(new_line(from, to)).append(terminal(kind, to, size, (to - from).angle()))
}

// `path` and its mirror image across the upright line x = `axis`, as one
// path: a vévé's two halves from one.
fn mirror(path, axis) {
	path.copy().append(path.scaled(vec2(-1, 1)).translated(vec2(2.0 * axis, 0)))
}

// ---- a whole sigil ----

// A vévé about `center`, reaching about `size` from it, picked by o.seed
// (0): an upright axis with a fork or a cross at its top and a fern down
// its foot; a core (a ring, a diamond or a dotted ring with a cross in
// it); cups hung with fringe above and below; rays out to each side
// ending in terminals; crosses scattered in pairs; and a ring of dots
// round it all. #{ lines, fill }: draw the lines in a heavy pen and lay
// the dots flat (canvas.add(sigil, #{ lines: pen, fill: pen })).
fn sigil(center, size, o) {
	let o = #{ seed: 0 } + o;
	let s = o.seed;
	let r = size;
	let c = center;
	let lines = new_path();
	let half = new_path();
	let dotted = new_path();
	let tick = #{ gap: r * 0.055, length: r * 0.07 };
	let dot = #{ gap: r * 0.07, size: r * 0.016 };
	let cross_size = r * 0.2;
	let terminals = ["cross", "trefoil", "fern", "ring", "cross", "fork"];

	// The axis, a fork or a cross at its top, a fern down its foot.
	let top = c + vec2(0, -0.82 * r);
	let foot = c + vec2(0, 0.86 * r);
	lines.append(new_line(top, c + vec2(0, 0.3 * r)));
	lines.append(terminal(if chance::of(s, 0, 0) < 0.6 { "fork" } else { "cross" }, top, r * 0.28, -PI() / 2.0));
	lines.append(fern(c + vec2(0, 0.3 * r), foot, #{ count: 6 + (chance::of(s, 0, 1) * 4.0).to_int(), length: r * 0.13, spread: 0.55, taper: 0.5, bare: 0.1 }));

	// The core.
	let core = chance::of(s, 1, 0);
	let core_r = r * (0.22 + 0.1 * chance::of(s, 1, 1));
	if core < 0.4 {
		lines.append(new_circle(c, core_r));
	} else if core < 0.7 {
		lines.append(new_polygon(c, core_r * 1.2, 4));
	} else {
		dotted.append(dots(new_circle(c, core_r), dot));
		lines.append(cross(c, core_r * 0.9, 0.0));
	}

	// A cup above, hung with fringe, crosses in it; and one below, maybe.
	let cup_r = r * (0.24 + 0.08 * chance::of(s, 2, 0));
	let cup_c = c + vec2(0, -0.42 * r - cup_r * 0.4);
	let cup = new_arc(cup_c, cup_r, PI(), 2.0 * PI());
	lines.append(cup).append(fringe(cup, tick));
	if chance::of(s, 2, 1) < 0.6 {
		half.append(cross(cup_c + vec2(cup_r * 0.45, -cup_r * 0.35), cross_size * 0.8, 0.0));
	}
	if chance::of(s, 2, 2) < 0.55 {
		let under_r = r * (0.26 + 0.06 * chance::of(s, 2, 3));
		let under = new_arc(c + vec2(0, 0.52 * r), under_r, 0.0, PI());
		lines.append(under).append(fringe(under, tick));
	}

	// Rays out to each side, ending in terminals.
	let rays = 1 + (chance::of(s, 3, 0) * 2.0).to_int();
	for k in 0..rays {
		let a = -PI() / 2.0 + (0.5 + 0.9 * (k + chance::of(s, 3, k + 1) * 0.6) / rays);
		let from = c + dir(a) * (core_r * 1.05);
		let to = c + dir(a) * (r * (0.66 + 0.16 * chance::of(s, 4, k)));
		let kind = terminals[(chance::of(s, 5, k) * terminals.len()).to_int() % terminals.len()];
		half.append(ray(from, to, kind, r * 0.17));
	}

	// An arm across, maybe, ending each side in a terminal.
	if chance::of(s, 8, 0) < 0.5 {
		let kind = terminals[(chance::of(s, 8, 1) * terminals.len()).to_int() % terminals.len()];
		half.append(ray(c + vec2(core_r * 1.05, 0), c + vec2(r * (0.7 + 0.12 * chance::of(s, 8, 2)), 0), kind, r * 0.17));
	}

	// Crosses in pairs, and a ring of dots round it all.
	half.append(cross(c + vec2(r * (0.45 + 0.15 * chance::of(s, 6, 0)), r * (0.32 + 0.2 * chance::of(s, 6, 1))), cross_size, 0.0));
	if chance::of(s, 7, 0) < 0.7 {
		dotted.append(dots(new_circle(c, r * (0.55 + 0.08 * chance::of(s, 7, 1))), dot));
	} else {
		dotted.append(dots(new_arc(c, r * 0.6, PI() * 0.15, PI() * 0.85), dot));
	}
	lines.append(mirror(half, c.x));
	#{ lines: lines, fill: dotted }
}
