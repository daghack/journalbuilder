// A confession over two pages, each with a few words large in red in its
// middle, GREAT END SHE COMES and SWEET RELIEF, and all round them the
// writing, in the spaces a tree of scattered points cuts the page into, each
// space its own way up. The tree is only there to cut: it isn't drawn, but
// the letters near it are green.
import "lib/wet" as wet;

const W = 1400.0;
const H = 1900.0;
const CENTRE = vec2(W / 2.0, H / 2.0);

// The pen of Missing Pages' first page, which everything here is written in.
const NAVY = "#2b4184";
const DARK_NAVY = "#0b1433";
const TEXT_PEN = new_brush_style(new_gradient([NAVY, DARK_NAVY], #{ vertical: true }), "Rough Ink", #{ brush_size: 1.7, max_pressure: 0.6, pressure_profile: "taper", pressure_wander: 0.15, pool: 0.5, pool_depth: 0.4, color_jitter: 0.04 });

// ---- the words in the middle ----
//
// Lines of one width: the shorter written larger until they're as wide. In
// the text's pen, gone over again and again to stand out.

const HEADLINE_WIDTH = 540.0;
const HEADLINE_GAP = 30.0;
const HEADLINE_PASSES = 6;
// How far the writing keeps from them.
const HEADLINE_CLEAR = 10.0;
// The reds of Struck Names, darker down each letter.
const HEADLINE_PEN = TEXT_PEN.changed(#{ color: new_gradient(["#b8291c", "#6e130c"], #{ vertical: true }) });

// What's drawn covers, its lines cut fine first: curves' bounds reach past
// their ink otherwise.
fn covers(drawn) { drawn.copy().warp(|p| p).bounds() }

fn headline(words, _seed) {
	let capitals = glyphset("loche_upper");
	capitals.space_width = 0.45;
	seed(_seed);
	let all = new_canvas();
	let below = 0.0;
	for line in words {
		let written = |size| write_line(line, vec2(0.0, 0.0), #{ style: new_style(global::HEADLINE_PEN, new_handwriting_style(#{
			passes: global::HEADLINE_PASSES, pass_end_jitter: size * 0.06, stroke_warp: size * 0.025, stroke_warp_length: size * 0.6,
		})), type: new_type_style(capitals, size) });
		// Measured, then written again at the size that makes it that wide.
		let size = 100.0;
		for n in 0..3 { size *= global::HEADLINE_WIDTH / covers(written.call(size)).width; }
		let drawn = written.call(size);
		let b = covers(drawn);
		all.add(drawn.translate_by(vec2(-b.min.x, below - b.min.y)));
		below += b.height + global::HEADLINE_GAP;
	}
	all.translate_by(global::CENTRE - covers(all).center)
}

// ---- the spaces ----
//
// Points over the whole page and the tree joining them as in Welcome Home,
// stroked on a copy of it; what that leaves bare is where the writing goes.

const POINTS = 50;
const CUT_PEN = new_brush_style("#000000", "Rough Ink", #{ brush_size: 9.0 });
// Bare space narrower than this parts one space from the next.
const NECK = 60.0;

// Page `n`, with `words` in its middle, and the spaces round them, largest
// first, each with which way its writing runs and where its wander starts.
fn cut_page(n, words, _seed) {
	let page = new_canvas();
	let middle = headline(words, _seed);
	page.add(middle.commit_to_editor(`headline.${n}`));
	seed(_seed + 1);
	let area = new_rectangle(global::CENTRE, global::W, global::H);
	let points = distribute_points("poisson_disk", global::POINTS, area);
	let tree = points.spanning_tree(#{ algorithm: "shortest_path", metric: "squared_euclidean", root: nearest(points, global::CENTRE) });
	let lines = new_edges(points, tree);
	let cut = page.copy();
	cut.add(lines, new_style(global::CUT_PEN, new_handwriting_style(#{})));
	seed(_seed + 2);
	let writing = new_canvas();
	let spaces = [];
	for shape in free_regions(area, cut, #{ resolution: 5.0, min_width: global::NECK }) {
		let angle = random_range(0.0, 2.0 * PI());
		new_canvas();
		spaces.push(#{ shape: shape, angle: angle, wander_from: random_range(0.0, 2.0 * PI()) });
	}
	#{ page: page, lines: lines, spaces: spaces, writing: writing, keep_out: new_avoidance_tree().add(middle, #{ margin: global::HEADLINE_CLEAR }) }
}

let pages = [
	cut_page(1, ["GREAT END", "SHE COMES"], 6000),
	cut_page(2, ["SWEET", "RELIEF"], 6100),
];

// ---- the writing ----

const CONFESSION = [
	"I forgot. An easy lie to buy time.",
	"The truth is that I became hungry for something that was here, not with the Collectors. Like a literal scent I began to smell it in the air, lingering and wafting in curling eddies around the corners of rocks, low and enticing upon the desert's stones. It pulled me away and onto the road, and by the time I had neglected to gather hair before departing, it would be better to continue onward to where there was an established mail post than to turn back. I wonder now how close I came to encountering Alcona on my way here, before greater spirits deigned to waylay me. Could she smell the same thing I was smelling in the air? Once I was here, there was so much to eat, so much to be. I got complacent, and it's embarrassing. Food has been easy, company has been insufferably pleasant.",
	"But whatever it is that's here, now so are they. Something more of TRUTH.",
	"I should have known better than to try \"I forgot\" on Amara. I have grown so accustomed to that simple lie, and to redirecting entirely, that my mouth outpaced me. She allowed me this, but I saw the silent condemnation in her eyes and I knew my own failure.",
	"Not many, even among the Collectors, consider the logistical requirements of transporting a literal castle. In most minds, it is sufficient that the castle itself ambulates. This could not be further from the truth. The sheer inadequacies of common roads to such a task is beyond imagining, to say nothing of inclement weather or treacherous terrain. On top of those mere physical hazards there exists the difficulty even knowing where we should be in a timely manner. The dead are no good to us if they have already been picked clean by other species of scavenger or burned to ash long before we arrive. Timing is the difference between satisfaction and starvation.",
	"From the moment I arrived in Cenotaph, I have been derelict in my duties. I know she is not interested in my excuses—the flooding caves which stole from me my collection of hair and my athame alike. I know as well as she would have had I bothered sharing—such misfortune should have only stopped me until my arrival in Cenotaph. Here, after all, there has been ample opportunity to write a letter, and there are few of us so well-versed in ensuring that my words are read by only the correct eyes. The route they should have taken to get here could have easily been sent and spared the prying eyes that our customary methods so carefully avoid.",
	"But I was hungry, and that hunger led me to a great confusion. Now that they are here, I am reminded of who I am and what I am, and I am made stronger for it.",
	"The Alcona \"experiment\" is nearing its end. As she is, I believe that she will be more than a small liability. It is not only that she has joined in the Inquisitors and Hooded Flame. Once, not long past, she would have been an invaluable asset as a member of these organizations. Now, however, her primary focus is no longer the Collectors—it has moved to something stranger that I do not wholly understand, the desire to unify that which cannot be unified. It is, I cannot help but notice, at strict cross-purpose to the warband. She has not been OUR Alcona since the demonbook hollowed her out and refilled her with her \"memories\" of creation. Whatever they pressed into her broke her in a way that is difficult to contend with. Perhaps I should have firmly intervened with the book crisis, but I needed to know what would happen. A sharp and unexpected reminder that we cannot trust even Highest Remembrance, alongside the more expected result: unfortunate things occurred.",
	"There is a thought, though I hesitate to bring it up to Amara. The Throne of Bone is hungry for her. It leaves a foul taste to let somebody once so invaluable slip from our counted numbers, but it may be that there is more value in using her to bargain with the throne. Perhaps there is something that, while surely not commensurate with the value of her intellect, might be gained from the Throne in exchange for her, to ease the bitter reality that is removing such liabilities. Perhaps this, in a letter, for Amara?",
];
// Between paragraphs, which run on in the same line.
const PARAGRAPH_GAP = "   ";

// It's written as large as it all fits, which fills both pages: tried from
// this size down, each this much of the last.
const SIZE = 60.0;
const SIZE_STEP = 0.995;
// Half the gap between lines that spacing them by their ink leaves.
const LEADING = 0.77;
// Letters this near the lines that cut the page up, ink to line, are in the
// dark green of the ribbon in Struck Names.
const GREEN_WITHIN = 45.0;
const GREEN_PEN = TEXT_PEN.changed(#{ color: new_gradient(["#0a6b46", "#012a1b"], #{ vertical: true }) });
// Lines wander together, whole blocks of them bending: with a
// baseline_wander of its own each would be set further from the last, to
// keep clear of it. In sizes, as is how far apart its bends are.
const WANDER = 0.3;
const WANDER_LENGTH = 6.0;

fn hand(size) {
	new_handwriting_style(#{
		glyph_rotation_jitter: 0.17, glyph_position_jitter: [size * 0.085, size * 0.15], glyph_scale_jitter: 0.15,
		stroke_point_jitter: size * 0.02,
	})
}

// `glyphs` at `size` in the spaces of `pages`, page by page, each space
// taking up where the last left off: the glyphs placed in each space of each
// page, and how many were left over.
fn pour(glyphs, pages, size) {
	let placed = [];
	for page in pages {
		let on_page = [];
		for space in page.spaces {
			if glyphs.is_empty() { break; }
			let set = new_textbox(#{
				shape: space.shape,
				style: new_style(global::TEXT_PEN, hand(size)),
				type: new_type_style(glyphset("loche_lower"), size, #{ glyph_outline_gap: 0.115 }),
				paragraph: new_paragraph_style(#{ layout: "words", break_words: true, line_height: global::LEADING, angle: space.angle, clearance: 2.0 }),
				avoid: page.keep_out,
			}).fill(glyphs);
			on_page.push(set.placed);
			glyphs = set.unplaced;
			// No line, or space, starts with a gap.
			while !glyphs.is_empty() && glyphs[0].is_blank { glyphs.remove(0); }
		}
		placed.push(on_page);
	}
	#{ placed: placed, left: glyphs.len() }
}

let mixed = glyphset("loche_lower");
mixed.space_width = 0.38;
let text = "";
for (paragraph, n) in CONFESSION { text += if n > 0 { PARAGRAPH_GAP + paragraph } else { paragraph }; }

let size = SIZE;
let poured = ();
loop {
	seed(6200);
	poured = pour(mixed.glyphs(text), pages, size);
	if poured.left == 0 { break; }
	size *= SIZE_STEP;
}

for (page, n) in pages {
	let writing = page.writing;
	for (glyphs, m) in poured.placed[n] {
		let space = page.spaces[m];
		let along = vec2(1.0, 0.0).rotated(space.angle);
		let across = vec2(0.0, 1.0).rotated(space.angle);
		for glyph in glyphs {
			if glyph.is_blank { continue; }
			let at = glyph.position;
			glyph.translate_by(across * (WANDER * size * (space.wander_from + 2.0 * PI() / (WANDER_LENGTH * size) * (at.dot(along) + 0.4 * at.dot(across))).sin()));
			let near = false;
			for point in glyph.path().points {
				if page.lines.distance_to(point) < GREEN_WITHIN { near = true; break; }
			}
			writing.add(glyph, new_style(if near { GREEN_PEN } else { TEXT_PEN }, hand(size)));
		}
	}
	page.page.add(writing.commit_to_editor(`writing.${n + 1}`));
	// Wet down the right of the first page and the left of the second, as
	// Missing Pages is: the ink bleeding all over, the water, then the ink
	// bleeding twice more.
	let side = if n % 2 == 0 { "right" } else { "left" };
	journal_entry.add(new_page(#{ name: `the_end_${n + 1}`, size: vec2(W, H) }).add(page.page)
		.add(wet::soak(5003 + n))
		.add(wet::damage(vec2(W, H), side, 5003 + n))
		.add(wet::bleed(vec2(W, H), side, 5003 + n, 0.5))
		.add(wet::bleed(vec2(W, H), side, 5003 + n, 1.0 / 3.0)));
}
