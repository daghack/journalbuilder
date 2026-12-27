// The Moon's Own Country: what the pages say, and what's hidden in them.
// Somebody pays their way across a desert whose people keep no god but the
// moon, and leaves a little more of themselves behind at every stop. Each
// page hides a sentence or a word, and each has from one to five small
// moons on it, which is where its word stands in the last page's.
//
//   1  a line of letters walked up and down over three ridges (SHADOW)
//   2  a saddlecloth crossed as a horseman crosses a board (MORNING)
//   3  four strengths, read off the rungs of a glass (BURY)
//   4  letters hung under six lamps, shortest cord first (BEFORE)
//   5  half of each letter on either wing (YOUR)
//   6  the five in order, and a letter out of each (BOWER)
//
// import "lib/moons_own_country_story" as story;

export const WORDS = ["BURY", "YOUR", "SHADOW", "BEFORE", "MORNING"];
// How many moons each page has.
export const MOONS = [3, 5, 1, 4, 2];
// Which letter of each word is ringed, and what they make.
export const RINGED = [1, 2, 6, 2, 3];
export const LAST = "BOWER";

fn bare(text) {
	let out = "";
	for ch in text.to_upper().chars() { if ch >= 'A' && ch <= 'Z' { out += ch; } }
	out
}

// ---- one: the hem ----

export const HEM = "They don't count days here. The sun is only a thing she puts up with. I paid my passage in teeth, and walk last of the lamp bearers. They go in one line, up over a ridge and down and up again, and never raise their eyes to see whose hem it is.";
export const HEM_SAID = "What she takes first is your shadow";
// Each letter and which ridge it's on, 0 the highest: down two, then up.
fn walked() {
	let out = [];
	let i = 0;
	for ch in bare(global::HEM_SAID).chars() { out.push([`${ch}`, [0, 1, 2, 1][i % 4]]); i += 1; }
	out
}

// ---- two: the city that walks ----

export const CITY = "At dusk the city gets up and walks. Nine hundred people live on its back and not one has ever been down. It steps as a horseman does on a board, two on and one aside, and never twice in the same place. They've sewn the whole of its going on the saddlecloth.";
export const CITY_SAID = "She never stops until morning";
// The cloth, down its rows: when each square's stepped on.
export const STEPS = [[2, 19, 14, 9, 4], [13, 8, 3, 20, 15], [18, 1, 22, 5, 10], [23, 12, 7, 16, 21], [0, 17, 24, 11, 6]];
fn cloth() {
	let said = bare(global::CITY_SAID);
	global::STEPS.map(|row| row.map(|n| `${said[n]}`))
}

// ---- three: the draught ----

export const DRAUGHT = "There's no water, so I bought what there was. One measure and the heat stops. Two, and the sand knows your name. She told me never to take more than two. I have taken ~~one~~ ~~two~~ ~~three~~ enough.";
// What she sells, in order, and how strong each is.
export const PHIALS = [["milk", 2], ["smoke", 21], ["adder", 18], ["rose", 25]];
export const STRENGTHS = ["Adder is nine of milk.", "Smoke with milk is twenty three.", "Smoke with adder is thirty nine.", "Rose is smoke and milk and milk again."];

// ---- four: the lamps ----

export const LAMPS = "Nobody lit them. They have eyes where the flame should be, and haven't shut them since the first night there was. I paid for an hour. There are no hours. I asked the way out and everyone was kind about it.";
export const LAMPS_SAID = "The lamps go out before you do";
// From left to right, how many cords are shorter than each lamp's.
export const CORDS = [3, 0, 4, 2, 5, 1];
// What hangs under each, from the top.
fn hung() {
	let said = bare(global::LAMPS_SAID);
	global::CORDS.map(|c| { let out = []; for r in 0..4 { out.push(`${said[r * 6 + c]}`); } out })
}

// ---- five: the shedding ----

export const SHED = "It doesn't hurt. Nobody tells you that. You find the edge of it behind your ear and pull, and every grief you ever had comes away with it in one piece. I folded my wings over my face to cry and there was nothing to cry with.";
// Each letter's strokes, over a box one across and two down, those that go
// on the left wing and those that go on the right.
export const HALVES = [
	#{ letter: "Y", left: [[[0, 0], [0.5, 1]]], right: [[[1, 0], [0.5, 1]], [[0.5, 1], [0.5, 2]]] },
	#{ letter: "O", left: [[[0.5, 0], [0, 0.6], [0, 1.4], [0.5, 2]]], right: [[[0.5, 0], [1, 0.6], [1, 1.4], [0.5, 2]]] },
	#{ letter: "U", left: [[[0, 0], [0, 1.4], [0.5, 2]]], right: [[[1, 0], [1, 1.4], [0.5, 2]]] },
	#{ letter: "R", left: [[[0, 0], [0, 2]], [[0.3, 1], [1, 2]]], right: [[[0, 0], [0.8, 0.12], [0.95, 0.5], [0.8, 0.88], [0, 1]]] },
];

// ---- six: her own ----

export const ONLY = "There's one of these. There was never a second, so nobody has learned how to hunt it, and it has never learned how to die. She keeps it by her. She asked me which of us I thought she meant.";
