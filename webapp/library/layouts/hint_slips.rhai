// hint_slips: graded hints as slips to cut out and hand over one at a
// time, the vaguest first: each slip ruled round with its cut line, its
// number at the top over a fold rule, its hint beneath (shrunk to fit).
// Slips fill the page columns across and rows down, as many pages as
// they need, a heading over the first page's.
//
// Flows: "hint_1", "hint_2", ... a slip each, in that order (up to 24);
// "title" over the first page if given.
// Roles: "title", "number" (each slip's "Hint 1"), "hint" (every
// hint's text), "cut" (the slips' border) and "fold" (the rule under the
// number).
// Options: the page's width and height, columns and rows of slips, the
// gap between them, and the word each number follows ("Hint").

fn options() {
	#{ width: 1400.0, height: 1080.0, columns: 2, rows: 3, gap: 36.0, word: "Hint" }
}

fn page_size(o) {
	#{ width: o.width, height: o.height }
}

// How many hints there are: hint_1 on, while given.
fn slip_count(info) {
	let n = 0;
	while info.flows.contains(`hint_${n + 1}`) && n < 24 { n += 1; }
	n
}

fn slip(k, word) {
	column([
		label(`${word} ${k}`, #{ role: "number", flex: #{ shrink: 0 }, paragraph: #{ align: "center" } }),
		rule(#{ role: "fold", flex: #{ height: 10, shrink: 0, margin: [4, 30, 14, 30] } }),
		flow(`hint_${k}`, #{ role: "hint", flex: #{ grow: 1 }, paragraph: #{ fit: true, align: "center", valign: "center" } }),
	], #{ flex: #{ grow: 1, basis: 0, border: "cut", padding: [18, 26] } })
}

fn page(n, info) {
	let o = info.options;
	let per = o.columns * o.rows;
	let count = slip_count(info);
	let first = n * per + 1;
	let rows = [];
	if n == 0 && info.flows.contains("title") {
		rows.push(flow("title", #{ flex: #{ shrink: 0, margin: [0, 0, 10, 0] }, paragraph: #{ align: "center" } }));
	}
	for r in 0..o.rows {
		let slips = [];
		for c in 0..o.columns {
			let k = first + r * o.columns + c;
			slips.push(if k <= count { slip(k, o.word) } else { spacer(#{ flex: #{ grow: 1, basis: 0 } }) });
		}
		if first + r * o.columns <= count {
			rows.push(row(slips, #{ flex: #{ grow: 1, basis: 0, gap: o.gap } }));
		}
	}
	column(rows, #{ flex: #{ padding: [70, 90], gap: o.gap } })
}

// Five hints in the library's plain hand, the cut line red.
fn example() {
	let red = text_style("plain_hand", #{ color: "#9b2318" });
	#{
		flows: #{
			title: "Hints, to be given one at a time",
			hint_1: "Lorem ipsum dolor sit amet.",
			hint_2: "Consectetur adipiscing elit, sed do eiusmod tempor.",
			hint_3: "Incididunt ut labore et dolore magna aliqua.",
			hint_4: "Ut enim ad minim veniam, quis nostrud exercitation ullamco laboris.",
			hint_5: "Nisi ut aliquip ex ea commodo consequat.",
		},
		roles: #{
			title: text_style("plain_hand", #{ size: 40.0 }),
			number: text_style("plain_hand", #{ size: 30.0, color: "#9b2318" }),
			hint: text_style("plain_hand", #{ size: 30.0 }),
			cut: #{ style: red.style },
			fold: #{ style: red.style },
		},
	}
}
