// One Too Many, after Event 22: six nights from the journal of somebody
// snowed in at a way-house with ten or eleven others, who counts them over
// and over to find which of them wasn't on the road. Navy is the keeper's;
// red is everybody else's, and looks like a haunting until it's read. What's
// hidden on each page, and how, is in lib/one_too_many_story, and
// checks/one_too_many reads it all back.
import "lib/one_too_many" as otm;
import "lib/one_too_many_story" as story;

const W = 1400.0;
const H = 1900.0;
const MARGIN = 90.0;
const WIDTH = W - MARGIN * 2.0;

// Page `n` with `drawn` on it, wet along `side`.
fn night(n, drawn, side, much) {
	otm::snowed(new_page(#{ name: `one_too_many_${n}`, size: vec2(global::W, global::H) }).add(drawn), side, 9100 + n, much)
}

// ---- the first night ----
//
// The names, each with a question beside it in red whose marks count into
// the name; the supper rhyme written sideways; twelve bowls; and in what's
// left, over and over, what the others would like the keeper to do.

seed(9200);
let list = new_canvas();
let list_kept = new_avoidance_tree();
const LIST_X = 120.0;
const LIST_TOP = 215.0;
const LIST_ROW = 119.0;
let list_hand = otm::hand(otm::mixed(), 80.0, otm::pen(otm::navy(), 2.0), 1.4, 0.0);
list_hand.type.glyph_tracking = 0.05;
let asking = otm::hand(otm::copper(), 50.0, otm::pen(otm::red(), 2.0), 1.0, 0.2);
asking.type.glyph_outline_gap = 0.16;
let head = write_line("The first night. Everybody here:", vec2(LIST_X - 20.0, 105.0), otm::aside(48.0));
list.add(head.commit_to_editor("one.head"));
list_kept.add_hull(head, #{ margin: 8.0, parts: true });
for (entry, i) in story::names() {
	seed(9210 + i);
	let y = LIST_TOP + LIST_ROW * i;
	let drawn = write_line(entry[0], vec2(LIST_X + otm::hashed(i + 5) * 40.0, y), list_hand);
	let b = drawn.bounds();
	drawn.add(if entry[2] == "scribble" { otm::scribble(b, 60 + i * 17) } else { otm::cross(b, entry[2], 1.9, 70 + i * 7) });
	let marks = "";
	for n in 0..entry[1] { marks += "?"; }
	let asked = write_line("How many" + marks, vec2(b.max.x + 62.0, y - 14.0 + otm::hashed(i + 80) * 18.0), asking);
	asked.rotate_around(vec2(b.max.x + 62.0, y), (otm::hashed(i + 90) - 0.55) * 0.12);
	let said = write_line(entry[3], vec2(b.max.x + 45.0, y + 45.0), otm::aside(33.0));
	for part in [drawn, asked, said] { list_kept.add_hull(part, #{ margin: 7.0, parts: true }); }
	list.add(drawn.commit_to_editor(`one.name.${i}`)).add(asked.commit_to_editor(`one.asked.${i}`)).add(said.commit_to_editor(`one.said.${i}`));
}

// Twelve bowls in a row along the foot, and the sum of it.
let bowls = new_canvas();
for n in 0..12 {
	bowls.add(otm::bowl(vec2(135.0 + n * 102.0, 1762.0 + (otm::hashed(n + 300) - 0.5) * 22.0), 80.0, otm::pen(otm::navy(), 1.8), 9230 + n));
}
list_kept.add_hull(bowls, #{ margin: 6.0, parts: true });
list.add(bowls.commit_to_editor("one.bowls"));
seed(9245);
let sum = write_line(story::BOWLS, vec2(LIST_X, 1600.0), otm::hand(otm::mixed(), 84.0, otm::manic_pen(2.6), 1.0, 0.1));
let not_them = write_line(story::NOT_THEM, vec2(LIST_X + 30.0, 1682.0), otm::hand(otm::mixed(), 46.0, otm::pen("#121212", 1.8), 1.0, 0.2));
for part in [sum, not_them] { list_kept.add_hull(part, #{ margin: 8.0, parts: true }); }
list.add(sum.commit_to_editor("one.sum")).add(not_them.commit_to_editor("one.not_them"));

// An eye on the list and one on the bowls, and the rhyme round the first.
let list_eyes = [
	otm::eye(vec2(1130.0, 860.0), 330.0, vec2(300.0, 1000.0), 9250),
	otm::eye(vec2(1200.0, 1470.0), 250.0, vec2(900.0, 1760.0), 9251),
];
for drawn in list_eyes { list_kept.add_hull(drawn, #{ margin: 6.0, parts: true }); }
seed(9260);
let rhyme_lines = new_path();
for n in 0..5 { rhyme_lines.append(new_line(vec2(1275.0 - n * 88.0, 80.0), vec2(1275.0 - n * 88.0, 1400.0))); }
let rhyme = "";
for line in story::RHYME { rhyme += if rhyme == "" { line } else { " " + line }; }
let rhyme_hand = otm::hand(otm::sharp(), 74.0, otm::pen(otm::navy(), 2.0), 1.0, 0.0);
rhyme_hand.style.baseline_wander = 0.0;
let sung = rhyme_lines.fill_with_text(rhyme, rhyme_hand + #{ paragraph: new_paragraph_style(#{ layout: "words", clearance: 3.0 }), avoid: list_kept })[0];
list_kept.add_hull(sung, #{ margin: 7.0, parts: true });
list.add(sung.commit_to_editor("one.rhyme"));
for (drawn, i) in list_eyes { list.add(drawn.commit_to_editor(`one.eye.${i}`)); }
seed(9270);
list.add(otm::over_and_over(story::PEN_DOWN, otm::red_hand(), list_kept, 80.0, 0.6, 1.3, 0.34, 40).commit_to_editor("one.pen_down"));
journal_entry.add(night(1, list, "right", 0.8));

// ---- the second night ----
//
// The house taken stock of, calmly, in numbers; and in red round the edge,
// from the corner by the door, what they count along.

seed(9300);
let stock = new_canvas();
let stock_hand = otm::hand(otm::mixed(), 58.0, otm::pen(otm::navy(), 1.8), 1.0, 0.0);
// Its letters clear of each other: what it counts has to be read.
stock_hand.type.glyph_outline_gap = 0.15;
let y = MARGIN + 58.0;
for (paragraph, p) in story::STOCK {
	seed(9301 + p);
	let block = write_block(paragraph, vec2(MARGIN + 8.0, y), WIDTH - 16.0, stock_hand);
	stock.add(block.canvas.commit_to_editor(`two.stock.${p}`));
	y = block.bottom + 24.0;
}
const EDGE_IN = 40.0;
const EDGE_TURN = 95.0;
let edge = new_path()
	.move_to(vec2(EDGE_IN, H - EDGE_IN - 84.0))
	.line_to(vec2(EDGE_IN, EDGE_IN + EDGE_TURN))
	.quad_to(vec2(EDGE_IN, EDGE_IN), vec2(EDGE_IN + EDGE_TURN, EDGE_IN))
	.line_to(vec2(W - EDGE_IN - EDGE_TURN, EDGE_IN))
	.quad_to(vec2(W - EDGE_IN, EDGE_IN), vec2(W - EDGE_IN, EDGE_IN + EDGE_TURN))
	.line_to(vec2(W - EDGE_IN, H - EDGE_IN - EDGE_TURN))
	.quad_to(vec2(W - EDGE_IN, H - EDGE_IN), vec2(W - EDGE_IN - EDGE_TURN, H - EDGE_IN))
	.line_to(vec2(EDGE_IN + 88.0, H - EDGE_IN));
seed(9310);
stock.add(edge.fit_text(story::EDGE, #{
	style: new_style(otm::pen(otm::red(), 2.0), new_handwriting_style(#{ glyph_rotation_jitter: 0.09, glyph_position_jitter: [1.5, 3.0], glyph_scale_jitter: 0.08 })),
	type: #{ glyphset: otm::sharp(), glyph_tracking: 0.05 },
}).commit_to_editor("two.edge"));
// The door, in the corner the edge starts from.
let door = new_path()
	.move_to(vec2(20.0, H - 14.0)).line_to(vec2(20.0, H - 66.0)).quad_to(vec2(44.0, H - 98.0), vec2(68.0, H - 66.0)).line_to(vec2(68.0, H - 14.0)).line_to(vec2(14.0, H - 14.0));
door.append(new_circle(vec2(58.0, H - 42.0), 3.0));
stock.add(new_canvas().add(door, otm::over(otm::pen(otm::red(), 2.2), 3, 3.0)).commit_to_editor("two.door"));
journal_entry.add(night(2, stock, "bottom", 0.42));

// ---- the third night ----
//
// Supper from above: twelve places, the loaf, the way the bread went, and
// everybody looking at the one place it didn't.

seed(9400);
let supper = new_canvas();
let above = write_block(story::TABLE_TOP, vec2(MARGIN, 105.0), WIDTH, otm::hand(otm::mixed(), 58.0, otm::pen(otm::navy(), 1.7), 0.98, 0.0));
supper.add(above.canvas.commit_to_editor("three.above"));
const TABLE = vec2(700.0, 1080.0);
const TABLE_R = vec2(425.0, 520.0);
// A place, `much` of the way out to the table's edge.
fn seat(i, much) {
	let a = -PI() / 2.0 + (i + 0.5) * 2.0 * PI() / 12.0;
	global::TABLE + vec2(a.cos() * global::TABLE_R.x, a.sin() * global::TABLE_R.y) * much
}
let table = new_canvas();
for (much, n) in [1.0, 0.965] {
	seed(9401 + n);
	table.add(new_ellipse(TABLE, TABLE_R.x * much, TABLE_R.y * much), otm::over(otm::pen(otm::navy(), if n == 0 { 2.8 } else { 1.5 }), if n == 0 { 3 } else { 1 }, 12.0));
}
let me_at = seat(story::SEATS.index_of("me"), 0.8);
const BOWL_R = 47.0;
// The loaf, torn open, in the middle.
seed(9405);
let loaf = new_ellipse(TABLE, 74.0, 50.0);
for n in 0..3 { loaf.append(new_curve([TABLE + vec2(-34.0 + n * 30.0, -34.0), TABLE + vec2(-22.0 + n * 30.0, 0.0), TABLE + vec2(-36.0 + n * 30.0, 30.0)])); }
// The bread, hand to hand: from bowl to bowl, bowed in towards the middle,
// each hop over those before it, a barb where it arrives.
let hops = new_canvas();
let from = TABLE;
let from_r = vec2(74.0, 50.0);
let hop_inks = ["green", "blue", "black"];
for (name, i) in story::BREAD {
	let to = seat(story::SEATS.index_of(name), 0.8);
	let mid = (from + to) / 2.0;
	let side = (to - from).normalized().rotated(PI() / 2.0);
	let bow = if i == 0 { side * 50.0 } else { (TABLE - mid) * 0.12 + side * (46.0 * if i % 2 == 0 { 1.0 } else { -1.0 }) };
	let start = from + (mid + bow - from).normalized() * if i == 0 { 66.0 } else { BOWL_R + 6.0 };
	let end = to + (mid + bow - to).normalized() * (BOWL_R + 12.0);
	let way = new_curve([start, mid + bow, end]);
	let brush = new_brush_style(otm::ink(hop_inks[i % 3]), "Rough Ink", #{ brush_size: 3.0, min_pressure: 0.35, max_pressure: 0.7, pressure_profile: "taper", pressure_wander: 0.2, pool: 0.5, pool_depth: 0.4 });
	seed(9410 + i);
	hops.add(way, otm::steady(brush), #{ covers: new_tube(way, 14.0), reach: 3.0 });
	let back = (mid + bow - end).normalized();
	hops.add(new_polyline([end + back.rotated(0.5) * 24.0, end, end + back.rotated(-0.5) * 24.0]), otm::steady(brush));
	from = to;
}
table.add(new_canvas().add(loaf, otm::over(otm::pen(otm::navy(), 2.2), 3, 6.0)));
supper.add(table.commit_to_editor("three.table"));
supper.add(hops.commit_to_editor("three.bread"));
let supper_kept = new_avoidance_tree();
supper_kept.add_region(new_ellipse(TABLE, TABLE_R.x, TABLE_R.y), #{ margin: 24.0 });
supper_kept.add_hull(above.canvas, #{ margin: 9.0, parts: true });
for (name, i) in story::SEATS {
	let me = name == "me";
	seed(9430 + i);
	let bowl = new_canvas();
	let at = seat(i, 0.8);
	bowl.add(new_circle(at, BOWL_R), otm::over(otm::pen(otm::navy(), 2.2), 3, 5.0));
	bowl.add(new_circle(at, BOWL_R * 0.7), otm::over(otm::pen(otm::navy(), 1.3), 1, 3.0));
	supper.add(bowl.commit_to_editor(`three.bowl.${i}`));
	let out = seat(i, 1.0);
	let away = (out - TABLE).normalized();
	// Off the table's edge, and in from the page's.
	let place = out + away * vec2(172.0, 112.0);
	place.x = place.x.max(146.0).min(W - 146.0);
	let written = write_at(name, place + vec2(0.0, 48.0), otm::hand(otm::mixed(), 66.0, otm::pen(otm::navy(), 1.9), 1.0, 0.0));
	supper.add(written.commit_to_editor(`three.name.${i}`));
	supper_kept.add_hull(written, #{ margin: 7.0, parts: true });
	if !me {
		let drawn = otm::eye(place + vec2(0.0, -34.0), 160.0, me_at, 9450 + i);
		supper_kept.add_hull(drawn, #{ margin: 7.0, parts: true });
		supper.add(drawn.commit_to_editor(`three.eye.${i}`));
	}
}
seed(9470);
let foot_line = write_line(story::TABLE_FOOT, vec2(MARGIN + 40.0, 1835.0), otm::hand(otm::mixed(), 62.0, otm::pen(otm::navy(), 1.8), 1.0, 0.0));
supper.add(foot_line.commit_to_editor("three.foot"));
supper_kept.add_hull(foot_line, #{ margin: 9.0, parts: true });
seed(9480);
supper.add(otm::over_and_over(story::NEVER_ASK, otm::red_hand(), supper_kept, 76.0, 0.6, 1.2, 0.36, 26).commit_to_editor("three.never_ask"));
journal_entry.add(night(3, supper, "top", 0.6));

// ---- the fourth night ----
//
// Counted, shouted and struck out, a red tally beside each line; and a
// note about whose tallies they are.

seed(9500);
let shouting = new_canvas();
const SHOUT_SIZE = 250.0;
let shout_hand = #{
	style: new_style(otm::manic_pen(2.6), new_handwriting_style(#{ pass_end_jitter: 3.0 })),
	type: new_type_style(otm::capitals(), SHOUT_SIZE),
};
let shout = new_canvas();
let shout_x = MARGIN - 10.0;
for letter in story::SHOUT {
	let turned = random_range(-0.09, 0.09);
	let sized = random_range(0.9, 1.12);
	let drawn = new_canvas();
	for pass in 0..4 {
		let written = write_line(letter.to_string(), vec2(0.0, 0.0), shout_hand);
		let middle = written.bounds().center;
		let size = sized * random_range(0.94, 1.06);
		written.translate_by(-middle).scale_by(vec2(size, size));
		written.rotate_around(vec2(0.0, 0.0), turned + random_range(-0.06, 0.06));
		drawn.add(written.translate_by(middle));
	}
	let b = drawn.bounds();
	shout.add(drawn.translate_by(vec2(shout_x - b.min.x, 215.0)));
	shout_x += b.width + SHOUT_SIZE * 0.05;
}
shouting.add(shout.rotate_around(vec2(MARGIN, 215.0), -0.03).commit_to_editor("four.shout"));
let counting = otm::hand(otm::capitals(), 60.0, otm::manic_pen(2.4), 1.0, 1.0);
let tally_pen = otm::pen(otm::red(), 2.8);
tally_pen.min_pressure = 0.3;
for (line, i) in story::COUNTS {
	let y = 425.0 + i * 98.0;
	seed(9510 + i);
	let drawn = write_line(line, vec2(MARGIN + otm::hashed(i + 400) * 45.0, y), counting);
	drawn.add(otm::cross(drawn.bounds(), "black", 2.4, 900 + i * 11));
	shouting.add(drawn.commit_to_editor(`four.count.${i}`));
	let n = story::number(story::LINES[3].sub_string(i, 1));
	shouting.add(otm::tally(n, vec2(955.0 + otm::hashed(i + 420) * 24.0, y - 4.0), 62.0, tally_pen, 1000 + i * 100).canvas.commit_to_editor(`four.tally.${i}`));
}
seed(9530);
let noted = write_block(story::TALLIES_NOTE, vec2(MARGIN, 1560.0), WIDTH, otm::hand(otm::capitals(), 58.0, otm::pen(otm::navy(), 2.2), 1.1, 0.3));
shouting.add(noted.canvas.commit_to_editor("four.note"));
let shouting_kept = new_avoidance_tree();
shouting_kept.add_hull(shouting, #{ margin: 15.0, parts: true });
seed(9535);
shouting.add(otm::over_and_over(story::SHOUT, |size| otm::hand(otm::capitals(), size, otm::pen(otm::navy(), 1.7), 1.0, 0.8), shouting_kept, 74.0, 0.6, 1.3, 0.36, 45).commit_to_editor("four.again"));
journal_entry.add(night(4, shouting, "left", 0.6).add(new_crumple(#{ seed: 9540, depth: 0.7, size: 420.0, wear: 0.35, grime: 0.4 })));

// ---- the fifth night ----
//
// Osanne's braid: one ribbon round twice, over and under itself eleven
// times, its song worked all the way along it, but for the letter at each
// place it goes under. Good night from everybody, in the corners.

seed(9600);
let braided = new_canvas();
const KNOT = vec2(700.0, 950.0);
const KNOT_R = vec2(480.0, 715.0);
const KNOT_WAVE = 0.185;
const RIBBON = 70.0;
const SONG_SIZE = 50.0;
// The ribbon's middle at `t` round, from 0 to 4 PI: two turns, crossing
// itself where t is an odd number of elevenths of PI, and pulled a little out of true.
fn knot(t) {
	let r = 1.0 + global::KNOT_WAVE * (5.5 * t).cos();
	let p = vec2((t - PI() / 2.0).cos(), (t - PI() / 2.0).sin()) * r;
	let q = p + vec2(0.035 * (p.y * 5.0 + 1.0).sin() + 0.02 * (p.x * 7.0).cos(), 0.03 * (p.x * 4.5 + 2.0).sin() + 0.02 * (p.y * 8.0 + 0.6).sin());
	global::KNOT + vec2(q.x * global::KNOT_R.x, q.y * global::KNOT_R.y)
}
const KNOT_STEPS = 220;
// The ribbon from `a` to `b` round, as points along its middle.
fn knot_points(a, b) {
	let n = ((b - a) / (4.0 * PI()) * 22.0 * 24.0).ceiling().to_int().max(4);
	(0..=n).map(|i| knot(a + (b - a) * i / n))
}
let pass_at = |k| (2.0 * k + 1.0) * PI() / 11.0;
let apart = 2.0 * PI() / 11.0;
// What passes over: the ribbon either side of every other crossing.
let overs = new_path();
for n in 0..11 {
	let t = pass_at.call(2 * n + 1);
	overs.append(new_tube(new_polyline(knot_points(t - apart * 0.36, t + apart * 0.36)), RIBBON));
}
let edges = new_path();
let rules = new_path();
let band = new_path();
for n in 0..11 {
	// From one place it goes under to the next, over between.
	let points = knot_points(pass_at.call(2 * n), pass_at.call(2 * n + 2));
	let along = new_polyline(points);
	band.append(new_tube(along, RIBBON));
	for (out, paths) in [RIBBON / 2.0, RIBBON / 2.0 - 8.0] {
		for which in [-1.0, 1.0] {
			let line = [];
			for i in 0..points.len() {
				let dir = (points[(i + 1).min(points.len() - 1)] - points[(i - 1).max(0)]).normalized();
				line.push(points[i] + dir.rotated(PI() / 2.0) * (out * which));
			}
			if paths == 0 { edges.append(new_polyline(line)); } else { rules.append(new_polyline(line)); }
		}
	}
}
// Only the ends go under: each stretch's own middle is on top.
let under = new_path();
for n in 0..11 {
	let t = pass_at.call(2 * n + 1);
	under.append(new_tube(new_polyline(knot_points(t - apart * 0.36, t + apart * 0.36)), RIBBON - 2.0));
}
edges.erase_inside(under, #{ fill_rule: "nonzero" });
rules.erase_inside(under, #{ fill_rule: "nonzero" });
// The rules on top were cut with the rest: put back.
for n in 0..11 {
	let t = pass_at.call(2 * n + 1);
	let points = knot_points(t - apart * 0.36, t + apart * 0.36);
	for which in [-1.0, 1.0] {
		let line = [];
		for i in 0..points.len() {
			let dir = (points[(i + 1).min(points.len() - 1)] - points[(i - 1).max(0)]).normalized();
			line.push(points[i] + dir.rotated(PI() / 2.0) * ((RIBBON / 2.0 - 8.0) * which));
		}
		rules.append(new_polyline(line));
	}
}
let ribbon = new_canvas();
ribbon.add(edges, otm::steady(otm::pen(otm::navy(), 2.4)));
ribbon.add(rules, otm::steady(otm::pen("#2b4184", 1.0)));
braided.add(ribbon.commit_to_editor("five.braid"));

// The song: each letter it hides exactly under a crossing, and those between
// spread evenly from one to the next.
let letters = story::song();
let hidden = (0..letters.len()).filter(|i| letters[i][1]);
let song_hand = #{
	style: new_style(otm::pen(otm::emerald(), 2.0), new_handwriting_style(#{ glyph_rotation_jitter: 0.06, glyph_position_jitter: [1.5, 3.0], glyph_scale_jitter: 0.06 })),
	type: new_type_style(otm::mixed(), SONG_SIZE),
};
let sung = new_canvas();
// How far a letter next to the crossing at `t` is from its middle, to be
// clear of what goes over: further the more aslant they cross.
let clear_of = |t| {
	let along = |t| (knot(t + 0.01) - knot(t - 0.01)).normalized();
	let a = along.call(t);
	let b = along.call(if t < 2.0 * PI() { t + 2.0 * PI() } else { t - 2.0 * PI() });
	let sine = a.dot(b.rotated(PI() / 2.0)).abs();
	(RIBBON / 2.0 + SONG_SIZE * 0.36 * a.dot(b).abs()) / sine + SONG_SIZE * 0.36 + 5.0
};
for n in 0..11 {
	let along = new_polyline(knot_points(pass_at.call(2 * n), pass_at.call(2 * n + 2)));
	let first = hidden[n];
	// The last stretch goes on round to the first: the song's end, then its
	// start, a gap between.
	let between = [];
	let i = first + 1;
	while i < letters.len() && !letters[i][1] { between.push(letters[i][0]); i += 1; }
	if n == 10 {
		between += [" ", " "];
		for i in 0..hidden[0] { between.push(letters[i][0]); }
	}
	// Wide letters take more room than narrow ones, and spaces less.
	let room = between.map(|ch| if ch in "ilftrj.,'" { 0.68 } else if ch == " " { 0.72 } else if ch in "mwTLW" { 1.3 } else { 1.0 });
	let total = 0.0;
	for r in room { total += r; }
	let from_first = clear_of.call(pass_at.call(2 * n));
	let long = along.length() - from_first - clear_of.call(pass_at.call(2 * n + 2) % (4.0 * PI()));
	let unit = long / (total - (room[0] + room[room.len() - 1]) / 2.0);
	let d = from_first - room[0] * unit / 2.0;
	for (ch, j) in between {
		let at = along.point_at(d + room[j] * unit / 2.0);
		d += room[j] * unit;
		if ch == " " { continue; }
		seed(9620 + n * 60 + j);
		sung.add(write_at(ch, at.position, song_hand + #{ turn: at.angle }));
	}
}
braided.add(sung.commit_to_editor("five.song"));

// Inside it, what the keeper has to say about it, an eye between.
let inside_hand = otm::hand(otm::mixed(), 50.0, otm::pen(otm::navy(), 1.7), 0.98, 0.0);
inside_hand.paragraph = new_paragraph_style(#{ layout: "words", align: "center", valign: "center", line_height: 0.98 });
let braid_taken = new_avoidance_tree();
braid_taken.add_region(band, #{ margin: 14.0 });
let gaze = otm::eye(KNOT + vec2(0.0, 20.0), 330.0, KNOT + vec2(0.0, 480.0), 9680);
seed(9681);
braided.add(write_inside_path(story::BRAID_ABOVE, new_rectangle(KNOT + vec2(0.0, -245.0), 560.0, 330.0), inside_hand).canvas.commit_to_editor("five.above"));
braided.add(gaze.commit_to_editor("five.eye"));
seed(9682);
braided.add(write_inside_path(story::BRAID_BELOW, new_rectangle(KNOT + vec2(0.0, 265.0), 520.0, 270.0), inside_hand).canvas.commit_to_editor("five.below"));
seed(9690);
braid_taken.add_region(new_ellipse(KNOT, KNOT_R.x * 0.85, KNOT_R.y * 0.85), #{ margin: 0.0 });
let nights = otm::over_and_over(story::GOOD_NIGHT, otm::red_hand(), braid_taken, 88.0, 0.75, 1.25, 0.4, 11);
braided.add(nights.commit_to_editor("five.good_night"));
journal_entry.add(night(5, braided, "left", 0.45));

// ---- the last night ----
//
// The others' own words, large and plain at last, in the middle; round them
// the keeper's, in the spaces a tree of points cuts the page into; and at
// the foot what the nights come to, and two things left to fill in.

const HEADLINE_WIDTH = 560.0;
const LAST_CENTRE = vec2(W / 2.0, 760.0);
const LAST_FOOT = 1505.0;

// What's drawn covers, its lines cut fine first: curves' bounds reach past
// their ink otherwise.
fn covers(drawn) { drawn.copy().warp(|p| p).bounds() }

seed(9700);
let last = new_canvas();
let headline = new_canvas();
let below = 0.0;
for line in story::HEADLINE {
	let glyphs = otm::capitals();
	glyphs.space_width = 0.45;
	let written = |size| write_line(line, vec2(0.0, 0.0), #{ style: otm::over(otm::pen(otm::red(), 2.0), 6, size * 0.06), type: new_type_style(glyphs, size) });
	let size = 100.0;
	for n in 0..3 { size *= HEADLINE_WIDTH / covers(written.call(size)).width; }
	let drawn = written.call(size);
	let b = covers(drawn);
	headline.add(drawn.translate_by(vec2(-b.min.x, below - b.min.y)));
	below += b.height + 34.0;
}
headline.translate_by(LAST_CENTRE - covers(headline).center);
last.add(headline.commit_to_editor("six.headline"));

// The spaces: the page over its foot cut up by a tree joining scattered
// points, which isn't drawn.
seed(9701);
let area = new_rectangle(vec2(W / 2.0, LAST_FOOT / 2.0), W, LAST_FOOT);
let points = distribute_points("poisson_disk", 26, area);
let tree = new_edges(points, points.spanning_tree(#{ algorithm: "shortest_path", metric: "squared_euclidean", root: nearest(points, LAST_CENTRE) }));
let cut = new_canvas().add(headline).add(tree, otm::steady(new_brush_style("#000000", "Rough Ink", #{ brush_size: 9.0 })));
let spaces = free_regions(area, cut, #{ resolution: 5.0, min_width: 60.0 });
// Round the headline from the top left, sunwise.
let round_from = |shape| {
	let a = (shape.bounds().center - LAST_CENTRE).angle() + PI() * 0.8;
	if a < 0.0 { a + 2.0 * PI() } else { a }
};
spaces.sort(|a, b| round_from.call(a) < round_from.call(b));
let kept = covers(headline);
let keep_out = new_avoidance_tree().add_region(new_rectangle(kept.center, kept.width, kept.height), #{ margin: 14.0 });
let turns = [];
seed(9702);
for space in spaces { turns.push(random_range(-0.55, 0.55)); }
let text = "";
for (paragraph, n) in story::CONFESSION { text += if n > 0 { "   " + paragraph } else { paragraph }; }
fn last_hand(size) {
	new_handwriting_style(#{ glyph_rotation_jitter: 0.13, glyph_position_jitter: [size * 0.07, size * 0.12], glyph_scale_jitter: 0.12, stroke_point_jitter: size * 0.02 })
}
let size = 60.0;
let placed = [];
loop {
	seed(9703);
	placed = [];
	let glyphs = otm::mixed().glyphs(text);
	for (space, i) in spaces {
		if glyphs.is_empty() { break; }
		let set = new_textbox(#{
			shape: space,
			style: new_style(otm::pen(otm::navy(), 1.7), last_hand(size)),
			type: new_type_style(otm::mixed(), size, #{ glyph_outline_gap: 0.115 }),
			paragraph: new_paragraph_style(#{ layout: "words", break_words: true, line_height: 0.8, angle: turns[i], clearance: 2.0 }),
			avoid: keep_out,
		}).fill(glyphs);
		placed.push(set.placed);
		glyphs = set.unplaced;
		while !glyphs.is_empty() && glyphs[0].is_blank { glyphs.remove(0); }
	}
	if glyphs.is_empty() { break; }
	size *= 0.97;
}
// Near the cuts it's green.
let writing = new_canvas();
for glyphs in placed {
	for glyph in glyphs {
		if glyph.is_blank { continue; }
		let near = false;
		for point in glyph.path().points { if tree.distance_to(point) < 40.0 { near = true; break; } }
		writing.add(glyph, new_style(otm::pen(if near { otm::emerald() } else { otm::navy() }, 1.7), last_hand(size)));
	}
}
last.add(writing.commit_to_editor("six.writing"));

// The foot: seven pairs of tallies, the night over how far into its line.
seed(9720);
let foot = new_canvas();
let foot_hand = otm::hand(otm::mixed(), 54.0, otm::pen(otm::navy(), 1.8), 1.0, 0.0);
foot.add(write_line(story::LAST_ASK, vec2(MARGIN, LAST_FOOT + 45.0), foot_hand));
let pair_pen = otm::pen(otm::red(), 2.4);
pair_pen.min_pressure = 0.3;
for (pair, i) in story::PAIRS {
	let x = 165.0 + i * 168.0;
	for (n, row) in pair {
		let y = LAST_FOOT + 118.0 + row * 72.0;
		let wide = otm::tally(n, vec2(0.0, 0.0), 48.0, pair_pen, 5000 + i * 200 + row * 90);
		let b = wide.canvas.bounds();
		foot.add(wide.canvas.translate_by(vec2(x - b.center.x, y)));
	}
	foot.add(new_line(vec2(x - 58.0, LAST_FOOT + 154.0 + otm::hashed(i) * 6.0), vec2(x + 58.0, LAST_FOOT + 151.0)), otm::steady(pair_pen));
}
let blank = otm::over(otm::pen(otm::navy(), 1.8), 2, 5.0);
for (line, i) in [story::LAST_NAME, story::LAST_COUNT] {
	let y = LAST_FOOT + 275.0 + i * 78.0;
	let written = write_line(line, vec2(MARGIN, y), foot_hand);
	let x = written.bounds().max.x + 26.0;
	foot.add(written);
	foot.add(new_line(vec2(x, y + 26.0), vec2(W - MARGIN - 60.0, y + 22.0)), blank);
}
last.add(foot.commit_to_editor("six.foot"));
journal_entry.add(night(6, last, "right", 0.38));
