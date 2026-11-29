// The Undertide: what the deck hides, in one place, so the cards and the
// chain agree. She painted it, the harbour's reader of cards, and hid in
// it who killed her; each card holds one part, and no part reads without
// another card's help (chains/undertide says which).

// Her name, on the drowned card's threads: a thread to a letter, its
// knots counted, A one knot.
fn victim() { "ISOLDE" }
fn quipu() {
	let counts = [];
	for ch in victim().chars() { counts.push(ch.to_int() - 64); }
	counts
}

// The small ciphers, each read where it is drawn, each a hint for a card
// elsewhere.
fn king_text() { "THE HORN HAS SEVEN FACES" }                          // the King: Morse in his ring of flames
fn angel_text() { "HER NAME OPENS THE GATE THEN THE GATE OPENS ITSELF" }  // the Angel: shifted, her halo the wheel
fn angel_shift() { 9 }
fn pyre_text() { "JUDGE HER SONG" }                                    // the Pyre: semaphore, the dancers' arms
fn watcher_text() { "WORD THEN LETTER" }                               // the Watcher: letters in the stars

// The three truths, each the last word of it a word of the box's key.
fn gate_text() { "SHELIESWITHSTONESINHERHAIRUNDERTHEGATE" }   // the Gate: autokey, primed with her name
fn herald_text() { "HESTOPPEDHERSONGWITHHEROWNREDSCARF" }     // the Herald: a scytale, the horn its rod
fn herald_faces() { 7 }
fn justice_text() { "SHE SANG FOR NONE BUT THE MOON" }        // Justice: a book cipher into the Singer's song

// The box's lid: her riddle, and under it who did it, keyed by the
// riddle's answers (where she lies, what killed her, whom she sang for).
fn riddle() { "WHERE I LIE - WHAT KILLED ME - WHOM I SANG FOR" }
fn bier_key() { "GATESCARFMOON" }
fn bier_text() { "THEKEEPEROFTHELIGHTKILLEDMEBRINGHIMTOTHEGATEWHENTHEMOONISBLACK" }

// A text's letters, its spaces dropped.
fn letters(text) {
	let s = text;
	s.replace(" ", "");
	s
}
