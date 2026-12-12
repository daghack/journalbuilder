// The second draft of The Black Halls (six pages), kept as it was shown;
// entries/black_halls is the last.
//
// The Black Halls: a traveller's notebook of the halls under the
// desert, the sand pouring into them through every hole in their vaults,
// built as no halls are built; and of what follows the traveller through
// them, always round the next corner, at the edge of the light.
//
// Six pages, each its own section from a seed of its own: the title (the
// halls cut open under the dunes), the city (the first hall: terraces of
// doors round a well of light), the well (the second: a stairwell cut
// open, going down), the downs (the third: three floors, each the
// others' wall), the map (the way, and another track beside it) and the
// last page. The plates are engraved by lib/black_halls_second_draft's
// voxel engraver: blocks in an isometric z-buffer, every face hatched in
// the tone its light leaves it, the edges and joints cut white in the
// dark.

import "lib/inks" as inks;
import "lib/chance" as chance;
import "lib/shapes" as shapes;
import "lib/leaves" as leaves;
import "lib/engraving" as engraving;
import "lib/black_halls_second_draft" as halls;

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
let st = halls::stone(v, zb, #{ lights: [sky, crack, camp], section: [[1, 40], [2, 40]], unlit: [0.82, 0.88, 0.95], joint_black: 0.8 });
// at the bottom, in the dark: round the edge of a door
let hand = halls::fingers(v, #{ f: 2, p: 5 }, 34.0, 6.4, vec2(1, 0), vec2(0, 1), 2.6, 4, 0.3, #{ seed: 8, hook: 0.45, spread: 1.6 });
let grip = hand.shape.copy().intersect(halls::showing(v, zb, #{ f: 2, p: 5 }, 34, 3, 40, 10));
st.canvas.keep_bare(grip);
let pc = new_canvas();
pc.add(st.canvas);
let falls = [[vec3(20, 29.5, 47.0), vec3(20, 29.5, 37.0)], [vec3(20, 29.0, 36.0), vec3(20, 29.0, 26.0)], [vec3(20, 29.0, 25.0), vec3(20, 29.0, 16.0)], [vec3(20, 29.0, 15.0), vec3(20, 29.0, 4.5)]];
for (f, k) in falls {
	let s = halls::stream(v, zb, f[0], f[1], #{ seed: 50 + k, w: 1.1, strands: 13 });
	pc.add(halls::tint(s.cover, #{ strength: 0.3 }));
	pc.add(s.canvas, #{ covers: s.cover });
	let h = halls::cone(v, zb, f[1] - vec3(0, 0, 0.5), 2.4, 1.8, #{ seed: 60 + k });
	pc.add(halls::tint(h.cover, #{ strength: 0.22 }));
	pc.add(h.canvas, #{ covers: h.cover });
}
pc.add(halls::pale(grip, "#80766b", hand.knuckles, #{ each: hand.each.copy().intersect(grip) }));
let leaf = halls::leaf("title", 4102, #{});
leaves::place(leaf, pc, 14);
// the title over it
let written = write_line("THE BLACK HALLS", vec2(0, 0), leaves::title_hand(64.0, halls::ink()));
let b = written.bounds();
leaf.figures.add(written.translate_by(vec2(600, 150) - b.center));
leaves::clear(leaf, new_rectangle(vec2(600, 150), b.max.x - b.min.x + 40, b.max.y - b.min.y + 24), 6);
halls::jot(leaf, "Being the halls under the sand, drawn as I went down through them, and the way, so that whoever finds this will know it, and not take it.", vec2(96, 1250), 1010, #{ size: 28, turn: -0.003 });
halls::jot(leaf, "Two sets of tracks go down. I came alone.", vec2(560, 1366), 520, #{ size: 29, ink: halls::rust(), turn: 0.01 });
journal_entry.add(halls::bind(leaf, content("black_halls_second_draft"), #{}));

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
	#{ blocks: blocks + stairs, courts: courts, tops: tops, kinds: kind }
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
let st = halls::stone(v, zb, #{ lights: lights, unlit: [0.62, 0.78, 0.92], clip: [70, 90, 1130, 1190], gloom: [600.0, 640.0, 200.0, 600.0, 0.92], black: 0.86, joint_black: 0.74 });
// what waits in the door no stair comes to
let hand = halls::fingers(v, #{ f: 1, p: w0 }, w0 + 10.0, 15.6, vec2(1, 0), vec2(0, 1), 3.2, 4, 0.34, #{ seed: 5, hook: 0.45, spread: 1.6 });
let grip = hand.shape.copy().intersect(halls::showing(v, zb, #{ f: 1, p: w0 }, w0 + 10, 14, w0 + 17, 21));
st.canvas.keep_bare(grip);
let pc = new_canvas();
pc.add(st.canvas);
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
pc.add(halls::pale(grip, "#80766b", hand.knuckles, #{ each: hand.each.copy().intersect(grip) }));
let eyes = new_path();
for q in [vec3(w0 - 1, w0 + 8.4, 17.2), vec3(w0 - 1, w0 + 9.1, 17.2)] { eyes.append(new_circle(halls::iso(v, q), 0.9)); }
pc.add(eyes, inks::fill("#c9bba0", 1.0));
let frame = new_rectangle(vec2(600, 630), 1050, 1080);
pc.keep_bare(new_rectangle(vec2(600, 800), 1400, 1800).append(frame));
pc.add(halls::border(frame));
let leaf = halls::leaf("city", 4202, #{});
leaves::place(leaf, pc, 12);
halls::jot(leaf, "The first hall is not a hall. It is a city, and it goes on past the light every way, terrace under terrace, and every wall of it is doors.", vec2(84, 1206), 1030, #{ size: 28, turn: -0.003 });
halls::jot(leaf, "I counted three hundred doors and stopped. None of them is shut. The sand comes down into the well in the middle and the stair goes down the well to meet it. I slept at its foot, in the light.", vec2(76, 1306), 1050, #{ size: 27, turn: 0.003 });
halls::jot(leaf, "There is a door in the wall of the well that no stair comes to. In the morning there was sand on the stone under it, fresh, as if something had leaned out.", vec2(300, 1442), 820, #{ size: 27, ink: halls::rust(), turn: -0.008 });
journal_entry.add(halls::bind(leaf, content("black_halls_second_draft"), #{}));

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
let st = halls::stone(v, zb, #{ lights: lights, unlit: [0.8, 0.86, 0.94], joint_black: 0.8, gloom: [600.0, 0.0, 500.0, 1250.0, 0.9] });
// below, as far below as the light goes: round the edge of a door
let hand = halls::fingers(v, #{ f: 1, p: 3 }, 20.0, 30.4, vec2(-1, 0), vec2(0, 1), 4.0, 4, 0.3, #{ seed: 9, hook: 0.5, spread: 2.4 });
let grip = hand.shape.copy().intersect(halls::showing(v, zb, #{ f: 1, p: 3 }, 15, 27, 20, 34));
st.canvas.keep_bare(grip);
let pc = new_canvas();
pc.add(st.canvas);
let s = halls::stream(v, zb, vec3(11.5, 11.5, top + 1.0), vec3(11.5, 11.5, -8.0), #{ seed: 70, w: 0.9, strands: 13, spread: 0.5 });
pc.add(halls::tint(s.cover, #{ strength: 0.3 }));
pc.add(s.canvas, #{ covers: s.cover });
pc.add(halls::pale(grip, "#7a7066", hand.knuckles, #{ each: hand.each.copy().intersect(grip) }));
let leaf = halls::leaf("well", 4252, #{});
leaves::place(leaf, pc, 14);
halls::jot(leaf, "The second hall is a stair: round its walls, a flight to a wall and a door at every turn, and down. I have been going down it for two days.", vec2(80, 1290), 1040, #{ size: 27, turn: -0.003 });
halls::jot(leaf, "I have stopped opening the doors. Behind every one of them is the stair, going down.", vec2(90, 1392), 1010, #{ size: 27, turn: 0.004 });
halls::jot(leaf, "Something is on the stair below me, as far below as the light goes. When I stop, it stops.", vec2(320, 1466), 800, #{ size: 27, ink: halls::rust(), turn: -0.008 });
journal_entry.add(halls::bind(leaf, content("black_halls_second_draft"), #{}));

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
let v = halls::view(vec2(600, 830), 11.0);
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
let st = halls::stone(v, zb, #{ lights: lights, lit: [0.03, 0.03, 0.03], unlit: [0.9, 0.9, 0.9] });
// what watches: fingers round the corner of the tower, high up, from
// behind it; and in the dark of its high door, the light caught twice
let hand = halls::fingers(v, #{ f: 1, p: 45 }, 40.0, 13.4, vec2(1, 0), vec2(0, 1), 3.4, 4, 0.36, #{ seed: 3, hook: 0.4, spread: 1.7 });
let grip = hand.shape.copy().intersect(halls::showing(v, zb, #{ f: 1, p: 45 }, 40.0, 0.0, 45.0, 22.0));
st.canvas.keep_bare(grip);
let glints = [halls::iso(v, vec3(44, 42.2, 17.6)), halls::iso(v, vec3(44, 42.9, 17.6))];
let pc = new_canvas();
pc.add(st.canvas);
pc.add(halls::pale(grip, "#80766b", hand.knuckles, #{ each: hand.each.copy().intersect(grip) }));
let eyes = new_path();
for q in glints { eyes.append(new_circle(q, 0.9)); }
pc.add(eyes, halls::hatch_pen("#c9bba0", 0.5));
for fl in falls {
	let d = fl[0];
	let heap = halls::cone(v, zb, fl[2], 3.4, 2.8, #{ seed: 4, down: d });
	let fall = halls::stream(v, zb, fl[1], fl[2] - halls::fall(d).g * 2.4, #{ seed: 7, down: d, w: 0.9, strands: 13, spread: 0.8 });
	pc.add(halls::tint(heap.cover, #{ strength: 0.25 }));
	pc.add(heap.canvas, #{ covers: heap.cover });
	pc.add(halls::tint(fall.cover, #{ strength: 0.3 }));
	pc.add(fall.canvas, #{ covers: fall.cover });
}
let leaf = halls::leaf("downs", 4302, #{});
leaves::place(leaf, pc, 14);
halls::jot(leaf, "The third hall: three floors, and each of them the other two's wall. The sand comes down three ways at once.", vec2(80, 64), 1040, #{ size: 28, turn: -0.003 });
halls::jot(leaf, "I walked up the wall to see. When I turned, the floor I had crossed stood up behind me, and my water ran out sideways.", vec2(80, 1388), 1040, #{ size: 27, turn: 0.004 });
halls::jot(leaf, "The tower in the middle has a door at the top that nothing goes up to. I have learned not to look at doors like that.", vec2(130, 1474), 990, #{ size: 27, ink: halls::rust(), turn: -0.006 });
journal_entry.add(halls::bind(leaf, content("black_halls_second_draft"), #{}));

// ==== map ====

seed(4401);

// The way: the three halls as I walked them, from above, on squared
// paper: the city's blocks with their doors and the well in the middle
// of it, the stairwell, the hall with three downs; the way I went,
// dotted, down out of the third hall and into the first; and another
// track beside mine, in red, that I didn't draw.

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
leaf.under.add(grid, inks::fine("rgba(110, 92, 70, 0.5)", 0.8));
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
map.add(inks::solid(well.copy(), 2.4), inks::fill(ink, 2.4));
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
map.add(inks::solid(well2.copy(), 2.4), inks::fill(ink, 2.4));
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
leaves::place(leaf, map, 6);
let words = write_line("THE WAY, AS I WALKED IT", vec2(0, 0), leaves::title_hand(38.0, ink));
let b = words.bounds();
leaf.figures.add(words.translate_by(vec2(600, 86) - b.center));
leaves::clear(leaf, new_rectangle(vec2(600, 86), b.max.x - b.min.x + 40, b.max.y - b.min.y + 24), 6);
halls::jot(leaf, "Drawn as I walked it. Every way out of the third hall goes down, and comes out in the first.", vec2(90, 1262), 1020, #{ size: 28, turn: -0.003 });
halls::jot(leaf, "The red is the other track. I did not draw it. It was in the book when I woke, and where I have crossed it, I heard it.", vec2(260, 1370), 840, #{ size: 28, ink: halls::rust(), turn: 0.006 });
journal_entry.add(halls::bind(leaf, content("black_halls_second_draft"), #{}));

// ==== last ====

seed(4601);

// The last page: written in a hand that's failing, the sand drifted
// over the writing; and across the page, from its edge, the shadow of
// something holding the book.

let leaf = halls::leaf("last", 4607, #{ grit: 3.0 });
let ink = halls::ink();
let fh = halls::failing_hand(31.0, ink);
halls::jot(leaf, "Six days. The water is gone. The sand has stopped coming down here, and I can hear it coming down everywhere else.", vec2(110, 150), 960, #{ hand: fh, turn: -0.01 });
halls::jot(leaf, "It is not hungry the way I am hungry. It can wait. It has always been waiting, round the next corner, at the edge of the light.", vec2(130, 470), 920, #{ hand: fh, turn: 0.012 });
halls::jot(leaf, "If you have found this you are in the halls. Do not go down. Do not look round the corners. It is not behind you.", vec2(150, 800), 880, #{ hand: halls::failing_hand(34.0, halls::rust()), turn: -0.02 });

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

// the shadow on the page, from its right-hand edge: long fingers,
// laid over the writing as a hand lies over a book it's holding open
let shade = new_path();
let bones = new_path();
for i in 0..4 {
	let y0 = 500.0 + 56.0 * i;
	let mid = 1.0 - ((i - 1.5) / 1.5).abs();
	let len = 360.0 + 130.0 * mid + 30.0 * chance::of(4601, i, 7);
	let spine = [];
	let widths = [];
	for k in 0..=24 {
		let f = k / 24.0;
		let hook = if f > 0.8 { (f - 0.8) * 5.0 } else { 0.0 };
		spine.push(vec2(1230.0 - len * f, y0 + 34.0 * f * f * (i - 1.5) / 1.5 + 30.0 * hook * hook));
		let joint = 1.0 + 0.16 * ((f * 3.0 * 3.14159).sin()).abs();
		widths.push(16.0 * (1.0 - 0.62 * f * f) * joint);
	}
	shade.append(new_tube(spine, widths, #{ caps: "round" }));
	bones.append(new_polyline(spine));
}
let thumb = [];
let tw = [];
for k in 0..=16 {
	let f = k / 16.0;
	thumb.push(vec2(1230.0 - 190.0 * f, 830.0 + 70.0 * f - 50.0 * f * f));
	tw.push(20.0 * (1.0 - 0.55 * f * f));
}
shade.append(new_tube(thumb, tw, #{ caps: "round" }));
bones.append(new_polyline(thumb));
shade = shade.union(new_path(), #{ fill_rule: "nonzero" });
let sc = new_canvas();
sc.add(bones, new_style(new_brush_style("#4a3e30", "Airbrush", 17.0, #{ min_pressure: 0.3, max_pressure: 0.6, pressure_profile: "taper" }), new_handwriting_style()));
// under the ink: it's the light that's kept off the page, not the writing
leaf.under.add(sc);
journal_entry.add(halls::bind(leaf, content("black_halls_second_draft"), #{ buried: #{ canvas: dc, shape: drift.copy().offset(-34.0, #{}) } }));
