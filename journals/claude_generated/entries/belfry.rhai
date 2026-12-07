// The Belfry of Saint Vale: three leaves of the ringers' book, each
// keeping an order the tower's keeper wanted kept from the bishop
// (chains/belfry).
//
// The peal: the method the band rings, its first rows written out, and
// the row numbers at which the keeper's bells lead; rows run long, but
// the ringing comes round to rounds and repeats (change_ringing).
//
// The cloister: thirteen monks round the cloister garth, a letter on each
// stone, and the two the counting took first; every so many fall, and
// the letters in the order they fell are the message (counting_out).
//
// The ropes: how the ropes are rehung each night, one rule, and what the
// keeper found after however many nights; the order rung, rehung, below
// (cycle_law).

import "lib/inks" as inks;
import "lib/leaves" as leaves;

const BELFRY_INK = "#1b1714";
const BELFRY_RED = inks::blood();
// The peal: Azrael, Gabriel, Uriel, Sariel (FADE: the passing bell). The
// cloister: NONE MAY RING. The ropes: Michael, Sariel, Gabriel, Uriel,
// Sariel, Uriel (BEADED).
const BELFRY_PEAL = "FADE";
const BELFRY_CLOISTER = "NONE MAY RING";
const BELFRY_ROPES = "BEADED";

let belfry = chain("belfry").run(#{
	"peal.plain_text": symbols(6, BELFRY_PEAL),
	"cloister.plain_text": symbols(27, BELFRY_CLOISTER),
	"ropes.plain_text": symbols(6, BELFRY_ROPES),
});
let bells = symbol_set("belfry_bells");

// Something centred across the leaf, its top at y.
fn belfry_centred(canvas, y) {
	let b = canvas.bounds();
	canvas.translate_by(vec2(600 - (b.min.x + b.max.x) / 2.0, y - b.min.y))
}

// ---- the peal ----

seed(8301);
let peal = leaves::leaf("belfry_peal", 84, #{ ink: BELFRY_INK, stains: 2, foxing: 110 });

leaves::jot(peal, "The Bells, as they hang in rounds", vec2(260, 60), 820, #{ size: 38.0, margin: 14 });
let legend = illustration("symbol_legend", #{ size: 52.0, cell: 150.0, gap: 6.0, name_size: 24.0, per_row: 6, glyph_ink: BELFRY_INK, name_ink: BELFRY_INK })
	.run(#{ symbol_set: bells })[0];
leaves::place(peal, belfry_centred(legend, 140), 12);

leaves::jot(peal, `The method, as the band rings it: ${belfry.get("peal.method").value()}`, vec2(130, 340), 940, #{ size: 32.0 });
let table = belfry.canvases("table")[0];
leaves::place(peal, belfry_centred(table, 420), 14);

let rows_named = belfry.get("peal.rows").value().split(" ");
let leads = `For the passing bell, the bell that leads at row ${rows_named[0]}`;
for k in 1..rows_named.len() { leads += `, then at row ${rows_named[k]}`; }
leaves::jot(peal, `${leads}.`, vec2(130, 820), 940, #{ size: 32.0 });

leaves::jot(peal, "Each figure the places that stand; the rest change with their neighbours, x where none stand. Ring it out from rounds and it comes home again, and then it is the same ringing over. A row past the coming home is a row before it.",
	vec2(140, 1020), 920, #{ size: 26.0, ink: BELFRY_RED, turn: -0.01 });

journal_entry.add(leaves::bind(peal, "Gabriel first and Azrael last, and between them the four that keep the hours. The band rings what is written and asks nothing, which is why the keeper writes it so. ", #{ size: 22.0 }));

// ---- the cloister ----

seed(8302);
let cloister = leaves::leaf("belfry_cloister", 85, #{ ink: BELFRY_INK, stains: 1, foxing: 90 });

leaves::jot(cloister, "The Brothers round the Garth", vec2(320, 60), 700, #{ size: 40.0, margin: 14 });
let monks = belfry.canvases("monks")[0];
leaves::place(cloister, belfry_centred(monks, 150), 14);

let falls = belfry.get("cloister.falls").value().split(" ");
let fell = `The count took brother ${falls[0]} first`;
for k in 1..falls.len() { fell += `, then brother ${falls[k]}`; }
leaves::jot(cloister, `${fell}.`, vec2(130, 920), 940, #{ size: 32.0 });

leaves::jot(cloister, "They count round from the first, sunwise, and every so many is out; the ring closes and the count goes on from the next. The first to go tells the count, near enough; the second settles it. Read the stones in the order the brothers went.",
	vec2(140, 1060), 920, #{ size: 26.0, ink: BELFRY_RED, turn: 0.012 });

journal_entry.add(leaves::bind(cloister, "Thirteen at table and thirteen round the garth, and one by one they go in to vespers until the last stands alone with the bell rope. ", #{ size: 22.0 }));

// ---- the ropes ----

seed(8303);
let ropes = leaves::leaf("belfry_ropes", 86, #{ ink: BELFRY_INK, stains: 2, foxing: 100 });

leaves::jot(ropes, "How the Ropes are rehung each night", vec2(250, 60), 800, #{ size: 40.0, margin: 14 });
let hanging = belfry.canvases("hanging")[0];
leaves::place(ropes, belfry_centred(hanging, 140), 14);

leaves::jot(ropes, "Each rope goes where its arrow points, every night the same. After many nights, I found:", vec2(130, 690), 940, #{ size: 30.0 });
let nights = belfry.canvases("nights")[0];
leaves::place(ropes, nights.translate_by(vec2(170, 790)), 14);

leaves::jot(ropes, "The order, rung that night:", vec2(130, 960), 940, #{ size: 30.0 });
let rung = belfry.canvases("rung")[0];
leaves::place(ropes, belfry_centred(rung, 1040), 14);

leaves::jot(ropes, "The ropes go round in rings, a ring of three and a ring of two. A rope on the ring of three is home every third night, on the ring of two every second: what each one moved tells the nights, round its ring. Put the two together.",
	vec2(140, 1200), 920, #{ size: 26.0, ink: BELFRY_RED, turn: -0.012 });

journal_entry.add(leaves::bind(ropes, "No one rehangs the ropes, and yet they are rehung. The keeper says the tower does it, turning in its sleep. ", #{ size: 22.0 }));
