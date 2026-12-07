// counting_out: a message laid round a ring of places, to be read in the
// order the places fall as they're counted out: from the first place,
// clockwise, every k-th falls, the ring closing up behind it, until none
// are left (Josephus's count). The page shows the ring and which places
// fell first, never k; a reader finds the count from them (the first to
// fall is place k, counting round the ring), counts the ring out, and
// reads the signs in the order they fell. It's a deduction lock: of the
// counts 1 to twice the ring's size, the falls shown fit one only.
//
// The ring has a place for each sign of the message; base is the signs'.
// k is the count, or 0 for one the seed picks, 2 to twice the ring's size.
//
// ring is the signs round the ring, clockwise from the first place; falls
// the places that fell first, counted from 1, in the order they fell,
// spaces between ("4 9 2"): the fewest that leave one count.

fn options() {
	#{ base: integer(), seed: integer(0), k: integer(0) }
}

fn check(o) {
	if o.base < 2 || o.base > 27 {
		throw `the base must be 2 to 27, got ${o.base}`;
	}
	if o.k < 0 {
		throw `k, the count, can't be negative, got ${o.k}`;
	}
}

fn inputs(o) {
	#{ plain_text: symbol_type(o.base) }
}

fn outputs(o) {
	#{ ring: symbol_type(o.base), falls: "String" }
}

// The places of a ring of n, 0 to n - 1, in the order counting every k-th
// out takes them.
fn fall_order(n, k) {
	let left = [];
	for p in 0..n { left.push(p); }
	let order = [];
	let at = 0;
	while left.len() > 0 {
		at = (at + k - 1) % left.len();
		order.push(left[at]);
		left.remove(at);
	}
	order
}

// The counts, 1 to twice n, whose first falls are these.
fn counts_fitting(n, shown) {
	let found = [];
	for k in 1..=2 * n {
		let order = fall_order(n, k);
		let fits = true;
		for (p, j) in shown {
			if order[j] != p { fits = false; break; }
		}
		if fits { found.push(k); }
	}
	found
}

fn lock(o, i) {
	let n = i.plain_text.len();
	if n < 3 {
		throw `a ring needs 3 places or more, so 3 signs of message; got ${n}`;
	}
	let k = o.k;
	if k == 0 {
		let counts = [];
		for c in 2..=2 * n { counts.push(c); }
		k = new_random(o.seed).pick(counts);
	}
	if k > 2 * n {
		throw `k is counted 1 to twice the ring's ${n} places, ${2 * n}; got ${k}`;
	}
	let order = fall_order(n, k);
	let ring = [];
	for p in 0..n { ring.push(0); }
	for (p, j) in order { ring[p] = i.plain_text[j]; }
	// The fewest first falls that leave one count.
	let shown = [];
	for p in order {
		shown.push(p);
		if counts_fitting(n, shown).len() == 1 { break; }
	}
	let falls = "";
	for p in shown {
		if falls != "" { falls += " "; }
		falls += `${p + 1}`;
	}
	#{ ring: ring, falls: falls }
}

// The places the page says fell first, from 0.
fn falls_read(out) {
	let shown = [];
	for word in out.falls.split(" ") {
		if word == "" { continue; }
		let p = parse_int(word) - 1;
		if p < 0 || p >= out.ring.len() {
			throw `falls says place ${word}, but the ring has ${out.ring.len()}`;
		}
		shown.push(p);
	}
	shown
}

// The counts that fit what the page says: one, for it to be solvable.
fn candidates(o, out) {
	counts_fitting(out.ring.len(), falls_read(out))
}

fn the_count(o, out) {
	let found = candidates(o, out);
	if found.len() != 1 {
		throw `${found.len()} counts fit the falls; they should leave one`;
	}
	found[0]
}

fn unlock(o, out) {
	let plain = [];
	for p in fall_order(out.ring.len(), the_count(o, out)) { plain.push(out.ring[p]); }
	#{ plain_text: plain }
}

fn solution(o, i, out) {
	let n = out.ring.len();
	let k = the_count(o, out);
	let shown = falls_read(out);
	let first = shown[0] + 1;
	let maybe = [];
	for c in 1..=2 * n {
		if fall_order(n, c)[0] == shown[0] { maybe.push(c); }
	}
	let order = fall_order(n, k);
	let places = "";
	for p in order {
		if places != "" { places += ", "; }
		places += `${p + 1}`;
	}
	let plain = [];
	for p in order { plain.push(out.ring[p]); }
	let decoded = if o.base == 27 { `"${symbol_text(27, plain)}"` } else { `${plain}` };
	let narrowing = if maybe.len() == 1 {
		`That alone leaves ${k}.`
	} else {
		`Counting each of them on, only ${k} makes the next to fall the ones the page says.`
	};
	#{
		steps: [
			#{ rule: "the first to fall", text: `Place ${first} fell first, so the count is ${first} counted round the ${n} places: one of ${maybe}.` },
			#{ rule: "the next to fall", text: narrowing },
			#{ rule: "count them out", text: `Counting every ${k}th from where the last fell, the ring closing up, they fall in the order ${places}.` },
			#{ rule: "read the fallen", text: `The signs, in the order they fell: ${decoded}.` },
		],
		hints: [
			"The ring is read in the order its places fall.",
			"Count round from the first place, and every so many falls.",
			"The first to fall tells you the count, give or take a whole trip round the ring.",
			"Close the ring up behind each that falls, and count on from there.",
			`Every ${k}th falls.`,
		],
		effort: #{
			candidates: 2 * n,
			facts: shown.len(),
			largest_number: 2 * n,
			tables: 0,
			counts: n * k,
		},
	}
}

fn examples() {
	[
		#{ options: #{ base: 27, seed: 1 }, inputs: #{ plain_text: symbols(27, "THIRTEEN") } },
		#{ options: #{ base: 27, k: 3 }, inputs: #{ plain_text: symbols(27, "JOSEPHUS") }, outputs: #{ ring: symbols(27, "SPJUEOSH"), falls: "3 6" } },
		#{ options: #{ base: 7, seed: 4 }, inputs: #{ plain_text: [3, 1, 4, 1, 5, 6, 2, 0, 6] } },
		#{ options: #{ base: 5, seed: 2 }, inputs: #{ plain_text: [0, 1, 2] } },
		#{ options: #{ base: 27, k: 99 }, inputs: #{ plain_text: symbols(27, "ABC") }, error: "twice the ring's 3 places" },
		#{ options: #{ base: 27 }, inputs: #{ plain_text: symbols(27, "AB") }, error: "3 places or more" },
		#{ options: #{ base: 28 }, inputs: #{ plain_text: [] }, error: "2 to 27" },
	]
}
