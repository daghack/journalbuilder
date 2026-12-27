// The Only One Known: what the pages say, and what's hidden in them.
// Somebody's driving a desert by night, writing to whoever ought to be in
// the other seat, and taking something for the pain that takes a letter off
// them at a time. What's hidden is where they really are.
//
//   1  the speeds on the signs, on a dial that has letters (DROVE)
//   2  notes on the dunes (SUNG)
//   3  the rung missing from each ladder of words (LADDERS)
//   4  what's still lit on the signs (SIGNS)
//   5  the letters on a hand, in the order its x-ray numbers them (HAND)
//   6  the five of them written in, and what goes down them (KEPT)
//
// import "lib/only_one_known_story" as story;

export const TRUTHS = ["THE CAR IS COLD", "FACE FADED BEGGED FED CAGED", "SOUTH WIND FIRE CAME", "LOCKS ARE OUTSIDE", "IT DOESNT HURT ANY MORE"];
// Which letter of each stands in the last page's column, and what they make.
export const DOWN = [2, 8, 15, 7, 12];
export const KEPT = "HEART";

const ALPHABET = "ABCDEFGHIJKLMNOPQRSTUVWXYZ";
fn bare(text) {
	let out = "";
	for ch in text.to_upper().chars() { if global::ALPHABET.contains(ch) { out += ch; } }
	out
}

// ---- one: driving ----

export const SETTING_OUT = "You'd have liked this. It's too hot to sleep, so I go when the sun does, with all four windows down. I've kept your seat clear. I put how fast we were going on every sign we passed. The dial's gone funny, it has letters on it, but it's lit up lovely.";
// The speed at each sign: five for an A, and five more for each after it.
fn drove() {
	let out = [];
	for ch in bare(global::TRUTHS[0]).chars() { out.push((global::ALPHABET.index_of(ch) + 1) * 5); }
	out
}

// ---- two: the sand ----

export const SINGING = "There's no water. There's sand, and it sings. Get down and put your ear on it if you don't believe me. You taught me how to read it: every good boy goes on a line, and what's left in the gaps is a face.";
// How many half steps up from the bottom line each is.
fn sung(word) {
	let out = [];
	for ch in word.chars() { out.push("EFGABCD".index_of(ch)); }
	out
}

// ---- three: the drops ----

export const DROPS = "Two for the pain, it says on the bottle. I had my two. Then I had some other twos. Each one takes a letter off you and gives you a different one for it, so you'd hardly notice. I missed some. I don't think I was in.";
// Each from what it was to what it is, a letter at a time; the one missed
// is the third, but in the first, where it's the second.
export const LADDERS = [["MOUTH", "SOUTH", "SOOTH", "TOOTH"], ["HAND", "WAND", "WIND", "WING"], ["LIVE", "FIVE", "FIRE", "FARE", "RARE"], ["HOME", "COME", "CAME", "CAVE"]];
export const MISSED = [1, 2, 2, 2];
// Which letter of `to` isn't what it was in `from`.
fn changed(from, to) {
	for i in 0..to.len() { if from[i] != to[i] { return i; } }
	-1
}

// ---- four: the lights ----

export const LIGHTS = "I've been driving at these lights since I can't think when. They don't get nearer. They don't get tired either. Half of what they say has gone out and I just read what's left. It's a room. It'll do. You can hear them come down the row at night and try the doors.";
export const SIGNS = [["SLOT", "MACHINES", "STEAKS"], ["WARM", "BEER"], ["YOUR HOST", "SID LEE"]];
// Which letters of a sign's lines are lit, one after another through them.
fn still_lit(n) {
	let words = [];
	for word in ["LOCKS", "ARE", "OUTSIDE"] { words.push(word); }
	let left = words[n];
	let out = [];
	for line in global::SIGNS[n] {
		let on = [];
		for ch in line.chars() {
			if left.len() > 0 && left[0] == ch { on.push(true); left = left.sub_string(1); } else { on.push(false); }
		}
		out.push(on);
	}
	out
}

// ---- five: the hand ----

export const HAND = "I can't strike a match with it. It was a perfectly good hand. They've had a picture taken of it, from the other side, with a light that goes through you, and somebody's put numbers. It wasn't done growing.";
// The number at each joint of it: the thumb's three and each finger's four,
// from the palm out.
export const NUMBERS = [7, 14, 2, 11, 18, 5, 9, 1, 16, 12, 4, 19, 8, 3, 15, 13, 6, 10, 17];
// And the letter at each.
fn lettered() {
	let says = bare(global::TRUTHS[4]);
	global::NUMBERS.map(|n| says[n - 1] + "")
}

// ---- six: the only one ----

export const LABEL = "Number one.  The only one known.  Found in a parked car, windows down, with nobody in the other seat.  Too odd to be let out and we'd never get another.  Takes drops.  Sings at noon.  Do not give it a pen.";
export const FIVE_TIMES = "Five times I told you where I am. Write them in. They've looked all through me and they've got a name for everything, and there's one thing I've still got that's yours. It goes straight down.";
export const REMARKS = ["was hands", "eats when told", "hears you think", "asks for somebody"];
