// The Undertide's look: tarot cards painted at night, dredged up out of
// the harbour. Each page is one card, a plate in a black-banded frame, its
// numeral in a cartouche at its head and its name in a bar at its foot;
// the leaf it's on rotted by damp at the edges and tide-marked. The
// plates are mostly dark, the lights bare paper: halos and eclipses,
// eyes, flames, foam. Inks: a blue-black, indigo and teal, and blood for
// what she meant to be found.

import "lib/inks" as inks;
import "lib/shapes" as shapes;
import "lib/leaves" as leaves;
import "lib/engraving" as engraving;
import "lib/chance" as chance;

fn ink() { "#0a0f17" }
fn indigo() { "#1c2848" }
fn teal() { "#0c5658" }
fn sea() { "#2e7471" }
fn blood() { "#7c140e" }

// A radial gradient from `centre` out `reach`: colours as new_gradient
// takes them, nearest first.
fn glow(colours, centre, reach) { new_gradient(colours, #{ center: centre, radius: reach }) }

// The night's own gradient about a light: sea-teal close in, through
// indigo, to blue-black far off.
fn night_glow(centre, reach) { glow([[0.0, sea()], [0.32, teal()], [0.62, indigo()], [1.0, ink()]], centre, reach) }

// ---- the leaf and the card ----

// A leaf for a card: sea-stained, its edges rotted by damp, two or three
// tide-lines where it lay in the water.
fn leaf(name, seed) { leaf(name, seed, #{}) }
fn leaf(name, seed, o) {
	leaves::leaf(name, seed, #{
		ink: ink(), stains: 3, tea: [38, 66, 58], stain_size: [150, 110], stain_strength: [0.1, 0.08],
		fox: [44, 70, 62], foxing: 90, foxing_margin: 30, tide: 3, tide_ink: "rgba(30, 70, 72, 0.18)",
		burn: 0.45, char: "#1b2829", brown: "rgba(34, 58, 56, 0.4)", brown_width: 16.0, rim: "#26393a",
	} + o)
}

// The leaf as a page, to add to the journal entry.
fn page(leaf) { leaves::bind(leaf, "") }

// A rectangle from (x0, y0) to (x1, y1), its corners rounded `r`, as
// points round it, clockwise.
fn rounded_points(x0, y0, x1, y1, r) {
	let pts = [];
	pts += shapes::arc_points(vec2(x1 - r, y0 + r), r, -PI() / 2.0, 0.0, 6);
	pts += shapes::arc_points(vec2(x1 - r, y1 - r), r, 0.0, PI() / 2.0, 6);
	pts += shapes::arc_points(vec2(x0 + r, y1 - r), r, PI() / 2.0, PI(), 6);
	pts += shapes::arc_points(vec2(x0 + r, y0 + r), r, PI(), PI() * 1.5, 6);
	pts
}
fn rounded(x0, y0, x1, y1, r) { shapes::closed(rounded_points(x0, y0, x1, y1, r)) }

// The card's geometry: its edge, the band, the picture and the name bar.
fn card_box() {
	#{ x0: 56.0, y0: 56.0, x1: 1144.0, y1: 1544.0, band: 20.0, head0: 84.0, head1: 132.0, px0: 88.0, py0: 144.0, px1: 1112.0, py1: 1438.0, bar0: 1452.0, bar1: 1516.0 }
}

// The picture's area, a closed path.
fn picture() {
	let b = card_box();
	rounded(b.px0, b.py0, b.px1, b.py1, 14.0)
}

// Everything outside the picture, as a hole to leave bare: the leaf's
// whole size, less the picture (wound the other way). Give it to masses
// and erase hatching inside it, so nothing runs over the frame's bars.
fn outside() {
	let b = card_box();
	let pts = rounded_points(b.px0, b.py0, b.px1, b.py1, 14.0);
	let back = [];
	for k in 0..pts.len() { back.push(pts[pts.len() - 1 - k]); }
	new_path().append(shapes::closed([vec2(-50, -50), vec2(1250, -50), vec2(1250, 1650), vec2(-50, 1650)])).append(new_polyline(back, #{ closed: true }))
}

// `text` in plain capitals, its letters spaced `track` apart besides their
// own widths (a printed card's lettering), centred on `at`, in `hand`.
fn spaced(text, at, hand, track) {
	let c = new_canvas();
	let widths = [];
	let total = 0.0;
	for ch in text.chars() {
		let w = if ch == ' ' { track * 1.6 } else { write_line(ch.to_string(), vec2(0, 0), hand).bounds().max.x + track };
		widths.push(w);
		total += w;
	}
	let x = at.x - total / 2.0;
	for (ch, k) in text.chars() {
		if ch != ' ' { c.add(write_line(ch.to_string(), vec2(x, at.y), hand)); }
		x += widths[k];
	}
	let b = c.bounds();
	c.translate_by(vec2(0, at.y - (b.min.y + b.max.y) / 2.0));
	c
}

// The card on the leaf: its frame (a black band between two rules,
// rounded at the corners, and black between the picture and its bars),
// its numeral in the bar at its head and its name in the bar at its foot.
// Gives the frame's canvas, added to the leaf; draw the picture inside
// picture().
fn card(leaf, numeral, title) {
	let b = card_box();
	let frame = new_canvas();
	let edge = rounded(b.x0, b.y0, b.x1, b.y1, 30.0);
	let inner = rounded(b.x0 + b.band, b.y0 + b.band, b.x1 - b.band, b.y1 - b.band, 18.0);
	let pic = picture();
	let head = rounded(b.px0 + 300, b.head0, b.px1 - 300, b.head1, 10.0);
	let bar = rounded(b.px0, b.bar0, b.px1, b.bar1, 8.0);
	engraving::mass(frame, edge, inner.copy(), ink(), 1.3);
	engraving::mass(frame, inner, new_path().append(pic.copy()).append(bar.copy()).append(head.copy()), ink(), 1.3);
	frame.add(edge, inks::contour(ink(), 1.6));
	frame.add(pic, inks::detail(ink(), 1.0));
	frame.add(bar, inks::detail(ink(), 1.0));
	frame.add(head, inks::detail(ink(), 1.0));
	frame.add(spaced(numeral, vec2(600, (b.head0 + b.head1) / 2.0), leaves::figures_hand(28.0, ink()), 6.0));
	frame.add(spaced(title, vec2(600, (b.bar0 + b.bar1) / 2.0), leaves::figures_hand(34.0, ink()), 9.0));
	for y in [b.bar0 + 7.0, b.bar1 - 7.0] { frame.add(new_line(vec2(b.px0 + 14, y), vec2(b.px1 - 14, y)), inks::fine(ink(), 0.7)); }
	for y in [b.head0 + 6.0, b.head1 - 6.0] { frame.add(new_line(vec2(b.px0 + 312, y), vec2(b.px1 - 312, y)), inks::fine(ink(), 0.7)); }
	leaf.figures.add(frame);
	frame
}

// ---- the dark ----

// Hatching across `region` (a closed path) `gap` apart at `angle`, with
// `holes` (a path of closed shapes) left bare. Gives the path.
fn hatched(region, holes, gap, angle) { hatched(region, holes, gap, angle, #{}) }
fn hatched(region, holes, gap, angle, o) {
	let lines = region.hatch(gap, #{ angle: [angle], roughness: o.roughness ?? gap * 0.3 });
	if !holes.is_empty { lines.erase_inside(holes, #{ fill_rule: "nonzero" }); }
	lines
}

// An engraver's glow: rings about `centre` from r0 out to r1, `gap` apart,
// clipped to `region` with `holes` left bare, drawn thin and pale close
// in and heavy and black far off, so they close up into night: bands of
// them in pens from `widths` (thinnest first), each band its share of the
// way out, coloured by the night's gradient about the centre. o.wobble
// (0.6), how far each ring wanders. Gives the canvas.
fn glow_rings(region, holes, centre, r0, r1, gap, widths) { glow_rings(region, holes, centre, r0, r1, gap, widths, #{}) }
fn glow_rings(region, holes, centre, r0, r1, gap, widths, o) {
	let c = new_canvas();
	let colour = o.colour ?? night_glow(centre, r1);
	let bands = widths.len();
	let n = ((r1 - r0) / gap).floor().to_int();
	let wob = o.wobble ?? 0.6;
	let seed = o.seed ?? 1;
	for band in 0..bands {
		let rings = new_path();
		for k in 0..n {
			if (k * bands) / n != band { continue; }
			let r = r0 + k * gap;
			let pts = [];
			let steps = max(24, (r * 0.25).floor().to_int());
			for j in 0..=steps {
				let a = 2.0 * PI() * j / steps + k * 2.39996;
				let rr = r + wob * (a * 3.0 + k * 1.7 + seed).sin() + wob * 0.6 * (a * 7.0 + k).sin();
				pts.push(centre + shapes::polar(a) * rr);
			}
			rings.append(new_polyline(pts));
		}
		rings.erase_outside(region, #{ fill_rule: "nonzero" });
		if !holes.is_empty { rings.erase_inside(holes, #{ fill_rule: "nonzero" }); }
		c.add(rings, new_style(new_brush_style(colour, "Ink Pen", widths[band], #{ min_pressure: 0.55, max_pressure: 0.9, pressure_profile: "constant", color_jitter: 0.04 }), inks::hand(1, 0.0, 0.0)));
	}
	c
}

// A flame's tongue: from `base` along `way`, `len` long and `w` wide at
// its root, swaying `sway` (a fraction of its length) as it goes, and
// drawn `lift` (a vec, a fraction of its length) more the further out, as
// flames rise. A closed path.
fn tongue(base, way, len, w, sway, seed) { tongue(base, way, len, w, sway, seed, vec2(0, 0)) }
fn tongue(base, way, len, w, sway, seed, lift) {
	let across = vec2(-way.y, way.x);
	let mid = [];
	for j in 0..=10 {
		let t = j / 10.0;
		let s = sway * len * ((t * 2.6 + seed * 0.7).sin() * t);
		mid.push(base + way * (len * t) + across * s + lift * (len * t * t));
	}
	let widths = [];
	for j in 0..=10 {
		let t = j / 10.0;
		widths.push(w * ((1.0 - t) ** 0.8) * (0.6 + 0.4 * (t * PI()).sin()) + 0.6);
	}
	shapes::shape(shapes::tube(mid, widths))
}

// Small four-pointed stars, holes to leave bare in a night: `count` of
// them inside `area` (a closed path), clear of `avoid`, picked by seed,
// mostly tiny. Gives the path.
fn star_holes(area, avoid, count, seed) {
	let b = area.bounds();
	let stars = new_path();
	let k = 0;
	let tries = 0;
	while k < count && tries < count * 8 {
		tries += 1;
		let p = vec2(b.min.x + (b.max.x - b.min.x) * chance::of(seed, tries, 1), b.min.y + (b.max.y - b.min.y) * chance::of(seed, tries, 2));
		let dot = new_circle(p, 1.0);
		let inside = !dot.copy().erase_outside(area).is_empty;
		let clear = avoid.is_empty || !dot.copy().erase_inside(avoid, #{ fill_rule: "nonzero" }).is_empty;
		if !inside || !clear { continue; }
		let big = chance::of(seed, tries, 3);
		let r = if big > 0.93 { 4.2 } else if big > 0.75 { 2.4 } else { 1.3 };
		if r > 3.0 {
			stars.append(new_star(p, r * 1.9, r * 0.45, 4));
		} else {
			stars.append(new_circle(p, r));
		}
		k += 1;
	}
	stars
}
