// The crystals. What was in the choir's mouths when they were found, kept
// in her mother's specimen tray on black velvet, a piece to a box, read
// as they lie: each piece three points of glass growing from its stone,
// and in each point a moon (steiner_triples: a letter is three of the
// thirteen moons, the k-th moon of the title page's ring point k; three of
// one moon is the silence between words). The twenty-fourth box is empty,
// and labelled for her own.

import "lib/inks" as inks;
import "lib/chance" as chance;
import "lib/shapes" as shapes;
import "lib/leaves" as leaves;
import "lib/engraving" as engraving;
import "lib/moonwater" as mw;

const INK = mw::ink();
const TEAL = mw::teal();
const BLOOD = mw::blood();
seed(8101);

let puzzle = chain("moonwater");
let secrets = puzzle.run();
let points = secrets.get("crystals.points").value();
let pieces = points.len() / 3;

// A point of glass `len` long from `at` along `way`, `half` its half
// width: a six-sided prism seen from the side, its tip cut off-centre.
// Gives #{ shape, faces, axis }: the outline, the lines of its faces, and
// the way along it.
fn crystal_spire(at, way, len, half) {
	let across = vec2(-way.y, way.x);
	let shape = shapes::closed([at - across * half, at + way * len * 0.74 - across * half, at + way * len + across * half * 0.18,
		at + way * len * 0.7 + across * half, at + across * half]);
	let faces = new_path()
		.append(new_polyline([at - across * half * 0.42, at + way * len * 0.735 - across * half * 0.42, at + way * len + across * half * 0.18]))
		.append(new_polyline([at + across * half * 0.36, at + way * len * 0.71 + across * half * 0.36, at + way * len + across * half * 0.18]));
	#{ shape: shape, faces: faces, across: across }
}

let leaf = mw::leaf("crystals", 81, #{ stains: 2 });
mw::heading(leaf, "THE GLASS", vec2(600, 88), 64.0);
mw::jot(leaf, "What was in their mouths when they were found. I keep it in my mother's tray, on her velvet, as she kept her pins: a piece to a box. Each piece has three points, and a moon in each, and it sings if you breathe on it.", vec2(100, 122), 1000, #{ size: 25.0, turn: 0.002 });

// ---- the tray ----

let TX0 = 100.0;
let TX1 = 1100.0;
let TY0 = 236.0;
let TY1 = 1270.0;
let RIM = 30.0;
let SLAT = 8.0;
let COLS = 6;
let ROWS = 4;
let IX0 = TX0 + RIM;
let IY0 = TY0 + RIM;
let BW = (TX1 - TX0 - 2.0 * RIM - (COLS - 1) * SLAT) / COLS;
let BH = (TY1 - TY0 - 2.0 * RIM - (ROWS - 1) * SLAT) / ROWS;

let moons = symbol_set("drowned_moons", #{ phases: 13, ink: TEAL });
let velvet = new_canvas();
let glass = new_canvas();
let stones = new_canvas();
let tags = new_canvas();
for b in 0..(COLS * ROWS) {
	let col = b % COLS;
	let row = b / COLS;
	let c = vec2(IX0 + col * (BW + SLAT) + BW / 2.0, IY0 + row * (BH + SLAT) + BH / 2.0);
	let box_shape = new_rectangle(c, BW, BH);
	let bare = new_path();
	// Its tag, at the foot of the box: its number, or hers.
	let tag_at = c + vec2(0, BH / 2.0 - 22.0);
	let tag = shapes::closed([tag_at + vec2(-24, -11), tag_at + vec2(24, -11), tag_at + vec2(24, 11), tag_at + vec2(-24, 11)]);
	bare.append(tag);
	tags.add(tag, inks::detail(INK, 1.0));
	tags.add(new_circle(tag_at + vec2(-17, 0), 2.2), inks::fine(INK, 0.7));
	if b < pieces {
		tags.add(leaves::centred((b + 1).to_string(), tag_at + vec2(4, 0), leaves::figures_hand(17.0, INK)));
		// The stone it grew on.
		let base = c + vec2(0, BH / 2.0 - 64.0);
		let lump = [];
		for j in 0..24 {
			let a = 2.0 * PI() * j / 24.0;
			let r = 1.0 + 0.16 * chance::either_way(81, b * 40 + j, 1);
			lump.push(base + vec2(a.cos() * 56.0 * r, a.sin() * 17.0 * r + (if a.sin() < 0.0 { -4.0 } else { 0.0 })));
		}
		let stone = shapes::closed(lump);
		bare.append(stone);
		stones.add(stone, inks::detail(INK, 1.0));
		stones.add(engraving::shade(stone, 2.0, #{ angle: [0.5], roughness: 0.6, lit: vec2(-14, -8) }), inks::fine(INK, 0.7));
		// Its three points, the middle in front, each with its moon.
		// Each grown its own way: the whole piece leaning a little, its
		// points longer or shorter.
		let tilt = 0.09 * chance::either_way(82, b, 6);
		let lean = 0.1 + 0.05 * chance::either_way(82, b, 1);
		let ways = [shapes::polar(-PI() / 2.0 - lean - 0.04 + tilt), shapes::polar(-PI() / 2.0 + 0.03 * chance::either_way(82, b, 2) + tilt), shapes::polar(-PI() / 2.0 + lean + tilt)];
		let feet = [base + vec2(-40, -4).rotated(tilt), base + vec2(2, 0), base + vec2(42, -4).rotated(tilt)];
		let lens = [108.0 + 22.0 * chance::either_way(82, b, 3), 148.0 + 18.0 * chance::either_way(82, b, 4), 104.0 + 22.0 * chance::either_way(82, b, 5)];
		let spires = [];
		for j in 0..3 { spires.push(crystal_spire(feet[j], ways[j], lens[j], 20.0)); }
		let front = spires[1].shape;
		for j in [0, 2, 1] {
			let s = spires[j];
			bare.append(s.shape);
			let at = feet[j] + ways[j] * lens[j] * (if j == 1 { 0.52 } else { 0.56 });
			let moon_hole = new_circle(at, 17);
			let lines = s.faces.copy().erase_inside(moon_hole);
			let dim = engraving::shade(s.shape, 2.2, #{ angle: [ways[j].angle()], roughness: 0.4, lit: -s.across * 27.0 }).erase_inside(moon_hole);
			if j != 1 {
				lines.erase_inside(front, #{ fill_rule: "nonzero" });
				dim.erase_inside(front, #{ fill_rule: "nonzero" });
			}
			glass.add(dim, inks::fine(INK, 0.6));
			glass.add(lines, inks::fine(INK, 0.8));
			glass.add(if j != 1 { s.shape.copy().erase_inside(front, #{ fill_rule: "nonzero" }) } else { s.shape }, inks::contour(INK, 1.2));
			glass.add(write_at(moons.text([points[b * 3 + j]]), at, #{ type: #{ glyph_scale: 31.0 } }));
		}
	} else {
		tags.add(leaves::centred("mine", tag_at + vec2(5, -1), leaves::note_hand(17.0, BLOOD)));
	}
	engraving::mass(velvet, box_shape, bare, INK, 1.1);
}

// The tray's wood: its rim, grained, mitred at the corners, and the
// slats between the boxes; on its front, a brass plate for its name.
let wood = new_canvas();
let outer = new_rectangle(vec2((TX0 + TX1) / 2.0, (TY0 + TY1) / 2.0), TX1 - TX0, TY1 - TY0);
let inner = new_rectangle(vec2((TX0 + TX1) / 2.0, (TY0 + TY1) / 2.0), TX1 - TX0 - 2.0 * RIM, TY1 - TY0 - 2.0 * RIM);
wood.add(outer, inks::contour(INK, 2.4));
wood.add(inner, inks::contour(INK, 1.6));
for q in [[vec2(TX0, TY0), vec2(IX0, IY0)], [vec2(TX1, TY0), vec2(TX1 - RIM, IY0)], [vec2(TX0, TY1), vec2(IX0, TY1 - RIM)], [vec2(TX1, TY1), vec2(TX1 - RIM, TY1 - RIM)]] {
	wood.add(new_line(q[0], q[1]), inks::detail(INK, 1.0));
}
let grain = new_path();
for k in 0..7 {
	let o = 4.0 + k * 3.6;
	let wob = |t, j| 1.4 * (t * 0.021 + j * 1.7 + k).sin();
	grain.append(new_polyline(shapes::steps(60, |j| { let x = TX0 + 4.0 + (TX1 - TX0 - 8.0) * j / 60.0; vec2(x, TY0 + o + wob.call(x, 1)) })));
	grain.append(new_polyline(shapes::steps(60, |j| { let x = TX0 + 4.0 + (TX1 - TX0 - 8.0) * j / 60.0; vec2(x, TY1 - o + wob.call(x, 2)) })));
	grain.append(new_polyline(shapes::steps(60, |j| { let y = TY0 + 4.0 + (TY1 - TY0 - 8.0) * j / 60.0; vec2(TX0 + o + wob.call(y, 3), y) })));
	grain.append(new_polyline(shapes::steps(60, |j| { let y = TY0 + 4.0 + (TY1 - TY0 - 8.0) * j / 60.0; vec2(TX1 - o + wob.call(y, 4), y) })));
}
let plate_at = vec2(600, TY1 - RIM / 2.0);
let plate = new_rectangle(plate_at, 230, 26);
wood.add(grain.erase_inside(plate), inks::fine(INK, 0.7));
let slats = new_path();
for col in 1..COLS {
	let x = IX0 + col * (BW + SLAT) - SLAT;
	slats.append(new_line(vec2(x, IY0), vec2(x, TY1 - RIM))).append(new_line(vec2(x + SLAT, IY0), vec2(x + SLAT, TY1 - RIM)));
}
for row in 1..ROWS {
	let y = IY0 + row * (BH + SLAT) - SLAT;
	slats.append(new_line(vec2(IX0, y), vec2(TX1 - RIM, y))).append(new_line(vec2(IX0, y + SLAT), vec2(TX1 - RIM, y + SLAT)));
}
wood.add(slats, inks::detail(INK, 0.9));
wood.add(plate, inks::contour(INK, 1.3));
wood.add(new_circle(plate_at + vec2(-104, 0), 2.5), inks::detail(INK, 0.9));
wood.add(new_circle(plate_at + vec2(104, 0), 2.5), inks::detail(INK, 0.9));
wood.add(leaves::centred("the Mere's glass", plate_at + vec2(0, -1), leaves::note_hand(19.0, INK)));

leaf.figures.add(velvet).add(stones).add(glass).add(tags).add(wood);
leaves::clear(leaf, new_rectangle(vec2((TX0 + TX1) / 2.0, (TY0 + TY1) / 2.0), TX1 - TX0 + 20, TY1 - TY0 + 20), 0);

mw::jot(leaf, "Count each piece by the year's thirteen moons, in the order of the ring: A is the first, second and fifth; B the second, third and sixth; and so on, a moon on for each letter, round past the thirteenth to the first again. N is the first, third and eighth, and on from there alike. Three of one moon is the silence between words. Read them as they lie, the boxes in their order.", vec2(80, 1296), 1040, #{ size: 25.0, turn: -0.002 });

mw::folio(leaf, 8);
journal_entry.add(mw::bind(leaf));
