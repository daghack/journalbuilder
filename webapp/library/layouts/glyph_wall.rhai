// glyph_wall: a wall of glyph text, as a book of the old ones sets its
// pages: the text fills the page round a hole in its middle, the shape of
// what the hole's art draws (four dots at a diamond's corners make a
// diamond), beside a sidebar of art (cartouches, say) down the page.
//
// Flows: "wall".
// Roles: "wall", and a style for each piece of art.
// Art: "hole" (drawn in the middle of the page, the text keeping clear of
// its hull) and "sidebar", if given.
// Options: the page's width and height, its margin, the hole's size, which
// side the sidebar is on ("left" or "right") and its width.

fn options() {
	#{ width: 1100.0, height: 1420.0, margin: 70.0, hole: 440.0, sidebar: "left", sidebar_width: 110.0 }
}

fn page_size(o) {
	#{ width: o.width, height: o.height }
}

fn page(n, info) {
	let o = info.options;
	let gap = 30.0;
	let side = info.art.contains("sidebar");
	let inner = vec2(info.width - 2.0 * o.margin, info.height - 2.0 * o.margin);
	let wall_width = if side { inner.x - o.sidebar_width - gap } else { inner.x };
	let parts = [flow("wall", #{ flex: #{ grow: 1 } })];
	if info.art.contains("hole") {
		parts.push(figure("hole", #{ flex: #{
			position: "absolute", top: (inner.y - o.hole) / 2.0, left: (wall_width - o.hole) / 2.0,
			width: o.hole, height: o.hole, text_wrap: "hull",
		} }));
	}
	let wall = column(parts, #{ flex: #{ grow: 1 } });
	let columns = if side {
		let bar = figure("sidebar", #{ flex: #{ width: o.sidebar_width, shrink: 0 } });
		if o.sidebar == "right" { [wall, bar] } else { [bar, wall] }
	} else {
		[wall]
	};
	row(columns, #{ flex: #{ grow: 1, gap: gap, padding: o.margin } })
}

// A wall of lorem ipsum in the eldritch glyphs, round a diamond with a
// ring in it, beside a column of boxes.
fn example() {
	let wall = text_style("fine_glyphs", #{ size: 26.0 });
	wall.paragraph.align = "justify";
	let hole = new_canvas();
	for k in 0..4 {
		hole.add(new_circle(vec2(0, -200).rotated(k * PI() / 2.0), 3), wall.style);
	}
	hole.add(new_circle(vec2(0, 0), 30), wall.style);
	let sidebar = new_canvas();
	for k in 0..8 {
		sidebar.add(new_rectangle(vec2(0, k * 130), 100, 100), wall.style);
	}
	#{
		flows: #{ wall: content("lorem") + " " + content("lorem") + " " + content("lorem") + " " + content("lorem") },
		roles: #{ wall: wall, hole: #{ style: wall.style }, sidebar: #{ style: wall.style } },
		art: #{ hole: hole, sidebar: sidebar },
	}
}
