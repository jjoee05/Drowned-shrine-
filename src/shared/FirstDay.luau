--!nonstrict
-- WHAT IS ON THE SCREEN ON THE VERY FIRST DAY: nothing before its turn (the tutorial, 2 Jan 2027). Pure. Owner: hands. State.tut is server/Game's: come, asked, made, sold, asked, made, cart, spell, night, nil from day two on.
--   FirstDay.shows(data) → { purse, saving, dial, book, tricks }       book = the journal and the map, tricks = tossing and holding up the wand
local F = {}
local LATE = { sold = true, cart = true, spell = true, night = true }
-- a new game stands on the road some seconds before the server says "come": it is the first morning all the same, or dial and purse would flash up and go
function F.tut(d)
	if type(d) ~= "table" then return nil end
	return d.tut or (if d.day == 1 and d.phase == "Dawn" then "come" else nil)
end
function F.shows(d)
	local t = F.tut(d)
	local moved = d and d.flags and d.flags.movedDay -- the evening we move in and the whole day after it: the place is enough
	if t == nil then return { purse = true, saving = not (moved and (d.day or 0) <= moved + 1), dial = true, book = true, tricks = true } end
	local money = LATE[t] == true or (d.coins or 0) > 0 -- from the first coin on, and never away again
	return { purse = money, saving = money and t ~= "asked" and t ~= "made" or t == "cart", dial = t == "night", book = false, tricks = t == "night" }
end
-- the first steps: how far he has looked round and walked → which lesson now: "look", "walk" or nil. turned in radians, gone in studs
F.TURN, F.GO = 0.7, 7
function F.step(d, turned, gone)
	if F.tut(d) ~= "come" then return nil end
	if gone >= F.GO * 2.5 then return nil end -- he knows
	if turned < F.TURN then return "look" end
	return if gone < F.GO then "walk" else nil
end
return F
