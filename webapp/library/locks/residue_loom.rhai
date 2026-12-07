// residue_loom: a message woven into cloth. A loom has p rows (the weft)
// and q columns (the warp), p and q sharing no factor; the numbers 0 to
// p·q - 1 are woven in along its wrapping diagonal, each one row down and
// one column right of the last, coming round at the edges, so every cell
// holds one number. Where the weaving began is never given. The page
// shows a few cells' numbers and the message as cells, a row and a column
// for each sign; a reader fills the loom in from the cells shown, walking
// the diagonal, and reads each sign's cell. It's a deduction lock: of the
// p·q places the weaving could have begun, the cells shown fit one only.
//
// base is the message's signs (2 to 27); rows and columns are p and q,
// sharing no factor, p·q at least base, or 0 for both, the seed picking
// them (p·q from base to twice it, neither more than twice the other and one); the seed picks where the weaving
// began and the cells shown; spare shows more than the fewest.
//
// loom is the cells shown, maps facts ("12 -> 9": 12 is woven in cell 9,
// row 9 / q and column 9 counted round q, from 0); rows and cols each
// sign's row and column.

fn options() {
	#{ base: integer(), rows: integer(0), columns: integer(0), seed: integer(0), spare: integer(0) }
}

fn check(o) {
	if o.base < 2 || o.base > 27 {
		throw `the base must be 2 to 27, got ${o.base}`;
	}
	if (o.rows == 0) != (o.columns == 0) {
		throw `give rows and columns both, or neither; got ${o.rows} and ${o.columns}`;
	}
	if o.rows != 0 {
		if o.rows < 2 || o.columns < 2 || o.rows > 27 || o.columns > 27 {
			throw `rows and columns should be 2 to 27, got ${o.rows} and ${o.columns}`;
		}
		if modular::gcd(o.rows, o.columns) != 1 {
			throw `${o.rows} rows and ${o.columns} columns share the factor ${modular::gcd(o.rows, o.columns)}, so the diagonal wouldn't reach every cell`;
		}
		if o.rows * o.columns < o.base {
			throw `a loom of ${o.rows} by ${o.columns} has ${o.rows * o.columns} cells, fewer than the ${o.base} signs`;
		}
	}
	if o.spare < 0 {
		throw `spare can't be negative, got ${o.spare}`;
	}
}

// The loom's size: [p, q].
fn loom_size(o) {
	if o.rows != 0 { return [o.rows, o.columns]; }
	let fits = [];
	for p in 2..=27 {
		for q in 2..=27 {
			if p < q && q <= 2 * p + 1 && modular::gcd(p, q) == 1 && p * q >= o.base && p * q <= 2 * o.base.max(3) { fits.push([p, q]); }
		}
	}
	new_random(o.seed + 1).pick(fits)
}

fn inputs(o) {
	#{ plain_text: symbol_type(o.base) }
}

fn outputs(o) {
	let s = loom_size(o);
	#{ loom: "Evidence", rows: symbol_type(s[0]), cols: symbol_type(s[1]) }
}

// The loom woven from where it began, t: number x in cell
// ((x + t) mod p) · q + (x + t) mod q.
fn loom_cells(t, p, q) {
	let out = [];
	for x in 0..(p * q) { out.push(((x + t) % p) * q + (x + t) % q); }
	out
}

fn lock(o, i) {
	let s = loom_size(o);
	let p = s[0];
	let q = s[1];
	let starts = [];
	for t in 0..(p * q) { starts.push(t); }
	let t = new_random(o.seed).pick(starts);
	let laws = [];
	for u in starts { laws.push(loom_cells(u, p, q)); }
	let mine = loom_cells(t, p, q);
	let loom = evidence::choose(mine, laws, #{ kinds: ["maps"], seed: o.seed, spare: o.spare });
	let rows = [];
	let cols = [];
	for m in i.plain_text {
		rows.push(mine[m] / q);
		cols.push(mine[m] % q);
	}
	#{ loom: loom, rows: rows, cols: cols }
}

// Where the weaving could have begun, given the cells shown: one.
fn candidates(o, out) {
	let s = loom_size(o);
	if out.loom.base != s[0] * s[1] {
		throw `the loom shown has ${out.loom.base} cells, the lock's ${s[0] * s[1]}`;
	}
	let found = [];
	for t in 0..(s[0] * s[1]) {
		if evidence::fits(out.loom, loom_cells(t, s[0], s[1])) { found.push(t); }
	}
	found
}

// The loom filled in: the number in each cell.
fn loom_filled(o, out) {
	let found = candidates(o, out);
	if found.len() != 1 {
		throw `${found.len()} weavings fit the cells shown; they should leave one`;
	}
	let s = loom_size(o);
	let cells = loom_cells(found[0], s[0], s[1]);
	let filled = [];
	for c in 0..cells.len() { filled.push(0); }
	for (c, x) in cells { filled[c] = x; }
	filled
}

fn loom_read(o, out) {
	let q = loom_size(o)[1];
	let filled = loom_filled(o, out);
	if out.rows.len() != out.cols.len() {
		throw `${out.rows.len()} rows but ${out.cols.len()} columns; each sign has one of each`;
	}
	let plain = [];
	for k in 0..out.rows.len() {
		let x = filled[out.rows[k] * q + out.cols[k]];
		if x >= o.base { throw `row ${out.rows[k]}, column ${out.cols[k]} holds ${x}, past the ${o.base} signs`; }
		plain.push(x);
	}
	plain
}

fn unlock(o, out) {
	#{ plain_text: loom_read(o, out) }
}

fn solution(o, i, out) {
	let s = loom_size(o);
	let p = s[0];
	let q = s[1];
	let plain = loom_read(o, out);
	let shown = "";
	for f in out.loom.facts {
		if shown != "" { shown += ", "; }
		shown += `${f.symbols[0]} at row ${f.symbols[1] / q}, column ${f.symbols[1] % q}`;
	}
	let cells = "";
	for k in 0..plain.len() {
		if cells != "" { cells += ", "; }
		cells += `(${out.rows[k]}, ${out.cols[k]}) holds ${plain[k]}`;
	}
	let decoded = if o.base == 27 { `"${symbol_text(27, plain)}"` } else { `${plain}` };
	#{
		steps: [
			#{ rule: "the weave", text: `Each number is one row down and one column right of the last, coming round at the edges of the ${p} rows and ${q} columns; as ${p} and ${q} share no factor, the diagonal reaches all ${p * q} cells.` },
			#{ rule: "the cells shown", text: `The page shows ${shown}.` },
			#{ rule: "fill the loom", text: "Walk the diagonal on from a number shown, and back, a number to a cell, until the loom is full." },
			#{ rule: "read the cells", text: `Each sign's row and column, from 0: ${cells}: ${decoded}.` },
		],
		hints: [
			"Each sign is a cell of the loom: its row and its column.",
			"The numbers run along a diagonal that wraps round the edges.",
			"Counting on by one moves a row down and a column across.",
			`A number's row is it counted round ${p}, shifted; its column it counted round ${q}, shifted the same.`,
			`Start from ${out.loom.facts[0].symbols[0]} and walk.`,
		],
		effort: #{
			candidates: p * q,
			facts: out.loom.facts.len(),
			largest_number: p * q,
			tables: 1,
			cells: p * q,
		},
	}
}

fn examples() {
	[
		#{ options: #{ base: 27, rows: 4, columns: 7, seed: 1 }, inputs: #{ plain_text: symbols(27, "WARP AND WEFT") } },
		#{ options: #{ base: 27, seed: 2 }, inputs: #{ plain_text: symbols(27, "LOOM") } },
		#{ options: #{ base: 10, seed: 3, spare: 2 }, inputs: #{ plain_text: [9, 0, 5] } },
		#{
			options: #{ base: 6, rows: 2, columns: 3, seed: 4 },
			inputs: #{ plain_text: [0, 1, 2, 3, 4, 5] },
		},
		#{ options: #{ base: 27, rows: 4, columns: 6 }, inputs: #{ plain_text: [] }, error: "share the factor 2" },
		#{ options: #{ base: 27, rows: 3, columns: 7 }, inputs: #{ plain_text: [] }, error: "fewer than the 27 signs" },
		#{ options: #{ base: 27, rows: 4 }, inputs: #{ plain_text: [] }, error: "both, or neither" },
		#{ options: #{ base: 28 }, inputs: #{ plain_text: [] }, error: "2 to 27" },
	]
}
