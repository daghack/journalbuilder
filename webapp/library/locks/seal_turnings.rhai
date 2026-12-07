// seal_turnings: a message read off a seal of signs set round its rim, as
// it would be turned and flipped. The seal starts with sign 0 at the top
// and the rest clockwise after it; each word of the page says how to
// handle it, letter by letter, r to turn it a place clockwise, f to flip
// it over about the line through its top, and the sign left at the top
// is the message's next. Each word starts from the seal as it was made.
//
// The reader is told what the seal obeys: two flips undo each other (f²),
// base turns bring it round (r^base), and a flip, a turn and a flip is a
// turn back (frf = r⁻¹). With them any word comes down to some turns, or
// some turns and a flip, and long words are short work.
//
// base is how many signs round the seal (3 to 13); shortest and longest
// how many letters a word has; the seed picks each word.
//
// turnings is the words, a space between them.

fn options() {
	#{ base: integer(), seed: integer(0), shortest: integer(4), longest: integer(8) }
}

fn check(o) {
	if o.base < 3 || o.base > 13 {
		throw `a seal has 3 to 13 signs, got ${o.base}`;
	}
	if o.shortest < 1 || o.longest < o.shortest || o.longest > 40 {
		throw `words are shortest to longest letters, 1 to 40, got ${o.shortest} to ${o.longest}`;
	}
}

fn inputs(o) {
	#{ plain_text: symbol_type(o.base) }
}

fn outputs(o) {
	#{ turnings: "String" }
}

// The seal after the word: the sign at each place, the top first.
fn seal_after(word, k) {
	let at = [];
	for p in 0..k { at.push(p); }
	for letter in word.chars() {
		let next = [];
		for p in 0..k {
			let from = if letter == 'r' { (p + k - 1) % k } else { (k - p) % k };
			next.push(at[from]);
		}
		at = next;
	}
	at
}

fn lock(o, i) {
	let k = o.base;
	let rng = new_random(o.seed);
	let words = [];
	for m in i.plain_text {
		let found = ();
		for attempt in 0..5000 {
			let length = o.shortest + (rng.next() * (o.longest - o.shortest + 1)).to_int().min(o.longest - o.shortest);
			let word = "";
			for l in 0..length {
				word += if rng.next() < 0.65 { "r" } else { "f" };
			}
			if seal_after(word, k)[0] == m { found = word; break; }
		}
		if found == () {
			throw `no word of ${o.shortest} to ${o.longest} letters brings sign ${m} to the top; allow longer words`;
		}
		words.push(found);
	}
	let said = "";
	for w in words {
		if said != "" { said += " "; }
		said += w;
	}
	#{ turnings: said }
}

fn seal_words(text) {
	let words = [];
	for w in text.split(" ") {
		if w != "" { words.push(w); }
	}
	words
}

fn unlock(o, out) {
	let plain = [];
	for w in seal_words(out.turnings) {
		for letter in w.chars() {
			if letter != 'r' && letter != 'f' {
				throw `'${w}' should be r's and f's`;
			}
		}
		plain.push(seal_after(w, o.base)[0]);
	}
	#{ plain_text: plain }
}

// The word cut short: "r" i times, then an "f" if it needs one.
fn seal_short(word, k) {
	let after = seal_after(word, k);
	for s in 0..2 {
		for i in 0..k {
			let short = "";
			for t in 0..i { short += "r"; }
			if s == 1 { short += "f"; }
			if seal_after(short, k) == after { return short; }
		}
	}
	word
}

fn solution(o, i, out) {
	let k = o.base;
	let words = seal_words(out.turnings);
	let cut = "";
	let read = "";
	let longest = 0;
	for w in words {
		let short = seal_short(w, k);
		let top = seal_after(w, k)[0];
		if cut != "" { cut += "; "; read += ", "; }
		cut += `${w} is ${if short == "" { "nothing" } else { short }}`;
		read += `${top}`;
		longest = longest.max(w.len());
	}
	#{
		steps: [
			#{ rule: "number the places", text: `Number the seal's places 0 at the top to ${k - 1}, clockwise: sign p starts at place p.` },
			#{ rule: "the letters", text: `A turn, r, moves every sign a place clockwise, so the top then holds the sign from place ${k - 1}; a flip, f, sends the sign at place p to place ${k} - p, keeping the top's.` },
			#{ rule: "cut the words short", text: `With f·f = 1, r^${k} = 1 and f·r·f = r⁻¹ (so r·f = f·r⁻¹), each word comes to turns, or turns then a flip: ${cut}.` },
			#{ rule: "read the top", text: `After i turns the top holds sign ${k} - i (0 for none), and a flip after keeps it: the message is ${read}.` },
		],
		hints: [
			"Each word is a way to handle the seal; what matters is the sign left at the top.",
			"Every word starts from the seal as it was made, sign 0 at the top.",
			"Two flips cancel, and a turn between two flips runs backwards.",
			`Bring each word to some turns and at most one flip; ${k} turns are none.`,
			`The first word leaves sign ${seal_after(words[0], k)[0]} at the top.`,
		],
		effort: #{ candidates: 2 * k, facts: words.len(), largest_number: longest, tables: 0 },
	}
}

fn examples() {
	[
		#{ options: #{ base: 7, seed: 1 }, inputs: #{ plain_text: [3, 0, 6, 2] } },
		#{ options: #{ base: 13, seed: 4, shortest: 9, longest: 14 }, inputs: #{ plain_text: symbols(13, "MAGIC") } },
		#{ options: #{ base: 4 }, inputs: #{ plain_text: [3] }, outputs: #{ turnings: "ffrrrrr" } },
		#{ options: #{ base: 2 }, inputs: #{ plain_text: [] }, error: "3 to 13 signs" },
		#{ options: #{ base: 5, shortest: 6, longest: 3 }, inputs: #{ plain_text: [] }, error: "shortest to longest" },
	]
}
