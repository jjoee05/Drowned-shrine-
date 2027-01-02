--!nocheck
-- THE FOREST ROAD, steps 1 to 3 of the ladder (world/Area_road = the handcart, world/Area_road2 = the bigger cart, world/Area_road3 = the wagon; Jamie, 28 Dec 18:59: "a few cart upgrades in the forest").
-- RUNG 1 OF THE JOURNEY: a cart road through a forest at dusk, nobody about, and our handcart on the verge. Owner: old PM chat (job 2 of talk/02_PLAN.md; front was to
-- build it and has been silent). Jamie, 28 Dec 15:32: "we should start our journey on a random street in a forest, then we upgrade location and cart slowly... until
-- that final huge wand shop." 16:47: "at dusk, still a bit light". The lessons of talk/04_DESIGN_FROM_STUDY.md: ONE hero thing with light on it (the cart under its
-- lantern), small things everywhere (ruts, twigs, stones, a milestone), nothing bright that is not a flame.
-- STAGE 1 OF THE GAME (30 Dec, talk/09_LADDER.md): server/Cast.shop() answers with one of these three by how good the cart is. All the markers of a shop AND of a street are here, so nothing asks for Lantern Lane.
local Shop = require("./shop_lib")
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

	-- ───────── STAGE 1: where everybody stands. {x, z, look at x, z, height above the ground}, in the pitch's own numbers (P: the same as world/Shop1) ─────────
	local STAND = {
		{ PipCall = { -3.7, -10, -3.4, -2 }, Till = { -2.8, -4.3, -1.4, -20 }, Customer = { 0.3, -9.8, -1.9, -5 }, Queue1 = { 3.4, -12.6, 0, -8 }, Queue2 = { 6.4, -13.8, 1, -10 }, Queue3 = { 8, -11.2, 1.5, -10 }, Door = { 0.3, -20, 0.3, 0 }, -- 2 Jan (characters): across the counter, under the lantern; the first customer used to talk over the barrel beside the cart
			Bench = { -7, -9.1, -7, -6 }, Bench2 = { -8.2, -3.4, -9.9, -5 }, Bench3 = { 2, -3.6, 2, -20 }, Bench4 = { 5.4, -5.2, 7.5, -20 },
			Stock1 = { -1.2, -6.9, -1.2, -20, 2.75 }, Stock2 = { -0.5, -7, -0.5, -20, 2.75 }, Stock3 = { 0.2, -7, 0.2, -20, 2.75 }, Stock4 = { 0.9, -6.9, 0.9, -20, 2.75 }, Stock5 = { 3.6, -7.3, 3.6, -20, 1.3 }, Stock6 = { 4.4, -7.3, 4.4, -20, 1.3 },
			CertSpot = { -1.4, -6, -3.5, -2, 2.8 }, Catalogue = { 1.5, -6.2, 1.5, -2, 2.8 }, PaperSpot = { -5.4, -4.6, -5.4, -20, 0.6 }, Stump = { -7, -5.9, -7, -20, 2.4 }, Bell = { -1.75, -7.8, -1.75, -20, 5.2 }, HollowSpot = { -6.4, -12, -3.5, -5 }, AmbroseSpot = { 2.6, -10.2, -3.5, -5 },
			SpawnShop1 = { -3.4, -2.2, -3.5, -20 }, SpawnShop2 = { 1.6, -2.4, -3.5, -20 }, SpawnShop3 = { -10.2, -7.3, -3.5, -20 }, SpawnShop4 = { 1.3, -9, -3.5, -20 } },
		{ PipCall = { -4.4, -12, -2, -4 }, Till = { -1.8, -4.7, -1.8, -20 }, Customer = { 0, -11.6, 0, 0 }, Queue1 = { 3.9, -13.4, 0, -7 }, Queue2 = { 6.5, -15.8, 2, -10 }, Queue3 = { 3.2, -17.7, 1, -10 }, Door = { 0, -20.5, 0, 0 },
			Bench = { -8.3, -8.9, -7, -6 }, Bench2 = { -8.2, -3.4, -9.9, -5 }, Bench3 = { 2.6, -4.6, 2.6, -20 }, Bench4 = { 5.4, -4.8, 7.5, -20 },
			Stock1 = { -3, -8.4, -3, -20, 3.72 }, Stock2 = { -2.1, -8.5, -2.1, -20, 3.72 }, Stock3 = { 2.8, -8.4, 2.8, -20, 3.72 }, Stock4 = { 3.5, -8.4, 3.5, -20, 3.72 }, Stock5 = { 4.2, -8.4, 4.2, -20, 3.72 }, Stock6 = { 4.9, -8.4, 4.9, -20, 3.72 },
			CertSpot = { 0.6, -6.6, 0, -2, 3.75 }, Catalogue = { 3.9, -6.6, 3.9, -2, 3.75 }, PaperSpot = { -4.6, -4.4, -4.6, -20, 0.6 }, Stump = { -7, -5.9, -7, -20, 2.4 }, Bell = { 6, -7.3, 6, -20, 4 }, HollowSpot = { -3.4, -12.8, 0, -5 }, AmbroseSpot = { 6.4, -10.6, 0, -5 },
			SpawnShop1 = { -1.6, -3.4, 0, -20 }, SpawnShop2 = { 3.2, -3.8, 0, -20 }, SpawnShop3 = { -10.2, -7.3, 0, -20 }, SpawnShop4 = { -5.6, -4.4, 0, -20 } },
		{ PipCall = { 7, -14.6, 10, -10 }, Till = { 9.3, -11.2, 3, -9.8 }, Customer = { 3, -13.9, 7.2, -10.1 }, Queue1 = { -0.3, -17.1, 3, -8 }, Queue2 = { -4, -17.6, 2, -11 }, Queue3 = { -7.6, -16.6, 1, -12 }, --[[ away from the signpost: two of them stood behind it ]] Door = { 3, -22.5, 3, 0 },
			Bench = { -7, -9.1, -7, -6 }, Bench2 = { -8.2, -3.4, -9.9, -5 }, Bench3 = { 4, -2.6, 4, 8 }, Bench4 = { 1.2, -2.4, 1.2, 8 },
			Stock1 = { -0.6, -9.75, -0.6, -20, 3.7 }, Stock2 = { 0.4, -9.75, 0.4, -20, 3.7 }, Stock3 = { 1.4, -9.75, 1.4, -20, 3.7 }, Stock4 = { 4.6, -9.75, 4.6, -20, 3.7 }, Stock5 = { 5.6, -9.75, 5.6, -20, 3.7 }, Stock6 = { 6.6, -9.75, 6.6, -20, 3.7 },
			CertSpot = { 3, -9.45, 3, -20, 3.72 }, Catalogue = { -1, -10.1, -1, -20, 3.7 }, PaperSpot = { -5.6, -4.4, -5.6, -20, 0.6 }, Stump = { -7, -5.9, -7, -20, 2.4 }, Bell = { 5.4, -10.3, 5.4, -20, 4 }, HollowSpot = { -0.8, -14.3, 3, -5 }, AmbroseSpot = { 8.6, -13.4, 3, -8 },
			SpawnShop1 = { 10.4, -10.6, 3, -20 }, SpawnShop2 = { -6.4, -10.6, 3, -20 }, SpawnShop3 = { -10.2, -7.3, 3, -20 }, SpawnShop4 = { 8.4, -11.8, 3, -20 } },
	}
	-- PipCall: where she stands to call a new player over (Anim hail), in the lantern's light; PipSpot is by the road, in the ferns
	for name, m in STAND[STEP] do land.mark(name, PX + m[1], PZ + 6.6 + m[2], PX + m[3], PZ + 6.6 + m[4], (m[5] or 0) + 0.05) end
	-- the road's own: people come up it from the town (east) and go on down it; the way points keep them on it round its bends
	local function along(x, off) -- a place on the road at this x, off = studs to the south side
		local best, bx, bz, nx, nz = 1e9, 0, 0, 0, 1
		for i = 0, 200 do local ax, az, _, tx, tz = at(i / 200) if math.abs(ax - x) < best then best, bx, bz, nx, nz = math.abs(ax - x), ax, az, tz, -tx end end
		if nz > 0 then nx, nz = -nx, -nz end
		return bx + nx * off, bz + nz * off
	end
	local function onRoad(name, x, off, face) local ax, az = along(x, off) local tx, tz = along(x + face * 6, off) land.mark(name, ax, az, tx, tz, 0.08) end
	onRoad("QueueStart", 74, 0, -1) onRoad("QueueEnd", -74, 0, -1) onRoad("HollowEnter", -70, 1, 1)
	for i, x in { -72, -44, -18, 16, 44, 72 } do onRoad("WalkA" .. i, x, 0, 1) end
	land.mark("NightBoard", PX + (if STEP == 3 then 17.5 else 11.5), PZ - 2.9, PX + (if STEP == 3 then 15 else 9), PZ - 15.4, 4.6) -- the notice on the finger post
	land.mark("TansySpot", PX + 13.6, PZ - 6.6, PX + 8, PZ - 12, 0.05) land.mark("PipSpot", PX - 15, PZ - 7, PX, PZ - 8, 0.05) onRoad("BrackSpot", -30, -1, 1)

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
	kit:prop("mug", P(9.1, 0.02, -2.6), nil, 0.8) kit:prop("room_candles", P(12, 0.02, -2.5), nil, 0.6) -- on their dish: a bare candle stood in the dry leaves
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
	local SX, SZ = if STEP == 3 then 17.5 else 11.5, -2.9 -- off the way: everybody who came up from the town walked through it, and it hid the queue (tools/folk_paths.py)
	local SP = land.at(PX + SX, PZ + SZ, 200)
	kit:prop("real_signpost", SP)
	-- painted on the top arm long ago, both faces; the other three have lost their paint (arms: art/models/real_props.mjs)
	for _, f in { "Back", "Front" } do
		kit:text(SP * CF(0, 7.6, 0) * A(0, -20, 0) * A(0, 0, 1.7) * CF(1.85, 0, 0.3 + (if f == "Back" then 0.07 else -0.07)), V(2.5, 0.46, 0.012), "CROOKWICK  IX", { trans = 1, face = f, color = "#d9cfb6", font = "Fondamento" })
	end

	-- the night's work, nailed to the post: three sheets under one another, the newest on top
	for i, q in { { 0.12, 4.0, 7, 0.95 }, { -0.1, 4.35, -5, 0.98 }, { 0.02, 4.75, 2, 1 } } do
		kit:box(SP * CF(q[1], q[2], 0.5 + i * 0.014) * A(0, 0, q[3]), V(1.05 * q[4], 1.35 * q[4], 0.012), "Cardboard", ({ "#a8946c", "#b5a17a", "#c4b189" })[i], { collide = false, shadow = false })
	end
	kit:text(SP * CF(0.02, 4.8, 0.56) * A(0, 0, 2), V(0.9, 0.9, 0.01), "WORK\nBY NIGHT\nask inside\nthe wood", { trans = 1, face = "Back", color = "#3a2a1a", font = "Fondamento" })
	kit:prop("real_lantern", SP * CF(1.1, 0, 1.3) * A(0, 40, 0)) kit:light(SP * CF(1.0, 1.7, 1.5), { color = "#ffb46b", brightness = 1.1, range = 11 }) -- so that it can be found, and read
	kit:ball(SP * CF(0.02, 5.3, 0.56), 0.09, "CorrodedMetal", "#3c332b", NC)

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
	Ground.understory(kit, land, { n = 126, x0 = -95, x1 = 95, z0 = -95, z1 = 105, gap = 6.5, region = function(x, z) return (near(x, z)) > 6.5 and pitch(x, z) > 11 and (pitch(x, z) < 62 or (near(x, z)) < 26) end })
	-- the ground itself is the ground chat's (world/lib/ground.luau, made from scans). My balls, patches, twigs and leaves are gone: do not add them back
	Ground.cover(kit, land, { x0 = -40, x1 = 46, z0 = -30, z1 = 44, max = 44, gap = 6.5, focus = { { PX, PZ - 3, 21 }, { PX, PZ - 12, 17 }, { PX - 24, PZ - 29, 13 } }, kind = function(x, z)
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
		Shop.sign(kit, T * CF(-0.15, 7.45, -1.15) * A(0, 0, 2.4), V(3, 0.78, 0.09), "WANDS", { back = "#7d5a48", color = "#cdbb8c", mat = "Wood", font = "Fondamento" })
		Shop.sign(kit, T * CF(0.75, 6.98, -1.36) * A(0, 0, -4), V(1.7, 0.34, 0.06), "mostly sticks", { back = "#b8a27c", color = "#3a2618", mat = "Wood", font = "Kalam" })
		kit:prop("room_candles", T * CF(1.95, 2.62, 0.5), nil, 0.62) kit:light(T * CF(1.95, 3.7, 0.3), { color = "#ffa24d", brightness = 1.7, range = 8, shadow = true })
		kit:prop("real_lantern", T * CF(-1.75, 5.4, -1.2) * A(0, 70, 0)) kit:light(T * CF(-1.75, 5.6, -1.3), { color = "#ffb46b", brightness = 4.4, range = 30, shadow = true }) kit:light(T * CF(-2.3, 6.6, -3.2), { color = "#ffb46b", brightness = 2.2, range = 22 }) -- the key light of the whole place
		kit:prop("coin_pile", T * CF(-1.95, 2.62, 0.75), nil, 0.34) kit:prop("mug", T * CF(1.35, 2.62, 0.85), nil, 0.85) kit:prop("wandbox_open", T * CF(-0.6, 2.68, 0.45) * A(0, 78, 0), { colors = { box = "#7a4a44" } }, 0.8)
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
		kit:prop("till", T * CF(-4.25, 3.62, 0.75) * A(0, 158, 0), nil, 0.8) require("./till_count").place(kit, T * CF(-4.25, 3.62, 0.75) * A(0, 158, 0), 0.8) kit:prop("scales", T * CF(2.35, 3.62, -0.3) * A(0, 10, 0), nil, 0.8) -- 2 Jan: the till and the scales stood between you and the customer: nobody could see a face
		kit:prop("wand_cushion", T * CF(0, 3.62, -0.55)) kit:prop("wandbox_open", T * CF(1.4, 3.62, 0.7) * A(0, 60, 0), { colors = { box = "#7a4a44" } }, 0.85)
		kit:prop("ledger", T * CF(-4.1, 3.62, -0.6) * A(0, 195, 0), nil, 0.7) kit:prop("quill_ink", T * CF(0.6, 3.62, 1), nil, 0.9) kit:prop("coin_pile", T * CF(-2.4, 3.62, -0.9), nil, 0.5)
		kit:prop("shop_boxrow_b", T * CF(3.3, 3.62, 1.1), nil, 0.7) kit:prop("room_candles", T * CF(4.3, 3.62, -0.8), nil, 0.9) kit:light(T * CF(4.3, 4.9, -0.9), { color = "#ffa24d", brightness = 1.5, range = 8 })
		kit:prop("cart_cloth", T * CF(-3.1, 1, -0.33), nil, 1)
		kit:box(T * CF(0, 7.6, 1.45), V(9.2, 0.2, 1.4), "Wood", "#c9b08f", { collide = false, skin = "beam" })
		for i, k in { "a", "b" } do kit:prop("shop_boxrow_" .. k, T * CF(-2.2 + (i - 1) * 4.3, 7.7, 1.45), nil, 1) end
		for _, x in { -3.6, 3.6 } do
			kit:prop("real_lantern", T * CF(x, 6.95, -1.6) * A(0, x * 20, 0))
			kit:light(T * CF(x, 7, -3.7), { color = "#ffb46b", brightness = if x < 0 then 3 else 2.2, range = if x < 0 then 26 else 20, shadow = x < 0 }) -- before the awning, not under it (front, 2 Jan): its painted front, its stripes and its name stood in the dark, and the dearer cart looked the poorer
		end
		kit:prop("counter_bell", T * CF(4.6, 3.62, 0.1), nil, 1.1)
		Shop.sign(kit, T * CF(-0.4, 9.42, -2.3) * A(0, 0, -1.6), V(4.6, 0.8, 0.12), "The Crooked Wand", { back = "#7d5a48", color = "#cdbb8c", mat = "Wood", font = "Fondamento" })
		Shop.sign(kit, T * CF(1.7, 8.02, -1.56) * A(0, 0, 3), V(2, 0.36, 0.06), "now mostly wands", { back = "#b8a27c", color = "#3a2618", mat = "Wood", font = "Kalam" })
		kit:prop("real_stool", P(1.2, 0, -3.4) * A(0, 40, 0)) kit:solid(P(1.2, 1, -3.4), V(1.8, 2, 1.8))
		kit:prop("real_crate", P(7.4, 0, -9.2) * A(0, 14, 0)) kit:prop("real_bucket", P(7, 1.19, -9.2) * A(0, 50, 0), nil, 0.8)
		kit:prop("real_barrel", P(-5.4, 0, -9.4) * A(0, 60, 0), nil, 0.85) kit:prop("real_sack", P(-4.7, 0, -3) * A(0, 130, 0), nil, 1) kit:prop("real_basket", P(4.6, 0, -3.2) * A(0, 20, 0), nil, 1.3)
	else -- ───────── STEP 3: THE WAGON (art/models/shop_wagon.mjs): a living wagon on four wheels, the hatch open, the flap down as the counter ─────────
		local T = B * CF(3.0, 0, -0.4)
		require("./wagon_pitch")(kit, Kit, T) -- the wagon and everything on and in it: the same in the forest and in the town
		kit:prop("real_crate", P(14.6, 0, -9.9) * A(0, 8, 0)) kit:prop("real_bucket", P(14.2, 1.19, -9.9) * A(0, 50, 0), nil, 0.8)
		kit:prop("real_barrel", P(-2.5, 0, -10.2) * A(0, 60, 0), nil, 0.85) kit:prop("real_basket", P(-4.4, 0, -10.6) * A(0, 20, 0), nil, 1.3) kit:prop("real_sack", P(-5.2, 0, -8.6) * A(0, 130, 0), nil, 1)
	end
	require("./town").real(kit, Kit, { props = true }) -- the carts' brass, tyres, cloth, paper and wax in real materials (surfaces chat)
	Set.ringWall(kit, O, 0, 0, 112, 112, -10, 60, 20)
	Set.walk(kit, land, at, 0.1, 0.9, "forest road")
	-- ───────── the road read as a road (nights, 2 Jan, for the PM: away from the cart it was only dark). Somebody hangs a small lantern at each bend, dimmer than ours, so that you see where people come from and where they go; and the water in the ruts holds the last of the sky ─────────
	for i, q in { { -66, 1 }, { -36, -1 }, { 40, -1 }, { 69, 1 } } do
		local x, z = along(q[1], 5.6 * q[2])
		local tx, tz = along(q[1], 0)
		Set.lanternPole(kit, land.at(x, z, math.deg(math.atan2(tx - x, tz - z)) - 90), { h = 7, brightness = if i == 2 or i == 3 then 1.7 else 1.9, range = 25, color = "#ffae62" })
	end
	for _, p in kit.model:GetDescendants() do
		if p:IsA("BasePart") and string.match(p:GetAttribute("Mesh") or "", "^floor_road.*__Puddle$") then
			p.Color, p.Reflectance = Kit.hex("#10131b"), 0.3 -- still glass: dark, and the sky and the lamps in it
		end
	end
	Shop.finish(kit, { Fabric = "jute", Wood = "beam" }) -- ropes and wedges
	return Set.finish(kit, NAME)
end
