// Marks set round shapes, and staffs: where a shape's corners are and
// which way is out from each (corners), places spaced along its edges
// (on_edges), each to put a glyph, a terminal or a word at; and glyphs
// strung on a stem, as beads on a rod (staff).
// import "lib/marks" as marks;
//   let octagon = new_polygon(vec2(600, 800), 200, 8);
//   for m in marks::corners(octagon) {
//       page.add(new_canvas().add(set.glyph("a", #{ position: m.at + m.out * 40, scale: 50 }), ink));
//   }
//   page.add(marks::staff(vec2(100, 900), vec2(100, 500), set.glyphs("staff"), ink, #{ ends: "ring" }));

// The unit vec `v` points, or `fallback` if it hasn't a length.
fn way_of(v, fallback) {
	if v.length() < 0.000001 { fallback } else { v.normalized() }
}

// The points of one subpath, a closed one's last left off where it's back
// at its first.
fn subpath_points(sub) {
	let pts = sub.points;
	if pts.len() > 2 && (pts[pts.len() - 1] - pts[0]).length() < 0.001 {
		pts.pop();
	}
	pts
}

// The corners of `path`, subpath by subpath, each once, as #{ at, out,
// angle }: where it is; the unit vec away from the shape there, halfway
// between its two edges and turned away from the subpath's middle; and
// out's angle, to turn a glyph by (out.angle() + PI() / 2 stands it on
// the shape, its foot toward it). An open subpath's ends are corners too,
// out along its line.
fn corners(path) {
	let all = [];
	for sub in path.subpaths() {
		let pts = subpath_points(sub);
		let n = pts.len();
		if n == 0 { continue; }
		let middle = sub.bounds().center;
		let closed = n > 2 && sub.to_string().contains("Z");
		for k in 0..n {
			let at = pts[k];
			let before = if k > 0 { pts[k - 1] } else if closed { pts[n - 1] } else { () };
			let after = if k < n - 1 { pts[k + 1] } else if closed { pts[0] } else { () };
			let out = if before == () && after == () {
				way_of(at - middle, vec2(0, -1))
			} else if before == () {
				way_of(at - after, vec2(0, -1))
			} else if after == () {
				way_of(at - before, vec2(0, -1))
			} else {
				let e1 = way_of(at - before, vec2(1, 0));
				let e2 = way_of(after - at, vec2(1, 0));
				let bisector = way_of(e1 - e2, vec2(e1.y, -e1.x));
				if bisector.dot(at - middle) < 0.0 { -bisector } else { bisector }
			};
			all.push(#{ at: at, out: out, angle: out.angle() });
		}
	}
	all
}

// Places spaced along the edges of `path` between its corners, `count` to
// an edge, evenly (none at the corners), as #{ at, out, angle }: out is
// the edge's side away from the subpath's middle.
fn on_edges(path, count) {
	let all = [];
	for sub in path.subpaths() {
		let pts = subpath_points(sub);
		let n = pts.len();
		if n < 2 { continue; }
		let middle = sub.bounds().center;
		let closed = n > 2 && sub.to_string().contains("Z");
		let edges = if closed { n } else { n - 1 };
		for k in 0..edges {
			let a = pts[k];
			let b = pts[(k + 1) % n];
			let along = way_of(b - a, vec2(1, 0));
			let side = vec2(along.y, -along.x);
			let mid = (a + b) / 2.0;
			let out = if side.dot(mid - middle) < 0.0 { -side } else { side };
			for j in 1..=count {
				let at = a + (b - a) * (j * 1.0 / (count + 1));
				all.push(#{ at: at, out: out, angle: out.angle() });
			}
		}
	}
	all
}

// A staff: `glyphs` (an array of glyphs, as glyphset.glyphs gives them,
// spaces left out) strung evenly on a stem from `from` to `to`, each
// turned to run along it, the stem broken round each, in `style`. A
// canvas. o: size (the glyphs' size, 0 for nine tenths of the room each
// has), gap (2, room on the stem round each glyph), ends ("none"; "ring",
// a ring at each end; "bar", a bar across each; "dot", a dot), end_size
// (a third of size), glyph_style (style).
fn staff(from, to, glyphs, style, o) {
	let o = #{ size: 0, gap: 2.0, ends: "none", end_size: 0, glyph_style: style } + o;
	let glyphs = glyphs.filter(|g| !g.is_blank);
	let length = (to - from).length();
	if length <= 0.0 { throw "marks::staff: the stem should have some length"; }
	let along = (to - from) / length;
	let _from = from;
	let _along = along;
	let n = glyphs.len();
	let room = length / max(n, 1);
	// By default the glyph reaching furthest along the stem, turned to it,
	// fills nine tenths of its room, and the rest are scaled as it is.
	let widest = 0.0;
	for g in glyphs {
		let t = g.copy();
		t.scale = 1.0;
		t.rotation = along.angle();
		t.position = vec2(0, 0);
		let reach = t.path().points.map(|p| p.dot(_along));
		if reach.len() > 0 {
			widest = max(widest, reach.reduce(|a, b| max(a, b), reach[0]) - reach.reduce(|a, b| min(a, b), reach[0]));
		}
	}
	let size = if o.size > 0 { o.size } else if widest > 0.0 { room * 0.9 / widest } else { room * 0.9 };
	let end_size = if o.end_size > 0 { o.end_size } else { size * widest / 3.0 };
	if end_size <= 0.0 { end_size = size / 3.0; }
	let c = new_canvas();
	let stem = new_path();
	let last = 0.0;
	for k in 0..n {
		let g = glyphs[k].copy();
		g.scale = size;
		g.rotation = along.angle();
		let place = room * (k + 0.5);
		g.position = from + along * place;
		// How far along the stem the glyph reaches, each way: centred on
		// its place by that.
		let reach = g.path().points.map(|p| (p - _from).dot(_along));
		let lo = place;
		let hi = place;
		if reach.len() > 0 {
			lo = reach.reduce(|a, b| min(a, b), reach[0]);
			hi = reach.reduce(|a, b| max(a, b), reach[0]);
			let shift = place - (lo + hi) / 2.0;
			g.position = g.position + along * shift;
			lo += shift;
			hi += shift;
		}
		if lo - o.gap > last { stem.append(new_line(from + along * last, from + along * (lo - o.gap))); }
		last = hi + o.gap;
		c.add(g, o.glyph_style);
	}
	if last < length { stem.append(new_line(from + along * last, to)); }
	c.add(stem, style);
	let across = vec2(-along.y, along.x);
	for end in [[from, -along], [to, along]] {
		let at = end[0] + end[1] * (if o.ends == "ring" { end_size } else { 0.0 });
		if o.ends == "ring" {
			c.add(new_circle(at, end_size), style);
		} else if o.ends == "bar" {
			c.add(new_line(at - across * end_size, at + across * end_size), style);
		} else if o.ends == "dot" {
			c.add(new_circle(at, end_size / 2.0).flood(style));
		} else if o.ends != "none" {
			throw `marks::staff: 'ends' should be "none", "ring", "bar" or "dot", got "${o.ends}"`;
		}
	}
	c
}
