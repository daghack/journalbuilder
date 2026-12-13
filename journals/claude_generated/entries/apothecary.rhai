// The Apothecary's Shelf: two leaves from the daybook of Master
// Ostrander's apprentice, and a sheet of hints cut from the back of it
// (chains/apothecary).
//
// The shelf: seven jars, each marked with a sign, and the apprentice's
// notes of what he was told about them, never which sign is which herb.
// A reader rules up a grid of places, signs, herbs and virtues and fills
// it from the clues: the order the jars stand in, and with it the legend
// (concordance).
//
// The recipe: the order to take the jars in, written in their signs by
// the Master's rule, and what the apprentice saw the rule do. With the
// legend, the signs are herbs and the herbs numbers, in the herbal's
// order from nought; the herbal says nightshade abides, which the rule
// keeps, so a reader needs fewer sightings than the rule's family alone
// would want (affine_law, steered by the jars' lexicon).
//
// The slips: the hints to both, graded, to be cut out and handed over
// one at a time (layouts/hint_slips).

import "lib/inks" as inks;
import "lib/leaves" as leaves;

const APOTHECARY_INK = "#221a14";
const APOTHECARY_RED = inks::blood();
// The jars on the shelf, left to right: valerian, sage, nightshade, rue,
// mandrake, wormwood, yarrow (A is rue, the herbal's first, to G,
// nightshade).
const APOTHECARY_SHELF = "EBGADCF";
// The recipe: mandrake, rue, nightshade, sage, valerian.
const APOTHECARY_RECIPE = "DAGBE";

let apothecary = chain("apothecary").run(#{
	"shelf.order": symbols(7, APOTHECARY_SHELF),
	"recipe.plain_text": symbols(7, APOTHECARY_RECIPE),
});
let jars = symbol_set("apothecary_jars");

// ---- the shelf ----

seed(8601);
let shelf = leaves::leaf("apothecary_shelf", 111, #{ ink: APOTHECARY_INK, stains: 2, foxing: 110 });

leaves::jot(shelf, "The Top Shelf", vec2(420, 60), 500, #{ size: 40.0, margin: 14 });
leaves::jot(shelf, "Seven jars, and the Master will not say which is which; he says a boy who can't learn his shelf can't be trusted with it. The signs on the jars:",
	vec2(110, 130), 980, #{ size: 26.0 });
// The signs in no order of the shelf's or the herbal's.
let signs = illustration("symbol_rows", #{ per_row: 7, size: 56.0, gap: 64.0 }).run(#{ symbols: symbols(7, "FCADBGE"), symbol_set: jars })[0];
let sb = signs.bounds();
leaves::place(shelf, signs.translate_by(vec2(600 - (sb.min.x + sb.max.x) / 2.0, 250 - sb.min.y)), 12);
leaves::jot(shelf, "The herbs, as the herbal has them: rue, sage, wormwood, mandrake, valerian, yarrow, nightshade. Their virtues, as he taught them me: rest, death, sorrow, the scream, wisdom, bitterness, the stanched wound.",
	vec2(110, 340), 980, #{ size: 26.0 });
leaves::jot(shelf, "What I have been told, and what I have seen:", vec2(110, 470), 980, #{ size: 26.0 });
let clues = apothecary.canvases("clues")[0];
leaves::place(shelf, clues.translate_by(vec2(140, 540)), 12);

journal_entry.add(leaves::bind(shelf, "A jar out of its place is a death in the house. Every jar has its sign, every sign its herb, every herb its virtue, and the shelf is read left to right like a sentence. ", #{ size: 22.0 }));

// ---- the recipe ----

seed(8602);
let recipe = leaves::leaf("apothecary_recipe", 112, #{ ink: APOTHECARY_INK, stains: 1, foxing: 90 });

leaves::jot(recipe, "The Draught for Mistress Hale", vec2(300, 60), 700, #{ size: 40.0, margin: 14 });
leaves::jot(recipe, "He writes his receipts by a rule, so no thief can make them up. The herbal numbers the herbs from nought in its order, and says of the rule only this: nightshade abides. I watched him write, and saw the rule do this:",
	vec2(110, 140), 980, #{ size: 26.0 });
let seen = apothecary.canvases("seen")[0];
leaves::place(recipe, seen.translate_by(vec2(200, 320)), 12);

let below = 320 + (seen.bounds().max.y - seen.bounds().min.y) + 80;
leaves::jot(recipe, "And the receipt itself, the jars to take in their order:", vec2(110, below), 980, #{ size: 26.0 });
let written = apothecary.canvases("written")[0];
let wb = written.bounds();
leaves::place(recipe, written.translate_by(vec2(600 - (wb.min.x + wb.max.x) / 2.0, below + 90 - wb.min.y)), 12);

leaves::jot(recipe, "The rule multiplies, adds and counts round the seven. Nightshade abiding is a thing seen already, and it rules out most of the rules there are.",
	vec2(140, below + 260), 920, #{ size: 26.0, ink: APOTHECARY_RED, turn: -0.012 });

journal_entry.add(leaves::bind(recipe, "Mistress Hale cannot sleep, and has not slept since the river took her son. The draught is for sleep, and the Master says the dose is everything. ", #{ size: 22.0 }));

// ---- the slips ----

seed(8603);
let hints = #{ title: "Hints for the shelf and the draught, to be given one at a time" };
let k = 1;
for part in ["shelf", "recipe"] {
	for h in apothecary.solution(part).hints {
		hints[`hint_${k}`] = (if part == "shelf" { "The shelf. " } else { "The draught. " }) + h;
		k += 1;
	}
}
let red = new_style(new_brush_style(APOTHECARY_RED, "Ink Pen", #{ brush_size: 1.2, min_pressure: 0.5, max_pressure: 0.85 }), new_handwriting_style());
let words = new_style(new_brush_style(APOTHECARY_INK, "Ink Pen", #{ brush_size: 1.3, min_pressure: 0.5, max_pressure: 0.9, pressure_profile: "constant" }), new_handwriting_style());
let plain = glyphset("plain");
journal_entry.add(layout("hint_slips", #{ width: 1200.0, height: 1600.0, rows: 5 }).typeset(#{
	name: "apothecary_slips",
	flows: hints,
	roles: #{
		title: #{ style: words, type: new_type_style(plain, 34.0) },
		number: #{ style: red, type: new_type_style(plain, 24.0) },
		hint: #{ style: words, type: new_type_style(plain, 24.0) },
		cut: #{ style: red },
		fold: #{ style: red },
	},
}));
