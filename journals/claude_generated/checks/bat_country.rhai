// Bat Country solves: each page's hidden line comes back from what the page
// draws, read the way it says, and the marked letters make the name.

import "lib/bat_country_story" as story;

const ALPHABET = "ABCDEFGHIJKLMNOPQRSTUVWXYZ";
let truths = story::TRUTHS.map(|t| story::bare(t));

// 1. the bats
let read = "";
for five in story::roosts() {
	let n = 0;
	for open in five { n = n * 2 + if open { 1 } else { 0 }; }
	read += ALPHABET[n - 1];
}
assert(read == truths[0], `the bats say ${read}`);

// 2. what the water has that the shore hasn't
read = "";
for (line, n) in story::water() {
	let shore = story::SHORE[n];
	assert(line.len() == shore.len(), "the water's line is another length");
	for i in 0..line.len() { if line[i] != shore[i] { read += (line[i] + "").to_upper(); } }
}
assert(read == truths[1], `the water says ${read}`);

// 3. the letter each witness's night comes to
read = "";
for sworn in story::SWORN { read += story::bare(sworn[0])[sworn[1] - 1]; }
assert(read == truths[2], `the court hears ${read}`);

// 4. the one letter gone from each waking
read = "";
for waking in story::WAKINGS {
	let has = waking[0];
	let should = waking[1];
	assert(has.len() == should.len() - 1, `"${has}" is missing more than one`);
	let i = 0;
	while i < has.len() && has[i] == should[i] { i += 1; }
	assert(has.sub_string(i) == should.sub_string(i + 1), `"${has}" isn't "${should}" less a letter`);
	read += (should[i] + "").to_upper();
}
assert(read == truths[3], `what's missing is ${read}`);

// 5. the knocks, K being in with C
read = "";
for knock in story::knocks() { read += story::GRID[knock[0] - 1][knock[1] - 1]; }
let heard = truths[4];
heard.replace("K", "C");
assert(read == heard, `he knocks ${read}`);

// 6. the marked letters
read = "";
for (mark, n) in story::MARKED { read += truths[n][mark - 1]; }
assert(read == story::NAME, `his name is ${read}`);
