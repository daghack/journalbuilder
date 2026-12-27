// What Lives in the Walls: a house's spiders and scorpions have to be told
// when somebody in it dies. She can't, so she tells them something else,
// and they go to find out. In Event 22's hands and inks, with its eyes,
// ribbon, struck names, scribbles, snakes and water, each put to some other
// use: a hearth of what she said, a web with her torn page hung in it, nine
// scorpions shining round a moon, a map, a man let down on threads, and a
// shaft. What's hidden, and how, is in lib/in_the_walls_story, and
// checks/in_the_walls reads it back.
import "lib/in_the_walls" as walls;
import "lib/in_the_walls_story" as story;
import "lib/tell_the_bees" as bees;
import "lib/tell_the_bees_story" as read;
import "lib/one_too_many" as otm;

const W = 1400.0;
const H = 1900.0;
const DARK = "#0a1024";

fn leaf(name, size, drawn, k) { bees::soaked(new_page(#{ name: name, size: size }).add(drawn), k) }
// Her hand, with nothing in it but letters: for writing on lines.
fn plain(size) {
	let hand = bees::hand(size, 1.0, 0.0);
	hand.remove("spans");
	hand.style.baseline_wander = 0.0;
	hand
}
// `text` in silk on the dark, in `shape`, each letter knocked off true.
fn lit(text, shape, size, wide, align) {
	let set = new_textbox(#{
		shape: shape, type: new_type_style(otm::mixed(), size, #{ glyph_outline_gap: 0.115 }),
		style: new_style(bees::quill(1.0), new_handwriting_style()),
		paragraph: new_paragraph_style(#{ layout: "words", line_height: 1.02, align: align }),
	}).fill(otm::mixed().glyphs(text));
	assert(set.unplaced.is_empty(), `"${text}" doesn't fit in the dark`);
	for glyph in set.placed {
		if !glyph.is_blank { glyph.translate_by(vec2(random_range(-1.0, 1.0) * size * 0.035, random_range(-1.0, 1.0) * size * 0.06)); }
	}
	new_canvas().add(bees::as_bands(set.placed, wide).flood(#{ color: bees::PALE }, #{ fill_rule: "nonzero" }))
}

// ---- one: telling them ----
//
// A hearth, a word of hers to a stone; what's in it, looking out; spiders let
// down from the top of the page and scorpions come up from the bottom.

seed(100);
let one = new_canvas();
one.add(write_block(story::RULE, vec2(80.0, 130.0), 900.0, bees::hand(48.0, 0.98, 0.0)).canvas.commit_to_editor("one.rule"));
const LEFT = 60.0;
const RIGHT = 1130.0;
const TOP = 700.0;
const COURSES = 9;
const COURSE = 112.0;
const MOUTH = vec2(595.0, 1708.0);
const MOUTH_WIDE = 236.0;
const MOUTH_TALL = 452.0;
// How far each way the fire's mouth is open at `y`.
fn mouth(y) {
	let up = (global::MOUTH.y - y) / global::MOUTH_TALL;
	if up >= 1.0 { 0.0 } else if up < 0.45 { global::MOUTH_WIDE } else { global::MOUTH_WIDE * (1.0 - ((up - 0.45) / 0.55) ** 2.0) ** 0.5 }
}
// The runs of wall there are to set stones in, along each course and then
// the next, the mouth parting some.
let runs = [];
for n in 0..COURSES {
	let y = TOP + COURSE * n;
	let open = mouth(y + COURSE * 0.7);
	if open < 30.0 { runs.push([y, LEFT, RIGHT]); continue; }
	runs.push([y, LEFT, MOUTH.x - open - 6.0]);
	runs.push([y, MOUTH.x + open + 6.0, RIGHT]);
}
// As many words to a run as go, as large as lets them all in.
let size = 84.0;
let laid = [];
while laid.is_empty() {
	let words = story::TOLD.split(" ");
	let hand = plain(size);
	let sets = [];
	for run in runs {
		let set = [];
		let full = 0.0;
		while !words.is_empty() {
			let wide = write_line(words[0], vec2(0.0, 0.0), hand).bounds().width + 46.0;
			if full + wide > run[2] - run[1] { break; }
			set.push([words.remove(0), wide]);
			full += wide;
		}
		sets.push(#{ run: run, set: set, full: full });
	}
	if words.is_empty() { laid = sets; } else { size *= 0.98; }
}
const EARTHS = ["rgba(196, 150, 86, 0.50)", "rgba(170, 118, 70, 0.45)", "rgba(206, 172, 116, 0.50)", "rgba(150, 126, 100, 0.45)", "rgba(184, 106, 62, 0.40)"];
let wall = new_canvas();
// What's behind the top of its mouth: a stone from one side to the other.
seed(1090);
for n in 0..COURSES {
	let y = TOP + COURSE * n;
	let open = mouth(y + COURSE * 0.7);
	if open >= 30.0 && mouth(y) < open { wall.add(walls::stone(vec2(MOUTH.x - open - 6.0, y), vec2(MOUTH.x + open + 6.0, y + COURSE), "rgba(150, 126, 100, 0.55)")); }
}
let said = new_canvas();
let k = 0;
for row in laid {
	let run = row.run;
	if row.set.is_empty() {
		seed(1100 + k);
		k += 1;
		wall.add(walls::stone(vec2(run[1], run[0]), vec2(run[2], run[0] + COURSE), EARTHS[k % 5]));
		continue;
	}
	let more = (run[2] - run[1] - row.full) / row.set.len();
	let x = run[1];
	for entry in row.set {
		seed(1100 + k);
		let to = x + entry[1] + more;
		wall.add(walls::stone(vec2(x, run[0]), vec2(to, run[0] + COURSE), EARTHS[(k * 3 + k / 4) % 5]));
		said.add(write_at(entry[0], vec2((x + to) / 2.0, run[0] + COURSE * 0.48), plain(size)));
		x = to;
		k += 1;
	}
}
one.add(wall.commit_to_editor("one.wall"));
one.add(said.commit_to_editor("one.told"));
// The mantel over it, and the floor.
seed(120);
let mantel = new_path();
for n in 0..5 { mantel.append(new_line(vec2(34.0 + n * 3.0, TOP - 34.0 + n * 7.5), vec2(1158.0 - n * 4.0, TOP - 36.0 + n * 7.5))); }
one.add(new_canvas().add(mantel, bees::line(bees::INK, 3.0)).commit_to_editor("one.mantel"));
// Its mouth, dark, and what's in it: eight, as a spider has.
let opening = [vec2(MOUTH.x - MOUTH_WIDE, MOUTH.y + 4.0)];
for n in 0..=24 {
	let a = PI() + n * PI() / 24.0;
	opening.push(vec2(MOUTH.x + a.cos() * MOUTH_WIDE, MOUTH.y - MOUTH_TALL * 0.45 + a.sin() * MOUTH_TALL * 0.55));
}
opening.push(vec2(MOUTH.x + MOUTH_WIDE, MOUTH.y + 4.0));
let hole = new_polyline(opening, #{ closed: true });
let within = new_canvas();
within.add(hole.flood(#{ color: DARK }, #{ ragged: 4.0 })).add(hole, bees::line(bees::INK, 3.4));
for (eye, i) in [[-92.0, -190.0, 168.0], [92.0, -190.0, 168.0], [-172.0, -272.0, 74.0], [172.0, -272.0, 74.0], [-66.0, -300.0, 88.0], [66.0, -300.0, 88.0], [-112.0, -96.0, 62.0], [112.0, -96.0, 62.0]] {
	let at = MOUTH + vec2(eye[0], eye[1]);
	let much = eye[2] / 178.0;
	let bare = new_curve([at + vec2(-98.0, 4.0) * much, at + vec2(0.0, -48.0) * much, at + vec2(98.0, 4.0) * much, at + vec2(0.0, 44.0) * much], #{ closed: true });
	within.add(bare.flood(#{ color: "#e9dcb8" }, #{ ragged: 1.5 }));
	within.add(otm::eye(at, eye[2], vec2(700.0, 560.0), 150 + i));
}
one.add(within.commit_to_editor("one.watching"));
one.add(bees::key(vec2(1010.0, 470.0), 210.0, 0.35).commit_to_editor("one.key"));
// Spiders, each let down on what she's asking.
for (drop, i) in [[1052.0, 335.0], [1126.0, 590.0], [1198.0, 1180.0], [1270.0, 860.0], [1342.0, 1400.0]] {
	seed(160 + i);
	let spun = new_curve([vec2(drop[0] + 5.0, -10.0), vec2(drop[0] - 4.0, drop[1] * 0.5), vec2(drop[0], drop[1])]);
	one.add(bees::hum(spun, if i % 2 == 0 { "where is he?" } else { "where is he??" }, 42.0, otm::red()).commit_to_editor(`one.asking.${i}`));
	one.add(walls::spider(vec2(drop[0], drop[1] + 40.0), 78.0, PI() + random_range(-0.2, 0.2), bees::INK, true).commit_to_editor(`one.spider.${i}`));
}
// Scorpions from under the hearth, tails up.
for (s, i) in [[1050.0, 1792.0, -1.35, 0.30], [1240.0, 1640.0, -0.5, -0.32], [780.0, 1820.0, 1.3, -0.30]] {
	seed(180 + i);
	let parts = walls::scorpion_parts(vec2(s[0], s[1]), s[2], 84.0, 6, 21.0, s[3]);
	one.add(walls::scorpion(parts, bees::INK, bees::INK, false).commit_to_editor(`one.scorpion.${i}`));
}
seed(190);
one.add(write_block(story::AFTER, vec2(80.0, 1786.0), 560.0, bees::hand(42.0, 0.96, 0.0)).canvas.commit_to_editor("one.after"));
journal_entry.add(leaf("in_the_walls_1", vec2(W, H), one, 6100));

// ---- two: the web ----
//
// All over the top of the page and off its edges, a letter to a gap; and in
// the corners, done up in silk, what else it's caught.

seed(200);
let two = new_canvas();
const HUB = vec2(690.0, 690.0);
const FIRST = 104.0;
const TURN = 74.0;
let letters = read::bare(story::WEB);
let count = letters.len();
let cross = |m| walls::crossing(HUB, story::SPOKES, FIRST, TURN, m);
let spokes = new_path();
for k in 1..story::SPOKES {
	let to = (cross.call(k) - HUB).normalized();
	spokes.append(new_line(HUB + to * 22.0, HUB + to * 1000.0));
}
spokes.append(new_line(cross.call(story::SPOKES), vec2(HUB.x, -20.0)));
spokes.erase_outside(new_rectangle(vec2(W / 2.0, 690.0), W, 1384.0));
let spun = new_path();
for m in 0..count + story::SPOKES { spun.append(walls::hung(cross.call(m), cross.call(m + 1), HUB, 0.16)); }
// Past the last of them it's torn, a length here and there.
for m in count + story::SPOKES..count + story::SPOKES * 4 {
	if otm::hashed(m * 3) < 0.42 { continue; }
	let length = walls::hung(cross.call(m), cross.call(m + 1), HUB, 0.2);
	let b = length.bounds();
	if b.min.x > 6.0 && b.max.x < W - 6.0 && b.min.y > 6.0 && b.max.y < 1370.0 { spun.append(length); }
}
let silk = new_style(new_brush_style("rgba(43, 65, 132, 0.85)", "Rough Ink", #{ brush_size: 1.7, min_pressure: 0.2, max_pressure: 0.55, pressure_profile: "taper", pressure_wander: 0.25 }), new_handwriting_style());
two.add(new_canvas().add(spokes, silk).add(spun, silk).commit_to_editor("two.web"));
// Where she starts.
two.add(new_canvas().add(new_line(HUB + vec2(0.0, -24.0), cross.call(story::SPOKES)), otm::steady(otm::pen(otm::red(), 3.4))).commit_to_editor("two.start"));
let hung_up = new_canvas();
for m in 0..count {
	seed(220 + m);
	let gap = [cross.call(m), cross.call(m + 1), cross.call(m + story::SPOKES), cross.call(m + story::SPOKES + 1)];
	let middle = (gap[0] + gap[1] + gap[2] + gap[3]) / 4.0;
	middle += (HUB - middle).normalized() * 7.0;
	hung_up.add(write_at(letters.sub_string(m, 1), middle, #{
		style: new_style(bees::quill(2.2), new_handwriting_style(#{ glyph_rotation_jitter: 0.16, glyph_scale_jitter: 0.06 })),
		type: new_type_style(otm::capitals(), ((gap[1] - gap[0]).length() * 0.95).min(50.0)),
	}));
}
two.add(hung_up.commit_to_editor("two.letters"));
two.add(walls::spider(HUB, 150.0, 0.0, bees::INK, true).commit_to_editor("two.spider"));
// Eyes, wrapped, looking in at the middle.
for (eye, i) in [[118.0, 108.0], [330.0, 60.0], [1296.0, 128.0], [1090.0, 62.0], [96.0, 330.0], [1318.0, 372.0], [92.0, 1180.0], [1310.0, 1130.0], [230.0, 1310.0], [1180.0, 1290.0]] {
	seed(700 + i);
	let at = vec2(eye[0], eye[1]);
	let bundle = new_canvas();
	let shell = new_ellipse(at, 60.0, 40.0);
	bundle.add(shell.flood(#{ color: "rgba(238, 228, 202, 0.92)" }, #{ ragged: 2.0 }));
	bundle.add(otm::eye(at, 92.0, HUB, 700 + i));
	let wrap = new_path();
	for n in 0..9 {
		let x = -52.0 + n * 13.0 + random_range(-4.0, 4.0);
		let tall = 40.0 * (1.0 - (x / 62.0) ** 2.0).max(0.05) ** 0.5;
		if x.abs() < 20.0 { continue; }
		wrap.append(new_curve([at + vec2(x - 6.0, -tall), at + vec2(x + 7.0, 0.0), at + vec2(x - 4.0, tall)]));
	}
	for n in 0..4 { let a = random_range(0.0, 2.0 * PI()); wrap.append(new_line(at + vec2(a.cos() * 60.0, a.sin() * 40.0), at + vec2(a.cos() * 128.0, a.sin() * 104.0))); }
	wrap.append(shell);
	two.add(bundle.add(wrap, silk).commit_to_editor(`two.eye.${i}`));
}
seed(240);
two.add(write_block(markdown(story::COAT), vec2(80.0, 1475.0), 730.0, bees::hand(46.0, 0.98, 0.1)).canvas.commit_to_editor("two.coat"));
seed(241);
two.add(write_block(story::SPUN, vec2(900.0, 1500.0), 420.0, bees::hand(44.0, 0.98, 0.0)).canvas.commit_to_editor("two.spun"));
// The one with claws, going off.
two.add(walls::scorpion(walls::scorpion_parts(vec2(520.0, 1846.0), PI() / 2.0, 58.0, 6, 15.0, -0.12), bees::INK, bees::INK, false).commit_to_editor("two.scorpion"));
journal_entry.add(leaf("in_the_walls_2", vec2(W, H), two, 6200));

// ---- three: what shines ----
//
// Before it's light. A moon, which is where there's paper to write on, and
// round it in the dark nine of them, with a thread let down by each.

seed(300);
let three = new_canvas();
three.add(new_rectangle(vec2(W, H) / 2.0, W - 64.0, H - 64.0).flood(#{ color: DARK }, #{ ragged: 16.0, grain: 0.03 }).commit_to_editor("three.dark"));
const MOON = vec2(700.0, 945.0);
const MOON_WIDE = 372.0;
let moon = new_circle(MOON, MOON_WIDE);
let risen = new_canvas().add(moon.flood(#{ color: "#eadcb4" }, #{ ragged: 2.0 }));
for crater in [[-215.0, -205.0, 60.0], [235.0, 190.0, 78.0], [-250.0, 150.0, 40.0], [110.0, -285.0, 42.0], [40.0, 300.0, 46.0]] {
	risen.add(new_circle(MOON + vec2(crater[0], crater[1]), crater[2]).flood(#{ color: "rgba(150, 128, 84, 0.24)" }, #{ texture: "wash" }));
}
three.add(risen.commit_to_editor("three.moon"));
seed(301);
let reading = bees::hand(46.0, 1.0, 0.0);
reading.remove("spans");
reading.style.baseline_wander = 2.0;
reading.paragraph = new_paragraph_style(#{ layout: "words", align: "center", valign: "center", line_height: 1.0 });
let inside = write_inside_path(story::SHINING, new_circle(MOON, MOON_WIDE - 16.0), reading);
assert(inside.rest == "", `the moon hasn't room for "${inside.rest}"`);
three.add(inside.canvas.commit_to_editor("three.shining"));
let rim = [];
for n in 0..=48 { let a = -PI() / 2.0 + n * PI() * 2.0 / 48.4; rim.push(MOON + vec2(a.cos(), a.sin()) * (MOON_WIDE + 36.0)); }
three.add(bees::hum(new_curve(rim), "he is not at market we know where he is", 42.0, "#d2452f").commit_to_editor("three.round"));
let stars = new_path();
for p in distribute_points("poisson_disk", 150, new_rectangle(vec2(W, H) / 2.0, W - 130.0, H - 130.0)) {
	if p.distance(MOON) > MOON_WIDE + 80.0 { stars.append(new_circle(p, random_range(0.8, 2.3))); }
}
three.add(new_canvas().add(stars.flood(#{ color: "#a99c78" }, #{ fill_rule: "nonzero" })).commit_to_editor("three.stars"));
// Each: where its tail starts.
const PERCHES = [[190.0, 420.0], [480.0, 335.0], [860.0, 335.0], [235.0, 1530.0], [165.0, 905.0], [1160.0, 440.0], [1140.0, 1500.0], [660.0, 1582.0], [1238.0, 960.0]];
for (stone, i) in story::STONES {
	seed(320 + i);
	let at = vec2(PERCHES[i][0], PERCHES[i][1]);
	let shining = new_canvas();
	let above = if i == 7 { 186.0 } else { 262.0 };
	shining.add(walls::silk(new_line(at + vec2(0.0, -above), at + vec2(0.0, -above + 44.0)), 1.8, "#c9b98c"));
	shining.add(walls::silk(new_line(at + vec2(0.0, -above + 44.0), at).dashed(3.0, 10.0), 2.4, "#c9b98c"));
	let parts = walls::scorpion_parts(at, degrees(stone[2]), 74.0, stone[3], 16.0, 0.0);
	shining.add(walls::scorpion(parts, walls::SHINE, walls::SHINE, true));
	three.add(shining.commit_to_editor(`three.scorpion.${i}`));
	three.add(lit(stone[0], new_rectangle(at + vec2(0.0, 166.0), 330.0, 84.0), 48.0, 3.7, "center").commit_to_editor(`three.name.${i}`));
}
three.add(lit(story::WONT_SAY, new_rectangle(vec2(700.0, 1826.0), 1200.0, 84.0), 43.0, 3.4, "center").commit_to_editor("three.wont_say"));
journal_entry.add(leaf("in_the_walls_3", vec2(W, H), three, 6300));

// ---- four: the map ----

seed(400);
const MAP = vec2(2400.0, 1700.0);
let four = new_canvas();
// The hill, hachured: short strokes run down off each of its rings.
let hill = new_path();
for n in 0..5 {
	let far = 150.0 + n * 78.0;
	let steps = (far * 0.34).to_int();
	for i in 0..steps {
		let a = (i + random_range(-0.2, 0.2)) * 2.0 * PI() / steps;
		let way = vec2(a.cos() * 1.18, a.sin() * 0.80);
		let swell = 1.0 + 0.14 * (a * 3.0 + n * 0.4).sin();
		if otm::hashed(i * 7 + n * 131) < 0.2 { continue; }
		hill.append(new_line(vec2(1600.0, 930.0) + way * far * swell, vec2(1600.0, 930.0) + way * (far * swell + random_range(16.0, 34.0))));
	}
}
four.add(new_canvas().add(hill, bees::line("rgba(43, 65, 132, 0.34)", 1.4)).commit_to_editor("four.hill"));
// The wash, which is a ribbon, with no water in it.
const WASH = [vec2(2470.0, 520.0), vec2(2290.0, 560.0), vec2(2170.0, 700.0), vec2(2210.0, 890.0), vec2(2130.0, 1090.0), vec2(2090.0, 1290.0), vec2(1930.0, 1430.0), vec2(1700.0, 1450.0), vec2(1480.0, 1530.0), vec2(1230.0, 1500.0), vec2(1010.0, 1600.0), vec2(900.0, 1760.0)];
let bed = new_tube(WASH, |t| 76.0 + 8.0 * (t * 21.0).sin());
let wash = new_canvas();
wash.add(bed.flood(#{ color: "rgba(206, 160, 92, 0.45)" }, #{ texture: "wash", ragged: 2.0 }));
wash.add(bed, otm::steady(bees::quill(2.8)));
wash.add(new_tube(WASH, |t| 58.0 + 8.0 * (t * 21.0).sin()), otm::steady(bees::quill(1.2)));
let back = WASH;
back.reverse();
let says = #{ style: otm::steady(otm::pen(otm::emerald(), 1.9)), type: new_type_style(otm::mixed(), 39.0, #{ glyph_tracking: 0.03 }), from: 170.0 };
let along = new_curve(back).write_along(story::WASH_SAYS, says);
assert(along.rest == "", "the wash runs out");
wash.add(along.canvas);
four.add(wash.commit_to_editor("four.wash"));
let road = new_curve([vec2(60.0, 250.0), vec2(330.0, 330.0), vec2(560.0, 400.0), vec2(905.0, 700.0), vec2(1090.0, 1010.0), vec2(1010.0, 1215.0)]);
four.add(new_canvas().add(new_tube(road, 17.0).dashed(120.0, 9.0), bees::line(bees::INK, 1.8)).commit_to_editor("four.road"));

fn house(at, w, h) {
	let lines = new_polyline([at + vec2(-w / 2.0, 0.0), at + vec2(-w / 2.0, -h * 0.5), at + vec2(-w * 0.34, -h), at + vec2(w * 0.42, -h), at + vec2(w / 2.0, -h * 0.5), at + vec2(w / 2.0, 0.0)], #{ closed: true });
	let out = new_canvas().add(lines.flood(#{ color: "rgba(214, 178, 120, 0.6)" }, #{ texture: "wash" }));
	lines.append(new_line(at + vec2(-w / 2.0, -h * 0.5), at + vec2(w / 2.0, -h * 0.5)));
	lines.append(new_rectangle(at + vec2(w * 0.06, -h * 0.17), w * 0.14, h * 0.34));
	out.add(lines, bees::line(bees::INK, 2.2))
}
// A well: its ring of stones, and over it posts and a roller.
fn well(at, size, rope) {
	let out = new_canvas();
	let ring = new_ellipse(at, size * 0.42, size * 0.15);
	out.add(ring.flood(#{ color: global::DARK }));
	let lines = new_path().append(ring).append(new_ellipse(at, size * 0.54, size * 0.22));
	for n in 0..11 { let a = n * 2.0 * PI() / 11.0; lines.append(new_line(at + vec2(a.cos() * size * 0.42, a.sin() * size * 0.15), at + vec2(a.cos() * size * 0.54, a.sin() * size * 0.22))); }
	lines.append(new_line(at + vec2(-size * 0.5, size * 0.06), at + vec2(-size * 0.42, -size * 0.86)));
	lines.append(new_line(at + vec2(size * 0.5, size * 0.06), at + vec2(size * 0.42, -size * 0.86)));
	lines.append(new_line(at + vec2(-size * 0.56, -size * 0.80), at + vec2(size * 0.56, -size * 0.80)));
	lines.append(new_line(at + vec2(-size * 0.54, -size * 0.74), at + vec2(size * 0.54, -size * 0.74)));
	out.add(lines, bees::line(bees::INK, 2.4));
	// The rope: down into it, or what's left of it.
	let foot = if rope { 0.0 } else { -0.44 };
	out.add(new_line(at + vec2(size * 0.04, -size * 0.80), at + vec2(size * 0.03, size * foot)), bees::line("#7a4d1c", 3.2));
	if !rope { for x in [-0.05, 0.0, 0.03, 0.08] { out.add(new_line(at + vec2(size * 0.03, size * (foot - 0.02)), at + vec2(size * (0.03 + x), size * (foot + 0.09))), bees::line("#7a4d1c", 1.3)); } }
	out
}
seed(410);
four.add(house(vec2(985.0, 1262.0), 120.0, 74.0).commit_to_editor("four.home"));
four.add(house(vec2(2235.0, 1330.0), 128.0, 76.0).commit_to_editor("four.barn"));
four.add(well(vec2(2010.0, 330.0), 108.0, true).commit_to_editor("four.new_well"));
four.add(new_canvas().add(new_circle(vec2(300.0, 1130.0), 40.0), bees::line(bees::INK, 2.4)).add(new_circle(vec2(300.0, 1130.0), 30.0), bees::line(bees::INK, 1.4)).commit_to_editor("four.cistern"));
// Thorn, dry, here and there.
let thorn = new_path();
for p in [[150.0, 700.0], [215.0, 735.0], [285.0, 690.0], [180.0, 800.0], [260.0, 812.0], [1890.0, 780.0], [1950.0, 900.0], [600.0, 1210.0], [1520.0, 1320.0], [2330.0, 980.0], [1330.0, 330.0], [1760.0, 330.0]] {
	let at = vec2(p[0], p[1]);
	for n in 0..7 {
		let a = -PI() / 2.0 + (n - 3) * 0.36 + random_range(-0.1, 0.1);
		let tip = at + vec2(a.cos(), a.sin()) * random_range(28.0, 46.0);
		thorn.append(new_curve([at, (at + tip) / 2.0 + vec2(random_range(-4.0, 4.0), 0.0), tip]));
		thorn.append(new_line((at + tip * 2.0) / 3.0, (at + tip * 2.0) / 3.0 + vec2(random_range(-10.0, 10.0), -9.0)));
	}
}
four.add(new_canvas().add(thorn, bees::line("#24563a", 1.7)).commit_to_editor("four.thorn"));
// The nine stones, and the thing she's put in and not put a name to.
for (stone, i) in story::STONES {
	seed(430 + i);
	four.add(walls::cairn(stone[1] + vec2(0.0, 40.0), 84.0).commit_to_editor(`four.stone.${i}`));
}
seed(445);
four.add(well(story::OLD_WELL, 118.0, false).commit_to_editor("four.unnamed"));
seed(450);
let sun = new_circle(vec2(2400.0, 1560.0), 82.0);
let rays = new_path();
for n in 0..7 { let a = PI() / 2.0 + (n + 0.9) * PI() / 8.0; let to = vec2(a.cos(), a.sin()); rays.append(new_line(vec2(2400.0, 1560.0) + to * 98.0, vec2(2400.0, 1560.0) + to * random_range(136.0, 166.0))); }
let page_in = new_rectangle(vec2(1172.0, 830.0), 2344.0, 1640.0);
sun.erase_outside(page_in);
rays.erase_outside(page_in);
four.add(new_canvas().add(sun, bees::line("#a86408", 3.4)).add(rays, bees::line("#a86408", 2.6)).commit_to_editor("four.sun"));

// Where she has looked, scribbled out.
seed(420);
let looked = new_canvas();
for place in [[vec2(2010.0, 296.0), 112.0, 122.0, 3], [vec2(2235.0, 1300.0), 110.0, 75.0, 2], [vec2(300.0, 1130.0), 92.0, 74.0, 2], [vec2(215.0, 750.0), 125.0, 85.0, 1], [vec2(2180.0, 760.0), 80.0, 130.0, 1]] {
	for pass in 0..place[3] {
		let points = [];
		let x = -1.0;
		let up = 1.0;
		while x < 1.0 {
			points.push(place[0] + vec2(x * place[1] + up * 14.0, -up * (1.0 - x * x).max(0.02) ** 0.5 * place[2] * random_range(0.72, 1.08)).rotated(pass * 0.8 - 0.15));
			x += random_range(12.0, 26.0) / place[1];
			up = -up;
		}
		looked.add(new_curve(points), new_style(new_brush_style("rgba(163, 38, 27, 0.62)", "Rough Ink", #{ brush_size: 1.9, min_pressure: 0.15, max_pressure: 0.5, pressure_profile: "taper", pressure_wander: 0.3, color_jitter: 0.05 }), new_handwriting_style(#{ stroke_point_jitter: 1.5 })));
	}
}
four.add(looked.commit_to_editor("four.looked"));
// Names, and what's struck off.
for (stone, i) in story::STONES {
	seed(460 + i);
	four.add(write_at(stone[0], stone[1] + vec2(0.0, 78.0), plain(38.0)).commit_to_editor(`four.name.${i}`));
}
for (label, i) in [
	["home", vec2(860.0, 1236.0), 42.0, ""], ["Fuller's barn", vec2(2225.0, 1410.0), 42.0, "green"], ["the new well", vec2(2015.0, 478.0), 44.0, "blue"],
	["cistern", vec2(300.0, 1232.0), 42.0, "black"], ["market", vec2(175.0, 360.0), 46.0, "green"], ["the wash", vec2(2300.0, 700.0), 40.0, "blue"], ["sun up", vec2(2190.0, 1600.0), 44.0, ""],
] {
	seed(480 + i);
	let written = write_at(label[0], label[1], plain(label[2]));
	if label[3] != "" { written.add(otm::cross(written.bounds(), label[3], 3.0, 480 + i)); }
	four.add(written.commit_to_editor(`four.label.${i}`));
}
for (note, i) in [["so I said", vec2(190.0, 422.0)], ["looked here", vec2(2262.0, 196.0)], ["and with the dogs", vec2(2262.0, 262.0)], ["and with a lamp", vec2(1745.0, 210.0)], ["nobody goes by the old workings, they say", vec2(1660.0, 700.0)]] {
	seed(500 + i);
	four.add(write_at(note[0], note[1], plain(35.0)).commit_to_editor(`four.note.${i}`));
}
for (told, i) in [[[[120.0, 640.0], [215.0, 618.0], [330.0, 642.0]], "not here"], [[[170.0, 1050.0], [300.0, 1012.0], [430.0, 1052.0]], "not here"], [[[2160.0, 1232.0], [2258.0, 1196.0], [2362.0, 1228.0]], "not here"], [[[1830.0, 160.0], [2010.0, 118.0], [2190.0, 150.0]], "not here"]] {
	seed(510 + i);
	four.add(bees::hum(new_curve(told[0].map(|p| vec2(p[0], p[1]))), told[1], 42.0, otm::red()).commit_to_editor(`four.red.${i}`));
}
seed(520);
four.add(write_line("Where I have looked", vec2(640.0, 185.0), bees::hand(96.0, 1.0, 0.0)).commit_to_editor("four.title"));
let ticks = new_line(vec2(130.0, 1605.0), vec2(630.0, 1605.0));
for n in 0..=5 { ticks.append(new_line(vec2(130.0 + n * story::FURLONG, 1591.0), vec2(130.0 + n * story::FURLONG, 1619.0))); }
four.add(new_canvas().add(ticks, bees::line(bees::INK, 2.2)).commit_to_editor("four.furlongs"));
four.add(write_line("five furlongs", vec2(480.0, 1662.0), plain(38.0)).commit_to_editor("four.furlong_says"));
// It's been in a drawer: a web across the corner, over the road to market.
let corner = new_path();
let ends = [vec2(470.0, 0.0), vec2(415.0, 132.0), vec2(330.0, 236.0), vec2(205.0, 300.0), vec2(0.0, 520.0)];
for end in ends { corner.append(new_line(vec2(0.0, 0.0), end)); }
for t in [0.22, 0.38, 0.53, 0.67, 0.80, 0.93] { for n in 0..4 { corner.append(walls::hung(ends[n] * t, ends[n + 1] * t, vec2(0.0, 0.0), 0.16)); } }
four.add(new_canvas().add(corner, silk).add(walls::spider(vec2(243.0, 172.0), 84.0, 2.2, bees::INK, true)).commit_to_editor("four.corner"));
// Snakes, on the hill: they'd be there anyway.
for (s, i) in [[vec2(1960.0, 1035.0), vec2(1850.0, 1000.0), 250.0], [vec2(1395.0, 1375.0), vec2(1500.0, 1400.0), 230.0]] {
	four.add(new_canvas().add(art::snake(s[0], s[1], s[2], #{ max_width: 15.0, seed: 60 + i }).outline, otm::steady(otm::pen(otm::ink("green"), 2.6))).commit_to_editor(`four.snake.${i}`));
}
let creases = new_line(vec2(0.0, 846.0), vec2(MAP.x, 853.0));
for x in [600.0, 1200.0, 1800.0] { creases.append(new_line(vec2(x, 0.0), vec2(x + 4.0, MAP.y))); }
let spilt = new_path().append(new_ellipse(vec2(2060.0, 260.0), 330.0, 250.0)).append(new_ellipse(vec2(2300.0, 130.0), 260.0, 200.0));
journal_entry.add(bees::wet(leaf("in_the_walls_4", MAP, four, 6400), spilt, 6401, 0.15).add(new_fold(creases, #{ seed: 4, wear: 0.45, grime: 0.5, depth: 0.8 })));

// ---- five: who was in the kitchen ----
//
// Him, made of spiders, let down through the top of the page on threads and
// stood there; the red-backed ones where they'd be read.

seed(600);
let five = new_canvas();
const HIM = vec2(700.0, 262.0);
let him = bees::man(HIM, true);
let is_him = |p| him.contains(p, #{ fill_rule: "nonzero" });
let asking = new_path();
let stand_at = [];
let block = |letter, at, w, h| {
	let v = |x, y| at + vec2(x * w, y * h);
	let strokes = switch letter + "" {
		"T" => [[v.call(0.0, 0.0), v.call(1.0, 0.0)], [v.call(0.5, 0.0), v.call(0.5, 1.0)]],
		"E" => [[v.call(0.0, 0.0), v.call(0.0, 1.0)], [v.call(0.0, 0.0), v.call(0.95, 0.0)], [v.call(0.0, 0.5), v.call(0.8, 0.5)], [v.call(0.0, 1.0), v.call(0.95, 1.0)]],
		"L" => [[v.call(0.0, 0.0), v.call(0.0, 1.0)], [v.call(0.0, 1.0), v.call(0.95, 1.0)]],
		"U" => [[v.call(0.0, 0.0), v.call(0.0, 0.72), v.call(0.2, 1.0), v.call(0.8, 1.0), v.call(1.0, 0.72), v.call(1.0, 0.0)]],
		_ => [[v.call(1.0, 0.12), v.call(0.75, 0.0), v.call(0.2, 0.0), v.call(0.0, 0.22), v.call(0.2, 0.46), v.call(0.8, 0.54), v.call(1.0, 0.78), v.call(0.8, 1.0), v.call(0.2, 1.0), v.call(0.0, 0.88)]],
	};
	for stroke in strokes {
		let line = new_polyline(stroke);
		asking.append(new_tube(line, 40.0));
		for p in line.points_along((line.length() / 14.0).to_int() + 1) {
			let across = vec2(0.0, 1.0).rotated(p.angle);
			for side in [-9.0, 9.0] { stand_at.push(p.position + across * side); }
		}
	}
};
for (word, row) in story::ASKING {
	let from = HIM.x + 4.0 - (86.0 * (word.len() - 1) + 54.0) / 2.0;
	for (letter, i) in word { block.call(letter, vec2(from + 86.0 * i, HIM.y + 390.0 + 250.0 * row), 54.0, 180.0); }
}
// The threads he's on: from his hat, his shoulders, elbows and hands.
let strings = new_path();
for x in [-196.0, -168.0, -120.0, -34.0, 20.0, 58.0, 126.0, 170.0, 200.0] {
	strings.append(new_line(HIM + vec2(x * 1.06, -290.0), HIM + vec2(x, if x.abs() < 70.0 { -30.0 } else { 285.0 })));
}
for hand in [vec2(-232.0, 560.0), vec2(-246.0, 700.0), vec2(224.0, 560.0), vec2(236.0, 720.0)] { strings.append(new_line(HIM + vec2(hand.x * 1.12, -290.0), HIM + hand)); }
five.add(new_canvas().add(strings, silk).commit_to_editor("five.strings"));
let crowd = distribute_points("poisson_disk", 2700, new_rectangle(HIM + vec2(0.0, 620.0), 620.0, 1440.0));
let legs = new_path();
let red_legs = new_path();
let bodies = new_path();
let red_bodies = new_path();
let settle = |at, size, red| {
	let turn = random_range(-0.9, 0.9) + if random() < 0.3 { PI() } else { 0.0 };
	let v = |x, y| at + vec2(x, y).rotated(turn) * size;
	// Four strokes, each a pair of legs, foot to foot.
	for l in [[0.42, -0.56, -0.12], [0.56, -0.22, -0.08], [0.56, 0.20, -0.02], [0.40, 0.56, 0.04]] {
		let pair = new_curve([v.call(-l[0], l[1]), v.call(0.0, l[2]), v.call(l[0], l[1])]);
		if red { red_legs.append(pair); } else { legs.append(pair); }
	}
	let body = new_ellipse(vec2(0.0, 0.0), size * 0.20, size * 0.25).rotated(vec2(0.0, 0.0), turn).translated(v.call(0.0, 0.14));
	body.append(new_circle(v.call(0.0, -0.20), size * 0.12));
	if red { red_bodies.append(body); } else { bodies.append(body); }
};
for p in crowd { if is_him.call(p) && !asking.contains(p, #{ fill_rule: "nonzero" }) { settle.call(p, random_range(25.0, 30.0), false); } }
// The red ones stood in rank, to be read.
for p in stand_at { settle.call(p + vec2(random_range(-2.0, 2.0), random_range(-2.0, 2.0)), random_range(24.0, 28.0), true); }
for sub in him.subpaths() {
	if sub.length() < 40.0 { continue; }
	for edge in sub.points_along((sub.length() / 21.0).to_int()) {
		let out_by = (edge.position - (HIM + vec2(0.0, 560.0))).normalized();
		let at = edge.position + out_by * (random() ** 3.0 * 120.0);
		// Not over what she's written either side.
		if at.y > 470.0 && at.y < 1170.0 && (at.x < 446.0 || at.x > 984.0) { continue; }
		if !is_him.call(at) { settle.call(at, random_range(20.0, 29.0), false); }
	}
}
let swarm = new_canvas();
swarm.add(legs, bees::line("rgba(11, 20, 51, 0.9)", 0.9));
swarm.add(bodies.flood(#{ color: bees::INK }, #{ fill_rule: "nonzero" }));
swarm.add(red_legs, bees::line("#a3261b", 0.9));
swarm.add(red_bodies.flood(#{ color: "#b8291c" }, #{ fill_rule: "nonzero" }));
five.add(swarm.commit_to_editor("five.him"));
// Some still coming down, on what they're saying.
for (drop, i) in [[96.0, 215.0], [214.0, 330.0], [330.0, 250.0], [1068.0, 300.0], [1190.0, 215.0], [1304.0, 345.0]] {
	seed(620 + i);
	five.add(bees::hum(new_line(vec2(drop[0], -6.0), vec2(drop[0], drop[1])), "tell us", 44.0, otm::red()).commit_to_editor(`five.said.${i}`));
	five.add(walls::spider(vec2(drop[0], drop[1] + 34.0), 74.0, PI() + random_range(-0.3, 0.3), bees::INK, true).commit_to_editor(`five.spider.${i}`));
}
// And the others, about his boots.
for (s, i) in [[486.0, 1618.0, 1.9, 0.34], [930.0, 1626.0, -1.8, -0.34], [705.0, 1596.0, 0.2, 0.36], [150.0, 1405.0, -1.95, 0.30], [1262.0, 1430.0, 1.85, -0.30]] {
	five.add(walls::scorpion(walls::scorpion_parts(vec2(s[0], s[1]), s[2], if i < 3 { 62.0 } else { 92.0 }, 6, if i < 3 { 16.0 } else { 23.0 }, s[3]), bees::INK, bees::INK, false).commit_to_editor(`five.scorpion.${i}`));
}
seed(650);
five.add(write_block(markdown(story::KITCHEN[0]), vec2(64.0, 500.0), 345.0, bees::hand(50.0, 0.98, 0.1)).canvas.commit_to_editor("five.kitchen.0"));
seed(651);
five.add(write_block(story::KITCHEN[1], vec2(1004.0, 500.0), 345.0, bees::hand(50.0, 0.98, 0.2)).canvas.commit_to_editor("five.kitchen.1"));
seed(655);
five.add(write_block(story::KITCHEN[2], vec2(80.0, 1732.0), 1270.0, bees::shouting(47.0, 1.04, 0.6)).canvas.commit_to_editor("five.kitchen.2"));
let puddle = new_path().append(new_ellipse(vec2(690.0, 1590.0), 390.0, 84.0)).append(new_ellipse(vec2(950.0, 1630.0), 240.0, 60.0)).append(new_ellipse(vec2(430.0, 1626.0), 210.0, 54.0));
journal_entry.add(bees::wet(leaf("in_the_walls_5", vec2(W, H), five, 6500), puddle, 6501, 0.1));

// ---- six: telling them ----
//
// The old well, cut open down the side of the page, and him half way up it.

seed(700);
let six = new_canvas();
const SHAFT = 1030.0;
const HALF = 226.0;
let deep = new_rectangle(vec2(SHAFT, 960.0), HALF * 2.0, 1900.0);
six.add(deep.flood(#{ color: DARK }, #{ ragged: 7.0, grain: 0.02 }).commit_to_editor("six.dark"));
// Its lining. The nine down its near side are theirs, told and struck off.
for side in 0..2 {
	let y = 14.0;
	let n = 0;
	while y < H - 20.0 {
		seed(800 + side * 50 + n);
		let tall = if side == 0 { 204.0 } else { random_range(120.0, 210.0) };
		let to = (y + tall).min(H - 12.0);
		let from = if side == 0 { SHAFT - HALF - 104.0 } else { SHAFT + HALF - 4.0 };
		six.add(walls::stone(vec2(from, y), vec2(from + 108.0, to), EARTHS[(n * 2 + side) % 5]).commit_to_editor(`six.stone.${side}.${n}`));
		if side == 0 && n < 9 {
			let named = write_at(story::STONES[n][0], vec2(from + 54.0, (y + to) / 2.0), plain(if story::STONES[n][0].len() > 9 { 34.0 } else { 40.0 }) + #{ turn: -PI() / 2.0 });
			let b = named.bounds();
			let ink = ["blue", "green", "black", "blue", "blue", "green", "black", "green", "blue"][n];
			named.add(new_curve([vec2(b.center.x + 7.0, b.max.y + 12.0), b.center + vec2(-4.0, 0.0), vec2(b.center.x + 3.0, b.min.y - 14.0)]), otm::steady(otm::pen(otm::ink(ink), 3.2)));
			six.add(named.commit_to_editor(`six.told.${n}`));
		}
		y = to;
		n += 1;
	}
}
// What he's held by.
const TIED = vec2(1030.0, 1010.0);
let web_lines = new_path();
for (says, i) in story::THREADS {
	seed(710 + i);
	let x = SHAFT - HALF + 34.0 + i * 55.0;
	let strand = new_curve([vec2(x, -20.0), vec2(x + (TIED.x - x) * 0.05, 420.0), vec2(x + (TIED.x - x) * 0.34, 800.0), vec2(TIED.x + (x - TIED.x) * 0.16, TIED.y - 40.0), TIED + vec2((x - TIED.x) * 0.04, 24.0)]);
	let hand = #{ style: new_style(otm::pen("#3fae86", 1.9), new_handwriting_style(#{ glyph_rotation_jitter: 0.06, glyph_position_jitter: [1.0, 1.5], glyph_scale_jitter: 0.05 })), type: new_type_style(otm::mixed(), 42.0, #{ glyph_tracking: 0.07 }), from: 34.0 + (i * 37) % 90 };
	let written = strand.write_along(says, hand);
	assert(written.rest == "", `the thread's too short for "${says}"`);
	six.add(written.canvas.commit_to_editor(`six.thread.${i}`));
	web_lines.append(strand.erase_inside(new_rectangle(vec2(SHAFT, written.length / 2.0 - 60.0), 600.0, written.length + 100.0)));
}
// Guys from him out to the stones.
for (guy, i) in [[-1.0, 1130.0, 1040.0], [-1.0, 1290.0, 1330.0], [-1.0, 1430.0, 1580.0], [1.0, 1110.0, 1000.0], [1.0, 1270.0, 1260.0], [1.0, 1440.0, 1550.0]] {
	web_lines.append(new_curve([vec2(SHAFT + guy[0] * 66.0, guy[1]), vec2(SHAFT + guy[0] * 140.0, (guy[1] + guy[2]) / 2.0 + 14.0), vec2(SHAFT + guy[0] * HALF, guy[2])]));
}
six.add(new_canvas().add(walls::silk(web_lines, 2.0, "#cfc29a")).commit_to_editor("six.silk"));
// Him, bound.
let v = |x, y| TIED + vec2(x, y);
let bound = new_curve([v.call(0.0, 14.0), v.call(46.0, 34.0), v.call(56.0, 88.0), v.call(47.0, 140.0), v.call(80.0, 176.0), v.call(104.0, 240.0), v.call(92.0, 370.0), v.call(66.0, 490.0), v.call(46.0, 590.0), v.call(30.0, 634.0), v.call(-26.0, 636.0), v.call(-48.0, 584.0), v.call(-70.0, 480.0), v.call(-96.0, 360.0), v.call(-102.0, 238.0), v.call(-78.0, 176.0), v.call(-46.0, 140.0), v.call(-56.0, 86.0), v.call(-44.0, 34.0)], #{ closed: true });
let him_bound = new_canvas();
him_bound.add(bound.flood(#{ color: "#e9dfc4" }, #{ ragged: 3.0 }));
him_bound.add(bound.flood(#{ color: "rgba(150, 140, 120, 0.30)" }, #{ texture: "wash" }));
let wraps = new_path();
for n in 0..66 {
	let y = random_range(150.0, 625.0);
	let tilt = random_range(-46.0, 46.0);
	wraps.append(new_curve([v.call(-130.0, y - tilt), v.call(0.0, y + 20.0), v.call(130.0, y + tilt)]));
}
for n in 0..7 { let y = 26.0 + n * 7.0; wraps.append(new_curve([v.call(-70.0, y), v.call(0.0, y + 9.0), v.call(70.0, y - 3.0)])); }
for n in 0..5 { let y = 118.0 + n * 7.0; wraps.append(new_curve([v.call(-70.0, y), v.call(0.0, y + 9.0), v.call(70.0, y + 2.0)])); }
wraps.erase_outside(bound);
him_bound.add(wraps, bees::line("rgba(43, 65, 132, 0.62)", 1.3));
him_bound.add(bound, otm::steady(bees::quill(2.4)));
// The last of the eyes, and they're shut.
let shut = new_path();
for side in [-1.0, 1.0] {
	let lid = v.call(side * 23.0, 92.0);
	shut.append(new_curve([lid + vec2(-15.0, -3.0), lid + vec2(0.0, 6.0), lid + vec2(15.0, -3.0)]));
	for x in [-9.0, 0.0, 9.0] { shut.append(new_line(lid + vec2(x, 4.0), lid + vec2(x * 1.2, 14.0))); }
}
him_bound.add(shut, new_style(bees::quill(2.0), new_handwriting_style(#{ passes: 2, pass_end_jitter: 1.5 })));
six.add(him_bound.commit_to_editor("six.him"));
for (s, i) in [[996.0, 1240.0, 0.5], [1066.0, 1420.0, -0.4], [905.0, 1146.0, 1.2], [1172.0, 1348.0, -1.3], [880.0, 1500.0, 0.9], [1160.0, 1010.0, -2.3]] {
	six.add(walls::spider(vec2(s[0], s[1]), 78.0, s[2], if i < 2 { bees::INK } else { () }, true).commit_to_editor(`six.spider.${i}`));
}
// The others at the bottom, lighting it.
for (s, i) in [[900.0, 1862.0, 2.5, 0.25], [1040.0, 1850.0, -2.9, -0.28], [1165.0, 1866.0, -2.4, 0.26]] {
	six.add(walls::scorpion(walls::scorpion_parts(vec2(s[0], s[1] - 90.0), s[2] + PI(), 58.0, 6, 15.0, s[3]), walls::SHINE, walls::SHINE, true).commit_to_editor(`six.scorpion.${i}`));
}
let telling = bees::hand(63.0, 1.04, 0.0);
telling.remove("spans");
seed(740);
six.add(write_block(story::TELLING, vec2(80.0, 200.0), 570.0, telling).canvas.commit_to_editor("six.telling"));
six.add(bees::key(vec2(470.0, 1090.0), 230.0, 1.8).commit_to_editor("six.key"));
seed(770);
six.add(write_block(story::FOUND, vec2(80.0, 1290.0), 570.0, bees::hand(49.0, 1.0, 0.0)).canvas.commit_to_editor("six.found"));
// Not the well, which was dry: her.
let seep = new_path().append(new_ellipse(vec2(420.0, 856.0), 78.0, 52.0)).append(new_ellipse(vec2(562.0, 905.0), 36.0, 28.0)).append(new_ellipse(vec2(290.0, 930.0), 50.0, 38.0));
journal_entry.add(bees::wet(leaf("in_the_walls_6", vec2(W, H), six, 6600), seep, 6601, 0.1));
