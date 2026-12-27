// One Too Many solves: each night's line comes back from what its page
// shows, read the way the page says, and the last page's pairs spell the
// name.

import "lib/one_too_many_story" as story;

let read = [];

// 1. the letter of each name its question marks count to
let s = "";
for entry in story::names() {
	assert(entry[1] <= entry[0].len(), `${entry[0]} has no letter ${entry[1]}`);
	s += entry[0].sub_string(entry[1] - 1, 1);
}
read.push(s.to_upper());

// 2. the numbers in the prose are those meant and no others, and walk
// round the edge
let found = [];
for paragraph in story::STOCK {
	let words = paragraph.to_lower();
	for mark in [".", ",", ":", ";", "'"] { words.replace(mark, " "); }
	for word in words.split(" ") {
		let n = story::NUMBER_WORDS.index_of(word);
		if n >= 0 { found.push(n + 1); }
	}
}
assert(found == story::COUNTED, `the prose counts ${found}`);
let edge = story::bare(story::EDGE);
let at = 0;
let s = "";
for n in found { at += n; s += edge.sub_string(at - 1, 1); }
assert(at <= edge.len(), "the count runs off the edge");
read.push(s);

// 3. the bread goes to everybody at the table but the keeper, once
let s = "";
let fed = [];
for name in story::BREAD {
	assert(story::SEATS.contains(name) && !fed.contains(name), `${name} has no place, or had the bread already`);
	fed.push(name);
	s += name.sub_string(0, 1);
}
let unfed = story::SEATS.filter(|name| !fed.contains(name));
assert(unfed == ["me"], `the bread missed ${unfed}`);
for entry in story::names() { assert(fed.contains(entry[0]), `${entry[0]} is on the list and not at supper`); }
read.push(s);

// 4. a tally beside each line of the fourth night
assert(story::COUNTS.len() == story::LINES[3].len(), "a line of the count for each tally");
let s = "";
for ch in story::LINES[3].chars() { s += story::ALPHABET.sub_string(story::number(ch) - 1, 1); }
read.push(s);

// 5. what the braid goes over
let s = "";
for letter in story::song() { if letter[1] { s += letter[0]; } }
read.push(s.to_upper());

assert(read == story::LINES, `the nights read ${read}`);

// 6. and out of them, the name
let s = "";
for pair in story::PAIRS { s += read[pair[0] - 1].sub_string(pair[1] - 1, 1); }
assert(s == story::NAME, `the last night reads ${s}`);
