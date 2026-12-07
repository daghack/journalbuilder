// sequence_key: a message with a sequence's next terms added to it, one
// to a sign, counting round the base: a running key. The page gives the
// sequence's opening terms and says what kind of rule it follows, never
// the rule. A reader finds the rule from the opening, carries the
// sequence on past it, and takes each term from its sign. It's a
// deduction lock: the opening is the fewest terms that leave one rule of
// its kind (plus spare), so it can be carried on one way only.
//
// rule is the kind the page names, counting round the base:
//   progression  each term the last plus the same step: a, a + d, a + 2d
//   powers       each the last times the same number: c, cg, cg², ...
//                (a prime base: 2, 3, 5, 7, 11, 13, 17, 19 or 23)
//   recurrence   each p times the last plus q times the one before
// The seed picks the rule's numbers (a progression's step sharing no
// factor with the base, powers' ratio taking half the base or more to
// come round); spare adds terms to the opening.
//
// opening is the sequence's first terms; cipher_text the message, the
// terms after the opening added to it in turn.

fn options() {
	#{
		base: integer(),
		rule: one_of(["progression", "powers", "recurrence"], "progression"),
		seed: integer(0),
		spare: integer(0),
	}
}

fn check(o) {
	if o.base < 2 || o.base > 27 {
		throw `the base must be 2 to 27, got ${o.base}`;
	}
	if o.rule == "powers" && (o.base < 3 || !modular::is_prime(o.base)) {
		throw `powers need a prime base of 3 or more, got ${o.base}`;
	}
	if o.spare < 0 {
		throw `spare can't be negative, got ${o.spare}`;
	}
}

fn inputs(o) {
	#{ plain_text: symbol_type(o.base) }
}

fn outputs(o) {
	#{ opening: symbol_type(o.base), cipher_text: symbol_type(o.base) }
}

// The first count terms of the rule with these numbers.
fn seq_terms(rule, numbers, n, count) {
	let out = [];
	if rule == "progression" {
		for i in 0..count { out.push(modular::reduce(numbers[0] + numbers[1] * i, n)); }
	} else if rule == "powers" {
		let t = numbers[0];
		for i in 0..count {
			out.push(t);
			t = modular::reduce(t * numbers[1], n);
		}
	} else {
		let a = numbers[0];
		let b = numbers[1];
		for i in 0..count {
			out.push(a);
			let next = modular::reduce(numbers[2] * b + numbers[3] * a, n);
			a = b;
			b = next;
		}
	}
	out
}

// Every rule of the kind whose opening is these terms, as its numbers: a
// progression's [a, d] (d not 0), powers' [c, g] (c not 0, g not 0 or
// 1), a recurrence's [first, second, p, q]. Two terms at least.
fn seq_fitting(rule, n, opening) {
	let found = [];
	let t = opening.len();
	if rule == "progression" {
		let d = modular::reduce(opening[1] - opening[0], n);
		if d != 0 && seq_terms(rule, [opening[0], d], n, t) == opening { found.push([opening[0], d]); }
	} else if rule == "powers" {
		if opening[0] != 0 {
			for g in 2..n {
				if seq_terms(rule, [opening[0], g], n, t) == opening { found.push([opening[0], g]); }
			}
		}
	} else {
		for p in 0..n {
			for q in 0..n {
				let numbers = [opening[0], opening[1], p, q];
				if seq_terms(rule, numbers, n, t) == opening { found.push(numbers); }
			}
		}
	}
	found
}

// How many rules the kind holds: what a reader weighs.
fn seq_family_size(rule, n) {
	switch rule {
		"progression" => n * (n - 1),
		"powers" => (n - 1) * (n - 2),
		_ => n * n * n * n,
	}
}

fn lock(o, i) {
	let n = o.base;
	let rng = new_random(o.seed);
	let all = [];
	for x in 0..n { all.push(x); }
	let nonzero = [];
	for x in 1..n { nonzero.push(x); }
	let numbers = [];
	let opening = [];
	for attempt in 0..300 {
		numbers = switch o.rule {
			// A step sharing no factor with the base, so the key runs
			// through every sign before it repeats.
			"progression" => [rng.pick(all), rng.pick(modular::units(n))],
			// A ratio that takes half the signs or more to come round.
			"powers" => {
				let gs = [];
				for g in 2..n {
					if 2 * modular::order(g, n) >= n - 1 { gs.push(g); }
				}
				[rng.pick(nonzero), rng.pick(gs)]
			},
			_ => [rng.pick(all), rng.pick(all), rng.pick(nonzero), rng.pick(nonzero)],
		};
		// The fewest terms, two at least, that leave this rule alone.
		opening = [];
		for t in 2..=8 {
			let tried = seq_terms(o.rule, numbers, n, t);
			if seq_fitting(o.rule, n, tried).len() == 1 { opening = tried; break; }
		}
		if opening.len() > 0 { break; }
	}
	if opening.len() == 0 {
		throw `no ${o.rule} rule in base ${n} from seed ${o.seed} is pinned down by 8 terms`;
	}
	let t = opening.len() + o.spare;
	let terms = seq_terms(o.rule, numbers, n, t + i.plain_text.len());
	let cipher = [];
	for (x, k) in i.plain_text { cipher.push(modular::reduce(x + terms[t + k], n)); }
	#{ opening: terms.extract(0, t), cipher_text: cipher }
}

// The rules of its kind the opening fits: one, for it to be solvable.
fn candidates(o, out) {
	if out.opening.len() < 2 {
		throw `the opening should have 2 terms or more, got ${out.opening.len()}`;
	}
	seq_fitting(o.rule, o.base, out.opening)
}

fn the_rule(o, out) {
	let found = candidates(o, out);
	if found.len() != 1 {
		throw `${found.len()} ${o.rule} rules fit the opening; it should leave one`;
	}
	found[0]
}

fn unlock(o, out) {
	let n = o.base;
	let t = out.opening.len();
	let terms = seq_terms(o.rule, the_rule(o, out), n, t + out.cipher_text.len());
	let plain = [];
	for (y, k) in out.cipher_text { plain.push(modular::reduce(y - terms[t + k], n)); }
	#{ plain_text: plain }
}

fn solution(o, i, out) {
	let n = o.base;
	let s = out.opening;
	let t = s.len();
	let numbers = the_rule(o, out);
	let terms = seq_terms(o.rule, numbers, n, t + out.cipher_text.len());
	let key = terms.extract(t);
	let plain = [];
	for (y, k) in out.cipher_text { plain.push(modular::reduce(y - key[k], n)); }
	let decoded = if n == 27 { `"${symbol_text(27, plain)}"` } else { `${plain}` };
	let largest = 0;
	let finding = "";
	if o.rule == "progression" {
		finding = `The step is the second less the first: ${s[1]} - ${s[0]} = ${numbers[1]}, counting round ${n}; each term is the last plus ${numbers[1]}.`;
		largest = 2 * n;
	} else if o.rule == "powers" {
		let undo = modular::inverse(s[0], n);
		finding = `The ratio is the second over the first: ${s[1]} times ${undo} (the number that undoes ${s[0]}) is ${numbers[1]}, counting round ${n}; each term is the last times ${numbers[1]}.`;
		largest = n * n;
	} else {
		finding = `Each term from the third on gives an equation, next = p times last + q times the one before: of the ${n * n} pairs, only p = ${numbers[2]}, q = ${numbers[3]} fits them all.`;
		largest = 2 * n * n;
	}
	#{
		steps: [
			#{ rule: "the kind of rule", text: switch o.rule {
				"progression" => `A progression: the same step added each time, counting round ${n}.`,
				"powers" => `Powers: the same number multiplied each time, counting round ${n}.`,
				_ => `A recurrence: each term p times the last plus q times the one before, counting round ${n}.`,
			} },
			#{ rule: "find the rule", text: finding },
			#{ rule: "carry it on", text: `After the ${t} terms of the opening come ${key}.` },
			#{ rule: "take the key away", text: `Take each from its coded sign, counting round ${n}: ${decoded}.` },
		],
		hints: [
			"The numbers at the start go on, and the message is hidden under the ones that follow.",
			"Find what takes each term of the opening to the next.",
			"Count round the base: past the last sign comes the first again.",
			"Carry the sequence on, a term for each coded sign, and take each term away.",
			`The next terms are ${key.extract(0, 3.min(key.len()))}.`,
		],
		effort: #{
			candidates: seq_family_size(o.rule, n),
			facts: t,
			largest_number: largest,
			tables: 0,
			terms: out.cipher_text.len(),
		},
	}
}

fn examples() {
	[
		#{ options: #{ base: 27, seed: 1 }, inputs: #{ plain_text: symbols(27, "FOLLOW THE COUNT") } },
		#{ options: #{ base: 7, rule: "powers", seed: 2 }, inputs: #{ plain_text: [3, 1, 4, 1, 5] } },
		#{ options: #{ base: 23, rule: "powers", seed: 3, spare: 2 }, inputs: #{ plain_text: [22, 0, 11] } },
		#{ options: #{ base: 10, rule: "recurrence", seed: 4 }, inputs: #{ plain_text: [9, 9, 9, 1] } },
		#{ options: #{ base: 27, rule: "recurrence", seed: 5 }, inputs: #{ plain_text: symbols(27, "FIBONACCI") } },
		#{
			options: #{ base: 10, seed: 6 },
			inputs: #{ plain_text: [0, 0, 0] },
			outputs: #{ opening: [3, 0], cipher_text: [7, 4, 1] },
		},
		#{ options: #{ base: 9, rule: "powers" }, inputs: #{ plain_text: [] }, error: "prime base" },
		#{ options: #{ base: 28 }, inputs: #{ plain_text: [] }, error: "2 to 27" },
	]
}
