--!nonstrict
-- THE THIRTEEN. Every shop window in Lantern Lane was once a wandmaker's; other people have moved in since. The old sign still hangs outside each, and under it whatever its maker left behind. Under every sign is a small lamp that nobody has lit for fifteen years:
-- whoever stops and looks lights it. Pure. Owner: day. Names and what is said of them: Story/Names.vanished (same order). Models: art/models/day_makers.mjs. Placed by world/lib/lane_makers. Server: server/Game (hook "maker"). Client: client/DayMakers
local V3 = Vector3.new
local Makers = {}
-- sign = what is painted on it; left = what they left, as one says it; x = along the lane, side = which row (-1: the row across from us, 1: our side)
Makers.LIST = {
	{ sign = "Glim & Daughter", left = "a tuning fork", x = -73.7, side = -1 },
	{ sign = "Ashlar", left = "a chisel", x = -64.6, side = -1 },
	{ sign = "Marrow", left = "a brass balance", x = -51.7, side = -1 },
	{ sign = "Sallow & Sallow", left = "one pair of spectacles", x = -38.1, side = -1 },
	{ sign = "The Bent Twig", left = "a bent twig", x = -20.1, side = -1 },
	{ sign = "Ffoulkes", left = "a pair of white gloves", x = -6.1, side = -1 },
	{ sign = "Greenhalgh", left = "a mallet", x = 8.6, side = -1 },
	{ sign = "Carraway", left = "a barrow bell", x = 22.8, side = -1 },
	{ sign = "Vane", left = "a key, and no lock", x = 62.6, side = -1 },
	{ sign = "Quince & Nephew", left = "a cat's collar", x = 74.1, side = -1 },
	{ sign = "The Penny Wand", left = "nine pennies on a string", x = 58.2, side = 1 },
	{ sign = "Thole", left = "a left glove", x = 86.3, side = 1 },
	{ sign = "Wick, Wands", left = "a wand, half carved", x = -79.8, side = 1 },
}
-- the last picture (server/DayDoors): where one stands under each sign, looking at the lamp in the middle of the Lane; free of walls, benches and barrows (measured on the built Lane)
Makers.STAND = { V3(-71.7, 0, -29.5), V3(-64.6, 0, -29.5), V3(-51.7, 0, -27.7), V3(-38.1, 0, -29.5), V3(-20.1, 0, -29.5), V3(-6.1, 0, -29.5), V3(8.6, 0, -29), V3(22.3, 0, -29.5), V3(60.1, 0, -29.5), V3(74.1, 0, -29.5), V3(58.2, 0, -9.6), V3(86.3, 0, -9.6), V3(-79.8, 0, -10.8) }
Makers.AMBROSE = CFrame.lookAt(V3(-25, 0, -20.5), V3(20, 0, -24)) -- his back to us, the twig in his hands: he looks down the whole row
Makers.FIRST = 6 -- the one straight across from our first pitch: the moth shows it on the first morning in town
Makers.GIFT = { customers = 1, patience = 0.25 } -- for good, when all thirteen burn (server/Economy effect)
Makers.ARM = 9.35 -- how high the iron arm is
function Makers.at(i: number): CFrame -- at the wall, looking out over the lane
	local m = Makers.LIST[i]
	return if m.side < 0 then CFrame.new(m.x, Makers.ARM, -32.95) * CFrame.Angles(0, math.pi, 0) else CFrame.new(m.x, Makers.ARM, -1.05)
end
Makers.LAMP = V3(0, -0.62, -3.25) -- the lamp, from there
Makers.LOOK = V3(0, -4.2, -2.2) -- where one looks: what hangs under the sign
function Makers.lit(flags: any): number
	local n = 0
	for i = 1, 13 do if flags and flags.makers and flags.makers["m" .. i] then n += 1 end end
	return n
end
return Makers
