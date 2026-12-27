// What Lives in the Walls solves: each page's hidden words come back read
// the way the page says, and the nine tails meet at the old well.

import "lib/in_the_walls_story" as story;
import "lib/tell_the_bees_story" as read;

// 1 and 6. every third word
assert(read::third_words(story::TOLD) == story::TOLD_TRULY, `she told them ${read::third_words(story::TOLD)}`);
assert(read::third_words(story::TELLING) == story::ANSWER, `they answer ${read::third_words(story::TELLING)}`);

// 3 and 4. each tail, laid off from its stone, ends at the old well
for stone in story::STONES {
	let walked = stone[1] + vec2(1.0, 0.0).rotated(story::SUN_UP + degrees(stone[2])) * (stone[3] * story::FURLONG);
	assert(walked.distance(story::OLD_WELL) < 3.0, `${stone[0]} points to ${walked}`);
}
