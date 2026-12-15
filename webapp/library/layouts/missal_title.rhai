// missal_title: a missal's front matter, on landscape pages framed by
// strips of rosettes above and below and fleurons up the sides: a title
// page, its title in display capitals over an ornament and a subtitle, the
// imprint at its foot; then a dedication and the contents, if given, each
// a page in the same frame.
//
// Flows: "title"; "subtitle", "imprint", "dedication" and "contents"
// (lines broken with "\n"), if given.
// Roles: "title", "subtitle", "imprint", "dedication", "contents",
// "heading" (over the contents), and a style for each piece of art.
// Art: "strip" (the motif of the bands above and below) and "side" (up the
// sides); "ornament" (under the title), if given.
// Options: the page's width and height, its margin, the bands' breadths,
// and the contents' heading.

fn options() {
	#{ width: 1400.0, height: 1100.0, margin: 60.0, strip: 64.0, side: 44.0, contents_heading: "Contents" }
}

fn page_size(o) {
	#{ width: o.width, height: o.height }
}

fn left_on(name, info) {
	name in info.flows && info.flows[name] > 0
}

fn framed(inside, o) {
	column([
		band("strip", #{ flex: #{ height: o.strip, shrink: 0 } }),
		row([
			band("side", #{ flex: #{ width: o.side, shrink: 0 } }),
			column(inside, #{ flex: #{ grow: 1, padding: [30, 60], justify: "center" } }),
			band("side", #{ flex: #{ width: o.side, shrink: 0 } }),
		], #{ flex: #{ grow: 1, margin: [14, 0] } }),
		band("strip", #{ flex: #{ height: o.strip, shrink: 0 } }),
	], #{ flex: #{ grow: 1, padding: o.margin } })
}

fn page(n, info) {
	let o = info.options;
	let inside = [];
	let centred = #{ align: "center" };
	if left_on("title", info) {
		inside.push(flow("title", #{ flex: #{ height: 200, shrink: 0 }, paragraph: #{ align: "center", valign: "center", fit: true } }));
		if info.art.contains("ornament") {
			inside.push(figure("ornament", #{ flex: #{ height: 120, shrink: 0, margin: [10, "30%"] } }));
		}
		if "subtitle" in info.flows {
			inside.push(flow("subtitle", #{ flex: #{ shrink: 0, margin: [16, 0] }, paragraph: centred }));
		}
		if "imprint" in info.flows {
			inside.push(spacer(#{ flex: #{ height: 40, shrink: 0 } }));
			inside.push(flow("imprint", #{ flex: #{ shrink: 0 }, paragraph: centred }));
		}
	} else if left_on("dedication", info) {
		inside.push(flow("dedication", #{ flex: #{ margin: [0, "12%"] }, paragraph: centred }));
	} else {
		inside.push(label(o.contents_heading, #{ role: "heading", flex: #{ shrink: 0, margin: [0, 0, 24, 0] }, paragraph: centred }));
		inside.push(flow("contents", #{ flex: #{ margin: [0, "16%"] } }));
	}
	framed(inside, o)
}

// Front matter of lorem ipsum in the missal's faces, framed by rings and
// diamonds.
fn example() {
	let red = text_style("missal_hand", #{ size: 30.0, color: "#9b2318" });
	let ink = text_style("missal_hand", #{ size: 28.0 });
	let rosette = new_canvas();
	rosette.add(new_circle(vec2(0, 0), 20), red.style);
	rosette.add(new_circle(vec2(0, 0), 6), red.style);
	#{
		flows: #{
			title: "LOREM IPSUM",
			subtitle: "dolor sit amet, consectetur adipiscing",
			imprint: "sed do eiusmod tempor",
			dedication: content("lorem"),
			contents: "I. Lorem ipsum\nII. Dolor sit amet\nIII. Consectetur",
		},
		roles: #{
			title: text_style("jagged_caps", #{ size: 120.0 }),
			subtitle: text_style("blackletter", #{ size: 40.0 }),
			imprint: red, dedication: ink, contents: ink,
			heading: text_style("jagged_caps", #{ size: 54.0 }),
			strip: #{ style: red.style }, side: #{ style: ink.style }, ornament: #{ style: red.style },
		},
		art: #{
			strip: rosette,
			side: new_path().move_to(vec2(0, -20)).line_to(vec2(10, 0)).line_to(vec2(0, 20)).line_to(vec2(-10, 0)).close(),
			ornament: new_polygon(vec2(0, 0), 50, 8, #{ step: 3 }),
		},
	}
}
