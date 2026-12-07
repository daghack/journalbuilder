// two_classes: a message hidden in a cover text whose signs fall into two
// classes, blessed and cursed, a bit apiece. The page labels a few signs
// with their class and gives the cover text, never the rule that sorts
// them; a reader finds the rule from the labels, sorts every sign of the
// cover, and reads the bits in groups, a message sign to a group. It's a
// deduction lock: of the four rules, the labels shown fit one only.
//
// The rules, counting round the base (the cover's signs, 0 to base - 1),
// each naming the blessed:
//   residues      the squares: 0, 1, 4, 9, ... counted round the base
//   non_residues  the signs that are no square
//   units         the signs sharing no factor with the base
//   non_units     the signs that do (0 among them)
// rule picks one (it must sort the base's signs otherwise than the other
// three, and leave neither class empty: 5 or more signs, and not every
// base); the seed picks the labels and each cover sign within its class;
// spare adds labels beyond the fewest.
//
// message_base is the message's signs (27 for letters): each is written
// in bits, the fewest that hold message_base (5 for 27), the first bit
// first, 1 a blessed sign and 0 a cursed one.
//
// evidence is the labels, class facts ("4 is in class 1", 1 blessed);
// cover_text the cover.

fn options() {
	#{
		base: integer(),
		rule: one_of(["residues", "non_residues", "units", "non_units"], "residues"),
		message_base: integer(27),
		seed: integer(0),
		spare: integer(0),
	}
}

// The four rules, in order.
fn class_rules() {
	["residues", "non_residues", "units", "non_units"]
}

// Each sign's class under a rule: 1 blessed, 0 cursed.
fn class_table(rule, n) {
	let squares = modular::residues(n);
	let units = modular::units(n);
	let out = [];
	for x in 0..n {
		let blessed = switch rule {
			"residues" => x in squares,
			"non_residues" => !(x in squares),
			"units" => x in units,
			_ => !(x in units),
		};
		out.push(if blessed { 1 } else { 0 });
	}
	out
}

// The bits a message sign takes: the fewest holding message_base.
fn class_bits(message_base) {
	let b = 1;
	while (1 << b) < message_base { b += 1; }
	b
}

fn check(o) {
	if o.base < 2 || o.base > 27 {
		throw `the base must be 2 to 27, got ${o.base}`;
	}
	if o.message_base < 2 || o.message_base > 27 {
		throw `the message's base must be 2 to 27, got ${o.message_base}`;
	}
	if o.spare < 0 {
		throw `spare can't be negative, got ${o.spare}`;
	}
	let mine = class_table(o.rule, o.base);
	if !(1 in mine) || !(0 in mine) {
		throw `in base ${o.base}, ${o.rule} leaves a class empty; choose another base`;
	}
	for r in class_rules() {
		if r != o.rule && class_table(r, o.base) == mine {
			throw `in base ${o.base}, ${o.rule} and ${r} sort the signs alike, so no labels could tell them apart; choose another base`;
		}
	}
}

fn inputs(o) {
	#{ plain_text: symbol_type(o.message_base) }
}

fn outputs(o) {
	#{ evidence: "Evidence", cover_text: symbol_type(o.base) }
}

// The rules' tables, each once (two may coincide in some bases).
fn class_tables(n) {
	let out = [];
	for r in class_rules() {
		let t = class_table(r, n);
		if !(t in out) { out.push(t); }
	}
	out
}

fn lock(o, i) {
	let n = o.base;
	let mine = class_table(o.rule, n);
	let evidence = evidence::choose(mine, class_tables(n), #{ kinds: ["class"], seed: o.seed, spare: o.spare });
	let classes = [[], []];
	for x in 0..n { classes[mine[x]].push(x); }
	let rng = new_random(o.seed);
	let b = class_bits(o.message_base);
	let cover = [];
	for m in i.plain_text {
		for k in 0..b {
			let bit = (m >> (b - 1 - k)) & 1;
			cover.push(rng.pick(classes[bit]));
		}
	}
	#{ evidence: evidence, cover_text: cover }
}

// The rules the labels fit, by name: one, for it to be solvable.
fn candidates(o, out) {
	if out.evidence.base != o.base {
		throw `the evidence is in base ${out.evidence.base}, the lock ${o.base}`;
	}
	let found = [];
	for r in class_rules() {
		if evidence::fits(out.evidence, class_table(r, o.base)) { found.push(r); }
	}
	found
}

fn the_class_rule(o, out) {
	let found = candidates(o, out);
	if found.len() != 1 {
		throw `${found.len()} rules fit the labels (${found}); they should leave one`;
	}
	found[0]
}

// The message read from the cover's classes, and the bits.
fn class_read(o, out, table) {
	let b = class_bits(o.message_base);
	let cover = out.cover_text;
	if cover.len() % b != 0 {
		throw `the cover has ${cover.len()} signs, not a whole number of ${b}-bit groups`;
	}
	let plain = [];
	let bits = "";
	for g in 0..(cover.len() / b) {
		let m = 0;
		for k in 0..b {
			let bit = table[cover[g * b + k]];
			m = m * 2 + bit;
			bits += `${bit}`;
		}
		bits += " ";
		if m >= o.message_base {
			throw `group ${g + 1} reads ${m}, past the message's ${o.message_base} signs`;
		}
		plain.push(m);
	}
	bits.trim();
	#{ plain: plain, bits: bits }
}

fn unlock(o, out) {
	let rule = the_class_rule(o, out);
	#{ plain_text: class_read(o, out, class_table(rule, o.base)).plain }
}

fn solution(o, i, out) {
	let n = o.base;
	let rule = the_class_rule(o, out);
	let table = class_table(rule, n);
	let read = class_read(o, out, table);
	let b = class_bits(o.message_base);
	let blessed = [];
	for x in 0..n { if table[x] == 1 { blessed.push(x); } }
	let labels = "";
	for f in out.evidence.facts {
		if labels != "" { labels += ", "; }
		labels += `${f.symbols[0]} ${if f.times == 1 { "blessed" } else { "cursed" }}`;
	}
	let decoded = if o.message_base == 27 { `"${symbol_text(27, read.plain)}"` } else { `${read.plain}` };
	let named = switch rule {
		"residues" => "the squares",
		"non_residues" => "the signs that are no square",
		"units" => "the signs sharing no factor with the base",
		_ => "the signs sharing a factor with the base",
	};
	#{
		steps: [
			#{ rule: "the four rules", text: `Counting round ${n}, the blessed may be the squares, the signs that are no square, the signs sharing no factor with ${n}, or the signs sharing one: list each.` },
			#{ rule: "test the labels", text: `The labels (${labels}) fit only ${rule}: the blessed are ${named}.` },
			#{ rule: "sort the cover", text: `The blessed signs are ${blessed}; the cover reads ${read.bits}, a 1 for each blessed sign.` },
			#{ rule: "read the groups", text: `Each ${b} bits, the first bit worth most, is a sign: ${decoded}.` },
		],
		hints: [
			"The cover's signs are of two kinds, and only the kind matters.",
			"A blessed sign is a 1, a cursed one a 0.",
			`The bits go in groups of ${b}, each a sign of the message.`,
			"What makes a sign blessed is arithmetic, counting round the base: squares, or sharing a factor.",
			`The blessed are ${named}.`,
		],
		effort: #{
			candidates: 4,
			facts: out.evidence.facts.len(),
			largest_number: (n - 1) * (n - 1),
			tables: 1,
			bits: out.cover_text.len(),
		},
	}
}

fn examples() {
	[
		#{ options: #{ base: 7, seed: 1 }, inputs: #{ plain_text: symbols(27, "SALT") } },
		#{ options: #{ base: 27, rule: "units", seed: 2 }, inputs: #{ plain_text: symbols(27, "HIDDEN") } },
		#{ options: #{ base: 11, rule: "non_residues", seed: 3, spare: 1 }, inputs: #{ plain_text: symbols(27, "ASH") } },
		#{ options: #{ base: 10, rule: "non_units", message_base: 4, seed: 4 }, inputs: #{ plain_text: [3, 0, 2, 1] } },
		#{ options: #{ base: 13, seed: 5, message_base: 2 }, inputs: #{ plain_text: [1, 0, 1, 1, 0] } },
		#{ options: #{ base: 2 }, inputs: #{ plain_text: [] }, error: "leaves a class empty" },
		#{ options: #{ base: 7, message_base: 28 }, inputs: #{ plain_text: [] }, error: "2 to 27" },
		#{ options: #{ base: 1 }, inputs: #{ plain_text: [] }, error: "2 to 27" },
	]
}
