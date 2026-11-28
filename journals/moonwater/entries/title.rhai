// The title page. Under the book's name, an arched window on the Mere at
// night: the haunted moon, and about it the year's ring of thirteen moons,
// each month's name by the moon it's drawn as (which the crystals' moons
// are read by, and the choir's dates ordered by); before the moon, as its
// halo, the veiled one, standing on the water where the road begins, her
// eyes the only light in her. In the water, the first instruction.

import "lib/inks" as inks;
import "lib/chance" as chance;
import "lib/shapes" as shapes;
import "lib/leaves" as leaves;
import "lib/engraving" as engraving;
import "lib/moonwater" as mw;

const INK = mw::ink();
seed(1101);

let leaf = mw::leaf("title", 17, #{ stains: 2 });

// ---- the window ----

let L = 140.0;
let R = 1060.0;
let SPRING = 700.0;
let SILL = 1452.0;
let C = vec2(600, 640);
let arch_pts = [vec2(L, SILL)] + shapes::arch_points(vec2(L, SPRING), vec2(R, SPRING), 0.5, 40) + [vec2(R, SILL)];
let window = shapes::closed(arch_pts);
let frame = new_canvas();
frame.add(window, inks::contour(INK, 2.6));
frame.add(shapes::shape([vec2(L - 14, SILL + 14)] + shapes::arch_points(vec2(L - 14, SPRING), vec2(R + 14, SPRING), 0.5, 40) + [vec2(R + 14, SILL + 14)]), inks::detail(INK, 1.2));
frame.add(new_line(vec2(L - 30, SILL + 14), vec2(R + 30, SILL + 14)), inks::contour(INK, 2.0));
leaves::clear(leaf, shapes::closed([vec2(L - 30, SILL + 20)] + shapes::arch_points(vec2(L - 30, SPRING), vec2(R + 30, SPRING), 0.5, 40) + [vec2(R + 30, SILL + 20)]), 4);

// ---- what's in it ----

let moon = mw::haunted_moon(C, 196.0, 11);
let ring = mw::year_ring(C, 330.0, 66.0, #{ from: PI() * 0.78, sweep: PI() * 1.44 });
let her = mw::bride(vec2(600, 1356), 760.0);
let WATER = her.waterline;

// The far shore behind her, and the drowned church's spire out in the water.
let shore = mw::far_shore(WATER, L, R, 3, #{ spire: 900.0 });
let land = new_canvas();
engraving::mass(land, shore, new_path().append(ring.holes), INK, 1.2);

// The sky, down to the water, round the moon and the ring.
let sky_region = shapes::closed([vec2(L, WATER)] + shapes::arch_points(vec2(L, SPRING), vec2(R, SPRING), 0.5, 40) + [vec2(R, WATER)]);
let sky = mw::night_sky(sky_region, new_path().append(moon.glow).append(ring.holes).append(her.shape).append(shore), 3.6, 12, #{ centre: C, near: 250.0, far: 420.0, stars: 46 });

// Her: a mass of black, the moonlight on her edges and her eyes left bare,
// and the ring's medallions where it passes before her.
let figure = new_canvas();
let sheer = her.veil.hatch(3.2, #{ angle: [0.9], roughness: 0.5 }).erase_inside(her.shape, #{ fill_rule: "nonzero" }).erase_inside(ring.holes, #{ fill_rule: "nonzero" });
figure.add(sheer, inks::fine(INK, 0.9));
figure.add(her.veil.copy().erase_inside(her.shape, #{ fill_rule: "nonzero" }).erase_inside(ring.holes, #{ fill_rule: "nonzero" }), inks::detail(INK, 1.1));
figure.add(her.lace.erase_inside(ring.holes, #{ fill_rule: "nonzero" }), inks::detail(INK, 1.0));
engraving::mass(figure, her.shape, new_path().append(her.light).append(her.eyes).append(ring.holes), INK, 1.3);
let loose = mw::strands(vec2(572, 612), vec2(440, 566), 6, 22.0, 11);
figure.add(loose.erase_inside(her.shape, #{ fill_rule: "nonzero" }).erase_inside(ring.holes, #{ fill_rule: "nonzero" }), inks::fine(INK, 1.1));


// The water: black, the moon's road broken where she stands in it, a ring
// of ripple about her, and the note left bare in it.
let water = shapes::closed([vec2(L, WATER), vec2(R, WATER), vec2(R, SILL), vec2(L, SILL)]);
let said = leaves::note("No page of this book tells without another. She reads over my shoulder in the dark, and she cannot bear to turn a page back. Begin where the bells went down.", vec2(200, 1296), 800, #{ ink: INK, size: 28, turn: -0.006 });
let road = mw::road(600.0, WATER + 12.0, 1290.0, 120.0, 40.0, 13);
let ripples = new_path();
for k in 0..3 {
	let rx = 330.0 + k * 90.0;
	ripples.append(shapes::sliver(shapes::ellipse_points(vec2(600, WATER + 4 + k * 10), rx, 12 + k * 8, 60).filter(|p| p.y > WATER + 2.0), 6.0 - k * 1.2));
}
let wet = new_canvas();
engraving::black_water(wet, water, new_path().append(road).append(ripples).append(said.hole), INK, #{ gap: 2.8, weight: 2.0, seed: 11 });

leaf.figures.add(sky).add(moon.canvas).add(land).add(wet).add(figure).add(ring.canvas).add(said.canvas).add(frame);

// ---- the book's name ----

mw::heading(leaf, "MOONWATER", vec2(600, 96), 78.0);
let sub = leaves::centred("the hymnal of the drowned choir of the Mere", vec2(600, 172), leaves::note_hand(28.0, INK));
leaves::place(leaf, sub, 8);

mw::folio(leaf, 1);
journal_entry.add(mw::bind(leaf));
