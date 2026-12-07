// The Warden's Concord solves: the table filled from what the book shows,
// and the great seal turned, give the vault's order back.

let lock = chain("warden");
let ran = lock.run(#{ "concord.plain_text": symbols(6, "BEAD"), "great_seal.plain_text": symbols(6, "FACE") });
let back = lock.unlock(ran);
assert(back.text("concord.plain_text") == "BEAD", `the Concord gives ${back.text("concord.plain_text")}, not BEAD`);
assert(back.text("great_seal.plain_text") == "FACE", `the great seal gives ${back.text("great_seal.plain_text")}, not FACE`);
let table = ran.solution("concord");
assert(table.effort.candidates >= 12, `only ${table.effort.candidates} cells are lost: the Concord is too easy`);
assert(ran.solution("great_seal").effort.largest_number <= 7, "no turning is longer than seven");
