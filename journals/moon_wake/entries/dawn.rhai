// Dawn: they are gone and the sea is only the sea. Her last words come up
// with the light, written on the water in the last of hers, row on row out
// to the horizon: Vigenere under her pieces put together (each mourner's
// piece laid into the first page's body, crown to feet: LOOKDOWN; the song
// says to put them together, and the words are on the water: look down).
// Ysolt's ledger of the wake lists who came, what each gave, and the shape
// of the piece each brought, with the hours left for her to fill from the
// clock. The sun comes up behind her and her shadow comes back, lying out
// over the water from her heels: long and black, and crowned in black
// glass, the Veiled's. It was not hers for a moment.

import "lib/shapes" as shapes;
import "lib/chance" as chance;
import "lib/story" as story;
import "lib/wake" as wake;

seed(1600);

const W = 1200.0;
const H = 1600.0;
const HORIZON = 900.0;
let YSOLT = vec2(150, 1502);
const K = 1.8;

let secrets = chain("wake").run();
let last = secrets.text("last.cipher_text");

// ---- the ledger: bare paper, so the dark keeps off it ----

let LEDGER = vec2(900, 330);
let LW = 470.0;
let LH = 420.0;
let ledger_at = |g| new_rectangle(LEDGER, LW + g * 2.0, LH + g * 2.0).rotate_around(LEDGER, 0.025);
let bare_at = |g| ledger_at.call(g);

// ---- the sky going grey, the sun coming up behind her ----

let sky = new_canvas();
wake::wash_bare(sky, wake::rect(-30, -30, W + 30, HORIZON + 16), new_path(), bare_at, wake::indigo(), #{ w: 42.0 });
wake::wash_bare(sky, wake::rect(-30, -30, W + 30, 420), new_path(), bare_at, wake::night(), #{ w: 42.0, gap: 24.0, lo: 0.4, hi: 0.7 });
wake::halo(sky, vec2(-60, HORIZON - 4), 60.0, 520.0, 6, wake::gold(), 0.16, #{ strength: 0.26 });
wake::halo(sky, vec2(-60, HORIZON - 4), 200.0, 760.0, 4, wake::teal(), 0.14, #{ strength: 0.16 });
let stars = new_path();
for k in 0..40 {
	let p = vec2(500 + 700 * chance::of(4, k, 1), 20 + 500 * chance::of(4, k, 2) * chance::of(4, k, 5));
	stars.append(new_circle(p, 1.0));
}
stars.erase_inside(bare_at.call(20.0), #{ fill_rule: "nonzero" });
sky.add(stars, wake::even(wake::cold(), "Ink Pen", 1.4, 0.5, 0.8));
sky.add(new_line(vec2(-20, HORIZON), vec2(W + 20, HORIZON + 1)), wake::tapered(wake::gold(), "Ink Pen", 1.2, 0.3, 0.8));

let water = new_canvas();
wake::wash(water, wake::rect(-30, HORIZON + 2, W + 30, H + 30), new_path(), wake::sea(), #{ w: 32.0 });
wake::wash(water, wake::rect(-30, 1470, W + 30, H + 30), new_path(), wake::night(), #{ w: 32.0, gap: 24.0, lo: 0.35, hi: 0.6 });
wake::halo(water, vec2(-60, HORIZON + 14), 60.0, 420.0, 4, wake::gold(), 0.1, #{ strength: 0.18 });

// ---- her shadow, back: from Ysolt's heels out over the water, crowned ----

let FEET = YSOLT + vec2(14, 8);
let L = 940.0;
let along = |f, w| FEET + vec2(f * L, w * 0.56 + f * 22.0);
let side_a = [];
let side_b = [];
for pair in [[0.0, 6.0], [0.2, 26.0], [0.45, 64.0], [0.58, 70.0], [0.64, 44.0], [0.7, 50.0], [0.78, 84.0], [0.83, 80.0], [0.86, 26.0], [0.89, 30.0], [0.92, 52.0], [0.955, 50.0]] {
	side_a.push(along.call(pair[0], -pair[1]));
	side_b.push(along.call(pair[0], pair[1]));
}
let shadow_shape = shapes::closed(shapes::curve(side_a, 4) + shapes::reversed(shapes::curve(side_b, 4)));
let crown_c = new_path();
let head = along.call(0.94, 0.0);
for j in 0..9 {
	let a = (j - 4) * 0.2;
	let d = vec2(a.cos(), a.sin() * 0.56);
	let n = vec2(-d.y, d.x);
	let len = 34.0 + 50.0 * (1.0 - (j - 4).abs() / 4.0);
	let base = head + d * 22.0;
	crown_c.append(shapes::closed([base + n * 5.0, base + d * len, base - n * 5.0]));
}
let shadow = new_path().append(shadow_shape).append(crown_c);

let ripples = new_path();
for k in 0..240 {
	let y = HORIZON + 6 + (H - HORIZON) * chance::of(6, k, 1);
	let depth = (y - HORIZON) / (H - HORIZON);
	let x = -20 + (W + 40) * chance::of(6, k, 2);
	let len = 8 + 50 * depth * chance::of(6, k, 3);
	ripples.append(new_line(vec2(x - len, y), vec2(x + len, y + 1)));
}
ripples.erase_inside(shadow, #{ fill_rule: "nonzero" });
water.add(ripples, wake::tapered(wake::glow(), "Ink Pen", 1.3, 0.2, 0.7));
let shade = new_canvas();
wake::velvet(shade, shadow, new_path(), "#010203", #{ w: 6.0 });
let shadow_edge = new_path().append(shadow);
shade.add(shadow_edge, wake::tapered("#0a1418", "Ink Pen", 0.6, 0.3, 0.7));

// ---- her last words on the water, row on row out to the horizon ----

let words_c = new_canvas();
let counts = [12, 13, 14, 15, 16, 17, 18, 19, 20, 20];
let n = 0;
for (count, i) in counts {
	let y = 944.0 + 40.0 * i + 1.8 * i * i;
	let size = 17.0 + 1.4 * i;
	let step = size * 1.22;
	let cx = 770.0 - 6.0 * i;
	let x0 = cx - step * (count - 1) / 2.0;
	let glint = new_path();
	glint.append(new_line(vec2(x0 - step * 0.6, y + size * 0.62), vec2(x0 + step * (count - 0.4), y + size * 0.62 + 1.0)));
	words_c.add(glint, wake::tapered(wake::teal(), "Ink Pen", 0.8, 0.2, 0.7));
	for j in 0..count {
		if n >= last.len() { break; }
		let at = vec2(x0 + step * j, y + size * 0.09 * (0.7 * j + 1.3 * i).sin());
		words_c.add(write_at(last.sub_string(n, 1), at, #{ style: wake::even(wake::song(), "Ink Pen", 0.9 + 0.04 * i, 0.85, 0.95), type: new_type_style(glyphset("plain"), size) }));
		n += 1;
	}
}

// ---- the ledger of the wake ----

let ledger = new_canvas();
ledger.add(ledger_at.call(0.0), wake::even(wake::card_ink(), "Ink Pen", 0.6, 0.7, 0.9));
ledger.add(ledger_at.call(-6.0), wake::even(wake::card_ink(), "Ink Pen", 0.3, 0.6, 0.8));
let at_l = |x, y| LEDGER + vec2(x - LW / 2.0, y - LH / 2.0).rotated(0.025);
ledger.add(write_at("The ledger of the wake", at_l.call(LW / 2.0, 34.0), wake::card_hand(22.0)));
let cols = [[70.0, "night"], [190.0, "who came"], [300.0, "hour"], [370.0, "gift"], [438.0, "piece"]];
for c in cols { ledger.add(write_at(c[1], at_l.call(c[0], 72.0), wake::card_hand(14.0))); }
let rules = new_path();
rules.append(new_line(at_l.call(20.0, 86.0), at_l.call(LW - 20.0, 86.0)));
let order = ["ringhead", "unwound", "chambered", "finder", "weaver", "bell", "witness", "veiled"];
let nights = #{ "The first night": "first", "The second night": "second", "The third night": "third" };
for (who, i) in order {
	let y = 116.0 + 38.0 * i;
	let m = [];
	for q in story::mourners() { if q[0] == who { m = q; } }
	ledger.add(write_at(nights[story::night(who)], at_l.call(70.0, y), wake::card_hand(14.0)));
	let name = story::name(who);
	name.replace("THE ", "");
	ledger.add(write_at(name, at_l.call(190.0, y), wake::card_hand(15.0)));
	rules.append(new_rectangle(at_l.call(300.0, y), 34.0, 24.0).rotate_around(at_l.call(300.0, y), 0.025));
	ledger.add(write_at(if m[2] == "" { "nothing" } else { m[2] }, at_l.call(370.0, y), wake::card_hand(14.0)));
	rules.append(shapes::closed(wake::shard_points(m[3], at_l.call(438.0, y), 26.0, 0.0)));
	rules.append(new_line(at_l.call(20.0, y + 19.0), at_l.call(LW - 20.0, y + 19.0)));
}
ledger.add(rules, wake::even(wake::card_ink(), "Ink Pen", 0.45, 0.6, 0.85));

// ---- Ysolt at the quay's end, the sun behind her ----

let quay = wake::quay(246.0, 1500.0);
let her = wake::ysolt(YSOLT, K);

// ---- her writing ----

let text_c = new_canvas();
text_c.add(wake::heading(story::night("dawn"), story::name("dawn"), vec2(80, 96)));
text_c.add(wake::notes(story::text("dawn"), story::song("dawn"), vec2(74, 248), 330, 24.0));
let folio = wake::folio(story::page_number("dawn"), vec2(1128, 68));

let page = new_page(#{ name: "dawn", size: vec2(W, H) });
let all = new_canvas();
all.add(sky).add(water).add(words_c).add(shade).add(ledger).add(quay).add(her).add(text_c).add(folio);
page.add(all);
journal_entry.add(page);
