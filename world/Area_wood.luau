--!nocheck
-- THE WALKING WOOD: fog, dark needle trees that never move, and fourteen pale ones that do (those are actors, not here: plant nothing pale). You begin in the dell in the north-west, where the heart of the wood sits in its cradle of roots; Path6..1 lead back to the woodman's hut in the south (+Z). Markers: HeartStone, Door (the doorway, facing out), Inside.
return function(Kit)
	local Land, Set, Still = require("./lib/wild_land"), require("./lib/wild_set"), require("./lib/_still_land")
	local kit = Kit.new("Area_wood", 23)
	local V, CF, A = Kit.V, Kit.CF, Kit.A
	local O = Kit.offset("Area_wood")
	local ss, fbm, lerp = Land.ss, Land.fbm, Land.lerp
	local STOPS = { { -28, 72 }, { -70, 36 }, { -34, 2 }, { 26, 16 }, { 66, -24 }, { 22, -56 } }
	local HEART = { -40, -76 }
	local HX, HZ = 5, 109 -- the hut
	local pts = { { 7, 116 }, { -1, 100 } }
	for _, s in STOPS do table.insert(pts, s) end
	table.insert(pts, HEART)
	local near, at, len = Land.path(Land.smooth(pts, 5))
	local function clearing(x, z)
		local m = 1e9
		for _, s in STOPS do m = math.min(m, math.sqrt((x - s[1]) ^ 2 + (z - s[2]) ^ 2)) end
		return m
	end
	local function h(x, z)
		local R = math.sqrt(x * x + z * z) + fbm(x, z, 50, 4) * 8
		local d = near(x, z)
		local y = 5.2 * fbm(x, z, 40, 1) * lerp(0.35, 1, ss(5, 20, d)) + 2.4 * ss(6, 16, d)
		y = lerp(y, 0.4, ss(15, 7, clearing(x, z)) * 0.8)
		local hd = math.sqrt((x - HEART[1]) ^ 2 + (z - HEART[2]) ^ 2)
		y = lerp(y, -6.5, ss(34, 13, hd))
		y = lerp(y, 0.6, ss(19, 12, math.sqrt((x - HX) ^ 2 + (z - HZ) ^ 2))) -- the hut stands level
		return y + 26 * ss(110, 146, R) * ss(16, 34, math.sqrt((x - HX) ^ 2 + (z - HZ) ^ 2))
	end
	require("./lib/ground").real(kit, O, function(x, z) return (near(x, z)) end, { hill = "moss" }) -- photographed ground, real plants, rocks and trees
	local land = Land.new(kit, O, {
		xs = Land.lines(-150, 150, 24, -102, 102, 12.5), zs = Land.lines(-150, 150, 24, -102, 112, 12.5), h = h,
		paint = function(x, y, z, up)
			local n = fbm(x, z, 26, 6)
			if up < 0.74 then return "Slate", Land.mix("#6e7a80", "#59636b", 0.5 + n) end
			return "LeafyGrass", Land.mix("#5d7a72", "#7d8a86", 0.5 + n)
		end,
	})
	for i, s in STOPS do
		local nx = STOPS[i + 1] or HEART
		land.mark("Path" .. i, s[1], s[2], nx[1], nx[2])
	end
	land.mark("Heart", HEART[1] + 5, HEART[2] + 9, HEART[1], HEART[2]) -- where the way out of the dell begins
	-- walking trees stand just off the trail, where they can be caught moving
	for i, p in { { 12, 82 }, { -14, 90 }, { -46, 74 }, { -50, 48 }, { -86, 28 }, { -56, 14 }, { -40, -16 }, { -8, 22 }, { 14, 32 }, { 44, 10 }, { 82, -14 }, { 58, -44 }, { 30, -76 }, { -6, -58 } } do
		local _, _, t = near(p[1], p[2])
		local tx, tz = at(math.max(0, t - 0.05))
		land.mark("Tree" .. i, p[1], p[2], tx, tz)
	end
	land.mark("Exit", HEART[1] - 17, HEART[2] - 7, HEART[1], HEART[2]) -- for whoever has had enough
	land.mark("HeartStone", HEART[1], HEART[2], 0, 0)
	Set.lanternPole(kit, land.at(HEART[1] - 17, HEART[2] - 7, 200), { shadow = true, h = 8 }) -- as in every other place
	for i = 1, 4 do land.mark("Arrive" .. i, HEART[1] - 12 + i * 2.6, HEART[2] - 15.5 + i * 0.6, HEART[1], HEART[2]) end
	-- ───────── the hut: warm, lit, and a very long way off ─────────
	local HUT = land.at(HX, HZ, 0)
	HUT = CF(HUT.Position + V(0, 0.5, 0)) * A(0, math.deg(math.atan2(HX - STOPS[1][1], HZ - STOPS[1][2])), 0) -- its door looks up the path
	kit:marker("Inside", HUT * CF(0, 0.1, 0.4))
	kit:marker("Door", HUT * CF(0, 0, -7))
	kit:group("Hut", function() kit:prop("night_hut", HUT) end)
	kit:group("HutDoor", function() kit:prop("night_hut_door", HUT * CF(-2.55, 0.15, -7.1) * A(0, 112, 0)) end)
	kit:solid(HUT * CF(0, -0.6, 0), V(17, 1.2, 15))
	kit:solid(HUT * CF(0, -0.75, -8.6) * A(-14, 0, 0), V(6, 0.6, 3.6))
	for _, e in { -1, 1 } do
		kit:solid(HUT * CF(e * 8, 5, 0), V(0.8, 11, 15))
		kit:solid(HUT * CF(e * 5.4, 5, -7), V(5.4, 11, 0.8))
	end
	kit:solid(HUT * CF(0, 5, 7), V(17, 11, 0.8))
	kit:prop("lantern_hang", HUT * CF(0, 8.7, 0), nil, 0.8)
	kit:light(HUT * CF(0, 7.2, 0), { color = "#ffb066", brightness = 2.6, range = 26, shadow = true })
	kit:prop("stove", HUT * CF(5.6, 0.1, 4.6) * A(0, 215, 0), nil, 1)
	kit:light(HUT * CF(5, 1.8, 3.8), { color = "#ff8a3a", brightness = 1.3, range = 11 })
	kit:prop("stool", HUT * CF(1.8, 0.1, 4.4), nil, 1) kit:prop("real_barrel", HUT * CF(-6.4, 0.1, 5.4)) kit:prop("real_crate", HUT * CF(-6, 0.1, 2.6) * A(0, 80, 0), nil, 1.4)
	kit:prop("lantern_hang", HUT * CF(3.9, 7.9, -8.1), nil, 0.7)
	kit:light(HUT * CF(3.9, 6.5, -8.4), { color = "#ffb066", brightness = 2.2, range = 30, shadow = true })
	kit:prop("night_cradle", land.at(HEART[1], HEART[2], 0), nil, 0.9)
	for i, p in { { -44, 84 }, { -82, 48 }, { -24, -12 }, { 38, 28 }, { 78, -34 }, { 10, -70 }, { -58, -62 }, { 30, 62 } } do land.mark("Forage" .. i, p[1], p[2], 0, 0) end
	require("./lib/ground").cover(kit, land, { x0 = -100, x1 = 100, z0 = -100, z1 = 112, max = 34, focus = { { -6, 96, 11 }, { STOPS[1][1], STOPS[1][2], 11 }, { STOPS[2][1], STOPS[2][2], 11 }, { STOPS[3][1], STOPS[3][2], 11 }, { STOPS[4][1], STOPS[4][2], 11 }, { STOPS[5][1], STOPS[5][2], 11 }, { STOPS[6][1], STOPS[6][2], 11 }, { HEART[1], HEART[2], 12 } }, kind = function(x, z) if (near(x, z)) < 3.5 then return nil end return if fbm(x, z, 20, 6) > 0.1 then "leaf" else "moss" end }) -- ground close to, where people stand
	require("./lib/ground").understory(kit, land, { n = 150, x0 = -95, x1 = 95, z0 = -95, z1 = 105, gap = 5.5, region = function(x, z) return (near(x, z)) > 4.5 and (near(x, z)) < 34 end })
	-- ───────── what stands still ─────────
	local r = kit.r
	local TREES = { { 12, 82 }, { -14, 90 }, { -46, 74 }, { -50, 48 }, { -86, 28 }, { -56, 14 }, { -40, -16 }, { -8, 22 }, { 14, 32 }, { 44, 10 }, { 82, -14 }, { 58, -44 }, { 30, -76 }, { -6, -58 } }
	local function heart(x, z) return math.sqrt((x - HEART[1]) ^ 2 + (z - HEART[2]) ^ 2) end
	local function far(x, z, d) -- clear of the places where the pale ones start
		for _, t in TREES do if (t[1] - x) ^ 2 + (t[2] - z) ^ 2 < d * d then return false end end
		return true
	end
	local put = {}
	local function free(m, c, e) return function(x, z) return (near(x, z)) > m and clearing(x, z) > c and heart(x, z) > 25 and (x - HX) ^ 2 + (z - HZ) ^ 2 > (e + 3) ^ 2 and far(x, z, 7) end end
	-- two or three good ones near enough to touch, then the crowd, then the dark behind the crowd
	Still.pines(kit, land, { n = 9, x0 = -96, x1 = 96, z0 = -96, z1 = 104, s0 = 0.8, s1 = 1.05, gap = 26, near = true, placed = put, ok = function(x, z) local d = near(x, z) return d < 26 and free(14, 17, 17)(x, z) end })
	Still.pines(kit, land, { n = 66, x0 = -106, x1 = 106, z0 = -106, z1 = 110, s0 = 0.62, s1 = 1.1, gap = 11, placed = put, ok = free(16, 18, 18) })
	for i = 1, 44 do
		local a = i / 44 * 2 * math.pi + r(-0.05, 0.05)
		local R = r(117, 136)
		if (math.cos(a) * R - HX) ^ 2 + (math.sin(a) * R - HZ) ^ 2 > 330 then Still.pine(kit, land, math.cos(a) * R, math.sin(a) * R, r(1.05, 1.5)) end
	end
	-- the way
	local LEAF, MOSS = { "#626b5e", "#676b5b", "#5d665a", "#6b7062" }, { colors = { leaf = "#5a7257" } }
	Still.way(kit, land, at, len, { from = 0.03, to = 0.93, w = 6, colors = LEAF, stones = 0.4, every = 6.5, edge = { { "fern", 0.7, 1.25, { leaf = "#5f7a5c" } }, { "fern", 0.6, 1, { leaf = "#6d8462" } }, { "grass_tuft", 0.9, 1.5, { leaf = "#6f8268" } }, { "rock_a", 0.6, 1.2 }, { "night_fungus", 0.55, 0.95 } } })
	-- a lantern every thirty studs, first one side and then the other: from each you can see the next
	kit:group("WayLamps", function()
		for i = 1, 13 do
			local t = 0.12 + (i - 1) / 12 * 0.84
			local x, z = at(t)
			local x2, z2 = at(math.min(1, t + 0.012))
			local dx, dz = x2 - x, z2 - z
			local l = math.max(0.01, math.sqrt(dx * dx + dz * dz))
			local e = if i % 2 == 0 then 1 else -1
			Set.lanternPole(kit, land.at(x - dz / l * 5.2 * e, z + dx / l * 5.2 * e, math.deg(math.atan2(-dx, -dz)) + (if e > 0 then 180 else 0)), { h = 7.5, brightness = 2.5, range = 31, color = "#ffb066" })
		end
	end)
	-- every clearing has something to know it by, and a lantern that somebody still fills
	local function lean(x, z, yaw, dy) return land.lean(x, z, yaw, 0.6, dy or -0.2) end
	local function lamp(i, dx, dz, yaw) Still.wayLight(kit, land, STOPS[i][1] + dx, STOPS[i][2] + dz, yaw) end
	kit:prop("log_hollow", lean(-36, 84, 24, -0.6), { colors = { moss = "#5d7750" } }, 0.62)
	kit:solid(land.at(-36, 84, 24) * CF(0, 2.6, 0), V(14, 5.2, 6))
	lamp(1, 8, -7, 40)
	kit:prop("standing_stone", lean(-82, 42, 70, -0.5), nil, 0.95)
	kit:prop("standing_stone", lean(-78, 47, 130, -0.8), nil, 0.7)
	lamp(2, 6, -9, 160)
	kit:prop("cross_stone", lean(-43, -3, 60, -0.3), { colors = { stone = "#6d7774" } }, 1)
	kit:prop("gravestone_a", lean(-41, -7, 80, -0.3), nil, 0.9)
	lamp(3, 7, 9, -60)
	kit:prop("boulder", lean(25, 28, 200, -0.6), { colors = { moss = "#5d7750" } }, 1)
	kit:solid(land.at(25, 28, 200) * CF(0.5, 2.6, 0.3), V(8, 6, 6))
	lamp(4, 8, -8, 120)
	kit:prop("ruin_arch", lean(78, -30, 62, -0.6), { colors = { moss = "#5d7750" } }, 0.7)
	lamp(5, -10, -2, 200)
	kit:prop("stump", lean(26, -66, 0, -0.1), nil, 1.3)
	kit:prop("stump", lean(33, -61, 90, -0.2), nil, 0.8)
	lamp(6, -8, 6, -20)
	-- the dell: roots, moss and old candle stubs where people have been polite to it
	for i = 1, 9 do
		local a = i / 9 * 6.28 + r(-0.2, 0.2)
		local x, z = HEART[1] + math.cos(a) * r(15, 21), HEART[2] + math.sin(a) * r(15, 21)
		kit:prop(if i % 3 == 0 then "roots" else "fern", lean(x, z, r(0, 360)), if i % 3 == 0 then nil else MOSS, r(0.9, 1.3))
	end
	-- its sides (2 Jan): this is the first thing seen of the night, and it was a bare brown slope. Old firs lean in over the edge, stones have slid down between them, fern and moss hold the bank
	do
		local function clear(x, z, m, w) -- off the way out, and off the places where people arrive and leave
			return near(x, z) > w and (x - HEART[1] + 6) ^ 2 + (z - HEART[2] + 14) ^ 2 > m * m and (x - HEART[1] + 17) ^ 2 + (z - HEART[2] + 7) ^ 2 > 25
		end
		local firs = {}
		for i = 1, 8 do
			local b, R = i / 8 * 6.283 + r(-0.16, 0.16), r(25, 31)
			local x, z = HEART[1] + math.cos(b) * R, HEART[2] + math.sin(b) * R
			if clear(x, z, 9, 7) and far(x, z, 7) then
				Still.pine(kit, land, x, z, r(0.85, 1.25))
				table.insert(firs, { x, z })
			end
		end
		for i = 1, 15 do
			local b, R = i * 2.399, 15 + (i * 0.618 % 1) * 12
			local x, z = HEART[1] + math.cos(b) * R, HEART[2] + math.sin(b) * R
			if clear(x, z, 8, 6) then
				kit:prop(({ "boulder", "rock_b", "roots", "rock_b", "log" })[i % 5 + 1], lean(x, z, r(0, 360), if i % 5 == 0 then -0.9 else -0.3), MOSS, ({ 0.55, 1.5, 1.35, 1.9, 0.9 })[i % 5 + 1] * r(0.85, 1.15))
			end
		end
		for i = 1, 30 do
			local b, R = i * 2.399 + 0.7, 13.5 + (i * 0.618 % 1) * 17
			local x, z = HEART[1] + math.cos(b) * R, HEART[2] + math.sin(b) * R
			if clear(x, z, 5, 3.6) then kit:prop(if i % 9 == 0 then "night_bonnet" elseif i % 9 == 4 then "night_fungus" else "fern", lean(x, z, r(0, 360)), if i % 9 == 0 or i % 9 == 4 then nil else { colors = { leaf = kit.pick({ "#577055", "#667a57", "#5a7257" }) } }, r(0.8, 1.5)) end
		end
		-- what comes down of the moon, on the two banks that no lantern reaches
		kit:light(land.at(HEART[1] + 15, HEART[2] - 3) * CF(0, 8, 0), { color = "#9dbbe0", brightness = 4.2, range = 38 })
		kit:light(land.at(HEART[1] - 12, HEART[2] - 2) * CF(0, 9, 0), { color = "#9dbbe0", brightness = 2.8, range = 36 })
	end
	for i = 1, 5 do kit:prop("candle_cluster", land.at(HEART[1] + 13 * math.cos(i * 1.6 + 0.4), HEART[2] + 13 * math.sin(i * 1.6 + 0.4), i * 60), nil, 1) end
	kit:light(land.at(HEART[1] + 12, HEART[2] + 5) * CF(0, 1.4, 0), { color = "#ffb566", brightness = 0.8, range = 14 })
	-- undergrowth: thick between the trails, thin where you walk
	local keep = { { HEART[1], HEART[2], 12 }, { HX, HZ, 14 } }
	Set.scatter(kit, land, { n = 170, x0 = -104, x1 = 104, z0 = -104, z1 = 110, gap = 6.5, keep = keep, region = function(x, z) return (near(x, z)) > 7 and clearing(x, z) > 9 end, list = {
		{ "fern", 0.8, 1.6, lean = 0.7, colors = { leaf = "#577055" } }, { "fern", 0.8, 1.5, lean = 0.7, colors = { leaf = "#667a57" } }, { "fern", 0.7, 1.3, lean = 0.7, colors = { leaf = "#7a7a52" } },
		{ "bush_a", 0.7, 1.25, colors = { leaf = "#45594a" } }, { "bush_b", 0.7, 1.2, colors = { leaf = "#4d5f49" } }, { "grass_tuft", 1, 1.9, lean = 0.8, colors = { leaf = "#6f8268" } }, { "rock_b", 0.8, 2, lean = 0.8, sink = 0.3 },
	} })
	Set.scatter(kit, land, { n = 16, x0 = -100, x1 = 100, z0 = -100, z1 = 100, gap = 24, keep = keep, region = function(x, z) return (near(x, z)) > 10 and clearing(x, z) > 13 and far(x, z, 6) end, list = {
		{ "log", 0.8, 1.1, lean = 1, colors = { moss = "#5d7750" } }, { "roots", 0.9, 1.4, lean = 0.9 }, { "stump", 0.7, 1.1, lean = 0.6 }, { "boulder", 0.5, 0.8, lean = 0.5, sink = 0.6, colors = { moss = "#5d7750" } },
	} })
	Set.scatter(kit, land, { n = 17, x0 = -96, x1 = 96, z0 = -96, z1 = 96, gap = 19, keep = keep, region = function(x, z) local q = near(x, z) return q > 5 and q < 14 end, list = { { "night_bonnet", 0.8, 1.3, lean = 0.6 }, { "night_bonnet", 0.6, 1, lean = 0.6 }, { "night_fungus", 0.6, 1.1, lean = 0.6 } } })
	Set.ringWall(kit, O, 0, 0, 114, 114, -10, 60, 20)
	Set.walk(kit, land, at, 0.05, 0.97, "wood path")
	require("./lib/town").real(kit, Kit, { props = true }) -- rope, iron, cloth, boards and stone in photographed materials, as on the forest road
	require("./lib/shop_lib").finish(kit, { Fabric = "jute", Wood = "beam", WoodPlanks = "plank", Slate = "boulder", Grass = "moss", Basalt = "boulder" })
	return Set.finish(kit, "Area_wood")
end
