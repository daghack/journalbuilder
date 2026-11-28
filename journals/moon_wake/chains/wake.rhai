// wake: the secrets of the Wake of the Moon, a lock for each tongue (see
// lib/story for how they send the reader about).
//
//   posy    shift_cipher, by the Ringhead's hour.
//   strip   scytale, on the Weaver's spindle.
//   faces   baconian, the Chambered's eyes.
//   stripes morse_code, the Chambered's shell (to the Finder's pearls).
//   pearls  baconian, the Finder's pearls.
//   tags    book_cipher into the first page.
//   smoke   morse_code, from her wound.
//   wolves  morse_code, the wolves' breath.
//   stairs  vigenere_cipher, under the drowned bells.
//   heart   vigenere_cipher under her halo, hidden along the way through a
//           circular maze (maze).
//   last    vigenere_cipher, under her pieces.
//
// The Bell's ropes and the Weaver's web are laid out in lib/story.

import "lib/story" as story;
import "lib/wake" as wake;

fn chain(o) {
	#{
		locks: #{
			posy: #{ type: "shift_cipher", options: #{ base: 26, shift: story::hour_of("ringhead") } },
			strip: #{ type: "scytale", options: #{ base: 26, faces: story::spindle_sides() } },
			faces: #{ type: "baconian", options: #{ base: 26, kinds: 2 } },
			stripes: #{ type: "morse_code", options: #{ base: 27 } },
			pearls: #{ type: "baconian", options: #{ base: 26, kinds: 2 } },
			tags: #{ type: "book_cipher", options: #{ base: 26, mode: "letter", seed: 5 } },
			smoke: #{ type: "morse_code", options: #{ base: 27 } },
			wolves: #{ type: "morse_code", options: #{ base: 27 } },
			stairs: #{ type: "vigenere_cipher", options: #{ plain_base: 26, key_base: 26, cipher_base: 26 } },
			heart: #{ type: "vigenere_cipher", options: #{ plain_base: 26, key_base: 26, cipher_base: 26 } },
			maze: #{ type: "circular_maze_lock", options: #{ base: 26, rings: 5, seed: 8 } },
			last: #{ type: "vigenere_cipher", options: #{ plain_base: 26, key_base: 26, cipher_base: 26 } },
		},
		connect: [["heart.cipher_text", "maze.text"]],
		fixed: #{
			"posy.plain_text": symbols(26, wake::letters(story::posy())),
			"strip.plain_text": symbols(26, wake::letters(story::ribbon_words())),
			"faces.plain_text": symbols(26, wake::letters(story::faces_words())),
			"stripes.plain_text": symbols(27, story::stripes_word()),
			"pearls.plain_text": symbols(26, story::pearls_word()),
			"tags.plain_text": symbols(26, wake::letters(story::finder_words())),
			"tags.book": story::first_page(),
			"smoke.plain_text": symbols(27, story::smoke_words()),
			"wolves.plain_text": symbols(27, story::wolves_words()),
			"stairs.plain_text": symbols(26, wake::letters(story::eye_words())),
			"stairs.key": symbols(26, story::bells_drowned()),
			"heart.plain_text": symbols(26, wake::letters(story::veiled_words())),
			"heart.key": symbols(26, story::halo_key()),
			"last.plain_text": symbols(26, wake::letters(story::last_words())),
			"last.key": symbols(26, story::pieces()),
		},
		illustrations: #{},
	}
}

fn layout() {
	#{
		posy: [80, 60], strip: [80, 260], faces: [380, 60], pearls: [380, 260],
		tags: [680, 60], smoke: [680, 260], wolves: [980, 60], stairs: [980, 260],
		heart: [80, 460], maze: [380, 460], last: [680, 460], stripes: [980, 460],
	}
}
