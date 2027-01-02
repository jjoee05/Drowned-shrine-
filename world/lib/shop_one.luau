--!nocheck
-- THE ONE SHOP. One building in six steps; each step only ADDS rooms (and takes down what was boarding them up). Owner: shop. Plain version: walls, floors, stairs, furniture, light, every spot proven
-- reachable by tools/tests/away_oneshop.luau. Layout approved by Jamie 28 Dec 08:28 (tools/drafts/shop_inside, branch wandshop-cover-shop). Order follows the story: see src/shared/ShopGrowth.luau.
--   One.build(kit, step)   step 1 Front Shop, 2 Workshop, 3 Long Hall, 4 Vault, 5 Upstairs, 6 Crown
-- Door, Till, Customer, Queue1-3, Bell, Stock1-6 stand at the same place in every step. +X = left hand of somebody entering; door on z = 0.
-- Everything of step n is in the group Step_n; what comes down when step n opens is in Until_n (so the building of a room can be shown).
local S, F = require("./shop_lib"), require("./shop_front")
local One = {}
local C, NC = S.C, S.NC
One.UP, One.TOP, One.CELLAR = 13.8, 27.6, -12.9
local UP, TOP, LOW = One.UP, One.TOP, One.CELLAR
-- {x, y, z, lookX, lookZ, from step, to step}
One.marks = {
	Door = { { -8, 0, 1.6, -6, 14 } }, Till = { { 1, 0, 17.6, 1, 0 } }, Customer = { { 1, 0, 10.2, 1, 20 } }, Queue1 = { { -2.6, 0, 9.2, 1, 13 } }, Queue2 = { { -5.9, 0, 7.9, -2, 10 } }, Queue3 = { { -8.6, 0, 5.6, -4, 9 } },
	HollowSpot = { { -2.2, 0, 10.4, 1, 17 } }, AmbroseSpot = { { 8.2, 0, 8, 2, 12 } }, CertSpot = { { 1, 3.5, 14.3, 1, 20 } }, Catalogue = { { 5.6, 3.5, 14.6, 5.6, 20 } }, PaperSpot = { { -8, 0.15, 2.8, -8, 12 } }, Bell = { { -5.2, 8, 1.6, -5.2, 12 } },
	Stock1 = { { -1.7, 3.55, 13.4, -1.7, 0 } }, Stock2 = { { -0.7, 3.55, 13.4, -0.7, 0 } }, Stock3 = { { 0.3, 3.55, 13.4, 0.3, 0 } }, Stock4 = { { 2, 3.4, 0.2, 2, 10 } }, Stock5 = { { 5, 3.4, 0.2, 5, 10 } }, Stock6 = { { 8, 3.4, 0.2, 8, 10 } },
	SpawnShop1 = { { -8, 0, 17, 0, 8 } }, SpawnShop2 = { { -8, 0, 13.4, 0, 8 } }, SpawnShop3 = { { -4, 0, 18.4, 0, 8 } }, SpawnShop4 = { { 3.6, 0, 19, 0, 8 } },
	Bench = { { -11.2, 0, 19.8, -11.2, 30, 1, 1 }, { -9.2, 0, 32, -14, 32, 2 } }, Bench2 = { { -7.3, 0, 19.8, -7.3, 30, 1, 1 }, { -1.6, 0, 33.6, 3, 33.6, 2 } }, Bench3 = { { -3.4, 0, 19.6, -3.4, 30, 1, 1 }, { -8, 0, 40.2, -8, 50, 2 } },
	Bench4 = { { -10.6, 0, 16.4, -14, 16.4, 1, 1 }, { 11.2, 0, 29.8, 11.2, 46, 2 } }, NightDoor = { { -0.6, 0, 43.4, -0.6, 50, 2 } },
	Hall = { { 29.5, 0, 24, 29.5, 0, 3 } }, Mirror = { { 37.3, 4.5, 23.2, 30, 23.2, 3 } }, MirrorSpot = { { 33.4, 0, 23.2, 42, 23.2, 3 } }, Vault = { { -7.6, LOW, 15.6, 2, 18, 4 } },
	FittingRoom = { { 33, 0, 36, 24, 30, 4, 4 }, { 8.6, UP, 3.2, 0, 8, 5 } }, Records = { { -6.8, UP, 6, -6.8, 0, 5 } },
	Raid1 = { { -8, 0, 3.6, 0, 14, 4 } }, Raid2 = { { 25.5, 0, 6.6, 29.5, 26, 4 } }, Raid3 = { { -0.6, 0, 42.6, -6, 24, 4 } }, Raid4 = { { 36, 0, 40, 20, 12, 4, 4 }, { -6, UP, 9.6, 0, 20, 5 } },
	Balcony1 = { { 18.2, UP, 30, 30, 25, 6 } }, Balcony2 = { { 40.8, UP, 28, 30, 25, 6 } }, Balcony3 = { { 18, TOP, 20, 30, 25, 6 } }, Balcony4 = { { 41, TOP, 24, 30, 25, 6 } }, FinaleHollow = { { 29.5, 0, 12.4, 29.5, 30, 6 } }, Skeleton = { { 29.5, 36, 25, 29.5, 0, 6 } },
}
function One.markers(step)
	local out = {}
	for n, l in One.marks do for _, m in l do if step >= (m[6] or 1) and step <= (m[7] or 6) then out[n] = m end end end
	return out
end
One.stair = { x = 10.3, z = 19.6, r = 4 }
One.hallStair = { x = 38, z = 11.2, r = 4.7 }
-- the great window of step 6 is built only when Craft's rules are ON (or for a picture: WINDOW=1, WINDOW=lit before the command)
local WINDOW = (function()
	local e = require("@lune/process").env.WINDOW
	if e == "1" or e == "lit" then return e end
	return string.find(require("@lune/fs").readFile("src/shared/GreatWindow.luau"), "W%.ON = true") ~= nil
end)()
function One.build(kit, step)
	local V, CF, A, r, pick = kit.V, kit.CF, kit.A, kit.r, kit.pick
	-- ── tools ───────────────────────────────────────────────────────────────────────────────────────────────
	local function add(n, fn) if step >= n then kit:group("Step_" .. n, fn) end end
	local function untilStep(n, from, fn) if step < n and step >= from then kit:group("Until_" .. n, fn) end end
	local function b(x0, x1, y0, y1, z0, z1, mat, col, o) return kit:box(CF((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), V(x1 - x0, y1 - y0, z1 - z0), mat, col, o) end
	local function flip(hs, m, s) local l = {} for _, h in hs or {} do table.insert(l, s > 0 and { h[1] - m, h[2] - m, h[3], h[4] } or { m - h[2], m - h[1], h[3], h[4] }) end return l end
	local function wx(z, x0, x1, y0, y1, th, holes, mat, col) (if mat == "Plaster" then function(k, c, w, h, t, o, _, cl) S.plaster(k, c, w, h, t, o, cl) end else S.wall)(kit, CF((x0 + x1) / 2, y0, z), x1 - x0, y1 - y0, th, flip(holes, (x0 + x1) / 2, 1), mat, col) end -- hole = {from, to, low, high}, heights above y0
	local function wz(x, z0, z1, y0, y1, th, holes, mat, col) (if mat == "Plaster" then function(k, c, w, h, t, o, _, cl) S.plaster(k, c, w, h, t, o, cl) end else S.wall)(kit, CF(x, y0, (z0 + z1) / 2) * A(0, 90, 0), z1 - z0, y1 - y0, th, flip(holes, (z0 + z1) / 2, -1), mat, col) end
	local function beam(p, q, w, h, col, o) S.beam(kit, V(p[1], p[2], p[3]), V(q[1], q[2], q[3]), w, h, "Wood", col or C.dark, o or NC) end
	local function prop(n, x, y, z, ry, s, solid) -- solid = {w, h, d}
		kit:prop(n, CF(x, y, z) * A(0, ry or 0, 0), nil, s)
		if solid then kit:solid(CF(x, y + solid[2] / 2, z) * A(0, ry or 0, 0), V(solid[1], solid[2], solid[3])) end
	end
	local BAYS = { "shop_bay_a", "shop_bay_b" }
	local function bay(x, y, z, ry, n) kit:prop(n or pick(BAYS), CF(x, y, z) * A(0, ry, 0)) kit:solid(CF(x, y + 5.6, z) * A(0, ry, 0) * CF(0, 0, -0.8), V(8.3, 11.2, 2)) end
	local function lamp(x, y, z, bri, range, shadow) kit:prop("lantern_hang", CF(x, y, z)) kit:light(CF(x, y - 2.4, z), { brightness = bri or 1.1, range = range or 20, shadow = shadow }) end
	local function boards(x0, x1, y, z0, z1, cols, o) local n = math.max(1, math.floor((x1 - x0) / 2.4 + 0.5)) for i = 0, n - 1 do b(x0 + (x1 - x0) * i / n, x0 + (x1 - x0) * (i + 1) / n, y - 0.5, y, z0, z1, "WoodPlanks", pick(cols), o) end b(x0 + 0.05, x1 - 0.05, y - 0.3, y - 0.24, z0 + 0.05, z1 - 0.05, "SmoothPlastic", "#0d0a08", NC) end -- the dark between the boards: they have true gaps, and no lamp may shine up through them
	local function rail(x0, z0, x1, z1, y)
		local L = math.sqrt((x1 - x0) ^ 2 + (z1 - z0) ^ 2)
		local n = math.max(1, math.floor(L / 4 + 0.5))
		local yaw = math.deg(math.atan2(-(z1 - z0), x1 - x0))
		for i = 0, n - 1 do
			local k = (i + 0.5) / n
			kit:prop("shop_rail_short", CF(x0 + (x1 - x0) * k, y, z0 + (z1 - z0) * k) * A(0, yaw, 0), nil, L / n / 4)
		end
		kit:solid(CF((x0 + x1) / 2, y + 1.8, (z0 + z1) / 2) * A(0, yaw, 0), V(L, 3.6, 0.4))
	end
	-- winding stair: treads you can stand on, a rail on the outside, open at the first tread
	local function spiral(c, y0, y1, a0, sweep, cap)
		local n = math.floor((y1 - y0) / 0.92 + 0.5)
		local dy, da = (y1 - y0) / n, sweep / n
		kit:post(CF(c.x, (y0 + y1 + cap) / 2, c.z), 0.8, y1 - y0 + cap, "Wood", C.dark)
		local last
		for i = 1, n do
			local a, y = math.rad(a0 + da * (i - 0.5)), y0 + dy * i
			local at = CF(c.x + math.cos(a) * c.r * 0.53, y - 0.16, c.z + math.sin(a) * c.r * 0.53) * A(0, -math.deg(a), 0)
			kit:box(at, V(c.r * 0.94, 0.32, 2 * c.r * math.sin(math.rad(math.abs(da) / 2 + 1.5))), "WoodPlanks", i % 2 == 0 and "#6b4a30" or "#624329")
			local p = { c.x + math.cos(a) * (c.r - 0.15), y, c.z + math.sin(a) * (c.r - 0.15) }
			kit:post(CF(p[1], y + 1.5, p[3]), 0.14, 3, "Metal", C.iron, NC)
			local h = { p[1], y + 3.05, p[3] }
			if last then beam(last, h, 0.3, 0.22) end
			last = h
		end
	end
	-- a thing the shop can get wrong (docs/drafts/ANOMALY.md 6): group Odd_<name>, attribute Anomaly = its id; pivot = where it turns.
	-- Its wrong version stands in the same place, hidden: a ShopToggle with Key "Wrong_<id>" (its right version, if they must swap, has Key "Right_<id>")
	local function odd(name, id, fn, pivot)
		local g = kit:group("Odd_" .. name, fn)
		kit:attr(g, "Anomaly", id)
		kit:tag("OddThing", g)
		if pivot then kit:attr(g, "Pivot", pivot) end
		return g
	end
	local function wrong(id, fn) S.toggle(kit, "Wrong_" .. id, false, fn) end
	local PL, OAKS, DARKS = "#c2a87c", { "#7a5636", "#8a6442", "#6f4c30" }, { "#4a3020", "#3f2a1d", "#553826" }
	local CLOCK = CF(-4.1, 7.27, 22.66)
	local st, hs = One.stair, One.hallStair
	-- THE WELL (step 5): over the place where the customers stand the ceiling is taken out, and from the counter one looks up into the first floor, to the gable windows (old PM, 31 Dec: "not more objects: more room"). x0, x1, z0, z1
	local W = { -4, 4.3, 2.4, 9.3 }
	local open = step >= 5
	local wellX, wellZ = { st.x - st.r - 0.2, 14.5 }, { st.z - st.r - 0.2, st.z + st.r + 0.2 }

	-- ══ 1 THE FRONT SHOP ═══════════════════════════════════════════════════════════════════════════════════════
	add(1, function()
		F.tiny(kit, false)
		F.west(kit, -15)
		boards(-14.5, wellX[1], 0, 0.6, 24, { "#1c130d" }) -- what you stand on; the boards you see lie on it, with dark between them
		for i = 0, 4 do for j = 0, 1 do kit:prop((i == 1 or i == 2) and "inner_floor_b" or (i + j) % 2 == 0 and "inner_floor_a" or "inner_floor_c", CF(-12.44 + i * 4.12, 0, 6.45 + j * 11.7) * A(0, i == 2 and 180 or 0, 0)) end end
		for i = 0, 1 do kit:prop("inner_floor_d", CF(8.2 + i * 4.2, 0, 8) * A(0, i * 180, 0)) end
		boards(wellX[1], 14.5, 0, 0.6, wellZ[1], { "#1c130d" })
		wz(-14.75, 0, 24.8, 0, 13.2, 0.5, if step >= 4 then { { 12.4, 20, 0, 10 } } else {}, "Plaster", PL)
		wz(14.75, 0, 24.8, 0, 13.2, 0.5, { { 9.3, 14.9, 0, 10 } }, "Plaster", PL)
		wx(24.4, -15, 15, 0, 13.2, 0.8, { { -10.8, -5.2, 0, 10 } }, "Plaster", PL)
		for _, z in { 9, 15.2 } do b(14, 15.2, 0, 10.5, z - 0.35, z + 0.35, "Wood", C.walnut) end
		b(14, 15.2, 10, 10.8, 8.6, 15.6, "Wood", C.walnut)
		for _, x in { -11.1, -4.9 } do b(x - 0.35, x + 0.35, 0, 10.5, 23.7, 25, "Wood", C.walnut) end
		b(-11.5, -4.5, 10, 10.8, 23.7, 25, "Wood", C.walnut)
		for _, z in { 1.8, 6.6 } do
			if open and z > W[3] then b(-14.4, W[1] - 0.3, 11.8, 12.8, z - 0.4, z + 0.4, "Wood", C.walnut, NC) b(W[2] + 0.3, 14.4, 11.8, 12.8, z - 0.4, z + 0.4, "Wood", C.walnut, NC) else b(-14.4, 14.4, 11.8, 12.8, z - 0.4, z + 0.4, "Wood", C.walnut, NC) end
		end
		b(-14.4, 14.4, 11.4, 12.9, 11.7, 12.8, "Wood", C.walnut, NC)
		for _, q in if open then { { -14.5, W[1], 0.8, 12.3 }, { W[2], 14.5, 0.8, 12.3 }, { W[1], W[2], 0.8, W[3] }, { W[1], W[2], W[4], 12.3 } } else { { -14.5, 14.5, 0.8, 12.3 } } do b(q[1], q[2], 13.2, 13.35, q[3], q[4], "WoodPlanks", C.oak, { shadow = false }) end
		for x = -12, 12, 4 do if not (open and x > W[1] - 0.5 and x < W[2] + 0.5) then b(x - 0.25, x + 0.25, 12.7, 13.2, 1, 12, "Wood", C.oak, NC) end end
		-- panelling
		local function panels(x, z, ry, n, w) for i = 0, n - 1 do kit:prop("inner_panel", CF(x, 0, z) * A(0, ry, 0) * CF((i - (n - 1) / 2) * w, 0, 0), nil, w / 2.4) end end
		panels(14.5, 19.9, 90, 3, 2.7) panels(10.4, 24, 0, 3, 2.7) panels(-13.1, 24, 0, 1, 2.7) panels(-14.5, 22.6, -90, 1, 2.7) panels(-14.5, 2.4, -90, 1, 2.3) panels(-12.6, 1.26, 180, 1, 2.7)
		for i = 0, 6 do kit:prop("inner_cornice", CF(-12.4 + i * 4.13, 12.6, 1.26) * A(0, 180, 0), nil, 1.034) kit:prop("inner_cornice", CF(-12.4 + i * 4.13, 13.2, 24), nil, 1.034) end
		kit:prop("inner_bundles", CF(-10.4, 11.8, 6.6), nil, 1.25) kit:prop("inner_bundles", CF(9.2, 11.8, 6.6) * A(0, 180, 0), nil, 1.15) kit:prop("inner_bundles", CF(-9.6, 11.4, 12.2), nil, 1.1)
		-- our own face on the inside of the street wall: the front's stones and beams come a little way through it
		wx(1.14, -14.5, 14.5, 0, 12.6, 0.24, { { -10.5, -5.5, 0, 8.4 }, { -0.5, 10.5, 2.8, 10.6 } }, "Plaster", PL)
		panels(2.9, 1.26, 180, 7, 16.2 / 7)
		-- the counter, for good
		prop("counter_carved", 1, 0, 14, 0, 1, { 12.4, 3.4, 2.7 })
		for _, x in { -5.9, 7.9 } do prop("column_carved", x, 0, 14, 0, 0.96) kit:solid(CF(x, 6, 14), V(1.2, 12, 1.2)) end
		kit:prop("till", CF(3.9, 3.4, 14.2) * A(0, 180, 0)) require("./till_count").place(kit, CF(3.9, 3.4, 14.2) * A(0, 180, 0), 1) kit:prop("ledger", CF(1, 3.42, 14.5) * A(0, 170, 0), nil, 0.9) kit:prop("quill_ink", CF(2.3, 3.42, 14.6)) kit:prop("scales", CF(-3.8, 3.42, 14), nil, 0.85)
		kit:prop("wand_cushion", CF(-0.7, 3.42, 13.4)) odd("Candle", "candle", function() kit:prop("room_candlestick", CF(5.8, 3.42, 13.5)) end, CF(5.8, 3.42, 13.5))
		prop("stool", 3.2, 0, 16.4)
		kit:prop("shop_bay_slim", CF(-0.7, 0, 23.8)) kit:solid(CF(-0.7, 5.6, 23), V(4.2, 11.2, 2)) kit:prop("shop_bay_slim", CF(3.7, 0, 23.8)) kit:solid(CF(3.7, 5.6, 23), V(4.2, 11.2, 2))
		for i = 0, if step >= 4 then 0 else 1 do bay(-14.3, 0, 7.6 + i * 8.6, -90) end
		kit:prop("ladder_rail", CF(-12.3, 0, 10) * A(0, -90, 0))
		-- the hearth, under the front's own chimney
		for _, z in { 2.9, 8.1 } do b(12.3, 14.5, 0, 5.8, z - 0.65, z + 0.65, "Limestone", "#8b8478") end
		b(11.8, 14.5, 5.6, 6.4, 1.9, 9, "Wood", C.walnut)
		b(12.9, 14.5, 6.4, 13.2, 2.6, 8.4, "Brick", "#7a4f3f")
		b(14.2, 14.5, 0, 6.3, 3.5, 7.5, "Brick", "#2a1f1b")
		b(11.2, 14.5, 0, 0.25, 2.2, 8.8, "Slate", "#6f675b")
		kit:prop("room_logs", CF(13.2, 0.25, 5.5) * A(0, 90, 0)) kit:prop("real_embers", CF(13.1, 0.27, 5.5), nil, 0.95)
		kit:tag("HearthFire", kit:light(CF(12.4, 2, 5.5), { color = "#ff8a3a", brightness = 2, range = 22, shadow = true, name = "HearthFire" }))
		kit:prop("room_picture", CF(12.88, 7.5, 5.5) * A(0, 90, 0), nil, 1.05) kit:prop("room_mantel", CF(12.75, 6.4, 5.5) * A(0, 90, 0)) kit:prop("room_tea", CF(12.95, 6.4, 7.75) * A(0, 78, 0), nil, 0.62) kit:prop("room_candlestick", CF(12.7, 6.4, 3.4)) kit:prop("room_goblet", CF(12.9, 6.4, 2.65), nil, 0.9)
		kit:prop("room_armchair", CF(10.4, 0, 9.4) * A(0, 34, 0))
		prop("room_table", 7.9, 0, 4.4, 0, 0.6) kit:prop("mug", CF(7.9, 1.82, 4.4)) kit:prop("inner_rug", CF(1, 0.06, 8.2))
		-- the bay: three wands on show, to the street and to the queue
		b(-0.4, 10.4, 2.85, 3, -2.2, 1.5, "Wood", "#4d4236")
		for _, x in { -0.75, 10.7 } do b(x - 0.28, x + 0.28, 0.05, 11.2, 1.02, 1.5, "Wood", C.walnut, NC) end b(-1.2, 11.2, 10.6, 11.2, 1.05, 1.62, "Wood", C.walnut, NC) -- posts and a lintel where the window bay meets the wall
		for i, w in { "wand_a", "wand_g", "wand_c" } do kit:prop("wand_cushion", CF(-1 + i * 3, 3, -0.9)) kit:prop(w, CF(-1 + i * 3, 3.4, 0.2), nil, 0.7) end
		odd("CoatStand", "S11", function() kit:prop("room_coat", CF(-13.1, 0, 2.7) * A(0, 215, 0)) end) kit:prop("umbrella_stand", CF(-11.6, 0, 1.9), nil, 0.8)
		-- Hollow's wall: his certificates hang where the counter faces them. On the first morning, a nail and a frame
		for i = 0, 11 do kit:marker("CertWall" .. (i + 1), CF(14.45, 4.6 + math.floor(i / 4) * 2.5, 17 + (i % 4) * 2) * A(0, 90, 0)) end -- they climb the wall by the stair, in sight of the counter
		kit:prop("room_licence", CF(14.47, 4.7, 17) * A(0, 90, 0)) kit:cyl(CF(14.4, 6.4, 19), 0.08, 0.3, "Metal", C.iron, NC)
		-- S1: four stools. The fifth is one of the same
		for i, q in { step >= 4 and { 9.7, 7.2, 20 } or { 6.3, 2.6, 20 }, { 9.6, 2.4, 75 }, { -11.3, 13.2, 10 }, { -11.2, 3.2, 130 } } do odd("Stool" .. i, "S1", function() kit:prop("stool", CF(q[1], 0, q[2]) * A(0, q[3], 0)) end) end
		wrong("S1", function() kit:prop("stool", CF(-3.4, 0, 2.7) * A(0, 48, 0)) end)
		-- S2: the price board. One word
		odd("PriceBoard", "S2", function()
			b(-4.6, -1, 8.3, 11.3, 1.26, 1.38, "Wood", C.walnut)
			local function line(y, h, t, c) return kit:text(CF(-2.8, y, 1.46) * A(0, 180, 0), V(3.3, h, 0.08), t, { back = "#23302b", color = c or "#e9e2cf", font = "Kalam", mat = "Slate" }) end
			line(10.7, 0.9, "WANDS", "#f3d58a")
			line(9.9, 0.7, "no haggling before nine")
			for _, w in { { "Right_S2", true, "honest wood" }, { "Wrong_S2", false, "hollow wood" } } do
				S.toggle(kit, w[1], w[2], function()
					local p = line(9.2, 0.7, w[3])
					p:FindFirstChildOfClass("SurfaceGui").Enabled = w[2] -- see-through wood does not hide its writing
				end)
			end
			line(8.65, 0.4, "you break it, it was broken")
		end)
		-- S3: two lanterns that can go cold
		-- S4: Wilhelmina, hung so that the counter sees her; she has a back to turn
		odd("Portrait", "S4", function() kit:prop("room_picture", CF(-2.8, 4.35, 1.28) * A(0, 180, 0)) end, CF(-2.8, 6, 1.44))
		-- S6: twelve boxes at arm's height
		b(-2.6, 5.8, 4.5, 4.66, 21.4, 22.4, "Wood", C.walnut, NC)
		for i = 0, 11 do local at = CF(-2.3 + i * 0.7, 4.68, 21.9) * A(0, r(-5, 5), 0) odd("Box" .. (i + 1), "S6", function() kit:prop("room_box_" .. string.sub("dafcbeafdbce", i + 1, i + 1), at * CF(0, 0, 0.1 - i % 3 * 0.07), nil, 0.95) end, at) end
		-- S7: the third floorboard, its own plank over a dark gap
		b(-10.3, -5.9, -0.02, 0.056, 7.55, 8.95, "SmoothPlastic", "#0b0807", NC)
		odd("Floorboard", "S7", function() b(-10.25, -5.95, -0.1, 0.085, 7.65, 8.85, "WoodPlanks", "#7d5638", NC) for _, x in { -9.9, -6.3 } do for _, z in { 7.9, 8.6 } do kit:cyl(CF(x, 0.09, z) * A(0, 0, 90), 0.12, 0.03, "Metal", C.iron, NC) end end end, CF(-10.25, 0, 8.25))
		-- S8: the cat's basket (Items.upgrades.cat_basket) and the corner he will not cross, kept empty
		S.toggle(kit, "Up_cat_basket", false, function() kit:prop("basket", CF(10.4, 0, 12.6), nil, 1.5) kit:cyl(CF(10.4, 0.7, 12.6) * A(0, 0, 90), 1.7, 0.3, "Fabric", C.velvet, NC) end)
		kit:marker("CatBasket", CF(10.4, 0.8, 12.6) * A(0, 60, 0)) kit:marker("CatCorner", CF(-13.2, 0, 22.8))
		-- S11: coats by the window; S16 of the list: the bell on its spring
		kit:marker("OddWindow", CF(5, 5.6, 0.4))
		odd("DoorBell", "bell", function() b(-5.4, -5, 8.9, 9, 0.95, 1.9, "Metal", C.brass, NC) kit:prop("counter_bell", CF(-5.2, 8.1, 1.9), nil, 0.9) end, CF(-5.2, 8.95, 1.9))
		-- by the till: this morning's photograph, and three pieces of chalk
		odd("DawnPhoto", "photo", function() kit:prop("picture_frame", CF(5, 3.4, 14.7) * A(-12, 160, 0), nil, 0.42) end, CF(5, 3.4, 14.7))
		kit:cyl(CF(2.9, 3.46, 13.4) * A(0, 0, 90), 0.7, 0.1, "Metal", C.brass, NC)
		for i = 1, 3 do odd("Chalk" .. i, "chalk", function() kit:cyl(CF(2.75 + i * 0.09, 3.56, 13.3 + i * 0.07) * A(0, 70 + i * 9, 0), 0.09, 0.42, "SmoothPlastic", "#b9b4a6", NC) end) end
		lamp(1, 12.4, 15.6, 1.1, 20)
		odd("Lantern1", "S3", function() lamp(1, 12.6, 4.4, 1.8, 23, true) end) -- behind the customer: this is the light that throws a shadow on to the counter, or does not
		odd("Lantern2", "S3", function() lamp(-7, 12.6, 7.4, 1.1, 16) end) lamp(-9.6, 12.8, 15.5, 0.9, 14) lamp(6.4, 12.6, 4, 0.7, 13)
		spiral(st, 0, UP, -100, -300, 2.6)
	end)
	untilStep(2, 1, function() -- the first bench stands against a boarded arch
		for i = 0, 8 do kit:box(CF(-8, 0.75 + i * 1.08, 24 - (i % 2) * 0.12) * A(0, 0, r(-4, 4)), V(6.3, 0.9, 0.16), "WoodPlanks", pick({ "#77684f", "#8a7a62", "#6c5f4a" }), { collide = false }) end
		b(-10.8, -5.2, 0, 10, 24.4, 24.8, "SmoothPlastic", "#0e0b0a")
		prop("workbench", -11, 0, 22.3, 0, 0.85, { 6.4, 3, 2.6 }) prop("room_table", -6.4, 0, 22.4, 0, 0.8, { 3, 3, 3 }) prop("stove", -3.4, 0, 21.9, 0, 0.8, { 2.4, 5, 2.4 })
	end)
	untilStep(3, 1, function() for y = 0, 9 do b(14.6, 14.9, y, y + 0.96, 9.3 + (y % 2) * 0.05, 14.9, "Brick", pick({ "#7a4f3f", "#6d4537", "#855845" })) end end)
	untilStep(4, 1, function() b(wellX[1], 14.5, -0.35, 0, wellZ[1], wellZ[2], "DiamondPlate", "#3a3634") kit:light(CF(st.x - 1.5, -3, st.z - 1.5), { color = "#7a4b9c", brightness = 0.8, range = 9 }) end)
	untilStep(5, 1, function()
		b(-14.5, 14.5, 13.2, 13.35, 12.3, 24.2, "WoodPlanks", C.oak, { shadow = false })
		b(-14.4, 14.4, 11.8, 12.8, 17.8, 18.6, "Wood", C.walnut, NC)
		for i = 0, 5 do kit:box(CF(st.x, 13.05, 16.2 + i * 1.3) * A(0, r(-4, 4), 0), V(8.4, 0.14, 1), "WoodPlanks", pick({ "#77684f", "#8a7a62" }), NC) end
	end)
	-- the roof behind the front's own, before the upstairs
	untilStep(5, 1, function() F.rear(kit, -15, 15, 12, 24.8, 13.5, { pitch = 26 }) end)

	-- ══ 2 THE BACK WORKSHOP ════════════════════════════════════════════════════════════════════════════════════
	-- WHAT YOU SEE FROM BEHIND THE COUNTER (day, 31 Dec). The rooms were added where nobody stands: from the till, where one spends every day, shop 3, 4, 5 and 6 were the same picture, for 750, 1,700 and 3,600 coins.
	-- So each step also puts something into the front room, in sight of the counter, and nothing in anybody's way
	add(4, function() -- a proper wandshop: glass
		-- THE SECOND BAY: the wall beside the counter is knocked through, and there is a room beyond it: an arch, two tall walls of wands, a second window, a chair to try one in (old PM, 31 Dec: "he pays 1,700 coins and stands in the same box")
		local X0, Z0, Z1 = -23.4, 10.9, 21.5
		b(X0, -14.5, -0.5, -0.06, Z0, Z1, "WoodPlanks", "#1c130d") for i, x in { -21.45, -17.33 } do kit:prop(i == 1 and "inner_floor_a" or "inner_floor_c", CF(x, 0, 16.2) * A(0, i * 180, 0)) end b(-15.3, -14.2, -0.06, 0.05, 12.5, 19.9, "Wood", C.walnut)
		wz(X0, Z0, Z1, 0, 12.4, 0.5, { { 13.5, 18.9, 3.6, 9.8 } }, "Plaster", PL) wx(Z0, X0, -14.8, 0, 12.4, 0.5, {}, "Plaster", PL) wx(Z1, X0, -14.8, 0, 12.4, 0.5, {}, "Plaster", PL)
		S.leaded(kit, CF(X0, 3.6, 16.2) * A(0, 90, 0), 5.4, 6.2, 2, { step = 1.5 })
		b(X0, -15, 12.4, 12.55, Z0, Z1, "WoodPlanks", C.oak, { shadow = false }) for _, z in { 13.4, 16.2, 19 } do b(X0 + 0.2, -15, 11.7, 12.4, z - 0.3, z + 0.3, "Wood", C.walnut, NC) end
		b(X0 - 0.6, -14.9, 12.6, 13, Z0 - 0.4, Z1 + 0.4, "Slate", "#3c3b42")
		for _, z in { 12.4, 20 } do b(-15.35, -14.15, 0, 10.2, z - 0.36, z + 0.36, "Wood", C.walnut) beam({ -14.75, 8.2, z }, { -14.75, 10, z + (if z < 16 then 1.8 else -1.8) }, 0.5, 0.5, C.walnut) end
		b(-15.35, -14.15, 9.9, 10.8, 12, 20.4, "Wood", C.walnut)
		bay(-19.2, 0, Z1 - 0.35, 0) bay(-19.2, 0, Z0 + 0.35, 180)
		prop("room_armchair", -21.4, 0, 16.6, -70, 0.9, { 2.8, 3, 2.8 }) kit:prop("inner_rug", CF(-18.6, 0.03, 16.2) * A(0, 90, 0), nil, 0.62)
		lamp(-19.2, 11.7, 16.2, 1.7, 22, true) kit:light(CF(-19.4, 6.2, 16.2), { color = "#ffb870", brightness = 0.9, range = 13, name = "Fill" })
		kit:prop("display_case", CF(5.5, 0, 2.72) * A(0, 180, 0), { colors = { velvet = "#7a2434" } }, 0.8) kit:solid(CF(5.5, 1.8, 2.72), V(4.2, 3.6, 1.9))
		for i, w in { "wand_b", "wand_d", "wand_f" } do kit:prop(w, CF(4.2 + (i - 1) * 1.3, 2.86, 2.72) * A(0, 8 - i * 6, 0), nil, 0.52) end
		kit:prop("clock_wall", CF(-8, 9.1, 1.32) * A(0, 180, 0), nil, 0.95)
		kit:prop("plant_pot", CF(11, 0, 2.6), nil, 1.25)
		-- and from the Lane: the sign of the trade, a wand as long as a man, gilt, on an iron arm
		kit:post(CF(-13.6, 15.9, -3.9) * A(90, 0, 0), 0.16, 5, "Metal", C.iron, NC) S.beam(kit, V(-13.6, 13.4, -1.7), V(-13.6, 15.8, -4.6), 0.12, 0.12, "Metal", C.iron, NC)
		for _, z in { -3.4, -5.6 } do kit:post(CF(-13.6, 15.35, z), 0.05, 1.1, "Metal", C.iron, NC) end
		local big = kit:prop("wand_e", CF(-13.6, 14.7, -4.5) * A(0, 90, 0) * A(0, 0, 8), nil, 3)
		for _, q in big and big:GetDescendants() or {} do if q:IsA("BasePart") then q.Material = require("@lune/roblox").Enum.Material.Metal q.Color = require("@lune/roblox").Color3.fromHex("#d9a441") q:SetAttribute("Skin", "room_brass") end end
		kit:light(CF(-12.6, 13.4, -5.4), { color = "#ffc37c", brightness = 1.6, range = 8, name = "StarLight" })
		for _, x in { -0.9, 10.9 } do S.wallLantern(kit, CF(x, 9.2, -1.5), { r = 13, b = 0.9, scale = 0.8 }) end
		kit:prop("room_drapes", CF(4.9, 11.15, 2.15)) -- and velvet at the window: the first thing one sees that is new, from the counter
	end)
	add(5, function() -- two floors: a light one looks up at
		-- from the Lane: a row of small lamps under the first floor
		for i = 0, 11 do local x = -13.2 + i * 2.4 kit:post(CF(x, 12.62, -2.5), 0.03, 0.5, "Metal", C.iron, NC) kit:ball(CF(x, 12.28, -2.5), V(0.22, 0.3, 0.22), "Neon", "#ffc27a", { shadow = false, collide = false }) end
		for _, x in { -8.4, 0, 8.4 } do kit:light(CF(x, 12, -3), { color = "#ffb870", brightness = 0.7, range = 12, name = "StarLight" }) end
		-- it hangs from the upper ceiling, down through the well, on a long chain
		kit:prop("room_chandelier", CF(0.15, 14.6, 5.9), nil, 1.1) kit:post(CF(0.15, 18.6, 5.9), 0.09, 8.2, "Metal", "#8a6a34", NC)
		for i = 0, 5 do local a = math.rad(i * 60 + 20) kit:ball(CF(0.15 + math.cos(a) * 1.9, 10.98, 5.9 + math.sin(a) * 1.9), V(0.15, 0.36, 0.15), "Neon", "#ffd08a", { shadow = false, collide = false }) end
		kit:light(CF(0.15, 10.3, 5.9), { color = "#ffbf78", brightness = 1.15, range = 20, name = "Chandelier" })
		kit:light(CF(0.15, 17.6, 5.5), { color = "#ffcf90", brightness = 1.5, range = 18, name = "WellLight" })
		kit:prop("room_candelabra", CF(-4.95, 3.42, 14.1) * A(0, 20, 0), nil, 0.8)
		for i = -1, 1 do kit:ball(CF(-4.95 + i * 0.42, 5.72 + (i == 0 and 0.16 or 0), 14.1 - i * 0.16), V(0.1, 0.26, 0.1), "Neon", "#ffd08a", { shadow = false, collide = false }) end
	end)
	add(6, function() -- the grand emporium: gilt, a red carpet from the door, and two that are not for sale
		for i, q in { { -11.9, 5.2, "wand_h" }, { -3.9, 3.1, "wand_e" } } do
			prop("room_plinth", q[1], 0, q[2], i * 90, 1, { 1.6, 3.1, 1.6 })
			kit:prop("wand_cushion", CF(q[1], 3.08, q[2]), nil, 0.8) kit:prop(q[3], CF(q[1], 3.5, q[2]) * A(0, 24, 0), nil, 0.66)
		end
		b(-9.7, -6.3, 0.07, 0.1, 1.5, 12.2, "Fabric", "#6d1a22", { collide = false, shadow = false })
		for _, x in { -9.55, -6.45 } do b(x - 0.09, x + 0.09, 0.1, 0.112, 1.5, 12.2, "Fabric", "#b58a3a", { collide = false, shadow = false }) end
		kit:text(CF(9.2, 12.25, 2.24) * A(0, 180, 0), V(6.4, 0.74, 0.06), "THE CROOKED WAND", { back = "#2a1a12", color = "#e2b25a", font = "Fondamento", mat = "Wood" })
		for _, y in { 11.84, 12.76 } do b(6, 12.4, y - 0.04, y + 0.04, 2.2, 2.3, "Metal", "#b98a3c", NC) end
		-- from the Lane: the hall's great window is lit from within, its name in gilt over it
		for _, y in { 13, 21 } do local _, l = kit:light(CF(29.5, y, 8), { color = "#ffc07a", brightness = 3.8, range = 25, name = "WindowLamp" }) l.Parent:SetAttribute("Street", true) end -- (front, 2 Jan: they went out with the room when nobody was in, and the dearest shop on the Lane stood dark)
		do -- and it is a shop front, not a barn door: our green, two tall pilasters with gilt at head and foot, panels under the glass, a beam across with our line in gold, a lantern on each side
			local GREEN, DEEP, GILT = "#2f4a38", "#1f3327", "#b98a3c"
			b(20.2, 38.8, 0.5, 2.9, 2.35, 2.62, "Wood", GREEN, { collide = false }) b(19.5, 39.5, 0, 0.55, 2.1, 2.6, "Wood", "#26382c", { collide = false })
			for i = 0, 5 do b(20.9 + i * 3.02, 23.1 + i * 3.02, 0.95, 2.5, 2.22, 2.4, "Wood", "#35543f", { collide = false, shadow = false }) end
			for _, x in { 19.9, 39.1 } do
				b(x - 0.55, x + 0.55, 0.5, 29.3, 2.2, 2.66, "Wood", GREEN, { collide = false }) b(x - 0.3, x + 0.3, 3.4, 13.3, 2.1, 2.24, "Wood", "#35543f", NC) b(x - 0.3, x + 0.3, 16.6, 28, 2.1, 2.24, "Wood", "#35543f", NC)
				for _, y in { 2.95, 28.6 } do b(x - 0.68, x + 0.68, y - 0.12, y + 0.12, 2.06, 2.66, "Metal", GILT, NC) end
				b(x - 0.8, x + 0.8, 29.3, 29.7, 1.95, 2.66, "Wood", GREEN, { collide = false })
			end
			b(19.3, 39.7, 14, 16, 2.1, 2.7, "Wood", DEEP, { collide = false }) for _, y in { 13.95, 16.05 } do b(19.1, 39.9, y - 0.14, y + 0.14, 1.9, 2.7, "Wood", "#35543f", NC) end
			kit:text(CF(29.5, 15, 2.06), V(15.6, 1.25, 0.02), "Wands tried, mirrors consulted", { trans = 1, color = "#e2b25a", font = "Fondamento", mat = "Wood" })
			for _, x in { 17.9, 41.1 } do
				kit:box(CF(x, 11.6, 1.75), V(0.1, 0.1, 1.5), "Metal", "#2a2523", NC) kit:prop("real_lantern", CF(x, 10.3, 1.1) * A(0, x * 7, 0))
				kit:light(CF(x, 10.3, 0.7), { color = "#ffc27a", brightness = 1.7, range = 17, name = "StreetLight" })
			end
		end
		if WINDOW then -- THE GREAT WINDOW (Craft's Shared/GreatWindow; not built before that is ON): a deep oak sill behind the glass, five stands on a dark cloth, each with its lamp. Window_<id> = where the wand's middle is, its tip toward +X and up; WindowSpot_<id> = where one stands
			b(21.4, 35, 2.9, 3.16, 3.45, 5.15, "Wood", C.walnut) b(21.5, 34.9, 0, 2.9, 4.7, 5, "WoodPlanks", "#4a3222") for i = 0, 4 do b(21.5 + i * 3.32, 21.7 + i * 3.32, 0, 2.9, 4.95, 5.1, "Wood", C.walnut, NC) end
			b(21.6, 34.8, 3.16, 3.2, 3.5, 5.05, "Fabric", "#2a1216", NC) kit:solid(CF(28.2, 1.6, 4.4), V(13.6, 3.2, 1.5))
			for i, id in { "care", "power", "precision", "luck", "mischief" } do
				local x = 19.9 + i * 2.75
				kit:prop("window_stand", CF(x, 3.2, 4.2)) kit:marker("Window_" .. id, CF(x, 4.35, 4.08) * A(0, 0, math.deg(0.61))) kit:marker("WindowSpot_" .. id, CF(x, 0, 6.6))
				kit:text(CF(x, 2.1, 5.12) * A(0, 180, 0), V(2.1, 0.5, 0.05), ({ "The kind one", "The strong one", "The exact one", "The lucky one", "The other one" })[i], { back = "#6d5220", color = "#1d140a", font = "Fondamento", mat = "Metal" })
				local _, l = kit:light(CF(x, 5.5, 3.95), { color = "#ffd08a", brightness = WINDOW == "lit" and 1.6 or 0, range = 7 }) -- cold until a wand stands there: attribute Full
				if l then l:SetAttribute("Full", 1.6) l:SetAttribute("WindowLamp", id) end
			end
		end
		for i = 0, 4 do local p = b(21.2 + i * 3.4, 24.4 + i * 3.4, 23.5, 28.2, 3.2, 3.3, "Neon", ({ "#857257", "#8c7552", "#7a6a52" })[i % 3 + 1], { shadow = false, collide = false, name = "Pane" }) kit:tag("LitWindow", p) kit:attr(p, "Lit", true) end -- its top lights glow, as all the windows of the Lane do
		b(21, 38, 23.3, 28.4, 3.36, 3.44, "Fabric", "#3a2c22", NC) for i = 0, 5 do b(20.94 + i * 3.4, 21.1 + i * 3.4, 23.3, 28.4, 3.42, 3.52, "Wood", C.walnut, NC) end b(20.9, 38.1, 23.15, 23.4, 3.36, 3.6, "Wood", C.walnut, NC) -- from inside they are blinds, let down: it was a row of blank white sheets in the sky
		kit:text(CF(29.5, 30.6, 2.35), V(16.5, 2, 0.12), "WANDMAKERS", { back = "#1f2f2a", color = "#e2b25a", font = "Fondamento", mat = "Wood" })
		for _, y in { 29.5, 31.7 } do b(21, 38, y - 0.07, y + 0.07, 2.2, 2.45, "Metal", "#b98a3c", NC) end
		for i = 0, 6 do local x = 21.8 + i * 2.57 kit:post(CF(x, 29.1, 2.1), 0.03, 0.6, "Metal", C.iron, NC) kit:ball(CF(x, 28.7, 2.1), V(0.24, 0.32, 0.24), "Neon", "#ffc27a", { shadow = false, collide = false }) end
		-- a second floor of wands, seen up through the well, with a lamp on them
		kit:prop("shop_bay_low", CF(-1.1, UP, -0.3) * A(0, 180, 0), nil, 0.8) kit:solid(CF(-1.1, UP + 3, 0), V(6.8, 6, 1.6))
		for _, x in { W[1], W[2] } do b(x - 0.36, x + 0.36, 11.62, 11.72, W[3] - 0.3, W[4] + 0.3, "Metal", "#b98a3c", NC) end for _, z in { W[3], W[4] } do b(W[1] - 0.3, W[2] + 0.3, 11.62, 11.72, z - 0.36, z + 0.36, "Metal", "#b98a3c", NC) end -- gilt round the well
	end)

	add(2, function()
		for x = 0, 5 do for z = 0, 3 do kit:prop(({ "room_flags_a", "room_flags_b", "room_flags_c" })[(x * 2 + z) % 3 + 1], CF(-12.085 + x * 4.83, 0.02, 26.7 + z * 5.4) * A(0, (x + z) % 2 * 180, 0)) end end
		b(-14.95, 14.95, -0.5, -0.06, 23.8, 46.3, "Slate", "#4a443c")
		wz(-14.75, 24.8, 46, 0, 10.5, 0.5, {}, "Brick", "#7a5a4a")
		wz(14.75, 24.8, 46, 0, 10.5, 0.5, { { 36, 41, 0, 8.6 } }, "Brick", "#7a5a4a")
		wx(46, -15, 15, 0, 10.5, 0.8, { { -2.6, 1.4, 0, 7.6 }, { 2.8, 7.4, 3.6, 8.8 } }, "Brick", "#7a5a4a")
		b(-2.6, 1.4, 0, 7.6, 45.8, 46.1, "WoodPlanks", "#5d4a34")
		S.leaded(kit, CF(5.1, 3.6, 46) * A(0, 180, 0), 4.6, 5.2, 2, { step = 1.5 })
		for _, s in { -1, 1 } do
			kit:box(CF(0, 13.4, 35.4 + s * 5.5) * A(s * 29, 0, 0), V(30.4, 0.3, 12.6), "WoodPlanks", "#6b4a30")
			kit:box(CF(0, 13.75, 35.4 + s * 5.5) * A(s * 29, 0, 0), V(31, 0.3, 13), "RoofShingles", "#6b4a3a")
		end
		for i = 0, 5 do local x = -13.8 + i * 5.52 beam({ x, 10.5, 25 }, { x, 16.1, 35.4 }, 0.5, 0.7) beam({ x, 16.1, 35.4 }, { x, 10.5, 45.8 }, 0.5, 0.7) beam({ x, 10.4, 25 }, { x, 10.4, 45.8 }, 0.6, 0.8) end
		for _, x in { -14.7, 14.7 } do kit:wedge(CF(x, 13.2, 30.1), V(0.5, 5.6, 10.6), "Brick", "#7a5a4a") kit:wedge(CF(x, 13.2, 40.7) * A(0, 180, 0), V(0.5, 5.6, 10.6), "Brick", "#7a5a4a") end
		-- the fire stands at the end of the line from the street door
		prop("room_forge", -8, 0, 43.9, 0, 1, { 7.2, 9, 3.4 })
		b(-9.6, -6.4, 9.6, 19, 43.8, 45.6, "Brick", "#6d4537")
		kit:light(CF(-8, 2.7, 41.5), { color = "#ff8a3a", brightness = 2, range = 22, shadow = true }) kit:light(CF(-8, 2.7, 43), { color = "#ff7a30", brightness = 1.6, range = 2.6, name = "Coals" })
		for _, n in { "bench_plain_bench", "bench_plain_lathe", "bench_plain_rack", "bench_plain_lamp" } do kit:prop(n, CF(-12.4, 0, 32) * A(0, -90, 0)) end
		kit:prop("room_benchtop", CF(-12.4, 0, 32) * A(0, -90, 0)) kit:prop("room_shavings", CF(-10.5, 0.03, 32.2) * A(0, 84, 0)) kit:prop("room_shavings_s", CF(0.4, 0.03, 36.4) * A(0, 30, 0)) kit:prop("room_shavings_s", CF(5.2, 0.03, 29.4) * A(0, 170, 0))
		kit:solid(CF(-12.6, 2, 32), V(3.4, 4, 9.6))
		prop("room_table", 2.4, 0, 33.6, 0, 1.4, { 5, 4, 5 })
		kit:prop("jar_samples", CF(1.2, 4.2, 34.2)) kit:prop("wandbox_open", CF(3.4, 4.2, 32.8) * A(0, 30, 0), { colors = { box = "#7a4a44" } }) kit:prop("room_candles", CF(2.4, 4.2, 33.6)) kit:prop("room_plane", CF(0.6, 4.2, 32.9) * A(0, 35, 0)) kit:prop("room_saw", CF(1.7, 4.2, 32.2) * A(0, 100, 0)) kit:prop("room_hammer", CF(4.3, 4.2, 33.9) * A(0, -50, 0)) kit:prop("room_vice", CF(0.3, 4.2, 34) * A(0, 60, 0)) kit:prop("room_potions", CF(3, 4.2, 34.8) * A(0, -8, 0), nil, 0.95)
		kit:prop("room_target", CF(11.2, 4.6, 45.36))
		-- a maker's own walls (front, 2 Jan): the longest two in the room were bare
		kit:prop("room_toolrail", CF(-14.55, 6.6, 39.2) * A(0, -90, 0)) kit:prop("room_drying", CF(3.6, 6.25, 25.45) * A(0, 180, 0))
		b(8.4, 14, 0, 8.4, 45.4, 45.6, "WoodPlanks", "#4a3a2c")
		rail(8, 32, 8, 43.6, 0)
		kit:prop("room_billets", CF(3.4, 0, 26.6))
		kit:solid(CF(3.3, 3, 26.5), V(7, 6, 3.4))
		prop("real_barrel", 6.6, 0, 41.8, 0, 0.95, { 2, 3, 2 }) prop("real_sack", 5.4, 0, 44.4) prop("barrel_wands", -13, 0, 26.6, 0, 1, { 2, 3, 2 })
		lamp(-9.8, 10, 31.6, 1.2, 20) lamp(2.4, 10, 33.6, 1.3, 20, true) lamp(11, 10, 30.4, 1, 18) lamp(-3.4, 10, 40, 0.9, 16)
	end)
	untilStep(3, 2, function() b(14.6, 14.9, 0, 8.6, 36, 41, "WoodPlanks", "#5d4a34") end)
	if step < 3 then F.yard(kit, 15) end

	-- ══ 3 THE LONG HALL ════════════════════════════════════════════════════════════════════════════════════════
	local G0, G1, Z0, Z1 = 15.2, 43.4, 3.4, 45.6
	local eave = step >= 6 and 43.5 or 15
	local WALL = "#4a382b"
	add(3, function()
		boards(G0, G1, 0, Z0, Z1, DARKS) b(14.9, 44.4, -0.62, -0.32, 2.8, 46.4, "Slate", "#1c1712", { shadow = false }) -- no daylight under the walls
		b(14.4, 15.4, -0.5, 0.02, 9.3, 14.9, "Limestone", "#7d766a") b(14.4, 15.4, -0.5, 0.02, 36, 41, "Limestone", "#7d766a") -- thresholds
		-- panelling over the flank of the front, which comes a hand's breadth into this room
		b(15.4, 16.1, 0, 13.4, 3.4, 9, "WoodPlanks", WALL) b(15.4, 16.1, 10.1, 13.4, 9, 12.4, "WoodPlanks", WALL)
		-- the walls stop at a low roof now; the crown carries them up
		local east, tall = {}, step >= 6
		for i = 0, 4 do table.insert(east, { 5.6 + i * 8.2, 10.8 + i * 8.2, 3.6, 11.6 }) end
		wz(43.8, 3, 46, 0, 15, 0.8, east, "WoodPlanks", WALL)
		wx(3, 15, 44.2, 0, 15, 0.8, { { 21, 38, 3.2, tall and 15 or 12.6 } }, "WoodPlanks", WALL)
		wx(46, 15, 44.2, 0, 15, 0.8, { { 25, 34, 4, 11.6 } }, "WoodPlanks", WALL)
		wz(15.2, 24.8, 46, 10.5, 15, 0.4, {}, "WoodPlanks", WALL)
		wz(15.2, 3, 24.8, 13.2, 15, 0.4, {}, "WoodPlanks", WALL)
		for _, h in east do S.leaded(kit, CF(43.8, 3.6, (h[1] + h[2]) / 2) * A(0, -90, 0), 5.2, 8, 2, { step = 1.9, frame = "#3a2c24" }) end
		S.leaded(kit, CF(29.5, 4, 46) * A(0, 180, 0), 9, 7.6, 3, { step = 1.9, frame = "#3a2c24" })
		if not tall then -- OUR BIGGEST WINDOW (front, 2 Jan): from the Lane it was a plank shed with five dark panes. Now it is the shop's: its green, its gold, its name, and a lamp that stays on for the street
			local GREEN = "#2f4a38"
			S.leaded(kit, CF(29.5, 3.2, 3), 17, 9.4, 5, { step = 1.9, frame = GREEN })
			b(20.2, 38.8, 0.5, 2.9, 2.35, 2.62, "Wood", GREEN, { collide = false }) b(19.9, 39.1, 0, 0.55, 2.15, 2.6, "Wood", "#26382c", { collide = false })
			for i = 0, 5 do b(20.9 + i * 3.02, 23.1 + i * 3.02, 0.95, 2.5, 2.22, 2.4, "Wood", "#35543f", { collide = false, shadow = false }) end
			for _, x in { 19.95, 38.45 } do b(x, x + 0.6, 0, 12.9, 2.3, 2.66, "Wood", GREEN, { collide = false }) end
			b(19.6, 39.4, 12.9, 13.25, 1.9, 2.7, "Wood", GREEN, { collide = false })
			local N = CF(29.5, 13.95, 2.25) * A(-4, 0, 0)
			kit:box(N, V(13.4, 1.35, 0.16), "Wood", "#1f3327", { collide = false }) for _, y in { -0.72, 0.72 } do kit:box(N * CF(0, y, -0.04), V(13.7, 0.12, 0.26), "Wood", "#35543f", { collide = false, shadow = false }) end
			kit:text(N * CF(0, 0, -0.1), V(12.6, 1.05, 0.02), "Wands tried, mirrors consulted", { trans = 1, color = "#d8b25c", font = "Fondamento", mat = "Wood" })
			for _, x in { 20.25, 38.75 } do kit:box(CF(x, 11.2, 1.75), V(0.1, 0.1, 1.1), "Metal", "#2a2523", { collide = false, shadow = false }) kit:prop("real_lantern", CF(x, 9.9, 1.3) * A(0, x * 7, 0)) end
			kit:light(CF(20.25, 9.9, 1), { color = "#ffc27a", brightness = 1.5, range = 15, name = "StreetLight" }) kit:light(CF(38.75, 9.9, 1), { color = "#ffc27a", brightness = 1.5, range = 15, name = "StreetLight" })
			local _, l = kit:light(CF(29.5, 9.6, 6.2), { color = "#ffbd74", brightness = 4, range = 24, name = "WindowLamp" })
			l.Parent:SetAttribute("Street", true) -- client/Windows leaves it alone when nobody is in
		end
		-- a compass let into the floor: the clear middle where, one night, it will all be settled
		kit:prop("room_compass", CF(29.5, 0.055, 25))
		for _, z in { 20.4, 29, 37.6 } do bay(15.6, 0, z, -90, z == 37.6 and "shop_bay_slim" or nil) end
		for _, x in { 20.6, 38.6 } do bay(x, 0, 45.4, 0) end
		prop("display_case", 23.6, 0, 9.6, 0, 1, { 5.2, 4.5, 2.4 }) prop("statue_founder", 29.5, 0, if WINDOW and step >= 6 then 8.9 else 6.4, 180, 0.72, { 2.6, 7, 2.6 })
		prop("room_table", 40, 0, 35.8, 0, 1, { 3.6, 3, 3.6 }) kit:prop("globe", CF(40, 3, 35.8)) kit:prop("room_armchair", CF(39.6, 0, 40) * A(0, 130, 0)) kit:prop("inner_rug", CF(24.6, 0.04, 14.5) * A(0, 90, 0))
		-- the tall mirror (S5): a cabinet six studs deep behind the glass. Something needs room to stand in there
		odd("Mirror", "S5", function()
			b(37.3, 43.4, 0, 0.4, 21, 25.4, "Wood", C.dark) b(37.3, 43.4, 8.8, 9.4, 21, 25.4, "Wood", C.walnut)
			for _, z in { 21, 25.1 } do b(37.3, 43.4, 0, 9, z, z + 0.3, "Wood", C.walnut) end
			b(37.1, 37.5, 0, 9, 20.8, 21.7, "Wood", C.walnut) b(37.1, 37.5, 0, 9, 24.7, 25.6, "Wood", C.walnut) b(37.1, 37.5, 0, 0.8, 21.7, 24.7, "Wood", C.walnut)
			kit:prop("room_mirror", CF(37.38, 0.8, 23.2) * A(0, 90, 0)) kit:solid(CF(37.5, 4.8, 23.2), V(0.2, 8, 3))
		end)
		for _, z in { 19, 27.6, 36.2 } do for _, x in { 20.6, 38.4 } do prop("column_carved", x, 0, z, 0, 1.08) kit:solid(CF(x, 6.5, z), V(1.5, 13, 1.5)) kit:prop("room_candles", CF(x + (x < 30 and 1.37 or -1.37), 7.27, z), nil, 0.8) kit:prop("room_sconce", CF(x + (x < 30 and 0.62 or -0.62), 7.3, z) * A(0, x < 30 and -90 or 90, 0)) end end
		kit:light(CF(22.6, 8.6, 23), { brightness = 1.1, range = 22, color = "#ffb870" }) kit:light(CF(36.4, 8.6, 32), { brightness = 1.1, range = 22, color = "#ffb870" })
		lamp(29.5, 13, 41.6, 1, 20) lamp(18.6, 12.8, 12, 1.1, 20) lamp(35.6, 12.8, 14, 1.2, 20, true)
	end)
	untilStep(6, 3, function()
		b(G0, 44.2, 14.6, 15, 3, 46, "WoodPlanks", "#3f2d22")
		for z = 6, 44, 6.2 do b(15.4, 43.4, 13.4, 14.6, z - 0.4, z + 0.4, "Wood", "#2f221b", NC) end
		for _, s in { -1, 1 } do kit:wedge(CF(29.6 + s * 7.3, 18, 24.5) * A(0, -90 * s, 0), V(43.6, 6, 14.6), "Slate", "#4b4a52", { collide = false }) end
		kit:prop("chandelier", CF(29.5, 14.4, 25), nil, 1.1) kit:light(CF(29.5, 8.8, 25), { brightness = 1.8, range = 30, shadow = true })
	end)

	-- ══ 4 THE VAULT ════════════════════════════════════════════════════════════════════════════════════════════
	add(4, function()
		local ST = { "#8a8377", "#7d766a", "#958d80" }
		spiral(st, LOW, 0, 220, -300, 0)
		-- the landing where the way up and the way down meet
		b(st.x - 1.6, st.x + 2.4, -0.4, 0, wellZ[1], wellZ[1] + 1.5, "WoodPlanks", "#5d3d28")
		rail(wellX[1], wellZ[1] + 0.2, wellX[1], wellZ[2], 0) rail(wellX[1], wellZ[1], st.x - 1.9, wellZ[1], 0)
		b(-14.5, 14.5, LOW - 0.6, LOW - 0.06, 6.4, 24.8, "Slate", "#4a443c") for x = 0, 5 do for z = 0, 3 do kit:prop(({ "room_flags_b", "room_flags_c", "room_flags_a" })[(x * 2 + z) % 3 + 1], CF(-12.085 + x * 4.83, LOW + 0.02, 8.7 + z * 5.4) * A(0, (x + z) % 2 * 180, 0)) end end
		b(0.5, 15, LOW, -0.6, 24.2, 24.8, "Limestone", ST[1]) kit:solid(CF(-7.2, LOW + 6, 24.5), V(15.4, 12, 0.6)) kit:solid(CF(-7.2, LOW + 6, 6.7), V(15.4, 12, 0.6)) kit:solid(CF(-14.7, LOW + 6, 15.6), V(0.6, 12, 18)) b(14.4, 15, LOW, -0.6, 11.6, 24.6, "Limestone", ST[2]) b(0.6, 15, LOW, -0.6, 11.4, 12, "Limestone", ST[1])
		wz(0.42, 6.6, 24.4, LOW, -0.6, 0.86, { { 14.6, 20.6, 0, 7.6 } }, "Limestone", "#8a8377")
		-- the room itself: blocks that stand out of the walls, a barrel of narrow stones on three ribs, dressed stone round the way in
		kit:prop("room_vault_wall", CF(-7.42, LOW, 24.18)) kit:prop("room_vault_wall2", CF(-7.42, LOW, 7.02) * A(0, 180, 0)) kit:prop("room_vault_end", CF(-14.38, LOW, 15.6) * A(0, -90, 0)) kit:prop("room_vault_end2", CF(-0.47, LOW, 15.6) * A(0, 90, 0)) kit:prop("room_vault_roof", CF(-7.42, LOW, 15.6)) kit:prop("room_vault_door", CF(0.1, LOW, 17.6) * A(0, 90, 0))
		-- S9: the tall clock, with hands and a pendulum of its own, by the arch: the door and the counter both see it
		odd("Clock", "S9", function() kit:prop("room_clock", CF(-4.1, 0, 23.1), nil, 1) end)
		for _, h in { { "ClockHour", 0.42, 0.09, 62 }, { "ClockMinute", 0.62, 0.06, -80 } } do odd(h[1], "S9", function() kit:box(CLOCK * A(0, 0, h[4]) * CF(0, h[2] / 2, 0), V(h[3], h[2], 0.03), "Metal", "#1a1512", NC) end, CLOCK) end
		-- S10: the records book on its stand, and the line that should not be there
		kit:post(CF(-6.1, 1.6, 17.6), 0.35, 3.2, "Wood", C.walnut, NC) kit:post(CF(-6.1, 0.12, 17.6), 1.4, 0.24, "Wood", C.walnut, NC)
		odd("Records", "S10", function()
			local at = CF(-6.1, 3.3, 17.6) * A(-24, -90, 0)
			kit:box(at, V(2.1, 0.14, 1.5), "Leather", "#5a2a1e", NC) kit:box(at * CF(0, 0.1, 0), V(1.96, 0.1, 1.38), "SmoothPlastic", "#eadfbd", NC)
			for _, w in { { "Right_S10", true, "Tuesday\nMrs Tallow, ash and feather\nMr Quill, oak\n" }, { "Wrong_S10", false, "Tuesday\nMrs Tallow, ash and feather\nMr Quill, oak\nthe one who comes today" } } do
				S.toggle(kit, w[1], w[2], function() local p = kit:text(at * CF(0, 0.17, 0) * A(90, 0, 180), V(1.8, 1.24, 0.03), w[3], { back = "#efe5c6", color = "#2a2140", font = "Kalam", mat = "SmoothPlastic" }) p:FindFirstChildOfClass("SurfaceGui").Enabled = w[2] end)
			end
		end)
		kit:prop("vault_door", CF(1.4, LOW, 23) * A(0, 90, 0), nil, 0.62)
		for i = 0, 6 do
			local t = math.rad(-108 + i * 36)
			local x, z = -7.6 - math.cos(t) * 4.9, 15.6 + math.sin(t) * 5.6
			kit:prop("room_plinth", CF(x, LOW + 0.02, z) * A(0, i * 90 + (i % 3) * 4 - 4, 0), nil, 0.98 + (i * 37 % 5) * 0.008) kit:solid(CF(x, LOW + 1.55, z), V(1.6, 3.1, 1.6))
			kit:marker("Plinth" .. (i + 1), CF(x, LOW + 3.2, z))
		end
		bay(-14, LOW, 15.6, -90, "shop_bay_slim") prop("room_hoard", -3, LOW, 10, 0, 0.72) prop("real_crate", 3.2, LOW, 13.6, 10, 1, { 2, 2, 2 }) prop("real_barrel", 5.8, LOW, 13.4, 0, 1, { 2, 3, 2 }) kit:prop("inner_rug", CF(-7.6, LOW + 0.02, 15.6) * A(0, 90, 0), nil, 0.62)
		lamp(-7.6, -1.35, 15.6, 1.4, 22, true) lamp(5, -2.4, 18.4, 1.1, 20) kit:light(CF(st.x, -4, st.z - 3), { brightness = 0.8, range = 12, color = "#ffb870" })
		b(0.8, wellX[1], -1, -0.52, 12, 24.2, "WoodPlanks", "#4a3323", { shadow = false })
	end)

	-- ══ 5 UPSTAIRS ═════════════════════════════════════════════════════════════════════════════════════════════
	local VO = { -10.6, 5.6, 12.8, 20.4 } -- the hole over the counter
	add(5, function()
		-- the front's first floor and attic are solid blocks: hollow them out
		for _, d in kit.model:GetDescendants() do
			if d:IsA("BasePart") and d.Material.Name == "Plaster" then
				local z, y = d.Size, d.CFrame.Position.Y
				if y > 13.3 and z.X > 28 and z.Z > 5 then d:Destroy() end
			end
		end
		boards(-14.5, W[1], UP, -1.2, VO[3], OAKS) boards(W[2], 14.5, UP, -1.2, VO[3], OAKS) boards(W[1], W[2], UP, -1.2, W[3], OAKS) boards(W[1], W[2], UP, W[4], VO[3], OAKS)
		-- the well's frame: two trimmers and two headers of walnut, a moulding under them, and the gallery's rail round it
		for _, x in { W[1], W[2] } do b(x - 0.32, x + 0.32, 11.7, UP + 0.06, W[3] - 0.3, W[4] + 0.3, "Wood", C.walnut, NC) end
		for _, z in { W[3], W[4] } do b(W[1] - 0.3, W[2] + 0.3, 11.7, UP + 0.06, z - 0.32, z + 0.32, "Wood", C.walnut, NC) end
		for _, q in { { W[1], W[3], W[2], W[3] }, { W[1], W[4], W[2], W[4] }, { W[1], W[3], W[1], W[4] }, { W[2], W[3], W[2], W[4] } } do rail(q[1], q[2], q[3], q[4], UP) end
		boards(-14.5, VO[1], UP, VO[3], 24, OAKS) boards(VO[1], VO[2], UP, VO[4], 24, OAKS) b(VO[2], wellX[1], UP - 0.5, UP, VO[3], 24, "WoodPlanks", OAKS[1]) b(wellX[1], 14.5, UP - 0.5, UP, VO[3], wellZ[1], "WoodPlanks", OAKS[2])
		b(11, 14.5, UP - 0.5, UP, wellZ[1], wellZ[1] + 2, "WoodPlanks", OAKS[1]) -- the last stair steps off here
		local wins = {}
		for i, x in { 3.4, 6.4, 9.4 } do table.insert(wins, { x - 1.2, x + 1.2, 1.7, if i == 2 then 6.6 else 6 }) end -- the three in front's gable, measured from her mesh
		wx(-0.85, -15, 15, 13.2, 21.2, 0.5, wins, "Plaster", PL) -- behind the front's own face: at -1.3 it stood in front of the timbers and of two lit windows, and the dearer shop looked the poorer from the Lane (31 Dec)
		wz(-14.75, -1.5, 24.8, 13.2, 21.2, 0.5, {}, "Plaster", PL) wz(14.75, -1.5, 24.8, 13.2, 21.2, 0.5, { { 9.3, 14.9, 0.6, 7.6 } }, "Plaster", PL)
		wx(24.4, -15, 15, 13.2, 21.2, 0.8, { { -6.4, 4.4, 4.2, 8 } }, "Plaster", PL)
		-- a ceiling under the front's two roofs; the timber casing is where their valley comes through (front_base, x -8..-3.6, down to 20.2)
		b(-14.5, 14.5, 23.4, 23.6, -1.2, 12, "WoodPlanks", "#6b4a30", { shadow = false })
		b(-8.2, -3.4, 20.15, 23.4, -0.9, 11.8, "SmoothPlastic", "#0d0a08") for i = 0, 6 do local x0 = -8.4 + i * 0.743 b(x0, x0 + 0.72, 19.93, 20.13, -1, 12, "WoodPlanks", pick({ C.walnut, "#5a4030", "#4d3728" }), NC) end for _, x in { -8.4, -3.2 } do b(x - 0.1, x + 0.1, 20, 23.4, -1, 12, "WoodPlanks", C.walnut, NC) end b(-8.55, -3.05, 19.85, 20.45, 11.8, 12.05, "Wood", C.walnut, NC) -- boxed in with boards b(12.2, 14.5, 18.9, 23.4, -1, 12, "WoodPlanks", "#6b4a30")
		b(-14.5, 14.5, 21.2, 23.6, -1.55, -1.05, "Plaster", PL) for _, s2 in { -1, 1 } do b(s2 * 14.75 - 0.25, s2 * 14.75 + 0.25, 21.2, 23.6, -1.5, 12, "Plaster", PL) kit:wedge(CF(s2 * 5.45, 26.5, 11.9) * A(0, -90 * s2, 0), V(0.3, 6, 10.9), "Plaster", PL) end
		for _, z in { 2.6, 7.4 } do b(-14.4, 12.2, 22.5, 23.4, z - 0.35, z + 0.35, "Wood", C.walnut, NC) end
		-- a gable over the counter, with the great north window
		for _, s in { -1, 1 } do
			kit:box(CF(s * 7.4, 25.5, 18.4) * A(0, 0, -s * 29.5), V(17.6, 0.3, 13.2), "WoodPlanks", "#6b4a30", { collide = false }) kit:box(CF(s * 7.4, 25.9, 18.4) * A(0, 0, -s * 29.5), V(18.2, 0.3, 13.8), "RoofShingles", "#6b4a3a", { collide = false })
			kit:wedge(CF(s * 9.9, 24.1, 24.4) * A(0, -90 * s, 0), V(0.8, 5.8, 10.2), "Plaster", PL)
		end
		S.leaded(kit, CF(-1, 17.4, 24.4) * A(0, 180, 0), 10.6, 10.4, 4, { step = 1.5, frame = "#3a2c24" })
		for _, z in { 13, 17.2, 21.4 } do beam({ -14.4, 21.4, z }, { 14.4, 21.4, z }, 0.6, 0.9) for _, s in { -1, 1 } do beam({ s * 14.4, 21.2, z }, { 0, 29.6, z }, 0.5, 0.7) end end
		for _, q in { { VO[1], VO[3], VO[2], VO[3] }, { VO[1], VO[3], VO[1], VO[4] }, { VO[1], VO[4], VO[2], VO[4] }, { VO[2], VO[3], VO[2], VO[4] }, { wellX[1], wellZ[1], wellX[1], wellZ[2] }, { wellX[1], wellZ[1], 10.4, wellZ[1] } } do rail(q[1], q[2], q[3], q[4], UP) end
		kit:prop("chandelier", CF(-2.5, 21.2, 16.6), nil, 1.1) kit:light(CF(-2.5, 15.6, 16.6), { brightness = 1.8, range = 26, shadow = true })
		-- fitting room
		kit:cyl(CF(8.6, UP + 0.15, 3.2) * A(0, 0, 90), 6.2, 0.3, "Wood", C.walnut) kit:cyl(CF(8.6, UP + 0.32, 3.2) * A(0, 0, 90), 5.2, 0.06, "Fabric", C.velvet, NC)
		kit:prop("room_curtain", CF(8.6, UP, 3.4), nil, 0.97)
		prop("cash_desk", -6.8, UP, 3, 180, 0.9, { 4.4, 4, 2.6 }) kit:prop("records_book", CF(-6.8, UP + 3.2, 3.2)) kit:prop("room_throne", CF(-6.8, UP, 0.7) * A(0, 180, 0), nil, 0.86)
		bay(-14.3, UP, 4, -90, "shop_bay_low") prop("room_cabinet", -11.4, UP, 22.3, 0, 0.84, { 5.2, 7, 3.2 }) kit:prop("room_candelabra", CF(-8.2, UP + 3.05, 2.5), nil, 0.8)
		-- S12: room for one step more at the top of the stair. S13: a blank stretch of wall across the well, a real cupboard beside it, and the door that is not there
		wrong("S12", function() b(11.2, 14.4, UP, UP + 0.46, 13.6, 15, "WoodPlanks", "#6b4a30") end)
		odd("Cupboard", "S13", function() b(-14.5, -13.2, UP, UP + 7, 9.4, 12.4, "Wood", C.walnut) b(-13.2, -13.1, UP + 0.4, UP + 6.7, 9.6, 12.2, "WoodPlanks", "#5d4a34", NC) b(-13.1, -12.95, UP + 3.2, UP + 3.6, 12, 12.15, "Metal", C.brass, NC) end)
		wrong("S13", function()
			b(-14.5, -14.3, UP, UP + 7.6, 14.6, 18.8, "Wood", C.dark) b(-14.35, -14.2, UP + 0.12, UP + 7.2, 15, 18.4, "WoodPlanks", "#4a3a2c") b(-14.3, -14.16, UP, UP + 0.12, 15, 18.4, "Neon", "#ffc48a", NC)
			b(-14.2, -14, UP + 3.4, UP + 3.8, 15.3, 15.5, "Metal", C.brass, NC) kit:light(CF(-13.6, UP + 0.4, 16.7), { brightness = 0.7, range = 7 })
		end)
		kit:marker("OddDoor", CF(-13, UP, 16.7) * A(0, -90, 0))
		kit:prop("silver_bell", CF(-3.6, UP, 23), nil, 1.2) prop("workbench", -5, UP, 23, 0, 0.5) kit:prop("inner_rug", CF(-9, UP + 0.02, 8.6), nil, 0.6)
		lamp(-7, 21, 6.4, 1.1, 20) lamp(9, 21, 9, 1.1, 20) lamp(10.3, 21, 14, 0.8, 16)
	end)
	untilStep(6, 5, function() b(14.6, 14.9, UP, 20.8, 9.3, 14.9, "WoodPlanks", "#5d4a34") end) -- a door on to nothing, until there is a balcony

	-- ══ 6 THE CROWN ════════════════════════════════════════════════════════════════════════════════════════════
	add(6, function()
		-- the same walls, carried up
		local up1, up2 = {}, {}
		for i = 0, 4 do table.insert(up1, { 5.6 + i * 8.2, 10.8 + i * 8.2, 2.6, 11.4 }) table.insert(up2, { 5.8 + i * 8.2, 10.6 + i * 8.2, 17.6, 24.6 }) end
		wz(43.8, 3, 46, 15, 43.5, 0.8, { table.unpack(up1) }, "WoodPlanks", WALL)
		wx(3, 15, 44.2, 15, 43.5, 0.8, { { 21, 38, 0, 13.4 } }, "WoodPlanks", WALL)
		wx(46, 15, 44.2, 15, 43.5, 0.8, { { 25, 34, 2.4, 12 } }, "WoodPlanks", WALL)
		wz(15.2, 3, 46, 21.2, 43.5, 0.4, {}, "WoodPlanks", WALL) wz(15.2, 24.8, 46, 15, 21.2, 0.4, {}, "WoodPlanks", WALL)
		S.leaded(kit, CF(29.5, 3.2, 3), 17, 25.2, 5, { step = 2.4, frame = "#2f4a38", transom = 0.8 })
		for _, h in up1 do S.leaded(kit, CF(43.8, 17.6, (h[1] + h[2]) / 2) * A(0, -90, 0), 5.2, 8.8, 2, { step = 2.2, frame = "#3a2c24" }) end
		S.leaded(kit, CF(29.5, 17.4, 46) * A(0, 180, 0), 9, 9.6, 3, { step = 2.2, frame = "#3a2c24" })
		b(15.4, 18.5, 19.8, 24.3, 3.4, 12.8, "Wood", "#2f221b") -- the front's eave, boxed in
		-- first balcony, level with the upstairs
		local BX, BE, BN = 20.6, 38.4, 40.8
		boards(14.6, BX, UP, 7.6, Z1, DARKS) boards(BE, G1, UP, 17.8, Z1, DARKS) boards(BX, BE, UP, BN, Z1, DARKS) b(35.6, G1, UP - 0.5, UP, hs.z + hs.r + 0.1, 17.8, "WoodPlanks", DARKS[1])
		rail(BX, 7.6, BX, BN, UP) rail(BX, BN, BE, BN, UP) rail(BE, 18.2, BE, BN, UP) rail(15.4, 7.6, BX, 7.6, UP) rail(35.6, 16.2, 35.6, 17.8, UP) rail(35.6, 17.9, BE, 17.9, UP)
		-- second balcony
		boards(15.4, 20, TOP, 3.4, Z1, DARKS) boards(39, G1, TOP, 16.2, Z1, DARKS) boards(20, 39, TOP, 40, Z1, DARKS) b(36.6, 41.6, TOP - 0.5, TOP, 15.4, 16.2, "WoodPlanks", DARKS[1]) b(36.6, 39, TOP - 0.5, TOP, 16.2, 17.8, "WoodPlanks", DARKS[1])
		rail(20, 3.6, 20, 40, TOP) rail(20, 40, 39, 40, TOP) rail(39, 18, 39, 40, TOP) rail(36.6, 17.9, 39, 17.9, TOP) rail(36.6, 16.4, 36.6, 17.8, TOP)
		for _, x in { 20.6, 38.4 } do for _, z in { 19, 27.6, 36.2 } do kit:post(CF(x, UP + 6.7, z), 0.8, 13.4, "Wood", "#2f221b") end end
		spiral(hs, 0, UP, 150, 300, 0) spiral(hs, UP, TOP, 90, 350, 3)
		for _, z in { 22, 30.6, 39 } do bay(15.6, UP, z, -90, "shop_bay_far") bay(15.6, TOP, z, -90, "shop_bay_far") end bay(15.6, TOP, 9, -90, "shop_bay_far")
		for _, x in { 20, 39 } do bay(x, UP, 45.4, 0, "shop_bay_far") bay(x, TOP, 45.4, 0, "shop_bay_far") end
		kit:prop("ladder_rail", CF(17.5, 0, 24.6) * A(0, -90, 0)) kit:prop("ladder_rail", CF(17.5, TOP, 26) * A(0, -90, 0))
		-- S15: thirteen dead lamps along the balcony's edge, one for each shop that stood here before
		kit:cyl(CF(29.5, 9.7, 40.4), 0.14, 17.2, "Metal", C.iron, NC)
		for i = 0, 2 do kit:post(CF(22 + i * 7.5, 11.3, 40.4), 0.1, 3.2, "Metal", C.iron, NC) end
		odd("DeadLamps", "S15", function()
			for i = 0, 12 do
				local x = 21.5 + i * 1.333
				kit:post(CF(x, 9.35, 40.4), 0.05, 0.7, "Metal", C.iron, NC) kit:post(CF(x, 8.98, 40.4), 0.62, 0.12, "Metal", C.iron, NC) kit:post(CF(x, 8.45, 40.4), 0.46, 0.95, "Glass", "#2b2a28", { trans = 0.25, collide = false }) kit:post(CF(x, 7.93, 40.4), 0.62, 0.12, "Metal", C.iron, NC)
				kit:post(CF(x, 8.15, 40.4), 0.12, 0.4, "SmoothPlastic", "#171412", NC)
				b(x - 0.6, x + 0.6, 7.25, 7.7, 40.36, 40.44, "Metal", "#6b5530", NC)
			end
		end)
		S.toggle(kit, "Wrong_S15", false, function()
			for i, n in { "Orla Penhallow", "J. Quennell", "Tib Marrow", "Hesper Vane", "Old Dunstan", "Isolde Pike", "NOBODY YET", "Corwin Ashe", "Widow Larch", "Ned Fallow", "Prudence Hale", "A. Thorne", "Lowell Grig" } do
				local p = kit:text(CF(20.167 + i * 1.333, 7.475, 40.33), V(1.2, 0.45, 0.05), n, { back = "#6b5530", color = "#f6e3a8", font = "Fondamento", mat = "Metal" })
				p.Name = "Name" .. i
				p:FindFirstChildOfClass("SurfaceGui").Enabled = false
			end
		end)
		-- the roof on its trusses, with a glass lantern in it
		for _, s in { -1, 1 } do
			kit:box(CF(29.5 + s * 10.9, 46.1, 24.5) * A(0, 0, -s * 38), V(9.4, 0.4, 43.6), "WoodPlanks", "#3a2a20", { collide = false }) kit:box(CF(29.5 + s * 10.9, 46.6, 24.5) * A(0, 0, -s * 38), V(10, 0.4, 44.6), "Slate", "#4b4a52", { collide = false })
			for _, q in { { 8.6, 10.4 }, { 40.4, 11.4 } } do kit:box(CF(29.5 + s * 3.7, 51.7, q[1]) * A(0, 0, -s * 38), V(9.4, 0.5, q[2]), "Slate", "#4b4a52", { collide = false }) end
			kit:box(CF(29.5 + s * 3.7, 51.7, 24.3) * A(0, 0, -s * 38), V(9.4, 0.12, 21), "Glass", "#8fa8d8", { trans = 0.55, collide = false, shadow = false })
			for i = 0, 7 do kit:box(CF(29.5 + s * 3.7, 51.6, 13.8 + i * 3) * A(0, 0, -s * 38), V(9.4, 0.3, 0.2), "Metal", C.iron, NC) end
			for _, z in { 3, 46 } do kit:wedge(CF(29.5 + s * 7.3, 49.2, z) * A(0, -90 * s, 0), V(0.8, 11.4, 14.6), "WoodPlanks", WALL) end
		end
		for z = 6, 44, 6.4 do for _, s in { -1, 1 } do beam({ 29.5 + s * 14, 43.4, z }, { 29.5, 54.4, z }, 0.6, 0.9, "#2f221b") beam({ 29.5 + s * 13.8, 38.6, z }, { 29.5 + s * 7.6, 48, z }, 0.6, 0.7, "#2f221b") end beam({ 15.6, 43.5, z }, { 43.4, 43.5, z }, 0.6, 1, "#2f221b") end
		odd("Skeleton", "S14", function() kit:prop("dragon_skeleton", CF(29.5, 36, 25) * A(0, 14, 0), nil, 0.5) end, CF(29.5, 36, 25) * A(0, 14, 0) * CF(0, 0, -11)) -- the piece called skull turns about the Pivot
		kit:prop("chandelier", CF(29.5, 27, 25), nil, 1.9) kit:post(CF(29.5, 35, 25), 0.12, 16, "Metal", C.iron, NC) kit:light(CF(29.5, 18, 25), { brightness = 2.4, range = 42, shadow = true })
		kit:light(CF(29.5, 46, 24), { color = C.dusk, brightness = 1.4, range = 40 })
		lamp(18.2, 26.6, 26, 1.1, 22) lamp(41, 26.6, 26, 1, 22) lamp(29.5, 26.6, 43, 1, 20) lamp(18, 39, 24, 1, 22) lamp(41, 39, 30, 1, 22)
	end)
	for n, m in One.markers(step) do kit:marker(n, kit.look(V(m[1], m[2], m[3]), V(m[4], m[2], m[5]))) end
	-- the town's dresser takes the weight-bearing out of small stones (thresholds) and of planks shorter than a stride (stair treads): what could be stood on before it must still be there after it
	local bear = {}
	for _, p in kit.model:GetDescendants() do if p:IsA("BasePart") and p.CanCollide and p.ClassName == "Part" and p.Shape.Name == "Block" and p.Transparency < 1 and p.Size.X * p.Size.Y * p.Size.Z < 60 then table.insert(bear, { p, p.CFrame, p.Size, p.Parent }) end end
	require("./town").real(kit, Kit, { lane = false }) -- the front and the neighbours wear real timber, plaster and tiles (ground chat's world/lib/town.luau; added by the old PM chat)
	local sol = {}
	for _, p in kit.model:GetDescendants() do if p:IsA("BasePart") and p.Name == "Solid" then local q = p.CFrame.Position sol[string.format("%.1f,%.1f,%.1f", q.X, q.Y, q.Z)] = true end end
	for _, w in bear do
		local q = w[2].Position
		local still = pcall(function() assert(w[1].Parent and w[1].CanCollide) end)
		if not still and w[4].Parent and not sol[string.format("%.1f,%.1f,%.1f", q.X, q.Y, q.Z)] then local old = kit.cur kit.cur = w[4] kit:solid(w[2], w[3]) kit.cur = old end
	end
	for _, p in kit.model:GetDescendants() do if p:IsA("BasePart") and p.Material.Name == "Limestone" and p.CFrame.Position.Y < -0.7 and not string.find(p:GetAttribute("Mesh") or "", "^room_") and math.max(p.Size.X, p.Size.Y, p.Size.Z) > 5 then p:SetAttribute("Skin", "rubble") p.Color = require("@lune/roblox").Color3.fromHex("#b4ab9c") end end -- the vault is built of dressed stone, not of one rock
	for _, p in kit.model:GetDescendants() do -- the gables and loose boxes of plaster behind the shop front take the rooms' own limewash
		local k = p:IsA("BasePart") and p:GetAttribute("Skin")
		if (k == "ochre" or k == "lime" or k == "worn") and p.CFrame.Position.Z > -1.6 and p.Material.Name == "Plaster" then p:SetAttribute("Skin", "room_plaster") p.Color = require("@lune/roblox").Color3.fromHex("#e4d9c8") end
	end
	require("./shop_light").apply(kit, One, step) -- first light, second light, and the evening at the windows
	S.finish(kit) -- what is still a bare part gets its photograph, and round things their worn meshes
	require("./shop_light").tint(kit)
	One.thinShade(kit)
	return kit.model
end
-- a lamp that throws shadows draws every shape in its reach again, six ways round. What lies flat on a wall, on the ground floor or at the back of a shelf throws its shadow on what it lies on: nobody sees it go (speed, 1 Jan 2027)
local FLAT = { "^room_picture", "^room_plinth", "__boxes$", "^room_candles", "^town_is_wand_cushion", "^room_tea__", "^room_hoard__cups", "^room_wall_%d+__back", "^town_is_till__trim", "^town_is_shop_rail_short__rails" }
function One.thinShade(kit)
	local n = 0
	for _, p in kit.model:GetDescendants() do
		if p:IsA("BasePart") and p.CastShadow then
			local m = p:GetAttribute("Mesh") or ""
			local off = string.match(m, "^town_planks") and p.CFrame.Position.Y < 0.6 and p.Size.Y < 1 -- the ground floor; ceilings and galleries still hold the light back
			for _, f in FLAT do if string.find(m, f) then off = true end end
			if off then p.CastShadow = false n += 1 end
		end
	end
	return n
end
return One
