--!nocheck
-- THE WALKING WOOD: fog, dark needle trees that never move, and fourteen pale ones that do (those are actors, not here: plant nothing pale). Arrive in the south (+Z), follow Path1..6 (each clearing has a landmark) to the Heart in the north-west dell.
return function(Kit)
	local Land, Set, Still = require("./lib/wild_land"), require("./lib/wild_set"), require("./lib/_still_land")
	local kit = Kit.new("Area_wood", 23)
	local V, CF, A = Kit.V, Kit.CF, Kit.A
	local O = Kit.offset("Area_wood")
	local ss, fbm, lerp = Land.ss, Land.fbm, Land.lerp
	local STOPS = { { -28, 72 }, { -70, 36 }, { -34, 2 }, { 26, 16 }, { 66, -24 }, { 22, -56 } }
	local HEART = { -40, -76 }
	local pts = { { 2, 124 }, { 0, 104 } }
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
		return y + 26 * ss(110, 146, R)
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
	land.mark("Heart", HEART[1] + 5, HEART[2] + 9, HEART[1], HEART[2])
	-- walking trees stand just off the trail, where they can be caught moving
	for i, p in { { 12, 82 }, { -14, 90 }, { -46, 74 }, { -50, 48 }, { -86, 28 }, { -56, 14 }, { -40, -16 }, { -8, 22 }, { 14, 32 }, { 44, 10 }, { 82, -14 }, { 58, -44 }, { 30, -76 }, { -6, -58 } } do
		local _, _, t = near(p[1], p[2])
		local tx, tz = at(math.max(0, t - 0.05))
		land.mark("Tree" .. i, p[1], p[2], tx, tz)
	end
	land.mark("Exit", 9, 104, 0, 60)
	for i = 1, 4 do land.mark("Arrive" .. i, ({ -3, 2, -6, 5 })[i], ({ 100, 100, 104, 104 })[i], -28, 72) end
	for i, p in { { -44, 84 }, { -82, 48 }, { -24, -12 }, { 38, 28 }, { 78, -34 }, { 10, -70 }, { -58, -62 }, { 30, 62 } } do land.mark("Forage" .. i, p[1], p[2], 0, 0) end
	Set.lanternPole(kit, land.at(9, 104, 200), { shadow = true, color = "#ffd9a0" })
	require("./lib/ground").cover(kit, land, { x0 = -100, x1 = 100, z0 = -100, z1 = 112, max = 34, focus = { { 0, 100, 13 }, { STOPS[1][1], STOPS[1][2], 11 }, { STOPS[2][1], STOPS[2][2], 11 }, { STOPS[3][1], STOPS[3][2], 11 }, { STOPS[4][1], STOPS[4][2], 11 }, { STOPS[5][1], STOPS[5][2], 11 }, { STOPS[6][1], STOPS[6][2], 11 }, { HEART[1], HEART[2], 12 } }, kind = function(x, z) if (near(x, z)) < 3.5 then return nil end return if fbm(x, z, 20, 6) > 0.1 then "leaf" else "moss" end }) -- ground close to, where people stand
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
	local function free(m, c, e) return function(x, z) return (near(x, z)) > m and clearing(x, z) > c and heart(x, z) > 25 and (x - 3) ^ 2 + (z - 103) ^ 2 > e * e and far(x, z, 7) end end
	-- two or three good ones near enough to touch, then the crowd, then the dark behind the crowd
	Still.pines(kit, land, { n = 9, x0 = -96, x1 = 96, z0 = -96, z1 = 104, s0 = 0.8, s1 = 1.05, gap = 26, near = true, placed = put, ok = function(x, z) local d = near(x, z) return d < 26 and free(14, 17, 17)(x, z) end })
	Still.pines(kit, land, { n = 74, x0 = -106, x1 = 106, z0 = -106, z1 = 110, s0 = 0.62, s1 = 1.1, gap = 11, placed = put, ok = free(16, 18, 18) })
	for i = 1, 44 do
		local a = i / 44 * 2 * math.pi + r(-0.05, 0.05)
		local R = r(117, 136)
		Still.pine(kit, land, math.cos(a) * R, math.sin(a) * R, r(1.05, 1.5))
	end
	-- the way
	local LEAF, MOSS = { "#626b5e", "#676b5b", "#5d665a", "#6b7062" }, { colors = { leaf = "#5a7257" } }
	Still.way(kit, land, at, len, { from = 0.03, to = 0.93, w = 6, colors = LEAF, stones = 0.4, every = 6.5, edge = { { "fern", 0.7, 1.25, { leaf = "#5f7a5c" } }, { "fern", 0.6, 1, { leaf = "#6d8462" } }, { "grass_tuft", 0.9, 1.5, { leaf = "#6f8268" } }, { "rock_a", 0.6, 1.2 }, { "mushroom_cluster", 0.35, 0.6, { cap = "#7c5f4a" } } } })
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
	for i = 1, 4 do kit:prop("candle_cluster", land.at(HEART[1] + 13 * math.cos(i * 1.6 + 0.4), HEART[2] + 13 * math.sin(i * 1.6 + 0.4), i * 60), nil, 1) end
	kit:light(land.at(HEART[1] + 12, HEART[2] + 5) * CF(0, 1.4, 0), { color = "#ffb566", brightness = 0.8, range = 14 })
	-- undergrowth: thick between the trails, thin where you walk
	local keep = { { HEART[1], HEART[2], 12 }, { 9, 104, 7 } }
	for i = 1, 4 do table.insert(keep, { ({ -3, 2, -6, 5 })[i], ({ 100, 100, 104, 104 })[i], 4 }) end
	Set.scatter(kit, land, { n = 170, x0 = -104, x1 = 104, z0 = -104, z1 = 110, gap = 6.5, keep = keep, region = function(x, z) return (near(x, z)) > 7 and clearing(x, z) > 9 end, list = {
		{ "fern", 0.8, 1.6, lean = 0.7, colors = { leaf = "#577055" } }, { "fern", 0.8, 1.5, lean = 0.7, colors = { leaf = "#667a57" } }, { "fern", 0.7, 1.3, lean = 0.7, colors = { leaf = "#7a7a52" } },
		{ "bush_a", 0.7, 1.25, colors = { leaf = "#45594a" } }, { "bush_b", 0.7, 1.2, colors = { leaf = "#4d5f49" } }, { "grass_tuft", 1, 1.9, lean = 0.8, colors = { leaf = "#6f8268" } }, { "rock_b", 0.8, 2, lean = 0.8, sink = 0.3 },
	} })
	Set.scatter(kit, land, { n = 16, x0 = -100, x1 = 100, z0 = -100, z1 = 100, gap = 24, keep = keep, region = function(x, z) return (near(x, z)) > 10 and clearing(x, z) > 13 and far(x, z, 6) end, list = {
		{ "log", 0.8, 1.1, lean = 1, colors = { moss = "#5d7750" } }, { "roots", 0.9, 1.4, lean = 0.9 }, { "stump", 0.7, 1.1, lean = 0.6 }, { "boulder", 0.5, 0.8, lean = 0.5, sink = 0.6, colors = { moss = "#5d7750" } },
	} })
	Set.scatter(kit, land, { n = 9, x0 = -96, x1 = 96, z0 = -96, z1 = 96, gap = 30, keep = keep, region = function(x, z) local q = near(x, z) return q > 6 and q < 16 end, list = { { "mushroom_glow", 0.5, 0.8, lean = 0.6 } } })
	Set.ringWall(kit, O, 0, 0, 114, 114, -10, 60, 20)
	Set.walk(kit, land, at, 0.05, 0.97, "wood path")
	require("./lib/town").real(kit, Kit, { props = true }) -- rope, iron, cloth, boards and stone in photographed materials, as on the forest road
	require("./lib/shop_lib").finish(kit, { Fabric = "jute", Wood = "beam", WoodPlanks = "plank", Slate = "boulder", Grass = "moss", Basalt = "boulder" })
	return Set.finish(kit, "Area_wood")
end
