--!nocheck
-- THE DROWNED BELL: a half-drowned gothic church. Water level y=0. Nave floor −2 (wade), canals down both sides and behind the altar −4.4 (chin deep),
-- ramps out of every canal. You arrive in the graveyard to the south and wade north (−Z) through the west door at z=42.
-- Toggles: Gate1, Gate2 (iron flood gates, shown RAISED; lower them by moving the group 9 studs down), Lever1Arm/Lever2Arm come with the prop.
return function(Kit)
	local Land, Set = require("./lib/wild_land"), require("./lib/wild_set")
	local kit = Kit.new("Area_church", 53)
	local V, CF, A = Kit.V, Kit.CF, Kit.A
	local O = Kit.offset("Area_church")
	local ss, fbm, lerp = Land.ss, Land.fbm, Land.lerp
	local trail, trailAt, trailLen = Land.path(Land.smooth({ { 6, 118 }, { 4, 100 }, { -7, 80 }, { 0, 60 }, { 0, 44 } }, 4))
	local function h(x, z)
		local out = math.max(math.abs(x) - 30, z - 46, -78 - z) -- distance outside the church
		local R = math.sqrt(x * x + (z - 8) ^ 2) + fbm(x, z, 50, 4) * 8
		local y = lerp(-2.4, 1.6, ss(66, 92, z + fbm(x, z, 26, 3) * 8)) + 1.5 * fbm(x, z, 30, 1) * ss(4, 18, out)
		y = lerp(y, math.max(y, -1.9 + 1.2 * ss(46, 84, z)), ss(8, 4, trail(x, z)))
		y = lerp(-7, y, ss(-1, 3, out))
		return y + 26 * ss(96, 140, R) + 5 * ss(70, 100, R) * ss(20, 60, out)
	end
	local land = Land.new(kit, O, {
		xs = Land.lines(-150, 150, 24, -84, 84, 14), zs = Land.lines(-142, 154, 24, -98, 112, 14), h = h, jit = 0.2,
		paint = function(x, y, z, up)
			local n = fbm(x, z, 28, 6)
			if y < -6 then return nil end
			if up < 0.74 then return "Slate", Land.mix("#5c6b6c", "#6f7a76", 0.5 + n) end
			if y < -0.3 then return "Mud", Land.mix("#4f5d52", "#5b6658", 0.5 + n) end
			return "Grass", Land.mix("#56725f", "#6f8265", 0.4 + n)
		end,
	})
	-- floors: nave, outer aisles, canals with ramps, ambulatory
	local function slab(x, y, z, w, d, mat, c) return kit:box(CF(O + V(x, y - 1, z)), V(w, 2, d), mat or "Limestone", c or "#8b948c", { vary = 0.06 }) end
	for i = 0, 11 do slab(-6, -2, 37 - i * 8.4, 12.2, 8.2) slab(6, -2, 37 - i * 8.4, 12.2, 8.2) end
	for _, s in { -1, 1 } do
		slab(s * 25.5, -2, -18, 7, 120)
		slab(s * 17, -4.4, -18, 10.5, 120, "Slate", "#55645f")
		for _, e in { { 12, 1 }, { 22, -1 } } do
			kit:wedge(CF(O + V(s * (e[1] + e[2] * 1.5), -3.2, -14)) * A(0, (s * e[2] > 0) and -90 or 90, 0), V(112, 2.4, 3), "Slate", "#66736d", {})
		end
	end
	slab(0, -4.4, -73, 44, 10, "Slate", "#55645f")
	kit:box(CF(O + V(0, -1.2, -60)), V(20, 3.6, 14), "Limestone", "#98a099", {})
	kit:marker("Altar", Kit.look(O + V(0, 0.6, -56), O + V(0, 0.6, -64)))
	for i, p in { { -25.4, 20 }, { 25.4, 4 }, { -25.4, -36 }, { 25.4, -58 } } do
		kit:box(CF(O + V(p[1], -1.2, p[2])), V(6, 3.6, 7), "Limestone", "#98a099", { vary = 0.05 })
		kit:marker("Bell" .. i, Kit.look(O + V(p[1], 0.6, p[2]), O + V(0, 0.6, p[2])))
	end
	for i, s in { -1, 1 } do
		kit:marker("Gate" .. i, Kit.look(O + V(s * 17, -4.4, -48), O + V(s * 17, -4.4, 0)))
		kit:box(CF(O + V(s * 8.5, -1.2, -44)), V(5, 3.6, 6), "Limestone", "#98a099", { vary = 0.05 })
		kit:marker("Lever" .. i, Kit.look(O + V(s * 8.5, 0.6, -44), O + V(s * 17, 0.6, -46)))
		kit:group("Gate" .. i, function() kit:box(CF(O + V(s * 17, 9, -48)), V(10, 9, 0.6), "CorrodedMetal", "#4d4a45", {}) end)
	end
	for i, p in { { -17, 34 }, { -17, 0 }, { -17, -40 }, { -14, -73 }, { 14, -73 }, { 17, -40 }, { 17, 0 }, { 17, 34 } } do
		local q = ({ { -17, 0 }, { -17, -40 }, { -14, -73 }, { 14, -73 }, { 17, -40 }, { 17, 0 }, { 17, 34 }, { -17, 34 } })[i]
		kit:marker("Serpent" .. i, Kit.look(O + V(p[1], -0.6, p[2]), O + V(q[1], -0.6, q[2])))
	end
	for i, p in { { 6, 26 }, { -6, 6 }, { 6, -14 }, { -6, -30 }, { -25.4, -12 }, { 25.4, 28 } } do
		kit:box(CF(O + V(p[1], -1.2, p[2])), V(6.5, 3.4, 6), "Limestone", "#98a099", { vary = 0.05 })
		kit:marker("Dry" .. i, Kit.look(O + V(p[1], 0.5, p[2]), O + V(0, 0.5, -60)))
	end
	-- walls (blockout)
	for _, s in { -1, 1 } do kit:box(CF(O + V(s * 30, 12, -18)), V(2.4, 38, 122), "Limestone", "#7f8a86", {}) end
	kit:box(CF(O + V(0, 12, -79)), V(62, 38, 2.4), "Limestone", "#7f8a86", {})
	for _, s in { -1, 1 } do kit:box(CF(O + V(s * 18, 12, 43)), V(26, 38, 2.4), "Limestone", "#7f8a86", {}) end
	kit:box(CF(O + V(0, 24, 43)), V(12, 14, 2.4), "Limestone", "#7f8a86", {})
	kit:box(CF(O + V(0, -0.05, -8)), V(230, 0.1, 210), "Glass", "#2f6f70", { trans = 0.35, refl = 0.2, collide = false, shadow = false, name = "Water" })
	land.mark("Exit", 11, 100, 0, 50)
	for i = 1, 4 do land.mark("Arrive" .. i, ({ 2, 6, -1, 8 })[i], ({ 94, 94, 98, 98 })[i], 0, 44) end
	for i, p in { { -30, 88 }, { 34, 84 }, { -52, 70 }, { 56, 66 }, { -58, 30 }, { 58, 20 }, { -56, -40 }, { 60, -50 } } do land.mark("Forage" .. i, p[1], p[2], 0, 0) end
	Set.lanternPole(kit, land.at(11, 100, 200), { shadow = true })
	Set.wall(kit, O, { { -80, -96 }, { -84, 40 }, { -60, 98 }, { -20, 110 }, { 24, 110 }, { 60, 98 }, { 84, 40 }, { 80, -96 }, { -80, -96 } }, -12, 60, 4)
	Set.walk(kit, land, trailAt, 0.05, 0.97, "church path")
	return Set.finish(kit, "Area_church")
end
