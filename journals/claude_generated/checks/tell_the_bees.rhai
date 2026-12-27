// Tell the Bees solves: each page's hidden words come back read the way
// the page says, and the nine dances meet at the willow.

import "lib/tell_the_bees_story" as story;

// 1 and 6. every third word
assert(story::third_words(story::TOLD) == story::TOLD_TRULY, `she told them ${story::third_words(story::TOLD)}`);
assert(story::third_words(story::TELLING) == story::ANSWER, `they answer ${story::third_words(story::TELLING)}`);

// 2. the comb: a cell for each letter, each beside the last, none twice
let cells = story::queens_way(story::COMB_RINGS);
let letters = story::bare(story::COMB);
assert(letters.len() == cells.len(), `${letters.len()} letters for ${cells.len()} cells`);
let seen = [];
for (cell, i) in cells {
	let key = `${cell[0]} ${cell[1]}`;
	assert(!seen.contains(key), `the queen lays twice at ${key}`);
	seen.push(key);
	if i > 0 {
		let q = cell[0] - cells[i - 1][0];
		let r = cell[1] - cells[i - 1][1];
		assert(max(max(q.abs(), r.abs()), (q + r).abs()) == 1, `she jumps to cell ${i}`);
	}
}

// 3 and 4. each dance, laid off from its hive, ends at the willow
for hive in story::HIVES {
	let flown = hive[1] + vec2(1.0, 0.0).rotated(story::SUN_UP + degrees(hive[2])) * (hive[3] * story::FURLONG);
	assert(flown.distance(story::WILLOW) < 3.0, `${hive[0]} dances to ${flown}`);
}
