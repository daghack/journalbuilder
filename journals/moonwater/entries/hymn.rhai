// The hymn. The Swimming Song as she taught it, under a lyre strung
// across the moon's horns: five staves of it, five notes to a bar, and in
// its two voices, the hollow notes and the full, the hymn's secret, a bar
// to a letter (baconian: the hollow 0, the full 1, five to a letter, the
// silence first and then A). Below, its words, which the last page's
// numbers are counted into (book_cipher, the hymn's words its book).

import "lib/inks" as inks;
import "lib/chance" as chance;
import "lib/shapes" as shapes;
import "lib/leaves" as leaves;
import "lib/engraving" as engraving;
import "lib/moonwater" as mw;

const INK = mw::ink();
const TEAL = mw::teal();
seed(5101);

let puzzle = chain("moonwater");
let secrets = puzzle.run();
let marks = secrets.get("hymn.marks").value();

let leaf = mw::leaf("hymn", 51, #{ stains: 2 });
mw::heading(leaf, "THE SWIMMING SONG", vec2(600, 88), 54.0);

// The lyre, and either side of it what she said of the song.
let lyre = mw::moon_lyre(vec2(600, 270), 112.0, 7);
leaves::place(leaf, lyre.canvas, 10);
mw::jot(leaf, "As she taught it me on the jetty, her mouth at my ear, her hand on my throat to feel it right.", vec2(90, 160), 340, #{ size: 25.0, turn: -0.01 });
mw::jot(leaf, "She sings it in two voices, the hollow and the full, five notes to a bar and a bar to each of her letters; and her letters begin with the silence, then A.", vec2(770, 160), 350, #{ size: 25.0, turn: 0.008 });

// ---- the staves ----

let S = 15.0;
let X0 = 110.0;
let X1 = 1090.0;
let bars_per = [7, 6, 6, 6, 6];
let music = new_canvas();
let letter = 0;
let pitch = 4;
for (bars, row) in bars_per {
	let bottom = 470.0 + row * 140.0;
	let lines = new_path();
	for l in 0..5 { lines.append(new_line(vec2(X0, bottom - l * S), vec2(X1, bottom - l * S))); }
	music.add(lines, inks::detail(INK, 0.9));
	music.add(new_line(vec2(X0, bottom), vec2(X0, bottom - 4.0 * S)), inks::contour(INK, 1.6));
	music.add(new_line(vec2(X1, bottom), vec2(X1, bottom - 4.0 * S)), inks::contour(INK, 1.6));
	// Its clef: a crescent moon.
	music.add(inks::moon(art::moon(vec2(X0 + 30, bottom - 2.0 * S), 2.4 * S, 0.82), INK, 1.2));
	let start = X0 + 80.0;
	let bar_w = (X1 - start) / bars;
	for b in 0..bars {
		let x_bar = start + b * bar_w;
		for k in 0..5 {
			let m = marks[letter * 5 + k];
			let step = (chance::of(51, letter * 5 + k, 1) * 5.0).floor().to_int() - 2;
			pitch = max(-2, min(10, pitch + step));
			let x = x_bar + bar_w * (k + 0.75) / 5.6;
			let y = bottom - pitch * S / 2.0;
			music.add(mw::note_head(vec2(x, y), S, m == 1, pitch < 4));
			// Ledger lines for notes off the stave.
			let ledger = new_path();
			if pitch <= -2 { ledger.append(new_line(vec2(x - S, bottom + S), vec2(x + S, bottom + S))); }
			if pitch >= 10 { ledger.append(new_line(vec2(x - S, bottom - 5.0 * S), vec2(x + S, bottom - 5.0 * S))); }
			if !ledger.is_empty { music.add(ledger, inks::detail(INK, 1.0)); }
		}
		letter += 1;
		if b < bars - 1 || row == 4 {
			let xb = x_bar + bar_w;
			music.add(new_line(vec2(xb, bottom), vec2(xb, bottom - 4.0 * S)), inks::detail(INK, 1.2));
		}
	}
	if row == 4 {
		music.add(new_line(vec2(X1 - 6, bottom), vec2(X1 - 6, bottom - 4.0 * S)), inks::contour(INK, 3.0));
	}
}
leaves::place(leaf, music, 12);

// ---- its words ----

let words = content("hymn");
let verse = new_canvas();
let y = 1146.0;
for line in words.split("\n") {
	verse.add(leaves::centred(line, vec2(600, y), leaves::figures_hand(27.0, INK)));
	y += 38.0;
}
let vb = verse.bounds();
let cartouche = new_rectangle((vb.min + vb.max) / 2.0, vb.max.x - vb.min.x + 80, vb.max.y - vb.min.y + 50);
verse.add(cartouche, inks::detail(INK, 1.2));
verse.add(new_rectangle((vb.min + vb.max) / 2.0, vb.max.x - vb.min.x + 92, vb.max.y - vb.min.y + 62), inks::contour(INK, 1.6));
leaves::place(leaf, verse, 10);

mw::folio(leaf, 5);
journal_entry.add(mw::bind(leaf));
