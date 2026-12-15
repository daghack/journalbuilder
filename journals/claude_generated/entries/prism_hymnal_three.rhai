// The Prism Hymnal, the third iteration: It Is Already Inside. After the
// window opened, the choir mended it, shard by shard, as the omens said
// not to, and kept singing vespers under it. This is what was left in the
// choir loft: the face that pressed through the mended glass; the last
// pages of the brother who kept the book, his hand going as he wrote; the
// thing that stood in the nave, made of the eyes of everyone who looked;
// the throat the note went down; and the nave after, where the choir sits
// facing the right way now.
//
// Five leaves, each a section starting from its own seed, its constants
// carrying its name: face, written, many, throat and after.

// The dark, the colours that came through it, and the bone.
const NIGHT = "#040206";
const BLOOD = "#ff1f4b";
const MAGENTA = "#ff1fb4";
const ORANGE = "#ff7a00";
const YELLOW = "#ffe600";
const ACID = "#7dff1a";
const CYAN = "#00e5ff";
const BLUE = "#2f5bff";
const VIOLET = "#a63bff";
const BONE = "#e8e0bf";
const HUES = [BLOOD, ORANGE, YELLOW, ACID, CYAN, BLUE, VIOLET, MAGENTA];

const OMENS = [
	"it is not on the other side of the window",
	"it was never on the other side",
	"do not count the eyes, the count is always one more than us",
	"we mended the window and it looked in",
	"it knows the hymn better than we do, it knows the parts we left out",
	"there is a colour under violet and it has been practising",
	"we are still singing",
	"it wears the faces of the ones who looked",
	"the note went down and we went after it",
	"hold the note hold the note hold the note",
	"it is already inside",
	"the glass remembers every face that pressed against it",
];

// A pen of a colour and weight.
fn pen(colour, size) {
	new_style(new_brush_style(colour, "Ink Pen", #{ brush_size: size, min_pressure: 0.6, max_pressure: 0.95 }), new_handwriting_style())
}

// A pen shaking: how badly from 0 to 1.
fn shaking(colour, size, fear) {
	new_style(new_brush_style(colour, "Ink Pen", #{ brush_size: size, min_pressure: 0.4, max_pressure: 1.0 }),
		new_handwriting_style(#{ stroke_warp: 0.4 + 5.0 * fear, stroke_warp_length: 14, passes: if fear > 0.6 { 2 } else { 1 }, pass_end_jitter: 3.0 * fear, glyph_scale_jitter: 0.3 * fear, glyph_rotation_jitter: 0.25 * fear, baseline_wander: 12.0 * fear }))
}

// A face, sized and coloured, its hand shaking.
fn voice(face, size, colour, fear) {
	let t = text_style(face, #{ size: size, color: colour });
	t.style = shaking(colour, size / 22.0 + 0.6, fear);
	t
}

fn glass(hex, alpha) {
	let r = parse_int(hex.sub_string(1, 2), 16);
	let g = parse_int(hex.sub_string(3, 2), 16);
	let b = parse_int(hex.sub_string(5, 2), 16);
	`rgba(${r}, ${g}, ${b}, ${alpha})`
}

fn omens(k, n) {
	let out = "";
	let i = k;
	while out.len() < n {
		out += global::OMENS[i % global::OMENS.len()] + ". ";
		i += 1;
	}
	out
}

fn night(w, h) {
	new_rectangle(vec2(w / 2.0, h / 2.0), w + 200.0, h + 200.0).flood(#{ color: global::NIGHT })
}

fn glow(shape, colour, reach, alpha) {
	shape.copy().offset(reach).flood(#{ color: glass(colour, alpha) }, #{ soft: reach * 1.6 })
}

// The almond of an eye, corner to corner, so tall in the middle.
fn almond(c, length, height, angle) {
	let pts = [];
	for k in 0..=40 {
		let t = k.to_float() / 20.0 - 1.0;
		pts.push(c + vec2(t * length / 2.0, -height * (1.0 - t * t)).rotated(angle));
	}
	for k in 1..40 {
		let t = 1.0 - k.to_float() / 20.0;
		pts.push(c + vec2(t * length / 2.0, height * (1.0 - t * t)).rotated(angle));
	}
	new_polyline(pts, #{ closed: true })
}

// An eye looking straight out: its white gone to bone, an iris of a
// colour, a slit, and the lids drawn round it in the dark.
fn stare(c, length, colour, angle) {
	let e = new_canvas();
	let lid = almond(c, length, length * 0.24, angle);
	e.add(glow(lid, colour, length * 0.12, 0.55));
	e.add(lid.flood(#{ color: global::BONE }, #{ ragged: length * 0.02 }));
	e.add(new_circle(c, length * 0.2).flood(#{ color: colour }));
	e.add(almond(c, length * 0.34, length * 0.035, angle + PI() / 2.0).flood(#{ color: global::NIGHT }));
	e.add(lid, pen(global::NIGHT, length / 22.0 + 0.8));
	e
}

// Veins: a branching wander out from a point.
fn veins(from, toward, length, depth) {
	let p = new_path().move_to(from);
	let at = from;
	let dir = (toward - from) / (toward - from).length();
	let steps = (length / 18.0).to_int();
	for k in 0..steps {
		dir = dir.rotated(random_range(-0.5, 0.5));
		at += dir * 18.0;
		p.line_to(at);
		if depth > 0 && random() < 0.12 {
			p.append(veins(at, at + dir.rotated(random_range(-1.2, 1.2)) * 50.0, length * 0.45, depth - 1));
		}
	}
	p
}

// A hand reaching: a palm and fingers far too long, jointed too often.
fn hand(base, angle, size) {
	let parts = [];
	let palm = new_polygon(base + vec2(0, -size * 0.5).rotated(angle), size * 0.55, 6, #{ angle: angle });
	parts.push(palm);
	for f in 0..5 {
		let spread = (f.to_float() - 2.0) * 0.3;
		let at = base + vec2(size * 0.4 * (f.to_float() - 2.0) / 2.0, -size * 0.9).rotated(angle);
		let dir = vec2(0, -1).rotated(angle + spread);
		let pts = [at];
		let joints = 5 + f % 2;
		for j in 0..joints {
			dir = dir.rotated(random_range(-0.35, 0.25));
			at += dir * size * random_range(0.45, 0.62);
			pts.push(at);
		}
		parts.push(new_polyline(pts).offset(size * 0.09, #{ caps: "round", join: "round" }));
	}
	parts
}

fn draw_hand(canvas, parts, colour) {
	for part in parts { canvas.add(glow(part, colour, 10.0, 0.6)); }
	for part in parts { canvas.add(part.flood(#{ color: global::NIGHT })); }
	for part in parts { canvas.add(part, shaking(colour, 1.4, 0.4)); }
}

// ==== face ====

// The face that pressed through the mended window: too big for the leaf,
// its skin the window's cracked glass, its eyes bloodshot, a grin from edge
// to edge full of needles and the dark down its throat, the leaf bulging
// where it pushes through.

seed(9101);

let FACE_W = 1600.0;
let FACE_H = 2000.0;
let FACE_C = vec2(800, 1000);
let face = new_canvas();
face.add(night(FACE_W, FACE_H));

// Its skin: the mended glass, cracked again, each pane dim and ragged.
let FACE_CRACKS = new_rectangle(FACE_C, FACE_W + 100, FACE_H + 100);
for k in 0..17 {
	let a = k.to_float() * 2.0 * PI() / 17.0 + random_range(-0.15, 0.15);
	let pts = [FACE_C];
	let r = 0.0;
	while r < 1500.0 {
		r += random_range(110.0, 240.0);
		pts.push(FACE_C + vec2(r, 0).rotated(a + random_range(-0.1, 0.1)));
	}
	FACE_CRACKS.append(new_polyline(pts));
}
for ring in [260.0, 520.0, 800.0, 1100.0] {
	let pts = [];
	let n = 12 + (ring / 50.0).to_int();
	for k in 0..n {
		pts.push(FACE_C + vec2(ring * random_range(0.85, 1.15), 0).rotated(k.to_float() * 2.0 * PI() / n.to_float()));
	}
	FACE_CRACKS.append(new_polyline(pts, #{ closed: true }));
}
for (pane, k) in FACE_CRACKS.faces(#{ min_area: 2000 }) {
	face.add(pane.flood(#{ color: glass(HUES[(k * 3) % 8], random_range(0.12, 0.32)) }, #{ ragged: 6, inset: 5, grain: 0.3 }));
}
face.add(FACE_CRACKS, shaking("#1a0d22", 4.0, 0.3));

// The eyes, too far apart, bloodshot, staring out of the leaf.
for (at, k) in [vec2(330, 470), vec2(1270, 430)] {
	let lid = almond(at, 700, 210, if k == 0 { 0.12 } else { -0.1 });
	face.add(glow(lid, BLOOD, 60.0, 0.5));
	face.add(lid.flood(#{ color: BONE }, #{ ragged: 10, grain: 0.2 }));
	face.add(new_circle(at, 330).flood(#{ color: glass(BLOOD, 0.55) }, #{ soft: 120, holes: new_circle(at, 200) }));
	for v in 0..14 {
		let from = at + vec2(150, 0).rotated(v.to_float() * 2.0 * PI() / 14.0 + random_range(-0.2, 0.2));
		face.add(veins(from, from + (from - at) * 4.0, random_range(120.0, 260.0), 2), pen(BLOOD, 1.6));
	}
	for w in 0..16 {
		let a0 = w.to_float() * 2.0 * PI() / 16.0;
		face.add(new_polyline([at, at + vec2(150, 0).rotated(a0), at + vec2(150, 0).rotated(a0 + 2.0 * PI() / 16.0)], #{ closed: true }).flood(#{ color: HUES[(w * 3 + k) % 8] }, #{ ragged: 3 }));
	}
	face.add(new_circle(at, 150), pen(NIGHT, 7.0));
	face.add(almond(at, 250, 22, PI() / 2.0 + 0.1).flood(#{ color: NIGHT }));
	face.add(lid, shaking(NIGHT, 14.0, 0.2));
	face.add(lid.copy().offset(14.0), shaking(MAGENTA, 2.0, 0.5));
}

// The grin, edge to edge, turned up too far at the corners.
let FACE_MOUTH_Y = 1380.0;
let lips = [];
for k in 0..=60 {
	let t = k.to_float() / 30.0 - 1.0;
	lips.push(vec2(FACE_C.x + t * 760.0, FACE_MOUTH_Y - 70.0 * (1.0 - t * t) - 330.0 * t.abs().max(0.0) ** 4.0));
}
for k in 1..60 {
	let t = 1.0 - k.to_float() / 30.0;
	lips.push(vec2(FACE_C.x + t * 760.0, FACE_MOUTH_Y + 300.0 * (1.0 - t * t) - 330.0 * t.abs() ** 4.0));
}
let FACE_MOUTH = new_polyline(lips, #{ closed: true });
face.add(glow(FACE_MOUTH, BLOOD, 70.0, 0.7));
face.add(glow(FACE_MOUTH, MAGENTA, 24.0, 0.9));
face.add(FACE_MOUTH.flood(#{ color: NIGHT }));
// Down its throat, the omens going round and down.
face.add(art::spiral_text(omens(0, 900), vec2(FACE_C.x, FACE_MOUTH_Y + 110.0), 190, voice("missal_hand", 20.0, glass(BLOOD, 1.0), 0.3) + #{ minimum_scale: 0.2 }));
// The needles: upper row down, lower row up, bone, each its own length.
for row in 0..2 {
	let k = 1 + row;
	while k < 60 {
		let t = k.to_float() / 30.0 - 1.0;
		let x = FACE_C.x + t * 760.0;
		let top = FACE_MOUTH_Y - 70.0 * (1.0 - t * t) - 330.0 * t.abs() ** 4.0;
		let bottom = FACE_MOUTH_Y + 300.0 * (1.0 - t * t) - 330.0 * t.abs() ** 4.0;
		let gap = (bottom - top).max(1.0);
		let long = gap * random_range(0.3, 0.85);
		let base = random_range(9.0, 18.0);
		let tooth = if row == 0 {
			new_polyline([vec2(x - base, top - 4.0), vec2(x + base, top - 4.0), vec2(x + random_range(-8.0, 8.0), top + long)], #{ closed: true })
		} else {
			new_polyline([vec2(x - base, bottom + 4.0), vec2(x + base, bottom + 4.0), vec2(x + random_range(-8.0, 8.0), bottom - long)], #{ closed: true })
		};
		face.add(tooth.flood(#{ color: BONE }, #{ grain: 0.25 }));
		face.add(tooth, pen(BLOOD, 1.1));
		k += 2;
	}
}
face.add(FACE_MOUTH, shaking(BLOOD, 5.0, 0.5));

// What it says, under the grin.
face.add(write_block("IT IS ALREADY INSIDE", vec2(200, 1760), 1200, voice("jagged_caps", 92.0, YELLOW, 0.6) + #{ paragraph: #{ align: "center" } }).canvas);

// Where it pushes through, the leaf bulges.
face.warp(|p| {
	let d = p - FACE_C;
	let r = d.length() / 1300.0;
	FACE_C + d * (1.0 + 0.22 * (1.0 - r).max(0.0) * (1.0 - r).max(0.0))
}, #{ step: 3 });

let page = new_page(#{ name: "face", size: vec2(FACE_W, FACE_H), paper: "cream" });
page.add(face);
page.add(new_tear(new_polyline([vec2(1600, 1500), vec2(1380, 1640), vec2(1420, 1790), vec2(1600, 1900)], #{ closed: true }), #{ seed: 3 }));
journal_entry.add(page);

// ==== written ====

// The last pages of the brother who kept the choir's book: his hand neat
// and pale at first, going as he writes, the lines leaning, swelling and
// reddening until there are no lines; hands reaching up out of the foot of
// the leaf; the corner burnt.

seed(9201);

let WRITTEN_W = 1300.0;
let WRITTEN_H = 1900.0;
let written = new_canvas();
written.add(night(WRITTEN_W, WRITTEN_H));

let WRITTEN_LINES = [
	"Vespers, the ninth night after the mending. Sister Aulde has the candle; I have the book.",
	"We sang the evening hymn tonight, all of it, as we always have.",
	"The new glass in the rose does not let the sun in. It lets something else in.",
	"Brother Cael says it is the lead settling. Lead does not hum.",
	"We sang over it. The humming learned to sing under us, a third below.",
	"Aulde will not look at the window. I have stopped being able to look away.",
	"The colours move in it when the church is empty. I know. I stayed.",
	"There is a colour under violet. It has a mouth. It has been practising.",
	"Cael is in the glass. I saw him in the blue pane, his mouth open, singing.",
	"hold the note hold the note hold the note hold the note",
	"it knows the hymn better than we do it knows the parts we left out",
	"WE ARE STILL SINGING WE ARE STILL SINGING",
	"it is not on the other side of the window",
	"IT WAS NEVER ON THE OTHER SIDE",
	"IT IS ALREADY",
];
let WRITTEN_INKS = [CYAN, CYAN, CYAN, BLUE, BLUE, VIOLET, VIOLET, MAGENTA, MAGENTA, MAGENTA, BLOOD, BLOOD, BLOOD, BLOOD, BLOOD];
let y = 110.0;
for (line, k) in WRITTEN_LINES {
	let fear = k.to_float() / (WRITTEN_LINES.len() - 1).to_float();
	let size = 24.0 + 34.0 * fear * fear;
	let words = voice(if fear < 0.5 { "missal_hand" } else if fear < 0.8 { "missal_italic" } else { "jagged_caps" }, size, WRITTEN_INKS[k], fear * fear);
	let at = vec2(90.0 + random_range(-30.0, 30.0) * fear, y);
	let block = write_block(line, at, WRITTEN_W - 160.0, words);
	block.canvas.rotate_around(at, random_range(-0.06, 0.06) * fear * fear);
	written.add(block.canvas);
	y = block.bottom + size * 0.7;
}
// Then no lines: the last words over and over, every way, the hand gone.
for k in 0..17 {
	let at = vec2(random_range(-100.0, WRITTEN_W - 300.0), random_range(y, WRITTEN_H - 120.0));
	let size = random_range(40.0, 120.0);
	let scrawl = write_line(if k % 3 == 0 { "INSIDE" } else { "IT IS ALREADY INSIDE" }, at, voice("jagged_caps", size, [BLOOD, MAGENTA, BLOOD, ORANGE][k % 4], 1.0));
	scrawl.rotate_around(at, random_range(-0.8, 0.8));
	written.add(scrawl);
}
// The name he signed, struck out.
let WRITTEN_SIGN = write_line("Brother Ivo, who kept the book", vec2(760, 70), voice("missal_italic", 22.0, CYAN, 0.0));
written.add(WRITTEN_SIGN);
written.add(new_wave(vec2(750, 64), vec2(1200, 64), #{ amplitude: 6, waves: 25 }), shaking(BLOOD, 3.0, 0.7));
// The hands, up out of the foot of the leaf.
for k in 0..6 {
	let base = vec2(110.0 + k.to_float() * 220.0 + random_range(-40.0, 40.0), WRITTEN_H + 30.0);
	draw_hand(written, hand(base, random_range(-0.35, 0.35), random_range(90.0, 140.0)), HUES[(k * 3 + 6) % 8]);
}

let page = new_page(#{ name: "written", size: vec2(WRITTEN_W, WRITTEN_H), paper: "cream" });
page.add(written);
page.add(new_fire_damage(new_circle(vec2(WRITTEN_W + 40.0, -40.0), 220), #{ seed: 5 }));
journal_entry.add(page);

// ==== many ====

// What stood in the nave: tall, its head on one side, its arms hanging to
// the floor, and made of the eyes of everyone who looked at it, every one
// looking out; behind it, in the dark, the one thing to do.

seed(9301);

let MANY_W = 1600.0;
let MANY_H = 2000.0;
let many = new_canvas();
many.add(night(MANY_W, MANY_H));

// Behind, barely there: what not to do.
for row in 0..44 {
	many.add(write_line("do not look back do not look back do not look back do not look back do not look back", vec2(-40.0 - (row % 3).to_float() * 50.0, 40.0 + row.to_float() * 45.0), voice("plain_hand", 22.0, "#3a1a5c", 0.5)));
}

// Its body: head on one side, neck too long, arms to the floor, fingers.
let MANY_PARTS = [
	almond(vec2(880, 300), 300, 150, 1.2).copy().offset(20.0),
	new_polyline([vec2(860, 420), vec2(820, 620)]).offset(46.0),
	new_curve([vec2(560, 680), vec2(1040, 640), vec2(1000, 1300), vec2(960, 1900), vec2(640, 1900), vec2(600, 1300)], #{ closed: true }),
	new_curve([vec2(600, 700), vec2(470, 1000), vec2(400, 1400), vec2(360, 1760)]).offset(42.0),
	new_curve([vec2(1020, 690), vec2(1160, 1000), vec2(1210, 1450), vec2(1260, 1800)]).offset(42.0),
];
for (f, k) in [vec2(-1.0, 0.0), vec2(-0.5, 0.3), vec2(0.0, 0.4), vec2(0.5, 0.3), vec2(1.0, 0.0)] {
	MANY_PARTS.push(new_polyline([vec2(360, 1760), vec2(360 + f.x * 60.0, 1800.0 + f.y * 100.0), vec2(360 + f.x * 90.0, 1960)]).offset(12.0));
	MANY_PARTS.push(new_polyline([vec2(1260, 1800), vec2(1260 + f.x * 60.0, 1840.0 + f.y * 100.0), vec2(1260 + f.x * 90.0, 1990)]).offset(12.0));
}
for part in MANY_PARTS { many.add(glow(part, VIOLET, 50.0, 0.35)); }
for part in MANY_PARTS { many.add(glow(part, BLOOD, 14.0, 0.6)); }
for part in MANY_PARTS { many.add(part.flood(#{ color: NIGHT })); }

// The eyes, packed in it, as many as fit, every one looking out.
let placed = [];
let tries = 0;
while tries < 2600 {
	tries += 1;
	let at = vec2(random_range(250.0, 1350.0), random_range(120.0, 1990.0));
	let inside = false;
	for part in MANY_PARTS { if part.contains(at) { inside = true; break; } }
	if !inside { continue; }
	let len = random_range(22.0, 96.0) * (if at.y < 470.0 { 1.3 } else { 1.0 });
	let ok = true;
	for q in placed {
		if (q[0] - at).length() < (q[1] + len) * 0.34 { ok = false; break; }
	}
	if !ok { continue; }
	placed.push([at, len]);
}
for (q, k) in placed {
	many.add(stare(q[0], q[1], HUES[(k * 5) % 8], random_range(-0.3, 0.3)));
}

many.add(write_block("we counted the eyes, and the count was always one more than us", vec2(60, 60), 560, voice("blackletter", 44.0, YELLOW, 0.3)).canvas);

let page = new_page(#{ name: "many", size: vec2(MANY_W, MANY_H), paper: "cream" });
page.add(many);
journal_entry.add(page);

// ==== throat ====

// The throat the note went down: ring inside ring of teeth, all pointing
// in, each ring its colour, the omens going round between them, the whole
// of it twisting; and very small, at the bottom of it, one of the choir,
// still falling.

seed(9401);

let THROAT_W = 1800.0;
let THROAT_C = vec2(900, 900);
let throat = new_canvas();
throat.add(night(THROAT_W, THROAT_W));

let r = 1000.0;
for ring in 0..16 {
	let hue = HUES[ring % 8];
	let teeth = (60.0 * (r / 1000.0).max(0.3)).to_int();
	throat.add(new_circle(THROAT_C, r).flood(#{ color: glass(BLOOD, 0.55) }, #{ soft: r * 0.08, holes: new_circle(THROAT_C, r * 0.86) }));
	for t in 0..teeth {
		let a = t.to_float() * 2.0 * PI() / teeth.to_float() + ring.to_float() * 0.17;
		let w = PI() / teeth.to_float() * random_range(0.6, 0.95);
		let tip = r * random_range(0.72, 0.84);
		let tooth = new_polyline([THROAT_C + vec2(r, 0).rotated(a - w), THROAT_C + vec2(r, 0).rotated(a + w), THROAT_C + vec2(tip, 0).rotated(a + random_range(-0.03, 0.03))], #{ closed: true });
		throat.add(tooth.flood(#{ color: new_gradient([BONE, BONE, "#7a0618"], #{ from: THROAT_C + vec2(r, 0).rotated(a), to: THROAT_C + vec2(tip, 0).rotated(a) }) }, #{ grain: 0.35 }));
		throat.add(tooth, pen(hue, 0.5 + r / 1400.0));
	}
	if r > 220.0 {
		let words = voice(["missal_hand", "blackletter", "missal_italic"][ring % 3], r * 0.04, glass(HUES[(ring + 4) % 8], 1.0), 0.5);
		throat.add(new_circle(THROAT_C, r * 0.9).write_along(omens(ring, (r * 0.9).to_int()), words + #{ flip: ring % 2 == 1, stop_at: "word" }).canvas);
	}
	r *= 0.8;
}
// The one still falling: arms up, very small, pale.
let FALLER = THROAT_C + vec2(4, -6);
throat.add(new_circle(FALLER + vec2(0, -9), 4.0).flood(#{ color: BONE }));
throat.add(new_polyline([FALLER + vec2(0, -5), FALLER + vec2(0, 8)]).offset(2.4), pen(BONE, 1.0));
throat.add(new_polyline([FALLER + vec2(-9, -14), FALLER + vec2(0, -2), FALLER + vec2(9, -14)]), pen(BONE, 1.4));
throat.add(new_polyline([FALLER + vec2(-5, 18), FALLER + vec2(0, 8), FALLER + vec2(5, 18)]), pen(BONE, 1.4));

// Wet at the bottom, and dark coming in from the edges.
throat.add(new_circle(THROAT_C, 120).flood(#{ color: glass(BLOOD, 0.7) }, #{ soft: 90 }));
throat.add(new_rectangle(THROAT_C, THROAT_W + 300, THROAT_W + 300).flood(#{ color: new_gradient([glass(NIGHT, 0.0), glass(NIGHT, 0.0), glass(NIGHT, 0.0), glass(NIGHT, 0.75), NIGHT], #{ center: THROAT_C, radius: 1250 }) }));
throat.warp(|p| {
	let d = p - THROAT_C;
	let r = d.length();
	THROAT_C + d.rotated(1.6 * (1.0 - r / 1300.0).max(0.0) ** 2.0)
}, #{ step: 3 });
throat.add(write_block("the note went down, and we went after it", vec2(100, 1680), 1600, voice("blackletter", 56.0, YELLOW, 0.4) + #{ paragraph: #{ align: "center" } }).canvas);

let page = new_page(#{ name: "throat", size: vec2(THROAT_W, THROAT_W), paper: "cream" });
page.add(throat);
journal_entry.add(page);

// ==== after ====

// The nave after: the mended window at the end of it, whole, and the eye in
// it; the choir in their rows, from behind, every hood turned to the
// window; and on the back of every hood, eyes, looking back down the nave
// at whoever has come in.

seed(9501);

let AFTER_W = 2000.0;
let AFTER_H = 1400.0;
let AFTER_VP = vec2(1000, 470);
let after = new_canvas();
after.add(night(AFTER_W, AFTER_H));

// The nave's lines to the window.
for k in 0..14 {
	let x = -400.0 + k.to_float() * 215.0;
	after.add(new_line(AFTER_VP + (vec2(x, AFTER_H + 100.0) - AFTER_VP) * 0.12, vec2(x, AFTER_H + 100.0)), pen(glass(VIOLET, 0.8), 1.2));
}

// The window: a lancet, whole, and in it the eye.
let lancet = [];
let AFTER_HALF = 170.0;
let AFTER_SPRING = 380.0;
for k in 0..=24 {
	lancet.push(vec2(AFTER_VP.x + AFTER_HALF, AFTER_SPRING) + vec2(2.0 * AFTER_HALF, 0).rotated(PI() + k.to_float() * (PI() / 3.0) / 24.0));
}
for k in 1..=24 {
	lancet.push(vec2(AFTER_VP.x - AFTER_HALF, AFTER_SPRING) + vec2(2.0 * AFTER_HALF, 0).rotated(-PI() / 3.0 + k.to_float() * (PI() / 3.0) / 24.0));
}
let AFTER_WINDOW = new_polyline(lancet + [vec2(AFTER_VP.x + AFTER_HALF, 620), vec2(AFTER_VP.x - AFTER_HALF, 620)], #{ closed: true });
after.add(glow(AFTER_WINDOW, BLOOD, 160.0, 0.4));
after.add(glow(AFTER_WINDOW, MAGENTA, 50.0, 0.7));
after.add(AFTER_WINDOW.flood(#{ color: new_gradient([VIOLET, BLOOD, ORANGE], #{ from: vec2(0, 170), to: vec2(0, 620) }) }));
let AFTER_EYE = vec2(AFTER_VP.x, 380);
after.add(almond(AFTER_EYE, 210, 66, 0.0).flood(#{ color: BONE }));
for w in 0..12 {
	let a0 = w.to_float() * 2.0 * PI() / 12.0;
	after.add(new_polyline([AFTER_EYE, AFTER_EYE + vec2(52, 0).rotated(a0), AFTER_EYE + vec2(52, 0).rotated(a0 + PI() / 6.0)], #{ closed: true }).flood(#{ color: HUES[(w * 3) % 8] }));
}
after.add(almond(AFTER_EYE, 90, 9, PI() / 2.0).flood(#{ color: NIGHT }));
after.add(almond(AFTER_EYE, 210, 66, 0.0), pen(NIGHT, 5.0));
// Under the eye, in the glass, the grin.
let after_grin = almond(vec2(AFTER_VP.x, 540), 280, 40, 0.0);
after.add(after_grin.flood(#{ color: NIGHT }));
for k in 0..22 {
	let x = AFTER_VP.x - 130.0 + k.to_float() * 12.4;
	let t = (x - AFTER_VP.x) / 140.0;
	let edge = 40.0 * (1.0 - t * t);
	let up = k % 2 == 0;
	let y0 = if up { 540.0 - edge } else { 540.0 + edge };
	let tip = if up { y0 + edge * 1.5 } else { y0 - edge * 1.5 };
	after.add(new_polyline([vec2(x - 5, y0), vec2(x + 5, y0), vec2(x, tip)], #{ closed: true }).flood(#{ color: BONE }));
}
after.add(after_grin, pen(BLOOD, 2.0));
after.add(AFTER_WINDOW, pen(NIGHT, 10.0));

// The choir, row on row, nearer and larger, from behind; eyes on the backs
// of their hoods.
for row in 0..6 {
	let depth = row.to_float() / 5.0;
	let y = 700.0 + 640.0 * depth * depth + 60.0 * depth;
	let size = 34.0 + 120.0 * depth * depth + 20.0 * depth;
	let n = 9 + row * 2;
	let span = 420.0 + 2100.0 * depth;
	for k in 0..n {
		let x = AFTER_VP.x - span / 2.0 + span * k.to_float() / (n - 1).to_float() + random_range(-0.1, 0.1) * size;
		let at = vec2(x, y);
		let hood = new_curve([at + vec2(0, -size), at + vec2(size * 0.42, -size * 0.75), at + vec2(size * 0.5, -size * 0.2), at + vec2(size * 0.95, size * 0.35), at + vec2(size * 1.1, size * 1.6), at + vec2(-size * 1.1, size * 1.6), at + vec2(-size * 0.95, size * 0.35), at + vec2(-size * 0.5, -size * 0.2), at + vec2(-size * 0.42, -size * 0.75)], #{ closed: true });
		let hue = HUES[(row * 3 + k) % 8];
		after.add(glow(hood, hue, 3.0 + size * 0.05, 0.3));
		after.add(hood.flood(#{ color: NIGHT }));
		// The eyes on the back of the hood, looking back.
		if (row + k) % 5 != 2 {
			after.add(stare(at + vec2(-size * 0.19, -size * 0.45), size * 0.3, hue, 0.15));
			after.add(stare(at + vec2(size * 0.19, -size * 0.45), size * 0.3, hue, -0.15));
		} else {
			// One has a mouth there too.
			after.add(stare(at + vec2(0, -size * 0.6), size * 0.34, hue, 0.0));
			after.add(almond(at + vec2(0, -size * 0.2), size * 0.5, size * 0.08, 0.0).flood(#{ color: BLOOD }));
		}
	}
}

after.add(write_block("The window is whole. We are all facing the right way now.", vec2(200, 70), 1600, voice("blackletter", 56.0, YELLOW, 0.35) + #{ paragraph: #{ align: "center" } }).canvas);

let page = new_page(#{ name: "after", size: vec2(AFTER_W, AFTER_H), paper: "cream" });
page.add(after);
page.add(new_fire_damage(new_polyline([vec2(-50, 1200), vec2(260, 1450), vec2(-50, 1450)], #{ closed: true }), #{ seed: 9 }));
journal_entry.add(page);
