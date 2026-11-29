// Black Glass. The winter book of Sela Vey, kept over the nine nights the
// Glass lay black, from the full moon to the dark: what the ice keeps, a
// face under it, the snow falling in letters, the ice singing in three
// voices, and words in the night in another hand, backwards, in an ink like
// the lake. No page tells alone. Small things on one page (a ledger's
// depths, a breath, a few words of snow, the backward hand) open the harder
// ones on others: the snow letters, the three voices, the frost fern and
// its cries, the face in the glass, and last of all her own confession,
// which only reads one way round.
//
// Once a journal of 10 entries (window, chart, ledger, copybook, face,
// singing, glass, ice_house, letter, new_moon), now one: a section for
// each, each starting from its own seed, its constants carrying its name
// (WINDOW_INK).

import "lib/inks" as inks;
import "lib/shapes" as shapes;
import "lib/leaves" as leaves;
import "lib/engraving" as engraving;
import "lib/chance" as chance;
import "lib/black_glass_story" as story;
import "lib/black_glass" as bg;

// ==== window ====

// The frontispiece: the window of the house on the Glass, at night. Four
// tall panes, and through them the full moon, the far shore, the black
// ice; and in the ice the moon's likeness, but not under the moon. Frost
// at the panes' corners; on one pane a frost fern, every fork two ways and
// a letter at every tip (the fern's Huffman code: the ice house's cries
// are read by it); on another a patch of frost written in from outside,
// so it reads backwards from in here. Snow falling past the glass in her
// letters (SHE LIES, read once the copybook's are learned).

seed(101);

const WINDOW_INK = bg::ink();
const WINDOW_NIGHT = bg::night();
const WINDOW_DEEP = bg::deep();

let secrets = chain("black_glass").run();
let code = secrets.get("fern.code").value();

let leaf = bg::leaf("window", 3);

// ---- the title and her inscription ----

let words = new_canvas();
let title = write_line("BLACK GLASS", vec2(0, 0), leaves::title_hand(76.0, WINDOW_INK));
let tb = title.bounds();
title.translate_by(vec2(600 - (tb.min.x + tb.max.x) / 2.0, 148 - (tb.min.y + tb.max.y) / 2.0));
let sub = write_line("The winter book of Sela Vey", vec2(0, 0), bg::her_hand(36.0));
let sb = sub.bounds();
sub.translate_by(vec2(600 - (sb.min.x + sb.max.x) / 2.0, 236 - (sb.min.y + sb.max.y) / 2.0));
words.add(title).add(sub);
words.add(bg::note(story::page_text("window"), vec2(140, 1352), 920, 27.0));

// ---- the window ----

const WINDOW_X0 = 230.0;
const WINDOW_X1 = 970.0;
const WINDOW_Y0 = 290.0;
const WINDOW_Y1 = 1250.0;
const WINDOW_HORIZON = 846.0;
let panes = [[256.0, 316.0, 592.0, 762.0], [608.0, 316.0, 944.0, 762.0], [256.0, 778.0, 592.0, 1224.0], [608.0, 778.0, 944.0, 1224.0]];
let MOON = vec2(436, 470);
let RM = 58.0;
let ICE_MOON = vec2(806, 1120);

let sky = new_path();
let ice = new_path();
for p in panes {
	if p[1] < WINDOW_HORIZON { sky.append(bg::rect(p[0], p[1], p[2], min(p[3], WINDOW_HORIZON))); }
	if p[3] > WINDOW_HORIZON { ice.append(bg::rect(p[0], max(p[1], WINDOW_HORIZON), p[2], p[3])); }
}

// The far shore: low hills, and pines along them.
let ridge = (0..=60).map(|j| {
	let x = 250.0 + 700.0 * j / 60.0;
	vec2(x, WINDOW_HORIZON - 22.0 - 18.0 * (x * 0.011 + 1.3).sin() - 10.0 * (x * 0.029).sin())
});
let shore_pts = [vec2(250, WINDOW_HORIZON + 5)];
for q in ridge { shore_pts.push(q); }
shore_pts.push(vec2(950, WINDOW_HORIZON + 5));
let shore = shapes::closed(shore_pts);
let pines = new_path().append((0..38).map(|k| {
	let x = 262.0 + 676.0 * chance::of(7, k, 1);
	let base = ridge[((x - 250.0) / 700.0 * 60.0).to_int()].y + 4.0;
	let h = 24.0 + 40.0 * chance::of(7, k, 2);
	let w = h * 0.22;
	shapes::closed([vec2(x - w, base), vec2(x - w * 0.5, base - h * 0.45), vec2(x - w * 0.8, base - h * 0.45), vec2(x, base - h), vec2(x + w * 0.8, base - h * 0.45), vec2(x + w * 0.5, base - h * 0.45), vec2(x + w, base)])
}));

// The snow, in her letters, falling past the right-hand panes.
let fall = bg::snow_line("SHE", vec2(664, 560), vec2(96, 58), 3) + bg::snow_line("LIES", vec2(650, 870), vec2(88, 50), 4);
let snow = new_path().append(fall.map(|f| bg::flake_holes(bg::flake(f[0], f[1], 28.0, f[2]), 3.6)));

// The frost writing: a patch of frost on the upper right pane, written in
// with a finger from outside, so the lines show the night through it.
let PATCH = vec2(776, 420);
let patch_pts = (0..40).map(|j| {
	let a = 2.0 * PI() * j / 40.0;
	let r = 1.0 + 0.06 * (a * 5.0).sin() + 0.04 * (a * 11.0 + 1.0).sin();
	PATCH + vec2(a.cos() * 136.0 * r, a.sin() * 74.0 * r)
});
let patch = shapes::closed(patch_pts);
let patch_frost = new_path().append((0..22).map(|j| {
	let a = 2.0 * PI() * j / 22.0 + 0.1;
	bg::frost(PATCH + vec2(a.cos() * 132.0, a.sin() * 71.0), a + 0.3 * chance::either_way(9, j, 1), 24.0 + 20.0 * chance::of(9, j, 2), 1, 40 + j)
}));
let finger_hand = bg::ghost_hand(38.0);
finger_hand.style = new_style(new_brush_style(WINDOW_NIGHT, "Rough Ink", 1.25, #{ min_pressure: 0.6, max_pressure: 0.9, pressure_profile: "taper", color_jitter: 0.05 }), new_handwriting_style(#{ glyph_rotation_jitter: 0.05, glyph_position_jitter: [1.2, 1.6], baseline_wander: 4.0 }));
let writing = bg::backwards_in(story::ghost("window"), vec2(0, 0), 230, 0.0, finger_hand);
let wb = writing.bounds();
writing.translate_by(PATCH - (wb.min + wb.max) / 2.0);

// The fern on the lower left pane, from the pane's left edge.
let fern = bg::fern(code, vec2(268, 1048), 54.0, 24.0);
let fern_holes = new_path();
for b in fern.branches {
	let p = b[0];
	let q = b[1];
	let mid = [p, vec2(p.x + (q.x - p.x) * 0.45, p.y + (q.y - p.y) * 0.15), vec2(p.x + (q.x - p.x) * 0.8, q.y), q];
	let pts = shapes::curve(mid, 5);
	for j in 0..pts.len() - 1 { fern_holes.append(shapes::sliver([pts[j], (pts[j] + pts[j + 1]) / 2.0, pts[j + 1]], 6.6 - 0.7 * b[2])); }
	// barbs along it, as frost has
	for j in 2..pts.len() - 2 {
		if j % 3 != 0 { continue; }
		let u = (pts[j + 1] - pts[j]).normalized();
		let n = vec2(-u.y, u.x);
		for side in [-1.0, 1.0] { fern_holes.append(shapes::sliver([pts[j], pts[j] + (u * 0.75 + n * (0.65 * side)) * 5.0, pts[j] + (u * 0.75 + n * (0.65 * side)) * 10.0], 3.2)); }
	}
}
let buds = new_path();
let tip_letters = new_canvas();
for t in fern.tips {
	let at = t[0] + vec2(15, 0);
	buds.append(new_circle(at, 11.5));
	fern_holes.append(shapes::sliver([t[0], t[0] + vec2(2, 0), at], 4.4));
	let w = write_line(t[1], vec2(0, 0), bg::label_hand_in(17.0, WINDOW_NIGHT));
	let b = w.bounds();
	w.translate_by(at - (b.min + b.max) / 2.0);
	tip_letters.add(w);
}
fern_holes.append(buds);

// Frost at the panes' corners, the plain kind, no letters in it.
let corner_frost = new_path();
corner_frost.append(bg::frost(vec2(258, 318), 0.62, 128.0, 2, 11));
corner_frost.append(bg::frost(vec2(258, 340), 1.25, 70.0, 1, 12));
corner_frost.append(bg::frost(vec2(258, 760), -0.7, 90.0, 1, 17));
corner_frost.append(bg::frost(vec2(942, 1222), -2.45, 120.0, 2, 14));
corner_frost.append(bg::frost(vec2(610, 1222), -0.9, 70.0, 1, 15));
corner_frost.append(bg::frost(vec2(590, 1222), -2.3, 64.0, 1, 16));

// ---- the night ----

let stars = new_path();
for k in 0..80 {
	let p = vec2(262 + 676 * chance::of(21, k, 1), 322 + (WINDOW_HORIZON - 380) * chance::of(21, k, 2));
	if (p - MOON).length() < RM + 26.0 || (p - PATCH).length() < 160.0 { continue; }
	stars.append(new_circle(p, if chance::of(21, k, 3) > 0.9 { 1.8 } else { 1.1 }));
}
let moon_disc = new_circle(MOON, RM);
let night = new_canvas();
let sky_holes = new_path().append(moon_disc).append(stars).append(snow).append(corner_frost).append(patch).append(patch_frost);
night.add(bg::dark_about(sky, sky_holes, MOON, 1.0, [RM + 22.0, RM + 60.0, RM + 120.0, RM + 200.0], [0.3, 0.45, 0.6, 0.74, 0.86], bg::glow([[0.0, bg::glacier()], [0.3, WINDOW_DEEP], [0.7, WINDOW_NIGHT]], MOON, 620.0), 1.75));
let shore_ink = new_canvas();
shore_ink.add(engraving::mass(new_path().append(shore).append(pines), snow.copy(), WINDOW_NIGHT, 1.2));
let moon_ink = new_canvas();
moon_ink.add(moon_disc, inks::detail(WINDOW_INK, 0.9));
for m in [[vec2(-14, -16), 19.0, 13.0], [vec2(13, -6), 15.0, 10.0], [vec2(-4, 17), 17.0, 9.0], [vec2(22, 19), 8.0, 6.0]] {
	moon_ink.add(shapes::closed(shapes::ellipse_points(MOON + m[0], m[1], m[2], 20)).hatch(2.2, #{ angle: [0.7], roughness: 0.4 }), inks::fine(bg::shadow(), 0.7));
}

// The ice: black, and its light where the ice-moon lies, though no moon
// stands over it; under the true moon, nothing.
let ice_core = shapes::closed(shapes::ellipse_points(ICE_MOON, 56.0, 15.0, 40));
let glints = new_path().append(ice_core);
for k in 0..14 {
	let y = ICE_MOON.y - 30.0 + 60.0 * chance::of(31, k, 1);
	let w = 30.0 + 70.0 * (1.0 - (y - ICE_MOON.y).abs() / 34.0) * chance::of(31, k, 2);
	let x = ICE_MOON.x + 30.0 * chance::either_way(31, k, 3);
	glints.append(shapes::sliver([vec2(x - w, y), vec2(x, y + 0.4), vec2(x + w, y)], 2.6));
}
let crack = bg::cracks(ICE_MOON + vec2(-36, 16), 8, 120.0, 41);
let ice_ink = new_canvas();
let ice_holes = new_path().append(glints).append(crack).append(fern_holes).append(snow).append(corner_frost).append(bg::bubbles(ice, buds.copy(), 26, 2.6, 51));
ice_ink.add(bg::dark_about(ice, ice_holes, ICE_MOON, 0.3, [90.0, 150.0, 230.0, 330.0], [0.28, 0.42, 0.58, 0.72, 0.84], bg::ice_glow(ICE_MOON, 460.0), 1.7));

// ---- the frame ----

let frame = new_canvas();
frame.add(bg::rect(WINDOW_X0, WINDOW_Y0, WINDOW_X1, WINDOW_Y1), inks::contour(WINDOW_INK, 1.6));
for p in panes { frame.add(bg::rect(p[0], p[1], p[2], p[3]), inks::detail(WINDOW_INK, 1.1)); }
let bevel = new_path();
for p in panes {
	bevel.append(bg::rect(p[0] - 9, p[1] - 9, p[2] + 9, p[1] - 2).hatch(2.2, #{ angle: [1.3], roughness: 0.5 }));
	bevel.append(bg::rect(p[2] + 2, p[1] - 9, p[2] + 9, p[3] + 9).hatch(2.4, #{ angle: [1.3], roughness: 0.5 }));
}
frame.add(bevel, inks::fine(bg::shadow(), 0.8));
let sill = bg::rect(WINDOW_X0 - 40, WINDOW_Y1, WINDOW_X1 + 40, WINDOW_Y1 + 30);
frame.add(sill, inks::contour(WINDOW_INK, 1.4));
frame.add(bg::rect(WINDOW_X0 - 40, WINDOW_Y1 + 30, WINDOW_X1 + 40, WINDOW_Y1 + 46).hatch(2.0, #{ angle: [0.0], roughness: 0.3 }), inks::fine(WINDOW_INK, 0.9));
for x in [WINDOW_X0 - 18.0, WINDOW_X1 + 18.0] { frame.add(new_line(vec2(x, WINDOW_Y0 - 16), vec2(x, WINDOW_Y1)), inks::detail(WINDOW_INK, 1.0)); }
frame.add(new_line(vec2(WINDOW_X0 - 18, WINDOW_Y0 - 16), vec2(WINDOW_X1 + 18, WINDOW_Y0 - 16)), inks::detail(WINDOW_INK, 1.0));

leaf.figures.add(night).add(moon_ink).add(shore_ink).add(ice_ink).add(writing).add(tip_letters).add(frame).add(words);
journal_entry.add(bg::page(leaf));

// ==== chart ====

// Night the first: her chart of the Glass, the lake drawn black as it froze
// and her father's squares for the ice cutting scored into it, A to H
// across and 1 to 8 down, as his plough scored them: the house, the jetty
// out into A7 and the ice house on the west shore, the brook, the reeds,
// the Thumb, and the Breather in D5, ringed with the frost flowers that
// grow on thin ice, the ice-moon lying in it and its light about it. Every
// square the book names is found here. Scratched white across the black,
// the skates of that night: two going out, side by side; one coming back,
// after going once round the Breather.
//
// In the other hand, backwards: each of her snow letters has a heart, arms
// and hands (the copybook's alphabet); by the jetty, she threw her own
// brooch from it (the ledger's A7, I. V.).

seed(111);

const CHART_INK = bg::ink();
const CHART_TEAL = bg::glacier();

let leaf = bg::leaf("chart", 11);
bg::heading(leaf, story::night("chart"), 0.5, story::ice_moon("chart"));

const CHART_GX = 250.0;
const CHART_GY = 276.0;
const CHART_CELL = 96.0;
fn cell_centre(col, row) { vec2(250.0 + 96.0 * (col + 0.5), 276.0 + 96.0 * (row - 0.5)) }
let C = vec2(634, 660);
let D5 = cell_centre(3, 5);

// ---- the lake: its shore, and the black ice inside its snow ----

let n = 120;
let shore_pts = [];
let ice_pts = [];
for j in 0..n {
	let a = 2.0 * PI() * j / n;
	let r = 1.0 + 0.06 * (a * 3.0 + 0.6).sin() + 0.05 * (a * 5.0 + 2.0).sin() + 0.025 * (a * 11.0).sin();
	let d = vec2(a.cos() * 446.0, a.sin() * 380.0) * r;
	shore_pts.push(C + d);
	let snow = 12.0 + 9.0 * chance::of(2, j, 1) + 6.0 * (a * 7.0).sin().abs();
	ice_pts.push(C + d - d.normalized() * snow);
}
let shore = shapes::closed(shore_pts);
let ice = shapes::closed(ice_pts);

// ---- what's bare in the black ----

// Father's squares, scored: the cross lines a little wider, the dark being
// laid level.
let scores = new_path();
for k in 0..=8 {
	let x = CHART_GX + CHART_CELL * k;
	let y = CHART_GY + CHART_CELL * k;
	scores.append(bg::rect(x - 1.6, CHART_GY, x + 1.6, CHART_GY + CHART_CELL * 8));
	scores.append(bg::rect(CHART_GX, y - 1.75, CHART_GX + CHART_CELL * 8, y + 1.75));
}
// the Breather: frost flowers round it, the ice-moon in it
let flowers = new_path().append((0..26).map(|k| {
	let a = 2.0 * PI() * (k + 0.4 * chance::of(4, k, 1)) / 26.0;
	let at = D5 + vec2(a.cos() * 46.0, a.sin() * 34.0);
	bg::frost(at, a + 0.4 * chance::either_way(4, k, 2), 10.0 + 9.0 * chance::of(4, k, 3), 1, 60 + k)
}));
let ice_moon = new_circle(D5, 14.0);
let cracks = bg::cracks(D5 + vec2(8, 30), 6, 110.0, 7, 0.3, 2.6);
// the Thumb, an island of snow, and its one dead tree
let THUMB = cell_centre(6, 4) + vec2(-6, 10);
let thumb = shapes::closed(shapes::ellipse_points(THUMB, 50.0, 30.0, 30));
// the reed bed, east, white with the snow caught in it
let REEDS = vec2(1084, 650);
let reed_bed = shapes::closed(shapes::ellipse_points(REEDS, 30.0, 86.0, 30));
// the jetty, out into A7
let jetty = bg::rect(178, 866, 318, 880);
// the skates: two out, side by side; one back, once round the Breather first
let out_route = shapes::curve([vec2(318, 873), vec2(404, 846), vec2(472, 800), vec2(530, 750), vec2(558, 728)], 10);
let side = |pts, d| {
	let o = (0..pts.len()).map(|j| {
		let a = pts[min(j + 1, pts.len() - 1)] - pts[max(j - 1, 0)];
		let u = a.normalized();
		pts[j] + vec2(-u.y, u.x) * d
	});
	o
};
let skates = new_path();
skates.append(bg::skate_track(side.call(out_route, -11.0), 54.0, 7.0, 3.0, 21));
skates.append(bg::skate_track(side.call(out_route, 11.0), 58.0, 7.0, 3.0, 22));
let round = (0..=40).map(|j| {
	let a = -0.3 - 2.0 * PI() * j / 40.0;
	D5 + vec2(a.cos() * 82.0, a.sin() * 66.0)
});
let home = shapes::curve([round[40], vec2(560, 860), vec2(470, 926), vec2(380, 930), vec2(318, 884)], 10);
skates.append(bg::skate_track(round + home, 62.0, 8.0, 3.1, 23));
// what she scratched beside things, as the squares are scratched
let marks = new_path();
marks.append(bg::scratched("THE BREATHER", D5 + vec2(0, -98), 30.0, 3.8, 0.0));
marks.append(bg::scratched("IT NEVER FREEZES THICK", D5 + vec2(14, 126), 22.0, 3.3, 0.0));
marks.append(bg::scratched("OUR WAY OUT", vec2(400, 774), 21.0, 3.2, -0.62));
marks.append(bg::scratched("MY WAY BACK", vec2(500, 950), 21.0, 3.2, -0.1));
marks.append(bg::scratched("THE THUMB", THUMB + vec2(0, 84), 22.0, 3.3, 0.0));
// the columns' and rows' names, each on a bud of bare ice or paper
let buds = new_path();
let names = new_canvas();
for k in 0..8 {
	for at in [vec2(CHART_GX + CHART_CELL * (k + 0.5), CHART_GY - 4), vec2(CHART_GX + 4, CHART_GY + CHART_CELL * (k + 0.5))] {
		buds.append(new_circle(at, 12.5));
	}
	let l = leaves::centred(bg::ABC().sub_string(k, 1), vec2(CHART_GX + CHART_CELL * (k + 0.5), CHART_GY - 4), bg::label_hand(19.0));
	let r = leaves::centred(`${k + 1}`, vec2(CHART_GX + 4, CHART_GY + CHART_CELL * (k + 0.5)), bg::label_hand(19.0));
	names.add(l).add(r);
}
let bubbles = bg::bubbles(ice, new_path().append(buds).append(new_circle(D5, 150.0)).append(new_circle(THUMB, 70.0)), 60, 2.4, 9);

let holes = new_path().append(scores).append(flowers).append(ice_moon).append(cracks).append(thumb)
	.append(reed_bed).append(jetty).append(skates).append(marks).append(buds).append(bubbles);
let black = new_canvas();
black.add(bg::dark_about(ice, holes, D5, 0.85, [46.0, 100.0, 180.0, 300.0], [0.3, 0.42, 0.56, 0.7, 0.82], bg::ice_glow(D5, 560.0), 1.75));

// ---- in ink: the shore and the land, the things on it ----

let land = new_canvas();
land.add(shore, inks::contour(CHART_INK, 1.4));
let tufts = new_path();
for k in 0..170 {
	let j = (n * chance::of(3, k, 1)).to_int();
	let p = shore_pts[j];
	let out = (p - C).normalized();
	let at = p + out * (8.0 + 46.0 * chance::of(3, k, 2));
	if at.x < 70.0 || at.x > 1130.0 || at.y < 196.0 || at.y > 1120.0 { continue; }
	for t in [-0.3, 0.0, 0.3] { tufts.append(new_line(at, at + vec2(t * 6.0, -6.0 - 4.0 * chance::of(3, k, 3)))); }
}
land.add(tufts, inks::fine(CHART_INK, 0.7));
let pines = new_path();
for k in 0..70 {
	let j = (n * chance::of(5, k, 1)).to_int();
	let p = shore_pts[j];
	let out = (p - C).normalized();
	let at = p + out * (54.0 + 60.0 * chance::of(5, k, 2));
	if at.x < 70.0 || at.x > 1130.0 || at.y < 214.0 || at.y > 1110.0 { continue; }
	if (at.x < 270.0 && at.y > 660.0 && at.y < 1090.0) || (at - vec2(1080, 250)).length() < 60.0 || (at - REEDS).length() < 110.0 { continue; }
	let h = 20.0 + 14.0 * chance::of(5, k, 3);
	pines.append(new_polyline([at + vec2(-h * 0.32, 0), at + vec2(-h * 0.12, -h * 0.5), at + vec2(-h * 0.22, -h * 0.5), at + vec2(0, -h), at + vec2(h * 0.22, -h * 0.5), at + vec2(h * 0.12, -h * 0.5), at + vec2(h * 0.32, 0)]));
	pines.append(new_line(at, at + vec2(0, 5)));
}
land.add(pines, inks::detail(CHART_INK, 0.9));
// the off-ice squares, in pencil
let pencil = new_path();
for k in 0..=8 {
	pencil.append(new_line(vec2(CHART_GX + CHART_CELL * k, CHART_GY), vec2(CHART_GX + CHART_CELL * k, CHART_GY + CHART_CELL * 8)));
	pencil.append(new_line(vec2(CHART_GX, CHART_GY + CHART_CELL * k), vec2(CHART_GX + CHART_CELL * 8, CHART_GY + CHART_CELL * k)));
}
pencil.erase_inside(shore, #{ fill_rule: "nonzero" });
pencil.erase_inside(buds, #{ fill_rule: "nonzero" });
land.add(pencil, inks::pencil("#7b8088", 0.6));
// the house, the ice house, the jetty's planks
let house = shapes::closed([vec2(112, 930), vec2(112, 872), vec2(150, 838), vec2(188, 872), vec2(188, 930)]);
land.add(house, inks::contour(CHART_INK, 1.2));
land.add(bg::rect(141, 902, 159, 930), inks::detail(CHART_INK, 0.9));
land.add(bg::rect(124, 880, 136, 892), inks::detail(CHART_INK, 0.8));
land.add(bg::rect(164, 880, 176, 892), inks::detail(CHART_INK, 0.8));
land.add(new_polyline([vec2(170, 852), vec2(170, 834), vec2(178, 834), vec2(178, 860)]), inks::detail(CHART_INK, 0.9));
land.add(bg::rect(122, 742, 178, 786), inks::contour(CHART_INK, 1.2));
land.add(new_polyline([vec2(114, 744), vec2(150, 718), vec2(186, 744)]), inks::contour(CHART_INK, 1.2));
land.add(bg::rect(122, 742, 178, 786).hatch(3.2, #{ angle: [0.0], roughness: 0.4 }), inks::fine(bg::shadow(), 0.6));
land.add(jetty, inks::contour(CHART_INK, 1.0));
for x in [196.0, 214.0, 232.0, 250.0, 268.0, 286.0, 304.0] { land.add(new_line(vec2(x, 866), vec2(x, 880)), inks::fine(CHART_INK, 0.6)); }
// the brook, in from the north-west
let brook = shapes::curve([vec2(352, 186), vec2(372, 220), vec2(356, 254), vec2(380, 292)], 8);
land.add(new_polyline(brook), inks::detail(CHART_TEAL, 1.0));
land.add(new_polyline(shapes::offset(brook, 6.0)), inks::fine(CHART_TEAL, 0.7));
// the reeds, and the Thumb's tree
let reeds = new_path();
for k in 0..110 {
	let u = vec2(chance::either_way(8, k, 1), chance::either_way(8, k, 2));
	if u.length() > 1.0 { continue; }
	let at = REEDS + vec2(u.x * 26.0, u.y * 80.0 + 8.0);
	reeds.append(new_line(at, at + vec2(2.0 * chance::either_way(8, k, 3), -12.0 - 10.0 * chance::of(8, k, 4))));
}
land.add(reeds, inks::fine(CHART_INK, 0.8));
land.add(thumb, inks::detail(CHART_INK, 1.0));
land.add(thumb.hatch(3.4, #{ angle: [0.5], roughness: 0.5 }).erase_inside(shapes::closed(shapes::ellipse_points(THUMB + vec2(-8, -4), 26.0, 12.0, 20)), #{ fill_rule: "nonzero" }), inks::fine(bg::shadow(), 0.6));
let tree = THUMB + vec2(4, -2);
land.add(new_polyline([tree + vec2(0, 4), tree + vec2(-1, -24), tree + vec2(-10, -36)]), inks::detail(CHART_INK, 1.1));
land.add(new_polyline([tree + vec2(-1, -14), tree + vec2(9, -24), tree + vec2(12, -32)]), inks::detail(CHART_INK, 0.9));
// the ice-moon, drawn as she draws the moon
land.add(ice_moon, inks::detail(CHART_INK, 0.8));
land.add(shapes::closed(shapes::ellipse_points(D5 + vec2(-4, -3), 6.0, 4.0, 14)).hatch(2.0, #{ angle: [0.7] }), inks::fine(bg::shadow(), 0.6));
land.add(shapes::closed(shapes::ellipse_points(D5 + vec2(5, 5), 4.0, 3.0, 12)).hatch(2.0, #{ angle: [0.7] }), inks::fine(bg::shadow(), 0.6));
// a north mark
let north = vec2(1080, 258);
land.add(new_polyline([north + vec2(-9, 18), north + vec2(0, -26), north + vec2(9, 18), north + vec2(0, 8), north + vec2(-9, 18)]), inks::detail(CHART_INK, 1.0));
land.add(shapes::closed([north + vec2(0, -26), north + vec2(9, 18), north + vec2(0, 8)]).hatch(1.6, #{ angle: [0.0] }), inks::fine(CHART_INK, 0.7));

// ---- her words ----

let words = new_canvas();
let put = |text, at, size| { words.add(leaves::centred(text, at, bg::her_hand(size))); };
put.call("the house", vec2(150, 814), 22.0);
put.call("the jetty", vec2(150, 954), 20.0);
put.call("the ice house", vec2(150, 698), 22.0);
put.call("the brook", vec2(446, 206), 21.0);
put.call("reeds", vec2(1110, 770), 21.0);
put.call("N", north + vec2(0, -44), 22.0);
put.call("The Glass, as Father ruled it for the cutting", vec2(700, 1112), 28.0);
words.add(bg::note(story::page_text("chart"), vec2(110, 1166), 980, 26.0));
let ghost = new_canvas();
ghost.add(bg::backwards(story::ghost("chart"), vec2(770, 1392), 330, 27.0, -0.04));
ghost.add(bg::backwards(story::ghost("jetty"), vec2(34, 980), 200, 22.0, 0.05));

leaf.figures.add(black).add(land).add(names).add(words).add(ghost);
journal_entry.add(bg::page(leaf));

// ==== ledger ====

// Night the second: what the Glass keeps. She lay on the ice with the
// lantern and wrote down everything she could see in it, the square she
// saw it in, whose it was and how many inches down; beside each, a roundel
// of the ice as the lantern showed it, the thing pale in the black, dimmer
// the deeper it lies. Each thing's name, gone into as deep as it lies (the
// other hand's note), gives a letter: FOLLOW HER, down the ledger. The
// squares are the chart's: Ione's brooch at the jetty, Father's hook and a
// garnet earring either side of the Breather; and at D5, only the moon.

seed(121);

const LEDGER_INK = bg::ink();
const LEDGER_SHADOW = bg::shadow();

let leaf = bg::leaf("ledger", 17);
// a steadier pen for the ledger's cells, every word of them to be read
let cell_hand = |size| {
	let h = bg::her_hand(size);
	h.style = new_style(new_brush_style(LEDGER_INK, "Rough Ink", size * 0.034, #{ min_pressure: 0.55, max_pressure: 0.72, pressure_profile: "taper", color_jitter: 0.03 }),
		new_handwriting_style(#{ glyph_rotation_jitter: 0.02, glyph_position_jitter: [size * 0.012, size * 0.02], baseline_wander: size * 0.05 }));
	h
};
bg::heading(leaf, story::night("ledger"), 0.5625, story::ice_moon("ledger"));

fn pts_at(o, list) {
	let out = list.map(|p| o + vec2(p[0], p[1]));
	out
}
fn capsule(a, b, w) { new_tube([a, (a + b) / 2.0, b], [w, w, w]) }
fn ledger_oval(o, rx, ry) { shapes::closed(shapes::ellipse_points(o, rx, ry, 28)) }

// ---- the things, as the lantern shows them: holes, and ink over them ----

fn muff(o) {
	let ink = new_canvas();
	let fur = new_path().append((0..46).map(|k| {
		let a = 2.0 * PI() * k / 46.0;
		let p = o + vec2(a.cos() * 25.0, a.sin() * 15.0);
		let n = vec2(a.cos() * 15.0, a.sin() * 25.0).normalized();
		new_line(p - n * 1.5, p + n * (2.5 + 2.5 * chance::of(5, k, 1)))
	}));
	ink.add(fur, inks::fine(global::LEDGER_INK, 0.7));
	ink.add(ledger_oval(o + vec2(19, 0), 5.0, 11.0), inks::detail(global::LEDGER_INK, 0.9));
	ink.add(new_curve([o + vec2(-6, -14), o + vec2(-3, 0), o + vec2(-6, 14)]), inks::fine(global::LEDGER_INK, 0.6));
	#{ hole: ledger_oval(o, 25.0, 15.0), ink: ink }
}
fn brooch(o) {
	let hole = ledger_oval(o, 15.0, 19.0);
	for k in 0..18 {
		let a = 2.0 * PI() * k / 18.0;
		hole.append(new_circle(o + vec2(a.cos() * 15.5, a.sin() * 19.5), 3.0));
	}
	let head = shapes::closed(pts_at(o, [[4.5, 13], [5, 5], [8, 0], [8, -6], [5, -10], [0, -12], [-4, -10], [-5, -6], [-7.5, -3.5], [-5.5, -2], [-6.5, 0], [-5, 1.5], [-6, 3], [-4, 5.5], [-3, 9], [-4, 13]]));
	let ink = new_canvas();
	ink.add(ledger_oval(o, 11.0, 15.0), inks::detail(global::LEDGER_INK, 0.8));
	ink.add(ledger_oval(o, 11.0, 15.0).hatch(1.5, #{ angle: [0.8] }).erase_inside(head, #{ fill_rule: "nonzero" }), inks::fine(global::LEDGER_SHADOW, 0.55));
	ink.add(head, inks::fine(global::LEDGER_INK, 0.6));
	#{ hole: hole, ink: ink }
}
fn ledger_blade(o) {
	let curl = shapes::curve(pts_at(o, [[18, 4], [26, 2], [30, -5], [27, -11], [21, -10], [20, -5], [24, -4]]), 6);
	let hole = bg::rect(o.x - 32, o.y + 1, o.x + 19, o.y + 7);
	hole.append(shapes::sliver(curl, 4.4));
	let ink = new_canvas();
	ink.add(new_line(o + vec2(-32, 7), o + vec2(19, 7)), inks::detail(global::LEDGER_INK, 0.8));
	for x in [-24.0, -8.0, 8.0] { ink.add(new_circle(o + vec2(x, 3.5), 1.2), inks::detail(global::LEDGER_INK, 0.7)); }
	#{ hole: hole, ink: ink }
}
fn dolls_hand(o) {
	let hole = ledger_oval(o + vec2(0, 4), 8.0, 9.0);
	hole.append(bg::rect(o.x - 5, o.y + 10, o.x + 5, o.y + 20));
	for f in [[-7.0, -13.0], [-2.5, -16.0], [2.5, -15.0], [7.0, -11.0]] { hole.append(capsule(o + vec2(f[0] * 0.6, -2), o + vec2(f[0], f[1]), 4.2)); }
	hole.append(capsule(o + vec2(-6, 4), o + vec2(-14, -3), 4.4));
	let ink = new_canvas();
	ink.add(new_polyline(pts_at(o, [[-5, 20], [-3, 18], [-1, 20.5], [1, 18], [3, 20], [5, 18.5]])), inks::detail(global::LEDGER_INK, 0.8));
	ink.add(new_polyline(pts_at(o, [[3, -3], [1, 2], [3, 6], [0, 10]])), inks::fine(global::LEDGER_INK, 0.6));
	for f in [[-2.5, -1.0], [1.0, -1.5], [4.5, -1.0]] { ink.add(new_line(o + vec2(f[0], f[1]), o + vec2(f[0] * 1.1, f[1] - 6.0)), inks::fine(global::LEDGER_SHADOW, 0.5)); }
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
	ink.add(capsule(b - u * 2.0, b + u * 8.0, 6.4).hatch(1.4, #{ angle: [0.9] }), inks::fine(global::LEDGER_INK, 0.6));
	ink.add(new_polyline(bend), inks::detail(global::LEDGER_INK, 0.9));
	ink.add(new_line(b + u * 8.0, b + u * 20.0), inks::detail(global::LEDGER_INK, 0.8));
	for t in [0.2, 0.45, 0.7] { ink.add(new_line(a + (b - a) * t + n * 0.8, a + (b - a) * (t + 0.12) + n * 0.6), inks::fine(global::LEDGER_SHADOW, 0.5)); }
	#{ hole: hole, ink: ink }
}
fn watch(o) {
	let hole = new_circle(o, 17.0);
	hole.append(new_circle(o + vec2(0, -21), 4.5));
	let chain = shapes::curve([o + vec2(0, -24), o + vec2(-12, -30), o + vec2(-24, -20), o + vec2(-30, -4), o + vec2(-26, 12)], 4);
	for p in chain { hole.append(new_circle(p, 1.7)); }
	let ink = new_canvas();
	ink.add(new_circle(o, 17.0), inks::detail(global::LEDGER_INK, 0.9));
	ink.add(new_circle(o, 13.5), inks::fine(global::LEDGER_INK, 0.6));
	let ticks = new_path().append((0..12).map(|k| {
		let d = shapes::polar(PI() * 2.0 * k / 12.0);
		new_line(o + d * 11.0, o + d * 13.0)
	}));
	ink.add(ticks, inks::fine(global::LEDGER_INK, 0.6));
	ink.add(new_line(o, o + shapes::polar(-PI() / 2.0 + 0.62) * 7.0), inks::detail(global::LEDGER_INK, 0.9));
	ink.add(new_line(o, o + shapes::polar(-PI() / 2.0 + PI() * 0.98) * 10.5), inks::detail(global::LEDGER_INK, 0.8));
	ink.add(new_circle(o + vec2(0, -21), 2.2), inks::fine(global::LEDGER_INK, 0.6));
	#{ hole: hole, ink: ink }
}
fn thimble(o) {
	let dome = shapes::arc_points(o + vec2(0, -4), 8.0, PI(), 2.0 * PI(), 12);
	let outline = [o + vec2(-8.5, 11)];
	for p in dome { outline.push(p); }
	outline.push(o + vec2(8.5, 11));
	let hole = shapes::closed(outline);
	let ink = new_canvas();
	ink.add(new_line(o + vec2(-8.4, 7), o + vec2(8.4, 7)), inks::fine(global::LEDGER_INK, 0.7));
	ink.add(new_line(o + vec2(-8.5, 10.4), o + vec2(8.5, 10.4)), inks::fine(global::LEDGER_INK, 0.7));
	let dots = new_path();
	for r in 0..4 { for c in 0..5 {
		let at = o + vec2(-6.0 + 3.0 * c + (r % 2) * 1.5, -6.0 + 3.0 * r);
		if (at - (o + vec2(0, -4))).length() < 7.0 || r > 0 { dots.append(new_circle(at, 0.55)); }
	} }
	ink.add(dots, inks::detail(global::LEDGER_INK, 0.6));
	#{ hole: hole, ink: ink }
}
fn glove(o) {
	let hole = shapes::closed(pts_at(o, [[-9, 4], [-9, -6], [9, -6], [9, 6], [7, 10], [-7, 10]]));
	for f in [[-6.5, -26.0], [-2.2, -30.0], [2.2, -29.0], [6.5, -24.0]] { hole.append(capsule(o + vec2(f[0], -4), o + vec2(f[0] * 1.15, f[1]), 4.6)); }
	hole.append(capsule(o + vec2(-8, 2), o + vec2(-19, -10), 4.8));
	hole.append(shapes::closed(pts_at(o, [[-7, 9], [7, 9], [10, 26], [-10, 26]])));
	let ink = new_canvas();
	for x in [-3.5, 0.0, 3.5] { ink.add(new_line(o + vec2(x * 1.2, 4), o + vec2(x, -8)), inks::fine(global::LEDGER_INK, 0.55)); }
	for x in [-4.5, 0.0, 4.5] { ink.add(new_line(o + vec2(x * 0.98, -6), o + vec2(x * 1.02, -12)), inks::fine(global::LEDGER_SHADOW, 0.5)); }
	for y in [14.0, 19.0] { ink.add(new_circle(o + vec2(5, y), 1.1), inks::detail(global::LEDGER_INK, 0.6)); }
	ink.add(new_line(o + vec2(-10, 26), o + vec2(10, 26)), inks::fine(global::LEDGER_INK, 0.7));
	#{ hole: hole, ink: ink }
}
fn earring(o) {
	let wire = shapes::curve([o + vec2(6, -4), o + vec2(8, -16), o + vec2(0, -22), o + vec2(-7, -16), o + vec2(-6, -9)], 6);
	let drop = shapes::closed(pts_at(o, [[0, -2], [4, 3], [6, 9], [5, 14], [0, 17], [-5, 14], [-6, 9], [-4, 3]]));
	let hole = shapes::sliver(wire, 2.6);
	hole.append(new_circle(o + vec2(0, -3), 3.2));
	hole.append(drop);
	let ink = new_canvas();
	ink.add(inks::solid(drop, 1.1).erase_inside(ledger_oval(o + vec2(-2, 7), 1.6, 2.6), #{ fill_rule: "nonzero" }), inks::fill(bg::red(), 1.1));
	ink.add(drop, inks::detail(global::LEDGER_INK, 0.8));
	ink.add(new_circle(o + vec2(0, -3), 3.2), inks::fine(global::LEDGER_INK, 0.6));
	#{ hole: hole, ink: ink }
}
fn nothing(o) {
	let ink = new_canvas();
	ink.add(new_circle(o, 11.0), inks::fine(global::LEDGER_INK, 0.7));
	ink.add(ledger_oval(o + vec2(-3, -3), 4.0, 3.0).hatch(1.8, #{ angle: [0.7] }), inks::fine(global::LEDGER_SHADOW, 0.5));
	#{ hole: new_circle(o, 11.0), ink: ink }
}

// ---- the ledger ----

const LEDGER_X_NO = 132.0;
const LEDGER_X_SQ = 206.0;
const LEDGER_X_THING = 252.0;
const LEDGER_X_WHOSE = 526.0;
const LEDGER_X_DOWN = 846.0;
const LEDGER_X_ROUND = 1000.0;
const LEDGER_TOP = 352.0;
const LEDGER_ROW = 88.0;

let words = new_canvas();
words.add(bg::note(story::page_text("ledger"), vec2(110, 196), 980, 26.0));
let head = |text, x, centred| {
	let w = write_line(text, vec2(0, 0), cell_hand.call(23.0));
	let b = w.bounds();
	w.translate_by(vec2(if centred { x - (b.min.x + b.max.x) / 2.0 } else { x - b.min.x }, LEDGER_TOP - 18.0 - b.max.y));
	words.add(w);
};
head.call("No.", LEDGER_X_NO, true);
head.call("Sq.", LEDGER_X_SQ, true);
head.call("What I saw", LEDGER_X_THING, false);
head.call("Whose", LEDGER_X_WHOSE, false);
head.call("Inches down", LEDGER_X_DOWN, true);

let rules = new_path();
rules.append(new_line(vec2(110, LEDGER_TOP - 8), vec2(1090, LEDGER_TOP - 8)));
rules.append(new_line(vec2(110, LEDGER_TOP - 4), vec2(1090, LEDGER_TOP - 4)));
let rows = story::ledger();
for k in 0..=rows.len() { rules.append(new_line(vec2(110, LEDGER_TOP + LEDGER_ROW * k), vec2(900, LEDGER_TOP + LEDGER_ROW * k))); }
for x in [162.0, 240.0, 514.0, 790.0, 900.0] { rules.append(new_line(vec2(x, LEDGER_TOP - 40), vec2(x, LEDGER_TOP + LEDGER_ROW * rows.len()))); }
words.add(rules, inks::detail(LEDGER_SHADOW, 0.75));

let things = [Fn("muff"), Fn("brooch"), Fn("ledger_blade"), Fn("dolls_hand"), Fn("hook"), Fn("watch"), Fn("thimble"), Fn("glove"), Fn("earring"), Fn("nothing")];
let turns = [0.2, -0.15, -0.35, 0.5, 0.0, 0.1, -0.2, 0.3, 0.15, 0.0];
let ice = new_canvas();
let over = new_canvas();
for (row, k) in rows {
	let y = LEDGER_TOP + LEDGER_ROW * (k + 0.5);
	let cell = |text, x, centred| {
		if text == "" { return; }
		let w = write_line(text, vec2(0, 0), cell_hand.call(24.0));
		let b = w.bounds();
		w.translate_by(vec2(if centred { x - (b.min.x + b.max.x) / 2.0 } else { x - b.min.x }, y + 9.0 - b.max.y));
		words.add(w);
	};
	cell.call(row[0], LEDGER_X_NO, true);
	cell.call(row[1], LEDGER_X_SQ, true);
	cell.call(row[2], LEDGER_X_THING, false);
	cell.call(row[3], LEDGER_X_WHOSE, false);
	cell.call(row[4], LEDGER_X_DOWN, true);

	// the roundel: the ice as the lantern showed it, the thing in it
	let o = vec2(LEDGER_X_ROUND + if k % 2 == 0 { -40.0 } else { 40.0 }, y);
	let thing = things[k].call(vec2(0, 0));
	thing.hole.scale_by(vec2(1.45, 1.45));
	thing.ink.scale_by(vec2(1.45, 1.45));
	let turn = turns[k];
	if turn != 0.0 { thing.hole.rotate_around(vec2(0, 0), turn); thing.ink.rotate_around(vec2(0, 0), turn); }
	thing.hole.translate_by(o);
	thing.ink.translate_by(o);
	let disc = new_circle(o, 56.0);
	let holes = new_path().append(thing.hole).append(bg::bubbles(disc, new_circle(o, 44.0), 9, 1.8, 30 + k));
	ice.add(bg::dark_about(disc, holes, o + vec2(-6, -8), 1.0, [20.0, 34.0, 46.0], [0.3, 0.45, 0.62, 0.8], bg::ice_glow(o, 84.0), 1.6));
	let down = if row[4] == "" { 0.0 } else { row[4].parse_float() };
	if down > 3.0 {
		over.add(new_circle(o, 50.0).hatch(7.2 - 0.7 * down, #{ angle: [0.0], roughness: 0.3 }).erase_outside(thing.hole, #{ fill_rule: "nonzero" }), inks::fine(LEDGER_SHADOW, 0.45));
	}
	over.add(thing.ink);
	over.add(new_circle(o, 56.0), inks::detail(LEDGER_INK, 1.1));
	over.add(new_circle(o, 60.0), inks::fine(LEDGER_INK, 0.7));
}

// ---- her lantern, put down beside the ledger ----

let L = vec2(220, 1380);
let lamp = new_canvas();
lamp.add(new_circle(L + vec2(0, -96), 10.0), inks::detail(LEDGER_INK, 1.0));
lamp.add(shapes::closed([L + vec2(-18, -66), L + vec2(-7, -84), L + vec2(7, -84), L + vec2(18, -66)]), inks::contour(LEDGER_INK, 1.2));
lamp.add(shapes::closed([L + vec2(-18, -66), L + vec2(-7, -84), L + vec2(7, -84), L + vec2(18, -66)]).hatch(2.0, #{ angle: [0.3] }), inks::fine(LEDGER_INK, 0.6));
lamp.add(bg::rect(L.x - 22, L.y - 66, L.x + 22, L.y - 60), inks::detail(LEDGER_INK, 1.0));
lamp.add(bg::rect(L.x - 20, L.y - 60, L.x + 20, L.y + 10), inks::contour(LEDGER_INK, 1.1));
for x in [-20.0, -7.0, 7.0, 20.0] { lamp.add(new_line(L + vec2(x, -60), L + vec2(x, 10)), inks::detail(LEDGER_INK, 0.9)); }
let flame = shapes::closed([L + vec2(0, -40), L + vec2(4, -28), L + vec2(4, -21), L + vec2(0, -17), L + vec2(-4, -21), L + vec2(-4, -28)]);
lamp.add(flame, inks::detail(LEDGER_INK, 0.8));
lamp.add(new_line(L + vec2(0, -17), L + vec2(0, -10)), inks::detail(LEDGER_INK, 0.8));
lamp.add(bg::rect(L.x - 24, L.y + 10, L.x + 24, L.y + 22), inks::contour(LEDGER_INK, 1.2));
lamp.add(bg::rect(L.x - 24, L.y + 10, L.x + 24, L.y + 22).hatch(1.8, #{ angle: [0.0] }), inks::fine(LEDGER_INK, 0.6));
for k in 0..14 {
	let a = -PI() / 2.0 + 2.0 * PI() * k / 14.0;
	let d = shapes::polar(a);
	lamp.add(new_line(L + vec2(0, -28) + d * (40.0 + 6.0 * chance::of(3, k, 1)), L + vec2(0, -28) + d * (60.0 + 16.0 * chance::of(3, k, 2))), inks::fine(LEDGER_SHADOW, 0.5));
}

let ghost = bg::backwards(story::ghost("ledger"), vec2(480, 1330), 520, 34.0, -0.03);

leaf.figures.add(words).add(ice).add(over).add(lamp).add(ghost);
journal_entry.add(bg::page(leaf));

// ==== copybook ====

// Night the third: the snow caught on her black velvet, as their mother
// taught them, every flake one of the drowned girl's snow letters, falling
// in order like a child writing: I AM THE ONE WHO SANG. ASK AUREL WHY SHE
// NEVER SINGS NOW. Pinned over the velvet's corner, the twins' copybook
// leaf from when they were nine: the snow letters of their two names (the
// seven she knows), the name-cipher rule with Sela's worked under it, the
// two signatures (Sela's written backwards, as she wrote then, with her
// left hand), and their drawing of the two of them from behind, holding
// hands, one pair of red mittens between them, Sela the left and Ione the
// right.

seed(131);

const COPYBOOK_INK = bg::ink();
const COPYBOOK_CHILD = "#4a4038";

let leaf = bg::leaf("copybook", 21);
bg::heading(leaf, story::night("copybook"), 0.625, story::ice_moon("copybook"));
let words = new_canvas();
words.add(bg::note(story::page_text("copybook"), vec2(110, 196), 980, 25.0));

// ---- the copybook leaf, pinned over the velvet's corner ----

let SLIP = vec2(116, 880);
const COPYBOOK_SW = 720.0;
const COPYBOOK_SH = 640.0;
const COPYBOOK_TILT = -0.022;
let slip_centre = SLIP + vec2(COPYBOOK_SW / 2.0, COPYBOOK_SH / 2.0);
// its left edge a little torn where it came out of the book
let edge = (0..=30).map(|j| vec2(SLIP.x + 3.0 * chance::either_way(7, j, 1) + 2.0 * (j % 2), SLIP.y + COPYBOOK_SH * j / 30.0));
let slip = shapes::closed([SLIP + vec2(COPYBOOK_SW, 0), SLIP + vec2(COPYBOOK_SW, COPYBOOK_SH)] + shapes::reversed(edge));
slip.rotate_around(slip_centre, COPYBOOK_TILT);

let page_bits = new_canvas();
let child = |text, at, size| { page_bits.add(write_line(text, at, bg::child_hand(size))); };
let child_block = |text, at, width, size| { page_bits.add(write_block(text, at, width, bg::child_hand(size)).canvas); };
let book = story::copybook();
// copybook ruling, faint, and a margin
let ruling = new_path().append((1..23).map(|k| new_line(SLIP + vec2(8, 28.0 * k + 6.0), SLIP + vec2(COPYBOOK_SW - 6, 28.0 * k + 6.0))));
page_bits.add(ruling, inks::fine("#a3b1bf", 0.42));
page_bits.add(new_line(SLIP + vec2(34, 6), SLIP + vec2(34, COPYBOOK_SH - 6)), inks::fine("#8496a8", 0.6));
child.call(book.title, SLIP + vec2(56, 58), 40.0);
child_block.call(book.snow, SLIP + vec2(56, 92), COPYBOOK_SW - 90, 22.0);
// the seven snow letters she knows, as their names
let known = [["SELA", 0.0], ["IONE", 344.0]];
for pair in known {
	for (ch, k) in pair[0].chars() {
		let c = SLIP + vec2(100.0 + pair[1] + 76.0 * k, 196.0);
		page_bits.add(bg::flake_ink(bg::flake(ch, c, 25.0, 0.08 * chance::either_way(3, k, 1)), COPYBOOK_CHILD, 1.5));
		page_bits.add(leaves::centred(ch.to_string(), c + vec2(0, 46), bg::child_hand(24.0)));
	}
}
child_block.call(book.cipher, SLIP + vec2(56, 284), COPYBOOK_SW - 90, 21.0);
// Sela's, worked under it
let plain = bg::ABC();
let keyed = story::key_alphabet(story::sister());
for k in 0..26 {
	let x = SLIP.x + 72.0 + 23.0 * k;
	page_bits.add(leaves::centred(plain.sub_string(k, 1), vec2(x, SLIP.y + 424), bg::child_hand(19.0)));
	page_bits.add(leaves::centred(keyed.sub_string(k, 1), vec2(x, SLIP.y + 454), bg::child_hand(19.0)));
}
page_bits.add(new_line(SLIP + vec2(60, 439), SLIP + vec2(670, 439)), inks::fine(COPYBOOK_CHILD, 0.6));
child.call("SELA", SLIP + vec2(56 + 23 * 26 + 14, 462), 15.0);

// the signatures: Sela's backwards, Ione's the right way round
let sig = |size| {
	let h = bg::her_hand(size);
	h.style = new_style(new_brush_style(COPYBOOK_CHILD, "Rough Ink", size * 0.04, #{ min_pressure: 0.45, max_pressure: 0.75, pressure_profile: "taper", color_jitter: 0.05 }),
		new_handwriting_style(#{ glyph_rotation_jitter: 0.07, glyph_position_jitter: [size * 0.04, size * 0.06], glyph_scale_jitter: 0.08, baseline_wander: size * 0.15 }));
	h
};
page_bits.add(bg::backwards_in(book.signed[0], SLIP + vec2(70, 520), 200, -0.04, sig.call(40.0)));
let ione = write_line(book.signed[1], vec2(0, 0), sig.call(40.0));
let ib = ione.bounds();
page_bits.add(ione.translate_by(SLIP + vec2(220, 526) - ib.min));

// their drawing: the two of them from behind, holding hands, on the ice
let D = SLIP + vec2(560, 600);
let doodle = new_canvas();
let pen = new_style(new_brush_style(COPYBOOK_CHILD, "Rough Ink", 1.5, #{ min_pressure: 0.5, max_pressure: 0.75, pressure_profile: "constant", color_jitter: 0.05 }), inks::hand(1, 1.2, 1.4));
let red = bg::red();
doodle.add(new_line(D + vec2(-150, 0), D + vec2(130, 0)), pen);
for g in [[-52.0, "SELA", -1.0], [52.0, "IONE", 1.0]] {
	let x = g[0];
	let c = D + vec2(x, -108);
	doodle.add(new_circle(c, 15.0), pen);
	// hair down the back, plaited
	for s in [-1.0, 1.0] {
		let plait = (0..=6).map(|j| c + vec2(s * (7.0 + (j % 2) * 3.0), 8.0 + 6.0 * j));
		doodle.add(new_polyline(plait), pen);
	}
	// a coat, wide at the hem
	doodle.add(shapes::closed([c + vec2(-13, 14), c + vec2(13, 14), c + vec2(26, 74), c + vec2(-26, 74)]), pen);
	doodle.add(new_line(c + vec2(0, 18), c + vec2(0, 74)), pen);
	// legs and boots
	for s in [-1.0, 1.0] {
		doodle.add(new_line(c + vec2(s * 9.0, 74), c + vec2(s * 9.0, 98)), pen);
		doodle.add(shapes::closed(shapes::ellipse_points(c + vec2(s * 11.0, 102), 7.0, 4.0, 12)), pen);
	}
	// the outer arm, its hand in a red mitten; the inner, bare, holding
	let side = g[2];
	let shoulder_out = c + vec2(side * 14.0, 20);
	let mitt = c + vec2(side * 34.0, 62);
	doodle.add(new_line(shoulder_out, mitt), pen);
	let mitten = shapes::closed([mitt + vec2(-6, -6), mitt + vec2(6, -6), mitt + vec2(7, 6), mitt + vec2(0, 11), mitt + vec2(-7, 6)]);
	let thumb = shapes::closed(shapes::ellipse_points(mitt + vec2(-side * 8.0, -1), 3.2, 4.5, 10));
	doodle.add(inks::solid(mitten.copy(), 1.1), inks::fill(red, 1.1));
	doodle.add(inks::solid(thumb.copy(), 1.1), inks::fill(red, 1.1));
	doodle.add(mitten, inks::detail(red, 1.0));
	doodle.add(thumb, inks::detail(red, 0.9));
	doodle.add(new_line(c + vec2(-side * 14.0, 20), D + vec2(0, -48)), pen);
	doodle.add(leaves::centred(g[1], D + vec2(x, 20), bg::child_hand(17.0)));
}
doodle.add(new_circle(D + vec2(0, -47), 4.0), pen);
// a child's snow over them
let stars = new_path();
for k in 0..6 {
	let at = D + vec2(-150 + 40 * chance::of(11, k, 1) + if k < 3 { 0.0 } else { 236.0 }, -150 + 90 * chance::of(11, k, 2));
	for a in [0.0, PI() / 3.0, 2.0 * PI() / 3.0] { stars.append(new_line(at - shapes::polar(a) * 8.0, at + shapes::polar(a) * 8.0)); }
}
doodle.add(stars, inks::detail(COPYBOOK_CHILD, 1.0));
page_bits.add(doodle);
page_bits.rotate_around(slip_centre, COPYBOOK_TILT);

// the leaf itself: its edge, its shadow, its pin
let slip_ink = new_canvas();
let shadow = shapes::closed([SLIP + vec2(COPYBOOK_SW, 8), SLIP + vec2(COPYBOOK_SW + 7, 14), SLIP + vec2(COPYBOOK_SW + 7, COPYBOOK_SH + 7), SLIP + vec2(14, COPYBOOK_SH + 7), SLIP + vec2(8, COPYBOOK_SH), SLIP + vec2(COPYBOOK_SW, COPYBOOK_SH)]);
shadow.rotate_around(slip_centre, COPYBOOK_TILT);
slip_ink.add(shadow.hatch(1.8, #{ angle: [0.8], roughness: 0.4 }), inks::fine(bg::shadow(), 0.7));
slip_ink.add(slip, inks::contour(COPYBOOK_INK, 1.0));
let pin = SLIP + vec2(COPYBOOK_SW / 2.0, 14);
slip_ink.add(new_line(pin + vec2(0, 0), pin + vec2(22, -30)), inks::detail(COPYBOOK_INK, 1.0));
slip_ink.add(new_circle(pin, 6.0).hatch(1.4, #{ angle: [0.7, 2.2] }), inks::fine(COPYBOOK_INK, 0.8));
slip_ink.add(new_circle(pin, 6.0), inks::detail(COPYBOOK_INK, 1.0));

// ---- the velvet, and her snow on it ----

let V0 = vec2(110, 352);
let V1 = vec2(1090, 884);
let vel_pts = (0..=40).map(|j| vec2(V0.x + (V1.x - V0.x) * j / 40.0, V0.y + 2.0 * chance::either_way(5, j, 1)));
for j in 0..=30 { vel_pts.push(vec2(V1.x + 2.0 * chance::either_way(5, j, 2), V0.y + (V1.y - V0.y) * j / 30.0)); }
for j in 0..=40 { vel_pts.push(vec2(V1.x - (V1.x - V0.x) * j / 40.0, V1.y + 2.0 * chance::either_way(5, j, 3))); }
for j in 0..=30 { vel_pts.push(vec2(V0.x + 2.0 * chance::either_way(5, j, 4), V1.y - (V1.y - V0.y) * j / 30.0)); }
let velvet = shapes::closed(vel_pts);

let lines = ["I AM THE ONE", "WHO SANG.", "ASK AUREL", "WHY SHE NEVER", "SINGS NOW."];
let snow = new_path();
for (line, k) in lines {
	let start = vec2(178.0 + 24.0 * chance::either_way(9, k, 1) + if k % 2 == 1 { 44.0 } else { 0.0 }, 404.0 + 102.0 * k);
	for f in bg::snow_line(line, start, vec2(68, 0), 40 + k) {
		snow.append(bg::flake_holes(bg::flake(f[0], f[1], 28.0, f[2]), 3.7));
	}
}
// a few flakes broken, fallen out of order, off the rows: none; the snow
// fell clean. Only a little loose down in the pile.
let lint = new_path().append((0..40).map(|k| {
	let p = vec2(V0.x + 20 + (V1.x - V0.x - 40) * chance::of(13, k, 1), V0.y + 20 + (V1.y - V0.y - 40) * chance::of(13, k, 2));
	new_circle(p, 0.9)
}));
let vel = new_canvas();
let holes = new_path().append(snow).append(slip).append(lint);
// the nap: laid aslant, heavier away from the candle, a soft fold of
// light across it
let base = velvet.hatch(1.7, #{ angle: [1.15], roughness: 0.25 });
base.erase_inside(holes, #{ fill_rule: "nonzero" });
let candle = vec2(300, 440);
let radii = [160.0, 260.0, 360.0, 480.0, 620.0, 780.0];
let widths = [0.62, 0.7, 0.78, 0.86, 0.94, 1.02, 1.1];
for k in 0..=radii.len() {
	let l = base.copy();
	if k < radii.len() { l.erase_outside(new_circle(candle, radii[k]), #{ fill_rule: "nonzero" }); }
	if k > 0 { l.erase_inside(new_circle(candle, radii[k - 1]), #{ fill_rule: "nonzero" }); }
	if l.is_empty { continue; }
	vel.add(l, new_style(new_brush_style(bg::glow([[0.0, bg::deep()], [0.45, "#101a2c"], [1.0, bg::night()]], candle, 900.0), "Mezzotint", widths[k], #{ min_pressure: 0.8, max_pressure: 0.95, pressure_profile: "constant" }), new_handwriting_style()));
}
// the fold: the pile turned to the light along a long diagonal
vel.add(velvet, inks::detail(bg::night(), 1.0));

let ghost = bg::backwards(story::ghost("copybook"), vec2(866, 960), 220, 27.0, 0.05);

leaf.figures.add(vel).add(words).add(slip_ink).add(page_bits).add(ghost);
journal_entry.add(bg::page(leaf));

// ==== face ====

// Night the fourth: she has come up under the Breather. Looked down on
// through the ice by lantern, in the Breather's ring of frost flowers: her
// face, upturned, eyes shut, lips parted, her hair spread about her in the
// water and frozen so; her left arm raised, its hand up against the ice in
// the red mitten, as though it were a window; her mark under her left eye,
// on our right as she looks up at us (the ice turns nothing round). From
// the corner of her mouth her last breath, frozen as it went out along the
// ice: four cells of her grandmother's dots, the first nearest her lips,
// IONE. Snow fallen on the ice over her, in her letters: FALL LOW RISE
// HIGH.

seed(141);

const FACE_INK = bg::ink();
const FACE_SHADOW = bg::shadow();

let leaf = bg::leaf("face", 36);
bg::heading(leaf, story::night("face"), 0.6875, story::ice_moon("face"));

let HOLE = vec2(600, 668);
const FACE_RH = 440.0;
let FC = vec2(592, 572);
const FACE_FS = 320.0;
const FACE_FT = -0.14;
let fp = |x, y| FC + (vec2(x, y) * FACE_FS).rotated(FACE_FT);
let curve = |list| { let pts = []; for q in list { pts.push(fp.call(q[0], q[1])); } shapes::curve(pts, 6) };
let breather = shapes::closed(shapes::ellipse_points(HOLE, FACE_RH, FACE_RH * 0.98, 120));

// ---- her face, bare in the black, and the ink on it ----

let face_list = [[0.0, -0.55], [0.17, -0.53], [0.27, -0.45], [0.32, -0.3], [0.335, -0.1], [0.315, 0.1], [0.26, 0.28], [0.17, 0.42], [0.07, 0.5], [0.0, 0.515],
	[-0.07, 0.5], [-0.17, 0.42], [-0.26, 0.28], [-0.315, 0.1], [-0.335, -0.1], [-0.32, -0.3], [-0.27, -0.45], [-0.17, -0.53]];
let face_pts = face_list.map(|q| fp.call(q[0], q[1]));
let face = new_curve(face_pts, #{ closed: true });
let neck = new_curve([fp.call(-0.12, 0.38), fp.call(0.12, 0.38), fp.call(0.125, 0.56), fp.call(0.17, 0.66), fp.call(0.0, 0.69), fp.call(-0.17, 0.66), fp.call(-0.125, 0.56)], #{ closed: true });
let parting = shapes::closed(curve.call([[-0.09, 0.262], [-0.04, 0.257], [0.0, 0.261], [0.04, 0.257], [0.09, 0.262], [0.04, 0.272], [0.0, 0.275], [-0.04, 0.272]]));

let ink = new_canvas();
let line = |list, style| { ink.add(new_polyline(curve.call(list)), style); };
let tube = |list, widths| { let pts = []; for q in list { pts.push(fp.call(q[0], q[1])); } new_tube(pts, widths) };
for sd in [-1.0, 1.0] {
	// the eye's socket, shadowed under the brow
	ink.add(new_curve([fp.call(sd * 0.04, -0.1), fp.call(sd * 0.12, -0.135), fp.call(sd * 0.23, -0.115), fp.call(sd * 0.25, -0.07), fp.call(sd * 0.2, -0.09), fp.call(sd * 0.12, -0.1), fp.call(sd * 0.06, -0.085)], #{ closed: true }).hatch(1.7, #{ angle: [FACE_FT + 0.9], roughness: 0.4 }), inks::fine(FACE_SHADOW, 0.55));
	// the shut eye: the lid's edge bowed down, long lashes, the crease above
	line.call([[sd * 0.055, -0.07], [sd * 0.1, -0.056], [sd * 0.15, -0.052], [sd * 0.2, -0.062], [sd * 0.232, -0.078]], inks::detail(FACE_INK, 1.6));
	let lashes = new_path().append((0..11).map(|k| {
		let t = 0.12 + 0.86 * k / 10.0;
		let x = sd * (0.055 + 0.177 * t);
		let y = -0.07 + 0.018 * (PI() * t).sin() + 0.008 * t;
		let tip = fp.call(x + sd * (0.006 + 0.03 * t * t), y + 0.026 + 0.004 * (PI() * t).sin());
		new_curve([fp.call(x, y), (fp.call(x, y) + tip) / 2.0 + vec2(sd * 0.6, 0.8), tip])
	}));
	ink.add(lashes, inks::fine(FACE_INK, 1.0));
	line.call([[sd * 0.06, -0.094], [sd * 0.13, -0.108], [sd * 0.21, -0.098], [sd * 0.235, -0.085]], inks::fine(FACE_INK, 0.7));
	// the brow, fine and arched
	ink.add(tube.call([[sd * 0.035, -0.145], [sd * 0.1, -0.172], [sd * 0.17, -0.178], [sd * 0.245, -0.152]], [1.6, 3.4, 2.4, 0.6]).hatch(0.9, #{ angle: [FACE_FT + 0.25] }), inks::fine(FACE_INK, 0.8));
	// cheekbone and the hollow under it
	ink.add(new_curve([fp.call(sd * 0.21, 0.02), fp.call(sd * 0.3, 0.0), fp.call(sd * 0.31, 0.12), fp.call(sd * 0.25, 0.24), fp.call(sd * 0.22, 0.14)], #{ closed: true }).hatch(2.2, #{ angle: [FACE_FT + 1.1], roughness: 0.5 }), inks::fine(FACE_SHADOW, 0.5));
}
// the nose: the bridge's shadow down the far side, the tip, the wings
ink.add(tube.call([[-0.03, -0.1], [-0.038, 0.0], [-0.05, 0.08], [-0.068, 0.13]], [0.8, 3.0, 4.0, 2.0]).hatch(1.6, #{ angle: [FACE_FT + 1.0] }), inks::fine(FACE_SHADOW, 0.6));
line.call([[-0.075, 0.125], [-0.062, 0.147], [-0.03, 0.152]], inks::detail(FACE_INK, 1.1));
line.call([[0.072, 0.125], [0.06, 0.147], [0.03, 0.152]], inks::detail(FACE_INK, 1.0));
line.call([[-0.022, 0.158], [0.0, 0.162], [0.022, 0.158]], inks::fine(FACE_INK, 0.7));
for sd in [-1.0, 1.0] { ink.add(inks::solid(shapes::closed(shapes::ellipse_points(fp.call(sd * 0.035, 0.152), 3.4, 1.8, 10)), 0.9), inks::fill(FACE_INK, 0.9)); }
// the philtrum, faint
line.call([[-0.016, 0.168], [-0.02, 0.21], [-0.024, 0.236]], inks::fine(FACE_SHADOW, 0.5));
line.call([[0.016, 0.168], [0.02, 0.21], [0.024, 0.236]], inks::fine(FACE_SHADOW, 0.5));
// the lips, parted: the bow of the upper, the full lower, their shade
line.call([[-0.112, 0.262], [-0.065, 0.238], [-0.026, 0.228], [0.0, 0.237], [0.026, 0.228], [0.065, 0.238], [0.112, 0.262]], inks::detail(FACE_INK, 1.2));
line.call([[-0.088, 0.278], [-0.045, 0.306], [0.0, 0.315], [0.045, 0.306], [0.088, 0.278]], inks::detail(FACE_INK, 0.9));
ink.add(shapes::closed(curve.call([[-0.12, 0.261], [-0.06, 0.243], [0.0, 0.246], [0.06, 0.243], [0.12, 0.261], [0.05, 0.258], [0.0, 0.26], [-0.05, 0.258]])).hatch(1.3, #{ angle: [FACE_FT + 0.7] }), inks::fine(FACE_SHADOW, 0.7));
ink.add(shapes::closed(curve.call([[-0.095, 0.276], [0.0, 0.276], [0.095, 0.276], [0.05, 0.296], [0.0, 0.303], [-0.05, 0.296]])).hatch(1.8, #{ angle: [FACE_FT + 0.7] }), inks::fine(FACE_SHADOW, 0.55));
line.call([[-0.04, 0.345], [0.0, 0.352], [0.04, 0.345]], inks::fine(FACE_SHADOW, 0.7));
// her mark, under her left eye: on our right, as she looks up at us
let MARK = fp.call(0.16, 0.03);
ink.add(inks::solid(new_circle(MARK, 4.2), 0.9), inks::fill(FACE_INK, 0.9));
// the far side of her face and her jaw in the lantern's shadow
ink.add(face.hatch(2.8, #{ angle: [FACE_FT + 1.0], roughness: 0.6 }).erase_inside(shapes::closed(shapes::ellipse_points(fp.call(0.07, 0.02), FACE_FS * 0.31, FACE_FS * 0.56, 40)).rotate_around(fp.call(0.07, 0.02), FACE_FT), #{ fill_rule: "nonzero" }), inks::fine(FACE_SHADOW, 0.45));
line.call([[-0.27, 0.27], [-0.17, 0.42], [-0.07, 0.5], [0.0, 0.515]], inks::fine(FACE_INK, 0.8));
ink.add(neck.hatch(2.2, #{ angle: [FACE_FT + 1.0], roughness: 0.6 }).erase_inside(shapes::closed(shapes::ellipse_points(fp.call(0.06, 0.52), FACE_FS * 0.085, FACE_FS * 0.14, 20)), #{ fill_rule: "nonzero" }), inks::fine(FACE_SHADOW, 0.5));
line.call([[-0.06, 0.43], [-0.02, 0.46], [0.04, 0.45]], inks::fine(FACE_SHADOW, 0.55));
ink.add(neck.hatch(1.4, #{ angle: [FACE_FT + 0.2], roughness: 0.6 }).erase_outside(shapes::closed([fp.call(-0.3, 0.58), fp.call(0.3, 0.58), fp.call(0.3, 0.8), fp.call(-0.3, 0.8)]), #{ fill_rule: "nonzero" }), inks::fine(bg::deep(), 0.85));
// the hairline, the parting, the strands over her brow
line.call([[0.0, -0.545], [0.01, -0.5], [0.0, -0.46]], inks::fine(FACE_INK, 0.8));
for q in [[-0.02, -0.5, -0.16, -0.47, -0.28, -0.36, -0.33, -0.16], [0.02, -0.5, 0.17, -0.47, 0.28, -0.35, 0.33, -0.15], [-0.05, -0.49, -0.2, -0.42, -0.3, -0.26, -0.335, -0.05], [0.05, -0.49, 0.21, -0.42, 0.31, -0.25, 0.336, -0.04]] {
	line.call([[q[0], q[1]], [q[2], q[3]], [q[4], q[5]], [q[6], q[7]]], inks::fine(FACE_INK, 0.75));
}

// ---- her hair, spread about her in the water and frozen so ----

let hair = new_path();
let strands = new_path();
let BRAILLE_AT = fp.call(-0.56, 0.3);
let clear_of = BRAILLE_AT + vec2(-60, 10);
for c in 0..44 {
	// from the parting, round the face to below the jaw on both sides
	let side = if c < 22 { -1.0 } else { 1.0 };
	let u = (c % 22 + 0.5 + 0.3 * chance::either_way(17, c, 1)) / 22.0;
	let at = -PI() / 2.0 + side * (0.15 + 2.05 * u);
	let root = fp.call(0.29 * at.cos(), -0.1 + 0.45 * at.sin());
	let away = vec2(at.cos() * 1.15, at.sin() * 0.9).normalized().rotated(FACE_FT);
	let th = away.y.atan(away.x) + side * 0.35 * (1.0 - u);
	let curl = side * (0.5 + 0.9 * chance::of(17, c, 2)) * if chance::of(17, c, 3) > 0.3 { 1.0 } else { -1.0 };
	let len = FACE_FS * (0.62 + 0.8 * chance::of(17, c, 4));
	let waves = 1.5 + 1.5 * chance::of(17, c, 5);
	let phase = 6.0 * chance::of(17, c, 6);
	let w0 = 12.0 + 14.0 * chance::of(17, c, 7);
	let pts = [root];
	let p = root;
	let n = 26;
	for j in 1..=n {
		let t = j / n.to_float();
		let a = th + curl * t * t + 0.55 * (waves * PI() * t + phase).sin() * (0.25 + t);
		p += shapes::polar(a) * (len / n);
		pts.push(p);
	}
	let crosses = false;
	for q in pts { if (q - clear_of).length() < 112.0 { crosses = true; } }
	if crosses { continue; }
	let widths = (0..=n).map(|j| {
		let t = j / n.to_float();
		0.5 + w0 * (1.0 - t) ** 0.9 * (0.75 + 0.25 * (t * 9.0 + c).sin())
	});
	hair.append(new_tube(pts, widths));
	// its strands, drawn down the lit lock
	for d in [-0.32, 0.0, 0.3] { strands.append(new_polyline(shapes::offset(pts, w0 * d * 0.5).extract(1, 20))); }
	// a wisp or two off its end
	for k in 0..2 {
		let q = pts[n - 4 - k * 3];
		let a = th + curl + 0.6 * chance::either_way(19, c * 3 + k, 1);
		let wisp = [q];
		let r = q;
		for j in 1..=8 { r += shapes::polar(a + 0.5 * (j * 0.7 + k).sin()) * (len * 0.04); wisp.push(r); }
		let ok = true;
		for q2 in wisp { if (q2 - clear_of).length() < 112.0 { ok = false; } }
		if ok { hair.append(shapes::sliver(wisp, 2.2)); }
	}
}

// ---- her left arm raised, its hand against the ice in the red mitten ----

let HAND = fp.call(0.86, -0.18);
let HT = FACE_FT - 0.12;
let hp = |x, y| HAND + (vec2(x, y) * FACE_FS).rotated(HT);
let mitten = new_curve([hp.call(-0.085, 0.12), hp.call(-0.1, -0.02), hp.call(-0.09, -0.13), hp.call(-0.04, -0.19), hp.call(0.03, -0.19), hp.call(0.085, -0.13), hp.call(0.1, -0.02), hp.call(0.09, 0.12)], #{ closed: true });
let thumb = new_curve([hp.call(-0.085, 0.07), hp.call(-0.16, 0.0), hp.call(-0.2, -0.07), hp.call(-0.17, -0.1), hp.call(-0.12, -0.05), hp.call(-0.09, -0.02)], #{ closed: true });
let cuff = shapes::closed([hp.call(-0.1, 0.11), hp.call(0.1, 0.11), hp.call(0.11, 0.2), hp.call(-0.11, 0.2)]);
let red_ink = new_canvas();
let RED = bg::red();
red_ink.add(inks::solid(new_path().append(mitten).append(thumb), 1.0), inks::fill(RED, 1.0));
red_ink.add(inks::solid(cuff.copy(), 1.3), inks::fill(RED, 1.3));
let knit = new_path();
for r in 0..8 { for c in 0..5 {
	let at = hp.call(-0.07 + 0.035 * c, -0.14 + 0.032 * r);
	knit.append(new_polyline([at + vec2(-2.6, -2.0).rotated(HT), at + vec2(0, 2.2).rotated(HT), at + vec2(2.6, -2.0).rotated(HT)]));
} }
red_ink.add(knit, inks::fine("#4d0d0a", 0.6));
for k in 0..7 { red_ink.add(new_line(hp.call(-0.1 + 0.033 * k, 0.115), hp.call(-0.105 + 0.035 * k, 0.195)), inks::fine("#4d0d0a", 0.7)); }
red_ink.add(mitten, inks::detail(FACE_INK, 1.0));
red_ink.add(thumb, inks::detail(FACE_INK, 1.0));
red_ink.add(cuff, inks::detail(FACE_INK, 1.0));
// her coat: dark stuff in the dark, only the lantern on its edges, its
// collar's fur, the folds of the sleeve
let coat = new_path();
let rimlit = |list, w| { let pts = []; for q in list { pts.push(fp.call(q[0], q[1])); } coat.append(shapes::sliver(shapes::curve(pts, 6), w)); };
rimlit.call([[-0.17, 0.66], [-0.36, 0.71], [-0.56, 0.8], [-0.7, 0.98]], 5.0);
rimlit.call([[0.17, 0.66], [0.3, 0.69], [0.42, 0.66], [0.5, 0.58]], 4.6);
rimlit.call([[0.53, 0.5], [0.62, 0.3], [0.72, 0.1], [0.79, 0.0]], 4.0);
rimlit.call([[0.66, 0.6], [0.76, 0.35], [0.86, 0.12], [0.93, 0.02]], 3.2);
rimlit.call([[-0.3, 0.86], [-0.24, 1.02], [-0.25, 1.2]], 2.6);
rimlit.call([[0.22, 0.84], [0.3, 1.0], [0.28, 1.16]], 2.4);
for k in 0..26 {
	let t = k / 25.0;
	let at = fp.call(-0.46 + 0.92 * t, 0.66 + 0.06 * (PI() * t).sin() * -1.0 + 0.1 * (2.0 * t - 1.0).abs());
	let d = vec2(chance::either_way(27, k, 1) * 0.4, 1.0).normalized().rotated(FACE_FT);
	coat.append(shapes::sliver([at, at + d * 6.0, at + d * (10.0 + 8.0 * chance::of(27, k, 2))], 2.4));
}
let coat_ink = new_canvas();
// where the mitten presses the ice, a rim of frost
let press = new_path().append((0..34).map(|k| {
	let a = 2.0 * PI() * k / 34.0;
	let at = HAND + vec2(a.cos() * FACE_FS * 0.2, a.sin() * FACE_FS * 0.26).rotated(HT) + vec2(0, -FACE_FS * 0.01);
	bg::frost_w(at, a + HT, 10.0 + 10.0 * chance::of(23, k, 1), 1, 80 + k, 1.8)
}));

// ---- her last breath: grandmother's dots, the first by her lips ----

let breath = new_path();
let word = story::last_breath();
for (ch, k) in word.chars() {
	let top = BRAILLE_AT + vec2(-46.0 * k, -12.0);
	for d in bg::braille_dots(ch) {
		let col = if d <= 3 { 0.0 } else { 1.0 };
		let row = ((d - 1) % 3).to_float();
		let at = top + vec2(col * 13.0, row * 13.0) + vec2(chance::either_way(29, k * 7 + d, 1), chance::either_way(29, k * 7 + d, 2)) * 0.6;
		breath.append(shapes::closed(shapes::ellipse_points(at, 4.2, 3.8, 12)));
	}
}
let mouth = fp.call(-0.12, 0.266);
for k in 0..8 {
	let t = k / 7.0;
	let at = mouth + (BRAILLE_AT + vec2(26, 2) - mouth) * t + vec2(0, -7.0 * (PI() * t).sin());
	breath.append(new_circle(at, 1.0 + 0.7 * t));
}

// ---- the ice over her ----

let snow = new_path().append((bg::snow_line("FALL LOW", vec2(388, 1006), vec2(56, 0), 61)).map(|f| bg::flake_holes(bg::flake(f[0], f[1], 21.0, f[2]), 3.5)));
for f in bg::snow_line("RISE HIGH", vec2(366, 1082), vec2(56, 0), 62) { snow.append(bg::flake_holes(bg::flake(f[0], f[1], 21.0, f[2]), 3.5)); }
let flowers = new_path().append((0..58).map(|k| {
	let a = 2.0 * PI() * (k + 0.4 * chance::of(4, k, 1)) / 58.0;
	let at = HOLE + vec2(a.cos() * (FACE_RH - 4.0), a.sin() * (FACE_RH - 4.0) * 0.98);
	bg::frost_w(at, a + PI() + 0.5 * chance::either_way(4, k, 2), 22.0 + 26.0 * chance::of(4, k, 3), 1, 300 + k, 2.2)
}));
let cracks = bg::cracks(HOLE + vec2(270, 300), 4, 170.0, 19, -2.6, 1.4);
cracks.append(bg::cracks(HOLE + vec2(-340, -140), 3, 120.0, 20, -0.6, 1.2));

let holes = new_path().append(face).append(neck).append(hair).append(mitten).append(thumb).append(cuff)
	.append(coat).append(press).append(breath).append(snow).append(flowers).append(cracks);
holes.erase_inside(parting, #{ fill_rule: "nonzero" });
let black = new_canvas();
black.add(bg::dark_about(breather, holes, FC + vec2(30, 30), 0.92, [190.0, 235.0, 280.0, 325.0, 370.0, 410.0], [0.3, 0.38, 0.46, 0.55, 0.64, 0.74, 0.84], bg::ice_glow(FC, 540.0), 1.7));
black.add(parting.hatch(1.1, #{ angle: [0.0] }), inks::fine(bg::night(), 0.9));
let rim = new_canvas();
rim.add(strands, inks::fine(FACE_SHADOW, 0.45));
rim.add(breather, inks::contour(FACE_INK, 1.3));
rim.add(shapes::closed(shapes::ellipse_points(HOLE, FACE_RH + 7.0, (FACE_RH + 7.0) * 0.98, 120)), inks::fine(FACE_INK, 0.7));

// ---- the words ----

let words = new_canvas();
words.add(bg::note(story::page_text("face"), vec2(110, 1150), 980, 26.0));
let ghost = bg::backwards(story::ghost("face"), vec2(700, 1420), 380, 30.0, -0.03);

leaf.figures.add(black).add(coat_ink).add(ink).add(red_ink).add(rim).add(words).add(ghost);
journal_entry.add(bg::page(leaf));

// ==== singing ====

// Night the fifth: the singing ice. The Glass cut through as an engraver
// shows a mine or a well: above, the sky, the waning moon low over the far
// shore and her small figure against it, skating; then the ice itself, a
// slab with its cracks and bubbles; then the black water under it, and in
// it the three voices she heard, high, middle and low, each a thread of
// light at its depth, and the light swimming under her blades through them,
// down and up and down, as if it were the one singing (the ledger's FOLLOW
// HER; the snow's FALL LOW RISE HIGH). Under it the letters each voice
// sang, as she wrote them down: read as the light swims, they say she
// wears my name and my ring; look in her glass. In the other hand: in any
// glass she has my face.

seed(151);

const SINGING_INK = bg::ink();
const SINGING_NIGHT = bg::night();

let secrets = chain("black_glass").run();
let sung = secrets.text("song.cipher_text");

let leaf = bg::leaf("singing", 41);
bg::heading(leaf, story::night("singing"), 0.75, story::ice_moon("singing"));

const SINGING_X0 = 110.0;
const SINGING_X1 = 1090.0;
const SINGING_Y0 = 200.0;
const SINGING_SURFACE = 506.0;
const SINGING_UNDER = 548.0;
const SINGING_Y1 = 930.0;
let DEPTHS = [630.0, 742.0, 854.0];
let SKATER = vec2(790, SINGING_SURFACE);
let MOON = vec2(806, 420);
const SINGING_RM = 44.0;
let ORB = vec2(790, 742);

// ---- the sky, the moon low over the far shore, her against it ----

let sky = bg::rect(SINGING_X0, SINGING_Y0, SINGING_X1, SINGING_SURFACE);
let ridge = (0..=70).map(|j| {
	let x = SINGING_X0 + (SINGING_X1 - SINGING_X0) * j / 70.0;
	vec2(x, SINGING_SURFACE - 16.0 - 14.0 * (x * 0.009 + 0.4).sin() - 8.0 * (x * 0.031).sin())
});
let shore = shapes::closed([vec2(SINGING_X0, SINGING_SURFACE)] + ridge + [vec2(SINGING_X1, SINGING_SURFACE)]);
let pines = new_path();
for k in 0..52 {
	let x = SINGING_X0 + 10.0 + (SINGING_X1 - SINGING_X0 - 20.0) * chance::of(7, k, 1);
	if (x - SKATER.x).abs() < 50.0 { continue; }
	let base = ridge[((x - SINGING_X0) / (SINGING_X1 - SINGING_X0) * 70.0).to_int()].y + 3.0;
	let h = 18.0 + 30.0 * chance::of(7, k, 2);
	let w = h * 0.22;
	pines.append(shapes::closed([vec2(x - w, base), vec2(x - w * 0.5, base - h * 0.45), vec2(x - w * 0.8, base - h * 0.45), vec2(x, base - h), vec2(x + w * 0.8, base - h * 0.45), vec2(x + w * 0.5, base - h * 0.45), vec2(x + w, base)]));
}
let moon = art::moon(MOON, SINGING_RM, 0.75);
let stars = new_path();
for k in 0..110 {
	let p = vec2(SINGING_X0 + 8 + (SINGING_X1 - SINGING_X0 - 16) * chance::of(21, k, 1), SINGING_Y0 + 8 + (SINGING_SURFACE - SINGING_Y0 - 70) * chance::of(21, k, 2));
	if (p - MOON).length() < SINGING_RM + 30.0 { continue; }
	stars.append(new_circle(p, if chance::of(21, k, 3) > 0.88 { 1.9 } else { 1.15 }));
}
let night = new_canvas();
night.add(bg::dark_about(sky, new_path().append(moon.lit).append(stars), MOON, 0.8, [SINGING_RM + 20.0, SINGING_RM + 60.0, SINGING_RM + 130.0, SINGING_RM + 230.0, SINGING_RM + 380.0], [0.3, 0.42, 0.54, 0.66, 0.78, 0.88], bg::glow([[0.0, bg::glacier()], [0.25, bg::deep()], [0.7, SINGING_NIGHT]], MOON, 700.0), 1.75));
let shore_ink = new_canvas();
shore_ink.add(engraving::mass(new_path().append(shore).append(pines), new_path(), SINGING_NIGHT, 1.2));
// her: small, skating, one arm out, against the moon
let s = SKATER;
let figure = new_canvas();
let body = shapes::closed([s + vec2(-6, -30), s + vec2(-2, -50), s + vec2(6, -50), s + vec2(13, -28), s + vec2(18, -14), s + vec2(-10, -16)]);
figure.add(engraving::mass(body, new_path(), SINGING_INK, 0.9));
figure.add(inks::solid(new_circle(s + vec2(2, -56), 5.6), 0.8), inks::fill(SINGING_INK, 0.8));
figure.add(new_polyline([s + vec2(2, -46), s + vec2(-14, -40), s + vec2(-26, -42)]), inks::contour(SINGING_INK, 2.2));
figure.add(new_polyline([s + vec2(5, -46), s + vec2(16, -38), s + vec2(24, -30)]), inks::contour(SINGING_INK, 2.0));
figure.add(new_polyline([s + vec2(-2, -16), s + vec2(-6, -6), s + vec2(-6, -1)]), inks::contour(SINGING_INK, 2.2));
figure.add(new_polyline([s + vec2(8, -16), s + vec2(22, -9), s + vec2(32, -10)]), inks::contour(SINGING_INK, 2.2));
figure.add(new_line(s + vec2(-14, 0), s + vec2(2, 0)), inks::detail(SINGING_INK, 1.4));
figure.add(new_line(s + vec2(26, -7), s + vec2(40, -12)), inks::detail(SINGING_INK, 1.4));
figure.add(new_polyline([s + vec2(-2, -60), s + vec2(-12, -54), s + vec2(-20, -56)]), inks::detail(SINGING_INK, 1.2));
figure.add(moon.outline, inks::detail(SINGING_INK, 0.8));

// ---- the ice, in section ----

let slab = bg::rect(SINGING_X0, SINGING_SURFACE, SINGING_X1, SINGING_UNDER);
let slab_holes = new_path();
slab_holes.append(bg::rect(SINGING_X0, SINGING_SURFACE, SINGING_X1, SINGING_SURFACE + 3.4));
for k in 0..30 {
	let x = SINGING_X0 + 20 + (SINGING_X1 - SINGING_X0 - 40) * chance::of(31, k, 1);
	let pts = [vec2(x, SINGING_SURFACE + 3)];
	let p = pts[0];
	for j in 0..5 { p += vec2(4.0 * chance::either_way(31, k * 5 + j, 2), (SINGING_UNDER - SINGING_SURFACE) / 5.0 * (0.4 + 0.8 * chance::of(31, k * 5 + j, 3))); pts.push(p); }
	if chance::of(31, k, 4) > 0.45 { slab_holes.append(shapes::sliver(pts.extract(0, 3 + (chance::of(31, k, 5) * 3.0).to_int()), 2.0)); }
}
slab_holes.append(bg::bubbles(slab, new_path(), 70, 1.8, 33));
let ice_ink = new_canvas();
ice_ink.add(bg::dark_about(slab, slab_holes, ORB, 0.4, [120.0, 260.0, 420.0], [0.3, 0.38, 0.46, 0.54], bg::ice_glow(ORB, 700.0), 1.6));

// ---- the water under it: the three voices, the light swimming ----

let water = bg::rect(SINGING_X0, SINGING_UNDER, SINGING_X1, SINGING_Y1);
let lit = new_path();
// the voices: each a thread of light at its depth, trembling as it sings
for (y, k) in DEPTHS {
	let pts = (0..=120).map(|j| {
		let x = SINGING_X0 + 150.0 + (SINGING_X1 - SINGING_X0 - 170.0) * j / 120.0;
		vec2(x, y + (1.6 + k * 0.6) * (x * (0.09 - 0.022 * k) + k).sin())
	});
	for j in 0..12 { lit.append(shapes::sliver(pts.extract(j * 10, 11), 2.4)); }
}
for (name, k) in ["HIGH", "MIDDLE", "LOW"] { lit.append(bg::scratched(name, vec2(SINGING_X0 + 74, DEPTHS[k]), 20.0, 3.2, 0.0)); }
// the light's way: from high down to low and up again, and on, to under
// her blades; its trail brighter as it comes
let way = [];
let xs = SINGING_X0 + 170.0;
let step = (ORB.x - xs) / 6.5;
for j in 0..=6 { way.push(vec2(xs + step * j, if j % 2 == 0 { DEPTHS[0] } else { DEPTHS[2] })); }
way.push(ORB);
let trail = shapes::curve(way, 14);
let tn = trail.len();
for j in 0..tn - 1 {
	let t = j / tn.to_float();
	if j % 4 == 0 { lit.append(new_circle(trail[j], 2.0 + 2.6 * t * t)); }
	lit.append(shapes::sliver([trail[j], (trail[j] + trail[j + 1]) / 2.0, trail[j + 1]], 2.0 + 1.6 * t));
}
// the light itself, and the rays off it
lit.append(new_circle(ORB, 15.0));
for k in 0..16 {
	let a = 2.0 * PI() * (k + 0.3 * chance::of(37, k, 1)) / 16.0;
	let d = shapes::polar(a);
	let len = 28.0 + 30.0 * chance::of(37, k, 2);
	lit.append(shapes::sliver([ORB + d * 18.0, ORB + d * (18.0 + len * 0.5), ORB + d * (18.0 + len)], 2.6));
}
lit.append(bg::bubbles(water, new_path().append(new_circle(ORB, 90.0)), 40, 2.0, 39));
let deep = new_canvas();
deep.add(bg::dark_about(water, lit, ORB, 0.7, [36.0, 80.0, 150.0, 260.0, 420.0], [0.3, 0.4, 0.52, 0.64, 0.76, 0.86], bg::ice_glow(ORB, 640.0), 1.7));

let frame = new_canvas();
frame.add(bg::rect(SINGING_X0, SINGING_Y0, SINGING_X1, SINGING_Y1), inks::contour(SINGING_INK, 1.5));
frame.add(bg::rect(SINGING_X0 - 7, SINGING_Y0 - 7, SINGING_X1 + 7, SINGING_Y1 + 7), inks::fine(SINGING_INK, 0.7));
frame.add(new_line(vec2(SINGING_X0, SINGING_UNDER), vec2(SINGING_X1, SINGING_UNDER)), inks::fine(SINGING_INK, 0.7));

// ---- what each voice sang, as she wrote it down ----

let words = new_canvas();
words.add(bg::note(story::page_text("singing"), vec2(110, 966), 980, 26.0));
let counts = [0, 0, 0];
let n = sung.len();
for i in 0..n { let r = i % 4; let rail = if r == 0 { 0 } else if r == 2 { 2 } else { 1 }; counts[rail] += 1; }
let rows = [];
let at = 0;
for k in 0..3 { rows.push(sung.sub_string(at, counts[k])); at += counts[k]; }
for (name, k) in ["high", "middle", "low"] {
	let y = 1184.0 + 82.0 * k;
	let label = write_line(name, vec2(0, 0), bg::her_hand(28.0));
	let lb = label.bounds();
	words.add(label.translate_by(vec2(230 - lb.max.x, y - lb.max.y)));
	words.add(new_line(vec2(250, y + 6), vec2(1090, y + 6)), inks::fine(bg::shadow(), 0.6));
	for (ch, j) in rows[k].chars() {
		words.add(leaves::centred(ch.to_string(), vec2(276.0 + 44.0 * j, y - 14.0), bg::label_hand(30.0)));
	}
}
let ghost = bg::backwards(story::ghost("singing"), vec2(690, 1440), 380, 30.0, -0.04);

leaf.figures.add(night).add(shore_ink).add(ice_ink).add(deep).add(frame).add(figure).add(words).add(ghost);
journal_entry.add(bg::page(leaf));

// ==== glass ====

// Night the sixth: the glass Aurel silvered for their wedding, a Varn
// mirror in a border of etched glass, snow stars cut in it; in it, by one
// candle, the face she drew exactly as it showed her, to prove she is who
// she has always been. It is the drowned girl's face, line for line, her
// mark on our right; but it is drawn from a glass, so on her it is under
// her right eye: Ione's. One garnet at her ear (the other is in the ice, at
// D4). On the glass, written in a breath, in the other hand: this is my
// face. On the dresser the candle, and in the drawer the red mitten, the
// right one, Ione's half of the pair.

seed(161);

const GLASS_INK = bg::ink();
const GLASS_NIGHT = bg::night();
const GLASS_SHADOW = bg::shadow();

let leaf = bg::leaf("glass", 51);
bg::heading(leaf, story::night("glass"), 0.8125, story::ice_moon("glass"));

let M = vec2(600, 606);
const GLASS_RX = 262.0;
const GLASS_RY = 352.0;
let FC = vec2(600, 576);
const GLASS_FS = 300.0;
const GLASS_FT = 0.0;
let fp = |x, y| FC + (vec2(x, y) * GLASS_FS).rotated(GLASS_FT);
let curve = |list| { let pts = []; for q in list { pts.push(fp.call(q[0], q[1])); } shapes::curve(pts, 6) };
let glass = shapes::closed(shapes::ellipse_points(M, GLASS_RX, GLASS_RY, 120));

// ---- her face, as the glass showed it: the drowned girl's, line for line ----

let face_list = [[0.0, -0.55], [0.17, -0.53], [0.27, -0.45], [0.32, -0.3], [0.335, -0.1], [0.315, 0.1], [0.26, 0.28], [0.17, 0.42], [0.07, 0.5], [0.0, 0.515],
	[-0.07, 0.5], [-0.17, 0.42], [-0.26, 0.28], [-0.315, 0.1], [-0.335, -0.1], [-0.32, -0.3], [-0.27, -0.45], [-0.17, -0.53]];
let face_pts = face_list.map(|q| fp.call(q[0], q[1]));
let face = new_curve(face_pts, #{ closed: true });
let neck = new_curve([fp.call(-0.13, 0.38), fp.call(0.13, 0.38), fp.call(0.14, 0.62), fp.call(0.0, 0.66), fp.call(-0.14, 0.62)], #{ closed: true });
let ink = new_canvas();
let line = |list, style| { ink.add(new_polyline(curve.call(list)), style); };
let tube = |list, widths| { let pts = []; for q in list { pts.push(fp.call(q[0], q[1])); } new_tube(pts, widths) };
let eye_holes = new_path();
for sd in [-1.0, 1.0] {
	ink.add(new_curve([fp.call(sd * 0.04, -0.1), fp.call(sd * 0.12, -0.135), fp.call(sd * 0.23, -0.115), fp.call(sd * 0.25, -0.07), fp.call(sd * 0.2, -0.1), fp.call(sd * 0.12, -0.112), fp.call(sd * 0.06, -0.095)], #{ closed: true }).hatch(1.7, #{ angle: [0.9], roughness: 0.4 }), inks::fine(GLASS_SHADOW, 0.55));
	// open, looking out of the glass at whoever looks in
	let e = art::eye(fp.call(sd * 0.142, -0.066), GLASS_FS * 0.175, #{ seed: if sd < 0.0 { 11 } else { 12 }, openness: 0.3, gaze: 0.05, gaze_angle: PI() / 2.0, messiness: 0.12 });
	ink.add(e.lines, inks::detail(GLASS_INK, 0.9));
	ink.add(e.rim, inks::fine(bg::glacier(), max(e.iris_radius / 8.0, 0.5)));
	ink.add(inks::solid(new_circle(fp.call(sd * 0.142, -0.064), e.iris_radius * 0.36), 0.8), inks::fill(GLASS_NIGHT, 0.8));
	ink.add(new_curve([fp.call(sd * 0.07, -0.086), fp.call(sd * 0.14, -0.1), fp.call(sd * 0.215, -0.082)]), inks::fine(GLASS_INK, 0.6));
	ink.add(tube.call([[sd * 0.035, -0.145], [sd * 0.1, -0.172], [sd * 0.17, -0.178], [sd * 0.245, -0.152]], [1.6, 3.4, 2.4, 0.6]).hatch(0.9, #{ angle: [0.25] }), inks::fine(GLASS_INK, 0.8));
	ink.add(new_curve([fp.call(sd * 0.21, 0.02), fp.call(sd * 0.3, 0.0), fp.call(sd * 0.31, 0.12), fp.call(sd * 0.25, 0.24), fp.call(sd * 0.22, 0.14)], #{ closed: true }).hatch(2.2, #{ angle: [1.1], roughness: 0.5 }), inks::fine(GLASS_SHADOW, 0.5));
}
ink.add(tube.call([[0.03, -0.1], [0.038, 0.0], [0.05, 0.08], [0.068, 0.13]], [0.8, 3.0, 4.0, 2.0]).hatch(1.6, #{ angle: [1.0] }), inks::fine(GLASS_SHADOW, 0.6));
line.call([[-0.075, 0.125], [-0.062, 0.147], [-0.03, 0.152]], inks::detail(GLASS_INK, 1.0));
line.call([[0.072, 0.125], [0.06, 0.147], [0.03, 0.152]], inks::detail(GLASS_INK, 1.1));
line.call([[-0.022, 0.158], [0.0, 0.162], [0.022, 0.158]], inks::fine(GLASS_INK, 0.7));
for sd in [-1.0, 1.0] { ink.add(inks::solid(shapes::closed(shapes::ellipse_points(fp.call(sd * 0.035, 0.152), 3.2, 1.7, 10)), 0.9), inks::fill(GLASS_INK, 0.9)); }
line.call([[-0.016, 0.168], [-0.02, 0.21], [-0.024, 0.236]], inks::fine(GLASS_SHADOW, 0.5));
line.call([[0.016, 0.168], [0.02, 0.21], [0.024, 0.236]], inks::fine(GLASS_SHADOW, 0.5));
// the mouth, shut
line.call([[-0.112, 0.262], [-0.065, 0.238], [-0.026, 0.228], [0.0, 0.237], [0.026, 0.228], [0.065, 0.238], [0.112, 0.262]], inks::detail(GLASS_INK, 1.0));
line.call([[-0.115, 0.264], [-0.05, 0.268], [0.0, 0.272], [0.05, 0.268], [0.115, 0.264]], inks::detail(GLASS_INK, 1.2));
line.call([[-0.088, 0.278], [-0.045, 0.306], [0.0, 0.315], [0.045, 0.306], [0.088, 0.278]], inks::fine(GLASS_INK, 0.9));
ink.add(shapes::closed(curve.call([[-0.11, 0.262], [-0.06, 0.243], [0.0, 0.246], [0.06, 0.243], [0.11, 0.262], [0.05, 0.264], [0.0, 0.266], [-0.05, 0.264]])).hatch(1.3, #{ angle: [0.7] }), inks::fine(GLASS_SHADOW, 0.7));
ink.add(shapes::closed(curve.call([[-0.088, 0.276], [0.0, 0.276], [0.088, 0.276], [0.05, 0.296], [0.0, 0.303], [-0.05, 0.296]])).hatch(1.8, #{ angle: [0.7] }), inks::fine(GLASS_SHADOW, 0.55));
line.call([[-0.04, 0.345], [0.0, 0.352], [0.04, 0.345]], inks::fine(GLASS_SHADOW, 0.7));
// the mark: on our right, as on the drowned girl's
ink.add(inks::solid(new_circle(fp.call(0.16, 0.03), 3.9), 0.9), inks::fill(GLASS_INK, 0.9));
// the candle is on our left: the far side of her face in its shadow
ink.add(face.hatch(2.8, #{ angle: [1.0], roughness: 0.6 }).erase_inside(shapes::closed(shapes::ellipse_points(fp.call(-0.07, 0.12), GLASS_FS * 0.32, GLASS_FS * 0.62, 40)), #{ fill_rule: "nonzero" }), inks::fine(GLASS_SHADOW, 0.45));
// the shadow her jaw throws on her throat, and down its far side
let under_jaw = shapes::closed(curve.call([[-0.15, 0.4], [-0.07, 0.48], [0.0, 0.5], [0.07, 0.48], [0.15, 0.4], [0.14, 0.5], [0.06, 0.57], [0.0, 0.58], [-0.06, 0.57], [-0.13, 0.5]]));
ink.add(under_jaw.hatch(1.6, #{ angle: [0.9], roughness: 0.4 }).erase_outside(neck, #{ fill_rule: "nonzero" }), inks::fine(GLASS_SHADOW, 0.6));
ink.add(neck.hatch(2.6, #{ angle: [1.0], roughness: 0.6 }).erase_outside(bg::rect(FC.x + GLASS_FS * 0.06, FC.y, FC.x + GLASS_FS * 0.3, FC.y + GLASS_FS), #{ fill_rule: "nonzero" }), inks::fine(GLASS_SHADOW, 0.5));
line.call([[0.27, 0.27], [0.17, 0.42], [0.07, 0.5], [0.0, 0.515]], inks::fine(GLASS_INK, 0.8));
// her ears, and one garnet: the other is in the ice
let ears = new_path().append([-1.0, 1.0].map(|sd| new_curve([fp.call(sd * 0.32, -0.08), fp.call(sd * 0.37, -0.1), fp.call(sd * 0.38, 0.0), fp.call(sd * 0.35, 0.1), fp.call(sd * 0.315, 0.12)], #{ closed: true })));
let garnet_at = fp.call(-0.35, 0.16);
let garnet = shapes::closed([garnet_at + vec2(0, -4), garnet_at + vec2(5, 3), garnet_at + vec2(6, 10), garnet_at + vec2(4, 16), garnet_at + vec2(0, 19), garnet_at + vec2(-4, 16), garnet_at + vec2(-6, 10), garnet_at + vec2(-5, 3)]);
let red_ink = new_canvas();
red_ink.add(inks::solid(garnet.copy(), 1.0).erase_inside(shapes::closed(shapes::ellipse_points(garnet_at + vec2(-2, 7), 1.6, 2.8, 10)), #{ fill_rule: "nonzero" }), inks::fill(bg::red(), 1.0));
red_ink.add(garnet.copy(), inks::detail(GLASS_INK, 0.8));
red_ink.add(new_line(fp.call(-0.35, 0.12), garnet_at + vec2(0, -4)), inks::detail(GLASS_INK, 0.8));
ink.add(ears.copy(), inks::fine(GLASS_INK, 0.8));

// ---- her hair, put up: dark, and the candle along its waves ----

let hair = new_curve([fp.call(-0.36, -0.06), fp.call(-0.42, -0.3), fp.call(-0.36, -0.58), fp.call(-0.16, -0.74), fp.call(0.08, -0.78), fp.call(0.28, -0.7), fp.call(0.42, -0.5), fp.call(0.44, -0.24), fp.call(0.37, -0.04), fp.call(0.31, -0.3), fp.call(0.17, -0.5), fp.call(0.0, -0.53), fp.call(-0.17, -0.5), fp.call(-0.31, -0.3)], #{ closed: true });
let bun = shapes::closed(shapes::ellipse_points(fp.call(0.02, -0.82), GLASS_FS * 0.21, GLASS_FS * 0.12, 30));
let shine = new_path();
// the candle, on our left, along the waves of it
for k in 0..16 {
	let r = 0.37 + 0.11 * chance::of(5, k, 1);
	let a0 = -PI() * (0.98 - 0.42 * chance::of(5, k, 2));
	let span = 0.25 + 0.3 * chance::of(5, k, 3);
	let pts = (0..=10).map(|j| {
		let b = a0 + span * j / 10.0;
		let rr = r + 0.004 * (j * 0.9 + k).sin();
		fp.call(rr * b.cos() * 1.06, -0.12 + rr * 1.3 * b.sin())
	});
	shine.append(shapes::sliver(pts, 2.2 + 2.0 * chance::of(5, k, 4)));
}
for k in 0..7 {
	let c = fp.call(0.02, -0.82);
	let a0 = -PI() * 0.92 + 0.12 * k;
	let pts = (0..=8).map(|j| {
		let b = a0 + 0.7 * j / 8.0;
		c + vec2(b.cos() * GLASS_FS * (0.12 + 0.012 * k), b.sin() * GLASS_FS * (0.07 + 0.006 * k))
	});
	shine.append(shapes::sliver(pts, 2.2));
}
// a lock come loose, down past her ear
let loose = curve.call([[0.36, -0.12], [0.41, 0.06], [0.38, 0.26], [0.43, 0.42]]);
let hair_ink = new_canvas();
hair_ink.add(engraving::mass(new_path().append(hair).append(bun), shine.copy(), GLASS_NIGHT, 1.3));
hair_ink.add(new_polyline(loose), inks::detail(GLASS_NIGHT, 1.6));

// ---- her collar: a high band of lace ----

let collar = shapes::closed([fp.call(-0.17, 0.56), fp.call(0.17, 0.56), fp.call(0.2, 0.7), fp.call(0.52, 0.78), fp.call(0.7, 0.98), fp.call(-0.7, 0.98), fp.call(-0.52, 0.78), fp.call(-0.2, 0.7)]);
let lace = new_path();
for k in 0..15 {
	let t = k / 14.0;
	let at = fp.call(-0.16 + 0.32 * t, 0.62);
	lace.append(new_circle(at, 3.2));
	lace.append(new_circle(at + vec2(0, 11), 2.0));
}
for k in 0..26 {
	let t = k / 25.0;
	let at = fp.call(-0.6 + 1.2 * t, 0.78 + 0.12 * (2.0 * t - 1.0).abs() * -1.0 + 0.12);
	lace.append(shapes::closed(shapes::arc_points(at, 7.5, 0.0, PI(), 8)));
}
lace.append(shapes::sliver(curve.call([[-0.2, 0.7], [-0.45, 0.76], [-0.66, 0.94]]), 3.2));

// ---- the glass: its dark, the candle in it, a breath on it ----

let FLAME_IN = M + vec2(-176, 190);
let breath_at = M + vec2(120, 250);
let fog_pts = (0..36).map(|j| {
	let a = 2.0 * PI() * j / 36.0;
	let r = 1.0 + 0.07 * (a * 5.0).sin() + 0.05 * (a * 9.0 + 1.0).sin();
	breath_at + vec2(a.cos() * 118.0 * r, a.sin() * 54.0 * r)
});
let fog = shapes::closed(fog_pts);
let flame_in = shapes::closed([FLAME_IN + vec2(0, -26), FLAME_IN + vec2(6, -10), FLAME_IN + vec2(6, -2), FLAME_IN + vec2(0, 4), FLAME_IN + vec2(-6, -2), FLAME_IN + vec2(-6, -10)]);
let candle_in = bg::rect(FLAME_IN.x - 9, FLAME_IN.y + 10, FLAME_IN.x + 9, FLAME_IN.y + 90);
let holes = new_path().append(face).append(neck).append(ears).append(shine).append(lace).append(fog).append(flame_in).append(candle_in);
let dark = new_canvas();
let glow = bg::glow([[0.0, "#3b5864"], [0.35, bg::deep()], [1.0, GLASS_NIGHT]], FLAME_IN, 760.0);
dark.add(bg::dark_about(glass, holes, FC + vec2(-60, 40), 0.82, [210.0, 270.0, 330.0, 390.0], [0.32, 0.44, 0.56, 0.68, 0.8], glow, 1.7));
// the candle in the glass: its wax shaded, its light
let in_ink = new_canvas();
in_ink.add(candle_in.hatch(2.0, #{ angle: [0.0] }).erase_inside(bg::rect(FLAME_IN.x - 9, FLAME_IN.y + 10, FLAME_IN.x - 2, FLAME_IN.y + 90), #{ fill_rule: "nonzero" }), inks::fine(GLASS_SHADOW, 0.6));
in_ink.add(new_line(FLAME_IN + vec2(0, 4), FLAME_IN + vec2(0, 10)), inks::detail(GLASS_INK, 0.9));
// the breath, and what was written in it, backwards
let finger = bg::ghost_hand(34.0);
finger.style = new_style(new_brush_style(GLASS_NIGHT, "Rough Ink", 1.2, #{ min_pressure: 0.6, max_pressure: 0.9, pressure_profile: "taper", color_jitter: 0.05 }), new_handwriting_style(#{ glyph_rotation_jitter: 0.05, glyph_position_jitter: [1.2, 1.6], baseline_wander: 3.0 }));
let writing = bg::backwards_in(story::ghost("glass"), vec2(0, 0), 200, 0.0, finger);
let wb = writing.bounds();
writing.translate_by(breath_at - (wb.min + wb.max) / 2.0);
in_ink.add(fog, inks::fine(GLASS_SHADOW, 0.4));

// ---- the frame: etched glass, snow stars cut in it ----

let frame = new_canvas();
let outer = shapes::closed(shapes::ellipse_points(M, GLASS_RX + 58.0, GLASS_RY + 58.0, 140));
let mid = shapes::closed(shapes::ellipse_points(M, GLASS_RX + 30.0, GLASS_RY + 30.0, 140));
frame.add(outer, inks::contour(GLASS_INK, 1.5));
frame.add(mid, inks::detail(GLASS_INK, 1.0));
frame.add(glass, inks::contour(GLASS_INK, 1.4));
frame.add(shapes::closed(shapes::ellipse_points(M, GLASS_RX + 64.0, GLASS_RY + 64.0, 140)), inks::fine(GLASS_INK, 0.7));
let segs = new_path();
for k in 0..24 {
	let a = 2.0 * PI() * k / 24.0;
	segs.append(new_line(M + vec2(a.cos() * (GLASS_RX + 30.0), a.sin() * (GLASS_RY + 30.0)), M + vec2(a.cos() * (GLASS_RX + 58.0), a.sin() * (GLASS_RY + 58.0))));
	let c = M + vec2((a + PI() / 24.0).cos() * (GLASS_RX + 44.0), (a + PI() / 24.0).sin() * (GLASS_RY + 44.0));
	let f = bg::flake(bg::ABC()[(k * 7) % 26], c, 9.0, a);
	let lines = new_path().append(f.segs.map(|sg| new_line(sg[0], sg[1])));
	segs.append(lines);
}
frame.add(segs, inks::fine(GLASS_INK, 0.6));
// the etched border's sheen, and the bevel inside it
frame.add(shapes::closed(shapes::ellipse_points(M, GLASS_RX + 30.0, GLASS_RY + 30.0, 140)).hatch(3.4, #{ angle: [0.9], roughness: 0.6 }).erase_inside(glass, #{ fill_rule: "nonzero" }).erase_outside(shapes::closed(shapes::ellipse_points(M + vec2(30, 30), GLASS_RX + 20.0, GLASS_RY + 20.0, 100)), #{ fill_rule: "nonzero" }), inks::fine(GLASS_SHADOW, 0.5));
// a crest of glass leaves at the top
let crest = new_path();
for k in 0..7 {
	let a = -PI() / 2.0 + (k - 3) * 0.26;
	let base = M + vec2(0, -(GLASS_RY + 58.0));
	let tip = base + shapes::polar(a) * (52.0 + 18.0 * (3 - (k - 3).abs()));
	crest.append(shapes::closed(shapes::curve([base, (base + tip) / 2.0 + shapes::polar(a + PI() / 2.0) * 9.0, tip, (base + tip) / 2.0 + shapes::polar(a - PI() / 2.0) * 9.0], 4)));
	crest.append(new_line(base, tip));
}
frame.add(crest, inks::detail(GLASS_INK, 0.9));

// ---- the dresser: the candle, the drawer, the mitten ----

let things = new_canvas();
let LEDGE = 1010.0;
things.add(bg::rect(170, LEDGE, 1030, LEDGE + 22), inks::contour(GLASS_INK, 1.3));
things.add(bg::rect(170, LEDGE + 22, 1030, LEDGE + 30).hatch(1.6, #{ angle: [0.0] }), inks::fine(GLASS_INK, 0.7));
things.add(bg::rect(200, LEDGE + 30, 1000, LEDGE + 140), inks::contour(GLASS_INK, 1.2));
things.add(bg::rect(240, LEDGE + 44, 960, LEDGE + 124), inks::detail(GLASS_INK, 1.0));
things.add(new_circle(vec2(600, LEDGE + 84), 7.0), inks::detail(GLASS_INK, 1.0));
// the drawer a little out, its shadow under the ledge
things.add(bg::rect(240, LEDGE + 30, 960, LEDGE + 44).hatch(1.5, #{ angle: [0.0] }), inks::fine(GLASS_INK, 0.8));
// the candle, on our left
let C = vec2(352, LEDGE);
things.add(shapes::closed([C + vec2(-34, 0), C + vec2(-26, -10), C + vec2(26, -10), C + vec2(34, 0)]), inks::contour(GLASS_INK, 1.2));
things.add(bg::rect(C.x - 6, C.y - 54, C.x + 6, C.y - 10), inks::detail(GLASS_INK, 1.0));
things.add(shapes::closed(shapes::ellipse_points(C + vec2(0, -56), 22.0, 5.0, 20)), inks::detail(GLASS_INK, 1.0));
things.add(bg::rect(C.x - 9, C.y - 150, C.x + 9, C.y - 58), inks::detail(GLASS_INK, 1.0));
things.add(new_polyline([C + vec2(-9, -150), C + vec2(-9, -140), C + vec2(-7, -132), C + vec2(-9, -126)]), inks::fine(GLASS_INK, 0.7));
let flame = shapes::closed([C + vec2(0, -186), C + vec2(7, -168), C + vec2(7, -160), C + vec2(0, -153), C + vec2(-7, -160), C + vec2(-7, -168)]);
things.add(flame, inks::detail(GLASS_INK, 0.9));
things.add(new_line(C + vec2(0, -153), C + vec2(0, -148)), inks::detail(GLASS_INK, 1.0));
for k in 0..12 {
	let a = 2.0 * PI() * k / 12.0;
	things.add(new_line(C + vec2(0, -168) + shapes::polar(a) * 18.0, C + vec2(0, -168) + shapes::polar(a) * (28.0 + 8.0 * chance::of(9, k, 1))), inks::fine(GLASS_SHADOW, 0.5));
}
// the mitten, the right one, hung over the drawer's edge by its cuff,
// its back to us, so its thumb on our right
let MT = vec2(820, LEDGE + 74);
let mitten = new_curve([MT + vec2(-24, -36), MT + vec2(24, -36), MT + vec2(26, 10), MT + vec2(18, 44), MT + vec2(0, 54), MT + vec2(-18, 44), MT + vec2(-26, 10)], #{ closed: true });
let thumb = new_curve([MT + vec2(24, 0), MT + vec2(40, 14), MT + vec2(44, 30), MT + vec2(34, 34), MT + vec2(24, 22)], #{ closed: true });
let cuff = bg::rect(MT.x - 26, MT.y - 52, MT.x + 26, MT.y - 34);
red_ink.add(inks::solid(new_path().append(mitten).append(thumb), 1.0), inks::fill(bg::red(), 1.0));
red_ink.add(inks::solid(cuff.copy(), 1.3), inks::fill(bg::red(), 1.3));
let knit = new_path();
for r in 0..6 { for c in 0..5 {
	let at = MT + vec2(-16 + 8 * c, -26 + 11 * r);
	knit.append(new_polyline([at + vec2(-3, -2.4), at + vec2(0, 2.4), at + vec2(3, -2.4)]));
} }
red_ink.add(knit, inks::fine("#4d0d0a", 0.6));
for k in 0..8 { red_ink.add(new_line(vec2(MT.x - 23 + 6.5 * k, MT.y - 52), vec2(MT.x - 23 + 6.5 * k, MT.y - 34)), inks::fine("#4d0d0a", 0.7)); }
red_ink.add(mitten, inks::detail(GLASS_INK, 1.0));
red_ink.add(thumb, inks::detail(GLASS_INK, 1.0));
red_ink.add(cuff, inks::detail(GLASS_INK, 1.0));

let words = new_canvas();
words.add(bg::note(story::page_text("glass"), vec2(110, 1186), 980, 26.0));

leaf.figures.add(dark).add(hair_ink).add(ink).add(in_ink).add(writing).add(frame).add(things).add(red_ink).add(words);
journal_entry.add(bg::page(leaf));

// ==== ice_house ====

// Night the seventh: the ice house, by her lantern set down in the snow.
// Its left door shut, black with tar, and on it in chalk the cries the ice
// gave, as they came, a stroke each, left to right and down as one writes:
// a falling cry falling, a rising cry rising (the frost fern on the window
// reads them, its falling branch for a falling cry: she held me under with
// the hook). Below them, rubbed and old, Father's tallies of the ice. The
// right door swung in on the dark, the stacked ice in its sawdust, and in
// front, dug out, the block they cut beside the Breather, glowing, frost
// growing off it, and something dark curled in it: a lock of hair, as it
// floated. On the wall to the left the paler shape where Father's hook
// hung, and the empty nail; to the right his saw, leant against the wall
// (it goes out to the Glass on the ninth night). In the other hand: the
// frost on the window knows what I cry.

seed(171);

const ICE_HOUSE_INK = bg::ink();
const ICE_HOUSE_NIGHT = bg::night();
const ICE_HOUSE_SHADOW = bg::shadow();
const ICE_HOUSE_GLACIER = bg::glacier();
const ICE_HOUSE_SAWDUST = "#5b4a36";

let secrets = chain("black_glass").run();
let cries = secrets.text("fern.cipher_text");

let leaf = bg::leaf("ice_house", 61);
bg::heading(leaf, story::night("ice_house"), 0.875, story::ice_moon("ice_house"));

const ICE_HOUSE_X0 = 170.0;
const ICE_HOUSE_XM = 592.0;
const ICE_HOUSE_X1 = 1030.0;
const ICE_HOUSE_Y0 = 250.0;
const ICE_HOUSE_Y1 = 1010.0;
const ICE_HOUSE_EAVE = 222.0;
const ICE_HOUSE_UP = PI() / 2.0;
let L = vec2(512, 1050);
let G = vec2(774, 852);
const ICE_HOUSE_GW = 104.0;
const ICE_HOUSE_GH = 64.0;

// a lock of hair as it floated, then froze: strands from where the saw cut
// it, spreading and curling at their ends
fn ice_house_hair(root, toward, n, len, seed) {
	let out = new_path().append((0..n).map(|k| {
		let spread = chance::either_way(seed, k, 1);
		let a0 = toward + 0.45 * spread;
		let p = root + vec2(3.0 * chance::either_way(seed, k, 4), 9.0 * spread + 3.0 * chance::either_way(seed, k, 5));
		let pts = [p];
		let steps = 44 + (chance::of(seed, k, 6) * 30.0).to_int();
		let step = len / 60.0 * (0.7 + 0.5 * chance::of(seed, k, 7));
		let curl = if chance::of(seed, k, 3) > 0.45 { 1.0 } else { -1.0 };
		let from = 0.5 + 0.3 * chance::of(seed, k, 2);
		for j in 0..steps {
			let t = j / steps.to_float();
			// the lock sways as one, each strand a little out of step, and
			// curls at its end
			let a = a0 + 0.5 * (t * 7.0 + 0.5 * spread).sin() * (0.35 + t) + spread * 0.7 * t;
			if t > from { a += curl * 40.0 * (t - from) * (t - from); }
			p += shapes::polar(a) * step;
			pts.push(p);
		}
		new_polyline(pts)
	}));
	out
}
// n bands out from r0 to r1, and their pens from w0 to w1, in small steps
// so the dark closes up without rings
fn band_radii(r0, r1, n) { let out = []; for k in 0..n { out.push(r0 + (r1 - r0) * k / (n - 1).to_float()); } out }
fn band_pens(w0, w1, n) { let out = []; for k in 0..=n { out.push(w0 + (w1 - w0) * k / n.to_float()); } out }
fn edge_glint(a, b, light, reach, seed, k) {
	let m = (a + b) / 2.0 + vec2(chance::either_way(seed, k, 1), chance::either_way(seed, k, 2)) * 1.5;
	let w = 4.6 * (1.0 - (m - light).length() / reach);
	if w < 2.5 { return new_path(); }
	shapes::sliver([a, m, b], w)
}

// ---- the eave, its snow, the icicles ----

let icicles = new_path();
let icicle_lines = new_path();
let x = 70.0;
let k = 0;
while x < 1130.0 {
	let over_chalk = x > ICE_HOUSE_X0 + 10.0 && x < ICE_HOUSE_XM - 10.0;
	let longest = if over_chalk { 64.0 } else { 120.0 };
	let len = 12.0 + (longest - 12.0) * chance::of(17, k, 1) * chance::of(17, k, 2);
	let w = 4.0 + 6.0 * chance::of(17, k, 3) + len * 0.04;
	let tip = vec2(x + 2.0 * chance::either_way(17, k, 4), ICE_HOUSE_EAVE + len);
	icicles.append(shapes::closed([vec2(x - w / 2.0, ICE_HOUSE_EAVE - 1.0), vec2(x + w / 2.0, ICE_HOUSE_EAVE - 1.0), vec2(x + w * 0.3, ICE_HOUSE_EAVE + len * 0.35), tip + vec2(0.6, 0), tip, vec2(x - w * 0.22, ICE_HOUSE_EAVE + len * 0.4)]));
	if len > 26.0 { icicle_lines.append(new_polyline([vec2(x + w * 0.18, ICE_HOUSE_EAVE + 2.0), vec2(x + w * 0.12, ICE_HOUSE_EAVE + len * 0.4), tip + vec2(0.2, -4.0)])); }
	x += 7.0 + 14.0 * chance::of(17, k, 5);
	k += 1;
}
let roof = new_canvas();
let fascia = bg::rect(60, 204, 1140, ICE_HOUSE_EAVE);
roof.add(bg::dark_about(fascia, new_path(), L, 0.9, [], [0.8], ICE_HOUSE_NIGHT, 1.6));
let cap = (0..=60).map(|j| {
	let t = j / 60.0;
	vec2(52.0 + 1096.0 * t, 190.0 - 5.0 * (t * 23.0).sin() * chance::of(19, j, 1) - 4.0 * (t * 7.0 + 1.0).sin())
});
roof.add(new_curve([vec2(56, 206)] + cap + [vec2(1144, 206)]), inks::detail(ICE_HOUSE_INK, 1.0));
for j in 0..9 {
	let at = cap[4 + j * 6];
	roof.add(shapes::closed(shapes::ellipse_points(at + vec2(0, 7), 14.0, 4.0, 12)).hatch(1.8, #{ angle: [0.0] }), inks::fine(ICE_HOUSE_SHADOW, 0.45));
}

// ---- the wall: Father's hook gone from its nail, his saw leant by ----

let NAIL = vec2(120, 436);
let ks = 1.7;
let ha = NAIL + vec2(-6, 300);
let hb = NAIL + vec2(-6, 26);
let u = (hb - ha).normalized();
let n = vec2(-u.y, u.x) * -1.0;
let hook_shape = new_tube([ha, (ha + hb) / 2.0, hb], [4.2 * ks, 4.2 * ks, 4.2 * ks]);
hook_shape.append(new_tube([hb - u * 2.0 * ks, hb + u * 3.0 * ks, hb + u * 8.0 * ks], [6.4 * ks, 6.4 * ks, 6.4 * ks]));
hook_shape.append(shapes::sliver([hb + u * 7.0 * ks, hb + u * 13.0 * ks, hb + u * 20.0 * ks], 4.0 * ks));
hook_shape.append(shapes::sliver(shapes::curve([hb + u * 5.0 * ks, hb + u * 7.0 * ks + n * 7.0 * ks, hb + u * 2.0 * ks + n * 13.0 * ks, hb - u * 5.0 * ks + n * 11.0 * ks, hb - u * 7.0 * ks + n * 6.0 * ks], 6), 4.0 * ks));
let SAW_TOP = vec2(1094, 404);
let SAW_FOOT = vec2(1074, 1030);
let along = (SAW_FOOT - SAW_TOP).normalized();
let across = vec2(-along.y, along.x);
let blade = [];
let teeth = [];
for j in 0..=40 {
	let t = j / 40.0;
	let c = SAW_TOP + (SAW_FOOT - SAW_TOP) * t;
	let half = 15.0 - 6.0 * t;
	blade.push([c - across * half, c + across * half]);
}
let blade_shape = shapes::closed(blade.map(|q| q[0]) + shapes::reversed(blade.map(|q| q[1])));
for j in 0..48 {
	let t = 0.04 + 0.95 * j / 48.0;
	let c = SAW_TOP + (SAW_FOOT - SAW_TOP) * t;
	let half = 15.0 - 6.0 * t;
	let side = across * half;
	let step = (SAW_FOOT - SAW_TOP).length() / 48.0 * 0.95;
	teeth.push(c + side);
	teeth.push(c + side + across * 8.0 + along * step * 0.35);
}
let handle = new_tube([SAW_TOP + across * -30.0 - along * 26.0, SAW_TOP - along * 28.0, SAW_TOP + across * 30.0 - along * 30.0], [12.0, 13.0, 12.0]);
let shank = new_tube([SAW_TOP - along * 26.0, SAW_TOP - along * 12.0, SAW_TOP + along * 4.0], [7.0, 7.0, 9.0]);
let saw_shape = new_path().append(blade_shape).append(shapes::closed(teeth + [SAW_FOOT + across * 9.0, SAW_FOOT + across * 2.0])).append(handle).append(shank);

// the snow banked against the wall's foot, cleared at the doorway
let bank = (0..=50).map(|j| {
	let xx = 70.0 + (ICE_HOUSE_XM - 70.0) * j / 50.0;
	vec2(xx, ICE_HOUSE_Y1 - 20.0 - 7.0 * (xx * 0.05).sin() - 5.0 * chance::of(23, j, 1))
});
let bank_left = shapes::closed(bank + [vec2(ICE_HOUSE_XM, ICE_HOUSE_Y1 + 30), vec2(70, ICE_HOUSE_Y1 + 30)]);
let bank_r = (0..=12).map(|j| {
	let xx = ICE_HOUSE_X1 + (1130.0 - ICE_HOUSE_X1) * j / 12.0;
	vec2(xx, ICE_HOUSE_Y1 - 16.0 - 6.0 * (xx * 0.07).sin() - 4.0 * chance::of(23, 60 + j, 1))
});
let bank_right = shapes::closed(bank_r + [vec2(1130, ICE_HOUSE_Y1 + 30), vec2(ICE_HOUSE_X1, ICE_HOUSE_Y1 + 30)]);
let banks = new_path().append(bank_left).append(bank_right);

let wall = bg::rect(80, ICE_HOUSE_EAVE, 1120, ICE_HOUSE_Y1);
let wall_holes = new_path().append(bg::rect(ICE_HOUSE_X0 - 24, ICE_HOUSE_EAVE, ICE_HOUSE_X1 + 24, ICE_HOUSE_Y1 + 10)).append(icicles).append(hook_shape).append(saw_shape).append(banks);
wall_holes.append(new_circle(NAIL + vec2(-1.2, -1.2), 2.0));
let walls = new_canvas();
walls.add(bg::dark_about(wall, wall_holes, L, 0.9, band_radii(220.0, 900.0, 10), band_pens(0.46, 0.92, 10), ICE_HOUSE_NIGHT, 1.8, ICE_HOUSE_UP));
// paler wood where it hung all those winters
walls.add(hook_shape.copy().hatch(1.8, #{ angle: [ICE_HOUSE_UP], roughness: 0.4 }), inks::fine(ICE_HOUSE_INK, 0.42));
walls.add(new_circle(NAIL, 3.4), inks::detail(ICE_HOUSE_INK, 1.4));
// the saw: steel, and its teeth; its handle worn pale
walls.add(blade_shape.copy().hatch(2.4, #{ angle: [ICE_HOUSE_UP + 0.03] }), inks::fine(ICE_HOUSE_SHADOW, 0.5));
walls.add(new_polyline(blade.map(|q| q[1])), inks::detail(ICE_HOUSE_INK, 0.9));
walls.add(new_polyline(teeth), inks::detail(ICE_HOUSE_INK, 0.8));
walls.add(handle.copy(), inks::detail(ICE_HOUSE_INK, 0.9));
walls.add(handle.copy().hatch(2.0, #{ angle: [0.0] }), inks::fine(ICE_HOUSE_SAWDUST, 0.5));
walls.add(shank, inks::detail(ICE_HOUSE_INK, 0.9));
for t in [0.06, 0.1] { walls.add(new_circle(SAW_TOP + (SAW_FOOT - SAW_TOP) * t, 2.6), inks::detail(ICE_HOUSE_INK, 0.8)); }

// ---- the frame: the lintel and the jambs ----

let frame = new_canvas();
let frame_holes = new_path().append(icicles).append(banks);
let lintel = bg::rect(ICE_HOUSE_X0 - 24, ICE_HOUSE_EAVE, ICE_HOUSE_X1 + 24, ICE_HOUSE_Y0);
frame.add(bg::dark_about(lintel, frame_holes, L, 0.9, band_radii(300.0, 900.0, 8), band_pens(0.5, 0.9, 8), ICE_HOUSE_NIGHT, 1.7));
let jambs = new_path().append(bg::rect(ICE_HOUSE_X0 - 24, ICE_HOUSE_Y0, ICE_HOUSE_X0, ICE_HOUSE_Y1)).append(bg::rect(ICE_HOUSE_X1, ICE_HOUSE_Y0, ICE_HOUSE_X1 + 24, ICE_HOUSE_Y1));
frame.add(bg::dark_about(jambs, frame_holes, L, 0.9, band_radii(200.0, 900.0, 10), band_pens(0.46, 0.9, 10), ICE_HOUSE_NIGHT, 1.7, ICE_HOUSE_UP));
frame.add(bg::rect(ICE_HOUSE_X0 - 24, ICE_HOUSE_EAVE, ICE_HOUSE_X1 + 24, ICE_HOUSE_Y1), inks::detail(ICE_HOUSE_INK, 1.0));

// ---- the shut door, and the cries chalked on it ----

let door = bg::rect(ICE_HOUSE_X0, ICE_HOUSE_Y0, ICE_HOUSE_XM, ICE_HOUSE_Y1);
let chalk = new_path();
let per_row = 11;
let count = 0;
for (b, i) in cries.chars() {
	let row = i / per_row;
	let col = i % per_row;
	let c = vec2(ICE_HOUSE_X0 + 40.0 + 34.5 * col + 2.0 * row, ICE_HOUSE_Y0 + 88.0 + 64.0 * row + 1.6 * col) + vec2(chance::either_way(3, i, 1) * 2.5, chance::either_way(3, i, 2) * 3.0);
	let rising = b == 'B';
	let h = vec2(10.0 + 2.0 * chance::of(3, i, 3), 0.0);
	let v = vec2(0.0, 16.0 + 3.0 * chance::of(3, i, 4));
	let from = if rising { c - h + v } else { c - h - v };
	let to = if rising { c + h - v } else { c + h + v };
	let bow = vec2(chance::either_way(3, i, 5), chance::either_way(3, i, 6)) * 1.2;
	chalk.append(shapes::sliver([from, (from + to) / 2.0 + bow, to], 4.6));
	chalk.append(shapes::sliver([from + vec2(1.4, 0.9), (from + to) / 2.0 + vec2(1.8, 0.8), to + vec2(0.7, 1.4)], 2.4));
	if chance::of(3, i, 7) > 0.6 { chalk.append(new_circle(to + vec2(2.0 + 3.0 * chance::of(3, i, 8), 3.0), 1.7)); }
	count += 1;
}
// Father's tallies of the ice, winters ago: in fives, rubbed
let tallies = new_path();
let rows = [38, 21];
for (total, r) in rows {
	let y = 858.0 + 54.0 * r;
	for j in 0..total {
		let gate = j / 5;
		let in_gate = j % 5;
		let gx = ICE_HOUSE_X0 + 44.0 + 46.0 * gate;
		if chance::of(29, r * 40 + j, 1) < 0.16 { continue; }
		if in_gate < 4 {
			let xx = gx + 6.5 * in_gate + chance::either_way(29, r * 40 + j, 2);
			tallies.append(shapes::sliver([vec2(xx, y - 11.0), vec2(xx + 0.4, y), vec2(xx + 0.2, y + 11.0)], 2.8));
		} else {
			tallies.append(shapes::sliver([vec2(gx - 5.0, y + 7.0), vec2(gx + 10.0, y + 1.0), vec2(gx + 25.0, y - 6.0)], 2.6));
		}
	}
}
let straps = new_path();
let strap_glints = new_path();
for y in [ICE_HOUSE_Y0 + 40.0, ICE_HOUSE_Y1 - 64.0] {
	straps.append(shapes::closed([vec2(ICE_HOUSE_X0 + 4, y - 10), vec2(ICE_HOUSE_XM - 64, y - 7), vec2(ICE_HOUSE_XM - 38, y), vec2(ICE_HOUSE_XM - 64, y + 7), vec2(ICE_HOUSE_X0 + 4, y + 10)]));
	strap_glints.append(shapes::sliver([vec2(ICE_HOUSE_X0 + 8, y - 9.5), vec2((ICE_HOUSE_X0 + ICE_HOUSE_XM) / 2.0, y - 8.0), vec2(ICE_HOUSE_XM - 66, y - 6.5)], 2.8));
	for xx in [ICE_HOUSE_X0 + 24.0, ICE_HOUSE_X0 + 120.0, ICE_HOUSE_X0 + 230.0, ICE_HOUSE_XM - 76.0] { strap_glints.append(new_circle(vec2(xx, y), 2.2)); }
}
let latch = new_path();
latch.append(shapes::sliver(shapes::arc_points(vec2(ICE_HOUSE_XM - 42, 640), 13.0, 0.5, 2.0 * PI() - 0.1, 20), 3.0));
latch.append(new_circle(vec2(ICE_HOUSE_XM - 42, 625), 2.4));
let door_holes = new_path().append(chalk).append(tallies).append(strap_glints).append(icicles).append(bank_left).append(latch);
door_holes.append(shapes::sliver([vec2(ICE_HOUSE_XM - 2.0, ICE_HOUSE_Y0 + 6.0), vec2(ICE_HOUSE_XM - 2.4, (ICE_HOUSE_Y0 + ICE_HOUSE_Y1) / 2.0), vec2(ICE_HOUSE_XM - 2.0, ICE_HOUSE_Y1 - 24.0)], 3.0));
let tar = new_canvas();
tar.add(bg::dark_about(door, door_holes, L, 0.9, band_radii(130.0, 860.0, 12), band_pens(0.36, 0.92, 12), bg::glow([[0.0, "#2c3b46"], [0.45, bg::deep()], [1.0, ICE_HOUSE_NIGHT]], L, 860.0), 1.7, ICE_HOUSE_UP));
tar.add(straps.copy().erase_inside(strap_glints.copy(), #{ fill_rule: "nonzero" }).hatch(1.5, #{ angle: [0.0], roughness: 0.3 }), inks::fine(ICE_HOUSE_NIGHT, 0.9));
for j in 1..6 { let xx = ICE_HOUSE_X0 + (ICE_HOUSE_XM - ICE_HOUSE_X0) * j / 6.0; tar.add(new_line(vec2(xx, ICE_HOUSE_Y0 + 2.0), vec2(xx + 0.6, ICE_HOUSE_Y1 - 24.0)), inks::fine(ICE_HOUSE_NIGHT, 1.3)); }

// ---- through the doorway: the stacked ice, and the block dug out ----

let doorway = bg::rect(ICE_HOUSE_XM, ICE_HOUSE_Y0, ICE_HOUSE_X1, ICE_HOUSE_Y1);
let swung = shapes::closed([vec2(ICE_HOUSE_X1, ICE_HOUSE_Y0), vec2(ICE_HOUSE_X1 - 62, ICE_HOUSE_Y0 + 28), vec2(ICE_HOUSE_X1 - 62, ICE_HOUSE_Y1 - 18), vec2(ICE_HOUSE_X1, ICE_HOUSE_Y1)]);
let block = shapes::closed([G + vec2(-ICE_HOUSE_GW + 6, -ICE_HOUSE_GH), G + vec2(ICE_HOUSE_GW - 4, -ICE_HOUSE_GH - 2), G + vec2(ICE_HOUSE_GW, -ICE_HOUSE_GH + 6), G + vec2(ICE_HOUSE_GW + 1, ICE_HOUSE_GH - 6), G + vec2(ICE_HOUSE_GW - 6, ICE_HOUSE_GH), G + vec2(-ICE_HOUSE_GW + 4, ICE_HOUSE_GH + 1), G + vec2(-ICE_HOUSE_GW, ICE_HOUSE_GH - 6), G + vec2(-ICE_HOUSE_GW - 1, -ICE_HOUSE_GH + 6)]);
let top_face = shapes::closed([G + vec2(-ICE_HOUSE_GW + 6, -ICE_HOUSE_GH), G + vec2(-ICE_HOUSE_GW + 22, -ICE_HOUSE_GH - 13), G + vec2(ICE_HOUSE_GW + 14, -ICE_HOUSE_GH - 15), G + vec2(ICE_HOUSE_GW - 4, -ICE_HOUSE_GH - 2)]);
let side_face = shapes::closed([G + vec2(ICE_HOUSE_GW - 4, -ICE_HOUSE_GH - 2), G + vec2(ICE_HOUSE_GW + 14, -ICE_HOUSE_GH - 15), G + vec2(ICE_HOUSE_GW + 16, ICE_HOUSE_GH - 18), G + vec2(ICE_HOUSE_GW + 1, ICE_HOUSE_GH - 6), G + vec2(ICE_HOUSE_GW, -ICE_HOUSE_GH + 6)]);
let lit = new_path().append(block).append(top_face).append(side_face);
let joints = new_path();
for r in 0..6 {
	let y = 300.0 + 92.0 * r;
	let x = ICE_HOUSE_XM - 50.0 + (if r % 2 == 0 { 0.0 } else { 58.0 }) + 14.0 * chance::either_way(41, r, 1);
	let j = 0;
	while x < ICE_HOUSE_X1 - 40.0 {
		let w = 112.0 + 22.0 * chance::either_way(41, r * 20 + j, 2);
		let q = [vec2(x + 6.0, y + 5.0 + 3.0 * chance::either_way(41, r * 20 + j, 3)), vec2(x + w - 6.0, y + 5.0 + 3.0 * chance::either_way(41, r * 20 + j, 4)), vec2(x + w - 6.0, y + 86.0), vec2(x + 6.0, y + 86.0)];
		for e in 0..4 { lit.append(edge_glint(q[e], q[(e + 1) % 4], G, 430.0, 43, r * 80 + j * 4 + e)); }
		joints.append(shapes::closed(q));
		x += w;
		j += 1;
	}
}
// sawdust, the more the nearer the light; the frost growing off the block
for s in 0..900 {
	let p = vec2(ICE_HOUSE_XM + (ICE_HOUSE_X1 - 62.0 - ICE_HOUSE_XM) * chance::of(47, s, 1), ICE_HOUSE_Y0 + 20.0 + (ICE_HOUSE_Y1 - ICE_HOUSE_Y0 - 20.0) * chance::of(47, s, 2));
	let d = (p - G).length();
	if chance::of(47, s, 3) * 360.0 < d { continue; }
	if (p.y > G.y - ICE_HOUSE_GH - 16.0 && p.y < G.y + ICE_HOUSE_GH + 2.0 && p.x > G.x - ICE_HOUSE_GW - 2.0 && p.x < G.x + ICE_HOUSE_GW + 18.0) { continue; }
	lit.append(new_circle(p, 1.6 + 0.8 * chance::of(47, s, 4)));
}
let frosts = new_path();
for j in 0..12 {
	let t = j / 12.0;
	let a = 2.0 * PI() * t + 0.2 * chance::either_way(53, j, 1);
	let d = shapes::polar(a);
	let at = G + vec2(d.x * (ICE_HOUSE_GW + 6.0), d.y * (ICE_HOUSE_GH + 6.0));
	if at.y > G.y + ICE_HOUSE_GH { continue; }
	frosts.append(bg::frost_w(at, a, 40.0 + 30.0 * chance::of(53, j, 2), 1, 530 + j, 1.6));
}
lit.append(frosts);
lit.append(shapes::sliver([vec2(ICE_HOUSE_X1 - 62.0, ICE_HOUSE_Y0 + 30.0), vec2(ICE_HOUSE_X1 - 63.0, (ICE_HOUSE_Y0 + ICE_HOUSE_Y1) / 2.0), vec2(ICE_HOUSE_X1 - 62.0, ICE_HOUSE_Y1 - 20.0)], 3.2));
lit.append(icicles);
lit.append(swung);
let inside = new_canvas();
inside.add(bg::dark_about(doorway, lit, G + vec2(0, -10), 0.82, band_radii(110.0, 520.0, 14), band_pens(0.28, 0.92, 14), bg::ice_glow(G, 520.0), 1.7));
inside.add(joints.copy().erase_inside(new_path().append(block).append(top_face).append(side_face).append(swung), #{ fill_rule: "nonzero" }), inks::fine(ICE_HOUSE_NIGHT, 2.2));
// the door swung in: black, its straps in perspective
let swung_holes = new_path().append(icicles);
for f in [0.06, 0.9] {
	let a0 = vec2(ICE_HOUSE_X1, ICE_HOUSE_Y0 + (ICE_HOUSE_Y1 - ICE_HOUSE_Y0) * f);
	let a1 = vec2(ICE_HOUSE_X1 - 62.0, ICE_HOUSE_Y0 + 28.0 + (ICE_HOUSE_Y1 - ICE_HOUSE_Y0 - 46.0) * f);
	swung_holes.append(edge_glint(a0 + vec2(-4, -6), a1 + vec2(4, -6), G, 520.0, 59, (f * 10.0).to_int()));
}
inside.add(bg::dark_about(swung, swung_holes, G, 1.0, [300.0], [0.8, 0.95], ICE_HOUSE_NIGHT, 1.6, ICE_HOUSE_UP - 0.12));

// the block: lit through, darker at its rim; bubbles and the old cracks in
// it; the hair
let ice = new_canvas();
let inner = shapes::closed([G + vec2(-ICE_HOUSE_GW + 22, -ICE_HOUSE_GH + 18), G + vec2(ICE_HOUSE_GW - 20, -ICE_HOUSE_GH + 16), G + vec2(ICE_HOUSE_GW - 18, ICE_HOUSE_GH - 18), G + vec2(-ICE_HOUSE_GW + 20, ICE_HOUSE_GH - 16)]);
ice.add(block.copy().erase_inside(inner, #{ fill_rule: "nonzero" }).hatch(2.6, #{ angle: [0.05], roughness: 0.4 }), inks::fine(ICE_HOUSE_GLACIER, 0.5));
ice.add(side_face.copy().hatch(1.9, #{ angle: [ICE_HOUSE_UP + 0.6], roughness: 0.3 }), inks::fine(ICE_HOUSE_GLACIER, 0.6));
ice.add(top_face.copy().hatch(3.4, #{ angle: [-0.2], roughness: 0.4 }), inks::fine(ICE_HOUSE_SAWDUST, 0.45));
ice.add(block.copy(), inks::detail(ICE_HOUSE_GLACIER, 0.8));
ice.add(top_face.copy(), inks::fine(ICE_HOUSE_GLACIER, 0.6));
ice.add(side_face.copy(), inks::fine(ICE_HOUSE_GLACIER, 0.6));
ice.add(bg::bubbles(inner, new_path(), 26, 1.8, 61), inks::fine(ICE_HOUSE_GLACIER, 0.6));
ice.add(bg::cracks(G + vec2(-40, -20), 4, 46.0, 67).erase_outside(block.copy(), #{ fill_rule: "nonzero" }), inks::fine(ICE_HOUSE_GLACIER, 0.5));
let lock = ice_house_hair(G + vec2(ICE_HOUSE_GW - 14, -10), PI() + 0.05, 64, 190.0, 71);
lock.erase_outside(inner.copy(), #{ fill_rule: "nonzero" });
ice.add(lock, inks::fine(ICE_HOUSE_NIGHT, 0.55));
let thick = ice_house_hair(G + vec2(ICE_HOUSE_GW - 14, -8), PI() + 0.05, 14, 170.0, 73);
thick.erase_outside(inner.copy(), #{ fill_rule: "nonzero" });
ice.add(thick, inks::fine(ICE_HOUSE_NIGHT, 1.0));
ice.add(icicle_lines, inks::fine(ICE_HOUSE_GLACIER, 0.6));

// ---- the snow: her steps, the lantern, the sawdust she spilt ----

let snow = new_canvas();
let night_snow = bg::rect(40, ICE_HOUSE_Y1 + 8, 1160, 1112).hatch(3.6, #{ angle: [0.0], roughness: 0.5 });
let ragged = (0..=40).map(|j| vec2(40.0 + 1120.0 * j / 40.0, 1086.0 + 18.0 * chance::of(79, j, 1)));
night_snow.erase_outside(shapes::closed([vec2(40, ICE_HOUSE_Y1 + 8), vec2(1160, ICE_HOUSE_Y1 + 8)] + shapes::reversed(ragged)), #{ fill_rule: "nonzero" });
night_snow.erase_inside(shapes::closed(shapes::ellipse_points(L + vec2(0, 6), 150.0, 46.0, 40)), #{ fill_rule: "nonzero" });
night_snow.erase_inside(shapes::closed(shapes::ellipse_points(vec2(790, ICE_HOUSE_Y1 + 30), 170.0, 34.0, 40)), #{ fill_rule: "nonzero" });
snow.add(night_snow, inks::fine(ICE_HOUSE_GLACIER, 0.32));
snow.add(new_polyline(bank), inks::fine(ICE_HOUSE_INK, 0.8));
snow.add(new_polyline(bank_r), inks::fine(ICE_HOUSE_INK, 0.8));
snow.add(bg::rect(ICE_HOUSE_XM, ICE_HOUSE_Y1 - 4, ICE_HOUSE_X1, ICE_HOUSE_Y1 + 6).hatch(1.6, #{ angle: [0.0] }), inks::fine(ICE_HOUSE_INK, 0.8));
// her steps in from the house, and back, running
let step_ink = inks::fine(ICE_HOUSE_SHADOW, 0.6);
for j in 0..7 {
	let at = vec2(90.0 + 62.0 * j, 1078.0 - 3.5 * j + (if j % 2 == 0 { 7.0 } else { -7.0 }));
	snow.add(shapes::closed(shapes::ellipse_points(at, 9.0, 3.6, 12)).hatch(1.3, #{ angle: [0.0] }), step_ink);
}
for j in 0..5 {
	let at = vec2(600.0 + 48.0 * j, 1052.0 - 6.0 * j + (if j % 2 == 0 { 6.0 } else { -6.0 }));
	snow.add(shapes::closed(shapes::ellipse_points(at, 9.0, 3.6, 12)).hatch(1.3, #{ angle: [0.0] }), step_ink);
}
for j in 0..4 {
	let at = vec2(150.0 + 118.0 * j, 1098.0 + (if j % 2 == 0 { 5.0 } else { -5.0 }));
	snow.add(shapes::closed(shapes::ellipse_points(at, 12.0, 3.6, 12)).hatch(1.2, #{ angle: [0.1] }), step_ink);
	snow.add(new_line(at + vec2(12, 0), at + vec2(34, -1)), inks::fine(ICE_HOUSE_SHADOW, 0.5));
}
for s in 0..70 {
	let p = vec2(700.0 + 200.0 * chance::of(83, s, 1), ICE_HOUSE_Y1 + 8.0 + 30.0 * chance::of(83, s, 2) * chance::of(83, s, 3));
	snow.add(new_circle(p, 0.9 + 0.6 * chance::of(83, s, 4)), inks::detail(ICE_HOUSE_SAWDUST, 0.9));
}
// a stub of chalk where she dropped it
snow.add(shapes::closed([L + vec2(-68, 30), L + vec2(-52, 26), L + vec2(-51, 31), L + vec2(-67, 35)]), inks::fine(ICE_HOUSE_INK, 0.7));
let lamp = new_canvas();
lamp.add(new_circle(L + vec2(0, -66), 7.0), inks::detail(ICE_HOUSE_INK, 1.0));
lamp.add(shapes::closed([L + vec2(-13, -46), L + vec2(-5, -59), L + vec2(5, -59), L + vec2(13, -46)]), inks::contour(ICE_HOUSE_INK, 1.1));
lamp.add(bg::rect(L.x - 15, L.y - 46, L.x + 15, L.y - 42), inks::detail(ICE_HOUSE_INK, 1.0));
lamp.add(bg::rect(L.x - 14, L.y - 42, L.x + 14, L.y + 6), inks::contour(ICE_HOUSE_INK, 1.0));
for xx in [-14.0, -5.0, 5.0, 14.0] { lamp.add(new_line(L + vec2(xx, -42), L + vec2(xx, 6)), inks::detail(ICE_HOUSE_INK, 0.8)); }
lamp.add(shapes::closed([L + vec2(0, -30), L + vec2(3, -21), L + vec2(3, -16), L + vec2(0, -13), L + vec2(-3, -16), L + vec2(-3, -21)]), inks::detail(ICE_HOUSE_INK, 0.8));
lamp.add(bg::rect(L.x - 17, L.y + 6, L.x + 17, L.y + 14).hatch(1.6, #{ angle: [0.0] }), inks::fine(ICE_HOUSE_INK, 0.7));
lamp.add(shapes::closed(shapes::ellipse_points(L + vec2(0, 16), 22.0, 4.0, 16)).hatch(1.3, #{ angle: [0.0] }), inks::fine(ICE_HOUSE_SHADOW, 0.6));

let words = new_canvas();
words.add(bg::note(story::page_text("ice_house"), vec2(110, 1140), 980, 26.0));
let ghost = bg::backwards(story::ghost("ice_house"), vec2(660, 1430), 420, 30.0, -0.03);

leaf.figures.add(walls).add(frame).add(tar).add(inside).add(ice).add(roof).add(snow).add(lamp).add(words).add(ghost);
journal_entry.add(bg::page(leaf));

// ==== letter ====

// Night the eighth: no night at all, only the letter she keeps. Aurel's,
// from the glassworks, on his stationery (the cones at Varn by their
// furnace light, in a little oval at the head), opened out along its
// folds, its red seal broken in two at the edge. He writes to his Sela
// what only Sela would know: the mark under her left eye, the dots she
// pricked for him in the dark, the hand she wrote with, that she sang. In
// the margin he has drawn her singing, the mark where he kissed it (from
// in front, as he saw her: on our right). Laid by it, a snowdrop, pressed.
// In the other hand: he kissed my cheek, not hers.

seed(181);

const LETTER_INK = bg::ink();
const LETTER_NIGHT = bg::night();
const LETTER_SHADOW = bg::shadow();
const LETTER_RED = bg::red();
const LETTER_IRON = "#2a1d16";

let leaf = bg::leaf("letter", 71);
bg::heading(leaf, story::night("letter"), 0.9375, story::ice_moon("letter"));
let a = story::letter();

let S0 = vec2(176, 232);
const LETTER_SW = 840.0;
const LETTER_SH = 1050.0;
const LETTER_TILT = 0.021;
let centre = S0 + vec2(LETTER_SW / 2.0, LETTER_SH / 2.0);

// ---- the sheet: laid paper, its deckle, its folds ----

let edge = (0..=24).map(|j| S0 + vec2(LETTER_SW * j / 24.0, 1.6 * chance::either_way(5, j, 1)));
for j in 1..=30 { edge.push(S0 + vec2(LETTER_SW + 1.8 * chance::either_way(5, 30 + j, 1), LETTER_SH * j / 30.0)); }
for j in 1..=24 { edge.push(S0 + vec2(LETTER_SW - LETTER_SW * j / 24.0, LETTER_SH + 1.6 * chance::either_way(5, 60 + j, 1))); }
for j in 1..30 { edge.push(S0 + vec2(1.8 * chance::either_way(5, 90 + j, 1), LETTER_SH - LETTER_SH * j / 30.0)); }
let sheet = shapes::closed(edge);
let paper = new_canvas();
// the shadow it casts on the page, and the page under its corner
let shade = shapes::closed([S0 + vec2(LETTER_SW, 10), S0 + vec2(LETTER_SW + 9, 18), S0 + vec2(LETTER_SW + 9, LETTER_SH + 9), S0 + vec2(18, LETTER_SH + 9), S0 + vec2(10, LETTER_SH), S0 + vec2(LETTER_SW, LETTER_SH)]);
paper.add(shade.hatch(1.8, #{ angle: [0.8], roughness: 0.4 }), inks::fine(LETTER_SHADOW, 0.7));
paper.add(sheet.copy(), inks::detail(LETTER_IRON, 0.6));
// its folds, in three
for f in [1.0, 2.0] {
	let y = LETTER_SH * f / 3.0;
	paper.add(new_polyline([S0 + vec2(2, y), S0 + vec2(LETTER_SW / 2.0, y + 1.2), S0 + vec2(LETTER_SW - 2, y - 0.6)]), inks::fine(LETTER_SHADOW, 0.55));
	paper.add(bg::rect(S0.x + 2, S0.y + y + 1, S0.x + LETTER_SW - 2, S0.y + y + 12).hatch(2.4, #{ angle: [0.02], roughness: 0.5 }), inks::fine("#b8ad9a", 0.3));
}
paper.add(new_line(S0 + vec2(LETTER_SW / 2.0, 2), S0 + vec2(LETTER_SW / 2.0 + 0.8, LETTER_SH - 2)), inks::fine("#b8ad9a", 0.4));

// ---- the head of his paper: the cones at Varn, by their furnaces ----

let V = S0 + vec2(LETTER_SW / 2.0, 116);
const LETTER_VX = 176.0;
const LETTER_VY = 70.0;
let oval = shapes::closed(shapes::ellipse_points(V, LETTER_VX, LETTER_VY, 72));
let GROUND = V.y + 40.0;
fn cone(foot, h, w) {
	shapes::closed([foot + vec2(-w / 2.0, 0), foot + vec2(-w * 0.32, -h * 0.55), foot + vec2(-w * 0.16, -h), foot + vec2(w * 0.16, -h), foot + vec2(w * 0.32, -h * 0.55), foot + vec2(w / 2.0, 0)])
}
let c1 = vec2(V.x - 58, GROUND);
let c2 = vec2(V.x + 46, GROUND);
let cones = new_path().append(cone(c1, 84.0, 66.0)).append(cone(c2, 100.0, 78.0));
cones.append(bg::rect(V.x - 140, GROUND - 16, V.x + 146, GROUND + 40));
cones.append(shapes::closed([vec2(V.x - 10, GROUND - 16), vec2(V.x - 4, GROUND - 30), vec2(V.x + 4, GROUND - 30), vec2(V.x + 10, GROUND - 16)]));
let mouths = new_path().append([c1, c2].map(|c, k| {
	let w = if k == 0 { 13.0 } else { 15.0 };
	shapes::closed([c + vec2(-w, 0)] + shapes::arc_points(c + vec2(0, -18), w, PI(), 2.0 * PI(), 10) + [c + vec2(w, 0)])
}));
let windows = new_path().append((0..6).map(|k| bg::rect(V.x - 128 + 46.0 * k + (if k > 2 { 30.0 } else { 0.0 }), GROUND - 4, V.x - 120 + 46.0 * k + (if k > 2 { 30.0 } else { 0.0 }), GROUND + 6)));
let sparks = new_path().append((0..34).map(|k| {
	let base = if k % 2 == 0 { c1 + vec2(0, -84) } else { c2 + vec2(0, -100) };
	let p = base + vec2(26.0 * chance::either_way(9, k, 1), -6.0 - 40.0 * chance::of(9, k, 2));
	new_circle(p, 1.4 + 0.8 * chance::of(9, k, 3))
}));
// the smoke off the cones, lit from below where it leaves them
let smoke = new_path();
let smoke_lit = new_path();
for (top, k) in [c1 + vec2(0, -84), c2 + vec2(0, -100)] {
	for s in 0..3 {
		let pts = (0..=16).map(|j| {
			let t = j / 16.0;
			top + vec2(-4.0 + 4.0 * s + 70.0 * t * t + 7.0 * (t * 9.0 + s + k).sin(), -44.0 * t - 8.0 * t * t)
		});
		smoke.append(new_polyline(pts));
		if s == 1 { smoke_lit.append(shapes::sliver(pts.extract(0, 6), 3.2)); }
	}
}
let vignette = new_canvas();
let sky_holes = new_path().append(cones).append(sparks).append(smoke_lit);
vignette.add(bg::dark_about(oval, sky_holes, vec2(V.x, GROUND), 0.6, [40.0, 80.0, 120.0, 170.0], [0.3, 0.42, 0.54, 0.66, 0.78], bg::glow([[0.0, "#6a3b22"], [0.35, bg::deep()], [1.0, LETTER_NIGHT]], vec2(V.x, GROUND), 200.0), 1.5));
let cone_mass = cones.copy().erase_outside(oval.copy(), #{ fill_rule: "nonzero" });
vignette.add(engraving::mass(cone_mass, new_path().append(mouths).append(windows), LETTER_NIGHT, 1.3));
for (c, k) in [c1, c2] {
	for r in 0..9 {
		let ang = PI() + PI() * (r + 0.5) / 9.0;
		let d = shapes::polar(ang);
		vignette.add(new_line(c + vec2(0, -10) + d * 6.0, c + vec2(0, -10) + d * 12.0), inks::fine("#6a3b22", 0.5));
	}
}
vignette.add(smoke.erase_outside(oval.copy(), #{ fill_rule: "nonzero" }), inks::fine(LETTER_SHADOW, 0.55));
vignette.add(oval.copy(), inks::detail(LETTER_IRON, 1.1));
vignette.add(shapes::closed(shapes::ellipse_points(V, LETTER_VX + 7.0, LETTER_VY + 7.0, 72)), inks::fine(LETTER_IRON, 0.6));
let head = write_line("VARN  GLASSWORKS", vec2(0, 0), bg::label_hand_in(17.0, LETTER_IRON));
let hb = head.bounds();
vignette.add(head.translate_by(vec2(V.x - (hb.min.x + hb.max.x) / 2.0, V.y + LETTER_VY + 30.0 - hb.max.y)));
vignette.add(new_line(vec2(V.x - 90, V.y + LETTER_VY + 40), vec2(V.x + 90, V.y + LETTER_VY + 40)), inks::fine(LETTER_IRON, 0.6));

// ---- his letter ----

let words = new_canvas();
let date = write_line(a.from, vec2(0, 0), bg::aurel_hand(25.0));
let db = date.bounds();
words.add(date.translate_by(S0 + vec2(LETTER_SW - 70.0 - db.max.x, 300.0 - db.max.y)));
words.add(write_line(a.to, S0 + vec2(76, 362), bg::aurel_hand(27.0)));
let body = write_block(a.body, S0 + vec2(96, 420), LETTER_SW - 150.0, bg::aurel_hand(27.0));
words.add(body.canvas);
let sign = write_line(a.sign, vec2(0, 0), bg::aurel_hand(34.0));
let sb = sign.bounds();
let sign_y = body.bottom + 24.0;
words.add(sign.translate_by(vec2(S0.x + LETTER_SW - 150.0 - sb.max.x, sign_y - sb.max.y)));

// his drawing of her in the margin, singing, the mark under her left eye
let F = vec2(S0.x + 150.0, sign_y + 34.0);
let doodle = new_canvas();
let pen = inks::fine(LETTER_IRON, 0.9);
let face = (0..=26).map(|j| {
	let t = PI() * 2.0 * j / 26.0;
	F + vec2(t.sin() * 30.0 * (1.0 - 0.18 * (t.cos() + 1.0) * 0.5), -t.cos() * 40.0)
});
doodle.add(new_curve(face), pen);
doodle.add(new_curve([F + vec2(-34, -10), F + vec2(-40, -40), F + vec2(-20, -58), F + vec2(10, -58), F + vec2(34, -40), F + vec2(36, -6)]), pen);
for s in [-1.0, 1.0] {
	doodle.add(new_curve([F + vec2(s * 38, -20), F + vec2(s * 46, 20), F + vec2(s * 40, 52)]), pen);
	doodle.add(new_polyline(shapes::arc_points(F + vec2(s * 12, -8), 6.0, PI() + 0.4, 2.0 * PI() - 0.4, 6)), pen);
}
doodle.add(new_circle(F + vec2(10, 7), 1.6), inks::detail(LETTER_IRON, 1.6));
doodle.add(new_polyline([F + vec2(0, 2), F + vec2(-2, 11), F + vec2(2, 12)]), pen);
doodle.add(shapes::closed(shapes::ellipse_points(F + vec2(0, 24), 5.0, 6.5, 12)), pen);
let notes = [[F + vec2(62, -18), 0.0], [F + vec2(88, -44), 1.0], [F + vec2(118, -30), 2.0]];
for q in notes {
	let p = q[0];
	doodle.add(shapes::closed(shapes::ellipse_points(p, 5.0, 3.6, 10)).hatch(1.0, #{ angle: [0.5] }), pen);
	doodle.add(new_line(p + vec2(4.6, -1), p + vec2(4.6, -26)), pen);
	doodle.add(new_polyline([p + vec2(4.6, -26), p + vec2(12, -20), p + vec2(13, -12)]), pen);
}
doodle.add(write_line("you, singing", F + vec2(58, 30), bg::aurel_hand(22.0)));

// ---- his seal, broken in two at the edge ----

let W = S0 + vec2(LETTER_SW - 6, LETTER_SH * 2.0 / 3.0 + 4.0);
let blob = (0..30).map(|j| {
	let t = 2.0 * PI() * j / 30.0;
	W + shapes::polar(t) * (27.0 + 3.0 * chance::either_way(13, j, 1))
});
let crack = [W + vec2(-4, -34), W + vec2(2, -16), W + vec2(-3, -2), W + vec2(4, 12), W + vec2(-1, 34)];
let left_half = shapes::closed(blob).erase_outside(shapes::closed([W + vec2(-60, -60), W + vec2(-4, -60)] + crack + [W + vec2(-1, 60), W + vec2(-60, 60)]), #{ fill_rule: "nonzero" });
let right_half = shapes::closed(blob).erase_outside(shapes::closed([W + vec2(60, -60), W + vec2(-4, -60)] + crack + [W + vec2(-1, 60), W + vec2(60, 60)]), #{ fill_rule: "nonzero" });
right_half.translate_by(vec2(9, 5));
let seal = new_canvas();
for h in [left_half, right_half] {
	seal.add(h.copy().hatch(1.1, #{ angle: [0.7, 2.2], roughness: 0.3 }), inks::fine(LETTER_RED, 0.8));
	seal.add(h, inks::detail(LETTER_RED, 1.0));
}
seal.add(shapes::sliver(shapes::arc_points(W + vec2(-2, 0), 17.0, 0.9 * PI(), 1.6 * PI(), 10), 1.6), inks::fine("#5a0f0c", 0.8));
seal.add(new_polyline([W + vec2(-12, 12), W + vec2(-6, -10), W + vec2(-2, 0)]), inks::detail("#5a0f0c", 1.2));
seal.add(new_polyline([W + vec2(10, -6), W + vec2(15, 13)]), inks::detail("#5a0f0c", 1.2));

// the sheet's things turn with it
let sheet_canvas = new_canvas().add(paper).add(vignette).add(words).add(doodle).add(seal);
sheet_canvas.rotate_around(centre, LETTER_TILT);

// ---- a snowdrop, pressed, laid by it ----

let P = vec2(1000, 1080);
let drop = new_canvas();
let stem = shapes::curve([P + vec2(40, 250), P + vec2(30, 140), P + vec2(10, 40), P + vec2(-12, -8), P + vec2(-34, 4), P + vec2(-40, 22)], 6);
drop.add(new_polyline(stem), inks::detail("#4e5a48", 1.6));
drop.add(new_polyline(shapes::offset(stem, 1.6)), inks::fine("#4e5a48", 0.6));
for side in [-1.0, 1.0] {
	let leaf_pts = shapes::curve([P + vec2(40, 250), P + vec2(40 + side * 18, 170), P + vec2(36 + side * 30, 90), P + vec2(34 + side * 34, 40)], 6);
	let back = shapes::curve([P + vec2(34 + side * 34, 40), P + vec2(40 + side * 26, 110), P + vec2(42 + side * 10, 190), P + vec2(40, 250)], 6);
	let blade = shapes::closed(leaf_pts + back);
	drop.add(blade.copy().hatch(1.6, #{ angle: [1.45] }), inks::fine("#5d6b55", 0.5));
	drop.add(blade, inks::fine("#4e5a48", 0.8));
}
// the flower hanging from the stem's end: three long petals and the
// little cup inside, its notch marked
let H = P + vec2(-40, 24);
drop.add(shapes::closed(shapes::ellipse_points(H + vec2(0, -2), 6.0, 5.0, 10)).hatch(1.0, #{ angle: [0.3] }), inks::fine("#4e5a48", 0.7));
for (q, k) in [[-14.0, 0.18], [0.0, 0.0], [14.0, -0.18]] {
	let tip = H + vec2(q[0] * 1.3, 62);
	let petal = shapes::closed(shapes::curve([H + vec2(q[0] * 0.3, 2), H + vec2(q[0] + 10.0, 24), tip + vec2(4, -6), tip, tip + vec2(-4, -6), H + vec2(q[0] - 10.0, 24)], 4));
	drop.add(petal.copy(), inks::fine(LETTER_INK, 0.8));
	drop.add(new_polyline([H + vec2(q[0] * 0.3, 6), H + vec2(q[0] * 0.9, 30), tip + vec2(0, -10)]), inks::fine(LETTER_SHADOW, 0.5));
}
drop.add(new_polyline([H + vec2(-7, 42), H + vec2(0, 48), H + vec2(7, 42)]), inks::detail("#4e5a48", 1.2));
// a strip of paper pasted over its stem
let strip = shapes::closed([P + vec2(4, 130), P + vec2(74, 118), P + vec2(78, 146), P + vec2(8, 158)]);
drop.add(strip.copy().hatch(2.0, #{ angle: [0.6], roughness: 0.4 }), inks::fine("#c9bfae", 0.5));
drop.add(strip, inks::fine(LETTER_SHADOW, 0.7));

drop.translate_by(P * -1.0).scale_by(vec2(1.45, 1.45)).translate_by(vec2(985, 1010));

let notes_canvas = new_canvas();
notes_canvas.add(bg::note(story::page_text("letter"), vec2(110, 1350), 760, 26.0));
let ghost = bg::backwards(story::ghost("letter"), vec2(700, 1460), 380, 30.0, -0.04);

leaf.figures.add(sheet_canvas).add(drop).add(notes_canvas).add(ghost);
journal_entry.add(bg::page(leaf));

// ==== new_moon ====

// Night the ninth: the new moon, and the Glass as dark as it: a black disc
// of ice, Father's grid scored on it, and in it the Breather cut open
// with his saw, a square of black water, one cell of the grid. In the
// water her face, as pale as breath, looking up, her hair spread out under
// the ice, and her red mitten come up over the edge, reaching for the
// skates left neatly side by side; the lantern burning down; the saw. On
// the ice the snow has written HER NAME. over it and NOT MINE. under it.
// Below, what she could not say, the old way, the name cipher, keyed by
// her own name (the snow says whose: the copybook's worked SELA is the
// wrong one): her confession, signed. In the other hand: come down to
// me; I will hold you.

seed(191);

const NEW_MOON_INK = bg::ink();
const NEW_MOON_NIGHT = bg::night();
const NEW_MOON_SHADOW = bg::shadow();
const NEW_MOON_RED = bg::red();
const NEW_MOON_GLACIER = bg::glacier();

let secrets = chain("black_glass").run();
let sealed = secrets.text("last.cipher_text");

let leaf = bg::leaf("new_moon", 81);
bg::heading(leaf, story::night("new_moon"), 1.0, story::ice_moon("new_moon"));

let C = vec2(600, 526);
const NEW_MOON_R = 326.0;
const NEW_MOON_CELL = 172.0;
let H = C + vec2(-10, 12);
let L = H + vec2(118, -124);

// a line drawn as light: slivers along it `w` wide
fn light_lines(p, w) {
	let out = new_path().append(p.subpaths().map(|s| {
		let b = s.bounds();
		let n = max(3, ((b.max.x - b.min.x + b.max.y - b.min.y) / 2.5).to_int());
		let pts = [];
		for q in s.points_along(n) { pts.push(q.position); }
		shapes::sliver(pts, w)
	}));
	out
}
fn old_way(size) {
	#{
		style: new_style(new_brush_style(bg::ink(), "Rough Ink", size * 0.04, #{ min_pressure: 0.5, max_pressure: 0.8, pressure_profile: "taper", pressure_wander: 0.15, color_jitter: 0.06 }),
			new_handwriting_style(#{ glyph_rotation_jitter: 0.07, glyph_position_jitter: [size * 0.04, size * 0.06], glyph_scale_jitter: 0.09, baseline_wander: size * 0.16 })),
		type: new_type_style(glyphset("plain"), size, #{ glyph_tracking: 0.16 }),
		paragraph: new_paragraph_style(#{ line_height: 1.6, line_start_jitter: size * 0.12 }),
	}
}

let disc = new_circle(C, NEW_MOON_R);
let half = NEW_MOON_CELL / 2.0;

// ---- the Breather, sawn open ----

let corner = [vec2(-1, -1), vec2(1, -1), vec2(1, 1), vec2(-1, 1)];
let hole_pts = [];
for e in 0..4 {
	let a = H + corner[e] * half;
	let b = H + corner[(e + 1) % 4] * half;
	for j in 0..8 { hole_pts.push(a + (b - a) * (j / 8.0) + vec2(chance::either_way(7, e * 8 + j, 1), chance::either_way(7, e * 8 + j, 2)) * 1.4); }
}
let hole = shapes::closed(hole_pts);
let ice_holes = new_path();
// the cut faces catch the lantern; the saw ran on past each corner
for e in 0..4 {
	let a = H + corner[e] * half;
	let b = H + corner[(e + 1) % 4] * half;
	let u = (b - a).normalized();
	let lit = 1.0 - ((a + b) / 2.0 - L).length() / 420.0;
	ice_holes.append(shapes::sliver([a + u * 2.0, (a + b) / 2.0, b - u * 2.0], 2.6 + 2.4 * max(lit, 0.0)));
	ice_holes.append(shapes::sliver([b, b + u * (10.0 + 10.0 * chance::of(11, e, 1)), b + u * (18.0 + 12.0 * chance::of(11, e, 2))], 2.6));
	ice_holes.append(shapes::sliver([a, a - u * (8.0 + 10.0 * chance::of(11, e, 3)), a - u * (16.0 + 10.0 * chance::of(11, e, 4))], 2.4));
}
// Father's grid, scored, the Breather one square of it
let grid = new_path();
for k in -3..=3 {
	let x = H.x - half + NEW_MOON_CELL * k;
	let y = H.y - half + NEW_MOON_CELL * k;
	grid.append(bg::rect(x - 1.6, C.y - NEW_MOON_R, x + 1.6, C.y + NEW_MOON_R));
	grid.append(bg::rect(C.x - NEW_MOON_R, y - 1.75, C.x + NEW_MOON_R, y + 1.75));
}
ice_holes.append(grid);
// cracks off the corners
let corner_angle = [-0.75 * PI(), -0.25 * PI(), 0.25 * PI(), 0.75 * PI()];
for (q, k) in corner {
	let a0 = corner_angle[k] - 0.5;
	ice_holes.append(bg::cracks(H + q * (half + 4.0), 3, 70.0 + 30.0 * chance::of(13, k, 1), 130 + k, a0, 1.0));
}
// the rim of the dark moon, just lit
ice_holes.append(shapes::sliver(shapes::arc_points(C, NEW_MOON_R - 4.0, 0.0, 2.0 * PI(), 120), 2.8));

// ---- her face in the water, and her hair out under the ice ----

let F = H + vec2(-4, 2);
let outline = (0..36).map(|j| {
	let t = 2.0 * PI() * j / 36.0;
	let y = -t.cos() * 50.0;
	F + vec2(t.sin() * 36.0 * (1.0 - 0.3 * max(0.0, y / 50.0)), y)
});
let face_shape = shapes::closed(outline);
let water_lit = new_path().append(face_shape);
// her face, pale in the water: drawn in ink on the pale
let face_ink = new_canvas();
let inset = outline.map(|p| F + (p - F) * 0.78 + vec2(-3, -2));
face_ink.add(face_shape.copy().erase_inside(shapes::closed(inset), #{ fill_rule: "nonzero" }).hatch(1.9, #{ angle: [0.5], roughness: 0.4 }), inks::fine(NEW_MOON_GLACIER, 0.55));
for sd in [-1.0, 1.0] {
	let at = F + vec2(sd * 14.0, -9);
	face_ink.add(shapes::closed(shapes::ellipse_points(at + vec2(0, -2), 12.0, 8.0, 16)).hatch(1.6, #{ angle: [0.4] }), inks::fine(NEW_MOON_GLACIER, 0.45));
	let e = art::eye(at, 17.0, #{ seed: if sd < 0.0 { 21 } else { 22 }, openness: 0.4, gaze: 0.0, messiness: 0.05 });
	face_ink.add(e.lines, inks::detail(NEW_MOON_INK, 0.8));
	face_ink.add(inks::solid(new_circle(at + vec2(0, 0.5), e.iris_radius * 0.5), 0.7), inks::fill(NEW_MOON_NIGHT, 0.7));
	face_ink.add(new_curve([F + vec2(sd * 6, -21), F + vec2(sd * 14, -24), F + vec2(sd * 23, -20)]), inks::fine(NEW_MOON_INK, 0.8));
}
face_ink.add(new_tube([F + vec2(2, -8), F + vec2(3, 2), F + vec2(5, 10)], [0.6, 2.4, 1.6]).hatch(0.9, #{ angle: [0.9] }), inks::fine(NEW_MOON_GLACIER, 0.6));
face_ink.add(new_polyline([F + vec2(-5, 12), F + vec2(-1, 13.5), F + vec2(1, 13.5), F + vec2(5, 12)]), inks::fine(NEW_MOON_INK, 0.7));
face_ink.add(new_curve([F + vec2(-11, 24), F + vec2(-4, 22), F + vec2(0, 23), F + vec2(4, 22), F + vec2(11, 24)]), inks::detail(NEW_MOON_INK, 0.8));
face_ink.add(shapes::closed(shapes::curve([F + vec2(-9, 25), F + vec2(0, 30), F + vec2(9, 25), F + vec2(0, 27)], 3)).hatch(1.0, #{ angle: [0.2] }), inks::fine(NEW_MOON_GLACIER, 0.5));
face_ink.add(inks::solid(new_circle(F + vec2(15, 5), 1.9), 0.6), inks::fill(NEW_MOON_INK, 0.6));
// her hair: strand by strand from her brow and temples, out every way the
// water took it, swaying, the ends under the ice
let strands_in = new_path();
let strands_out = new_path();
for k in 0..16 {
	let t = k / 15.0;
	let a = PI() * (0.88 + 1.24 * t) + 0.05 * chance::either_way(17, k, 1);
	let d = shapes::polar(a);
	let across = vec2(-d.y, d.x);
	let len = 90.0 + 120.0 * chance::of(17, k, 2);
	// the water lays the hair back and over to each side, in long waves
	let sweep = (t - 0.5) * 2.4;
	let phase = 6.28 * chance::of(17, k, 3);
	for s in 0..5 {
		let p = F + vec2(d.x * 34.0, d.y * 47.0) + across * (4.6 * (s - 2.0));
		let pts = [p];
		let n = 44;
		let mine = len * (0.75 + 0.12 * s * chance::of(17, k * 5 + s, 4));
		for j in 0..n {
			let u = j / n.to_float();
			let ang = a + sweep * 0.8 * u.sqrt() + 0.6 * (u * 4.2 + phase + 0.18 * s).sin() * u;
			p += shapes::polar(ang) * (mine / n);
			pts.push(p);
		}
		let strand = new_polyline(pts);
		if s % 2 == 1 { strands_in.append(strand); }
		strands_out.append(strand);
	}
}
strands_in.erase_outside(hole.copy(), #{ fill_rule: "nonzero" });
strands_in.erase_inside(shapes::closed(shapes::ellipse_points(F + vec2(0, -2), 50.0, 64.0, 40)), #{ fill_rule: "nonzero" });
strands_out.erase_inside(hole.copy(), #{ fill_rule: "nonzero" });
water_lit.append(light_lines(strands_in, 2.2));
ice_holes.append(light_lines(strands_out, 2.0));

// ---- on the ice: the saw, the lantern, her skates, her tracks ----

// the saw, put down
let SA = H + vec2(-236, -40);
let SB = H + vec2(-140, 140);
let along = (SB - SA).normalized();
let across = vec2(-along.y, along.x);
let blade_l = [];
let blade_r = [];
let teeth = [];
for j in 0..=30 {
	let t = j / 30.0;
	let c = SA + (SB - SA) * t;
	let w = 13.0 - 5.0 * t;
	blade_l.push(c - across * w);
	blade_r.push(c + across * w);
}
for j in 0..36 {
	let t = 0.03 + 0.95 * j / 36.0;
	let c = SA + (SB - SA) * t;
	let w = 13.0 - 5.0 * t;
	teeth.push(c + across * w);
	teeth.push(c + across * (w + 6.0) + along * 3.0);
}
let blade = shapes::closed(blade_l + shapes::reversed(blade_r));
let handle = new_tube([SA + across * -24.0 - along * 20.0, SA - along * 22.0, SA + across * 24.0 - along * 24.0], [10.0, 11.0, 10.0]);
let shank = new_tube([SA - along * 20.0, SA - along * 8.0, SA + along * 4.0], [6.0, 6.0, 8.0]);
let saw_holes = new_path().append(blade).append(handle).append(shank).append(shapes::closed(teeth + [SB + across * 8.0, SB + across * 3.0]));
ice_holes.append(saw_holes);

// the lantern, burning low
let lamp_holes = new_path();
lamp_holes.append(bg::rect(L.x - 14, L.y - 42, L.x + 14, L.y + 6));
lamp_holes.append(shapes::closed([L + vec2(-13, -46), L + vec2(-5, -59), L + vec2(5, -59), L + vec2(13, -46)]));
lamp_holes.append(bg::rect(L.x - 17, L.y + 6, L.x + 17, L.y + 14));
for k in 0..14 {
	let a = 2.0 * PI() * (k + 0.4 * chance::of(19, k, 1)) / 14.0;
	let d = shapes::polar(a);
	lamp_holes.append(shapes::sliver([L + vec2(0, -20) + d * 34.0, L + vec2(0, -20) + d * 42.0, L + vec2(0, -20) + d * (50.0 + 14.0 * chance::of(19, k, 2))], 2.6));
}
ice_holes.append(lamp_holes);

// her skates, side by side, lying as she left them, toes to the water
fn skate(heel, s) {
	let p = |x, y| heel + vec2(-x * s, y * s);
	let boot = shapes::closed(shapes::curve([p.call(0, 0), p.call(-2, -30), p.call(2, -62), p.call(16, -64), p.call(20, -34), p.call(30, -20), p.call(56, -14), p.call(70, -6), p.call(70, 0)], 4));
	let blade = shapes::sliver(shapes::curve([p.call(-4, 9), p.call(30, 10), p.call(66, 9), p.call(80, 4), p.call(84, -3)], 4), 3.4 * s);
	let laces = (0..6).map(|j| [p.call(4 + 2 * j, -56 + 7 * j), p.call(14 + 2 * j, -54 + 7 * j)]);
	#{ boot: boot, blade: blade, laces: laces }
}
let K = H + vec2(half + 36, 34);
let skates = [skate(K + vec2(116, 2), 0.95), skate(K + vec2(124, 52), 0.95)];
let skate_ink = new_canvas();
for sk in skates {
	ice_holes.append(sk.boot);
	ice_holes.append(sk.blade);
	skate_ink.add(sk.boot.copy().hatch(1.6, #{ angle: [0.9], roughness: 0.3 }), inks::fine(NEW_MOON_INK, 0.55));
	skate_ink.add(sk.boot.copy(), inks::detail(NEW_MOON_INK, 1.0));
	skate_ink.add(sk.blade.copy(), inks::fine(NEW_MOON_INK, 0.6));
}
// her tracks in, to them; none out
let track = bg::skate_track([C + vec2(236, 236), C + vec2(262, 180), C + vec2(268, 128)], 44.0, 6.0, 2.8, 23);
ice_holes.append(track);

// ---- the snow: her name over it, not mine under it ----

let words = story::last_snow();
let stop = words.index_of(". ");
let over = words.sub_string(0, stop + 1);
let under = words.sub_string(stop + 2);
fn arc_letters(text, centre, r, a_mid, step, up, seed) {
	let n = 0;
	for ch in text.chars() { n += if ch == ' ' { 0.6 } else { 1.0 }; }
	let span = step * (n - 1.0) / r;
	let a = if up { a_mid - span / 2.0 } else { a_mid + span / 2.0 };
	let out = [];
	let k = 0;
	for ch in text.chars() {
		if ch == ' ' { a += (if up { 1.0 } else { -1.0 }) * step * 0.6 / r; continue; }
		out.push([ch, centre + shapes::polar(a) * (r + 5.0 * chance::either_way(seed, k, 1)), chance::of(seed, k, 2) * 0.5]);
		a += (if up { 1.0 } else { -1.0 }) * step / r;
		k += 1;
	}
	out
}
let snow = new_path().append(arc_letters(over, C, NEW_MOON_R - 58.0, -PI() / 2.0, 54.0, true, 29).map(|f| bg::flake_holes(bg::flake(f[0], f[1], 21.0, f[2]), 3.5)));
for f in arc_letters(under, C, NEW_MOON_R - 58.0, PI() / 2.0, 54.0, false, 31) { snow.append(bg::flake_holes(bg::flake(f[0], f[1], 21.0, f[2]), 3.5)); }
ice_holes.append(snow);

// ---- the darks ----

let night = new_canvas();
let ice_region = disc.copy();
ice_holes.append(hole);
night.add(bg::dark_about(ice_region, ice_holes, L + vec2(0, -20), 1.0, [70.0, 130.0, 200.0, 280.0, 370.0, 470.0, 580.0], [0.42, 0.5, 0.58, 0.66, 0.74, 0.82, 0.88, 0.94], bg::glow([[0.0, "#2c3b46"], [0.3, bg::deep()], [1.0, NEW_MOON_NIGHT]], L, 600.0), 1.7));
let water = new_canvas();
water.add(bg::dark_about(hole.copy(), water_lit, F, 1.1, [50.0, 74.0, 100.0], [0.62, 0.8, 0.98, 1.12], NEW_MOON_NIGHT, 1.45));

// ---- over it: the saw's steel, the lantern, the mitten at the edge ----

let things = new_canvas();
things.add(blade.copy().hatch(2.2, #{ angle: [1.16] }), inks::fine(NEW_MOON_SHADOW, 0.5));
things.add(new_polyline(blade_l), inks::detail(NEW_MOON_INK, 0.9));
things.add(new_polyline(teeth), inks::detail(NEW_MOON_INK, 0.8));
things.add(handle.copy(), inks::detail(NEW_MOON_INK, 0.9));
things.add(handle.copy().hatch(2.0, #{ angle: [0.3] }), inks::fine("#5b4a36", 0.5));
things.add(shank, inks::detail(NEW_MOON_INK, 0.9));
things.add(new_circle(L + vec2(0, -66), 7.0), inks::detail(NEW_MOON_INK, 1.0));
things.add(shapes::closed([L + vec2(-13, -46), L + vec2(-5, -59), L + vec2(5, -59), L + vec2(13, -46)]), inks::contour(NEW_MOON_INK, 1.1));
things.add(bg::rect(L.x - 15, L.y - 46, L.x + 15, L.y - 42), inks::detail(NEW_MOON_INK, 1.0));
things.add(bg::rect(L.x - 14, L.y - 42, L.x + 14, L.y + 6), inks::contour(NEW_MOON_INK, 1.0));
for xx in [-14.0, -5.0, 5.0, 14.0] { things.add(new_line(L + vec2(xx, -42), L + vec2(xx, 6)), inks::detail(NEW_MOON_INK, 0.8)); }
things.add(shapes::closed([L + vec2(0, -24), L + vec2(2, -19), L + vec2(2, -16), L + vec2(0, -14), L + vec2(-2, -16), L + vec2(-2, -19)]), inks::detail(NEW_MOON_INK, 0.8));
things.add(bg::rect(L.x - 17, L.y + 6, L.x + 17, L.y + 14).hatch(1.6, #{ angle: [0.0] }), inks::fine(NEW_MOON_INK, 0.7));
// her left hand, in its red mitten, come up over the edge of the ice
let M = H + vec2(half - 6, 22);
let mitten = shapes::closed(shapes::curve([M + vec2(-34, -14), M + vec2(-4, -17), M + vec2(16, -16), M + vec2(30, -10), M + vec2(34, 0), M + vec2(30, 10), M + vec2(14, 15), M + vec2(-4, 14), M + vec2(-34, 13)], 4));
let thumb = shapes::closed(shapes::curve([M + vec2(-2, -15), M + vec2(8, -26), M + vec2(18, -27), M + vec2(20, -20), M + vec2(12, -15)], 4));
for part in [mitten, thumb] {
	things.add(part.copy().hatch(1.2, #{ angle: [0.6, 2.1], roughness: 0.3 }), inks::fine(NEW_MOON_RED, 0.75));
	things.add(part.copy(), inks::detail("#5a0f0c", 1.0));
}
for j in 0..5 { things.add(new_line(M + vec2(-30 + 3 * j, -13), M + vec2(-30 + 3 * j, 12)), inks::fine("#5a0f0c", 0.6)); }
things.add(new_polyline([M + vec2(-44, -12), M + vec2(-34, -14)]), inks::fine(NEW_MOON_SHADOW, 0.6));
things.add(new_polyline([M + vec2(-44, 12), M + vec2(-34, 13)]), inks::fine(NEW_MOON_SHADOW, 0.6));
things.add(skate_ink);
for sk in skates { for l in sk.laces { things.add(new_line(l[0], l[1]), inks::fine(NEW_MOON_SHADOW, 0.5)); } }
things.add(disc.copy(), inks::contour(NEW_MOON_INK, 1.4));
things.add(new_circle(C, NEW_MOON_R + 8.0), inks::fine(NEW_MOON_INK, 0.6));

// ---- what she cannot say, the old way ----

let conf = story::confession();
let out = "";
let k = 0;
for ch in conf.chars() {
	let up = ch.to_upper();
	if bg::ABC().contains(up) { out += sealed[k]; k += 1; } else { out += ch; }
}
let text = new_canvas();
text.add(write_block(out, vec2(124, 912), 960, old_way(27.0)).canvas);
text.add(bg::note(story::page_text("new_moon"), vec2(110, 1196), 980, 26.0));
let ghost = bg::backwards(story::ghost("new_moon"), vec2(640, 1446), 440, 32.0, -0.03);

leaf.figures.add(night).add(water).add(face_ink).add(things).add(text).add(ghost);
journal_entry.add(bg::page(leaf));
