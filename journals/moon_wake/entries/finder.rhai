// The second night: the Finder, who is all hands. A wheel of black arms
// turning slowly on the water, and in every hand a thing that was lost,
// on each a tag on a string in Ysolt's own hand: WORD.LETTER into her
// first page, read round from the top as it turns (IT HELD ON TO YOU).
// Its topmost hand holds up the piece broken out of the Ringhead's ring,
// the posy's lost word on it still moved on (SVZA, back seven: LOST); one
// holds a piece of the moon; one is empty. Strings of pearls drift by,
// black and white, five of five (Bacon's two kinds: SEVEN, the Ringhead's
// shift). Its longest arm gives her the glove she lost at nine.

import "lib/shapes" as shapes;
import "lib/chance" as chance;
import "lib/story" as story;
import "lib/wake" as wake;

seed(512);

let secrets = chain("wake").run();
let tags = secrets.text("tags.references").split(" ");
let pearls = secrets.get("pearls.marks").value();
let posy = secrets.text("posy.cipher_text");
let lost = posy.sub_string(29, 4);

const W = 1200.0;
const H = 1600.0;
const HORIZON = 1080.0;
const CX = 810.0;
const CY = 690.0;
let C = vec2(CX, CY);
let YSOLT = vec2(150, 1502);
const K = 1.8;
const N_ARMS = 16;

// A hand at `at`, its fingers toward the angle `dir`, s across, curled
// by `curl`: palm, four fingers, a thumb. Gives the closed shapes.
fn hand_shape(at, dir, s, curl, thumb_side) {
	let p = new_path();
	let f = shapes::polar(dir);
	let side = vec2(-f.y, f.x);
	p.append(shapes::closed(shapes::ellipse_points(at, s * 0.42, s * 0.36, 24).map(|q| at + (q - at).rotated(dir))));
	for i in 0..4 {
		let base = at + f * (s * 0.3) + side * (s * (-0.27 + 0.18 * i));
		let len = s * (0.62 + 0.1 * (if i == 1 || i == 2 { 1.0 } else { 0.0 }));
		let mid = base + shapes::polar(dir + curl * 0.5) * (len * 0.55);
		let tip = mid + shapes::polar(dir + curl * 1.3) * (len * 0.5);
		p.append(shapes::closed(shapes::tube([base, mid, tip], [s * 0.17, s * 0.15, s * 0.11])));
	}
	let tb = at + side * (thumb_side * s * 0.32) - f * (s * 0.05);
	let tm = tb + shapes::polar(dir + thumb_side * 1.1) * (s * 0.32);
	let tt = tm + shapes::polar(dir + thumb_side * 0.4) * (s * 0.26);
	p.append(shapes::closed(shapes::tube([tb, tm, tt], [s * 0.2, s * 0.16, s * 0.12])));
	p
}

// n of x.
fn rep(x, n) { let a = []; for i in 0..n { a.push(x); } a }

// A lost thing, upright at `at`, about s high: its gold, and its lines.
fn lost_thing(kind, at, s) {
	let gold = new_path();
	let lines = new_path();
	let u = s / 46.0;
	let q = |x, y| at + vec2(x, y) * u;
	switch kind {
		0 => {
			// a key
			gold.append(shapes::closed(shapes::tube([q.call(0, -16), q.call(0, 20)], [5.0 * u, 5.0 * u])));
			gold.append(shapes::closed(shapes::tube(shapes::ellipse_points(q.call(0, -22), 9.0 * u, 9.0 * u, 20) + [q.call(9, -22)], rep(4.0 * u, 21))));
			gold.append(shapes::closed([q.call(2, 10), q.call(10, 10), q.call(10, 14), q.call(2, 14)]));
			gold.append(shapes::closed([q.call(2, 16), q.call(8, 16), q.call(8, 20), q.call(2, 20)]));
		}
		1 => {
			// a shoe
			gold.append(shapes::closed(shapes::loop_curve([q.call(-8, -22), q.call(6, -22), q.call(7, 4), q.call(22, 10), q.call(24, 18), q.call(-10, 18), q.call(-12, 4)], 5)));
			lines.append(new_polyline([q.call(-8, -14), q.call(6, -14)]));
			lines.append(new_polyline(shapes::curve([q.call(-11, 12), q.call(6, 13), q.call(23, 14)], 3)));
		}
		2 => {
			// a letter never sent, sealed
			gold.append(shapes::closed([q.call(-22, -14), q.call(22, -14), q.call(22, 14), q.call(-22, 14)]));
			lines.append(new_polyline([q.call(-22, -14), q.call(0, 4), q.call(22, -14)]));
		}
		3 => {
			// a doll
			gold.append(wake::disc(q.call(0, -16), 7.0 * u));
			gold.append(shapes::closed([q.call(-4, -9), q.call(4, -9), q.call(13, 20), q.call(-13, 20)]));
			lines.append(new_polyline([q.call(-4, -4), q.call(-13, 4)]));
			lines.append(new_polyline([q.call(4, -4), q.call(13, 4)]));
			lines.append(new_polyline([q.call(-3, -17), q.call(-1, -17)]));
			lines.append(new_polyline([q.call(1, -17), q.call(3, -17)]));
		}
		4 => {
			// a comb
			gold.append(shapes::closed([q.call(-22, -12), q.call(22, -12), q.call(22, -4), q.call(-22, -4)]));
			for i in 0..10 { gold.append(shapes::closed(shapes::tube([q.call(-20 + 4.4 * i, -5), q.call(-20 + 4.4 * i, 12)], [2.2 * u, 1.6 * u]))); }
		}
		5 => {
			// spectacles
			for x in [-11.0, 11.0] { gold.append(shapes::closed(shapes::tube(shapes::ellipse_points(q.call(x, 0), 9.0 * u, 8.0 * u, 20) + [q.call(x + 9.0, 0)], rep(3.0 * u, 21)))); }
			gold.append(shapes::closed(shapes::tube([q.call(-3, -1), q.call(0, -4), q.call(3, -1)], [2.4 * u, 2.4 * u, 2.4 * u])));
		}
		_ => {
			// a locket on its chain
			gold.append(wake::oval(q.call(0, 6), 11.0 * u, 1.25));
			lines.append(new_polyline(shapes::curve([q.call(-8, -2), q.call(-14, -20), q.call(0, -28), q.call(14, -20), q.call(8, -2)], 5)));
			lines.append(new_polyline(shapes::curve([q.call(0, 12), q.call(-6, 4), q.call(-3, 0), q.call(0, 3), q.call(3, 0), q.call(6, 4), q.call(0, 12)], 3)));
		}
	}
	#{ gold: gold, lines: lines }
}

// ---- where everything is ----

let angle_of = |j| -PI() / 2.0 + 2.0 * PI() * j / N_ARMS;
let R_HUB = 64.0;
let R_WRIST = 232.0;
let R_HAND = 258.0;
let R_THING = 296.0;
let R_TAG = 362.0;
let kinds = [0, 1, 2, 3, 4, 5, 6, 0, 2, 1, 4, 3, 6];
// the tags, read round from the top: arms 1 to 13
let tag_at = [];
for i in 0..13 { tag_at.push(C + shapes::polar(angle_of.call(i + 1)) * R_TAG); }
let TAG_W = 74.0;
let TAG_H = 34.0;
let tag_rect = |at, g| new_rectangle(at, TAG_W + g * 2.0, TAG_H + g * 2.0);
// the pearls: five strings of five drifting on the bay
let pearl_at = [];
for st in 0..5 {
	let y0 = 1160.0 + st * 66.0;
	let x0 = 700.0 + 20.0 * chance::of(3, st, 1);
	for k in 0..5 {
		let u = (k + 0.5) / 5.0;
		pearl_at.push(vec2(x0 + 360.0 * u, y0 + 46.0 * (1.0 - (2.0 * u - 1.0) * (2.0 * u - 1.0)) + 6.0 * u));
	}
}
let R_PEARL = 13.0;
// the glove, on its longest arm's palm, held out to her
let GLOVE = vec2(272, 1286);
let glove_pts = [vec2(-14, 22), vec2(-16, 0), vec2(-22, -12), vec2(-20, -16), vec2(-12, -6), vec2(-11, -24), vec2(-7, -26), vec2(-5, -8), vec2(-3, -28), vec2(1, -28), vec2(2, -8), vec2(5, -26), vec2(9, -25), vec2(8, -6), vec2(12, -20), vec2(16, -18), vec2(12, 2), vec2(12, 22)];
let glove_shape = |g| shapes::closed(shapes::loop_curve(glove_pts.map(|p| GLOVE + p.rotated(-0.5) * (1.6 + g * 0.06)), 3));
let bare_at = |g| {
	let p = new_path();
	for t in tag_at { p.append(tag_rect.call(t, g)); }
	for (b, i) in pearls { if b == 0 { p.append(wake::disc(pearl_at[i], R_PEARL + g)); } }
	p.append(glove_shape.call(g));
	p
};

// ---- the night ----

let sky = new_canvas();
wake::wash_bare(sky, wake::rect(-30, -30, W + 30, HORIZON + 16), new_path(), bare_at, wake::indigo(), #{ w: 42.0 });
wake::wash_bare(sky, wake::rect(-30, -30, W + 30, 600), new_path(), bare_at, wake::night(), #{ w: 42.0, gap: 24.0, lo: 0.45, hi: 0.75 });
let stars = new_path();
for k in 0..110 {
	let p = vec2(W * chance::of(4, k, 1), 20 + 1040 * chance::of(4, k, 2) * chance::of(4, k, 5));
	if p.x < 460 && p.y > 200 && p.y < 900 { continue; }
	if (p - C).length() < 410.0 { continue; }
	stars.append(new_circle(p, if chance::of(4, k, 3) > 0.9 { 1.8 } else { 1.0 }));
}
sky.add(stars, wake::even(wake::cold(), "Ink Pen", 1.6, 0.6, 0.9));
wake::far_moon(sky, vec2(1080, 150), 36.0);

let water = new_canvas();
wake::wash_bare(water, wake::rect(-30, HORIZON + 2, W + 30, H + 30), new_path(), bare_at, wake::sea(), #{ w: 32.0 });
wake::wash_bare(water, wake::rect(-30, 1330, W + 30, H + 30), new_path(), bare_at, wake::night(), #{ w: 32.0, gap: 24.0, lo: 0.35, hi: 0.6 });
let ripples = new_path();
let gold_ripples = new_path();
for k in 0..320 {
	let y = HORIZON + 8 + (H - HORIZON) * chance::of(6, k, 1);
	let depth = (y - HORIZON) / (H - HORIZON);
	let x = -20 + (W + 40) * chance::of(6, k, 2);
	let len = 8 + 50 * depth * chance::of(6, k, 3);
	if (x - CX).abs() < 200 && y < 1150 && chance::of(6, k, 4) > 0.35 {
		gold_ripples.append(new_line(vec2(x - len, y), vec2(x + len, y + 1)));
	} else {
		ripples.append(new_line(vec2(x - len, y), vec2(x + len, y + 1)));
	}
}
ripples.erase_inside(bare_at.call(6.0), #{ fill_rule: "nonzero" });
water.add(ripples, wake::tapered(wake::glow(), "Ink Pen", 1.6, 0.2, 0.8));
water.add(gold_ripples, wake::tapered(wake::gold(), "Ink Pen", 1.8, 0.3, 0.85));

// ---- the Finder ----

let finder = new_canvas();
wake::halo(finder, C, 80.0, 300.0, 5, wake::teal(), 1.0, #{ strength: 0.16 });
let limbs = new_path();
let rims = new_path();
let bands = new_path();
let held_gold = new_path();
let held_lines = new_path();
let strings = new_path();
let tag_hooks = [];
for j in 0..N_ARMS {
	let a = angle_of.call(j);
	let reach = if j == 0 { 1.22 } else { 1.0 };
	// each arm swept back a little, as a wheel turning
	let pts = [C + shapes::polar(a - 0.16) * R_HUB, C + shapes::polar(a - 0.2) * 130.0, C + shapes::polar(a - 0.1) * 190.0, C + shapes::polar(a) * (R_WRIST * reach)];
	limbs.append(shapes::closed(shapes::tube(pts, [30.0, 24.0, 19.0, 16.0])));
	rims.append(new_polyline(shapes::offset(shapes::curve(pts, 6), 8.0)));
	let wrist = C + shapes::polar(a) * (R_WRIST * reach - 14.0);
	let across = shapes::polar(a + PI() / 2.0);
	bands.append(shapes::closed(shapes::tube([wrist - across * 11.0, wrist + across * 11.0], [7.0, 7.0])));
	if j >= 1 && j <= 13 {
		let t = lost_thing(kinds[j - 1], C + shapes::polar(a) * R_THING, 40.0);
		held_gold.append(t.gold);
		held_lines.append(t.lines);
		let d = shapes::polar(a);
		let edge = min((TAG_W / 2.0) / max(d.x.abs(), 0.01), (TAG_H / 2.0) / max(d.y.abs(), 0.01));
		let hook = tag_at[j - 1] - d * (edge - 6.0);
		let from = C + d * (R_THING + 22.0);
		strings.append(new_polyline(shapes::curve([from, (from + hook) / 2.0 + vec2(0, 5), hook], 4)));
		tag_hooks.push(hook);
	}
}
// the hub: rings of gold about a dark heart, the arms' roots
let hub = new_path().append(wake::disc(C, R_HUB + 6.0));
wake::velvet(finder, hub, new_path(), wake::night(), #{ w: 6.0 });
let hands = new_path();
for j in 0..N_ARMS {
	let a = angle_of.call(j);
	let reach = if j == 0 { 1.22 } else { 1.0 };
	hands.append(hand_shape(C + shapes::polar(a) * (R_HAND * reach), a, 46.0, if j == 15 { -0.15 } else { 0.55 }, 1.0));
}
wake::velvet(finder, limbs, hands, wake::night(), #{ w: 5.0 });
wake::velvet(finder, hands, new_path(), wake::bone(), #{ w: 3.0 });
finder.add(hands, wake::even(wake::card_ink(), "Ink Pen", 0.5, 0.7, 0.9));
finder.add(rims, wake::tapered(wake::glow(), "Ink Pen", 1.2, 0.3, 0.9));
finder.add(limbs, wake::even("#0a2a30", "Ink Pen", 0.7, 0.6, 0.85));
let hub_gold = new_path().append(shapes::ring(C, R_HUB - 4.0, R_HUB + 6.0)).append(shapes::ring(C, R_HUB * 0.52, R_HUB * 0.62));
wake::gold_leaf(finder, hub_gold, #{ leaf: 2.4, edge: 0.8 });
wake::halo(finder, C, 6.0, R_HUB * 0.45, 3, wake::song(), 1.0, #{ strength: 0.4 });
wake::gold_leaf(finder, bands, #{ leaf: 0.0, edge: 0.6 });
wake::gold_leaf(finder, held_gold, #{ leaf: 2.0, edge: 0.7 });
finder.add(held_lines, wake::even("#2a1606", "Ink Pen", 0.8, 0.7, 0.9));
finder.add(strings, wake::tapered(wake::bone(), "Ink Pen", 0.6, 0.5, 0.85));
// the tags, in her hand
let tag_c = new_canvas();
let tag_ink = new_path();
for (t, i) in tags {
	let at = tag_at[i];
	tag_ink.append(tag_rect.call(at, 0.0));
	tag_ink.append(new_circle(tag_hooks[i], 2.4));
	tag_c.add(write_at(t, at + vec2(0, 2), wake::card_hand(19.0)));
}
tag_c.add(tag_ink, wake::even(wake::card_ink(), "Ink Pen", 0.6, 0.7, 0.9));
// held up highest, the piece broken out of a ring, the lost word on it
let up = C + shapes::polar(angle_of.call(0)) * (R_THING * 1.22 + 24.0);
let arc_c = up + vec2(0, 118);
let a0 = -PI() / 2.0 - 0.36;
let a1 = -PI() / 2.0 + 0.36;
let band_pts = shapes::arc_points(arc_c, 132.0, a0, a1, 24) + [arc_c + shapes::polar(a1 + 0.03) * 112.0, arc_c + shapes::polar(a1 - 0.02) * 102.0] + shapes::reversed(shapes::arc_points(arc_c, 90.0, a0, a1, 24)) + [arc_c + shapes::polar(a0 + 0.04) * 104.0, arc_c + shapes::polar(a0 - 0.03) * 116.0];
let ring_piece = shapes::closed(band_pts);
wake::gold_leaf(finder, ring_piece, #{ leaf: 3.0, edge: 1.0 });
for (ch, i) in lost.chars() {
	let a = a0 + (a1 - a0) * (i + 0.5) / 4.0;
	tag_c.add(write_at(ch.to_string(), arc_c + shapes::polar(a) * 111.0, #{ style: wake::even("#1c1006", "Ink Pen", 1.9, 0.85, 0.95), type: new_type_style(glyphset("plain"), 23.0) } + #{ turn: a + PI() / 2.0 }));
}
// a piece of her in the hand up on the left
let piece = wake::shard(story::shard_of("finder"), C + shapes::polar(angle_of.call(14)) * (R_THING + 4.0), 46.0, 0.3, story::piece_letter("finder"));

// ---- the pearls ----

let pearl_c = new_canvas();
let threads = new_path();
for st in 0..5 {
	let first = pearl_at[st * 5];
	let last = pearl_at[st * 5 + 4];
	threads.append(new_polyline(shapes::curve([first - vec2(46, 18), first, pearl_at[st * 5 + 2], last, last + vec2(50, -16)], 6)));
}
threads.erase_inside(bare_at.call(2.0), #{ fill_rule: "nonzero" });
pearl_c.add(threads, wake::tapered(wake::bone(), "Ink Pen", 0.6, 0.4, 0.85));
let black = new_path();
let white = new_path();
for (b, i) in pearls { if b == 1 { black.append(wake::disc(pearl_at[i], R_PEARL)); } else { white.append(wake::disc(pearl_at[i], R_PEARL)); } }
wake::velvet(pearl_c, black, new_path(), wake::night(), #{ w: 4.0 });
pearl_c.add(black, wake::even(wake::glow(), "Ink Pen", 0.5, 0.6, 0.85));
pearl_c.add(white, wake::even(wake::bone(), "Ink Pen", 0.5, 0.6, 0.85));
let glints = new_path();
for p in pearl_at { glints.append(new_polyline(shapes::arc_points(p, R_PEARL * 0.6, -2.6, -1.7, 5))); }
pearl_c.add(glints, wake::tapered(wake::glow(), "Ink Pen", 0.8, 0.4, 0.9));

// ---- its longest arm, out over the water to her with the glove ----

let long_c = new_canvas();
let long_arm = [C + shapes::polar(2.4) * R_HUB, vec2(560, 850), vec2(440, 1000), vec2(350, 1140), vec2(298, 1256)];
let long_shape = shapes::closed(shapes::tube(long_arm, [30.0, 26.0, 22.0, 19.0, 16.0]));
let palm = hand_shape(GLOVE + vec2(18, -6), 2.3, 52.0, -0.25, -1.0);
wake::velvet(long_c, new_path().append(long_shape).append(palm), glove_shape.call(12.0), wake::night(), #{ w: 5.0 });
long_c.add(new_polyline(shapes::offset(shapes::curve(long_arm, 6), 9.0)), wake::tapered(wake::glow(), "Ink Pen", 1.2, 0.3, 0.9));
let gl = new_path().append(glove_shape.call(0.0));
gl.append(new_polyline([GLOVE + vec2(-14, 18).rotated(-0.5) * 1.6, GLOVE + vec2(12, 18).rotated(-0.5) * 1.6]));
long_c.add(gl, wake::even(wake::card_ink(), "Ink Pen", 0.6, 0.7, 0.9));
let lace = new_path();
for i in 0..5 { lace.append(new_circle(GLOVE + vec2(-12 + 6 * i, 26).rotated(-0.5) * 1.6, 1.6)); }
long_c.add(lace, wake::even(wake::bone(), "Ink Pen", 0.5, 0.6, 0.85));

// ---- Ysolt at the quay's end; no shadow ----

let quay = wake::quay(246.0, 1500.0);
let her = wake::ysolt(YSOLT, K);

// ---- her writing ----

let words = new_canvas();
words.add(wake::heading(story::night("finder"), story::name("finder"), vec2(80, 96)));
words.add(wake::notes(story::text("finder"), story::song("finder"), vec2(74, 248), 330, 24.0));
let folio = wake::folio(story::page_number("finder"), vec2(1128, 68));

let page = new_page(#{ name: "finder", size: vec2(W, H) });
let all = new_canvas();
all.add(sky).add(water).add(pearl_c).add(long_c).add(finder).add(tag_c).add(piece.canvas).add(quay).add(her).add(words).add(folio);
page.add(all);
journal_entry.add(page);
