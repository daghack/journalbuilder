// The Wake of the Moon: what Ysolt wrote, what each mourner said in its
// own tongue, and what her pieces and her gifts tell.
//
// The truth: Luned, the moon, kept everything that was ever lost. Ysolt
// was her lover, and to go up into the light she left her shadow in
// Luned's keeping, with the lost things. It hated the light that had
// taken Ysolt from it, and at the dark of the month it put the moon out.
// Everything she kept fell into the sea, the shadow with it, and it came
// to her wake as the mourner in black, wearing her heart. Ysolt casts no
// shadow in any picture until the last.
//
// How the pages send the reader about (each page's tongue, the key it
// wants, and where the key is):
//
//   dark       the hub: her song (each gift lies at its hour), the smoke's
//              Morse (follow my song), the falling letters (gather me),
//              her body's eight holes (the pieces' shapes), the clock of
//              gifts (every mourner's hour), how she counts in moons (for
//              the maker's mark and the halo), and the book the Finder's
//              tags count in.
//   ringhead   the posy, each letter moved on by its hour (the ring at VII
//              on the clock; his seven steps); its lost word broke away
//              (the Finder holds the piece; the Chambered's ladder ends
//              in it); the maker's mark in moons (the Veiled's halo).
//   unwound    the ribbon, a scytale wound on the Weaver's spindle (its
//              six faces); its knotted end, five knots (the Weaver's hour).
//   chambered  its faces' eyes, open and shut, Bacon's two kinds in fives
//              (the Finder's pearls show how), read from the mouth in, and
//              its stripes, Morse from the mouth in, say where (PEARLS);
//              the ladder from FACE down to the posy's lost word.
//   finder     tags, WORD.LETTER into the first page; the ring's broken
//              piece (the posy's lost word, moved on seven); pearls in
//              fives, SEVEN (the Ringhead's shift).
//   weaver     the web's letters, begun at her hour's radial (the spool
//              at V; the ribbon's knots) and read inward; her spindle of
//              six sides (the Unwound's rod).
//   bell       its ropes, each a column, laid in the order its hour's row
//              rings (the handbell at IV; row IV of the change it rang);
//              its bells, least to greatest, COMPLINE (the Witness's key).
//   witness    the stairs, Vigenere under COMPLINE (the bells); the
//              wolves' Morse, HER HEART (the Veiled's maze).
//   veiled     the way into her heart, Vigenere under her halo's moons
//              (YSOLT, read as the first page counts, and the maker's
//              mark again).
//   dawn       her last words, Vigenere under her pieces put together
//              (the shards, laid into the first page's body crown to feet:
//              LOOKDOWN); the ledger of mourners.

import "lib/wake" as wake;

// ---- the mourners: their hours and gifts (the clock round her bier) ----

// [mourner, hour it came, gift it gave, which shard of her it brought].
fn mourners() {
	[
		["ringhead", 7, "ring", 6],
		["unwound", 2, "ribbon", 0],
		["chambered", 9, "mask", 1],
		["finder", 11, "glove", 4],
		["weaver", 5, "spool", 5],
		["bell", 4, "handbell", 2],
		["witness", 8, "glass eye", 7],
		["veiled", 12, "", 3],
	]
}
fn hour_of(name) {
	for m in mourners() { if m[0] == name { return m[1]; } }
	throw `story::hour_of: no mourner ${name}`;
}
fn shard_of(name) {
	for m in mourners() { if m[0] == name { return m[3]; } }
	throw `story::shard_of: no mourner ${name}`;
}
// Her pieces, crown to feet, put together: the key to her last words.
fn pieces() { "LOOKDOWN" }
fn piece_letter(name) { pieces().sub_string(shard_of(name), 1) }

// The pages in order, for their numbers (in moons).
fn pages() { ["dark", "ringhead", "unwound", "chambered", "finder", "weaver", "bell", "witness", "veiled", "dawn"] }
fn page_number(page) {
	for (p, i) in pages() { if p == page { return i + 1; } }
	throw `story::page_number: no page ${page}`;
}

// ---- the tongues: what each mourner said ----

// The Ringhead: the posy round its ring, every letter moved on by its hour.
fn posy() { "ALL THAT FELL I WED BUT ONE IT WAS NOT LOST IT WAS LEFT" }
// Which word of the posy broke away with the ring (the Finder has it).
fn posy_gap() { 10 }
// The Unwound: its ribbon, wound on the Weaver's spindle.
fn ribbon_words() { "ONE THING CAME UNTIED FROM YOUR HEELS THE NIGHT YOU WENT UP TO HER ASK THE WEAVER" }
fn spindle_sides() { 6 }
// The Chambered: its faces' eyes, open and shut, from the mouth in.
fn faces_words() { "NO FACE" }
// The stripes on its shell, short and long, from the mouth in.
fn stripes_word() { "PEARLS" }
// The ladder from its face down to what the posy lost: every rung one
// letter on; the ones it shows (the rest broken, the last under water).
fn ladder() { ["FACE", "LACE", "LACK", "LOCK", "LOOK", "LOOT", "LOST"] }
fn ladder_shown() { [true, true, false, true, false, true, false] }
// The Finder: its lost things' tags, places in the first page; its pearls.
fn finder_words() { "IT HELD ON TO YOU" }
fn pearls_word() { "SEVEN" }
// The Weaver: its web, from its hour's thread in.
fn web_words() { "THE ONE IN BLACK IS TIED TO YOUR HEEL BY ONE THREAD" }
// The Bell: written in rows under its bells, read off in the order of its
// hour's change.
fn bell_words() { "I RANG FOR ALL THAT FELL BUT ONE IT DID NOT FALL IT CLIMBED DOWN AFTER" }
fn bells_drowned() { "COMPLINE" }
// The Witness: what the eye saw, keyed by the drowned bells.
fn eye_words() { "I SAW A SHADOW CLIMB THE MOON ROAD AND NO ONE CASTING IT" }
fn wolves_words() { "HER HEART" }
// The Veiled: the way through its heart, keyed by its halo.
fn veiled_words() { "SHE KEPT YOU IN THE LIGHT WHERE I COULD NOT FOLLOW" }
fn halo_key() { "YSOLT" }
// Her last words, keyed by her pieces.
fn last_words() {
	"Ysolt, my love, it was your shadow. You left it in my keeping with the lost things, and it hated the light that took you from it. At the dark it put me out. It has my heart. At dawn it will lie down at your heels again."
}
// What the first page hides: the smoke from her wound, the letters falling.
fn smoke_words() { "FOLLOW MY SONG" }
fn falling_words() { "GATHER ME" }

// Her name in the moon's faces, two to a letter (A one, Z twenty-six, as
// eights and ones): the maker's mark in the Ringhead's ring, and the
// Veiled's halo.
fn moon_digits(word) {
	let out = [];
	for ch in letters(word).chars() {
		let n = ch.to_int() - 64;
		out.push(n / 8);
		out.push(n % 8);
	}
	out
}

// ---- the Bell's change ----

// The plain hunt on eight bells, rows from rounds (row I), as bell numbers
// 1 (the treble, least) to 8 (the tenor, greatest).
fn plain_hunt(rows) {
	let row = [1, 2, 3, 4, 5, 6, 7, 8];
	let out = [row];
	for k in 1..rows {
		let next = row;
		let from = if k % 2 == 1 { 0 } else { 1 };
		let j = from;
		while j + 1 < 8 {
			let t = next[j];
			next[j] = next[j + 1];
			next[j + 1] = t;
			j += 2;
		}
		out.push(next);
		row = next;
	}
	out
}
// The row its hour rings: the order the ropes are laid in.
fn bell_row() { plain_hunt(hour_of("bell"))[hour_of("bell") - 1] }
// What each rope carries, top to bottom, bells 1 to 8: the text written in
// rows of eight across the ropes laid in the hour's row.
fn ropes() {
	let text = letters(bell_words());
	let row = bell_row();
	let out = (1..=8).map(|b| {
		let place = 0;
		for (r, p) in row { if r == b { place = p; } }
		let s = "";
		let i = place;
		while i < text.len() {
			s += text.sub_string(i, 1);
			i += 8;
		}
		s
	});
	out
}

// ---- the Weaver's web ----

// Where each letter of the web lies: [ring from the outside, radial
// (1 to 12, the clock's hours)], from her hour's radial inward, round as
// the hours go.
fn web_places() {
	let text = letters(web_words());
	let start = hour_of("weaver");
	let out = (0..text.len()).map(|k| [k / 12, (start - 1 + k) % 12 + 1]);
	out
}

// ---- the songs: what her song lights on each page ----

fn song(page) {
	switch page {
		"dark" => "EACH GIFT LIES AT ITS HOUR",
		"ringhead" => "COUNT HIS STEPS",
		"unwound" => "WIND ME ON HER SPINDLE",
		"chambered" => "READ FROM THE MOUTH IN",
		"finder" => "IT IS ALL ON THE FIRST PAGE",
		"weaver" => "BEGIN AT YOUR HOUR GO IN",
		"bell" => "RING THE CHANGE OF YOUR HOUR",
		"witness" => "THE BELLS KNOW THE KEY",
		"veiled" => "HER HALO IS THE KEY",
		"dawn" => "PUT HER PIECES TOGETHER",
		_ => throw `story::song: no page ${page}`,
	}
}

// ---- the page ----

// The page for `page`, 1200 by 1600: `scene` (its canvases, bottom
// first), then her writing over it (the night and the mourner's name at
// the top, and her notes on it from below them, `width` wide in her hand
// `size` high), then whatever o.over (a function) gives, drawn after her
// writing (the Ringhead's sketch of its ring), and the page's number last.
fn page(page, scene, width, size, o) {
	let all = new_canvas();
	for layer in scene { all.add(layer); }
	all.add(wake::heading(night(page), name(page), vec2(80, 96)));
	all.add(wake::notes(page_text(page), song(page), vec2(74, 248), width, size));
	if o.over != () { all.add(o.over.call()); }
	all.add(wake::folio(page_number(page), vec2(1128, 68)));
	new_page(#{ name: page, size: vec2(1200, 1600) }).add(all)
}

// ---- what Ysolt wrote ----

// The first page: the night she went out. It is also the book the
// Finder's tags count in.
fn first_page() {
	"Luned is dead. I write it so that it will be so. On the last night of her month she was a hair of light over the sea, and at the twelfth hour she went out like a lamp in a fist. Everything she kept fell: rings, keys, gloves, letters never sent, names, faces, and the old gods, who are only gods their people lost. Her body came down last, glass, and broke on the water in eight. I keep her wake three nights by the drowned quay, and each gift I lay at the hour it was given. I count as she taught me, in her faces: the dark is nought, each face after it one more, the full four, the last sliver seven. Two faces make a letter, the first counted in eights."
}

fn page_text(page) {
	switch page {
		"dark" => first_page(),
		"ringhead" => "He came up out of the ebb before I had the lamps lit, wading among the masts of the drowned boats. He has no head. Where a head should be he wears a ring, a wedding ring as wide as a cart wheel, gold, broken, with words round it that are not words, and in it, as a stone is set, the dead moon. He came up the mud to me step by step and gave me a ring small enough for my finger, with a maker's mark inside it. Then he went back the way he came, into his own steps.",
		"unwound" => "The second came walking on the water, and it is nothing at all: a ribbon wound round and round on nothing, in the shape of a woman with her hood up, and where her face should be the ribbon is wound so tight that I could see the face that is not there. As it came it came undone. Its end trailed behind it over the water, written all along, and when it reached me there was so little left of it that it could only bow. It left me the end of itself, knotted, and slipped down into the deep water like a dropped line.",
		"chambered" => "Last before morning a shell rose out of the bay, coiled like a ram's horn and as big as a house, striped short and long like a tabby, and it is cut open, so that I could see into it chamber by chamber, and in every chamber a face. The face at its mouth is a woman's, and each face further in is less like one, until the last is nothing I have a word for. Some of them watched me and some would not. It put out two white arms. One gave me a mask: my own face, I think, from when I was a girl. The other held a ladder down to me, a word on every rung, and where rungs were gone I climbed down without them, into the water.",
		"finder" => "The second night began with the Finder, who is all hands. It turned slowly on the water like a wheel of arms, and in every hand a thing that was lost, a key, a shoe, a letter, a doll, a comb, and on each a tag on a string, written in a hand I knew, for it was mine. Strings of pearls drifted round it, black and white. It held up a piece of gold broken off a ring, and it gave me a glove I lost the summer I was nine. Every tag pointed back to a page I had written.",
		"weaver" => "The Weaver let herself down out of the dark on a thread between the masts of two drowned ships and hung there head down, a woman as far as her waist and the rest of her legs, long as oars and sharp as knives. She spun as she hung, on a spindle cut from crystal, and her web was a clock: the hours were round its edge, and on its threads, where they crossed, were letters. Her hair hung down into the sea. She gave me a spool of black thread, and took her web up again going round and in, hour after hour.",
		"bell" => "Then a bell rang under the water, and the Bell climbed out onto the top of the drowned tower. Its head is a bell and its tongue is the clapper, and it has eight arms, and in every hand a rope, and the ropes go up to eight bells that hang from nothing in the dark, all drowned and green, numbered as ringers number them, the least first. It rang a change on them that I wrote down, and every rope was written on. It gave me a handbell that will not ring. I shook it on the quay and not a sound came out of it, yet every hour since I hear it ringing under the water, out of my reach, for someone who is not me.",
		"witness" => "On the third night a tree came walking out of the sea on its roots and stood in the shallows, drowned and bare. Its bark is all eyelids, shut, and in its trunk one eye open, as big as a millstone, that never closed while it was here, and its sap ran down its roots like stairs into the water, where a church is drowned. Wolves came down the stairs with it and howled at the dead moon. It gave me a glass eye, and the eye was warm. I keep it by me, and when I sleep it turns in my hand to look down into the water.",
		"veiled" => "At the twelfth hour of the last night she came, the one in black, and stood closest of all to the bier and wept. She is a woman made of the dark between the stars, veiled, crowned with black glass, threaded with light like veins, all of it running to her heart, and her heart is Luned's: I would know it anywhere, clear as ice and turning. Her halo is of moons. She brought me nothing. Her train ran back over the water to my feet, and I did not see where it ended.",
		"dawn" => "At dawn they were gone, all of them, and the sea was only the sea. The gifts lay round her bier at their hours, and her pieces with them. When the light came up over the water her last words came up with it, written on the water in the last of her light, and I copied them down before the sun took them. When the sun was up behind me I saw my shadow lying out over the water, long and black, and for a moment it was not mine.",
		_ => throw `story::text: no page ${page}`,
	}
}

fn night(page) {
	switch page {
		"dark" => "The night she went out",
		"ringhead" => "The first night",
		"unwound" => "The first night",
		"chambered" => "The first night",
		"finder" => "The second night",
		"weaver" => "The second night",
		"bell" => "The second night",
		"witness" => "The third night",
		"veiled" => "The third night",
		"dawn" => "Dawn",
		_ => "",
	}
}
fn name(page) {
	switch page {
		"dark" => "LUNED",
		"ringhead" => "THE RINGHEAD",
		"unwound" => "THE UNWOUND",
		"chambered" => "THE CHAMBERED",
		"finder" => "THE FINDER",
		"weaver" => "THE WEAVER",
		"bell" => "THE BELL",
		"witness" => "THE WITNESS",
		"veiled" => "THE VEILED",
		"dawn" => "HER LAST WORDS",
		_ => "",
	}
}
