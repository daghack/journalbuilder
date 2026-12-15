// The Prism Hymnal. The great rose window of Saint Iridia broke on a held
// note, the last of the evening hymn, and the choir would not let the note
// end: they gathered the shards, and every shard was still singing its
// own small part of it. This is the hymnal they wrote from what the glass
// remembered, in every colour the white light had been hiding.
//
// Five leaves, each a section starting from its own seed, its constants
// carrying its name: the rose, the hymns round it in rings and rays; the
// shards, a hymn in each, set every way; the choir, the held note wound
// round a yantra in staves; the vortex, the hymn falling into the eye of
// the window; and the plait, the colours woven back together.

import "lib/veve" as veve;

// The window's colours, and the lead between them.
const LEAD = "#141018";
const MAGENTA = "#d6246e";
const SAFFRON = "#f2a516";
const TEAL = "#1fa3b5";
const VIOLET = "#6a2c91";
const LIME = "#7fb800";
const ULTRA = "#2a3fbf";
const VERMILION = "#e2421f";
const ROSE = "#ff6fb5";
const GOLD = "#d9a826";
const HUES = [MAGENTA, SAFFRON, TEAL, VIOLET, LIME, ULTRA, VERMILION, ROSE];

// The hymn: what the glass remembered, a line a shard.
const HYMN = [
	"Sing, and the glass remembers the sun",
	"every colour is a note the light could not hold",
	"we kept the shards in our mouths like seeds",
	"the window broke on the held note, and the note is holding still",
	"red for the throat, gold for the breath, blue for the long silence after",
	"gather the pieces, each one still singing its own small part",
	"O prism, O open hand, let the white come apart in us",
	"turn, turn, the rose is turning and we are the petals it sheds",
	"no two shards agree on the tune and all of them are right",
	"the sun came in through the wound and stayed for vespers",
];

// A pen of a colour and weight.
fn pen(colour, size) {
	new_style(new_brush_style(colour, "Ink Pen", #{ brush_size: size, min_pressure: 0.55, max_pressure: 0.9 }), new_handwriting_style())
}

// The leading between the panes: heavy and even.
fn lead(size) {
	new_style(new_brush_style(global::LEAD, "Ink Pen", #{ brush_size: size, min_pressure: 1.0, max_pressure: 1.0, pressure_profile: "constant" }), new_handwriting_style())
}

// A face, sized and coloured, its paragraph turned.
fn voice(face, size, colour, angle) {
	let t = text_style(face, #{ size: size, color: colour });
	t.paragraph.angle = angle;
	t
}

// A colour as rgba at an alpha, for washes laid over each other.
fn glass(hex, alpha) {
	let r = parse_int(hex.sub_string(1, 2), 16);
	let g = parse_int(hex.sub_string(3, 2), 16);
	let b = parse_int(hex.sub_string(5, 2), 16);
	`rgba(${r}, ${g}, ${b}, ${alpha})`
}

// The whole hymn, from line k on, round again, about n characters.
fn sung(k, n) {
	let out = "";
	let i = k;
	while out.len() < n {
		out += global::HYMN[i % global::HYMN.len()] + "; ";
		i += 1;
	}
	out
}

// ==== rose ====

// The rose window as it was, in a burst of the colours it let in: petals
// of wash laid over each other, a gilt ring with the hymn running round it,
// the hymn wound tight in its eye, the title arched over it and the hymn's
// lines thrown out from it like light, growing as they go.

seed(7101);

let ROSE_W = 1600.0;
let ROSE_C = vec2(800, 820);
let rose = new_canvas();

// The burst: wedges of colour out to past the page.
for k in 0..24 {
	let a0 = k.to_float() * 2.0 * PI() / 24.0;
	let a1 = a0 + 2.0 * PI() / 24.0;
	let wedge = new_polyline([ROSE_C, ROSE_C + vec2(1300, 0).rotated(a0), ROSE_C + vec2(1300, 0).rotated(a1)], #{ closed: true });
	rose.add(wedge.flood(#{ color: glass(HUES[k % 8], if k % 2 == 0 { 0.22 } else { 0.1 }) }, #{ texture: "wash" }));
}

// The petals: twelve circles round the eye, each its own glass.
for k in 0..12 {
	let at = ROSE_C + vec2(0, -170).rotated(k.to_float() * PI() / 6.0);
	rose.add(new_circle(at, 170).flood(#{ color: glass(HUES[k % 8], 0.4) }, #{ texture: "wash" }));
}
for k in 0..12 {
	rose.add(new_circle(ROSE_C + vec2(0, -170).rotated(k.to_float() * PI() / 6.0), 170), lead(1.2));
}
rose.add(new_circle(ROSE_C, 120).flood(#{ color: "#fbf3df" }));
rose.add(new_circle(ROSE_C, 120), lead(2.0));

// The gilt ring, and the hymn running round it, blushing as it goes.
rose.add(new_circle(ROSE_C, 420).flood(#{ color: GOLD }, #{ texture: "leaf", wear: 0.25, holes: new_circle(ROSE_C, 352) }));
rose.add(new_circle(ROSE_C, 420), lead(2.2)).add(new_circle(ROSE_C, 352), lead(2.2));
let ring_words = voice("jagged_caps", 30.0, MAGENTA, 0.0);
ring_words.toward = pen(ULTRA, 1.6);
rose.add(new_circle(ROSE_C, 375).write_along(sung(0, 140).to_upper(), ring_words + #{ toward: voice("jagged_caps", 30.0, ULTRA, 0.0).style }).canvas);

// The eye: the hymn wound in on itself.
rose.add(art::spiral_text(sung(3, 110), ROSE_C, 112, voice("missal_italic", 18.0, VIOLET, 0.0) + #{ minimum_scale: 0.4 }));

// The title, arched over, and what it is, under.
let title = voice("jagged_caps", 104.0, VERMILION, 0.0);
rose.add(new_arc(ROSE_C, 560, -0.83 * PI(), -0.17 * PI()).write_along("THE PRISM HYMNAL", title + #{ toward: voice("jagged_caps", 104.0, VIOLET, 0.0).style }).canvas);
let under = voice("blackletter", 44.0, LEAD, 0.0);
rose.add(new_arc(ROSE_C, 520, 0.2 * PI(), 0.8 * PI()).write_along("as the glass of Saint Iridia remembers it", under + #{ flip: true }).canvas);

// The rays: the hymn's lines thrown out from the ring, growing.
for k in 0..10 {
	let a = (k.to_float() + 0.5) * 2.0 * PI() / 10.0 - PI() / 2.0;
	if (a + PI() / 2.0).abs() < 0.5 || (a - PI() / 2.0).abs() < 0.5 { continue; }
	let ray = new_line(ROSE_C + vec2(440, 0).rotated(a), ROSE_C + vec2(1200, 0).rotated(a));
	// Those thrown leftward are written from their far end, to read upright.
	let words = voice("missal_hand", 22.0, HUES[k % 8], 0.0);
	rose.add(ray.write_along(HYMN[k], words + #{ flip: a.cos() < 0.0, scale_along: |d| 0.7 + d / 420.0, stop_at: "word" }).canvas);
}

let page = new_page(#{ name: "rose", size: vec2(ROSE_W, 1640), paper: "cream" });
page.add(rose);
journal_entry.add(page);

// ==== shards ====

// The window as they found it: struck from a point high on the right,
// cracks running out from it and rings round it, every shard its own
// glass, each holding a line of the hymn set the way the shard fell.

seed(7201);

let SHARDS_W = 1200.0;
let SHARDS_H = 1640.0;
let SHARDS_HIT = vec2(760, 560);
let cracks = new_rectangle(vec2(SHARDS_W / 2.0, SHARDS_H / 2.0), SHARDS_W - 120, SHARDS_H - 120);
// Rays from the blow, out past the frame.
let SHARDS_RAYS = 13;
for k in 0..SHARDS_RAYS {
	let a = k.to_float() * 2.0 * PI() / SHARDS_RAYS.to_float() + random_range(-0.18, 0.18);
	let pts = [SHARDS_HIT];
	let r = 0.0;
	while r < 1900.0 {
		r += random_range(120.0, 260.0);
		pts.push(SHARDS_HIT + vec2(r, 0).rotated(a + random_range(-0.08, 0.08)));
	}
	cracks.append(new_polyline(pts));
}
// Rings round the blow, broken and wandering.
for ring in [90.0, 210.0, 380.0, 600.0, 860.0] {
	let pts = [];
	for k in 0..(10 + (ring / 40.0).to_int()) {
		let a = k.to_float() * 2.0 * PI() / (10.0 + (ring / 40.0).floor());
		pts.push(SHARDS_HIT + vec2(ring * random_range(0.88, 1.12), 0).rotated(a));
	}
	cracks.append(new_polyline(pts, #{ closed: true }));
}
let shards = new_canvas();
let faces = cracks.faces(#{ min_area: 900 });
for (face, k) in faces {
	let hue = HUES[(k * 3) % 8];
	shards.add(face.flood(#{ color: glass(hue, random_range(0.3, 0.62)) }, #{ texture: "wash", inset: 2 }));
	let face_size = random_range(18.0, 40.0);
	let words = voice(if k % 3 == 0 { "missal_italic" } else { "missal_hand" }, face_size, LEAD, random_range(-1.4, 1.4));
	words.paragraph.clearance = 4.0;
	// A shard too small for a word keeps its colour alone.
	try {
		shards.add(write_inside_path(sung(k, 900), face, words).canvas);
	} catch {
	}
}
shards.add(cracks, lead(2.6));
// The blow itself: a star of gold where it struck.
shards.add(new_polygon(SHARDS_HIT, 46, 8, #{ step: 3 }).flood(#{ color: GOLD }, #{ texture: "leaf" }));
shards.add(new_polygon(SHARDS_HIT, 46, 8, #{ step: 3 }), lead(1.2));

let page = new_page(#{ name: "shards", size: vec2(SHARDS_W, SHARDS_H), paper: "cream" });
page.add(shards);
journal_entry.add(page);

// ==== choir ====

// The held note, written out: the choir's staves bent into rings round a
// yantra whose every triangle is a pane of its own colour, the words of
// the hymn running round between the staves, one ring each way, and four
// vévés at the corners for the four voices.

seed(7301);

let CHOIR_W = 1600.0;
let CHOIR_C = vec2(800, 800);
let choir = new_canvas();

// The yantra, its triangles' faces glazed in turn.
let yantra = geo::sri_yantra(CHOIR_C, 210);
for (face, k) in yantra.triangles.faces() {
	choir.add(face.flood(#{ color: glass(HUES[k % 8], 0.55) }, #{ texture: "wash" }));
}
for (face, k) in yantra.lotus.faces() {
	choir.add(face.flood(#{ color: glass(HUES[(k + 4) % 8], 0.3) }, #{ texture: "wash" }));
}
choir.add(yantra, #{ triangles: lead(1.6), bindu: lead(1.6), circles: lead(1.3), lotus: lead(1.2), girdles: lead(1.0), gate: lead(1.6) });

// The staves, bent round: each point along a staff goes round the yantra,
// each staff under the last a ring further in.
let CHOIR_MUSIC = "M:3/4\nL:1/8\nK:D\nd2 f2 a2 | b2 a2 f2 | g2 e2 c2 | d6- | d2 f2 a2 | d'4 c'2 | b2 a2 g2 | f6 |\n"
	+ "A2 d2 f2 | e2 d2 c2 | B2 A2 G2 | F6- | F2 A2 d2 | f4 e2 | d2 c2 B2 | A6 |]";
let CHOIR_LEN = 4200.0;
let parts = music::staff(CHOIR_MUSIC, vec2(0, 0), CHOIR_LEN, #{ space: 11.0, spacing: 150.0 });
let bend = |p| CHOIR_C + vec2(0, -(640.0 - p.y)).rotated(p.x / CHOIR_LEN * 2.0 * PI());
let bent = #{};
for name in parts.keys() {
	bent[name] = parts[name].warp(bend, #{ step: 3 });
}
choir.add(bent, #{ staff: pen(VIOLET, 1.2), bars: pen(VIOLET, 1.4), signs: pen(MAGENTA, 1.8), notes: pen(LEAD, 1.8), fill: pen(LEAD, 1.0), fill_signs: pen(MAGENTA, 1.0) });

// The words between the staves: one ring each way.
choir.add(new_circle(CHOIR_C, 560).write_along(sung(0, 300), voice("missal_hand", 30.0, VERMILION, 0.0) + #{ toward: pen(SAFFRON, 1.6) }).canvas);
choir.add(new_circle(CHOIR_C, 430).write_along(sung(5, 240), voice("missal_italic", 28.0, TEAL, 0.0) + #{ flip: true, toward: pen(ULTRA, 1.6) }).canvas);
choir.add(new_circle(CHOIR_C, 720).write_along(sung(2, 400).to_upper(), voice("jagged_caps", 32.0, MAGENTA, 0.0) + #{ toward: pen(VIOLET, 1.6) }).canvas);

// The four voices' vévés, in the corners, turned to the middle.
for (corner, k) in [vec2(170, 170), vec2(1430, 170), vec2(1430, 1430), vec2(170, 1430)] {
	let v = new_canvas().add(veve::sigil(corner, 120, #{ seed: k + 2 }), #{ lines: pen(HUES[k * 2], 3.0), fill: pen(HUES[k * 2], 1.0) });
	v.rotate_around(corner, (k.to_float() * 0.5 + 0.75) * PI() + PI() / 2.0);
	choir.add(v);
}

let page = new_page(#{ name: "choir", size: vec2(CHOIR_W, 1600), paper: "cream" });
page.add(choir);
journal_entry.add(page);

// ==== vortex ====

// Where the note went: six arms of the hymn falling in a spiral into the
// window's eye, shrinking as they fall, each blushing into the next arm's
// colour; a ring of glyph cartouches turning round the eye; and the whole
// leaf twisted as water twists going down.

seed(7401);

let VORTEX_W = 1200.0;
let VORTEX_H = 1640.0;
let VORTEX_C = vec2(600, 820);
let vortex = new_canvas();

// The night the note fell into, and rings of glass round the eye.
vortex.add(new_rectangle(VORTEX_C, VORTEX_W + 400, VORTEX_H + 400).flood(#{ color: "#1b1035" }, #{ texture: "wash" }));
for k in 0..9 {
	let r = 760.0 - k.to_float() * 82.0;
	vortex.add(new_circle(VORTEX_C, r).flood(#{ color: glass(HUES[k % 8], 0.16) }, #{ texture: "wash", holes: new_circle(VORTEX_C, r - 42.0) }));
}

// The arms: each a spiral in from the edge, the hymn along it.
for arm in 0..6 {
	let pts = [];
	let a0 = arm.to_float() * PI() / 3.0;
	let t = 0.0;
	while t < 2.3 * PI() {
		let r = 920.0 * (1.0 - t / (2.6 * PI()));
		pts.push(VORTEX_C + vec2(r, 0).rotated(a0 + t));
		t += 0.12;
	}
	let spiral = new_curve(pts);
	let words = voice(if arm % 2 == 0 { "missal_hand" } else { "blackletter" }, 50.0, HUES[arm], 0.0);
	words.style = pen(HUES[arm], 2.6);
	vortex.add(spiral.write_along(sung(arm, 1400), words + #{ toward: pen(HUES[(arm + 3) % 8], 2.6), scale_along: |d| (1.0 - d / 4200.0).max(0.3) }).canvas);
}

// The cartouches turning round the eye.
let el = glyphset("eldritch");
let block = new_canvas().add(el.block("iri", #{ position: VORTEX_C + vec2(0, -190), scale: 52 }), #{ glyph: pen(SAFFRON, 2.2), frame: pen(MAGENTA, 2.6) });
vortex.add(block.radial(VORTEX_C, 9, #{ alternate: new_canvas().add(el.block("dia", #{ position: VORTEX_C + vec2(0, -190), scale: 52 }), #{ glyph: pen(ROSE, 2.2), frame: pen(TEAL, 2.6) }) }));
vortex.add(new_circle(VORTEX_C, 110).flood(#{ color: GOLD }, #{ texture: "leaf", wear: 0.3 }));
vortex.add(new_circle(VORTEX_C, 110), lead(2.0));
vortex.add(write_line("hold", VORTEX_C - vec2(62, 0), voice("jagged_caps", 52.0, LEAD, 0.0)));

// The twist: the nearer the eye, the further round.
vortex.warp(|p| {
	let d = p - VORTEX_C;
	let r = d.length();
	VORTEX_C + d.rotated(0.9 * (1.0 - r / 1100.0).max(0.0))
}, #{ step: 3 });

let page = new_page(#{ name: "vortex", size: vec2(VORTEX_W, VORTEX_H), paper: "cream" });
page.add(vortex);
journal_entry.add(page);

// ==== plait ====

// The colours woven back together: three strands of the window's glass
// plaited across the leaf, the hymn written along each, stars of colour
// fallen round them, and the choir's last word in a block at the foot.

seed(7501);

let PLAIT_W = 2000.0;
let PLAIT_H = 1300.0;
let plait = new_canvas();
let strands = [];
for s in 0..3 {
	let pts = [];
	let x = -40.0;
	while x <= PLAIT_W + 40.0 {
		pts.push(vec2(x, 560.0 + 210.0 * (x / 260.0 + s.to_float() * 2.0 * PI() / 3.0).sin() + 40.0 * (x / 97.0).sin()));
		x += 20.0;
	}
	strands.push(new_curve(pts));
}
let band = art::interlace(strands, 96, #{ gap: 10 });
plait.add(band.fill.flood(#{ color: new_gradient([MAGENTA, SAFFRON, LIME, TEAL, ULTRA, VIOLET, MAGENTA], #{ from: vec2(0, 0), to: vec2(PLAIT_W, 0) }) }, #{ texture: "wash" }));
plait.add(band, #{ edges: lead(2.4) });
for (s, k) in strands {
	plait.add(s.write_along(sung(k * 3, 360), voice("missal_hand", 36.0, LEAD, 0.0) + #{ from: 60.0 + k.to_float() * 140.0 }).canvas);
}

// Stars of colour, fallen round the plait.
for k in 0..40 {
	let at = vec2(random_range(60.0, PLAIT_W - 60.0), if k % 2 == 0 { random_range(60.0, 260.0) } else { random_range(880.0, 1000.0) });
	let star = new_polygon(at, random_range(14.0, 40.0), [5, 7, 8][k % 3], #{ step: 2, angle: random() * PI() });
	plait.add(star.flood(#{ color: HUES[k % 8] }));
	plait.add(star, lead(0.9));
}

// The last word.
plait.add(write_block("Here the hymnal ends, and the note does not. Hold it with us: it is the colour of whatever you were about to say.", vec2(200, 1130), 1600, voice("blackletter", 40.0, VIOLET, 0.0) + #{ paragraph: #{ align: "center", angle: 0.0 } }).canvas);

let page = new_page(#{ name: "plait", size: vec2(PLAIT_W, PLAIT_H), paper: "cream" });
page.add(plait);
journal_entry.add(page);
