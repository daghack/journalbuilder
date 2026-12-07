// concordance: a logic grid. The signs of a set stand in a row of places,
// and the page gives only clues: which sign is which name (or which
// association), which stands before which, which side by side, which in
// what place. A reader rules up a grid of places, signs, names and
// associations, marks what each clue says, and fills it in by elimination;
// what it gives back is the order the signs stand in, and with it which
// sign is which name, the legend a page in those signs withholds. It's a
// deduction lock: the clues leave one order only, and none can go.
//
// order is the signs in their places, the first place's first: each of
// the base's signs once. Sign s is named s and has association s, so the
// names and associations (from the set's lexicon, which the page names
// without their signs) stand where their signs do.
//
// The seed picks the clues: true ones taken in an order it shuffles until
// one order is left, then each that can go taken away; kinds says which
// sorts of clue the page may use (same, differ, before, next_to,
// right_after, either) and spare adds clues beyond the fewest.
// associations: false leaves the associations out of the grid.
//
// concordance is a Concordance of the clues: its facets are place, sign,
// name and association.

fn options() {
	#{
		base: integer(),
		seed: integer(0),
		associations: bool(true),
		kinds: array(["same", "differ", "before", "next_to", "right_after", "either"]),
		spare: integer(0),
	}
}

fn check(o) {
	if o.base < 3 || o.base > 9 {
		throw `the base must be 3 to 9 signs, got ${o.base}`;
	}
	if o.kinds.len() == 0 {
		throw "kinds needs at least one of same, differ, before, next_to, right_after, either";
	}
	for kind in o.kinds {
		if !(kind in ["same", "differ", "before", "next_to", "right_after", "either"]) {
			throw `'${kind}' isn't a kind of clue; kinds are same, differ, before, next_to, right_after, either`;
		}
	}
	if o.spare < 0 {
		throw `spare can't be negative, got ${o.spare}`;
	}
}

fn inputs(o) {
	#{ order: symbol_type(o.base) }
}

fn outputs(o) {
	#{ concordance: "Concordance" }
}

fn grid_facets(o) {
	if o.associations { ["place", "sign", "name", "association"] } else { ["place", "sign", "name"] }
}

fn lock(o, i) {
	let n = o.base;
	let seen = [];
	for s in i.order {
		if s in seen {
			throw `the order should have each of the ${n} signs once: ${s} is there twice`;
		}
		seen.push(s);
	}
	if seen.len() != n {
		throw `the order should have each of the ${n} signs once, got ${seen.len()}`;
	}
	let places = [];
	for p in 0..n { places.push(p); }
	let rows = [places];
	for f in 1..grid_facets(o).len() { rows.push(i.order); }
	#{ concordance: concordance::make(rows, #{ facets: grid_facets(o), kinds: o.kinds, seed: o.seed, spare: o.spare }) }
}

// The orders the clues leave (two at most are looked for): one, for it to
// be solvable.
fn candidates(o, out) {
	if out.concordance.size != o.base {
		throw `the concordance has ${out.concordance.size} places, the lock ${o.base} signs`;
	}
	if out.concordance.facets != grid_facets(o) {
		throw `the concordance's facets are ${out.concordance.facets}, the lock's ${grid_facets(o)}`;
	}
	let orders = [];
	for found in concordance::solve(out.concordance) {
		// The signs and names stand together, sign s named s, or it's no
		// answer this lock gives.
		orders.push(found[1]);
	}
	orders
}

fn the_order(o, out) {
	let found = concordance::solve(out.concordance);
	if found.len() != 1 {
		throw `${found.len()} ways fit the clues; they should leave one`;
	}
	found[0]
}

fn unlock(o, out) {
	#{ order: the_order(o, out)[1] }
}

// An item in words: "place 3", "sign 2".
fn concordance_item(c, item) {
	if item[0] == 0 { `place ${item[1] + 1}` } else { `${c.facets[item[0]]} ${item[1]}` }
}

fn concordance_clue(c, clue) {
	let a = concordance_item(c, clue.items[0]);
	let b = concordance_item(c, clue.items[1]);
	switch clue.clue {
		"same" => `${a} is ${b}`,
		"differ" => `${a} isn't ${b}`,
		"before" => `${a} stands before ${b}`,
		"next_to" => `${a} stands beside ${b}`,
		"right_after" => `${b} stands just after ${a}`,
		_ => `${a} is ${b} or ${concordance_item(c, clue.items[2])}`,
	}
}

fn solution(o, i, out) {
	let c = out.concordance;
	let n = c.size;
	let found = the_order(o, out);
	let said = "";
	for clue in c.clues {
		if said != "" { said += "; "; }
		said += concordance_clue(c, clue);
	}
	let filled = "";
	for p in 0..n {
		if filled != "" { filled += "; "; }
		filled += `place ${p + 1}: sign ${found[1][p]}, name ${found[2][p]}`;
		if c.facets.len() > 3 { filled += `, association ${found[3][p]}`; }
	}
	let ways = 1;
	for k in 2..=n { ways *= k; }
	let all = 1;
	for f in 1..c.facets.len() { all *= ways; }
	let grids = c.facets.len() * (c.facets.len() - 1) / 2;
	let facets = "";
	for f in c.facets { facets += if facets == "" { f } else { `, ${f}` }; }
	#{
		steps: [
			#{ rule: "rule up the grid", text: `Number the signs, names and associations by the legend's order (which the page withholds for the signs), and rule a grid of ${facets}, ${n} of each: ${grids} squares, one for each two facets, a cell for each pair.` },
			#{ rule: "mark the clues", text: `Mark what each clue says: ${said}. A "same" is a tick and crosses the rest of its row and column; "isn't" a cross; an ordering clue crosses the places it can't stand in.` },
			#{ rule: "eliminate", text: `Where a row has one cell uncrossed, tick it; carry ticks across squares (if a sign is a name and the name stands somewhere, so does the sign). The grid fills: ${filled}.` },
			#{ rule: "read the order", text: `The signs in their places, the first place's first: ${found[1]}. Each sign is the name beside it, the legend the page withheld.` },
		],
		hints: [
			"Each place holds one sign, one name and one association, and each is in one place only.",
			"Rule a grid and mark every clue before reasoning: crosses do most of the work.",
			"A clue placing something first or last, or just after another, pins two at once.",
			"An 'either' clue crosses every cell of its row but two.",
			`The order is ${found[1]}.`,
		],
		effort: #{
			candidates: all,
			facts: c.clues.len(),
			largest_number: n,
			tables: 1,
			grids: grids,
		},
	}
}

fn examples() {
	[
		#{ options: #{ base: 5, seed: 1 }, inputs: #{ order: [3, 0, 4, 1, 2] } },
		#{ options: #{ base: 7, seed: 2 }, inputs: #{ order: [6, 2, 0, 5, 1, 3, 4] } },
		#{ options: #{ base: 4, seed: 3, associations: false, kinds: ["same", "before"], spare: 1 }, inputs: #{ order: [1, 3, 0, 2] } },
		#{ options: #{ base: 5 }, inputs: #{ order: [0, 1, 1, 2, 3] }, error: "is there twice" },
		#{ options: #{ base: 2 }, inputs: #{ order: [0, 1] }, error: "3 to 9" },
		#{ options: #{ base: 5, kinds: ["loves"] }, inputs: #{ order: [0, 1, 2, 3, 4] }, error: "isn't a kind of clue" },
	]
}
