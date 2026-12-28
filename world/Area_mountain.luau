--!nocheck
-- THE DRAGON (blockout): burnt farm (south, y=0) → snow pass climbing 40 studs → crystal cave → open-topped caldera arena (floor y=40, centre z −148, radius 74) → lair at its north end.
return function(Kit)
	local Land, Set = require("./lib/wild_land"), require("./lib/wild_set")
	local kit = Kit.new("Area_mountain", 71)
	local V, CF, A, look = Kit.V, Kit.CF, Kit.A, Kit.look
	local O = Kit.offset("Area_mountain")
	local ss, fbm, lerp = Land.ss, Land.fbm, Land.lerp
	local AZ, AR, FLOOR = -148, 74, 40
	local ROUTE = Land.smooth({ { 0, 250, 0 }, { 0, 226, 0 }, { -6, 186, 0 }, { 14, 136, 1 }, { -20, 100, 12 }, { 20, 64, 24 }, { -10, 32, 35 }, { 0, 8, 40 }, { 10, -18, 41 }, { -6, -46, 41 }, { 0, -72, FLOOR }, { 0, -260, FLOOR } }, 6)
	local near, at, len = Land.path(ROUTE)
	-- distance outside the play space (negative inside)
	local function outside(x, z)
		local d = near(x, z)
		local farm = (math.sqrt((x / 1.3) ^ 2 + (z - 186) ^ 2) - 56)
		local pass = d - (z < 12 and z > -64 and 9.5 or 10.5)
		local arena = math.sqrt(x * x + (z - AZ) ^ 2) - AR
		local lair = math.sqrt((x / 1.2) ^ 2 + (z + 236) ^ 2) - 27
		return math.min(farm, pass, arena, lair)
	end
	local function h(x, z)
		local _, py = near(x, z)
		local e = outside(x, z) + 2.4 * fbm(x, z, 16, 3)
		if z > 150 then py = 0 elseif z < -74 then py = FLOOR end
		local y = py + 0.9 * fbm(x, z, 22, 1)
		local wall = z < -60 and 46 or z > 124 and 26 or 34
		if e > 0 then y += wall * ss(0, 13, e) * (1 + 0.28 * Land.n(x, z, 24, 5)) + 6 * ss(12, 30, e) end
		return y
	end
	local land = Land.new(kit, O, {
		xs = Land.lines(-112, 112, 15.5, -40, 40, 11.4), zs = Land.lines(-282, 256, 13.6), h = h, jit = 0.2, thick = 3,
		paint = function(x, y, z, up)
			local n = fbm(x, z, 26, 6)
			if outside(x, z) > 27 then return nil end
			if z > 132 then
				if up < 0.7 then return "Slate", Land.mix("#5a5450", "#6b625a", 0.5 + n) end
				return n > 0.1 and "Ground" or "Grass", Land.mix("#5a4a3c", "#6b6240", 0.5 + n)
			elseif z > 6 then
				if up < 0.7 then return "Slate", Land.mix("#6f7d92", "#8593a6", 0.5 + n) end
				return "Snow", Land.mix("#c3d2e6", "#aebfd6", 0.5 + n)
			elseif z > -66 then return "Slate", Land.mix("#565c72", "#6b6f86", 0.5 + n) end
			if up < 0.7 then return "Basalt", Land.mix("#4d4a50", "#6a6260", 0.5 + n) end
			return "Slate", Land.mix("#6b5f58", "#5a5356", 0.5 + n)
		end,
	})
	for i = 0, 5 do -- cave roof
		local z = 4 - i * 12
		local x = at(select(3, near(0, z)))
		kit:box(CF(O + V(x, FLOOR + 27 + kit.r(-1, 1.5), z)), V(50, 14, 17), "Slate", "#5b6078", { tilt = 5, vary = 0.06 })
		local s = i % 2 == 0 and 1 or -1
		kit:prop("crystal", land.at(x + s * 8.5, z - 4, kit.r(0, 360), -0.2), nil, kit.r(0.8, 1.4))
		if i % 2 == 0 then kit:light(land.at(x + s * 7, z - 4, 0, 3), { color = "#7fd4e8", brightness = 1.2, range = 20 }) end
	end
	land.mark("Farm", -6, 190, 14, 136)
	land.mark("Cave", 2, 14, 0, 0)
	for i, t in { 0.13, 0.25, 0.33, 0.41, 0.5, 0.6 } do
		local x, z = at(t)
		local x2, z2 = at(t + 0.03)
		land.mark("Track" .. i, x, z, x2, z2)
	end
	land.mark("Arena", 0, AZ, 0, -80)
	land.mark("Lair", 0, -226, 0, -100)
	kit:prop("treasure_pile", land.at(0, -244, 0, -0.2), nil, 1.6)
	kit:prop("treasure_pile", land.at(-15, -238, 70, -0.2), nil, 1.1)
	kit:light(land.at(0, -238, 0, 7), { color = "#ffb566", brightness = 1.6, range = 34 })
	for i, p in { { -48, -112 }, { 50, -120 }, { 46, -190 }, { -50, -184 } } do
		local y = land.y(p[1], p[2])
		kit:box(CF(O + V(p[1], y + 15, p[2])) * A(kit.r(-3, 3), kit.r(0, 90), kit.r(-3, 3)), V(12, 36, 12), "Basalt", "#5b5458", {})
		kit:box(CF(O + V(p[1], y + 32.6, p[2])), V(17, 3, 17), "Basalt", "#6a6260", {})
		kit:prop("cliff_chunk_a", CF(O + V(p[1], y - 1, p[2])) * A(0, kit.r(0, 360), 0), nil, 1.4)
		kit:marker("Perch" .. i, look(O + V(p[1], y + 34.1, p[2]), O + V(0, y + 34.1, AZ)))
	end
	for i, s in { -1, 1 } do
		land.mark("Ballista" .. i, s * 30, -88, 0, AZ)
		kit:prop("ballista", land.face(s * 30, -92, 0, AZ), nil, 1)
	end
	for i, p in { { -20, -118 }, { 24, -128 }, { -34, -148 }, { 32, -164 }, { -18, -176 }, { 8, -196 } } do
		land.mark("Rock" .. i, p[1], p[2], 0, -90)
		local cf = land.at(p[1], p[2], kit.r(0, 360), -0.6)
		kit:prop("boulder", cf, nil, 1.5)
		kit:solid(cf * CF(0, 4, 0), V(9, 9, 8))
	end
	Set.prop(kit, "farm_cart_burnt", land.at(-22, 196, 40), 1)
	Set.prop(kit, "scarecrow", land.at(20, 176, 200), 1)
	Set.scatter(kit, land, { n = 26, x0 = -66, x1 = 66, z0 = 136, z1 = 236, gap = 9, region = function(x, z) return outside(x, z) < -3 and near(x, z) > 8 end, list = { { "tree_dead", 0.7, 1.1, trunk = 1.6 }, { "stump", 0.8, 1.2 }, { "rock_a", 0.8, 1.8 } } })
	Set.scatter(kit, land, { n = 20, x0 = -40, x1 = 40, z0 = 10, z1 = 128, gap = 6, region = function(x, z) return outside(x, z) < -1 and near(x, z) > 5.5 end, list = { { "rock_a", 0.8, 1.6 }, { "rock_b", 0.8, 1.6 }, { "tree_pine", 0.4, 0.6 } } })
	land.mark("Exit", 12, 230, 0, 150)
	for i = 1, 4 do land.mark("Arrive" .. i, ({ 0, 4, -4, 7 })[i], ({ 223, 223, 227, 226 })[i], -4, 170) end
	for i, p in { { -40, 200 }, { 44, 178 }, { -34, 158 }, { 24, 100 }, { -10, 60 }, { 12, 26 }, { -52, -146 }, { 54, -150 } } do land.mark("Forage" .. i, p[1], p[2], 0, 100) end
	Set.lanternPole(kit, land.at(12, 230, 200), { shadow = true })
	-- keep people off the walls: solids follow the outline where the ground is about 6 studs outside the play space
	local function guard(x, z, x2, z2, y0, y1)
		local mx, mz = (x + x2) / 2, (z + z2) / 2
		if outside(mx, mz) > 3 and outside(x, z) > 2 and outside(x2, z2) > 2 then Set.wall(kit, O, { { x, z }, { x2, z2 } }, y0, y1, 3) end
	end
	local function ring(cz, rx, rz, n, y0, y1)
		for i = 0, n - 1 do
			local a, b = i / n * math.pi * 2, (i + 1) / n * math.pi * 2
			guard(math.cos(a) * rx, cz + math.sin(a) * rz, math.cos(b) * rx, cz + math.sin(b) * rz, y0, y1)
		end
	end
	ring(186, 79, 62, 26, -4, 50)
	ring(AZ, AR + 5, AR + 5, 34, 36, 110)
	ring(-236, 39, 33, 16, 36, 90)
	for _, s in { -1, 1 } do
		local px, pz
		for i = 0, 26 do
			local x, z, y, tx, tz = at(0.2 + i / 26 * 0.42)
			x, z = x - tz * s * 15, z + tx * s * 15
			if px and z > -70 then guard(px, pz, x, z, y - 8, y + 60) end
			px, pz = x, z
		end
	end
	Set.walk(kit, land, at, 0.05, 0.93, "mountain route")
	return Set.finish(kit, "Area_mountain")
end
