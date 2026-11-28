// I, the Singer: hooded, faceless, six-armed, sitting on the steps before
// a lit door and playing a cello with a skull for its scroll. Her song is
// cut into the steps below her, a line to a step: the book the sword's
// numbers count into (word, then letter, as the Watcher's stars say),
// its words counted from the top step down.

import "lib/inks" as inks;
import "lib/chance" as chance;
import "lib/shapes" as shapes;
import "lib/leaves" as leaves;
import "lib/engraving" as engraving;
import "lib/undertide" as ut;

const INK = ut::ink();
const INDIGO = ut::indigo();
const TEAL = ut::teal();
const SEA = ut::sea();
const BLOOD = ut::blood();
seed(1501);

let leaf = ut::leaf("singer", 15);
ut::card(leaf, "I", "THE SINGER");
let B = ut::card_box();
let OUT = ut::outside();
let NZ = #{ fill_rule: "nonzero" };

fn limb(pts, widths) { shapes::shape(shapes::tube(pts, widths)) }
fn rect(x0, y0, x1, y1) { shapes::closed([vec2(x0, y0), vec2(x1, y0), vec2(x1, y1), vec2(x0, y1)]) }
// An ink pen in `colour` (a colour or a gradient), `width` wide.
fn pen(colour, width) { new_style(new_brush_style(colour, "Ink Pen", width, #{ min_pressure: 0.55, max_pressure: 0.9, pressure_profile: "constant", color_jitter: 0.04 }), inks::hand(1, 0.0, 0.0)) }
// A pale line just inside an outline's points a..a+n, where light from
// behind catches it.
fn rim(pts, a, n) {
	let c = vec2(0, 0);
	for p in pts { c = c + p; }
	c = c * (1.0 / pts.len());
	let inn = shapes::offset(pts, 3.0);
	let out = shapes::offset(pts, -3.0);
	let pick = if (inn[a] - c).length() < (out[a] - c).length() { inn } else { out };
	shapes::sliver(pick.extract(a, n), 2.4)
}
// A hand from `wrist` along `wy`, `s` its size, its fingers spread
// `spread` and curled `curl`, its thumb on the `th` side (1 or -1).
fn hand(wrist, wy, s, spread, curl, th, sd) {
	let across = vec2(-wy.y, wy.x);
	let shape = new_path();
	let lines = new_path();
	let knuck = wrist + wy * (40.0 * s);
	shape.append(shapes::shape(shapes::loop_curve([wrist - across * (12.0 * s), wrist + across * (12.0 * s), knuck + across * (20.0 * s), knuck + wy * (4.0 * s), knuck - across * (20.0 * s)], 3)));
	for f in 0..4 {
		let root = knuck + across * ((-14.0 + 9.5 * f) * s);
		let fw = (wy + across * ((-0.5 + f / 3.0) * spread)).normalized();
		let bend = across * (curl * (0.6 + 0.4 * chance::either_way(sd, f, 1)));
		let lens = [50.0, 60.0, 56.0, 44.0];
		let fl = lens[f] * s * (0.92 + 0.16 * chance::of(sd, f, 2));
		let j1 = root + fw * (fl * 0.45);
		let w2 = (fw + bend).normalized();
		let j2 = j1 + w2 * (fl * 0.32);
		let w3 = (fw + bend * 2.2).normalized();
		let tip = j2 + w3 * (fl * 0.26);
		shape.append(limb([root, j1, j2, tip], [9.0 * s, 7.4 * s, 6.0 * s, 3.4 * s]));
		lines.append(new_polyline([j1 - across * (3.6 * s), j1 + across * (3.6 * s)]));
	}
	let tw = (wy * 0.3 + across * th).normalized();
	let troot = wrist + wy * (14.0 * s) + across * (th * 10.0 * s);
	shape.append(limb([troot, troot + tw * (26.0 * s), troot + (tw + wy * 0.7).normalized() * (46.0 * s)], [11.0 * s, 8.0 * s, 4.0 * s]));
	#{ shape: shape, lines: lines }
}

// ---- the wall, the door, the steps ----

let LAND = 1050.0;
let STEP0 = 1094.0;
let RISE = 43.0;
let GLOW = vec2(628, 520);
let DOOR = vec2(600, 476);
let RIN = 214.0;
let ROUT = 272.0;
let door = shapes::closed([vec2(DOOR.x - RIN, LAND)] + shapes::arc_points(DOOR, RIN, PI(), 2.0 * PI(), 36) + [vec2(DOOR.x + RIN, LAND)]);
let arch = shapes::closed(shapes::arc_points(DOOR, ROUT, PI(), 2.0 * PI(), 40) + shapes::arc_points(DOOR, RIN, 2.0 * PI(), PI(), 36));
let jambs = rect(DOOR.x - ROUT, DOOR.y, DOOR.x - RIN, LAND).append(rect(DOOR.x + RIN, DOOR.y, DOOR.x + ROUT, LAND));
let caps = rect(DOOR.x - ROUT - 14, DOOR.y - 2, DOOR.x - RIN + 8, DOOR.y + 22).append(rect(DOOR.x + RIN - 8, DOOR.y - 2, DOOR.x + ROUT + 14, DOOR.y + 22));
let frame = new_path().append(arch.copy()).append(jambs.copy()).append(caps.copy());
// its joints and the lit edge round its opening
let joints = new_path();
for k in 1..11 {
	let a = PI() + PI() * k / 11.0;
	joints.append(shapes::sliver([DOOR + shapes::polar(a) * (RIN + 2.0), DOOR + shapes::polar(a) * (ROUT - 2.0)], 2.6));
}
for y in [560.0, 650.0, 740.0, 830.0, 920.0, 1000.0] {
	joints.append(shapes::sliver([vec2(DOOR.x - ROUT + 2, y), vec2(DOOR.x - RIN - 2, y)], 2.6)).append(shapes::sliver([vec2(DOOR.x + RIN + 2, y + 30), vec2(DOOR.x + ROUT - 2, y + 30)], 2.6));
}
let door_lip = shapes::sliver([vec2(DOOR.x - RIN - 5, LAND - 2)] + shapes::arc_points(DOOR, RIN + 5.0, PI(), 2.0 * PI(), 36) + [vec2(DOOR.x + RIN + 5, LAND - 2)], 3.2);
// the brick courses of the wall
let mortar = new_path();
let row = 0;
let y = B.py0 + 10.0;
while y < LAND {
	mortar.append(shapes::sliver([vec2(B.px0 - 10, y), vec2(B.px1 + 10, y + 1.5 * chance::either_way(52, row, 1))], 3.0));
	let x = B.px0 - 40.0 + (if row % 2 == 0 { 0.0 } else { 48.0 });
	while x < B.px1 + 10.0 {
		mortar.append(shapes::sliver([vec2(x, y + 2), vec2(x + 1.5 * chance::either_way(53, row * 30 + x.to_int(), 1), y + 34)], 2.8));
		x += 96.0;
	}
	row += 1;
	y += 36.0;
}
// the landing and the eight steps down, each with a line of her song
let landing = rect(B.px0 - 10, LAND, B.px1 + 10, STEP0);
let treads = new_path();
let risers = new_path();
let song = content("song").split("\n");
let lines = [];
for l in song { if l.len() > 0 { lines.push(l.to_upper()); } }
let words = new_canvas();
let panels = new_path();
for (line, k) in lines {
	let top = STEP0 + RISE * k;
	treads.append(rect(B.px0 - 10, top, B.px1 + 10, top + 7.0));
	risers.append(rect(B.px0 - 10, top + 7.0, B.px1 + 10, top + RISE));
	let written = ut::spaced(line, vec2(600, top + 7.0 + (RISE - 7.0) / 2.0 + 1.0), leaves::figures_hand(21.0, INK), 2.6);
	let wb = written.bounds();
	panels.append(rect(wb.min.x - 16.0, top + 10.0, wb.max.x + 16.0, top + RISE - 3.0));
	words.add(written);
}

// ---- the braziers and their smoke ----

let braziers = new_path();
let embers = new_path();
let braziers_lit = new_path();
let smoke = new_path();
for (x, k) in [196.0, 1004.0] {
	let c = vec2(x, LAND - 44.0);
	braziers.append(shapes::closed(shapes::arc_points(c, 56.0, 0.0, PI(), 18).map(|q| vec2(q.x, c.y + (q.y - c.y) * 0.5))));
	for d in [-30.0, 0.0, 30.0] { braziers.append(limb([c + vec2(d * 0.8, 20), vec2(x + d * 1.2, LAND)], [7.0, 5.0])); }
	braziers_lit.append(shapes::sliver([c + vec2(-54, 2), c + vec2(54, 2)], 3.0));
	embers.append(shapes::shape(shapes::loop_curve([c + vec2(-46, 0), c + vec2(-24, -12), c + vec2(0, -16), c + vec2(26, -12), c + vec2(46, 0)], 4)));
	let lean = if k == 0 { 70.0 } else { -70.0 };
	for j in 0..6 {
		let sd = k * 10 + j;
		let len = 300.0 + 160.0 * chance::of(54, sd, 1);
		let ph = 6.0 * chance::of(54, sd, 2);
		let x0 = x - 30.0 + 12.0 * j;
		let pts = shapes::steps(40, |i| { let t = i / 40.0; vec2(x0 + (18.0 + 30.0 * t) * (t * 7.0 + ph).sin() * t + lean * t * t, c.y - 10.0 - len * t) });
		let ws = shapes::steps(40, |i| { let t = i / 40.0; 1.4 + (3.6 + 6.0 * chance::of(54, sd, 3)) * (PI() * (t ** 0.6)).sin() * (0.6 + 0.4 * (t * 11.0 + ph).sin()) });
		smoke.append(shapes::shape(shapes::tube(pts, ws)));
	}
}

// ---- the singer ----

let hood_pts = shapes::loop_curve([vec2(636, 392), vec2(690, 430), vec2(714, 510), vec2(706, 592), vec2(560, 596), vec2(546, 510), vec2(578, 428)], 6);
let hood = shapes::shape(hood_pts);
let face = shapes::shape(shapes::ellipse_points(vec2(628, 516), 40.0, 56.0, 32));
let face_lip = shapes::sliver(shapes::ellipse_points(vec2(628, 514), 47.0, 64.0, 32).extract(14, 19), 2.4);
let robe_pts = shapes::loop_curve([vec2(560, 560), vec2(704, 560), vec2(770, 640), vec2(800, 780), vec2(840, 920), vec2(910, 1030), vec2(936, 1080), vec2(760, 1090), vec2(600, 1082), vec2(440, 1092), vec2(318, 1082), vec2(352, 1026), vec2(420, 910), vec2(460, 780), vec2(490, 640)], 6);
let robe = shapes::shape(robe_pts);
let robe_creases = new_path();
for (q, k) in [[700.0, 640.0, 760.0, 1070.0], [520.0, 660.0, 420.0, 1060.0], [790.0, 860.0, 880.0, 1070.0], [450.0, 880.0, 380.0, 1068.0]] {
	robe_creases.append(new_polyline(shapes::curve([vec2(q[0], q[1]), vec2((q[0] + q[2]) / 2.0 + 12.0, (q[1] + q[3]) / 2.0), vec2(q[2], q[3])], 8)));
}

// The cello, leaning to her left: its own frame, up its neck and across.
let TILT = 0.16;
let CU = vec2(-TILT.sin(), -TILT.cos());
let CV = vec2(-CU.y, CU.x);
let CC = vec2(590, 852);
let cel = |x, y| CC + CV * x + CU * y;
let half = [[56.0, 186.0], [94.0, 162.0], [102.0, 124.0], [88.0, 78.0], [72.0, 44.0], [80.0, 8.0], [108.0, -36.0], [124.0, -86.0], [118.0, -134.0], [86.0, -166.0], [36.0, -180.0]];
let outline = [cel.call(0.0, 192.0)];
for q in half { outline.push(cel.call(q[0], q[1])); }
outline.push(cel.call(0.0, -184.0));
for k in 0..half.len() { let q = half[half.len() - 1 - k]; outline.push(cel.call(-q[0], q[1])); }
let cello_pts = shapes::loop_curve(outline, 4);
let cello = shapes::shape(cello_pts);
let purfling = new_polyline(shapes::offset(cello_pts, 8.0), #{ closed: true });
let neck = shapes::closed([cel.call(-15.0, 190.0), cel.call(15.0, 190.0), cel.call(12.0, 476.0), cel.call(-12.0, 476.0)]);
let board = shapes::closed([cel.call(-12.0, 470.0), cel.call(12.0, 470.0), cel.call(22.0, 24.0), cel.call(-22.0, 24.0)]);
let pegbox = shapes::closed([cel.call(-14.0, 470.0), cel.call(14.0, 470.0), cel.call(17.0, 522.0), cel.call(-17.0, 522.0)]);
let pegs = new_path();
for k in 0..4 {
	let yy = 482.0 + 11.0 * k;
	let sd = if k % 2 == 0 { -1.0 } else { 1.0 };
	pegs.append(limb([cel.call(sd * 12.0, yy), cel.call(sd * 34.0, yy + 3.0)], [6.0, 9.0]));
}
let sk_half = [[30.0, 598.0], [41.0, 574.0], [38.0, 552.0], [28.0, 540.0], [22.0, 524.0], [12.0, 513.0]];
let sk = [cel.call(0.0, 608.0)];
for q in sk_half { sk.push(cel.call(q[0], q[1])); }
sk.push(cel.call(0.0, 510.0));
for k in 0..sk_half.len() { let q = sk_half[sk_half.len() - 1 - k]; sk.push(cel.call(-q[0], q[1])); }
let skull = shapes::shape(shapes::loop_curve(sk, 4));
let sockets = new_path();
for sd in [-1.0, 1.0] { sockets.append(shapes::shape(shapes::loop_curve([cel.call(sd * 5.0, 566.0), cel.call(sd * 14.0, 575.0), cel.call(sd * 24.0, 567.0), cel.call(sd * 21.0, 554.0), cel.call(sd * 9.0, 554.0)], 4))); }
sockets.append(shapes::closed([cel.call(-5.0, 548.0), cel.call(5.0, 548.0), cel.call(0.0, 535.0)]));
let teeth = new_path().append(new_polyline([cel.call(-15.0, 524.0), cel.call(15.0, 524.0)]));
for k in 0..7 { let x = -13.5 + 4.5 * k; teeth.append(new_polyline([cel.call(x, 529.0), cel.call(x, 516.0)])); }
let strings = new_path();
let string_lights = new_path();
for k in 0..4 {
	let d = -1.5 + k;
	strings.append(new_polyline([cel.call(d * 15.0, -46.0), cel.call(d * 6.0, 470.0)]));
	string_lights.append(shapes::sliver([cel.call(d * 13.0, 30.0), cel.call(d * 6.0, 466.0)], 1.6));
}
let bridge = shapes::closed([cel.call(-34.0, -40.0), cel.call(34.0, -40.0), cel.call(28.0, -54.0), cel.call(-28.0, -54.0)]);
let tailpiece = shapes::closed([cel.call(-26.0, -68.0), cel.call(26.0, -68.0), cel.call(12.0, -152.0), cel.call(-12.0, -152.0)]);
let fholes = new_path();
for sd in [-1.0, 1.0] {
	fholes.append(shapes::sliver(shapes::curve([cel.call(sd * 46.0, 34.0), cel.call(sd * 58.0, 16.0), cel.call(sd * 56.0, -14.0), cel.call(sd * 64.0, -40.0)], 6), 5.0));
	for yy in [34.0, -40.0] { fholes.append(new_circle(cel.call(sd * (if yy > 0.0 { 46.0 } else { 64.0 }), yy), 4.6)); }
}
let endpin = limb([cel.call(0.0, -184.0), cel.call(0.0, -232.0)], [7.0, 3.0]);
let cello_all = new_path().append(cello.copy()).append(neck.copy()).append(pegbox.copy()).append(pegs.copy()).append(skull.copy()).append(endpin.copy());
// the bow, across the strings by the bridge
let P0 = vec2(352, 890);
let P1 = vec2(884, 846);
let bow = limb([P0, P1], [5.0, 4.0]);
let bow_hair = new_polyline([P0 + vec2(8, 9), P1 + vec2(-24, 8)]);

// Her six arms: two raised, open-handed; one on the neck, one on the
// body; one at the bow, one steadying the cello.
let sleeves = new_path();
let drapes = new_path();
let hands = new_path();
let hand_lines = new_path();
let sleeve_rims = new_path();
let arms = [
	#{ path: [vec2(560, 624), vec2(430, 566), vec2(318, 474)], w: [58.0, 52.0, 62.0], wy: vec2(-0.45, -1.0), s: 1.4, spread: 0.6, curl: 0.06, th: 1.0 },
	#{ path: [vec2(700, 624), vec2(822, 552), vec2(930, 458)], w: [58.0, 52.0, 62.0], wy: vec2(0.42, -1.0), s: 1.4, spread: 0.6, curl: -0.06, th: -1.0 },
	#{ path: [vec2(566, 668), vec2(448, 694), vec2(470, 604)], w: [50.0, 46.0, 52.0], wy: vec2(0.9, -0.42), s: 1.2, spread: 0.2, curl: 0.34, th: -1.0 },
	#{ path: [vec2(694, 676), vec2(790, 708), vec2(716, 700)], w: [50.0, 46.0, 52.0], wy: vec2(-0.78, 0.5), s: 1.2, spread: 0.3, curl: 0.18, th: 1.0 },
	#{ path: [vec2(760, 800), vec2(880, 790), vec2(878, 832)], w: [48.0, 44.0, 50.0], wy: vec2(-0.5, 0.7), s: 1.15, spread: 0.2, curl: 0.4, th: 1.0 },
	#{ path: [vec2(476, 830), vec2(392, 884), vec2(430, 934)], w: [48.0, 44.0, 50.0], wy: vec2(0.88, 0.26), s: 1.15, spread: 0.3, curl: 0.12, th: -1.0 },
];
for (a, k) in arms {
	let pts = shapes::curve(a.path, 6);
	sleeves.append(limb(pts, shapes::steps(pts.len() - 1, |j| { let t = j / (pts.len() - 1.0); a.w[0] * (1.0 - t) + a.w[2] * t - 6.0 * (PI() * t).sin() })));
	sleeve_rims.append(rim(shapes::offset(pts, (if a.th > 0.0 { -1.0 } else { 1.0 }) * (a.w[1] / 2.0 - 3.0)), 2, pts.len() - 4));
	let wrist = a.path[2];
	let h = hand(wrist + a.wy.normalized() * 6.0, a.wy.normalized(), a.s, a.spread, a.curl, a.th, 60 + k);
	hands.append(h.shape);
	hand_lines.append(h.lines);
}
// the raised arms' sleeves hanging down from them like wings
for sd in [-1.0, 1.0] {
	let wx = 600.0 + sd * 316.0;
	drapes.append(shapes::shape(shapes::loop_curve([vec2(600 + sd * 50, 640), vec2(600 + sd * 170, 556), vec2(wx - sd * 6.0, 486), vec2(wx + sd * 18.0, 530), vec2(wx - sd * 6.0, 660), vec2(600 + sd * 250, 790), vec2(600 + sd * 150, 820)], 6)));
}

// ---- the ink ----

let singer = new_path().append(robe.copy()).append(hood.copy()).append(sleeves.copy()).append(drapes.copy()).append(hands.copy()).append(cello_all.copy()).append(bow.copy());
let fire = new_path().append(braziers.copy()).append(embers.copy()).append(smoke.copy());
let below = new_path().append(landing.copy()).append(treads.copy()).append(risers.copy());

let back = new_canvas();
// the wall, lit from the door
let wall_lines = ut::hatched(ut::picture(), mortar.copy().append(frame.copy()).append(door.copy()).append(singer.copy()).append(fire.copy()).append(below.copy()).append(OUT.copy()), 2.1, 0.05, #{ roughness: 0.5 });
back.add(wall_lines, pen(ut::glow([[0.0, SEA], [0.28, TEAL], [0.6, INDIGO], [1.0, INK]], GLOW, 900.0), 1.5));
let wall_dark = ut::hatched(ut::picture(), frame.copy().append(door.copy()).append(singer.copy()).append(fire.copy()).append(below.copy()).append(OUT.copy()), 3.4, -0.9, #{ roughness: 0.8 });
back.add(wall_dark, pen(ut::glow([[0.0, "rgba(10, 15, 23, 0.0)"], [0.4, "rgba(10, 15, 23, 0.0)"], [1.0, INK]], GLOW, 760.0), 1.6));
// the door's stone, and the light in it
engraving::mass(back, frame, joints.copy().append(door_lip.copy()).append(singer.copy()).append(fire.copy()).append(OUT.copy()), INDIGO, 1.6);
back.add(engraving::shade(frame, 2.4, #{ angle: [0.8], roughness: 0.6, lit: vec2(0, 0) }).erase_inside(singer.copy().append(fire.copy()).append(OUT.copy()), NZ), inks::fine(INK, 1.0));
back.add(ut::glow_rings(door, singer.copy().append(fire.copy()), GLOW, 40.0, 640.0, 3.0, [0.7, 1.1, 1.6, 2.2], #{ seed: 15, colour: ut::glow([[0.0, SEA], [0.34, TEAL], [0.7, INDIGO], [1.0, INK]], GLOW, 560.0) }));

// the steps, and her song on them
let steps = new_canvas();
engraving::mass(steps, landing, singer.copy().append(fire.copy()).append(shapes::sliver([vec2(B.px0 - 10, STEP0 - 4), vec2(B.px1 + 10, STEP0 - 4)], 2.4)).append(OUT.copy()), INDIGO, 1.6);
engraving::mass(steps, treads, singer.copy().append(OUT.copy()), INK, 1.2);
steps.add(ut::hatched(risers, singer.copy().append(panels.copy()).append(OUT.copy()), 3.4, 1.2, #{ roughness: 0.7 }), inks::fine(TEAL, 0.75));
steps.add(panels, inks::fine(TEAL, 0.8));
steps.add(words);

// the braziers, the embers, the smoke
let flames = new_canvas();
engraving::mass(flames, braziers, braziers_lit.copy().append(OUT.copy()), INK, 1.2);
engraving::mass(flames, embers, OUT.copy(), BLOOD, 1.2);

// her robe, hood and sleeves, backlit
let figure = new_canvas();
let backlit = rim(hood_pts, 36, 6).append(rim(hood_pts, 0, 24)).append(rim(robe_pts, 8, 30)).append(rim(robe_pts, 62, 26));
let front = hands.copy().append(cello_all.copy()).append(bow.copy());
engraving::mass(figure, drapes, front.copy().append(robe.copy()).append(OUT.copy()), INDIGO, 1.4);
figure.add(drapes.copy().erase_inside(front.copy().append(robe.copy()), NZ), inks::detail(INK, 1.0));
engraving::mass(figure, robe.copy().append(hood.copy()), front.copy().append(face.copy()).append(face_lip.copy()).append(backlit.copy()), INDIGO, 1.3);
figure.add(engraving::shade(robe.copy().append(hood.copy()), 2.0, #{ angle: [0.7], roughness: 0.5, lit: vec2(0, -40) }).erase_inside(front.copy().append(face_lip.copy()).append(backlit.copy()), NZ), inks::fine(INK, 1.1));
figure.add(robe_creases.erase_inside(front.copy(), NZ), inks::fine(INK, 1.4));
engraving::mass(figure, face, new_path(), INK, 0.9);
engraving::mass(figure, sleeves, front.copy().append(sleeve_rims.copy()), INDIGO, 1.3);
figure.add(engraving::shade(sleeves, 2.0, #{ angle: [0.4], roughness: 0.5, lit: vec2(0, -30) }).erase_inside(front.copy().append(sleeve_rims.copy()), NZ), inks::fine(INK, 1.0));
figure.add(sleeves.copy().erase_inside(front.copy(), NZ), inks::detail(INK, 1.0));

// the cello, the skull, the bow, her hands
let cello_ink = new_canvas();
let on_top = hands.copy().append(bow.copy());
cello_ink.add(engraving::shade(cello.copy().append(neck.copy()).append(pegbox.copy()), 2.2, #{ angle: [0.5], roughness: 0.5, lit: CV * 40.0 + CU * 60.0 }).erase_inside(on_top.copy().append(board.copy()).append(tailpiece.copy()).append(fholes.copy()), NZ), inks::fine(TEAL, 0.9));
cello_ink.add(purfling.erase_inside(on_top.copy().append(board.copy()).append(tailpiece.copy()), NZ), inks::fine(INK, 0.9));
engraving::mass(cello_ink, board.copy().append(tailpiece.copy()), on_top.copy().append(string_lights.copy()), INK, 1.0);
engraving::mass(cello_ink, fholes, on_top.copy(), INK, 0.9);
cello_ink.add(strings.erase_inside(on_top.copy().append(board.copy()), NZ), inks::fine(INK, 0.8));
cello_ink.add(bridge, inks::detail(INK, 1.0));
cello_ink.add(cello.copy().append(neck.copy()).append(pegbox.copy()).erase_inside(on_top.copy().append(skull.copy()), NZ), inks::detail(INK, 1.1));
engraving::mass(cello_ink, pegs.copy().append(endpin.copy()), on_top.copy(), INK, 1.0);
cello_ink.add(engraving::shade(skull, 2.0, #{ angle: [0.6], roughness: 0.4, lit: CV * 10.0 + CU * 12.0 }), inks::fine(TEAL, 0.7));
engraving::mass(cello_ink, sockets, new_path(), INK, 0.9);
cello_ink.add(teeth, inks::fine(INK, 0.9));
cello_ink.add(skull, inks::detail(INK, 1.1));
engraving::mass(cello_ink, bow, hands.copy(), INK, 1.0);
cello_ink.add(bow_hair.erase_inside(hands.copy().append(cello.copy()), NZ), inks::fine(TEAL, 0.9));
cello_ink.add(engraving::shade(hands, 2.0, #{ angle: [0.6], roughness: 0.4, lit: vec2(0, -10) }), inks::fine(TEAL, 0.7));
cello_ink.add(hand_lines, inks::fine(INK, 0.8));
cello_ink.add(hands, inks::detail(INK, 1.0));

leaf.figures.add(back).add(flames).add(steps).add(figure).add(cello_ink);
journal_entry.add(ut::page(leaf));
