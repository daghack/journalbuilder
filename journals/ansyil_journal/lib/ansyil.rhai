// Ansyil's writing: pages in twig, their lines running the width of them. Every
// rune past the middle of its page is reflected left to right, in the middle
// of a word or not; the writing still runs left to right.
//
// glyphsets/twig_both_ways is the library's twig, its small letters as they
// are and its capitals the same letters mirrored, with a dash, a hyphen and
// double quotes, which twig hasn't.
//
// first_entry() gives the first entry's pages, each #{ writing, lines }: its
// canvas, and each line's paragraph (from 0) and bounds, down the page.
// import "lib/ansyil" as ansyil;

export const W = 1400.0;
export const H = 1900.0;
const MARGIN = 90.0;
const RIGHT_EDGE = W - MARGIN;
// How far in from the margins, at most, each line starts and stops, each its
// own way.
const RAGGED_LEFT = 90.0;
const RAGGED_RIGHT = 150.0;
// Where the runes turn round.
const CENTRE = W / 2.0;

const TEXT = [
	"It is strange to remember only the two ends of you. On the left-hand, I remember my beginnings perfectly — the strange, arcane shapes that built me from the firmament of more resilient existence, pulling me from NOTHING into the cohesive form of... what? Myself? They whisper to me still, their incomprehensible form writhing against the black emptiness of space in the thin sliver of space between waking and dreaming. Seed of the Ruined Star to, what, grow another tree? To what end?",
	"Then, on the right-hand, the incoherent jumble that is everything since conscience eye first opened and therewhen beheld great Golarion, and far ahead before me, silver gibbous moon. I thought then the words \"Her Light Fades\", and it washed over me with first such a delighted satisfaction that I would be alive to watch Her die. As though a new moon's night alone was the permanent death of all the light in heaven's sky. Overwhelming loss came next, and though I have spent much time pondering this, even now as then, I do not know from what the later came to me, what stirring in my mind felt such drowning sorrow. Puppet strings are delicate, I suppose.",
	"I head to Wolf's Ear tomorrow — I have heard rumors of another Fetchling. Likely it is another dead end, but I cannot hide from myself forever.",
];

// Event 22's pen, dark grey to black down each rune, pooling less.
const TEXT_PEN = new_brush_style(new_gradient(["#565656", "#050505"], #{ vertical: true }), "Rough Ink", #{ brush_size: 1.7, max_pressure: 0.6, pressure_profile: "taper", pressure_wander: 0.15, pool: 0.35, pool_depth: 0.4, color_jitter: 0.015 });

// It's written as large as fits on PAGES pages: tried from this size down,
// each this much of the last. The pen stays as it is.
const LARGEST = 130.0;
const SIZE_STEP = 0.99;
const PAGES = 2;
const LEADING = 0.74;
// Between paragraphs, letters and words, in sizes.
const PARAGRAPH_GAP = 0.2;
const LETTER_GAP = 0.092;
const WORD_GAP = 0.25;
// How far a tall rune reaches above and below the middle of its line.
const REACH = 0.35;
// How much of the wander and jitter of Event 22's calm hand is left.
const LOOSE = 0.25;

fn hand(size) {
	#{
		style: new_style(global::TEXT_PEN, new_handwriting_style(#{
			glyph_rotation_jitter: 0.1 * global::LOOSE,
			glyph_position_jitter: [size * 0.05 * global::LOOSE, size * 0.09 * global::LOOSE],
			glyph_scale_jitter: 0.09 * global::LOOSE,
			baseline_wander: size * 0.22 * global::LOOSE,
			stroke_point_jitter: size * 0.012 * global::LOOSE,
		})),
		type: new_type_style(glyphset("twig_both_ways"), size, #{ glyph_outline_gap: global::LETTER_GAP, space_width: global::WORD_GAP }),
	}
}

// `text` on a line from `at`, the same each time for the same seed.
fn line(text, at, hand, _seed) {
	seed(_seed);
	write_line(text, at, hand)
}

// `text` with every letter whose middle falls past the centre, written from
// `at`, a capital: a mirrored one.
fn turned(text, at, hand, _seed) {
	text = text.to_lower();
	let reach = at.x;
	for i in 0..text.len() {
		if text[i] == ' ' { continue; }
		let end = line(text.sub_string(0, i + 1), at, hand, _seed).bounds().max.x;
		if (reach + end) / 2.0 > global::CENTRE {
			return text.sub_string(0, i) + text.sub_string(i).to_upper();
		}
		reach = end;
	}
	text
}

// The text at `size`, each page it takes as #{ writing, lines }; () if that's
// more than PAGES.
fn write(size) {
	let written = hand(size);
	let top = global::MARGIN + size * global::REACH;
	let bottom = global::H - global::MARGIN - size * global::REACH;
	let pages = [#{ writing: new_canvas(), lines: [] }];
	let y = top;
	let n = 0;
	for (paragraph, p) in global::TEXT {
		let words = paragraph.split(" ");
		while !words.is_empty() {
			if y > bottom {
				if pages.len() == global::PAGES { return (); }
				pages.push(#{ writing: new_canvas(), lines: [] });
				y = top;
			}
			n += 1;
			seed(n);
			let at = vec2(global::MARGIN + random_range(0.0, global::RAGGED_LEFT), y);
			let stop = global::RIGHT_EDGE - random_range(0.0, global::RAGGED_RIGHT);
			// As many words as fit.
			let text = words.remove(0);
			while !words.is_empty() {
				let longer = text + " " + words[0];
				if line(turned(longer, at, written, 100 + n), at, written, 100 + n).bounds().max.x > stop { break; }
				text = longer;
				words.remove(0);
			}
			let runes = line(turned(text, at, written, 100 + n), at, written, 100 + n);
			let last = pages.len() - 1;
			pages[last].lines.push(#{ paragraph: p, bounds: runes.bounds() });
			pages[last].writing.add(runes);
			y += size * global::LEADING;
		}
		y += size * global::PARAGRAPH_GAP;
	}
	pages
}

// The first entry, as large as fits.
fn first_entry() {
	let size = global::LARGEST;
	let pages = write(size);
	while pages == () {
		size *= global::SIZE_STEP;
		pages = write(size);
	}
	pages
}
