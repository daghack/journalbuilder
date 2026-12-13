// concordance_clues: a Concordance's clues written out, one to a line (or
// more, wrapped at width), each in a voice (lib/clues: voice is a content
// file's name). Signs are drawn as their marks within the line; names
// are the set's names, associations each symbol's first, places words
// ("third"). Facets other than place, sign, name and association are
// written as "facet 3". numbered: false leaves off the clues' numbers.
//
// The marks are symbol_set's (unwired, seven_signs), size across (note
// size and a half unless given), in the set's own styles or with
// restyle_set in glyph_style's pen; the words are note_style's. Unwired,
// the pens are ink pens in glyph_ink and note_ink, the words in plain at
// note_size. Lines are line_gap apart, clues row_gap more. One canvas,
// its corner at the first line's left.

import "lib/clues" as clues;

fn options() {
	#{
		voice: "voice_scholar", seed: 0, numbered: true,
		width: 1000.0, size: 0.0, note_size: 28.0, line_gap: 14.0, row_gap: 14.0,
		restyle_set: false, glyph_ink: "#2b1d12", note_ink: "#2b1d12",
	}
}

fn inputs(o) {
	#{ concordance: "Concordance", symbol_set: "SymbolSet", glyph_style: "TextStyle", note_style: "TextStyle" }
}

fn fallbacks(o) {
	let hand = new_handwriting_style();
	#{
		symbol_set: symbol_set("seven_signs"),
		glyph_style: #{ style: new_style(new_brush_style(o.glyph_ink, "Ink Pen", #{ brush_size: 2.0, min_pressure: 0.4, max_pressure: 0.8 }), hand) },
		note_style: #{
			style: new_style(new_brush_style(o.note_ink, "Ink Pen", #{ brush_size: 1.4, min_pressure: 0.5, max_pressure: 0.9, pressure_profile: "constant" }), hand),
			type: new_type_style(glyphset("plain"), o.note_size),
		},
	}
}

fn concordance_place_word(p) {
	let words = ["first", "second", "third", "fourth", "fifth", "sixth", "seventh", "eighth", "ninth", "tenth", "eleventh", "twelfth"];
	if p < words.len() { words[p] } else { `${p + 1}th` }
}

// An item as a token: #{ sign } for a mark, else #{ word }.
fn concordance_token(c, set, item) {
	let facet = c.facets[item[0]];
	let v = item[1];
	switch facet {
		"place" => #{ word: concordance_place_word(v) },
		"sign" => #{ sign: v },
		"name" => #{ word: set.names[v] },
		"association" => {
			let a = set.associations[v];
			#{ word: if a.len() > 0 { a[0] } else { set.names[v] } }
		}
		_ => #{ word: `${facet} ${v}` },
	}
}

// The voice's kind for a clue, and its items in {x}, {y}, {z} order.
fn concordance_kind(clue) {
	let placed = clue.items.len() > 1 && clue.items[1][0] == 0;
	switch clue.clue {
		"same" => if placed { "at" } else { "same" },
		"differ" => if placed { "not_at" } else { "differ" },
		"either" => if placed { "either_at" } else { "either" },
		_ => clue.clue,
	}
}

fn render(o, i) {
	let set = i.symbol_set;
	let c = i.concordance;
	if "sign" in c.facets && c.size > set.base {
		throw `concordance_clues: the concordance has ${c.size} signs, but the symbol set '${set.name}' has ${set.base}`;
	}
	let size = if o.size > 0.0 { o.size } else { o.note_size * 1.5 };
	let settings = #{ type: #{ glyph_scale: size } };
	if o.restyle_set { settings.style = i.glyph_style.style; }
	let spoken = clues::voice(content(o.voice));
	let space = o.note_size * 0.32;
	let line_height = size.max(o.note_size * 1.2);
	let canvas = new_canvas();
	let y = line_height / 2.0;
	for (clue, k) in c.clues {
		// A clue's items first in the order the voice says them: same and
		// differ with a place say the thing first.
		let items = clue.items;
		if (clue.clue == "same" || clue.clue == "differ") && items[0][0] == 0 { items = [items[1], items[0]]; }
		let kind = concordance_kind(#{ clue: clue.clue, items: items });
		let templates = spoken[kind];
		if templates == () || templates.len() == 0 {
			throw `concordance_clues: the voice '${o.voice}' has no '${kind}' lines`;
		}
		let pick = o.seed + 7 * k + 13 * items[0][1] + clues::clue_kinds().index_of(kind);
		let template = templates[pick % templates.len()];
		// The template as tokens: words, and the items where it names them.
		let tokens = [];
		if o.numbered { tokens.push(#{ word: `${k + 1}.` }); }
		for piece in template.split(" ") {
			let at = -1;
			for (name, j) in ["{x}", "{y}", "{z}"] {
				if piece.index_of(name) >= 0 { at = j; }
			}
			if at < 0 {
				tokens.push(#{ word: piece });
				continue;
			}
			let name = ["{x}", "{y}", "{z}"][at];
			let start = piece.index_of(name);
			let before = piece.sub_string(0, start);
			let after = piece.sub_string(start + 3);
			let item = concordance_token(c, set, items[at]);
			if before != "" {
				if "word" in item { item.word = before + item.word; } else { tokens.push(#{ word: before }); }
			}
			if after != "" && "word" in item {
				item.word += after;
				tokens.push(item);
			} else {
				tokens.push(item);
				if after != "" { tokens.push(#{ word: after, tight: true }); }
			}
		}
		// The first word capitalised.
		let first = if o.numbered { 1 } else { 0 };
		if first < tokens.len() && "word" in tokens[first] {
			let w = tokens[first].word;
			tokens[first].word = w.sub_string(0, 1).to_upper() + w.sub_string(1);
		}
		let x = 0.0;
		let indent = 0.0;
		for (t, j) in tokens {
			let drawn = if "sign" in t { write_at(set.text([t.sign]), vec2(0.0, y), settings) } else { write_at(t.word, vec2(0.0, y), i.note_style) };
			let b = drawn.bounds();
			let w = b.max.x - b.min.x;
			let gap = if j == 0 || "tight" in t { 0.0 } else { space };
			if x > indent && x + gap + w > o.width {
				y += line_height + o.line_gap;
				x = indent;
				gap = 0.0;
			}
			canvas.add(drawn.translate_by(vec2(x + gap - b.min.x, 0.0)));
			x += gap + w;
			if j == 0 && o.numbered { indent = x + space; }
		}
		y += line_height + o.line_gap + o.row_gap;
	}
	canvas
}

fn example() {
	#{
		concordance: #{ kind: "Concordance", size: 4, facets: ["place", "sign", "name"], clues: [
			#{ clue: "same", items: [[1, 0], [2, 2]] },
			#{ clue: "same", items: [[0, 0], [1, 3]] },
			#{ clue: "before", items: [[2, 1], [1, 2]] },
			#{ clue: "either", items: [[2, 0], [0, 1], [0, 3]] },
			#{ clue: "right_after", items: [[1, 1], [2, 3]] },
		] },
	}
}
