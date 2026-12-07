// change_ringing: a message rung on bells. Each bell is a sign; they start
// in rounds (sign 0 first, the rest in order) and each change swaps
// neighbours, the method saying which places stay put, over and over.
// The page gives the method and a row number for each sign of the
// message; the bell ringing first in that row is the sign. Row numbers
// run long, but the method comes back to rounds after so many rows: a
// reader rings until it does, then counts each row number round that
// many and reads its row's lead.
//
// The method is written in place notation, changes parted by dots: each
// change the places (from 1) that stay where they are, the bells in the
// others swapping with their neighbours, left to right; "x" for none
// staying. "x.14" on four bells swaps all, then keeps the first and last
// and swaps the middle two.
//
// base is how many bells (3 to 8); the seed picks the method (one in
// which every bell leads some row) and each row; most is the largest row
// number.
//
// method is the place notation; rows the row numbers, spaces between.

fn options() {
	#{ base: integer(), seed: integer(0), most: integer(100) }
}

fn check(o) {
	if o.base < 3 || o.base > 8 {
		throw `change ringing has 3 to 8 bells, got ${o.base}`;
	}
	if o.most < 1 {
		throw `most, the largest row number, should be 1 or more, got ${o.most}`;
	}
}

fn inputs(o) {
	#{ plain_text: symbol_type(o.base) }
}

fn outputs(o) {
	#{ method: "String", rows: "String" }
}

// A change read from its notation: the places, from 0, that stay.
fn change_read(token, n) {
	let stays = [];
	if token == "x" { return stays; }
	for ch in token.chars() {
		let p = parse_int(`${ch}`) - 1;
		if p < 0 || p >= n || p in stays {
			throw `'${token}' should name places 1 to ${n}, each once, or be x`;
		}
		stays.push(p);
	}
	stays
}

// A row after a change: the bells in the places that don't stay swapping
// with their neighbours, left to right.
fn row_changed(row, stays) {
	let out = row;
	let p = 0;
	let n = row.len();
	while p < n {
		if p in stays { p += 1; continue; }
		if p + 1 >= n || (p + 1) in stays {
			throw `a change leaves place ${p + 1} with no neighbour to swap with`;
		}
		out[p] = row[p + 1];
		out[p + 1] = row[p];
		p += 2;
	}
	out
}

// Every row from rounds until rounds come back (rounds first, not again).
fn rows_rung(method, n) {
	let changes = [];
	for token in method.split(".") { changes.push(change_read(token, n)); }
	let rounds = [];
	for b in 0..n { rounds.push(b); }
	let rows = [rounds];
	let row = rounds;
	let k = 0;
	loop {
		row = row_changed(row, changes[k % changes.len()]);
		k += 1;
		if row == rounds && k % changes.len() == 0 { break; }
		rows.push(row);
		if rows.len() > 100000 { throw "the method doesn't come back to rounds"; }
	}
	rows
}

// A change the generator picks: neighbours swap, or a place stays, left
// to right, not every place staying.
fn change_picked(n, rng) {
	loop {
		let token = "";
		let p = 0;
		while p < n {
			if p + 1 < n && rng.next() < 0.7 {
				p += 2;
			} else {
				token += `${p + 1}`;
				p += 1;
			}
		}
		if token.len() < n {
			return if token == "" { "x" } else { token };
		}
	}
}

// Whether every bell leads some row.
fn all_lead(rows, n) {
	let led = [];
	for row in rows {
		if !(row[0] in led) { led.push(row[0]); }
	}
	led.len() == n
}

fn lock(o, i) {
	let n = o.base;
	let rng = new_random(o.seed);
	let method = "";
	let rows = [];
	for attempt in 0..500 {
		let tokens = [];
		for c in 0..(2 + attempt % 2) { tokens.push(change_picked(n, rng)); }
		let tried = "";
		for t in tokens {
			if tried != "" { tried += "."; }
			tried += t;
		}
		let rung = rows_rung(tried, n);
		if all_lead(rung, n) && rung.len() >= 2 * n {
			method = tried;
			rows = rung;
			break;
		}
	}
	if method == "" {
		throw `no method found for ${n} bells from seed ${o.seed}`;
	}
	let period = rows.len();
	let named = "";
	for m in i.plain_text {
		let fits = [];
		for r in 1..=o.most {
			if rows[r % period][0] == m { fits.push(r); }
		}
		if fits.len() == 0 {
			throw `no row up to ${o.most} has bell ${m} leading; allow a larger most`;
		}
		if named != "" { named += " "; }
		named += `${rng.pick(fits)}`;
	}
	#{ method: method, rows: named }
}

fn row_numbers(out) {
	let found = [];
	for word in out.rows.split(" ") {
		if word != "" { found.push(parse_int(word)); }
	}
	found
}

fn unlock(o, out) {
	let rows = rows_rung(out.method, o.base);
	let plain = [];
	for r in row_numbers(out) { plain.push(rows[r % rows.len()][0]); }
	#{ plain_text: plain }
}

fn solution(o, i, out) {
	let n = o.base;
	let rows = rows_rung(out.method, n);
	let period = rows.len();
	let numbers = row_numbers(out);
	let cut = "";
	let read = [];
	let largest = 0;
	for r in numbers {
		largest = largest.max(r);
		if cut != "" { cut += ", "; }
		cut += `${r} is row ${r % period}`;
		read.push(rows[r % period][0]);
	}
	let changes = out.method.split(".");
	#{
		steps: [
			#{ rule: "the changes", text: `The method's ${changes.len()} changes, over and over: in each, the places named stay and the rest swap with their neighbours ("x", none stay).` },
			#{ rule: "ring to rounds", text: `From rounds, ringing the changes comes back to rounds after ${period} rows; write them all down.` },
			#{ rule: "cut the rows short", text: `Count each row number round ${period}: ${cut}.` },
			#{ rule: "read the leads", text: `The bell ringing first in each: ${read}.` },
		],
		hints: [
			"Each number names a row of the ringing; the bell first in it is the sign.",
			"Start in rounds, every bell in its own place.",
			"The ringing comes back to rounds sooner or later, and then repeats.",
			"So a row's number only matters counted round the rows before rounds return.",
			`Rounds return after ${period} rows.`,
		],
		effort: #{
			candidates: 1,
			facts: numbers.len(),
			largest_number: largest,
			tables: 1,
			rows: period,
		},
	}
}

fn examples() {
	[
		#{ options: #{ base: 4, seed: 1 }, inputs: #{ plain_text: [3, 1, 2, 0] } },
		#{ options: #{ base: 6, seed: 2, most: 500 }, inputs: #{ plain_text: [5, 0, 4, 1, 3, 2] } },
		#{ options: #{ base: 5, seed: 3 }, inputs: #{ plain_text: [4, 4, 0] } },
		#{ options: #{ base: 8, seed: 4 }, inputs: #{ plain_text: [7, 6, 5, 4, 3, 2, 1, 0] } },
		#{ options: #{ base: 3, seed: 5 }, inputs: #{ plain_text: [2, 1] } },
		#{ options: #{ base: 9 }, inputs: #{ plain_text: [] }, error: "3 to 8 bells" },
		#{ options: #{ base: 4, most: 0 }, inputs: #{ plain_text: [] }, error: "1 or more" },
	]
}
