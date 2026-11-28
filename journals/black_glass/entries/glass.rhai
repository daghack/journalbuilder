// Night the sixth: the glass Aurel silvered for their wedding, a Varn
// mirror in a border of etched glass, snow stars cut in it; in it, by one
// candle, the face she drew exactly as it showed her, to prove she is who
// she has always been. It is the drowned girl's face, line for line, her
// mark on our right; but it is drawn from a glass, so on her it is under
// her right eye: Ione's. One garnet at her ear (the other is in the ice, at
// D4). On the glass, written in a breath, in the other hand: this is my
// face. On the dresser the candle, and in the drawer the red mitten, the
// right one, Ione's half of the pair.

import "lib/inks" as inks;
import "lib/shapes" as shapes;
import "lib/leaves" as leaves;
import "lib/engraving" as engraving;
import "lib/chance" as chance;
import "lib/story" as story;
import "lib/black_glass" as bg;

const INK = bg::ink();
const NIGHT = bg::night();
const SHADOW = bg::shadow();
seed(161);

let leaf = bg::leaf("glass", 51);
bg::heading(leaf, story::night("glass"), 0.8125, story::ice_moon("glass"));

let M = vec2(600, 606);
const RX = 262.0;
const RY = 352.0;
let FC = vec2(600, 576);
const FS = 300.0;
const FT = 0.0;
let fp = |x, y| FC + (vec2(x, y) * FS).rotated(FT);
let curve = |list| { let pts = []; for q in list { pts.push(fp.call(q[0], q[1])); } shapes::curve(pts, 6) };
let glass = shapes::closed(shapes::ellipse_points(M, RX, RY, 120));

// ---- her face, as the glass showed it: the drowned girl's, line for line ----

let face_list = [[0.0, -0.55], [0.17, -0.53], [0.27, -0.45], [0.32, -0.3], [0.335, -0.1], [0.315, 0.1], [0.26, 0.28], [0.17, 0.42], [0.07, 0.5], [0.0, 0.515],
	[-0.07, 0.5], [-0.17, 0.42], [-0.26, 0.28], [-0.315, 0.1], [-0.335, -0.1], [-0.32, -0.3], [-0.27, -0.45], [-0.17, -0.53]];
let face_pts = [];
for q in face_list { face_pts.push(fp.call(q[0], q[1])); }
let face = shapes::shape(shapes::loop_curve(face_pts, 6));
let neck = shapes::shape(shapes::loop_curve([fp.call(-0.13, 0.38), fp.call(0.13, 0.38), fp.call(0.14, 0.62), fp.call(0.0, 0.66), fp.call(-0.14, 0.62)], 5));
let ink = new_canvas();
let line = |list, style| { ink.add(new_polyline(curve.call(list)), style); };
let tube = |list, widths| { let pts = []; for q in list { pts.push(fp.call(q[0], q[1])); } shapes::shape(shapes::tube(pts, widths)) };
let eye_holes = new_path();
for sd in [-1.0, 1.0] {
	ink.add(shapes::shape(shapes::loop_curve([fp.call(sd * 0.04, -0.1), fp.call(sd * 0.12, -0.135), fp.call(sd * 0.23, -0.115), fp.call(sd * 0.25, -0.07), fp.call(sd * 0.2, -0.1), fp.call(sd * 0.12, -0.112), fp.call(sd * 0.06, -0.095)], 5)).hatch(1.7, #{ angle: [0.9], roughness: 0.4 }), inks::fine(SHADOW, 0.55));
	// open, looking out of the glass at whoever looks in
	let e = art::eye(fp.call(sd * 0.142, -0.066), FS * 0.175, #{ seed: if sd < 0.0 { 11 } else { 12 }, openness: 0.3, gaze: 0.05, gaze_angle: PI() / 2.0, messiness: 0.12 });
	ink.add(e.lines, inks::detail(INK, 0.9));
	ink.add(e.rim, inks::fine(bg::glacier(), max(e.iris_radius / 8.0, 0.5)));
	ink.add(inks::solid(new_circle(fp.call(sd * 0.142, -0.064), e.iris_radius * 0.36), 0.8), inks::fill(NIGHT, 0.8));
	ink.add(new_polyline(shapes::curve([fp.call(sd * 0.07, -0.086), fp.call(sd * 0.14, -0.1), fp.call(sd * 0.215, -0.082)], 5)), inks::fine(INK, 0.6));
	ink.add(tube.call([[sd * 0.035, -0.145], [sd * 0.1, -0.172], [sd * 0.17, -0.178], [sd * 0.245, -0.152]], [1.6, 3.4, 2.4, 0.6]).hatch(0.9, #{ angle: [0.25] }), inks::fine(INK, 0.8));
	ink.add(shapes::shape(shapes::loop_curve([fp.call(sd * 0.21, 0.02), fp.call(sd * 0.3, 0.0), fp.call(sd * 0.31, 0.12), fp.call(sd * 0.25, 0.24), fp.call(sd * 0.22, 0.14)], 5)).hatch(2.2, #{ angle: [1.1], roughness: 0.5 }), inks::fine(SHADOW, 0.5));
}
ink.add(tube.call([[0.03, -0.1], [0.038, 0.0], [0.05, 0.08], [0.068, 0.13]], [0.8, 3.0, 4.0, 2.0]).hatch(1.6, #{ angle: [1.0] }), inks::fine(SHADOW, 0.6));
line.call([[-0.075, 0.125], [-0.062, 0.147], [-0.03, 0.152]], inks::detail(INK, 1.0));
line.call([[0.072, 0.125], [0.06, 0.147], [0.03, 0.152]], inks::detail(INK, 1.1));
line.call([[-0.022, 0.158], [0.0, 0.162], [0.022, 0.158]], inks::fine(INK, 0.7));
for sd in [-1.0, 1.0] { ink.add(inks::solid(shapes::closed(shapes::ellipse_points(fp.call(sd * 0.035, 0.152), 3.2, 1.7, 10)), 0.9), inks::fill(INK, 0.9)); }
line.call([[-0.016, 0.168], [-0.02, 0.21], [-0.024, 0.236]], inks::fine(SHADOW, 0.5));
line.call([[0.016, 0.168], [0.02, 0.21], [0.024, 0.236]], inks::fine(SHADOW, 0.5));
// the mouth, shut
line.call([[-0.112, 0.262], [-0.065, 0.238], [-0.026, 0.228], [0.0, 0.237], [0.026, 0.228], [0.065, 0.238], [0.112, 0.262]], inks::detail(INK, 1.0));
line.call([[-0.115, 0.264], [-0.05, 0.268], [0.0, 0.272], [0.05, 0.268], [0.115, 0.264]], inks::detail(INK, 1.2));
line.call([[-0.088, 0.278], [-0.045, 0.306], [0.0, 0.315], [0.045, 0.306], [0.088, 0.278]], inks::fine(INK, 0.9));
ink.add(shapes::closed(curve.call([[-0.11, 0.262], [-0.06, 0.243], [0.0, 0.246], [0.06, 0.243], [0.11, 0.262], [0.05, 0.264], [0.0, 0.266], [-0.05, 0.264]])).hatch(1.3, #{ angle: [0.7] }), inks::fine(SHADOW, 0.7));
ink.add(shapes::closed(curve.call([[-0.088, 0.276], [0.0, 0.276], [0.088, 0.276], [0.05, 0.296], [0.0, 0.303], [-0.05, 0.296]])).hatch(1.8, #{ angle: [0.7] }), inks::fine(SHADOW, 0.55));
line.call([[-0.04, 0.345], [0.0, 0.352], [0.04, 0.345]], inks::fine(SHADOW, 0.7));
// the mark: on our right, as on the drowned girl's
ink.add(inks::solid(new_circle(fp.call(0.16, 0.03), 3.9), 0.9), inks::fill(INK, 0.9));
// the candle is on our left: the far side of her face in its shadow
ink.add(face.hatch(2.8, #{ angle: [1.0], roughness: 0.6 }).erase_inside(shapes::closed(shapes::ellipse_points(fp.call(-0.07, 0.12), FS * 0.32, FS * 0.62, 40)), #{ fill_rule: "nonzero" }), inks::fine(SHADOW, 0.45));
// the shadow her jaw throws on her throat, and down its far side
let under_jaw = shapes::closed(curve.call([[-0.15, 0.4], [-0.07, 0.48], [0.0, 0.5], [0.07, 0.48], [0.15, 0.4], [0.14, 0.5], [0.06, 0.57], [0.0, 0.58], [-0.06, 0.57], [-0.13, 0.5]]));
ink.add(under_jaw.hatch(1.6, #{ angle: [0.9], roughness: 0.4 }).erase_outside(neck, #{ fill_rule: "nonzero" }), inks::fine(SHADOW, 0.6));
ink.add(neck.hatch(2.6, #{ angle: [1.0], roughness: 0.6 }).erase_outside(bg::rect(FC.x + FS * 0.06, FC.y, FC.x + FS * 0.3, FC.y + FS), #{ fill_rule: "nonzero" }), inks::fine(SHADOW, 0.5));
line.call([[0.27, 0.27], [0.17, 0.42], [0.07, 0.5], [0.0, 0.515]], inks::fine(INK, 0.8));
// her ears, and one garnet: the other is in the ice
let ears = new_path();
for sd in [-1.0, 1.0] { ears.append(shapes::shape(shapes::loop_curve([fp.call(sd * 0.32, -0.08), fp.call(sd * 0.37, -0.1), fp.call(sd * 0.38, 0.0), fp.call(sd * 0.35, 0.1), fp.call(sd * 0.315, 0.12)], 5))); }
let garnet_at = fp.call(-0.35, 0.16);
let garnet = shapes::closed([garnet_at + vec2(0, -4), garnet_at + vec2(5, 3), garnet_at + vec2(6, 10), garnet_at + vec2(4, 16), garnet_at + vec2(0, 19), garnet_at + vec2(-4, 16), garnet_at + vec2(-6, 10), garnet_at + vec2(-5, 3)]);
let red_ink = new_canvas();
red_ink.add(inks::solid(garnet.copy(), 1.0).erase_inside(shapes::closed(shapes::ellipse_points(garnet_at + vec2(-2, 7), 1.6, 2.8, 10)), #{ fill_rule: "nonzero" }), inks::fill(bg::red(), 1.0));
red_ink.add(garnet.copy(), inks::detail(INK, 0.8));
red_ink.add(new_line(fp.call(-0.35, 0.12), garnet_at + vec2(0, -4)), inks::detail(INK, 0.8));
ink.add(ears.copy(), inks::fine(INK, 0.8));

// ---- her hair, put up: dark, and the candle along its waves ----

let hair = shapes::shape(shapes::loop_curve([fp.call(-0.36, -0.06), fp.call(-0.42, -0.3), fp.call(-0.36, -0.58), fp.call(-0.16, -0.74), fp.call(0.08, -0.78), fp.call(0.28, -0.7), fp.call(0.42, -0.5), fp.call(0.44, -0.24), fp.call(0.37, -0.04), fp.call(0.31, -0.3), fp.call(0.17, -0.5), fp.call(0.0, -0.53), fp.call(-0.17, -0.5), fp.call(-0.31, -0.3)], 6));
let bun = shapes::closed(shapes::ellipse_points(fp.call(0.02, -0.82), FS * 0.21, FS * 0.12, 30));
let shine = new_path();
// the candle, on our left, along the waves of it
for k in 0..16 {
	let r = 0.37 + 0.11 * chance::of(5, k, 1);
	let a0 = -PI() * (0.98 - 0.42 * chance::of(5, k, 2));
	let span = 0.25 + 0.3 * chance::of(5, k, 3);
	let pts = [];
	for j in 0..=10 {
		let b = a0 + span * j / 10.0;
		let rr = r + 0.004 * (j * 0.9 + k).sin();
		pts.push(fp.call(rr * b.cos() * 1.06, -0.12 + rr * 1.3 * b.sin()));
	}
	shine.append(shapes::sliver(pts, 2.2 + 2.0 * chance::of(5, k, 4)));
}
for k in 0..7 {
	let c = fp.call(0.02, -0.82);
	let a0 = -PI() * 0.92 + 0.12 * k;
	let pts = [];
	for j in 0..=8 { let b = a0 + 0.7 * j / 8.0; pts.push(c + vec2(b.cos() * FS * (0.12 + 0.012 * k), b.sin() * FS * (0.07 + 0.006 * k))); }
	shine.append(shapes::sliver(pts, 2.2));
}
// a lock come loose, down past her ear
let loose = curve.call([[0.36, -0.12], [0.41, 0.06], [0.38, 0.26], [0.43, 0.42]]);
let hair_ink = new_canvas();
engraving::mass(hair_ink, new_path().append(hair.copy()).append(bun.copy()), shine.copy(), NIGHT, 1.3);
hair_ink.add(new_polyline(loose), inks::detail(NIGHT, 1.6));

// ---- her collar: a high band of lace ----

let collar = shapes::closed([fp.call(-0.17, 0.56), fp.call(0.17, 0.56), fp.call(0.2, 0.7), fp.call(0.52, 0.78), fp.call(0.7, 0.98), fp.call(-0.7, 0.98), fp.call(-0.52, 0.78), fp.call(-0.2, 0.7)]);
let lace = new_path();
for k in 0..15 {
	let t = k / 14.0;
	let at = fp.call(-0.16 + 0.32 * t, 0.62);
	lace.append(new_circle(at, 3.2));
	lace.append(new_circle(at + vec2(0, 11), 2.0));
}
for k in 0..26 {
	let t = k / 25.0;
	let at = fp.call(-0.6 + 1.2 * t, 0.78 + 0.12 * (2.0 * t - 1.0).abs() * -1.0 + 0.12);
	lace.append(shapes::closed(shapes::arc_points(at, 7.5, 0.0, PI(), 8)));
}
lace.append(shapes::sliver(curve.call([[-0.2, 0.7], [-0.45, 0.76], [-0.66, 0.94]]), 3.2));

// ---- the glass: its dark, the candle in it, a breath on it ----

let FLAME_IN = M + vec2(-176, 190);
let breath_at = M + vec2(120, 250);
let fog_pts = [];
for j in 0..36 {
	let a = 2.0 * PI() * j / 36.0;
	let r = 1.0 + 0.07 * (a * 5.0).sin() + 0.05 * (a * 9.0 + 1.0).sin();
	fog_pts.push(breath_at + vec2(a.cos() * 118.0 * r, a.sin() * 54.0 * r));
}
let fog = shapes::closed(fog_pts);
let flame_in = shapes::closed([FLAME_IN + vec2(0, -26), FLAME_IN + vec2(6, -10), FLAME_IN + vec2(6, -2), FLAME_IN + vec2(0, 4), FLAME_IN + vec2(-6, -2), FLAME_IN + vec2(-6, -10)]);
let candle_in = bg::rect(FLAME_IN.x - 9, FLAME_IN.y + 10, FLAME_IN.x + 9, FLAME_IN.y + 90);
let holes = new_path().append(face.copy()).append(neck.copy()).append(ears.copy()).append(shine.copy()).append(lace).append(fog.copy()).append(flame_in.copy()).append(candle_in.copy());
let dark = new_canvas();
let glow = bg::glow([[0.0, "#3b5864"], [0.35, bg::deep()], [1.0, NIGHT]], FLAME_IN, 760.0);
bg::dark_about(dark, glass, holes, FC + vec2(-60, 40), 0.82, [210.0, 270.0, 330.0, 390.0], [0.32, 0.44, 0.56, 0.68, 0.8], glow, 1.7);
// the candle in the glass: its wax shaded, its light
let in_ink = new_canvas();
in_ink.add(candle_in.hatch(2.0, #{ angle: [0.0] }).erase_inside(bg::rect(FLAME_IN.x - 9, FLAME_IN.y + 10, FLAME_IN.x - 2, FLAME_IN.y + 90), #{ fill_rule: "nonzero" }), inks::fine(SHADOW, 0.6));
in_ink.add(new_line(FLAME_IN + vec2(0, 4), FLAME_IN + vec2(0, 10)), inks::detail(INK, 0.9));
// the breath, and what was written in it, backwards
let finger = bg::ghost_hand(34.0);
finger.style = new_style(new_brush_style(NIGHT, "Rough Ink", 1.2, #{ min_pressure: 0.6, max_pressure: 0.9, pressure_profile: "taper", color_jitter: 0.05 }), new_handwriting_style(#{ glyph_rotation_jitter: 0.05, glyph_position_jitter: [1.2, 1.6], baseline_wander: 3.0 }));
let writing = bg::backwards_in(story::ghost("glass"), vec2(0, 0), 200, 0.0, finger);
let wb = writing.bounds();
writing.translate_by(breath_at - (wb.min + wb.max) / 2.0);
in_ink.add(fog, inks::fine(SHADOW, 0.4));

// ---- the frame: etched glass, snow stars cut in it ----

let frame = new_canvas();
let outer = shapes::closed(shapes::ellipse_points(M, RX + 58.0, RY + 58.0, 140));
let mid = shapes::closed(shapes::ellipse_points(M, RX + 30.0, RY + 30.0, 140));
frame.add(outer, inks::contour(INK, 1.5));
frame.add(mid, inks::detail(INK, 1.0));
frame.add(glass, inks::contour(INK, 1.4));
frame.add(shapes::closed(shapes::ellipse_points(M, RX + 64.0, RY + 64.0, 140)), inks::fine(INK, 0.7));
let segs = new_path();
for k in 0..24 {
	let a = 2.0 * PI() * k / 24.0;
	segs.append(new_line(M + vec2(a.cos() * (RX + 30.0), a.sin() * (RY + 30.0)), M + vec2(a.cos() * (RX + 58.0), a.sin() * (RY + 58.0))));
	let c = M + vec2((a + PI() / 24.0).cos() * (RX + 44.0), (a + PI() / 24.0).sin() * (RY + 44.0));
	let f = bg::flake(bg::ABC()[(k * 7) % 26], c, 9.0, a);
	let lines = new_path();
	for sg in f.segs { lines.append(new_line(sg[0], sg[1])); }
	segs.append(lines);
}
frame.add(segs, inks::fine(INK, 0.6));
// the etched border's sheen, and the bevel inside it
frame.add(shapes::closed(shapes::ellipse_points(M, RX + 30.0, RY + 30.0, 140)).hatch(3.4, #{ angle: [0.9], roughness: 0.6 }).erase_inside(glass, #{ fill_rule: "nonzero" }).erase_outside(shapes::closed(shapes::ellipse_points(M + vec2(30, 30), RX + 20.0, RY + 20.0, 100)), #{ fill_rule: "nonzero" }), inks::fine(SHADOW, 0.5));
// a crest of glass leaves at the top
let crest = new_path();
for k in 0..7 {
	let a = -PI() / 2.0 + (k - 3) * 0.26;
	let base = M + vec2(0, -(RY + 58.0));
	let tip = base + shapes::polar(a) * (52.0 + 18.0 * (3 - (k - 3).abs()));
	crest.append(shapes::closed(shapes::curve([base, (base + tip) / 2.0 + shapes::polar(a + PI() / 2.0) * 9.0, tip, (base + tip) / 2.0 + shapes::polar(a - PI() / 2.0) * 9.0], 4)));
	crest.append(new_line(base, tip));
}
frame.add(crest, inks::detail(INK, 0.9));

// ---- the dresser: the candle, the drawer, the mitten ----

let things = new_canvas();
let LEDGE = 1010.0;
things.add(bg::rect(170, LEDGE, 1030, LEDGE + 22), inks::contour(INK, 1.3));
things.add(bg::rect(170, LEDGE + 22, 1030, LEDGE + 30).hatch(1.6, #{ angle: [0.0] }), inks::fine(INK, 0.7));
things.add(bg::rect(200, LEDGE + 30, 1000, LEDGE + 140), inks::contour(INK, 1.2));
things.add(bg::rect(240, LEDGE + 44, 960, LEDGE + 124), inks::detail(INK, 1.0));
things.add(new_circle(vec2(600, LEDGE + 84), 7.0), inks::detail(INK, 1.0));
// the drawer a little out, its shadow under the ledge
things.add(bg::rect(240, LEDGE + 30, 960, LEDGE + 44).hatch(1.5, #{ angle: [0.0] }), inks::fine(INK, 0.8));
// the candle, on our left
let C = vec2(352, LEDGE);
things.add(shapes::closed([C + vec2(-34, 0), C + vec2(-26, -10), C + vec2(26, -10), C + vec2(34, 0)]), inks::contour(INK, 1.2));
things.add(bg::rect(C.x - 6, C.y - 54, C.x + 6, C.y - 10), inks::detail(INK, 1.0));
things.add(shapes::closed(shapes::ellipse_points(C + vec2(0, -56), 22.0, 5.0, 20)), inks::detail(INK, 1.0));
things.add(bg::rect(C.x - 9, C.y - 150, C.x + 9, C.y - 58), inks::detail(INK, 1.0));
things.add(new_polyline([C + vec2(-9, -150), C + vec2(-9, -140), C + vec2(-7, -132), C + vec2(-9, -126)]), inks::fine(INK, 0.7));
let flame = shapes::closed([C + vec2(0, -186), C + vec2(7, -168), C + vec2(7, -160), C + vec2(0, -153), C + vec2(-7, -160), C + vec2(-7, -168)]);
things.add(flame, inks::detail(INK, 0.9));
things.add(new_line(C + vec2(0, -153), C + vec2(0, -148)), inks::detail(INK, 1.0));
for k in 0..12 {
	let a = 2.0 * PI() * k / 12.0;
	things.add(new_line(C + vec2(0, -168) + shapes::polar(a) * 18.0, C + vec2(0, -168) + shapes::polar(a) * (28.0 + 8.0 * chance::of(9, k, 1))), inks::fine(SHADOW, 0.5));
}
// the mitten, the right one, hung over the drawer's edge by its cuff,
// its back to us, so its thumb on our right
let MT = vec2(820, LEDGE + 74);
let mitten = shapes::shape(shapes::loop_curve([MT + vec2(-24, -36), MT + vec2(24, -36), MT + vec2(26, 10), MT + vec2(18, 44), MT + vec2(0, 54), MT + vec2(-18, 44), MT + vec2(-26, 10)], 6));
let thumb = shapes::shape(shapes::loop_curve([MT + vec2(24, 0), MT + vec2(40, 14), MT + vec2(44, 30), MT + vec2(34, 34), MT + vec2(24, 22)], 6));
let cuff = bg::rect(MT.x - 26, MT.y - 52, MT.x + 26, MT.y - 34);
red_ink.add(inks::solid(new_path().append(mitten.copy()).append(thumb.copy()), 1.0), inks::fill(bg::red(), 1.0));
red_ink.add(inks::solid(cuff.copy(), 1.3), inks::fill(bg::red(), 1.3));
let knit = new_path();
for r in 0..6 { for c in 0..5 {
	let at = MT + vec2(-16 + 8 * c, -26 + 11 * r);
	knit.append(new_polyline([at + vec2(-3, -2.4), at + vec2(0, 2.4), at + vec2(3, -2.4)]));
} }
red_ink.add(knit, inks::fine("#4d0d0a", 0.6));
for k in 0..8 { red_ink.add(new_line(vec2(MT.x - 23 + 6.5 * k, MT.y - 52), vec2(MT.x - 23 + 6.5 * k, MT.y - 34)), inks::fine("#4d0d0a", 0.7)); }
red_ink.add(mitten, inks::detail(INK, 1.0));
red_ink.add(thumb, inks::detail(INK, 1.0));
red_ink.add(cuff, inks::detail(INK, 1.0));

let words = new_canvas();
words.add(bg::note(story::text("glass"), vec2(110, 1186), 980, 26.0));

leaf.figures.add(dark).add(hair_ink).add(ink).add(in_ink).add(writing).add(frame).add(things).add(red_ink).add(words);
journal_entry.add(bg::page(leaf));
