// A list of names, kept in the ink and eyes of Becoming Us, in loche, gone
// over since in other inks: some scribbled out in red, some crossed
// through in blue, green and black, one linked to two others, and one
// name off on its own with a question over it. Down the right
// runs a poem, written sideways, and up the middle a lettered ribbon; and
// round it all, in red, another hand asks one thing over and over. A
// starting point: every name, mark and eye is committed to the visual
// editor, to move and add to by hand.
import "lib/wet" as wet;

const NAVY = "#2b4184";
const DARK_NAVY = "#0b1433";

const SIZE = 84.0;
const TEXT_INK = new_gradient([NAVY, DARK_NAVY], #{ vertical: true });
// Each stroke a shade off the next, as ink goes on unevenly.
const TEXT_PEN = new_brush_style(TEXT_INK, "Rough Ink", #{ brush_size: 2.0, max_pressure: 0.6, pressure_profile: "taper", pressure_wander: 0.15, pool: 0.5, pool_depth: 0.4, color_jitter: 0.04 });
const STEADY = new_handwriting_style();

// The other inks, each a later hand's.
const RED = "rgba(163, 38, 27, 0.7)";
const BLUE = "#2a5cc4";
const GREEN = "#2f6b3a";
const BLACK = "#121212";

// `pen` in `colour`, by a steady hand.
fn inked(colour, pen) {
	pen.color = colour;
	new_style(pen, global::STEADY)
}

// A light scribble: a thin pen, not pressed hard, looping up and down
// along the name far enough apart that it still shows through.
const SCRIBBLE_PEN = new_brush_style(RED, "Rough Ink", #{ brush_size: 1.6, min_pressure: 0.15, max_pressure: 0.45, pressure_profile: "taper", pressure_wander: 0.3, color_jitter: 0.05 });
const SCRIBBLE_INK = new_style(SCRIBBLE_PEN, new_handwriting_style(#{ stroke_point_jitter: 1.5 }));
// A line drawn through, pressed harder.
const CROSS_PEN = new_brush_style(BLACK, "Rough Ink", #{ brush_size: 3.6, min_pressure: 0.3, max_pressure: 0.75, pressure_profile: "taper", pressure_wander: 0.2, pool: 0.6, pool_depth: 0.4, color_jitter: 0.04 });

// The list: each name, the key the editor knows it by, whether it's
// scribbled out, and the inks it's crossed through in, one line each.
const NAMES = [
	["Cyril", "cyril", true, []],
	["Viatrix", "viatrix", true, []],
	["Taric", "taric", false, [BLUE]],
	["Levi", "levi", false, [BLUE]],
	["Ozzuay", "ozzuay", false, [GREEN, BLACK]],
	["Khalid", "khalid", true, []],
	["Kindred?", "kindred", false, [GREEN]],
	["Needles", "needles", false, []],
	["Roach", "roach", false, []],
	["Copper", "copper", false, [GREEN]],
	["Ankara", "ankara", false, [GREEN]],
];

const W = 1400.0;
const H = 1900.0;
const MARGIN = 110.0;
const NAME_X = MARGIN + 150.0;
const FIRST_ROW = MARGIN + 140.0;
const ROW = 140.0;

// A number from 0 up to 1 for a key, the same every run.
fn hashed(k) {
	let x = (k * 7919 + 104729) % 1000003;
	x = (x * x + 12345) % 1000003;
	x / 1000003.0
}

// ---- the marks ----

// A scribble over what `b` bounds: the pen looping up and down along it,
// overshooting top and bottom a little, from just before it to just past.
fn scribble(b, k) {
	let points = [];
	let x = b.min.x - 12.0;
	let i = 0;
	while x < b.max.x + 12.0 {
		let up = i % 2 == 0;
		let reach = b.height * (0.3 + hashed(k + i) * 0.3);
		let y = b.center.y + if up { -reach } else { reach };
		// Leaning forward as a hurried hand does, now and then doubling
		// back.
		let lean = if up { 10.0 } else { -6.0 };
		points.push(vec2(x + lean + (hashed(k + i + 90) - 0.5) * 10.0, y));
		let step = 8.0 + hashed(k + i + 50) * 22.0;
		x += if hashed(k + i + 70) < 0.15 { -step * 0.5 } else { step };
		i += 1;
	}
	new_canvas().add(new_curve(points), global::SCRIBBLE_INK)
}

// A line through what `b` bounds, drawn freehand: running a little past
// either end, tilted (each line after the first the other way), bowing a
// little.
fn cross(b, colour, n, k) {
	let reach = 18.0 + hashed(k) * 22.0;
	let tilt = (0.08 + hashed(k + 1) * 0.08 + n * 0.08) * b.height * if n % 2 == 0 { 1.0 } else { -1.0 };
	let cy = b.center.y + (hashed(k + 2) - 0.5) * b.height * 0.15 + n * b.height * 0.14;
	let left = vec2(b.min.x - reach, cy + tilt);
	let right = vec2(b.max.x + reach * 0.7, cy - tilt);
	let bow = (hashed(k + 3) - 0.5) * 14.0;
	let mid = (left + right) / 2.0 + vec2(0.0, bow);
	pooled(new_curve([left, mid, right]), colour, global::CROSS_PEN, k)
}

// Where ink pools it's denser: each ink's pooled shade.
const POOLED = #{ "#2a5cc4": "#173a8a", "#2f6b3a": "#163d1e", "#121212": "#000000" };

// A line in `pen`, its ink pooled: running down it from the ink to its
// darker shade near the bottom, as the text's does.
fn pooled(line, colour, pen, k) {
	let dark = if colour in global::POOLED { global::POOLED[colour] } else { colour };
	let ink = new_gradient([colour, [0.45, colour], dark], #{ vertical: true });
	new_canvas().add(line, inked(ink, pen))
}

// A name written on its line, scribbled out or not, then crossed through
// in each of its inks.
fn name_at(entry, y, k, settings) {
	let name = entry[0];
	let scribbled = entry[2];
	let crosses = entry[3];
	seed(k);
	let canvas = write_line(name, vec2(global::NAME_X, y), settings);
	let b = canvas.bounds();
	if scribbled { canvas.add(scribble(b, k * 13)); }
	for (colour, i) in crosses {
		canvas.add(cross(b, colour, i, k * 7 + i * 3));
	}
	canvas
}

// ---- the eyes ----
//
// As Becoming Us draws them: a thin wash of colour, jittered copies of it
// each its own shade, then the lines gone over several times.

const EYE_TEAL = "46, 232, 214";
const EYE_NAVY = "43, 65, 132";
const EYE_JITTER = 0.06;
const WASH_ALPHA = 0.3;
const COPIES = 5;
const COPY_ALPHA = 0.4;
const EYE_PEN = new_brush_style(new_gradient([NAVY, "#000000"], #{ vertical: true }), "Rough Ink", #{ brush_size: 2.0, max_pressure: 0.6, pressure_profile: "taper", pressure_wander: 0.15, pool: 0.85, pool_depth: 0.6, color_jitter: 0.04 });
const EYE_INK = new_style(EYE_PEN, new_handwriting_style(#{ stroke_point_jitter: 10.0 }));
const SMEAR = new_brush_style("black", "Liquify", #{ brush_size: 1.0, min_pressure: 0.1, max_pressure: 1.0, pressure_profile: "taper", pressure_wander: 0.7 });
const EYE_PASSES = 5;
const EYE_SHIFT = 8.0;
const EYE_TURN = 0.04;
const EYE_SCALE = 0.08;

// A path cut into strokes about `length` long, one after another along
// each of its subpaths.
fn short_strokes(path, length) {
	let out = new_path();
	for sub in path.subpaths() {
		let b = sub.bounds();
		let count = ((b.width + b.height) * 3.0 / length).max(4.0).to_int();
		let points = sub.points_along(count * 4).map(|p| p.position);
		let i = 0;
		while i + 1 < points.len() {
			let end = (i + 5).min(points.len() - 1);
			out.append(new_polyline(points.extract(i, end - i + 1)));
			i = end;
		}
	}
	out
}

// An eye at `center`, `length` across, looking at `look_at`.
fn draw_eye(center, length, look_at, k) {
	seed(k);
	let to = look_at - center;
	let eye = art::eye(center, length, #{
		flat: true, seed: k, messiness: 0.0, openness: 0.4,
		gaze_angle: to.angle(), gaze: (to.length() / 500.0).min(1.0),
	});
	let r = eye.iris_radius;
	let iris = eye.wash.bounds().center;
	let colour = |alpha| new_gradient([`rgba(${global::EYE_TEAL}, ${alpha})`, `rgba(${global::EYE_NAVY}, ${alpha})`], #{ center: iris, radius: r });
	let wash_brush = global::TEXT_PEN;
	wash_brush.color_jitter = global::EYE_JITTER;
	let rim_brush = wash_brush;
	let wash = short_strokes(eye.wash, 14.0);
	let rim = short_strokes(eye.rim, 14.0);
	let wash_smear = global::SMEAR;
	wash_smear.brush_size = r * 0.25;
	let rim_smear = global::SMEAR;
	rim_smear.brush_size = r * 0.12;
	let canvas = new_canvas();
	let base = colour.call(global::WASH_ALPHA);
	canvas.add(wash, inked(base, wash_brush));
	canvas.add(eye.wash, inked(base, wash_smear));
	let shade = colour.call(global::COPY_ALPHA);
	for c in 0..global::COPIES {
		let off = vec2(random_range(-1.0, 1.0), random_range(-1.0, 1.0)) * (r * 0.08);
		canvas.add(wash.translated(off), inked(shade, wash_brush));
		canvas.add(rim.translated(off), inked(shade, rim_brush));
		canvas.add(eye.wash.translated(off), inked(shade, wash_smear));
		canvas.add(eye.rim.translated(off), inked(shade, rim_smear));
	}
	canvas.add(eye.accent, new_style(new_brush_style(colour.call(0.6), "Ink Pen", #{ brush_size: 1.2, min_pressure: 0.2, max_pressure: 0.6, color_jitter: global::EYE_JITTER }), global::STEADY));
	for p in 0..global::EYE_PASSES {
		let lines = eye.lines.copy();
		let grown = 1.0 + random_range(-global::EYE_SCALE, global::EYE_SCALE);
		lines.translate_by(-center).scale_by(vec2(grown, grown)).translate_by(center);
		lines.rotate_around(center, random_range(-global::EYE_TURN, global::EYE_TURN));
		lines.translate_by(vec2(random_range(-1.0, 1.0), random_range(-1.0, 1.0)) * global::EYE_SHIFT);
		canvas.add(lines, global::EYE_INK);
	}
	canvas
}

// ---- the hands ----

// Loche, mixed: its lower case, falling back on its capitals.
let loche = glyphset("loche_lower");
let hand = #{
	style: new_style(TEXT_PEN, new_handwriting_style(#{
		glyph_rotation_jitter: 0.06, glyph_position_jitter: [SIZE * 0.04, SIZE * 0.06], baseline_wander: SIZE * 0.08,
	})),
	type: new_type_style(loche, SIZE, #{ glyph_tracking: 0.05 }),
	paragraph: new_paragraph_style(#{ line_height: 1.4 }),
};
// An aside, smaller, in the list's own ink.
let aside = hand;
aside.type = new_type_style(loche, SIZE * 0.55, #{ glyph_tracking: 0.05 });

// ---- the page ----

seed(1);
let page = new_canvas();
// What the poem keeps out of, each whole: the names, notes and eyes.
let solid = [];


// The list, down the left.
let written = #{};
for (entry, i) in NAMES {
	let canvas = name_at(entry, FIRST_ROW + ROW * i, 100 + i, hand);
	written[entry[1]] = canvas.bounds();
	page.add(canvas.commit_to_editor(`name.${entry[1]}`));
	solid.push(canvas);
}

// Damascus?, beside Khalid.
seed(200);
let khalid = written["khalid"];
let damascus = write_line("Damascus?", vec2(khalid.max.x + 55.0, khalid.center.y + SIZE * 0.15), aside).commit_to_editor("aside.damascus");
page.add(damascus);
solid.push(damascus);

// From Kindred, lines out round the left of the list to Khalid and to
// Needles, in the green he's crossed in.
seed(300);
let kindred = written["kindred"];
let links = new_canvas();
let link_pen = CROSS_PEN;
link_pen.brush_size = 2.2;
for (to, i) in [written["khalid"], written["needles"]] {
	let from = vec2(kindred.min.x - 20.0, kindred.center.y);
	let end = vec2(to.min.x - 20.0, to.center.y);
	let out = vec2(-(70.0 + hashed(i + 40) * 25.0), 0.0);
	let mid = (from + end) / 2.0 + out;
	links.add(pooled(new_curve([from, from + (mid - from) * 0.35 + out * 0.45, mid, end + (mid - end) * 0.35 + out * 0.45, end]), GREEN, link_pen, 340 + i * 29));
	// A tick at the end, pointing at the name.
	links.add(new_polyline([end + vec2(-16.0, -12.0), end, end + vec2(-16.0, 12.0)]), inked(GREEN, link_pen));
}
page.add(links.commit_to_editor("links.kindred"));

// Atesh, in a column of his own, and a question over him: a question mark
// twice the size, gone over and over.
seed(600);
let atesh_y = FIRST_ROW + ROW * 1.5;
let atesh = write_line("Atesh", vec2(W * 0.6, atesh_y), hand);
let ab = atesh.bounds();
let asking = hand;
asking.type = new_type_style(loche, SIZE * 2.0);
let asking_pen = TEXT_PEN;
asking_pen.pool = 0.8;
asking_pen.pool_depth = 0.6;
asking.style = new_style(asking_pen, new_handwriting_style(#{ passes: 3, pass_end_jitter: 3.0, stroke_point_jitter: 2.0 }));
atesh.add(write_line("?", vec2(ab.max.x + 45.0, atesh_y + SIZE * 0.25), asking));
page.add(atesh.commit_to_editor("name.atesh"));
solid.push(atesh);

// Two eyes down the right side: one on Needles, the name not yet crossed;
// one on Atesh's question.
let needles = written["needles"].center;
let asked = atesh.bounds().max - vec2(30.0, SIZE);
let eyes = [];
for (eye, i) in [
	draw_eye(vec2(1010.0, 780.0), 310.0, needles, 500),
	draw_eye(vec2(990.0, 1500.0), 320.0, asked, 501),
] {
	eyes.push(eye.commit_to_editor(`eye.${i}`));
	solid.push(eye);
}
page.add(eyes[0]);
// The lower one goes on last, over the ribbon.

// ---- the poem ----
//
// Over the right of the page, the poem in sharp, written with the book
// turned counter-clockwise: one run of text down the page, line after
// line, each to the left of the last, breaking round Atesh, his question
// and the eyes, mid-word if need be, close up against them. What doesn't
// fit on a line goes on to the next, so it can be as large as it likes.

const POEM = [
	"Hark now listen, hear the Bells",
	"Which even now begin to Toll",
	"Their thrumming, anni'lating Call",
	"With which reckons each our Soul.",
];
const POEM_SIZE = 78.0;
const POEM_LEADING = 1.1;
// Sharp has only small letters: its capitals and stops are loche's.
let sharp = glyphset("sharp_lower");
sharp.fallback = glyphset("loche_upper");
// Close-set words, so gaps before what's in the way are small enough to
// fill: a piece of a word needs a word space before it as well as room.
sharp.space_width = 0.3;
let keep_out = new_avoidance_tree();
// An outline round each letter (and each eye, its marks all touching),
// so lines run in close over short letters as well as tall ones.
for part in solid { keep_out.add_hull(part, #{ margin: 4.0, parts: true }); }
keep_out.add(links, #{ margin: 3.0 });
keep_out.add(page, #{ margin: 3.0 });
let poem_right = W - MARGIN - 90.0;
let poem_top = MARGIN;
// Stops at the lower eye's middle: nothing runs down past it.
let poem_bottom = 1500.0;
let poem_text = "";
for line in POEM {
	if poem_text != "" { poem_text += " "; }
	poem_text += line;
}
// Lines enough to cross the page: the text takes as many as it needs,
// from the right.
let poem_lines = new_path();
let x = poem_right - POEM_SIZE / 2.0;
while x > MARGIN + POEM_SIZE / 2.0 {
	poem_lines.append(new_line(vec2(x, poem_top), vec2(x, poem_bottom)));
	x -= POEM_SIZE * POEM_LEADING;
}
seed(1000);
let poem = poem_lines.fill_with_text(poem_text, #{
	style: new_style(TEXT_PEN, new_handwriting_style(#{
		glyph_rotation_jitter: 0.05, glyph_position_jitter: [POEM_SIZE * 0.04, POEM_SIZE * 0.06],
	})),
	type: new_type_style(sharp, POEM_SIZE, #{ glyph_tracking: 0.05 }),
	// Words broken round what's in the way, so the lines hug it.
	paragraph: new_paragraph_style(#{ layout: "words", split_words: true, clearance: 3.0 }),
	avoid: keep_out,
})[0];
page.add(poem.commit_to_editor("poem"));

// ---- the ribbon ----
//
// A ribbon through what's left bare: out from behind the lower eye's upper
// lid, curling round its corner and under it, then up the middle of the
// page between the list and the poem and off the top. Its text starts
// against the lid and stops short of the page's edge: its spacing sets how
// far up it comes.

const RIBBON_TEXT = "She comes, dressed in the Historian — hail the Endbringer.";
// Emerald, each letter running from a lighter shade down to a darker one.
const RIBBON_INK = new_gradient(["#0a6b46", "#012a1b"], #{ vertical: true });
const RIBBON_WIDTH = 56.0;
const RIBBON_LINE = [
	vec2(950, 1505), vec2(1040, 1480), vec2(1090, 1400), vec2(1165, 1385), vec2(1222, 1450), vec2(1205, 1540),
	vec2(1115, 1612), vec2(990, 1637), vec2(865, 1615), vec2(765, 1535), vec2(715, 1400), vec2(705, 1250),
	vec2(775, 1100), vec2(846, 950), vec2(765, 810), vec2(715, 660), vec2(735, 500), vec2(665, 340),
	vec2(690, 190), vec2(665, 60), vec2(690, -80),
];
// The lower eye's lids, which the ribbon starts behind.
const RIBBON_EYE = new_polyline([vec2(826, 1500), vec2(990, 1434), vec2(1154, 1500), vec2(990, 1566), vec2(826, 1500)]);
let ribbon_edges = [];
for i in 1..RIBBON_LINE.len() { ribbon_edges.push([i - 1, i]); }
let woven = art::ribbons([#{ points: RIBBON_LINE, edges: ribbon_edges, text: RIBBON_TEXT }], RIBBON_WIDTH, #{
	style: inked(RIBBON_INK, TEXT_PEN),
	type: new_type_style(loche, 40.0, #{ glyph_tracking: 0.462 }),
	paragraph: #{ clearance: 1.0 },
	width_variation: 0.05, upright: false, avoid: new_avoidance_tree().add_region(RIBBON_EYE, #{ margin: 10.0 }), seed: 1100,
})[0];
woven.lines.erase_inside(RIBBON_EYE);
woven.rules.erase_inside(RIBBON_EYE);
let ribbon = new_canvas();
ribbon.add(woven, #{ lines: inked(TEXT_INK, TEXT_PEN), rules: inked(NAVY, new_brush_style(NAVY, "Rough Ink", #{ brush_size: 1.0, max_pressure: 0.4 })) });
ribbon.add(woven.text);
page.add(ribbon.commit_to_editor("ribbon"));
page.add(eyes[1]);

// ---- did you know ----
//
// Someone else's hand, in copper and red. Over and over: a random angle, a
// random size, the largest space left bare, and the question written in it,
// smaller if it must be to fit. Where it doesn't fit at its smallest, the
// next largest space; and where it fits none, another angle, a few times
// over before giving up.

const ASKED_SIZE = 88.0;
// Of that: the sizes it's given, and how small it can go to fit.
const ASKED_FROM = 0.6;
const ASKED_TO = 1.4;
const ASKED_SMALLEST = 0.34;
// How many angles it's tried at before giving up.
const ASKED_TRIES = 8;

let copper = glyphset("copper");
copper.space_width = 0.38;
let red_pen = TEXT_PEN;
red_pen.color = new_gradient(["#b8291c", "#6e130c"], #{ vertical: true });
red_pen.brush_size = 2.0;

seed(1200);
let written_on = new_avoidance_tree();
for part in solid { written_on.add_hull(part, #{ margin: 6.0, parts: true }); }
written_on.add_hull(poem, #{ margin: 6.0, parts: true });
written_on.add(links, #{ margin: 6.0 });
written_on.add_region(woven.outline, #{ margin: 6.0 });
let sheet_area = new_rectangle(vec2(W, H) / 2.0, W, H);
// The question in `region` at a size, or () where it doesn't fit.
fn ask(text, region, angle, size, glyphs, pen) {
	let asked = write_inside_path(text, region, #{
		style: new_style(pen, new_handwriting_style(#{
			glyph_rotation_jitter: 0.2, glyph_position_jitter: [size * 0.06, size * 0.13], glyph_scale_jitter: 0.18, baseline_wander: size * 0.35,
		})),
		type: new_type_style(glyphs, size, #{ glyph_tracking: 0.04 }),
		paragraph: new_paragraph_style(#{ layout: "words", angle: angle, align: "center", valign: "center" }),
	});
	if asked.rest == "" { asked.canvas } else { () }
}

let asked_red = new_canvas();
loop {
	let scale = random_range(ASKED_FROM, ASKED_TO);
	let text = "Did you know";
	for m in 0..random_range(1.0, 8.0).floor().to_int() { text += "?"; }
	let regions = free_regions(sheet_area, written_on, #{ resolution: 6.0, min_width: 30.0 });
	let asked = ();
	for n in 0..ASKED_TRIES {
		let angle = random_range(0.0, 2.0 * PI());
		for region in regions {
			asked = ask(text, region, angle, ASKED_SIZE * ASKED_SMALLEST, copper, red_pen);
			if asked == () { continue; }
			// It fits: as near the size it was given as will.
			while scale > ASKED_SMALLEST {
				let larger = ask(text, region, angle, ASKED_SIZE * scale, copper, red_pen);
				if larger != () { asked = larger; break; }
				scale -= 0.05;
			}
			break;
		}
		if asked != () { break; }
	}
	if asked == () { break; }
	asked_red.add(asked);
	written_on.add_hull(asked, #{ margin: 10.0, parts: true });
}
page.add(asked_red.commit_to_editor("did_you_know"));

journal_entry.add(new_page(#{ name: "struck_names", size: vec2(W, H) }).add(page).add(wet::soak(5000)).add(wet::damage(vec2(W, H), "right", 5000)).add(wet::bleed(vec2(W, H), "right", 5000, 0.5)).add(wet::bleed(vec2(W, H), "right", 5000, 1.0 / 3.0)));
