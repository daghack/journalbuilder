// The Verdant Litany solves: the Green's law, found from the page alone,
// gives the lamps' order back, and by sums small enough for a pen.

let lock = chain("verdant");
let ran = lock.run(#{ "law.plain_text": symbols(7, "CEBAGFD") });
let back = lock.unlock(ran);
assert(back.text("law.plain_text") == "CEBAGFD", `unlocking gives ${back.text("law.plain_text")}, not the lamps' order`);
let solution = ran.solution("law");
assert(solution.effort.largest_number < 100, `a reader works numbers up to ${solution.effort.largest_number}`);
assert(solution.effort.facts <= 3, "two or three things seen are enough");
