// The Night Almanac: a sample of the puzzle kit as finished pages, each a
// plate or two, a wall of the watcher's own account in an old hand
// wrapped round them, his notes in a quick cursive, and what age has done
// to the paper (lib/night_almanac). The account and the notes are
// placeholders (content/watch, content/thirteen): put your own in their
// place.
//
// Once a journal of 5 entries (almanac, wheel, index, web, circular_maze),
// now one: a section for each, each starting from its own seed, its
// constants carrying its name (WHEEL_INK).

import "lib/inks" as inks;
import "lib/plates" as plates;
import "lib/shapes" as shapes;
import "lib/leaves" as leaves;
import "lib/engraving" as engraving;
import "lib/night_almanac" as book;

// ==== sightings ====

// The sightings: two sightings of three wandering stars, a year apart
// (star_alignment, star_sightings): the night they'll stand in one line
// is the secret.

const SIGHTINGS_INK = inks::black();
const SIGHTINGS_BLOOD = inks::blood();

seed(1313);

// ---- sightings: where the three stood, two years running ----

let seen = new_lock("watch").add("stars", "star_alignment", #{ sightings: 2 })
	.run(#{ alignment: symbols(13, "JE") }).get("sightings");
// Every mark on the plates can be changed in the visual editor: the
// editor names them FIRST.PLATE.SLOT_N and LAST.PLATE.SLOT_N, and what it
// saves is in edits/night_almanac.json (here, the last plate's first corner).
let first = illustration("star_sightings", #{ size: 430.0, seed: 4, splatter: 0, editor: "first" }).run(#{ sightings: seen })[0];
let last = illustration("star_sightings", #{ size: 800.0, seed: 4, splatter: 0, editor: "last" }).run(#{ sightings: seen })[1];

let leaf = book::leaf("sightings", 13, #{ fold: "across", foxing: 150 });

// The account's wall, and what stands in it: nothing leaves a gutter too
// narrow to write in.
const SIGHTINGS_LEFT = 50.0;
const SIGHTINGS_RIGHT = 1150.0;
const SIGHTINGS_TOP = 55.0;
const SIGHTINGS_BOTTOM = 1545.0;
let first_at = vec2(64, 70);
let last_at = vec2(SIGHTINGS_RIGHT - 813, 566);
leaves::place(leaf, first.translate_by(first_at), 11);
leaves::place(leaf, last.translate_by(last_at), 13);
book::jot(leaf, "The near one: five houses. It gains three every year.", vec2(524, SIGHTINGS_TOP + 8), SIGHTINGS_RIGHT - 540, #{ size: 36, turn: 0.02, margin: 0 });
book::jot(leaf, "The weeper gains five. The middle one loses one.", vec2(SIGHTINGS_LEFT + 6, 556), 250, #{ size: 31, turn: -0.03, margin: 0 });
book::jot(leaf, "One line. All three. Count again.", vec2(SIGHTINGS_LEFT + 6, 1400), 390, #{ size: 38, ink: SIGHTINGS_BLOOD, turn: 0.02, margin: 0 });

// Pencil lines from plate to plate: the same sky, a year on.
let ruled = new_path();
ruled.append(new_line(first_at + vec2(215, 430), last_at + vec2(120, 0)));
ruled.append(new_line(first_at + vec2(430, 215), last_at + vec2(400, 0)));
ruled.append(new_line(first_at + vec2(430, 430), last_at + vec2(260, 0)));
leaf.under.add(ruled, inks::pencil(SIGHTINGS_INK, 1.4));

// How each one creeps: its houses in a ring, and the step it takes in a
// year (thirteen months round an orbit of five is three houses on) drawn
// from house to house till it's back where it began.
for (period, k) in seen.value().periods {
	let at = vec2(600 + k * 210, 1452);
	let step = 13 % period;
	leaf.figures.add(new_circle(at, 56), inks::contour(SIGHTINGS_INK, 1.4));
	leaf.figures.add(plates::ticks(at, period, 56, 66, 0, 0.0), inks::contour(SIGHTINGS_INK, 1.6));
	leaf.figures.add(new_polygon(at, 54, period, #{ step: max(step, 1) }), inks::detail(SIGHTINGS_BLOOD, 1.3));
	let star = art::star(at, 9.0, #{ kind: ["lashed", "spiral", "weeping", "needle", "banded"][k % 5], reach: 1.7, seed: 4 + 7 * k + 1, tears: 0 });
	leaf.figures.add(inks::star(star, SIGHTINGS_INK, SIGHTINGS_BLOOD, 9.0));
	leaf.figures.add(write_line(`${step} of ${period}`, at + vec2(-36, 92), book::note_hand(26.0, SIGHTINGS_BLOOD)));
}
// The wheels' strip, under the last plate.
leaves::clear(leaf, new_rectangle(vec2((465 + SIGHTINGS_RIGHT) / 2.0, (1385 + SIGHTINGS_BOTTOM) / 2.0), SIGHTINGS_RIGHT - 465, SIGHTINGS_BOTTOM - 1385), 0);

journal_entry.add(book::bind(leaf, content("watch"), #{
	area: new_rectangle(vec2((SIGHTINGS_LEFT + SIGHTINGS_RIGHT) / 2.0, (SIGHTINGS_TOP + SIGHTINGS_BOTTOM) / 2.0), SIGHTINGS_RIGHT - SIGHTINGS_LEFT, SIGHTINGS_BOTTOM - SIGHTINGS_TOP),
	hand: book::old_hand(25.0),
}));

// ==== wheel ====

// The wheel of the thirteen months (month_wheel): the frontispiece. Twelve
// moons round a star: read in order from the star, two to a letter, they
// spell a word. Under it, the moons in their order as he kept them, his
// note on how to read the wheel, and his account walled round them.

const WHEEL_INK = inks::black();
const WHEEL_BLOOD = inks::blood();
const WHEEL_SEPIA = book::sepia();

seed(1414);

// The word, as moons: each letter two digits of eight phases.
let phases = new_lock("wheel").add("w", "symbols_to_digits", #{ input_base: 27, output_base: 8, width: 2 })
	.run(#{ symbols: symbols(27, "BEHIND") }).get("digits").value();

let leaf = book::leaf("wheel", 14);

// The wheel, and the frame's rules run on past its corners where he ruled
// them.
let at = vec2(80, 22);
let size = 1040.0;
leaves::place(leaf, illustration("month_wheel", #{ size: size, editor: "wheel" }).run(#{ marks: phases })[0].translate_by(at), 6);
let ruled = new_path().append([at.y + size * 0.012, at.y + size - size * 0.012].map(|y| new_line(vec2(30, y), vec2(leaf.size.x - 30, y))));
for x in [at.x + size * 0.012, at.x + size - size * 0.012] { ruled.append(new_line(vec2(x, 8), vec2(x, at.y + size + 70))); }
leaf.under.add(ruled, inks::pencil(WHEEL_SEPIA, 0.9));
leaf.avoid.add(ruled, #{ margin: 3 });

// The moons in their order, new to waning: the key, dark to bright and
// dark again, ruled under.
let moons = symbol_set("black_moons");
let key = new_canvas();
for d in 0..8 {
	key.add(write_at(moons.text([d]), vec2(150 + d * 56, 1190), #{ type: #{ glyph_scale: 42.0 } }));
}
key.add(plates::double_rule(vec2(118, 1228), vec2(586, 1228), 8.0, WHEEL_INK, 1.4));
leaves::place(leaf, key, 10);

// His notes on it.
book::jot(leaf, "Old to old. The star first. Two to a letter.", vec2(660, 1150), 440, #{ size: 40, ink: WHEEL_BLOOD, turn: -0.02, margin: 6 });
book::jot(leaf, "I have drawn the year as they turn it: twelve moons and the star, and in the middle the one that does not turn.", vec2(118, 1270), 520, #{ turn: 0.01, margin: 6 });

// The account, under the wheel.
let top = 1078.0;
let bottom = leaf.size.y - 40;
journal_entry.add(book::bind(leaf, content("watch"), #{ area: new_rectangle(vec2(leaf.size.x / 2.0, (top + bottom) / 2.0), leaf.size.x - 80, bottom - top) }));

// ==== index ====

// The index of the thirteen (steiner_sieve, triads): the watcher's copy
// of every three of the thirteen he saw rise together, each a seal of three
// medallions with a letter and a number, walled in his account. Every two
// points are bound together in one true seal and only one; the rest are
// lies. Gather the true seals and read their letters by number.

const INDEX_INK = inks::black();
const INDEX_BLOOD = inks::blood();
const INDEX_SEPIA = book::sepia();

seed(1515);

// The secret, a letter to each of the system's 26 triples.
let heap = new_lock("index").add("s", "steiner_sieve", #{ seed: 5, decoys: 10 })
	.run(#{ plain_text: symbols(27, "COUNT THE HOUSES AGAIN NOW") }).get("cards").value();

let leaf = book::leaf("index", 15, #{ foxing: 170 });

// ---- the table of the thirteen ----
// A banded disc: its rules, the days, the rule written round, the thirteen
// in their medallions, the thirteen-pointed star three ways, and what
// watches at the heart.
let centre = vec2(330, 335);
leaf.under.add(plates::construction(centre, 300, 292, INDEX_SEPIA));
let table = illustration("banded_disc", #{ size: 540.0, seed: 17, editor: "table" })
	.run(#{ inscription: "every two of them once never none never twice", text_style: book::loud_hand(22, INDEX_INK) })[0];
leaves::place(leaf, table.translate_by(centre - vec2(270, 270)), 4);

// ---- the ribbon ----
let band = leaves::ribbon([vec2(640, 30), vec2(668, 210), vec2(645, 430), vec2(560, 610), vec2(380, 690), vec2(180, 680), vec2(30, 700)], 46.0,
	"the true ones keep the rule and the liars break it", book::loud_hand(28, INDEX_INK), INDEX_INK);
leaf.figures.add(band.canvas);
leaves::clear(leaf, band.hole, 4);

// ---- his note ----
book::jot(leaf, "Twenty-six of them are true. The rest are liars, and they lie in the way I can't yet see. Only one seal binds any two. Read the true ones by their numbers, the least first.",
	vec2(720, 70), 420, #{ size: 27, turn: 0.02, margin: 6 });

// ---- one seal, worked out ----
// A triple on the ring of thirteen, as he worked it: the ring, its places,
// the three joined, and the lines he ruled to find them.
let worked = vec2(940, 500);
leaf.under.add(plates::construction(worked, 150, 0.0, INDEX_SEPIA));
leaf.figures.add(plates::double_ring(worked, 104, 6, INDEX_INK, 1.6));
leaf.figures.add(plates::ticks(worked, 13, 98, 112, 0, 0.0), inks::detail(INDEX_INK, 1.0));
let corners = plates::around(worked, 98, 13);
let three = [0, 3, 9];
let tri = new_path().move_to(corners[three[0]]);
for p in [three[1], three[2], three[0]] { tri.line_to(corners[p]); }
leaf.figures.add(tri, inks::detail(INDEX_BLOOD, 1.4));
let points = symbol_set("priests");
let places = plates::around(worked, 134, 13);
let spokes = plates::around(worked, 96, 13);
for k in 0..13 {
	leaf.figures.add(write_at(points.text([k]), places[k], #{ type: #{ glyph_scale: 28.0 } }));
	leaf.under.add(new_line(worked, spokes[k]), inks::pencil(INDEX_SEPIA, 0.6));
}
leaves::clear(leaf, new_circle(worked, 146), 2);
book::jot(leaf, "0, 3, 9: the first", worked + vec2(60, 132), 200, #{ size: 22, turn: -0.03, margin: 4 });

// ---- the seals ----
for seal in illustration("triads", #{ seed: 3, editor: "cards", cell_width: 170.0, cell_height: 134.0 }).run(#{ cards: heap }) {
	leaves::place(leaf, seal.translate_by(vec2(46, 728)), 5);
}

// ---- the account, walled round it all ----
journal_entry.add(book::bind(leaf, content("thirteen"), #{ size: 14.0 }));

// ==== web ====

// The web (spider_web, book_cipher, vigenere_cipher): an old web drawn as
// he found it, a sentence caught in its gaps, enciphered with a word that
// is itself only given as places in the watcher's account (the content of
// this journal, on the first page). Drawn like a specimen: where and when
// it was found, a measure of its size, his notes on how to read it.

const WEB_INK = inks::black();
const WEB_BLOOD = inks::blood();

seed(1616);

// The sentence, enciphered with LAKE; and LAKE, as where to find its
// letters in the account.
let account = content("watch");
let key = new_lock("key").add("b", "book_cipher", #{ seed: 7 })
	.run(#{ plain_text: symbols(27, "LAKE"), book: account });
let caught = new_lock("web").add("v", "vigenere_cipher", #{ plain_base: 27, key_base: 27, cipher_base: 27 })
	.run(#{ plain_text: symbols(27, "THE TOWERS IN THE WATER ARE LIT"), key: symbols(27, "LAKE") }).get("cipher_text").value();

let leaf = book::leaf("web", 16, #{ fold: "across", foxing: 170 });

// Where it was, when.
book::jot(leaf, "Under the east window, the ninth night. It was not there the night before, and it was finished.", vec2(70, 52), 1060, #{ size: 34, turn: -0.008 });

// The web, off the middle and torn, a heavier thread than the fallback.
let web = illustration("spider_web", #{ size: 1080.0, spokes: 9, ragged: 1.0, seed: 4, glyph_size: 46.0, editor: "web" })
	.run(#{ message: caught, thread_style: #{ style: inks::detail(WEB_INK, 1.5) } })[0];
leaves::place(leaf, web.translate_by(vec2(60, 170)), 10);

// A measure of it, as a naturalist leaves one: a hand's breadth in ten.
let rule_at = vec2(830, 1300);
leaf.figures.add(plates::ruler(rule_at, rule_at + vec2(300, 0), 10, 8.0, 5, 16.0), inks::contour(WEB_INK, 1.3));
leaf.figures.add(book::note("a hand's breadth", rule_at + vec2(70, 6), 240, #{ size: 24 }).canvas);
leaves::clear(leaf, new_rectangle(rule_at + vec2(150, 4), 330, 70), 4);

// How to read it, and where to find the word: the places in figures
// plainer than his cursive, so none is misread.
book::jot(leaf, "Begin at the highest spoke and go with the sun. The word is in the account: count the words, then the letters.", vec2(70, 1300), 680, #{ turn: -0.012 });
let places = write_block(key.text("references"), vec2(84, 1460), 640, book::figures_hand(36.0, WEB_BLOOD)).canvas.rotate_around(vec2(84, 1440), 0.01);
leaves::place(leaf, places, 10);

// The account, round the web and under it.
journal_entry.add(book::bind(leaf, account));

// ==== circular_maze ====

// The circular maze (moonlit_maze, circular_maze, symbol_rows): a sentence
// hidden along the one way to the heart of a round maze, locked with a key
// word that is written as moons. He drew it as a garden plan: the maze in
// its wall, the moon he went in by worked out in the corner, the key in
// moons under it, his notes, and his account round them.

const MAZE_INK = inks::black();
const MAZE_BLOOD = inks::blood();
const MAZE_SEPIA = book::sepia();

seed(1717);

let made = chain("moonlit_maze", #{ rings: 5, seed: 11 })
	.run(#{ "vig.plain_text": symbols(27, "THE WAY OUT IS THE WAY IN"), "vig.key": symbols(27, "MOON") });

let leaf = book::leaf("circular_maze", 17);

// The maze, its walls heavy, in a wall of black with the days ticked round
// it, on the lines he set it out by.
let heart = vec2(540, 820);
leaf.under.add(plates::construction(heart, 590, 560, MAZE_SEPIA));
let maze = illustration("circular_maze", #{ size: 1000.0, glyph_size: 52.0, editor: "maze" })
	.run(#{ maze: made.get("lab.maze").value(), wall_style: #{ style: inks::contour(MAZE_INK, 2.4) } })[0];
leaf.figures.add(maze.translate_by(heart - vec2(500, 500)));
leaf.figures.add(engraving::dark(shapes::ring(heart, 490.0, 507.0), MAZE_INK, 3.0));
leaf.figures.add(new_circle(heart, 516.0), inks::contour(MAZE_INK, 1.8));
leaf.figures.add(plates::ticks(heart, 364, 519.0, 527.0, 28, 536.0), inks::fine(MAZE_INK, 0.9));
leaves::clear(leaf, new_circle(heart, 540), 6);

// The moon he went in by, worked out: its disc set out with the compass,
// the dark side inked solid.
let moon_at = vec2(1040, 175);
leaf.under.add(plates::construction(moon_at, 120, 0.0, MAZE_SEPIA));
leaf.under.add(new_circle(moon_at, 104), inks::pencil(MAZE_SEPIA, 0.8));
leaf.figures.add(inks::moon(art::moon(moon_at, 88.0, 0.86), MAZE_INK, 2.0, #{ gap: 2.6 }));
leaves::clear(leaf, new_circle(moon_at, 124), 4);

book::jot(leaf, "The garden at the dark of the moon. I went in by the moon and I came out by the moon, and I was not the same.", vec2(64, 60), 800, #{ size: 34, turn: -0.01 });
book::jot(leaf, "Two moons to a letter. The way in is the way out.", vec2(70, 1486), 1000, #{ size: 32, ink: MAZE_BLOOD, turn: 0.01 });

// The key, as moons, ruled under.
let key = illustration("symbol_rows", #{ group: 2, size: 60.0, per_row: 8, gap: 10.0, group_gap: 26.0 })
	.run(#{ symbols: made.get("nights.digits").value(), symbol_set: symbol_set("black_moons") })[0];
leaves::place(leaf, key.translate_by(vec2(70, 1390)), 10);
leaf.figures.add(new_line(vec2(60, 1468), vec2(610, 1468)), inks::contour(MAZE_INK, 1.4));
leaves::clear(leaf, new_rectangle(vec2(335, 1468), 560, 16), 4);

// The account, round it all.
journal_entry.add(book::bind(leaf, content("watch")));
