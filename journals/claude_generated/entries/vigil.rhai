// The Night Vigil at Saint Lucan's: three leaves of what the sexton
// found in the chapel after the vigil, each keeping a word
// (chains/vigil).
//
// The seal: the Sun's square, most of its numbers scraped from the brass,
// and a spirit's sigil cut across it; the square fills in a line at a
// time, and the sigil's corners are letters (magic_square).
//
// The sheet: the winding sheet, its first rows knotted by a weaver's
// rule, and the last rows knotted against it (weavers_rule).
//
// The candles: four vigils of nine candles, as each was left, lit or
// dark; which were touched are the letter's bits (vigil_candles).

import "lib/inks" as inks;
import "lib/leaves" as leaves;

const VIGIL_INK = "#1b1714";
const VIGIL_RED = inks::blood();
const VIGIL_SEAL = "SORATH";
const VIGIL_SHEET = "SHE SLEEPS";
const VIGIL_CANDLES = "WAKE";

let vigil = chain("vigil").run(#{
	"seal.plain_text": symbols(27, VIGIL_SEAL),
	"sheet.plain_text": symbols(27, VIGIL_SHEET),
	"candles.plain_text": symbols(27, VIGIL_CANDLES),
});

// Something centred across the leaf, its top at y.
fn vigil_centred(canvas, y) {
	let b = canvas.bounds();
	canvas.translate_by(vec2(600 - (b.min.x + b.max.x) / 2.0, y - b.min.y))
}

// ---- the seal ----

seed(8501);
let seal = leaves::leaf("vigil_seal", 101, #{ ink: VIGIL_INK, stains: 2, foxing: 120 });

leaves::jot(seal, "The Seal of the Sun", vec2(380, 60), 560, #{ size: 40.0, margin: 14 });
leaves::jot(seal, "Cut in the brass of the altar step: the square of the Sun, six by six, and across it the seal of the spirit we kept the vigil against. Someone has scraped most of the numbers away.",
	vec2(130, 140), 940, #{ size: 28.0 });
let sigil = vigil.canvases("sigil")[0];
leaves::place(seal, vigil_centred(sigil, 300), 12);

leaves::jot(seal, "Every row, every column and both long diagonals of the Sun's square make one sum, and the square holds every number from one to six times six. Where a line wants only one number, it can be had. Follow the seal from its ring to its bar; each corner is a letter, one for A.",
	vec2(140, 950), 920, #{ size: 26.0, ink: VIGIL_RED, turn: -0.01 });

journal_entry.add(leaves::bind(seal, "The spirit of the Sun is not the Sun. It wants the Sun's place, and its seal is cut where the light falls at noon, so the light will read it aloud. ", #{ size: 22.0 }));

// ---- the sheet ----

seed(8502);
let sheet = leaves::leaf("vigil_sheet", 102, #{ ink: VIGIL_INK, stains: 1, foxing: 100 });

leaves::jot(sheet, "The Winding Sheet", vec2(340, 60), 640, #{ size: 40.0, margin: 14 });
leaves::jot(sheet, "The sisters knot a winding sheet by a rule: each knot is tied or left plain by the three above it, the one straight over it and its two neighbours, the ends of a row counting as neighbours. The first rows of the sheet:",
	vec2(130, 140), 940, #{ size: 28.0 });
let shroud = vigil.canvases("shroud")[0];
leaves::place(sheet, vigil_centred(shroud, 340), 12);

let woven = vigil.get("sheet.weave").value().split(" ").len();
leaves::jot(sheet, "And the last rows, which were not knotted by the rule:", vec2(130, 380 + woven * 52), 940, #{ size: 28.0 });
let knots = illustration("knot_rows", #{ gap: 52.0, row_gap: 52.0, number_size: 22.0, first: woven + 1 })
	.run(#{ rows: vigil.get("sheet.knots").value() })[0];
leaves::place(sheet, vigil_centred(knots, 470 + woven * 52), 12);

leaves::jot(sheet, "Find what the rule does with each three, from the rows that keep it. Knot on by the rule beneath the last of them, and lay the last rows over: where they disagree, one; where they agree, nought. Five to a letter, the first worth sixteen.",
	vec2(140, 1150), 920, #{ size: 26.0, ink: VIGIL_RED, turn: 0.012 });

journal_entry.add(leaves::bind(sheet, "A sheet knotted all by the rule is a sheet for the dead. The last rows were knotted by a living hand, and say so. ", #{ size: 22.0 }));

// ---- the candles ----

seed(8503);
let candles = leaves::leaf("vigil_candles", 103, #{ ink: VIGIL_INK, stains: 2, foxing: 110 });

leaves::jot(candles, "The Candles of the Vigil", vec2(330, 60), 640, #{ size: 40.0, margin: 14 });
leaves::jot(candles, "Nine candles to a vigil, all dark at its start. Touching a candle lights it if dark and puts it out if lit, and does the same to those beside, above and below it. So each vigil ended:",
	vec2(130, 140), 940, #{ size: 28.0 });
let vigils = vigil.get("candles.vigils").value().split(" ");
for (v, k) in vigils {
	let drawn = illustration("vigil_candles", #{ gap: 72.0, height: 44.0, number_size: 16.0 }).run(#{ vigil: v })[0];
	let b = drawn.bounds();
	let x = 160 + (k % 2) * 480;
	let y = 320 + (k / 2) * 400;
	leaves::place(candles, drawn.translate_by(vec2(x - b.min.x, y - b.min.y)), 12);
	leaves::jot(candles, `The ${["first", "second", "third", "fourth", "fifth", "sixth"][k]} vigil`, vec2(x, y - 60), 300, #{ size: 26.0 });
}

leaves::jot(candles, "Only the first five candles of each were ever touched, each once or not at all. Work out which, and the five are a letter: touched is one, the first worth sixteen.",
	vec2(140, 1130), 920, #{ size: 26.0, ink: VIGIL_RED, turn: -0.012 });

journal_entry.add(leaves::bind(candles, "The candles burned down in the night in the order they were lit, but the sexton found them as they were left, and he could count. ", #{ size: 22.0 }));
