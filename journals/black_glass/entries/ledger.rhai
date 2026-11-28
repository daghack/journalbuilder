// Night the second: what the Glass keeps. She lay on the ice with the
// lantern and wrote down everything she could see in it, the square she
// saw it in, whose it was and how many inches down; beside each, a roundel
// of the ice as the lantern showed it, the thing pale in the black, dimmer
// the deeper it lies. Each thing's name, gone into as deep as it lies (the
// other hand's note), gives a letter: FOLLOW HER, down the ledger. The
// squares are the chart's: Ione's brooch at the jetty, Father's hook and a
// garnet earring either side of the Breather; and at D5, only the moon.

import "lib/inks" as inks;
import "lib/shapes" as shapes;
import "lib/leaves" as leaves;
import "lib/chance" as chance;
import "lib/story" as story;
import "lib/black_glass" as bg;

const INK = bg::ink();
const SHADOW = bg::shadow();
seed(121);

let leaf = bg::leaf("ledger", 17);
// a steadier pen for the ledger's cells, every word of them to be read
let cell_hand = |size| {
	let h = bg::her_hand(size);
	h.style = new_style(new_brush_style(INK, "Rough Ink", size * 0.034, #{ min_pressure: 0.55, max_pressure: 0.72, pressure_profile: "taper", color_jitter: 0.03 }),
		new_handwriting_style(#{ glyph_rotation_jitter: 0.02, glyph_position_jitter: [size * 0.012, size * 0.02], baseline_wander: size * 0.05 }));
	h
};
bg::heading(leaf, story::night("ledger"), 0.5625, story::ice_moon("ledger"));

fn pts_at(o, list) {
	let out = [];
	for p in list { out.push(o + vec2(p[0], p[1])); }
	out
}
fn capsule(a, b, w) { shapes::shape(shapes::tube([a, (a + b) / 2.0, b], [w, w, w])) }
fn oval(o, rx, ry) { shapes::closed(shapes::ellipse_points(o, rx, ry, 28)) }

// ---- the things, as the lantern shows them: holes, and ink over them ----

fn muff(o) {
	let ink = new_canvas();
	let fur = new_path();
	for k in 0..46 {
		let a = 2.0 * PI() * k / 46.0;
		let p = o + vec2(a.cos() * 25.0, a.sin() * 15.0);
		let n = vec2(a.cos() * 15.0, a.sin() * 25.0).normalized();
		fur.append(new_line(p - n * 1.5, p + n * (2.5 + 2.5 * chance::of(5, k, 1))));
	}
	ink.add(fur, inks::fine(global::INK, 0.7));
	ink.add(oval(o + vec2(19, 0), 5.0, 11.0), inks::detail(global::INK, 0.9));
	ink.add(new_polyline(shapes::curve([o + vec2(-6, -14), o + vec2(-3, 0), o + vec2(-6, 14)], 6)), inks::fine(global::INK, 0.6));
	#{ hole: oval(o, 25.0, 15.0), ink: ink }
}
fn brooch(o) {
	let hole = oval(o, 15.0, 19.0);
	for k in 0..18 {
		let a = 2.0 * PI() * k / 18.0;
		hole.append(new_circle(o + vec2(a.cos() * 15.5, a.sin() * 19.5), 3.0));
	}
	let head = shapes::closed(pts_at(o, [[4.5, 13], [5, 5], [8, 0], [8, -6], [5, -10], [0, -12], [-4, -10], [-5, -6], [-7.5, -3.5], [-5.5, -2], [-6.5, 0], [-5, 1.5], [-6, 3], [-4, 5.5], [-3, 9], [-4, 13]]));
	let ink = new_canvas();
	ink.add(oval(o, 11.0, 15.0), inks::detail(global::INK, 0.8));
	ink.add(oval(o, 11.0, 15.0).hatch(1.5, #{ angle: [0.8] }).erase_inside(head, #{ fill_rule: "nonzero" }), inks::fine(global::SHADOW, 0.55));
	ink.add(head, inks::fine(global::INK, 0.6));
	#{ hole: hole, ink: ink }
}
fn blade(o) {
	let curl = shapes::curve(pts_at(o, [[18, 4], [26, 2], [30, -5], [27, -11], [21, -10], [20, -5], [24, -4]]), 6);
	let hole = bg::rect(o.x - 32, o.y + 1, o.x + 19, o.y + 7);
	hole.append(shapes::sliver(curl, 4.4));
	let ink = new_canvas();
	ink.add(new_line(o + vec2(-32, 7), o + vec2(19, 7)), inks::detail(global::INK, 0.8));
	for x in [-24.0, -8.0, 8.0] { ink.add(new_circle(o + vec2(x, 3.5), 1.2), inks::detail(global::INK, 0.7)); }
	#{ hole: hole, ink: ink }
}
fn dolls_hand(o) {
	let hole = oval(o + vec2(0, 4), 8.0, 9.0);
	hole.append(bg::rect(o.x - 5, o.y + 10, o.x + 5, o.y + 20));
	for f in [[-7.0, -13.0], [-2.5, -16.0], [2.5, -15.0], [7.0, -11.0]] { hole.append(capsule(o + vec2(f[0] * 0.6, -2), o + vec2(f[0], f[1]), 4.2)); }
	hole.append(capsule(o + vec2(-6, 4), o + vec2(-14, -3), 4.4));
	let ink = new_canvas();
	ink.add(new_polyline(pts_at(o, [[-5, 20], [-3, 18], [-1, 20.5], [1, 18], [3, 20], [5, 18.5]])), inks::detail(global::INK, 0.8));
	ink.add(new_polyline(pts_at(o, [[3, -3], [1, 2], [3, 6], [0, 10]])), inks::fine(global::INK, 0.6));
	for f in [[-2.5, -1.0], [1.0, -1.5], [4.5, -1.0]] { ink.add(new_line(o + vec2(f[0], f[1]), o + vec2(f[0] * 1.1, f[1] - 6.0)), inks::fine(global::SHADOW, 0.5)); }
	#{ hole: hole, ink: ink }
}
fn hook(o) {
	let a = o + vec2(-30, 24);
	let b = o + vec2(14, -10);
	let u = (b - a).normalized();
	let n = vec2(-u.y, u.x);
	let hole = capsule(a, b, 4.2);
	hole.append(capsule(b - u * 2.0, b + u * 8.0, 6.4));
	hole.append(shapes::sliver([b + u * 7.0, b + u * 13.0, b + u * 20.0], 4.0));
	let bend = shapes::curve([b + u * 5.0, b + u * 7.0 + n * 7.0, b + u * 2.0 + n * 13.0, b - u * 5.0 + n * 11.0, b - u * 7.0 + n * 6.0], 6);
	hole.append(shapes::sliver(bend, 4.0));
	let ink = new_canvas();
	ink.add(capsule(b - u * 2.0, b + u * 8.0, 6.4).hatch(1.4, #{ angle: [0.9] }), inks::fine(global::INK, 0.6));
	ink.add(new_polyline(bend), inks::detail(global::INK, 0.9));
	ink.add(new_line(b + u * 8.0, b + u * 20.0), inks::detail(global::INK, 0.8));
	for t in [0.2, 0.45, 0.7] { ink.add(new_line(a + (b - a) * t + n * 0.8, a + (b - a) * (t + 0.12) + n * 0.6), inks::fine(global::SHADOW, 0.5)); }
	#{ hole: hole, ink: ink }
}
fn watch(o) {
	let hole = new_circle(o, 17.0);
	hole.append(new_circle(o + vec2(0, -21), 4.5));
	let chain = shapes::curve([o + vec2(0, -24), o + vec2(-12, -30), o + vec2(-24, -20), o + vec2(-30, -4), o + vec2(-26, 12)], 4);
	for p in chain { hole.append(new_circle(p, 1.7)); }
	let ink = new_canvas();
	ink.add(new_circle(o, 17.0), inks::detail(global::INK, 0.9));
	ink.add(new_circle(o, 13.5), inks::fine(global::INK, 0.6));
	let ticks = new_path();
	for k in 0..12 {
		let d = shapes::polar(PI() * 2.0 * k / 12.0);
		ticks.append(new_line(o + d * 11.0, o + d * 13.0));
	}
	ink.add(ticks, inks::fine(global::INK, 0.6));
	ink.add(new_line(o, o + shapes::polar(-PI() / 2.0 + 0.62) * 7.0), inks::detail(global::INK, 0.9));
	ink.add(new_line(o, o + shapes::polar(-PI() / 2.0 + PI() * 0.98) * 10.5), inks::detail(global::INK, 0.8));
	ink.add(new_circle(o + vec2(0, -21), 2.2), inks::fine(global::INK, 0.6));
	#{ hole: hole, ink: ink }
}
fn thimble(o) {
	let dome = shapes::arc_points(o + vec2(0, -4), 8.0, PI(), 2.0 * PI(), 12);
	let outline = [o + vec2(-8.5, 11)];
	for p in dome { outline.push(p); }
	outline.push(o + vec2(8.5, 11));
	let hole = shapes::closed(outline);
	let ink = new_canvas();
	ink.add(new_line(o + vec2(-8.4, 7), o + vec2(8.4, 7)), inks::fine(global::INK, 0.7));
	ink.add(new_line(o + vec2(-8.5, 10.4), o + vec2(8.5, 10.4)), inks::fine(global::INK, 0.7));
	let dots = new_path();
	for r in 0..4 { for c in 0..5 {
		let at = o + vec2(-6.0 + 3.0 * c + (r % 2) * 1.5, -6.0 + 3.0 * r);
		if (at - (o + vec2(0, -4))).length() < 7.0 || r > 0 { dots.append(new_circle(at, 0.55)); }
	} }
	ink.add(dots, inks::detail(global::INK, 0.6));
	#{ hole: hole, ink: ink }
}
fn glove(o) {
	let hole = shapes::closed(pts_at(o, [[-9, 4], [-9, -6], [9, -6], [9, 6], [7, 10], [-7, 10]]));
	for f in [[-6.5, -26.0], [-2.2, -30.0], [2.2, -29.0], [6.5, -24.0]] { hole.append(capsule(o + vec2(f[0], -4), o + vec2(f[0] * 1.15, f[1]), 4.6)); }
	hole.append(capsule(o + vec2(-8, 2), o + vec2(-19, -10), 4.8));
	hole.append(shapes::closed(pts_at(o, [[-7, 9], [7, 9], [10, 26], [-10, 26]])));
	let ink = new_canvas();
	for x in [-3.5, 0.0, 3.5] { ink.add(new_line(o + vec2(x * 1.2, 4), o + vec2(x, -8)), inks::fine(global::INK, 0.55)); }
	for x in [-4.5, 0.0, 4.5] { ink.add(new_line(o + vec2(x * 0.98, -6), o + vec2(x * 1.02, -12)), inks::fine(global::SHADOW, 0.5)); }
	for y in [14.0, 19.0] { ink.add(new_circle(o + vec2(5, y), 1.1), inks::detail(global::INK, 0.6)); }
	ink.add(new_line(o + vec2(-10, 26), o + vec2(10, 26)), inks::fine(global::INK, 0.7));
	#{ hole: hole, ink: ink }
}
fn earring(o) {
	let wire = shapes::curve([o + vec2(6, -4), o + vec2(8, -16), o + vec2(0, -22), o + vec2(-7, -16), o + vec2(-6, -9)], 6);
	let drop = shapes::closed(pts_at(o, [[0, -2], [4, 3], [6, 9], [5, 14], [0, 17], [-5, 14], [-6, 9], [-4, 3]]));
	let hole = shapes::sliver(wire, 2.6);
	hole.append(new_circle(o + vec2(0, -3), 3.2));
	hole.append(drop.copy());
	let ink = new_canvas();
	ink.add(inks::solid(drop, 1.1).erase_inside(oval(o + vec2(-2, 7), 1.6, 2.6), #{ fill_rule: "nonzero" }), inks::fill(bg::red(), 1.1));
	ink.add(drop, inks::detail(global::INK, 0.8));
	ink.add(new_circle(o + vec2(0, -3), 3.2), inks::fine(global::INK, 0.6));
	#{ hole: hole, ink: ink }
}
fn nothing(o) {
	let ink = new_canvas();
	ink.add(new_circle(o, 11.0), inks::fine(global::INK, 0.7));
	ink.add(oval(o + vec2(-3, -3), 4.0, 3.0).hatch(1.8, #{ angle: [0.7] }), inks::fine(global::SHADOW, 0.5));
	#{ hole: new_circle(o, 11.0), ink: ink }
}

// ---- the ledger ----

const X_NO = 132.0;
const X_SQ = 206.0;
const X_THING = 252.0;
const X_WHOSE = 526.0;
const X_DOWN = 846.0;
const X_ROUND = 1000.0;
const TOP = 352.0;
const ROW = 88.0;

let words = new_canvas();
words.add(bg::note(story::text("ledger"), vec2(110, 196), 980, 26.0));
let head = |text, x, centred| {
	let w = write_line(text, vec2(0, 0), cell_hand.call(23.0));
	let b = w.bounds();
	w.translate_by(vec2(if centred { x - (b.min.x + b.max.x) / 2.0 } else { x - b.min.x }, TOP - 18.0 - b.max.y));
	words.add(w);
};
head.call("No.", X_NO, true);
head.call("Sq.", X_SQ, true);
head.call("What I saw", X_THING, false);
head.call("Whose", X_WHOSE, false);
head.call("Inches down", X_DOWN, true);

let rules = new_path();
rules.append(new_line(vec2(110, TOP - 8), vec2(1090, TOP - 8)));
rules.append(new_line(vec2(110, TOP - 4), vec2(1090, TOP - 4)));
let rows = story::ledger();
for k in 0..=rows.len() { rules.append(new_line(vec2(110, TOP + ROW * k), vec2(900, TOP + ROW * k))); }
for x in [162.0, 240.0, 514.0, 790.0, 900.0] { rules.append(new_line(vec2(x, TOP - 40), vec2(x, TOP + ROW * rows.len()))); }
words.add(rules, inks::detail(SHADOW, 0.75));

let things = [Fn("muff"), Fn("brooch"), Fn("blade"), Fn("dolls_hand"), Fn("hook"), Fn("watch"), Fn("thimble"), Fn("glove"), Fn("earring"), Fn("nothing")];
let turns = [0.2, -0.15, -0.35, 0.5, 0.0, 0.1, -0.2, 0.3, 0.15, 0.0];
let ice = new_canvas();
let over = new_canvas();
for (row, k) in rows {
	let y = TOP + ROW * (k + 0.5);
	let cell = |text, x, centred| {
		if text == "" { return; }
		let w = write_line(text, vec2(0, 0), cell_hand.call(24.0));
		let b = w.bounds();
		w.translate_by(vec2(if centred { x - (b.min.x + b.max.x) / 2.0 } else { x - b.min.x }, y + 9.0 - b.max.y));
		words.add(w);
	};
	cell.call(row[0], X_NO, true);
	cell.call(row[1], X_SQ, true);
	cell.call(row[2], X_THING, false);
	cell.call(row[3], X_WHOSE, false);
	cell.call(row[4], X_DOWN, true);

	// the roundel: the ice as the lantern showed it, the thing in it
	let o = vec2(X_ROUND + if k % 2 == 0 { -40.0 } else { 40.0 }, y);
	let thing = things[k].call(vec2(0, 0));
	thing.hole.scale_by(vec2(1.45, 1.45));
	thing.ink.scale_by(vec2(1.45, 1.45));
	let turn = turns[k];
	if turn != 0.0 { thing.hole.rotate_around(vec2(0, 0), turn); thing.ink.rotate_around(vec2(0, 0), turn); }
	thing.hole.translate_by(o);
	thing.ink.translate_by(o);
	let disc = new_circle(o, 56.0);
	let holes = new_path().append(thing.hole.copy()).append(bg::bubbles(disc, new_circle(o, 44.0), 9, 1.8, 30 + k));
	bg::dark_about(ice, disc, holes, o + vec2(-6, -8), 1.0, [20.0, 34.0, 46.0], [0.3, 0.45, 0.62, 0.8], bg::ice_glow(o, 84.0), 1.6);
	let down = if row[4] == "" { 0.0 } else { row[4].parse_float() };
	if down > 3.0 {
		over.add(new_circle(o, 50.0).hatch(7.2 - 0.7 * down, #{ angle: [0.0], roughness: 0.3 }).erase_outside(thing.hole, #{ fill_rule: "nonzero" }), inks::fine(SHADOW, 0.45));
	}
	over.add(thing.ink);
	over.add(new_circle(o, 56.0), inks::detail(INK, 1.1));
	over.add(new_circle(o, 60.0), inks::fine(INK, 0.7));
}

// ---- her lantern, put down beside the ledger ----

let L = vec2(220, 1380);
let lamp = new_canvas();
lamp.add(new_circle(L + vec2(0, -96), 10.0), inks::detail(INK, 1.0));
lamp.add(shapes::closed([L + vec2(-18, -66), L + vec2(-7, -84), L + vec2(7, -84), L + vec2(18, -66)]), inks::contour(INK, 1.2));
lamp.add(shapes::closed([L + vec2(-18, -66), L + vec2(-7, -84), L + vec2(7, -84), L + vec2(18, -66)]).hatch(2.0, #{ angle: [0.3] }), inks::fine(INK, 0.6));
lamp.add(bg::rect(L.x - 22, L.y - 66, L.x + 22, L.y - 60), inks::detail(INK, 1.0));
lamp.add(bg::rect(L.x - 20, L.y - 60, L.x + 20, L.y + 10), inks::contour(INK, 1.1));
for x in [-20.0, -7.0, 7.0, 20.0] { lamp.add(new_line(L + vec2(x, -60), L + vec2(x, 10)), inks::detail(INK, 0.9)); }
let flame = shapes::closed([L + vec2(0, -40), L + vec2(4, -28), L + vec2(4, -21), L + vec2(0, -17), L + vec2(-4, -21), L + vec2(-4, -28)]);
lamp.add(flame, inks::detail(INK, 0.8));
lamp.add(new_line(L + vec2(0, -17), L + vec2(0, -10)), inks::detail(INK, 0.8));
lamp.add(bg::rect(L.x - 24, L.y + 10, L.x + 24, L.y + 22), inks::contour(INK, 1.2));
lamp.add(bg::rect(L.x - 24, L.y + 10, L.x + 24, L.y + 22).hatch(1.8, #{ angle: [0.0] }), inks::fine(INK, 0.6));
for k in 0..14 {
	let a = -PI() / 2.0 + 2.0 * PI() * k / 14.0;
	let d = shapes::polar(a);
	lamp.add(new_line(L + vec2(0, -28) + d * (40.0 + 6.0 * chance::of(3, k, 1)), L + vec2(0, -28) + d * (60.0 + 16.0 * chance::of(3, k, 2))), inks::fine(SHADOW, 0.5));
}

let ghost = bg::backwards(story::ghost("ledger"), vec2(480, 1330), 520, 34.0, -0.03);

leaf.figures.add(words).add(ice).add(over).add(lamp).add(ghost);
journal_entry.add(bg::page(leaf));
