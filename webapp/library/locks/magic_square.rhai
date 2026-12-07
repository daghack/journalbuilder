// magic_square: a name traced as a sigil over a planetary square (a
// kamea), the old way. The square holds 1 to n² once each, every row,
// column and the two long diagonals adding to the same sum,
// n(n² + 1)/2. The page shows the square with most of its numbers gone
// and the sigil drawn over it, one line from cell to cell; a reader fills
// the square in, a line at a time (any line with one number missing gives
// it: the sum less the rest), then reads the number at each corner of the
// sigil in turn, and each number is a sign, 1 the first (sign 0).
// It's a deduction lock: numbers are taken away only while the square
// can still be filled in that way, so it has one filling.
//
// The squares, by order: 3 Saturn, 4 Jupiter, 5 Mars, 6 the Sun, 7 Venus,
// 8 Mercury, 9 the Moon. base is the message's signs, at most n² (27 for
// letters needs the Sun's or larger). order is n (3 to 9), or 0 for the
// smallest that holds base. The seed picks the square (built the odd way,
// the doubly even way or Strachey's, then turned, flipped or every number
// taken from n² + 1) and which numbers go; spare keeps that many more.
//
// square is the square's rows, from the top, parted by "/", the numbers
// by spaces, "." for a number gone ("8 . 6/3 5 7/. 9 2"); trace the
// sigil's corners, cells numbered from 0 along the rows, spaces between.

fn options() {
	#{ base: integer(), order: integer(0), seed: integer(0), spare: integer(0) }
}

fn kamea_order(o) {
	if o.order != 0 { return o.order; }
	let n = 3;
	while n * n < o.base { n += 1; }
	n
}

fn check(o) {
	if o.base < 2 || o.base > 27 {
		throw `the base must be 2 to 27, got ${o.base}`;
	}
	if o.order != 0 && (o.order < 3 || o.order > 9) {
		throw `the planetary squares are of order 3 to 9, got ${o.order}`;
	}
	let n = kamea_order(o);
	if n * n < o.base {
		throw `a square of order ${n} holds ${n * n} numbers, fewer than the ${o.base} signs`;
	}
	if o.spare < 0 {
		throw `spare can't be negative, got ${o.spare}`;
	}
}

fn inputs(o) {
	#{ plain_text: symbol_type(o.base) }
}

fn outputs(o) {
	#{ square: "String", trace: "String" }
}

// A square of order n, row-major: the odd way (de la Loubère's), the
// doubly even way, or Strachey's for the rest.
fn kamea_built(n) {
	let m = [];
	for c in 0..(n * n) { m.push(0); }
	if n % 2 == 1 {
		let i = 0;
		let j = n / 2;
		for k in 1..=(n * n) {
			m[i * n + j] = k;
			let ni = (i + n - 1) % n;
			let nj = (j + 1) % n;
			if m[ni * n + nj] != 0 { ni = (i + 1) % n; nj = j; }
			i = ni;
			j = nj;
		}
	} else if n % 4 == 0 {
		for i in 0..n {
			for j in 0..n {
				let v = i * n + j + 1;
				let keep = (i % 4 == j % 4) || ((i % 4) + (j % 4) == 3);
				m[i * n + j] = if keep { n * n + 1 - v } else { v };
			}
		}
	} else {
		let h = n / 2;
		let a = kamea_built(h);
		let q = h * h;
		for i in 0..h {
			for j in 0..h {
				let v = a[i * h + j];
				m[i * n + j] = v;
				m[(i + h) * n + j + h] = v + q;
				m[i * n + j + h] = v + 2 * q;
				m[(i + h) * n + j] = v + 3 * q;
			}
		}
		let k = (n - 2) / 4;
		for i in 0..h {
			let cols = [];
			for j in 0..k { cols.push(if i == h / 2 { j + 1 } else { j }); }
			for j in (n - k + 1)..n { cols.push(j); }
			for j in cols {
				let t = m[i * n + j];
				m[i * n + j] = m[(i + h) * n + j];
				m[(i + h) * n + j] = t;
			}
		}
	}
	m
}

// The square seen one of sixteen ways: turned, flipped, complemented.
fn kamea_seen(m, n, way) {
	let out = [];
	for c in 0..(n * n) { out.push(0); }
	for i in 0..n {
		for j in 0..n {
			let r = i;
			let c = j;
			if way % 2 == 1 { c = n - 1 - c; }
			for t in 0..((way / 2) % 4) {
				let r2 = c;
				c = n - 1 - r;
				r = r2;
			}
			let v = m[i * n + j];
			out[r * n + c] = if way >= 8 { n * n + 1 - v } else { v };
		}
	}
	out
}

// The square's lines, each a list of cells: rows, columns, diagonals.
fn kamea_lines(n) {
	let lines = [];
	for i in 0..n {
		let row = [];
		let col = [];
		for j in 0..n { row.push(i * n + j); col.push(j * n + i); }
		lines.push(row);
		lines.push(col);
	}
	let d1 = [];
	let d2 = [];
	for i in 0..n { d1.push(i * n + i); d2.push(i * n + n - 1 - i); }
	lines.push(d1);
	lines.push(d2);
	lines
}

// The square filled in a line at a time from what's shown (0 a blank),
// and the order the numbers came, as [cell, line]: as far as it goes.
fn kamea_filled(cells, n) {
	let m = cells;
	let sum = n * (n * n + 1) / 2;
	let lines = kamea_lines(n);
	let steps = [];
	loop {
		let moved = false;
		for (line, l) in lines {
			let blanks = [];
			let total = 0;
			for c in line {
				if m[c] == 0 { blanks.push(c); } else { total += m[c]; }
			}
			if blanks.len() == 1 {
				m[blanks[0]] = sum - total;
				steps.push([blanks[0], l]);
				moved = true;
			}
		}
		if !moved { break; }
	}
	#{ cells: m, steps: steps }
}

// Whether a full square is magic and holds 1 to n² once each.
fn kamea_magic(m, n) {
	let sum = n * (n * n + 1) / 2;
	let seen = [];
	for v in m {
		if v < 1 || v > n * n || v in seen { return false; }
		seen.push(v);
	}
	for line in kamea_lines(n) {
		let total = 0;
		for c in line { total += m[c]; }
		if total != sum { return false; }
	}
	true
}

fn kamea_written(cells, n) {
	let rows = [];
	for i in 0..n {
		let row = "";
		for j in 0..n {
			if j > 0 { row += " "; }
			let v = cells[i * n + j];
			row += if v == 0 { "." } else { `${v}` };
		}
		rows.push(row);
	}
	let out = "";
	for r in rows { out += if out == "" { r } else { `/${r}` }; }
	out
}

// The square as the page writes it: [n, cells], 0 for a blank.
fn kamea_read(text) {
	let rows = text.split("/");
	let n = rows.len();
	let cells = [];
	for r in rows {
		let row = [];
		for w in r.split(" ") {
			if w == "" { continue; }
			row.push(if w == "." { 0 } else { parse_int(w) });
		}
		if row.len() != n { throw `the square should be ${n} by ${n}; a row has ${row.len()}`; }
		cells += row;
	}
	[n, cells]
}

fn lock(o, i) {
	let n = kamea_order(o);
	let rng = new_random(o.seed);
	let ways = [];
	for w in 0..16 { ways.push(w); }
	let full = kamea_seen(kamea_built(n), n, rng.pick(ways));
	if !kamea_magic(full, n) { throw `the square of order ${n} came out wrong`; }
	let order = [];
	for c in 0..(n * n) { order.push(c); }
	for k in 0..order.len() {
		let j = k + (rng.next() * (order.len() - k)).to_int();
		let t = order[k];
		order[k] = order[j];
		order[j] = t;
	}
	let shown = full;
	for c in order {
		let tried = shown;
		tried[c] = 0;
		if kamea_filled(tried, n).cells == full { shown = tried; }
	}
	let kept = 0;
	for c in order {
		if kept >= o.spare { break; }
		if shown[c] == 0 { shown[c] = full[c]; kept += 1; }
	}
	let trace = "";
	for m in i.plain_text {
		let cell = full.index_of(m + 1);
		trace += if trace == "" { `${cell}` } else { ` ${cell}` };
	}
	#{ square: kamea_written(shown, n), trace: trace }
}

// The fillings the square allows, filling a line at a time: one.
fn candidates(o, out) {
	let read = kamea_read(out.square);
	let n = read[0];
	if n != kamea_order(o) { throw `the square is of order ${n}, the lock's ${kamea_order(o)}`; }
	let filled = kamea_filled(read[1], n).cells;
	if 0 in filled || !kamea_magic(filled, n) { return []; }
	[filled]
}

fn kamea_traced(out) {
	let found = [];
	for w in out.trace.split(" ") {
		if w != "" { found.push(parse_int(w)); }
	}
	found
}

fn kamea_signs(o, out, filled) {
	let plain = [];
	for c in kamea_traced(out) {
		if c < 0 || c >= filled.len() { throw `the trace names cell ${c}, but the square has ${filled.len()}`; }
		let m = filled[c] - 1;
		if m >= o.base { throw `cell ${c} holds ${m + 1}, past the ${o.base} signs`; }
		plain.push(m);
	}
	plain
}

fn kamea_the_filling(o, out) {
	let found = candidates(o, out);
	if found.len() != 1 {
		throw "the square can't be filled in a line at a time from what's shown";
	}
	found[0]
}

fn unlock(o, out) {
	#{ plain_text: kamea_signs(o, out, kamea_the_filling(o, out)) }
}

fn solution(o, i, out) {
	let read = kamea_read(out.square);
	let n = read[0];
	let sum = n * (n * n + 1) / 2;
	let filling = kamea_filled(read[1], n);
	let filled = filling.cells;
	let plain = kamea_signs(o, out, filled);
	let kinds = [];
	for k in 0..n { kinds.push(`row ${k + 1}`); kinds.push(`column ${k + 1}`); }
	kinds.push("the falling diagonal");
	kinds.push("the rising diagonal");
	let order = "";
	for s in filling.steps {
		if order != "" { order += ", "; }
		order += `${kinds[s[1]]} gives ${filled[s[0]]}`;
	}
	let numbers = [];
	for c in kamea_traced(out) { numbers.push(filled[c]); }
	let blanks = 0;
	for v in read[1] { if v == 0 { blanks += 1; } }
	let decoded = if o.base == 27 { `"${symbol_text(27, plain)}"` } else { `${plain}` };
	#{
		steps: [
			#{ rule: "the sum", text: `The square holds 1 to ${n * n}; each row, column and long diagonal adds to ${n} times ${n * n + 1}, halved: ${sum}.` },
			#{ rule: "fill it in", text: `A line with one number gone gives it, the sum less the rest: ${order}.` },
			#{ rule: "follow the sigil", text: `From the circle to the bar, the corners fall on ${numbers}.` },
			#{ rule: "read the numbers", text: `Each number less one is a sign: ${decoded}.` },
		],
		hints: [
			"The sigil is drawn over the square: its corners fall on numbers.",
			"Every row, column and long diagonal of the square adds to the same sum.",
			`For a square of ${n}, that sum is ${sum}.`,
			"Look for a line with only one number missing.",
			"The line starts at the circle; 1 is the first sign.",
		],
		effort: #{
			candidates: 1,
			facts: n * n - blanks,
			largest_number: sum,
			tables: 1,
			blanks: blanks,
		},
	}
}

fn examples() {
	[
		#{ options: #{ base: 27, seed: 1 }, inputs: #{ plain_text: symbols(27, "SOL") } },
		#{ options: #{ base: 9, seed: 2 }, inputs: #{ plain_text: [6, 0, 8, 2] } },
		#{ options: #{ base: 16, seed: 3 }, inputs: #{ plain_text: [15, 0, 7] } },
		#{ options: #{ base: 25, seed: 4, spare: 3 }, inputs: #{ plain_text: [24, 12, 0] } },
		#{ options: #{ base: 27, order: 7, seed: 5 }, inputs: #{ plain_text: symbols(27, "VENUS") } },
		#{ options: #{ base: 27, order: 8, seed: 6 }, inputs: #{ plain_text: symbols(27, "MERCURY") } },
		#{ options: #{ base: 27, order: 9, seed: 7 }, inputs: #{ plain_text: symbols(27, "LUNA") } },
		#{ options: #{ base: 27, order: 10, seed: 8 }, inputs: #{ plain_text: symbols(27, "LUNA") }, error: "3 to 9" },
		#{ options: #{ base: 27, order: 4 }, inputs: #{ plain_text: [] }, error: "fewer than the 27 signs" },
		#{ options: #{ base: 28 }, inputs: #{ plain_text: [] }, error: "2 to 27" },
	]
}
