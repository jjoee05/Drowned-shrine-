--!nonstrict
-- THE UNMAKING: the last night, inside the emporium. Night.finale() runs it with home = true and wants { success }. Owner: finale.
-- 1 the last queue (_finale_siege) → 2 who comes to help (_finale_allies) → 3 the duel in three skills (_finale_duel) → the gesture. Then one breath before the cough we stop:
--   Story/Dialogue.ending begins with that cough, so nothing here may give it away.
-- Reads flags: allies.{wood,troll,serpent,dragon,unicorn,phoenix} = "kind"|"wronged"|nil, hollowWand (he was served: he fights with it), firstWand (the twig), dragonHunt.last, finaleReached.
-- Writes flags: finaleReached (1 siege, 2 hall: the next try skips the first queue), finaleGesture = "give"|"point"|"ask", finaleNight = { sheltered, mistakes, came }.
local Kit = require("./_kit")
local H = require("./_finale_kit")
local Siege = require("./_finale_siege")
local Duel = require("./_finale_duel")
local Shared = game:GetService("ReplicatedStorage").Shared
Kit.Lines.text.finale = require("./_finale_words")

local function note(M)
	local d = M.data
	local n = 0
	for _, c in d.inside or {} do if not c.bad then n += 1 end end
	M:flag("finaleNight", { sheltered = n, mistakes = d.mistakes or 0, came = d.came or {} })
end
local function play(M)
	local d = M.data
	local easy = M.ctx.mercy or 0
	d.voices = 40 + easy * 8
	local again = (M.flags.finaleReached or 0) >= 2
	M:flag("finaleReached", math.max(1, M.flags.finaleReached or 0))
	local door, till = M:marker("Door"), M:marker("Till")
	local ok, Looks = pcall(require, Shared.Looks)
	local amb = M:marker("AmbroseSpot")
	d.ambrose = H.person(M, "ambrose", "customer", amb, { Look = ok and Looks.ambrose or nil, Mood = "warm" })
	local by = M:ground(door.Position:Lerp(till.Position, 0.35) + Vector3.new(-1.5, 0, 1.5))
	d.brack = H.person(M, "brack", "brack", H.facing(by, door.Position), { Mood = "jolly" })
	M:goal("listen")
	M:keep("fin_begin", { door = door.Position })
	H.bars(M)
	M:toast("hush1", "info")
	M:wait(2.2)
	H.film(M, "LampsOut", { seconds = 4, at = door.Position + Vector3.new(0, 5, 0), title = M:line("open_title"), text = M:line(if again then "again_text" else "open_text") })
	M:say("brack", if again then "brack_door2" else "brack_door", { actor = d.brack, mood = "gentle", wait = if again then 0.5 else 0.85 })
	Siege.run(M)
	note(M)
	Duel.run(M)
	note(M)
	return M.prize
end
local function finish(M, why)
	note(M)
	if why == "down" then M:toast("lost_down", "bad") elseif why == "time" then M:toast("lost_time", "bad") end
	return { success = false, materials = {} }
end
return Kit.mission({ id = "finale", area = "Shop6", minutes = 14, again = 3, play = play, finish = finish })
