// What Lives in the Walls: what the pages say, and what's hidden in them.
// The spiders and scorpions of a house have to be told when somebody in it
// dies. A woman in dry country can't say it, so she tells them he has gone
// to market; and what isn't told goes and finds out.
//
//   1  every third stone of the hearth is what she didn't tell them
//   2  the web read as it's spun: from the middle, from the red thread,
//      round and round
//   3, 4  each scorpion's tail, from its stone on the map: how far it leans
//      off the thread is how far off the sun, and a furlong for each joint;
//      all nine meet in one place, which she drew and didn't name
//   5  the red spiders on his coat, from across the room
//   6  every third word again
//
// import "lib/in_the_walls_story" as story;

// ---- one ----

export const RULE = "My gran's rule. What lives in the walls has to be told: who is born, who is wed, who is dead. The spiders have the top of a house and the scorpions the bottom. You take the door key and you knock on the hearth. The first two knocks are only manners. It's the third you mean. If they aren't told they go and find out for themselves.";
export const TOLD = "Listen, it's I. Nobody has told you about him setting off the minute that rope was sold. Would nothing here hold him? Well, it never yet did. He is not lost. I hold with markets. I have not heard a word. It may come. Go on, now.";
export const TOLD_TRULY = "I TOLD HIM THE ROPE WOULD HOLD IT DID NOT HOLD I HEARD IT GO";
export const AFTER = "Knocked at all nine stones after, the same. I don't think I was believed.";

// ---- two ----

export const COAT = "They have hung his coat with it, on its hook in the porch, where it's been since May and ~~I can't~~ I hadn't liked to move it. The page I tore out of here was in the pocket. Something with claws has had that to pieces, and something without has hung it up again, a letter to a gap, and not in my order.";
export const SPUN = "She starts from the middle, at the red thread, and goes round the way a clock goes, and round the outside of that, and round again. She does not miss a gap.";
export const WEB = "WE WENT TO MARKET. HE IS NOT THERE. WE ASKED THE HORSES. WE LOOKED IN EVERY BOOT. YOU HAVE TOLD US WRONG. WE WILL FIND HIM.";
export const SPOKES = 13;

// ---- three and four ----

export const SHINING = "Now the others. They come up on the stones before it's light, one to each, and shine as they do under a moon, and don't stir. A thread has been let down by every one, so I can't say I don't see. Straight up the thread is straight at the sun, when it comes. As far as the tail leans off that, so far off the sun I'm to walk; and a furlong for each joint of it, but not the sting.";
export const WONT_SAY = "What it means, I know. I have not got out the map.";

export const FURLONG = 100.0;
// Each stone: its name, where it is on the map, how far its scorpion's tail
// leans from upright (degrees, clockwise), and how many joints it has.
export const STONES = [
	["Widow", vec2(499.0, 916.0), 14, 13],
	["Parson", vec2(721.0, 630.0), 30, 12],
	["Old Bess", vec2(1117.0, 464.0), 50, 10],
	["Quarrel", vec2(368.0, 1376.0), -6, 14],
	["Kettle", vec2(926.0, 893.0), 22, 9],
	["Magpie", vec2(1513.0, 469.0), 72, 8],
	["Little Sister", vec2(1224.0, 780.0), 40, 7],
	["Candle", vec2(790.0, 1472.0), -14, 10],
	["Doorstep", vec2(1265.0, 1160.0), 8, 5],
];
// Where they all meet; and which way the sun comes up on the map.
export const OLD_WELL = vec2(1760.0, 1230.0);
export const SUN_UP = 0.0;
// What's written down the dry wash.
export const WASH_SAYS = "no water since May. none in the cistern. none in the new well. he said he knew where there was some";

// ---- five ----

export const KITCHEN = [
	"He was in the kitchen when I came down. I knew the set of the shoulders. I said, ~~where have you~~ you're late, and he said nothing, and then I saw he wasn't keeping still.",
	"They had made him. They had got his height right, and hung him by the stove with his weight off the bad foot, so I'd know who they were asking about. The face they had not tried.",
	"I GOT BACK AS FAR AS THE WALL. YOU HAVE TO BE AS FAR OFF AS THAT TO SEE WHAT THEY HAD PUT ON THE FRONT OF HIS COAT.",
];
export const ASKING = ["TELL", "US"];

// ---- six ----

export const TELLING = "I'm telling you what I did. I could not say it. Do forgive me this late knock. He is dead. Laughed at me, at my fuss, the whole way. Rope gave out and the light went.";
export const ANSWER = "YOU DID NOT DO THIS HE LAUGHED AT THE ROPE AND WENT";
export const FOUND = "They took me to him. They had got there long before. What is too heavy for one thread they will put a thousand to. They had bound him, over and over, and begun to bring him up. He was half way. It was holding.";
// What the thousand threads are.
export const THREADS = [
	"he whistled in through his teeth", "he'd not a hat that fitted", "he let them walk on his hands", "he was late for his own wedding",
	"he shook his boots out every day", "he put salt on apples", "he never shut the gate", "he sang to the kettle",
];
