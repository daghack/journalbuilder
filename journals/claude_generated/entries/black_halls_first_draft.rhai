// The first draft of The Black Halls (seven plates), kept as it was shown;
// entries/black_halls is the last.
//
// The Black Halls: a traveller's notebook of the halls under the desert,
// black stone older than the sand that pours into them through holes in
// their vaults, built as no halls are built: stairs that come out at
// their own foot, beams that meet themselves, rooms where every wall is a
// floor. And of what follows the traveller through them, hungry, never
// seen. A plate a page, walled with the account
// (content/black_halls_first_draft) in an old hand, notes in a quick
// cursive; the account and the notes are placeholders for your own. The
// plates' tools are lib/black_halls_first_draft's.
//
// title   a hall of arches, and two shadows on its floor
// stair   four flights round a well, every step of them up
// corner  a room whose floor and walls each have their own down
// bridge  three beams over a pit, each lying on the one before
// plan    the halls as walked, measured in paces that don't agree
// maw     a door whose dark is a head, steps going down into it
// last    back up the steps from below; sand over the writing

import "lib/inks" as inks;
import "lib/chance" as chance;
import "lib/shapes" as shapes;
import "lib/leaves" as leaves;
import "lib/engraving" as engraving;
import "lib/black_halls_first_draft" as halls;
import "lib/black_halls_common" as common;

// ==== title ====

// The title: a hall of arches going on into the dark, sand drifted along
// its floor and pouring through its vault far in. The light falls from
// behind, through the near arch, and lays two shadows on the floor: the
// traveller's, and beside it, reaching for it, a far greater one, of
// something standing where we can't see.

seed(4101);

const TITLE_INK = common::ink();
const TITLE_SAND = common::sand();
// How deep each arch stands (the near one at 1), and how dark its face.
const TITLE_ARCHES = [1.0, 1.62, 2.24, 2.86, 3.48, 4.1, 4.72];
const TITLE_FACES = [0.08, 0.6, 0.76, 0.9, 0.42, 0.95, 1.0];

// A point of the hall as it's seen: X across and Y down from the eye (the
// walls at -440 and 440, the vault at -400, the floor at 520), z deep.
fn title_at(X, Y, z) { vec2(600.0 + X / z, 600.0 + Y / z) }
// A point of the floor, d in from the near arch, by X's measure.
fn title_floor(X, d) { title_at(X, 520.0, 1.0 + d / 700.0) }
fn title_depth(d) { 1.0 + d / 700.0 }
// The mouth of an arch at depth z, as points: up its left jamb, round
// over, down its right; `r` the arch's radius (290, the mouth's).
fn title_mouth(z, r) {
	let pts = [title_at(-r, 520.0, z)];
	for k in 0..=24 {
		let a = PI() + PI() * k / 24.0;
		pts.push(title_at(r * a.cos(), -10.0 + r * a.sin(), z));
	}
	pts.push(title_at(r, 520.0, z));
	pts
}
// The hall's section at depth z: walls, vault and floor, as a shape.
fn title_section(z) { shapes::closed([title_at(-440.0, -400.0, z), title_at(440.0, -400.0, z), title_at(440.0, 520.0, z), title_at(-440.0, 520.0, z)]) }
// A shape on the floor from [X, d] points.
fn title_on_floor(pts) {
	let out = [];
	for p in pts { out.push(title_floor(p[0], p[1])); }
	shapes::closed(shapes::loop_curve(out, 4))
}
// A shadow on the floor: `outline`, [t, s] points (t from the feet, 0, to
// the crown, 1; s across, by X's measure), laid from `foot` ([X, d])
// `length` long, leaning `lean` (X per d).
fn title_shadow(outline, foot, length, lean) {
	let k = 1.0 / (1.0 + lean * lean).sqrt();
	let pts = [];
	for p in outline {
		let t = p[0] * length;
		pts.push([foot[0] + k * (lean * t + p[1]), foot[1] + k * (t - lean * p[1])]);
	}
	title_on_floor(pts)
}
// An arch: its face at depth z (the hall's section, its mouth cut out) in
// tone t, coursed, and the thickness of its jambs and soffit seen through
// its mouth. #{ canvas, covers }.
fn title_arch(z, t) {
	let c = new_canvas();
	let ink = common::ink();
	let mouth = title_mouth(z, 290.0);
	let back = title_mouth(z + 0.1, 290.0);
	let face = title_section(z);
	face.append(shapes::closed(mouth));
	c.add(halls::toned(face, t, PI() / 2.0 + 0.05, #{}));
	let reveal = shapes::closed(mouth);
	reveal.append(shapes::closed(back));
	c.add(halls::toned(reveal, min(t + 0.3, 1.0), 0.0, #{}));
	let w = 1.0 / z.sqrt();
	if t < 0.9 {
		// Ashlar, its courses stopped by the voussoirs round the mouth.
		let ring = title_mouth(z, 400.0);
		let crown = shapes::closed(ring);
		let stones = new_path();
		for j in 1..=18 {
			let Y = -400.0 + 52.0 * j;
			if j < 18 { stones.append(new_line(title_at(-440.0, Y, z), title_at(440.0, Y, z))); }
			let X = if j % 2 == 0 { -440.0 } else { -375.0 };
			while X < 440.0 {
				stones.append(new_line(title_at(X, Y - 52.0, z), title_at(X, min(Y, 520.0), z)));
				X += 130.0;
			}
		}
		stones.erase_inside(crown);
		for k in 0..=11 {
			let a = PI() + PI() * k / 11.0;
			stones.append(new_line(title_at(290.0 * a.cos(), -10.0 + 290.0 * a.sin(), z), title_at(400.0 * a.cos(), -10.0 + 400.0 * a.sin(), z)));
		}
		let arc = ring;
		arc.remove(0);
		arc.pop();
		stones.append(new_polyline(arc));
		stones.erase_inside(shapes::closed(mouth));
		c.add(stones, halls::joint_pen(ink, 0.9 * w));
	}
	c.add(new_polyline(mouth), halls::edge_pen(ink, 1.5 * w));
	c.add(new_polyline(back), halls::joint_pen(ink, 0.9 * w));
	let covers = title_section(z);
	covers.append(shapes::closed(back));
	#{ canvas: c, covers: covers }
}

let leaf = halls::leaf("title", 41, #{});
let plate = new_canvas();
let A = TITLE_ARCHES;

// The floor: lit where the light falls through the near arch, the two
// shadows in the light, and dark beyond it, darker going in.
let patch = title_on_floor([[-290, -60], [290, -60], [330, 1100], [250, 1420], [0, 1500], [-250, 1420], [-330, 1100]]);
patch.intersect(shapes::closed([title_floor(-600.0, 0.0), title_floor(600.0, 0.0), title_floor(600.0, 4000.0), title_floor(-600.0, 4000.0)]));
let dim = new_canvas();
for k in 0..6 {
	let z0 = A[k];
	let z1 = A[k + 1];
	let q = shapes::closed([title_at(-440.0, 520.0, z0), title_at(440.0, 520.0, z0), title_at(440.0, 520.0, z1), title_at(-440.0, 520.0, z1)]);
	dim.add(halls::toned(q, min(0.5 + (z0 - 1.0) * 0.32, 1.0), 0.0, #{}));
	// the walls and the vault
	for side in [-440.0, 440.0] {
		dim.add(halls::toned(shapes::closed([title_at(side, -400.0, z0), title_at(side, -400.0, z1), title_at(side, 520.0, z1), title_at(side, 520.0, z0)]), min(0.7 + (z0 - 1.0) * 0.3, 1.0), PI() / 2.0, #{}));
	}
	dim.add(halls::toned(shapes::closed([title_at(-440.0, -400.0, z0), title_at(440.0, -400.0, z0), title_at(440.0, -400.0, z1), title_at(-440.0, -400.0, z1)]), 1.0, 0.0, #{}));
}
// Where the far stream lands, the floor's lit too.
let pool = shapes::closed(shapes::ellipse_points(title_floor(-40.0, 1720.0), 70, 16, 24));
dim.keep_bare(patch).keep_bare(pool);
let floor = new_canvas().add(dim);
// Sand ripples in the light, closer going in.
let ripples = new_path();
let d = 10.0;
let j = 0;
while d < 1520.0 {
	let pts = [];
	let X = -340.0;
	while X <= 340.0 {
		pts.push(title_floor(X, d + 12.0 * (X * 0.018 + j * 1.7).sin() + 5.0 * chance::either_way(41, j * 40 + (X / 20.0).to_int() + 20, 1)));
		X += 20.0;
	}
	ripples.append(new_polyline(shapes::curve(pts, 3)));
	d += 30.0 * (1.0 + d / 380.0);
	j += 1;
}
ripples.erase_outside(patch);
floor.add(ripples, inks::fine(TITLE_SAND, 1.0));
for k in 0..3 {
	let p = shapes::closed(shapes::ellipse_points(title_floor(-40.0, 1720.0), 64 - k * 16, 14 - k * 4, 20));
	floor.add(p, inks::fine(TITLE_SAND, 0.8));
}
// The traveller's shadow: a walker with a pack and a staff.
let walker = title_shadow([
	[0.0, -40], [0.0, -16], [0.4, -4], [0.0, 10], [0.0, 34], [0.42, 28], [0.52, 52], [0.58, 92], [0.8, 98], [0.84, 60],
	[0.86, 24], [0.9, 34], [0.97, 30], [1.0, 10], [0.99, -14], [0.93, -32], [0.87, -26], [0.84, -18], [0.79, -58], [0.62, -70],
	[0.5, -84], [0.46, -78], [0.5, -58], [0.44, -36],
], [-40.0, -220.0], 1000.0, -0.05);
let staff = title_shadow([[0.0, -92], [1.12, -106], [1.12, -98], [0.0, -84]], [-40.0, -220.0], 1000.0, -0.05);
// And beside it, standing behind us, what casts the other.
let it = title_shadow([
	[0.0, 96], [0.14, 92], [0.28, 104], [0.42, 96],
	[0.4, 116], [0.3, 124], [0.22, 120], [0.26, 132], [0.15, 128], [0.24, 142], [0.14, 150], [0.25, 154], [0.18, 168], [0.3, 158],
	[0.36, 160], [0.52, 160], [0.68, 156], [0.78, 146], [0.86, 124], [0.91, 92], [0.9, 44],
	[0.93, 36], [0.98, 70], [1.06, 150], [1.0, 52], [1.08, 112], [1.02, 28], [1.1, 48], [1.03, -2], [1.08, -40], [1.02, -60],
	[1.0, -96], [0.985, -112], [0.972, -102], [0.966, -92], [0.955, -78], [0.944, -106], [0.93, -88], [0.915, -96], [0.9, -74],
	[0.9, -84], [0.88, -128], [0.84, -172], [0.82, -194],
	[0.83, -232], [0.795, -224], [0.79, -264], [0.765, -230], [0.745, -267], [0.728, -226], [0.7, -250], [0.71, -213],
	[0.73, -196], [0.76, -160], [0.78, -112], [0.76, -88], [0.62, -68], [0.52, -54], [0.42, -66],
	[0.28, -60], [0.14, -54], [0.0, -64], [0.0, -36], [0.16, -26], [0.4, 16], [0.16, 58], [0.0, 66],
], [200.0, -320.0], 1600.0, -0.1);
let shadows = walker.copy();
shadows.append(staff);
shadows.append(it);
let dark = shadows.copy().intersect(patch);
floor.add(engraving::velvet(dark, TITLE_INK, 2.4), #{ covers: dark });
plate.add(floor);

// The arches, far to near, and between them what's in the hall: the far
// stream, falling into its light; past it a stream that falls up.
for k in [6, 5, 4, 3, 2, 1, 0] {
	let z = A[k];
	let arch = title_arch(z, TITLE_FACES[k]);
	if k == 6 {
		let end = new_canvas().add(engraving::velvet(shapes::closed(title_mouth(z + 0.1, 290.0)), TITLE_INK, 2.6));
		arch.canvas.add(end);
	}
	plate.add(arch.canvas, #{ covers: arch.covers });
	if k == 5 {
		// Between the fifth and sixth: up from the floor to a heap that
		// hangs from the soffit of the sixth.
		let foot = title_at(70.0, 520.0, 3.9);
		let top = title_at(70.0, -290.0, 4.1);
		plate.add(halls::stream(foot, top, 4.0, #{ seed: 21, splash: false, spread: 0.6, grains: 0.6, ink: "#a88250" }));
		let hang = shapes::closed([top + vec2(-16, 0), top + vec2(16, 0), top + vec2(3, 12), top + vec2(-4, 12)]);
		plate.add(halls::heap(hang, #{ gap: 2.0, grain: 2.6, edge: false, ink: "#a88250" }));
		plate.add(halls::splash(foot, 10.0, 22, #{ ink: "#a88250" }));
	}
	if k == 4 {
		// The fourth hall: a hole in its vault, and the sand through it.
		let foot = title_floor(-40.0, 1720.0);
		plate.add(halls::stream(title_at(-40.0, -400.0, title_depth(1720.0)), foot - vec2(0, 6), 8.0, #{ seed: 31, spread: 1.0 }));
		let mound = shapes::closed([foot + vec2(-34, 6), foot + vec2(-12, -10), foot + vec2(0, -14), foot + vec2(14, -9), foot + vec2(36, 6)]);
		plate.add(halls::heap(mound, #{ gap: 2.2, grain: 3.0 }));
	}
}

// In front of it all: sand through a hole behind us, falling past the
// near arch to the drift banked against its foot.
let crest = [vec2(150, 1104), vec2(240, 1060), vec2(330, 1086), vec2(470, 1112), vec2(640, 1108), vec2(780, 1090), vec2(900, 1070), vec2(1000, 1084), vec2(1060, 1100)];
let drift = shapes::closed(shapes::curve(crest + [vec2(1060, 1160), vec2(150, 1160)], 6));
let front = new_canvas();
front.add(halls::stream(vec2(244, 190), vec2(244, 1064), 9.0, #{ seed: 41, spread: 0.8 }));
front.add(halls::heap(drift, #{ gap: 5.0, grain: 3.4, light: vec2(0.2, -1), edge: false }));
front.add(new_polyline(shapes::curve(crest, 6)), inks::detail(TITLE_SAND, 1.4));
plate.add(front, #{ covers: drift });
leaves::place(leaf, plate, 10);

// The title over it.
let words = new_canvas();
for line in [["THE BLACK HALLS", 104.0, 62.0]] {
	let written = write_line(line[0], vec2(0, 0), leaves::title_hand(line[2], TITLE_INK));
	let b = written.bounds();
	words.add(written.translate_by(vec2(600, line[1]) - b.center));
	leaves::clear(leaf, new_rectangle(vec2(600, line[1]), b.max.x - b.min.x + 40, b.max.y - b.min.y + 24), 6);
}
leaf.figures.add(words);
common::jot(leaf, "Being the halls under the sand, drawn as I went through them, and the way, so that whoever finds this will know it, and not take it.", vec2(96, 1206), 1010, #{ size: 28, turn: -0.003 });
common::jot(leaf, "The light is behind me. There are two shadows.", vec2(330, 1300), 560, #{ size: 30, ink: common::rust(), turn: 0.01 });

journal_entry.add(common::bind(leaf, content("black_halls_first_draft"), #{}));

// ==== stair ====

// The stair: four flights round a black well, every step of them up, that
// comes out at its own foot. Sand pours onto it from a hole in the vault
// and runs down it for ever, and off its inner edge into the well. Two
// sets of tracks go round it: the traveller's, and a furrow with the rake
// of claws beside it, a flight behind.

seed(4201);

const STAIR_INK = common::ink();
const STAIR_SAND = common::sand();
const STAIR_RISE = 0.25;
fn STAIR_RUST() { common::rust() }

let leaf = halls::leaf("stair", 42, #{});
let v = halls::view(vec2(430, 330), 64.0);
let ring = halls::stair_ring(vec3(0, 0, 0), [[1, 0, 9], [0, 1, 9], [-1, 0, 3], [0, -1, 3]], STAIR_RISE, 4.6);
let n = ring.len();

// What lies on each tread: the traveller's prints along its inner half,
// the furrow along its outer, a little sand.
let way3 = |w| vec3(w[0], w[1], 0);
for (b, i) in ring {
	let prev = way3.call(ring[(i + n - 1) % n].way);
	let next = way3.call(b.way);
	let top = b.m.z + b.d.z;
	let mid = vec3(b.m.x + 0.5, b.m.y + 0.5, top);
	let inward = |w| vec3(-w.y, w.x, 0);
	let on = new_canvas();
	// Sand: a low drift, more on the treads below where the stream lands.
	let below = (5 - b.step + n) % n;
	let amount = if below <= 6 { 1.0 - below / 8.0 } else { 0.25 };
	if b.step != 5 {
		let c3 = mid + inward.call(next) * 0.12 + next * 0.05;
		let pts = [];
		for k in 0..14 {
			let a = 2.0 * PI() * k / 14.0;
			let r = 0.22 + 0.16 * amount + 0.05 * chance::either_way(42, i * 20 + k, 1);
			pts.push(halls::iso(v, c3 + vec3(a.cos() * r, a.sin() * r, 0)));
		}
		on.add(halls::heap(shapes::closed(shapes::loop_curve(pts, 4)), #{ gap: 5.0 - 2.0 * amount, grain: 3.5, edge: false }));
	}
	// The traveller: two prints a tread, round and up.
	let a = mid - prev * 0.5 + inward.call(prev) * 0.2;
	let c = mid + (inward.call(prev) + inward.call(next)) * 0.1;
	let e = mid + next * 0.5 + inward.call(next) * 0.2;
	let prints = halls::footsteps(v, [a, c, e], 0.5, 0.3);
	on.add(prints, inks::detail(STAIR_INK, 0.8));
	on.add(prints.hatch(1.6, #{ angle: 0.9 }), inks::fine(STAIR_INK, 0.7));
	// What follows: its furrow, and the rake of its claws.
	let fa = mid - prev * 0.5 - inward.call(prev) * 0.22;
	let fc = mid - (inward.call(prev) + inward.call(next)) * 0.11;
	let fe = mid + next * 0.5 - inward.call(next) * 0.22;
	let d = halls::drag(v, [fa, fc, fe], 0.34, #{ seed: i, reach: 1.0, start: 0.5, parity: i });
	on.add(d.furrow, inks::detail(STAIR_SAND, 1.3));
	on.add(d.claws, inks::contour(STAIR_INK, 0.9));
	b.after = on;
	ring[i] = b;
}

// The well: the faces that go down into it go black.
for (b, i) in ring {
	let top = b.m.z + b.d.z;
	if b.way[0] == 1 || b.step == 0 { b.gloom = #{ face: "left", from: top - 0.75, fade: 0.55 }; }
	if b.way[1] == -1 { b.gloom = #{ face: "right", from: top - 0.75, fade: 0.55 }; }
	ring[i] = b;
}

let plate = new_canvas();
let tower = halls::blocks_outline(v, ring);
// The hall's dark about it, thinning toward the light that falls with the
// sand, the stair kept bare of it.
let LIT = vec2(700, 330);
let shaft = shapes::closed([vec2(650, 130), vec2(752, 130), vec2(790, 470), vec2(612, 470)]);
let ground = halls::blob(vec2(600, 640), 540, 520, 7, 0.06);
plate.add(halls::dark(ground, LIT, #{ clear: 170.0, black: 640.0 }).keep_bare(tower.copy().offset(2.5)).keep_bare(shaft));
plate.add(halls::draw_blocks(v, ring, #{ ink: STAIR_INK }));
// Sand running off the inner edge of the treads into the well.
for k in [2, 4, 7] {
	let b = ring[k];
	let lip = halls::iso(v, vec3(b.m.x + 0.5, b.m.y + 1.0, b.m.z + b.d.z));
	plate.add(halls::stream(lip, lip + vec2(0, 70 + k * 8), 7.0, #{ seed: k, splash: false, spread: 1.2, grains: 0.4 }));
}

// The stream from the vault, the heap it makes where it lands.
let land = halls::iso(v, vec3(5.5, 0.5, 5 * STAIR_RISE));
let pile = halls::cone(v, vec3(5.5, 0.5, 5 * STAIR_RISE), 0.42, 0.34, vec3(0, 0, 1));
plate.add(halls::heap(pile, #{ gap: 3.2, grain: 4.0 }));
plate.add(halls::stream(vec2(land.x, 150), land - vec2(0, 10), 16.0, #{ seed: 3 }));

// Dunes over its foot, banked against it.
let crest = [vec2(70, 1010), vec2(200, 960), vec2(330, 990), vec2(470, 1000), vec2(640, 975), vec2(820, 1010), vec2(980, 950), vec2(1130, 985)];
let dune = shapes::closed(shapes::curve(crest + [vec2(1130, 1170), vec2(70, 1170)], 8));
let sands = new_canvas();
sands.add(halls::heap(dune, #{ gap: 7.0, grain: 3.0, light: vec2(-0.3, -1), edge: false }));
sands.add(halls::ripples(dune, #{ gap: 22.0, angle: 0.1, wave: 5.0, seed: 2 }), inks::fine(STAIR_SAND, 1.1));
sands.add(new_polyline(shapes::curve(crest, 8)), inks::detail(STAIR_SAND, 1.5));
plate.add(sands, #{ covers: dune });

leaves::place(leaf, plate, 10);

// The stair unrolled: twenty-four steps up, and an arrow from the top of
// the last back to the foot of the first.
let unrolled = new_canvas();
let EL = vec2(360, 1340);
let pts = [EL];
let p = EL;
for k in 0..24 {
	p = p + vec2(0, -4.5);
	pts.push(p);
	p = p + vec2(15.0, 0);
	pts.push(p);
}
unrolled.add(new_polyline(pts), inks::detail(STAIR_INK, 1.1));
unrolled.add(new_line(EL + vec2(-12, 0), p + vec2(14, 108)), inks::fine(STAIR_INK, 0.8));
let back = shapes::curve([p + vec2(10, -6), p + vec2(52, 30), p + vec2(20, 74), EL + vec2(150, 46), EL + vec2(-8, 12)], 8);
unrolled.add(new_polyline(back), inks::detail(STAIR_RUST(), 1.0));
unrolled.add(new_polyline([EL + vec2(4, 22), EL + vec2(-8, 12), EL + vec2(6, 4)]), inks::detail(STAIR_RUST(), 1.0));
for k in [0, 9, 18, 21] {
	unrolled.add(leaves::centred(`${k + 1}`, EL + vec2(k * 15.0 + 7.5, -k * 4.5 - 18.0), leaves::figures_hand(15.0, STAIR_INK)));
}
leaves::place(leaf, unrolled, 8);
common::jot(leaf, "Twenty-four up, and back where I began.", vec2(p.x + 70, 1262), 300, #{ size: 27, ink: STAIR_RUST(), turn: -0.01 });

common::jot(leaf, "The stair in the third hall. Four flights round a well, every step of them up: nine, nine, three and three.", vec2(90, 48), 1010, #{ size: 28, turn: -0.004 });
common::jot(leaf, "I have come round to the first step eleven times. There are other tracks on it, a flight behind mine, and they are fresher every time round.", vec2(80, 1400), 1040, #{ size: 27, turn: 0.004 });

journal_entry.add(common::bind(leaf, content("black_halls_first_draft"), #{}));

// ==== corner ====

// The hall where every wall is a floor: the inside of a corner, its floor
// and two walls each the ground of its own down. A stair on each, climbing
// away from it; sand falling onto each from its own sky and heaped there;
// footprints over the floor and on up a wall, and the furrow that follows
// them going up the other.

seed(4301);

const CORNER_INK = common::ink();
const CORNER_SAND = common::sand();
// The room: n by n by n, the corner at the origin.
const CORNER_N = 10.0;

let leaf = halls::leaf("corner", 43, #{});
let v = halls::view(vec2(600, 690), 44.0);
let plate = new_canvas();
let N = CORNER_N;
let O = vec3(0, 0, 0);
let X = vec3(1, 0, 0);
let Y = vec3(0, 1, 0);
let Z = vec3(0, 0, 1);

// The three grounds, each tiled, in the tone its face takes.
let grounds = [
	[halls::quad(v, O, X * N, Y * N), X, Y, 0.0],
	[halls::quad(v, O, Y * N, Z * N), Y, Z, 0.48],
	[halls::quad(v, O, X * N, Z * N), X, Z, 0.22],
];
let room = new_path();
for g in grounds { room.append(g[0]); }
let outline = halls::blob(vec2(600, 700), 520, 560, 3, 0.05);
let LIT = vec2(600, 700);
plate.add(halls::dark(outline, LIT, #{ clear: 380.0, black: 620.0 }).keep_bare(room.copy().offset(3.0)));
for g in grounds {
	plate.add(halls::toned(g[0], g[3], PI() / 2.0, #{}));
	let tiles = new_path();
	for k in 1..10 {
		tiles.append(new_line(halls::iso(v, g[1] * k), halls::iso(v, g[1] * k + g[2] * N)));
		tiles.append(new_line(halls::iso(v, g[2] * k), halls::iso(v, g[2] * k + g[1] * N)));
	}
	plate.add(tiles, halls::joint_pen(CORNER_INK, 0.8));
	plate.add(g[0], halls::edge_pen(CORNER_INK, 1.5));
}

// What lies on each ground: a stair, a heap under its stream, tracks.
let stairs = [];
for i in 0..4 {
	// on the floor, up toward the back;
	stairs.push(halls::block(vec3(6.0, 8.0 - i, 0.0), vec3(2.0, 1.0, 0.5 * (i + 1))));
	// on the wall at x = 0, standing out from it, up toward the floor;
	stairs.push(halls::block(vec3(0.0, 5.5, 7.0 - i), vec3(0.5 * (i + 1), 2.0, 1.0)));
	// on the wall at y = 0, standing out from it, up toward the left.
	stairs.push(halls::block(vec3(8.0 - i, 0.0, 5.0), vec3(1.0, 0.5 * (i + 1), 2.0)));
}
// Each world's sand: [where it heaps, its up, where it falls from]. On the
// floor from a hole far over; on the walls, off their stairs' top steps.
let worlds = [
	[vec3(3.0, 7.5, 0.0), Z, vec3(3.0, 7.5, 15.0)],
	[vec3(8.6, 5.4, 0.0), Z, vec3(8.05, 5.4, 2.0)],
	[vec3(0.0, 7.9, 4.5), X, vec3(2.0, 7.55, 4.5)],
	[vec3(5.5, 0.0, 7.4), Y, vec3(5.5, 2.0, 7.05)],
];
let tracks = new_canvas();
// The traveller: over the floor to the wall, and on up it.
let prints = halls::footsteps(v, [vec3(5.0, 9.6, 0.0), vec3(2.6, 6.4, 0.0), vec3(0.3, 4.6, 0.0)], 0.62, 0.42);
prints.append(halls::footsteps(v, [vec3(0.0, 4.4, 0.3), vec3(0.0, 4.0, 2.2), vec3(0.0, 4.4, 4.6), vec3(0.0, 3.8, 9.4)], 0.62, 0.42, X));
tracks.add(prints, inks::detail(CORNER_INK, 0.8));
tracks.add(prints.hatch(1.6, #{ angle: 0.9 }), inks::fine(CORNER_INK, 0.7));
// What follows: across the floor the other way, and up the other wall.
let f1 = halls::drag(v, [vec3(9.6, 4.6, 0.0), vec3(6.6, 3.0, 0.0), vec3(3.6, 1.2, 0.0), vec3(1.6, 0.25, 0.0)], 0.5, #{ seed: 3, reach: 1.3 });
let f2 = halls::drag(v, [vec3(1.2, 0.0, 0.3), vec3(1.6, 0.0, 3.4), vec3(1.0, 0.0, 6.0), vec3(1.8, 0.0, 9.6)], 0.5, #{ seed: 4, reach: 1.3, up: Y, parity: 1 });
for f in [f1, f2] {
	tracks.add(f.furrow, inks::detail(CORNER_SAND, 1.3));
	tracks.add(f.claws, inks::contour(CORNER_INK, 0.9));
}
plate.add(tracks);
plate.add(halls::draw_blocks(v, stairs, #{ ink: CORNER_INK, course: 0.0 }));
for (w, k) in worlds {
	let r = if k == 0 { 1.0 } else { 0.7 };
	let apex = w[0] + w[1] * (r * 0.8);
	plate.add(halls::heap(halls::cone(v, w[0], r, r * 0.8, w[1]), #{ gap: 2.2, grain: 3.4, light: vec2(0, -1) }));
	plate.add(halls::stream(halls::iso(v, w[2]), halls::iso(v, apex), if k == 0 { 7.0 } else { 5.0 }, #{ seed: 50 + k, splash: false, spread: 1.2, grains: 1.6 }));
}
leaves::place(leaf, plate, 10);

let words = write_line("WHERE THE SAND FALLS", vec2(0, 0), leaves::title_hand(40.0, CORNER_INK));
let b = words.bounds();
leaf.figures.add(words.translate_by(vec2(600, 82) - b.center));
leaves::clear(leaf, new_rectangle(vec2(600, 82), b.max.x - b.min.x + 40, b.max.y - b.min.y + 24), 6);
common::jot(leaf, "In the fifth hall every wall is a floor. Down is wherever the sand says.", vec2(110, 1262), 980, #{ size: 28, turn: -0.004 });
common::jot(leaf, "I walked up the wall to see. When I turned, the floor I had crossed stood up behind me like a wall, and my water ran out sideways.", vec2(90, 1372), 1020, #{ size: 27, turn: 0.004 });
common::jot(leaf, "And its furrow goes up the other.", vec2(640, 1478), 460, #{ size: 30, ink: common::rust(), turn: -0.012 });

journal_entry.add(common::bind(leaf, content("black_halls_first_draft"), #{}));

// ==== bridge ====

// The bridge over the pit: three beams, each lying on the one before it,
// closing on themselves. Sand pours onto it from the vault and runs off
// its edges into the dark; the traveller's prints go along two beams, and
// up the third the marks of something climbing it.

seed(4401);

const BRIDGE_INK = common::ink();
const BRIDGE_SAND = common::sand();
const BRIDGE_N = 7.0;

let leaf = halls::leaf("bridge", 44, #{});
let v = halls::view(vec2(480, 400), 76.0);
let n = BRIDGE_N;
let h = (n - 2.0) / 2.0;
let X = vec3(1.0, 0.0, 0.0);

// The beams: along x from the near corner, along y, and up, back to where
// it began; the upright one in two, its foot lying over the second beam
// and its head under the first.
let x_bar = halls::block(vec3(0.0, 0.0, 0.0), vec3(n, 1.0, 1.0));
let y_bar = halls::block(vec3(n - 1.0, 1.0, 0.0), vec3(1.0, n - 1.0, 1.0));
let low = halls::block(vec3(n - 1.0, n - 1.0, 1.0), vec3(1.0, 1.0, h));
let high = halls::block(vec3(n - 1.0, n - 1.0, 1.0 + h), vec3(1.0, 1.0, h));

// On the first beam: sand heaped under the stream from the vault, prints,
// and a fall of sand off its edge into the pit.
let on_x = new_canvas();
let pile = halls::cone(v, vec3(1.6, 0.5, 1.0), 0.42, 0.3, vec3(0.0, 0.0, 1.0));
let prints = halls::footsteps(v, [vec3(2.4, 0.5, 1.0), vec3(n - 0.5, 0.5, 1.0)], 0.6, 0.36);
on_x.add(prints, inks::detail(BRIDGE_INK, 0.8));
on_x.add(prints.hatch(1.6, #{ angle: 0.9 }), inks::fine(BRIDGE_INK, 0.7));
on_x.add(halls::stream(halls::iso(v, vec3(3.6, 1.0, 1.0)), halls::iso(v, vec3(3.6, 1.0, -8.6)), 6.0, #{ seed: 61, splash: false, spread: 2.0, grains: 0.8 }));
x_bar.after = on_x;
// On the second: the prints on round the corner, another fall.
let on_y = new_canvas();
let prints = halls::footsteps(v, [vec3(n - 0.5, 1.0, 1.0), vec3(n - 0.5, n - 1.4, 1.0)], 0.6, 0.36);
on_y.add(prints, inks::detail(BRIDGE_INK, 0.8));
on_y.add(prints.hatch(1.6, #{ angle: 0.9 }), inks::fine(BRIDGE_INK, 0.7));
on_y.add(halls::stream(halls::iso(v, vec3(n, 3.8, 1.0)), halls::iso(v, vec3(n, 3.8, -6.6)), 5.0, #{ seed: 62, splash: false, spread: 2.2, grains: 0.8 }));
y_bar.after = on_y;
// Up the third: claws, and nothing coming down.
for (b, k) in [low, high] {
	let z0 = b.m.z + 0.2;
	let z1 = b.m.z + b.d.z - 0.2;
	let marks = halls::drag(v, [vec3(n, n - 0.85, z0), vec3(n, n - 0.15, z1)], 0.42, #{ seed: 70 + k, reach: 0.75, start: 0.4, up: X, parity: k });
	b.after = new_canvas().add(marks.claws, inks::contour(BRIDGE_INK, 1.6));
	if k == 0 { low = b; } else { high = b; }
}

let plate = new_canvas();
let bridge = halls::blocks_outline(v, [x_bar, y_bar, low, high]);
let LIT = vec2(600, 260);
let shaft = shapes::closed([vec2(560, 150), vec2(640, 150), vec2(700, 420), vec2(520, 420)]);
let ground = halls::blob(vec2(620, 700), 560, 560, 11, 0.05);
plate.add(halls::dark(ground, LIT, #{ clear: 150.0, black: 600.0 }).keep_bare(bridge.copy().offset(2.5)).keep_bare(shaft));
// Far down in the pit, what's fallen.
let crest = [vec2(470, 1150), vec2(560, 1108), vec2(640, 1096), vec2(720, 1112), vec2(800, 1150)];
let dune = shapes::closed(shapes::curve(crest + [vec2(800, 1170), vec2(470, 1170)], 6));
let pit = new_canvas();
pit.add(halls::heap(dune, #{ gap: 4.0, grain: 2.6, edge: false, ink: "#6e5230" }));
plate.add(pit, #{ covers: dune });
// The stream from the vault onto the first beam.
plate.add(halls::stream(vec2(halls::iso(v, vec3(1.6, 0.5, 1.3)).x, 150.0), halls::iso(v, vec3(1.6, 0.5, 1.3)), 9.0, #{ seed: 63, splash: false, spread: 1.0 }));
// The beams, each over the one before.
halls::draw_faces(plate, v, high, ["top", "left", "right"], #{ ink: BRIDGE_INK });
halls::draw_faces(plate, v, x_bar, ["top", "left", "right"], #{ ink: BRIDGE_INK });
plate.add(halls::heap(pile, #{ gap: 2.2, grain: 3.4 }));
halls::draw_faces(plate, v, y_bar, ["top", "left", "right"], #{ ink: BRIDGE_INK });
halls::draw_faces(plate, v, low, ["left", "right"], #{ ink: BRIDGE_INK });
leaves::place(leaf, plate, 10);

common::jot(leaf, "The bridge over the pit in the sixth hall: three beams, and each one lies on the one before it.", vec2(90, 56), 1010, #{ size: 28, turn: -0.004 });
common::jot(leaf, "I crossed it three times and came off it where I got on. The sand runs off it into the pit, and I never heard it land.", vec2(80, 1262), 1040, #{ size: 27, turn: 0.004 });
common::jot(leaf, "Something climbs the third beam. Its marks go up, and none come down.", vec2(380, 1376), 700, #{ size: 30, ink: common::rust(), turn: -0.008 });

journal_entry.add(common::bind(leaf, content("black_halls_first_draft"), #{}));

// ==== plan ====

// The plan: the halls as the traveller walked them, drawn from above on
// squared paper, each with what's in it, measured in paces that don't
// agree, the way through dotted; and every way out of the seventh comes
// into the first. Crosses where it was heard.

seed(4501);

const PLAN_INK = common::ink();
const PLAN_SAND = common::sand();

fn plan_rect(x0, y0, x1, y1) { shapes::closed([vec2(x0, y0), vec2(x1, y0), vec2(x1, y1), vec2(x0, y1)]) }
fn plan_label(c, text, at, size) { c.add(leaves::centred(text, at, leaves::figures_hand(size, common::ink()))) }
// An arrow from a to b, its head `head` long.
fn plan_arrow(a, b, head) {
	let d = (b - a).normalized();
	let s = vec2(-d.y, d.x);
	new_path().append(new_line(a, b)).append(new_polyline([b - d * head + s * (head * 0.5), b, b - d * head - s * (head * 0.5)]))
}

let leaf = halls::leaf("plan", 45, #{ grit: 0.6 });
let map = new_canvas();

// Squared paper under it, in pencil.
let grid = new_path();
let gx = 120.0;
while gx <= 1080.0 { grid.append(new_line(vec2(gx, 170), vec2(gx, 1210))); gx += 40.0; }
let gy = 170.0;
while gy <= 1210.0 { grid.append(new_line(vec2(120, gy), vec2(1080, gy))); gy += 40.0; }
leaf.under.add(grid, inks::fine("rgba(110, 92, 70, 0.55)", 0.8));
leaves::clear(leaf, plan_rect(120.0, 150.0, 1080.0, 1210.0), 8);

// The halls and the ways between them, as one floor; the walls round it.
let rooms = [
	["I", 190.0, 230.0, 400.0, 400.0],
	["II", 520.0, 250.0, 1000.0, 370.0],
	["III", 790.0, 470.0, 1010.0, 690.0],
	["IV", 400.0, 500.0, 640.0, 720.0],
	["V", 400.0, 800.0, 640.0, 1040.0],
	["VI", 760.0, 810.0, 1040.0, 1060.0],
	["VII", 640.0, 1120.0, 1040.0, 1190.0],
];
let ways = [
	[270.0, 150.0, 310.0, 230.0], [120.0, 296.0, 190.0, 326.0], [400.0, 296.0, 520.0, 326.0],
	[885.0, 370.0, 915.0, 470.0], [640.0, 586.0, 790.0, 616.0], [505.0, 720.0, 535.0, 800.0],
	[640.0, 906.0, 760.0, 936.0], [885.0, 1060.0, 915.0, 1120.0], [1040.0, 1140.0, 1080.0, 1170.0],
];
let floor = new_path();
for r in rooms { floor.union(plan_rect(r[1], r[2], r[3], r[4])); }
for w in ways { floor.union(plan_rect(w[0], w[1], w[2], w[3])); }
let edge = plan_rect(120.0, 150.0, 1080.0, 1210.0);
floor.intersect(edge);
let walls = floor.copy().offset(13.0, #{ join: "miter" });
walls.subtract(floor);
walls.intersect(edge);
map.add(walls.hatch(2.6, #{ angle: 0.785 }), inks::fine(PLAN_INK, 1.0));
map.add(walls, inks::detail(PLAN_INK, 1.2));

// What's in them. I: where the sand came in.
let drift = shapes::closed(shapes::loop_curve([vec2(250, 236), vec2(330, 236), vec2(350, 280), vec2(300, 320), vec2(240, 300)], 5));
map.add(halls::heap(drift, #{ gap: 4.2, grain: 2.6, edge: false }));
plan_label(map, "IN", vec2(290, 130), 20.0);
// II: the hall of arches, its piers.
let piers = new_path();
let px = 572.0;
while px < 990.0 {
	piers.append(plan_rect(px - 7.0, 272.0, px + 7.0, 286.0)).append(plan_rect(px - 7.0, 334.0, px + 7.0, 348.0));
	px += 56.0;
}
map.add(inks::solid(piers, 2.0), inks::fill(PLAN_INK, 2.0));
plan_label(map, "60 PACES", vec2(760, 224), 15.0);
plan_label(map, "200 PACES", vec2(760, 400), 15.0);
// III: the stair, every flight of it up.
let ring = plan_rect(820.0, 500.0, 980.0, 660.0);
let well = plan_rect(860.0, 540.0, 940.0, 620.0);
map.add(ring, inks::detail(PLAN_INK, 1.0));
map.add(inks::solid(well.copy(), 2.4), inks::fill(PLAN_INK, 2.4));
let treads = new_path();
for k in 0..8 {
	let t = 820.0 + 20.0 * k;
	treads.append(new_line(vec2(t, 500), vec2(t, 540))).append(new_line(vec2(t + 20.0, 620), vec2(t + 20.0, 660)));
	treads.append(new_line(vec2(940, t), vec2(980, t))).append(new_line(vec2(820, t + 20.0), vec2(860, t + 20.0)));
}
map.add(treads, inks::fine(PLAN_INK, 0.9));
for a in [[vec2(840, 520), vec2(930, 520)], [vec2(960, 530), vec2(960, 620)], [vec2(950, 640), vec2(860, 640)], [vec2(840, 630), vec2(840, 540)]] {
	map.add(plan_arrow(a[0], a[1], 9.0), inks::detail(PLAN_INK, 1.0));
}
plan_label(map, "9", vec2(900, 486), 14.0);
plan_label(map, "9", vec2(996, 580), 14.0);
plan_label(map, "3", vec2(900, 678), 14.0);
plan_label(map, "3", vec2(804, 580), 14.0);
plan_label(map, "UP", vec2(900, 580), 13.0);
// IV: the hole in the vault, and the heap under it.
map.add(new_circle(vec2(520, 600), 36), inks::detail(PLAN_INK, 1.0));
let heap4 = shapes::closed(shapes::ellipse_points(vec2(520, 610), 52, 40, 24));
map.add(halls::heap(heap4, #{ gap: 3.4, grain: 2.6 }));
// V: three downs.
let c5 = vec2(520, 920);
map.add(plan_arrow(c5 + vec2(-20, 0), vec2(420, 920), 10.0), inks::detail(PLAN_INK, 1.1));
map.add(plan_arrow(c5 + vec2(0, 20), vec2(520, 1022), 10.0), inks::detail(PLAN_INK, 1.1));
map.add(new_circle(c5, 12), inks::detail(PLAN_INK, 1.1));
map.add(new_path().append(new_line(c5 + vec2(-8, -8), c5 + vec2(8, 8))).append(new_line(c5 + vec2(-8, 8), c5 + vec2(8, -8))), inks::detail(PLAN_INK, 1.0));
plan_label(map, "DOWN", vec2(462, 906), 12.0);
plan_label(map, "DOWN", vec2(560, 1000), 12.0);
plan_label(map, "DOWN", vec2(558, 902), 12.0);
// VI: the pit, the bridge over it.
let pit = shapes::closed(shapes::loop_curve([vec2(800, 850), vec2(990, 845), vec2(1010, 960), vec2(990, 1030), vec2(820, 1030), vec2(790, 950)], 5));
map.add(engraving::velvet(pit, PLAN_INK, 2.4));
let tri = shapes::closed([vec2(830, 880), vec2(980, 945), vec2(830, 1010)]);
let tri_band = tri.copy().offset(9.0, #{ join: "miter" });
tri_band.subtract(tri.copy().offset(-9.0, #{ join: "miter" }));
map.add(new_canvas().add(tri_band.hatch(3.0, #{ angle: 0.0 }), inks::fine(PLAN_INK, 0.8)).add(tri_band, inks::detail(PLAN_INK, 1.0)), #{ covers: tri_band });
// VII: the door at the end, and the way on out of it.
map.add(new_arc(vec2(1040, 1155), 30.0, 1.5708, 3.1416), inks::detail(PLAN_INK, 1.0));
plan_label(map, "?", vec2(690, 1155), 18.0);
plan_label(map, "TO I", vec2(1052, 1196), 13.0);
plan_label(map, "FROM VII", vec2(146, 276), 13.0);
// The halls' numbers.
for r in rooms {
	let at = if r[0] == "III" { vec2(r[3] - 26.0, r[2] + 24.0) } else if r[0] == "VI" { vec2(r[3] - 26.0, r[4] - 22.0) } else if r[0] == "VII" { vec2(r[1] + 26.0, r[2] + 22.0) } else { vec2(r[1] + 24.0, r[4] - 22.0) };
	plan_label(map, r[0], at, 20.0);
}

// The way I went, dotted, and on round.
let route = new_polyline([vec2(290, 160), vec2(290, 340), vec2(470, 311), vec2(870, 311), vec2(900, 420), vec2(900, 480), vec2(1000, 680), vec2(800, 676), vec2(800, 601), vec2(700, 601), vec2(560, 680), vec2(520, 760), vec2(470, 980), vec2(600, 921), vec2(700, 921), vec2(900, 830), vec2(1020, 960), vec2(900, 1090), vec2(800, 1160), vec2(1075, 1155)]);
let dots = new_path();
for p in route.points_along(220) { dots.append(new_circle(p.position, 1.6)); }
map.add(dots, inks::detail(PLAN_INK, 1.4));
// Where I heard it.
for at in [vec2(640, 340), vec2(440, 680), vec2(1000, 820), vec2(760, 1172)] {
	map.add(new_path().append(new_line(at + vec2(-9, -9), at + vec2(9, 9))).append(new_line(at + vec2(-9, 9), at + vec2(9, -9))), inks::contour(common::rust(), 1.6));
}
leaves::place(leaf, map, 6);

let words = write_line("THE HALLS AS I HAVE WALKED THEM", vec2(0, 0), leaves::title_hand(34.0, PLAN_INK));
let b = words.bounds();
leaf.figures.add(words.translate_by(vec2(600, 82) - b.center));
leaves::clear(leaf, new_rectangle(vec2(600, 82), b.max.x - b.min.x + 40, b.max.y - b.min.y + 24), 6);
common::jot(leaf, "Drawn as I walked it, and it cannot be drawn. Every way out of the seventh hall comes into the first.", vec2(90, 1276), 1020, #{ size: 28, turn: -0.003 });
common::jot(leaf, "Where I have marked a cross, I heard it. They are closer every time round.", vec2(300, 1394), 760, #{ size: 30, ink: common::rust(), turn: 0.008 });

journal_entry.add(common::bind(leaf, content("black_halls_first_draft"), #{}));

// ==== maw ====

// The way on from the sixth hall: a door in a wall of dressed stone, and
// steps going down through it into the dark. The door's dark is the shape
// of a head, jaws wide, and a light where its eye would be, sand running
// from it. Footprints in the drift go down the steps.

seed(4601);

const MAW_INK = common::ink();
const MAW_SAND = common::sand();

let leaf = halls::leaf("maw", 46, #{});
let plate = new_canvas();

// The door: smooth runs of its edge and, between the jaws, the teeth.
let head = [];
head += shapes::curve([vec2(440, 1090), vec2(420, 990), vec2(380, 900), vec2(300, 852), vec2(226, 816)], 5);
head += [vec2(250, 790), vec2(268, 752), vec2(290, 784), vec2(320, 744), vec2(345, 774), vec2(376, 738), vec2(400, 762), vec2(432, 728), vec2(456, 744), vec2(492, 714), vec2(526, 694)];
head += [vec2(482, 688), vec2(456, 724), vec2(430, 680), vec2(400, 716), vec2(376, 672), vec2(346, 710), vec2(318, 664), vec2(290, 702), vec2(262, 654), vec2(238, 686), vec2(214, 650)];
head += shapes::curve([vec2(196, 636), vec2(214, 600), vec2(282, 592), vec2(302, 574), vec2(332, 580), vec2(402, 534), vec2(470, 470), vec2(506, 444), vec2(562, 390), vec2(650, 312), vec2(742, 300), vec2(822, 340), vec2(866, 420), vec2(860, 520), vec2(846, 602), vec2(872, 722), vec2(896, 862), vec2(916, 982), vec2(926, 1090)], 5);
let door = shapes::closed(head);
let eye = vec2(548, 468);

// The wall: ashlar, lit from in front, the door cut through it.
let wall = shapes::closed([vec2(150, 170), vec2(1050, 170), vec2(1050, 1090), vec2(150, 1090)]);
let face = wall.copy();
face.subtract(door);
plate.add(halls::toned(face, 0.16, 0.0, #{}));
let joints = new_path();
let y = 170.0;
let row = 0;
while y < 1090.0 {
	if y > 170.0 { joints.append(new_line(vec2(150, y), vec2(1050, y))); }
	let x = 150.0 + if row % 2 == 0 { 0.0 } else { 70.0 } + 140.0;
	while x < 1050.0 {
		joints.append(new_line(vec2(x, y), vec2(x, min(y + 46.0, 1090.0))));
		x += 140.0;
	}
	y += 46.0;
	row += 1;
}
joints.erase_inside(door);
plate.add(joints, halls::joint_pen(MAW_INK, 1.0));
// Its stones worn round the door, darker toward it.
plate.add(halls::toned(door.copy().offset(16.0).subtract(door.copy()), 0.42, 0.9, #{}));
plate.add(wall, halls::edge_pen(MAW_INK, 1.4));

// Through it: the dark, the steps going down into it, the light at the eye
// and the sand running from it.
let inside = new_canvas();
inside.add(engraving::velvet(door, MAW_INK, 2.4));
let steps = new_canvas();
let treads = [[1062.0, 1090.0, 0.0], [1036.0, 1054.0, 26.0], [1014.0, 1028.0, 46.0], [996.0, 1007.0, 62.0], [982.0, 990.0, 74.0], [971.0, 977.0, 83.0]];
for (t, k) in treads {
	let tread = shapes::closed([vec2(420 + t[2], t[0]), vec2(930 - t[2], t[0]), vec2(930 - t[2], t[1]), vec2(420 + t[2], t[1])]);
	tread.intersect(door);
	steps.add(halls::toned(tread, 0.25 + 0.12 * k, 0.0, #{}));
	steps.add(new_line(vec2(420 + t[2], t[0]), vec2(930 - t[2], t[0])).erase_outside(door), halls::edge_pen(MAW_INK, 1.2 - 0.12 * k));
	let drift = shapes::closed(shapes::ellipse_points(vec2(560 + 40 * k, (t[0] + t[1]) / 2.0), 60 - 7 * k, (t[1] - t[0]) * 0.35, 18));
	steps.add(halls::heap(drift, #{ gap: 2.4, grain: 2.6, edge: false }));
	inside.keep_bare(tread);
}
plate.add(inside, #{ covers: door });
plate.add(steps);
let glint = new_canvas();
glint.add(new_circle(eye, 7.0), inks::detail(MAW_SAND, 1.6));
glint.add(halls::stream(eye + vec2(0, 6), vec2(eye.x + 6.0, 964.0), 5.0, #{ seed: 81, splash: true, spread: 1.6, grains: 0.8 }));
plate.add(glint);
plate.add(door, halls::edge_pen(MAW_INK, 1.6));

// The drift in front of it, and the prints down into it.
let crest = [vec2(150, 1104), vec2(300, 1094), vec2(420, 1100), vec2(560, 1092), vec2(700, 1098), vec2(860, 1092), vec2(1050, 1102)];
let drift = shapes::closed(shapes::curve(crest + [vec2(1050, 1190), vec2(150, 1190)], 6));
let fore = new_canvas();
fore.add(halls::heap(drift, #{ gap: 6.0, grain: 3.0, light: vec2(0, -1), edge: false }));
fore.add(halls::ripples(drift, #{ gap: 18.0, angle: 0.04, wave: 3.0, seed: 6 }), inks::fine(MAW_SAND, 1.0));
let prints = new_path();
let k = 0;
for p in [[vec2(612, 1182), vec2(-0.32, -1.0)], [vec2(650, 1160), vec2(-0.2, -1.0)], [vec2(616, 1138), vec2(-0.12, -1.0)], [vec2(648, 1118), vec2(-0.04, -1.0)], [vec2(622, 1100), vec2(0.0, -1.0)]] {
	let at = p[0];
	let way = p[1].normalized();
	let side = vec2(-way.y, way.x);
	let s = 15.0 - k * 1.2;
	let sole = [];
	for j in 0..12 {
		let a = 2.0 * PI() * j / 12.0;
		sole.push(at + way * (s * 0.2 + a.cos() * s * 0.5) + side * (a.sin() * s * 0.24));
	}
	prints.append(shapes::closed(sole));
	prints.append(new_circle(at - way * (s * 0.55), s * 0.2));
	k += 1;
}
fore.add(prints, inks::detail(MAW_INK, 0.9));
fore.add(prints.hatch(1.5, #{ angle: 0.9 }), inks::fine(MAW_INK, 0.7));
plate.add(fore, #{ covers: drift });
leaves::place(leaf, plate, 10);

common::jot(leaf, "The way on from the sixth hall: a door, and steps going down.", vec2(110, 66), 980, #{ size: 29, turn: -0.004 });
common::jot(leaf, "There are tracks going down the steps already. They are mine. I have not gone down them yet.", vec2(90, 1228), 1020, #{ size: 28, turn: 0.004 });
common::jot(leaf, "I thought it was a door.", vec2(420, 1352), 420, #{ size: 36, ink: common::rust(), turn: -0.012 });

journal_entry.add(common::bind(leaf, content("black_halls_first_draft"), #{}));

// ==== last ====

// The last page: looking back up the steps from below, to the door's
// light. The traveller's prints come down the steps, none go up; and down
// the steps from beside the door, out of sight, a shadow reaches. Sand
// pours over the top step and drifts across the foot of the page, over
// the writing. The notes in a failing hand.

seed(4701);

const LAST_INK = common::ink();
const LAST_SAND = common::sand();

let leaf = halls::leaf("last", 47, #{ grit: 2.2, stains: 5, tide: 1 });
let plate = new_canvas();
let frame = shapes::closed([vec2(150, 160), vec2(1050, 160), vec2(1050, 1010), vec2(150, 1010)]);

// The door, from inside: the head turned the other way, lit.
let shape = [];
shape += shapes::curve([vec2(440, 1090), vec2(420, 990), vec2(380, 900), vec2(300, 852), vec2(226, 816)], 5);
shape += [vec2(250, 790), vec2(268, 752), vec2(290, 784), vec2(320, 744), vec2(345, 774), vec2(376, 738), vec2(400, 762), vec2(432, 728), vec2(456, 744), vec2(492, 714), vec2(526, 694)];
shape += [vec2(482, 688), vec2(456, 724), vec2(430, 680), vec2(400, 716), vec2(376, 672), vec2(346, 710), vec2(318, 664), vec2(290, 702), vec2(262, 654), vec2(238, 686), vec2(214, 650)];
shape += shapes::curve([vec2(196, 636), vec2(214, 600), vec2(282, 592), vec2(302, 574), vec2(332, 580), vec2(402, 534), vec2(470, 470), vec2(506, 444), vec2(562, 390), vec2(650, 312), vec2(742, 300), vec2(822, 340), vec2(866, 420), vec2(860, 520), vec2(846, 602), vec2(872, 722), vec2(896, 862), vec2(916, 982), vec2(926, 1090)], 5);
let door_pts = [];
for p in shape { door_pts.push(vec2(600.0 - (p.x - 561.0) * 0.4, 520.0 + (p.y - 1090.0) * 0.4)); }
let door = shapes::closed(door_pts);

// The steps: nine, coming down toward us, wider and deeper each.
let steps = [];
let y = 520.0;
let w = 112.0;
for k in 0..9 {
	let g = 1.2 ** k;
	let tread = shapes::closed([vec2(600 - w, y), vec2(600 + w, y), vec2(600 + w * 1.08, y + 10.0 * g), vec2(600 - w * 1.08, y + 10.0 * g)]);
	let y1 = y + 10.0 * g;
	let w1 = w * 1.08;
	let riser = shapes::closed([vec2(600 - w1, y1), vec2(600 + w1, y1), vec2(600 + w1, y1 + 15.0 * g), vec2(600 - w1, y1 + 15.0 * g)]);
	steps.push(#{ tread: tread, riser: riser, front: y1, w: w1, g: g });
	y = y1 + 15.0 * g;
	w = w1 * 1.06;
}
let stair = new_path();
for s in steps { stair.append(s.tread.copy()).append(s.riser.copy()); }

// The dark of the stairwell, all round.
let dark = frame.copy();
plate.add(engraving::velvet(dark, LAST_INK, 2.6).keep_bare(door.copy().offset(1.0)).keep_bare(stair.copy().offset(1.0)));
// The door's light, and the stone of its edge.
plate.add(door, halls::edge_pen(LAST_INK, 1.4));
// The steps: treads lit from the door, risers dark.
for (s, k) in steps {
	plate.add(halls::toned(s.tread, 0.1 + 0.04 * k, 0.0, #{}));
	plate.add(halls::toned(s.riser, 0.7, PI() / 2.0, #{}));
	plate.add(new_line(vec2(600 - s.w, s.front), vec2(600 + s.w, s.front)), halls::edge_pen(LAST_INK, 1.0 + 0.08 * k));
}
// The shadow from beside the door, down the steps toward us: what stands
// there, out of sight, reaching.
let reach = shapes::closed(shapes::loop_curve([
	vec2(660, 522), vec2(700, 524), vec2(704, 560), vec2(690, 610), vec2(676, 680), vec2(660, 740),
	vec2(650, 800), vec2(664, 860), vec2(640, 870), vec2(630, 830), vec2(612, 900), vec2(598, 892), vec2(604, 830),
	vec2(576, 884), vec2(562, 870), vec2(592, 800), vec2(552, 830), vec2(544, 812), vec2(600, 740), vec2(628, 650), vec2(644, 580),
], 4));
let cast = reach.copy();
cast.intersect(stair);
plate.add(engraving::velvet(cast, LAST_INK, 2.2), #{ covers: cast });
// My prints, coming down; none going up.
let prints = new_path();
for (s, k) in steps {
	if k < 1 { continue; }
	let side = if k % 2 == 0 { 1.0 } else { -1.0 };
	let at = vec2(560.0 + side * s.w * 0.14, s.front - 5.0 * s.g);
	let size = 7.0 * s.g;
	let sole = [];
	for j in 0..12 {
		let a = 2.0 * PI() * j / 12.0;
		sole.push(at + vec2(a.sin() * size * 0.26, (0.2 + a.cos() * 0.45) * size * 0.5));
	}
	prints.append(shapes::closed(sole)).append(new_circle(at - vec2(0, size * 0.36), size * 0.12));
}
plate.add(prints, inks::detail(LAST_INK, 0.9));
plate.add(prints.hatch(1.4, #{ angle: 0.9 }), inks::fine(LAST_INK, 0.7));
// Sand over the top step, and running down.
for (x, k) in [560.0, 600.0, 646.0] {
	plate.add(halls::stream(vec2(x, 524), vec2(x + 6.0 * k - 6.0, 560.0 + 40.0 * k), 5.0, #{ seed: 90 + k, splash: false, spread: 1.4, grains: 0.8 }));
}
plate.add(frame, halls::edge_pen(LAST_INK, 1.4));
leaves::place(leaf, plate, 10);

common::jot(leaf, "Day ten. I went down.", vec2(140, 60), 900, #{ size: 34, turn: -0.02, hand: common::failing_hand(34.0, LAST_INK) });
common::jot(leaf, "It is on the steps above me. I can hear the sand moving under it. The water is gone.", vec2(100, 1052), 1000, #{ size: 32, turn: 0.012, hand: common::failing_hand(32.0, LAST_INK) });
common::jot(leaf, "A flight behind is a flight ahead. It was never following me.", vec2(260, 1196), 700, #{ size: 34, turn: -0.03, hand: common::failing_hand(34.0, common::rust()) });
common::jot(leaf, "Whoever finds this, do not come down the", vec2(96, 1296), 1040, #{ size: 34, turn: 0.025, hand: common::failing_hand(34.0, LAST_INK) });

// The drift over the foot of the page, over the writing.
let crest = [vec2(-20, 1420), vec2(180, 1392), vec2(400, 1366), vec2(620, 1310), vec2(820, 1290), vec2(1000, 1250), vec2(1220, 1236)];
let drift = shapes::closed(shapes::curve(crest + [vec2(1220, 1620), vec2(-20, 1620)], 8));
let sand = new_canvas();
sand.add(halls::heap(drift, #{ gap: 4.6, grain: 3.2, light: vec2(0.3, -1), edge: false }));
sand.add(halls::ripples(drift, #{ gap: 26.0, angle: -0.12, wave: 4.0, seed: 9 }), inks::fine(LAST_SAND, 1.1));
sand.add(new_polyline(shapes::curve(crest, 8)), inks::detail(LAST_SAND, 1.5));
journal_entry.add(common::bind(leaf, content("black_halls_first_draft"), #{ buried: #{ canvas: sand, shape: drift } }));
