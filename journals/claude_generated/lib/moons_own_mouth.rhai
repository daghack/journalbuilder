// The Moon's Own Mouth: what's on its pages, as somebody who'd sat in front
// of them drew them (lib/moons_own_mouth_life is how): walkers and sitters,
// the towers, ropes, gums, scraps with letters on them. Most are studies:
// #{ c, s }, the drawing and its outline.
// import "lib/moons_own_mouth" as mouth;
import "lib/moons_own_mouth_life" as life;
import "lib/one_too_many" as otm;

// Thinned inks: the pen's own, near enough, and three out of bottles.
export const SKIN = "88, 66, 48";
export const HIDE = "78, 58, 44";
export const PLAIN = "78, 58, 44";
export const RED_INK = "140, 26, 16";
export const TEAL_INK = "24, 92, 88";
export const OCHRE_INK = "184, 120, 24";
// And an ink.
export const RED = "#8c1a10";

// ---- hands to write in ----

// The one the book's kept in, its pen running dry and dipped again.
fn quill(ink, size) { new_brush_style(ink, "Rough Ink", #{ brush_size: size, max_pressure: 0.62, pressure_profile: "taper", pressure_wander: 0.2, pool: 0.5, pool_depth: 0.4, ink_load: 0.42, redip_every: 34 }) }
fn script(size, ink, thick) {
	let glyphs = glyphset("nivelia"); glyphs.space_width = 0.42;
	let out = otm::hand(glyphs, size, quill(ink, size * thick), 1.02, 0.0);
	out.style.baseline_wander = size * 0.10; out
}
fn account(size) { script(size, "#20130d", 0.037) }
// Later, and worse.
fn red_hand(size) { script(size, global::RED, 0.040) }
fn small(size) { script(size, "rgba(58, 34, 20, 0.88)", 0.034) }
// `text` small in a margin at `at`, turned `turn`.
fn jotted(text, at, width, size, turn) { write_block(text, at, width, small(size)).canvas.rotated(at, turn) }
// Taken back.
fn struck(from, to) { let out = new_canvas(); for i in 0..3 { let m = (from + to) * 0.5 + vec2(life::off(6.0), life::off(6.0)); out.add(new_curve([from + vec2(life::off(8.0), life::off(5.0)), m, to + vec2(life::off(8.0), life::off(5.0))]), life::nib("#20130d", 1.5)); } out }

// One letter about `at`, `size` high, pressed hard.
fn cut(ch, at, size, ink) {
	let out = new_canvas(); let h = otm::hand(otm::capitals(), size, new_brush_style(ink, "Rough Ink", #{ brush_size: size * 0.042, min_pressure: 0.52, max_pressure: 0.72, pressure_wander: 0.12 }), 1.0, 0.0);
	h.style.passes = 3; h.style.pass_end_jitter = size * 0.03; h.style.glyph_position_jitter = 0.0;
	let c = write_line(ch, vec2(0.0, 0.0), h); out.add(c.translated(at - c.bounds().center)); out
}
// A scrap of parchment `w` by `h`, pale enough to be written on.
fn scrap(at, w, h, turn) {
	let c = |x, y| at + vec2(x * w * 0.5 + life::off(w * 0.035), y * h * 0.5 + life::off(h * 0.025)).rotated(turn);
	let edge = []; for e in [[-1, -1, 1, -1], [1, -1, 1, 1], [1, 1, -1, 1], [-1, 1, -1, -1]] { for i in 0..5 { let t = i / 5.0; edge.push(c.call(e[0] + (e[2] - e[0]) * t, e[1] + (e[3] - e[1]) * t)); } }
	let shape = life::sharp(edge); let out = new_canvas();
	out.add(life::drawn(shape, life::BONE, [life::turning(shape, w * 0.12, 0.62)], #{ gap: 3.4, wash: 0.0 }));
	out.add(life::edged(shape, 1.6)); #{ c: out, s: shape }
}
// A stitch in it, from `a` to `b`.
fn stitch(a, b) { let out = new_canvas(); out.add(new_tube([a, (a + b) * 0.5 + vec2(1.0, -1.5), b], 3.4, #{ caps: "round" }).flood(#{ color: life::SOOT })); out.add(new_tube([a, (a + b) * 0.5 + vec2(0.4, -2.2), b], 1.0).flood(#{ color: "#9a8562" })); out }

// A moon with the light gone off it, `n` of them from `at`.
fn moons(n, at, r) {
	let out = new_canvas();
	for i in 0..n { let c = at + vec2(i * r * 2.7 + life::off(3.0), life::off(5.0)); let o = []; for j in 0..11 { let a = j * 0.5712; o.push(c + vec2(a.cos(), a.sin()) * r * random_range(0.95, 1.05)); } let d = life::closed(o);
		out.add(d.flood(#{ color: "#17100d" })); for k in 0..3 { out.add(d.translated(vec2(life::off(1.6), life::off(1.6))), life::nib(life::PEN, 0.8)); }
		 }
	out
}

// A figure for keeping something in, or letting it out: `n` points joined
// every `step`, ringed, in red that's dried brown.
fn seal(at, r, n, step, turn) {
	let out = new_canvas(); let ink = "#7c1b11";
	let ring = |k| { let o = []; let a = random() * 6.0; for j in 0..=40 { let b = a + j * 0.1630; o.push(at + vec2(b.cos(), b.sin()) * r * k * (1.0 + life::off(0.004))); } new_curve(o) };
	let point = |i| { let a = turn + i * 2.0 * PI() / n; at + vec2(a.cos(), a.sin()) * r };
	for i in 0..n { let a = point.call(i); let b = point.call(i + step); let over = (b - a) * 0.05; out.add(new_line(a - over, b + over), life::lead(1.6)); for j in 0..2 { out.add(new_curve([a + vec2(life::off(3.0), life::off(3.0)), (a + b) * 0.5 + vec2(life::off(4.0), life::off(4.0)), b + vec2(life::off(3.0), life::off(3.0))]), life::nib(ink, 1.7)); } }
	for k in [1.0, 1.012, 1.10] { out.add(ring.call(k), life::nib(ink, 1.8)); }
	for i in 0..n * 6 { let a = turn + i * 2.0 * PI() / (n * 6.0); let d = vec2(a.cos(), a.sin()); if i % 6 != 0 { out.add(new_line(at + d * r * 1.025, at + d * r * (1.055 + 0.03 * (i % 2))), life::nib(ink, 1.2)); } else { out.add(new_circle(at + d * r * 1.055, r * 0.016).flood(#{ color: ink }, #{ ragged: 1.0 })); } }
	out
}

// A rope along `points`, `w` thick, of two yarns, dyed `tint` unless it's ().
fn rope(points, w, tint) {
	let out = new_canvas(); let l = new_curve(points); let shape = new_tube(l, w, #{ caps: "round" });
	if tint != () { out.add(shape.flood(#{ color: `rgba(${tint}, 0.5)` }, #{ texture: "wash" })); }
	let twist = new_path(); let n = (l.length() / (w * 0.72)).to_int(); let stray = [];
	for (q, i) in l.points_along(n) { let on = vec2(1.0, 0.0).rotated(q.angle); let up = vec2(0.0, 1.0).rotated(q.angle); twist.append(new_curve([q.position - up * w * 0.50 - on * w * 0.42, q.position + on * w * 0.05, q.position + up * w * 0.50 + on * w * 0.46])); if random() < 0.14 { stray.push([q.position, up * (if random() < 0.5 { 1.0 } else { -1.0 })]); } }
	out.add(twist, life::nib(life::PEN, (w * 0.07).max(0.45)));
	for s in [-0.5, 0.5] { out.add(new_curve(life::flank(l, |t| w, s)), life::nib(life::PEN, if s > 0.0 { 1.0 } else { 0.5 })); }
	out.add(life::fur(stray, w * 1.2, life::PEN, 0.6)); #{ c: out, s: shape }
}

// Somebody in a cloak, `h` high, feet at `at`, going `way`, with a stick
// and a light if they've `lamp`.
fn walker(at, h, way, tint, lamp) {
	let out = new_canvas(); let p = |x, y| at + vec2(x * way, -y) * h;
	for i in 0..5 { let y = -0.03 + 0.02 * i; out.add(life::line([p.call(-0.2 + 0.05 * i, y), p.call(0.5 - 0.06 * i + life::off(0.05), y)], 1.2)); }
	let cloak = life::closed([p.call(-0.27, 0.0), p.call(-0.23, 0.30), p.call(-0.17, 0.60), p.call(-0.13, 0.78), p.call(-0.07, 0.90), p.call(-0.03, 0.97), p.call(0.05, 0.98), p.call(0.105, 0.90), p.call(0.085, 0.80), p.call(0.13, 0.70), p.call(0.16, 0.50), p.call(0.14, 0.24), p.call(0.18, 0.0), p.call(0.06, 0.03), p.call(-0.08, -0.01)]);
	let c = life::cloth(cloak, tint, [[p.call(-0.02, 0.76), p.call(-0.10, 0.44), p.call(-0.17, 0.03)], [p.call(0.03, 0.72), p.call(-0.01, 0.40), p.call(-0.05, 0.03)], [p.call(0.08, 0.70), p.call(0.08, 0.36), p.call(0.07, 0.04)]], #{ deep: h * 0.11, gap: (h * 0.028).max(2.2).min(3.6), wash: 0.45, edge: 1.4 });
	out.add(c.c, #{ covers: c.s, reach: 0.0 });
	out.add(life::closed([p.call(0.045, 0.94), p.call(0.095, 0.90), p.call(0.085, 0.82), p.call(0.035, 0.80), p.call(0.015, 0.87)]).flood(#{ color: life::PEN }));
	if lamp {
		out.add(new_curve([p.call(0.30, 0.0), p.call(0.29, 0.55), p.call(0.31, 1.06), p.call(0.38, 1.10), p.call(0.41, 1.02)]), life::nib(life::PEN, (h * 0.010).max(0.8)));
		out.add(life::line([p.call(0.12, 0.58), p.call(0.22, 0.56), p.call(0.30, 0.60)], h * 0.03));
		let c = p.call(0.41, 0.94); out.add(new_circle(c, h * 0.040), life::nib(life::PEN, 0.6)); for i in 0..8 { let a = i * 0.785 + 0.2; let d = vec2(a.cos(), a.sin()) * h; out.add(new_line(c + d * 0.065, c + d * random_range(0.09, 0.12)), life::nib(life::PEN, 0.4)); }
	}
	#{ c: out, s: cloak }
}

// Somebody sat with their back to you, `r` across, head hooded and horned,
// and the back of the head open.
fn sitter(at, r, tint) {
	let out = new_canvas(); let p = |x, y| at + vec2(x, y) * r; let whole = ();
	for s in [-1.0, 1.0] { let h = life::horn([p.call(s * 0.17, -0.54), p.call(s * 0.36, -0.70), p.call(s * 0.45, -0.90), p.call(s * 0.36, -1.10)], r * 0.17, life::HORN, 2.8); out.add(h.c); whole = if s < 0.0 { h.s } else { whole.union(h.s) }; }
	let robe = life::closed([p.call(-0.92, 1.60), p.call(-0.88, 1.10), p.call(-0.80, 0.70), p.call(-0.70, 0.34), p.call(-0.52, 0.04), p.call(-0.32, -0.10), p.call(-0.27, -0.24), p.call(-0.29, -0.44), p.call(-0.17, -0.62), p.call(0.0, -0.69), p.call(0.17, -0.62), p.call(0.29, -0.44), p.call(0.27, -0.24), p.call(0.33, -0.10), p.call(0.54, 0.03), p.call(0.70, 0.34), p.call(0.81, 0.70), p.call(0.87, 1.10), p.call(0.92, 1.60), p.call(0.5, 1.68), p.call(0.1, 1.65), p.call(-0.4, 1.70)]);
	let folds = []; for f in [[-0.34, -0.02, -0.56, 0.6, -0.62, 1.10], [-0.66, 0.98, -0.50, 1.20, -0.16, 1.36], [-0.24, 0.04, -0.36, 0.8, -0.42, 1.64], [0.02, 0.10, 0.0, 0.5, 0.05, 0.9], [0.26, 0.04, 0.38, 0.8, 0.40, 1.64], [0.40, 0.0, 0.58, 0.6, 0.62, 1.10], [0.68, 0.96, 0.52, 1.22, 0.20, 1.40], [-0.12, -0.10, -0.20, -0.36, -0.10, -0.60], [0.14, -0.10, 0.20, -0.36, 0.12, -0.58]] { folds.push([p.call(f[0], f[1]), p.call(f[2] + life::off(0.04), f[3]), p.call(f[4], f[5])]); }
	let c = life::cloth(robe, tint, folds, #{ deep: r * 0.21, gap: 3.8, edge: 2.0, dark: [life::sweep([p.call(-0.9, 1.6), p.call(0.0, 1.68), p.call(0.9, 1.6)], r * 0.3, 0.7), life::sweep([p.call(-0.30, -0.14), p.call(0.0, 0.0), p.call(0.32, -0.14)], r * 0.14, 0.75)] });
	out.add(c.c, #{ covers: c.s, reach: 0.0 }); out.add(life::line([p.call(-0.31, -0.13), p.call(0.0, 0.03), p.call(0.31, -0.13)], 2.2));
	let gape = life::closed([p.call(-0.15, -0.36), p.call(0.0, -0.53), p.call(0.15, -0.36), p.call(0.09, -0.20), p.call(0.0, -0.13), p.call(-0.09, -0.20)]);
	out.add(new_tube(gape, r * 0.05), life::nib(life::PEN, 0.6)); out.add(gape.flood(#{ color: life::PEN }, #{ ragged: 1.0 })); out.add(gape, life::nib(life::PEN, 0.8));
	for t in 0..4 { let x = -0.105 + t * 0.054; let y = 0.05 * (x + 0.03).abs(); let q = life::tooth(p.call(x, -0.43 + y * 2.0), p.call(x + 0.046, -0.43 + y * 2.0), p.call(x + 0.024, -0.33), false); out.add(q.c, #{ covers: q.s, reach: 0.0 }); if t < 3 { let q = life::tooth(p.call(x + 0.032, -0.205), p.call(x + 0.074, -0.205), p.call(x + 0.050, -0.30), false); out.add(q.c, #{ covers: q.s, reach: 0.0 }); } }
	#{ c: out, s: whole.union(c.s) }
}

// Teeth like yours, `w` either side of `c`, too many of them.
fn grin(c, w) {
	let out = new_canvas(); let n = 13; let y = |t| -w * 0.10 - (t * t) * w * 0.28;
	let lip = |k| { let o = []; for i in 0..=12 { let t = i / 6.0 - 1.0; o.push(c + vec2(t * w * (1.0 + 0.09 * k), y.call(t) - w * (0.17 + 0.09 * k) * (1.0 - t * t) - 1.0)); } for i in 0..=12 { let t = 1.0 - i / 6.0; o.push(c + vec2(t * w * (1.0 + 0.09 * k), y.call(t) + w * (0.35 + 0.15 * k) * (1.0 - t * t) ** 0.7 + 1.0)); } life::sharp(o) };
	let lips = lip.call(1.0); let hole = lip.call(0.0); let all = lips.union(hole); out.add(life::drawn(lips, global::SKIN, [life::turning(lips, w * 0.12, 0.7)], #{ gap: 2.8, wash: 0.2, lie: 1.45 }), #{ covers: all, reach: 0.0 }); out.add(hole.flood(#{ color: life::PEN }, #{ ragged: 0.8 }));
	for row in [-1.0, 1.0] { for i in 0..n { let t0 = i * 2.0 / n - 1.0; let t1 = (i + 0.95) * 2.0 / n - 1.0; let m = (t0 + t1) / 2.0; let tall = w * (0.20 + life::off(0.012)) * (1.0 - m * m * 0.72); let mid = |t| c + vec2(t * w * 0.97, y.call(t) + w * 0.105 * (1.0 - t * t));
		let a = mid.call(t0); let b = mid.call(t1); let up = vec2(0.0, row * tall); let e = life::off(0.05);
		let tooth = life::closed([a + vec2(0.6, row * 0.5), (a + b) * 0.5 + vec2(0.0, row * -0.4), b + vec2(-0.6, row * (0.5 + e * 10.0)), b + up * 0.80 + vec2(-0.4, 0.0), (a + b) * 0.5 + up * 1.02, a + up * 0.80 + vec2(0.4, 0.0)]);
		out.add(tooth, life::nib(life::PEN, 0.5), #{ covers: true, reach: 0.0 }); if w > 60.0 && random() < 0.5 { out.add(life::line([a + (b - a) * 0.4 + up * 0.5, a + (b - a) * 0.45 + up * 0.9], 0.7)); }
	} }
	for i in 0..9 { let t = -0.7 + i * 0.17; out.add(life::line([c + vec2(t * w, y.call(t) + w * 0.40 * (1.0 - t * t) ** 0.7), c + vec2(t * w * 1.02, y.call(t) + w * 0.47 * (1.0 - t * t) ** 0.7)], 0.8)); }
	out.add(hole, life::nib(life::PEN, 0.9)); out.add(lips, life::nib(life::PEN, 0.7)); #{ c: out, s: lips.union(hole) }
}

// A small tooth, cut in stone or far off.
fn fang(a, b, tip) {
	let out = new_canvas(); let m = (a + b) * 0.5; let shady = if (b - a).dot(vec2(0.62, 0.78)) > 0.0 { b } else { a };
	let far = m + (tip - m) * 0.5 + (shady - m) * 0.62; for i in 0..4 { let t = 0.15 + 0.2 * i; out.add(life::line([shady + (tip - shady) * t, m + (tip - m) * (t + 0.08)], 1.0)); }
	for e in [a, b] { out.add(new_curve([e, m + (tip - m) * 0.5 + (e - m) * 0.62, tip]), life::nib(life::PEN, 0.6)); }
	out
}

// Wet, and along `points`: a gum, `w` thick.
fn gum(points, w) {
	let l = new_curve(points); let band = new_tube(l, |t| w * (0.90 + 0.07 * (t * 60.0).sin() + 0.05 * (t * 23.0).sin()), #{ caps: "round" });
	life::study(band, global::SKIN, [life::sweep(life::flank(l, |t| w, 0.40), w * 0.55, 0.72)], #{ gap: 3.4, wash: 0.0, lie: life::round_it(l, 1.4) }, 1.7)
}

// A tower hung by its root at `at`, `h` of it, `r` across, its windows
// from there lit as `lit` says, and its dome under it. `far`: a small one
// behind, with less put into it.
fn hung_tower(at, h, r, roof, lit, far) {
	let out = new_canvas(); let w = r * 0.78; let c = vec2(at.x, at.y + h); let put = |x| { out.add(x.c, #{ covers: x.s, reach: 0.0 }); };
	let body = life::sharp([vec2(at.x - w * 1.12, at.y), vec2(at.x - w * 1.02, at.y + h * 0.5), vec2(at.x - w, c.y), vec2(at.x + w, c.y), vec2(at.x + w * 1.03, at.y + h * 0.5), vec2(at.x + w * 1.12, at.y)]);
	put.call(life::study(body, life::BONE, [life::sweep([vec2(at.x + w * 0.92, at.y), vec2(at.x + w * 0.88, c.y)], w * 1.05, 0.92), life::sweep([vec2(at.x - w, at.y + 6.0), vec2(at.x + w, at.y + 6.0)], h * 0.26, 0.95), life::sweep([vec2(at.x - w, c.y), vec2(at.x + w, c.y)], r * 0.26, 0.75)], #{ gap: if far { 4.4 } else { 3.6 }, lie: 1.50, wash: if far { 0.0 } else { 0.18 } }, if far { 1.4 } else { 1.9 }));
	// Its courses, where they still show, and what's come out of them.
	let set = new_canvas(); let y = at.y + 12.0; let row = 0;
	while y < c.y { let bow = |t| vec2(at.x + w * 1.08 * t, y - 5.0 * (1.0 - t * t)); let t0 = -1.0; while t0 < 1.0 { let t1 = (t0 + random_range(0.3, 0.8)).min(1.0); if random() < 0.72 { set.add(life::line([bow.call(t0), bow.call((t0 + t1) / 2.0), bow.call(t1)], 0.9)); } if random() < 0.6 { let q = bow.call(t1); set.add(life::line([q, q + vec2(life::off(1.0), 13.0)], 0.9)); } t0 = t1 + 0.04; } y += random_range(12.0, 15.0); row += 1; }
	for i in 0..2 { let x = at.x + life::off(w * 0.6); let s = at.y + h * random(); let k = []; for j in 0..6 { k.push(vec2(x + life::off(8.0), s + j * 13.0)); } set.add(new_polyline(k), life::nib(life::PEN, 0.8)); }
	out.add(life::within(set, body));
	let dome = [[-0.86, -0.02], [-1.03, 0.42], [-0.88, 0.95], [-0.36, 1.38], [0.0, 2.15], [0.36, 1.38], [0.88, 0.95], [1.03, 0.42], [0.86, -0.02]].map(|q| c + vec2(q[0], q[1]) * r);
	let cap = life::sharp(new_curve(dome).points_along(40).map(|q| q.position)); let ribs = []; let rib = |x| [c + vec2(x * 0.86, 0.02) * r, c + vec2(x * 1.1, 0.5) * r, c + vec2(x * 0.80, 1.0) * r, c + vec2(0.0, 1.9) * r];
	for x in [-0.70, -0.30, 0.15, 0.56] { ribs.push(life::sweep(rib.call(x).map(|q| q + vec2(r * 0.06, 0.0)), r * 0.14, 0.62)); }
	put.call(life::study(cap, roof, [life::turning(cap, r * 0.8, 0.95)] + ribs, #{ gap: 3.4, lie: 1.3, wash: 0.42 }, 2.0));
	for x in [-0.70, -0.30, 0.15, 0.56] { out.add(life::line(rib.call(x), 1.3)); }
	out.add(new_line(c + vec2(0.0, 2.1) * r, c + vec2(0.02, 2.75) * r), life::nib(life::PEN, 1.4)); out.add(new_circle(c + vec2(0.0, 2.36) * r, r * 0.07).flood(#{ color: life::PEN }));
	let band = life::sharp([c + vec2(-0.96, -0.14) * r, c + vec2(0.96, -0.14) * r, c + vec2(0.96, 0.06) * r, c + vec2(-0.96, 0.06) * r]); put.call(life::study(band, life::BONE, [life::turning(band, r * 0.2, 0.9), life::sweep([c + vec2(0.9, 0.0) * r, c + vec2(0.3, 0.0) * r], r * 0.4, 0.8)], #{ gap: 3.0 }, 1.6));
	for (on, i) in lit {
		let o = vec2(at.x - r * 0.04, at.y + 100.0 + (h - 100.0) * (0.07 + 0.195 * i));
		let arch = |k| life::sharp([vec2(-0.27, -0.40), vec2(-0.27, 0.10), vec2(-0.17, 0.34), vec2(0.0, 0.46), vec2(0.17, 0.34), vec2(0.27, 0.10), vec2(0.27, -0.40)].map(|q| o + q * r * k));
		out.add(arch.call(1.32), life::nib(life::PEN, 0.8));
		if on { out.add(arch.call(1.0).flood(#{ color: `rgba(${global::OCHRE_INK}, 0.62)` }, #{ ragged: 0.8 })); for i in 0..9 { let a = i * 0.698 + 0.3; let d = vec2(a.cos(), a.sin()) * r; out.add(new_line(o + d * 0.62, o + d * random_range(0.72, 0.86)), life::nib(life::PEN, 0.4)); } }
		else { out.add(arch.call(1.0).flood(#{ color: life::PEN }, #{ ragged: 1.0 })); }
		out.add(arch.call(1.0), life::nib(life::PEN, 1.0));
	}
	#{ c: out, s: body.union(cap).union(band) }
}

// What somebody's shadow has turned into, let out along the ground.
fn crawling(at, long, way) {
	let out = new_canvas(); let p = |x, y| at + vec2(x * way, y) * long;
	let whole = life::closed([p.call(0.0, 0.0), p.call(0.30, 0.035), p.call(0.50, 0.03), p.call(0.66, 0.02), p.call(0.80, 0.03), p.call(0.90, 0.07), p.call(0.80, 0.115), p.call(0.64, 0.12), p.call(0.48, 0.10), p.call(0.28, 0.09), p.call(0.02, 0.03)]);
	out.add(whole.flood(#{ color: "rgba(34, 22, 16, 0.55)" }, #{ texture: "wash", ragged: 2.0 })); out.add(life::toned(whole, [life::sweep([p.call(0.0, 0.06), p.call(0.9, 0.07)], long * 0.2, 0.95)], 3.8, 0.2, life::PEN));
	for d in [[0.40, 0.04, 0.47, -0.05, 0.58, -0.03], [0.62, 0.04, 0.70, -0.06, 0.80, -0.05], [0.38, 0.09, 0.44, 0.18, 0.56, 0.17], [0.60, 0.11, 0.68, 0.20, 0.79, 0.18]] { let l = [p.call(d[0], d[1]), p.call(d[2], d[3]), p.call(d[4], d[5])]; out.add(new_tube(l, [long * 0.035, long * 0.022, long * 0.014]).flood(#{ color: life::PEN }, #{ ragged: 1.0 })); for a in [-0.5, 0.0, 0.5] { let e = l[2]; let on = (l[2] - l[1]).normalized().rotated(a); out.add(new_line(e, e + on * long * 0.05), life::nib(life::PEN, 0.8)); } }
	for y in [0.055, 0.092] { out.add(new_circle(p.call(0.845, y), long * 0.007).flood(#{ color: "#e6d8b4" })); }
	out
}
