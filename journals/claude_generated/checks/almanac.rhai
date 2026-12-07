// The Almanac solves: each of Brother Hesketh's hidden words comes back
// from what its leaf shows alone.

let lock = chain("almanac");
let words = #{
	feasts: "ALL SOULS",
	cloth: "UNDER THE NAVE",
	ledger: "GOLD",
	tithe: "ROOD",
	rents: "THE CRYPT",
};
let given = #{};
for k in words.keys() { given[`${k}.plain_text`] = symbols(27, words[k]); }
let ran = lock.run(given);
let back = lock.unlock(ran);
for k in words.keys() {
	assert(back.text(`${k}.plain_text`) == words[k], `the ${k} give ${back.text(`${k}.plain_text`)}`);
}
assert(ran.solution("tithe").effort.largest_number <= 36, "the tithe's numbers stay small: counting round seven");
