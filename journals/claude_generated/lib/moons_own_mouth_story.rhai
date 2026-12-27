// The Moon's Own Mouth: what the pages say, and what's hidden in them.
// Whoever crossed the moon's country goes back over it the other way, for
// what they left, and every stop has turned into what it was all along.
// Each page hides a word and has small moons on it, one fewer every time.
//
//   1  five moons: a hide with holes in it, turned on a square (MORE)
//   2  four: cords followed down from a hand to who's strung on them (KNOWING)
//   3  three: fingers, counted (BACK)
//   4  two: windows, each worth twice the one before it (CRAWL)
//   5  one: teeth, read as they'd meet (SHADOWS)
//   6  none: rings of teeth, a word to a ring, one tooth gold (AWAKE)
//
// import "lib/moons_own_mouth_story" as story;

// By how many moons their page has, one to five.
export const WORDS = ["SHADOWS", "CRAWL", "BACK", "KNOWING", "MORE"];
// Which tooth of each word's ring is gold, and what they make.
export const GILT = [3, 4, 2, 1, 4];
export const LAST = "AWAKE";

fn bare(text) {
	let out = "";
	for ch in text.to_upper().chars() { if ch >= 'A' && ch <= 'Z' { out += ch; } }
	out
}

// ---- one: the one that hangs ----

export const HANGS = "I came back for my face. It was where I'd left it, hung up in among the others, and it knew me before I knew it. The thing that wears them sleeps with its head down. I was very quiet. So was it.";
export const HANGS_SAID = "And so it wants more";
// The holes in the hide, as rows and columns, its horns up.
export const HOLES = [[0, 1], [1, 0], [2, 2], [3, 3]];
// The same after `n` quarter turns with the sun, from the top across.
fn turned(n) {
	let out = [];
	for h in global::HOLES { let r = h[0]; let c = h[1]; for i in 0..n { let was = r; r = c; c = 3 - was; } out.push(r * 4 + c); }
	out.sort();
	out
}
// The square it's laid on, row by row.
fn square() {
	let said = bare(global::HANGS_SAID);
	let out = [];
	for i in 0..16 { out.push(""); }
	for n in 0..4 { for (cell, i) in turned(n) { out[cell] = `${said[n * 4 + i]}`; } }
	out
}

// ---- two: what holds the lamps ----

export const HOLDS = "There was always somebody holding the lamps up. You only see the hand if you sit long enough, and we've sat so long that we've grown into the sand. It plays us very gently. I know all of the tunes.";
export const HOLDS_SAID = "They sat knowing";
// Who each finger has hold of, both from the left.
export const CORDS = [3, 0, 5, 1, 6, 2, 4];
// The two letters each of them has, from the left.
fn strung() {
	let said = bare(global::HOLDS_SAID);
	let out = [];
	for i in 0..7 { out.push([]); }
	for (who, finger) in global::CORDS { out[who] = [`${said[finger]}`, `${said[finger + 7]}`]; }
	out
}

// ---- three: the buyer ----

export const BUYS = "It doesn't sell any more. It buys. It held its ribs open to show me where the others went, and there's no end to it in there, it goes on back and back. I asked what one shadow's worth. It showed me on its hands.";
export const FINGERS = [2, 1, 3, 11];

// ---- four: the city, over ----

export const OVER = "The city has turned over. They still live in it. They go about on their ceilings and wish each other good evening, and what's under them has grown the legs it needed. It's no use hiding. The sun looks where she tells it to.";
// Which of five windows are lit in each tower, from its root.
fn windows() {
	let out = [];
	for ch in global::WORDS[1].chars() {
		let n = "ABCDEFGHIJKLMNOPQRSTUVWXYZ".index_of(ch) + 1;
		let lit = [];
		for i in 0..5 { lit.push(n % 2 == 1); n /= 2; }
		out.push(lit);
	}
	out
}

// ---- five: who it was ----

export const LOOKED = "Nobody tells you not to look up. They only tell you that nobody does. I looked, and she'd been waiting for one of us to be rude. Her face came open down the middle like a door, and there was weather in there, and people.";
export const LOOKED_SAID = "She kept all your shadows";
// The letters on her left row of teeth and on her right, from the top.
fn teeth() {
	let out = [[], []];
	let i = 0;
	for ch in bare(global::LOOKED_SAID).chars() { out[i % 2].push(`${ch}`); i += 1; }
	out
}

// ---- six: the moon ----

export const SHUT = "It was never a moon. It was only shut. I'm going down past the teeth now, with everybody who ever walked here, and it's warm, and they're all saying my name the way you'd say grace.";
