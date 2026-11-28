// The second night: the Weaver. She lets herself down out of the dark on
// a thread between the masts of two drowned ships and hangs head down: a
// woman as far as her waist, pale, and the rest of her legs, black, long
// as oars and edged like knives. Her hair hangs down into the sea. She
// spins on a spindle cut from crystal, six-sided (the Unwound's rod), and
// her web is a clock: the hours round its edge, and where its threads
// cross, letters, laid from her hour's radial (V: the Unwound's five
// knots, the spool at V on the first page's clock) round as the hours go
// and ring by ring inward (THE ONE IN BLACK IS TIED TO YOUR HEEL BY ONE
// THREAD); dew stands in the crossings left empty. A piece of the moon is
// caught at its hub. She gives Ysolt a spool of black thread.

import "lib/shapes" as shapes;
import "lib/chance" as chance;
import "lib/story" as story;
import "lib/wake" as wake;

seed(655);

const W = 1200.0;
const H = 1600.0;
const HORIZON = 1180.0;
let WEB = vec2(822, 900);
let RINGS = [300.0, 240.0, 180.0, 120.0];
let WAIST = vec2(716, 292);
let HEAD = vec2(716, 512);
let YSOLT = vec2(150, 1502);
const K = 1.8;
let MAST_L = 472.0;
let MAST_R = 1150.0;

let hour_angle = |h| -PI() / 2.0 + (h % 12) * PI() / 6.0;
let web_text = wake::letters(story::web_words());
let places = story::web_places();

// ---- her pale half, kept bare: torso, arms, head ----

let TORSO_W = [46.0, 60.0, 92.0, 98.0, 40.0];
let torso_pts = [WAIST + vec2(-26, 0), WAIST + vec2(26, 0), WAIST + vec2(34, 40), WAIST + vec2(44, 110), WAIST + vec2(52, 136), WAIST + vec2(30, 150), WAIST + vec2(10, 160), WAIST + vec2(-10, 160), WAIST + vec2(-30, 150), WAIST + vec2(-52, 136), WAIST + vec2(-44, 110), WAIST + vec2(-34, 40)];
let arm_l = [WAIST + vec2(-44, 132), WAIST + vec2(-72, 178), WAIST + vec2(-88, 226), WAIST + vec2(-62, 304)];
let arm_r = [WAIST + vec2(44, 132), WAIST + vec2(72, 178), WAIST + vec2(88, 226), WAIST + vec2(62, 304)];
let body_at = |g| {
	let p = new_path();
	p.append(shapes::closed(shapes::tube([WAIST + vec2(0, -g), WAIST + vec2(0, 40), WAIST + vec2(0, 110), WAIST + vec2(0, 136), WAIST + vec2(0, 162 + g)], TORSO_W.map(|w| w + g * 2.0))));
	p.append(shapes::closed(shapes::tube([WAIST + vec2(0, 150), WAIST + vec2(0, 178)], [26.0 + g * 2.0, 24.0 + g * 2.0])));
	p.append(wake::oval(HEAD, 31.0 + g, (40.0 + g) / (31.0 + g)));
	p.append(shapes::closed(shapes::tube(arm_l, [17.0 + g * 2.0, 14.0 + g * 2.0, 12.0 + g * 2.0, 11.0 + g * 2.0])));
	p.append(shapes::closed(shapes::tube(arm_r, [17.0 + g * 2.0, 14.0 + g * 2.0, 12.0 + g * 2.0, 11.0 + g * 2.0])));
	p
};

// ---- the night ----

let sky = new_canvas();
wake::wash_bare(sky, wake::rect(-30, -30, W + 30, HORIZON + 16), new_path(), body_at, wake::indigo(), #{ w: 42.0 });
wake::wash_bare(sky, wake::rect(-30, -30, W + 30, 620), new_path(), body_at, wake::night(), #{ w: 42.0, gap: 24.0, lo: 0.45, hi: 0.75 });
let stars = new_path();
for k in 0..90 {
	let p = vec2(W * chance::of(4, k, 1), 20 + 1120 * chance::of(4, k, 2) * chance::of(4, k, 5));
	if p.x < 440 && p.y > 200 && p.y < 860 { continue; }
	if (p - WEB).length() < 360.0 || (p - HEAD).length() < 140.0 { continue; }
	stars.append(new_circle(p, if chance::of(4, k, 3) > 0.9 { 1.8 } else { 1.0 }));
}
sky.add(stars, wake::even(wake::cold(), "Ink Pen", 1.6, 0.6, 0.9));
wake::far_moon(sky, vec2(1010, 120), 34.0);

let water = new_canvas();
wake::wash(water, wake::rect(-30, HORIZON + 2, W + 30, H + 30), new_path(), wake::sea(), #{ w: 32.0 });
wake::wash(water, wake::rect(-30, 1380, W + 30, H + 30), new_path(), wake::night(), #{ w: 32.0, gap: 24.0, lo: 0.35, hi: 0.6 });
// the two drowned hulls, dark under the water
let hulls = new_path();
hulls.append(shapes::closed(shapes::loop_curve([vec2(300, 1250), vec2(640, 1236), vec2(700, 1290), vec2(620, 1350), vec2(360, 1356), vec2(280, 1300)], 5)));
hulls.append(shapes::closed(shapes::loop_curve([vec2(960, 1230), vec2(1240, 1226), vec2(1240, 1330), vec2(1030, 1334), vec2(940, 1280)], 5)));
wake::velvet(water, hulls, new_path(), "#06161c", #{ w: 8.0 });
let ripples = new_path();
for k in 0..300 {
	let y = HORIZON + 8 + (H - HORIZON) * chance::of(6, k, 1);
	let depth = (y - HORIZON) / (H - HORIZON);
	let x = -20 + (W + 40) * chance::of(6, k, 2);
	let len = 8 + 50 * depth * chance::of(6, k, 3);
	ripples.append(new_line(vec2(x - len, y), vec2(x + len, y + 1)));
}
water.add(ripples, wake::tapered(wake::glow(), "Ink Pen", 1.6, 0.2, 0.8));

// ---- the masts and their rigging ----

let masts = new_canvas();
let spars = new_path();
spars.append(shapes::closed(shapes::tube([vec2(MAST_L + 6, H + 20), vec2(MAST_L, 640), vec2(MAST_L - 4, 228)], [22.0, 18.0, 12.0])));
spars.append(shapes::closed(shapes::tube([vec2(MAST_R - 4, H + 20), vec2(MAST_R, 600), vec2(MAST_R + 6, 168)], [24.0, 19.0, 12.0])));
spars.append(shapes::closed(shapes::tube([vec2(MAST_L - 70, 352), vec2(MAST_L + 84, 330)], [9.0, 8.0])));
spars.append(shapes::closed(shapes::tube([vec2(MAST_L - 56, 600), vec2(MAST_L + 30, 570)], [10.0, 9.0])));
spars.append(shapes::closed(shapes::tube([vec2(MAST_R - 92, 290), vec2(MAST_R + 60, 262)], [10.0, 9.0])));
spars.append(shapes::closed(shapes::tube([vec2(MAST_R - 40, 520), vec2(MAST_R + 70, 548)], [10.0, 9.0])));
wake::velvet(masts, spars, new_path(), "#0a0e14", #{ w: 5.0 });
let lit_spar = new_path();
lit_spar.append(new_polyline([vec2(MAST_L + 14, H), vec2(MAST_L + 8, 640), vec2(MAST_L + 2, 230)]));
lit_spar.append(new_polyline([vec2(MAST_R - 13, H), vec2(MAST_R - 9, 600), vec2(MAST_R - 3, 172)]));
masts.add(lit_spar, wake::tapered(wake::glow(), "Ink Pen", 1.2, 0.3, 0.85));
let rigging = new_path();
for q in [[vec2(MAST_L - 4, 236), vec2(330, HORIZON + 40)], [vec2(MAST_L - 70, 352), vec2(360, HORIZON + 30)], [vec2(MAST_L + 84, 330), vec2(640, HORIZON + 50)], [vec2(MAST_R + 6, 176), vec2(1200, 700)], [vec2(MAST_R - 92, 290), vec2(990, HORIZON + 40)], [vec2(MAST_R + 60, 262), vec2(1210, 900)]] {
	let a = q[0];
	let b = q[1];
	rigging.append(new_polyline(shapes::curve([a, (a + b) / 2.0 + vec2(0, 22), b], 6)));
}
masts.add(rigging, wake::tapered(wake::bone(), "Ink Pen", 0.6, 0.3, 0.75));

// ---- her hair, hanging down into the sea, behind her web ----

let hair_c = new_canvas();
let hair = new_path();
for i in 0..16 {
	let u = (i + 0.5) / 16.0;
	let x0 = HEAD.x - 26.0 + 52.0 * u;
	let sway = 30.0 * (u - 0.5) + 20.0 * chance::of(11, i, 1);
	let end = vec2(x0 + sway * 2.2 - 40.0 + 70.0 * chance::of(11, i, 2), HORIZON + 6.0 + 30.0 * chance::of(11, i, 3));
	hair.append(new_polyline(shapes::curve([HEAD + vec2(x0 - HEAD.x, 30), vec2(x0 + sway * 0.4, HEAD.y + 160), vec2(x0 + sway, HEAD.y + 380), vec2(x0 + sway * 1.6 - 20.0, HEAD.y + 560), end], 10)));
}
hair_c.add(hair, wake::tapered(wake::bone(), "Ink Pen", 0.7, 0.3, 0.85));
hair_c.add(hair.copy().erase_inside(wake::rect(-30, -30, W + 30, HEAD.y + 220), #{ fill_rule: "nonzero" }), wake::tapered(wake::glow(), "Ink Pen", 0.5, 0.2, 0.7));
// where it goes into the sea
let ring_ripples = new_path();
for k in 0..4 { ring_ripples.append(wake::oval(vec2(HEAD.x - 10, HORIZON + 16), 50.0 + k * 26.0, 0.12)); }
hair_c.add(ring_ripples, wake::tapered(wake::glow(), "Ink Pen", 1.0, 0.3, 0.8));

// ---- the web, a clock ----

let web = new_canvas();
let threads = new_path();
// radials out to the rim, and anchor lines to the masts and yards
for h in 1..=12 {
	threads.append(new_line(WEB + shapes::polar(hour_angle.call(h)) * 18.0, WEB + shapes::polar(hour_angle.call(h)) * (RINGS[0] + 18.0)));
}
for q in [[11, vec2(MAST_L + 2, 520)], [9, vec2(MAST_L + 4, 900)], [7, vec2(MAST_L + 6, 1150)], [1, vec2(MAST_R - 4, 470)], [3, vec2(MAST_R - 2, 900)], [5, vec2(MAST_R - 2, 1160)], [12, vec2(MAST_R - 88, 292)]] {
	threads.append(new_line(WEB + shapes::polar(hour_angle.call(q[0])) * (RINGS[0] + 18.0), q[1]));
}
// the rings, each thread sagging a little between radials, finer rings
// between (no letters on them)
let ring_line = |r| {
	let pts = [];
	for h in 0..=12 {
		let a0 = hour_angle.call(h);
		pts.push(WEB + shapes::polar(a0) * r);
		if h < 12 { pts.push(WEB + shapes::polar(a0 + PI() / 12.0) * (r * 0.965)); }
	}
	new_polyline(pts)
};
let fine = new_path();
for r in RINGS { threads.append(ring_line.call(r)); }
for r in [330.0, 270.0, 210.0, 150.0, 92.0, 66.0] { fine.append(ring_line.call(r)); }
web.add(fine, wake::even(wake::bone(), "Ink Pen", 0.3, 0.4, 0.6));
web.add(threads, wake::even(wake::bone(), "Ink Pen", 0.45, 0.55, 0.8));
web.add(threads, wake::even(wake::glow(), "Ink Pen", 0.18, 0.3, 0.5));
// the hours round its edge
let numerals = ["XII", "I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X", "XI"];
let hours_c = new_canvas();
for h in 1..=12 {
	let at = WEB + shapes::polar(hour_angle.call(h)) * (RINGS[0] + 44.0);
	hours_c.add(write_at(numerals[h % 12], at, wake::gilt_hand(26.0)));
}
// the letters where the threads cross
let letters_c = new_canvas();
let beads = new_path();
let used = [];
for (pl, k) in places {
	let ring = pl[0];
	let at = WEB + shapes::polar(hour_angle.call(pl[1])) * RINGS[ring];
	used.push(ring * 12 + pl[1]);
	let size = 26.0 - ring * 2.5;
	beads.append(wake::disc(at, size * 0.62));
	letters_c.add(write_at(web_text.sub_string(k, 1), at, #{ style: wake::even(wake::gold(), "Ink Pen", 1.5, 0.85, 0.95), type: new_type_style(glyphset("plain"), size) }));
}
wake::velvet(web, beads, new_path(), wake::night(), #{ w: 3.0 });
web.add(beads, wake::even(wake::bone(), "Ink Pen", 0.3, 0.5, 0.7));
// dew in the crossings no letter took
let dew = new_path();
for ring in 0..RINGS.len() {
	for h in 1..=12 {
		if !used.contains(ring * 12 + h) { dew.append(new_circle(WEB + shapes::polar(hour_angle.call(h)) * RINGS[ring], 4.5)); }
	}
}
web.add(dew, wake::even(wake::song(), "Ink Pen", 1.4, 0.8, 0.95));
wake::halo(web, WEB, 4.0, 50.0, 3, wake::glow(), 1.0, #{ strength: 0.25 });
let piece = wake::shard(story::shard_of("weaver"), WEB, 46.0, 0.5, story::piece_letter("weaver"));

// ---- the Weaver ----

let her_c = new_canvas();
// the thread she let herself down on
her_c.add(new_line(WAIST + vec2(0, -14), vec2(WAIST.x - 6.0, -10)), wake::even(wake::bone(), "Ink Pen", 0.5, 0.6, 0.85));
// her legs, black, jointed, edged like knives, splayed up about the thread
let blades = new_path();
let edges = new_path();
let backs = new_path();
for i in 0..8 {
	let s = if i < 4 { -1.0 } else { 1.0 };
	let k = i % 4;
	let a = -PI() / 2.0 + s * (0.42 + 0.36 * k);
	let hip = WAIST + vec2(s * 14.0, 6.0);
	let knee = hip + shapes::polar(a) * (150.0 + 30.0 * k);
	let a2 = a + s * (0.55 + 0.12 * k);
	let tip = knee + shapes::polar(a2) * (200.0 + 26.0 * k);
	blades.append(shapes::closed(shapes::tube([hip, (hip + knee) / 2.0, knee], [17.0, 14.0, 12.0])));
	let side = shapes::polar(a2 + PI() / 2.0) * s;
	blades.append(shapes::closed([knee + side * 9.0, knee + shapes::polar(a2) * 70.0 + side * 19.0, tip, knee + shapes::polar(a2) * 60.0 - side * 6.0, knee - side * 7.0]));
	edges.append(new_polyline([knee + side * 9.0, knee + shapes::polar(a2) * 70.0 + side * 19.0, tip]));
	edges.append(wake::disc(knee, 8.0));
	backs.append(new_polyline([knee - side * 7.0, knee + shapes::polar(a2) * 60.0 - side * 6.0, tip]));
	backs.append(new_polyline(shapes::offset([hip, (hip + knee) / 2.0, knee], 7.0 * s)));
}
wake::velvet(her_c, blades, new_path(), "#07090e", #{ w: 4.0 });
her_c.add(edges, wake::tapered(wake::gold(), "Ink Pen", 1.3, 0.5, 0.95));
her_c.add(backs, wake::tapered(wake::glow(), "Ink Pen", 0.8, 0.3, 0.85));
// her waist where the woman ends: a girdle of gold
let girdle = shapes::closed(shapes::tube([WAIST + vec2(-30, 2), WAIST + vec2(0, -4), WAIST + vec2(30, 2)], [14.0, 14.0, 14.0]));
wake::gold_leaf(her_c, girdle, #{ leaf: 2.0, edge: 0.7 });
// her pale half, upside down: ink on the bare paper
let ink = new_path();
ink.append(shapes::closed(shapes::tube([WAIST, WAIST + vec2(0, 40), WAIST + vec2(0, 110), WAIST + vec2(0, 136), WAIST + vec2(0, 162)], TORSO_W)));
ink.append(shapes::closed(shapes::tube(arm_l, [17.0, 14.0, 12.0, 11.0])));
ink.append(shapes::closed(shapes::tube(arm_r, [17.0, 14.0, 12.0, 11.0])));
for s in [-1.0, 1.0] {
	// her breasts, the curve beneath each now above it
	ink.append(new_polyline(shapes::curve([WAIST + vec2(s * 6, 112), WAIST + vec2(s * 20, 94), WAIST + vec2(s * 36, 104)], 4)));
	// collarbone, and the line of the neck
	ink.append(new_polyline(shapes::curve([WAIST + vec2(s * 40, 140), WAIST + vec2(s * 22, 146), WAIST + vec2(s * 8, 142)], 3)));
	ink.append(new_polyline(shapes::curve([WAIST + vec2(s * 14, 160), WAIST + vec2(s * 12, 172), WAIST + vec2(s * 16, 184)], 3)));
	// the ribs' edge
	ink.append(new_polyline(shapes::curve([WAIST + vec2(s * 12, 70), WAIST + vec2(s * 22, 80), WAIST + vec2(s * 30, 76)], 3)));
}
ink.append(new_circle(WAIST + vec2(0, 38), 2.0));
ink.append(wake::oval(HEAD, 31.0, 40.0 / 31.0));
// her face, upside down: chin up, brows below the eyes
for s in [-1.0, 1.0] {
	let e = HEAD + vec2(s * 12.0, 6.0);
	ink.append(new_polyline(shapes::curve([e + vec2(-8, 0), e + vec2(0, -3), e + vec2(8, 0)], 3)));
	ink.append(new_polyline(shapes::curve([e + vec2(-9, 9), e + vec2(0, 12), e + vec2(9, 8)], 3)));
}
ink.append(new_polyline(shapes::curve([HEAD + vec2(-2, -2), HEAD + vec2(-4, -10), HEAD + vec2(1, -14)], 3)));
ink.append(new_polyline(shapes::curve([HEAD + vec2(-8, -24), HEAD + vec2(0, -21), HEAD + vec2(8, -24)], 3)));
ink.append(new_polyline(shapes::curve([HEAD + vec2(-6, -19), HEAD + vec2(0, -17), HEAD + vec2(6, -19)], 3)));
her_c.add(ink, wake::even(wake::card_ink(), "Ink Pen", 0.6, 0.7, 0.92));
let shade = new_path();
for k in 0..6 { shade.append(new_line(WAIST + vec2(30 + k * 2, 30 + k * 18), WAIST + vec2(40 + k * 2, 36 + k * 18))); }
her_c.add(shade, wake::tapered(wake::bone(), "Ink Pen", 0.4, 0.3, 0.7));
// the spindle she spins on, crystal, six-sided: seen end on, its six
// faces; the black thread wound on it
let SPIN = WAIST + vec2(0, 318);
let hexagon = [];
for k in 0..6 { hexagon.push(SPIN + vec2(-70, 0) + shapes::polar(PI() / 6.0 + k * PI() / 3.0) * 15.0); }
let rod = shapes::closed([SPIN + vec2(-70, -13), SPIN + vec2(70, -13), SPIN + vec2(84, 0), SPIN + vec2(70, 13), SPIN + vec2(-70, 13)]);
her_c.add(rod.hatch(1.6, #{ angle: [0.6] }), wake::even(wake::song(), "Ink Pen", 1.1, 0.75, 0.9));
her_c.add(rod, wake::even("#04232a", "Ink Pen", 0.5, 0.7, 0.9));
her_c.add(new_line(SPIN + vec2(-70, -6.5), SPIN + vec2(70, -6.5)), wake::even(wake::glow(), "Ink Pen", 0.35, 0.6, 0.85));
her_c.add(new_line(SPIN + vec2(-70, 6.5), SPIN + vec2(70, 6.5)), wake::even(wake::glow(), "Ink Pen", 0.35, 0.6, 0.85));
let cap = shapes::closed(hexagon);
her_c.add(cap.hatch(1.2, #{ angle: [1.4] }), wake::even(wake::song(), "Ink Pen", 1.0, 0.8, 0.95));
let spokes = new_path().append(cap);
for p in hexagon { spokes.append(new_line(SPIN + vec2(-70, 0), p)); }
her_c.add(spokes, wake::even("#04232a", "Ink Pen", 0.5, 0.7, 0.9));
let wound = new_path();
for k in 0..9 { wound.append(new_line(SPIN + vec2(-20 + k * 5, -12), SPIN + vec2(-16 + k * 5, 12))); }
her_c.add(wound, wake::even(wake::card_ink(), "Ink Pen", 0.8, 0.8, 0.95));
wake::halo(her_c, SPIN, 20.0, 80.0, 3, wake::glow(), 0.5, #{ strength: 0.25 });
// its thread, out of her hands into the web
her_c.add(new_polyline(shapes::curve([SPIN + vec2(20, 10), SPIN + vec2(60, 80), WEB + shapes::polar(hour_angle.call(11)) * RINGS[0]], 6)), wake::even(wake::card_ink(), "Ink Pen", 0.4, 0.7, 0.9));

// ---- Ysolt at the quay's end, the spool at her feet; no shadow ----

let quay = wake::quay(246.0, 1500.0);
let her = wake::ysolt(YSOLT, K);
let SPOOL = vec2(224, 1478);
let spool_c = new_canvas();
let spool = new_path().append(shapes::closed([SPOOL + vec2(-12, -16), SPOOL + vec2(12, -16), SPOOL + vec2(12, 16), SPOOL + vec2(-12, 16)]));
wake::velvet(spool_c, spool, new_path(), wake::night(), #{ w: 3.0 });
let flanges = new_path();
flanges.append(shapes::closed(shapes::tube([SPOOL + vec2(-17, -18), SPOOL + vec2(17, -18)], [6.0, 6.0])));
flanges.append(shapes::closed(shapes::tube([SPOOL + vec2(-17, 18), SPOOL + vec2(17, 18)], [6.0, 6.0])));
wake::gold_leaf(spool_c, flanges, #{ leaf: 0.0, edge: 0.6 });
spool_c.add(new_polyline(shapes::curve([SPOOL + vec2(12, 6), SPOOL + vec2(30, 18), SPOOL + vec2(24, 26)], 4)), wake::tapered(wake::card_ink(), "Ink Pen", 0.6, 0.5, 0.9));

// ---- her writing ----

let words = new_canvas();
words.add(wake::heading(story::night("weaver"), story::name("weaver"), vec2(80, 96)));
words.add(wake::notes(story::text("weaver"), story::song("weaver"), vec2(74, 248), 340, 24.0));
let folio = wake::folio(story::page_number("weaver"), vec2(1128, 68));

let page = new_page(#{ name: "weaver", size: vec2(W, H) });
let all = new_canvas();
all.add(sky).add(water).add(masts).add(hair_c).add(web).add(hours_c).add(letters_c).add(piece.canvas).add(her_c).add(quay).add(her).add(spool_c).add(words).add(folio);
page.add(all);
journal_entry.add(page);
