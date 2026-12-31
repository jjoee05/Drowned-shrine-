--!nonstrict
-- WHAT IS SAID OFTEN MUST NOT BE SAID TWICE. Owner: day. The things that happen every day (somebody finds nothing, we are sold out, the queue passes the time) had three to six lines each, or one: in one game the same sentence came nineteen times
-- (tools/day_trace, counted 31 Dec). Here are enough of them, and a bag for each: none comes back until all the others have had their turn. Used by server/Cast bark, server/DayLine, server/Customers, server/Game
-- Rules as everywhere: short, plain, about one small thing; nobody is ever nasty; in the open air or in a shop, both must be true of it.
local L = { bag = {} :: { [string]: { string } }, last = {} :: { [string]: string } }
L.LIST = {
	none_fit = {
		"None of them's mine, is it? I'll try tomorrow. They were good bangs.", "Not today, then. I'll come by when I've stopped smoking.", "They're all somebody's. Just not somebody me.",
		"I'd know it if I held it. I haven't held it. Good evening.", "Never mind. I've waited forty years, I can wait till Tuesday.", "It's not you. It's never the shop. It's always my hands.",
		"I'll sleep on it. I sleep on most things.", "Mine isn't made yet. I can tell. There's a gap where it should be.", "No, no. Lovely work. It just looks at me like a stranger.",
		"I'll tell my mother you were kind about it.", "That's all right. I liked the walk.", "Keep an eye out for me, will you? It'll be the one that hums.",
		"I had a feeling. I get them in the knee.", "Then I'll be back. You've not seen the last of this coat.",
	},
	sold_out = {
		"Sold out? On this road? I'll be first in the queue tomorrow, then.", "Not one? Well, good for you. Bad for me. Good for you, though.", "Empty! I've never seen a happy empty shelf before.",
		"All gone? I only stopped to do up my boot!", "I'll have to tell them at home that I nearly had one.", "Can I look at where they were?", "Make one more tomorrow. Put my hat on it.",
		"Serves me right for having breakfast.", "Then I'll go home and look forward to it.", "I heard you were good. I should have heard it faster.",
	},
	asks_for = {
		"May I try that one? {wand}, is it? It's been looking at me.", "That one there. {wand}. I can't stop thinking it knows me.", "Is {wand} spoken for? Only my hand's gone warm.", "Could I hold {wand}? Just to be sure it isn't it.",
		"What about {wand}? It moved when I came in. A bit.", "I don't like to point. {wand}, though.", "I keep coming back to {wand}. With my eyes. May I use the rest of me?", "Would you mind if I had a go of {wand}?",
	},
	refused = {
		"Well! I shall tell my sister.", "No? To ME? I'm in the choir!", "Is it the hat?", "I walked here. I'll walk back. But they'll be angry feet.", "Right. No. That's a whole answer, that is.",
		"I'd have said no to me as well, before I got to know me.", "I'll buy a spoon, then. Spoons don't judge.", "You've a very firm way of being polite.", "I shan't cry. I might hum.", "My loss. No. YOUR loss. No. Mine.",
	},
	gave_up = {
		"I've been standing here so long I've forgotten what I'm angry about.", "My feet are cold and I've made friends with a moth. Good DAY.", "I only came for a stick. There's sticks on the way home.",
		"I've read all your signs. Twice. I didn't care for the second one.", "I came in young.", "If anybody asks, I was very patient, and then I wasn't.", "I'll go and queue somewhere they've noticed.",
	},
	waiting = {
		"Is it moving? It moved. No, that was somebody leaning.", "I was behind him. I'm still behind him. I've got to know the back of that hat very well.", "Stand in the light, love, there's room.",
		"Careful, there's a puddle there. No, there. That's it. You've found it.", "I only came out for a candle.", "I don't mind waiting. It's warm on this side.", "My gran had one. It did the washing up, and then it did the neighbours'.",
		"They say you just know. I've never just known anything.", "Don't push. I'm not pushing. Something's pushing.", "What did you put on your hands? Mine have gone all hopeful.", "I practised saying it all the way here. It's gone.",
		"If it's got a feather in it, I'm not asking whose.", "Last year this road was nothing but dark. Look at it.", "Save my place. I'm only going to look at the lantern.", "I had a cousin who bought one. We don't see so much of the roof now.",
		"Is that the good queue or the other queue?", "Somebody's got a pie. I can smell it. I'm not cross. I just think they should say.", "You go first. No, you. Well, one of us is going to have to be rude.",
		"I like the noise they make when they're pleased.", "My feet have been here longer than I have.", "They look you in the eye when they hand it over. That's how you can tell.", "I'd have been here sooner, but I was somewhere else.",
	},
	line_wait = {
		"Is that for me? I thought I'd be here till Thursday.", "Oh! Service at the back. That's new.", "I hadn't got my sentence ready. Right.", "You came to ME? I've gone all important.", "I'd only just found a good place to lean.",
		"Ooh. Hello. I was looking at your boots.", "Already? I haven't finished being nervous.", "Do I lose my place? I like my place.",
	},
	line_yes = {
		"That one. I'll hold on to it, if it's all the same to you.", "Oh, it's warm. That's mine, isn't it?", "I'll keep it under my arm. Nobody touch my arm.", "There you are! I've been looking everywhere. For years, I think.",
		"It said something. I'm not telling you what.", "Don't wrap it. I'm never letting go of it.", "Well, that's that. I'll just stand here and be happy, then.", "Oh, you're GOOD at this.", "It fits. I didn't know I had a wand-shaped hole.",
	},
	line_no = { "It's a nice one. It isn't mine.", "No. I'd only worry about it.", "Mm. Somebody else's, that.", "It went cold. Did you see it go cold?", "We'd argue.", "No, but thank you for thinking of me.", "It keeps leaning away. I would, too." },
	line_nearly = { "Nearly. You're close, I can feel it in my hat.", "That's its cousin. I want the other one.", "Not quite. Don't go away, though.", "Ooh. Warmer. As they say.", "If that one had a sister.", "It's the right tune. It's the wrong words." },
	line_here = {
		"Your friend's seen to me already. I've got it here.", "I've chosen! I did it back there, where it's cold.", "This one. We've had time to get to know each other.", "Don't get up. I know which. I've been carrying it about.",
		"I've named it already. I hope that's allowed.", "I kept it warm for you to charge me for.", "Look what I found, right in your own shop!", "It picked me while you were busy.",
	},
	hurry = {
		"Anything! I'm late!", "Whatever's nearest!", "First one you touch. Go on!", "The left one. No, YOUR left. Any left!", "I've got a goose on the boil!", "Quick, before I think about it!", "If it's got two ends, I'll take it!",
		"My coach is leaving! That's it leaving!", "Surprise me! Quickly!", "I'm not even stopping, I'm just slowing down!", "They've started without me! They always start without me!", "Don't wrap it! Don't even let go of it properly!",
	},
	knew = {
		"How did you know? I hadn't even said!", "I never told you what it was for. I never told ANYBODY.", "You just... looked at me. And went and got it.", "Is it written on me somewhere?", "I had a whole speech ready. I'll save it for the dentist.",
		"My own mother doesn't know that about me.", "That's uncanny, that is. Do it again.", "You'd be a terror at cards.",
	},
	job_forage = {
		"Sticks and feathers. If it's got a name, leave it be.", "A nice dull night. I recommend them. I've had two.", "Fill the bag. If the bag says no, listen to the bag.", "Pick up what's been dropped. Leave what's been put down.",
		"If you see a light that isn't yours, wave. If it waves back, walk quicker.", "The wood doesn't mind you taking. It minds you not saying ta.", "Mushrooms first, bravery after.", "Mind the owl. She's in a mood. It's the same mood she's always in.",
		"Take the bag with the hole. The other one's got a bigger hole.", "Listen before you bend down. That's all the advice I've got, and it's good.",
	},
}
-- the next one out of the bag; the bag is filled anew when it is empty, and what was said last is never first again
function L.next(rng: () -> number, key: string): string?
	local all = L.LIST[key]
	if not all then return nil end
	local b = L.bag[key]
	if not b or #b == 0 then
		b = table.clone(all)
		L.bag[key] = b
	end
	local i = 1 + math.floor(rng() * #b * 0.9999)
	if #b > 1 and b[i] == L.last[key] then i = i % #b + 1 end
	local s = table.remove(b, i) :: string
	L.last[key] = s
	return s
end
return L
