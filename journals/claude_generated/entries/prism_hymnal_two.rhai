// The Prism Hymnal, the second iteration: What Sang Back. The window of
// Saint Iridia did not break on the held note. It opened. Something on the
// far side of the light had been listening to the choir for a thousand
// vespers, and that night it sang the note back, and what came through the
// glass was not sunlight. This is the hymnal the choir kept after, in the
// dark, in the colours that came through: their prophecies, set every way.
//
// Five leaves, each a section starting from its own seed, its constants
// carrying its name: the eye, what looked in; the thin one, the chorister
// that stood where the window was; the choir that answered, rings of eyes
// round a labyrinth; the thirteenth vespers, counted down into the dark;
// and the mended window, which looks in.

// The dark, and the colours that came through it.
const NIGHT = "#050308";
const BLOOD = "#ff1f4b";
const MAGENTA = "#ff1fb4";
const ORANGE = "#ff7a00";
const YELLOW = "#ffe600";
const ACID = "#7dff1a";
const CYAN = "#00e5ff";
const BLUE = "#2f5bff";
const VIOLET = "#a63bff";
const HUES = [BLOOD, ORANGE, YELLOW, ACID, CYAN, BLUE, VIOLET, MAGENTA];

// What the choir wrote down after.
const OMENS = [
	"the window did not break, it opened",
	"what sang back was not the choir",
	"seven colours went out of the world that night and six came back",
	"when the last shard is set the note will end and all that was listening will turn round",
	"do not count the colours, they are counting you",
	"it waits behind the light, where the light is thin",
	"the white was a door and we were its hinges",
	"there is a colour under violet and it has a mouth",
	"on the thirteenth vespers the sun will come in and not go out",
	"we sang to keep it out and it learned the tune",
	"every prism is a window facing the wrong way",
	"it remembers the dark before the first lamp and it is homesick",
	"hold the note, hold the note, hold the note",
	"the mended window will look in",
];

// A pen of a colour and weight.
fn pen(colour, size) {
	new_style(new_brush_style(colour, "Ink Pen", #{ brush_size: size, min_pressure: 0.6, max_pressure: 0.95 }), new_handwriting_style())
}

// A face, sized and coloured.
fn voice(face, size, colour) {
	text_style(face, #{ size: size, color: colour })
}

// A colour as rgba at an alpha.
fn glass(hex, alpha) {
	let r = parse_int(hex.sub_string(1, 2), 16);
	let g = parse_int(hex.sub_string(3, 2), 16);
	let b = parse_int(hex.sub_string(5, 2), 16);
	`rgba(${r}, ${g}, ${b}, ${alpha})`
}

// The omens, from k on, round again, about n characters.
fn omens(k, n) {
	let out = "";
	let i = k;
	while out.len() < n {
		out += global::OMENS[i % global::OMENS.len()] + ". ";
		i += 1;
	}
	out
}

// The dark a leaf is drawn on.
fn night(w, h) {
	new_rectangle(vec2(w / 2.0, h / 2.0), w + 200.0, h + 200.0).flood(#{ color: global::NIGHT })
}

// A glow round a shape: its colour bled out soft into the dark.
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

// A small eye in the dark, looking at a point: its lids in a colour.
fn watcher(at, length, colour, toward, seed) {
	let d = toward - at;
	let e = art::eye(at, length, #{ gaze_angle: d.y.atan(d.x), gaze: 0.8, messiness: 0.5, seed: seed, openness: 0.4 });
	new_canvas().add(e.lines, pen(colour, length / 40.0 + 0.6)).add(e.accent, pen(global::HUES[(seed + 3) % 8], length / 60.0 + 0.4))
}

// Text along an arc of a circle, centred on the arc.
fn arched(c, r, a0, a1, text, settings) {
	let arc = new_arc(c, r, a0, a1);
	let used = arc.write_along(text, settings).length;
	arc.write_along(text, settings + #{ from: ((r * (a1 - a0)).abs() - used).max(0.0) / 2.0 }).canvas
}

// The text along the page's edge, round and round inward, smaller each
// time, in a colour a ring.
fn border_text(w, h, rings, k0) {
	let c = new_canvas();
	for k in 0..rings {
		let inset = 26.0 + k.to_float() * 22.0;
		let edge = new_rectangle(vec2(w / 2.0, h / 2.0), w - 2.0 * inset, h - 2.0 * inset);
		c.add(edge.write_along(omens(k0 + k * 3, 2.0 * (w + h) / 9.0).to_upper(), voice("plain_hand", 15.0, global::HUES[(k0 + k * 3) % 8]) + #{ stop_at: "word" }).canvas);
	}
	c
}

// ==== eye ====

// What looked in: an eye where the rose window was, its white gone black,
// its iris the colours, its pupil a slit; halos of the colours round it,
// rays of them out to the page's edge with the omens thrown out along the
// dark ones, small eyes watching from the dark, and the omens running
// round the page's edge.

seed(8101);

let EYE_W = 1600.0;
let EYE_H = 1900.0;
let EYE_C = vec2(800, 1000);
let eye = new_canvas();
eye.add(night(EYE_W, EYE_H));

// The rays: every other one a colour, bright at the eye and gone by the edge.
let EYE_LID = almond(EYE_C, 760, 250, 0.0);
let EYE_HALO = EYE_LID.copy().offset(190.0);
for k in 0..48 {
	let a0 = k.to_float() * 2.0 * PI() / 48.0;
	let a1 = a0 + 2.0 * PI() / 48.0;
	let wedge = new_polyline([EYE_C, EYE_C + vec2(1500, 0).rotated(a0), EYE_C + vec2(1500, 0).rotated(a1)], #{ closed: true });
	if k % 2 == 0 {
		let hue = HUES[(k / 2) % 8];
		eye.add(wedge.flood(#{ color: new_gradient([glass(hue, 0.95), glass(hue, 0.0)], #{ center: EYE_C, radius: 1150 }) }, #{ holes: EYE_HALO }));
	} else {
		// The omens, thrown out along the dark rays, growing as they go;
		// those thrown leftward from their far end, to read upright.
		let a = (a0 + a1) / 2.0;
		if (a - PI() / 2.0).abs() < 0.3 || (a - 1.5 * PI()).abs() < 0.3 { continue; }
		let ray = new_line(EYE_C + vec2(480, 0).rotated(a), EYE_C + vec2(1400, 0).rotated(a));
		eye.add(ray.write_along(OMENS[k % OMENS.len()], voice(if k % 3 == 0 { "blackletter" } else { "missal_hand" }, 22.0, HUES[(k / 2 + 4) % 8]) + #{ flip: a.cos() < 0.0, scale_along: |d| 1.0 + d / 300.0, stop_at: "word" }).canvas);
	}
}

// The halos round the eye, each colour a band.
for k in 0..8 {
	let d = 190.0 - k.to_float() * 22.0;
	eye.add(EYE_LID.copy().offset(d).flood(#{ color: HUES[k] }, #{ holes: EYE_LID.copy().offset(d - 11.0) }));
}
eye.add(glow(EYE_LID, CYAN, 30.0, 0.7));

// The eye: its white gone black, the iris in wedges of the colours, and
// the pupil a slit with something in it.
eye.add(EYE_LID.flood(#{ color: NIGHT }));
let EYE_IRIS = 175.0;
for k in 0..16 {
	let a0 = k.to_float() * 2.0 * PI() / 16.0;
	let wedge = new_polyline([EYE_C, EYE_C + vec2(EYE_IRIS, 0).rotated(a0), EYE_C + vec2(EYE_IRIS, 0).rotated(a0 + 2.0 * PI() / 16.0)], #{ closed: true });
	eye.add(wedge.flood(#{ color: HUES[(k * 3) % 8] }));
}
eye.add(new_circle(EYE_C, EYE_IRIS), pen(NIGHT, 6.0));
eye.add(art::spiral_text(omens(9, 260), EYE_C, EYE_IRIS - 16.0, voice("plain_hand", 12.0, NIGHT) + #{ minimum_scale: 0.4 }));
let EYE_SLIT = almond(EYE_C, 300, 34, PI() / 2.0);
eye.add(glow(EYE_SLIT, BLOOD, 14.0, 0.9));
eye.add(EYE_SLIT.flood(#{ color: NIGHT }));
eye.add(new_star(EYE_C + vec2(0, -60), 13, 5, 7).flood(#{ color: YELLOW }));
eye.add(new_circle(EYE_C + vec2(-70, -70), 20).flood(#{ color: glass("#ffffff", 0.85) }, #{ soft: 8 }));
eye.add(EYE_LID, pen(MAGENTA, 3.0));
// Lashes, long and many, each a colour.
for k in 1..40 {
	let t = k.to_float() / 20.0 - 1.0;
	let at = EYE_C + vec2(t * 380.0, -250.0 * (1.0 - t * t));
	let out = vec2(t * 0.8, -1.0) * (40.0 + 60.0 * (1.0 - t * t));
	eye.add(new_line(at, at + out), pen(HUES[k % 8], 2.2));
}

// The title arched over, and under the eye what this is.
let EYE_TITLE = voice("jagged_caps", 118.0, YELLOW);
eye.add(arched(EYE_C, 650, -0.85 * PI(), -0.15 * PI(), "WHAT SANG BACK", EYE_TITLE + #{ toward: voice("jagged_caps", 118.0, BLOOD).style }));
eye.add(arched(EYE_C, 600, 0.2 * PI(), 0.8 * PI(), "the second hymnal of the choir of Saint Iridia, kept in the dark after", voice("blackletter", 40.0, CYAN) + #{ flip: true, toward: voice("blackletter", 40.0, VIOLET).style }));

// The watchers in the dark, all looking at the eye.
for k in 0..90 {
	let at = vec2(random_range(110.0, EYE_W - 110.0), random_range(110.0, EYE_H - 110.0));
	if (at - EYE_C).length() < 760.0 { continue; }
	eye.add(watcher(at, random_range(30.0, 110.0), HUES[k % 8], EYE_C, k + 11));
}
eye.add(border_text(EYE_W, EYE_H, 3, 0));

let page = new_page(#{ name: "eye", size: vec2(EYE_W, EYE_H), paper: "cream" });
page.add(eye);
journal_entry.add(page);

// ==== thin ====

// The thin one, standing where the window was: a hooded chorister far too
// tall, haloed in the colours, a single eye in its hood, the tune it
// learned written down its robe; round it the choir's last sermons, a wall
// of them, every pane set at its own angle in its own colour.

seed(8201);

let THIN_W = 1200.0;
let THIN_H = 1900.0;
let thin = new_canvas();
thin.add(night(THIN_W, THIN_H));

// The wall: lines across the leaf, at all angles, cutting it into panes.
let THIN_PANES = new_rectangle(vec2(THIN_W / 2.0, THIN_H / 2.0), THIN_W - 70, THIN_H - 70);
for k in 0..16 {
	let a = random_range(0.0, PI());
	let through = vec2(random_range(0.0, THIN_W), random_range(0.0, THIN_H));
	THIN_PANES.append(new_line(through - vec2(2400, 0).rotated(a), through + vec2(2400, 0).rotated(a)));
}
for (pane, k) in THIN_PANES.faces(#{ min_area: 1500 }) {
	let hue = HUES[(k * 5) % 8];
	thin.add(pane.copy().offset(-5.0), pen(hue, 1.6));
	thin.add(pane.copy().offset(-13.0), pen(HUES[(k * 5 + 3) % 8], 0.9));
	let words = voice(["missal_hand", "plain_hand", "blackletter", "missal_italic"][k % 4], random_range(14.0, 34.0), HUES[(k * 5 + 2) % 8]);
	words.paragraph.angle = random_range(-PI(), PI());
	words.paragraph.clearance = 20.0;
	try {
		thin.add(write_inside_path(omens(k, 1200), pane, words).canvas);
	} catch {
	}
}

// The thin one: a hood, shoulders too narrow, a robe to the floor.
let THIN_TOP = 330.0;
let THIN_X = THIN_W / 2.0;
let thin_pts = [];
for k in 0..=12 {
	let a = PI() + k.to_float() * PI() / 12.0;
	thin_pts.push(vec2(THIN_X, THIN_TOP + 120.0) + vec2(95.0 * a.cos(), 150.0 * a.sin()));
}
thin_pts += [vec2(THIN_X + 100, THIN_TOP + 260), vec2(THIN_X + 150, THIN_TOP + 420), vec2(THIN_X + 175, THIN_TOP + 900), vec2(THIN_X + 240, THIN_H - 80), vec2(THIN_X - 240, THIN_H - 80), vec2(THIN_X - 175, THIN_TOP + 900), vec2(THIN_X - 150, THIN_TOP + 420), vec2(THIN_X - 100, THIN_TOP + 260)];
let THIN_BODY = new_curve(thin_pts, #{ closed: true });

// Its halo, each colour a band, the wall cut away behind it.
thin.add(THIN_BODY.copy().offset(200.0).flood(#{ color: NIGHT }, #{ soft: 30 }));
for k in 0..8 {
	let d = 185.0 - k.to_float() * 21.0;
	thin.add(THIN_BODY.copy().offset(d).flood(#{ color: HUES[(k + 4) % 8] }, #{ holes: THIN_BODY.copy().offset(d - 10.0) }));
}
thin.add(THIN_BODY.flood(#{ color: NIGHT }));
thin.add(THIN_BODY, pen(VIOLET, 2.4));

// The eye in the hood, upright, and the tune it learned down the robe.
let THIN_EYE = almond(vec2(THIN_X, THIN_TOP + 150), 120, 26, PI() / 2.0);
thin.add(glow(THIN_EYE, YELLOW, 18.0, 0.9));
thin.add(THIN_EYE.flood(#{ color: YELLOW }));
thin.add(almond(vec2(THIN_X, THIN_TOP + 150), 70, 6, PI() / 2.0).flood(#{ color: NIGHT }));
let THIN_ROBE = new_rectangle(vec2(THIN_X, THIN_TOP + 930), 230, 1050);
let robe_words = voice("jagged_caps", 52.0, VIOLET);
robe_words.paragraph.angle = PI() / 2.0;
robe_words.paragraph.clearance = 4.0;
thin.add(write_inside_path("IT LEARNED THE TUNE. IT LEARNED THE TUNE. IT LEARNED THE TUNE. IT LEARNED THE TUNE. IT LEARNED THE TUNE. IT LEARNED THE TUNE. IT LEARNED THE TUNE.", THIN_ROBE, robe_words).canvas);

// Eyes opening in the dark of it.
for k in 0..26 {
	let at = vec2(THIN_X + random_range(-150.0, 150.0), random_range(THIN_TOP + 300.0, THIN_H - 140.0));
	if !THIN_BODY.copy().offset(-30.0).contains(at) { continue; }
	thin.add(watcher(at, random_range(26.0, 54.0), HUES[k % 8], vec2(random_range(0.0, THIN_W), random_range(0.0, THIN_H)), k + 300));
}

let page = new_page(#{ name: "thin", size: vec2(THIN_W, THIN_H), paper: "cream" });
page.add(thin);
journal_entry.add(page);

// ==== choir ====

// The choir that answered: a labyrinth of the colours at the middle, the
// way in the way out; rings of eyes round it, looking in; the omens
// running round between them, each ring the other way; and the held note,
// written out, wound down in a spiral toward the labyrinth.

seed(8301);

let CHOIR_W = 1800.0;
let CHOIR_C = vec2(900, 900);
let choir = new_canvas();
choir.add(night(CHOIR_W, CHOIR_W));

// The labyrinth, its walls the colours from the middle out.
let CHOIR_MAZE = maze::rings([6, 12, 24, 24, 48, 48], #{ at: CHOIR_C, inner: 46, wide: 38 }).carve(13, #{ gates: [[90, 0]] }).walls(#{ thick: 7 });
choir.add(glow(CHOIR_MAZE, MAGENTA, 10.0, 0.35));
choir.add(CHOIR_MAZE.flood(#{ color: new_gradient([YELLOW, ACID, CYAN, BLUE, VIOLET, MAGENTA, BLOOD], #{ center: CHOIR_C, radius: 290 }) }));
choir.add(new_star(CHOIR_C, 30, 12, 8).flood(#{ color: BLOOD }));

// The held note, wound in: a point along the staff goes round, falling
// toward the middle as it goes.
let CHOIR_MUSIC = "M:4/4\nL:1/8\nK:Cm\nc8- | c8 | _B2 G2 _E2 C2 | =B,8 | c2 _e2 g2 c'2 | _d'8- | _d'4 c'4 | =b8- | b8 |\n"
	+ "G2 _A2 G2 F2 | _E2 D2 C2 =B,2 | C8- | C8 | _D8 | C8- | C8 |]";
let CHOIR_LEN = 6400.0;
let parts = music::staff(CHOIR_MUSIC, vec2(0, 0), CHOIR_LEN, #{ space: 10.0, spacing: 110.0 });
let wind = |p| {
	let t = p.x / CHOIR_LEN;
	CHOIR_C + vec2(0, -(820.0 - 260.0 * t - p.y)).rotated(t * 2.6 * PI())
};
let wound = #{};
for name in parts.keys() {
	wound[name] = parts[name].warp(wind, #{ step: 3 });
}
choir.add(wound, #{ staff: pen(BLUE, 1.0), bars: pen(CYAN, 1.2), signs: pen(ACID, 1.6), notes: pen(BLOOD, 1.8), fill: pen(BLOOD, 1.0), fill_signs: pen(ACID, 1.0) });

// The eyes, ring on ring, all looking in.
for (ring, k0) in [[330.0, 14, 46.0], [430.0, 20, 52.0]] {
	for k in 0..ring[1] {
		let at = CHOIR_C + vec2(0, -ring[0]).rotated(k.to_float() * 2.0 * PI() / ring[1].to_float());
		choir.add(watcher(at, ring[2], HUES[(k + k0 * 3) % 8], CHOIR_C, k + k0 * 40));
	}
}
// The omens between them, each ring the other way.
choir.add(new_circle(CHOIR_C, 290).write_along(omens(0, 220).to_upper(), voice("plain_hand", 22.0, CYAN) + #{ toward: pen(VIOLET, 1.6) }).canvas);
choir.add(new_circle(CHOIR_C, 380).write_along(omens(4, 300), voice("missal_italic", 26.0, YELLOW) + #{ flip: true, toward: pen(BLOOD, 1.6) }).canvas);
choir.add(new_circle(CHOIR_C, 485).write_along(omens(8, 380).to_upper(), voice("jagged_caps", 30.0, MAGENTA) + #{ toward: pen(ORANGE, 1.6) }).canvas);
choir.add(new_circle(CHOIR_C, 860).write_along(omens(2, 900), voice("blackletter", 34.0, ACID) + #{ flip: true, toward: pen(CYAN, 1.6) }).canvas);
choir.add(border_text(CHOIR_W, CHOIR_W, 2, 5));

let page = new_page(#{ name: "choir", size: vec2(CHOIR_W, CHOIR_W), paper: "cream" });
page.add(choir);
journal_entry.add(page);

// ==== vespers ====

// The thirteenth vespers, counted down: the numbers falling in a spiral,
// smaller and smaller, into a dark with the colours wheeling round its
// rim; the omens set crooked round it, crammed in, as they were written.

seed(8401);

let VESPERS_W = 1200.0;
let VESPERS_H = 1900.0;
let VESPERS_C = vec2(600, 1080);
let vespers = new_canvas();
vespers.add(night(VESPERS_W, VESPERS_H));

// The omens crammed round, each block turned its own way.
for k in 0..22 {
	let at = vec2(random_range(-60.0, VESPERS_W - 200.0), random_range(-40.0, VESPERS_H - 120.0));
	let size = random_range(16.0, 30.0);
	let block = write_block(omens(k, random_range(120.0, 320.0).to_int()), at, random_range(240.0, 420.0), voice(["missal_hand", "plain_hand", "blackletter"][k % 3], size, HUES[(k * 3) % 8])).canvas;
	block.rotate_around(at, random_range(-0.9, 0.9));
	vespers.add(block);
}

// The rim of the dark: rings of the colours, soft, and the dark in them.
for k in 0..8 {
	let r = 330.0 - k.to_float() * 18.0;
	vespers.add(new_circle(VESPERS_C, r).flood(#{ color: HUES[k] }, #{ soft: 14, holes: new_circle(VESPERS_C, r - 12.0) }));
}
vespers.add(new_circle(VESPERS_C, 190).flood(#{ color: NIGHT }, #{ soft: 30 }));
vespers.add(new_circle(VESPERS_C, 175).flood(#{ color: NIGHT }));

// The way down, a spiral of the colours.
let VESPERS_WAY = [];
let wt = 0.0;
while wt <= 1.0 {
	VESPERS_WAY.push(VESPERS_C + vec2(450.0 * (1.0 - wt) + 90.0, 0).rotated(-PI() / 2.0 + wt * 3.4 * PI()));
	wt += 0.005;
}
for k in 0..8 {
	vespers.add(new_curve(VESPERS_WAY).offset(14.0 - k.to_float() * 1.8, #{ caps: "flat" }), pen(HUES[k], 0.9));
}

// The count: thirteen down to one, falling in, each turned to the spiral.
let VESPERS_COUNT = ["XIII", "XII", "XI", "X", "IX", "VIII", "VII", "VI", "V", "IV", "III", "II", "I"];
for (n, k) in VESPERS_COUNT {
	let t = k.to_float() / 13.0;
	let a = -PI() / 2.0 + t * 3.4 * PI();
	let r = 450.0 * (1.0 - t) + 90.0;
	let at = VESPERS_C + vec2(r, 0).rotated(a);
	let size = 130.0 * (1.0 - 0.7 * t);
	let numeral = voice("jagged_caps", size, HUES[k % 8]);
	numeral.style = pen(HUES[k % 8], 2.0 + size / 40.0);
	let w = write_line(n, vec2(0, 0), numeral);
	let b = w.bounds();
	w.translate_by(at - (b.min + b.max) / 2.0);
	vespers.add(new_circle(at, size * 0.62).flood(#{ color: NIGHT }));
	vespers.add(new_circle(at, size * 0.62), pen(HUES[(k + 4) % 8], 1.4));
	vespers.add(w);
}
// And in the dark, the nought.
vespers.add(new_circle(VESPERS_C, 26), pen(BLOOD, 3.0));

let VESPERS_HEAD = voice("blackletter", 60.0, YELLOW);
vespers.add(write_block("On the thirteenth vespers the sun will come in and not go out", vec2(90, 70), 1020, VESPERS_HEAD + #{ paragraph: #{ align: "center" } }).canvas);
vespers.add(border_text(VESPERS_W, VESPERS_H, 2, 7));

let page = new_page(#{ name: "vespers", size: vec2(VESPERS_W, VESPERS_H), paper: "cream" });
page.add(vespers);
journal_entry.add(page);

// ==== mended ====

// The mended window: a lancet of the colours, its lead a labyrinth, an eye
// in its light looking in; the choir below it, black against it, too many
// of them and none of them facing the right way; and under them the last
// omen.

seed(8501);

let MENDED_W = 2000.0;
let MENDED_H = 1400.0;
let MENDED_X = MENDED_W / 2.0;
let mended = new_canvas();
mended.add(night(MENDED_W, MENDED_H));

// The lancet: two arcs meeting in a point, standing on the choir's floor.
let MENDED_FOOT = 1060.0;
let MENDED_HALF = 300.0;
let MENDED_SPRING = 640.0;
let lancet = [];
for k in 0..=30 {
	let a = PI() + k.to_float() * (PI() / 3.0) / 30.0;
	lancet.push(vec2(MENDED_X + MENDED_HALF, MENDED_SPRING) + vec2(2.0 * MENDED_HALF, 0).rotated(a));
}
for k in 1..=30 {
	let a = -PI() / 3.0 + k.to_float() * (PI() / 3.0) / 30.0;
	lancet.push(vec2(MENDED_X - MENDED_HALF, MENDED_SPRING) + vec2(2.0 * MENDED_HALF, 0).rotated(a));
}
let MENDED_ARCH = new_polyline(lancet + [vec2(MENDED_X + MENDED_HALF, MENDED_FOOT), vec2(MENDED_X - MENDED_HALF, MENDED_FOOT)], #{ closed: true });
// The omens in arcs behind it.
for (r, k) in [640.0, 730.0, 820.0] {
	mended.add(arched(vec2(MENDED_X, MENDED_FOOT + 60.0), r, -0.97 * PI(), -0.03 * PI(), omens(k * 4 + 1, 400).to_upper(), voice(["jagged_caps", "plain_hand", "blackletter"][k], 28.0 + k.to_float() * 4.0, HUES[k * 3 % 8]) + #{ toward: pen(HUES[(k * 3 + 4) % 8], 1.6), stop_at: "word" }));
}
mended.add(glow(MENDED_ARCH, VIOLET, 120.0, 0.45));
mended.add(glow(MENDED_ARCH, CYAN, 40.0, 0.6));
mended.add(MENDED_ARCH.flood(#{ color: new_gradient([BLOOD, ORANGE, YELLOW, ACID, CYAN, BLUE, VIOLET], #{ from: vec2(0, 120), to: vec2(0, MENDED_FOOT) }) }));

// Its lead, a labyrinth of hexes.
let mended_box = MENDED_ARCH.bounds();
let hexes = maze::hex(24, 40, 30, #{ at: vec2(MENDED_X - 360, 100), keep: |col, row| MENDED_ARCH.contains(vec2(MENDED_X - 360 + col.to_float() * 30.0 + 15.0, 100.0 + row.to_float() * 26.0 + 15.0)) });
mended.add(hexes.carve(7).walls(#{ thick: 4 }).flood(#{ color: NIGHT }));
mended.add(MENDED_ARCH, pen(NIGHT, 12.0));

// The eye in the light, looking in.
let MENDED_EYE_C = vec2(MENDED_X, 560);
let MENDED_EYE = almond(MENDED_EYE_C, 300, 84, 0.0);
mended.add(MENDED_EYE.copy().offset(16.0).flood(#{ color: NIGHT }));
mended.add(MENDED_EYE.flood(#{ color: "#f4f0ff" }));
mended.add(new_circle(MENDED_EYE_C + vec2(0, 6), 62).flood(#{ color: new_gradient([YELLOW, BLOOD, NIGHT], #{ center: MENDED_EYE_C + vec2(0, 6), radius: 62 }) }));
mended.add(almond(MENDED_EYE_C + vec2(0, 6), 100, 12, PI() / 2.0).flood(#{ color: NIGHT }));
mended.add(MENDED_EYE, pen(NIGHT, 5.0));

// The choir below, black against the light; the middle ones too tall.
for k in 0..13 {
	let x = 130.0 + k.to_float() * 145.0;
	let tall = 1.0 + 0.9 * (1.0 - ((x - MENDED_X) / 900.0).abs()).max(0.0).max(0.0) ** 3.0;
	let w = 46.0;
	let top = MENDED_FOOT + 10.0 - 210.0 * tall;
	let figure = new_curve([vec2(x, top), vec2(x + w * 0.6, top + 40.0 * tall), vec2(x + w * 0.7, top + 90.0 * tall), vec2(x + w, MENDED_FOOT + 190.0), vec2(x - w, MENDED_FOOT + 190.0), vec2(x - w * 0.7, top + 90.0 * tall), vec2(x - w * 0.6, top + 40.0 * tall)], #{ closed: true });
	mended.add(glow(figure, HUES[k % 8], 8.0, 0.8));
	mended.add(figure.flood(#{ color: NIGHT }));
	// Those not facing the window have eyes.
	if k % 4 != 1 {
		mended.add(new_circle(vec2(x - 9, top + 40.0 * tall), 3.5).flood(#{ color: HUES[(k + 2) % 8] }));
		mended.add(new_circle(vec2(x + 9, top + 40.0 * tall), 3.5).flood(#{ color: HUES[(k + 2) % 8] }));
	}
}

// The last omen, and what the choir wrote under it.
mended.add(write_block("When the last shard is set the window will be whole, and it will look in.", vec2(200, 1290), 1600, voice("blackletter", 50.0, YELLOW) + #{ paragraph: #{ align: "center" } }).canvas);
mended.add(border_text(MENDED_W, MENDED_H, 1, 3));

let page = new_page(#{ name: "mended", size: vec2(MENDED_W, MENDED_H), paper: "cream" });
page.add(mended);
journal_entry.add(page);
