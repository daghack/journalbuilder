// vigil_candles: a message kept in candles at a vigil. The candles start
// dark; touching one flips it and its neighbours, lit to dark and dark to
// lit (lights out). Each sign of the message is one vigil: the candles
// touched are its bits, the first so many candles in reading order, 1 for
// a touch. The page shows only the candles left lit after each vigil; a
// reader works back to which were touched (each touch flips the same
// candles whatever came before, and twice is none, so it's a question of
// which candles, not in what order: sums counting round two) and reads
// the bits. It's a deduction lock: only boards where every pattern comes
// from one set of touches are allowed, so each vigil reads one way.
//
// base is the message's signs, each written in bits, the fewest that
// hold base (5 for 27), the first worth most. board is "grid" (rows by
// columns, 2 to 6 each; a candle's neighbours those beside, above and
// below it) or "ring" (candles round a ring, 3 to 27; its neighbours the
// two either side). Of the boards, the 3 by 3 grid and rings of a number
// of candles three doesn't divide can be undone; 4 by 4 and 5 by 5
// can't, and are refused.
//
// vigils is the candles left lit after each vigil, in reading order (a
// grid's rows from the top, a ring's from its top, clockwise), 1 lit,
// spaces between vigils.

fn options() {
	#{
		base: integer(),
		board: one_of(["grid", "ring"], "grid"),
		rows: integer(3),
		columns: integer(3),
		candles: integer(7),
	}
}

// Each candle's touch: the candles it flips, as a bitmask.
fn vigil_touches(o) {
	let out = [];
	if o.board == "ring" {
		let n = o.candles;
		for k in 0..n {
			out.push((1 << k) | (1 << ((k + 1) % n)) | (1 << ((k + n - 1) % n)));
		}
	} else {
		let r = o.rows;
		let c = o.columns;
		for i in 0..r {
			for j in 0..c {
				let m = 1 << (i * c + j);
				if i > 0 { m = m | (1 << ((i - 1) * c + j)); }
				if i < r - 1 { m = m | (1 << ((i + 1) * c + j)); }
				if j > 0 { m = m | (1 << (i * c + j - 1)); }
				if j < c - 1 { m = m | (1 << (i * c + j + 1)); }
				out.push(m);
			}
		}
	}
	out
}

fn vigil_size(o) {
	if o.board == "ring" { o.candles } else { o.rows * o.columns }
}

// The touches that leave `lit` lit (bitmasks), by elimination counting
// round two: [touched] when one set does, [] when none, two when more.
fn vigil_solve(touches, lit) {
	let n = touches.len();
	// Equations: for each candle j, the sum of touches flipping it = lit's bit j.
	let rows = [];
	for j in 0..n {
		let m = 0;
		for (t, k) in touches {
			if ((t >> j) & 1) == 1 { m = m | (1 << k); }
		}
		rows.push([m, (lit >> j) & 1]);
	}
	let pivots = [];
	let r = 0;
	for col in 0..n {
		let p = -1;
		for k in r..n {
			if ((rows[k][0] >> col) & 1) == 1 { p = k; break; }
		}
		if p < 0 { continue; }
		let t = rows[r];
		rows[r] = rows[p];
		rows[p] = t;
		for k in 0..n {
			if k != r && ((rows[k][0] >> col) & 1) == 1 {
				rows[k] = [rows[k][0] ^ rows[r][0], rows[k][1] ^ rows[r][1]];
			}
		}
		pivots.push(col);
		r += 1;
	}
	for k in r..n {
		if rows[k][1] == 1 { return []; }
	}
	let x = 0;
	for (col, k) in pivots {
		if rows[k][1] == 1 { x = x | (1 << col); }
	}
	if pivots.len() < n { return [x, -1]; }
	[x]
}

fn vigil_bits(base) {
	let b = 1;
	while (1 << b) < base { b += 1; }
	b
}

fn check(o) {
	if o.base < 2 || o.base > 27 {
		throw `the base must be 2 to 27, got ${o.base}`;
	}
	if o.board == "ring" && (o.candles < 3 || o.candles > 27) {
		throw `a ring of 3 to 27 candles, got ${o.candles}`;
	}
	if o.board == "grid" && (o.rows < 2 || o.rows > 6 || o.columns < 2 || o.columns > 6) {
		throw `a grid of 2 to 6 rows and columns, got ${o.rows} by ${o.columns}`;
	}
	let b = vigil_bits(o.base);
	if vigil_size(o) < b {
		throw `a vigil of ${vigil_size(o)} candles can't hold a sign's ${b} bits`;
	}
	if vigil_solve(vigil_touches(o), 0).len() != 1 {
		let what = if o.board == "ring" { `a ring of ${o.candles}` } else { `a ${o.rows} by ${o.columns} grid` };
		throw `${what} can't be undone: different touches leave the same candles lit`;
	}
}

fn inputs(o) {
	#{ plain_text: symbol_type(o.base) }
}

fn outputs(o) {
	#{ vigils: "String" }
}

fn lock(o, i) {
	let touches = vigil_touches(o);
	let n = vigil_size(o);
	let b = vigil_bits(o.base);
	let out = "";
	for m in i.plain_text {
		let lit = 0;
		for k in 0..b {
			if ((m >> (b - 1 - k)) & 1) == 1 { lit = lit ^ touches[k]; }
		}
		let s = "";
		for j in 0..n { s += `${(lit >> j) & 1}`; }
		out += if out == "" { s } else { ` ${s}` };
	}
	#{ vigils: out }
}

fn vigil_read(o, out) {
	let n = vigil_size(o);
	let found = [];
	for w in out.vigils.split(" ") {
		if w == "" { continue; }
		if w.len() != n { throw `each vigil should be ${n} candles, got '${w}'`; }
		let lit = 0;
		for (ch, j) in w.chars() {
			if ch == '1' { lit = lit | (1 << j); } else if ch != '0' { throw `vigils are 0 and 1, got '${w}'`; }
		}
		found.push(lit);
	}
	found
}

// The touches each vigil's candles allow: one set, for each.
fn candidates(o, out) {
	let touches = vigil_touches(o);
	let all = [];
	for lit in vigil_read(o, out) {
		let s = vigil_solve(touches, lit);
		if s.len() != 1 { return []; }
		all.push(s[0]);
	}
	[all]
}

fn vigil_touched(o, out) {
	let found = candidates(o, out);
	if found.len() != 1 { throw "the vigils can't be undone one way"; }
	found[0]
}

fn vigil_signs(o, touched) {
	let b = vigil_bits(o.base);
	let plain = [];
	for (x, v) in touched {
		if x >> b != 0 { throw `vigil ${v + 1} touched a candle past the first ${b}`; }
		let m = 0;
		for k in 0..b { m = m * 2 + ((x >> k) & 1); }
		if m >= o.base { throw `vigil ${v + 1} reads ${m}, past the ${o.base} signs`; }
		plain.push(m);
	}
	plain
}

fn unlock(o, out) {
	#{ plain_text: vigil_signs(o, vigil_touched(o, out)) }
}

fn solution(o, i, out) {
	let n = vigil_size(o);
	let b = vigil_bits(o.base);
	let touched = vigil_touched(o, out);
	let plain = vigil_signs(o, touched);
	let said = "";
	for (x, v) in touched {
		let names = [];
		for k in 0..n { if ((x >> k) & 1) == 1 { names.push(k + 1); } }
		if said != "" { said += "; "; }
		said += `vigil ${v + 1}, ${if names.len() == 0 { "none" } else { `${names}` }}`;
	}
	let decoded = if o.base == 27 { `"${symbol_text(27, plain)}"` } else { `${plain}` };
	let neighbours = if o.board == "ring" { "the two either side" } else { "those beside, above and below" };
	#{
		steps: [
			#{ rule: "what a touch does", text: `A touch flips a candle and ${neighbours}; touching twice is not touching, and the order doesn't matter.` },
			#{ rule: "one equation a candle", text: `Each candle is lit if an odd number of the touches near it were made: ${n} equations counting round two, in ${n} unknowns.` },
			#{ rule: "work back", text: `Solving them (take one equation from another to clear a touch, until each touch stands alone), the candles touched, from 1: ${said}.` },
			#{ rule: "read the bits", text: `The first ${b} candles of each vigil, touched 1 and not 0, the first worth most: ${decoded}.` },
		],
		hints: [
			"Each vigil is a sign; which candles were touched are its bits.",
			"A touch flips the candle and its neighbours.",
			"Touching twice undoes itself, and the order of touches doesn't matter.",
			"Only the first few candles of each vigil were ever touched.",
			`In the first vigil, the candles touched were ${said.split(";")[0]}.`,
		],
		effort: #{
			candidates: 1 << b,
			facts: touched.len(),
			largest_number: n,
			tables: 1,
			candles: n * touched.len(),
		},
	}
}

fn examples() {
	[
		#{ options: #{ base: 27 }, inputs: #{ plain_text: symbols(27, "VIGIL") } },
		#{ options: #{ base: 27, board: "ring", candles: 7 }, inputs: #{ plain_text: symbols(27, "TAPER") } },
		#{ options: #{ base: 4, rows: 2, columns: 2 }, inputs: #{ plain_text: [3, 1, 2] } },
		#{ options: #{ base: 27, board: "ring", candles: 5 }, inputs: #{ plain_text: symbols(27, "WAX") } },
		#{
			options: #{ base: 4, board: "ring", candles: 4 },
			inputs: #{ plain_text: [2, 1] },
			outputs: #{ vigils: "1101 1110" },
		},
		#{ options: #{ base: 27, rows: 4, columns: 4 }, inputs: #{ plain_text: [] }, error: "can't be undone" },
		#{ options: #{ base: 27, board: "ring", candles: 6 }, inputs: #{ plain_text: [] }, error: "can't be undone" },
		#{ options: #{ base: 27, board: "ring", candles: 4 }, inputs: #{ plain_text: [] }, error: "can't hold" },
	]
}
