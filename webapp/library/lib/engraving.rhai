// Darks as an engraver lays them: shapes massed into solid ink with holes
// left bare (masses, darks, a mezzotint's velvet), shadow sides hatched
// (shade), and water cut at night, level lines laid so close they close
// up black, with the moon's road and whatever else catches the light left
// bare in it. Each gives a canvas of what it draws, to add.
// import "lib/engraving" as engraving;
//
//   let pool = shapes::closed(shapes::ellipse_points(vec2(600, 900), 300, 80, 80));
//   let road = engraving::moon_road(600.0, 840.0, 960.0, 60.0, 7);
//   page.add(engraving::black_water(pool, road, ink));
//   page.add(engraving::mass(rock, shapes::sliver(ridge, 4.0), ink, 1.2));

import "lib/inks" as inks;
import "lib/chance" as chance;
import "lib/shapes" as shapes;

// `outline`, shapes (a path of closed subpaths, each wound clockwise), as
// one mass of solid `ink`, merged where they overlap, with `holes` (a
// path) left bare, as a canvas. gap is how close it's hatched, and so how
// coarse its edge.
fn mass(outline, holes, ink, gap) {
	let c = new_canvas();
	let lines = outline.hatch(gap, #{ angle: [0.6, 0.6 + PI() / 2.0], roughness: gap * 0.4, fill_rule: "nonzero" });
	if !holes.is_empty { lines.erase_inside(holes, #{ fill_rule: "nonzero" }); }
	c.add(lines, new_style(new_brush_style(ink, "Rough Ink", gap / 2.5, #{ min_pressure: 0.8, max_pressure: 0.95, pressure_profile: "constant", color_jitter: 0.04 }), new_handwriting_style()));
	c
}

// A closed shape filled with solid `ink`, as a canvas: hatched close two
// ways and stroked as wide as the gap, so it closes up ragged-edged. gap
// (3 is usual) is how coarse.
fn dark(region, ink, gap) {
	let c = new_canvas();
	c.add(inks::solid(region, gap), inks::fill(ink, gap));
	c
}

// Hatching across `region`, `gap` apart, as region.hatch lays it (o:
// angle, roughness, fill_rule, as hatch takes them), with its lit side
// left bare: o.lit, a vec toward the light, leaves bare what the region
// moved that far covers, so the hatching lies along its shadow side, a
// crescent of it. Gives the path, to add in a pen.
fn shade(region, gap, o) {
	let hatch = o;
	let lit = hatch.remove("lit");
	let lines = region.hatch(gap, hatch);
	if lit != () { lines.erase_inside(region.translated(lit), #{ fill_rule: "nonzero" }); }
	lines
}

// The velvet black of a mezzotint, laid along a shape's hatching, in
// `ink`: for the deepest darks, the voids of arches and the yew.
fn velvet(region, ink, gap) {
	let c = new_canvas();
	c.add(region.hatch(gap, #{ angle: [1.2], roughness: gap * 0.5 }), new_style(new_brush_style(ink, "Mezzotint", gap * 0.9, #{
		min_pressure: 0.7, max_pressure: 0.95, pressure_profile: "constant",
	}), new_handwriting_style()));
	c.add(dark(region, ink, gap * 0.8));
	c
}

// Water as the engraver cuts it at night: level lines `gap` apart across
// `region` (a closed path), wavering a little, laid so close they close
// up black in `ink`; `holes` (a path) left bare: the moon's road, a
// ripple's rim, a reflection. o: gap (2.4), wave (0.8, how far the lines
// waver), weight (2.1, how many times thinner than the gap the lines are
// drawn), seed (0).
fn black_water(region, holes, ink, o) {
	let c = new_canvas();
	let gap = o.gap ?? 2.4;
	let _wave = o.wave ?? 0.8;
	let _s = (o.seed ?? 0) * 1.0;
	let _b = region.bounds();
	let lines = new_path();
	let _n = ((_b.max.x - _b.min.x) / 24.0).to_int() + 2;
	let _y = _b.min.y + gap * 0.5;
	while _y < _b.max.y {
		let pts = (0..=_n).map(|j| {
			let x = _b.min.x - 4.0 + (_b.max.x - _b.min.x + 8.0) * j / _n;
			vec2(x, _y + _wave * (x * 0.031 + _y * 0.17 + _s).sin() + _wave * 0.5 * (x * 0.083 - _y * 0.05).sin())
		});
		lines.append(new_polyline(pts));
		_y += gap;
	}
	lines.erase_outside(region, #{ fill_rule: "nonzero" });
	if !holes.is_empty { lines.erase_inside(holes, #{ fill_rule: "nonzero" }); }
	c.add(lines, new_style(new_brush_style(ink, "Rough Ink", gap / (o.weight ?? 2.1), #{ min_pressure: 0.75, max_pressure: 0.95, pressure_profile: "constant", color_jitter: 0.03 }), new_handwriting_style()));
	c
}

// The moon's road on still water: short level glints in a column under
// x from y0 down to y1, w across far off and wider near, as slivers to
// leave bare in black water. o.split (0): a half-width about x left dark,
// where something standing in the water throws its reflection.
fn moon_road(x, y0, y1, w, seed, o) {
	let split = o.split ?? 0.0;
	let road = new_path();
	let y = y0;
	let k = 0;
	while y < y1 {
		let f = (y - y0) / (y1 - y0);
		let half = w * (0.5 + 0.9 * f) * (0.35 + 0.65 * chance::of(seed, k, 1));
		let mid = x + w * 0.35 * chance::either_way(seed, k, 2);
		let thick = 3.0 + 4.0 * f;
		if split > 0.0 && mid - half < x + split && mid + half > x - split {
			if mid - half < x - split - 6.0 { road.append(shapes::sliver([vec2(mid - half, y), vec2((mid - half + x - split) / 2.0, y + 0.3), vec2(x - split, y)], thick)); }
			if mid + half > x + split + 6.0 { road.append(shapes::sliver([vec2(x + split, y), vec2((mid + half + x + split) / 2.0, y + 0.3), vec2(mid + half, y)], thick)); }
		} else {
			road.append(shapes::sliver([vec2(mid - half, y), vec2(mid, y + 0.3), vec2(mid + half, y)], thick));
		}
		y += 6.0 + 12.0 * f * (0.5 + chance::of(seed, k, 3));
		k += 1;
	}
	road
}
