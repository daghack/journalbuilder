// The Almanac of Saint Oda: four leaves of Brother Hesketh's almanac,
// the abbey's bursar, each keeping a word from the visitor
// (chains/almanac).
//
// The feasts: the abbey's long week, a day for each letter, one month's
// leaf with a day ringed, and the feasts to keep; each feast's weekday is
// a letter (calendar_reckoning).
//
// The cloth: the altar cloth, its numbers woven along a wrapping
// diagonal, a few still legible, and the cells the word lies in
// (residue_loom).
//
// The ledger: seven signs, two of them marked blessed or cursed, and a
// line of signs; each is a bit, five to a letter (two_classes).
//
// The tithe: a table of a number's powers counting round seven, one
// entry filled, and the tithe as numbers, each the power that gives it;
// below, the rents, which grow by the same each year, and a sum owed
// under each (index_table, sequence_key).

import "lib/inks" as inks;
import "lib/leaves" as leaves;

const ALMANAC_INK = "#1b1714";
const ALMANAC_RED = inks::blood();
const ALMANAC_FEASTS = "ALL SOULS";
const ALMANAC_CLOTH = "UNDER THE NAVE";
const ALMANAC_LEDGER = "GOLD";
const ALMANAC_TITHE = "ROOD";
const ALMANAC_RENTS = "THE CRYPT";

let almanac = chain("almanac").run(#{
	"feasts.plain_text": symbols(27, ALMANAC_FEASTS),
	"cloth.plain_text": symbols(27, ALMANAC_CLOTH),
	"ledger.plain_text": symbols(27, ALMANAC_LEDGER),
	"tithe.plain_text": symbols(27, ALMANAC_TITHE),
	"rents.plain_text": symbols(27, ALMANAC_RENTS),
});
let signs = symbol_set("seven_signs");

// Something centred across the leaf, its top at y.
fn almanac_centred(canvas, y) {
	let b = canvas.bounds();
	canvas.translate_by(vec2(600 - (b.min.x + b.max.x) / 2.0, y - b.min.y))
}

// Numbers as words in a list: "3, 1 and 4".
fn almanac_listed(numbers) {
	let said = "";
	for (x, k) in numbers {
		said += if k == 0 { `${x}` } else if k == numbers.len() - 1 { ` and ${x}` } else { `, ${x}` };
	}
	said
}

// Numbers written out plainly, on a line of their own.
fn almanac_figures(leaf, text, at) {
	leaves::jot(leaf, text, at, 940, #{ size: 30.0, hand: leaves::figures_hand(30.0, leaf.ink) });
}

// ---- the feasts ----

seed(8401);
let feasts = leaves::leaf("almanac_feasts", 91, #{ ink: ALMANAC_INK, stains: 2, foxing: 120 });

leaves::jot(feasts, "The Long Week", vec2(420, 60), 500, #{ size: 40.0, margin: 14 });
leaves::jot(feasts, "Our week has a day for every letter, and its first day none: that is the pause between words. Here is the leaf for the month the old abbot died, his day ringed.",
	vec2(130, 140), 940, #{ size: 28.0 });
let calendar = almanac.canvases("calendar")[0];
leaves::place(feasts, almanac_centred(calendar, 290), 12);

let lengths = almanac.get("feasts.months").value().split(" ");
leaves::jot(feasts, "The year has six months, of so many days, and every fourth year the last has a day more:",
	vec2(130, 620), 940, #{ size: 28.0 });
almanac_figures(feasts, almanac_listed(lengths), vec2(160, 700));
leaves::jot(feasts, "The feasts to keep, by day, month and year of the cycle:", vec2(130, 770), 940, #{ size: 28.0 });
let dates = almanac.get("feasts.dates").value().split(" ");
let kept = "";
for (d, k) in dates { kept += if k == 0 { d } else { `   ${d}` }; }
almanac_figures(feasts, kept, vec2(160, 850));

leaves::jot(feasts, "Count from the abbot's day to each feast, month by month and year by year, and keep only what is left over the week. The letter of the weekday is the feast's.",
	vec2(140, 980), 920, #{ size: 26.0, ink: ALMANAC_RED, turn: -0.01 });

journal_entry.add(leaves::bind(feasts, "The brothers keep the long week and the town keeps the short one, and so the abbey's Sundays wander through the town's like a slow bell. ", #{ size: 22.0 }));

// ---- the cloth ----

seed(8402);
let cloth = leaves::leaf("almanac_cloth", 92, #{ ink: ALMANAC_INK, stains: 1, foxing: 100 });

leaves::jot(cloth, "The Altar Cloth", vec2(400, 60), 500, #{ size: 40.0, margin: 14 });
leaves::jot(cloth, "The sisters wove the numbers in one by one, each a row lower and a thread further than the last, round the edges and back. Moth has taken all but what is shown.",
	vec2(130, 140), 940, #{ size: 28.0 });
let altar_cloth = almanac.canvases("altar_cloth")[0];
leaves::place(cloth, almanac_centred(altar_cloth, 290), 12);

let rows = almanac.get("cloth.rows").value();
let cols = almanac.get("cloth.cols").value();
leaves::jot(cloth, "Where the word lies, by row and thread:", vec2(130, 700), 940, #{ size: 28.0 });
let cells = "";
for k in 0..rows.len() { cells += if k == 0 { `${rows[k]}-${cols[k]}` } else { `   ${rows[k]}-${cols[k]}` }; }
almanac_figures(cloth, cells, vec2(160, 780));

leaves::jot(cloth, "Four rows and seven threads, and nothing in common between them, so the weaving fills every cell before it comes back. Walk on from the number that is left, and read each letter's cell: A is one.",
	vec2(140, 960), 920, #{ size: 26.0, ink: ALMANAC_RED, turn: 0.012 });

journal_entry.add(leaves::bind(cloth, "Twenty-eight cells for twenty-seven letters and one for the silence, and the cloth has lain on the altar since before the nave was raised. ", #{ size: 22.0 }));

// ---- the ledger ----

seed(8403);
let ledger = leaves::leaf("almanac_ledger", 93, #{ ink: ALMANAC_INK, stains: 2, foxing: 110 });

leaves::jot(ledger, "The Bursar's Ledger", vec2(380, 60), 560, #{ size: 40.0, margin: 14 });
let legend = illustration("symbol_legend", #{ size: 48.0, cell: 140.0, gap: 6.0, name_size: 22.0, per_row: 7, numbers: true, glyph_ink: ALMANAC_INK, name_ink: ALMANAC_INK })
	.run(#{ symbol_set: signs })[0];
leaves::place(ledger, almanac_centred(legend, 150), 12);

leaves::jot(ledger, "Of the seven, some are blessed and the rest cursed, by a rule of numbers the bursar kept to himself. He let slip only this:", vec2(130, 380), 940, #{ size: 28.0 });
let labels = almanac.canvases("labels")[0];
leaves::place(ledger, labels.translate_by(vec2(170, 500)), 12);

leaves::jot(ledger, "And under the last account, this line:", vec2(130, 680), 940, #{ size: 28.0 });
let cover = almanac.canvases("cover")[0];
leaves::place(ledger, almanac_centred(cover, 760), 12);

leaves::jot(ledger, "The blessed are the squares, or the rest; or what shares nothing with seven, or the rest. Only one rule fits what he let slip. A blessed sign is one, a cursed one nought, five to a letter, the first worth sixteen.",
	vec2(140, 1020), 920, #{ size: 26.0, ink: ALMANAC_RED, turn: -0.012 });

journal_entry.add(leaves::bind(ledger, "The bursar counts the abbey's silver twice a year and the abbey's sins once, and keeps both in the one book. ", #{ size: 22.0 }));

// ---- the tithe ----

seed(8404);
let tithe = leaves::leaf("almanac_tithe", 94, #{ ink: ALMANAC_INK, stains: 2, foxing: 130 });

leaves::jot(tithe, "The Tithe Roll", vec2(420, 60), 500, #{ size: 40.0, margin: 14 });
leaves::jot(tithe, "A number, multiplied by itself over and over, counting round seven, reaches every number from one to six before it comes home. The roll keeps its table, mostly rubbed away:",
	vec2(130, 140), 940, #{ size: 28.0 });
let powers = almanac.canvases("powers")[0];
leaves::place(tithe, almanac_centred(powers, 300), 12);
let owed = almanac.get("tithe.cipher_text").value();
leaves::jot(tithe, "The tithe, as the roll gives it. Read each as the power that gives it, two to a letter, the first worth six:",
	vec2(130, 460), 940, #{ size: 28.0 });
almanac_figures(tithe, almanac_listed(owed), vec2(160, 560));

leaves::jot(tithe, "The Rents", vec2(470, 680), 400, #{ size: 34.0, margin: 12 });
let opening = almanac.get("rents.opening").value();
let rents = almanac.get("rents.cipher_text").value();
leaves::jot(tithe, "The rent of the mill in its first years, grown by the same each year since, counted round twenty-seven as the abbey counts:",
	vec2(130, 750), 940, #{ size: 28.0 });
almanac_figures(tithe, almanac_listed(opening), vec2(160, 850));
leaves::jot(tithe, "Against the years after, the bursar wrote these sums:", vec2(130, 910), 940, #{ size: 28.0 });
almanac_figures(tithe, almanac_listed(rents), vec2(160, 980));

leaves::jot(tithe, "Carry the rents on, a year for each sum, and take each year's rent from its sum, counting round twenty-seven. What is left is a letter, A being one, nought the pause.",
	vec2(140, 1100), 920, #{ size: 26.0, ink: ALMANAC_RED, turn: 0.01 });

journal_entry.add(leaves::bind(tithe, "What the abbey takes it writes as powers and what it pays as sums, and the visitor, who can count, sees only numbers. ", #{ size: 22.0 }));
