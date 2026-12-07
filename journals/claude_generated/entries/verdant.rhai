// The Verdant Litany: a leaf from the chapel book of the zealots of the
// Green, who light seven lamps, each a colour, in an order the Green
// gives them. The order is on the leaf, but rewritten by the Green's law,
// one rule over the seven colours that the zealot never writes down; what
// they did write is what they saw the law do. A reader numbers the
// colours in the litany's order, writes an equation for each thing seen,
// finds the law, and undoes it (chains/verdant: affine_law, base 7).
//
// A sober hand, a scholar's, has added a note in red: the only hint that
// it is arithmetic at all.

import "lib/inks" as inks;
import "lib/leaves" as leaves;

seed(8101);

const VERDANT_INK = "#1f2a1a";
const VERDANT_RED = inks::blood();
// The lamps, lit in this order: white, gold, red, green, violet, blue,
// black: in base 7, A is green (0), B red (1) and on to G, violet (6).
const VERDANT_ORDER = "CEBAGFD";

let result = chain("verdant").run(#{ "law.plain_text": symbols(7, VERDANT_ORDER) });
let colours = symbol_set("verdant_colours");

let leaf = leaves::leaf("verdant", 81, #{ ink: VERDANT_INK, stains: 1, foxing: 90 });

// ---- the litany's colours, in its order ----

leaves::jot(leaf, "The Seven of the Litany, as they are sung", vec2(250, 70), 800, #{ size: 40.0, margin: 14 });
let legend = illustration("symbol_legend", #{ size: 64.0, cell: 150.0, gap: 6.0, name_size: 26.0, glyph_ink: VERDANT_INK, name_ink: VERDANT_INK })
	.run(#{ symbol_set: colours })[0];
leaves::place(leaf, legend.translate_by(vec2(80, 160)), 14);

// ---- what the zealot saw the Green do ----

leaves::jot(leaf, "Seen in the chapel, the night of the long rain:", vec2(110, 420), 900, #{ size: 32.0 });
let notes = result.canvases("notes")[0];
leaves::place(leaf, notes.translate_by(vec2(150, 500)), 14);

// ---- the order, as the Green has written it ----

leaves::jot(leaf, "The lamps are to be lit thus, and in no other way:", vec2(110, 860), 900, #{ size: 32.0 });
let order = result.canvases("order")[0];
let ob = order.bounds();
leaves::place(leaf, order.translate_by(vec2(600 - (ob.min.x + ob.max.x) / 2.0, 960)), 14);

// ---- a scholar's note ----

leaves::jot(leaf, "It is a rule, not a revelation. Count the colours from nothing as the litany sings them; the Green multiplies, adds, and counts round the seven. Two things seen are enough to know it, and then to undo it.",
	vec2(140, 1180), 900, #{ size: 30.0, ink: VERDANT_RED, turn: -0.015 });

journal_entry.add(leaves::bind(leaf, "Green before all, green after all. The root is patient and the root is owed. What is cut grows back; what is buried rises; the lamp that goes out is lit again in its turn. Seven lamps for seven colours, and the Green alone says in what order they wake. ", #{ size: 22.0 }));
