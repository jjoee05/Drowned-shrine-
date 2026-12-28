--!nocheck
-- Lantern Lane, Crookwick. Runs along X (z -34..0), our plot is the gap x -45..45 on the north side (filled by the current Shop map).
-- West: the Guildhall and its clock tower (Hollow comes from there). East: the bridge house, the Lantern Gate and the dark woods (night jobs).
-- Tags: LitWindow (Pane parts, attribute Lit), Smoke (emitters). Lights are named StreetLight / ShopLight.
local P = require("./lib/shop_plan")
local S = require("./lib/shop_lib")
return function(Kit)
	S.init(Kit)
	local kit = Kit.new("Street", 11)
	local V, CF, A, r, pick, C, NC = Kit.V, Kit.CF, Kit.A, kit.r, kit.pick, S.C, S.NC
	local function box(...) return kit:box(...) end
	local OPP, OUR = -34, 0
	local function opp(x) return CF(x, 0, OPP) * A(0, 180, 0) end
	local function our(x) return CF(x, 0, OUR) end

	------------------------------------------------ ground
	box(CF(0, -1.6, 20), V(330, 2, 190), "Ground", "#3f3529")
	for i = 0, 15 do
		for j = 0, 2 do
			box(CF(-94 + i * 12.5 + 6.25 - 6.25, -0.5 + r(-0.03, 0.03), -26 + j * 5.65), V(12.5, 1, 5.65), "Cobblestone", pick({ "#7a7268", "#6e675f", "#837a6d", "#69645f" }), { vary = 0.05 })
		end
	end
	for _, z in { -10.9, -29.4 } do -- gutters: dark wet channel, kerb stones on both sides
		box(CF(0, -0.62, z), V(200, 1, 1.1), "Slate", "#2f3238", { refl = 0.06 })
		local x = -99
		while x < 99 do
			local l = r(2.6, 4.4)
			local s = z > -20 and 1 or -1
			box(CF(x + l / 2, -0.36, z + s * 0.95), V(l - 0.1, 0.95, 0.85), "Limestone", pick({ "#988e7e", "#8a8173", "#a0937f" }), { tilt = 0.8, vary = 0.05 })
			x += l
		end
	end
	for _, b in { { -9.55, 0, 3 }, { -34, -30.8, 1 } } do -- flagged pavements
		local rows = b[3]
		local d = (b[2] - b[1]) / rows
		for j = 0, rows - 1 do
			local x = -99 + r(0, 2)
			while x < 99 do
				local l = r(3.6, 7.5)
				box(CF(x + l / 2, -0.5 + r(-0.02, 0.03), b[1] + (j + 0.5) * d), V(l - 0.08, 1, d - 0.08), "Slate", pick({ "#8d8576", "#7f786c", "#978d7b", "#86796a" }), { vary = 0.05, shadow = false })
				x += l
			end
		end
	end
	for _, q in { { -20, -22, 6, 3.4 }, { 14, -26, 4.6, 2.6 }, { 38, -17, 7, 3 }, { -55, -20, 5.4, 3 }, { 62, -24, 5, 2.8 }, { 3, -13.4, 3.4, 1.8 } } do
		local p = kit:post(CF(q[1], 0.035, q[2]) * A(0, r(0, 60), 0), 1, 0.05, "Glass", "#30343d", { refl = 0.3, trans = 0.25, collide = false, shadow = false })
		p.Size = V(0.05, q[3], q[4])
	end
	for _, x in { -36, 21, 58 } do box(CF(x, -0.06, -10.9), V(2.2, 0.12, 1), "CorrodedMetal", "#3a3431", NC) for i = -3, 3 do box(CF(x + i * 0.3, 0.02, -10.9), V(0.1, 0.08, 0.95), "Metal", "#1c1918", NC) end end

	------------------------------------------------ the opposite row (what the shop looks at)
	S.house(kit, opp(-83), { w = 19, gh = 11, roof = "gable", tiles = 1, side = { -1 }, lit = true, plaster = "#c2a27c",
		floors = { { h = 8.5, wins = 3, kind = "d", out = 1.4 }, { h = 7, wins = 2, kind = "a", out = 1.1 } }, chimneys = { { 5, 7, 3, 9, true } },
		ground = function(b, tm)
			S.bay(kit, b * CF(-3.2, 0, 0), 10.5, 9, { paint = "#7a2f2c", goods = "meat", timber = tm })
			S.door(kit, b * CF(6, 0, 0), { simple = true, paint = "#7a2f2c", timber = tm })
			S.hang(kit, b * CF(9.2, 14, -1.3), "GRISTLE", {})
			kit:text(b * CF(-3.2, 10.2, -0.5), V(11, 1.2, 0.2), "Gristle & Daughters · Butchers, Mostly", { back = "#6a2826" })
		end })
	S.house(kit, opp(-66.6), { w = 13.4, gh = 10.5, roof = "side", tiles = 2, plaster = "#d6bf90", crook = 1.6,
		floors = { { h = 7.5, wins = 2, kind = "c", out = 1.2 }, { h = 7.5, wins = 2, kind = "a", out = 1.3, boxes = 0.6 }, { h = 6.5, wins = 1, kind = "b", out = 1 } }, dormers = {}, chimneys = { { -4, 6, 4, 8 } },
		ground = function(b, tm)
			S.bay(kit, b * CF(2.4, 0, 0), 7.4, 8.6, { paint = "#c08a35", goods = "cloth", timber = tm })
			S.door(kit, b * CF(-4, 0, 0), { simple = true, paint = "#8a5a2a", timber = tm })
			kit:text(b * CF(0, 9.75, -0.45), V(12, 1.1, 0.2), "Odd Socks Bought Singly", { back = "#7a5522" })
		end })
	S.house(kit, opp(-48.7), { w = 21.6, gh = 11.5, d = 10, roof = "side", tiles = 3, side = { -1 }, plaster = "#cdb48c", pitch = 54, -- the inn
		floors = { { h = 8.5, wins = 4, kind = "d", out = 1.8, lit = true }, { h = 7.5, wins = 3, kind = "a", out = 1.2 } }, dormers = { -5.5, 5.5 }, chimneys = { { -8, 6, 4, 10, true }, { 8.5, 6, 5, 8 } },
		ground = function(b, tm)
			S.door(kit, b * CF(0, 0, 0), { paint = "#3d5f78", timber = tm, hood = "#5a4238" })
			for _, s in { -1, 1 } do
				S.bay(kit, b * CF(s * 7.1, 0, 0), 6.4, 9, { paint = "#3d5f78", goods = "bottles", timber = tm, glow = "#b87636", dp = 1.8 })
				S.wallLantern(kit, b * CF(s * 3.5, 10.6, -0.3), { light = false })
			end
			S.hang(kit, b * CF(9.9, 15.6, -1.8), "The Third Elbow", { len = 4.4, back = "#2e4a5e", color = "#ecd193" })
			kit:prop("barrel", b * CF(3.9, 0, -3.4)) kit:prop("barrel", b * CF(-3.6, 0, -2.7)) kit:prop("mug", b * CF(3.8, 2.9, -3.5)) kit:prop("mug", b * CF(-3.4, 2.9, -2.8)) kit:prop("cheese_plate", b * CF(-3.9, 2.9, -2.9), nil, 0.8)
			kit:prop("bench_street", b * CF(7, 0, -3.6) * A(0, 0, 0), { colors = { paint = "#5a3d2a" } })
		end })
	-- Smothers' Passage, the side alley x -37.8 .. -31.4: narrows, climbs, turns away behind a gate
	do
		local a = opp(-34.6)
		box(a * CF(0, -0.4, 12), V(6.6, 1, 24), "Cobblestone", "#6a645d")
		for i = 0, 5 do box(a * CF(0, 0.2 + i * 0.5, 13 + i * 1.4), V(6.6, 1, 1.5), "Slate", "#857c6e", { tilt = 0.4 }) end
		box(a * CF(0, 3, 26), V(9, 1, 12), "Cobblestone", "#5f5a54")
		box(a * CF(-3.6, 14, 16), V(0.8, 28, 13), "Brick", "#7a5a48") box(a * CF(3.6, 14, 16), V(0.8, 28, 13), "Brick", "#71523f")
		box(a * CF(0, 14, 29), V(12, 28, 1), "Plaster", "#a38c62")
		S.win(kit, a * CF(-0.4, 16.5, 28.4), "a", { lit = true }) S.win(kit, a * CF(1.2, 9.6, 28.4), "c", { lit = true })
		for _, x in { -2.9, 2.9 } do box(a * CF(x, 14, 28.4), V(0.7, 24, 0.5), "Wood", "#4b3324", NC) end
		box(a * CF(0, 12.8, 28.4), V(6, 0.8, 0.5), "Wood", "#4b3324", NC)
		for i = -4, 4 do kit:post(a * CF(i * 0.7, 6.2, 22.4), 0.16, 5.6, "Metal", C.iron, { collide = false }) end
		box(a * CF(0, 7.8, 22.4), V(6.4, 0.24, 0.24), "Metal", C.iron) box(a * CF(0, 4.2, 22.4), V(6.4, 0.24, 0.24), "Metal", C.iron) kit:solid(a * CF(0, 7, 22.4), V(6.6, 8, 0.4))
		S.wallLantern(kit, a * CF(3.2, 11, 9) * A(0, 90, 0), { r = 18 })
		kit:prop("shop_washing", a * CF(0, 19.5, 6) , nil, 0.42) kit:prop("shop_washing", a * CF(0, 23, 12) * A(0, 0, 0), nil, 0.42)
		kit:prop("crate", a * CF(-2, 0, 9) * A(0, 20, 0)) kit:prop("barrel", a * CF(2, 0, 11)) kit:prop("broom", a * CF(-2.9, 0, 11) * A(0, 90, 8)) kit:prop("cat_sit", a * CF(-2, 2, 9), nil, 1)
		kit:text(a * CF(-3.3, 9, -0.3), V(0.1, 0.1, 0.1), "", {})
		S.frame(kit, a * CF(2.6, 9.4, -0.55), "Smothers' Passage", 3, 0.9)
		-- arch over the mouth
		S.beam(kit, (a * CF(-3.4, 12.4, 0.2)).Position, (a * CF(3.4, 12.4, 0.2)).Position, 1, 1.1, "Wood", "#4b3324")
		for _, s in { -1, 1 } do S.beam(kit, (a * CF(s * 3.3, 9.6, 0.2)).Position, (a * CF(s * 1.2, 12.1, 0.2)).Position, 0.5, 0.6, "Wood", "#4b3324", { collide = false }) end
	end
	S.house(kit, opp(-22.4), { corb = 2, w = 17.6, gh = 11, roof = "gable", tiles = 4, side = { 1 }, plaster = "#d8c6a0", crook = 1.4,
		floors = { { h = 8.5, wins = 2, kind = "b", out = 1.7, boxes = true, lit = true }, { h = 7.5, wins = 3, kind = "c", out = 1.2, wy = 4.3 } }, chimneys = { { -5, 7, 3, 9 } },
		ground = function(b, tm)
			S.bay(kit, b * CF(3.2, 0, 0), 9.6, 9, { paint = "#5a3a5e", goods = "hats", timber = tm })
			S.door(kit, b * CF(-5.2, 0, 0), { paint = "#5a3a5e", timber = tm, no = "17" })
			S.fascia(kit, b * CF(0, 10.15, -0.5), 15.4, "Thimble & Dread — Hems, Hats, Hexes", { back = "#4a2f4e" })
			S.hang(kit, b * CF(-8, 15.4, -1.7), "Hats", { len = 2.8, back = "#e0c690" })
		end })
	S.house(kit, opp(-2.6), { corb = 2, w = 21.4, gh = 11.5, d = 10, roof = "side", tiles = 1, plaster = "#c9b183", pitch = 52, -- directly opposite our stool: the apothecary
		floors = { { h = 9, wins = 3, kind = "a", out = 1.9, lit = true, style = "slant", boxes = 0.7 }, { h = 7.5, wins = 4, kind = "c", out = 1.2, wy = 4.3 } }, dormers = { 0 }, chimneys = { { 7.5, 7, 4, 10, true }, { -8, 6, 3, 8 } },
		ground = function(b, tm)
			S.door(kit, b * CF(0.4, 0, 0), { paint = "#2f5b45", timber = tm, hood = "#7a3f2e", no = "9" })
			S.bay(kit, b * CF(-6.4, 0, 0), 7.6, 9, { paint = "#2f5b45", goods = "bottles", timber = tm, glow = "#8d6a2a" })
			S.bay(kit, b * CF(7, 0, 0), 6.6, 9, { paint = "#2f5b45", goods = "bottles", timber = tm, glow = "#8d6a2a" })
			S.fascia(kit, b * CF(-6.4, 10.5, -0.5), 8, "M. Fenwick, Apothecary", { back = "#27493a" })
			S.fascia(kit, b * CF(7, 10.5, -0.5), 6.6, "Leeches Fresh Daily", { back = "#27493a" })
			for i, c in { "#4f9a6a", "#d08a2a", "#8a3a4a" } do local q = b * CF(-10.2, 14 - (i % 2) * 0.7, -2.5 - i * 1.05) kit:ball(q, 1, "Glass", c, { trans = 0.2, collide = false, shadow = false }) kit:post(q * CF(0, 0.9, 0), 0.06, 1.2, "Metal", C.iron, NC) end
			box(b * CF(-10.2, 15, -2.9), V(0.14, 0.14, 4.2), "Metal", C.iron, NC)
		end })
	S.house(kit, opp(15.6), { corb = 2, w = 14.8, gh = 11, roof = "gable", tiles = 2, plaster = "#b8a075", crook = 1.5, pitch = 58,
		floors = { { h = 8.5, wins = 2, kind = "a", out = 1.4, boxes = 0.4 }, { h = 8, wins = 2, kind = "d", out = 1.3, lit = true } }, chimneys = { { -4, 7, 4, 9 } },
		ground = function(b, tm)
			S.bay(kit, b * CF(-2.6, 0, 0), 8, 9, { paint = "#2f4468", goods = "clocks", timber = tm })
			S.door(kit, b * CF(4.4, 0, 0), { simple = true, paint = "#2f4468", timber = tm })
			S.fascia(kit, b * CF(0, 10.05, -0.5), 13, "Clocks Corrected", { back = "#27395c" })
			box(b * CF(6.6, 16.4, -2.6), V(0.2, 0.2, 3.6), "Metal", C.iron, NC)
			for _, s in { -1, 1 } do kit:prop("shop_clockface", b * CF(6.6 + s * 0.2, 14.6, -3.6) * A(0, -90 * s, 0), nil, 0.26) end
		end })
	-- Mother Tansy's nook, x 23.4 .. 45: the house stands on legs over a sunken corner with a board, a cauldron and a hut-stall
	S.house(kit, opp(34.2), { w = 21.4, gh = 12.5, d = 11, open = true, roof = "side", tiles = 4, plaster = "#a8976c", crook = 1.8, pitch = 56,
		floors = { { h = 8.5, wins = 3, kind = "d", out = 1.6 }, { h = 6.5, wins = 2, kind = "c", out = 0.9, wy = 3.6 } }, dormers = { -4 }, chimneys = { { 7, 7, 4, 9, true } },
		ground = function(b, tm)
			box(b * CF(0, 6.2, 11), V(21.4, 12.6, 0.8), "Rock", "#5d5a4c") box(b * CF(-10.9, 6.2, 5.5), V(0.8, 12.6, 11), "Brick", "#6b5140") box(b * CF(10.9, 6.2, 5.5), V(0.8, 12.6, 11), "Brick", "#6b5140")
			box(b * CF(0, 12.4, 5), V(21.4, 0.3, 12), "WoodPlanks", "#3f2e22") box(b * CF(0, -0.45, 5.5), V(21.4, 1, 11), "Cobblestone", "#5c5a4e")
			for i, x in { -10.2, -4.9, 5, 10.2 } do
				kit:post(b * CF(x, 6.2, 0.3) * A(r(-1.5, 1.5), 0, r(-2, 2)), 1.1, 12.6, "Wood", tm)
				if i < 4 then S.beam(kit, (b * CF(x, 9.6, 0.3)).Position, (b * CF(x + 2, 12.3, 0.3)).Position, 0.5, 0.6, "Wood", tm, { collide = false }) end
				if i > 1 then S.beam(kit, (b * CF(x, 9.6, 0.3)).Position, (b * CF(x - 2, 12.3, 0.3)).Position, 0.5, 0.6, "Wood", tm, { collide = false }) end
			end
			kit:prop("notice_board", CF(34, 0, -37.2) * A(0, 180, 0)) kit:solid(CF(34, 4, -37.2), V(7.4, 8, 0.7))
			kit:text(b * CF(0.2, 11.2, -0.5) * A(0, 0, 1.2), V(9, 1.7, 0.25), "Work After Dark — M. Tansy", { back = "#2f4a34", color = "#e3d9a0" })
			for _, x in { -2.8, 3.2 } do box(b * CF(x, 12.2, -0.5), V(0.08, 1.4, 0.08), "Metal", C.iron, NC) end
			-- cauldron, herbs, jars, hut stall
			local k = CF(40.6, 0, -38.4)
			kit:ball(k * CF(0, 1.7, 0), V(3.6, 3, 3.6), "CorrodedMetal", "#3a3a38", { collide = false }) kit:cyl(k * CF(0, 2.95, 0) * A(0, 0, 90), 3.1, 0.4, "Metal", "#2c2b2a", NC) kit:cyl(k * CF(0, 3.05, 0) * A(0, 0, 90), 2.7, 0.35, "Neon", "#4f8a4a", NC)
			for i = 0, 5 do kit:cyl(k * CF(0, 0.25, 0) * A(0, i * 60 + r(-9, 9), 0) * CF(0.9, 0, 0) * A(0, 0, 8), 0.45, 2, "Wood", "#4a3222", NC) end
			box(k * CF(0, 0.3, 0), V(1.6, 0.3, 1.6), "Neon", "#d2601e", NC) kit:light(k * CF(0, 3.9, 0.6), { color = "#a8d88a", brightness = 1, range = 14, name = "StreetLight" }) kit:light(k * CF(0, 0.7, 1.6), { color = "#ff8a3a", brightness = 0.8, range = 9, name = "StreetLight" })
			for i = -5, 5 do local c = CF(33.4 + i * 1.7, 11.9, -36 - (i % 3)) kit:post(c * CF(0, -0.7, 0), 0.05, 1.4, "Fabric", "#b9a072", NC) kit:ball(c * CF(0, -1.7, 0), V(0.6, 1.2, 0.6), "LeafyGrass", pick({ "#6d7a45", "#8a6a3a", "#4f6b4a", "#7a4a52" }), NC) end
			box(CF(27.6, 1.6, -38) * A(0, 14, 0), V(5, 3.2, 1.8), "WoodPlanks", "#5b4632") box(CF(27.6, 3.3, -38) * A(0, 14, 0), V(5.6, 0.3, 2.3), "Wood", "#7a5a3c")
			for i, n in { "jar_samples", "bottle_a", "jar_samples", "candle_cluster", "bottle_c" } do kit:prop(n, CF(27.6, 3.45, -38) * A(0, 14, 0) * CF(-2.2 + i * 0.8, 0, r(-0.4, 0.4)), { colors = { glass = pick({ "#5f8a55", "#8a7a35", "#6a4a7a" }) } }, 1.3) end
			kit:light(CF(28, 5, -36.5), { brightness = 0.8, range = 12, name = "StreetLight" })
			kit:prop("mushroom_cluster", CF(25, 0, -36), nil, 1) kit:prop("stool", CF(30.6, 0, -39.4)) kit:prop("basket", CF(43.6, 0, -35.8)) kit:prop("sack", CF(43.4, 0, -38), nil, 1.1) kit:prop("map_scroll", CF(28.8, 3.45, -37.4) * A(0, 30, 0)) kit:prop("crow", CF(31, 9, -37.2) * A(0, 170, 0))
			kit:prop("lantern_hang", CF(34, 12.2, -35.4)) kit:light(CF(34, 9.8, -34.6), { brightness = 1.3, range = 20, name = "StreetLight" })
		end })
	S.house(kit, opp(54.2), { corb = 2, w = 17.4, gh = 11, roof = "gable", tiles = 1, plaster = "#d6bf90",
		floors = { { h = 8, wins = 3, kind = "a", out = 1.5, lit = true }, { h = 7, wins = 2, kind = "b", out = 1.1, boxes = 0.5 } }, chimneys = { { 5, 7, 3, 9 } },
		ground = function(b, tm)
			S.bay(kit, b * CF(-3, 0, 0), 9.4, 9, { paint = "#8a6a2c", goods = "umbrellas", timber = tm })
			S.door(kit, b * CF(5.4, 0, 0), { simple = true, paint = "#6b4f22", timber = tm })
			S.fascia(kit, b * CF(0, 10.05, -0.5), 15.4, "Umbrellas Mended & Reassured", { back = "#5e4620" })
			kit:prop("umbrella_stand", b * CF(2.2, 0, -3))
		end })
	S.house(kit, opp(71.4), { corb = 2, w = 16.4, gh = 11, roof = "side", tiles = 3, plaster = "#cdb48c",
		floors = { { h = 8.5, wins = 2, kind = "d", out = 1.4, lit = true }, { h = 7, wins = 3, kind = "c", out = 1.1, wy = 4 } }, dormers = { 3 }, chimneys = { { -5.5, 6, 4, 10, true } },
		ground = function(b, tm)
			S.bay(kit, b * CF(2.6, 0, 0), 9.4, 9, { paint = "#a8552c", goods = "pies", timber = tm, glow = "#c07a34" })
			S.door(kit, b * CF(-5.4, 0, 0), { simple = true, paint = "#a8552c", timber = tm })
			S.fascia(kit, b * CF(0, 10.05, -0.5), 14.4, "Pettibone's Pies (Contents Vary)", { back = "#7a3c20" })
		end })

	------------------------------------------------ our side, beyond the plot
	S.house(kit, our(57.4), { corb = 2, w = 24.4, gh = 12, d = 11, gmat = "Brick", gcol = "#86594a", roof = "side", tiles = 2, side = { -1, 1 }, plaster = "#c9b183", pitch = 50, -- the newspaper
		floors = { { h = 8.5, wins = 4, kind = "a", out = 1.4, lit = true }, { h = 7.5, wins = 3, kind = "b", out = 1.1 } }, dormers = { -6, 6 }, chimneys = { { 0, 7, 5, 9, true } },
		ground = function(b, tm)
			S.bay(kit, b * CF(6.4, 0, 0), 9.6, 9.4, { paint = "#33466e", goods = "papers", timber = tm })
			S.door(kit, b * CF(-1.6, 0, 0), { paint = "#33466e", timber = tm, hood = "#504e58" })
			S.win(kit, b * CF(-8, 5.8, -0.05), "b", { lit = true })
			S.fascia(kit, b * CF(0, 10.95, -0.5), 21, "The Crookwick Candle — Mostly True Since 1604", { back = "#27395c" })
			for i = 0, 2 do kit:prop("newspaper_stack", b * CF(-10 + i * 1.8, 0, -1.4) * A(0, r(-20, 20), 0), nil, 1.2) end
		end })
	S.house(kit, our(78.6), { corb = 2, w = 16.6, gh = 11, roof = "gable", tiles = 3, plaster = "#b8a075",
		floors = { { h = 8, wins = 2, kind = "d", out = 1.5 }, { h = 7.5, wins = 2, kind = "a", out = 1.2, lit = true, boxes = 0.5 } }, chimneys = { { -4, 7, 3, 9 } },
		ground = function(b, tm)
			S.bay(kit, b * CF(2.8, 0, 0), 8.6, 9, { paint = "#5b4632", goods = "boots", timber = tm })
			S.door(kit, b * CF(-4.8, 0, 0), { simple = true, paint = "#7a4a2c", timber = tm })
			S.fascia(kit, b * CF(0, 10.05, -0.5), 14.4, "Hobnail · Boots With Opinions", { back = "#4a3222" })
		end })
	-- the Watch House, x -70 .. -46 (Constable Brack)
	S.house(kit, our(-58), { corb = 2, w = 23.6, gh = 13, d = 12, gmat = "Limestone", gcol = "#85807a", roof = "side", tiles = 2, side = { -1 }, plaster = "#b8a075", timber = "#3f3530",
		floors = { { h = 9, wins = 4, kind = "a", out = 1, lit = true } }, dormers = { 0 }, chimneys = { { -8, 6, 4, 9, true } },
		ground = function(b, tm)
			S.door(kit, b * CF(0, 0, -0.1), { paint = "#33466e", timber = "#2e2a2a", no = "1" })
			for _, x in { -8, 8 } do
				box(b * CF(x, 6, -0.05), V(4, 4.6, 0.1), "Neon", "#8d5a2a", NC)
				for i = -2, 2 do kit:post(b * CF(x + i * 0.8, 6, -0.4), 0.2, 4.8, "Metal", C.iron, NC) end
				box(b * CF(x, 3.5, -0.3), V(5, 0.5, 0.9), "Limestone", "#a09788") box(b * CF(x, 8.6, -0.3), V(5, 0.7, 0.8), "Limestone", "#a09788")
			end
			S.fascia(kit, b * CF(0, 11.45, -0.5), 16, "THE WATCH — Knock Honestly", { back = "#2a3350" })
			for _, s in { -1, 1 } do -- blue lamps
				local p = b * CF(s * 3.9, 9, -1)
				box(p * CF(0, 0, 0.4), V(0.2, 0.2, 1.4), "Metal", C.iron, NC) box(p * CF(0, 0.6, 0), V(1, 1.3, 1), "Glass", "#5f8adf", { trans = 0.35, collide = false, shadow = false }) box(p * CF(0, 0.6, 0), V(0.4, 0.8, 0.4), "Neon", "#9fc0ff", NC) box(p * CF(0, 1.4, 0), V(1.3, 0.3, 1.3), "Metal", C.iron, NC)
				kit:light(p * CF(0, 0.4, -0.8), { color = "#8fb0ff", brightness = 0.8, range = 13, name = "StreetLight" })
			end
			S.frame(kit, b * CF(4.9, 5.4, -0.2), "WANTED: whoever keeps taking the WANTED signs", 2, 2.8)
			kit:prop("bench_street", b * CF(-8, 0, -2), { colors = { paint = "#33466e" } }) kit:prop("barrel", b * CF(10.6, 0, -1.8))
			-- stocks
			local s = b * CF(8.4, 0, -3.4) for _, x in { -2, 2 } do box(s * CF(x, 2, 0), V(0.5, 4, 0.6), "Wood", tm) end box(s * CF(0, 3.3, 0), V(4.4, 1.5, 0.35), "Wood", "#6b4a32") for _, x in { -1.2, 0, 1.2 } do kit:cyl(s * CF(x, 3.3, 0) * A(0, 90, 0), x == 0 and 0.8 or 0.45, 0.42, "Wood", "#17100c", NC) end
		end })
	S.house(kit, our(-81.6), { corb = 2, w = 22.8, gh = 11, roof = "gable", tiles = 4, plaster = "#c2a27c", pitch = 48,
		floors = { { h = 8.5, wins = 3, kind = "b", out = 1.6 }, { h = 8, wins = 3, kind = "a", out = 1.2 } }, chimneys = { { 7, 8, 3, 9 } },
		ground = function(b, tm)
			S.bay(kit, b * CF(-4.6, 0, 0), 11, 9, { paint = "#4a4a52", goods = "papers", timber = tm, glow = "#6e4a24" })
			S.door(kit, b * CF(6.4, 0, 0), { simple = true, paint = "#3a3a42", timber = tm })
			S.fascia(kit, b * CF(0, 10.05, -0.5), 20, "Quillfeather · Fine Papers, Seals & Signatures", { back = "#34343c" })
		end })

	------------------------------------------------ west end: the Guildhall and the clock tower
	do
		local g = CF(-99, 0, -17) * A(0, -90, 0) -- front looks to +X
		box(g * CF(0, 13, 8), V(44, 27, 15), "Limestone", "#8f8778")
		for i = 0, 3 do box(g * CF(0, 0.3 + i * 0.6 - 0.3, -4.5 + i * 1.2), V(17 - i * 1.4, 0.6, 9.6 - i * 2.4), "Limestone", "#a59c8b") end
		for _, x in { -21, -13.4, -6, 6, 13.4, 21 } do box(g * CF(x, 13, 0.2), V(1.6, 26, 1.6), "Limestone", "#a59c8b") box(g * CF(x, 26, 0), V(2.4, 1.4, 2.4), "Limestone", "#b0a694") box(g * CF(x, 1.4, 0), V(2.3, 2.8, 2.2), "Limestone", "#7d7568") end
		for _, y in { 12.6, 25.4 } do box(g * CF(0, y, 0), V(44.5, 1, 1.6), "Limestone", "#a59c8b") end
		box(g * CF(0, 7.6, 0.35), V(8, 11, 0.5), "Wood", "#4a3222") for _, s in { -1, 1 } do for i = 0, 2 do box(g * CF(s * 2, 4.4 + i * 3.1, 0.02), V(3.2, 2.6, 0.2), "Wood", "#6b4830", NC) end kit:ball(g * CF(s * 0.5, 6.4, -0.25), 0.55, "Metal", C.brass, NC) box(g * CF(s * 4.5, 7.6, 0), V(1.1, 11.4, 1.2), "Limestone", "#a59c8b") end
		box(g * CF(0, 13.6, 0), V(10.4, 1.4, 1.6), "Limestone", "#a59c8b")
		kit:text(g * CF(0, 15.4, -0.75), V(19, 1.9, 0.3), "GUILD OF WANDMAKERS · CROOKWICK", { back = "#8f8778", color = "#2f2a24", mat = "Limestone", font = "Garamond" })
		-- the hall is shut: chained door, pale rectangle where a brass plate was (nobody has mentioned this to Inspector Hollow)
		S.beam(kit, (g * CF(-2, 7.4, -0.5)).Position, (g * CF(2.2, 5.6, -0.5)).Position, 0.24, 0.24, "Metal", "#4a4340", NC) S.beam(kit, (g * CF(-2, 5.4, -0.55)).Position, (g * CF(2.2, 7.6, -0.55)).Position, 0.24, 0.24, "Metal", "#4a4340", NC) box(g * CF(0, 6.5, -0.7), V(1, 1.2, 0.4), "CorrodedMetal", "#5a4a3a", NC)
		for _, x in { -17.2, -9.7, 9.7, 17.2 } do for _, y in { 6.6, 19 } do S.win(kit, g * CF(x, y, -0.05), "a", { lit = x == 17.2 and y == 19, curtain = false }) box(g * CF(x, y + 3, -0.2), V(5, 0.8, 0.9), "Limestone", "#a59c8b", NC) end end
		S.win(kit, g * CF(0, 19.6, -0.05), "b", { lit = false })
		for _, s in { -1, 1 } do kit:wedge(g * CF(s * 6, 28.6, 0.6) * A(0, -90 * s, 0), V(2, 5, 12), "Limestone", "#a59c8b") S.beam(kit, (g * CF(s * 12.4, 26.4, -0.4)).Position, (g * CF(0, 31.6, -0.4)).Position, 2.6, 0.8, "Limestone", "#b0a694") end
		kit:wedge(g * CF(0, 32, 5), V(44, 10, 9.5), "Slate", "#4d5158") kit:wedge(g * CF(0, 32, 13) * A(0, 180, 0), V(44, 10, 7), "Slate", "#4d5158")
		-- tower
		local t = g * CF(-9, 0, 9)
		box(t * CF(0, 34, 0), V(15, 68, 15), "Limestone", "#8a8274")
		for _, sx in { -1, 1 } do for _, sz in { -1, 1 } do box(t * CF(sx * 7.3, 40, sz * 7.3), V(2, 56, 2), "Limestone", "#a59c8b") kit:post(t * CF(sx * 7.3, 72, sz * 7.3), 1.8, 8, "Limestone", "#a59c8b") kit:ball(t * CF(sx * 7.3, 76.6, sz * 7.3), 1.6, "Metal", C.brass, NC) end end
		for _, y in { 44, 60, 68 } do box(t * CF(0, y, 0), V(17.2, 1.4, 17.2), "Limestone", "#a59c8b") end
		for _, a in { 0, 90, -90 } do local q = t * A(0, a, 0) kit:prop("shop_clockface", q * CF(0, 52, -7.6), nil, 0.98) for _, x in { -3.4, 0, 3.4 } do box(q * CF(x, 64, -7.5), V(2, 6, 0.3), "Neon", "#8a5a2c", NC) box(q * CF(x, 64, -7.7), V(0.25, 6, 0.2), "Metal", C.iron, NC) end end
		kit:light(t * CF(0, 52, -14), { color = "#ffd79a", brightness = 1.4, range = 34, name = "StreetLight" })
		for i, w in { 16, 12.4, 9, 6, 3.4 } do box(t * CF(0, 69 + i * 4 - 2, 0) * A(0, i * 1.5, 0), V(w, 4.4, w), "Slate", i % 2 == 0 and "#4d5158" or "#565b62", { collide = false }) end
		for _, a in { 0, 90, 180, 270 } do kit:wedge(t * A(0, a, 0) * CF(0, 73, -7.2), V(12, 8, 5), "Slate", "#454950", NC) end
		kit:prop("weather_vane", t * CF(0, 88.4, 0) * A(0, 30, 0), nil, 1.7)
		kit:prop("statue_founder", CF(-84.5, 0, -30.2) * A(0, -120, 0), nil, 0.95) kit:solid(CF(-84.5, 5, -30.2), V(4.6, 10, 4.6))
		S.frame(kit, g * CF(6.4 + 4, 10.6, -0.3), "CLOSED for the afternoon", 3, 1.4) -- fifteen years ago
		for _, z in { 4.7, -38.7 } do box(CF(-97, 14, z), V(6, 28, 9), "Brick", "#6b4f42") end
	end

	------------------------------------------------ east end: bridge house over the street and the Lantern Gate
	do
		local b = CF(90, 0, -17) * A(0, 90, 0) -- front looks to -X
		for _, z in { -14.6, 14.6 } do
			box(b * CF(z, 8, 5), V(7, 16, 10), "Limestone", "#857c6f")
			for i = 0, 5 do box(b * CF(z - (z > 0 and 3.2 or -3.2), 1.3 + i * 2.6, -0.05), V(1.9, 2.3, 0.6), "Limestone", "#9d9382", { vary = 0.08, collide = false }) end
			S.wallLantern(kit, b * CF(z - (z > 0 and 1.4 or -1.4), 12, -0.2), { b = 1.2, r = 20 })
		end
		for i = -4, 4 do local a = i * 18 box(b * CF(math.sin(math.rad(a)) * 11.2, 5.6 + math.cos(math.rad(a)) * 10.2, 5) * A(0, 0, -a), V(3.7, 2, 10.2), "Limestone", "#968c7c", { vary = 0.07 }) end
		local F = b * CF(0, 16.4, -0.8)
		S.storey(kit, F, 37, 9, 12, "#4b3324", "#c9b183", { wins = 6, kind = "a", lit = true, style = "x" })
		S.storey(kit, F * CF(0, 9, -1.1) * A(0, 0, 0.6), 34, 7.6, 13, "#4b3324", "#cdb48c", { wins = 5, kind = "c", wy = 4.3, style = "slant" })
		for k = 0, 5 do kit:prop("corbel", F * CF(-16 + k * 6.4, 9, 0), nil, 0.8) end
		local Hh = S.roofSide(kit, F * CF(0, 16.6, -1.1) * A(0, 0, -0.5), 34, 13, 46, S.TILES[1], { timber = "#4b3324", seg = 3 })
		S.dormer(kit, F * CF(-9, 18, 0), "#4b3324", "#cdb48c", S.TILES[1]) S.dormer(kit, F * CF(8, 18, 0), "#4b3324", "#cdb48c", S.TILES[1])
		S.chimney(kit, F * CF(13, 20, 6), 12, { smoke = true }) S.chimney(kit, F * CF(-14, 20, 7), 10)
		kit:text(b * CF(0, 15.4, -1), V(13, 1.6, 0.3), "Mind the Woods", { back = "#4a3222", color = "#e0c690" })
		-- beyond: the gate, half shut, and the road into the dark
		box(CF(112, -0.5, -17), V(30, 1, 24), "Cobblestone", "#514d49") box(CF(140, -0.6, -17), V(40, 1, 16), "Ground", "#3a3128")
		for _, z in { -27.4, -6.6 } do box(CF(118, 9, z), V(5, 18, 7), "Limestone", "#6f685e") box(CF(118, 18.6, z), V(6, 1.4, 8), "Limestone", "#837a6d") kit:prop("lantern_hang", CF(115, 13, z + (z < -17 and 3.4 or -3.4))) kit:light(CF(114.6, 10.6, z), { brightness = 1.2, range = 22, name = "StreetLight" }) end
		box(CF(118, 17, -17), V(3, 2.6, 16), "Limestone", "#7a7266")
		for i = 0, 8 do kit:post(CF(118, 7.8, -23.6 + i * 1.65), 0.35, 15.6, "Metal", "#26221f") end
		for _, y in { 3, 8, 13 } do box(CF(118, y, -17), V(0.3, 0.45, 14), "Metal", "#26221f") end
		for _, z in { -36, 2 } do box(CF(108, 11, z), V(26, 22, 9), "Rock", "#4d4a44") end
		kit:solid(CF(105, 10, -17), V(1, 20, 34))
	end
	------------------------------------------------ skyline
	for i, q in { { -70, -62, 16, 34 }, { -48, -68, 20, 40 }, { -28, -60, 13, 33 }, { -6, -66, 18, 41 }, { 12, -60, 14, 35 }, { 31, -70, 22, 42 }, { 52, -62, 15, 36 }, { 74, -66, 20, 39 }, { 94, -58, 16, 44 } } do
		local f = CF(q[1], 0, q[2]) * A(0, 180 + r(-8, 8), 0)
		box(f * CF(0, q[4] / 2, 0), V(q[3], q[4], 14), "Plaster", pick({ "#8d7d5f", "#7f7058", "#968362" }))
		for _, s in { -1, 1 } do kit:wedge(f * CF(0, q[4] + 6, s * 3.8) * A(0, s < 0 and 0 or 180, 0), V(q[3] + 2, 12, 7.6), "RoofShingles", pick({ "#5a4038", "#474a52", "#4f3a33" })) end
		box(f * CF(q[3] * 0.3, q[4] + 9, -2), V(2.6, 11, 2.4), "Brick", "#6e4c3f")
		for k = 0, 1 do local p = box(f * CF((k - 0.5) * q[3] * 0.45, q[4] - 4, -7.05), V(2, 3, 0.1), "Neon", "#94602e", NC) kit:tag("LitWindow", p) end
	end
	for _, q in { { 62, 62, 18, 30 }, { 84, 48, 16, 34 }, { 40, 104, 20, 32 }, { 64, 96, 15, 40 }, { 92, 84, 22, 37 }, { 12, 112, 18, 36 }, { -20, 110, 22, 33 }, { -52, 104, 17, 38 }, { 112, 66, 18, 45 } } do -- roofs to the north (side windows look at these)
		local f = CF(q[1], 0, q[2]) * A(0, r(-20, 20), 0)
		box(f * CF(0, q[4] / 2, 0), V(q[3], q[4], 13), "Plaster", pick({ "#776a54", "#6d614e", "#80735a" }))
		for _, s in { -1, 1 } do kit:wedge(f * CF(0, q[4] + 6.5, s * 3.6) * A(0, s < 0 and 0 or 180, 0), V(q[3] + 2, 13, 7.2), "RoofShingles", pick({ "#4f3a35", "#3f434c", "#473631" })) end
		box(f * CF(-q[3] * 0.3, q[4] + 9, -2), V(2.4, 11, 2.4), "Brick", "#5e4338")
		for k = 0, 3 do local p = box(f * CF((k % 2 - 0.5) * q[3] * 0.45, q[4] - 5 - math.floor(k / 2) * 9, -6.55), V(2, 3.2, 0.1), "Neon", pick({ "#a8702e", "#8a5a2a" }), NC) kit:tag("LitWindow", p) end
	end
	do -- a drowned-looking church spire to the south and hills with the mountain behind the gate
		local s = CF(66, 0, -112)
		box(s * CF(0, 28, 0), V(14, 56, 14), "Limestone", "#6f6a62") for i = 0, 5 do box(s * CF(0, 58 + i * 5, 0) * A(0, i * 4, 0), V(13 - i * 2.2, 5.2, 13 - i * 2.2), "Slate", "#3f444d", { collide = false }) end box(s * CF(0, 46, 7.1), V(3, 8, 0.2), "Neon", "#6e5a3a", NC)
		for _, q in { { 190, -30, 120, 60 }, { 215, 40, 150, 90 }, { 180, -95, 110, 46 }, { 250, -50, 130, 150 } } do kit:ball(CF(q[1], -10, q[2]), V(q[3], q[4], q[3]), "Slate", "#2e3440", { collide = false, shadow = false }) end
		for i = 1, 16 do local x, z = r(132, 165), r(-62, 34) kit:wedge(CF(x, 0, z), V(0.1, 0.1, 0.1), "Slate", "#1f2620", NC) for k = 0, 2 do kit:cyl(CF(x, 6 + k * 6, z) * A(0, 0, 90), 13 - k * 3.6, 6.4, "LeafyGrass", "#26332c", NC) end end
	end

	------------------------------------------------ street furniture and small stories
	for _, q in { { -62, -11.9 }, { -30.5, -12.1 }, { 21.5, -12.1 }, { 47, -12 }, { 76, -11.9 }, { -74, -28.2 }, { -11.6, -28.3 }, { 24.4, -28.3 }, { 62.6, -28.2 } } do
		kit:prop("lamp_post", CF(q[1], 0, q[2]) * A(0, r(0, 360), r(-1.2, 1.2))) kit:solid(CF(q[1], 6, q[2]), V(0.9, 12, 0.9))
		kit:light(CF(q[1], 11.2, q[2]), { brightness = 1.5, range = 27, shadow = q[1] == -11.6 or q[1] == 21.5, name = "StreetLight" })
	end
	-- newspaper corner: Pip's upturned-crate stand under the lamp
	do
		local n = CF(-27, 0, -5.2)
		kit:prop("crate", n * CF(-1.2, 0, 0.6), nil, 1.1) kit:prop("crate", n * CF(1.3, 0, 0.8) * A(0, 12, 0)) box(n * CF(0, 2.35, 0.5) * A(0, 0, 1), V(5.6, 0.28, 2.4), "WoodPlanks", "#7a5a3c")
		kit:prop("newspaper_stack", n * CF(-1.6, 2.5, 0.4)) kit:prop("newspaper_stack", n * CF(0.2, 2.5, 0.6) * A(0, 9, 0), nil, 1.1) kit:prop("coin_pile", n * CF(1.6, 2.5, 0.2), nil, 0.6) kit:prop("mug", n * CF(2.2, 2.5, 0.8))
		for _, x in { -2.8, 2.8 } do box(n * CF(x, 4, 1.8), V(0.3, 8, 0.3), "Wood", C.walnut) end
		kit:text(n * CF(0, 7, 1.7) * A(0, 0, -1), V(6.2, 1.7, 0.25), "The CANDLE — one penny, two for the truth", { back = "#8a2f2c", color = "#f3e1b8" })
		kit:prop("awning", n * CF(0, 9.2, 2.2), { colors = { cloth = "#33466e" } }, 0.66)
		for i = 0, 2 do box(n * CF(-1.8 + i * 1.8, 5, 1.6) * A(4, 0, r(-3, 3)), V(1.3, 1.8, 0.05), "SmoothPlastic", "#e6d6ae", NC) end
		kit:prop("shop_boxrow_b", n * CF(3.9, 0, 1.2) * A(0, 90, 0), nil, 0.7)
	end
	kit:prop("postbox", CF(22.6, 0, -8)) kit:solid(CF(22.6, 2.5, -8), V(2.2, 5, 2.2))
	kit:prop("well", CF(-68.5, 0, -22)) kit:solid(CF(-68.5, 1.6, -22), V(4.6, 3.2, 4.6))
	kit:prop("bench_street", CF(40.4, 0, -6.4), nil) kit:prop("handcart", CF(65, 0, -14.6) * A(0, 68, 0)) kit:prop("barrel", CF(64.2, 1.9, -14.4), nil, 0.85) kit:prop("sack", CF(66, 1.9, -14.9), nil, 0.9)
	kit:prop("bench_street", CF(-14.6, 0, -30.4) * A(0, 180, 0), { colors = { paint = "#6b3a3a" } })
	kit:prop("crate", CF(8.6, 0, -31.2) * A(0, 15, 0)) kit:prop("crate", CF(8.9, 2, -31.3) * A(0, -8, 0), nil, 0.8) kit:prop("bucket", CF(6.6, 0, -31)) kit:prop("broom", CF(7.2, 0, -32.4) * A(-9, 0, 0))
	kit:prop("plant_pot", CF(4.6, 0, -31.6)) kit:prop("plant_pot", CF(-1.4, 0, -31.6), { colors = { pot = "#4f6b7a" } }) kit:prop("plant_pot", CF(44.4, 0, -2), nil, 1.2)
	-- market stall (Tuesdays), east on our side
	do
		local s = CF(50.6, 0, -21.6) * A(0, 180 + 6, 0) * CF(0, 0, -2)
		kit:prop("market_cart", s, { colors = { cloth = "#3d5f78", wheel = "#5b4632" } }, 0.86) kit:solid(s * CF(0, 1.6, 0), V(9, 3.2, 2.8))
		for i = 0, 9 do kit:ball(s * CF(-3.6 + (i % 5) * 0.75, 3.3 + math.floor(i / 5) * 0.4, -0.5 + (i % 2) * 0.5), 0.66, "SmoothPlastic", pick({ "#b8482f", "#8aa04a", "#c98a2f" }), NC) end
		for i = 0, 4 do kit:ball(s * CF(1 + i * 0.7, 3.4, r(-0.5, 0.4)), V(0.7, 0.55, 0.7), "SmoothPlastic", pick({ "#7a4a6e", "#c9a03f" }), NC) end
		kit:prop("jam_jar", s * CF(3.6, 3.15, -0.5), nil, 1.2) kit:prop("jam_jar", s * CF(3.0, 3.15, 0.2), { colors = { jam = "#c98a2f" } }, 1.2) kit:prop("basket", s * CF(-5.6, 0, -1.4), nil, 1.2) kit:prop("sack", s * CF(5.6, 0, -1.2))
		kit:text(s * CF(0, 1.7, -1.35), V(4.4, 1, 0.06), "Jam · Troll-Approved", { back = "#5b4632" })
	end
	for _, q in { { -8, 23, -17, 0 }, { 36, 24, -17, 6 }, { -44, 24, -17, -4 } } do -- pennants and bulbs across the lane
		kit:prop("shop_bunting", CF(q[1], q[2], q[3]) * A(0, 90 + q[4], 0), nil, 1.3)
		kit:light(CF(q[1], q[2] - 4.4, q[3]), { color = "#ffc074", brightness = 0.6, range = 20, name = "StreetLight" })
	end
	kit:prop("shop_washing", CF(70, 27, -17) * A(0, 90, 0), nil, 1.9)
	kit:prop("cat_sit", CF(45.2, 0, -4) * A(0, 30, 0)) kit:prop("crow", CF(-28.8, 13.3, -12.1) * A(0, 60, 0)) kit:prop("rat", CF(-32.4, 0, -40) * A(0, 200, 0))
	-- walls that stop players at both ends and behind the rows
	kit:solid(CF(-98, 15, -17), V(1, 30, 40)) kit:solid(CF(0, 25, -36.5) * CF(0, 6, 0), V(0.1, 0.1, 0.1))
	P.place(kit, "Street")
	return kit.model
end
