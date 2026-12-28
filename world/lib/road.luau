--!nocheck
-- THE FOREST ROAD, steps 1 and 2 of the ladder (world/Area_road = the handcart, world/Area_road2 = the bigger cart; Jamie, 28 Dec 18:59: "a few cart upgrades in the forest").
-- RUNG 1 OF THE JOURNEY: a cart road through a forest at dusk, nobody about, and our handcart on the verge. Owner: old PM chat (job 2 of talk/02_PLAN.md; front was to
-- build it and has been silent). Jamie, 28 Dec 15:32: "we should start our journey on a random street in a forest, then we upgrade location and cart slowly... until
-- that final huge wand shop." 16:47: "at dusk, still a bit light". The lessons of talk/04_DESIGN_FROM_STUDY.md: ONE hero thing with light on it (the cart under its
-- lantern), small things everywhere (ruts, twigs, stones, a milestone), nothing bright that is not a flame.
-- Not in the game's own run yet: the owner reaches it from the LEVELS tab (client/Tour, "The forest road"). Markers: Arrive1-4 (on the verge, facing the cart), Cart.
return function(Kit, NAME, STEP)
	local Land, Set, Still = require("./wild_land"), require("./wild_set"), require("./_still_land")
	local kit = Kit.new("Area_road", 41) -- the kit takes its dice from the name: one name for every step, so it is the same wood with a better cart
	kit.model.Name = NAME
	local V, CF, A = Kit.V, Kit.CF, Kit.A
	local O = Kit.offset(NAME)
	local ss, fbm, lerp = Land.ss, Land.fbm, Land.lerp
	local r, pick = kit.r, kit.pick
	local NC = { collide = false, shadow = false }
	-- the road comes over a rise in the west, bends past our pitch and drops away east
	local near, at, len = Land.path(Land.smooth({ { -128, 12 }, { -84, 3 }, { -44, -6 }, { -6, -2 }, { 30, 6 }, { 72, 1 }, { 128, -12 } }, 5))
	local PX, PZ = 2, 12 -- the pitch: a worn patch of verge north of the road
	local function pitch(x, z) return math.sqrt((x - PX) ^ 2 + ((z - PZ) * 1.3) ^ 2) end
	local function h(x, z)
		local d = near(x, z)
		local R = math.sqrt(x * x + z * z) + fbm(x, z, 50, 4) * 8
		local y = 4.4 * fbm(x, z, 46, 2) * lerp(0.15, 1, ss(6, 28, d)) + 1.5 * ss(4.5, 11, d) -- a rolling floor; the road is worn down between low banks
		y = lerp(y, 0.9, ss(24, 13, pitch(x, z))) -- the pitch is level
		return y + 32 * ss(104, 142, R) -- hills close the view
	end
	local land = Land.new(kit, O, {
		xs = Land.lines(-150, 150, 24, -104, 104, 12.5), zs = Land.lines(-150, 150, 24, -104, 104, 12.5), h = h,
		paint = function(x, y, z, up)
			local n = fbm(x, z, 22, 6)
			if up < 0.74 then return "Slate", Land.mix("#5f5a52", "#4d4a45", 0.5 + n) end
			if near(x, z) < 9 then return "Ground", Land.mix("#4d4031", "#5a4a38", 0.5 + n) end
			return "LeafyGrass", Land.mix("#4f5a3e", "#5f5c42", 0.5 + n) -- leaf litter more than grass
		end,
	})
	local B = land.at(PX, PZ, 0) * CF(0, 0.05, 0)
	local function P(x, y, z) return B * CF(x, y, z + 6.6) end -- the same numbers as world/Shop1 (its cart stands at z -6.6, customers on the -Z side)
	land.mark("Cart", PX, PZ, PX, PZ - 10)
	for i = 1, 4 do land.mark("Arrive" .. i, PX + ({ -2, 3, -6, 7 })[i], PZ - 9 - (i % 2), PX, PZ) end

	-- ───────── the road: trodden earth, two wheel ruts, stones kicked to the side ─────────
	local EARTH = { "#56473a", "#4f4234", "#5d4c3c", "#49392c" }
	Still.way(kit, land, at, len, { from = 0.02, to = 0.98, w = 8.5, colors = EARTH, stones = 0.5, every = 5.5, edge = {
		{ "grass_tuft", 0.9, 1.6, { leaf = "#6b7350" } }, { "grass_tuft", 0.8, 1.3, { leaf = "#7a7650" } }, { "fern", 0.6, 1.1, { leaf = "#566b4a" } }, { "rock_b", 0.3, 0.7 },
	} })
	local s = 0.02 * len
	while s < 0.98 * len do
		local x, z, _, tx, tz = at(s / len)
		for _, e in { -1.75, 1.75 } do
			local cf = land.lean(x - tz * e, z + tx * e, 0, 1, -0.12)
			kit:ball(Kit.look(cf.Position, cf.Position + V(tx, 0, tz)), V(r(0.7, 1), 0.36, r(3.6, 5)), "Mud", pick({ "#3a2e25", "#332820", "#40332a" }), NC)
		end
		if kit.R() < 0.22 then -- standing water in the ruts: dark and smooth, it catches the sky
			local e = pick({ -1.75, 1.75 })
			local cf = land.lean(x - tz * e, z + tx * e, 0, 1, 0.04)
			kit:ball(Kit.look(cf.Position, cf.Position + V(tx, 0, tz)), V(r(0.8, 1.3), 0.3, r(2.2, 3.8)), "Glass", "#1b1f24", { collide = false, shadow = false, refl = 0.3 })
		end
		s += 3.3 * r(0.85, 1.15)
	end

	-- ───────── the pitch: everything we own (the same handcart as world/Shop1, here with a forest behind it) ─────────
	-- the chopping block, and beside it the windfall we are working through: a whole fallen trunk
	kit:prop("cart_stump", P(-7, 0, -6.8)) kit:solid(P(-7, 1.1, -6.8), V(2, 2.2, 2))
	kit:prop("axe", P(-6.72, 2.12, -6.7) * A(0, 60, -28), nil, 0.6)
	for i = 0, 15 do kit:box(P(-7 + r(-2.4, 2.4), 0.06, -6.6 + r(-1.8, 2)) * A(0, r(0, 180), 0), V(r(0.3, 0.6), 0.05, 0.12), "Wood", "#dcc08c", NC) end
	kit:prop("log", P(-14.5, 0.1, -9.4) * A(0, 62, 0), { colors = { moss = "#55704a" } }, 0.6) kit:solid(P(-14.5, 0.7, -9.4) * A(0, 62, 0), V(5, 1.4, 1.5))
	for i = 0, 4 do kit:cyl(P(-9.6 + r(-0.5, 0.5), 0.3 + i * 0.05, -4.4 + i * 0.55) * A(0, 90 + r(-8, 8), 0), r(0.5, 0.7), r(1.5, 1.9), "Wood", pick({ "#8a6a48", "#7a5c40", "#9a7852" }), NC) end -- split billets, stacked
	-- the fire we cook and keep warm by: a bucket of coals (as at world/Shop1)
	local F = P(-9.6, 0, -1.2)
	kit:cyl(F * CF(0, 1.1, 0) * A(0, 0, 90), 1.7, 1.4, "CorrodedMetal", "#3f3733") kit:cyl(F * CF(0, 1.8, 0) * A(0, 0, 90), 1.42, 0.1, "Basalt", "#141110", NC)
	for i = 0, 2 do kit:post(F * CF(0, 0.3, 0) * A(0, i * 120, 0) * CF(0.6, 0, 0) * A(0, 0, 12), 0.14, 0.9, "Metal", "#3a3a3c", NC) end
	for i = 1, 22 do
		local a, d, q = r(0, 360), math.sqrt(kit.R()) * 0.58, r(0.2, 0.36)
		kit:ball(F * CF(math.cos(math.rad(a)) * d, 1.88 + r(0, 0.1), math.sin(math.rad(a)) * d) * A(r(0, 90), r(0, 90), 0), V(q, q * r(0.6, 0.9), q * r(0.8, 1.1)), "Basalt", pick({ "#17120f", "#1e1714", "#2a211c", "#120e0c" }), NC)
	end
	for i = 1, 9 do
		local a, d, q = r(0, 360), math.sqrt(kit.R()) * 0.5, r(0.12, 0.2)
		kit:ball(F * CF(math.cos(math.rad(a)) * d, 1.86 + r(0, 0.05), math.sin(math.rad(a)) * d), V(q, q * 0.7, q), "Neon", pick({ "#ff6a14", "#ff8a24", "#e8480c", "#ffb04a" }), { collide = false, shadow = false, name = "ember" })
	end
	kit:ball(F * CF(0, 1.9, 0), V(0.3, 0.18, 0.26), "Neon", "#ff7a1c", { collide = false, shadow = false, name = "flame" })
	kit:light(F * CF(0, 2.7, 0), { color = "#ff8a3a", brightness = 1.2, range = 15 })
	kit:prop("lantern_hand", P(-5.8, 0, -2.2)) kit:light(P(-5.8, 1.4, -2.5), { brightness = 0.7, range = 12 })
	kit:prop("crate", P(-10.6, 0, -9) * A(0, -10, 0)) kit:prop("rope_coil", P(-8.4, 0, -9.6)) kit:prop("sack", P(6.2, 0, -3.4) * A(0, 50, 0), nil, 0.9) kit:prop("broom", P(7.6, 0, -4.4) * A(12, 0, 0))
	-- where we sleep: a lean-to of patched canvas on a ridge pole, a bedroll under it (Jamie: we live on this road until we can afford better)
	local function pt(x, y, z) return P(x, y, z).Position end
	for _, x in { 8.7, 12.5 } do
		Set.beam(kit, pt(x - 0.25, 0, -1.9), pt(x, 2.62, -1.6), 0.16, 0.16, "Wood", "#4d3c2b", NC) Set.beam(kit, pt(x + 0.25, 0, -1.3), pt(x, 2.62, -1.6), 0.16, 0.16, "Wood", "#463627", NC)
	end
	Set.beam(kit, pt(8.3, 2.6, -1.6), pt(12.9, 2.6, -1.6), 0.14, 0.14, "Wood", "#54412e", NC)
	kit:box(P(10.6, 1.36, -0.36) * A(45, 0, 0), V(4.1, 0.05, 3.5), "Fabric", "#7d6f55", { collide = false }) -- the sheet, ridge to ground at the back
	kit:box(P(9.9, 1.9, -0.92) * A(45, 0, 4), V(1.1, 0.06, 0.9), "Fabric", "#6a5a48", NC) kit:box(P(11.6, 0.9, 0.12) * A(45, 0, -6), V(0.8, 0.06, 1.2), "Fabric", "#8a6a4a", NC) -- patches
	kit:box(P(10.6, 1.9, -2.2) * A(-58, 0, 0), V(4.1, 0.05, 1.5), "Fabric", "#75684f", { collide = false }) -- a short front flap
	kit:cyl(P(10.4, 0.34, -0.9) * A(0, 8, 0), 0.62, 2.7, "Fabric", "#5f4638", NC) kit:cyl(P(10.4, 0.34, -0.9) * A(0, 8, 0) * CF(-1.2, 0, 0), 0.66, 0.34, "Fabric", "#8a7458", NC) -- bedroll and its pillow end
	kit:box(P(10.5, 0.06, -0.8), V(3.4, 0.08, 2.2), "Fabric", "#4a4034", NC) -- groundsheet
	kit:prop("mug", P(9.1, 0.02, -2.6), nil, 0.8) kit:prop("candle", P(12, 0.02, -2.5))
	-- the kettle: a tripod of green poles over the coals, a blackened pot on a chain
	local apex = (F * CF(0, 3.9, 0)).Position
	for i = 0, 2 do Set.beam(kit, (F * A(0, i * 120 + 40, 0) * CF(1.5, 0, 0)).Position, apex + V(r(-0.06, 0.06), 0.25, r(-0.06, 0.06)), 0.13, 0.13, "Wood", pick({ "#4a3c2a", "#55442f" }), NC) end
	kit:post(F * CF(0, 3.35, 0), 0.05, 1.0, "Metal", "#2e2c2a", NC)
	kit:ball(F * CF(0, 2.62, 0), V(0.86, 0.72, 0.86), "CorrodedMetal", "#262220", NC) kit:cyl(F * CF(0, 2.98, 0) * A(0, 0, 90), 0.6, 0.08, "CorrodedMetal", "#2e2926", NC)
	-- washing between the lean-to and a pole: two shirts and a cloth, never quite dry
	local w0, w1 = pt(12.9, 2.75, -1.6), pt(16.2, 2.9, -4.4)
	Set.beam(kit, pt(16.2, 0, -4.4), w1, 0.15, 0.15, "Wood", "#4d3c2b", NC)
	Set.rope(kit, w0, w1, { d = 0.05, sag = 0.28, n = 5 })
	for i, t in { 0.25, 0.5, 0.74 } do
		local at0 = w0:Lerp(w1, t) - V(0, 0.28 * 4 * t * (1 - t), 0)
		kit:box(Kit.look(at0 - V(0, 0.5, 0), at0 - V(0, 0.5, 0) + (w1 - w0).Unit:Cross(V(0, 1, 0))) * A(0, 0, r(-4, 4)), V(r(0.7, 1), r(0.8, 1.1), 0.04), "Fabric", ({ "#b8ac94", "#8a5a48", "#9aa08a" })[i], NC)
	end
	-- where we are: a milestone at the roadside, and the finger post the cart is pitched by
	local mx, mz, _, mtx, mtz = at(0.585)
	local M = land.at(mx - mtz * 6.2, mz + mtx * 6.2, math.deg(math.atan2(mtx, mtz)) + 90, -0.25) * A(-4, 0, 3)
	kit:box(M * CF(0, 1.05, 0), V(1.5, 2.6, 0.6), "Slate", "#6b6a64") kit:ball(M * CF(0, 2.3, 0), V(1.5, 0.9, 0.6), "Slate", "#6b6a64", NC)
	kit:text(M * CF(0, 1.5, -0.31), V(1.2, 1.1, 0.04), "CROOKWICK\nIX", { back = "#6b6a64", color = "#2b2a27", mat = "Slate", font = "Fondamento" })
	kit:prop("signpost", land.at(PX + 10.5, PZ - 7.5, 200))

	-- ───────── the forest. Two great oaks hold the cart between them; the rest is a mixed wood getting darker with distance ─────────
	local put = { { PX, PZ, 16 } }
	local function tree(name, x, z, k, lean)
		local cf = land.lean(x, z, r(0, 360), 0.12, -0.5 * k) * A(r(-lean, lean), 0, r(-lean, lean))
		Set.prop(kit, name, cf, V(k * r(0.9, 1.08), k * r(0.95, 1.2), k * r(0.9, 1.08)))
		Set.trunk(kit, land.at(x, z), 2.2 * k, 16)
		table.insert(put, { x, z, 9 })
	end
	tree("tree_oak_great", PX - 17, PZ + 19, 0.72, 1) tree("tree_oak_great", PX + 22, PZ + 24, 0.62, 1.5)
	local function crowd(name, n, k0, k1, gap, lean, ok)
		local got, tries = 0, 0
		while got < n and tries < n * 50 do
			tries += 1
			local x, z = r(-108, 108), r(-104, 104)
			local good = ok(x, z, near(x, z))
			if good then for _, q in put do if (q[1] - x) ^ 2 + (q[2] - z) ^ 2 < math.max(gap, q[3]) ^ 2 then good = false break end end end
			if good then
				got += 1
				tree(name, x, z, r(k0, k1), lean)
				put[#put][3] = gap
			end
		end
	end
	crowd("tree_birch", 16, 0.9, 1.3, 10, 3, function(x, z, d) return d > 7.5 and d < 24 and pitch(x, z) > 20 end) -- pale trunks catch the last light at the roadside
	crowd("tree_oak", 30, 0.9, 1.45, 15, 2, function(x, z, d) return d > 12 and pitch(x, z) > 24 end)
	crowd("tree_dead", 3, 0.9, 1.2, 30, 5, function(x, z, d) return d > 10 and d < 40 and pitch(x, z) > 30 end)
	Still.pines(kit, land, { n = 46, x0 = -108, x1 = 108, z0 = -106, z1 = 106, s0 = 0.7, s1 = 1.15, gap = 12, placed = put, ok = function(x, z) return (near(x, z)) > 26 and pitch(x, z) > 30 end })
	for i = 1, 40 do
		local a = i / 40 * 2 * math.pi + r(-0.05, 0.05)
		Still.pine(kit, land, math.cos(a) * r(117, 136), math.sin(a) * r(117, 136), r(1.05, 1.5))
	end
	-- undergrowth, windfalls and stones: thick in the wood, thin where feet and wheels go
	local keep = { { PX, PZ, 15 } }
	Set.scatter(kit, land, { n = 190, x0 = -106, x1 = 106, z0 = -104, z1 = 104, gap = 5.5, keep = keep, region = function(x, z) return (near(x, z)) > 6.5 end, list = {
		{ "fern", 0.8, 1.6, lean = 0.7, colors = { leaf = "#566b4a" } }, { "fern", 0.8, 1.4, lean = 0.7, colors = { leaf = "#6f7248" } }, { "bush_a", 0.7, 1.3, colors = { leaf = "#44543c" } }, { "bush_b", 0.7, 1.2, colors = { leaf = "#525a3c" } },
		{ "grass_tuft", 1, 1.9, lean = 0.8, colors = { leaf = "#6b7350" } }, { "grass_tuft", 0.9, 1.6, lean = 0.8, colors = { leaf = "#7c7550" } }, { "rock_b", 0.6, 1.8, lean = 0.8, sink = 0.3 },
	} })
	Set.scatter(kit, land, { n = 18, x0 = -100, x1 = 100, z0 = -100, z1 = 100, gap = 22, keep = keep, region = function(x, z) return (near(x, z)) > 9 end, list = {
		{ "log", 0.8, 1.1, lean = 1, colors = { moss = "#55704a" } }, { "roots", 0.9, 1.4, lean = 0.9 }, { "stump", 0.7, 1.1, lean = 0.6 }, { "boulder", 0.5, 0.9, lean = 0.5, sink = 0.6, colors = { moss = "#55704a" } },
	} })
	-- small things on and beside the road: twigs, fallen leaves, loose stones
	for i = 1, 150 do
		local t = r(0.03, 0.97)
		local x, z, _, tx, tz = at(t)
		local e = r(-7.5, 7.5)
		local cf = land.lean(x - tz * e, z + tx * e, r(0, 360), 1, 0.02)
		if i % 3 == 0 then kit:cyl(cf * CF(0, 0.05, 0), r(0.05, 0.09), r(0.7, 1.8), "Wood", pick({ "#5a4632", "#6a5238", "#4a3a2a" }), NC)
		else kit:ball(cf * CF(0, 0.03, 0), V(r(0.25, 0.5), 0.035, r(0.16, 0.3)), "LeafyGrass", pick({ "#8a6a34", "#9a5a2c", "#7a6a3a", "#a87a38", "#6a5a34" }), NC) end
	end
	-- ───────── THE GROUND, close to (Jamie, 28 Dec 18:46: "that ground is still nowhere near enough detail"). Where the player stands and looks, the forest floor is
	-- built up in layers the way a real one is: moss on the banks, roots breaking the surface, trodden earth and ash at the pitch, then stones, twigs and a litter of leaves
	local function here(spread) -- a spot near the pitch or on the stretch of road in front of it
		for _ = 1, 30 do
			local x, z
			if kit.R() < 0.6 then
				local a, d = r(0, 360), math.sqrt(kit.R()) * spread
				x, z = PX + math.cos(math.rad(a)) * d, PZ - 4 + math.sin(math.rad(a)) * d * 0.8
			else
				local rx, rz, _, tx, tz = at(r(0.36, 0.68))
				local e = r(-11, 11)
				x, z = rx - tz * e, rz + tx * e
			end
			if math.abs(x - PX) > 2.9 or math.abs(z - PZ) > 1.6 then return x, z end -- not under the cart
		end
		return PX + 6, PZ - 6
	end
	for _, oak in { { PX - 17, PZ + 19, 0.72 }, { PX + 22, PZ + 24, 0.62 } } do -- roots running out from the two great oaks, half in the ground
		for i = 1, 14 do
			local a = math.rad(i / 14 * 360 + r(-10, 10))
			local d0, d1 = 3.5 * oak[3] + r(0, 1), (7 + r(0, 6)) * oak[3] + 2
			local x0, z0, x1, z1 = oak[1] + math.cos(a) * d0, oak[2] + math.sin(a) * d0, oak[1] + math.cos(a + r(-0.25, 0.25)) * d1, oak[2] + math.sin(a + r(-0.25, 0.25)) * d1
			local p0, p1 = land.at(x0, z0, 0, 0.05).Position, land.at(x1, z1, 0, -0.22).Position
			kit:cyl(Kit.look((p0 + p1) / 2, p1) * A(0, 90, 0), r(0.28, 0.55), (p1 - p0).Magnitude, "Wood", pick({ "#3d3026", "#463729", "#352a21" }), NC)
		end
	end
	for _, e in { -2.6, 2.6 } do -- the cart's own wheel tracks, in from the road
		for i = 0, 5 do
			local cf = land.lean(PX + e + r(-0.15, 0.15), PZ - 2.5 - i * 2.6, 0, 1, -0.13) -- sunk: a track is a hollow, not a sausage
			kit:ball(Kit.look(cf.Position, cf.Position + V(0, 0, 1)), V(r(0.5, 0.7), 0.3, r(2.6, 3.4)), "Mud", pick({ "#33281f", "#3a2e25" }), NC)
		end
	end
	-- (Jamie, 28 Dec 18:59: "you're still doing Roblox like things, such as circles of texture on the floor". The moss cushions, trodden patches and ash discs are gone:
	-- nothing on this ground is a blob any more. Real moss, mud and puddles are meshes with photographed surfaces: the ground helper's job, talk/05_HELPER_BRIEF.md)
	for i = 1, 150 do -- stones: mostly small, a few to stub a toe on, all part buried
		local x, z = here(26)
		local q = if i % 11 == 0 then r(0.6, 1.1) else r(0.12, 0.42)
		kit:ball(land.lean(x, z, r(0, 360), 0.6, -q * 0.3) * A(r(0, 60), 0, r(0, 60)), V(q, q * r(0.5, 0.8), q * r(0.7, 1.2)), "Slate", pick({ "#6a6862", "#58554f", "#77736a", "#4d4a45", "#6b5f52" }), NC)
	end
	for i = 1, 110 do -- twigs and fallen sticks, some forked
		local x, z = here(26)
		local cf = land.lean(x, z, r(0, 360), 1, 0.05) * A(0, 0, r(-6, 6))
		local l = r(0.6, 2.4)
		kit:cyl(cf, r(0.04, 0.1), l, "Wood", pick({ "#5a4632", "#6a5238", "#4a3a2a", "#75604a" }), NC)
		if i % 4 == 0 then kit:cyl(cf * CF(l * 0.2, 0, 0) * A(0, r(25, 50), 0) * CF(l * 0.22, 0, 0), 0.04, l * 0.45, "Wood", "#5a4632", NC) end
	end
	for i = 1, 460 do -- and over everything, leaves: this year's bright, last year's brown, wet ones nearly black. Curled, never flat
		local x, z = here(28)
		local q = r(0.22, 0.48)
		kit:ball(land.lean(x, z, r(0, 360), 1, 0.03) * A(r(-22, 22), 0, r(-22, 22)), V(q, 0.035, q * r(0.5, 0.7)), "LeafyGrass", pick({ "#8a6a34", "#9a5a2c", "#7a6a3a", "#a87a38", "#6a5a34", "#5a4a30", "#3d3428", "#b08a3c", "#7c4a26" }), NC)
	end
	-- THE CART, last of all: whatever it uses of the dice, the wood and the ground before it are the same at every step
	if STEP == 1 then
		local T = B
		kit:prop("cart_tiny", T) kit:prop("cart_awning", T) kit:prop("cart_cloth", T)
		kit:prop("cart_wheel_a", T * CF(2.62, 1.2, 0) * A(20, 0, 0)) kit:prop("cart_wheel_b", T * CF(-2.62, 1.2, 0) * A(-35, 180, 0))
		for _, e in { -1, 1 } do kit:wedge(T * CF(e * 2.62, 0.14, -0.75), V(0.34, 0.28, 0.5), "Wood", "#7a5a3c", NC) end
		kit:solid(T * CF(0, 1.3, 0), V(5.3, 2.6, 2.3)) kit:solid(T * CF(0, 1, 2), V(3.2, 2, 2))
		kit:text(T * CF(-0.15, 7.45, -1.15) * A(0, 0, 2.4), V(3, 0.78, 0.09), "WANDS", { back = "#5b4029", color = "#f0dfb4", mat = "Wood", font = "Fondamento" })
		kit:text(T * CF(0.75, 6.98, -1.36) * A(0, 0, -4), V(1.7, 0.34, 0.06), "mostly sticks", { back = "#9c7850", color = "#3a2618", mat = "Wood", font = "Kalam" })
		kit:prop("candle_cluster", T * CF(1.95, 2.62, 0.5), nil, 0.62) kit:light(T * CF(1.95, 3.7, 0.3), { color = "#ffa24d", brightness = 1.7, range = 8, shadow = true })
		kit:prop("lantern_hang", T * CF(-1.75, 6.95, -1.2), nil, 0.5) kit:light(T * CF(-1.75, 5.6, -1.3), { color = "#ffb46b", brightness = 2.6, range = 16, shadow = true }) -- the key light of the whole place
		kit:prop("coin_pile", T * CF(-1.95, 2.62, 0.75), nil, 0.34) kit:prop("mug", T * CF(1.35, 2.62, 0.85), nil, 0.85) kit:prop("wandbox_open", T * CF(-0.6, 2.68, 0.45) * A(0, 78, 0), nil, 0.8)
		kit:prop("stool", P(-0.2, 0, -2.2) * A(0, 40, 0)) kit:solid(P(-0.2, 1, -2.2), V(1.8, 2, 1.8))
		kit:prop("crate", P(4, 0, -7.1) * A(0, 14, 0), nil, 0.72) kit:prop("bucket", P(4, 1.45, -7.1), nil, 0.8)
		kit:prop("barrel_wands", P(-3.9, 0, -7) * A(0, 60, 0), nil, 0.8) kit:prop("sack", P(-4.7, 0, -3), nil, 1) kit:prop("basket", P(3.4, 0, -2.6))
		for i = 0, 6 do kit:cyl(P(3.4 + r(-0.3, 0.3), 1, -2.6 + r(-0.2, 0.2)) * A(r(-20, 20), r(0, 180), 70 + r(-12, 12)), 0.09, r(1.6, 2.4), "Wood", pick({ "#7a5c40", "#5c4632" }), NC) end
	else
		-- step 2: the painted market cart (art by inside, set out as in world/Shop2), here with the forest behind it
		local T = B * CF(1.4, 0, -0.8)
		kit:prop("cart_big", T) kit:prop("cart_canopy", T) kit:solid(T * CF(0, 1.8, 0), V(10.3, 3.6, 3.1))
		for _, e in { -1, 1 } do kit:prop(e > 0 and "cart_wheel_a" or "cart_wheel_b", T * CF(e * 5.2, 1.5, 0) * A(e * 24, e > 0 and 0 or 180, 0), nil, 1.25) end
		for _, e in { -1, 1 } do for _, z in { -1.3, 1.3 } do kit:solid(T * CF(e * 4.75, 6, z), V(0.3, 5, 0.3)) end end
		kit:prop("till", T * CF(-3.2, 3.62, 0.75) * A(0, 170, 0), nil, 0.8) kit:prop("scales", T * CF(-1.9, 3.62, 0.9) * A(0, 10, 0), nil, 0.8)
		kit:prop("wand_cushion", T * CF(0, 3.62, -0.55)) kit:prop("wandbox_open", T * CF(1.4, 3.62, 0.7) * A(0, 60, 0), nil, 0.85)
		kit:prop("ledger", T * CF(-4.1, 3.62, -0.6) * A(0, 195, 0), nil, 0.7) kit:prop("quill_ink", T * CF(0.6, 3.62, 1), nil, 0.9) kit:prop("coin_pile", T * CF(-2.4, 3.62, -0.9), nil, 0.5)
		kit:prop("shop_boxrow_b", T * CF(3.3, 3.62, 1.1), nil, 0.7) kit:prop("candle_cluster", T * CF(4.3, 3.62, -0.8), nil, 0.9) kit:light(T * CF(4.3, 4.9, -0.9), { color = "#ffa24d", brightness = 1.5, range = 8 })
		kit:prop("cart_cloth", T * CF(-3.1, 1, -0.33), nil, 1)
		kit:box(T * CF(0, 7.6, 1.45), V(9.2, 0.2, 1.4), "Wood", "#8a6a45", { collide = false })
		for i, k in { "a", "b" } do kit:prop("shop_boxrow_" .. k, T * CF(-2.2 + (i - 1) * 4.3, 7.7, 1.45), nil, 1) end
		for _, x in { -3.6, 3.6 } do
			kit:prop("lantern_hang", T * CF(x, 8.5, -1.6), nil, 0.62)
			kit:light(T * CF(x, 6.9, -1.4), { color = "#ffb46b", brightness = if x < 0 then 2.4 else 1.4, range = 17, shadow = x < 0 })
		end
		kit:prop("counter_bell", T * CF(4.6, 3.62, 0.1), nil, 1.1)
		kit:text(T * CF(-0.4, 9.42, -2.3) * A(0, 0, -1.6), V(4.6, 0.8, 0.12), "The Crooked Wand", { back = "#5b4029", color = "#f0dfb4", mat = "Wood", font = "Fondamento" })
		kit:text(T * CF(1.7, 8.02, -1.56) * A(0, 0, 3), V(2, 0.36, 0.06), "now mostly wands", { back = "#9c7850", color = "#3a2618", mat = "Wood", font = "Kalam" })
		kit:prop("stool", P(1.2, 0, -3.4) * A(0, 40, 0)) kit:solid(P(1.2, 1, -3.4), V(1.8, 2, 1.8))
		kit:prop("crate", P(7.4, 0, -9.2) * A(0, 14, 0), nil, 0.72) kit:prop("bucket", P(7.4, 1.45, -9.2), nil, 0.8)
		kit:prop("barrel_wands", P(-5.4, 0, -9.4) * A(0, 60, 0), nil, 0.8) kit:prop("sack", P(-4.7, 0, -3), nil, 1) kit:prop("basket", P(4.6, 0, -3.2))
	end
	Set.ringWall(kit, O, 0, 0, 112, 112, -10, 60, 20)
	Set.walk(kit, land, at, 0.1, 0.9, "forest road")
	return Set.finish(kit, NAME)
end
