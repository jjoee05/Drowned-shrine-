--!strict
-- LOADING / TITLE TIPS (pure). Owner: writer. Tips.list = {string}; Tips.pick(rng, chapter) -> string. Entries may be {chapter=n, text=...} (only from that chapter).
local Util = require("./Util")
local Tips = {}
Tips.list = {
	"The papers say what they look like. So do your eyes.",
	{ chapter = 3, text = "Some of them have practised. If a test comes out clean a moment too late, do it again." },
	"Everybody is odd. Only the Hushed fail a test, and one is enough.",
	"Read the result, not the customer. Smoky breath after a steep hill is a steep hill.",
	"Ask where they're from. Then read where they're from.",
	"A nervous answer is usually an honest one. Liars have practised.",
	"Offer people tea. Watch what they do about it.",
	"Watch their feet arrive. Then ask yourself if you heard them.",
	"The bottom of the Candle is the useful end. Read it before the bell, and look for that one thing all day.",
	"The almanac in your book knows when the coach runs. So should a coachman.",
	"If only you noticed it, only you know. Say it out loud.",
	"Refusing somebody costs a sulk. Sacking somebody costs a pie. Selling to the wrong one costs a door.",
	"Nobody can prove anything by a man's hat.",
	"What's it for? is free. Hardly anybody asks.",
	"Oak forgives a heavy hand. Birch keeps a diary.",
	"Bad wands sell too. Somebody has to buy the worst one.",
	"A given core purrs. A taken core pulls. Customers who pay triple for the second kind have reasons.",
	"At night, you can leave whenever you like. The lantern has never told anybody.",
	"A friend on the floor is worth more than a bag on your back.",
	"Dodge late. Early is only moving.",
	"A wand that explodes has told you something. It has told everybody something.",
	{ chapter = 2, text = "Count the lanterns on the seal. Then count them again as if you didn't like the answer." },
	{ chapter = 2, text = "Look at how a paper is signed, not just who by." },
	{ chapter = 2, text = "Every wand you sell goes somewhere. Some of them come back." },
	{ chapter = 2, text = "Jam opens more bridges than swords." },
	{ chapter = 2, text = "A whisper with a cough after it is a sore throat." },
	{ chapter = 2, text = "Clean new clothes are a new job, a wedding or a costume. Look at the hands." },
	{ chapter = 3, text = "The lens shows what's worn on top. Wipe your own breath off it first." },
	{ chapter = 3, text = "An empty line on a paper says more than a crossed-out one." },
	{ chapter = 3, text = "The cat is right about most of them, and wrong about anyone who smells of fish." },
	{ chapter = 4, text = "Shut the door before you trust a candle." },
	{ chapter = 4, text = "The records book has a good memory and one bad corner." },
	{ chapter = 4, text = "If they came for the vault and not the till, ask what was in the vault." },
	{ chapter = 5, text = "If the bell goes sour, check for dentists." },
	{ chapter = 5, text = "Good papers, warm hands, dull answers: let them buy a wand. Most people are most people." },
	{ chapter = 6, text = "They have learned to breathe. They haven't learned to be bored." },
	{ chapter = 6, text = "Whatever you were kind to is still out there, being told about you." },
} :: { any }
function Tips.pick(rng: any, chapter: number?): string
	local pool: { string } = {}
	for _, t: any in Tips.list do
		if type(t) == "string" then table.insert(pool, t) elseif t.chapter <= (chapter or 1) then table.insert(pool, t.text) end
	end
	return Util.pick(rng, pool)
end
return Tips
