// An accounting of pages stolen from the journal, over two pages, in
// loche and the navy ink of Struck Names. A page of it calm; then,
// later, a page all in loche's capitals: large and manic, then a last note,
// struck out line by line, and what came of it.
import "lib/wet" as wet;

const NAVY = "#2b4184";
const DARK_NAVY = "#0b1433";

const W = 1400.0;
const H = 1900.0;
const MARGIN = 90.0;
const WIDTH = W - MARGIN * 2.0;
const SIZE = 51.0;
const LEADING = 0.98;
const PARAGRAPH_GAP = SIZE * 0.4;

const TEXT_INK = new_gradient([NAVY, DARK_NAVY], #{ vertical: true });
// Each stroke a shade off the next, as ink goes on unevenly.
const TEXT_PEN = new_brush_style(TEXT_INK, "Rough Ink", #{ brush_size: 1.7, max_pressure: 0.6, pressure_profile: "taper", pressure_wander: 0.15, pool: 0.5, pool_depth: 0.4, color_jitter: 0.04 });
// A wider pen in darker ink. TRASH is gone over in it, and AFTER
// in a wider one still.
const MANIC_PEN = new_brush_style(new_gradient(["#1c2f6b", "#04081a"], #{ vertical: true }), "Rough Ink", #{ brush_size: 2.6, min_pressure: 0.2, max_pressure: 0.6, pressure_profile: "taper", pressure_wander: 0.1, pool: 0.6, pool_depth: 0.5, color_jitter: 0.02 });
// The TRASH page's last notes: the text's own ink in a wider pen.
let note_pen = TEXT_PEN;
note_pen.brush_size = 2.4;
note_pen.pressure_wander = 0.06;
note_pen.color_jitter = 0.02;
// What a line is struck through in.
const STRIKE = #{ count: 1, style: #{ color: DARK_NAVY, brush_size: 1.8, max_pressure: 0.6, pressure_wander: 0.25 } };

// Loche, mixed: its lower case, falling back on its capitals; and its
// capitals alone.
let mixed = glyphset("loche_lower");
// Written close: little room between letters, and not much between words.
mixed.space_width = 0.38;
let capitals = glyphset("loche_upper");

// A hand writing in `glyphs` at `size` in `pen`, `wild` from 0, a
// loose hand's, up: letters turned, shifted and sized further off true,
// lines wandering and starting raggedly down the left.
let hand = |glyphs, size, pen, leading, wild| #{
	style: new_style(pen, new_handwriting_style(#{
		glyph_rotation_jitter: 0.1 + 0.08 * wild,
		glyph_position_jitter: [size * (0.05 + 0.02 * wild), size * (0.09 + 0.05 * wild)],
		glyph_scale_jitter: 0.09 + 0.09 * wild,
		baseline_wander: size * (0.22 + 0.12 * wild),
		stroke_point_jitter: size * (0.012 + 0.02 * wild),
		pass_end_jitter: size * 0.03 * wild,
	})),
	type: new_type_style(glyphs, size),
	paragraph: new_paragraph_style(#{ line_height: leading, line_start_jitter: size * (1.1 + 0.4 * wild) }),
	// Thin: a narrow space, to set quote marks off from the words, or
	// they read as letters themselves.
	spans: #{ struck: #{ type: #{ strike: STRIKE } }, thin: #{ type: #{ space_width: 0.28 } } },
};

// What's bold at `size`: gone over `passes` times in a pen `width` wide, each pass a clean stroke,
// straying from the last at its ends and swaying a little along its length.
fn gone_over(size, passes, width) {
	#{ brush_size: width, passes: passes, pass_end_jitter: size * 0.11, stroke_warp: size * 0.025, stroke_warp_length: size * 0.6, stroke_point_jitter: 0.0 }
}

let calm = hand.call(mixed, SIZE, TEXT_PEN, LEADING, 0.0);
calm.type.glyph_outline_gap = 0.115;

// ---- the accounting ----

const ACCOUNT = [
	"Somebody has been stealing pages from my journal. I first noticed when I went to look at the basic counting ring and it was missing. While this did slightly slow me, I did not begin to believe it was anything more than a customary misplacement. As I looked through my standard stashes—in the hole by the quiet tree, near the old Lazarine shrine, in the planter of Apotheosis' cabin window, and beneath the Bramblewood porch—and found nothing, I turned to a more careful review.",
	"Not just a single page gone, but pages enough that I cannot at first glance say for sure the extent of the loss. Some absences are obvious, like gaping wounds, puckered flesh of leather and shredded bone of white, sockets which once held eyes.",
	"I have begun to assemble a comprehensive accounting of the pages which have gone missing. So far there seems to be little correlation between the absences, no pattern to what Falter takes—whether it is a targeted removal or simply whatever scattered pages she can get her sticky little fingers on. So far missing: a few drafts, references for counting, a few simply ciphered poems and notes, and one draft and final for a midcipher. The most noteworthy absence thusfar, a section of gloating handwriting practice.",
	"~~Max~~ Falter. Yes. It HAS to be Falter, but some small part of me whispers even so that I did not notice absence until after Trash's brief foray into Cenotaph. I might expect Copper, but she has shown her inclination to, instead, simply deface my journal's contents. Perhaps it is time for the old \"[ ]{thin}left my journal on the table[ ]{thin}\" ploy. It has, after all, continued to be wildly successful. The Watchful variant, I think, for theft of my pages is a PERSONAL AND GRIEVOUS WOUND.",
];

// Words `from` up to `to` as a line of text.
fn words_from(words, from, to) {
	let out = "";
	for i in from..to { out += if i > from { " " + words[i] } else { words[i] }; }
	out
}

// Each paragraph written below the last, going on at the top of the next
// page where it runs out of room.
let pages = [new_canvas()];
let y = MARGIN + SIZE;
let last_line = H - MARGIN;
for (paragraph, p) in ACCOUNT {
	let words = paragraph.split(" ");
	let from = 0;
	while from < words.len() {
		let key = 10000 * pages.len() + 1000 * p + from;
		let top = y;
		let written = |to| {
			seed(key);
			write_block(markdown(words_from(words, from, to)), vec2(MARGIN, top), WIDTH, calm)
		};
		let fits = |to| written.call(to).bottom - SIZE * LEADING <= last_line;
		// The most words that fit above the bottom margin.
		let lo = from;
		let hi = words.len();
		if fits.call(hi) { lo = hi; } else {
			while hi - lo > 1 {
				let mid = (lo + hi) / 2;
				if fits.call(mid) { lo = mid; } else { hi = mid; }
			}
		}
		if lo > from {
			let block = written.call(lo);
			pages[pages.len() - 1].add(block.canvas.commit_to_editor(`account.${p}.${from}`));
			y = block.bottom;
			from = lo;
		}
		if from < words.len() {
			pages.push(new_canvas());
			y = MARGIN + SIZE;
		}
	}
	y += PARAGRAPH_GAP;
}

// ---- round the edge ----
//
// The red of Struck Names, in sharp, in the margins of the first page: one
// line from the bottom left up, across the top, down the right and back
// along the bottom to where it started, its letters' feet to the middle of
// the page, as large as fits. Sharp's capitals and stops are loche's.

const EDGE_TEXT = "RUN AND EAT THE LIGHT THEN SLEEP WHEN RAYS ARE BRIGHT AND ALL BUT OMNIPRESENT REACH. RUN AND EAT AND EAT AND RUN THAT IS HOW WE HAVE OUR FUN. I PRAY TO GOD EVERY NIGHT TO MAKE ME SOMEBODY'S PROBLEM.";
const EDGE_IN = 38.0;
const EDGE_TURN = 95.0;
// How far from the left it ends: its last stop all but touching its first
// letter.
const EDGE_END = 73.0;

let sharp = glyphset("sharp_lower");
sharp.fallback = glyphset("loche_upper");
sharp.space_width = 0.45;
let red_pen = TEXT_PEN;
red_pen.color = new_gradient(["#b8291c", "#6e130c"], #{ vertical: true });
red_pen.brush_size = 2.0;
let edge = new_path()
	.move_to(vec2(EDGE_IN, H - EDGE_IN))
	.line_to(vec2(EDGE_IN, EDGE_IN + EDGE_TURN))
	.quad_to(vec2(EDGE_IN, EDGE_IN), vec2(EDGE_IN + EDGE_TURN, EDGE_IN))
	.line_to(vec2(W - EDGE_IN - EDGE_TURN, EDGE_IN))
	.quad_to(vec2(W - EDGE_IN, EDGE_IN), vec2(W - EDGE_IN, EDGE_IN + EDGE_TURN))
	.line_to(vec2(W - EDGE_IN, H - EDGE_IN - EDGE_TURN))
	.quad_to(vec2(W - EDGE_IN, H - EDGE_IN), vec2(W - EDGE_IN - EDGE_TURN, H - EDGE_IN))
	.line_to(vec2(EDGE_END, H - EDGE_IN));
seed(1500);
pages[0].add(edge.fit_text(EDGE_TEXT, #{
	style: new_style(red_pen, new_handwriting_style(#{ glyph_rotation_jitter: 0.1, glyph_position_jitter: [1.5, 3.0], glyph_scale_jitter: 0.08 })),
	type: #{ glyphset: sharp, glyph_tracking: 0.05 },
}).commit_to_editor("edge"));

// ---- later ----
//
// On a page of its own, large and manic: TRASH and AFTER gone over
// again and again, the lines climbing.

const SHOUT_SIZE = 210.0;
const SHOUT_PASSES = 3;
// How far each letter, and each pass over it, is turned (radians) and
// sized (a share of it) at most, either way; and the gap between letters.
const SHOUT_LETTER_TURN = 0.09;
const SHOUT_LETTER_SCALE = 0.12;
const SHOUT_PASS_TURN = 0.07;
const SHOUT_PASS_SCALE = 0.07;
const SHOUT_GAP = 0.03;

let later = new_canvas();
seed(2000);
// The rant's own pen, no wider for the larger letters: each letter gone
// over SHOUT_PASSES times instead. The passes stay close to where the
// letter is, but each is turned and sized its own way, as is each letter.
let shout_hand = #{
	style: new_style(MANIC_PEN, new_handwriting_style(#{ pass_end_jitter: SHOUT_SIZE * 0.012 })),
	type: new_type_style(capitals, SHOUT_SIZE),
};
let shout = new_canvas();
let shout_x = MARGIN - 20.0;
for letter in "TRASH???" {
	let turned = random_range(-1.0, 1.0) * SHOUT_LETTER_TURN;
	let sized = 1.0 + random_range(-1.0, 1.0) * SHOUT_LETTER_SCALE;
	let drawn = new_canvas();
	for pass in 0..SHOUT_PASSES {
		let written = write_line(letter.to_string(), vec2(0.0, 0.0), shout_hand);
		let middle = written.bounds().center;
		let size = sized * (1.0 + random_range(-1.0, 1.0) * SHOUT_PASS_SCALE);
		written.translate_by(-middle).scale_by(vec2(size, size));
		written.rotate_around(vec2(0.0, 0.0), turned + random_range(-1.0, 1.0) * SHOUT_PASS_TURN);
		drawn.add(written.translate_by(middle));
	}
	let b = drawn.bounds();
	shout.add(drawn.translate_by(vec2(shout_x - b.min.x, MARGIN + 110.0)));
	shout_x += b.width + SHOUT_SIZE * SHOUT_GAP;
}
later.add(shout.rotate_around(vec2(MARGIN, MARGIN + 110.0), -0.05).commit_to_editor("later.trash"));
let ranting = hand.call(capitals, 72.0, MANIC_PEN, 1.1, 1.0);
ranting.spans.louder = #{ style: gone_over(72.0, 3, 3.4) };
seed(2001);
let rant = write_block(markdown("I'VE ASSUMED A SLOW TRICKLE OF LOSS THAT I ONLY NOTICED AFTERWARDS, BUT PERHAPS IT IS NOT A COINCIDENCE THAT I NOTICED [AFTER]{louder} HIS ARRIVAL IN CENOTAPH. DID THEY GO MISSING ALL AT ONCE? I KNOW THAT I SHOULD GO INDEX ALL MY PAGES AND MONITOR, BUT SURELY ITS AN ACCEPTABLE SHORTCUT TO ASSUME THAT I HAVE BEEN EXHAUSTIVE, AND THAT MY ACCOUNT OF MISSING PAGES IS PRECISE AND COMPLETE."), vec2(MARGIN - 20.0, MARGIN + 262.0), WIDTH + 40.0, ranting);
later.add(rant.canvas.rotate_around(vec2(W / 2.0, MARGIN + 262.0), -0.02).commit_to_editor("later.rant"));

// ---- added later ----
//
// Smaller, crammed in below, angrier as it goes, and every line of it
// struck through; then, calm again, what it came to.

seed(3000);
let added = hand.call(capitals, 56.0, note_pen, 1.15, 0.5);
added.spans.struck.type.strike.style.brush_size = 2.6;
added.spans.struck.type.strike.style.pressure_wander = 0.08;
added.spans.louder = #{ type: #{ glyph_scale_factor: 1.08 } };
let fury = write_block(markdown("~~IT CAN'T BE TRASH, I'VE NOTICED ANOTHER PAGE GO MISSING. I AM FEELING LESS AND LESS AMUSED NOW. FALTER, FUCKING FALTER. [THE AUDACITY. I WILL CUT AT HER FOR REAL THIS TIME. HOW MANY FUCKING TIMES HAS SHE TAKEN MY THINGS. AT MARKET IT'S ONE THING BUT THIS IS BEYOND]{louder}~~"), vec2(MARGIN, rant.bottom + 40.0), WIDTH, added);
later.add(fury.canvas.commit_to_editor("added.struck"));
seed(3001);
let found = hand.call(capitals, SIZE, note_pen, LEADING, 0.0);
// Its letters clear of each other, or the U is lost in the O.
found.type.glyph_outline_gap = 0.16;
later.add(write_line("FOUND IT.", vec2(W - MARGIN - 260.0, fury.bottom), found).commit_to_editor("added.found"));

// ---- snakes ----
//
// Snakes curled in what's left bare, in the green of Struck Names: the
// longest first, each dropped wherever it lands clear of the
// writing and of the others, and shorter ones as there's less room.

const SNAKE_LONGEST = 1100.0;
const SNAKE_SHORTEST = 480.0;
// Each length is this much of the last, and tried this many windings, each
// at this many places.
const SNAKE_STEP = 0.92;
const SNAKE_WINDINGS = 16;
const SNAKE_PLACES = 1000;
const SNAKE_GAP = 7.0;

// The rant's pen, wider by as much as ink pooling thickens its letters, so
// their lines look as wide.
let snake_pen = MANIC_PEN;
snake_pen.brush_size = 3.8;
snake_pen.color = new_gradient(["#43874a", "#2b6236", "#0a2611"], #{ vertical: true });
let snakes = new_canvas();
let bare = new_avoidance_tree();
bare.add_hull(later, #{ margin: SNAKE_GAP, parts: true });
seed(4005);
let long = SNAKE_LONGEST;
while long > SNAKE_SHORTEST {
	let wide = (long / 20.0).min(36.0);
	for n in 0..SNAKE_WINDINGS {
		let seed_of = random_range(1.0, 1000000.0).floor().to_int();
		let reach = long * random_range(0.3, 0.8);
		let head_angle = random_range(0.0, 2.0 * PI());
		// Some can't bend enough to reach: those are passed over.
		let snake = ();
		try { snake = art::snake(vec2(0.0, 0.0), vec2(reach, 0.0), long, #{ max_width: wide, head_angle: head_angle, seed: seed_of }); } catch { continue; }
		// Points down both its sides, to see it's clear by.
		let around = [];
		let outline = snake.outline;
		let total = outline.length();
		let at = 0.0;
		while at < total { around.push(outline.point_at(at).position); at += 14.0; }
		for m in 0..SNAKE_PLACES {
			let turn = random_range(0.0, 2.0 * PI());
			let to = vec2(random_range(0.0, W), random_range(0.0, H));
			let clear = true;
			for point in around {
				let q = point.rotated(turn) + to;
				if q.x < 12.0 || q.y < 12.0 || q.x > W - 12.0 || q.y > H - 12.0 || bare.blocks(q) { clear = false; break; }
			}
			if !clear { continue; }
			let drawn = new_canvas().add(outline.rotated(vec2(0.0, 0.0), turn).translated(to), new_style(snake_pen, new_handwriting_style(#{})));
			snakes.add(drawn);
			bare.add_region(snake.outline.rotated(vec2(0.0, 0.0), turn).translated(to), #{ margin: SNAKE_GAP });
			bare.add(drawn, #{ margin: SNAKE_GAP });
			break;
		}
	}
	long *= SNAKE_STEP;
}
later.add(snakes.commit_to_editor("snakes"));
pages.push(later);

for (canvas, n) in pages {
	journal_entry.add(new_page(#{ name: `missing_pages_${n + 1}`, size: vec2(W, H) }).add(canvas)
		.add(wet::soak(5001 + n))
		.add(wet::damage(vec2(W, H), if n % 2 == 0 { "left" } else { "right" }, 5001 + n)).add(wet::bleed(vec2(W, H), if n % 2 == 0 { "left" } else { "right" }, 5001 + n, 0.5)).add(wet::bleed(vec2(W, H), if n % 2 == 0 { "left" } else { "right" }, 5001 + n, 1.0 / 3.0)));
}
