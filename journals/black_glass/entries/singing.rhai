// Night the fifth: the singing ice. The Glass cut through as an engraver
// shows a mine or a well: above, the sky, the waning moon low over the far
// shore and her small figure against it, skating; then the ice itself, a
// slab with its cracks and bubbles; then the black water under it, and in
// it the three voices she heard, high, middle and low, each a thread of
// light at its depth, and the light swimming under her blades through them,
// down and up and down, as if it were the one singing (the ledger's FOLLOW
// HER; the snow's FALL LOW RISE HIGH). Under it the letters each voice
// sang, as she wrote them down: read as the light swims, they say she
// wears my name and my ring; look in her glass. In the other hand: in any
// glass she has my face.

import "lib/inks" as inks;
import "lib/shapes" as shapes;
import "lib/leaves" as leaves;
import "lib/engraving" as engraving;
import "lib/chance" as chance;
import "lib/story" as story;
import "lib/black_glass" as bg;

const INK = bg::ink();
const NIGHT = bg::night();
seed(151);

let secrets = chain("black_glass").run();
let sung = secrets.text("song.cipher_text");

let leaf = bg::leaf("singing", 41);
bg::heading(leaf, story::night("singing"), 0.75, story::ice_moon("singing"));

const X0 = 110.0;
const X1 = 1090.0;
const Y0 = 200.0;
const SURFACE = 506.0;
const UNDER = 548.0;
const Y1 = 930.0;
let DEPTHS = [630.0, 742.0, 854.0];
let SKATER = vec2(790, SURFACE);
let MOON = vec2(806, 420);
const RM = 44.0;
let ORB = vec2(790, 742);

// ---- the sky, the moon low over the far shore, her against it ----

let sky = bg::rect(X0, Y0, X1, SURFACE);
let ridge = [];
for j in 0..=70 {
	let x = X0 + (X1 - X0) * j / 70.0;
	ridge.push(vec2(x, SURFACE - 16.0 - 14.0 * (x * 0.009 + 0.4).sin() - 8.0 * (x * 0.031).sin()));
}
let shore = shapes::closed([vec2(X0, SURFACE)] + ridge + [vec2(X1, SURFACE)]);
let pines = new_path();
for k in 0..52 {
	let x = X0 + 10.0 + (X1 - X0 - 20.0) * chance::of(7, k, 1);
	if (x - SKATER.x).abs() < 50.0 { continue; }
	let base = ridge[((x - X0) / (X1 - X0) * 70.0).to_int()].y + 3.0;
	let h = 18.0 + 30.0 * chance::of(7, k, 2);
	let w = h * 0.22;
	pines.append(shapes::closed([vec2(x - w, base), vec2(x - w * 0.5, base - h * 0.45), vec2(x - w * 0.8, base - h * 0.45), vec2(x, base - h), vec2(x + w * 0.8, base - h * 0.45), vec2(x + w * 0.5, base - h * 0.45), vec2(x + w, base)]));
}
let moon = art::moon(MOON, RM, 0.75);
let stars = new_path();
for k in 0..110 {
	let p = vec2(X0 + 8 + (X1 - X0 - 16) * chance::of(21, k, 1), Y0 + 8 + (SURFACE - Y0 - 70) * chance::of(21, k, 2));
	if (p - MOON).length() < RM + 30.0 { continue; }
	stars.append(new_circle(p, if chance::of(21, k, 3) > 0.88 { 1.9 } else { 1.15 }));
}
let night = new_canvas();
bg::dark_about(night, sky, new_path().append(moon.lit.copy()).append(stars), MOON, 0.8, [RM + 20.0, RM + 60.0, RM + 130.0, RM + 230.0, RM + 380.0], [0.3, 0.42, 0.54, 0.66, 0.78, 0.88], bg::glow([[0.0, bg::glacier()], [0.25, bg::deep()], [0.7, NIGHT]], MOON, 700.0), 1.75);
let shore_ink = new_canvas();
engraving::mass(shore_ink, new_path().append(shore).append(pines), new_path(), NIGHT, 1.2);
// her: small, skating, one arm out, against the moon
let s = SKATER;
let figure = new_canvas();
let body = shapes::closed([s + vec2(-6, -30), s + vec2(-2, -50), s + vec2(6, -50), s + vec2(13, -28), s + vec2(18, -14), s + vec2(-10, -16)]);
engraving::mass(figure, body, new_path(), INK, 0.9);
figure.add(inks::solid(new_circle(s + vec2(2, -56), 5.6), 0.8), inks::fill(INK, 0.8));
figure.add(new_polyline([s + vec2(2, -46), s + vec2(-14, -40), s + vec2(-26, -42)]), inks::contour(INK, 2.2));
figure.add(new_polyline([s + vec2(5, -46), s + vec2(16, -38), s + vec2(24, -30)]), inks::contour(INK, 2.0));
figure.add(new_polyline([s + vec2(-2, -16), s + vec2(-6, -6), s + vec2(-6, -1)]), inks::contour(INK, 2.2));
figure.add(new_polyline([s + vec2(8, -16), s + vec2(22, -9), s + vec2(32, -10)]), inks::contour(INK, 2.2));
figure.add(new_line(s + vec2(-14, 0), s + vec2(2, 0)), inks::detail(INK, 1.4));
figure.add(new_line(s + vec2(26, -7), s + vec2(40, -12)), inks::detail(INK, 1.4));
figure.add(new_polyline([s + vec2(-2, -60), s + vec2(-12, -54), s + vec2(-20, -56)]), inks::detail(INK, 1.2));
figure.add(moon.outline, inks::detail(INK, 0.8));

// ---- the ice, in section ----

let slab = bg::rect(X0, SURFACE, X1, UNDER);
let slab_holes = new_path();
slab_holes.append(bg::rect(X0, SURFACE, X1, SURFACE + 3.4));
for k in 0..30 {
	let x = X0 + 20 + (X1 - X0 - 40) * chance::of(31, k, 1);
	let pts = [vec2(x, SURFACE + 3)];
	let p = pts[0];
	for j in 0..5 { p += vec2(4.0 * chance::either_way(31, k * 5 + j, 2), (UNDER - SURFACE) / 5.0 * (0.4 + 0.8 * chance::of(31, k * 5 + j, 3))); pts.push(p); }
	if chance::of(31, k, 4) > 0.45 { slab_holes.append(shapes::sliver(pts.extract(0, 3 + (chance::of(31, k, 5) * 3.0).to_int()), 2.0)); }
}
slab_holes.append(bg::bubbles(slab, new_path(), 70, 1.8, 33));
let ice_ink = new_canvas();
bg::dark_about(ice_ink, slab, slab_holes, ORB, 0.4, [120.0, 260.0, 420.0], [0.3, 0.38, 0.46, 0.54], bg::ice_glow(ORB, 700.0), 1.6);

// ---- the water under it: the three voices, the light swimming ----

let water = bg::rect(X0, UNDER, X1, Y1);
let lit = new_path();
// the voices: each a thread of light at its depth, trembling as it sings
for (y, k) in DEPTHS {
	let pts = [];
	for j in 0..=120 {
		let x = X0 + 150.0 + (X1 - X0 - 170.0) * j / 120.0;
		pts.push(vec2(x, y + (1.6 + k * 0.6) * (x * (0.09 - 0.022 * k) + k).sin()));
	}
	for j in 0..12 { lit.append(shapes::sliver(pts.extract(j * 10, 11), 2.4)); }
}
for (name, k) in ["HIGH", "MIDDLE", "LOW"] { lit.append(bg::scratched(name, vec2(X0 + 74, DEPTHS[k]), 20.0, 3.2, 0.0)); }
// the light's way: from high down to low and up again, and on, to under
// her blades; its trail brighter as it comes
let way = [];
let xs = X0 + 170.0;
let step = (ORB.x - xs) / 6.5;
for j in 0..=6 { way.push(vec2(xs + step * j, if j % 2 == 0 { DEPTHS[0] } else { DEPTHS[2] })); }
way.push(ORB);
let trail = shapes::curve(way, 14);
let tn = trail.len();
for j in 0..tn - 1 {
	let t = j / tn.to_float();
	if j % 4 == 0 { lit.append(new_circle(trail[j], 2.0 + 2.6 * t * t)); }
	lit.append(shapes::sliver([trail[j], (trail[j] + trail[j + 1]) / 2.0, trail[j + 1]], 2.0 + 1.6 * t));
}
// the light itself, and the rays off it
lit.append(new_circle(ORB, 15.0));
for k in 0..16 {
	let a = 2.0 * PI() * (k + 0.3 * chance::of(37, k, 1)) / 16.0;
	let d = shapes::polar(a);
	let len = 28.0 + 30.0 * chance::of(37, k, 2);
	lit.append(shapes::sliver([ORB + d * 18.0, ORB + d * (18.0 + len * 0.5), ORB + d * (18.0 + len)], 2.6));
}
lit.append(bg::bubbles(water, new_path().append(new_circle(ORB, 90.0)), 40, 2.0, 39));
let deep = new_canvas();
bg::dark_about(deep, water, lit, ORB, 0.7, [36.0, 80.0, 150.0, 260.0, 420.0], [0.3, 0.4, 0.52, 0.64, 0.76, 0.86], bg::ice_glow(ORB, 640.0), 1.7);

let frame = new_canvas();
frame.add(bg::rect(X0, Y0, X1, Y1), inks::contour(INK, 1.5));
frame.add(bg::rect(X0 - 7, Y0 - 7, X1 + 7, Y1 + 7), inks::fine(INK, 0.7));
frame.add(new_line(vec2(X0, UNDER), vec2(X1, UNDER)), inks::fine(INK, 0.7));

// ---- what each voice sang, as she wrote it down ----

let words = new_canvas();
words.add(bg::note(story::text("singing"), vec2(110, 966), 980, 26.0));
let counts = [0, 0, 0];
let n = sung.len();
for i in 0..n { let r = i % 4; let rail = if r == 0 { 0 } else if r == 2 { 2 } else { 1 }; counts[rail] += 1; }
let rows = [];
let at = 0;
for k in 0..3 { rows.push(sung.sub_string(at, counts[k])); at += counts[k]; }
for (name, k) in ["high", "middle", "low"] {
	let y = 1184.0 + 82.0 * k;
	let label = write_line(name, vec2(0, 0), bg::her_hand(28.0));
	let lb = label.bounds();
	words.add(label.translate_by(vec2(230 - lb.max.x, y - lb.max.y)));
	words.add(new_line(vec2(250, y + 6), vec2(1090, y + 6)), inks::fine(bg::shadow(), 0.6));
	for (ch, j) in rows[k].chars() {
		words.add(leaves::centred(ch.to_string(), vec2(276.0 + 44.0 * j, y - 14.0), bg::label_hand(30.0)));
	}
}
let ghost = bg::backwards(story::ghost("singing"), vec2(690, 1440), 380, 30.0, -0.04);

leaf.figures.add(night).add(shore_ink).add(ice_ink).add(deep).add(frame).add(figure).add(words).add(ghost);
journal_entry.add(bg::page(leaf));
