--!nocheck
-- THE WAGON IN TOWN: the rung after the forest road (Jamie, 28 Dec 18:59: "then move to the town then have one in the town with the chariot then move to buildings"). Owner: old PM chat.
-- The same plot as world/Shop1 (the shut shop behind, the yard, the west wall): the wagon stands on the pavement where the handcart stood. Not in Items.stages yet: seen in our preview only.
local S = require("./lib/shop_lib")
local F = require("./lib/shop_front")
return function(Kit)
	S.init(Kit)
	local kit = Kit.new("ShopWagon", 3)
	local V, CF, A = Kit.V, Kit.CF, Kit.A
	-- the shut shop the wagon stands in front of: a real house of the lane (S.house, made real by Town.real below), dark, its door and bay boarded up these fifteen years.
	-- Not F.tiny: that front is a cartoon (a bulging arch, giant books, crystals) and Jamie wants everything real (28 Dec 21:41)
	S.house(kit, CF(0, 0, 0), { corb = 2, w = 29.4, gh = 12, d = 11, roof = "side", tiles = 2, plaster = "#b5a27c", timber = "#3f3530", pitch = 50,
		floors = { { h = 8.5, wins = 4, kind = "a", out = 1.3 }, { h = 7, wins = 3, kind = "b", out = 1.0 } }, dormers = { -6, 6 }, chimneys = { { 5, 7, 5, 9, false } },
		ground = function(b, tm)
			S.bay(kit, b * CF(6.8, 0, 0), 9.6, 9.4, { paint = "#3d4a44", timber = tm })
			S.door(kit, b * CF(-3.2, 0, 0), { paint = "#3d4a44", timber = tm })
			S.fascia(kit, b * CF(0, 10.95, -0.5), 24, "A. Wick — Wands", { back = "#2f3a36" })
			for _, q in { { 6.8, 3.2, 7, 9.8, -2.5 }, { 6.8, 5.6, -5, 9.8, -2.5 }, { 6.8, 7.6, 3, 9.8, -2.5 }, { -3.2, 3.0, -6, 4.8, -0.75 }, { -3.2, 5.4, 8, 4.8, -0.75 } } do
				kit:box(b * CF(q[1], q[2], q[5]) * A(0, 0, q[3]), V(q[4], 0.7, 0.14), "Wood", "#7a6248", { collide = false })
			end
		end })
	-- the neighbour to the east: a real bookseller's, lit (in place of F.yard)
	S.house(kit, CF(30, 0, 0), { corb = 2, w = 29.4, gh = 12, d = 11, roof = "gable", tiles = 3, plaster = "#c2a27c",
		floors = { { h = 8.5, wins = 4, kind = "d", out = 1.4, lit = true }, { h = 7, wins = 2, kind = "a", out = 1.1 } }, chimneys = { { -5, 7, 3, 9, true } },
		ground = function(b, tm)
			S.bay(kit, b * CF(-5, 0, 0), 9.6, 9.4, { paint = "#5a2f3a", goods = "papers", timber = tm })
			S.door(kit, b * CF(4.4, 0, 0), { paint = "#5a2f3a", timber = tm })
			S.fascia(kit, b * CF(0, 10.95, -0.5), 22, "Spells, Bound & Loose", { back = "#3a1f28" })
		end })
	-- and to the west: a real haberdasher's (in place of F.west's stack of giant books)
	S.house(kit, CF(-30, 0, 0), { corb = 2, w = 29.4, gh = 12, d = 11, gmat = "Brick", gcol = "#86594a", roof = "side", tiles = 2, side = { -1 }, plaster = "#c9b183", pitch = 50,
		floors = { { h = 8.5, wins = 4, kind = "a", out = 1.4, lit = true }, { h = 7.5, wins = 3, kind = "b", out = 1.1 } }, dormers = { -6, 6 }, chimneys = { { 0, 7, 5, 9, true } },
		ground = function(b, tm)
			S.bay(kit, b * CF(5.6, 0, 0), 9.6, 9.4, { paint = "#33466e", timber = tm })
			S.door(kit, b * CF(-3, 0, 0), { paint = "#33466e", timber = tm })
			S.fascia(kit, b * CF(0, 10.95, -0.5), 22, "Buttons, Braid & Notions", { back = "#27395c" })
		end })
	kit:box(CF(-25, -0.55, 25), V(40, 1, 50), "Ground", "#4a4030")
	local T = CF(-2.5, 0, -5.1)
	require("./lib/wagon_pitch")(kit, Kit, T)
	for _, e in { -1, 1 } do for _, z in { -2.62, 2.62 } do kit:wedge(T * CF(e * 4.3 + 0.9, 0.16, z), V(0.5, 0.32, 0.6), "Wood", "#c9b08f", { collide = false, skin = "beam" }) end end -- chocks: the lane slopes
	kit:prop("real_barrel", T * CF(-7.6, 0, -1.2) * A(0, 60, 0), nil, 0.9) kit:prop("real_crate", T * CF(-8.2, 0, 1.4) * A(0, 80, 0)) kit:prop("real_sack", T * CF(-7.3, 0, 0.6) * A(0, 130, 0), nil, 0.9)
	kit:prop("real_bucket", T * CF(7.2, 0, -2.2) * A(0, 50, 0), nil, 0.85) kit:prop("real_basket", T * CF(-6.6, 0, -2.6) * A(0, 20, 0), nil, 1.3)
	require("./lib/town").real(kit, Kit, { lane = false }) -- the shut shop behind wears real timber, stone and tiles (ground chat's world/lib/town.luau)
	kit:marker("Cart", T) kit:marker("Arrive1", T * CF(0, 3, -9) * A(0, 180, 0))
	return kit.model
end
