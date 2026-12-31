--!nocheck
-- THE BRIDGE TROLL: a deep slate ravine (runs along X), a rope bridge along −Z, a river 58 below, Grumbold's home on a shelf under the south end.
-- Toggles: BridgeSpan (planks, ropes and their colliders: everything that falls when the ropes are cut), RopeCut1/2 (the two frayed knots inside it).
return function(Kit)
	local Land, Set, Still = require("./lib/wild_land"), require("./lib/wild_set"), require("./lib/_still_land")
	local kit = Kit.new("Area_bridge", 31)
	local V, CF, A = Kit.V, Kit.CF, Kit.A
	local O = Kit.offset("Area_bridge")
	local ss, fbm, lerp = Land.ss, Land.fbm, Land.lerp
	local trail, trailAt, trailLen = Land.path(Land.smooth({ { 6, 124 }, { 4, 100 }, { -10, 74 }, { 2, 52 }, { 0, 38 } }, 4))
	local trailN, trailNAt, trailNLen = Land.path(Land.smooth({ { 0, -38 }, { -4, -54 }, { 12, -76 }, { 6, -100 } }, 4))
	-- the goat path: from the top, along the bank, down to his front door
	local goat, goatAt, goatLen = Land.path(Land.smooth({ { 33, 52, 0 }, { 41, 45, -1 }, { 37.5, 37, -5 }, { 29, 31, -10.5 }, { 20, 26.5, -15.4 }, { 15, 26, -16 } }, 4))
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
		-- the goat path is cut into the wall and built up on its outer edge
		local gd, gy = goat(x, z)
		return lerp(y, gy, ss(7.5, 3.6, gd))
	end
	require("./lib/ground").real(kit, O, function(x, z) return math.min((trail(x, z)), (trailN(x, z)), (goat(x, z))) end) -- photographed ground, real plants, rocks and trees
	local land = Land.new(kit, O, {
		xs = Land.lines(-118, 118, 17, -34, 51, 5.7), zs = Land.lines(-128, 128, 15, -39, 39, 6), h = h, jit = 0.2, thick = 3,
		paint = function(x, y, z, up)
			local n = fbm(x, z, 26, 6)
			if y < -56 then return "Slate", Land.mix("#4c6468", "#3f5358", 0.5 + n) end
			if up < 0.72 then return "Slate", Land.mix("#62697f", "#7b7f8c", 0.5 + n + y / 90) end
			if y < -10 then return "Ground", Land.mix("#7a6a55", "#6b6257", 0.5 + n) end
			return "Grass", Land.mix("#4f6f55", "#6e7f56", 0.4 + n)
		end,
	})
	-- ───────── the bridge ─────────
	local r = kit.r
	local function deck(t) return V(0, 0.2 - 4 * 3.6 * t * (1 - t), 37 - 74 * t) + O end
	local function rail(t, s) return deck(t) + V(s * (4.55 - 0.25 * math.sin(t * math.pi)), 3.7 + 0.35 * (2 * t - 1) ^ 2, 0) end
	local HEMP = { "#6e5d45", "#62523c", "#584a36" }
	kit:group("BridgeSpan", function()
		for i = 0, 9 do -- what your feet believe in
			local a, b = deck(i / 10), deck((i + 1) / 10)
			kit:solid(Kit.look((a + b) / 2, b) * CF(0, -0.4, 0), V(9, 0.8, (b - a).Magnitude + 0.3))
		end
		local N = 42
		for i = 0, N - 1 do -- planks: no two cut by the same man on the same day
			local t = (i + 0.5) / N
			local a, b = deck(t - 0.01), deck(t + 0.01)
			local cf = Kit.look(deck(t), deck(t) + (b - a)) * CF(r(-0.22, 0.22), -0.27, 0) * A(r(-1.4, 1.4), r(-2.6, 2.6), r(-1.2, 1.2))
			if i == 17 then cf = cf * A(0, 0, -7) * CF(0, -0.25, 0) end -- the one everybody warns you about
			Set.prop(kit, "bridge_plank", cf, V(r(0.93, 1.03), 1, r(0.86, 0.98)), { wood = kit.pick({ "#7d5c3c", "#8a6746", "#6f5236", "#75604a" }) })
		end
		for _, s in { -1, 1 } do
			for k, q in { { 0, 0.34 }, { -1.75, 0.2 } } do -- hand rope and knee rope
				local prev = rail(0, s) + V(0, q[1], 0)
				for i = 1, 16 do
					local p = rail(i / 16, s) + V(0, q[1] + r(-0.05, 0.05), 0)
					kit:cyl(Kit.look((prev + p) / 2, p) * A(0, 90, 0), q[2], (p - prev).Magnitude + 0.15, "Fabric", kit.pick(HEMP), { shadow = k == 1, collide = false })
					prev = p
				end
			end
			local prev = deck(0) + V(s * 4.3, -0.62, 0) -- the cable the planks are tied to
			for i = 1, 12 do
				local p = deck(i / 12) + V(s * 4.3, -0.62, 0)
				kit:cyl(Kit.look((prev + p) / 2, p) * A(0, 90, 0), 0.42, (p - prev).Magnitude + 0.2, "Fabric", "#4f4230", { shadow = false, collide = false })
				prev = p
			end
			for i = 1, 20 do -- hangers, each with its own idea of upright
				local t = (i - 0.5) / 20
				local a, b = rail(t, s), deck(t) + V(s * 4.35, -0.6, r(-0.7, 0.7))
				kit:cyl(Kit.look((a + b) / 2, b) * A(0, 90, 0), 0.15, (b - a).Magnitude, "Fabric", kit.pick(HEMP), { shadow = false, collide = false })
				if i % 5 == 2 then kit:cyl(CF(a) * A(0, 90, 0), 0.6, 0.55, "Fabric", "#584a36", { shadow = false, collide = false }) end
			end
		end
		for i, t in { 0.13, 0.36, 0.62, 0.86 } do -- lanterns tied to the hand rope, first one side, then the other: they go down with it
			Set.lantern(kit, CF(rail(t, if i % 2 == 0 then 1 else -1) + V(0, 0.1, 0)), { brightness = 1.5, range = 22, scale = 0.7 })
		end
		for i, s in { -1, 1 } do -- where the ropes have been worrying themselves thin
			kit:group("RopeCut" .. i, function()
				local at = rail(0.03, s)
				for k = -1, 1 do kit:cyl(CF(at) * CF(0, 0, k * 0.34) * A(0, 90, 0), if k == 0 then 0.74 else 0.66, 0.33, "Fabric", "#6a5a43", { shadow = false, collide = false }) end -- the lashing, three turns
				for k = 1, 5 do kit:cyl(CF(at) * A(r(-60, 60), r(0, 360), r(20, 80)) * CF(0.4, 0, 0), 0.07, r(0.7, 1.2), "Fabric", "#8a775a", { shadow = false, collide = false }) end
			end)
		end
	end)
	for _, z in { 38.2, -38.2 } do -- four posts that were trees when the bridge was young
		for _, s in { -1, 1 } do
			local cf = land.at(s * 5.4, z, if z > 0 then 0 else 180, -0.6)
			kit:prop(if s > 0 then "night_post" else "night_post_b", cf * A(if z > 0 then 4 else -4, r(0, 360), r(-2, 2)), nil, 0.95)
			Set.trunk(kit, cf, 2, 11)
			local e = z > 0 and 1 or -1 -- and the stays that hold them back
			Set.rope(kit, (cf * CF(0, 8, 0)).Position, land.at(s * 8.5, z + e * 11, 0, 0.1).Position, { d = 0.3, sag = 0.4, n = 3, color = "#584a36" })
			kit:prop("rope_post", land.at(s * 8.5, z + e * 11, 0, -0.9), nil, 0.55)
		end
	end
	Set.lantern(kit, land.at(-3.7, 38.4) * CF(0, 8.2, 0), { brightness = 1.4, range = 22, shadow = true })
	Set.beam(kit, land.at(-5.4, 38.2).Position + V(0, 8.4, 0), land.at(-3.4, 38.5).Position + V(0, 8.5, 0), 0.3, 0.3)
	Set.lantern(kit, land.at(4.2, -38.4) * CF(0, 8, 0), { brightness = 2.4, range = 40, color = "#ffc58a" })
	Set.beam(kit, land.at(5.4, -38.2).Position + V(0, 8.2, 0), land.at(3.9, -38.4).Position + V(0, 8.3, 0), 0.3, 0.3)
	for _, x in { -9.5, 9.5 } do -- he has lit two fires, in case anybody comes
		kit:prop("camp_fire", land.at(x, -42.5, x * 7, 0), nil, 1.5)
		kit:light(land.at(x, -42.5) * CF(0, 3.6, 0), { color = "#ff9a4d", brightness = 5, range = 50, shadow = x > 0 })
	end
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
	-- ───────── the ravine: strata, ledges, a river with somewhere to be ─────────
	kit:box(CF(O + V(0, -57.2, 0)), V(196, 0.3, 52), "Glass", "#3f6f78", { trans = 0.3, refl = 0.2, collide = false, shadow = false, name = "River" })
	for i = 1, 16 do -- white water round the stones
		local x = -78 + i * 9.6 + r(-3, 3)
		local z = mid(x) + r(-8, 8)
		kit:prop("boulder", CF(O + V(x, -60.5, z)) * A(r(-10, 10), r(0, 360), r(-10, 10)), { colors = { stone = "#4d5a60", moss = "#4a6350" } }, r(0.6, 1.15))
		for k = 1, 3 do kit:ball(CF(O + V(x + r(-5, 5), -57, z + r(-4, 4))) * A(0, r(-25, 25), 0), V(r(3, 7), 0.12, r(0.5, 1.3)), "Glass", "#a9c4cc", { trans = 0.74, collide = false, shadow = false }) end
	end
	for i, p in { { -17, 12 }, { 17, 11 }, { -20, -12.5 }, { 19, -13 }, { -44, 3 }, { 46, 8 } } do -- lights by the water: he likes to see what he's washing
		local at = CF(O + V(p[1], -57.6, mid(p[1]) + p[2]))
		kit:prop("boulder_real_b", at * CF(0, -1.6, 0) * A(0, i * 70, 0), nil, 0.9)
		Set.lanternPole(kit, at * CF(0, 1.6, 0) * A(0, i * 97, 0), { h = 7, brightness = 2, range = 34, shadow = i == 2 })
	end
	for _, e in { -1, 1 } do -- the walls: slabs leaning out of the slate, ivy hanging off the lips
		for i = 1, 13 do
			local x = -76 + i * 11 + r(-3, 3)
			local z = mid(x) + e * r(20, 27)
			local y = land.y(x, z)
			local skip = e > 0 and (math.abs(x) < 27 or goat(x, z) < 13)
			if not skip then
				kit:prop(kit.pick({ "cliff_chunk_a", "cliff_chunk_b" }), CF(O + V(x, y - r(4, 8), z + e * 2.4)) * A(r(-8, 8), (e > 0 and 180 or 0) + r(-25, 25), r(-6, 6)), { colors = { stone = kit.pick({ "#5b6276", "#666b7c", "#525a6b" }) } }, r(0.9, 1.5))
			end
			local lip = mid(x) + e * 37.5
			if not (e > 0 and goat(x, lip) < 8) and math.abs(x) > (if e > 0 then 31 else 11) and math.abs(x) < 70 then
				kit:prop("ivy_patch", CF(O + V(x + 3, land.y(x, lip) - 6.2, lip - e * 2.6)) * A(e * -14, e > 0 and 0 or 180, 0), nil, r(0.8, 1.15))
				kit:prop(kit.pick({ "rock_a", "rock_c", "bush_b" }), land.lean(x + r(-4, 4), lip + e * 2.5, r(0, 360), 0.8, -0.3), nil, r(0.8, 1.5))
			end
		end
	end
	-- ───────── the goat path down ─────────
	Still.tread(kit, land, goatAt, goatLen, { from = 0.02, to = 0.98, w = 3.3, colors = { "#6b6a4e", "#716b50", "#66654b", "#756f54" } })
	for i = 0, 6 do -- posts and a rope on the side that matters
		local x, z, _, tx, tz = goatAt(0.2 + i * 0.12)
		local p = land.at(x - tz * 3.6, z + tx * 3.6, 0, -0.4)
		kit:prop("rope_post", p, nil, 0.75)
		if i < 6 then
			local x2, z2, _, ux, uz = goatAt(0.2 + (i + 1) * 0.12)
			Set.rope(kit, p.Position + V(0, 2.6, 0), land.at(x2 - uz * 3.6, z2 + ux * 3.6, 0, 2.2).Position, { d = 0.18, sag = 0.5, n = 3 })
		end
	end
	for i = 0, 10 do -- steps where goats would not need any
		local x, z, _, tx, tz = goatAt(0.3 + i * 0.058)
		local p = land.at(x, z).Position
		kit:box(Kit.look(p, p + V(tx, 0, tz)) * CF(r(-0.3, 0.3), 0.02, 0) * A(0, r(-6, 6), r(-2, 2)), V(4.4, 0.42, 0.7), "Wood", "#6b4f35", { vary = 0.12, collide = false })
	end
	Set.walk(kit, land, goatAt, 0.02, 0.98, "goat path")
	Still.wayLight(kit, land, 37, 52, 200)
	-- ───────── his camp: a fire, a tent he does not fit in, and everything anybody ever dropped ─────────
	local function at(x, z, yaw, dy) return land.at(x, z, yaw, dy) end
	kit:prop("camp_fire", at(-4, 21, 20, 0), nil, 1.15)
	kit:light(at(-4, 21) * CF(0, 1.9, 0), { color = "#ff9a4d", brightness = 2, range = 27, shadow = true })
	kit:emitter(at(-4, 21) * CF(0, 3, 0), { Texture = "rbxasset://textures/particles/smoke_main.dds", Rate = 3, Lifetime = Kit.roblox.NumberRange.new(4, 7), Speed = Kit.roblox.NumberRange.new(1.5, 3), Size = Kit.roblox.NumberSequence.new(1.6, 4), Transparency = Kit.roblox.NumberSequence.new(0.86, 1) })
	kit:prop("tent", at(13.6, 18.6, 78, -0.2), { colors = { canvas = "#7a6a4e" } }, 0.85)
	kit:prop("bones_pile", at(-13, 17, 50), nil, 1.1)
	kit:prop("barrel", at(9.5, 30.4, 10), nil, 1.1)
	kit:prop("barrel", at(12, 31, 70), nil, 0.95)
	kit:prop("crate", at(6.6, 30.8, 24), nil, 1.05)
	kit:prop("crate", at(6.9, 30.7, 50) * CF(0, 2.15, 0), nil, 0.8)
	kit:prop("sack", at(3.6, 30.6, 0), nil, 1.2)
	kit:prop("log", at(-5, 26.4, 8), nil, 0.62) -- where one sits
	kit:prop("stool", at(1.4, 21.6, 200), nil, 1) -- where the other one would
	local shelf = at(-2, 31.4, 0)
	for k = 0, 1 do kit:box(shelf * CF(0, 2.2 + k * 1.7, 0.4), V(7.6, 0.28, 1.3), "WoodPlanks", "#6f5236", { collide = false, tilt = 1.2 }) end
	for _, x in { -3.3, 3.2 } do kit:box(shelf * CF(x, 2, 0.6), V(0.4, 4.4, 0.5), "Wood", "#5d4129", { collide = false }) end
	for i = 1, 11 do kit:prop(if i % 4 == 0 then "night_jam" else "night_jar", shelf * CF(-3.1 + (i - 1) % 6 * 1.12 + r(-0.1, 0.1), 2.35 + math.floor((i - 1) / 6) * 1.7, 0.3) * A(0, r(-30, 30), 0), nil, r(1, 1.35)) end -- washed, in rows
	local w0, w1 = at(-16, 17).Position + V(0, 6, 0), at(4.5, 14.6).Position + V(0, 6.2, 0)
	Set.rope(kit, w0, w1, { d = 0.12, sag = 1, n = 8 })
	kit:prop("rope_post", at(-16, 17, 0, -0.3), nil, 1.45)
	kit:prop("rope_post", at(4.5, 14.6, 0, -0.3), nil, 1.45)
	for i, c in { "#8c4a3f", "#d8cba6", "#4f6b6c", "#b9ad8c" } do -- his washing. One of them is a sail
		local t, h = 0.1 + i * 0.17, i == 2 and 3 or 2
		local p = w0:Lerp(w1, t) - V(0, 4 * t * (1 - t) + h / 2, 0)
		kit:box(Kit.look(p, p + (w1 - w0):Cross(V(0, 1, 0))) * A(r(-7, 7), 0, r(-2, 2)), V(i == 2 and 3.2 or 1.8, h, 0.1), "Fabric", c, { collide = false })
	end
	-- ───────── the banks ─────────
	Still.way(kit, land, trailAt, trailLen, { from = 0.05, to = 1, w = 6.5, colors = { "#6b6a4e", "#716b50", "#66654b", "#756f54" }, every = 6, edge = { { "grass_tuft", 0.9, 1.5 }, { "flowers_a", 0.7, 1.1 }, { "rock_a", 0.7, 1.3 }, { "fern", 0.6, 1 } } })
	Still.way(kit, land, trailNAt, trailNLen, { from = 0, to = 0.95, w = 6, colors = { "#62634a", "#69654c", "#5d5e47" }, every = 7, edge = { { "grass_tuft", 0.9, 1.5 }, { "rock_b", 0.7, 1.4 }, { "fern", 0.7, 1.1 } } })
	kit:prop("signpost", land.at(9, 47, 200, -0.3), nil, 0.8)
	require("./lib/ground").understory(kit, land, { n = 70, x0 = -95, x1 = 95, z0 = -95, z1 = 105, gap = 6, region = function(x, z) return math.abs(z) > 47 and math.min((trail(x, z)), (trailN(x, z))) > 4.5 and math.min((trail(x, z)), (trailN(x, z))) < 40 end })
	Still.wayLight(kit, land, -14, 66, 80)
	Still.wayLight(kit, land, -9, -58, -40, { brightness = 0.7, range = 16 })
	local put = {}
	local function clear(x, z) return trail(x, z) > 9 and trailN(x, z) > 9 and goat(x, z) > 9 and math.abs(z - mid(x)) > 42 and (x - 12) ^ 2 + (z - 98) ^ 2 > 100 end
	Still.pines(kit, land, { n = 7, x0 = -60, x1 = 60, z0 = 44, z1 = 100, s0 = 0.8, s1 = 1.05, gap = 24, near = true, placed = put, ok = clear })
	Still.pines(kit, land, { n = 24, x0 = -84, x1 = 84, z0 = 46, z1 = 108, s0 = 0.65, s1 = 1.1, gap = 12, placed = put, ok = clear })
	Still.pines(kit, land, { n = 34, x0 = -88, x1 = 88, z0 = -112, z1 = -44, s0 = 0.7, s1 = 1.25, gap = 11, placed = put, ok = clear })
	local bank = function(x, z) return math.abs(z - mid(x)) > 40 and trail(x, z) > 6 and trailN(x, z) > 6 and goat(x, z) > 6.5 end
	Set.scatter(kit, land, { n = 120, x0 = -82, x1 = 82, z0 = -104, z1 = 106, gap = 6, region = bank, keep = { { 12, 98, 6 } }, list = {
		{ "grass_tuft", 0.9, 1.8, lean = 0.8 }, { "grass_tuft", 0.9, 1.8, lean = 0.8, colors = { leaf = "#7d8656" } }, { "fern", 0.7, 1.3, lean = 0.7 }, { "bush_a", 0.7, 1.2 }, { "bush_b", 0.7, 1.2, colors = { leaf = "#6a7444" } }, { "rock_b", 0.8, 1.8, lean = 0.8, sink = 0.3 }, { "flowers_b", 0.8, 1.2, lean = 0.6 },
	} })
	Set.scatter(kit, land, { n = 10, x0 = -80, x1 = 80, z0 = -100, z1 = 102, gap = 26, region = function(x, z) return bank(x, z) and trail(x, z) > 10 and trailN(x, z) > 10 end, list = { { "boulder", 0.6, 1, lean = 0.5, sink = 0.6 }, { "log", 0.8, 1.1, lean = 1 }, { "stump", 0.7, 1.1, lean = 0.6 } } })
	Set.wall(kit, O, { { -84, 60 }, { -84, 104 }, { 84, 104 }, { 84, 60 } }, -10, 60, 4)
	Set.wall(kit, O, { { -84, -60 }, { -84, -104 }, { 84, -104 }, { 84, -60 } }, -10, 60, 4)
	-- underfoot, where people stand: the cart's own ground (Jamie, 28 Dec 19:42)
	require("./lib/ground").cover(kit, land, { x0 = -14, x1 = 18, z0 = -76, z1 = 104, max = 32, gap = 7.6, focus = { { 3, 92, 12 }, { 0, 50, 11 }, { 0, -49, 11 }, { -6, 70, 7 } }, kind = function(x, z) if math.abs(z) < 43 or math.min((trail(x, z)), (trailN(x, z))) < 3.5 then return nil end return if kit.R() < 0.4 then "leaf" else "moss" end })
	require("./lib/town").real(kit, Kit, { props = true }) -- rope, iron, cloth, boards and stone in photographed materials, as on the forest road
	require("./lib/shop_lib").finish(kit, { Fabric = "jute", Wood = "beam", WoodPlanks = "plank", Slate = "boulder", Grass = "moss", Basalt = "boulder" })
	return Set.finish(kit, "Area_bridge")
end
