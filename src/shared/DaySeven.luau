--!nonstrict
-- SEVEN CORES: what the whole game is about, in one place that everybody counts from. Seven old legends, one sliver of each for the Inspector's case. Pure. Owner: day. Test: tools/tests/away_day
--   Seven.ORDER   Seven.won(flags) → { ids }      Seven.laid(flags) → how many lie in his case      Seven.due(flags) → the id he has not got yet of those we have won, or nil
--   Seven.next(flags, stage) → { id, n, title } the legend to go for next, or nil      Seven.line(flags) → "Cores for the Inspector: 2 of 7"      Seven.word(id, n) → what he says when it lies there
local Seven = { ORDER = { "oak", "wood", "bridge", "glade", "church", "cliffs", "dragon" } }
Seven.CHAPTER = { oak = 1, wood = 2, bridge = 2, glade = 3, church = 4, cliffs = 5, dragon = 6 }
Seven.TITLE = { oak = "The Falling Oak", wood = "The Walking Wood", bridge = "The Bridge Troll", glade = "The Unicorn", church = "The Drowned Bell", cliffs = "The Last Ember", dragon = "The Dragon" }
-- the card of every chapter (client/DayChapter): its name, and one line that asks a question
Seven.CARD = {
	{ "The Cart", "Fifteen years without one wandmaker. Then you." },
	{ "The Wagon", "Something you made comes back in the wrong hands." },
	{ "A Door of Our Own", "Thirteen dead shops. One of them was a friend's." },
	{ "The Proper Shop", "Somebody is keeping a list." },
	{ "Two Floors", "One hand has signed everything." },
	{ "The Emporium", "One hollow left. Who is it for?" },
}
-- and the card when we come home from one of the seven (client/DayChapter): what is right again because we went
Seven.DONE = {
	oak = "It can lie down at last. The first of seven.", wood = "The trees stand still again, and know where they are.", bridge = "Somebody talked to him. Nobody had, for fifteen years.",
	glade = "She went home by herself, and did not look afraid.", church = "The village can hear its bell again.", cliffs = "It burns. It will go on burning.", dragon = "That was the last of them. So why is he smiling?",
}
Seven.SHOWN, Seven.LONG = 4.95, 11 -- seconds until the case is turned to us, and until it is put away
local function has(flags, id): boolean local m = flags and flags.missions and flags.missions[id] return m ~= nil and (m.n or 0) > 0 end
function Seven.won(flags: any): { string }
	local l = {}
	for _, id in Seven.ORDER do if has(flags, id) then table.insert(l, id) end end
	return l
end
function Seven.laid(flags: any): number
	local n = 0
	for _, id in Seven.ORDER do if flags and flags.seven and flags.seven[id] then n += 1 end end
	return n
end
function Seven.due(flags: any): string?
	for _, id in Seven.ORDER do if has(flags, id) and not (flags.seven and flags.seven[id]) then return id end end
	return nil
end
function Seven.next(flags: any, stage: number): any
	for _, id in Seven.ORDER do if not has(flags, id) then return if Seven.CHAPTER[id] <= stage then { id = id, n = #Seven.won(flags) + 1, title = Seven.TITLE[id] } else nil end end
	return nil
end
function Seven.line(flags: any): string return `Cores for the Inspector: {Seven.laid(flags)} of 7` end
-- by how many lie there he is pleased, then eager, then not quite kind. By the fifth nobody should want to hear the next one
local WORD = {
	oak = "The oak. It has waited ninety years to be useful.", wood = "The heart of the wood. Feel that? It is still walking.", bridge = "A troll's whisker. He used to give those away.",
	glade = "From her? She let you come so near.", church = "It does not ring any more. Listen. No. You see?", cliffs = "The last one. There will not be another.", dragon = "Seven.",
}
local LEFT = { "Seven hollows. Seven old legends. Bring me a sliver of each, and the Guild pays.", "Five to go. Do take care of yourself.", "Four more. You are quicker than the others were.", "Three more. I find I am sleeping badly.", "Two. Nobody has ever brought me five.", "One more. Then you may rest. Then everyone may." }
-- an evening with nothing new: he opens it and looks. What he says of the empty ones
local STILL = { "One. It looks lonely, don't you think?", "Two. I open it more often than I need to.", "Three. The others can hear them, I believe.", "Four. I find I have stopped sleeping. It is very restful.", "Five. Please don't stop now.", "Six. You will bring me the last one. You are far too kind not to." }
Seven.TOMORROW = "Six, and you have the seventh. I shall not ask you for it. I shall come tomorrow, and queue, like anybody."
-- the same evening again: he has said that already
local AGAIN = { "As before. I do not mind waiting. I have had practice.", "Nothing new. No, no. I only like to look.", "The same as yesterday. You have been busy with the living. It is natural.", "No? Another night, then. They are not going anywhere. Nor am I." }
function Seven.still(n: number, before: number?): string -- before = how many evenings he has already looked at just so many
	if (before or 0) > 0 then return AGAIN[((before :: number) - 1) % #AGAIN + 1] end
	return STILL[math.clamp(n, 1, 6)]
end
function Seven.word(id: string, n: number): string return if n == 1 then LEFT[1] elseif LEFT[n] then `{WORD[id] or ""} {LEFT[n]}` else WORD[id] or "" end
return Seven
