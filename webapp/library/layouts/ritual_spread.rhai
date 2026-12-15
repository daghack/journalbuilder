// ritual_spread: a rite over two facing pages, as a book of rites sets one.
// The left page opens with the rite's name beside an ornamental bar; under
// it the components and the notes run down the left column, and the rite
// down the right, with a column of liturgy glyphs at its head; a roundel
// sits at the foot of the left column, the text wrapping round it, and a
// column the text leaves short ends in ornament. The right page is the
// rite's diagram, framed, its name at the foot. A rite too long for its
// page goes on after the diagram, over pages of the same two columns.
//
// Flows: "title" and "diagram_title"; "components", "notes" and "rite",
// each under a heading, any of them left out; "liturgy", glyphs (in a
// liturgy glyphset), if given.
// Roles: "title", "heading" (the columns' headings), "components",
// "notes", "rite", "liturgy", "diagram_title", "folio", and a style for
// each piece of art.
// Art: "bar" (the motif of the bar beside the title) and "diagram"; and
// "roundel" (wrapped round), "frame" (round the diagram page) and "filler"
// (ending a short column), if given.
// Options: the page's width and height, its margin, the gap between the
// columns, the headings' words, the liturgy column's width, the roundel's
// size, and whether pages are numbered.

fn options() {
	#{
		width: 1200.0, height: 1200.0, margin: 80.0, gap: 44.0,
		headings: #{ components: "Components", notes: "Notes", rite: "Rite", liturgy: "Liturgy" },
		liturgy_width: 170.0, roundel: 300.0, folios: true,
	}
}

fn page_size(o) {
	#{ width: o.width, height: o.height }
}

fn heading(text) {
	label(text, #{ role: "heading", flex: #{ margin: [10, 0, 6, 0] } })
}

// A flow that, if the journal gives a filler, ends in it.
fn body(name, info) {
	let o = #{ flex: #{ grow: 1 } };
	if info.art.contains("filler") {
		o.filler = "filler";
	}
	flow(name, o)
}

fn left_on(name, info) {
	name in info.flows && info.flows[name] > 0
}

fn folio(n) {
	label(roman(n + 1), #{ role: "folio", flex: #{ height: 40, shrink: 0 }, paragraph: #{ align: "center" } })
}

// The columns of the rite: what's left of the components and notes on the
// left, and of the rite on the right.
fn columns(n, info) {
	let o = info.options;
	let left = [];
	for name in ["components", "notes"] {
		if left_on(name, info) {
			left.push(heading(o.headings[name]));
			left.push(flow(name, #{ flex: #{ shrink: 1 } }));
		}
	}
	if n == 0 && info.art.contains("roundel") {
		left.push(spacer(#{ flex: #{ grow: 1 } }));
		left.push(figure("roundel", #{ flex: #{ position: "absolute", bottom: 0, left: 0, width: o.roundel, height: o.roundel, text_wrap: "hull" } }));
	} else {
		left.push(spacer(#{ flex: #{ grow: 1 } }));
	}
	let right = [];
	if left_on("rite", info) {
		right.push(heading(o.headings.rite));
		right.push(body("rite", info));
	}
	let rite = column(right, #{ flex: #{ grow: 1 } });
	let parts = [column(left, #{ flex: #{ grow: 1 } }), rite];
	if n == 0 && left_on("liturgy", info) {
		parts.push(column([
			heading(o.headings.liturgy),
			flow("liturgy", #{ flex: #{ grow: 1 }, paragraph: #{ align: "center" } }),
		], #{ flex: #{ width: o.liturgy_width, shrink: 0 } }));
	}
	row(parts, #{ flex: #{ grow: 1, gap: o.gap } })
}

fn page(n, info) {
	let o = info.options;
	let parts = [];
	if n == 1 {
		// The diagram, framed, its name at the foot. (An absolute box is
		// laid over the whole page inside the margin.)
		if info.art.contains("frame") {
			parts.push(figure("frame", #{ flex: #{ text_wrap: "none", position: "absolute", top: o.margin, left: o.margin, right: o.margin, bottom: o.margin } }));
		}
		parts.push(figure("diagram", #{ flex: #{ grow: 1, margin: [o.margin * 0.6, o.margin * 0.6, 10, o.margin * 0.6] } }));
		parts.push(flow("diagram_title", #{ flex: #{ height: 90, shrink: 0, margin: [0, "20%", o.margin * 0.3, "20%"] }, paragraph: #{ align: "center", valign: "center", fit: true } }));
		return column(parts, #{ flex: #{ grow: 1, padding: o.margin } });
	}
	if n == 0 {
		parts.push(row([
			flow("title", #{ paragraph: #{ valign: "center" } }),
			band("bar", #{ flex: #{ grow: 1, height: 50, margin: [0, 0, 0, 18], align_self: "center" } }),
		], #{ flex: #{ height: 100, shrink: 0, margin: [0, 0, 16, 0] } }));
	}
	parts.push(columns(n, info));
	if o.folios {
		parts.push(folio(n));
	}
	column(parts, #{ flex: #{ grow: 1, padding: [o.margin, o.margin, o.margin * 0.5, o.margin] } })
}

// A rite of lorem ipsum in the library's styles: blackletter heads, a
// hand for the text, liturgy glyphs in blue, a roundel and a diagram of
// nested polygons.
fn example() {
	let ink = text_style("plain_hand", #{ size: 22.0 });
	let red = text_style("plain_hand", #{ size: 22.0, color: "#9b2318" });
	let gold = text_style("plain_hand", #{ color: "#b8892c" });
	let liturgy = text_style("lang_liturgy", #{ size: 54.0 });
	liturgy.paragraph.line_height = 1.3;
	let rite = ink;
	rite.paragraph.align = "justify";
	#{
		flows: #{
			title: "Lorem Ipsum",
			components: "dolor sit amet\nconsectetur\nadipiscing elit\nsed do eiusmod",
			notes: content("lorem"),
			rite: content("lorem") + "\n\n" + content("lorem"),
			liturgy: "rse\nmhn\nuov\nxgl\nrhv",
			diagram_title: "Tempor Incididunt",
		},
		roles: #{
			title: text_style("blackletter", #{ size: 64.0 }),
			heading: text_style("blackletter", #{ size: 30.0, color: "#9b2318" }),
			components: ink, notes: ink, rite: rite, liturgy: liturgy,
			diagram_title: text_style("blackletter", #{ size: 54.0 }),
			folio: red,
			bar: #{ style: ink.style }, frame: #{ style: ink.style }, roundel: #{ style: gold.style },
			diagram: #{ style: gold.style }, filler: #{ style: red.style },
		},
		art: #{
			bar: new_path().move_to(vec2(0, -20)).line_to(vec2(12, 0)).line_to(vec2(0, 20)).line_to(vec2(-12, 0)).close(),
			diagram: new_polygon(vec2(0, 0), 300, 7, #{ step: 3 }),
			roundel: new_circle(vec2(0, 0), 100),
			frame: new_rectangle(vec2(0, 0), 100, 100),
			filler: new_path().move_to(vec2(-30, 0)).line_to(vec2(30, 0)).move_to(vec2(0, -8)).line_to(vec2(8, 0)).line_to(vec2(0, 8)).line_to(vec2(-8, 0)).close(),
		},
	}
}
