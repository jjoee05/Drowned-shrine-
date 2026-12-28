--!nocheck
-- THE BRIDGE TROLL: a deep slate ravine (runs along X), a rope bridge along −Z, a river 58 below, Grumbold's home on a shelf under the south end.
-- Toggles: BridgeSpan (planks, ropes and their colliders: everything that falls when the ropes are cut), RopeCut1/2 (the two frayed knots inside it).
return function(Kit)
	local Land, Set = require("./lib/wild_land"), require("./lib/wild_set")
	local kit = Kit.new("Area_bridge", 31)
	local V, CF, A = Kit.V, Kit.CF, Kit.A
	local O = Kit.offset("Area_bridge")
	local ss, fbm, lerp = Land.ss, Land.fbm, Land.lerp
	local trail, trailAt, trailLen = Land.path(Land.smooth({ { 6, 124 }, { 4, 100 }, { -10, 74 }, { 2, 52 }, { 0, 38 } }, 4))
	local trailN, trailNAt, trailNLen = Land.path(Land.smooth({ { 0, -38 }, { -4, -54 }, { 12, -76 }, { 6, -100 } }, 4))
	local function mid(x) return 7 * math.sin(x / 38) * ss(8, 34, math.abs(x)) end
	local function h(x, z)
		local d = math.abs(z - mid(x)) + 3.5 * fbm(x, z, 24, 7) * ss(8, 26, math.abs(x))
		local top = 1.6 * fbm(x, z, 38, 1) * ss(36, 60, d) + 24 * ss(96, 128, math.abs(z)) + 26 * ss(74, 112, math.abs(x))
		top *= 1 - 0.8 * ss(7, 3, math.min(trail(x, z), trailN(x, z)))
		-- the wall steps down in two strata
		local k = ss(37, 28, d) * 0.42 + ss(26, 14, d) * 0.58
		local y = lerp(top, -60 + 2 * fbm(x, z, 12, 5), k)
		y += 58 * ss(74, 100, math.abs(x)) * k -- the ravine closes at both ends
		-- the shelf under the bridge
		if z > 0 then
			local s = ss(25, 19, math.abs(x)) * ss(9, 13, z)
			y = lerp(y, math.min(top, lerp(-16, top, ss(31.5, 36.5, z))), s)
		end
		return y
	end
	local land = Land.new(kit, O, {
		xs = Land.lines(-118, 118, 17, -34, 34, 8.5), zs = Land.lines(-128, 128, 15, -39, 39, 6), h = h, jit = 0.2, thick = 3,
		paint = function(x, y, z, up)
			local n = fbm(x, z, 26, 6)
			if y < -56 then return "Slate", Land.mix("#4c6468", "#3f5358", 0.5 + n) end
			if up < 0.72 then return "Slate", Land.mix("#62697f", "#7b7f8c", 0.5 + n + y / 90) end
			if y < -10 then return "Ground", Land.mix("#7a6a55", "#6b6257", 0.5 + n) end
			return "Grass", Land.mix("#4f6f55", "#6e7f56", 0.4 + n)
		end,
	})
	kit:group("BridgeSpan", function()
		for i = 0, 9 do
			local t0, t1 = i / 10, (i + 1) / 10
			local function p(t) return O + V(0, 0.2 - 4 * 3.6 * t * (1 - t), 37 - 74 * t) end
			local a, b = p(t0), p(t1)
			kit:box(Kit.look((a + b) / 2, b) * CF(0, -0.4, 0), V(9, 0.8, (b - a).Magnitude + 0.3), "WoodPlanks", "#7d5c3c", {})
		end
	end)
	kit:marker("TrollSpot", Kit.look(O + V(0, -2.4, 14), O + V(0, -2.4, 40)))
	land.mark("BridgeA", 0, 40, 0, 0)
	land.mark("BridgeB", 0, -40, 0, 0)
	land.mark("Rope1", -5.5, 41, -5.5, 30)
	land.mark("Rope2", 5.5, 41, 5.5, 30)
	land.mark("Jam", -8, 24, -8, 40)
	for i, p in { { 14, 27 }, { 2, 17 }, { -14, 27 } } do land.mark("Under" .. i, p[1], p[2], 0, 22) end
	kit:marker("Catch", land.at(6, 60, 0))
	land.mark("Exit", 12, 98, 0, 40)
	for i = 1, 4 do land.mark("Arrive" .. i, ({ 2, 6, 0, 8 })[i], ({ 92, 92, 96, 96 })[i], 0, 40) end
	for i, p in { { -34, 80 }, { 40, 62 }, { 58, 84 }, { -52, 56 }, { 30, -62 }, { -30, -70 }, { 44, -84 }, { -58, -56 } } do land.mark("Forage" .. i, p[1], p[2], 0, 0) end
	Set.lanternPole(kit, land.at(12, 98, 200), { shadow = true })
	Set.wall(kit, O, { { -84, 60 }, { -84, 104 }, { 84, 104 }, { 84, 60 } }, -10, 60, 4)
	Set.wall(kit, O, { { -84, -60 }, { -84, -104 }, { 84, -104 }, { 84, -60 } }, -10, 60, 4)
	return Set.finish(kit, "Area_bridge")
end
