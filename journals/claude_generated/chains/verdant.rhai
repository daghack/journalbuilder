// verdant: the Verdant Litany's order for its seven lamps, rewritten by
// the Green's law (affine_law, base 7, a law picked by seed). The page
// shows the law's workings in the zealot's notes (evidence_notes, in
// verdant_voice, the colours called by what they stand for) and the
// order, coded, in the colours' own marks (symbol_rows); never the law.

fn options() {
	#{ seed: integer(11) }
}

fn chain(o) {
	#{
		sources: #{ colours: #{ type: "symbolset", name: "verdant_colours" } },
		locks: #{
			law: #{ type: "affine_law", options: #{ base: 7, seed: o.seed, kinds: ["maps", "stays", "swaps"] } },
		},
		connect: [],
		fixed: #{},
		illustrations: #{
			notes: #{
				type: "evidence_notes",
				options: #{ voice: "verdant_voice", refer: "association", width: 760.0, size: 64.0, note_size: 30.0, arrow: 16.0 },
				inputs: #{ evidence: "law.evidence", symbol_set: "colours.value" },
			},
			order: #{ type: "symbol_rows", options: #{ per_row: 7, size: 72.0, gap: 40.0 }, inputs: #{ symbols: "law.cipher_text", symbol_set: "colours.value" } },
		},
	}
}

fn example() {
	#{ "law.plain_text": symbols(7, "CEBAGFD") }
}
