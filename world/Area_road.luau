--!nocheck
-- RUNG 1 OF THE JOURNEY: a cart road through a forest at dusk, nobody about, and our handcart on the verge. Owner: old PM chat (job 2 of talk/02_PLAN.md; front was to
-- build it and has been silent). Jamie, 28 Dec 15:32: "we should start our journey on a random street in a forest, then we upgrade location and cart slowly... until
-- that final huge wand shop." 16:47: "at dusk, still a bit light". The lessons of talk/04_DESIGN_FROM_STUDY.md: ONE hero thing with light on it (the cart under its
-- lantern), small things everywhere (ruts, twigs, stones, a milestone), nothing bright that is not a flame.
-- Not in the game's own run yet: the owner reaches it from the LEVELS tab (client/Tour, "The forest road"). Markers: Arrive1-4 (on the verge, facing the cart), Cart.
return function(Kit)
	local Land, Set, Still = require("./lib/wild_land"), require("./lib/wild_set"), require("./lib/_still_land")
	local Ground = require("./lib/ground") -- what is underfoot (owner: ground chat)
	local kit = Kit.new("Area_road", 41)
	local V, CF, A = Kit.V, Kit.CF, Kit.A
	local O = Kit.offset("Area_road")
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
	require("./lib/ground").real(kit, O, function(x, z) return math.min(pitch(x, z), math.max(0, (near(x, z)) + math.max(0, math.abs(x) - 45))) end, { hill = "moss" }) -- photographed ground, real plants, rocks and trees
	local land = Land.new(kit, O, {
		xs = Land.lines(-150, 150, 24, -104, 104, 12.5), zs = Land.lines(-150, 150, 24, -104, 104, 12.5), h = h,
		paint = function(x, y, z, up)
			local n = fbm(x, z, 22, 6)
			if up < 0.74 then return "Slate", Land.mix("#5f5a52", "#4d4a45", 0.5 + n) end
			return "LeafyGrass", Land.mix("#cfcfc8", "#ffffff", 0.5 + n), { skin = "moss" } -- one skin everywhere, or the facets show their straight edges; world/lib/ground lays the road and the leaves over it
		end,
	})
	local B = land.at(PX, PZ, 0) * CF(0, 0.05, 0)
	local function P(x, y, z) return B * CF(x, y, z + 6.6) end -- the same numbers as world/Shop1 (its cart stands at z -6.6, customers on the -Z side)
	land.mark("Cart", PX, PZ, PX, PZ - 10)
	for i = 1, 4 do land.mark("Arrive" .. i, PX + ({ -2, 3, -6, 7 })[i], PZ - 9 - (i % 2), PX, PZ) end

	-- ───────── the road: trodden earth, two wheel ruts, stones kicked to the side ─────────
	Ground.road(kit, land, at, len, { from = 0.36, to = 0.7 })
	Ground.road(kit, land, at, len, { from = 0.06, to = 0.34, step = 10.6, far = true })
	Ground.road(kit, land, at, len, { from = 0.73, to = 0.95, step = 10.6, far = true })
	Ground.cover(kit, land, { x0 = -40, x1 = 46, z0 = -30, z1 = 44, max = 36, gap = 6.5, focus = { { PX, PZ - 3, 21 }, { PX, PZ - 12, 17 } }, kind = function(x, z)
		if (near(x, z)) < 6.2 then return nil end
		if ((x - PX) / 9.5) ^ 2 + ((z - PZ + 1) / 6.5) ^ 2 < 1 then return "mud" end
		return if fbm(x, z, 22, 6) > 0.12 then "leaf" else "moss"
	end })

	-- ───────── the pitch: everything we own (the same handcart as world/Shop1, here with a forest behind it) ─────────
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
	-- where we are: a milestone at the roadside, and the finger post the cart is pitched by
	local mx, mz, _, mtx, mtz = at(0.585)
	local M = land.at(mx - mtz * 6.2, mz + mtx * 6.2, math.deg(math.atan2(mtx, mtz)) + 90, -0.25) * A(-4, 0, 3)
	kit:box(M * CF(0, 1.05, 0), V(1.5, 2.6, 0.6), "Slate", "#6b6a64") kit:ball(M * CF(0, 2.3, 0), V(1.5, 0.9, 0.6), "Slate", "#6b6a64", NC)
	kit:text(M * CF(0, 1.5, -0.31), V(1.2, 1.1, 0.04), "CROOKWICK\nIX", { back = "#6b6a64", color = "#2b2a27", mat = "Slate", font = "Fondamento" })
	kit:prop("signpost", land.at(PX + 10.5, PZ - 7.5, 200))

	-- ───────── the forest. Two great oaks hold the cart between them; the rest is a mixed wood getting darker with distance ─────────
	local put = { { PX, PZ, 16 } }
	local function off(x, z) return math.min(pitch(x, z), math.max(0, (near(x, z)) + math.max(0, math.abs(x) - 45))) end -- how far from where anybody stands
	local function tree(kind, x, z, k, lean)
		Ground.tree(kit, land, kind, x, z, k, off(x, z) + (if pitch(x, z) > 60 then 30 else 0), { lean = lean })
		table.insert(put, { x, z, 9 })
	end
	tree("ancient", PX - 17, PZ + 19, 0.95, 1) tree("ancient", PX + 22, PZ + 24, 0.8, 1.5)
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
	crowd("birch", 16, 0.9, 1.3, 10, 3, function(x, z, d) return d > 7.5 and d < 24 and pitch(x, z) > 20 end) -- pale trunks catch the last light at the roadside
	crowd("oak", 30, 0.9, 1.45, 15, 2, function(x, z, d) return d > 12 and pitch(x, z) > 24 end)
	crowd("bare", 3, 0.8, 1.1, 30, 5, function(x, z, d) return d > 10 and d < 40 and pitch(x, z) > 30 end)
	crowd("pine", 46, 0.75, 1.15, 11, 1.5, function(x, z, d) return d > 26 and pitch(x, z) > 30 end)
	for i = 1, 46 do -- the ridge
		local a = i / 46 * 2 * math.pi + r(-0.05, 0.05)
		Ground.tree(kit, land, if i % 5 == 0 then "oak" else "pine", math.cos(a) * r(114, 136), math.sin(a) * r(114, 136), r(1, 1.45), 999, { solid = false })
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
	require("./lib/ground").understory(kit, land, { n = 150, x0 = -95, x1 = 95, z0 = -95, z1 = 105, gap = 6, region = function(x, z) return (near(x, z)) > 6.5 and pitch(x, z) > 11 and (pitch(x, z) < 62 or (near(x, z)) < 26) end })
	Set.ringWall(kit, O, 0, 0, 112, 112, -10, 60, 20)
	Set.walk(kit, land, at, 0.1, 0.9, "forest road")
	return Set.finish(kit, "Area_road")
end
