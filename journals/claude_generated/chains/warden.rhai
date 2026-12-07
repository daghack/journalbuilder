// warden: the Reliquary of Saint Orm's vault, opened by pressing its six
// seals in order. The warden's book keeps the order twice over. Its
// first half is written as pairs of seals, each standing for the seal the
// two make together by the Concord, a table of how the seals combine that
// the book shows with cells lost (operation_table, base 6, a triangle's
// turnings and flips). Its second half is turnings of the great seal, the
// six round its rim, read at the pointer (seal_turnings, base 6).

fn options() {
	#{ seed: integer(3) }
}

fn chain(o) {
	#{
		sources: #{ seals: #{ type: "symbolset", name: "warden_seals" } },
		locks: #{
			concord: #{ type: "operation_table", options: #{ base: 6, group: "dihedral", seed: o.seed } },
			great_seal: #{ type: "seal_turnings", options: #{ base: 6, seed: o.seed, shortest: 3, longest: 7 } },
		},
		connect: [],
		fixed: #{},
		illustrations: #{
			table: #{
				type: "operation_table",
				options: #{ size: 52.0, cell: 84.0, blanks: "smudged", seed: o.seed },
				inputs: #{ table: "concord.table", symbol_set: "seals.value" },
			},
			pairs: #{
				type: "symbol_rows",
				options: #{ per_row: 8, group: 2, size: 60.0, gap: 10.0, group_gap: 56.0 },
				inputs: #{ symbols: "concord.pairs", symbol_set: "seals.value" },
			},
			rim: #{
				type: "seal_turnings",
				options: #{ size: 80.0, radius: 200.0, mark: 64.0, mark_gap: 12.0, per_row: 2, gap: 110.0, row_gap: 60.0 },
				inputs: #{ turnings: "great_seal.turnings", symbol_set: "seals.value" },
			},
		},
	}
}

fn example() {
	#{ "concord.plain_text": symbols(6, "BEAD"), "great_seal.plain_text": symbols(6, "FACE") }
}
