// weavers_rule: a message knotted against cloth woven by a rule. Each row
// of knots, tied (1) or plain (0), comes from the row above by one rule:
// a knot is tied or not by the three above it, the one straight above and
// its neighbours, eight cases in all (an elementary cellular automaton,
// one of 256). The page shows the first rows, never the rule, and the
// message as rows of knots; a reader finds the rule from the rows shown
// (each case, where it's seen, says what comes under it), weaves on a row
// for each row of the message, and where a message knot and the woven
// one differ, reads a 1. It's a deduction lock: the rows shown hold
// every case, so of the 256 rules one fits.
//
// base is the message's signs, each written in bits, the fewest that
// hold base (5 for 27), the first worth most. width is the knots to a
// row (5 to 40); edges "wrap" (the row's ends are neighbours) or "dead"
// (past the ends, plain); rule the rule's number (Wolfram's: case
// 4·left + 2·above + right tied gives that bit of the number), or 0 for
// one the seed picks, among those that weave a mixed cloth; the seed
// picks the first row; spare shows more rows than the fewest.
//
// weave is the rows shown, top first, spaces between ("0110 1011"); knots
// the message as rows of the same width, each to be laid under the next
// row woven on.

fn options() {
	#{
		base: integer(),
		width: integer(11),
		rule: integer(0),
		edges: one_of(["wrap", "dead"], "wrap"),
		seed: integer(0),
		spare: integer(0),
	}
}

fn check(o) {
	if o.base < 2 || o.base > 27 {
		throw `the base must be 2 to 27, got ${o.base}`;
	}
	if o.width < 5 || o.width > 40 {
		throw `a row of 5 to 40 knots, got ${o.width}`;
	}
	if o.rule < 0 || o.rule > 255 {
		throw `the rule is 1 to 255, or 0 for the seed's, got ${o.rule}`;
	}
	if o.spare < 0 {
		throw `spare can't be negative, got ${o.spare}`;
	}
}

fn inputs(o) {
	#{ plain_text: symbol_type(o.base) }
}

fn outputs(o) {
	#{ weave: "String", knots: "String" }
}

fn weave_bits(base) {
	let b = 1;
	while (1 << b) < base { b += 1; }
	b
}

// The case a knot sees in a row: 4·left + 2·above + right.
fn weave_case(row, k, edges) {
	let w = row.len();
	let left = if k > 0 { row[k - 1] } else if edges == "wrap" { row[w - 1] } else { 0 };
	let right = if k < w - 1 { row[k + 1] } else if edges == "wrap" { row[0] } else { 0 };
	4 * left + 2 * row[k] + right
}

fn weave_next(row, rule, edges) {
	let out = [];
	for k in 0..row.len() { out.push((rule >> weave_case(row, k, edges)) & 1); }
	out
}

// The rules, 0 to 255, under which each row shown comes from the last.
fn weave_fitting(rows, edges) {
	let found = [];
	for rule in 0..256 {
		let fits = true;
		for r in 1..rows.len() {
			if weave_next(rows[r - 1], rule, edges) != rows[r] { fits = false; break; }
		}
		if fits { found.push(rule); }
	}
	found
}

// Whether a rule's cloth is mixed enough to hide a message: its rows
// after the first ten, tied between a quarter and three quarters, and no
// row the same as the last.
fn weave_mixed(rule, first, edges) {
	let row = first;
	let tied = 0;
	let all = 0;
	for r in 0..30 {
		let next = weave_next(row, rule, edges);
		if next == row { return false; }
		row = next;
		if r >= 10 {
			for x in row { tied += x; all += 1; }
		}
	}
	4 * tied >= all && 4 * tied <= 3 * all
}

fn weave_rows_text(rows) {
	let out = "";
	for row in rows {
		let s = "";
		for x in row { s += `${x}`; }
		out += if out == "" { s } else { ` ${s}` };
	}
	out
}

fn weave_rows_read(text, what) {
	let rows = [];
	for w in text.split(" ") {
		if w == "" { continue; }
		let row = [];
		for ch in w.chars() {
			if ch == '0' { row.push(0); } else if ch == '1' { row.push(1); } else { throw `${what} should be rows of 0 and 1, got '${w}'`; }
		}
		rows.push(row);
	}
	rows
}

fn lock(o, i) {
	let w = o.width;
	let rng = new_random(o.seed);
	let rules = [30, 45, 73, 75, 86, 89, 90, 101, 105, 110, 124, 135, 137, 149, 150, 169, 193, 225];
	let rule = if o.rule != 0 { o.rule } else { 0 };
	let rows = [];
	for attempt in 0..200 {
		let tried = if o.rule != 0 { o.rule } else { rng.pick(rules) };
		let first = [];
		for k in 0..w { first.push(if rng.next() < 0.5 { 1 } else { 0 }); }
		if !weave_mixed(tried, first, o.edges) { continue; }
		let shown = [first];
		while shown.len() < 16 {
			shown.push(weave_next(shown[shown.len() - 1], tried, o.edges));
			if weave_fitting(shown, o.edges).len() == 1 { break; }
		}
		if weave_fitting(shown, o.edges).len() == 1 {
			rule = tried;
			rows = shown;
			break;
		}
	}
	if rows.len() == 0 {
		throw `no first row of ${w} knots shows rule ${o.rule} whole in 16 rows with a mixed cloth; try another seed, width or rule`;
	}
	for s in 0..o.spare { rows.push(weave_next(rows[rows.len() - 1], rule, o.edges)); }
	let b = weave_bits(o.base);
	let bits = [];
	for m in i.plain_text {
		for k in 0..b { bits.push((m >> (b - 1 - k)) & 1); }
	}
	let knots = [];
	let row = rows[rows.len() - 1];
	let at = 0;
	while at < bits.len() {
		row = weave_next(row, rule, o.edges);
		let out = [];
		for k in 0..w {
			if at + k < bits.len() { out.push(bits[at + k] ^ row[k]); }
		}
		knots.push(out);
		at += w;
	}
	#{ weave: weave_rows_text(rows), knots: weave_rows_text(knots) }
}

// The rules the rows shown fit: one.
fn candidates(o, out) {
	let rows = weave_rows_read(out.weave, "the weave");
	if rows.len() < 2 { throw "the weave should show 2 rows or more"; }
	for r in rows {
		if r.len() != o.width { throw `the weave's rows should be ${o.width} knots, one has ${r.len()}`; }
	}
	weave_fitting(rows, o.edges)
}

fn weave_rule(o, out) {
	let found = candidates(o, out);
	if found.len() != 1 {
		throw `${found.len()} rules fit the rows shown; they should leave one`;
	}
	found[0]
}

// The rows woven on, one for each row of knots, and the bits read.
fn weave_read(o, out) {
	let rule = weave_rule(o, out);
	let rows = weave_rows_read(out.weave, "the weave");
	let knots = weave_rows_read(out.knots, "the knots");
	let row = rows[rows.len() - 1];
	let woven = [];
	let bits = [];
	for kr in knots {
		row = weave_next(row, rule, o.edges);
		woven.push(row);
		for (x, k) in kr { bits.push(x ^ row[k]); }
	}
	let b = weave_bits(o.base);
	if bits.len() % b != 0 { throw `the knots hold ${bits.len()} bits, not a whole number of ${b}-bit signs`; }
	let plain = [];
	for g in 0..(bits.len() / b) {
		let m = 0;
		for k in 0..b { m = m * 2 + bits[g * b + k]; }
		if m >= o.base { throw `sign ${g + 1} reads ${m}, past the ${o.base} signs`; }
		plain.push(m);
	}
	#{ rule: rule, woven: woven, bits: bits, plain: plain }
}

fn unlock(o, out) {
	#{ plain_text: weave_read(o, out).plain }
}

fn solution(o, i, out) {
	let read = weave_read(o, out);
	let rows = weave_rows_read(out.weave, "the weave");
	let cases = ["111", "110", "101", "100", "011", "010", "001", "000"];
	let table = "";
	for c in cases {
		let k = parse_int(c, 2);
		if table != "" { table += ", "; }
		table += `${c} gives ${(read.rule >> k) & 1}`;
	}
	let b = weave_bits(o.base);
	let bits = "";
	for (x, k) in read.bits {
		if k > 0 && k % b == 0 { bits += " "; }
		bits += `${x}`;
	}
	let decoded = if o.base == 27 { `"${symbol_text(27, read.plain)}"` } else { `${read.plain}` };
	#{
		steps: [
			#{ rule: "the eight cases", text: `Under each three knots of a row, the knot below is tied or not by one rule. The ${rows.len()} rows shown give every case: ${table} (rule ${read.rule})${if o.edges == "wrap" { ", the ends of a row neighbours" } else { ", plain past the ends" }}.` },
			#{ rule: "weave on", text: `Weave a row on for each row of knots: ${weave_rows_text(read.woven)}.` },
			#{ rule: "lay the knots under", text: `Where a knot and the woven one differ, a 1; where they agree, a 0: ${bits}.` },
			#{ rule: "read the bits", text: `Each ${b} bits, the first worth most, is a sign: ${decoded}.` },
		],
		hints: [
			"Each row of the cloth comes from the row above by one rule.",
			"A knot is tied or not by the three knots above it.",
			"There are eight ways three knots can be; the rows shown have them all.",
			"The message's knots are the cloth woven on, with the bits of the message changing some.",
			`The rule: ${table}.`,
		],
		effort: #{
			candidates: 256,
			facts: rows.len(),
			largest_number: 1 << b,
			tables: 1,
			knots: read.bits.len() * 2,
		},
	}
}

fn examples() {
	[
		#{ options: #{ base: 27, seed: 1 }, inputs: #{ plain_text: symbols(27, "WOVEN") } },
		#{ options: #{ base: 27, rule: 30, width: 9, seed: 2 }, inputs: #{ plain_text: symbols(27, "THIRTY") } },
		#{ options: #{ base: 27, rule: 90, edges: "dead", width: 13, seed: 3 }, inputs: #{ plain_text: symbols(27, "SIERPINSKI") } },
		#{ options: #{ base: 4, width: 7, seed: 4, spare: 2 }, inputs: #{ plain_text: [3, 2, 1, 0, 3] } },
		#{ options: #{ base: 27, rule: 204 }, inputs: #{ plain_text: symbols(27, "STILL") }, error: "mixed cloth" },
		#{ options: #{ base: 27, width: 4 }, inputs: #{ plain_text: [] }, error: "5 to 40 knots" },
		#{ options: #{ base: 27, rule: 256 }, inputs: #{ plain_text: [] }, error: "1 to 255" },
	]
}
