// apothecary: Master Ostrander's top shelf. The shelf: seven jars, each
// marked with a sign, in an order and a legend the page gives only as
// clues (concordance, base 7, the apprentice's voice). The recipe: the
// order to take the jars in, written in their signs and rewritten by the
// Master's rule (affine_law, base 7), a rule steered by the herbal's
// doctrine that nightshade abides (the lexicon of apothecary_jars), so
// the page shows only the rest of what the rule was seen to do.

fn options() {
	#{ seed: integer(7) }
}

fn chain(o) {
	#{
		sources: #{
			jars: #{ type: "symbolset", name: "apothecary_jars" },
			herbal: #{ type: "lexicon", name: "apothecary_jars" },
		},
		locks: #{
			shelf: #{ type: "concordance", options: #{ base: 7, seed: o.seed } },
			recipe: #{ type: "affine_law", options: #{ base: 7, seed: o.seed, steer: true } },
		},
		connect: [["herbal.value", "recipe.lexicon"]],
		fixed: #{},
		illustrations: #{
			clues: #{
				type: "concordance_clues",
				options: #{ voice: "apothecary_voice", width: 900.0, note_size: 24.0, size: 40.0, line_gap: 6.0, row_gap: 4.0 },
				inputs: #{ concordance: "shelf.concordance", symbol_set: "jars.value" },
			},
			seen: #{
				type: "evidence_notes",
				options: #{ voice: "apothecary_voice", width: 760.0, size: 60.0, note_size: 28.0, arrow: 16.0 },
				inputs: #{ evidence: "recipe.evidence", symbol_set: "jars.value" },
			},
			written: #{ type: "symbol_rows", options: #{ per_row: 8, size: 64.0, gap: 36.0 }, inputs: #{ symbols: "recipe.cipher_text", symbol_set: "jars.value" } },
		},
	}
}

fn example() {
	#{ "shelf.order": symbols(7, "EBGADCF"), "recipe.plain_text": symbols(7, "DAGBE") }
}
