// What Lives in the Walls: its spiders and scorpions, stones and silk. Its
// hands and inks are Tell the Bees', which are Event 22's.
// import "lib/in_the_walls" as walls;
import "lib/tell_the_bees" as bees;
import "lib/one_too_many" as otm;

// What a scorpion shines under a moon: the teal of Event 22's eyes.
export const SHINE = "#46cdbb";

// `path`'s lines as silk, pale, `wide` across: flooded, as light ink on the
// dark must be.
fn silk(path, wide, colour) {
	let out = new_path();
	for sub in path.subpaths() {
		if sub.length() < 1.0 { continue; }
		out.append(new_tube(sub, |t| wide, #{ caps: "round" }));
	}
	out.flood(#{ color: colour }, #{ fill_rule: "nonzero" })
}

// ---- a spider ----

// Its legs and its body, `size` about across its feet, heading `angle` (0 up).
fn spider_parts(at, size, angle) {
	let v = |x, y| at + vec2(x, y).rotated(angle) * size;
	let legs = new_path();
	for side in [-1.0, 1.0] {
		for l in [[-0.17, 0.20, -0.34, 0.24, -0.62], [-0.13, 0.27, -0.24, 0.47, -0.32], [-0.09, 0.27, -0.03, 0.48, 0.15], [-0.05, 0.20, 0.12, 0.34, 0.50]] {
			legs.append(new_curve([v.call(side * 0.05, l[0]), v.call(side * l[1], l[2]), v.call(side * l[3], l[4])]));
		}
		legs.append(new_curve([v.call(side * 0.04, -0.22), v.call(side * 0.08, -0.31), v.call(side * 0.05, -0.36)]));
	}
	let body = new_ellipse(vec2(0.0, 0.0), size * 0.17, size * 0.215).rotated(vec2(0.0, 0.0), angle).translated(v.call(0.0, 0.14));
	body.append(new_ellipse(vec2(0.0, 0.0), size * 0.095, size * 0.115).rotated(vec2(0.0, 0.0), angle).translated(v.call(0.0, -0.13)));
	let mark = new_polyline([v.call(-0.07, 0.04), v.call(0.07, 0.04), v.call(0.015, 0.14), v.call(0.07, 0.25), v.call(-0.07, 0.25), v.call(-0.015, 0.14)], #{ closed: true });
	#{ legs: legs, body: body, mark: mark }
}
// One drawn in `ink`, the mark on her back red if she's `marked`; pale, for
// the dark, if `ink` is ().
fn spider(at, size, angle, ink, marked) {
	let parts = spider_parts(at, size, angle);
	let out = new_canvas();
	if ink == () {
		ink = "#cfc29a";
		out.add(silk(parts.legs, size * 0.034, ink));
	} else { out.add(parts.legs, bees::line(ink, (size * 0.026).max(1.0))); }
	out.add(parts.body.flood(#{ color: ink }, #{ fill_rule: "nonzero" }));
	if marked { out.add(parts.mark.flood(#{ color: "#c8301f" })); }
	out
}

// ---- a scorpion ----

// One from above, its tail's root at `at` and its tail going off at `way`
// (0 up the page) in `joints` joints each `joint` long, each turned `curl`
// from the last; its body, `size` from there to its brow, the other way.
// #{ body, legs, sting, bands, tip }: closed shapes, but for legs and bands.
fn scorpion_parts(at, way, size, joints, joint, curl) {
	let p = |x, back| at + vec2(x * size, back * size).rotated(way);
	let body = new_path();
	let legs = new_path();
	let bands = new_path();
	body.append(new_tube([p.call(0.0, -0.04), p.call(0.0, 0.18), p.call(0.0, 0.42), p.call(0.0, 0.62), p.call(0.0, 0.84)], [size * 0.18, size * 0.32, size * 0.38, size * 0.34, size * 0.22], #{ caps: "round" }));
	for n in 0..5 {
		let back = 0.10 + n * 0.115;
		let wide = 0.13 + 0.05 * (n * 0.7).sin();
		bands.append(new_curve([p.call(-wide, back - 0.015), p.call(0.0, back + 0.02), p.call(wide, back - 0.015)]));
	}
	for side in [-1.0, 1.0] {
		for l in [[0.38, 0.40, 0.20, 0.52, 0.02], [0.46, 0.46, 0.40, 0.64, 0.28], [0.54, 0.46, 0.60, 0.64, 0.60], [0.62, 0.38, 0.78, 0.52, 0.90]] {
			legs.append(new_curve([p.call(side * 0.13, l[0]), p.call(side * l[1], l[2]), p.call(side * l[3], l[4])]));
		}
		// Its arm, and the claw at the end.
		body.append(new_tube([p.call(side * 0.10, 0.78), p.call(side * 0.32, 0.92), p.call(side * 0.36, 1.10)], [size * 0.07, size * 0.09, size * 0.08], #{ caps: "round" }));
		body.append(new_curve([p.call(side * 0.30, 1.08), p.call(side * 0.44, 1.10), p.call(side * 0.47, 1.26), p.call(side * 0.38, 1.52), p.call(side * 0.38, 1.32), p.call(side * 0.33, 1.32), p.call(side * 0.25, 1.48), p.call(side * 0.24, 1.22)], #{ closed: true }));
	}
	let from = at;
	let turn = way;
	for n in 0..joints {
		let to = from + vec2(0.0, -joint).rotated(turn);
		let along = (to - from).normalized();
		let wide = size * (0.165 - 0.05 * n / joints);
		// Two beads' width at each end and a waist between it and the next.
		body.append(new_tube([from + along * (joint * 0.12), from + along * (joint * 0.5), from + along * (joint * 0.88)], [wide * 0.74, wide, wide * 0.80]));
		from = to;
		turn += curl;
	}
	let q = |x, y| from + vec2(x, y).rotated(turn) * size;
	let sting = new_curve([q.call(0.0, 0.0), q.call(0.085, -0.10), q.call(0.055, -0.20), q.call(-0.09, -0.36), q.call(-0.015, -0.21), q.call(-0.075, -0.10)], #{ closed: true });
	#{ body: body, legs: legs, sting: sting, bands: bands, tip: q.call(-0.09, -0.36) }
}
// One drawn in `ink`, filled `fill`, `lit` if it's in the dark.
fn scorpion(parts, ink, fill, lit) {
	let out = new_canvas();
	if lit { out.add(silk(parts.legs, 3.4, fill)); } else { out.add(parts.legs, bees::line(ink, 2.6)); }
	out.add(parts.body.flood(#{ color: fill }, #{ fill_rule: "nonzero" }));
	out.add(parts.sting.flood(#{ color: "#c8301f" }));
	out.add(parts.bands, bees::line(if lit { "#0a1024" } else { "#d9c493" }, 1.6));
	out
}

// ---- stones ----

// A rough stone filling the box from `low` to `high`, less a crack.
fn stone(low, high, fill) {
	let r = |much| random_range(-much, much);
	let c = 15.0;
	let shape = new_curve([
		vec2(low.x + c + r(6.0), low.y + 4.0 + r(3.0)), vec2((low.x + high.x) / 2.0, low.y + 3.0 + r(4.0)), vec2(high.x - c + r(6.0), low.y + 4.0 + r(3.0)),
		vec2(high.x - 4.0, low.y + c + r(5.0)), vec2(high.x - 4.0 + r(2.0), high.y - c + r(5.0)),
		vec2(high.x - c + r(6.0), high.y - 4.0 + r(2.0)), vec2((low.x + high.x) / 2.0, high.y - 3.0 + r(4.0)), vec2(low.x + c + r(6.0), high.y - 4.0 + r(2.0)),
		vec2(low.x + 4.0, high.y - c + r(5.0)), vec2(low.x + 4.0 + r(2.0), low.y + c + r(5.0)),
	], #{ closed: true });
	let out = new_canvas();
	out.add(shape.flood(#{ color: fill }, #{ texture: "wash", ragged: 1.5 }));
	out.add(shape, bees::line(bees::INK, 2.4));
	// Its under side, in shadow.
	let shade = new_path();
	let x = low.x + 16.0;
	while x < high.x - 14.0 {
		shade.append(new_line(vec2(x, high.y - 7.0), vec2(x + 7.0, high.y - 14.0 - random_range(0.0, 8.0))));
		x += random_range(6.0, 13.0);
	}
	out.add(shade, bees::line("rgba(11, 20, 51, 0.65)", 1.2));
	out
}
// Four stones one on another, `size` tall, as marks a place on the map.
fn cairn(at, size) {
	let out = new_canvas();
	for s in [[0.0, 0.46, 0.13, 0.12], [0.04, 0.35, 0.36, 0.12], [-0.03, 0.25, 0.58, 0.11], [0.02, 0.14, 0.78, 0.09]] {
		let one = new_ellipse(at + vec2(s[0], -s[2]) * size, s[1] * size, s[3] * size).rotated(at + vec2(s[0], -s[2]) * size, random_range(-0.09, 0.09));
		out.add(one.flood(#{ color: "rgba(196, 150, 86, 0.65)" }, #{ texture: "wash" }));
		out.add(one, bees::line(bees::INK, 2.1));
	}
	out
}

// ---- a web ----

// Where a web's thread crosses its m-th spoke, counting on round it from the
// top one: `hub`, how many spokes, how far out it starts and how much
// further each turn is.
fn crossing(hub, spokes, first, turn, m) {
	let k = m % spokes;
	let a = -PI() / 2.0 + 2.0 * PI() * (k + if k == 0 { 0.0 } else { (otm::hashed(k * 31 + 7) - 0.5) * 0.36 }) / spokes;
	let far = (first + turn * m / spokes) * (1.0 + 0.10 * (otm::hashed(k * 17 + 3) - 0.5)) + if m < spokes { 0.0 } else { (otm::hashed(m * 13 + 5) - 0.5) * turn * 0.16 };
	hub + vec2(a.cos(), a.sin()) * far
}
// A thread from `a` to `b`, hanging toward `hub`.
fn hung(a, b, hub, sag) {
	let mid = (a + b) / 2.0;
	new_path().move_to(a).quad_to(mid + (hub - mid).normalized() * ((b - a).length() * sag), b)
}
