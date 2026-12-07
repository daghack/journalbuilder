// almanac: Brother Hesketh's almanac for the abbey of Saint Oda keeps
// four things from the visitor, each hidden its own way. The feasts: a
// word as the weekdays of feast days in the abbey's long week of
// twenty-seven days, a day for each letter (calendar_reckoning). The
// cloth: a word woven into an altar cloth of four rows and seven threads
// along its wrapping diagonal (residue_loom). The ledger: a word in
// blessed and cursed signs, a bit apiece (two_classes, seven signs). The
// tithe: a word as powers of a number counting round seven (index_table),
// and a word under the rents, which grow the same each year
// (sequence_key).

fn options() {
	#{ seed: integer(3) }
}

fn chain(o) {
	#{
		sources: #{
			letters: #{ type: "symbolset", name: "letters" },
			signs: #{ type: "symbolset", name: "seven_signs" },
		},
		locks: #{
			feasts: #{ type: "calendar_reckoning", options: #{ base: 27, months: [30, 29, 31, 28, 33, 30], leap: 4, years: 4, seed: o.seed } },
			cloth: #{ type: "residue_loom", options: #{ base: 27, rows: 4, columns: 7, seed: o.seed } },
			ledger: #{ type: "two_classes", options: #{ base: 7, rule: "residues", seed: o.seed } },
			tithe: #{ type: "index_table", options: #{ base: 7, seed: o.seed } },
			rents: #{ type: "sequence_key", options: #{ base: 27, rule: "progression", seed: o.seed } },
		},
		connect: [],
		fixed: #{},
		illustrations: #{
			calendar: #{
				type: "calendar_leaf",
				options: #{ leap: 4, size: 24.0, number_size: 16.0, lengths: false },
				inputs: #{ months: "feasts.months", anchor: "feasts.anchor", anchor_day: "feasts.anchor_day", symbol_set: "letters.value" },
			},
			altar_cloth: #{
				type: "residue_loom",
				options: #{ rows: 4, columns: 7, number_size: 22.0, cell: 76.0 },
				inputs: #{ loom: "cloth.loom" },
			},
			labels: #{
				type: "evidence_notes",
				options: #{ table: false, width: 860.0, note_size: 28.0, seed: 1 },
				inputs: #{ evidence: "ledger.evidence", symbol_set: "signs.value" },
			},
			cover: #{
				type: "symbol_rows",
				options: #{ per_row: 10, group: 5, size: 46.0, gap: 18.0 },
				inputs: #{ symbols: "ledger.cover_text", symbol_set: "signs.value" },
			},
			powers: #{
				type: "power_table",
				options: #{ number_size: 22.0, cell: 64.0 },
				inputs: #{ powers: "tithe.powers" },
			},
		},
	}
}

fn example() {
	#{
		"feasts.plain_text": symbols(27, "ALL SOULS"),
		"cloth.plain_text": symbols(27, "UNDER THE NAVE"),
		"ledger.plain_text": symbols(27, "GOLD"),
		"tithe.plain_text": symbols(27, "ROOD"),
		"rents.plain_text": symbols(27, "THE CRYPT"),
	}
}
