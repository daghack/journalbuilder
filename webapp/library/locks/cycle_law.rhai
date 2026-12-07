// cycle_law: a message rearranged by one rearrangement of its signs done
// over and over, how many times never said. The page shows the
// rearrangement once (what each sign becomes) and a few of what the
// whole turning did ("where sun stood, gate stands"), and the coded text.
// A reader splits the rearrangement into its cycles: each fact says how
// many places round its cycle a sign went, so how many turnings there
// were, counted round that cycle's length; the remainders together give
// the turnings counted round all of them (the Chinese remainder theorem),
// and stepping each coded sign back that many places round its cycle
// reads the message. It's a deduction lock: what the page shows fits one
// count of turnings only.
//
// The seed picks the rearrangement (from 5 signs, one whose cycles come
// round together only after more turnings than its longest has signs)
// and, with k left 0, the count; kinds says which sorts of fact the page
// may use (maps, stays, swaps) and spare adds facts beyond the fewest.
//
// With steer, the whole turning keeps what a lexicon says of the signs
// (its relations that a rearrangement can keep: maps, stays, swaps), from
// the lexicon input: only rearrangements and counts keeping them all are
// picked, and the page needn't show what the lexicon already says.
//
// rearrangement is what each sign becomes, sign 0's first; evidence an
// Evidence of the whole turning; cipher_text the message rearranged;
// lexicon, when steered, the lexicon as given: a reader has it from the
// legend.

fn options() {
	#{
		base: integer(),
		seed: integer(0),
		k: integer(0),
		kinds: array(["maps"]),
		spare: integer(0),
		steer: bool(false),
	}
}

fn check(o) {
	if o.base < 2 || o.base > 27 {
		throw `the base must be 2 to 27, got ${o.base}`;
	}
	if o.k < 0 {
		throw `k, how many turnings, can't be negative, got ${o.k}`;
	}
	if o.kinds.len() == 0 {
		throw "kinds needs at least one of maps, stays, swaps";
	}
	for kind in o.kinds {
		if !(kind in ["maps", "stays", "swaps"]) {
			throw `'${kind}' isn't a kind of fact here; kinds are maps, stays, swaps`;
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
	let out = #{ rearrangement: symbol_type(o.base), evidence: "Evidence", cipher_text: symbol_type(o.base) };
	if o.steer { out.lexicon = "Lexicon"; }
	out
}

// What the lexicon says that a rearrangement can keep, as Evidence.
fn steered_known(o, lexicon) {
	if lexicon.base != o.base {
		throw `the lexicon has ${lexicon.base} signs, the law ${o.base}`;
	}
	lexicon::evidence(lexicon, #{ kinds: ["maps", "stays", "swaps"] })
}

// The counts of turnings, 1 to one short of sigma's order (just k, when
// it's set), that keep what's known.
fn keeping_counts(o, sigma, known) {
	let ord = permutation::order(sigma);
	let counts = [];
	if o.k > 0 {
		counts.push(o.k);
	} else {
		for j in 1..ord { counts.push(j); }
	}
	let out = [];
	for j in counts {
		let turned = permutation::power(sigma, j);
		if turned != permutation::power(sigma, 0) && (known == () || evidence::fits(known, turned)) { out.push(j); }
	}
	out
}

// 0 to n - 1 in an order the generator picks.
fn shuffled(n, rng) {
	let left = [];
	for x in 0..n { left.push(x); }
	let out = [];
	while left.len() > 0 {
		let x = rng.pick(left);
		out.push(x);
		left.retain(|y| y != x);
	}
	out
}

// Every power of the rearrangement, from none to one short of its order:
// the counts of turnings a reader tells apart.
fn every_power(sigma) {
	let out = [];
	for j in 0..permutation::order(sigma) { out.push(permutation::power(sigma, j)); }
	out
}

// Whether its order is at least 6 and more than any one cycle's length.
fn takes_joining(sigma) {
	let ord = permutation::order(sigma);
	let longest = 0;
	for c in permutation::cycles(sigma) { longest = longest.max(c.len()); }
	ord >= 6 && ord > longest
}

fn lock(o, i) {
	let n = o.base;
	let rng = new_random(o.seed);
	let known = if o.steer { steered_known(o, i.lexicon) } else { () };
	// One that takes a while to come round, past 4 signs at least 6
	// turnings, and longer than its longest cycle, so a reader joins the
	// cycles' counts; steered, one some count of which keeps what's known.
	let sigma = shuffled(n, rng);
	let tries = 0;
	while tries < 4000 && !((if n <= 4 { permutation::order(sigma) >= 2 } else { takes_joining(sigma) }) && (known == () || keeping_counts(o, sigma, known).len() > 0)) {
		sigma = shuffled(n, rng);
		tries += 1;
	}
	let ord = permutation::order(sigma);
	let counts = keeping_counts(o, sigma, known);
	if counts.len() == 0 {
		if known != () { throw `no rearrangement of ${n} signs found that keeps everything the lexicon says`; }
		throw `${o.k} turnings of this rearrangement bring every sign home (it comes round in ${ord}): pick another k or seed`;
	}
	let k = rng.pick(counts);
	let turned = permutation::power(sigma, k);
	let choosing = #{ kinds: o.kinds, seed: o.seed, spare: o.spare };
	if known != () { choosing.known = known; }
	let evidence = evidence::choose(turned, every_power(sigma), choosing);
	let cipher = [];
	for x in i.plain_text { cipher.push(turned[x]); }
	let out = #{ rearrangement: sigma, evidence: evidence, cipher_text: cipher };
	if o.steer { out.lexicon = i.lexicon; }
	out
}

// The counts of turnings, round the rearrangement's order, that fit what
// the page says: one, for it to be solvable.
fn candidates(o, out) {
	if out.evidence.base != o.base {
		throw `the evidence is in base ${out.evidence.base}, the lock ${o.base}`;
	}
	let sigma = out.rearrangement;
	let found = evidence::fitting(out.evidence, every_power(sigma));
	if o.steer {
		let known = steered_known(o, out.lexicon);
		found.retain(|j| evidence::fits(known, permutation::power(sigma, j)));
	}
	found
}

fn the_count(o, out) {
	let found = candidates(o, out);
	if found.len() != 1 {
		throw `${found.len()} counts of turnings fit the evidence; it should leave one`;
	}
	found[0]
}

fn unlock(o, out) {
	let back = permutation::power(out.rearrangement, -the_count(o, out));
	let plain = [];
	for y in out.cipher_text { plain.push(back[y]); }
	if o.steer { #{ plain_text: plain, lexicon: out.lexicon } } else { #{ plain_text: plain } }
}

// A cycle written out: "(0 3 5)".
fn cycle_written(c) {
	let said = "(";
	for (x, k) in c {
		if k > 0 { said += " "; }
		said += `${x}`;
	}
	said + ")"
}

// The cycle x is in.
fn cycle_of(cs, x) {
	for c in cs {
		if x in c { return c; }
	}
	[]
}

// How many places on round cycle c y is from x.
fn places_on(c, x, y) {
	modular::reduce(c.index_of(y) - c.index_of(x), c.len())
}

fn solution(o, i, out) {
	let n = o.base;
	let sigma = out.rearrangement;
	let ord = permutation::order(sigma);
	let k = the_count(o, out);
	let cs = permutation::cycles(sigma);
	let written = "";
	for c in cs { written += cycle_written(c); }
	let remainders = [];
	let moduli = [];
	let said = "";
	// What the lexicon says counts as evidence too.
	let facts = if o.steer { steered_known(o, out.lexicon).facts + out.evidence.facts } else { out.evidence.facts };
	for f in facts {
		let x = f.symbols[0];
		let y = if f.fact == "stays" { x } else { f.symbols[1] };
		let c = cycle_of(cs, x);
		let step = places_on(c, x, y);
		remainders.push(step);
		moduli.push(c.len());
		if said != "" { said += "; "; }
		said += switch f.fact {
			"stays" => `${x} stays, so k ≡ 0 (mod ${c.len()})`,
			"swaps" => `${x} and ${y} trade, ${step} of ${c.len()} places apart, so k ≡ ${step} (mod ${c.len()})`,
			_ => `${x} went to ${y}, ${step} place${if step == 1 { "" } else { "s" }} on round ${cycle_written(c)}, so k ≡ ${step} (mod ${c.len()})`,
		};
	}
	let joined = modular::crt(remainders, moduli);
	let plain = [];
	let back = permutation::power(sigma, -k);
	for y in out.cipher_text { plain.push(back[y]); }
	let decoded = if n == 27 { `"${symbol_text(27, plain)}"` } else { `${plain}` };
	let longest = 0;
	for c in cs { longest = longest.max(c.len()); }
	#{
		steps: [
			#{ rule: "find the cycles", text: `Follow each sign to what it becomes until it comes back: ${written}. Together they come round in ${ord} turnings, the lengths' least common multiple.` },
			#{ rule: "a remainder per fact", text: `Each fact says how far round its cycle a sign went: ${said}.` },
			#{ rule: "join the remainders", text: `One count fits them all: k ≡ ${joined.value} (mod ${joined.modulus}), so the rearrangement was done ${k} times over, counting round ${ord}.` },
			#{ rule: "step back", text: `Move each coded sign back ${k} places round its own cycle (${k} counted round the cycle's length); the message is ${decoded}.` },
		],
		hints: [
			"The same rearrangement was done many times over.",
			"Follow one sign through the rearrangement until it comes back: that's a cycle.",
			"A sign's cycle forgets whole trips round it: only the remainder counts.",
			"Each fact gives the count of turnings, round one cycle's length; put them together.",
			`It was done ${k} times over, counting round ${ord}.`,
		],
		effort: #{
			candidates: ord,
			facts: facts.len(),
			largest_number: ord.max(joined.modulus),
			tables: 0,
			longest_cycle: longest,
		},
	}
}

fn examples() {
	[
		#{ options: #{ base: 7, seed: 1 }, inputs: #{ plain_text: [3, 1, 4, 1, 5] } },
		#{ options: #{ base: 27, seed: 3 }, inputs: #{ plain_text: symbols(27, "HELLO") } },
		#{ options: #{ base: 10, seed: 4, kinds: ["maps", "stays"], spare: 1 }, inputs: #{ plain_text: [9, 0, 2] } },
		#{ options: #{ base: 12, seed: 5, k: 1001 }, inputs: #{ plain_text: [11, 7] } },
		#{ options: #{ base: 3, seed: 2 }, inputs: #{ plain_text: [0, 1, 2] } },
		#{
			options: #{ base: 7, seed: 2, steer: true },
			inputs: #{ plain_text: [6, 5, 4], lexicon: #{ kind: "Lexicon", base: 7, names: ["a", "b", "c", "d", "e", "f", "g"], associations: [[], [], [], [], [], [], []],
				facts: [#{ fact: "maps", symbols: [0, 3], word: "becomes" }] } },
		},
		#{
			options: #{ base: 7, steer: true },
			inputs: #{ plain_text: [1], lexicon: #{ kind: "Lexicon", base: 5, names: ["a", "b", "c", "d", "e"], associations: [[], [], [], [], []], facts: [] } },
			error: "the lexicon has 5 signs",
		},
		#{ options: #{ base: 1 }, inputs: #{ plain_text: [] }, error: "2 to 27" },
		#{ options: #{ base: 7, k: -1 }, inputs: #{ plain_text: [] }, error: "can't be negative" },
		#{ options: #{ base: 7, kinds: ["returns"] }, inputs: #{ plain_text: [] }, error: "'returns' isn't a kind of fact here" },
	]
}
