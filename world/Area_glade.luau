--!nocheck
-- THE UNICORN'S TRIAL: a silver glade round a moonlit pool; standing stones on the north-west knoll, the poachers' camp behind boulders in the east.
return function(Kit)
	local Land, Set = require("./lib/wild_land"), require("./lib/wild_set")
	local kit = Kit.new("Area_glade", 41)
	local V, CF, A = Kit.V, Kit.CF, Kit.A
	local O = Kit.offset("Area_glade")
	local ss, fbm, lerp = Land.ss, Land.fbm, Land.lerp
	local trail, trailAt, trailLen = Land.path(Land.smooth({ { -4, 116 }, { 0, 96 }, { 10, 72 }, { -2, 50 }, { -14, 34 } }, 4))
	local function pool(x, z)
		local a = math.atan2(z + 4, x)
		return math.sqrt((x / 1.35) ^ 2 + (z + 4) ^ 2) + 2.2 * math.sin(a * 3 + 1) + 1.4 * math.sin(a * 5)
	end
	local CAMP, KNOLL = { 74, 14 }, { -56, -50 }
	local function h(x, z)
		local R = math.sqrt(x * x + z * z) + fbm(x, z, 50, 4) * 8
		local p = pool(x, z)
		local y = 2.6 * ss(22, 70, p) + 2 * fbm(x, z, 44, 1) * ss(26, 50, p)
		y = lerp(y, 6.5, ss(34, 17, math.sqrt((x - KNOLL[1]) ^ 2 + (z - KNOLL[2]) ^ 2)))
		y = lerp(y, 2, ss(24, 13, math.sqrt((x - CAMP[1]) ^ 2 + (z - CAMP[2]) ^ 2)))
		y = lerp(y, -3.4, ss(24, 14, p))
		return y + 28 * ss(100, 142, R)
	end
	require("./lib/ground").real(kit, O, function(x, z) return math.max(0, math.sqrt(x * x + z * z) - 66) end, { hill = "moss" }) -- photographed ground, real plants, rocks and trees
	local land = Land.new(kit, O, {
		xs = Land.lines(-148, 148, 24, -96, 96, 12), zs = Land.lines(-148, 148, 24, -96, 104, 12), h = h,
		paint = function(x, y, z, up)
			local n = fbm(x, z, 28, 6)
			if up < 0.73 then return "Slate", Land.mix("#7a8798", "#667183", 0.5 + n) end
			if pool(x, z) < 21 then return "Mud", Land.mix("#8fa3ad", "#7c93a4", 0.5 + n) end
			if math.sqrt((x - CAMP[1]) ^ 2 + (z - CAMP[2]) ^ 2) < 15 then return "Ground", "#7a6a55" end
			return "Grass", Land.mix("#8fa79c", "#a9b8b4", 0.5 + n)
		end,
	})
	land.pool = pool
	kit:marker("Pool", CF(O + V(0, -0.9, -4)))
	for i = 1, 8 do
		local a = math.rad(i * 45 - 100)
		local b = math.rad(i * 45 - 55)
		local x, z = math.cos(a) * 45, math.sin(a) * 34 - 4
		land.mark("Unicorn" .. i, x, z, math.cos(b) * 45, math.sin(b) * 34 - 4)
	end
	for i, p in { { 66, 6 }, { 72, 28 }, { 62, -34 }, { -74, 22 } } do land.mark("Poacher" .. i, p[1], p[2], 0, 0) end
	for i, p in { { 18, 56 }, { -34, 52 }, { -66, 4 }, { -40, -36 }, { 14, -52 }, { 54, -10 } } do land.mark("Hide" .. i, p[1], p[2], 0, -4) end
	land.mark("Exit", 10, 98, 0, 40)
	for i = 1, 4 do land.mark("Arrive" .. i, ({ 0, 5, -4, 7 })[i], ({ 91, 90, 95, 94 })[i], 0, 0) end
	for i, p in { { -30, 78 }, { 40, 70 }, { 80, 44 }, { 84, -30 }, { 30, -78 }, { -22, -76 }, { -84, -26 }, { -78, 44 } } do land.mark("Forage" .. i, p[1], p[2], 0, 0) end
	kit:prop("night_pool", CF(O + V(0, -0.9, -4))) -- the far bank and the sky lie in it
	Set.lanternPole(kit, land.at(10, 98, 200), { shadow = true })
	Set.ringWall(kit, O, 0, 0, 106, 106, -8, 60, 20)
	require("./lib/ground").cover(kit, land, { x0 = -100, x1 = 100, z0 = -100, z1 = 112, max = 26, focus = { { 3, 92, 12 }, { 0, 34, 14 }, { -40, 0, 9 }, { 40, 0, 9 }, { CAMP[1], CAMP[2], 12 } }, kind = function(x, z) if pool(x, z) < 25 then return nil end return if math.sqrt((x - CAMP[1]) ^ 2 + (z - CAMP[2]) ^ 2) < 12 then "mud" else "moss" end }) -- ground close to, where people stand
	require("./lib/ground").understory(kit, land, { n = 120, x0 = -95, x1 = 95, z0 = -95, z1 = 105, gap = 6.5, region = function(x, z) return pool(x, z) > 27 and math.sqrt((x - CAMP[1]) ^ 2 + (z - CAMP[2]) ^ 2) > 13 and x * x + z * z < 8100 end })
	-- the shore: no straight line of it left bare. Stones half in, reeds, roots and moss hanging over
	do
		local rr = kit.r
		for i = 1, 74 do
			local a = i / 74 * 2 * math.pi + rr(-0.03, 0.03)
			local ca, sa = math.cos(a), math.sin(a)
			local R = 10
			while land.y(ca * R * 1.25, sa * R - 4) < -1.05 and R < 34 do R += 0.4 end -- where the ground comes out of the water
			local x, z = ca * R * 1.25, sa * R - 4
			local out = rr(-0.8, 1)
			local n = kit.pick({ "rock_a", "rock_b", "rock_c", "reeds", "rock_b", "grass_tuft", "fern", "reeds" })
			kit:prop(n, land.lean(x + ca * out, z + sa * out, rr(0, 360), 0.7, if string.sub(n, 1, 4) == "rock" then -0.35 else -0.1), nil, rr(0.8, 1.5))
			if i % 9 == 0 then kit:prop(if i % 2 == 0 then "roots" else "log", land.lean(x + ca * 2.5, z + sa * 2.5, rr(0, 360), 0.8, -0.3), nil, rr(0.7, 1)) end
		end
	end
	-- ── what stands about: pale trees all round, stones on the knoll, the poachers' fire (not very well hidden), reeds and lilies at the water ──
	local r = kit.r
	local function oval(x, z) return math.sqrt((x / 45) ^ 2 + ((z + 4) / 34) ^ 2) end -- the unicorn's ring is 1
	local keep = { { -4, 114, 10 }, { 0, 96, 13 }, { 6, 84, 10 }, { 10, 72, 9 }, { 4, 61, 9 }, { -2, 50, 9 }, { 10, 98, 9 }, { CAMP[1], CAMP[2], 15 }, { KNOLL[1], KNOLL[2], 17 } }
	for _, p in { { -30, 78 }, { 40, 70 }, { 80, 44 }, { 84, -30 }, { 30, -78 }, { -22, -76 }, { -84, -26 }, { -78, 44 } } do table.insert(keep, { p[1], p[2], 5 }) end
	for _, p in { { 66, 6 }, { 72, 28 }, { 62, -34 }, { -74, 22 }, { 18, 56 }, { -34, 52 }, { -66, 4 }, { -40, -36 }, { 14, -52 }, { 54, -10 } } do table.insert(keep, { p[1], p[2], 6 }) end
	-- where she runs with you before she leaves the ground (shared/night_sky Sky.loop): nothing stands there
	local RUN = { { 1, 87 }, { 8, 65 }, { 23, 45 }, { 40, 23 }, { 46, -2 }, { 40, -26 }, { 17, -40 }, { -16, -40 }, { -40, -25 }, { -47, 0 }, { -41, 25 }, { -25, 41 }, { -7, 41 }, { 0, 27 } }
	for i = 1, #RUN - 1 do for u = 0, 0.8, 0.2 do table.insert(keep, { RUN[i][1] + (RUN[i + 1][1] - RUN[i][1]) * u, RUN[i][2] + (RUN[i + 1][2] - RUN[i][2]) * u, 8 }) end end
	local MOONLIT = { leaves = "#a9bdb6" }
	Set.scatter(kit, land, { n = 74, x0 = -108, x1 = 108, z0 = -108, z1 = 108, gap = 9.5, keep = keep, region = function(x, z) local R = math.sqrt(x * x + z * z) return R > 70 and R < 108 and not (math.abs(x) < 19 and z < 0) end, list = {
		{ "tree_pale", 0.75, 1.15, solid = V(2.2, 16, 2.2), sink = 0.3, lean = 0.2 }, { "tree_pale", 0.6, 0.9, solid = V(2.2, 16, 2.2), sink = 0.3, lean = 0.2 }, { "tree_birch", 0.8, 1.2, solid = V(1.6, 14, 1.6), sink = 0.3, lean = 0.2, colors = MOONLIT }, { "tree_pine", 0.7, 1, solid = V(2, 14, 2), sink = 0.3, lean = 0.1 } } })
	-- the wood goes on up the hill all round, and its tops are the skyline; open only where the moon comes up
	local function hill(a, b) return function(x, z) local R = math.sqrt(x * x + z * z) return R > a and R < b and not (math.abs(x) < 19 and z < 0) end end
	for _, w in { { 104, 122, 58, 7.5, { { "pine_mid", 0.8, 1.25, sink = 0.6, lean = 0.1 }, { "pine_far", 0.8, 1.2, sink = 0.6, lean = 0.1 }, { "tree_pale", 0.7, 1.1, sink = 0.5, lean = 0.25 }, { "tree_dead", 0.8, 1.2, sink = 0.5, lean = 0.3 } } }, { 122, 141, 84, 6.5, { { "pine_far", 0.85, 1.5, sink = 0.8, lean = 0.1 }, { "pine_far", 0.7, 1.1, sink = 0.8, lean = 0.15 }, { "pine_far", 1.1, 1.7, sink = 0.8, lean = 0.08 } } }, { 98, 124, 9, 24, { { "cliff_real_b", 0.7, 1.1, sink = 4.6, lean = 0.5 } } }, { 96, 122, 60, 5, { { "fern", 1.2, 2 }, { "bush_brown", 0.8, 1.4, sink = 0.2 } } } } do
		Set.scatter(kit, land, { n = w[3], x0 = -142, x1 = 142, z0 = -142, z1 = 142, gap = w[4], keep = keep, region = hill(w[1], w[2]), list = w[5] })
	end
	Set.scatter(kit, land, { n = 9, x0 = -76, x1 = 76, z0 = -66, z1 = 66, gap = 24, keep = keep, region = function(x, z) return oval(x, z) > 1.55 and math.abs(x) > 20 end, list = { { "tree_birch", 0.75, 1, solid = V(1.6, 14, 1.6), sink = 0.3, lean = 0.3, colors = MOONLIT } } })
	Set.scatter(kit, land, { n = 16, x0 = -84, x1 = 84, z0 = -76, z1 = 76, gap = 13, keep = keep, region = function(x, z) return oval(x, z) > 1.5 end, list = { { "bush_a", 0.9, 1.2 }, { "bush_b", 0.9, 1.2 }, { "fern", 1, 1.6 } } })
	Set.scatter(kit, land, { n = 26, x0 = -70, x1 = 70, z0 = -56, z1 = 56, gap = 6, region = function(x, z) return pool(x, z) > 25 and oval(x, z) < 1.6 end, list = { { "flowers_a", 0.8, 1.3 }, { "flowers_b", 0.8, 1.3 }, { "grass_tuft", 0.9, 1.5 } } })
	Set.scatter(kit, land, { n = 15, x0 = -40, x1 = 40, z0 = -34, z1 = 28, gap = 5, region = function(x, z) local p = pool(x, z) return p > 18.5 and p < 21 and math.abs(math.atan2(z + 4, x) - 1.4) > 0.5 end, list = { { "reeds", 0.7, 1.1, sink = 0.4 } } })
	-- moonflowers: in drifts, thick at the water and thinning away along the path she comes by, never sprinkled evenly
	for i, d in { { -27, 14, 6 }, { -33, -6, 5 }, { -22, -26, 6 }, { 6, -31, 5 }, { 30, -20, 6 }, { 36, 2, 5 }, { 24, 20, 6 }, { 5, 27, 4 }, { 9, 62, 5 }, { -10, 74, 4 }, { 11, 88, 4 }, { -48, -38, 5 } } do
		for k = 1, d[3] do
			local a, q = k * 2.4 + i, 1.1 * math.sqrt(k) * r(0.8, 1.5)
			local x, z = d[1] + math.cos(a) * q * 1.5, d[2] + math.sin(a) * q
			if pool(x, z) > 20.5 then kit:prop("night_moonflower_" .. ({ "a", "b", "a", "c" })[(k + i) % 4 + 1], land.lean(x, z, r(0, 360), 0.6, -0.04), nil, r(0.9, 1.5)) end
		end
		kit:light(land.at(d[1], d[2], 0, 1.6), { color = "#b4ccff", brightness = 1.5, range = 12 })
	end
	do -- her meadow: long silver grass in drifts, deep under the trees' edge and round the water, worn short where she runs
		local names, n = { "a", "b", "a", "c", "b" }, 0
		for i = -13, 13 do
			for j = -13, 15 do
				local x, z = i * 5.4 + (j % 2) * 2.7 + r(-1.3, 1.3), j * 4.7 + r(-1.2, 1.2)
				local p, R = pool(x, z), math.sqrt(x * x + z * z)
				local ring, way = math.abs(oval(x, z) - 1), trail(x, z)
				local deep = 0.5 + 0.9 * fbm(x, z, 26, 11) + 0.25 * ss(48, 66, R)
				local ok = p > 21.5 and R < 72 and way > 3.2 and (x - CAMP[1]) ^ 2 + (z - CAMP[2]) ^ 2 > 250 and (x - KNOLL[1]) ^ 2 + (z - KNOLL[2]) ^ 2 > 60
				if ok and deep > 0.3 + 0.32 * ss(0.14, 0.03, ring) then
					n += 1
					kit:prop("night_meadow_" .. names[(n * 3 + i) % 5 + 1], land.lean(x, z, r(-24, 24), 0.9, -0.02), { colors = { grass = kit.pick({ "#94a283", "#a5b096", "#84936f", "#b2b8a4" }) } }, r(0.85, 1.2) * (0.72 + 0.4 * math.clamp(deep, 0, 1)))
				elseif ok and R < 62 then -- where she runs it is worn down to turf, not to earth
					n += 1
					Set.prop(kit, "night_meadow_" .. names[(n * 3 + i) % 3 + 1], land.lean(x, z, r(0, 360), 0.95, -0.03), V(r(1, 1.2), r(0.3, 0.46), r(1, 1.2)), { grass = kit.pick({ "#7f8f6a", "#8b9a74", "#73835f" }) })
				end
			end
		end
		print("  meadow", n)
	end
	for _, p in { { -16, -14, 34 }, { 15, 4, 34 } } do kit:light(CF(O + V(p[1], 7, p[2])), { color = "#c4d6ff", brightness = 1.1, range = p[3] }) end -- the water gives the moon back to everything that leans over it
	for i, p in { { -9, -12 }, { 12, 3 }, { 5, -15 }, { -15, 1 } } do kit:prop("lily_pads", CF(O + V(p[1], -0.88, p[2])) * A(0, i * 80, 0), nil, r(0.9, 1.3)) end
	for i = 1, 7 do -- seven stones; the eighth went for a gatepost
		local a = i * 45
		local x, z = KNOLL[1] + math.cos(math.rad(a)) * 9.5, KNOLL[2] + math.sin(math.rad(a)) * 9.5
		local s = r(0.75, 1.1)
		kit:prop("standing_stone", land.lean(x, z, a + r(-20, 20), 0.5, -0.5), nil, s)
		kit:solid(land.at(x, z, a) * CF(0, 5 * s, 0), V(3, 10 * s, 2.4))
	end
	kit:prop("tent", land.at(CAMP[1] + 7, CAMP[2] - 3, 250), { colors = { canvas = "#8d8a7e" } }, 0.9)
	require("./lib/night_fire")(kit, Kit, land.at(CAMP[1], CAMP[2] + 1, 0), 0.9)
	kit:light(land.at(CAMP[1], CAMP[2] + 1, 0) * CF(0, 1.8, 0), { color = "#ff9a4c", range = 26, brightness = 1.6 })
	kit:prop("crate", land.at(CAMP[1] + 3, CAMP[2] + 8, 25), nil, 1)
	kit:prop("sack", land.at(CAMP[1] - 1, CAMP[2] + 8, 70), nil, 1)
	kit:prop("rope_coil", land.at(CAMP[1] + 4, CAMP[2] + 5, 10), nil, 1)
	kit:prop("log", land.at(CAMP[1] - 5, CAMP[2] - 3, 60), nil, 0.7)
	for _, p in { { -12, -9, 1.2 }, { -13, 3, 0.9 }, { -8, 12, 1.1 } } do -- between their fire and the glade
		local cf = land.lean(CAMP[1] + p[1], CAMP[2] + p[2], r(0, 360), 0.3, -0.7)
		kit:prop("boulder", cf, nil, p[3])
	end
	Set.walk(kit, land, trailAt, 0.05, 0.97, "glade path")
	require("./lib/town").real(kit, Kit, { props = true }) -- rope, iron, cloth, boards and stone in photographed materials, as on the forest road
	for _, p in kit.model:GetDescendants() do -- a boulder stood out of the slope over the way home as if it hung in the air (the PM, 2 Jan)
		if p:IsA("BasePart") and string.match(p:GetAttribute("Mesh") or "", "^cliff_real") and (p.CFrame.Position - O - V(19, 7, 109)).Magnitude < 9 then p:Destroy() end
	end
	require("./lib/shop_lib").finish(kit, { Fabric = "jute", Wood = "beam", WoodPlanks = "plank", Slate = "boulder", Grass = "moss", Basalt = "boulder" })
	return Set.finish(kit, "Area_glade")
end
