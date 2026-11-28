// IV, the Pyre: a stack of logs burning on the shore, its smoke a black
// cloud, and in the cloud a pale woman swimming up out of it, her red
// scarf trailing; under a black moon. Twelve women dance round the fire
// with a torch in each hand, and their arms say it in semaphore, letter by
// letter, a wider space between the words: judge her song (Justice reads
// the Singer's song).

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
seed(4401);

let leaf = ut::leaf("pyre", 44);
ut::card(leaf, "IV", "THE PYRE");
let B = ut::card_box();
let OUT = ut::outside();
let NZ = #{ fill_rule: "nonzero" };

// A tube along `pts`, `widths` across at them, closed.
fn limb(pts, widths) { shapes::shape(shapes::tube(pts, widths)) }

// ---- the smoke ----

let SMOKE = vec2(600, 500);
let smoke = new_path().append(new_ellipse(SMOKE, 300, 240));
for j in 0..26 {
	let a = 2.0 * PI() * (j + 0.3 * chance::either_way(44, j, 1)) / 26.0;
	let r = 62.0 + 40.0 * chance::of(44, j, 2);
	smoke.append(new_circle(SMOKE + vec2(a.cos() * 312.0, a.sin() * 250.0), r));
}
// its column, down to the fire
smoke.append(limb([vec2(600, 960), vec2(594, 880), vec2(606, 790), vec2(600, 700)], [80.0, 150.0, 230.0, 330.0]));
// The wash round it, the grey of smoke thinning.
let wash = new_path().append(new_ellipse(SMOKE, 370, 300));
for j in 0..24 {
	let a = 2.0 * PI() * (j + 0.5) / 24.0;
	wash.append(new_circle(SMOKE + vec2(a.cos() * 372.0, a.sin() * 302.0), 52.0 + 30.0 * chance::of(45, j, 2)));
}
wash.append(limb([vec2(600, 1010), vec2(588, 900), vec2(612, 790), vec2(600, 700)], [150.0, 230.0, 300.0, 400.0]));
let curls = new_path();

// ---- the woman in it ----

// She swims up out of the smoke head first, her arms stretched out past
// her head and her hands together, her gown torn into tails behind her;
// her hair streams back along her, and her scarf. Laid out along her: s
// back from her hands, p across her, toward her back.
let D = vec2(-0.55, -0.835).normalized();
let P = vec2(-D.y, D.x);
let H0 = vec2(430, 210);
let ax = |sv, pv| H0 - D * sv + P * pv;
let HEADC = ax.call(112.0, 0.0);
let fp = |x, y| HEADC + P * (x * 24.0) - D * (y * 30.0);
let head = shapes::shape(shapes::ellipse_points(vec2(0, 0), 1.0, 1.0, 40).map(|q| fp.call(q.x, q.y)));
let neck = limb([ax.call(134.0, 0.0), ax.call(150.0, 0.0), ax.call(166.0, 0.0)], [16.0, 17.0, 22.0]);
let torso = limb([ax.call(160.0, 0.0), ax.call(205.0, -4.0), ax.call(270.0, 0.0), ax.call(322.0, 0.0)], [44.0, 50.0, 32.0, 52.0]);
let arms = new_path();
for sd in [1.0, -1.0] {
	arms.append(limb([ax.call(168.0, sd * 16.0), ax.call(100.0, sd * 34.0), ax.call(40.0, sd * 20.0), ax.call(12.0, sd * 7.0), ax.call(0.0, sd * 4.0)], [13.0, 11.0, 9.0, 8.0, 6.0]));
}
let gown = limb([ax.call(300.0, 0.0), ax.call(360.0, 10.0), ax.call(420.0, 32.0), ax.call(470.0, 58.0)], [52.0, 70.0, 80.0, 84.0]);
let tails = new_path();
for k in 0..4 {
	let o = (k - 1.5) * 20.0;
	let pts = shapes::steps(6, |j| { let u = j / 6.0; ax.call(455.0 + (110.0 + 50.0 * chance::of(55, k, 1)) * u, 58.0 + o + (50.0 + 26.0 * k) * u * u + 14.0 * (u * 5.0 + k * 1.7).sin() * u) });
	tails.append(limb(pts, [30.0, 26.0, 20.0, 14.0, 9.0, 5.0, 1.5]));
}
let woman = new_path().append(head.copy()).append(neck.copy()).append(torso.copy()).append(arms.copy()).append(gown.copy()).append(tails.copy());
let folds = new_path();
for k in 0..5 {
	let o = -30.0 + 15.0 * k;
	folds.append(new_polyline(shapes::curve([ax.call(320.0, o * 0.45), ax.call(390.0, o * 0.8 + 12.0), ax.call(460.0, o + 50.0), ax.call(520.0 + 10.0 * k, o * 1.2 + 76.0 + 6.0 * k)], 6)));
}
let hair = new_path();
let hair_lines = new_path();
for k in 0..16 {
	let t = k / 15.0;
	let ang = -0.4 + 2.2 * t;
	let rt = HEADC + P * (20.0 * ang.cos()) + D * (26.0 * ang.sin()) * 0.6;
	let wy = (-D * 0.92 + P * (0.42 - 0.2 * t)).normalized();
	let len = 160.0 + 110.0 * chance::of(47, k, 1);
	let pts = shapes::steps(10, |j| { let u = j / 10.0; rt + wy * (len * u) + vec2(-wy.y, wy.x) * (len * 0.07 * (u * 6.0 + k * 0.9).sin() * u) });
	hair.append(shapes::sliver(pts, 7.0 + 6.0 * chance::of(47, k, 2)));
	hair_lines.append(new_polyline(shapes::curve(pts.extract(1, 8), 3)));
}
let scarf = limb(shapes::steps(10, |j| { let u = j / 10.0; ax.call(150.0 + 320.0 * u, -22.0 - 44.0 * u + 22.0 * (u * 6.5).sin() * u) }), [15.0, 15.0, 14.0, 14.0, 13.0, 12.0, 11.0, 10.0, 8.0, 6.0, 3.0]);
let scarf_wrap = limb([ax.call(146.0, 14.0), ax.call(150.0, 0.0), ax.call(152.0, -16.0)], [12.0, 15.0, 13.0]);
let figure = woman.copy().append(hair.copy()).append(scarf.copy()).append(scarf_wrap.copy());

// ---- the pyre ----

let HORIZON = 1150.0;
let APEX = vec2(600, 940);
let logs = [];
for k in 0..9 {
	let foot = vec2(484.0 + k * 29.0, HORIZON + 6.0 * (k * 1.9).sin().abs());
	let top = APEX + vec2((k - 4.0) * 3.0, 0);
	let tip = top + (top - foot).normalized() * (34.0 + 14.0 * chance::of(52, k, 1));
	logs.push(#{ shape: limb([foot, (foot + top) / 2.0, top, tip], [18.0, 16.0, 14.0, 12.0]), foot: foot, tip: tip });
}
let log_shapes = new_path();
for l in logs { log_shapes.append(l.shape.copy()); }
let bark = new_path();
for l in logs {
	let way = (l.tip - l.foot).normalized();
	let across = vec2(-way.y, way.x);
	bark.append(shapes::sliver([l.foot + across * 3.0 + way * 20.0, (l.foot + l.tip) / 2.0 + across * 3.5, l.tip - way * 30.0 + across * 2.5], 2.2));
}
// The fire: up the sides of the stack, roaring off its top, and licking
// out in front of it at its foot.
let flames = new_path();
for sd in [-1.0, 1.0] {
	for k in 0..7 {
		let t = (k + 0.5) / 7.0;
		let at = vec2(600.0 + sd * 120.0 * (1.0 - t), HORIZON - 210.0 * t) + vec2(sd * 8.0, 0);
		flames.append(ut::tongue(at, vec2(sd * (0.35 - 0.25 * t), -1.0).normalized(), 70.0 + 70.0 * chance::of(48, k + (if sd > 0.0 { 10 } else { 0 }), 1), 30.0, 0.24, k, vec2(0, 0)));
	}
}
for k in 0..8 {
	let x = 556.0 + k * 12.5;
	flames.append(ut::tongue(vec2(x, APEX.y + 6.0), vec2(0.2 * (k - 3.5) / 3.5, -1.0).normalized(), 110.0 + 90.0 * chance::of(49, k, 1), 32.0, 0.24, k, vec2(0, 0)));
}
let front_flames = new_path();
for k in 0..9 {
	let x = 486.0 + k * 28.5;
	front_flames.append(ut::tongue(vec2(x, HORIZON + 2.0), vec2(0.1 * chance::either_way(53, k, 1), -1.0).normalized(), 34.0 + 40.0 * chance::of(53, k, 2), 18.0, 0.2, k, vec2(0, 0)));
}

// ---- the dancers ----

// Each a letter: her arms point to two of the eight ways, as a signaller
// holds the flags (seen from in front: o'clock), a torch in each hand.
let SEMAPHORE = #{
	A: [6.0, 7.5], B: [6.0, 9.0], C: [6.0, 10.5], D: [6.0, 12.0], E: [6.0, 1.5], F: [6.0, 3.0], G: [6.0, 4.5],
	H: [7.5, 9.0], I: [7.5, 10.5], K: [7.5, 12.0], L: [7.5, 1.5], M: [7.5, 3.0], N: [7.5, 4.5],
	O: [9.0, 10.5], P: [9.0, 12.0], Q: [9.0, 1.5], R: [9.0, 3.0], S: [9.0, 4.5],
	T: [10.5, 12.0], U: [10.5, 1.5], Y: [10.5, 3.0], J: [12.0, 3.0], V: [12.0, 4.5], W: [1.5, 3.0], X: [1.5, 4.5], Z: [3.0, 4.5],
};
let SC = 1.08;
let ARM = 36.0 * SC;
let TORCH = 13.0 * SC;
let GROUND = 1318.0;
let REACH = ARM + TORCH;
// How far out to each side her arms reach, as a share of REACH.
fn sideways(hours) {
	let left = 0.0;
	let right = 0.0;
	for h in hours {
		let x = (h * PI() / 6.0 - PI() / 2.0).cos();
		if x > 0.01 { right = max(right, x); }
		if x < -0.01 { left = max(left, -x); }
	}
	[left, right]
}
// Lay them out: each far enough from the next that their torches don't
// cross, a wider space between the words.
let words = story::pyre_text().split(" ");
let dancers = [];
let x = 0.0;
let prev_right = -1.0;
for (w, wi) in words {
	for ch in w.chars() {
		let hours = SEMAPHORE[ch.to_string()];
		let reach = sideways(hours);
		if prev_right >= 0.0 {
			x += max(50.0 * SC, REACH * (prev_right + reach[0]) + 15.0);
		}
		dancers.push(#{ x: x, hours: hours, word: wi });
		prev_right = reach[1];
	}
	x += 34.0 * SC;
}
x -= 34.0 * SC;
let span = x + REACH * (prev_right + sideways(dancers[0].hours)[0]);
let x0 = 600.0 - span / 2.0 + REACH * sideways(dancers[0].hours)[0];

let silhouettes = new_path();
let torches = new_path();
let torch_cores = new_path();
for (d, i) in dancers {
	let cx = x0 + d.x;
	let H = 128.0 * SC;
	let lean = 5.0 * chance::either_way(50, i, 1);
	let head = vec2(cx + lean, GROUND - H + 10.0 * SC);
	let shoulder = vec2(cx + lean * 0.8, GROUND - H + 28.0 * SC);
	let waist = vec2(cx + lean * 0.4, GROUND - H + 60.0 * SC);
	let hips = vec2(cx + lean * 0.2, GROUND - H + 70.0 * SC);
	silhouettes.append(new_ellipse(head, 8.5 * SC, 10.0 * SC));
	silhouettes.append(limb([head + vec2(0, 6), shoulder], [6.0 * SC, 7.0 * SC]));
	silhouettes.append(limb([shoulder, (shoulder + waist) / 2.0, waist], [17.0 * SC, 14.0 * SC, 11.0 * SC]));
	// Her skirt, swirled by the dance.
	let swirl = 10.0 * chance::either_way(50, i, 2);
	let hem = GROUND - 30.0 * SC;
	silhouettes.append(shapes::closed([waist + vec2(-6, 0), waist + vec2(6, 0), vec2(cx + 22.0 * SC + swirl, hem), vec2(cx + 10.0 + swirl * 0.5, hem + 5.0), vec2(cx - 4.0 + swirl * 0.5, hem - 3.0), vec2(cx - 22.0 * SC + swirl, hem + 4.0)]));
	// Her legs below it, a step of the dance.
	let pose = i % 3;
	let feet = if pose == 0 { [vec2(cx - 13, GROUND), vec2(cx + 12, GROUND)] } else if pose == 1 { [vec2(cx - 6, GROUND), vec2(cx + 20, GROUND - 22)] } else { [vec2(cx - 18, GROUND - 14), vec2(cx + 7, GROUND)] };
	for f in feet {
		let knee = (hips + f) / 2.0 + vec2(if f.x > cx { 5.0 } else { -5.0 }, 0);
		silhouettes.append(limb([hips + vec2(if f.x > cx { 4.0 } else { -4.0 }, 0), knee, f], [9.0 * SC, 6.5 * SC, 4.5 * SC]));
	}
	// Her hair down her back, flung a little.
	for k in 0..3 {
		let fling = vec2((if lean > 0.0 { -1.0 } else { 1.0 }) * (4.0 + 5.0 * k), 0);
		silhouettes.append(shapes::sliver([head + vec2(-3.0 + 3.0 * k, -2), head + vec2(0, 18.0 * SC) + fling * 0.6, head + vec2(0, 34.0 * SC) + fling], 4.0 * SC));
	}
	// Her arms and torches.
	for h in d.hours {
		let a = h * PI() / 6.0 - PI() / 2.0;
		let way = shapes::polar(a);
		// An arm straight up or down hangs beside her, not over her.
		let beside = if way.x.abs() < 0.01 { if way.y > 0.0 { 11.0 } else { -7.0 } } else { way.x * 5.0 };
		let root = shoulder + vec2(beside, 0);
		let hand = root + way * ARM;
		silhouettes.append(limb([root, (root + hand) / 2.0, hand], [5.5 * SC, 4.5 * SC, 4.0 * SC]));
		let flame = ut::tongue(hand - way * 2.0, way, TORCH + 4.0, 11.0 * SC, 0.12, i * 2, vec2(0, 0));
		torches.append(flame);
		torch_cores.append(ut::tongue(hand + way * 1.0, way, TORCH * 0.6, 5.0 * SC, 0.1, i * 2 + 1, vec2(0, 0)));
	}
}

// ---- the sky, the moon, the shore ----

let MOON = vec2(1024, 226);
let moon = new_circle(MOON, 38);
let moon_rim = shapes::sliver(shapes::arc_points(MOON, 38.0, PI() * 0.55, PI() * 1.15, 8), 3.0);
let earth_pts = [vec2(B.px0 - 10, GROUND + 4)];
for j in 0..=40 {
	let xx = B.px0 + (B.px1 - B.px0) * j / 40.0;
	earth_pts.push(vec2(xx, GROUND + 2.0 + 5.0 * chance::of(51, j, 1)));
}
earth_pts.push(vec2(B.px1 + 10, GROUND + 4));
earth_pts.push(vec2(B.px1 + 10, B.py1 + 10));
earth_pts.push(vec2(B.px0 - 10, B.py1 + 10));
let earth = shapes::closed(earth_pts);

// ---- the ink ----

let fire_all = flames.copy().append(front_flames.copy());
let things = new_path().append(smoke.copy()).append(moon.copy()).append(figure.copy()).append(log_shapes.copy()).append(fire_all.copy())
	.append(silhouettes.copy()).append(torches.copy()).append(earth.copy()).append(OUT.copy());
let GLOW = vec2(600, 1000);
let night = ut::glow_rings(ut::picture(), things, GLOW, 60.0, 1200.0, 3.2, [0.55, 0.75, 1.0, 1.4, 1.9], #{ seed: 4, colour: ut::glow([[0.0, SEA], [0.35, TEAL], [0.7, INDIGO], [1.0, INK]], GLOW, 1100.0) });

let air = new_canvas();
let thin = smoke.copy().append(figure.copy()).append(moon.copy()).append(log_shapes.copy()).append(fire_all.copy()).append(OUT.copy());
air.add(wash.hatch(2.6, #{ angle: [0.9], roughness: 0.8, fill_rule: "nonzero" }).erase_inside(thin, NZ), inks::fine(TEAL, 0.7));
air.add(wash.hatch(3.6, #{ angle: [-0.5], roughness: 0.8, fill_rule: "nonzero" }).erase_inside(thin, NZ), inks::fine(INDIGO, 0.6));
engraving::mass(air, smoke, figure.copy().append(curls.copy()).append(flames.copy()).append(OUT.copy()), INK, 1.3);
engraving::mass(air, moon, moon_rim.copy(), INK, 1.1);
air.add(moon, inks::detail(INK, 1.0));

let her = new_canvas();
let over = hair.copy().append(scarf.copy()).append(scarf_wrap.copy());
her.add(engraving::shade(woman, 2.2, #{ angle: [0.9], roughness: 0.5, lit: vec2(-16, -14) }).erase_inside(over, NZ), inks::fine(TEAL, 0.7));
her.add(folds.erase_inside(over, NZ), inks::fine(TEAL, 0.8));
her.add(hair_lines, inks::fine(SEA, 0.6));
engraving::mass(her, scarf.copy().append(scarf_wrap.copy()), new_path(), BLOOD, 1.1);
her.add(woman.copy().erase_inside(over, NZ), inks::detail(INK, 1.0));
// Her face, her eyes shut.
let face = new_path()
	.append(new_polyline(shapes::curve([fp.call(-0.55, -0.08), fp.call(-0.33, 0.02), fp.call(-0.12, -0.06)], 4)))
	.append(new_polyline(shapes::curve([fp.call(0.12, -0.06), fp.call(0.33, 0.02), fp.call(0.55, -0.08)], 4)))
	.append(new_polyline(shapes::curve([fp.call(0.02, 0.02), fp.call(0.07, 0.24), fp.call(0.0, 0.34)], 4)))
	.append(new_polyline(shapes::curve([fp.call(-0.2, 0.56), fp.call(0.0, 0.6), fp.call(0.2, 0.56)], 4)));
her.add(face, inks::fine(INK, 1.0));
let brows = new_path()
	.append(new_polyline(shapes::curve([fp.call(-0.6, -0.3), fp.call(-0.34, -0.36), fp.call(-0.1, -0.28)], 4)))
	.append(new_polyline(shapes::curve([fp.call(0.1, -0.28), fp.call(0.34, -0.36), fp.call(0.6, -0.3)], 4)));
her.add(brows, inks::fine(INK, 0.8));

let fire = new_canvas();
fire.add(flames.hatch(3.0, #{ angle: [1.2], roughness: 0.6 }).erase_inside(log_shapes, NZ), inks::fine(BLOOD, 0.7));
fire.add(flames.copy().erase_inside(log_shapes, NZ), inks::detail(INK, 0.9));
engraving::mass(fire, log_shapes, bark.copy().append(front_flames.copy()), INK, 1.2);
fire.add(front_flames.hatch(3.0, #{ angle: [1.2], roughness: 0.6 }), inks::fine(BLOOD, 0.7));
fire.add(front_flames, inks::detail(INK, 0.9));

let dance = new_canvas();
engraving::mass(dance, silhouettes, torches.copy(), INK, 1.1);
engraving::mass(dance, earth, OUT.copy(), INK, 1.3);
dance.add(torches, inks::detail(INK, 0.9));
engraving::mass(dance, torch_cores, new_path(), BLOOD, 0.9);

leaf.figures.add(night).add(air).add(her).add(fire).add(dance);
journal_entry.add(ut::page(leaf));
