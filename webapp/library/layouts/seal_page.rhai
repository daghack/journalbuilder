// seal_page: a seal and its words, as a book of the old ones sets them: the
// seal over the upper page, a line of glyphs under it, the text in a block
// below, and a row of art (cartouches, say) at the foot. Text too long for
// the page goes on over pages of the block alone.
//
// Flows: "text"; "caption" (the line under the seal), if given.
// Roles: "text", "caption", and a style for each piece of art.
// Art: "seal"; "foot", if given.
// Options: the page's width and height, its margin, the seal's share of
// the page's height, and the foot's height.

fn options() {
	#{ width: 1100.0, height: 1420.0, margin: 90.0, seal: 0.48, foot: 90.0 }
}

fn page_size(o) {
	#{ width: o.width, height: o.height }
}

fn page(n, info) {
	let o = info.options;
	let parts = [];
	if n == 0 {
		parts.push(figure("seal", #{ flex: #{ height: (info.height - 2.0 * o.margin) * o.seal, shrink: 0, margin: [0, 0, 24, 0] } }));
		if "caption" in info.flows {
			parts.push(flow("caption", #{ flex: #{ shrink: 0, margin: [0, 0, 24, 0] }, paragraph: #{ align: "center" } }));
		}
	}
	parts.push(flow("text", #{ flex: #{ grow: 1, margin: [0, "6%"] } }));
	if info.art.contains("foot") {
		parts.push(figure("foot", #{ flex: #{ height: o.foot, shrink: 0, margin: [16, "8%", 0, "8%"] } }));
	}
	column(parts, #{ flex: #{ grow: 1, padding: o.margin } })
}

// A seal of nested polygons over a block of lorem ipsum in the eldritch
// glyphs, a line of the display hand between them, and boxes at the foot.
fn example() {
	let text = text_style("fine_glyphs", #{ size: 26.0 });
	text.paragraph.align = "justify";
	let foot = new_canvas();
	for k in 0..6 {
		foot.add(new_rectangle(vec2(k * 120, 0), 90, 90), text.style);
	}
	#{
		flows: #{ text: content("lorem") + " " + content("lorem"), caption: "lorem ipsum" },
		roles: #{ text: text, caption: text_style("eldritch_display", #{ size: 60.0 }), seal: #{ style: text.style }, foot: #{ style: text.style } },
		art: #{ seal: new_polygon(vec2(0, 0), 200, 9, #{ step: 4 }), foot: foot },
	}
}
