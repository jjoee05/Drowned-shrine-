--!strict
-- WHAT CUSTOMERS WANT (pure). Owner: writer.
-- Wants.list = { Want }, Wants.byId[id]
-- Want = { id, chapter (first chapter it may appear), text (short, for the notebook: "A gentle wand, for healing"),
--   aff = {care,power,precision,luck,nature,mischief}  each 0..1: what the wand should be strong in,
--   temper = -1..1 wished temper (nil = does not mind), minGrade? (0..100, fussy buyers), budgetMul (0.6..2.2),
--   lines = {3 ways of saying it aloud, no jargon}, thanks = {after a good sale} }
local Wants = {}
Wants.list = {
	{ id = "healing", chapter = 1, text = "Something gentle, for healing", aff = { care = 1, power = 0.1, precision = 0.5, luck = 0.2, nature = 0.5, mischief = 0 }, temper = -0.7, budgetMul = 1,
		lines = { "Something gentle. It'll be pointed at people who are already having a bad day.", "Kind. I want a kind one. Can a stick be kind?", "For taking the sting out of things. Bees, mostly. And relatives." }, thanks = { "Oh, that's warm. Like a mug. Thank you.", "It's humming. Is it meant to hum? I like it." } },
	{ id = "candles", chapter = 1, text = "Lights candles, nothing more", aff = { care = 0.3, power = 0.2, precision = 0.8, luck = 0.2, nature = 0.1, mischief = 0 }, temper = -0.3, budgetMul = 0.7,
		lines = { "It must light candles. It must not light curtains. I can't stress the second part enough.", "Small fires, in the right place. I've had the other kind.", "One candle at a time. I'm not made of candles." }, thanks = { "Neat as a pin. The curtains thank you.", "First try. I may weep." } },
	{ id = "finding", chapter = 1, text = "Finds what's been lost", aff = { care = 0.3, power = 0, precision = 0.7, luck = 0.9, nature = 0.3, mischief = 0 }, temper = -0.1, budgetMul = 0.9,
		lines = { "I lose things. Keys, hats, on one occasion a goat. Something that points.", "It should find what's lost. It needn't say where it's been.", "A finder. Mine, not other people's. I'm not nosy." }, thanks = { "It's tugging. Left. It wants to go left. Goodbye.", "Three years I've been without that thimble." } },
	{ id = "mending", chapter = 1, text = "Mends what's cracked", aff = { care = 0.8, power = 0, precision = 0.8, luck = 0, nature = 0.2, mischief = 0 }, temper = -0.4, budgetMul = 0.9,
		lines = { "For crockery. I have a husband and no whole plates.", "Something that puts things back the way they were. Small things.", "A mender. Cups, hinges, the occasional friendship." }, thanks = { "Not a mark on it. You'd never know he'd thrown it.", "Good as new. Better. It never matched before." } },
	{ id = "garden", chapter = 1, text = "Makes things grow", aff = { care = 0.6, power = 0, precision = 0, luck = 0.3, nature = 1, mischief = 0 }, temper = -0.3, budgetMul = 0.9,
		lines = { "For the beans. They've given up. I haven't.", "Something green in it. My marrows need encouragement.", "Growth. Reasonable growth. I've seen what happens otherwise." }, thanks = { "Is that a bud? On the wand? Never mind, I'll take it.", "The beans will hear about this." } },
	{ id = "scare", chapter = 1, text = "Frightens crows, rats, in-laws", aff = { care = 0, power = 0.7, precision = 0, luck = 0.2, nature = 0, mischief = 0.8 }, temper = 0.5, budgetMul = 0.8,
		lines = { "A bang. I don't need it to do anything, I need it to go bang.", "To see off crows. And one particular goose.", "Loud and harmless. Like my brother." }, thanks = { "HA. Did you see it jump? I jumped.", "That'll do nicely. The goose is on notice." } },
	{ id = "weather", chapter = 2, text = "Keeps the rain off", aff = { care = 0.3, power = 0.4, precision = 0.5, luck = 0, nature = 0.8, mischief = 0 }, temper = 0, budgetMul = 1.1,
		lines = { "Rain. I'm against it. Can you help.", "A dry spot, about my size, that follows me.", "For washing day. Just the one day. I'm not greedy." }, thanks = { "Dry as a biscuit. Look at that.", "It's raining on everyone else. Lovely." } },
	{ id = "steady", chapter = 2, text = "A steady hand for fine work", aff = { care = 0.5, power = 0, precision = 1, luck = 0, nature = 0, mischief = 0 }, temper = -0.5, budgetMul = 1.3, minGrade = 45,
		lines = { "Precise. I work small. Smaller than you're thinking.", "No wobble. I can supply my own wobble.", "For close work. If it sneezes, I'm ruined." }, thanks = { "Like threading a needle with a sunbeam.", "Not a tremor. You've earned that." } },
	{ id = "show", chapter = 2, text = "Looks impressive at a wedding", aff = { care = 0, power = 0.5, precision = 0, luck = 0.7, nature = 0, mischief = 0.6 }, temper = 0.4, budgetMul = 1.4,
		lines = { "Sparks. Coloured, if possible. My sister's getting married and I intend to be noticed.", "Something with a flourish. Substance optional.", "It needs to look expensive from across a room." }, thanks = { "Oh, it does a little swirl. They'll be sick with envy.", "Vulgar. Perfect." } },
	{ id = "douse", chapter = 2, text = "Puts fires out", aff = { care = 0.6, power = 0.5, precision = 0.6, luck = 0, nature = 0.4, mischief = 0 }, temper = -0.5, budgetMul = 1.1,
		lines = { "I've the wand that starts them. I'd like the other one.", "For chimneys, mostly. Mostly.", "Out. It should put things out. Quickly, and without comment." }, thanks = { "Hiss. Lovely sound, that.", "I'll sleep tonight. First time since the thatch." } },
	{ id = "locks", chapter = 2, text = "Opens what's stuck", aff = { care = 0, power = 0, precision = 0.8, luck = 0.5, nature = 0, mischief = 0.7 }, temper = 0.2, budgetMul = 1.5,
		lines = { "I've a door that won't. I'd like it to.", "Lids, latches, drawers. Stuck ones. My own.", "Something persuasive, for hinges." }, thanks = { "Click. Did you hear that? Click.", "Smooth as butter. Good day to you." } },
	{ id = "warding", chapter = 3, text = "Keeps a house safe", aff = { care = 0.9, power = 0.7, precision = 0.3, luck = 0, nature = 0.4, mischief = 0 }, temper = -0.2, budgetMul = 1.5, minGrade = 50,
		lines = { "Something to put over the door. There's been talk.", "A ward. I don't know what from. That's rather the point.", "To keep out what ought to be kept out. You'd know better than me what that is, these days." }, thanks = { "It feels like a shut door. Thank you.", "I can breathe out. I hadn't noticed I wasn't." } },
	{ id = "silence", chapter = 3, text = "Quietens a room", aff = { care = 0, power = 0.5, precision = 0.7, luck = 0, nature = 0, mischief = 0.4 }, temper = -0.2, budgetMul = 1.7,
		lines = { "I'd like a quiet one. A wand that makes quiet.", "For a room where too much is said.", "Hush. Just that. Can you make me hush?" }, thanks = { "Listen. Nothing. Beautiful.", "Yes. That will do very well." } },
	{ id = "kindle", chapter = 3, text = "Starts fires", aff = { care = 0, power = 1, precision = 0, luck = 0, nature = 0, mischief = 0.5 }, temper = 0.8, budgetMul = 1.6,
		lines = { "Fire. A good deal of it. Never mind what for.", "Something hot-tempered.", "It should burn. I'll manage the rest." }, thanks = { "Warm. Yes. It remembers.", "That's the one. Don't wrap it." } },
	{ id = "luck", chapter = 2, text = "Brings a little luck", aff = { care = 0.2, power = 0, precision = 0, luck = 1, nature = 0, mischief = 0.4 }, temper = 0.1, budgetMul = 1.2,
		lines = { "Luck. Not a lot. I'd settle for less bad.", "For cards. For legitimate cards.", "Something that tips things my way, just slightly, where nobody would mind." }, thanks = { "I found a penny on your step on the way in. It's started already.", "It twitched! Lucky twitch. I'm having that." } },
	{ id = "undo", chapter = 5, text = "Takes things apart", aff = { care = 0, power = 0.8, precision = 0.9, luck = 0, nature = 0, mischief = 0.3 }, temper = 0.3, budgetMul = 2.1, minGrade = 60,
		lines = { "I need something unmade. Carefully.", "To undo a thing that was done. You needn't know what.", "A wand for endings. Tidy ones." }, thanks = { "Precise. Good. He will be pleased.", "Exactly as described. You have a gift. Mind who you give it to." } },
	{ id = "unmaking", special = true, chapter = 6, text = "The last wand anybody will need", aff = { care = 0, power = 0.8, precision = 0.9, luck = 0, nature = 0, mischief = 0.3 }, temper = 0, budgetMul = 2.2,
		lines = { "I should like your best wand. I have brought everything else.", "One wand. The last one, I think. I shall try to deserve it." }, thanks = { "Thank you. You have been better company than I expected to need.", "It is beautifully made. I am so sorry." } },
}
Wants.byId = {} :: { [string]: any }
for _, w in Wants.list do Wants.byId[w.id] = w end
for id, l in require("../DayLines").WANT do for _, x in l do if Wants.byId[id] then table.insert(Wants.byId[id].lines, x) end end end -- more ways of saying it (day, 31 Dec)
-- the SHAPE some customers hope for: Wants.wishes[pattern id in Items.patterns] = { ways of saying it }. Said after the want line.
-- things, so a wish proves nothing. Each line holds the one detail that tells the shapes apart.   Wants.wish(rng, id) -> string ("" when there is none)
Wants.wishes = {
	twig = { "I don't want a clever one. I want one that still looks like it fell off something.", "Have you a plain twig? My first was a twig. I was happy with that one." },
	butter = { "My gran's had flat sides, like a butter-knife. She did butter toast with it.", "A butter-knife sort of a one, if you've got it. Then it won't roll off the table." },
	chair = { "My uncle's looked like the leg off a chair. It was the leg off a chair.", "I'd like it chair-leg thick. I've big hands and I drop things." },
	penny = { "My mother kept a penny wand in the button tin. I'd know one if I saw it.", "Do they still do them for a penny? Not the price. The kind." },
	twins = { "I saw one once with two shoots, side by side, like twins in a bed. I've thought about it since.", "One that forks. Two shoots off the one stem. I'm one of two myself." },
	left = { "I'm left-handed. You wouldn't think a stick would mind. They mind.", "Everything I pick up was made for my sister. Is there one that goes the other way round?" },
	fern = { "There was one in the window with its end curled over, like a fern before it's awake.", "Something with a crook to it. A ferny sort of crook. It looks as if it's listening." },
	acorn = { "I like something to count when I'm nervous. Have you one with acorns down it?", "My nan's had knuckles on it like acorns. You could find it in the dark." },
	point = { "I'll want to lay it across one finger. If it stays there, we'll talk.", "A balanced one. I can't be doing with a wand that leans." },
	barrow = { "There was a man with a barrow, when I was small. His wands had a bell in. You never saw it. You heard it.", "One that rings, very faintly, when you're being good. It'd be nice to be told." },
	cat = { "I'd like one that curls at the end when it's pleased. Like a cat's tail.", "Our cat died. I don't want another cat. But if you had one with a bit of a tail to it." },
	duel = { "I want to look like somebody you wouldn't start on. A duelling sort of wand. I shan't duel.", "My grandfather fought a duel with one. He lost, but everyone said how nice it looked." },
	song = { "They say there was one that sang while you held it. Like a bird that's got in.", "It's very quiet at home since. Have you one that hums a tune?" },
	thorn = { "A prickly one. All thorn. Then nobody will ask to borrow it.", "I grow roses. I'd like one that would understand." },
	mina = { "I don't know what you'd call it. Whoever made it had small hands and took her time.", "There was a wand here once that fitted as though I'd been measured. I've missed it for years." },
	cathedral = { "I'd like to look up at it. Is that silly? All points and arches, like a cathedral.", "One like a church, but that you can put in your pocket." },
	inside = { "I had one that was plain outside, and somebody had carved the inside. I only found out when it broke. I cried.", "I'd like there to be something in it that only I know about." },
	quill = { "I can sign my name, but only just. One with a feather, that helps?", "A wand like a pen. I want people to think I am writing something down." },
	rolling = { "My hands know a rolling pin. They have never known a wand. Could it be both?", "Fat in the middle and a handle each end. I shall want it back after baking." },
	crook = { "I keep geese. They keep me, more like. Is there one with a hook on the end?", "A crook. Something to catch hold of people with before they get away." },
	lamp = { "My father lit the lamps on the Lane. I would know his pole anywhere. Would you have one like it?", "A long one with a light in a little cage. I walk home late." },
	key = { "I lock everything, twice. I would like a wand that feels the same way.", "One like a key. I have lost the door, but I should like to keep the habit." },
	knot = { "I forget things. I tie knots for them. Could it come with knots already in?", "Something with cord round it, well tied. I have dropped three this year." },
	hinge = { "Could I have one that folds? I have very small pockets and a very long evening.", "A wand with a hinge. Like a door, but for people I do not want in." },
	candle = { "I'm not good with the dark. Is there one that keeps a bit of light in it, like the end of a candle?", "There was one with wax all down it. You could read by it. I learned to read by it." },
	spoon = { "My mother stirred the porridge with hers. I'd like one you could stir porridge with.", "One shaped like a spoon, please. I know. Everybody laughs until they're hungry." },
	whistle = { "I can't shout. I never could. Have you one that whistles?", "One with holes in. My boy will be up half the night playing it, and I shan't mind." },
	peg = { "Something you could knock into the ground with a mallet. I have been let down by pretty ones.", "Short and thick. We live in a tent, and last night it left." },
	broom = { "I'd want it to be useful. Could it sweep?", "One with the twigs still on the end, like a little broom. My nan chased geese with hers." },
	master = { "I'll have the one you'd keep. You looked at a shelf just then. That one.", "Not whichever's best. Whichever's most yours." },
} :: { [string]: { string } }
function Wants.wish(rng: any, id: string): string
	local l = Wants.wishes[id]
	return if l then require("./Util").pick(rng, l) else ""
end
return Wants
