--!nonstrict
-- WHAT KIND OF DAY IT IS. Pure. Owner: day. Called by server/Game (planDay, dawn), server/Customers (match), client/DayFog. Test: tools/tests/day_kinds
-- Until 31 Dec there were three, in the same order for ever, and day eleven was day four with dearer wands. A day needs an idea of its own, told at dawn so that the morning has a question in it:
--   rush       many people, not fussy                     collector  one who pays for how rare a wand is
--   fog        it swallows every word: nobody can be heard. What they want is only in their eyes (server/Customers keen), and they pay for being understood
--   wedding    the last two are a pair, and want two wands that have something in common, a wood, a shape, a heart: see what they are, and do not sell the second one (which: Shared/DayFit.alike, when the shop opens)
--   alarm      something is loose in the town, and everybody wants the same thing against it. Dear
local Kinds = {}
Kinds.START = 6 -- the first five days are the old ones: there is enough that is new in them
Kinds.LIST = { "fog", "rush", "wedding", "snow", "collector", "alarm", "rush", "plain" } -- snow (31 Dec): it lies in the Lane, there are heaps before the door to be cleared, and whoever comes through that is glad of a warm shop and pays for it
function Kinds.of(day: number): string
	if day < 3 then return "plain" end
	if day < Kinds.START then return ({ "rush", "collector", "plain" })[(day - 3) % 3 + 1] end
	return Kinds.LIST[(day - Kinds.START) % #Kinds.LIST + 1]
end
Kinds.WORD = { rush = "Rush!", fog = "Fog", wedding = "Wedding", alarm = "Alarm!", snow = "Snow", opening = "Grand opening" } -- beside the sky (client/Hud)
Kinds.ALARM = {
	{ want = "scare", pip = "RATS! Down every drain in Crookwick! Everybody wants something that frightens them. Everybody!", line = { "Rats. In the boots. I was IN the boots.", "They've had the cheese and they're looking at the cat.", "One of them's wearing my hat.", "Rats! Big ones! One held the door for me!", "I put my hand in the flour. Something shook it.", "They sing. At night. In PARTS.", "I don't mind one. One's company. This is a parish council.", "My gran hit one with a pan. It took the pan." } },
	{ want = "douse", from = 2, pip = "Chimney fire on Tallow Street! It's out, but nobody's sleeping till they've something that puts fires out!", line = { "I can smell smoke. Can you smell smoke? I can smell smoke.", "It went up like a goose. I don't know why a goose.", "Something wet. I don't care how it's done.", "I've been carrying this bucket since six.", "My eyebrows were on that roof. In a manner of speaking.", "It's out. They SAY it's out. It's looking at me.", "I've slept in my boots. I'm sleeping in them again tonight.", "We've one bucket and it's got a hole in. You can see my difficulty." } },
	{ want = "weather", from = 2, pip = "The river's up! Fish Steps is just Fish now. They'll all want something against the rain!", line = { "My stairs have fish on them. On purpose, it feels like.", "I came by boat. I live on a hill.", "Rain. I'd like it to stop, or to apologise.", "My hat floated off. It looked happy.", "There's a duck in my kitchen and it won't pay rent.", "I had a cellar. I've got a pond.", "I've wrung out the cat. She's not speaking to me.", "It's coming in at the bottom and in at the top. It meets on the stairs." } },
}
Kinds.PIP = {
	snow = "SNOW! In Crookwick! Mrs Finney has gone out to look at it in her slippers! There's a heap out there as high as me!",
	fog = "FOG! Thick as porridge! It eats everything you say, you won't hear a WORD from them! Watch their eyes!",
	opening = "GRAND OPENING! The biggest shop in the Lane! I've told EVERYBODY! They're back past the baker's already!",
	wedding = "There's a wedding! The pair of them want two wands that MATCH! Look what we've got two of, and don't sell the second one!",
}
Kinds.MUFFLED = { "Mmf. Mm-mmf mmf.", "Mmmf? Mmf mmf. MMF.", "Mf mmf mmmf, mf mmf.", "Mmmf. (It goes into the fog, and does not come out.)", "Mm. Mmmf mmf, mm?" }
-- whatever else they say in a fog: one hears how it is meant, never what it is (front, 2 Jan: they mumbled what they wanted, and then thanked us in the clearest English)
Kinds.GLAD = { "MMF! Mmf mmf!", "Mmmf. (That was a thank you. It had a smile in it.)", "Mmf! (Somewhere in there, somebody is delighted.)", "Mm! Mmmf! MMF!" }
Kinds.CROSS = { "Mmf. (That one was not a compliment.)", "Mm-mmf. (One can hear the frown.)", "Mmf mmf mmf." }
function Kinds.heard(c: any, text: string, mood: string?, r: number): string
	if not c.muffled or string.find(text, "^[Mm][Mm]*[Ff]") or string.find(text, "^Mm%W") then return text end
	local l = if mood == "jolly" or mood == "warm" then Kinds.GLAD elseif mood == "sad" or mood == "angry" or mood == "worried" or mood == "dry" then Kinds.CROSS else Kinds.MUFFLED
	return l[1 + math.floor(r * #l * 0.999)]
end
Kinds.HELLO = { "Mmf!", "Mmmf mmf.", "Mm? MM!" }
Kinds.PAIR = {
	{ hello = "We're getting married at eight! I'm first, because I was first there as well.", want = "Anything nice, please. And then my other half wants one with the very same {thing}." },
	{ hello = "I'm the other one.", want = "The same {thing}, please: {what}. I don't mind about the rest. I'm very easy. Ask anybody." },
	yes = "That's it. That's the very same. We match! Oh, we MATCH!", no = "It's lovely, but it isn't the same. I promised.", share = "Nothing left? Then we'll share the one. We're going to be sharing everything else.", none = "Not one? Then it'll have to be the rings. We'd thought of rings.", alone = "My other half found nothing. Anything nice will do, then.", without = "Well. We'll match in other ways. It's a long marriage.",
}
Kinds.SNOW_PAY, Kinds.OPENING_PAY = 1.25, 1.3
Kinds.OPENING = { -- the day the whole town comes to look
	"I remember when this was a stool. I sat on it. You charged me nothing for that.", "It's got a gallery! What's it FOR? No, don't tell me. I love it.", "My gran says there was a shop like this once. She's outside. She won't stop crying. She's very happy.",
	"I've brought my cousin, and my cousin's brought hers. We're only looking. We're not. We've got money.", "You'll want to know: the last one still works. I've told everyone. That's why there's a queue.", "I walked past three times. I thought, that can't be the ones with the cart.",
	"Is it true there's a dragon upstairs? The bones of one? Can I say I've seen it?", "I haven't been down this end since the lamps went out. It looks well. It looks ever so well.", "Fifteen years I've been buying gloves instead. I don't even like gloves.",
	"They're putting flags up as far as the bridge. The troll's got one. He's holding it.",
}
Kinds.FOG_PAY, Kinds.ALARM_PAY, Kinds.PAIR_PAY = 1.3, 1.35, 0.5 -- purse, purse, and what the pair adds when they match (of his price)
-- cases are changed in place. api = { byId = Wants.byId, stage, day, give = DayMix.give }
function Kinds.apply(kind: string, cases: { any }, rng, api): any
	local plain = {}
	for _, c in cases do if c.special == nil and not c.collect then table.insert(plain, c) end end
	if kind == "fog" then
		for _, c in plain do
			c.muffled, c.budget = true, math.floor((c.budget or 10) * Kinds.FOG_PAY + 0.5)
			c.greeting, c.wantLine, c.questions = Kinds.HELLO[1 + math.floor(rng() * #Kinds.HELLO * 0.999)], Kinds.MUFFLED[1 + math.floor(rng() * #Kinds.MUFFLED * 0.999)], {}
			c.deed = nil -- nobody tells a story into a fog
		end
	elseif kind == "opening" then -- they come to see it, and to say what became of the last one
		for i, c in plain do
			c.budget = math.floor((c.budget or 10) * Kinds.OPENING_PAY + 0.5)
			c.greeting = Kinds.OPENING[(i - 1) % #Kinds.OPENING + 1]
		end
	elseif kind == "snow" then
		for _, c in plain do c.budget = math.floor((c.budget or 10) * Kinds.SNOW_PAY + 0.5) end
		return { pip = Kinds.PIP.snow, want = "snow" }
	elseif kind == "alarm" then
		local can = {}
		for _, a in Kinds.ALARM do if (a.from or 1) <= api.stage and api.byId[a.want] then table.insert(can, a) end end
		local a = can[(api.day // #Kinds.LIST) % #can + 1]
		for i, c in plain do
			api.give(rng, c, api.byId[a.want])
			c.alarm = true -- in a hurry like that any GOOD wand helps: Kinds.match
			c.wantLine, c.questions, c.budget = a.line[(i - 1) % #a.line + 1], {}, math.floor((c.budget or 10) * Kinds.ALARM_PAY + 0.5)
		end
		return { pip = a.pip, want = a.want }
	elseif kind == "wedding" and #plain >= 3 then
		local a, b = plain[#plain - 1], plain[#plain]
		for i, c in { a, b } do
			c.pair, c.quick, c.questions, c.wish, c.likes, c.deed, c.collect = i, nil, {}, nil, nil, nil, nil
			c.greeting, c.wantLine = Kinds.PAIR[i].hello, Kinds.PAIR[i].want
			table.remove(cases, table.find(cases, c) :: number)
			table.insert(cases, c)
		end
		a.want = { id = "bride", text = "Something nice, for a wedding", aff = {}, budgetMul = 1.2, lines = { a.wantLine }, thanks = { "Oh, that's the one. Now remember what it's like. Please remember." } } -- easy to please: the question of the day is the second one
		b.want = { id = "pair", text = "One to match", aff = {}, budgetMul = 1.2, lines = { b.wantLine }, thanks = { Kinds.PAIR.yes } }
	end
	return { pip = Kinds.PIP[kind] }
end
-- the second of a pair looks at one thing only: by = "wood" | "pattern" | "core" | "rune", what = the first one's. And when something is loose in the town, how well a wand is made counts as much as what it is for
function Kinds.match(c: any, wand: any, by: string?, what: string?, m: number?): number?
	if c.pair == 2 then return if by and what and wand[by] == what then 0.95 else 0.2 end
	if c.alarm and m then return math.max(m, math.min(0.9, 0.42 + 0.006 * (wand.grade or 0))) end
	return nil
end
return Kinds
