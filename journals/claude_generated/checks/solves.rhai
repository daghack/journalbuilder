// The puzzles of The Wake of the Moon solve: read back the way a reader
// would, each gives what the story says it does.

import "lib/moon_wake_story" as story;
import "lib/wake" as wake;

// Every shard of her comes once, and laid crown to feet they spell her
// pieces.
let shards = story::mourners().map(|m| m[3]);
for k in 0..8 {
	assert(shards.filter(|s| s == k).len() == 1, `shard ${k} comes once`);
}
let laid = "";
for k in 0..8 {
	for m in story::mourners() {
		if m[3] == k { laid += story::piece_letter(m[0]); }
	}
}
assert(laid == story::pieces(), `the shards spell ${story::pieces()}, not ${laid}`);

// The Bell's ropes, laid in the order its hour's row rings, read across
// row by row, give its words.
let ropes = story::ropes();
let row = story::bell_row();
let across = "";
let longest = ropes.reduce(|n, r| if r.len() > n { r.len() } else { n }, 0);
for i in 0..longest {
	for b in row {
		let rope = ropes[b - 1];
		if i < rope.len() { across += rope.sub_string(i, 1); }
	}
}
assert(across == letters(story::bell_words()), `the ropes read ${across}`);

// The Chambered's ladder: each word one letter from the last, ending in
// the posy's lost word.
let ladder = story::ladder();
for k in 1..ladder.len() {
	let a = ladder[k - 1];
	let b = ladder[k];
	let changed = (0..a.len()).filter(|i| a.sub_string(i, 1) != b.sub_string(i, 1)).len();
	assert(a.len() == b.len() && changed == 1, `${a} to ${b} changes one letter`);
}
assert(story::posy().contains(ladder[ladder.len() - 1]), "the ladder ends in the posy's lost word");

// The Weaver's web puts no two letters in one place.
let places = story::web_places().map(|p| `${p[0]},${p[1]}`);
for (p, k) in places {
	assert(places.index_of(p) == k, `two letters of the web at ${p}`);
}
