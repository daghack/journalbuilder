// Whisper Light: a hand that's nearly English, after the Black Priests,
// tried out on the one phrase. Two families, each a step further from
// English the higher its number (scripts/whisper_light_studies.py):
// whisper_digits, the Thirteen's digits standing in for letters, and
// whisper_beams, the same bones cut square and hung from a beam.
//
// drafts is the four rows picked from the first round; takes is the round
// after, less legible: 1 to 3 digits, 4 to 6 beams. fonts is the library's
// four fonts that came of them, whisperlight_basic, whisperlight,
// whisperlight_angular and whisperlight_extreme, each in its text style;
// extreme is every sign of the last, in its five forms.

const WHISPER_PHRASE = "Whisper Light";
const WHISPER_INK = "#1d140d";
const WHISPER_SCALE = 160.0;

fn whisper_pen(brush, settings) {
	new_style(new_brush_style(global::WHISPER_INK, brush, settings), new_handwriting_style())
}

// A flat nib, a brush pressed in the middle of each stroke, a brush pressed
// at the end of each, and a blackletter blade.
const WHISPER_NIB = whisper_pen("Calligraphy", #{ brush_size: 3.6, min_pressure: 1.0, max_pressure: 1.0, pressure_profile: "constant" });
const WHISPER_BRUSH = whisper_pen("Ink Pen", #{ brush_size: 2.8, min_pressure: 0.15, max_pressure: 0.95, pressure_profile: "taper" });
const WHISPER_TAIL = whisper_pen("Ink Pen", #{ brush_size: 2.8, min_pressure: 0.05, max_pressure: 0.95, pressure_profile: "ramp" });
const WHISPER_BLADE = whisper_pen("Fraktur", #{ brush_size: 3.2, min_pressure: 1.0, max_pressure: 1.0, pressure_profile: "constant" });

// The phrase once a row, numbered: each row a glyphset and a pen.
fn whisper_sheet(name, rows) {
	let canvas = new_canvas();
	let label = #{ style: whisper_pen("Ink Pen", #{ brush_size: 1.2 }), type: new_type_style(glyphset("plain"), 30.0) };
	for (row, n) in rows {
		let y = n * 250.0;
		canvas.add(write_line(`${n + 1}`, vec2(0.0, y), label));
		canvas.add(write_line(global::WHISPER_PHRASE, vec2(120.0, y), #{ style: row[1], type: new_type_style(glyphset(row[0]), global::WHISPER_SCALE) }));
	}
	new_page(#{ name: name }).add(canvas)
}

journal_entry.add(whisper_sheet("drafts", [
	["whisper_digits_0", WHISPER_NIB],
	["whisper_digits_0", WHISPER_BRUSH],
	["whisper_digits_0", WHISPER_TAIL],
	["whisper_beams_0", WHISPER_BLADE],
]));
journal_entry.add(whisper_sheet("takes", [
	["whisper_digits_1", WHISPER_NIB],
	["whisper_digits_2", WHISPER_BRUSH],
	["whisper_digits_3", WHISPER_TAIL],
	["whisper_beams_1", WHISPER_BLADE],
	["whisper_beams_2", WHISPER_BLADE],
	["whisper_beams_3", WHISPER_BLADE],
]));

const WHISPER_RED = "#9b2318";
const WHISPER_TEXT = "There is a door behind the chapel that no one has opened in living memory. The priests hang their lamps on it, and by morning every lamp is out.";

fn whisper_label(canvas, text, x, y, size) {
	let style = new_style(new_brush_style(global::WHISPER_RED, "Ink Pen", #{ brush_size: 0.045 * size, min_pressure: 0.5, max_pressure: 0.8 }), new_handwriting_style());
	canvas.add(write_line(text, vec2(x, y), #{ style: style, type: new_type_style(glyphset("plain"), size) }));
}

// Every form of a character of whisperlight_extreme, from (x, y) by step.
fn whisper_forms(canvas, character, x, y, step, size) {
	let look = text_style("whisperlight_extreme", #{ size: size }).style;
	for (form, i) in glyphset("whisperlight_extreme").variants(character) {
		form.scale = size;
		form.position = vec2(x + step.x * i, y + step.y * i);
		canvas.add(form, look);
	}
}

// The four fonts, each in its text style: its name, the phrase, the alphabet
// and a paragraph. whisperlight_extreme's phrase is set a form at a time
// under whisperlight's, and its paragraph as text sets it.
let fonts = new_canvas();
let y = 0.0;
for (name, n) in ["whisperlight_basic", "whisperlight", "whisperlight_angular"] {
	whisper_label(fonts, `${n + 1}. ${name}`, 0.0, y, 34.0);
	for row in [["Whisper Light", 130.0, 150.0], ["ABCDEFGHIJKLMNOPQRSTUVWXYZ", 262.0, 50.0], ["abcdefghijklmnopqrstuvwxyz", 334.0, 50.0], ["0123456789  . , ; : ! ? & ( ) -", 406.0, 50.0]] {
		fonts.add(write_line(row[0], vec2(0.0, y + row[1]), text_style(name, #{ size: row[2] })));
	}
	fonts.add(write_block(WHISPER_TEXT, vec2(0.0, y + 480.0), 1300.0, text_style(name, #{ size: 46.0 })).canvas);
	y += 720.0;
}
whisper_label(fonts, "4. whisperlight_extreme", 0.0, y, 34.0);
for i in 0..5 {
	whisper_label(fonts, `${i + 1}`, 0.0, y + 262.0 + 130.0 * i, 30.0);
}
let x = 100.0;
for character in "Whisper Light".chars() {
	if character != ' ' {
		let sign = glyphset("whisperlight").glyph(character.to_string());
		sign.scale = 96.0;
		sign.position = vec2(x, y + 132.0);
		fonts.add(sign, text_style("whisperlight", #{ size: 96.0, color: "#a08058" }).style);
		whisper_forms(fonts, character.to_string(), x, y + 262.0, vec2(0.0, 130.0), 96.0);
	}
	x += if character == ' ' { 60.0 } else { 98.0 };
}
fonts.add(write_block(WHISPER_TEXT, vec2(0.0, y + 930.0), 1300.0, text_style("whisperlight_extreme", #{ size: 52.0 })).canvas);
journal_entry.add(new_page(#{ name: "fonts" }).add(fonts));

// Every sign of whisperlight_extreme: whisperlight's in brown, then its five
// forms, each further from the letter.
let extreme = new_canvas();
let signs = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789&?!.,;:'\"-()/*";
let down = 26;
for (sign_of, n) in signs.chars() {
	let character = sign_of.to_string();
	let at = vec2((n / down) * 510.0, (n % down) * 104.0);
	whisper_label(extreme, character, at.x - 46.0, at.y - 26.0, 20.0);
	let sign = glyphset("whisperlight").glyph(character);
	sign.scale = 70.0;
	sign.position = at;
	extreme.add(sign, text_style("whisperlight", #{ size: 70.0, color: "#a08058" }).style);
	whisper_forms(extreme, character, at.x + 78.0, at.y, vec2(76.0, 0.0), 70.0);
}
journal_entry.add(new_page(#{ name: "extreme" }).add(extreme));
