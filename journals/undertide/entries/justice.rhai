// VIII, Justice: hooded, her face bound in grave-wrappings, standing in
// the black water before the moon; one bandaged hand on the pommel of a
// headsman's sword, point down, the other holding the scales. Along the
// blade, the numbers she judged by: word, then letter (the Watcher's
// hint), counted into the Singer's song (the Pyre's): "judge her song".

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
seed(808);

let secrets = chain("undertide").run();
let refs = secrets.text("justice.references");

let leaf = ut::leaf("justice", 88);
ut::card(leaf, "VIII", "JUSTICE");
let B = ut::card_box();
let OUT = ut::outside();
let NZ = #{ fill_rule: "nonzero" };

fn limb(pts, widths) { shapes::shape(shapes::tube(pts, widths)) }
fn rect(x0, y0, x1, y1) { shapes::closed([vec2(x0, y0), vec2(x1, y0), vec2(x1, y1), vec2(x0, y1)]) }
// A pale line just inside an outline's points a..a+n.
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
// `spread` and curled `curl`, its thumb on the `th` side.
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
// Wrappings round a limb along `pts` (widths `ws`): the gaps between the
// turns, slanting, `gap` apart. Gives lines.
fn wrapped(pts, ws, gap, slant) {
	let lines = new_path();
	let path = new_polyline(pts);
	let total = 0.0;
	for k in 1..pts.len() { total += (pts[k] - pts[k - 1]).length(); }
	let n = (total / gap).floor().to_int();
	let marks = path.points_along(max(n, 2));
	for (m, k) in marks {
		let t = k / (marks.len() - 1.0);
		let w = ws[0] + (ws[ws.len() - 1] - ws[0]) * t;
		let a = m.angle + PI() / 2.0 + slant;
		lines.append(new_polyline([m.position - shapes::polar(a) * (w * 0.62), m.position + shapes::polar(a) * (w * 0.62)]));
	}
	lines
}

// ---- the moon, the water ----

let MOON = vec2(660, 500);
let RM = 300.0;
let moon = shapes::shape(shapes::ellipse_points(MOON, RM, RM, 120));
let maria = new_path();
for (q, k) in [[-90.0, -120.0, 70.0, 40.0], [60.0, -40.0, 90.0, 56.0], [-130.0, 60.0, 54.0, 70.0], [110.0, 150.0, 70.0, 44.0], [-30.0, 190.0, 40.0, 30.0]] {
	let c = MOON + vec2(q[0], q[1]);
	maria.append(shapes::shape(shapes::loop_curve(shapes::steps(9, |j| { let a = 2.0 * PI() * j / 9.0; c + vec2(a.cos() * q[2], a.sin() * q[3]) * (0.8 + 0.3 * chance::of(90, k * 10 + j, 1)) }).extract(0, 9), 4)));
}
let WATER = 1300.0;
let sea = rect(B.px0 - 20, WATER, B.px1 + 20, B.py1 + 20);

// ---- the sword ----

let SX = 300.0;
let GUARD = 690.0;
let TIP = 1364.0;
let pommel = shapes::shape(shapes::ellipse_points(vec2(SX, 604), 18.0, 16.0, 20));
let grip = rect(SX - 11, 616, SX + 11, GUARD);
let guard = shapes::shape(shapes::loop_curve([vec2(SX - 108, GUARD - 12), vec2(SX - 60, GUARD + 2), vec2(SX, GUARD + 4), vec2(SX + 60, GUARD + 2), vec2(SX + 108, GUARD - 12), vec2(SX + 112, GUARD + 2), vec2(SX + 60, GUARD + 20), vec2(SX, GUARD + 24), vec2(SX - 60, GUARD + 20), vec2(SX - 112, GUARD + 2)], 4));
let BW = 42.0;
let blade = shapes::closed([vec2(SX - BW, GUARD + 18), vec2(SX + BW, GUARD + 18), vec2(SX + BW - 3, TIP - 40)] + shapes::arc_points(vec2(SX, TIP - 40), BW - 3.0, 0.0, PI(), 14) + [vec2(SX - BW + 3, TIP - 40)]);
let bevels = new_polyline([vec2(SX - BW + 9, GUARD + 26), vec2(SX - BW + 11, TIP - 44)]).append(new_polyline([vec2(SX + BW - 9, GUARD + 26), vec2(SX + BW - 11, TIP - 44)]));
let grip_wrap = new_path();
for k in 0..6 { let y = 622.0 + 11.0 * k; grip_wrap.append(new_polyline([vec2(SX - 11, y + 6), vec2(SX + 11, y)])); }
// the numbers along the blade, read from the hilt down
let groups = refs.split(" / ");
let rows = [];
let cur = "";
for g in groups {
	let next = if cur == "" { g } else { cur + " / " + g };
	if next.len() > 56 && cur != "" { rows.push(cur + " /"); cur = g; } else { cur = next; }
}
if cur != "" { rows.push(cur); }
let engraved = new_canvas();
let top_y = GUARD + 52.0;
for (r, k) in rows {
	let x = SX + 19.0 * (1.0 - k) - 2.0;
	let written = write_line(r, vec2(0, 0), leaves::figures_hand(18.0, INK));
	let b = written.bounds();
	written.translate_by(vec2(-b.min.x, -(b.min.y + b.max.y) / 2.0));
	written.rotate_around(vec2(0, 0), PI() / 2.0);
	written.translate_by(vec2(x, top_y));
	engraved.add(written);
}

// ---- Justice ----

let hood_pts = shapes::loop_curve([vec2(604, 326), vec2(664, 344), vec2(704, 404), vec2(712, 480), vec2(690, 548), vec2(612, 566), vec2(556, 536), vec2(540, 470), vec2(556, 396)], 6);
let hood = shapes::shape(hood_pts);
let FACE = vec2(578, 458);
let face = shapes::shape(shapes::ellipse_points(vec2(0, 0), 30.0, 46.0, 30).map(|q| FACE + vec2(q.x * 0.94 + q.y * 0.2, q.y * 0.98 - q.x * 0.2)));
let face_wraps = new_path();
for k in 0..9 { let y = -44.0 + 11.0 * k; face_wraps.append(new_polyline([FACE + vec2(-40, y + 10), FACE + vec2(40, y - 12)])); }
for k in 0..3 { let y = -10.0 + 22.0 * k; face_wraps.append(new_polyline([FACE + vec2(-36, y - 14), FACE + vec2(36, y + 18)])); }
face_wraps.erase_outside(face, NZ);
let robe_pts = shapes::loop_curve([vec2(612, 552), vec2(704, 560), vec2(740, 660), vec2(760, 820), vec2(770, 1000), vec2(790, 1180), vec2(806, 1304), vec2(700, 1316), vec2(600, 1318), vec2(480, 1322), vec2(330, 1326), vec2(220, 1318), vec2(300, 1260), vec2(420, 1180), vec2(500, 1040), vec2(530, 880), vec2(540, 720), vec2(536, 612)], 6);
let robe = shapes::shape(robe_pts);
let robe_folds = new_path();
let robe_creases = new_path();
for (q, k) in [[600.0, 700.0, 560.0, 1310.0], [680.0, 720.0, 720.0, 1310.0], [640.0, 820.0, 640.0, 1316.0], [540.0, 960.0, 360.0, 1318.0], [520.0, 1060.0, 290.0, 1300.0]] {
	robe_creases.append(new_polyline(shapes::curve([vec2(q[0], q[1]), vec2((q[0] + q[2]) / 2.0 + 14.0, (q[1] + q[3]) / 2.0), vec2(q[2], q[3])], 8)));
}
// her arm out to the sword: the sleeve, hanging, and the bound forearm
let sleeve = shapes::shape(shapes::loop_curve([vec2(560, 580), vec2(500, 590), vec2(454, 600), vec2(440, 640), vec2(450, 760), vec2(494, 840), vec2(536, 780), vec2(560, 660)], 6));
let fore_pts = [vec2(456, 616), vec2(414, 612), vec2(370, 606)];
let forearm = limb(fore_pts, [34.0, 30.0, 26.0]);
let fore_wraps = wrapped(fore_pts, [34.0, 26.0], 13.0, 0.5);
let h1 = hand(vec2(364, 604), vec2(-1.0, -0.02).normalized(), 0.9, 0.25, -0.55, 1.0, 81);
// her other arm down at her side, bound, holding the scales
let arm2_pts = [vec2(744, 700), vec2(776, 790), vec2(772, 860)];
let arm2 = limb(arm2_pts, [32.0, 28.0, 24.0]);
let arm2_wraps = wrapped(arm2_pts, [32.0, 24.0], 13.0, -0.45);
let h2 = hand(vec2(772, 862), vec2(0.0, 1.0), 0.85, 0.25, 0.5, -1.0, 82);
// bandage ends trailing from her wrist and the guard
let trails = new_path();
for (q, k) in [[vec2(372, 622), 310.0, -30.0], [vec2(386, 630), 230.0, 20.0], [vec2(SX + 104, GUARD + 4), 300.0, 40.0]] {
	let a = q[0];
	let pts = shapes::steps(24, |i| { let t = i / 24.0; a + vec2(q[2] * t + 14.0 * (t * 9.0 + k).sin() * t, q[1] * t) });
	trails.append(limb(pts, shapes::steps(24, |i| 11.0 - 6.0 * (i / 24.0))));
}

// ---- the scales ----

let RING = vec2(772, 928);
let L = vec2(648, 968);
let R = vec2(896, 940);
let beam = limb([L, (L + R) / 2.0, R], [7.0, 9.0, 7.0]);
let post = limb([RING + vec2(0, 6), (L + R) / 2.0 + vec2(0, -2)], [5.0, 6.0]);
let ring = shapes::sliver(shapes::ellipse_points(RING, 9.0, 9.0, 16), 4.0);
let chains = new_path();
let pans = new_path();
let pan_lit = new_path();
for (q, k) in [[L, 150.0], [R, 118.0]] {
	let end = q[0];
	let c = end + vec2(0, q[1]);
	for d in [-50.0, 0.0, 50.0] { chains.append(shapes::sliver([end + vec2(0, 4), c + vec2(d, if d == 0.0 { -8.0 } else { 0.0 })], 2.4)); }
	pans.append(shapes::closed([c + vec2(-58, 0)] + shapes::arc_points(c, 58.0, PI(), 0.0, 16).map(|p| vec2(p.x, c.y - (p.y - c.y) * 0.32)) + [c + vec2(58, 0)]));
	pan_lit.append(shapes::sliver([c + vec2(-56, 2), c + vec2(56, 2)], 2.6));
}
// in the lower pan, a crystal
let PC = L + vec2(0, 150);
let crystal = shapes::closed([PC + vec2(-14, -2), PC + vec2(-16, -40), PC + vec2(-4, -62), PC + vec2(10, -46), PC + vec2(14, -2)]);
let crystal_facets = new_polyline([PC + vec2(-4, -62), PC + vec2(-2, -40), PC + vec2(-16, -40)]).append(new_polyline([PC + vec2(-2, -40), PC + vec2(2, -2)]));

// ---- the ink ----

let pale = new_path().append(face.copy()).append(forearm.copy()).append(h1.shape.copy()).append(arm2.copy()).append(h2.shape.copy()).append(trails.copy());
let sword = new_path().append(pommel.copy()).append(grip.copy()).append(guard.copy()).append(blade.copy());
let scales_solid = new_path().append(beam.copy()).append(post.copy()).append(ring.copy()).append(pans.copy()).append(crystal.copy());
let scales = scales_solid.copy().append(chains.copy());
let figure_all = new_path().append(hood.copy()).append(robe.copy()).append(sleeve.copy()).append(pale.copy());
let things = figure_all.copy().append(sword.copy()).append(scales.copy());

let night = ut::glow_rings(ut::picture(), things.copy().append(moon.copy()).append(sea.copy()).append(OUT.copy()), MOON, RM + 6.0, 1300.0, 3.1, [0.9, 1.4, 1.9, 2.4, 2.8], #{ seed: 8, colour: ut::glow([[0.0, SEA], [0.3, TEAL], [0.55, INDIGO], [1.0, INK]], MOON, 1000.0) });
let moon_ink = new_canvas();
moon_ink.add(engraving::shade(moon, 2.6, #{ angle: [0.7], roughness: 0.6, lit: vec2(-110, -120) }).erase_inside(things.copy(), NZ), inks::fine(TEAL, 0.8));
moon_ink.add(ut::hatched(maria, things.copy(), 3.0, -0.5, #{ roughness: 0.8 }), inks::fine(SEA, 0.9));
moon_ink.add(moon.copy().erase_inside(things.copy(), NZ), inks::detail(TEAL, 1.0));

let water = new_canvas();
let ripples = new_path();
for r in [BW + 12.0, BW + 30.0] { ripples.append(shapes::sliver(shapes::ellipse_points(vec2(SX, WATER + 4), r, r * 0.18, 36).extract(1, 17), 2.6)); }
let glints = engraving::moon_road(MOON.x, WATER + 8.0, B.py1, 150.0, 18);
engraving::black_water(water, sea, things.copy().append(ripples.copy()).append(glints).append(OUT.copy()), INK, #{ gap: 2.4, seed: 18 });

let figure = new_canvas();
let backlit = rim(hood_pts, 2, 24).append(rim(robe_pts, 6, 30)).append(rim(robe_pts, 74, 28));
let front = pale.copy().append(sword.copy()).append(scales.copy());
engraving::mass(figure, robe.copy().append(hood.copy()), front.copy().append(robe_folds.copy()).append(backlit.copy()).append(sleeve.copy()), INDIGO, 1.3);
figure.add(robe_creases.erase_inside(front.copy().append(sleeve.copy()), NZ), inks::fine(INK, 1.4));
figure.add(engraving::shade(robe.copy().append(hood.copy()), 2.0, #{ angle: [0.9], roughness: 0.5, lit: vec2(60, -60) }).erase_inside(front.copy().append(backlit.copy()).append(sleeve.copy()), NZ), inks::fine(INK, 1.1));
engraving::mass(figure, sleeve, front.copy(), INK, 1.3);
figure.add(rim(shapes::loop_curve([vec2(560, 580), vec2(500, 590), vec2(454, 600), vec2(440, 640), vec2(450, 760), vec2(494, 840), vec2(536, 780), vec2(560, 660)], 6), 6, 20), inks::detail(TEAL, 1.2));
// the wrappings
figure.add(engraving::shade(pale, 2.2, #{ angle: [0.6], roughness: 0.4, lit: vec2(-20, -20) }).erase_inside(sword.copy().append(scales.copy()), NZ), inks::fine(TEAL, 0.7));
figure.add(face_wraps, inks::fine(INK, 0.9));
figure.add(fore_wraps.erase_inside(h1.shape.copy().append(sword.copy()), NZ).erase_outside(forearm, NZ), inks::fine(INK, 0.9));
figure.add(arm2_wraps.erase_inside(h2.shape.copy(), NZ).erase_outside(arm2, NZ), inks::fine(INK, 0.9));
figure.add(h1.lines.append(h2.lines), inks::fine(INK, 0.8));
figure.add(pale.copy().erase_inside(sword.copy().append(scales.copy()), NZ), inks::detail(INK, 1.0));

let steel = new_canvas();
let eb = engraved.bounds();
let plate = rect(SX - 31.0, eb.min.y - 10.0, SX + 30.0, eb.max.y + 10.0);
let on_sword = h1.shape.copy().append(trails.copy());
steel.add(engraving::shade(blade.copy().append(guard.copy()).append(pommel.copy()), 2.2, #{ angle: [0.3], roughness: 0.4, lit: vec2(-30, -40) }).erase_inside(on_sword.copy().append(plate.copy()), NZ), inks::fine(TEAL, 0.8));
steel.add(bevels.erase_inside(on_sword.copy().append(plate.copy()), NZ), inks::fine(INK, 0.8));
steel.add(plate.copy().erase_inside(on_sword.copy(), NZ), inks::fine(INK, 0.7));
engraving::mass(steel, grip, on_sword.copy(), INK, 1.0);
steel.add(grip_wrap.erase_inside(on_sword.copy(), NZ), inks::fine(TEAL, 0.8));
steel.add(blade.copy().append(guard.copy()).append(pommel.copy()).erase_inside(on_sword.copy(), NZ), inks::detail(INK, 1.1));
steel.add(engraved);
steel.add(engraving::shade(pans.copy().append(beam.copy()).append(post.copy()), 2.2, #{ angle: [0.6], roughness: 0.4, lit: vec2(-10, -10) }).erase_inside(h2.shape.copy(), NZ), inks::fine(TEAL, 0.8));
steel.add(scales_solid.copy().erase_inside(h2.shape.copy(), NZ), inks::detail(INK, 1.0));
steel.add(crystal_facets, inks::fine(TEAL, 0.9));

leaf.figures.add(night).add(moon_ink).add(water).add(figure).add(steel);
journal_entry.add(ut::page(leaf));
