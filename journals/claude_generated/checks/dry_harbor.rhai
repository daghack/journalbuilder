// The Dry Harbor Tide Book solves: each leaf's line comes back from what
// the leaf draws, read the way its notes say, and the k-th letter of the
// k-th line spells the keeper's name.

import "lib/dry_harbor_story" as story;
import "lib/dry_harbor_art" as pics;

let lines = story::lines();
let read = [];

// 1. the chart: the places' first letters, from the north, sunwise
let s = "";
for p in story::places() { s += p.sub_string(0, 1); }
read.push(s);

// 2. the pig pens: every pen drawn is a different pen, and the key's
// letter for each gives the line
let pens = [];
for n in 1..=26 {
	let p = story::pigpen(story::letter(n));
	let key = `${p.x} ${p.cell} ${p.pig}`;
	assert(!pens.contains(key), `two letters share the pen ${key}`);
	pens.push(key);
}
let s = "";
for ch in story::bare(lines[1]).chars() { s += story::pen_letter(story::pigpen(ch)); }
read.push(s);

// 3. the hermit crabs: the numbers on their houses, A as 1
let s = "";
for ch in story::bare(lines[2]).chars() { s += story::letter(story::number(ch)); }
read.push(s);

// 4. the corn: walk the maze from the gate to the well and read the
// letters met on the way; the others are all down blind ways
let cm = story::corn_maze();
let way = story::maze_way(cm.m, cm.gate, cm.well);
let s = "";
for c in way {
	let i = cm.lettered.index_of(c);
	if i >= 0 { s += cm.letters.sub_string(i, 1); }
	assert(!cm.decoys.contains(c), "a blind way's letter is on the way through");
}
let maze_cells = cm.m.cells;
for c in cm.decoys {
	let open = 0;
	for side in 0..4 { if maze_cells[c].open[side] { open += 1; } }
	assert(open == 1, "a decoy that isn't at a blind end");
}
read.push(s);

// 5. the register: as many letters into each article as it lay deep
let s = "";
for row in story::register() { s += story::bare(row[0]).sub_string(row[2] - 1, 1); }
read.push(s);

// 6. the gulls: a column's gulls on the wires worth 16, 8, 4, 2, 1
let s = "";
for ch in story::bare(lines[5]).chars() {
	let b = story::bits(ch);
	s += story::letter(b[0] * 16 + b[1] * 8 + b[2] * 4 + b[3] * 2 + b[4]);
}
read.push(s);

// 7. the prints: left foot's toes down the net, right foot's across
let s = "";
for ch in story::bare(lines[6]).chars() {
	let rc = story::tap(ch);
	s += story::net()[rc[0] - 1].sub_string(rc[1] - 1, 1);
}
read.push(s);

// 8. the bell: the inker's strips read by the telegraph office's card
let s = "";
for part in ["THE BELL", "ASKED MY", "NAME"] {
	let marks = story::morse(part);
	let letter = [];
	marks.push(0);
	let gaps = 0;
	for mk in marks {
		if mk == 0 {
			if letter.len() > 0 {
				let found = "";
				for n in 1..=26 { if story::morse_of(story::letter(n)) == letter { found = story::letter(n); } }
				assert(found != "", "a toll that's no letter");
				s += found;
				letter = [];
			}
		} else { letter.push(mk); }
	}
}
read.push(s);

// 9. the scarecrows: their arms, by the scouts' card
let s = "";
let seen = [];
for n in 1..=26 {
	let arms = pics::semaphore(story::letter(n));
	let key = `${arms[0]} ${arms[1]}`;
	assert(!seen.contains(key), `two letters share the arms ${key}`);
	seen.push(key);
}
for ch in story::bare(lines[8]).chars() {
	let arms = pics::semaphore(ch);
	for n in 1..=26 { if pics::semaphore(story::letter(n)) == arms { s += story::letter(n); } }
}
read.push(s);

// 10. the marks: every letter of the line has its mark in the lens
let marks = glyphset("dry_harbor_marks").characters();
for ch in story::bare(lines[9]).chars() { assert(marks.contains(ch) || marks.contains(ch.to_string()), `no mark for ${ch}`); }
read.push(story::bare(lines[9]));

// 11. the gauge: the depth each hour, as a letter
let s = "";
for d in story::soundings() {
	assert(d >= 1 && d <= 26, "the tide went past the chart");
	s += story::letter(d);
}
read.push(s);

// 12. the letter: the letters the pin went through, in order
let text = story::bare(story::letter_to_keeper());
let s = "";
let last = -1;
for i in story::pricks() {
	assert(i > last, "the pricks go back");
	last = i;
	s += text.sub_string(i, 1);
}
read.push(s);

// every line comes back, and the waterline spells her name
let name = "";
for k in 0..12 {
	assert(read[k] == story::bare(lines[k]), `sheet ${k + 1} reads ${read[k]}`);
	name += read[k].sub_string(k, 1);
}
assert(name == story::bare(story::name()), `the waterline gives ${name}`);

// each foot turns back to plain words
for k in 0..12 {
	let f = story::feet()[k];
	assert(story::caesar(story::caesar(f, k + 1), -(k + 1)) == f, `sheet ${k + 1}'s foot doesn't turn back`);
}
