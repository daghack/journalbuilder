// Her veil. Come up out of the water off the jetty the night Maren went
// under, and pressed in the book: a long veil of tulle, sheer, folded on
// itself, its edges worked in lace, a lock of white hair caught in it and
// its crescent pin still through it; and sewn into it a square of black
// lace pierced with nine holes, a knot at its head (turning_grille's
// grille, as it first lies). Laid on the great bell's square (the bells
// page), the knot to the cross, and turned as the moon goes round, it
// reads what keys the road.

import "lib/inks" as inks;
import "lib/chance" as chance;
import "lib/shapes" as shapes;
import "lib/leaves" as leaves;
import "lib/engraving" as engraving;
import "lib/moonwater" as mw;

const INK = mw::ink();
const TEAL = mw::teal();
seed(4101);

let puzzle = chain("moonwater");
let secrets = puzzle.run();
let grille = secrets.get("veil.grille").value();

let leaf = mw::leaf("veil", 41, #{ stains: 3, fold: "across" });
mw::heading(leaf, "HER VEIL", vec2(600, 88), 64.0);


// ---- her, under it ----

let CELL = mw::grille_cell();
let N = grille.size;
let SIDE = CELL * N;
let P = vec2(600, 700);
let panel = new_rectangle(P, SIDE + 64, SIDE + 64);
let BLOOD = mw::blood();

// Her face: from the parting of her hair to her chin, the jaw narrowing.
let face_r = [[0.0, 440.0], [70.0, 462.0], [132.0, 540.0], [158.0, 660.0], [152.0, 790.0], [128.0, 900.0], [86.0, 978.0], [36.0, 1010.0], [0.0, 1016.0]];
let face_pts = face_r.map(|p| vec2(600.0 + p[0], p[1]));
let face_left = face_r.map(|p| vec2(600.0 - p[0], p[1]));
let face = shapes::closed(shapes::curve(face_pts, 6) + shapes::reversed(shapes::curve(face_left, 6)));
// Her neck, her shoulders and the hollow of her throat.
let neck = shapes::closed([vec2(538, 970), vec2(662, 970), vec2(676, 1140), vec2(860, 1210), vec2(1000, 1300), vec2(1040, 1430), vec2(160, 1430), vec2(200, 1300), vec2(340, 1210), vec2(524, 1140)]);
// Her hair: parted, falling either side of her face and over her
// shoulders, black, its strands lit.
let hair_left = shapes::closed(shapes::curve([vec2(598, 436), vec2(520, 452), vec2(452, 520), vec2(430, 640), vec2(440, 780), vec2(470, 930), vec2(500, 1050), vec2(470, 1180), vec2(400, 1320), vec2(370, 1430),
	vec2(220, 1430), vec2(250, 1300), vec2(290, 1120), vec2(300, 900), vec2(330, 640), vec2(400, 480), vec2(500, 410), vec2(598, 396)], 5));
let hair_right = shapes::closed(shapes::curve([vec2(602, 396), vec2(700, 410), vec2(800, 480), vec2(870, 640), vec2(900, 900), vec2(930, 1120), vec2(980, 1300), vec2(1000, 1430),
	vec2(850, 1430), vec2(820, 1320), vec2(740, 1180), vec2(700, 1050), vec2(730, 930), vec2(760, 780), vec2(770, 640), vec2(748, 520), vec2(680, 452), vec2(602, 436)], 5));
let hair = new_path().append(hair_left).append(hair_right);
let lit_strands = new_path();
for flip in [1.0, -1.0] {
	for k in 0..7 {
		let f = k / 6.0;
		let x0 = 600.0 - flip * (30.0 + 60.0 * f);
		let pts = [vec2(x0, 420.0 + 8.0 * f), vec2(600.0 - flip * (120.0 + 70.0 * f), 520.0), vec2(600.0 - flip * (180.0 + 60.0 * f), 760.0), vec2(600.0 - flip * (170.0 + 90.0 * f), 1000.0), vec2(600.0 - flip * (210.0 + 120.0 * f), 1260.0), vec2(600.0 - flip * (250.0 + 110.0 * f), 1440.0)];
		lit_strands.append(shapes::sliver(shapes::curve(pts, 6), 2.2 + 2.0 * chance::of(41, k, (flip * 3.0).to_int() + 3)));
	}
}

// The veil, put back from her face but for the lace across her eyes: a
// fall of sheer net from over her crown down past her shoulders, lace at
// its edges.
let veil_r = [[0.0, 300.0], [120.0, 312.0], [250.0, 400.0], [330.0, 600.0], [370.0, 860.0], [420.0, 1140.0], [470.0, 1430.0]];
let veil = shapes::closed(shapes::curve(veil_r.map(|p| vec2(600.0 + p[0], p[1])), 6) + shapes::reversed(shapes::curve(veil_r.map(|p| vec2(600.0 - p[0] * 1.06, p[1])), 6)));
let net = new_canvas();
let tulle = veil.hatch(9.0, #{ angle: [0.62, -0.62], roughness: 0.3 });
tulle.erase_inside(face, #{ fill_rule: "nonzero" }).erase_inside(neck, #{ fill_rule: "nonzero" }).erase_inside(hair, #{ fill_rule: "nonzero" }).erase_inside(panel);
net.add(tulle, inks::fine(INK, 0.55));
let lace = new_path();
let picots = new_path();
for flip in [1.0, -1.06] {
	let edge = shapes::curve(veil_r.map(|p| vec2(600.0 + flip * p[0], p[1])), 10);
	for j in 0..(edge.len() - 1) {
		let a = edge[j];
		let b = edge[j + 1];
		let out = vec2(b.y - a.y, a.x - b.x).normalized() * (if flip > 0.0 { 1.0 } else { -1.0 });
		let mid = (a + b) / 2.0;
		let d = (b - a).length();
		lace.append(new_polyline(shapes::curve([a, mid + out * d * 0.45, b], 4)));
		picots.append(new_circle(mid + out * (d * 0.45 + 4.0), 2.2));
	}
}
net.add(lace.erase_inside(neck, #{ fill_rule: "nonzero" }), inks::detail(INK, 1.0));
net.add(picots.erase_inside(neck, #{ fill_rule: "nonzero" }), inks::detail(INK, 0.8));

// Her, drawn: the face and throat bare in the moonlight, their far side
// shaded; her mouth dark as the lake; a trickle of the lake from under
// the lace down her cheek; the hollow of her throat and her collarbones.
let skin = new_canvas();
let bare_face = new_path().append(face).append(neck);
skin.add(engraving::shade(face, 3.0, #{ angle: [1.35], roughness: 0.5, lit: vec2(-70, -40) }).erase_inside(panel).erase_inside(hair, #{ fill_rule: "nonzero" }), inks::fine(INK, 0.8));
skin.add(engraving::shade(neck, 3.2, #{ angle: [1.2], roughness: 0.5, lit: vec2(-60, -20) }).erase_inside(hair, #{ fill_rule: "nonzero" }), inks::fine(INK, 0.8));
let under_chin = shapes::closed(shapes::curve([vec2(540, 1000), vec2(600, 1030), vec2(662, 1000), vec2(668, 1060), vec2(600, 1080), vec2(534, 1060)], 5));
skin.add(under_chin.hatch(2.6, #{ angle: [0.2], roughness: 0.4 }), inks::fine(INK, 0.8));
skin.add(new_polyline(shapes::curve([vec2(560, 1186), vec2(600, 1172), vec2(640, 1186)], 6)), inks::detail(INK, 1.0));
skin.add(new_polyline(shapes::curve([vec2(470, 1214), vec2(530, 1196), vec2(580, 1206)], 6)), inks::detail(INK, 1.0));
skin.add(new_polyline(shapes::curve([vec2(620, 1206), vec2(670, 1196), vec2(730, 1214)], 6)), inks::detail(INK, 1.0));
skin.add(new_polyline(shapes::curve([vec2(538, 980), vec2(532, 1080), vec2(524, 1140)], 6)), inks::detail(INK, 1.1));
skin.add(new_polyline(shapes::curve([vec2(662, 980), vec2(668, 1080), vec2(676, 1140)], 6)), inks::detail(INK, 1.1));
// The tip of her nose, just showing under the lace.
skin.add(new_polyline(shapes::curve([vec2(580, 884), vec2(592, 892), vec2(608, 892), vec2(620, 884)], 6)), inks::detail(INK, 1.0));
// Her mouth.
let upper = shapes::closed(shapes::curve([vec2(548, 938), vec2(572, 922), vec2(592, 920), vec2(600, 926), vec2(608, 920), vec2(628, 922), vec2(652, 938), vec2(600, 942)], 6));
let lower = shapes::closed(shapes::curve([vec2(550, 940), vec2(600, 944), vec2(650, 940), vec2(628, 962), vec2(600, 968), vec2(572, 962)], 6));
let lips = new_path().append(upper).append(lower);
skin.add(lips.hatch(1.6, #{ angle: [0.15, 1.7], roughness: 0.3 }).erase_inside(shapes::sliver([vec2(574, 952), vec2(600, 956), vec2(624, 952)], 4.0)), inks::fine(BLOOD, 1.0));
skin.add(lips, inks::detail(BLOOD, 1.2));
skin.add(new_polyline(shapes::curve([vec2(548, 938), vec2(600, 942), vec2(652, 938)], 6)), inks::contour(INK, 1.3));
let trickle = shapes::closed(shapes::tube([vec2(520, 872), vec2(516, 920), vec2(522, 980), vec2(530, 1040)], [6.0, 4.0, 3.0, 0.8]));
engraving::dark(skin, trickle, INK, 1.0);
// The choker, and her crescent pin hung from it at her throat.
let PIN = vec2(600, 1128);
skin.add(new_polyline(shapes::curve([vec2(528, 1100), vec2(600, 1118), vec2(672, 1100)], 6)), inks::contour(INK, 3.0));
let m = art::moon(PIN, 20, 0.86);
skin.add(m.outline, inks::contour(INK, 1.6));
engraving::dark(skin, m.dark, INK, 1.2);

// Her hair over all but her face.
let locks = new_canvas();
engraving::mass(locks, hair, lit_strands, INK, 1.3);
let loose = mw::strands(vec2(300, 1100), vec2(140, 1440), 10, 30.0, 41).append(mw::strands(vec2(900, 1100), vec2(1080, 1440), 10, 30.0, 42));
locks.add(loose, inks::fine(INK, 0.9));


// ---- the lace across her eyes: black, pierced ----

let holes = new_path();
for h in grille.holes {
	let at = P + vec2(-SIDE / 2.0 + (h % N + 0.5) * CELL, -SIDE / 2.0 + (h / N + 0.5) * CELL);
	holes.append(new_rectangle(at, CELL - 6, CELL - 6));
}
let black = new_canvas();
// Its border: a band of lace, crescents and drops cut out of it.
let border_bare = new_path();
for k in 0..(4 * (N + 1)) {
	let t = k * 1.0 / (N + 1);
	let s = (k / (N + 1)).to_int();
	let f = t - s;
	let half = SIDE / 2.0 + 16.0;
	let at = if s == 0 { P + vec2(-half + 2.0 * half * f, -half) } else if s == 1 { P + vec2(half, -half + 2.0 * half * f) } else if s == 2 { P + vec2(half - 2.0 * half * f, half) } else { P + vec2(-half, half - 2.0 * half * f) };
	border_bare.append(new_circle(at, 4.0));
	let next = at + (if s == 0 { vec2(CELL / 2.0, 0) } else if s == 1 { vec2(0, CELL / 2.0) } else if s == 2 { vec2(-CELL / 2.0, 0) } else { vec2(0, -CELL / 2.0) });
	border_bare.append(shapes::sliver(shapes::arc_points(next, 6.0, 0.4, PI() * 1.6, 8).map(|p| p), 2.4));
}
engraving::mass(black, panel, new_path().append(holes).append(border_bare), INK, 1.1);
// The holes' edges, oversewn, and the cells ruled faint across the black.
let stitch = new_path();
for h in grille.holes {
	let at = P + vec2(-SIDE / 2.0 + (h % N + 0.5) * CELL, -SIDE / 2.0 + (h / N + 0.5) * CELL);
	let r = (CELL - 6) / 2.0;
	for j in 0..8 {
		let f = -r + (2.0 * r) * (j + 0.5) / 8.0;
		stitch.append(new_line(at + vec2(f, -r - 3), at + vec2(f, -r + 1)));
		stitch.append(new_line(at + vec2(f, r - 1), at + vec2(f, r + 3)));
		stitch.append(new_line(at + vec2(-r - 3, f), at + vec2(-r + 1, f)));
		stitch.append(new_line(at + vec2(r - 1, f), at + vec2(r + 3, f)));
	}
}
black.add(stitch, inks::detail(INK, 0.9));
black.add(new_rectangle(P, SIDE + 64, SIDE + 64), inks::contour(INK, 1.6));
// The knot at its head, in teal: the end that lies to the bell's cross.
let K = P + vec2(0, -SIDE / 2.0 - 50);
let knot = new_canvas();
knot.add(new_ellipse(K, 11, 8), inks::contour(TEAL, 2.0));
knot.add(new_polyline(shapes::curve([K + vec2(-8, 2), K + vec2(-40, -18), K + vec2(-52, 4), K + vec2(-10, 6)], 6)), inks::contour(TEAL, 1.8));
knot.add(new_polyline(shapes::curve([K + vec2(8, 2), K + vec2(40, -18), K + vec2(52, 4), K + vec2(10, 6)], 6)), inks::contour(TEAL, 1.8));
knot.add(new_polyline(shapes::curve([K + vec2(-4, 8), K + vec2(-14, 30), K + vec2(-22, 44)], 6)), inks::contour(TEAL, 1.6));
knot.add(new_polyline(shapes::curve([K + vec2(4, 8), K + vec2(16, 28), K + vec2(26, 40)], 6)), inks::contour(TEAL, 1.6));

// A few come loose across her face and the lace, as the wind has them.
let across = new_canvas();
across.add(mw::strands(vec2(470, 520), vec2(780, 1010), 5, 40.0, 43).erase_inside(holes), inks::fine(INK, 1.0));
leaf.figures.add(net).add(skin).add(locks).add(black).add(knot).add(across);
leaves::clear(leaf, veil, 10);
leaves::clear(leaf, panel, 10);

mw::jot(leaf, "Her veil came up off the jetty the night Maren went under; I have seen it on her since. Lay it on the great bell's square, its knot to the cross, and read through it row by row; then turn it a quarter the way a clock's hands go, and read again, till it has come round.", vec2(80, 1446), 1040, #{ size: 25.0, turn: -0.003 });

mw::folio(leaf, 4);
journal_entry.add(mw::bind(leaf));
