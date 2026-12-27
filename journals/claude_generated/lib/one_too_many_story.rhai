// One Too Many: what the pages say, and what's hidden in them. Eleven people
// paid the toll and are snowed in at a way-house; twelve sit down to
// supper. The keeper of the journal, in navy, counts them over and over to
// find out which of them is extra. The others, in red, know very well which.
// The house counts too, and puts out whoever is over, so they won't write it
// plain: a line of eleven letters is hidden in each of the first five nights,
// and out of the five lines the last page makes the keeper's name.
//
//   1  the n-th letter of each name, n the question marks beside it
//   2  round the edge by the numbers in the prose, each on from the last
//   3  the first letters of the names, in the order the bread went
//   4  the tallies, each a letter as Lettice learns hers: A one, B two
//   5  the letters the braid hides where it goes under itself
//   6  seven pairs of tallies: which night, and how far into its line
//
// import "lib/one_too_many_story" as story;

// The hidden lines, night by night.
export const LINES = ["DONTCOUNTUS", "ITCOUNTSTOO", "YOUWERECOLD", "WEMOVEDOVER", "WRITEELEVEN"];
export const NAME = "WELCOME";

// ---- the first night ----

// The names, how many question marks are beside each, what it's crossed
// through in, and what's said of them.
fn names() {
	[
		["Edda", 3, "blue", "paid her share"],
		["Yolen", 2, "blue", "burns the bread"],
		["Wren", 4, "green", "taught me chess"],
		["Emmet", 5, "blue", "snores"],
		["Lettice", 6, "scribble", "is very small"],
		["Corvin", 2, "black", "cheats"],
		["Dunstan", 2, "blue", "has a cough"],
		["Osanne", 5, "green", "is always braiding"],
		["Rutger", 3, "black", "owes me money"],
		["Ulla", 1, "scribble", "has the cat"],
		["Osk", 2, "green", "laughs at me"],
	]
}
export const RHYME = [
	"Lay the bowls and light the fire,",
	"Bar the door and bank it higher.",
	"One for each and none to spare:",
	"Who is in the other chair?",
];
export const BOWLS = "Eleven names. Twelve bowls.";
export const NOT_THEM = "It isn't any of them.";
export const PEN_DOWN = "Put the pen down";

// ---- the second night ----

export const EDGE = "WHO LIT THE LAMP. WHO SWEPT THE STEP. WHO CARRIED YOU IN OUT OF THE SNOW. DO NOT COUNT OUT LOUD. EAT YOUR SUPPER. SHUT YOUR BOOK. GO TO BED. WHAT IS COUNTED IS OWED AND WHAT IS OWED GOES OUT OF THE DOOR AND INTO THE SNOW.";
export const STOCK = [
	"Snowed in. The road is shut at either end, so I have made myself useful and taken stock of the house. I do it the way my mother taught me: begin at the corner by the door, go round by the walls, and when you stop, remember where, because the next count goes on from there. Never go back to the corner. That is how things get counted over again.",
	"Five stairs. Sixteen candles, if stubs are candles. Eleven hooks for coats, all of them full. Eight blankets, which Rutger says is plenty if people would only be friendly. Five onions. Thirteen logs, and after that the furniture. Seven lamps. Fifteen floorboards from my bed to the door. In the window nine panes, and nothing in any of them but white.",
	"Wren is teaching Lettice her letters with a burnt stick on the hearth. A scratch is A. Put another beside it and that's B, and another, C. By the time they got to Z there was hardly any hearth.",
	"I left the bowls till last because I knew what they would say. Twelve. Osk laughed until he had to sit down and told me I had forgotten to count myself. I have NOT forgotten to count myself. I held the purse at the tollgate. We paid for eleven.",
];
// What the prose counts, in order.
export const COUNTED = [5, 16, 11, 8, 5, 13, 7, 15, 9, 12, 11];
export const NUMBER_WORDS = ["one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven", "twelve", "thirteen", "fourteen", "fifteen", "sixteen", "seventeen", "eighteen", "nineteen", "twenty"];

// ---- the third night ----

// Whose place is whose, round the table from the top.
export const SEATS = ["Wren", "Dunstan", "Osanne", "Edda", "Corvin", "Yolen", "Lettice", "me", "Rutger", "Osk", "Emmet", "Ulla"];
// Whose hands the bread went through, first to last.
export const BREAD = ["Yolen", "Osk", "Ulla", "Wren", "Edda", "Rutger", "Emmet", "Corvin", "Osanne", "Lettice", "Dunstan"];
export const TABLE_TOP = "I have drawn supper, so that nobody can argue. Yolen broke the loaf and it went from hand to hand until it was gone. I followed it all the way. With people I only ever hold on to how a name begins; the rest goes.";
export const TABLE_FOOT = "It didn't come to me. I expect I was writing.";
export const NEVER_ASK = "You never ask";

// ---- the fourth night ----

export const SHOUT = "TWELVE";
export const COUNTS = [
	"AT THE FIRE, TWELVE.",
	"ON THE STAIRS, TWELVE.",
	"IN THE DARK, TWELVE.",
	"HOLDING HANDS, TWELVE.",
	"I COUNTED FASTER.",
	"TWELVE. ASLEEP, TWELVE.",
	"BY THEIR SHOES, ELEVEN.",
	"I WOKE THEM. TWELVE.",
	"BY THEIR BREATH, ON",
	"THE COLD GLASS, ELEVEN.",
	"AGAIN. AGAIN. AGAIN.",
];
export const TALLIES_NOTE = "THESE ARE NOT MY TALLIES. SOMEBODY HAS BEEN AT MY TALLIES. LETTICE LOOKED AT THEM AND LAUGHED AND WILL NOT TELL ME WHAT IS SO FUNNY.";

// ---- the fifth night ----

// The braid's song, what goes under the braid in brackets.
export const SONG = "The sno[w] came down and the d[r]ifts grew high, the f[i]re burned low and we sa[t] close by, we s[e]t out a bowl and w[e] poured the wine, a p[l]ace for yours by the sid[e] of mine. Let whate[v]er is counting out ther[e] in the deep snow k[n]ow nobody goes.";
export const BRAID_ABOVE = "Osanne has finished her braid. There is a song worked into it, all the way round, but where it goes under itself I can't see what it says.";
export const BRAID_BELOW = "She won't let me lift it. She says that's the part that is for me.";
export const GOOD_NIGHT = "good night";

// ---- the last night ----

export const HEADLINE = ["COME IN", "SIT DOWN"];
export const CONFESSION = [
	"It isn't any of them. I have known since the shoes. I went along the whole row by the door, and I knew whose every pair was, and then I looked down at my feet.",
	"I never held the purse. Dunstan held the purse. There was no mother who taught me counting. There is only the way I count, and I must have put a mother behind it because it looked so cold standing there by itself.",
	"I remember the road from this side of the door. I remember the snow a great deal better than I ought to. I think I was out in it for a very long time, and I think I saw the window.",
	"And they had a loaf, and a fire, and eleven bowls, and somebody got up and found another. Nobody said a thing about it. I thought, good, they know me.",
	"They called my name when I came in at the door. All of them together, the way you would to anybody who had come in out of that. I was so pleased to have it. I have never told them that was the first I'd heard of it.",
	"Something in this house wants the count to come out right. I can feel it reading over my arm. It only knows what I put down. So I am going to put down what they told me, and shut the book, and go in to supper.",
];
export const LAST_ASK = "I went back through the nights for it, and how far in:";
export const LAST_NAME = "My name is";
export const LAST_COUNT = "At table tonight, we are";
// Which night, and which letter of its line.
export const PAIRS = [[4, 1], [3, 5], [5, 7], [1, 5], [2, 4], [4, 3], [3, 7]];

// ---- reading them back ----

export const ALPHABET = "ABCDEFGHIJKLMNOPQRSTUVWXYZ";

// A letter's number, A as 1.
fn number(letter) { global::ALPHABET.index_of(letter.to_string().to_upper()) + 1 }

// Only the letters of `text`, as capitals.
fn bare(text) {
	let out = "";
	for ch in text.to_upper().chars() { if global::ALPHABET.contains(ch) { out += ch; } }
	out
}

// The song's letters: [letter, whether it's hidden], one after another.
fn song() {
	let out = [];
	let under = false;
	for ch in global::SONG.chars() {
		if ch == '[' { under = true; } else if ch == ']' { under = false; } else { out.push([ch.to_string(), under]); }
	}
	out
}
