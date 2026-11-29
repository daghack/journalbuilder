// undertide: the deck's secrets, woven so each card needs another's help.
// The texts are in lib/story; each small cipher is a hint read on its
// own card for a harder one on another:
//
//   king     morse_code, his ring of flames: the horn has seven faces.
//   angel    shift_cipher, read by her halo (two rings, a wheel): her
//            name opens the gate, then the gate opens itself.
//   (pyre)   semaphore, the dancers' arms: judge her song.
//   (watcher) letters drawn in the stars: word then letter.
//   (drowned) her name in the knots of the threads, a knot to A.
//
//   gate     autokey, primed with her name (the drowned card, by the
//            angel's hint): she lies under the gate.
//   herald   scytale, the horn a rod of seven faces (the king's hint):
//            he stopped her song with her own red scarf.
//   justice  book_cipher, the sword's numbers counted into the Singer's
//            song (the pyre's and the watcher's hints): she sang for
//            none but the moon.
//   bier     vigenere_cipher on the box's lid, keyed by the riddle's
//            answers, the last word of each truth: gate, scarf, moon.

import "lib/undertide_story" as story;

fn chain(o) {
	#{
		sources: #{ song: #{ type: "content", name: "song" } },
		locks: #{
			king: #{ type: "morse_code", options: #{ base: 27 } },
			angel: #{ type: "shift_cipher", options: #{ base: 26, shift: story::angel_shift() } },
			gate: #{ type: "autokey", options: #{ base: 26 } },
			herald: #{ type: "scytale", options: #{ base: 26, faces: story::herald_faces() } },
			justice: #{ type: "book_cipher", options: #{ base: 27, seed: 5 } },
			bier: #{ type: "vigenere_cipher", options: #{ plain_base: 26, key_base: 26, cipher_base: 26 } },
		},
		connect: [["song.value", "justice.book"]],
		fixed: #{
			"king.plain_text": symbols(27, story::king_text()),
			"angel.plain_text": symbols(26, story::letters(story::angel_text())),
			"gate.plain_text": symbols(26, story::gate_text()),
			"gate.key": symbols(26, story::victim()),
			"herald.plain_text": symbols(26, story::herald_text()),
			"justice.plain_text": symbols(27, story::justice_text()),
			"bier.plain_text": symbols(26, story::bier_text()),
			"bier.key": symbols(26, story::bier_key()),
		},
		illustrations: #{},
	}
}
