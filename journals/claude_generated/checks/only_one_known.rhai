// The Only One Known solves: each page's hidden line comes back from what
// the page draws, read the way it says, and the last page's column with it.

import "lib/only_one_known_story" as story;

const ALPHABET = "ABCDEFGHIJKLMNOPQRSTUVWXYZ";
let truths = story::TRUTHS.map(|t| story::bare(t));

// 1. the dial's letter at each speed
let read = "";
for speed in story::drove() { read += ALPHABET[speed / 5 - 1]; }
assert(read == truths[0], `the dial says ${read}`);

// 2. the notes: every good boy on the lines, a face in the gaps
read = "";
for word in story::TRUTHS[1].split(" ") {
	for up in story::sung(word) { read += if up % 2 == 0 { "EGBDF"[up / 2] } else { "FACE"[up / 2] }; }
}
assert(read == truths[1], `the sand sings ${read}`);

// 3. the ladders: a letter at a time, and only one word goes in each gap,
// since the letter that's new is marked in the one after
read = "";
for (ladder, n) in story::LADDERS {
	for i in 1..ladder.len() {
		let same = 0;
		for k in 0..ladder[i].len() { if ladder[i][k] == ladder[i - 1][k] { same += 1; } }
		assert(same == ladder[i].len() - 1, `${ladder[i - 1]} to ${ladder[i]} is more than a letter`);
	}
	let gap = story::MISSED[n];
	assert(story::changed(ladder[gap - 1], ladder[gap]) != story::changed(ladder[gap], ladder[gap + 1]), "the gap could be two words");
	read += ladder[gap];
}
assert(read == truths[2], `the drops missed are ${read}`);

// 4. what's lit
read = "";
for (sign, n) in story::SIGNS {
	for (on, i) in story::still_lit(n) { for (lit, k) in on { if lit { read += sign[i][k]; } } }
}
assert(read == truths[3], `the lights say ${read}`);

// 5. the letters by their numbers
read = "";
let letters = story::lettered();
for n in 1..=letters.len() { read += letters[story::NUMBERS.index_of(n)]; }
assert(read == truths[4], `the hand says ${read}`);

// 6. down the column
read = "";
for (at, n) in story::DOWN { read += truths[n][at - 1]; }
assert(read == story::KEPT, `what goes down is ${read}`);
