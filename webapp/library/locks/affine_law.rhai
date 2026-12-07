// affine_law: a message rewritten by one law over its signs, x to
// a·x + b counting round the base, and the page shows a few of the
// law's workings, never the law itself: "as it was, as it became" pairs,
// signs it leaves where they stand, pairs it trades, signs it brings back
// after so many turns. A reader numbers the signs, writes an equation
// for each fact, solves for a and b, and undoes the law on the coded
// text. It's a deduction lock: what the page shows fits exactly one law
// of its family, and unlocking finds that law from the evidence alone.
//
// law is the family the reader is told to look in: shift (x + b),
// multiply (a·x, a sharing no factor with the base) or affine (both).
// The secret is key, [a, b], or, left empty, a law picked by seed. The
// seed also picks which facts the page shows: kinds says which sorts it
// may use (maps, stays, swaps, returns), and spare adds facts beyond the
// fewest that single the law out.
//
// With steer, the law keeps what a lexicon says of the signs (its
// relations that are maps, stays and swaps: "red becomes gold"), from
// the lexicon input: only laws keeping them all are picked, and the page
// needn't show what the lexicon already says.
//
// cipher_text is the message rewritten; evidence is an Evidence of the
// facts, in the order a reader is best given them; lexicon, when
// steered, the lexicon as given: a reader has it from the legend.

fn options() {
	#{
		base: integer(),
		law: one_of(["shift", "multiply", "affine"], "affine"),
		key: array([]),
		seed: integer(0),
		kinds: array(["maps"]),
		spare: integer(0),
		steer: bool(false),
	}
}

fn check(o) {
	if o.base < 2 || o.base > 27 {
		throw `the base must be 2 to 27, got ${o.base}`;
	}
	if o.law == "multiply" && o.base == 2 {
		throw "base 2 has no multiplying law but the one that moves nothing";
	}
	if o.key.len() != 0 {
		if o.key.len() != 2 {
			throw `key is [a, b] or [] for one picked by seed, got ${o.key}`;
		}
		let a = o.key[0];
		let b = o.key[1];
		if type_of(a) != "i64" || type_of(b) != "i64" || a < 0 || b < 0 || a >= o.base || b >= o.base {
			throw `key's a and b must be whole numbers 0 to ${o.base - 1}, got ${o.key}`;
		}
		let g = modular::gcd(a, o.base);
		if g != 1 {
			throw `${a} shares the factor ${g} with ${o.base}, so it can't be undone`;
		}
		if o.law == "shift" && a != 1 {
			throw `a shift's a is 1, got ${a}`;
		}
		if o.law == "multiply" && b != 0 {
			throw `a multiplying law's b is 0, got ${b}`;
		}
		if a == 1 && b == 0 {
			throw "key [1, 0] moves nothing";
		}
	}
	if o.kinds.len() == 0 {
		throw "kinds needs at least one of maps, stays, swaps, returns";
	}
	for k in o.kinds {
		if !(k in ["maps", "stays", "swaps", "returns"]) {
			throw `'${k}' isn't a kind of fact; kinds are maps, stays, swaps, returns`;
		}
	}
	if o.spare < 0 {
		throw `spare can't be negative, got ${o.spare}`;
	}
}

fn inputs(o) {
	if o.steer { #{ plain_text: symbol_type(o.base), lexicon: "Lexicon" } } else { #{ plain_text: symbol_type(o.base) } }
}

fn outputs(o) {
	let out = #{ cipher_text: symbol_type(o.base), evidence: "Evidence" };
	if o.steer { out.lexicon = "Lexicon"; }
	out
}

// What the lexicon says that a law of signs can keep, as Evidence.
fn steered_known(o, lexicon) {
	if lexicon.base != o.base {
		throw `the lexicon has ${lexicon.base} signs, the law ${o.base}`;
	}
	lexicon::evidence(lexicon, #{ kinds: ["maps", "stays", "swaps"] })
}

// Every law of the family as [a, b], the one that moves nothing among
// them, as a reader would count it.
fn family_keys(o) {
	let n = o.base;
	let keys = [];
	if o.law == "shift" {
		for b in 0..n { keys.push([1, b]); }
	} else if o.law == "multiply" {
		for a in modular::units(n) { keys.push([a, 0]); }
	} else {
		for a in modular::units(n) {
			for b in 0..n { keys.push([a, b]); }
		}
	}
	keys
}

// What each sign becomes under [a, b].
fn law_table(key, n) {
	let table = [];
	for x in 0..n { table.push(modular::reduce(key[0] * x + key[1], n)); }
	table
}

fn law_tables(keys, n) {
	let tables = [];
	for k in keys { tables.push(law_table(k, n)); }
	tables
}

// The key: given, or one the seed picks among the family's laws that
// keep what's known (all of them, unsteered).
fn secret_key(o, known) {
	if o.key.len() == 2 {
		if known != () && !evidence::fits(known, law_table(o.key, o.base)) {
			throw `key ${o.key} doesn't keep what the lexicon says`;
		}
		return o.key;
	}
	let keys = [];
	for k in family_keys(o) {
		if k != [1, 0] && (known == () || evidence::fits(known, law_table(k, o.base))) { keys.push(k); }
	}
	if keys.len() == 0 {
		throw `no ${o.law} law in base ${o.base} keeps everything the lexicon says`;
	}
	new_random(o.seed).pick(keys)
}

fn lock(o, i) {
	let n = o.base;
	let known = if o.steer { steered_known(o, i.lexicon) } else { () };
	let key = secret_key(o, known);
	let table = law_table(key, n);
	let choosing = #{ kinds: o.kinds, seed: o.seed, spare: o.spare };
	if known != () { choosing.known = known; }
	let evidence = evidence::choose(table, law_tables(family_keys(o), n), choosing);
	let cipher = [];
	for x in i.plain_text { cipher.push(table[x]); }
	let out = #{ cipher_text: cipher, evidence: evidence };
	if o.steer { out.lexicon = i.lexicon; }
	out
}

// The laws of the family that fit the evidence: one, for the page to be
// solvable. Reads only the base, the family and what the page shows.
fn candidates(o, out) {
	let evidence = out.evidence;
	if evidence.base != o.base {
		throw `the evidence is in base ${evidence.base}, the law in base ${o.base}`;
	}
	let keys = family_keys(o);
	let found = [];
	for i in evidence::fitting(evidence, law_tables(keys, o.base)) {
		if !o.steer || evidence::fits(steered_known(o, out.lexicon), law_table(keys[i], o.base)) { found.push(keys[i]); }
	}
	found
}

fn the_key(o, out) {
	let found = candidates(o, out);
	if found.len() != 1 {
		throw `${found.len()} laws fit the evidence; it should leave one`;
	}
	found[0]
}

fn unlock(o, out) {
	let n = o.base;
	let key = the_key(o, out);
	let undo = modular::inverse(key[0], n);
	let plain = [];
	for y in out.cipher_text { plain.push(modular::reduce(undo * (y - key[1]), n)); }
	if o.steer { #{ plain_text: plain, lexicon: out.lexicon } } else { #{ plain_text: plain } }
}

// What the law makes of the sign numbered x, unknowns and all: "5a + b".
fn law_written(law, x) {
	if law == "shift" { `${x} + b` } else if law == "multiply" { `${x}a` } else { `${x}a + b` }
}

// The law written with its key: "5x + 8".
fn law_with_key(law, a, b) {
	if law == "shift" { `x + ${b}` } else if law == "multiply" { `${a}x` } else { `${a}x + ${b}` }
}

fn fact_equation(law, fact, n) {
	let s = fact.symbols;
	switch fact.fact {
		"maps" => `${law_written(law, s[0])} ≡ ${s[1]}`,
		"stays" => `${law_written(law, s[0])} ≡ ${s[0]}`,
		"swaps" => `${law_written(law, s[0])} ≡ ${s[1]} and ${law_written(law, s[1])} ≡ ${s[0]}`,
		"returns" => `${s[0]}, rewritten ${fact.times} times, is ${s[0]} again`,
	}
}

fn solution(o, i, out) {
	let n = o.base;
	let law = o.law;
	let evidence = out.evidence;
	let keys = family_keys(o);
	let key = the_key(o, out);
	let a = key[0];
	let b = key[1];
	let undo = modular::inverse(a, n);

	let numbering = if n == 27 {
		"Number the signs: space is 0, A is 1, B is 2, and so on to Z, 26."
	} else {
		`Number the ${n} signs 0 to ${n - 1}, in the order the legend gives them.`
	};
	// What the lexicon says counts as evidence too.
	let facts = if o.steer { steered_known(o, out.lexicon).facts + evidence.facts } else { evidence.facts };
	let equations = "";
	for f in facts {
		if equations != "" { equations += "; "; }
		equations += fact_equation(law, f, n);
	}

	// Each fact as the pairs x -> y it gives: the first two whose signs
	// differ by one that can be undone give a by subtraction.
	let pairs = [];
	for f in facts {
		let s = f.symbols;
		if f.fact == "maps" { pairs.push([s[0], s[1]]); }
		if f.fact == "stays" { pairs.push([s[0], s[0]]); }
		if f.fact == "swaps" { pairs.push([s[0], s[1]]); pairs.push([s[1], s[0]]); }
	}
	let solving = `Only a = ${a}, b = ${b} fits every one of them, of the ${keys.len()} laws of its kind.`;
	if law == "shift" {
		solving = `So b = ${b}: the only one of the ${n} shifts that fits.`;
	} else if pairs.len() >= 2 {
		let d = modular::reduce(pairs[0][0] - pairs[1][0], n);
		let e = modular::reduce(pairs[0][1] - pairs[1][1], n);
		if modular::gcd(d, n) == 1 {
			let rest = if law == "multiply" { "" } else { `; then b = ${pairs[0][1]} − ${a}·${pairs[0][0]} ≡ ${b} (mod ${n})` };
			let times = if d == 1 { "a" } else { `${d}a` };
			solving = `Subtracting the first two, ${times} ≡ ${e} (mod ${n}), so a = ${a}${rest}: the only one of the ${keys.len()} laws of its kind.`;
		}
	}
	let undoing = if law == "shift" {
		`To undo it, x = y − ${b}, counting round ${n}.`
	} else {
		let minus = if law == "multiply" { "y" } else { `(y − ${b})` };
		`${a} × ${undo} = ${a * undo} ≡ 1 (mod ${n}), so x = ${undo}·${minus}, counting round ${n}.`
	};
	let plain = [];
	for y in out.cipher_text { plain.push(modular::reduce(undo * (y - b), n)); }
	let decoded = if n == 27 { `"${symbol_text(27, plain)}"` } else { `${plain}` };

	let largest = 0;
	for f in facts {
		for x in f.symbols { largest = largest.max(a * x + b); }
	}
	for y in out.cipher_text { largest = largest.max(undo * modular::reduce(y - b, n)); }

	let form = switch law {
		"shift" => "It adds the same number to each, counting round.",
		"multiply" => "It multiplies each by the same number, counting round.",
		_ => "It multiplies each by one number and adds another, counting round.",
	};
	#{
		steps: [
			#{ rule: "number the signs", text: numbering },
			#{ rule: "an equation per fact", text: `Mod ${n}: ${equations}.` },
			#{ rule: "solve", text: solving },
			#{ rule: "undo the law", text: undoing },
			#{ rule: "decode", text: `The coded text reads ${decoded}.` },
		],
		hints: [
			"One rule moves every sign, the same way.",
			"Give each sign its number, from 0.",
			form,
			"Each pair the page gives is an equation.",
			`The law takes x to ${law_with_key(law, a, b)}, mod ${n}.`,
		],
		effort: #{
			candidates: keys.len(),
			facts: facts.len(),
			largest_number: largest,
			tables: if law == "shift" { 0 } else { 1 },
		},
	}
}

fn examples() {
	[
		#{ options: #{ base: 7, seed: 3 }, inputs: #{ plain_text: [3, 1, 4, 1, 5] } },
		#{
			options: #{ base: 27, key: [5, 8] },
			inputs: #{ plain_text: symbols(27, "HELLO") },
			outputs: #{ cipher_text: symbols(27, "UFNNB") },
		},
		#{ options: #{ base: 26, law: "shift", seed: 5 }, inputs: #{ plain_text: symbols(26, "ATTACK") } },
		#{ options: #{ base: 11, law: "multiply", seed: 2 }, inputs: #{ plain_text: [10, 0, 7, 3] } },
		#{ options: #{ base: 13, seed: 8, kinds: ["maps", "stays"], spare: 2 }, inputs: #{ plain_text: [12, 1, 0] } },
		#{
			options: #{ base: 7, seed: 4, steer: true },
			inputs: #{ plain_text: [6, 5, 4], lexicon: #{ kind: "Lexicon", base: 7, names: ["a", "b", "c", "d", "e", "f", "g"], associations: [[], [], [], [], [], [], []],
				facts: [#{ fact: "maps", symbols: [0, 3], word: "becomes" }] } },
		},
		#{
			options: #{ base: 7, law: "shift", steer: true },
			inputs: #{ plain_text: [1], lexicon: #{ kind: "Lexicon", base: 7, names: ["a", "b", "c", "d", "e", "f", "g"], associations: [[], [], [], [], [], [], []],
				facts: [#{ fact: "maps", symbols: [0, 3], word: "becomes" }, #{ fact: "maps", symbols: [1, 5], word: "becomes" }] } },
			error: "keeps everything the lexicon says",
		},
		#{ options: #{ base: 27, key: [3, 1] }, inputs: #{ plain_text: [] }, error: "shares the factor 3" },
		#{ options: #{ base: 11, law: "multiply", key: [2, 3] }, inputs: #{ plain_text: [] }, error: "b is 0" },
		#{ options: #{ base: 11, key: [1, 0] }, inputs: #{ plain_text: [] }, error: "moves nothing" },
		#{ options: #{ base: 1 }, inputs: #{ plain_text: [] }, error: "2 to 27" },
		#{ options: #{ base: 28 }, inputs: #{ plain_text: [] }, error: "2 to 27" },
		#{ options: #{ base: 7, kinds: ["moons"] }, inputs: #{ plain_text: [] }, error: "'moons' isn't a kind" },
	]
}
