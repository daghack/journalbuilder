// The Ossuary Psalter: the sexton's psalter of Saint Ysolt-under-Fen, its
// secrets kept in a sigil, the pillars of the nave, the rose window, the
// churchyard railings, an epitaph, the stars over the spire and the bells.
// The accounts and the secrets are placeholders for your own.
//
// Once a journal of 5 entries (psalter_title, psalter_vespers,
// psalter_nave, psalter_churchyard, psalter_belfry), now one: a section for
// each, each starting from its own seed, its constants carrying its name
// (PSALTER_TITLE_INK).

import "lib/inks" as inks;
import "lib/shapes" as shapes;
import "lib/leaves" as leaves;
import "lib/engraving" as engraving;
import "lib/psalter" as ps;
import "lib/plates" as plates;
import "lib/gothic" as gothic;

// ==== psalter_title ====

// The title: the psalter's frontispiece. A pointed arch of three orders,
// crocketed, a bramble climbing its jambs; inside, the title in
// blackletter, a skull over crossed bones, MEMENTO MORI on a ribbon, and
// whose book it is. His account walls the leaf outside the arch.

seed(1101);

const PSALTER_TITLE_INK = ps::ink();
const PSALTER_TITLE_BLOOD = ps::blood();
const PSALTER_TITLE_SEPIA = ps::sepia();


let leaf = ps::leaf("title", 11, #{ stains: 2, foxing: 120 });
let C = 600.0;
let SPRING = 760.0;
let FOOT = 1440.0;
let left = vec2(170, SPRING);
let right = vec2(1030, SPRING);
let SHARP = 0.62;

// `pts` back to front, as a new array.
let backward = |pts| { let r = []; for k in 0..pts.len() { r.push(pts[pts.len() - 1 - k]); } r };

// An order of the arch, `d` inside it, run down its jambs to the foot.
let order = |d| {
	let pts = shapes::arch_order(left, right, SHARP, d, 28);
	[vec2(pts[0].x, FOOT)] + pts + [vec2(pts[pts.len() - 1].x, FOOT)]
};

// ---- the arch ----

let arch = new_canvas();
let outer = order.call(-44.0);
let hollow = shapes::closed(order.call(-30.0) + backward.call(shapes::arch_order(left, right, SHARP, -14.0, 28)));
// Dog-tooth in the hollow: little four-leaved stars left bare.
let teeth = new_path();
let along = order.call(-22.0);
for at in new_polyline(along).points_along(48) {
	teeth.append(shapes::shape(shapes::foil_points(at.position, 6.5, 4, 0.55, PI() / 4.0)));
}
arch.add(engraving::mass(hollow, teeth, PSALTER_TITLE_INK, 1.8));
arch.add(new_polyline(outer), inks::contour(PSALTER_TITLE_INK, 2.4));
arch.add(new_polyline(order.call(-38.0)), inks::detail(PSALTER_TITLE_INK, 1.0));
arch.add(new_polyline(order.call(-6.0)), inks::detail(PSALTER_TITLE_INK, 1.1));
arch.add(new_polyline(order.call(0.0)), inks::contour(PSALTER_TITLE_INK, 1.8));
// The outer moulding shaded.
let band = shapes::shape(order.call(-44.0) + backward.call(order.call(-30.0)));
arch.add(band.hatch(4.0, #{ angle: [0.9], roughness: 1.0 }), inks::fine(PSALTER_TITLE_SEPIA, 0.8));

// Crockets up the outer order: leaves curling out from the stone.
let rim = new_polyline(shapes::arch_order(left, right, SHARP, -44.0, 28));
let crockets = new_path();
let along_rim = rim.points_along(13);
for (p, k) in along_rim {
	if k == 0 || k == 6 || k == 12 { continue; }
	let at = p.position;
	let tangent = shapes::polar(p.angle);
	let outward = vec2(tangent.y, -tangent.x);
	crockets.append(new_tube([at, at + outward * 16 + tangent * 6, at + outward * 26 + tangent * 18, at + outward * 18 + tangent * 26], [12.0, 10.0, 7.0, 2.0]));
}
let apex = along_rim[6].position;
// The finial: a trefoil on a stem.
crockets.append(shapes::closed([apex + vec2(-6, 2), apex + vec2(-5, -46), apex + vec2(5, -46), apex + vec2(6, 2)]));
crockets.append(shapes::closed(shapes::foil_points(apex + vec2(0, -66), 26, 3, 0.4, -PI() / 2.0)));
let fin = new_canvas();
fin.add(engraving::dark(crockets, PSALTER_TITLE_INK, 2.0));
arch.add(fin);

// Capitals at the springing, and the plinth.
let stones = new_path();
for side in [-1.0, 1.0] {
	let x = C + side * 451;
	stones.append(shapes::closed([vec2(x - 40, SPRING - 22), vec2(x + 40, SPRING - 22), vec2(x + 30, SPRING + 8), vec2(x - 30, SPRING + 8)]));
	stones.append(shapes::closed([vec2(x - 44, FOOT - 6), vec2(x + 44, FOOT - 6), vec2(x + 50, FOOT + 34), vec2(x - 50, FOOT + 34)]));
}
let capitals = new_canvas();
capitals.add(engraving::mass(stones, new_path(), PSALTER_TITLE_INK, 2.0));
arch.add(capitals);
arch.add(new_line(vec2(130, FOOT + 34), vec2(1070, FOOT + 34)), inks::contour(PSALTER_TITLE_INK, 2.0));
leaves::place(leaf, arch, 12);

// ---- the title ----

let words = new_canvas();
for line in [["THE", 380.0, 46.0], ["OSSUARY", 470.0, 88.0], ["PSALTER", 580.0, 88.0]] {
	words.add(leaves::centred(line[0], vec2(C, line[1]), leaves::title_hand(line[2], PSALTER_TITLE_INK)));
}
// A rule under it, a lozenge at its middle.
words.add(new_line(vec2(380, 650), vec2(578, 650)), inks::contour(PSALTER_TITLE_INK, 1.6));
words.add(new_line(vec2(622, 650), vec2(820, 650)), inks::contour(PSALTER_TITLE_INK, 1.6));
let lozenge = shapes::shape([vec2(C, 638), vec2(C + 14, 650), vec2(C, 662), vec2(C - 14, 650)]);
words.add(lozenge, inks::contour(PSALTER_TITLE_INK, 1.6));
words.add(engraving::dark(lozenge, PSALTER_TITLE_INK, 2.0));
leaf.figures.add(words);

// ---- the skull, the bones behind it ----

let S = vec2(C, 880);
let K = 0.8;
let rel = |x, y| S + vec2(x * K, y * K);
let halves = |pts| {
	let r = pts.map(|p| rel.call(p[0], p[1]));
	r = shapes::curve(r, 6);
	let all = r.map(|p| p);
	for k in 1..r.len() - 1 {
		let p = r[r.len() - 1 - k];
		all.push(vec2(2.0 * S.x - p.x, p.y));
	}
	all
};
let skull_pts = halves.call([[0, -170], [58, -164], [104, -140], [138, -100], [157, -48], [160, 2], [153, 46], [143, 78], [152, 98], [142, 120], [118, 130], [100, 146], [92, 176], [84, 202], [80, 236], [74, 264], [54, 284], [28, 294], [0, 296]]);
let skull = shapes::closed(skull_pts);

// The bones, crossed behind: each a shaft and a knuckle of two knobs at
// either end, outlined as one.
let bone = |a, b| {
	let way = (b - a).normalized();
	let across = vec2(-way.y, way.x);
	let m = (a + b) / 2.0;
	let parts = [shapes::closed([a + across * 13, m + across * 9, b + across * 13, b - across * 13, m - across * 9, a - across * 13])];
	for end in [[a, -1.0], [b, 1.0]] {
		for s in [-1.0, 1.0] {
			parts.push(new_circle(end[0] + across * s * 12 + way * end[1] * 4, 17));
		}
	}
	let whole = new_path().append(parts.map(|p| p));
	let outline = new_path();
	for (p, k) in parts {
		let others = new_path();
		for (q, j) in parts { if j != k { others.append(q); } }
		outline.append(p.erase_inside(others, #{ fill_rule: "nonzero" }));
	}
	#{ whole: whole, outline: outline, shade: whole.hatch(3.5, #{ angle: [0.3], fill_rule: "nonzero" }).erase_outside(shapes::shape([a - across * 40 - way * 30, b - across * 40 + way * 30, b - across * 2 + way * 30, a - across * 2 - way * 30])) }
};
let B = vec2(C, 1010);
let under = bone.call(B + vec2(-250, -150), B + vec2(250, 150));
let over = bone.call(B + vec2(250, -150), B + vec2(-250, 150));
// Both behind the skull, the one over the other.
let bones = new_canvas().keep_bare(skull, #{ fill_rule: "nonzero" });
bones.add(under.outline, inks::contour(PSALTER_TITLE_INK, 2.2));
bones.add(under.shade, inks::detail(PSALTER_TITLE_INK, 0.8));
bones.add(over.outline, inks::contour(PSALTER_TITLE_INK, 2.2), #{ covers: over.whole, fill_rule: "nonzero" });
bones.add(over.shade, inks::detail(PSALTER_TITLE_INK, 0.8));
leaf.figures.add(bones);

// The skull itself: drawn in line, shaded to the right, its hollows dark.
let head = new_canvas();
head.add(skull, inks::contour(PSALTER_TITLE_INK, 2.6));
// Lit from the upper left: hatched where the light falls off, crossed
// where it's gone.
head.add(skull.hatch(3.4, #{ angle: [0.95], roughness: 0.8 }).erase_inside(new_ellipse(rel.call(-30, -46), 140 * K, 196 * K)).erase_inside(new_rectangle(rel.call(-6, 234), 120 * K, 62 * K)), inks::detail(PSALTER_TITLE_INK, 0.9));
head.add(skull.hatch(3.8, #{ angle: [2.3], roughness: 0.8 }).erase_inside(new_ellipse(rel.call(-22, -36), 158 * K, 218 * K)).erase_inside(new_rectangle(rel.call(0, 234), 132 * K, 62 * K)), inks::detail(PSALTER_TITLE_INK, 0.8));
let socket = |c, flip| {
	let pts = [[-32, -24], [-4, -30], [28, -22], [38, 2], [30, 26], [0, 30], [-26, 22], [-36, -2]].map(|p| {
		rel.call(c[0] + p[0] * flip, c[1] + p[1])
	});
	shapes::closed(shapes::loop_curve(pts, 6))
};
let hollows = new_path();
hollows.append(socket.call([62.0, 46.0], 1.0)).append(socket.call([-62.0, 46.0], -1.0));
// The brows over the sockets and the hollows under the cheekbones, hatched.
let shaded = new_path();
for flip in [-1.0, 1.0] {
	let c = rel.call(flip * 62, 46);
	let brow = socket.call([flip * 62, 46.0], flip).scale_by(vec2(1.4, 1.5)).translate_by(vec2(c.x * -0.4, c.y * -0.5));
	shaded.append(brow.hatch(3.2, #{ angle: [flip * 0.5 + 1.57], roughness: 0.6 }).erase_inside(socket.call([flip * 62, 46.0], flip), #{ fill_rule: "nonzero" })
		.erase_inside(new_rectangle(c + vec2(0, 60), 300, 120)));
	head.add(socket.call([flip * 62, 46.0], flip).scale_by(vec2(1.15, 1.15)).translate_by(c * -0.15), inks::detail(PSALTER_TITLE_INK, 0.9));
	shaded.append(shapes::shape([rel.call(flip * 88, 128), rel.call(flip * 146, 116), rel.call(flip * 132, 150), rel.call(flip * 96, 206), rel.call(flip * 84, 186)]).hatch(3.0, #{ angle: [flip * 0.9], roughness: 0.6 }));
	shaded.append(shapes::shape([rel.call(flip * 132, 44), rel.call(flip * 158, 30), rel.call(flip * 156, 70), rel.call(flip * 140, 84)]).hatch(3.0, #{ angle: [0.3], roughness: 0.6 }));
}
head.add(shaded, inks::detail(PSALTER_TITLE_INK, 0.8));
let nose = [[0, 96], [15, 116], [20, 140], [10, 152], [0, 142], [-10, 152], [-20, 140], [-15, 116]].map(|p| rel.call(p[0], p[1]));
hollows.append(shapes::closed(nose));
// The teeth, each drawn, a dark seam where the rows meet.
hollows.append(shapes::closed([rel.call(-64, 232), rel.call(64, 232), rel.call(58, 237), rel.call(-58, 237)]));
let teeth = new_path();
for k in 0..8 {
	let x = -56.0 + k * 14.0;
	let lean = x * 0.06;
	teeth.append(new_curve([rel.call(x + 1, 206), rel.call(x + 13, 206), rel.call(x + 12 + lean, 231), rel.call(x + 7 + lean, 233), rel.call(x + 2 + lean, 231)], #{ closed: true }));
	teeth.append(new_curve([rel.call(x + 2 + lean, 238), rel.call(x + 7 + lean, 236), rel.call(x + 12 + lean, 238), rel.call(x + 12, 262), rel.call(x + 2, 262)], #{ closed: true }));
}
head.add(teeth, inks::detail(PSALTER_TITLE_INK, 1.0));
// The hollows under the cheekbones, and the temples.
for flip in [-1.0, 1.0] {
	hollows.append(shapes::closed([rel.call(flip * 96, 136), rel.call(flip * 120, 132), rel.call(flip * 92, 196), rel.call(flip * 84, 176)]));
}
head.add(engraving::mass(hollows, new_path(), PSALTER_TITLE_INK, 1.8));
// The sutures and a crack.
head.add(new_curve([rel.call(-120, -96), rel.call(-70, -112), rel.call(-30, -104), rel.call(0, -118), rel.call(36, -106), rel.call(80, -116), rel.call(122, -96)]), inks::detail(PSALTER_TITLE_INK, 1.0));
head.add(new_polyline([rel.call(-46, -160), rel.call(-38, -132), rel.call(-50, -110), rel.call(-36, -82), rel.call(-44, -62)]), inks::detail(PSALTER_TITLE_INK, 1.2));
head.add(new_curve([rel.call(-74, 210), rel.call(-70, 236), rel.call(-62, 270)]), inks::detail(PSALTER_TITLE_INK, 1.0));
head.add(new_curve([rel.call(74, 210), rel.call(70, 236), rel.call(62, 270)]), inks::detail(PSALTER_TITLE_INK, 1.0));
leaf.figures.add(head);

// ---- the ribbon ----

let ribbon = new_canvas();
let RY = 1200.0;
let top = [];
let bottom = [];
for j in 0..=16 {
	let x = 330.0 + 540.0 * j / 16.0;
	let y = RY + 10.0 * (PI() * j / 8.0).sin();
	top.push(vec2(x, y));
	bottom.push(vec2(x, y + 58));
}
let face = shapes::shape(top + backward.call(bottom));
for side in [-1.0, 1.0] {
	let x0 = C + side * 270;
	let x1 = C + side * 340;
	let tail = shapes::shape([vec2(x0, RY + 14), vec2(x1, RY + 14), vec2(x1 - side * 22, RY + 44), vec2(x1, RY + 74), vec2(x0, RY + 74)]);
	let fold = shapes::shape([vec2(x0, RY + 58), vec2(x0 - side * 10, RY + 74), vec2(x0, RY + 74)]);
	ribbon.add(tail, inks::contour(PSALTER_TITLE_INK, 1.8));
	ribbon.add(tail.hatch(4.0, #{ angle: [0.5] }), inks::fine(PSALTER_TITLE_SEPIA, 0.9));
	let shut = new_canvas();
	shut.add(engraving::dark(fold, PSALTER_TITLE_INK, 1.5));
	ribbon.add(shut);
}
ribbon.add(face, inks::contour(PSALTER_TITLE_INK, 2.0), #{ covers: true, fill_rule: "nonzero" });
ribbon.add(leaves::centred("MEMENTO MORI", vec2(C, RY + 31), leaves::carved_hand(36.0, PSALTER_TITLE_INK)));
leaf.figures.add(ribbon);

// ---- the bramble up the jambs ----

for side in [-1.0, 1.0] {
	let x = C + side * 404;
	let briar = new_curve([vec2(x, FOOT - 10), vec2(x + side * 8, 1250), vec2(x - side * 6, 1050), vec2(x + side * 4, 880), vec2(x - side * 10, 720)]);
	let plant = art::bramble_along(briar, 26.0, #{ seed: if side < 0.0 { 3 } else { 8 }, origin: vec2(x, FOOT - 10), thickness: 2.0 });
	leaf.figures.add(new_canvas().add(plant, #{ vines: inks::contour(PSALTER_TITLE_INK, 1.3), leaves: inks::detail(PSALTER_TITLE_INK, 0.9), flowers: inks::detail(PSALTER_TITLE_INK, 1.0) }));
}

// ---- whose book ----

let whose = leaves::note("The sexton's book, of Saint Ysolt-under-Fen.", vec2(236, 1282), 760, #{ ink: PSALTER_TITLE_INK, size: 29 });
leaf.figures.add(whose.canvas);
let warning = leaves::note("Do not ring the bells.", vec2(440, 1352), 360, #{ size: 32, ink: PSALTER_TITLE_BLOOD, turn: -0.015 });
leaf.figures.add(warning.canvas);

journal_entry.add(leaves::bind(leaf, content("psalter"), #{ size: 20.0 }));

// ==== psalter_vespers ====

// Vespers: the spread the psalter opens on. On the left, his account in
// the old script, a wall of it, and over it in blood the sigil she drew
// on the vestry wall (sigil): a word as one line through a ring of the
// letters, the key the pillars of the nave answer to. On the right, the
// one they drowned, as he saw her before the altar: arms out, her hair
// standing up about her as though the water had not let her go, in a ring
// of thirteen candles.

seed(1301);

const PSALTER_VESPERS_INK = ps::ink();
const PSALTER_VESPERS_BLOOD = ps::blood();
const PSALTER_VESPERS_SEPIA = ps::sepia();


// ---- the left page: the sigil on the wall ----

let leaf = ps::leaf("vespers", 31);
const PSALTER_VESPERS_SIZE = 980.0;
let heart = vec2(600, 790);
let corner = heart - vec2(PSALTER_VESPERS_SIZE / 2.0, PSALTER_VESPERS_SIZE / 2.0);

// The ring of letters, each ringed, in ink: the wall runs between them.
let letters = symbol_set("letters", #{ color: PSALTER_VESPERS_INK, size: 40.0 });
let ring = illustration("sigil", #{ size: PSALTER_VESPERS_SIZE, bordered: true, glyph_ink: PSALTER_VESPERS_INK, editor: "ring" })
	.run(#{ word: symbols(27, ""), symbol_set: letters })[0];
leaves::place_open(leaf, ring.translate_by(corner), 10);
// A circle ruled under the ring, as she drew it first.
leaf.under.add(new_circle(heart, PSALTER_VESPERS_SIZE / 2.0 - 30.0), inks::pencil(PSALTER_VESPERS_SEPIA, 1.2));

// The sigil itself, laid over the wall in blood.
let line = #{ style: new_style(new_brush_style(PSALTER_VESPERS_BLOOD, "Fraktur", 7.0, #{ min_pressure: 0.5, max_pressure: 1.0, pressure_profile: "taper", pressure_wander: 0.15 }),
	inks::hand(1, 0.0, 6.0)) };
let sigil = illustration("sigil", #{ size: PSALTER_VESPERS_SIZE, show_ring: false })
	.run(#{ word: symbols(27, "LAZARUS"), symbol_set: letters, line_style: line })[0];
// Gone over again with a finer finger, not quite on the first.
let again = #{ style: new_style(new_brush_style(PSALTER_VESPERS_BLOOD, "Sanguine", 1.6, #{ min_pressure: 0.4, max_pressure: 0.9, pressure_profile: "taper" }), inks::hand(1, 0.0, 5.0)) };
let echo = illustration("sigil", #{ size: PSALTER_VESPERS_SIZE, show_ring: false })
	.run(#{ word: symbols(27, "LAZARUS"), symbol_set: letters, line_style: again })[0];

leaves::jot(leaf, "On the vestry wall, the third night, in what the fen left there. The pillars answer to it.", vec2(90, 70), 900, #{ size: 34, turn: -0.01 });

// The account's first letter, rubricated: its glyph large in blood, in a
// box ruled twice, and a briar trailing from it down the margin.
let cap = vec2(165, 268);
let framed = new_canvas();
framed.add(new_rectangle(cap, 150, 150), inks::contour(PSALTER_VESPERS_INK, 1.8));
framed.add(new_rectangle(cap, 136, 136), inks::detail(PSALTER_VESPERS_INK, 0.9));
framed.add(new_rectangle(cap, 136, 136).hatch(6.0, #{ angle: [0.8], roughness: 1.5 }), inks::fine(PSALTER_VESPERS_SEPIA, 0.7));
framed.add(write_at("t", cap, #{
	style: new_style(new_brush_style(PSALTER_VESPERS_BLOOD, "Fraktur", 5.0, #{ min_pressure: 0.6, max_pressure: 0.95, pressure_profile: "taper" }), inks::hand(2, 1.0, 1.0)),
	type: new_type_style(glyphset("eldritch"), 120),
}));
leaves::place(leaf, framed, 6);
let briar = new_curve([cap + vec2(-56, 78), vec2(102, 520), vec2(118, 760), vec2(94, 1000), vec2(114, 1240), vec2(100, 1470)]);
let plant = art::bramble_along(briar, 30.0, #{ seed: 7, origin: cap + vec2(-56, 78), thickness: 2.2 });
leaves::place_open(leaf, new_canvas().add(plant, #{ vines: inks::contour(PSALTER_VESPERS_INK, 1.3), leaves: inks::detail(PSALTER_VESPERS_INK, 0.9), flowers: inks::detail(PSALTER_VESPERS_INK, 1.0) }), 6);

let left = leaves::bind(leaf, content("psalter"), #{ size: 26.0 });
let over = new_canvas();
over.add(sigil.translate_by(corner));
over.add(echo.translate_by(corner + vec2(9, -7)));
left.add(over);
journal_entry.add(left);

// ---- the right page: the one they drowned ----

let leaf = ps::leaf("saint", 37, #{ stains: 1, foxing: 110 });
const PSALTER_VESPERS_C = 600.0;
let O = vec2(PSALTER_VESPERS_C, 820);
const PSALTER_VESPERS_R = 400.0;
let H = vec2(PSALTER_VESPERS_C, 440);

// What he set it out by: the upright, the circle, the cross at its heart.
leaf.under.add(new_line(vec2(PSALTER_VESPERS_C, 120), vec2(PSALTER_VESPERS_C, 1500)), inks::pencil(PSALTER_VESPERS_SEPIA, 1.0));
leaf.under.add(new_line(vec2(120, 820), vec2(1080, 820)), inks::pencil(PSALTER_VESPERS_SEPIA, 0.8));
leaf.under.add(new_arc(O, PSALTER_VESPERS_R + 150, -2.7, 0.5), inks::pencil(PSALTER_VESPERS_SEPIA, 0.9));
leaf.under.add(new_arc(O, PSALTER_VESPERS_R - 130, 0.9, 2.7), inks::pencil(PSALTER_VESPERS_SEPIA, 0.9));

// ---- her shape ----
// Drawn first, so what stands behind her can be cut away where she covers
// it: her head and the hair close about it, the neck, the torso thin as
// the drowned are, arms lifted as the saints' are in the old glass, the
// hands, and the shroud from the hips, torn at the hem.

let body = new_path();
body.append(shapes::closed(shapes::loop_curve([H + vec2(0, -66), H + vec2(52, -34), H + vec2(52, 30), H + vec2(26, 70), H + vec2(-26, 70), H + vec2(-52, 30), H + vec2(-52, -34)], 6)));
body.append(new_tube([vec2(PSALTER_VESPERS_C, 480), vec2(PSALTER_VESPERS_C, 525), vec2(PSALTER_VESPERS_C, 610), vec2(PSALTER_VESPERS_C, 720), vec2(PSALTER_VESPERS_C, 815)], [32.0, 124.0, 84.0, 56.0, 96.0]));
let arm = [vec2(645, 518), vec2(720, 508), vec2(790, 480), vec2(838, 426), vec2(868, 374)];
let arm_w = [44.0, 26.0, 21.0, 18.0, 13.0];
body.append(new_tube(arm, arm_w));
body.append(new_tube(shapes::mirrored(arm, PSALTER_VESPERS_C), [13.0, 18.0, 21.0, 26.0, 44.0]));
let skirt = shapes::curve([vec2(644, 800), vec2(664, 930), vec2(690, 1070), vec2(722, 1200), vec2(752, 1300)], 8);
let hem = (1..14).map(|k| {
	let x = 752.0 - 304.0 * k / 14.0;
	vec2(x, 1300 + (if k % 2 == 0 { 26.0 } else { -6.0 }) + 14.0 * (k * 2.9).sin())
});
body.append(shapes::closed(skirt + hem + shapes::mirrored(skirt, PSALTER_VESPERS_C)));
// The tatters below the hem, drifting as they did in the water.
let tatters = [];
for (p, k) in hem {
	if k % 2 == 1 { continue; }
	let t = (p.x - PSALTER_VESPERS_C) / 150.0;
	let drift = vec2(t * 50 + 20.0 * (k * 0.9).sin(), 60 + 30.0 * (k * 1.9).cos());
	let way = [p + vec2(0, -10), p + drift * 0.5 + vec2(14.0 * (k * 1.1).cos(), 0), p + drift];
	tatters.push(way);
	body.append(new_tube(way, [24.0, 14.0, 3.0]));
}
for side in [-1.0, 1.0] {
	let wrist = vec2(PSALTER_VESPERS_C + side * 268, 374);
	let palm = wrist + vec2(side * 9, -18);
	body.append(shapes::closed(shapes::loop_curve([palm + vec2(0, -16), palm + vec2(side * 13, 0), palm + vec2(0, 18), palm + vec2(-side * 12, 0)], 4)));
	for f in [[-0.25, 46.0], [-1.0, 66.0], [-1.3, 76.0], [-1.6, 70.0], [-1.9, 58.0]] {
		let a = if side > 0.0 { f[0] } else { PI() - f[0] };
		let way = shapes::polar(a);
		let base = palm + way * 8.0;
		body.append(new_tube([base, base + way * f[1] * 0.5 + vec2(side * 3, 0), base + way * f[1]], [7.0, 5.0, 1.5]));
	}
}

// ---- the ring of thirteen candles ----

// The thirteen round the ring, from just right of the top: each a point of
// the bells' system (see the belfry), named in the priests' figures, a
// candle standing out from it.
let turn_of = |k| -PI() / 2.0 + PI() / 13.0 + 2.0 * PI() * k / 13.0;
let at = |k, r| { let a = turn_of.call(k); O + shapes::polar(a) * r };
// The rings, behind her.
let rings = new_canvas().keep_bare(body, #{ fill_rule: "nonzero" });
rings.add(new_circle(O, PSALTER_VESPERS_R), inks::contour(PSALTER_VESPERS_INK, 2.2));
rings.add(new_circle(O, PSALTER_VESPERS_R - 9), inks::detail(PSALTER_VESPERS_INK, 1.1));
rings.add(new_circle(O, PSALTER_VESPERS_R - 50), inks::contour(PSALTER_VESPERS_INK, 1.6));
rings.add(new_circle(O, PSALTER_VESPERS_R - 57), inks::detail(PSALTER_VESPERS_INK, 0.9));
// The thirteen-pointed star, every fifth joined, and every third, fainter.
let star = new_path().move_to(at.call(0, PSALTER_VESPERS_R - 57));
for k in 1..=13 { star.line_to(at.call((k * 5) % 13, PSALTER_VESPERS_R - 57)); }
rings.add(star, inks::detail(PSALTER_VESPERS_INK, 1.1));
let star3 = new_path().move_to(at.call(0, PSALTER_VESPERS_R - 57));
for k in 1..=13 { star3.line_to(at.call((k * 3) % 13, PSALTER_VESPERS_R - 57)); }
rings.add(star3, inks::fine(PSALTER_VESPERS_SEPIA, 0.8));
// The first triple, in blood: the three that ring together for A.
rings.add(new_polyline([at.call(0, PSALTER_VESPERS_R - 57), at.call(1, PSALTER_VESPERS_R - 57), at.call(4, PSALTER_VESPERS_R - 57)], #{ closed: true }), inks::detail(PSALTER_VESPERS_BLOOD, 2.4));
let ring = new_canvas().add(rings);
// Written round between the rings: what she did that night.
let round = new_circle(O, PSALTER_VESPERS_R - 30);
let words = leaves::wall_hand(20, PSALTER_VESPERS_INK);
words.avoid = body;
ring.add(round.fit_text(plates::inscription(round, "she lifted her arms and the thirteen candles lit of themselves", words), words));
let priests = symbol_set("priests", #{ color: PSALTER_VESPERS_INK, size: 38.0 });
for k in 0..13 {
	// The candle drawn standing up at the origin, then stood out from the
	// ring.
	let c = new_canvas();
	let wax = new_rectangle(vec2(0, -24), 17, 46);
	c.add(wax, inks::contour(PSALTER_VESPERS_INK, 1.4));
	c.add(wax.hatch(3.2, #{ angle: [0.0] }), inks::fine(PSALTER_VESPERS_INK, 0.6));
	c.add(new_polyline([vec2(-8.5, -46), vec2(-10, -36), vec2(-8, -30), vec2(-9, -24)]), inks::detail(PSALTER_VESPERS_INK, 1.4));
	c.add(new_polyline([vec2(8.5, -46), vec2(9.5, -40)]), inks::detail(PSALTER_VESPERS_INK, 1.4));
	c.add(new_line(vec2(0, -46), vec2(0, -53)), inks::detail(PSALTER_VESPERS_INK, 1.0));
	c.add(new_path().move_to(vec2(0, -50)).quad_to(vec2(12, -60), vec2(0, -92)).quad_to(vec2(-12, -60), vec2(0, -50)), inks::detail(PSALTER_VESPERS_INK, 1.2));
	c.add(inks::solid(new_ellipse(vec2(0, -61), 3.2, 6.5), 1.6), inks::fill(PSALTER_VESPERS_INK, 1.6));
	ring.add(c.rotate_around(vec2(0, 0), turn_of.call(k) + PI() / 2.0).translate_by(at.call(k, PSALTER_VESPERS_R + 4)));
	ring.add(write_at(priests.text([k]), at.call(k, PSALTER_VESPERS_R + 122), #{}));
}
leaves::place_open(leaf, ring, 6);

// ---- the halo, and the spears ----

let halo = new_canvas().keep_bare(body, #{ fill_rule: "nonzero" });
halo.add(new_arc(H, 172, PI(), 2.0 * PI()), inks::contour(PSALTER_VESPERS_INK, 2.0));
halo.add(new_arc(H, 154, PI(), 2.0 * PI()), inks::detail(PSALTER_VESPERS_INK, 1.2));
halo.add(new_arc(H, 126, PI(), 2.0 * PI()), inks::detail(PSALTER_VESPERS_INK, 1.2));
let teeth = (0..=30).map(|k| {
	let a = PI() + PI() * k / 30.0;
	let r = if k % 2 == 0 { 128.0 } else { 152.0 };
	H + shapes::polar(a) * r
});
halo.add(new_polyline(teeth), inks::detail(PSALTER_VESPERS_INK, 1.4));
leaf.figures.add(halo);
// Its studs, and its rays.
let glory = new_canvas();
for k in 0..15 {
	let a = PI() + PI() * (k + 0.5) / 15.0;
	glory.add(new_circle(H + shapes::polar(a) * 163, 2.6), inks::fill(PSALTER_VESPERS_INK, 2.0));
}
for k in 0..41 {
	let a = PI() + PI() * (k + 0.5) / 41.0;
	let long = if k % 4 == 1 { 250.0 } else { 205.0 };
	glory.add(new_line(H + shapes::polar(a) * 180, H + shapes::polar(a) * long), inks::fine(PSALTER_VESPERS_INK, 0.9));
}
leaf.figures.add(glory);

// Two spears crossed behind her, the blades up.
let spear = |butt, tip| {
	let c = new_canvas().keep_bare(body, #{ fill_rule: "nonzero" });
	let way = (tip - butt).normalized();
	let side = vec2(-way.y, way.x);
	let neck = tip - way * 74;
	c.add(new_line(butt, neck), inks::band(PSALTER_VESPERS_INK, 2.6));
	c.add(new_line(butt + side * 4.0, neck + side * 4.0), inks::fine(PSALTER_VESPERS_INK, 0.7));
	let blade = new_polyline([neck, neck + way * 20 + side * 13, tip, neck + way * 20 - side * 13], #{ closed: true });
	c.add(blade, inks::contour(PSALTER_VESPERS_INK, 1.6));
	c.add(new_line(neck, tip), inks::fine(PSALTER_VESPERS_INK, 0.8));
	c.add(new_line(neck - side * 13, neck + side * 13), inks::contour(PSALTER_VESPERS_INK, 1.8));
	for k in 0..3 { c.add(new_line(neck - way * (10 + k * 7) - side * 4, neck - way * (10 + k * 7) + side * 4), inks::detail(PSALTER_VESPERS_INK, 1.0)); }
	c
};
leaf.figures.add(spear.call(vec2(270, 1360), vec2(1070, 900)));
leaf.figures.add(spear.call(vec2(930, 1360), vec2(130, 900)));

// ---- her ----

let her = new_canvas();
// Her hair, standing up out of her as though the water still held it:
// locks from the crown, each drawn from its tip down to the root, so the
// pen presses hardest at her head.
let heavy_lock = new_style(new_brush_style(PSALTER_VESPERS_INK, "Strands", 14.0, #{ min_pressure: 0.06, max_pressure: 1.0, pressure_profile: "ramp" }), new_handwriting_style());
let fine_lock = new_style(new_brush_style(PSALTER_VESPERS_INK, "Strands", 9.0, #{ min_pressure: 0.04, max_pressure: 0.9, pressure_profile: "ramp" }), new_handwriting_style());
for k in 0..25 {
	let t = k / 24.0;
	let a = PI() * (1.06 + 0.88 * t);
	let root = H + vec2(a.cos() * 40, -6 + a.sin() * 50);
	let lean = (t - 0.5) * 2.0;
	let len = 230.0 + 110.0 * (1.0 - (lean.abs() ** 1.5)) + 40.0 * (k * 2.3).sin();
	let pts = (0..=7).map(|j| {
		let s = j / 7.0;
		let wave = (s * 6.4 + k * 1.7).sin() * (6.0 + 46.0 * s);
		let up = vec2(lean * (0.3 + 1.5 * s), -1.0).normalized();
		root + up * len * s + vec2(-up.y, up.x) * wave
	});
	pts.reverse();
	her.add(new_curve(pts), if k % 3 == 0 { heavy_lock } else { fine_lock });
}

// Her face, bare in the dark of her hair: shut hollows for eyes, the
// water still running from them.
let face = (0..48).map(|k| {
	let a = 2.0 * PI() * k / 48.0;
	let chin = 1.0 - 0.32 * max(a.sin(), 0.0) ** 2.0;
	H + vec2(a.cos() * 31 * chin, 14 + a.sin() * 42)
});
let face = shapes::wound(face);

// What's left bare: her face, the ribs, the breastbone, the light down
// her arms, the folds of the shroud and its tatters.
let bare = new_path();
bare.append(shapes::shape(face));
for k in 0..5 {
	let y = 566.0 + k * 25.0;
	for side in [-1.0, 1.0] {
		bare.append(shapes::sliver([vec2(PSALTER_VESPERS_C + side * 7, y), vec2(PSALTER_VESPERS_C + side * 26, y + 7 + k * 1.5), vec2(PSALTER_VESPERS_C + side * (40 - k * 3), y + 22)], 5.0));
	}
}
bare.append(shapes::sliver([vec2(PSALTER_VESPERS_C, 540), vec2(PSALTER_VESPERS_C, 600), vec2(PSALTER_VESPERS_C, 690)], 4.0));
for side in [-1.0, 1.0] {
	let lit = arm.map(|p, k| vec2(PSALTER_VESPERS_C + side * (p.x - PSALTER_VESPERS_C), p.y - arm_w[k] * 0.18));
	bare.append(shapes::sliver(lit, 4.0));
}
for k in 0..7 {
	let t = (k - 3.0) / 3.0;
	bare.append(shapes::sliver([vec2(PSALTER_VESPERS_C + t * 22, 860), vec2(PSALTER_VESPERS_C + t * 60 + 6.0 * (k * 1.7).sin(), 1060), vec2(PSALTER_VESPERS_C + t * 120, 1270)], 4.0 + 1.5 * (k % 2)));
}
for way in tatters { bare.append(shapes::sliver([way[0] + vec2(0, 14), way[1], way[2] - (way[2] - way[1]) * 0.3], 2.4)); }
her.add(engraving::mass(body, bare, PSALTER_VESPERS_INK, 2.0));
her.add(shapes::shape(face), inks::contour(PSALTER_VESPERS_INK, 1.3));
for side in [-1.0, 1.0] {
	let eye = H + vec2(side * 13, 8);
	her.add(inks::solid(new_ellipse(eye, 9, 4.2, #{ angle: side * 0.12 }), 1.4), inks::fill(PSALTER_VESPERS_INK, 1.4));
	her.add(new_arc(eye + vec2(0, 2), 13, 3.5, 5.9), inks::fine(PSALTER_VESPERS_INK, 1.0));
	her.add(new_polyline([eye + vec2(side * 2, 4), eye + vec2(side * 3, 16), eye + vec2(side * 2, 30)]), inks::fine(PSALTER_VESPERS_INK, 0.8));
}
her.add(new_polyline([H + vec2(1, 10), H + vec2(-2, 30), H + vec2(3, 33)]), inks::fine(PSALTER_VESPERS_INK, 1.1));
her.add(inks::solid(new_ellipse(H + vec2(0, 44), 5, 3.4), 1.4), inks::fill(PSALTER_VESPERS_INK, 1.4));
leaves::place(leaf, her, 6);

// ---- the sky over her ----

// A moon gone dark, high on the right, and the rooks that won't settle.
let moon = art::moon(vec2(1035, 175), 58, 0.03);
leaf.figures.add(inks::moon(moon, PSALTER_VESPERS_INK, 2.0, #{ gap: 2.6 }));
leaf.figures.add(new_circle(vec2(1035, 175), 72), inks::fine(PSALTER_VESPERS_INK, 0.9));
for r in [[vec2(150, 190), 74.0, 0.6, -0.1], [vec2(270, 130), 54.0, -0.4, 0.15], [vec2(240, 270), 44.0, 0.9, 0.05], [vec2(360, 210), 34.0, -0.8, -0.2], [vec2(120, 320), 30.0, 0.2, 0.3]] {
	leaf.figures.add(engraving::dark(gothic::rook(r[0], r[1], r[2], r[3]), PSALTER_VESPERS_INK, 1.8));
}

leaves::jot(leaf, "Before the altar, the eve of Candlemas. Thirteen candles, and every one lit of itself.", vec2(70, 1400), 470, #{ size: 29, turn: -0.02 });
leaves::jot(leaf, "Nought, one and four ring together: the first letter.", vec2(790, 1400), 340, #{ size: 29, ink: PSALTER_VESPERS_BLOOD, turn: 0.02 });

journal_entry.add(leaves::bind(leaf, ""));

// ==== psalter_nave ====

// The nave: the church inside, where she walks. On the left, the arcade
// of the nave as he drew it from the font (columnar_transposition): seven
// pillars, each with what she cut down it, stood in the order the cipher
// reads them; set them under the word on the vestry wall, the least
// letter first, and read across. On the right, the rose window, which
// shows a maze and not the lamb (circular_maze_lock, circular_maze): a
// sentence along the one way in to its heart.

seed(1401);

const PSALTER_NAVE_INK = ps::ink();
const PSALTER_NAVE_BLOOD = ps::blood();
const PSALTER_NAVE_SEPIA = ps::sepia();


// ---- the secret the pillars hold (chains/psalter_nave) ----

let puzzle = chain("psalter_nave");
let secrets = puzzle.run();
let solved = puzzle.unlock(secrets);
let word = solved.get("nave.key");
let text = solved.get("nave.plain_text");
let cut = secrets.get("nave.cipher_text").value();
// The cipher text is the columns one after another, in their key letters'
// order: a pillar to each.
let key = word.value();
let order = (0..(key.len())).map(|c| c);
for a in 1..order.len() {
	let c = order[a];
	let b = a;
	while b > 0 && key[order[b - 1]] > key[c] { order[b] = order[b - 1]; b -= 1; }
	order[b] = c;
}
let groups = [];
let from = 0;
for c in order {
	let n = (text.value().len() - c + key.len() - 1) / key.len();
	groups.push(cut.extract(from, n));
	from += n;
}

// ---- the left page: the arcade ----

let leaf = ps::leaf("nave", 41, #{ foxing: 120 });
const PSALTER_NAVE_PIERS = 7;
let px = |k| 120.0 + k * 160.0;
const PSALTER_NAVE_SPRING = 700.0;
const PSALTER_NAVE_FLOOR = 1250.0;

let stone = new_canvas();
let dark = new_path();

// The clerestory: a lancet over each bay, its glass leaded in diamonds.
for k in 0..PSALTER_NAVE_PIERS - 1 {
	let x = px.call(k) + 80.0;
	let foot = vec2(x, 360);
	let outer = shapes::shape(shapes::lancet_points(foot, 70, 150, 1.0));
	let inner = shapes::shape(shapes::lancet_points(foot - vec2(0, 6), 56, 144, 1.0));
	stone.add(outer, inks::contour(PSALTER_NAVE_INK, 1.6));
	stone.add(inner, inks::detail(PSALTER_NAVE_INK, 1.0));
	let lattice = new_path();
	for j in -8..9 {
		lattice.append(new_line(vec2(x + j * 18 - 120, 360), vec2(x + j * 18 + 120, 120)));
		lattice.append(new_line(vec2(x + j * 18 + 120, 360), vec2(x + j * 18 - 120, 120)));
	}
	stone.add(lattice.erase_outside(inner), inks::fine(PSALTER_NAVE_INK, 0.8));
	stone.add(new_rectangle(vec2(x, 368), 84, 12), inks::detail(PSALTER_NAVE_INK, 1.0));
}
// String courses, the triforium's blind arches between them.
for y in [384.0, 394.0, 520.0, 530.0] {
	stone.add(new_line(vec2(40, y), vec2(1160, y)), if y == 384.0 || y == 530.0 { inks::contour(PSALTER_NAVE_INK, 1.6) } else { inks::detail(PSALTER_NAVE_INK, 0.9) });
}
for k in 0..PSALTER_NAVE_PIERS - 1 {
	for j in 0..3 {
		let left = vec2(px.call(k) + 14 + j * 44, 470);
		let right = left + vec2(44, 0);
		let arch = shapes::shape([vec2(left.x, 514)] + shapes::arch_points(left, right, 1.0, 10) + [vec2(right.x, 514)]);
		stone.add(arch, inks::detail(PSALTER_NAVE_INK, 1.1));
		stone.add(arch.hatch(4.0, #{ angle: [0.9], roughness: 1.0 }), inks::fine(PSALTER_NAVE_SEPIA, 0.7));
		stone.add(shapes::shape(shapes::foil_points((left + right) / 2.0 - vec2(0, 18), 9, 3, 0.4, 0.0)), inks::fine(PSALTER_NAVE_INK, 0.9));
	}
}

// The arcade's arches, three orders of moulding each, the bay under them
// dark.
for k in 0..PSALTER_NAVE_PIERS - 1 {
	let left = vec2(px.call(k), PSALTER_NAVE_SPRING);
	let right = vec2(px.call(k + 1), PSALTER_NAVE_SPRING);
	stone.add(new_polyline(shapes::arch_order(left, right, 1.0, -12.0, 20)), inks::contour(PSALTER_NAVE_INK, 1.8));
	stone.add(new_polyline(shapes::arch_order(left, right, 1.0, 0.0, 20)), inks::detail(PSALTER_NAVE_INK, 1.1));
	stone.add(new_polyline(shapes::arch_order(left, right, 1.0, 10.0, 20)), inks::detail(PSALTER_NAVE_INK, 1.1));
	let hollow = shapes::arch_order(left, right, 1.0, 24.0, 20);
	dark.append(shapes::closed([vec2(hollow[0].x, PSALTER_NAVE_FLOOR)] + hollow + [vec2(hollow[hollow.len() - 1].x, PSALTER_NAVE_FLOOR)]));
}
// Roundels in the spandrels.
for k in 1..PSALTER_NAVE_PIERS - 1 {
	let at = vec2(px.call(k), 590);
	stone.add(new_circle(at, 30), inks::contour(PSALTER_NAVE_INK, 1.4));
	stone.add(shapes::shape(shapes::foil_points(at, 24, 4, 0.38, PI() / 4.0)), inks::detail(PSALTER_NAVE_INK, 1.0));
	stone.add(new_circle(at, 4), inks::detail(PSALTER_NAVE_INK, 1.0));
}

// The pillars: clustered shafts, a capital of leaves, a moulded base, the
// shade down their right sides, and what she cut down each.
let letters = symbol_set("letters", #{ color: PSALTER_NAVE_BLOOD, size: 50.0 });
for k in 0..PSALTER_NAVE_PIERS {
	let x = px.call(k);
	// Capital: abacus, a bell of leaves curling at the corners, necking.
	stone.add(new_rectangle(vec2(x, PSALTER_NAVE_SPRING + 8), 84, 16), inks::contour(PSALTER_NAVE_INK, 1.6));
	let bell = shapes::shape([vec2(x - 36, PSALTER_NAVE_SPRING + 16), vec2(x + 36, PSALTER_NAVE_SPRING + 16), vec2(x + 26, PSALTER_NAVE_SPRING + 52), vec2(x - 26, PSALTER_NAVE_SPRING + 52)]);
	stone.add(bell, inks::detail(PSALTER_NAVE_INK, 1.2));
	for side in [-1.0, 1.0] {
		let curl = vec2(x + side * 30, PSALTER_NAVE_SPRING + 26);
		stone.add(new_arc(curl, 7, 0.0, 5.5), inks::detail(PSALTER_NAVE_INK, 1.1));
		stone.add(new_curve([vec2(x + side * 6, PSALTER_NAVE_SPRING + 50), vec2(x + side * 18, PSALTER_NAVE_SPRING + 38), curl + vec2(-side * 4, 6)]), inks::detail(PSALTER_NAVE_INK, 1.0));
	}
	stone.add(new_curve([vec2(x, PSALTER_NAVE_SPRING + 50), vec2(x - 3, PSALTER_NAVE_SPRING + 34), vec2(x, PSALTER_NAVE_SPRING + 22)]), inks::fine(PSALTER_NAVE_INK, 1.0));
	stone.add(new_rectangle(vec2(x, PSALTER_NAVE_SPRING + 56), 56, 8), inks::detail(PSALTER_NAVE_INK, 1.1));
	// Shafts: the main one and a colonnette either side.
	let top = PSALTER_NAVE_SPRING + 60;
	let bottom = PSALTER_NAVE_FLOOR - 44;
	for dx in [-22.0, 22.0] { stone.add(new_line(vec2(x + dx, top), vec2(x + dx, bottom)), inks::contour(PSALTER_NAVE_INK, 1.5)); }
	for dx in [-30.0, -26.0, 26.0, 30.0] { stone.add(new_line(vec2(x + dx, top), vec2(x + dx, bottom)), inks::detail(PSALTER_NAVE_INK, 0.9)); }
	stone.add(new_rectangle(vec2(x + 14, (top + bottom) / 2.0), 14, bottom - top).hatch(3.4, #{ angle: [PI() / 2.0 + 0.05], roughness: 1.2 }), inks::fine(PSALTER_NAVE_INK, 0.7));
	stone.add(new_rectangle(vec2(x + 28, (top + bottom) / 2.0), 4, bottom - top).hatch(2.0, #{ angle: [PI() / 2.0] }), inks::fine(PSALTER_NAVE_INK, 0.6));
	// Base: a roll, a plinth.
	stone.add(new_ellipse(vec2(x, bottom + 8), 38, 9), inks::detail(PSALTER_NAVE_INK, 1.2));
	stone.add(new_rectangle(vec2(x, PSALTER_NAVE_FLOOR - 16), 90, 30), inks::contour(PSALTER_NAVE_INK, 1.5));
	stone.add(new_rectangle(vec2(x + 26, PSALTER_NAVE_FLOOR - 16), 38, 30).hatch(3.0, #{ angle: [0.8] }), inks::fine(PSALTER_NAVE_INK, 0.6));
	// What she cut: the pillar's letters, one under another.
	let group = groups[k];
	for (s, j) in group {
		stone.add(write_at(letters.text([s]), vec2(x - 2, top + 70 + j * 92), #{}));
	}
}

// The floor: a pavement of stones in two colours running away to the east
// end, under the dark of the aisle.
let vp = vec2(600, 640);
let rows = [PSALTER_NAVE_FLOOR, 1272.0, 1300.0, 1336.0, 1382.0, 1440.0];
let at_y = |x, y| vp + (vec2(x, PSALTER_NAVE_FLOOR) - vp) * ((y - vp.y) / (PSALTER_NAVE_FLOOR - vp.y));
let floor = new_path().append(rows.map(|y| new_line(vec2(40, y), vec2(1160, y))));
let tiles = new_path();
for j in -14..16 {
	let x = 600.0 + j * 56.0;
	floor.append(new_line(at_y.call(x, PSALTER_NAVE_FLOOR), at_y.call(x, 1440.0)));
	for r in 0..rows.len() - 1 {
		if (j + r) % 2 == 0 { continue; }
		tiles.append(shapes::closed([at_y.call(x, rows[r]), at_y.call(x + 56.0, rows[r]), at_y.call(x + 56.0, rows[r + 1]), at_y.call(x, rows[r + 1])]));
	}
}
let ground = new_rectangle(vec2(600, 1345), 1120, 190);
stone.add(floor.erase_outside(ground), inks::detail(PSALTER_NAVE_INK, 1.0));
stone.add(engraving::mass(tiles.erase_outside(ground), new_path(), PSALTER_NAVE_INK, 2.4));

// The dark of the aisles behind the pillars, and her in it, pale, walking
// away from him toward the east end: a hole in the dark.
let her = new_path();
let at = vec2(600, 0);
let walk = vec2(683, 1010);
her.append(shapes::closed(shapes::loop_curve([walk + vec2(0, -150), walk + vec2(13, -138), walk + vec2(12, -120), walk + vec2(26, -110), walk + vec2(30, -60), walk + vec2(40, 60), walk + vec2(52, 196), walk + vec2(20, 210), walk + vec2(-14, 204), walk + vec2(-46, 196), walk + vec2(-34, 60), walk + vec2(-28, -60), walk + vec2(-24, -110), walk + vec2(-12, -120), walk + vec2(-13, -138)], 6)));
for j in 0..9 {
	let t = (j - 4.0) / 4.0;
	her.append(shapes::sliver([walk + vec2(t * 8, -140), walk + vec2(t * 22 + 6.0 * (j * 1.3).sin(), -190), walk + vec2(t * 46, -232 - 14.0 * (j * 2.1).cos())], 3.2));
}
// The pillars stand in front of the dark.
let fronts = new_path().append((0..PSALTER_NAVE_PIERS).map(|k| new_rectangle(vec2(px.call(k), (PSALTER_NAVE_SPRING + PSALTER_NAVE_FLOOR) / 2.0 + 30), 66, PSALTER_NAVE_FLOOR - PSALTER_NAVE_SPRING - 20)));
let lines = dark.hatch(2.2, #{ angle: [0.6, 0.6 + PI() / 2.0], roughness: 0.9, fill_rule: "nonzero" });
lines.erase_inside(fronts, #{ fill_rule: "nonzero" });
lines.erase_inside(her, #{ fill_rule: "nonzero" });
let night = new_canvas();
night.add(lines, new_style(new_brush_style(PSALTER_NAVE_INK, "Rough Ink", 0.9, #{ min_pressure: 0.8, max_pressure: 0.95, pressure_profile: "constant", color_jitter: 0.04 }), new_handwriting_style()));
// Her folds, faint.
for j in 0..4 {
	let t = (j - 1.5) / 1.5;
	night.add(new_curve([walk + vec2(t * 10, -50), walk + vec2(t * 18, 60), walk + vec2(t * 30, 190)]), inks::fine(PSALTER_NAVE_SEPIA, 0.8));
}
leaf.figures.add(night);
leaf.figures.add(stone);

leaves::jot(leaf, "The nave at vespers, from the font, as I saw her pass. Seven pillars, and on each what she cut into it with her nail.", vec2(90, 58), 990, #{ size: 31, turn: -0.006 });
leaves::jot(leaf, "Stand them under her word, the least letter first, and read across.", vec2(80, 1448), 1060, #{ size: 29, ink: PSALTER_NAVE_BLOOD, turn: 0.006 });

journal_entry.add(leaves::bind(leaf, ""));

// ---- the right page: the rose window ----

let leaf = ps::leaf("rose", 43, #{ foxing: 150 });
let O = vec2(600, 700);

// The sentence along the way in, and the glass it's set in.
let maze = secrets.get("rose.maze").value();
let glass = illustration("circular_maze", #{ size: 800.0, glyph_size: 42.0, editor: "rose" }).run(#{
	maze: maze,
	wall_style: #{ style: inks::contour(PSALTER_NAVE_INK, 2.8) },
	heart_style: #{ style: inks::contour(PSALTER_NAVE_INK, 1.8) },
	symbol_set: symbol_set("letters", #{ color: PSALTER_NAVE_BLOOD, size: 40.0 }),
})[0];

let rose = new_canvas();
// What he set it out by.
leaf.under.add(new_line(O - vec2(560, 0), O + vec2(560, 0)), inks::pencil(PSALTER_NAVE_SEPIA, 0.9));
leaf.under.add(new_line(O - vec2(0, 560), O + vec2(0, 560)), inks::pencil(PSALTER_NAVE_SEPIA, 0.9));
for k in 0..8 {
	let a = PI() * k / 8.0;
	leaf.under.add(new_line(O + shapes::polar(a) * 396, O - shapes::polar(a) * 396), inks::pencil(PSALTER_NAVE_SEPIA, 0.6));
}
// The glass, a thin wash of the light coming through it.
rose.add(new_circle(O, 150), inks::wash("rgba(130, 30, 20, 0.07)", 50.0));
rose.add(new_circle(O, 300), inks::wash("rgba(70, 40, 30, 0.06)", 44.0));
rose.add(glass.translate_by(O - vec2(400, 400)));

// The tracery round it: a ring of sixteen quatrefoils, each in a roundel
// punched out of the dark stone.
let ring = new_path();
ring.append(shapes::closed(shapes::arc_points(O, 464, 0.0, 2.0 * PI(), 120)));
let holes = new_path();
holes.append(shapes::closed(shapes::arc_points(O, 398, 0.0, 2.0 * PI(), 120)));
for k in 0..16 {
	let a = -PI() / 2.0 + 2.0 * PI() * k / 16.0;
	let at = O + shapes::polar(a) * 431;
	holes.append(new_circle(at, 30));
	rose.add(new_circle(at, 30), inks::contour(PSALTER_NAVE_INK, 1.4));
	rose.add(shapes::shape(shapes::foil_points(at, 25, 4, 0.36, a)), inks::detail(PSALTER_NAVE_INK, 1.1));
	rose.add(new_circle(at, 4.5), inks::fill(PSALTER_NAVE_INK, 2.0));
	rose.add(new_line(O + shapes::polar(a) * 398, at - shapes::polar(a) * 30), inks::detail(PSALTER_NAVE_INK, 1.4));
}
rose.add(engraving::mass(ring, holes, PSALTER_NAVE_INK, 2.2));
rose.add(new_circle(O, 398), inks::contour(PSALTER_NAVE_INK, 2.0));
rose.add(new_circle(O, 464), inks::contour(PSALTER_NAVE_INK, 1.8));
// The outer mouldings, a band of dog-tooth between.
rose.add(new_circle(O, 490), inks::detail(PSALTER_NAVE_INK, 1.2));
rose.add(new_circle(O, 502), inks::contour(PSALTER_NAVE_INK, 2.2));
let teeth = (0..=120).map(|k| {
	let a = 2.0 * PI() * k / 120.0;
	O + shapes::polar(a) * (if k % 2 == 0 { 468.0 } else { 488.0 })
});
rose.add(new_polyline(teeth), inks::detail(PSALTER_NAVE_INK, 1.2));
for k in 0..60 {
	let a = 2.0 * PI() * (k + 0.5) / 60.0;
	let tri = shapes::shape([O + shapes::polar(a) * 470, O + vec2((a - 0.04).cos(), (a - 0.04).sin()) * 486, O + vec2((a + 0.04).cos(), (a + 0.04).sin()) * 486]);
	rose.add(inks::solid(tri, 1.6), inks::fill(PSALTER_NAVE_INK, 1.6));
}
leaves::place(leaf, rose, 8);

// Under it, the five lancets that light the east end, dark.
let lancets = new_canvas();
let panes = new_path();
for k in 0..5 {
	let foot = vec2(360 + k * 120, 1420);
	let outer = shapes::shape(shapes::lancet_points(foot, 84, 120, 1.0));
	lancets.add(outer, inks::contour(PSALTER_NAVE_INK, 1.6));
	panes.append(shapes::closed(shapes::lancet_points(foot - vec2(0, 8), 64, 112, 1.0)));
	lancets.add(new_rectangle(foot + vec2(0, 8), 100, 14), inks::detail(PSALTER_NAVE_INK, 1.1));
}
lancets.add(engraving::velvet(panes, PSALTER_NAVE_INK, 2.4));
leaves::place(leaf, lancets, 8);

leaves::jot(leaf, "The rose of the east end. When I was a boy it showed the lamb. Now this.", vec2(96, 66), 980, #{ size: 31, turn: 0.004 });
leaves::jot(leaf, "From the way in to the eye. The rest is there to lose you.", vec2(110, 1452), 1000, #{ size: 30, ink: PSALTER_NAVE_BLOOD, turn: -0.006 });

journal_entry.add(leaves::bind(leaf, content("psalter"), #{ size: 22.0 }));

// ==== psalter_churchyard ====

// The churchyard: outside, at night. On the left, the churchyard from
// the lychgate the night he opened her grave: the yew, the stones, her
// stone carved with verses that aren't verses (book_cipher: places in his
// account, a word and a letter each), and the iron railings she wrote on
// with her finger (rail_fence: the words written down and up three rails,
// then read off rail by rail). On the right, the tower and its spire,
// and the three stars that wander over it, sighted twice from the belfry
// a year apart (star_alignment, star_sightings): the night they stand in
// one line is the key to the bells.

seed(1501);

const PSALTER_CHURCHYARD_INK = ps::ink();
const PSALTER_CHURCHYARD_BLOOD = ps::blood();
const PSALTER_CHURCHYARD_SEPIA = ps::sepia();


// ---- the secrets (chains/psalter_churchyard) ----

let secrets = chain("psalter_churchyard").run();
let railed = secrets.get("rails.cipher_text").value();
let verses = secrets.text("stone.references").split(" ");

// ---- the left page: the churchyard ----

let leaf = ps::leaf("churchyard", 51, #{ foxing: 120, stains: 2 });
let scene = new_canvas();

// The railings first, as a shape: what stands in front of everything.
const PSALTER_CHURCHYARD_RAILS = [1160.0, 1250.0, 1340.0];
const PSALTER_CHURCHYARD_BAR = 40.0;
const PSALTER_CHURCHYARD_FOOT = 1405.0;
let fence = new_path().append(PSALTER_CHURCHYARD_RAILS.map(|y| shapes::closed([vec2(48, y - PSALTER_CHURCHYARD_BAR / 2.0), vec2(1152, y - PSALTER_CHURCHYARD_BAR / 2.0), vec2(1152, y + PSALTER_CHURCHYARD_BAR / 2.0), vec2(48, y + PSALTER_CHURCHYARD_BAR / 2.0)])));
let pickets = new_path();
const PSALTER_CHURCHYARD_BAYS = 22;
let picket_x = |j| 72.0 + j * 1056.0 / PSALTER_CHURCHYARD_BAYS;
for j in 0..=PSALTER_CHURCHYARD_BAYS {
	let x = picket_x.call(j);
	pickets.append(shapes::closed([vec2(x - 5, 1100), vec2(x + 5, 1100), vec2(x + 5, PSALTER_CHURCHYARD_FOOT), vec2(x - 5, PSALTER_CHURCHYARD_FOOT)]));
	// The spearhead finial.
	pickets.append(shapes::closed([vec2(x - 5, 1100), vec2(x - 12, 1090), vec2(x, 1050), vec2(x + 12, 1090), vec2(x + 5, 1100)]));
}
let front = new_path().append([fence, pickets]);

// The sky: night, ruled close as an engraver rules it, clear about the
// moon.
let ground = |x| 980.0 - 40.0 * (x / 1200.0) + 14.0 * (x * 0.011).sin();
let sky = new_path().move_to(vec2(40, 40));
sky.line_to(vec2(1160, 40));
for k in 0..=24 { let x = 1160.0 - k * 1120.0 / 24.0; sky.line_to(vec2(x, ground.call(x))); }
sky.close();
let moon_at = vec2(880, 250);
let night = sky.hatch(7.0, #{ angle: [0.02], roughness: 2.0 });
night.erase_inside(new_circle(moon_at, 150));
let night_pen = inks::fine(PSALTER_CHURCHYARD_SEPIA, 0.9);
// The moon, waning, with its rings.
let moon = art::moon(moon_at, 104, 0.84);
scene.add(inks::moon(moon, PSALTER_CHURCHYARD_INK, 2.2, #{ gap: 2.4 }));
scene.add(new_circle(moon_at, 150), inks::fine(PSALTER_CHURCHYARD_INK, 0.8));
scene.add(new_circle(moon_at, 126), inks::fine(PSALTER_CHURCHYARD_SEPIA, 0.7));

// The yew by the north wall: an old dark flame of it, ragged, bristling
// at every edge.
let left_side = [];
let right_side = [];
for k in 0..=40 {
	let t = k / 40.0;
	let y = 985.0 - 690.0 * t;
	let half = 175.0 * (1.0 - t) ** 0.75 * (0.82 + 0.18 * (t * 9.0).sin().abs());
	let lx = 255.0 + 28.0 * t - half * (1.0 + 0.16 * (k * 2.7).sin() + 0.08 * (k * 7.1).cos());
	let rx = 255.0 + 28.0 * t + half * (1.0 + 0.16 * (k * 3.3).cos() + 0.08 * (k * 5.9).sin());
	left_side.push(vec2(lx, y));
	right_side.push(vec2(rx, y));
}
right_side.reverse();
let yew_outline = shapes::wound(left_side + right_side);
let yew = shapes::shape(yew_outline);
let yew_bare = new_path().append((0..9).map(|k| {
	let t = 0.1 + k * 0.09;
	let at = vec2(255.0 + 28.0 * t - 60.0 * (1.0 - t) + 50.0 * (k * 1.9).sin(), 985.0 - 690.0 * t);
	shapes::sliver([at, at + vec2(26, -10), at + vec2(54, -4)], 2.6)
}));
let tree = new_canvas();
let bristle = new_style(new_brush_style(PSALTER_CHURCHYARD_INK, "Horrid", 9.0, #{ min_pressure: 0.55, max_pressure: 0.85, pressure_profile: "constant" }), new_handwriting_style());
tree.add(yew, bristle);
let yew_lines = yew.hatch(2.0, #{ angle: [0.6, 0.6 + PI() / 2.0], roughness: 0.8 });
yew_lines.erase_inside(yew_bare);
let solid_pen = new_style(new_brush_style(PSALTER_CHURCHYARD_INK, "Rough Ink", 0.85, #{ min_pressure: 0.85, max_pressure: 0.95, pressure_profile: "constant" }), new_handwriting_style());
tree.add(yew_lines, solid_pen);
night.erase_inside(yew);

// A dead elm on the south side, bare against the moon.
let elm = gothic::bare_tree(vec2(1020, 990), -PI() / 2.0 - 0.12, 250.0, 50.0, 6, 17);
let limbs = new_path().append(elm.limbs.map(|l| shapes::shape(l)));
limbs.append(shapes::closed([vec2(970, 995), vec2(1000, 960), vec2(1040, 960), vec2(1075, 995)]));
let wall = new_canvas();
let elm_lines = limbs.hatch(2.0, #{ angle: [0.6, 0.6 + PI() / 2.0], roughness: 0.8, fill_rule: "nonzero" });
wall.add(elm_lines, solid_pen);
wall.add(limbs.copy(), inks::detail(PSALTER_CHURCHYARD_INK, 0.8));
for t in elm.twigs { wall.add(new_curve(t[0]), inks::contour(PSALTER_CHURCHYARD_INK, max(t[1] * 0.4, 0.5))); }
night.erase_inside(limbs, #{ fill_rule: "nonzero" });

// The stones, leaning as the fen has left them; hers in the middle,
// newer, and carved.
let stones = new_canvas();
let hers = vec2(660, 1000);
for s in [[vec2(430, 992), 96.0, 150.0, "round", -0.08], [vec2(850, 980), 110.0, 190.0, "shoulder", 0.05], [vec2(1110, 975), 110.0, 230.0, "cross", -0.06],
	[vec2(530, 988), 60.0, 96.0, "round", 0.14], [vec2(1130, 960), 70.0, 110.0, "gothic", 0.1], [hers, 210.0, 330.0, "gothic", 0.0]] {
	let pts = gothic::headstone(s[0], s[1], s[2], s[3], s[4]);
	let stone = shapes::shape(pts);
	night.erase_inside(stone);
	stones.add(stone, inks::contour(PSALTER_CHURCHYARD_INK, 1.8));
	// The shade down its right side, and lichen.
	let shade = stone.hatch(3.2, #{ angle: [1.3], roughness: 1.0 });
	shade.erase_outside(new_rectangle(s[0] + vec2(s[1] * 0.3, -s[2] / 2.0), s[1] * 0.4, s[2] * 1.2));
	stones.add(shade, inks::fine(PSALTER_CHURCHYARD_INK, 0.7));
	stones.add(new_line(s[0] + vec2(-s[1] * 0.7, 2), s[0] + vec2(s[1] * 0.7, 2)), inks::contour(PSALTER_CHURCHYARD_INK, 1.4));
	if s[0] != hers {
		// Names worn past reading.
		for j in 0..3 {
			let y = s[0].y - s[2] * 0.62 + j * 16;
			stones.add(new_line(vec2(s[0].x - s[1] * 0.25 + j * 4, y), vec2(s[0].x + s[1] * 0.22 - j * 6, y)), inks::fine(PSALTER_CHURCHYARD_INK, 0.9));
		}
	}
}
// Her stone's carving: a cross, HERE LIES, and her verses, in blood.
stones.add(new_line(hers + vec2(0, -290), hers + vec2(0, -246)), inks::detail(PSALTER_CHURCHYARD_INK, 1.4));
stones.add(new_line(hers + vec2(-14, -276), hers + vec2(14, -276)), inks::detail(PSALTER_CHURCHYARD_INK, 1.4));
stones.add(write_at("HERE LIES", hers + vec2(0, -222), leaves::carved_hand(22, PSALTER_CHURCHYARD_INK)));
let figures = leaves::figures_hand(26, PSALTER_CHURCHYARD_BLOOD);
for (v, k) in verses {
	stones.add(write_at(v, hers + vec2(if k % 2 == 0 { -42.0 } else { 42.0 }, -176 + (k / 2) * 40), figures));
}
// Her grave before it, opened, the spade left in the earth.
let pit = new_ellipse(hers + vec2(0, 34), 120, 18);
stones.add(pit, inks::contour(PSALTER_CHURCHYARD_INK, 1.6));
stones.add(engraving::mass(pit, new_path(), PSALTER_CHURCHYARD_INK, 2.2));

// The ground, the long grass along it, mounds over the others.
let earth = new_path().move_to(vec2(44, ground.call(44)));
for k in 1..=40 { let x = 44.0 + k * 1112.0 / 40.0; earth.line_to(vec2(x, ground.call(x))); }
scene.add(earth, inks::contour(PSALTER_CHURCHYARD_INK, 1.5));
let grass = new_path().append((0..140).map(|k| {
	let x = 50.0 + k * 8.0 + 4.0 * (k * 7.7).sin();
	let y = ground.call(x) + 2.0;
	let tall = 10.0 + 14.0 * ((k * 3.1).sin() * 0.5 + 0.5);
	new_line(vec2(x, y), vec2(x + 5.0 * (k * 2.3).cos(), y - tall))
}));
scene.add(grass, inks::fine(PSALTER_CHURCHYARD_INK, 0.9));
for m in [[430.0, 60.0], [850.0, 70.0]] {
	scene.add(new_arc(vec2(m[0], ground.call(m[0]) + 30), m[1], PI() * 1.15, PI() * 1.85), inks::detail(PSALTER_CHURCHYARD_INK, 1.1));
}
// The ground before the railings, ruled dark.
let near = new_path().move_to(vec2(44, ground.call(44)));
for k in 1..=40 { let x = 44.0 + k * 1112.0 / 40.0; near.line_to(vec2(x, ground.call(x))); }
near.line_to(vec2(1156, 1420));
near.line_to(vec2(44, 1420));
near.close();
let soil = near.hatch(4.0, #{ angle: [0.08], roughness: 2.5 });
soil.erase_inside(new_ellipse(hers + vec2(0, 34), 124, 22));
scene.add(soil, inks::fine(PSALTER_CHURCHYARD_SEPIA, 0.8));

// The rooks that won't settle on the tower.
for r in [[vec2(560, 160), 64.0, 0.5, 0.1], [vec2(660, 110), 44.0, -0.6, -0.12], [vec2(470, 230), 38.0, 0.8, 0.2], [vec2(1080, 470), 40.0, -0.3, 0.0]] {
	scene.add(engraving::dark(gothic::rook(r[0], r[1], r[2], r[3]), PSALTER_CHURCHYARD_INK, 1.8));
}

// The railings: pickets of black iron and three flat rails, what she
// wrote along each rail in blood, as it reads now, rail by rail.
let iron = new_canvas();
iron.add(engraving::mass(pickets, new_path(), PSALTER_CHURCHYARD_INK, 2.0));
iron.add(pickets, inks::contour(PSALTER_CHURCHYARD_INK, 1.0));
for y in PSALTER_CHURCHYARD_RAILS {
	iron.add(new_rectangle(vec2(600, y), 1104, PSALTER_CHURCHYARD_BAR), inks::contour(PSALTER_CHURCHYARD_INK, 1.8));
	iron.add(new_line(vec2(48, y + PSALTER_CHURCHYARD_BAR / 2.0 - 5), vec2(1152, y + PSALTER_CHURCHYARD_BAR / 2.0 - 5)), inks::fine(PSALTER_CHURCHYARD_INK, 0.9));
	let rivets = new_path().append((0..=PSALTER_CHURCHYARD_BAYS).map(|j| new_circle(vec2(picket_x.call(j), y), 3.0)));
	iron.add(rivets, inks::detail(PSALTER_CHURCHYARD_INK, 1.0));
}
// How many of the text's letters fell to each rail, and where.
let counts = [0, 0, 0];
let round = 4;
for k in 0..railed.len() { let at = k % round; counts[if at < 3 { at } else { round - at }] += 1; }
let carved = symbol_set("letters", #{ color: PSALTER_CHURCHYARD_BLOOD, size: 30.0 });
let n = 0;
for (y, r) in PSALTER_CHURCHYARD_RAILS {
	for i in 0..counts[r] {
		let bay = ((i + 0.5) * PSALTER_CHURCHYARD_BAYS / counts[r]).floor();
		let x = (picket_x.call(bay) + picket_x.call(bay + 1)) / 2.0;
		iron.add(write_at(carved.text([railed[n]]), vec2(x, y), #{}));
		n += 1;
	}
}

// All of it behind the railings.
let behind_rails = new_canvas().keep_bare(front, #{ fill_rule: "nonzero" });
behind_rails.add(night, night_pen);
behind_rails.add(scene);
behind_rails.add(wall);
behind_rails.add(tree);
behind_rails.add(stones);
let page = new_canvas().add(behind_rails).add(iron);
leaf.figures.add(page);

leaves::jot(leaf, "From the lychgate, the night I opened her grave. Her stone says verses no psalter has.", vec2(104, 64), 420, #{ size: 30, turn: -0.01 });
leaves::jot(leaf, "Down the rails and up again, as a snake goes; the iron reads it a rail at a time.", vec2(84, 1440), 1070, #{ size: 25, ink: PSALTER_CHURCHYARD_BLOOD, turn: 0.004 });

journal_entry.add(leaves::bind(leaf, ""));

// ---- the right page: the spire and the three that wander ----

let leaf = ps::leaf("spire", 53, #{ foxing: 130 });

// Two sightings of the three, from the belfry, a year apart: the month
// they'll stand in one line over the spire is the secret.
let seen = secrets.get("watch.sightings");
let first = illustration("star_sightings", #{ size: 500.0, seed: 6, splatter: 0, editor: "first" }).run(#{ sightings: seen })[0];
let last = illustration("star_sightings", #{ size: 500.0, seed: 6, splatter: 0, editor: "last" }).run(#{ sightings: seen })[1];
let first_at = vec2(620, 70);
let last_at = vec2(600, 640);
leaves::place(leaf, first.translate_by(first_at), 10);
leaves::place(leaf, last.translate_by(last_at), 10);

// The tower and its spire: a dark mass, its belfry open, a clock of
// thirteen hours on it, gargoyles at its corners.
let tower = new_path();
let tx = 270.0;
tower.append(shapes::closed([vec2(tx - 130, 1600), vec2(tx - 130, 900), vec2(tx + 130, 900), vec2(tx + 130, 1600)]));
// Buttresses, stepped.
for side in [-1.0, 1.0] {
	let x = tx + side * 130;
	tower.append(shapes::closed([vec2(x - 18, 1600), vec2(x - 18, 1000), vec2(x, 975), vec2(x + 18, 1000), vec2(x + 18, 1600)]));
	tower.append(shapes::closed([vec2(x - 26, 1600), vec2(x - 26, 1300), vec2(x, 1270), vec2(x + 26, 1300), vec2(x + 26, 1600)]));
	// A pinnacle at the corner.
	tower.append(shapes::closed([vec2(x - 14, 900), vec2(x - 14, 850), vec2(x, 780), vec2(x + 14, 850), vec2(x + 14, 900)]));
}
// The parapet, crenellated.
let crenels = [vec2(tx - 140, 900), vec2(tx - 140, 870)];
for k in 0..7 {
	let x0 = tx - 140 + k * 40;
	crenels += [vec2(x0 + 20, 870), vec2(x0 + 20, 884), vec2(x0 + 40, 884), vec2(x0 + 40, 870)];
}
crenels += [vec2(tx + 140, 900)];
tower.append(shapes::closed(crenels));
// The spire, and its crockets.
let apex = vec2(tx, 190);
tower.append(shapes::closed([vec2(tx - 100, 872), apex, vec2(tx + 100, 872)]));
let crockets = new_path();
for k in 1..11 {
	let t = k / 11.0;
	for side in [-1.0, 1.0] {
		let on = vec2(tx + side * 100 * (1.0 - t), 872 - (872 - 190) * t);
		crockets.append(new_tube([on, on + vec2(side * 12, -4), on + vec2(side * 16, -16), on + vec2(side * 9, -20)], [9.0, 7.0, 5.0, 2.0]));
	}
}
tower.append(crockets);
// Gargoyles: a beast's head straining out from each corner, jaws open.
for side in [-1.0, 1.0] {
	let at = vec2(tx + side * 150, 930);
	let g = [vec2(0, -14), vec2(30, -22), vec2(52, -16), vec2(66, -26), vec2(74, -14), vec2(62, -6), vec2(80, 0), vec2(58, 6), vec2(40, 14), vec2(0, 16)];
	let pts = g.map(|p| at + vec2(p.x * side, p.y));
	tower.append(shapes::closed(pts));
}
// The cross at the top.
tower.append(shapes::closed([vec2(tx - 4, 196), vec2(tx - 4, 150), vec2(tx + 4, 150), vec2(tx + 4, 196)]));
tower.append(shapes::closed([vec2(tx - 18, 166), vec2(tx + 18, 166), vec2(tx + 18, 174), vec2(tx - 18, 174)]));

// What's left open: the belfry's two lights, a slit window, the clock.
let open = new_path();
let lights = [];
for side in [-1.0, 1.0] {
	let foot = vec2(tx + side * 52, 1150);
	let pts = shapes::lancet_points(foot, 62, 150, 1.0);
	lights.push(pts);
	open.append(shapes::closed(pts));
}
open.append(shapes::closed(shapes::lancet_points(vec2(tx, 1500), 22, 80, 1.0)));
let clock = vec2(tx, 1300);
open.append(new_circle(clock, 64));
// Light on the stone: the spire's ridge, string courses, quoins.
open.append(shapes::sliver([apex + vec2(2, 30), vec2(tx + 16, 530), vec2(tx + 30, 872)], 7.0));
for y in [1190.0, 1420.0] {
	open.append(shapes::sliver([vec2(tx - 124, y), vec2(tx - 60, y), vec2(tx + 60, y), vec2(tx + 124, y)], 6.0));
}
for j in 0..14 {
	let y = 930.0 + j * 46.0;
	let w = if j % 2 == 0 { 26.0 } else { 14.0 };
	open.append(shapes::sliver([vec2(tx + 124 - w, y), vec2(tx + 124 - w / 2, y), vec2(tx + 124, y)], 5.0));
}
let mass = new_canvas();
mass.add(engraving::mass(tower, open, PSALTER_CHURCHYARD_INK, 2.0));
// The belfry's louvres, and the bell dark behind them.
for pts in lights {
	let light = shapes::shape(pts);
	let slats = new_path().append((0..9).map(|j| { let y = 1010.0 + j * 15.0; new_line(vec2(tx - 100, y), vec2(tx + 100, y + 8)) }));
	mass.add(slats.erase_outside(light), inks::contour(PSALTER_CHURCHYARD_INK, 2.2));
	mass.add(light, inks::detail(PSALTER_CHURCHYARD_INK, 1.2));
}
// The clock: thirteen hours, the hands at the thirteenth.
mass.add(new_circle(clock, 64), inks::contour(PSALTER_CHURCHYARD_INK, 1.6));
mass.add(new_circle(clock, 54), inks::detail(PSALTER_CHURCHYARD_INK, 1.0));
mass.add(plates::ticks(clock, 13, 46, 54, 0, 0.0), inks::detail(PSALTER_CHURCHYARD_INK, 1.4));
let priests = symbol_set("priests", #{ color: PSALTER_CHURCHYARD_INK, size: 14.0 });
for k in 0..13 {
	let a = -PI() / 2.0 + 2.0 * PI() * k / 13.0;
	mass.add(write_at(priests.text([k]), clock + shapes::polar(a) * 36, #{}));
}
mass.add(new_line(clock, clock + vec2(0, -44)), inks::contour(PSALTER_CHURCHYARD_INK, 1.8));
mass.add(new_line(clock, clock + vec2(-3, -30)), inks::contour(PSALTER_CHURCHYARD_INK, 2.4));
mass.add(new_circle(clock, 4), inks::fill(PSALTER_CHURCHYARD_INK, 2.0));
leaves::place(leaf, mass, 10);

// Rooks round the spire.
for r in [[vec2(430, 300), 84.0, 0.6, 0.2], [vec2(150, 430), 60.0, -0.5, -0.1], [vec2(480, 480), 48.0, 0.2, 0.3], [vec2(100, 250), 42.0, 0.9, 0.0]] {
	let bird = new_canvas();
	bird.add(engraving::dark(gothic::rook(r[0], r[1], r[2], r[3]), PSALTER_CHURCHYARD_INK, 1.8));
	leaves::place(leaf, bird, 6);
}

// Sightlines from the spire's top to each plate, in pencil.
leaf.under.add(new_line(apex, first_at + vec2(250, 250)), inks::pencil(PSALTER_CHURCHYARD_SEPIA, 1.0));
leaf.under.add(new_line(apex, last_at + vec2(250, 250)), inks::pencil(PSALTER_CHURCHYARD_SEPIA, 1.0));

// How each one creeps: its houses in a ring, and the step it takes in a
// year (thirteen months round an orbit of five is three houses on).
for (period, k) in seen.value().periods {
	let at = vec2(700 + k * 170, 1225);
	let step = 13 % period;
	leaf.figures.add(new_circle(at, 50), inks::contour(PSALTER_CHURCHYARD_INK, 1.4));
	leaf.figures.add(plates::ticks(at, period, 50, 60, 0, 0.0), inks::contour(PSALTER_CHURCHYARD_INK, 1.5));
	leaf.figures.add(new_polygon(at, 48, period, #{ step: max(step, 1) }), inks::detail(PSALTER_CHURCHYARD_BLOOD, 1.3));
	leaf.figures.add(write_line(`${step} of ${period}`, at + vec2(-30, 86), leaves::note_hand(24.0, PSALTER_CHURCHYARD_BLOOD)));
	leaves::clear(leaf, new_circle(at + vec2(0, 20), 80), 4);
}

leaves::jot(leaf, "From the louvres, the same month a year apart.", vec2(580, 1350), 540, #{ size: 28, turn: 0.01 });
leaves::jot(leaf, "One line, all three, over the spire: that night is the key to the bells.", vec2(580, 1440), 540, #{ size: 28, ink: PSALTER_CHURCHYARD_BLOOD, turn: -0.01 });

journal_entry.add(leaves::bind(leaf, content("psalter"), #{ size: 20.0 }));

// ==== psalter_belfry ====

// The belfry: the last of his secrets, rung. On the left, the tenor,
// Great Ysolt, hanging in her wheel, and under her the board of the
// ringing chamber: the 26 triples of thirteen bells (the Steiner triple
// system S(2, 3, 13)), a letter each, the key to the ringing. On the
// right, the ropes, and what the bells rang the night after she walked,
// as he took it down three bells at a time (steiner_triples, points 3),
// each bell then turned by the key the stars give (steiner_cipher, key
// the alignment's year and month, J E): to read it, turn each bell back
// by the same key and find its triangle on the board.

seed(1601);

const PSALTER_BELFRY_INK = ps::ink();
const PSALTER_BELFRY_BLOOD = ps::blood();
const PSALTER_BELFRY_SEPIA = ps::sepia();


// ---- the secret (chains/psalter_belfry) ----

let rung = chain("psalter_belfry").run();
let alphabet = "ABCDEFGHIJKLMNOPQRSTUVWXYZ";
let every = rung.get("board.points");

let rings_pen = #{ style: inks::contour(PSALTER_BELFRY_INK, 1.3) };
let triangle_pen = #{ style: inks::contour(PSALTER_BELFRY_BLOOD, 2.2) };

// ---- the left page: the tenor ----

let leaf = ps::leaf("tenor", 61, #{ foxing: 120, stains: 2 });
let C = 600.0;
let AXLE = vec2(C, 445);
let RW = 330.0;
let TOP = 495.0;
let BR = 250.0;
let BH = 430.0;
let LIP = TOP + BH;
let MY = 30.0;
let FLOOR = 1000.0;
let on_bell = |u, v| vec2(C + u * BR, TOP + v * BH);

// Her profile, from the crown down to the lip, as the founders turn it.
let profile = [[0.34, 0.0], [0.45, 0.025], [0.51, 0.08], [0.535, 0.2], [0.555, 0.36], [0.6, 0.52], [0.68, 0.66], [0.8, 0.78], [0.93, 0.88], [1.0, 0.95], [0.985, 1.0]];
let width_at = |v| {
	let u = profile[0][0];
	for k in 1..profile.len() {
		let a = profile[k - 1];
		let b = profile[k];
		if v >= a[1] && v <= b[1] { u = a[0] + (b[0] - a[0]) * (v - a[1]) / (b[1] - a[1]); }
	}
	u
};
let right = profile.map(|p| on_bell.call(p[0], p[1]));
right = shapes::curve(right, 6);
let outline = right.map(|p| p);
for j in 1..16 {
	let a = PI() * j / 16.0;
	outline.push(vec2(C + 0.985 * BR * a.cos(), LIP + MY * a.sin()));
}
for k in 0..right.len() {
	let p = right[right.len() - 1 - k];
	outline.push(vec2(2.0 * C - p.x, p.y));
}
let bell = shapes::closed(outline);

// A band about her, as seen from under: an arc bowed up, v0 to v1.
let band = |v0, v1| {
	let top = [];
	let bottom = [];
	let w0 = width_at.call(v0) * BR - 6.0;
	let w1 = width_at.call(v1) * BR - 6.0;
	for j in 0..=12 {
		let f = j / 6.0 - 1.0;
		top.push(vec2(C + f * w0, TOP + v0 * BH - 10.0 * (1.0 - f * f)));
		bottom.push(vec2(C - f * w1, TOP + v1 * BH - 10.0 * (1.0 - f * f)));
	}
	shapes::shape(top + bottom)
};

// The headstock, the beam she's bolted to, its gudgeons on the frame.
let headstock = new_path();
headstock.append(shapes::closed([vec2(180, AXLE.y - 22), vec2(230, AXLE.y - 30), vec2(C + 370, AXLE.y - 30), vec2(1020, AXLE.y - 22), vec2(1020, AXLE.y + 22), vec2(C + 370, AXLE.y + 28), vec2(230, AXLE.y + 28), vec2(180, AXLE.y + 22)]));
// The canons, her crown, between beam and bell.
headstock.append(shapes::closed([vec2(C - 70, AXLE.y + 20), vec2(C + 70, AXLE.y + 20), vec2(C + 84, TOP + 6), vec2(C - 84, TOP + 6)]));
let frame = new_path();
for side in [-1.0, 1.0] {
	let x = C + side * 420;
	frame.append(shapes::closed([vec2(x - 26, AXLE.y - 70), vec2(x + 26, AXLE.y - 70), vec2(x + 26, FLOOR), vec2(x - 26, FLOOR)]));
	frame.append(shapes::closed([vec2(x - side * 26, 640), vec2(x - side * 26, 600), vec2(C + side * 250, FLOOR), vec2(C + side * 212, FLOOR)]));
}
frame.append(shapes::closed([vec2(110, FLOOR), vec2(1090, FLOOR), vec2(1090, FLOOR + 42), vec2(110, FLOOR + 42)]));

// What stands in front: the wheel and the rope are kept bare of it.
let front = new_path().append(bell).append(headstock).append(frame);

// The wheel the rope turns her by.
let wheel = new_canvas().keep_bare(front, #{ fill_rule: "nonzero" });
let rim = new_path().append([RW, RW - 6.0, RW - 30.0, RW - 36.0].map(|r| new_circle(AXLE, r)));
let rim_shade = new_circle(AXLE, RW - 6.0).hatch(5.0, #{ angle: 0.5 }).erase_inside(new_circle(AXLE, RW - 30.0));
let spokes = new_path();
for k in 0..6 {
	let a = PI() / 6.0 + PI() * k / 3.0;
	let way = shapes::polar(a);
	let across = vec2(-a.sin(), a.cos());
	for s in [-1.0, 1.0] {
		spokes.append(new_line(AXLE + way * 40 + across * s * 11, AXLE + way * (RW - 36) + across * s * 7));
	}
}
spokes = spokes.erase_inside(new_circle(AXLE, 44));
rim.append(new_circle(AXLE, 44)).append(new_circle(AXLE, 36));
wheel.add(rim_shade, inks::pencil(PSALTER_BELFRY_SEPIA, 1.0));
wheel.add(rim, inks::contour(PSALTER_BELFRY_INK, 2.0));
wheel.add(spokes, inks::contour(PSALTER_BELFRY_INK, 1.8));
leaves::place(leaf, wheel, 8);

// The rope, off the rim and down through the floor.
let rope = new_canvas().keep_bare(front, #{ fill_rule: "nonzero" });
let rx = C + RW - 3.0;
let cord = new_path().append(new_line(vec2(rx - 5, AXLE.y), vec2(rx - 5, FLOOR))).append(new_line(vec2(rx + 5, AXLE.y), vec2(rx + 5, FLOOR)));
let twist = new_path();
let y = AXLE.y + 6.0;
while y < FLOOR - 6.0 { twist.append(new_line(vec2(rx - 5, y + 6), vec2(rx + 5, y))); y += 9.0; }
rope.add(cord, inks::contour(PSALTER_BELFRY_INK, 2.0)).add(twist, inks::contour(PSALTER_BELFRY_INK, 1.4));
leaves::place(leaf, rope, 6);

// Her, dark, and the light on her: the near lip, the bands with her
// words, where the light runs down her side, and the crack.
let light = new_path();
let lip = (0..=24).map(|j| {
	let a = PI() + PI() * j / 24.0;
	vec2(C + 0.97 * BR * a.cos(), LIP + 2.0 + MY * 0.85 * a.sin())
});
light.append(shapes::sliver(lip, 5.0));
let upper_band = band.call(0.13, 0.24);
let lower_band = band.call(0.76, 0.84);
light.append(upper_band).append(lower_band);
for fw in [[0.72, 7.0], [0.6, 3.5], [-0.82, 3.0]] {
	let run = (0..=8).map(|j| {
		let v = 0.3 + 0.62 * j / 8.0;
		on_bell.call(-fw[0] * width_at.call(v), v)
	});
	light.append(shapes::sliver(run, fw[1]));
}
let crack = [[0.42, 0.985], [0.4, 0.9], [0.45, 0.83], [0.39, 0.75], [0.42, 0.68], [0.37, 0.6], [0.39, 0.56]].map(|p| on_bell.call(p[0], p[1]));
light.append(shapes::sliver(crack, 4.0));
// The clapper's ball, in the dark of her mouth.
let ball = vec2(C + 24, LIP + 10);
light.append(new_circle(ball, 27).erase_inside(new_circle(ball, 23)));
// Light on the timber: the grain, the gudgeons, the straps on the crown.
for (y, k) in [AXLE.y - 12, AXLE.y + 2, AXLE.y + 14] {
	light.append(shapes::sliver([vec2(250 + k * 40, y), vec2(450, y + 1), vec2(760, y - 1), vec2(960 - k * 30, y)], 2.6));
}
for side in [-1.0, 1.0] {
	light.append(new_circle(vec2(C + side * 420, AXLE.y), 13));
	light.append(shapes::sliver([vec2(C + side * 50, AXLE.y - 26), vec2(C + side * 52, AXLE.y + 20), vec2(C + side * 56, TOP + 4)], 5.0));
	let x = C + side * 420;
	light.append(shapes::sliver([vec2(x + 10, AXLE.y + 40), vec2(x + 12, 760), vec2(x + 9, FLOOR - 20)], 3.0));
}
light.append(shapes::sliver([vec2(130, FLOOR + 14), vec2(600, FLOOR + 16), vec2(1070, FLOOR + 13)], 2.6));
let tenor = new_canvas();
tenor.add(engraving::mass(front, light, PSALTER_BELFRY_INK, 2.0));
// Her words: VIVOS VOCO, MORTUOS PLANGO (I call the living, I mourn the
// dead).
for said in [["MORTUOS PLANGO", 0.185, 24.0], ["VIVOS VOCO", 0.80, 26.0]] {
	tenor.add(leaves::centred(said[0], vec2(C, TOP + said[1] * BH - 8.0), leaves::carved_hand(said[2], PSALTER_BELFRY_INK)));
}
for x in [-1.0, 1.0] {
	for v in [0.185, 0.80] {
		let w = width_at.call(v) * BR - 20.0;
		tenor.add(new_circle(vec2(C + x * w, TOP + v * BH - 2.0), 4), inks::fill(PSALTER_BELFRY_INK, 2.0));
	}
}
leaves::place(leaf, tenor, 10);

// The board in the ringing chamber: the 26 triples, a letter each.
let board = new_canvas();
let key = illustration("steiner_wheels", #{ per_row: 9, size: 74.0, gap: 26.0, row_gap: 10.0, label_size: 25.0 })
	.run(#{ points: every, labels: alphabet, ring_style: rings_pen, line_style: triangle_pen, label_style: leaves::figures_hand(26.0, PSALTER_BELFRY_INK) })[0];
let kb = key.bounds();
let board_box = [vec2(110, 1060), vec2(1090, 1470)];
let mid = (board_box[0] + board_box[1]) / 2.0;
board.add(key.translate_by(mid + vec2(0, 4) - kb.center));
let outer = new_rectangle(mid, 980, 410);
let inner = new_rectangle(mid, 944, 374);
let timber = new_canvas();
timber.add(engraving::mass(outer, new_path().append(inner), PSALTER_BELFRY_INK, 2.0));
board.add(timber);
board.add(new_rectangle(mid, 932, 362), inks::detail(PSALTER_BELFRY_INK, 1.2));
for sx in [-1.0, 1.0] {
	for sy in [-1.0, 1.0] {
		let corner = mid + vec2(sx * 481, sy * 196);
		board.add(new_circle(corner, 5), inks::fill("#e8dcc0", 2.0));
	}
}
leaves::place(leaf, board, 10);

leaves::jot(leaf, "The tenor, Great Ysolt. Cast the year they drowned her, and her name cast on her.", vec2(76, 60), 330, #{ size: 27, turn: -0.01 });
leaves::jot(leaf, "Each letter, three bells rung at once. So the board in the chamber.", vec2(830, 70), 300, #{ size: 27, ink: PSALTER_BELFRY_BLOOD, turn: 0.015 });

journal_entry.add(leaves::bind(leaf, content("psalter"), #{ size: 20.0 }));

// ---- the right page: the ringing ----

let leaf = ps::leaf("ringing", 67, #{ foxing: 130 });

// The chamber's ceiling, the ropes through it.
let ceiling = new_canvas();
let beam = shapes::closed([vec2(30, 60), vec2(1170, 60), vec2(1170, 140), vec2(30, 140)]);
let grain = new_path().append([80.0, 98.0, 118.0].map(|y, k| {
	shapes::sliver([vec2(60 + k * 70, y), vec2(400, y + 2), vec2(800, y - 1), vec2(1140 - k * 50, y + 1)], 2.6)
}));
let xs = [175.0, 345.0, 515.0, 685.0, 855.0, 1025.0];
for x in xs { grain.append(new_circle(vec2(x, 132), 16).erase_inside(new_circle(vec2(x, 132), 11))); }
ceiling.add(engraving::mass(beam, grain, PSALTER_BELFRY_INK, 2.0));
leaves::place(leaf, ceiling, 10);

// Six ropes, their sallies caught at every height, as if hands were on
// them.
let tops = [430.0, 600.0, 470.0, 560.0, 410.0, 520.0];
let sways = [8.0, -12.0, 5.0, 14.0, -6.0, 10.0];
for (x, k) in xs {
	let ropes = new_canvas();
	let s = tops[k];
	let lean = sways[k];
	let line = shapes::curve([vec2(x, 140), vec2(x + lean * 0.4, (140 + s) / 2.0), vec2(x + lean, s)], 8);
	let cord = new_path().append(new_polyline(line));
	let ticks = new_path();
	for j in 1..line.len() {
		if j % 2 == 0 {
			let p = line[j];
			ticks.append(new_line(p + vec2(-4, 4), p + vec2(4, -2)));
		}
	}
	ropes.add(new_path().append(cord.translated(vec2(-3.5, 0))).append(cord.translated(vec2(3.5, 0))), inks::contour(PSALTER_BELFRY_INK, 1.3)).add(ticks, inks::detail(PSALTER_BELFRY_INK, 0.9));
	// The sally, striped wool.
	let foot = vec2(x + lean, s);
	let sally_pts = [foot, foot + vec2(lean * 0.07, 40), foot + vec2(lean * 0.14, 80), foot + vec2(lean * 0.2, 120), foot + vec2(lean * 0.3, 160)];
	let sally = new_tube(sally_pts, [16.0, 42.0, 44.0, 40.0, 18.0]);
	let stripes = new_path().append((0..6).map(|j| {
		let y0 = s + 18.0 + j * 27.0;
		shapes::shape([vec2(x - 40, y0), vec2(x + 40, y0 - 12), vec2(x + 40, y0 + 1), vec2(x - 40, y0 + 13)])
	}));
	ropes.add(engraving::mass(sally, stripes, PSALTER_BELFRY_INK, 1.8));
	ropes.add(stripes.hatch(4.0, #{ angle: 0.8 }).erase_outside(sally), inks::pencil(PSALTER_BELFRY_SEPIA, 1.0));
	// The tail end, looped up and caught.
	let tail = foot + vec2(lean * 0.3, 158);
	let tail_line = shapes::curve([tail, tail + vec2(lean * 0.1, 50), tail + vec2(lean * 0.1 + 20, 74), tail + vec2(lean * 0.1 + 30, 40), tail + vec2(lean * 0.1 + 10, 4)], 8);
	let tail_cord = new_polyline(tail_line);
	ropes.add(new_path().append(tail_cord.translated(vec2(-3, 0))).append(tail_cord.translated(vec2(3, 0))), inks::contour(PSALTER_BELFRY_INK, 1.2));
	leaves::place(leaf, ropes, 8);
	// The ones swinging, in pencil.
	if k % 2 == 1 {
		for d in [18.0, 30.0] {
			leaf.under.add(new_polyline(shapes::arc_points(vec2(x + lean, 140), s - 140 + 60, PI() / 2.0 + 0.05, PI() / 2.0 + 0.16, 8)).translate_by(vec2(d, 0)), inks::pencil(PSALTER_BELFRY_SEPIA, 1.0));
		}
	}
}

// A lantern on a chain from the beam, between the ropes, guttering.
let lamp = new_canvas();
let hook = vec2(600, 140);
let links = new_path();
let y = 146.0;
while y < 300.0 { links.append(new_ellipse(vec2(600, y + 6), 4, 7)); y += 12.0; }
lamp.add(links, inks::contour(PSALTER_BELFRY_INK, 1.3));
let cage = new_path();
cage.append(shapes::closed([vec2(570, 312), vec2(600, 296), vec2(630, 312), vec2(636, 324), vec2(564, 324)]));
cage.append(shapes::closed([vec2(566, 324), vec2(634, 324), vec2(626, 420), vec2(574, 420)]));
cage.append(shapes::closed([vec2(564, 420), vec2(636, 420), vec2(628, 434), vec2(572, 434)]));
let panes = new_path();
panes.append(shapes::closed([vec2(577, 332), vec2(596, 332), vec2(594, 412), vec2(581, 412)]));
panes.append(shapes::closed([vec2(604, 332), vec2(623, 332), vec2(619, 412), vec2(606, 412)]));
lamp.add(engraving::mass(cage, panes, PSALTER_BELFRY_INK, 1.8));
let flame = new_tube([vec2(600, 404), vec2(601, 388), vec2(598, 372), vec2(602, 358)], [7.0, 10.0, 6.0, 1.0]);
lamp.add(flame, inks::contour(PSALTER_BELFRY_INK, 1.0));
lamp.add(new_line(vec2(600, 405), vec2(600, 412)), inks::contour(PSALTER_BELFRY_INK, 2.6));
for k in 0..14 {
	let a = 2.0 * PI() * k / 14.0;
	let way = shapes::polar(a);
	lamp.add(new_line(vec2(600, 372) + way * 54, vec2(600, 372) + way * 70), inks::pencil(PSALTER_BELFRY_SEPIA, 1.0));
}
leaves::place(leaf, lamp, 10);

// What they rang, three at a time, as he took it down.
let night = illustration("steiner_wheels", #{ per_row: 6, size: 132.0, gap: 40.0, row_gap: 26.0 })
	.run(#{ points: rung.get("bells.cipher_text"), ring_style: rings_pen, line_style: triangle_pen })[0];
let nb = night.bounds();
leaves::place(leaf, night.translate_by(vec2(600, 1110) - nb.center), 14);

leaves::jot(leaf, "The ringing chamber, the night after she walked. No hand on them. I took them down three at a time, as they fell.", vec2(80, 1340), 1040, #{ size: 28, turn: 0.005 });
leaves::jot(leaf, "Undo each by the night of the stars, its year and its month by turns: a bell and its key make the third.", vec2(80, 1436), 1040, #{ size: 28, ink: PSALTER_BELFRY_BLOOD, turn: -0.005 });

journal_entry.add(leaves::bind(leaf, content("psalter"), #{ size: 20.0 }));
