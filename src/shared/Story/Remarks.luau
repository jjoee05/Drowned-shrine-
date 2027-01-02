--!strict
-- WHAT ANY CUSTOMER MAY SAY ABOUT WHAT IS IN FRONT OF THEM (pure). Owner: cast.
-- About the wand they have just tried, the hour, the size of the shop, the light and the weather underfoot. A regular's own words (Story/Regulars) come first; these fill the gaps.
-- Remarks.wand(rng, wand, m, used) -> line about THIS wand: its wood, core, rune, how well it was made, who made it. m = how well it suits them (0..1)
-- Remarks.place(rng, o) -> line about the place, or nil     o = { stage, late 0..1 (how much of the day has gone), outdoors, lamp (they carry one), wet, used, fought }
-- Remarks.waiting(rng, o) -> said by somebody further back in the queue
-- used = a table the caller keeps: nothing is said twice until everything has been said once.
local Util = require("./Util")
local DayLines = require("../DayLines") -- day's bag for the queue: both lots are said
local Remarks = {}
Remarks.wood = {
	twig = { "It's off a hedge. I know the hedge.", "It's got a leaf on. I'll leave the leaf on." },
	ash = { "Straight as a ruled line, that.", "There's nothing clever about ash. That's what I like about it." },
	oak = { "There's some weight behind that. That's been a proper tree.", "It feels as though it's made up its mind." },
	birch = { "It's so pale. It'll show up nicely, if I drop it on the way home.", "Smooth as paper. I keep wanting to write a list on it." },
	willow = { "It gives, a bit. It's like shaking hands with somebody nice.", "It bent TOWARDS me. Did you see?" },
	yew = { "It's watching me. Is it? It's only the grain. It's only the grain.", "Churchyard wood. I'll keep it out of the bedroom." },
	heartwood = { "It moved. It did. It had a little stretch.", "It's WARM. Like something that's just got up." },
	stormpine = { "The hair's up on my arms. Is that it, or is it me?", "It smells of rain that hasn't come yet." },
	emberwood = { "You can feel the fire that didn't win.", "It's all black, and then you tilt it and there's a red line running down it like a road." },
	ghostwood = { "I can see my thumb through it. Nearly. No. Nearly.", "It weighs nothing. I keep checking I've got it." },
} :: { [string]: { string } }
Remarks.core = {
	none = { "It's a stick, isn't it. It's a very nice stick.", "It didn't do much. But it didn't do it politely." },
	feather = { "It turned its head. A wand can't turn its head. It turned its head.", "Something in there blinked, slowly, like an owl on a post.", "I heard somebody shut a gate, three streets off. I don't think I'm meant to hear that.", "It's awake. It's more awake than I am." },
	whisker = { "It TWITCHED! It's still twitching!", "It wants to go left. It wants to go left very badly.", "It sneezed. Bless it.", "It's ticklish! Look! It's TICKLISH!" },
	whisker_given = { "It's in a good mood, this one. It's in a better mood than I am.", "It chuckled. Up my sleeve. It chuckled up my sleeve.", "It purred. Do they purr? This one purrs.", "It pulled my sleeve. It wanted me to look at the moon." },
	unicorn_given = { "I've not got a headache any more. I've had that headache since I was nine.", "Oh. Everything's gone gentle.", "I feel as if I'd slept. I've not slept since Tuesday.", "My knee's stopped. I'd got used to that knee.", "It's like a hand on your forehead, when you were small." },
	unicorn_taken = { "It pulls. Like a dog that's seen something.", "It's strong. It isn't happy. It's strong, though.", "It did as it was told. It did it very quickly.", "It's cold at one end. Only at one end." },
	serpent = { "My hand's wet. Why's my hand wet?", "It whispered. A number. I think it's how deep the puddle is.", "It smells of low tide and old bells.", "Everything went slow, just for a moment. Like being under the bath." },
	phoenix = { "Look at it! Look at everybody's faces! It's lit us all up!", "I could read by that. I could get a TAN by that." },
	dragon_cinder = { "It's furious! I'm not cross with it. I think we'd get along.", "I've singed my cuff. I don't mind at all. Look at it GO." },
	dragon_tempest = { "That was thunder! That was only small, but that was THUNDER!", "All the puddles jumped. Did you see? All at once." },
	dragon_pale = { "It's gone very quiet. In a good way. Like snow.", "I shut my eyes, and it knew where everything was." },
	dragon_cinder_given = { "It's as hot as a hearth, and it won't burn me. It's decided not to.", "It knows how strong it is. I've never met anybody who did that properly." },
	dragon_tempest_given = { "It crackled, and I thought of three things I'd lost, and where they were.", "I feel LUCKY. I feel like buying a ticket to something." },
	dragon_pale_given = { "It took my hand. Not the other way about.", "I don't think I'll drop anything again, ever." },
} :: { [string]: { string } }
Remarks.rune = {
	mending = { "There's a mark on it like two people leaning on each other." }, spark = { "That mark bit me. Only a nip." }, needle = { "It points. It goes on pointing after you've stopped." },
	clover = { "Is that a clover? I'll touch it twice, to be safe." }, leaf = { "It smells of rain on a garden. There's no garden." }, grin = { "It's smiling. That mark. That's a smile, isn't it?" },
	moon = { "It's calmed right down. So have I. I might sit on something." }, crown = { "Ooh, get YOU, with a crown on." },
} :: { [string]: { string } }
-- by how well it was made (grade 0..100)
Remarks.made = {
	{ upto = 18, "Did you make this in the dark? No, I'm asking. It's quite dark.", "It's got a wobble. I've got a wobble. We'll be fine." },
	{ upto = 38, "You can see the knife marks. I like that. You can see somebody was there.", "It isn't fancy, but it's all there." },
	{ upto = 58, "That's proper work, that is. You can't feel where the pieces meet.", "I turned it over to find the bad side. There isn't one." },
	{ upto = 78, "Somebody took their time over this. You don't get that. You don't GET that any more.", "I'll have to buy a better coat to carry it in." },
	{ upto = 101, "I didn't know that people could still do this.", "I'll leave it to my daughter. I haven't got a daughter. I'll have to get one." },
} :: { any }
Remarks.poor = { "It'll do. It very nearly likes me.", "We'll grow into each other. Like in-laws.", "It's a bit formal. I expect it'll loosen up.", "It does the thing. It sighs first, but it does the thing." }
Remarks.makers = { "There's more than one name on it. It must have been crowded at that bench.", "You ALL made this? Then I'll thank you one at a time. Thank you. Thank you. You as well.", "Made by friends, that. You can tell. Nobody's pushed.", "{maker}. That's a lot of name for a small stick." }
Remarks.maker = { "Which of you is {maker}? You've got a good pair of hands. Don't put them near anything.", "It says {maker} on it. I'll tell people. I'll tell people I MET {maker}.", "There's a name on it. {maker}. I'll know who to thank, then. Or who to shout at.", "{maker} made this? With THOSE hands? Show me them. Well I never." }

-- the shop as it grows. Road and cart: there is nothing else for miles. Lane: neighbours, rain on the cobbles, other people's windows
Remarks.stage = {
	{ "There's nothing out here for miles, and then there's you.", "I thought that somebody had left a lantern on a stump. And then the stump said good evening.", "Is this all of it? I like it. You can see where everything is." },
	{ "It's got WHEELS! You could just go! You could be anywhere!", "It looks at home here, your wagon. Like a duck in a row of dead fish.", "One lit window on the whole Lane, and it's got wheels on." },
	{ "It's got a door. I shut it behind me, and all the weather stopped.", "There's a bell on it and everything. I went out and came in again.", "It's nice to see a light in this window. It's been dark since I was little." },
	{ "I wiped my feet. I've never wiped my feet for a shop before.", "You can see that window from the bridge. It lies all the way down the wet cobbles like a carpet.", "There's a whole wall of them! How do you ever choose?" },
	{ "There's an UPSTAIRS. I'm not going up. I just like that it's there.", "I remember when this was a stool. I tell everybody. They're sick of it.", "I came in to get out of the rain, and I've been looking at the ceiling for ten minutes." },
	{ "Is that a DRAGON? Is that a dragon, on STRINGS?", "They've come from the coast to see this. I met a family on the steps. They've brought sandwiches.", "I bought my first one off a cart, in a wood, in the dark. Off you. Do you remember? I've still got it." },
} :: { { string } }
-- the three carts of the forest road (stage 1): each has its own (Items.roads). Nobody admires a roof that is not there yet
Remarks.cart = {
	Remarks.stage[1],
	{ "It's got BIGGER. It was a plank and a stool, when I heard about it.", "A till! And scales! I feel as if I ought to have washed.", "I can read that sign from the bend. I read it out loud. There was nobody there." },
	{ "That's a whole wagon. In a wood. I thought I'd walked too far and come to the fair.", "You could just GO, in that. You could be anywhere by breakfast.", "It's got shelves! Look at them all, stood up like people." },
} :: { { string } }
-- the hour: it is always dusk; what changes is how much of it is left
Remarks.early = { "There's still a bit of gold in the sky. That'll be gone by the time I've paid.", "The lamps are up before the stars. That's the best bit of the day, that.", "You can still see colours. In half an hour it'll all be blue." }
Remarks.late = { "I can't see the road any more. I can only see your light, and I'm stood in it.", "It's come down dark while I was queueing. I didn't notice. I was looking at the lantern.", "Is it late? It feels late. The puddles have gone black." }
Remarks.road = { "I came the long way round the puddle. There was a whole sky in it. It seemed a shame.", "Something in the trees stopped walking when I did.", "My breath's smoking. I thought it was the lantern.", "Your light goes a long way under those trees. I saw my own shadow before I saw you." }
Remarks.lane = { "It's all lamps out there, twice. Once up, and once in the wet.", "Somebody's got their fire lit, over the way. You can see it on the cobbles.", "I like it when it's just rained. The whole Lane looks as if it's been polished for somebody.", "I came by the leech shop. They glow, you know. In the window. When it gets dark." }
Remarks.squint = { "Ooh. Bright. I've had the dark in my eyes for an hour.", "Hold on. Let me get used to it. There you are.", "Don't lower it. I like it. Just let me blink." }
Remarks.lamp = { "I'll put mine down by my feet. There. That's the pair of them.", "I'll turn mine down. It's silly, next to yours.", "Mine's nearly out. It always is, by here." }
-- somebody the shop knows, back again: how it ended last time
Remarks.back = {
	sold = { "I've still got {wand}. It sleeps on the windowsill. It has a little blanket.", "{wand} has been as good as gold. I'd like it to have a friend.", "I showed {wand} to everybody. Then I showed them again.", "{wand} did just what you said. And then it did something else, and we've agreed not to mention it." },
	refused = { "You sent me off, last time. I've thought about it. You were right, and I'm still cross.", "I've come back. I've worn a different hat, in case it was the hat." },
	left = { "I got tired of waiting, last time. I've brought a sandwich.", "I walked off in a huff. It was a long huff. It was four miles.", "I gave up, last time. Then I got home, and there was nothing there either.", "Last time I counted to a hundred and went. Today I shall count slower.", "I left before my turn. I've been cross with my feet ever since." },
} :: { [string]: { string } }
-- the days after Isidor Crake came by. won / lost
Remarks.won = { "Is it TRUE? They say all the lamps went out, and you put them back with your bare hands!", "I was in the ditch. When he came. I saw all of it. I'm telling it better every time.", "My nephew's playing at being you. He's got a stick, and his sister has to be Mr Crake." }
Remarks.lost = { "I heard. Everybody's heard. He's done it to better people than us, if that's any use. It isn't, is it.", "I've brought my own light, tonight. I thought you might want another one.", "He'll come back, you know. They do. You'll have him next time." }
-- from the queue, when a wand has gone off in somebody's hand, and when somebody has been made happy
Remarks.bang = { "I'd like one that doesn't do that, please.", "Stand back. No. Further.", "This is why I let people go in front of me.", "I checked my hat first. Then the rest of me. We're both fine.", "Can I have the next one over there, please? And me over here?", "You could feel that one in your teeth." }
Remarks.joy = { "Oh, look at that FACE.", "I want to feel like that. Can I feel like that?", "I only came for a plain one. Now I don't know.", "Did you see it light? I saw it light.", "That's set me right up, and it isn't even mine.", "Well, don't cry, or I'll start." }
Remarks.queue = { "Is it moving? It moved. No, that was somebody leaning.", "I was behind him. I'm still behind him. I've got to know the back of that hat very well.", "Stand in the light, love, there's room.", "Careful, there's a puddle there. No, there. That's it. You've found it.", "I only came out for a candle.", "I don't mind waiting. It's warm on this side." }

local function fresh(rng: any, list: { string }, used: any): string
	local l, said = {}, {}
	for _, s in list do if type(s) == "string" then table.insert(said, s) end end -- Remarks.made keeps a number beside its lines (upto): until 2 Jan people said it, "38 Lovely. Thank you."
	list = said
	for _, s in list do if not (used and used[s]) then table.insert(l, s) end end
	if #l == 0 then
		for _, s in list do if used then used[s] = nil end end
		l = list
	end
	local s = Util.pick(rng, l)
	if used then used[s] = true end
	return s
end
Remarks.fresh = fresh
function Remarks.wand(rng: any, wand: any, m: number, used: any?): string
	if m < 0.55 and Util.num(rng) < 0.6 then return fresh(rng, Remarks.poor, used) end
	local made = Remarks.made[#Remarks.made]
	for _, r in Remarks.made do
		if (wand.grade or 0) < r.upto then
			made = r
			break
		end
	end
	local pool = { made }
	if Remarks.core[wand.core] then table.insert(pool, Remarks.core[wand.core]) end
	if wand.core ~= "none" and Remarks.core[wand.core] then table.insert(pool, Remarks.core[wand.core]) end -- what is inside is what one feels first
	if Remarks.wood[wand.wood] then table.insert(pool, Remarks.wood[wand.wood]) end
	if Remarks.rune[wand.rune] then table.insert(pool, Remarks.rune[wand.rune]) end
	if (wand.grade or 0) >= 38 and wand.maker and wand.maker ~= "" and string.sub(wand.maker, 1, 4) ~= "the " then table.insert(pool, if string.find(wand.maker, "&", 1, true) then Remarks.makers else Remarks.maker) end
	if used then -- a list that has something left to say comes before one that would have to begin again: "I've had that headache since I was nine" was heard three times in two days (2 Jan)
		local open = {}
		for _, l in pool do
			for _, s in l :: any do if type(s) == "string" and not used[s] then table.insert(open, l) break end end
		end
		if #open > 0 then pool = open end
	end
	return Util.fill(fresh(rng, Util.pick(rng, pool), used), { maker = wand.maker })
end
function Remarks.place(rng: any, o: any): string?
	local pool: { { string } } = {}
	if o.fought then table.insert(pool, if o.fought == "won" then Remarks.won else Remarks.lost) end
	table.insert(pool, if (o.stage or 1) <= 1 then Remarks.cart[math.clamp(o.cart or 1, 1, 3)] else Remarks.stage[math.clamp(o.stage, 1, 6)])
	table.insert(pool, if (o.stage or 1) <= 1 then Remarks.road else Remarks.lane) -- the wagon of stage 2 stands in the Lane already: no trees there, and neighbours
	if (o.late or 0) < 0.35 then table.insert(pool, Remarks.early) elseif (o.late or 0) > 0.6 then
		table.insert(pool, Remarks.late)
		if o.outdoors then table.insert(pool, Remarks.squint) end
	end
	if o.lamp and o.outdoors then table.insert(pool, Remarks.lamp) end
	if o.fought and Util.num(rng) < 0.5 then pool = { pool[1] } end -- it is what everybody is talking about
	return fresh(rng, Util.pick(rng, pool), o.used)
end
-- WHAT PEOPLE HAVE HEARD (31 Dec): the story goes on in the queue as well. Whoever skips every scene still picks it up here, a chapter at a time; nobody knows the whole of it, and nobody says a name. after = when it is over
Remarks.heard = {
	{ "Fifteen years since there was a wandmaker on this road. My mother cried, when it stopped.", "There were thirteen of them, once, in Crookwick. One night, and then there weren't.", "Inspected? By the Guild? I thought the Guild had shut.",
		"Don't say 'wandmaker' too loud after dark, my gran says. She won't say why.", "Mine's been dead since the winter it all went quiet. The wand. Well. And my uncle." },
	{ "My brother sold his to a quiet gentleman. Paid double. Didn't blink much.", "Somebody put every candle out on Fish Steps. With a NEW wand, they're saying. And where would you get a new wand?", "They walk about out there at night, and you can't see their breath. In this cold!",
		"The lamp on our corner went out at nine. So did the next one. I didn't wait to see about the next one." },
	{ "That's Wick's old door. I never thought I'd see that open.", "Thirteen shops, and every kettle still on its hook. Who goes out and leaves a kettle?", "Your inspector came past our house. The dog was under the bed before he'd got to the gate.",
		"I bought my first wand on this lane. From a lady. She asked me what it was for. I've been thinking about it ever since." },
	{ "Everybody's went dead on our street, Tuesday. Only for a minute. Nobody's talked about it.", "There's somebody buying hearts of oak. And whiskers, and I don't know what. Seven of something.", "I count the lamps, on my way. There's one less every night, and it's coming this way.",
		"They stood under our window. Six of them. They weren't looking at us. They were looking at here." },
	{ "There's nobody AT that Guildhall. I took them a parcel once. Pigeons.", "My gran remembers that night. She says it was a customer did it. Only a customer.", "I've come early. I want to be home by six. Don't ask me why six.",
		"She sings, you know. Under the water, at St Bride's. I thought I was the only one who'd heard it." },
	{ "If it goes quiet tonight we're all going to bang saucepans. Our whole street. We've had a meeting.", "Give me one that'll make a NOISE.", "He was always so polite. That's what I can't get over. He held a gate for me.",
		"If he comes to this door tonight, he'll find a queue. I've brought a flask." },
	after = { "I heard them singing, Sunday. All thirteen. One of them's dreadful.", "There's lamps over every door on the lane. I walked up and down it twice. I'd nothing to buy.", "My wand laughed this morning. It's never laughed. I didn't know it could.",
		"I'm told it was a twig that did it. A TWIG. I've got one of yours that's better than a twig." },
} :: any
-- o.chapter = 1..6 or "after": now and then somebody says what he has heard instead of what he thinks of the hat in front
function Remarks.waiting(rng: any, o: any?): string
	local heard = o and o.chapter and Remarks.heard[o.chapter]
	if heard and Util.num(rng) < 0.42 then
		local all = true
		for _, s in heard do if not (o.used and o.used[s]) then all = false end end
		if not all then return fresh(rng, heard, o.used) end -- each once: news is not news twice
	end
	if Util.num(rng) < 0.6 then
		local s = DayLines.next(function() return Util.num(rng) end, "waiting")
		if s then return s end
	end
	return fresh(rng, Remarks.queue, o and o.used)
end
function Remarks.crowd(rng: any, kind: string, o: any?): string return fresh(rng, (Remarks :: any)[kind], o and o.used) end
return Remarks
