// The first entry's first page again, its foot burnt off, the fire eating
// unevenly up through the second paragraph: deep in places, nearly to the
// first, and leaving tongues of it between. Black shows where it's gone.

import "lib/ansyil" as ansyil;

const W = ansyil::W;
const H = ansyil::H;
// How far past the page the burnt region runs, so its edges burn away too.
const OFF = 120.0;

let page = ansyil::first_entry()[0];

// Where the second paragraph starts: between the last line of the first and
// the first of it.
let above = 0.0;
let below = H;
for line in page.lines {
	if line.paragraph == 0 {
		above = max(above, line.bounds.max.y);
	} else {
		below = min(below, line.bounds.min.y);
	}
}
let y = (above + below) / 2.0;

// The fire's edge across the page, from left to right.
let front = new_curve([
	vec2(-OFF, y - 190.0), vec2(25.0, y - 90.0), vec2(95.0, y + 50.0), vec2(150.0, y + 215.0),
	vec2(255.0, y + 325.0), vec2(375.0, y + 290.0), vec2(430.0, y + 165.0), vec2(500.0, y + 52.0),
	vec2(600.0, y + 34.0), vec2(665.0, y + 120.0), vec2(750.0, y + 185.0), vec2(835.0, y + 150.0),
	vec2(890.0, y + 235.0), vec2(935.0, y + 385.0), vec2(1030.0, y + 440.0), vec2(1105.0, y + 330.0),
	vec2(1125.0, y + 190.0), vec2(1205.0, y + 75.0), vec2(1290.0, y - 70.0), vec2(1345.0, y - 290.0),
	vec2(W + OFF, y - 400.0),
]);
let foot = new_polyline(front.points_along(300).map(|p| p.position) + [vec2(W + OFF, H + OFF), vec2(-OFF, H + OFF)], #{ closed: true });

journal_entry.add(new_page(#{ name: "entry_2_page_1", size: vec2(W, H), background: "black" })
	.add(page.writing.commit_to_editor("writing.1"))
	.add(new_fire_damage(foot, #{ seed: 11 })));
