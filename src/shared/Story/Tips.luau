--!strict
-- LOADING / TITLE TIPS (pure). Owner: writer. Tips.list = {string}; Tips.pick(rng, chapter) -> string. Entries may be {chapter=n, text=...} (only from that chapter).
local Util = require("./Util")
local Tips = {}
Tips.list = {
	"What's it for? is free. Hardly anybody asks.",
	"Everybody likes something: a wood, a feather, a certain sort of weight. They'll tell you, if you put it in their hand.",
	"People come back. Remember what you sold them. They will.",
	"Hold a wand up to the lantern before you hand it over. They're going to.",
	"If somebody does something odd at the counter, do something back.",
	"Refusing somebody costs a sulk. Selling them the wrong thing costs a ceiling.",
	"Oak forgives a heavy hand. Birch keeps a diary.",
	"Bad wands sell too. Somebody has to buy the worst one.",
	"A given core purrs. A taken core pulls.",
	"At night, you can leave whenever you like. The lantern has never told anybody.",
	"A friend on the floor is worth more than a bag on your back.",
	"Dodge late. Early is only moving.",
	"Three in time, and the third one means it.",
	"Hold the spell until it flashes white. Then don't.",
	"Somebody behind a guard is waiting for you to be impatient. Be heavy instead.",
	"What a wand does in a fight was decided at your bench. The core knows.",
	"A ward raised just as the glint turns white sends the spell home.",
	"A wand that explodes has told you something. It has told everybody something.",
	"Walk round the puddles. There's a whole sky in there, and you've got good boots on.",
	"If all the lamps go out at once, it isn't the wind.",
	"Offer people a place in the light. They'll wait twice as long.",
	{ chapter = 2, text = "Every wand you sell goes somewhere. Some of them come back." },
	{ chapter = 2, text = "Jam opens more bridges than swords." },
	{ chapter = 2, text = "A lantern on the ground can be lit from thirty feet, with a good wand and a bad temper." },
	{ chapter = 3, text = "The cat is right about most people, and wrong about anyone who smells of fish." },
	{ chapter = 4, text = "If they came for the vault and not the till, ask what was in the vault." },
	{ chapter = 5, text = "A silver bell makes everybody look round. Don't ring it unless you've something to say." },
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
