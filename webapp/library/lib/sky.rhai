// Night skies and night water, as the moon journals paint them: the dark
// washed on or laid in velvet, light as halos and glows, stars scattered
// through a shape, water rippled in perspective, what stands over it
// reflected and broken, and the moon's road. Each gives what it draws (a
// canvas to add, or a path to draw or leave bare) and draws nothing
// itself; every options map can be left out.
// import "lib/sky" as sky;
//
//   let night = sky::wash(new_rectangle(vec2(600, 500), 1200, 1000), "#0d1730");
//   let lights = sky::stars(night_shape, 120, #{ seed: 4, ink: "#c9a64a" });
//   let sea = sky::ripples(water_shape, 640.0, #{ ink: "#1d8790" });

import "lib/shapes" as shapes;
import "lib/chance" as chance;
import "lib/engraving" as engraving;

// `brush` in `colour`, `w` wide, pressed evenly from lo to hi.
fn pen(colour, brush, w, lo, hi) {
	new_style(new_brush_style(colour, brush, #{ brush_size: w, min_pressure: lo, max_pressure: hi, pressure_profile: "constant" }), new_handwriting_style())
}

// ---- the dark ----

// Night washed over `region` (closed subpaths, merged): level strokes of
// rough watercolour o.w (34) wide, o.gap (half that) apart, o.holes (a
// path) left bare. The brush spills about twice its width past the
// region's edge and into a hole, so cut the region that much smaller
// than the wash is to reach, and a hole that much bigger. o: w, gap, angle (0.02),
// brush ("Rough Watercolor"), lo and hi pressure (0.6, 0.9), holes.
fn wash(region, colour, o) {
	let w = o.w ?? 34.0;
	let gap = o.gap ?? w * 0.5;
	let lines = region.hatch(gap, #{ angle: [o.angle ?? 0.02], roughness: gap * 0.6, fill_rule: "nonzero" });
	if o.holes != () && !o.holes.is_empty { lines.erase_inside(o.holes, #{ fill_rule: "nonzero" }); }
	let c = new_canvas();
	if !lines.is_empty { c.add(lines, pen(colour, o.brush ?? "Rough Watercolor", w, o.lo ?? 0.6, o.hi ?? 0.9)); }
	c
}

// `region` filled with a mezzotint's velvet black: Mezzotint strokes o.w
// (9) wide, close, at o.angle (1.15), o.holes left bare.
fn velvet(region, colour, o) {
	let w = o.w ?? 9.0;
	let gap = o.gap ?? w * 0.42;
	let lines = region.hatch(gap, #{ angle: [o.angle ?? 1.15], roughness: gap * 0.5, fill_rule: "nonzero" });
	if o.holes != () && !o.holes.is_empty { lines.erase_inside(o.holes, #{ fill_rule: "nonzero" }); }
	let c = new_canvas();
	if !lines.is_empty { c.add(lines, pen(colour, "Mezzotint", w, 0.78, 0.96)); }
	c
}

// ---- light ----

// A glow about `centre`: o.n (4) airbrushed rings from r0 out to r1,
// squashed to o.squash (1) of their width, strongest at r0 and fading
// out (o.strength, 0.6, at the inmost; o.w, the airbrush, (r1 - r0) / n
// * 2.2).
fn halo(centre, r0, r1, colour, o) {
	let n = o.n ?? 4;
	let w = o.w ?? (r1 - r0) / n * 2.2;
	let s = o.strength ?? 0.6;
	let squash = o.squash ?? 1.0;
	let c = new_canvas();
	for k in 0..n {
		let t = k / max(n - 1, 1).to_float();
		let r = r0 + (r1 - r0) * t;
		let p = s * (1.0 - t * 0.85);
		c.add(shapes::closed(shapes::ellipse_points(centre, r, r * squash, 96)), pen(colour, "Airbrush", w, p * 0.9, p));
	}
	c
}

// Light about `path`: one stroke of Glow, `w` wide, pressed o.pressure
// (0.85): a halo round a moon, a lamp, a lit edge. Glow doesn't build up,
// so strokes of it crossing don't brighten.
fn glow(path, colour, w, o) {
	let p = o.pressure ?? 0.85;
	new_canvas().add(path, pen(colour, "Glow", w, p, p))
}

// A star at `at`, `size` across: a dot, and for a bright one rays, four
// and then eight. As a path, to draw in a fine pen.
fn star(at, size) {
	let mark = new_circle(at, max(size * 0.12, 0.4));
	if size > 3.5 {
		for k in 0..4 {
			let way = shapes::polar(k * PI() / 2.0);
			mark.append(new_line(at + way * size * 0.18, at + way * size * 0.5));
		}
	}
	if size > 7.0 {
		for k in 0..4 {
			let way = shapes::polar(PI() / 4.0 + k * PI() / 2.0);
			mark.append(new_line(at + way * size * 0.16, at + way * size * 0.28));
		}
	}
	mark
}

// `count` stars scattered through `region` (a closed path), most faint and
// a few bright, the same under the same seed. o: seed (0), sizes ([1, 9]:
// the faintest and brightest across), scatter (poisson_disk: how they're
// scattered, as distribute_points' kinds), density (a number or a
// function |p| from 0 to 1: how likely a star is kept there, thinning
// them toward a horizon, say), fill_rule, ink ("#c9a64a"), pen (a fine
// Ink Pen in the ink), and star (a function |at, size, k| giving the
// path to draw for the k-th star: sky::star by default).
fn stars(region, count, o) {
	let seed = o.seed ?? 0;
	let scatter = #{ seed: seed };
	if o.density != () { scatter.density = o.density; }
	if o.fill_rule != () { scatter.fill_rule = o.fill_rule; }
	let points = distribute_points(o.scatter ?? "poisson_disk", count, region, scatter);
	let sizes = o.sizes ?? [1.0, 9.0];
	let marks = new_path();
	for (p, k) in points {
		let t = chance::of(seed, k, 7);
		let size = sizes[0] + (sizes[1] - sizes[0]) * t * t * t;
		marks.append(if o.star != () { o.star.call(p, size, k) } else { star(p, size) });
	}
	new_canvas().add(marks, o.pen ?? pen(o.ink ?? "#c9a64a", "Ink Pen", 0.9, 0.75, 0.9))
}

// ---- water ----

// Water in perspective below `horizon` across `region` (a closed path):
// level broken lines, close and short far off and wider apart, longer
// and heavier near, each row's dashes falling at random, the same under
// the same seed; o.holes (a path) left bare, a reflection's breaks, say.
// o: gaps ([3, 26]: rows apart at the horizon and at the region's
// bottom), dashes ([6, 60]: a dash's length far and near), weights ([0.4,
// 1.4]: the pen's width far and near), ink ("#1d8790"), brush ("Ink
// Pen"), seed (0), holes.
fn ripples(region, horizon, o) {
	let b = region.bounds();
	let gaps = o.gaps ?? [3.0, 26.0];
	let dashes = o.dashes ?? [6.0, 60.0];
	let weights = o.weights ?? [0.4, 1.4];
	let seed = o.seed ?? 0;
	let ink = o.ink ?? "#1d8790";
	let bottom = b.max.y;
	let c = new_canvas();
	let y = max(horizon, b.min.y) + gaps[0] * 0.5;
	let row = 0;
	while y < bottom {
		let f = (y - horizon) / max(bottom - horizon, 1.0);
		let dash = dashes[0] + (dashes[1] - dashes[0]) * f;
		let line = new_path();
		let x = b.min.x - dash * chance::of(seed, row, 1);
		let k = 0;
		while x < b.max.x {
			let long = dash * (0.4 + chance::of(seed, row * 97 + k, 2));
			line.append(new_line(vec2(x, y), vec2(x + long, y + 0.3)));
			x += long + dash * (0.25 + 0.6 * chance::of(seed, row * 97 + k, 3));
			k += 1;
		}
		line.erase_outside(region, #{ fill_rule: "nonzero" });
		if o.holes != () && !o.holes.is_empty { line.erase_inside(o.holes, #{ fill_rule: "nonzero" }); }
		let w = weights[0] + (weights[1] - weights[0]) * f;
		if !line.is_empty { c.add(line, pen(ink, o.brush ?? "Ink Pen", w, 0.7, 0.9)); }
		y += gaps[0] + (gaps[1] - gaps[0]) * f;
		row += 1;
	}
	c
}

// `path` (what stands over the water) reflected in it below `_horizon`:
// mirrored, squashed to o.squash (0.8) of its height, wavering o.wave (3)
// across, and broken by level gaps o.cut (2) high every o.gap (7), more
// of it broken further down (o.cut 0: unbroken, a shape still, to leave
// bare). Gives the path, to draw or leave bare.
fn reflection(path, _horizon, o) {
	let _squash = o.squash ?? 0.8;
	let _sway = o.wave ?? 3.0;
	let mirrored = path.copy().warp(|p| vec2(p.x + _sway * (p.y * 0.21).sin(), _horizon + (_horizon - p.y) * _squash));
	let b = mirrored.bounds();
	let gap = o.gap ?? 7.0;
	let cut = o.cut ?? 2.0;
	let breaks = new_path();
	let y = b.min.y + gap;
	while y < b.max.y {
		let f = (y - _horizon) / max(b.max.y - _horizon, 1.0);
		breaks.append(new_rectangle(vec2((b.min.x + b.max.x) / 2.0, y), b.max.x - b.min.x + 20.0, cut * (1.0 + 1.5 * f)));
		y += gap;
	}
	if cut > 0.0 { mirrored.erase_inside(breaks, #{ fill_rule: "nonzero" }); }
	mirrored
}

// The moon's road on still water under `x`, from `horizon` down to
// `bottom`, `w` across far off and wider near: short level glints as
// slivers (engraving::moon_road's), to draw in a light or leave bare in a
// dark water. o: seed (0), split (0: a half-width about x left out, where
// something standing in the water throws its reflection).
fn moon_road(x, horizon, bottom, w, o) {
	engraving::moon_road(x, horizon, bottom, w, o.seed ?? 0, o)
}
