// operation_table: a message written as pairs of signs, each pair standing
// for the sign the two make together, by a table of how the signs combine
// that the page shows with cells left blank. A reader knows only that
// the table is a group's: one sign changes nothing, every sign has one
// that undoes it, and combining is associative, so no sign comes twice in
// a row or a column. From that they fill the blanks, then read each
// pair's cell. It's a deduction lock: the blanks are made while the
// table can still be filled only one way, and unlocking fills it from
// what the page shows alone.
//
// base is how many signs (2 to 12); group the kind of table: cyclic
// (counting round), units (multiplying round a modulus), dihedral (a
// polygon's turnings and flips, an even base of 4 or more) or any of
// them. The seed picks the group, disguises it (which sign is which),
// picks the blanks and each pair. A cell goes blank only while the rows
// and columns alone still fill the table, each blank in turn the one sign
// its row and column lack; deeper blanks that many more, each needing
// associativity to fill, while the table can still be filled one way
// only. With identity, the page also says which sign changes nothing (an
// Evidence), which can let more of the deeper ones go.
//
// pairs is the message's pairs, x then y, x·y being the message's sign:
// read x's row at y's column. Where it can, a pair's cell is a blank.

fn options() {
	#{
		base: integer(),
		group: one_of(["cyclic", "units", "dihedral", "any"], "any"),
		seed: integer(0),
		identity: bool(false),
		deeper: integer(0),
	}
}

fn check(o) {
	if o.base < 2 || o.base > 12 {
		throw `the base must be 2 to 12, got ${o.base}`;
	}
	if o.group == "dihedral" && (o.base % 2 != 0 || o.base < 4) {
		throw `a dihedral table has an even base of 4 or more, got ${o.base}`;
	}
	if o.deeper < 0 {
		throw `deeper can't be negative, got ${o.deeper}`;
	}
	if o.group == "units" && moduli(o.base).len() == 0 {
		throw `no modulus has ${o.base} units`;
	}
}

fn inputs(o) {
	#{ plain_text: symbol_type(o.base) }
}

fn outputs(o) {
	let out = #{ pairs: symbol_type(o.base), table: "OperationTable" };
	if o.identity { out.evidence = "Evidence"; }
	out
}

// The moduli with n units, up to a bound past every one of 12 or fewer.
fn moduli(n) {
	let found = [];
	for m in 3..100 {
		if modular::totient(m) == n { found.push(m); }
	}
	found
}

// The group the seed picks, undisguised.
fn plain_group(o, rng) {
	let kinds = [];
	if o.group == "any" {
		kinds.push("cyclic");
		if moduli(o.base).len() > 0 { kinds.push("units"); }
		if o.base % 2 == 0 && o.base >= 4 { kinds.push("dihedral"); }
	} else {
		kinds.push(o.group);
	}
	let kind = rng.pick(kinds);
	switch kind {
		"cyclic" => tables::cyclic(o.base),
		"units" => tables::units(rng.pick(moduli(o.base))),
		_ => tables::dihedral(o.base / 2),
	}
}

// 0 to n - 1 in an order the generator picks.
fn shuffled(n, rng) {
	let left = [];
	for k in 0..n { left.push(k); }
	let out = [];
	while left.len() > 0 {
		let k = rng.pick(left);
		out.push(k);
		left.retain(|x| x != k);
	}
	out
}

// Whether the rows and columns alone fill every blank.
fn fills_itself(table) {
	let f = tables::forced(table).table;
	for row in f.cells {
		for c in row { if c == () { return false; } }
	}
	true
}

// Whether one filling of the table fits what the page says; a search too
// long to make counts as no.
fn one_filling(table, evidence) {
	try {
		fillings(table, evidence).len() == 1
	} catch {
		false
	}
}

// The ways to fill the table that fit what the page says besides.
fn fillings(table, evidence) {
	if evidence == () {
		return tables::completions(table);
	}
	let found = [];
	for t in tables::completions(table, #{ limit: 64 }) {
		if evidence::fits(evidence, t.cells) { found.push(t); }
	}
	found
}

fn lock(o, i) {
	let n = o.base;
	let rng = new_random(o.seed);
	let full = tables::relabel(plain_group(o, rng), shuffled(n, rng));
	let evidence = if o.identity {
		#{ kind: "Evidence", base: n, facts: [#{ fact: "identity", symbols: [tables::identity(full)] }] }
	} else { () };
	// Blank cells in the seed's order while the rows and columns fill
	// them, then deeper ones while one filling stays.
	let shown = full;
	let order = shuffled(n * n, rng);
	let kept = [];
	for k in order {
		let tried = tables::blank(shown, [[k / n, k % n]]);
		if fills_itself(tried) { shown = tried; } else { kept.push(k); }
	}
	let deeper = 0;
	for k in kept {
		if deeper >= o.deeper { break; }
		let tried = tables::blank(shown, [[k / n, k % n]]);
		if one_filling(tried, evidence) { shown = tried; deeper += 1; }
	}
	// Each sign as a pair: x, then the y with x·y the sign, a blank's
	// cell where there is one.
	let pairs = [];
	for m in i.plain_text {
		let blank = [];
		let any = [];
		for x in 0..n {
			let y = 0;
			for c in 0..n {
				if full.cells[x][c] == m { y = c; }
			}
			any.push([x, y]);
			if shown.cells[x][y] == () { blank.push([x, y]); }
		}
		let pair = rng.pick(if blank.len() > 0 { blank } else { any });
		pairs.push(pair[0]);
		pairs.push(pair[1]);
	}
	let out = #{ pairs: pairs, table: shown };
	if o.identity { out.evidence = evidence; }
	out
}

// Every filling of the page's table that fits what it says: one, for the
// page to be solvable.
fn candidates(o, out) {
	if out.table.base != o.base {
		throw `the table has ${out.table.base} signs, the lock ${o.base}`;
	}
	fillings(out.table, if o.identity { out.evidence } else { () })
}

fn the_table(o, out) {
	let found = candidates(o, out);
	if found.len() != 1 {
		throw `${found.len()} tables fit what the page shows; it should leave one`;
	}
	found[0]
}

fn unlock(o, out) {
	let t = the_table(o, out);
	if out.pairs.len() % 2 != 0 {
		throw `pairs should come two by two, got ${out.pairs.len()} signs`;
	}
	let plain = [];
	for k in 0..out.pairs.len() / 2 {
		plain.push(t.cells[out.pairs[2 * k]][out.pairs[2 * k + 1]]);
	}
	#{ plain_text: plain }
}

fn solution(o, i, out) {
	let n = o.base;
	let t = the_table(o, out);
	let e = tables::identity(t);
	let shown = out.table;
	let blanks = 0;
	for row in shown.cells {
		for c in row { if c == () { blanks += 1; } }
	}
	let forced = tables::forced(shown);
	let rest = blanks - forced.filled;
	let finding = if o.identity {
		`The page names ${e} as the sign that changes nothing.`
	} else {
		`One sign changes nothing: its row and its column repeat the headers, and the only one whose shown cells all do is ${e}.`
	};
	let filling = `Of the ${blanks} blanks, ${forced.filled} are each the one sign their row and column still lack.`;
	let more = if rest == 0 {
		"That fills the table."
	} else {
		`The other ${rest} need combining to be associative, (a·b)·c = a·(b·c): try each sign the row and column allow, and keep the one that agrees with the table.`
	};
	let read = "";
	for k in 0..out.pairs.len() / 2 {
		if read != "" { read += ", "; }
		read += `${out.pairs[2 * k]}·${out.pairs[2 * k + 1]} = ${t.cells[out.pairs[2 * k]][out.pairs[2 * k + 1]]}`;
	}
	#{
		steps: [
			#{ rule: "find the identity", text: finding },
			#{ rule: "rows and columns", text: filling },
			#{ rule: "associativity", text: more },
			#{ rule: "read the pairs", text: `Each pair is x's row at y's column: ${read}.` },
		],
		hints: [
			"The table says how any two signs combine.",
			"One sign changes nothing: find its row.",
			"No sign comes twice in a row, or twice in a column.",
			"Combining is associative: (a·b)·c = a·(b·c).",
			`The identity is ${e}; the first pair makes ${t.cells[out.pairs[0]][out.pairs[1]]}.`,
		],
		effort: #{
			candidates: blanks,
			facts: n * n - blanks,
			largest_number: n - 1,
			tables: 1,
		},
	}
}

fn examples() {
	[
		#{ options: #{ base: 5, seed: 1 }, inputs: #{ plain_text: [3, 1, 4, 1] } },
		#{ options: #{ base: 6, group: "dihedral", seed: 2 }, inputs: #{ plain_text: [5, 0, 2] } },
		#{ options: #{ base: 4, group: "units", seed: 3, identity: true }, inputs: #{ plain_text: [0, 1, 2, 3] } },
		#{ options: #{ base: 8, seed: 4 }, inputs: #{ plain_text: [7, 6, 5] } },
		#{ options: #{ base: 6, seed: 6, deeper: 3 }, inputs: #{ plain_text: [1, 2] } },
		#{ options: #{ base: 12, seed: 5 }, inputs: #{ plain_text: [11, 0, 6] } },
		#{ options: #{ base: 13 }, inputs: #{ plain_text: [] }, error: "2 to 12" },
		#{ options: #{ base: 5, group: "dihedral" }, inputs: #{ plain_text: [] }, error: "even base" },
		#{ options: #{ base: 7, group: "units" }, inputs: #{ plain_text: [] }, error: "no modulus has 7 units" },
	]
}
