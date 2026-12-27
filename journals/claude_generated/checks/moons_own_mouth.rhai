// The Moon's Own Mouth's puzzles, read back as a reader would.
import "lib/moons_own_mouth_story" as story;

// The hide laid on the square, and turned three times.
let square = story::square();
let seen = [];
let read = "";
for n in 0..4 { for cell in story::turned(n) { assert(!seen.contains(cell), `square ${cell} is read twice`); seen.push(cell); read += square[cell]; } }
assert(read == "ANDSOITWANTSMORE", `it reads ${read}`);

// Each finger's cord down to its end, the upper letters and then the lower.
let strung = story::strung();
let read = "";
for r in 0..2 { for who in story::CORDS { read += strung[who][r]; } }
assert(read == "THEYSATKNOWING", `it reads ${read}`);

let letters = "ABCDEFGHIJKLMNOPQRSTUVWXYZ";
let read = "";
for n in story::FINGERS { read += letters.sub_string(n - 1, 1); }
assert(read == "BACK", `it reads ${read}`);

// One by the root, and twice as much each window on.
let read = "";
for lit in story::windows() { let n = 0; let worth = 1; for on in lit { if on { n += worth; } worth *= 2; } read += letters.sub_string(n - 1, 1); }
assert(read == "CRAWL", `it reads ${read}`);

// Her teeth shut, down the row they make.
let teeth = story::teeth();
let read = "";
for i in 0..teeth[0].len() { read += teeth[0][i]; if i < teeth[1].len() { read += teeth[1][i]; } }
assert(read == "SHEKEPTALLYOURSHADOWS", `it reads ${read}`);

// A gold tooth to each word.
let read = "";
for (word, i) in story::WORDS { read += word.sub_string(story::GILT[i] - 1, 1); }
assert(read == story::LAST, `it reads ${read}`);
