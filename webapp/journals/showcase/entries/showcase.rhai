// The showcase: a sample book of everything journals can draw with, every
// page the same size. After the title page and the contents:
//
//   pens      every Darkly brush; brush styles (pressure profiles and
//             ranges, colours, gradients, pooling ink, wandering pressure,
//             ink running dry, colour jitter, image paint), handwriting
//             (strokes gone over in passes, reshaped and trembling), and
//             styles made of the two
//   glyphsets every glyphset, its alphabet and a line, glyphset settings,
//             type styles (tracking, gaps, italics, scale), and glyphs
//             placed by hand
//   glyphs    every variant of every glyph of every glyphset
//   art       shapes and paths (polygons, stars, ellipses, waves, points
//             along a path), hatching, vectors, mazes, snakes, brambles,
//             eyes, moons in every phase, paths cut by shapes, brambles
//             thickening toward an origin, Huffman trees as star charts
//   generators  point distributions, vec3 and vec4, spanning trees by
//             algorithm and metric, balanced-ternary values (as glyphs, and
//             along paths), angles in degrees
//   text      text boxes, text kept clear of drawings, text along paths
//             (turned to them or held at an angle), text in a spiral,
//             scattered notes,
//             words split round drawings and broken at line ends, shaped
//             boxes, paragraph styles,
//             writing by hand: lines, blocks and glyphs set a little off
//             true; text written inside paths, by hand, and the free
//             regions of a drawing or a whole page to write it in
//   locks     every lock type, Huffman codes between bases, a lock
//             chain drawn as a maze, value kinds and their sketches, an
//             art node: a lock keyed by a code drawn as a star chart, and
//             illustrations drawing a chain's values as canvases, or run
//             on their own
//   spread    one drawing across two pages: a page split into tiles
//   layouts   pages typeset from layouts: an inline one, flex styles, the
//             layout files (the title page is one too), and marked-up
//             text, markdown(), with named spans
//   files     a journal's files besides its entries: text styles, content,
//             a layout's options, and helpers imported from lib/; the
//             library's and the showcase's own
//   appendix  what journals have gained since, a page or more each, newest
//             last: markdown in every text call; graphs (graph::parse,
//             .graph content, graph::layout) and graph_map; graph::layout's
//             names, set beside their places; places' glyphs from glyphsets
//             of their own, and ragged way texts; write_block's align, its
//             ragged lines aligned too; the symbols_to_string helper,
//             symbols written out as a string; the hidden_message
//             illustration, a secret picked out of a plain text in a
//             style of its own; canvases committed to the visual editor,
//             commit_to_editor, placed by hand (edits/showcase.json);
//             the puzzle locks (rail_fence, columnar_transposition,
//             book_cipher, steiner_triples, steiner_cipher, star_alignment,
//             symbols_to_digits), star_sightings plates, circular mazes, webs
//             and snakes, the Steiner wheels, symbol sets, symbols as text
//             (write_at) and symbolics, art::star, whole symbol sets in
//             the rings and the Steiner wheels, banded discs, a lock's
//             values by their own names, the plates' inks and helpers,
//             modular mazes (a ring in disguise that divides as it's
//             walked), graph::layout's generations, evolving a layout;
//             scale_by by a vec, across and down apart, and canvas.size_to,
//             filling a canvas or a page; restyle_set, a whole symbol
//             set in an illustration's styles, and a text call's style
//             over a scripted set's strokes; glyph_style and restyle_set
//             in every illustration that draws a set;
//             the symbolics a canvas holds, each changed in the visual
//             editor through the canvas's commit (edits/showcase.json's
//             symbolics); a journal's own brushes, brushes/NAME.yaml,
//             Darkly brushes drawn with by name; the
//             library's own brushes: pens for scrolls (Iron Gall Quill,
//             Crowquill, Dry Reed, Feathered Ink, Faded Ink), Sepia Wash,
//             Gilt and Scorch, and Guilloche, Star Trail, Thornline,
//             Enchanted Ink and Twisted Cord; and its arcane ones, each
//             stranger than the last: Driving Rain, Levin, Baleful Star,
//             Witch Oil, Sanguine, Veinwork, Knell, Keybone, Harrow and
//             Glossolalia; and its heavy darks: Flying White, Rend,
//             Strands and Horrid; its gothic ones, Mezzotint, Fraktur,
//             Shroud, Cinder and Drypoint; and Balefire; more puzzle
//             locks: routes and marks (knights_tour and turning_grille,
//             their tour and grille drawn, scytale, morse_code, baconian)
//             and keyed ciphers (autokey, homophonic,
//             straddling_checkerboard, trifid, chaocipher)
//             and the library's drawing helpers: lib/shapes,
//             lib/engraving, lib/gothic and lib/leaves; a leaf aged,
//             folded and walled, ribbons of writing, rings, offset
//             curves and construction lines; paths joined from a list
//             and shapes shaded on their shadow side; trees woven into
//             ribbons that carry text, art::ribbons, and their
//             claws, wandering middles and widths that vary; four
//             more of the library's brushes: Warding, Concertina,
//             Hatching and Foxing; and ten more: Railing, Ashlar,
//             Fetter, Sutures and Woodgrain, then Plume, Gossamer,
//             Tidemark, Obsidian and Wyrmscale; the library's
//             engraver's brushes (Hatcher, Cross-Hatcher, Stipple,
//             Rastrum, Stitch, Bubbles) and its night ones, on two pages
//             (Glow, Ripples, Moon Road; Starfield, Prism, Sparks); the
//             sky and water kit, lib/sky, and chance::between; path
//             tools (booleans, offsets, facing, length and point_at,
//             points, warp, moved copies, append of a list); curves
//             and tubes, hatching and scattering by a function;
//             canvases drawn over (covers) and kept bare, bent and
//             copied; Morse along a path; and the small helpers (map,
//             filter and reduce on ranges, to_int, replaced, letters,
//             changed, vec * vec, palette, brush inputs); and the
//             brushes that know which way a stroke runs and throw
//             marks across it (Rim Light, Scatter); and regions: a
//             canvas laid over others by the shape it covers, contains
//             and distance_to, points scattered through a region and
//             kept out of a shape, and the streams canvases draw on;
//             symbols with names and what they stand for (seven_signs,
//             set.names, set.associations, symbol_legend); modular
//             arithmetic, modular::; deduction locks, affine_law,
//             evidence:: and evidence_notes, result.solution; and clue
//             text, lib/clues in voices (voice_scholar); operation
//             tables, tables:: and the operation_table illustration; table
//             locks, operation_table; and seal turnings, seal_turnings,
//             with clue text for tables' facts; cycles, permutation::,
//             cycle_law and cycle_ring; counting_out and change_ringing,
//             locks and illustrations; sequence_key and two_classes, with
//             clue text for cycles and classes; calendar_reckoning and
//             calendar_leaf, index_table and power_table, residue_loom;
//             magic_square and kamea_sigil, weavers_rule and knot_rows;
//             vigil_candles, set.lexicon, lexicon::, and steer on
//             affine_law and cycle_law by a lexicon source; concordance,
//             a logic grid, concordance::, its lock and
//             concordance_clues; and hint slips, layout("hint_slips");
//             water damage, new_water_damage and page.add(effect); and
//             what else can happen to a page: new_fire_damage, new_fold,
//             new_crumple, new_tear and new_sun_fading; and every brush
//             as it comes, new_brush_style(colour, name), drawn as its
//             file's defaults say, on four pages; a style file whose
//             lengths are in glyph scales (version 2) at three sizes, and
//             blend(a, b, t): text styles, styles and colours part way
//             between; tone fills, path.tone(t, style, #{ kind, gap,
//             holes }), each kind's ramp from 0 to 1, a tone that
//             changes from place to place, and regions toned apart
//             whose lines meet; and hatch's grid and holes; isometric
//             worlds, iso::block, world.engrave with shafts and lamps,
//             lib/halls's stairs and doors, a lifted block's impossible
//             join, and what of a thread or a wall shows; text along
//             paths, path.write_along: shrinking into a spiral, over
//             three walls with what's left, on from where it ended,
//             under an arc and from a neat hand to a wild one; mazes,
//             maze::grid, hex and rings carved three ways, a walk with
//             the left hand on the wall written along, and a slanted
//             maze's way through; glyph parts, the figures glyphset's
//             pictures styled part by part, drawn whole, and their
//             parts toned; floods, path.flood(style, #{ holes, soft,
//             ragged, grain, inset, offset }): colour laid flat, crisp,
//             soft, ragged and grained, kept inside lines and out of
//             register, and parts named fill laid flat; leaf and
//             washes, flood's texture and wear; and papers, a page each,
//             page.paper cream and photocopy, with new_stains,
//             new_gutter, new_deckle and new_print_wear; book faces,
//             glyphsets drawn for a broad flat nib, each with its text
//             style (blackletter, rotunda, jagged_caps; missal_hand,
//             missal_italic and lombardic versals); small capitals,
//             notes and verse, typeset: type small_caps and raise, a
//             run-in head, markdown's notes and note_number, notes(flow)
//             at a column's foot and beside it, paragraph hang; and
//             initials and rules: initial's filigree and boxed, in
//             styles of their own, and rule's kinds; ornament: the
//             ornaments glyphset, art::frame's corners and whole repeats
//             (a heading's bar, turned corners) and path.band along
//             circles, waves, lines and an arc; and interlace,
//             art::interlace's formations, a gilded knot, rings, a plait
//             of open bands, start and gap; geometry: geo::'s sacred
//             figures (the Sri Yantra's parts, the flower of life,
//             Metatron's cube, the vesica, nested polygons) and their
//             options; faces and radial copies: path.faces washed and
//             filled, path.radial and canvas.radial with flip, upright,
//             alternate and phase, a rose window; sigils: lib/veve's
//             sigils, strokes and terminals, and the veve_marks set;
//             marks round shapes, and staffs: lib/marks' corners,
//             on_edges and staff; and glyph blocks, and spirals:
//             glyphset.block's rows and frames, a ring of cartouches,
//             and lib/spirals' panel and spiral; music, written as text:
//             music::staff's staves, keys, clefs, rests and beams;
//             lineage trees, graph::tree and the lineage_tree
//             illustration, and path.dashed; timelines, the timeline
//             illustration down and across; maps, lib/map's coasts,
//             rivers, borders, mountains, woods, towns, pointers and
//             compass, and the map_marks glyphs; callouts and
//             swatches, lib/callouts' aligned, around, across and
//             swatches; the script glyphsets, lang_liturgy, missal_runes
//             and missal_materials named by their symbol sets, and
//             eldritch_display and eldritch_cursive written; and the
//             layouts after the mikey_books, typeset: ritual_spread's two
//             pages, missal_chapter, glyph_wall, seal_page and
//             missal_title's title and contents, with flow's filler;
//             outlines a part each, tree.add_hull's parts; water
//             that leaves the ink its own colour, browning; ink bled
//             alike all over a page, new_ink_bleed; the twig
//             glyphset, small letters of straight stems and arms; a
//             page drawn on another, page.paper = page; and the
//             whisperlight faces, letters nearly English, and the five
//             forms of every sign of whisperlight_extreme; and what shows
//             behind a page where its paper's gone, page.background
//
// Pages are bound with new_book: numbered, named and listed in the
// contents.
//
// When journals gain a capability (a function, an art tool, a brush, a
// glyphset, a lock type), it gets a labelled example on a new page at the
// end of the appendix: see CLAUDE.md.
// tests/showcase.rs fails when a function scripts can call, or a built-in
// (anything in webapp/library/), isn't in this file. Render it on parchment to see it as a book:
// journalbuild showcase --parchment (or --pdf).

// ---- the book's look ----

// Every page is this size, its content between these margins.
const W = 1200.0;
const H = 1600.0;
const LEFT = 100.0;
const RIGHT = 1100.0;
const TOP = 210.0;
const BOTTOM = 1470.0;

// Red and near-black inks, with a few darker colours for drawings.
const INK = "#2b1d12";
const RED = "#9b2318";
const GREEN = "#3d6b2a";
const BLUE = "#1f4e7a";
const GOLD = "#8a6212";
const BARK = "#6b4423";

// The book's pen, in `colour`, by a steady hand.
fn pen(colour) {
	new_style(new_brush_style(colour, "Ink Pen", #{ brush_size: 1.6, min_pressure: 0.4, max_pressure: 0.8 }), new_handwriting_style())
}

const TEXT = pen(INK);
const CAPTION = new_style(new_brush_style(RED, "Ink Pen", #{ brush_size: 1.2 }), new_handwriting_style());
const LINE = new_style(new_brush_style(INK, "Ink Pen", #{ brush_size: 2.0 }), new_handwriting_style());
// Headings' calligraphy nib, with the constant pressure a broad nib wants.
const HEADING = new_style(new_brush_style(RED, "Calligraphy", #{ brush_size: 1.5, min_pressure: 0.48, max_pressure: 0.96, pressure_profile: "constant" }), new_handwriting_style());
// Glyphset samples and glyphs: a fine pen, so the glyphs' shapes show.
const SAMPLE = new_style(new_brush_style(INK, "Ink Pen", #{ brush_size: 2.2, min_pressure: 0.4, max_pressure: 0.8 }), new_handwriting_style());
// A bramble's parts' styles, by part.
const BRAMBLE = #{ vines: pen(BARK), leaves: pen(GREEN), flowers: LINE };

// Text is in plain, a glyphset made to read easily; headings are in loche.
const PLAIN = glyphset("plain");
const LOCHE = glyphset("loche_upper");

const LOREM = "Lorem ipsum dolor sit amet, consectetur adipiscing elit, sed do eiusmod tempor incididunt ut labore et dolore magna aliqua. Ut enim ad minim veniam, quis nostrud exercitation ullamco laboris nisi ut aliquip ex ea commodo consequat. Duis aute irure dolor in reprehenderit in voluptate velit esse cillum dolore eu fugiat nulla pariatur. Excepteur sint occaecat cupidatat non proident, sunt in culpa qui officia deserunt mollit anim id est laborum. ";

// ---- writing ----

// `text` written from (x, y) to the right, along a line through the middle
// of its glyphs: write_line(text, at, #{ style, type, paragraph }).
fn write(text, x, y, size) {
	write_line(text, vec2(x, y), #{ style: global::TEXT, type: new_type_style(global::PLAIN, size) })
}

fn write_in(text, x, y, size, style, glyphs) {
	write_line(text, vec2(x, y), #{ style: style, type: new_type_style(glyphs, size) })
}

// A label naming the calls an example shows.
// "bordered: false" and "center_bordered: false", each that a symbol
// ring's options turn off, for its label.
fn borders(o) {
	let off = [];
	for key in ["bordered", "center_bordered"] {
		if key in o && !o[key] { off.push(`${key}: false`); }
	}
	off.reduce(|said, k| if said == "" { k } else { said + ", " + k }, "")
}

fn caption(text, y) {
	write_in(text, global::LEFT, y, 22, global::CAPTION, global::PLAIN)
}

// A heading within a page.
fn subhead(text, y) {
	write_in(text, global::LEFT, y, 36, global::HEADING, global::LOCHE)
}

// A wave from x0 to x1 about y, its curves' controls rise above and below
// it: rising at most rise * sqrt(3) / 6.
fn wave(x0, x1, y, rise) {
	new_wave(vec2(x0, y), vec2(x1, y), #{ amplitude: rise * 3.0.sqrt() / 6.0 })
}

// An art::eye's parts drawn as a canvas: its iris washed in colour with
// watercolour brushes sized by its iris_radius, darkest where it pools at
// the rim, its lids gone round in the colour, and its lines in ink.
fn inked_eye(eye, colour, ink) {
	let r = eye.iris_radius;
	let wash = |brush, min, max, size| new_style(new_brush_style(colour, brush, #{ brush_size: size, min_pressure: min, max_pressure: max, pressure_profile: "taper" }), new_handwriting_style());
	// Part by part, so the colour goes under the lines (canvas.add(eye,
	// styles) would draw them in name order).
	new_canvas()
		.add(eye.wash, wash.call("Smooth Watercolor", 0.2, 0.35, r * 0.3))
		.add(eye.rim, wash.call("Rough Watercolor", 0.6, 0.95, r * 0.12))
		.add(eye.accent, wash.call("Ink Pen", 0.2, 0.6, 1.2))
		.add(eye.lines, ink)
}

// ---- binding pages into the book ----
//
// new_book numbers pages from 3, after the title page and the contents,
// and names them for their number and section, so their files sort in
// order; book.contents says where each section starts.

let book = new_book(#{ first: 3 });

// A fresh page for `section`: a canvas with its running head drawn.
fn sheet(section) {
	new_canvas()
		.add(write_in(section, global::LEFT, 105, 48, global::HEADING, global::LOCHE))
		.add(new_line(vec2(global::LEFT, 150), vec2(global::RIGHT, 150)), global::CAPTION)
}

// Bind a sheet: a page the book's size, with a folio under it.
fn bind(section, canvas) {
	canvas.add(write_in(`${this.next}`, global::W / 2 - 8, global::H - 80, 24, global::CAPTION, global::PLAIN));
	this.add(section, new_page(#{ size: vec2(global::W, global::H) }).add(canvas));
}

// ---- pens: every brush ----

// The library's own brushes, which the appendix draws: the pens page has
// room for Darkly's.
const LIBRARY_BRUSHES = ["Iron Gall Quill", "Crowquill", "Dry Reed", "Feathered Ink", "Faded Ink", "Sepia Wash", "Gilt", "Scorch", "Guilloche", "Star Trail", "Thornline", "Enchanted Ink", "Twisted Cord",
	"Driving Rain", "Levin", "Baleful Star", "Witch Oil", "Sanguine", "Veinwork", "Knell", "Keybone", "Harrow", "Glossolalia",
	"Flying White", "Rend", "Strands", "Horrid",
	"Mezzotint", "Fraktur", "Shroud", "Cinder", "Drypoint", "Balefire",
	"Warding", "Concertina", "Hatching", "Foxing",
	"Railing", "Ashlar", "Fetter", "Sutures", "Woodgrain", "Plume", "Gossamer", "Tidemark", "Obsidian", "Wyrmscale",
	"Hatcher", "Cross-Hatcher", "Rastrum", "Stitch", "Bubbles", "Stipple", "Glow", "Ripples", "Moon Road", "Starfield", "Prism", "Sparks",
	"Rim Light", "Scatter"];
//
// A style is what strokes are drawn in: a brush style (the ink: a colour,
// a Darkly brush, how wide its marks are and how it presses) and a
// handwriting style (the hand: how it goes over its strokes and sets
// glyphs). Each brush draws a wave, over bare paper and then over
// hatching, since some (Blur, Smudge, Liquify, Clone) only move ink that's
// already there.

let pens = sheet("pens");
pens.name = "brushes";
pens.add(caption("brush_names(), new_brush_style(colour, brush, #{ brush_size }), brush_style.brush_size", TOP));
let y = TOP + 70;
for name in brush_names() {
	// Darkly's: the showcase's own, Broad Nib, and the library's own have
	// pages in the appendix.
	if name == "Broad Nib" || name in LIBRARY_BRUSHES { continue; }
	pens.add(write(name, LEFT, y, 24));
	pens.add(new_rectangle(vec2(910, y), 380, 54).hatch(7.0, #{ angle: 0.8, roughness: 0.6 }), CAPTION);
	let brush = new_brush_style(INK, name, #{ brush_size: 6, max_pressure: 0.9 });
	brush.brush_size = 9;
	pens.add(wave(380, RIGHT, y, 24), new_style(brush, new_handwriting_style()));
	y += 76;
}
book.bind("pens", pens);

// Pressure runs along each stroke as its brush's profile says, between its
// min_pressure and max_pressure.
let pens = sheet("pens");
pens.add(subhead("pressure profiles", TOP));
pens.add(caption("new_brush_style(..., #{ pressure_profile }): \"ramp\", \"taper\", \"constant\" or \"pointed\"; brush_style.brush", TOP + 50));
let steady = new_handwriting_style();
let y = TOP + 110;
for profile in ["ramp", "taper", "constant", "pointed"] {
	let brush = new_brush_style(GOLD, "Ink Pen", #{ brush_size: 10, min_pressure: 0.05, max_pressure: 1.0, pressure_profile: profile });
	assert(brush.min_pressure == 0.05 && brush.max_pressure == 1.0 && brush.brush == "Ink Pen", "unexpected brush style");
	pens.add(write(profile, LEFT, y, 24));
	if profile == "pointed" {
		// Pointed goes by which way the pen moves, so it's a zigzag: heavy
		// going down, a hairline going up.
		brush.min_pressure = 0.2;
		let x = 380.0;
		while x < RIGHT - 60 {
			pens.add(new_line(vec2(x, y - 20), vec2(x + 30, y + 20)), new_style(brush, steady));
			pens.add(new_line(vec2(x + 30, y + 20), vec2(x + 60, y - 20)), new_style(brush, steady));
			x += 60;
		}
	} else {
		pens.add(new_line(vec2(380, y), vec2(RIGHT, y)), new_style(brush, steady));
	}
	y += 60;
}

// How hard the brush presses: heavier marks the harder it presses (how
// much depends on the brush). In SVG output a stroke is brush_size *
// max_pressure wide.
y += 30;
pens.add(subhead("pressure", y));
pens.add(caption("new_brush_style(..., #{ min_pressure, max_pressure }), brush_style.max_pressure", y + 50));
y += 110;
for (range, i) in [[0.1, 0.25], [0.25, 0.55], [0.4, 1.0]] {
	let brush = new_brush_style(BLUE, "Charcoal", #{ brush_size: 8, min_pressure: range[0], max_pressure: range[1] });
	assert(brush.max_pressure == range[1], "max_pressure reads back");
	pens.add(write(["light", "middling", "heavy"][i], LEFT, y, 24));
	pens.add(wave(380, RIGHT, y, 14), new_style(brush, steady));
	y += 60;
}

// Colours: CSS names, hex, rgb(), hsl() and alpha.
y += 30;
pens.add(subhead("colours", y));
pens.add(caption("CSS colours: named, hex, rgb(), hsl(), and alpha", y + 50));
y += 110;
let colours = [["named", "darkgoldenrod"], ["hex", "#1f4e7a"], ["rgb", "rgb(155, 35, 24)"], ["hsl", "hsl(100, 50%, 28%)"], ["alpha", "rgba(43, 29, 18, 0.4)"]];
for (colour, i) in colours {
	let x = LEFT + i * 205;
	let brush = new_brush_style(colour[1], "Rough Ink", #{ brush_size: 9, min_pressure: 0.4, max_pressure: 0.8 });
	assert(brush.color == colour[1], "colour didn't stick");
	pens.add(write(colour[0], x, y, 22));
	pens.add(wave(x, x + 170, y + 45, 14), new_style(brush, steady));
}

// Gradients, in place of a colour: along each stroke from start to end,
// across the page from one point to another, or out from a centre.
// Colours are spaced evenly, or placed as [position, colour].
y += 150;
pens.add(subhead("gradients", y));
y += 70;
pens.add(caption("new_gradient(colours): along each stroke", y));
let rough = new_brush_style(new_gradient([RED, GOLD, BLUE]), "Rough Ink", #{ brush_size: 9, min_pressure: 0.4, max_pressure: 0.8 });
pens.add(wave(640, RIGHT, y, 22), new_style(rough, steady));
y += 75;
pens.add(caption("#{ from, to }: across, colours placed", y));
let across = pen(RED);
across.color = new_gradient([GREEN, [0.7, GOLD], RED], #{ from: vec2(640, 0), to: vec2(RIGHT, 0) });
pens.add(new_rectangle(vec2(870, y), 460, 50).hatch(8.0, #{ angle: 1.1 }), across);
y += 75;
let words = pen(RED);
words.color = new_gradient([BLUE, INK, RED], #{ from: vec2(640, 0), to: vec2(RIGHT, 0) });
pens.add(caption("style.color = a gradient", y));
pens.add(write_in("Lorem ipsum dolor sit amet", 640, y, 28, words, PLAIN));
y += 130;
pens.add(caption("#{ center, radius }: out from a point", y));
let glow = new_gradient([INK, GOLD, "rgba(155, 35, 24, 0.3)"], #{ center: vec2(870, y), radius: 100 });
let spiral = new_path().move_to(vec2(870, y));
for i in 1..220 {
	let a = i * 0.11;
	spiral.line_to(vec2(870 + a * 4.0 * a.cos(), y + a * 4.0 * a.sin()));
}
pens.add(spiral, new_style(new_brush_style(glow, "Ink Pen", #{ brush_size: 3, min_pressure: 0.4, max_pressure: 0.8 }), steady));
book.bind("pens", pens);

// Strokes gone over: a hand draws each stroke in `passes` passes, each
// pass's ends straying by up to `pass_end_jitter` units. One pass with
// some jitter roughens a hand; many make the manic, scored-over look of
// writing gone over again and again. Text in the style is gone over too.
let pens = sheet("pens");
pens.add(subhead("going over strokes", TOP));
pens.add(caption("new_handwriting_style(#{ passes: n, pass_end_jitter: d }): each stroke drawn n times, its ends astray by up to d", TOP + 50));
let fine = new_brush_style(INK, "Ink Pen", #{ brush_size: 0.8, min_pressure: 0.5, max_pressure: 0.9 });
let y = TOP + 130;
for row in [[1, 0, "clean"], [1, 2.5, "a rough hand"], [3, 4, "gone over"], [7, 7, "and over"]] {
	let hand = new_handwriting_style(#{ passes: row[0], pass_end_jitter: row[1] });
	assert(hand.passes == row[0] && hand.pass_end_jitter == row[1], "passes and pass_end_jitter read back");
	let style = new_style(fine, hand);
	pens.add(write(`${row[2]}: ${row[0]}, ${row[1]}`, LEFT, y, 24));
	pens.add(wave(380, 760, y, 22), style);
	pens.add(new_circle(vec2(850, y), 30), style);
	pens.add(write_in("lorem", 920, y, 56, style, LOCHE));
	y += 110;
}
y += 40;
pens.add(caption("a manic hand: passes = 7, pass_end_jitter = 9, in a tapering pen", y));
let scored = new_brush_style(INK, "Ink Pen", #{ brush_size: 1.1, min_pressure: 0.5, max_pressure: 0.95, pressure_profile: "taper" });
let manic = new_style(scored, new_handwriting_style(#{ passes: 7, pass_end_jitter: 9 }));
pens.add(write_in("lorem ipsum", LEFT, y + 110, 96, manic, LOCHE));
pens.add(write_in("dolor sit amet", LEFT, y + 210, 96, manic, LOCHE));
y += 300;
pens.add(caption("a heading gone over twice, passes = 2, pass_end_jitter = 3, in red: style.color = RED", y));
let twice = new_style(scored, new_handwriting_style(#{ passes: 2, pass_end_jitter: 3 }));
twice.color = RED;
pens.add(write_in("consectetur adipiscing", LEFT, y + 80, 60, twice, LOCHE));
y += 170;
pens.add(caption("body text in a rough hand: style.passes = 1, style.pass_end_jitter = 1.2", y));
let rough = TEXT;
rough.passes = 1;
rough.pass_end_jitter = 1.2;
pens.add(write_in("Lorem ipsum dolor sit amet, consectetur adipiscing elit,", LEFT, y + 60, 30, rough, PLAIN));
pens.add(write_in("sed do eiusmod tempor incididunt ut labore et dolore.", LEFT, y + 110, 30, rough, PLAIN));
book.bind("pens", pens);

// Strokes reshaped: stroke_point_jitter moves every point of every pass,
// control points included, each its own way, so curves bend differently
// rather than just shifting.
let pens = sheet("pens");
pens.add(subhead("reshaping strokes", TOP));
pens.add(caption("new_handwriting_style(#{ stroke_point_jitter: d }): every point of every pass, control points too, astray by up to d", TOP + 50));
let y = TOP + 130;
for d in [0, 1.5, 4, 8] {
	let style = new_style(fine, new_handwriting_style(#{ stroke_point_jitter: d }));
	assert(style.stroke_point_jitter == d, "stroke_point_jitter reads back");
	pens.add(write(`stroke_point_jitter ${d}`, LEFT, y, 24));
	pens.add(wave(380, 760, y, 22), style);
	pens.add(new_circle(vec2(850, y), 30), style);
	pens.add(write_in("lorem", 920, y, 56, style, LOCHE));
	y += 110;
}
y += 40;
pens.add(caption("with passes: passes = 4, pass_end_jitter = 3, stroke_point_jitter = 3, each pass bent its own way", y));
let bent = new_style(scored, new_handwriting_style(#{ passes: 4, pass_end_jitter: 3, stroke_point_jitter: 3 }));
pens.add(write_in("lorem ipsum", LEFT, y + 110, 96, bent, LOCHE));
y += 200;
pens.add(caption("body text with unsteady curves: style.stroke_point_jitter = 0.8, in red", y));
let unsteady = TEXT;
unsteady.color = RED;
unsteady.stroke_point_jitter = 0.8;
pens.add(write_in("Lorem ipsum dolor sit amet, consectetur adipiscing elit,", LEFT, y + 60, 30, unsteady, PLAIN));
pens.add(write_in("sed do eiusmod tempor incididunt ut labore et dolore.", LEFT, y + 110, 30, unsteady, PLAIN));
book.bind("pens", pens);

// A hand's slow tremor: stroke_warp bends each pass by smooth noise along
// it, up to stroke_warp across and down, turning about every
// stroke_warp_length, so lines waver and curves wobble rather than fuzz.
let pens = sheet("pens");
pens.add(subhead("a trembling hand", TOP));
pens.add(caption("new_handwriting_style(#{ stroke_warp: a, stroke_warp_length: l }): each pass bent up to a, turning every l or so", TOP + 50));
let y = TOP + 130;
for row in [[0, 20], [1, 20], [2.5, 20], [2, 60], [5, 150]] {
	let style = new_style(fine, new_handwriting_style(#{ stroke_warp: row[0], stroke_warp_length: row[1] }));
	assert(style.stroke_warp == row[0] && style.stroke_warp_length == row[1], "stroke_warp reads back");
	pens.add(write(`warp ${row[0]}, length ${row[1]}`, LEFT, y, 24));
	pens.add(new_line(vec2(380, y), vec2(760, y)), style);
	pens.add(new_circle(vec2(850, y), 30), style);
	pens.add(write_in("lorem", 920, y, 56, style, LOCHE));
	y += 110;
}
y += 40;
pens.add(caption("with passes: passes = 3, pass_end_jitter = 1, stroke_warp = 2, each pass trembling its own way", y));
let trembling = new_style(scored, new_handwriting_style(#{ passes: 3, pass_end_jitter: 1, stroke_warp: 2 }));
pens.add(write_in("lorem ipsum", LEFT, y + 110, 96, trembling, LOCHE));
y += 200;
pens.add(caption("body text in an old hand: style.stroke_warp = 0.7, style.stroke_warp_length = 30, in red", y));
let old_hand = TEXT;
old_hand.color = RED;
old_hand.stroke_warp = 0.7;
old_hand.stroke_warp_length = 30;
pens.add(write_in("Lorem ipsum dolor sit amet, consectetur adipiscing elit,", LEFT, y + 60, 30, old_hand, PLAIN));
pens.add(write_in("sed do eiusmod tempor incididunt ut labore et dolore.", LEFT, y + 110, 30, old_hand, PLAIN));
book.bind("pens", pens);

// Ink as a hand leaves it: pooling toward the bottom of each glyph, a
// gradient down each glyph, and pressure wandering along each stroke.
let pens = sheet("pens");
pens.add(subhead("pooling ink", TOP));
pens.add(caption("new_brush_style(..., #{ pool: p, pool_depth: d }): up to p heavier over the lowest d of each glyph", TOP + 50));
let y = TOP + 150;
for row in [[0, 0.3], [0.6, 0.3], [1.2, 0.5]] {
	let brush = new_brush_style(INK, "Ink Pen", #{ brush_size: 3.2, min_pressure: 0.2, max_pressure: 0.45, pool: row[0], pool_depth: row[1] });
	assert(brush.pool == row[0] && brush.pool_depth == row[1], "pool and pool_depth read back");
	pens.add(write(`pool ${row[0]}, depth ${row[1]}`, LEFT, y, 24));
	pens.add(write_in("lorem ipsum", 400, y, 72, new_style(brush, steady), LOCHE));
	y += 105;
}
pens.add(caption("new_gradient(colours, #{ vertical: true }): down each glyph, top to bottom", y));
let darkening = new_gradient([RED, [0.6, RED], INK], #{ vertical: true });
pens.add(write_in("dolor sit amet", LEFT, y + 90, 72, new_style(new_brush_style(darkening, "Ink Pen", #{ brush_size: 3.2, max_pressure: 0.6 }), steady), LOCHE));
y += 175;
pens.add(caption("both: ink pooling dark at the bottom of plain text", y));
// Properties set the same settings after: style.pool, style.pool_depth.
let pooled_ink = new_style(new_brush_style(new_gradient([RED, [0.5, RED], INK], #{ vertical: true }), "Ink Pen", #{ brush_size: 1.6, max_pressure: 0.6 }), steady);
pooled_ink.pool = 0.5;
pooled_ink.pool_depth = 0.3;
pens.add(write_in("Lorem ipsum dolor sit amet, consectetur adipiscing elit,", LEFT, y + 60, 30, pooled_ink, PLAIN));
pens.add(write_in("sed do eiusmod tempor incididunt ut labore et dolore.", LEFT, y + 110, 30, pooled_ink, PLAIN));

y += 190;
pens.add(subhead("wandering pressure", y));
pens.add(caption("brush_style.pressure_wander = v, .pressure_wander_length = l: up to v either way, every l or so", y + 50));
y += 130;
for profile in ["ramp", "taper", "constant"] {
	pens.add(write(profile, LEFT, y, 24));
	for (wander, i) in [0, 0.35] {
		let brush = new_brush_style(GOLD, "Ink Pen", #{ brush_size: 10, min_pressure: 0.05 });
		brush.pressure_profile = profile;
		brush.pressure_wander = wander;
		brush.pressure_wander_length = 70;
		assert(brush.pressure_wander == wander && brush.pressure_wander_length == 70, "wander reads back");
		pens.add(new_line(vec2(330 + i * 400, y), vec2(690 + i * 400, y)), new_style(brush, steady));
	}
	y += 55;
}
pens.add(caption("a hand that wanders: new_brush_style(..., #{ pressure_wander: 0.35, pressure_wander_length: 10 }), tapering", y));
let wandering = new_brush_style(INK, "Ink Pen", #{ brush_size: 1.8, pressure_profile: "taper", pressure_wander: 0.35, pressure_wander_length: 10 });
pens.add(write_in("lorem ipsum dolor", LEFT, y + 80, 72, new_style(wandering, steady), LOCHE));
book.bind("pens", pens);

// A dip pen running dry: each stroke lighter and thinner than the last,
// falling off faster as the dip runs out, until it's written redip_every
// glyphs (or that much length of stroke), down by ink_load, and is dipped
// again before its next word. Each pen (brush and colour) has its own ink,
// counted in the order strokes are drawn on the canvas.
let pens = sheet("pens");
pens.add(subhead("running dry", TOP));
pens.add(caption("new_brush_style(..., #{ ink_load: l, redip_every: n }): down by l after n glyphs, dipped again at the next word", TOP + 50));
let dipped = new_brush_style(INK, "Ink Pen", #{ brush_size: 1.6, min_pressure: 0.4, max_pressure: 0.8, ink_load: 0.45, redip_every: 45 });
assert(dipped.ink_load == 0.45 && dipped.redip_every == 45.0 && dipped.redip_by == "glyphs", "ink reads back");
let block = write_block(LOREM, vec2(LEFT, TOP + 110), RIGHT - LEFT, #{ style: new_style(dipped, steady), type: new_type_style(PLAIN, 30), paragraph: #{ line_height: 1.45 } });
pens.add(block.canvas);
let y = block.bottom + 60;
pens.add(caption("brush_style.redip_by = \"length\", .redip_every = 2400: dipped every 2400 units of stroke, here hatching", y));
let hatching = new_brush_style(INK, "Ink Pen", #{ brush_size: 2.4, min_pressure: 0.5, max_pressure: 0.9 });
hatching.ink_load = 0.7;
hatching.redip_by = "length";
hatching.redip_every = 2400;
assert(hatching.redip_by == "length", "redip_by reads back");
for i in 0..52 {
	pens.add(new_line(vec2(LEFT + i * 18, y + 50), vec2(LEFT + 60 + i * 18, y + 230)), new_style(hatching, steady));
}
y += 290;
pens.add(caption("each pen its own ink: style.ink_load = 0.5, .redip_every = 12, red words among near-black", y));
let dry_red = pen(RED);
dry_red.ink_load = 0.5;
dry_red.redip_every = 12;
let dry_ink = pen(INK);
dry_ink.ink_load = 0.5;
dry_ink.redip_every = 30;
let x = LEFT;
for (word, i) in ["Lorem", "ipsum", "dolor", "sit", "amet,", "consectetur", "adipiscing", "elit,", "sed", "do", "eiusmod"] {
	let line = write_line(word, vec2(x, y + 70), #{ style: if i % 3 == 1 { dry_red } else { dry_ink }, type: new_type_style(PLAIN, 34) });
	pens.add(line);
	x = line.bounds().max.x + 14;
}
book.bind("pens", pens);

// A style is a brush style and a handwriting style, their settings read
// and set on the style as one; default_style() is the book's plainest.
let pens = sheet("pens");
pens.add(subhead("styles", TOP));
pens.add(caption("new_style(brush_style, handwriting_style): the ink and the hand", TOP + 50));
let ink = new_brush_style(BLUE, "Rough Ink", #{ brush_size: 1.8, max_pressure: 0.6, pressure_profile: "taper" });
let hand = new_handwriting_style(#{ passes: 2, pass_end_jitter: 2 });
let style = new_style(ink, hand);
assert(style.brush == "Rough Ink" && style.passes == 2, "a style's settings are its parts'");
pens.add(write_in("lorem ipsum dolor sit amet", LEFT, TOP + 140, 60, style, LOCHE));
pens.add(caption("default_style(): an Ink Pen, black, 1.2 wide; style.brush_size = 2.4, style.color = RED", TOP + 230));
let plain_style = default_style();
pens.add(write_in("lorem ipsum dolor sit amet", LEFT, TOP + 300, 60, plain_style, LOCHE));
plain_style.brush_size = 2.4;
plain_style.color = RED;
pens.add(write_in("lorem ipsum dolor sit amet", LEFT, TOP + 390, 60, plain_style, LOCHE));

// Colour jitter: each stroke (each subpath, so each pass) a little off its
// colour, lightness moved up to color_jitter either way in OKLab and hue
// and chroma half as far (less in dark inks); a gradient's colours move
// with its stroke.
let y = TOP + 500;
pens.add(subhead("colour jitter", y));
pens.add(caption("new_brush_style(..., #{ color_jitter: j }): each stroke off its colour by up to j, in OKLab lightness", y + 50));
y += 140;
for j in [0, 0.04, 0.1] {
	let brush = new_brush_style(RED, "Rough Ink", #{ brush_size: 7, min_pressure: 0.4, max_pressure: 0.8, color_jitter: j });
	assert(brush.color_jitter == j, "color_jitter reads back");
	pens.add(write(`color_jitter ${j}`, LEFT, y, 24));
	for k in 0..4 {
		pens.add(wave(380 + k * 180, 520 + k * 180, y, 22), new_style(brush, steady));
	}
	y += 85;
}
pens.add(caption("with passes: style.passes = 4, style.pass_end_jitter = 4, style.color_jitter = 0.08: each pass its own shade", y));
let shaded = new_style(new_brush_style(INK, "Ink Pen", #{ brush_size: 2.6, min_pressure: 0.5, max_pressure: 0.95, pressure_profile: "taper" }), steady);
shaded.passes = 4;
shaded.pass_end_jitter = 4;
shaded.color_jitter = 0.08;
pens.add(write_in("lorem ipsum dolor", LEFT, y + 110, 96, shaded, LOCHE));
y += 200;
pens.add(caption("a gradient, new_gradient([RED, INK], #{ vertical: true }), with color_jitter = 0.1: each stroke its own shade of it", y));
let jittered_ink = new_style(new_brush_style(new_gradient([RED, INK], #{ vertical: true }), "Ink Pen", #{ brush_size: 1.6, max_pressure: 0.6, color_jitter: 0.1 }), steady);
pens.add(write_in("Lorem ipsum dolor sit amet, consectetur adipiscing elit,", LEFT, y + 60, 30, jittered_ink, PLAIN));
pens.add(write_in("sed do eiusmod tempor incididunt ut labore et dolore.", LEFT, y + 110, 30, jittered_ink, PLAIN));
book.bind("pens", pens);

// A journal's pictures, images/NAME.png or .jpg, are read with
// image(name). Laid over the canvas with new_image_paint, a picture paints
// strokes as a colour or a gradient does, but each stroke (each subpath of
// a path, each pen stroke of a glyph) all in one colour: the picture's
// where the stroke is halfway along. Dense small text in it draws the
// picture. Text in it keeps clear of the picture's parts in the colours it
// avoids, as of what it's told to avoid: here, the sun.
let pens = sheet("pens");
pens.name = "image_paint";
pens.add(subhead("image paint", TOP));
let sky = image("sunset");
pens.add(caption(`image("${sky.name}"): the showcase's images/sunset.png, ${sky.width} by ${sky.height} pixels (image.width, image.height)`, TOP + 50));
pens.add(caption("new_image_paint(image, #{ at, width }): laid over the page, each stroke the picture's colour halfway along it;", TOP + 85));
pens.add(caption("#{ avoid: \"#ffe9a0\", avoid_tolerance: 0.12 }: text in it (a text box given its style) keeps clear of the sun's colour", TOP + 120));
let picture = new_image_paint(sky, #{ at: vec2(LEFT, TOP + 165), width: RIGHT - LEFT, avoid: "#ffe9a0", avoid_tolerance: 0.12 });
let lorem = "";
for i in 0..24 { lorem += LOREM; }
let picture_pen = new_style(new_brush_style(picture, "Ink Pen", #{ brush_size: 1.5, min_pressure: 0.5, max_pressure: 0.9 }), steady);
let block = new_textbox(#{ center: vec2((LEFT + RIGHT) / 2, TOP + 165 + (RIGHT - LEFT) / 3), width: RIGHT - LEFT, height: (RIGHT - LEFT) * 2 / 3, type: #{ glyph_scale: 24 }, style: picture_pen });
pens.add(block.fill(PLAIN.glyphs(lorem)).placed, picture_pen);
// An avoidance tree takes image paint too: what it avoids, with a margin.
assert(new_avoidance_tree().add(picture, #{ margin: 4 }).blocks(vec2(LEFT + (RIGHT - LEFT) * 0.64, TOP + 165 + (RIGHT - LEFT) * 2 / 3 * 0.5)), "the sun is avoided");
let y = TOP + 165 + (RIGHT - LEFT) * 2 / 3 + 40;
pens.add(caption("#{ at, width, height }: stretched over the words (give one of width and height and the other keeps its shape);", y));
pens.add(caption("a colour option takes it too: text_style(\"plain_hand\", #{ color: paint })", y + 35));
let stretched = new_image_paint(sky, #{ at: vec2(LEFT, y + 60), width: RIGHT - LEFT, height: 230 });
pens.add(write_in("DOLOR SIT AMET", LEFT, y + 140, 110, new_style(new_brush_style(stretched, "Calligraphy", #{ brush_size: 6, min_pressure: 0.6, max_pressure: 1.0, pressure_profile: "constant" }), steady), LOCHE));
pens.add(write_line("Lorem ipsum dolor sit amet, consectetur adipiscing elit, sed do eiusmod.", vec2(LEFT, y + 250), text_style("plain_hand", #{ color: stretched, size: 30 })));
book.bind("pens", pens);

// ---- glyphsets ----
//
// Glyphsets come from glyphsets/ (a file for each, the library's and a
// journal's own), each with its glyphs, the gap between them, the width of
// a space, and a glyphset to fall back to.

let alphabet = "abcdefghijklmnopqrstuvwxyz";
let lorem = "lorem ipsum dolor sit amet, consectetur";
// The brush the digit sets' symbols were drawn with.
let tapering = new_style(new_brush_style(INK, "Calligraphy", #{ brush_size: 3.0, min_pressure: 0.5, max_pressure: 1.0, pressure_profile: "taper" }), steady);
let samples = [
	#{ label: "glyphset(\"plain\"): made to read easily", glyphs: PLAIN, lines: [alphabet.to_upper(), alphabet, "0123456789 . , ; : ! ? ' \" - — _ ~ ( ) [ ] { } / \\ # + = * < > % &", "Lorem ipsum dolor sit amet, consectetur."] },
	#{ label: "glyphset(\"copper\"): falling back to loche_upper for what it lacks", glyphs: glyphset("copper"), lines: [alphabet.to_upper(), alphabet, "Lorem Ipsum Dolor Sit Amet", "variants at random: aaaa eeee ssss"] },
	#{ label: "glyphset(\"loche_upper\"): capitals, lowercase text set in them", glyphs: LOCHE, lines: [alphabet, lorem + ".", "punctuation . , ; : ' \" ? - —"] },
	#{ label: "glyphset(\"loche_lower\"): falling back to loche_upper for capitals and stops", glyphs: glyphset("loche_lower"), lines: [alphabet, "Lorem ipsum dolor sit amet, consectetur."] },
	#{ label: "glyphset(\"nivelia\"): traced from her letter, falling back to loche_upper for the capitals she never wrote", glyphs: glyphset("nivelia"), size: 46, lines: [alphabet, alphabet.to_upper(), "Lorem ipsum dolor sit amet, consectetur.", "A iq ixoias rx jrg, ibs A srb'z Kibz zr nc."] },
	#{ label: "glyphset(\"ayan\"): a cursive traced from the US Declaration typeface, here with pressure_profile: \"pointed\"", glyphs: glyphset("ayan"), size: 45, style: new_style(new_brush_style(INK, "Ink Pen", #{ brush_size: 1.1, min_pressure: 0.45, max_pressure: 0.9, pressure_profile: "pointed" }), new_handwriting_style()), lines: [alphabet, "ABCDEFGHIJKLM", "NOPQRSTUVWXYZ", "Lorem ipsum dolor sit amet, consectetur."] },
	#{ label: "glyphset(\"lang\")", glyphs: glyphset("lang"), lines: [alphabet.to_upper(), alphabet, "Lorem ipsum dolor sit amet."] },
	#{ label: "glyphset(\"eldritch\")", glyphs: glyphset("eldritch"), lines: [alphabet, "lorem ipsum dolor sit amet"] },
	#{ label: "glyphset(\"sharp_lower\")", glyphs: glyphset("sharp_lower"), lines: [alphabet, "lorem ipsum dolor sit amet"] },
	#{ label: "ternary_glyphset(\"balanced_ternary\", #{ glyph_outline_gap: 0.2 }): letters to the ternary digits", glyphs: ternary_glyphset("balanced_ternary", #{ glyph_outline_gap: 0.2 }), lines: ["abcdefghijklm", "nopqrstuvwxyz", "lorem ipsum dolor"] },
	#{ label: "glyphset(\"thirteen_black_priests\"): base 13 digits, 0 to 8, A, E, f and s, in a tapering brush", glyphs: glyphset("thirteen_black_priests"), size: 60, style: tapering, lines: ["0 1 2 3 4 5 6 7 8 A E f s", "10 11 12 13 14 15 16"] },
	#{ label: "glyphset(\"the_four_divine\"): base 4 digits, a, i, l and v, in the same brush", glyphs: glyphset("the_four_divine"), size: 80, style: tapering, lines: ["a i l v", "ia ii il iv", "la li ll lv"] },
];
let sets = sheet("glyphsets");
let y = TOP;
for f in samples {
	// Glyphsets with a small x-height are written larger, so the pen
	// doesn't fill them in.
	let size = if "size" in f { f.size } else { 36 };
	let leading = 54 * size / 36;
	let height = 50 + f.lines.len() * leading + 30;
	if y + height > BOTTOM {
		book.bind("glyphsets", sets);
		sets = sheet("glyphsets");
		y = TOP;
	}
	sets.add(caption(f.label, y));
	y += 50 + (leading - 54) / 2;
	for line in f.lines {
		sets.add(write_in(line, LEFT, y, size, if "style" in f { f.style } else { SAMPLE }, f.glyphs));
		y += leading;
	}
	y += 30;
}

// Joined cursive: a glyphset whose file gives joins writes each word in
// one stroke, a variant entered high after a letter left high ("o", "b").
if y + 560 > BOTTOM {
	book.bind("glyphsets", sets);
	sets = sheet("glyphsets");
	y = TOP;
}
let pointed = new_style(new_brush_style(INK, "Ink Pen", #{ brush_size: 1.1, min_pressure: 0.45, max_pressure: 0.9, pressure_profile: "pointed" }), new_handwriting_style());
let cursive = glyphset("ayan");
assert(cursive.joined && !glyphset("ayan", #{ joined: false }).joined, "ayan joins up");
for row in [
	["glyphset(\"ayan\"): joined up, as its file's joins say; \"or\" and \"ob\" entered high", cursive],
	["glyphset(\"ayan\", #{ joined: false }), or a type's joined: false: each glyph on its own", glyphset("ayan", #{ joined: false })],
] {
	sets.add(caption(row[0], y));
	sets.add(write_in("Lorem ipsum dolor, border robe.", LEFT, y + 110, 45, pointed, row[1]));
	y += 190;
}
sets.add(caption("canvas.add(textbox.fill(glyphset(\"ayan\").glyphs(text)).placed, style): placed glyphs join too", y));
let joined_box = new_textbox(#{ center: vec2((LEFT + RIGHT) / 2, y + 120), width: RIGHT - LEFT, height: 140, type: #{ glyph_scale: 45 } });
sets.add(joined_box.fill(cursive.glyphs("minimum lorem cursive")).placed, pointed);
y += 210;

// A glyphset's settings, from its file unless changed: the gap between
// glyphs' outlines and the width of a space (both in glyph scales), and
// the glyphset to fall back to. Changing one changes that copy only.
if y + 520 > BOTTOM {
	book.bind("glyphsets", sets);
	sets = sheet("glyphsets");
	y = TOP;
}
sets.add(subhead("glyphset settings", y));
y += 60;
let loose = glyphset("loche_lower");
loose.glyph_outline_gap = 0.3;
loose.space_width = 1;
let spaced = [
	["glyphset(\"loche_lower\", #{ glyph_outline_gap: 0, space_width: 0.3 })", glyphset("loche_lower", #{ glyph_outline_gap: 0, space_width: 0.3 })],
	[`glyphset("loche_lower"): as its file sets it, gap ${glyphset("loche_lower").glyph_outline_gap}`, glyphset("loche_lower")],
	["g.glyph_outline_gap = 0.3; g.space_width = 1", loose],
];
for row in spaced {
	sets.add(caption(row[0], y));
	sets.add(write_in(lorem, LEFT, y + 46, 36, SAMPLE, row[1]));
	y += 106;
}
let lettered = glyphset("eldritch");
lettered.fallback = "copper";
assert(lettered.fallback.name == "copper" && glyphset("plain").fallback == () && glyphset_names().contains("loche_lower"), "fallbacks and names");
sets.add(caption("g.fallback = \"copper\": eldritch, with capitals and stops from copper", y));
sets.add(write_in("Lorem ipsum. Dolor sit amet.", LEFT, y + 46, 36, SAMPLE, lettered));
y += 130;

// Italics: a glyphset's skew leans every glyph it sets (its fallbacks'
// too), tops forward, in radians. Text is set with each glyph as close to
// the last as their outlines allow, plus the gap, so leaning text doesn't
// open it up, and an A tucks under a V.
if y + 560 > BOTTOM {
	book.bind("glyphsets", sets);
	sets = sheet("glyphsets");
	y = TOP;
}
sets.add(subhead("italics", y));
y += 60;
let backslant = glyphset("loche_lower");
backslant.skew = -0.2;
assert(backslant.skew == -0.2 && glyphset("loche_lower").skew == 0, "a glyphset's skew is its copy's");
let leant = [
	["glyphset(\"plain\", #{ skew: 0.25 })", glyphset("plain", #{ skew: 0.25 }), "Lorem ipsum dolor sit amet, consectetur."],
	["glyphset(\"copper\", #{ skew: 0.3 }): its fallback, loche_upper, leant too", glyphset("copper", #{ skew: 0.3 }), "Lorem Ipsum. Dolor Sit Amet?"],
	["g.skew = -0.2: leant back", backslant, lorem],
];
for row in leant {
	sets.add(caption(row[0], y));
	sets.add(write_in(row[2], LEFT, y + 46, 36, SAMPLE, row[1]));
	y += 106;
}
sets.add(caption("set by outlines, upright and leant: glyphs tuck in as far as their hulls allow", y));
for (f, i) in [PLAIN, glyphset("plain", #{ skew: 0.25 })] {
	sets.add(write_in("AVATAR. To Tea, LT; Yo! don't", LEFT, y + 46 + i * 54, 36, SAMPLE, f));
}
y += 170;
book.bind("glyphsets", sets);

// Type styles: which glyphs text is set in, at what glyph scale, and
// shaped how, over the glyphset's own settings.
let sets = sheet("glyphsets");
sets.add(subhead("type styles", TOP));
let y = TOP + 70;
let types = [
	["new_type_style(glyphset, glyph_scale)", new_type_style(PLAIN, 36)],
	["#{ glyph_tracking: 0.3 }: extra room after each glyph, in glyph scales", new_type_style(PLAIN, 36, #{ glyph_tracking: 0.3 })],
	["#{ glyph_outline_gap: 0.4 }: room between outlines, over the glyphset's", new_type_style(PLAIN, 36, #{ glyph_outline_gap: 0.4 })],
	["#{ space_width: 1.2 }: wide spaces", new_type_style(PLAIN, 36, #{ space_width: 1.2 })],
	["#{ italic: true }: leant as italics; or #{ skew: -0.2 }", new_type_style(PLAIN, 36, #{ italic: true })],
	["#{ glyph_scale_factor: 1.5 }: times the glyph scale", new_type_style(PLAIN, 36, #{ glyph_scale_factor: 1.5 })],
];
for row in types {
	sets.add(caption(row[0], y));
	sets.add(write_line(lorem, vec2(LEFT, y + 50 * row[1].glyph_scale_factor), #{ style: SAMPLE, type: row[1] }));
	y += 70 + 50 * row[1].glyph_scale_factor;
}
let set_after = new_type_style(LOCHE, 30);
set_after.glyph_scale = 44;
set_after.glyph_tracking = 0.1;
assert(set_after.glyph_scale == 44 && set_after.glyphset.name == "loche_upper", "type settings read back");
sets.add(caption("t.glyph_scale = 44, t.glyph_tracking = 0.1, t.glyphset = loche_upper", y));
sets.add(write_line(lorem, vec2(LEFT, y + 60), #{ style: SAMPLE, type: set_after }));
y += 140;

// Glyphs one at a time: placed, scaled and turned by hand.
sets.add(caption("glyphs placed by hand: glyphs(text), glyph(name), and their scale, position, rotation and skew", y));
y += 80;
let word = glyphset("copper").glyphs("turning");
for (g, i) in word {
	if g.is_blank { continue; }
	g.scale = 50;
	g.position = vec2(LEFT + 40 + i * 70, y);
	g.rotation = i * 0.2;
	g.skew = 0.3 - 0.1 * i;
	g.translate_by(vec2(0, 8 * i)).scale_by(1 + 0.05 * i).rotate_by(0.05);
}
sets.add(word, SAMPLE);
let eye = glyphset("symbols").glyph("basic_eye", #{ scale: 80, position: vec2(800, y) });
sets.add(eye, pen(GOLD));
sets.add(eye.copy().path().translate_by(vec2(140, 0)), pen(BLUE));
y += 120;
sets.add(caption("glyph(name, #{ position, scale, rotation, skew }); an array of glyphs moved, scaled and turned as one", y));
y += 80;
let row = [];
for n in -4..=4 {
	row.push(glyphset("balanced_ternary").glyph(n, #{ position: vec2(LEFT + 40 + (n + 4) * 50, y), scale: 40, rotation: n * 0.1 }));
}
sets.add(row, SAMPLE);
let turned = glyphset("copper").glyphs("lorem");
for (g, i) in turned { g.scale = 40; g.position = vec2(i * 34, 0); }
sets.add(turned.scale_by(1.2).rotate_around(vec2(0, 0), -0.15).translate_by(vec2(620, y)), SAMPLE);
book.bind("glyphsets", sets);

// ---- glyphs: every glyph of every glyphset ----
//
// A row (or more) per glyphset, every variant of every glyph.

// Those the appendix draws whole instead, so the pages after these keep
// their numbers.
const APPENDIX_GLYPHSETS = ["whisperlight_basic", "whisperlight", "whisperlight_angular", "whisperlight_extreme"];

let catalogue = sheet("glyphs");
let y = TOP;
for name in glyphset_names() {
	if name.starts_with("debug") || name in APPENDIX_GLYPHSETS { continue; }
	let f = glyphset(name);
	if y + 110 > BOTTOM {
		book.bind("glyphs", catalogue);
		catalogue = sheet("glyphs");
		y = TOP;
	}
	catalogue.add(caption(`glyphset("${name}")`, y));
	y += 60;
	let column = 0;
	for key in f.characters() {
		for g in f.variants(key) {
			if column == 19 {
				column = 0;
				y += 56;
				if y > BOTTOM {
					book.bind("glyphs", catalogue);
					catalogue = sheet("glyphs");
					y = TOP;
				}
			}
			g.scale = 38;
			g.position = vec2(LEFT + 20 + column * 52, y);
			catalogue.add(g, SAMPLE);
			column += 1;
		}
	}
	y += 80;
}
book.bind("glyphs", catalogue);

// ---- art ----

seed(7);
let art = sheet("art");

// Shapes and curves, moved, scaled and turned.
art.add(caption("new_circle, new_rectangle, new_line, new_arc, new_path with quad_to and cubic_to", TOP));
let y = TOP + 120;
art.add(new_circle(vec2(160, y), 50), LINE);
art.add(new_rectangle(vec2(300, y), 100, 80).rotate_around(vec2(300, y), 0.2), LINE);
art.add(new_line(vec2(370, y - 50), vec2(470, y + 50)), LINE);
art.add(new_arc(vec2(550, y), 50, 0, 4.5), LINE);
art.add(
	new_path().move_to(vec2(620, y + 50))
		.quad_to(vec2(670, y - 70), vec2(720, y + 50))
		.cubic_to(vec2(760, y + 110), vec2(660, y + 130), vec2(620, y + 50))
		.close()
		.scale_by(vec2(1, 1)).translate_by(vec2(10, 0)),
	pen(BLUE));

// Hatching fills a closed path's inside with lines: hatch(spacing,
// #{ angle, roughness }), here at a random slant.
art.add(new_circle(vec2(880, y), 50), LINE);
art.add(new_circle(vec2(880, y), 50).hatch(5, #{ angle: random_range(0.0, PI()), roughness: 1 }), CAPTION);
art.add(new_rectangle(vec2(1020, y), 90, 90).hatch(6, #{ angle: random() * PI(), roughness: 0.5 }), pen(GOLD));

// Hatching with options. Each line is a stroke of its own, inside the
// shape: a ring (two circles appended into one path) keeps its hole, and
// lines can cross, bow and stop short of the outline. Fill rules decide
// what's inside where shapes overlap: "holes" (the default) leaves the
// overlap out, "nonzero" merges them, and "evenodd" also leaves out where
// one line crosses itself, like the middle of a star.
y += 160;
art.add(caption("hatch(spacing, #{ angle, roughness, bow, inset, fill_rule }): a ring, angles, and fill rules", y));
y += 150;
let ring = new_circle(vec2(180, y), 80).append(new_circle(vec2(180, y), 40));
art.add(ring, LINE);
art.add(ring.hatch(9.0, #{ angle: [0.6, 2.2], roughness: 1.0 }), CAPTION);
fn discs(x, y) {
	new_circle(vec2(x - 35, y), 60).append(new_circle(vec2(x + 35, y), 60))
}
// A star in one line: five corners, each joined to the second on.
let star = new_polygon(vec2(880, y + 5), 85, 5, #{ step: 2 });
for shape in [
	[discs(410, y), "holes", 0.9, 380],
	[discs(650, y), "nonzero", 0.9, 600],
	[star, "evenodd", -0.4, 840],
] {
	art.add(shape[0], LINE);
	art.add(shape[0].hatch(8.0, #{ angle: shape[2], fill_rule: shape[1], inset: 2.0 }), pen(GOLD));
	art.add(write(shape[1], shape[3], y + 120, 20));
}
y += 200;
let coiled = art::snake(vec2(180, y), vec2(560, y + 120), 700, #{ head_angle: 0, max_width: 50, seed: 5 }).outline;
art.add(coiled, LINE);
art.add(coiled.hatch(7.0, #{ angle: 1.2, bow: 2.5, inset: 2.0 }), pen(GREEN));

// Vectors add, subtract and scale by numbers (whole or decimal), and
// measure: a seven-pointed star from one spoke turned round its hub, and
// an arrow whose head is its direction turned back either way, with a dot
// halfway along. Bounds work for paths as for canvases.
y += 220;
art.add(caption("vecs: + - * /, length, distance, dot, angle, normalized, rotated; path bounds", y));
y += 150;
let hub = vec2(190, y);
let spoke = vec2(0, -85);
let star = new_path().move_to(hub + spoke);
for i in 1..=7 {
	star.line_to(hub + spoke.rotated(i * 6 * PI() / 7));
}
art.add(star, pen(GOLD));
let tail = vec2(380, y + 60);
let tip = vec2(700, y - 70);
let along = (tip - tail).normalized();
let arrow = new_line(tail, tip);
arrow.append(new_line(tip, tip - along.rotated(0.45) * 28));
arrow.append(new_line(tip, tip - along.rotated(-0.45) * 28));
art.add(arrow, LINE);
art.add(new_circle((tail + tip) / 2, 6), CAPTION);
assert((tip - tail).length() == tail.distance(tip) && along.dot(along) > 0.999 && along.angle() < 0.0 && -along != along, "vectors should measure");
let box = arrow.bounds();
art.add(new_rectangle(box.center, box.width + 20, box.height + 20), pen(BLUE));
book.bind("art", art);

let art = sheet("art");
// A maze's corridors.
art.add(caption("new_maze(width, height, #{ seed, strategy }), maze.width, maze.height", TOP));
let maze = new_maze(8, 3, #{ seed: 4 });
assert(maze.width == 15 && maze.height == 5, "a maze's size is its cells'");
art.add(maze.path().scale_by(vec2(30, 30)).translate_by(vec2(LEFT + 20, TOP + 50)), LINE);
// Shapes from their own constructors, and points spaced along a path.
art.add(write("new_polygon, new_star, new_ellipse, new_wave, new_polyline", 600, TOP + 40, 20));
art.add(new_polygon(vec2(640, TOP + 110), 36, 6), LINE);
art.add(new_star(vec2(730, TOP + 110), 40, 16, 5), pen(GOLD));
art.add(new_ellipse(vec2(830, TOP + 110), 45, 22, #{ angle: 0.4 }), LINE);
art.add(new_wave(vec2(890, TOP + 110), vec2(1090, TOP + 110), #{ amplitude: 18, waves: 4 }), pen(BLUE));
art.add(new_polyline([vec2(600, TOP + 210), vec2(650, TOP + 170), vec2(700, TOP + 210), vec2(750, TOP + 170)]), LINE);
art.add(write("path.points_along(12)", 790, TOP + 190, 20));
for at in new_circle(vec2(1060, TOP + 180), 30).points_along(12, #{ start: 0.75 }) {
	art.add(new_line(at.position, at.position + vec2(12, 0).rotated(at.angle - PI() / 2.0)), CAPTION);
}

// Snakes: one with too little slack to loop, one coiled over itself, and
// writing along a snake's spine.
art.add(caption("art::snake(head, tail, length, #{ head_angle, max_width, seed }): outline, spine", TOP + 225));
art.add(art::snake(vec2(160, 590), vec2(180, 960), 480, #{ head_angle: -PI() / 2.0, max_width: 40, seed: 4 }).outline, LINE);
art.add(art::snake(vec2(400, 630), vec2(410, 690), 900, #{ head_angle: -PI() / 2.0, max_width: 36, seed: 7 }).outline, LINE);
let snake = art::snake(vec2(700, 550), vec2(740, 960), 640, #{ head_angle: -PI() / 2.0, max_width: 48, seed: 2 });
art.add(snake.outline, LINE);
art.add(snake.spine.fill_with_text("lorem ipsum dolor sit amet", #{ style: pen(RED), type: new_type_style(PLAIN, 22) }));

// A bramble: canes, leaves and flowers, stroked separately, each part in
// the style named for it.
art.add(caption("art::bramble(base, length, #{ angle, flower_size, seed }), canvas.add(parts, #{ vines, leaves, flowers })", 1010));
// path.subpaths() splits a path at each move, so each piece of the
// flowers can have a style of its own: here, red and blue by turns.
let plant = art::bramble(vec2(600, 1450), 400, #{ flower_size: 80, seed: 4 });
art.add(plant.vines, BRAMBLE.vines);
art.add(plant.leaves, BRAMBLE.leaves);
for (piece, i) in plant.flowers.subpaths() {
	art.add(piece, pen(if i % 2 == 0 { RED } else { BLUE }));
}
art.add(write("plant.flowers.subpaths(), red and blue by turns", 380, 1500, 20));
book.bind("art", art);

// Along a path: a maze grown with brambles, and made a many-headed serpent.
let art = sheet("art");
art.add(caption("art::bramble_along a maze", TOP));
// Scaled to fit half the page, from its bounds.
let maze_lines = new_maze(4, 3, #{ seed: 5 }).path();
maze_lines.scale_by(vec2(780, 780) / maze_lines.bounds().width);
art.add(art::bramble_along(maze_lines.translated(vec2(LEFT + 110, TOP + 90)), 50, #{ seed: 2 }), BRAMBLE);
art.add(caption("art::snake_along the same maze", 860));
art.add(art::snake_along(maze_lines.translated(vec2(LEFT + 110, 940)), 40, #{ seed: 2 }), LINE);
book.bind("art", art);

// Eyes as sketched in a journal: art::eye(center, length, #{ gaze_angle,
// messiness, seed }) gives its parts, #{ lines, accent, wash, rim }, and
// iris_radius, to size the wash's brushes by. Messiness runs from 0 (each
// line once, true) to 1 (gone over and over, overshooting); the gaze angle
// is on the page, in radians.
let art = sheet("art");
art.add(caption("art::eye(center, length, #{ gaze_angle, messiness, seed }): messiness 0, 0.25, 0.5, 0.75, 1", TOP));
for (m, i) in [0.0, 0.25, 0.5, 0.75, 1.0] {
	art.add(inked_eye(art::eye(vec2(LEFT + 95 + i * 205, TOP + 110), 150, #{ gaze_angle: -PI() / 4.0, messiness: m, seed: 3 + i }), BLUE, LINE));
}
art.add(caption("gaze angles: right, down, left, up; the same seed looking each way", TOP + 220));
for (g, i) in [0.0, PI() / 2.0, PI(), -PI() / 2.0] {
	art.add(inked_eye(art::eye(vec2(LEFT + 115 + i * 255, TOP + 330), 200, #{ gaze_angle: g, messiness: 0.4, seed: 11 }), BLUE, LINE));
}
// Options: angle tilts the eye, gaze is how far it looks (0 to 1),
// openness is its height over its length, and flat draws its lids as
// straight lines meeting above and below the middle (as the symbols
// font's eye has). Where the lids cover the iris, it's hidden. The last
// draws only some parts: its lines, and its wash in red.
art.add(caption("#{ angle, gaze, openness, flat }; eye.wash and eye.lines alone", TOP + 440));
art.add(inked_eye(art::eye(vec2(LEFT + 105, TOP + 610), 200, #{ gaze_angle: 0.0, messiness: 0.5, seed: 4, angle: -0.5, gaze: 0.0 }), BLUE, LINE));
art.add(inked_eye(art::eye(vec2(LEFT + 370, TOP + 610), 200, #{ gaze_angle: PI(), messiness: 0.5, seed: 4, gaze: 1.0, openness: 0.22 }), BLUE, LINE));
art.add(inked_eye(art::eye(vec2(LEFT + 635, TOP + 610), 200, #{ gaze_angle: PI() / 4.0, messiness: 0.4, seed: 6, flat: true, openness: 0.45 }), BLUE, LINE));
let red_eye = art::eye(vec2(LEFT + 890, TOP + 610), 200, #{ gaze_angle: 0.3, messiness: 0.6, seed: 4, angle: 1.3, openness: 0.5 });
art.add(red_eye.wash, new_style(new_brush_style(RED, "Smooth Watercolor", #{ brush_size: red_eye.iris_radius * 0.3, min_pressure: 0.2, max_pressure: 0.35, pressure_profile: "taper" }), new_handwriting_style()));
art.add(red_eye.lines, pen(INK));
art.add(write("angle -0.5, gaze 0", LEFT + 10, TOP + 790, 20));
art.add(write("gaze 1, openness 0.22", LEFT + 265, TOP + 790, 20));
art.add(write("flat, openness 0.45", LEFT + 530, TOP + 790, 20));
art.add(write("angle 1.3, lines, wash", LEFT + 790, TOP + 790, 20));
// A crowd of them, overlapping as they come.
art.add(caption("a page of eyes, messy and overlapping", TOP + 850));
seed(5);
for i in 0..10 {
	let at = vec2(LEFT + 110 + (i % 5) * 195 + random_range(-30, 30), TOP + 980 + (i / 5) * 190 + random_range(-30, 30));
	let colour = if i % 4 == 3 { RED } else { BLUE };
	art.add(inked_eye(art::eye(at, random_range(150, 240), #{ gaze_angle: random_range(-PI(), PI()), messiness: random_range(0.5, 1.0), seed: i, angle: random_range(-1.0, 1.0), gaze: random(), flat: i % 3 == 1 }), colour, LINE));
}
book.bind("art", art);

// The moon in a phase: art::moon(center, radius, phase) gives #{ outline,
// terminator, lit, dark }, the sides closed to hatch or fill. The phase
// runs from 0 (new) through 0.25 (first quarter, right half lit), 0.5
// (full) and 0.75 (last quarter) back to new at 1, and wraps.
let art = sheet("art");
art.add(caption("art::moon(center, radius, phase): phase 0 to 1 by 0.125, the dark side hatched", TOP));
for i in 0..9 {
	let phase = i * 0.125;
	let at = vec2(LEFT + 55 + i * 111, TOP + 110);
	let moon = art::moon(at, 45, phase);
	art.add(moon, #{ outline: LINE, terminator: LINE });
	if !moon.dark.is_empty { art.add(moon.dark.hatch(5.0, #{ angle: 0.8, roughness: 0.5 }), LINE); }
	art.add(write(`${phase}`, at.x - 22, TOP + 190, 20));
}
art.add(caption("moon.lit hatched in red, moon.dark cross-hatched; phases wrap: 1.3 is 0.3, -0.3 is 0.7", TOP + 260));
for (phase, i) in [1.3, -0.3] {
	let moon = art::moon(vec2(LEFT + 250 + i * 500, TOP + 480), 160, phase);
	art.add(moon.outline, LINE);
	art.add(moon.terminator, LINE);
	art.add(moon.lit.hatch(9.0, #{ angle: 0.5, roughness: 1.0 }), CAPTION);
	art.add(moon.dark.hatch(6.0, #{ angle: [0.8, 2.4], roughness: 1.0 }), LINE);
	art.add(write(`phase ${phase}`, LEFT + 190 + i * 500, TOP + 680, 22));
}
// A month of them, a day a moon.
art.add(caption("a month: art::moon(at, 34, day / 29.5), the dark side hatched", TOP + 740));
for day in 0..30 {
	let at = vec2(LEFT + 70 + (day % 6) * 172, TOP + 820 + (day / 6) * 100);
	let moon = art::moon(at, 34, day / 29.5);
	art.add(moon.outline, LINE);
	if !moon.dark.is_empty { art.add(moon.dark.hatch(4.0, #{ angle: 0.8, roughness: 0.4 }), LINE); }
	art.add(write(`${day}`, at.x + 48, at.y + 8, 20));
}
book.bind("art", art);

// Cutting paths by a closed shape: erase_inside takes away what the shape
// covers (lines behind a figure), erase_outside what it doesn't. The
// shape's subpaths close as for hatching, with the same fill rules, and
// curves are cut as curves.
let art = sheet("art");
art.add(caption("path.erase_inside(shape): lines behind a disc; path.erase_outside(shape, #{ fill_rule })", TOP));
let rays = new_path();
for i in 0..18 {
	let y = TOP + 80 + i * 22;
	rays.append(wave(LEFT, LEFT + 440, y, 8));
}
let disc = new_circle(vec2(LEFT + 220, TOP + 270), 120);
art.add(rays.erase_inside(disc), LINE);
art.add(disc, CAPTION);
// A star drawn in one line: with evenodd its middle is outside, so the
// waves inside the star keep to its points.
let star = new_polygon(vec2(LEFT + 760, TOP + 270), 190, 5, #{ step: 2 });
let waves = new_path();
for i in 0..18 {
	waves.append(wave(LEFT + 560, LEFT + 960, TOP + 80 + i * 22, 8));
}
art.add(waves.erase_outside(star, #{ fill_rule: "evenodd" }), pen(BLUE));
art.add(star, CAPTION);

// Brambles grow thicker toward an origin, as old wood is: canes thickness
// times as wide there, easing to their usual width reach away.
art.add(caption("art::bramble_along(path, flower_size, #{ seed, origin, thickness, reach }): the origin ringed", TOP + 560));
let maze_lines = new_maze(5, 3, #{ seed: 8 }).path();
maze_lines.scale_by(vec2(900, 900) / maze_lines.bounds().width);
maze_lines.translate_by(vec2(LEFT + 50, TOP + 720));
let origin = maze_lines.bounds().min;
let grown = art::bramble_along(maze_lines, 45, #{ seed: 6, origin: origin, thickness: 10, reach: 1000 });
art.add(grown, BRAMBLE);
art.add(new_circle(origin, 10), CAPTION);
book.bind("art", art);

// Huffman trees as star charts: art::huffman_stars(symbols, output_base,
// center, width, height, options) charts the code the huffman lock would
// make, rewriting the symbols in output_base: its nodes are stars, bigger
// the commoner their symbols, its branches the links. The tree is grown
// from its root at random angles and lengths, then tidied by forces, each
// star with a space and a pull of its own and each link a length of its
// own; links never cross. It gives #{ stars, links } as paths, points and
// edges (as new_edges takes them) and nodes, each star's #{ position,
// radius, weight, depth, code, symbol, text, parent }.
let art = sheet("art");
let pangram = "THE QUICK BROWN FOX JUMPS OVER THE LAZY DOG";
art.add(caption("art::huffman_stars(symbols(27, TEXT), 3, center, width, height, #{ seed }): letters with their codes", TOP));
art.add(caption(`${pangram}, base 27 to base 3; stars hatched, leaves in red`, TOP + 34));
let chart = art::huffman_stars(symbols(27, pangram), 3, vec2(560, TOP + 340), 880, 520, #{ seed: 7 });
art.add(chart.links, LINE);
for node in chart.nodes {
	let style = if node.symbol == () { LINE } else { CAPTION };
	let star = new_circle(node.position, node.radius);
	art.add(star, style);
	art.add(star.hatch(2.5, #{ angle: 0.7 }), style);
	if node.symbol != () {
		let name = if node.text == " " { "SPACE" } else { node.text };
		art.add(write_in(`${name} ${node.code.reduce(|t, d| t + d, "")}`, node.position.x + node.radius + 8, node.position.y, 18, CAPTION, PLAIN));
	}
}
// Its options, a panel each, all from the same pangram in base 2.
let panels = [
	["#{ smoothing: 0, round: true }", #{ smoothing: 0, round: true }],
	["#{ iterations: 0 }: as grown, untidied", #{ iterations: 0 }],
	["#{ variation: 0 }: stars and links alike", #{ variation: 0 }],
	["#{ variation: 1, star_size: 6, gap: 0 }, new_edges(points, edges)", #{ variation: 1, star_size: 6, gap: 0 }],
];
for (panel, i) in panels {
	let x = LEFT + 245 + (i % 2) * 510;
	let y = TOP + 680 + (i / 2) * 330;
	art.add(write_in(panel[0], x - 245, y, 18, CAPTION, PLAIN));
	let options = panel[1];
	options.seed = 4;
	let small = art::huffman_stars(symbols(27, pangram), 2, vec2(x, y + 155), 490, 260, options);
	if i == 3 {
		// The same chart from its points and edges, links meeting at the stars.
		art.add(new_edges(small.points, small.edges), LINE);
		art.add(small.stars, CAPTION);
	} else {
		art.add(small, #{ stars: CAPTION, links: LINE });
	}
}
book.bind("art", art);

// A chart cut into constellations, a page each: art::constellations(chart,
// count, center, width, height, options) cuts its tree into count pieces
// that hold together, neighbours sharing the star they meet at, fits each
// to the box on its own and finds each star a spot for its label clear of
// the links, the stars and the other labels. Each piece is #{ stars (the
// chart's indices), points, pairs (links, into points), labels, scale }.
let art = sheet("art");
art.add(caption("art::constellations(chart, 4, center, width, height, #{ label_width, label_height, label_gap })", TOP));
art.add(caption("the pangram's chart above in four pieces, each fitted to a 470 by 520 box, stars numbered at their labels", TOP + 34));
let sky = art::huffman_stars(symbols(27, "THE QUICK BROWN FOX JUMPS OVER THE LAZY DOG"), 3, vec2(0, 0), 2000, 1400, #{ seed: 7, star_size: 12 });
for (piece, i) in art::constellations(sky, 4, vec2(0, 0), 470, 520, #{ label_width: 24, label_height: 24, label_gap: 6 }) {
	let at = vec2(LEFT + 250 + (i % 2) * 510, TOP + 380 + (i / 2) * 600);
	art.add(new_edges(piece.points, piece.pairs).translate_by(at), LINE);
	for (s, k) in piece.stars {
		art.add(new_circle(piece.points[k] + at, sky.nodes[s].radius), if sky.nodes[s].symbol == () { LINE } else { CAPTION });
		art.add(write_in(`${k}`, piece.labels[k].x + at.x - 6, piece.labels[k].y + at.y, 18, CAPTION, PLAIN));
	}
}
book.bind("art", art);

// #{ split_at: [stars] } splits the constellation holding each star in two
// at it, its branches either side: here the root's, left and right.
let art = sheet("art");
art.add(caption("art::constellations(chart, 4, center, width, height, #{ split_at: [0] }): the root's piece split left and right", TOP));
let split = art::constellations(sky, 4, vec2(0, 0), 470, 520, #{ label_width: 24, label_height: 24, label_gap: 6, split_at: [0] });
art.add(caption(`${split.len()} pieces; those holding the root, star 0, below, the root ringed`, TOP + 34));
let shown = 0;
for piece in split {
	if !piece.stars.contains(0) { continue; }
	let at = vec2(LEFT + 250 + (shown % 2) * 510, TOP + 380 + (shown / 2) * 600);
	art.add(new_edges(piece.points, piece.pairs).translate_by(at), LINE);
	for (s, k) in piece.stars {
		art.add(new_circle(piece.points[k] + at, sky.nodes[s].radius), if sky.nodes[s].symbol == () { LINE } else { CAPTION });
		if s == 0 { art.add(new_circle(piece.points[k] + at, sky.nodes[s].radius + 10), CAPTION); }
	}
	shown += 1;
}
book.bind("art", art);

// ---- generators: scattered points, trees, digits ----

// distribute_points(kind, count, region) scatters count points through a
// region, a closed path, giving vec2s, or with #{ extra } vec3s or vec4s;
// the random kinds draw from seed(). Each panel is the same box and count.
let gen = sheet("generators");
gen.add(caption("distribute_points(kind, 120, region), a box here", TOP));
seed(8);
for (kind, i) in ["uniform_random", "poisson_disk", "jittered_grid", "grid", "halton", "golden"] {
	let x0 = LEFT + (i % 3) * 345;
	let y0 = TOP + 60 + (i / 3) * 320;
	gen.add(new_rectangle(vec2(x0 + 150, y0 + 115), 310, 240), new_style(new_brush_style(RED, "Ink Pen", #{ brush_size: 1, min_pressure: 0.2, max_pressure: 0.4 }), new_handwriting_style()));
	for p in distribute_points(kind, 120, new_rectangle(vec2(x0 + 150, y0 + 115), 290, 220)) {
		gen.add(new_circle(p, 3), LINE);
	}
	gen.add(write(kind, x0, y0 + 265, 22));
}

// vec3 and vec4 work as vec2s do, and drop to fewer coordinates with
// xy() and xyz(); vec3s cross. Here points in a box of depth, drawn
// smaller and fainter the deeper they are, and a vec4's colour.
let y = TOP + 720;
gen.add(caption("vec3(x, y, z), vec4(x, y, z, w), vec3(v2, z), vec4(v3, w); .z, .w, xy(), xyz(), cross", y));
for p in distribute_points("poisson_disk", 140, new_rectangle(vec2(LEFT + 230, y + 190), 460, 280), #{ extra: [[0, 1]] }) {
	gen.add(new_circle(p.xy(), 2 + 6 * (1 - p.z)), if p.z < 0.5 { LINE } else { pen(BLUE) });
}
let up = vec3(1, 0, 0).cross(vec3(0, 1, 0));
let lifted = vec4(vec3(vec2(0.1, 0.2), up.z), 0.5);
assert(up == vec3(0, 0, 1) && lifted.xyz().z == 1.0 && lifted.w == 0.5 && vec4(1, 2, 3, 4).length() == 30.0.sqrt(), "vec3 and vec4 should measure");
for c in distribute_points("halton", 40, new_rectangle(vec2((LEFT + 540 + RIGHT) / 2.0, y + 190), RIGHT - LEFT - 580, 280), #{ extra: [[0, 255], [0.3, 1]] }) {
	let colour = `rgba(${(c.z).to_int()}, 40, ${(255 - c.z).to_int()}, ${c.w})`;
	gen.add(new_circle(c.xy(), 12), pen(colour));
}

book.bind("generators", gen);

// points.spanning_tree(#{ algorithm, metric, root, neighbours }) joins
// every point, giving [parent, child] index pairs from the root out, in
// the order they were added; new_edges(points, pairs) draws them. The
// graph algorithms walk each point's nearest neighbours.
let gen = sheet("generators");
gen.add(caption("points.spanning_tree(#{ algorithm, root: nearest(points, the middle) }), drawn as new_edges(points, pairs)", TOP));
seed(3);
let points = distribute_points("poisson_disk", 110, new_rectangle(vec2(145, 110), 290, 220));
let middle = nearest(points, vec2(145, 110));
for (algorithm, i) in ["prim", "kruskal", "maximum", "shortest_path", "breadth_first", "depth_first", "random"] {
	let at = vec2(LEFT + (i % 3) * 345, TOP + 60 + (i / 3) * 300);
	let edges = points.spanning_tree(#{ algorithm: algorithm, root: middle });
	gen.add(new_edges(points, edges).translate_by(at), if algorithm == "maximum" { new_style(new_brush_style(INK, "Ink Pen", #{ brush_size: 1, min_pressure: 0.1, max_pressure: 0.2 }), new_handwriting_style()) } else { LINE });
	gen.add(new_circle(points[middle] + at, 6), CAPTION);
	gen.add(write(algorithm, at.x, at.y + 250, 22));
}
assert(points.spanning_tree() == points.spanning_tree(#{ algorithm: "prim", metric: "euclidean", root: 0 }), "prim and euclidean from the first point by default");

// The metric decides what's near: shortest paths over each.
let y = TOP + 960;
gen.add(caption("#{ algorithm: \"shortest_path\", metric, neighbours: 8 }, by each metric", y));
for (metric, i) in ["euclidean", "squared_euclidean", "manhattan", "chebyshev"] {
	let at = vec2(LEFT + i * 255, y + 50);
	let small = [];
	for p in points { small.push(p * 0.8); }
	gen.add(new_edges(small, small.spanning_tree(#{ algorithm: "shortest_path", metric: metric, root: middle, neighbours: 8 })).translate_by(at), pen(BLUE));
	gen.add(write(metric, at.x, at.y + 205, 20));
}
book.bind("generators", gen);

// balanced_ternary(n) is n in balanced ternary: digits -1, 0 and 1, most
// significant first, each worth three times the next. It's made from a
// whole number, "+-0" text or an array of digits; .value reads it back,
// .digits() gives the digits and .digits(width) them in chunks of width,
// padded in front; balanced_ternary(n, #{ width }) pads n to width digits. Three digits make a number from -13 to 13, drawn here
// as its glyph in the balanced_ternary font, which was made for them.
let gen = sheet("generators");
let ternary = glyphset("balanced_ternary");
gen.add(caption("balanced_ternary(n), n from -13 to 13, drawn as glyphset(\"balanced_ternary\").glyph(balanced_ternary(n))", TOP));
for n in -13..=13 {
	let x = LEFT + 18 + (n + 13) * 36.5;
	let bt = balanced_ternary(n);
	assert(bt.value == n && balanced_ternary(bt.digits()) == bt && balanced_ternary(`${bt}`) == bt, "balanced ternary should read back");
	gen.add(ternary.glyph(bt, #{ scale: 32, position: vec2(x, TOP + 100) }), SAMPLE);
	gen.add(write(`${n}`, x - 10, TOP + 160, 16));
}
// Longer numbers, three digits to a glyph.
let year = balanced_ternary(2026);
gen.add(caption(`balanced_ternary(2026): ${year}; .digits(3): ${year.digits(3)}, a glyph each`, TOP + 230));
for (chunk, i) in year.digits(3) {
	gen.add(ternary.glyph(balanced_ternary(chunk), #{ scale: 48, position: vec2(LEFT + 40 + i * 60, TOP + 310) }), SAMPLE);
}

// Angles are radians; degrees(d) gives d degrees in radians, and
// radians(r) says a number is radians already.
let y = TOP + 380;
gen.add(caption("degrees(d), radians(r): a ray every degrees(30), and every radians(PI() / 12)", y));
let hub = vec2(LEFT + 160, y + 160);
for i in 0..12 {
	gen.add(new_line(hub, hub + vec2(110, 0).rotated(i * degrees(30))), LINE);
}
let hub = vec2(LEFT + 560, y + 160);
for i in 0..24 {
	gen.add(new_line(hub, hub + vec2(110, 0).rotated(i * radians(PI() / 12))), pen(BLUE));
}
assert((degrees(180) - PI()).abs() < 1e-12, "degrees should be radians");

// Balanced ternary along a path, as the glyphset writes it down its stems:
// a 0 a bar across, a -1 or +1 a stroke bending sharply off to the
// traveller's left or right, marks evenly spaced by where they leave the
// path. fit_text spreads the digits over the whole path; fill_with_text
// sets them size apart, over as many copies of the path as it takes. The
// path is drawn too.
let y = TOP + 700;
let nine = balanced_ternary(2026, #{ width: 9 });
gen.add(caption("fit_text(balanced_ternary(2026, #{ width: 9 }), #{ style }) down a stem; #{ style, width: 32 } along a wave", y));
let stem = new_line(vec2(LEFT + 30, y + 40), vec2(LEFT + 30, y + 280));
gen.add(stem, LINE);
gen.add(stem.fit_text(nine, #{ style: LINE }));
let path = wave(LEFT + 140, RIGHT - 20, y + 160, 70);
gen.add(path, LINE);
gen.add(path.fit_text(nine, #{ style: LINE, width: 32 }));

// Digits spaced closer than the path's length needs, and over copies of
// a path too short for them.
let y = TOP + 1020;
gen.add(caption("fit_text(balanced_ternary(\"+-0+-0+-0\")), and fill_with_text(bt, #{ style, type: #{ glyph_scale: 30 }, width: 14 }) round an arc", y));
let path = wave(LEFT + 20, RIGHT - 380, y + 130, 60);
gen.add(path, LINE);
gen.add(path.fit_text(balanced_ternary("+-0+-0+-0"), #{ style: LINE }));
let arc = new_arc(vec2(RIGHT - 160, y + 150), 110, 3.4, 6.0);
gen.add(arc, LINE);
gen.add(arc.fill_with_text(nine, #{ style: LINE, type: #{ glyph_scale: 30 }, width: 14 })[0]);
book.bind("generators", gen);

// ---- text ----
//
// Every text call takes a style (what it's drawn in, and the hand that
// sets it), a type (glyphs, glyph scale, shape) and a paragraph (how
// lines are built and set), each whole or a map of some settings, and
// its own options. Jitters are in canvas units.

let text = sheet("text");

// A text box, flat (glyph by glyph) with jagged edges.
text.add(caption("new_textbox: flat, #{ paragraph: #{ line_start_jitter } }: jagged edges", TOP));
let flat = new_textbox(#{ center: vec2(340, TOP + 190), width: 460, height: 300, type: #{ glyph_scale: 22 }, paragraph: #{ line_start_jitter: 13 } });
text.add(flat.fill(PLAIN.glyphs(LOREM)).placed, TEXT);

// Words kept whole, spaced out, spread over as many boxes as it takes.
text.add(caption("layout: \"words\", glyph_tracking, place_all", TOP).translate_by(vec2(540, 0)));
let boxes = new_textbox(#{ center: vec2(0, 0), width: 210, height: 300, type: #{ glyph_scale: 20, glyph_tracking: 0.05 }, paragraph: #{ layout: "words" } });
for (block, i) in boxes.place_all(PLAIN.glyphs(LOREM)) {
	text.add(block.translate_by(vec2(760 + i * 230, TOP + 190)), TEXT);
}

// Text kept clear of a drawing: of its lines, or (add_hull) of everything
// inside its outline.
text.add(caption("avoid a drawing: its lines, or tree.add_hull(drawing, #{ margin }); paragraph clearance", 600));
let plant = art::bramble(vec2(330, 1060), 380, #{ angle: -PI() / 2.0, flower_size: 60, seed: 9 });
let drawing = new_canvas().add(plant, BRAMBLE);
let b = drawing.bounds();
let words = new_paragraph_style(#{ layout: "words" });
let lines_box = new_textbox(#{ center: b.center, width: 460, height: b.height + 40, type: #{ glyph_scale: 16 }, paragraph: words, avoid: drawing });
text.add(drawing.copy());
text.add(lines_box.fill(PLAIN.glyphs(LOREM + LOREM)).placed, TEXT);
let hull_tree = new_avoidance_tree().add_hull(drawing, #{ margin: 8 });
assert(!hull_tree.is_empty && hull_tree.blocks(b.center), "the hull should cover the drawing's middle");
let shifted = drawing.translated(vec2(520, 0));
text.add(shifted);
let hull_box = new_textbox(#{ center: b.center + vec2(520, 0), width: 460, height: b.height + 40, type: #{ glyph_scale: 16 }, paragraph: words, avoid: new_avoidance_tree().add_hull(shifted, #{ margin: 8 }) });
text.add(hull_box.fill(PLAIN.glyphs(LOREM + LOREM)).placed, TEXT);
book.bind("text", text);

let text = sheet("text");
// Text along paths: as many copies of a circle as it takes, fitted to an
// arc, and along a spiral that keeps out of a ring and off a line, words
// whole.
text.add(caption("fill_with_text round a circle, as many times as it takes", TOP));
let ring_text = new_circle(vec2(170, TOP + 130), 60).fill_with_text(LOREM, #{ style: pen(GOLD), type: new_type_style(PLAIN, 16) });
for (part, i) in ring_text {
	text.add(part.translate_by(vec2((i % 6) * 150, (i / 6) * 150)));
}
text.add(caption("fit_text: as large as fits the arc", 560));
text.add(new_arc(vec2(320, 760), 170, 3.4, 6.0).fit_text("lorem ipsum", #{ style: pen(BLUE), type: #{ glyphset: PLAIN } }));
text.add(caption("along a spiral, avoiding a ring and a line", 560).translate_by(vec2(540, 0)));
let centre = vec2(840, 780);
let turns = [centre];
for i in 1..360 {
	let a = i * 0.05;
	turns.push(centre + vec2(15 + a * 9, 0).rotated(a));
}
let spiral = new_polyline(turns);
let keep_out = new_avoidance_tree();
keep_out.add_region(new_circle(centre + vec2(50, -40), 45));
keep_out.add(new_line(centre + vec2(-120, -150), centre + vec2(140, 150)), #{ margin: 4 });
text.add(new_circle(centre + vec2(50, -40), 45), CAPTION);
text.add(new_line(centre + vec2(-120, -150), centre + vec2(140, 150)), CAPTION);
text.add(spiral.fill_with_text(LOREM, #{ style: pen(GREEN), type: new_type_style(PLAIN, 14), paragraph: words, avoid: keep_out })[0]);

// Notes scattered over a drawing, clear of it, of a line across it and of
// each other, words kept whole, each glyph turned and scaled a little by
// the hand before the notes are placed.
text.add(caption("scatter_notes(notes, width_range, height_range, settings), clear of a drawing, a line and each other", 1030));
let board = new_canvas();
board.add(new_rectangle(vec2(600, 1250), 1000, 360), CAPTION);
board.add(art::snake(vec2(400, 1150), vec2(720, 1330), 900, #{ head_angle: 0, max_width: 40, seed: 3 }).outline, LINE);
text.add(board);
let askew = pen(GOLD);
askew.glyph_rotation_jitter = PI() / 16.0;
askew.glyph_scale_jitter = 0.15;
text.add(board.scatter_notes(["lorem ipsum", "dolor sit amet", "consectetur adipiscing", "sed do eiusmod", "tempor incididunt"], [240, 340], [25, 35], #{
	style: askew, type: new_type_style(PLAIN, 20), paragraph: #{ clearance: 24, layout: "words", line_start_jitter: 2 },
	avoid: new_line(vec2(100, 1250), vec2(1100, 1250)), max_attempts: 100,
}));
book.bind("text", text);

// Text in a spiral: art::spiral_text(text, center, radius, settings)
// writes out from the middle, clockwise, as large as all of it fits in the
// circle. Glyphs keep one size until they'd come nearer the circle than
// the paragraph's clearance; then each fills the room left between the
// circle and the turn inside it, shrinking as that narrows, until it'd be
// smaller than minimum_scale (default a third) of the rest. Turns are the
// paragraph's line height apart, in the glyphs' own height.
let text = sheet("text");
let spiral_text = LOREM.sub_string(0, 200);
text.add(caption("art::spiral_text(text, center, radius, settings): out from the middle, as large as fits the circle", TOP));
for (minimum, i) in [1.0 / 3.0, 0.1, 1.0] {
	let at = vec2(LEFT + 170 + i * 330, TOP + 230);
	text.add(new_circle(at, 160), CAPTION);
	text.add(art::spiral_text(spiral_text, at, 160, #{ style: TEXT, type: #{ glyphset: PLAIN }, minimum_scale: minimum }));
}
text.add(write("default: the last turn shrinks to a third", LEFT, TOP + 430, 18));
text.add(write("#{ minimum_scale: 0.1 }", LEFT + 380, TOP + 430, 18));
text.add(write("#{ minimum_scale: 1 }: one size", LEFT + 680, TOP + 430, 18));
text.add(caption("#{ inner, paragraph: #{ line_height, clearance } }; a glyph_scale caps the size", TOP + 520));
let at = vec2(LEFT + 170, TOP + 750);
text.add(new_circle(at, 160), CAPTION);
text.add(art::spiral_text(spiral_text, at, 160, #{ style: pen(RED), type: #{ glyphset: PLAIN }, inner: 50, paragraph: #{ line_height: 1.5 } }));
let at = vec2(LEFT + 500, TOP + 750);
text.add(new_circle(at, 160), CAPTION);
text.add(art::spiral_text(spiral_text, at, 160, #{ style: TEXT, type: #{ glyphset: PLAIN }, paragraph: #{ clearance: 20 } }));
let at = vec2(LEFT + 830, TOP + 750);
text.add(new_circle(at, 160), CAPTION);
text.add(art::spiral_text("lorem ipsum dolor sit amet", at, 160, #{ style: TEXT, type: #{ glyphset: PLAIN, glyph_scale: 34 } }));
text.add(write("#{ inner: 50, paragraph: #{ line_height: 1.5 } }", LEFT, TOP + 950, 18));
text.add(write("#{ paragraph: #{ clearance: 20 } }", LEFT + 380, TOP + 950, 18));
text.add(write("type: #{ glyph_scale: 34 }", LEFT + 700, TOP + 950, 18));
book.bind("text", text);

// Words round a drawing: whole, moved past it (the default), broken
// round it with split_words, and with split_padding to keep the pieces
// further off. split_words: n is the shortest piece allowed.
let text = sheet("text");
text.add(subhead("splitting words", TOP));
text.add(caption("paragraph #{ layout: \"words\" }, avoid; then split_words: true; then split_padding: 0.6", TOP + 50));
fn seal(c) {
	new_canvas()
		.add(new_circle(c, 78), global::CAPTION)
		.add(new_polygon(c, 70, 5, #{ step: 2 }), global::CAPTION)
}
for (options, i) in [#{}, #{ split_words: true }, #{ split_words: true, split_padding: 0.6 }] {
	let c = vec2(LEFT + 160 + i * 340, TOP + 330);
	let drawing = seal(c + vec2(-50, -60));
	text.add(drawing);
	let paragraph = #{ layout: "words", clearance: 4 } + options;
	let box = #{ center: c, width: 320, height: 420, type: #{ glyph_scale: 17 }, paragraph: paragraph, avoid: drawing };
	text.add(new_textbox(box).fill(PLAIN.glyphs(LOREM + LOREM)).placed, TEXT);
}
// Along a path too, and in layouts (a role's split_words and
// split_padding: see the inline layout).
let y = TOP + 680;
text.add(caption("fill_with_text along a line past three circles: whole words, then split_words: 2", y));
for (paragraph, i) in [#{ layout: "words" }, #{ layout: "words", split_words: 2 }] {
	let line_y = y + 80 + i * 110;
	let rings = new_avoidance_tree();
	for k in 0..3 {
		let at = vec2(LEFT + 210 + k * 300, line_y);
		text.add(new_circle(at, 30), CAPTION);
		rings.add_region(new_circle(at, 30), #{ margin: 6 });
	}
	text.add(new_line(vec2(LEFT, line_y), vec2(RIGHT, line_y)).fill_with_text(LOREM, #{ style: TEXT, type: new_type_style(PLAIN, 22), paragraph: paragraph, avoid: rings })[0]);
}
// Glyphs held at an angle, rather than turned to the path: set along it,
// as close as their outlines at that angle allow.
y += 340;
text.add(caption("along a curve, turned to it; then paragraph #{ angle: 0 }, upright; then #{ angle: 0.3 }", y));
for (angle, i) in [(), 0, 0.3] {
	let x = LEFT + i * 340;
	let path = new_path().move_to(vec2(x, y + 120)).cubic_to(vec2(x + 110, y + 40), vec2(x + 210, y + 200), vec2(x + 320, y + 120));
	text.add(path, CAPTION);
	let paragraph = if angle == () { #{} } else { #{ angle: angle } };
	text.add(path.fill_with_text("lorem ipsum dolor sit", #{ style: TEXT, type: new_type_style(PLAIN, 28), paragraph: paragraph })[0]);
}
book.bind("text", text);

// Words cut where a line ends, the rest going on the next, with
// break_words; break_words: n is the shortest piece allowed. Otherwise
// words are kept whole, and only one longer than a line is broken.
let text = sheet("text");
text.add(subhead("breaking words", TOP));
let words_body = #{ style: TEXT, type: new_type_style(PLAIN, 22) };
text.add(caption("paragraph #{ layout: \"words\" }: whole words; then break_words: true; then break_words: 4", TOP + 50));
for (options, i) in [#{}, #{ break_words: true }, #{ break_words: 4 }] {
	let c = vec2(LEFT + 160 + i * 340, TOP + 340);
	let box = new_rectangle(c, 300, 460);
	text.add(box, CAPTION);
	text.add(write_inside_path(LOREM + LOREM, box, words_body + #{ paragraph: #{ layout: "words" } + options }).canvas);
}
let y = TOP + 640;
text.add(caption("write_inside_path, whole words, then broken: a circle, and a star", y));
y += 190;
for (shape, i) in [new_circle(vec2(LEFT + 120, y), 120), new_circle(vec2(LEFT + 380, y), 120), new_star(vec2(LEFT + 640, y), 130, 70, 6), new_star(vec2(LEFT + 900, y), 130, 70, 6)] {
	text.add(shape, CAPTION);
	let settings = #{ style: TEXT, type: new_type_style(PLAIN, 20), paragraph: #{ layout: "words", break_words: i % 2 == 1 } };
	text.add(write_inside_path(LOREM, shape, settings).canvas);
}
y += 200;
text.add(caption("in layouts too: a role's or a slot's paragraph #{ break_words } (see the inline layout's second column)", y));
// Text boxes space lines by their ink unless the paragraph sets a
// line_height: then lines are that far apart, or further for taller ink.
y += 40;
text.add(caption("write_inside_path, paragraph #{ line_height }: unset, lines spaced by their ink; then 1.8", y));
for (paragraph, i) in [#{ layout: "words" }, #{ layout: "words", line_height: 1.8 }] {
	let box = new_rectangle(vec2(LEFT + 245 + i * 510, y + 105), 490, 150);
	text.add(box, CAPTION);
	text.add(write_inside_path(LOREM, box, words_body + #{ paragraph: paragraph }).canvas);
}
book.bind("text", text);

// Text boxes of any closed shape: #{ shape: path } in place of center,
// width and height. Each subpath is an outline, closed back to its start,
// and one inside another is a hole. The paragraph's angle turns the lines
// (radians; lines follow on to their right). A rectangle at angle 0 is a
// plain box.
let text = sheet("text");
text.add(subhead("shaped text boxes", TOP));
text.add(caption("new_textbox #{ shape }: a circle; a ring (a circle in a circle); a star, new_star(center, outer, inner, points)", TOP + 50));
let y = TOP + 250;
let shapes = [
	new_circle(vec2(LEFT + 150, y), 150),
	new_circle(vec2(LEFT + 500, y), 150).append(new_circle(vec2(LEFT + 500, y), 60)),
	new_star(vec2(LEFT + 850, y + 10), 170, 80, 5),
];
for shape in shapes {
	text.add(shape, CAPTION);
	text.add(new_textbox(#{ shape: shape, type: #{ glyph_scale: 16 } }).fill(PLAIN.glyphs(LOREM + LOREM)).placed, TEXT);
}
text.add(caption("paragraph #{ angle }: 0.4 in a square; -PI() / 4 in a circle; PI() / 2, lines down the page", TOP + 470));
let y = TOP + 680;
for (options, i) in [
	#{ shape: new_rectangle(vec2(LEFT + 150, y), 280, 280), paragraph: #{ angle: 0.4 } },
	#{ shape: new_circle(vec2(LEFT + 500, y), 150), paragraph: #{ angle: -PI() / 4.0, layout: "words" } },
	#{ shape: new_rectangle(vec2(LEFT + 850, y), 280, 280), paragraph: #{ angle: PI() / 2.0, line_start_jitter: 13 } },
] {
	text.add(options.shape, CAPTION);
	options.type = #{ glyph_scale: 16 };
	text.add(new_textbox(options).fill(PLAIN.glyphs(LOREM + LOREM + LOREM)).placed, TEXT);
}
// An oval round a flat-lidded eye, words kept whole and clear of it.
text.add(caption("an oval, words at an angle of 0.15, avoiding an eye", TOP + 900));
let centre = vec2(W / 2.0, TOP + 1100);
let oval = new_ellipse(centre, 480, 170);
let eye = inked_eye(art::eye(centre, 260, #{ gaze_angle: 0.0, messiness: 0.3, seed: 2, flat: true, openness: 0.4, gaze: 0.0 }), BLUE, LINE);
text.add(eye);
text.add(oval, CAPTION);
text.add(new_textbox(#{ shape: oval, type: #{ glyph_scale: 18 }, paragraph: #{ angle: 0.15, layout: "words", clearance: 10 }, avoid: eye }).fill(PLAIN.glyphs(LOREM + LOREM + LOREM)).placed, TEXT);
book.bind("text", text);

// Lines aligned in a text box: set from their start, then moved along as
// far as their glyphs' ink still fits the shape (all the way, or half way),
// or spread to meet both ends, all but the text's last line.
let text = sheet("text");
text.add(subhead("paragraph styles", TOP));
text.add(caption("new_paragraph_style(#{ align }): left, center, right and justify, in circles", TOP + 50));
let y = TOP + 270;
for (align, i) in ["left", "center", "right", "justify"] {
	let at = vec2(LEFT + 125 + i * 255, y);
	let circle = new_circle(at, 115);
	let paragraph = new_paragraph_style(#{ layout: "words", align: align });
	assert(paragraph.align == align && paragraph.layout == "words", "paragraph settings read back");
	text.add(circle, CAPTION);
	text.add(new_textbox(#{ shape: circle, type: #{ glyph_scale: 26 }, paragraph: paragraph }).fill(PLAIN.glyphs(LOREM)).placed, TEXT);
	text.add(write_in(align, at.x - 40, y + 140, 22, CAPTION, PLAIN));
}
text.add(caption("justify, words kept whole, a ring; flat, a star: ink meets the edges", TOP + 520));
let y = TOP + 760;
let ring = new_circle(vec2(LEFT + 250, y), 200).append(new_circle(vec2(LEFT + 250, y), 80));
text.add(ring, CAPTION);
text.add(new_textbox(#{ shape: ring, type: #{ glyph_scale: 18 }, paragraph: #{ layout: "words", align: "justify" } }).fill(PLAIN.glyphs(LOREM + LOREM)).placed, TEXT);
let star = new_star(vec2(LEFT + 750, y), 210, 100, 6);
text.add(star, CAPTION);
text.add(new_textbox(#{ shape: star, type: #{ glyph_scale: 16 }, paragraph: #{ align: "justify" } }).fill(PLAIN.glyphs(LOREM + LOREM)).placed, TEXT);
text.add(caption("#{ valign }: top, center and bottom, centred lines", TOP + 1000));
let y = TOP + 1140;
for (valign, i) in ["top", "center", "bottom"] {
	let circle = new_circle(vec2(LEFT + 150 + i * 350, y), 110);
	let centred = new_paragraph_style(#{ layout: "words", align: "center" });
	centred.valign = valign;
	text.add(circle, CAPTION);
	text.add(new_textbox(#{ shape: circle, type: #{ glyph_scale: 26 }, paragraph: centred }).fill(PLAIN.glyphs("Lorem ipsum dolor sit amet, consectetur adipiscing elit.")).placed, TEXT);
}
book.bind("text", text);

// Text written as a hand writes it: a line from a point, and a block
// wrapped to a width, line after line, giving where the next text goes.
// The style's hand sets each glyph a little off true, in every text call
// and every role alike.
let text = sheet("text");
text.add(subhead("writing by hand", TOP));
text.add(caption("write_line(text, at, #{ style, type, paragraph })", TOP + 50));
let BODY = #{ style: TEXT, type: new_type_style(PLAIN, 26), paragraph: new_paragraph_style(#{ line_height: 1.4 }) };
text.add(write_line("Lorem ipsum dolor sit amet, consectetur adipiscing elit.", vec2(LEFT, TOP + 110), BODY));
text.add(caption("write_block(text, at, width, settings): #{ canvas, bottom }; line_height, line_start_jitter, line_gap_jitter (right)", TOP + 170));
let ragged = BODY;
ragged.paragraph.line_start_jitter = 10;
let block = write_block(LOREM, vec2(LEFT, TOP + 230), 460, ragged);
text.add(block.canvas);
text.add(new_line(vec2(LEFT, block.bottom), vec2(LEFT + 460, block.bottom)), CAPTION);
text.add(write("bottom", LEFT + 470, block.bottom, 20));
let narrow = write_block(LOREM, vec2(LEFT + 560, TOP + 230), 440, #{ style: pen(RED), type: new_type_style(LOCHE, 22), paragraph: #{ line_height: 1.4, layout: "flat", line_gap_jitter: 5.5 } });
text.add(narrow.canvas);
let y = block.bottom.max(narrow.bottom) + 60;
text.add(caption("the hand's #{ glyph_position_jitter, glyph_rotation_jitter, glyph_scale_jitter }: each glyph a little off true", y));
y += 60;
for (hand, i) in [#{}, #{ glyph_position_jitter: 2.4, glyph_rotation_jitter: 0.08, glyph_scale_jitter: 0.08 }, #{ glyph_position_jitter: [0.8, 6], glyph_rotation_jitter: 0.25 }] {
	let style = new_style(new_brush_style(INK, "Ink Pen", #{ brush_size: 1.6, min_pressure: 0.4, max_pressure: 0.8 }), new_handwriting_style(hand));
	text.add(write_line("lorem ipsum dolor sit amet", vec2(LEFT, y + i * 70), #{ style: style, type: new_type_style(LOCHE, 40) }));
}
y += 230;
text.add(caption("in a text box, along a path, and in scattered notes alike", y));
let jostled = TEXT;
jostled.glyph_position_jitter = 0.7;
jostled.glyph_rotation_jitter = 0.06;
jostled.glyph_scale_jitter = 0.05;
text.add(new_textbox(#{ center: vec2(LEFT + 230, y + 170), width: 460, height: 260, type: #{ glyph_scale: 22 }, paragraph: #{ layout: "words" }, style: jostled }).fill(PLAIN.glyphs(LOREM)).placed, TEXT);
text.add(new_arc(vec2(820, y + 300), 200, 3.6, 5.8).fit_text("lorem ipsum dolor", BODY + #{ style: jostled }));
book.bind("text", text);

// Lines written by hand wander: write_line and write_block bend the line
// they write along by up to the hand's baseline_wander.
let text = sheet("text");
text.add(subhead("wandering lines", TOP));
text.add(caption("the hand's #{ baseline_wander }: the line wanders from straight, by 0, 6 and 12", TOP + 50));
for (wander, i) in [0.0, 6.0, 12.0] {
	let style = TEXT;
	style.baseline_wander = wander;
	text.add(write_line("lorem ipsum dolor sit amet", vec2(LEFT, TOP + 120 + i * 70), #{ style: style, type: new_type_style(LOCHE, 40) }));
}
let y = TOP + 360;
text.add(caption("write_block: each line its own way, by 5; by 5.5 with line_start_jitter (right)", y));
let wavy = TEXT;
wavy.baseline_wander = 5;
let wandering = write_block(LOREM, vec2(LEFT, y + 60), 460, BODY + #{ style: wavy });
text.add(wandering.canvas);
let loose_hand = pen(RED);
loose_hand.baseline_wander = 5.5;
let loose = write_block(LOREM, vec2(LEFT + 560, y + 60), 440, #{ style: loose_hand, type: new_type_style(LOCHE, 22), paragraph: #{ line_height: 1.4, layout: "flat", line_start_jitter: 9 } });
text.add(loose.canvas);
book.bind("text", text);

// Text written inside any closed path, giving back what didn't fit, so it
// can go on into the next; or, with the paragraph's fit, shrunk until it
// all fits.
let text = sheet("text");
text.add(subhead("writing inside paths", TOP));
text.add(caption("write_inside_path(text, path, settings): #{ canvas, rest }; a star, and its rest in a ring", TOP + 50));
let y = TOP + 330;
let star = new_star(vec2(LEFT + 230, y), 240, 120, 5);
let ring = new_circle(vec2(LEFT + 720, y), 230).append(new_circle(vec2(LEFT + 720, y), 80));
text.add(star, CAPTION);
text.add(ring, CAPTION);
let inside = write_inside_path(LOREM + LOREM, star, BODY + #{ paragraph: #{ layout: "words" } });
text.add(inside.canvas);
text.add(write_inside_path(inside.rest, ring, BODY + #{ paragraph: #{ layout: "words", align: "justify" } }).canvas);
y += 320;
text.add(caption("paragraph #{ fit: true }: as big as all of it fits, up to the glyph scale; at 60 in each", y));
y += 230;
let shapes = [new_ellipse(vec2(LEFT + 160, y), 160, 110), new_polygon(vec2(LEFT + 500, y), 170, 6), new_circle(vec2(LEFT + 840, y), 150)];
for (shape, i) in shapes {
	text.add(shape, CAPTION);
	let fitted = #{ style: TEXT, type: new_type_style(PLAIN, 60), paragraph: #{ layout: "words", align: "center", valign: "center", fit: true } };
	text.add(write_inside_path(["lorem ipsum", "lorem ipsum dolor sit amet", LOREM][i], shape, fitted).canvas);
}
y += 220;
text.add(caption("path.area(): how much a path encloses, holes taken away; the ring's is " + ring.area().to_int(), y));
book.bind("text", text);

// A hand's wander and uneven lines inside a shape: lines bend by the
// hand's baseline_wander, and a glyph the bend takes further past the edge
// than the paragraph's overhang goes on the next line.
let text = sheet("text");
text.add(subhead("writing inside paths by hand", TOP));
text.add(caption("the hand's #{ baseline_wander: 10 }: overhang 0 (left), and paragraph #{ overhang: 12 } (right)", TOP + 50));
let y = TOP + 330;
let wavy = TEXT;
wavy.baseline_wander = 10;
for (overhang, i) in [0, 12] {
	let shape = new_circle(vec2(LEFT + 240 + i * 520, y), 230);
	text.add(shape, CAPTION);
	text.add(write_inside_path(LOREM + LOREM, shape, #{ style: wavy, type: new_type_style(PLAIN, 24), paragraph: #{ layout: "words", overhang: overhang } }).canvas);
}
y += 300;
text.add(caption("paragraph #{ line_gap_jitter: 6, line_start_jitter: 12 } with the wander, and the glyph jitters too", y));
y += 260;
let jittery = wavy;
jittery.glyph_position_jitter = 1.2;
jittery.glyph_rotation_jitter = 0.06;
jittery.glyph_scale_jitter = 0.06;
let star = new_star(vec2(LEFT + 240, y), 240, 130, 7);
let oval = new_ellipse(vec2(LEFT + 760, y), 240, 200);
text.add(star, CAPTION);
text.add(oval, CAPTION);
text.add(write_inside_path(LOREM + LOREM, star, #{ style: wavy, type: new_type_style(PLAIN, 22), paragraph: #{ layout: "words", line_gap_jitter: 6 } }).canvas);
text.add(write_inside_path(LOREM + LOREM, oval, #{ style: jittery, type: new_type_style(PLAIN, 22), paragraph: #{ layout: "words", line_gap_jitter: 6, line_start_jitter: 12, overhang: 6 } }).canvas);
book.bind("text", text);

// The stroke-free space of a page, as paths text can be written into:
// the grid's free cells, clear of what's avoided, in regions joined side
// to side, largest first, or smallest with #{ order: "smallest" }.
// free_regions_in_canvas looks in a canvas's bounds, grown or shrunk by
// a margin, avoiding the canvas (and free_regions_in_page, next, in a
// page).
let text = sheet("text");
text.add(subhead("free regions", TOP));
text.add(caption("free_regions(area, avoid, #{ clearance, min_width }): outlined, and written into in turn, the rest carried on", TOP + 50));
fn scribble(at) {
	let drawing = new_canvas();
	drawing.add(new_circle(at + vec2(-240, -60), 90), global::LINE);
	drawing.add(new_circle(at + vec2(210, 70), 120), global::LINE);
	drawing.add(new_star(at + vec2(-20, 30), 80, 40, 6), global::LINE);
	drawing.add(new_wave(at + vec2(-440, 150), at + vec2(440, -150), #{ amplitude: 40, waves: 4 }), global::LINE);
	drawing
}
let area = new_rectangle(vec2(W / 2.0, TOP + 380), 1000, 560);
let drawing = scribble(vec2(W / 2.0, TOP + 380));
text.add(drawing);
text.add(area, CAPTION);
let rest = LOREM + LOREM + LOREM + LOREM + LOREM + LOREM + LOREM;
for region in free_regions(area, drawing, #{ clearance: 10, min_width: 60 }) {
	text.add(region, CAPTION);
	let out = write_inside_path(rest, region, #{ style: TEXT, type: new_type_style(PLAIN, 20), paragraph: #{ layout: "words" } });
	text.add(out.canvas);
	rest = out.rest;
}
let y = TOP + 720;
text.add(caption("#{ outline: \"polygon\" } (the default), and \"smooth\" with min_width 50: narrow necks part regions", y));
text.add(caption("numbered in order: largest first (the default), and #{ order: \"smallest\" }", y + 34));
text.add(caption("right: free_regions_in_canvas(drawing, #{ margin: vec2(30, 25), ... }), in its bounds and 30, 25 past them", y + 68));
y += 320;
for (options, i) in [#{ clearance: 8 }, #{ clearance: 8, min_width: 50, outline: "smooth", order: "smallest" }] {
	let centre = vec2(LEFT + 240 + i * 520, y);
	let drawing = scribble(centre).scale_by(vec2(0.45, 0.45)).translate_by(centre * 0.55);
	text.add(drawing);
	let regions = if i == 0 {
		let area = new_rectangle(centre, 480, 280);
		text.add(area, CAPTION);
		free_regions(area, drawing, options + #{ min_area: 4000 })
	} else {
		let b = drawing.bounds();
		text.add(new_rectangle(b.center, b.width + 60, b.height + 50), CAPTION);
		free_regions_in_canvas(drawing, options + #{ margin: vec2(30, 25), min_area: 4000 })
	};
	for (region, k) in regions {
		text.add(region, CAPTION);
		text.add(write_inside_path(`${k + 1}`, region, #{ style: TEXT, type: new_type_style(PLAIN, 40), paragraph: #{ layout: "words", align: "center", valign: "center", fit: true } }).canvas);
	}
}
book.bind("text", text);

// A whole page's free space: free_regions_in_page looks over a page as
// it's rendered (its size, here the sheet's), avoiding everything on it,
// the running head included; a negative margin keeps in from its edges.
let text = sheet("text");
text.add(subhead("free regions in a page", TOP));
text.add(caption("free_regions_in_page(new_page(#{ size: vec2(W, H) }).add(sheet), #{ margin: vec2(-100, -130), ... })", TOP + 50));
text.add(scribble(vec2(W / 2.0, TOP + 600)).scale_by(vec2(1.1, 1.1)).translate_by(vec2(-W * 0.05, -(TOP + 600) * 0.1)));
let page = new_page(#{ size: vec2(W, H) }).add(text);
let rest = "";
for i in 0..24 { rest += LOREM + " "; }
for region in free_regions_in_page(page, #{ margin: vec2(-LEFT, -(H - BOTTOM)), clearance: 24, min_width: 50, min_area: 6000, outline: "smooth" }) {
	text.add(region, CAPTION);
	let out = write_inside_path(rest, region, #{ style: TEXT, type: new_type_style(PLAIN, 22), paragraph: #{ layout: "words", align: "justify", break_words: true } });
	text.add(out.canvas);
	rest = out.rest;
}
book.bind("text", text);

// ---- locks ----

let locks = sheet("locks");
locks.name = "ciphers";
let plain = "EVERY LOCK OPENS";
let letters = "EVERYLOCKOPENS";
let ordering = symbols(26, "QWERTYUIOPASDFGHJKLZXCVBNM");
let rows = [
	["shift_cipher", new_lock("shift").add("s", "shift_cipher", #{ base: 27, shift: 3 }), #{ "s.plain_text": symbols(27, plain) }, "s.cipher_text"],
	["substitution_cipher", new_lock("sub").add("s", "substitution_cipher", #{ base_n: 27 }).set_input("s.ordering", symbols(27, "IKBNAZXYFTQWJ HRGLMOUVCPEDS")), #{ "s.plain_text": symbols(27, plain) }, "s.cipher_text"],
	["vigenere_cipher", new_lock("vig").add("v", "vigenere_cipher", #{ key_base: 27, plain_base: 27, cipher_base: 27 }), #{ "v.plain_text": symbols(27, plain), "v.key": symbols(27, "KEY") }, "v.cipher_text"],
	["doublering", new_lock("ring").add("d", "doublering", #{ canonical_order: "QWERTYUIOPASDFGHJKLZXCVBNM" }), #{ "d.plain_text": symbols(26, letters) }, "d.cipher_text"],
	["keyed_doublering", new_lock("keyed").add("k", "keyed_doublering", #{ base: 26 }), #{ "k.plain_text": symbols(26, letters), "k.base_ordering": ordering }, "k.cipher_text"],
	// A composite lock file: shift_cipher wired into vigenere_cipher.
	// Its shift is 3 unless an option says otherwise.
	["shift_vigenere (composite)", new_lock("composite").add("c", "shift_vigenere"), #{ "c.key": symbols(27, "KEY"), "c.plain_text": symbols(27, plain) }, "c.cipher_text"],
	// Helper types (helpers/): lock files that transform data between
	// locks, added and wired as lock types are.
	["helper merge_alpha", new_lock("merge").add("m", "merge_alpha", #{ base_n: 27, input_count: 2 }), #{ "m.input_0": symbols(27, "EVERY LOCK"), "m.input_1": symbols(27, " OPENS") }, "m.merged_output"],
	// A string read as symbols, made to fit the base unless strict.
	["helper string_to_symbols", new_lock("read").add("r", "string_to_symbols", #{ base: 27 }), #{ "r.text": "Every lock — opens!" }, "r.symbols"],
	["helper split_symbols", new_lock("split").add("s", "split_symbols", #{ base_n: 27, output_count: 2 }), #{ "s.plain_text": symbols(27, plain) }, "s.output_1"],
];
// strict: the text must be written in the base already.
let strict = new_lock("strict").add("r", "string_to_symbols", #{ base: 27, strict: true });
assert(strict.run(#{ "r.text": plain }).text("r.symbols") == plain, "strict text written in the base reads as it is");
locks.add(caption("new_lock(name).add(part, lock type, options), run: " + plain + " becomes", TOP));
let y = TOP + 60;
for row in rows {
	let lock = row[1];
	let result = lock.run(row[2]);
	assert(result.get(row[3]).base >= 26 && result.get(row[3]).type_name != "", "value.base and value.type_name");
	locks.add(write(row[0], LEFT, y, 22));
	locks.add(write(result.text(row[3]), 450, y, 22));
	y += 52;
}

// Huffman codes: a corpus in one base sets the code, which rewrites text
// in another base, the corpus's commonest symbols getting the shortest
// codes. The corpus is passed through, for unlocking to rebuild the code.
y += 20;
let corpus = "THE QUICK BROWN FOX JUMPS OVER THE LAZY DOG";
locks.add(caption("huffman (input_base 27, output_base 2, then 3): the letters commonest in the corpus", y));
locks.add(caption(`${corpus} get the shortest codes.`, y + 34));
locks.add(caption(`${plain}, letter by letter:`, y + 68));
y += 134;
let fine = new_style(new_brush_style(INK, "Ink Pen", #{ brush_size: 1.2 }), new_handwriting_style());
for base in [2, 3] {
	let huffman = new_lock("huffman").add("h", "huffman", #{ input_base: 27, output_base: base }).set_input("h.corpus", symbols(27, corpus));
	let result = huffman.run(#{ "h.plain_text": symbols(27, plain) });
	assert(huffman.unlock(result).text("h.plain_text") == plain, "huffman should unlock");
	let codes = [];
	for c in plain.chars() {
		let code = huffman.run(#{ "h.plain_text": symbols(27, c.to_string()) }).get("h.cipher_text").value();
		codes.push(code.reduce(|t, d| t + d, ""));
	}
	assert(codes.reduce(|t, c| t + c, "") == result.get("h.cipher_text").value().reduce(|t, d| t + d, ""), "codes should join up");
	locks.add(write_in(codes.reduce(|t, c| if t == "" { c } else { t + " " + c }, ""), LEFT, y, 22, fine, PLAIN));
	y += 52;
}

// A chain of locks, its result drawn as a maze of balanced-ternary glyphs,
// and unlocked again.
y += 30;
locks.add(caption("a chain of locks ending in a maze lock, drawn in balanced-ternary glyphs", y));
let chain = new_lock("chain")
	.add("sub", "substitution_cipher", #{ base_n: 27 })
	.add("vig", "vigenere_cipher", #{ key_base: 27, plain_base: 27, cipher_base: 27 })
	.add("maze", "maze_lock", #{ input_base: 27, strategy: "RightHanded" })
	.connect("sub.cipher_text", "vig.key")
	.connect("vig.cipher_text", "maze.maze_text")
	.set_input("sub.ordering", symbols(27, "IKBNAZXYFTQWJ HRGLMOUVCPEDS"))
	.set_input("maze.random_seed", symbols(10, "7"));
assert(chain.inputs().len() > 0 && chain.outputs().len() > 0, "a chain has open inputs and outputs");
let result = chain.run(#{ "sub.plain_text": symbols(27, "key"), "vig.plain_text": symbols(27, plain) });
assert(chain.unlock(result).text("vig.plain_text") == plain, "the chain didn't unlock");
assert(result.trace().len() > 0 && result.values().len() > 0 && result.get("maze.random_seed").symbols().len() > 0 && result.get("maze.random_seed").value() != (), "nothing traced");
// With every input set, a chain runs with nothing more; symbols(base,
// text, #{ lenient: true }) keeps what the base can write.
let fixed = new_lock("fixed").add("s", "shift_cipher", #{ base: 27, shift: 1 }).set_input("s.plain_text", symbols(27, "Every lock — opens!", #{ lenient: true }));
assert(fixed.run().text("s.cipher_text") == "FWFSZAMPDLAPQFOT", "a fixed chain runs, its text made fit");
let cell_size = 70;
let maze_canvas = new_canvas();
let grid = result.get("maze.generated_maze").maze();
maze_canvas.add(grid.path().scale_by(vec2(cell_size, cell_size)), pen(RED));
let ternary = glyphset("balanced_ternary");
for cell in grid.cells() {
	maze_canvas.add(ternary.glyph(cell.symbol - 13, #{ scale: cell_size * 0.8, position: vec2(cell.x * cell_size, cell.y * cell_size) }), SAMPLE);
}
// A maze can also be filled with symbols directly.
let blank = new_maze(2, 2, #{ seed: 3 });
blank.fill(symbols(27, "HELLO").symbols());
assert(blank.cells()[0].symbol == 8, "fill writes symbols in walking order");
locks.add(maze_canvas.translate_by(vec2(LEFT + 30, y + 80)));
book.bind("locks", locks);

// Value kinds: lock values that are plain data, tagged with their kind,
// checked against its shape wherever they cross into or out of a lock.
// Their functions are the same in journals and lock files, and a kind's
// sketch is how it's drawn by default: art::sketch(data), or value.sketch()
// for a lock result's value, gives its parts to canvas.add(parts, styles)
// and its labels to write.

// A kind's sketch fitted into the box at corner, w by h: the parts styles
// names, and the labels.
fn draw_sketch(sketch, styles, corner, w, h) {
	let lo = vec2(1e9, 1e9);
	let hi = vec2(-1e9, -1e9);
	for name in styles.keys() {
		let b = sketch[name].bounds();
		lo = vec2(if b.min.x < lo.x { b.min.x } else { lo.x }, if b.min.y < lo.y { b.min.y } else { lo.y });
		hi = vec2(if b.max.x > hi.x { b.max.x } else { hi.x }, if b.max.y > hi.y { b.max.y } else { hi.y });
	}
	let fx = w / (hi.x - lo.x + sketch.label_size * 2.0);
	let fy = h / (hi.y - lo.y + sketch.label_size * 2.0);
	let f = if fx < fy { fx } else { fy };
	let place = |p| (p - lo + vec2(sketch.label_size, sketch.label_size)) * f + corner;
	let c = new_canvas();
	for name in styles.keys() {
		c.add(sketch[name].translated(vec2(sketch.label_size, sketch.label_size) - lo).scale_by(vec2(f, f)).translate_by(corner), styles[name]);
	}
	let size = sketch.label_size * f;
	for label in sketch.labels {
		let at = place.call(label.at);
		// Sketches mark a space ·, which plain hasn't.
		let text = if label.text == "·" { "_" } else { label.text };
		c.add(write_in(text, at.x - size * 0.3 * text.len(), at.y, size, global::CAPTION, global::PLAIN));
	}
	c
}

let kinds = sheet("locks");
let corpus = "THE QUICK BROWN FOX JUMPS OVER THE LAZY DOG";
let code = huffman::code(symbols(27, corpus), 3);
kinds.add(caption("huffman::code(symbols(27, corpus), 3): the corpus's HuffmanCode, as the huffman lock builds it;", TOP));
kinds.add(caption("art::sketch(code) draws its tree, each leaf's letter under it", TOP + 34));
assert(code.kind == "HuffmanCode" && code.nodes[0].parent == (), "a code is plain data, the root first");
kinds.add(draw_sketch(art::sketch(code), #{ links: LINE, nodes: LINE }, vec2(LEFT, TOP + 70), RIGHT - LEFT, 380));
// The functions star_chart is made of: the tree laid out, then cut into
// pieces fitted to a box.
kinds.add(caption("stars::layout(code, #{ seed }) then stars::split(points, edges, sizes, #{ count: 2, width, height })", TOP + 520));
let laid = stars::layout(code, #{ seed: 3 });
let edges = [];
for (node, k) in code.nodes { if node.parent != () { edges.push([node.parent, k]); } }
for (piece, i) in stars::split(laid.points, edges, laid.sizes, #{ count: 2, width: 470, height: 560 }) {
	let at = vec2(LEFT + i * 530, TOP + 580);
	let points = piece.points.map(|p| vec2(p[0], p[1]));
	kinds.add(new_edges(points, piece.pairs).translate_by(at), LINE);
	for (s, k) in piece.stars {
		kinds.add(new_circle(points[k] + at, laid.sizes[s] * 0.5), if code.nodes[s].symbol == () { LINE } else { CAPTION });
	}
}
book.bind("locks", kinds);

// An art node: a lock whose output is a drawing's data. Here the key
// huffman_encode gives, the code its text builds, locks a message with
// huffman_apply and is drawn by star_chart as named
// stars over pages; star_chart unlocks from what the pages show (shared
// star names, leaf names' letters, links' digits), so the pages are the key.
let art_lock = sheet("locks");
let sky = new_lock("sky")
	.add("enc", "huffman_encode", #{ input_base: 27, output_base: 3 })
	.add("msg", "huffman_apply", #{ input_base: 27, output_base: 3 })
	.add("sky", "star_chart", #{ input_base: 27, output_base: 3, most_stars: 12, width: 480, height: 420, star_size: 14, label_size: 12, label_gap: 6 })
	.connect("enc.code", "msg.code")
	.connect("enc.code", "sky.code");
let locked = sky.run(#{ "enc.plain_text": symbols(27, corpus), "msg.plain_text": symbols(27, "EVERY LOCK OPENS") });
assert(sky.unlock(locked).text("msg.plain_text") == "EVERY LOCK OPENS", "the chart should unlock the message");
art_lock.add(caption("huffman_encode's code, the pangram's, applied by huffman_apply and drawn by star_chart: its chart is the key", TOP));
art_lock.add(caption(`EVERY LOCK OPENS locks to ${locked.text("msg.cipher_text")}`, TOP + 34));
art_lock.add(caption("result.get(\"sky.chart\").sketch(): its pages in a grid, stars numbered page by page", TOP + 68));
let chart = locked.get("sky.chart");
assert(chart.type_name == "StarChart" && chart.value().pages.len() > 1, "a star chart is pages of plain data");
art_lock.add(draw_sketch(chart.sketch(), #{ links: LINE, stars: LINE }, vec2(LEFT, TOP + 120), RIGHT - LEFT, 900));
book.bind("locks", art_lock);

// Illustrations: illustrations/TYPE.rhai files that draw a lock's values as
// canvases, in the journal's engine, apart from the lock. Attach one to a
// chain, wire values to its inputs as locks are wired, and a run's
// result.canvases(id) is what it draws: here a maze lock's maze in glyphs.
// A chain file, chains/NAME.rhai, is a chain with its illustrations that
// chain(name) builds (the lock editor makes them, and journals follow its
// edits): raven_sky locks a message with a text's code, draws the cipher
// text in balanced-ternary marks and the star chart a page a constellation
// (each page-sized canvas, shown small).
let drawn = sheet("locks");
drawn.add(caption("lock.attach(id, illustration, options), lock.connect(port, \"id.input\"), result.canvases(id): illustrations", TOP));
drawn.add(caption("chain(name, options): chains/raven_sky.rhai, its trit_message and star_pages illustrations drawn", TOP + 34));
let grid = new_lock("grid")
	.add("maze", "maze_lock", #{ input_base: 27 })
	.attach("drawn", "maze_glyphs", #{ cell: 46.0 })
	.connect("maze.generated_maze", "drawn.maze");
assert(grid.illustrations()["drawn"] == "maze_glyphs", "illustrations() lists what's attached");
let gridded = grid.run(#{ "maze.maze_text": symbols(27, "HELLO WORLD"), "maze.random_seed": symbols(10, "4") });
drawn.add(gridded.canvases("drawn")[0].translate_by(vec2(LEFT + 40, TOP + 120)));
let raven = chain("raven_sky", #{ most_stars: 12 });
assert(raven.illustrations()["message"] == "trit_message" && raven.illustrations()["pages"] == "star_pages", "a chain file's illustrations come with it");
let drawn_sky = raven.run(#{ "enc.plain_text": symbols(27, corpus), "msg.plain_text": symbols(27, "EVERY LOCK OPENS") });
drawn.add(drawn_sky.canvases("message")[0].scale_by(vec2(0.42, 0.42)).translate_by(vec2(LEFT + 470, TOP + 70)));
for (page, i) in drawn_sky.canvases("pages") {
	if i >= 3 { break; }
	drawn.add(page.scale_by(vec2(0.27, 0.27)).translate_by(vec2(LEFT + i * 340, TOP + 430)));
}
// eye: two texts in an eye on end, one round its iris, one in its pupil,
// as Welcome Home draws a substitution cipher's ordering and cipher text.
let watched = new_lock("watched")
	.add("sub", "substitution_cipher", #{ base_n: 27 })
	.set_input("sub.ordering", symbols(27, "MQ ZEHWBRKYDTXOAJGNLUFCVISP"))
	.attach("eye", "eye", #{ top_ink: RED, bottom_ink: INK, inner_ink: INK })
	.connect("sub.ordering", "eye.outer")
	.connect("sub.cipher_text", "eye.inner")
	.run(#{ "sub.plain_text": symbols(27, "EVERY LOCK OPENS") });
drawn.add(watched.canvases("eye")[0].scale_by(vec2(0.22, 0.22)).translate_by(vec2(LEFT + 20, TOP + 890)));
// The same eye with its pupil's text in a spiral, at most pupil_size 30,
// the last turn shrinking to fill the room left, down to a tenth.
let spiralled = new_lock("spiralled")
	.add("sub", "substitution_cipher", #{ base_n: 27 })
	.set_input("sub.ordering", symbols(27, "MQ ZEHWBRKYDTXOAJGNLUFCVISP"))
	.attach("eye", "eye", #{ top_ink: RED, bottom_ink: INK, inner_ink: INK, pupil: "spiral", pupil_size: 30.0, pupil_minimum_scale: 0.1 })
	.connect("sub.ordering", "eye.outer")
	.connect("sub.cipher_text", "eye.inner")
	.run(#{ "sub.plain_text": symbols(27, "EVERY LOCK OPENS ONCE ITS KEY IS FOUND") });
drawn.add(spiralled.canvases("eye")[0].scale_by(vec2(0.22, 0.22)).translate_by(vec2(LEFT + 200, TOP + 890)));
drawn.add(write_in("eye (outer_base, inner_base, length, width, top_ink,", LEFT + 400, TOP + 980, 22, CAPTION, PLAIN));
drawn.add(write_in("bottom_ink, inner_ink, pupil, pupil_size, pupil_minimum_", LEFT + 400, TOP + 1014, 22, CAPTION, PLAIN));
drawn.add(write_in("scale): a substitution cipher's ordering round the iris, its", LEFT + 400, TOP + 1048, 22, CAPTION, PLAIN));
drawn.add(write_in("cipher text in the pupil: in lines, and pupil: spiral, size", LEFT + 400, TOP + 1082, 22, CAPTION, PLAIN));
drawn.add(write_in("30, minimum 0.1", LEFT + 400, TOP + 1116, 22, CAPTION, PLAIN));
book.bind("locks", drawn);

// Sources: a chain drawing on the journal's files, each a node with one
// output, ID.value. Content is data a lock takes (text as symbols in a
// base, or as a String); a style, glyphset or layout only an illustration
// takes, here styled_text writing content in a text style.
let sourced = sheet("locks");
sourced.add(caption("chain sources: #{ type: content, style, glyphset or layout, name, options, base }; chains/sourced_note.rhai", TOP));
let note = chain("sourced_note").run();
sourced.add(caption(`content("lorem") as base-27 symbols into shift_cipher: ${note.text("shift.cipher_text").sub_string(0, 40)}...`, TOP + 50));
sourced.add(note.canvases("note")[0].translate_by(vec2(LEFT, TOP + 100)));
sourced.add(caption("lock.source(id, kind, name, #{ options, base }): the same in a script; styled_text in the showcase's margin_note", TOP + 380));
let scripted = new_lock("scripted")
	.source("hand", "style", "margin_note", #{ options: #{ size: 26 } })
	.source("words", "content", "lorem")
	.attach("note", "styled_text", #{ width: 960.0 })
	.connect("words.value", "note.text")
	.connect("hand.value", "note.style");
sourced.add(scripted.run().canvases("note")[0].translate_by(vec2(LEFT, TOP + 430)));
// An illustration's styles are inputs too, each drawn whole: wire a style
// source in, or leave them to its fallbacks(o), made from its options.
// Here trit_message's heading is in margin_note, at its size, italic, and
// its marks as it draws them unwired, at mark_size.
sourced.add(caption("an illustration's TextStyle inputs, drawn whole (pen, glyphs, size, paragraph), wired from sources;", TOP + 800));
sourced.add(caption("unwired, its fallbacks(o): here the heading in margin_note at 26, the marks at mark_size 22", TOP + 834));
let restyled = new_lock("restyled")
	.add("shift", "shift_cipher", #{ base: 3, shift: 1 })
	.set_input("shift.plain_text", symbols(3, "CABBACCABBACABCA"))
	.source("hand", "style", "margin_note", #{ options: #{ size: 26 } })
	.attach("message", "trit_message", #{ title: "Restyled", per_row: 24, width: 1000.0, mark_size: 22.0 })
	.connect("shift.cipher_text", "message.message")
	.connect("hand.value", "message.heading_style");
sourced.add(restyled.run().canvases("message")[0].translate_by(vec2(LEFT - 100, TOP + 780)));
book.bind("locks", sourced);

// Sizes: each kind of text an illustration writes has a ROLE_size option,
// the size of its fallback style, and a wired style writes at its own
// size (smaller only where there's no room, as in a maze's cells). Glyphs
// come from the style's glyphset: where balanced-ternary digits are
// drawn by default, letters or decimal numbers in any other.
let sized = sheet("locks");
sized.add(caption("ROLE_size options size an illustration's unwired text: star_pages' heading_size, digit_size, name_size", TOP));
let resized = chain("raven_sky", #{ most_stars: 12 })
	.source("plain", "style", "plain_hand", #{ options: #{ size: 40, color: RED } })
	.attach("larger", "star_pages", #{ heading_size: 64.0, digit_size: 32.0, name_size: 30.0 })
	.connect("sky.chart", "larger.chart")
	.attach("decimal", "star_pages", #{})
	.connect("sky.chart", "decimal.chart")
	.connect("plain.value", "decimal.digit_style")
	.add("maze", "maze_lock", #{ input_base: 27 })
	.attach("letters", "maze_glyphs", #{ cell: 60.0 })
	.connect("maze.generated_maze", "letters.maze")
	.connect("plain.value", "letters.glyph_style")
	.run(#{
		"enc.plain_text": symbols(27, corpus), "msg.plain_text": symbols(27, "EVERY LOCK OPENS"),
		"maze.maze_text": symbols(27, "HELLO WORLD"), "maze.random_seed": symbols(10, "4"),
	});
sized.add(resized.canvases("pages")[0].scale_by(vec2(0.4, 0.4)).translate_by(vec2(LEFT, TOP + 80)));
sized.add(resized.canvases("larger")[0].scale_by(vec2(0.4, 0.4)).translate_by(vec2(LEFT + 520, TOP + 80)));
sized.add(caption("unwired, at 44, 24 and 22", TOP + 730));
sized.add(write_in("#{ heading_size: 64, digit_size: 32, name_size: 30 }", LEFT + 520, TOP + 730, 22, CAPTION, PLAIN));
sized.add(caption("wired a plain_hand source: maze_glyphs' cells in letters, star_pages' numbers in decimal", TOP + 800));
sized.add(resized.canvases("letters")[0].translate_by(vec2(LEFT + 40, TOP + 880)));
sized.add(resized.canvases("decimal")[0].scale_by(vec2(0.28, 0.28)).translate_by(vec2(LEFT + 520, TOP + 840)));
book.bind("locks", sized);

// symbol_ring: a base's symbols round a ring, each joined by dashes to the
// one step on, and the step's symbol in the middle; it draws no lock
// value, only its options. With steps, only the first lines of the walk
// from the top, and half the next with an arrow. bordered rings the
// symbols round the ring, center_bordered the middle's.
let rings = sheet("locks");
rings.add(caption("symbol_ring (base, step, steps, bordered, center_bordered, size, center_scale, dash, gap, glyph_ink, line_ink)", TOP));
for (o, k) in [
	#{ base: 27, step: 5, size: 450.0 },
	#{ base: 27, step: 13, bordered: false, size: 450.0 },
	#{ base: 12, step: 5, steps: 6, size: 450.0, dash: 10.0, gap: 6.0 },
	#{ base: 9, step: 2, steps: 5, bordered: false, center_bordered: false, size: 450.0, center_scale: 2.0 },
] {
	let x = LEFT + (k % 2) * 520;
	let y = TOP + 80 + (k / 2) * 580;
	let steps = if "steps" in o { `, steps: ${o.steps}` } else { "" };
	rings.add(write_in(`base ${o.base}, step ${o.step}${steps}`, x, y, 22, CAPTION, PLAIN));
	rings.add(write_in(borders(o), x, y + 28, 22, CAPTION, PLAIN));
	let ring = new_lock("ring").attach("ring", "symbol_ring", o).run().canvases("ring")[0];
	rings.add(ring.translate_by(vec2(x, y + 50)));
}
book.bind("locks", rings);

// Its symbols are glyph_style's glyphset's own glyphs, never its fallback's:
// letters in capitals or else lowercase, ternary digits, or where it has
// neither, its characters in order, as many as the base.
let ring_sets = sheet("locks");
ring_sets.add(caption("symbol_ring's glyph_style: a ring in its glyphset's own letters, ternary digits or a base's digits", TOP));
for (o, k) in [
	#{ set: "nivelia", base: 27, step: 5 },
	#{ set: "balanced_ternary", base: 27, step: 13 },
	#{ set: "thirteen_black_priests", base: 13, step: 5 },
	#{ set: "the_four_divine", base: 4, step: 1 },
] {
	let x = LEFT + (k % 2) * 520;
	let y = TOP + 80 + (k / 2) * 580;
	ring_sets.add(write_in(`${o.set}, base ${o.base}, step ${o.step}`, x, y, 22, CAPTION, PLAIN));
	let glyph_style = #{ style: SAMPLE, type: new_type_style(glyphset(o.set), 36.0) };
	let ring = illustration("symbol_ring", #{ base: o.base, step: o.step, size: 450.0 }).run(#{ glyph_style: glyph_style })[0];
	ring_sets.add(ring.translate_by(vec2(x, y + 30)));
}
book.bind("locks", ring_sets);

// rearranged_symbol_ring: the ring as taking a step's path rearranges
// it, place k holding symbol k times step: symbol_ring's walk unwound.
// Where base and step share a factor, the walk's back at the top early
// and the ring repeats; step 0 takes no path, and leaves the places empty.
let rearranged = sheet("locks");
rearranged.add(caption("rearranged_symbol_ring (base, step, bordered, center_bordered, size, center_scale, glyph_ink)", TOP));
for (o, k) in [
	#{ name: "symbol_ring", base: 13, step: 5 },
	#{ name: "rearranged_symbol_ring", base: 13, step: 5 },
	#{ name: "rearranged_symbol_ring", base: 12, step: 4, bordered: false },
	#{ name: "rearranged_symbol_ring", base: 13, step: 0, center_bordered: false },
] {
	let x = LEFT + (k % 2) * 520;
	let y = TOP + 80 + (k / 2) * 580;
	rearranged.add(write_in(`${o.name}, base ${o.base}, step ${o.step}`, x, y, 22, CAPTION, PLAIN));
	rearranged.add(write_in(borders(o), x, y + 28, 22, CAPTION, PLAIN));
	let options = #{ base: o.base, step: o.step, size: 450.0 };
	for key in ["bordered", "center_bordered"] { if key in o { options[key] = o[key]; } }
	let ring = new_lock("ring").attach("ring", o.name, options).run().canvases("ring")[0];
	rearranged.add(ring.translate_by(vec2(x, y + 50)));
}
book.bind("locks", rearranged);

// joined_symbol_ring: two paths round one ring, each its own colour, their
// symbols next to each other in the middle, and a second canvas, the path
// they join to: first times second round the base, in the colour of the
// two. Where both draw the same line, each is moved to its own side; a
// step of 0, given or joined to, takes no path.
for (examples, page) in [
	[#{ base: 13, first: 3, second: 5, steps: 5 }, #{ base: 13, first: 5, second: 8, steps: 0, bordered: false }],
	[#{ base: 12, first: 3, second: 4, steps: 0, center_bordered: false }, #{ base: 13, first: 0, second: 7, steps: 4 }],
] {
	let joined = sheet("locks");
	if page == 0 {
		joined.add(caption("joined_symbol_ring (base, first, second, steps, bordered, center_bordered, size, center_scale,", TOP));
		joined.add(caption("dash, gap, glyph_ink, first_ink, second_ink, joined_ink): two canvases, the paths and what they join to", TOP + 36));
	} else {
		joined.add(caption("joined_symbol_ring: a step of 0, given or joined to, takes no path", TOP));
	}
	for (o, row) in examples {
		let y = TOP + 116 + row * 600;
		let steps = if o.steps > 0 { `, steps ${o.steps}` } else { "" };
		let off = borders(o);
		joined.add(write_in(`base ${o.base}, first ${o.first}, second ${o.second}${steps}${if off == "" { "" } else { ", " + off }}`, LEFT, y, 22, CAPTION, PLAIN));
		joined.add(write_in(`joined: ${o.first} times ${o.second} is ${(o.first * o.second) % o.base} round ${o.base}`, LEFT + 520, y, 22, CAPTION, PLAIN));
		let options = #{ base: o.base, first: o.first, second: o.second, steps: o.steps, size: 450.0 };
		for key in ["bordered", "center_bordered"] { if key in o { options[key] = o[key]; } }
		let both = new_lock("joined").attach("joined", "joined_symbol_ring", options).run().canvases("joined");
		joined.add(both[0].translate_by(vec2(LEFT, y + 30)));
		joined.add(both[1].translate_by(vec2(LEFT + 520, y + 30)));
	}
	book.bind("locks", joined);
}

// An illustration on its own: illustration(name, options) fetches a file,
// the journal's or the library's, as chain(name) fetches a chain file, and
// illustration.run(inputs, options) draws it with no chain, the options
// given there over the fetched ones for that run: an array of canvases, as
// result.canvases(id) gives. Its inputs take lock values, as symbols(base,
// text) or result.get(name) gives them, strings, value kinds' data and
// text_style(name)'s bundle, each checked against its type; an input left
// out takes its fallbacks(o).
let alone = sheet("locks");
alone.add(caption("illustration(name, options).run(inputs): an illustration drawn on its own, with no chain", TOP));
let marks = illustration("trit_message", #{ title: "ON ITS OWN", per_row: 24, width: 1000.0, mark_size: 22.0 });
assert(marks.inputs()["message"] == "Base3Symbol", "illustration.inputs() gives what it draws, following its options");
alone.add(marks.run(#{ message: symbols(3, "CABBACCABBACABCA") })[0].translate_by(vec2(LEFT - 100, TOP - 20)));
alone.add(caption("illustration.run(inputs, options): options over the fetched ones, for that run: base 27 and a new title", TOP + 270));
alone.add(marks.run(#{ message: symbols(27, "A LOCK") }, #{ base: 27, title: "OVERRIDDEN" })[0].translate_by(vec2(LEFT - 100, TOP + 250)));
alone.add(caption("a value from a run, result.get(name), as an input: a maze lock's maze in maze_glyphs, no wires", TOP + 540));
let lone_maze = new_lock("lone_maze").add("maze", "maze_lock", #{ input_base: 27 })
	.run(#{ "maze.maze_text": symbols(27, "HELLO WORLD"), "maze.random_seed": symbols(10, "4") });
alone.add(illustration("maze_glyphs", #{ cell: 46.0 }).run(#{ maze: lone_maze.get("maze.generated_maze") })[0].translate_by(vec2(LEFT + 40, TOP + 620)));
alone.add(caption("the journal's files as inputs: content(name) and text_style(name, options) in styled_text", TOP + 980));
let lone_note = illustration("styled_text", #{ width: 960.0 }).run(#{ text: content("lorem"), style: text_style("margin_note", #{ size: 26 }) });
alone.add(lone_note[0].translate_by(vec2(LEFT, TOP + 1030)));
book.bind("locks", alone);

// ---- a spread: one drawing over two pages ----
//
// A page twice as wide, split into two tiles side by side: each a page of
// its own (on parchment, a sheet of its own), which together make up the
// whole drawing.

let spread = new_canvas();
spread.add(write_in("a spread", LEFT, 105, 48, HEADING, LOCHE));
spread.add(caption("new_page(#{ name, size, margin }).split(#{ columns: 2 }): one page twice as wide, cut into two", TOP));
let path = new_path().move_to(vec2(250, 1300)).cubic_to(vec2(700, 200), vec2(1700, 1500), vec2(2150, 400));
let serpent = art::snake(vec2(2150, 400), vec2(260, 1250), 3200, #{ head_angle: -0.8, max_width: 90, seed: 11 }).outline;
spread.add(serpent, LINE);
spread.add(serpent.hatch(9.0, #{ angle: 0.7, bow: 2.0, inset: 2.0 }), pen(GREEN));
spread.add(path.fill_with_text(LOREM, #{ style: CAPTION, type: new_type_style(PLAIN, 24), paragraph: #{ clearance: 10, layout: "words" }, avoid: serpent })[0]);
// Its two halves' folios.
for half in [0, 1] {
	spread.add(write_in(`${book.next + half}`, half * W + W / 2 - 8, H - 80, 24, CAPTION, PLAIN));
}
// Page margins only matter for pages without a size, which grow to their
// strokes plus the margin.
let wide = new_page(#{ name: "spread", size: vec2(2 * W, H), margin: 30 }).add(spread);
assert(wide.margin == 30 && wide.size == vec2(2 * W, H), "page settings read back");
let tiles = wide.split(#{ columns: 2 });
assert(tiles[1].tile.column == 1, "tiles know their place");
book.add("spread", tiles);

// ---- layouts: pages typeset from flexbox layouts ----
//
// A layout gives page n's tree of boxes: rows and columns, and slots that
// typeset fills. Here: a heading that shrinks to fit, a drop cap the text
// wraps around, a body flowing down one column and on down the next (and
// on to a second page), a band of ornaments between them, a figure fitted
// to its box and outlined, a rule, a spacer and a page label. Words beside
// the drop cap may break round it (split_words, split_padding), and those
// in the second column at its line ends (break_words). Every box
// takes #{ flex }, its flex style; slots take a role, and a style, type,
// paragraph or spans of their own over the role's, whole or as a map.
// Layouts usually live in layouts/ (see the files used below, and
// layouts/README.md).
fn sample_page(n, info) {
	let grow = new_flex_style(#{ grow: 1 });
	column([
		if n == 0 { flow("title", #{ role: "heading", flex: #{ height: 110 }, paragraph: #{ fit: true } }) } else { spacer(#{ flex: #{ height: 110 } }) },
		rule(#{ flex: #{ height: 10, margin: [0, 250] } }),
		row([
			column([
				if n == 0 { initial("body", #{ flex: #{ position: "absolute", top: 0, left: 0, width: 90, height: 90 } }) } else { spacer() },
				flow("body", #{ flex: grow, paragraph: #{ split_words: true, split_padding: 0.2 } }),
			], #{ flex: grow }),
			band("diamond", #{ flex: #{ width: 14 } }),
			column([
				if n == 0 { figure("plant", #{ flex: #{ height: 360, border: global::CAPTION } }) } else { spacer() },
				flow("body", #{ flex: grow, paragraph: #{ break_words: true } }),
			], #{ flex: grow }),
		], #{ flex: #{ grow: 1, gap: 30 } }),
		// roman(n) for folios: i, ii, iii.
		label(if n == 0 { "an inline layout" } else { `and on, page ${roman(n + 1)}` }, #{ role: "folio", flex: #{ height: 30 }, paragraph: #{ align: "center" } }),
	], #{ flex: #{ padding: [90, 100, 60, 100], gap: 16 } })
}
let flex = new_flex_style(#{ grow: 1, padding: 4 });
flex.gap = 6;
assert(flex.grow == 1 && flex.gap == 6, "flex settings read back");
let diamond = new_path().move_to(vec2(0, -10)).line_to(vec2(6, 0)).line_to(vec2(0, 10)).line_to(vec2(-6, 0)).close();
fn plant_in(b) {
	let plant = art::bramble(vec2(b.center.x, b.y + b.height), b.height * 0.95, #{ angle: -PI() / 2.0, flower_size: b.height * 0.2, seed: 5 });
	new_canvas().add(plant, #{ vines: pen(global::BARK), leaves: pen(global::GREEN), flowers: pen(global::INK) })
}
let body_role = #{ style: TEXT, type: new_type_style(PLAIN, 22), paragraph: new_paragraph_style(#{ align: "justify", indent: 1.5, line_height: 1.3 }) };
let heading_role = #{ style: HEADING, type: new_type_style(LOCHE, 80), paragraph: #{ align: "center", valign: "center" } };
let story = LOREM + LOREM + LOREM + "\n\n" + LOREM + LOREM + LOREM + LOREM + LOREM + LOREM + LOREM + LOREM;
let sample_layout = new_layout("sample", Fn("sample_page"));
assert(sample_layout.name == "sample", "layouts have names");
for page in sample_layout.typeset(#{
	width: W, height: H,
	flows: #{ title: "Lorem Ipsum", body: story },
	roles: #{
		body: body_role,
		heading: heading_role,
		initial: #{ style: HEADING, type: #{ glyphset: LOCHE } },
		folio: #{ style: CAPTION, type: new_type_style(PLAIN, 20) },
		rule: #{ style: CAPTION },
		diamond: #{ style: CAPTION },
	},
	art: #{ diamond: diamond, plant: Fn("plant_in") },
}) {
	book.add("layouts", page);
}

// Flex styles: how boxes size themselves and share room. Each figure is a
// ring fitted to its box, outlined so the box shows.
fn flex_page(n, info) {
	// flex.border = a style outlines a box; maps and flex styles alike.
	let boxed = |flex| {
		flex.border = global::CAPTION;
		figure("ring", #{ flex: flex })
	};
	let tile = new_flex_style(#{ width: 90, height: 60 });
	tile.min_width = 60;
	column([
		flow("title", #{ role: "heading", flex: #{ height: 110 } }),
		label("basis 300, shrink 2; basis 300, shrink 0, min_width 120; width 140, min_height 80, max_height 160; height 120, aspect 1.5, align_self center", #{ role: "caption" }),
		row([
			boxed.call(#{ basis: 300, shrink: 2 }),
			boxed.call(#{ basis: 300, shrink: 0, min_width: 120 }),
			boxed.call(#{ width: 140, min_height: 80, max_height: 160 }),
			boxed.call(#{ height: 120, aspect: 1.5, align_self: "center" }),
		], #{ flex: #{ height: 220, gap: 20 } }),
		label("wrap: true, align_content: space_between: tiles wrapping onto lines spread down the row", #{ role: "caption" }),
		row([boxed.call(tile), boxed.call(tile), boxed.call(tile), boxed.call(tile), boxed.call(tile), boxed.call(tile), boxed.call(tile), boxed.call(tile), boxed.call(tile), boxed.call(tile), boxed.call(tile), boxed.call(tile)],
			#{ flex: #{ height: 240, gap: 20, wrap: true, align_content: "space_between" } }),
		label("a band's turn: 0.5", #{ role: "caption" }),
		band("wedge", #{ flex: #{ height: 40, turn: 0.5 } }),
		label("paragraph_gap: 1.5 lines between paragraphs", #{ role: "caption" }),
		flow("body", #{ flex: #{ grow: 1 }, paragraph: #{ paragraph_gap: 1.5 } }),
	], #{ flex: #{ padding: [90, 100, 60, 100], gap: 20 } })
}
for page in new_layout("flex", Fn("flex_page")).typeset(#{
	width: W, height: H, max_pages: 1,
	flows: #{ title: "Flex Styles", body: LOREM + "\n\n" + LOREM },
	roles: #{
		heading: heading_role,
		caption: #{ style: CAPTION, type: new_type_style(PLAIN, 22) },
		body: body_role,
		ring: #{ style: pen(BLUE) },
		wedge: #{ style: pen(BLUE) },
	},
	art: #{ ring: new_circle(vec2(0, 0), 10), wedge: new_path().move_to(vec2(-10, 0)).line_to(vec2(10, -4)).line_to(vec2(10, 4)).close() },
}) {
	book.add("layouts", page);
}

// A layout file: layouts/two_column_article.rhai, an article in two
// columns with a heading, a drop cap and an illustration.
for page in layout("two_column_article").typeset(#{
	width: W, height: H,
	flows: #{ title: "Dolor Sit Amet", body: LOREM + LOREM + LOREM + LOREM + LOREM + LOREM, caption: "consectetur adipiscing" },
	roles: #{
		body: body_role,
		heading: #{ style: HEADING, type: new_type_style(glyphset("copper"), 90) },
		caption: #{ style: CAPTION, type: new_type_style(PLAIN, 22), paragraph: #{ align: "center" } },
		initial: #{ style: HEADING, type: #{ glyphset: glyphset("copper") } },
		folio: #{ style: CAPTION, type: new_type_style(PLAIN, 22) },
		rule: #{ style: CAPTION },
		divider: #{ style: CAPTION },
	},
	art: #{ divider: diamond, illustration: Fn("plant_in") },
}) {
	book.add("layouts", page);
}

// layouts/captioned_figure.rhai: a figure filling the page, captioned.
for page in layout("captioned_figure").typeset(#{
	width: W, height: H,
	flows: #{ caption: "sed do eiusmod tempor incididunt" },
	roles: #{ caption: #{ style: CAPTION, type: new_type_style(PLAIN, 28) } },
	art: #{ figure: Fn("plant_in") },
}) {
	book.add("layouts", page);
}

// Marked-up text: markdown(text) makes a flow that's styled as it's set.
// *emphasis*, **strong** and ~~text~~ are the spans em, strong and struck
// (by default italic, gone over twice, and struck through); and
// [text]{settings} names spans and sets a style's and a type's settings
// of its own, lines under and through it among them. A strike can hide
// text under a scribble, a coil of loops or a blot. Spans are named in
// a role's spans and in markdown(text, #{ spans }), which win. Lines run
// across the spaces in what they mark, and break where the text does: at
// the ends of lines, and either side of what it wraps round.
fn markdown_page(n, info) {
	column([
		flow("title", #{ role: "heading", flex: #{ height: 110 } }),
		flow("marks_label", #{ role: "caption" }),
		flow("marks"),
		flow("spans_label", #{ role: "caption" }),
		flow("spans"),
		flow("rules_label", #{ role: "caption" }),
		flow("rules"),
		flow("strikes_label", #{ role: "caption" }),
		flow("strikes"),
		flow("roles_label", #{ role: "caption" }),
		flow("roles", #{ role: "loud" }),
		flow("names_label", #{ role: "caption" }),
		flow("names"),
		flow("wrap_label", #{ role: "caption" }),
		column([
			figure("seal", #{ flex: #{ position: "absolute", top: 10, left: 360, width: 280, height: 280, text_wrap: "hull" } }),
			flow("wrap", #{ flex: #{ grow: 1 }, paragraph: #{ split_words: true, split_padding: 0.3 } }),
		], #{ flex: #{ grow: 1 } }),
		label("markdown(text)", #{ role: "folio", flex: #{ height: 30 }, paragraph: #{ align: "center" } }),
	], #{ flex: #{ padding: [90, 100, 60, 100], gap: 12 } })
}
let marked = #{ style: TEXT, type: new_type_style(PLAIN, 24), paragraph: #{ line_height: 1.45 } };
let shaky = TEXT;
shaky.glyph_rotation_jitter = 0.05;
let loud = marked + #{
	style: shaky,
	spans: #{ em: #{ style: #{ color: RED } }, strong: #{ type: #{ underline: true }, style: #{ passes: 2, pass_end_jitter: 1 } } },
};
// Named spans: the role's, and the text's own over them.
let named = marked + #{ spans: #{ warn: #{ style: pen(RED) }, aside: #{ type: #{ glyph_scale_factor: 0.8, italic: true } } } };
for page in new_layout("marked", Fn("markdown_page")).typeset(#{
	width: W, height: H,
	flows: #{
		title: "Markdown",
		// escape_markdown(text): text set as it is, its marks escaped.
		marks_label: markdown(escape_markdown("*emphasis* or _emphasis_, **strong**, ***both***, ~~struck through~~; escape_markdown(text) sets marks as they are")),
		marks: markdown("Lorem ipsum *dolor sit amet*, consectetur _adipiscing_ elit, **sed do eiusmod** tempor ~~incididunt ut labore~~ et dolore magna aliqua. Ut enim ***ad minim*** veniam, quis nostrud exercitation."),
		spans_label: "[text]{color, glyph_scale_factor, italic, skew, passes, pass_end_jitter, stroke_point_jitter, glyph_outline_gap, space_width}",
		spans: markdown("Lorem ipsum [dolor sit]{color: #9b2318} amet, [consectetur]{glyph_scale_factor: 1.6} adipiscing [elit]{glyph_scale_factor: 0.7}, [sed do eiusmod]{italic} tempor [incididunt]{skew: -0.3} ut [labore et dolore]{passes: 4, pass_end_jitter: 2.5} magna [aliqua]{stroke_point_jitter: 2}, [aliqua ut enim]{glyph_outline_gap: 0.5} ad [minim veniam quis nostrud]{space_width: 1.4} exercitation, [ullamco [laboris]{glyph_scale_factor: 1.5} nisi]{color: #9b2318, italic}."),
		rules_label: "underline: true, a count, or {count, spacing, style}; strike likewise",
		rules: markdown("Lorem ipsum [dolor sit amet]{underline} consectetur [adipiscing elit]{underline: 2} sed do [eiusmod tempor incididunt ut labore et dolore magna aliqua, ut enim ad minim veniam]{underline: {style: {color: #9b2318}}} quis nostrud ~~exercitation~~ ullamco [laboris nisi ut aliquip]{strike: {count: 3, style: {color: #9b2318}}} ex ea [commodo consequat]{color: #9b2318, strike: {count: 4, spacing: 0.2, style: {color: #2b1d12, pass_end_jitter: 1.5}}}."),
		strikes_label: "strike: {kind: scribble}, loops or blot, or the kind alone, strike: blot; and ~~ as the span struck says, here a scribble",
		strikes: markdown("Lorem ipsum [dolor sit]{strike: scribble} amet, consectetur [adipiscing]{strike: {kind: scribble, count: 2, style: {color: #9b2318}}} elit, sed do [eiusmod]{strike: loops} tempor [incididunt]{strike: {kind: loops, count: 2, style: {color: #9b2318}}} ut labore [et dolore]{strike: blot} magna ~~aliqua~~, ut enim [ad minim]{strike: {kind: blot, style: {color: #9b2318}}} veniam.", #{ spans: #{ struck: #{ type: #{ strike: "scribble" } } } }),
		roles_label: "a role's spans: em: #{ style: #{ color } }, strong: #{ type: #{ underline: true }, style: #{ passes: 2, pass_end_jitter: 1 } }",
		roles: markdown("Lorem ipsum *dolor sit* amet, **consectetur adipiscing** elit, sed *do eiusmod* tempor **incididunt** ut labore."),
		names_label: "named spans: [text]{warn}, [text]{warn, color: ...}; the role's warn and aside, and markdown(text, #{ spans }) over them",
		names: markdown("Lorem ipsum [dolor sit amet]{warn}, consectetur [adipiscing elit]{aside}, sed do [eiusmod tempor]{warn, color: #1f4e7a} incididunt ut [labore et dolore]{loud} magna aliqua.", #{ spans: #{ loud: #{ type: #{ glyph_scale_factor: 1.3 }, style: #{ passes: 2, pass_end_jitter: 1.5 } } } }),
		wrap_label: "wrapped round a figure with split_words: marked words, and their lines, break either side",
		wrap: markdown("[Lorem ipsum dolor sit amet, consectetur adipiscing elit, sed do eiusmod tempor incididunt]{underline} ut labore et dolore magna aliqua. Ut enim ad minim veniam, [quis nostrud exercitation ullamco laboris nisi ut aliquip ex ea commodo consequat]{strike: {count: 2, style: {color: #9b2318}}}. Duis aute irure dolor in reprehenderit in voluptate velit esse cillum dolore eu fugiat nulla pariatur. [Excepteur sint occaecat cupidatat non proident, sunt in culpa qui officia deserunt mollit anim id est laborum]{underline: {count: 2, style: {color: #9b2318}}}."),
	},
	roles: #{
		heading: heading_role,
		caption: #{ style: CAPTION, type: new_type_style(PLAIN, 20) },
		marks: marked, spans: marked, rules: marked, strikes: marked, loud: loud, names: named,
		wrap: marked + #{ paragraph: #{ line_height: 1.45, align: "justify" } },
		seal: #{ style: CAPTION },
		folio: #{ style: CAPTION, type: new_type_style(PLAIN, 20) },
	},
	art: #{ seal: seal(vec2(0, 0)) },
}) {
	book.add("layouts", page);
}

// ---- a journal's files ----
//
// A journal is a directory: journal.json, its entries (this book is one),
// and files of its own beside them, each kind in a directory, in front of
// the built-in library's (webapp/library/), a file of the journal's
// standing in for one of the library's of the same name. Text styles
// (styles/) are the look of a kind of text, content (content/) is text and
// symbols kept apart from the entries, and lib/ holds helpers any script
// imports.

import "lib/sprigs" as sprigs;

let files = sheet("files");
files.add(subhead("text styles", TOP));
files.add(caption("text_style(name), text_style(name, options): a style file's #{ style, type, paragraph, spans }", TOP + 50));
files.add(caption("the library's plain_hand, with content(\"lorem\"), the library's lorem.txt", TOP + 100));
let hand = write_block(content("lorem"), vec2(LEFT, TOP + 160), 1000, text_style("plain_hand"));
files.add(hand.canvas);
let y = hand.bottom + 70;
files.add(caption("text_style(\"copper_heading\", #{ size: 60, color: ... }), and the showcase's own styles/margin_note.json", y));
files.add(write_line("Dolor Sit Amet", vec2(LEFT, y + 80), text_style("copper_heading", #{ size: 60, color: BLUE })));
files.add(write_line("nota bene: written in the margin", vec2(LEFT + 520, y + 80), text_style("margin_note")));

// A file's colour option takes a gradient: whole, or as data, as the
// editor gives one (points as [x, y]).
let y = y + 130;
files.add(caption("a colour option takes a gradient: #{ color: new_gradient([RED, BLUE], #{ vertical: true }) }", y));
files.add(write_line("Dolor Sit Amet", vec2(LEFT, y + 80), text_style("copper_heading", #{ size: 60, color: new_gradient([RED, BLUE], #{ vertical: true }) })));
let y = y + 130;
files.add(caption("or as data: #{ color: #{ colors: [RED, GOLD, BLUE], from: [LEFT, 0], to: [LEFT + 520, 0] } }", y));
files.add(write_line("Dolor Sit Amet", vec2(LEFT, y + 80), text_style("copper_heading", #{ size: 60, color: #{ colors: [RED, GOLD, BLUE], from: [LEFT, 0], to: [LEFT + 520, 0] } })));

// A style file holds every setting a style, type and paragraph have, and
// spans: this one's indent, paragraph_gap and spans show where it's typeset.
let y = y + 130;
files.add(caption("a style file holds any setting, and spans: styles/article_body.json sets the layout page after these,", y));
files.add(caption("with pool, pool_depth, indent and paragraph_gap; em smaller and red, strong ruled twice in red", y + 40));

book.bind("files", files);

let files = sheet("files");
let y = TOP;
files.add(subhead("content", y));
files.add(caption("content(name): a .txt or .md file's text; a .json file's text as symbols, #{ base, text }, made to fit unless strict", y + 50));
let cipher = content("cipher");
files.add(caption(`content("cipher"), the showcase's content/cipher.json, "Lorem ipsum, dolor!": base ${cipher.base}, ${cipher.symbols().len()} symbols`, y + 100));
files.add(write(cipher.text(), LEFT, y + 160, 36));
files.add(caption("markdown(content(\"fragment\")): the showcase's content/fragment.md, marked up, opens the next page", y + 220));

let y = y + 300;
files.add(subhead("lib", y));
files.add(caption("import \"lib/sprigs\" as sprigs; sprigs::sprig(at, size): a function from the showcase's lib/sprigs.rhai", y + 50));
for i in 0..8 {
	files.add(sprigs::sprig(vec2(LEFT + 40 + i * 120, y + 220), 80 + i * 6), pen(GREEN));
}
book.bind("files", files);

// layout(name, options): a layout file's options, over the defaults its
// options() gives; here two_column_article's gap and folios, setting the
// showcase's own fragment.md among the library's lorem.txt.
for page in layout("two_column_article", #{ gap: 90, folios: false }).typeset(#{
	name: "files_layout", width: W, height: H,
	flows: #{ title: "Layout Options", body: markdown([content("fragment"), content("lorem"), content("fragment"), content("lorem"), content("lorem"), content("fragment")].reduce(|text, p| if text == () { p } else { text + "\n\n" + p })) },
	roles: #{
		body: text_style("article_body"),
		heading: text_style("copper_heading", #{ size: 80 }),
		initial: #{ style: HEADING, type: #{ glyphset: glyphset("copper") } },
		rule: #{ style: CAPTION },
		divider: #{ style: CAPTION },
	},
	art: #{ divider: sprigs::sprig(vec2(0, 0), 20) },
}) {
	book.add("files", page);
}

// ---- the appendix: what journals have gained since, newest last ----
//
// New capabilities get their pages here, after everything else, each page
// a sheet named for what it shows and bound in the appendix, so the pages
// before keep their numbers, and the contents its lines.

// Every text call takes marked-up text, markdown(text), where it takes a
// string, and names spans in its settings' spans, as roles do.
let marked = sheet("markdown");
marked.add(caption("every text call takes markdown(text) where it takes a string, and #{ spans } in its settings", TOP));
let warn = #{ warn: #{ style: #{ color: RED, passes: 2, pass_end_jitter: 1.2 } } };
let y = TOP + 70;
marked.add(caption("write_line(markdown(text), at, #{ style, type, spans })", y));
marked.add(write_line(markdown("Lorem _ipsum_ **dolor** [sit]{color: #9b2318} [amet]{underline}, ~~consectetur~~ [adipiscing]{warn}"), vec2(LEFT, y + 60), #{ style: TEXT, type: new_type_style(PLAIN, 30), spans: warn }));
let y = y + 130;
marked.add(caption("write_block(markdown(text), at, width, settings): the underline breaks where the lines do", y));
let block = write_block(markdown("Lorem ipsum _dolor sit amet_, [consectetur adipiscing elit, sed do eiusmod tempor incididunt ut labore et dolore magna aliqua]{underline: {style: {color: #9b2318}}}. Ut enim **ad minim** veniam, quis [nostrud]{warn} exercitation."), vec2(LEFT, y + 60), 1000, #{ style: TEXT, type: new_type_style(PLAIN, 26), spans: warn });
marked.add(block.canvas);
let y = block.bottom + 30;
marked.add(caption("write_inside_path(markdown(text), path, settings) and path.fit_text(markdown(text), settings)", y));
let ring = new_circle(vec2(LEFT + 190, y + 230), 150);
marked.add(ring, CAPTION);
marked.add(write_inside_path(markdown("Lorem ipsum *dolor sit amet*, consectetur [adipiscing elit]{color: #9b2318}, sed do **eiusmod** tempor incididunt ut labore et dolore magna aliqua. Ut enim ad minim veniam, quis [nostrud exercitation]{underline} ullamco laboris nisi ut aliquip ex ea commodo consequat. Duis aute irure dolor in reprehenderit in voluptate velit esse cillum dolore eu fugiat nulla pariatur."), ring, #{ style: TEXT, type: new_type_style(PLAIN, 22) }).canvas);
let arc = new_arc(vec2(LEFT + 730, y + 400), 250, 3.6, 5.8);
marked.add(arc.fit_text(markdown("lorem _ipsum_ [dolor]{color: #9b2318} [sit]{underline} amet"), #{ style: TEXT, type: #{ glyphset: PLAIN } }));
let y = y + 470;
marked.add(caption("path.fill_with_text(markdown(text), settings), art::spiral_text(markdown(text), center, radius, settings),", y));
marked.add(caption("and canvas.scatter_notes(notes, ...), each note a string or markdown(text)", y + 34));
let swell = wave(LEFT, LEFT + 360, y + 160, 160);
marked.add(swell.fill_with_text(markdown("lorem *ipsum* [dolor]{color: #9b2318} sit amet, consectetur **adipiscing** elit, sed do eiusmod tempor "), #{ style: TEXT, type: new_type_style(PLAIN, 22) })[0]);
marked.add(art::spiral_text(markdown("Lorem ipsum _dolor sit amet_, [consectetur adipiscing elit]{color: #9b2318}, sed do **eiusmod** tempor incididunt ut labore et dolore magna aliqua."), vec2(LEFT + 560, y + 170), 110, #{ style: TEXT, type: #{ glyphset: PLAIN } }));
let board = new_canvas().add(new_rectangle(vec2(LEFT + 880, y + 170), 260, 240), CAPTION);
marked.add(board);
marked.add(board.scatter_notes([markdown("lorem _ipsum_"), "dolor sit", markdown("[amet]{color: #9b2318}"), markdown("**consectetur**")], [140, 180], [22, 26], #{
	style: TEXT, type: new_type_style(PLAIN, 20), paragraph: #{ clearance: 10, layout: "words" }, max_attempts: 100,
}));
book.bind("appendix", marked);

// Graphs: places and the ways between them, as a .graph content file or
// graph::parse(text) gives them, laid out by forces with graph::layout,
// and drawn by the library's graph_map.
let graphs = sheet("graphs");
graphs.add(caption("graph::parse(text): a Graph, #{ kind, nodes: [#{ name, glyphs }], edges: [#{ from, to, directed, text }] }", TOP));
let routes = content("routes");
graphs.add(caption(`content("routes"), the showcase's content/routes.graph: ${routes.nodes.len()} places and ${routes.edges.len()} ways`, TOP + 40));
graphs.add(caption("art::sketch(graph): its default drawing, the places' names boxed beside them, the ways' texts across their lines", TOP + 80));
graphs.add(draw_sketch(art::sketch(routes), #{ boxes: LINE, glyphs: LINE, lines: LINE, arrows: LINE }, vec2(LEFT, TOP + 120), RIGHT - LEFT, 480));
let y = TOP + 680;
graphs.add(caption("graph::layout(graph, sizes, #{ labels, label_place, gap, width, height, seed, iterations }):", y));
graphs.add(caption("#{ points, size, edges: [#{ start, end, label, angle, pieces }] }; here the boxes, labels and pieces, by label_place", y + 34));
let small = graph::parse("Paper Mazes -> Saint's Rest: lorem ipsum dolor\nSaint's Rest -> Paper Mazes: sit amet\nSaint's Rest -- The Cloister: consectetur\nThe Cloister -> Paper Mazes");
assert(small.kind == "Graph" && !small.edges[2].directed && small.edges[3].text == "", "a graph is plain data");
let sizes = small.nodes.map(|n| [n.name.len() * 14.0 + 30.0, 60.0]);
let labels = small.edges.map(|e| if e.text == "" { () } else { [e.text.len() * 11.0, 30.0] });
for (place, i) in ["along", "beside", "upright"] {
	let laid = graph::layout(small, sizes, #{ labels: labels, label_place: place, gap: 12, width: 600, height: 640, seed: 1 });
	let c = new_canvas();
	for (p, k) in laid.points {
		c.add(new_rectangle(vec2(p[0], p[1]), sizes[k][0], sizes[k][1]), LINE);
	}
	for (edge, e) in laid.edges {
		for piece in edge.pieces { c.add(new_line(vec2(piece[0][0], piece[0][1]), vec2(piece[1][0], piece[1][1])), LINE); }
		if labels[e] != () {
			let at = vec2(edge.label[0], edge.label[1]);
			c.add(new_rectangle(at, labels[e][0], labels[e][1]).rotate_around(at, edge.angle), CAPTION);
		}
		if small.edges[e].directed { c.add(new_circle(vec2(edge.end[0], edge.end[1]), 6), CAPTION); }
	}
	let fit = 300.0 / laid.size[0];
	graphs.add(c.scale_by(vec2(fit, fit)).translate_by(vec2(LEFT + i * 350, y + 90)));
	graphs.add(write(`label_place: "${place}"`, LEFT + i * 350, y + 140 + laid.size[1] * fit, 20));
}
book.bind("appendix", graphs);

// graph_map draws a Graph: each place its glyphs, its name boxed beside
// them, each way a line with an arrowhead where it goes one way and its
// text set along it, beside it or upright across it.
let maps = sheet("graphs");
maps.add(caption("illustration(\"graph_map\", #{ label_place, width, height, seed }).run(#{ graph }): content(\"routes\") drawn", TOP));
for (place, i) in ["along", "beside"] {
	let y = TOP + 50 + i * 620;
	maps.add(caption(`#{ label_place: "${place}" }`, y));
	let map = illustration("graph_map", #{ label_place: place, width: 1000.0, height: 560.0, seed: 1 }).run(#{ graph: routes })[0];
	maps.add(map.translate_by(vec2(LEFT, y + 30)));
}
book.bind("appendix", maps);

let maps = sheet("graphs");
maps.add(caption("#{ label_place: \"upright\" }, and name_style, edge_style, glyph_style, box_style and line_style: TextStyles", TOP));
let styles = #{
	name_style: #{ style: pen(BLUE), type: new_type_style(PLAIN, 34) },
	edge_style: #{ style: pen(GREEN), type: new_type_style(PLAIN, 20), paragraph: #{ align: "center" } },
	box_style: #{ style: pen(GOLD) },
};
let map = illustration("graph_map", #{ label_place: "upright", width: 1000.0, height: 560.0, seed: 2 }).run(styles + #{ graph: routes })[0];
maps.add(map.translate_by(vec2(LEFT, TOP + 80)));
let y = TOP + 700;
maps.add(caption("a chain: new_lock(name).source(\"ways\", \"content\", \"routes\").attach(\"map\", \"graph_map\", options)", y));
maps.add(caption(".connect(\"ways.value\", \"map.graph\"): a .graph content source gives a Graph", y + 34));
let lock = new_lock("routes").source("ways", "content", "routes")
	.attach("map", "graph_map", #{ width: 1000.0, height: 470.0, seed: 3, gap: 18.0 }).connect("ways.value", "map.graph");
maps.add(lock.run().canvases("map")[0].translate_by(vec2(LEFT, y + 70)));
book.bind("appendix", maps);

// graph::layout's names: each node's name set beside its box, on the
// side clearest of lines, labels and the other names.
let named = sheet("graphs");
named.add(caption("graph::layout(graph, sizes, #{ names }): names, a size for each node's name, or (); it gives names, each one's middle", TOP));
named.add(caption("([x, y], or ()), beside its node's box, on whichever side is clearest; here the points, the names and the pieces", TOP + 34));
let dots = small.nodes.map(|n| [16.0, 16.0]);
let name_sizes = small.nodes.map(|n| [n.name.len() * 17.0 + 24.0, 50.0]);
for (place, i) in ["along", "beside", "upright"] {
	let laid = graph::layout(small, dots, #{ labels: labels, names: name_sizes, label_place: place, gap: 12, width: 600, height: 640, seed: 1 });
	let c = new_canvas();
	for (p, k) in laid.points {
		c.add(new_circle(vec2(p[0], p[1]), 8), LINE);
		let at = vec2(laid.names[k][0], laid.names[k][1]);
		c.add(new_rectangle(at, name_sizes[k][0], name_sizes[k][1]), CAPTION);
		let name = write(small.nodes[k].name, 0, 0, 32);
		c.add(name.translate_by(at - name.bounds().center));
	}
	for (edge, e) in laid.edges {
		for piece in edge.pieces { c.add(new_line(vec2(piece[0][0], piece[0][1]), vec2(piece[1][0], piece[1][1])), LINE); }
		if labels[e] != () {
			let at = vec2(edge.label[0], edge.label[1]);
			c.add(new_rectangle(at, labels[e][0], labels[e][1]).rotate_around(at, edge.angle), CAPTION);
		}
		if small.edges[e].directed { c.add(new_circle(vec2(edge.end[0], edge.end[1]), 6), CAPTION); }
	}
	let fit = 300.0 / laid.size[0];
	named.add(c.scale_by(vec2(fit, fit)).translate_by(vec2(LEFT + i * 350, TOP + 90)));
	named.add(write(`label_place: "${place}"`, LEFT + i * 350, TOP + 140 + laid.size[1] * fit, 20));
}
let y = TOP + 520;
named.add(caption("illustration(\"graph_map\") of a busier graph: the names kept clear of the ways that leave each place", y));
let town = graph::parse("Lorem: basic_eye\nIpsum: ploughdiem\nDolor: archangel_3\nLorem -- Ipsum: sit amet\nIpsum -- Dolor\nIpsum -> Amet: consectetur\nAmet -- Elit\nDolor -- Sed: adipiscing\nSed -> Tempor\nTempor -- Lorem: eiusmod\nIpsum -- Magna\nMagna -> Tempor: incididunt");
named.add(illustration("graph_map", #{ label_place: "beside", width: 1000.0, height: 680.0, seed: 4 }).run(#{ graph: town })[0].translate_by(vec2(LEFT, y + 40)));
book.bind("appendix", named);

// A place's glyphs from a glyphset of its own, Name: glyphset "text", and
// ways' texts written raggedly: write_block's paragraph jitters and the
// hand's, through graph_map's edge_style.
let sets = sheet("graphs");
sets.add(caption("graph::parse(text), a line Name: glyphset \"text\": a place's glyphs from a glyphset of its own, each character a glyph", TOP));
sets.add(caption("edge_style: write_block's line_start_jitter and line_gap_jitter, a hand's wander and glyph jitters", TOP + 34));
let glyphed = graph::parse("Lorem: loche_upper \"CBAKMN\"\nIpsum: thirteen_black_priests \"4A0Ef\"\nDolor: eldritch \"cbakmn\"\nSit: basic_eye archangel_3 ploughdiem\nAmet: the_four_divine \"vial\"\nElit: nivelia \"efvbph\"\n"
	+ "Lorem -> Ipsum: lorem ipsum dolor sit amet, consectetur adipiscing elit\nIpsum -- Dolor: sed do eiusmod tempor incididunt ut labore\nDolor -> Sit: et dolore magna aliqua\n"
	+ "Sit -- Amet: ut enim ad minim veniam, quis nostrud exercitation\nAmet -> Lorem: ullamco laboris nisi\nIpsum -- Elit: ut aliquip ex ea commodo consequat\nElit -> Sit");
assert(glyphed.nodes[0].glyphset == "loche_upper" && glyphed.nodes[0].glyphs.len() == 6 && glyphed.nodes[3].glyphset == (), "a glyphset, and its text's characters");
let ragged_hand = new_handwriting_style(#{ baseline_wander: 3, glyph_position_jitter: 1.5, glyph_rotation_jitter: 0.1, glyph_scale_jitter: 0.1 });
let ragged = #{
	style: new_style(new_brush_style(RED, "Ink Pen", #{ brush_size: 1.2, min_pressure: 0.5, max_pressure: 0.9, pressure_profile: "constant" }), ragged_hand),
	type: new_type_style(PLAIN, 22),
	paragraph: #{ line_start_jitter: 30, line_gap_jitter: 5 },
};
sets.add(illustration("graph_map", #{ label_place: "upright", width: 1000.0, height: 800.0, seed: 6, text_width: 240.0 }).run(#{ graph: glyphed, edge_style: ragged })[0].translate_by(vec2(LEFT, TOP + 100)));
book.bind("appendix", sets);

// write_block's lines set as the paragraph's align says, and with
// line_start_jitter, ragged within their room: graph_map's way texts
// centred and ragged.
let aligned = sheet("text");
aligned.add(caption("write_block(text, at, width, #{ paragraph: #{ align, line_start_jitter } }): each line set as align says, between at", TOP));
aligned.add(caption("and width (red); jagged, a line starts in (left, justify), ends short (right) or either (center), up to the jitter", TOP + 34));
let short = LOREM.sub_string(0, 124);
for (jitter, row) in [0.0, 40.0] {
	let y = TOP + 100 + row * 270;
	for (align, i) in ["left", "right", "center", "justify"] {
		let x = LEFT + i * 260;
		aligned.add(write(`align: "${align}", line_start_jitter: ${jitter.to_int()}`, x, y, 16));
		aligned.add(new_line(vec2(x, y + 20), vec2(x, y + 240)), CAPTION).add(new_line(vec2(x + 220, y + 20), vec2(x + 220, y + 240)), CAPTION);
		aligned.add(write_block(short, vec2(x, y + 50), 220, #{ style: TEXT, type: new_type_style(PLAIN, 20), paragraph: #{ align: align, line_start_jitter: jitter } }).canvas);
	}
}
let y = TOP + 650;
aligned.add(caption("graph_map, edge_style's paragraph: #{ align: \"center\", line_start_jitter: 30, line_gap_jitter: 5 }", y));
let centred = ragged + #{ paragraph: #{ align: "center", line_start_jitter: 30, line_gap_jitter: 5 } };
aligned.add(illustration("graph_map", #{ label_place: "upright", width: 1000.0, height: 560.0, seed: 0, text_width: 240.0 }).run(#{ graph: glyphed, edge_style: centred })[0].translate_by(vec2(LEFT, y + 40)));
book.bind("appendix", aligned);

// The symbols_to_string helper: symbols written out as a string, a letter
// each, A for 0, or in base 27 a space for 0 then A to Z; unlocking reads
// the string back. Rows lock and unlock it in a few bases, then a chain
// ends in one, a cipher's symbols coming out as a string.
let written = sheet("locks");
written.add(subhead("symbols to string", TOP));
written.add(caption("new_lock(name).add(part, \"symbols_to_string\", #{ base }): symbols written out as a string, a letter each, A for 0", TOP + 50));
written.add(caption("(base 10 too: A to J); in base 27 a space for 0, then A to Z. Unlocking reads the string back.", TOP + 84));
let y = TOP + 150;
written.add(caption("base", y).add(write_in("symbols", 220, y, 22, CAPTION, PLAIN)).add(write_in("w.text", 760, y, 22, CAPTION, PLAIN)));
y += 56;
for given in [symbols(27, "LOREM IPSUM"), symbols(26, "DOLORSIT"), symbols(10, "108427"), symbols(5, "EADBCA"), symbols(2, "BABBAAB")] {
	let base = given.base;
	let lock = new_lock("write").add("w", "symbols_to_string", #{ base: base });
	let result = lock.run(#{ "w.symbols": given });
	let back = lock.unlock(result).get("w.symbols").symbols();
	assert(back == given.symbols(), `symbols_to_string in base ${base} should unlock`);
	written.add(write(`${base}`, LEFT, y, 22));
	written.add(write(given.symbols().reduce(|t, s| if t == "" { `${s}` } else { t + " " + s }, ""), 220, y, 22));
	written.add(write(`"${result.text("w.text")}"`, 760, y, 22));
	y += 52;
}

// A chain: a string read as symbols, shifted, and written back out as a
// string; unlocked from a string written by hand.
y += 40;
written.add(caption("string_to_symbols, shift_cipher (shift 3) and symbols_to_string chained: text in, text out", y));
let shifted = new_lock("shifted")
	.add("r", "string_to_symbols", #{ base: 27 })
	.add("s", "shift_cipher", #{ base: 27, shift: 3 })
	.add("w", "symbols_to_string", #{ base: 27 })
	.connect("r.symbols", "s.plain_text")
	.connect("s.cipher_text", "w.symbols");
let result = shifted.run(#{ "r.text": "Lorem ipsum — dolor!" });
y += 60;
written.add(write("\"Lorem ipsum — dolor!\"", LEFT, y, 22));
written.add(write(`"${result.text("w.text")}"`, 760, y, 22));
let opened = shifted.unlock(#{ "w.text": result.text("w.text").to_lower() });
assert(opened.text("r.text") == "LOREM IPSUM DOLOR", "the chain unlocks from a string, in either case");
y += 70;
written.add(caption("unlocked from the string in lower case, shifted.unlock(#{ \"w.text\": text }):", y));
y += 60;
written.add(write(`"${result.text("w.text").to_lower()}"`, LEFT, y, 22));
written.add(write(`"${opened.text("r.text")}"`, 760, y, 22));
book.bind("appendix", written);

// The hidden_message illustration: a secret picked out of a plain text,
// its letters in order wherever they come, written in a style of its own:
// unwired, then placed first and spread, then in other secret styles, and
// in a chain, its secret a string from symbols_to_string.
let hidden = sheet("locks");
hidden.add(subhead("hidden message", TOP));
hidden.add(caption("illustration(\"hidden_message\").run(#{ plain_text, secret }): the secret's letters found in order in", TOP + 50));
hidden.add(caption("the plain text, in either case, its spaces skipped, in secret_style (unwired, red, a line under)", TOP + 84));
let hm = illustration("hidden_message", #{ width: 1000.0 });
hidden.add(hm.run(#{ plain_text: "Sects return to the stones each winter.", secret: "secret" })[0].translate_by(vec2(LEFT, TOP + 120)));
hidden.add(caption("placement: \"first\", each letter the first that fits, and \"spread\", spaced through the text: \"SECRET\" in lorem", TOP + 230));
let lorem_part = LOREM.sub_string(0, 200);
for (placement, i) in ["first", "spread"] {
	let x = LEFT + i * 520;
	hidden.add(write(`placement: "${placement}"`, x, TOP + 290, 18));
	hidden.add(hm.run(#{ plain_text: lorem_part, secret: "SECRET" }, #{ width: 480.0, plain_size: 20.0, placement: placement })[0].translate_by(vec2(x, TOP + 310)));
}
hidden.add(caption("run(#{ plain_text, secret, secret_style }): its pen, whole, and what its type sets over the plain", TOP + 490));
hidden.add(caption("text's, so its glyphs and size are the text's unless it gives its own", TOP + 524));
let y = TOP + 590;
for row in [
	[`#{ style: #{ color: INK, brush: "Ink Pen", brush_size: 2.4 }, type: #{} }: bold`, "dolor amet", #{ style: #{ color: INK, brush: "Ink Pen", brush_size: 2.4 }, type: #{} }],
	[`#{ type: #{ strike: "scribble" } }`, "ipsum dolor", #{ type: #{ strike: "scribble" } }],
	[`#{ type: #{} }: red alone, no line under`, "magna", #{ type: #{} }],
	[`#{ type: #{ glyphset: glyphset("loche_lower"), underline: 2 } }`, "elit sed", #{ type: #{ glyphset: glyphset("loche_lower"), underline: 2 } }],
] {
	hidden.add(write(row[0], LEFT, y, 18));
	hidden.add(hm.run(#{ plain_text: LOREM.sub_string(0, 150), secret: row[1], secret_style: row[2] }, #{ plain_size: 22.0 })[0].translate_by(vec2(LEFT, y + 16)));
	y += 112;
}
// A chain: the library's lorem as the plain text, and a string from
// symbols_to_string as the secret, spread through it.
hidden.add(caption("a chain: .source(\"cover\", \"content\", \"lorem\") into plain_text, symbols_to_string's text into secret,", TOP + 1050));
hidden.add(caption(".attach(\"hid\", \"hidden_message\", #{ placement: \"spread\" }), run with \"w.symbols\": symbols(27, \"SECRET MESSAGE\")", TOP + 1084));
let hiding = new_lock("hiding")
	.source("cover", "content", "lorem")
	.add("w", "symbols_to_string", #{ base: 27 })
	.attach("hid", "hidden_message", #{ width: 1000.0, plain_size: 20.0, placement: "spread" })
	.connect("cover.value", "hid.plain_text")
	.connect("w.text", "hid.secret");
hidden.add(hiding.run(#{ "w.symbols": symbols(27, "SECRET MESSAGE") }).canvases("hid")[0].translate_by(vec2(LEFT, TOP + 1110)));
book.bind("appendix", hidden);

// The visual editor: canvas.commit_to_editor(name) hands a canvas to the
// web editor's visual editor (Ctrl/⌘+P), where it's placed by hand. Its
// edits are kept in edits/showcase.json and applied here, as journalbuild
// applies them: each motif in red as the script drew it, in ink as edited.
let edited = sheet("canvases");
edited.add(subhead("visual editor", TOP));
edited.add(caption("canvas.commit_to_editor(name): the canvas handed to the web editor's visual editor (Ctrl or Cmd+P), to place by", TOP + 50));
edited.add(caption("hand; its edit, kept in edits/ENTRY.json, applied at the call. Red: as the script drew it; ink: as edited", TOP + 84));
// A house, its sun to the upper right, to see which way it's turned.
fn house(c, style) {
	new_canvas()
		.add(new_polyline([c + vec2(-50, 60), c + vec2(-50, -10), c + vec2(0, -55), c + vec2(50, -10), c + vec2(50, 60)], #{ closed: true }), style)
		.add(new_rectangle(c + vec2(-18, 35), 22, 50), style)
		.add(new_circle(c + vec2(62, -58), 14), style)
}
let cells = [
	["move", "move: [70, -30]"],
	["turn", "turn: 30 (degrees, clockwise)"],
	["scale", "scale: [1.3, 1.3]"],
	["stretch", "scale: [1.5, 0.7]"],
	["flip", "scale: [-1, 1]: flipped"],
	["skew", "skew: 25"],
	["warp", "warp: corners pinned"],
	["ink", "ink: #{ color, weight: 2.5 }"],
	["hidden", "hidden: true (its bounds stay)"],
];
for (cell, i) in cells {
	let x = LEFT + (i % 3) * 340;
	let y = TOP + 140 + (i / 3) * 255;
	edited.add(write(cell[1], x, y, 18));
	let c = vec2(x + 150, y + 125);
	if cell[0] != "ink" { edited.add(house(c, CAPTION)); }
	let committed = house(c, LINE).commit_to_editor(cell[0]);
	if cell[0] == "hidden" {
		let b = committed.bounds();
		edited.add(new_rectangle(b.center, b.width, b.height), CAPTION);
	}
	edited.add(committed);
}
// Paints laid over the canvas (gradients, pictures) move with the edit.
let y = TOP + 870;
edited.add(caption("Gradients and pictures go with the ink: new_gradient(..., #{ from, to }), new_image_paint; turned and moved", y));
let across = new_style(new_brush_style(new_gradient([RED, INK], #{ from: vec2(LEFT + 30, 0), to: vec2(LEFT + 190, 0) }), "Ink Pen", #{ brush_size: 4 }), new_handwriting_style());
let sky = new_image_paint(image("sunset"), #{ at: vec2(LEFT + 500, y + 50), width: 240 });
let skied = new_style(new_brush_style(sky, "Ink Pen", #{ brush_size: 4 }), new_handwriting_style());
for (paint, i) in [[across, "gradient"], [skied, "picture"]] {
	let x = LEFT + i * 520;
	edited.add(house(vec2(x + 100, y + 150), paint[0]));
	edited.add(house(vec2(x + 100, y + 150), paint[0]).commit_to_editor(paint[1]));
}
// Committed inside a canvas committed in turn; and moved after: its edit
// is where it was committed, what the script does after goes on top.
let y = TOP + 1110;
edited.add(write("committed in one committed in turn,", LEFT, y + 50, 18));
edited.add(write("then moved by the script's translate_by", LEFT, y + 80, 18));
let inner = house(vec2(LEFT + 560, y + 75), LINE).commit_to_editor("inner");
let outer = new_canvas().add(new_rectangle(vec2(LEFT + 560, y + 75), 220, 130), LINE).add(inner).commit_to_editor("outer");
edited.add(outer.translate_by(vec2(200, 0)));
book.bind("appendix", edited);

// The puzzle locks: transpositions, a book, a Steiner triple system and a
// star alignment, each locked and unlocked, and the symbols_to_digits
// helper that writes symbols as digits in another base.
let puzzles = sheet("locks");
puzzles.add(subhead("puzzle locks", TOP));
puzzles.add(caption("new_lock(name).add(part, lock type, options), run and unlocked: what each hides a text in", TOP + 50));
let sample_book = "Along the shore the cloud waves break, the twin suns sink behind the lake, the shadows lengthen and the towers stand twice, once upright and once drowned.";
let rows = [
	["rail_fence", "3 rails, WEAREDISCOVERED: a zigzag read off rail by rail", new_lock("rail").add("r", "rail_fence", #{ base: 26, rails: 3 }), #{ "r.plain_text": symbols(26, "WEAREDISCOVERED") }, "r.cipher_text", "r.plain_text"],
	["columnar_transposition", "key WEB, SPIDERS: written under the key, read by columns", new_lock("col").add("c", "columnar_transposition", #{ base: 27 }), #{ "c.plain_text": symbols(27, "SPIDERS"), "c.key": symbols(27, "WEB") }, "c.cipher_text", "c.plain_text"],
	["steiner_triples", "points 2, a letter two of its triple's three points (base 13)", new_lock("tri").add("t", "steiner_triples", #{ base: 26, points: 2, seed: 3 }), #{ "t.plain_text": symbols(26, "ALMANAC") }, "t.points", "t.plain_text"],
	["steiner_cipher", "key EGG: each symbol and the key's make up a third (base 13)", new_lock("cip").add("s", "steiner_cipher"), #{ "s.plain_text": symbols(13, "ABCDEFGHIJKLM"), "s.key": symbols(13, "EGG") }, "s.cipher_text", "s.plain_text"],
	["symbols_to_digits", "a helper: each symbol of base 27 as 3 digits of base 3", new_lock("dig").add("d", "symbols_to_digits", #{ input_base: 27, output_base: 3 }), #{ "d.symbols": symbols(27, "HI") }, "d.digits", "d.symbols"],
];
let y = TOP + 120;
for row in rows {
	let result = row[2].run(row[3]);
	assert(row[2].unlock(result).text(row[5]) == row[3][row[5]].text(), `${row[0]} should unlock`);
	puzzles.add(write_in(row[0], LEFT, y, 26, HEADING, PLAIN));
	puzzles.add(caption(row[1], y + 40));
	puzzles.add(write(result.text(row[4]), LEFT + 40, y + 80, 22));
	y += 150;
}
// A book cipher: WORD.LETTER into a text the reader holds elsewhere, with
// a seed picking among a letter's places; unlocked from the book.
let bookish = new_lock("book").add("b", "book_cipher", #{ seed: 4 });
let found = bookish.run(#{ "b.plain_text": symbols(27, "THE KING WAKES"), "b.book": sample_book });
assert(bookish.unlock(found).text("b.plain_text") == "THE KING WAKES", "book_cipher should unlock");
puzzles.add(write_in("book_cipher", LEFT, y, 26, HEADING, PLAIN));
puzzles.add(caption("THE KING WAKES as WORD.LETTER (mode \"initial\": a word's number alone, its first letter), a / a space", y + 40));
puzzles.add(write_block(found.text("b.references"), vec2(LEFT + 40, y + 80), 900, #{ style: TEXT, type: new_type_style(PLAIN, 22) }).canvas);
puzzles.add(write_block(sample_book, vec2(LEFT + 40, y + 150), 900, #{ style: CAPTION, type: new_type_style(PLAIN, 20) }).canvas);
let initials = new_lock("initials").add("b", "book_cipher", #{ mode: "initial", seed: 1 });
assert(initials.unlock(initials.run(#{ "b.plain_text": symbols(27, "CLOUD"), "b.book": sample_book })).text("b.plain_text") == "CLOUD", "initial mode should unlock");
// star_alignment: the month some wandering stars next stand in one line,
// hidden in where each stood on earlier nights, a year apart in a 13-month calendar.
let watch = new_lock("watch").add("stars", "star_alignment", #{ sightings: 2 });
let seen = watch.run(#{ "stars.alignment": symbols(13, "JE") });
assert(watch.unlock(seen).get("stars.alignment").symbols() == [9, 4], "star_alignment should unlock the date");
y += 270;
puzzles.add(write_in("star_alignment", LEFT, y, 26, HEADING, PLAIN));
puzzles.add(caption("periods 5, 7, 8 (a house a month round each orbit), alignment 9 4 (year 9, month 4, digits of base 13):", y + 34));
puzzles.add(caption("the sightings, as unlocking reads them", y + 62));
puzzles.add(write_block(seen.get("stars.sightings").value().to_string(), vec2(LEFT + 40, y + 100), 900, #{ style: TEXT, type: new_type_style(PLAIN, 20) }).canvas);
book.bind("appendix", puzzles);

// The star_sightings illustration: sightings drawn as plates of the sky, a
// plate to each, every family of marks a symbol set and the symbols that go
// in its places (the design slots). Unwired, the five dread_stars; wired, a
// set of the lock's choosing, and which mark goes where can carry a second
// message.
let skies = sheet("locks");
skies.add(subhead("star sightings", TOP));
skies.add(caption("attach(\"plates\", \"star_sightings\", #{ size, editor, splatter }): a plate to each sighting, a year apart", TOP + 50));
let sky = new_lock("sky").add("stars", "star_alignment", #{ sightings: 2 })
	.attach("plates", "star_sightings", #{ size: 490.0, splatter: 4, seed: 1 })
	.connect("stars.sightings", "plates.sightings");
let observed = sky.run(#{ "stars.alignment": symbols(13, "JE") });
let plates = observed.canvases("plates");
skies.add(plates[0].translate_by(vec2(LEFT, TOP + 90)));
skies.add(plates[1].translate_by(vec2(LEFT + 510, TOP + 90)));
skies.add(caption("illustration(\"star_sightings\").run(#{ sightings, markers_set, wanderers, centre, corners_set, corners }): the moons for the stars,", TOP + 620));
skies.add(caption("which phase each star wears (wanderers: [1, 3, 6]), the centre's (centre: [4]) and the corners' (corners: [0, 2, 4, 6])", TOP + 654));
let moons = symbol_set("moons");
let moonlit = illustration("star_sightings", #{ size: 490.0, splatter: 0, seed: 2 }).run(#{
	sightings: observed.get("stars.sightings"), markers_set: moons, corners_set: moons,
	wanderers: [1, 3, 6], centre: [4], corners: [0, 2, 4, 6],
});
skies.add(moonlit[0].translate_by(vec2(LEFT, TOP + 690)));
skies.add(moonlit[1].translate_by(vec2(LEFT + 510, TOP + 690)));
book.bind("appendix", skies);

// The circular maze, the web, the serpent, the sigil and the orrery: illustrations
// of a text's symbols, each mark a symbol of a set (the letters unless one's
// wired), and a chain file that locks a secret under a key and hides the
// cipher text in a circular maze.
let mazes = sheet("locks");
mazes.add(subhead("circular mazes, webs and snakes", TOP));
mazes.add(caption("circular_maze_lock hides a text along the one way in: new_lock(name).add(part, \"circular_maze_lock\", #{ base, rings, seed }).attach(\"d\", \"circular_maze\")", TOP + 50));
let in_the_maze = new_lock("lab").add("l", "circular_maze_lock", #{ base: 27, seed: 3, rings: 5 })
	.attach("d", "circular_maze", #{ size: 520.0 }).connect("l.maze", "d.maze");
let wound = in_the_maze.run(#{ "l.text": symbols(27, "WHAT WAITS AT THE HEART OF IT") });
assert(in_the_maze.unlock(wound).text("l.text") == "WHAT WAITS AT THE HEART OF IT", "the circular maze should unlock");
mazes.add(wound.canvases("d")[0].translate_by(vec2(LEFT - 20, TOP + 90)));
mazes.add(caption("illustration(\"spider_web\", #{ size, ragged, seed }): symbols in the gaps of an old web, read along its thread", TOP + 90));
mazes.add(illustration("spider_web", #{ size: 470.0, seed: 1 }).run(#{ message: symbols(27, "NOTHING WAITS AT THE HUB") })[0].translate_by(vec2(LEFT + 540, TOP + 130)));
mazes.add(caption("illustration(\"serpent\", #{ width, per_snake, winding, seed }): symbols along a snake's back", TOP + 660));
mazes.add(illustration("serpent", #{ width: 1000.0, glyph_size: 26.0 }).run(#{ message: symbols(27, "IT SWALLOWS ITS OWN TAIL") })[0].translate_by(vec2(LEFT, TOP + 690)));
mazes.add(caption("illustration(\"sigil\"): a word as one line through a ring; \"orrery\": worlds on orbits, round twin suns", TOP + 910));
mazes.add(illustration("sigil", #{ size: 380.0 }).run(#{ word: symbols(27, "ARCANA") })[0].translate_by(vec2(LEFT, TOP + 940)));
mazes.add(illustration("orrery", #{ size: 380.0 }).run(#{ worlds: symbols(27, "ALMANAC") })[0].translate_by(vec2(LEFT + 520, TOP + 940)));
book.bind("appendix", mazes);

// chain("moonlit_maze"): a secret locked under a key, the cipher text
// hidden in a circular maze and the key drawn as the moons' phases.
let moonlit_chain = sheet("locks");
moonlit_chain.add(subhead("moonlit circular maze", TOP));
moonlit_chain.add(caption("chain(\"moonlit_maze\", #{ seed: 5 }).run(#{ \"vig.plain_text\": symbols(27, \"IT SLEEPS\"), \"vig.key\": symbols(27, \"HALI\") })", TOP + 50));
let hidden_in = chain("moonlit_maze", #{ seed: 5 }).run(#{ "vig.plain_text": symbols(27, "IT SLEEPS BENEATH"), "vig.key": symbols(27, "HALI") });
moonlit_chain.add(hidden_in.canvases("maze")[0].scale_by(vec2(0.9, 0.9)).translate_by(vec2(LEFT, TOP + 90)));
moonlit_chain.add(hidden_in.canvases("moons")[0].translate_by(vec2(LEFT + 40, TOP + 1000)));
book.bind("appendix", moonlit_chain);

// The Steiner triple system S(2, 3, 13): thirteen points, 26 triples, a
// letter each. steiner_wheels draws a group of points as a line or a
// triangle on a wheel, and symbol_rows writes the same points as marks of a
// symbol set (the thirteen priests, unwired).
let steiner = sheet("locks");
steiner.add(subhead("the thirteen", TOP));
steiner.add(caption("illustration(\"steiner_wheels\", #{ points, per_row, size, labels }): the 26 triples, a letter each: the key", TOP + 50));
let alphabet = "ABCDEFGHIJKLMNOPQRSTUVWXYZ";
let every = new_lock("every").add("t", "steiner_triples", #{ base: 26, points: 3 }).run(#{ "t.plain_text": symbols(26, alphabet) }).get("t.points");
steiner.add(illustration("steiner_wheels", #{ per_row: 13, size: 74.0, gap: 6.0, label_size: 22.0 }).run(#{ points: every, labels: alphabet })[0].translate_by(vec2(LEFT, TOP + 90)));
steiner.add(caption("with points 2 a letter is two corners of its triangle (a dot alone is a space), here BLACK STARS RISE:", TOP + 400));
let spoken = new_lock("spoken").add("s", "steiner_triples", #{ points: 2, seed: 5 })
	.attach("w", "steiner_wheels", #{ points: 2, per_row: 13, size: 74.0, gap: 6.0 })
	.attach("g", "symbol_rows", #{ group: 2, per_row: 20, size: 30.0, gap: 4.0, group_gap: 20.0 })
	.connect("s.points", "w.points").connect("s.points", "g.symbols");
let said = spoken.run(#{ "s.plain_text": symbols(27, "BLACK STARS RISE") });
assert(spoken.unlock(said).text("s.plain_text") == "BLACK STARS RISE", "steiner_triples should unlock");
steiner.add(said.canvases("w")[0].translate_by(vec2(LEFT, TOP + 430)));
steiner.add(caption("illustration(\"symbol_rows\", #{ group, per_row, size, editor }): the same points as the priests' glyphs, two to a letter", TOP + 640));
steiner.add(said.canvases("g")[0].translate_by(vec2(LEFT, TOP + 670)));
book.bind("appendix", steiner);

// Symbol sets: a glyphset's glyphs as the symbols of a lock, each drawn in a
// style (a simple set, symbolsets/NAME.json) or by a script (symbolsets/NAME.rhai).
// symbol_set(name[, options]), set.glyphs(symbols), canvas.add(glyphs, set).
let symbol_sets = sheet("symbol sets");
symbol_sets.add(subhead("symbol sets", TOP));
symbol_sets.add(caption("symbol_set(name), symbol_set_names(); set.name, set.base, set.size;", TOP + 50));
symbol_sets.add(caption("set.glyphs(symbols), glyph.symbol; canvas.add(glyphs, set)", TOP + 78));
let y = TOP + 110;
for name in ["letters", "plain_letters", "old_letters", "fine_letters", "ternary", "priests", "four_divine", "dread_stars", "moons", "gazes", "small_marks"] {
	assert(name in symbol_set_names(), `${name} is a symbol set`);
	let set = symbol_set(name);
	symbol_sets.add(write_in(`${name}: ${set.base} symbols`, LEFT, y, 20, CAPTION, PLAIN));
	let all = [];
	for k in 0..set.base { all.push(k); }
	let glyphs = set.glyphs(all);
	assert(glyphs[set.base - 1].symbol == set.base - 1, "a set's glyphs remember their symbols");
	for (g, k) in glyphs {
		g.scale = 30.0;
		g.position = vec2(LEFT + 18 + k * 35.5, y + 52);
	}
	symbol_sets.add(glyphs, set);
	y += 90;
}
// Set options, and the text styles the simple sets are drawn in.
let calm = symbol_set("dread_stars", #{ ink: BARK, blood: GOLD, seed: 3 });
assert(calm.base == 5, "a set with options");
symbol_sets.add(write_in("symbol_set(\"dread_stars\", #{ ink, blood, seed })", LEFT, y + 10, 20, CAPTION, PLAIN));
symbol_sets.add(write_line("THE STARS ARE RIGHT", vec2(LEFT, y + 60), text_style("heavy_glyphs", #{ size: 30 })));
symbol_sets.add(write_line("the fine pen for small marks", vec2(LEFT, y + 110), text_style("fine_glyphs", #{ size: 26 })));
symbol_sets.add(write_line("the old hand dries and is dipped", vec2(LEFT + 540, y + 60), text_style("old_hand", #{ size: 20 })));
book.bind("appendix", symbol_sets);

// Symbols as text: every text call takes set.text(symbols) where it takes a
// string, so symbols are placed, jittered and wrapped as text is. write_at
// puts the middle of a line on a point. What a text call gives for symbols
// is a symbolic: a canvas that remembers its symbols and set, which can be
// changed (and which the visual editor changes, through commit_to_editor).
let written = sheet("symbol sets");
written.add(subhead("symbols as text", TOP));
written.add(caption("write_line, write_at, write_block, write_inside_path, fit_text, fill_with_text", TOP + 50));
written.add(caption("and art::spiral_text take set.text(symbols), where they take a string", TOP + 76));
let priests = symbol_set("priests");
let stars = symbol_set("dread_stars");
let rows = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 0, 6, 12, 3];
written.add(caption("write_line(priests.text(symbols), at, #{}): the set's size and style, settings over them", TOP + 110));
written.add(write_line(priests.text(rows), vec2(LEFT, TOP + 150), #{}));
written.add(caption("write_line(stars.text([0, 1, 2, 3, 4]), at, #{ type: #{ glyph_scale: 70 } }): a scripted set, drawn by its script", TOP + 230));
written.add(write_line(stars.text([0, 1, 2, 3, 4]), vec2(LEFT + 40, TOP + 300), #{ type: #{ glyph_scale: 70.0 } }));
written.add(caption("write_at(text, at, #{ turn }): the middle of a line on a point, turned about it", TOP + 400));
for k in 0..8 {
	written.add(write_at(priests.text([k, 12 - k]), vec2(LEFT + 120 + (k % 4) * 240, TOP + 480 + (k / 4) * 120), #{ turn: k * 0.4 - 1.2 }));
}
written.add(caption("write_block(text, at, width, #{}).canvas, and write_inside_path(text, shape, #{ paragraph: #{ fit: true } })", TOP + 740));
let block = write_block(priests.text(rows + rows + rows), vec2(LEFT, TOP + 790), 460, #{});
written.add(block.canvas);
let ring = new_circle(vec2(LEFT + 760, TOP + 900), 140);
written.add(ring, CAPTION);
written.add(write_inside_path(priests.text(rows + rows), ring, #{ type: #{ glyph_scale: 36.0 }, paragraph: #{ fit: true, align: "center", valign: "center" } }).canvas);
written.add(caption("fit_text along a wave, and art::spiral_text out from the middle", TOP + 1060));
let wave = new_wave(vec2(LEFT, TOP + 1130), vec2(LEFT + 440, TOP + 1130), #{ amplitude: 22.0, waves: 2 });
written.add(wave, CAPTION);
written.add(wave.fit_text(priests.text(rows), #{}));
written.add(art::spiral_text(priests.text(rows + rows + rows), vec2(LEFT + 760, TOP + 1180), 100, #{ type: #{ glyph_scale: 24.0 } }));
book.bind("appendix", written);

// Symbolics: write_line, write_at, fit_text and art::spiral_text give one for
// symbols, and write_block and write_inside_path their canvas. Its symbols
// and symbol_set are properties: setting one draws it again (the same call
// from the same generator state, moves made again, strokes added kept).
let symbolics = sheet("symbol sets");
symbolics.add(subhead("symbolics", TOP));
symbolics.add(caption("let s = write_at(set.text([2]), at, #{}); s.symbols; s.symbols = [4];", TOP + 50));
symbolics.add(caption("s.symbol_set = symbol_set(\"moons\") (or the set's name)", TOP + 78));
let mark = write_at(stars.text([0]), vec2(LEFT + 100, TOP + 200), #{ type: #{ glyph_scale: 120.0 } });
assert(type_of(mark) == "Symbolic" && mark.symbols == [0], "a symbolic remembers its symbols");
mark.translate_by(vec2(80, 0));
symbolics.add(write_in("symbol 0", LEFT + 100, TOP + 310, 22, CAPTION, PLAIN));
symbolics.add(mark);
for (symbol, k) in [1, 2, 3, 4] {
	let again = write_at(stars.text([0]), vec2(LEFT + 100, TOP + 200), #{ type: #{ glyph_scale: 120.0 } });
	again.translate_by(vec2((k + 1) * 190 + 80, 0));
	again.symbols = [symbol];
	assert(again.symbols == [symbol], "set the symbols, and it's drawn again");
	symbolics.add(write_in(`symbols = [${symbol}]`, LEFT + 40 + (k + 1) * 190, TOP + 310, 20, CAPTION, PLAIN));
	symbolics.add(again);
}
let other = write_at(stars.text([2]), vec2(LEFT + 100, TOP + 520), #{ type: #{ glyph_scale: 120.0 } });
other.symbol_set = "moons";
assert(other.symbol_set.name == "moons", "set the symbol set by name");
symbolics.add(write_in("symbol_set = \"moons\": symbol 2 of the moons", LEFT + 100, TOP + 630, 22, CAPTION, PLAIN));
symbolics.add(other);
symbolics.add(caption("a symbolic works as a canvas everywhere (add, move, bounds, page.add, avoid trees);", TOP + 700));
symbolics.add(caption("commit_to_editor(name) lets the visual editor change its symbols and set", TOP + 728));
symbolics.add(caption("(the symbols and symbol_set keys of edits/ENTRY.json), as star_sightings' editor option names each mark", TOP + 756));
// art::star: five stars that aren't right, as parts to ink apart.
symbolics.add(caption("art::star(center, radius, #{ kind, rays, reach, tears, unevenness, angle, seed }):", TOP + 830));
symbolics.add(caption("kinds lashed, spiral, banded, needle and weeping, as parts to ink apart", TOP + 858));
for (kind, k) in ["lashed", "spiral", "banded", "needle", "weeping"] {
	let star = art::star(vec2(LEFT + 100 + k * 200, TOP + 1010), 55.0, #{ kind: kind, seed: 4 + k });
	symbolics.add(star, #{ rays: LINE, body: LINE, dark: LINE, wash: CAPTION, tears: CAPTION, dots: CAPTION });
	symbolics.add(write_in(kind, LEFT + 60 + k * 200, TOP + 1150, 22, CAPTION, PLAIN));
}
book.bind("appendix", symbolics);

// A whole symbol set in the illustrations that make puzzles from a base:
// the rings and the Steiner wheels take symbol_set, and with base 0 a ring
// is the set's own base.
let set_rings = sheet("symbol sets");
set_rings.add(subhead("whole sets in the rings", TOP));
set_rings.add(caption("illustration(\"symbol_ring\", #{ step: 3 }).run(#{ symbol_set: symbol_set(\"moons\") }): base 0 is the set's", TOP + 50));
set_rings.add(caption("rearranged_symbol_ring, #{ step: 5 }, with the priests: the walk's order round the ring", TOP + 78));
let moon_ring = illustration("symbol_ring", #{ step: 3, size: 380.0 }).run(#{ symbol_set: symbol_set("moons") })[0];
set_rings.add(moon_ring.translate_by(vec2(LEFT + 40, TOP + 110)));
let priest_order = illustration("rearranged_symbol_ring", #{ step: 5, size: 380.0 }).run(#{ symbol_set: symbol_set("priests") })[0];
set_rings.add(priest_order.translate_by(vec2(LEFT + 580, TOP + 110)));
set_rings.add(caption("joined_symbol_ring, #{ first: 3, second: 5, glyph_size: 32 }, with the priests: 3 then 5 is 2 round 13", TOP + 520));
let joined = illustration("joined_symbol_ring", #{ first: 3, second: 5, size: 380.0, glyph_size: 32.0 }).run(#{ symbol_set: symbol_set("priests") });
set_rings.add(joined[0].translate_by(vec2(LEFT + 40, TOP + 560)));
set_rings.add(joined[1].translate_by(vec2(LEFT + 580, TOP + 560)));
set_rings.add(caption("illustration(\"steiner_wheels\", #{ mark_size: 20 }).run(#{ points, symbol_set: symbol_set(\"priests\") }):", TOP + 980));
set_rings.add(caption("each place of a wheel bears its priest, so a triple is read off as three of them", TOP + 1008));
let first_triples = every.value().extract(0, 18);
set_rings.add(illustration("steiner_wheels", #{ per_row: 6, size: 150.0, gap: 20.0, mark_size: 20.0 }).run(#{ points: first_triples, symbol_set: symbol_set("priests") })[0].translate_by(vec2(LEFT + 20, TOP + 1050)));
book.bind("appendix", set_rings);

// ---- banded discs, a lock's values by their own names, the plates'
// inks and helpers ----
import "lib/inks" as inks;
import "lib/plates" as plates;

let discs = sheet("banded discs");
discs.add(subhead("a disc of bands", TOP));
discs.add(caption("illustration(\"banded_disc\").run(#{ inscription }): its bands as they come, from the edge in;", TOP + 50));
discs.add(caption("its options' bands: [#{ rule: 0.97 }, #{ marks: 0.72, size: 0.34 }, #{ star: 0.45, points: 8, step: 3 }, ...]", TOP + 78));
let table = illustration("banded_disc", #{ size: 460.0 }).run(#{ inscription: "lorem ipsum dolor sit amet consectetur" })[0];
discs.add(table.translate_by(vec2(LEFT + 10, TOP + 110)));
let own = illustration("banded_disc", #{ size: 460.0, bands: [
	#{ rule: 0.97, double: true, weight: 1.4 },
	#{ ticks: [0.9, 0.95], count: 96, every: 8, long: 0.97 },
	#{ marks: 0.72, size: 0.34, turn: 0.0625 },
	#{ rule: 0.52 },
	#{ star: 0.45, points: 8, step: 3, red: true },
	#{ solid: [0.12, 0.2] },
] }).run(#{ symbols: [0, 1, 2, 3, 4, 5, 6, 7], symbol_set: symbol_set("moons") })[0];
discs.add(own.translate_by(vec2(LEFT + 530, TOP + 110)));

discs.add(subhead("a lock's values by their own names", TOP + 620));
discs.add(caption("new_lock(\"v\").add(\"v\", \"vigenere_cipher\", ...).run(#{ plain_text, key }).text(\"cipher_text\"): NAME alone", TOP + 670));
discs.add(caption("will do for ID.NAME when only one of the chain's locks has a value of that name", TOP + 698));
let one = new_lock("v").add("v", "vigenere_cipher", #{ key_base: 27, plain_base: 27, cipher_base: 27 })
	.run(#{ plain_text: symbols(27, "LOREM IPSUM"), key: symbols(27, "DOLOR") });
discs.add(write(`LOREM IPSUM under DOLOR: ${one.text("cipher_text")}`, LEFT, TOP + 750, 30));

discs.add(subhead("inks and plates", TOP + 820));
let tools = new_canvas();
// lib/plates: a ruler, a line ruled twice.
tools.add(plates::ruler(vec2(LEFT, TOP + 960), vec2(LEFT + 280, TOP + 960), 10, 8.0, 5, 16.0), inks::contour(INK, 1.3));
tools.add(plates::double_rule(vec2(LEFT, TOP + 1010), vec2(LEFT + 280, TOP + 1010), 7.0, INK, 1.6));
tools.add(write_in("plates::ruler,", LEFT, TOP + 1108, 22, CAPTION, PLAIN));
tools.add(write_in("plates::double_rule", LEFT, TOP + 1136, 22, CAPTION, PLAIN));
// A ring ruled twice, points round it, and words round inside it at a
// hand's size.
let ring_at = vec2(LEFT + 490, TOP + 970);
tools.add(plates::double_ring(ring_at, 96.0, 7.0, INK, 1.6));
for p in plates::around(ring_at, 108.0, 13) { tools.add(new_circle(p, 3.0), inks::detail(RED, 1.0)); }
let round = new_circle(ring_at, 74.0).rotate_around(ring_at, -PI() / 2.0);
let hand = #{ style: TEXT, type: new_type_style(PLAIN, 18) };
tools.add(round.fit_text(plates::inscription(round, "LOREM IPSUM DOLOR", hand), hand));
tools.add(write_in("plates::double_ring,", LEFT + 360, TOP + 1108, 22, CAPTION, PLAIN));
tools.add(write_in("plates::around,", LEFT + 360, TOP + 1136, 22, CAPTION, PLAIN));
tools.add(write_in("plates::inscription", LEFT + 360, TOP + 1164, 22, CAPTION, PLAIN));
// lib/inks: the art tools' moon, star and eye, inked.
tools.add(inks::moon(art::moon(vec2(LEFT + 700, TOP + 970), 40.0, 0.3), INK, 1.4));
tools.add(inks::star(art::star(vec2(LEFT + 810, TOP + 970), 22.0, #{ kind: "lashed", reach: 1.7, seed: 5 }), INK, RED, 22.0));
tools.add(inks::eye(art::eye(vec2(LEFT + 935, TOP + 970), 100.0, #{ openness: 0.45, seed: 2 }), INK, RED, 1.0));
tools.add(write_in("inks::moon, inks::star,", LEFT + 680, TOP + 1108, 22, CAPTION, PLAIN));
tools.add(write_in("inks::eye", LEFT + 680, TOP + 1136, 22, CAPTION, PLAIN));
discs.add(tools);
book.bind("appendix", discs);

// modular_maze: a ring in disguise, a map of places whose ways each go so
// many steps round it, red where they pass the start, so that a walk of S
// steps from the start ends at place S mod base along S div base red ways.
let modular = sheet("modular mazes");
modular.add(subhead("a maze that divides", TOP));
modular.add(caption("illustration(\"modular_maze\", #{ base, edges, seed }).run(#{ places, walks }): a ring of base places in disguise,", TOP + 50));
modular.add(caption("each way its steps round it, red where it passes the start (boxed twice); a walk of S steps from the start ends", TOP + 78));
modular.add(caption("at place S mod base along S div base red ways, whichever it takes, and every S can be walked", TOP + 106));
let ring = illustration("modular_maze", #{ seed: 1, width: 1000.0, height: 600.0 }).run()[0];
modular.add(ring.translate_by(vec2(LEFT, TOP + 150)));
// Smaller, to go two abreast.
let small_maze = #{ width: 480.0, height: 380.0, name_size: 20.0, edge_size: 18.0, glyph_size: 26.0, gap: 14.0, arrow: 12.0, padding: 6.0, dot: 8.0 };
let y = TOP + 790;
modular.add(caption("#{ base: 9, edges: 14, seed: 3 }, walks: [16, 23],", y));
modular.add(caption("each one it must allow; edges 0 is a quarter more", y + 28));
let nine = illustration("modular_maze", small_maze + #{ base: 9, edges: 14, seed: 3 }).run(#{ walks: [16, 23] })[0];
modular.add(nine.translate_by(vec2(LEFT, y + 80)));
modular.add(write_in("places: [\"Lorem: basic_eye\", \"Ipsum\", ...], chosen:", LEFT + 520, y, 22, CAPTION, PLAIN));
modular.add(write_in("[[0, 1], [0, 2], ...], \"{word} paces\", mark_start: false", LEFT + 520, y + 28, 22, CAPTION, PLAIN));
let lorem_places = ["Lorem: basic_eye", "Ipsum", "Dolor", "Sit Amet", "Consectetur", "Adipiscing"];
let chosen = [[0, 1], [0, 2], [1, 2], [2, 1], [3, 1], [3, 2], [4, 2], [5, 2]];
let lorem_maze = illustration("modular_maze", small_maze + #{ chosen: chosen, step_text: "{word} paces", mark_start: false })
	.run(#{ places: lorem_places, walks: [16] })[0];
modular.add(lorem_maze.translate_by(vec2(LEFT + 520, y + 80)));
book.bind("appendix", modular);

// graph::layout's generations: the forces' best start evolved, for fewer
// crossings, shorter lines and room between places; graph_map's default
// is 200 and modular_maze's 400.
let evolved = sheet("modular mazes");
evolved.add(caption("graph::layout(graph, sizes, #{ generations }): the forces' best start evolved, a population of layouts bred", TOP));
evolved.add(caption("for fewer crossings, shorter lines and room between places; 0 is graph::layout's default, 200 graph_map's", TOP + 28));
for (generations, i) in [0, 200] {
	let y = TOP + 80 + i * 620;
	evolved.add(caption(`illustration("graph_map", #{ generations: ${generations}, seed: 1 }).run(#{ graph: content("routes") })`, y));
	let map = illustration("graph_map", #{ generations: generations, width: 1000.0, height: 540.0, seed: 1 }).run(#{ graph: routes })[0];
	evolved.add(map.translate_by(vec2(LEFT, y + 40)));
}
book.bind("appendix", evolved);

// Scaling by a vec, across and down apart; and canvas.size_to, a canvas
// scaled and moved to fill another canvas's bounds or a page, stretched or
// in proportion.
fn motif() {
	new_canvas()
		.add(new_circle(vec2(0, 0), 60), global::LINE)
		.add(new_star(vec2(0, 0), 52, 22, 5), global::SAMPLE)
		.add(write("Lorem", -38, 92, 26))
}
let fitted = sheet("art");
fitted.add(caption("canvas.scale_by(vec2(across, down)), path.scale_by(vec2(across, down)): scaled about the origin, across", TOP));
fitted.add(caption("and down apart; vec2(s, s) both ways alike, and a negative flips", TOP + 34));
let y = TOP + 200;
for (scale, i) in [[vec2(1, 1), "1, 1"], [vec2(2, 0.6), "2, 0.6"], [vec2(0.6, 1.4), "0.6, 1.4"], [vec2(-1, 1), "-1, 1"]] {
	let x = LEFT + [70, 330, 540, 690][i];
	fitted.add(motif().scale_by(scale[0]).translate_by(vec2(x, y)));
	fitted.add(write(`vec2(${scale[1]})`, x - 55, y + 185, 18));
}
fitted.add(new_star(vec2(0, 0), 60, 25, 5).scale_by(vec2(1.6, 0.8)).translate_by(vec2(LEFT + 880, y)), pen(RED));
fitted.add(write("a path, vec2(1.6, 0.8)", LEFT + 790, y + 185, 18));

y = TOP + 440;
fitted.add(caption("canvas.size_to(target, #{ padding, keep_proportions }): scaled and moved so its bounds fill the target's less", y));
fitted.add(caption("the padding: another canvas's (red), stretched to fill, or keep_proportions: true, as big as fits and centred", y + 34));
y += 110;
for (frame, i) in [
	[new_rectangle(vec2(LEFT + 110, y + 170), 220, 340), #{ padding: 20 }],
	[new_rectangle(vec2(LEFT + 360, y + 170), 220, 340), #{ padding: 20, keep_proportions: true }],
	[new_rectangle(vec2(LEFT + 770, y + 70), 460, 140), #{ padding: 20 }],
	[new_rectangle(vec2(LEFT + 770, y + 270), 460, 140), #{ padding: 20, keep_proportions: true }],
] {
	let target = new_canvas().add(frame[0], pen(RED));
	fitted.add(target).add(motif().size_to(target, frame[1]));
	let b = target.bounds();
	fitted.add(write(if "keep_proportions" in frame[1] { "keep_proportions: true" } else { "padding: 20" }, b.min.x, b.max.y + 22, 18));
}

y = TOP + 960;
fitted.add(caption("canvas.size_to(page, #{ padding: 30 }): a page's size, from the origin (its edge in red, the page moved here)", y));
let card = new_page(#{ size: vec2(400, 200) });
for (options, i) in [#{ padding: 30 }, #{ padding: 30, keep_proportions: true }] {
	let at = vec2(LEFT + 20 + i * 520, y + 60);
	fitted.add(new_rectangle(vec2(200, 100), 400, 200).translate_by(at), pen(RED));
	fitted.add(motif().size_to(card, options).translate_by(at));
	fitted.add(write(if i == 0 { "new_page(#{ size: vec2(400, 200) })" } else { "keep_proportions: true" }, at.x, at.y + 232, 18));
}
book.bind("appendix", fitted);

// restyle_set: a whole symbol set's marks drawn in the illustration's own
// styles, as its glyphs would be, rather than the set's; and a text call's
// style over a scripted set's strokes, which is how.
let restyled = sheet("symbol sets");
restyled.add(subhead("a set in the illustration's styles", TOP));
restyled.add(caption("illustration(\"joined_symbol_ring\", #{ first: 3, second: 5, restyle_set }).run(#{ symbol_set, glyph_style,", TOP + 50));
restyled.add(caption("first_style, second_style }): true draws the set's marks as the glyphs would be, each middle one in its walk's pen", TOP + 78));
let ring_styles = #{ symbol_set: symbol_set("priests"), glyph_style: #{ style: LINE }, first_style: #{ style: pen(RED) }, second_style: #{ style: LINE } };
for (restyle, i) in [false, true] {
	let x = LEFT + 40 + i * 540;
	let paths = illustration("joined_symbol_ring", #{ first: 3, second: 5, size: 360.0, glyph_size: 30.0, restyle_set: restyle }).run(ring_styles)[0];
	restyled.add(paths.translate_by(vec2(x, TOP + 105)));
	restyled.add(write(`restyle_set: ${restyle}`, x + 100, TOP + 495, 22));
}
restyled.add(caption("symbol_ring, rearranged_symbol_ring and maze_glyphs take restyle_set too, the marks in glyph_style's pen:", TOP + 560));
restyled.add(caption("a scripted set's every stroke (the moons, a fine red pen), a simple set's glyphs (the letters, red)", TOP + 588));
let fine_red = new_style(new_brush_style(RED, "Ink Pen", #{ brush_size: 0.7 }), new_handwriting_style());
let moon_ring = illustration("symbol_ring", #{ step: 3, size: 360.0, restyle_set: true }).run(#{ symbol_set: symbol_set("moons"), glyph_style: #{ style: fine_red } })[0];
restyled.add(moon_ring.translate_by(vec2(LEFT + 40, TOP + 615)));
let letters_maze = new_maze(3, 3, #{ seed: 4 });
letters_maze.fill(symbols(27, "HELLO WORLD").symbols());
let maze = illustration("maze_glyphs", #{ restyle_set: true }).run(#{ maze: letters_maze, symbol_set: symbol_set("letters"), glyph_style: #{ style: pen(RED) } })[0];
restyled.add(maze.size_to(new_page(#{ size: vec2(300, 300) }), #{ keep_proportions: true }).translate_by(vec2(LEFT + 600, TOP + 650)));
restyled.add(write("symbol_ring, the moons", LEFT + 110, TOP + 1005, 22));
restyled.add(write("maze_glyphs, the letters", LEFT + 640, TOP + 1005, 22));
restyled.add(caption("write_line(moons.text(symbols), at, #{ style }): a whole style is every stroke's, a map is laid over each", TOP + 1070));
let moons = symbol_set("moons", #{ ink: INK });
for (style, i) in [[(), "its own"], [pen(RED), "style: pen(RED)"], [#{ color: RED }, "style: #{ color: RED }"]] {
	let settings = #{ type: #{ glyph_scale: 56.0, glyph_tracking: 0.5 } };
	if style[0] != () { settings.style = style[0]; }
	let x = LEFT + 20 + i * 340;
	restyled.add(write_line(moons.text([1, 2, 3]), vec2(x, TOP + 1150), settings));
	restyled.add(write(style[1], x, TOP + 1230, 20));
}
book.bind("appendix", restyled);

// The illustrations that take a set but drew it only in its own styles
// take glyph_style and restyle_set too: each here restyled, in the ink its
// set doesn't use.
let rest = sheet("symbol sets");
rest.add(subhead("every set restyled", TOP));
rest.add(caption("illustration(name, #{ restyle_set: true }).run(#{ ..., glyph_style }): each set's marks in glyph_style's pen,", TOP + 50));
rest.add(caption("here the ink the set's own style doesn't use (red for the letters and priests, near-black for the red ones)", TOP + 78));
let circle_maze = new_lock("restyled").add("l", "circular_maze_lock", #{ base: 27, seed: 3 }).run(#{ "l.text": symbols(27, "HEART") }).get("l.maze").value();
let sky = #{ periods: [5, 7, 8], sightings: [#{ date: [2, 12], houses: [2, 1, 5] }] };
for (shown, k) in [
	["orrery", #{ size: 320.0 }, #{ worlds: symbols(27, "ALMANAC").symbols() }, RED],
	["sigil", #{ size: 320.0 }, #{ word: symbols(27, "ARCANA").symbols() }, RED],
	["serpent", #{ width: 320.0, glyph_size: 22.0 }, #{ message: symbols(27, "IT SWALLOWS").symbols() }, INK],
	["spider_web", #{ size: 320.0, glyph_size: 26.0 }, #{ message: symbols(27, "WHAT THE SPIDER SPINS").symbols() }, INK],
	["circular_maze", #{ size: 320.0, glyph_size: 22.0 }, #{ maze: circle_maze }, INK],
	["steiner_wheels", #{ per_row: 3, size: 90.0, gap: 14.0 }, #{ points: [12, 0, 3, 0, 1, 4, 5, 7, 12, 10, 11, 1], symbol_set: symbol_set("priests") }, RED],
	["symbol_rows", #{ per_row: 5, size: 44.0 }, #{ symbols: [2, 6, 1, 0, 11, 4, 3, 2, 8, 1, 12, 5, 4, 0, 9] }, RED],
	["banded_disc", #{ size: 320.0 }, #{ inscription: "every two of them once never none never twice" }, RED],
	["star_sightings", #{ size: 320.0, splatter: 0 }, #{ sightings: sky }, INK],
] {
	let options = shown[1];
	options.restyle_set = true;
	let inputs = shown[2];
	inputs.glyph_style = #{ style: if shown[3] == RED { pen(RED) } else { LINE } };
	let drawn = illustration(shown[0], options).run(inputs)[0];
	let x = LEFT + (k % 3) * 340;
	let y = TOP + 115 + (k / 3) * 400;
	rest.add(drawn.size_to(new_page(#{ size: vec2(300, 300) }), #{ keep_proportions: true }).translate_by(vec2(x, y)));
	rest.add(write(shown[0], x, y + 330, 22));
}
book.bind("appendix", rest);

// The symbolics a canvas holds: canvas.add(symbolic) (alone, in an array or
// on another canvas) hands them on with their strokes, so the visual editor
// offers each one's symbols and set for a committed canvas. Its edit's
// symbolics, by their ids (made from the calls that drew them), draw them
// again where they were.
fn plate(set, at) {
	let c = new_canvas().add(new_rectangle(vec2(0, 0), 520, 300), global::LINE);
	c.add(write_at(set.text([0]), vec2(-170, -60), #{ type: #{ glyph_scale: 100.0 } }));
	c.add([
		write_at(set.text([1]), vec2(0, -60), #{ type: #{ glyph_scale: 100.0 } }),
		write_at(set.text([2]), vec2(170, -60), #{ type: #{ glyph_scale: 100.0 } }),
	]);
	let row = new_canvas().add(write_line(set.text([3, 4, 3]), vec2(-150, 100), #{ type: #{ glyph_scale: 70.0 } }));
	c.add(row);
	c.rotate_around(vec2(0, 0), -0.08).translate_by(at)
}
let held = sheet("symbol sets");
held.add(subhead("the symbolics a canvas holds", TOP));
held.add(caption("canvas.add(symbolic), canvas.add([symbolics]), canvas.add(canvas of symbolics): the canvas holds them, each", TOP + 50));
held.add(caption("with an id of its own, and canvas.commit_to_editor(name) offers its symbols and set to the visual editor", TOP + 84));
held.add(caption("as the script draws it: four symbolics ([0], [1], [2] and [3, 4, 3])", TOP + 170));
held.add(plate(stars, vec2(LEFT + 300, TOP + 380)).commit_to_editor("plate"));
held.add(caption("edits/showcase.json: \"held\": { \"symbolics\": { ID: { \"symbols\": [4] },", TOP + 600));
held.add(caption("ID: { \"symbols\": [1, 0], \"symbol_set\": \"moons\" } }, \"turn\": 6 }: the second and fourth drawn again where they were", TOP + 634));
held.add(plate(stars, vec2(LEFT + 300, TOP + 850)).commit_to_editor("held"));
book.bind("appendix", held);

// A journal's own brushes: brushes/NAME.yaml, a Darkly brush, nodes wired
// from the pen to the paint (the web editor's brush editor wires them).
// Styles draw with it by its name, and brush_names() has it beside the
// library's. The showcase's is a flat nib held at a slant.
let nibs = sheet("pens");
nibs.add(subhead("a journal's brushes", TOP));
nibs.add(caption("brushes/broad_nib.yaml, a Darkly brush called \"Broad Nib\": a flat nib held at a slant, broad one way, thin the", TOP + 50));
nibs.add(caption("other; new_brush_style(colour, \"Broad Nib\", #{ brush_size }) draws with it, at pressures from 0.1 to 1", TOP + 84));
let hand = new_handwriting_style();
let y = TOP + 170;
for (size, i) in [3.0, 6.0, 10.0] {
	let nib = new_brush_style(if i == 1 { RED } else { INK }, "Broad Nib", #{ brush_size: size, min_pressure: 0.1, max_pressure: 1.0, pressure_profile: "taper" });
	assert(nib.brush == "Broad Nib", "unexpected brush");
	nibs.add(write(`brush_size ${size.to_int()}`, LEFT, y, 22));
	nibs.add(wave(320, RIGHT, y, 40), new_style(nib, hand));
	y += 130;
}
nibs.add(caption("a circle, a star and a rectangle, the nib's slant the same whichever way the stroke runs", y));
y += 150;
nibs.add(new_circle(vec2(LEFT + 160, y), 100), new_style(new_brush_style(INK, "Broad Nib", #{ brush_size: 8 }), hand));
nibs.add(new_star(vec2(LEFT + 460, y), 100, 40, 5), new_style(new_brush_style(RED, "Broad Nib", #{ brush_size: 8 }), hand));
nibs.add(new_rectangle(vec2(LEFT + 790, y), 240, 160), new_style(new_brush_style(INK, "Broad Nib", #{ brush_size: 8 }), hand));
y += 200;
nibs.add(caption("writing in it: a style of new_brush_style(INK, \"Broad Nib\", #{ brush_size: 3 })", y));
let script = new_style(new_brush_style(INK, "Broad Nib", #{ brush_size: 3 }), hand);
nibs.add(write_line("Lorem ipsum dolor sit amet", vec2(LEFT, y + 90), #{ style: script, type: new_type_style(PLAIN, 56) }));
y += 170;
let names = brush_names();
assert("Broad Nib" in names && "Ink Pen" in names, "brush_names() should have the journal's and the library's");
nibs.add(caption(`brush_names(): the library's ${names.len() - 1} and the journal's own, ${names.len()} in all`, y));
book.bind("appendix", nibs);

// The library's own brushes, for scrolls that look real: pens that write
// as a scribe's would, each with its own way with ink and parchment.
let scribes = sheet("pens");
scribes.add(subhead("pens for scrolls", TOP));
scribes.add(caption("the library's brushes/iron_gall_quill.yaml and the rest: new_brush_style(colour, name, #{ brush_size }), here", TOP + 50));
scribes.add(caption("written at 2.5 with pressures from 0.35 to 0.85, and a wave at 8 tapering from 0.2 to 0.9", TOP + 84));
let hand = new_handwriting_style();
let y = TOP + 170;
for pen_of in [
	["Iron Gall Quill", "a slanted cut nib, its edge faintly bitten, its ink thin where the tooth stands proud"],
	["Crowquill", "a fine mapping pen: a hairline under a light hand, swelling only when pressed hard"],
	["Dry Reed", "a reed nearly dry: only the tooth's high spots take ink, until it's pressed harder"],
	["Feathered Ink", "ink wicking out along the paper's fibres into a faint, hairy halo round its line"],
	["Faded Ink", "old ink gone brown and patchy, each stroke faded its own amount, the page in blotches"],
] {
	let name = pen_of[0];
	scribes.add(write(name, LEFT, y, 24));
	scribes.add(write_in(pen_of[1], LEFT + 260, y, 18, CAPTION, PLAIN));
	let writing = new_style(new_brush_style(INK, name, #{ brush_size: 2.5, min_pressure: 0.35, max_pressure: 0.85 }), hand);
	scribes.add(write_line("Lorem ipsum dolor sit amet", vec2(LEFT, y + 80), #{ style: writing, type: new_type_style(PLAIN, 44) }));
	let stroke = new_style(new_brush_style(INK, name, #{ brush_size: 8, min_pressure: 0.2, max_pressure: 0.9, pressure_profile: "taper" }), hand);
	scribes.add(wave(720, RIGHT, y + 80, 50), stroke);
	y += 240;
}
book.bind("appendix", scribes);

// A wash for shading, gold leaf for capitals, and a burn for edges.
let finishing = sheet("pens");
finishing.add(subhead("washes, gilding and burns", TOP));
finishing.add(caption("Sepia Wash: a thin wash of sepia that pools dark at its rim as it dries, for shading a coast or a hill's", TOP + 50));
finishing.add(caption("flank: three strokes at 6, 10 and 14 laid side by side, and a coast shaded along its inside", TOP + 84));
let y = TOP + 190;
for (size, i) in [6.0, 10.0, 14.0] {
	let wash = new_style(new_brush_style(BARK, "Sepia Wash", #{ brush_size: size, min_pressure: 0.3, max_pressure: 0.8, pressure_profile: "taper" }), hand);
	finishing.add(new_line(vec2(LEFT + 20, y + i * 50), vec2(LEFT + 480, y + i * 50)), wash);
}
let coast = new_wave(vec2(LEFT + 560, y + 40), vec2(RIGHT - 20, y + 40), #{ amplitude: 30 });
finishing.add(coast.translate_by(vec2(0, 30)), new_style(new_brush_style(BARK, "Sepia Wash", #{ brush_size: 12, min_pressure: 0.3, max_pressure: 0.7, pressure_profile: "taper" }), hand));
finishing.add(coast, new_style(new_brush_style(INK, "Crowquill", #{ brush_size: 2.5 }), hand));
y += 220;
finishing.add(caption("Gilt: gold leaf burnished unevenly, bright where it caught the burnisher, dull where it didn't, with a", y));
finishing.add(caption("glint here and there: a capital in loche at brush_size 7, and a band at 16", y + 34));
let gilt = new_style(new_brush_style(GOLD, "Gilt", #{ brush_size: 7, min_pressure: 0.6, max_pressure: 0.9 }), hand);
finishing.add(write_in("R", LEFT + 60, y + 190, 220, gilt, LOCHE));
finishing.add(new_line(vec2(LEFT + 300, y + 190), vec2(RIGHT - 20, y + 190)), new_style(new_brush_style(GOLD, "Gilt", #{ brush_size: 16, min_pressure: 0.7, max_pressure: 0.9, pressure_profile: "constant" }), hand));
finishing.add(write_line("Lorem ipsum dolor sit amet", vec2(LEFT + 300, y + 280), #{ style: TEXT, type: new_type_style(PLAIN, 40) }));
y += 420;
finishing.add(caption("Scorch: a burn creeping in, brown at its ragged rim and charred black at its heart, building where it", y));
finishing.add(caption("dwells: along a page's edge at 50, and a hole burnt through at 40", y + 34));
let burn = |size| new_style(new_brush_style(BARK, "Scorch", #{ brush_size: size, min_pressure: 0.4, max_pressure: 1.0, pressure_profile: "taper" }), new_handwriting_style());
finishing.add(new_line(vec2(LEFT, y + 130), vec2(LEFT + 620, y + 130)), burn.call(50.0));
finishing.add(new_circle(vec2(RIGHT - 170, y + 140), 40), burn.call(40.0));
book.bind("appendix", finishing);

// Brushes that draw more than a line: each dab a shape the stroke strings
// together, or a colour that changes along it.
let ornament = sheet("pens");
ornament.add(subhead("ornamental brushes", TOP));
ornament.add(caption("Guilloche: an engraver's rosette stamped close along the stroke in outline only, its lobes weaving into", TOP + 50));
ornament.add(caption("a turned ribbon wherever the stroke bends: a line, a circle and a rectangle at 20, and a circle at 10", TOP + 84));
let y = TOP + 200;
let engraved = |size| new_style(new_brush_style(INK, "Guilloche", #{ brush_size: size, min_pressure: 0.85, max_pressure: 0.85, pressure_profile: "constant" }), new_handwriting_style());
ornament.add(new_line(vec2(LEFT + 20, y + 40), vec2(LEFT + 180, y + 40)), engraved.call(20.0));
ornament.add(new_circle(vec2(LEFT + 380, y + 40), 80), engraved.call(20.0));
ornament.add(new_rectangle(vec2(LEFT + 640, y + 40), 150, 150), engraved.call(20.0));
ornament.add(new_circle(vec2(RIGHT - 60, y + 40), 45), engraved.call(10.0));
y += 200;
ornament.add(caption("Star Trail: a path drawn in four-pointed stars of every size, some bright and some faint, with gaps", y));
ornament.add(caption("between: a comet's road at 22, and a constellation's ring at 12", y + 34));
let stars = |size| new_style(new_brush_style(INK, "Star Trail", #{ brush_size: size, min_pressure: 0.85, max_pressure: 0.85, pressure_profile: "constant" }), new_handwriting_style());
ornament.add(wave(LEFT + 20, LEFT + 640, y + 140, 120), stars.call(22.0));
ornament.add(new_circle(vec2(RIGHT - 150, y + 140), 100), stars.call(12.0));
y += 290;
ornament.add(caption("Thornline: a briar's stem that sprouts a thorn now and then, raked back on one side or the other: a", y));
ornament.add(caption("frame at 24, and a vine at 18", y + 34));
let briar = |size| new_style(new_brush_style(INK, "Thornline", #{ brush_size: size, min_pressure: 0.85, max_pressure: 0.85, pressure_profile: "constant" }), new_handwriting_style());
ornament.add(new_rectangle(vec2(LEFT + 200, y + 170), 360, 200), briar.call(24.0));
ornament.add(wave(LEFT + 480, RIGHT - 20, y + 170, 120), briar.call(18.0));
y += 330;
ornament.add(caption("Twisted Cord: strands laid slantwise over each other, lit along their middles: a cord at 18, a ring at 14", y));
let cord = |size| new_style(new_brush_style(BARK, "Twisted Cord", #{ brush_size: size, min_pressure: 0.85, max_pressure: 0.85, pressure_profile: "constant" }), new_handwriting_style());
ornament.add(new_line(vec2(LEFT + 20, y + 110), vec2(LEFT + 640, y + 110)), cord.call(18.0));
ornament.add(new_circle(vec2(RIGHT - 150, y + 110), 80), cord.call(14.0));
book.bind("appendix", ornament);

// Ink with a spell on it, and the ornamental brushes framing a map's
// cartouche together.
let spells = sheet("pens");
spells.add(subhead("enchanted ink", TOP));
spells.add(caption("Enchanted Ink: its colour drifting through the spectrum along each stroke and shimmering where the", TOP + 50));
spells.add(caption("page catches the light, with a faint glow about it: a ward's circle and line at 6, and writing at 2.5", TOP + 84));
let y = TOP + 230;
let warding = |size| new_style(new_brush_style(BLUE, "Enchanted Ink", #{ brush_size: size, min_pressure: 0.85, max_pressure: 0.85, pressure_profile: "constant" }), new_handwriting_style());
spells.add(new_circle(vec2(LEFT + 120, y), 100), warding.call(6.0));
spells.add(new_star(vec2(LEFT + 120, y), 90, 36, 5), warding.call(4.0));
spells.add(new_line(vec2(LEFT + 300, y - 60), vec2(RIGHT - 20, y - 60)), warding.call(6.0));
let spell = new_style(new_brush_style(BLUE, "Enchanted Ink", #{ brush_size: 2.5, min_pressure: 0.35, max_pressure: 0.85 }), new_handwriting_style());
spells.add(write_line("Lorem ipsum dolor sit amet", vec2(LEFT + 300, y + 20), #{ style: spell, type: new_type_style(PLAIN, 44) }));
spells.add(write_line("consectetur adipiscing elit", vec2(LEFT + 300, y + 90), #{ style: spell, type: new_type_style(PLAIN, 44) }));
y += 220;
spells.add(caption("together: a map's cartouche in a Twisted Cord at 14, inside a Guilloche at 12, a Thornline round it at 16,", y));
spells.add(caption("Star Trail stars over it at 10, its title in Iron Gall Quill and Gilt, and a Scorch at its corner", y + 34));
let centre = vec2(W / 2, y + 420);
spells.add(new_rectangle(centre, 860, 560), briar.call(16.0));
spells.add(new_rectangle(centre, 760, 460), engraved.call(12.0));
spells.add(new_rectangle(centre, 640, 340), cord.call(14.0));
spells.add(wave(centre.x - 260, centre.x + 260, centre.y - 100, 60), stars.call(10.0));
spells.add(write_in("R", centre.x - 230, centre.y + 20, 130, new_style(new_brush_style(GOLD, "Gilt", #{ brush_size: 5, min_pressure: 0.6, max_pressure: 0.9 }), new_handwriting_style()), LOCHE));
let title = new_style(new_brush_style(INK, "Iron Gall Quill", #{ brush_size: 3, min_pressure: 0.35, max_pressure: 0.85 }), new_handwriting_style());
spells.add(write_line("Lorem Ipsum", vec2(centre.x - 150, centre.y + 20), #{ style: title, type: new_type_style(PLAIN, 64) }));
spells.add(write_line("dolor sit amet", vec2(centre.x - 150, centre.y + 90), #{ style: title, type: new_type_style(PLAIN, 36) }));
spells.add(new_line(vec2(centre.x + 400, centre.y + 250), vec2(centre.x + 460, centre.y + 300)), burn.call(60.0));
book.bind("appendix", spells);

// The library's arcane brushes, each stranger than the last. A storm first:
// rain and lightning.
let storm = sheet("pens");
storm.add(subhead("a storm", TOP));
storm.add(caption("Driving Rain: slanting hairlines of every length and weight scattered along the stroke: eleven strokes", TOP + 50));
storm.add(caption("at brush_size 16, one close under another, make a sky of it", TOP + 84));
let steady = |name, colour, size| new_style(new_brush_style(colour, name, #{ brush_size: size, min_pressure: 0.85, max_pressure: 0.85, pressure_profile: "constant" }), new_handwriting_style());
let y = TOP + 160;
for row in 0..11 {
	storm.add(new_line(vec2(LEFT + 20, y + row * 27), vec2(RIGHT - 20, y + row * 27)), steady.call("Driving Rain", INK, 16.0));
}
y += 370;
storm.add(caption("Levin: lightning, crackling along the stroke in short crooked strikes that throw a longer fork now and", y));
storm.add(caption("then, with a pale glare about it: a bolt at 26, a line at 12, and writing at 7", y + 34));
let bolt = [vec2(LEFT + 120, y + 90), vec2(LEFT + 60, y + 250), vec2(LEFT + 190, y + 290), vec2(LEFT + 90, y + 470), vec2(LEFT + 230, y + 500), vec2(LEFT + 150, y + 680)];
for i in 1..bolt.len() {
	storm.add(new_line(bolt[i - 1], bolt[i]), steady.call("Levin", INK, 26.0));
}
storm.add(new_line(vec2(LEFT + 380, y + 140), vec2(RIGHT - 20, y + 140)), steady.call("Levin", INK, 12.0));
let struck = new_style(new_brush_style(INK, "Levin", #{ brush_size: 7, min_pressure: 0.35, max_pressure: 0.85 }), new_handwriting_style());
storm.add(write_line("Lorem ipsum dolor", vec2(LEFT + 380, y + 330), #{ style: struck, type: new_type_style(PLAIN, 64) }));
storm.add(write_line("sit amet", vec2(LEFT + 380, y + 450), #{ style: struck, type: new_type_style(PLAIN, 64) }));
book.bind("appendix", storm);

// Stars that mean harm, and the sheen they're awash in.
let cruel = sheet("pens");
cruel.add(subhead("cruel stars", TOP));
cruel.add(caption("Baleful Star: stars of eight needles, four long and four short, black at the heart, in a sheen that slides", TOP + 50));
cruel.add(caption("through an oil-slick's colours and differs star to star: a wave at 26, a ring at 14", TOP + 84));
let y = TOP + 240;
cruel.add(wave(LEFT + 20, LEFT + 620, y, 160), steady.call("Baleful Star", BLUE, 26.0));
cruel.add(new_circle(vec2(RIGHT - 160, y), 110), steady.call("Baleful Star", BLUE, 14.0));
y += 190;
cruel.add(caption("Witch Oil: a film all but black whose thin bright bands run through the spectrum, lying where they lie", y));
cruel.add(caption("on the page whatever stroke uncovers them: two strokes at 22 side by side, the bands going on between them", y + 34));
for row in 0..2 {
	cruel.add(new_line(vec2(LEFT + 60, y + 130 + row * 50), vec2(RIGHT - 60, y + 130 + row * 50)), steady.call("Witch Oil", BLUE, 22.0));
}
y += 290;
cruel.add(caption("together: a pool of Witch Oil, two rings and their middle at 24, ringed by Baleful Stars at 16", y));
let pool = vec2(W / 2, y + 280);
cruel.add(new_circle(pool, 10), steady.call("Witch Oil", BLUE, 24.0));
for r in [50.0, 105.0] {
	cruel.add(new_circle(pool, r), steady.call("Witch Oil", BLUE, 24.0));
}
cruel.add(new_circle(pool, 205), steady.call("Baleful Star", BLUE, 16.0));
book.bind("appendix", cruel);

// Blood: written in, running under the page, and tolling.
let blood = sheet("pens");
blood.add(subhead("sanguinations", TOP));
blood.add(caption("Sanguine: wet blood, pooling dark at its rim, beading now and then and darkening toward brown the longer", TOP + 50));
blood.add(caption("the stroke runs: writing at 2.5, and a line and a ring at 5", TOP + 84));
let y = TOP + 180;
let bled = new_style(new_brush_style(RED, "Sanguine", #{ brush_size: 2.5, min_pressure: 0.35, max_pressure: 0.85 }), new_handwriting_style());
blood.add(write_line("Lorem ipsum dolor sit amet", vec2(LEFT, y), #{ style: bled, type: new_type_style(PLAIN, 52) }));
blood.add(new_line(vec2(LEFT, y + 90), vec2(LEFT + 700, y + 90)), steady.call("Sanguine", RED, 5.0));
blood.add(new_circle(vec2(RIGHT - 110, y + 30), 80), steady.call("Sanguine", RED, 5.0));
y += 190;
blood.add(caption("Veinwork: lays nothing of its own down, only bares the vessels under the page, thick ones winding and", y));
blood.add(caption("capillaries between: four strokes at 30 side by side find the same vessels going on", y + 34));
for row in 0..4 {
	blood.add(new_line(vec2(LEFT + 60, y + 130 + row * 80), vec2(RIGHT - 60, y + 130 + row * 80)), steady.call("Veinwork", RED, 30.0));
}
y += 480;
blood.add(caption("Knell: a toll every little way along the stroke, each spreading in four rings that fade outward and cross", y));
blood.add(caption("the last toll's, its heart empty: a line at 30, a ring at 18", y + 34));
blood.add(new_line(vec2(LEFT + 100, y + 180), vec2(LEFT + 600, y + 180)), steady.call("Knell", RED, 30.0));
blood.add(new_circle(vec2(RIGHT - 160, y + 180), 90), steady.call("Knell", RED, 18.0));
book.bind("appendix", blood);

// Bones, a hand that unwrites, and a script nobody wrote.
let bones = sheet("pens");
bones.add(subhead("bones and unwriting", TOP));
bones.add(caption("Keybone: a spine with keys for ribs, each vertebra a key's bow, its shaft out to either side to the teeth", TOP + 50));
bones.add(caption("of its bit, every shaft snapped somewhere: a spine at 30, a ring at 20", TOP + 84));
let y = TOP + 230;
bones.add(wave(LEFT + 60, LEFT + 640, y, 60), steady.call("Keybone", INK, 30.0));
bones.add(new_circle(vec2(RIGHT - 150, y), 70), steady.call("Keybone", INK, 20.0));
y += 190;
bones.add(caption("Harrow: lays no ink down; drags what's written under it along the stroke in furrows, as claws would:", y));
bones.add(caption("three lines in the book's pen, then a wave of it at 14 through them", y + 34));
for row in 0..3 {
	bones.add(write_line("Lorem ipsum dolor sit amet, consectetur adipiscing", vec2(LEFT, y + 110 + row * 64), #{ style: TEXT, type: new_type_style(PLAIN, 40) }));
}
bones.add(wave(LEFT + 20, RIGHT - 20, y + 174, 150), steady.call("Harrow", INK, 14.0));
y += 340;
bones.add(caption("Glossolalia: writes a script of its own, a letter a dab: a lobed bowl opened on one side and a stave", y));
bones.add(caption("struck through at one of four angles, no two alike: three lines at 14, a ring at 10", y + 34));
for row in 0..3 {
	bones.add(new_line(vec2(LEFT + 20, y + 120 + row * 80), vec2(LEFT + 640, y + 120 + row * 80)), steady.call("Glossolalia", INK, 14.0));
}
bones.add(new_circle(vec2(RIGHT - 150, y + 200), 100), steady.call("Glossolalia", INK, 10.0));
book.bind("appendix", bones);

// The library's heavy darks. A rite drawn in a dry brush, claws, and a lock
// of pen lines.
let rite = sheet("pens");
rite.add(subhead("a rite", TOP));
rite.add(caption("Flying White: a loaded brush of stiff bristles: pressed hard, solid; lifting, the ink gives out bristle by", TOP + 50));
rite.add(caption("bristle and the stroke splits into streaks: a circle at 6 and its star at 5, tapering from 0.15 to 1, and strokes at 16", TOP + 84));
let dry = |colour, size| new_style(new_brush_style(colour, "Flying White", #{ brush_size: size, min_pressure: 0.15, max_pressure: 1.0, pressure_profile: "taper" }), new_handwriting_style());
let hub = vec2(LEFT + 250, TOP + 370);
rite.add(new_circle(hub, 200), dry.call(RED, 6.0));
rite.add(new_circle(hub, 168), dry.call(RED, 2.5));
for i in 0..5 {
	let a = -PI() / 2 + i * 4 * PI() / 5;
	let b = -PI() / 2 + (i + 1) * 4 * PI() / 5;
	rite.add(new_line(hub + vec2(a.cos(), a.sin()) * 158, hub + vec2(b.cos(), b.sin()) * 158), dry.call(RED, 5.0));
}
rite.add(wave(LEFT + 540, RIGHT - 20, TOP + 280, 150), dry.call(INK, 16.0));
rite.add(new_line(vec2(LEFT + 540, TOP + 470), vec2(RIGHT - 20, TOP + 470)), dry.call(INK, 16.0));
let y = TOP + 640;
rite.add(caption("Rend: claws: gouges side by side, unevenly spaced and ragged, each biting to its own depth, so they give", y));
rite.add(caption("out one after another as the hand lifts: three rakes at 26, tapering from 0.1 to 1", y + 34));
let claw = new_style(new_brush_style(INK, "Rend", #{ brush_size: 26, min_pressure: 0.1, max_pressure: 1.0, pressure_profile: "taper" }), new_handwriting_style());
rite.add(new_line(vec2(LEFT + 20, y + 190), vec2(LEFT + 420, y + 110)), claw);
rite.add(new_line(vec2(LEFT + 330, y + 250), vec2(LEFT + 760, y + 130)), claw);
rite.add(new_line(vec2(LEFT + 640, y + 230), vec2(RIGHT - 20, y + 150)), claw);
y += 330;
rite.add(caption("Strands: a lock of pen lines drawn at once, of several weights, wavering, skipping where the pen did and", y));
rite.add(caption("drawing together to a point as the hand lifts: two locks at 22, tapering from 0.1 to 1", y + 34));
let lock = new_style(new_brush_style(INK, "Strands", #{ brush_size: 22, min_pressure: 0.1, max_pressure: 1.0, pressure_profile: "taper" }), new_handwriting_style());
rite.add(wave(LEFT + 20, RIGHT - 20, y + 130, 90), lock);
rite.add(wave(LEFT + 20, RIGHT - 20, y + 215, 90), lock);
book.bind("appendix", rite);

// A thing with its hackles up.
let harm = sheet("pens");
harm.add(subhead("hackles", TOP));
harm.add(caption("Horrid: a solid dark, ragged at the edge, with fine spines of every length and lean standing out of it on", TOP + 50));
harm.add(caption("both sides, close as hackles: a stroke at 30 tapering from 0.2 to 1, a ring at 24, and a frame at 14", TOP + 84));
let steady = |name, colour, size| new_style(new_brush_style(colour, name, #{ brush_size: size, min_pressure: 0.85, max_pressure: 0.85, pressure_profile: "constant" }), new_handwriting_style());
let y = TOP + 250;
harm.add(wave(LEFT + 20, LEFT + 640, y, 90), new_style(new_brush_style(INK, "Horrid", #{ brush_size: 30, min_pressure: 0.2, max_pressure: 1.0, pressure_profile: "taper" }), new_handwriting_style()));
harm.add(new_circle(vec2(RIGHT - 150, y), 80), steady.call("Horrid", INK, 24.0));
harm.add(new_rectangle(vec2(W / 2, y + 420), 860, 380), steady.call("Horrid", INK, 14.0));
harm.add(write_line("Lorem ipsum dolor sit amet", vec2(LEFT + 150, y + 420), #{ style: new_style(new_brush_style(RED, "Flying White", #{ brush_size: 3, min_pressure: 0.3, max_pressure: 1.0, pressure_profile: "taper" }), new_handwriting_style()), type: new_type_style(PLAIN, 60) }));
book.bind("appendix", harm);

// The library's gothic brushes: a velvet black, a blackletter blade, gauze,
// char coming apart, and an etcher's needle; and Balefire, which burns.
let gothic = sheet("pens");
gothic.add(subhead("gothic", TOP));
gothic.add(caption("each a stroke tapering from 0.1 to 1, and writing: Mezzotint at 26, a velvet black breaking into grain at its", TOP + 50));
gothic.add(caption("edge; Fraktur at 9, a square-cut blade held at a slant; Shroud at 30, black gauze in folds; Cinder at 20,", TOP + 84));
gothic.add(caption("char shedding flakes up the page; Drypoint at 12, a needle's line with its burr; Balefire at 26, tongues of flame", TOP + 118));
let y = TOP + 230;
for b in [["Mezzotint", 26.0, 8.0], ["Fraktur", 9.0, 4.0], ["Shroud", 30.0, 9.0], ["Cinder", 20.0, 6.0], ["Drypoint", 12.0, 5.0], ["Balefire", 26.0, 8.0]] {
	gothic.add(write(b[0], LEFT, y - 60, 22));
	gothic.add(wave(LEFT + 20, LEFT + 520, y + 20, 70), new_style(new_brush_style(INK, b[0], #{ brush_size: b[1], min_pressure: 0.1, max_pressure: 1.0, pressure_profile: "taper" }), new_handwriting_style()));
	gothic.add(write_line("Lorem ipsum", vec2(LEFT + 580, y + 20), #{ style: new_style(new_brush_style(INK, b[0], #{ brush_size: b[2], min_pressure: 0.35, max_pressure: 0.9 }), new_handwriting_style()), type: new_type_style(PLAIN, 72) }));
	y += 185;
}
book.bind("appendix", gothic);

// More puzzle locks, each locked and unlocked: two routes through a grid
// (a knight's tour and a turning grille, each drawn beside its row), a
// strip wound on a rod, marks (Morse's and Bacon's), and keyed ciphers
// (autokey, homophones, a straddling checkerboard, the trifid's cube and
// Chaocipher's two wheels).
// Each row: the lock's name, two lines saying what it does, the lock, its
// inputs, the value to write (its name, or a function writing the result
// out), and the input unlocking gives back. Gives the rows drawn, and
// each one's result.
let lock_rows = |rows| {
	let drawn = new_canvas();
	let results = [];
	let y = TOP + 120;
	for row in rows {
		let result = row[2].run(row[3]);
		assert(row[2].unlock(result).text(row[5]) == row[3][row[5]].text(), `${row[0]} should unlock`);
		drawn.add(write_in(row[0], LEFT, y, 26, HEADING, PLAIN));
		drawn.add(caption(row[1][0], y + 40)).add(caption(row[1][1], y + 74));
		let said = if type_of(row[4]) == "string" { result.text(row[4]) } else { row[4].call(result) };
		drawn.add(write(said, LEFT + 40, y + 116, 22));
		results.push(result);
		y += 230;
	}
	#{ canvas: drawn, results: results }
};

let routes = sheet("locks");
routes.add(subhead("routes and marks", TOP));
routes.add(caption("new_lock(name).add(part, lock type, options), run and unlocked", TOP + 50));
let shown = lock_rows.call([
	["knights_tour", ["size 5, seed 3: THE HOUNDS RUN AT NIGHT written along a knight's", "tour, read by rows; the tour (k.tour, a KnightsTour), from red"],
		new_lock("tour").add("k", "knights_tour", #{ base: 27, size: 5, seed: 3 }), #{ "k.plain_text": symbols(27, "THE HOUNDS RUN AT NIGHT") }, "k.cipher_text", "k.plain_text"],
	["turning_grille", ["size 4, seed 1: TURN THE PLATE written through the holes, turned", "and on; the grille (g.grille, a TurningGrille) as it first lies"],
		new_lock("grille").add("g", "turning_grille", #{ base: 27, size: 4, seed: 1 }), #{ "g.plain_text": symbols(27, "TURN THE PLATE") }, "g.cipher_text", "g.plain_text"],
	["scytale", ["faces 3: BLADES IN THE NIGHT written along a rod a face at a time, then read", "along the strip wound round it"],
		new_lock("rod").add("s", "scytale", #{ base: 27, faces: 3 }), #{ "s.plain_text": symbols(27, "BLADES IN THE NIGHT") }, "s.cipher_text", "s.plain_text"],
	["morse_code", ["SOS AT DAWN as marks in base 3, 0 a gap, 1 a dot, 2 a dash, each gap written", "here as a space: each code ended by a gap, a space a gap alone"],
		new_lock("morse").add("m", "morse_code"), #{ "m.plain_text": symbols(27, "SOS AT DAWN") }, |r| r.get("m.marks").symbols().reduce(|said, m| said + (if m == 0 { " " } else { `${m}` }), ""), "m.plain_text"],
	["baconian", ["kinds 2, base 26: BACON as five marks a letter, its number in base 2 (grouped", "here in fives), for a cover text to hide in two founts"],
		new_lock("bacon").add("b", "baconian", #{ base: 26 }), #{ "b.plain_text": symbols(26, "BACON") }, |r| r.get("b.marks").symbols().reduce(|said, m, k| said + (if k > 0 && k % 5 == 0 { " " } else { "" }) + m, ""), "b.plain_text"],
]);
routes.add(shown.canvas);
// The knight's tour: its board, the knight's way square to square.
let tour = shown.results[0].get("k.tour").value();
let size = tour.size;
let cell = 32.0;
let corner = vec2(RIGHT - size * cell, TOP + 104);
let centre = |square| corner + vec2((square % size) * cell + cell / 2.0, (square / size) * cell + cell / 2.0);
for k in 0..=size {
	routes.add(new_line(corner + vec2(k * cell, 0), corner + vec2(k * cell, size * cell)), CAPTION);
	routes.add(new_line(corner + vec2(0, k * cell), corner + vec2(size * cell, k * cell)), CAPTION);
}
routes.add(new_polyline(tour.squares.map(|s| centre.call(s))), TEXT);
routes.add(new_circle(centre.call(tour.squares[0]), 5), CAPTION);
// The grille: its plate, the holes cut, in a pen that doesn't taper off
// at the corners.
let grille = shown.results[1].get("g.grille").value();
let size = grille.size;
let corner = vec2(RIGHT - size * cell, TOP + 344);
let cut = |colour| new_style(new_brush_style(colour, "Ink Pen", #{ brush_size: 1.6, min_pressure: 0.6, max_pressure: 0.6, pressure_profile: "constant" }), new_handwriting_style());
routes.add(new_rectangle(corner + vec2(size, size) * cell / 2.0, size * cell + 12, size * cell + 12), cut.call(INK));
for hole in grille.holes {
	let hole = new_rectangle(corner + vec2((hole % size) * cell + cell / 2.0, (hole / size) * cell + cell / 2.0), cell - 8, cell - 8);
	routes.add(hole, cut.call(RED)).add(hole.hatch(3.0), cut.call(RED));
}
book.bind("appendix", routes);

let keyed = sheet("locks");
keyed.add(subhead("keyed ciphers", TOP));
keyed.add(caption("new_lock(name).add(part, lock type, options), run and unlocked", TOP + 50));
let shown = lock_rows.call([
	["autokey", ["primer QUEENLY, base 26: ATTACKATDAWN shifted by the primer and then by", "the text itself"],
		new_lock("auto").add("a", "autokey", #{ base: 26 }), #{ "a.plain_text": symbols(26, "ATTACKATDAWN"), "a.key": symbols(26, "QUEENLY") }, "a.cipher_text", "a.plain_text"],
	["homophonic", ["digits 2, seed 5: THE WATER IS STILL, each symbol one of its numbers, as many as", "it's common, written as digits (h.table, a Homophones, the key)"],
		new_lock("homo").add("h", "homophonic", #{ seed: 5 }), #{ "h.plain_text": symbols(27, "THE WATER IS STILL") }, "h.cipher_text", "h.plain_text"],
	["straddling_checkerboard", ["key ESTONIAR, base 26, blanks 2 and 6: ATTACK as digits, the top row's", "letters a digit each, the rows below' two"],
		new_lock("board").add("c", "straddling_checkerboard", #{ base: 26 }), #{ "c.plain_text": symbols(26, "ATTACK"), "c.key": symbols(26, "ESTONIAR") }, "c.cipher_text", "c.plain_text"],
	["trifid", ["key OBSIDIAN, period 5: THREE STONES, each symbol a square, a row and a", "column of the cube, mixed five at a time"],
		new_lock("cube").add("t", "trifid"), #{ "t.plain_text": symbols(27, "THREE STONES"), "t.key": symbols(27, "OBSIDIAN") }, "t.cipher_text", "t.plain_text"],
	["chaocipher", ["Rubin's wheels, base 26: WELLDONEISBETTERTHANWELLSAID found on the right wheel,", "the left's written, and both wheels stirred after every symbol"],
		new_lock("wheels").add("c", "chaocipher"), #{ "c.plain_text": symbols(26, "WELLDONEISBETTERTHANWELLSAID"), "c.left": symbols(26, "HXUCZVAMDSLKPEFJRIGTWOBNYQ"), "c.right": symbols(26, "PTLNBQDEOYSFAVZKGJRIHWXUMC") }, "c.cipher_text", "c.plain_text"],
]);
keyed.add(shown.canvas);
book.bind("appendix", keyed);

// The library's drawing helpers, lib/shapes, lib/engraving, lib/gothic
// and lib/leaves: what the gothic samples' pages are drawn with, for any
// journal to import.
import "lib/shapes" as shapes;
import "lib/engraving" as engraving;
import "lib/gothic" as gothic;
import "lib/leaves" as leaves;

let drawn = sheet("files");
drawn.add(subhead("shapes", TOP));
drawn.add(caption("import \"lib/shapes\" as shapes: arrays from a function (steps, times), curves, arcs, ellipses and whorls", TOP + 50));
drawn.add(caption("as points, closed shapes wound one way (closed), tubes and slivers, and the arches, lancets and foils of tracery", TOP + 78));
let y = TOP + 250;
let limb = new_tube([vec2(LEFT + 10, y + 60), vec2(LEFT + 70, y - 30), vec2(LEFT + 160, y - 70)], [34.0, 22.0, 6.0]);
drawn.add(engraving::mass(limb, shapes::sliver([vec2(LEFT + 34, y + 28), vec2(LEFT + 72, y - 20), vec2(LEFT + 124, y - 46)], 5.0), INK, 1.2));
drawn.add(shapes::shape(shapes::foil_points(vec2(LEFT + 320, y), 80.0, 4, 0.35, 0.0)), LINE);
drawn.add(shapes::shape(shapes::foil_points(vec2(LEFT + 320, y), 40.0, 3, 0.35, 0.0)), CAPTION);
let foot = vec2(LEFT + 520, y + 80);
drawn.add(shapes::shape(shapes::lancet_points(foot, 110.0, 100.0, 1.0)), LINE);
drawn.add(new_polyline(shapes::arch_order(foot + vec2(-55, -100), foot + vec2(55, -100), 1.0, 14.0, 18)), CAPTION);
drawn.add(new_polyline(shapes::whorl_points(vec2(LEFT + 720, y), 6.0, 80.0, 3.0, 1.0, 0.0)), LINE);
drawn.add(new_polyline((0..=40).map(|j| vec2(LEFT + 850 + j * 4.0, y + 40.0 * (j * 0.3).sin()))), LINE);
for label in [["tube, sliver", 0], ["foil_points", 250], ["lancet_points,", 450], ["whorl_points", 650], ["steps", 850]] {
	drawn.add(write_in(label[0], LEFT + label[1], y + 140, 22, CAPTION, PLAIN));
}
drawn.add(write_in("arch_order", LEFT + 450, y + 168, 22, CAPTION, PLAIN));

drawn.add(subhead("engraving", TOP + 470));
drawn.add(caption("import \"lib/engraving\" as engraving: shapes massed in an ink, holes left bare (mass, dark, velvet), and", TOP + 520));
drawn.add(caption("black water: level lines laid so close they close up, the moon's road (moon_road) left bare in it", TOP + 548));
let y = TOP + 720;
let pool = shapes::closed(shapes::ellipse_points(vec2(LEFT + 190, y), 190.0, 80.0, 80));
drawn.add(engraving::black_water(pool, engraving::moon_road(LEFT + 190.0, y - 70.0, y + 70.0, 36.0, 5), INK));
let rock = shapes::closed(shapes::loop_curve([vec2(LEFT + 430, y + 70), vec2(LEFT + 460, y - 40), vec2(LEFT + 540, y - 80), vec2(LEFT + 620, y - 20), vec2(LEFT + 640, y + 70)], 8));
let cracks = new_path().append(shapes::sliver([vec2(LEFT + 470, y + 40), vec2(LEFT + 500, y - 10), vec2(LEFT + 550, y - 50)], 6.0))
	.append(shapes::sliver([vec2(LEFT + 560, y + 50), vec2(LEFT + 590, y), vec2(LEFT + 610, y - 20)], 4.0));
drawn.add(engraving::mass(rock, cracks, INK, 1.4));
drawn.add(engraving::velvet(shapes::closed(shapes::lancet_points(vec2(LEFT + 780, y + 80), 100.0, 90.0, 1.0)), INK, 3.0));
drawn.add(engraving::dark(shapes::closed(shapes::ellipse_points(vec2(LEFT + 940, y), 50.0, 50.0, 40)), RED, 3.0));
for label in [["black_water,", 80], ["mass", 480], ["velvet", 740], ["dark", 910]] {
	drawn.add(write_in(label[0], LEFT + label[1], y + 140, 22, CAPTION, PLAIN));
}
drawn.add(write_in("moon_road", LEFT + 80, y + 168, 22, CAPTION, PLAIN));

drawn.add(subhead("functional helpers", TOP + 960));
drawn.add(caption("(0..=n).map(f): f(0) to f(n); (0..n).map(f): f(0) to f(n - 1), points along a span or round a loop;", TOP + 1010));
drawn.add(caption("shapes::polar(a), the unit vec at angle a; shapes::reversed(points), a copy backwards; shapes::behind(path,", TOP + 1038));
drawn.add(caption("solid), what of a path shows behind a solid; shapes::cell_centre(n, cols, centre, cell), the middle of a grid's cell n", TOP + 1066));
let y = TOP + 1170;
let ring = (0..12).map(|k| vec2(LEFT + 150, y) + shapes::polar(2.0 * PI() * k / 12.0) * 60.0);
for p in ring { drawn.add(new_circle(p, 6.0), LINE); }
let solid = shapes::closed(shapes::ellipse_points(vec2(LEFT + 480, y), 50.0, 50.0, 40));
let rays = new_path();
for k in 0..9 { rays.append(new_line(vec2(LEFT + 320 + k * 40, y - 66), vec2(LEFT + 320 + k * 40, y + 66))); }
drawn.add(shapes::behind(rays, solid), LINE).add(solid, CAPTION);
for n in 0..9 { drawn.add(write_in(`${n}`, 0, 0, 24, TEXT, PLAIN).translate_by(shapes::cell_centre(n, 3, vec2(LEFT + 800, y), 50.0) - vec2(6, 0))); }
for label in [["times, polar", 70], ["behind", 440], ["cell_centre", 740]] {
	drawn.add(write_in(label[0], LEFT + label[1], y + 104, 22, CAPTION, PLAIN));
}
book.bind("appendix", drawn);

let figures = sheet("files");
figures.add(subhead("gothic figures", TOP));
figures.add(caption("import \"lib/gothic\" as gothic: headstones, bare trees, rooks, reeds, a star that watches, looking-glasses,", TOP + 50));
figures.add(caption("swords and knives of black glass: outlines as closed shapes to mass, and what's drawn in the ink it's given", TOP + 78));
let y = TOP + 300;
for (kind, k) in ["round", "gothic", "shoulder", "cross"] {
	let foot = vec2(LEFT + 50 + k * 110, y + 60);
	figures.add(shapes::shape(gothic::headstone(foot, 80.0, 150.0, kind, (k - 1.5) * 0.04)), LINE);
	figures.add(write_in(kind, foot.x - 36, y + 100, 20, CAPTION, PLAIN));
}
figures.add(engraving::mass(gothic::rook(vec2(LEFT + 560, y - 70), 140.0, 0.5, 0.1), new_path(), INK, 1.2));
figures.add(engraving::mass(gothic::perched_rook(vec2(LEFT + 560, y + 60), 90.0, 1.0), new_path(), INK, 1.2));
figures.add(new_line(vec2(LEFT + 500, y + 60), vec2(LEFT + 640, y + 60)), LINE);
figures.add(gothic::watcher(vec2(LEFT + 760, y - 20), 26.0, 4, INK));
let glass = gothic::looking_glass(vec2(LEFT + 930, y - 10), 50.0, 70.0, INK, #{ width: 26.0, crest: false, drop: false });
figures.add(glass.canvas);
figures.add(gothic::glints(glass.glass, vec2(LEFT + 930, y - 10), 45.0, RED));
for label in [["headstone", 140], ["rook, perched_rook", 480], ["watcher", 720], ["looking_glass, glints", 820]] {
	figures.add(write_in(label[0], LEFT + label[1], y + 134, 22, CAPTION, PLAIN));
}
let y = TOP + 660;
let tree = gothic::bare_tree(vec2(LEFT + 130, y + 100), -PI() / 2.0, 110.0, 16.0, 3, 7);
let limbs = new_path();
for l in tree.limbs { limbs.append(shapes::shape(l)); }
figures.add(engraving::mass(limbs, new_path(), INK, 1.2));
for t in tree.twigs { figures.add(new_curve(t[0]), LINE); }
figures.add(engraving::mass(gothic::reeds(y + 100, LEFT + 300, LEFT + 520, 130.0, 16, 3), new_path(), INK, 1.0));
let steel = gothic::sword(vec2(LEFT + 640, y + 20), vec2(RIGHT - 20, y - 60), 22.0, INK);
let black = gothic::sword(vec2(LEFT + 640, y + 90), vec2(RIGHT - 20, y + 10), 22.0, INK, #{ black: true });
figures.add(steel.canvas).add(black.canvas);
for label in [["bare_tree", 70], ["reeds", 370], ["sword, black: true", 640]] {
	figures.add(write_in(label[0], LEFT + label[1], y + 140, 22, CAPTION, PLAIN));
}
let y = TOP + 890;
figures.add(gothic::glass_knife(vec2(LEFT + 60, y), vec2(LEFT + 400, y - 30), 34.0, 90.0, 2, INK).canvas);
figures.add(gothic::backwards("LOREM IPSUM", vec2(LEFT + 720, y - 10), leaves::figures_hand(36.0, INK)));
for label in [["glass_knife", 140], ["backwards, as a glass shows it", 560]] {
	figures.add(write_in(label[0], LEFT + label[1], y + 60, 22, CAPTION, PLAIN));
}

figures.add(subhead("leaves", TOP + 1010));
figures.add(caption("import \"lib/leaves\" as leaves: leaf(name, seed) ages a page, bind walls it with an account; notes, centred", TOP + 1060));
figures.add(caption("text, and the hands: the account's (wall_hand), notes (note_hand), figures, headings (title_hand), carved", TOP + 1088));
let y = TOP + 1170;
figures.add(leaves::note("Lorem ipsum dolor sit amet.", vec2(LEFT, y - 30), 300, #{ ink: RED, size: 30, turn: -0.03 }).canvas);
figures.add(leaves::centred("lorem ipsum", vec2(LEFT + 470, y), leaves::wall_hand(30.0, INK)));
figures.add(leaves::centred("LOREM", vec2(LEFT + 690, y), leaves::title_hand(40.0, INK)));
figures.add(leaves::centred("IPSUM", vec2(LEFT + 880, y), leaves::carved_hand(36.0, INK)));
for label in [["note", 60], ["centred, wall_hand", 360], ["title_hand", 620], ["carved_hand", 820]] {
	figures.add(write_in(label[0], LEFT + label[1], y + 90, 22, CAPTION, PLAIN));
}
book.bind("appendix", figures);

// A leaf aged and walled as leaves::bind does it, ribbons of writing, and
// what the night almanac brought into the library: shapes::ring,
// shapes::offset and plates::construction.
let aged = sheet("files");
aged.add(subhead("leaves, aged", TOP));
aged.add(caption("leaves::leaf(name, seed, o): stains (tea), foxing (fox), a fold (fold: \"down\" or \"across\"), tide-lines (tide)", TOP + 50));
aged.add(caption("and burnt edges (burn); place and jot keep the wall off what's put on it; wall (density) walls it, as bind does", TOP + 78));
let leaf = leaves::leaf("sample", 9, #{ size: vec2(460, 600), fold: "down", tide: 1, burn: 0.6, foxing: 70, stains: 2 });
let at = vec2(230, 230);
leaves::place(leaf, new_canvas().add(new_circle(at, 80.0), LINE).add(new_polygon(at, 66, 5, #{ step: 2 }), CAPTION), 10);
leaves::jot(leaf, "Lorem ipsum dolor sit amet.", vec2(70, 450), 300, #{ ink: RED, size: 28, turn: -0.02 });
let walled = leaves::wall(content("lorem"), new_rectangle(leaf.size / 2.0, 420, 560), leaf.avoid, leaves::wall_hand(14.0, INK));
aged.add(new_canvas().add(leaf.under).add(walled).add(leaf.figures).add(leaf.over).translate_by(vec2(LEFT, TOP + 140)));
let band = leaves::ribbon([vec2(LEFT + 540, TOP + 250), vec2(LEFT + 680, TOP + 190), vec2(LEFT + 830, TOP + 260), vec2(RIGHT - 20, TOP + 200)], 46.0,
	"lorem ipsum dolor sit amet", leaves::wall_hand(24.0, INK), INK);
aged.add(band.canvas);
let spine = shapes::curve([vec2(LEFT + 540, TOP + 520), vec2(LEFT + 610, TOP + 450), vec2(LEFT + 680, TOP + 540), vec2(LEFT + 750, TOP + 470)], 10);
aged.add(new_polyline(spine), LINE);
for d in [-24.0, -12.0, 12.0, 24.0] { aged.add(new_polyline(shapes::offset(spine, d)), CAPTION); }
aged.add(engraving::dark(shapes::ring(vec2(LEFT + 820, TOP + 490), 34.0, 50.0), RED, 3.0));
aged.add(engraving::dark(shapes::ring(vec2(LEFT + 820, TOP + 490), 0.0, 14.0), INK, 3.0));
let heart = vec2(LEFT + 955, TOP + 490);
aged.add(plates::construction(heart, 70, 56, INK, #{ weight: 3.0 }));
aged.add(new_circle(heart, 36.0), LINE);
for label in [["leaf, place, jot, wall", LEFT + 100, TOP + 790], ["ribbon", LEFT + 720, TOP + 330], ["offset", LEFT + 600, TOP + 650], ["ring", LEFT + 800, TOP + 650], ["construction", LEFT + 890, TOP + 650]] {
	aged.add(write_in(label[0], label[1], label[2], 22, CAPTION, PLAIN));
}

aged.add(subhead("joined and shaded", TOP + 880));
aged.add(caption("shapes::join(items): one path of a list of paths, as times, steps and map give them; engraving::shade(region,", TOP + 930));
aged.add(caption("gap, o): a shape hatched as path.hatch hatches it, its lit side (lit, a vec toward the light) left bare", TOP + 958));
let y = TOP + 1110;
let hub = vec2(LEFT + 150, y);
aged.add(shapes::join((0..16).map(|k| new_line(hub + shapes::polar(k * PI() / 8.0) * 30, hub + shapes::polar(k * PI() / 8.0) * (64 + 10 * (k % 2))))), LINE);
let orb = shapes::closed(shapes::ellipse_points(vec2(LEFT + 450, y), 70.0, 70.0, 60));
aged.add(orb, LINE).add(engraving::shade(orb, 3.0, #{ angle: [0.8], lit: vec2(-26, -20) }), CAPTION);
let door = shapes::closed(shapes::lancet_points(vec2(LEFT + 750, y + 80), 110.0, 90.0, 1.0));
aged.add(door, LINE).add(engraving::shade(door, 4.0, #{ angle: [1.2], roughness: 0.6, lit: vec2(-36, 0) }), CAPTION);
for label in [["join, times, polar", LEFT + 60], ["shade, lit from the top left", LEFT + 330], ["shade, lit from the left", LEFT + 650]] {
	aged.add(write_in(label[0], label[1], y + 120, 22, CAPTION, PLAIN));
}
book.bind("appendix", aged);

// Trees woven into ribbons that carry text, art::ribbons: over and under
// in turn, branches joining their trunks, the text only where nothing
// passes over it.
let woven = sheet("art");
woven.add(subhead("woven ribbons", TOP));
woven.add(caption("art::ribbons(trees, width, settings): each tree (points, edges, as spanning_tree gives them) a trunk and branches,", TOP + 50));
woven.add(caption("woven over and under the others in turn, its text along them only where nothing passes over it", TOP + 78));
// A ribbon's lines and rules in an ink, then its text.
fn draw_ribbon(canvas, r, ink) {
	canvas.add(r, #{ lines: pen(ink), rules: new_style(new_brush_style(ink, "Ink Pen", #{ brush_size: 1.0 }), new_handwriting_style()) }).add(r.text);
}
let wave_points = [vec2(140, 470), vec2(330, 400), vec2(520, 500), vec2(720, 410), vec2(900, 500), vec2(1070, 430), vec2(600, 640)];
let zigzag_points = [vec2(170, 360), vec2(330, 600), vec2(500, 370), vec2(690, 610), vec2(870, 370), vec2(1050, 600), vec2(780, 680)];
let chain = [[0, 1], [1, 2], [2, 3], [3, 4], [4, 5]];
let pair = art::ribbons([
	#{ points: wave_points, edges: chain + [[2, 6]], text: LOREM, style: pen(INK) },
	#{ points: zigzag_points, edges: chain + [[3, 6]], text: LOREM, style: pen(RED) },
], 44, #{ type: #{ glyphset: PLAIN }, seed: 1 });
draw_ribbon(woven, pair[0], INK);
draw_ribbon(woven, pair[1], RED);
woven.add(write_in("swallowtail ends, by default; a branch joins its trunk, its text running out from there", LEFT + 60, TOP + 540, 22, CAPTION, PLAIN));

let y = TOP + 610;
woven.add(caption("#{ ends: \"pointed\", repeat: true }", y));
woven.add(caption("#{ ends: \"cut\", upright: false, flip: true }", y).translate_by(vec2(520, 0)));
// A loop nearly closed, and a ribbon across it, from (x, y).
fn loop_points(x, y) { [vec2(x + 40, y + 100), vec2(x + 240, y + 70), vec2(x + 440, y + 120), vec2(x + 400, y + 290), vec2(x + 200, y + 330), vec2(x + 60, y + 260)] }
fn cross_points(x, y) { [vec2(x + 60, y + 340), vec2(x + 140, y + 190), vec2(x + 260, y + 90), vec2(x + 380, y + 210), vec2(x + 420, y + 340)] }
let loose = [[0, 1], [1, 2], [2, 3], [3, 4], [4, 5]];
let span = [[0, 1], [1, 2], [2, 3], [3, 4]];
let repeated = art::ribbons([
	#{ points: loop_points(LEFT, y), edges: loose, text: "lorem ipsum", style: pen(INK) },
	#{ points: cross_points(LEFT, y), edges: span, text: "dolor sit amet", style: pen(RED) },
], 34, #{ type: #{ glyphset: PLAIN }, ends: "pointed", repeat: true, seed: 2 });
draw_ribbon(woven, repeated[0], INK);
draw_ribbon(woven, repeated[1], RED);
let cut = art::ribbons([
	#{ points: loop_points(LEFT + 520, y), edges: loose, text: LOREM, style: pen(INK) },
	#{ points: cross_points(LEFT + 520, y), edges: span, text: LOREM, style: pen(RED) },
], 34, #{ type: #{ glyphset: PLAIN }, ends: "cut", upright: false, flip: true, seed: 3 });
draw_ribbon(woven, cut[0], INK);
draw_ribbon(woven, cut[1], RED);

// A wall of text kept off a ribbon by its outline.
let y = TOP + 1000;
woven.add(caption("avoid.add_region(r.outline): a wall of text kept off the ribbon's band; r.unplaced, what didn't fit", y));
let band = art::ribbons([#{ points: [vec2(LEFT + 20, y + 220), vec2(LEFT + 380, y + 90), vec2(LEFT + 640, y + 190), vec2(RIGHT - 20, y + 80)], edges: [[0, 1], [1, 2], [2, 3]], text: "lorem ipsum dolor sit amet", style: pen(RED) }], 40, #{ type: #{ glyphset: PLAIN }, seed: 4 })[0];
let off_band = new_avoidance_tree().add_region(band.outline);
let wall = new_textbox(#{ center: vec2((LEFT + RIGHT) / 2, y + 150), width: RIGHT - LEFT, height: 200, type: #{ glyph_scale: 14 }, paragraph: new_paragraph_style(#{ layout: "words" }), avoid: off_band });
woven.add(wall.fill(PLAIN.glyphs(LOREM + LOREM + LOREM)).placed, TEXT);
draw_ribbon(woven, band, RED);
assert(band.unplaced == 0, "the band's text should all fit");
book.bind("appendix", woven);

// Ribbons' claws, wandering middles and widths that vary, all from a
// seed of their own.
let clawed = sheet("art");
clawed.add(subhead("claws, wandering and widths", TOP));
clawed.add(caption("#{ ends: \"claw\", wander: 12, width_variation: 0.3, seed: 4 }: claws trail past the ends and hook round,", TOP + 50));
clawed.add(caption("each its own way; the middles wander off the trees' lines and the widths swell and narrow", TOP + 78));
let scattered = [];
for ink in [INK, RED] {
	let points = distribute_points("poisson_disk", 14, new_rectangle(vec2((LEFT + RIGHT) / 2.0, TOP + 260), RIGHT - LEFT - 160, 140));
	scattered.push(#{ points: points, edges: points.spanning_tree(), text: LOREM, style: pen(ink) });
}
let thorns = art::ribbons(scattered, 26, #{ type: #{ glyphset: PLAIN }, ends: "claw", wander: 12, width_variation: 0.3, seed: 4 });
draw_ribbon(clawed, thorns[0], INK);
draw_ribbon(clawed, thorns[1], RED);

// One ribbon a row, wandering further or varying more down the rows.
fn row_of(canvas, y, settings) {
	let r = art::ribbons([#{ points: [vec2(global::LEFT + 230, y), vec2(global::RIGHT - 20, y)], edges: [[0, 1]], text: global::LOREM, style: pen(global::INK) }], 26, #{ type: #{ glyphset: global::PLAIN }, ends: "pointed", seed: 6 } + settings)[0];
	draw_ribbon(canvas, r, global::INK);
}
let y = TOP + 460;
clawed.add(caption("#{ wander }: how far the middle may wander, either way", y));
for row in [[0, 0], [12, 1], [24, 2]] {
	clawed.add(write_in(`wander: ${row[0]}`, LEFT, y + 58 + 70 * row[1], 22, CAPTION, PLAIN));
	row_of(clawed, y + 50 + 70 * row[1], #{ wander: row[0], width_variation: 0 });
}
let y = TOP + 720;
clawed.add(caption("#{ width_variation }: how much the width varies either way, 0.1 by default", y));
for row in [[0, 0], [0.25, 1], [0.5, 2]] {
	clawed.add(write_in(`width_variation: ${row[0]}`, LEFT, y + 58 + 70 * row[1], 22, CAPTION, PLAIN));
	row_of(clawed, y + 50 + 70 * row[1], #{ width_variation: row[0] });
}

// The same tree, its claws hooking another way for each seed.
let y = TOP + 980;
clawed.add(caption("#{ ends: \"claw\", seed: 1 }, then 2, then 3: the same tree, each claw its own way", y));
for k in 0..3 {
	let x = LEFT + 60 + 330 * k;
	let fork = [vec2(x, y + 80), vec2(x + 110, y + 130), vec2(x + 220, y + 80), vec2(x + 110, y + 200)];
	let tree = art::ribbons([#{ points: fork, edges: [[0, 1], [1, 2], [1, 3]], text: "lorem ipsum dolor", style: pen(RED) }], 24, #{ type: #{ glyphset: PLAIN }, ends: "claw", seed: k + 1 })[0];
	draw_ribbon(clawed, tree, RED);
}
book.bind("appendix", clawed);

// Four more of the library's brushes: a ward circle's band, razor wire,
// an engraver's hatching and the rust of an old page.
let wards = sheet("pens");
wards.add(subhead("wards, wire and wear", TOP));
let pressed_at = |name, colour, size, p| new_style(new_brush_style(colour, name, #{ brush_size: size, min_pressure: p, max_pressure: p, pressure_profile: "constant" }), new_handwriting_style());
let tapering = |name, colour, size| new_style(new_brush_style(colour, name, #{ brush_size: size, min_pressure: 0.1, max_pressure: 1.0, pressure_profile: "taper" }), new_handwriting_style());

// A ring in new_ellipse, which goes round once, so the ticks' step runs
// unbroken all the way round.
wards.add(caption("Warding at 30: a heavy rule and a fine one each side, a row of dots between, and ticks across at a", TOP + 50));
wards.add(caption("measured step, each the same distance from the last; a ring, a line, and a stroke at 20 tapering from 0.1 to 1", TOP + 84));
wards.add(new_ellipse(vec2(LEFT + 230, TOP + 320), 170, 170), pressed_at.call("Warding", RED, 30.0, 0.85));
wards.add(new_line(vec2(LEFT + 540, TOP + 200), vec2(RIGHT - 20, TOP + 200)), pressed_at.call("Warding", INK, 30.0, 0.85));
wards.add(wave(LEFT + 540, RIGHT - 20, TOP + 400, 90), tapering.call("Warding", INK, 20.0));

wards.add(caption("Concertina at 22, tapering from 0.1 to 1: razor wire coiled along the stroke, loop over loop, every turn the", TOP + 580));
wards.add(caption("same, and a barb across the wire every so far", TOP + 614));
wards.add(wave(LEFT + 20, RIGHT - 20, TOP + 720, 60), tapering.call("Concertina", INK, 22.0));

wards.add(caption("Hatching at 36: fine lines at one slant across the page whichever way the stroke runs; at 0.45 a single", TOP + 810));
wards.add(caption("set, and pressed past 0.55 a second set crosses it, as at 0.9", TOP + 844));
wards.add(new_line(vec2(LEFT + 40, TOP + 940), vec2(LEFT + 440, TOP + 940)), pressed_at.call("Hatching", INK, 36.0, 0.45));
wards.add(new_line(vec2(LEFT + 560, TOP + 940), vec2(RIGHT - 40, TOP + 940)), pressed_at.call("Hatching", INK, 36.0, 0.9));

// Over writing, so it's plain the stroke brings up spots and lays nothing
// else down.
wards.add(caption("Foxing at 40, over writing: rust spots brought up out of the page, pale with a darker rim, the same spots", TOP + 1040));
wards.add(caption("wherever a stroke finds them, so the second stroke, over the end of the first, brings up nothing more", TOP + 1074));
for k in 0..3 {
	wards.add(write(sub_string(LOREM, k * 70, 70), LEFT, TOP + 1130 + 40 * k, 22));
}
wards.add(new_line(vec2(LEFT, TOP + 1170), vec2(LEFT + 620, TOP + 1170)), pressed_at.call("Foxing", RED, 40.0, 0.85));
wards.add(new_line(vec2(LEFT + 400, TOP + 1170), vec2(RIGHT, TOP + 1170)), pressed_at.call("Foxing", RED, 40.0, 0.85));
book.bind("appendix", wards);

// Ten more of the library's brushes over three pages: first iron, stone,
// chain and thread.
let iron = sheet("pens");
iron.add(subhead("railings, walls, chains and stitches", TOP));
iron.add(caption("Railing at 28: two rails along the stroke, and bars standing plumb up the page at a measured step, each", TOP + 50));
iron.add(caption("topped with a spearhead, whichever way the ground slopes; a line up a slope, and a stroke tapering from 0.1 to 1", TOP + 84));
iron.add(new_line(vec2(LEFT + 20, TOP + 270), vec2(LEFT + 520, TOP + 210)), pressed_at.call("Railing", INK, 28.0, 0.85));
iron.add(wave(LEFT + 600, RIGHT - 20, TOP + 240, 60), tapering.call("Railing", INK, 28.0));

iron.add(caption("Ashlar at 30: squared stone in courses, the beds a little chipped, a joint at the end of each block, the blocks", TOP + 350));
iron.add(caption("of no one length as a slower step leaves joints out, the faces pocked by the chisel; two courses, one on the other", TOP + 384));
iron.add(new_line(vec2(LEFT + 20, TOP + 480), vec2(RIGHT - 20, TOP + 480)), pressed_at.call("Ashlar", INK, 30.0, 0.85));
iron.add(new_line(vec2(LEFT + 20, TOP + 572), vec2(RIGHT - 20, TOP + 572)), pressed_at.call("Ashlar", INK, 30.0, 0.85));

// A ring in new_ellipse, which goes round once, so the links run on
// unbroken all the way round.
iron.add(caption("Fetter at 22: a chain, its links face-on and edge-on in turn, each through the last, every one the same length", TOP + 680));
iron.add(caption("however hard the hand presses; a stroke tapering from 0.1 to 1, and a ring at 18 for a shackle", TOP + 714));
iron.add(wave(LEFT + 20, LEFT + 700, TOP + 840, 80), tapering.call("Fetter", INK, 22.0));
iron.add(new_ellipse(vec2(RIGHT - 130, TOP + 840), 90, 90), pressed_at.call("Fetter", INK, 18.0, 0.85));

iron.add(caption("Sutures at 26: a seam down the middle, bruised either side, and stitches across it at a steady step, each", TOP + 990));
iron.add(caption("pulled through a hole either side; a line, and a stroke tapering from 0.1 to 1", TOP + 1024));
iron.add(new_line(vec2(LEFT + 20, TOP + 1130), vec2(LEFT + 440, TOP + 1130)), pressed_at.call("Sutures", RED, 26.0, 0.85));
iron.add(wave(LEFT + 520, RIGHT - 20, TOP + 1130, 24), tapering.call("Sutures", RED, 26.0));
book.bind("appendix", iron);

// Then feather, web and water.
let quill = sheet("pens");
quill.add(subhead("feathers, webs and water", TOP));
quill.add(caption("Plume at 30, tapering from 0.1 to 1: a feather, its shaft down the middle and its barbs raked back either", TOP + 50));
quill.add(caption("side, close and fine, each its own length, the vane parting here and there", TOP + 84));
quill.add(wave(LEFT + 40, RIGHT - 40, TOP + 210, 50), tapering.call("Plume", INK, 30.0));

// A web's corner: spokes from the corner, and threads strung across them.
quill.add(caption("Gossamer at 24: a thread, hair-fine, hung with beads of dew at no set step, most of them small and a few", TOP + 320));
quill.add(caption("heavy; the corner of a web, its spokes and the threads strung between them, and a thread on its own", TOP + 354));
let hub = vec2(LEFT + 20, TOP + 400);
let spokes = [];
for k in 0..5 {
	let a = 0.12 + 0.33 * k;
	spokes.push(vec2(a.cos(), a.sin()));
}
for d in spokes {
	quill.add(new_line(hub, hub + d * 480.0), pressed_at.call("Gossamer", INK, 24.0, 0.85));
}
for r in [130.0, 260.0, 390.0] {
	let strung = [];
	for d in spokes {
		strung.push(hub + d * r);
	}
	quill.add(new_polyline(strung), pressed_at.call("Gossamer", INK, 24.0, 0.85));
}
quill.add(wave(LEFT + 560, RIGHT - 20, TOP + 560, 40), pressed_at.call("Gossamer", INK, 24.0, 0.85));

quill.add(caption("Tidemark at 32: where water stood and dried; barely darker inside, a tide line at its edge, sharp outside and", TOP + 930));
quill.add(caption("fading in, wandering far from the stroke and back, and a fainter ring inside it; a pool, and a stroke tapering", TOP + 964));
quill.add(caption("from 0.1 to 1", TOP + 998));
quill.add(new_ellipse(vec2(LEFT + 190, TOP + 1150), 140, 70), pressed_at.call("Tidemark", RED, 32.0, 0.85));
quill.add(wave(LEFT + 440, RIGHT - 20, TOP + 1150, 60), tapering.call("Tidemark", RED, 32.0));
book.bind("appendix", quill);

// Then wood, glass and scale.
let scutes = sheet("pens");
scutes.add(subhead("wood, glass and scale", TOP));
scutes.add(caption("Woodgrain at 22: planks, hard-edged, the grain running along them in close lines that part round knots lying", TOP + 50));
scutes.add(caption("in the page, so boards laid side by side share their knots; three boards", TOP + 84));
for k in 0..3 {
	let y = TOP + 180 + 72 * k;
	scutes.add(new_line(vec2(LEFT + 20, y), vec2(RIGHT - 20, y)), pressed_at.call("Woodgrain", INK, 22.0, 0.85));
}

// Crossing, so it's plain the ridges lie in the page.
scutes.add(caption("Obsidian at 18: black glass, knapped; a solid black with a bitten edge, and pale ridges across it where the", TOP + 430));
scutes.add(caption("flakes came off, lying in the page, so where the two strokes cross the ridges run on from one into the other", TOP + 464));
scutes.add(new_line(vec2(LEFT + 20, TOP + 520), vec2(LEFT + 700, TOP + 650)), tapering.call("Obsidian", INK, 18.0));
scutes.add(new_line(vec2(LEFT + 300, TOP + 660), vec2(RIGHT - 20, TOP + 520)), pressed_at.call("Obsidian", INK, 18.0, 0.85));

scutes.add(caption("Wyrmscale at 28: a serpent's belly, broad scales one over the next down its length, each a lip facing the", TOP + 720));
scutes.add(caption("way the stroke goes, with a ridge inside it; a stroke tapering from 0.1 to 1, and one at 0.85 the other way", TOP + 754));
scutes.add(wave(LEFT + 20, RIGHT - 20, TOP + 900, 120), tapering.call("Wyrmscale", INK, 28.0));
scutes.add(wave(RIGHT - 20, LEFT + 20, TOP + 1110, 80), pressed_at.call("Wyrmscale", INK, 28.0, 0.85));
book.bind("appendix", scutes);

// The engraver's brushes: hatching, stipple, staves, stitching and
// bubbles, laid down by the stroke itself.
let graver = sheet("pens");
graver.add(subhead("the engraver's brushes", TOP));
let pressed = |name, colour, size, lo, hi, profile| new_style(new_brush_style(colour, name, #{ brush_size: size, min_pressure: lo, max_pressure: hi, pressure_profile: profile }), new_handwriting_style());
// A brush at 0.2, 0.5 and 1.0, then ramped from 0.05 to 1, labelled.
let pressures = |c, name, colour, size, y| {
	let at = [["0.2", 0.2, 0.2, "constant"], ["0.5", 0.5, 0.5, "constant"], ["1.0", 1.0, 1.0, "constant"], ["0.05 to 1", 0.05, 1.0, "ramp"]];
	for (p, j) in at {
		let x = LEFT + 20 + 150 * j;
		c.add(new_line(vec2(x, y), vec2(x + 120, y)), pressed.call(name, colour, size, p[1], p[2], p[3]));
		c.add(write_in(p[0], x, y + 52, 18, CAPTION, PLAIN));
	}
};
let arc_points = |centre, r, a0, a1| (0..=40).map(|k| centre + shapes::polar(a0 + (a1 - a0) * k / 40.0) * r);
let y = TOP + 50;
graver.add(caption("Hatcher: hatching at a fixed slant laid along the stroke, its lines reaching further across the harder it's", y));
graver.add(caption("pressed; Cross-Hatcher crosses it with a second set where it's pressed hardest: arcs about a ball, tapered", y + 34));
for (name, i) in ["Hatcher", "Cross-Hatcher"] {
	pressures.call(graver, name, INK, 10.0, y + 110 + 120 * i);
	let ball = vec2(RIGHT - 300 + 200 * i, y + 170);
	graver.add(new_circle(ball, 70.0), LINE);
	graver.add(new_polyline(arc_points.call(ball, 56.0, 0.2, 2.6)), pressed.call(name, INK, 10.0, 0.25, 1.0, "taper"));
	graver.add(new_polyline(arc_points.call(ball, 32.0, 0.6, 2.2)), pressed.call(name, INK, 10.0, 0.15, 0.7, "taper"));
}
y += 330;
graver.add(caption("Stipple: dots pinned to the page, which the stroke uncovers, more of them the harder it's pressed, so tone", y));
graver.add(caption("builds where strokes go over one another: a ball shaded in arcs, darkest on its shadow side", y + 34));
pressures.call(graver, "Stipple", INK, 9.0, y + 110);
let ball = vec2(RIGHT - 200, y + 150);
graver.add(new_circle(ball, 70.0), LINE);
for (r, i) in [60.0, 46.0, 32.0, 18.0] {
	graver.add(new_polyline(arc_points.call(ball, r, 0.1 + 0.15 * i, 2.4 - 0.25 * i)), pressed.call("Stipple", INK, 9.0, 0.3, 1.0 - 0.15 * i, "taper"));
}
y += 250;
graver.add(caption("Rastrum: five even lines down the stroke, a music staff's pen, heavier when pressed: staves round a jar", y));
pressures.call(graver, "Rastrum", INK, 6.0, y + 80);
let jar = vec2(RIGHT - 200, y + 60);
for k in 0..4 {
	let ring = (0..=30).map(|n| jar + vec2(-110 + 220 * n / 30.0, 50 * k + 16 * (PI() * n / 30.0).sin()));
	graver.add(new_polyline(ring), pressed.call("Rastrum", INK, 6.0, 0.2, 0.9, "constant"));
}
y += 250;
graver.add(caption("Stitch: dots pressed lightly and dashes pressed hard, a seam's thread: a patch sewn on", y));
pressures.call(graver, "Stitch", RED, 3.0, y + 80);
graver.add(new_rectangle(vec2(RIGHT - 200, y + 110), 300, 120).offset(-14), pressed.call("Stitch", RED, 3.0, 0.65, 0.65, "constant"));
graver.add(new_rectangle(vec2(RIGHT - 200, y + 110), 300, 120), CAPTION);
y += 230;
graver.add(caption("Bubbles: rings of every size, some broken, along the stroke: three strokes ramped as they rise", y));
pressures.call(graver, "Bubbles", INK, 6.0, y + 80);
for k in 0..3 {
	let rise = (0..=20).map(|n| vec2(RIGHT - 260 + 60 * k + 12 * (n * 0.6 + k).sin(), y + 160 - 5.5 * n));
	graver.add(new_polyline(rise), pressed.call("Bubbles", INK, 8.0, 0.3, 1.0, "ramp"));
}
book.bind("appendix", graver);

// The night brushes: light, water and stars, on a dark ground.
let LIGHT = "#d9b25a";
let LABEL = new_style(new_brush_style(LIGHT, "Ink Pen", #{ brush_size: 1.2 }), new_handwriting_style());
let label = |c, text, x, y| c.add(write_in(text, x, y, 22, LABEL, PLAIN));
// A sheet with a near-black ground below its heading.
let dark_sheet = |title, about| {
	let c = sheet("pens");
	c.add(subhead(title, TOP));
	c.add(caption(about, TOP + 50));
	let top = TOP + 150;
	let bottom = BOTTOM - 30;
	c.add(engraving::dark(new_rectangle(vec2(W / 2, (top + bottom) / 2), RIGHT - LEFT, bottom - top), "#15110e", 3.0));
	c
};
let lit_pressures = |c, name, size, y| {
	let at = [["0.2", 0.2, 0.2, "constant"], ["0.5", 0.5, 0.5, "constant"], ["1.0", 1.0, 1.0, "constant"], ["0.05 to 1", 0.05, 1.0, "ramp"]];
	for (p, j) in at {
		let x = LEFT + 40 + 120 * j;
		c.add(new_line(vec2(x, y), vec2(x + 96, y)), pressed.call(name, LIGHT, size, p[1], p[2], p[3]));
		c.add(write_in(p[0], x, y + 44, 16, LABEL, PLAIN));
	}
};
let night = dark_sheet.call("the night brushes", "lights for dark grounds, in gold on near-black: at 0.2, 0.5, 1.0 and ramped, then put to use");
let y = TOP + 220;
label.call(night, "Glow: soft light that doesn't build up; one stroke round a moon is its halo", LEFT + 30, y);
lit_pressures.call(night, "Glow", 10.0, y + 70);
let moon = vec2(RIGHT - 170, y + 130);
night.add(new_circle(moon, 55.0), pressed.call("Glow", LIGHT, 34.0, 0.85, 0.85, "constant"));
night.add(new_circle(moon, 55.0), new_style(new_brush_style(LIGHT, "Ink Pen", #{ brush_size: 1.0 }), new_handwriting_style()));
y += 300;
label.call(night, "Ripples: level glints, so level strokes make rows of broken water lines, nearer as they go", LEFT + 30, y);
label.call(night, "down; Moon Road: glints laid close and long down the stroke, the moon's road across them", LEFT + 30, y + 30);
lit_pressures.call(night, "Ripples", 14.0, y + 100);
lit_pressures.call(night, "Moon Road", 14.0, y + 200);
let water = vec2(RIGHT - 190, y + 130);
night.add(new_circle(water, 34.0), pressed.call("Glow", LIGHT, 14.0, 0.6, 0.6, "constant"));
for k in 0..10 {
	let row = water.y + 60 + 6 * k + 2.6 * k * k;
	night.add(new_line(vec2(water.x - 160, row), vec2(water.x + 160, row)), pressed.call("Ripples", LIGHT, 12.0, 0.2 + 0.06 * k, 0.2 + 0.06 * k, "constant"));
}
night.add(new_polyline((0..=40).map(|k| vec2(water.x + 5 * (k * 0.35).sin(), water.y + 60 + 7.5 * k))), pressed.call("Moon Road", LIGHT, 26.0, 0.08, 1.0, "ramp"));
book.bind("appendix", night);

let stars = dark_sheet.call("night brushes, continued", "stars, crystal and sparks, in gold on near-black, at 0.2, 0.5, 1.0 and ramped");
let y = TOP + 220;
label.call(stars, "Starfield: stars pinned to the page, which the stroke uncovers, more and brighter the harder", LEFT + 30, y);
label.call(stars, "it's pressed: a sky laid in three strokes, and the Milky Way across it pressed hard", LEFT + 30, y + 30);
lit_pressures.call(stars, "Starfield", 12.0, y + 100);
for row in [y + 80, y + 140, y + 200] {
	stars.add(new_line(vec2(RIGHT - 400, row), vec2(RIGHT - 80, row + 6)), pressed.call("Starfield", LIGHT, 16.0, 0.45, 0.45, "constant"));
}
stars.add(new_line(vec2(RIGHT - 380, y + 220), vec2(RIGHT - 100, y + 70)), pressed.call("Starfield", LIGHT, 20.0, 1.0, 1.0, "constant"));
y += 330;
label.call(stars, "Prism: a lit hairline whose colour turns with the way the edge runs: a crystal's facets", LEFT + 30, y);
lit_pressures.call(stars, "Prism", 7.0, y + 70);
let shard = [vec2(RIGHT - 220, y + 260), vec2(RIGHT - 270, y + 110), vec2(RIGHT - 190, y + 50), vec2(RIGHT - 100, y + 90), vec2(RIGHT - 80, y + 250)];
stars.add(shapes::closed(shard), pressed.call("Prism", LIGHT, 9.0, 0.85, 0.85, "constant"));
stars.add(new_line(shard[2], vec2(RIGHT - 160, y + 255)), pressed.call("Prism", LIGHT, 9.0, 0.5, 0.5, "constant"));
stars.add(new_line(shard[1], shard[3]), pressed.call("Prism", LIGHT, 9.0, 0.5, 0.5, "constant"));
y += 330;
label.call(stars, "Sparks: new specks every dab, across the stroke's width: sparks thrown up from a fire", LEFT + 30, y);
lit_pressures.call(stars, "Sparks", 12.0, y + 70);
let fire = vec2(RIGHT - 190, y + 250);
for (end, i) in [vec2(RIGHT - 260, y + 60), vec2(RIGHT - 190, y + 40), vec2(RIGHT - 110, y + 70)] {
	let path = (0..=24).map(|k| fire + (end - fire) * (k / 24.0) + vec2(18 * (k * 0.2 + i).sin() * k / 24.0, 0));
	stars.add(new_polyline(path), pressed.call("Sparks", LIGHT, 14.0, 0.3, 1.0, "taper"));
}
book.bind("appendix", stars);

// The sky and water kit, lib/sky: one night, every call of it.
import "lib/sky" as sky;
import "lib/chance" as chance;
let nocturne = sheet("files");
nocturne.add(subhead("sky and water", TOP));
nocturne.add(caption("lib/sky gives what it draws: sky::wash and sky::velvet (darks), sky::halo and sky::glow (light), sky::stars", TOP + 50));
nocturne.add(caption("(sky::star each, thinned by a density function), sky::ripples, sky::reflection, sky::moon_road", TOP + 84));
let x0 = LEFT;
let x1 = RIGHT;
let top = TOP + 140;
let horizon = top + 470;
let bottom = top + 860;
let scene = new_rectangle(vec2(W / 2, (top + bottom) / 2), x1 - x0, bottom - top);
nocturne.add(engraving::dark(scene, "#15110e", 3.0));
let moon = vec2(LEFT + 330, top + 170);
let disc = new_circle(moon, 56.0);
// The wash spills about twice its width past its region.
let air = new_rectangle(vec2(W / 2, (top + horizon) / 2), x1 - x0 - 230, horizon - top - 150);
nocturne.add(sky::wash(air, "#14264a", #{ holes: new_circle(moon, 120.0) }));
nocturne.add(sky::halo(moon, 70.0, 160.0, LIGHT, #{ strength: 0.35 }));
nocturne.add(sky::glow(disc, LIGHT, 30.0));
nocturne.add(disc, new_style(new_brush_style(LIGHT, "Ink Pen", #{ brush_size: 1.4 }), new_handwriting_style()));
let heavens = new_rectangle(vec2(W / 2, (top + horizon) / 2), x1 - x0 - 40, horizon - top - 40).subtract(new_circle(moon, 150.0));
nocturne.add(sky::stars(heavens, 110, #{ seed: 5, ink: LIGHT, density: |p| 1.0 - 0.85 * (p.y - top) / (horizon - top) }));
let tower = shapes::closed([vec2(RIGHT - 300, horizon), vec2(RIGHT - 300, horizon - 240), vec2(RIGHT - 260, horizon - 330), vec2(RIGHT - 220, horizon - 240), vec2(RIGHT - 220, horizon)]);
nocturne.add(sky::velvet(tower, "#05070a"));
let water = new_rectangle(vec2(W / 2, (horizon + bottom) / 2), x1 - x0 - 40, bottom - horizon - 20);
let road = sky::moon_road(moon.x, horizon + 8, bottom - 20, 46.0, #{ seed: 2 });
let mirrored = sky::reflection(tower, horizon, #{ cut: 0 });
nocturne.add(sky::ripples(water, horizon, #{ ink: LIGHT, seed: 3, holes: road.copy().append(mirrored) }));
nocturne.add(road, new_style(new_brush_style(LIGHT, "Ink Pen", #{ brush_size: 1.0 }), new_handwriting_style()));
nocturne.add(sky::reflection(tower, horizon, #{ gap: 9 }), new_style(new_brush_style("#35698a", "Ink Pen", #{ brush_size: 1.2 }), new_handwriting_style()));
nocturne.add(new_line(vec2(x0 + 20, horizon), vec2(x1 - 20, horizon)), new_style(new_brush_style(LIGHT, "Ink Pen", #{ brush_size: 0.8 }), new_handwriting_style()));
for l in [["wash, stars", LEFT + 620, top + 60], ["halo, glow", LEFT + 250, top + 300], ["velvet", RIGHT - 300, horizon - 360], ["ripples, moon_road", LEFT + 40, bottom - 30], ["reflection", RIGHT - 320, horizon + 300]] {
	label.call(nocturne, l[0], l[1], l[2]);
}

let y = bottom + 60;
nocturne.add(caption("chance::between(seed, k, n, lo, hi): a number from lo up to hi, picked by the seed: the same every time", y));
for k in 0..40 {
	let tall = chance::between(9, k, 1, 10.0, 90.0);
	let x = LEFT + 20 + 24 * k;
	nocturne.add(new_line(vec2(x, y + 150), vec2(x, y + 150 - tall)), LINE);
}
book.bind("appendix", nocturne);

// Paths as shapes: booleans and offsets of what they enclose, measuring
// along them, the parts facing a way, bending them, and moved copies.
let tag = |c, text, x, y| c.add(write_in(text, x, y, 20, CAPTION, PLAIN));
let heavy = new_style(new_brush_style(RED, "Ink Pen", #{ brush_size: 5.0 }), new_handwriting_style());
let shapes_page = sheet("appendix");
shapes_page.add(subhead("path tools", TOP));
shapes_page.add(caption("a.union(b), a.intersect(b), a.subtract(b): the shapes they enclose,", TOP + 50));
shapes_page.add(caption("joined, overlapped and cut, in place (#{ fill_rule })", TOP + 84));
let y = TOP + 200;
for (op, i) in ["union", "intersect", "subtract"] {
	let x = LEFT + 150 + i * 330;
	let a = new_circle(vec2(x - 45, y), 75);
	let b = new_circle(vec2(x + 45, y), 75);
	shapes_page.add(a.copy().append(b), CAPTION);
	let made = if op == "union" { a.union(b) } else if op == "intersect" { a.intersect(b) } else { a.subtract(b) };
	shapes_page.add(made, LINE).add(made.hatch(6.0, #{ angle: 0.7 }), LINE);
	tag.call(shapes_page, op, x - 40, y + 110);
}
y = TOP + 350;
shapes_page.add(caption("path.offset(d, #{ join, caps }): grown out, or shrunk in below 0; open, a band", y));
y += 140;
for (join, i) in ["round", "miter", "bevel"] {
	let x = LEFT + 100 + i * 230;
	let star = new_star(vec2(x, y), 70, 30, 5);
	shapes_page.add(star, CAPTION).add(star.copy().offset(16.0, #{ join: join }), LINE).add(star.copy().offset(-8.0), LINE);
	tag.call(shapes_page, `join: ${join}`, x - 60, y + 110);
}
for (caps, i) in ["round", "flat"] {
	let band = new_wave(vec2(LEFT + 720, y - 60 + i * 110), vec2(RIGHT - 30, y - 60 + i * 110), #{ amplitude: 14.0 });
	shapes_page.add(band.copy(), CAPTION).add(band.offset(12.0, #{ caps: caps }), LINE);
	tag.call(shapes_page, `caps: ${caps}`, LEFT + 760, y - 15 + i * 110);
}
y = TOP + 640;
shapes_page.add(caption("path.facing(way, #{ spread }): the outline facing that way; path.length(),", y));
shapes_page.add(caption("path.point_at(d) (#{ position, angle }) and path.points, where its lines end", y + 34));
y += 180;
let rock = new_curve([vec2(LEFT + 20, y + 90), vec2(LEFT + 60, y - 30), vec2(LEFT + 170, y - 80), vec2(LEFT + 290, y - 20), vec2(LEFT + 300, y + 90)], #{ closed: true });
shapes_page.add(rock, LINE).add(rock.facing(vec2(-1, -1), #{ spread: 0.9 }), heavy);
tag.call(shapes_page, "facing(vec2(-1, -1))", LEFT + 60, y + 115);
let road = new_curve([vec2(LEFT + 380, y + 80), vec2(LEFT + 460, y - 60), vec2(LEFT + 560, y + 40), vec2(LEFT + 660, y - 70)]);
shapes_page.add(road, LINE);
let long = road.length();
for k in 0..=10 {
	let at = road.point_at(long * k / 10.0);
	shapes_page.add(new_line(at.position, at.position + vec2(0, 18).rotated(at.angle)), CAPTION);
}
tag.call(shapes_page, `length ${long.to_int()}, a tick every tenth`, LEFT + 380, y + 115);
let zig = new_polyline((0..8).map(|k| vec2(LEFT + 740 + k * 34, y + if k % 2 == 0 { 60 } else { -40 })));
shapes_page.add(zig, LINE);
for p in zig.points { shapes_page.add(new_circle(p, 6), CAPTION); }
tag.call(shapes_page, "points", LEFT + 820, y + 115);
y = TOP + 1000;
shapes_page.add(caption("path.warp(f, #{ step }); path.translated(v), .rotated(p, a), .scaled(v):", y));
shapes_page.add(caption("copies, the path left as it was; path.append([a, b, c])", y + 34));
y += 70;
let grid = new_path();
for i in 0..=6 {
	grid.append(new_line(vec2(LEFT + 10, y + i * 30), vec2(LEFT + 290, y + i * 30)));
	grid.append(new_line(vec2(LEFT + 10 + i * 46, y), vec2(LEFT + 10 + i * 46, y + 180)));
}
shapes_page.add(grid.warp(|p| vec2(p.x + 14.0 * (p.y * 0.04).sin(), p.y + 12.0 * (p.x * 0.03).sin())), LINE);
let leaf = new_star(vec2(LEFT + 420, y + 90), 50, 18, 4);
shapes_page.add(leaf, LINE);
for k in 1..4 {
	shapes_page.add(leaf.translated(vec2(k * 80, 0)).rotated(vec2(LEFT + 420 + k * 80, y + 90), k * 0.3), LINE);
}
shapes_page.add(leaf.scaled(vec2(0.5, 0.5)).translated(vec2(LEFT + 740, y + 90) - vec2(LEFT + 420, y + 90) * 0.5), CAPTION);
let rings = new_path().append([new_circle(vec2(RIGHT - 130, y + 90), 90), new_circle(vec2(RIGHT - 130, y + 90), 60), new_circle(vec2(RIGHT - 130, y + 90), 30)]);
shapes_page.add(rings, LINE).add(rings.hatch(5.0, #{ angle: 0.5 }), CAPTION);
book.bind("appendix", shapes_page);

// Curves and tubes, and hatching and scattering by a function of where
// they are.
let curves = sheet("appendix");
curves.add(subhead("curves and tubes", TOP));
curves.add(caption("new_curve(points, #{ closed }): a smooth curve through the points", TOP + 50));
y = TOP + 190;
let through = [vec2(LEFT + 20, y + 60), vec2(LEFT + 120, y - 70), vec2(LEFT + 240, y + 30), vec2(LEFT + 360, y - 50), vec2(LEFT + 480, y + 70)];
curves.add(new_curve(through), LINE);
for p in through { curves.add(new_circle(p, 6), CAPTION); }
let round_pts = (0..6).map(|k| vec2(RIGHT - 230, y) + vec2(80 + 25 * (k % 2), 0).rotated(k * PI() / 3.0));
curves.add(new_curve(round_pts, #{ closed: true }), LINE);
for p in round_pts { curves.add(new_circle(p, 6), CAPTION); }
tag.call(curves, "closed: true", RIGHT - 290, y + 130);
y = TOP + 330;
curves.add(caption("new_tube(spine, widths, #{ caps }): a band as wide as a number, an array", y));
curves.add(caption("(a width at each point) or a function of t, how far along, from 0 to 1", y + 34));
y += 180;
let spine = |x| [vec2(x, y + 60), vec2(x + 90, y - 60), vec2(x + 180, y + 30), vec2(x + 290, y - 40)];
let tubes = [new_tube(spine.call(LEFT + 10), 16), new_tube(spine.call(LEFT + 360), [4, 34, 10, 24]), new_tube(spine.call(LEFT + 700), |t| 3.0 + 30.0 * (t * PI()).sin(), #{ caps: "round" })];
for (tube, i) in tubes {
	curves.add(tube, LINE).add(tube.hatch(5.0, #{ angle: 0.8 }), CAPTION);
}
tag.call(curves, "16", LEFT + 120, y + 100);
tag.call(curves, "[4, 34, 10, 24]", LEFT + 420, y + 100);
tag.call(curves, "fn(t) 3 + 30 sin(t PI), caps: round", LEFT + 700, y + 100);
y = TOP + 650;
curves.add(caption("path.hatch(spacing, #{ angle }), either a function of p: lines that follow the", y));
curves.add(caption("field, starting in the gaps where the spacing shrinks and ending as they crowd", y + 34));
y += 170;
let disc = new_circle(vec2(LEFT + 140, y), 100);
curves.add(disc, LINE).add(disc.hatch(7.0, #{ angle: |p| (p - vec2(LEFT + 140, y)).angle() + PI() / 2.0 }), LINE);
tag.call(curves, "angle: round its centre", LEFT + 30, y + 130);
let field = new_rectangle(vec2(LEFT + 500, y), 300, 200);
curves.add(field, LINE).add(field.hatch(|p| 3.0 + (p.x - LEFT - 350.0) * 0.05, #{ angle: |p| 0.4 * (p.y * 0.04).sin() }), LINE);
tag.call(curves, "spacing wider to the right", LEFT + 380, y + 130);
let shield = new_curve([vec2(RIGHT - 280, y - 100), vec2(RIGHT - 20, y - 100), vec2(RIGHT - 40, y + 20), vec2(RIGHT - 150, y + 105), vec2(RIGHT - 260, y + 20)], #{ closed: true });
curves.add(shield, LINE).add(shield.hatch(8.0, #{ angle: [0.6, |p| 2.2 + (p.x - RIGHT) * 0.004] }), CAPTION);
tag.call(curves, "angle: [0.6, fn(p)]", RIGHT - 270, y + 130);
y = TOP + 985;
curves.add(caption("distribute_points(kind, count, region, #{ seed, fill_rule, density }):", y));
curves.add(caption("through a shape, thinned by a chance, a number or a function of p", y + 34));
y += 145;
let crescent = new_circle(vec2(LEFT + 140, y), 80).subtract(new_circle(vec2(LEFT + 180, y - 16), 64));
curves.add(crescent, LINE);
for p in distribute_points("poisson_disk", 500, crescent, #{ seed: 4 }) { curves.add(new_circle(p, 2), CAPTION); }
let ring_shape = new_ellipse(vec2(LEFT + 500, y), 80, 80).append(new_ellipse(vec2(LEFT + 500, y), 40, 40));
curves.add(ring_shape, LINE);
for p in distribute_points("halton", 600, ring_shape, #{ seed: 5, fill_rule: "evenodd", density: |p| (p.y - y + 80.0) / 160.0 }) { curves.add(new_circle(p, 2), CAPTION); }
let box = new_rectangle(vec2(RIGHT - 150, y), 260, 160);
curves.add(box, LINE);
for p in distribute_points("jittered_grid", 300, box, #{ seed: 6, density: 0.3 }) { curves.add(new_circle(p, 2), CAPTION); }
tag.call(curves, "a crescent", LEFT + 80, y + 105);
tag.call(curves, "evenodd, density fn(p)", LEFT + 410, y + 105);
tag.call(curves, "density: 0.3", RIGHT - 210, y + 105);
book.bind("appendix", curves);

// Canvases: drawing over what's there, keeping a shape bare, bending and
// moving whole canvases; Morse along a path; and the small helpers.
let held = sheet("appendix");
held.add(subhead("canvases and helpers", TOP));
held.add(caption("canvas.add(path, style, #{ covers, reach }): over what's there, which stops at", TOP + 50));
held.add(caption("its edge; canvas.keep_bare(shape, #{ reach }): strokes kept out of it, later ones too", TOP + 84));
y = TOP + 230;
let ground = new_canvas();
ground.add(new_rectangle(vec2(LEFT + 200, y), 400, 180).hatch(6.0, #{ angle: 0.6 }), LINE);
ground.add(new_star(vec2(LEFT + 200, y), 80, 34, 5), new_style(new_brush_style(RED, "Ink Pen", #{ brush_size: 3.0 }), new_handwriting_style()), #{ covers: true });
held.add(ground);
tag.call(held, "covers: true", LEFT + 140, y + 125);
let bare = new_canvas().keep_bare(new_circle(vec2(RIGHT - 280, y), 50)).keep_bare(new_circle(vec2(RIGHT - 120, y), 50), #{ reach: 16 });
bare.add(new_rectangle(vec2(RIGHT - 200, y), 400, 180).hatch(6.0, #{ angle: 2.3 }), LINE);
held.add(bare);
tag.call(held, "keep_bare: its own reach, and reach: 16", RIGHT - 400, y + 125);
y = TOP + 430;
held.add(caption("canvas.warp(f, #{ step }): every stroke bent; canvas.translated(v),", y));
held.add(caption(".rotated(p, a) and .scaled(v): copies, the canvas left as it was", y + 34));
y += 140;
let word = write_in("wavering", LEFT + 10, y, 60, HEADING, LOCHE);
held.add(word.copy().warp(|p| vec2(p.x, p.y + 12.0 * (p.x * 0.03).sin())));
let mark = new_canvas().add(new_circle(vec2(LEFT + 600, y), 30), LINE).add(new_line(vec2(LEFT + 570, y), vec2(LEFT + 630, y)), CAPTION).add(new_line(vec2(LEFT + 600, y - 30), vec2(LEFT + 600, y + 30)), CAPTION);
held.add(mark);
for k in 1..4 {
	held.add(mark.translated(vec2(k * 110, 0)).rotated(vec2(LEFT + 600 + k * 110, y), k * PI() / 12.0).scaled(vec2(1, 1)));
}
tag.call(held, "translated, rotated", LEFT + 640, y + 70);
y = TOP + 700;
held.add(caption("art::morse_along(path, marks, #{ dot, dash, gaps, align, draw }): Morse laid", y));
held.add(caption("along a path, as #{ dots, dashes }: pieces of it, or what draw gives each mark", y + 34));
y += 120;
let sos = [1, 1, 1, 0, 2, 2, 2, 0, 1, 1, 1, 0, 0, 2, 1, 2, 0, 1, 2, 1];
let sung = art::morse_along(new_wave(vec2(LEFT + 10, y), vec2(RIGHT - 10, y), #{ amplitude: 16.0 }), sos, #{ align: "fit" });
held.add(sung.dots, heavy).add(sung.dashes, LINE);
tag.call(held, "align: fit", LEFT + 10, y + 50);
y += 110;
let beads = art::morse_along(new_line(vec2(LEFT + 10, y), vec2(RIGHT - 10, y)), sos, #{ dot: 14, draw: |m| if m.kind == "dot" { new_circle(m.position, 6) } else { new_rectangle(m.position, m.length, 12) } });
held.add(beads.dots, CAPTION).add(beads.dashes, LINE);
tag.call(held, "dot: 14, draw: a bead or a bar", LEFT + 10, y + 40);
y = TOP + 960;
held.add(caption("(a..b).map(f), .filter(f), .reduce(f, initial); bool.to_int(); text.replaced(a, b);", y));
held.add(caption("letters(text); style.changed(settings); vec * vec; palette(name); brush inputs", y + 34));
y += 90;
let squares = (1..=12).map(|k| k * k);
let odd = (1..=12).filter(|k| k % 2 == 1);
let total = (1..=12).reduce(|sum, k| sum + k * k, 0);
for (n, i) in squares {
	let odd_one = (i % 2 == 0).to_int();
	held.add(new_line(vec2(LEFT + 20 + i * 26, y + 160), vec2(LEFT + 20 + i * 26, y + 160 - n)), if odd_one == 1 { heavy } else { LINE });
}
tag.call(held, `squares, the ${odd.len()} odd in red, summed ${total}`, LEFT + 10, y + 195);
held.add(write("the moon wakes".replaced("moon", "sea"), LEFT + 420, y + 20, 26));
held.add(write(letters("She sang, for none!"), LEFT + 420, y + 70, 26));
let fine = new_brush_style(INK, "Ink Pen", #{ brush_size: 0.8 });
for k in 0..5 {
	held.add(new_line(vec2(LEFT + 430 + k * 24, y + 100), vec2(LEFT + 430 + k * 24, y + 180)), new_style(fine.changed(#{ brush_size: 0.8 + k * 0.8 }), new_handwriting_style()));
}
let stretched = new_polyline(new_star(vec2(0, 0), 40, 16, 5).points.map(|p| vec2(LEFT + 640, y + 140) + p * vec2(1.6, 0.7)));
held.add(stretched, LINE);
for (name, i) in ["ink", "red"] {
	let swatch = new_rectangle(vec2(RIGHT - 300 + i * 60, y + 40), 44, 44);
	held.add(swatch.hatch(3.0), new_style(new_brush_style(palette(name), "Ink Pen", #{ brush_size: 1.2 }), new_handwriting_style()));
}
tag.call(held, "palette(\"ink\"), (\"red\")", RIGHT - 330, y + 95);
for (turn, i) in [0.0, 0.785, 1.57] {
	held.add(new_line(vec2(RIGHT - 320, y + 130 + i * 25), vec2(RIGHT - 30, y + 130 + i * 25)), new_style(new_brush_style(INK, "Hatcher", #{ brush_size: 6.0, inputs: #{ "needle.rotation": turn }, pressure_profile: "constant" }), new_handwriting_style()));
}
tag.call(held, "Hatcher, inputs: needle.rotation", RIGHT - 330, y + 215);
book.bind("appendix", held);

// Brushes that know which way the stroke runs, and throw marks across it.
let rims = dark_sheet.call("lit edges and scatter", "in gold on near-black, at 0.2, 0.5, 1.0 and ramped, then put to use");
let y = TOP + 220;
label.call(rims, "Rim Light: lit on the edges facing the light, by the way the stroke runs: drawn round a", LEFT + 30, y);
label.call(rims, "shape clockwise, its top and left shine and the rest falls dark, a moon's rim, a lit tower", LEFT + 30, y + 30);
lit_pressures.call(rims, "Rim Light", 10.0, y + 100);
let moon = vec2(RIGHT - 190, y + 150);
let round = (0..=96).map(|k| moon + vec2((k * PI() / 48.0).cos(), (k * PI() / 48.0).sin()) * 80.0);
rims.add(new_polyline(round), pressed.call("Rim Light", LIGHT, 22.0, 0.95, 0.95, "constant"));
let tower = [vec2(LEFT + 80, y + 330), vec2(LEFT + 80, y + 230), vec2(LEFT + 110, y + 180), vec2(LEFT + 140, y + 230), vec2(LEFT + 140, y + 330)];
rims.add(new_polyline(tower), pressed.call("Rim Light", LIGHT, 10.0, 0.9, 0.9, "constant"));
let hub = vec2(LEFT + 400, y + 260);
for k in 0..16 {
	let way = vec2((k * PI() / 8.0).cos(), (k * PI() / 8.0).sin());
	rims.add(new_line(hub + way * 20, hub + way * 80), pressed.call("Rim Light", LIGHT, 7.0, 0.9, 0.9, "constant"));
}
label.call(rims, "a tower run up and down; spokes run outward, each way", LEFT + 30, y + 370);
y += 460;
label.call(rims, "Scatter: round marks thrown across the stroke's width, somewhere new each dab, the", LEFT + 30, y);
label.call(rims, "middle ones largest, spreading wider the harder it's pressed: snow, motes, stars in a band", LEFT + 30, y + 30);
lit_pressures.call(rims, "Scatter", 6.0, y + 100);
for k in 0..4 {
	let x = RIGHT - 360 + k * 90;
	rims.add(new_curve([vec2(x, y + 60), vec2(x + 20, y + 200), vec2(x - 10, y + 340)]), pressed.call("Scatter", LIGHT, 6.0, 0.5, 0.5, "constant"));
}
rims.add(new_curve([vec2(LEFT + 40, y + 360), vec2(LEFT + 300, y + 240), vec2(LEFT + 560, y + 200)]), pressed.call("Scatter", LIGHT, 8.0, 0.2, 1.0, "ramp"));
label.call(rims, "snow falling; a band of stars, pressed harder as it goes", LEFT + 30, y + 400);
book.bind("appendix", rims);

// Shapes as regions: a canvas laid over others, cutting them back out of
// the shape it covers; whether a point is inside a path and how far it is
// from it; points scattered through a region, kept out of a shape; and the
// streams canvases draw on, counted from the seed.
let regions = sheet("appendix");
regions.add(subhead("regions", TOP));
regions.add(caption("canvas.add(canvas, #{ covers, fill_rule, reach }): a canvas laid over what's there,", TOP + 50));
regions.add(caption("which is cut back out of the shape it covers: a figure drawn on a canvas of its own", TOP + 84));
let y = TOP + 200;
let ground = |at| new_canvas().add(new_rectangle(at, 400, 160).hatch(6.0, #{ angle: 0.6 }), LINE);
let disc = new_circle(vec2(LEFT + 200, y), 66);
let figure = new_canvas().add(disc, heavy).add(disc.hatch(8.0, #{ angle: -0.6 }), CAPTION);
regions.add(ground.call(vec2(LEFT + 200, y)).add(figure, #{ covers: disc }));
tag.call(regions, "covers: the disc", LEFT + 10, y + 110);
let ring = new_circle(vec2(RIGHT - 200, y), 70).append(new_circle(vec2(RIGHT - 200, y), 32));
let band = new_canvas().add(ring, heavy).add(ring.hatch(8.0, #{ angle: -0.6 }), CAPTION);
regions.add(ground.call(vec2(RIGHT - 200, y)).add(band, #{ covers: ring, reach: 12 }));
tag.call(regions, "covers: a ring, its hole a hole; reach: 12", RIGHT - 400, y + 110);
y = TOP + 350;
regions.add(caption("path.contains(p, #{ fill_rule }): whether a point is inside the path's shape;", y));
regions.add(caption("path.distance_to(p): how far it is from the path's line, inside or out", y + 34));
y += 170;
let moon = new_circle(vec2(LEFT + 190, y), 105).subtract(new_circle(vec2(LEFT + 250, y - 40), 88));
regions.add(moon, LINE);
for p in distribute_points("grid", 900, new_rectangle(vec2(LEFT + 190, y), 300, 250)) {
	let far = moon.distance_to(p);
	if moon.contains(p) {
		regions.add(new_circle(p, 2.4), CAPTION);
	} else if far < 40.0 {
		regions.add(new_circle(p, 2.2 - far / 20.0), LINE);
	}
}
tag.call(regions, "inside in red; outside, smaller the farther", LEFT + 10, y + 140);
let pentagram = |at| new_polyline((0..=5).map(|k| at + vec2((k * 4 * PI() / 5.0 - PI() / 2.0).cos(), (k * 4 * PI() / 5.0 - PI() / 2.0).sin()) * 105.0));
for (rule, i) in ["holes", "evenodd"] {
	let at = vec2(RIGHT - 370 + i * 250, y + 10);
	let star = pentagram.call(at);
	regions.add(star, LINE);
	for p in distribute_points("grid", 625, new_rectangle(at, 220, 220)) {
		if star.contains(p, #{ fill_rule: rule }) {
			regions.add(new_circle(p, 2.0), CAPTION);
		}
	}
	tag.call(regions, `fill_rule: ${rule}`, at.x - 80, y + 140);
}
y = TOP + 700;
regions.add(caption("distribute_points(kind, count, region, #{ avoid, clearance, extra }): points scattered", y));
regions.add(caption("through a region, a path, kept out of a shape and a clearance round it", y + 34));
y += 165;
let pool = new_circle(vec2(LEFT + 190, y), 100);
let stone = new_star(vec2(LEFT + 190, y), 50, 20, 5);
regions.add(pool, LINE).add(stone, heavy);
for p in distribute_points("poisson_disk", 360, pool, #{ seed: 5, avoid: stone, clearance: 10 }) {
	regions.add(new_circle(p, 1.6), LINE);
}
tag.call(regions, "a circle, avoid: a star, clearance: 10", LEFT + 10, y + 130);
let field = new_ellipse(vec2(RIGHT - 250, y), 230, 95);
regions.add(field, LINE);
for p in distribute_points("poisson_disk", 140, field, #{ seed: 8, extra: [[1.0, 6.0]] }) {
	regions.add(new_circle(p.xy(), p.z), if p.z > 4.0 { CAPTION } else { LINE });
}
tag.call(regions, "an ellipse, extra: [[1, 6]], a size for each", RIGHT - 480, y + 130);
y = TOP + 1040;
regions.add(caption("seed(n): canvases draw on streams of their own, counted from the seed, so the first", y));
regions.add(caption("made after seed(n) draws the same wherever it is, and a canvas added earlier moves only those after it", y + 34));
y += 100;
let rough = new_style(new_brush_style(INK, "Ink Pen", #{ brush_size: 1.6, min_pressure: 0.4, max_pressure: 0.8 }), new_handwriting_style(#{ passes: 4, pass_end_jitter: 9 }));
let loop_at = |x| new_wave(vec2(x, y), vec2(x + 260, y), #{ amplitude: 18.0 });
seed(31);
let first = new_canvas().add(loop_at.call(LEFT + 10), rough);
seed(31);
let again = new_canvas().add(loop_at.call(LEFT + 370), rough);
let next = new_canvas().add(loop_at.call(LEFT + 730), rough);
regions.add(first).add(again).add(next);
tag.call(regions, "seed(31), a canvas", LEFT + 10, y + 55);
tag.call(regions, "seed(31) again: the same", LEFT + 370, y + 55);
tag.call(regions, "the next canvas: its own", LEFT + 730, y + 55);
book.bind("appendix", regions);

// Symbols with names and what they stand for: a symbol set of `symbols`,
// each { name, glyph, glyphset, association }, from glyphsets of their own.
// set.names, set.associations; the symbol_legend illustration.
let named = sheet("appendix");
named.add(subhead("named symbols", TOP));
named.add(caption("a symbol set's symbols, each #{ name, glyph, glyphset, association }, from a glyphset", TOP + 50));
named.add(caption("of its own if it gives one: symbol_set(\"seven_signs\"); set.names, set.associations", TOP + 84));
let signs = symbol_set("seven_signs");
assert(signs.names[0] == "sun" && signs.associations[0][1] == "fire", "a symbol's name and what it stands for");
let y = TOP + 160;
for (name, k) in signs.names {
	let said = signs.associations[k].reduce(|all, a| if all == "" { a } else { all + ", " + a }, "");
	named.add(write_at(signs.text([k]), vec2(LEFT + 30, y + k * 62), #{ type: #{ glyph_scale: 44.0 } }));
	named.add(write(`${k}  ${name}`, LEFT + 80, y + k * 62, 24));
	named.add(write_in(said, LEFT + 330, y + k * 62, 20, CAPTION, PLAIN));
}
y = TOP + 640;
named.add(caption("illustration(\"symbol_legend\", #{ numbers, associations, cell }).run(#{ symbol_set }): a key to a set", y));
let legend = illustration("symbol_legend", #{ numbers: true, associations: true, cell: 140.0, gap: 3.0, name_size: 18.0 }).run(#{ symbol_set: signs })[0];
named.add(legend.translate_by(vec2(LEFT, y + 50)));
y += 330;
named.add(caption("only the symbols asked for, in their order, names only: #{ symbols: [6, 0, 3] }", y));
let some = illustration("symbol_legend", #{ cell: 160.0 }).run(#{ symbols: [6, 0, 3], symbol_set: signs })[0];
named.add(some.translate_by(vec2(LEFT, y + 50)));
book.bind("appendix", named);

// Counting round a base: modular::, in journals and lock files alike.
let counting = sheet("appendix");
counting.add(subhead("modular arithmetic", TOP));
counting.add(caption("modular:: counts round a base, as a reader does by hand; unlike %, never below 0", TOP + 50));
let sums = [
	["modular::gcd(84, 36)", modular::gcd(84, 36)],
	["modular::lcm(4, 6)", modular::lcm(4, 6)],
	["modular::bezout(5, 7)", modular::bezout(5, 7)],
	["modular::reduce(-3, 7)", modular::reduce(-3, 7)],
	["modular::inverse(5, 7)", modular::inverse(5, 7)],
	["modular::power(3, 4, 7)", modular::power(3, 4, 7)],
	["modular::power(3, -1, 7)", modular::power(3, -1, 7)],
	["modular::units(12)", modular::units(12)],
	["modular::totient(27)", modular::totient(27)],
	["modular::factors(360)", modular::factors(360)],
	["modular::is_prime(101)", modular::is_prime(101)],
	["modular::order(2, 7)", modular::order(2, 7)],
	["modular::primitive_roots(7)", modular::primitive_roots(7)],
	["modular::residues(7)", modular::residues(7)],
];
let y = TOP + 120;
for (row, k) in sums {
	counting.add(write(row[0], LEFT, y + k * 44, 24));
	counting.add(write_in(`${row[1]}`, LEFT + 470, y + k * 44, 24, CAPTION, PLAIN));
}
let crt = modular::crt([2, 3], [5, 7]);
y += 14 * 44;
counting.add(write("modular::crt([2, 3], [5, 7])", LEFT, y, 24));
counting.add(write_in(`value ${crt.value}, modulus ${crt.modulus}`, LEFT + 470, y, 24, CAPTION, PLAIN));
// Multiplying by 3 round 7 a ring: 3 is a primitive root, so one cycle
// visits every unit.
let ring_at = vec2(RIGHT - 150, TOP + 330);
let place = |x| ring_at + vec2((x * 2.0 * PI() / 7.0 - PI() / 2.0).cos(), (x * 2.0 * PI() / 7.0 - PI() / 2.0).sin()) * 110.0;
for x in 0..7 {
	counting.add(new_circle(place.call(x), 4.0), LINE);
	counting.add(write_at(`${x}`, place.call(x) * 1.0 + (place.call(x) - ring_at).normalized() * 26.0, #{ style: TEXT, type: new_type_style(PLAIN, 22) }));
	if x > 0 {
		let to = modular::reduce(3 * x, 7);
		counting.add(new_line(place.call(x), place.call(to)), CAPTION);
	}
}
counting.add(write_in("x to 3x, round 7", RIGHT - 250, TOP + 500, 20, CAPTION, PLAIN));
book.bind("appendix", counting);

// Deduction: the affine_law lock shows evidence of its law, never the law,
// and unlocks only when the evidence leaves one; evidence:: picks and
// checks the facts, evidence_notes draws them, result.solution says how.
let deduced = sheet("appendix");
deduced.add(subhead("deduction locks", TOP));
deduced.add(caption("new_lock(...).add(\"law\", \"affine_law\", #{ base, law, seed, kinds, spare }): x to ax + b round the base,", TOP + 50));
deduced.add(caption("its page the evidence (an Evidence) and the coded text; unlocking finds the one law that fits", TOP + 84));
let lamps = new_lock("lamps").add("law", "affine_law", #{ base: 7, seed: 11, kinds: ["maps", "stays", "swaps"] });
let ran = lamps.run(#{ plain_text: symbols(7, "CEBAGFD") });
assert(lamps.unlock(ran).text("plain_text") == "CEBAGFD", "unlocked from the evidence alone");
let y = TOP + 150;
deduced.add(caption("the evidence, illustration(\"evidence_notes\"): pairs as marks, the rest in a voice", y));
let notes = illustration("evidence_notes", #{ width: 560.0, size: 48.0, note_size: 24.0 }).run(#{ evidence: ran.get("evidence").value(), symbol_set: signs })[0];
deduced.add(notes.translate_by(vec2(LEFT, y + 40)));
deduced.add(caption("the coded text, symbol_rows", y + 230));
let coded = illustration("symbol_rows", #{ per_row: 7, size: 48.0, gap: 22.0 }).run(#{ symbols: ran.get("cipher_text"), symbol_set: signs })[0];
deduced.add(coded.translate_by(vec2(LEFT, y + 260)));
deduced.add(caption("refer: \"association\", table: false", y + 360));
let told = illustration("evidence_notes", #{ refer: "association", table: false, width: 900.0, note_size: 24.0 }).run(#{ evidence: ran.get("evidence").value(), symbol_set: signs })[0];
deduced.add(told.translate_by(vec2(LEFT, y + 370)));
y = TOP + 640;
let solved = ran.solution("law");
deduced.add(caption("result.solution(\"law\"): its steps, hints from the vaguest, and effort", y));
for (step, k) in solved.steps {
	deduced.add(write(`${k + 1}. ${step.rule}`, LEFT, y + 46 + k * 36, 22));
}
for (hint, k) in solved.hints {
	deduced.add(write_in(hint, LEFT + 330, y + 46 + k * 36, 20, CAPTION, PLAIN));
}
let effort = solved.effort;
deduced.add(write(`effort: ${effort.candidates} laws weighed, ${effort.facts} facts, numbers up to ${effort.largest_number}, ${effort.tables} table`, LEFT, y + 46 + 5 * 36 + 10, 22));
y = TOP + 940;
deduced.add(caption("evidence::choose(law, laws, #{ kinds, seed, spare }): the fewest true facts that leave only law;", y));
deduced.add(caption("evidence::holds(fact, law), evidence::fits(evidence, law), evidence::fitting(evidence, laws)", y + 34));
let shifts = [];
for b in 0..5 {
	let t = [];
	for x in 0..5 { t.push(modular::reduce(x + b, 5)); }
	shifts.push(t);
}
let picked = evidence::choose(shifts[2], shifts, #{ seed: 4, spare: 1 });
let first = picked.facts[0];
deduced.add(write(`the shifts round 5: ${picked.facts.len()} facts, the first ${first.fact} ${first.symbols}`, LEFT, y + 90, 22));
deduced.add(write(`holds of the law: ${evidence::holds(first, shifts[2])}; fits another: ${evidence::fits(picked, shifts[3])}; fitting: ${evidence::fitting(picked, shifts)}`, LEFT, y + 130, 22));
deduced.add(caption("a lock file's candidates(o, outputs) must find one answer; solution(o, inputs, outputs) says how", y + 190));
deduced.add(caption("journalbuild NAME --answers writes them all out, answers.md beside each entry's pages", y + 224));
book.bind("appendix", deduced);

// Clue text: lib/clues says an Evidence fact in a voice, a content file of
// "kind: template" lines, by the symbols' names or what they stand for.
import "lib/clues" as clues;
let clued = sheet("appendix");
clued.add(subhead("clue text", TOP));
clued.add(caption("import \"lib/clues\" as clues; clues::phrase(fact, set, #{ voice, refer, seed }): a fact said", TOP + 50));
clued.add(caption("in a voice, clues::voice(content(\"voice_scholar\")): lines of kind: template", TOP + 84));
let facts = [#{ fact: "maps", symbols: [0, 3] }, #{ fact: "stays", symbols: [6] }, #{ fact: "swaps", symbols: [1, 4] }, #{ fact: "returns", symbols: [2], times: 3 }];
let scholar = clues::voice(content("voice_scholar"));
let crier = clues::voice("maps: hear ye: {x} is now {y}!\nstays: {x} stays put, by order.\nswaps: {x} and {y}, swapped, by order.\nreturns: {x} comes back every {times} days.");
let y = TOP + 160;
for (pair, v) in [["the scholar, by name", #{ voice: scholar }], ["the scholar, by association", #{ voice: scholar, refer: "association", seed: 2 }], ["a town crier, a voice of its own", #{ voice: crier }]] {
	clued.add(caption(pair[0], y));
	for (f, k) in facts {
		let said = clues::phrase(f, signs, pair[1]);
		clued.add(write_block(said, vec2(LEFT + 20, y + 44 + k * 40), 960, #{ style: TEXT, type: new_type_style(PLAIN, 22) }).canvas);
	}
	y += 240;
}
book.bind("appendix", clued);

// Operation tables: tables:: builds a group's table, disguises it, blanks
// cells and reads it, in journals and lock files alike; operation_table
// draws one.
let tabled = sheet("appendix");
tabled.add(subhead("operation tables", TOP));
tabled.add(caption("tables:: builds groups' tables (an OperationTable: how any two symbols combine), disguises and", TOP + 50));
tabled.add(caption("blanks them, and reads what a reader would; let d3 = tables::dihedral(3), a triangle's turns and flips", TOP + 84));
let d3 = tables::dihedral(3);
let table_facts = [
	["tables::cyclic(5).base", tables::cyclic(5).base],
	["tables::units(9).base", tables::units(9).base],
	["tables::identity(d3)", tables::identity(d3)],
	["tables::inverse(d3, 1)", tables::inverse(d3, 1)],
	["tables::order(d3, 4)", tables::order(d3, 4)],
	["tables::is_group(d3)", tables::is_group(d3)],
	["tables::is_commutative(d3)", tables::is_commutative(d3)],
	["tables::is_latin(d3)", tables::is_latin(d3)],
	["tables::generators(d3)", tables::generators(d3)],
	["tables::subgroups(d3).len()", tables::subgroups(d3).len()],
];
let y = TOP + 150;
for (row, k) in table_facts {
	tabled.add(write(row[0], LEFT, y + k * 44, 24));
	tabled.add(write_in(`${row[1]}`, LEFT + 400, y + k * 44, 24, CAPTION, PLAIN));
}
// Disguised and blanked, as the operation_table lock makes a page.
let disguised = tables::relabel(d3, [4, 0, 5, 2, 1, 3]);
let lost = tables::blank(disguised, [[0, 2], [1, 1], [1, 4], [2, 5], [3, 0], [3, 3], [4, 2], [5, 4], [5, 1], [2, 2]]);
y = TOP + 620;
tabled.add(caption("disguised, tables::relabel(d3, [4, 0, 5, 2, 1, 3]); ten cells lost, tables::blank(t, [[0, 2], ...])", y));
tabled.add(write("tables::identity of the disguise", LEFT, y + 60, 24));
tabled.add(write_in(`${tables::identity(disguised)}`, LEFT + 560, y + 60, 24, CAPTION, PLAIN));
tabled.add(write("tables::completions(lost).len()", LEFT, y + 104, 24));
tabled.add(write_in(`${tables::completions(lost).len()}, one way only`, LEFT + 560, y + 104, 24, CAPTION, PLAIN));
tabled.add(write("tables::completions(lost, #{ limit: 5 })", LEFT, y + 148, 24));
tabled.add(write_in(`${tables::completions(lost, #{ limit: 5 }).len()}`, LEFT + 560, y + 148, 24, CAPTION, PLAIN));
let rows_fill = tables::forced(lost);
tabled.add(write("tables::forced(lost).filled", LEFT, y + 192, 24));
tabled.add(write_in(`${rows_fill.filled} by rows and columns alone`, LEFT + 560, y + 192, 24, CAPTION, PLAIN));
// The illustration, its blanks three ways.
let ty = TOP + 150;
tabled.add(write_in("illustration(\"operation_table\")", RIGHT - 340, ty, 22, CAPTION, PLAIN));
let grid = illustration("operation_table", #{ size: 30.0, cell: 46.0 }).run(#{ table: lost, symbol_set: signs })[0];
tabled.add(grid.translate_by(vec2(RIGHT - 340, ty + 30)));
y = TOP + 890;
for (how, k) in ["empty", "smudged", "torn"] {
	let x = LEFT + k * 340;
	tabled.add(write_in(`blanks: "${how}"`, x, y, 22, CAPTION, PLAIN));
	let drawn = illustration("operation_table", #{ size: 26.0, cell: 40.0, blanks: how, seed: 2 }).run(#{ table: lost, symbol_set: signs })[0];
	tabled.add(drawn.translate_by(vec2(x, y + 30)));
}
book.bind("appendix", tabled);

// Tables as locks: operation_table writes a message as pairs read off a
// group's table shown with cells lost; the reader fills it first.
let concord = sheet("appendix");
concord.add(subhead("table locks", TOP));
concord.add(caption("new_lock(...).add(\"t\", \"operation_table\", #{ base, group, seed, identity, deeper }): each symbol a pair", TOP + 50));
concord.add(caption("x then y, read at x's row and y's column of a table the page shows with cells lost", TOP + 84));
let concord_lock = new_lock("concord").add("t", "operation_table", #{ base: 6, group: "dihedral", seed: 3, identity: true });
let concord_ran = concord_lock.run(#{ plain_text: symbols(6, "BEAD") });
// Plain has no raised dot or powers: a.b, r6, r backwards.
let plainly = |t| { let s = t; s.replace("⁻¹", " backwards"); s.replace("·", "."); s.replace("^", ""); s };
assert(concord_lock.unlock(concord_ran).text("plain_text") == "BEAD", "filled from the page alone");
let y = TOP + 150;
concord.add(caption("the table, illustration(\"operation_table\", #{ blanks: \"smudged\" })", y));
let concord_grid = illustration("operation_table", #{ size: 30.0, cell: 50.0, blanks: "smudged", seed: 3 }).run(#{ table: concord_ran.get("table").value(), symbol_set: signs })[0];
concord.add(concord_grid.translate_by(vec2(LEFT, y + 30)));
concord.add(write_in("the pairs, symbol_rows #{ group: 2 }", LEFT + 480, y + 30, 22, CAPTION, PLAIN));
let concord_pairs = illustration("symbol_rows", #{ per_row: 4, group: 2, size: 44.0, gap: 8.0, group_gap: 40.0 }).run(#{ symbols: concord_ran.get("pairs"), symbol_set: signs })[0];
concord.add(concord_pairs.translate_by(vec2(LEFT + 480, y + 40)));
concord.add(write_in("with identity: true, its evidence says", LEFT + 480, y + 200, 22, CAPTION, PLAIN));
let concord_said = clues::phrase(concord_ran.get("evidence").value().facts[0], signs);
concord.add(write_block(concord_said, vec2(LEFT + 480, y + 240), 500, #{ style: TEXT, type: new_type_style(PLAIN, 22) }).canvas);
y = TOP + 620;
let concord_how = concord_ran.solution("t");
concord.add(caption("result.solution(\"t\"): its steps, and effort", y));
for (step, k) in concord_how.steps {
	concord.add(write(`${k + 1}. ${step.rule}`, LEFT, y + 46 + k * 36, 22));
}
let concord_effort = concord_how.effort;
concord.add(write(`effort: ${concord_effort.candidates} cells lost, ${concord_effort.facts} shown, ${concord_effort.tables} table`, LEFT, y + 46 + 4 * 36 + 10, 22));
y = TOP + 900;
concord.add(caption("deeper: 3 loses three more, each needing combining to be associative to fill", y));
let deep_lock = new_lock("deep").add("t", "operation_table", #{ base: 6, seed: 6, deeper: 3 });
let deep_ran = deep_lock.run(#{ plain_text: symbols(6, "BC") });
let deep_grid = illustration("operation_table", #{ size: 26.0, cell: 40.0, blanks: "torn", seed: 6 }).run(#{ table: deep_ran.get("table").value(), symbol_set: signs })[0];
concord.add(deep_grid.translate_by(vec2(LEFT, y + 30)));
let deep_how = deep_ran.solution("t");
for (step, k) in deep_how.steps {
	concord.add(write_block(plainly.call(step.text), vec2(LEFT + 360, y + 40 + k * 70), 640, #{ style: TEXT, type: new_type_style(PLAIN, 18) }).canvas);
}
book.bind("appendix", concord);

// The seal: seal_turnings writes each symbol as a word of turns and flips
// of a seal with the symbols round its rim; the one at the top is meant.
// And clue text for tables' facts.
let sealed = sheet("appendix");
sealed.add(subhead("seal turnings, and tables' clues", TOP));
sealed.add(caption("new_lock(...).add(\"s\", \"seal_turnings\", #{ base, seed, shortest, longest }): each symbol a word of", TOP + 50));
sealed.add(caption("r (the rim a place clockwise) and f (turned over, the top kept); illustration(\"seal_turnings\") draws them", TOP + 84));
let seal_lock = new_lock("seal").add("s", "seal_turnings", #{ base: 7, seed: 1 });
let seal_ran = seal_lock.run(#{ plain_text: symbols(7, "DAGC") });
assert(seal_lock.unlock(seal_ran).text("plain_text") == "DAGC", "the seal read back");
let seal_words = seal_ran.get("turnings").value();
let y = TOP + 150;
let seal_drawn = illustration("seal_turnings", #{ size: 40.0, mark: 26.0, gap: 34.0 }).run(#{ turnings: seal_words, symbol_set: signs })[0];
let sb = seal_drawn.bounds();
sealed.add(seal_drawn.translate_by(vec2(W / 2.0 - (sb.min.x + sb.max.x) / 2.0, y)));
y = TOP + 540;
sealed.add(write(`turnings: "${seal_words}"`, LEFT, y, 22));
let seal_how = seal_ran.solution("s");
for (step, k) in seal_how.steps {
	sealed.add(write_block(`${k + 1}. ${plainly.call(step.text)}`, vec2(LEFT, y + 40 + k * 66), 1000, #{ style: TEXT, type: new_type_style(PLAIN, 18) }).canvas);
}
y = TOP + 860;
sealed.add(caption("clues::phrase says tables' facts too: product, identity, undoes, order ({z} a product's third)", y));
let table_said = [#{ fact: "product", symbols: [1, 2, 4] }, #{ fact: "identity", symbols: [3] }, #{ fact: "undoes", symbols: [5, 6] }, #{ fact: "order", symbols: [2], times: 7 }];
for (f, k) in table_said {
	let said = clues::phrase(f, signs, #{ refer: if k % 2 == 0 { "name" } else { "association" } });
	sealed.add(write_block(said, vec2(LEFT + 20, y + 44 + k * 40), 960, #{ style: TEXT, type: new_type_style(PLAIN, 22) }).canvas);
}
book.bind("appendix", sealed);

// Solution text in plain's characters: plain has no ≡, ×, raised dot,
// arrows or powers.
let plain_math = |t| {
	let s = t;
	for pair in [["≡", "="], ["×", "x"], ["·", "."], ["⁻¹", " inverse"], ["²", " squared"], ["→", "->"], ["≠", "isn't"], ["–", "-"], ["−", "-"], ["…", "..."]] {
		s.replace(pair[0], pair[1]);
	}
	s
};
// A lock's solution steps as numbered blocks from y down, each gap apart.
let steps_from = |page, how, x, y, width, size, gap| {
	for (step, k) in how.steps {
		page.add(write_block(`${k + 1}. ${step.rule}: ${plain_math.call(step.text)}`, vec2(x, y + k * gap), width, #{ style: TEXT, type: new_type_style(PLAIN, size) }).canvas);
	}
};

// Cycles: permutation:: reckons with rearrangements as tables; cycle_law
// shows one once and a few of what it did turned k times over, and
// cycle_ring draws it as its cycles.
let cycled = sheet("appendix");
cycled.add(subhead("cycles", TOP));
cycled.add(caption("permutation:: reckons with rearrangements as tables, t[x] what x becomes; let t = [2, 6, 1, 5, 4, 3, 0]", TOP + 50));
let t = [2, 6, 1, 5, 4, 3, 0];
let perm_facts = [
	["permutation::cycles(t)", permutation::cycles(t)],
	["permutation::from_cycles(7, [[0, 2, 1], [3, 5]])", permutation::from_cycles(7, [[0, 2, 1], [3, 5]])],
	["permutation::compose(t, t)", permutation::compose(t, t)],
	["permutation::power(t, 3)", permutation::power(t, 3)],
	["permutation::power(t, -1)", permutation::power(t, -1)],
	["permutation::order(t)", permutation::order(t)],
	["permutation::inverse(t)", permutation::inverse(t)],
];
let y = TOP + 120;
for (row, k) in perm_facts {
	cycled.add(write(row[0], LEFT, y + k * 42, 20));
	cycled.add(write_in(`${row[1]}`, LEFT + 470, y + k * 42, 20, CAPTION, PLAIN));
}
cycled.add(write_in("illustration(\"cycle_ring\")", RIGHT - 300, y - 10, 20, CAPTION, PLAIN));
let ring_of_t = illustration("cycle_ring", #{ size: 36.0 }).run(#{ rearrangement: t, symbol_set: signs })[0];
cycled.add(ring_of_t.translate_by(vec2(RIGHT - 300, y + 10)));
y = TOP + 470;
cycled.add(caption("new_lock(...).add(\"c\", \"cycle_law\", #{ base, seed, k, kinds, spare, steer }): a text rearranged k times over,", y));
cycled.add(caption("the page showing the rearrangement once and a few of what the turning did, never k", y + 34));
let cycle_lock = new_lock("turned").add("c", "cycle_law", #{ base: 7, seed: 1 });
let cycle_ran = cycle_lock.run(#{ plain_text: symbols(7, "CEBAGFD") });
assert(cycle_lock.unlock(cycle_ran).text("plain_text") == "CEBAGFD", "turned back from the page alone");
let cycle_drawn = illustration("cycle_ring", #{ size: 36.0 }).run(#{ rearrangement: cycle_ran.get("rearrangement"), symbol_set: signs })[0];
cycled.add(cycle_drawn.translate_by(vec2(LEFT, y + 80)));
let cycle_notes = illustration("evidence_notes", #{ width: 520.0, size: 40.0, note_size: 20.0 }).run(#{ evidence: cycle_ran.get("evidence").value(), symbol_set: signs })[0];
cycled.add(write_in("turned, evidence_notes", LEFT + 420, y + 80, 20, CAPTION, PLAIN));
cycled.add(cycle_notes.translate_by(vec2(LEFT + 420, y + 110)));
cycled.add(write_in("the coded text", LEFT + 420, y + 290, 20, CAPTION, PLAIN));
let cycle_coded = illustration("symbol_rows", #{ per_row: 7, size: 40.0, gap: 18.0 }).run(#{ symbols: cycle_ran.get("cipher_text"), symbol_set: signs })[0];
cycled.add(cycle_coded.translate_by(vec2(LEFT + 420, y + 320)));
y = TOP + 900;
cycled.add(caption("result.solution(\"c\")", y));
steps_from.call(cycled, cycle_ran.solution("c"), LEFT, y + 40, 1000, 18, 80);
book.bind("appendix", cycled);

// Counting out and change ringing: a ring counted out by every k-th, and
// bells rung by a method, each a deduction from what the page gives.
let rung = sheet("appendix");
rung.add(subhead("counting out and change ringing", TOP));
rung.add(caption("new_lock(...).add(\"o\", \"counting_out\", #{ base, seed, k }): a text round a ring, read in the order", TOP + 50));
rung.add(caption("the places fall as every k-th is counted out; the page gives the first to fall, never k", TOP + 84));
let out_lock = new_lock("ring").add("o", "counting_out", #{ base: 27, seed: 2 });
let out_ran = out_lock.run(#{ plain_text: symbols(27, "HUNT THE WREN") });
assert(out_lock.unlock(out_ran).text("plain_text") == "HUNT THE WREN", "counted out from the page alone");
let y = TOP + 140;
let out_drawn = illustration("counting_out", #{ size: 30.0, number_size: 16.0 }).run(#{ ring: out_ran.get("ring") })[0];
rung.add(write_in("illustration(\"counting_out\")", LEFT, y, 20, CAPTION, PLAIN));
rung.add(out_drawn.translate_by(vec2(LEFT, y + 30)));
rung.add(write(`falls: "${out_ran.get("falls").value()}"`, LEFT + 480, y + 40, 22));
steps_from.call(rung, out_ran.solution("o"), LEFT + 480, y + 90, 520, 18, 100);
y = TOP + 640;
rung.add(caption("new_lock(...).add(\"b\", \"change_ringing\", #{ base, seed, most }): bells rung from rounds by a method;", y));
rung.add(caption("each symbol the bell leading a row the page numbers; illustration(\"change_ringing\") rings it out", y + 34));
let bell_lock = new_lock("bells").add("b", "change_ringing", #{ base: 5, seed: 1, most: 60 });
let bell_ran = bell_lock.run(#{ plain_text: symbols(5, "BEAD") });
assert(bell_lock.unlock(bell_ran).text("plain_text") == "BEAD", "rung back from the page alone");
let method = bell_ran.get("method").value();
rung.add(write(`method: "${method}"   rows: "${bell_ran.get("rows").value()}"`, LEFT, y + 90, 22));
let bells_drawn = illustration("change_ringing", #{ bells: 5, size: 22.0, number_size: 14.0, per_column: 11, line_bell: 1 }).run(#{ method: method, symbol_set: signs })[0];
rung.add(bells_drawn.translate_by(vec2(LEFT, y + 140)));
book.bind("appendix", rung);

// Sequences and classes: a running key carried on from its opening
// terms, and a cover text sorted into two classes by a hidden rule; with
// clue text for cycles and classes.
let classed = sheet("appendix");
classed.add(subhead("sequences, classes, and their clues", TOP));
classed.add(caption("new_lock(...).add(\"s\", \"sequence_key\", #{ base, rule, seed, spare }): a sequence's terms added on, the page", TOP + 50));
classed.add(caption("giving its opening and its kind of rule, never the rule", TOP + 84));
let y = TOP + 150;
for (rule, k) in [["progression", 27, "LANTERN"], ["powers", 23, "BEACON"], ["recurrence", 27, "CANDLE"]] {
	let seq_lock = new_lock("seq").add("s", "sequence_key", #{ base: rule[1], rule: rule[0], seed: 1 });
	let seq_ran = seq_lock.run(#{ plain_text: symbols(rule[1], rule[2]) });
	assert(seq_lock.unlock(seq_ran).text("plain_text") == rule[2], "carried on from the opening");
	classed.add(write(`rule: "${rule[0]}", base ${rule[1]}`, LEFT, y + k * 44, 22));
	classed.add(write_in(`opening ${seq_ran.get("opening").symbols()}, coded "${seq_ran.text("cipher_text")}"`, LEFT + 340, y + k * 44, 20, CAPTION, PLAIN));
}
y = TOP + 330;
classed.add(caption("new_lock(...).add(\"t\", \"two_classes\", #{ base, rule, message_base, seed, spare }): a cover text, each symbol", y));
classed.add(caption("blessed or cursed, a bit; the page labels a few, and the rule (residues, units, or neither) is the reader's", y + 34));
let class_lock = new_lock("cover").add("t", "two_classes", #{ base: 11, rule: "residues", seed: 1 });
let class_ran = class_lock.run(#{ plain_text: symbols(27, "OK") });
assert(class_lock.unlock(class_ran).text("plain_text") == "OK", "sorted from the labels alone");
let labels = class_ran.get("evidence").value().facts;
let said_labels = labels.map(|f| `${f.symbols[0]} is ${if f.times == 1 { "blessed" } else { "cursed" }}`);
classed.add(write(`labels: ${said_labels.reduce(|a, b| if a == "" { b } else { a + "; " + b }, "")}`, LEFT, y + 90, 20));
classed.add(write(`cover: ${class_ran.get("cover_text").symbols()}`, LEFT, y + 130, 20));
steps_from.call(classed, class_ran.solution("t"), LEFT, y + 180, 1000, 18, 60);
y = TOP + 840;
classed.add(caption("clues::phrase says cycles and classes too: cycle [a, b, c], class [x] with times its class", y));
classed.add(caption("(the words for 0 and 1 the classes option: [\"cursed\", \"blessed\"] unless given)", y + 34));
let more_said = [
	[#{ fact: "cycle", symbols: [0, 3, 5] }, #{}],
	[#{ fact: "class", symbols: [2], times: 1 }, #{}],
	[#{ fact: "class", symbols: [4], times: 0 }, #{ classes: ["unlucky", "lucky"], refer: "association" }],
];
for (said, k) in more_said {
	classed.add(write_block(clues::phrase(said[0], signs, said[1]), vec2(LEFT + 20, y + 90 + k * 44), 960, #{ style: TEXT, type: new_type_style(PLAIN, 22) }).canvas);
}
book.bind("appendix", classed);

// Reckoning: an odd calendar's weekdays, a table of powers round a prime,
// and a loom woven along its diagonal: each with its illustration.
let reckoned = sheet("appendix");
reckoned.add(subhead("calendars, powers and looms", TOP));
reckoned.add(caption("new_lock(...).add(\"c\", \"calendar_reckoning\", #{ base, months, leap, years, seed }): each symbol a date's weekday", TOP + 50));
let cal_lock = new_lock("days").add("c", "calendar_reckoning", #{ base: 7, seed: 2 });
let cal_ran = cal_lock.run(#{ plain_text: symbols(7, "BAGGED") });
assert(cal_lock.unlock(cal_ran).text("plain_text") == "BAGGED", "reckoned from the anchor");
let y = TOP + 100;
let leaf_drawn = illustration("calendar_leaf", #{ size: 26.0, number_size: 15.0 }).run(#{
	months: cal_ran.get("months").value(), anchor: cal_ran.get("anchor").value(), anchor_day: cal_ran.get("anchor_day"), symbol_set: signs,
})[0];
reckoned.add(write_in("illustration(\"calendar_leaf\")", LEFT, y, 20, CAPTION, PLAIN));
reckoned.add(leaf_drawn.translate_by(vec2(LEFT, y + 30)));
reckoned.add(write_block(`months: "${cal_ran.get("months").value()}"; anchor ${cal_ran.get("anchor").value()}; dates: "${cal_ran.get("dates").value()}"`,
	vec2(LEFT + 480, y + 40), 520, #{ style: TEXT, type: new_type_style(PLAIN, 20) }).canvas);
y = TOP + 520;
reckoned.add(caption("new_lock(...).add(\"i\", \"index_table\", #{ base, message_base, seed, spare }): powers of a hidden root round a prime", y));
let idx_lock = new_lock("powers").add("i", "index_table", #{ base: 11, seed: 1 });
let idx_ran = idx_lock.run(#{ plain_text: symbols(27, "HI") });
assert(idx_lock.unlock(idx_ran).text("plain_text") == "HI", "indexed from the entries shown");
let pt = illustration("power_table", #{ number_size: 18.0 }).run(#{ powers: idx_ran.get("powers").value() })[0];
reckoned.add(write_in("illustration(\"power_table\")", LEFT, y + 50, 20, CAPTION, PLAIN));
reckoned.add(pt.translate_by(vec2(LEFT, y + 80)));
reckoned.add(write(`coded: ${idx_ran.get("cipher_text").symbols()}`, LEFT, y + 210, 20));
y = TOP + 800;
reckoned.add(caption("new_lock(...).add(\"l\", \"residue_loom\", #{ base, rows, columns, seed, spare }): woven along the diagonal", y));
let loom_lock = new_lock("loom").add("l", "residue_loom", #{ base: 27, rows: 4, columns: 7, seed: 1 });
let loom_ran = loom_lock.run(#{ plain_text: symbols(27, "LOOM") });
assert(loom_lock.unlock(loom_ran).text("plain_text") == "LOOM", "read off the cloth");
let loom_drawn = illustration("residue_loom", #{ rows: 4, columns: 7, cell: 44.0, number_size: 16.0 }).run(#{ loom: loom_ran.get("loom").value() })[0];
reckoned.add(write_in("illustration(\"residue_loom\")", LEFT, y + 50, 20, CAPTION, PLAIN));
reckoned.add(loom_drawn.translate_by(vec2(LEFT, y + 80)));
reckoned.add(write(`rows ${loom_ran.get("rows").symbols()}`, LEFT + 480, y + 120, 20));
reckoned.add(write(`cols ${loom_ran.get("cols").symbols()}`, LEFT + 480, y + 160, 20));
book.bind("appendix", reckoned);

// Squares and weaves: a sigil over a planetary square, and cloth woven by
// a rule with a message knotted against it.
let woven_sheet = sheet("appendix");
woven_sheet.add(subhead("squares and weaves", TOP));
woven_sheet.add(caption("new_lock(...).add(\"m\", \"magic_square\", #{ base, order, seed, spare }): a name as a sigil over a kamea,", TOP + 50));
woven_sheet.add(caption("most numbers gone; illustration(\"kamea_sigil\") draws the square and the sigil", TOP + 84));
let kamea_lock = new_lock("kamea").add("m", "magic_square", #{ base: 27, order: 6, seed: 4 });
let kamea_ran = kamea_lock.run(#{ plain_text: symbols(27, "SORATH") });
assert(kamea_lock.unlock(kamea_ran).text("plain_text") == "SORATH", "filled and traced");
let y = TOP + 140;
let kamea_drawn = illustration("kamea_sigil", #{ cell: 64.0, number_size: 16.0 }).run(#{ square: kamea_ran.get("square").value(), trace: kamea_ran.get("trace").value() })[0];
woven_sheet.add(kamea_drawn.translate_by(vec2(LEFT, y)));
woven_sheet.add(write_in("show_square: false", LEFT + 500, y, 20, CAPTION, PLAIN));
let bare = illustration("kamea_sigil", #{ cell: 40.0, show_square: false }).run(#{ square: kamea_ran.get("square").value(), trace: kamea_ran.get("trace").value() })[0];
woven_sheet.add(bare.translate_by(vec2(LEFT + 500, y + 30)));
woven_sheet.add(write(`trace: "${kamea_ran.get("trace").value()}"`, LEFT + 500, y + 300, 20));
y = TOP + 560;
woven_sheet.add(caption("new_lock(...).add(\"w\", \"weavers_rule\", #{ base, width, rule, edges, seed, spare }): rows knotted by a rule", y));
woven_sheet.add(caption("of 256, the message knotted against the rows woven on; illustration(\"knot_rows\") draws them", y + 34));
let weave_lock = new_lock("weave").add("w", "weavers_rule", #{ base: 27, width: 11, seed: 4 });
let weave_ran = weave_lock.run(#{ plain_text: symbols(27, "WAKE") });
assert(weave_lock.unlock(weave_ran).text("plain_text") == "WAKE", "unknotted by the rule");
let woven_rows = weave_ran.get("weave").value();
let knot_y = y + 90;
woven_sheet.add(illustration("knot_rows", #{ gap: 30.0, row_gap: 32.0, number_size: 14.0 }).run(#{ rows: woven_rows })[0].translate_by(vec2(LEFT, knot_y)));
let n_woven = woven_rows.split(" ").len();
woven_sheet.add(write_in("the knots, first: rows shown + 1", LEFT + 500, knot_y, 20, CAPTION, PLAIN));
woven_sheet.add(illustration("knot_rows", #{ gap: 30.0, row_gap: 32.0, number_size: 14.0, first: n_woven + 1 }).run(#{ rows: weave_ran.get("knots").value() })[0].translate_by(vec2(LEFT + 500, knot_y + 30)));
book.bind("appendix", woven_sheet);

// Candles, lexicons and steering: lights out over two; then what a symbol
// set's file says of its signs, set.lexicon, and deduction locks steered
// by it.
let steered_sheet = sheet("appendix");
steered_sheet.add(subhead("candles, lexicons and steering", TOP));
steered_sheet.add(caption("new_lock(...).add(\"v\", \"vigil_candles\", #{ base, board, rows, columns, candles }): a vigil a symbol,", TOP + 50));
steered_sheet.add(caption("its bits the candles touched; the page shows those left lit; illustration(\"vigil_candles\")", TOP + 84));
let y = TOP + 130;
for (board, k) in [#{ base: 27 }, #{ base: 27, board: "ring", candles: 7 }] {
	let vigil_lock = new_lock("vigil").add("v", "vigil_candles", board);
	let vigil_ran = vigil_lock.run(#{ plain_text: symbols(27, "WAKE") });
	assert(vigil_lock.unlock(vigil_ran).text("plain_text") == "WAKE", "untouched back");
	let first_vigil = vigil_ran.get("vigils").value().split(" ")[0];
	let drawn = illustration("vigil_candles", #{ board: if "board" in board { board.board } else { "grid" }, gap: 54.0, height: 34.0, number_size: 14.0 }).run(#{ vigil: first_vigil })[0];
	steered_sheet.add(write_in(if k == 0 { "the first vigil, a 3 by 3 grid" } else { "board: \"ring\", candles: 7" }, LEFT + k * 480, y, 20, CAPTION, PLAIN));
	steered_sheet.add(drawn.translate_by(vec2(LEFT + k * 480, y + 30)));
}
y = TOP + 540;
steered_sheet.add(caption("set.lexicon: a set file's names, associations and relations (\"relations\": [[\"endures\"]])", y));
let lex = signs.lexicon;
steered_sheet.add(write(`signs.lexicon.facts: ${lex.facts.map(|f| `${f.fact} ${f.symbols}, said "${f.word}"`)}`, LEFT, y + 46, 20));
steered_sheet.add(write(`lexicon::evidence(signs.lexicon).facts.len(): ${lexicon::evidence(lex).facts.len()}; lexicon::named(signs.lexicon, "gate"): ${lexicon::named(lex, "gate")}`, LEFT, y + 86, 20));
y = TOP + 680;
steered_sheet.add(caption("steer: true takes a lexicon (lock.source(id, \"lexicon\", set)): only laws keeping it, and the page needn't say it", y));
let steer_lock = new_lock("steered").add("law", "affine_law", #{ base: 7, seed: 3, steer: true })
	.source("signs", "lexicon", "seven_signs").connect("signs.value", "law.lexicon");
let steer_ran = steer_lock.run(#{ "law.plain_text": symbols(7, "CAGE") });
assert(steer_lock.unlock(steer_ran).text("law.plain_text") == "CAGE", "steered and undone");
let loose_ran = new_lock("loose").add("law", "affine_law", #{ base: 7, seed: 3 }).run(#{ plain_text: symbols(7, "CAGE") });
steered_sheet.add(write(`affine_law, steered: ${steer_ran.get("law.evidence").value().facts.len()} facts shown; unsteered: ${loose_ran.get("evidence").value().facts.len()}`, LEFT, y + 46, 20));
let steer_notes = illustration("evidence_notes", #{ width: 520.0, size: 40.0, note_size: 20.0 }).run(#{ evidence: steer_ran.get("law.evidence").value(), symbol_set: signs })[0];
steered_sheet.add(steer_notes.translate_by(vec2(LEFT, y + 90)));
let cyc_steer = new_lock("cyc").add("c", "cycle_law", #{ base: 7, seed: 1, steer: true }).source("signs", "lexicon", "seven_signs").connect("signs.value", "c.lexicon");
let cyc_ran = cyc_steer.run(#{ "c.plain_text": symbols(7, "CAGE") });
steered_sheet.add(write(`cycle_law, steered: mountain endures, so the rearrangement keeps it: ${cyc_ran.get("c.rearrangement").symbols()[2] == 2}`, LEFT, y + 260, 20));
steps_from.call(steered_sheet, steer_ran.solution("law"), LEFT, y + 310, 1000, 18, 50);
book.bind("appendix", steered_sheet);

// The concordance: a logic grid, concordance:: making and solving it, the
// lock that hides an order and a legend in one, and its clues drawn.
let grid_sheet = sheet("appendix");
grid_sheet.add(subhead("concordance, a logic grid", TOP));
grid_sheet.add(caption("concordance::make(solution, #{ facets, kinds, seed, spare }): clues leaving one solution;", TOP + 50));
grid_sheet.add(caption("concordance::solve(c, #{ limit }): every solution, to limit (a Concordance)", TOP + 84));
let small = concordance::make([[0, 1, 2, 3], [2, 0, 3, 1], [1, 3, 0, 2]], #{ facets: ["place", "sign", "name"], seed: 3 });
let y = TOP + 140;
grid_sheet.add(write(`${small.clues.len()} clues; concordance::solve(small): ${concordance::solve(small)}`, LEFT, y, 20));
grid_sheet.add(write(`without its first clue, concordance::solve(.., #{ limit: 5 }).len(): ${concordance::solve(#{ kind: "Concordance", size: 4, facets: small.facets, clues: small.clues.extract(1) }, #{ limit: 5 }).len()}`, LEFT, y + 40, 20));
y = TOP + 240;
grid_sheet.add(caption("new_lock(...).add(\"g\", \"concordance\", #{ base, seed, associations, kinds, spare }): signs, names and", y));
grid_sheet.add(caption("associations in a row of places, given only as clues; illustration(\"concordance_clues\") writes them in a voice", y + 34));
let grid_lock = new_lock("shelf").add("g", "concordance", #{ base: 5, seed: 1 });
let grid_ran = grid_lock.run(#{ order: symbols(5, "DAECB") });
assert(grid_lock.unlock(grid_ran).text("order") == "DAECB", "the grid filled from its clues alone");
let clue_lines = illustration("concordance_clues", #{ width: 1000.0, note_size: 20.0, size: 32.0, line_gap: 6.0, row_gap: 2.0 }).run(#{ concordance: grid_ran.get("concordance").value(), symbol_set: signs })[0];
grid_sheet.add(clue_lines.translate_by(vec2(LEFT, y + 80)));
let grid_how = grid_ran.solution("g");
// translate_by moved the clues in place: their bounds are on the page.
let clue_bottom = clue_lines.bounds().max.y + 40;
grid_sheet.add(caption("result.solution(\"g\"): its steps, and effort", clue_bottom));
for (step, k) in grid_how.steps {
	grid_sheet.add(write(`${k + 1}. ${step.rule}`, LEFT, clue_bottom + 46 + k * 34, 20));
}
let grid_effort = grid_how.effort;
grid_sheet.add(write(`effort: ${grid_effort.facts} clues, ${grid_effort.grids} squares to rule`, LEFT + 420, clue_bottom + 46, 20));
book.bind("appendix", grid_sheet);

// Hint slips: layout("hint_slips") typesets graded hints as cut-out
// slips, a solution's hints its flows.
let slips = #{ title: "Hints for the grid and the turning, one at a time" };
for (h, k) in grid_how.hints { slips[`hint_${k + 1}`] = plain_math.call(h); }
for (h, k) in cycle_ran.solution("c").hints { slips[`hint_${k + 6}`] = plain_math.call(h); }
for page in layout("hint_slips", #{ width: W, height: H, rows: 5 }).typeset(#{
	name: "hint_slips",
	flows: slips,
	roles: #{
		title: #{ style: HEADING, type: new_type_style(LOCHE, 40) },
		number: #{ style: CAPTION, type: new_type_style(PLAIN, 22) },
		hint: #{ style: TEXT, type: new_type_style(PLAIN, 22) },
		cut: #{ style: CAPTION },
		fold: #{ style: CAPTION },
	},
}) {
	book.add("appendix", page);
}

// Water damage: done to a page's pixels once its ink is drawn, so it shows
// in Darkly renders (best on parchment) and not in SVG. A spill over the
// text, the foot of the page flooded, and drops on a drawing.
let wet_sheet = sheet("appendix");
wet_sheet.add(subhead("water damage", TOP));
wet_sheet.add(caption("new_water_damage(region, #{ seed, edge, rings, ring_gap, stain, lift, bleed, halo, runs, run_length,", TOP + 50));
wet_sheet.add(caption("cockle, tide, wet_ink }), page.add(water): drawn on the page's pixels, so not in SVG", TOP + 84));
let wet_text = #{ style: TEXT, type: new_type_style(PLAIN, 26), paragraph: #{ line_height: 1.5 } };
wet_sheet.add(write_block(LOREM + LOREM + LOREM, vec2(LEFT, TOP + 170), RIGHT - LEFT, wet_text).canvas);
let wet_disc = new_circle(vec2(840, 1180), 150);
wet_sheet.add(wet_disc, LINE).add(wet_disc.hatch(9.0, #{ angle: 0.6 }), pen(INK)).add(new_star(vec2(840, 1180), 90, 36, 7), pen(RED));
wet_sheet.add(write_block(LOREM.sub_string(0, 230), vec2(LEFT, 1080), 520, wet_text).canvas);
wet_sheet.add(write("a spill: new_circle, seed: 3", LEFT, TOP + 130, 20));
wet_sheet.add(write("drops: rings: 1 and 0, edge: 8", 700, 960, 20));
wet_sheet.add(write("the foot flooded: new_rectangle, rings: 3, ring_gap: 55, runs: 0.8", LEFT, 1350, 20));
wet_sheet.add(write_in(`${book.next}`, W / 2 - 8, H - 80, 24, CAPTION, PLAIN));
book.add("appendix", new_page(#{ size: vec2(W, H) }).add(wet_sheet)
	.add(new_water_damage(new_circle(vec2(560, 560), 230), #{ seed: 3 }))
	.add(new_water_damage(new_circle(vec2(760, 1110), 60), #{ seed: 12, rings: 1, ring_gap: 16, edge: 8 }))
	.add(new_water_damage(new_circle(vec2(930, 1260), 40), #{ seed: 14, rings: 0, edge: 6 }))
	.add(new_water_damage(new_rectangle(vec2(W / 2, H - 40), W + 200, 640), #{ seed: 7, rings: 3, ring_gap: 55, edge: 22, runs: 0.8, run_length: 70 })));

// What else can happen to a page, worked on its pixels as water is, a page
// each: fire, folds, crumpling, tears and the sun. The same text and
// drawing are on each.
let damaged = |title, calls, labels, effects| {
	let art = sheet("appendix");
	art.add(subhead(title, TOP));
	for (line, k) in calls { art.add(caption(line, TOP + 50 + k * 34)); }
	let hand = #{ style: TEXT, type: new_type_style(PLAIN, 26), paragraph: #{ line_height: 1.5 } };
	art.add(write_block(LOREM + LOREM + LOREM, vec2(LEFT, TOP + 190), RIGHT - LEFT, hand).canvas);
	art.add(write_block(LOREM.sub_string(0, 230), vec2(LEFT, 1080), 520, hand).canvas);
	let disc = new_circle(vec2(860, 1130), 150);
	art.add(disc, LINE).add(disc.hatch(9.0, #{ angle: 0.6 }), pen(INK)).add(new_star(vec2(860, 1130), 90, 36, 7), pen(RED));
	for label in labels { art.add(write(label[0], label[1], label[2], 20)); }
	art.add(write_in(`${book.next}`, W / 2 - 8, H - 80, 24, CAPTION, PLAIN));
	let page = new_page(#{ size: vec2(W, H) }).add(art);
	for effect in effects { page.add(effect); }
	book.add("appendix", page);
};

// Fire: a corner burnt off, and a hole burnt through the text.
damaged.call("fire", [
	"new_fire_damage(region, #{ seed, edge, char, brown, pinholes, soot, curl }), page.add(effect):",
	"what's burnt away is transparent",
], [
	["a hole: new_circle, edge: 18, brown: 26, soot: 0.8", LEFT, 1030],
	["a corner: a circle off the page, seed: 4", LEFT, 1400],
], [
	new_fire_damage(new_circle(vec2(420, 690), 60), #{ seed: 9, edge: 18, brown: 26, soot: 0.8 }),
	new_fire_damage(new_circle(vec2(W + 20, H + 20), 400), #{ seed: 4 }),
]);

// Folds: in three and across, all in one path so they wear through where
// they cross; and one more, the other way.
let creases = new_line(vec2(0, 530), vec2(W, 538)).append(new_line(vec2(0, 1072), vec2(W, 1064))).append(new_line(vec2(604, 0), vec2(597, H)));
damaged.call("folds", [
	"new_fold(lines, #{ seed, valley, depth, reach, wear, grime }): flaked and dirty along each crease,",
	"each side catching the light; folds of one path wear through where they cross",
], [
	["three lines in one path, wear: 1.2, grime: 0.9", LEFT, 1030],
	["a corner turned down: valley: false, reach: 60", LEFT, 1400],
], [
	new_fold(creases, #{ seed: 5, wear: 1.2, grime: 0.9 }),
	new_fold(new_line(vec2(W, 1330), vec2(930, H)), #{ seed: 8, valley: false, reach: 60 }),
]);

damaged.call("crumpled", [
	"new_crumple(#{ seed, depth, size, wear, grime }): the whole page balled up and flattened out",
], [["new_crumple(#{ seed: 2 })", LEFT, 1030]], [new_crumple(#{ seed: 2 })]);

// Tears: closed subpaths go, open ones rip from their start.
damaged.call("tears", [
	"new_tear(path, #{ seed, edge, peel, gap, lift }): a closed subpath is torn away, an open one is",
	"ripped along from its start",
], [
	["a rip, gap: 12", LEFT, 1030],
	["a corner: a closed polyline off the page, seed: 3", LEFT, 1400],
], [
	new_tear(new_polyline([vec2(W + 60, 1290), vec2(1090, 1330), vec2(1010, 1450), vec2(880, 1500), vec2(820, H + 60), vec2(W + 60, H + 60)], #{ closed: true }), #{ seed: 3 }),
	new_tear(new_polyline([vec2(-10, 800), vec2(130, 770), vec2(260, 812), vec2(400, 790), vec2(470, 830)]), #{ seed: 6, gap: 12 }),
]);

// The sun: a key and a card left lying on the page.
let key = new_circle(vec2(0, 0), 78).union(new_rectangle(vec2(210, 0), 300, 26)).union(new_rectangle(vec2(318, 34), 24, 60)).union(new_rectangle(vec2(350, 28), 20, 46))
	.subtract(new_circle(vec2(-4, 0), 46)).rotated(vec2(0, 0), 0.5).translated(vec2(560, 560));
let card = new_rectangle(vec2(330, 1190), 330, 210).rotated(vec2(330, 1190), -0.13);
damaged.call("sun fading", [
	"new_sun_fading(#{ seed, covered, fade, bleach, angle, drift, dust }): the whole page fades, but where",
	"something lay on it",
], [["covered: a key and a card, in one path", LEFT, 1030]], [new_sun_fading(#{ covered: key.append(card), seed: 2 })]);

// Every brush as it comes: new_brush_style(colour, name) alone, drawn as
// its file's defaults say (brushes/NAME.yaml's defaults: its size,
// pressures and profile), each a wave over a patch of hatching for the
// brushes that move ink already down.
let as_it_comes = brush_names();
let per_sheet = 24;
let first = 0;
while first < as_it_comes.len() {
	let brushes = sheet("pens");
	brushes.add(subhead("brushes as they come", TOP));
	brushes.add(caption("new_brush_style(INK, name): its size, pressures and profile from its file's defaults", TOP + 50));
	let k = 0;
	while k < per_sheet && first + k < as_it_comes.len() {
		let name = as_it_comes[first + k];
		let x = LEFT + (k % 3) * 345.0;
		let y = TOP + 110 + (k / 3) * 150.0;
		brushes.add(write(name, x, y, 20));
		brushes.add(new_rectangle(vec2(x + 235, y + 75), 110, 64).hatch(6.0, #{ angle: 0.8 }), CAPTION);
		brushes.add(wave(x + 20, x + 280, y + 75, 50), new_style(new_brush_style(INK, name), new_handwriting_style()));
		k += 1;
	}
	book.bind("appendix", brushes);
	first += per_sheet;
}

// Style files of version 2, whose lengths are in glyph scales, so one file
// writes one hand at any size; and blend(a, b, t), settings part way from
// one to another.
let units = sheet("styles");
units.add(subhead("one hand at any size", TOP));
units.add(caption("text_style(\"old_hand\", #{ size }): a style file of version 2 gives its pen's size, its jitters and", TOP + 50));
units.add(caption("warp in glyph scales, so they follow its size: old_hand at 16, 28 and 48", TOP + 84));
let y = TOP + 170;
for size in [16, 28, 48] {
	units.add(write(`size ${size}`, LEFT, y, 20));
	units.add(write_line("Lorem ipsum dolor sit amet", vec2(LEFT + 160, y), text_style("old_hand", #{ size: size })));
	y += size * 1.6 + 40;
}
y += 20;
units.add(subhead("blending styles", y));
units.add(caption("text settings part way from a to b: plain_hand into old_hand in five steps, t from 0 to 1;", y + 50));
units.add(caption("numbers and colours go between, the glyphset and brush change at halfway", y + 84));
y += 160;
let plain = text_style("plain_hand", #{ size: 26 });
let old = text_style("old_hand", #{ size: 26 });
for i in 0..5 {
	let t = i / 4.0;
	units.add(write(`t ${t}`, LEFT, y, 20));
	units.add(write_line("Lorem ipsum dolor sit amet", vec2(LEFT + 160, y), blend(plain, old, t)));
	y += 62;
}
y += 30;
units.add(caption("blend(neat, heavy, t): two styles, a near-black Ink Pen into a broad red Rough Ink, the red in", y));
units.add(caption("linear light; and blend(INK, RED, t) is the colour alone", y + 34));
y += 110;
let neat = new_style(new_brush_style(INK, "Ink Pen", #{ brush_size: 1.5, min_pressure: 0.4, max_pressure: 0.8 }), new_handwriting_style());
let heavy = new_style(new_brush_style(RED, "Rough Ink", #{ brush_size: 9, min_pressure: 0.3, max_pressure: 1.0, pressure_profile: "taper" }), new_handwriting_style(#{ stroke_warp: 4.0 }));
for i in 0..5 {
	let x = LEFT + i * 200.0;
	units.add(wave(x, x + 170, y, 60), blend(neat, heavy, i / 4.0));
	units.add(new_rectangle(vec2(x + 85, y + 80), 170, 24).hatch(4.0), new_style(new_brush_style(blend(INK, RED, i / 4.0), "Ink Pen", #{ brush_size: 2.0 }), new_handwriting_style()));
}
book.bind("appendix", units);

// Tone fills: path.tone(t, style, options), a region drawn in a tone from 0
// (bare) to 1 (black), as an engraver lays it or otherwise.
let tones = sheet("art tools");
tones.add(subhead("tone fills", TOP));
tones.add(caption("path.tone(t, style, #{ kind, gap }): a closed path's inside in a tone from 0 to 1, here 0, 1/8 ... 1;", TOP + 50));
tones.add(caption("the engraver's lines widen, close up and cross as it darkens; or hatch, stipple, contour, mezzotint", TOP + 84));
let tone_pen = new_style(new_brush_style(INK, "Ink Pen", #{ brush_size: 2.0 }), new_handwriting_style());
let y = TOP + 140;
for kind in ["engrave", "hatch", "stipple", "contour", "mezzotint"] {
	tones.add(write(kind, LEFT, y + 50, 20));
	for i in 0..9 {
		tones.add(new_rectangle(vec2(LEFT + 200 + i * 100.0, y + 50), 90, 90).tone(i / 8.0, tone_pen, #{ kind: kind, gap: 4.0 }));
	}
	y += 110;
}
y += 20;
tones.add(caption("a tone from a function of the place: light falling off from a lamp, and two regions toned apart (0.3, 0.6) whose", y));
tones.add(caption("lines meet on one lattice, a hole left bare: path.tone(0.6, pen, #{ holes })", y + 34));
let lamp = vec2(LEFT + 200, y + 210);
let room = new_rectangle(vec2(LEFT + 230, y + 210), 440, 260);
tones.add(room.tone(|p| min(0.95, (p - lamp).length() / 280.0), tone_pen, #{ gap: 4.0 }));
tones.add(new_circle(lamp, 10), new_style(new_brush_style(RED, "Ink Pen", #{ brush_size: 3.0 }), new_handwriting_style()));
let wall = new_path().move_to(vec2(LEFT + 520, y + 80)).line_to(vec2(LEFT + 760, y + 80)).line_to(vec2(LEFT + 700, y + 340)).line_to(vec2(LEFT + 520, y + 340)).close();
let floor = new_path().move_to(vec2(LEFT + 760, y + 80)).line_to(vec2(RIGHT, y + 80)).line_to(vec2(RIGHT, y + 340)).line_to(vec2(LEFT + 700, y + 340)).close();
tones.add(wall.tone(0.3, tone_pen, #{ gap: 4.0 }));
tones.add(floor.tone(0.6, tone_pen, #{ gap: 4.0, holes: new_circle(vec2(LEFT + 860, y + 210), 45) }));
y += 380;
tones.add(caption("and path.hatch(spacing, #{ grid: true, holes }): hatching on that lattice, a hole cut out", y));
let left = new_rectangle(vec2(LEFT + 150, y + 100), 300, 110);
let right = new_circle(vec2(LEFT + 360, y + 100), 58);
tones.add(left.hatch(8.0, #{ grid: true, holes: new_circle(vec2(LEFT + 150, y + 100), 35) }), LINE);
tones.add(right.hatch(8.0, #{ grid: true }), CAPTION);
book.bind("appendix", tones);

// Isometric worlds: iso::view, iso::block, new_iso_world, world.engrave
// and the rest, and lib/halls's stairs and doors.
import "lib/halls" as halls;
let worlds = sheet("art tools");
worlds.add(subhead("isometric worlds", TOP));
worlds.add(caption("new_iso_world().add(iso::block(x, y, z, w, d, h, #{ mat })), carved with world.carve and halls::door, a", TOP + 50));
worlds.add(caption("halls::flight of stairs; world.engrave(view, #{ lights: [iso::shaft(top, r)] }) hatches each face as it's lit", TOP + 84));
let v = iso::view(vec2(450, 560), 18.0);
let hall = new_iso_world();
hall.add([iso::block(0, 0, 0, 20, 20, 1, #{ paving: 2 }), iso::block(0, 0, 1, 20, 2, 12), iso::block(0, 2, 1, 2, 18, 12)]);
hall.add(iso::block(13, 12, 1, 3, 3, 3, #{ mat: "sand", joints: false }));
hall.add(iso::block(8, 8, 1, 2, 2, 9, #{ course: 1, stretch: 2 }));
hall.add(halls::flight([2, 13, 1], [0, 0, 1], [1, 0, 0], [0, 1, 0], 6, #{ wide: 3 }));
// a door, and a window cut with iso::carve
let walls = iso::carve(halls::door(hall.blocks, 9, 0, 1, "x", 3, 6, 2), iso::block(0, 6, 6, 2, 3, 3));
hall = new_iso_world().add(walls);
let hall_light = iso::shaft(vec3(14, 13, 40), 2.5, #{ haze: 0.5 });
worlds.add(hall.engrave(v, #{ lights: [hall_light] }).canvas);
// a word laid on the wall, cut to where the wall shows
let wall = hall.showing(v, #{ f: 2, p: 2 }, 2, 1, 20, 13);
let word = write_line("THE HALL", vec2(0, 0), #{ style: new_style(new_brush_style(RED, "Ink Pen", #{ brush_size: 2.4 }), new_handwriting_style()), type: new_type_style(PLAIN, 40) });
v.lay_on(word, vec3(4, 2, 9.5), vec3(1, 0, 0), vec3(0, 0, 1));
worlds.add(word.keep_bare(new_rectangle(vec2(600, 800), 2000, 2000).subtract(wall)));
// a thread laid across the floor, hidden where the pillar stands in front
let cord = [];
for i in 0..=60 { cord.push(vec3(3.0 + i * 0.27, 18.0 - i * 0.2, 1.05)); }
let cord_pen = new_style(new_brush_style(RED, "Ink Pen", #{ brush_size: 2.0 }), new_handwriting_style());
worlds.add(hall.visible(v, [cord]), cord_pen);
// its knots, those world.visible_points finds in sight
let knots = [];
for i in 0..7 { knots.push(cord[i * 10]); }
for q in hall.visible_points(v, knots) { worlds.add(new_circle(q, 3.0), cord_pen); }
// an impossible join: three bars, the last block lifted to lie over the first
let pv = iso::view(vec2(935, 470), 22.0);
let n = 6;
let tri = new_iso_world().add([
	iso::block(1, 0, 0, n - 1, 1, 1), iso::block(n - 1, 1, 0, 1, n - 1, 1), iso::block(n - 1, n - 1, 1, 1, 1, n - 1),
	iso::block(0, 0, 0, 1, 1, 1, #{ lift: 3 * n }),
]);
worlds.add(tri.engrave(pv, #{ ambient: 0.7, joints: false }).canvas);
worlds.add(write_in("a block's lift draws it over", 820, 700, 20, CAPTION, PLAIN));
worlds.add(write_in("what it can't be in front of", 820, 730, 20, CAPTION, PLAIN));
let y = 960.0;
worlds.add(caption("one room three ways: in the dark, under a shaft of light, by iso::lamp(at, r); world.visible and", y));
worlds.add(caption("world.showing give what of a thread or a face shows, view.lay_on writes on a plane; course, stretch,", y + 34));
worlds.add(caption("paving set the masonry, xface and yface whether a block's sides are drawn", y + 68));
let lights = [[], [iso::shaft(vec3(6, 6, 30), 2.5)], [iso::lamp(vec3(6, 6, 4), 12.0)]];
for (ls, i) in lights {
	let rv = iso::view(vec2(LEFT + 165 + i * 340.0, y + 220), 16.0);
	// the floor a sheet, its sides left undrawn
	let room = new_iso_world().add([iso::block(0, 0, 0, 10, 10, 1, #{ xface: false, yface: false }), iso::block(0, 0, 1, 10, 1, 6), iso::block(0, 1, 1, 1, 9, 6), iso::block(4, 4, 1, 2, 2, 2)]);
	worlds.add(room.engrave(rv, #{ lights: ls }).canvas);
}
book.bind("appendix", worlds);

// Text along paths: path.write_along writes once, its subpaths in turn,
// and gives back the rest and where it ended.
let along = sheet("text along paths");
along.add(subhead("writing along", TOP));
along.add(caption("path.write_along(text, settings) gives #{ canvas, rest, length }; scale_along, a function of d, sets each", TOP + 50));
along.add(caption("glyph's scale and its pen's by how far along it is: a spiral written smaller as it winds in", TOP + 84));
let wind = [];
for i in 0..1400 {
	let a = i * 0.02;
	wind.push(vec2(330, 600) + vec2(a.sin(), -a.cos()) * (220.0 * (-a * 0.055).exp()));
}
let wound = new_polyline(wind);
let per = 0.055 / (220.0 * (1.0 + 0.055 * 0.055).sqrt());
let _per = per;
along.add(wound.write_along(LOREM + LOREM, #{ style: SAMPLE, type: new_type_style(PLAIN, 30), scale_along: |d| max(1.0 - d * _per, 0.05) }).canvas);
// three stretches of wall, the text going on from one to the next
along.add(write_in("three walls: words kept whole,", 640, 380, 22, CAPTION, PLAIN));
along.add(write_in("offset above them, stop_at: \"sentence\"", 640, 412, 22, CAPTION, PLAIN));
let walls = new_path();
for k in 0..3 { walls.move_to(vec2(640, 500 + k * 80)).line_to(vec2(1080 - k * 60, 500 + k * 80)); }
along.add(walls, LINE);
let w = walls.write_along("Lorem ipsum dolor sit amet, consectetur adipiscing elit. Sed do eiusmod tempor incididunt ut labore. Et dolore magna aliqua ut enim ad minim veniam, quis nostrud", #{ style: SAMPLE, type: new_type_style(PLAIN, 24), offset: 16, stop_at: "sentence" });
along.add(w.canvas);
along.add(write_in("the rest:", 640, 700, 22, CAPTION, PLAIN));
along.add(write_block(w.rest, vec2(640, 730), 440, #{ style: CAPTION, type: new_type_style(PLAIN, 18) }).canvas);
// the next text from where the last ended
along.add(write_in("from: where the last ended (its", 640, 830, 22, CAPTION, PLAIN));
along.add(write_in("length), in another ink", 640, 862, 22, CAPTION, PLAIN));
let rule = new_line(vec2(640, 940), vec2(1080, 940));
along.add(rule, CAPTION);
let first = rule.write_along("lorem ipsum dolor", #{ style: SAMPLE, type: new_type_style(PLAIN, 24), offset: 16 });
along.add(first.canvas);
along.add(rule.write_along("sit amet", #{ style: CAPTION, type: new_type_style(PLAIN, 24), offset: 16, from: first.length + 14 }).canvas);
// under an arc, and a hand that blends
along.add(caption("flip: true, written backward, under an arc; toward: a style the hand blends into, glyph by glyph", 1030));
let bowl = new_arc(vec2(330, 1110), 200, 0.2, PI() - 0.2);
along.add(bowl, CAPTION);
along.add(bowl.write_along("lorem ipsum dolor sit amet consectetur", #{ style: SAMPLE, type: new_type_style(PLAIN, 26), flip: true, offset: 18 }).canvas);
let wild = new_style(new_brush_style(RED, "Rough Ink", #{ brush_size: 3.2 }), new_handwriting_style(#{ stroke_warp: 2.5, passes: 2 }));
along.add(new_wave(vec2(640, 1230), vec2(1080, 1230), #{ amplitude: 18, waves: 2 }).write_along("lorem ipsum dolor sit amet, consectetur", #{ style: SAMPLE, type: new_type_style(PLAIN, 28), toward: wild }).canvas);
book.bind("appendix", along);

// Mazes of cells on any grid: maze::grid, hex and rings, carved three
// ways, walked with a hand on the wall and written along.
let mazes = sheet("art tools");
mazes.add(subhead("mazes", TOP));
mazes.add(caption("maze::grid, maze::hex and maze::rings make the cells; maze.carve(seed, #{ kind }) opens them into a tree,", TOP + 50));
mazes.add(caption("and maze.walls(#{ thick }) draws what's left: backtrack, prim and wilson", TOP + 84));
let thick_walls = #{ thick: 4 };
mazes.add(maze::grid(10, 10, 27, #{ at: vec2(LEFT, 340) }).carve(11).walls(thick_walls), LINE);
mazes.add(maze::hex(9, 11, 28, #{ at: vec2(420, 335) }).carve(11, #{ kind: "prim" }).walls(thick_walls), LINE);
let wheel = maze::rings([6, 12, 24, 24, 48], #{ at: vec2(940, 475), inner: 24, wide: 24 });
mazes.add(wheel.carve(11, #{ kind: "wilson", gates: [[wheel.first[4], 0]] }).walls(thick_walls), LINE);
// a walk with the left hand on the wall, the words along the walls it
// touches, a ring at each blind way's end
mazes.add(caption("maze.walk(cell, side, stop_cell, stop_side) keeps the left hand on the wall; maze.runs(touched, offset,", 700));
mazes.add(caption("height) sets its walls out to write along, and dead gives the blind ways' ends", 734));
let walked = maze::grid(7, 6, 62, #{ at: vec2(LEFT, 800) }).carve(3, #{ branch: 0.0, hug: 0.6 }).gate(0, 3).gate(41, 1);
let walk = walked.walk(0, 3, 41, 1);
let ends = [];
for d in walk.dead { ends.push(d.at); }
let wall_runs = walked.runs(walk.touched, 12, 13, #{ bare: ends });
mazes.add(walked.walls(#{ thick: 6 }), LINE);
mazes.add(wall_runs.path.write_along(LOREM + LOREM, #{ style: SAMPLE, type: new_type_style(PLAIN, 13), stop_at: "word" }).canvas);
let walked_cells = walked.cells;
for d in walk.dead { mazes.add(new_circle(walked_cells[d.cell].centre, 5), CAPTION); }
// a grid seen at a slant, and its way through
let slant = maze::grid(8, 8, 36).warp(|p| vec2(850, 830) + vec2((p.x - p.y) * 0.8660254, (p.x + p.y) * 0.5)).carve(8).gate(0, 0).gate(63, 2);
mazes.add(slant.walls(#{ thick: 5 }), LINE);
let slant_cells = slant.cells;
mazes.add(new_curve(slant.solve(0, 63).map(|c| slant_cells[c].centre)), CAPTION);
mazes.add(caption("maze.warp(f) moves the cells, here to a slant; maze.solve(a, b) gives the cells between, its way", 1260));
mazes.add(caption("through drawn in red; maze.cells gives each cell's sides, open or not, and maze.first each ring's first", 1294));
book.bind("appendix", mazes);

// Glyphs in parts: the figures glyphset, each picture's parts styled
// apart, drawn whole in one style, and its parts as paths.
let parted = sheet("glyphsets");
parted.add(subhead("glyph parts", TOP));
parted.add(caption("a glyphset's glyph may be parts, { outline, eye, ... }: canvas.add(glyph, styles) styles them by name,", TOP + 50));
parted.add(caption("from glyphset(\"figures\"): gull, pig, hermit, scarecrow, pig_above, footprint and gull_flying", TOP + 84));
let figures = glyphset("figures");
let fine = new_style(new_brush_style(INK, "Ink Pen", #{ brush_size: 1.2 }), new_handwriting_style());
let bold = new_style(new_brush_style(INK, "Ink Pen", #{ brush_size: 3.0 }), new_handwriting_style());
let red_fine = new_style(new_brush_style(RED, "Ink Pen", #{ brush_size: 1.4 }), new_handwriting_style());
let red_bold = new_style(new_brush_style(RED, "Ink Pen", #{ brush_size: 3.0 }), new_handwriting_style());
let figure = |name, at, size| figures.glyph(name, #{ scale: size, position: at });
parted.add(figure.call("gull", vec2(230, 470), 280.0), #{ outline: LINE, mantle: red_fine, tips: bold, lines: fine, legs: fine, eye: bold, spot: red_bold });
parted.add(figure.call("pig", vec2(600, 470), 280.0), #{ outline: LINE, legs: LINE, far_legs: fine, hooves: fine, snout: fine, nostrils: bold, ear: red_fine, eye: bold, mouth: fine, tail: red_fine });
parted.add(figure.call("hermit", vec2(960, 470), 260.0), #{ shell: LINE, shell_lines: fine, shell_dark: bold, crab: red_fine, eyes: fine, pupils: bold });
parted.add(figure.call("scarecrow", vec2(230, 870), 300.0), #{ post: bold, coat: red_fine, coat_lines: fine, arms: red_fine, straw: fine, head: LINE, face: fine, hat: LINE });
parted.add(figure.call("pig_above", vec2(560, 820), 160.0), #{ outline: LINE, snout: fine, ears: red_fine, tail: fine });
parted.add(figure.call("footprint", vec2(800, 840), 150.0), #{ sole: LINE, toes: red_bold });
for (x, i) in [930.0, 990.0, 1050.0] { parted.add(figure.call("gull_flying", vec2(x, 760 + i * 30.0), 70.0 - i * 12.0), LINE); }
parted.add(caption("parts with no style aren't drawn: the pig in its outline and legs alone; canvas.add(glyph, style) draws", 1090));
parted.add(caption("every part in one, as text does; and glyph.parts() gives the placed parts as paths, to tone or hatch", 1124));
parted.add(figure.call("pig", vec2(250, 1330), 260.0), #{ outline: LINE, legs: LINE, far_legs: LINE });
parted.add(figure.call("gull", vec2(600, 1330), 260.0), LINE);
let toned = figure.call("pig", vec2(950, 1330), 260.0);
let pig_parts = toned.parts();
parted.add(pig_parts.outline.tone(0.3, fine, #{ gap: 6 }));
parted.add(pig_parts.ear.tone(0.6, red_fine, #{ gap: 5 }));
parted.add(toned, #{ outline: LINE, legs: LINE, far_legs: fine, hooves: fine, snout: fine, nostrils: bold, ear: red_fine, eye: bold, mouth: fine, tail: red_fine });
book.bind("appendix", parted);

// Floods: colour laid flat inside a closed shape, crisp or soft, ragged
// or grained, shifted out of register and kept inside lines; and parts
// named fill laid flat.
let floods = sheet("art tools");
floods.add(subhead("floods", TOP));
floods.add(caption("path.flood(style) lays the style's colour flat inside a closed path, as a canvas: a ring of two circles", TOP + 50));
floods.add(caption("has a hole (fill_rule, as for hatch), holes leaves a shape bare, and a figure's outline makes a silhouette", TOP + 84));
let solid = #{ color: INK };
let flood_ring = |at| new_circle(at, 95).append(new_circle(at, 50));
let flood_star = |at| new_star(at, 105, 44, 7);
floods.add(flood_ring.call(vec2(LEFT + 105, 440)).flood(solid));
floods.add(new_circle(vec2(LEFT + 360, 440), 100).flood(solid, #{ holes: flood_star.call(vec2(LEFT + 360, 440)) }));
floods.add(flood_star.call(vec2(LEFT + 615, 440)).flood(#{ color: RED }));
let flood_pig = figures.glyph("pig", #{ scale: 250.0, position: vec2(LEFT + 870, 470) });
floods.add(flood_pig.parts().outline.flood(solid));
floods.add(flood_pig, #{ legs: bold, far_legs: bold, tail: bold });
floods.add(caption("soft: 8 fades its edge, ragged: 3 makes it wander, and grain lets the paper through: 0.15, then 0.45", 610));
floods.add(flood_ring.call(vec2(LEFT + 105, 760)).flood(solid, #{ soft: 8 }));
floods.add(flood_star.call(vec2(LEFT + 360, 760)).flood(solid, #{ ragged: 3 }));
floods.add(flood_star.call(vec2(LEFT + 615, 760)).flood(solid, #{ ragged: 1, grain: 0.15 }));
floods.add(new_rectangle(vec2(LEFT + 870, 760), 200, 190).flood(#{ color: RED }, #{ grain: 0.45 }));
floods.add(caption("inset: 4 keeps colour inside the line drawn over it; offset: vec2(7, 5) prints it out of register; soft colour,", 930));
floods.add(caption("washing a figure part by part; and a gradient runs down the shape (vertical) or across the page (from, to)", 964));
let wash = |colour| #{ color: colour };
floods.add(flood_star.call(vec2(LEFT + 105, 1110)).flood(wash.call("rgba(31, 78, 122, 0.75)"), #{ inset: 4 }));
floods.add(flood_star.call(vec2(LEFT + 105, 1110)), LINE);
floods.add(flood_ring.call(vec2(LEFT + 360, 1110)).flood(wash.call("rgba(155, 35, 24, 0.8)"), #{ offset: vec2(7, 5), soft: 3 }));
floods.add(flood_ring.call(vec2(LEFT + 360, 1110)), LINE);
let flood_gull = figures.glyph("gull", #{ scale: 270.0, position: vec2(LEFT + 600, 1150) });
let gull_parts = flood_gull.parts();
floods.add(gull_parts.outline.flood(wash.call("rgba(138, 98, 18, 0.35)"), #{ soft: 2, offset: vec2(3, 2) }));
floods.add(gull_parts.mantle.flood(wash.call("rgba(43, 29, 18, 0.45)"), #{ soft: 2, offset: vec2(3, 2) }));
floods.add(flood_gull, #{ outline: LINE, lines: fine, legs: fine, mantle: fine, tips: bold, eye: bold, spot: red_bold });
floods.add(new_rectangle(vec2(LEFT + 870, 1110), 200, 190).flood(#{ color: new_gradient([RED, GOLD, INK], #{ vertical: true }) }, #{ soft: 4 }));
floods.add(caption("canvas.add(parts, styles) lays a part named fill, or fill_ and more, flat in its style's colour; a glyphset's", 1290));
floods.add(caption("glyph in parts does too, under its strokes in the text's colour, wherever it's drawn", 1324));
let versal = |at| new_rectangle(at, 70, 110).append(new_rectangle(at, 22, 62));
for (colour, k) in [RED, GREEN, BLUE, GOLD] {
	let at = vec2(LEFT + 60 + k * 120, 1410);
	floods.add(#{ outline: versal.call(at), fill_body: versal.call(at) }, #{ outline: LINE, fill_body: pen(colour) });
}
book.bind("appendix", floods);

// Leaf and washes: floods laid as metal leaf, crumpled and catching the
// light, and as watercolour, pooled at its edges and mottled.
let gilded = sheet("art tools");
gilded.add(subhead("leaf and washes", TOP));
gilded.add(caption("path.flood(style, #{ texture: \"leaf\", wear }) lays metal leaf in the style's colour, crumpled into facets", TOP + 50));
gilded.add(caption("under a sheen: gold, gold worn (wear: 0.5) cracked and flaking, silver and copper (wear: 0.15)", TOP + 84));
for (leaf, k) in [["#d4a640", 0.0], ["#d4a640", 0.5], ["#b9bcc0", 0.15], ["#c06a3a", 0.15]] {
	let at = vec2(LEFT + 105 + k * 255, 420);
	let roundel = new_circle(at, 100);
	gilded.add(roundel.flood(#{ color: leaf[0] }, #{ texture: "leaf", wear: leaf[1] }));
	gilded.add(roundel, LINE);
	gilded.add(new_circle(at, 112), fine);
}
gilded.add(caption("texture: \"wash\" lays watercolour, pooled darker at its edge, mottled and blooming, settled in the paper;", 600));
gilded.add(caption("its colour's alpha is how strong it is: rgba(..., 0.5), with ragged: 0.8", 634));
for (colour, k) in ["rgba(155, 35, 24, 0.5)", "rgba(138, 98, 18, 0.5)", "rgba(31, 78, 122, 0.5)", "rgba(61, 107, 42, 0.5)"] {
	gilded.add(new_polygon(vec2(LEFT + 105 + k * 255, 800), 105, 6).flood(#{ color: colour }, #{ texture: "wash", ragged: 0.8 }));
}
gilded.add(caption("washes laid over each other darken where they overlap; a ring of gold leaf round them, under its lines", 970));
let gilt_at = vec2(W / 2, 1225);
let gilt_ring = new_circle(gilt_at, 240).append(new_circle(gilt_at, 216));
gilded.add(gilt_ring.flood(#{ color: "#d4a640" }, #{ texture: "leaf" }));
gilded.add(new_circle(gilt_at, 240), LINE).add(new_circle(gilt_at, 216), LINE);
for k in 0..6 {
	let a = k * PI() / 3.0;
	let shard = new_polyline([gilt_at, gilt_at + vec2(205 * cos(a), 205 * sin(a)), gilt_at + vec2(155 * cos(a + 0.9), 155 * sin(a + 0.9))], #{ closed: true });
	gilded.add(shard.flood(#{ color: "rgba(110, 80, 190, 0.35)" }, #{ texture: "wash" }));
	gilded.add(shard, fine);
}
book.bind("appendix", gilded);

// Papers, a page each, with what else befalls a printed book's pages:
// stains, its binding's shadow, a deckled edge, worn print.
let papered = |title, paper, calls, labels, figure, effects| {
	let art = sheet("appendix");
	art.add(subhead(title, TOP));
	for (line, k) in calls { art.add(caption(line, TOP + 50 + k * 34)); }
	let hand = #{ style: TEXT, type: new_type_style(PLAIN, 26), paragraph: #{ line_height: 1.5 } };
	art.add(write_block(LOREM + LOREM, vec2(LEFT, TOP + 225), RIGHT - LEFT, hand).canvas);
	art.add(write_block(LOREM.sub_string(0, 230), vec2(LEFT, 1080), 520, hand).canvas);
	art.add(figure);
	for label in labels { art.add(write(label[0], label[1], label[2], 20)); }
	art.add(write_in(`${book.next}`, W / 2 - 8, H - 80, 24, CAPTION, PLAIN));
	let page = new_page(#{ size: vec2(W, H), paper: paper }).add(art);
	for effect in effects { page.add(effect); }
	book.add("appendix", page);
};

let papered_disc = |at| {
	let art = new_canvas();
	let disc = new_circle(at, 150);
	art.add(disc, LINE).add(disc.hatch(9.0, #{ angle: 0.6 }), pen(INK)).add(new_star(at, 90, 36, 7), pen(RED));
	art
};
papered.call("cream paper", "cream", [
	"page.paper = \"cream\" (or new_page's paper, or journal.json's): greyer, its edges barely darker; with",
	"new_stains(#{ seed, count, size, color, strength, rim, soft, region }), new_gutter(#{ side, width, depth })",
	"and new_deckle(#{ seed, sides, width, feather }), page.add(effect)",
], [
	["stains: count: 4, size: 420, color: #8f86a0", LEFT, 1030],
	["a gutter on the left; a deckle on the other three sides", LEFT, 1400],
], papered_disc.call(vec2(860, 1130)), [
	new_stains(#{ seed: 3, count: 4, size: 420, color: "#8f86a0", strength: 0.35, rim: 0.5 }),
	new_gutter(#{ side: "left", width: 180 }),
	new_deckle(#{ sides: ["top", "right", "bottom"], seed: 2 }),
]);

let copied = new_canvas();
let copied_pig = glyphset("figures").glyph("pig", #{ scale: 300.0, position: vec2(860, 1150) });
copied.add(copied_pig.parts().outline.flood(#{ color: INK }));
copied.add(copied_pig, #{ legs: LINE, far_legs: LINE, tail: LINE });
papered.call("photocopy", "photocopy", [
	"page.paper = \"photocopy\": white paper as a copier gives it back, creased, clouded and gritty; with",
	"new_print_wear(#{ seed, wear, contrast, scatter }): the ink roughened, specked and pushed solid, toner",
	"scattered near it; and smoke: new_stains with rim: 0 and soft: 90",
], [
	["new_print_wear(#{ scatter: 0.6 })", LEFT, 1030],
	["new_stains(#{ color: #5d5b59, rim: 0, soft: 90, size: 520 })", LEFT, 1400],
], copied, [
	new_stains(#{ seed: 8, count: 5, size: 520, color: "#5d5b59", strength: 0.4, rim: 0.0, soft: 90 }),
	new_print_wear(#{ seed: 1, scatter: 0.6 }),
]);

// Book faces: glyphsets drawn as a scribe's pen strokes, for a broad
// flat nib, each with a text style of its name: its alphabet, then a line
// (or a few) in its style.
let book_faces = |title, faces| {
	let art = sheet("appendix");
	art.add(subhead(title, TOP));
	art.add(caption("glyphset(name) and text_style(name): faces drawn as a scribe's strokes, each style a Fraktur nib held", TOP + 50));
	art.add(caption("at the angle its face was drawn for, inputs: #{ \"nib.rotation\" }, pressing evenly (pressure_profile: constant)", TOP + 84));
	let y = TOP + 170;
	for face in faces {
		let face_style = face.style;
		art.add(caption(face.label, y));
		let alphabet = face_style;
		alphabet.type = face_style.type.changed(#{ glyph_scale: face.scale });
		for (row, k) in face.rows { art.add(write_line(row, vec2(LEFT + 20, y + 60 + k * face.scale * 1.7), alphabet)); }
		let below = y + 60 + face.rows.len() * face.scale * 1.7;
		if face.block {
			art.add(write_block(face.sample, vec2(LEFT + 20, below), RIGHT - LEFT - 40, face_style).canvas);
		} else {
			art.add(write_line(face.sample, vec2(LEFT + 20, below + 20), face_style));
		}
		y += face.height;
	}
	book.bind("appendix", art);
};
let face_rows = ["ABCDEFGHIJKLMNOPQRSTUVWXYZ", "abcdefghijklmnopqrstuvwxyz", "0123456789 .,;:!?'\"()-"];
book_faces.call("book faces", [
	#{ style: text_style("blackletter"), label: "blackletter: textura, broken minims on diamond feet, its capitals, old-style figures and stops", scale: 30.0, rows: face_rows, sample: "Lorem ipsum dolor sit amet", block: false, height: 330 },
	#{ style: text_style("rotunda"), label: "rotunda: round gothic, textura's sides curved, its capitals doubled with a hairline", scale: 30.0, rows: face_rows, sample: "Consectetur adipiscing elit", block: false, height: 330 },
	#{ style: text_style("jagged_caps"), label: "jagged_caps: spurred capitals for a nib held flat, uncial A, D, E and T; lower case is set in them", scale: 34.0, rows: ["ABCDEFGHIJKLM", "NOPQRSTUVWXYZ"], sample: "LOREM IPSUM DOLOR", block: false, height: 300 },
]);
book_faces.call("book faces: text and versals", [
	#{ style: text_style("missal_hand"), label: "missal_hand: a round book hand on straight stems, with an uncial d", scale: 26.0, rows: [face_rows[0], face_rows[1], face_rows[2] + " —&"], sample: LOREM.sub_string(0, 200), block: true, height: 340 },
	#{ style: text_style("missal_italic"), label: "missal_italic: its italic, narrower and leant, a single-storey a and a looped k", scale: 26.0, rows: face_rows, sample: LOREM.sub_string(0, 200), block: true, height: 340 },
	#{ style: text_style("lombardic"), label: "lombardic: versals, crescents and waisted stems laid flat as fill parts, hairline serifs drawn over", scale: 44.0, rows: ["ABCDEFGHIJKLM", "NOPQRSTUVWXYZ"], sample: "LOREM", block: false, height: 300 },
]);

// Typeset pages of the appendix, each with its running head and folio set
// by its own layout (as sheet and bind draw them), so the page is one
// canvas: running_head() gives their boxes, the folio a flow of its own.
let bind_typeset = |pages| {
	for page in pages {
		book.add("appendix", page);
	}
};
fn running_head() {
	[
		label("appendix", #{ role: "running", flex: #{ position: "absolute", text_wrap: "none", top: 75, left: 100, width: 600, height: 60 }, paragraph: #{ valign: "center" } }),
		rule(#{ role: "running_rule", flex: #{ position: "absolute", text_wrap: "none", top: 146, left: 100, width: 1000, height: 8 } }),
		flow("folio", #{ flex: #{ position: "absolute", text_wrap: "none", top: global::H - 100, left: global::W / 2 - 60, width: 120, height: 40 }, paragraph: #{ align: "center", valign: "center" } }),
	]
}
let m3_roles = #{
	subhead: #{ style: HEADING, type: new_type_style(LOCHE, 36) },
	caption: #{ style: CAPTION, type: new_type_style(PLAIN, 20), paragraph: #{ line_height: 1.35 } },
	body: #{ style: TEXT, type: new_type_style(PLAIN, 24), paragraph: #{ line_height: 1.45 } },
	rule: #{ style: LINE },
	running: #{ style: HEADING, type: new_type_style(LOCHE, 48) },
	running_rule: #{ style: CAPTION },
	folio: #{ style: CAPTION, type: new_type_style(PLAIN, 24) },
};

// Small capitals, notes and verse: a run-in head in small capitals, notes
// at the foot of a column and beside one, and verse whose run-over lines
// hang.
fn notes_page(n, info) {
	column(running_head() + [
		flow("head", #{ role: "subhead", flex: #{ height: 50 } }),
		flow("caps_label", #{ role: "caption" }),
		column([
			flow("body", #{ flex: #{ grow: 1 } }),
			rule(#{ flex: #{ height: 8, margin: #{ right: 640 } } }),
			notes("body", #{ flex: #{ height: 150 } }),
		], #{ flex: #{ height: 380, gap: 8 } }),
		flow("side_label", #{ role: "caption" }),
		row([
			flow("glossed", #{ flex: #{ grow: 1 } }),
			notes("glossed", #{ role: "side", flex: #{ width: 340 } }),
		], #{ flex: #{ height: 210, gap: 40 } }),
		flow("verse_label", #{ role: "caption" }),
		flow("verse", #{ flex: #{ grow: 1, margin: #{ right: 430 } } }),
	], #{ flex: #{ padding: [195, 100, 130, 100], gap: 14 } })
}
bind_typeset.call(new_layout("notes", Fn("notes_page")).typeset(#{
	width: W, height: H,
	flows: #{
		head: "small caps, notes and verse",
		folio: `${book.next}`,
		caps_label: "type: #{ small_caps: true } sets small letters as small capitals, and a span of it is a run-in head: [Lorem ipsum dolor.]{head}. A caret and a label in brackets marks a note, and starting a line, with a colon after it, writes the note; notes(\"body\") under the column sets those marked so far, numbered as their markers are, in the span note: small and raised (type raise: 0.45)",
		body: markdown("[Lorem ipsum dolor.]{head} Sit amet, consectetur adipiscing elit,[^a] sed do eiusmod tempor incididunt ut labore et dolore magna aliqua. Ut enim ad minim veniam, quis nostrud exercitation ullamco laboris[^b] nisi ut aliquip ex ea commodo consequat. Duis aute irure dolor in reprehenderit in voluptate velit esse cillum dolore eu fugiat nulla pariatur.[^c]\n\n[^a]: Lorem ipsum dolor sit amet, consectetur adipiscing elit.\n\n[^b]: Sed do eiusmod tempor incididunt ut *labore* et dolore.\n\n[^c]: Ut enim ad minim veniam, quis nostrud exercitation."),
		side_label: "markdown(text, #{ note_number: \"(#)\" }) writes their numbers (1), (2), ...; a notes slot beside the text sets them as side notes, here with the span note unraised",
		glossed: markdown("Lorem ipsum dolor sit amet,[^x] consectetur adipiscing elit, sed do eiusmod tempor incididunt ut labore et dolore magna aliqua. Ut enim ad minim veniam,[^y] quis nostrud exercitation ullamco laboris nisi ut aliquip ex ea commodo consequat.\n\n[^x]: Duis aute irure dolor in reprehenderit.\n\n[^y]: In voluptate velit esse cillum dolore eu fugiat nulla pariatur.", #{ note_number: "(#)" }),
		verse_label: "paragraph: #{ hang: 2.5 }: a line of verse that runs over goes on further in; each line a line of the text, a stanza a paragraph",
		verse: "Lorem ipsum dolor sit amet, consectetur adipiscing elit, sed do eiusmod\nTempor incididunt ut labore\nEt dolore magna aliqua\n\nUt enim ad minim veniam, quis nostrud exercitation ullamco laboris\nNisi ut aliquip",
	},
	roles: m3_roles + #{
		body: m3_roles.body + #{ spans: #{ head: #{ type: #{ small_caps: true }, style: #{ color: RED } } } },
		notes: #{ style: TEXT, type: new_type_style(PLAIN, 19), paragraph: #{ line_height: 1.3, paragraph_gap: 0.3 } },
		glossed: m3_roles.body + #{ spans: #{ note: #{ type: #{ raise: 0.0, glyph_scale_factor: 0.85 }, style: #{ color: RED } } } },
		side: #{ style: pen(RED), type: new_type_style(PLAIN, 19, #{ italic: true }), paragraph: #{ line_height: 1.3, paragraph_gap: 0.5 }, spans: #{ note: #{ type: #{ raise: 0.0, glyph_scale_factor: 1.0, italic: false } } } },
		verse: m3_roles.body + #{ paragraph: #{ line_height: 1.4, hang: 2.5, paragraph_gap: 0.9 } },
	},
}));

// Initials and rules: a versal's filigree down the margin, a framed and
// crowned initial, both in styles of their own, and each kind of rule.
fn initials_page(n, info) {
	let kind_row = |kind| row([
		label(`kind: "${kind}"`, #{ role: "caption", flex: #{ width: 220 } }),
		rule(#{ kind: kind, flex: #{ grow: 1 } }),
	], #{ flex: #{ height: 34, gap: 20 } });
	column(running_head() + [
		flow("head", #{ role: "subhead", flex: #{ height: 50 } }),
		flow("initials_label", #{ role: "caption" }),
		row([
			column([
				initial("first", #{ role: "versal", flex: #{ position: "absolute", top: 6, left: 64, width: 110, height: 110 }, filigree: true }),
				flow("first", #{ role: "body", flex: #{ grow: 1, margin: #{ left: 64 } } }),
			], #{ flex: #{ grow: 1 } }),
			column([
				initial("second", #{ role: "boxed", flex: #{ position: "absolute", top: 40, left: 0, width: 100, height: 100, padding: 12 }, boxed: #{ crown: 5 } }),
				flow("second", #{ role: "body", flex: #{ grow: 1, margin: #{ top: 40 } } }),
			], #{ flex: #{ grow: 1 } }),
		], #{ flex: #{ height: 400, gap: 60 } }),
		flow("styled_label", #{ role: "caption" }),
		column([
			initial("third", #{ role: "versal", flex: #{ position: "absolute", top: 46, left: 64, width: 96, height: 96, padding: 10 }, filigree: #{ length: 230, style: #{ color: global::INK } }, boxed: #{ crown: 9, style: #{ color: global::INK } } }),
			flow("third", #{ role: "body", flex: #{ grow: 1, margin: #{ left: 64, top: 46 } } }),
		], #{ flex: #{ height: 290 } }),
		flow("rules_label", #{ role: "caption" }),
		kind_row.call("line"),
		kind_row.call("double"),
		kind_row.call("wave"),
		kind_row.call("ornament"),
	], #{ flex: #{ padding: [195, 100, 130, 100], gap: 14 } })
}
bind_typeset.call(new_layout("initials", Fn("initials_page")).typeset(#{
	width: W, height: H,
	flows: #{
		head: "initials and rules",
		folio: `${book.next}`,
		initials_label: "initial(flow, #{ filigree: true }): a versal's pen-work, a beaded bar down the margin with a rosette at each end and sprigs to the letter; #{ boxed: #{ crown: 5 } }: a frame round it, crowned with knobbed bars, which text wraps round",
		first: LOREM.sub_string(0, 330),
		second: "Duis aute irure dolor in reprehenderit in voluptate velit esse cillum dolore eu fugiat nulla pariatur. Excepteur sint occaecat cupidatat non proident, sunt in culpa qui officia deserunt mollit anim id est laborum.",
		styled_label: "filigree: #{ length, style } and boxed: #{ crown, style }: drawn in styles of their own over the letter's, here near-black about a red versal",
		third: "Ut enim ad minim veniam, quis nostrud exercitation ullamco laboris nisi ut aliquip ex ea commodo consequat. Duis aute irure dolor in reprehenderit in voluptate velit esse cillum dolore eu fugiat nulla pariatur. Excepteur sint occaecat cupidatat non proident, sunt in culpa qui officia deserunt mollit anim id est laborum.",
		rules_label: "rule(#{ kind }): a line, two, a wave or a line broken by a lozenge between dots, scaled to the box's breadth",
	},
	roles: m3_roles + #{
		versal: #{ style: text_style("lombardic").style, type: #{ glyphset: glyphset("lombardic") } },
		boxed: #{ style: LINE, type: #{ glyphset: glyphset("jagged_caps") } },
		rule: #{ style: new_style(new_brush_style(RED, "Ink Pen", #{ brush_size: 1.4, min_pressure: 0.7, pressure_profile: "constant" }), new_handwriting_style()) },
	},
}));

// Ornament: the ornaments glyphset's pieces, set round frames by
// art::frame and repeated along paths by path.band.
let ornaments = glyphset("ornaments");
let orn_line = new_style(new_brush_style(INK, "Ink Pen", #{ brush_size: 1.0, min_pressure: 0.6, max_pressure: 0.6, pressure_profile: "constant" }), new_handwriting_style());
let orn_ink = pen(INK);
let orn_red = pen(RED);
let art = sheet("appendix");
art.add(subhead("ornament: frames and bands", TOP));
art.add(caption("glyphset(\"ornaments\"): printer's ornament, each glyph a part fill (a woodcut's black, holes in it, black", TOP + 50));
art.add(caption("in those) that canvas.add lays flat, and its lines over it", TOP + 84));
let orn_names = ["rosette_tile", "cross_tile", "scroll_band", "scroll_corner", "corner_curl", "leaf_band", "leaf_spray", "fleuron", "rosette", "bead"];
for (name, k) in orn_names {
	let at = vec2(LEFT + 100 + (k % 5) * 200, TOP + 175 + (k / 5) * 140);
	art.add(ornaments.glyph(name, #{ scale: 58.0, position: at }), #{ fill: if k % 2 == 0 { orn_ink } else { orn_red }, lines: orn_line });
	art.add(write_in(name, at.x - 55, at.y + 72, 17, CAPTION, PLAIN));
}
let y = TOP + 420;
art.add(caption("art::frame(center, width, height, #{ breadth, corner, edge, rules: true }): the corner mirrored into the others,", y));
art.add(caption("the sides filled with whole repeats, their tops outward", y + 34));
art.add(art::frame(vec2(LEFT + 190, y + 250), 380, 340, #{ breadth: 44, corner: ornaments.glyph("rosette_tile"), edge: ornaments.glyph("scroll_band"), rules: true }), #{ fill: orn_ink, lines: orn_line, rules: orn_line });
art.add(write_in("sides: [\"top\"]: a heading's bar", LEFT + 420, y + 90, 18, CAPTION, PLAIN));
art.add(art::frame(vec2(LEFT + 710, y + 135), 580, 40, #{ breadth: 40, sides: ["top"], corner: ornaments.glyph("scroll_corner"), edge: ornaments.glyph("scroll_band") }), #{ fill: orn_red, lines: orn_line });
art.add(write_in("mirror: false turns the corner; gap: 8 between repeats", LEFT + 420, y + 195, 18, CAPTION, PLAIN));
art.add(art::frame(vec2(LEFT + 710, y + 315), 580, 190, #{ breadth: 30, corner: ornaments.glyph("corner_curl"), edge: ornaments.glyph("leaf_band"), mirror: false, gap: 8 }), #{ fill: orn_red, lines: orn_line });
let y = TOP + 870;
art.add(caption("path.band(art, #{ breadth, gap, flip }): art repeated along a path and bent to it, its top on the path's left", y));
let seal = vec2(LEFT + 160, y + 200);
art.add(new_circle(seal, 150).band(ornaments.glyph("bead"), #{ breadth: 14, gap: 3 }), #{ fill: orn_ink, lines: orn_line });
art.add(new_circle(seal, 118).band(ornaments.glyph("rosette"), #{ breadth: 26 }), #{ fill: orn_red, lines: orn_line });
art.add(new_circle(seal, 101), orn_line);
art.add(new_circle(seal, 135), orn_line);
art.add(wave(LEFT + 360, RIGHT, y + 90, 90).band(ornaments.glyph("leaf_band"), #{ breadth: 40 }), #{ fill: orn_red, lines: orn_line });
art.add(new_line(vec2(LEFT + 360, y + 180), vec2(RIGHT, y + 180)).band(ornaments.glyph("cross_tile"), #{ breadth: 48 }), #{ fill: orn_red, lines: orn_line });
art.add(new_line(vec2(LEFT + 360, y + 255), vec2(RIGHT, y + 255)).band(ornaments.glyph("leaf_spray"), #{ breadth: 46, gap: 26 }), #{ fill: orn_ink, lines: orn_line });
let arc = new_curve([vec2(LEFT + 360, y + 360), vec2(LEFT + 540, y + 312), vec2(LEFT + 720, y + 360)]);
art.add(arc.band(ornaments.glyph("scroll_band"), #{ breadth: 30, flip: true }), #{ fill: orn_ink, lines: orn_line });
art.add(write_in("flip: true", LEFT + 495, y + 385, 17, CAPTION, PLAIN));
art.add(new_line(vec2(LEFT + 770, y + 345), vec2(RIGHT, y + 345)).band(new_circle(vec2(0, 0), 1), #{ breadth: 16, gap: 9 }), CAPTION);
art.add(write_in("a path's band is a path", LEFT + 770, y + 385, 17, CAPTION, PLAIN));
book.bind("appendix", art);

// Interlace: bands woven over and under in turn, edged, filled, gilded.
let gilt_edge = new_style(new_brush_style("#b07d22", "Ink Pen", #{ brush_size: 1.5, min_pressure: 0.6, max_pressure: 0.6, pressure_profile: "constant" }), new_handwriting_style());
let art = sheet("appendix");
art.add(subhead("ornament: interlace", TOP));
art.add(caption("art::interlace(paths, width, #{ gap, start }): each subpath a band's middle, over and under in turn wherever", TOP + 50));
art.add(caption("bands cross: #{ fill, edges, middle }, a band going under stopping a gap short of the edges over it", TOP + 84));
let at = |k| vec2(LEFT + 120 + k * 255, TOP + 250);
let star_points = [];
for k in 0..5 { star_points.push(at.call(3) + vec2(0, 8) + vec2(0, -105).rotated(k.to_float() * 4.0 * PI() / 5.0)); }
let formations = [
	[new_polygon(at.call(0), 100, 4), new_polygon(at.call(0), 100, 4, #{ angle: PI() / 4.0 })],
	[new_circle(at.call(1) - vec2(42, 0), 74), new_circle(at.call(1) + vec2(42, 0), 74)],
	[new_polygon(at.call(2) + vec2(0, -8), 108, 3, #{ angle: -PI() / 2.0 }), new_polygon(at.call(2) + vec2(0, 18), 78, 4, #{ angle: PI() / 4.0 })],
	[new_polyline(star_points, #{ closed: true })],
];
for strands in formations {
	art.add(art::interlace(strands, 12, #{ gap: 3 }), #{ edges: gilt_edge });
}
for (name, k) in ["two squares", "two rings", "a triangle, a square", "one strand, crossing itself"] {
	art.add(write_in(name, at.call(k).x - 100, TOP + 390, 17, CAPTION, PLAIN));
}
let y = TOP + 440;
art.add(caption("fill gilded with path.flood(style, #{ texture: \"leaf\" }), or laid flat by canvas.add with the edges and middles", y));
let trefoil = [];
for i in 0..72 {
	let t = i.to_float() / 72.0 * 2.0 * PI();
	trefoil.push(vec2(LEFT + 140, y + 225) + vec2(sin(t) + 2.0 * sin(2.0 * t), cos(t) - 2.0 * cos(2.0 * t)) * 42.0);
}
let knot = art::interlace(new_curve(trefoil, #{ closed: true }), 24);
art.add(knot.fill.flood(#{ color: "#d4a640" }, #{ texture: "leaf", wear: 0.15 }));
art.add(knot, #{ edges: orn_line });
let merciful = art::interlace([new_circle(vec2(LEFT + 450, y + 200), 95), new_circle(vec2(LEFT + 570, y + 200), 95)], 24, #{ gap: 4 });
art.add(merciful, #{ fill: orn_red, edges: gilt_edge });
let rings = [];
for k in 0..3 {
	let a = k.to_float() * 2.0 * PI() / 3.0 - PI() / 2.0;
	rings.push(new_circle(vec2(LEFT + 860, y + 210) + vec2(cos(a), sin(a)) * 55.0, 76));
}
art.add(art::interlace(rings, 18), #{ fill: orn_ink, edges: orn_line, middle: pen(RED) });
let y = TOP + 820;
art.add(caption("open bands are cut square at their ends: a plait of three waves", y));
let plait = [];
for k in 0..3 {
	let points = [];
	for i in 0..=60 {
		let x = i.to_float() / 60.0;
		points.push(vec2(LEFT + 20 + x * 960, y + 110 + 55.0 * sin(x * 6.0 * PI() + k.to_float() * 2.0 * PI() / 3.0)));
	}
	plait.push(new_curve(points));
}
art.add(art::interlace(plait, 22, #{ gap: 4 }), #{ fill: orn_red, edges: orn_line });
let y = TOP + 1030;
art.add(caption("start: \"under\" swaps every crossing; gap: 0 butts a band against the one over it", y));
for (options, k) in [#{}, #{ start: "under" }, #{ gap: 0 }, #{ gap: 10 }] {
	let c = vec2(LEFT + 120 + k * 255, y + 110);
	art.add(art::interlace([new_circle(c - vec2(32, 0), 58), new_circle(c + vec2(32, 0), 58)], 16, options), #{ fill: orn_red, edges: orn_line });
	art.add(write_in(["#{ }", "start: \"under\"", "gap: 0", "gap: 10"][k], c.x - 60, y + 200, 17, CAPTION, PLAIN));
}
book.bind("appendix", art);

// Sacred geometry: geo::'s figures, each a map of parts to style apart.
let geo_ink = new_style(new_brush_style(INK, "Ink Pen", #{ brush_size: 1.3, min_pressure: 0.6, max_pressure: 0.6, pressure_profile: "constant" }), new_handwriting_style());
let geo_red = new_style(new_brush_style(RED, "Ink Pen", #{ brush_size: 1.3, min_pressure: 0.6, max_pressure: 0.6, pressure_profile: "constant" }), new_handwriting_style());
let art = sheet("appendix");
art.add(subhead("geometry: sacred figures", TOP));
art.add(caption("geo::sri_yantra(center, radius, #{ angle }): parts triangles, bindu, circles, lotus, girdles and gate,", TOP + 50));
art.add(caption("each styled apart with canvas.add(parts, styles), or left out", TOP + 84));
let yc = vec2(LEFT + 240, TOP + 380);
let yantra = geo::sri_yantra(yc, 96);
art.add(yantra.lotus.flood(#{ color: GOLD }, #{ texture: "wash", inset: 1.5 }));
art.add(yantra.bindu.flood(#{ color: RED }));
art.add(yantra, #{ triangles: geo_red, bindu: geo_red, circles: geo_ink, lotus: geo_ink, girdles: geo_ink, gate: geo_ink });
let figure_at = |k| vec2(LEFT + 650 + (k % 2) * 245, TOP + 245 + (k / 2) * 290);
art.add(geo::flower_of_life(figure_at.call(0), 108), #{ circles: geo_ink, border: geo_red });
art.add(geo::metatron(figure_at.call(1), 108), #{ circles: geo_ink, lines: geo_red });
let v = geo::vesica(figure_at.call(2) - vec2(42, 0), figure_at.call(2) + vec2(42, 0));
art.add(v.lens.flood(#{ color: RED }, #{ texture: "wash" }));
art.add(v, #{ circles: geo_ink, lens: geo_red });
art.add(geo::nested_polygons(figure_at.call(3), 108, [3, 4, 5, 6]), #{ polygons: geo_red, circles: geo_ink });
for (name, k) in ["geo::flower_of_life(center, radius)", "geo::metatron(center, radius)", "geo::vesica(a, b)", "geo::nested_polygons(c, r, [3, 4, 5, 6])"] {
	art.add(write_in(name, figure_at.call(k).x - 118, figure_at.call(k).y + 130, 15, CAPTION, PLAIN));
}
let y = TOP + 700;
art.add(caption("options: flower_of_life's rings (2) and angle; metatron's and nested_polygons' angle", y));
let variant_at = |k| vec2(LEFT + 100 + k * 200, y + 150);
art.add(geo::flower_of_life(variant_at.call(0), 85, #{ rings: 1 }), #{ circles: geo_ink, border: geo_red });
art.add(geo::flower_of_life(variant_at.call(1), 85, #{ rings: 3, angle: PI() / 6.0 }), #{ circles: geo_ink, border: geo_red });
art.add(geo::metatron(variant_at.call(2), 85, #{ angle: PI() / 6.0 }), #{ circles: geo_ink, lines: geo_red });
art.add(geo::nested_polygons(variant_at.call(3), 85, [3, 4, 5, 6, 7, 8], #{ angle: PI() }), #{ polygons: geo_red, circles: geo_ink });
art.add(geo::vesica(variant_at.call(4) - vec2(0, 34), variant_at.call(4) + vec2(0, 34)), #{ circles: geo_ink, lens: geo_red });
for (name, k) in ["rings: 1", "rings: 3, angle", "angle: PI() / 6", "8 sides in, angle: PI()", "a above b"] {
	art.add(write_in(name, variant_at.call(k).x - 80, y + 255, 15, CAPTION, PLAIN));
}
art.add(caption("turned by angle; and only some parts styled", y + 300));
art.add(geo::sri_yantra(vec2(LEFT + 150, y + 445), 50, #{ angle: PI() }), #{ triangles: geo_red, circles: geo_ink, gate: geo_ink });
art.add(geo::sri_yantra(vec2(LEFT + 480, y + 445), 50), #{ triangles: geo_ink, lotus: geo_red });
art.add(geo::sri_yantra(vec2(LEFT + 810, y + 445), 50), #{ gate: geo_red, girdles: geo_ink, bindu: geo_red });
book.bind("appendix", art);

// Faces of a drawing's lines, and copies round a centre.
let art = sheet("appendix");
art.add(subhead("geometry: faces and radial copies", TOP));
art.add(caption("path.faces(#{ min_area }): the regions a path's lines close all round, each a path, outward from", TOP + 50));
art.add(caption("the middle, a ring of them clockwise from the top: to wash, gild or fill one by one", TOP + 84));
let face_at = |k| vec2(LEFT + 160 + k * 340, TOP + 280);
let star = new_polygon(face_at.call(0), 150, 8, #{ step: 3 });
let tints = [RED, GOLD, INK];
for (face, k) in star.faces() {
	art.add(face.flood(#{ color: tints[k % 3] }, #{ texture: "wash", inset: 1.0 }));
}
art.add(star, geo_ink);
let rc = face_at.call(1);
let rose = new_circle(rc + vec2(0, -75), 75).radial(rc, 8);
rose.append(new_circle(rc, 150)).append(new_circle(rc, 40));
for (face, k) in rose.faces() {
	art.add(face.flood(#{ color: if k % 2 == 0 { RED } else { GOLD } }, #{ inset: 1.5 }));
}
art.add(rose, geo_ink);
let tc = face_at.call(2);
let triangles = geo::sri_yantra(tc, 150).triangles;
for face in triangles.faces() {
	if ((face.bounds().center - tc).length() / 22.0).to_int() % 2 == 0 { art.add(face.flood(#{ color: RED }, #{ inset: 1.0 })); }
}
art.add(triangles, geo_ink);
for (name, k) in ["a star's facets, washed in turn", "circles round: every other pane", "a yantra's triangles, in bands"] {
	art.add(write_in(name, face_at.call(k).x - 140, TOP + 460, 15, CAPTION, PLAIN));
}
let y = TOP + 520;
art.add(caption("path.radial(center, count, #{ phase, flip, upright, alternate }), canvas.radial: count copies round", y));
art.add(caption("center, each a count-th further round, the art itself the first, as a new path or canvas", y + 34));
let ring_at = |k| vec2(LEFT + 120 + k * 255, y + 210);
let comma = |c| new_curve([c + vec2(0, -100), c + vec2(30, -72), c + vec2(14, -44), c + vec2(-12, -52)]);
art.add(comma.call(ring_at.call(0)).radial(ring_at.call(0), 12), geo_ink);
art.add(comma.call(ring_at.call(1)).radial(ring_at.call(1), 12, #{ flip: true }), geo_ink);
let ec = ring_at.call(2);
let one_eye = inked_eye(art::eye(ec + vec2(0, -78), 46), RED, LINE);
let bead = new_canvas().add(new_circle(ec + vec2(0, -78), 8), geo_red);
art.add(one_eye.radial(ec, 12, #{ alternate: bead }));
art.add(new_circle(ec, 40), geo_ink);
let bl = glyphset("blackletter");
let letter = new_canvas().add(bl.glyph("A", #{ position: ring_at.call(3) + vec2(0, -88), scale: 36 }), pen(RED));
art.add(letter.radial(ring_at.call(3), 9, #{ upright: true, phase: 0.2 }));
for (name, k) in ["12 copies", "flip: true", "a canvas; alternate: another", "upright: true, phase: 0.2"] {
	art.add(write_in(name, ring_at.call(k).x - 100, y + 330, 15, CAPTION, PLAIN));
}
let y = TOP + 900;
art.add(caption("a rose window: rings of copies, the second turned half a step by phase, its faces filled in turn", y));
let wc = vec2(LEFT + 210, y + 225);
let lace = new_circle(wc + vec2(0, -88), 46).radial(wc, 12);
lace.append(new_circle(wc + vec2(0, -147), 19).radial(wc, 12, #{ phase: PI() / 12.0 }));
lace.append(new_circle(wc, 175)).append(new_circle(wc, 42)).append(new_polygon(wc, 42, 6, #{ step: 2 }));
for (face, k) in lace.faces() {
	if k % 3 != 2 { art.add(face.flood(#{ color: [RED, GOLD][k % 3] }, #{ texture: "wash", inset: 1.5 })); }
}
art.add(lace, geo_ink);
let petal = new_curve([wc + vec2(470, -20), wc + vec2(484, -60), wc + vec2(470, -110), wc + vec2(456, -60)], #{ closed: true });
art.add(petal.radial(wc + vec2(470, 0), 12), geo_red);
art.add(petal.scaled(vec2(0.55, 0.55)).translated(wc + vec2(470, 0) - (wc + vec2(470, 0)) * 0.55).radial(wc + vec2(470, 0), 12, #{ phase: PI() / 12.0 }), geo_ink);
art.add(new_circle(wc + vec2(470, 0), 16), geo_ink);
art.add(write_in("a daisy: one petal, round twice", LEFT + 560, y + 360, 15, CAPTION, PLAIN));
book.bind("appendix", art);

// Vévés: lib/veve's strokes, terminals and sigils, and the veve_marks set.
import "lib/veve" as veve;
import "lib/marks" as marks;
import "lib/spirals" as spirals;
let veve_ink = new_style(new_brush_style(INK, "Ink Pen", #{ brush_size: 2.4, min_pressure: 0.7, max_pressure: 0.7, pressure_profile: "constant" }), new_handwriting_style());
let art = sheet("appendix");
art.add(subhead("sigils: veves", TOP));
art.add(caption("lib/veve's sigil(center, size, #{ seed }): #{ lines, fill }, the lines in a heavy pen, the dots laid flat", TOP + 50));
for (seed, k) in [1, 4, 6] {
	art.add(veve::sigil(vec2(LEFT + 170 + k * 330, TOP + 290), 160, #{ seed: seed }), #{ lines: veve_ink, fill: veve_ink });
	art.add(write_in(`seed: ${seed}`, LEFT + 135 + k * 330, TOP + 490, 15, CAPTION, PLAIN));
}
let y = TOP + 540;
art.add(caption("its strokes, each a path: fringe(path, #{ gap, length, side }), dots(path, #{ gap, size }), mirror(half, x)", y));
let cup = new_arc(vec2(LEFT + 100, y + 70), 80, 0, PI());
art.add(cup, veve_ink).add(veve::fringe(cup, #{ gap: 14, length: 18 }), veve_ink);
let comb = wave(LEFT + 250, LEFT + 470, y + 120, 28);
art.add(comb, veve_ink).add(veve::fringe(comb, #{ side: 0, gap: 18, length: 24 }), veve_ink);
let dc = vec2(LEFT + 620, y + 120);
art.add(veve::dots(new_circle(dc, 72), #{ gap: 15, size: 3.6 }).flood(#{ color: INK }));
let inner = new_circle(dc, 44);
art.add(inner, veve_ink).add(veve::fringe(inner, #{ side: -1, gap: 13, length: 13 }), veve_ink);
let half = new_curve([vec2(LEFT + 860, y + 50), vec2(LEFT + 920, y + 70), vec2(LEFT + 940, y + 140), vec2(LEFT + 900, y + 180)]);
art.add(veve::mirror(half.append(veve::fern(vec2(LEFT + 900, y + 180), vec2(LEFT + 860, y + 215), #{ count: 4 })), LEFT + 860), veve_ink);
for (name, k) in [["fringe(cup)", 40], ["side: 0", 300], ["dots; side: -1 within", 540], ["mirror(half, x)", 800]] {
	art.add(write_in(name[0], LEFT + name[1], y + 250, 15, CAPTION, PLAIN));
}
let y = TOP + 830;
art.add(caption("what lines end in, size long: cross, trefoil, fork, fern, ring, or by name terminal(kind, at, size, angle);", y));
art.add(caption("ray(from, to, kind, size) is a line ending in one", y + 34));
for (kind, k) in ["cross", "trefoil", "fork", "fern", "ring"] {
	let x = LEFT + 70 + k * 200;
	art.add(veve::ray(vec2(x, y + 240), vec2(x, y + 130), kind, 46), veve_ink);
	art.add(write_in(kind, x - 25, y + 270, 15, CAPTION, PLAIN));
}
let y = TOP + 1130;
art.add(caption("symbol_set(\"veve_marks\"): eight marks of theirs, to set among words or round a sigil", y));
let set = symbol_set("veve_marks");
let all = [];
for k in 0..set.base { all.push(k); }
let marks_row = set.glyphs(all);
for (g, k) in marks_row {
	g.scale = 64.0;
	g.position = vec2(LEFT + 50 + k * 125, y + 95);
}
art.add(marks_row, set);
book.bind("appendix", art);

// Marks round shapes, and staffs.
let art = sheet("appendix");
art.add(subhead("marks round shapes, and staffs", TOP));
art.add(caption("lib/marks' corners(path) and on_edges(path, count), each place #{ at, out, angle }: out the way", TOP + 50));
art.add(caption("away from the shape, to set a glyph, a terminal or a word there", TOP + 84));
let oc = vec2(LEFT + 200, TOP + 330);
let octagon = new_polygon(oc, 130, 8);
let gilt_band = art::interlace(octagon, 12);
art.add(gilt_band.fill.flood(#{ color: GOLD }, #{ texture: "leaf", wear: 0.15 }));
art.add(gilt_band, #{ edges: orn_line });
for (m, k) in marks::corners(octagon) {
	art.add(bl.glyph(["A", "G", "L", "A", "N", "O", "M", "E"][k], #{ position: m.at + m.out * 42, scale: 48 }), pen(RED));
}
for m in marks::on_edges(octagon, 2) {
	art.add(veve::cross(m.at + m.out * 20, 26, m.angle), geo_ink);
}
let hc = vec2(LEFT + 560, TOP + 330);
let heptagram = new_polygon(hc, 140, 7, #{ step: 2 });
art.add(heptagram, geo_red);
let lang = glyphset("lang");
for (m, k) in marks::corners(heptagram) {
	art.add(lang.glyph("abcdefg"[k], #{ position: m.at + m.out * 36, scale: 52, rotation: m.angle + PI() / 2.0 }), geo_ink);
}
let open = wave(LEFT + 760, RIGHT - 20, TOP + 330, 120);
art.add(open, geo_ink);
for m in marks::corners(open) {
	art.add(veve::terminal("trefoil", m.at, 30, m.angle), geo_ink);
}
for m in marks::on_edges(open, 5) {
	art.add(new_line(m.at, m.at + m.out * 14), geo_red);
}
for (name, k) in [["glyphs at its corners, crosses on its edges, facing out", 0], ["a star's points", 470], ["an open path: its ends", 700]] {
	art.add(write_in(name[0], LEFT + name[1], TOP + 540, 15, CAPTION, PLAIN));
}
let y = TOP + 600;
art.add(caption("marks::staff(from, to, glyphs, style, #{ size, gap, ends, end_size, glyph_style }): glyphs strung on a", y));
art.add(caption("stem, turned to run along it, the stem broken round each: a canvas", y + 34));
let staff_glyphs = lang.glyphs("odbqpo");
for (end, k) in ["ring", "bar", "dot", "none"] {
	let x = LEFT + 40 + k * 110;
	art.add(marks::staff(vec2(x, y + 530), vec2(x, y + 130), staff_glyphs, geo_red, #{ ends: end, glyph_style: geo_ink }));
	art.add(write_in(`ends: "${end}"`, x - 40, y + 600, 15, CAPTION, PLAIN));
}
// Two rings woven, a medallion each side, staffs from them.
let mc = vec2(LEFT + 720, y + 350);
let woven = art::interlace([new_circle(mc + vec2(0, -70), 120), new_circle(mc + vec2(0, 70), 120)], 18, #{ gap: 3 });
art.add(woven.fill.flood(#{ color: GOLD }, #{ texture: "leaf", wear: 0.1 }));
art.add(woven, #{ edges: geo_red });
for side in [-1.0, 1.0] {
	let medallion = mc + vec2(side * 190, 0);
	art.add(new_circle(medallion, 42), geo_red);
	art.add(bl.glyph(if side < 0.0 { "R" } else { "V" }, #{ position: medallion, scale: 48 }), pen(RED));
	let from = medallion + vec2(0, -side * 46);
	art.add(marks::staff(from, from + vec2(0, -side * 210), lang.glyphs("oqdbo"), geo_red, #{ ends: "ring", glyph_style: geo_red }));
}
art.add(write_in("staffs from medallions, round two rings woven", LEFT + 540, y + 600, 15, CAPTION, PLAIN));
book.bind("appendix", art);

// Glyph blocks, and spiral panels.
let el = glyphset("eldritch");
let art = sheet("appendix");
art.add(subhead("glyph blocks, and spirals", TOP));
art.add(caption("glyphset.block(text, #{ rows, frame, corner, inset, gap, squeeze, aspect }): a few glyphs composed", TOP + 50));
art.add(caption("into one, each stretched to its cell, framed: a glyph to place, turn, set in rings; parts glyph and frame", TOP + 84));
for (text, k) in ["ab", "cde", "fghi", "jklmn", "opqrst"] {
	art.add(el.block(text, #{ position: vec2(LEFT + 70 + k * 135, TOP + 200), scale: 110 }), #{ glyph: geo_ink, frame: geo_red });
}
art.add(el.block("uv", #{ position: vec2(LEFT + 745, TOP + 200), scale: 110, frame: "square", rows: [1, 1] }), geo_ink);
art.add(el.block("wxy", #{ position: vec2(LEFT + 860, TOP + 200), scale: 110, frame: "oval", aspect: 0.62, rows: [1, 1, 1] }), geo_ink);
art.add(el.block("za", #{ position: vec2(LEFT + 965, TOP + 200), scale: 110, frame: "none", squeeze: false }), geo_red);
for (name, k) in [["2 to 6 glyphs, rows by how many", 0], ["square, rows: [1, 1]", 640], ["oval, aspect", 815], ["none, squeeze: false", 905]] {
	art.add(write_in(name[0], LEFT + name[1], TOP + 280, 15, CAPTION, PLAIN));
}
let rc = vec2(LEFT + 230, TOP + 545);
let cartouche = new_canvas().add(el.block("nom", #{ position: rc + vec2(0, -190), scale: 64 }), #{ glyph: geo_ink, frame: geo_ink });
art.add(cartouche.radial(rc, 14));
art.add(new_circle(rc, 150), geo_ink).add(new_polygon(rc, 150, 3), geo_red);
for (text, k) in ["ab", "cdq", "efgh", "ij", "klm"] {
	art.add(el.block(text, #{ position: vec2(LEFT + 520, TOP + 380 + k * 82), scale: 74, frame: "square" }), geo_ink);
}
art.add(write_in("a ring of them, canvas.radial; a column", LEFT + 60, TOP + 800, 15, CAPTION, PLAIN));
let y = TOP + 840;
art.add(caption("lib/spirals' spiral(center, radius, #{ turns, angle, clockwise, inner }), pack(region, #{ sizes, gap, seed,", y));
art.add(caption("count }) and panel(region, #{ spacing, rings, ... }): spirals in circles packed into a shape", y + 34));
let box = new_rectangle(vec2(LEFT + 300, y + 250), 560, 300);
art.add(box.band(ornaments.glyph("bead"), #{ breadth: 16, gap: 3 }), #{ fill: orn_ink, lines: orn_line });
art.add(spirals::panel(new_rectangle(vec2(LEFT + 300, y + 250), 520, 260), #{ seed: 3, sizes: [10, 60] }), geo_ink);
for (o, k) in [#{ turns: 4 }, #{ turns: 7, clockwise: false }, #{ turns: 3, inner: 26 }] {
	art.add(spirals::spiral(vec2(LEFT + 720 + (k % 2) * 170, y + 150 + (k / 2) * 190), 62, o), geo_ink);
}
art.add(write_in("turns: 4", LEFT + 680, y + 235, 15, CAPTION, PLAIN));
art.add(write_in("turns: 7, clockwise: false", LEFT + 790, y + 235, 15, CAPTION, PLAIN));
art.add(write_in("turns: 3, inner: 26", LEFT + 660, y + 425, 15, CAPTION, PLAIN));
book.bind("appendix", art);

// Music, engraved from text.
let staff_line = new_style(new_brush_style(INK, "Ink Pen", #{ brush_size: 0.9, min_pressure: 0.6, max_pressure: 0.6, pressure_profile: "constant" }), new_handwriting_style());
let note_pen = new_style(new_brush_style(INK, "Ink Pen", #{ brush_size: 1.4, min_pressure: 0.6, max_pressure: 0.6, pressure_profile: "constant" }), new_handwriting_style());
let red_note = new_style(new_brush_style(RED, "Ink Pen", #{ brush_size: 1.4, min_pressure: 0.6, max_pressure: 0.6, pressure_profile: "constant" }), new_handwriting_style());
let music_styles = #{ staff: staff_line, bars: staff_line, signs: note_pen, notes: note_pen, fill: note_pen, fill_signs: note_pen };
let art = sheet("appendix");
art.add(subhead("music, written as text", TOP));
art.add(caption("music::staff(text, at, width, #{ space, spacing, justify, glyphs }): ABC notation engraved on staves,", TOP + 50));
art.add(caption("each line a staff: parts staff, bars, signs, notes, fill and fill_signs, for canvas.add", TOP + 84));
let dirge = "M:3/4\nL:1/8\nK:A\ne2 A2 B2 | c2 e2 {a}e2 | dc B2 cd | e2 fe d2 | (cB A2) cd |\n"
	+ "e2 fe d2 | cB c2 A2 :: {a}e2 fe dc | B2 cd e2 | (3fed c2 B2 |\n"
	+ "A2 cB AG | A4- A2 | d2 cB A2 | HA6 |]";
art.add(music::staff(dirge, vec2(LEFT, TOP + 160), RIGHT - LEFT, #{ space: 10 }), music_styles);
let y = TOP + 520;
for (line, k) in ["M:3/4  L:1/8  K:A   (the time, the unit note, the key)", "e2 A2 B2   c2 e2 {a}e2   dc B2 cd   (notes, lengths, a grace note)", "(cB A2) slurs, :: repeats, (3fed a triplet, A4- a tie, H a fermata"] {
	art.add(write_in(line, LEFT, y + k * 30, 18, TEXT, PLAIN));
}
let y = TOP + 640;
art.add(caption("the bass clef and a flat key, accidentals, chords and rests; #{ justify: false } sets each bar", y));
art.add(caption("at its own room; a red pen for the notes, the staff in ink", y + 34));
let bass = "M:C\nL:1/8\nK:Bb bass\n[B,,D,F,]4 z2 F,,G,, | A,,B,,C,D, _E,2 =E,2 | F,4 z4 | ^F,2 G,A, B,2 z2 |\n"
	+ "D,2 .F,2 !accent!B,,2 z2 | z8 | [D,F,]2 z2 z4 | B,,8 |]";
art.add(music::staff(bass, vec2(LEFT, y + 130), RIGHT - LEFT, #{ space: 9, justify: false }), music_styles + #{ notes: red_note, fill: red_note });
let y = TOP + 990;
art.add(caption("rests, sixteenths, grace notes and dotted rhythms, in 6/8, at #{ space: 7 }", y));
let jig = "M:6/8\nL:1/8\nK:D\n{g}f2e d2B | A>BA F2A | d/e/f/g/a/b/ a2f | z3 z2 c | (3ddd d2 z/ z/ z | d6 |]";
art.add(music::staff(jig, vec2(LEFT, y + 90), RIGHT - LEFT, #{ space: 7 }), music_styles);
book.bind("appendix", art);

// Lineages: a tree layout, and the lineage_tree illustration.
let art = sheet("appendix");
art.add(subhead("lineage trees", TOP));
art.add(caption("graph::tree(graph, sizes, #{ gap, level_gap, direction }): a Graph's ways from parent to child", TOP + 50));
art.add(caption("as a tidy tree: points, size, depths, and each way's line; a second parent goes round (red)", TOP + 84));
let kin = graph::parse("Ada -> Bel\nAda -> Cy\nBel -> Dee\nBel -> Eli\nCy -> Fen\nCy -> Gil\nHal -> Ivo\nHal -> Fen\nIvo -> Jo");
let boxes = [];
for n in kin.nodes { boxes.push([54, 26]); }
for (direction, k) in ["down", "right"] {
	let laid = graph::tree(kin, boxes, #{ gap: 14, level_gap: 30, direction: direction });
	let origin = vec2(LEFT + k * 520, TOP + 150);
	for (p, n) in laid.points {
		let at = origin + vec2(p[0], p[1]);
		art.add(new_rectangle(at, 54, 26), LINE);
		let name = write_in(kin.nodes[n].name, 0, 0, 16, TEXT, PLAIN);
		art.add(name.translate_by(at - name.bounds().center));
	}
	for e in laid.edges {
		let points = [];
		for p in e.points { points.push(origin + vec2(p[0], p[1])); }
		art.add(new_polyline(points), if e.tree { LINE } else { pen(RED) });
	}
	art.add(write_in(`direction: "${direction}"`, origin.x, TOP + 440, 18, CAPTION, PLAIN));
}
let y = TOP + 500;
art.add(caption("illustration(\"lineage_tree\", #{ ... }): a lineage, roots marked, A -- B a doubtful (dashed) descent", y));
let traditions = graph::parse("The Solemn Strider -> Catherine of Dalbrook\nCatherine of Dalbrook -> Marcus the Bloody\nCatherine of Dalbrook -> Everard the Kind\n"
	+ "Marcus the Bloody -> The Cateye\nMarcus the Bloody -> Lennart of the Fens\nEverard the Kind -> Ronan the Pale\nThe Cateye -> The Sixteen Thorns\n"
	+ "The Crimson Pine Witches -> Veloria of Ewell\nVeloria of Ewell -> Mad Alys\nVeloria of Ewell -> Lupine of Tyor\nMad Alys -> Arlo the Cruel\nLupine of Tyor -> Ronan the Pale\nLupine of Tyor -- Dennira the Pyre\n"
	+ "The Curse of Asis -> Zora the Maiden\nThe Curse of Asis -> Roux of the Crescent\nZora the Maiden -> Ezra, Prince of Thieves\nRoux of the Crescent -> Red Adeline\nRoux of the Crescent -> Synack the Rope");
let names = #{ style: TEXT, type: new_type_style(PLAIN, 19.0), paragraph: new_paragraph_style(#{ align: "center" }) };
let lineage = illustration("lineage_tree", #{ width: RIGHT - LEFT, height: 640.0, name_width: 116.0, gap: 14.0, level_gap: 46.0, mark_size: 26.0 }).run(#{ graph: traditions, name_style: names })[0];
art.add(lineage.translate_by(vec2(LEFT, y + 70)));
art.add(caption("path.dashed(dash, gap, #{ fit }): the path in dashes, as a new path", BOTTOM - 120));
art.add(wave(LEFT, LEFT + 420, BOTTOM - 40, 40).dashed(12, 6), LINE);
art.add(new_circle(vec2(LEFT + 560, BOTTOM - 40), 34).dashed(14, 8, #{ fit: true }), pen(RED));
art.add(new_polyline([vec2(LEFT + 660, BOTTOM - 10), vec2(LEFT + 760, BOTTOM - 70), vec2(LEFT + 880, BOTTOM - 10)]).dashed(5, 5), LINE);
art.add(write_in("12, 6", LEFT + 440, BOTTOM - 10, 16, CAPTION, PLAIN));
art.add(write_in("fit", LEFT + 612, BOTTOM - 10, 16, CAPTION, PLAIN));
book.bind("appendix", art);

// Timelines.
let art = sheet("appendix");
art.add(subhead("timelines", TOP));
art.add(caption("illustration(\"timeline\", #{ direction, from, to, step, suffix, length, lane, gap, bar, ruled }): lives", TOP + 50));
art.add(caption("as bars against a scale of years, in as few lanes as fit; entries a line each, Name: from-to", TOP + 84));
let house = "Catherine of Dalbrook: 577-711\nAmbrose of Danah: 604-695\nMarcus the Bloody: 615-735\nChymeric Raulen: 701-1408\n"
	+ "Galvea: 673-786\nAmbrose the Strayed: 621-780\nLennart of the Fens: 703-860\nThe Sixteen Thorns: 791-951\nRed Adeline: 751-877\n"
	+ "The Burning: 790\nMarguerite the Crustaceous: 777-964\nVeloria of Ewell: 951-1053\nThe Unnamed: 1120-1360\nSynack the Rope: 1157-1220\nMad Alys: 851-1061";
let tl = illustration("timeline", #{ width: RIGHT - LEFT, height: 820.0, length: 700.0, step: 100, suffix: "V", lane: 92.0, name_size: 15.0, year_size: 14.0 });
art.add(tl.run(#{ entries: house })[0].translate_by(vec2(LEFT, TOP + 140)));
let y = TOP + 960;
art.add(caption("#{ direction: \"across\" }, entries as #{ name, from, to }, a moment with no to; ruled: false", y));
let ages = [#{ name: "The First Kings", from: 1, to: 340 }, #{ name: "The Long Winter", from: 300, to: 420 }, #{ name: "The Founding", from: 412 },
	#{ name: "The Second Kings", from: 430, to: 760 }, #{ name: "The Schism", from: 690, to: 900 }, #{ name: "The Flood", from: 905 }];
let across = illustration("timeline", #{ direction: "across", width: RIGHT - LEFT, height: 360.0, length: 940.0, step: 100, lane: 64.0, ruled: false, name_size: 16.0 });
art.add(across.run(#{ entries: ages })[0].translate_by(vec2(LEFT, y + 60)));
book.bind("appendix", art);

// Maps.
import "lib/map" as map;
let map_pen = new_style(new_brush_style(INK, "Ink Pen", #{ brush_size: 1.1, min_pressure: 0.6, max_pressure: 0.9, pressure_profile: "constant" }), new_handwriting_style());
let map_fine = new_style(new_brush_style(INK, "Ink Pen", #{ brush_size: 0.6, min_pressure: 0.6, max_pressure: 0.9, pressure_profile: "constant" }), new_handwriting_style());
let river_pen = new_style(new_brush_style(INK, "Ink Pen", #{ brush_size: 1.5, min_pressure: 0.6, max_pressure: 0.9, pressure_profile: "constant" }), new_handwriting_style());
let map_text = #{ style: new_style(new_brush_style(INK, "Ink Pen", #{ brush_size: 0.9, min_pressure: 0.6, max_pressure: 0.9, pressure_profile: "constant" }), new_handwriting_style()), type: new_type_style(glyphset("missal_italic"), 16.0) };
let map_caps = map_text + #{ type: new_type_style(PLAIN, 18.0) };
let mo = #{ pen: map_pen, fine: map_fine, text: map_text };
let art = sheet("appendix");
art.add(subhead("maps", TOP));
art.add(caption("lib/map: coast and shore, river, border, mountains, forest, town, pointer, compass, lettering and", TOP + 50));
art.add(caption("strew, from the map_marks glyphset; marks drawn farthest first, the nearer covering them", TOP + 84));
let land = map::coast([vec2(292, 430), vec2(437, 360), vec2(590, 400), vec2(726, 350), vec2(870, 430), vec2(896, 660), vec2(845, 900), vec2(913, 1060),
	vec2(726, 1110), vec2(522, 1090), vec2(360, 1100), vec2(267, 960), vec2(335, 740), vec2(250, 570)], #{ seed: 4, rough: 0.26 });
art.add(land, map_pen);
art.add(map::shore(land, 6.0), map_fine);
art.add(map::river([vec2(360, 620), vec2(462, 680), vec2(539, 740), vec2(590, 800)], #{ seed: 2 }), river_pen);
art.add(map::river([vec2(886, 700), vec2(786, 780), vec2(726, 860), vec2(675, 960), vec2(624, 1090)], #{ seed: 5 }), river_pen);
art.add(map::river([vec2(277, 920), vec2(360, 890), vec2(437, 920), vec2(480, 970)], #{ seed: 7, step: 9.0 }), river_pen);
art.add(map::border([vec2(624, 860), vec2(675, 960), vec2(726, 1110)], #{}), map_pen);
art.add(map::border([vec2(360, 1100), vec2(437, 980), vec2(522, 960)], #{}), map_pen);
art.add(map::border([vec2(480, 400), vec2(522, 520)], #{}), map_pen);
art.add(map::mountains([vec2(437, 550), vec2(556, 530), vec2(675, 560), vec2(760, 640), vec2(777, 760), vec2(743, 860)], mo + #{ seed: 3, size: [26.0, 40.0], spacing: 0.45, band: 30.0 }));
art.add(map::mountains([vec2(335, 1000), vec2(437, 1020), vec2(556, 1060)], mo + #{ seed: 8, size: [20.0, 30.0], spacing: 0.5, band: 16.0 }));
art.add(map::forest(new_circle(vec2(360, 470), 34), mo + #{ seed: 1, size: 10.0 }));
art.add(map::forest(new_polyline([vec2(480, 700), vec2(539, 690), vec2(556, 740), vec2(496, 750)], #{ closed: true }), mo + #{ seed: 2, size: 10.0 }));
art.add(map::forest(new_circle(vec2(828, 800), 38), mo + #{ seed: 3, size: 11.0, names: ["pine"] }));
art.add(map::forest(new_circle(vec2(394, 1000), 26), mo + #{ seed: 4, size: 10.0 }));
art.add(map::town(vec2(335, 740), "Dis", mo));
art.add(map::town(vec2(573, 640), "Cathay", mo + #{ kind: "castle", side: "below" }));
art.add(map::town(vec2(794, 460), "Urgos", mo + #{ kind: "city" }));
art.add(map::pointer(vec2(110, 640), "SALAIREA", PI(), mo + #{ text: map_caps }));
art.add(map::pointer(vec2(1080, 420), "EVASHA", 0.0, mo + #{ text: map_caps }));
art.add(map::compass(vec2(1030, 1170), mo + #{ size: 100.0 }));
art.add(map::lettering("Kingdom of CATHAY", vec2(556, 800), mo));
art.add(map::lettering("Kingdom of BRAYAN", vec2(335, 860), mo));
art.add(map::lettering("The Rill-Sea", vec2(160, 450), mo));
art.add(map::lettering("the eastern reach", vec2(80, 100), mo + #{ along: new_curve([vec2(888, 480), vec2(917, 570), vec2(917, 660)]), offset: 16.0 }));
art.add(map::strew(new_rectangle(vec2(208, 900), 140, 360), "wave", mo + #{ seed: 1, count: 8, avoid: land.copy().offset(14.0) }));
art.add(map::strew(new_circle(vec2(658, 1000), 40), "marsh", mo + #{ seed: 2, count: 5, size: 14.0 }));
let y = BOTTOM - 150;
art.add(caption("the map_marks glyphs, one of each, drawn with map::marks", y));
let row = [];
for (name, k) in ["mountain", "peak", "hill", "tree", "pine", "town", "city", "castle", "marsh", "wave", "compass", "pointer"] {
	let size = if name == "compass" { 30.0 } else if name == "pointer" { 36.0 } else if name in ["town", "city"] { 30.0 } else if name == "castle" { 26.0 } else { 34.0 };
	let at = vec2(LEFT + 40 + k * 84, if name in ["mountain", "peak", "hill", "tree", "pine", "marsh", "wave"] { y + 110 } else { y + 90 });
	row.push(#{ name: name, at: at, size: size });
	art.add(write_in(name, LEFT + 10 + k * 84, y + 140, 14, CAPTION, PLAIN));
}
art.add(map::marks(row, mo));
book.bind("appendix", art);

// Callouts and swatches.
import "lib/callouts" as callouts;
let co = #{ pen: LINE, text: #{ style: TEXT, type: new_type_style(PLAIN, 18.0) } };
let art = sheet("appendix");
art.add(subhead("callouts and swatches", TOP));
art.add(caption("lib/callouts' aligned(points, labels, x, #{ gap, align, leaders, clear }): labels in a column, each", TOP + 50));
art.add(caption("as high as its point as the others let it be; around(points, labels, tree, o): clear of a tree", TOP + 84));
let figure = glyphset("figures").glyph("scarecrow", #{ scale: 520.0, position: vec2(LEFT + 330, TOP + 420) });
let figure_parts = figure.parts();
let figure_styles = #{};
for k in figure_parts.keys() { figure_styles[k] = LINE; }
art.add(figure_parts, figure_styles);
let spots = [vec2(LEFT + 330, TOP + 190), vec2(LEFT + 330, TOP + 240), vec2(LEFT + 330, TOP + 330), vec2(LEFT + 330, TOP + 346), vec2(LEFT + 330, TOP + 430), vec2(LEFT + 330, TOP + 520)];
for s in spots { art.add(new_circle(s, 9), pen(RED)); }
art.add(callouts::aligned(spots, ["Spirit", "Wisdom", "Truth", "Love", "Resolve", "Pleasure"], LEFT + 170, co));
art.add(callouts::aligned(spots, ["crown", "brow", "throat", "heart", "navel", "root"], LEFT + 500, co + #{ align: "left", leaders: true }));
art.add(write_in("leaders: false; align: \"left\", leaders: true", LEFT, TOP + 720, 16, CAPTION, PLAIN));
// Around: a ring of points round a star.
let hub = vec2(LEFT + 800, TOP + 400);
let star = new_polygon(hub, 150, 7, #{ step: 3 });
art.add(star, LINE);
let tree = new_avoidance_tree().add(star, #{ margin: 6 });
let tips = [];
for k in 0..7 { tips.push(hub + vec2(0, -150).rotated(k * 2.0 * PI() / 7.0)); }
for t in tips { art.add(new_circle(t, 5), pen(RED)); }
art.add(callouts::around(tips, ["Salt", "Sulphur", "Mercury", "Ash", "Brine", "Gall", "Vitriol"], tree, co + #{ distance: 18.0 }));
art.add(write_in("around: the star's points, leaders, each label clear of the rest", LEFT + 580, TOP + 720, 16, CAPTION, PLAIN));
let y = TOP + 790;
art.add(caption("across(y, x0, x1, #{ avoid, clear, left, right, over }): rules broken round a figure, labelled", y));
let body = new_circle(vec2(LEFT + 500, y + 200), 90);
let halo = new_circle(vec2(LEFT + 500, y + 90), 40);
art.add(body, pen(RED)).add(halo, pen(RED));
let shape = body.copy().union(halo);
art.add(callouts::across(y + 90, LEFT, RIGHT, co + #{ avoid: shape, left: "Words of Power", right: "Chanting Voice", over: "verbal components" }));
art.add(callouts::across(y + 180, LEFT, RIGHT, co + #{ avoid: shape, left: "Red Letters", right: "Staves of Mad Alys", over: "written components" }));
art.add(callouts::across(y + 260, LEFT, RIGHT, co + #{ avoid: shape, left: "Implements", right: "Cutting", over: "ritual items" }));
let y = BOTTOM - 110;
art.add(caption("swatches(colors, at, #{ size, gap, names, across }): colour laid flat in squares, named", y));
art.add(callouts::swatches([BLUE, "#5c3f8f", GREEN, "#3f9a4c", INK, "#f2efe6", GOLD, RED], vec2(LEFT, y + 30), co + #{ names: ["azurite", "violet", "verdigris", "malachite", "lamp black", "lead white", "ochre", "madder"], size: 30.0 }));
book.bind("appendix", art);

// The script glyphsets, each named by the symbol set of its name.
let scripts = sheet("appendix");
scripts.add(subhead("script glyphsets, named", TOP));
scripts.add(caption("glyphsets lang_liturgy, missal_runes and missal_materials, each glyph named by the symbol set of its", TOP + 50));
scripts.add(caption("name (symbol_set(name).names), drawn in its style's pen: text_style(name, #{ color })", TOP + 84));
let y = TOP + 150;
for row in [
	["lang_liturgy", "rsemhnuovxgl", text_style("lang_liturgy", #{ color: RED }).style, 6, 34.0, 150.0],
	["missal_runes", "abcdefghijklmnopqrstuvwxy", text_style("missal_runes", #{ color: RED }).style, 9, 28.0, 118.0],
	["missal_materials", "abcdefghijklm", text_style("missal_materials", #{ color: INK }).style, 7, 30.0, 124.0],
] {
	let gs = glyphset(row[0]);
	let names = symbol_set(row[0]).names;
	let ink = row[2];
	scripts.add(write_in(`glyphset("${row[0]}"), symbol_set("${row[0]}")`, LEFT, y, 20, CAPTION, PLAIN));
	let cell = (RIGHT - LEFT) / row[3];
	for k in 0..row[1].len() {
		let at = vec2(LEFT + cell * ((k % row[3]).to_float() + 0.5), y + 30 + row[4] + row[5] * (k / row[3]).to_float());
		scripts.add(gs.glyph(row[1].sub_string(k, 1), #{ position: at, scale: row[4] }), ink);
		let name = names[k];
		scripts.add(write_in(name, at.x - name.len() * 4.6, at.y + row[4] + 24, 16, CAPTION, PLAIN));
	}
	y += 40 + row[5] * ((row[1].len() + row[3] - 1) / row[3]).to_float();
}
book.bind("appendix", scripts);

// The eldritch display glyphs and cursive, written.
let written = sheet("appendix");
written.add(subhead("script glyphsets, written", TOP));
let display = text_style("eldritch_display", #{ color: INK });
let cursive = text_style("eldritch_cursive", #{ color: INK });
written.add(caption("glyphset(\"eldritch_display\"): display glyphs, a to z, tall, boxed and hooked, in its style's fine pen", TOP + 50));
written.add(write_line("abcdefghijklm", vec2(LEFT, TOP + 150), #{ style: display.style, type: new_type_style(glyphset("eldritch_display"), 56.0) }));
written.add(write_line("nopqrstuvwxyz", vec2(LEFT, TOP + 260), #{ style: display.style, type: new_type_style(glyphset("eldritch_display"), 56.0) }));
written.add(write_line("lorem ipsum dolor sit amet", vec2(LEFT, TOP + 360), #{ style: display.style, type: new_type_style(glyphset("eldritch_display"), 40.0) }));
let y = TOP + 450;
written.add(caption("glyphset(\"eldritch_cursive\"): a cipher cursive, a to z, each word written in one stroke (joins),", y));
written.add(caption("set apart at the spaces between words, in text_style(\"eldritch_cursive\")", y + 34));
written.add(write_line("abcdefghijklm nopqrstuvwxyz", vec2(LEFT, y + 130), #{ style: cursive.style, type: new_type_style(glyphset("eldritch_cursive"), 56.0) }));
// The music glyphset's signs by name, as music::staff draws them.
written.add(caption("glyphset(\"music\"): what music::staff engraves with, each sign by its name", y + 680));
for (name, k) in ["treble", "bass", "sharp", "flat", "natural", "rest_quarter", "rest_eighth", "head", "head_open", "fermata", "coda"] {
	written.add(glyphset("music").glyph(name, #{ position: vec2(LEFT + 40 + k * 90, y + 770), scale: 110 }), pen(INK));
}
for (line, k) in ["lorem ipsum dolor sit amet, consectetur adipiscing elit, sed do", "eiusmod tempor incididunt ut labore et dolore magna aliqua.", "Ut enim ad minim veniam, quis nostrud exercitation ullamco", "laboris nisi ut aliquip ex ea commodo consequat. Duis aute", "irure dolor in reprehenderit in voluptate velit esse cillum", "dolore eu fugiat nulla pariatur."] {
	written.add(write_line(line, vec2(LEFT, y + 240 + k * 72), #{ style: cursive.style, type: new_type_style(glyphset("eldritch_cursive"), 40.0) }));
}
book.bind("appendix", written);

// The layouts after the mikey_books, each typeset at the showcase's page
// size on the pages after this one, which names the calls that set them.
let laid = sheet("appendix");
laid.add(subhead("layouts after the books", TOP));
laid.add(caption("five library layouts, typeset on the pages that follow, in the book faces:", TOP + 50));
let y = TOP + 120;
for said in [
	"layout(\"ritual_spread\"): a rite over two facing pages; its rite runs short and ends in its filler",
	"layout(\"missal_chapter\"): a chapter, its notes at the columns' feet, a short column's filler tiled",
	"layout(\"glyph_wall\"): a wall of glyph text round the hole's art, four dots making a diamond",
	"layout(\"seal_page\"): a seal, a line of display glyphs, the text and a row of cartouches",
	"layout(\"missal_title\"): a title page, then the contents, in a frame of bands",
]{
	laid.add(write_in(said, LEFT, y, 18, CAPTION, PLAIN));
	y += 44;
}
y += 30;
laid.add(caption("flow(name, #{ filler }): art ending a slot its flow runs out short in, fitted whole or tiled", y));
laid.add(caption("across (#{ art, gap, min, tile }); a slot none of the flow reaches is filled whole", y + 34));
book.bind("appendix", laid);

fn layout_pages(pages) {
	for p in pages {
		this.add("appendix", p);
	}
}

// ritual_spread: a rite over two facing pages.
let liturgy_pen = text_style("lang_liturgy", #{ color: RED }).style;
let rite_body = text_style("plain_hand", #{ size: 24.0, color: INK });
let rite_roundel = new_canvas().add(new_circle(vec2(0, 0), 100), pen(RED)).add(new_circle(vec2(0, 0), 92), LINE)
	.add(glyphset("lang_liturgy").glyph("m", #{ position: vec2(0, 0), scale: 52 }), liturgy_pen);
let rite_diagram = new_canvas().add(new_circle(vec2(0, 0), 300), LINE).add(new_circle(vec2(0, 0), 250), LINE)
	.add(new_polygon(vec2(0, 0), 250, 7, #{ step: 3, angle: -PI() / 2.0 }), pen(RED));
for (key, k) in ["r", "s", "e", "h", "n", "u", "v"] {
	rite_diagram.add(glyphset("lang_liturgy").glyph(key, #{ position: vec2(0, -275).rotated(k * 2.0 * PI() / 7.0), scale: 18 }), liturgy_pen);
}
let rite_frame = new_canvas().add(art::frame(vec2(0, 0), 1040, 1440, #{ breadth: 36, corner: ornaments.glyph("scroll_corner"), edge: ornaments.glyph("scroll_band") }), #{ fill: pen(INK), lines: LINE });
let rite_filler = new_canvas();
for k in 0..3 { rite_filler.add(ornaments.glyph("fleuron", #{ position: vec2(0, k * 120), scale: 50 }), pen(RED)); }
book.layout_pages(layout("ritual_spread", #{ width: W, height: H }).typeset(#{
	name: "ritual_spread",
	flows: #{
		title: "Lorem Ipsum",
		components: "dolor sit amet\nconsectetur\nadipiscing elit",
		notes: LOREM,
		rite: LOREM,
		liturgy: "rse\nmhn\nuov\nxgl",
		diagram_title: "Tempor Incididunt",
	},
	roles: #{
		title: text_style("blackletter", #{ size: 64.0, color: INK }),
		heading: text_style("blackletter", #{ size: 30.0, color: RED }),
		components: rite_body, notes: rite_body, rite: rite_body,
		liturgy: text_style("lang_liturgy", #{ size: 54.0, color: RED }),
		diagram_title: text_style("blackletter", #{ size: 54.0, color: INK }),
		folio: #{ style: CAPTION, type: new_type_style(PLAIN, 22) },
		bar: #{ style: pen(INK) }, frame: #{ style: LINE }, roundel: #{ style: LINE }, diagram: #{ style: LINE }, filler: #{ style: pen(RED) },
	},
	art: #{ bar: ornaments.glyph("scroll_band"), roundel: rite_roundel, diagram: rite_diagram, frame: rite_frame, filler: rite_filler },
}));

// missal_chapter: a chapter, its short column ending in tiles.
let missal_arch = new_path().move_to(vec2(-100, 160)).line_to(vec2(-100, 0))
	.cubic_to(vec2(-100, -55), vec2(-55, -100), vec2(0, -100)).cubic_to(vec2(55, -100), vec2(100, -55), vec2(100, 0))
	.line_to(vec2(100, 160)).close();
let missal_cut = new_canvas().add(new_circle(vec2(0, -10), 60), LINE).add(new_circle(vec2(0, -46), 14).radial(vec2(0, -10), 8), pen(RED))
	.add(new_line(vec2(-100, 70), vec2(100, 70)), LINE).add(new_line(vec2(0, 70), vec2(0, 160)), LINE);
book.layout_pages(layout("missal_chapter", #{ width: W, height: H, woodcut: 0.5 }).typeset(#{
	name: "missal_chapter",
	flows: #{
		title: "LOREM IPSUM",
		subtitle: "Dolor sit amet",
		body: markdown(LOREM + "[^1]\n\n" + LOREM + "\n\n" + LOREM + "\n\n[^1]: Consectetur adipiscing elit."),
		caption: "Sed do eiusmod tempor",
	},
	roles: #{
		title: text_style("jagged_caps", #{ size: 76.0, color: RED }),
		subtitle: text_style("blackletter", #{ size: 34.0, color: INK }),
		body: text_style("missal_hand", #{ size: 26.0, color: INK }) + #{ paragraph: #{ align: "justify" } },
		notes: text_style("missal_italic", #{ size: 20.0, color: RED }),
		caption: text_style("missal_hand", #{ size: 24.0, color: RED }),
		folio: #{ style: CAPTION, type: new_type_style(PLAIN, 22) },
		initial: #{ style: pen(RED), type: #{ glyphset: glyphset("lombardic") } },
		rule: #{ style: pen(RED) }, woodcut: #{ style: LINE }, arch: #{ style: pen(RED) }, filler: #{ style: pen(RED) },
	},
	art: #{ woodcut: missal_cut, arch: missal_arch, filler: ornaments.glyph("rosette_tile") },
}));

// glyph_wall: glyph text round a diamond.
let wall_hole = new_canvas();
for k in 0..4 { wall_hole.add(new_circle(vec2(0, -200).rotated(k * PI() / 2.0), 6).flood(#{ color: INK })); }
wall_hole.add(new_circle(vec2(0, 0), 110), pen(RED)).add(new_polygon(vec2(0, 0), 105, 7, #{ step: 2, angle: -PI() / 2.0 }), LINE);
let wall_side = new_canvas();
for (w, k) in ["ab", "cde", "fg", "hij", "kl", "mno", "pq", "rst", "uv"] {
	wall_side.add(el.block(w, #{ position: vec2(0, k * 150), scale: 60 }), #{ glyph: LINE, frame: pen(RED) });
}
book.layout_pages(layout("glyph_wall", #{ width: W, height: H }).typeset(#{
	name: "glyph_wall",
	flows: #{ wall: (LOREM + LOREM + LOREM + LOREM + LOREM + LOREM).sub_string(0, 2350) },
	roles: #{ wall: text_style("fine_glyphs", #{ size: 26.0, color: INK }), hole: #{ style: LINE }, sidebar: #{ style: LINE } },
	art: #{ hole: wall_hole, sidebar: wall_side },
}));

// seal_page: a vévé over its words.
let seal_art = new_canvas().add(veve::sigil(vec2(0, 0), 300, #{ seed: 4 }), #{ lines: veve_ink, fill: veve_ink });
let seal_foot = new_canvas();
for (w, k) in ["uv", "wxy", "za", "bcd", "ef", "ghi"] {
	seal_foot.add(el.block(w, #{ position: vec2(k * 150, 0), scale: 60 }), #{ glyph: LINE, frame: pen(RED) });
}
book.layout_pages(layout("seal_page", #{ width: W, height: H }).typeset(#{
	name: "seal_page",
	flows: #{ caption: "lorem ipsum dolor sit amet", text: LOREM + "\n\n" + LOREM },
	roles: #{
		caption: text_style("eldritch_display", #{ size: 40.0, color: RED }),
		text: text_style("eldritch_cursive", #{ size: 32.0, color: INK }),
		seal: #{ style: veve_ink }, foot: #{ style: LINE },
	},
	art: #{ seal: seal_art, foot: seal_foot },
}));

// missal_title: the front matter, a title page and the contents.
book.layout_pages(layout("missal_title", #{ width: W, height: H }).typeset(#{
	name: "missal_title",
	flows: #{
		title: "LOREM IPSUM",
		subtitle: "Dolor sit amet, consectetur adipiscing",
		imprint: "Sed do eiusmod tempor",
		contents: "I. Lorem ipsum\nII. Dolor sit amet\nIII. Consectetur\nIV. Adipiscing elit",
	},
	roles: #{
		title: text_style("jagged_caps", #{ size: 96.0, color: RED }),
		subtitle: text_style("blackletter", #{ size: 40.0, color: INK }),
		imprint: text_style("missal_italic", #{ size: 28.0, color: RED }),
		heading: text_style("jagged_caps", #{ size: 56.0, color: RED }),
		contents: text_style("missal_hand", #{ size: 32.0, color: INK }),
		strip: #{ style: pen(RED) }, side: #{ style: pen(INK) }, ornament: #{ style: pen(RED) },
	},
	art: #{ strip: ornaments.glyph("rosette"), side: ornaments.glyph("leaf_band"), ornament: new_polygon(vec2(0, 0), 60, 8, #{ step: 3 }) },
}));

// Outlines a part each: add_hull's parts keeps out of each letter's
// outline (marks that touch or cross taken as one) where one outline round
// the word bridges over its short letters; text split round either.
let parted = sheet("appendix");
parted.add(subhead("outlines a part each", TOP));
parted.add(caption("tree.add_hull(word, #{ margin }): one outline round all of it; with #{ parts: true }, one round each part,", TOP + 50));
parted.add(caption("marks that touch or cross taken together. Text round each, paragraph #{ layout: \"words\", split_words: true }", TOP + 84));
for (parts, i) in [false, true] {
	let y = TOP + 140 + i * 600;
	parted.add(caption(if parts { "add_hull(word, #{ margin: 6, parts: true })" } else { "add_hull(word, #{ margin: 6 })" }, y));
	let word = write_line("Atlas", vec2(LEFT + 230, y + 260), #{ style: HEADING, type: new_type_style(PLAIN, 150) });
	let tree = new_avoidance_tree().add_hull(word, #{ margin: 6, parts: parts });
	assert(!tree.is_empty, "the word's outlines");
	parted.add(word);
	let around = new_textbox(#{ center: vec2(W / 2.0, y + 240), width: RIGHT - LEFT, height: 380, type: #{ glyph_scale: 18 },
		paragraph: #{ layout: "words", split_words: true }, avoid: tree });
	let lorem = "";
	for n in 0..8 { lorem += LOREM; }
	parted.add(around.fill(PLAIN.glyphs(lorem)).placed, TEXT);
}
book.bind("appendix", parted);

// Water that leaves the ink its own colour: browning, beside the same
// water without it. Worked on the page's pixels, so not in SVG.
let own_ink = sheet("appendix");
own_ink.add(subhead("wet ink, browned or not", TOP));
own_ink.add(caption("new_water_damage(region, #{ browning }): 1, as it comes, takes wet ink toward wet_ink; 0 leaves it its own", TOP + 50));
own_ink.add(caption("colour, and what dries at the edge too", TOP + 84));
for (browning, i) in [1.0, 0.0] {
	let y = TOP + 170 + i * 600;
	own_ink.add(caption(`#{ browning: ${browning} }`, y - 30));
	own_ink.add(write_block(LOREM + LOREM, vec2(LEFT, y + 30), RIGHT - LEFT, #{ style: pen(RED), type: new_type_style(PLAIN, 28), paragraph: #{ line_height: 1.5 } }).canvas);
}
own_ink.add(write_in(`${book.next}`, W / 2 - 8, H - 80, 24, CAPTION, PLAIN));
book.add("appendix", new_page(#{ size: vec2(W, H) }).add(own_ink)
	.add(new_water_damage(new_ellipse(vec2(W / 2.0, TOP + 370), 380, 190), #{ seed: 5 }))
	.add(new_water_damage(new_ellipse(vec2(W / 2.0, TOP + 970), 380, 190), #{ seed: 5, browning: 0 })));

// Bled ink: every stroke alike, over the whole page.
damaged.call("bled ink", [
	"new_ink_bleed(#{ seed, bleed, halo, runs, run_length, grain }): every stroke on the page bleeds",
	"into the paper alike, softened, in a halo along its fibres, and running down a little",
], [["bleed: 1.4, halo: 0.5, runs: 0.6, run_length: 12", LEFT, 1030]],
	[new_ink_bleed(#{ seed: 2, bleed: 1.4, halo: 0.5, runs: 0.6, run_length: 12 })]);

// The twig glyphset: every glyph's three variants over its letter, and lines.
let twigs = sheet("appendix");
let twig = glyphset("twig");
twigs.add(subhead("twig", TOP));
twigs.add(caption("glyphset(\"twig\"): a to z and . , ? ! ' in stems and arms, three variants each, picked at random", TOP + 50));
let keys = "abcdefghijklmnopqrstuvwxyz.,?!'";
for k in 0..keys.len() {
	let key = keys.sub_string(k, 1);
	let at = vec2(LEFT + 60 + (k % 4) * 255, TOP + 130 + (k / 4) * 112);
	for (g, i) in twig.variants(key) {
		g.scale = 66.0;
		g.position = at + vec2(i * 60, 0);
		twigs.add(g, pen(INK));
	}
	twigs.add(write_in(key, at.x - 50, at.y + 36, 20, CAPTION, PLAIN));
}
twigs.add(write_block("lorem ipsum dolor sit amet, consectetur adipiscing elit! sed do eiusmod tempor? ut enim ad minim' veniam, quis nostrud.", vec2(LEFT, TOP + 1050), RIGHT - LEFT, #{ style: pen(RED), type: new_type_style(twig, 52.0), paragraph: #{ line_height: 1.2 } }).canvas);
book.bind("appendix", twigs);

// A page drawn on another: an old page, left in the sun, is the paper of
// a new one. Only seen rendered on paper (--parchment).
let old_page = new_canvas();
old_page.add(write_block(LOREM + LOREM, vec2(LEFT, TOP + 200), RIGHT - LEFT, #{ style: pen(RED), type: new_type_style(PLAIN, 34), paragraph: #{ line_height: 1.5 } }).canvas);
old_page.add(new_circle(vec2(W / 2.0, TOP + 1000), 210), LINE);
old_page.add(new_star(vec2(W / 2.0, TOP + 1000), 200, 80, 7), pen(RED));
let sunned = new_page(#{ name: "sunned", size: vec2(W, H) }).add(old_page).add(new_sun_fading(#{ fade: 0.95, bleach: 0.8, seed: 4 }));
let written_over = sheet("appendix");
written_over.add(subhead("a page drawn on another", TOP));
written_over.add(caption("new_page(#{ paper: old }), or page.paper = old: an old page, its ink, its paper and all that's happened", TOP + 50));
written_over.add(caption("to it, is this one's paper. Rendered on paper (--parchment), this is written over a page left in the sun:", TOP + 84));
written_over.add(caption("new_page(#{ size }).add(text).add(new_sun_fading(#{ fade: 0.95, bleach: 0.8 }))", TOP + 118));
written_over.add(write_line("written since", vec2(LEFT + 130, TOP + 560), #{ style: HEADING, type: new_type_style(LOCHE, 110) }));
written_over.add(write_block(LOREM.sub_string(0, 230), vec2(LEFT + 60, TOP + 900), RIGHT - LEFT - 120, #{ style: TEXT, type: new_type_style(PLAIN, 40), paragraph: #{ line_height: 1.4 } }).canvas);
written_over.add(write_in(`${book.next}`, W / 2 - 8, H - 80, 24, CAPTION, PLAIN));
let over_page = new_page(#{ paper: sunned }).add(written_over);
assert(over_page.size.x == W && over_page.size.y == H, "it's as big as the page it's drawn on");
book.add("appendix", over_page);

// The whisperlight faces: every glyph of each, and a few lines in its text
// style.
let whispers = sheet("appendix");
whispers.add(subhead("whisperlight", TOP));
whispers.add(caption("glyphset(name) and text_style(name): letters nearly English, in the Black Priests' strokes, for a flat nib", TOP + 50));
let whispered = [
	["whisperlight_basic: Latin letters in their strokes, and those of their digits that pass for one", text_style("whisperlight_basic")],
	["whisperlight: a step further from English, strokes left out and a tick hung where one was", text_style("whisperlight")],
	["whisperlight_angular: cut square and hung from a beam, for a Fraktur nib", text_style("whisperlight_angular")],
];
for (face, n) in whispered {
	let y = TOP + 130 + n * 390;
	whispers.add(caption(face[0], y));
	let alphabet = face[1];
	alphabet.type = face[1].type.changed(#{ glyph_scale: 36.0 });
	for (row, k) in ["ABCDEFGHIJKLMNOPQRSTUVWXYZ", "abcdefghijklmnopqrstuvwxyz", "0123456789 .,;:!?&'\u2018\u2019\"\u201c\u201d()-\u2013\u2014\u2026/*"] {
		whispers.add(write_line(row, vec2(LEFT + 20, y + 54 + k * 50), alphabet));
	}
	whispers.add(write_block(LOREM.sub_string(0, 123), vec2(LEFT + 20, y + 222), RIGHT - LEFT - 40, face[1]).canvas);
}
book.bind("appendix", whispers);

// whisperlight_extreme: every sign's five forms, in order, and a few lines,
// each sign in one of its forms.
let arcane = sheet("appendix");
let extreme = glyphset("whisperlight_extreme");
let extreme_look = text_style("whisperlight_extreme");
arcane.add(subhead("whisperlight, extreme", TOP));
arcane.add(caption("glyphset(\"whisperlight_extreme\"): whisperlight's signs in five forms, each further from the letter,", TOP + 50));
arcane.add(caption("as .variants(name) gives them; text (text_style(\"whisperlight_extreme\")) picks among them", TOP + 84));
let labelled = PLAIN.characters();
for (key, k) in extreme.characters() {
	let at = vec2(LEFT + 26 + (k % 4) * 256, TOP + 150 + (k / 4) * 47);
	for (g, i) in extreme.variants(key) {
		g.scale = 38.0;
		g.position = at + vec2(i * 45, 0);
		arcane.add(g, text_style("whisperlight_extreme", #{ size: 38.0 }).style);
	}
	if key in labelled { arcane.add(write_in(key, at.x - 30, at.y - 6, 16, CAPTION, PLAIN)); }
}
arcane.add(write_block(LOREM.sub_string(0, 56), vec2(LEFT + 20, TOP + 1166), RIGHT - LEFT - 40, extreme_look).canvas);
book.bind("appendix", arcane);

// A page's background: black behind a burnt corner and a hole. Only seen
// rendered on paper (--parchment).
let backed = sheet("appendix");
backed.add(subhead("a page's background", TOP));
backed.add(caption("new_page(#{ background: \"black\" }), or page.background = \"black\": the colour behind a page, showing", TOP + 50));
backed.add(caption("where its paper's burnt, torn or worn away, when it's rendered on paper (--parchment); () leaves it clear", TOP + 84));
backed.add(write_block(LOREM + LOREM + LOREM, vec2(LEFT, TOP + 190), RIGHT - LEFT, #{ style: pen(RED), type: new_type_style(PLAIN, 28), paragraph: #{ line_height: 1.5 } }).canvas);
backed.add(write_in(`${book.next}`, W / 2 - 8, H - 80, 24, CAPTION, PLAIN));
book.add("appendix", new_page(#{ size: vec2(W, H), background: "black" }).add(backed)
	.add(new_fire_damage(new_circle(vec2(430, 1080), 110), #{ seed: 6 }))
	.add(new_fire_damage(new_circle(vec2(W + 20, H + 20), 460), #{ seed: 12 })));

// ---- the title page and the contents, which go first ----

// Drawn from a seed of their own, so pages added to the appendix before
// them leave their ink as it is.
seed(1);

// layouts/bordered_title.rhai, a framed title page.
let leaf = new_path().move_to(vec2(0, -22)).quad_to(vec2(14, -4), vec2(0, 22)).quad_to(vec2(-14, -4), vec2(0, -22));
let title = layout("bordered_title").typeset(#{
	width: W, height: H,
	flows: #{ title: "The Showcase", subtitle: "a sample book of everything there is to draw with", credits: "set with a layout file:\nlayouts/bordered_title.rhai" },
	roles: #{
		title: #{ style: HEADING, type: new_type_style(glyphset("copper"), 150), paragraph: #{ line_height: 1.0 } },
		subtitle: #{ style: TEXT, type: new_type_style(PLAIN, 34) },
		credits: #{ style: TEXT, type: new_type_style(PLAIN, 26) },
		frame: #{ style: CAPTION },
		border: #{ style: LINE },
	},
	art: #{ border: leaf },
})[0];
title.name = "01_title";
journal_entry.add(title);

let contents = sheet("contents");
let y = TOP + 40;
for entry in book.contents {
	contents.add(write_in(entry[0], LEFT + 60, y, 40, HEADING, LOCHE));
	contents.add(new_line(vec2(420, y + 12), vec2(980, y + 12)), new_style(new_brush_style(RED, "Ink Pen", #{ brush_size: 1, min_pressure: 0.2, max_pressure: 0.4 }), new_handwriting_style()));
	contents.add(write(`${entry[1]}`, 1010, y, 30));
	y += 110;
}
journal_entry.add(new_page(#{ name: "02_contents", size: vec2(W, H), svg_style: #{ roughness: 1.5, noise_amplitude: 0.8 } }).add(contents));

journal_entry.add(book.pages);

// Every character above has a glyph.
if missing_glyphs().len() > 0 {
	warn("characters with no glyph: " + missing_glyphs());
}
