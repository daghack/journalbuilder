// Proofs after the mikey_books: a page or two in the manner of each of four
// prop books, set from the library's layouts, in its pen-drawn faces, with
// placeholder text. A rite over two facing pages, as the Book of Lang sets
// one (ritual_spread); a chapter of the Jagged Missal (missal_chapter); a
// wall of glyph text round a seal, as Eldritch Vol 1 has them (glyph_wall);
// and a vévé over its words, as Eldritch Vol 2 has them (seal_page).
//
// A section for each, each starting from its own seed, its constants
// carrying its name (LANG_INK).

import "lib/veve" as veve;

// A pen of a colour and weight, pressed evenly.
fn proof_pen(colour, size) {
	new_style(new_brush_style(colour, "Ink Pen", #{ brush_size: size, min_pressure: 0.6, max_pressure: 0.6, pressure_profile: "constant" }), new_handwriting_style())
}

// ==== lang ====

// A rite: its name beside a bar of scrollwork, its components, notes and
// words in uncial, a column of liturgy glyphs in blue, a gilt roundel the
// notes wrap round; and facing it the rite's circle, gilt, a liturgy glyph
// at each of its seven points, in a frame of scrollwork. Watercolour has
// stained the parchment.

seed(4101);

const LANG_INK = "#2b1d12";
const LANG_RED = "#9b2318";
const LANG_BLUE = "#3b4c9e";
const LANG_GOLD = "#c9a043";

let lang_orn = glyphset("ornaments");
let lang_lit = glyphset("lang_liturgy");
let lang_glyph_style = text_style("lang_liturgy").style;

let lang_body = text_style("plain_hand", #{ size: 26.0, color: LANG_INK });
lang_body.type = new_type_style(glyphset("lang"), 26.0);
lang_body.paragraph.line_height = 1.35;
let lang_rite = lang_body;
lang_rite.paragraph.align = "justify";
let lang_liturgy = text_style("lang_liturgy", #{ size: 54.0 });
lang_liturgy.paragraph.line_height = 1.3;

// A gilt disc, ringed, a liturgy glyph laid on it: made to measure.
fn lang_disc(c, rad, key, glyphs, style) {
	let cv = new_canvas();
	cv.add(new_circle(c, rad * 0.95).flood(#{ color: global::LANG_GOLD }, #{ texture: "leaf", wear: 0.25 }));
	cv.add(new_circle(c, rad * 0.95), proof_pen(global::LANG_INK, 1.2));
	cv.add(new_circle(c, rad), proof_pen("#8a6212", 0.9));
	cv.add(glyphs.glyph(key, #{ position: c, scale: rad * 0.6 }), style);
	cv
}

let lang_roundel = |r| {
	let rad = if r.width < r.height { r.width } else { r.height } * 0.5;
	lang_disc(r.center, rad, "m", lang_lit, lang_glyph_style)
};

// The rite's circle: a gilt band with a glyph at each point of a seven-
// pointed star, the star in the middle, a glyph at its heart.
let LANG_R = 300.0;
let lang_circle = new_canvas();
let lang_band = new_circle(vec2(0, 0), LANG_R).flood(#{ color: LANG_GOLD }, #{ texture: "leaf", wear: 0.2, holes: new_circle(vec2(0, 0), LANG_R * 0.84) });
lang_circle.add(lang_band);
lang_circle.add(new_circle(vec2(0, 0), LANG_R), proof_pen(LANG_INK, 1.4));
lang_circle.add(new_circle(vec2(0, 0), LANG_R * 0.84), proof_pen(LANG_INK, 1.4));
lang_circle.add(new_circle(vec2(0, 0), LANG_R * 0.8), proof_pen(LANG_RED, 1.0));
lang_circle.add(new_polygon(vec2(0, 0), LANG_R * 0.8, 7, #{ step: 3, angle: -PI() / 2.0 }), proof_pen("#8a6212", 1.6));
lang_circle.add(new_polygon(vec2(0, 0), LANG_R * 0.32, 7, #{ angle: -PI() / 2.0 }), proof_pen(LANG_RED, 1.0));
for (key, k) in ["r", "s", "e", "h", "n", "u", "v"] {
	let at = vec2(0, -LANG_R * 0.92).rotated(k.to_float() * 2.0 * PI() / 7.0);
	lang_circle.add(lang_lit.glyph(key, #{ position: at, scale: LANG_R * 0.085 }), lang_glyph_style);
}
lang_circle.add(lang_disc(vec2(0, 0), LANG_R * 0.2, "x", lang_lit, lang_glyph_style));

let lang_frame = new_canvas().add(art::frame(vec2(0, 0), 1040, 1040, #{ breadth: 36, corner: lang_orn.glyph("scroll_corner"), edge: lang_orn.glyph("scroll_band") }), #{ fill: proof_pen(LANG_INK, 1.0), lines: proof_pen(LANG_INK, 1.0) });

let lang_pages = layout("ritual_spread").typeset(#{
	name: "lang",
	flows: #{
		title: "Lorem Ipsum",
		components: "dolor sit amet\nconsectetur\nadipiscing elit\nsed do eiusmod\ntempor incididunt",
		notes: content("lorem").sub_string(0, 330) + ".",
		rite: content("lorem") + "\n\n" + content("lorem"),
		liturgy: "rse\nmhn\nuov\nxgl",
		diagram_title: "Tempor Incididunt",
	},
	roles: #{
		title: text_style("blackletter", #{ size: 64.0, color: LANG_INK }),
		heading: text_style("blackletter", #{ size: 30.0, color: LANG_RED }),
		components: lang_body, notes: lang_body, rite: lang_rite, liturgy: lang_liturgy,
		diagram_title: text_style("blackletter", #{ size: 54.0, color: LANG_INK }),
		folio: text_style("blackletter", #{ size: 26.0, color: LANG_RED }),
		bar: #{ style: proof_pen(LANG_INK, 1.0) }, frame: #{ style: proof_pen(LANG_INK, 1.0) },
		roundel: #{ style: proof_pen(LANG_INK, 1.0) }, diagram: #{ style: proof_pen(LANG_INK, 1.0) },
	},
	art: #{
		bar: lang_orn.glyph("scroll_band"),
		roundel: lang_roundel,
		diagram: lang_circle,
		frame: lang_frame,
	},
});
for (p, k) in lang_pages {
	p.add(new_stains(#{ seed: 11 + k, count: 4, size: 380.0, color: "#a8793e", strength: 0.3 }));
	journal_entry.add(p);
}

// ==== missal ====

// A chapter: its title in jagged capitals over a wavy rule, a Lombardic
// initial with its pen-work, the text in the missal's hand with its notes
// at the columns' feet, and a window under a gilt arch, hand-coloured,
// its caption in red. A column the text leaves short ends in woodcut
// rosettes. The paper is cream, and has been crumpled.

seed(4201);

const MISSAL_INK = "#2b1d12";
const MISSAL_RED = "#9b2318";
const MISSAL_BLUE = "#2f4f8a";
const MISSAL_GOLD = "#c9a043";

let missal_orn = glyphset("ornaments");
let missal_red = text_style("missal_hand", #{ size: 27.0, color: MISSAL_RED });
let missal_body = text_style("missal_hand", #{ size: 27.0, color: MISSAL_INK });
missal_body.paragraph.align = "justify";
let missal_notes = text_style("missal_italic", #{ size: 21.0, color: MISSAL_RED });

// The window: lancets under a rose, washed in blue and red, in an arch.
let MISSAL_ARCH = new_path().move_to(vec2(-100, 160)).line_to(vec2(-100, 0))
	.cubic_to(vec2(-100, -55), vec2(-55, -100), vec2(0, -100)).cubic_to(vec2(55, -100), vec2(100, -55), vec2(100, 0))
	.line_to(vec2(100, 160)).close();
let missal_window = new_canvas();
missal_window.add(MISSAL_ARCH.flood(#{ color: "rgba(47, 79, 138, 0.35)" }, #{ texture: "wash" }));
let missal_rose_c = vec2(0, -18);
let missal_petals = new_circle(missal_rose_c + vec2(0, -34), 22).radial(missal_rose_c, 8);
missal_window.add(missal_petals.flood(#{ color: "rgba(155, 35, 24, 0.55)" }, #{ texture: "wash" }));
missal_window.add(missal_petals, proof_pen(MISSAL_INK, 1.2));
missal_window.add(new_circle(missal_rose_c, 62), proof_pen(MISSAL_INK, 1.4));
missal_window.add(new_circle(missal_rose_c, 12).flood(#{ color: MISSAL_GOLD }, #{ texture: "leaf" }));
for x in [-60.0, 0.0, 60.0] {
	let lancet = new_path().move_to(vec2(x - 22, 150)).line_to(vec2(x - 22, 78)).cubic_to(vec2(x - 22, 62), vec2(x - 10, 52), vec2(x, 48)).cubic_to(vec2(x + 10, 52), vec2(x + 22, 62), vec2(x + 22, 78)).line_to(vec2(x + 22, 150)).close();
	missal_window.add(lancet.flood(#{ color: if x == 0.0 { "rgba(155, 35, 24, 0.5)" } else { "rgba(47, 79, 138, 0.5)" } }, #{ texture: "wash" }));
	missal_window.add(lancet, proof_pen(MISSAL_INK, 1.2));
}
missal_window.add(MISSAL_ARCH, proof_pen(MISSAL_INK, 1.4));

let missal_band = art::interlace(MISSAL_ARCH, 9);
let missal_arch = new_canvas();
missal_arch.add(missal_band.fill.flood(#{ color: MISSAL_GOLD }, #{ texture: "leaf", wear: 0.15 }));
missal_arch.add(missal_band, #{ edges: proof_pen("#8a6212", 1.0) });

let missal_tile = new_canvas().add(missal_orn.glyph("rosette_tile"), proof_pen(MISSAL_RED, 1.0));

let missal_pages = layout("missal_chapter").typeset(#{
	name: "missal",
	flows: #{
		title: "LOREM IPSUM",
		subtitle: "Dolor sit amet, consectetur",
		body: markdown(content("lorem") + "[^1]\n\n" + content("lorem") + "\n\n" + content("lorem").sub_string(0, 120) + ".[^2]\n\n[^1]: Sed do eiusmod tempor incididunt.\n\n[^2]: Ut labore et dolore magna aliqua."),
		caption: "Ut enim ad minim veniam",
	},
	roles: #{
		title: text_style("jagged_caps", #{ size: 76.0, color: MISSAL_RED }),
		subtitle: text_style("blackletter", #{ size: 34.0, color: MISSAL_INK }),
		body: missal_body, notes: missal_notes, caption: missal_red, folio: missal_red,
		initial: #{ style: missal_red.style, type: #{ glyphset: glyphset("lombardic") } },
		rule: #{ style: missal_red.style },
		woodcut: #{ style: missal_body.style }, arch: #{ style: missal_body.style }, filler: #{ style: missal_red.style },
	},
	art: #{ woodcut: missal_window, arch: missal_arch, filler: missal_tile },
});
for (p, k) in missal_pages {
	p.paper = "cream";
	p.add(new_crumple(#{ seed: 21 + k }));
	journal_entry.add(p);
}

// ==== eldritch ====

// Two pages after the books of the old ones, on photocopied paper. A wall
// of glyph text round a diamond holding a seal, a column of cartouches
// beside it; and a vévé over a line of display glyphs and a block of the
// cursive cipher, cartouches at its foot.

seed(4301);

const ELDRITCH_INK = "#1c1714";

let eldritch_glyphs = glyphset("eldritch");
let eldritch_pen = proof_pen(ELDRITCH_INK, 1.2);
let eldritch_heavy = proof_pen(ELDRITCH_INK, 2.6);

// Cartouches down a column, or along a row.
fn eldritch_cartouches(glyphs, words, across, style) {
	let cv = new_canvas();
	for (w, k) in words {
		let at = if across { vec2(k * 150, 0) } else { vec2(0, k * 150) };
		cv.add(glyphs.block(w, #{ position: at, scale: 60 }), style);
	}
	cv
}

// The seal in the wall: a seven-pointed star in a ring of dots, a
// cartouche at its heart, in a diamond marked by a dot at each corner.
let ELDRITCH_R = 200.0;
let eldritch_seal = new_canvas();
for k in 0..4 {
	eldritch_seal.add(new_circle(vec2(0, -ELDRITCH_R * 1.32).rotated(k.to_float() * PI() / 2.0), 7).flood(#{ color: ELDRITCH_INK }));
}
eldritch_seal.add(veve::dots(new_circle(vec2(0, 0), ELDRITCH_R * 0.92), #{ gap: 12, size: 3.0 }).flood(#{ color: ELDRITCH_INK }));
eldritch_seal.add(new_circle(vec2(0, 0), ELDRITCH_R * 0.82), eldritch_heavy);
eldritch_seal.add(new_polygon(vec2(0, 0), ELDRITCH_R * 0.8, 7, #{ step: 2, angle: -PI() / 2.0 }), eldritch_pen);
eldritch_seal.add(eldritch_glyphs.block("vex", #{ position: vec2(0, 0), scale: 80 }), eldritch_pen);

let eldritch_wall = content("lorem");
for k in 0..5 { eldritch_wall += " " + content("lorem"); }
// As much as fills the page.
eldritch_wall = eldritch_wall.sub_string(0, eldritch_wall.len() - 150);

let eldritch_pages = layout("glyph_wall").typeset(#{
	name: "eldritch_wall",
	flows: #{ wall: eldritch_wall },
	roles: #{
		wall: text_style("fine_glyphs", #{ size: 24.0, color: ELDRITCH_INK }),
		hole: #{ style: eldritch_pen }, sidebar: #{ style: eldritch_pen },
	},
	art: #{
		hole: eldritch_seal,
		sidebar: eldritch_cartouches(eldritch_glyphs, ["ab", "cde", "fg", "hij", "kl", "mno", "pq", "rst"], false, eldritch_pen),
	},
});

// The vévé.
let eldritch_veve = new_canvas();
eldritch_veve.add(veve::sigil(vec2(0, 0), 300, #{ seed: 4 }), #{ lines: eldritch_heavy, fill: eldritch_heavy });
let eldritch_ring = new_circle(vec2(0, 0), 330);
eldritch_veve.add(eldritch_ring, eldritch_pen).add(veve::fringe(eldritch_ring, #{ side: 1, gap: 14, length: 14 }), eldritch_pen);

let eldritch_text = content("lorem") + "\n\n" + content("lorem").sub_string(0, 260) + ".";
for p in layout("seal_page").typeset(#{
	name: "eldritch_veve",
	flows: #{ caption: "lorem ipsum dolor sit amet", text: eldritch_text },
	roles: #{
		caption: text_style("eldritch_display", #{ size: 40.0, color: ELDRITCH_INK }),
		text: text_style("eldritch_cursive", #{ size: 30.0, color: ELDRITCH_INK }),
		seal: #{ style: eldritch_heavy }, foot: #{ style: eldritch_pen },
	},
	art: #{
		seal: eldritch_veve,
		foot: eldritch_cartouches(eldritch_glyphs, ["uv", "wxy", "za", "bcd", "ef", "ghi"], true, eldritch_pen),
	},
}) {
	eldritch_pages.push(p);
}
for (p, k) in eldritch_pages {
	p.paper = "photocopy";
	p.add(new_print_wear(#{ seed: 31 + k, scatter: 0.4 }));
	journal_entry.add(p);
}
