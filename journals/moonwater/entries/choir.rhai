// The choir. The Mere's eight singers as they stood in the loft, the
// highest voice first (story::choir): seven cut in silhouette as cameos,
// their faces black and their hair white, as it was when they were found,
// a shard of glass at each mouth; under each her name in blood, her voice,
// and the night she went under, by the year's moons (the title page's
// ring gives their order). The eighth frame is the writer's, and empty.
// The road is keyed by the first of them to go under, the lake by the
// third.

import "lib/inks" as inks;
import "lib/chance" as chance;
import "lib/shapes" as shapes;
import "lib/leaves" as leaves;
import "lib/engraving" as engraving;
import "lib/story" as story;
import "lib/moonwater" as mw;

const INK = mw::ink();
const TEAL = mw::teal();
const BLOOD = mw::blood();
seed(2101);

let leaf = mw::leaf("choir", 21, #{ stains: 3 });
mw::heading(leaf, "THE CHOIR", vec2(600, 88), 64.0);
mw::jot(leaf, "As we stood in the loft, the highest voice first. They went under one a moon, in the order of the year, and each was found in the reeds at first light, her hair gone white and her mouth full of glass.", vec2(110, 126), 980, #{ size: 26.0, turn: 0.002 });

let ordinals = ["", "first", "second", "third", "fourth", "fifth", "sixth", "seventh", "eighth", "ninth", "tenth", "eleventh", "twelfth", "thirteenth", "fourteenth"];
let MONTHS = story::months();

let RX = 98.0;
let RY = 124.0;
let slots = [vec2(230, 384), vec2(600, 384), vec2(970, 384), vec2(230, 800), vec2(970, 800), vec2(230, 1216), vec2(600, 1216), vec2(970, 1216)];

// A cameo's frame: the oval, a bead round it, a ribbon tied at its head.
let frame_of = |c| {
	let f = new_canvas();
	f.add(new_ellipse(c, RX, RY), inks::contour(INK, 2.2));
	f.add(new_ellipse(c, RX + 10, RY + 10), inks::detail(INK, 1.2));
	f.add(new_ellipse(c, RX + 16, RY + 16), inks::contour(INK, 1.6));
	let beads = new_path();
	for k in 0..44 {
		let a = 2.0 * PI() * k / 44.0;
		beads.append(new_circle(c + vec2(a.cos() * (RX + 13), a.sin() * (RY + 13)), 2.0));
	}
	f.add(beads, inks::detail(INK, 0.9));
	let top = c + vec2(0, -RY - 22);
	f.add(new_polyline(shapes::curve([top + vec2(-4, 2), top + vec2(-30, -16), top + vec2(-36, 4), top + vec2(-6, 4)], 6)), inks::contour(INK, 1.4));
	f.add(new_polyline(shapes::curve([top + vec2(4, 2), top + vec2(30, -16), top + vec2(36, 4), top + vec2(6, 4)], 6)), inks::contour(INK, 1.4));
	f.add(new_ellipse(top + vec2(0, 2), 6, 5), inks::contour(INK, 1.4));
	f
};

let cameos = new_canvas();
let labels = new_canvas();
for (singer, k) in story::choir() {
	let c = slots[k];
	let facing = if k % 2 == 0 { 1.0 } else { -1.0 };
	let head = c + vec2(-16.0 * facing, -36.0);
	let pr = mw::profile(head, 116.0, facing, singer.hair);
	let oval = new_ellipse(c, RX, RY);
	// The ground, faintly hatched; her, black; her hair, white, its
	// strands drawn in.
	cameos.add(frame_of.call(c));
	let ground = oval.hatch(4.0, #{ angle: [0.9], roughness: 0.4 }).erase_inside(pr.face, #{ fill_rule: "nonzero" }).erase_inside(pr.hair, #{ fill_rule: "nonzero" });
	cameos.add(ground, inks::fine(mw::indigo(), 0.6));
	let sil = new_canvas();
	engraving::mass(sil, pr.face, pr.hair, INK, 1.1);
	cameos.add(sil);
	let hb = pr.hair.bounds();
	let strands = new_path();
	for j in 0..16 {
		let x = hb.min.x + (hb.max.x - hb.min.x) * (j + 0.5) / 16.0;
		strands.append(new_polyline(shapes::curve([vec2(x, hb.min.y), vec2(x + 6 * chance::either_way(21, k * 20 + j, 1), (hb.min.y + hb.max.y) / 2.0), vec2(x + 10 * chance::either_way(21, k * 20 + j, 2), hb.max.y)], 5)));
	}
	cameos.add(strands.erase_outside(pr.hair, #{ fill_rule: "nonzero" }), inks::fine(INK, 0.6));
	cameos.add(pr.hair, inks::detail(INK, 0.9));
	// The glass at her mouth.
	let way = vec2(facing, -0.15).normalized();
	let glass = mw::shard(pr.mouth, way, 34.0);
	cameos.add(glass, inks::contour(TEAL, 1.4));
	cameos.add(mw::crystal_facets(pr.mouth, way, 34.0), inks::fine(TEAL, 0.7));
	// Under it: her name in blood, her voice, the night she went under.
	labels.add(leaves::centred(singer.name, c + vec2(0, RY + 48), leaves::figures_hand(30.0, BLOOD)));
	labels.add(leaves::centred(singer.voice, c + vec2(0, RY + 80), leaves::note_hand(23.0, INK)));
	labels.add(leaves::centred(`under the ${ordinals[singer.night]} night`, c + vec2(0, RY + 108), leaves::note_hand(23.0, INK)));
	labels.add(leaves::centred(`of the ${MONTHS[singer.month]} Moon`, c + vec2(0, RY + 134), leaves::note_hand(23.0, INK)));
}

// The eighth frame, hers: empty, ruled in pencil, a profile begun and
// left off.
let mine = slots[7];
let empty = new_canvas();
let dashes = new_path();
for k in 0..60 {
	if k % 2 == 0 {
		dashes.append(new_polyline(shapes::steps(4, |j| { let a = 2.0 * PI() * (k + j / 4.0) / 60.0; mine + vec2(a.cos() * RX, a.sin() * RY) })));
		dashes.append(new_polyline(shapes::steps(4, |j| { let a = 2.0 * PI() * (k + j / 4.0) / 60.0; mine + vec2(a.cos() * (RX + 16), a.sin() * (RY + 16)) })));
	}
}
empty.add(dashes, inks::detail(INK, 1.0));
let begun = mw::profile(mine + vec2(16, -36), 116.0, -1.0, "loose");
empty.add(begun.face.copy().erase_outside(new_rectangle(mine + vec2(0, -70), 260, 110)), inks::pencil(INK, 1.4));
labels.add(leaves::centred("second alto", mine + vec2(0, RY + 80), leaves::note_hand(23.0, INK)));
labels.add(leaves::centred("not yet", mine + vec2(0, RY + 108), leaves::note_hand(23.0, INK)));

// In the middle, the loft's rail, and on it a crystal as they were found.
let mid = vec2(600, 790);
let loft = new_canvas();
let C2 = mid + vec2(0, 30);
let spires = [[vec2(0, -1), 120.0], [vec2(-0.5, -0.86), 86.0], [vec2(0.45, -0.9), 96.0], [vec2(-0.85, -0.5), 56.0], [vec2(0.8, -0.6), 60.0]];
for s in spires {
	let way = s[0].normalized();
	let g = mw::shard(C2, way, s[1]);
	loft.add(g, inks::contour(TEAL, 1.6));
	loft.add(mw::crystal_facets(C2, way, s[1]), inks::detail(TEAL, 0.9));
	loft.add(engraving::shade(g, 2.4, #{ angle: [1.2], lit: vec2(-way.y, way.x) * 9.0 }), inks::fine(TEAL, 0.7));
}
loft.add(new_line(mid + vec2(-150, 36), mid + vec2(150, 36)), inks::contour(INK, 2.0));
for x in [-150.0, -100.0, -50.0, 0.0, 50.0, 100.0, 150.0] {
	loft.add(new_line(mid + vec2(x, 36), mid + vec2(x, 110)), inks::detail(INK, 1.2));
}
loft.add(new_line(mid + vec2(-150, 110), mid + vec2(150, 110)), inks::contour(INK, 2.0));
let said = leaves::note("One of them. It sings if you breathe on it.", mid + vec2(-150, 130), 300, #{ ink: INK, size: 24.0 });
loft.add(said.canvas);

leaf.figures.add(cameos).add(labels).add(empty).add(loft);
for c in slots { leaves::clear(leaf, new_rectangle(c + vec2(0, 56), 2.0 * RX + 120, 2.0 * RY + 230), 0); }
leaves::clear(leaf, new_rectangle(mid + vec2(0, 30), 340, 300), 0);

mw::folio(leaf, 2);
journal_entry.add(mw::bind(leaf));
