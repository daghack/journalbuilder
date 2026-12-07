// Clue text: an Evidence fact said in a voice, in the words of a symbol
// set's names or associations. A voice is a content file of lines
// `kind: template`, a kind being one of clue_kinds() (maps, stays,
// swaps, returns and cycle for rearrangements; product, identity, undoes
// and order for tables; class for labels; same, at, differ, not_at,
// before, next_to, right_after, either and either_at for a concordance's
// clues, at and not_at and either_at being of places, {y} and {z} then
// "third" and the like), and a template a sentence
// with {x}, {y}, {z} (a product's or a cycle's third sign), {times} and
// {class} (a class fact's class, in words) in it; `#` starts a comment. voice(content("voice_scholar")) reads one; phrase(fact, set)
// says a fact in it.
//
// The template and the words are chosen by sum, not by a random stream,
// so phrasing a clue doesn't move the entry's ink, and the same fact
// with the same seed always reads the same.

fn clue_kinds() {
	["maps", "stays", "swaps", "returns", "product", "identity", "undoes", "order", "cycle", "class",
	 "same", "at", "differ", "not_at", "before", "next_to", "right_after", "either", "either_at"]
}

// A voice's text as #{ maps: [...], stays: [...], ... }, a list of
// templates for each kind, empty for kinds it has no lines for.
fn voice(text) {
	let templates = #{};
	for kind in clue_kinds() { templates[kind] = []; }
	let number = 0;
	for line in text.split("\n") {
		number += 1;
		let l = line;
		l.trim();
		if l == "" || l.starts_with("#") { continue; }
		let colon = l.index_of(":");
		if colon < 0 {
			throw `voice line ${number}: '${l}' should be 'kind: template', a kind being one of ${clue_kinds()}`;
		}
		let kind = l.sub_string(0, colon);
		kind.trim();
		let template = l.sub_string(colon + 1);
		template.trim();
		if !(kind in clue_kinds()) {
			throw `voice line ${number}: '${kind}' isn't a kind; kinds are ${clue_kinds()}`;
		}
		templates[kind].push(template);
	}
	templates
}

// 2 as "two", up to twelve; larger numbers as digits.
fn number_word(n) {
	let words = ["zero", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven", "twelve"];
	if n >= 0 && n <= 12 { words[n] } else { `${n}` }
}

// What a clue calls symbol s: its name, or one of its associations.
fn clue_word(set, s, refer, pick) {
	let name = set.names[s];
	if refer == "association" {
		let associations = set.associations[s];
		if associations.len() > 0 {
			return associations[pick % associations.len()];
		}
	}
	if name == "" { `sign ${s}` } else { name }
}

// The fact said in the voice: "Where sun stood, gate now stands."
// Options: voice (a voice map; voice_scholar's if left out), refer
// ("name" or "association"), seed (0), classes (the words for class 0
// and class 1: ["cursed", "blessed"]).
fn phrase(fact, set, o) {
	let spoken = if "voice" in o { o.voice } else { voice(content("voice_scholar")) };
	let refer = if "refer" in o { o.refer } else { "name" };
	let seed = if "seed" in o { o.seed } else { 0 };
	if refer != "name" && refer != "association" {
		throw `phrase: refer is "name" or "association", got "${refer}"`;
	}
	let kind = fact.fact;
	let templates = spoken[kind];
	if templates == () || templates.len() == 0 {
		throw `phrase: the voice has no '${kind}' lines`;
	}
	let x = fact.symbols[0];
	let y = if fact.symbols.len() > 1 { fact.symbols[1] } else { 0 };
	let z = if fact.symbols.len() > 2 { fact.symbols[2] } else { 0 };
	let pick = seed + 7 * x + 13 * y + 17 * z + clue_kinds().index_of(kind);
	let said = templates[pick % templates.len()];
	said.replace("{x}", clue_word(set, x, refer, pick));
	if fact.symbols.len() > 1 {
		said.replace("{y}", clue_word(set, y, refer, pick + 1));
	}
	if fact.symbols.len() > 2 {
		said.replace("{z}", clue_word(set, z, refer, pick + 2));
	}
	if kind == "class" {
		let classes = if "classes" in o { o.classes } else { ["cursed", "blessed"] };
		said.replace("{class}", classes[fact.times]);
	} else if "times" in fact {
		said.replace("{times}", number_word(fact.times));
	}
	said.sub_string(0, 1).to_upper() + said.sub_string(1)
}
