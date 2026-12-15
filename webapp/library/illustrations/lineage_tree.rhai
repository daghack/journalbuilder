// lineage_tree: a Graph drawn as a lineage, a family tree or a line of
// teachers: each way from a parent to a child (A -> B), laid out by
// graph::tree, generations in rows down the canvas (or across it, by
// direction), each place its name, wrapped at name_width and centred, and
// each parent joined to its children by a line down, across and down. A
// way written both ways (A -- B) is drawn dashed, a doubtful descent, and a
// second parent's way, or one back up the tree, is drawn as the others
// are. A way's text is set beside the line down to its child. Each root
// (a place with no parent) has an asterisk over its name when root_mark,
// mark_size across.
//
// Its styles are TextStyles, a style source's, each drawn whole:
// name_style writes the names (marked-up text), text_style the ways'
// texts, line_style draws the lines and mark_style the roots' marks.
// Unwired, they're near-black and red ink pens, the names in plain at
// name_size and the texts at text_size, centred.
//
// The tree is centred across the canvas, width by height, and scaled down
// to fit it if it needs more room. gap is the room between neighbours in a
// generation, level_gap between generations, dash a dashed line's dashes.

fn options() {
	#{
		width: 1000.0, height: 1200.0, direction: "down", gap: 16.0, level_gap: 34.0,
		name_width: 110.0, name_size: 15.0, text_size: 12.0, padding: 5.0,
		dash: 5.0, root_mark: true, mark_size: 22.0,
	}
}

fn inputs(o) {
	#{ graph: "Graph", name_style: "TextStyle", text_style: "TextStyle", line_style: "TextStyle", mark_style: "TextStyle" }
}

fn fallbacks(o) {
	let ink = "#2b1d12";
	let red = "#9b2318";
	let _hand = new_handwriting_style();
	let steady = |color, width| new_style(new_brush_style(color, "Ink Pen", #{ brush_size: width, min_pressure: 0.5, max_pressure: 0.9, pressure_profile: "constant" }), _hand);
	let plain = glyphset("plain");
	let centred = new_paragraph_style(#{ align: "center" });
	#{
		name_style: #{ style: steady.call(ink, 1.4), type: new_type_style(plain, o.name_size), paragraph: centred },
		text_style: #{ style: steady.call(red, 1.1), type: new_type_style(plain, o.text_size), paragraph: centred },
		line_style: #{ style: steady.call(ink, 1.0) },
		mark_style: #{ style: steady.call(red, 1.0) },
	}
}

// A canvas moved so what's on it is centred on (0, 0).
fn lineage_centred(c) {
	let b = c.bounds();
	c.translate_by(vec2(-b.center.x, -b.center.y))
}

// A root's mark: an asterisk of eight arms, each a petal narrow at the
// middle and round at its end.
fn lineage_mark(at, size) {
	let mark = new_path();
	let r = size / 2.0;
	for k in 0..8 {
		let d = vec2(0, -1).rotated(k.to_float() * PI() / 4.0);
		let side = vec2(-d.y, d.x) * (r * 0.16);
		mark.append(new_polyline([at + d * (r * 0.2), at + d * (r * 0.7) + side, at + d * r, at + d * (r * 0.7) - side], #{ closed: true }));
	}
	mark
}

fn render(o, i) {
	let g = i.graph;
	if !(o.direction in ["down", "up", "right", "left"]) {
		throw `lineage_tree: 'direction' should be down, up, right or left, got ${o.direction}`;
	}
	let has_parent = [];
	for k in 0..g.nodes.len() { has_parent.push(false); }
	for e in g.edges { has_parent[e.to] = true; }
	// Each name about (0, 0), its box's size; a root's box has room
	// above for its mark.
	let names = [];
	let sizes = [];
	let lift = if o.root_mark { o.mark_size * 1.3 } else { 0.0 };
	for k in 0..g.nodes.len() {
		let name = lineage_centred(write_block(markdown(g.nodes[k].name), vec2(0, 0), o.name_width, i.name_style).canvas);
		let b = name.bounds();
		let extra = if has_parent[k] { 0.0 } else { lift };
		names.push(name);
		sizes.push([b.width + 2.0 * o.padding, b.height + 2.0 * o.padding + extra]);
	}
	let laid = graph::tree(g, sizes, #{ gap: o.gap, level_gap: o.level_gap, direction: o.direction });
	let tree = new_canvas();
	for k in 0..g.nodes.len() {
		let at = vec2(laid.points[k][0], laid.points[k][1]);
		if has_parent[k] {
			tree.add(names[k].translate_by(at));
		} else {
			tree.add(names[k].translate_by(at + vec2(0, lift / 2.0)));
			if o.root_mark {
				let mark = lineage_mark(at - vec2(0, sizes[k][1] / 2.0 - o.mark_size / 2.0), o.mark_size);
				tree.add(mark.flood(i.mark_style.style)).add(mark, i.mark_style.style);
			}
		}
	}
	for edge in laid.edges {
		let points = [];
		for p in edge.points { points.push(vec2(p[0], p[1])); }
		let line = new_polyline(points);
		let way = g.edges[edge.index];
		if !way.directed {
			line = line.dashed(o.dash, o.dash * 0.8);
		}
		tree.add(line, i.line_style.style);
		if way.text != "" {
			let text = write_block(markdown(way.text), vec2(0, 0), o.name_width, i.text_style).canvas;
			let b = text.bounds();
			let last = points[points.len() - 1];
			let before = points[points.len() - 2];
			let middle = (last + before) / 2.0;
			tree.add(text.translate_by(middle + vec2(o.padding - b.min.x, -b.center.y)));
		}
	}
	// Centred across the canvas; scaled down if it's too big.
	let shrink = min(1.0, min(o.width / max(laid.size[0], 1.0), o.height / max(laid.size[1], 1.0)));
	if shrink < 1.0 {
		tree.scale_by(vec2(shrink, shrink));
	}
	tree.translate_by(vec2((o.width - laid.size[0] * shrink) / 2.0, 0))
}

fn example() {
	#{
		graph: graph::parse("Catherine of Dalbrook -> Marcus the Bloody\nCatherine of Dalbrook -> Everard the Kind\n"
			+ "Marcus the Bloody -> Lennart of the Fens\nMarcus the Bloody -> Alys the Younger\nEverard the Kind -> Ronan the Pale\n"
			+ "The Solemn Strider -> Veloria of Ewell\nVeloria of Ewell -> Ronan the Pale\nVeloria of Ewell -- Dennira the Pyre"),
	}
}
