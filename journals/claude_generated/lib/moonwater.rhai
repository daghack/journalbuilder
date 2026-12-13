// Moonwater's look: its inks (blue-black for the night and what stands
// in it, deep teal for what's to be read, faded indigo for the account
// and the sky, blood for the dead), its leaves (a book that went into the
// water: teal tide-lines and stains, its edges rotted soft), and what its
// pages share: the haunted moon and its halo, the year's ring of thirteen
// moons, the veiled one who stands on the moon's road, and the night sky
// hatched round them. The leaves, notes and walls are lib/leaves'.
// import "lib/moonwater" as mw;
//
//   let leaf = mw::leaf("title", 11);
//   leaves::place(leaf, figure, 8);
//   mw::jot(leaf, "Begin where the bells went down.", vec2(80, 60), 500);
//   mw::folio(leaf, 1);
//   journal_entry.add(mw::bind(leaf));

import "lib/inks" as inks;
import "lib/leaves" as leaves;
import "lib/shapes" as shapes;
import "lib/chance" as chance;
import "lib/engraving" as engraving;
import "lib/moonwater_story" as story;

// ---- inks ----

// Blue-black: the night, the water, and what stands in them.
fn ink() { "#0a111e" }
// Deep teal: what's to be read (the puzzles' marks).
fn teal() { "#0b5257" }
// Faded indigo: the account walled round everything, the sky's lines.
fn indigo() { "#2a3961" }
// Blood: the dead, and what was written the last night.
fn blood() { "#7a1712" }
// A wash of night under the lines, thin.
fn night_wash() { "rgba(30, 52, 98, 0.16)" }

// ---- the leaf ----

// A leaf of the hymnal (leaves::leaf): it went into the Mere, so it's
// stained and tide-marked teal, its specks are mould, and its edges have
// rotted soft and dark. o as leaves::leaf takes it.
fn leaf(name, seed, o) {
	leaves::leaf(name, seed, #{
		ink: ink(), tea: [26, 70, 84], stain_size: [140, 100], stain_strength: [0.09, 0.07],
		fox: [40, 72, 78], foxing: 110, foxing_margin: 40, tide: 3, tide_ink: "rgba(24, 66, 76, 0.16)",
		burn: 0.6, char: "#0b1416", brown: "rgba(20, 48, 56, 0.42)", brown_width: 14.0, rim: "#14232a",
	} + o)
}

// The leaf as a page, walled with the account (content account) in her
// old hand, in faded indigo. o as leaves::bind takes it; size 19.
fn bind(leaf, o) {
	leaves::bind(leaf, content("account"), #{ hand: leaves::wall_hand(o.size ?? 19.0, indigo()), density: 0.55 } + o)
}

// A note of hers on the leaf, in her cursive (leaves::jot), in ink.
fn jot(leaf, text, at, width, o) { leaves::jot(leaf, text, at, width, #{ ink: ink(), size: 28.0 } + o) }

// The page's number at its foot: a small moon, in the phase the page is
// through the book, over its numeral.
fn folio(leaf, n) {
	let at = vec2(leaf.size.x / 2.0, leaf.size.y - 92.0);
	leaf.figures.add(inks::moon(art::moon(at, 13, n / 10.0), ink(), 1.0));
	leaf.figures.add(leaves::centred(roman(n), at + vec2(0, 30), leaves::figures_hand(18.0, ink())));
	leaves::clear(leaf, new_circle(at + vec2(0, 12), 40), 4);
}

// A heading in blackletter capitals, centred on `at`, cleared of the wall.
fn heading(leaf, text, at, size) {
	let h = leaves::centred(text, at, leaves::title_hand(size, ink()));
	leaves::place(leaf, h, 10);
	h
}

// ---- the night ----

// The night sky over `region` (a closed path): level hairlines in indigo,
// `gap` apart, and darker away from the moon, crossed once beyond
// o.near and again beyond o.far of o.centre (the moon's), in blue-black;
// `holes` left bare, and o.stars (40) stars, small four-pointed holes
// picked by seed. Gives the canvas.
fn night_sky(region, holes, gap, seed, o) {
	let b = region.bounds();
	let centre = o.centre ?? ((b.min + b.max) / 2.0);
	let lines = new_path();
	let y = b.min.y + gap * 0.5;
	while y < b.max.y {
		lines.append(new_line(vec2(b.min.x - 4, y), vec2(b.max.x + 4, y + 1.2)));
		y += gap;
	}
	let stars = new_path().append((0..(o.stars ?? 40)).map(|k| {
		let at = vec2(b.min.x + (b.max.x - b.min.x) * chance::of(seed, k, 1), b.min.y + (b.max.y - b.min.y) * chance::of(seed, k, 2) ** 1.4);
		let r = 3.0 + 8.0 * chance::of(seed, k, 3) ** 3.0;
		new_star(at, r, r * 0.2, 4)
	}));
	let bare = new_path().append(holes).append(stars);
	let sky = new_canvas();
	lines.erase_outside(region, #{ fill_rule: "nonzero" }).erase_inside(bare, #{ fill_rule: "nonzero" });
	sky.add(lines, inks::fine(indigo(), gap * 0.3));
	let near = o.near ?? 300.0;
	let far = o.far ?? 460.0;
	for layer in [[near, 0.42, 1.25, 0.2], [far, -0.5, 1.15, 0.26], [far + 140.0, 1.2, 1.1, 0.3]] {
		let cross = region.hatch(gap * layer[2], #{ angle: [layer[1]], roughness: 0.7 });
		cross.erase_inside(new_circle(centre, layer[0])).erase_inside(bare, #{ fill_rule: "nonzero" });
		sky.add(cross, inks::fine(ink(), gap * layer[3]));
	}
	sky
}

// The far shore along y = `y` from x0 to x1: low hills and trees against
// the sky, as a closed shape to mass, and o.spire (an x, or ()) where the
// drowned church's spire stands up out of the water before it.
fn far_shore(y, x0, x1, seed, o) {
	let pts = (0..=60).map(|j| {
		let x = x0 + (x1 - x0) * j / 60.0;
		let hill = 16.0 + 14.0 * (x * 0.007 + seed).sin() + 9.0 * (x * 0.019 + 1.3 * seed).sin();
		let tree = if chance::of(seed, j, 40) > 0.6 { 10.0 + 22.0 * chance::of(seed, j, 41) } else { 0.0 };
		vec2(x, y - hill - tree)
	});
	let land = shapes::closed(pts + [vec2(x1, y + 2), vec2(x0, y + 2)]);
	let out = new_path().append(land);
	if o.spire != () {
		let x = o.spire;
		out.append(shapes::closed([vec2(x - 9, y + 2), vec2(x - 9, y - 30), vec2(x, y - 92), vec2(x + 9, y - 30), vec2(x + 9, y + 2)]));
		out.append(shapes::closed([vec2(x - 3, y - 92), vec2(x, y - 112), vec2(x + 3, y - 92)]));
	}
	out
}

// The moon's road on black water, as slivers to leave bare: under x from
// y0 down to y1, `w` across far off and twice that near, the glints
// thicker as they come nearer; a dark gap 2 * split wide about x where
// something stands in the water and throws its reflection down it.
fn road(x, y0, y1, w, split, seed) {
	let out = new_path();
	let y = y0;
	let k = 0;
	while y < y1 {
		let f = (y - y0) / (y1 - y0);
		let half = w * (0.4 + 1.2 * f) * (0.35 + 0.65 * chance::of(seed, k, 1));
		let mid = x + w * 0.3 * chance::either_way(seed, k, 2);
		let thick = 4.0 + 9.0 * f * (0.5 + chance::of(seed, k, 4));
		let gap = split * (1.0 - 0.5 * f);
		let l = mid - half;
		let r = mid + half;
		if gap > 0.0 && l < x + gap && r > x - gap {
			if l < x - gap - 8.0 { out.append(shapes::sliver([vec2(l, y), vec2((l + x - gap) / 2.0, y + 0.4), vec2(x - gap, y)], thick)); }
			if r > x + gap + 8.0 { out.append(shapes::sliver([vec2(x + gap, y), vec2((r + x + gap) / 2.0, y + 0.4), vec2(r, y)], thick)); }
		} else {
			out.append(shapes::sliver([vec2(l, y), vec2(mid, y + 0.4), vec2(r, y)], thick));
		}
		y += 7.0 + 16.0 * f * (0.4 + chance::of(seed, k, 3));
		k += 1;
	}
	out
}

// The haunted moon: full, its disc left bare but for its seas, laid in
// faint stipple and hatching like a face half turned away, with a halo
// of two fine rings about it. Gives #{ canvas, disc, glow }: the drawing,
// the disc (to keep things off), and the halo's outer edge (to keep the
// sky's lines off).
fn haunted_moon(centre, r, seed) {
	let c = new_canvas();
	let disc = new_circle(centre, r);
	// The seas: soft blotches where a face would have its brow, its
	// shadowed eye, its cheek, its parted mouth.
	let seas = new_path();
	for s in [[-0.32, -0.36, 0.3, 0.2, 0.3], [0.18, -0.3, 0.26, 0.17, -0.2], [-0.12, 0.02, 0.22, 0.32, 0.1], [0.3, 0.16, 0.2, 0.26, 0.5], [-0.38, 0.3, 0.2, 0.14, -0.3], [0.02, 0.5, 0.26, 0.1, 0.0]] {
		let at = centre + vec2(s[0], s[1]) * r;
		let pts = (0..14).map(|j| {
			let a = 2.0 * PI() * j / 14.0;
			let q = 0.75 + 0.35 * chance::of(seed, j, 7 + (s[0] * 10.0).to_int());
			at + vec2(a.cos() * s[2] * r * q, a.sin() * s[3] * r * q).rotated(s[4])
		});
		seas.append(shapes::closed(shapes::loop_curve(pts, 4)));
	}
	c.add(seas.hatch(r * 0.03, #{ angle: [0.8], roughness: 1.0 }).erase_outside(disc), inks::fine(indigo(), r * 0.003 + 0.3));
	c.add(seas.hatch(r * 0.045, #{ angle: [2.3], roughness: 1.0 }).erase_outside(disc), inks::pencil(indigo(), 0.8));
	// Craters: small rings, a few.
	let pits = new_path().append((0..7).map(|k| {
		let a = 2.0 * PI() * chance::of(seed, k, 20);
		let d = r * 0.85 * chance::of(seed, k, 21) ** 0.7;
		let q = r * (0.02 + 0.04 * chance::of(seed, k, 22) ** 2.0);
		new_arc(centre + shapes::polar(a) * d, q, 0.6, 3.4)
	}));
	c.add(pits, inks::pencil(indigo(), 0.9));
	c.add(disc, inks::contour(ink(), r * 0.006 + 0.9));
	let halo = new_path().append(new_circle(centre, r * 1.06)).append(new_circle(centre, r * 1.1));
	c.add(halo, inks::fine(ink(), 0.9));
	#{ canvas: c, disc: disc, glow: new_circle(centre, r * 1.16) }
}

// The year's ring: the thirteen moons of the Mere's year (story::months)
// round `centre` at radius `r`, each in a bare medallion `size` across
// holding the moon as it's drawn for that month (drowned_moons, the book's own moons set, in
// thirteen phases, the k-th month the k-th phase), its name outside it;
// the band they're set on ruled twice; the year's beginning marked by
// the first. o.from (the top) is the first's angle and o.sweep (all the
// way round) how far on the last is, clockwise: a sweep short of a full
// turn leaves the ring open below, as a horseshoe. Gives #{ canvas,
// holes }: the drawing, and the medallions and the names, to leave bare
// in what's behind.
fn year_ring(centre, r, size, o) {
	let c = new_canvas();
	let holes = new_path();
	let moons = symbol_set("drowned_moons", #{ phases: 13, ink: ink() });
	let names = story::months();
	let a0 = o.from ?? (-PI() / 2.0);
	let sweep = o.sweep ?? (2.0 * PI() * 12.0 / 13.0);
	let angle = |k| a0 + sweep * k / 12.0;
	let pad = if sweep < 2.0 * PI() * 0.9 { 0.12 } else { 0.0 };
	let band = new_path();
	for d in [-size * 0.16, size * 0.16] {
		if pad > 0.0 {
			band.append(new_polyline(shapes::arc_points(centre, r + d, a0 - pad, a0 + sweep + pad, 120)));
		} else {
			band.append(new_circle(centre, r + d));
		}
	}
	let medallions = new_path().append((0..13).map(|k| new_circle(centre + shapes::polar(angle.call(k)) * r, size * 0.5)));
	c.add(band.erase_inside(medallions), inks::detail(ink(), 1.0));
	let hand = leaves::carved_hand(size * 0.36, o.label_ink ?? ink());
	for (name, k) in names {
		let a = angle.call(k);
		let at = centre + shapes::polar(a) * r;
		c.add(new_circle(at, size * 0.5), inks::contour(ink(), 1.6));
		c.add(new_circle(at, size * 0.44), inks::detail(ink(), 0.8));
		c.add(write_at(moons.text([k]), at, #{ type: #{ glyph_scale: size * 0.62 } }));
		let out = centre + shapes::polar(a) * (r + size * 0.92);
		let label = leaves::centred(name.to_upper(), out, hand);
		// Upright on the upper half, turned to read outward below.
		let turn = if a.sin() > 0.35 { a - PI() / 2.0 } else { a + PI() / 2.0 };
		c.add(label.rotate_around(out, turn));
		holes.append(new_circle(at, size * 0.56));
		let lb = label.bounds();
		holes.append(new_rectangle(out, (lb.max.x - lb.min.x) + 14.0, (lb.max.y - lb.min.y) + 12.0).rotate_around(out, turn));
	}
	// The year begins here: a small cross beyond the first, on the band.
	let start = centre + shapes::polar(a0 - (if pad > 0.0 { pad + 0.07 } else { 0.0 })) * r + (if pad > 0.0 { vec2(0, 0) } else { vec2(0, -size * 0.62) });
	if pad == 0.0 { start = centre + vec2(0, -r - size * 0.66); }
	c.add(new_line(start + vec2(0, -12), start + vec2(0, 12)), inks::contour(ink(), 1.4));
	c.add(new_line(start + vec2(-7, -4), start + vec2(7, -4)), inks::contour(ink(), 1.4));
	holes.append(new_circle(start, 16));
	#{ canvas: c, holes: holes }
}

// ---- her ----

// The one who stands on the road, facing out, `h` tall from her feet (at
// `feet`, under the water) to her crown, the water at o.water (0.35) of
// that up: slight, long-necked, her arms held out and down from her sides
// as if to take someone in, her hair over one shoulder, and over her head
// a sheer veil that falls to her hands and from them to the water. Built
// of parts massed together (head, neck, body, arms, hands, hair). Gives
// #{ shape, veil, lace, eyes, light, waterline }: her body (closed shapes
// wound alike, to mass as one), the veil's outline (to hatch sheer), its
// edge, her two eyes and a rim of moonlight down her left side (to leave
// bare), and the y of the water.
fn bride(feet, h, o) {
	let at = |x, y| feet + vec2(x, y) * h;
	let pt = |p| feet + vec2(p[0], p[1]) * h;
	let body = new_path();
	// The head, a little turned, and the neck.
	body.append(shapes::closed(shapes::ellipse_points(at.call(0.004, -0.938), 0.047 * h, 0.062 * h, 40)));
	body.append(new_tube([at.call(0.002, -0.9), at.call(0.0, -0.865), at.call(0.0, -0.835)], [0.036 * h, 0.04 * h, 0.05 * h]));
	// The body, from the shoulders to the water.
	let right = [[0.02, -0.848], [0.06, -0.838], [0.098, -0.826], [0.114, -0.806], [0.106, -0.782], [0.09, -0.762], [0.091, -0.735], [0.084, -0.708],
		[0.066, -0.676], [0.05, -0.63], [0.056, -0.594], [0.084, -0.552], [0.104, -0.512], [0.098, -0.462], [0.084, -0.4], [0.076, -0.34]];
	let pts = right.map(pt);
	let back = right.map(|p| pt.call([-p[0] * 0.98, p[1]]));
	let torso = shapes::closed(shapes::curve(pts, 4) + shapes::reversed(shapes::curve(back, 4)));
	body.append(torso);
	// The arms, held out and down, the hands open.
	let water = o.water ?? 0.35;
	for flip in [1.0, -1.0] {
		let lift = if flip > 0.0 { 0.0 } else { 0.02 };
		let arm = [at.call(0.094 * flip, -0.81), at.call(0.13 * flip, -0.75 + lift), at.call(0.168 * flip, -0.69 + lift), at.call(0.21 * flip, -0.63 + lift), at.call(0.25 * flip, -0.585 + lift)];
		body.append(new_tube(arm, [0.046 * h, 0.036 * h, 0.028 * h, 0.022 * h, 0.017 * h]));
		let hand = at.call(0.268 * flip, -0.567 + lift);
		body.append(new_tube([at.call(0.245 * flip, -0.588 + lift), hand, at.call(0.29 * flip, -0.542 + lift)], [0.02 * h, 0.022 * h, 0.008 * h]));
	}
	// Her hair, over her right shoulder and down her breast.
	body.append(new_tube([at.call(0.03, -0.975), at.call(0.05, -0.92), at.call(0.058, -0.86), at.call(0.054, -0.79), at.call(0.044, -0.72), at.call(0.05, -0.68)], [0.03 * h, 0.05 * h, 0.05 * h, 0.04 * h, 0.026 * h, 0.006 * h]));
	// The veil: from her crown over her head to her hands, and from her
	// hands to the water, lying out on it, the left drifting further.
	let veil_pts = [[0.0, -1.03], [0.06, -1.012], [0.092, -0.965], [0.1, -0.9], [0.13, -0.82], [0.2, -0.68], [0.272, -0.575], [0.3, -0.5], [0.34, -0.43], [0.42, -water + 0.01], [0.5, -water],
		[-0.6, -water], [-0.48, -water + 0.012], [-0.36, -0.44], [-0.31, -0.52], [-0.275, -0.555], [-0.2, -0.66], [-0.135, -0.82], [-0.098, -0.9], [-0.09, -0.965], [-0.058, -1.012]];
	let veil = shapes::closed(shapes::loop_curve(veil_pts.map(pt), 5));
	// Its edge: a scalloped lace along the outer edges, from her hands down.
	let lace = new_path();
	for flip in [1.0, -1.0] {
		let edge = if flip > 0.0 { [[0.272, -0.575], [0.3, -0.5], [0.34, -0.43], [0.42, -water + 0.01]] } else { [[-0.275, -0.555], [-0.31, -0.52], [-0.36, -0.44], [-0.48, -water + 0.012]] };
		let run = shapes::curve(edge.map(pt), 10);
		for j in 0..(run.len() - 1) {
			if j % 2 == 0 { lace.append(new_arc((run[j] + run[j + 1]) / 2.0, (run[j + 1] - run[j]).length() * 0.6 + 3.0, 0.0, PI())); }
		}
	}
	let eyes = new_path().append([1.0, -1.0].map(|flip| {
		let c = at.call(0.004 + 0.022 * flip, -0.94);
		shapes::sliver([c + vec2(-0.011 * flip, 0.0025) * h, c + vec2(0.001 * flip, -0.004) * h, c + vec2(0.011 * flip, -0.001) * h], h * 0.0065)
	}));
	let light = shapes::sliver(shapes::curve([at.call(-0.04, -0.985), at.call(-0.05, -0.94), at.call(-0.03, -0.87), at.call(-0.09, -0.83), at.call(-0.088, -0.76), at.call(-0.058, -0.64), at.call(-0.09, -0.53), at.call(-0.08, -0.4)], 6), h * 0.004);
	#{ shape: body, veil: veil, lace: lace, eyes: eyes, light: light, waterline: feet.y - water * h }
}

// Her (`bride`), veiled, as a canvas: her veil sheer behind her, hatched
// `gap` apart, its edge, and o.behind (a canvas: her hair come loose);
// her over them, a mass of black, her light and eyes left bare, covering
// them where she stands; and her lace, unless o.lace is false. o.holes (a
// shape, read nonzero: a ring passing before her) is left bare in all of
// it. The pens are o.widths ([0.9, 1.0, 0.9, 1.3]): the hatching, the
// veil's edge, the lace and her mass.
fn veiled(her, ink, gap, o) {
	let w = o.widths ?? [0.9, 1.0, 0.9, 1.3];
	let holes = o.holes ?? new_path();
	let nz = #{ fill_rule: "nonzero" };
	let behind = new_canvas();
	if !holes.is_empty { behind.keep_bare(holes, nz); }
	behind.add(her.veil.hatch(gap, #{ angle: [0.9], roughness: 0.5 }), inks::fine(ink, w[0]))
		.add(her.veil, inks::detail(ink, w[1]));
	if o.behind != () { behind.add(o.behind); }
	let mass = engraving::mass(her.shape, new_path().append(her.light).append(her.eyes).append(holes), ink, w[3]);
	let figure = new_canvas().add(behind).add(mass, #{ covers: her.shape } + nz);
	if o.lace ?? true {
		let lace = if holes.is_empty { her.lace } else { her.lace.copy().erase_inside(holes, nz) };
		figure.add(lace, inks::detail(ink, w[2]));
	}
	figure
}

// Strands drifting from her: her hair come loose, `count` long fine
// curves from about `from`, lifting and blown toward `toward`, each
// wandering on its own way. Gives the path, to draw in a fine pen.
fn strands(from, toward, count, spread, seed) {
	let out = new_path();
	for k in 0..count {
		let start = from + vec2(spread * 0.2 * chance::either_way(seed, k, 1), spread * 0.4 * chance::either_way(seed, k, 2));
		let way = (toward - start) * (0.6 + 0.4 * chance::of(seed, k, 3));
		let across = vec2(-way.y, way.x).normalized();
		let bend = spread * (0.5 + chance::either_way(seed, k, 4));
		let wave = 6.0 + 10.0 * chance::of(seed, k, 5);
		let pts = (0..=10).map(|j| {
			let t = j / 10.0;
			let off = bend * t * t + wave * (t * 7.0 + k * 1.7).sin() * t;
			start + way * t + across * off
		});
		out.append(new_curve(pts));
	}
	out
}

// A pen for strands of hair and loose thread: the Strands brush, fine.
fn strand_pen(ink, size) {
	new_style(new_brush_style(ink, "Strands", #{ brush_size: size, min_pressure: 0.3, max_pressure: 0.8, pressure_profile: "taper" }), new_handwriting_style())
}

// ---- the bells ----

// The cells of the great bell's square and of her veil, alike, so the
// veil laid on the bell covers it cell for cell: canvas units.
fn grille_cell() { 46.0 }

// A bell, hanging or standing, its crown's top at `top`, `w` across its
// lip and `h` from crown to lip, as a closed shape's points: the canon
// (its loop) above. Gives #{ shape, mouth, canon, waist }: the outline
// (closed, wound), the mouth's ellipse, the canon's loop, and the waist's
// middle (where a founder casts his panel).
fn bell(top, w, h) {
	let at = |x, y| top + vec2(x * w, y * h);
	let right = [[0.0, 0.0], [0.12, 0.008], [0.205, 0.035], [0.255, 0.09], [0.272, 0.18], [0.276, 0.32], [0.292, 0.48], [0.33, 0.63], [0.395, 0.77], [0.462, 0.885], [0.5, 0.975]];
	let pts = right.map(|p| top + vec2(p[0] * w, p[1] * h));
	let left = right.map(|p| top + vec2(-p[0] * w, p[1] * h));
	let shape = shapes::closed(shapes::curve(pts, 5) + shapes::reversed(shapes::curve(left, 5)));
	let mouth = new_ellipse(at.call(0.0, 0.975), w * 0.5, w * 0.06);
	let canon = new_ellipse(at.call(0.0, -0.04), w * 0.07, h * 0.045);
	#{ shape: shape, mouth: mouth, canon: canon, waist: at.call(0.0, 0.5) }
}

// Morse marks (0 a gap, 1 a dot, 2 a dash; a letter ends in one gap, a
// word in two) as words of letters of marks: [[[1, 2], [2, 1, 1, 1]], ...].
fn morse_words(marks) {
	let words = [];
	let word = [];
	let letter = [];
	let gaps = 0;
	for m in marks {
		if m == 0 {
			gaps += 1;
			if letter.len() > 0 { word.push(letter); letter = []; }
			if gaps >= 2 && word.len() > 0 { words.push(word); word = []; }
		} else {
			gaps = 0;
			letter.push(m);
		}
	}
	if letter.len() > 0 { word.push(letter); }
	if word.len() > 0 { words.push(word); }
	words
}

// Water seen through, down from its surface: level lines `gap` apart
// across `region`, wavering, drawn finer near the top and heavier with
// depth until they close up black at the bottom, so the deep is darkest;
// `holes` left bare. o: wave (0.7), seed (0), from and to (the region's
// top and bottom), the depths the lines go from finest to heaviest.
// Gives the canvas.
fn deep_water(region, holes, ink, gap, o) {
	let c = new_canvas();
	let b = region.bounds();
	let wave = o.wave ?? 0.7;
	let s = (o.seed ?? 0) * 1.0;
	let top = o.from ?? b.min.y;
	let bottom = o.to ?? b.max.y;
	let n = ((b.max.x - b.min.x) / 24.0).to_int() + 2;
	let bands = (0..12).map(|k| new_path());
	let y = b.min.y + gap * 0.5;
	while y < b.max.y {
		let pts = (0..=n).map(|j| {
			let x = b.min.x - 4.0 + (b.max.x - b.min.x + 8.0) * j / n;
			vec2(x, y + wave * (x * 0.031 + y * 0.17 + s).sin() + wave * 0.5 * (x * 0.083 - y * 0.05).sin())
		});
		let f = ((y - top) / (bottom - top)).max(0.0).min(0.999);
		let k = (f * 12.0).floor().to_int();
		bands[k].append(new_polyline(pts));
		y += gap;
	}
	for (lines, k) in bands {
		lines.erase_outside(region, #{ fill_rule: "nonzero" });
		if !holes.is_empty { lines.erase_inside(holes, #{ fill_rule: "nonzero" }); }
		let w = gap * (0.16 + 0.34 * k / 11.0);
		c.add(lines, new_style(new_brush_style(ink, "Rough Ink", #{ brush_size: w, min_pressure: 0.75, max_pressure: 0.95, pressure_profile: "constant", color_jitter: 0.03 }), new_handwriting_style()));
	}
	c
}

// ---- the choir ----

// A woman's head and shoulders in profile, as a silhouette cut for a
// cameo: facing +x (facing 1) or -x (-1), `h` her head's height from
// crown to chin, centred on `at` (the middle of her head). Her hair (kind
// "loose", "bun", "braid", "veil", "crown", "short" or "long") comes as a
// shape of its own, to leave bare: the drowned have white hair. Gives
// #{ face, hair, mouth, throat }: the face, neck and shoulders (a closed
// shape), the hair (closed shapes, to draw bare, its strands within), and
// where her mouth and her throat are.
fn profile(at, h, facing, kind) {
	let p = |x, y| at + vec2(x * facing, y) * h;
	let front = [[0.0, -0.5], [0.18, -0.47], [0.3, -0.38], [0.355, -0.25], [0.37, -0.13], [0.352, -0.075], [0.375, -0.02], [0.45, 0.075],
		[0.405, 0.115], [0.39, 0.14], [0.415, 0.178], [0.388, 0.212], [0.408, 0.242], [0.362, 0.29], [0.372, 0.345], [0.31, 0.415],
		[0.2, 0.45], [0.175, 0.6], [0.2, 0.75], [0.36, 0.9], [0.42, 1.06]];
	let back = [[-0.6, 1.06], [-0.52, 0.9], [-0.22, 0.72], [-0.12, 0.52], [-0.24, 0.32], [-0.33, 0.06], [-0.31, -0.24], [-0.19, -0.44]];
	let pts = front.map(|q| p.call(q[0], q[1]));
	for q in back { pts.push(p.call(q[0], q[1])); }
	let face = shapes::closed(shapes::loop_curve(pts, 5));
	let hair = new_path();
	let cap = [[0.02, -0.53], [0.22, -0.5], [0.33, -0.36], [0.3, -0.27], [0.16, -0.3], [0.02, -0.24], [-0.12, -0.12], [-0.2, 0.08], [-0.24, 0.3], [-0.36, 0.2], [-0.4, -0.06], [-0.36, -0.32], [-0.2, -0.48]];
	let cap_pts = cap.map(|q| p.call(q[0], q[1]));
	hair.append(shapes::closed(shapes::loop_curve(cap_pts, 4)));
	if kind == "bun" {
		hair.append(shapes::closed(shapes::ellipse_points(p.call(-0.36, -0.22), 0.18 * h, 0.16 * h, 30)));
	} else if kind == "loose" || kind == "long" {
		let down = if kind == "long" { [[-0.2, -0.3], [-0.42, 0.1], [-0.5, 0.5], [-0.56, 0.9], [-0.62, 1.06]] } else { [[-0.2, -0.3], [-0.4, 0.0], [-0.46, 0.36], [-0.5, 0.62]] };
		let ws = if kind == "long" { [0.4, 0.42, 0.36, 0.3, 0.26] } else { [0.4, 0.4, 0.3, 0.12] };
		let mid = down.map(|q| p.call(q[0], q[1]));
		hair.append(new_tube(mid, ws.map(|w| w * h)));
		if kind == "long" {
			hair.append(new_tube([p.call(0.1, -0.4), p.call(-0.05, 0.1), p.call(0.08, 0.6), p.call(0.22, 0.95)], [0.12 * h, 0.16 * h, 0.12 * h, 0.05 * h]));
		}
	} else if kind == "braid" {
		for k in 0..7 {
			let c = p.call(-0.3 - 0.03 * k, 0.12 + k * 0.13);
			hair.append(shapes::closed(shapes::ellipse_points(c, (0.085 - k * 0.006) * h, 0.075 * h, 16)));
		}
	} else if kind == "veil" {
		hair.append(shapes::closed(shapes::loop_curve([p.call(0.25, -0.56), p.call(0.38, -0.44), p.call(0.0, -0.4), p.call(-0.34, 0.0), p.call(-0.5, 0.5), p.call(-0.66, 1.06), p.call(-0.4, 1.06), p.call(-0.42, 0.4), p.call(-0.38, -0.3), p.call(-0.1, -0.56)], 4)));
	} else if kind == "crown" {
		hair.append(shapes::closed(shapes::ellipse_points(p.call(-0.33, -0.18), 0.12 * h, 0.2 * h, 24)));
		for k in 0..5 {
			let b = p.call(-0.22 + k * 0.1, -0.52 + 0.02 * (k - 2) * (k - 2));
			hair.append(shapes::closed([b + vec2(-0.03 * h, 0), b + vec2(0.0, -0.12 * h), b + vec2(0.03 * h, 0)]));
		}
	} else if kind == "short" {
		hair.append(shapes::closed(shapes::loop_curve([p.call(0.1, -0.5), p.call(-0.3, -0.42), p.call(-0.42, -0.05), p.call(-0.36, 0.3), p.call(-0.16, 0.36), p.call(-0.2, 0.0), p.call(0.0, -0.3)], 4)));
	}
	#{ face: face, hair: hair, mouth: p.call(0.41, 0.212), throat: p.call(0.19, 0.6) }
}

// A crystal of glass, `len` long, out from `at` along `way` (a unit
// vec): a hexagonal prism, its sides parallel, coming to a point. Gives
// the closed shape; crystal_facets gives the lines of its faces.
fn shard(at, way, len) {
	let across = vec2(-way.y, way.x);
	let w = len * 0.2;
	shapes::closed([at + across * w, at + way * len * 0.72 + across * w, at + way * len + across * w * 0.12, at + way * len * 0.72 - across * w, at - across * w])
}

// The faces of the crystal shard gives: its ridge, and where its point
// is cut, as lines.
fn crystal_facets(at, way, len) {
	let across = vec2(-way.y, way.x);
	let w = len * 0.2;
	new_path()
		.append(new_line(at + across * w * 0.3, at + way * len * 0.75 + across * w * 0.3))
		.append(new_line(at + way * len * 0.75 + across * w * 0.3, at + way * len + across * w * 0.12))
		.append(new_line(at + way * len * 0.72 + across * w, at + way * len * 0.75 + across * w * 0.3))
		.append(new_line(at + way * len * 0.72 - across * w, at + way * len * 0.75 + across * w * 0.3))
}

// ---- the hymn ----

// A crescent moon strung as a lyre: the moon `r` across about `at`,
// lying on its back so its horns stand up, its lit crescent massed
// black; a bar across between its horns, and strings from the bar down
// to the crescent. Gives #{ canvas, hole }.
fn moon_lyre(at, r, strings) {
	let c = new_canvas();
	let m = art::moon(vec2(0, 0), r, 0.1);
	let turn = |path| path.rotate_around(vec2(0, 0), PI() / 2.0).translate_by(at);
	let lit = turn.call(m.lit);
	let dark = turn.call(m.dark);
	c.add(engraving::dark(lit, ink(), 1.4));
	c.add(lit, inks::contour(ink(), 1.4));
	// The bar, across from horn to horn, a little above them.
	let y = at.y - r * 0.95;
	let half = r * 0.8;
	c.add(new_curve([vec2(at.x - half - 18, y + 6), vec2(at.x, y - 8), vec2(at.x + half + 18, y + 6)]), inks::contour(ink(), 3.0));
	for flip in [-1.0, 1.0] {
		let horn = at + vec2(flip * r * 0.94, -r * 0.3);
		c.add(new_curve([horn, horn + vec2(flip * 14.0, -r * 0.3), vec2(at.x + flip * (half + 10.0), y + 4)]), inks::contour(ink(), 3.0));
	}
	for k in 0..strings {
		let x = at.x - half * 0.75 + half * 1.5 * k / (strings - 1);
		let dx = x - at.x;
		let inner = at.y + (r * r - dx * dx).max(0.0).sqrt() * 0.62;
		c.add(new_line(vec2(x, y - 2.0 + 0.004 * dx * dx / r), vec2(x, inner)), inks::fine(ink(), 0.9));
	}
	#{ canvas: c, hole: new_rectangle(at, 2.0 * r + 60, 2.0 * r + 60) }
}

// A note on a stave: its head at `at` (hollow or filled), its stem up or
// down, as the stave's own pens draw them; `space` is the stave's line
// spacing. Gives the canvas.
fn note_head(at, space, filled, up) {
	let c = new_canvas();
	let head = shapes::closed(shapes::ellipse_points(vec2(0, 0), space * 0.74, space * 0.5, 24).map(|p| at + p.rotated(-0.35)));
	if filled { c.add(engraving::dark(head, ink(), 1.0)); c.add(head, inks::contour(ink(), 1.1)); } else { c.add(head, inks::detail(ink(), 0.8)); }
	let x = at.x + (if up { space * 0.6 } else { -space * 0.6 });
	let end = at.y + (if up { -space * 3.4 } else { space * 3.4 });
	c.add(new_line(vec2(x, at.y), vec2(x, end)), inks::detail(ink(), 1.2));
	c
}

// ---- the lake ----

// Points from a small thing's own frame (`s` across, centred on the
// origin, upright) to the page's: at `at`, turned `turn`.
fn thing_points(points, at, s, turn) { points.map(|q| at + (q * s).rotated(turn)) }
fn thing_shape(points, at, s, turn) { shapes::closed(thing_points(points, at, s, turn)) }
fn thing_oval(centre, rx, ry, at, s, turn) { thing_shape(shapes::ellipse_points(centre, rx, ry, 28), at, s, turn) }
fn thing_line(points, at, s, turn) { new_polyline(thing_points(points, at, s, turn)) }

// What the lake keeps of one of the choir (story::choir's lost): her
// "ring", "comb", "mirror", "locket", "key", "shoe" or "lantern", `s`
// across, lying on the bed at `at`, turned `turn`, massed dark with its
// lights left bare, as an engraver draws small things. The lantern
// still burns. Gives the canvas.
fn lost(kind, at, s, turn) {
	let c = new_canvas();
	let k = ink();
	if kind == "ring" {
		let band = thing_oval(vec2(0, 0.08), 0.44, 0.3, at, s, turn);
		let hole = thing_oval(vec2(0, 0.1), 0.31, 0.18, at, s, turn);
		let stone = thing_oval(vec2(0, -0.2), 0.15, 0.12, at, s, turn);
		let light = shapes::sliver(thing_points([vec2(-0.4, 0.06), vec2(-0.3, 0.27), vec2(0.0, 0.36)], at, s, turn), 0.05 * s);
		c.add(engraving::mass(band, new_path().append(hole).append(stone).append(light), k, 1.0));
		c.add(stone, inks::contour(k, 1.1));
		c.add(thing_line([vec2(-0.1, -0.2), vec2(0.1, -0.2)], at, s, turn), inks::fine(k, 0.6));
		c.add(thing_line([vec2(0, -0.28), vec2(0, -0.12)], at, s, turn), inks::fine(k, 0.6));
	} else if kind == "comb" {
		// A crescent of tortoiseshell, three beads on it, and its teeth.
		let top = shapes::curve([vec2(-0.48, 0.0), vec2(0.0, -0.34), vec2(0.48, 0.0)], 8);
		let under = shapes::curve([vec2(0.46, 0.1), vec2(0.0, -0.18), vec2(-0.46, 0.1)], 8);
		let crest = thing_shape(top + under, at, s, turn);
		let beads = new_path().append(thing_oval(vec2(-0.2, -0.14), 0.035, 0.035, at, s, turn)).append(thing_oval(vec2(0, -0.22), 0.045, 0.045, at, s, turn)).append(thing_oval(vec2(0.2, -0.14), 0.035, 0.035, at, s, turn));
		c.add(engraving::mass(crest, beads, k, 1.0));
		let teeth = new_path().append((0..9).map(|j| {
			let x = -0.4 + 0.1 * j;
			let y = -0.18 + 0.28 * (x / 0.46) * (x / 0.46);
			thing_line([vec2(x, y), vec2(x * 1.06, y + 0.42)], at, s, turn)
		}));
		c.add(teeth, inks::contour(k, 1.4));
	} else if kind == "mirror" {
		let glass = thing_oval(vec2(0, -0.16), 0.23, 0.29, at, s, turn);
		let back = new_path().append(thing_oval(vec2(0, -0.16), 0.3, 0.36, at, s, turn))
			.append(thing_shape(shapes::tube([vec2(0, 0.17), vec2(0, 0.38), vec2(0, 0.58)], [0.13, 0.08, 0.13]), at, s, turn))
			.append(thing_oval(vec2(0, 0.6), 0.07, 0.07, at, s, turn));
		c.add(engraving::mass(back, glass, k, 1.0));
		c.add(glass, inks::contour(k, 1.0));
		// Cracked across, and a glint.
		c.add(thing_line([vec2(-0.21, -0.02), vec2(-0.06, -0.14), vec2(0.01, -0.1), vec2(0.21, -0.3)], at, s, turn), inks::fine(k, 0.7));
		c.add(thing_line([vec2(-0.12, -0.3), vec2(0.0, -0.4)], at, s, turn), inks::fine(k, 0.6));
	} else if kind == "locket" {
		let body = thing_oval(vec2(0, 0.06), 0.27, 0.33, at, s, turn);
		let face = art::moon(at + (vec2(0.0, 0.06) * s).rotated(turn), 0.15 * s, 0.22).lit.rotate_around(at + (vec2(0.0, 0.06) * s).rotated(turn), turn);
		let light = shapes::sliver(thing_points([vec2(-0.22, -0.1), vec2(-0.25, 0.08), vec2(-0.16, 0.3)], at, s, turn), 0.04 * s);
		c.add(engraving::mass(body, new_path().append(face).append(light), k, 1.0));
		c.add(face, inks::fine(k, 0.6));
		c.add(thing_oval(vec2(0, -0.32), 0.07, 0.06, at, s, turn), inks::contour(k, 1.1));
		// Its chain, trailing.
		let chain = thing_points(shapes::curve([vec2(0, -0.38), vec2(-0.14, -0.52), vec2(-0.4, -0.46), vec2(-0.5, -0.18), vec2(-0.44, 0.16), vec2(-0.56, 0.4)], 6), at, s, turn);
		let links = new_path();
		for (q, j) in chain { if j % 2 == 0 { links.append(new_circle(q, 0.028 * s)); } }
		c.add(new_polyline(chain), inks::fine(k, 0.6));
		c.add(links, inks::fine(k, 0.8));
	} else if kind == "key" {
		let iron = new_path().append(thing_oval(vec2(-0.33, 0), 0.16, 0.16, at, s, turn))
			.append(thing_shape([vec2(-0.2, -0.065), vec2(-0.15, -0.065), vec2(-0.15, 0.065), vec2(-0.2, 0.065)], at, s, turn))
			.append(thing_shape([vec2(-0.18, -0.035), vec2(0.42, -0.035), vec2(0.42, 0.035), vec2(-0.18, 0.035)], at, s, turn))
			.append(thing_shape([vec2(0.22, 0.0), vec2(0.42, 0.0), vec2(0.42, 0.21), vec2(0.36, 0.21), vec2(0.36, 0.13), vec2(0.3, 0.13), vec2(0.3, 0.21), vec2(0.22, 0.21)], at, s, turn));
		let bow = thing_oval(vec2(-0.33, 0), 0.085, 0.085, at, s, turn);
		let light = shapes::sliver(thing_points([vec2(-0.12, -0.012), vec2(0.15, -0.014), vec2(0.38, -0.012)], at, s, turn), 0.018 * s);
		c.add(engraving::mass(iron, new_path().append(bow).append(light), k, 1.0));
	} else if kind == "shoe" {
		let shoe = thing_shape([vec2(-0.4, -0.18), vec2(-0.2, -0.12), vec2(0.0, -0.06)] + shapes::curve([vec2(0.0, -0.06), vec2(0.24, 0.0), vec2(0.42, 0.1), vec2(0.49, 0.18), vec2(0.44, 0.23)], 4)
			+ [vec2(0.1, 0.22), vec2(-0.12, 0.14), vec2(-0.26, 0.15), vec2(-0.3, 0.17), vec2(-0.29, 0.38), vec2(-0.37, 0.38), vec2(-0.42, 0.16), vec2(-0.44, -0.02)], at, s, turn);
		let light = shapes::sliver(thing_points([vec2(0.02, -0.02), vec2(0.22, 0.04), vec2(0.4, 0.13)], at, s, turn), 0.04 * s);
		let opening = shapes::sliver(thing_points([vec2(-0.38, -0.15), vec2(-0.2, -0.09), vec2(-0.02, -0.04)], at, s, turn), 0.03 * s);
		c.add(engraving::mass(shoe, new_path().append(light).append(opening), k, 1.0));
		// A bow at its throat.
		c.add(thing_shape([vec2(-0.02, -0.06), vec2(-0.12, -0.14), vec2(-0.13, -0.02)], at, s, turn), inks::contour(k, 1.0));
		c.add(thing_shape([vec2(-0.02, -0.06), vec2(0.08, -0.15), vec2(0.1, -0.03)], at, s, turn), inks::contour(k, 1.0));
	} else if kind == "lantern" {
		let iron = new_path().append(thing_shape([vec2(-0.1, -0.42), vec2(0.1, -0.42), vec2(0.21, -0.3), vec2(-0.21, -0.3)], at, s, turn))
			.append(thing_shape([vec2(-0.19, -0.3), vec2(0.19, -0.3), vec2(0.19, 0.27), vec2(-0.19, 0.27)], at, s, turn))
			.append(thing_shape([vec2(-0.24, 0.27), vec2(0.24, 0.27), vec2(0.24, 0.36), vec2(-0.24, 0.36)], at, s, turn));
		let panes = new_path().append(thing_shape([vec2(-0.15, -0.26), vec2(-0.025, -0.26), vec2(-0.025, 0.23), vec2(-0.15, 0.23)], at, s, turn))
			.append(thing_shape([vec2(0.025, -0.26), vec2(0.15, -0.26), vec2(0.15, 0.23), vec2(0.025, 0.23)], at, s, turn));
		c.add(engraving::mass(iron, panes, k, 1.0));
		c.add(thing_oval(vec2(0, -0.49), 0.07, 0.06, at, s, turn), inks::contour(k, 1.1));
		// Its flame, still lit, and the light of it in the water round it.
		c.add(thing_shape(shapes::curve([vec2(0, 0.14), vec2(-0.06, 0.04), vec2(0, -0.14), vec2(0.06, 0.04), vec2(0, 0.14)], 4), at, s, turn), inks::contour(k, 0.9));
		let rays = new_path();
		for j in 0..14 {
			let a = 2.0 * PI() * j / 14.0 + 0.1;
			let from = 0.56 + 0.06 * (j % 2);
			rays.append(new_line(at + vec2(a.cos(), a.sin()) * from * s, at + vec2(a.cos(), a.sin()) * (from + 0.2 + 0.12 * (j % 3)) * s));
		}
		c.add(rays, inks::fine(k, 0.7));
	}
	c
}
