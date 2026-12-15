// Maps drawn as old engraved maps are: a coast roughened from a few
// points, rivers that wind, dashed borders, ranges of mountains and woods
// of trees from the map_marks glyphset, drawn farthest first so the nearer
// cover the farther, towns, pointers off the map's edge, a compass rose and
// labels. Each takes its pens and text in o: pen (the lines; near-black
// ink), fine (mountains' shading and the coast's second line), text (text
// settings for names: plain, near-black).
// import "lib/map" as map;
//   let land = map::coast([vec2(100, 80), vec2(500, 60), vec2(520, 400), vec2(90, 380)], #{ seed: 3 });
//   page.add(land, pen).add(map::mountains([vec2(160, 200), vec2(420, 160)], #{ seed: 1 }));

import "lib/chance" as chance;

// The pens and text the rest draw with, over what o gives.
fn pens(o) {
	let _ink = o.ink ?? "#2b1d12";
	let _hand = new_handwriting_style();
	let steady = |width| new_style(new_brush_style(_ink, "Ink Pen", #{ brush_size: width, min_pressure: 0.6, max_pressure: 0.9, pressure_profile: "constant" }), _hand);
	#{
		pen: o.pen ?? steady.call(1.3),
		fine: o.fine ?? steady.call(0.7),
		text: o.text ?? #{ style: steady.call(1.1), type: new_type_style(glyphset("plain"), 18.0) },
	}
}

// A coastline through `points`, roughened: each span split at its middle,
// over and over (o.detail times, 5), the middle moved aside by up to
// o.rough (0.3) of half the span's length, then a smooth curve through
// what's left; a path. With o.double, a second line follows it that far
// outside (inside, below 0): draw it with the fine pen, as the sea's edge.
// o: closed (true: back round to the first point), detail, rough, seed (0),
// double (0, none).
fn coast(points, o) {
	let o = #{ closed: true, detail: 5, rough: 0.3, seed: 0, double: 0.0 } + o;
	let pts = points;
	let k = 0;
	for level in 0..o.detail {
		let next = [];
		let n = pts.len();
		let spans = if o.closed { n } else { n - 1 };
		for i in 0..spans {
			let a = pts[i];
			let b = pts[(i + 1) % n];
			next.push(a);
			let d = b - a;
			k += 1;
			next.push((a + b) * 0.5 + vec2(-d.y, d.x) * (chance::either_way(o.seed, k, level) * o.rough * 0.5));
		}
		if !o.closed { next.push(pts[n - 1]); }
		pts = next;
	}
	new_curve(pts, #{ closed: o.closed })
}

// The coast's second line, d outside it (inside, below 0): its outline
// grown by d, for a closed coast; an open one's band's far side.
fn shore(coast, d) {
	let grown = coast.copy().offset(d.abs());
	if d < 0.0 { grown = coast.copy().offset(d); }
	grown
}

// A river from points' first to its last, winding: the curve through them
// swung from side to side, the swings o.step (11) apart along it, up to
// o.wind (1.2) of a step aside, unevenly by o.seed; held still at its ends.
// A path.
fn river(points, o) {
	let o = #{ step: 11.0, wind: 1.2, seed: 0 } + o;
	let base = new_curve(points);
	let total = base.length();
	let n = max((total / o.step).to_int(), 2);
	let pts = [];
	let phase = chance::of(o.seed, 0, 0) * 6.283;
	let turn = phase;
	for i in 0..=n {
		let at = base.point_at(total * i / n);
		let side = vec2(-at.angle.sin(), at.angle.cos());
		// A swing that wanders: each step turns it on a little unevenly.
		turn += 1.25 + 0.7 * chance::either_way(o.seed, i, 1);
		let ease = min(1.0, min(i, n - i) / 2.0);
		pts.push(at.position + side * (turn.sin() * o.step * o.wind * ease));
	}
	new_curve(pts)
}

// A border through `points`, dashed: o.dash (7) long, o.gap (5) apart,
// along a smooth curve through them when o.curved (false), else straight
// from each to the next. A path.
fn border(points, o) {
	let o = #{ dash: 7.0, gap: 5.0, curved: false } + o;
	let line = if o.curved { new_curve(points) } else { new_polyline(points) };
	line.dashed(o.dash, o.gap, #{ fit: true })
}

// Glyphs of map_marks, #{ name, at, size } each (size: a glyph unit,
// about a mountain's or a tree's height, half a compass across), drawn
// in order, each covering the lines of those before it that its mask
// covers, and o.halo (a fifth of its size) round it: put the farthest
// first. Lines in o.pen, shading in o.fine, crowns laid flat in o.pen. A
// canvas.
fn marks(placed, o) {
	let p = pens(o);
	let glyphs = o.glyphs ?? glyphset("map_marks");
	let drawn = [];
	let n = 0;
	for m in placed {
		let variants = glyphs.variants(m.name);
		let g = variants[(chance::of(o.seed ?? 0, n, 7) * variants.len()).floor().to_int() % variants.len()];
		n += 1;
		g.scale = m.size * 2.0;
		g.position = m.at;
		let parts = g.parts();
		let mask = parts.remove("mask");
		if mask != () {
			mask.offset(o.halo ?? (m.size * 0.2));
			let mb = mask.bounds();
			for d in drawn {
				let b = d.bounds;
				if b.max.x < mb.min.x || b.min.x > mb.max.x || b.max.y < mb.min.y || b.min.y > mb.max.y { continue; }
				for name in d.parts.keys() {
					if name.starts_with("fill") {
						d.parts[name].subtract(mask);
					} else {
						d.parts[name].erase_inside(mask);
					}
				}
			}
		}
		let bounds = if mask != () { mask.bounds() } else { g.path().bounds() };
		drawn.push(#{ parts: parts, bounds: bounds });
	}
	let c = new_canvas();
	for d in drawn {
		let styles = #{};
		for name in d.parts.keys() {
			styles[name] = if name == "hatch" { p.fine } else { p.pen };
		}
		c.add(d.parts, styles);
	}
	c
}

// A range of mountains along `points` (its ridge, a smooth curve through
// them): o.size's two heights ([34, 56]) between them, about o.spacing
// (0.7) of the tallest apart, strewn o.band (24) either side of the ridge,
// drawn farthest first. o.names picks among glyphs (mountain, mountain,
// peak). A canvas.
fn mountains(points, o) {
	let o = #{ size: [34.0, 56.0], spacing: 0.7, band: 24.0, seed: 0, names: ["mountain", "mountain", "peak"] } + o;
	let ridge = if points.len() > 2 { new_curve(points) } else { new_polyline(points) };
	let total = ridge.length();
	let n = max((total / (o.size[1] * o.spacing)).to_int(), 1);
	let placed = [];
	for i in 0..n {
		let at = ridge.point_at(total * (i + 0.5 + 0.3 * chance::either_way(o.seed, i, 1)) / n);
		let side = vec2(-at.angle.sin(), at.angle.cos());
		let size = chance::between(o.seed, i, 2, o.size[0], o.size[1]);
		let name = o.names[(chance::of(o.seed, i, 3) * o.names.len()).floor().to_int() % o.names.len()];
		placed.push(#{ name: name, at: at.position + side * (o.band * chance::either_way(o.seed, i, 4)), size: size });
	}
	placed.sort(|a, b| if a.at.y < b.at.y { -1 } else if a.at.y > b.at.y { 1 } else { 0 });
	marks(placed, o)
}

// A wood: trees filling the closed shape `region`, o.size (13) tall,
// about o.spacing (0.75) of that apart on a shaken grid, drawn back to
// front. o.names picks among glyphs (tree; pine for a pinewood). A canvas.
fn forest(region, o) {
	let o = #{ size: 13.0, spacing: 0.75, seed: 0, names: ["tree"] } + o;
	let b = region.bounds();
	let step = o.size * o.spacing;
	let placed = [];
	let rows = (b.height / step).ceiling().to_int();
	let cols = (b.width / step).ceiling().to_int();
	for j in 0..=rows {
		for i in 0..=cols {
			let k = j * (cols + 1) + i;
			let at = b.min + vec2((i + 0.5 * (j % 2)) * step + chance::either_way(o.seed, k, 0) * step * 0.35, j * step + chance::either_way(o.seed, k, 1) * step * 0.35);
			if region.contains(at) {
				let name = o.names[(chance::of(o.seed, k, 2) * o.names.len()).floor().to_int() % o.names.len()];
				placed.push(#{ name: name, at: at, size: o.size * (0.85 + 0.3 * chance::of(o.seed, k, 3)) });
			}
		}
	}
	placed.sort(|a, b| if a.at.y < b.at.y { -1 } else if a.at.y > b.at.y { 1 } else { 0 });
	marks(placed, o)
}

// lettering: text centred on `at`, in o.text: upright, or set along the path o.along
// (from its start; o.offset off it). A canvas.
fn lettering(text, at, o) {
	let p = pens(o);
	if o.along != () {
		let settings = p.text + #{ offset: o.offset ?? 0.0 };
		return o.along.write_along(text, settings).canvas;
	}
	let c = write_line(text, vec2(0, 0), p.text);
	let b = c.bounds();
	c.translate_by(at - b.center)
}

// A place: a town's mark (o.kind: town, city or castle) at `at`, o.size
// across (18, a castle 32), its name beside it on o.side (right, left,
// above or below). A canvas.
fn town(at, name, o) {
	let o = #{ kind: "town", side: "right" } + o;
	if o.size == () { o.size = if o.kind == "castle" { 32.0 } else { 18.0 }; }
	// A town's ring is 0.6 of a glyph unit across, a castle 1.25.
	let unit = if o.kind == "castle" { o.size / 1.25 } else { o.size / 0.6 };
	let c = marks([#{ name: o.kind, at: at, size: unit }], o);
	if name == "" { return c; }
	let words = lettering(name, vec2(0, 0), o);
	let b = words.bounds();
	let gap = o.size * 0.45;
	let shift = switch o.side {
		"left" => vec2(-gap - b.width / 2.0, 0),
		"above" => vec2(0, -gap - b.height / 2.0),
		"below" => vec2(0, gap + b.height / 2.0),
		_ => vec2(gap + b.width / 2.0, 0),
	};
	c.add(words.translate_by(at + shift))
}

// A pointer off the map's edge: a long diamond at `at` pointing at `angle`
// (0 along +x, the way to where it names), o.size (60) long, the name
// beyond its tail. A canvas.
fn pointer(at, name, angle, o) {
	let o = #{ size: 60.0 } + o;
	let p = pens(o);
	let g = (o.glyphs ?? glyphset("map_marks")).glyph("pointer");
	g.scale = o.size;
	g.position = at;
	// The glyph points along -x.
	g.rotation = angle + PI();
	let parts = g.parts();
	parts.remove("mask");
	let c = new_canvas().add(parts, #{ lines: p.pen });
	let words = lettering(name, vec2(0, 0), o);
	let b = words.bounds();
	let back = vec2(-angle.cos(), -angle.sin());
	let reach = o.size * 0.5 + max(b.width, b.height) * 0.5 * (back.x.abs() * b.width / max(b.width, b.height) + back.y.abs() * b.height / max(b.width, b.height)) + o.size * 0.12;
	c.add(words.translate_by(at + back * reach))
}

// A compass rose at `at`, o.size (80) across, its north letter o.north
// ("N", "" for none) above it. A canvas.
fn compass(at, o) {
	let o = #{ size: 80.0, north: "N" } + o;
	let c = marks([#{ name: "compass", at: at, size: o.size / 2.0 }], o);
	if o.north != "" {
		let words = lettering(o.north, vec2(0, 0), o);
		let b = words.bounds();
		c.add(words.translate_by(at - vec2(0, o.size * 0.5 + b.height * 0.5 + o.size * 0.08)));
	}
	c
}

// Marsh tufts or sea waves (name: marsh or wave, or any of map_marks)
// strewn over the closed shape `region`, o.size (16) across, o.count (12)
// of them, none in o.avoid (a closed path, or ()). A canvas.
fn strew(region, name, o) {
	let o = #{ size: 16.0, count: 12, seed: 0 } + o;
	let b = region.bounds();
	let placed = [];
	let k = 0;
	while placed.len() < o.count && k < o.count * 30 {
		let at = b.min + vec2(chance::of(o.seed, k, 0) * b.width, chance::of(o.seed, k, 1) * b.height);
		k += 1;
		if !region.contains(at) { continue; }
		if o.avoid != () && o.avoid.contains(at) { continue; }
		let _at = at;
		let _near = o.size * 1.6;
		if placed.some(|m| (m.at - _at).length() < _near) { continue; }
		placed.push(#{ name: name, at: at, size: o.size / 1.2 });
	}
	placed.sort(|a, b| if a.at.y < b.at.y { -1 } else if a.at.y > b.at.y { 1 } else { 0 });
	marks(placed, o)
}
