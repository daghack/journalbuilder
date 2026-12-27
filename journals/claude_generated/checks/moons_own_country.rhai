// The Moon's Own Country's puzzles, read back as a reader would.
import "lib/moons_own_country_story" as story;

// Down over the three ridges and up again.
let rows = ["", "", ""];
for w in story::walked() { rows[w[1]] += w[0]; }
let read = "";
let taken = [0, 0, 0];
for i in 0..rows[0].len() + rows[1].len() + rows[2].len() {
	let r = [0, 1, 2, 1][i % 4];
	read += rows[r].sub_string(taken[r], 1);
	taken[r] += 1;
}
assert(read == "WHATSHETAKESFIRSTISYOURSHADOW", `it reads ${read}`);

// Every step a horseman's, every square once.
let at = [];
for n in 0..25 { for r in 0..5 { for c in 0..5 { if story::STEPS[r][c] == n { at.push([r, c]); } } } }
assert(at.len() == 25, "a square is missed");
let cloth = story::cloth();
let read = "";
for n in 0..25 {
	read += cloth[at[n][0]][at[n][1]];
	if n > 0 { let a = (at[n][0] - at[n - 1][0]).abs(); let b = (at[n][1] - at[n - 1][1]).abs(); assert(a * b == 2, `step ${n} is not a horseman's`); }
}
assert(read == "SHENEVERSTOPSUNTILMORNING", `it reads ${read}`);

// The one set of strengths, 1 to 26, that's as the pedlar says.
let found = [];
for milk in 1..=26 { for smoke in 1..=26 {
	let adder = 9 * milk; let rose = smoke + 2 * milk;
	if smoke + milk == 23 && smoke + adder == 39 && adder <= 26 && rose <= 26 { found.push([milk, smoke, adder, rose]); }
} }
let letters = "ABCDEFGHIJKLMNOPQRSTUVWXYZ";
assert(found.len() == 1, `strengths: ${found}`);
let read = "";
for n in found[0] { read += letters.sub_string(n - 1, 1); }
assert(read == "BURY", `it reads ${read}`);

// Shortest cord first, then across.
let hung = story::hung();
let read = "";
for r in 0..4 { for c in 0..6 { read += hung[story::CORDS.index_of(c)][r]; } }
assert(read == "THELAMPSGOOUTBEFOREYOUDO", `it reads ${read}`);

let read = "";
for h in story::HALVES { read += h.letter; }
assert(read == "YOUR", `it reads ${read}`);

// Each page's word where its moons say, and a letter out of each.
let read = "";
let page_words = ["SHADOW", "MORNING", "BURY", "BEFORE", "YOUR"];
for (moons, i) in story::MOONS { assert(story::WORDS[moons - 1] == page_words[i], "a moon is out"); }
for (word, i) in story::WORDS { read += word.sub_string(story::RINGED[i] - 1, 1); }
assert(read == story::LAST, `it reads ${read}`);
