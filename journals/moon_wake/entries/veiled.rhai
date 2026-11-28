// The last night, the twelfth hour: the Veiled. A woman made of the dark
// between the stars, veiled and weeping, crowned with black glass (its
// jewel a piece of the moon, LOOKDOWN's K), threaded with light like veins
// that all run to her heart; her heart is Luned's, clear as ice and
// turning: a circular maze, the way in from the gap in its rim (a gold
// vein runs to it) to the eye at its middle spelling what she says,
// Vigenere under her halo's key. Her halo is of moons: ten faces, two a
// letter as the first page counts (YSOLT; the song says her halo is the
// key; the wolves said HER HEART). She brings nothing. Her train runs back
// over the water and ends at Ysolt's heels.

import "lib/shapes" as shapes;
import "lib/chance" as chance;
import "lib/story" as story;
import "lib/wake" as wake;

seed(1212);

const W = 1200.0;
const H = 1600.0;
const HORIZON = 1190.0;
let YSOLT = vec2(150, 1502);
const K = 1.8;
let HEAD = vec2(790, 300);
let HEART = vec2(790, 640);
const MAZE = 340.0;
const MAZE_R = 163.0;

let secrets = chain("wake").run();
let maze = secrets.get("maze.maze").value();
let moons = story::moon_digits(story::halo_key());

// ---- her shape ----

let body_pts = [
	vec2(768, 352), vec2(764, 394), vec2(700, 406), vec2(612, 426), vec2(586, 474), vec2(600, 566), vec2(646, 700), vec2(690, 806),
	vec2(672, 884), vec2(620, 1000), vec2(560, 1120), vec2(516, 1198), vec2(1064, 1198), vec2(1012, 1100), vec2(952, 982),
	vec2(906, 884), vec2(890, 806), vec2(934, 700), vec2(980, 566), vec2(994, 474), vec2(968, 426), vec2(880, 406), vec2(816, 394), vec2(812, 352),
];
let body = shapes::closed(shapes::loop_curve(body_pts, 4));
// her arms down, her hands held either side of her heart
let arm_l = [vec2(606, 440), vec2(570, 560), vec2(590, 680), vec2(648, 770)];
let arm_r = [vec2(974, 440), vec2(1010, 560), vec2(990, 680), vec2(932, 770)];
let arm_w = [44.0, 36.0, 30.0, 24.0];
let arms = new_path().append(shapes::closed(shapes::tube(arm_l, arm_w))).append(shapes::closed(shapes::tube(arm_r, arm_w)));
// hands, fingers reaching toward her heart but not into it
fn hand(at, toward_, side) {
	let d = (toward_ - at).normalized();
	let n = vec2(-d.y, d.x) * side;
	let p = new_path();
	p.append(wake::oval(at, 16.0, 0.8).rotate_around(at, d.angle()));
	for f in 0..4 {
		let base = at + d * 10.0 + n * (-9.0 + 6.0 * f);
		let tip = base + d.rotated(side * (0.25 - 0.14 * f)) * (if f == 1 || f == 2 { 30.0 } else { 24.0 });
		p.append(shapes::closed(shapes::tube([base, (base + tip) / 2.0 + n * 2.0, tip], [6.0, 5.0, 3.0])));
	}
	p.append(shapes::closed(shapes::tube([at - n * 10.0, at - n * 16.0 + d * 12.0, at - n * 14.0 + d * 22.0], [7.0, 6.0, 3.5])));
	p
}
let hands = new_path().append(hand(arm_l[3], HEART, 1.0)).append(hand(arm_r[3], HEART, -1.0));
let face = wake::oval(HEAD, 50.0, 1.3);
let neck = shapes::closed(shapes::tube([HEAD + vec2(0, 40), HEAD + vec2(0, 100)], [44.0, 52.0]));

// the train, back over the water to Ysolt's heels
let train_top = [vec2(560, 1186), vec2(430, 1252), vec2(318, 1346), vec2(226, 1446), vec2(150, 1500), vec2(126, 1506)];
let train_bottom = [vec2(140, 1510), vec2(238, 1478), vec2(330, 1430), vec2(500, 1350), vec2(720, 1282), vec2(960, 1222), vec2(1062, 1196)];
let train = shapes::closed(shapes::curve(train_top, 6) + shapes::curve(train_bottom, 6));

let heart_at = |g| wake::disc(HEART, MAZE_R + 8.0 + g);
let bare_at = |g| heart_at.call(g);

// ---- the night ----

let sky = new_canvas();
wake::wash_bare(sky, wake::rect(-30, -30, W + 30, HORIZON + 16), new_path(), bare_at, wake::indigo(), #{ w: 42.0 });
wake::wash_bare(sky, wake::rect(-30, -30, W + 30, 660), new_path(), bare_at, wake::night(), #{ w: 42.0, gap: 24.0, lo: 0.45, hi: 0.75 });
let stars = new_path();
for k in 0..140 {
	let p = vec2(W * chance::of(4, k, 1), 20 + 1140 * chance::of(4, k, 2) * chance::of(4, k, 5));
	if p.x < 430 && p.y > 200 { continue; }
	stars.append(new_circle(p, if chance::of(4, k, 3) > 0.9 { 1.8 } else { 1.0 }));
}
stars.erase_inside(heart_at.call(30.0), #{ fill_rule: "nonzero" });
sky.add(stars, wake::even(wake::cold(), "Ink Pen", 1.6, 0.6, 0.9));
wake::far_moon(sky, vec2(1110, 1110), 26.0);

let water = new_canvas();
wake::wash_bare(water, wake::rect(-30, HORIZON + 2, W + 30, H + 30), new_path(), bare_at, wake::sea(), #{ w: 32.0 });
wake::wash(water, wake::rect(-30, 1400, W + 30, H + 30), new_path(), wake::night(), #{ w: 32.0, gap: 24.0, lo: 0.35, hi: 0.6 });
let ripples = new_path();
for k in 0..220 {
	let y = HORIZON + 6 + (H - HORIZON) * chance::of(6, k, 1);
	let depth = (y - HORIZON) / (H - HORIZON);
	let x = -20 + (W + 40) * chance::of(6, k, 2);
	let len = 8 + 50 * depth * chance::of(6, k, 3);
	ripples.append(new_line(vec2(x - len, y), vec2(x + len, y + 1)));
}
ripples.erase_inside(train, #{ fill_rule: "nonzero" });
water.add(ripples, wake::tapered(wake::glow(), "Ink Pen", 1.4, 0.2, 0.8));

// ---- her halo of moons, two faces a letter, read left to right ----

let halo_c = new_canvas();
let HC = HEAD + vec2(0, -20);
let HR = 205.0;
wake::halo(halo_c, HC, HR - 30.0, HR + 30.0, 3, wake::teal(), 1.0, #{ strength: 0.2 });
halo_c.add(new_polyline(shapes::arc_points(HC, HR, PI() + 0.12, 2.0 * PI() - 0.12, 60)), wake::even(wake::gold(), "Ink Pen", 0.7, 0.6, 0.85));
halo_c.add(new_polyline(shapes::arc_points(HC, HR + 26.0, PI() + 0.2, 2.0 * PI() - 0.2, 60)), wake::tapered(wake::gilt(), "Ink Pen", 0.5, 0.3, 0.75));
for (d, i) in moons {
	let a = PI() + 0.22 + (PI() - 0.44) * i / (moons.len() - 1);
	let at = HC + shapes::polar(a) * HR;
	wake::halo(halo_c, at, 24.0, 40.0, 2, wake::glow(), 1.0, #{ strength: 0.3 });
	wake::moon_face(halo_c, at, 24.0, d, wake::gold());
}

// ---- her crown of black glass ----

let crown = new_canvas();
let spikes = new_path();
let facets = new_path();
for j in 0..11 {
	if j == 5 { continue; }
	let a = -PI() / 2.0 + (j - 5) * 0.19;
	let base = HEAD + shapes::polar(a) * 44.0 + vec2(0, -14);
	let len = 60.0 + 90.0 * (1.0 - ((j - 5).abs() / 5.0)) * (0.7 + 0.3 * chance::of(41, j, 1));
	let d = shapes::polar(a + 0.06 * (chance::of(41, j, 2) - 0.5));
	let n = vec2(-d.y, d.x);
	let w = 8.0 + 6.0 * (1.0 - (j - 5).abs() / 5.0);
	let tip = base + d * len;
	spikes.append(shapes::closed([base + n * w, base + d * (len * 0.7) + n * (w * 0.7), tip, base + d * (len * 0.6) - n * (w * 0.8), base - n * w]));
	facets.append(new_polyline([base + n * (w * 0.15), base + d * (len * 0.66) + n * (w * 0.1), tip]));
}
let band = shapes::closed(shapes::tube(shapes::arc_points(HEAD + vec2(0, -14), 46.0, -PI() / 2.0 - 1.05, -PI() / 2.0 + 1.05, 16), [12.0, 12.0, 12.0, 12.0, 12.0, 12.0, 12.0, 12.0, 12.0, 12.0, 12.0, 12.0, 12.0, 12.0, 12.0, 12.0]));
wake::velvet(crown, new_path().append(spikes).append(band), new_path(), wake::night(), #{ w: 4.0 });
crown.add(spikes, wake::even(wake::glow(), "Ink Pen", 0.6, 0.6, 0.85));
crown.add(facets, wake::tapered(wake::song(), "Ink Pen", 0.5, 0.3, 0.8));
crown.add(band, wake::even(wake::gold(), "Ink Pen", 0.7, 0.7, 0.9));
let piece = wake::shard(story::shard_of("veiled"), HEAD + vec2(0, -122), 44.0, 0.0, story::piece_letter("veiled"));

// ---- her, the dark between the stars ----

let her_c = new_canvas();
let all_of_her = new_path().append(body).append(arms).append(hands).append(neck).append(face).append(train);
wake::velvet(her_c, all_of_her, heart_at.call(6.0), "#04060a", #{ w: 7.0 });
// the stars in her
let in_her = new_path();
for k in 0..420 {
	let p = vec2(500 + 600 * chance::of(43, k, 1), 340 + 880 * chance::of(43, k, 2));
	if (p - HEART).length() < MAZE_R + 24.0 { continue; }
	if new_circle(p, 0.5).erase_outside(new_path().append(body).append(arms), #{ fill_rule: "nonzero" }).is_empty { continue; }
	in_her.append(new_circle(p, if chance::of(43, k, 3) > 0.92 { 1.8 } else { 0.9 }));
}
for k in 0..90 {
	let t = chance::of(47, k, 1);
	let a = shapes::curve(train_top, 6);
	let b = shapes::curve(train_bottom, 6);
	let i = (t * (a.len() - 1)).to_int();
	let top = a[i];
	let bottom = b[b.len() - 1 - ((t * (b.len() - 1)).to_int())];
	let p = top + (bottom - top) * (0.15 + 0.7 * chance::of(47, k, 2));
	in_her.append(new_circle(p, if chance::of(47, k, 3) > 0.9 { 1.6 } else { 0.8 }));
}
her_c.add(in_her, wake::even(wake::cold(), "Ink Pen", 1.4, 0.6, 0.9));
// her edge, faintly lit, and the train's
let edge = new_path().append(new_polyline(shapes::curve(train_top, 6))).append(body).append(arms).append(hands).append(face).append(neck);
edge.erase_inside(heart_at.call(2.0), #{ fill_rule: "nonzero" });
her_c.add(edge, wake::even(wake::glow(), "Ink Pen", 0.7, 0.4, 0.8));
wake::halo(her_c, HEAD, 60.0, 120.0, 3, wake::teal(), 1.2, #{ strength: 0.16 });
// the veins of light, all running to her heart
let veins = new_path();
let starts = [arm_l[3] + vec2(-8, 16), arm_r[3] + vec2(8, 16), vec2(600, 1170), vec2(700, 1180), vec2(880, 1180), vec2(1010, 1170), HEAD + vec2(0, 60), vec2(640, 470)];
for (s0, i) in starts {
	let end = HEART + (s0 - HEART).normalized() * (MAZE_R + 10.0);
	let mid = (s0 + end) / 2.0 + vec2(30.0 * (chance::of(53, i, 1) - 0.5), 20.0 * (chance::of(53, i, 2) - 0.5));
	let pts = shapes::curve([s0, mid, end], 8);
	veins.append(new_polyline(pts));
	for b in 0..3 {
		let q = pts[2 + b * 4];
		let off = vec2(18.0 * (chance::of(53, i * 3 + b, 3) - 0.5), 26.0 * (chance::of(53, i * 3 + b, 4) - 0.2));
		veins.append(new_polyline(shapes::curve([q, q + off * 0.5 + vec2(6, 0), q + off], 3)));
	}
}
veins.erase_inside(heart_at.call(4.0), #{ fill_rule: "nonzero" });
her_c.add(veins, wake::tapered(wake::song(), "Ink Pen", 0.9, 0.2, 0.85));
// the gold vein, from her left shoulder into the gap in her heart's rim
let gap_turn = (maze.entrance + 0.5) / maze.sectors[maze.sectors.len() - 1];
let gap_a = -PI() / 2.0 + 2.0 * PI() * gap_turn;
let gap_at = HEART + shapes::polar(gap_a) * (MAZE_R + 4.0);
let gold_vein = shapes::curve([arm_r[0] + vec2(-14, 6), vec2(930, 470), gap_at + shapes::polar(gap_a) * 30.0, gap_at], 8);
her_c.add(new_polyline(gold_vein), wake::tapered(wake::gold(), "Ink Pen", 1.3, 0.4, 0.95));

// her face under the veil: shut eyes, weeping
let face_c = new_canvas();
let feat = new_path();
for s in [-1.0, 1.0] {
	let e = HEAD + vec2(s * 19.0, -6.0);
	feat.append(new_polyline(shapes::curve([e + vec2(-13, 0), e + vec2(0, 5), e + vec2(13, 0)], 4)));
	for l in 0..5 { feat.append(new_line(e + vec2(-8 + l * 4, 4.0), e + vec2(-9 + l * 4.4, 10))); }
	feat.append(new_polyline(shapes::curve([e + vec2(-14, -12), e + vec2(0, -17), e + vec2(14, -12)], 4)));
}
feat.append(new_polyline(shapes::curve([HEAD + vec2(-2, 2), HEAD + vec2(-4, 24), HEAD + vec2(3, 28)], 3)));
feat.append(new_polyline(shapes::curve([HEAD + vec2(-13, 44), HEAD + vec2(0, 48), HEAD + vec2(13, 44)], 3)));
feat.append(new_polyline(shapes::curve([HEAD + vec2(-9, 41), HEAD + vec2(0, 39), HEAD + vec2(9, 41)], 3)));
face_c.add(feat, wake::even(wake::glow(), "Ink Pen", 0.6, 0.6, 0.85));
let tears = new_path();
for s in [-1.0, 1.0] {
	let e = HEAD + vec2(s * 19.0, 4.0);
	tears.append(new_polyline(shapes::curve([e, e + vec2(s * 2.0, 22), e + vec2(s * 1.0, 46), e + vec2(s * 4.0, 70)], 4)));
	tears.append(wake::disc(e + vec2(s * 4.0, 78), 2.2));
}
face_c.add(tears, wake::tapered(wake::song(), "Ink Pen", 0.9, 0.4, 0.95));
// the veil, fine as smoke, over her face and down to her shoulders
let veil = new_canvas();
let veil_top = HEAD + vec2(0, -30);
let folds = new_path();
for k in 0..34 {
	let u = -1.0 + 2.0 * k / 33.0;
	let top = veil_top + vec2(u * 46.0, 0);
	let low = vec2(HEAD.x + u * 176.0, 470.0 - 26.0 * (1.0 - u * u) + 8.0 * (k % 2));
	folds.append(new_polyline(shapes::curve([top, (top + low) / 2.0 + vec2(u * 16.0, 0), low], 5)));
}
folds.erase_inside(heart_at.call(4.0), #{ fill_rule: "nonzero" });
veil.add(folds, wake::tapered(wake::bone(), "Ink Pen", 0.45, 0.25, 0.6));
let hem = [];
for k in 0..=40 {
	let u = -1.0 + 2.0 * k / 40.0;
	hem.push(vec2(HEAD.x + u * 176.0, 470.0 - 26.0 * (1.0 - u * u) + 8.0 * ((k * 34 / 40) % 2)));
}
let hem_line = new_polyline(shapes::curve(hem, 2));
veil.add(new_path().append(hem_line).erase_inside(heart_at.call(4.0), #{ fill_rule: "nonzero" }), wake::even(wake::glow(), "Ink Pen", 0.7, 0.5, 0.85));

// ---- her heart, Luned's: clear as ice, turning; the way in spells it ----

let heart_c = new_canvas();
wake::halo(heart_c, HEART, MAZE_R + 12.0, MAZE_R + 70.0, 4, wake::song(), 1.0, #{ strength: 0.3 });
let drawn = illustration("circular_maze", #{ size: MAZE, glyph_size: 22.0 }).run(#{
	maze: maze,
	wall_style: #{ style: wake::even(wake::teal(), "Ink Pen", 0.9, 0.75, 0.9) },
	heart_style: #{ style: wake::even(wake::glow(), "Ink Pen", 0.9, 0.75, 0.9) },
	symbol_set: symbol_set("heart_letters", #{ color: wake::card_ink(), size: 22.0 }),
})[0];
heart_c.add(drawn.translate_by(HEART - vec2(MAZE / 2.0, MAZE / 2.0)));
heart_c.add(wake::disc(HEART, MAZE_R + 8.0), wake::even(wake::glow(), "Ink Pen", 0.8, 0.6, 0.85));
// turning
let turning = new_path();
for k in 0..6 {
	let a = k * PI() / 3.0 + 0.3;
	turning.append(new_polyline(shapes::arc_points(HEART, MAZE_R + 22.0 + 6.0 * (k % 2), a, a + 0.5, 8)));
}
heart_c.add(turning, wake::tapered(wake::song(), "Ink Pen", 0.8, 0.2, 0.8));

// ---- Ysolt at the quay's end; the train ends at her heels ----

let quay = wake::quay(246.0, 1500.0);
let train_end = new_canvas();
let tail = shapes::closed(shapes::curve([vec2(262, 1466), vec2(200, 1490), vec2(150, 1500), vec2(126, 1506), vec2(140, 1510), vec2(206, 1500), vec2(270, 1484)], 4));
wake::velvet(train_end, tail, new_path(), "#04060a", #{ w: 4.0 });
let her = wake::ysolt(YSOLT, K);

// ---- her writing ----

let words = new_canvas();
words.add(wake::heading(story::night("veiled"), story::name("veiled"), vec2(80, 96)));
words.add(wake::notes(story::text("veiled"), story::song("veiled"), vec2(74, 248), 330, 24.0));
let folio = wake::folio(story::page_number("veiled"), vec2(1128, 68));

let page = new_page(#{ name: "veiled", size: vec2(W, H) });
let all = new_canvas();
all.add(sky).add(water).add(halo_c).add(her_c).add(face_c).add(veil).add(crown).add(piece.canvas).add(heart_c).add(quay).add(train_end).add(her).add(words).add(folio);
page.add(all);
journal_entry.add(page);
