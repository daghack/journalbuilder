// The Black Halls: a traveller's survey of the halls under the desert,
// where the sand goes down, made going down. Nothing is drawn in them that
// lives. What hunts in the halls is the halls: a web of every way that was
// ever made through them, threads and stairs and doors and maps, and it is
// in the pages as it was in the halls, in how they're laid out. Every page
// hides a line of what the traveller learned, and to read it the reader
// has to go the way the page goes: round the doors, turning the book at
// every landing, laying a grille over a floor, tracing one thread through
// the others, looking into the sand, walking the map, and leaning in to
// the middle of a spiral; the last page is upside down. The lines, in
// order: ALL WAYS HERE RUN DOWN. NO DOOR HERE OPENS OUT. EVERY STAIR TURNS
// YOU ROUND. THE HALLS FEEL EVERY STEP EVEN YOURS. EVERY THREAD IS TIED TO
// IT. THE SAND IS WHAT WE WROTE. THE WAY OUT IS A WAY IN. IT IS NOT IN THE
// HALLS. IT IS THE HALLS. AND YOU HAVE WALKED IT ALL. The walls of writing
// round everything are in the halls' own letters, which the traveller
// learns a few at a time, in the margins.
//
// Gold is the light; indigo the dark of the halls; red the traveller's
// thread, which runs through every page.

import "lib/inks" as inks;
import "lib/chance" as chance;
import "lib/shapes" as shapes;
import "lib/leaves" as leaves;
import "lib/engraving" as engraving;
import "lib/black_halls" as halls;
import "lib/halls" as build;
import "lib/circular_maze" as lab;
import "lib/black_halls_common" as common;

// The middle of the web: where the doors' hall, the map and the pit are
// centred, page over page.
const HUB = vec2(600, 760);

// ==== title ====

seed(4101);

// The way in: a stepwell cut down into the desert, terrace inside
// terrace, a flight down to each at alternate ends, and the opening of
// the survey cut along the terraces' far walls, round the corner of each,
// smaller and darker as they go down, to the pit at the bottom.
fn title_world(big, f, l, t, n) {
	let m = #{ course: 2, stretch: 5, paving: 4 };
	let w = [iso::block(0, 0, 0, big, big, t, m), iso::block(0, 0, t, big, big, 1, #{ joints: false })];
	let holes = [];
	for k in 0..n {
		let a = f + 3 + 4 * k;
		let bottom = if k == n - 1 { 1 } else { t - 4 * (k + 1) };
		holes.push(iso::block(a, a, bottom, l - 2 * (a - f), l - 2 * (a - f), t - bottom + 1));
	}
	// holes in the desert where the sand goes down into halls of its own
	for h in [[f - 14, f + 6], [f + 8, f - 13], [f + l + 6, f + 30], [f + 20, f + l + 7], [f - 9, f + l - 2], [f + l + 3, f - 6]] {
		holes.push(iso::block(h[0], h[1], t - 7, 3, 3, 9));
	}
	w = iso::carve(w, holes);
	// doors off the terraces' far walls, at their corners, into more halls
	for k in 1..(n - 1) {
		let a = f + 3 + 4 * k;
		let z = t - 4 * (k + 1);
		w = build::door(w, a - 2, a + 4, z, "y", 2, 3, 2);
		w = build::door(w, a + 4, a - 2, z, "x", 2, 3, 2);
	}
	// the stake the thread's tied to, on the rim
	w.push(iso::block(f - 2, f + l - 5, t + 1, 1, 1, 2, #{ joints: false }));
	let fm = m + #{ wide: 2 };
	for k in 0..(n - 1) {
		let a = f + 3 + 4 * k;
		let e = f + l - (a - f);
		let z = t - 4 * (k + 1);
		w += if k % 2 == 0 { build::flight([a, e - 4, z], [0, 0, 1], [0, 1, 0], [1, 0, 0], 4, fm) }
			else { build::flight([e - 4, a, z], [0, 0, 1], [1, 0, 0], [0, 1, 0], 4, fm) };
	}
	w
}

// How many of `words` from `from` fit `cap` long in `hand`, at least one.
fn title_fit(words, from, cap, hand) {
	let k = from + 1;
	while k < words.len() {
		let said = words.extract(from, k + 1 - from).reduce(|s, w| if s == "" { w } else { s + " " + w }, "");
		if write_line(said, vec2(0, 0), hand).bounds().width > cap { break; }
		k += 1;
	}
	k
}

const TITLE_BIG = 150;
const TITLE_F = 53;
const TITLE_L = 52;
const TITLE_T = 30;
const TITLE_N = 6;
let f = TITLE_F;
let fc = TITLE_F + TITLE_L / 2.0;
let v = iso::view(vec2(600, 678 - (TITLE_F + TITLE_L / 2.0 - TITLE_T) * 12.0), 12.0);
let world = title_world(TITLE_BIG, TITLE_F, TITLE_L, TITLE_T, TITLE_N);
let zb = new_iso_world().add(world);
let pit = v.point(vec3(fc, fc, 6.0));
let lights = [iso::shaft(vec3(fc, fc, TITLE_T + 40.0), 60.0, #{ floor: 0.0, power: 1.0, haze: 0.0, glow: 0.0, through: false })];
let down_ink = new_gradient([[0.0, common::deep()], [0.3, common::indigo()], [0.62, "#2a1c14"], [1.0, common::umber()]], #{ center: pit, radius: 560.0 });
let st = zb.engrave(v, #{ lights: lights, unlit: [0.5, 0.64, 0.8], joint_black: 0.8, ink: down_ink, sand_ink: "#4a3018", clip: [40, 215, 1160, 1120] });
// darker the further down
let tones = [0.0, 0.3, 0.5, 0.68, 0.82, 0.94];
for k in 1..TITLE_N {
	let a = f + 3 + 4 * k;
	let e = f + TITLE_L - (a - f);
	let z0 = TITLE_T - 4 * (k + 1);
	let z1 = TITLE_T - 4 * k;
	if k == TITLE_N - 1 { z0 = 1; }
	for fk in 0..3 {
		let r = if fk == 0 { zb.showing(v, #{ f: 0, p: z0 }, a, a, e, e) } else { zb.showing(v, #{ f: fk, p: a }, a, z0, e, z1) };
		if !r.is_empty { st.canvas.add(build::face_tone(r, if fk == 0 { tones[k] * 0.8 } else { tones[k] }, fk, #{ ink: down_ink })); }
	}
}
// the terraces' inscriptions, cut in a smooth band along each wall
let bands = [];
for k in 0..3 {
	let a = f + 3 + 4 * k;
	let w = TITLE_L - 2 * (a - f);
	let zm = TITLE_T - 4 * k - 2.0;
	let ys = a + w - (if k % 2 == 0 { 4.4 } else { 0.4 });
	let xe = a + w - (if k % 2 == 1 { 4.4 } else { 0.4 });
	let band = v.shape([vec3(a, ys, zm - 1.15), vec3(a, a, zm - 1.15), vec3(a, a, zm + 1.15), vec3(a, ys, zm + 1.15)]);
	band.append(v.shape([vec3(a, a, zm - 1.15), vec3(xe, a, zm - 1.15), vec3(xe, a, zm + 1.15), vec3(a, a, zm + 1.15)]));
	st.canvas.keep_bare(band);
	bands.push(band);
}
let pc = new_canvas();
pc.add(st.canvas);
pc.add(common::glaze(st.lit[0][0], common::sun(), 0.08, #{}));
// the pit: no bottom
let lowest = f + 3 + 4 * (TITLE_N - 1);
let mouth = v.shape([vec3(lowest, lowest, TITLE_T - 4 * (TITLE_N - 1)), vec3(f + TITLE_L - (lowest - f), lowest, TITLE_T - 4 * (TITLE_N - 1)), vec3(f + TITLE_L - (lowest - f), f + TITLE_L - (lowest - f), TITLE_T - 4 * (TITLE_N - 1)), vec3(lowest, f + TITLE_L - (lowest - f), TITLE_T - 4 * (TITLE_N - 1))]);
pc.add(common::glaze(mouth.copy().offset(-10.0, #{}), common::deep(), 0.35, #{ gap: 5.0 }));
// the wind's ripples on the desert
let desert = new_rectangle(vec2(600, 667.5), 1120, 905).subtract(v.shape([vec3(f, f, TITLE_T + 1), vec3(f + TITLE_L, f, TITLE_T + 1), vec3(f + TITLE_L, f + TITLE_L, TITLE_T + 1), vec3(f, f + TITLE_L, TITLE_T + 1)]));
pc.add(common::glaze(desert, common::sand(), 0.1, #{ gap: 10.0 }));
let crests = new_path();
for i in 0..40 {
	let y0 = f - 30.0 + i * 3.0 + chance::either_way(4103, i, 1) * 0.8;
	let pts = [];
	let x = f - 40.0;
	while x < f + TITLE_L + 40.0 {
		pts.push(vec3(x, y0 + 0.35 * (x * 0.23 + i).sin() + 0.25 * (x * 0.071 + i * 2.1).sin(), TITLE_T + 1.0));
		x += 0.8;
	}
	crests.append(v.curve(pts));
}
pc.add(crests.erase_outside(desert), common::sand_pen("Ink Pen", 0.8, 0.3, 0.7, "taper", #{ ink: "#8a6a3c", warp: 0.6 }));

// the survey, cut along the far walls: a terrace to a line, round the
// corner of each, left to right
let carve_hand = |size, ink| #{
	style: new_style(new_brush_style(ink, "Rough Ink", #{ brush_size: size * 0.07, min_pressure: 0.6, max_pressure: 0.85, pressure_profile: "taper", color_jitter: 0.04 }),
		new_handwriting_style(#{ glyph_rotation_jitter: 0.02, glyph_scale_jitter: 0.03 })),
	type: new_type_style(glyphset("plain"), size, #{ glyph_tracking: 0.14 }),
	paragraph: new_paragraph_style(#{}),
};
let words = "THE HALLS LIE UNDER THE DESERT, AND THE DESERT POURS INTO THEM THROUGH EVERY HOLE IN THEIR VAULTS, A LONG HISS LIKE A BREATH LET OUT. WHERE MOST OF IT GOES DOWN THERE IS THIS PIT. I CAME DOWN IT WITH THE SAND, ROUND AND DOWN, MY THREAD RUNNING OUT BEHIND ME, THE DARK COMING UP TO MEET ME.".split(" ");
let inks_down = ["#2a1c14", "#2e2018", "#33241a", common::gold(), common::sun()];
let from = 0;
let carved = new_canvas();
for k in 0..(TITLE_N - 1) {
	if from >= words.len() { break; }
	let a = f + 3 + 4 * k;
	let w = TITLE_L - 2 * (a - f);
	let zm = TITLE_T - 4 * k - 2.0;
	let left = w - (if k % 2 == 0 { 4.6 } else { 0.6 });
	let right = w - (if k % 2 == 1 { 4.6 } else { 0.6 });
	let hand = carve_hand.call(20.0 - k * 1.5, inks_down[k]);
	let room = (left + right) * v.cell;
	let to = title_fit(words, from, room, hand);
	let said = words.extract(from, to - from).reduce(|s, w| if s == "" { w } else { s + " " + w }, "");
	from = to;
	let line = write_line(said, vec2(0, 0), hand);
	let b = line.bounds();
	line.translate_by(vec2((room - b.width) / 2.0 - b.min.x, 0.0));
	let _a = a;
	let _ys = a + left;
	let _zm = zm;
	let _left = left;
	let _v = v;
	line.warp(|p| {
		let c = p.x / _v.cell;
		let q = if c < _left { vec3(_a, _ys - c, _zm - p.y / _v.cell) } else { vec3(_a + c - _left, _a, _zm - p.y / _v.cell) };
		_v.point(q)
	}, #{ step: 2.0 });
	carved.add(line);
}
if from < words.len() { warn(`title: ${words.len() - from} words didn't fit the terraces`); }
pc.add(carved);
// in the pit, where nothing's lit, in gold
let low = f + 3 + 4 * (TITLE_N - 1);
pc.add(v.lay_on(write_line("ALL WAYS HERE RUN DOWN", vec2(0, 0), halls::gold_hand(8.0)), vec3(low, low + 5.6, 7.0), vec3(0, -1, 0), vec3(0, 0, 1)));

// the thread: from the stake on the rim, down each flight and along each
// terrace, to the pit
let e0 = f + TITLE_L;
let path = [vec3(f - 1.5, e0 - 4.5, TITLE_T + 2.6), vec3(f - 1.0, e0 - 4.0, TITLE_T + 1.0), vec3(f + 0.5, e0 - 3.5, TITLE_T + 1.0), vec3(f + 3.0, e0 - 3.5, TITLE_T)];
for k in 0..(TITLE_N - 1) {
	let a = f + 3 + 4 * k;
	let e = e0 - (a - f);
	let z = TITLE_T - 4 * (k + 1) + 0.05;
	if k % 2 == 0 {
		path += [vec3(a + 1.0, e - 0.5, z + 4.0), vec3(a + 1.0, e - 4.0, z), vec3(a + 2.8, a + 2.8, z), vec3(e - 2.0, a + 2.8, z)];
	} else {
		path += [vec3(e - 0.5, a + 1.0, z + 4.0), vec3(e - 4.0, a + 1.0, z), vec3(a + 2.8, a + 2.8, z), vec3(a + 2.8, e - 2.0, z)];
	}
}
path.push(vec3(low + 2.0, low + 3.0, 1.5));
let dense = [];
for i in 1..path.len() {
	let a = path[i - 1];
	let b = path[i];
	let n = max(2, (a - b).length().to_int() * 4);
	for j in 0..n {
		let p = a + (b - a) * (j * 1.0 / n);
		let q = p.x + p.y;
		dense.push(p + vec3(0.18 * (q * 0.7).sin(), 0.18 * (q * 0.53 + 1.0).cos(), 0.0));
	}
}
let cord = zb.visible(v, [dense], #{ eps: 0.06 });
pc.add(cord, halls::thread_pen(halls::thread_red(), 1.3));

pc.add(common::border(new_rectangle(vec2(600, 667.5), 1120, 905)));

let leaf = common::leaf("title", 4102, #{ fox_box: [40, 1130, 1160, 1560] });
leaves::place(leaf, pc, 14);
let gilt = leaves::title_hand(70.0, common::gold());
gilt.style = new_style(new_brush_style(common::gold(), "Gilt", #{ brush_size: 70.0 * 0.07, min_pressure: 0.6, max_pressure: 0.95, pressure_profile: "taper" }), new_handwriting_style(#{ glyph_rotation_jitter: 0.015, glyph_scale_jitter: 0.02, passes: 2, pass_end_jitter: 0.7 }));
let title = leaves::centred("THE BLACK HALLS", vec2(600, 120), gilt);
leaf.figures.add(title);
leaves::clear(leaf, new_rectangle(vec2(600, 122), 900, 110), 10);
common::jot(leaf, "a survey of the halls under the sand, made going down", vec2(345, 166), 700, #{ size: 22, ink: common::umber() });
common::jot(leaf, "Where the sand goes down there is a pit, and round the pit a stair, a terrace at a time, and the pit is the way in. I tied my thread to the stake at the top and went down with the sand.", vec2(80, 1150), 1040, #{ size: 27, turn: -0.003 });
common::jot(leaf, "Read the walls as you go. Everything here is written on something.", vec2(120, 1262), 640, #{ size: 27, ink: halls::thread_red(), turn: 0.006 });
leaf.figures.add(halls::gloss("et", vec2(900, 1300), 30.0, common::ink()));
common::jot(leaf, "their letters: I have two", vec2(860, 1252), 300, #{ size: 20, ink: common::umber() });
leaves::clear(leaf, new_rectangle(vec2(960, 1340), 190, 140), 6);
journal_entry.add(common::bind(leaf, content("black_halls"), #{}));

// ==== doors ====

seed(4201);

// The first hall, in plan: round, its wall all doors, a letter cut on
// each sill, every door opening in, and out through each a passage that
// arches round and comes back in at the next: there's only the hall. The
// doors open by themselves, every k-th counted sunwise from the last to
// open, a door that has opened passed over after; the traveller chalked
// the first to open, and the letters, read in the order the doors open,
// are NO DOOR HERE OPENS OUT (the counting_out lock).
const DOORS_N = 22;
let door_lock = new_lock("doors").add("o", "counting_out", #{ base: 27, k: 7 });
let door_ran = door_lock.run(#{ plain_text: symbols(27, "NO DOOR HERE OPENS OUT") });
let door_signs = door_ran.get("ring").symbols();
let door_falls = door_ran.get("falls").value().split(" ");
let ABC = "ABCDEFGHIJKLMNOPQRSTUVWXYZ";
let r_in = 318.0;
let r_wall = 362.0;
let r_arch = 448.0;
let dth = 2.0 * PI() / DOORS_N;
let at_ring = |r, th| HUB + vec2(th.cos(), th.sin()) * r;
let door_th = |i| -PI() / 2.0 + dth * i;
// the stone: everything but the hall, the doorways and the arches
let hall = new_circle(HUB, r_in);
let ways = hall.copy();
let arch_spines = [];
for i in 0..DOORS_N {
	let t0 = door_th.call(i);
	let gap = new_rectangle(vec2(0, 0), 34, 120).rotate_around(vec2(0, 0), t0 + PI() / 2.0).translate_by(at_ring.call((r_in + r_wall) / 2.0 + 20.0, t0));
	ways.union(gap);
	let spine = [];
	for j in 0..=12 {
		let u = j / 12.0;
		spine.push(at_ring.call(r_wall + 6.0 + (r_arch - r_wall) * (u * PI()).sin(), t0 + dth * u));
	}
	arch_spines.push(spine);
	ways.union(new_tube(spine, spine.map(|p| 26.0), #{ caps: "round" }));
}
let rock = new_polyline((0..90).map(|j| { let t = j * 2.0 * PI() / 90.0; at_ring.call(500.0 + 10.0 * (t * 7.0).sin() + 6.0 * (t * 13.0 + 1.0).sin(), t) }), #{ closed: true });
let stone = rock.copy().subtract(ways);
let pc = new_canvas();
let plan_ink = "#2b1d14";
pc.add(common::ruled(stone, 3.4, 0.7854), common::hatch_pen(plan_ink, 1.0));
pc.add(common::ruled(stone.copy().subtract(new_circle(HUB, 478.0)), 3.4, 2.3562), common::hatch_pen(common::indigo(), 0.8));
pc.add(common::ruled(stone.copy().intersect(new_circle(HUB, 478.0)), 6.8, 2.3562), common::hatch_pen(common::indigo(), 0.6));
pc.add(stone, common::hatch_pen(plan_ink, 1.5));
// the floor: sand drifted against the wall, a patch of light from the
// hole in the dome, and the sand that comes down with it
let eye = HUB + vec2(-130, -120);
pc.add(common::glaze(new_circle(eye, 66.0), common::sun(), 0.12, #{ gap: 4.0 }));
pc.add(new_circle(eye, 72.0).points_along(48).reduce(|p, q| p.append(new_line(q.position, q.position + vec2(q.angle.cos(), q.angle.sin()) * 6.0)), new_path()), common::hatch_pen(common::ink(), 1.0));
pc.add(write_at("the hole in the dome, above", eye + vec2(0, -84), leaves::note_hand(15.0, common::umber())));
let grains = distribute_points("uniform_random", 900, new_circle(HUB, r_in - 6.0).subtract(new_circle(HUB, r_in - 60.0)), #{ seed: 4202 });
let drift = new_path();
for p in grains { drift.append(new_circle(p, 0.9)); }
pc.add(drift, common::sand_pen("Ink Pen", 1.0, 0.5, 0.7, "constant", #{ warp: 0.0 }));
let cone = new_path();
for p in distribute_points("uniform_random", 160, new_circle(eye, 20.0), #{ seed: 4203 }) { cone.append(new_circle(p, 0.7)); }
pc.add(cone, common::sand_pen("Ink Pen", 1.0, 0.5, 0.7, "constant", #{ warp: 0.0 }));
// the doors: each leaf swung in, its swing dotted
let leaf_pen = common::hatch_pen(plan_ink, 1.1);
let swing_pen = new_style(new_brush_style(plan_ink, "Ink Pen", #{ brush_size: 0.9, min_pressure: 0.6, max_pressure: 0.7, pressure_profile: "constant" }), new_handwriting_style(#{}));
for i in 0..DOORS_N {
	let t0 = door_th.call(i);
	let hinge = at_ring.call(r_in, t0 - 0.052);
	let open = t0 + PI() + 0.35;
	let tip = hinge + vec2((open).cos(), (open).sin()) * 34.0;
	pc.add(new_line(hinge, tip), leaf_pen);
	let shut = at_ring.call(r_in, t0 + 0.052);
	pc.add(new_arc(hinge, 34.0, (shut - hinge).angle(), open).points_along(9).reduce(|p, q| p.append(new_circle(q.position, 0.6)), new_path()), swing_pen);
}
// the letters on the sills, each foot to the middle
let sill_hand = leaves::carved_hand(38.0, plan_ink);
for i in 0..DOORS_N {
	let s = door_signs[i];
	if s == 0 { continue; }
	let t0 = door_th.call(i);
	pc.add(write_at(ABC.sub_string(s - 1, 1), at_ring.call(r_in - 36.0, t0), sill_hand + #{ turn: t0 + PI() / 2.0 }));
}
// the stair down, in the middle
let stair = new_path();
stair.append(new_circle(HUB, 14.0));
stair.append(new_circle(HUB, 82.0));
for j in 0..18 {
	let t = j * 2.0 * PI() / 18.0;
	stair.append(new_line(HUB + vec2(t.cos(), t.sin()) * 14.0, HUB + vec2((t + 0.4).cos(), (t + 0.4).sin()) * 82.0));
}
pc.add(stair, common::hatch_pen(plan_ink, 1.3));
pc.add(new_arc(HUB, 52.0, -PI() / 2.0, PI() * 1.1), common::hatch_pen(plan_ink, 1.1));
let head = HUB + vec2((PI() * 1.1).cos(), (PI() * 1.1).sin()) * 52.0;
pc.add(new_polyline([head + vec2(-9, -3), head, head + vec2(3, -10)]), common::hatch_pen(plan_ink, 1.1));
pc.add(write_at("DOWN", HUB + vec2(0, -100), leaves::figures_hand(15.0, plan_ink)));
// the thread: down through the hole in the dome, out of every door and in
// at the next, and down the stair
let tpath = [eye + vec2(6, 4), at_ring.call(r_in - 64.0, door_th.call(0) - 0.12), at_ring.call(r_in, door_th.call(0) - 0.02)];
for i in 0..DOORS_N {
	for p in arch_spines[i] { tpath.push(p + vec2(chance::either_way(4204, tpath.len(), 1), chance::either_way(4204, tpath.len(), 2)) * 2.0); }
}
tpath += [at_ring.call(r_in - 40.0, door_th.call(0) + 0.05), HUB + vec2(70, -40), HUB + vec2(40, 20), HUB + vec2(-10, 30), HUB + vec2(-12, 4)];
pc.add(new_curve(tpath), halls::thread_pen(halls::thread_red(), 1.3));
// the chalk marks: the first doors to open, in order
let chalk = new_style(new_brush_style("#b8442c", "Charcoal", #{ brush_size: 3.0, min_pressure: 0.5, max_pressure: 0.8, pressure_profile: "taper" }), new_handwriting_style(#{ glyph_rotation_jitter: 0.08 }));
let numerals = ["I", "II", "III", "IIII", "V", "VI"];
for j in 0..door_falls.len() {
	let place = parse_int(door_falls[j]);
	let t0 = door_th.call(place - 1);
	pc.add(write_at(numerals[j], at_ring.call(r_in - 68.0, t0), #{ style: chalk, type: new_type_style(glyphset("plain"), 26.0, #{ glyph_tracking: 0.2 }) } + #{ turn: t0 + PI() / 2.0 }));
}

let leaf = common::leaf("doors", 4205, #{ fox_box: [40, 1300, 1160, 1560] });
leaves::place(leaf, pc, 16);
leaves::clear(leaf, new_circle(HUB, 520.0), 4);
leaf.figures.add(leaves::centred("I. THE ROUND HALL", vec2(600, 150), leaves::title_hand(46.0, common::ink())));
leaves::clear(leaf, new_rectangle(vec2(600, 150), 640, 70), 8);
common::jot(leaf, "The pit comes down into a round hall with twenty-two doors in its wall and a letter cut on the sill of each. Every door opens inward. Through each is a passage that arches round and comes back in at the next. I have been through them all. There is only the hall.", vec2(70, 1290), 760, #{ size: 25, turn: -0.004 });
common::jot(leaf, "They open by themselves, one at a time, each the same count on from the last to open, sunwise, and the count passes over a door that has opened: it never opens again. I chalked the first. The door I came in by counts as one.", vec2(70, 1440), 760, #{ size: 23, ink: common::umber(), turn: 0.003 });
leaf.figures.add(halls::gloss("odn", vec2(940, 1330), 30.0, common::ink()));
common::jot(leaf, "three more", vec2(910, 1282), 200, #{ size: 20, ink: common::umber() });
leaves::clear(leaf, new_rectangle(vec2(985, 1390), 200, 200), 6);
journal_entry.add(common::bind(leaf, content("black_halls"), #{}));

// ==== stair ====

seed(4301);

// The stair down from the round hall: round a square well a flight to a
// side, and down, and round. Its account is written along its flights the
// way they're walked, so the near ones read upside down: the book has to
// be turned at every landing, as the stair turns whoever's on it. The
// second time round it says the same, and then what it means.
fn stair_world(z0, turns) {
	let m = #{ course: 2, stretch: 5, paving: 3 };
	let fm = m + #{ wide: 3, deep: 4, thick: 4 };
	let bottom = z0 - 32 * turns - 6;
	let w = [iso::block(0, 0, bottom, 4, 48, z0 + 4 - bottom, m), iso::block(4, 0, bottom, 44, 4, z0 + 4 - bottom, m)];
	// doors off the far walls, one a turn, into more stair
	let z = z0;
	for j in 0..turns {
		w.push(iso::block(4, 4, z - 3, 3, 3, 3, m));
		w += build::flight([39, 4, z - 8], [0, 0, 1], [-1, 0, 0], [0, 1, 0], 8, fm);
		w.push(iso::block(41, 4, z - 11, 3, 3, 3, m));
		w += build::flight([41, 39, z - 16], [0, 0, 1], [0, -1, 0], [1, 0, 0], 8, fm);
		w.push(iso::block(41, 41, z - 19, 3, 3, 3, m));
		w += build::flight([9, 41, z - 24], [0, 0, 1], [1, 0, 0], [0, 1, 0], 8, fm);
		w.push(iso::block(4, 41, z - 27, 3, 3, 3, m));
		w += build::flight([4, 9, z - 32], [0, 0, 1], [0, 1, 0], [1, 0, 0], 8, fm);
		w = build::door(w, 2, 12, z - 12, "y", 3, 6, 2);
		w = build::door(w, 24, 2, z - 4, "x", 3, 6, 2);
		z -= 32;
	}
	w
}

const STAIR_Z = 40;
const STAIR_TURNS = 2;
let v = iso::view(vec2(600, 222 + (STAIR_Z + 4) * 11.0), 11.0);
let world = stair_world(STAIR_Z, STAIR_TURNS);
let zb = new_iso_world().add(world);
let lights = [iso::shaft(vec3(24, 24, STAIR_Z + 40.0), 20.0, #{ floor: 0.0, power: 1.0, haze: 0.5, glow: 0.25, through: true })];
let st = zb.engrave(v, #{ lights: lights, unlit: [0.62, 0.74, 0.86], joint_black: 0.8, gloom: [600.0, 260.0, 380.0, 1050.0, 0.92], ink: common::dark_ink_down(240.0, 1250.0), sand_ink: "#4a3018", clip: [130, 200, 1070, 1290] });
// the well's walls are written on, top to bottom, in the halls' letters:
// the writing in place of the stone's grain
let wall_ink = new_gradient([[0.0, "#24170e"], [0.5, "#2a2440"], [0.75, "#6a5a3a"], [1.0, common::gold()]], #{ from: vec2(0, 240), to: vec2(0, 1250) });
let wall_faces = new_path();
let walls = [[#{ f: 1, p: 4 }, vec3(4, 44, STAIR_Z + 4), vec3(0, -1, 0)], [#{ f: 2, p: 4 }, vec3(4, 4, STAIR_Z + 4), vec3(1, 0, 0)]];
let written = new_canvas();
for wl in walls {
	let face = zb.showing(v, wl[0], 4, STAIR_Z - 70, 44, STAIR_Z + 4);
	st.canvas.keep_bare(face);
	wall_faces.append(face);
	let h = leaves::wall_hand(13.0, wall_ink);
	h.paragraph = #{ line_height: 1.12, clearance: 2.0, line_start_jitter: 3.0 };
	let txt = leaves::repeated(leaves::old_text(content("black_halls")), 9000);
	let block = write_inside_path(txt, new_rectangle(vec2(220, 407), 440, 814), h).canvas;
	v.lay_on(block, wl[1], wl[2], vec3(0, 0, 1));
	written.add(halls::clip_to(block, face));
}
// the flights' sides, where the writing goes: [start, along, up, length]
// each a flight walked down, its side's face toward the eye
let slope = 0.25;
let sides = [];
let z = STAIR_Z;
for j in 0..STAIR_TURNS {
	sides.push([vec3(7.3, 7.0, z - 2.1), vec3(1, 0, -slope), vec3(0, 0, 1)]);
	sides.push([vec3(44.0, 7.3, z - 10.1), vec3(0, 1, -slope), vec3(0, 0, -1)]);
	sides.push([vec3(40.7, 44.0, z - 18.1), vec3(-1, 0, -slope), vec3(0, 0, -1)]);
	sides.push([vec3(7.0, 40.7, z - 26.1), vec3(0, -1, -slope), vec3(0, 0, 1)]);
	z -= 32;
}
let lines = [
	"DOWN FROM THE ROUND HALL,", "A FLIGHT AND A TURN,", "A FLIGHT AND A TURN, ALL DAY,", "AND I CAME OUT AT THE TOP.",
	"DOWN FROM THE ROUND HALL,", "EVERY STAIR TURNS YOU ROUND", "A FLIGHT AND A TURN, ALL DAY,", "AND I CAME OUT AT THE TOP.",
];
let pc = new_canvas();
// darker the further down, in soft steps
for k in 0..6 {
	let top = 640.0 + k * 90.0 + 30.0 * (k % 2);
	pc.add(common::glaze(wall_faces.copy().intersect(new_rectangle(vec2(600, top + 500.0), 1200, 1000)), common::indigo(), 0.05, #{ gap: 8.0 }));
}
pc.add(common::glaze(wall_faces, common::sand(), 0.08, #{ gap: 8.0 }));
pc.add(st.canvas);
pc.add(written);
for li in 0..lights.len() {
	pc.add(common::glaze(st.lit[li][1], common::sun(), 0.06, #{}));
	pc.add(common::glaze(st.lit[li][0], common::sun(), 0.12, #{}));
	pc.add(common::glaze(st.beam[li][1], common::sun(), 0.05, #{}));
	pc.add(common::glaze(st.beam[li][0], common::sun(), 0.1, #{}));
}
let stair_hand = |size, ink| #{
	style: new_style(new_brush_style(ink, "Rough Ink", #{ brush_size: size * 0.075, min_pressure: 0.6, max_pressure: 0.85, pressure_profile: "taper", color_jitter: 0.04 }),
		new_handwriting_style(#{ glyph_rotation_jitter: 0.02, glyph_scale_jitter: 0.03 })),
	type: new_type_style(glyphset("plain"), size, #{ glyph_tracking: 0.1 }),
	paragraph: new_paragraph_style(#{}),
};
for i in 0..sides.len() {
	let sd = sides[i];
	let ink = if i == 5 { halls::thread_red() } else if i >= 4 { common::gold() } else { "#22170f" };
	let line = write_line(lines[i], vec2(0, 0), stair_hand.call(if i == 5 { 26.0 } else { 24.0 }, ink));
	let b = line.bounds();
	let room = 31.0 * 11.0 * 1.146;
	line.translate_by(vec2((room - b.width) / 2.0 - b.min.x, 0.0));
	let along = sd[1] / 1.146;
	pc.add(v.lay_on(line, sd[0], along, sd[2]));
}
// the thread, down the flights
let tp = [];
let z = STAIR_Z;
for j in 0..STAIR_TURNS {
	tp += [vec3(5.5, 5.5, z + 0.05), vec3(40.0, 5.6, z - 8.0 + 0.4), vec3(42.4, 5.5, z - 8.0 + 0.05), vec3(42.4, 41.0, z - 16.0 + 0.4), vec3(42.5, 42.5, z - 16.0 + 0.05), vec3(8.0, 42.4, z - 24.0 + 0.4), vec3(5.6, 42.5, z - 24.0 + 0.05), vec3(5.5, 8.0, z - 32.0 + 0.4)];
	z -= 32;
}
let dense = [];
for i in 1..tp.len() {
	let a = tp[i - 1];
	let b = tp[i];
	let n = max(2, (a - b).length().to_int() * 3);
	for j in 0..n {
		let p = a + (b - a) * (j * 1.0 / n);
		dense.push(p + vec3(0.25 * (p.x * 0.4 + p.y * 0.3).sin(), 0.25 * (p.y * 0.5).cos(), 0.0));
	}
}
pc.add(zb.visible(v, [dense], #{ eps: 0.08 }), halls::thread_pen(halls::thread_red(), 1.3));

let leaf = common::leaf("stair", 4302, #{ fox_box: [40, 40, 1160, 200] });
leaves::place(leaf, pc, 12);
leaf.figures.add(leaves::centred("II. THE STAIR", vec2(600, 130), leaves::title_hand(46.0, common::ink())));
leaves::clear(leaf, new_rectangle(vec2(600, 130), 560, 70), 8);
common::jot(leaf, "The stair turns at every landing and turns you with it. I wrote along it as I went, the way I went.", vec2(70, 1330), 680, #{ size: 25, turn: -0.004 });
common::jot(leaf, "To read it you will have to turn too.", vec2(110, 1452), 560, #{ size: 27, ink: halls::thread_red(), turn: 0.005 });
leaf.figures.add(halls::gloss("ahi", vec2(940, 1360), 30.0, common::ink()));
common::jot(leaf, "and three", vec2(910, 1312), 200, #{ size: 20, ink: common::umber() });
leaves::clear(leaf, new_rectangle(vec2(985, 1420), 200, 200), 6);
journal_entry.add(common::bind(leaf, content("black_halls"), #{}));

// ==== grille ====

seed(4401);

// The lit room: its floor paved six by six with lettered stones, its
// roof pierced so the sun comes down on nine of them at a time; and at
// every hour the roof has turned a quarter, sunwise. The traveller drew
// the floor and the roof as it was at the first hour: laid over the
// floor and turned, the roof is a turning grille, and what the light
// falls on, hour by hour, row by row, is THE HALLS FEEL EVERY STEP EVEN
// YOURS (the turning_grille lock).
let grille_lock = new_lock("grille").add("g", "turning_grille", #{ base: 27, size: 6, seed: 7 });
let grille_ran = grille_lock.run(#{ plain_text: symbols(27, "THE HALLS FEEL EVERY STEP EVEN YOURS") });
let square = grille_ran.get("cipher_text").symbols();
let holes = grille_ran.get("grille").value().holes;
let ABC = "ABCDEFGHIJKLMNOPQRSTUVWXYZ";
let sign = |s| if s == 0 { "" } else { ABC.sub_string(s - 1, 1) };

fn grille_world() {
	let m = #{ course: 2, stretch: 5, paving: 0 };
	let w = [iso::block(0, 0, -2, 34, 34, 2, #{ joints: false }), iso::block(0, 0, 0, 4, 34, 16, m), iso::block(4, 0, 0, 30, 4, 16, m)];
	// the stones of the floor: six by six, each three cells, a little sunk
	// round, so they show
	for r in 0..6 {
		for c in 0..6 {
			w.push(iso::block(8 + c * 3, 8 + r * 3, 0, 3, 3, 0, #{ joints: false }));
		}
	}
	w = build::door(w, 2, 14, 0, "y", 3, 7, 2);
	w = build::door(w, 22, 2, 0, "x", 3, 7, 2);
	// a stair up the far wall to a door that isn't there
	w += build::flight([6, 26, 0], [0, 0, 1], [0, -1, 0], [1, 0, 0], 9, m + #{ wide: 2, thick: 2 });
	w = build::door(w, 2, 16, 10, "y", 2, 4, 2);
	w
}

let v = iso::view(vec2(600, 432), 12.0);
let world = grille_world();
let zb = new_iso_world().add(world);
let lights = [];
for h in holes { lights.push(iso::shaft(vec3(8 + (h % 6) * 3 + 1.5, 8 + (h / 6) * 3 + 1.5, 60.0), 1.25, #{ floor: 0.0, power: 1.0, haze: 0.9, glow: 0.4, through: false })); }
let st = zb.engrave(v, #{ lights: lights, unlit: [0.5, 0.66, 0.82], joint_black: 0.8, gloom: [600.0, 600.0, 220.0, 520.0, 0.7], ink: common::dark_ink(vec2(600, 640), 480.0), clip: [190, 220, 1010, 875] });
let pc = new_canvas();
pc.add(st.canvas);
for li in 0..lights.len() {
	pc.add(common::glaze(st.lit[li][0], common::sun(), 0.3, #{ gap: 3.0 }));
	pc.add(common::glaze(st.beam[li][0], common::sun(), 0.16, #{ gap: 3.0, angle: 1.5708 }));
	pc.add(common::glaze(st.beam[li][1], common::sun(), 0.08, #{ gap: 3.0, angle: 1.5708 }));
}
// the floor's joints and its letters, the lit ones in gold
let joints = new_path();
for k in 0..=6 {
	joints.append(v.curve([vec3(8 + k * 3, 8, 0), vec3(8 + k * 3, 26, 0)]));
	joints.append(v.curve([vec3(8, 8 + k * 3, 0), vec3(26, 8 + k * 3, 0)]));
}
pc.add(joints, common::hatch_pen("#2a1c14", 1.4));
let floor_hand = |ink| #{
	style: new_style(new_brush_style(ink, "Rough Ink", #{ brush_size: 2.0, min_pressure: 0.6, max_pressure: 0.85, pressure_profile: "taper" }), new_handwriting_style(#{ glyph_rotation_jitter: 0.03 })),
	type: new_type_style(glyphset("plain"), 26.0, #{}),
};
for c in 0..36 {
	let t = sign.call(square[c]);
	if t == "" { continue; }
	let lit = holes.contains(c);
	let g = write_at(t, vec2(0, 0), floor_hand.call(if lit { "#6a3f0c" } else { "#2a1c14" }));
	pc.add(v.lay_on(g, vec3(8 + (c % 6) * 3 + 1.5, 8 + (c / 6) * 3 + 1.5, 0.0), vec3(1, 0, 0), vec3(0, -1, 0)));
}
pc.add(common::border(new_rectangle(vec2(600, 547.5), 820, 655)));

// the copies: the floor, and the roof from below at the first hour
let copy_ink = "#2b1d14";
let cell = 52.0;
let floor_at = vec2(110, 930);
let roof_at = vec2(700, 930);
let grid = new_path();
for k in 0..=6 {
	for at in [floor_at, roof_at] {
		grid.append(new_line(at + vec2(k * cell, 0), at + vec2(k * cell, 6 * cell)));
		grid.append(new_line(at + vec2(0, k * cell), at + vec2(6 * cell, k * cell)));
	}
}
pc.add(grid, common::hatch_pen(copy_ink, 1.1));
let copy_hand = leaves::figures_hand(30.0, copy_ink);
for c in 0..36 {
	let t = sign.call(square[c]);
	if t != "" { pc.add(write_at(t, floor_at + vec2((c % 6) * cell + cell / 2.0, (c / 6) * cell + cell / 2.0), copy_hand)); }
}
// the roof: stone, hatched, but for the holes
let roof = new_rectangle(roof_at + vec2(3 * cell, 3 * cell), 6 * cell, 6 * cell);
let pierced = new_path();
for h in holes { pierced.append(new_rectangle(roof_at + vec2((h % 6) * cell + cell / 2.0, (h / 6) * cell + cell / 2.0), cell - 10.0, cell - 10.0)); }
pc.add(common::ruled(roof.copy().subtract(pierced), 3.0, 0.7854), common::hatch_pen(copy_ink, 0.9));
pc.add(common::glaze(pierced, common::sun(), 0.35, #{ gap: 3.0 }));
pc.add(pierced, common::hatch_pen(copy_ink, 1.6));
// which way it turns
let turn_arc = new_arc(roof_at + vec2(3 * cell, 3 * cell), 3 * cell + 30.0, -2.6, -0.5);
pc.add(turn_arc, common::hatch_pen(halls::thread_red(), 1.6));
let tip = roof_at + vec2(3 * cell, 3 * cell) + vec2((-0.5).cos(), (-0.5).sin()) * (3 * cell + 30.0);
pc.add(new_polyline([tip + vec2(-14, -6), tip, tip + vec2(-4, -15)]), common::hatch_pen(halls::thread_red(), 1.6));
// the thread, across the floor of the copy and off the page
pc.add(new_curve([vec2(-10, 1290), vec2(120, 1262), vec2(260, 1281), vec2(420, 1252), vec2(500, 1272), vec2(560, 1246), vec2(610, 1268), vec2(820, 1255), vec2(1000, 1275), vec2(1210, 1250)]), halls::thread_pen(halls::thread_red(), 1.3));

let leaf = common::leaf("grille", 4402, #{ fox_box: [40, 1280, 1160, 1560] });
leaves::place(leaf, pc, 12);
leaf.figures.add(leaves::centred("III. THE LIT ROOM", vec2(600, 140), leaves::title_hand(46.0, common::ink())));
leaves::clear(leaf, new_rectangle(vec2(600, 140), 640, 70), 8);
common::jot(leaf, "the floor, as I copied it", vec2(150, 880), 400, #{ size: 22, ink: common::umber() });
common::jot(leaf, "the roof laid over it, at the first hour", vec2(675, 880), 470, #{ size: 22, ink: common::umber() });
common::jot(leaf, "A square room, its floor paved with letters, six by six, and its roof pierced, so the sun comes down on a few of them. The roof turns: at every hour it has turned a quarter, sunwise. I lay on the floor and drew it as it was at the first hour. What the light falls on, hour by hour, row by row, is what the room says.", vec2(70, 1300), 800, #{ size: 23, turn: -0.003 });
leaf.figures.add(halls::gloss("lrw", vec2(960, 1340), 30.0, common::ink()));
common::jot(leaf, "three", vec2(950, 1292), 150, #{ size: 20, ink: common::umber() });
leaves::clear(leaf, new_rectangle(vec2(1010, 1400), 180, 200), 6);
journal_entry.add(common::bind(leaf, content("black_halls"), #{}));

// ==== threads ====

seed(4501);

// The hall of threads: pillars, and strung between them every thread
// anyone ever brought down to find the way back, all of them running to
// the one door at the end; each written along with what its owner wrote
// last. The red one is the traveller's: to read it, follow it, through
// the others, round and over, turning as it turns.
fn threads_world() {
	let m = #{ course: 2, stretch: 5, paving: 4 };
	let w = [iso::block(0, 0, -2, 64, 40, 2, m), iso::block(0, 0, 0, 3, 40, 20, m), iso::block(3, 0, 0, 61, 3, 20, m)];
	for i in 0..7 {
		for j in 0..4 {
			w.push(iso::block(9 + 8 * i, 8 + 8 * j, 0, 3, 3, 18, m));
		}
	}
	w = build::door(w, 40, 1, 0, "x", 5, 10, 2);
	w = build::door(w, 1, 18, 0, "y", 3, 6, 2);
	w
}

let v = iso::view(vec2(600 - 12 * 0.866 * 10.0, 260 + 20 * 10.0), 10.0);
let world = threads_world();
let zb = new_iso_world().add(world);
let lights = [iso::shaft(vec3(20, 20, 60.0), 7.0, #{ floor: 0.0, power: 1.0, haze: 0.8, glow: 0.4, through: false }), iso::shaft(vec3(52, 28, 60.0), 5.0, #{ floor: 0.0, power: 0.9, haze: 0.8, glow: 0.3, through: false })];
let st = zb.engrave(v, #{ lights: lights, unlit: [0.5, 0.62, 0.78], joint_black: 0.8, gloom: [560.0, 600.0, 320.0, 760.0, 0.6], ink: common::dark_ink(vec2(560, 560), 640.0), clip: [70, 230, 1130, 930] });
// where they all go: the door at the end
let door = v.point(vec3(42.5, 3.0, 4.0));
let says = [
	"i tied mine to the door i came in by and the door came with me",
	"follow it back follow it back follow it back follow it back",
	"it went slack in the night and when i pulled it it pulled back",
	"the thread is the only straight thing here and it is not straight",
	"i found the end of someone else's thread and it was tied to mine",
	"do not cut it whatever you do do not cut it",
	"mine goes down all of ours go down all of them go down",
	"it hums when something walks on the far end of it",
	"we tied them so we could find the way back and they are the way",
	"i have been winding mine up for a day and it does not get shorter",
];
let starts = [vec2(90, 300), vec2(85, 600), vec2(150, 905), vec2(420, 915), vec2(700, 920), vec2(1110, 900), vec2(1115, 640), vec2(1110, 300), vec2(860, 250), vec2(380, 250)];
let paths = [];
for i in 0..says.len() {
	let a = starts[i];
	let pts = [a];
	for k in 1..4 {
		let t = k / 4.0;
		pts.push(a + (door - a) * t + vec2(chance::either_way(4502, i, k) * 110.0, chance::either_way(4502, i, k + 10) * 80.0));
	}
	pts.push(door + vec2(chance::either_way(4502, i, 30) * 8.0, chance::either_way(4502, i, 31) * 8.0));
	paths.push(pts);
}
// the red one: in from the edge, twice round a pillar, back on itself,
// through all of them, and in at the door
let knot = v.point(vec3(18, 30, 9));
let red_pts = [vec2(-20, 1000), vec2(160, 880), vec2(330, 860), knot + vec2(-40, 0), knot + vec2(0, 30), knot + vec2(40, -10), knot + vec2(0, -40), knot + vec2(-46, 6),
	vec2(330, 520), vec2(520, 760), vec2(760, 820), vec2(960, 640), vec2(900, 470), vec2(700, 520), vec2(620, 640), vec2(500, 470), door + vec2(0, 6)];
// the threads catch what light there is: their lines cut bare through
// the dark
let bare = new_path();
for pts in paths + [red_pts] {
	let along = halls::hung(pts.map(|p| p + vec2(0, -6)), 0.05);
	let n = (along.length() / 6.0).to_int();
	let spine = along.points_along(n).map(|q| q.position);
	bare.union(new_tube(spine, spine.map(|p| 30.0), #{ caps: "round" }));
}
st.canvas.keep_bare(bare);
let pc = new_canvas();
pc.add(st.canvas);
for li in 0..lights.len() {
	pc.add(common::glaze(st.lit[li][0], common::sun(), 0.12, #{}));
	pc.add(common::glaze(st.beam[li][0], common::sun(), 0.1, #{ gap: 4.0, angle: 1.5708 }));
}
pc.add(common::border(new_rectangle(vec2(600, 580), 1060, 700)));
let thread_hand = |ink, size| #{
	style: new_style(new_brush_style(ink, "Rough Ink", #{ brush_size: 0.8 * size / 19.0, min_pressure: 0.45, max_pressure: 0.85, pressure_profile: "taper", color_jitter: 0.05 }), new_handwriting_style(#{ glyph_rotation_jitter: 0.03, glyph_position_jitter: [0.4, 0.6] })),
	type: new_type_style(glyphset("ayan"), size, #{}),
	paragraph: #{ clearance: 0.0 },
};
let web = new_canvas();
// threads with nothing on them, more than can be counted
for i in 0..26 {
	let a = vec2(80 + 1040 * chance::of(4504, i, 1), 240 + 680 * chance::of(4504, i, 2));
	let b = if i % 3 == 0 { door } else { vec2(80 + 1040 * chance::of(4504, i, 3), 240 + 680 * chance::of(4504, i, 4)) };
	web.add(halls::hung([a, (a + b) / 2.0 + vec2(chance::either_way(4504, i, 5) * 60.0, 0), b], 0.06), halls::thread_pen(halls::faded()[i % 7], 0.7));
}
for i in 0..says.len() {
	let ink = halls::faded()[i % 7];
	web.add(halls::hung(paths[i], 0.05), halls::thread_pen(ink, 1.0));
	// as big as their thread has room for
	let along = halls::hung(paths[i].map(|p| p + vec2(0, -10)), 0.05);
	let size = 19.0;
	let said = along.fill_with_text(says[i], thread_hand.call(ink, size));
	while said.len() > 1 && size > 11.0 {
		size -= 1.5;
		said = along.fill_with_text(says[i], thread_hand.call(ink, size));
	}
	web.add(said[0]);
}
pc.add(web);
let red_says = "MINE IS THE RED ONE. I TIED IT AT THE PIT AND KEPT IT TAUT ALL THE WAY: ROUND THE DOORS, DOWN THE STAIR, OVER THE LIT FLOOR, AND HERE IT RUNS IN WITH ALL THE OTHERS, AND I KNOW NOW WHAT THEY ARE FOR. EVERY THREAD IS TIED TO IT.";
let red_hand = #{
	style: new_style(new_brush_style(halls::thread_red(), "Rough Ink", #{ brush_size: 1.0, min_pressure: 0.5, max_pressure: 0.85, pressure_profile: "taper" }), new_handwriting_style(#{ glyph_rotation_jitter: 0.02 })),
	type: new_type_style(glyphset("plain"), 17.0, #{ glyph_tracking: 0.08 }),
	paragraph: #{ clearance: 0.0 },
};
pc.add(halls::hung(red_pts, 0.03), halls::thread_pen(halls::thread_red(), 1.6));
pc.add(halls::hung(red_pts.map(|p| p + vec2(0, -11)), 0.03).fill_with_text(red_says, red_hand)[0]);

let leaf = common::leaf("threads", 4503, #{ fox_box: [40, 1100, 1160, 1560] });
leaves::place_open(leaf, pc, 8);
leaf.figures.add(leaves::centred("IV. THE THREADS", vec2(600, 140), leaves::title_hand(46.0, common::ink())));
leaves::clear(leaf, new_rectangle(vec2(600, 140), 640, 70), 8);
leaves::clear(leaf, new_rectangle(vec2(600, 580), 1060, 700), 4);
common::jot(leaf, "Past the lit room the halls are full of threads. Others came down with thread, as I did, to find the way back. Theirs run everywhere, from door to pillar to each other, and all of them go the same way: in at the door at the end. Each has its owner's last words on it. Mine is the red one. You will have to follow it.", vec2(70, 1120), 800, #{ size: 24, turn: 0.003 });
leaf.figures.add(halls::gloss("suk", vec2(960, 1180), 30.0, common::ink()));
common::jot(leaf, "three", vec2(950, 1132), 150, #{ size: 20, ink: common::umber() });
leaves::clear(leaf, new_rectangle(vec2(1010, 1240), 180, 200), 6);
journal_entry.add(common::bind(leaf, content("black_halls"), #{}));

// ==== sand ====

seed(4601);

// The sand: the traveller's page as it was found in the morning, letters
// gone out of what was written at its top, fallen through the holes in
// the vault drawn under it into the hall below, onto heaps of sand that
// are, close to, more letters, worn small. Read in order, the letters
// that fell are THE SAND IS WHAT WE WROTE; the gaps they left say where
// each fell from.
let sand_lines = [
	["The sand that comes in through the holes is not sand.", [9, 24, 33, 48, 49, 50, 51]],
	["When it settles you can see what it is: letters, worn", [36]],
	["small, all that is left of everything ever written here,", [0, 43, 51]],
	["and the wind writes with them on the floor of the hall", [0, 4, 13, 17, 20, 41]],
	["all night, over and over, a word at a time.", [11, 34, 41]],
];
let write_hand = leaves::note_hand(36.0, "#22170f");
let holes_x = [170.0, 340.0, 520.0, 700.0, 880.0, 1040.0];
let vault_top = 640.0;
let vault_bottom = 710.0;
let floor_y = 1190.0;
let pc = new_canvas();
let fallen = [];
for li in 0..sand_lines.len() {
	let line = sand_lines[li][0];
	let gaps = sand_lines[li][1];
	let dashed = "";
	let k = 0;
	for ch in line.chars() {
		dashed += if gaps.contains(k) { "-" } else { `${ch}` };
		k += 1;
	}
	let at = vec2(80, 222 + li * 54.0);
	pc.add(write_line(dashed, at, write_hand));
	for g in gaps {
		let right = write_line(dashed.sub_string(0, g + 1), at, write_hand).bounds().max.x;
		fallen.push([line.sub_string(g, 1), vec2(right - 7.0, at.y)]);
	}
}
// the vault, in section: stone, cut through, pierced
let vault = new_rectangle(vec2(600, (vault_top + vault_bottom) / 2.0), 1120, vault_bottom - vault_top);
let piercings = new_path();
for x in holes_x { piercings.append(new_rectangle(vec2(x, (vault_top + vault_bottom) / 2.0), 30, vault_bottom - vault_top + 4)); }
let walls = new_rectangle(vec2(60, 935), 40, 510).union(new_rectangle(vec2(1140, 935), 40, 510)).union(new_rectangle(vec2(600, floor_y + 25), 1120, 50));
let section = vault.copy().subtract(piercings).union(walls);
pc.add(common::ruled(section, 5.0, 0.7854), common::hatch_pen(common::ink(), 0.9));
pc.add(common::ruled(section, 10.0, 2.3562), common::hatch_pen(common::indigo(), 0.7));
pc.add(section, common::hatch_pen(common::ink(), 1.3));
// the hall under: dark, but where the light comes down the holes
let hall = new_rectangle(vec2(600, (vault_bottom + floor_y) / 2.0), 1040, floor_y - vault_bottom);
let lit = new_path();
for x in holes_x { lit.append(new_polyline([vec2(x - 15, vault_bottom), vec2(x + 15, vault_bottom), vec2(x + 60, floor_y), vec2(x - 60, floor_y)], #{ closed: true })); }
let dark = hall.copy().subtract(lit);
pc.add(common::ruled(dark, 4.0, 0.0), common::hatch_pen(common::dark_ink_down(680.0, 1190.0), 0.9));
pc.add(common::ruled(dark, 8.0, 1.5708), common::hatch_pen(common::indigo(), 0.6));
pc.add(common::glaze(dark, common::indigo(), 0.12, #{ gap: 8.0 }));
pc.add(common::glaze(lit.copy().intersect(hall), common::sun(), 0.1, #{ gap: 4.0, angle: 1.5708 }));
// the heaps, and the streams down to them: all of it letters, worn small
let grain = #{
	style: new_style(new_brush_style("#4a3018", "Ink Pen", #{ brush_size: 0.7, min_pressure: 0.6, max_pressure: 0.8, pressure_profile: "constant" }), new_handwriting_style(#{ glyph_rotation_jitter: 3.1, glyph_position_jitter: [1.5, 1.5], glyph_scale_jitter: 0.3 })),
	type: new_type_style(glyphset("eldritch"), 8.0, #{ glyph_tracking: 0.05 }),
	paragraph: new_paragraph_style(#{ line_height: 0.85, clearance: 0.0, line_start_jitter: 4.0 }),
};
let grit = leaves::repeated(leaves::old_text(content("black_halls")), 6000);
let heaps = new_path();
for i in 0..holes_x.len() {
	let x = holes_x[i];
	let h = 110.0 + 30.0 * chance::of(4602, i, 1);
	let heap = new_polyline([vec2(x - 120, floor_y), vec2(x - 50, floor_y - h * 0.62), vec2(x, floor_y - h), vec2(x + 50, floor_y - h * 0.62), vec2(x + 120, floor_y)], #{ closed: true });
	heaps.append(heap);
	pc.add(write_inside_path(grit.sub_string(i * 700, 700), heap, grain).canvas);
	let stream = new_rectangle(vec2(x, (vault_bottom + floor_y - h) / 2.0), 10, floor_y - h - vault_bottom);
	pc.add(write_inside_path(grit.sub_string(4300 + i * 150, 150), stream, grain).canvas);
}
// the letters that fell: down from their gaps, onto the vault, through
// the nearest hole, down the light, and into the heap
let fall_hand = leaves::note_hand(30.0, "#5a2412");
for j in 0..fallen.len() {
	let ch = fallen[j][0];
	let from = fallen[j][1];
	let hi = 0;
	for i in 1..holes_x.len() { if (holes_x[i] - from.x).abs() < (holes_x[hi] - from.x).abs() { hi = i; } }
	let x = holes_x[hi];
	let low = 500.0 + 40.0 * chance::of(4603, j, 20);
	let steps = [vec2(from.x + chance::either_way(4603, j, 21) * 20.0, low), vec2(from.x + (x - from.x) * 0.55, vault_top - 22.0)];
	let trail = new_curve([from + vec2(0, 14), steps[0], steps[1], vec2(x, vault_top + 6.0)]);
	pc.add(trail.points_along(max(6, (trail.length() / 9.0).to_int())).reduce(|p, q| p.append(new_circle(q.position, 0.9)), new_path()), common::sand_pen("Ink Pen", 1.0, 0.6, 0.8, "constant", #{ ink: "#7a4a22", warp: 0.0 }));
	for k in 0..steps.len() {
		pc.add(write_at(ch, steps[k], leaves::note_hand(30.0 - k * 6.0, "#7a2a14") + #{ turn: chance::either_way(4603, j, k) * 1.4 }));
	}
	let land = vec2(x + chance::either_way(4603, j, 9) * 40.0, floor_y - 30.0 - 50.0 * chance::of(4603, j, 10));
	pc.add(write_at(ch, vec2(x + chance::either_way(4603, j, 11) * 4.0, vault_bottom + 60.0 + 300.0 * chance::of(4603, j, 12)), leaves::note_hand(18.0, "#5a2412") + #{ turn: chance::either_way(4603, j, 13) * 3.0 }));
	pc.add(write_at(ch, land, fall_hand + #{ turn: chance::either_way(4603, j, 14) * 1.5 }));
}
// the thread: in at the left, along the floor, out at the right
pc.add(new_curve([vec2(-10, 1205), vec2(150, 1192), vec2(330, 1200), vec2(520, 1188), vec2(700, 1198), vec2(900, 1190), vec2(1210, 1204)]), halls::thread_pen(halls::thread_red(), 1.3));

let leaf = common::leaf("sand", 4604, #{ fox_box: [40, 1240, 1160, 1560] });
leaves::place(leaf, pc, 10);
leaf.figures.add(leaves::centred("V. THE SAND", vec2(600, 130), leaves::title_hand(46.0, common::ink())));
leaves::clear(leaf, new_rectangle(vec2(600, 130), 600, 70), 8);
common::jot(leaf, "I wrote that at the top of the page last night. In the morning there were letters gone out of it, and sand on the floor of the page.", vec2(70, 1270), 820, #{ size: 25, turn: -0.003 });
common::jot(leaf, "Look at it close.", vec2(120, 1380), 500, #{ size: 28, ink: halls::thread_red(), turn: 0.006 });
leaf.figures.add(halls::gloss("ymf", vec2(960, 1300), 30.0, common::ink()));
common::jot(leaf, "three", vec2(950, 1252), 150, #{ size: 20, ink: common::umber() });
leaves::clear(leaf, new_rectangle(vec2(1010, 1360), 180, 200), 6);
journal_entry.add(common::bind(leaf, content("black_halls"), #{}));

// ==== map ====

seed(4701);

// The map: the halls as near as the traveller could draw them, which is
// round: rings of halls about the middle, one way from the way in to the
// middle and none out, and every hall with a letter in it. Walked from
// the way in, the letters passed say THE WAY OUT IS A WAY IN (the
// circular_maze_lock). The notes go round it, and the thread goes in a
// little way, and stops.
const MAP_SIZE = 960.0;
let maze_lock = new_lock("map").add("m", "circular_maze_lock", #{ base: 27, seed: 11, rings: 5 });
let maze_ran = maze_lock.run(#{ text: symbols(27, "THE WAY OUT IS A WAY IN") });
let maze = maze_ran.get("maze").value();
let drawn = illustration("circular_maze", #{ size: MAP_SIZE, heart: "", turned: true, glyph_size: 34.0, wall_ink: "#2b1d14", glyph_ink: "#2b1d14" }).run(#{ maze: maze })[0];
drawn.translate_by(HUB - vec2(MAP_SIZE / 2.0, MAP_SIZE / 2.0));
// where a cell is drawn, as the illustration lays it out
let rings = maze.sectors.len();
let wide = MAP_SIZE * 0.48 / (rings + lab::heart_radius());
let cell_at = |rc| {
	let n = maze.sectors[rc[0]];
	let t = -PI() / 2.0 + 2.0 * PI() * (rc[1] + 0.5) / n;
	HUB + vec2(t.cos(), t.sin()) * ((lab::heart_radius() + rc[0]) * wide + wide / 2.0)
};
let maze_route = lab::path(maze).map(|rc| cell_at.call(rc));
let pc = new_canvas();
// the middle: dark, where the sand goes
let heart_r = lab::heart_radius() * wide;
pc.add(common::glaze(new_circle(HUB, heart_r - 4.0), common::deep(), 0.6, #{ gap: 4.0 }));
pc.add(common::glaze(new_circle(HUB, heart_r * 0.6), common::deep(), 0.6, #{ gap: 4.0 }));
// the halls' stone between the rings, washed
pc.add(common::glaze(new_circle(HUB, MAP_SIZE * 0.48).subtract(new_circle(HUB, heart_r)), common::sand(), 0.07, #{ gap: 8.0 }));
pc.add(drawn);
// the thread: in from the top of the page to the way in, in a few halls,
// and cut
let way_in = maze_route[0];
let dir = (way_in - HUB).normalized();
let side = vec2(-dir.y, dir.x);
let tp = [HUB + dir * 900.0 + side * 60.0, HUB + dir * 640.0 - side * 30.0, HUB + dir * (MAP_SIZE * 0.5 + 30.0), way_in];
for i in 1..6 { tp.push(maze_route[i]); }
pc.add(new_curve(tp), halls::thread_pen(halls::thread_red(), 1.4));
let cut = maze_route[5];
pc.add(new_line(cut + vec2(-8, -8), cut + vec2(8, 8)), common::hatch_pen(halls::thread_red(), 1.6));
pc.add(new_line(cut + vec2(-8, 8), cut + vec2(8, -8)), common::hatch_pen(halls::thread_red(), 1.6));
// the rose: down, every way
let rose_at = vec2(1035, 1170);
let rose = new_path();
for k in 0..4 {
	let t = k * PI() / 2.0 - PI() / 2.0;
	let d = vec2(t.cos(), t.sin());
	let n = vec2(-d.y, d.x);
	rose.append(new_polyline([rose_at + n * 9.0, rose_at + d * 62.0, rose_at - n * 9.0], #{ closed: true }));
}
rose.append(new_circle(rose_at, 22.0));
pc.add(rose, common::hatch_pen(common::ink(), 1.3));
for k in 0..4 {
	let t = k * PI() / 2.0 - PI() / 2.0;
	pc.add(write_at("DOWN", rose_at + vec2(t.cos(), t.sin()) * 84.0, leaves::figures_hand(16.0, common::ink()) + #{ turn: t + PI() / 2.0 }));
}
// the notes, round it
let round_note = |text, angle, r, size, ink| {
	let n = write_at(text, vec2(0, 0), leaves::note_hand(size, ink));
	n.rotate_around(vec2(0, 0), angle + PI() / 2.0);
	n.translate_by(HUB + vec2(angle.cos(), angle.sin()) * r);
	n
};
pc.add(round_note.call("I have mapped them three times and they come out round", -2.0, MAP_SIZE * 0.5 + 34.0, 23.0, common::ink()));
pc.add(round_note.call("every way in them goes round, and in", -0.5, MAP_SIZE * 0.5 + 34.0, 23.0, common::ink()));
pc.add(round_note.call("there is one way to the middle and none out", 0.62, MAP_SIZE * 0.5 + 34.0, 23.0, common::ink()));
pc.add(round_note.call("my thread would go no further in", (way_in - HUB).angle() + 0.42, MAP_SIZE * 0.5 + 34.0, 23.0, halls::thread_red()));
pc.add(write_at("where the sand goes", HUB + vec2(0, heart_r + 16.0), leaves::note_hand(15.0, common::gold())));

let leaf = common::leaf("map", 4702, #{ fox_box: [40, 1290, 1160, 1560], fold: "across" });
leaves::place(leaf, pc, 6);
leaves::clear(leaf, new_circle(HUB, MAP_SIZE * 0.5 + 64.0), 2);
leaf.figures.add(leaves::centred("VI. THE MAP", vec2(600, 130), leaves::title_hand(46.0, common::ink())));
leaves::clear(leaf, new_rectangle(vec2(600, 130), 560, 70), 8);
common::jot(leaf, "The halls, as near as I can draw them. From the way in there is one way to the middle, and every hall on it has its letter. Walk it, and read what you pass.", vec2(70, 1320), 760, #{ size: 25, turn: -0.004 });
leaf.figures.add(halls::gloss("bcg", vec2(70, 1440), 28.0, common::ink()));
common::jot(leaf, "and three more of theirs", vec2(170, 1470), 300, #{ size: 20, ink: common::umber() });
leaves::clear(leaf, new_rectangle(vec2(250, 1500), 400, 140), 6);
journal_entry.add(common::bind(leaf, content("black_halls"), #{}));

// ==== middle ====

seed(4801);

// The middle, from above: where every hall's sand goes round and in, and
// every thread with it, wound together like a skein. The traveller's
// last account is written along their own thread as it winds in, the
// writing smaller each turn as the turns close, so that whoever reads it
// turns the book round and round and leans closer and closer; in the
// middle of it, IT IS NOT IN THE HALLS. IT IS THE HALLS.
const MIDDLE_R = 485.0;
let middle_says = [
	["This is the middle. The sand comes down every hall from every side and goes round here, and round, and in, and all the threads come in with it from every hall and wind together like a skein, and I have followed mine in to the end of it. There is no one here. There is nothing here. There is only the sand going round and the threads going in, and I know now what I have been in all this while, and what has been watching.", "dark"],
	["IT IS NOT IN THE HALLS. IT IS THE HALLS.", "red"],
	["It is every way that was ever made through them: every thread and stair and door and map, every way we made looking for a way out, laid each on the last, and it feels us move along them as a spider feels its web, and it is hungry, and it waits, because every way it is made of comes here. And I made it more. My thread, my map, this book: I drew it its halls on paper and it went into the paper. You can see it in the pages, in how the writing goes. I am writing this smaller now, so that it has to come close to read it, as you are,", "dark"],
	[leaves::repeated("closer,", 4400) + " closer. Now look up.", "dark"],
];
let spiral_ink = new_gradient([[0.0, common::gold()], [0.3, "#8a5a1c"], [0.6, "#3a2414"], [1.0, "#1d140c"]], #{ center: HUB, radius: MIDDLE_R });
// rough in the outer turns, a fine pen in the inner, its width shrinking
// with the writing
let spiral_hand = |rough, ink| #{
	style: new_style(new_brush_style(if ink == "red" { halls::thread_red() } else { spiral_ink }, if rough { "Rough Ink" } else { "Ink Pen" }, #{ brush_size: 1.9, min_pressure: 0.45, max_pressure: 0.8, pressure_profile: "taper", pressure_wander: 0.15, color_jitter: 0.04 }),
		new_handwriting_style(#{ glyph_rotation_jitter: 0.02, glyph_position_jitter: [0.5, 0.7], glyph_scale_jitter: 0.03 })),
	type: new_type_style(glyphset(if ink == "red" { "plain" } else { "ayan" }), if ink == "red" { 44.0 } else { 56.0 }, #{ glyph_tracking: if ink == "red" { 0.1 } else { 0.0 } }),
};
let wound = halls::spiral_in(middle_says, HUB, MIDDLE_R, spiral_hand, #{ size: 56.0, line_height: 1.25, start: -0.3, least: 3.0 });
let pc = new_canvas();
// the sand going round: ripples between the turns, and the bottom
for k in 0..40 {
	let r = MIDDLE_R * (-(k + 0.62) * 1.25 * 56.0 / MIDDLE_R).exp();
	if r < 6.0 { break; }
	pc.add(new_circle(HUB, r + 3.0 * (k % 2)).points_along(max(12, (r / 2.5).to_int())).reduce(|p, q| p.append(new_circle(q.position, 0.5)), new_path()), common::sand_pen("Ink Pen", 0.9, 0.5, 0.7, "constant", #{ ink: "#9a7240", warp: 0.0 }));
}
pc.add(common::glow(HUB, 9.0, common::deep(), 0.8));
// every thread coming in, twisting as it comes
let web = new_path();
for i in 0..34 {
	let a0 = i * 2.0 * PI() / 34.0 + chance::either_way(4802, i, 1) * 0.08;
	let pts = [];
	for j in 0..=40 {
		let u = j / 40.0;
		let r = 820.0 * (1.0 - u) ** 1.6;
		let a = a0 + u * 1.9;
		pts.push(HUB + vec2(a.cos(), a.sin()) * max(r, 2.0));
	}
	let cord = new_curve(pts);
	pc.add(cord, halls::thread_pen(halls::faded()[i % 7], 0.8));
}
// the red one, wound in under the writing
let k_shear = 1.25 * 56.0 / (2.0 * PI() * MIDDLE_R);
// thinning as it goes in, as the writing does
let xx = 0.0;
let red = [];
let red_w = 1.4;
while xx < 2.0 * PI() * MIDDLE_R * wound.turns {
	let y = 24.0 + xx * k_shear;
	let rho = MIDDLE_R * (-y / MIDDLE_R).exp();
	let phi = -0.3 + xx / MIDDLE_R;
	red.push(HUB + vec2(phi.sin(), -phi.cos()) * rho);
	xx += max(2.0, rho * 0.05);
	let w = max(0.2, 1.4 * rho / MIDDLE_R);
	if red.len() > 40 && w < red_w * 0.8 {
		pc.add(new_polyline(red), halls::thread_pen(halls::thread_red(), red_w));
		red = [red[red.len() - 1]];
		red_w = w;
	}
}
pc.add(new_polyline(red), halls::thread_pen(halls::thread_red(), red_w));
pc.add(wound.canvas);

let leaf = common::leaf("middle", 4803, #{ fox_box: [40, 1290, 1160, 1560] });
leaves::place(leaf, pc, 6);
leaves::clear(leaf, new_circle(HUB, MIDDLE_R + 30.0), 2);
leaf.figures.add(leaves::centred("VII. THE MIDDLE", vec2(600, 130), leaves::title_hand(46.0, common::ink())));
leaves::clear(leaf, new_rectangle(vec2(600, 130), 600, 70), 8);
leaf.figures.add(halls::gloss("pv", vec2(980, 1360), 30.0, common::ink()));
common::jot(leaf, "the last two", vec2(950, 1312), 180, #{ size: 20, ink: common::umber() });
leaves::clear(leaf, new_rectangle(vec2(1020, 1390), 200, 160), 6);
common::jot(leaf, "Read it turning the book round. When it gets too small to read, come closer.", vec2(70, 1320), 640, #{ size: 24, ink: halls::thread_red(), turn: 0.004 });
journal_entry.add(common::bind(leaf, content("black_halls"), #{}));

// ==== last ====

seed(4901);

// The last page, written upside down, so the book has to be turned once
// more: the traveller's letter to whoever comes after, and in the middle
// of it every way the reader has gone, each laid on the last as the
// halls lay them, at the place they all share: the counting round the
// doors, the one way through the map, the threads coming in to the
// middle and the way wound in among them. Together they are a web. The
// red thread runs out of it and off the page, toward the hand holding
// the book.
fn last_fall_order(n, k) {
	let left = [];
	for i in 0..n { left.push(i); }
	let order = [];
	let at = 0;
	while left.len() > 0 {
		at = (at + k - 1) % left.len();
		order.push(left[at]);
		left.remove(at);
	}
	order
}

const LAST_SHRINK = 0.74;
let web = new_canvas();
let red = halls::thread_red();
// the threads coming in to the middle
for i in 0..34 {
	let a0 = i * 2.0 * PI() / 34.0 + chance::either_way(4802, i, 1) * 0.08;
	let pts = [];
	for j in 0..=40 {
		let u = j / 40.0;
		let a = a0 + u * 1.9;
		pts.push(HUB + vec2(a.cos(), a.sin()) * max(560.0 * (1.0 - u) ** 1.6, 2.0));
	}
	web.add(new_curve(pts), halls::thread_pen(halls::faded()[i % 7], 0.9));
}
// the way wound in
let wk = 1.25 * 56.0 / (2.0 * PI() * MIDDLE_R);
let wound_pts = [];
let wound_w = 1.0;
let xx = 0.0;
loop {
	let rho = MIDDLE_R * (-(24.0 + xx * wk) / MIDDLE_R).exp();
	if rho < 16.0 { break; }
	let phi = -0.3 + xx / MIDDLE_R;
	wound_pts.push(HUB + vec2(phi.sin(), -phi.cos()) * rho);
	xx += max(2.0, rho * 0.05);
	let w = max(0.25, 1.0 * (rho / MIDDLE_R).sqrt());
	if wound_pts.len() > 30 && w < wound_w * 0.85 {
		web.add(new_polyline(wound_pts), common::hatch_pen(red, wound_w));
		wound_pts = [wound_pts[wound_pts.len() - 1]];
		wound_w = w;
	}
}
web.add(new_polyline(wound_pts), common::hatch_pen(red, wound_w));
// the counting round the doors, door to door as they opened
let fell = last_fall_order(DOORS_N, 7);
let chords = fell.map(|i| HUB + vec2((-PI() / 2.0 + 2.0 * PI() * i / DOORS_N).cos(), (-PI() / 2.0 + 2.0 * PI() * i / DOORS_N).sin()) * 318.0);
web.add(new_polyline(chords), common::hatch_pen(red, 1.3));
for p in chords { web.add(new_circle(p, 4.0), common::hatch_pen(red, 1.3)); }
// the one way through the map
web.add(new_curve(maze_route), common::hatch_pen(red, 1.8));
web.translate_by(-HUB).scale_by(vec2(LAST_SHRINK, LAST_SHRINK)).translate_by(HUB);
let pc = new_canvas();
pc.add(web);
// what each is, written by it
let tag = |text, at| write_at(text, at, leaves::note_hand(19.0, common::umber()));
pc.add(tag("the doors", HUB + vec2(-318, -40) * LAST_SHRINK + vec2(-60, 0)));
pc.add(tag("the map", HUB + vec2(330, -300) * LAST_SHRINK));
pc.add(tag("the threads", HUB + vec2(-420, 300) * LAST_SHRINK));
pc.add(tag("the way in", HUB + vec2(200, 420) * LAST_SHRINK));
// and the thread, out of the middle and off the page
pc.add(halls::hung([HUB, HUB + vec2(60, 160), vec2(700, 1180), vec2(560, 1400), vec2(640, 1620)], 0.04), halls::thread_pen(red, 1.8));

let leaf = common::leaf("last", 4902, #{ fox_box: [40, 1200, 1160, 1560] });
leaves::place(leaf, pc, 4);
leaves::clear(leaf, new_circle(HUB, 430.0), 2);
leaf.figures.add(leaves::centred("VIII. THE WAY OUT", vec2(600, 120), leaves::title_hand(46.0, common::ink())));
leaves::clear(leaf, new_rectangle(vec2(600, 120), 640, 70), 8);
common::jot(leaf, "To whoever reads this. You came the way I came: round the doors, down the stair, over the lit floor, through the threads, into the sand, along the map and in to the middle, turning the book as I turned, counting as I counted, leaning close. Here is every way you went, each laid on the last, as the halls lay them.", vec2(70, 190), 1060, #{ size: 25, turn: 0.002 });
common::jot(leaf, "It is not a map of the halls. It is the halls. Every way through is one more thread of it, and it feels along them for what moves, and it never has to come for us, because we come. I wrote this to show the way out, and it is the way in. You have been reading the halls all this while, and they have been reading you. The other end of my thread is in your hand.", vec2(70, 1220), 1060, #{ size: 25, turn: -0.002 });
leaf.figures.add(leaves::centred("AND YOU HAVE WALKED IT ALL.", vec2(600, 1440), leaves::carved_hand(34.0, red)));
leaves::clear(leaf, new_rectangle(vec2(600, 1440), 760, 60), 8);
leaf.figures.add(halls::gloss("x", vec2(1010, 1490), 28.0, common::ink()));
common::jot(leaf, "the last of them", vec2(960, 1460), 180, #{ size: 19, ink: common::umber() });
leaves::clear(leaf, new_rectangle(vec2(1050, 1500), 200, 90), 6);
journal_entry.add(halls::bind_turned(leaf, content("black_halls"), #{}));
