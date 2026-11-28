// The first night: the Unwound. A ribbon wound round and round on
// nothing, in the shape of a hooded woman, the night showing through it
// between the windings and the far side of its windings dim inside; where
// her face should be the ribbon is wound so tight it shows the face that
// is not there, and at its crown, wound in like a jewel, a piece of the
// moon. As it walks it comes undone: its end trails out over the water to
// Ysolt, written all along (a scytale's strip, to wind on the Weaver's
// spindle), and the very end, which it left her, is tied in five knots
// (the Weaver's hour).

import "lib/shapes" as shapes;
import "lib/chance" as chance;
import "lib/story" as story;
import "lib/wake" as wake;

seed(223);

let secrets = chain("wake").run();
// the piece of her wound in at its brow, in the hood's dark
let piece = wake::shard(story::shard_of("unwound"), vec2(781, 208), 50.0, -0.2, story::piece_letter("unwound"));
let strip_text = secrets.text("strip.cipher_text");

const W = 1200.0;
const H = 1600.0;
const HORIZON = 1004.0;
const CX = 780.0;
let FACE = vec2(780, 318);
const FRX = 56.0;
const FRY = 70.0;
let YSOLT = vec2(196, 1502);

// The figure's middle and half its width at a height.
fn mid_x(y) { global::CX + 12.0 * (y / 210.0).sin() }
fn half_w(y) {
	let t = [[176.0, 0.0], [196.0, 42.0], [236.0, 80.0], [300.0, 94.0], [356.0, 100.0], [396.0, 140.0], [440.0, 150.0], [520.0, 138.0], [640.0, 106.0], [760.0, 126.0], [900.0, 148.0], [1000.0, 160.0], [1090.0, 172.0]];
	for k in 0..t.len() - 1 {
		if y <= t[k + 1][0] {
			let f = (y - t[k][0]) / (t[k + 1][0] - t[k][0]);
			return t[k][1] + (t[k + 1][1] - t[k][1]) * f;
		}
	}
	t[t.len() - 1][1]
}
// A winding's arc across the figure at height y, from x0 to x1 of its
// width (-1 to 1), its front bowed down (or the back, up), n points.
fn winding(y, x0, x1, front, n) {
	let c = mid_x(y);
	let w = half_w(y);
	let bow = if front { 0.2 } else { -0.16 };
	let tilt = if front { 7.0 } else { -5.0 };
	let pts = [];
	for j in 0..=n {
		let u = x0 + (x1 - x0) * j / n;
		pts.push(vec2(c + w * u, y + w * bow * (1.0 - u * u) + tilt * u));
	}
	pts
}

// ---- the night ----

let sky = new_canvas();
wake::wash(sky, wake::rect(-30, -30, W + 30, HORIZON + 16), new_path(), wake::indigo(), #{ w: 42.0 });
wake::wash(sky, wake::rect(-30, -30, W + 30, 560), new_path(), wake::night(), #{ w: 42.0, gap: 24.0, lo: 0.45, hi: 0.75 });
wake::haze(sky, [vec2(-60, HORIZON - 36), vec2(W + 60, HORIZON - 30)], 150.0, wake::teal(), 0.45);
let stars = new_path();
for k in 0..80 {
	let p = vec2(W * chance::of(4, k, 1), 30 + 900 * chance::of(4, k, 2) * chance::of(4, k, 5));
	if p.x < 500 && p.y > 200 && p.y < 820 { continue; }
	if (p.x - CX).abs() < 200 && p.y > 150 { continue; }
	stars.append(new_circle(p, if chance::of(4, k, 3) > 0.9 { 1.8 } else { 1.0 }));
}
sky.add(stars, wake::even(wake::cold(), "Ink Pen", 1.6, 0.6, 0.9));
wake::far_moon(sky, vec2(330, 912), 40.0);

let far = new_canvas();
let hills = [vec2(-30, HORIZON + 4)];
for j in 0..=80 {
	let x = -30 + (W + 60) * j / 80.0;
	hills.push(vec2(x, HORIZON - 3 - 10 * (x * 0.009 + 0.6).sin().abs() - 3 * (x * 0.05).sin()));
}
hills.push(vec2(W + 30, HORIZON + 4));
wake::velvet(far, shapes::closed(hills), new_path(), wake::night(), #{ w: 6.0 });

// ---- the water ----

let water = new_canvas();
wake::wash(water, wake::rect(-30, HORIZON + 2, W + 30, H + 30), new_path(), wake::sea(), #{ w: 32.0 });
wake::wash(water, wake::rect(-30, 1300, W + 30, H + 30), new_path(), wake::night(), #{ w: 32.0, gap: 24.0, lo: 0.35, hi: 0.6 });
let ripples = new_path();
let gold_ripples = new_path();
for k in 0..340 {
	let y = HORIZON + 8 + (H - HORIZON) * chance::of(6, k, 1);
	let depth = (y - HORIZON) / (H - HORIZON);
	let x = -20 + (W + 40) * chance::of(6, k, 2);
	let len = 8 + 50 * depth * chance::of(6, k, 3);
	if (x - CX).abs() < 120 + 60 * depth && y < 1300 && chance::of(6, k, 4) > 0.35 {
		gold_ripples.append(new_line(vec2(x - len, y), vec2(x + len, y + 1)));
	} else {
		ripples.append(new_line(vec2(x - len, y), vec2(x + len, y + 1)));
	}
}
water.add(ripples, wake::tapered(wake::glow(), "Ink Pen", 1.6, 0.2, 0.8));
water.add(gold_ripples, wake::tapered(wake::gold(), "Ink Pen", 2.0, 0.3, 0.9));

// ---- the Unwound ----

let figure = new_canvas();
wake::halo(figure, vec2(CX, 560), 120.0, 440.0, 6, wake::gilt(), 0.9, #{ strength: 0.14 });
// the far side of its wrappings, dim, seen between the falls of ribbon
for b in [[676.0, 888.0, 556.0, 30.0], [624.0, 956.0, 878.0, 44.0], [560.0, 1000.0, 990.0, 40.0]] {
	let x0 = b[0]; let x1 = b[1]; let y0 = b[2]; let m = (x0 + x1) / 2.0; let h = (x1 - x0) / 2.0;
	wake::ribbon(figure, [vec2(x0, y0), vec2(m - h * 0.55, y0 - b[3] * 0.8), vec2(m, y0 - b[3]), vec2(m + h * 0.55, y0 - b[3] * 0.8), vec2(x1, y0)], #{ w: 24.0, dim: true });
}
// the hood's dark, the face wound in it
wake::velvet(figure, wake::oval(FACE + vec2(0, -12), FRX + 30.0, (FRY + 58.0) / (FRX + 30.0)), new_path(), wake::night(), #{ w: 7.0 });
// the falls of the gown: from the shoulders, gathered at the waist,
// flaring to the water
let falls = [
	[[vec2(740, 720), vec2(650, 860), vec2(540, 990), vec2(452, 1064)], 50.0, -1.1, 0.5],
	[[vec2(830, 720), vec2(924, 856), vec2(1030, 984), vec2(1108, 1060)], 50.0, 1.2, 0.6],
	[[vec2(688, 486), vec2(718, 600), vec2(738, 700), vec2(694, 860), vec2(604, 982), vec2(526, 1062)], 58.0, 0.8, 0.2],
	[[vec2(874, 486), vec2(846, 600), vec2(830, 700), vec2(878, 860), vec2(962, 980), vec2(1044, 1060)], 56.0, -0.7, 0.3],
	[[vec2(744, 470), vec2(754, 600), vec2(762, 700), vec2(742, 862), vec2(704, 982), vec2(662, 1068)], 50.0, -0.9, 0.1],
	[[vec2(818, 470), vec2(812, 600), vec2(806, 700), vec2(826, 862), vec2(852, 982), vec2(874, 1070)], 50.0, 1.0, -0.2],
];
for f in falls { wake::ribbon(figure, f[0], #{ w: f[1], turns: f[2], twist: f[3] }); }
// its wrappings round and round on nothing, the lowest coming loose
wake::ribbon(figure, [vec2(676, 556), vec2(730, 580), vec2(782, 588), vec2(836, 580), vec2(888, 556)], #{ w: 34.0, turns: 0.3 });
wake::ribbon(figure, [vec2(712, 694), vec2(748, 712), vec2(786, 718), vec2(824, 712), vec2(860, 694)], #{ w: 30.0, turns: -0.2 });
wake::ribbon(figure, [vec2(624, 878), vec2(704, 914), vec2(792, 926), vec2(880, 912), vec2(956, 872)], #{ w: 40.0, turns: -0.4 });
wake::ribbon(figure, [vec2(560, 990), vec2(672, 1030), vec2(792, 1040), vec2(910, 1024), vec2(990, 972), vec2(1024, 904)], #{ w: 34.0, turns: 0.9, end: "swallow" });
// the hood: two falls over the head, meeting at its peak, the peak's end
// streaming back
wake::ribbon(figure, [vec2(700, 540), vec2(674, 430), vec2(668, 320), vec2(688, 228), vec2(730, 176), vec2(778, 154)], #{ w: 62.0, turns: 0.22, twist: -0.3 });
wake::ribbon(figure, [vec2(866, 540), vec2(890, 430), vec2(894, 320), vec2(872, 230), vec2(828, 178), vec2(778, 154)], #{ w: 58.0, turns: -0.18, twist: 0.35 });
wake::ribbon(figure, [vec2(778, 156), vec2(806, 124), vec2(856, 108), vec2(916, 114), vec2(968, 96)], #{ w: 48.0, turns: 0.65, end: "swallow" });
// loose ends lifting off its shoulders like flame
for f in [
	[[vec2(690, 470), vec2(626, 430), vec2(582, 350), vec2(572, 262), vec2(606, 172)], 46.0, 0.9],
	[[vec2(676, 560), vec2(602, 560), vec2(544, 502), vec2(514, 424), vec2(524, 342)], 36.0, -1.2],
	[[vec2(876, 470), vec2(944, 420), vec2(990, 332), vec2(996, 240), vec2(1046, 168)], 46.0, -0.8],
	[[vec2(890, 580), vec2(980, 570), vec2(1050, 502), vec2(1090, 422), vec2(1098, 334)], 36.0, 1.3],
	[[vec2(884, 690), vec2(966, 700), vec2(1040, 662), vec2(1112, 620)], 28.0, 0.8],
] { wake::ribbon(figure, f[0], #{ w: f[1], turns: f[2], end: "swallow" }); }
// the face that is not there: the ribbon wound tight over brow, eyes,
// nose, lips and chin, each turn bent by what it covers
let face = new_path();
let shade = new_path();
let fy = FACE.y - FRY + 6.0;
while fy < FACE.y + FRY - 4.0 {
	let t = (fy - FACE.y) / FRY;
	let rx = FRX * (1.0 - t * t).max(0.0).sqrt() * (if t > 0.35 { 1.0 - (t - 0.35) * 0.5 } else { 1.0 });
	let pts = [];
	for j in 0..=24 {
		let u = -1.0 + j / 12.0;
		let x = rx * u;
		let d = rx * 0.12 * (1.0 - u * u);
		if t > -0.38 && t < -0.12 { d -= 5.0 * (-((x.abs() - 20.0) / 8.0) * ((x.abs() - 20.0) / 8.0)).exp(); }
		if t > -0.25 && t < 0.28 { d += 7.0 * (-(x / 7.0) * (x / 7.0)).exp() * (1.0 - ((t - 0.02) / 0.27).abs()); }
		if t > 0.38 && t < 0.56 { d += 3.0 * (-(x / 16.0) * (x / 16.0)).exp(); }
		pts.push(vec2(FACE.x + x, fy + d));
	}
	face.append(shapes::shape(shapes::tube(pts, [7.5, 7.5])));
	shade.append(new_polyline(pts.extract(0, 4)));
	shade.append(new_polyline(pts.extract(21, 4)));
	fy += 9.5;
}
wake::gold_leaf(figure, face, #{ leaf: 2.4, edge: 0.7 });
figure.add(shade, wake::even(wake::bronze(), "Ink Pen", 4.5, 0.55, 0.8));
// shut lids, the shadow under the brow, the line of the lips
let lids = new_path();
for s in [-1.0, 1.0] {
	let e = FACE + vec2(s * 22.0, -16.0);
	lids.append(new_polyline(shapes::curve([e + vec2(-10, -1), e + vec2(0, 4), e + vec2(10, -1)], 4)));
}
lids.append(new_polyline(shapes::curve([FACE + vec2(-11, 32), FACE + vec2(-4, 34), FACE + vec2(0, 33), FACE + vec2(4, 34), FACE + vec2(11, 32)], 3)));
lids.append(new_polyline(shapes::curve([FACE + vec2(5, -8), FACE + vec2(7, 6), FACE + vec2(3, 14)], 3)));
figure.add(lids, wake::tapered("#2a1606", "Ink Pen", 2.4, 0.4, 0.95));

// ---- its end over the water, written all along, to her hand ----

let ribbon_c = new_canvas();
wake::ribbon(ribbon_c, [vec2(650, 1058), vec2(606, 1120), vec2(566, 1200), vec2(592, 1268)], #{ w: 30.0, turns: 1.0, leaf: 0.0 });
let course = shapes::curve([vec2(592, 1268), vec2(660, 1326), vec2(860, 1362), vec2(1040, 1400), vec2(1090, 1478), vec2(960, 1540), vec2(700, 1530), vec2(480, 1500), vec2(330, 1470)], 18);
// lengths along the course
let along = [0.0];
for j in 1..course.len() { along.push(along[j - 1] + (course[j] - course[j - 1]).length()); }
let total = along[course.len() - 1];
let at_length = |d| {
	let j = 1;
	while j < course.len() - 1 && along[j] < d { j += 1; }
	let f = (d - along[j - 1]) / (along[j] - along[j - 1]);
	#{ position: course[j - 1] + (course[j] - course[j - 1]) * f, angle: (course[j] - course[j - 1]).angle() }
};
ribbon_c.add(new_polyline(course), wake::even(wake::night(), "Airbrush", 70.0, 0.3, 0.45));
let band = shapes::shape(shapes::tube(course, [30.0, 30.0]));
wake::gold_leaf(ribbon_c, band, #{ leaf: 0.0, edge: 1.4 });
let hems = new_path();
hems.append(new_polyline(shapes::offset(course, 11.0)));
hems.append(new_polyline(shapes::offset(course, -11.0)));
ribbon_c.add(hems, wake::even(wake::bronze(), "Ink Pen", 0.9, 0.5, 0.75));
// the letters, from the knotted end (hers) back toward it, a step apart
let n = strip_text.len();
let step = 18.6;
let start = total - 40.0;
let letters = new_canvas();
let ink = #{ style: wake::even("#1c1006", "Ink Pen", 1.8, 0.85, 0.95), type: new_type_style(glyphset("plain"), 21.0) };
for i in 0..n {
	let q = at_length.call(start - i * step);
	letters.add(write_at(strip_text.sub_string(i, 1), q.position, ink + #{ turn: q.angle + PI() }));
}
ribbon_c.add(letters);
// the very end: narrowed to a cord, five knots, in her hand
let tail_at = [vec2(330, 1470), vec2(302, 1446), vec2(274, 1420), vec2(248, 1400), vec2(224, 1388)];
let tail = shapes::curve(tail_at, 8);
ribbon_c.add(shapes::shape(shapes::tube(tail_at, [24.0, 14.0, 9.0, 8.0, 6.0])).hatch(1.6, #{ angle: [0.3] }), wake::even(wake::gold(), "Ink Pen", 2.0, 0.8, 0.95));
let knots = new_path();
for j in 0..5 {
	let q = tail[6 + j * 6];
	knots.append(wake::oval(q, 6.0, 0.9));
	knots.append(new_polyline(shapes::curve([q + vec2(-6, 4), q + vec2(0, -3), q + vec2(6, 4)], 3)));
}
ribbon_c.add(knots, wake::even("#3a2408", "Ink Pen", 1.8, 0.7, 0.95));

// ---- Ysolt at the quay's foot, the end of it in her hand; no shadow ----

let quay = new_canvas();
let stone = shapes::closed([vec2(-30, 1500), vec2(246, 1494), vec2(284, 1540), vec2(266, H + 30), vec2(-30, H + 30)]);
wake::velvet(quay, stone, new_path(), "#0c1118", #{ w: 7.0 });
let courses = new_path();
for yy in [1520.0, 1552.0, 1584.0] { courses.append(new_line(vec2(-30, yy), vec2(256 + (yy - 1500) * 0.3, yy - 2))); }
quay.add(courses, wake::tapered(wake::teal(), "Ink Pen", 1.4, 0.3, 0.7));
quay.add(new_polyline([vec2(-30, 1501), vec2(246, 1495), vec2(284, 1540)]), wake::tapered(wake::glow(), "Ink Pen", 2.2, 0.5, 0.9));
// a bollard on the quay, its shadow thrown from the ribbon's gold
let bollard = shapes::closed(shapes::loop_curve([vec2(60, 1500), vec2(58, 1466), vec2(66, 1456), vec2(84, 1456), vec2(92, 1466), vec2(90, 1500)], 5));
wake::velvet(quay, bollard, new_path(), "#140f0c", #{ w: 4.0 });
quay.add(new_line(vec2(88, 1494), vec2(88, 1462)), wake::tapered(wake::bronze(), "Rough Ink", 2.4, 0.4, 0.9));
for k in 0..5 {
	let t0 = k / 5.0;
	quay.add(new_line(vec2(70 - 120 * t0, 1500 + 6 * t0), vec2(70 - 120 * (t0 + 0.2), 1500 + 6 * (t0 + 0.2))), new_style(new_brush_style(wake::night(), "Airbrush", 22.0 + 10.0 * t0, #{ min_pressure: 0.8 * (1.0 - t0 * 0.8), max_pressure: 0.9 * (1.0 - t0 * 0.8), pressure_profile: "constant" }), new_handwriting_style()));
}
let her = new_canvas();
let f = YSOLT;
let at = |x, y| f + vec2(x, y) * 1.8;
wake::halo(her, f + vec2(0, -90), 40.0, 170.0, 4, wake::glow(), 0.9, #{ strength: 0.3 });
let dress = shapes::closed(shapes::loop_curve([at.call(-8, -86), at.call(8, -86), at.call(10, -64), at.call(18, -30), at.call(26, -2), at.call(0, 2), at.call(-25, 0), at.call(-15, -30), at.call(-9, -64)], 6));
let hair = shapes::closed(shapes::loop_curve([at.call(-8, -104), at.call(5, -106), at.call(9, -96), at.call(6, -86), at.call(1, -70), at.call(-5, -54), at.call(-11, -64), at.call(-11, -86)], 6));
let her_head = wake::oval(at.call(1, -96), 8.0 * 1.8, 1.2);
let arm = shapes::shape(shapes::tube([at.call(7, -82), at.call(14, -68), at.call(15, -64)], [6.0 * 1.8, 5.0 * 1.8, 4.0 * 1.8]));
wake::velvet(her, new_path().append(dress).append(hair).append(her_head).append(arm), new_path(), wake::night(), #{ w: 3.6 });
let lit_edge = new_path();
lit_edge.append(new_polyline(shapes::curve([at.call(10, -64), at.call(18, -30), at.call(26, -2)], 4)));
lit_edge.append(new_polyline(shapes::curve([at.call(5, -106), at.call(9, -96), at.call(6, -86)], 4)));
her.add(lit_edge, wake::tapered(wake::gold(), "Ink Pen", 1.8, 0.3, 0.85));

// ---- her writing ----

let words_c = new_canvas();
words_c.add(wake::heading(story::night("unwound"), story::name("unwound"), vec2(80, 96)));
words_c.add(wake::notes(story::text("unwound"), story::song("unwound"), vec2(74, 248), 410, 25.0));
let folio = wake::folio(story::page_number("unwound"), vec2(1128, 68));

let page = new_page(#{ name: "unwound", size: vec2(W, H) });
let all = new_canvas();
all.add(sky).add(far).add(water).add(figure).add(piece.canvas).add(ribbon_c).add(quay).add(her).add(words_c).add(folio);
page.add(all);
journal_entry.add(page);
