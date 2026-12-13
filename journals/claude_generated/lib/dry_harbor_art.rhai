// The Dry Harbor Tide Book: what the keeper draws. Gulls, pigs, hermit
// crabs and the houses they wear, scarecrows, footprints, the lighthouse,
// the bell buoy, telegraph poles, corn and what swims in it, boats moored
// in grass. Each is drawn in her pens (lib/dry_harbor) about a point, at a
// size, facing right unless it's flipped, and given back as a canvas.
// import "lib/dry_harbor_art" as pics;
//
//   page.add(pics::gull(vec2(300, 400), 120.0, false, book::sepia()));

import "lib/dry_harbor" as book;
import "lib/chance" as chance;
import "lib/shapes" as shapes;

// ---- placing a figure ----

// A figure's frame: its points are given in its own units, `s` canvas
// units to one, about `at`, mirrored left for right when `flip`.
fn fig(at, s, flip) { #{ at: at, s: s, fx: if flip { -1.0 } else { 1.0 } } }

// The point (x, y) of a figure's frame, on the page.
fn fp(f, x, y) { vec2(f.at.x + x * f.s * f.fx, f.at.y + y * f.s) }

// Points [[x, y], ...] of a figure's frame, on the page.
fn fps(f, list) {
	let out = [];
	for q in list { out.push(fp(f, q[0], q[1])); }
	out
}

// A smooth closed outline through a figure's points.
fn blob(f, list) { new_curve(fps(f, list), #{ closed: true }) }

// A smooth open line through a figure's points.
fn stroke(f, list) { new_curve(fps(f, list)) }

// Straight lines through a figure's points.
fn poly(f, list) { new_polyline(fps(f, list)) }
fn polygon(f, list) { new_polyline(fps(f, list), #{ closed: true }) }

// A tube along a figure's points, `w0` across at the start to `w1` at the
// end (in its units).
fn limb(f, list, w0, w1) {
	let _a = w0 * f.s;
	let _b = w1 * f.s;
	new_tube(new_curve(fps(f, list)), |t| _a + (_b - _a) * t, #{ caps: "round" })
}

// ---- gulls ----

// A herring gull perched, side on, its feet at `at`, `size` from tail to
// bill. Its back and wings in grey, the wingtips black, a red spot on its
// bill. As a canvas.
fn gull(at, size, flip, ink) {
	let f = fig(at - vec2(0, size * 0.34), size, flip);
	let w = max(size * 0.011, 0.9);
	let c = new_canvas();
	let body = blob(f, [[0.64, -0.22], [0.52, -0.28], [0.42, -0.34], [0.32, -0.41], [0.21, -0.41], [0.12, -0.33], [0.05, -0.21], [-0.14, -0.15], [-0.34, -0.09], [-0.52, -0.05], [-0.6, 0.0], [-0.46, 0.06], [-0.28, 0.13], [-0.02, 0.2], [0.17, 0.16], [0.29, 0.05], [0.34, -0.07], [0.42, -0.17], [0.54, -0.19]]);
	let mantle = blob(f, [[0.13, -0.3], [0.05, -0.2], [-0.14, -0.14], [-0.34, -0.08], [-0.52, -0.04], [-0.46, 0.02], [-0.25, 0.05], [-0.02, -0.03], [0.15, -0.15]]);
	let tips = blob(f, [[-0.4, -0.065], [-0.5, -0.045], [-0.6, 0.0], [-0.5, 0.04], [-0.4, 0.03]]);
	c.add(book::tint(mantle, book::slate_tint(), #{ gap: max(size * 0.05, 4.0) }));
	c.add(book::solid(tips, ink, max(size * 0.012, 1.4)));
	c.add(body, book::line(ink, w * 1.2));
	c.add(stroke(f, [[0.15, -0.15], [-0.02, -0.03], [-0.25, 0.05], [-0.46, 0.03]]), book::line(ink, w));
	c.add(stroke(f, [[0.06, -0.1], [-0.1, -0.02], [-0.3, 0.0]]), book::hair(ink, w * 0.6));
	c.add(book::shading(body.copy().intersect(blob(f, [[-0.3, 0.1], [0.1, 0.13], [0.2, 0.22], [-0.3, 0.22]])), max(size * 0.03, 2.4), 0.9, #{}), book::hair(ink, w * 0.5));
	c.add(book::solid(new_circle(fp(f, 0.3, -0.31), size * 0.022), ink, 1.0));
	c.add(stroke(f, [[0.44, -0.235], [0.56, -0.225]]), book::hair(ink, w * 0.7));
	c.add(book::solid(new_circle(fp(f, 0.53, -0.203), size * 0.014), book::red(), 1.0));
	// legs and feet
	for x in [0.02, 0.11] {
		c.add(poly(f, [[x, 0.17], [x - 0.01, 0.27], [x + 0.01, 0.34]]), book::line(ink, w * 0.8));
		c.add(poly(f, [[x - 0.06, 0.345], [x + 0.01, 0.34], [x + 0.08, 0.35]]), book::line(ink, w * 0.7));
	}
	c
}

// A gull in flight, far off: two bowed strokes, `size` wing to wing.
fn gull_flying(at, size, ink, seed) {
	let f = fig(at, size * 0.5, chance::of(seed, 1, 1) < 0.5);
	let lift = 0.25 + 0.2 * chance::of(seed, 2, 1);
	stroke(f, [[-1.0, -0.05], [-0.55, -lift], [-0.12, -0.08], [0.0, 0.02], [0.12, -0.08], [0.55, -lift], [1.0, -0.05]])
}

// ---- pigs ----

// A pig, side on, its feet at `at`, `size` snout to rump. Pink-washed, a
// curl to its tail. As a canvas.
fn pig(at, size, flip, ink) {
	let f = fig(at - vec2(0, size * 0.3), size, flip);
	let w = max(size * 0.009, 0.9);
	let c = new_canvas();
	let body = blob(f, [[0.52, -0.1], [0.41, -0.125], [0.34, -0.21], [0.25, -0.28], [0.12, -0.27], [-0.05, -0.3], [-0.26, -0.3], [-0.42, -0.22], [-0.5, -0.06], [-0.46, 0.08], [-0.32, 0.16], [-0.05, 0.19], [0.15, 0.17], [0.27, 0.1], [0.36, 0.03], [0.45, 0.0], [0.53, -0.015]]);
	let near = [];
	let far = [];
	for x in [-0.3, 0.17] {
		far.push(polygon(f, [[x + 0.04, 0.1], [x + 0.11, 0.1], [x + 0.1, 0.3], [x + 0.045, 0.3]]));
		near.push(polygon(f, [[x - 0.04, 0.1], [x + 0.035, 0.1], [x + 0.03, 0.31], [x - 0.035, 0.31]]));
	}
	let pink = "rgba(214, 128, 118, 0.34)";
	let all = body.copy();
	for l in near { all.union(l); }
	for l in far {
		c.add(book::tint(l, "rgba(170, 96, 88, 0.4)", #{ gap: max(size * 0.03, 3.0) }));
		l.erase_inside(all);
		c.add(l, book::line(ink, w));
	}
	for l in near {
		let shown = l.copy();
		shown.erase_inside(body);
		c.add(shown, book::line(ink, w));
	}
	for x in [-0.3, 0.17] { c.add(poly(f, [[x - 0.035, 0.27], [x + 0.03, 0.27]]), book::hair(ink, w * 0.8)); }
	c.add(body, book::line(ink, w * 1.2));
	c.add(book::shading(body.copy().intersect(blob(f, [[-0.55, 0.02], [0.2, 0.08], [0.4, 0.25], [-0.55, 0.25]])), max(size * 0.02, 1.8), 0.9, #{}), book::hair(ink, w * 0.5));
	// the snout's end, and the nostrils
	c.add(new_ellipse(fp(f, 0.525, -0.055), size * 0.022, size * 0.048), book::line(ink, w));
	for d in [-0.02, 0.02] { c.add(book::solid(new_ellipse(fp(f, 0.527, -0.055 + d), size * 0.006, size * 0.011), ink, 1.0)); }
	// the ear, flopped forward over the eye
	let ear = blob(f, [[0.17, -0.26], [0.22, -0.37], [0.29, -0.35], [0.37, -0.2], [0.33, -0.17], [0.27, -0.21]]);
	c.add(book::tint(ear, "rgba(196, 104, 96, 0.45)", #{ gap: max(size * 0.02, 2.5) }));
	c.add(ear, book::line(ink, w));
	c.add(book::solid(new_circle(fp(f, 0.36, -0.145), size * 0.014), ink, 1.0));
	c.add(stroke(f, [[0.45, 0.0], [0.41, 0.025], [0.37, 0.02]]), book::hair(ink, w * 0.8));
	// the tail's curl
	let curl = (0..=24).map(|k| {
		let t = k / 24.0;
		let a = 3.4 + t * 8.8;
		let r = 0.022 + 0.025 * (1.0 - t);
		[-0.53 - 0.04 * t + r * a.cos(), -0.13 + r * a.sin()]
	});
	c.add(stroke(f, curl), book::line(ink, w * 0.8));
	c
}

// A pig from above, small: for the pens. Its snout toward `heading`.
fn pig_above(at, size, heading, ink) {
	let c = new_canvas();
	let w = max(size * 0.03, 0.9);
	let body = new_ellipse(at, size * 0.5, size * 0.3, #{ angle: heading });
	let u = vec2(heading.cos(), heading.sin());
	let n = vec2(-u.y, u.x);
	c.add(book::tint(body, "rgba(214, 128, 118, 0.55)", #{ gap: max(size * 0.12, 3.0) }));
	c.add(body, book::line(ink, w));
	c.add(new_ellipse(at + u * size * 0.52, size * 0.09, size * 0.12, #{ angle: heading }), book::line(ink, w));
	for s in [-1.0, 1.0] {
		c.add(new_polyline([at + u * size * 0.3 + n * s * size * 0.12, at + u * size * 0.42 + n * s * size * 0.26, at + u * size * 0.2 + n * s * size * 0.2]), book::line(ink, w));
	}
	let tail = at - u * size * 0.5;
	c.add(new_curve([tail, tail - u * size * 0.08 + n * size * 0.06, tail - u * size * 0.14, tail - u * size * 0.1 - n * size * 0.05]), book::line(ink, w * 0.8));
	c
}

// ---- hermit crabs and their houses ----

// The houses a hermit crab might wear, by name, each in a unit frame:
// standing on y = 0, about 1 across. Gives #{ outline, lines, dark,
// plate }: the house's outline, its details, what's dark in it, and
// where its number goes.
fn house(kind, f) {
	if kind == "outhouse" { return house_outhouse(f); }
	if kind == "birdhouse" { return house_birdhouse(f); }
	if kind == "mailbox" { return house_mailbox(f); }
	if kind == "doghouse" { return house_doghouse(f); }
	if kind == "boot" { return house_boot(f); }
	if kind == "kettle" { return house_kettle(f); }
	if kind == "bucket" { return house_bucket(f); }
	if kind == "phonebox" { return house_phonebox(f); }
	if kind == "skep" { return house_skep(f); }
	if kind == "teapot" { return house_teapot(f); }
	if kind == "lantern" { return house_lantern(f); }
	if kind == "churn" { return house_churn(f); }
	if kind == "can" { return house_can(f); }
	if kind == "barrel" { return house_barrel(f); }
	if kind == "tophat" { return house_tophat(f); }
	if kind == "drum" { return house_drum(f); }
	if kind == "watering_can" { return house_watering_can(f); }
	throw `dry_harbor_art::house: no house called ${kind}`;
}

fn house_outhouse(f) {
	let lines = new_path();
	let dark = new_path();
	let outline = new_path();
	let plate = fp(f, 0.0, -0.5);
	outline = polygon(f, [[-0.4, 0.0], [-0.4, -0.98], [-0.52, -0.98], [0.0, -1.3], [0.52, -0.98], [0.4, -0.98], [0.4, 0.0]]);
	lines.append(polygon(f, [[-0.27, -0.03], [-0.27, -0.84], [0.27, -0.84], [0.27, -0.03]]));
	for x in [-0.13, 0.0, 0.13] { lines.append(poly(f, [[x, -0.06], [x, -0.82]])); }
	lines.append(poly(f, [[-0.4, -0.98], [0.4, -0.98]]));
	dark.append(blob(f, [[0.02, -0.76], [-0.06, -0.7], [-0.04, -0.62], [0.04, -0.6], [-0.01, -0.64], [-0.01, -0.72]]));
	plate = fp(f, 0.0, -0.4);
	#{ outline: outline, lines: lines, dark: dark, plate: plate }
}

fn house_birdhouse(f) {
	let lines = new_path();
	let dark = new_path();
	let outline = new_path();
	let plate = fp(f, 0.0, -0.5);
	outline = polygon(f, [[-0.36, 0.0], [-0.36, -0.72], [-0.5, -0.66], [0.0, -1.1], [0.5, -0.66], [0.36, -0.72], [0.36, 0.0]]);
	dark.append(new_circle(fp(f, 0.0, -0.58), f.s * 0.13));
	lines.append(poly(f, [[0.0, -0.36], [0.0, -0.4]]));
	lines.append(poly(f, [[-0.05, -0.38], [0.2, -0.38]]));
	lines.append(poly(f, [[-0.36, -0.72], [0.0, -1.04], [0.36, -0.72]]));
	plate = fp(f, 0.0, -0.18);
	#{ outline: outline, lines: lines, dark: dark, plate: plate }
}

fn house_mailbox(f) {
	let lines = new_path();
	let dark = new_path();
	let outline = new_path();
	let plate = fp(f, 0.0, -0.5);
	let pts = [[-0.55, 0.0], [-0.55, -0.42]];
	for k in 0..=10 { let a = PI() + k * PI() / 10.0; pts.push([0.55 * a.cos(), -0.42 + 0.3 * a.sin()]); }
	pts.push([0.55, 0.0]);
	outline = polygon(f, pts);
	lines.append(stroke(f, [[0.49, -0.02], [0.49, -0.42], [0.42, -0.62]]));
	lines.append(polygon(f, [[-0.62, -0.3], [-0.62, -0.95], [-0.56, -0.95], [-0.56, -0.3]]));
	dark.append(polygon(f, [[-0.62, -0.95], [-0.36, -0.95], [-0.36, -0.8], [-0.62, -0.8]]));
	plate = fp(f, 0.0, -0.3);
	#{ outline: outline, lines: lines, dark: dark, plate: plate }
}

fn house_doghouse(f) {
	let lines = new_path();
	let dark = new_path();
	let outline = new_path();
	let plate = fp(f, 0.0, -0.5);
	outline = polygon(f, [[-0.5, 0.0], [-0.5, -0.62], [-0.62, -0.6], [0.0, -1.06], [0.62, -0.6], [0.5, -0.62], [0.5, 0.0]]);
	let arch = [[-0.2, 0.0], [-0.2, -0.3]];
	for k in 0..=8 { let a = PI() + k * PI() / 8.0; arch.push([0.2 * a.cos(), -0.3 + 0.2 * a.sin()]); }
	arch.push([0.2, 0.0]);
	dark.append(polygon(f, arch));
	for y in [-0.15, -0.3, -0.45] { lines.append(poly(f, [[-0.5, y], [-0.24, y]])); lines.append(poly(f, [[0.24, y], [0.5, y]])); }
	plate = fp(f, 0.0, -0.72);
	#{ outline: outline, lines: lines, dark: dark, plate: plate }
}

fn house_boot(f) {
	let lines = new_path();
	let dark = new_path();
	let outline = new_path();
	let plate = fp(f, 0.0, -0.5);
	outline = blob(f, [[-0.3, 0.0], [-0.34, -0.5], [-0.32, -1.0], [-0.36, -1.12], [0.12, -1.12], [0.12, -1.0], [0.14, -0.4], [0.5, -0.3], [0.62, -0.12], [0.6, 0.0]]);
	lines.append(poly(f, [[-0.34, -1.0], [0.12, -1.0]]));
	lines.append(stroke(f, [[0.14, -0.4], [0.26, -0.3], [0.44, -0.22]]));
	dark.append(polygon(f, [[-0.32, 0.0], [0.6, 0.0], [0.6, -0.06], [-0.32, -0.06]]));
	plate = fp(f, -0.1, -0.62);
	#{ outline: outline, lines: lines, dark: dark, plate: plate }
}

fn house_kettle(f) {
	let lines = new_path();
	let dark = new_path();
	let outline = new_path();
	let plate = fp(f, 0.0, -0.5);
	outline = blob(f, [[-0.44, 0.0], [-0.48, -0.3], [-0.36, -0.62], [0.0, -0.72], [0.36, -0.62], [0.48, -0.3], [0.44, 0.0]]);
	lines.append(stroke(f, [[0.44, -0.3], [0.62, -0.42], [0.74, -0.7], [0.8, -0.74]]));
	lines.append(stroke(f, [[0.38, -0.2], [0.6, -0.34], [0.72, -0.66]]));
	lines.append(stroke(f, [[-0.32, -0.66], [-0.3, -1.0], [0.3, -1.0], [0.32, -0.66]]));
	lines.append(new_ellipse(fp(f, 0.0, -0.74), f.s * 0.12, f.s * 0.04));
	dark.append(new_circle(fp(f, 0.0, -0.82), f.s * 0.05));
	plate = fp(f, 0.0, -0.34);
	#{ outline: outline, lines: lines, dark: dark, plate: plate }
}

fn house_bucket(f) {
	let lines = new_path();
	let dark = new_path();
	let outline = new_path();
	let plate = fp(f, 0.0, -0.5);
	outline = polygon(f, [[-0.32, 0.0], [-0.42, -0.74], [0.42, -0.74], [0.32, 0.0]]);
	lines.append(new_ellipse(fp(f, 0.0, -0.74), f.s * 0.42, f.s * 0.06));
	lines.append(poly(f, [[-0.4, -0.6], [0.4, -0.6]]));
	lines.append(poly(f, [[-0.34, -0.1], [0.34, -0.1]]));
	lines.append(stroke(f, [[-0.42, -0.7], [-0.3, -1.02], [0.0, -1.12], [0.3, -1.02], [0.42, -0.7]]));
	plate = fp(f, 0.0, -0.36);
	#{ outline: outline, lines: lines, dark: dark, plate: plate }
}

fn house_phonebox(f) {
	let lines = new_path();
	let dark = new_path();
	let outline = new_path();
	let plate = fp(f, 0.0, -0.5);
	outline = polygon(f, [[-0.34, 0.0], [-0.34, -1.4], [-0.3, -1.52], [0.3, -1.52], [0.34, -1.4], [0.34, 0.0]]);
	lines.append(poly(f, [[-0.34, -1.3], [0.34, -1.3]]));
	lines.append(poly(f, [[-0.34, -1.4], [0.34, -1.4]]));
	for r in 0..4 {
		for col in 0..2 {
			let x0 = -0.24 + col * 0.25;
			let y0 = -1.22 + r * 0.22;
			lines.append(polygon(f, [[x0, y0], [x0 + 0.22, y0], [x0 + 0.22, y0 + 0.19], [x0, y0 + 0.19]]));
		}
	}
	plate = fp(f, 0.0, -0.18);
	#{ outline: outline, lines: lines, dark: dark, plate: plate }
}

fn house_skep(f) {
	let lines = new_path();
	let dark = new_path();
	let outline = new_path();
	let plate = fp(f, 0.0, -0.5);
	let pts = [[-0.5, 0.0]];
	for k in 0..=12 { let a = PI() + k * PI() / 12.0; pts.push([0.5 * a.cos(), -0.1 + 0.85 * a.sin()]); }
	pts.push([0.5, 0.0]);
	outline = polygon(f, pts);
	for k in 1..6 {
		let y = -0.1 - k * 0.15;
		let half = 0.5 * (1.0 - ((y + 0.1) / 0.85) ** 2.0).sqrt();
		lines.append(stroke(f, [[-half, y], [0.0, y + 0.03], [half, y]]));
	}
	dark.append(new_ellipse(fp(f, 0.0, -0.06), f.s * 0.1, f.s * 0.05));
	plate = fp(f, 0.0, -0.38);
	#{ outline: outline, lines: lines, dark: dark, plate: plate }
}

fn house_teapot(f) {
	let lines = new_path();
	let dark = new_path();
	let outline = new_path();
	let plate = fp(f, 0.0, -0.5);
	outline = blob(f, [[-0.4, 0.0], [-0.5, -0.3], [-0.38, -0.58], [0.0, -0.66], [0.38, -0.58], [0.5, -0.3], [0.4, 0.0]]);
	lines.append(stroke(f, [[0.46, -0.24], [0.64, -0.36], [0.72, -0.58], [0.84, -0.66]]));
	lines.append(stroke(f, [[-0.46, -0.44], [-0.7, -0.5], [-0.72, -0.24], [-0.46, -0.16]]));
	lines.append(stroke(f, [[-0.26, -0.62], [-0.18, -0.8], [0.18, -0.8], [0.26, -0.62]]));
	dark.append(new_circle(fp(f, 0.0, -0.86), f.s * 0.05));
	plate = fp(f, 0.0, -0.3);
	#{ outline: outline, lines: lines, dark: dark, plate: plate }
}

fn house_lantern(f) {
	let lines = new_path();
	let dark = new_path();
	let outline = new_path();
	let plate = fp(f, 0.0, -0.5);
	outline = blob(f, [[-0.3, 0.0], [-0.34, -0.12], [-0.3, -0.3], [-0.36, -0.6], [-0.24, -0.88], [0.24, -0.88], [0.36, -0.6], [0.3, -0.3], [0.34, -0.12], [0.3, 0.0]]);
	lines.append(poly(f, [[-0.32, -0.16], [0.32, -0.16]]));
	lines.append(poly(f, [[-0.28, -0.88], [0.0, -1.02], [0.28, -0.88]]));
	lines.append(stroke(f, [[-0.36, -0.9], [-0.3, -1.2], [0.3, -1.2], [0.36, -0.9]]));
	lines.append(poly(f, [[-0.32, -0.3], [-0.32, -0.8]]));
	lines.append(poly(f, [[0.32, -0.3], [0.32, -0.8]]));
	dark.append(blob(f, [[0.0, -0.36], [0.05, -0.44], [0.0, -0.58], [-0.05, -0.44]]));
	plate = fp(f, 0.0, -0.06);
	#{ outline: outline, lines: lines, dark: dark, plate: plate }
}

fn house_churn(f) {
	let lines = new_path();
	let dark = new_path();
	let outline = new_path();
	let plate = fp(f, 0.0, -0.5);
	outline = polygon(f, [[-0.36, 0.0], [-0.36, -0.62], [-0.18, -0.82], [-0.16, -1.02], [-0.22, -1.06], [0.22, -1.06], [0.16, -1.02], [0.18, -0.82], [0.36, -0.62], [0.36, 0.0]]);
	lines.append(poly(f, [[-0.36, -0.1], [0.36, -0.1]]));
	lines.append(poly(f, [[-0.36, -0.56], [0.36, -0.56]]));
	for s in [-1.0, 1.0] { lines.append(stroke(f, [[0.2 * s, -0.78], [0.34 * s, -0.86], [0.36 * s, -0.72]])); }
	plate = fp(f, 0.0, -0.32);
	#{ outline: outline, lines: lines, dark: dark, plate: plate }
}

fn house_can(f) {
	let lines = new_path();
	let dark = new_path();
	let outline = new_path();
	let plate = fp(f, 0.0, -0.5);
	outline = polygon(f, [[-0.3, 0.0], [-0.3, -0.84], [0.3, -0.84], [0.3, 0.0]]);
	lines.append(new_ellipse(fp(f, 0.0, -0.84), f.s * 0.3, f.s * 0.05));
	for y in [-0.06, -0.12, -0.72, -0.78] { lines.append(poly(f, [[-0.3, y], [0.3, y]])); }
	lines.append(stroke(f, [[0.3, -0.84], [0.42, -1.02], [0.36, -1.1]]));
	plate = fp(f, 0.0, -0.42);
	#{ outline: outline, lines: lines, dark: dark, plate: plate }
}

fn house_barrel(f) {
	let lines = new_path();
	let dark = new_path();
	let outline = new_path();
	let plate = fp(f, 0.0, -0.5);
	outline = blob(f, [[-0.34, 0.0], [-0.42, -0.24], [-0.44, -0.5], [-0.42, -0.76], [-0.34, -1.0], [0.34, -1.0], [0.42, -0.76], [0.44, -0.5], [0.42, -0.24], [0.34, 0.0]]);
	for y in [-0.12, -0.3, -0.7, -0.88] {
		let half = 0.44 - 0.1 * ((y + 0.5) / 0.5) ** 2.0;
		lines.append(stroke(f, [[-half, y], [0.0, y + 0.02], [half, y]]));
	}
	for x in [-0.2, 0.2] { lines.append(stroke(f, [[x, -0.98], [x * 1.12, -0.5], [x, -0.02]])); }
	plate = fp(f, 0.0, -0.5);
	#{ outline: outline, lines: lines, dark: dark, plate: plate }
}

fn house_tophat(f) {
	let lines = new_path();
	let dark = new_path();
	let outline = new_path();
	let plate = fp(f, 0.0, -0.5);
	outline = polygon(f, [[-0.56, 0.0], [-0.56, -0.06], [-0.34, -0.1], [-0.3, -0.98], [0.3, -0.98], [0.34, -0.1], [0.56, -0.06], [0.56, 0.0]]);
	dark.append(polygon(f, [[-0.33, -0.12], [0.33, -0.12], [0.32, -0.3], [-0.32, -0.3]]));
	lines.append(new_ellipse(fp(f, 0.0, -0.98), f.s * 0.3, f.s * 0.05));
	plate = fp(f, 0.0, -0.62);
	#{ outline: outline, lines: lines, dark: dark, plate: plate }
}

fn house_drum(f) {
	let lines = new_path();
	let dark = new_path();
	let outline = new_path();
	let plate = fp(f, 0.0, -0.5);
	outline = polygon(f, [[-0.46, 0.0], [-0.46, -0.66], [0.46, -0.66], [0.46, 0.0]]);
	lines.append(new_ellipse(fp(f, 0.0, -0.66), f.s * 0.46, f.s * 0.08));
	let zig = [];
	for k in 0..=8 { zig.push([-0.46 + k * 0.115, if k % 2 == 0 { -0.58 } else { -0.08 }]); }
	lines.append(poly(f, zig));
	lines.append(poly(f, [[-0.46, -0.04], [0.46, -0.04]]));
	lines.append(poly(f, [[0.1, -0.74], [0.5, -1.1]]));
	plate = fp(f, 0.0, -0.33);
	#{ outline: outline, lines: lines, dark: dark, plate: plate }
}

fn house_watering_can(f) {
	let lines = new_path();
	let dark = new_path();
	let outline = new_path();
	let plate = fp(f, 0.0, -0.5);
	outline = polygon(f, [[-0.34, 0.0], [-0.34, -0.7], [0.34, -0.7], [0.34, 0.0]]);
	lines.append(poly(f, [[0.34, -0.3], [0.78, -0.86]]));
	lines.append(poly(f, [[0.34, -0.18], [0.82, -0.8]]));
	lines.append(new_ellipse(fp(f, 0.82, -0.86), f.s * 0.05, f.s * 0.1, #{ angle: -0.9 }));
	lines.append(stroke(f, [[-0.34, -0.6], [-0.56, -0.56], [-0.56, -0.2], [-0.34, -0.16]]));
	lines.append(stroke(f, [[-0.3, -0.7], [-0.1, -0.96], [0.2, -0.96], [0.3, -0.7]]));
	plate = fp(f, 0.0, -0.36);
	#{ outline: outline, lines: lines, dark: dark, plate: plate }
}

// A hermit crab in a house of `kind` (house), its foot at `at`, the house
// `size` across, walking toward +x unless flipped; its number on its
// house, in `hand`. o: tint (the house's wash), claws (true), eyes (true).
// As a canvas.
fn hermit(at, size, flip, kind, number, hand, ink, o) {
	let f = fig(at - vec2(0, size * 0.24), size, flip);
	let w = max(size * 0.013, 0.8);
	let h = house(kind, f);
	let c = new_canvas();
	let shell = new_path().append(h.outline);
	// the crab: legs, claws and eyes, under and in front of the house
	let crab = new_path();
	let legs = [
		[[0.22, 0.02], [0.5, -0.1], [0.72, 0.24]],
		[[0.08, 0.04], [0.34, 0.0], [0.52, 0.25]],
		[[-0.1, 0.04], [-0.36, 0.0], [-0.54, 0.25]],
		[[-0.26, 0.02], [-0.56, -0.08], [-0.76, 0.23]],
	];
	let red = "rgba(176, 66, 40, 0.55)";
	let parts = new_path();
	parts.append(new_ellipse(fp(f, 0.14, 0.05), size * 0.3, size * 0.06));
	for l in legs { parts.append(limb(f, l, 0.07, 0.018)); }
	if o.claws ?? true {
		parts.append(limb(f, [[0.3, 0.02], [0.5, -0.06], [0.62, -0.12]], 0.1, 0.08));
		parts.append(blob(f, [[0.58, -0.2], [0.8, -0.28], [0.98, -0.2], [0.82, -0.14], [0.96, -0.06], [0.8, 0.0], [0.6, -0.04]]));
		parts.append(limb(f, [[0.26, 0.06], [0.42, 0.06], [0.54, 0.08]], 0.075, 0.06));
		parts.append(blob(f, [[0.5, 0.03], [0.66, 0.01], [0.76, 0.06], [0.64, 0.08], [0.72, 0.13], [0.56, 0.13]]));
	}
	parts.erase_inside(shell);
	c.add(book::tint(parts.copy(), red, #{ gap: max(size * 0.03, 3.0) }));
	c.add(parts, book::line(ink, w));
	if o.eyes ?? true {
		for e in [[0.44, 0.66, -0.36], [0.4, 0.56, -0.33]] {
			let stalk = stroke(f, [[e[0], -0.02], [(e[0] + e[1]) / 2.0 + 0.02, -0.2], [e[1], e[2]]]);
			stalk.erase_inside(shell);
			c.add(stalk, book::line(ink, w));
			c.add(book::solid(new_circle(fp(f, e[1], e[2]), size * 0.04), ink, 1.0));
			c.add(new_circle(fp(f, e[1] - 0.012, e[2] - 0.012), size * 0.008), new_style(new_brush_style(book::paint("white"), "Ink Pen", #{ brush_size: max(size * 0.012, 1.0) }), book::hand(1, 0.0, 0.0)));
		}
		let feeler = stroke(f, [[0.46, -0.02], [0.72, -0.24], [0.98, -0.34]]);
		feeler.erase_inside(shell);
		c.add(feeler, book::hair(ink, w * 0.6));
	}
	// the house
	if o.tint != () { c.add(book::tint(h.outline, o.tint, #{ gap: max(size * 0.06, 4.0) })); }
	c.add(book::shading(h.outline, max(size * 0.045, 2.4), 0.85, #{ lit: vec2(-size * 0.3 * f.fx, -size * 0.12) }), book::hair(ink, w * 0.45));
	c.add(h.outline, book::line(ink, w * 1.15));
	c.add(h.lines, book::line(ink, w * 0.8));
	if !h.dark.is_empty { c.add(book::solid(h.dark, ink, max(size * 0.012, 1.0))); }
	if number != "" {
		let plate = new_rectangle(h.plate, size * 0.3, size * 0.2);
		c.add(book::cover(plate, "paper", 2.0));
		c.add(plate, book::hair(ink, w * 0.7));
		c.add(book::centred(number, h.plate, hand));
	}
	c
}

// ---- scarecrows ----

// Which way a semaphore arm points, by position: 0 down, then round
// through the signaller's left as the watcher sees it: 1 down-left, 2
// left, 3 up-left, 4 up, 5 up-right, 6 right, 7 down-right.
fn semaphore_way(pos) {
	let a = PI() / 2.0 + pos * PI() / 4.0;
	vec2(a.cos(), a.sin())
}

// The two arm positions that spell `letter` in semaphore, as the watcher
// sees it (A: down and down-left; the circles of the alphabet round from
// there, J and V where the old signallers put them).
fn semaphore(letter) {
	let table = #{
		A: [0, 1], B: [0, 2], C: [0, 3], D: [0, 4], E: [0, 5], F: [0, 6], G: [0, 7],
		H: [1, 2], I: [1, 3], K: [1, 4], L: [1, 5], M: [1, 6], N: [1, 7],
		O: [2, 3], P: [2, 4], Q: [2, 5], R: [2, 6], S: [2, 7],
		T: [3, 4], U: [3, 5], Y: [3, 6], J: [4, 6], V: [4, 7],
		W: [5, 6], X: [5, 7], Z: [6, 7],
	};
	table[letter.to_string()]
}

// Which side of the body an arm at semaphore position `pos` hangs from:
// -1 the watcher's left, 1 the right, 0 either (straight up or down).
fn arm_side(pos) { if pos >= 1 && pos <= 3 { -1 } else if pos >= 5 { 1 } else { 0 } }

// A scarecrow on its post, its foot at `at`, `size` from the ground to its
// hat, its arms out as `arms` says (two semaphore positions), wearing
// `hat` (straw, bowler, cap, veil, tophat, keeper, none) and a coat
// washed in `coat`. Each arm hangs from the shoulder on its own side; two
// to one side, the lower reaches across from the other. As a canvas.
fn scarecrow(at, size, arms, hat, coat, ink, seed) {
	let f = fig(at, size, false);
	let w = max(size * 0.008, 0.8);
	let c = new_canvas();
	let p = arms[0];
	let q = arms[1];
	let sp = arm_side(p);
	let sq = arm_side(q);
	if sp == 0 && sq == 0 { sp = -1; sq = 1; }
	else if sp == 0 { sp = -sq; }
	else if sq == 0 { sq = -sp; }
	else if sp == sq {
		let p_lower = if sp < 0 { p < q } else { p > q };
		if p_lower { sp = -sp; } else { sq = -sq; }
	}
	// the post
	c.add(poly(f, [[0.0, 0.0], [0.0, -0.66]]), book::line(ink, w * 3.0));
	c.add(poly(f, [[-0.014, 0.0], [-0.014, -0.3]]), book::hair(ink, w * 0.6));
	// the coat, hung from the shoulders, straw at its hem
	let body = blob(f, [[-0.09, -0.64], [0.09, -0.64], [0.11, -0.46], [0.13, -0.31], [0.04, -0.28], [-0.04, -0.31], [-0.13, -0.3], [-0.11, -0.46]]);
	let straw = new_path();
	for k in 0..6 {
		let x = -0.11 + k * 0.044;
		straw.append(poly(f, [[x, -0.3], [x + 0.02 * chance::either_way(seed, k, 3), -0.22 - 0.04 * chance::of(seed, k, 4)]]));
	}
	c.add(book::tint(body, coat, #{ gap: max(size * 0.035, 3.0) }));
	c.add(book::shading(body, max(size * 0.016, 1.6), 0.9, #{ lit: vec2(-size * 0.06, -size * 0.02) }), book::hair(ink, w * 0.5));
	c.add(body, book::line(ink, w * 1.2));
	c.add(poly(f, [[0.0, -0.62], [0.01, -0.31]]), book::hair(ink, w * 0.7));
	for y in [-0.55, -0.46, -0.37] { c.add(new_circle(fp(f, 0.028, y), size * 0.007), book::line(ink, w * 0.8)); }
	// the arms: a sleeve each from its shoulder, straw at the cuff
	let _size = size;
	let sleeves = [];
	for arm in [[p, sp], [q, sq]] {
		let pos = arm[0];
		let side = arm[1];
		let d = semaphore_way(pos);
		let root = fp(f, 0.105 * side, -0.6);
		let reach = if arm_side(pos) != 0 && arm_side(pos) != side { 0.42 } else { 0.34 };
		let hand_at = root + d * size * reach;
		let sleeve = new_tube(new_line(root, hand_at), |t| _size * (0.045 - 0.01 * t), #{ caps: "round" });
		let n = vec2(-d.y, d.x);
		for k in 0..5 {
			let spread = (k - 2) * 0.2 + 0.06 * chance::either_way(seed, pos * 10 + k, 1);
			straw.append(new_line(hand_at, hand_at + (d + n * spread).normalized() * size * (0.06 + 0.03 * chance::of(seed, pos * 10 + k, 2))));
		}
		sleeves.push(sleeve);
	}
	c.add(straw, book::hair(book::umber(), w * 0.9));
	for (sl, i) in sleeves {
		c.add(book::tint(sl, coat, #{ gap: max(size * 0.03, 3.0) }));
		let edge = sl.copy();
		if i == 1 { edge.erase_inside(sleeves[0]); }
		c.add(edge, book::line(ink, w * 1.1));
	}
	// the head: a sack tied at the neck, a stitched face
	let head = blob(f, [[-0.08, -0.66], [-0.1, -0.76], [-0.075, -0.86], [0.0, -0.88], [0.075, -0.86], [0.1, -0.76], [0.08, -0.66], [0.0, -0.645]]);
	c.add(book::tint(head, "rgba(176, 140, 84, 0.3)", #{ gap: max(size * 0.03, 3.0), inset: size * 0.025 }));
	c.add(head, book::line(ink, w));
	c.add(poly(f, [[-0.075, -0.665], [0.075, -0.67]]), book::line(ink, w * 0.9));
	for s in [-1.0, 1.0] {
		let e = fp(f, 0.037 * s, -0.78);
		let r = size * 0.013;
		c.add(new_line(e - vec2(r, r), e + vec2(r, r)), book::line(ink, w * 0.9));
		c.add(new_line(e - vec2(r, -r), e + vec2(r, -r)), book::line(ink, w * 0.9));
	}
	let mouth = [];
	for k in 0..=6 { mouth.push([-0.045 + k * 0.015, -0.715 + if k % 2 == 0 { 0.0 } else { 0.008 }]); }
	c.add(poly(f, mouth), book::hair(ink, w * 0.8));
	c.add(scarecrow_hat(f, hat, ink, w));
	c
}

// A scarecrow's hat (scarecrow) in its frame. As a canvas.
fn scarecrow_hat(f, hat, ink, w) {
	let c = new_canvas();
	let size = f.s;
	let lines = new_path();
	let dark = new_path();
	if hat == "straw" {
		lines.append(new_ellipse(fp(f, 0.0, -0.85), size * 0.18, size * 0.032));
		lines.append(blob(f, [[-0.085, -0.85], [-0.075, -0.95], [0.0, -0.975], [0.075, -0.95], [0.085, -0.85]]));
		lines.append(stroke(f, [[-0.08, -0.88], [0.0, -0.87], [0.08, -0.88]]));
	}
	if hat == "bowler" {
		lines.append(stroke(f, [[-0.14, -0.855], [-0.1, -0.875], [0.1, -0.875], [0.14, -0.855]]));
		dark.append(blob(f, [[-0.095, -0.87], [-0.085, -0.95], [0.0, -0.99], [0.085, -0.95], [0.095, -0.87]]));
	}
	if hat == "cap" {
		dark.append(blob(f, [[-0.095, -0.85], [-0.095, -0.93], [0.0, -0.96], [0.095, -0.93], [0.095, -0.85]]));
		lines.append(blob(f, [[0.06, -0.86], [0.19, -0.85], [0.17, -0.83], [0.06, -0.835]]));
	}
	if hat == "veil" {
		lines.append(blob(f, [[-0.06, -0.87], [0.0, -0.93], [0.06, -0.87]]));
		lines.append(stroke(f, [[-0.05, -0.89], [-0.14, -0.78], [-0.16, -0.62]]));
		lines.append(stroke(f, [[0.05, -0.89], [0.14, -0.78], [0.16, -0.62]]));
		for k in 0..4 { lines.append(stroke(f, [[-0.03 + k * 0.02, -0.9], [-0.12 + k * 0.08, -0.72], [-0.13 + k * 0.087, -0.62]])); }
	}
	if hat == "tophat" {
		lines.append(poly(f, [[-0.13, -0.86], [0.13, -0.86]]));
		dark.append(polygon(f, [[-0.075, -0.86], [-0.07, -1.02], [0.07, -1.02], [0.075, -0.86]]));
	}
	if hat == "keeper" {
		dark.append(blob(f, [[-0.095, -0.85], [-0.105, -0.92], [0.0, -0.95], [0.105, -0.92], [0.095, -0.85]]));
		lines.append(stroke(f, [[-0.11, -0.85], [0.0, -0.83], [0.16, -0.845]]));
	}
	if hat == "beret" {
		dark.append(blob(f, [[-0.1, -0.86], [-0.12, -0.9], [-0.04, -0.95], [0.08, -0.94], [0.11, -0.88], [0.08, -0.86]]));
		lines.append(poly(f, [[0.0, -0.95], [0.01, -0.98]]));
	}
	if hat == "bonnet" {
		lines.append(blob(f, [[-0.1, -0.68], [-0.13, -0.8], [-0.08, -0.93], [0.06, -0.95], [0.13, -0.84], [0.12, -0.72]]));
		lines.append(stroke(f, [[-0.1, -0.7], [-0.04, -0.64], [0.02, -0.6]]));
		lines.append(stroke(f, [[0.11, -0.72], [0.05, -0.64], [0.02, -0.6]]));
	}
	if hat == "pail" {
		lines.append(polygon(f, [[-0.09, -0.85], [-0.07, -0.98], [0.07, -0.98], [0.09, -0.85]]));
		lines.append(stroke(f, [[-0.09, -0.86], [0.0, -0.8], [0.09, -0.86]]));
	}
	if !dark.is_empty { c.add(book::solid(dark, ink, max(size * 0.008, 1.0))); }
	c.add(lines, book::line(ink, w));
	c
}

// ---- footprints ----

// A footprint at `at`, `size` long, pointing along `heading`, with `toes`
// toes (1 to 5) in an arc ahead of it; a left foot's big toe is on its
// right, a right's on its left. Gives #{ sole, toes }: its outline, and
// the toes, round dots to be filled.
fn footprint(at, size, heading, toes, left) {
	let u = vec2(heading.cos(), heading.sin());
	let n = vec2(-u.y, u.x) * (if left { 1.0 } else { -1.0 });
	let sole = [];
	let outline = [[-0.5, 0.0], [-0.42, 0.15], [-0.12, 0.17], [0.14, 0.2], [0.28, 0.06], [0.24, -0.14], [0.0, -0.13], [-0.36, -0.13]];
	for q in outline { sole.push(at + u * q[0] * size + n * q[1] * size); }
	let dots = new_path();
	for k in 0..toes {
		let t = if toes == 1 { 0.0 } else { -1.0 + 2.0 * k / (toes - 1) };
		let c = at + u * (0.43 * size - 0.07 * size * t * t) + n * (0.24 * size * t + 0.03 * size);
		let r = size * (if k == toes - 1 && toes > 1 { 0.075 } else { 0.06 });
		dots.append(new_circle(c, r));
	}
	#{ sole: new_curve(sole, #{ closed: true }), toes: dots }
}

// ---- the lighthouse ----

// The lighthouse, front on, its foot at `at`, `size` to the tip of its
// vane: a tower banded in red, the gallery and its rail, the lantern
// glazed in a lattice, the dome, ball and vane. o: lit (false), the
// lantern's glass full of light; bands (3). Gives #{ canvas, lantern, outline }:
// the lamp's middle, and the tower's outline.
fn lighthouse(at, size, ink, o) {
	let f = fig(at, size, false);
	let w = max(size * 0.006, 0.8);
	let c = new_canvas();
	let tower = polygon(f, [[-0.15, 0.0], [-0.095, -0.62], [0.095, -0.62], [0.15, 0.0]]);
	let n = o.bands ?? 3;
	for k in 0..n {
		let y0 = -0.62 * (2 * k + 1) / (2 * n + 1);
		let y1 = -0.62 * (2 * k + 2) / (2 * n + 1);
		let x0 = 0.15 - 0.055 * (-y0 / 0.62);
		let x1 = 0.15 - 0.055 * (-y1 / 0.62);
		let band = polygon(f, [[-x0, y0], [-x1, y1], [x1, y1], [x0, y0]]);
		c.add(book::tint(band, book::brick_tint(), #{ gap: max(size * 0.012, 3.0) }));
	}
	c.add(book::shading(tower, max(size * 0.006, 1.6), 1.45, #{ lit: vec2(-size * 0.1, 0.0) }), book::hair(ink, w * 0.6));
	c.add(tower, book::line(ink, w * 1.4));
	// door and windows
	let door = [[-0.035, 0.0], [-0.035, -0.07]];
	for k in 0..=6 { let a = PI() + k * PI() / 6.0; door.push([0.035 * a.cos(), -0.07 + 0.035 * a.sin()]); }
	door.push([0.035, 0.0]);
	c.add(book::solid(polygon(f, door), ink, max(size * 0.004, 1.0)));
	for y in [-0.24, -0.44] { c.add(book::solid(polygon(f, [[-0.014, y], [0.014, y], [0.014, y - 0.04], [-0.014, y - 0.04]]), ink, 1.0)); }
	// gallery
	c.add(polygon(f, [[-0.15, -0.62], [0.15, -0.62], [0.15, -0.645], [-0.15, -0.645]]), book::line(ink, w * 1.2));
	let rail = new_path();
	rail.append(poly(f, [[-0.15, -0.69], [0.15, -0.69]]));
	for k in 0..=10 { let x = -0.15 + k * 0.03; rail.append(poly(f, [[x, -0.645], [x, -0.69]])); }
	c.add(rail, book::hair(ink, w));
	// lantern
	let glass = polygon(f, [[-0.075, -0.645], [-0.075, -0.79], [0.075, -0.79], [0.075, -0.645]]);
	if o.lit ?? false { c.add(book::cover(glass, "lamp", 2.0)); } else { c.add(book::tint(glass, book::lamp_tint(), #{ gap: max(size * 0.01, 2.0) })); }
	let bars = new_path();
	for k in 0..4 {
		let x = -0.075 + k * 0.05;
		bars.append(poly(f, [[x, -0.645], [x + 0.05, -0.79]]));
		bars.append(poly(f, [[x + 0.05, -0.645], [x, -0.79]]));
	}
	c.add(bars, book::hair(ink, w * 0.7));
	c.add(glass, book::line(ink, w));
	// dome, ball and vane
	let dome = [[-0.095, -0.79]];
	for k in 0..=10 { let a = PI() + k * PI() / 10.0; dome.push([0.095 * a.cos(), -0.79 + 0.07 * a.sin()]); }
	c.add(book::solid(polygon(f, dome), ink, max(size * 0.004, 1.0)));
	c.add(new_circle(fp(f, 0.0, -0.875), size * 0.012), book::line(ink, w));
	c.add(poly(f, [[0.0, -0.887], [0.0, -1.0]]), book::line(ink, w));
	c.add(polygon(f, [[0.0, -0.975], [0.06, -0.965], [0.07, -0.98], [0.0, -0.99]]), book::line(ink, w * 0.8));
	#{ canvas: c, lantern: fp(f, 0.0, -0.72), outline: tower }
}

// ---- the bell buoy ----

// The bell buoy as it sits in the meadow: a round float, a cage of three
// legs, the bell inside and its four hammers, a ball on top, leaning
// `lean`. `size` tall. As a canvas.
fn bell_buoy(at, size, lean, ink) {
	let f = fig(at, size, false);
	let w = max(size * 0.008, 0.9);
	let c = new_canvas();
	let float = blob(f, [[-0.32, -0.04], [-0.3, -0.16], [-0.18, -0.24], [0.18, -0.24], [0.3, -0.16], [0.32, -0.04], [0.18, 0.04], [-0.18, 0.04]]);
	let cage = new_path();
	cage.append(poly(f, [[-0.2, -0.22], [-0.06, -0.86]]));
	cage.append(poly(f, [[0.2, -0.22], [0.06, -0.86]]));
	cage.append(poly(f, [[0.0, -0.24], [0.0, -0.86]]));
	cage.append(poly(f, [[-0.17, -0.36], [0.17, -0.36]]));
	cage.append(poly(f, [[-0.11, -0.62], [0.11, -0.62]]));
	cage.append(poly(f, [[-0.07, -0.86], [0.07, -0.86]]));
	let bell = blob(f, [[-0.1, -0.4], [-0.09, -0.5], [-0.05, -0.58], [0.05, -0.58], [0.09, -0.5], [0.1, -0.4]]);
	let ball = new_circle(fp(f, 0.0, -0.93), size * 0.06);
	let all = new_canvas();
	all.add(book::tint(float, book::brick_tint(), #{ gap: max(size * 0.03, 3.0) }));
	all.add(book::shading(float, max(size * 0.012, 1.8), 0.9, #{ lit: vec2(-size * 0.1, -size * 0.03) }), book::hair(ink, w * 0.6));
	all.add(float, book::line(ink, w * 1.3));
	all.add(stroke(f, [[-0.3, -0.12], [0.0, -0.09], [0.3, -0.12]]), book::hair(ink, w));
	all.add(cage, book::line(ink, w));
	all.add(book::tint(bell, book::rust_tint(), #{ gap: max(size * 0.02, 2.0) }));
	all.add(bell, book::line(ink, w * 1.1));
	all.add(book::shading(bell, max(size * 0.01, 1.4), 1.2, #{ lit: vec2(-size * 0.05, 0.0) }), book::hair(ink, w * 0.5));
	for s in [-1.0, 1.0] {
		all.add(poly(f, [[0.15 * s, -0.48], [0.11 * s, -0.42]]), book::line(ink, w));
		all.add(book::solid(new_circle(fp(f, 0.11 * s, -0.42), size * 0.012), ink, 1.0));
	}
	all.add(book::solid(ball, ink, max(size * 0.006, 1.0)));
	all.rotate_around(at, lean);
	c.add(all);
	c
}

// ---- telegraph poles ----

// A telegraph pole, its foot at `at`, `size` tall, with a bracket and a
// glass insulator for each of `wires` wires, at the heights in `heights`
// (fractions of its height, from the top), on alternate sides. Gives
// #{ canvas, holds }: where each wire is held, top first.
fn pole(at, size, heights, ink) {
	let c = new_canvas();
	let w = max(size * 0.004, 0.9);
	let top = at - vec2(0, size);
	let shaft = new_polyline([at + vec2(-size * 0.018, 0), top + vec2(-size * 0.012, 0), top + vec2(size * 0.012, 0), at + vec2(size * 0.018, 0)], #{ closed: true });
	c.add(book::shading(shaft, max(size * 0.006, 1.4), 1.5, #{}), book::hair(book::umber(), w * 0.6));
	c.add(shaft, book::line(ink, w * 1.2));
	let holds = [];
	for (hh, k) in heights {
		let y = top.y + size * hh;
		let side = if k % 2 == 0 { 1.0 } else { -1.0 };
		let x0 = at.x + side * size * 0.014;
		let x1 = at.x + side * size * 0.06;
		c.add(new_line(vec2(x0, y + size * 0.012), vec2(x1, y + size * 0.012)), book::line(ink, w));
		let cap = new_curve([vec2(x1 - size * 0.012, y + size * 0.012), vec2(x1 - size * 0.01, y - size * 0.006), vec2(x1, y - size * 0.012), vec2(x1 + size * 0.01, y - size * 0.006), vec2(x1 + size * 0.012, y + size * 0.012)]);
		c.add(book::tint(cap.copy().close(), "rgba(78, 128, 120, 0.6)", #{ gap: 3.0 }));
		c.add(cap, book::line(ink, w));
		holds.push(vec2(x1, y - size * 0.006));
	}
	#{ canvas: c, holds: holds }
}

// A wire sagging from `a` to `b`, `sag` at its middle. As points.
fn wire_points(a, b, sag) {
	let pts = [];
	for k in 0..=24 {
		let t = k / 24.0;
		pts.push(a + (b - a) * t + vec2(0, sag * 4.0 * t * (1.0 - t)));
	}
	pts
}

// ---- corn ----

// A stalk of corn, its foot at `at`, `size` tall, leaning `lean`: its
// stem, long leaves off it on alternate sides, an ear in its husk and a
// tassel at the top. As a canvas.
fn corn(at, size, lean, ink, seed) {
	let c = new_canvas();
	let w = max(size * 0.006, 0.8);
	let top = at + vec2(size * lean, -size);
	let mid = (at + top) / 2.0 + vec2(size * 0.02 * chance::either_way(seed, 0, 1), 0);
	let stem = new_curve([at, mid, top]);
	let _size = size;
	c.add(new_tube(stem.copy(), |t| _size * (0.022 - 0.014 * t), #{}), book::line(ink, w));
	let leaves = new_path();
	for k in 0..6 {
		let t = 0.15 + k * 0.13;
		let base = at + (top - at) * t;
		let side = if k % 2 == 0 { 1.0 } else { -1.0 };
		let reach = size * (0.32 - 0.03 * k) * (0.8 + 0.4 * chance::of(seed, k, 2));
		let tip = base + vec2(side * reach, -reach * 0.2 + reach * 0.5 * chance::of(seed, k, 3));
		let ctrl = base + vec2(side * reach * 0.45, -reach * 0.45);
		let blade = new_path().move_to(base).quad_to(ctrl, tip).quad_to(ctrl + vec2(0, reach * 0.12), base + vec2(0, size * 0.03));
		leaves.append(blade);
	}
	c.add(book::tint(leaves.copy(), book::grass_tint(), #{ gap: max(size * 0.012, 3.0) }));
	c.add(leaves, book::line(ink, w));
	// the ear
	let ear_at = at + (top - at) * 0.55 + vec2(size * 0.03, 0);
	let ear = new_ellipse(ear_at + vec2(size * 0.03, -size * 0.03), size * 0.03, size * 0.09, #{ angle: 0.35 });
	c.add(book::tint(ear.copy(), book::corn_tint(), #{ gap: 3.0 }));
	c.add(ear, book::line(ink, w));
	// tassel
	for k in 0..5 {
		let a = -PI() / 2.0 + (k - 2) * 0.35;
		c.add(new_curve([top, top + vec2(a.cos(), a.sin()) * size * 0.06, top + vec2(a.cos() * 1.5, a.sin() + 0.8) * size * 0.08]), book::hair(ink, w * 0.8));
	}
	c
}

// A tuft of corn seen from above: leaves out from its middle. As a path.
fn corn_above(at, r, seed) {
	let p = new_path();
	let n = 5 + (chance::of(seed, 0, 1) * 3.0).floor().to_int();
	for k in 0..n {
		let a = k * 2.0 * PI() / n + chance::either_way(seed, k, 2) * 0.4;
		let tip = at + vec2(a.cos(), a.sin()) * r * (0.7 + 0.5 * chance::of(seed, k, 3));
		let bend = at + vec2((a + 0.4).cos(), (a + 0.4).sin()) * r * 0.5;
		p.append(new_path().move_to(at).quad_to(bend, tip));
	}
	p
}

// A shark's fin, its foot at `at`, `size` tall, cutting toward +x unless
// flipped. As a closed path.
fn fin(at, size, flip) {
	let f = fig(at, size, flip);
	blob(f, [[-0.5, 0.0], [-0.3, -0.3], [-0.12, -0.66], [0.05, -1.0], [0.08, -0.92], [0.06, -0.6], [0.14, -0.28], [0.34, 0.0]])
}

// ---- boats ----

// A rowing boat, side on, its keel at `at`, `size` long: clinker planks,
// a thwart, an oar shipped. As a canvas.
fn dory(at, size, flip, ink) {
	let f = fig(at, size, flip);
	let w = max(size * 0.01, 0.9);
	let c = new_canvas();
	let hull = blob(f, [[0.52, -0.3], [0.3, -0.21], [0.0, -0.19], [-0.3, -0.2], [-0.5, -0.24], [-0.46, -0.06], [-0.2, 0.0], [0.2, -0.02], [0.42, -0.12]]);
	c.add(book::tint(hull, book::sea_tint(), #{ gap: max(size * 0.03, 3.0) }));
	c.add(book::shading(hull, max(size * 0.014, 1.8), 0.4, #{ lit: vec2(0, -size * 0.06) }), book::hair(ink, w * 0.6));
	c.add(hull, book::line(ink, w * 1.2));
	c.add(stroke(f, [[0.48, -0.24], [0.2, -0.15], [-0.2, -0.14], [-0.47, -0.17]]), book::hair(ink, w));
	c.add(stroke(f, [[0.44, -0.17], [0.2, -0.09], [-0.2, -0.08], [-0.46, -0.11]]), book::hair(ink, w));
	c.add(poly(f, [[0.1, -0.2], [-0.4, -0.34]]), book::line(ink, w));
	c.add(new_ellipse(fp(f, -0.43, -0.35), size * 0.05, size * 0.014, #{ angle: 0.27 * f.fx }), book::line(ink, w));
	c
}
