// The Dry Harbor Tide Book.
//
// Dry Harbor is a harbor town six hundred miles from the sea, and every
// night the tide comes in over its meadow anyway: a tide nobody sees, of
// everything that's been forgotten, which reads every name it can and takes
// it. The lamp keeps it back. This is the keeper's tide book, a printed
// leaf for each day, the day's high water and its depth in fathoms in the
// boxes at the head, the keeper's name in the last box washed out every
// time; and over her pages, the hand of the woman who found the book in a
// coat on a hook in the lamp room, who washed up in the meadow with no name
// of her own and is filed at the Lost Property Office as Item 4,019.
//
// The keeper hid a line on each of twelve leaves, each in its own cipher,
// drawn into what she saw that day: a chart of the harbor, a farmer's pig
// pens, hermit crabs in numbered houses, a corn maze, the lost property
// register, gulls on the telegraph wires, footprints out to the bell, the
// bell's tolls, the scarecrows on the hill, the marks on the harbor and the
// lamp's lens, the tide gauge's chart, and a letter pricked through with a
// pin. On the k-th leaf the water stood at k fathoms, and the k-th letter of
// its line is a letter of her name. Each leaf's foot is a line of hers
// turned on as many letters as the water stood.
//
// What the pages share is in lib/dry_harbor (the book: inks, pens, hands,
// the printed leaf), lib/dry_harbor_art (what she draws) and
// lib/dry_harbor_story (the lines, the ciphers and what the pages list);
// checks/dry_harbor solves every cipher from what the pages draw.

import "lib/chance" as chance;
import "lib/dry_harbor" as book;
import "lib/dry_harbor_art" as pics;
import "lib/dry_harbor_story" as story;

// A leaf for the k-th day of the book (from 1): the head filled in from the
// day's tide, `heading` lettered at its top, and the day's line at its
// foot, every letter turned k on. o: ruled (false), stains (1),
// title_size (68), title_y (292).
fn day_leaf(name, k, heading, o) {
	let d = story::days()[k - 1];
	let leaf = book::sheet(name, 100 + k * 7, #{ ruled: o.ruled ?? false, stains: o.stains ?? 1 });
	book::header(leaf, #{ sheet: `${k}`, date: d[0], time: d[1], fathoms: `${k}`, low: d[2], wind: d[3] });
	let t = book::title(heading, vec2(600, o.title_y ?? 292.0), o.title_size ?? 68.0, #{ hatch: true });
	leaf.figures.add(t.canvas);
	leaf.avoid.add_region(t.hole, #{});
	book::foot(leaf, story::caesar(story::feet()[k - 1], k));
	leaf
}

// A name written with its first letter in red and the rest in the
// keeper's sepia, centred on `at`, over one or two lines (split at "/").
fn red_initial(name, at, size) {
	let c = new_canvas();
	let parts = name.split("/");
	for (part, i) in parts {
		let line = new_canvas();
		let text = part;
		text.trim();
		let y = at.y + (i - (parts.len() - 1) / 2.0) * size * 1.15;
		if i == 0 {
			let first = write_line(text.sub_string(0, 1), vec2(0, 0), book::keeper_in(size, book::red()));
			let rest = write_line(text.sub_string(1), vec2(first.bounds().max.x + size * 0.04, 0), book::keeper(size));
			line.add(first).add(rest);
		} else {
			line.add(write_line(text, vec2(0, 0), book::keeper(size)));
		}
		let b = line.bounds();
		c.add(line.translate_by(vec2(at.x - b.center.x, y)));
	}
	c
}

// ---- the chart's marks: each place as a map shows it, about `at`, `s`
// across ----

fn chart_mark(k, at, s, ink) {
	let c = new_canvas();
	let pen = book::line(ink, 1.6);
	let thin = book::hair(ink, 1.0);
	let u = s / 60.0;
	let _at = at;
	let _u = u;
	let p = |x, y| _at + vec2(x, y) * _u;
	if k == 0 {
		// the post office: a front with a flag
		c.add(new_polyline([p.call(-20, 18), p.call(-20, -6), p.call(0, -20), p.call(20, -6), p.call(20, 18)], #{ closed: true }), pen);
		c.add(new_rectangle(p.call(0, 9), 9 * u, 18 * u), thin);
		c.add(new_line(p.call(14, -10), p.call(14, -34)), thin);
		c.add(new_polyline([p.call(14, -34), p.call(28, -30), p.call(14, -26)]), thin);
	}
	if k == 1 {
		// the upper meadow: tufts of grass and a fence
		for x in [-18, 0, 18] {
			c.add(new_polyline([p.call(x - 6, 4), p.call(x - 2, 14)]), thin).add(new_polyline([p.call(x, 2), p.call(x, 14)]), thin).add(new_polyline([p.call(x + 6, 4), p.call(x + 2, 14)]), thin);
		}
		c.add(new_line(p.call(-26, -8), p.call(26, -8)), thin).add(new_line(p.call(-26, -16), p.call(26, -16)), thin);
		for x in [-22, 0, 22] { c.add(new_line(p.call(x, -22), p.call(x, -3)), pen); }
	}
	if k == 2 {
		// the telegraph office: a pole and its wires
		c.add(new_line(p.call(0, 20), p.call(0, -26)), pen).add(new_line(p.call(-12, -20), p.call(12, -20)), pen);
		c.add(new_curve([p.call(-12, -20), p.call(-24, -14), p.call(-34, -16)]), thin).add(new_curve([p.call(12, -20), p.call(24, -14), p.call(34, -16)]), thin);
		c.add(new_rectangle(p.call(-16, 10), 18 * u, 18 * u), thin);
	}
	if k == 3 {
		// the net loft: a tall shed with its net hung out
		c.add(new_polyline([p.call(-16, 20), p.call(-16, -10), p.call(0, -24), p.call(16, -10), p.call(16, 20)], #{ closed: true }), pen);
		let net = new_rectangle(p.call(24, 2), 14 * u, 30 * u);
		c.add(net.hatch(4 * u, #{ angle: [0.8, -0.8] }), thin);
	}
	if k == 4 {
		// anchor field: an anchor
		c.add(new_line(p.call(0, -22), p.call(0, 18)), pen).add(new_line(p.call(-10, -14), p.call(10, -14)), pen);
		c.add(new_circle(p.call(0, -26), 4 * u), thin);
		c.add(new_curve([p.call(-18, 6), p.call(-12, 16), p.call(0, 20), p.call(12, 16), p.call(18, 6)]), pen);
	}
	if k == 5 {
		// main street: three fronts
		for x in [-20, 0, 20] {
			c.add(new_polyline([p.call(x - 9, 16), p.call(x - 9, -4), p.call(x, -14), p.call(x + 9, -4), p.call(x + 9, 16)]), pen);
			c.add(new_rectangle(p.call(x, 4), 5 * u, 6 * u), thin);
		}
	}
	if k == 6 {
		// eel lane: an eel
		let pts = [];
		for j in 0..=16 { pts.push(p.call(-26 + j * 3.4, 6.0 * (j * 0.7).sin())); }
		c.add(new_curve(pts), book::line(ink, 2.6));
		c.add(new_circle(p.call(30, 2), 1.4 * u), thin);
	}
	if k == 7 {
		// the schoolhouse: a house with its bell
		c.add(new_polyline([p.call(-22, 16), p.call(-22, -4), p.call(0, -16), p.call(22, -4), p.call(22, 16)], #{ closed: true }), pen);
		c.add(new_polyline([p.call(-5, -14), p.call(-5, -26), p.call(5, -26), p.call(5, -14)]), thin);
		c.add(new_polyline([p.call(-7, -26), p.call(0, -32), p.call(7, -26)]), thin);
		for x in [-12, 12] { c.add(new_rectangle(p.call(x, 3), 7 * u, 8 * u), thin); }
	}
	if k == 8 {
		// orrin's corn: tufts from above
		for q in [[-14, -8], [10, -12], [-4, 10], [18, 8]] { c.add(pics::corn_above(p.call(q[0], q[1]), 11 * u, q[0] * 7 + q[1]), thin); }
	}
	if k == 9 {
		// north farm: a barn and its silo
		c.add(new_polyline([p.call(-22, 16), p.call(-22, -2), p.call(-14, -14), p.call(0, -18), p.call(14, -14), p.call(22, -2), p.call(22, 16)], #{ closed: true }), pen);
		c.add(new_polyline([p.call(-7, 16), p.call(-7, 2), p.call(7, 2), p.call(7, 16)]), thin).add(new_line(p.call(-7, 2), p.call(7, 16)), thin).add(new_line(p.call(7, 2), p.call(-7, 16)), thin);
		c.add(new_polyline([p.call(26, 16), p.call(26, -16), p.call(34, -16), p.call(34, 16)]), thin).add(new_curve([p.call(26, -16), p.call(30, -22), p.call(34, -16)]), thin);
	}
	if k == 10 {
		// the tide gauge: a staff marked off, standing in water
		c.add(new_rectangle(p.call(0, -4), 8 * u, 44 * u), pen);
		for j in 0..6 { c.add(new_line(p.call(-4, -22 + j * 7), p.call(if j % 2 == 0 { 4 } else { 1 }, -22 + j * 7)), thin); }
		c.add(new_curve([p.call(-22, 14), p.call(-12, 11), p.call(-4, 14)]), thin).add(new_curve([p.call(4, 14), p.call(14, 11), p.call(24, 14)]), thin);
	}
	if k == 11 {
		// hermit lane: a crab in a house
		c.add(new_polyline([p.call(-10, 6), p.call(-10, -10), p.call(0, -18), p.call(10, -10), p.call(10, 6)], #{ closed: true }), pen);
		for x in [-16, -8, 8, 16] { c.add(new_curve([p.call(x * 0.6, 6), p.call(x, 4), p.call(x * 1.25, 14)]), thin); }
		c.add(new_curve([p.call(10, 2), p.call(20, -2), p.call(24, 4)]), thin);
	}
	if k == 12 {
		// the icehouse: a dome sunk in the ground
		let dome = [];
		for j in 0..=12 { let a = PI() + j * PI() / 12.0; dome.push(p.call(22.0 * a.cos(), 12.0 + 26.0 * a.sin())); }
		c.add(new_polyline(dome, #{ closed: true }), pen);
		c.add(new_polyline([p.call(-6, 12), p.call(-6, -2), p.call(6, -2), p.call(6, 12)]), thin);
	}
	if k == 13 {
		// the new church: a spire and its cross
		c.add(new_polyline([p.call(-16, 18), p.call(-16, -2), p.call(16, -2), p.call(16, 18)], #{ closed: true }), pen);
		c.add(new_polyline([p.call(-6, -2), p.call(0, -30), p.call(6, -2)]), pen);
		c.add(new_line(p.call(0, -30), p.call(0, -40)), thin).add(new_line(p.call(-4, -36), p.call(4, -36)), thin);
	}
	if k == 14 {
		// the graveyard: stones, no names
		for q in [[-16, 4], [0, -2], [16, 6]] {
			let pts = [p.call(q[0] - 6, q[1] + 12), p.call(q[0] - 6, q[1] - 4)];
			for j in 0..=6 { let a = PI() + j * PI() / 6.0; pts.push(p.call(q[0] + 6.0 * a.cos(), q[1] - 4 + 6.0 * a.sin())); }
			pts.push(p.call(q[0] + 6, q[1] + 12));
			c.add(new_polyline(pts), pen);
		}
		c.add(new_line(p.call(-26, 18), p.call(26, 18)), thin);
	}
	if k == 15 {
		// scarecrow hill: the hill and one of them
		c.add(new_curve([p.call(-30, 18), p.call(-14, 2), p.call(0, -2), p.call(14, 2), p.call(30, 18)]), pen);
		c.add(new_line(p.call(0, -2), p.call(0, -30)), thin).add(new_line(p.call(-10, -22), p.call(10, -22)), thin);
		c.add(new_circle(p.call(0, -32), 3 * u), thin);
	}
	c
}

// A pen of the pig pens (story::pigpen): its fences about `at`, `s`
// across, and a pig in it if it has one. As a canvas.
fn pen_mark(p, at, s, ink) {
	let c = new_canvas();
	let h = s / 2.0;
	let walls = new_path();
	if p.x {
		let ends = [[vec2(-h, -h), vec2(h, -h)], [vec2(h, -h), vec2(h, h)], [vec2(-h, h), vec2(h, h)], [vec2(-h, -h), vec2(-h, h)]][p.cell];
		walls.append(new_polyline([at + ends[0], at, at + ends[1]]));
	} else {
		let r = p.cell / 3;
		let col = p.cell % 3;
		if r > 0 { walls.append(new_line(at + vec2(-h, -h), at + vec2(h, -h))); }
		if r < 2 { walls.append(new_line(at + vec2(-h, h), at + vec2(h, h))); }
		if col > 0 { walls.append(new_line(at + vec2(-h, -h), at + vec2(-h, h))); }
		if col < 2 { walls.append(new_line(at + vec2(h, -h), at + vec2(h, h))); }
	}
	c.add(walls, book::line(ink, s * 0.045));
	// the fence's posts
	let posts = new_path();
	for sub in walls.subpaths() {
		for q in sub.points_along(4) { posts.append(new_circle(q.position, s * 0.028)); }
	}
	c.add(book::solid(posts, ink, 1.2));
	if p.pig {
		let into = if p.x { [vec2(0, -0.27), vec2(0.27, 0), vec2(0, 0.27), vec2(-0.27, 0)][p.cell] * s } else { vec2(0, 0) };
		c.add(pics::pig_above(at + into, s * 0.36, 0.4, ink));
	}
	c
}

// ==== the pages ====

// ---- the cover: dark cloth, brass corners, the gilt lamp ----

seed(990);
let cover = new_canvas();
let cloth_ink = "#1d3334";
let whole = new_rectangle(vec2(600, 800), 1200, 1600);
cover.add(book::solid(whole, cloth_ink, 5.0));
cover.add(whole.hatch(4.0, #{ angle: [0.0, PI() / 2.0], roughness: 1.5 }), book::hair("#2b4748", 0.7));
let gilt = new_style(new_brush_style(book::paint("gilt"), "Rough Ink", #{ brush_size: 3.0, min_pressure: 0.6, max_pressure: 0.9, pressure_profile: "taper", pressure_wander: 0.2 }), book::hand(1, 0.0, 0.6));
let gilt_fine = new_style(new_brush_style(book::paint("gilt"), "Ink Pen", #{ brush_size: 1.8, min_pressure: 0.6, max_pressure: 0.8, pressure_profile: "constant" }), book::hand(1, 0.0, 0.3));
// a ruled border, stamped
cover.add(new_rectangle(vec2(600, 800), 1060, 1460), gilt_fine).add(new_rectangle(vec2(600, 800), 1036, 1436), gilt_fine);
// brass corners, and their rivets
for q in [[0, 0, 1, 1], [1200, 0, -1, 1], [0, 1600, 1, -1], [1200, 1600, -1, -1]] {
	let o = vec2(q[0], q[1]);
	let tri = new_polyline([o, o + vec2(q[2] * 150, 0), o + vec2(0, q[3] * 150)], #{ closed: true });
	cover.add(book::cover(tri, "gilt", 4.0));
	cover.add(new_line(o + vec2(q[2] * 150, 0), o + vec2(0, q[3] * 150)), book::line("#3a2a10", 2.2));
	cover.add(book::shading(tri, 5.0, 0.4, #{ lit: vec2(q[2] * 30, q[3] * 30) }), book::hair("#5a4018", 0.7));
	cover.add(book::solid(new_circle(o + vec2(q[2] * 42, q[3] * 42), 7.0), "#3a2a10", 2.0));
}
// the words, stamped in gilt
let stamp = |size| #{ style: gilt, type: new_type_style(glyphset("plain"), size, #{ glyph_tracking: 0.22 }), paragraph: new_paragraph_style(#{ layout: "words" }) };
cover.add(book::centred("PORT OF DRY HARBOR", vec2(600, 250), stamp.call(34.0)));
cover.add(book::centred("TIDE BOOK", vec2(600, 340), stamp.call(84.0)));
// the lamp in a ring of rope
let mid = vec2(600, 720);
let rope = new_path();
for k in 0..72 {
	let a = k * 2.0 * PI() / 72.0;
	let d = vec2(a.cos(), a.sin());
	let n = vec2(-d.y, d.x);
	rope.append(new_line(mid + d * 182.0 - n * 6.0, mid + d * 210.0 + n * 6.0));
}
cover.add(rope, gilt_fine);
cover.add(new_circle(mid, 180.0), gilt_fine).add(new_circle(mid, 212.0), gilt_fine);
let tower = new_polyline([mid + vec2(-44, 150), mid + vec2(-28, -40), mid + vec2(28, -40), mid + vec2(44, 150)], #{ closed: true });
cover.add(tower, gilt);
for y in [100.0, 50.0, 0.0] { cover.add(new_line(mid + vec2(-40 + (150 - y) * 0.0, y), mid + vec2(40, y)), gilt_fine); }
cover.add(new_rectangle(mid + vec2(0, -62), 44, 40), gilt);
cover.add(new_curve([mid + vec2(-30, -82), mid + vec2(0, -104), mid + vec2(30, -82)]), gilt);
cover.add(new_line(mid + vec2(-46, -40), mid + vec2(46, -40)), gilt);
for s in [-1.0, 1.0] {
	for b in [-0.22, 0.0, 0.22] {
		let d = vec2(s, b).normalized();
		cover.add(new_line(mid + vec2(0, -62) + d * 40.0, mid + vec2(0, -62) + d * 160.0), gilt_fine);
	}
}
cover.add(new_curve([mid + vec2(-150, 150), mid + vec2(-80, 140), mid + vec2(0, 152), mid + vec2(80, 140), mid + vec2(150, 150)]), gilt_fine);
cover.add(book::centred("No. 7", mid + vec2(0, 262), stamp.call(40.0)));
// the label, pasted on
let label = new_rectangle(vec2(600, 1120), 500, 190);
cover.add(book::cover(label, "paper", 5.0));
cover.add(label, book::hair(book::umber(), 1.2)).add(new_rectangle(vec2(600, 1120), 476, 166), book::printed_line(book::print_ink(), 1.0));
cover.add(book::centred("TIDE BOOK  No. 7", vec2(600, 1072), book::typed(26.0, "#2a2a2a")));
cover.add(book::centred("from the 1st of September", vec2(600, 1118), book::keeper(26.0)));
cover.add(write_line("Kept by", vec2(400, 1172), book::keeper(26.0)));
cover.add(book::smear(vec2(510, 1168), 180.0, 7));
// the salt the tide left, in a line across
let salt = new_style(new_brush_style(book::paint("salt"), "Rough Watercolor", #{ brush_size: 5.0, min_pressure: 0.2, max_pressure: 0.6, pressure_profile: "taper", pressure_wander: 0.5 }), book::hand(1, 0.0, 3.0));
for j in 0..3 {
	let pts = [];
	for k in 0..=30 { pts.push(vec2(-20 + k * 42.0, 1330 + j * 16 + 14.0 * (k * 0.7 + j).sin() + 8.0 * (k * 1.9).cos())); }
	cover.add(new_curve(pts), salt);
}
// a lost property tag, tied on
let tag_at = vec2(870, 1420);
let tag = new_polyline([tag_at + vec2(-120, -60), tag_at + vec2(100, -60), tag_at + vec2(140, 0), tag_at + vec2(100, 60), tag_at + vec2(-120, 60)], #{ closed: true });
let tagc = new_canvas();
tagc.add(book::cover(tag, "card", 4.0));
tagc.add(tag, book::hair(book::umber(), 1.2));
tagc.add(new_circle(tag_at + vec2(104, 0), 12.0), book::line(book::umber(), 2.4));
tagc.add(write_line("LOST PROPERTY  ~  DRY HARBOR", tag_at + vec2(-108, -36), book::type_hand(12.0, "#2a2a2a")));
tagc.add(write_line("ITEM No. 4,020", tag_at + vec2(-108, -6), book::typed(20.0, "#2a2a2a")));
tagc.add(write_line("lamp room, coat on the hook", tag_at + vec2(-108, 28), book::keeper(17.0)));
tagc.rotate_around(tag_at, -0.18);
cover.add(tagc);
cover.add(new_curve([tag_at + vec2(100, -18), tag_at + vec2(160, -80), tag_at + vec2(240, -60), vec2(1210, 1300)]), book::line("#c8b88a", 2.0));
let page = new_page(#{ name: "cover", size: vec2(1200, 1600) });
page.add(cover);
journal_entry.add(page);

// ---- the flyleaf ----

seed(991);
let leaf = book::sheet("flyleaf", 991, #{ form: false, ruled: false, stains: 2 });
let ink = book::sepia();
// her bookplate
let plate = new_canvas();
let pbox = new_rectangle(vec2(320, 330), 440, 300);
plate.add(book::cover(pbox, "paper", 5.0));
plate.add(pbox, book::printed_line(book::print_ink(), 2.0)).add(new_rectangle(vec2(320, 330), 412, 272), book::printed_line(book::print_ink(), 0.9));
plate.add(book::centred("EX LIBRIS", vec2(380, 236), book::type_hand(26.0, book::print_ink())));
let lh = pics::lighthouse(vec2(180, 460), 190.0, book::print_ink(), #{});
plate.add(lh.canvas);
plate.add(book::smear(vec2(270, 330), 190.0, 3));
plate.add(new_line(vec2(260, 352), vec2(500, 352)), book::printed_line(book::print_ink(), 0.9));
plate.add(write_line("KEEPER OF THE LIGHT", vec2(262, 390), book::type_hand(14.0, book::print_ink())));
plate.add(write_line("DRY HARBOR", vec2(310, 420), book::type_hand(14.0, book::print_ink())));
plate.rotate_around(vec2(320, 330), -0.02);
book::place(leaf, plate, 14.0);
// the sign at the edge of town
let sign = new_canvas();
let board = new_rectangle(vec2(850, 330), 470, 250);
sign.add(new_rectangle(vec2(700, 520), 18, 180), book::line(ink, 1.6)).add(new_rectangle(vec2(1000, 520), 18, 180), book::line(ink, 1.6));
sign.add(book::tint(board, book::corn_tint(), #{ gap: 14.0 }));
for y in [270.0, 330.0, 390.0] { sign.add(new_line(vec2(616, y), vec2(1084, y)), book::hair(book::umber(), 1.0)); }
sign.add(board, book::sketch(ink, 2.0));
let paint_hand = book::capitals(19.0, ink);
sign.add(book::centred("WELCOME TO", vec2(850, 236), paint_hand));
sign.add(book::centred("DRY HARBOR", vec2(850, 286), book::capitals(40.0, book::red())));
sign.add(book::centred("POP. 312  ~  ELEV. 2,140 FT.", vec2(850, 340), paint_hand));
sign.add(book::centred("611 MILES TO THE SEA", vec2(850, 380), paint_hand));
sign.add(book::centred("PLEASE MIND THE TIDE", vec2(850, 425), book::capitals(21.0, book::red())));
book::place(leaf, sign, 14.0);
// her rules
let rules_title = book::title("RULES OF THE LAMP", vec2(600, 700), 56.0, #{ hatch: true });
leaf.figures.add(rules_title.canvas);
leaf.avoid.add_region(rules_title.hole, #{});
let rule_lines = ["1. Mind the tide.", "2. Never answer the bell.", "3. Don't count the gulls out loud.", "4. If a scarecrow has your coat, let it keep it.", "5. Write nothing plain you can't afford to lose."];
for (r, i) in rule_lines { leaf.figures.add(write_line(r, vec2(170, 800 + i * 52), book::keeper(30.0))); }
leaf.avoid.add_region(new_rectangle(vec2(600, 880), 1000, 290), #{});
// the finder's note
let found = book::jot(leaf, "Found this in the pocket of the coat on the hook in the lamp room. Nobody in town will say whose it was. Wil at the post office (81) says there has never been a keeper here but me. I have never been a keeper. The coat fits me.", vec2(120, 1080), 640, book::finder(27.0), #{ turn: -0.015 });
leaf.figures.add(write_line("~ 4,019", vec2(520, found.bottom + 20.0), book::finder(30.0)));
// her own tag, pinned
let tag_at = vec2(950, 1190);
let tag = new_polyline([tag_at + vec2(-130, -80), tag_at + vec2(110, -80), tag_at + vec2(150, 0), tag_at + vec2(110, 80), tag_at + vec2(-130, 80)], #{ closed: true });
let tagc = new_canvas();
tagc.add(book::cover(tag, "card", 4.0));
tagc.add(tag, book::hair(book::umber(), 1.2));
tagc.add(new_circle(tag_at + vec2(114, 0), 12.0), book::line(book::umber(), 2.4));
tagc.add(write_line("LOST PROPERTY  ~  DRY HARBOR", tag_at + vec2(-118, -52), book::type_hand(12.0, "#2a2a2a")));
tagc.add(write_line("ITEM No. 4,019", tag_at + vec2(-118, -20), book::typed(22.0, "#2a2a2a")));
tagc.add(write_line("a woman, no name", tag_at + vec2(-118, 18), book::keeper(19.0)));
tagc.add(write_line("the meadow, low water", tag_at + vec2(-118, 50), book::keeper(19.0)));
tagc.rotate_around(tag_at, 0.12);
leaf.over.add(tagc).add(book::pin(tag_at + vec2(-100, -60), book::red()));
// the child's
let pip = new_canvas();
let crayon = book::crayon_pen(book::crayon(), 5.0);
pip.add(new_polyline([vec2(915, 1500), vec2(938, 1370), vec2(982, 1370), vec2(1005, 1500)], #{ closed: true }), crayon);
for y in [1400.0, 1440.0, 1480.0] { pip.add(new_line(vec2(925 + (1500 - y) * 0.02, y), vec2(995 - (1500 - y) * 0.02, y)), crayon); }
pip.add(new_rectangle(vec2(960, 1348), 40, 40), crayon);
pip.add(new_polyline([vec2(936, 1328), vec2(960, 1306), vec2(984, 1328)]), crayon);
for a in [PI() - 0.25, PI(), PI() + 0.25, -0.25, 0.0, 0.25] { pip.add(new_line(vec2(960, 1348) + vec2(a.cos(), a.sin()) * 36.0, vec2(960, 1348) + vec2(a.cos(), a.sin()) * 90.0), crayon); }
pip.add(write_line("HI P", vec2(1030, 1470), book::pip(44.0)));
leaf.figures.add(pip);
// a line in her marks
let marks_hand = #{
	style: new_style(new_brush_style("#1c0e06", "Rough Ink", #{ brush_size: 1.8, min_pressure: 0.5, max_pressure: 0.85, pressure_profile: "taper" }), new_handwriting_style(#{ glyph_rotation_jitter: 0.03, baseline_wander: 2.0 })),
	type: new_type_style(glyphset("dry_harbor_marks"), 30.0, #{ glyph_tracking: 0.12 }),
	paragraph: new_paragraph_style(#{ layout: "words" }),
};
leaf.figures.add(write_line("IF FOUND RETURN TO THE LAMP", vec2(120, 1530), marks_hand));
journal_entry.add(book::bind(leaf));

// ---- sheet 1: the harbor at high water, a chart ----

seed(1001);
let leaf = day_leaf("chart", 1, "AT HIGH WATER", #{});
let ink = book::sepia();
let middle = vec2(600, 880);
let places = story::places();
let names = ["Post/Office", "Upper/Meadow", "Telegraph/Office", "Net Loft", "Anchor/Field", "Main/Street", "Eel Lane", "School-/house", "Orrin's/Corn", "North/Farm", "Tide/Gauge", "Hermit/Lane", "Icehouse", "New/Church", "Graveyard", "Scarecrow/Hill"];
let chart = new_canvas();
// the compass ring: sixteen points and the quarter-points between
let ring = new_circle(middle, 410.0);
chart.add(ring, book::line(ink, 2.2));
chart.add(new_circle(middle, 398.0), book::hair(ink, 1.0));
let ticks = new_path();
for j in 0..64 {
	let a = -PI() / 2.0 + j * PI() / 32.0;
	let d = vec2(a.cos(), a.sin());
	let long = if j % 4 == 0 { 22.0 } else if j % 2 == 0 { 13.0 } else { 7.0 };
	ticks.append(new_line(middle + d * 398.0, middle + d * (398.0 - long)));
}
chart.add(ticks, book::hair(ink, 1.1));
for q in [["N", -PI() / 2.0], ["E", 0.0], ["S", PI() / 2.0], ["W", PI()]] {
	let d = vec2(q[1].cos(), q[1].sin());
	chart.add(write_at(q[0], middle + d * 436.0, book::capitals(28.0, ink)));
}
// the water: lined round every island, as charts line a coast
let land = [];
for k in 0..16 {
	let a = -PI() / 2.0 + k * PI() / 8.0;
	let at = middle + vec2(a.cos(), a.sin()) * 300.0;
	let blob = [];
	for j in 0..14 {
		let t = j * 2.0 * PI() / 14.0;
		let r = 40.0 + 6.0 * chance::either_way(1001, k * 20 + j, 1);
		blob.push(at + vec2(t.cos() * r * 1.1, t.sin() * r * 0.95 + 10.0));
	}
	land.push(new_curve(blob, #{ closed: true }));
}
let lamp_land = new_circle(middle, 70.0);
let shore = new_path();
for l in land { shore.append(l); }
shore.append(lamp_land);
let water = new_canvas();
for (gap, j) in [9.0, 19.0, 31.0] {
	let lines = shore.copy().offset(gap, #{ join: "round", fill_rule: "nonzero" });
	lines.erase_inside(new_rectangle(middle, 3000, 3000).subtract(new_circle(middle, 396.0)), #{ fill_rule: "evenodd" });
	water.add(lines, book::hair(book::print_ink(), 1.1 - j * 0.25));
}
let sea = new_circle(middle, 396.0);
sea.subtract(shore.copy().offset(4.0, #{ join: "round", fill_rule: "nonzero" }));
chart.add(water);
for (l, k) in land {
	chart.add(book::tint(l, book::grass_tint(), #{ gap: 14.0 }));
	chart.add(l, book::sketch(ink, 1.4));
	let a = -PI() / 2.0 + k * PI() / 8.0;
	let at = middle + vec2(a.cos(), a.sin()) * 300.0;
	chart.add(chart_mark(k, at - vec2(0, 4), 50.0, ink));
	chart.add(red_initial(names[k], at + vec2(0, if names[k].contains("/") { 56.0 } else { 44.0 }), 22.0));
}
// the lamp, from above, its beam on the post office, turning sunwise
chart.add(book::tint(lamp_land, book::grass_tint(), #{ gap: 14.0 }));
chart.add(lamp_land, book::sketch(ink, 1.4));
let beam = new_polyline([middle, middle + vec2(-48, -190), middle + vec2(48, -190)], #{ closed: true });
beam.subtract(new_circle(middle, 30.0));
chart.add(book::tint(beam.copy(), book::lamp_tint(), #{ gap: 10.0, inset: 4.0 }));
chart.add(book::shading(beam.copy(), 7.0, 0.0, #{}), book::hair(book::umber(), 0.6));
chart.add(new_circle(middle, 26.0), book::line(ink, 1.8)).add(new_circle(middle, 15.0), book::line(ink, 1.4));
chart.add(book::cover(new_circle(middle, 13.0), "lamp", 3.0));
let turn = [];
for j in 0..=20 { let a = -PI() / 2.0 + 0.5 + j * 1.2 / 20.0; turn.push(middle + vec2(a.cos(), a.sin()) * 110.0); }
chart.add(new_curve(turn), book::line(book::red(), 1.6));
chart.add(book::arrow(turn[18], turn[20], 0.0, book::line(book::red(), 1.6)));
leaf.figures.add(chart);
leaf.avoid.add_region(new_circle(middle, 460.0), #{});
// her notes
book::jot(leaf, "From the gallery, at the top of the tide.", vec2(60, 382), 250, book::keeper(24.0), #{ turn: -0.04 });
book::jot(leaf, "Sixteen points, and the water round every place on them.", vec2(890, 382), 270, book::keeper(24.0), #{ turn: 0.03 });
book::jot(leaf, "The lamp names them as it goes round, from the north, sunwise, and the tide listens. I wrote the first of every name in red, so that it hears them first.", vec2(70, 1330), 1060, book::keeper(27.0), #{});
leaf.figures.add(book::arrow(vec2(790, 1300), vec2(690, 1188), 0.2, book::line(book::red(), 1.6)));
journal_entry.add(book::bind(leaf));

// ---- sheet 2: Abernathy's pigs, and the pens he keeps them in ----

seed(1002);
let leaf = day_leaf("pigs", 2, "THE PIG PENS", #{});
let ink = book::sepia();
let key = new_canvas();
let cell = 64.0;
// the pens as he built them: two yards of nine and two of four, the
// second of each with a pig in every pen, every pen lettered
for yard in 0..4 {
	let x = yard % 2;
	let o = vec2(130 + x * 270, if yard < 2 { 420.0 } else { 700.0 });
	let fence = new_path();
	let mid = o + vec2(cell * 1.5, cell * 1.5);
	if yard < 2 {
		for j in 1..3 {
			fence.append(new_line(o + vec2(j * cell, 0), o + vec2(j * cell, 3 * cell)));
			fence.append(new_line(o + vec2(0, j * cell), o + vec2(3 * cell, j * cell)));
		}
	} else {
		fence.append(new_line(mid - vec2(cell * 1.3, cell * 1.3), mid + vec2(cell * 1.3, cell * 1.3)));
		fence.append(new_line(mid + vec2(-cell * 1.3, cell * 1.3), mid + vec2(cell * 1.3, -cell * 1.3)));
	}
	key.add(fence, book::line(ink, 2.6));
	let posts = new_path();
	for sub in fence.subpaths() { for q in sub.points_along(7) { posts.append(new_circle(q.position, 2.4)); } }
	key.add(book::solid(posts, ink, 1.2));
	let pig = x == 1;
	let count = if yard < 2 { 9 } else { 4 };
	for n in 0..count {
		let at = if yard < 2 { o + vec2((n % 3) * cell + cell / 2.0, (n / 3) * cell + cell / 2.0) } else { mid + [vec2(0, -1), vec2(1, 0), vec2(0, 1), vec2(-1, 0)][n] * cell * 0.62 };
		let p = #{ x: yard >= 2, cell: n, pig: pig };
		let ch = story::pen_letter(p);
		let label_at = if pig { at + vec2(-cell * 0.22, -cell * 0.2) } else { at };
		key.add(write_at(ch.to_string(), label_at, book::capitals(if pig { 19.0 } else { 26.0 }, book::red())));
		if pig { key.add(pics::pig_above(at + vec2(cell * 0.08, cell * 0.14), 26.0, 0.3 + n * 0.7, ink)); }
	}
}
leaf.figures.add(key);
leaf.avoid.add_hull(key, #{ margin: 14.0 });
book::jot(leaf, "His pens, as he built them. The second lot have pigs in.", vec2(130, 912), 520, book::keeper(24.0), #{});
// Duchess
let sow = pics::pig(vec2(900, 830), 380.0, true, ink);
book::place(leaf, sow, 12.0);
book::jot(leaf, "Duchess. Abernathy's best sow. Reads nothing; minds nothing; the tide goes round her.", vec2(720, 400), 400, book::keeper(25.0), #{ turn: 0.02 });
book::jot(leaf, "He says a pig is the only thing in Dry Harbor it has never once taken, because a pig won't learn its letters, and a thing you can't read you can't forget.", vec2(700, 862), 440, book::keeper(24.0), #{});
// what she wrote in pens
let said = story::words(story::lines()[1]);
let rows = [[said[0], said[1]], [said[2], said[3]]];
let s = 70.0;
let message = new_canvas();
for (row, r) in rows {
	let count = row[0].len() + row[1].len();
	let width = count * s * 1.25 + s * 0.9;
	let x = 600.0 - width / 2.0 + s * 0.6;
	for (w, i) in row {
		for ch in w.chars() {
			message.add(pen_mark(story::pigpen(ch), vec2(x, 1140 + r * 150), s, ink));
			x += s * 1.25;
		}
		x += s * 0.9;
	}
}
leaf.figures.add(message);
leaf.avoid.add_hull(message, #{ margin: 10.0 });
book::jot(leaf, "Where the tide can't read it:", vec2(120, 1010), 600, book::keeper(28.0), #{ turn: -0.02 });
journal_entry.add(book::bind(leaf));

// ---- sheet 3: hermit lane ----

seed(1003);
let leaf = day_leaf("hermits", 3, "HERMIT LANE", #{});
let ink = book::sepia();
let kinds = ["kettle", "skep", "boot", "phonebox", "birdhouse", "barrel", "outhouse", "teapot", "mailbox", "watering_can", "bucket", "lantern", "drum", "churn", "doghouse", "tophat", "can"];
let tints = [book::slate_tint(), book::rust_tint(), book::sea_tint(), book::brick_tint(), book::corn_tint()];
let said = story::bare(story::lines()[2]);
let lane = new_canvas();
// the dry bed they walk along, back and forth down the page
let bed = new_path();
for r in 0..3 {
	let y = 640.0 + r * 300.0;
	bed.append(new_curve([vec2(70, y + 40), vec2(400, y + 26), vec2(800, y + 46), vec2(1130, y + 34)]));
}
lane.add(bed, book::hair(book::umber(), 1.1));
let pebbles = new_path();
for k in 0..120 {
	let r = k % 3;
	let x = 80.0 + 1040.0 * chance::of(1003, k, 1);
	pebbles.append(new_ellipse(vec2(x, 640.0 + r * 300.0 + 50.0 + 26.0 * chance::of(1003, k, 2)), 3.0 + 3.0 * chance::of(1003, k, 3), 2.0 + 1.5 * chance::of(1003, k, 4)));
}
lane.add(pebbles, book::hair(book::umber(), 0.9));
for (ch, i) in said.chars() {
	let r = if i < 6 { 0 } else if i < 12 { 1 } else { 2 };
	let j = if r == 0 { i } else if r == 1 { i - 6 } else { i - 12 };
	let back = r == 1;
	let x = if back { 1040.0 - j * 180.0 } else { 160.0 + j * 180.0 };
	let at = vec2(x, 650.0 + r * 300.0 + if j % 2 == 0 { 0.0 } else { 18.0 });
	lane.add(pics::hermit(at, 104.0, back, kinds[i], `${story::number(ch)}`, book::keeper(21.0), ink, #{ tint: tints[i % 5] }));
}
leaf.figures.add(lane);
leaf.avoid.add_hull(lane, #{ margin: 8.0 });
leaf.figures.add(book::arrow(vec2(1120, 690), vec2(1130, 900), -0.5, book::line(book::red(), 1.6)));
leaf.figures.add(book::arrow(vec2(80, 990), vec2(70, 1200), 0.5, book::line(book::red(), 1.6)));
book::jot(leaf, "At low water, down the dry bed, in a line, always in the same order. Each takes a new house every tide, and every house has its number on.", vec2(90, 370), 1020, book::keeper(26.0), #{});
book::jot(leaf, "Seventeen. The same seventeen numbers every night, whatever houses they are wearing. The order is the point.", vec2(110, 1335), 640, book::keeper(26.0), #{ turn: -0.015 });
book::jot(leaf, "Numbers are only letters that have learnt to count.", vec2(800, 1350), 320, book::keeper(24.0), #{ turn: 0.04 });
journal_entry.add(book::bind(leaf));

// ---- sheet 4: Orrin's corn ----

seed(1004);
let leaf = day_leaf("corn", 4, "ORRIN'S CORN", #{ stains: 0 });
let ink = book::sepia();
let cm = story::corn_maze();
let m = cm.m;
let way = cm.way;
let size = cm.size;
let cols = cm.cols;
let corn = new_canvas();
let walls = m.walls(#{ thick: 18.0 });
corn.add(book::tint(walls, book::grass_tint(), #{ gap: 9.0, inset: 2.0 }));
let tufts = new_path();
for (cl, c) in m.cells {
	for s in 0..4 {
		let side = cl.sides[s];
		if cl.open[s] || (side.to >= 0 && side.to < c) { continue; }
		for t in [0.0, 0.34, 0.67] { tufts.append(pics::corn_above(side.a + (side.b - side.a) * t, 10.0, c * 13 + s * 3 + (t * 3.0).floor().to_int())); }
	}
}
corn.add(tufts, book::hair(book::umber(), 1.0));
corn.add(walls, book::hair(ink, 0.9));
// the well at the middle, and the gate
let well = m.cells[60].centre;
corn.add(new_circle(well, 18.0), book::line(ink, 1.8)).add(book::solid(new_circle(well, 11.0), ink, 2.0));
corn.add(write_at("GATE", m.cells[115].centre + vec2(0, size * 0.85), book::capitals(20.0, ink)));
// her letters along the way, and others in the blind ways
let n = way.len();
let lettered = cm.lettered;
let red = book::capitals(28.0, book::red());
for (c, i) in lettered { corn.add(write_at(cm.letters.sub_string(i, 1), m.cells[c].centre, red)); }
for (c, i) in cm.decoys { corn.add(write_at(cm.decoy_letters.sub_string(i, 1), m.cells[c].centre, red)); }
// what swims in it: a fin in the way, its wake behind it
let fin_at = ();
for i in (n / 3)..n { if !lettered.contains(way[i]) { fin_at = m.cells[way[i]].centre; break; } }
let fin = pics::fin(fin_at + vec2(0, 14), 40.0, true);
corn.add(book::cover(fin.copy().offset(5.0), "paper", 3.0));
corn.add(book::tint(fin.copy(), book::slate_tint(), #{ gap: 6.0, inset: 2.0 }));
corn.add(fin, book::line(ink, 1.6));
for j in 1..4 { corn.add(new_curve([fin_at + vec2(14 + j * 9, 14 - j * 3), fin_at + vec2(22 + j * 12, 16), fin_at + vec2(14 + j * 9, 18 + j * 3)]), book::hair(book::print_ink(), 0.9)); }
leaf.figures.add(corn);
leaf.avoid.add_region(new_rectangle(vec2(600, 380 + cols * size / 2.0), cols * size + 30, cols * size + 60), #{});
book::jot(leaf, "He plants it in a maze, so whatever comes in with the tide can't find its way out again.", vec2(90, 1230), 560, book::keeper(25.0), #{});
book::jot(leaf, "Go in at the gate and walk to the well, reading as you go. Don't stop and don't go back.", vec2(690, 1240), 400, book::keeper(25.0), #{ turn: 0.02 });
journal_entry.add(book::bind(leaf));

// ---- sheet 5: the lost property register ----

seed(1005);
let leaf = day_leaf("register", 5, "LOST PROPERTY", #{});
let ink = book::sepia();
let ledger = new_canvas();
let card = new_rectangle(vec2(600, 860), 1040, 940);
ledger.add(book::cover(card, "paper", 5.0));
ledger.add(card, book::hair(book::umber(), 1.0));
let printed = "rgba(47, 47, 47, 0.85)";
ledger.add(book::centred("LOST PROPERTY OFFICE   ~   DRY HARBOR", vec2(600, 425), book::type_hand(22.0, printed)));
ledger.add(book::centred("REGISTER OF ARTICLES LEFT BY THE TIDE", vec2(600, 455), book::type_hand(15.0, printed)));
let cols = [[90.0, "No."], [205.0, "ARTICLE"], [640.0, "WHERE FOUND"], [900.0, "FMS."], [985.0, "CLAIMED BY"]];
let rules = new_path();
rules.append(new_line(vec2(90, 478), vec2(1110, 478)));
rules.append(new_line(vec2(90, 510), vec2(1110, 510)));
for q in cols {
	ledger.add(write_line(q[1], vec2(q[0] + 10, 498), book::type_hand(13.0, printed)));
	if q[0] > 90.0 { rules.append(new_line(vec2(q[0], 478), vec2(q[0], 1320))); }
}
let rows = story::register();
for (row, i) in rows {
	let y = 510.0 + (i + 1) * 40.0;
	rules.append(new_line(vec2(90, y), vec2(1110, y)));
	let base = y - 12.0;
	ledger.add(write_line(`${3971 + i}`.sub_string(0, 1) + "," + `${3971 + i}`.sub_string(1), vec2(100, base), book::typed(18.0, printed)));
	ledger.add(write_line(row[0], vec2(215, base), book::typed(18.0, printed)));
	ledger.add(write_line(row[1], vec2(650, base), book::typed(18.0, printed)));
	ledger.add(write_at(`${row[2]}`, vec2(942, base - 2), book::keeper_in(26.0, book::red())));
	ledger.add(write_at("-", vec2(1045, base), book::typed(18.0, printed)));
}
ledger.add(rules, book::printed_line("rgba(47, 91, 122, 0.55)", 1.0));
ledger.rotate_around(vec2(600, 860), -0.008);
leaf.figures.add(ledger);
leaf.over.add(book::tape(vec2(120, 400), 130.0, 38.0, -0.7, 51));
leaf.over.add(book::tape(vec2(1080, 400), 130.0, 38.0, 0.7, 52));
leaf.avoid.add_region(card.copy().offset(12.0), #{});
book::jot(leaf, "Wil lets me copy her register on Thursdays. She never puts down how deep they lay. I put it in, in red: count in as deep as each one lay.", vec2(80, 1345), 700, book::keeper(24.0), #{});
book::jot(leaf, "4,019. A woman, no name. Found in the meadow at low water. Claimed by:", vec2(800, 1348), 330, book::finder(24.0), #{ turn: -0.03 });
journal_entry.add(book::bind(leaf));

// ---- sheet 6: the gulls on the telegraph wires ----

seed(1006);
let leaf = day_leaf("gulls", 6, "ON THE WIRES", #{});
let ink = book::sepia();
let heights = [0.06, 0.18, 0.3, 0.42, 0.54];
let left = pics::pole(vec2(110, 830), 440.0, heights, ink);
let right = pics::pole(vec2(1090, 830), 440.0, heights, ink);
let wires = new_canvas();
let sag = 34.0;
for k in 0..5 {
	wires.add(new_curve(pics::wire_points(left.holds[k], right.holds[k], sag)), book::hair(ink, 1.3));
}
leaf.figures.add(wires);
leaf.figures.add(left.canvas).add(right.canvas);
// the wires' numbers, on enamel plates on the near pole
for (v, k) in [16, 8, 4, 2, 1] {
	let at = vec2(52, left.holds[k].y + 20.0);
	let plate = new_rectangle(at, 38, 24);
	leaf.figures.add(book::cover(plate, "white", 3.0));
	leaf.figures.add(plate, book::hair(ink, 1.0));
	leaf.figures.add(write_at(`${v}`, at, book::type_hand(15.0, book::print_ink())));
}
let said = story::bare(story::lines()[5]);
let flock = new_canvas();
for (ch, i) in said.chars() {
	let x = 175.0 + i * 57.0;
	let b = story::bits(ch);
	for k in 0..5 {
		if b[k] == 0 { continue; }
		let a = left.holds[k];
		let z = right.holds[k];
		let t = (x - a.x) / (z.x - a.x);
		let y = a.y + (z.y - a.y) * t + sag * 4.0 * t * (1.0 - t);
		flock.add(pics::gull(vec2(x, y + 1.0), 44.0, chance::of(1006, i * 5 + k, 1) < 0.5, ink));
	}
}
leaf.figures.add(flock);
leaf.avoid.add_region(new_rectangle(vec2(600, 560), 1180, 560), #{});
book::jot(leaf, "They come in at dusk and sit just so, the same places every night, and face whichever way they like. Don't count them out loud.", vec2(170, 868), 560, book::keeper(24.0), #{});
book::jot(leaf, "The wires are numbered on the pole, for what they carry.", vec2(790, 868), 330, book::keeper(24.0), #{ turn: 0.03 });
// the telegraph office's card of the code
let code = new_canvas();
let cardbox = new_rectangle(vec2(600, 1240), 900, 400);
code.add(book::cover(cardbox, "card", 5.0));
code.add(cardbox, book::hair(book::umber(), 1.0));
code.add(book::centred("DRY HARBOR TELEGRAPH OFFICE  ~  THE CODE", vec2(600, 1080), book::type_hand(17.0, printed)));
for i in 0..26 {
	let ch = story::letter(i + 1);
	let at = vec2(200 + (i / 7) * 215, 1130 + (i % 7) * 40);
	code.add(write_at(ch, at, book::type_hand(18.0, printed)));
	let x = at.x + 26.0;
	let marks = new_path();
	for mk in story::morse_of(ch) {
		if mk == 1 { marks.append(new_circle(vec2(x + 4, at.y), 3.6)); x += 16.0; } else { marks.append(new_rectangle(vec2(x + 11, at.y), 22, 6)); x += 30.0; }
	}
	code.add(book::solid(marks, printed, 1.4));
}
code.rotate_around(vec2(600, 1240), 0.012);
leaf.figures.add(code);
leaf.over.add(book::pin(vec2(170, 1062), book::red())).add(book::pin(vec2(1032, 1418), book::red()));
journal_entry.add(book::bind(leaf));

// ---- sheet 7: the prints out to the bell ----

seed(1007);
let leaf = day_leaf("prints", 7, "THE PRINTS", #{});
let ink = book::sepia();
// the fishermen's net, a letter to each mesh
let net = new_canvas();
let o = vec2(130, 420);
let mesh = 78.0;
let rope = new_path();
for j in 0..=5 {
	let pts_h = [];
	let pts_v = [];
	for t in 0..=10 {
		pts_h.push(o + vec2(t * mesh / 2.0, j * mesh + 3.0 * (t * 1.3 + j).sin()));
		pts_v.push(o + vec2(j * mesh + 3.0 * (t * 1.7 + j).sin(), t * mesh / 2.0));
	}
	rope.append(new_curve(pts_h)).append(new_curve(pts_v));
}
net.add(rope, book::sketch(book::umber(), 1.6));
let knots = new_path();
for r in 0..=5 { for col in 0..=5 { knots.append(new_circle(o + vec2(col * mesh, r * mesh), 4.0)); } }
net.add(book::solid(knots, ink, 1.4));
for (row, r) in story::net() {
	net.add(write_at(`${r + 1}`, o + vec2(-30, r * mesh + mesh / 2.0), book::capitals(22.0, ink)));
	net.add(write_at(`${r + 1}`, o + vec2(r * mesh + mesh / 2.0, -26), book::capitals(22.0, ink)));
	for c in 0..5 {
		let ch = row.sub_string(c, 1);
		let at = o + vec2(c * mesh + mesh / 2.0, r * mesh + mesh / 2.0);
		if ch == "C" {
			net.add(write_at("C", at - vec2(10, 6), book::capitals(24.0, book::red()))).add(write_at("K", at + vec2(12, 10), book::capitals(18.0, book::red())));
		} else {
			net.add(write_at(ch, at, book::capitals(26.0, book::red())));
		}
	}
}
// floats along its head
for c in 0..6 { net.add(book::tint(new_ellipse(o + vec2(c * mesh, -50), 11, 7), book::brick_tint(), #{ gap: 4.0 })).add(new_ellipse(o + vec2(c * mesh, -50), 11, 7), book::line(ink, 1.2)).add(new_line(o + vec2(c * mesh, -43), o + vec2(c * mesh, 0)), book::hair(ink, 0.8)); }
leaf.figures.add(net);
leaf.avoid.add_hull(net, #{ margin: 14.0 });
book::jot(leaf, "The fishermen's knock, as they knock to each other through the icehouse wall: so many down, then so many across. C and K share.", vec2(110, 862), 420, book::keeper(23.0), #{});
// the bell, far out in the meadow
let bell = pics::bell_buoy(vec2(960, 760), 300.0, 0.12, ink);
book::place(leaf, bell, 10.0);
// the lamp's door
let door = new_canvas();
let arch = [vec2(70, 1480), vec2(70, 1330)];
for j in 0..=10 { let a = PI() + j * PI() / 10.0; arch.push(vec2(140 + 70.0 * a.cos(), 1330 + 70.0 * a.sin())); }
arch.push(vec2(210, 1480));
let doorway = new_polyline(arch);
door.add(book::shading(new_polyline(arch, #{ closed: true }), 6.0, 0.3, #{ cross: true }), book::hair(ink, 0.8));
door.add(doorway, book::line(ink, 2.4));
door.add(new_line(vec2(40, 1480), vec2(250, 1480)), book::line(ink, 2.0)).add(new_line(vec2(60, 1500), vec2(270, 1500)), book::line(ink, 1.6));
leaf.figures.add(door);
// the way they went, and the prints along it
let way = new_curve([vec2(250, 1450), vec2(560, 1430), vec2(900, 1380), vec2(1080, 1220), vec2(860, 1080), vec2(700, 960), vec2(860, 840), vec2(940, 800)]);
let said = story::bare(story::lines()[6]);
let steps = way.points_along(said.len() * 2 + 2);
let prints = new_path();
let toes = new_path();
for (ch, i) in said.chars() {
	let rc = story::tap(ch);
	for f in 0..2 {
		let q = steps[1 + i * 2 + f];
		let h = q.angle;
		let n = vec2(-h.sin(), h.cos()) * (if f == 0 { -17.0 } else { 17.0 });
		let fp = pics::footprint(q.position + n, 44.0, h, rc[f], f == 0);
		prints.append(fp.sole);
		toes.append(fp.toes);
	}
}
leaf.figures.add(prints, book::line(ink, 1.6));
leaf.figures.add(book::solid(toes, ink, 1.3));
let grass = new_path();
for k in 0..110 {
	let at = vec2(60 + 1080 * chance::of(1007, k, 1), 960 + 520 * chance::of(1007, k, 2));
	if (at - vec2(140, 1400)).length() < 120 { continue; }
	grass.append(new_polyline([at + vec2(-6, 0), at + vec2(-2, -12), at]));
	grass.append(new_polyline([at, at + vec2(3, -15), at + vec2(7, 0)]));
}
grass.erase_inside(prints.copy().offset(14.0, #{ fill_rule: "nonzero" }));
leaf.figures.add(grass, book::hair(book::umber(), 0.9));
leaf.avoid.add_region(way.copy().offset(46.0), #{});
book::jot(leaf, "Out of the lamp door and over the meadow to the bell, at low water, bare feet, in the wet. Count the toes, left and right.", vec2(110, 1060), 470, book::keeper(25.0), #{ turn: -0.02 });
journal_entry.add(book::bind(leaf));

// ---- sheet 8: the bell ----

seed(1008);
let leaf = day_leaf("bell", 8, "THE BELL", #{});
let ink = book::sepia();
let bell = pics::bell_buoy(vec2(320, 1030), 600.0, -0.06, ink);
book::place(leaf, bell, 16.0);
let grass = new_path();
for k in 0..40 {
	let at = vec2(90 + 480 * chance::of(1008, k, 1), 1020 + 30 * chance::of(1008, k, 2));
	grass.append(new_polyline([at + vec2(-8, 0), at + vec2(-3, -20), at]));
	grass.append(new_polyline([at, at + vec2(4, -24), at + vec2(9, 0)]));
}
leaf.figures.add(grass, book::hair(book::umber(), 1.0));
book::jot(leaf, "It has rung every night this week, at the top of the tide, slow: long and short, long and short.", vec2(640, 420), 480, book::keeper(26.0), #{});
book::jot(leaf, "Wil lent me the telegraph office's inker, and I took it down off the bell from the gallery, Sept. 8, from 2.30 a.m.", vec2(640, 640), 480, book::keeper(26.0), #{ turn: 0.01 });
book::jot(leaf, "I did not answer. Wil read the strip, and went white, and would not say.", vec2(640, 870), 480, book::keeper(26.0), #{ turn: -0.01 });
// the inker's strips
let parts = ["THE BELL", "ASKED MY", "NAME"];
let strips = new_canvas();
for (part, i) in parts {
	let y = 1170.0 + i * 100.0;
	let x0 = 90.0 + 20.0 * chance::either_way(1008, i, 4);
	let strip = new_rectangle(vec2(x0 + 510, y), 1020, 50);
	strips.add(book::cover(strip, "paper", 4.0));
	strips.add(strip, book::hair(book::umber(), 0.8));
	let m = art::morse_along(new_line(vec2(x0 + 90, y), vec2(x0 + 990, y)), story::morse(part), #{ dot: 11.0, gaps: [11.0, 33.0, 77.0], draw: |mk| if mk.kind == "dot" { new_circle(mk.position, 5.5) } else { new_rectangle(mk.position, mk.length, 11) } });
	strips.add(book::solid(m.dots, "#2a2a4a", 1.6)).add(book::solid(m.dashes, "#2a2a4a", 1.6));
	strips.rotate_around(vec2(600, y), 0.004 * chance::either_way(1008, i, 5));
}
leaf.figures.add(strips);
leaf.over.add(book::tape(vec2(110, 1170), 70.0, 34.0, 0.3, 81)).add(book::tape(vec2(1090, 1370), 70.0, 34.0, 0.3, 82));
journal_entry.add(book::bind(leaf));

// ---- sheet 9: scarecrow hill ----

seed(1009);
let leaf = day_leaf("scarecrows", 9, "SCARECROW HILL", #{});
let ink = book::sepia();
let said = story::bare(story::lines()[8]);
let hats = ["straw", "bowler", "cap", "veil", "tophat", "beret", "bonnet", "pail", "straw", "cap", "bowler", "keeper"];
let coats = [book::slate_tint(), book::rust_tint(), book::grass_tint(), book::corn_tint(), book::sea_tint(), book::slate_tint(), book::brick_tint(), book::corn_tint(), book::rust_tint(), book::grass_tint(), book::sea_tint(), "rgba(40, 52, 80, 0.45)"];
let hill = new_canvas();
for r in 0..3 {
	let y = 650.0 + r * 255.0;
	hill.add(new_curve([vec2(60, y + 30), vec2(300, y - 6), vec2(620, y + 8), vec2(900, y - 10), vec2(1140, y + 24)]), book::sketch(book::umber(), 1.4));
	let tufts = new_path();
	for k in 0..26 {
		let x = 80.0 + 1040.0 * chance::of(1009, r * 40 + k, 1);
		let at = vec2(x, y + 8.0 + 14.0 * chance::of(1009, r * 40 + k, 2));
		tufts.append(new_polyline([at + vec2(-5, 0), at + vec2(-1, -11), at, at + vec2(3, -13), at + vec2(6, 0)]));
	}
	hill.add(tufts, book::hair(book::umber(), 0.9));
}
leaf.figures.add(hill);
for (ch, i) in said.chars() {
	let r = i / 4;
	let x = 180.0 + (i % 4) * 280.0;
	let crow = pics::scarecrow(vec2(x, 660.0 + r * 255.0), 250.0, pics::semaphore(ch), hats[i], coats[i], ink, 1009 + i);
	leaf.figures.add(crow);
}
leaf.avoid.add_region(new_rectangle(vec2(600, 800), 1180, 760), #{});
// the scouts' card
let key = new_canvas();
let cardbox = new_rectangle(vec2(600, 1330), 1010, 220);
key.add(book::cover(cardbox, "paper", 5.0));
key.add(cardbox, book::hair(book::umber(), 1.0));
key.add(book::centred("SEA SCOUTS  ~  SEMAPHORE, AS THE WATCHER SEES IT", vec2(600, 1242), book::type_hand(15.0, printed)));
for i in 0..26 {
	let ch = story::letter(i + 1);
	let at = vec2(150 + (i % 13) * 75, 1300 + (i / 13) * 95);
	let shoulders = at - vec2(0, 18);
	key.add(new_circle(at - vec2(0, 30), 6.0), book::printed_line(printed, 1.4));
	key.add(new_line(shoulders - vec2(0, 6), at + vec2(0, 14)), book::printed_line(printed, 1.6));
	for pos in pics::semaphore(ch) {
		key.add(new_line(shoulders, shoulders + pics::semaphore_way(pos) * 22.0), book::printed_line(printed, 1.6));
	}
	key.add(write_at(ch, at + vec2(0, 32), book::type_hand(14.0, printed)));
}
key.rotate_around(vec2(600, 1330), -0.01);
leaf.figures.add(key);
leaf.over.add(book::pin(vec2(115, 1232), book::red()));
book::jot(leaf, "Orrin puts them up with their arms out straight. By morning they have moved. Twelve this week; on Monday there were eleven.", vec2(110, 1450), 980, book::keeper(24.0), #{});
journal_entry.add(book::bind(leaf));

// ---- sheet 10: the lamp, and the marks on the harbor ----

seed(1010);
let leaf = day_leaf("lamp", 10, "THE LAMP", #{});
let ink = book::sepia();
let fresh = "#1c0e06";
let marks = glyphset("dry_harbor_marks");
let mid = vec2(600, 760);
let lens = new_canvas();
// the lens: its prism rings round the bullseye, and round it the brass
// that turns it, a letter to each of its twenty-six panes
lens.add(book::cover(new_circle(mid, 60.0), "lamp", 4.0));
for r in [60.0, 82.0, 102.0, 120.0, 136.0, 150.0, 162.0, 172.0, 181.0, 189.0, 196.0, 202.0, 208.0] {
	lens.add(new_circle(mid, r), book::hair(ink, 1.0));
}
lens.add(book::shading(new_circle(mid, 208.0).subtract(new_circle(mid, 62.0)), 9.0, 0.6, #{ lit: vec2(-40, -40) }), book::hair(book::umber(), 0.5));
let brass = new_circle(mid, 340.0);
lens.add(brass, book::line(ink, 2.4));
lens.add(new_circle(mid, 290.0), book::line(ink, 1.6)).add(new_circle(mid, 226.0), book::line(ink, 1.6));
lens.add(book::shading(new_circle(mid, 338.0).subtract(new_circle(mid, 292.0)), 7.0, 0.7, #{ lit: vec2(-30, -30) }), book::hair(book::umber(), 0.6));
let spokes = new_path();
for i in 0..26 {
	let a = -PI() / 2.0 + (i - 0.5) * 2.0 * PI() / 26.0;
	let d = vec2(a.cos(), a.sin());
	spokes.append(new_line(mid + d * 226.0, mid + d * 340.0));
	let c = -PI() / 2.0 + i * 2.0 * PI() / 26.0;
	let e = vec2(c.cos(), c.sin());
	let ch = story::letter(i + 1);
	lens.add(write_at(ch, mid + e * 315.0, book::capitals(26.0, ink) + #{ turn: c + PI() / 2.0 }));
	let g = marks.glyph(ch);
	g.scale = 22.0;
	g.rotation = c + PI() / 2.0;
	g.position = mid + e * 258.0;
	lens.add(g, book::line(fresh, 1.8));
}
lens.add(spokes, book::hair(ink, 1.1));
for i in 0..8 {
	let a = i * PI() / 4.0 + 0.2;
	lens.add(book::solid(new_circle(mid + vec2(a.cos(), a.sin()) * 352.0, 6.0), ink, 1.4));
}
leaf.figures.add(lens);
leaf.avoid.add_region(new_circle(mid, 370.0), #{});
book::jot(leaf, "Every mark on the harbor, on the buoys and the bollards and the boat sheds, is a letter in the lens.", vec2(70, 360), 300, book::keeper(23.0), #{ turn: -0.03 });
book::jot(leaf, "I keep it turned to the A.", vec2(930, 380), 220, book::keeper(23.0), #{ turn: 0.04 });
// what she hid, in the marks, in fresher ink
let hand = #{
	style: new_style(new_brush_style(fresh, "Rough Ink", #{ brush_size: 2.4, min_pressure: 0.5, max_pressure: 0.85, pressure_profile: "taper", pressure_wander: 0.15 }), new_handwriting_style(#{ glyph_rotation_jitter: 0.03, glyph_position_jitter: [1.5, 2.0], baseline_wander: 3.0 })),
	type: new_type_style(marks, 46.0, #{ glyph_tracking: 0.12 }),
	paragraph: new_paragraph_style(#{ layout: "words", line_height: 1.6 }),
};
let hidden = write_block(story::lines()[9], vec2(130, 1220), 940, hand);
leaf.figures.add(hidden.canvas);
leaf.figures.add(book::arrow(vec2(1060, 1180), vec2(930, 1080), -0.3, book::line(book::red(), 1.6)));
book::jot(leaf, "Read it off the lens.", vec2(880, 1150), 260, book::keeper(22.0), #{ turn: 0.03 });
journal_entry.add(book::bind(leaf));

// ---- sheet 11: the tide gauge's chart ----

seed(1011);
let leaf = day_leaf("gauge_chart", 11, "WHAT THE GAUGE DREW", #{ title_size: 56.0 });
let ink = book::sepia();
let gx = 170.0;
let gy = 400.0;
let cw = 38.0;
let ch_ = 28.0;
let paper = new_rectangle(vec2(gx + 12 * cw - 10, gy + 13 * ch_ + 20), 24 * cw + 150, 26 * ch_ + 150);
let chart = new_canvas();
chart.add(book::cover(paper, "white", 5.0));
chart.add(paper, book::hair(book::umber(), 1.0));
let grid = new_path();
let bold = new_path();
for i in 0..=24 { (if i % 6 == 0 { bold } else { grid }).append(new_line(vec2(gx + i * cw, gy), vec2(gx + i * cw, gy + 26 * ch_))); }
for j in 0..=26 { (if j % 5 == 0 { bold } else { grid }).append(new_line(vec2(gx, gy + j * ch_), vec2(gx + 24 * cw, gy + j * ch_))); }
chart.add(grid, book::printed_line("rgba(170, 60, 60, 0.35)", 0.9));
chart.add(bold, book::printed_line("rgba(170, 60, 60, 0.6)", 1.3));
let small = book::type_hand(13.0, "rgba(140, 50, 50, 0.9)");
for j in 0..=26 { if j % 2 == 0 { chart.add(write_at(`${j}`, vec2(gx - 22, gy + (26 - j) * ch_), small)); } }
let hours = ["6", "7", "8", "9", "10", "11", "NOON", "1", "2", "3", "4", "5", "6", "7", "8", "9", "10", "11", "MID.", "1", "2", "3", "4", "5"];
for i in 0..24 { chart.add(write_at(hours[i], vec2(gx + i * cw, gy + 26 * ch_ + 18), small)); }
chart.add(write_at("FATHOMS", vec2(gx - 52, gy + 13 * ch_), small + #{ turn: -PI() / 2.0 }));
chart.add(book::centred("DRY HARBOR TIDE GAUGE  ~  SEPT. 11 - 12", vec2(gx + 12 * cw, gy - 30), book::type_hand(15.0, "rgba(140, 50, 50, 0.9)")));
let depths = story::soundings();
let trace = [];
for (d, i) in depths { trace.push(vec2(gx + i * cw, gy + (26 - d) * ch_)); }
let violet = "#3e2a6a";
chart.add(new_polyline(trace), new_style(new_brush_style(violet, "Ink Pen", #{ brush_size: 2.2, min_pressure: 0.6, max_pressure: 0.7, pressure_profile: "constant", pressure_wander: 0.2 }), book::hand(1, 0.0, 1.0)));
let dots = new_path();
for q in trace { dots.append(new_circle(q, 3.2)); }
chart.add(book::solid(dots, violet, 1.2));
chart.rotate_around(paper.bounds().center, 0.006);
leaf.figures.add(chart);
leaf.over.add(book::tape(vec2(110, 345), 120.0, 36.0, -0.6, 111)).add(book::tape(vec2(1090, 345), 120.0, 36.0, 0.6, 112));
leaf.avoid.add_region(paper.copy().offset(16.0), #{});
book::jot(leaf, "The gauge's pen drew this by itself, an hour at a time, from six in the morning round to six. The sea doesn't do this. It never once went over twenty-six.", vec2(90, 1250), 640, book::keeper(25.0), #{});
book::jot(leaf, "It has stopped keeping the moon's hours. It keeps its own.", vec2(780, 1262), 340, book::keeper(25.0), #{ turn: 0.025 });
journal_entry.add(book::bind(leaf));

// ---- sheet 12: her letter, held to the lamp ----

seed(1012);
let leaf = day_leaf("letter", 12, "HELD TO THE LAMP", #{ ruled: true, stains: 0 });
let ink = book::sepia();
let text = story::letter_to_keeper();
let hand = book::keeper(34.0);
let gs = glyphset("nivelia", #{ fallback: "plain" });
let box = new_textbox(hand + #{ center: vec2(610, 860), width: 960, height: 940 });
let placed = box.fill(gs.glyphs(text)).placed;
let writing = new_canvas();
writing.add(placed, hand.style);
leaf.figures.add(writing);
let end = writing.bounds().max.y;
leaf.figures.add(write_line("Yours, ever,", vec2(700, end + 50), hand));
leaf.figures.add(book::smear(vec2(740, end + 108), 200.0, 12));
// where the pin went through: the letters of her line, among the letters
let inked = [];
for g in placed { if !g.is_blank { inked.push(g); } }
let at_letter = [];
let j = 0;
for c in text.chars() {
	if c == ' ' { continue; }
	if (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') { at_letter.push(j); }
	j += 1;
}
let holes = new_canvas();
for k in story::pricks() {
	let b = inked[at_letter[k]].path().bounds();
	let at = vec2(b.center.x, b.min.y - 9.0);
	holes.add(new_circle(at, 6.0), book::wash_pen("rgba(120, 80, 30, 0.25)", 4.0));
	holes.add(book::cover(new_circle(at, 3.0), "white", 1.5));
	holes.add(new_circle(at, 3.3), book::hair(book::sepia(), 0.9));
}
leaf.over.add(holes);
book::jot(leaf, "There are holes in this page, a pin's worth. Hold it to the lamp.", vec2(150, 1400), 520, book::finder(25.0), #{ turn: -0.03 });
journal_entry.add(book::bind(leaf));

// ---- the waterline: the finder works it out ----

seed(1013);
let leaf = book::sheet("waterline", 1013, #{ stains: 1 });
book::header(leaf, #{ sheet: "13", date: "Sept. 30", hand: |size| book::finder(size), keeper: write_line("?", vec2(1040, 156), book::finder(30.0)) });
let blue = book::blue();
let t = book::title("THE WATERLINE", vec2(600, 292), 64.0, #{ ink: blue, hatch: true });
leaf.figures.add(t.canvas);
leaf.avoid.add_region(t.hole, #{});
let gx = 190.0;
let gy = 430.0;
let cw = 35.0;
let rh = 40.0;
let grid = new_canvas();
let pen = book::ballpoint(1.2);
for j in 0..=12 { grid.add(new_line(vec2(gx, gy + j * rh), vec2(gx + 26 * cw, gy + j * rh)), pen); }
for i in 0..=26 { grid.add(new_line(vec2(gx + i * cw, gy), vec2(gx + i * cw, gy + 12 * rh)), book::ballpoint(if i == 0 { 1.2 } else { 0.7 })); }
let small = book::finder(19.0);
for i in 0..26 { grid.add(write_at(`${i + 1}`, vec2(gx + i * cw + cw / 2.0, gy - 16), small)); }
for j in 0..12 { grid.add(write_at(`${j + 1}`, vec2(gx - 30, gy + j * rh + rh / 2.0), book::finder(22.0))); }
grid.add(write_at("sheet", vec2(gx - 34, gy - 18), small));
// the first line, and the first letter ringed
let first = story::bare(story::lines()[0]);
for i in 0..first.len() { grid.add(write_at(first.sub_string(i, 1), vec2(gx + i * cw + cw / 2.0, gy + rh / 2.0), book::finder(24.0))); }
grid.add(book::ring_round(vec2(gx + cw / 2.0, gy + rh / 2.0), 17.0, 18.0, 1), book::ballpoint(1.6));
// what she wrote in the rest, gone by morning
for j in 1..12 {
	let n = story::bare(story::lines()[j]).len();
	grid.add(book::ghost(vec2(gx + 10, gy + j * rh + rh / 2.0 + 4.0), n * cw - 20.0, 30 + j, "rgba(30, 60, 124, 0.22)"));
}
// the waterline: down a fathom a sheet
let pts = [];
for j in 0..=12 { pts.push(vec2(gx + j * cw, gy + j * rh)); }
grid.add(new_polyline(pts), new_style(new_brush_style(book::red(), "Ink Pen", #{ brush_size: 2.4, min_pressure: 0.7, max_pressure: 0.7, pressure_profile: "constant" }), book::hand(1, 0.0, 1.0)));
for j in 0..12 { grid.add(book::ring_round(vec2(gx + j * cw + cw / 2.0, gy + j * rh + rh / 2.0), 15.0, 17.0, j), book::ballpoint(1.4)); }
leaf.figures.add(grid);
leaf.avoid.add_region(new_rectangle(vec2(gx + 13 * cw - 20, gy + 6 * rh), 26 * cw + 120, 12 * rh + 70), #{});
let n1 = book::jot(leaf, "Every sheet, the water stood at so many fathoms, and on every sheet she hid a line. Count as many letters into the line as the water stood. Sheet 1, one letter in. Sheet 12, twelve.", vec2(110, 960), 980, book::finder(27.0), #{});
let n2 = book::jot(leaf, "I find them, every one, and I write them in here, and by morning the tide has been up the steps and read them off the page. Only the first one stays. So I have stopped writing them down. Find them yourself, and keep them in your head, where it can't read.", vec2(110, n1.bottom + 20.0), 980, book::finder(27.0), #{ turn: 0.005 });
let blanks = new_canvas();
blanks.add(write_line("Her name was", vec2(110, n2.bottom + 60.0), book::finder(32.0)));
for i in 0..13 {
	if i == 8 { continue; }
	let x = 410.0 + i * 54.0;
	blanks.add(new_line(vec2(x, n2.bottom + 66.0), vec2(x + 40, n2.bottom + 66.0)), book::ballpoint(1.6));
}
blanks.add(write_line("P", vec2(418, n2.bottom + 56.0), book::finder(32.0)));
leaf.figures.add(blanks);
journal_entry.add(book::bind(leaf));

// ---- the last leaf: the keeper ----

seed(1014);
let leaf = book::sheet("keeper", 1014, #{ stains: 0 });
let marks_hand = #{
	style: new_style(new_brush_style(book::sepia(), "Rough Ink", #{ brush_size: 1.4, min_pressure: 0.5, max_pressure: 0.85, pressure_profile: "taper" }), new_handwriting_style(#{ glyph_rotation_jitter: 0.03, baseline_wander: 1.5 })),
	type: new_type_style(glyphset("dry_harbor_marks"), 17.0, #{ glyph_tracking: 0.1 }),
	paragraph: new_paragraph_style(#{ layout: "words" }),
};
book::header(leaf, #{ sheet: "14", date: "Oct. 3", time: "none", fathoms: "0", low: "all day", wind: "none", keeper: write_line("P.", vec2(1010, 156), book::keeper(30.0)) });
// the lamp lit, at night, in a frame
let night = new_canvas();
let frame = new_rectangle(vec2(600, 640), 960, 720);
night.add(book::solid(frame, "#18202e", 5.0));
let stars = new_path();
for k in 0..70 {
	let at = vec2(130 + 940 * chance::of(1014, k, 1), 290 + 380 * chance::of(1014, k, 2));
	stars.append(new_circle(at, 0.8 + 1.8 * chance::of(1014, k, 3) ** 3.0));
}
night.add(book::cover(stars, "star", 1.5));
let base = vec2(600, 900);
let beam_l = new_polyline([base + vec2(0, -322), base + vec2(-470, -380), base + vec2(-470, -250)], #{ closed: true });
let beam_r = new_polyline([base + vec2(0, -322), base + vec2(470, -400), base + vec2(470, -280)], #{ closed: true });
night.add(book::cover(beam_l, "glow", 6.0)).add(book::cover(beam_r, "glow", 6.0));
let lh = pics::lighthouse(base, 420.0, "#0c0f16", #{ lit: true });
night.add(lh.canvas);
// the meadow, and no tide on it
let meadow = new_polyline([vec2(120, 900), vec2(1080, 900), vec2(1080, 1000), vec2(120, 1000)], #{ closed: true });
night.add(book::solid(meadow, "#141a14", 5.0));
let grass = new_path();
for k in 0..90 {
	let at = vec2(130 + 940 * chance::of(1014, k, 5), 910 + 80 * chance::of(1014, k, 6));
	grass.append(new_polyline([at + vec2(-4, 0), at + vec2(-1, -10), at, at + vec2(2, -12), at + vec2(5, 0)]));
}
night.add(grass, new_style(new_brush_style(book::paint("salt"), "Ink Pen", #{ brush_size: 1.0, min_pressure: 0.4, max_pressure: 0.6 }), book::hand(1, 0.0, 0.4)));
night.add(frame, book::line(book::sepia(), 3.0));
leaf.figures.add(night);
leaf.avoid.add_region(frame.copy().offset(12.0), #{});
let n1 = book::jot(leaf, "Oct. 3. I said it over the water at the top of the tide, from the gallery, the way she wrote it. The bell stopped. The gulls went off the wires all at once. The tide went out across the meadow and it has not come back in.", vec2(100, 1040), 1000, book::finder(27.0), #{});
let sign_hand = marks_hand;
sign_hand.type = new_type_style(glyphset("dry_harbor_marks"), 36.0, #{ glyph_tracking: 0.12 });
let n2 = book::jot(leaf, "Wil called me by it this morning without thinking, and then had to sit down. Pip says she knew all along. The coat fits because it is mine. I have wound the clock and trimmed the wicks, and I am keeping the lamp lit. This is my book.", vec2(100, n1.bottom + 24.0), 1000, book::keeper(29.0), #{});
leaf.figures.add(write_line(story::name(), vec2(560, n2.bottom + 50.0), sign_hand));
journal_entry.add(book::bind(leaf));
