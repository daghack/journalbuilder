// V, the Watcher: a storm come in off the sea in the shape of a man, his
// head haloed, his eyes two lamps, reaching down a clawed hand of cloud
// for the lighthouse at the end of the coast road; the telegraph poles
// run out along the road to it. In the clear sky over the sea some of the
// stars are joined, as the old maps join them, and they spell in three
// rows: word then letter (how Justice's blade is to be read).

import "lib/inks" as inks;
import "lib/chance" as chance;
import "lib/shapes" as shapes;
import "lib/engraving" as engraving;
import "lib/undertide" as ut;
import "lib/story" as story;

const INK = ut::ink();
const INDIGO = ut::indigo();
const TEAL = ut::teal();
const SEA = ut::sea();
const BLOOD = ut::blood();
seed(5501);

let leaf = ut::leaf("watcher", 55);
ut::card(leaf, "V", "THE WATCHER");
let B = ut::card_box();
let OUT = ut::outside();
let NZ = #{ fill_rule: "nonzero" };

fn limb(pts, widths) { shapes::shape(shapes::tube(pts, widths)) }

// Hatching `gap` apart at `angle` across `region`, `holes` left bare, in
// an Ink Pen `width` wide coloured by `colour` (a gradient, say): a canvas.
fn streaked(region, holes, gap, angle, width, colour) {
	let lines = region.hatch(gap, #{ angle: [angle], roughness: gap * 0.35, fill_rule: "nonzero" });
	if !holes.is_empty { lines.erase_inside(holes, #{ fill_rule: "nonzero" }); }
	new_canvas().add(lines, new_style(new_brush_style(colour, "Ink Pen", width, #{ min_pressure: 0.55, max_pressure: 0.9, pressure_profile: "constant", color_jitter: 0.04 }), inks::hand(1, 0.0, 0.0)))
}

// ---- the stars that spell ----

// Each letter's strokes on a box 0.7 wide and 1 high.
let LETTERS = #{
	W: [[[0.0, 0.0], [0.17, 1.0], [0.35, 0.38], [0.53, 1.0], [0.7, 0.0]]],
	O: [[[0.35, 0.0], [0.68, 0.28], [0.62, 0.82], [0.3, 1.0], [0.02, 0.7], [0.08, 0.2], [0.35, 0.0]]],
	R: [[[0.0, 1.0], [0.0, 0.0], [0.52, 0.08], [0.6, 0.38], [0.04, 0.5], [0.64, 1.0]]],
	D: [[[0.0, 0.0], [0.0, 1.0], [0.46, 0.9], [0.68, 0.5], [0.46, 0.1], [0.0, 0.0]]],
	T: [[[0.0, 0.0], [0.35, 0.02], [0.7, 0.0]], [[0.35, 0.02], [0.35, 1.0]]],
	H: [[[0.0, 0.0], [0.0, 0.5], [0.0, 1.0]], [[0.7, 0.0], [0.7, 0.5], [0.7, 1.0]], [[0.0, 0.5], [0.7, 0.5]]],
	E: [[[0.64, 0.0], [0.0, 0.0], [0.0, 0.5], [0.0, 1.0], [0.64, 1.0]], [[0.0, 0.5], [0.48, 0.5]]],
	N: [[[0.0, 1.0], [0.0, 0.0], [0.7, 1.0], [0.7, 0.0]]],
	L: [[[0.0, 0.0], [0.0, 1.0], [0.6, 1.0]]],
};
let SIZE = 76.0;
let PITCH = 76.0;
let star_lines = new_path();
let star_points = new_path();
let spelled = new_path();
for (row, ri) in story::watcher_text().split(" ") {
	for (ch, ci) in row.chars() {
		let o = vec2(140.0 + ci * PITCH + 8.0 * chance::either_way(56, ri * 10 + ci, 1), 196.0 + ri * 118.0 + 8.0 * chance::either_way(56, ri * 10 + ci, 2));
		let turn = 0.09 * chance::either_way(56, ri * 10 + ci, 3);
		let seen = [];
		for stroke in LETTERS[ch.to_string()] {
			let pts = [];
			for (q, qi) in stroke {
				let j = vec2(4.0 * chance::either_way(57, ri * 100 + ci * 10 + qi, 1), 4.0 * chance::either_way(57, ri * 100 + ci * 10 + qi, 2));
				pts.push(o + (vec2(q[0], q[1]) * SIZE).rotated(turn) + j + vec2(q[0] * 3.0, q[1] * 2.0));
			}
			for k in 0..pts.len() - 1 {
				let a = pts[k];
				let b = pts[k + 1];
				let way = (b - a).normalized();
				let d = (b - a).length();
				if d > 26.0 { star_lines.append(new_polyline([a + way * 12.0, b - way * 12.0])); }
			}
			for p in pts {
				let dup = false;
				for s in seen { if (s - p).length() < 4.0 { dup = true; } }
				if dup { continue; }
				seen.push(p);
				let big = chance::of(58, star_points.subpaths().len(), 1);
				if big > 0.55 { star_points.append(new_star(p, 14.0, 3.6, 4)); } else { star_points.append(new_circle(p, 5.6 + 2.0 * big)); }
			}
		}
		spelled.append(new_rectangle(o + vec2(SIZE * 0.35, SIZE * 0.5), SIZE * 0.7 + 30.0, SIZE + 30.0));
	}
}

// ---- the watcher ----

let HALO = vec2(800, 540);
let body_line = shapes::shape(shapes::loop_curve([vec2(560, 1230), vec2(585, 960), vec2(612, 790), vec2(660, 694), vec2(722, 664), vec2(714, 590), vec2(730, 484), vec2(800, 434),
	vec2(870, 470), vec2(892, 560), vec2(880, 648), vec2(930, 672), vec2(1030, 700), vec2(1150, 760), vec2(1170, 1230)], 6));
let arm = limb([vec2(650, 740), vec2(560, 790), vec2(470, 860), vec2(390, 950), vec2(338, 1010), vec2(304, 1046)], [150.0, 130.0, 108.0, 90.0, 76.0, 66.0]);
// Its billows: rounds along its edges.
let billows = new_path();
let lit = new_path();
let edge = new_path().append(body_line.copy());
for e in [body_line, arm] {
	for (at, k) in e.points_along(56) {
		let r = 22.0 + 30.0 * chance::of(59, k + (if e.is_empty { 0 } else { 0 }), 1);
		let c = at.position;
		billows.append(new_circle(c, r));
		// the moon catches the upper and left side of each
		let a0 = PI() * (0.95 + 0.25 * chance::either_way(59, k, 2));
		lit.append(shapes::sliver(shapes::arc_points(c, r * 0.84, a0, a0 + 1.4, 8), 2.0 + 1.4 * chance::of(59, k, 3)));
	}
}
// Inside, the folds of the storm, scratched out finer.
for k in 0..70 {
	let c = vec2(560.0 + 560.0 * chance::of(60, k, 1), 460.0 + 760.0 * chance::of(60, k, 2));
	let r = 16.0 + 30.0 * chance::of(60, k, 3);
	let a0 = PI() * (0.9 + 0.4 * chance::either_way(60, k, 4));
	lit.append(shapes::sliver(shapes::arc_points(c, r, a0, a0 + 1.1 + 0.6 * chance::of(60, k, 5), 8), 1.2 + 0.9 * chance::of(60, k, 6)));
}
// Its claws: four, hooked down over the light.
let PALM = vec2(300, 1050);
let claws = new_path();
for k in 0..4 {
	let spread = -0.75 + 0.5 * k;
	let way = shapes::polar(PI() * 0.62 + spread);
	let root = PALM + way * 26.0;
	let len = 112.0 + 26.0 * (1.0 - (spread.abs() / 0.75));
	let hook = vec2(-way.y, way.x) * (if spread < 0.0 { -1.0 } else { 1.0 });
	let pts = shapes::steps(6, |j| { let u = j / 6.0; root + way * (len * u) + hook * (len * 0.34 * u * u * u) });
	claws.append(limb(pts, [26.0, 22.0, 17.0, 12.0, 8.0, 4.0, 1.0]));
	lit.append(shapes::sliver(shapes::offset(pts, 6.0 * (if spread < 0.0 { 1.0 } else { -1.0 })).extract(0, 5), 2.2));
}
let watcher = new_path().append(body_line.copy()).append(arm.copy()).append(billows.copy()).append(claws.copy());
// His eyes, two lamps.
let eyes = new_path();
let eye_rings = new_path();
for (e, k) in [vec2(768, 554), vec2(838, 550)] {
	let tilt = if k == 0 { 0.18 } else { -0.18 };
	eyes.append(shapes::shape(shapes::ellipse_points(vec2(0, 0), 15.0, 8.0, 24).map(|q| e + q.rotated(tilt))));
	eye_rings.append(shapes::sliver(shapes::arc_points(e, 24.0, PI() * 1.1, PI() * 1.9, 8), 1.8));
}

// ---- the coast ----

let HORIZON = 1196.0;
let coast_pts = [vec2(B.px1 + 20, 1236), vec2(900, 1250), vec2(700, 1268), vec2(520, 1286), vec2(380, 1298), vec2(292, 1304), vec2(240, 1318), vec2(180, 1328), vec2(B.px0 - 20, 1336)];
let land = shapes::closed(coast_pts + [vec2(B.px0 - 20, B.py1 + 20), vec2(B.px1 + 20, B.py1 + 20)]);
let sea = shapes::closed([vec2(B.px0 - 20, HORIZON), vec2(B.px1 + 20, HORIZON)] + shapes::reversed(coast_pts).map(|p| p) + []);
let road_mid = shapes::curve([vec2(1060, 1450), vec2(860, 1372), vec2(620, 1334), vec2(420, 1316), vec2(262, 1312)], 8);
let road_w = [];
for j in 0..road_mid.len() { let t = j / (road_mid.len() - 1.0); road_w.push(72.0 * (1.0 - t) + 8.0 * t); }
let road = shapes::shape(shapes::tube(road_mid, road_w));
// The telegraph poles along it, and their wires.
let poles = new_path();
let bars = new_path();
let tops = [];
for k in 0..7 {
	let t = 0.06 + k * 0.135;
	let j = (t * (road_mid.len() - 1)).floor().to_int();
	let foot = road_mid[j] + vec2(0, -road_w[j] * 0.5 - 6.0);
	let tall = 176.0 * (1.0 - t) + 30.0 * t;
	let top = foot + vec2(0, -tall);
	poles.append(limb([foot, top], [max(2.0, tall * 0.028), max(1.4, tall * 0.018)]));
	let bw = tall * 0.2;
	bars.append(new_line(top + vec2(-bw, tall * 0.06), top + vec2(bw, tall * 0.06)));
	if tall > 120.0 { bars.append(new_line(top + vec2(-bw * 0.8, tall * 0.13), top + vec2(bw * 0.8, tall * 0.13))); }
	tops.push(#{ top: top, tall: tall, bw: bw });
}
let wires = new_path();
for k in 0..tops.len() - 1 {
	let a = tops[k];
	let b = tops[k + 1];
	for s in [-0.8, 0.0, 0.8] {
		let p0 = a.top + vec2(a.bw * s, a.tall * 0.06);
		let p1 = b.top + vec2(b.bw * s, b.tall * 0.06);
		let sag = 10.0 + 0.08 * (p1 - p0).length();
		wires.append(new_polyline(shapes::steps(12, |q| { let u = q / 12.0; p0 + (p1 - p0) * u + vec2(0, sag * 4.0 * u * (1.0 - u)) })));
	}
}

// ---- the lighthouse ----

let LH = vec2(214, 1312);
let tower = shapes::closed([LH + vec2(-20, 0), LH + vec2(-13, -150), LH + vec2(13, -150), LH + vec2(20, 0)]);
let gallery = new_rectangle(LH + vec2(0, -153), 40, 6);
let lantern = new_rectangle(LH + vec2(0, -170), 24, 28);
let cap = shapes::closed([LH + vec2(-15, -184), LH + vec2(0, -200), LH + vec2(15, -184)]);
let LAMP = LH + vec2(0, -170);
let lamp = new_circle(LAMP, 8);
let lamp_glow = new_path();
for r in [16.0, 24.0, 33.0] { lamp_glow.append(shapes::sliver(shapes::arc_points(LAMP, r, 0.0, 2.0 * PI(), 24), 2.2)); }
let beams = new_path()
	.append(shapes::closed([LAMP + vec2(10, -3), LAMP + vec2(330, -22), LAMP + vec2(330, 12), LAMP + vec2(10, 3)]))
	.append(shapes::closed([LAMP + vec2(-10, -4), LAMP + vec2(-140, -26), LAMP + vec2(-140, 20), LAMP + vec2(-10, 4)]));
let bands = new_path()
	.append(shapes::closed([LH + vec2(-18.6, -30), LH + vec2(-17.2, -60), LH + vec2(17.2, -60), LH + vec2(18.6, -30)]))
	.append(shapes::closed([LH + vec2(-15.8, -90), LH + vec2(-14.4, -120), LH + vec2(14.4, -120), LH + vec2(15.8, -90)]));
let house = new_path().append(tower.copy()).append(gallery.copy()).append(lantern.copy()).append(cap.copy());

// ---- the ink ----

let things = new_path().append(watcher.copy()).append(land.copy()).append(sea.copy()).append(OUT.copy());
let halo_disc = new_circle(HALO, 186);
let stars = ut::star_holes(ut::picture(), things.copy().append(halo_disc.copy()).append(spelled.copy()), 70, 61);
let streaks = new_path();
for k in 0..6 {
	let a = vec2(700.0 + 420.0 * chance::of(62, k, 1), 150.0 + 200.0 * chance::of(62, k, 2));
	let way = shapes::polar(PI() * 0.82);
	streaks.append(shapes::sliver([a, a + way * 160.0, a + way * 340.0], 6.0 + 5.0 * chance::of(62, k, 3)));
}
streaks.erase_inside(spelled.copy().append(halo_disc.copy()), NZ);
let sky_bare = things.copy().append(halo_disc.copy()).append(stars.copy()).append(star_points.copy()).append(streaks.copy()).append(beams.copy()).append(house.copy()).append(lamp_glow.copy());
// The sky, darkest overhead and lighter down to the sea; about the lamp,
// its light.
let LIGHT = 140.0;
let lamp_light = new_circle(LAMP, LIGHT);
let sky_colour = ut::glow([[0.0, SEA], [0.42, SEA], [0.56, TEAL], [0.74, INDIGO], [1.0, INK]], vec2(600, 2100), 1960.0);
let night = new_canvas();
let y0 = B.py0;
for band in [[880.0, 1.75], [1010.0, 1.45], [1110.0, 1.15], [HORIZON + 4.0, 0.85]] {
	let region = shapes::closed([vec2(B.px0, y0), vec2(B.px1, y0), vec2(B.px1, band[0]), vec2(B.px0, band[0])]);
	night.add(streaked(region, sky_bare.copy().append(lamp_light.copy()), 2.25, -0.38, band[1], sky_colour));
	y0 = band[0];
}
night.add(ut::glow_rings(lamp_light, sky_bare.copy().append(sea.copy()).append(land.copy()), LAMP, 30.0, LIGHT, 2.6, [0.45, 0.6, 0.8, 1.0], #{ seed: 2, colour: ut::glow([[0.0, SEA], [1.0, TEAL]], LAMP, LIGHT) }));
// The joins between the stars that spell, drawn in as the old maps draw them.
night.add(star_lines, inks::detail(SEA, 1.5));
// The halo: rings of it behind his head.
let halo = new_canvas();
let halo_rings = new_path();
for k in 0..20 { halo_rings.append(new_circle(HALO, 120.0 + k * 3.4)); }
halo_rings.append(new_circle(HALO, 186.0));
halo.add(halo_rings.erase_inside(watcher.copy().append(OUT.copy()), NZ), inks::fine(TEAL, 0.8));

let storm = new_canvas();
engraving::mass(storm, watcher, lit.copy().append(eyes.copy()).append(eye_rings.copy()).append(land.copy()).append(sea.copy()).append(OUT.copy()), INK, 1.25);

let coast = new_canvas();
let glints = engraving::moon_road(800.0, HORIZON + 4.0, 1300.0, 40.0, 5);
engraving::black_water(coast, sea, beams.copy().append(house.copy()).append(lamp_glow.copy()).append(watcher.copy()).append(glints).append(OUT.copy()), INK, #{ gap: 2.6, seed: 3 });
// The shore in the moon: grass, combed by the wind, and the road pale.
coast.add(ut::hatched(land, road.copy().append(OUT.copy()), 2.4, 0.12, #{ roughness: 1.0 }), inks::fine(INDIGO, 1.5));
coast.add(ut::hatched(land, road.copy().append(OUT.copy()), 3.4, -0.5, #{ roughness: 1.4 }), inks::fine(INK, 1.1));
coast.add(road.copy().erase_inside(OUT, NZ), inks::detail(INK, 1.0));
coast.add(ut::hatched(road, OUT, 4.2, 0.0, #{ roughness: 1.0 }), inks::fine(TEAL, 0.6));
engraving::mass(coast, poles, new_path(), INK, 1.0);
coast.add(bars, inks::detail(INK, 1.4));
coast.add(wires, inks::fine(INK, 0.8));

let light = new_canvas();
light.add(engraving::shade(tower, 2.0, #{ angle: [1.1], roughness: 0.4, lit: vec2(-10, 0) }).erase_inside(bands, NZ), inks::fine(TEAL, 0.7));
engraving::mass(light, bands, new_path(), BLOOD, 1.0);
engraving::mass(light, lantern, lamp.copy(), INK, 1.0);
engraving::mass(light, cap, new_path(), INK, 1.0);
light.add(house, inks::detail(INK, 1.0));
light.add(beams.hatch(4.0, #{ angle: [0.0], roughness: 0.8 }).erase_inside(house, NZ), inks::fine(SEA, 0.5));

leaf.figures.add(night).add(halo).add(storm).add(coast).add(light);
journal_entry.add(ut::page(leaf));
