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

import "lib/inks" as inks;
import "lib/shapes" as shapes;
import "lib/leaves" as leaves;
import "lib/chance" as chance;
import "lib/story" as story;
import "lib/black_glass" as bg;

const INK = bg::ink();
const TEAL = bg::glacier();
seed(111);

let leaf = bg::leaf("chart", 11);
bg::heading(leaf, story::night("chart"), 0.5, story::ice_moon("chart"));

const GX = 250.0;
const GY = 276.0;
const CELL = 96.0;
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
	let x = GX + CELL * k;
	let y = GY + CELL * k;
	scores.append(bg::rect(x - 1.6, GY, x + 1.6, GY + CELL * 8));
	scores.append(bg::rect(GX, y - 1.75, GX + CELL * 8, y + 1.75));
}
// the Breather: frost flowers round it, the ice-moon in it
let flowers = new_path();
for k in 0..26 {
	let a = 2.0 * PI() * (k + 0.4 * chance::of(4, k, 1)) / 26.0;
	let at = D5 + vec2(a.cos() * 46.0, a.sin() * 34.0);
	flowers.append(bg::frost(at, a + 0.4 * chance::either_way(4, k, 2), 10.0 + 9.0 * chance::of(4, k, 3), 1, 60 + k));
}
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
	let o = [];
	for j in 0..pts.len() {
		let a = pts[min(j + 1, pts.len() - 1)] - pts[max(j - 1, 0)];
		let u = a.normalized();
		o.push(pts[j] + vec2(-u.y, u.x) * d);
	}
	o
};
let skates = new_path();
skates.append(bg::skate_track(side.call(out_route, -11.0), 54.0, 7.0, 3.0, 21));
skates.append(bg::skate_track(side.call(out_route, 11.0), 58.0, 7.0, 3.0, 22));
let round = [];
for j in 0..=40 {
	let a = -0.3 - 2.0 * PI() * j / 40.0;
	round.push(D5 + vec2(a.cos() * 82.0, a.sin() * 66.0));
}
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
	for at in [vec2(GX + CELL * (k + 0.5), GY - 4), vec2(GX + 4, GY + CELL * (k + 0.5))] {
		buds.append(new_circle(at, 12.5));
	}
	let l = leaves::centred(bg::ABC().sub_string(k, 1), vec2(GX + CELL * (k + 0.5), GY - 4), bg::label_hand(19.0));
	let r = leaves::centred(`${k + 1}`, vec2(GX + 4, GY + CELL * (k + 0.5)), bg::label_hand(19.0));
	names.add(l).add(r);
}
let bubbles = bg::bubbles(ice, new_path().append(buds.copy()).append(new_circle(D5, 150.0)).append(new_circle(THUMB, 70.0)), 60, 2.4, 9);

let holes = new_path().append(scores).append(flowers).append(ice_moon.copy()).append(cracks).append(thumb.copy())
	.append(reed_bed.copy()).append(jetty.copy()).append(skates).append(marks).append(buds.copy()).append(bubbles);
let black = new_canvas();
bg::dark_about(black, ice, holes, D5, 0.85, [46.0, 100.0, 180.0, 300.0], [0.3, 0.42, 0.56, 0.7, 0.82], bg::ice_glow(D5, 560.0), 1.75);

// ---- in ink: the shore and the land, the things on it ----

let land = new_canvas();
land.add(shore, inks::contour(INK, 1.4));
let tufts = new_path();
for k in 0..170 {
	let j = (n * chance::of(3, k, 1)).to_int();
	let p = shore_pts[j];
	let out = (p - C).normalized();
	let at = p + out * (8.0 + 46.0 * chance::of(3, k, 2));
	if at.x < 70.0 || at.x > 1130.0 || at.y < 196.0 || at.y > 1120.0 { continue; }
	for t in [-0.3, 0.0, 0.3] { tufts.append(new_line(at, at + vec2(t * 6.0, -6.0 - 4.0 * chance::of(3, k, 3)))); }
}
land.add(tufts, inks::fine(INK, 0.7));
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
land.add(pines, inks::detail(INK, 0.9));
// the off-ice squares, in pencil
let pencil = new_path();
for k in 0..=8 {
	pencil.append(new_line(vec2(GX + CELL * k, GY), vec2(GX + CELL * k, GY + CELL * 8)));
	pencil.append(new_line(vec2(GX, GY + CELL * k), vec2(GX + CELL * 8, GY + CELL * k)));
}
pencil.erase_inside(shore, #{ fill_rule: "nonzero" });
pencil.erase_inside(buds, #{ fill_rule: "nonzero" });
land.add(pencil, inks::pencil("#7b8088", 0.6));
// the house, the ice house, the jetty's planks
let house = shapes::closed([vec2(112, 930), vec2(112, 872), vec2(150, 838), vec2(188, 872), vec2(188, 930)]);
land.add(house, inks::contour(INK, 1.2));
land.add(bg::rect(141, 902, 159, 930), inks::detail(INK, 0.9));
land.add(bg::rect(124, 880, 136, 892), inks::detail(INK, 0.8));
land.add(bg::rect(164, 880, 176, 892), inks::detail(INK, 0.8));
land.add(new_polyline([vec2(170, 852), vec2(170, 834), vec2(178, 834), vec2(178, 860)]), inks::detail(INK, 0.9));
land.add(bg::rect(122, 742, 178, 786), inks::contour(INK, 1.2));
land.add(new_polyline([vec2(114, 744), vec2(150, 718), vec2(186, 744)]), inks::contour(INK, 1.2));
land.add(bg::rect(122, 742, 178, 786).hatch(3.2, #{ angle: [0.0], roughness: 0.4 }), inks::fine(bg::shadow(), 0.6));
land.add(jetty, inks::contour(INK, 1.0));
for x in [196.0, 214.0, 232.0, 250.0, 268.0, 286.0, 304.0] { land.add(new_line(vec2(x, 866), vec2(x, 880)), inks::fine(INK, 0.6)); }
// the brook, in from the north-west
let brook = shapes::curve([vec2(352, 186), vec2(372, 220), vec2(356, 254), vec2(380, 292)], 8);
land.add(new_polyline(brook), inks::detail(TEAL, 1.0));
land.add(new_polyline(shapes::offset(brook, 6.0)), inks::fine(TEAL, 0.7));
// the reeds, and the Thumb's tree
let reeds = new_path();
for k in 0..110 {
	let u = vec2(chance::either_way(8, k, 1), chance::either_way(8, k, 2));
	if u.length() > 1.0 { continue; }
	let at = REEDS + vec2(u.x * 26.0, u.y * 80.0 + 8.0);
	reeds.append(new_line(at, at + vec2(2.0 * chance::either_way(8, k, 3), -12.0 - 10.0 * chance::of(8, k, 4))));
}
land.add(reeds, inks::fine(INK, 0.8));
land.add(thumb, inks::detail(INK, 1.0));
land.add(thumb.hatch(3.4, #{ angle: [0.5], roughness: 0.5 }).erase_inside(shapes::closed(shapes::ellipse_points(THUMB + vec2(-8, -4), 26.0, 12.0, 20)), #{ fill_rule: "nonzero" }), inks::fine(bg::shadow(), 0.6));
let tree = THUMB + vec2(4, -2);
land.add(new_polyline([tree + vec2(0, 4), tree + vec2(-1, -24), tree + vec2(-10, -36)]), inks::detail(INK, 1.1));
land.add(new_polyline([tree + vec2(-1, -14), tree + vec2(9, -24), tree + vec2(12, -32)]), inks::detail(INK, 0.9));
// the ice-moon, drawn as she draws the moon
land.add(ice_moon, inks::detail(INK, 0.8));
land.add(shapes::closed(shapes::ellipse_points(D5 + vec2(-4, -3), 6.0, 4.0, 14)).hatch(2.0, #{ angle: [0.7] }), inks::fine(bg::shadow(), 0.6));
land.add(shapes::closed(shapes::ellipse_points(D5 + vec2(5, 5), 4.0, 3.0, 12)).hatch(2.0, #{ angle: [0.7] }), inks::fine(bg::shadow(), 0.6));
// a north mark
let north = vec2(1080, 258);
land.add(new_polyline([north + vec2(-9, 18), north + vec2(0, -26), north + vec2(9, 18), north + vec2(0, 8), north + vec2(-9, 18)]), inks::detail(INK, 1.0));
land.add(shapes::closed([north + vec2(0, -26), north + vec2(9, 18), north + vec2(0, 8)]).hatch(1.6, #{ angle: [0.0] }), inks::fine(INK, 0.7));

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
words.add(bg::note(story::text("chart"), vec2(110, 1166), 980, 26.0));
let ghost = new_canvas();
ghost.add(bg::backwards(story::ghost("chart"), vec2(770, 1392), 330, 27.0, -0.04));
ghost.add(bg::backwards(story::ghost("jetty"), vec2(34, 980), 200, 22.0, 0.05));

leaf.figures.add(black).add(land).add(names).add(words).add(ghost);
journal_entry.add(bg::page(leaf));
