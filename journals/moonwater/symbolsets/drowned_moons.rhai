// drowned_moons: the Mere's moons, a phase to a symbol, as Moonwater
// draws them, so that each reads apart from the rest when small: symbol
// 0 the new moon, then waxing, a seventh more of it lit each symbol to
// six sevenths, then waning back from six sevenths to a seventh (in 13;
// in `phases`, half of them waxing and half waning alike), so no two are
// both all but full. Its dark side a solid mass, its outline and
// terminator inked (inks::moon): the title page's ring and the crystals'
// points. Options: phases (13), ink.

import "lib/inks" as inks;

fn options() {
	#{ phases: 13, ink: "#0a111e" }
}

fn symbols(o) {
	#{ glyphset: "plain", glyph: "O", count: o.phases, size: 90.0 }
}

fn draw(o, symbol, glyph) {
	let r = glyph.scale / 2.0;
	let half = o.phases / 2;
	let waxing = symbol <= half;
	let lit = if symbol == 0 { 0.0 } else if waxing { symbol * 1.0 / (half + 1) } else { (o.phases - symbol) * 1.0 / (half + 1) };
	let p = (1.0 - 2.0 * lit).acos() / (2.0 * PI());
	let phase = if waxing { p } else { 1.0 - p };
	inks::moon(art::moon(glyph.position, r, phase), o.ink, max(r * 0.06, 0.9), #{ gap: max(r * 0.08, 1.2) })
}
