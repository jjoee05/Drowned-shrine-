--!strict
-- THE FOURTEENTH SHIELD. When all thirteen shops of Lantern Lane burn again for somebody and he stands before the great hearth, the hall answers: the lamps sink, the fire leaps, the thirteen are called by name,
-- and the grey cloth on the chimney breast, which everybody has walked past, comes down by itself. Under it hangs a fourteenth shield: a lit lantern. It is for whoever lit them. Pure: times and shapes. Owner: day.
-- server/HallHonour says when (once in a save), client/HallHonour shows it to everybody in the hall, tools/tests/day_honour tests it.
local H = {}
H.NEAR = 30 -- studs from the hearth
H.STAY = 10 -- seconds he has to have stood there: first his thirteen take, one after the other (client/HallShields)
H.NAMES, H.EACH = 2.2, 0.74 -- the first name; from one to the next
H.N = 13
H.HUSH = H.NAMES + H.N * H.EACH + 0.5 -- nothing, for a breath
H.FALL = H.HUSH + 1.4 -- the cloth lets go
H.CARD = H.FALL + 1.5
H.END = H.CARD + 7
local clamp, exp, sin = math.clamp, math.exp, math.sin
local function ss(a: number, b: number, x: number): number local k = clamp((x - a) / (b - a), 0, 1) return k * k * (3 - 2 * k) end
-- whose name at time t, and how much of it is there
function H.name(t: number): (number?, number)
	local k = (t - H.NAMES) / H.EACH
	local i = math.floor(k) + 1
	if i < 1 or i > H.N then return nil, 0 end
	local u = k - (i - 1)
	return i, ss(0, 0.14, u) * (1 - ss(0.84, 1, u))
end
function H.dark(t: number): number -- 0 as always, 1 the lamps have sunk
	return ss(0, 1.8, t) * (1 - 0.95 * ss(H.FALL + 0.6, H.CARD + 2.5, t)) * (1 - ss(H.END - 1, H.END, t))
end
function H.fire(t: number): number -- how high the hearth stands: 1 as always
	local up = 0.45 * ss(0.4, 2, t) * (1 - ss(H.HUSH - 0.4, H.HUSH + 0.3, t)) -- it leaps, and in the hush it nearly goes out
	local low = 0.45 * ss(H.HUSH - 0.3, H.HUSH + 0.4, t) * (1 - ss(H.FALL + 0.3, H.FALL + 0.8, t))
	local roar = 0.6 * ss(H.FALL + 0.5, H.FALL + 1.2, t) * (1 - ss(H.END - 3, H.END, t))
	return 1 + up - low + roar
end
-- the cloth, s seconds after it lets go: down (studs), turn about its left nail (radians), how thin it has gone. floor = how far down the hearth stone is
function H.cloth(s: number, floor: number): (number, number, number)
	if s <= 0 then return 0, 0, 0 end
	local swing = -0.95 * ss(0, 0.5, s) + 0.5 * ss(0.5, 1.3, s)
	local f = math.max(0, s - 0.42)
	return math.min(floor, 15 * f * f), swing, ss(1.5, 2.6, s)
end
function H.flare(t: number): number -- the fourteenth, when it is seen
	local s = t - (H.FALL + 0.55)
	return if s <= 0 then 0 else exp(-s * 0.9) * math.min(1, s * 6)
end
function H.card(t: number): number return ss(H.CARD, H.CARD + 0.7, t) * (1 - ss(H.END - 1.2, H.END - 0.2, t)) end
-- where the eye of the one it is for stands: from the rug, slowly nearer and up. back = studs before the shield, up = studs below it
function H.eye(t: number): (number, number)
	local k = ss(0, H.FALL, t)
	return 24 - 7 * k - 2.5 * ss(H.FALL, H.CARD + 2, t) + 0.05 * sin(t * 0.7), 9.5 - 3.5 * k
end
return H
