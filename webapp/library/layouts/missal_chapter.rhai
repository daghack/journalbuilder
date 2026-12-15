// missal_chapter: a chapter of a missal, on landscape pages: its title in
// display capitals over a wavy rule and a subtitle, then two columns, the
// first opening with a drop cap and its pen-work, the second with a woodcut
// (in an arch, if given) and its caption. The body's notes are set at the
// foot of each column, and a column the text leaves short ends in
// ornament. Later pages are two columns.
//
// Flows: "title" and "body" (notes in it are set at the columns' feet);
// "subtitle", and "caption" with a "woodcut", if given.
// Roles: "title", "subtitle", "body", "notes", "caption", "initial",
// "rule", "folio", and a style for each piece of art.
// Art: "woodcut", "arch" (drawn over the woodcut, round it) and "filler"
// (ending a short column), if given.
// Options: the page's width and height, its margin, the gap between the
// columns, the drop cap's size, whether it has pen-work, the woodcut's
// share of its column, the height kept for notes at each column's foot,
// how many copies of the filler go across a column (0 to fit it whole),
// and whether pages are numbered.

fn options() {
	#{ width: 1400.0, height: 1100.0, margin: 70.0, gap: 54.0, initial: 120.0, filigree: true, woodcut: 0.46, notes: 90.0, filler_tiles: 3, folios: true }
}

fn page_size(o) {
	#{ width: o.width, height: o.height }
}

fn text_column(info, first) {
	let o = info.options;
	let parts = [];
	if first {
		let cap = #{ flex: #{ position: "absolute", top: 0, left: 0, width: o.initial, height: o.initial } };
		if o.filigree {
			cap.filigree = true;
		}
		parts.push(initial("body", cap));
	}
	let o2 = #{ flex: #{ grow: 1 } };
	if info.art.contains("filler") {
		o2.filler = #{ art: "filler", tile: o.filler_tiles };
	}
	parts.push(flow("body", o2));
	parts.push(notes("body", #{ flex: #{ height: o.notes, shrink: 0, margin: [8, 0, 0, 0] } }));
	column(parts, #{ flex: #{ grow: 1 } })
}

fn woodcut_column(info) {
	let o = info.options;
	let picture = [figure("woodcut", #{ flex: #{ grow: 1, margin: [40, 30, 14, 30] } })];
	if info.art.contains("arch") {
		picture.push(figure("arch", #{ flex: #{ position: "absolute", top: 0, left: 0, width: "100%", height: "100%" } }));
	}
	let parts = [column(picture, #{ flex: #{ height: ((info.height - 2.0 * o.margin) * o.woodcut), shrink: 0 } })];
	if "caption" in info.flows {
		parts.push(flow("caption", #{ flex: #{ margin: [8, 0, 14, 0] }, paragraph: #{ align: "center" } }));
	}
	let o2 = #{ flex: #{ grow: 1 } };
	if info.art.contains("filler") {
		o2.filler = #{ art: "filler", tile: o.filler_tiles };
	}
	parts.push(flow("body", o2));
	parts.push(notes("body", #{ flex: #{ height: o.notes, shrink: 0, margin: [8, 0, 0, 0] } }));
	column(parts, #{ flex: #{ grow: 1 } })
}

fn page(n, info) {
	let o = info.options;
	let parts = [];
	if n == 0 {
		parts.push(flow("title", #{ flex: #{ height: 84, shrink: 0 }, paragraph: #{ align: "center", valign: "center", fit: true } }));
		parts.push(rule(#{ kind: "wave", flex: #{ height: 16, shrink: 0, margin: [4, "32%", 8, "32%"] } }));
		if "subtitle" in info.flows {
			parts.push(flow("subtitle", #{ flex: #{ shrink: 0, margin: [0, 0, 18, 0] }, paragraph: #{ align: "center" } }));
		}
		let right = if info.art.contains("woodcut") { woodcut_column(info) } else { text_column(info, false) };
		parts.push(row([text_column(info, true), right], #{ flex: #{ grow: 1, gap: o.gap } }));
	} else {
		parts.push(row([text_column(info, false), text_column(info, false)], #{ flex: #{ grow: 1, gap: o.gap } }));
	}
	if o.folios {
		parts.push(label(roman(n + 1), #{ role: "folio", flex: #{ height: 36, shrink: 0 }, paragraph: #{ align: "center" } }));
	}
	column(parts, #{ flex: #{ grow: 1, padding: [o.margin, o.margin * 1.2, o.margin * 0.4, o.margin * 1.2] } })
}

// A chapter of lorem ipsum in the missal's faces: jagged capitals over a
// book hand, a Lombardic drop cap, a woodcut of a circle in an arch, and a
// note.
fn example() {
	let red = text_style("missal_hand", #{ size: 24.0, color: "#9b2318" });
	let body = text_style("missal_hand", #{ size: 24.0 });
	body.paragraph.align = "justify";
	let notes = text_style("missal_italic", #{ size: 18.0 });
	let arch = new_path().move_to(vec2(-100, 100)).line_to(vec2(-100, 0))
		.cubic_to(vec2(-100, -55), vec2(-55, -100), vec2(0, -100)).cubic_to(vec2(55, -100), vec2(100, -55), vec2(100, 0))
		.line_to(vec2(100, 100)).close();
	let tile = new_canvas();
	tile.add(new_rectangle(vec2(0, 0), 40, 40), red.style);
	tile.add(new_circle(vec2(0, 0), 12), red.style);
	#{
		flows: #{
			title: "LOREM IPSUM",
			subtitle: "dolor sit amet",
			body: markdown(content("lorem") + "[^1]\n\n" + content("lorem") + "\n\n" + content("lorem") + "\n\n[^1]: Consectetur adipiscing elit."),
			caption: "sed do eiusmod tempor",
		},
		roles: #{
			title: text_style("jagged_caps", #{ size: 70.0 }),
			subtitle: text_style("blackletter", #{ size: 34.0 }),
			body: body, notes: notes, caption: red, folio: red,
			initial: #{ style: red.style, type: #{ glyphset: glyphset("lombardic") } },
			rule: #{ style: red.style },
			woodcut: #{ style: body.style }, arch: #{ style: red.style }, filler: #{ style: red.style },
		},
		art: #{
			woodcut: new_circle(vec2(0, 0), 60),
			arch: arch,
			filler: tile,
		},
	}
}
