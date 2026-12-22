// Where the journal got wet.
// import "lib/wet" as wet;
//
//   page.add(wet::damage(vec2(W, H), "left", 5001));
//   page.add(wet::bleed(vec2(W, H), "left", 5001, 0.5));

const SWELLS = 7;

// One side of a page `size` big, "left" or "right": a band 210 wide all the
// way down it, swelling 75 to 405 further in at SWELLS places, which run
// together, each `_seed` its own; `much` times as far in as that.
fn side(size, which, _seed, much) {
	seed(_seed);
	let from = 105.0 * much;
	let across = switch which {
		"left" => [0.0, from],
		"right" => [size.x, size.x - from],
		_ => throw `wet::side: which should be "left" or "right", got ${which}`,
	};
	let region = new_path();
	region.append(new_rectangle(vec2(across[0], size.y / 2.0), 420.0 * much, size.y + 200.0));
	for n in 0..global::SWELLS {
		let at = vec2(across[1], size.y * (n + random_range(0.1, 0.9)) / global::SWELLS);
		region.append(new_ellipse(at, random_range(180.0, 510.0) * much, random_range(200.0, 380.0)));
	}
	region
}

// Water damage down that side.
fn damage(size, which, _seed) {
	new_water_damage(side(size, which, _seed, 1.0), #{ seed: _seed, rings: 2, ring_gap: 26.0, edge: 18.0, lift: 0.35, runs: 0.4 })
}

// The ink bleeding again, `much` times as far in, and nothing else: no
// stain, tide lines, lifting, runs, cockling or browning.
fn bleed(size, which, _seed, much) {
	new_water_damage(side(size, which, _seed, much), #{
		seed: _seed + (much * 200.0).to_int(), stain: 0.0, rings: 0, edge: 18.0, lift: 0.0, runs: 0.0, cockle: 0.0, browning: 0.0,
	})
}
