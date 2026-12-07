// The Warden's Concord: two leaves of the warden's book of the Reliquary
// of Saint Orm, whose vault opens only to its six seals pressed in the
// right order. The book keeps the order in two halves, so no one leaf
// gives it away (chains/warden).
//
// The first leaf is the Concord, a table of what any two seals make
// together, with cells lost to damp, and the first half of the order as
// pairs of seals. A reader learns only that the Concord is a group's: one
// seal changes nothing, each has one that undoes it, no seal comes twice
// in a row or column, and combining is associative. They fill the lost
// cells, then read each pair's row at its column.
//
// The second leaf is the great seal: the six round its rim, and the
// second half as turnings of it, a quarter-turn of the rim or a flip
// across the pointer, the seal left under the pointer after each word
// the next of the order.

import "lib/inks" as inks;
import "lib/leaves" as leaves;

const WARDEN_INK = "#1d1916";
const WARDEN_RED = inks::blood();
// The vault's order, A being salt and on in the book's order of seals:
// iron, thorn, salt, ash (BEAD), then bell, salt, wax, thorn (FACE).
const WARDEN_FIRST = "BEAD";
const WARDEN_SECOND = "FACE";

let warden = chain("warden").run(#{
	"concord.plain_text": symbols(6, WARDEN_FIRST),
	"great_seal.plain_text": symbols(6, WARDEN_SECOND),
});
let seals = symbol_set("warden_seals");

// ---- the Concord ----

seed(8201);
let concord = leaves::leaf("warden_concord", 82, #{ ink: WARDEN_INK, stains: 2, foxing: 120 });

leaves::jot(concord, "The Concord of the Seals", vec2(300, 60), 700, #{ size: 44.0, margin: 14 });
let legend = illustration("symbol_legend", #{ size: 52.0, cell: 150.0, gap: 6.0, name_size: 24.0, per_row: 6, glyph_ink: WARDEN_INK, name_ink: WARDEN_INK })
	.run(#{ symbol_set: seals })[0];
leaves::place(concord, legend.translate_by(vec2(140, 140)), 12);

leaves::jot(concord, "What any two seals make, pressed one upon the other: the first down the side, the second along the top.", vec2(110, 330), 980, #{ size: 28.0 });
let table = warden.canvases("table")[0];
let tb = table.bounds();
leaves::place(concord, table.translate_by(vec2(600 - (tb.min.x + tb.max.x) / 2.0, 430 - tb.min.y)), 14);

leaves::jot(concord, "The first of the order, each pair to be pressed as one:", vec2(110, 1060), 980, #{ size: 30.0 });
let pairs = warden.canvases("pairs")[0];
let pb = pairs.bounds();
leaves::place(concord, pairs.translate_by(vec2(600 - (pb.min.x + pb.max.x) / 2.0, 1150 - pb.min.y)), 14);

leaves::jot(concord, "One seal does nothing to any other. Every seal has one that undoes it. None comes twice in a row or a column. And three pressed in order are the same however you pair them. That is enough to restore what the damp took.",
	vec2(130, 1290), 940, #{ size: 26.0, ink: WARDEN_RED, turn: -0.012 });

journal_entry.add(leaves::bind(concord, "Salt keeps, iron refuses, wax takes the mark, ash remembers the fire, thorn guards, bell calls the dead home. Six seals for one door, and the door knows their order though the warden may forget it. ", #{ size: 22.0 }));

// ---- the great seal ----

seed(8202);
let great = leaves::leaf("warden_seal", 83, #{ ink: WARDEN_INK, stains: 1, foxing: 80 });

leaves::jot(great, "The Great Seal, as it hangs at the vault", vec2(200, 60), 900, #{ size: 38.0, margin: 14 });
let rim = warden.canvases("rim")[0];
let rb = rim.bounds();
leaves::place(great, rim.translate_by(vec2(600 - (rb.min.x + rb.max.x) / 2.0, 150 - rb.min.y)), 14);

leaves::jot(great, "The curled mark turns the rim one place sunwise; the barred mark turns it over, the pointer keeping its place. After each word, the seal beneath the pointer is the next of the order.",
	vec2(130, 1240), 940, #{ size: 26.0, ink: WARDEN_RED, turn: 0.01 });

journal_entry.add(leaves::bind(great, "Turn it as the book says and no other way. The rim remembers every hand on it. Six turnings bring it home, and two flips; the saint was a patient man and his seal is patient too. ", #{ size: 22.0 }));
