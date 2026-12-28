--!strict
-- GRUMBOLD'S RIDDLES (pure). Owner: writer.
-- Riddles.list = { {id, q, options = {4 strings}, answer = index into options, accept = {lower-case typed answers}, right (Grumbold's line), wrong (his line), hint} }
-- Riddles.pick(rng, n) -> n different riddles, options shuffled (answer index follows)     Riddles.check(riddle, typed) -> boolean
-- Riddles.lines[key] = { Grumbold's lines }  keys: greet again jam_ask jam_yes jam_no sneak_caught ropes_cut all_right all_wrong bye friend whisker
local Util = require("./Util")
local Riddles = {}
Riddles.list = {
	{ id = "footsteps", q = "The more you take, the more you leave behind. What are they?", options = { "Footsteps", "Spoons", "Regrets", "Teeth" }, answer = 1, accept = { "footsteps", "steps", "footprints" }, right = "Yes. I hear everyone's. They always get quieter.", wrong = "No. But I shall think about it for a year.", hint = "You made some getting here." },
	{ id = "hole", q = "What gets bigger the more you take away?", options = { "A hole", "A troll", "The moon", "A debt" }, answer = 1, accept = { "hole" }, right = "A hole! I have several. That one's mine.", wrong = "Wrong. Lovely try. Sit down, you look tired.", hint = "I dig them. For company." },
	{ id = "echo", q = "I never speak first. I always speak last. I live here with me. Who am I?", options = { "An echo", "Your mother", "A frog", "The vicar" }, answer = 1, accept = { "echo", "an echo" }, right = "Yes! He is very agreeable. We like all the same things.", wrong = "No. I was hoping it was somebody, too.", hint = "Shout something nice under the arch." },
	{ id = "river", q = "It has a bed and never sleeps. It has a mouth and never eats. It runs and nobody chases it.", options = { "The river", "A baby", "A clock", "The Mayor" }, answer = 1, accept = { "river", "stream", "water" }, right = "The river. It has been leaving me for nine hundred years. It is very good at it.", wrong = "No. Look down. Not at me. Past me.", hint = "You are standing over it." },
	{ id = "bridge", q = "I have one foot in each parish and I have never taken a step. Everybody walks on me. I do not mind.", options = { "A bridge", "A carpet", "A giant", "A duck" }, answer = 1, accept = { "bridge", "you", "me" }, right = "It's me! You got me! Nobody ever says me.", wrong = "It was me. It is all right. People do not look down.", hint = "This one is not hard. I only wanted to hear you say it." },
	{ id = "name", q = "It is yours. You hardly ever use it. Everybody else does, and they never ask.", options = { "Your name", "Your hat", "Your nose", "Your spoon" }, answer = 1, accept = { "name", "my name", "your name" }, right = "Yes. Somebody said mine once by accident. I still have it.", wrong = "No. Say it to me and I shall look after it.", hint = "You told me yours. Or you should have." },
	{ id = "silence", q = "Say what I am, and I am not there any more.", options = { "Silence", "A fish", "The fog", "A secret" }, answer = 1, accept = { "silence", "quiet" }, right = "Yes. I do not like that one. I keep it at the back.", wrong = "No. Listen. There. Now you have broken it. Thank you.", hint = "Stop talking. Now you have it." },
	{ id = "candle", q = "I am tall when I am young and short when I am old, and I am always crying.", options = { "A candle", "A willow", "A king", "An onion" }, answer = 1, accept = { "candle" }, right = "A candle. Somebody left me one. I ate it. I was told afterwards.", wrong = "No. But you were kind about it.", hint = "You would want one down here." },
	{ id = "shadow", q = "It goes over my bridge with you and never pays. At noon it is nearly gone. In the dark it has gone home.", options = { "Your shadow", "Your dog", "Your aunt", "Your change" }, answer = 1, accept = { "shadow", "my shadow", "your shadow" }, right = "Yes. I let it off. Some people come over without one. I do not let them off.", wrong = "No. Stand in the sun and turn round.", hint = "Count how many of you came. Now count the flat ones." },
	{ id = "towel", q = "What gets wetter the more it dries?", options = { "A towel", "A fish", "A troll", "A Tuesday" }, answer = 1, accept = { "towel", "cloth" }, right = "A towel! I had one. It was a sail. The boat was upset.", wrong = "No. I have not got one either, so we are the same.", hint = "After a bath. I have read about baths." },
	{ id = "needle", q = "It has one eye and it cannot see. It has been through all your clothes.", options = { "A needle", "A pirate", "A moth", "A potato" }, answer = 1, accept = { "needle" }, right = "A needle. I tried to sew once. I sewed the bridge to me. That was a good week.", wrong = "No. Look at your elbow. No, the mend.", hint = "Sharp. Small. Lost in hay." },
	{ id = "promise", q = "You can give it and still have to keep it. It weighs nothing. If you drop it, it breaks.", options = { "A promise", "An egg", "A cold", "A plate" }, answer = 1, accept = { "promise", "your word", "word" }, right = "Yes. Will you come back? You do not have to give me one. I only wondered.", wrong = "No. That one breaks as well, but you can sweep it up.", hint = "People give me one when they are leaving." },
	{ id = "tomorrow", q = "It is always coming and it never gets here.", options = { "Tomorrow", "The coach", "Winter", "My cousin" }, answer = 1, accept = { "tomorrow" }, right = "Tomorrow. I have cleaned up for it, just in case.", wrong = "No. That does get here. Late. Smelling of horse.", hint = "I am having visitors then. I am always having visitors then." },
	{ id = "gap", q = "Thirteen went over. One came back. What did I hear?", options = { "Nothing", "Thirteen boots", "A song", "A bell" }, answer = 1, accept = { "nothing", "silence" }, right = "Nothing. That is right. I did not want it to be right.", wrong = "No. I wish it had been. I would have liked a song.", hint = "This one is not a joke. Think how they walked." },
	{ id = "jam", q = "It goes into the pot as many and comes out as one. It is the best thing people do.", options = { "Jam", "Soup", "An argument", "Glue" }, answer = 1, accept = { "jam" }, right = "JAM. Did you bring any? It is not part of the riddle. The riddle is over.", wrong = "No. Oh, but now I am hungry AND right.", hint = "Plum." },
	{ id = "friend", q = "The more of them you have, the less room there is under the bridge, and the bigger it feels.", options = { "Friends", "Ducks", "Barrels", "Cousins" }, answer = 1, accept = { "friends", "friend", "a friend" }, right = "Yes. I made that one up. I have not been able to check it.", wrong = "No. It is all right. I am not certain of it myself.", hint = "I have had one for about four minutes. I think." },
} :: { any }
Riddles.lines = {
	greet = { "Stop. This is a bridge. I am the under part.", "Halt. Or slow down. I do not mind which. Hello.", "Who goes there? Is it for me?" },
	again = { "It is you! I have thought of another. I have been saving it in my cheek.", "You came back. I told the ducks you would. The ducks owe me.", "Hello. I tidied. There were bones. They were only fish." },
	jam_ask = { "You may cross for a riddle. Or for jam. I am supposed to say riddle first.", "Is that a jar? In your bag? I am only asking as a bridge." },
	jam_yes = { "Plum. It is PLUM. Go over. Go over twice.", "I shall have half now and half also now." },
	jam_no = { "No jam. That is all right. I have the lid from last time.", "Oh. No. I had my mouth ready, that is all." },
	sneak_caught = { "You are on my face. I was asleep and you were on my face.", "If you had asked for a whisker I would have said ouch and then yes." },
	ropes_cut = { "Why did you do that? I was holding it up. That is what I am FOR.", "It has gone in the river. I said good evening to you." },
	all_right = { "All of them! Nobody gets all of them! I am going to have to make more. I am so happy.", "You know everything. Do you know anybody who is looking for a bridge?" },
	all_wrong = { "None. Not one. You must be very tired. Go across, I will not tell anybody.", "That was all wrong and it was the nicest evening I have had." },
	bye = { "Good evening. Mind the third plank. It is not loose. It is shy.", "Come over again. Or under. Under is where I am." },
	friend = { "Take this. It is a whisker. It hurt a bit. That is how you know it is a present.", "If it is ever very dark, say 'bridge'. I shall not be quick. But I shall come." },
	whisker = { "That was mine. I had them all counted. Now I shall have to count again.", "You could have asked. I say it to myself at night: they could have asked." },
} :: { [string]: { string } }
function Riddles.pick(rng: any, n: number): { any }
	local out = {}
	for i, r in Util.shuffle(rng, Riddles.list) do
		if i > n then break end
		local c = table.clone(r)
		local right = r.options[r.answer]
		c.options = Util.shuffle(rng, r.options)
		c.answer = table.find(c.options, right)
		table.insert(out, c)
	end
	return out
end
function Riddles.check(riddle: any, typed: string): boolean
	local s = string.gsub(string.lower(typed), "[^%a%s]", "")
	s = string.gsub(string.gsub(s, "^%s*", ""), "%s*$", "")
	for _, a in riddle.accept do if s == a or s == "the " .. a or s == "a " .. a then return true end end
	return false
end
return Riddles
