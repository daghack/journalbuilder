// evidence_notes: an Evidence written out as a reader's notes. Each
// "maps" fact is a row of its two marks with an arrow between, as it was
// to as it became; every other fact (or all of them, with table false) is
// a sentence in a voice (lib/clues: voice is a content file's name),
// naming the symbols by their names or, with refer "association", by
// what they stand for. Facts keep the evidence's order, rows first.
//
// The marks are symbol_set's (unwired, seven_signs), size across (the
// set's size unless given), in the set's own styles or with restyle_set
// in glyph_style's pen; the notes are note_style's, wrapped at width; the
// arrows are note_style's pen, their barbs arrow long. Unwired, the pens
// are ink pens in glyph_ink and note_ink, the notes in plain at
// note_size. Rows are row_gap apart. One canvas, its corner at the first
// row's. With editor, each mark is committed to the visual editor as
// EDITOR_ROW_0 and EDITOR_ROW_1.

import "lib/clues" as clues;
import "lib/symbol_rings" as rings;

fn options() {
	#{
		voice: "voice_scholar", refer: "name", seed: 0, table: true,
		width: 1000.0, size: 0.0, note_size: 28.0, row_gap: 22.0, arrow: 18.0,
		editor: "", restyle_set: false, glyph_ink: "#2b1d12", note_ink: "#2b1d12",
	}
}

fn inputs(o) {
	#{ evidence: "Evidence", symbol_set: "SymbolSet", glyph_style: "TextStyle", note_style: "TextStyle" }
}

fn fallbacks(o) {
	let hand = new_handwriting_style();
	#{
		symbol_set: symbol_set("seven_signs"),
		glyph_style: #{ style: new_style(new_brush_style(o.glyph_ink, "Ink Pen", #{ brush_size: 2.2, min_pressure: 0.4, max_pressure: 0.8 }), hand) },
		note_style: #{
			style: new_style(new_brush_style(o.note_ink, "Ink Pen", #{ brush_size: 1.4, min_pressure: 0.5, max_pressure: 0.9, pressure_profile: "constant" }), hand),
			type: new_type_style(glyphset("plain"), o.note_size),
		},
	}
}

fn render(o, i) {
	let set = i.symbol_set;
	let evidence = i.evidence;
	if evidence.base != set.base {
		throw `evidence_notes: the evidence is in base ${evidence.base}, but the symbol set '${set.name}' has ${set.base} symbols`;
	}
	if o.refer != "name" && o.refer != "association" {
		throw `evidence_notes: refer is "name" or "association", got "${o.refer}"`;
	}
	let size = if o.size > 0.0 { o.size } else { set.size };
	let settings = #{ type: #{ glyph_scale: size } };
	if o.restyle_set { settings.style = i.glyph_style.style; }
	let spoken = clues::voice(content(o.voice));
	let c = new_canvas();
	let y = size / 2.0;
	let row = 0;
	let notes = [];
	for f in evidence.facts {
		if !(o.table && f.fact == "maps") {
			notes.push(f);
			continue;
		}
		let from = vec2(size / 2.0, y);
		let to = vec2(size * 3.5, y);
		let a = write_at(set.text([f.symbols[0]]), from, settings);
		let b = write_at(set.text([f.symbols[1]]), to, settings);
		if o.editor != "" {
			a = a.commit_to_editor(`${o.editor}_${row}_0`);
			b = b.commit_to_editor(`${o.editor}_${row}_1`);
		}
		c.add(a).add(b);
		let start = vec2(size * 1.25, y);
		let end = vec2(size * 2.75, y);
		let line = new_line(start, end);
		line.append(rings::arrowhead(end, vec2(1.0, 0.0), o.arrow));
		c.add(line, i.note_style.style);
		y += size + o.row_gap;
		row += 1;
	}
	let top = if row > 0 { y - size / 2.0 + o.note_size } else { o.note_size };
	for f in notes {
		let said = clues::phrase(f, set, #{ voice: spoken, refer: o.refer, seed: o.seed });
		let block = write_block(said, vec2(0.0, top), o.width, i.note_style);
		c.add(block.canvas);
		top = block.bottom + o.row_gap;
	}
	c
}

fn example() {
	#{
		evidence: #{ kind: "Evidence", base: 7, facts: [
			#{ fact: "maps", symbols: [2, 5] }, #{ fact: "maps", symbols: [0, 3] },
			#{ fact: "stays", symbols: [6] }, #{ fact: "swaps", symbols: [1, 4] },
		] },
	}
}
