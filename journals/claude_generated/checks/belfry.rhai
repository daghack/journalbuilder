// The Belfry solves: each of the ringers' three orders comes back from
// what its leaf shows alone.

let lock = chain("belfry");
let given = #{
	"peal.plain_text": symbols(6, "FADE"),
	"cloister.plain_text": symbols(27, "NONE MAY RING"),
	"ropes.plain_text": symbols(6, "BEADED"),
};
let ran = lock.run(given);
let back = lock.unlock(ran);
assert(back.text("peal.plain_text") == "FADE", `the peal gives ${back.text("peal.plain_text")}`);
assert(back.text("cloister.plain_text") == "NONE MAY RING", `the cloister gives ${back.text("cloister.plain_text")}`);
assert(back.text("ropes.plain_text") == "BEADED", `the ropes give ${back.text("ropes.plain_text")}`);
let ropes = ran.solution("ropes");
assert(ropes.effort.facts >= 2, "the ropes need two facts or more, so the counts are joined");
