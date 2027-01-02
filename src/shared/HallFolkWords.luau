--!nonstrict
-- THE SIX WHO LIVE IN THE GUILD HALL (besides the Clerk): who, where, what they do and what they say. Pure. Owner: front (bodies: characters). Played by server/HallFolk, test tools/tests/away_hallfolk.
--   Folk.LIST[i] = { id, who = PeopleBook, name, at = { x, z } in the hall, face = { x, z } looked at, anim, do = stand | sit | sweep | stroll | argue, lines, stay = true: is there however full it is }
--   Folk.keep(players) → how many of them stay: bodies cost a phone as much as players do
--   Folk.line(i, heard) → text, k      the next line of his that this player has not heard, or nil: nobody in the hall tells you a thing twice
local Folk = {}
Folk.FULL = 5 -- from this many players on, only those who "stay". One body is some 48 thousand triangles (2 Jan): seven of them are a third of what the whole hall may cost a phone
Folk.NEAR, Folk.REST = 8.5, 14 -- how near one must be to be spoken to; seconds before the same person speaks again to the same player
Folk.LIST = {
	{ id = "porter", who = "walter", name = "The porter", at = { -7.4, 5.2 }, face = { 0, 9 }, act = "stand", anim = "idle", stay = true, mood = "proud",
		lines = { "Evening. Coats on the left. There isn't a left. Put it where you like.", "I open the door and I shut the door. There's more in it than you'd think. Not much more.", "Carriage is at the far end. She'll wait for you. She won't wait for anybody else." } },
	{ id = "master", who = "hob", name = "The old Master", at = { -8.3, 84.45 }, up = 0.4, face = { 2, 90.3 }, act = "sit", anim = "sitdoze", stay = true, mood = "kind",
		lines = { "I'm not asleep. I am looking at the inside of my eyelids. There's good grain in them.", "Is it the annual dinner? No? Then I have missed it again. Or it's early." } },
	{ id = "sweep", who = "rafe", name = "The apprentice", at = { -19, 14 }, to = { -19, 40 }, face = { -19, 40 }, act = "sweep", anim = "sweep", hold = "broom", mood = "jolly",
		lines = { "Fifteen years of dust. I've found four buttons, a wig and a letter to somebody's aunt.", "He says when the floor's done he'll show me how to hold a knife. I've done the floor twice." } },
	{ id = "buyer", who = "granny", name = "A lady from the coach", at = { -24.6, 10.7 }, face = { -29.4, 10.7 }, act = "stroll", anim = "peer", mood = "kind",
		along = { { -24.6, 5.2 }, { -24.6, 10.7 }, { -24.6, 16.2 }, { -24.6, 21.7 }, { -24.6, 27.2 }, { -24.6, 32.7 } },
		lines = { "Which is yours, dear? No, don't tell me. I'll know it by how you stand next to it.", "I came in to get out of the rain, twenty years ago, and the door shut behind me. I've only just finished being cross." } },
	{ id = "maker_a", who = "enoch", name = "A maker from the hills", at = { 18.2, 40.4 }, face = { 21, 41.6 }, act = "argue", anim = "talk", hold = "wand", mood = "dry",
		lines = { "Ask this woman what colour this is. Go on. Ask her.", "Tell me honestly. Would you put whisker in yew? Would you do that to a yew?" } },
	{ id = "maker_b", who = "martha", name = "A maker from the coast", at = { 21, 41.6 }, face = { 18.2, 40.4 }, act = "argue", anim = "think", mood = "dry",
		lines = { "He sands across the grain. I'll say no more. He sands across the grain.", "We've been married thirty years. It is always about the handle." } },
}
-- what the two makers say to one another when somebody is near enough to overhear; line about line, a first
Folk.ROW = {
	{ "It pulls left.", "You pull left." }, { "That is not a crack, it's figure.", "Then the figure is getting longer." }, { "My father finished them in oil.", "Your father finished them in a fire." },
	{ "Hold it up to the light.", "I have held it up to the light. I liked it better before." }, { "Eleven inches.", "Ten and a half, and a great deal of confidence." },
}
function Folk.keep(players: number): number
	local n = 0
	for _, f in Folk.LIST do if f.stay or players < Folk.FULL then n += 1 end end
	return n
end
function Folk.line(i: number, heard: any): (string?, number?)
	for k, l in Folk.LIST[i].lines do if not (heard and heard[k]) then return l, k end end
	return nil, nil
end
return Folk
