// The Apothecary solves: the shelf gives its order back from its clues
// alone, and the recipe its herbs from what the Master's rule was seen
// to do and the herbal's doctrine.

let lock = chain("apothecary");
let given = #{ "shelf.order": symbols(7, "EBGADCF"), "recipe.plain_text": symbols(7, "DAGBE") };
let ran = lock.run(given);
let back = lock.unlock(ran);
assert(back.text("shelf.order") == "EBGADCF", `the shelf gives ${back.text("shelf.order")}`);
assert(back.text("recipe.plain_text") == "DAGBE", `the recipe gives ${back.text("recipe.plain_text")}`);
assert(ran.solution("shelf").effort.facts <= 20, "the shelf's clues are few enough to work by hand");
