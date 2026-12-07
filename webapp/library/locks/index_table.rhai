// index_table: a message written as powers of a hidden number, counting
// round a prime. Some number g, multiplied by itself over and over
// counting round the prime p, runs through every number 1 to p - 1
// before it comes back to 1 (a primitive root): g¹, g², ... The page
// gives a few entries of that table of powers, never g, and the message
// as numbers; a reader finds which root fits the entries shown, fills the
// table in, and reads each number as the power that gives it (its
// index). It's a deduction lock: of the primitive roots of p, the
// entries shown fit one only.
//
// base is the prime p (3 to 23). The message's signs (message_base of
// them, 27 for letters) are each written as digits in base p - 1, the
// fewest that hold message_base, the first worth most; each digit k is
// written as g to the power k (g⁰ = 1). The seed picks g and the entries
// shown; spare shows more than the fewest.
//
// powers is the entries shown, maps facts ("3 -> 13": g³ is 13; the
// table runs from power 0 to p - 2); cipher_text the numbers, 1 to p - 1.

fn options() {
	#{ base: integer(), message_base: integer(27), seed: integer(0), spare: integer(0) }
}

fn check(o) {
	if o.base < 3 || o.base > 23 || !modular::is_prime(o.base) {
		throw `the base should be a prime, 3 to 23, got ${o.base}`;
	}
	if o.message_base < 2 || o.message_base > 27 {
		throw `the message's base must be 2 to 27, got ${o.message_base}`;
	}
	if o.spare < 0 {
		throw `spare can't be negative, got ${o.spare}`;
	}
}

fn inputs(o) {
	#{ plain_text: symbol_type(o.message_base) }
}

fn outputs(o) {
	#{ powers: "Evidence", cipher_text: symbol_type(o.base) }
}

// The table of a root's powers, power k at k (0 to p - 2), padded to p
// with power p - 1, which is 1 again.
fn index_powers(g, p) {
	let out = [];
	for k in 0..p { out.push(modular::power(g, k, p)); }
	out
}

// The digits a message sign takes in base p - 1.
fn index_digits(p, message_base) {
	let d = 1;
	let held = p - 1;
	while held < message_base { d += 1; held *= p - 1; }
	d
}

fn lock(o, i) {
	let p = o.base;
	let roots = modular::primitive_roots(p);
	let g = new_random(o.seed).pick(roots);
	let laws = [];
	for r in roots { laws.push(index_powers(r, p)); }
	let mine = index_powers(g, p);
	let powers = evidence::choose(mine, laws, #{ kinds: ["maps"], seed: o.seed, spare: o.spare });
	let d = index_digits(p, o.message_base);
	let cipher = [];
	for m in i.plain_text {
		let digits = [];
		let left = m;
		for k in 0..d {
			digits.insert(0, left % (p - 1));
			left /= p - 1;
		}
		for k in digits { cipher.push(mine[k]); }
	}
	#{ powers: powers, cipher_text: cipher }
}

// The primitive roots whose powers fit the entries shown: one.
fn candidates(o, out) {
	if out.powers.base != o.base {
		throw `the powers are counted round ${out.powers.base}, the lock round ${o.base}`;
	}
	let found = [];
	for r in modular::primitive_roots(o.base) {
		if evidence::fits(out.powers, index_powers(r, o.base)) { found.push(r); }
	}
	found
}

fn the_root(o, out) {
	let found = candidates(o, out);
	if found.len() != 1 {
		throw `${found.len()} roots fit the powers shown (${found}); they should leave one`;
	}
	found[0]
}

// Each number's index, and the message read from them.
fn index_read(o, out) {
	let p = o.base;
	let table = index_powers(the_root(o, out), p);
	let d = index_digits(p, o.message_base);
	let c = out.cipher_text;
	if c.len() % d != 0 {
		throw `the cipher has ${c.len()} numbers, not a whole number of ${d}-digit groups`;
	}
	let plain = [];
	let indices = [];
	for g in 0..(c.len() / d) {
		let m = 0;
		for k in 0..d {
			let y = c[g * d + k];
			if y == 0 { throw "0 is no power: the numbers run 1 to p - 1"; }
			let index = table.index_of(y);
			indices.push(index);
			m = m * (p - 1) + index;
		}
		if m >= o.message_base {
			throw `group ${g + 1} reads ${m}, past the message's ${o.message_base} signs`;
		}
		plain.push(m);
	}
	#{ plain: plain, indices: indices }
}

fn unlock(o, out) {
	#{ plain_text: index_read(o, out).plain }
}

fn solution(o, i, out) {
	let p = o.base;
	let g = the_root(o, out);
	let roots = modular::primitive_roots(p);
	let table = index_powers(g, p);
	let read = index_read(o, out);
	let d = index_digits(p, o.message_base);
	let shown = "";
	for f in out.powers.facts {
		if shown != "" { shown += ", "; }
		shown += `power ${f.symbols[0]} is ${f.symbols[1]}`;
	}
	let filled = "";
	for k in 0..(p - 1) {
		if filled != "" { filled += " "; }
		filled += `${table[k]}`;
	}
	let decoded = if o.message_base == 27 { `"${symbol_text(27, read.plain)}"` } else { `${read.plain}` };
	let digits = if d == 1 { "Each index is a sign" } else { `Each ${d} indices, read as digits in base ${p - 1}, the first worth most, are a sign` };
	#{
		steps: [
			#{ rule: "the roots", text: `The numbers whose powers, counting round ${p}, run through all of 1 to ${p - 1}: ${roots}.` },
			#{ rule: "test the entries", text: `The entries shown (${shown}) fit only ${g}.` },
			#{ rule: "fill the table", text: `Multiply by ${g} again and again, counting round ${p}: powers 0 to ${p - 2} are ${filled}.` },
			#{ rule: "look up the indices", text: `Each number's place in the table: ${read.indices}.` },
			#{ rule: "read the digits", text: `${digits}: ${decoded}.` },
		],
		hints: [
			"The table is of one number's powers, counting round the prime.",
			"Each power is the last times the same number.",
			"That number's powers reach every number from 1 up before coming back to 1.",
			"Each coded number is read as the power that gives it.",
			`The number is ${g}.`,
		],
		effort: #{
			candidates: roots.len(),
			facts: out.powers.facts.len(),
			largest_number: (p - 1) * (p - 1),
			tables: 1,
			numbers: out.cipher_text.len(),
		},
	}
}

fn examples() {
	[
		#{ options: #{ base: 23, seed: 1 }, inputs: #{ plain_text: symbols(27, "INDEX") } },
		#{ options: #{ base: 7, seed: 2 }, inputs: #{ plain_text: symbols(27, "ROOT") } },
		#{ options: #{ base: 11, message_base: 10, seed: 3, spare: 1 }, inputs: #{ plain_text: [3, 1, 4, 1, 5, 9] } },
		#{ options: #{ base: 3, message_base: 4 }, inputs: #{ plain_text: [3, 0] } },
		#{
			options: #{ base: 5, message_base: 4, seed: 4 },
			inputs: #{ plain_text: [0, 1, 2, 3] },
			outputs: #{ cipher_text: [1, 3, 4, 2] },
		},
		#{ options: #{ base: 9 }, inputs: #{ plain_text: [] }, error: "a prime, 3 to 23" },
		#{ options: #{ base: 29 }, inputs: #{ plain_text: [] }, error: "a prime, 3 to 23" },
		#{ options: #{ base: 7, message_base: 1 }, inputs: #{ plain_text: [] }, error: "2 to 27" },
	]
}
