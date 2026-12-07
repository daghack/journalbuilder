// calendar_reckoning: a message as the weekdays of dates in an odd
// calendar. The week has a day for each sign, in order; the year has
// months of the lengths given, every leap-th year's last month a day
// longer. The page gives the calendar, one date's weekday (the anchor)
// and a date for each sign of the message; a reader counts the days from
// the anchor to each date, counts round the week, and reads the weekday.
// It's a deduction lock: the weekday the calendar began on is never
// given, and the anchor fits one only.
//
// base is the week's days, the message's signs (3 to 27); months the
// months' lengths (each 1 to 99), or [] for 4 to 8 the seed picks, of 20
// to 36 days; leap the years between leap years (0 for none); years how
// many years the dates fall in; the seed picks the weekday it began on,
// the anchor and each date.
//
// months is the months' lengths, spaces between ("30 28 31"); anchor a
// date, day/month/year from 1 ("12/3/1"), and anchor_day its weekday;
// dates a date for each sign, spaces between.

fn options() {
	#{ base: integer(), months: array([]), leap: integer(0), years: integer(3), seed: integer(0) }
}

fn check(o) {
	if o.base < 3 || o.base > 27 {
		throw `a week of 3 to 27 days, got ${o.base}`;
	}
	for m in o.months {
		if type_of(m) != "i64" || m < 1 || m > 99 {
			throw `months should be lengths of 1 to 99 days, got ${m}`;
		}
	}
	if o.leap < 0 {
		throw `leap, the years between leap years, can't be negative, got ${o.leap}`;
	}
	if o.years < 1 || o.years > 99 {
		throw `years should be 1 to 99, got ${o.years}`;
	}
}

fn inputs(o) {
	#{ plain_text: symbol_type(o.base) }
}

fn outputs(o) {
	#{ months: "String", anchor: "String", anchor_day: symbol_type(o.base), dates: "String" }
}

// Words parted by spaces, read as numbers.
fn cal_numbers(text) {
	let out = [];
	for w in text.split(" ") {
		if w != "" { out.push(parse_int(w)); }
	}
	out
}

// The months' lengths in a year (from 1), the last a day longer in a leap year.
fn cal_year(months, leap, year) {
	let out = months;
	if leap > 0 && year % leap == 0 { out[out.len() - 1] += 1; }
	out
}

// Days from the first day of year 1 to a date [day, month, year].
fn cal_days(months, leap, date) {
	let days = 0;
	for y in 1..date[2] {
		for m in cal_year(months, leap, y) { days += m; }
	}
	let lengths = cal_year(months, leap, date[2]);
	for m in 0..(date[1] - 1) { days += lengths[m]; }
	days + date[0] - 1
}

// A date read from "day/month/year", checked against the calendar.
fn cal_date(word, months, leap) {
	let parts = word.split("/");
	if parts.len() != 3 { throw `'${word}' should be day/month/year`; }
	let d = [parse_int(parts[0]), parse_int(parts[1]), parse_int(parts[2])];
	if d[2] < 1 { throw `'${word}': years count from 1`; }
	if d[1] < 1 || d[1] > months.len() { throw `'${word}': the calendar has ${months.len()} months`; }
	let length = cal_year(months, leap, d[2])[d[1] - 1];
	if d[0] < 1 || d[0] > length { throw `'${word}': month ${d[1]} of year ${d[2]} has ${length} days`; }
	d
}

fn cal_written(d) {
	`${d[0]}/${d[1]}/${d[2]}`
}

fn lock(o, i) {
	let n = o.base;
	let rng = new_random(o.seed);
	let months = o.months;
	if months.len() == 0 {
		let lengths = [];
		for l in 20..=36 { lengths.push(l); }
		let count = [4, 5, 6, 7, 8];
		for m in 0..rng.pick(count) { months.push(rng.pick(lengths)); }
	}
	let week = [];
	for w in 0..n { week.push(w); }
	let begun = rng.pick(week);
	// Every date of the years, by weekday.
	let by_day = [];
	for w in 0..n { by_day.push([]); }
	let every = [];
	for y in 1..=o.years {
		for (length, m) in cal_year(months, o.leap, y) {
			for d in 1..=length {
				let date = [d, m + 1, y];
				every.push(date);
				by_day[(begun + cal_days(months, o.leap, date)) % n].push(date);
			}
		}
	}
	let anchor = rng.pick(every);
	let dates = "";
	for x in i.plain_text {
		if by_day[x].len() == 0 { throw `no date in ${o.years} years falls on weekday ${x}; allow more years`; }
		if dates != "" { dates += " "; }
		dates += cal_written(rng.pick(by_day[x]));
	}
	let written = "";
	for m in months {
		if written != "" { written += " "; }
		written += `${m}`;
	}
	#{
		months: written,
		anchor: cal_written(anchor),
		anchor_day: [(begun + cal_days(months, o.leap, anchor)) % n],
		dates: dates,
	}
}

// The weekdays the calendar could have begun on, given the anchor: one.
fn candidates(o, out) {
	let months = cal_numbers(out.months);
	let a = cal_days(months, o.leap, cal_date(out.anchor, months, o.leap));
	let found = [];
	for s in 0..o.base {
		if (s + a) % o.base == out.anchor_day[0] { found.push(s); }
	}
	found
}

// Each date's days from the anchor (negative before it) and weekday.
fn cal_reckoned(o, out) {
	let n = o.base;
	let months = cal_numbers(out.months);
	let a = cal_days(months, o.leap, cal_date(out.anchor, months, o.leap));
	let found = [];
	for w in out.dates.split(" ") {
		if w == "" { continue; }
		let apart = cal_days(months, o.leap, cal_date(w, months, o.leap)) - a;
		found.push(#{ date: w, apart: apart, day: modular::reduce(out.anchor_day[0] + apart, n) });
	}
	found
}

fn unlock(o, out) {
	let plain = [];
	for r in cal_reckoned(o, out) { plain.push(r.day); }
	#{ plain_text: plain }
}

fn solution(o, i, out) {
	let n = o.base;
	let months = cal_numbers(out.months);
	let reckoned = cal_reckoned(o, out);
	let year = 0;
	for m in months { year += m; }
	let counted = "";
	let plain = [];
	let largest = 0;
	for r in reckoned {
		if counted != "" { counted += "; "; }
		let way = if r.apart < 0 { `${-r.apart} days before` } else { `${r.apart} days after` };
		counted += `${r.date} is ${way}, day ${r.day}`;
		plain.push(r.day);
		largest = largest.max(r.apart.abs() + n);
	}
	let decoded = if n == 27 { `"${symbol_text(27, plain)}"` } else { `${plain}` };
	let leaping = if o.leap > 0 { `, every ${o.leap}th year's last month a day longer` } else { "" };
	#{
		steps: [
			#{ rule: "the calendar", text: `A year of ${year} days in ${months.len()} months (${out.months})${leaping}; a week of ${n} days, numbered from 0.` },
			#{ rule: "the anchor", text: `${out.anchor} fell on day ${out.anchor_day[0]} of the week.` },
			#{ rule: "count the days", text: `Count from the anchor to each date (before it, back), and count round the week: ${counted}.` },
			#{ rule: "read the weekdays", text: `The weekdays: ${decoded}.` },
		],
		hints: [
			"Each date stands for the day of the week it fell on.",
			"One date's weekday is given; every other follows from it.",
			"Count the days between, month by month and year by year.",
			`Only the count round the week of ${n} days matters.`,
			`A whole year moves the weekday on by ${year % n}.`,
		],
		effort: #{
			candidates: n,
			facts: 1,
			largest_number: largest,
			tables: 1,
			dates: reckoned.len(),
		},
	}
}

fn examples() {
	[
		#{ options: #{ base: 27, seed: 1 }, inputs: #{ plain_text: symbols(27, "MIDWINTER") } },
		#{ options: #{ base: 7, months: [31, 28, 31, 30], leap: 4, years: 8, seed: 2 }, inputs: #{ plain_text: [6, 0, 3, 3] } },
		#{ options: #{ base: 9, months: [40, 40, 41], seed: 3 }, inputs: #{ plain_text: [8, 7, 6, 5, 4, 3, 2, 1, 0] } },
		#{ options: #{ base: 5, years: 1, seed: 4 }, inputs: #{ plain_text: [4, 4, 4] } },
		#{ options: #{ base: 2 }, inputs: #{ plain_text: [] }, error: "3 to 27 days" },
		#{ options: #{ base: 7, months: [30, 0] }, inputs: #{ plain_text: [] }, error: "1 to 99 days" },
		#{ options: #{ base: 7, years: 0 }, inputs: #{ plain_text: [] }, error: "1 to 99" },
	]
}
