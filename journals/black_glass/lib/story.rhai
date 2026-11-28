// Black Glass: what she wrote on each of the nine nights, what came into
// the book in the night in the other hand (backwards, in an ink like the
// lake), what the snow spelled, and the secrets the chain locks.
//
// The truth: Sela and Ione Vey were twins, mirror twins: Sela left-handed,
// her mark under her left eye, the one who sang; Ione right-handed, her
// mark under her right. A year ago, the night the Glass froze black, Ione
// held Sela under at the Breather with their father's ice hook, came home
// in her sister's name and married Sela's Aurel. The book is Ione's,
// signed Sela. In any glass, she has her sister's face.

// `text`'s letters, capitals, nothing else.
fn letters(text) {
	let out = "";
	for ch in text.to_upper().chars() { if ch >= 'A' && ch <= 'Z' { out += ch; } }
	out
}

// The twins' name ciphers: under A to Z, the writer's own name, then the
// letters left over, in order.
fn key_alphabet(name) {
	let out = "";
	for ch in (name + "ABCDEFGHIJKLMNOPQRSTUVWXYZ").chars() { if !out.contains(ch) { out += ch; } }
	out
}
fn writer() { "IONE" }
fn sister() { "SELA" }

// ---- the chain's plain texts ----

// rail_fence, three rails: the three voices the ice sang in (the singing).
fn song_text() { letters("She wears my name and my ring. Look in her glass.") }
// huffman_encode, its own code drawn as the frost fern on the window, the
// cries chalked on the ice house door.
fn fern_text() { letters("She held me under with the hook") }
// substitution_cipher keyed by key_alphabet(writer()): her last
// entry, written the old way.
fn confession() {
	"Sela. I held you under with Father's hook till the ice closed over you. Then I went home in your name and married him in the spring. I cannot sing. I cannot sleep. Every glass gives me your face. Forgive me. I am coming down to you. Ione."
}

// ---- the snow ----

fn velvet_snow() { "I AM THE ONE WHO SANG. ASK AUREL WHY SHE NEVER SINGS NOW." }
fn window_snow() { "SHE LIES" }
fn face_snow() { "FALL LOW RISE HIGH" }
fn last_snow() { "HER NAME. NOT MINE." }

// ---- her last breath, frozen in the ice: Braille ----

fn last_breath() { "IONE" }

// ---- the other hand ----

fn ghost(entry) {
	switch entry {
		"window" => "Read me in the glass.",
		"chart" => "Each of my snow letters has a heart, arms and hands.",
		"jetty" => "She threw her own brooch from the jetty.",
		"ledger" => "Go into each as deep as it lies.",
		"copybook" => "She knows only seven of my letters.",
		"face" => "My last breath is still in the ice.",
		"singing" => "In any glass she has my face.",
		"glass" => "This is my face.",
		"ice_house" => "The frost on the window knows what I cry.",
		"letter" => "He kissed my cheek, not hers.",
		"new_moon" => "Come down to me. I will hold you.",
		_ => ""
	}
}

// ---- her hand ----

fn night(entry) {
	switch entry {
		"chart" => "Night the first",
		"ledger" => "Night the second",
		"copybook" => "Night the third",
		"face" => "Night the fourth",
		"singing" => "Night the fifth",
		"glass" => "Night the sixth",
		"ice_house" => "Night the seventh",
		"letter" => "Night the eighth",
		"new_moon" => "Night the ninth",
		_ => ""
	}
}

fn text(entry) {
	switch entry {
		"window" => "Kept on the nights the Glass lay black, the first winter since she went through it. I set down only what I saw, so that someone will believe me. There are words in it I did not write. They come in the night, backwards, in an ink like the lake.",
		"chart" => "Full moon, and the Glass froze black at dusk, clear as a window. The moon's likeness lies in the ice, but not under the moon: out over the Breather, in D5, where the ice never thickens, where she went through. It did not move all night. I keep to Father's squares, so I can say where things are.",
		"ledger" => "I lay on the ice with the lantern and looked down. Everything the valley ever lost is in it, held still, as flies are in amber. I have written down all I could see, and how many inches down.",
		"copybook" => "It snowed at dusk, and I caught it on my black velvet, as Mother taught us. They were her snow letters, falling in order like a child writing. I drew each as it fell. I can read only the letters of our names; she never taught me the rest. Our old copybook leaf is pinned beside them, for whoever comes after.",
		"face" => "She has come up under the Breather. I lay over her with the lantern till my face froze. Her eyes are shut. Her left hand is up against the ice in her red mitten, as though it were a window. Her mark is on the wrong cheek: Ione's was on the right. It is the ice. It turns things round, like a glass. It must be that.",
		"singing" => "I skated out alone at midnight. The ice cried as it does in hard frost, but under the cries there was singing, three voices at once, high and middle and low, and a light swimming under my blades, down and up, as if it were the one singing. I wrote down the letters each voice sang. I have not sung since that night.",
		"glass" => "Aurel writes that I have changed. Tonight I sat at the glass he silvered for our wedding, with one candle, and drew exactly what it showed me, so he will see I am who I have always been: my mark, my mouth, my hair. My red mitten is in the drawer, the right one; we had one pair between us. This is my face.",
		"ice_house" => "The men cut last winter's ice a week after she went through, and it is stacked here still, under sawdust. Tonight it cried, though there is no thaw, falling cries and rising, from the block they cut beside the Breather. I chalked them on the door as they came, as Father chalked his tallies. There is something dark curled in that block. I will not look at it again.",
		"letter" => "A letter from Aurel, at the glassworks. I keep it here.",
		"new_moon" => "No moon tonight, and no ice-moon, and still I can see her. I have cut the Breather open with Father's saw. I am going down to her. What I cannot say I have written the old way, as we wrote at nine years old, so that only she can read it.",
		_ => ""
	}
}

// Where the ice-moon lay each night.
fn ice_moon(entry) { if entry == "new_moon" { "No moon. No ice-moon." } else { "The ice-moon at D5." } }

// ---- what the Glass keeps ----

// [no., square, thing, whose, inches down]. Each thing's letter at its
// depth, read down the ledger, says FOLLOW HER.
fn ledger() {
	[
		["1", "C3", "fur muff", "the miller's wife's", "6"],
		["2", "A7", "cameo brooch, I. V.", "Ione's", "5"],
		["3", "E4", "skate blade", "a man's", "7"],
		["4", "F6", "doll's hand", "the Arne child's", "3"],
		["5", "D6", "ice hook", "ours: Father's", "5"],
		["6", "C5", "pocket watch", "Aurel's, lost at the fair", "7"],
		["7", "E6", "thimble", "Mother's", "2"],
		["8", "G3", "kid glove", "a lady's, white", "8"],
		["9", "D4", "garnet earring", "?", "3"],
		["", "D5", "and Ione", "", ""],
	]
}

// ---- the copybook ----

fn copybook() {
	#{
		title: "OUR CODES",
		snow: "1. SELA'S SNOW LETTERS. 26 LETTERS AND A FULL STOP.",
		cipher: "2. OUR NAME CIPHERS. WRITE A TO Z. UNDER IT WRITE YOUR OWN NAME, THEN ALL THE LETTERS YOU HAVE NOT USED, IN ORDER. EVERY LETTER TURNS INTO THE ONE UNDER IT.",
		signed: ["Sela", "Ione"],
	}
}

// ---- Aurel's letter ----

fn letter() {
	#{
		from: "Varn, the third.",
		to: "My Sela,",
		body: "The furnaces here never go out, and still I am cold without you. I lie awake and remember our first winter: you skated out to me across the black ice in nothing but my coat, and sang, and the Glass sang back under us, and I kissed the little mark under your left eye until you laughed. Do you remember the notes you pricked for me in your grandmother's dots, so that I could read them with my fingers in the dark? Prick me one now. Lately your letters slant the other way. You laughed when I said you hold your pen in your right hand now, and said that grief changes hands. And you do not sing. Sing for me when I come home.",
		sign: "A.",
	}
}
