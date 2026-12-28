--!nocheck
-- THE FOREST ROAD, steps 1 to 3 of the ladder (world/Area_road = the handcart, world/Area_road2 = the bigger cart, world/Area_road3 = the wagon; Jamie, 28 Dec 18:59: "a few cart upgrades in the forest").
-- RUNG 1 OF THE JOURNEY: a cart road through a forest at dusk, nobody about, and our handcart on the verge. Owner: old PM chat (job 2 of talk/02_PLAN.md; front was to
-- build it and has been silent). Jamie, 28 Dec 15:32: "we should start our journey on a random street in a forest, then we upgrade location and cart slowly... until
-- that final huge wand shop." 16:47: "at dusk, still a bit light". The lessons of talk/04_DESIGN_FROM_STUDY.md: ONE hero thing with light on it (the cart under its
-- lantern), small things everywhere (ruts, twigs, stones, a milestone), nothing bright that is not a flame.
-- Not in the game's own run yet: the owner reaches it from the LEVELS tab (client/Tour, "The forest road"). Markers: Arrive1-4 (on the verge, facing the cart), Cart.
return function(Kit, NAME, STEP)
	local Land, Set, Still = require("./wild_land"), require("./wild_set"), require("./_still_land")
	local Ground = require("./ground") -- what is underfoot (owner: ground chat)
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
	Ground.real(kit, O, function(x, z) return math.min(pitch(x, z), math.max(0, (near(x, z)) + math.max(0, math.abs(x) - 45))) end, { hill = "moss" }) -- photographed ground, real plants, rocks and trees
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

	-- ───────── the pitch: everything we own (the same handcart as world/Shop1, here with a forest behind it) ─────────
	-- the chopping block, and beside it the windfall we are working through: a whole fallen trunk
	-- (every thing here is a scan of a real thing or dressed in a photograph: art/models/real_props.mjs, talk/07_THE_BAR.md)
	local function pole(a, b) local l = (b - a).Magnitude return kit:prop("real_pole", Kit.look((a + b) / 2, b) * A(-90, 0, 0) * CF(0, -l / 2, 0), nil, l / 5) end
	kit:prop("cart_stump", P(-7, -0.2, -6.8)) kit:solid(P(-7, 1, -6.8), V(2, 2, 2)) -- sunk a little: between its roots the bark arches up, and that must not show
	kit:prop("real_axe", P(-6.9, 2.18, -6.75) * A(0, 60, 0) * A(128, 0, 0) * CF(0, -2.85, -0.42)) -- its edge in the block, the helve in the air
	for i = 0, 6 do -- split firewood, stacked two deep against the block; two that fell off
		local row, n = i < 4 and 0 or 1, i < 4 and i or i - 4
		kit:prop("real_billet", P(-9.9 + r(-0.12, 0.12), row * 0.57, -5.5 + n * 0.72 + row * 0.36) * A(r(-4, 4) + row * 180 * 0, r(-7, 7), r(-3, 3)), nil, r(0.92, 1.05))
	end
	kit:prop("real_billet", P(-7.9, 0, -4.9) * A(0, 63, 0)) kit:prop("real_billet", P(-5.6, 0.02, -5.4) * A(100, 20, 0), nil, 0.9)
	-- the fire we cook and keep warm by: a ring of stones, charcoal and live coals in it
	local F = P(-9.6, 0, -1.2)
	kit:prop("real_firepit", F * CF(0, -0.12, 0) * A(0, 25, 0), nil, 0.8) kit:prop("real_embers", F * CF(0, 0.12, 0), nil, 1.15)
	kit:light(F * CF(0, 1.5, 0), { color = "#ff8a3a", brightness = 1.4, range = 16 })
	kit:prop("real_lantern", P(-5.8, 0, -2.2) * A(0, 30, 0)) kit:light(P(-5.8, 1.4, -2.5), { brightness = 0.7, range = 12 })
	kit:prop("real_crate", P(-11, 0, -9.3) * A(0, -10, 0)) kit:prop("real_rope", P(-8.3, 0, -9.4) * A(0, 200, 0), nil, 1.15) kit:prop("real_sack", P(6.2, 0, -3.4) * A(0, 50, 0), nil, 0.9) kit:prop("real_sack", P(7.5, 0.5, -3.9) * A(82, 20, 0), nil, 0.8)
	-- where we sleep: a lean-to of patched canvas on a ridge pole, a bedroll under it (Jamie: we live on this road until we can afford better)
	local function pt(x, y, z) return P(x, y, z).Position end
	for _, x in { 8.6, 12.6 } do pole(pt(x - 0.3, 0, -2.0), pt(x + 0.05, 2.78, -1.55)) pole(pt(x + 0.3, 0, -1.2), pt(x - 0.05, 2.78, -1.65)) end
	pole(pt(8.1, 2.62, -1.62), pt(13.1, 2.6, -1.58))
	kit:prop("real_leanto", P(10.6, 0, -1.6)) kit:prop("real_bedroll", P(10.5, 0, -0.5) * A(0, 6, 0))
	kit:prop("mug", P(9.1, 0.02, -2.6), nil, 0.8) kit:prop("candle", P(12, 0.02, -2.5))
	-- the kettle: a tripod of green poles over the coals, a blackened pot on a chain
	local apex = (F * CF(0, 4.7, 0)).Position
	for i = 0, 2 do pole((F * A(0, i * 120 + 40, 0) * CF(2.5, 0, 0)).Position, apex + V(r(-0.06, 0.06), 0.3, r(-0.06, 0.06))) end
	Set.rope(kit, apex, (F * CF(0, 2.25, 0)).Position, { d = 0.04, sag = 0, n = 1 })
	kit:prop("real_pot", F * CF(0, 1.2, 0) * A(0, 70, 0), nil, 1)
	-- washing between the lean-to and a pole: two shirts and a cloth, never quite dry
	local w0, w1 = pt(12.9, 2.75, -1.6), pt(16.2, 2.9, -4.4)
	pole(pt(16.2, 0, -4.4), w1 + V(0, 0.4, 0))
	Set.rope(kit, w0, w1, { d = 0.05, sag = 0.28, n = 5 })
	for i, t in { 0.25, 0.5, 0.74 } do
		local at0 = w0:Lerp(w1, t) - V(0, 0.28 * 4 * t * (1 - t), 0)
		kit:prop("real_cloth", Kit.look(at0, at0 + (w1 - w0).Unit:Cross(V(0, 1, 0))) * A(0, 0, r(-3, 3)), { colors = { cloth = ({ "#d6cab0", "#a8705c", "#b9c0a8" })[i] } }, r(0.85, 1.1))
	end
	-- where we are: a milestone at the roadside, and the finger post the cart is pitched by
	local mx, mz, _, mtx, mtz = at(0.585)
	local M = land.at(mx - mtz * 6.2, mz + mtx * 6.2, math.deg(math.atan2(mtx, mtz)) + 90, -0.25) * A(-4, 0, 3)
	kit:prop("real_milestone", M) kit:solid(M * CF(0, 1.2, 0), V(1.5, 2.4, 0.6))
	kit:text(M * CF(0, 1.45, -0.36), V(1.15, 1.0, 0.02), "CROOKWICK\nIX", { trans = 1, color = "#1d1c1a", mat = "Slate", font = "Fondamento" })
	local SP = land.at(PX + 10.5, PZ - 7.5, 200)
	kit:prop("real_signpost", SP)
	-- painted on the top arm long ago, both faces; the other three have lost their paint (arms: art/models/real_props.mjs)
	for _, f in { "Back", "Front" } do
		kit:text(SP * CF(0, 7.6, 0) * A(0, -20, 0) * A(0, 0, 1.7) * CF(1.85, 0, 0.3 + (if f == "Back" then 0.07 else -0.07)), V(2.5, 0.46, 0.012), "CROOKWICK  IX", { trans = 1, face = f, color = "#d9cfb6", font = "Fondamento" })
	end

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
	Ground.understory(kit, land, { n = 150, x0 = -95, x1 = 95, z0 = -95, z1 = 105, gap = 6, region = function(x, z) return (near(x, z)) > 6.5 and pitch(x, z) > 11 and (pitch(x, z) < 62 or (near(x, z)) < 26) end })
	-- the ground itself is the ground chat's (world/lib/ground.luau, made from scans). My balls, patches, twigs and leaves are gone: do not add them back
	Ground.cover(kit, land, { x0 = -40, x1 = 46, z0 = -30, z1 = 44, max = 36, gap = 6.5, focus = { { PX, PZ - 3, 21 }, { PX, PZ - 12, 17 } }, kind = function(x, z)
		if (near(x, z)) < 6.2 then return nil end
		if ((x - PX) / 9.5) ^ 2 + ((z - PZ + 1) / 6.5) ^ 2 < 1 then return "mud" end
		return if fbm(x, z, 22, 6) > 0.12 then "leaf" else "moss"
	end })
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
		kit:prop("real_lantern", T * CF(-1.75, 5.4, -1.2) * A(0, 70, 0)) kit:light(T * CF(-1.75, 5.6, -1.3), { color = "#ffb46b", brightness = 2.6, range = 16, shadow = true }) -- the key light of the whole place
		kit:prop("coin_pile", T * CF(-1.95, 2.62, 0.75), nil, 0.34) kit:prop("mug", T * CF(1.35, 2.62, 0.85), nil, 0.85) kit:prop("wandbox_open", T * CF(-0.6, 2.68, 0.45) * A(0, 78, 0), nil, 0.8)
		kit:prop("real_stool", P(-0.2, 0, -2.2) * A(0, 40, 0)) kit:solid(P(-0.2, 1, -2.2), V(1.8, 2, 1.8))
		kit:prop("real_crate", P(4, 0, -7.1) * A(0, 14, 0)) kit:prop("real_bucket", P(3.6, 1.19, -7.1) * A(0, 50, 0), nil, 0.8)
		kit:prop("real_barrel", P(-3.9, 0, -7) * A(0, 60, 0), nil, 0.85) kit:prop("real_sack", P(-4.7, 0, -3) * A(0, 130, 0), nil, 1) kit:prop("real_basket", P(3.4, 0, -2.6) * A(0, 20, 0), nil, 1.3)
		for i = 0, 6 do kit:prop("real_pole", P(3.4 + r(-0.35, 0.35), 0.25, -2.6 + r(-0.25, 0.25)) * A(r(-20, 20), r(0, 180), 62 + r(-10, 10)) * CF(0, -1, 0), nil, r(0.36, 0.5)) end
	elseif STEP == 2 then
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
		kit:box(T * CF(0, 7.6, 1.45), V(9.2, 0.2, 1.4), "Wood", "#c9b08f", { collide = false, skin = "beam" })
		for i, k in { "a", "b" } do kit:prop("shop_boxrow_" .. k, T * CF(-2.2 + (i - 1) * 4.3, 7.7, 1.45), nil, 1) end
		for _, x in { -3.6, 3.6 } do
			kit:prop("real_lantern", T * CF(x, 6.95, -1.6) * A(0, x * 20, 0))
			kit:light(T * CF(x, 6.9, -1.4), { color = "#ffb46b", brightness = if x < 0 then 2.4 else 1.4, range = 17, shadow = x < 0 })
		end
		kit:prop("counter_bell", T * CF(4.6, 3.62, 0.1), nil, 1.1)
		kit:text(T * CF(-0.4, 9.42, -2.3) * A(0, 0, -1.6), V(4.6, 0.8, 0.12), "The Crooked Wand", { back = "#5b4029", color = "#f0dfb4", mat = "Wood", font = "Fondamento" })
		kit:text(T * CF(1.7, 8.02, -1.56) * A(0, 0, 3), V(2, 0.36, 0.06), "now mostly wands", { back = "#9c7850", color = "#3a2618", mat = "Wood", font = "Kalam" })
		kit:prop("real_stool", P(1.2, 0, -3.4) * A(0, 40, 0)) kit:solid(P(1.2, 1, -3.4), V(1.8, 2, 1.8))
		kit:prop("real_crate", P(7.4, 0, -9.2) * A(0, 14, 0)) kit:prop("real_bucket", P(7, 1.19, -9.2) * A(0, 50, 0), nil, 0.8)
		kit:prop("real_barrel", P(-5.4, 0, -9.4) * A(0, 60, 0), nil, 0.85) kit:prop("real_sack", P(-4.7, 0, -3) * A(0, 130, 0), nil, 1) kit:prop("real_basket", P(4.6, 0, -3.2) * A(0, 20, 0), nil, 1.3)
	else -- ───────── STEP 3: THE WAGON (art/models/shop_wagon.mjs): a living wagon on four wheels, the hatch open, the flap down as the counter ─────────
		local T = B * CF(3.0, 0, -0.4)
		kit:prop("wagon_body", T) kit:prop("wagon_top", T)
		kit:solid(T * CF(0, 3.4, 0), V(13.2, 6.8, 4.4)) kit:solid(T * CF(0, 1.8, -2.85), V(9, 3.6, 1.5)) kit:solid(T * CF(10, 1, 0), V(7, 2, 2.8))
		for _, ex in { -1, 1 } do for _, ez in { -1, 1 } do
			kit:prop(if ex * ez > 0 then "cart_wheel_a" else "cart_wheel_b", T * CF(ex * 4.3, 1.74, ez * 2.62) * A(0, 90 * ez, 0) * A(ex * 31 + ez * 12, 0, 0), nil, 1.45)
		end end
		-- on the counter
		kit:prop("till", T * CF(-3.2, 3.62, -2.5) * A(0, 170, 0), nil, 0.8) kit:prop("scales", T * CF(-1.9, 3.62, -2.5) * A(0, 10, 0), nil, 0.8)
		kit:prop("wand_cushion", T * CF(0, 3.62, -3.0)) kit:prop("wandbox_open", T * CF(1.4, 3.62, -2.6) * A(0, 60, 0), nil, 0.85)
		kit:prop("ledger", T * CF(-4.0, 3.62, -3.05) * A(0, 195, 0), nil, 0.7) kit:prop("quill_ink", T * CF(0.6, 3.62, -2.4), nil, 0.9) kit:prop("coin_pile", T * CF(-2.4, 3.62, -3.1), nil, 0.5)
		kit:prop("shop_boxrow_b", T * CF(3.1, 3.62, -2.5), nil, 0.7) kit:prop("candle_cluster", T * CF(4.0, 3.62, -3.1), nil, 0.9) kit:light(T * CF(4.0, 4.7, -3.1), { color = "#ffa24d", brightness = 1.3, range = 8 })
		kit:prop("counter_bell", T * CF(2.4, 3.62, -3.2), nil, 1.1)
		-- inside, seen through the hatch: two shelves of boxed wands along the back wall, a lamp from the hoops
		for i, y in { 3.9, 5.0 } do
			kit:box(T * CF(0, y, 1.62), V(11.6, 0.12, 0.85), "Wood", "#c9b08f", { collide = false, skin = "beam" })
			for n, kk in { "a", "b", "a" } do kit:prop("shop_boxrow_" .. (if i == 1 then kk else (if kk == "a" then "b" else "a")), T * CF(-4.1 + (n - 1) * 4.1, y + 0.06, 1.62), nil, 0.9) end
		end
		kit:prop("real_lantern", T * CF(1.4, 6.6, 0.5) * A(0, 40, 0)) kit:light(T * CF(1.4, 6.4, 0.2), { color = "#ffb46b", brightness = 2.2, range = 14, shadow = true })
		kit:light(T * CF(-3.4, 5.6, 0.2), { color = "#ffa860", brightness = 1.1, range = 10 })
		-- under the awning
		for _, x in { -3.4, 3.4 } do
			kit:prop("real_lantern", T * CF(x, 5.05, -3.8) * A(0, x * 20, 0))
			kit:light(T * CF(x, 5.5, -4.25), { color = "#ffb46b", brightness = if x < 0 then 2.2 else 1.5, range = 17 }) -- no shadow from these: the lantern's own cage would throw a black disc on the awning
		end
		kit:text(T * CF(0, 7.62, -2.5) * A(-9, 0, 0) * A(0, 0, -0.8), V(6.6, 0.95, 0.12), "The Crooked Wand", { back = "#5b4029", color = "#f0dfb4", mat = "Wood", font = "Fondamento" })
		kit:text(T * CF(-5.5, 5.2, -2.18) * A(0, 0, 3), V(1.7, 0.36, 0.05), "wands, properly", { back = "#9c7850", color = "#3a2618", mat = "Wood", font = "Kalam" })
		kit:prop("real_crate", P(8.6, 0, -10.1) * A(0, 8, 0)) kit:prop("real_bucket", P(8.2, 1.19, -10.1) * A(0, 50, 0), nil, 0.8)
		kit:prop("real_barrel", P(-2.5, 0, -10.2) * A(0, 60, 0), nil, 0.85) kit:prop("real_basket", P(-4.4, 0, -10.6) * A(0, 20, 0), nil, 1.3) kit:prop("real_sack", P(-5.2, 0, -8.6) * A(0, 130, 0), nil, 1)
	end
	Set.ringWall(kit, O, 0, 0, 112, 112, -10, 60, 20)
	Set.walk(kit, land, at, 0.1, 0.9, "forest road")
	return Set.finish(kit, NAME)
end
