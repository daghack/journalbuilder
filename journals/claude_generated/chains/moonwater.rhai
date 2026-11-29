// moonwater: the hymnal's seven secrets, woven so that no page tells
// without another. Each lock's text is in lib/story; what it says sends
// the reader to the next, and the keys are things other pages hold:
//
//   bells     morse_code: the ropes' knots say to lay the veil on the bell.
//   veil      turning_grille: the veil (its holes) on the bells page's
//             square says the first to go under keys the road.
//   road      vigenere_cipher, keyed by her name (the choir page, sorted
//             by the title page's year): count the crystals by the moons.
//   crystals  steiner_triples, a crystal's three moons a letter, read by
//             the title page's ring: the hymn has two voices.
//   hymn      baconian, open and filled notes the two voices: the third
//             to go under (the choir page again) keys the lake.
//   lake      straddling_checkerboard, keyed by her name: the hymn is the
//             book.
//   last      book_cipher into the hymn's words (the hymn page again).
//
// Book order is title, choir, road, veil, hymn, bells, lake, crystals,
// last_night, so the reader goes title, bells, veil, bells, choir, road,
// crystals, title, hymn, choir, lake, hymn, last night.

import "lib/moonwater_story" as story;

fn chain(o) {
	#{
		sources: #{ verse: #{ type: "content", name: "hymn" } },
		locks: #{
			bells: #{ type: "morse_code", options: #{ base: 27 } },
			veil: #{ type: "turning_grille", options: #{ base: 26, size: 6, seed: 12 } },
			road: #{ type: "vigenere_cipher", options: #{ plain_base: 27, key_base: 27, cipher_base: 27 } },
			crystals: #{ type: "steiner_triples", options: #{ base: 27, points: 3, seed: 7 } },
			hymn: #{ type: "baconian", options: #{ base: 27, kinds: 2 } },
			lake: #{ type: "straddling_checkerboard", options: #{ base: 27, first_blank: 2, second_blank: 6 } },
			last: #{ type: "book_cipher", options: #{ base: 27, seed: 9 } },
		},
		connect: [["verse.value", "last.book"]],
		fixed: #{
			"bells.plain_text": symbols(27, story::bells_text()),
			"veil.plain_text": symbols(26, story::veil_text()),
			"road.plain_text": symbols(27, story::road_text()),
			"road.key": symbols(27, story::drowned(1)),
			"crystals.plain_text": symbols(27, story::crystals_text()),
			"hymn.plain_text": symbols(27, story::hymn_text()),
			"lake.plain_text": symbols(27, story::lake_text()),
			"lake.key": symbols(27, story::drowned(3)),
			"last.plain_text": symbols(27, story::last_text()),
		},
		illustrations: #{},
	}
}

fn layout() {
	#{
		bells: [80, 60], veil: [80, 260], road: [380, 60], crystals: [380, 260],
		hymn: [680, 60], lake: [680, 260], verse: [980, 60], last: [980, 260],
	}
}
