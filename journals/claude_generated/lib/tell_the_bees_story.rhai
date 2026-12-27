// Tell the Bees: what the pages say, and what's hidden in them. Bees have to
// be told when somebody in the house dies. A woman who keeps nine hives
// can't say it, so she tells them he has gone to market; and bees that
// aren't told go and find out. What's hidden is hidden the way whoever hides
// it would: what she can't say gets out on every third knock, and the bees
// say what they have to in the ways bees have.
//
//   1  every third word of what she tells them is what she didn't
//   2  the comb read as the queen lays it: from the middle, round and round
//   3, 4  each hive's dance, from its place on the map: how far off the sun,
//      and a furlong for each shake; all nine meet in one place, where
//      there's a willow she drew and didn't name
//   5  the red bees on his coat, from across the room
//   6  every third word again
//
// import "lib/tell_the_bees_story" as story;

// ---- one: telling them ----

export const RULE = "My gran's rule. Bees have to be told: who is born, who is wed, who is dead. You go down with the door key and you knock on the hive. The first two knocks are only manners. It's the third you mean. If they aren't told they will stop work, or leave, or go and find out for themselves.";
export const TOLD = "Bees, it's I. Nobody has told you about him setting off the minute that ice let up. Would nothing here hold him? Well, it never yet did. He is not lost. I hold with markets. I have not heard a word. It may come. Go on, now.";
export const TOLD_TRULY = "I TOLD HIM THE ICE WOULD HOLD IT DID NOT HOLD I HEARD IT GO";
export const NINE = "Said it nine times, once to each. I don't think I was believed.";

// ---- two: the comb ----

export const COAT = "They have built in his coat. It has been on the hook in the porch since February and ~~I can't~~ I hadn't liked to move it. The pocket had the page in it that I tore out of here. They have had that to pieces and put it away, a letter to a cell, and not in my order.";
export const QUEEN = "The queen begins in the middle and goes round the way a clock goes, and then round the outside of that, and round again. She does not miss a cell.";
export const COMB = "WE WENT TO MARKET. HE IS NOT THERE. WE ASKED THE HORSES. WE LOOKED IN EVERY HAT. YOU HAVE TOLD US WRONG. WE WILL FIND HIM.";
// How many rings of cells there are round the middle one.
export const COMB_RINGS = 5;

// ---- three and four: the dances, and the map ----

export const DANCING = "Now they dance. All nine hives, at sun-up, the same thing over and over, on the comb in the dark where they think I don't look. It's how one tells the rest where a thing is. Straight up the comb is straight at the sun. As far as she leans off that, so far off the sun they are to fly; and a furlong for each shake of her tail.";
export const WONT_SAY = "What it means, I know. I have not got out the map.";

export const FURLONG = 100.0;
// Each hive: its name, where it is on the map, how far its dance leans
// from upright (degrees, clockwise), and how many shakes it has.
export const HIVES = [
	["Widow", vec2(499.0, 916.0), 14, 13],
	["Parson", vec2(721.0, 630.0), 30, 12],
	["Old Bess", vec2(1117.0, 464.0), 50, 10],
	["Quarrel", vec2(368.0, 1376.0), -6, 14],
	["Kettle", vec2(926.0, 893.0), 22, 9],
	["Magpie", vec2(1513.0, 469.0), 72, 8],
	["Little Sister", vec2(1224.0, 780.0), 40, 7],
	["Candle", vec2(790.0, 1472.0), -14, 10],
	["Doorstep", vec2(1265.0, 1160.0), 8, 5],
];
// Where they all meet; and which way the sun comes up on the map, which has
// east at its right.
export const WILLOW = vec2(1760.0, 1230.0);
export const SUN_UP = 0.0;

// ---- five: who was in the kitchen ----

export const KITCHEN = [
	"He was in the kitchen when I came down. I knew the set of the shoulders. I said, ~~where have you~~ you're late, and he said nothing, and then I saw he wasn't keeping still. He was coming off at the edges and going back.",
	"They had made him. They had got his height right. They had got him stood by the stove with his weight off the bad foot, so I'd know who it was they were asking about. The face they had not tried.",
	"I GOT BACK AS FAR AS THE WALL. YOU HAVE TO BE AS FAR OFF AS THAT TO SEE WHAT THEY HAD PUT ON THE FRONT OF HIS COAT.",
];
// What the river has to say for itself, down as far as the weir.
export const RIVER_SAYS = "it held for the dog. it held for me. it will hold";
export const ASKING = ["TELL", "US"];

// ---- six: telling them ----

export const TELLING = "I'm telling you what I did. I could not say it. Do forgive me this late knock. He is dead. Laughed at me, at my fuss, the whole way. Ice took him and the light went.";
// What's hanging in the willow.
export const HANGING = [
	"he whistled in through his teeth and never out", "he'd not a hat that fitted him", "he let them walk on his hands", "he was late for his own wedding",
	"he put salt on apples", "he left the gate", "he sang to the kettle", "he was always warm",
];
export const ANSWER = "YOU DID NOT DO THIS HE LAUGHED AT THE ICE AND WENT";
export const FOUND = "They took me to him. They had got there long before. What is too big to carry out of the hive they will not leave to spoil: they close it over, wing by wing, in wax. He was gold all through. He did not look as if he had been cold.";

// ---- reading them back ----

const ALPHABET = "ABCDEFGHIJKLMNOPQRSTUVWXYZ";

// Only the letters of `text`, as capitals.
fn bare(text) {
	let out = "";
	for ch in text.to_upper().chars() { if global::ALPHABET.contains(ch) { out += ch; } }
	out
}

// Every third word of `text`, bare.
fn third_words(text) {
	let out = "";
	let words = text.split(" ");
	for i in 0..words.len() {
		if i % 3 == 2 { out += if out == "" { bare(words[i]) } else { " " + bare(words[i]) }; }
	}
	out
}

// The comb's cells in the order the queen lays in them, [q, r] each on a
// grid of upright cells (r down the page): the middle, then each ring of
// `rings` clockwise, each cell beside the last.
fn queens_way(rings) {
	let turns = [[1, 0], [0, 1], [-1, 1], [-1, 0], [0, -1], [1, -1]];
	let out = [[0, 0]];
	for k in 1..=rings {
		// From the top left corner of the ring, round to it again.
		let at = [0, -k];
		for side in 0..6 {
			for step in 0..k {
				at = [at[0] + turns[side][0], at[1] + turns[side][1]];
				out.push(at);
			}
		}
	}
	out
}
