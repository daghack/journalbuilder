// Tell the Bees: a year's end of a bee-keeper's daybook. When somebody in
// the house dies the bees have to be told. She can't, so she tells them
// something else, and they go to find out. Each page is a thing of theirs:
// a hive wound out of what she said to it, a comb with her torn page put
// away in its cells, the dark they dance in, a map of where she has looked,
// a man made of them, and what they'd done for him. It's in Event 22's hands
// and inks, and has its eyes, ribbon, struck names, scribbles, snakes and
// water, each put to some other use. What's hidden, and how,
// is in lib/tell_the_bees_story, and checks/tell_the_bees reads it back.
import "lib/tell_the_bees" as bees;
import "lib/tell_the_bees_story" as story;
import "lib/one_too_many" as otm;

const W = 1400.0;
const H = 1900.0;
const MARGIN = 120.0;

fn leaf(name, size, drawn, k) { bees::soaked(new_page(#{ name: name, size: size }).add(drawn), k) }

// ---- one: telling them ----
//
// What she said, wound up into a skep as straw is, coil on coil; the door
// key; and a few of them come out to listen.

seed(100);
let one = new_canvas();
let rule = write_block(story::RULE, vec2(100.0, 140.0), 1200.0, bees::hand(51.0, 0.98, 0.0));
one.add(rule.canvas.commit_to_editor("one.rule"));

const SKEP_FOOT = vec2(640.0, 1620.0);
const SKEP_WIDE = 970.0;
const SKEP_TALL = 985.0;
const COILS = 9;
// How far out the hive comes, `t` of the way up it.
fn dome(t) { global::SKEP_WIDE / 2.0 * (1.0 - (t * 0.965) ** 2.7) ** 0.5 }
// The rope's middle, coil `i` from the foot: sagging, as it goes round.
fn coil(i, up) {
	let t = (i + 0.5 + up) / global::COILS;
	let wide = dome(t.min(1.0));
	let y = global::SKEP_FOOT.y - global::SKEP_TALL * t;
	let sag = 46.0 * wide / global::SKEP_WIDE * 2.0;
	let points = [];
	for n in 0..=12 {
		let x = -1.0 + n / 6.0;
		points.push(vec2(global::SKEP_FOOT.x + wide * x, y + sag * (1.0 - x * x) - sag * 0.4));
	}
	new_curve(points)
}
let straw = new_canvas();
for n in 0..COILS {
	// From the top: the first words go in at the crown.
	let i = COILS - 1 - n;
	seed(110 + i);
	let tall = SKEP_TALL / COILS;
	let rope = new_tube(coil(i, 0.0), tall * 0.98, #{ caps: "round" });
	straw.add(rope.flood(#{ color: "rgba(206, 150, 52, 0.42)" }, #{ texture: "wash", ragged: 2.0 }));
	// Straws, run along it, more at its under side.
	let strands = new_path();
	for up in [-0.44, -0.38, -0.31, -0.22, 0.3, 0.4] {
		strands.append(coil(i, up + random_range(-0.02, 0.02)).dashed(random_range(60.0, 190.0), random_range(10.0, 60.0)));
	}
	straw.add(strands, bees::line("rgba(122, 74, 20, 0.65)", 1.1));
	straw.add(coil(i, -0.5), bees::line(bees::INK, 2.6));
	// The bramble that binds each coil to the last.
	let bound = new_path();
	let under = coil(i, -0.5);
	let long = under.length();
	let at = 24.0 + (i % 2) * 34.0;
	while at < long - 16.0 {
		let p = under.point_at(at).position;
		bound.append(new_curve([p + vec2(-9.0, -tall * 0.2), p + vec2(2.0, 0.0), p + vec2(9.0, tall * 0.17)]));
		at += 68.0;
	}
	straw.add(bound, bees::line("#5b3512", 2.8));
}
// The loop at its crown, to lift it by.
let crown = coil(COILS - 1, 0.5).bounds().center;
let loop_at = new_tube([crown + vec2(-74.0, 6.0), crown + vec2(-46.0, -56.0), crown + vec2(46.0, -56.0), crown + vec2(74.0, 6.0)], 34.0, #{ caps: "round" });
straw.add(loop_at.flood(#{ color: "rgba(206, 150, 52, 0.5)" }, #{ texture: "wash", ragged: 2.0 })).add(loop_at, bees::line(bees::INK, 2.0));
one.add(straw.commit_to_editor("one.straw"));
one.add(bees::key(vec2(600.0, 500.0), 230.0, 1.72).commit_to_editor("one.key"));
// The door, low in the middle, and the words kept off it.
let door = new_curve([SKEP_FOOT + vec2(-122.0, 26.0), SKEP_FOOT + vec2(-112.0, -100.0), SKEP_FOOT + vec2(0.0, -168.0), SKEP_FOOT + vec2(112.0, -100.0), SKEP_FOOT + vec2(122.0, 26.0)]);
door.line_to(SKEP_FOOT + vec2(-122.0, 26.0));
let told_hand = bees::hand(70.0, 1.0, 0.0);
told_hand.remove("spans");
told_hand.style.baseline_wander = 0.0;
told_hand.style.brush_size = 2.4;
// Each coil's stretch of rope, from the crown down, the door parting the
// last two; as many words along each as go, set in its middle, as large as
// lets them all in.
let stretches = [];
for n in 0..COILS {
	let rope = coil(COILS - 1 - n, 0.02);
	let long = rope.length();
	if n < COILS - 2 { stretches.push([rope, 8.0, long - 8.0]); continue; }
	let half = if n == COILS - 2 { 118.0 } else { 144.0 };
	stretches.push([rope, 8.0, long / 2.0 - half]);
	stretches.push([rope, long / 2.0 + half, long - 8.0]);
}
let told_size = 100.0;
let told = ();
while told == () {
	told_hand.type.glyph_scale = told_size;
	let words = story::TOLD.split(" ");
	let lines = [];
	for stretch in stretches {
		let text = "";
		let wide = 0.0;
		while !words.is_empty() {
			let more = if text == "" { words[0] } else { text + " " + words[0] };
			let b = write_line(more, vec2(0.0, 0.0), told_hand).bounds();
			if b.width * 1.09 > stretch[2] - stretch[1] { break; }
			text = more;
			wide = b.width;
			words.remove(0);
		}
		lines.push([text, wide]);
	}
	if !words.is_empty() { told_size *= 0.97; continue; }
	told = new_canvas();
	for (written, i) in lines {
		if written[0] == "" { continue; }
		seed(131 + i);
		let stretch = stretches[i];
		let from = (stretch[1] + stretch[2] - written[1]) / 2.0 + told_size * 0.2;
		let along = stretch[0].write_along(written[0], told_hand + #{ from: from.max(0.0) });
		assert(along.rest == "", `"${along.rest}" didn't go in, and every word counts`);
		told.add(along.canvas);
	}
}
one.add(told.commit_to_editor("one.told"));
one.add(new_canvas().add(door.flood(#{ color: "#0a0f22" }, #{ ragged: 3.0 })).add(door, bees::line(bees::INK, 3.0)).commit_to_editor("one.door"));
// Something in there, looking at who's come: at the key in her hand.
let peep = SKEP_FOOT + vec2(0.0, -62.0);
let bare = new_curve([peep + vec2(-98.0, 4.0), peep + vec2(0.0, -48.0), peep + vec2(98.0, 4.0), peep + vec2(0.0, 44.0)], #{ closed: true });
one.add(new_canvas().add(bare.flood(#{ color: "#e9dcb8" }, #{ ragged: 2.0 })).add(otm::eye(peep, 178.0, vec2(500.0, 520.0), 150)).commit_to_editor("one.eye"));
// The board it stands on.
let board = new_path();
for n in 0..4 { board.append(new_line(vec2(110.0 + n * 6.0, 1650.0 + n * 9.0), vec2(1180.0 - n * 5.0, 1648.0 + n * 9.0))); }
one.add(new_canvas().add(board, bees::line(bees::INK, 2.6)).commit_to_editor("one.board"));
// What they ask, all of them at once, out of the door and round and up:
// each a bee, and what she says strung out behind her.
for (way, i) in [
	[[700, 1712], [960, 1716], [1160, 1650], [1212, 1480], [1190, 1240], [1190, 1010], [1130, 800], [1000, 660], [850, 590]],
	[[760, 1768], [1010, 1772], [1220, 1700], [1290, 1510], [1262, 1270], [1276, 1010], [1212, 760], [1060, 590], [860, 505]],
	[[830, 1826], [1090, 1826], [1290, 1744], [1356, 1540], [1332, 1290], [1356, 1010], [1296, 720], [1130, 520], [900, 430]],
	[[590, 1712], [330, 1722], [130, 1690], [66, 1540], [84, 1300], [74, 1080], [112, 880], [200, 720]],
] {
	seed(160 + i);
	let points = way.map(|p| vec2(p[0] * 1.0, p[1] * 1.0));
	// Out to the left she's going the other way about: her words run back.
	let flown = new_curve(points);
	one.add(bees::hum(flown, "where is he" + if i % 2 == 0 { "??" } else { "?" }, 44.0, otm::red()).commit_to_editor(`one.asking.${i}`));
	let last = points[points.len() - 1];
	let heading = (last - points[points.len() - 2]).normalized();
	let at = last + heading * 62.0;
	one.add(bees::bee(at, 78.0, heading.angle() + PI() / 2.0, true, bees::INK, bees::HONEY).commit_to_editor(`one.bee.${i}`));
}
seed(140);
one.add(write_block(story::NINE, vec2(100.0, 1794.0), 600.0, bees::hand(42.0, 0.96, 0.0)).canvas.commit_to_editor("one.nine"));
journal_entry.add(leaf("tell_the_bees_1", vec2(W, H), one, 5100));

// ---- two: the comb ----
//
// Hung from the top of the page, as from a rail: a letter to a cell in the
// middle, and round it honey, sealed and unsealed, and empty wax.

seed(200);
let two = new_canvas();
const COMB_AT = vec2(700.0, 590.0);
const CELL = 56.0;
let letters = story::bare(story::COMB);
let way = story::queens_way(story::COMB_RINGS);
let place = #{};
for (c, i) in way { place[`${c[0]},${c[1]}`] = i; }
let honey = new_canvas();
let walls = new_path();
let caps = new_path();
let shine = new_path();
let inside = new_path();
let watching = [];
for r in -13..=10 {
	for q in -18..=18 {
		let at = bees::cell_at(COMB_AT, CELL, q, r);
		if at.x < -40.0 || at.x > W + 40.0 { continue; }
		// It hangs down in a tongue, ragged at its foot.
		let from = at - COMB_AT;
		let across = from.x / 690.0;
		let foot = 590.0 * (1.0 - across * across * 0.95) + 60.0 * (from.x * 0.013 + 1.0).sin();
		let key = `${q},${r}`;
		let lettered = key in place;
		if from.y > foot && !lettered { continue; }
		let k = ((q + 40) * 7919 + (r + 40) * 104729) % 1000003;
		let luck = ((k * k + 12345) % 1000003) / 1000003.0;
		let full = bees::cell(at, CELL * 0.94);
		walls.append(full);
		if lettered {
			honey.add(full.flood(#{ color: "rgba(236, 196, 104, 0.30)" }, #{ texture: "wash" }));
			continue;
		}
		let edge = from.y > foot - 95.0;
		if edge { inside.append(bees::cell(at, CELL * 0.72)); continue; }
		if luck < 0.42 {
			// Sealed: a lid of wax, dimpled.
			honey.add(full.flood(#{ color: "rgba(201, 150, 66, 0.55)" }, #{ texture: "wash" }));
			caps.append(bees::cell(at, CELL * 0.62));
		} else if luck < 0.85 {
			honey.add(full.flood(#{ color: "rgba(170, 92, 8, 0.72)" }, #{ texture: "wash" }));
			shine.append(new_tube([at + vec2(-26.0, -4.0), at + vec2(-18.0, -21.0), at + vec2(1.0, -30.0)], [1.0, 5.0, 1.0]));
		} else {
			// Where the brood should be.
			honey.add(full.flood(#{ color: "rgba(233, 220, 184, 0.9)" }));
			watching.push(at);
		}
	}
}
honey.add(shine.flood(#{ color: "rgba(255, 240, 200, 0.75)" }));
two.add(honey.commit_to_editor("two.honey"));
two.add(new_canvas().add(caps, bees::line("rgba(120, 72, 18, 0.6)", 1.3)).add(inside, bees::line("rgba(120, 72, 18, 0.55)", 1.2)).commit_to_editor("two.caps"));
two.add(new_canvas().add(walls, new_style(new_brush_style("#5e3610", "Rough Ink", #{ brush_size: 3.2, min_pressure: 0.3, max_pressure: 0.65, pressure_wander: 0.3 }), new_handwriting_style(#{ stroke_warp: 1.6, stroke_warp_length: 50.0 }))).commit_to_editor("two.walls"));
// Her first way round, trodden: from the middle cell out.
let trodden = [];
for i in 0..13 { trodden.push(bees::cell_at(COMB_AT, CELL, way[i][0], way[i][1])); }
two.add(new_canvas().add(new_curve(trodden).dashed(4.0, 11.0), bees::line("rgba(184, 41, 28, 0.6)", 2.6)).add(bees::cell(COMB_AT, CELL * 0.78), bees::line(bees::RED, 3.4)).commit_to_editor("two.trodden"));
let letter_hand = #{ style: new_style(bees::quill(2.3), new_handwriting_style(#{ glyph_rotation_jitter: 0.12, glyph_position_jitter: [2.5, 2.5], glyph_scale_jitter: 0.07 })), type: new_type_style(otm::capitals(), 60.0) };
let put_away = new_canvas();
for (c, i) in way {
	seed(220 + i);
	put_away.add(write_at(letters.sub_string(i, 1), bees::cell_at(COMB_AT, CELL, c[0], c[1]), letter_hand));
}
two.add(put_away.commit_to_editor("two.letters"));
// And in the brood cells eyes, all on the one cell.
for (at, i) in watching { two.add(otm::eye(at, 82.0, COMB_AT, 700 + i).commit_to_editor(`two.eye.${i}`)); }
// What she found.
seed(240);
let coat = write_block(markdown(story::COAT), vec2(80.0, 1310.0), 700.0, bees::hand(47.0, 0.98, 0.1));
two.add(coat.canvas.commit_to_editor("two.coat"));
// How to read it, written the way it's to be read: out from the queen,
// round and round.
seed(241);
const QUEEN_AT = vec2(1085.0, 1555.0);
let wound = [];
for n in 0..=96 {
	let round = n / 32.0;
	let a = -PI() / 2.0 + round * 2.0 * PI();
	wound.push(QUEEN_AT + vec2(a.cos(), a.sin()) * (126.0 + round * 54.0));
}
let queen_hand = bees::hand(40.0, 1.0, 0.0);
queen_hand.remove("spans");
queen_hand.style.baseline_wander = 0.0;
two.add(new_curve(wound).fit_text(story::QUEEN, queen_hand).commit_to_editor("two.queen_says"));
seed(230);
two.add(bees::bee(QUEEN_AT, 158.0, 0.35, false, bees::INK, "#a85f10").commit_to_editor("two.queen"));
let dripped = new_path().append(new_ellipse(vec2(60.0, 1830.0), 330.0, 190.0)).append(new_ellipse(vec2(420.0, 1900.0), 380.0, 110.0));
journal_entry.add(bees::wet(leaf("tell_the_bees_2", vec2(W, H), two, 5200), dripped, 5201, 0.2));

// ---- three: the dances ----
//
// The inside of a hive, so no light: the page inked over, and what's on it
// left bare or put on in honey. Nine dances, each leaning its own way.

seed(300);
let three = new_canvas();
let dark = new_rectangle(vec2(W, H) / 2.0, W - 70.0, H - 70.0);
three.add(dark.flood(#{ color: "#0a1024" }, #{ ragged: 16.0, grain: 0.03 }).commit_to_editor("three.dark"));
// Comb, just to be made out.
let dim = new_path();
for r in 0..22 { for q in -11..15 {
	let at = bees::cell_at(vec2(0.0, 40.0), 60.0, q, r);
	if at.x > 90.0 && at.x < W - 90.0 && at.y > 90.0 && at.y < H - 90.0 { dim.append(bees::cell(at, 55.0)); }
} }
three.add(new_canvas().add(dim, bees::line("#2a3358", 2.0)).commit_to_editor("three.comb"));
fn lit(text, shape, size, wide) {
	let set = new_textbox(#{
		shape: shape, type: new_type_style(otm::mixed(), size, #{ glyph_outline_gap: 0.115 }),
		style: new_style(bees::quill(1.0), new_handwriting_style()),
		paragraph: new_paragraph_style(#{ layout: "words", line_height: 1.02, align: "left" }),
	}).fill(otm::mixed().glyphs(text));
	assert(set.unplaced.is_empty(), "the writing doesn't fit in the dark");
	// Set true, then each letter knocked off it.
	for glyph in set.placed {
		if glyph.is_blank { continue; }
		let sway = size * 0.07 * (glyph.position.x * 0.011 + glyph.position.y).sin();
		glyph.translate_by(vec2(random_range(-1.0, 1.0) * size * 0.035, random_range(-1.0, 1.0) * size * 0.06 + sway));
	}
	new_canvas().add(bees::as_bands(set.placed, wide).flood(#{ color: bees::PALE }, #{ fill_rule: "nonzero" }))
}
three.add(lit(story::DANCING, new_rectangle(vec2(700.0, 325.0), 1180.0, 460.0), 47.0, 3.6).commit_to_editor("three.dancing"));
three.add(lit(story::WONT_SAY, new_rectangle(vec2(765.0, 1800.0), 1180.0, 90.0), 44.0, 3.5).commit_to_editor("three.wont_say"));
for (hive, i) in story::HIVES {
	seed(320 + i);
	let mid = vec2(290.0 + (i % 3) * 410.0, 755.0 + (i / 3) * 385.0) + vec2(random_range(-14.0, 14.0), random_range(-10.0, 10.0));
	let lean = degrees(hive[2]);
	let up = vec2(0.0, -1.0).rotated(lean);
	let side = vec2(1.0, 0.0).rotated(lean);
	let shake = 15.5;
	let run = shake * hive[3];
	let tail = mid - up * (run / 2.0);
	let head = mid + up * (run / 2.0);
	let dance = new_canvas();
	// Straight up from where she starts, to lean from.
	dance.add(new_line(tail, tail + vec2(0.0, -250.0)).dashed(3.0, 11.0), bees::line("#a98c5c", 2.0));
	// Round one side and back, then round the other: what she's saying.
	for which in [1.0, -1.0] {
		let w = 122.0 + random_range(-6.0, 6.0);
		let round = [head + up * 22.0 + side * (which * 26.0), head + up * 24.0 + side * (which * w * 0.62), mid + side * (which * w), tail - up * 24.0 + side * (which * w * 0.62), tail - up * 20.0 + side * (which * 14.0)];
		if which < 0.0 { round.reverse(); }
		dance.add(bees::hum(new_curve(round), if which > 0.0 { "not at market" } else { "he is here" }, 30.0, "#d2452f"));
	}
	// Each shake of her tail.
	let shakes = new_path();
	for n in 0..hive[3] {
		let at = tail + up * (shake * (n + 0.5));
		let w = 25.0 + random_range(-2.0, 2.0);
		shakes.append(new_tube([at - side * w - up * 5.0, at + up * 2.5, at + side * w - up * 5.0], |t| 2.0 + 4.6 * (t * PI()).sin(), #{ caps: "round" }));
	}
	dance.add(shakes.flood(#{ color: "#e2a02c" }));
	dance.add(bees::bee(head + up * 40.0, 74.0, lean, false, "#7a4d1c", "#e2a02c"));
	three.add(dance.commit_to_editor(`three.dance.${i}`));
	three.add(lit(hive[0], new_rectangle(vec2(mid.x + 60.0, mid.y + 192.0), 340.0, 84.0), 50.0, 3.8).commit_to_editor(`three.name.${i}`));
}
journal_entry.add(leaf("tell_the_bees_3", vec2(W, H), three, 5300));

// ---- four and what it's for: the map ----
//
// Folded in the back of the book: the farm and the river, the nine hives,
// everywhere she has looked, and the one place she hasn't said she hasn't.

seed(400);
const MAP = vec2(2400.0, 1700.0);
let four = new_canvas();
// Black-lead contours of the hill, under everything.
let hills = new_path();
for n in 0..9 {
	let ring = [];
	for i in 0..14 {
		let a = i * 2.0 * PI() / 14.0;
		let r = (150.0 + n * 92.0) * (1.0 + 0.16 * (a * 2.0 + 0.7 + n * 0.14).sin() + 0.07 * (a * 3.0 + n * 0.3).cos());
		ring.push(vec2(760.0 + a.cos() * r * 1.12, 880.0 + a.sin() * r * 0.86));
	}
	hills.append(new_curve(ring, #{ closed: true }));
}
hills.erase_outside(new_rectangle(MAP / 2.0, MAP.x - 90.0, MAP.y - 90.0));
four.add(new_canvas().add(hills, bees::line("rgba(43, 65, 132, 0.30)", 1.3)).commit_to_editor("four.hills"));
// The river is a ribbon, and what it says is written on it, down from the crossing past the weir and on.
const RIVER = [vec2(2095.0, -60.0), vec2(1985.0, 190.0), vec2(2075.0, 400.0), vec2(1950.0, 610.0), vec2(2020.0, 840.0), vec2(1890.0, 1040.0), vec2(1828.0, 1215.0), vec2(1905.0, 1390.0), vec2(1860.0, 1550.0), vec2(1940.0, 1770.0)];
let water = new_tube(RIVER, |t| 78.0 + 26.0 * t + 6.0 * (t * 23.0).sin());
let river = new_canvas();
river.add(water.flood(#{ color: "rgba(104, 134, 148, 0.55)" }, #{ texture: "wash", ragged: 3.0 }));
river.add(water, otm::steady(bees::quill(3.0)));
river.add(new_tube(RIVER, |t| 58.0 + 26.0 * t + 6.0 * (t * 23.0).sin()), otm::steady(bees::quill(1.2)));
let stream = new_curve(RIVER);
let ripples = new_path();
let says = #{ style: otm::steady(otm::pen(otm::emerald(), 1.9)), type: new_type_style(otm::mixed(), 40.0, #{ glyph_tracking: 0.08 }), from: 78.0 };
river.add(stream.write_along(story::RIVER_SAYS, says).canvas);
for n in 0..18 {
	let p = stream.point_at(stream.length() * random_range(0.72, 0.98));
	let off = vec2(0.0, 1.0).rotated(p.angle) * random_range(-22.0, 22.0);
	let to = vec2(1.0, 0.0).rotated(p.angle);
	ripples.append(new_curve([p.position + off - to * 16.0, p.position + off + vec2(2.0, 3.0), p.position + off + to * 16.0]));
}
river.add(ripples, bees::line("rgba(50, 74, 88, 0.6)", 1.3));
four.add(river.commit_to_editor("four.river"));
// Roads, walls and woods.
let road = new_curve([vec2(60.0, 250.0), vec2(330.0, 330.0), vec2(560.0, 400.0), vec2(905.0, 640.0), vec2(1330.0, 610.0), vec2(1700.0, 480.0), vec2(1985.0, 402.0), vec2(2150.0, 395.0), vec2(2345.0, 520.0)]);
let roads = new_canvas();
let ways = new_tube(road, 17.0);
roads.add(ways.erase_inside(water).dashed(120.0, 9.0), bees::line(bees::INK, 1.8));
four.add(roads.commit_to_editor("four.road"));
// A crowd of round trees: each `at`, about `size` tall.
fn trees(places, size) {
	let out = new_canvas();
	places.sort(|a, b| a.y < b.y);
	for at in places {
		let s = size * random_range(0.75, 1.2);
		let crown = [];
		for i in 0..9 { let a = i * 2.0 * PI() / 9.0; crown.push(at + vec2(a.cos() * s * 0.42, a.sin() * s * 0.40 - s * 0.62) * 1.0 + vec2(random_range(-0.05, 0.05), random_range(-0.05, 0.05)) * s); }
		let top = new_curve(crown, #{ closed: true });
		out.add(new_line(at + vec2(-1.0, -s * 0.24), at + vec2(1.0, 0.0)), bees::line(bees::INK, 2.6));
		// Over what's behind it, then coloured, then its line again.
		out.add(top, bees::line(bees::INK, 1.7), #{ covers: true });
		out.add(top.flood(#{ color: "rgba(47, 107, 58, 0.40)" }, #{ texture: "wash" }));
		out.add(top, bees::line(bees::INK, 1.7));
		out.add(new_curve([at + vec2(s * 0.28, -s * 0.78), at + vec2(s * 0.24, -s * 0.44), at + vec2(-s * 0.04, -s * 0.32)]), bees::line(bees::INK, 1.2));
	}
	out
}
seed(410);
let wood = distribute_points("poisson_disk", 34, new_ellipse(vec2(1440.0, 1495.0), 230.0, 120.0));
four.add(trees(wood, 62.0).commit_to_editor("four.wood"));
seed(411);
let orchard = [];
for x in 0..4 { for y in 0..3 { orchard.push(vec2(150.0 + x * 62.0, 640.0 + y * 62.0)); } }
four.add(trees(orchard, 46.0).commit_to_editor("four.orchard"));
seed(412);
four.add(trees([vec2(2225.0, 1062.0), vec2(2285.0, 1100.0), vec2(2170.0, 1112.0), vec2(2310.0, 1165.0), vec2(2235.0, 1180.0), vec2(1640.0, 190.0), vec2(1700.0, 235.0), vec2(1750.0, 170.0)], 62.0).commit_to_editor("four.trees"));

// A building: gabled, its ridge along the page, `at` its foot's middle.
fn house(at, w, h, tower) {
	let lines = new_polyline([at + vec2(-w / 2.0, 0.0), at + vec2(-w / 2.0, -h * 0.5), at + vec2(-w * 0.34, -h), at + vec2(w * 0.42, -h), at + vec2(w / 2.0, -h * 0.5), at + vec2(w / 2.0, 0.0)], #{ closed: true });
	let out = new_canvas();
	out.add(lines.flood(#{ color: "rgba(214, 190, 142, 0.6)" }, #{ texture: "wash" }));
	lines.append(new_line(at + vec2(-w / 2.0, -h * 0.5), at + vec2(w / 2.0, -h * 0.5)));
	lines.append(new_rectangle(at + vec2(w * 0.06, -h * 0.17), w * 0.14, h * 0.34));
	if tower { lines.append(new_polyline([at + vec2(w * 0.5, 0.0), at + vec2(w * 0.5, -h * 1.5), at + vec2(w * 0.66, -h * 2.3), at + vec2(w * 0.82, -h * 1.5), at + vec2(w * 0.82, 0.0)], #{ closed: true })); }
	out.add(lines, bees::line(bees::INK, 2.2));
	out
}
seed(415);
four.add(house(vec2(985.0, 1255.0), 120.0, 74.0, false).commit_to_editor("four.home"));
four.add(house(vec2(2175.0, 905.0), 100.0, 66.0, false).commit_to_editor("four.mill"));
four.add(house(vec2(2235.0, 330.0), 96.0, 60.0, true).commit_to_editor("four.church"));
// The weir, a comb of posts across.
let weir = new_path();
for n in 0..9 { let p = vec2(1978.0 + n * 11.0, 868.0 - n * 3.0); weir.append(new_line(p + vec2(0.0, -12.0), p + vec2(2.0, 15.0))); }
weir.append(new_line(vec2(1966.0, 868.0), vec2(2078.0, 840.0)));
four.add(new_canvas().add(weir, bees::line(bees::INK, 2.8)).commit_to_editor("four.weir"));

// Everywhere she has looked, scored over; harder where she went back.
seed(420);
let looked = new_canvas();
for (place, n) in [
	[vec2(2010.0, 300.0), 175.0, 120.0, 3], [vec2(2000.0, 520.0), 165.0, 105.0, 3], [vec2(1985.0, 715.0), 150.0, 95.0, 2],
	[vec2(1690.0, 330.0), 120.0, 85.0, 1], [vec2(1440.0, 1490.0), 235.0, 125.0, 1], [vec2(215.0, 700.0), 165.0, 105.0, 1], 
] {
	// As a name's scribbled out: up and down, from one side to the other.
	for pass in 0..place[3] {
		let points = [];
		let x = -1.0;
		let up = 1.0;
		while x < 1.0 {
			let reach = (1.0 - x * x).max(0.02) ** 0.5 * place[2] * random_range(0.72, 1.08);
			points.push(place[0] + vec2(x * place[1] + up * 14.0, -up * reach).rotated(pass * 0.8 - 0.15));
			x += random_range(12.0, 26.0) / place[1];
			up = -up;
		}
		looked.add(new_curve(points), new_style(new_brush_style("rgba(163, 38, 27, 0.62)", "Rough Ink", #{ brush_size: 1.9, min_pressure: 0.15, max_pressure: 0.5, pressure_profile: "taper", pressure_wander: 0.3, color_jitter: 0.05 }), new_handwriting_style(#{ stroke_point_jitter: 1.5 })));
	}
}
four.add(looked.commit_to_editor("four.looked"));

// The hives.
for (hive, i) in story::HIVES {
	seed(430 + i);
	four.add(bees::skep(hive[1] + vec2(0.0, 28.0), 74.0, bees::INK).commit_to_editor(`four.hive.${i}`));
	four.add(new_canvas().add(new_circle(hive[1], 3.4).flood(#{ color: "#f6e3b4" })).commit_to_editor(`four.hive.at.${i}`));
}
// A willow, leaning, at the bend; it has no name put to it.
seed(445);
const WILLOW_SIZE = 178.0;
let root = story::WILLOW + vec2(-10.0, 4.0);
let fork = root + vec2(0.04, -0.44) * WILLOW_SIZE;
let limbs = new_canvas();
for (limb, n) in [[vec2(-0.16, -0.66), vec2(-0.36, -0.80)], [vec2(0.05, -0.74), vec2(0.02, -1.0)], [vec2(0.24, -0.68), vec2(0.48, -0.82)]] {
	limbs.add(new_tube([fork + vec2(0.0, 8.0), root + limb[0] * WILLOW_SIZE, root + limb[1] * WILLOW_SIZE], [11.0, 8.0, 2.5]).flood(#{ color: bees::INK }));
}
// A dome of it, every withy hung straight down from the top to near the
// ground, but for a gap to see the trunk by.
let withies = new_path();
let shade = new_path();
for n in 0..58 {
	let x = -1.0 + 2.0 * (n + random_range(0.0, 0.9)) / 58.0;
	let top = root + vec2(0.06 + x * 0.62, -0.62 - 0.50 * (1.0 - x * x).max(0.0) ** 0.5 + random_range(0.0, 0.10)) * WILLOW_SIZE;
	let near = (x + 0.10).abs() < 0.13;
	let foot = root.y - if near { random_range(0.44, 0.60) } else { random_range(0.02, 0.26) } * WILLOW_SIZE;
	let sway = x * 9.0 + random_range(-3.0, 3.0);
	withies.append(new_curve([top + vec2(-x * 16.0, 7.0), top, vec2(top.x + sway * 0.7, top.y + (foot - top.y) * 0.3), vec2(top.x + sway, foot)]));
	shade.append(new_tube([top, vec2(top.x + sway * 0.7, top.y + (foot - top.y) * 0.3), vec2(top.x + sway, foot)], [9.0, 7.0, 2.0]));
}
let bole = new_tube([root, root + vec2(-0.03, -0.24) * WILLOW_SIZE, fork], [30.0, 21.0, 16.0]);
four.add(new_canvas().add(bole.flood(#{ color: bees::INK })).add(limbs).add(shade.flood(#{ color: "rgba(47, 107, 58, 0.34)" }, #{ fill_rule: "nonzero" })).add(withies, bees::line("#1d5a34", 1.7)).commit_to_editor("four.willow"));

// Sun-up, at the map's right-hand edge, due along the church road.
seed(450);
let sun = new_circle(vec2(2400.0, 1330.0), 92.0);
sun.erase_outside(new_rectangle(vec2(1172.0, 850.0), 2344.0, 1700.0));
let rays = new_path();
for n in 0..9 { let a = PI() / 2.0 + (n + 0.5) * PI() / 9.0; let to = vec2(a.cos(), a.sin()); rays.append(new_line(vec2(2400.0, 1330.0) + to * 108.0, vec2(2400.0, 1330.0) + to * random_range(150.0, 182.0))); }
rays.erase_outside(new_rectangle(vec2(1172.0, 850.0), 2344.0, 1700.0));
let half = new_canvas();
half.add(sun, bees::line("#a86408", 3.4)).add(rays, bees::line("#a86408", 2.6));
four.add(half.commit_to_editor("four.sun"));

// Its names, in her hand; what's red is where she has been.
let named = |text, at, size, turn| {
	let hand = bees::hand(size, 1.0, 0.0);
	hand.remove("spans");
	write_at(text, at, hand + #{ turn: turn })
};
seed(460);
for (hive, i) in story::HIVES {
	let below = if hive[0] in ["Quarrel", "Doorstep", "Candle"] { 66.0 } else { -66.0 };
	four.add(named.call(hive[0], hive[1] + vec2(0.0, below), 37.0, 0.0).commit_to_editor(`four.name.${i}`));
}
// Places, and what they're struck through in once she's been.
for (label, i) in [
	["home", vec2(985.0, 1296.0), 42.0, 0.0, ""], ["the mill", vec2(2190.0, 950.0), 42.0, 0.0, "blue"], ["church", vec2(2262.0, 372.0), 42.0, 0.0, "black"],
	["the weir", vec2(1830.0, 862.0), 42.0, 0.0, ""], ["the crossing", vec2(1690.0, 552.0), 42.0, -0.2, ""], ["orchard", vec2(245.0, 830.0), 42.0, 0.0, "blue"],
	["market", vec2(215.0, 252.0), 46.0, 0.24, "green"], ["Fuller's wood", vec2(1440.0, 1645.0), 46.0, 0.0, "green"], ["sun up", vec2(2215.0, 1440.0), 44.0, 0.0, ""],
] {
	seed(480 + i);
	let written = named.call(label[0], label[1], label[2], label[3]);
	if label[4] != "" { written.add(otm::cross(written.bounds(), label[4], 3.2, 480 + i)); }
	four.add(written.commit_to_editor(`four.label.${i}`));
}
// What she's put by them; and what's been put by them since, in red.
for (note, i) in [
	["looked here", vec2(2250.0, 160.0), -0.06], ["with the dogs", vec2(2262.0, 610.0), 0.04], ["again, in the dark", vec2(1672.0, 700.0), -0.05],
	["nothing goes over the weir, they say", vec2(1560.0, 950.0), 0.0], ["so I said", vec2(185.0, 352.0), 0.24],
] {
	seed(500 + i);
	four.add(named.call(note[0], note[1], 35.0, note[2]).commit_to_editor(`four.note.${i}`));
}
for (told, i) in [[[vec2(60.0, 590.0), vec2(220.0, 572.0), vec2(385.0, 600.0)], "not here"], [[vec2(1160.0, 1400.0), vec2(1330.0, 1312.0), vec2(1530.0, 1310.0), vec2(1715.0, 1400.0)], "not here"], [[vec2(1575.0, 262.0), vec2(1690.0, 228.0), vec2(1810.0, 262.0)], "not here"], [[vec2(420.0, 205.0), vec2(620.0, 268.0), vec2(800.0, 370.0)], "never there"]] {
	seed(510 + i);
	four.add(bees::hum(new_curve(told[0]), told[1], 42.0, otm::red()).commit_to_editor(`four.red.${i}`));
}
seed(520);
four.add(write_line("Where I have looked", vec2(590.0, 165.0), bees::hand(96.0, 1.0, 0.0)).commit_to_editor("four.title"));
// A furlong, to measure by.
let chain = new_line(vec2(130.0, 1605.0), vec2(130.0 + story::FURLONG * 5.0, 1605.0));
let ticks = new_path();
for n in 0..=5 { ticks.append(new_line(vec2(130.0 + n * story::FURLONG, 1591.0), vec2(130.0 + n * story::FURLONG, 1619.0))); }
four.add(new_canvas().add(chain, bees::line(bees::INK, 2.2)).add(ticks, bees::line(bees::INK, 2.2)).commit_to_editor("four.furlongs"));
seed(521);
four.add(write_line("five furlongs", vec2(660.0, 1612.0), bees::hand(40.0, 1.0, 0.0)).commit_to_editor("four.furlong_says"));
let creases = new_line(vec2(0.0, 846.0), vec2(MAP.x, 853.0));
for x in [600.0, 1200.0, 1800.0] { creases.append(new_line(vec2(x, 0.0), vec2(x + 4.0, MAP.y))); }
// Eels, below the weir, come from both ways to the one place.
seed(530);
let eels = new_canvas();
for (eel, i) in [[vec2(1912.0, 1452.0), vec2(1838.0, 1272.0)], [vec2(1866.0, 1660.0), vec2(1880.0, 1482.0)], [vec2(1925.0, 1006.0), vec2(1862.0, 1140.0)]] {
	let along = eel[1] - eel[0];
	let across = along.normalized().rotated(PI() / 2.0);
	let points = [];
	for n in 0..=16 { let t = n / 16.0; points.push(eel[0] + along * t + across * (13.0 * (1.1 - t * 0.6) * (t * 10.0 + i * 1.7).sin())); }
	let body = new_tube(new_curve(points), |t| if t < 0.9 { 2.0 + 14.0 * t } else { 14.6 - 80.0 * (t - 0.9) }, #{ caps: "round" });
	eels.add(body.flood(#{ color: "rgba(22, 61, 30, 0.80)" })).add(body, otm::steady(otm::pen(otm::ink("green"), 1.6)));
}
four.add(eels.commit_to_editor("four.eels"));
// Wet, where she's had it out at the crossing.
let crossed = new_path().append(new_ellipse(vec2(2140.0, 330.0), 330.0, 260.0)).append(new_ellipse(vec2(2060.0, 620.0), 230.0, 190.0)).append(new_ellipse(vec2(2330.0, 120.0), 260.0, 200.0));
journal_entry.add(bees::wet(leaf("tell_the_bees_4", MAP, four, 5400), crossed, 5401, 0.2)
	.add(new_fold(creases, #{ seed: 4, wear: 0.45, grime: 0.5, depth: 0.8 }))
);

// ---- five: who was in the kitchen ----
//
// A man stood there, made of them, coming off at the edges; and on the
// front of his coat, in the red ones, what they'd come to say.

seed(600);
let five = new_canvas();
const HIM = vec2(935.0, 150.0);
let him = bees::man(HIM, true);
let within = |p| him.contains(p, #{ fill_rule: "nonzero" });
// What's on his coat, as broad strokes a bee is pale inside.
let asking = new_path();
let block = |letter, at, w, h| {
	let v = |x, y| at + vec2(x * w, y * h);
	let strokes = switch letter + "" {
		"T" => [[v.call(0.0, 0.0), v.call(1.0, 0.0)], [v.call(0.5, 0.0), v.call(0.5, 1.0)]],
		"E" => [[v.call(0.0, 0.0), v.call(0.0, 1.0)], [v.call(0.0, 0.0), v.call(0.95, 0.0)], [v.call(0.0, 0.5), v.call(0.8, 0.5)], [v.call(0.0, 1.0), v.call(0.95, 1.0)]],
		"L" => [[v.call(0.0, 0.0), v.call(0.0, 1.0)], [v.call(0.0, 1.0), v.call(0.95, 1.0)]],
		"U" => [[v.call(0.0, 0.0), v.call(0.0, 0.72), v.call(0.2, 1.0), v.call(0.8, 1.0), v.call(1.0, 0.72), v.call(1.0, 0.0)]],
		_ => [[v.call(1.0, 0.12), v.call(0.75, 0.0), v.call(0.2, 0.0), v.call(0.0, 0.22), v.call(0.2, 0.46), v.call(0.8, 0.54), v.call(1.0, 0.78), v.call(0.8, 1.0), v.call(0.2, 1.0), v.call(0.0, 0.88)]],
	};
	for stroke in strokes { asking.append(new_tube(new_polyline(stroke), 30.0)); }
};
for (word, row) in story::ASKING {
	let w = 54.0;
	let apart = 86.0;
	let from = HIM.x + 4.0 - (apart * (word.len() - 1) + w) / 2.0;
	for (letter, i) in word { block.call(letter, vec2(from + apart * i, HIM.y + 390.0 + 250.0 * row), w, 180.0); }
}
// Bees close as they'll stand, and thinning out past his edges.
let crowd = distribute_points("poisson_disk", 5200, new_rectangle(HIM + vec2(0.0, 620.0), 620.0, 1440.0));
let dark_bodies = new_path();
let pale_bodies = new_path();
let dark_bands = new_path();
let wings = new_path();
let settle = |at, size, pale| {
	let turn = random_range(-0.8, 0.8) + if random() < 0.14 { PI() } else { 0.0 };
	let v = |x, y| at + vec2(x, y).rotated(turn) * size;
	let body = new_ellipse(vec2(0.0, 0.0), size * 0.27, size * 0.5).rotated(vec2(0.0, 0.0), turn).translated(at);
	if pale { pale_bodies.append(body); } else { dark_bodies.append(body); }
	if pale { dark_bands.append(new_tube([v.call(-0.22, 0.2), v.call(0.22, 0.2)], size * 0.09)); }
	let open = random_range(0.35, 0.8);
	for side in [-1.0, 1.0] { wings.append(new_curve([v.call(side * 0.08, -0.15), v.call(side * (0.3 + open * 0.3), 0.12), v.call(side * (0.16 + open * 0.3), 0.5)])); }
};
for p in crowd {
	if within.call(p) {
		settle.call(p, random_range(18.0, 23.0), asking.contains(p, #{ fill_rule: "nonzero" }));
	}
}
// Those coming off him: from points along his outline, out.
for sub in him.subpaths() {
	if sub.length() < 40.0 { continue; }
	let n = (sub.length() / 9.0).to_int();
	for edge in sub.points_along(n) {
		let out_by = (edge.position - (HIM + vec2(0.0, 560.0))).normalized();
		let far = random() ** 3.2 * 175.0;
		let at = edge.position + out_by * far + vec2(random_range(-12.0, 12.0), random_range(-12.0, 12.0));
		if within.call(at) { continue; }
		settle.call(at, random_range(15.0, 21.0), false);
	}
}
let swarm = new_canvas();
swarm.add(dark_bodies.flood(#{ color: "#0b1433" }, #{ fill_rule: "nonzero" }));
swarm.add(pale_bodies.flood(#{ color: "#a3261b" }, #{ fill_rule: "nonzero" }));
swarm.add(dark_bands.flood(#{ color: "#0b1433" }, #{ fill_rule: "nonzero" }));
swarm.add(wings, bees::line("rgba(43, 65, 132, 0.7)", 0.8));
five.add(swarm.commit_to_editor("five.him"));
// Off his shoulders, what they were saying.
for (off, i) in [[[1130, 380], [1230, 300], [1290, 180], [1270, 70]], [[1175, 560], [1290, 500], [1350, 380], [1362, 240]], [[1185, 860], [1290, 800], [1345, 690], [1368, 560]], [[790, 190], [700, 120], [580, 80], [440, 84]], [[1175, 1120], [1270, 1090], [1340, 1010], [1366, 890]]] {
	seed(620 + i);
	let points = off.map(|p| vec2(p[0] * 1.0, p[1] * 1.0));
	if points[0].x > points[3].x { points.reverse(); }
	five.add(bees::hum(new_curve(points), "tell us", 46.0 - i * 2.0, otm::red()).commit_to_editor(`five.said.${i}`));
}
let y = 175.0;
for i in 0..2 {
	seed(650 + i);
	let written = write_block(markdown(story::KITCHEN[i]), vec2(90.0, y), 500.0, bees::hand(54.0 + i * 3.0, 0.98, i * 0.5));
	five.add(written.canvas.commit_to_editor(`five.kitchen.${i}`));
	y = written.bottom + 26.0;
}
seed(655);
five.add(write_block(story::KITCHEN[2], vec2(80.0, 1580.0), 1250.0, bees::shouting(61.0, 1.06, 0.8)).canvas.commit_to_editor("five.kitchen.2"));
// He'd come in wet.
let puddle = new_path().append(new_ellipse(HIM + vec2(-20.0, 1318.0), 400.0, 92.0)).append(new_ellipse(HIM + vec2(230.0, 1350.0), 260.0, 80.0)).append(new_ellipse(HIM + vec2(-260.0, 1360.0), 230.0, 62.0));
journal_entry.add(bees::wet(leaf("tell_the_bees_5", vec2(W, H), five, 5500), puddle, 5501, 0.1));

// ---- six: telling them ----
//
// Hardly anything: what she says, and under the willow what they did.

seed(700);
let six = new_canvas();
let telling_hand = bees::hand(68.0, 1.04, 0.0);
telling_hand.remove("spans");
telling_hand.style.brush_size = 2.1;
six.add(write_block(story::TELLING, vec2(110.0, 230.0), 780.0, telling_hand).canvas.commit_to_editor("six.telling"));
// The key, laid down.
six.add(bees::key(vec2(430.0, 850.0), 220.0, 1.75).commit_to_editor("six.key"));

// The willow, hung with what he was: a strand to each.
let hair = new_path();
let leaves = new_path();
for (hung, n) in story::HANGING {
	seed(710 + n);
	let x = 1352.0 - n * 50.0;
	let hand = #{ style: new_style(otm::pen(otm::emerald(), 1.9), new_handwriting_style(#{ glyph_rotation_jitter: 0.07, glyph_position_jitter: [1.5, 2.0], glyph_scale_jitter: 0.07 })), type: new_type_style(otm::sharp(), 47.0, #{ glyph_tracking: 0.05 }) };
	let foot = 1290.0 - n * 72.0 + random_range(-26.0, 26.0);
	let long = write_line(hung, vec2(0.0, 0.0), hand).bounds().width;
	let top = foot - long;
	let strand = new_curve([vec2(x + 26.0, -20.0), vec2(x + 10.0, 330.0), vec2(x - 4.0, 700.0), vec2(x - 16.0, foot + 90.0)]);
	// Its words hang at the end of it, the stalk between them and the top.
	let from = (strand.length() - long - 60.0).max(24.0);
	six.add(strand.write_along(hung, hand + #{ from: from }).canvas.commit_to_editor(`six.hanging.${n}`));
	let along = 6.0;
	while along < strand.length() {
		let p = strand.point_at(along);
		if along < from - 16.0 || along > strand.length() - 44.0 {
			let which = if random() < 0.5 { -1.0 } else { 1.0 };
			let to = vec2(1.0, 0.0).rotated(p.angle + which * random_range(0.3, 0.7));
			leaves.append(new_tube([p.position, p.position + to * 15.0, p.position + to * 31.0], [0.8, 6.0, 0.6]));
		}
		along += random_range(15.0, 27.0);
	}
	if from > 40.0 { hair.append(new_line(strand.point_at(0.0).position, strand.point_at(from - 18.0).position)); }
}
six.add(new_canvas().add(leaves.flood(#{ color: "rgba(10, 107, 70, 0.62)" }, #{ fill_rule: "nonzero" })).add(hair, otm::steady(otm::pen(otm::emerald(), 1.6))).commit_to_editor("six.willow"));

// Him, as he was found: closed over, all but his face, which is only wax.
const LAID = vec2(130.0, 1560.0);
let whole = bees::laid_out(LAID);
let sealed = new_canvas();
sealed.add(whole.flood(#{ color: "#d79a2b" }, #{ texture: "leaf", wear: 0.05, ragged: 2.0 }));
let cells = new_path();
for r in -14..15 { for q in -44..45 {
	let at = bees::cell_at(LAID + vec2(620.0, -110.0), 17.0, q, r);
	if at.x > LAID.x + 205.0 && whole.contains(at) { cells.append(bees::cell(at, 16.2)); }
} }
cells.erase_outside(whole);
sealed.add(cells, bees::line("rgba(112, 58, 8, 0.8)", 1.5));
sealed.add(whole, new_style(bees::quill(2.6), new_handwriting_style(#{ passes: 2, pass_end_jitter: 4.0, stroke_warp: 2.0, stroke_warp_length: 80.0 })));
// The last of the eyes, and it's shut.
let lid = LAID + vec2(86.0, -112.0);
let shut = new_curve([lid + vec2(-15.0, -4.0), lid + vec2(0.0, 7.0), lid + vec2(17.0, 1.0)]);
for x in [-8.0, 0.0, 8.0, 15.0] { shut.append(new_line(lid + vec2(x, 4.0), lid + vec2(x + 2.0, 14.0))); }
sealed.add(shut, new_style(bees::quill(1.8), new_handwriting_style(#{ passes: 2, pass_end_jitter: 1.5 })));
six.add(sealed.commit_to_editor("six.sealed"));
// He's lying on their names: told, each, and struck off.
let ground = new_curve([vec2(50.0, 1636.0), vec2(420.0, 1624.0), vec2(900.0, 1632.0), vec2(1352.0, 1620.0)]);
let name_hand = bees::hand(48.0, 1.0, 0.0);
name_hand.remove("spans");
name_hand.style.baseline_wander = 0.0;
seed(740);
let at = 0.0;
let widths = story::HIVES.map(|hive| write_line(hive[0], vec2(0.0, 0.0), name_hand).bounds().width);
let all = 0.0;
for wide in widths { all += wide; }
let squeeze = ((ground.length() - 8.0 * 13.0) / all).min(1.0);
name_hand.type.glyph_scale = 48.0 * squeeze;
let gap = (ground.length() - all * squeeze) / 8.0;
for (hive, i) in story::HIVES {
	seed(741 + i);
	let named = ground.write_along(hive[0], name_hand + #{ from: at }).canvas;
	named.add(otm::cross(named.bounds(), ["blue", "green", "black", "blue", "blue", "green", "black", "green", "blue"][i], 1.7, 741 + i));
	six.add(named.commit_to_editor(`six.told.${i}`));
	at += widths[i] * squeeze + gap;
}
// A few still at it; the rest going home.
for (b, i) in [
	[vec2(455.0, 1392.0), 48.0, 1.1, false], [vec2(760.0, 1432.0), 48.0, 2.2, false], [vec2(1010.0, 1440.0), 46.0, 0.3, false],
	[vec2(300.0, 1300.0), 52.0, 0.7, true], [vec2(382.0, 1222.0), 46.0, 0.9, true], [vec2(470.0, 1172.0), 40.0, 1.1, true], [vec2(548.0, 1138.0), 34.0, 1.2, true], [vec2(614.0, 1118.0), 28.0, 1.2, true], [vec2(668.0, 1104.0), 23.0, 1.3, true],
] {
	seed(750 + i);
	six.add(bees::bee(b[0], b[1], b[2], b[3], bees::INK, bees::HONEY).commit_to_editor(`six.bee.${i}`));
}
seed(770);
six.add(write_block(story::FOUND, vec2(90.0, 1706.0), 1230.0, bees::hand(44.0, 0.96, 0.0)).canvas.commit_to_editor("six.found"));
let bank = new_path().append(new_ellipse(vec2(1390.0, 1500.0), 210.0, 120.0)).append(new_ellipse(vec2(1430.0, 1300.0), 130.0, 220.0));
journal_entry.add(bees::wet(leaf("tell_the_bees_6", vec2(W, H), six, 5600), bank, 5601, 0.15));
