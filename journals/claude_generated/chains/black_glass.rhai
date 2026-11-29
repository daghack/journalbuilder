// black_glass: the book's three locked texts. The rest of its puzzles are
// drawn straight from lib/story (the snow letters, the Braille breath,
// the ledger's depths, the mirror writing); these three need a lock:
//
//   song   rail_fence, three rails: the singing ice's three voices, read
//          as the swimming light goes down and up through them (the
//          ledger's FOLLOW HER): she wears my name and my ring; look in
//          her glass.
//   fern   huffman_encode, its own code drawn as the frost fern on the
//          window, the cries chalked on the ice house door (falling cry,
//          falling branch): she held me under with the hook.
//   last   substitution_cipher, the twins' name cipher keyed by the
//          writer's own name (the snow's HER NAME, NOT MINE, from the
//          drowned girl): her confession, signed Ione.

import "lib/black_glass_story" as story;

fn chain(o) {
	#{
		locks: #{
			song: #{ type: "rail_fence", options: #{ base: 26, rails: 3, offset: 0 } },
			fern: #{ type: "huffman_encode", options: #{ input_base: 26, output_base: 2, smoothing: 0 } },
			last: #{ type: "substitution_cipher", options: #{ base_n: 26 } },
		},
		connect: [],
		fixed: #{
			"song.plain_text": symbols(26, story::song_text()),
			"fern.plain_text": symbols(26, story::fern_text()),
			"last.plain_text": symbols(26, letters(story::confession())),
			"last.ordering": symbols(26, story::key_alphabet(story::writer())),
		},
		illustrations: #{},
	}
}
