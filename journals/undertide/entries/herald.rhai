// VII, the Herald: hooded and masked, floating over the black water, his
// rags streaming, blowing a long horn of seven faces; from its bell
// streams a ribbon lettered all along, which is a scytale (scytale) and
// reads only wound about a rod of seven faces, as the King says. The
// drowned reach up for it out of the water, bones now; ravens on their tombs.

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
seed(7701);

let secrets = chain("undertide").run();
let strip = secrets.text("herald.cipher_text");

let leaf = ut::leaf("herald", 77);
ut::card(leaf, "VII", "THE HERALD");
let B = ut::card_box();
let OUT = ut::outside();
let NZ = #{ fill_rule: "nonzero" };

fn limb(pts, widths) { shapes::shape(shapes::tube(pts, widths)) }

// ---- the herald ----

let MASK = vec2(604, 330);
let hood_pts = shapes::loop_curve([vec2(600, 222), vec2(660, 250), vec2(690, 320), vec2(676, 410), vec2(640, 452), vec2(560, 452), vec2(522, 400), vec2(516, 310), vec2(548, 246)], 6);
let hood = shapes::shape(hood_pts);
let robe_pts = shapes::loop_curve([vec2(560, 420), vec2(650, 420), vec2(706, 520), vec2(712, 660), vec2(690, 800), vec2(684, 884), vec2(656, 850), vec2(638, 904), vec2(606, 852), vec2(590, 910), vec2(560, 858), vec2(540, 892), vec2(520, 816), vec2(500, 660), vec2(506, 520)], 6);
let robe = shapes::shape(robe_pts);
// His rags: long streamers of cloth from his shoulders, broadening and
// then running out to a point, their trailing edges torn in notches.
fn breadth(t, w0, w1) { w0 * (1.0 - t) + w1 * ((PI() * (t ** 0.75)).sin() ** 0.8) }
fn notched(t, sd) {
	let cut = 0.0;
	for k in 0..4 {
		let tk = 0.3 + 0.16 * k + 0.05 * chance::either_way(sd, k, 1);
		cut = max(cut, (-(((t - tk) / 0.03) ** 2.0)).exp() * (0.25 + 0.2 * chance::of(sd, k, 2)));
	}
	1.0 - cut
}
fn streamer(pts, w0, w1, sd) {
	let n = pts.len();
	let left = [];
	let right = [];
	for j in 0..n {
		let t = j / (n - 1.0);
		let w = breadth(t, w0, w1) + 0.5;
		let side = shapes::side(pts, j);
		left.push(pts[j] + side * (w / 2.0));
		right.push(pts[j] - side * (w / 2.0 * notched(t, sd)));
	}
	shapes::closed(left + shapes::reversed(right))
}
// Points along a streamer's middle `pts`, `d` of its width aside.
fn along(pts, d, w0, w1) {
	let out = [];
	let n = pts.len();
	for j in 0..n { let t = j / (n - 1.0); out.push(pts[j] + shapes::side(pts, j) * (d * breadth(t, w0, w1))); }
	out
}
let rags = new_path();
let rag_folds = new_path();
let rag_creases = new_path();
for sd in [-1.0, 1.0] {
	let tilt = if sd > 0.0 { 28.0 } else { -14.0 };
	let ways = [
		[[40.0, 300.0], [90.0, 206.0], [170.0, 130.0], [290.0, 84.0], [420.0, 70.0], [520.0, 90.0]],
		[[70.0, 420.0], [170.0, 360.0], [290.0, 330.0], [400.0, 300.0], [480.0, 240.0], [520.0, 180.0]],
	];
	if sd > 0.0 { ways.push([[80.0, 560.0], [180.0, 590.0], [300.0, 574.0], [400.0, 520.0], [470.0, 450.0], [500.0, 380.0]]); }
	for (cpx, k) in ways {
		let cp = [];
		for (q, j) in cpx { cp.push(vec2(600.0 + sd * q[0], q[1] + tilt * j / 5.0)); }
		let pts = shapes::curve(cp, 8);
		let m = pts.len();
		let seedk = (if sd > 0.0 { 20 } else { 10 }) + k;
		let wide = [180.0, 150.0, 116.0][k];
		rags.append(streamer(pts, 60.0, wide, seedk));
		rag_folds.append(shapes::sliver(along(pts, 0.14, 60.0, wide).extract(4, m - 14), 1.8));
		for d in [-0.28, 0.3] { rag_creases.append(new_polyline(along(pts, d, 60.0, wide).extract(5, m - 16))); }
	}
}
let rag_holes = new_path();
let mask = shapes::shape(shapes::ellipse_points(MASK, 34.0, 46.0, 36));
let slits = new_path();
for sd in [-1.0, 1.0] { slits.append(shapes::shape(shapes::loop_curve([MASK + vec2(sd * 6, -8), MASK + vec2(sd * 16, -14), MASK + vec2(sd * 27, -9), MASK + vec2(sd * 16, -5)], 4))); }
// The horn: from his mask down and away to its bell, seven-faced.
let MOUTH = MASK + vec2(-4, 34);
let BELL = vec2(388, 744);
let horn_way = (BELL - MOUTH).normalized();
let horn_across = vec2(-horn_way.y, horn_way.x);
let horn_len = (BELL - MOUTH).length();
let horn_pts = shapes::steps(10, |j| MOUTH + (BELL - MOUTH) * (j / 10.0));
let horn_w = shapes::steps(10, |j| { let u = j / 10.0; 9.0 + 22.0 * u * u + 40.0 * (u ** 8.0) });
let horn = limb(horn_pts, horn_w);
let bell = shapes::shape(shapes::ellipse_points(vec2(0, 0), 16.0, 44.0, 30).map(|q| BELL + horn_way * q.x + horn_across * q.y));
let horn_faces = new_path();
for d in [-0.28, 0.0, 0.28] {
	horn_faces.append(new_polyline(shapes::steps(10, |j| { let u = j / 10.0; MOUTH + (BELL - MOUTH) * (u * 0.96) + horn_across * (d * (9.0 + 22.0 * u * u + 40.0 * (u ** 8.0))) })));
}
let bands = new_path();
for u in [0.3, 0.62, 0.86] { bands.append(new_polyline([MOUTH + (BELL - MOUTH) * u - horn_across * 30.0, MOUTH + (BELL - MOUTH) * u + horn_across * 30.0])); }
bands.erase_outside(horn, NZ);
// His hands on it.
let hands = new_path();
for u in [0.12, 0.34] {
	let at = MOUTH + (BELL - MOUTH) * u;
	hands.append(shapes::shape(shapes::loop_curve([at - horn_across * 16.0 - horn_way * 12.0, at - horn_way * 16.0, at + horn_across * 15.0 - horn_way * 10.0, at + horn_across * 16.0 + horn_way * 14.0, at + horn_way * 18.0, at - horn_across * 14.0 + horn_way * 12.0], 4)));
}
let herald = new_path().append(hood.copy()).append(robe.copy()).append(rags.copy());
let herald_front = new_path().append(hood.copy()).append(robe.copy());
// The folds of his robe.
let robe_folds = new_path();
// His feet, bare, hanging below his hem.
let feet = new_path();
for (x, k) in [576.0, 626.0] {
	let a = vec2(x, 866.0);
	let toe = if k == 0 { -6.0 } else { 8.0 };
	feet.append(limb([a, a + vec2(-1, 30), a + vec2(1, 58), a + vec2(toe, 80)], [17.0, 14.5, 14.0, 6.0]));
}
let backlit = rim(hood_pts, 40, 13).append(rim(hood_pts, 0, 16)).append(rim(robe_pts, 8, 16)).append(rim(robe_pts, 74, 14));
let hood_rim = shapes::sliver(shapes::ellipse_points(MASK + vec2(0, -2), 46.0, 60.0, 40).extract(19, 21), 2.4);
let pale = new_path().append(mask.copy()).append(horn.copy()).append(bell.copy()).append(hands.copy());

// ---- the ribbon ----

let ribbon_line = shapes::curve([BELL + horn_way * 20.0 + horn_across * 30.0, vec2(372, 860), vec2(430, 940), vec2(560, 980), vec2(730, 962), vec2(880, 906), vec2(1000, 830), vec2(1050, 720), vec2(1030, 610), vec2(960, 540)], 10);
let ribbon = limb(ribbon_line, ribbon_line.map(|p| 40.0));
let ribbon_path = new_polyline(ribbon_line);
let n = strip.len();
let marks = ribbon_path.points_along(n + 2);
let writing = new_canvas();
for k in 0..n {
	let at = marks[k + 1];
	writing.add(leaves::centred(strip.sub_string(k, 1), at.position, leaves::figures_hand(25.0, INK)).rotate_around(at.position, at.angle));
}
// Its edges, and where it's tied on at the bell.
let ribbon_edges = new_polyline(shapes::offset(ribbon_line, 20.0)).append(new_polyline(shapes::offset(ribbon_line, -20.0)));
let tie = new_path();
for k in 0..3 { tie.append(new_ellipse(BELL + horn_way * (6.0 + 10.0 * k) + horn_across * 34.0, 7, 5)); }

// ---- the water, the drowned, the tombs, the ravens ----

let WATER = 1236.0;
let sea = shapes::closed([vec2(B.px0 - 20, WATER), vec2(B.px1 + 20, WATER), vec2(B.px1 + 20, B.py1 + 20), vec2(B.px0 - 20, B.py1 + 20)]);
// A bone from `a` to `b`, `w` thick, knobbed at its ends.
fn bone(a, b, w) {
	let d = b - a;
	limb([a, a + d * 0.14, a + d * 0.5, a + d * 0.86, b], [w * 1.45, w * 0.95, w * 0.75, w * 0.95, w * 1.35])
}
// The drowned, bones now, up out of the water, reaching for it.
let drowned = new_path();
let ripples = new_path();
for (h, k) in [[300.0, 130.0, 0.2], [420.0, 176.0, -0.06], [548.0, 100.0, 0.1], [676.0, 150.0, -0.16], [806.0, 190.0, 0.04], [924.0, 116.0, -0.24]] {
	let foot = vec2(h[0], WATER + 14.0);
	let wy = vec2(h[2], -1.0).normalized();
	let across = vec2(-wy.y, wy.x);
	let wrist = foot + wy * h[1];
	drowned.append(bone(foot - across * 8.0, wrist - across * 5.0, 8.4));
	drowned.append(bone(foot + across * 8.0, wrist + across * 5.0, 7.0));
	for c in 0..4 { let p = wrist + wy * 11.0 + across * (-9.0 + 6.0 * c); drowned.append(limb([p - wy * 2.5, p + wy * 2.5], [6.4, 6.4])); }
	for f in 0..4 {
		let base = wrist + wy * 18.0 + across * (-9.0 + 6.0 * f);
		let knuck = wrist + wy * 50.0 + across * (-15.0 + 10.0 * f);
		drowned.append(bone(base, knuck, 5.0));
		let fw = (wy + across * (-0.32 + 0.21 * f)).normalized();
		let curl = across * (0.18 * chance::either_way(81, k * 10 + f, 1)) - wy * 0.12;
		let lens = [48.0, 58.0, 54.0, 42.0];
		let fl = lens[f] * (0.9 + 0.2 * chance::of(81, k * 10 + f, 2));
		let w2 = (fw + curl).normalized();
		let w3 = (fw + curl * 2.4).normalized();
		let j1 = knuck + fw * (fl * 0.45);
		let j2 = j1 + w2 * (fl * 0.33);
		let tip = j2 + w3 * (fl * 0.26);
		drowned.append(bone(knuck + fw * 3.5, j1 - fw * 1.5, 4.4));
		drowned.append(bone(j1 + w2 * 2.0, j2 - w2 * 1.5, 3.8));
		drowned.append(bone(j2 + w3 * 2.0, tip, 3.2));
	}
	let tw = (wy * 0.4 - across).normalized();
	let tw2 = (tw + wy * 0.8).normalized();
	let troot = wrist + wy * 14.0 - across * 12.0;
	let t1 = troot + tw * 24.0;
	drowned.append(bone(troot, t1, 5.0));
	drowned.append(bone(t1 + tw2 * 3.0, t1 + tw2 * 24.0, 4.0));
	for r in [22.0, 36.0] { ripples.append(shapes::sliver(shapes::ellipse_points(foot + vec2(0, -6), r, r * 0.22, 24), 3.0)); }
}
// A pale line just inside an outline's points a..a+n, where his light
// catches it.
fn rim(pts, a, n) {
	let c = vec2(0, 0);
	for p in pts { c = c + p; }
	c = c * (1.0 / pts.len());
	let inn = shapes::offset(pts, 3.0);
	let out = shapes::offset(pts, -3.0);
	let pick = if (inn[a] - c).length() < (out[a] - c).length() { inn } else { out };
	shapes::sliver(pick.extract(a, n), 2.2)
}
// Tombs of the drowned standing up out of the water, the faces toward him
// lit, a panel let into each; a raven on each, facing him.
let tombs = new_path();
let tomb_lit = new_path();
let lit_faces = new_path();
let ravens = new_path();
let rims = new_path();
let reflections = new_path();
for (q, k) in [[150.0, 930.0, 118.0], [1046.0, 960.0, 124.0]] {
	let x = q[0];
	let top = q[1];
	let w = q[2] / 2.0;
	let lit = if k == 0 { 1.0 } else { -1.0 };
	tombs.append(shapes::closed([vec2(x - w, top + 36), vec2(x + w, top + 36), vec2(x + w + 3, WATER + 8), vec2(x - w - 3, WATER + 8)]));
	tombs.append(shapes::closed([vec2(x - w - 16, top + 14), vec2(x + w + 16, top + 14), vec2(x + w + 12, top + 38), vec2(x - w - 12, top + 38)]));
	tombs.append(shapes::closed([vec2(x - w + 4, top), vec2(x + w - 4, top), vec2(x + w + 2, top + 16), vec2(x - w - 2, top + 16)]));
	let face = shapes::closed([vec2(x + lit * (w - 22), top + 40), vec2(x + lit * (w - 4), top + 40), vec2(x + lit * (w - 1), WATER + 4), vec2(x + lit * (w - 19), WATER + 4)]);
	lit_faces.append(face.copy());
	tomb_lit.append(face);
	tomb_lit.append(shapes::sliver([vec2(x - w - 12, top + 17), vec2(x + w + 12, top + 17)], 3.0));
	tomb_lit.append(shapes::sliver([vec2(x - w + 2, top + 3), vec2(x + w - 2, top + 3)], 2.6));
	reflections.append(engraving::moon_road(x + lit * (w - 12), WATER + 10, WATER + 170, 26.0, 30 + k));
	for r in [w + 14, w + 34] { ripples.append(shapes::sliver(shapes::ellipse_points(vec2(x, WATER + 6), r, r * 0.12, 36).extract(1, 17), 2.6)); }
	let at = vec2(x - lit * 10.0, top);
	let s = lit;
	let body = shapes::loop_curve([at + vec2(-58 * s, 20), at + vec2(-44 * s, 4), at + vec2(-30 * s, -20), at + vec2(-18 * s, -46), at + vec2(2 * s, -64), at + vec2(14 * s, -70), at + vec2(24 * s, -66), at + vec2(40 * s, -61), at + vec2(26 * s, -54), at + vec2(20 * s, -44), at + vec2(22 * s, -24), at + vec2(10 * s, -4), at + vec2(4 * s, 0), at + vec2(-40 * s, 12)], 5);
	ravens.append(shapes::shape(body));
	ravens.append(shapes::closed([at + vec2(22 * s, -69), at + vec2(54 * s, -61), at + vec2(22 * s, -55)]));
	rims.append(rim(body, 6, 22));
}
// and some flying
fn flier(f, s) {
	shapes::loop_curve([f + vec2(-60, -30) * s, f + vec2(-20, -6) * s, f + vec2(0, -8) * s, f + vec2(14, -4) * s, f + vec2(60, -36) * s, f + vec2(28, 6) * s, f + vec2(10, 12) * s, f + vec2(-4, 12) * s, f + vec2(-24, 6) * s], 5)
}
for q in [[880.0, 470.0, 1.0], [300.0, 640.0, 0.7], [790.0, 1100.0, 0.62]] {
	let pts = flier(vec2(q[0], q[1]), q[2]);
	ravens.append(shapes::shape(pts));
	rims.append(rim(pts, 1, 18));
}

// ---- the ink ----

let bare = herald.copy().append(pale.copy()).append(feet.copy()).append(ribbon.copy()).append(sea.copy()).append(tombs.copy()).append(ravens.copy()).append(drowned.copy()).append(OUT.copy());
let night = ut::glow_rings(ut::picture(), bare, MASK, 60.0, 1100.0, 3.1, [0.8, 1.3, 1.8, 2.3, 2.7], #{ seed: 7, colour: ut::glow([[0.0, SEA], [0.3, TEAL], [0.62, INDIGO], [1.0, INK]], MASK, 1150.0) });

let figure = new_canvas();
engraving::mass(figure, rags, rag_folds.copy().append(rag_holes.copy()).append(pale.copy()).append(ribbon.copy()).append(OUT.copy()), INDIGO, 1.3);
figure.add(engraving::shade(rags, 2.0, #{ angle: [0.9], roughness: 0.5, lit: vec2(0, -20) }).erase_inside(pale.copy().append(ribbon.copy()).append(rag_holes.copy()).append(OUT.copy()), NZ), inks::fine(INK, 1.0));
figure.add(rag_creases.erase_inside(herald_front.copy().append(pale.copy()).append(ribbon.copy()).append(OUT.copy()), NZ), inks::fine(INK, 1.2));
figure.add(rags.copy().erase_inside(herald_front.copy().append(pale.copy()).append(ribbon.copy()).append(OUT.copy()), NZ), inks::detail(INK, 1.0));
figure.add(engraving::shade(feet, 2.0, #{ angle: [0.6], roughness: 0.4, lit: vec2(-6, -6) }).erase_inside(robe.copy().append(ribbon.copy()), NZ), inks::fine(TEAL, 0.7));
figure.add(feet.copy().erase_inside(robe.copy().append(ribbon.copy()), NZ), inks::detail(INK, 1.0));
engraving::mass(figure, robe.copy().append(hood.copy()), pale.copy().append(ribbon.copy()).append(robe_folds.copy()).append(hood_rim.copy()).append(backlit.copy()), INK, 1.3);
figure.add(engraving::shade(mask, 2.0, #{ angle: [0.6], roughness: 0.4, lit: vec2(-8, -8) }), inks::fine(TEAL, 0.7));
engraving::mass(figure, slits, new_path(), INK, 0.9);
figure.add(mask, inks::detail(INK, 1.1));
figure.add(engraving::shade(horn.copy().append(bell.copy()), 2.2, #{ angle: [0.5], roughness: 0.4, lit: horn_across * 8.0 }).erase_inside(hands, NZ), inks::fine(TEAL, 0.7));
figure.add(horn_faces.erase_inside(hands, NZ), inks::fine(INK, 0.8));
figure.add(bands.erase_inside(hands, NZ), inks::detail(INK, 1.2));
figure.add(horn.copy().append(bell.copy()).erase_inside(hands, NZ), inks::detail(INK, 1.1));
engraving::mass(figure, bell.copy().erase_outside(new_ellipse(BELL + horn_way * 4.0, 10, 34).rotate_around(BELL, horn_way.angle()), NZ), new_path(), INK, 1.0);
figure.add(engraving::shade(hands, 2.0, #{ angle: [0.6], roughness: 0.4, lit: vec2(-5, -5) }), inks::fine(TEAL, 0.7));
figure.add(hands, inks::detail(INK, 1.0));

let banner = new_canvas();
banner.add(engraving::shade(ribbon, 2.6, #{ angle: [1.2], roughness: 0.6, lit: vec2(0, -10) }), inks::fine(TEAL, 0.6));
banner.add(ribbon_edges, inks::detail(INK, 1.0));
banner.add(new_polyline([ribbon_line[0] + shapes::offset(ribbon_line, 20.0)[0] - ribbon_line[0], ribbon_line[0] + shapes::offset(ribbon_line, -20.0)[0] - ribbon_line[0]]), inks::detail(INK, 1.0));
banner.add(writing);
engraving::mass(banner, tie, new_path(), BLOOD, 1.0);

let below = new_canvas();
let glints = engraving::moon_road(604.0, WATER + 6.0, B.py1, 120.0, 9);
engraving::black_water(below, sea, drowned.copy().append(tombs.copy()).append(ribbon.copy()).append(ripples.copy()).append(glints).append(reflections).append(OUT.copy()), INK, #{ gap: 2.4, seed: 8 });
engraving::mass(below, tombs, ribbon.copy().append(tomb_lit.copy()).append(drowned.copy()).append(ravens.copy()).append(OUT.copy()), INK, 1.3);
below.add(engraving::shade(lit_faces, 2.4, #{ angle: [1.1], roughness: 0.5, lit: vec2(0, -30) }).erase_inside(drowned.copy().append(ravens.copy()).append(ribbon.copy()), NZ), inks::fine(TEAL, 0.8));
below.add(engraving::shade(drowned, 2.2, #{ angle: [0.8], roughness: 0.5, lit: vec2(-8, -10) }).erase_inside(ribbon, NZ), inks::fine(TEAL, 0.7));
below.add(drowned.copy().erase_inside(ribbon.copy().append(sea.copy()), NZ), inks::detail(INK, 0.9));
engraving::mass(below, ravens, rims, INK, 1.0);

leaf.figures.add(night).add(below).add(figure).add(banner);
journal_entry.add(ut::page(leaf));
