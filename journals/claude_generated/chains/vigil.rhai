// vigil: what was left in the chapel after the night vigil at Saint
// Lucan's, each keeping a word. The seal: a spirit's name traced as a
// sigil over the Sun's square, most of its numbers scraped away
// (magic_square, order six). The sheet: a winding sheet knotted by a
// weaver's rule, its last rows knotted against the rule (weavers_rule).
// The candles: the candles as each vigil left them, lit or dark, nine to
// a vigil, a letter to each (vigil_candles).

fn options() {
	#{ seed: integer(4) }
}

fn chain(o) {
	#{
		sources: #{},
		locks: #{
			seal: #{ type: "magic_square", options: #{ base: 27, order: 6, seed: o.seed } },
			sheet: #{ type: "weavers_rule", options: #{ base: 27, width: 11, seed: o.seed } },
			candles: #{ type: "vigil_candles", options: #{ base: 27 } },
		},
		connect: [],
		fixed: #{},
		illustrations: #{
			sigil: #{
				type: "kamea_sigil",
				options: #{ number_size: 24.0, cell: 96.0 },
				inputs: #{ square: "seal.square", trace: "seal.trace" },
			},
			shroud: #{
				type: "knot_rows",
				options: #{ gap: 52.0, row_gap: 52.0, number_size: 22.0 },
				inputs: #{ rows: "sheet.weave" },
			},
		},
	}
}

fn example() {
	#{
		"seal.plain_text": symbols(27, "SORATH"),
		"sheet.plain_text": symbols(27, "SHE SLEEPS"),
		"candles.plain_text": symbols(27, "WAKE"),
	}
}
