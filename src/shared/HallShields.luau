--!nonstrict
-- THE THIRTEEN SHIELDS over the hall's hearth: whose are lit for whom, and how they take. Pure. Owner: front. Order: Shared/DayMakers.LIST. Shown by client/HallShields; shields by day (world/Area_hall), lamps art/models/hall_lamps.mjs.
--   Shields.word(flags) → "0100000000001"      the server puts this on each player in the hall: player:SetAttribute("Makers", Shields.word(save.flags))
--   Shields.read(word or nil, flags) → { [1..13] = boolean }, count      the word wins; without one this screen's own State.flags
--   Shields.take(t) → light 0..1, flare 0..1      one shield, t seconds after its lamp catches
local Shields = {}
Shields.N = 13
Shields.WAIT, Shields.EACH, Shields.LAST = 1.2, 0.42, 1.1 -- after one has come near; between two; the thirteenth takes its time
function Shields.word(flags: any): string
	local m, s = type(flags) == "table" and type(flags.makers) == "table" and flags.makers or {}, ""
	for i = 1, Shields.N do s ..= if m["m" .. i] then "1" else "0" end
	return s
end
function Shields.read(word: any, flags: any)
	local w = if type(word) == "string" and #word == Shields.N then word else Shields.word(flags)
	local l, n = {}, 0
	for i = 1, Shields.N do
		l[i] = string.sub(w, i, i) == "1"
		if l[i] then n += 1 end
	end
	return l, n
end
function Shields.take(t: number): (number, number)
	if t <= 0 then return 0, 0 end
	local k = math.clamp(t / 1.3, 0, 1)
	return k * k * (3 - 2 * k), math.exp(-t * 3.2) * math.min(1, t * 14)
end
return Shields
