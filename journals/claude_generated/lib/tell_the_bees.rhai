// Tell the Bees: its hands and inks, and its bees, comb and hives. It's
// written as Event 22 is: the keeper in navy loche, whoever isn't her in
// red copper, emerald for what's growing or running, names struck through;
// and honey, which is its own.
// import "lib/tell_the_bees" as bees;
import "lib/one_too_many" as otm;

export const INK = "#0b1433";
export const HONEY = "#c07f14";
export const PALE = "#ead9b0";
export const RED = "#b8291c";

// ---- pens ----

// The keeper's pen, `size` wide.
fn quill(size) { otm::pen(otm::navy(), size) }
// A line drawn, not written, in any colour.
fn line(colour, size) {
	new_style(new_brush_style(colour, "Rough Ink", #{ brush_size: size, min_pressure: 0.2, max_pressure: 0.6, pressure_profile: "taper", pressure_wander: 0.25 }), new_handwriting_style(#{ stroke_warp: 1.2, stroke_warp_length: 60.0 }))
}

// The keeper's hand at `size`; `shaken` from 0, steady, up. What's ~~struck~~
// is struck through.
fn hand(size, leading, shaken) {
	let out = otm::hand(otm::mixed(), size, quill(1.7 * (size / 50.0) ** 0.5), leading, shaken);
	out.spans = #{ struck: #{ type: #{ strike: #{ count: 1, style: #{ color: global::INK, brush_size: 1.9, max_pressure: 0.6, pressure_wander: 0.25 } } } } };
	out
}
// The same, in capitals, pressed on.
fn shouting(size, leading, shaken) { otm::hand(otm::capitals(), size, otm::manic_pen(2.7), leading, shaken) }

// What the bees say, `text` over and over from one end of `line` to the
// other, about `size`, in `ink`.
fn hum(line, text, size, ink) {
	let voice = otm::hand(otm::copper(), size, otm::pen(ink, 1.9 * (size / 50.0) ** 0.5), 1.0, 0.0);
	voice.type = new_type_style(otm::copper(), size, #{ glyph_tracking: 0.04 });
	voice.style.baseline_wander = 0.0;
	let one = write_line(text, vec2(0.0, 0.0), voice).bounds().width + size * 0.5;
	let times = (line.length() / one).round().to_int().max(1);
	let all = text;
	for n in 1..times { all += " " + text; }
	line.fit_text(all, voice)
}

// ---- wet ----

// `page` with its ink bled a little, all over, as Event 22's is.
fn soaked(page, k) { page.add(new_ink_bleed(#{ seed: k, bleed: 1.0, halo: 0.25, runs: 0.1, run_length: 7.0 })) }
// `page` wet where `region` is, the ink there run.
fn wet(page, region, k, lift) { page.add(new_water_damage(region, #{ seed: k, rings: 2, ring_gap: 26.0, edge: 18.0, lift: lift, runs: 0.4 })) }

// ---- placing ----

// `path`, drawn about the origin a unit across with its head up, `size`
// big at `at`, turned `angle` (0 up the page).
fn placed(path, at, size, angle) {
	path.scaled(vec2(size, size)).rotated(vec2(0.0, 0.0), angle).translated(at)
}

// ---- a bee ----

// One from above, `size` from head to tail, heading `angle` (0 up), her
// wings folded back or spread: her bands `dark`, between them `pale`.
fn bee(at, size, angle, spread, dark, pale) {
	let out = new_canvas();
	let put = |path| placed(path, at, size, angle);
	let wing = if spread { 1.15 } else { 0.5 };
	let wings = new_path();
	for side in [-1.0, 1.0] {
		let root = vec2(side * 0.07, -0.14);
		for w in [[0.54, 0.18, 0.0], [0.38, 0.14, 0.45]] {
			let to = vec2(0.0, 1.0).rotated(-side * (wing - w[2] * if spread { 1.0 } else { 0.4 }));
			let mid = root + to * (w[0] * 0.55);
			let tip = root + to * w[0];
			let out_by = to.rotated(PI() / 2.0) * (w[1] / 2.0);
			wings.append(new_curve([root, mid + out_by, tip, mid - out_by * 0.7, root], #{ closed: true }));
			wings.append(new_line(root, root + to * (w[0] * 0.8)));
		}
	}
	let legs = new_path();
	for side in [-1.0, 1.0] {
		for l in [[-0.18, 0.24, -0.34], [-0.1, 0.3, -0.02], [-0.03, 0.26, 0.24]] {
			legs.append(new_polyline([vec2(side * 0.09, l[0]), vec2(side * l[1] * 0.75, (l[0] + l[2]) / 2.0 - 0.04), vec2(side * l[1], l[2])]));
		}
		legs.append(new_curve([vec2(side * 0.03, -0.4), vec2(side * 0.07, -0.5), vec2(side * 0.13, -0.54)]));
	}
	out.add(put.call(legs), line(dark, (size * 0.012).max(0.7)));
	let tail = new_curve([vec2(0.0, -0.04), vec2(0.13, 0.05), vec2(0.155, 0.22), vec2(0.09, 0.42), vec2(0.0, 0.52), vec2(-0.09, 0.42), vec2(-0.155, 0.22), vec2(-0.13, 0.05)], #{ closed: true });
	out.add(put.call(tail).flood(#{ color: pale }));
	let bands = new_path();
	for band in [[0.07, 0.035], [0.17, 0.042], [0.275, 0.045], [0.38, 0.05]] {
		let wide = 0.165 - (band[0] - 0.2).abs() * 0.18;
		bands.append(new_tube([vec2(-wide, band[0]), vec2(0.0, band[0] + 0.035), vec2(wide, band[0])], band[1]));
	}
	bands.append(new_curve([vec2(-0.07, 0.44), vec2(0.0, 0.455), vec2(0.07, 0.44), vec2(0.0, 0.54)], #{ closed: true }));
	out.add(put.call(bands).flood(#{ color: dark }));
	out.add(put.call(new_circle(vec2(0.0, -0.16), 0.13)).flood(#{ color: dark }));
	out.add(put.call(new_ellipse(vec2(0.0, -0.345), 0.092, 0.068)).flood(#{ color: dark }));
	// The fur on her back.
	let fur = new_path();
	for i in 0..16 {
		let a = i * PI() / 8.0 + 0.2;
		let to = vec2(a.cos(), a.sin());
		fur.append(new_line(vec2(0.0, -0.16) + to * 0.11, vec2(0.0, -0.16) + to.rotated(0.25) * 0.165));
	}
	out.add(put.call(fur), line(dark, (size * 0.009).max(0.6)));
	out.add(put.call(tail), line(dark, (size * 0.012).max(0.7)));
	out.add(put.call(wings), line(dark, (size * 0.01).max(0.6)));
	out
}

// ---- comb ----

// The middle of cell `q`, `r` of a comb with its middle one at `at`, cells
// `size` from middle to corner, corners up and down as bees build them.
fn cell_at(at, size, q, r) {
	at + vec2(3.0.sqrt() * (q + r / 2.0), 1.5 * r) * size
}
// The cell itself, its corners rounded in as wax is.
fn cell(at, size) {
	let points = [];
	for i in 0..6 {
		let a = PI() / 6.0 + i * PI() / 3.0;
		for off in [-0.2, 0.2] { points.push(at + vec2((a + off).cos(), (a + off).sin()) * (size * (1.0 - 0.02 * off.abs() * 5.0))); }
	}
	new_polyline(points, #{ closed: true })
}

// ---- writing in the dark ----

// `glyphs` placed (a text box's), as closed bands `wide` across, to flood.
fn as_bands(glyphs, wide) {
	let out = new_path();
	for glyph in glyphs {
		if glyph.is_blank { continue; }
		for sub in glyph.path().subpaths() {
			if sub.length() < 0.5 { continue; }
			out.append(new_tube(sub, |t| wide * (0.55 + 0.45 * (t * PI()).sin()), #{ caps: "round" }));
		}
	}
	out
}

// ---- a hive ----

// A straw skep, small, `size` across its foot, its foot's middle at `at`.
fn skep(at, size, ink) {
	let out = new_canvas();
	let coils = new_path();
	let dome = |t| (1.0 - (t * 0.97) ** 2.6) ** 0.5;
	let tall = size * 0.86;
	let body = [];
	for i in 0..=20 { let t = i / 20.0; body.push(at + vec2(-size / 2.0 * dome.call(t), -tall * t)); }
	for i in 0..=20 { let t = 1.0 - i / 20.0; body.push(at + vec2(size / 2.0 * dome.call(t), -tall * t)); }
	let shape = new_polyline(body, #{ closed: true });
	out.add(shape.flood(#{ color: "rgba(196, 136, 40, 0.45)" }, #{ texture: "wash", ragged: size * 0.01 }));
	for i in 0..6 {
		let t = i / 6.4;
		let w = size / 2.0 * dome.call(t);
		let y = -tall * t;
		coils.append(new_curve([at + vec2(-w, y), at + vec2(0.0, y + size * 0.05), at + vec2(w, y)]));
	}
	out.add(coils, line(ink, size * 0.014));
	out.add(shape, line(ink, size * 0.018));
	let door = new_curve([at + vec2(-size * 0.09, 0.0), at + vec2(-size * 0.07, -size * 0.12), at + vec2(size * 0.07, -size * 0.12), at + vec2(size * 0.09, 0.0)], #{ closed: true });
	out.add(door.flood(#{ color: ink }));
	out
}

// ---- the door key ----

// An iron key hanging from `at`, `long` from bow to foot, turned `angle`.
fn key(at, long, angle) {
	let shape = new_circle(vec2(0.0, 0.16), 0.15).append(new_circle(vec2(0.0, 0.16), 0.085));
	shape.append(new_rectangle(vec2(0.0, 0.335), 0.12, 0.05));
	shape.append(new_rectangle(vec2(0.0, 0.66), 0.062, 0.66));
	shape.append(new_rectangle(vec2(0.0, 0.56), 0.10, 0.03));
	let bit = new_polyline([vec2(0.03, 0.78), vec2(0.21, 0.78), vec2(0.21, 0.83), vec2(0.13, 0.83), vec2(0.13, 0.87), vec2(0.21, 0.87), vec2(0.21, 0.95), vec2(0.03, 0.95)], #{ closed: true });
	shape.append(bit);
	let out = new_canvas();
	let here = placed(shape, at, long, angle);
	out.add(here.flood(#{ color: "rgba(11, 20, 51, 0.88)" }, #{ ragged: 1.5, grain: 0.18 }));
	out.add(here, line(global::INK, 1.6));
	out
}

// ---- him ----

// A man stood with his weight off one foot, in a long coat, about 1300 tall,
// the top of his head at `at`, with his hat on or not: a path, each part
// closed (nonzero).
fn man(at, hat) {
	let out = new_path();
	let v = |x, y| at + vec2(x, y);
	let limb = |points, widths| new_tube(points, widths, #{ caps: "round" });
	out.append(new_ellipse(v.call(3.0, 105.0), 62.0, 82.0));
	if hat {
		out.append(limb.call([v.call(-122.0, 66.0), v.call(0.0, 44.0), v.call(126.0, 72.0)], 24.0));
		out.append(new_curve([v.call(-68.0, 60.0), v.call(-64.0, -26.0), v.call(-40.0, -56.0), v.call(2.0, -44.0), v.call(44.0, -58.0), v.call(68.0, -24.0), v.call(72.0, 62.0)], #{ closed: true }));
	}
	out.append(new_tube([v.call(2.0, 160.0), v.call(0.0, 240.0)], 80.0));
	// The coat, from the shoulders to below the knee.
	out.append(new_curve([v.call(0.0, 205.0), v.call(72.0, 222.0), v.call(160.0, 262.0), v.call(190.0, 345.0), v.call(176.0, 520.0), v.call(180.0, 700.0), v.call(208.0, 900.0), v.call(216.0, 985.0), v.call(70.0, 1002.0), v.call(-80.0, 990.0), v.call(-200.0, 965.0), v.call(-186.0, 800.0), v.call(-170.0, 640.0), v.call(-172.0, 480.0), v.call(-184.0, 345.0), v.call(-156.0, 268.0), v.call(-70.0, 226.0)], #{ closed: true }));
	// His arms, hung.
	out.append(limb.call([v.call(146.0, 306.0), v.call(214.0, 450.0), v.call(230.0, 610.0), v.call(212.0, 765.0)], [92.0, 84.0, 68.0, 52.0]));
	out.append(limb.call([v.call(-144.0, 308.0), v.call(-214.0, 450.0), v.call(-238.0, 605.0), v.call(-228.0, 755.0)], [92.0, 84.0, 68.0, 52.0]));
	// One leg straight, the other eased.
	out.append(limb.call([v.call(-82.0, 960.0), v.call(-90.0, 1120.0), v.call(-94.0, 1256.0)], [120.0, 98.0, 82.0]));
	out.append(limb.call([v.call(96.0, 965.0), v.call(128.0, 1105.0), v.call(120.0, 1226.0)], [114.0, 94.0, 76.0]));
	out.append(limb.call([v.call(-84.0, 1280.0), v.call(-164.0, 1294.0)], [56.0, 42.0]));
	out.append(limb.call([v.call(120.0, 1248.0), v.call(196.0, 1272.0)], [54.0, 40.0]));
	out
}

// Him laid on his back, seen from beside him, his head to the left and his
// boots up: about 1140 long, the ground under his heels at `at` + (1100, 0).
fn laid_out(at) {
	let points = [];
	for p in [
		[4, -70], [24, -112], [58, -136], [84, -140], [92, -146], [100, -158], [110, -168], [119, -164], [122, -150], [130, -150], [137, -145], [139, -140], [147, -142], [160, -142], [172, -128], [186, -104],
		[226, -132], [300, -186], [400, -206], [500, -214], [570, -204], [660, -176], [780, -158], [880, -164], [960, -142], [1040, -112],
		[1064, -122], [1078, -196], [1104, -222], [1130, -206], [1128, -120], [1138, -30], [1112, -4], [1060, -16], [900, -4], [640, 0], [400, 0], [250, -4], [190, -34], [140, -22], [60, -14], [18, -34],
	] { points.push(at + vec2(p[0] * 1.0, p[1] * 1.0)); }
	new_curve(points, #{ closed: true })
}
