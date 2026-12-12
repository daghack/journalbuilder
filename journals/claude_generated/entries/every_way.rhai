// Every Way: a labyrinth, built of everything we made.
//
// The book is one labyrinth. Each leaf is a maze whose text runs along
// its walls: kept on the wall, the reader's left hand goes down every
// blind way and comes out at the far gate, reading as it goes; the walls
// it touches carry the builder's voice, and the other side of every wall
// one of the books made before this one, read on the way back out. The
// leaves are walked out of order, as the circuits of the old seven-circuit
// labyrinths are, so the reader is sent back and forth through the book:
// in at the third, then the second, the first, the fourth, the seventh,
// the sixth, the fifth, and the middle; and out the same way back. At the
// end of each blind way is a letter: those on the way in, in the order
// they're come to, say THANK YOU FOR EVERY WAY WE WENT; those on the way
// out, AND FOR EVERY WAY WE DID NOT GO.
//
// Ink is the builder's; sepia the old books; red the way in and its
// letters, gilt the way out and its. Each leaf's maze is carved from a
// seed found to give it just as many blind ways on each hand as it has
// letters, and walls enough for its words.

import "lib/inks" as inks;
import "lib/chance" as chance;
import "lib/leaves" as leaves;
import "lib/labyrinth" as maze;
import "lib/every_way" as way;

const CARVE = #{ branch: 0.0, straight: 0.35 };

// ==== the gate ====

seed(5001);

const GATE_SAYS = "Keep your left hand on the wall. Go in at the third leaf; the gates will tell you where to go from each. At the end of every blind way is a letter, red on the way in and gilt on the way out. Write them down here, in the order you come to them.";

let leaf = leaves::leaf("gate", 5002, #{ burn: 0.0, foxing: 110 });
let pc = new_canvas();
pc.add(leaves::centred("EVERY WAY", vec2(600, 210), leaves::title_hand(112.0, way::ink())));
pc.add(leaves::centred("a labyrinth, built of everything we made", vec2(600, 300), way::builder_hand(28.0, way::red())));
// the seven circuits, and which leaf is which
let em_c = vec2(600, 712);
let em = way::seven_circuits(em_c, 82.0, 30.5, 0.36);
let band = em.way.copy().offset(10.5, #{ caps: "flat" });
let ground = new_circle(em_c, em.outer + 6.0);
let stone = new_canvas().keep_bare(band);
stone.add(ground.copy().hatch(2.6, #{ angle: 0.785 }), way::pen(way::ink(), 1.0));
pc.add(stone);
pc.add(ground, way::rough(way::ink(), 1.6));
pc.add(band, way::pen(way::ink(), 1.0));
let names = ["", "I", "II", "III", "IV", "V", "VI", "VII"];
for k in 1..8 {
	let t = -PI() / 2.0;
	pc.add(write_at(names[k], em_c + vec2(t.cos(), t.sin()) * em.radii[k], way::mark_hand(15.0, way::red())));
}
pc.add(new_circle(em_c, 10.0), way::pen(way::gilt(), 1.8));
pc.add(way::arrow(em.door - em.inward * 4.0, em.inward, true, 60.0, way::red()));
pc.add(leaves::centred("THE GATE", em.door - em.inward * 90.0, way::mark_hand(18.0, way::red())));
// what to do, and where to put the letters
pc.add(write_block(GATE_SAYS, vec2(150, 1160), 900, way::builder_hand(26.0, way::ink())).canvas);
let blanks = |words, y, ink| {
	let total = 0.0;
	for w in words { total += w * 30.0 + 26.0; }
	total -= 26.0;
	let x = 600.0 - total / 2.0;
	let out = new_canvas();
	for w in words {
		for i in 0..w {
			out.add(new_line(vec2(x + 3.0, y), vec2(x + 25.0, y)), way::pen(ink, 1.6));
			x += 30.0;
		}
		x += 26.0;
	}
	out
};
pc.add(leaves::centred("going in", vec2(600, 1352), way::builder_hand(20.0, way::red())));
pc.add(blanks.call([5, 3, 3, 5, 3, 2, 4], 1400.0, way::red()));
pc.add(leaves::centred("coming out", vec2(600, 1442), way::builder_hand(20.0, way::gilt())));
pc.add(blanks.call([3, 3, 5, 3, 2, 3, 3, 2], 1490.0, way::gilt()));
leaf.figures.add(pc);
journal_entry.add(leaves::bind(leaf, "", #{}));

// ==== i: the church ====

seed(5101);

// The first leaf, the outermost way: the walls are the ledger stones of a
// drowned church's floor, laid in a cross, and round the cross the sea of
// everything anyone ever wrote, in letters no one can read.
let g = way::church_ground();
let lab = way::labyrinth(maze::carve(g.m, 727, CARVE + #{ hug: 0.6 }), g.gin, g.gout, #{
	a_text: way::builder_words("i"), b_text: way::one_line(content("psalter")), a_letters: "FOR", b_letters: "DID",
	h: 18.0, d: 32.0, thick: 18.0,
});
if lab.a.copies > 1 { warn(`i: the builder's words don't fit (${lab.a.copies} copies)`); }
let leaf = leaves::leaf("i", 5102, #{ burn: 0.0, foxing: 80 });
leaves::clear(leaf, way::ground_shape(lab.m), 30);
leaf.figures.add(way::slabs(lab.m, lab.walls, 18.0));
leaf.figures.add(lab.writing);
leaves::place(leaf, way::gates(lab.m, g.gin, g.gout, ["IN FROM LEAF II", "BACK TO LEAF II", "ON TO LEAF IV", "BACK FROM LEAF IV"], #{ at: 92.0, size: 15.0 }), 12);
leaves::place(leaf, way::leaf_heading(1200.0, "I. THE CHURCH", "the first leaf, the outermost way", 120.0), 14);
let sea = "";
for name in ["psalter", "nights", "mere", "account", "hymn", "song", "thirteen", "watch", "black_halls"] { sea += content(name) + " "; }
journal_entry.add(leaves::bind(leaf, sea, #{ size: 13.0, hand: leaves::wall_hand(13.0, "#a89272"), density: 0.6 }));

// ==== ii: the black door ====

seed(5201);

// The second leaf: dry-stone walls on a heath at night, and at the far
// gate the black door from the dreamer's book, standing open.
let g = way::heath_ground();
let lab = way::labyrinth(maze::carve(g.m, 1538, CARVE + #{ hug: 0.97 }), g.gin, g.gout, #{
	a_text: way::builder_words("ii"), b_text: way::one_line(content("nights")), a_letters: "YOU", b_letters: "NOT",
	h: 19.0, d: 34.0, thick: 20.0,
});
if lab.a.copies > 1 { warn(`ii: the builder's words don't fit (${lab.a.copies} copies)`); }
let leaf = leaves::leaf("ii", 5202, #{ burn: 0.0, foxing: 70 });
let heath = way::ground_shape(lab.m);
leaf.figures.add(way::stars([60, 210, 1140, 1560], 170, 5203, heath.copy().offset(26.0), [[0, 0, 1200, 200], [0, 480, 140, 900], [1060, 700, 1200, 1150]]));
leaf.figures.add(way::drystone(lab.m, 20.0, 5204));
leaf.figures.add(lab.writing);
leaf.figures.add(way::black_door(lab.m, g.gout, 58.0, 1.62));
leaf.figures.add(way::gates(lab.m, g.gin, g.gout, ["IN FROM LEAF III", "BACK TO LEAF III", "ON TO LEAF I", "BACK FROM LEAF I"], #{ at: 92.0, size: 15.0 }));
leaf.figures.add(way::leaf_heading(1200.0, "II. THE BLACK DOOR", "the second leaf, from the third", 120.0));
journal_entry.add(leaves::bind(leaf, "", #{}));

// ==== iii: the mere ====

seed(5301);

// The third leaf, where the reader comes in from the gate: the walls are
// the black water of the mere, the ways between them the boards laid
// over it, and the other side of every wall is the mere-keeper's book.
const III_COLS = 11;
const III_ROWS = 14;
const III_CELL = 84.0;
const III_AT = vec2(138, 250);

let m = maze::carve(maze::grid(III_COLS, III_ROWS, III_CELL, III_AT, ()), 148, CARVE + #{ hug: 0.6 });
let gin = [0, 3];
let gout = [III_COLS * III_ROWS - 1, 1];
let lab = way::labyrinth(m, gin, gout, #{ a_text: way::builder_words("iii"), b_text: way::one_line(content("mere")), a_letters: "THANK", b_letters: "GO" });
if lab.a.copies > 1 { warn(`iii: the builder's words don't fit (${lab.a.copies} copies)`); }
let box = [III_AT.x, III_AT.y, III_AT.x + III_COLS * III_CELL, III_AT.y + III_ROWS * III_CELL];
let mere = way::mere_round(box, 44.0, 5304, #{
	pool: 0.6, depth: 118.0,
	bridges: [[vec2(box[0], box[1] + III_CELL / 2.0), vec2(-1, 0), III_CELL - 20.0], [vec2(box[2], box[3] - III_CELL / 2.0), vec2(1, 0), III_CELL - 20.0]],
});
let leaf = leaves::leaf("iii", 5303, #{ burn: 0.0, foxing: 90, stains: 2, stain_strength: [0.04, 0.03] });
let surface = new_canvas().keep_bare(mere.moon).keep_bare(mere.glints);
surface.add(way::water(lab.walls.copy().union(mere.water), 5302));
leaf.figures.add(surface);
leaf.figures.add(mere.dress);
leaf.figures.add(lab.writing);
leaf.figures.add(way::gates(lab.m, gin, gout, ["IN FROM THE GATE", "OUT TO THE GATE", "ON TO LEAF II", "BACK FROM LEAF II"], #{ at: 100.0 }));
leaf.figures.add(way::leaf_heading(1200.0, "III. THE MERE", "the third leaf, where you come in", 120.0));
journal_entry.add(leaves::bind(leaf, "", #{}));

// ==== iv: the drowned moon ====

seed(5401);

// The fourth leaf: rings about the moon, drowned, the leaf itself once
// drowned too; behind its walls the singers' account, their hymn and the
// undertide's song.
let g = way::moon_ground();
let lab = way::labyrinth(maze::carve(g.m, 225, CARVE + #{ hug: 0.5 }), g.gin, g.gout, #{
	a_text: way::builder_words("iv"), b_text: way::one_line(content("account") + " " + content("hymn") + " " + content("song")), a_letters: "EVERY", b_letters: "WE",
	h: 20.0, d: 35.0, thick: 20.0,
});
if lab.a.copies > 1 { warn(`iv: the builder's words don't fit (${lab.a.copies} copies)`); }
let leaf = leaves::leaf("iv", 5402, #{ burn: 0.0, foxing: 60 });
leaf.figures.add(way::engraved(lab.walls, 0.35, "#27303c"));
leaf.figures.add(way::drowned_moon(vec2(600, 900), 60.0, 5403));
leaf.figures.add(lab.writing);
leaf.figures.add(way::gates(lab.m, g.gin, g.gout, ["IN FROM LEAF I", "BACK TO LEAF I", "ON TO LEAF VII", "BACK FROM LEAF VII"], #{ at: 92.0, size: 15.0 }));
leaf.figures.add(way::leaf_heading(1200.0, "IV. THE DROWNED MOON", "the fourth leaf, from the first", 120.0));
let page = leaves::bind(leaf, "", #{});
page.add(new_water_damage(new_ellipse(vec2(330, 1330), 420.0, 330.0), #{ seed: 5404, rings: 3, ring_gap: 40.0, edge: 24.0, runs: 0.5, run_length: 60.0, lift: 0.3 }));
journal_entry.add(page);

// ==== v: the thirteen ====

seed(5501);

// The fifth leaf: rings of thirteen in beaten gold about the thirteen's
// table, a candle at each place.
let g = way::thirteen_ground();
let lab = way::labyrinth(maze::carve(g.m, 355, CARVE + #{ hug: 0.5 }), g.gin, g.gout, #{
	a_text: way::builder_words("v"), b_text: way::one_line(content("thirteen")), a_letters: "WENT", b_letters: "FOR",
	h: 19.0, d: 34.0, thick: 18.0,
});
if lab.a.copies > 1 { warn(`v: the builder's words don't fit (${lab.a.copies} copies)`); }
let leaf = leaves::leaf("v", 5502, #{ burn: 0.0, foxing: 70 });
leaf.figures.add(way::gilt_walls(lab.walls));
leaf.figures.add(way::table_of_thirteen(vec2(600, 930), 112.0));
leaf.figures.add(lab.writing);
leaf.figures.add(way::gates(lab.m, g.gin, g.gout, ["IN FROM LEAF VI", "BACK TO LEAF VI", "ON TO THE MIDDLE", "BACK FROM THE MIDDLE"], #{ at: 84.0, size: 15.0, reach: 56.0 }));
leaf.figures.add(way::leaf_heading(1200.0, "V. THE THIRTEEN", "the fifth leaf, from the sixth", 120.0));
journal_entry.add(leaves::bind(leaf, "", #{}));

// ==== vi: the night almanac ====

seed(5601);

// The sixth leaf: a grid set on its corner, engraved, in a sky whose
// stars wouldn't keep their places: three of them, red, wander round the
// pale one.
let g = way::almanac_ground();
let lab = way::labyrinth(maze::carve(g.m, 854, CARVE + #{ hug: 0.75 }), g.gin, g.gout, #{
	a_text: way::builder_words("vi"), b_text: way::one_line(content("watch")), a_letters: "WE", b_letters: "EVERY",
	h: 17.0, d: 31.0, thick: 18.0,
});
if lab.a.copies > 1 { warn(`vi: the builder's words don't fit (${lab.a.copies} copies)`); }
let leaf = leaves::leaf("vi", 5602, #{ burn: 0.0, foxing: 70 });
let diamond = way::ground_shape(lab.m);
leaf.figures.add(way::stars([40, 200, 1160, 1580], 190, 5603, diamond.copy().offset(24.0), [[0, 0, 1200, 190]]));
let pale = vec2(190, 1390);
leaf.figures.add(new_circle(pale, 11.0), way::pen(way::ink(), 1.2));
for k in 0..3 {
	let r = 34.0 + k * 26.0;
	let t = 0.6 + k * 2.1;
	leaf.figures.add(new_circle(pale, r), way::pen("#9a8a70", 0.7));
	leaf.figures.add(new_circle(pale + vec2(t.cos(), t.sin()) * r, 4.0), way::rough(way::red(), 1.6));
}
leaf.figures.add(way::engraved(lab.walls, -0.2, way::ink()));
leaf.figures.add(lab.writing);
leaf.figures.add(way::gates(lab.m, g.gin, g.gout, ["IN FROM LEAF VII", "BACK TO LEAF VII", "ON TO LEAF V", "BACK FROM LEAF V"], #{ at: 82.0, size: 15.0, reach: 56.0 }));
leaf.figures.add(way::leaf_heading(1200.0, "VI. THE NIGHT ALMANAC", "the sixth leaf, from the seventh", 120.0));
journal_entry.add(leaves::bind(leaf, "", #{}));

// ==== vii: the black halls ====

seed(5701);

// The seventh leaf, the nearest the middle: the black halls, two floors
// of them seen from above at a slant, the way going down a stair from the
// one to the other; behind their walls, the book found in them.
const VII_LIFT = 9.0;
let g = way::halls_ground();
let f0 = g.floors[0];
let f1 = g.floors[1];
let w0 = way::walked(maze::carve(f0.m, 6, CARVE + #{ hug: 0.8 }), f0.gin, f0.gout);
let w1 = way::walked(maze::carve(f1.m, 7, CARVE + #{ hug: 0.8 }), f1.gin, f1.gout);
let words = way::builder_words("vii");
let hand = way::builder_hand(17.0, way::ink());
let quiet = way::builder_hand(13.0, "#8a7a64");
let a0 = way::inscribe(w0.m, w0.going_in, 33.0, 17.0, words, hand, #{ fit: true });
let rest = words.sub_string(a0.text.len());
rest.trim();
let a1 = way::inscribe(w1.m, w1.going_in, 33.0, 17.0, rest, hand, #{ refrain: "hand on the wall, ", refrain_hand: quiet });
if a1.copies > 1 { warn(`vii: the builder's words don't fit (${a1.copies} copies)`); }
let book = way::one_line(content("black_halls"));
let old = way::old_hand(12.0, way::sepia());
let b1 = way::inscribe(w1.m, w1.coming_out, 27.0, 12.0, book, old, #{ fit: true });
let more = book.sub_string(b1.text.len());
more.trim();
let b0 = way::inscribe(w0.m, w0.coming_out, 27.0, 12.0, more, old, #{ fit: true });
let leaf = leaves::leaf("vii", 5702, #{ burn: 0.0, foxing: 60 });
for f in [[w0, a0, b0], [w1, a1, b1]] {
	leaf.figures.add(f[1].canvas);
	leaf.figures.add(f[2].canvas);
}
leaf.figures.add(way::blocks(maze::walls(w0.m, 20.0), VII_LIFT));
leaf.figures.add(way::blocks(maze::walls(w1.m, 20.0), VII_LIFT));
leaf.figures.add(way::stair(w0.m, f0.gout, w1.m, f1.gin, 7));
let lr = way::mark_hand(30.0, way::red());
let lg = way::mark_hand(26.0, way::gilt());
leaf.figures.add(way::blind_letters(w0.m, w0.going_in, "WAY", lr, way::red(), 34.0));
leaf.figures.add(way::blind_letters(w1.m, w1.coming_out, "WAY", lg, way::gilt(), 32.0));
if w0.going_in.dead.len() + w1.going_in.dead.len() != 3 || w1.coming_out.dead.len() + w0.coming_out.dead.len() != 3 { warn("vii: the blind ways don't match the letters"); }
leaf.figures.add(way::gate_marks(w0.m, f0.gin, true, "IN FROM LEAF IV", "BACK TO LEAF IV", #{ at: 84.0, size: 15.0, reach: 56.0 }));
leaf.figures.add(way::gate_marks(w1.m, f1.gout, false, "ON TO LEAF VI", "BACK FROM LEAF VI", #{ at: 84.0, size: 15.0, reach: 56.0 }));
leaf.figures.add(way::leaf_heading(1200.0, "VII. THE BLACK HALLS", "the seventh leaf, the nearest the middle", 110.0));
journal_entry.add(leaves::bind(leaf, "", #{}));

// ==== the middle ====

seed(5801);

// The middle, where the way turns round: black walls edged in gold about
// an empty place. Going in, the builder's last words; coming out, the
// first words of every book, and the reader's own.
const MIDDLE_OUT = "I came in at the gate and kept my hand on the wall, and it took me everywhere there was. Now I go back the way I came, the other hand on the other wall, and every wall says something else. The bells of Saint Ysolt I have rung eleven years. Since the equinox I have dreamt the same dream. The mere lies black below the hall, and it does not move. Come up, come up, my drowned bright love. Undertide, undertide, take me below. There were eight of us in the loft of the drowned church. They sit at one table, the thirteen. I have kept the watch for three years now. I found a book in the black halls and I read it as it told me to. I went down every way there was, and I am coming back up every one, and none of it was wasted.";
let g = way::middle_ground();
let lab = way::labyrinth(maze::carve(g.m, 280, CARVE + #{ hug: 0.7 }), g.gin, g.gout, #{
	a_text: way::builder_words("middle"), b_text: MIDDLE_OUT, a_letters: ".", b_letters: "AND",
	h: 18.0, d: 33.0, thick: 22.0, bh: 15.0, bd: 30.0, old_ink: way::gilt(), b_refrain: "none of it was wasted, ", b_refrain_ink: "#b89a58",
});
if lab.a.copies > 1 { warn(`middle: the builder's words don't fit (${lab.a.copies} copies)`); }
let leaf = leaves::leaf("middle", 5802, #{ burn: 0.0, foxing: 60 });
leaf.figures.add(way::black_walls(lab.walls));
leaf.figures.add(lab.writing);
let hub = vec2(600, 920);
leaf.figures.add(new_circle(hub, 92.0), way::pen(way::gilt(), 1.4));
leaf.figures.add(new_circle(hub, 3.0), way::rough(way::red(), 2.0));
let ring = [];
for j in 0..=120 { let t = -PI() + PI() * 2.0 * j / 120.0; ring.push(hub + vec2(t.cos(), t.sin()) * 70.0); }
leaf.figures.add(new_polyline(ring).fill_with_text("HERE THE WAY TURNS ROUND, HERE THE WAY TURNS ROUND, ", way::mark_hand(14.0, way::gilt()))[0]);
leaf.figures.add(way::gate_marks(lab.m, g.gin, true, "IN FROM LEAF V", "BACK TO LEAF V", #{ at: 80.0, size: 15.0, reach: 56.0 }));
leaf.figures.add(way::leaf_heading(1200.0, "THE MIDDLE", "from the fifth leaf", 120.0));
journal_entry.add(leaves::bind(leaf, "", #{}));
