// A poem in whisperlight_basic, its lines centred, its ink running from dark
// blue to light down each letter and bled heavily into the page.
//
// It's made to be rendered off the parchment: the page is clear round the
// poem, for the bleed to fade out in.

const POEM = [
	"Exhale stale gales to fill my sails",
	"Telltales wails entailed by my trails.",
	"Quail, flail, and then turn tail,",
	"lest female entrails await wholesale.",
];
const INK = new_gradient(["#0b1d63", "#45b4ff"], #{ vertical: true });

const SIZE = 92.0;
const LEADING = 160.0;
// Clear round the letters on every side. The bleed reaches furthest below
// them, about 100.
const BORDER = 160.0;

// whisperlight_basic's own nib ignores pressure, so neither pooling nor
// wandering pressure would show. brushes/pressed_calligraphy is the same nib,
// spreading as it's pressed: pressed this hard, and as much bigger, it writes
// as wide as the font's own, with room above for the pools.
const PRESS = 0.6;
const HAND = #{
	brush: "Pressed Calligraphy",
	brush_size: SIZE * 0.0225 / PRESS,
	min_pressure: PRESS,
	max_pressure: PRESS,
	pressure_profile: "constant",
	pressure_wander: 0.15,
	pressure_wander_length: 24.0,
	pool: 0.6,
	pool_depth: 0.35,
	glyph_position_jitter: [SIZE * 0.03, SIZE * 0.045],
	glyph_rotation_jitter: 0.055,
	glyph_scale_jitter: 0.055,
	baseline_wander: SIZE * 0.15,
};

seed(3);
let hand = text_style("whisperlight_basic", #{ size: SIZE, color: INK });
hand.style = hand.style.changed(HAND);

let poem = new_canvas();
for (line, n) in POEM {
	let written = write_line(line, vec2(0.0, n * LEADING), hand);
	let b = written.bounds();
	poem.add(written.translate_by(vec2(-(b.min.x + b.max.x) / 2.0, 0.0)));
}

let b = poem.bounds();
let border = vec2(BORDER, BORDER);
let page = new_page(#{ name: "poem", size: b.max - b.min + border * 2.0 });
page.add(poem.translate_by(border - b.min));
page.add(new_ink_bleed(#{ seed: 5, bleed: 4.0, halo: 1.3, runs: 0.5, run_length: 18.0 }));
journal_entry.add(page);
