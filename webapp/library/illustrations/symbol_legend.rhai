// symbol_legend: a key to a symbol set, each mark with its name beneath
// it, and with associations what it stands for, with numbers its number,
// 0 first: what a reader needs to put numbers to the signs. symbols says
// which, in order (unwired or empty, all of the set's). The marks are
// per_row to a row, each in a cell cell across (twice the mark's size
// unless given), gap apart, the rows row_gap apart.
//
// The marks are symbol_set's (unwired, seven_signs), size across (the
// set's size unless given), in the set's own styles or with restyle_set
// in glyph_style's pen; the names are name_style's (unwired, an ink pen
// in name_ink, in plain at name_size, centred). One canvas, its corner
// at the first cell's. With editor, each mark is committed to the visual
// editor as EDITOR_0, EDITOR_1 and on.

import "lib/digit_rows" as rows;

fn options() {
	#{
		per_row: 7, group: 0, size: 0.0, cell: 0.0, gap: 14.0, group_gap: 30.0, row_gap: 30.0,
		names: true, associations: false, numbers: false, name_size: 22.0,
		editor: "", restyle_set: false, glyph_ink: "#2b1d12", name_ink: "#2b1d12",
	}
}

fn inputs(o) {
	#{ symbols: "Any", symbol_set: "SymbolSet", glyph_style: "TextStyle", name_style: "TextStyle" }
}

fn fallbacks(o) {
	let hand = new_handwriting_style();
	#{
		symbols: [],
		symbol_set: symbol_set("seven_signs"),
		glyph_style: #{ style: new_style(new_brush_style(o.glyph_ink, "Ink Pen", #{ brush_size: 2.2, min_pressure: 0.4, max_pressure: 0.8 }), hand) },
		name_style: #{
			style: new_style(new_brush_style(o.name_ink, "Ink Pen", #{ brush_size: 1.2, min_pressure: 0.5, max_pressure: 0.9, pressure_profile: "constant" }), hand),
			type: new_type_style(glyphset("plain"), o.name_size),
			paragraph: new_paragraph_style(#{ align: "center" }),
		},
	}
}

fn render(o, i) {
	rows::check(o);
	let set = i.symbol_set;
	let shown = i.symbols;
	if shown.len() == 0 {
		for s in 0..set.base { shown.push(s); }
	}
	let size = if o.size > 0.0 { o.size } else { set.size };
	let cell = if o.cell > 0.0 { o.cell } else { size * 2.2 };
	let lines = 0;
	if o.names || o.numbers { lines += 1; }
	if o.associations { lines += 2; }
	let line_height = o.name_size * 1.3;
	let down = size + lines * line_height;
	let settings = #{ type: #{ glyph_scale: size } };
	if o.restyle_set { settings.style = i.glyph_style.style; }
	let c = new_canvas();
	for (at, k) in rows::places(shown.len(), cell, down, o) {
		let s = shown[k];
		let top = at.y - down / 2.0;
		let mark = write_at(set.text([s]), vec2(at.x, top + size / 2.0), settings);
		if o.editor != "" { mark = mark.commit_to_editor(`${o.editor}_${k}`); }
		c.add(mark);
		let y = top + size + o.name_size;
		if o.names || o.numbers {
			let label = if o.names { set.names[s] } else { "" };
			if o.numbers { label = if label == "" { `${s}` } else { `${s} ${label}` }; }
			c.add(write_block(label, vec2(at.x - cell / 2.0, y), cell, i.name_style).canvas);
			y += line_height;
		}
		if o.associations && set.associations[s].len() > 0 {
			let said = "";
			for a in set.associations[s] {
				if said != "" { said += ", "; }
				said += a;
			}
			c.add(write_block(said, vec2(at.x - cell / 2.0, y), cell, i.name_style).canvas);
		}
	}
	c
}

fn example() {
	#{ symbols: [] }
}
