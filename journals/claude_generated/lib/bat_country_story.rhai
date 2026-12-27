// Bat Country: what the pages say, and what's hidden in them. In a desert
// land whose people worship the moon as their queen, there's a stretch
// nobody crosses on the nights she isn't up. Somebody did, and says they
// went alone. What's hidden is what they leave out, and gets in anyway: from
// the bats, the lake that isn't there, her court, their own dream, and next
// door.
//
//   1  bats on the wires, five to a letter, open or shut (ROOSTS)
//   2  the letters the lake has that the shore hasn't (SHORE, WATER)
//   3  what each witness swears, and the night they swear to: that letter
//      of it (SWORN)
//   4  what's missing each time they wake, from the outside in (WAKINGS)
//   5  knocks through the wall, a row and a place in it (KNOCKS, GRID)
//   6  the marked moons: a letter from each of the five, which is a name
//
// import "lib/bat_country_story" as story;

export const TRUTHS = ["TWO SET OUT", "ONE DRANK BOTH CUPS", "SHE SAW YOU DIG", "NOT ASLEEP", "I KNOCKED THREE DAYS"];
// Which letter of each the last page's moons mark, and what they come to.
export const MARKED = [7, 5, 4, 2, 3];
export const NAME = "ORSON";

// ---- one: bat country ----

export const PAINTED = "FROM A DESERT LAND THAT WORSHIPS THE MOON AS THEIR QUEEN";
export const CROSSING = "While the Queen's up a body can cross. She looks down, and what flies minds its manners. Three nights in the month she's away, and then it's theirs. I went on the first of the three. I went by myself.";
export const COUNTING = "The woman at the last pump counts them. Five to a roost. A shut one is nothing. An open one is sixteen if it hangs first, then eight, four, two, one. And one is A, she said, as if I'd asked.";

// ---- two: the lake ----

export const SHORE = [
	"I had one cup to be polite.",
	"It tasted of pennies and rain.",
	"The road stood up and shook.",
	"Then a lake with no far side.",
	"I saw me come down to drink.",
];
export const LAKE = "There's no lake there. I know that. But I went along it on my knees and read it against the shore, letter by letter, and what the water had was not all what the land had.";

// ---- three: the court ----

export const DREAM = "I know a dream when I'm in one. She has on all her light, and it goes down to the floor. Her eyes were shut that night. I looked. I made sure.";
export const OATH = "They each swear to a night, and she counts that many letters into what they swore, and keeps the one she stops at.";
// What each says, and the night they say it of.
export const SWORN = [
	["I lent them the spade", 13], ["he was warm when I lit on him", 11], ["I counted two going out", 7], ["one came back singing", 12],
	["the sand was still moving", 5], ["nobody asked us what we saw", 14], ["it was only the third day", 9], ["you can hear it from the road", 15],
	["he shut the box with his own belt", 5], ["we heard it under us all night", 12], ["there was a ring of moonlight", 11], ["he was digging when I left", 8],
];

// ---- four: waking ----

// Each as it's written, and what it should say.
export const WAKINGS = [
	["i woke up in my ow bed", "i woke up in my own bed"],
	["i woke and the dor was open", "i woke and the door was open"],
	["i woke wih sand in my teeth", "i woke with sand in my teeth"],
	["i woke up in the sddle", "i woke up in the saddle"],
	["i woke and the un was black", "i woke and the sun was black"],
	["i woke with the id nailed on", "i woke with the lid nailed on"],
	["i wok and it was quiet", "i woke and it was quiet"],
	["i woke with my hands tid", "i woke with my hands tied"],
	["i woke u", "i woke up"],
];
export const MISSING = "Every time I wake there is something missing. I go further in to look for it.";

// ---- five: buried alive ----

export const GRID = ["ABCDE", "FGHIJ", "LMNOP", "QRSTU", "VWXYZ"];
export const PLATE = "down, then along. K is in with C.";
export const LID = [
	"QUIET, BUT IT ISN'T DARK. DARK IS A THING YOU SEE. THERE'S A LID ONE HAND OFF MY FACE AND I KNOW THE NAILS IN IT, I BOUGHT THEM.",
	"First I shouted. Then I was sorry. I did them in that order and I think it was noticed.",
	"Somebody's next door. He knocks the way they do in the Queen's cells: so many for the row, then so many for the place in it. He's very patient. He's had the practice.",
];

// ---- six: up ----

export const RISING = "There's no way up through six feet of sand for a man. I went at it as one till I'd no nails to do it with. Then I stopped, and it was easy. You let go of your hands and they get long. You let go of your name. You put your ear to the dark and the dark tells you where everything is, every stone, every root, the lid, the crack in it. She was up. She was full and she had her eyes open and I went to her the way they all do, and I was not sorry any more. I was only hungry.";
export const UNNAMED = "I never wrote his name. It's in here all the same. Five nights I put down, and something true got into each, and she has marked the letter.";
export const NEXT = "now let me out";

// ---- hiding and reading back ----

const ALPHABET = "ABCDEFGHIJKLMNOPQRSTUVWXYZ";
fn bare(text) {
	let out = "";
	for ch in text.to_upper().chars() { if global::ALPHABET.contains(ch) { out += ch; } }
	out
}

// 1. Each letter as five bats, true for open.
fn roosts() {
	let out = [];
	for ch in bare(global::TRUTHS[0]).chars() {
		let n = global::ALPHABET.index_of(ch) + 1;
		let five = [];
		for worth in [16, 8, 4, 2, 1] { five.push(n / worth % 2 == 1); }
		out.push(five);
	}
	out
}

// 2. The shore's lines as the water has them: message letters put in place
// of its own, a few to a line, evenly along it, never one it had already.
fn water() {
	let hidden = bare(global::TRUTHS[1]);
	let quota = [4, 3, 3, 3, 3];
	let k = 0;
	let out = [];
	for (line, n) in global::SHORE {
		let chars = line.split("");
		let places = [];
		for (ch, i) in chars { if global::ALPHABET.contains(ch.to_upper()) && i > 0 { places.push(i); } }
		let last = -1;
		for m in 0..quota[n] {
			let j = max(last + 1, ((m + 0.5) * places.len() / quota[n]).to_int());
			while chars[places[j]].to_upper() == hidden[k] + "" { j += 1; }
			chars[places[j]] = (hidden[k] + "").to_lower();
			last = j;
			k += 1;
		}
		let written = "";
		for ch in chars { written += ch; }
		out.push(written);
	}
	out
}

// 5. Each letter as two counts of knocks: its row in GRID, and its place.
fn knocks() {
	let out = [];
	for ch in bare(global::TRUTHS[4]).chars() {
		let letter = if ch == 'K' { "C" } else { ch + "" };
		for (row, r) in global::GRID { if row.contains(letter) { out.push([r + 1, row.index_of(letter) + 1]); } }
	}
	out
}
