--!strict
-- ISIDOR CRAKE'S WORDS (pure). Owner: cast. The dark wizard who comes for a duel (server/Visits/duel).
-- He is courteous, tired of winning, and he collects: one wand from every maker he has beaten. He puts out lights because he does not care to be looked at.
-- Crake.lines[key] = { ways of saying it }, keys ending in 2 are for the second time he comes and after. Crake.pick(rng, key, visit, vars)
local Util = require("./Util")
local Crake = {}
Crake.name = "Isidor Crake"
Crake.lines = {
	hush = { "(One by one, all the way down the road, the lights are going out.)" },
	wat = { "That's not the wind. That's not the WIND.", "Get behind the cart. Leave the lantern. LEAVE it.", "It's him. It's Crake. Don't look at him, he hates that." },
	hello = { "Good evening. Crake. I put out your neighbours. I do hope that you don't mind. One sees so much better without them." },
	hello2 = { "Good evening. You remember me. I can tell, because you've moved the lantern closer.", "Good evening. I said to myself, I shan't go back there. And then it got dark, and here I am." },
	offer = { "I collect. One wand from every maker who thought theirs was better than mine. I have a hundred and nine. You may fight me for yours, or you may pay me to go and be somebody else's evening." },
	offer2 = { "The same terms. Your best, against mine. Or {coins} coins, and I was never here.", "I've kept a space on the wall. It has your name under it. Shall we?" },
	fight = { "Oh, GOOD. They nearly always pay." }, fight2 = { "I hoped you'd say that. I put on the good gloves." },
	pay = { "Sensible. I shall be very bored, all the way home." },
	outside = { "Not in here. I don't break glass. I was brought up properly." },
	bow = { "We bow. It's all that separates us from geese." }, bow2 = { "Bow. Lower. I noticed, last time." },
	count = { "On three. One." }, two = { "Two." },
	cheat = { "I never did care for three." }, cheat2 = { "You were waiting for that. Good.", "Still two. I'm a creature of habit." },
	hit = { "Yes!", "Now that was a wand.", "Who MADE that?", "Again. Do that again." },
	parry = { "My own. You sent me my OWN.", "Manners! Lovely!" },
	dark = { "You lean on that lantern. Everybody does. Let us see how you stand up without it." }, dark2 = { "You know this part. So do they. Listen to them breathing." },
	whisper = { "Here.", "No. Here.", "Colder.", "You're looking where I was.", "I can hear your boots." },
	burn = { "PUT THAT OUT!", "Not in my EYES!", "Who taught you that?" },
	enough = { "ENOUGH. Enough. Very well. You like the light so much." },
	borrow = { "I believe this is your best. May I? Thank you. Let us find out what you've done." }, bare = { "Then with my own. Hold tight. This is the part that people write down." },
	won = { "Oh. Oh, well done. A hundred and nine, and I'd quite forgotten what that felt like." }, won2 = { "Twice. You've done it TWICE. I shall have to take up something else. I have always liked bees." },
	gift = { "One wand, from every maker. That's the rule. Nobody said which way round. Take mine to pieces. It's very good, inside." },
	leave = { "Leave a lamp on. I should like to be able to find it, next time." },
	lamp = { "He goes off up the lane without a light. There's one lantern left on the ground, still burning." },
	lamp_on = { "He holds it out in front of him as if it might go off. He'll know that one again." },
	lamp_out = { "You hear him walk into something. Then you don't hear him." },
	lost = { "A hundred and ten. It's a lovely piece of work. I am sorry. I'm always a little sorry." }, lost2 = { "There. It'll hang by a window. That's more than most of them get." },
	after = { "(Somebody strikes a match. Then somebody else does.)" },
} :: { [string]: { string } }
Crake.goals = {
	out = "Go outside. He is waiting", bow = "Bow to him: stand still", draw = "Raise your ward!", lamplight = "Beat him while there is light to see by. Ward when the glint turns white",
	dark = "He's hiding in the dark. Shoot the lanterns to light them, then catch him near one", lock = "HOLD HIM! Keep casting at him, all of you", done = "",
} :: { [string]: string }
function Crake.pick(rng: any, key: string, visit: number?, vars: any?): string
	local l = (visit or 1) > 1 and Crake.lines[key .. "2"] or Crake.lines[key]
	return if l then Util.fill(Util.pick(rng, l), vars) else ""
end
return Crake
