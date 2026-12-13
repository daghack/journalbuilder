// The Dry Harbor Tide Book: what the keeper hid, and how. Twelve lines,
// one on each of twelve leaves, each in a cipher of its own drawn into
// the page; on the k-th leaf the tide stood k fathoms, and the k-th letter
// of its line is a letter of her name. Here are the lines, her name, the
// ciphers that hide them (and read them back, for the checks), and what
// the pages list.
// import "lib/dry_harbor_story" as story;

import "lib/chance" as chance;
import "lib/labyrinth" as maze;

// The twelve lines, in the order of the leaves.
fn lines() {
	[
		"PUT NAMES ON THINGS",
		"KEEP THE LAMP LIT",
		"FOR THE TIDE CAN READ",
		"DEEPER EVERY NIGHT",
		"THE SEA IS WHAT WE FORGET",
		"IT WANTS EVERY NAME",
		"I WENT OUT TO THE BELL",
		"THE BELL ASKED MY NAME",
		"MY NAME IS GONE",
		"BUT I HID IT ALL HERE",
		"THE DEPTH TELLS WHICH LETTER",
		"SAY MY NAME OVER THE WATER",
	]
}

// Her name.
fn name() { "PERPETUA GALE" }

// The lines at the foot of the leaves, each in the alphabet turned as many
// places as the tide stood (foot(k) for the k-th leaf, from 1).
fn feet() {
	[
		"THE MAP IS ONLY RIGHT AT HIGH WATER",
		"PIGS CANNOT READ WHICH IS WHY I CHOSE THEM",
		"THE OUTHOUSE ONE IS MINE AND I WANT IT BACK",
		"ORRIN HAS NEVER ONCE SAID THE WORD SHARK",
		"WIL KEEPS THE LEFT GLOVES IN A DRAWER",
		"THEY SAY MY NAME WRONG ON PURPOSE",
		"THE PRINTS ARE MY SIZE",
		"IT RINGS IN MY VOICE NOW",
		"THE NEWEST ONE HAS MY COAT",
		"WIND THE CLOCK EVERY FOUR HOURS OR IT STOPS",
		"I DID NOT SLEEP AND IT WAS WORTH IT",
		"YOU HAVE MY HANDWRITING",
	]
}

// The heads of the twelve sheets: date, high water, low water, wind.
fn days() {
	[
		["Sept. 1", "9.12 p.m.", "3.24 a.m.", "SW, fresh"],
		["Sept. 2", "10.03 p.m.", "4.15 a.m.", "SW"],
		["Sept. 3", "10.55 p.m.", "5.07 a.m.", "W, light"],
		["Sept. 4", "11.48 p.m.", "6.00 a.m.", "calm"],
		["Sept. 6", "0.41 a.m.", "6.53 a.m.", "NE"],
		["Sept. 7", "1.35 a.m.", "7.47 a.m.", "NE, fresh"],
		["Sept. 8", "2.30 a.m.", "8.42 a.m.", "N"],
		["Sept. 9", "3.26 a.m.", "9.38 a.m.", "calm"],
		["Sept. 10", "4.23 a.m.", "10.35 a.m.", "NW, light"],
		["Sept. 11", "5.21 a.m.", "11.33 a.m.", "W"],
		["Sept. 12", "6.20 a.m.", "0.32 p.m.", "none"],
		["Sept. 13", "7.20 a.m.", "1.32 p.m.", "none"],
	]
}

// ---- letters ----

// The letters of `text`, A to Z, in capitals, nothing else.
fn bare(text) {
	let out = "";
	for ch in text.to_upper().chars() {
		if ch >= 'A' && ch <= 'Z' { out += ch; }
	}
	out
}

// A letter's place in the alphabet, from 1.
fn number(ch) {
	let c = if type_of(ch) == "string" { ch[0] } else { ch };
	c.to_int() - 'A'.to_int() + 1
}

// The letter at place n (1 is A).
fn letter(n) { "ABCDEFGHIJKLMNOPQRSTUVWXYZ".sub_string(n - 1, 1) }

// The words of `text`, letters only.
fn words(text) {
	let out = [];
	for w in text.split(" ") {
		let b = bare(w);
		if b != "" { out.push(b); }
	}
	out
}

// `text` with every letter moved k places on (k may be negative), wrapping
// round; anything else left as it is.
fn caesar(text, k) {
	let out = "";
	for ch in text.chars() {
		if ch >= 'A' && ch <= 'Z' {
			out += letter((number(ch) - 1 + k + 26 * 10) % 26 + 1);
		} else {
			out += ch;
		}
	}
	out
}

// ---- the ciphers ----

// Morse: each letter's marks, 1 a dot and 2 a dash.
fn morse_of(ch) {
	let table = #{
		A: [1, 2], B: [2, 1, 1, 1], C: [2, 1, 2, 1], D: [2, 1, 1], E: [1], F: [1, 1, 2, 1], G: [2, 2, 1],
		H: [1, 1, 1, 1], I: [1, 1], J: [1, 2, 2, 2], K: [2, 1, 2], L: [1, 2, 1, 1], M: [2, 2], N: [2, 1],
		O: [2, 2, 2], P: [1, 2, 2, 1], Q: [2, 2, 1, 2], R: [1, 2, 1], S: [1, 1, 1], T: [2], U: [1, 1, 2],
		V: [1, 1, 1, 2], W: [1, 2, 2], X: [2, 1, 1, 2], Y: [2, 1, 2, 2], Z: [2, 2, 1, 1],
	};
	table[ch.to_string()]
}

// `text` in Morse as the morse_code lock gives it: 1 a dot, 2 a dash,
// one 0 after a letter, two after a word.
fn morse(text) {
	let out = [];
	let ws = words(text);
	for (w, i) in ws {
		for (ch, j) in w.chars() {
			out += morse_of(ch);
			if j < w.len() - 1 { out.push(0); }
		}
		if i < ws.len() - 1 { out += [0, 0]; }
	}
	out
}

// The net's square: five rows of five letters, K left out (C stands for
// it), as fishermen knock to each other through a wall.
fn net() { ["ABCDE", "FGHIJ", "LMNOP", "QRSTU", "VWXYZ"] }

// A letter's row and column in the net, each from 1.
fn tap(ch) {
	let c = if ch == 'K' { 'C' } else { ch };
	for (row, r) in net() {
		let i = row.index_of(c);
		if i >= 0 { return [r + 1, i + 1]; }
	}
	throw `no ${ch} in the net`;
}

// A letter as five bits, the wire worth 16 first.
fn bits(ch) {
	let n = number(ch);
	[n / 16 % 2, n / 8 % 2, n / 4 % 2, n / 2 % 2, n % 2]
}

// A letter's pen on the farm: #{ x, cell, pig }: whether its pen is one of
// the X's (true) or the grids' (false); which cell (0 to 8 in a grid,
// top-left to bottom-right; 0 to 3 in an X, top, right, bottom, left); and
// whether there's a pig in it (the second grid and the second X).
fn pigpen(ch) {
	let n = number(ch) - 1;
	if n < 9 { return #{ x: false, cell: n, pig: false }; }
	if n < 18 { return #{ x: false, cell: n - 9, pig: true }; }
	if n < 22 { return #{ x: true, cell: n - 18, pig: false }; }
	#{ x: true, cell: n - 22, pig: true }
}

// The letter a pen stands for.
fn pen_letter(p) {
	if !p.x { return letter(p.cell + 1 + if p.pig { 9 } else { 0 }); }
	letter(p.cell + 19 + if p.pig { 4 } else { 0 })
}

// ---- the harbor chart ----

// The sixteen places the lamp lights as it turns, from the north, sunwise:
// their first letters say the first line.
fn places() {
	[
		"Post Office", "Upper Meadow", "Telegraph Office", "Net Loft",
		"Anchor Field", "Main Street", "Eel Lane", "Schoolhouse",
		"Orrin's Corn", "North Farm", "Tide Gauge", "Hermit Lane",
		"Icehouse", "New Church", "Graveyard", "Scarecrow Hill",
	]
}

// ---- the lost property register ----

// Twenty things the tide left, with the depth of water each was found in:
// that many letters into its name is a letter of the fifth line.
fn register() {
	[
		["Left glove, lady's", "the meadow", 4],
		["School photograph, faces gone", "below the quay", 3],
		["Wedding ring, worn smooth", "Eel Lane", 2],
		["Three keys on a ring", "the steps", 9],
		["Umbrella, black", "the meadow", 5],
		["Dog's lead, no dog", "Anchor Field", 7],
		["Birthday card, unsigned", "the meadow", 2],
		["Pair of spectacles", "the bell", 7],
		["A whistled tune, in a jar", "Upper Meadow", 2],
		["Lighthouse keeper's cap", "below the quay", 4],
		["Teddy bear, one eye", "the corn", 8],
		["Pocket watch, stopped 11.42", "the meadow", 6],
		["Snow globe, still snowing", "the steps", 4],
		["Love letter, no names", "the meadow", 4],
		["Recipe for plum cake", "Main Street", 7],
		["Rowing boat, name gone", "the meadow", 2],
		["Bell rope", "the bell", 5],
		["Wagon wheel", "North Farm", 3],
		["A man's name (could not be read)", "the meadow", 9],
		["Kite, no string", "Scarecrow Hill", 3],
	]
}

// ---- the tide's chart ----

// The tide each hour through a night and a day, in fathoms: a letter each.
fn soundings() {
	let out = [];
	for ch in bare(lines()[10]).chars() { out.push(number(ch)); }
	out
}

// ---- the letter held to the lamp ----

// The keeper's letter to whoever keeps the light after her.
fn letter_to_keeper() {
	"To whoever keeps the light after me. Wind the clock every four hours, or the lens stops turning and the tide comes up the steps. Trim the wicks at dusk. Polish the brass but never the lens; the lens you only dust, with the soft brush, sunwise, and you say good morning to it, as I always have. The oil is in the cellar, and the good matches in the tin by the door. The cat will tell you that nobody has fed her. Somebody has. Mind the tide: it comes in very quietly over the meadow, and the water is cold even in summer. Never answer the bell, whatever voice it rings in. If you find something here that you think belongs to you, it was always yours, and you may have it back. Keep the lamp lit, and the door shut after dark."
}

// Which letters of the keeper's letter are pricked through, by their place
// among its letters (from 0): the letters of the twelfth line, in order,
// spread through the letter, each at least 8 on from the last.
fn pricks() {
	let text = bare(letter_to_keeper());
	let want = bare(lines()[11]);
	let out = [];
	let from = 0;
	for (ch, k) in want.chars() {
		let start = max(from, (k * text.len() * 0.9 / want.len()).floor().to_int());
		let i = text.index_of(ch, start);
		if i < 0 { throw `the letter runs out before ${ch}`; }
		out.push(i);
		from = i + 8;
	}
	out
}

// ---- Orrin's corn ----

// The way through a maze from cell a to cell b: the cells, in order.
fn maze_way(m, a, b) {
	let came = m.cells.map(|c| -1);
	came[a] = a;
	let queue = [a];
	let head = 0;
	while head < queue.len() {
		let c = queue[head];
		head += 1;
		if c == b { break; }
		for s in 0..m.cells[c].sides.len() {
			let t = m.cells[c].sides[s].to;
			if t >= 0 && m.open[c][s] && came[t] < 0 { came[t] = c; queue.push(t); }
		}
	}
	let way = [b];
	let c = b;
	while c != a { c = came[c]; way.insert(0, c); }
	way
}

// Orrin's corn: an 11 by 11 maze from the gate (the middle of its foot) to
// the well (its middle), the fourth line's letters spread along the way
// between, and other letters down blind ways off it. Gives #{ m, cols,
// size, gate, well, way, lettered, letters, decoys, decoy_letters }: the
// maze (lib/labyrinth's), the cells of the way, the cells lettered, in
// order, and the blind ways' cells and theirs.
fn corn_maze() {
	let cols = 11;
	let size = 72.0;
	let top_left = vec2(600 - cols * size / 2.0, 380);
	let gate = 115;
	let well = 60;
	let m = ();
	let way = [];
	let tries = 0;
	loop {
		m = maze::carve(maze::grid(cols, cols, size, top_left, ()), 400 + tries, #{ from: well, branch: 0.3, straight: 0.25 });
		way = maze_way(m, gate, well);
		if way.len() >= 30 || tries > 40 { break; }
		tries += 1;
	}
	m = maze::gate(m, gate, 2);
	let letters = bare(lines()[3]);
	let n = way.len();
	let lettered = [];
	for i in 0..letters.len() { lettered.push(way[1 + ((i + 0.5) * (n - 2) / letters.len()).floor().to_int()]); }
	let decoy_letters = "WHEREISTHEWATERGONE";
	let decoys = [];
	for (cl, c) in m.cells {
		if way.contains(c) || decoys.len() >= decoy_letters.len() { continue; }
		let open = 0;
		for s in 0..4 { if m.open[c][s] { open += 1; } }
		if open == 1 && chance::of(1004, c, 1) < 0.75 { decoys.push(c); }
	}
	#{ m: m, cols: cols, size: size, gate: gate, well: well, way: way, lettered: lettered, letters: letters, decoys: decoys, decoy_letters: decoy_letters.sub_string(0, decoys.len()) }
}
