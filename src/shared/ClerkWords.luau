--!nonstrict
-- THE GUILD CLERK: what he says, to whom, and when. Pure. Owner: front (his body and face: characters). Spoken by server/HallClerk; test tools/tests/away_clerk.
-- An old man who let himself into a hall nobody had opened for fifteen years, lit the fire, and has been behaving ever since as if it had never been shut. Dry, exact, kind when he thinks nobody is counting.
--   Words.pick(save, told, n) → id, text, mood      the first line that fits this player and that he has not heard; when he has heard them all, small talk, never the same twice running
--        save = what HallSaves holds (nil: he has no shop yet)   told = { [id] = true } (kept in save.flags.clerk)   n = how often he has asked today
--   One thing at a time, the most particular first. He never explains a button: the hall does that. {wand} {shops} {left} {orders} are filled in.
local Words = {}
Words.WHO = "fred" -- PeopleBook. Characters: put his own body here
Words.NAME = "The Clerk"
Words.NEAR, Words.AGAIN = 11, 30
local function num(x) return if type(x) == "number" and x == x then x else 0 end
local function count(t) local n = 0 if type(t) == "table" then for _ in t do n += 1 end end return n end
function Words.facts(save)
	local s = if type(save) == "table" then save else nil
	local f = s and type(s.flags) == "table" and s.flags or {}
	local won = type(f.missions) == "table" and f.missions or {}
	local o = { shop = s ~= nil, stage = num(s and s.stage), day = num(s and s.day), coins = num(s and s.coins), chapter = num(s and s.chapter), sold = num(f.sold), duels = num(f.duels), shops = 0, nights = 0, wands = 0, best = 0, wand = nil, seven = count(f.seven), over = f.finaleWon == true, mail = num(f.mailN) }
	for i = 1, 13 do if type(f.makers) == "table" and f.makers["m" .. i] then o.shops += 1 end end
	for id, q in won do if type(q) == "table" and num(q.n) > 0 then o.nights += 1 o["won_" .. id] = true end end
	for _, w in s and type(s.wands) == "table" and s.wands or {} do
		if type(w) == "table" then
			o.wands += 1
			if num(w.grade) > o.best then o.best, o.wand = num(w.grade), w.name end
			if w.exploded then o.burst = true end
		end
	end
	local g = s and type(s.guild) == "table" and s.guild or {}
	o.orders = if type(g.orders) == "table" then count(g.orders) else num(g.orders)
	return o
end
-- id, when it fits, what he says, how he looks. From the top: the first that fits and is new
Words.LIST = {
	{ "noshop", function(o) return not o.shop end, "No shop, no cart, no wand. We all began so. The forest road is that way, and the fire is this way, and nobody will hurry you.", "warm" },
	{ "first", function(o) return o.shop end, "There you are. Wipe your feet. Not for the floor, the floor is past caring. For the look of the thing.", "warm" },
	{ "over", function(o) return o.over end, "It's done, then. I heard the lamps come on from in here. I didn't go out to look. I've only the one good handkerchief.", "warm" },
	{ "stamp", function(o) return o.over end, "He had our stamp, you know. I keep it in the left-hand drawer. Fifteen years I thought that I'd mislaid it.", "sad" },
	{ "thirteen", function(o) return o.shops >= 13 end, "All thirteen. Go and stand by the fire and look up. I'll be busy with this ledger. I shan't be reading it.", "warm" },
	{ "seven", function(o) return o.seven >= 7 end, "Seven old cores in one case. The last person who had those in one room was not a person I'd have let near a room.", "grave" },
	{ "dragon", function(o) return o.won_dragon end, "You've singed your cuff. A dragon, was it? We had a form for that. It was in the east wing. So was the dragon.", "dry" },
	{ "cliffs", function(o) return o.won_cliffs end, "Salt on your boots. Old Ffoulkes went down those cliffs for one scale and came back with a cold. You've done better.", "dry" },
	{ "church", function(o) return o.won_church end, "You've been in the drowned church. Don't tell me what the bell sounds like. I used to know the man who rang it.", "sad" },
	{ "glade", function(o) return o.won_glade end, "There's a white hair on your sleeve. Given, I hope, and not taken. Yes. I can see that it was given.", "warm" },
	{ "bridge", function(o) return o.won_bridge end, "Grumbold let you over? He has never once let me over. I've written him letters.", "dry" },
	{ "wood", function(o) return o.won_wood end, "So it walks. I said so at the meeting of 284, and they struck it from the minutes.", "dry" },
	{ "oak", function(o) return o.won_oak end, "Lightning oak. You can smell it from the door. Keep it away from my candles.", "dry" },
	{ "shop6", function(o) return o.stage >= 6 end, "An emporium. Four floors, I'm told. When you can no longer find your own kettle, come here. We have a kettle.", "dry" },
	{ "shop5", function(o) return o.stage >= 5 end, "They tell me that you've put a gallery in. The Guild had one. People leaned on it. I'd look to the rail.", "dry" },
	{ "shop4", function(o) return o.stage >= 4 end, "Knocked through, have you? You'll want to sign in the big ledger now, not the small one. The small one is for people who are still polite to me.", "dry" },
	{ "shop3", function(o) return o.stage >= 3 end, "A door of your own on Lantern Lane. Nobody has written that in this book for fifteen years. Do you mind if I use the good ink?", "warm" },
	{ "wagon", function(o) return o.stage == 2 end, "A roof on the cart. Good. Half of wandmaking is keeping the glue dry. The other half I've forgotten.", "warm" },
	{ "cart", function(o) return o.stage <= 1 and o.shop end, "A handcart is a shop. It has a counter and it has you behind it. I've known grander places with neither.", "warm" },
	{ "best95", function(o) return o.best >= 95 end, "May I? No. No, I won't hold it. {wand}. I'd only have to give it back.", "warm" },
	{ "best80", function(o) return o.best >= 80 end, "{wand}. Put that one behind glass before somebody asks to hold it. I'm about to ask to hold it.", "warm" },
	{ "best60", function(o) return o.best >= 60 end, "{wand}. That is a proper piece of work. There are twelve empty cases along that wall. I've dusted one.", "warm" },
	{ "burst", function(o) return o.burst end, "Went off in your hand? They do. Mine took the ceiling out of the reading room. We called it the observatory afterwards.", "dry" },
	{ "shops1", function(o) return o.shops >= 1 and o.shops < 13 end, "You lit a lamp on the Lane. I saw it from the window. That's {shops}, then. There were thirteen.", "warm" },
	{ "shops7", function(o) return o.shops >= 7 and o.shops < 13 end, "{Shops} of them burning now. I've moved my chair, so that I can see them without seeming to.", "warm" },
	{ "order1", function(o) return o.orders >= 1 end, "You brought one in for the board. I wrote your name down. My hand shook. It's the cold.", "warm" },
	{ "help", function(o) return o.mail >= 1 end, "I hear you've been working behind somebody else's counter. That is how the Guild began. That, and a shared stove.", "warm" },
	{ "duel", function(o) return o.duels >= 1 end, "You've fought somebody. Out there, not in here. In here there is straw, and you may fight that.", "grave" },
	{ "sold50", function(o) return o.sold >= 50 end, "Fifty wands sold, and the town is still standing. I want you to know that I've noticed both.", "dry" },
	{ "sold10", function(o) return o.sold >= 10 end, "Ten people are walking about with something that you made. Ten. You'll start looking at strangers' hands now. It doesn't stop.", "warm" },
	{ "rich", function(o) return o.coins >= 1000 end, "You jingle. I don't say it as a criticism.", "dry" },
	{ "poor", function(o) return o.shop and o.coins < 10 and o.day >= 3 end, "Short this week? The easy card on the board pays on the spot. I didn't say anything.", "warm" },
	{ "nowand", function(o) return o.shop and o.wands == 0 and o.day >= 2 end, "You've come to the Hall of Wandmakers without a wand. I once came without trousers. We don't judge.", "dry" },
	{ "case", function(o) return o.wands >= 1 end, "Your case is on the wall, with your name under it. I do the brass on Thursdays.", "warm" },
	{ "table", function(o) return o.wands >= 2 end, "If you mean to trade, sit down for it, and both of you look at the cloth and not at each other. That's how my sister lost a horse.", "dry" },
	{ "board", function(o) return o.shop end, "There's work on the board, and people wanting a hand tonight. Take both. One at a time.", "warm" },
	{ "fire", function(o) return true end, "The fire had been out for fifteen years. It took on the second match. I thought that was forward of it.", "warm" },
}
Words.TALK = {
	{ "There is soup. I wouldn't call it an offer. I'd call it a warning.", "dry" }, { "I counted the chairs again. There is always one more than I remember.", "dry" }, { "Mind the third flagstone. It was the treasurer's.", "dry" },
	{ "If you hear humming from the gallery, that's the draught. It knows four songs.", "grave" }, { "Somebody has been polishing the thirteenth shield. It isn't me.", "grave" }, { "We close at midnight. We've never managed it.", "dry" },
	{ "Sit by the fire for a minute. The wands will still be there. That is the best thing about them.", "warm" }, { "I've put your name down for the kettle rota. Don't thank me. Nobody does.", "dry" },
}
function Words.pick(save, told, n)
	local o = Words.facts(save)
	told = told or {}
	for _, l in Words.LIST do
		if not told[l[1]] and l[2](o) and not (string.find(l[3], "{wand}", 1, true) and not o.wand) then
			return l[1], (string.gsub(l[3], "{(%w+)}", function(k) return tostring(if k == "shops" then Words.say(o.shops) elseif k == "Shops" then (string.gsub(Words.say(o.shops), "^%l", string.upper)) else o[k]) end)), l[4]
		end
	end
	local t = Words.TALK[(num(save and save.day) + num(n)) % #Words.TALK + 1]
	return nil, t[1], t[2]
end
local SAY = { "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven", "twelve", "thirteen" }
function Words.say(n) local s = SAY[n] or tostring(n) return s end
return Words
