// The third draft of The Black Halls (ten pages), kept as it was shown;
// entries/black_halls is the last.
//
// The Black Halls: a traveller's notebook of the halls under the
// desert, the sand pouring into them through every hole in their vaults,
// built as no halls are built; and of what follows the traveller through
// them, round the next corner, at the edge of the light: a thing that
// learns them, walks in their tracks, measures its hand against theirs
// and practises their writing, until the last page is in a hand that is
// theirs as no hand writes it. Gold is the light and the traveller's;
// indigo the dark of the halls; rust its ink, more of it page by page;
// its skin a pallid grey-green.
//
// Ten pages, each its own section from a seed of its own: the title (the
// halls cut open under the dunes), the city (the first hall: terraces of
// doors round a well of light, eyes in the doors), where I slept (the
// ring in the sand where it lay round the sleeper, and the tracks, hands
// turning to boots), the well (the second hall: a stairwell going down),
// the downs (the third: three floors, each the others' wall, its notes
// written each down its own way), the map (the way, and its track, its
// fourth hall, its words copied backwards), the hands (its hand drawn
// round over the traveller's, one more of everything), the book (the
// book drawn as it lay by the lamp, and drawn again in it, nearer each
// time, until it's drawing), the copybook (its lines, learning the hand)
// and the last page. The plates are engraved by
// lib/black_halls_third_draft's voxel engraver: blocks in an isometric
// z-buffer, every face hatched in the tone its light leaves it, the edges
// and joints cut white in the dark.

import "lib/inks" as inks;
import "lib/chance" as chance;
import "lib/shapes" as shapes;
import "lib/leaves" as leaves;
import "lib/engraving" as engraving;
import "lib/black_halls_third_draft" as halls;

// ==== title ====

seed(4101);

// The title: the halls cut open, a block of the desert lifted out with
// them in it: the dunes on top, a crack in them the sand goes down, and
// under it hall under hall, the stone cut back to show them: stairs down
// from one to the next, doors out of all of them into more, the sand
// going down through a hole in every floor to the bottom, where it's
// dark; and in one hall down is the wall.
fn title_world() {
	let m = #{ course: 2, stretch: 5, paving: 4 };
	let w = [halls::cube(0, 0, 0, 40, 40, 44, m)];
	let rooms = [
		// under the dunes: a hall at the corner, a lesser one beside it
		halls::cube(8, 21, 36, 33, 20, 7),
		halls::cube(25, 3, 36, 16, 15, 6),
		halls::cube(27, 18, 36, 4, 3, 4),
		// the long hall
		halls::cube(3, 11, 25, 38, 30, 9),
		// the hall where down is the wall, and the room beside it
		halls::cube(11, 19, 15, 30, 22, 8),
		halls::cube(29, 2, 15, 12, 13, 8),
		// the bottom
		halls::cube(5, 5, 3, 36, 36, 10),
	];
	let holes = [
		// the crack, the holes the sand goes down, and a stairwell
		halls::cube(18, 27, 43, 4, 5, 1),
		halls::cube(18, 27, 34, 4, 4, 2),
		halls::cube(18, 27, 23, 4, 4, 2),
		halls::cube(18, 27, 13, 4, 4, 2),
		halls::cube(27, 31, 34, 13, 3, 2),
		// where the stairs cut by the block's sides go up through floors
		halls::cube(11, 37, 34, 13, 3, 2),
		halls::cube(37, 19, 23, 3, 13, 2),
		halls::cube(18, 37, 13, 14, 3, 2),
	];
	w = halls::carve_all(w, rooms + holes);
	// the stair up from the long hall to the hall under the dunes
	w += halls::flight([27, 31, 25], [0, 0, 1], [1, 0, 0], [0, 1, 0], 11, m + #{ wide: 3 });
	// pillars down the long hall
	for k in 0..3 { w.push(halls::cube(8 + 10 * k, 15, 25, 2, 2, 9, m)); }
	// in the hall where down is the wall: a stair up its back wall the
	// wall's way, a door in its floor
	w += halls::flight([11, 22, 17], [1, 0, 0], [0, 1, 0], [0, 0, 1], 12, m + #{ wide: 2, thick: 2, up: 0 });
	w = halls::door(w, 11, 30, 15, "y", 4, 3, 2);
	// stairs cut through by the block's sides, the steps in profile
	w += halls::flight([12, 37, 25], [0, 0, 1], [1, 0, 0], [0, 1, 0], 11, m + #{ wide: 3, thick: 2 });
	w += halls::flight([37, 31, 15], [0, 0, 1], [0, -1, 0], [1, 0, 0], 10, m + #{ wide: 3, thick: 2 });
	w += halls::flight([31, 37, 3], [0, 0, 1], [-1, 0, 0], [0, 1, 0], 12, m + #{ wide: 3, thick: 2 });
	// stairs down to the bottom, round its walls
	w += halls::flight([5, 41, 3], [0, 0, 1], [0, -1, 0], [1, 0, 0], 10, m + #{ wide: 3, thick: 2 });
	// doors out of every hall into more
	w = halls::door(w, 6, 25, 36, "y", 3, 4, 2);
	w = halls::door(w, 13, 19, 36, "x", 3, 4, 2);
	w = halls::door(w, 1, 20, 25, "y", 3, 5, 2);
	w = halls::door(w, 1, 30, 25, "y", 3, 5, 2);
	w = halls::door(w, 32, 1, 15, "x", 3, 5, 2);
	w = halls::door(w, 20, 3, 3, "x", 4, 6, 2);
	w = halls::door(w, 3, 14, 3, "y", 4, 6, 2);
	w = halls::door(w, 31, 3, 3, "x", 3, 6, 2);
	// the dunes: the desert's floor over all of it, heaped in ridges
	// with their steep faces downwind, a cell at a time
	let dunes = [];
	for x in 0..40 {
		let run = 0;
		let start = 0;
		for y in 0..=40 {
			let h = -1;
			if y < 40 && !(x >= 18 && x < 22 && y >= 27 && y < 32) {
				let u = (x * 0.8 + y * 0.45) / 11.0;
				let t = u - u.floor();
				let pr = if t < 0.72 { t / 0.72 } else { (1.0 - t) / 0.28 };
				h = (1.6 + 3.6 * pr * (0.65 + 0.35 * (y * 0.19 + x * 0.05).sin())).round().to_int();
			}
			if y > 0 && (h != run || y == 40) {
				if run > 0 { dunes.push(halls::cube(x, start, 44, 1, y - start, run, #{ mat: "sand" })); }
				start = y;
			}
			if y == 0 { start = 0; }
			run = h;
		}
	}
	// the sand that's come down, on every floor
	for d in [[14, 25, 36, 10, 8, 1], [16, 24, 25, 10, 12, 1], [15, 25, 15, 9, 10, 1], [10, 16, 3, 24, 22, 1], [16, 24, 4, 12, 12, 1]] {
		dunes.push(halls::cube(d[0], d[1], d[2], d[3], d[4], d[5], #{ mat: "sand" }));
	}
	w + dunes
}

let v = halls::view(vec2(600, 810), 10.0);
let world = title_world();
let zb = halls::build(world, #{});
let sky = halls::shaft(vec3(20, 20, 200), 60.0, #{ floor: 44.0, power: 1.0, haze: 0.0, glow: 0.0 });
let crack = halls::shaft(vec3(20, 29, 48), 2.3, #{ floor: 3.0, power: 1.0, haze: 0.8, glow: 0.6, through: true });
// the lamp I camp by, in the long hall
let camp = halls::lamp(vec3(33, 24, 26.5), 13.0, #{ power: 0.9 });
let lights = [sky, crack, camp];
let st = halls::stone(v, zb, #{ lights: lights, section: [[1, 40], [2, 40]], unlit: [0.82, 0.88, 0.95], joint_black: 0.8, ink: halls::dark_ink(halls::iso(v, vec3(28, 26, 30)), 620.0), sand_ink: "#4a3018" });
// at the bottom, in the dark: round the edge of a door
let hand = halls::fingers(v, #{ f: 2, p: 5 }, 34.0, 6.4, vec2(1, 0), vec2(0, 1), 2.6, 4, 0.3, #{ seed: 8, hook: 0.45, spread: 1.6 });
let grip = hand.shape.copy().intersect(halls::showing(v, zb, #{ f: 2, p: 5 }, 34, 3, 40, 10));
st.canvas.keep_bare(grip);
let pc = new_canvas();
pc.add(st.canvas);
// the colour: the dark gone to indigo, the light gold where it falls
for li in 0..lights.len() {
	let g = if li == 2 { halls::gold() } else { halls::sun() };
	pc.add(halls::glaze(st.lit[li][1], g, 0.06, #{}));
	pc.add(halls::glaze(st.lit[li][0], g, 0.12, #{}));
	pc.add(halls::glaze(st.beam[li][1], halls::sun(), 0.06, #{}));
	pc.add(halls::glaze(st.beam[li][0], halls::sun(), 0.12, #{}));
}
let falls = [[vec3(20, 29.5, 47.0), vec3(20, 29.5, 37.0)], [vec3(20, 29.0, 36.0), vec3(20, 29.0, 26.0)], [vec3(20, 29.0, 25.0), vec3(20, 29.0, 16.0)], [vec3(20, 29.0, 15.0), vec3(20, 29.0, 4.5)]];
for (f, k) in falls {
	let s = halls::stream(v, zb, f[0], f[1], #{ seed: 50 + k, w: 1.1, strands: 13 });
	pc.add(halls::tint(s.cover, #{ strength: 0.3 }));
	pc.add(s.canvas, #{ covers: s.cover });
	let h = halls::cone(v, zb, f[1] - vec3(0, 0, 0.5), 2.4, 1.8, #{ seed: 60 + k });
	pc.add(halls::tint(h.cover, #{ strength: 0.22 }));
	pc.add(h.canvas, #{ covers: h.cover });
}
pc.add(halls::pale(grip, halls::pallid(), hand.knuckles, #{ each: hand.each.copy().intersect(grip), rim: halls::pallid_edge() }));
let leaf = halls::leaf("title", 4102, #{ fox_box: [40, 1190, 1160, 1560] });
leaves::place(leaf, pc, 14);
// the title over it
let gilt = leaves::title_hand(64.0, halls::gold());
gilt.style = new_style(new_brush_style(halls::gold(), "Gilt", 64.0 * 0.07, #{ min_pressure: 0.6, max_pressure: 0.95, pressure_profile: "taper" }), new_handwriting_style(#{ glyph_rotation_jitter: 0.015, glyph_scale_jitter: 0.02, passes: 2, pass_end_jitter: 0.64 }));
let written = write_line("THE BLACK HALLS", vec2(0, 0), gilt);
let b = written.bounds();
leaf.figures.add(written.translate_by(vec2(600, 150) - b.center));
leaves::clear(leaf, new_rectangle(vec2(600, 150), b.max.x - b.min.x + 40, b.max.y - b.min.y + 24), 6);
halls::jot(leaf, "Being the halls under the sand, drawn as I went down through them, and the way, so that whoever finds this will know it, and not take it. I came alone.", vec2(96, 1250), 1010, #{ size: 28, turn: -0.003 });
halls::jot(leaf, "Two sets of tracks go down. I came alone.", vec2(560, 1366), 520, #{ size: 29, ink: halls::rust(), turn: 0.01 });
journal_entry.add(halls::bind(leaf, content("black_halls_third_draft"), #{}));

// ==== city ====

seed(4201);

// The city: terraces of black stone at every height, running on past the
// page every way, each drop from one to the next a wall of doors or a
// stair, towers with doors where no floor reaches, a beam between two of
// them that meets itself, stairs that go on up a wall sideways; sand
// lying in the low courts, and coming down in three shafts of light.

// How high the city stands at a cell of its plan (in levels), worked out
// from the plan's seed: a few broad swells and a little noise, no two
// cells side by side more than three levels apart.
fn city_levels(g, seed) {
	let h = [];
	for i in 0..g {
		for j in 0..g {
			let a = 4.0 + 2.2 * (i * 0.47 + 0.7).sin() + 2.0 * (j * 0.53 + 2.1).cos() + 1.4 * ((i - j) * 0.29).sin();
			h.push(max(0, min(10, (a + 2.0 * chance::either_way(seed, i * 31 + j, 1)).round().to_int())));
		}
	}
	for pass in 0..4 {
		for i in 0..g {
			for j in 0..g {
				for nb in [[i + 1, j], [i, j + 1]] {
					if nb[0] >= g || nb[1] >= g { continue; }
					let a = h[i * g + j];
					let b = h[nb[0] * g + nb[1]];
					if a - b > 3 { h[nb[0] * g + nb[1]] = a - 3; }
					if b - a > 3 { h[i * g + j] = b - 3; }
				}
			}
		}
	}
	h
}

// The city's blocks: cells `c` across, `g` of them each way, a level
// `lv` cells high. Gives #{ blocks, courts (where the sand lies, as
// [x, y, z] of each court's middle), tops (each cell's height) }.
fn city_world(g, c, lv, seed) {
	let h = city_levels(g, seed);
	let m = #{ course: 2, stretch: 5, paving: 4 };
	let kind = [];
	let tops = [];
	for i in 0..g {
		for j in 0..g {
			let r = chance::of(seed, i * 31 + j, 2);
			let k = if r < 0.16 { "tower" } else if r < 0.28 { "court" } else { "block" };
			// the well in the middle, deep, the light falling into it
			let mid = g / 2;
			let top = if k == "court" { h[i * g + j] * lv - 6 } else { h[i * g + j] * lv + 3 };
			if i >= mid - 1 && i <= mid + 2 && j >= mid - 1 && j <= mid + 2 {
				// round it, its far side tall and its near side low, so the
				// eye sees down into it
				k = "block";
				top = if i == mid - 1 || j == mid - 1 { 26 } else { 4 };
				if (i == mid || i == mid + 1) && (j == mid || j == mid + 1) { k = "well"; top = -2; }
			}
			// the way down to it from the eye, stepping down, low enough
			// that the eye sees over it all the way to the well's floor
			let ahead = ((i + j + 1) * c - 2 * (mid * c)) / 2;
			let aside = (i - j).abs() * c;
			if ahead > 2 * c && aside <= 3 * c {
				if k == "tower" { k = "block"; }
				top = min(top, ahead - 10 + aside / 2);
			}
			kind.push(k);
			tops.push(top);
		}
	}
	let cells = [];
	let courts = [];
	let doorlist = [];
	for i in 0..g {
		for j in 0..g {
			let k = kind[i * g + j];
			let top = tops[i * g + j];
			let x = i * c;
			let y = j * c;
			let w = [];
			if k == "well" {
				w.push(halls::cube(x, y, -6, c, c, top + 6, m));
				w.push(halls::cube(x, y, top, c, c, 1, #{ mat: "sand" }));
			} else if k == "court" {
				w.push(halls::cube(x, y, -6, c, c, top + 6, m));
				w.push(halls::cube(x + 1, y + 1, top, c - 2, c - 2, 1, #{ mat: "sand" }));
				w.push(halls::cube(x, y, top, c, 1, 2, m));
				w.push(halls::cube(x, y, top, 1, c, 2, m));
				courts.push([x + c / 2, y + c / 2, top + 1]);
			} else {
				w.push(halls::cube(x, y, -6, c, c, top + 6, m));
			}
			if k == "tower" {
				let th = lv * (3 + (chance::of(seed, i * 31 + j, 3) * 6.0).to_int());
				let tw = [halls::cube(x + 2, y + 2, top, c - 4, c - 4, th, m)];
				tw = halls::door(tw, x + 3, y + c - 4, top, "x", 2, 4, 2);
				tw = halls::door(tw, x + c - 4, y + 3, top + th - 6, "y", 2, 4, 2);
				if th > 14 { tw = halls::door(tw, x + 3, y + c - 4, top + th / 2, "x", 2, 4, 2); }
				w += tw;
			}
			// where it drops to the next cell toward the eye: doors in the drop
			for dir in 0..2 {
				let ni = if dir == 0 { i + 1 } else { i };
				let nj = if dir == 0 { j } else { j + 1 };
				if ni >= g || nj >= g { continue; }
				let d = top - tops[ni * g + nj];
				if d < 5 { continue; }
				let r = chance::of(seed, (i * 31 + j) * 2 + dir, 4);
				if r < 0.8 {
					let p = if dir == 0 { (i + 1) * c } else { (j + 1) * c };
					let base = if dir == 0 { y } else { x };
					w = halls::doors(w, if dir == 0 { "y" } else { "x" }, p, base + 1, tops[ni * g + nj], 2, 4, 2, min(d - 1, 4));
					for q in 0..2 { doorlist.push([if dir == 0 { "y" } else { "x" }, p, base + 1 + q * 4, tops[ni * g + nj], 2, min(d - 1, 4)]); }
				}
			}
			cells.push(w);
		}
	}
	// stairs down every other drop, standing in the lower cell
	let stairs = [];
	for i in 0..g {
		for j in 0..g {
			let top = tops[i * g + j];
			for dir in 0..2 {
				let ni = if dir == 0 { i + 1 } else { i };
				let nj = if dir == 0 { j } else { j + 1 };
				if ni >= g || nj >= g { continue; }
				let ntop = tops[ni * g + nj];
				let d = top - ntop;
				if d < 3 || chance::of(seed, (i * 31 + j) * 2 + dir, 6) < 0.4 || kind[ni * g + nj] == "well" { continue; }
				let n = min(d, c - 1);
				let a = 1 + (chance::of(seed, (i * 31 + j) * 2 + dir, 5) * (c - 4)).to_int();
				if dir == 0 {
					stairs += halls::flight([(i + 1) * c + n, j * c + a, ntop], [0, 0, 1], [-1, 0, 0], [0, 1, 0], n, m + #{ wide: 2 });
				} else {
					stairs += halls::flight([i * c + a, (j + 1) * c + n, ntop], [0, 0, 1], [0, -1, 0], [1, 0, 0], n, m + #{ wide: 2 });
				}
			}
		}
	}
	let blocks = [];
	for w in cells { blocks += w; }
	#{ blocks: blocks + stairs, courts: courts, tops: tops, kinds: kind, doors: doorlist }
}

// The beam that meets itself: along x, along y, back up z to where it
// began, its first few cells drawn over its last.
fn city_beam(x, y, z, l) {
	let o = #{ course: 2, stretch: 6, paving: 0 };
	[
		halls::cube(x, y, z, l + 2, 2, 2, o),
		halls::cube(x + l, y + 2, z, 2, l, 2, o),
		halls::cube(x + l, y + l, z + 2, 2, 2, l - 2, o),
		halls::cube(x, y, z, 4, 2, 2, o + #{ lift: 3 * l }),
	]
}

const CITY_G = 22;
const CITY_C = 8;
let v = halls::view(vec2(600, 630 - (CITY_G / 2 + 1) * CITY_C * 10), 10.0);
let city = city_world(CITY_G, CITY_C, 3, 42);
// the beam that meets itself, over the middle of the city, and a stair
// that climbs a wall the wall's way up
let wc = (CITY_G / 2 + 1) * CITY_C;
let world = city.blocks + city_beam(wc - 8, wc - 8, 42, 16);
// the stair down the well's far walls, its last steps under the sand,
// and a door in the wall above it that no stair comes to
let wm = #{ course: 2, stretch: 5, wide: 2, thick: 2 };
let w0 = wc - CITY_C;
world += halls::flight([w0, w0 + 16, -2], [0, 0, 1], [0, -1, 0], [1, 0, 0], 14, wm);
world.push(halls::cube(w0, w0, 10, 2, 2, 2, wm));
world += halls::flight([w0 + 2, w0, 12], [0, 0, 1], [1, 0, 0], [0, 1, 0], 14, wm);
world = halls::door(world, w0 - 2, w0 + 7, 15, "y", 3, 4, 2);
let zb = halls::build(world, #{});
// the shafts: a great one into the well in the middle, two lesser ones
// into courts near it
let mid = vec3(CITY_G / 2 * CITY_C + CITY_C, CITY_G / 2 * CITY_C + CITY_C, -1.0);
let lights = [halls::shaft(vec3(mid.x, mid.y, 120), 5.5, #{ floor: -1.0, power: 1.2, haze: 1.3 })];
let falls = [[mid, 1.6, 5.0, 3.6]];
let picks = [];
for cc in city.courts {
	let q = halls::iso(v, vec3(cc[0], cc[1], cc[2]));
	if q.x > 260 && q.x < 940 && q.y > 260 && q.y < 1000 && (q - vec2(600, 640)).length() > 220 { picks.push(cc); }
}
for (cc, k) in picks {
	if k >= 2 { break; }
	lights.push(halls::shaft(vec3(cc[0], cc[1], 120), 2.4, #{ floor: cc[2] * 1.0, power: 1.0, haze: 0.9 }));
	falls.push([vec3(cc[0], cc[1], cc[2]), 0.8, 2.4, 1.9]);
}
lights.push(halls::lamp(vec3(mid.x, mid.y, 2), 40.0, #{ power: 0.7 }));
let st = halls::stone(v, zb, #{ lights: lights, unlit: [0.62, 0.78, 0.92], clip: [70, 90, 1130, 1190], gloom: [600.0, 640.0, 200.0, 600.0, 0.92], black: 0.86, joint_black: 0.74, ink: halls::dark_ink(vec2(600, 600), 640.0), sand_ink: "#4a3018" });
// what waits in the door no stair comes to
let hand = halls::fingers(v, #{ f: 1, p: w0 }, w0 + 10.0, 15.6, vec2(1, 0), vec2(0, 1), 3.2, 4, 0.34, #{ seed: 5, hook: 0.45, spread: 1.6 });
let grip = hand.shape.copy().intersect(halls::showing(v, zb, #{ f: 1, p: w0 }, w0 + 10, 14, w0 + 17, 21));
st.canvas.keep_bare(grip);
// and, once that's been seen, in doors all through the dark: the light
// caught, twice, close together, the further from the light the oftener
let shine = new_path();
for (d, k) in city.doors {
	let pl = if d[0] == "y" { #{ f: 1, p: d[1] - 1 } } else { #{ f: 2, p: d[1] - 1 } };
	let mid = halls::iso(v, halls::on(pl, d[2] + 1.0, d[3] + d[5] * 0.5));
	let r = (mid - vec2(600, 640)).length();
	if r < 300.0 || mid.x < 100 || mid.x > 1100 || mid.y < 120 || mid.y > 1140 || d[5] < 3 { continue; }
	if chance::of(4203, k, 1) > 0.08 + 0.3 * halls::ramp(r, 300.0, 520.0) { continue; }
	let c = d[2] + 1.0 + 0.3 * chance::either_way(4203, k, 2);
	let h = d[3] + d[5] * (0.55 + 0.2 * chance::of(4203, k, 3));
	let pair = halls::visible_points(v, zb, [halls::on(pl, c - 0.22, h), halls::on(pl, c + 0.22, h)], 0.1);
	if pair.len() < 2 { continue; }
	for q in pair { shine.append(new_circle(q, 0.75)); }
}
let pc = new_canvas();
pc.add(st.canvas);
// the colour: the dark gone to indigo, the light gold where it falls
for li in 0..lights.len() {
	let g = if li == lights.len() - 1 { halls::gold() } else { halls::sun() };
	pc.add(halls::glaze(st.lit[li][1], g, 0.06, #{}));
	pc.add(halls::glaze(st.lit[li][0], g, 0.12, #{}));
	pc.add(halls::glaze(st.beam[li][1], halls::sun(), 0.06, #{}));
	pc.add(halls::glaze(st.beam[li][0], halls::sun(), 0.12, #{}));
}
for (f, k) in falls {
	let land = f[0];
	let s = halls::stream(v, zb, land + vec3(0, 0, 110), land + vec3(0, 0, f[3] - 0.4), #{ seed: 20 + k, w: f[1], strands: if k == 0 { 17 } else { 11 } });
	pc.add(halls::tint(s.cover, #{ strength: 0.3 }));
	pc.add(s.canvas, #{ covers: s.cover });
	let h = halls::cone(v, zb, land, f[2], f[3], #{ seed: 30 + k });
	pc.add(halls::tint(h.cover, #{ strength: 0.22 }));
	pc.add(h.canvas, #{ covers: h.cover });
}
pc.add(halls::motes(v, zb, lights[0], 500, 5), halls::sand_pen("Ink Pen", 0.45, 0.6, 0.85, "constant", #{ warp: 0.0 }));
pc.add(halls::pale(grip, halls::pallid(), hand.knuckles, #{ each: hand.each.copy().intersect(grip), rim: halls::pallid_edge() }));
pc.add(shine, inks::fill("#b9ae7c", 0.9));
let eyes = new_path();
for q in [vec3(w0 - 1, w0 + 8.4, 17.2), vec3(w0 - 1, w0 + 9.1, 17.2)] { eyes.append(new_circle(halls::iso(v, q), 0.9)); }
pc.add(eyes, inks::fill("#d8d2a6", 1.0));
let frame = new_rectangle(vec2(600, 630), 1050, 1080);
pc.keep_bare(new_rectangle(vec2(600, 800), 1400, 1800).append(frame));
pc.add(halls::border(frame));
let leaf = halls::leaf("city", 4202, #{ fox_box: [40, 1180, 1160, 1560] });
leaves::place(leaf, pc, 12);
halls::jot(leaf, "The first hall is not a hall. It is a city, and it goes on past the light every way, terrace under terrace, and every wall of it is doors.", vec2(84, 1206), 1030, #{ size: 28, turn: -0.003 });
halls::jot(leaf, "I counted three hundred doors and stopped. None of them is shut. The sand comes down into the well in the middle and the stair goes down the well to meet it. I slept at its foot, in the light.", vec2(76, 1306), 1050, #{ size: 27, turn: 0.003 });
halls::jot(leaf, "There is a door in the wall of the well that no stair comes to. In the morning there was sand on the stone under it, fresh, as if something had leaned out.", vec2(300, 1442), 820, #{ size: 27, ink: halls::rust(), turn: -0.008 });
journal_entry.add(halls::bind(leaf, content("black_halls_third_draft"), #{}));

// ==== slept ====

seed(4231);

// Where I slept, the first night, at the foot of the stair in the well:
// drawn from above in the morning, as I found it: the sand round me
// smooth, in a ring, where something long had lain round me all night,
// close, its head by mine and a hand at my feet; and its tracks going off
// beside mine, hands where they begin.

// A print in the sand on the way down: a hand at t = 0, going over to a
// boot by t = 1; at `at`, pointing along `dir`, a left or a right one:
// #{ hollow (closed), lines (the tread) }.
fn slept_print(at, dir, t, right) {
	let side = vec2(-dir.y, dir.x) * (if right { 1.0 } else { -1.0 });
	let u = |x, y| at + dir * x + side * y;
	let parts = [];
	// the sole: a palm, round, going over to the ball of a boot, broad at
	// the toe; and a heel coming apart from it
	let pts = [];
	for j in 0..28 {
		let a = j * 6.2831853 / 28.0;
		let palm = vec2(a.cos() * 22.0, a.sin() * 19.0);
		let ball = vec2(14.0 + a.cos() * 26.0, a.sin() * (15.0 + 3.0 * a.cos()));
		let q = palm * (1.0 - t) + ball * t;
		pts.push(u.call(q.x, q.y));
	}
	parts.push(shapes::closed(pts));
	if t > 0.35 {
		let k = min(1.0, (t - 0.35) / 0.45);
		let hc = -18.0 - 14.0 * k;
		let hpts = [];
		for j in 0..20 { let a = j * 6.2831853 / 20.0; hpts.push(u.call(hc + a.cos() * (8.0 + 6.0 * k), a.sin() * (9.0 + 4.0 * k))); }
		parts.push(shapes::closed(hpts));
	}
	// the fingers, long, shortening to nothing as it learns to be me
	if t < 0.8 {
		let fl = 1.0 - t / 0.8;
		for f in 0..5 {
			let lean = (f - 2.0) * 0.16;
			let fd = dir.rotated(lean * (if right { 1.0 } else { -1.0 }));
			let base = u.call(16.0, (f - 2.0) * 8.5);
			let len = (58.0 + 22.0 * (1.0 - ((f - 2.0) / 2.0).abs())) * fl;
			if len < 6.0 { continue; }
			let sp = [];
			let ws = [];
			for k in 0..=8 { let q = k / 8.0; sp.push(base + fd * (len * q)); ws.push(8.5 * (1.0 - 0.5 * q) * (1.0 + 0.3 * ((q * 4.0 * 3.14159).sin()).abs())); }
			parts.push(new_tube(sp, ws, #{ caps: "round" }));
		}
	}
	let hollow = new_path();
	for p in parts { hollow.append(p); }
	hollow = hollow.union(new_path(), #{ fill_rule: "nonzero" });
	let lines = new_path();
	if t > 0.7 {
		for r in 0..4 { let x = 2.0 + 9.0 * r; lines.append(new_line(u.call(x, 12.0), u.call(x + 3.0, -12.0))); }
		lines.append(new_line(u.call(-26.0, 8.0), u.call(-24.0, -8.0)));
	}
	#{ hollow: hollow, lines: lines }
}

// A hand laid flat in the sand, pressed in: from `root`, the fingers out
// along `dir`; long, every joint swollen. A closed shape.
fn slept_hand(root, dir) {
	let tang = vec2(-dir.y, dir.x);
	let parts = [new_ellipse(root, 34.0, 30.0).rotate_around(root, dir.angle())];
	for f in 0..5 {
		let lean = (f - 2.0) * 0.12;
		let fd = dir.rotated(lean);
		let b = root + dir * 22.0 + tang * ((f - 2.0) * 13.0);
		let len = 96.0 + 34.0 * (1.0 - ((f - 2.0) / 2.0).abs());
		let sp = [];
		let ws = [];
		for k in 0..=16 {
			let q = k / 16.0;
			sp.push(b + fd * (len * q) + tang * (5.0 * q * q * (f - 2.0)));
			ws.push(12.0 * (1.0 - 0.5 * q) * (1.0 + 0.35 * max(0.0, ((q * 4.0 * 3.14159).cos())) * (if q > 0.1 { 1.0 } else { 0.0 })));
		}
		parts.push(new_tube(sp, ws, #{ caps: "round" }));
	}
	let out = new_path();
	for p in parts { out.append(p); }
	out.union(new_path(), #{ fill_rule: "nonzero" })
}

let leaf = halls::leaf("slept", 4232, #{ grit: 1.2 });
let C = vec2(570, 560);
let fig = new_canvas();
let umber = "#3e2714";
let ink = halls::ink();
// how far the drawing goes: where the light gives out
let edge = [];
for j in 0..48 {
	let a = j * 6.2831853 / 48.0;
	let r = 1.0 + 0.07 * (a * 3.0 + 1.0).sin() + 0.04 * chance::either_way(4231, j, 1);
	edge.push(vec2(600, 690) + vec2(a.cos() * 500.0, a.sin() * 580.0) * r);
}
let blob = shapes::closed(shapes::curve(edge, 4));
// the ring: a body's length laid round, from its tail to its head, the
// head turned in to lie by mine
let spine = [];
let widths = [];
let th_end = -2.91;
for j in 0..=90 {
	let s = j / 90.0;
	let th = th_end - 5.75 * (1.0 - s);
	let r0 = 300.0 + 18.0 * (2.0 * th).sin();
	let k = if s < 0.78 { 0.0 } else { (s - 0.78) / 0.22 };
	let k2 = k * k * (3.0 - 2.0 * k);
	let r = r0 * (1.0 - k2) + 175.0 * k2;
	spine.push(C + vec2(th.cos(), th.sin()) * r);
	widths.push(34.0 + 96.0 * (s ** 0.5) - 26.0 * k2);
}
let band = new_tube(spine, widths, #{ caps: "round" });
// its head, at the end of it: a hollow longer than a face
let head_at = spine[90];
band.append(new_ellipse(head_at + (spine[90] - spine[86]).normalized() * 22.0, 54.0, 36.0).rotate_around(head_at, (spine[90] - spine[86]).angle()));
band = band.union(new_path(), #{ fill_rule: "nonzero" });
// where I lay, and my things
let H = C + vec2(-100, -88);
let F = C + vec2(108, 92);
let ax = (F - H).normalized();
let px = vec2(-ax.y, ax.x);
let bed = new_tube([H, (H + F) / 2.0, F], [92.0, 100.0, 86.0], #{ caps: "round" }).union(new_path(), #{ fill_rule: "nonzero" });
let pack_at = H + ax * 6.0;
let pack = new_rectangle(pack_at, 70.0, 52.0).rotate_around(pack_at, ax.angle() + 1.5708);
let lamp_at = H - px * 90.0 - ax * 20.0;
let book_at = H - px * 110.0 + ax * 96.0;
let skin_at = F - px * 100.0;
// its hands: two laid out from it, and one laid in, at my feet
let hand_at = |s, out| {
	let i = (s * 90.0).to_int();
	let p = spine[i];
	let n = (p - C).normalized() * (if out { 1.0 } else { -1.0 });
	#{ root: p + n * (widths[i] * 0.5 + 18.0), dir: n }
};
let inward = hand_at.call(0.6, false);
let hands = new_path();
for hd in [hand_at.call(0.22, true), hand_at.call(0.84, true), inward] { hands.append(slept_hand(hd.root, hd.dir)); }
hands = hands.union(new_path(), #{ fill_rule: "nonzero" });
// the tracks: mine from my feet, out over the ring and down; its from
// the ring, beside them: hands, then less, then boots, mine
let dir = vec2(0.12, 1.0).normalized();
let side = vec2(-dir.y, dir.x);
let mine = [];
let its = [];
for k in 0..7 {
	let f = k / 6.0;
	let a = vec2(700 + 62.0 * f, 800 + 430.0 * f);
	mine.push(slept_print(a + side * (if k % 2 == 0 { 20.0 } else { -20.0 }), dir, 1.0, k % 2 == 0));
}
for k in 0..6 {
	let f = k / 5.0;
	let b = vec2(520 + 54.0 * f, 900 + 360.0 * f);
	let t = min(1.0, max(0.0, f * 1.15 - 0.05));
	its.push(slept_print(b + side * (if k % 2 == 0 { 22.0 } else { -22.0 }), dir, t, k % 2 == 1));
}
let prints = new_path();
let treads = new_path();
for p in mine + its { prints.append(p.hollow); treads.append(p.lines); }
prints = prints.union(new_path(), #{ fill_rule: "nonzero" });
// what's pressed in, all of it, that the ripples stop at
let pressed = band.copy();
pressed.append(bed);
pressed.append(hands);
pressed.append(prints);
pressed = pressed.union(new_path(), #{ fill_rule: "nonzero" });
// the colour: the sand, and the light falling on it from the top of the
// well, the dark round it
fig.add(halls::glaze(blob, "#c9a46a", 0.14, #{ gap: 18.0 }));
fig.add(halls::glow(C + vec2(30, 60), 330.0, "#e3b24c", 0.2));
// the ripples the wind left, all one way, broken
let rip = new_path();
let dirw = vec2(0.94, 0.34);
let nrm = vec2(-dirw.y, dirw.x);
for r in -40..40 {
	let pts = [];
	for j in 0..120 {
		let t = -700.0 + j * 12.0;
		let o = r * 19.0 + 4.0 * (t * 0.02 + r * 0.7).sin() + 2.0 * (t * 0.07 + r).sin();
		let q = vec2(600, 690) + dirw * t + nrm * o;
		let brk = chance::of(4231, (r + 50) * 200 + j, 3) < 0.035;
		if brk || !blob.contains(q) { if pts.len() > 1 { rip.append(new_polyline(pts)); } pts = []; } else { pts.push(q); }
	}
	if pts.len() > 1 { rip.append(new_polyline(pts)); }
}
rip = rip.erase_inside(pressed.copy().offset(5.0, #{}), #{});
fig.add(rip, halls::sand_pen("Ink Pen", 0.9, 0.25, 0.7, "taper", #{ ink: "rgba(92, 64, 32, 0.7)", warp: 1.5 }));
// the dark at the edge of the light, inside it
fig.add(blob.copy().offset(-30.0, #{}), new_style(new_brush_style(halls::indigo(), "Airbrush", 56.0, #{ min_pressure: 0.2, max_pressure: 0.24, pressure_profile: "constant" }), new_handwriting_style()));
fig.add(blob.copy().offset(-8.0, #{}), new_style(new_brush_style(halls::deep(), "Airbrush", 26.0, #{ min_pressure: 0.3, max_pressure: 0.34, pressure_profile: "constant" }), new_handwriting_style()));
// what's pressed in: its edges, the shadow down the side the light's on
let hollows = new_canvas();
let shade = |region, d| region.copy().subtract(region.translated(vec2(d, d)));
hollows.add(halls::ruled(shade.call(band, 12.0), 3.0, 0.9), halls::hatch_pen(umber, 0.8));
hollows.add(halls::ruled(shade.call(bed, 12.0), 3.0, 0.9), halls::hatch_pen(umber, 0.8));
hollows.add(halls::ruled(shade.call(hands, 3.5), 2.6, 0.9), halls::hatch_pen(umber, 0.55));
hollows.add(halls::ruled(shade.call(prints, 4.0), 2.6, 0.9), halls::hatch_pen(umber, 0.55));
// the blanket's folds, where I lay
let folds = new_path();
for k in 0..5 {
	let t = 0.18 + 0.16 * k;
	let mid = H + (F - H) * t;
	let a = mid + px * (32.0 - 6.0 * (k % 2)) - ax * 6.0;
	let b = mid - px * (30.0 - 5.0 * (k % 3)) + ax * 8.0;
	folds.append(new_curve([a, (a + b) / 2.0 + ax * (10.0 + 4.0 * k % 3), b]));
}
hollows.add(folds, inks::fine(umber, 0.9));
hollows.add(band, inks::contour(umber, 0.8));
hollows.add(bed, inks::contour(umber, 0.8));
hollows.add(hands, inks::detail(umber, 0.8));
hollows.add(prints, inks::detail(umber, 0.85));
hollows.add(treads, inks::fine(umber, 0.9));
fig.add(hollows);
// my things, in ink
let things = new_canvas();
things.add(pack, inks::contour(ink, 0.9));
things.add(new_line(pack_at - px * 26.0, pack_at + px * 26.0), inks::detail(ink, 0.9));
things.add(new_circle(lamp_at, 15.0), inks::contour(ink, 0.9));
things.add(new_circle(lamp_at, 6.0), inks::detail(ink, 0.8));
things.add(new_arc(lamp_at, 22.0, 3.6, 5.8), inks::detail(ink, 0.8));
for k in [-1.0, 1.0] {
	let pg = new_rectangle(book_at + vec2(22.0 * k, 0).rotated(0.4), 42.0, 58.0).rotate_around(book_at + vec2(22.0 * k, 0).rotated(0.4), 0.4);
	things.add(pg, inks::contour(ink, 0.8));
	for r in 0..5 { let y = -18.0 + 9.0 * r; things.add(new_line(book_at + vec2(22.0 * k - 14.0, y).rotated(0.4), book_at + vec2(22.0 * k + 14.0, y).rotated(0.4)), inks::fine(ink, 0.7)); }
}
things.add(new_ellipse(skin_at, 34.0, 20.0).rotate_around(skin_at, 0.9), inks::contour(ink, 0.9));
things.add(new_line(skin_at + vec2(0.9.cos(), 0.9.sin()) * 34.0, skin_at + vec2(0.9.cos(), 0.9.sin()) * 48.0), inks::detail(ink, 1.0));
fig.add(things);
// what I wrote on it, and what's leading to what
let labels = new_canvas();
let label = |text, at, to| {
	labels.add(leaves::centred(text, at, leaves::figures_hand(17.0, ink)));
	if to != () {
		let from = at + (to - at).normalized() * 28.0 + vec2(0, 4);
		labels.add(new_line(from, to), inks::fine(ink, 0.9));
	}
};
label.call("SMOOTH: IT LAY HERE, ROUND ME", vec2(860, 205), spine[40]);
label.call("ITS HEAD, BY MINE", vec2(210, 430), head_at + vec2(-30, -4));
label.call("ITS HAND, AT MY FEET", vec2(960, 760), inward.root + inward.dir * 70.0);
label.call("LAMP. I DID NOT PUT IT OUT", vec2(470, 350), lamp_at + vec2(-4, -14));
label.call("THE BOOK, OPEN. I LEFT IT SHUT", vec2(700, 400), book_at + vec2(10, -20));
label.call("MINE", vec2(890, 1080), mine[3].hollow.bounds().center + vec2(30, 0));
label.call("ITS", vec2(360, 1020), its[1].hollow.bounds().center - vec2(34, 0));
label.call("HANDS", vec2(400, 920), ());
label.call("THEN MINE", vec2(520, 1330), ());
fig.add(labels);
// and by its head, in its red
let warm = write_line("warm", vec2(0, 0), leaves::note_hand(26.0, halls::rust()));
let wb = warm.bounds();
fig.add(warm.translate_by(head_at + vec2(-30, 64) - wb.center));
leaves::place(leaf, fig, 10);
let words = write_line("WHERE I SLEPT", vec2(0, 0), leaves::title_hand(38.0, ink));
let tb = words.bounds();
leaf.figures.add(words.translate_by(vec2(600, 66) - tb.center));
leaves::clear(leaf, new_rectangle(vec2(600, 66), tb.max.x - tb.min.x + 40, tb.max.y - tb.min.y + 24), 6);
halls::jot(leaf, "I woke at the foot of the stair, in the light, and the sand round me was smooth, in a ring, as if something long had lain round me all night, close, as a dog lies round a fire.", vec2(84, 1350), 1030, #{ size: 27, turn: -0.003 });
halls::jot(leaf, "Its tracks go down the stair beside mine. Where they begin, they are hands.", vec2(170, 1492), 900, #{ size: 27, turn: 0.004 });
journal_entry.add(halls::bind(leaf, content("black_halls_third_draft"), #{}));

// ==== well ====

seed(4251);

// The second hall: a stairwell, cut open, going down. Its stair goes
// round its four walls a flight to a wall, a door at every turn, the
// sand coming down the middle; the light from the top gives out a few
// turns down, and the stair goes on.
fn well_world(sides) {
	let m = #{ course: 2, stretch: 5, paving: 3 };
	let hgt = sides * 8 + 4;
	// the two far walls; the near two cut away, the stair left standing
	let w = [halls::cube(0, 0, 0, 3, 23, hgt, m), halls::cube(3, 0, 0, 20, 3, hgt, m)];
	let wm = m + #{ wide: 3, thick: 2, deep: 2 };
	let corners = [[3, 3], [20, 3], [20, 20], [3, 20]];
	let z = hgt;
	for k in 0..sides {
		let c = corners[k % 4];
		w.push(halls::cube(c[0], c[1], z - 2, 3, 3, 2, wm));
		let f = z - 8;
		w += if k % 4 == 0 { halls::flight([20, 3, f], [0, 0, 1], [-1, 0, 0], [0, 1, 0], 7, wm) }
			else if k % 4 == 1 { halls::flight([20, 20, f], [0, 0, 1], [0, -1, 0], [1, 0, 0], 7, wm) }
			else if k % 4 == 2 { halls::flight([6, 20, f], [0, 0, 1], [1, 0, 0], [0, 1, 0], 7, wm) }
			else { halls::flight([3, 6, f], [0, 0, 1], [0, 1, 0], [1, 0, 0], 7, wm) };
		// a door off every landing on the far walls
		if k % 4 == 0 { w = halls::door(w, 3, 1, z, "x", 3, 5, 2); w = halls::door(w, 1, 3, z, "y", 3, 5, 2); }
		if k % 4 == 1 { w = halls::door(w, 20, 1, z, "x", 3, 5, 2); }
		if k % 4 == 3 { w = halls::door(w, 1, 20, z, "y", 3, 5, 2); }
		z -= 8;
	}
	w
}

const WELL_SIDES = 10;
let v = halls::view(vec2(600, 1000), 10.5);
let world = well_world(WELL_SIDES);
let zb = halls::build(world, #{});
let top = WELL_SIDES * 8 + 4;
let lights = [halls::shaft(vec3(11.5, 11.5, top + 40), 5.0, #{ floor: 0.0, power: 1.0, haze: 0.6, glow: 0.35, through: true }), halls::lamp(vec3(11.5, 11.5, top + 6), 40.0, #{ power: 0.8 })];
let st = halls::stone(v, zb, #{ lights: lights, unlit: [0.8, 0.86, 0.94], joint_black: 0.8, gloom: [600.0, 0.0, 500.0, 1250.0, 0.9], ink: halls::dark_ink_down(120.0, 1240.0), sand_ink: "#4a3018" });
// below, as far below as the light goes: round the edge of a door
let hand = halls::fingers(v, #{ f: 1, p: 3 }, 20.0, 30.4, vec2(-1, 0), vec2(0, 1), 4.0, 4, 0.3, #{ seed: 9, hook: 0.5, spread: 2.4 });
let grip = hand.shape.copy().intersect(halls::showing(v, zb, #{ f: 1, p: 3 }, 15, 27, 20, 34));
st.canvas.keep_bare(grip);
let pc = new_canvas();
pc.add(st.canvas);
// the colour: the dark gone to indigo, the light gold where it falls
for li in 0..lights.len() {
	let g = if li == 1 { halls::gold() } else { halls::sun() };
	pc.add(halls::glaze(st.lit[li][1], g, 0.06, #{}));
	pc.add(halls::glaze(st.lit[li][0], g, 0.12, #{}));
	pc.add(halls::glaze(st.beam[li][1], halls::sun(), 0.06, #{}));
	pc.add(halls::glaze(st.beam[li][0], halls::sun(), 0.12, #{}));
}
let s = halls::stream(v, zb, vec3(11.5, 11.5, top + 1.0), vec3(11.5, 11.5, -8.0), #{ seed: 70, w: 0.9, strands: 13, spread: 0.5 });
pc.add(halls::tint(s.cover, #{ strength: 0.3 }));
pc.add(s.canvas, #{ covers: s.cover });
pc.add(halls::pale(grip, halls::pallid(), hand.knuckles, #{ each: hand.each.copy().intersect(grip), rim: halls::pallid_edge() }));
let leaf = halls::leaf("well", 4252, #{ fox_box: [40, 1250, 1160, 1560] });
leaves::place(leaf, pc, 14);
halls::jot(leaf, "The second hall is a stair: round its walls, a flight to a wall and a door at every turn, and down. I have been going down it for two days.", vec2(80, 1290), 1040, #{ size: 27, turn: -0.003 });
halls::jot(leaf, "I have stopped opening the doors. Behind every one of them is the stair, going down.", vec2(90, 1392), 1010, #{ size: 27, turn: 0.004 });
halls::jot(leaf, "Something is on the stair below me, as far below as the light goes. When I stop, it stops.", vec2(320, 1466), 800, #{ size: 27, ink: halls::rust(), turn: -0.008 });
journal_entry.add(halls::bind(leaf, content("black_halls_third_draft"), #{}));

// ==== downs ====

seed(4301);

const DOWNS_N = 48;

// One down's hall: what stands on the floor at z = 0, all of it lower
// than it is far from the two walls, so the hall turned onto either wall
// never meets it.
fn downs_world() {
	let w = [];
	let mason = #{ course: 2, stretch: 5, paving: 5 };
	// the dais, and steps up to it
	w.push(halls::cube(22, 22, 0, 18, 18, 3, mason));
	w += halls::flight([43, 25, 0], [0, 0, 1], [-1, 0, 0], [0, 1, 0], 3, mason + #{ wide: 12 });
	w += halls::flight([25, 43, 0], [0, 0, 1], [0, -1, 0], [1, 0, 0], 3, mason + #{ wide: 12 });
	// the black door standing on it
	w.push(halls::cube(28, 33, 3, 2, 2, 13, mason));
	w.push(halls::cube(35, 33, 3, 2, 2, 13, mason));
	w.push(halls::cube(27, 33, 16, 11, 2, 2, mason));
	w.push(halls::cube(30, 33, 3, 5, 1, 13, #{ mat: "void" }));
	// an arcade along the dais's back
	for k in 0..4 { w.push(halls::cube(23, 24 + k * 4, 3, 2, 2, 7, mason)); }
	w.push(halls::cube(23, 24, 10, 2, 14, 2, mason));
	// the long stair up to the knot
	w += halls::flight([12, 40, 0], [0, 0, 1], [0, -1, 0], [1, 0, 0], 20, mason + #{ wide: 4 });
	// a house with doors, at the far edge, and a stair to its roof
	let house = [halls::cube(34, 6, 0, 11, 8, 7, mason)];
	house = halls::door(house, 36, 12, 0, "x", 3, 3, 2);
	house = halls::door(house, 41, 12, 0, "x", 3, 3, 2);
	house = halls::door(house, 43, 8, 0, "y", 3, 3, 2);
	w += house;
	w += halls::flight([27, 8, 0], [0, 0, 1], [1, 0, 0], [0, 1, 0], 7, mason + #{ wide: 3 });
	// a tower at the near corner, its door up where no floor reaches
	let tower = [halls::cube(40, 40, 0, 5, 5, 22, mason)];
	tower = halls::door(tower, 44, 41, 15, "y", 3, 4, 2);
	tower = halls::door(tower, 41, 44, 3, "x", 3, 4, 2);
	w += tower;
	// a low wall along the near edge, doors through it
	let rim = [halls::cube(6, 44, 0, 14, 2, 5, mason)];
	rim = halls::door(rim, 9, 44, 0, "x", 3, 3, 2);
	rim = halls::door(rim, 14, 44, 0, "x", 3, 3, 2);
	w += rim;
	w
}

// What's cut into each floor, below where the other halls can reach: a
// court sunk in it, sand lying in the bottom, and a stair down.
fn downs_floor() {
	let f = [halls::cube(0, 0, -4, 48, 48, 4, #{ paving: 6, course: 2, stretch: 6 })];
	f = halls::carve(f, halls::cube(6, 24, -3, 9, 10, 3));
	f.push(halls::cube(6, 24, -3, 9, 10, 1, #{ mat: "sand" }));
	f += halls::flight([6, 24, -2], [0, 0, 1], [1, 0, 0], [0, 1, 0], 2, #{ wide: 3, paving: 6 });
	f
}

let N = DOWNS_N;
let v = halls::view(vec2(600, 870), 10.0);
let one = downs_floor() + downs_world();
let two = halls::turned(one);
let three = halls::turned(two);
let world = one + two + three;
// the knot where the three stairs meet, a door in each face
let knot = [halls::cube(12, 12, 12, 8, 8, 8, #{ course: 2, stretch: 4, paving: 4 })];
let kd = halls::doorway(18, 14, 12, "y", 4, 2, 3, 1);
let kv = halls::every(halls::doorway(18, 14, 12, "y", 4, 1, 3, 1), #{ mat: "void" });
knot = halls::carve_all(knot, kd);
knot = halls::carve_all(knot, halls::turned(kd));
knot = halls::carve_all(knot, halls::turned(halls::turned(kd)));
world += knot + kv + halls::turned(kv) + halls::turned(halls::turned(kv));
// the holes the sand comes in by, each in a wall that's another's floor
let hole = vec3(-0.5, 26.5, 45.5);
let land = vec3(10.5, 26.5, -2.0);
let holes = [halls::cube(-4, 25, 44, 4, 3, 3)];
world = halls::carve_all(world, holes + halls::turned(holes) + halls::turned(halls::turned(holes)));
let backs = [halls::cube(-4, 25, 44, 1, 3, 3, #{ mat: "void" })];
world += backs + halls::turned(backs) + halls::turned(halls::turned(backs));
let zb = halls::build(world, #{});
let lights = [halls::lamp(vec3(24, 24, 24), 58.0, #{ power: 1.5 })];
let falls = [];
for (d, k) in ["z", "x", "y"] {
	let top = hole;
	let bot = land;
	for i in 0..k { top = halls::turned_point(top); bot = halls::turned_point(bot); }
	falls.push([d, top, bot]);
	lights.push(halls::shaft(bot - halls::fall(d).g * 46.0, 3.2, #{ floor: if d == "z" { bot.z } else if d == "x" { bot.x } else { bot.y }, down: d, power: 1.0, haze: 1.6 }));
}
let st = halls::stone(v, zb, #{ lights: lights, lit: [0.03, 0.03, 0.03], unlit: [0.9, 0.9, 0.9], ink: halls::dark_ink(halls::iso(v, vec3(24, 24, 24)), 560.0), sand_ink: "#4a3018" });
// what watches: fingers round the corner of the tower, high up, from
// behind it; and in the dark of its high door, the light caught twice
let hand = halls::fingers(v, #{ f: 1, p: 45 }, 40.0, 13.4, vec2(1, 0), vec2(0, 1), 3.4, 4, 0.36, #{ seed: 3, hook: 0.4, spread: 1.7 });
let grip = hand.shape.copy().intersect(halls::showing(v, zb, #{ f: 1, p: 45 }, 40.0, 0.0, 45.0, 22.0));
st.canvas.keep_bare(grip);
let glints = [halls::iso(v, vec3(44, 42.2, 17.6)), halls::iso(v, vec3(44, 42.9, 17.6))];
let pc = new_canvas();
pc.add(st.canvas);
// the colour: the dark gone to indigo, the light gold where it falls
for li in 0..lights.len() {
	let g = if li == 0 { halls::gold() } else { halls::sun() };
	pc.add(halls::glaze(st.lit[li][1], g, 0.06, #{}));
	pc.add(halls::glaze(st.lit[li][0], g, 0.12, #{}));
	pc.add(halls::glaze(st.beam[li][1], halls::sun(), 0.06, #{}));
	pc.add(halls::glaze(st.beam[li][0], halls::sun(), 0.12, #{}));
}
pc.add(halls::pale(grip, halls::pallid(), hand.knuckles, #{ each: hand.each.copy().intersect(grip), rim: halls::pallid_edge() }));
let eyes = new_path();
for q in glints { eyes.append(new_circle(q, 0.9)); }
pc.add(eyes, inks::fill("#d8d2a6", 1.0));
for fl in falls {
	let d = fl[0];
	let heap = halls::cone(v, zb, fl[2], 3.4, 2.8, #{ seed: 4, down: d });
	let fall = halls::stream(v, zb, fl[1], fl[2] - halls::fall(d).g * 2.4, #{ seed: 7, down: d, w: 0.9, strands: 13, spread: 0.8 });
	pc.add(halls::tint(heap.cover, #{ strength: 0.25 }));
	pc.add(heap.canvas, #{ covers: heap.cover });
	pc.add(halls::tint(fall.cover, #{ strength: 0.3 }));
	pc.add(fall.canvas, #{ covers: fall.cover });
}
let leaf = halls::leaf("downs", 4302, #{ fox_box: [40, 1380, 1160, 1560] });
leaves::place(leaf, pc, 14);
// what I wrote here, written as I stood: one on each floor, each down
// its own way; and what was written on the third
halls::jot(leaf, "The third hall: three floors, and each of them the other two's wall. The sand comes down three ways at once.", vec2(80, 1408), 1040, #{ size: 28, turn: -0.003 });
halls::jot(leaf, "I walked up the wall to see. When I turned, the floor I had crossed stood up behind me, and my water ran out sideways.", vec2(560, 140), 380, #{ size: 25, turn: 2.0944 });
halls::jot(leaf, "The tower in the middle has a door at the top that nothing goes up to. I have learned not to look at doors like that.", vec2(1000, 520), 380, #{ size: 25, ink: halls::rust(), turn: 4.1888 });
journal_entry.add(halls::bind(leaf, content("black_halls_third_draft"), #{}));

// ==== map ====

seed(4401);

// The way: the three halls as I walked them, from above, on squared
// paper: the city's blocks with their doors and the well in the middle
// of it, the stairwell, the hall with three downs; the way I went,
// dotted, down out of the third hall and into the first; and another
// track beside mine, in red, that I didn't draw: round where I slept, on
// to a fourth hall off the paper; my words copied backwards; and where
// it says I am now.

fn map_rect(x0, y0, x1, y1) { shapes::closed([vec2(x0, y0), vec2(x1, y0), vec2(x1, y1), vec2(x0, y1)]) }
fn map_label(c, text, at, size) { c.add(leaves::centred(text, at, leaves::figures_hand(size, halls::ink()))) }
fn map_arrow(a, b, head) {
	let d = (b - a).normalized();
	let s = vec2(-d.y, d.x);
	new_path().append(new_line(a, b)).append(new_polyline([b - d * head + s * (head * 0.5), b, b - d * head - s * (head * 0.5)]))
}
// Walls `t` thick round the closed `room`, cut through where `gaps` are.
fn map_walls(room, t, gaps) {
	let w = room.copy().offset(t, #{ join: "miter" });
	w.subtract(room);
	for g in gaps { w.subtract(g); }
	w
}

let leaf = halls::leaf("map", 4402, #{ grit: 0.6 });
let map = new_canvas();
let ink = halls::ink();
let grid = new_path();
let gx = 120.0;
while gx <= 1080.0 { grid.append(new_line(vec2(gx, 150), vec2(gx, 1150))); gx += 40.0; }
let gy = 150.0;
while gy <= 1150.0 { grid.append(new_line(vec2(120, gy), vec2(1080, gy))); gy += 40.0; }
leaf.under.add(grid, inks::fine("rgba(72, 92, 140, 0.42)", 0.8));
leaves::clear(leaf, map_rect(120.0, 150.0, 1080.0, 1150.0), 8);

// I: the city, blocks every 60 with streets between, each with its
// doors; the well in the middle where four should be.
let blocks = new_path();
let notches = new_path();
for i in 0..8 {
	for j in 0..8 {
		if (i == 3 || i == 4) && (j == 3 || j == 4) { continue; }
		let k = i * 8 + j;
		if chance::of(4401, k, 1) < 0.08 { continue; }
		let x0 = 140.0 + 60.0 * i;
		let y0 = 190.0 + 60.0 * j;
		blocks.append(map_rect(x0, y0, x0 + 44.0, y0 + 44.0));
		for d in 0..(1 + (chance::of(4401, k, 2) * 3.0).to_int()) {
			let side = (chance::of(4401, k, 10 + d) * 4.0).to_int();
			let a = 8.0 + 22.0 * chance::of(4401, k, 20 + d);
			notches.append(if side == 0 { map_rect(x0 + a, y0 - 1.0, x0 + a + 7.0, y0 + 6.0) }
				else if side == 1 { map_rect(x0 + 38.0, y0 + a, x0 + 45.0, y0 + a + 7.0) }
				else if side == 2 { map_rect(x0 + a, y0 + 38.0, x0 + a + 7.0, y0 + 45.0) }
				else { map_rect(x0 - 1.0, y0 + a, x0 + 6.0, y0 + a + 7.0) });
		}
	}
}
blocks.subtract(notches.union(new_path(), #{ fill_rule: "nonzero" }));
let city = map_rect(130.0, 180.0, 614.0, 664.0);
let solid = blocks.copy();
solid.append(map_walls(city, 12.0, [map_rect(184.0, 160.0, 200.0, 200.0), map_rect(600.0, 294.0, 640.0, 310.0), map_rect(100.0, 534.0, 140.0, 550.0)]));
// II: the stairwell, a door in from the city and one on down
let two = map_rect(720.0, 200.0, 1040.0, 520.0);
solid.append(map_walls(two, 12.0, [map_rect(700.0, 294.0, 740.0, 310.0), map_rect(872.0, 500.0, 888.0, 540.0)]));
// the passages between, walled
solid.append(map_walls(map_rect(614.0, 294.0, 720.0, 310.0), 8.0, [map_rect(600.0, 290.0, 626.0, 314.0), map_rect(708.0, 290.0, 734.0, 314.0)]));
solid.append(map_walls(map_rect(872.0, 520.0, 888.0, 672.0), 8.0, [map_rect(868.0, 508.0, 892.0, 532.0), map_rect(868.0, 660.0, 892.0, 690.0)]));
solid.append(map_walls(map_rect(170.0, 902.0, 746.0, 918.0), 8.0, [map_rect(162.0, 898.0, 178.0, 922.0), map_rect(735.0, 898.0, 760.0, 922.0)]));
solid.append(map_walls(map_rect(162.0, 542.0, 178.0, 918.0), 8.0, [map_rect(158.0, 530.0, 182.0, 560.0), map_rect(158.0, 898.0, 182.0, 922.0)]));
solid.append(map_walls(map_rect(130.0, 534.0, 170.0, 550.0), 8.0, [map_rect(120.0, 530.0, 142.0, 554.0), map_rect(160.0, 530.0, 182.0, 554.0)]));
solid = solid.union(new_path(), #{ fill_rule: "nonzero" });
map.add(solid.hatch(2.6, #{ angle: 0.785, fill_rule: "nonzero" }), inks::fine(ink, 1.0));
map.add(solid, inks::detail(ink, 1.1));
// the well, its stair round it going down
let well = map_rect(338.0, 388.0, 406.0, 456.0);
map.add(inks::solid(well.copy(), 2.4), inks::fill(halls::indigo(), 2.4));
let treads = new_path();
for k in 0..9 {
	let t = 322.0 + 12.0 * k;
	treads.append(new_line(vec2(t, 372), vec2(t, 388))).append(new_line(vec2(t + 12.0, 456), vec2(t + 12.0, 472)));
	let u = 372.0 + 12.0 * k;
	treads.append(new_line(vec2(406, u), vec2(422, u))).append(new_line(vec2(322, u + 12.0), vec2(338, u + 12.0)));
}
map.add(treads, inks::fine(ink, 0.9));
map.add(map_rect(322.0, 372.0, 422.0, 472.0), inks::detail(ink, 1.0));
// the stairwell's stair, round and down
let well2 = map_rect(800.0, 280.0, 960.0, 440.0);
map.add(inks::solid(well2.copy(), 2.4), inks::fill(halls::indigo(), 2.4));
let treads2 = new_path();
for k in 0..16 {
	let t = 742.0 + 17.5 * k;
	if t > 1020.0 { break; }
	treads2.append(new_line(vec2(t, 212), vec2(t, 280))).append(new_line(vec2(t, 440), vec2(t, 508)));
	let u = 212.0 + 17.5 * k;
	treads2.append(new_line(vec2(960, u), vec2(1028, u))).append(new_line(vec2(732, u), vec2(800, u)));
}
treads2 = treads2.erase_inside(well2, #{});
map.add(treads2, inks::fine(ink, 0.9));
for a in [[vec2(770, 246), vec2(980, 246)], [vec2(994, 262), vec2(994, 470)], [vec2(980, 474), vec2(780, 474)], [vec2(766, 460), vec2(766, 270)]] {
	map.add(map_arrow(a[0], a[1], 12.0), inks::detail(ink, 1.1));
}
// III: the hall with three downs; it could only be drawn as it's seen
let c3 = vec2(880, 830);
let hex = [];
for k in 0..6 { let an = -1.5708 + k * 1.0472; hex.push(c3 + vec2(an.cos(), an.sin()) * 160.0); }
let hexp = shapes::closed(hex);
let band = hexp.copy().offset(12.0, #{ join: "miter" });
band.subtract(hexp);
band.subtract(map_rect(872.0, 640.0, 888.0, 690.0));
band.subtract(map_rect(700.0, 898.0, 760.0, 922.0));
map.add(band.hatch(2.6, #{ angle: 0.785 }), inks::fine(ink, 1.0));
map.add(band, inks::detail(ink, 1.1));
for k in [1, 3, 5] { map.add(new_line(c3, hex[k]), inks::detail(ink, 1.0)); }
for k in [0, 2, 4] {
	let an = -1.5708 + k * 1.0472 + 3.14159;
	map.add(map_arrow(c3 + vec2(an.cos(), an.sin()) * 18.0, c3 + vec2(an.cos(), an.sin()) * 92.0, 12.0), inks::detail(ink, 1.2));
	map_label(map, "DOWN", c3 + vec2(an.cos(), an.sin()) * 118.0, 15.0);
}
// what's written on it
map_label(map, "I", vec2(158, 205), 24.0);
map_label(map, "II", vec2(1006, 232), 24.0);
map_label(map, "III", vec2(880, 1018), 24.0);
map_label(map, "IN", vec2(232, 168), 16.0);
map_label(map, "SLEPT", vec2(372, 488), 12.0);
map_label(map, "DOWN", vec2(880, 362), 16.0);
map_label(map, "10 FLIGHTS? 40?", vec2(880, 545), 13.0);
map_label(map, "DOWN, 300 STEPS", vec2(460, 944), 15.0);
map_label(map, "AND INTO I", vec2(250, 572), 13.0);
map_label(map, "300 DOORS", vec2(372, 640), 14.0);

// the way I went, dotted
let route = new_polyline([
	vec2(192, 160), vec2(192, 302), vec2(312, 302), vec2(312, 362), vec2(372, 362), vec2(414, 362), vec2(414, 464), vec2(330, 464), vec2(330, 380), vec2(372, 380), vec2(372, 422),
	vec2(372, 362), vec2(432, 362), vec2(432, 302), vec2(614, 302), vec2(720, 302),
	vec2(752, 302), vec2(752, 228), vec2(1012, 228), vec2(1012, 492), vec2(748, 492), vec2(748, 262), vec2(780, 262), vec2(980, 262), vec2(980, 458), vec2(880, 458),
	vec2(880, 520), vec2(880, 672), vec2(880, 830), vec2(800, 870), vec2(746, 910), vec2(170, 910), vec2(170, 542), vec2(252, 542), vec2(252, 602),
]);
let dots = new_path();
for p in route.points_along(330) { dots.append(new_circle(p.position, 1.7)); }
map.add(dots, inks::detail(ink, 1.4));
// and the other, a little way behind
let along = route.points_along(300);
let red = new_path();
for (p, k) in along {
	if k > 282 || k % 2 == 1 { continue; }
	let n = vec2(-p.angle.sin(), p.angle.cos());
	let a = p.position + n * 7.0;
	red.append(new_line(a, a + vec2(p.angle.cos(), p.angle.sin()) * 5.0));
}
map.add(red, inks::contour(halls::rust(), 1.8));
// the scale, which doesn't hold; and which way is down
let bar = new_path().append(new_line(vec2(200, 1090), vec2(480, 1090)));
for k in 0..=4 { bar.append(new_line(vec2(200 + 70 * k, 1082), vec2(200 + 70 * k, 1098))); }
map.add(bar, inks::detail(ink, 1.1));
map_label(map, "100 PACES", vec2(340, 1064), 14.0);
map.add(new_line(vec2(190, 1104), vec2(492, 1076)), inks::contour(ink, 1.4));
map_label(map, "NOT THE SAME TWICE", vec2(340, 1124), 12.0);
let rose = vec2(940, 1090);
for k in 0..4 {
	let an = k * 1.5708 - 1.5708;
	let d = vec2(an.cos(), an.sin());
	map.add(map_arrow(rose + d * 8.0, rose + d * 40.0, 10.0), inks::detail(ink, 1.1));
	map_label(map, "DOWN", rose + d * 60.0 + vec2(0, if k == 0 { -4 } else { 0 }), 12.0);
}
for f in [96, 170, 246, 279] {
	let at = along[f].position + vec2(14, -12);
	map.add(new_path().append(new_line(at + vec2(-7, -7), at + vec2(7, 7))).append(new_line(at + vec2(-7, 7), at + vec2(7, -7))), inks::contour(halls::rust(), 1.4));
}
// what it put on it: a ring round where I slept, coiled, as it lay
let red = halls::rust();
let coil = [];
for j in 0..=150 {
	let t = j / 150.0;
	let a = 1.2 + t * 6.2831853 * 1.7;
	coil.push(vec2(372, 492) + vec2(a.cos() * (34.0 + 22.0 * t), a.sin() * (15.0 + 13.0 * t)));
}
let ring = new_path();
let cp = new_polyline(coil).points_along(70);
for (q, k) in cp { if k % 2 == 0 && k + 1 < cp.len() { ring.append(new_line(q.position, cp[k + 1].position)); } }
map.add(ring, inks::contour(red, 1.6));
// my words, copied, backwards
let mirrored = |text, at, size| {
	let c = leaves::centred(text, vec2(0, 0), leaves::figures_hand(size, red));
	map.add(c.scale_by(vec2(-1, 1)).translate_by(at));
};
mirrored.call("SLEPT", vec2(372, 540), 12.0);
mirrored.call("DOWN, 300 STEPS", vec2(460, 968), 15.0);
mirrored.call("100 PACES", vec2(340, 1040), 14.0);
mirrored.call("I", vec2(186, 205), 24.0);
// a fourth hall, off the paper: a way out of the third I never found
let iv = new_path();
iv.append(new_line(vec2(1032, 820), vec2(1104, 816)));
iv.append(new_line(vec2(1032, 842), vec2(1106, 846)));
map.add(iv, inks::contour(red, 1.5));
map.add(map_arrow(vec2(1060, 831), vec2(1112, 831), 10.0), inks::detail(red, 1.2));
map.add(leaves::centred("IV", vec2(1066, 792), leaves::figures_hand(24.0, red)));
leaves::clear(leaf, new_rectangle(vec2(1095, 820), 70, 90), 4);
// and where I am, it says: here, by the edge of the page
let here = new_canvas();
here.add(leaves::centred("HERE", vec2(1004, 1508), leaves::figures_hand(22.0, red)));
here.add(map_arrow(vec2(1040, 1520), vec2(1150, 1568), 12.0), inks::contour(red, 1.4));
leaf.figures.add(here);
leaves::clear(leaf, new_rectangle(vec2(1060, 1530), 230, 90), 4);
// the dust off it, where it touched the paper
let prints = new_path();
for (q, k) in [[vec2(560, 236), 1.25], [vec2(606, 318), 1.4], [vec2(1120, 980), 2.9]] { prints.append(copybook_print(q[0], q[1], 92.0, 38.0, 4410 + k)); }
leaf.over.add(prints, halls::sand_pen("Ink Pen", 0.7, 0.3, 0.7, "taper", #{ ink: "rgba(105, 82, 55, 0.6)", warp: 0.3 }));
leaves::place(leaf, map, 6);
let words = write_line("THE WAY, AS I WALKED IT", vec2(0, 0), leaves::title_hand(38.0, ink));
let b = words.bounds();
leaf.figures.add(words.translate_by(vec2(600, 86) - b.center));
leaves::clear(leaf, new_rectangle(vec2(600, 86), b.max.x - b.min.x + 40, b.max.y - b.min.y + 24), 6);
halls::jot(leaf, "Drawn as I walked it. Every way out of the third hall goes down, and comes out in the first.", vec2(90, 1262), 1020, #{ size: 28, turn: -0.003 });
halls::jot(leaf, "The red is the other track. I did not draw it. It was in the book when I woke, and where I have crossed it, I heard it.", vec2(260, 1370), 840, #{ size: 28, ink: halls::rust(), turn: 0.006 });
journal_entry.add(halls::bind(leaf, content("black_halls_third_draft"), #{}));

// ==== hands ====

seed(4501);

// The page I woke with my hand on: a line drawn round my hand, as a child
// draws round one; and round it, laid over mine to see how we differ, a
// line round its own, that goes off the page. My joints counted, in its
// red.

// A hand laid flat, palm down, its wrist at `at`, turned `turn` from
// fingers-up, `k` page units to its millimetres: #{ shape (closed, all of
// it), palm, joints (for every digit, a line across each of its joints),
// tips }. o: fingers ([x, y, lean, length, width, crook] each: where it
// leaves the palm, in mm from the wrist, fingers-up being -y; how far it
// leans, to the left; how much its bends are bent), bones (the shares of
// a finger its bones take, from the palm out), bends (how much each bone
// turns from the last), thumb, thumb_bones, thumb_bends (the same for the
// thumb), knuckle (how much a joint swells), tip (how narrow a tip ends,
// of its width), palm (its outline's corners).
fn hands_hand(at, turn, k, o) {
	let place = |p| at + p.rotated(turn) * k;
	let digits = [];
	let joints = [];
	let tips = [];
	let all = o.fingers + [o.thumb];
	for (fd, i) in all {
		let thumb = i == all.len() - 1;
		let bones = if thumb { o.thumb_bones } else { o.bones };
		let bends = if thumb { o.thumb_bends } else { o.bends };
		let p = vec2(fd[0], fd[1]);
		let a = fd[2];
		let spine = [];
		let widths = [];
		let marks = [];
		let along = 0.0;
		let nb = bones.len();
		for (b, bi) in bones {
			a += bends[bi] * fd[5];
			let dir = vec2(-a.sin(), -a.cos());
			let len = b * fd[3];
			let steps = 14;
			for j in 0..steps {
				let f = j * 1.0 / steps;
				let to_end = len * (1.0 - f) / fd[4];
				let to_start = len * f / fd[4];
				let near = if bi == 0 { to_end } else if bi == nb - 1 { to_start } else { min(to_end, to_start) };
				let swell = o.knuckle * max(0.0, 1.0 - near * 2.2) - o.knuckle * 0.25 * (f * 3.14159).sin();
				let ff = (along + len * f) / fd[3];
				spine.push(place.call(p + dir * (len * f)));
				widths.push(fd[4] * (1.0 - (1.0 - o.tip) * (ff ** 1.6)) * (1.0 + swell) * k);
			}
			p = p + dir * len;
			along += len;
			if bi < nb - 1 {
				let side = vec2(-dir.y, dir.x);
				marks.push([place.call(p - side * (fd[4] * 0.45)), place.call(p + side * (fd[4] * 0.62))]);
			}
		}
		spine.push(place.call(p));
		widths.push(fd[4] * o.tip * k);
		digits.push(new_tube(spine, widths, #{ caps: "round" }));
		joints.push(marks);
		tips.push(place.call(p));
	}
	let palm = shapes::closed(shapes::curve(o.palm.map(|q| at + q.rotated(turn) * k), 4));
	let body = palm.copy();
	for d in digits { body.append(d); }
	#{ shape: body.union(new_path(), #{ fill_rule: "nonzero" }), palm: palm, joints: joints, tips: tips }
}

// A line drawn round a hand laid on the page: `shape`'s outline `gap`
// out from it, wandering as a pen does that's pressed against a hand.
fn hands_traced(shape, gap, wobble) {
	shape.copy().offset(gap, #{ join: "round" }).warp(|p| p + vec2((p.y * 0.021).sin() * 1.3 + (p.y * 0.083 + 1.7).sin() * 0.5, (p.x * 0.019 + 0.4).sin() * 1.3 + (p.x * 0.077).sin() * 0.5) * wobble, #{ step: 3.0 })
}

const HANDS_K = 4.9;
let leaf = halls::leaf("hands", 4502, #{ grit: 1.6 });
let page_box = new_rectangle(vec2(600, 800), 1200, 1600);
// mine: a hand as they are, a left hand, palm down
let mine_at = vec2(720, 1665);
let mine = halls_hand_mine(mine_at);
fn halls_hand_mine(at) {
	hands_hand(at, 0.05, 4.9, #{
		fingers: [[31.0, -96.0, -0.12, 70.0, 19.0, 1.0], [10.0, -104.0, -0.02, 80.0, 19.5, 1.0], [-11.0, -101.0, 0.08, 75.0, 18.5, 1.0], [-31.0, -91.0, 0.2, 58.0, 16.0, 1.0]],
		bones: [0.45, 0.3, 0.25], bends: [0.0, 0.03, 0.02], thumb: [41.0, -34.0, -0.95, 62.0, 22.0, 1.0], thumb_bones: [0.55, 0.45], thumb_bends: [0.0, -0.12],
		knuckle: 0.06, tip: 0.8,
		palm: [vec2(-40, 10), vec2(-47, -40), vec2(-42, -92), vec2(0, -106), vec2(40, -98), vec2(50, -50), vec2(42, 10)],
	})
}
// its: laid over mine, palm on palm; one more of everything
let its_at = vec2(670, 1700);
let its_turn = -0.06;
let its = hands_its(its_at, its_turn, HANDS_K);
// its hand, as hands_hand gives it: five fingers, each a bone longer
// than a finger has, every joint swollen; the book's page has it too
fn hands_its(at, turn, k) {
	hands_hand(at, turn, k, #{
		fingers: [[44.0, -150.0, -0.22, 188.0, 14.5, 1.0], [22.0, -158.0, -0.1, 212.0, 15.0, -0.8], [0.0, -161.0, 0.0, 226.0, 15.0, 1.1], [-22.0, -157.0, 0.11, 204.0, 14.5, -1.0], [-42.0, -147.0, 0.25, 168.0, 13.0, 1.2]],
		bones: [0.31, 0.27, 0.23, 0.19], bends: [0.0, 0.09, -0.07, 0.12], thumb: [55.0, -30.0, -0.42, 128.0, 17.0, 1.0], thumb_bones: [0.38, 0.33, 0.29], thumb_bends: [0.0, 0.2, 0.24],
		knuckle: 0.55, tip: 0.36,
		palm: [vec2(-50, 14), vec2(-58, -60), vec2(-53, -146), vec2(0, -165), vec2(50, -155), vec2(61, -70), vec2(53, 14)],
	})
}
let fig = new_canvas();
// the dust off its palm, where it pressed: thickest on its pads and heel
let dust = new_path();
for q in 0..9000 {
	let p = vec2(330 + 680 * chance::of(4501, q, 1), 880 + 760 * chance::of(4501, q, 2));
	if !its.palm.contains(p) { continue; }
	let loc = ((p - its_at) / HANDS_K).rotated(-its_turn);
	let pad = max(halls::ramp(-loc.y, 105.0, 150.0), 1.0 - halls::ramp(-loc.y, 10.0, 55.0));
	let edge = halls::ramp(loc.x.abs(), 30.0, 55.0);
	if chance::of(4501, q, 3) > 0.08 + 0.55 * max(pad, edge * 0.7) { continue; }
	dust.append(new_circle(p, 0.5 + 1.0 * chance::of(4501, q, 4) ** 2.0));
}
fig.add(dust, halls::sand_pen("Ink Pen", 0.9, 0.4, 0.8, "constant", #{ ink: "rgba(140, 108, 70, 0.6)", warp: 0.0 }));
// its palm's creases, in the dust: many, and all one way
let creases = new_path();
for (y0, c) in [-62.0, -88.0, -109.0, -134.0] {
	let pts = [];
	let a = -44.0 + 10.0 * chance::of(4501, c, 6);
	let b = 44.0 - 12.0 * chance::of(4501, c, 7);
	let x = a;
	while x <= b {
		let y = y0 + 9.0 * ((x / 50.0) ** 2.0) + 2.0 * (x * 0.09 + c * 1.3).sin();
		// broken where the dust didn't take
		if (x * 0.13 + c * 2.1).sin() > 0.7 { if pts.len() > 1 { creases.append(new_polyline(pts)); } pts = []; }
		else { pts.push(its_at + vec2(x, y).rotated(its_turn) * HANDS_K); }
		x += 3.0;
	}
	if pts.len() > 1 { creases.append(new_polyline(pts)); }
}
fig.add(creases, halls::sand_pen("Ink Pen", 1.3, 0.3, 0.75, "taper", #{ ink: "rgba(110, 84, 52, 0.55)", warp: 1.2 }));
// round mine, in pencil
let pencil = new_style(new_brush_style("#2a2723", "Pencil", 4.0, #{ min_pressure: 0.7, max_pressure: 1.0, pressure_profile: "constant", pressure_wander: 0.2 }), new_handwriting_style(#{ passes: 2, pass_end_jitter: 2.0, stroke_warp: 1.2, stroke_warp_length: 60.0 }));
let round_mine = hands_traced(mine.shape, 13.0, 1.0);
for g in [vec2(905, 1330), vec2(470, 1120)] { round_mine = round_mine.erase_inside(new_circle(g, 9.0), #{}); }
fig.add(round_mine, pencil);
// round its, in its red, slowly, gone round twice
let slow = new_style(new_brush_style(halls::rust(), "Rough Ink", 1.3, #{ min_pressure: 0.55, max_pressure: 0.8, pressure_profile: "constant", pressure_wander: 0.25, color_jitter: 0.05 }), new_handwriting_style(#{ passes: 2, pass_end_jitter: 3.0, stroke_warp: 1.0, stroke_warp_length: 90.0 }));
fig.add(hands_traced(its.shape, 13.0, 1.5), slow);
// its counting: a mark across every joint of mine
let ticks = new_path();
for d in mine.joints { for j in d { ticks.append(new_line(j[0], j[1])); } }
fig.add(ticks, new_style(new_brush_style(halls::rust(), "Ink Pen", 1.2, #{ min_pressure: 0.5, max_pressure: 0.8, pressure_profile: "taper" }), new_handwriting_style(#{ stroke_warp: 0.6, stroke_warp_length: 30.0 })));
// and tallies by my fingertips, three, three, three, three, two; and four
// by a knuckle of its own
let tally = new_path();
for (t, i) in mine.tips {
	let thumb = i == mine.tips.len() - 1;
	let n = if thumb { 2 } else { 3 };
	let at = t + (if thumb { vec2(40, -6) } else { vec2(0, -46) });
	for m in 0..n { let x = at.x + 7.0 * m - 3.5 * (n - 1); tally.append(new_line(vec2(x, at.y - 9.0), vec2(x + 1.5, at.y + 9.0))); }
}
let kn = its.joints[1][1][1] + vec2(26, 0);
for m in 0..4 { let x = kn.x + 7.0 * m; tally.append(new_line(vec2(x, kn.y - 9.0), vec2(x + 1.5, kn.y + 9.0))); }
fig.add(tally, new_style(new_brush_style(halls::rust(), "Ink Pen", 1.3, #{ min_pressure: 0.5, max_pressure: 0.85, pressure_profile: "taper" }), new_handwriting_style(#{ stroke_warp: 0.4, stroke_warp_length: 20.0 })));
leaf.figures.add(fig);
halls::jot(leaf, "I woke with my hand on this page, and a line drawn round it, as a child draws round a hand.", vec2(52, 610), 290, #{ size: 27, turn: 0.01 });
halls::jot(leaf, "Then round its own, over mine. It goes off the page, and on, over the stone.", vec2(52, 880), 280, #{ size: 27, turn: -0.012 });
halls::jot(leaf, "It has counted. It has one more of everything.", vec2(56, 1300), 270, #{ size: 27, turn: 0.008 });
journal_entry.add(halls::bind(leaf, "", #{}));

// ==== book ====

seed(4651);

// The book as it lay open by the lamp, drawn from above, lying across
// the page; and on its open leaf the book as it lay, drawn again, turned
// a quarter, and on that leaf again. I drew the first. In each the lamp
// is lower, and its hand is nearer: at the edge, then on my writing;
// and in the last the lamp is out and it's drawing.

// Placing: a point p lands at o + (p * s) turned th; a path likewise;
// one placing after another.
fn book_pt(tf, p) { tf.o + (p * tf.s).rotated(tf.th) }
fn book_path(tf, path) { path.scaled(vec2(tf.s, tf.s)).rotated(vec2(0, 0), tf.th).translated(tf.o) }
fn book_then(outer, inner) { #{ o: book_pt(outer, inner.o), th: outer.th + inner.th, s: outer.s * inner.s } }

let leaf = halls::leaf("book", 4652, #{ grit: 1.3, fox_box: [40, 1335, 1160, 1570] });
// the plate, about its middle; the book, a leaf 400 by 520 (as the
// plate is), its gutter at 0, laid across the plate, its right-hand leaf
// below; the lamp in the margin by it
let W = 1000.0;
let H = 1240.0;
let K = 0.55;
let plate = new_rectangle(vec2(0, 0), W, H);
let rpage = new_rectangle(vec2(207, 0), 400, 496);
let lpage = new_rectangle(vec2(-207, 0), 400, 496);
let cover = new_rectangle(vec2(0, 0), 842, 520);
let lay = #{ o: vec2(-8, 0), th: 1.5708 + 0.06, s: K * W / 400.0 };
let lamp = vec2(-452, -420);
let lights = [640.0, 500.0, 340.0, 0.0];
// its hand: where its longest fingertip is, how far down the plate, and
// what it's pale as and edged with
let reach = [[440.0, -330.0, 1.5], [70.0, -300.0, 1.12], [-110.0, -270.0, 1.12], [-150.0, 300.0, 1.12]];
let pallor = ["#3f4541", "#cdcec2", "#d3d4c8", "#dbdcd0"];
let cover_p = book_path(lay, cover);
let lpage_p = book_path(lay, lpage);
let open = plate.copy().subtract(cover_p);
let plates = new_canvas();
let hands = new_canvas();
let tp = #{ o: vec2(600, 705), th: 0.0, s: 1.0 };
for n in 0..4 {
	let tb = book_then(tp, lay);
	let lw = |w| max(0.25, w * tp.s);
	let lvl = new_canvas();
	// the dark, engraved, closing in on the lamp; on my writing, half as
	// dark
	let r = lights[n];
	let ink = halls::dark_ink(book_pt(tp, lamp), max(r, 300.0) * tp.s * 1.5);
	let bands = if r > 0.0 { [[0.5, 0.72, 0.12], [0.72, 0.88, 0.3], [0.88, 1.02, 0.5], [1.02, 1.18, 0.7], [1.18, 1.4, 0.84], [1.4, 99.0, 0.94]] } else { [[0.0, 99.0, 0.95]] };
	for bd in bands {
		let ring = if bd[0] <= 0.0 { plate.copy() } else if bd[1] > 90.0 { plate.copy().subtract(new_circle(lamp, r * bd[0])) } else { new_circle(lamp, r * bd[1]).subtract(new_circle(lamp, r * bd[0])) };
		let sand = ring.copy().intersect(open.copy());
		if !sand.is_empty { lvl.add(halls::engrave(book_path(tp, sand), bd[2], 0, #{ ink: ink, gap: max(1.3, 3.2 * tp.s) })); }
	}
	// the wind's ripples: drawn in the light, cut bare in the dark
	let rip = new_path();
	for j in -20..20 {
		let pts = [];
		for i in 0..=80 { let x = -520.0 + i * 13.0; pts.push(vec2(x, j * 36.0 + 9.0 * (x * 0.012 + j).sin())); }
		rip.append(new_polyline(pts));
	}
	rip = rip.erase_outside(open.copy().offset(-5.0, #{}), #{});
	if r > 0.0 {
		let lit = rip.copy().erase_outside(new_circle(lamp, r * 1.0), #{});
		if !lit.is_empty { lvl.add(book_path(tp, lit), halls::sand_pen("Ink Pen", lw.call(0.7), 0.25, 0.6, "taper", #{ ink: "rgba(92, 64, 32, 0.55)", warp: 1.0 * tp.s })); }
	}
	let dark = if r > 0.0 { rip.copy().erase_inside(new_circle(lamp, r * 1.15), #{}) } else { rip.copy() };
	let cuts = new_path();
	for (sp, k) in dark.subpaths() {
		let run = [];
		for (q, i) in sp.points {
			let on = (q.y * 0.009 + q.x * 0.011 + k * 1.9).sin() * 0.5 + 0.5 < 0.42;
			if on { run.push(q); } else { if run.len() > 1 { cuts.append(new_polyline(run)); } run = []; }
		}
		if run.len() > 1 { cuts.append(new_polyline(run)); }
	}
	if !cuts.is_empty { lvl.keep_bare(book_path(tp, cuts).offset(lw.call(0.38), #{ caps: "round" })); }
	// grains, where the light is
	if r > 0.0 {
		let dots = new_path();
		for k in 0..2200 {
			let p = vec2((chance::of(4651 + n, k, 1) - 0.5) * W, (chance::of(4651 + n, k, 2) - 0.5) * H);
			let d = (p - lamp).length();
			if d > r * 1.1 || !open.contains(p) { continue; }
			if chance::of(4651 + n, k, 3) > 0.2 + 0.8 * (d / (r * 1.1)) { continue; }
			dots.append(new_circle(book_pt(tp, p), max(0.35, (0.6 + 0.9 * chance::of(4651 + n, k, 4)) * tp.s)));
		}
		if !dots.is_empty { lvl.add(dots, halls::sand_pen("Ink Pen", lw.call(0.8), 0.5, 0.85, "constant", #{ warp: 0.0 })); }
	}
	// the lamp, its flame lower each time; then cold
	lvl.add(book_path(tp, new_circle(lamp, 26.0)), inks::contour(halls::ink(), lw.call(1.0)));
	lvl.add(book_path(tp, new_circle(lamp, 10.0)), inks::detail(halls::ink(), lw.call(0.9)));
	lvl.add(book_path(tp, new_line(lamp + vec2(22, 12), lamp + vec2(50, 28))), inks::contour(halls::ink(), lw.call(1.1)));
	lvl.add(book_path(tp, new_arc(lamp, 38.0, 2.4, 4.0)), inks::detail(halls::ink(), lw.call(1.0)));
	if r > 0.0 {
		let fl = lamp + vec2(54, 30);
		let tall = 26.0 * r / 640.0;
		let flame = book_path(tp, new_curve([fl + vec2(0, 7), fl + vec2(-6, 0), fl + vec2(0, -tall), fl + vec2(6, 0), fl + vec2(0, 7)]));
		lvl.add(inks::solid(flame.copy(), max(0.4, 1.2 * tp.s)), inks::fill(halls::gold(), max(0.4, 1.2 * tp.s)));
		lvl.add(flame, inks::fine("#8a5a14", lw.call(0.6)));
	}
	// the book: its cover, its leaves' edges, the gutter's shade
	lvl.add(book_path(tb, cover), inks::contour("#3a2414", lw.call(1.2)));
	for e in 1..4 { lvl.add(book_path(tb, new_rectangle(vec2(0, 0), 814.0 + 6.0 * e, 496.0 + 6.0 * e)), inks::fine("#5a4530", lw.call(0.6))); }
	lvl.add(book_path(tb, new_line(vec2(0, -243), vec2(0, 243))), new_style(new_brush_style("#3e2714", "Airbrush", 24.0 * tb.s, #{ min_pressure: 0.26, max_pressure: 0.3, pressure_profile: "constant" }), new_handwriting_style()));
	lvl.add(book_path(tb, new_line(vec2(0, -248), vec2(0, 248))), inks::detail("#3a2414", lw.call(1.0)));
	// what's written on my leaf
	if n == 0 {
		let region = lpage.copy().offset(-30.0, #{}).scaled(vec2(tb.s, tb.s));
		let words = write_inside_path(leaves::repeated(leaves::old_text(content("black_halls_third_draft")), 3200), region, leaves::wall_hand(11.0, halls::ink())).canvas;
		lvl.add(words.rotate_around(vec2(0, 0), tb.th).translate_by(tb.o));
	} else {
		let lines = new_path();
		for j in 0..17 {
			let y = -216.0 + j * 27.0;
			let pts = [];
			for i in 0..=50 { let x = -378.0 + i * 6.8; pts.push(vec2(x, y + 3.0 * (x * 0.3 + j * 2.0).sin())); }
			lines.append(new_polyline(pts));
		}
		lvl.add(book_path(tb, lines), inks::fine(halls::ink(), lw.call(1.1)));
	}
	// the lamp low, then out: the leaves dim
	if r < 400.0 { lvl.add(halls::glaze(book_path(tb, cover.copy().offset(-4.0, #{})), halls::indigo(), if r > 0.0 { 0.06 } else { 0.14 }, #{ gap: max(3.0, 14.0 * tp.s) })); }
	// its hand, come in from the dark; its shade
	let tip = reach[n];
	let kh = tip[2];
	let its = hands_its(vec2(tip[0] + 385.0 * kh, tip[1] + 10.0 * kh), -1.5708, kh);
	let hand = its.shape.intersect(plate.copy());
	if !hand.is_empty {
		let sh = hand.translated(vec2(9, 12)).subtract(hand.copy()).intersect(plate.copy());
		if !sh.is_empty { lvl.add(halls::ruled(book_path(tp, sh), max(1.2, 2.6 * tp.s), 0.9), halls::hatch_pen(halls::deep(), lw.call(0.9))); }
	}
	// in the last, on its open leaf, what it's drawing; the pencil
	if n == 3 {
		let bottom = book_path(lay, rpage);
		let bb = bottom.bounds();
		let edge = [];
		for j in 0..=60 {
			let y = bb.min.y + j * (bb.max.y - bb.min.y) / 60.0;
			edge.push(vec2(-150.0 + 40.0 * (y * 0.011).sin() + 26.0 * (chance::of(4655, j, 1) - 0.5), y));
		}
		let done = shapes::closed([vec2(bb.min.x - 10.0, bb.min.y)] + edge + [vec2(bb.min.x - 10.0, bb.max.y)]).intersect(bottom.copy().offset(-8.0, #{}));
		lvl.add(halls::engrave(book_path(tp, done), 0.86, 0, #{ ink: halls::dark_ink(book_pt(tp, vec2(-500, 100)), 700.0 * tp.s), gap: max(1.2, 3.2 * tp.s) }));
		lvl.add(book_path(tp, bottom.copy().offset(-8.0, #{})), inks::fine("#6a6258", lw.call(0.6)));
		let yp = 330.0;
		let pt = vec2(-150.0 + 40.0 * (yp * 0.011).sin(), yp);
		let pencil = new_tube([pt, pt + vec2(260, -150)], [2.0, 13.0], #{ caps: "flat" });
		lvl.add(inks::solid(book_path(tp, pencil.copy()), max(0.4, 1.2 * tp.s)), inks::fill("#3b3631", max(0.4, 1.2 * tp.s)));
	}
	plates.add(lvl);
	if !hand.is_empty {
		let fp = book_path(tp, hand);
		plates.keep_bare(fp);
		// in the dark, a darker thing; in the light the paper left bare,
		// a breath of its grey on it, edged
		if n == 0 { hands.add(halls::pale(fp, pallor[n], [], #{ edge: "#5a6058" })); } else {
			hands.add(halls::glaze(fp, halls::pallid(), 0.2, #{ gap: max(1.5, 5.0 * tp.s) }));
			hands.add(fp, new_style(new_brush_style("#2e2822", "Ink Pen", lw.call(0.9), #{ min_pressure: 0.4, max_pressure: 0.74, pressure_profile: "taper", pressure_wander: 0.3 }), new_handwriting_style(#{ stroke_warp: 0.3, stroke_warp_length: 30.0 })));
		}
		// its joints, creased; more of them than a hand has
		if n > 0 {
			let creases = new_path();
			for d in its.joints { for jt in d { creases.append(new_line(book_pt(tp, jt[0] + (jt[1] - jt[0]) * 0.2), book_pt(tp, jt[0] + (jt[1] - jt[0]) * 0.75))); } }
			hands.add(creases.erase_outside(fp.copy().offset(-0.5, #{}), #{}), inks::fine("#4a4238", lw.call(0.9)));
		}
	}
	// the next drawing: on the leaf below, as the plate is
	tp = book_then(tb, #{ o: vec2(207, 0), th: 0.0, s: 400.0 / W });
}
let pc = new_canvas();
pc.add(plates);
pc.add(hands);
let frame = new_rectangle(vec2(600, 705), W, H);
pc.keep_bare(new_rectangle(vec2(600, 800), 1400, 1800).append(frame));
pc.add(halls::border(frame));
leaves::place(leaf, pc, 10);
halls::jot(leaf, "I drew the book as it lay open by the lamp, to keep my hands busy while the oil lasted.", vec2(84, 1372), 960, #{ size: 27, turn: -0.003 });
halls::jot(leaf, "I did not draw the drawing in it. Each time I look it has been drawn again, and it is nearer.", vec2(84, 1468), 960, #{ size: 27, turn: 0.004 });
let again = write_line("again", vec2(0, 0), leaves::note_hand(24.0, halls::rust()));
let ab = again.bounds();
leaf.figures.add(again.rotate_around(ab.center, -0.08).translate_by(vec2(1066, 1346) - ab.center));
journal_entry.add(halls::bind(leaf, content("black_halls_third_draft"), #{}));

// ==== copybook ====

seed(4701);

// The pages that were empty when I slept: written over, line under line,
// with the words I wrote on the first page, in its red; its hand learning
// mine as a child's learns its copybook's, from letters written backwards,
// as if from the far side of the leaf, to mine, and at the last in my ink.

// The notes' cursive as it's copied by a hand still learning it: `wild`
// (0 to 1) how far it's off, 0 the hand itself (leaves::note_hand); and
// at the last, past it, every letter the same as the last time it was
// written, as no hand writes: copybook_hand(size, ink, -1).
fn copybook_hand(size, ink, wild) {
	if wild < 0.0 {
		return #{
			style: new_style(new_brush_style(ink, "Rough Ink", size * 0.034, #{ min_pressure: 0.45, max_pressure: 0.75, pressure_profile: "taper", color_jitter: 0.02 }), new_handwriting_style()),
			type: new_type_style(glyphset("ayan"), size, #{ glyph_tracking: 0.0 }),
			paragraph: new_paragraph_style(#{ line_height: 1.3 }),
		};
	}
	#{
		style: new_style(new_brush_style(ink, "Rough Ink", size * (0.034 + 0.018 * wild), #{
			min_pressure: 0.3, max_pressure: 0.75 + 0.2 * wild, pressure_profile: "taper", pressure_wander: 0.25 + 0.3 * wild,
			color_jitter: 0.05, ink_load: 0.6, redip_every: 120,
		}), new_handwriting_style(#{
			glyph_rotation_jitter: 0.03 + 0.45 * wild, glyph_position_jitter: [size * (0.02 + 0.16 * wild), size * (0.03 + 0.3 * wild)],
			glyph_scale_jitter: 0.04 + 0.45 * wild, baseline_wander: size * (0.1 + 0.6 * wild),
			stroke_warp: size * 0.1 * wild, stroke_warp_length: 30.0,
		})),
		type: new_type_style(glyphset("ayan"), size, #{ glyph_tracking: 0.12 * wild }),
		paragraph: new_paragraph_style(#{ line_height: 1.3 }),
	}
}

// A print in dust off a fingertip, long: ridges round a core, broken, as
// a path; at `at`, its length along `angle`.
fn copybook_print(at, angle, len, wid, sd) {
	let out = new_path();
	for r in 1..13 {
		let f = r / 12.0;
		let pts = [];
		for j in 0..=60 {
			let a = j * 6.2831853 / 60.0;
			let wob = 1.0 + 0.06 * (a * 3.0 + r).sin() + 0.04 * chance::either_way(sd, r * 61 + j, 1);
			let q = vec2(a.cos() * len * 0.5 * f * wob, a.sin() * wid * 0.5 * f * wob + len * 0.06 * (1.0 - f));
			if chance::of(sd, r * 61 + j, 2) < 0.18 || (j > 20 && j < 26 && r > 8) {
				if pts.len() > 1 { out.append(new_polyline(pts)); }
				pts = [];
			} else {
				pts.push(at + q.rotated(angle));
			}
		}
		if pts.len() > 1 { out.append(new_polyline(pts)); }
	}
	out
}

let leaf = halls::leaf("copybook", 4702, #{ grit: 2.0 });
let size = 34.0;
let red = halls::rust();
halls::jot(leaf, "These pages were empty when I slept.", vec2(96, 76), 900, #{ size: 30, turn: -0.006 });
// its rules, scratched across the leaf
let rules = new_path();
for r in 0..15 {
	let y = 236.0 + r * 84.0;
	let pts = [];
	for j in 0..=40 { let x = 70.0 + 26.5 * j; pts.push(vec2(x, y + 2.5 * (x * 0.011 + r).sin() + 0.008 * (x - 600.0))); }
	rules.append(new_polyline(pts));
}
leaf.under.add(rules, new_style(new_brush_style("rgba(124, 44, 23, 0.32)", "Ink Pen", 0.8, #{ min_pressure: 0.4, max_pressure: 0.7, pressure_profile: "taper" }), new_handwriting_style(#{ stroke_warp: 1.0, stroke_warp_length: 120.0 })));
let lines = [
	"I came alone. I came alone. I came alone.",
	"I came alone. I came alone. I came alone.",
	"I came alone. I came alone. I came alone.",
	"I came alone. I came alone. I came alone.",
	"I came alone. I came alone. I came alone.",
	"I came alone. I came alone. I came alone.",
	"I came alone. I came alone. I came. I came.",
	"I came alone. I came alone. I am. I am alone.",
	"I came alone. I came alone. I came alone.",
	"I came alone. I came alone. I came alone.",
	"I came alone. I came alone. I came alone.",
	"I came alone. I came alone. I came alone.",
	"I came alone. I came alone. I came alone.",
	"I came alone. I came alone. I came alone.",
];
let book = new_canvas();
for (text, r) in lines {
	let y = 226.0 + r * 84.0;
	let last = r == lines.len() - 1;
	let wild = if last { 0.0 } else { max(0.0, 1.0 - r / 10.5) ** 1.3 };
	let hand = if last { copybook_hand(size, halls::ink(), -1.0) } else { copybook_hand(size, red, wild) };
	let w = write_line(text, vec2(96, y), hand);
	// the first lines written backwards, as if from the far side of the leaf
	if r < 2 {
		let b = w.bounds();
		w.scale_by(vec2(-1, 1)).translate_by(vec2(b.min.x + b.max.x, 0));
	}
	book.add(w);
	// a word struck out where it went wrong, early
	if r == 2 || r == 4 {
		let x0 = if r == 2 { 420.0 } else { 690.0 };
		let zig = [];
		for j in 0..=14 { zig.push(vec2(x0 + j * 15.0, y - 12.0 + (if j % 2 == 0 { -12.0 } else { 12.0 }))); }
		book.add(new_polyline(zig), new_style(new_brush_style(red, "Rough Ink", 1.6, #{ min_pressure: 0.6, max_pressure: 0.9, pressure_profile: "constant" }), new_handwriting_style(#{ stroke_warp: 2.0, stroke_warp_length: 25.0 })));
	}
}
leaf.figures.add(book);
// and under them, small, in my hand and my ink
let reply = write_line("so did I", vec2(0, 0), copybook_hand(31.0, halls::ink(), -1.0));
let rb = reply.bounds();
leaf.figures.add(reply.translate_by(vec2(930, 1432) - rb.center));
// where it held the leaf: the dust off its fingertips at the edge
let prints = new_path();
for (q, k) in [[vec2(1168, 712), 2.9], [vec2(1150, 816), 3.0], [vec2(1162, 930), 3.2]] {
	prints.append(copybook_print(q[0], q[1], 96.0, 40.0, 4700 + k));
}
leaf.over.add(prints.erase_outside(new_rectangle(vec2(600, 800), 1196, 1596), #{}), halls::sand_pen("Ink Pen", 0.7, 0.3, 0.7, "taper", #{ ink: "rgba(105, 82, 55, 0.6)", warp: 0.3 }));
journal_entry.add(halls::bind(leaf, "", #{}));

// ==== last ====

seed(4601);

// The last page: written in a hand that's failing, and then in a hand
// that isn't, mine as no hand writes it, in an ink gone between mine and
// its; the sand drifted over the writing; and holding the page from
// behind, the shade of its hand through the paper, its fingertips come
// round the edge.

let leaf = halls::leaf("last", 4607, #{ grit: 3.0 });
halls::jot(leaf, "Six days. The water is gone. The sand has stopped coming down here, and I can hear it coming down everywhere else.", vec2(110, 150), 960, #{ hand: halls::failing_hand(31.0, "#211912"), turn: -0.01 });
halls::jot(leaf, "It is not hungry the way I am hungry. It can wait. It has always been waiting, round the next corner, at the edge of the light.", vec2(130, 470), 920, #{ hand: halls::failing_hand(31.0, "#2e2016"), turn: 0.012 });
let between = "#3e1c13";
halls::jot(leaf, "If you have found this you are in the halls. Do not go down. Do not look round the corners. It is not behind you.", vec2(150, 790), 840, #{ hand: copybook_hand(33.0, between, -1.0), turn: 0.0 });
halls::jot(leaf, "I came alone.", vec2(640, 1120), 400, #{ hand: copybook_hand(36.0, between, -1.0), turn: 0.0 });

// the drift, over the writing
let crest = [vec2(-20, 1180), vec2(160, 1150), vec2(330, 1215), vec2(520, 1300), vec2(700, 1390), vec2(880, 1470), vec2(1060, 1540), vec2(1230, 1580)];
let drift = shapes::closed(shapes::curve(crest + [vec2(1230, 1640), vec2(-20, 1640)], 6));
let dc = new_canvas();
dc.add(halls::tint(drift.copy().offset(-30.0, #{}), #{ ink: "#c19c63", strength: 0.25 }));
let grains = new_path();
for k in 0..9000 {
	let p = vec2(chance::of(4601, k, 1) * 1240.0 - 20.0, 1120.0 + chance::of(4601, k, 2) * 500.0);
	if drift.contains(p) { grains.append(new_circle(p, 0.6 + 1.3 * chance::of(4601, k, 3) ** 2.0)); }
	else if drift.copy().offset(40.0, #{}).contains(p) && chance::of(4601, k, 4) < 0.25 { grains.append(new_circle(p, 0.5 + 0.8 * chance::of(4601, k, 3))); }
}
dc.add(grains, halls::sand_pen("Ink Pen", 1.0, 0.6, 0.9, "constant", #{ ink: "#6e5028" }));
let ripples = new_path();
for r in 1..7 { ripples.append(new_polyline(shapes::curve(crest.map(|q| q + vec2(30.0 * r, 26.0 * r + 6.0 * (r % 2))), 6))); }
dc.add(ripples.erase_outside(drift, #{}), halls::sand_pen("Ink Pen", 0.8, 0.4, 0.7, "taper", #{ ink: "#6e5028", warp: 0.4 }));
dc.add(new_polyline(shapes::curve(crest, 6)), halls::sand_pen("Ink Pen", 1.2, 0.5, 0.85, "taper", #{ ink: "#5a4024", warp: 0.3 }));

// its hand, holding the page from behind: its shade through the paper,
// over the writing as a shade is
let behind = hands_its(vec2(690, 905), 1.5708, 1.75).shape.intersect(new_rectangle(vec2(600, 800), 1200, 1600));
let sc = new_canvas();
sc.add(halls::glaze(behind.copy().offset(-3.0, #{}), "#4a3e30", 0.24, #{ gap: 3.0, angle: 0.0 }));
// and the arm it holds it by, going off into the dark behind
sc.add(halls::glaze(new_tube([vec2(712, 905), vec2(600, 930), vec2(470, 972)], [150.0, 160.0, 170.0], #{ caps: "flat" }), "#4a3e30", 0.08, #{ gap: 6.0, angle: 0.0 }));
leaf.figures.add(sc);
// and where its fingers come round the edge, onto this side: their
// tips, the nails out, each with its shade
let tips = new_canvas();
let tipshape = new_path();
let edge = behind.copy().intersect(new_rectangle(vec2(1195, 900), 10, 700));
for sp in edge.subpaths() {
	let b = sp.bounds();
	let w = b.max.y - b.min.y;
	if w < 8.0 { continue; }
	let y = (b.min.y + b.max.y) / 2.0;
	let len = 18.0 + 1.5 * w;
	let curl = [vec2(1210.0, y), vec2(1206.0 - len * 0.5, y + w * 0.1), vec2(1206.0 - len, y + w * 0.22)];
	let tip = new_tube(curl, [w * 1.0, w * 0.97, w * 0.84], #{ caps: "round" });
	tipshape.append(tip);
	let nc = vec2(1206.0 - len + w * 0.36, y + w * 0.2);
	let nail = new_ellipse(nc, w * 0.3, w * 0.24).rotate_around(nc, 0.1);
	let crease = new_arc(vec2(1206.0 - len * 0.38, y + w * 0.08), w * 0.42, -0.9, 0.9);
	tips.add(tip.translated(vec2(4, 8)).subtract(tip.copy()), new_style(new_brush_style("#2a221b", "Airbrush", 10.0, #{ min_pressure: 0.2, max_pressure: 0.26, pressure_profile: "constant" }), new_handwriting_style()));
	tips.add(halls::glaze(tip.copy().subtract(nail.copy()), halls::pallid(), 0.22, #{ gap: 4.0 }));
	tips.add(tip.copy().subtract(new_rectangle(vec2(1230, y), 40, w * 2.0)), inks::detail("#3b3a33", 1.0));
	tips.add(nail, inks::fine("#5d6158", 0.8));
	tips.add(crease, inks::fine("#5d6158", 0.7));
}
leaf.figures.add(tips);
leaves::clear(leaf, tipshape.copy().offset(16.0, #{}), 2);
journal_entry.add(halls::bind(leaf, content("black_halls_third_draft"), #{ buried: #{ canvas: dc, shape: drift.copy().offset(-34.0, #{}) } }));
