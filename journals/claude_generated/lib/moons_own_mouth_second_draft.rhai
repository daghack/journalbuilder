// The Moon's Own Mouth: what's on its pages, drawn as if it had been sat
// in front of (lib/moons_own_mouth_life is how): walkers and sitters, the
// towers, ropes, wings, gums, scraps with letters on them.
// import "lib/moons_own_mouth_second_draft" as mouth;
import "lib/moons_own_mouth_life_second_draft" as life;
import "lib/one_too_many" as otm;

export const SKIN = "#8a6552";
export const HIDE = "#6f4a3e";
export const DEAD = "#7a6354";
export const IVORY = "#c4ac78";
export const GUM = "#6a2320";
export const TEAL = "#1f4443";
export const RUST = "#7c3a22";
export const PLUM = "#3f2a38";
export const OXBLOOD = "#641c17";
export const OCHRE = "#80602c";
export const BRASS = "#8f6a26";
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
// A scrap of parchment `w` by `h` with something behind it to be dark on.
fn scrap(at, w, h, turn) {
	let out = new_canvas(); let c = |x, y| at + vec2(x * w * 0.5 + life::off(w * 0.035), y * h * 0.5 + life::off(h * 0.025)).rotated(turn);
	let edge = []; for e in [[-1, -1, 1, -1], [1, -1, 1, 1], [1, 1, -1, 1], [-1, 1, -1, -1]] { for i in 0..5 { let t = i / 5.0; edge.push(c.call(e[0] + (e[2] - e[0]) * t, e[1] + (e[3] - e[1]) * t)); } }
	let shape = life::sharp(edge);
	out.add(shape.translated(vec2(5.0, 7.0)).flood(#{ color: "rgba(10, 6, 5, 0.75)" }, #{ soft: 10.0 }));
	out.add(life::drawn(shape, "#cdb583", [life::turning(shape, w * 0.10, 0.5)], #{ gap: 4.0, soil: 2, smoke: 0.6 }));
	out.add(life::edged(shape, 1.9));
	out
}
// A stitch in it, from `a` to `b`.
fn stitch(a, b) { let out = new_canvas(); out.add(new_tube([a, (a + b) * 0.5 + vec2(1.0, -1.5), b], 3.4, #{ caps: "round" }).flood(#{ color: life::SOOT })); out.add(new_tube([a, (a + b) * 0.5 + vec2(0.4, -2.2), b], 1.0).flood(#{ color: "#9a8562" })); out }

// A moon with the light gone off it, `n` of them from `at`.
fn moons(n, at, r) {
	let out = new_canvas();
	for i in 0..n { let c = at + vec2(i * r * 2.7 + life::off(3.0), life::off(5.0)); let o = []; for j in 0..11 { let a = j * 0.5712; o.push(c + vec2(a.cos(), a.sin()) * r * random_range(0.95, 1.05)); } let d = life::closed(o);
		out.add(d.flood(#{ color: "#17100d" })); for k in 0..3 { out.add(d.translated(vec2(life::off(1.6), life::off(1.6))), life::nib(life::PEN, 1.4)); }
		out.add(new_tube([c + vec2(-r * 0.80, r * 0.25), c + vec2(-r * 0.70, -r * 0.48), c + vec2(-r * 0.10, -r * 0.86)], |t| 0.4 + r * 0.13 * (t * PI()).sin()).flood(#{ color: "rgba(214, 196, 158, 0.8)" }, #{ grain: 0.4 })); }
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

// A rope along `points`, `w` thick, of two yarns, one of them dyed.
fn rope(points, w, colour) {
	let out = new_canvas(); let l = new_curve(points);
	out.add(new_tube(l, w + 4.0, #{ caps: "round" }).flood(#{ color: life::SOOT }, #{ ragged: 1.4 }));
	out.add(new_tube(l, w, #{ caps: "round" }).flood(#{ color: colour }, #{ ragged: 0.8 }));
	let twist = new_path(); let lit = new_path(); let n = (l.length() / (w * 0.72)).to_int(); let stray = [];
	for (q, i) in l.points_along(n) { let on = vec2(1.0, 0.0).rotated(q.angle); let up = vec2(0.0, 1.0).rotated(q.angle); twist.append(new_curve([q.position - up * w * 0.52 - on * w * 0.42, q.position + on * w * 0.05, q.position + up * w * 0.52 + on * w * 0.46])); if i % 2 == 0 { lit.append(new_line(q.position - up * w * 0.20 - on * w * 0.02, q.position + up * w * 0.10 + on * w * 0.26)); } if random() < 0.10 { stray.push([q.position, up * (if random() < 0.5 { 1.0 } else { -1.0 })]); } }
	out.add(twist, life::nib(life::PEN, w * 0.12)); 
	for s in lit.subpaths() { out.add(new_tube(s, w * 0.10).flood(#{ color: "rgba(236, 220, 184, 0.55)" })); }
	let shade = new_canvas(); shade.add(new_tube(life::flank(l, |t| w, 0.36), w * 0.42).flood(#{ color: "rgba(16, 9, 7, 0.55)" }, #{ soft: w * 0.3 })); out.add(shade);
	out.add(life::fur(stray, w * 1.1, life::PEN, 0.7));
	out
}

// Somebody in a cloak, `h` high, feet at `at`, going `way`, with a stick
// and a light if they've `lamp`.
fn walker(at, h, way, colour, lamp) {
	let out = new_canvas(); let p = |x, y| at + vec2(x * way, -y) * h;
	out.add(new_ellipse(p.call(-0.05, -0.01), h * 0.30, h * 0.05).flood(#{ color: "rgba(12, 8, 7, 0.7)" }, #{ soft: h * 0.10 }));
	let cloak = life::closed([p.call(-0.26, 0.0), p.call(-0.20, 0.36), p.call(-0.13, 0.70), p.call(-0.09, 0.90), p.call(0.0, 1.0), p.call(0.10, 0.93), p.call(0.12, 0.78), p.call(0.15, 0.56), p.call(0.17, 0.28), p.call(0.19, 0.0), p.call(0.0, 0.03)]);
	out.add(life::cloth(cloak, colour, [[p.call(-0.05, 0.76), p.call(-0.12, 0.40), p.call(-0.16, 0.03)], [p.call(0.01, 0.74), p.call(-0.02, 0.36), p.call(-0.04, 0.04)], [p.call(0.07, 0.72), p.call(0.08, 0.36), p.call(0.09, 0.04)]], #{ deep: h * 0.11, gap: (h * 0.028).max(2.4).min(4.0), soil: 2, edge: (h * 0.018).max(1.3) }));
	out.add(life::closed([p.call(0.02, 0.92), p.call(0.095, 0.90), p.call(0.10, 0.80), p.call(0.03, 0.78)]).flood(#{ color: life::SOOT }));
	if lamp {
		out.add(new_curve([p.call(0.30, 0.0), p.call(0.29, 0.55), p.call(0.31, 1.06), p.call(0.38, 1.10), p.call(0.41, 1.02)]), life::nib(life::PEN, (h * 0.016).max(1.2)));
		out.add(life::line([p.call(0.12, 0.58), p.call(0.22, 0.56), p.call(0.30, 0.60)], h * 0.05));
		let c = p.call(0.41, 0.94); out.add(new_circle(c, h * 0.10).flood(#{ color: "rgba(224, 140, 46, 0.55)" }, #{ soft: h * 0.16 })); out.add(new_circle(c, h * 0.032).flood(#{ color: "#f0cf7c" })); out.add(new_circle(c, h * 0.040), life::nib(life::PEN, 1.0));
	}
	out
}

// Somebody sat with their back to you, `r` across, head hooded and horned,
// and the back of the head open.
fn sitter(at, r, colour) {
	let out = new_canvas(); let p = |x, y| at + vec2(x, y) * r;
	for s in [-1.0, 1.0] { out.add(life::horn([p.call(s * 0.17, -0.54), p.call(s * 0.36, -0.70), p.call(s * 0.45, -0.90), p.call(s * 0.36, -1.10)], r * 0.17, "#5a4638", 3.0)); }
	let robe = life::closed([p.call(-0.90, 1.62), p.call(-0.86, 1.0), p.call(-0.74, 0.40), p.call(-0.54, 0.02), p.call(-0.31, -0.13), p.call(-0.29, -0.38), p.call(-0.18, -0.60), p.call(0.0, -0.68), p.call(0.18, -0.60), p.call(0.29, -0.38), p.call(0.31, -0.13), p.call(0.54, 0.02), p.call(0.74, 0.40), p.call(0.86, 1.0), p.call(0.90, 1.62), p.call(0.4, 1.70), p.call(-0.4, 1.69)]);
	let folds = []; for f in [[-0.36, -0.02, -0.62, 0.7, -0.72, 1.62], [-0.24, 0.04, -0.40, 0.8, -0.46, 1.64], [0.26, 0.04, 0.42, 0.8, 0.44, 1.64], [0.40, 0.0, 0.62, 0.7, 0.68, 1.62], [-0.12, -0.10, -0.20, -0.36, -0.10, -0.60], [0.14, -0.10, 0.20, -0.36, 0.12, -0.58]] { folds.push([p.call(f[0], f[1]), p.call(f[2] + life::off(0.04), f[3]), p.call(f[4], f[5])]); }
	out.add(life::cloth(robe, colour, folds, #{ deep: r * 0.21, gap: 3.6, soil: 5, edge: 2.8 }));
	out.add(life::line([p.call(-0.32, -0.10), p.call(0.0, 0.05), p.call(0.32, -0.10)], 3.6));
	let gape = life::closed([p.call(-0.15, -0.36), p.call(0.0, -0.53), p.call(0.15, -0.36), p.call(0.09, -0.20), p.call(0.0, -0.13), p.call(-0.09, -0.20)]);
	out.add(new_tube(gape, r * 0.05).flood(#{ color: global::GUM })); out.add(gape.flood(#{ color: life::SOOT })); out.add(gape, life::nib(life::PEN, 1.6));
	for t in 0..4 { let x = -0.105 + t * 0.054; let y = 0.05 * (x + 0.03).abs(); out.add(life::tooth(p.call(x, -0.43 + y * 2.0), p.call(x + 0.046, -0.43 + y * 2.0), p.call(x + 0.024, -0.33), global::IVORY)); if t < 3 { out.add(life::tooth(p.call(x + 0.032, -0.205), p.call(x + 0.074, -0.205), p.call(x + 0.050, -0.30), global::IVORY)); } }
	out
}

// Teeth like yours, `w` either side of `c`, too many of them.
fn grin(c, w) {
	let out = new_canvas(); let n = 11; let y = |t| -w * 0.10 - (t * t) * w * 0.28;
	let lip = []; for i in 0..=12 { let t = i / 6.0 - 1.0; lip.push(c + vec2(t * w * 1.06, y.call(t) - w * 0.20 * (1.0 - t * t) - 2.0)); } for i in 0..=12 { let t = 1.0 - i / 6.0; lip.push(c + vec2(t * w * 1.06, y.call(t) + w * 0.44 * (1.0 - t * t) ** 0.7 + 2.0)); }
	let hole = life::sharp(lip); out.add(new_tube(hole, w * 0.10).flood(#{ color: "#3a1512" }, #{ soft: 3.0 })); out.add(life::drawn(hole, "#5a1d1a", [life::turning(hole, w * 0.2, 0.8)], #{ gap: 3.0, soil: 0 }));
	for row in [-1.0, 1.0] { for i in 0..n { let t0 = i * 2.0 / n - 1.0; let t1 = (i + 0.94) * 2.0 / n - 1.0; let m = (t0 + t1) / 2.0; let tall = w * 0.20 * (1.0 - m * m * 0.72); let mid = |t| c + vec2(t * w * 0.97, y.call(t) + w * 0.105 * (1.0 - t * t));
		let a = mid.call(t0); let b = mid.call(t1); let up = vec2(0.0, row * tall);
		let tooth = life::closed([a + vec2(1.0, row * 0.5), (a + b) * 0.5 + vec2(0.0, row * -0.3), b + vec2(-1.0, row * 0.5), b + up * 0.82, (a + b) * 0.5 + up * 1.02, a + up * 0.82]);
		out.add(tooth.flood(#{ color: ["#b59a62", "#a98d58", "#c2a873"][i % 3] })); let sh = new_canvas(); sh.add(new_tube([a + up, b + up], tall * 0.7).flood(#{ color: "rgba(50, 20, 12, 0.6)" }, #{ soft: tall * 0.4 })); sh.add(new_tube([a + up * 0.2 + vec2(w * 0.03, 0.0), a + up * 0.7 + vec2(w * 0.03, 0.0)], w * 0.018).flood(#{ color: "rgba(244, 232, 200, 0.7)" }, #{ soft: 1.5 })); out.add(life::within(sh, tooth)); out.add(tooth, life::nib(life::PEN, (w * 0.013).max(0.8)));
	} }
	out
}

// A small tooth, cut in stone or far off.
fn fang(a, b, tip, colour) {
	let out = new_canvas(); let m = (a + b) * 0.5; let shady = if (b - a).dot(vec2(0.62, 0.78)) > 0.0 { b } else { a };
	out.add(life::sharp([a, m + (tip - m) * 0.5 + (a - m) * 0.62, tip, m + (tip - m) * 0.5 + (b - m) * 0.62, b]).flood(#{ color: colour }));
	out.add(life::sharp([m, tip, m + (tip - m) * 0.5 + (shady - m) * 0.62, shady]).flood(#{ color: "rgba(28, 14, 9, 0.62)" }));
	for e in [a, b] { out.add(new_curve([e, m + (tip - m) * 0.5 + (e - m) * 0.62, tip]), life::nib(life::PEN, 1.1)); }
	out
}

// Wet, and along `points`: a gum, `w` thick.
fn gum(points, w) {
	let l = new_curve(points); let out = new_canvas(); let band = new_tube(l, |t| w * (0.92 + 0.08 * (t * 60.0).sin()), #{ caps: "round" });
	let pale = []; let f = life::flank(l, |t| w, -0.22); let i = 0; while i < 14 { pale.push(life::sweep(f.extract(i..(i + 3)), w * 0.10, 0.75)); i += 3; }
	out.add(life::drawn(band, global::GUM, [life::sweep(life::flank(l, |t| w, 0.36), w * 0.55, 0.92), life::sweep(life::flank(l, |t| w, -0.52), w * 0.2, 0.5)], #{ gap: 3.4, lie: life::round_it(l, 1.4), soil: 2, chalk: pale }));
	out.add(life::edged(band, 2.4)); out
}

// A tower hung by its root at `at`, `h` of it, `r` across, its windows
// from there lit as `lit` says, and its dome under it.
fn hung_tower(at, h, r, stone, roof, lit) {
	let out = new_canvas(); let w = r * 0.78; let c = vec2(at.x, at.y + h);
	let body = life::sharp([vec2(at.x - w * 1.12, at.y), vec2(at.x - w * 1.02, at.y + h * 0.5), vec2(at.x - w, c.y), vec2(at.x + w, c.y), vec2(at.x + w * 1.03, at.y + h * 0.5), vec2(at.x + w * 1.12, at.y)]);
	out.add(life::drawn(body, stone, [life::sweep([vec2(at.x + w * 0.88, at.y), vec2(at.x + w * 0.80, c.y)], w * 0.95, 0.96), life::sweep([vec2(at.x - w, at.y + 10.0), vec2(at.x + w, at.y + 10.0)], h * 0.34, 0.95), life::sweep([vec2(at.x - w, c.y), vec2(at.x + w, c.y)], r * 0.30, 0.8)], #{ gap: 3.6, lie: 0.06, soil: 6, chalk: [life::sweep([vec2(at.x - w * 0.80, at.y + h * 0.35), vec2(at.x - w * 0.74, c.y - 10.0)], w * 0.16, 0.5)] }));
	// Its courses, and what's come out of them.
	let set = new_canvas(); let y = at.y + 12.0; let row = 0;
	while y < c.y { set.add(life::line([vec2(at.x - w * 1.1, y + life::off(1.5)), vec2(at.x, y + 2.0 + life::off(1.5)), vec2(at.x + w * 1.1, y + life::off(1.5))], 1.4)); let x = at.x - w * 1.1 + (row % 2) * r * 0.22; while x < at.x + w * 1.1 { if random() < 0.8 { set.add(life::line([vec2(x, y), vec2(x + life::off(1.0), y + 14.0)], 1.3)); } x += r * random_range(0.36, 0.52); } y += random_range(12.0, 16.0); row += 1; }
	for i in 0..2 { let x = at.x + life::off(w * 0.6); let s = at.y + h * random(); let k = []; for j in 0..5 { k.push(vec2(x + life::off(9.0), s + j * 15.0)); } set.add(new_polyline(k), life::nib(life::PEN, 1.5)); }
	out.add(life::within(set, body)); out.add(life::edged(body, 2.6));
	let dome = [[-0.86, -0.02], [-1.03, 0.42], [-0.88, 0.95], [-0.36, 1.38], [0.0, 2.15], [0.36, 1.38], [0.88, 0.95], [1.03, 0.42], [0.86, -0.02]].map(|q| c + vec2(q[0], q[1]) * r);
	let cap = life::sharp(new_curve(dome).points_along(40).map(|q| q.position)); let ribs = [];
	for x in [-0.55, 0.0, 0.50] { ribs.push(life::sweep([c + vec2(x * 0.86, 0.0) * r, c + vec2(x * 1.1, 0.5) * r, c + vec2(x * 0.80, 1.0) * r, c + vec2(0.0, 1.9) * r], r * 0.13, 0.62)); }
	out.add(life::drawn(cap, roof, [life::turning(cap, r * 0.8, 0.95)] + ribs, #{ gap: 3.4, lie: 0.2, soil: 4, chalk: [life::sweep([c + vec2(-0.72, 0.18) * r, c + vec2(-0.72, 0.7) * r], r * 0.13, 0.6)] }));
	for x in [-0.55, 0.0, 0.50] { out.add(life::line([c + vec2(x * 0.86, 0.02) * r, c + vec2(x * 1.1, 0.5) * r, c + vec2(x * 0.80, 1.0) * r, c + vec2(0.0, 1.9) * r], 1.8)); }
	out.add(life::edged(cap, 2.8)); out.add(new_line(c + vec2(0.0, 2.1) * r, c + vec2(0.02, 2.75) * r), life::nib(life::PEN, 2.4));
	let band = life::sharp([c + vec2(-0.96, -0.14) * r, c + vec2(0.96, -0.14) * r, c + vec2(0.96, 0.06) * r, c + vec2(-0.96, 0.06) * r]); out.add(life::drawn(band, stone, [life::turning(band, r * 0.3, 0.9), life::sweep([c + vec2(0.9, 0.0) * r, c + vec2(0.3, 0.0) * r], r * 0.4, 0.8)], #{ gap: 3.4, soil: 1 })); out.add(life::edged(band, 2.2));
	for (on, i) in lit {
		let o = vec2(at.x - r * 0.04, at.y + 100.0 + (h - 100.0) * (0.07 + 0.195 * i));
		let arch = |k| life::sharp([vec2(-0.27, -0.40), vec2(-0.27, 0.10), vec2(-0.17, 0.34), vec2(0.0, 0.46), vec2(0.17, 0.34), vec2(0.27, 0.10), vec2(0.27, -0.40)].map(|q| o + q * r * k));
		out.add(arch.call(1.30).flood(#{ color: "#5d4c38" })); out.add(arch.call(1.30), life::nib(life::PEN, 1.5));
		if on { out.add(new_circle(o, r * 0.62).flood(#{ color: "rgba(226, 142, 44, 0.62)" }, #{ soft: r * 0.5 })); out.add(arch.call(1.0).flood(#{ color: new_gradient(["#f7dc8c", "#d98526"], #{ center: o, radius: r * 0.5 }) })); }
		else { out.add(arch.call(1.0).flood(#{ color: "#0d0807" })); }
		out.add(arch.call(1.0), life::nib(life::PEN, 1.8));
	}
	out
}

// What somebody's shadow has turned into, let out along the ground.
fn crawling(at, long, way) {
	let out = new_canvas(); let p = |x, y| at + vec2(x * way, y) * long;
	let whole = life::closed([p.call(0.0, 0.0), p.call(0.30, 0.035), p.call(0.50, 0.03), p.call(0.66, 0.02), p.call(0.80, 0.03), p.call(0.90, 0.07), p.call(0.80, 0.115), p.call(0.64, 0.12), p.call(0.48, 0.10), p.call(0.28, 0.09), p.call(0.02, 0.03)]);
	out.add(whole.flood(#{ color: "rgba(14, 9, 9, 0.86)" }, #{ soft: 7.0 }));
	for d in [[0.40, 0.04, 0.47, -0.05, 0.58, -0.03], [0.62, 0.04, 0.70, -0.06, 0.80, -0.05], [0.38, 0.09, 0.44, 0.18, 0.56, 0.17], [0.60, 0.11, 0.68, 0.20, 0.79, 0.18]] { let l = [p.call(d[0], d[1]), p.call(d[2], d[3]), p.call(d[4], d[5])]; out.add(new_tube(l, [long * 0.035, long * 0.022, long * 0.014]).flood(#{ color: "rgba(14, 9, 9, 0.86)" }, #{ soft: 3.0 })); for a in [-0.5, 0.0, 0.5] { let e = l[2]; let on = (l[2] - l[1]).normalized().rotated(a); out.add(new_line(e, e + on * long * 0.05), life::nib(life::SOOT, 1.6)); } }
	for y in [0.055, 0.092] { out.add(new_circle(p.call(0.845, y), long * 0.007).flood(#{ color: "#c9d8c0" })); }
	out
}
