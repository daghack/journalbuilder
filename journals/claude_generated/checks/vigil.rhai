// The Vigil solves: the seal, the sheet and the candles each give their
// word back from what their leaf shows alone.

let lock = chain("vigil");
let words = #{ seal: "SORATH", sheet: "SHE SLEEPS", candles: "WAKE" };
let given = #{};
for k in words.keys() { given[`${k}.plain_text`] = symbols(27, words[k]); }
let ran = lock.run(given);
let back = lock.unlock(ran);
for k in words.keys() {
	assert(back.text(`${k}.plain_text`) == words[k], `the ${k} gives ${back.text(`${k}.plain_text`)}`);
}
assert(ran.solution("seal").effort.blanks >= 8, "the seal's square keeps few enough numbers to need filling");
