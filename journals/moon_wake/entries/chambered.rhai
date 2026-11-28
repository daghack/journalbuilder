// The first night: the Chambered. A shell as big as a house, coiled like a
// ram's horn, risen out of the bay on the horizon and cut open: chamber by
// chamber a face in each, a woman's at its mouth and each further in less
// like one, its top turned to the shell's heart. Some watch Ysolt and some
// will not: their eyes, open and shut, are Bacon's two kinds, read from
// the mouth in, the eye nearer the mouth first (NO FACE). Past the last
// face, in the first chamber of the whorl inside, a piece of the moon. Its
// outer wall is striped short and long from the mouth in, Morse (PEARLS,
// the Finder's, which show how to read the eyes). Out of its mouth come
// two white arms: one gives Ysolt a mask, the other holds down to her a
// ladder of words, FACE to a rung drowned (the posy's lost word).

import "lib/shapes" as shapes;
import "lib/chance" as chance;
import "lib/story" as story;
import "lib/wake" as wake;

seed(331);

let secrets = chain("wake").run();
let eyes = secrets.get("faces.marks").value();
let stripes = secrets.get("stripes.marks").value();

const W = 1200.0;
const H = 1600.0;
const HORIZON = 1010.0;
const CX = 770.0;
const CY = 560.0;
const R = 500.0;
const B = 0.12549;
const TM = 2.25;
const BODY = 1.0;
let C = vec2(CX, CY);
let YSOLT = vec2(150, 1502);
const K = 1.8;
let LOOK = YSOLT + vec2(2, -173);

// The shell: a spiral growing 2.2 times a turn, its mouth at angle TM.
fn rad(t) { global::R * (global::B * (t - global::TM)).exp() }
fn sp(t, f) { vec2(global::CX, global::CY) + shapes::polar(t) * (rad(t) * f) }

// A face in its chamber at `at`, its frame turned phi (its top toward the
// shell's heart), hw half its width and hh half its height, a its
// strangeness (0 a woman's, 1 nothing there is a word for), its eyes
// [nearer the mouth, further] (0 open, 1 shut) looking toward `look`.
// Draws into c: ink on the bare paper, irises in her song. Gives the hair
// (gold, for the dark about it).
fn chamber_face(c, at, phi, hw, hh, a, eyes, look, sd) {
	let P = |x, y| at + vec2(x, y).rotated(phi);
	let lw = max(hw * 0.014, 0.5);
	let ink = new_path();
	let rim = [];
	for j in 0..64 {
		let s = 2.0 * PI() * j / 64.0;
		let up = s.cos();
		let frill = 1.0 + max(a - 0.6, 0.0) * 0.22 * (s * 9.0).cos();
		let x = hw * s.sin() * frill * (if up < 0.0 { 1.0 - (0.34 - 0.22 * a) * up * up } else { 1.0 + 0.16 * a * up });
		let y = -hh * up * frill * (if up > 0.0 { 1.0 + 0.22 * a } else { 1.0 - 0.08 * a });
		rim.push(P.call(x, y));
	}
	ink.append(shapes::shape(rim));
	// the strangest: a second skin inside the first
	if a > 0.62 {
		let inner = [];
		for j in 0..48 {
			let s = 2.0 * PI() * j / 48.0;
			inner.push(P.call(hw * 0.82 * s.sin(), -hh * 0.86 * s.cos() * (if s.cos() > 0.0 { 1.0 + 0.22 * a } else { 0.92 })));
		}
		ink.append(shapes::shape(inner));
	}
	let ex = hw * (0.40 + 0.04 * a);
	let ey = -hh * (0.10 + 0.06 * a);
	let L = hw * (0.50 + 0.30 * a);
	let lids = new_path();
	for s in [-1.0, 1.0] {
		let which = if s < 0.0 { 0 } else { 1 };
		let tilt = -s * 0.32 * a;
		let E = |u, v| P.call(s * ex + u * tilt.cos() - v * tilt.sin(), ey + u * tilt.sin() + v * tilt.cos());
		if eyes[which] == 0 {
			let e_at = P.call(s * ex, ey);
			let e = art::eye(e_at, L, #{ angle: phi + tilt, openness: 0.36 + 0.1 * a, gaze_angle: (look - e_at).angle(), gaze: 0.6, seed: sd * 2 + which, messiness: 0.15 });
			c.add(e.wash, wake::even(wake::song(), "Ink Pen", max(e.iris_radius * 0.14, 0.5), 0.8, 0.95));
			c.add(e.rim, wake::even(wake::glow(), "Ink Pen", max(e.iris_radius * 0.05, 0.4), 0.7, 0.9));
			c.add(e.lines, wake::even(wake::card_ink(), "Ink Pen", lw * 1.1, 0.75, 0.95));
		} else {
			let lid = [];
			for j in 0..=10 {
				let u = -L / 2.0 + L * j / 10.0;
				lid.push(E.call(u, (1.0 - (2.0 * u / L) * (2.0 * u / L)) * L * 0.13));
			}
			lids.append(new_polyline(lid));
			for u in [-0.3, -0.1, 0.1, 0.3] {
				let v = (1.0 - 4.0 * u * u) * L * 0.13;
				lids.append(new_line(E.call(u * L, v), E.call(u * L * 1.12, v + L * 0.13)));
			}
			let crease = [];
			for j in 0..=8 {
				let u = -0.4 * L + 0.8 * L * j / 8.0;
				crease.push(E.call(u, -(1.0 - (2.0 * u / L) * (2.0 * u / L)) * L * 0.1 - L * 0.06));
			}
			ink.append(new_polyline(crease));
		}
		// a woman's brows
		if a < 0.45 { ink.append(new_polyline(shapes::curve([P.call(s * (ex - L * 0.55), ey - L * 0.36), P.call(s * ex, ey - L * 0.52), P.call(s * (ex + L * 0.46), ey - L * 0.4)], 4))); }
		// further in, ridges down the cheeks, and the jaw parting
		if a > 0.5 { ink.append(new_polyline(shapes::curve([P.call(s * hw * 0.64, ey + L * 0.22), P.call(s * hw * 0.5, hh * 0.18), P.call(s * hw * 0.3, hh * 0.46)], 4))); }
		if a > 0.84 { ink.append(new_polyline(shapes::curve([P.call(s * hw * 0.46, hh * 0.56), P.call(s * hw * 0.3, hh * 0.8), P.call(s * hw * 0.1, hh * 1.0)], 4))); }
	}
	c.add(lids, wake::tapered(wake::card_ink(), "Ink Pen", lw * 1.2, 0.5, 0.95));
	// the nose: a woman's, then only its slits, then none
	if a < 0.3 {
		ink.append(new_polyline(shapes::curve([P.call(hw * 0.04, ey + L * 0.18), P.call(hw * 0.1, hh * 0.22), P.call(hw * 0.03, hh * 0.32), P.call(-hw * 0.08, hh * 0.3)], 4)));
	} else if a < 0.76 {
		for s in [-1.0, 1.0] { ink.append(new_line(P.call(s * hw * 0.05, hh * 0.27), P.call(s * hw * 0.12, hh * 0.31))); }
	}
	// the mouth: lips, then a slit, then gills where it was
	if a < 0.4 {
		ink.append(new_polyline(shapes::curve([P.call(-hw * 0.3, hh * 0.5), P.call(-hw * 0.12, hh * 0.45), P.call(0, hh * 0.48), P.call(hw * 0.12, hh * 0.45), P.call(hw * 0.3, hh * 0.5)], 4)));
		ink.append(new_polyline(shapes::curve([P.call(-hw * 0.28, hh * 0.505), P.call(0, hh * 0.525), P.call(hw * 0.28, hh * 0.505)], 4)));
		ink.append(new_polyline(shapes::curve([P.call(-hw * 0.2, hh * 0.56), P.call(0, hh * 0.63), P.call(hw * 0.2, hh * 0.56)], 4)));
	} else if a < 0.76 {
		ink.append(new_polyline(shapes::curve([P.call(-hw * 0.22, hh * 0.52), P.call(0, hh * 0.545), P.call(hw * 0.22, hh * 0.52)], 4)));
		for s in [-1.0, 1.0] { ink.append(new_line(P.call(s * hw * 0.22, hh * 0.47), P.call(s * hw * 0.22, hh * 0.58))); }
	} else {
		for y in [0.3, 0.42, 0.54] {
			for s in [-1.0, 1.0] { ink.append(new_polyline(shapes::curve([P.call(s * hw * 0.1, hh * y), P.call(s * hw * 0.26, hh * (y - 0.03)), P.call(s * hw * 0.42, hh * (y + 0.04))], 3))); }
		}
	}
	// the brow drawing up into ridges, more of them the further in
	if a > 0.28 {
		let n = 1 + ((a - 0.28) * 6.0).floor().to_int();
		for i in 0..n {
			let y = -hh * (0.42 + 0.13 * i);
			let wdt = 0.62 - 0.06 * i;
			ink.append(new_polyline(shapes::curve([P.call(-hw * wdt, y + hh * 0.07), P.call(0, y - hh * 0.04), P.call(hw * wdt, y + hh * 0.07)], 5)));
		}
	}
	c.add(ink, wake::even(wake::card_ink(), "Ink Pen", lw, 0.7, 0.92));
	// a woman's hair, loose in the dark
	let hair = new_path();
	if a < 0.2 {
		let n = if a < 0.01 { 11 } else { 5 };
		for i in 0..n {
			let s = -1.25 + 2.5 * i / (n - 1);
			let base = vec2(hw * s.sin() * 0.98, -hh * s.cos() * 0.98);
			let out = vec2(s.sin(), -s.cos());
			let side = vec2(-out.y, out.x);
			let len = hh * (0.7 + 0.5 * chance::of(sd, i, 1)) * (if a < 0.01 { 1.4 } else { 0.8 });
			hair.append(new_polyline(shapes::curve([P.call(base.x, base.y), P.call(base.x + out.x * len * 0.35 + side.x * 8.0, base.y + out.y * len * 0.35 + side.y * 8.0), P.call(base.x + out.x * len * 0.7 - side.x * 10.0, base.y + out.y * len * 0.7 - side.y * 10.0), P.call(base.x + out.x * len + side.x * 6.0, base.y + out.y * len + side.y * 6.0)], 6)));
		}
	}
	hair
}

// The outline of a face as chamber_face draws it, grown by g: a hole to
// keep the dark off it.
fn face_hole(at, phi, hw, hh, a, g) {
	let rim = [];
	for j in 0..48 {
		let s = 2.0 * PI() * j / 48.0;
		let up = s.cos();
		let frill = 1.0 + max(a - 0.6, 0.0) * 0.22 * (s * 9.0).cos();
		let x = (hw * frill + g) * s.sin() * (if up < 0.0 { 1.0 - (0.34 - 0.22 * a) * up * up } else { 1.0 + 0.16 * a * up });
		let y = -(hh * frill + g) * up * (if up > 0.0 { 1.0 + 0.22 * a } else { 1.0 - 0.08 * a });
		rim.push(at + vec2(x, y).rotated(phi));
	}
	shapes::closed(rim)
}

// ---- where everything is ----

let DT = (2.0 * PI() - BODY) / 14.0;
// the faces: the woman's in the body chamber, fourteen more inward
let faces = [];
for k in 0..15 {
	let t = if k == 0 { TM - BODY * 0.5 } else { TM - BODY - (k - 0.5) * DT - 0.28 * DT };
	let r_out = rad(t);
	let r_in = r_out / 2.2;
	let r_mid = (r_out + r_in) / 2.0;
	let hh = if k == 0 { 76.0 } else { 0.31 * (r_out - r_in) };
	let hw = if k == 0 { 60.0 } else { min(0.33 * r_mid * DT, 0.8 * hh) };
	let at = C + shapes::polar(t) * (r_mid + (if k == 0 { 6.0 } else { 0.0 }));
	faces.push(#{ at: at, phi: t - PI() / 2.0, hw: hw, hh: hh, a: k / 14.0, eyes: [eyes[2 * k], eyes[2 * k + 1]] });
}
// the piece of her, past the last face
let t_piece = TM - 2.0 * PI() - DT * 0.62;
let r_po = rad(t_piece);
let piece_at = C + shapes::polar(t_piece) * ((r_po + r_po / 2.2) / 2.0);
let piece = wake::shard(story::shard_of("chambered"), piece_at, 44.0, t_piece, story::piece_letter("chambered"));

// the arms: one out of the mouth and down to her with the mask, one over
// the lip, holding the ladder
let MASK = vec2(234, 1318);
let arm_a = [vec2(604, 798), vec2(522, 846), vec2(432, 920), vec2(372, 1000), vec2(330, 1100), vec2(298, 1186), vec2(276, 1246)];
let arm_a_w = [36.0, 34.0, 30.0, 27.0, 25.0, 22.0, 19.0];
let arm_b = [vec2(566, 878), vec2(528, 920), vec2(502, 966), vec2(492, 1004)];
let arm_b_w = [30.0, 27.0, 24.0, 20.0];
let fingers_a = [];
for i in 0..4 {
	let x = -16.0 + 11.0 * i;
	fingers_a.push([MASK + vec2(x + 14.0, -64.0), MASK + vec2(x + 8.0, -50.0), MASK + vec2(x + 2.0, -38.0)]);
}
let thumb_a = [MASK + vec2(40, -40), MASK + vec2(38, -22), MASK + vec2(30, -6)];
let fingers_b = [];
for i in 0..3 { fingers_b.push([vec2(486, 1002 + i * 11), vec2(470, 1006 + i * 11), vec2(460, 1012 + i * 11)]); }
let arm_shape = |g| {
	let p = new_path();
	p.append(shapes::closed(shapes::tube(arm_a, arm_a_w.map(|w| w + g * 2.0))));
	p.append(shapes::closed(shapes::tube(arm_b, arm_b_w.map(|w| w + g * 2.0))));
	for f in fingers_a { p.append(shapes::closed(shapes::tube(f, [9.0 + g * 2.0, 8.0 + g * 2.0, 7.0 + g * 2.0]))); }
	p.append(shapes::closed(shapes::tube(thumb_a, [10.0 + g * 2.0, 9.0 + g * 2.0, 7.0 + g * 2.0])));
	for f in fingers_b { p.append(shapes::closed(shapes::tube(f, [9.0 + g * 2.0, 8.5 + g * 2.0, 7.0 + g * 2.0]))); }
	p
};
let mask_shape = |g| wake::oval(MASK, 34.0 + g, (44.0 + g) / (34.0 + g));
// the shell's outline, grown by g
let outline_at = |g| {
	let pts = [];
	for j in 0..=240 {
		let t = TM - 2.0 * PI() + 2.0 * PI() * j / 240.0;
		pts.push(sp(t, 1.04) + shapes::polar(t) * g);
	}
	shapes::closed(pts)
};
let outline = outline_at.call(0.0);
// what the washes keep off: the shell (its own dark is laid in it), the
// arms and the mask (bare paper)
let bare_at = |g| outline_at.call(g).append(arm_shape.call(g)).append(mask_shape.call(g));

// ---- the night ----

let sky = new_canvas();
wake::wash_bare(sky, wake::rect(-30, -30, W + 30, HORIZON + 16), new_path(), bare_at, wake::indigo(), #{ w: 42.0 });
wake::wash_bare(sky, wake::rect(-30, -30, W + 30, 560), new_path(), bare_at, wake::night(), #{ w: 42.0, gap: 24.0, lo: 0.45, hi: 0.75 });
let stars = new_path();
for k in 0..90 {
	let p = vec2(W * chance::of(4, k, 1), 20 + 940 * chance::of(4, k, 2) * chance::of(4, k, 5));
	if p.x < 500 && p.y > 200 && p.y < 860 { continue; }
	stars.append(new_circle(p, if chance::of(4, k, 3) > 0.9 { 1.8 } else { 1.0 }));
}
stars.erase_inside(new_path().append(wake::oval(C, R * 0.8, 1.0)).append(outline).append(arm_shape.call(10.0)), #{ fill_rule: "nonzero" });
sky.add(stars, wake::even(wake::cold(), "Ink Pen", 1.6, 0.6, 0.9));
wake::far_moon(sky, vec2(990, 150), 38.0);

// ---- the bay ----

let water = new_canvas();
wake::wash_bare(water, wake::rect(-30, HORIZON + 2, W + 30, H + 30), new_path(), bare_at, wake::sea(), #{ w: 32.0 });
wake::wash_bare(water, wake::rect(-30, 1300, W + 30, H + 30), new_path(), bare_at, wake::night(), #{ w: 32.0, gap: 24.0, lo: 0.35, hi: 0.6 });
let ripples = new_path();
let gold_ripples = new_path();
for k in 0..340 {
	let y = HORIZON + 8 + (H - HORIZON) * chance::of(6, k, 1);
	let depth = (y - HORIZON) / (H - HORIZON);
	let x = -20 + (W + 40) * chance::of(6, k, 2);
	let len = 8 + 50 * depth * chance::of(6, k, 3);
	if x > 520 && x < 1110 && y < 1170 && chance::of(6, k, 4) > 0.3 {
		gold_ripples.append(new_line(vec2(x - len, y), vec2(x + len, y + 1)));
	} else {
		ripples.append(new_line(vec2(x - len, y), vec2(x + len, y + 1)));
	}
}
let keep_clear = arm_shape.call(6.0).append(mask_shape.call(4.0)).append(outline);
ripples.erase_inside(keep_clear, #{ fill_rule: "nonzero" });
gold_ripples.erase_inside(keep_clear, #{ fill_rule: "nonzero" });
water.add(ripples, wake::tapered(wake::glow(), "Ink Pen", 1.6, 0.2, 0.8));
water.add(gold_ripples, wake::tapered(wake::gold(), "Ink Pen", 1.8, 0.3, 0.85));

// ---- the shell ----

let shell = new_canvas();
// its chambers' dark, the faces, the piece and the arms left bare
let bare = new_path().append(piece.hole);
for f in faces { bare.append(face_hole(f.at, f.phi, f.hw, f.hh, f.a, 10.0)); }
bare.append(arm_shape.call(10.0));
wake::velvet(shell, outline, bare, wake::night(), #{ w: 6.0 });
// the nacre's cold sheen along each chamber's floor
let sheen = new_path();
let sheen_pts = [];
for j in 0..=300 { sheen_pts.push(sp(TM - 4.5 * PI() + 4.5 * PI() * j / 300.0, 0.93)); }
sheen.append(new_polyline(sheen_pts));
shell.add(sheen, wake::tapered(wake::glow(), "Ink Pen", 2.4, 0.3, 0.75));
// the faces
let hair = new_path();
for (f, k) in faces {
	hair.append(chamber_face(shell, f.at, f.phi, f.hw, f.hh, f.a, f.eyes, LOOK, 40 + k));
}
hair.erase_inside(arm_shape.call(4.0), #{ fill_rule: "nonzero" });
shell.add(hair, wake::tapered(wake::gold(), "Ink Pen", 1.5, 0.3, 0.9));
// the septa, each bowed back from the mouth, and the siphuncle threading them
let septa = new_path();
let siph = [];
let septa_t = [];
for k in 0..15 { septa_t.push(TM - BODY - k * DT); }
let j = 1;
while rad(TM - 2.0 * PI() - j * DT * 1.3) > 30.0 { septa_t.push(TM - 2.0 * PI() - j * DT * 1.3); j += 1; }
for t in septa_t {
	let ro = rad(t);
	let ri = ro / 2.2;
	let p0 = C + shapes::polar(t) * (ri * 1.02);
	let p1 = C + shapes::polar(t) * (ro * 0.98);
	let mid = C + shapes::polar(t - DT * 0.3) * ((ri + ro) / 2.0);
	septa.append(shapes::shape(shapes::tube([p0, mid, p1], [max(ro * 0.022, 2.0), max(ro * 0.016, 1.6), max(ro * 0.022, 2.0)])));
	siph.push(C + shapes::polar(t - DT * 0.26) * (ri + (ro - ri) * 0.3));
}
septa.erase_inside(arm_shape.call(2.0), #{ fill_rule: "nonzero" });
wake::gold_leaf(shell, septa, #{ leaf: 0.0, edge: 0.6 });
let siph_clear = new_path().append(arm_shape.call(4.0)).append(piece.hole);
for f in faces { siph_clear.append(face_hole(f.at, f.phi, f.hw, f.hh, f.a, 6.0)); }
shell.add(new_polyline(siph).erase_inside(siph_clear, #{ fill_rule: "nonzero" }), wake::even(wake::glow(), "Ink Pen", 0.9, 0.6, 0.85));
// the wall, spiralling in from the mouth's lip to the heart, its outer turn
// striped short and long
let wall_pts = [];
let wall_w = [];
let n_wall = 260;
for j in 0..=n_wall {
	let t = TM - 5.5 * PI() + 5.5 * PI() * j / n_wall;
	wall_pts.push(sp(t, 1.0));
	wall_w.push(max(rad(t) * 0.068, 2.0));
}
let wall = shapes::shape(shapes::tube(wall_pts, wall_w));
let wall_c = new_path().append(wall);
wall_c.erase_inside(arm_shape.call(2.0), #{ fill_rule: "nonzero" });
wake::gold_leaf(shell, wall_c, #{ leaf: 2.2, edge: 0.9 });
// the stripes: from the lip inward, a short one a dot, a long one a dash
let unit = 15.0;
let marks_at = [];
let s = 60.0;
let prev = -1;
for m in stripes {
	if m == 0 { s += unit * 2.0; } else {
		marks_at.push([s, m]);
		s += unit * 2.0;
	}
}
let stripe_p = new_path();
for q in marks_at {
	// the angle at arc length q[0] in from the lip: the spiral's arc is r dt
	// nearly
	let t = TM;
	let d = 0.0;
	while d < q[0] { t -= 0.002; d += rad(t) * 0.002 * 1.008; }
	let w = rad(t) * 0.068;
	let outer = C + shapes::polar(t) * (rad(t) + w * 0.5);
	let reach = if q[1] == 1 { 0.45 } else { 1.0 };
	let inner = C + shapes::polar(t) * (rad(t) + w * 0.5 - w * reach);
	stripe_p.append(new_line(outer, inner));
}
shell.add(stripe_p, wake::even("#2a1606", "Rough Ink", 3.2, 0.85, 0.95));
// the bay about its foot
let foot = new_path();
for k in 0..9 {
	let y = HORIZON + 2 + k * 2.4;
	let x0 = 600 + 40 * chance::of(8, k, 1);
	foot.append(new_line(vec2(x0, y), vec2(x0 + 140 + 200 * chance::of(8, k, 2), y + 1)));
}
shell.add(foot, wake::tapered(wake::glow(), "Ink Pen", 1.6, 0.3, 0.8));

// ---- the white arms, the mask ----

let arms = new_canvas();
let contour = new_path();
contour.append(shapes::shape(shapes::tube(arm_a, arm_a_w)));
contour.append(shapes::shape(shapes::tube(arm_b, arm_b_w)));
let skin = contour.copy();
arms.add(skin.hatch(9.0, #{ angle: [0.9], roughness: 1.5 }), wake::even(wake::bone(), "Ink Pen", 0.3, 0.3, 0.5));
let shade = new_path();
for pair in [[arm_a, arm_a_w], [arm_b, arm_b_w]] {
	let aw = pair[1];
	let mid = shapes::curve(pair[0], 6);
	for j in 1..mid.len() - 1 {
		if j % 2 == 1 { continue; }
		let tan = (mid[j + 1] - mid[j - 1]).normalized();
		let side = vec2(-tan.y, tan.x);
		let w = 0.5 * (aw[0] + (aw[aw.len() - 1] - aw[0]) * j / (mid.len() - 1));
		shade.append(new_polyline(shapes::curve([mid[j] + side * (w * 0.92), mid[j] + side * (w * 0.55) + tan * 2.0, mid[j] + side * (w * 0.15)], 3)));
	}
}
arms.add(shade, wake::tapered(wake::bone(), "Ink Pen", 0.6, 0.3, 0.85));
arms.add(contour, wake::tapered(wake::card_ink(), "Ink Pen", 0.9, 0.5, 0.95));
// bone under the skin: the shade on the side from the moon, the elbow
let bone = new_path();
bone.append(new_polyline(shapes::curve(shapes::offset(arm_a, 8.0), 4)));
bone.append(new_polyline(shapes::curve([vec2(380, 988), vec2(366, 1004), vec2(352, 1012)], 3)));
bone.append(new_polyline(shapes::curve(shapes::offset(arm_b, 6.0), 4)));
arms.add(bone, wake::tapered(wake::bone(), "Ink Pen", 1.4, 0.3, 0.85));
// the mask: her own face as a girl, its eyes holes onto the dark
let mask = new_path();
mask.append(mask_shape.call(0.0));
mask.append(new_polyline(shapes::curve([MASK + vec2(3, -6), MASK + vec2(5, 8), MASK + vec2(1, 12)], 3)));
mask.append(new_polyline(shapes::curve([MASK + vec2(-9, 22), MASK + vec2(0, 25), MASK + vec2(9, 22)], 3)));
mask.append(new_polyline(shapes::curve([MASK + vec2(-6, 27), MASK + vec2(0, 30), MASK + vec2(6, 27)], 3)));
arms.add(mask, wake::even(wake::card_ink(), "Ink Pen", 0.8, 0.7, 0.92));
let holes_m = new_path();
for s in [-1.0, 1.0] { holes_m.append(wake::oval(MASK + vec2(s * 13.0, -8.0), 7.5, 0.5)); }
wake::velvet(arms, holes_m, new_path(), wake::night(), #{ w: 2.4 });
// a ribbon through it, tied behind
arms.add(new_polyline(shapes::curve([MASK + vec2(-34, -10), MASK + vec2(-46, -2), MASK + vec2(-52, 14), MASK + vec2(-46, 30)], 5)), wake::tapered(wake::blood(), "Ink Pen", 1.6, 0.4, 0.9));
// her fingers over its rim, the thumb along its side
let hand = new_path();
for f in fingers_a { hand.append(shapes::shape(shapes::tube(f, [9.0, 8.0, 7.0]))); }
hand.append(shapes::shape(shapes::tube(thumb_a, [10.0, 9.0, 7.0])));
for f in fingers_b { hand.append(shapes::shape(shapes::tube(f, [9.0, 8.5, 7.0]))); }
arms.add(hand, wake::even(wake::card_ink(), "Ink Pen", 0.7, 0.7, 0.92));

// ---- the ladder of words, its last rung drowned ----

let ladder = new_canvas();
let LT = vec2(410, 958);
let RT = vec2(500, 968);
let LF = vec2(300, 1590);
let RF = vec2(470, 1598);
let SURFACE = 1468.0;
let rails = new_path();
rails.append(shapes::shape(shapes::tube([LT, LF], [10.0, 14.0])));
rails.append(shapes::shape(shapes::tube([RT, RF], [10.0, 14.0])));
let words = story::ladder();
let shown = story::ladder_shown();
let rungs_up = new_path();
let rungs_under = new_path();
let stubs = new_path();
let words_c = new_canvas();
for i in 0..7 {
	let t = 0.1 + 0.125 * i;
	let l = LT + (LF - LT) * t;
	let r = RT + (RF - RT) * t;
	let thick = 18.0 + 10.0 * t;
	let rung = shapes::shape(shapes::tube([l, r], [thick, thick]));
	if i == 6 {
		rungs_under.append(rung);
	} else if shown[i] {
		rungs_up.append(rung);
		words_c.add(write_at(words[i], (l + r) / 2.0 + vec2(0, 1), wake::card_hand(13.0 + 8.0 * t) + #{ turn: (r - l).angle() }));
	} else {
		// broken off: a stub at each rail
		stubs.append(shapes::shape(shapes::tube([l, l + (r - l) * 0.16], [thick, thick * 0.8])));
		stubs.append(shapes::shape(shapes::tube([r, r + (l - r) * 0.12], [thick, thick * 0.8])));
	}
}
let rails_up = rails.copy().erase_inside(wake::rect(-30, SURFACE, W + 30, H + 40), #{ fill_rule: "nonzero" });
let rails_under = rails.copy().erase_inside(wake::rect(-30, -30, W + 30, SURFACE), #{ fill_rule: "nonzero" });
let grip = new_path();
for f in fingers_b { grip.append(shapes::shape(shapes::tube(f, [11.0, 10.5, 9.0]))); }
rails_up.erase_inside(grip, #{ fill_rule: "nonzero" });
wake::gold_leaf(ladder, rails_under.append(rungs_under), #{ dim: true, edge: 0.6 });
wake::gold_leaf(ladder, rails_up, #{ leaf: 0.0, edge: 0.8 });
wake::gold_leaf(ladder, rungs_up, #{ leaf: 0.0, edge: 0.8 });
wake::gold_leaf(ladder, stubs, #{ leaf: 0.0, edge: 0.8 });
ladder.add(words_c);
// the surface where it goes under, rippling over the drowned rung
let under = new_path();
for k in 0..14 {
	let y = SURFACE + 4.0 + k * 9.0;
	let x0 = 280 + 30 * chance::of(9, k, 1);
	under.append(new_line(vec2(x0, y), vec2(x0 + 150 + 60 * chance::of(9, k, 2), y + 1)));
}
ladder.add(under, wake::tapered(wake::glow(), "Ink Pen", 1.8, 0.3, 0.85));

// ---- Ysolt at the quay's end, the mask held out to her; no shadow ----

let quay = wake::quay(246.0, 1500.0);
let her = wake::ysolt(YSOLT, K);

// ---- her writing ----

let words = new_canvas();
words.add(wake::heading(story::night("chambered"), story::name("chambered"), vec2(80, 96)));
words.add(wake::notes(story::text("chambered"), story::song("chambered"), vec2(74, 248), 400, 25.0));
let folio = wake::folio(story::page_number("chambered"), vec2(1128, 68));

let page = new_page(#{ name: "chambered", size: vec2(W, H) });
let all = new_canvas();
all.add(sky).add(water).add(shell).add(piece.canvas).add(ladder).add(arms).add(quay).add(her).add(words).add(folio);
page.add(all);
journal_entry.add(page);
