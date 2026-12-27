// The Moon's Own Mouth: what its pages have in them that The Moon's Own
// Country hadn't, sketched the same way in the same inks (lib/
// moons_own_country): bone, claws, horns, teeth, hands with the wrong number
// of fingers.
// import "lib/moons_own_mouth" as mouth;
import "lib/moons_own_country" as moon;

export const BONE = "#f1e2bd";
export const HIDE = "#8d4a43";
export const FLESH = "#a5563f";
const INK = "#161a33";
const NIGHT = "#0a1420";

// Places in something `k` big about `at`, turned `turn`.
fn about(at, k, turn) { |x, y| at + vec2(x, y).rotated(turn) * k }
fn closed(points) { new_curve(points, #{ closed: true }) }
// A row of positions along a curve through `points`.
fn along(points, n) { new_curve(points).points_along(n).map(|q| q.position) }

// A tooth on a gum from `a` to `b`, ending at `tip`.
fn tooth(a, b, tip, colour) { clean_tooth(a, b, tip, colour).add(rooted(a, b, tip)) }
fn rooted(a, b, tip) {
	let out = new_canvas(); let wide = (b - a).length();
	for t in [0.22, 0.40, 0.62, 0.80] { let from = a + (b - a) * t; out.add(moon::hair([from, from + (tip - from) * (0.12 + 0.16 * random())], global::INK, (wide * 0.05).max(1.8))); }
	out
}
// One with room on it.
fn clean_tooth(a, b, tip, colour) {
	let out = new_canvas();
	let mid = (a + b) * 0.5;
	let bow = |from| from + (tip - from) * 0.5 + (from - mid) * 0.42;
	let edge = along([a, bow.call(a), tip], 12) + along([tip, bow.call(b), b], 12);
	let whole = new_polyline(edge, #{ closed: true });
	let wide = (b - a).length();
	out.add(whole.flood(#{ color: colour }, #{ ragged: 1.2 }));
	out.add(moon::shade(whole, (a - b) * 0.26, (wide * 0.085).max(3.6), (tip - mid).angle() + 1.2, moon::CLAY));
	out.add(moon::sketch(new_polyline(edge), global::INK, (wide * 0.055).min(4.0).max(2.0)));
	out
}

// A horn along `spine` from its root, `wide` there, ringed all the way up.
fn horn(spine, wide, colour) {
	let out = new_canvas();
	let line = new_curve(spine);
	let thick = |t| wide * (1.0 - t) ** 0.75 + 1.5;
	let band = new_tube(line, |t| wide * (1.0 - t) ** 0.75 + 1.5, #{ caps: "round" });
	out.add(band.flood(#{ color: colour }, #{ ragged: 1.5 }));
	out.add(moon::coloured(band, colour));
	let n = (line.length() / (wide * 0.30).max(7.0)).to_int().max(6);
	for (q, i) in line.points_along(n) {
		if i < 1 || i > n - 3 { continue; }
		let w = thick.call(i / (n - 1.0)); let up = vec2(0.0, 1.0).rotated(q.angle); let on = vec2(1.0, 0.0).rotated(q.angle);
		out.add(moon::sketch(new_curve([q.position - up * w * 0.5, q.position + on * w * 0.16, q.position + up * w * 0.5]), global::INK, (w * 0.055).max(1.5)));
	}
	out.add(moon::shade(band, vec2(-wide * 0.24, -wide * 0.20), 5.0, 0.7, global::INK));
	out.add(moon::sketch(band, global::INK, (wide * 0.075).min(4.6).max(2.4)));
	out
}

// A horned skull `k` high, face on, its eyes lit: `horns` one of "tall" and
// "ram". Dead a long while, and looking.
fn skull(at, k, turn, horns, glow) {
	let out = new_canvas();
	let p = about(at, k, turn);
	let bone = "#e3cfa2";
	let both = |half| { let all = half.map(|q| p.call(q[0], q[1])); for i in 0..half.len() { let q = half[half.len() - 1 - i]; if q[0] != 0.0 { all.push(p.call(-q[0], q[1])); } } all };
	let line = |list, side| new_curve(list.map(|q| p.call(q[0] * side, q[1])));
	for side in [-1.0, 1.0] {
		let spine = if horns == "ram" { [[0.17, -0.34], [0.36, -0.56], [0.62, -0.60], [0.80, -0.40], [0.78, -0.12], [0.60, 0.02], [0.46, -0.10], [0.54, -0.24]] } else { [[0.16, -0.36], [0.30, -0.58], [0.52, -0.72], [0.62, -0.94], [0.50, -1.16]] };
		out.add(horn(spine.map(|q| p.call(q[0] * side, q[1])), k * 0.17, "#6a4236"));
		// An ear, torn.
		let ear = closed([[0.27, -0.20], [0.46, -0.20], [0.62, -0.06], [0.44, -0.04], [0.28, -0.08]].map(|q| p.call(q[0] * side, q[1])));
		out.add(moon::coloured(ear, global::HIDE)); out.add(moon::sketch(ear, global::INK, k * 0.011));
	}
	// Its jaw, hung open, and what's behind the teeth.
	let gape = closed(both.call([[0.0, 0.40], [0.13, 0.40], [0.15, 0.56], [0.10, 0.74], [0.0, 0.78]]));
	out.add(gape.flood(#{ color: global::NIGHT }));
	out.add(moon::scrub(line.call([[0.0, 0.50], [0.015, 0.62], [0.0, 0.74]], 1.0), moon::RED, k * 0.03));
	let jaw = closed(both.call([[0.0, 0.70], [0.08, 0.66], [0.13, 0.46], [0.19, 0.40], [0.19, 0.62], [0.12, 0.80], [0.0, 0.85]]));
	out.add(jaw.flood(#{ color: bone })); out.add(moon::shade(jaw, vec2(-k * 0.05, -k * 0.04).rotated(turn), 5.0, 0.8, global::INK)); out.add(moon::sketch(jaw, global::INK, k * 0.014));
	for i in 0..5 { let x = -0.076 + 0.038 * i; out.add(tooth(p.call(x - 0.017, 0.705), p.call(x + 0.017, 0.705), p.call(x, 0.62 - 0.03 * (i % 2)), global::BONE)); }
	let head = closed(both.call([[0.0, -0.45], [0.17, -0.42], [0.29, -0.26], [0.27, -0.12], [0.31, 0.0], [0.24, 0.10], [0.16, 0.20], [0.145, 0.36], [0.11, 0.47], [0.0, 0.49]]));
	out.add(head.flood(#{ color: bone }, #{ ragged: 2.0 }));
	out.add(line.call([[0.20, 0.06], [0.12, 0.20], [0.09, 0.40]], 1.0), moon::wash(moon::CLAY, k * 0.055));
	out.add(line.call([[0.20, 0.06], [0.13, 0.20], [0.10, 0.40]], -1.0), moon::wash(moon::SAND, k * 0.05));
	out.add(line.call([[0.0, -0.38], [0.14, -0.33], [0.24, -0.22]], 1.0), moon::wash(moon::PLUM, k * 0.05));
	out.add(moon::shade(head, vec2(-k * 0.12, -k * 0.05).rotated(turn), k * 0.020, 0.9 + turn, global::INK));
	out.add(moon::shade(head, vec2(-k * 0.05, -k * 0.03).rotated(turn), k * 0.018, 2.3 + turn, global::INK));
	for side in [-1.0, 1.0] {
		let q = |x, y| p.call(x * side, y);
		let socket = closed([q.call(0.055, -0.07), q.call(0.12, -0.17), q.call(0.22, -0.16), q.call(0.245, -0.06), q.call(0.17, 0.02), q.call(0.09, 0.0)]);
		out.add(socket.flood(#{ color: global::NIGHT }, #{ ragged: 1.5 }));
		out.add(moon::scrub(socket, global::NIGHT, k * 0.022));
		out.add(new_circle(q.call(0.155, -0.075), k * 0.055).flood(#{ color: glow }, #{ soft: k * 0.03 }));
		out.add(new_circle(q.call(0.155, -0.075), k * 0.034).flood(#{ color: "#fbeeb8" }));
		out.add(new_tube([q.call(0.128, -0.075), q.call(0.155, -0.075), q.call(0.182, -0.075)], [1.0, k * 0.017, 1.0]).flood(#{ color: global::NIGHT }));
		out.add(moon::scrub(line.call([[0.03, -0.12], [0.12, -0.215], [0.25, -0.19]], side), global::INK, k * 0.026));
		let nose = closed([q.call(0.012, 0.24), q.call(0.045, 0.27), q.call(0.050, 0.36), q.call(0.018, 0.38)]);
		out.add(nose.flood(#{ color: global::NIGHT })); out.add(moon::sketch(nose, global::INK, k * 0.01));
		for l in [[[0.26, -0.02], [0.18, 0.08], [0.13, 0.22]], [[0.055, 0.04], [0.06, 0.13], [0.045, 0.22]], [[0.10, 0.06], [0.095, 0.16], [0.10, 0.28]]] { out.add(moon::sketch(line.call(l, side), global::INK, k * 0.010)); }
		for i in 0..3 { let x = 0.022 + 0.040 * i; out.add(tooth(q.call(x - 0.018, 0.465), q.call(x + 0.018, 0.465), q.call(x + 0.004, if i == 2 { 0.64 } else { 0.54 }), global::BONE)); }
	}
	// Cracks, from where something got out.
	for l in [[[0.01, -0.44], [-0.03, -0.35], [0.02, -0.28], [-0.02, -0.19]], [[-0.03, -0.35], [-0.09, -0.31], [-0.11, -0.25]], [[0.02, -0.28], [0.07, -0.25]]] { out.add(moon::sketch(new_polyline(l.map(|q| p.call(q[0], q[1]))), global::INK, k * 0.011)); }
	out.add(moon::sketch(head, global::INK, k * 0.017));
	out
}

// A finger through `points` from its root, as thick as `wide` says, a claw
// on the end of it.
fn finger(points, wide, colour, claw) {
	let out = new_canvas();
	let line = new_curve(points);
	let band = new_tube(line, wide, #{ caps: "round" });
	let w = wide[0];
	let end = line.point_at(line.length());
	let on = vec2(1.0, 0.0).rotated(end.angle); let last = wide[wide.len() - 1];
	let nail = new_tube([end.position - on * last * 0.4, end.position + on * claw * 0.45 + vec2(0.0, 1.0).rotated(end.angle) * claw * 0.06, end.position + on * claw], [last * 0.95, last * 0.62, 0.8], #{ caps: "round" });
	out.add(nail.flood(#{ color: "#2a2233" })); out.add(moon::sketch(nail, global::INK, (w * 0.06).max(1.8)));
	out.add(band.flood(#{ color: colour }, #{ ragged: 1.0 }));
	out.add(moon::coloured(band, colour));
	out.add(moon::shade(band, vec2(-w * 0.30, -w * 0.14), (w * 0.12).max(4.0), 0.6, global::INK));
	for i in 1..points.len() - 1 {
		let k = line.point_at(line.length() * i / (points.len() - 1.0)); let ww = wide[i.min(wide.len() - 1)];
		let up = vec2(0.0, 1.0).rotated(k.angle); let to = vec2(1.0, 0.0).rotated(k.angle);
		for j in -1..=1 { let c = k.position + to * j * ww * 0.17; out.add(moon::sketch(new_curve([c - up * ww * 0.36, c + to * ww * 0.10, c + up * ww * 0.34]), global::INK, (ww * 0.05).max(1.3))); }
	}
	out.add(moon::sketch(band, global::INK, (w * 0.09).min(5.0).max(2.4)));
	out
}

// A long finger, nothing on its bones: straight between the joints it's
// given, and those all knuckle.
fn bony(joints, w, colour, claw) {
	let out = new_canvas();
	let n = joints.len();
	let last = joints[n - 1]; let on = (last - joints[n - 2]).normalized(); let side = vec2(-on.y, on.x);
	let nail = new_tube([last - on * w * 0.2, last + on * claw * 0.5 + side * claw * 0.10, last + on * claw], [w * 0.62, w * 0.42, 0.8], #{ caps: "round" });
	out.add(nail.flood(#{ color: global::BONE })); out.add(moon::shade(nail, vec2(-w * 0.16, 0.0), 5.0, 0.9, moon::CLAY)); out.add(moon::sketch(nail, global::INK, 3.4));
	for i in 0..n - 1 {
		let a = joints[i]; let b = joints[i + 1]; let k = 1.0 - 0.16 * i; let d = b - a; let up = vec2(-d.y, d.x).normalized();
		let bone = new_tube([a, a + d * 0.22, a + d * 0.5, a + d * 0.80, b], [w * k, w * 0.66 * k, w * 0.52 * k, w * 0.62 * k, w * 0.80 * k], #{ caps: "round" });
		out.add(bone.flood(#{ color: colour })); out.add(moon::coloured(bone, colour));
		out.add(moon::shade(bone, vec2(-w * 0.20, -w * 0.10), 6.0, 0.6, global::INK));
		out.add(moon::scrub(new_line(a + d * 0.16 + up * w * 0.10, a + d * 0.82 + up * w * 0.08), global::INK, w * 0.07));
		out.add(moon::scrub(new_line(a + d * 0.2 - up * w * 0.12, a + d * 0.76 - up * w * 0.10), "#d98a6a", w * 0.055));
		for s in [-1.0, 1.0] { out.add(moon::sketch(new_curve([a + up * s * w * 0.46 * k, a + d * 0.24 + up * s * w * 0.32 * k, a + d * 0.5 + up * s * w * 0.26 * k, a + d * 0.8 + up * s * w * 0.31 * k, b + up * s * w * 0.40 * k]), global::INK, 4.2)); }
	}
	for i in 1..n - 1 {
		let c = joints[i]; let k = 1.0 - 0.16 * i; let r = w * 0.49 * k;
		let knob = closed([c + vec2(-r, r * 0.1), c + vec2(-r * 0.5, -r * 0.95), c + vec2(r * 0.6, -r * 0.85), c + vec2(r, r * 0.2), c + vec2(r * 0.3, r), c + vec2(-r * 0.7, r * 0.75)]);
		out.add(knob.flood(#{ color: colour })); out.add(moon::coloured(knob, colour)); out.add(moon::shade(knob, vec2(-r * 0.4, -r * 0.3), 5.0, 0.8, global::INK));
		out.add(moon::sketch(knob, global::INK, 4.2));
		for q in [0.62, 0.34] { let o = []; for j in 0..=6 { let a = 2.6 + j * 0.45; o.push(c + vec2(a.cos(), a.sin()) * r * q); } out.add(moon::sketch(new_curve(o), global::INK, 2.6)); }
	}
	out
}

// A hand held up on its wrist at `at`, with `n` fingers, `reach` long,
// fanned `spread` either side of up, turned `turn`.
fn hand(at, n, reach, spread, turn, colour) {
	let out = new_canvas();
	let w = if n > 6 { reach * 0.105 } else { reach * 0.155 };
	let heart = at + vec2(0.0, -reach * 0.26).rotated(turn);
	let order = []; for i in 0..n { if i % 2 == 0 { order.push(i); } } for i in 0..n { if i % 2 == 1 { order.push(i); } }
	for i in order {
		let t = if n == 1 { 0.0 } else { i * 2.0 / (n - 1.0) - 1.0 };
		let a = -PI() / 2.0 + turn + t * spread;
		let d = vec2(a.cos(), a.sin()); let s = vec2(-d.y, d.x) * (if t < 0.0 { -1.0 } else { 1.0 });
		let l = reach * random_range(0.92, 1.05) * if n > 6 { 0.92 } else { 1.0 };
		out.add(finger([heart + d * reach * 0.16, heart + d * l * 0.46 + s * l * 0.07, heart + d * l * 0.78 + s * l * 0.03, heart + d * l * 0.98 - s * l * 0.04], [w * 1.12, w * 0.94, w * 0.78, w * 0.56], colour, reach * 0.17));
	}
	let palm = closed([[-0.15, 0.06], [-0.23, -0.18], [-0.24, -0.40], [0.0, -0.50], [0.24, -0.40], [0.23, -0.18], [0.15, 0.06]].map(|q| at + vec2(q[0], q[1]).rotated(turn) * reach));
	out.add(palm.flood(#{ color: colour })); out.add(moon::coloured(palm, colour));
	out.add(moon::shade(palm, vec2(-reach * 0.10, -reach * 0.05), 6.0, 0.7, global::INK));
	for l in [[[-0.18, -0.30], [-0.02, -0.24], [0.16, -0.32]], [[-0.14, -0.12], [0.02, -0.18], [0.10, -0.32]], [[-0.04, 0.0], [0.05, -0.14], [0.06, -0.26]]] { out.add(moon::sketch(new_curve(l.map(|q| at + vec2(q[0], q[1]).rotated(turn) * reach)), global::INK, reach * 0.012)); }
	out.add(moon::sketch(palm, global::INK, reach * 0.022));
	out
}

// A figure for keeping something in, or letting it out: a star of `n`
// points joined every `step`, ringed, found in pencil and gone over in red.
fn seal(at, r, n, step, turn) {
	let out = new_canvas();
	let ring = |k| { let o = []; let a = random() * 6.0; for j in 0..=26 { let b = a + j * 0.2475; o.push(at + vec2(b.cos(), b.sin()) * r * k); } new_curve(o) };
	let point = |i| { let a = turn + i * 2.0 * PI() / n; at + vec2(a.cos(), a.sin()) * r };
	for i in 0..n { let a = point.call(i); let b = point.call(i + step); let over = (b - a) * 0.05; out.add(moon::pencil(new_line(a - over * 1.6, b + over * 1.6))); out.add(moon::sketch(new_line(a - over * 0.4, b + over * 0.4), moon::RED, 2.6)); }
	for k in [1.0, 1.10] { out.add(moon::pencil(ring.call(k))); out.add(moon::sketch(ring.call(k), moon::RED, 2.8)); }
	for i in 0..n * 5 { let a = turn + i * 2.0 * PI() / (n * 5.0); let d = vec2(a.cos(), a.sin()); if i % 5 != 0 { out.add(moon::sketch(new_line(at + d * r * 1.025, at + d * r * (1.05 + 0.03 * (i % 2))), global::INK, 2.0)); } else { out.add(new_circle(at + d * r * 1.05, r * 0.020).flood(#{ color: moon::RED })); } }
	out
}

// A tower hung by its root at `at`, its windows from there lit as `lit`
// says, and its dome under it.
fn hung_tower(at, h, r, wall, roof, lit) {
	let out = new_canvas();
	let w = r * 0.78; let c = vec2(at.x, at.y + h);
	let body = new_polyline([vec2(at.x - w * 1.1, at.y), vec2(at.x - w, c.y), vec2(at.x + w, c.y), vec2(at.x + w * 1.1, at.y)], #{ closed: true });
	out.add(body.flood(#{ color: wall })); out.add(moon::coloured(body, wall));
	out.add(moon::scrub(new_line(vec2(at.x + w * 0.80, at.y + 6.0), vec2(at.x + w * 0.76, c.y - 4.0)), global::INK, r * 0.10));
	for x in [-1.04, 1.04] { out.add(moon::sketch(new_curve([vec2(at.x + w * x * 1.06, at.y - 8.0), vec2(at.x + w * x * 1.03, at.y + h * 0.5), vec2(at.x + w * x, c.y)]), global::INK, 2.8)); }
	let dome = [[-0.80, -0.02], [-1.02, 0.45], [-0.86, 0.95], [-0.36, 1.40], [0.0, 2.2], [0.36, 1.40], [0.86, 0.95], [1.02, 0.45], [0.80, -0.02]].map(|q| c + vec2(q[0], q[1]) * r);
	let cap = new_polyline(along(dome, 36), #{ closed: true });
	out.add(cap.flood(#{ color: roof })); out.add(moon::coloured(cap, roof));
	out.add(moon::scrub(new_curve([c + vec2(0.30, 0.05) * r, c + vec2(0.66, 0.5) * r, c + vec2(0.42, 1.0) * r, c + vec2(0.08, 1.6) * r]), global::INK, r * 0.15));
	out.add(moon::sketch(new_curve(dome), global::INK, 3.2));
	for y in [-0.02, -0.20] { out.add(moon::sketch(new_curve([c + vec2(-0.94, y) * r, c + vec2(0.0, y - 0.06) * r, c + vec2(0.94, y) * r]), global::INK, 2.8)); }
	out.add(moon::sketch(new_curve([c + vec2(-0.26, 2.62) * r, c + vec2(-0.16, 2.26) * r, c + vec2(0.16, 2.26) * r, c + vec2(0.26, 2.62) * r]), global::INK, 2.4));
	for (on, i) in lit {
		let o = vec2(at.x - r * 0.06, at.y + 104.0 + (h - 104.0) * (0.07 + 0.195 * i));
		let arch = new_polyline([vec2(-0.24, -0.38), vec2(-0.24, 0.10), vec2(0.0, 0.42), vec2(0.24, 0.10), vec2(0.24, -0.38)].map(|q| o + q * r), #{ closed: true });
		if on { out.add(new_circle(o, r * 0.62).flood(#{ color: "rgba(246, 198, 79, 0.6)" }, #{ soft: r * 0.34 })); }
		out.add(arch.flood(#{ color: if on { "#ffd75e" } else { global::NIGHT } }));
		out.add(moon::sketch(arch, global::INK, 2.0));
	}
	out
}
// What somebody's shadow has turned into, let out along the ground from
// their feet at `at`, `long` of it.
fn crawling(at, long, way) {
	let out = new_canvas();
	let p = |x, y| at + vec2(x * way, y) * long;
	let whole = closed([p.call(0.0, 0.0), p.call(0.30, 0.035), p.call(0.50, 0.03), p.call(0.66, -0.02), p.call(0.78, 0.0), p.call(0.92, -0.05), p.call(1.02, -0.02), p.call(0.88, 0.03), p.call(0.84, 0.06), p.call(0.92, 0.10), p.call(1.03, 0.10), p.call(0.90, 0.145), p.call(0.76, 0.11), p.call(0.64, 0.13), p.call(0.48, 0.10), p.call(0.28, 0.09), p.call(0.02, 0.03)]);
	out.add(moon::coloured(whole, moon::PLUM)); out.add(moon::sketch(whole, global::INK, 2.4));
	for d in [[0.40, 0.03, 0.46, -0.07, 0.56, -0.09], [0.38, 0.09, 0.44, 0.19, 0.55, 0.20]] { out.add(moon::hair([p.call(d[0], d[1]), p.call(d[2], d[3]), p.call(d[4], d[5])], global::INK, 9.0)); }
	for y in [0.03, 0.085] { out.add(new_circle(p.call(0.775, y), long * 0.011).flood(#{ color: moon::PALE })); }
	out
}
