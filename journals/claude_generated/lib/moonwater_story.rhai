// Moonwater's story, as data both its chain (chains/moonwater) and its
// pages read, so a change here reaches the locks and the drawings alike:
// the thirteen moons of the Mere's year, the choir and when each went
// under, and the secrets. No drawing here: chain files import it too.
// import "lib/moonwater_story" as story;

// The year's thirteen moons, in order from the thaw: the title page's
// ring, the choir's dates, and the crystals' moons (moon k is point k of
// the Steiner system: the k-th of the ring, drawn k thirteenths through
// its month).
fn months() {
	["Thaw", "Heron", "Reed", "Eel", "Lantern", "Bell", "Drowned", "Mist", "Crow", "Bone", "Glass", "Ice", "Hollow"]
}

// The choir as they stood in the loft, highest voice first (the order
// the choir page draws them in): each #{ name, voice, month, night, hair,
// lost }, month an index into months(), hair how her silhouette wears it,
// lost what the lake keeps of hers. The narrator, the eighth, isn't here.
fn choir() {
	[
		#{ name: "ODILE", voice: "first soprano", month: 8, night: 9, hair: "loose", lost: "ring" },
		#{ name: "SABINE", voice: "soprano", month: 6, night: 13, hair: "bun", lost: "comb" },
		#{ name: "MAREN", voice: "mezzo", month: 1, night: 3, hair: "braid", lost: "mirror" },
		#{ name: "LIORA", voice: "mezzo", month: 5, night: 2, hair: "veil", lost: "locket" },
		#{ name: "VESNA", voice: "alto", month: 4, night: 7, hair: "crown", lost: "key" },
		#{ name: "CALLA", voice: "alto", month: 2, night: 11, hair: "short", lost: "shoe" },
		#{ name: "NERYS", voice: "contralto", month: 10, night: 1, hair: "long", lost: "lantern" },
	]
}

// The choir in the order they went under: by month, then night.
fn drowned_in_order() {
	let order = choir();
	order.sort(|a, b| (a.month * 40 + a.night) - (b.month * 40 + b.night));
	order
}

// The n-th to go under (from 1): her name.
fn drowned(n) { drowned_in_order()[n - 1].name }

// ---- the secrets: one lock each, woven through the others ----
//
// The bells' ropes, knotted as they rang (morse_code): where the veil goes.
fn bells_text() { "LAY HER VEIL ON THE BELL" }
// Read through the veil laid on the great bell's square (turning_grille):
// what keys the road. 36 letters, the square's 6 by 6.
fn veil_text() { "THEFIRSTOFUSTODROWNISTHEKEYTOTHEROAD" }
// What swims up the moon's road (vigenere_cipher), keyed by the first to
// go under: where to look next.
fn road_text() { "COUNT THE CRYSTALS BY THE THIRTEEN MOONS" }
// The crystals, three moons to a letter (steiner_triples): how the hymn
// hides its secret.
fn crystals_text() { "HER HYMN HAS TWO VOICES" }
// The hymn's notes, in two voices (baconian): what keys the lake.
fn hymn_text() { "THE THIRD DROWNED KEYS THE LAKE" }
// The lake's soundings (straddling_checkerboard), keyed by the third to go
// under: what the last page is read by.
fn lake_text() { "THE HYMN IS THE BOOK" }
// The last night's numbers, written on the jetty (book_cipher into the
// hymn's words): the book's last secret.
fn last_text() { "I SANG HER UP FROM THE DEEP AND I LET HER KISS THEM UNDER" }
