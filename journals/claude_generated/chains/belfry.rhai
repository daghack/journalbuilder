// belfry: the ringers' book of Saint Vale's tower keeps three orders,
// each hidden its own way. The peal: bells named by row numbers of a
// method rung from rounds (change_ringing, six bells). The cloister: a
// word laid round thirteen monks to be read in the order they're
// counted out (counting_out). The ropes: an order of bells rehung by one
// rule night after night, how many nights not said (cycle_law, six bells).

fn options() {
	#{ seed: integer(5) }
}

fn chain(o) {
	#{
		sources: #{
			bells: #{ type: "symbolset", name: "belfry_bells" },
			letters: #{ type: "symbolset", name: "letters" },
		},
		locks: #{
			peal: #{ type: "change_ringing", options: #{ base: 6, seed: o.seed, most: 300 } },
			cloister: #{ type: "counting_out", options: #{ base: 27, seed: o.seed } },
			ropes: #{ type: "cycle_law", options: #{ base: 6, seed: o.seed, kinds: ["maps", "stays", "swaps"] } },
		},
		connect: [],
		fixed: #{},
		illustrations: #{
			table: #{
				type: "change_ringing",
				options: #{ rows: 6, size: 44.0, gap: 64.0, row_gap: 58.0, number_size: 24.0 },
				inputs: #{ method: "peal.method", symbol_set: "bells.value" },
			},
			monks: #{
				type: "counting_out",
				options: #{ size: 46.0, number_size: 24.0 },
				inputs: #{ ring: "cloister.ring", symbol_set: "letters.value" },
			},
			hanging: #{
				type: "cycle_ring",
				options: #{ size: 52.0, radius: 190.0 },
				inputs: #{ rearrangement: "ropes.rearrangement", symbol_set: "bells.value" },
			},
			nights: #{
				type: "evidence_notes",
				options: #{ table: false, width: 820.0, note_size: 28.0, seed: 2 },
				inputs: #{ evidence: "ropes.evidence", symbol_set: "bells.value" },
			},
			rung: #{
				type: "symbol_rows",
				options: #{ per_row: 6, size: 60.0, gap: 30.0 },
				inputs: #{ symbols: "ropes.cipher_text", symbol_set: "bells.value" },
			},
		},
	}
}

fn example() {
	#{
		"peal.plain_text": symbols(6, "FADE"),
		"cloister.plain_text": symbols(27, "NONE MAY RING"),
		"ropes.plain_text": symbols(6, "BEADED"),
	}
}
