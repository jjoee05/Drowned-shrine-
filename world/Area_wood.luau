--!nocheck
-- THE WALKING WOOD: a pale, foggy maze of trunks. Arrive in the south (+Z), follow Path1..6 (each clearing has a landmark) to the Heart in the north-west dell.
return function(Kit)
	local Land, Set = require("./lib/wild_land"), require("./lib/wild_set")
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
	Set.ringWall(kit, O, 0, 0, 114, 114, -10, 60, 20)
	Set.walk(kit, land, at, 0.05, 0.97, "wood path")
	return Set.finish(kit, "Area_wood")
end
