--!nocheck
-- THE BENCH AT THE CART (Jamie, 2 Jan 2027: "the wand making thing when ur in the trailer doesn't make sense bc u go in the house to do it"). Owner: hands.
-- What world/Workroom is for a shop, this is for the forest road: one side of the cart let down on its chains for a bench, the same four places along it, a smith's fire-pan on three legs where the furnace is, the cart's own back rail and awning behind, then the verge, the road and the wood.
-- WAGON (world/Workwagon, world/Worklane): the same bench inside the living wagon: "open" = its hatch is up and you look out over it into the wood, "shut" = pitched in town, the hatch down while you work.
-- No roof over the cart: the sky and the hour of day are the real ones. The same marks as the Workroom (Origin, WandRest, Wick1..6, Coals, Light0..3): Shared/CraftWalk and client/CraftStage do not know the difference. server/InspectStage brings the one that is true.
-- One unit = S studs = about 0.66 of a stud of the road: LIFE is the scale at which a thing of the road is as large as it would be beside these hands.
return function(Kit, NAME, WAGON)
	local kit = Kit.new(NAME or "Workcart", 41)
	local V, CF, A, look, r = Kit.V, Kit.CF, Kit.A, Kit.look, kit.r
	local S, LIFE = 4, 1.5
	local O = V(-10000, 60, 6000)
	local function p(x, y, z) return O + V(x, y, z) * S end
	local function at(x, y, z, ry, rx, rz) return CF(p(x, y, z)) * A(rx or 0, ry or 0, rz or 0) end
	local function put(n, cf, lk, k) return kit:prop(n, cf, lk, S * (k or 1)) end
	local function wood(x, y, z, w, h, d, color, rx, ry, rz) return kit:box(at(x, y, z, ry, rx, rz), V(w * S, h * S, d * S), "Wood", color or "#9a7a5c", { skin = "beam", collide = false }) end
	local function iron(x, y, z, w, h, d, rx, ry, rz) return kit:box(at(x, y, z, ry, rx, rz), V(w * S, h * S, d * S), "CorrodedMetal", "#4c4744", { skin = "iron", collide = false }) end
	kit:attr(kit.model, "Scale", S)
	kit:marker("Origin", CF(O))
	local x1, x2, x3 = 7.5, 15.4, 23.4
	local B = WAGON and 2.75 or 0 -- a wagon is two paces wide: its wall stands that much nearer, a hand behind the bench

	-- ───────── the side of the cart, let down ─────────
	for i = -1, 4 do put("still_board", at(i * 7.55, 0, 0, i % 2 == 0 and 0 or 180)) end
	wood(11, -0.34, 4.02, 48, 0.5, 0.22, "#8a6a50")
	for _, x in { -6.5, 3.9, 11.4, 19.4, 29 } do iron(x, 0.02, -3.0, 0.42, 0.05, 1.7) kit:ball(at(x, 0.05, -2.45), 0.5, "CorrodedMetal", "#5a5450", { collide = false, shadow = false }) end -- the strap hinges it hangs by
	-- the cart itself behind it: its floor, a step lower, and the low rail of the far side with our things along it
	if not WAGON then wood(11, -1.0, -5.0, 48, 0.3, 3.9, "#7c6049") wood(11, -0.55, -3.1, 48, 0.9, 0.3, "#84664c") end
	local PALE = { "#b08d64", "#a5825a", "#b8956b", "#9d7b55" } -- the wagon's own boards (art/models/shop_wagon)
	if not WAGON then
		for i = 0, 1 do wood(11, -0.15 + i * 0.78, -7.0, 48, 0.62, 0.2, i == 0 and "#8d6d50" or "#9a7858", 0, 0, r(-0.15, 0.15)) end
		local POSTS = { -7.4, 11.55, 27.0 }
		for _, x in POSTS do wood(x, 3.6, -6.75, 0.5, 10.4, 0.5, "#97765a") iron(x, 0.3, -6.72, 0.62, 0.16, 0.62) end
		wood(11, 8.5, -6.75, 40, 0.42, 0.42, "#8b6c52")
		wood(11, 3.3, -6.6, 38, 0.2, 0.2, "#a5866a") -- the rail things hang from
	else
		local W0, TOP, L0, L1 = -7.0 + B, 4.55, -5.6, 29.4 -- the wall, where the canvas begins, the two ends
		local function boards(xa, xb, y0, y1, z, tone, ry) -- lying planks in lengths, each its own tone, a hair apart. ry: an end wall, then xa..xb run along z
			local y, k = y0, 0
			while y < y1 - 0.05 do
				k += 1
				local x = xa
				while x < xb - 0.1 do
					local w = math.min(r(5.2, 9.5), xb - x)
					if xb - x - w < 2 then w = xb - x end
					local c = if ry then at(z, y + 0.3, x + w / 2, 90) else at(x + w / 2, y + 0.3, z + r(-0.02, 0.02))
					kit:box(c, V((w - 0.03) * S, 0.585 * S, 0.16 * S), "Wood", kit.pick(tone or PALE), { collide = false, shadow = false })
					x += w
				end
				y += 0.6
			end
		end
		local OPEN = { -3.9, 11.3 }
		kit:box(at(12, WAGON == "shut" and 2 or -1.2, W0 - 0.16), V(36 * S, (WAGON == "shut" and 6 or 3) * S, 0.05 * S), "Wood", "#1d140d", { collide = false }) -- no sky through the cracks
		kit:box(at(12, -4.6, 2), V(36 * S, 0.2 * S, 15 * S), "Wood", "#6e5439", { collide = false, shadow = false }) -- its floor
		kit:box(at(12, -0.42, 0), V(36 * S, 0.1 * S, 7.6 * S), "Wood", "#1d140d", { collide = false, shadow = false }) -- nothing shines up between the boards of the bench
		boards(L0, L1, -0.75, 0.45, W0)
		boards(OPEN[2], L1, 0.45, TOP, W0) boards(L0, OPEN[1], 0.45, TOP, W0)
		boards(OPEN[1], OPEN[2], 3.95, TOP, W0)
		for _, x in { L0, L1 } do boards(W0, 7, -0.75, TOP + 1.9, x, nil, true) end
		for _, x in { OPEN[1] - 0.15, 11.4, L1 - 0.25 } do wood(x, 1.9, W0 + 0.2, 0.42, 5.3, 0.3, "#a98a66") end
		wood(12, TOP + 0.05, W0 + 0.25, 35, 0.3, 0.5, "#a98a66") wood(3.7, 0.52, W0 + 0.2, 15.4, 0.14, 0.6, "#a98a66") -- the plate the hoops stand on; the sill of the hatch
		local function bow(k) local a = math.rad(k) return TOP + 0.15 + math.sin(a) * 1.95, W0 + 0.1 + (1 - math.cos(a)) * 5.1 end -- the line of the roof: up from the wall and over one's head
		for _, q in { { 0, 22 }, { 22, 44 }, { 44, 66 }, { 66, 90 } } do
			local y0, z0 = bow(q[1]) local y1, z1 = bow(q[2])
			local len, ang = math.sqrt((y1 - y0) ^ 2 + (z1 - z0) ^ 2), math.deg(math.atan2(y1 - y0, z1 - z0))
			kit:box(at(12, (y0 + y1) / 2 + 0.08, (z0 + z1) / 2, 0, -ang), V(36 * S, 0.05 * S, (len + 0.1) * S), "Fabric", "#d9cba6", { collide = false })
			for _, x in { -3.9, 3.7, 11.4, 19.2, 27 } do wood(x, (y0 + y1) / 2, (z0 + z1) / 2, 0.24, 0.15, len + 0.14, "#b79a76", -ang) end
		end
		kit:box(at(12, TOP + 2.2, W0 + 8), V(36 * S, 0.05 * S, 6 * S), "Fabric", "#d9cba6", { collide = false })
		if WAGON == "open" then -- the shutter, propped up outside: from in here one sees its underside and its two stays
			for k = 0, 5 do wood(3.7, 4.05 + k * 0.17, W0 - 0.5 - k * 0.66, 15.0, 0.1, 0.64, PALE[k % 4 + 1], 14) end
			for _, x in { -3.2, 10.6 } do iron(x, 2.6, W0 - 1.9, 0.1, 4.6, 0.1, -47) end
		else -- down, and hooked: boards darker than the wall
			boards(OPEN[1], OPEN[2], 0.55, 3.95, W0 - 0.04, { "#94744f", "#8b6c49", "#9a7a55", "#866745" })
			for _, x in { -2.2, 9.2 } do wood(x, 2.3, W0 + 0.12, 0.4, 3.3, 0.12, "#94764f") iron(x, 3.8, W0 + 0.2, 0.46, 0.3, 0.1) end
		end
		wood(3.7, 3.3, W0 + 0.4, 15, 0.16, 0.16, "#a5866a") -- the rail things hang from
		wood(13.2, 3.3, W0 + 0.35, 3.4, 0.16, 0.16, "#a5866a")
		for i, y in { 1.5, 2.95 } do -- what we have made: boxed wands on two shelves, a hand away
			wood(23.6, y, W0 + 0.5, 9.6, 0.1, 0.85, "#c9b08f")
			for n = 0, 1 do put("shop_boxrow_" .. ((i + n) % 2 == 0 and "a" or "b"), at(21.3 + n * 4.6, y + 0.06, W0 + 0.42), nil, LIFE * 0.62) end
		end
		wood(x1 - 0.3, 0.86, W0 + 0.5, 3.6, 0.1, 0.8, "#c9b08f") -- and one for the bottles
		iron(x2, 5.2, -3.2, 0.5, 4.2, 0.5) iron(x2, 3.2, -3.2, 0.72, 0.26, 0.72) -- the smoke goes out through the roof, or nobody could stand in here
	end

	-- ───────── 0: CARVING ─────────
	for i, n in { "gouge", "skew", "flat", "parting", "thumbnail", "beader", "hook" } do -- the tools, hung from the rail on a strip of hide
		put("bench_tool_" .. n, at(-1.35 + i * 0.58, 3.02 + r(-0.05, 0.05), -6.4 + B, r(-20, 20), 0, 180 + r(-3, 3)), nil, 1.05)
	end
	kit:box(at(0.95, 2.72, -6.5 + B), V(4.6 * S, 0.5 * S, 0.08 * S), "Leather", "#6a4c3c", { skin = "room_hide", collide = false })
	put("bench_drift", at(1.7, 0.02, -1.5, 25), nil, 0.62) put("room_shavings_s", at(-1.4, 0.02, -0.6, 70), nil, 0.9) put("room_shavings_s", at(1.2, 0.01, 1.5, 200), nil, 0.62)
	put("bench_toolblock", at(-1.0, 0, -2.3, 172), nil, 0.95)
	for i, n in { "flat", "gouge", "skew", "scraper" } do put("bench_tool_" .. n, at(-2.55 + i * 0.62, 0.75, -2.3, r(-30, 30), r(-4, 4), 180 + r(-4, 4)), nil, 0.95) end
	put("bench_mallet", at(2.75, 0, -1.9, 40), nil, 0.95) put("bench_oilstone", at(-2.35, 0, 0.35, 68), nil, 0.95) put("bench_wax", at(2.5, 0, -0.3, 10), nil, 0.95)
	put("bench_log_a", at(3.1, 0.24, 0.75, 20, 90, 0), nil, 0.9) put("bench_log_b", at(-3.3, 0.25, -1.3, -70, 90, 0), nil, 1) put("bench_twig", at(2.4, 0.1, 1.7, 65), nil, 0.9)
	put("bench_callipers", at(-2.2, 0.03, 1.6, 30, -90, 0), nil, 0.9)
	put("core_candle", at(-1.75, 0, -1.25, 0), nil, 1.7) put("core_candle", at(3.7, 0, -1.2, 80), nil, 1.35)
	if not WAGON then put("real_sack", at(-3.6, -0.85, -5.3, 50), nil, LIFE) put("real_crate", at(3.6, -0.85, -5.5, 8), nil, LIFE) end
	for i = 1, WAGON and 0 or 5 do put("real_pole", at(-0.6 + i * 0.35, -0.7 + i * 0.05, -5.4 - r(0, 0.4), 0, 0, 86 + r(-6, 6)) * CF(0, -2 * S, 0), nil, 0.9) end -- what we cut today: sticks, still sticks

	-- ───────── 1: THE CORE ─────────
	put("core_vice", at(x1 - 0.25, 0, -0.1))
	local tray = at(x1 + 2.05, 0.02, 0.35, -14)
	put("core_tray", tray)
	for i, n in { "core_feather", "core_whisker", "core_hair", "core_scale", false, "core_string" } do
		if n then put(n, tray * CF((-1.25 + (i - 0.5) * 2.5 / 6) * S, 0.05 * S, -0.95 * S) * A(0, r(-3, 3), 0), nil, n == "core_feather" and 0.86 or 0.95) end
	end
	put("core_tools", at(x1 - 1.7, 0.02, 1.2, 25)) put("core_candle", at(x1 - 2.0, 0.02, -0.7), nil, 1.7) put("core_candle", at(x1 - 1.45, 0.02, -1.35, 120), nil, 1.3)
	kit:box(at(x1 - 0.2, 0.012, 0.2, 6), V(2.9 * S, 0.02, 2.3 * S), "Leather", "#6a4c3c", { skin = "room_hide", shadow = false, collide = false })
	if not WAGON then put("real_crate", at(x1 - 0.6, -0.85, -5.4, -6), nil, LIFE) end
	local glass = { "#56645a", "#6b6250", "#4c5a62" }
	for i, n in { "town_is_bottle_a", "town_is_bottle_c", "town_is_bottle_b", "town_is_bottle_a" } do -- four bottles on the crate: all we have
		put(n, at(x1 - 2.1 + i * 0.72, 0.95, (WAGON and -3.75 or -5.4) + r(-0.1, 0.1), r(0, 360)), { colors = { glass = kit.pick(glass), liquid = kit.pick({ "#5a3a1e", "#3c4a2c", "#5c2a26", "#2f4450" }), stopper = "#6b5a44", cork = "#8d6e4a", wax = "#6e2a22" } }, 1.25 * r(0.92, 1.05))
	end
	put("town_is_book_stack", at(x1 - 3.0, 0, -2.2, 30), nil, 1.3)

	-- ───────── 2: THE FIRE. A travelling smith's pan: sheet iron on three legs, a bent shield behind it, the bellows on their cradle ─────────
	local function f(x, y, z, rx, ry, rz) return at(x2 - x, y, -2.35 - z, 180) * A(rx or 0, ry or 0, rz or 0) end
	for i, q in { { -1.15, -1.0, 2.2, 1.55, 3 }, { 1.1, -1.05, 2.15, 1.5, -2 }, { -1.05, -2.65, 2.3, 1.6, -3 }, { 1.2, -2.6, 2.0, 1.65, 4 } } do -- four flat stones from the road under it, or the cart would burn
		kit:box(at(x2 + q[1], 0.09, q[2], q[5]), V(q[3] * S, 0.2 * S, q[4] * S), "Slate", ({ "#857f76", "#777168", "#8d867b", "#7f786e" })[i], { collide = false })
	end
	local cz = -2.05
	for i = 0, 2 do local a = math.rad(i * 120 + 90) iron(x2 + math.cos(a) * 0.82, 0.5, cz - math.sin(a) * 0.72, 0.13, 0.95, 0.13, math.sin(a) * 9, 0, math.cos(a) * 9) end
	for i = 0, 11 do -- the pan: twelve staves of iron leaning outward, lower in front where the irons go in
		local a = math.rad(i * 30)
		local front = math.sin(a) < -0.6
		local h = if front then 0.24 else 0.5
		iron(x2 + math.cos(a) * 1.06, 0.84 + h / 2, cz - math.sin(a) * 0.98, 0.1, h, 0.6, 0, math.deg(a), -14)
	end
	iron(x2, 0.82, cz, 1.9, 0.08, 1.8)
	for i = -2, 2 do local a = math.rad(i * 27) iron(x2 + math.sin(a) * 1.28, 2.05, cz - math.cos(a) * 1.2, 0.62, 2.1, 0.06, -5, -math.deg(a), 0) end -- the shield: it throws the heat forward and keeps the wind off
	kit:group("Coals", function() put("forge_coals", f(0, 0.93, -0.12), nil, 1.12) end)
	local hinge = f(-1.78, 0.62, -0.2) * A(0, -14, 0) * CF(-0.62 * S, 0, 0)
	put("forge_bellows", hinge) put("forge_cradle", hinge * CF(-1.05 * S, -0.62 * S, 0), nil, 1.13)
	for i, id in { "mending", "spark", "needle", "clover", "grin", "moon", "crown" } do -- the irons hang from the rail; the leaf is in the fire: CraftWalk has it
		put("forge_iron_" .. id, at(x2 - 5.0 + i * 0.5, 3.18, -6.38 + B, 180) * A(r(-2, 1), r(-5, 5), r(-2.5, 2.5)))
	end
	put("craft_rest", at(x2 + 0.3, 0, 1.0, 0)) put("forge_bucket", at(x2 + 2.35, 0, 0.75, 35), nil, 0.92) put("forge_crucible", at(x2 - 1.9, 0, 0.0, 20)) put("forge_tongs", at(x2 - 2.6, 0.02, 1.0, 40)) put("forge_poker", at(x2 + 1.7, 0.02, -0.9, 0, 9, 80))

	-- ───────── 3: WHERE IT IS TRIED: a cloth on the boards, our few good things, six candle ends ─────────
	local turn = at(x3, 0, 0, -78)
	local pommel, tip = V(0.78, 0.3, -1.72), V(-1.16, 0.045, 0.82)
	local dir = (tip - pommel).Unit
	local rest = turn * CF((pommel + dir * 0.42) * S)
	kit:marker("WandRest", look(rest.Position, (turn * CF(tip * S)).Position))
	local function q(n, x, y, z, ry, k) put(n, turn * CF(x * S, y * S, z * S) * A(0, ry, 0), nil, k) end
	q("still_burl", 0.56, 0, -1.3, 35) q("still_lichen", 0.95, 0, -1.95, 20) q("still_lichen", 1.6, 0, -0.5, 200, 0.8) q("still_rose", -1.0, 0, -1.7, 40, 0.9)
	q("still_card", -1.5, 0, 0.3, 169, 0.62) q("still_feather", -2.1, 0.03, -1.0, -9, 0.9) q("still_anise", 0.75, 0, 0.6, 15, 1.2) q("still_pinecone", 1.7, 0, 1.05, 0, 0.9) q("still_pinecone", 1.2, 0, 1.6, 90, 0.7) q("still_sprig", 0.1, 0, 1.6, -8)
	local wicks = { { -2.5, -1.5, 1.9 }, { -1.55, -2.25, 1.5 }, { -0.35, -2.7, 2.1 }, { 0.95, -2.45, 1.6 }, { 2.1, -1.9, 1.95 }, { 2.9, -0.9, 1.45 } }
	for i, c in wicks do
		local g = put("core_candle", at(x3 + c[1], 0, c[2], i * 60), nil, c[3])
		for _, d in g:GetChildren() do if d.Name == "flame" then d:Destroy() end end
		kit:marker("Wick" .. i, at(x3 + c[1], 0.335 * c[3], c[2]))
	end
	if not WAGON then put("cart_wheel_a", at(x3 - 0.2, 0.75, -6.1, 90) * A(28, 0, -7), nil, LIFE * 1.05) put("cart_cloth", at(x3 + 1.2, -0.5, -5.0, 10), nil, LIFE) end -- the spare wheel, lashed to the rail: one sees at once that this is a cart
	if not WAGON then put("real_barrel", at(x3 + 3.6, -0.85, -5.2, 40), nil, LIFE) put("real_sack", at(x3 - 1.9, -0.85, -5.4, 130), nil, LIFE) end

	-- ───────── the verge, the road and the wood, as large as life ─────────
	if WAGON ~= "shut" then -- nothing of it is seen through a shut hatch
	local G = -5.0 -- the ground, this far under the boards
	local function grow(n, x, y, z, ry, k, lk) return put(n, at(x, G + y, z, ry), lk, LIFE * (k or 1)) end
	kit:box(at(12, G - 1.1, -50), V(190 * S, 1 * S, 100 * S), "LeafyGrass", "#6a7050", { collide = false, shadow = false, skin = "moss" })
	local floor = { "floor_moss_a", "floor_moss_b", "floor_leaf_a", "floor_leaf_b", "floor_moss_c" }
	for j = 0, 1 do -- grass, then the road; behind it the wood stands on the plain moss, nobody sees more of it over the hedge
		for i = -3, 5 do
			local x, z = i * 17 + (j % 2) * 6, -11 - j * 15.5
			if j == 1 then grow(({ "floor_road_a", "floor_road_b", "floor_road_c" })[(i + 3) % 3 + 1], x, 0.05, z + r(-0.6, 0.6), 90 + r(-3, 3), 0.98) else grow(floor[(i * 2 + j + 9) % 5 + 1], x, 0.1 + j * 0.25, z, r(0, 360), 1) end
		end
	end
	local function crowd(list, n, xa, xb, za, zb, ka, kb, gap, sink)
		local done, tries = {}, 0
		while #done < n and tries < n * 40 do
			tries += 1
			local x, z = r(xa, xb), r(za, zb)
			local ok = true
			for _, d in done do if (d[1] - x) ^ 2 + (d[2] - z) ^ 2 < gap * gap then ok = false break end end
			if ok then table.insert(done, { x, z }) grow(list[#done % #list + 1], x, (math.abs(z) - 20) * 0.03 - (sink or 0), z, r(0, 360), r(ka, kb)) end
		end
	end
	grow("birch_real_a", -12, 0, -15.5, 40, 0.95) grow("birch_real_b", 4.4, 0.2, -36, 200, 1) grow("oak_real_a", 20.6, 0, -37, 100, 1) grow("birch_real_a", 35, 0, -17, 150, 1.05) grow("pine_real_a", 11.5, 0.3, -44, 20, 1)
	crowd({ "oak_mid", "pine_mid", "birch_mid", "pine_mid" }, 13, -60, 84, -66, -46, 0.85, 1.15, 13)
	-- what is left of the evening comes down the road: cool on the nearest trunks; and somebody's lantern on the finger post, to show how far it is
	for _, x in { -16, 3, 21, 39 } do kit:light(at(x, G + 8, -24), { color = "#a9bbea", brightness = 1.5, range = 60 }) end
	for _, x in { -6, 13, 32 } do kit:light(at(x, G + 9, -39), { color = "#8fa3d8", brightness = 1.3, range = 60 }) end
	grow("real_signpost", 13.6, 0, -18.2, 150, 1)
	-- for whom we work: they stand by the post and wait. Which of them is there says server/InspectStage.waiting: Ambrose alone on the first day, later as many as are in the queue; in the morning nobody (bodies: characters, art/models/still_people)
	for i, w in { { "still_ambrose", 7.0, -15.2, 160 }, { "still_baker", 7.9, -15.4, 165 }, { "still_lamplighter", 5.4, -16.6, 152 }, { "still_tinker", 19.0, -17.4, 205 } } do kit:group("Wait" .. i, function() grow(w[1], w[2], 0, w[3], w[4], 1) end) end
	grow("real_lantern", 6.3, 0, -13.9, 60, 1.15) kit:light(at(6.6, G + 3.0, -12.9), { color = "#ffb46b", brightness = 2.2, range = 30 }) -- the light they came by, set down at their feet: one sees their faces by it
	grow("real_lantern", 14.7, 0, -17.2, 20, 1.3) kit:light(at(14.7, G + 2.4, -16.6), { color = "#ffb46b", brightness = 1.8, range = 34 })
	crowd({ "pine_far", "oak_far", "pine_far" }, 22, -84, 108, -98, -70, 0.9, 1.25, 11)
	crowd({ "bracken_real_a", "fern_real", "grass_real", "bush_real_a", "grass_real", "bracken_real_b", "bush_real_b" }, 20, -28, 50, -19, -12.5, 0.8, 1.15, 3.6)
	crowd({ "bracken_real_a", "bush_real_a", "fern_real", "boulder_real_a", "bracken_real_b", "bush_real_b", "log_real" }, 20, -45, 70, -46, -35.5, 0.9, 1.4, 6)
	end

	-- ───────── light: our own lanterns on the rail, the fire, the candles. By day the sky does the rest ─────────
	local function lamp(x, y, z, b, range)
		if WAGON then y, z = y + (y < 1 and 0.05 or 0), z + B + 0.55 end
		put("real_lantern", at(x, y, z, r(-30, 30)), nil, LIFE * 1.1)
		return { x, y + 0.9, z + 0.7, "#ffb46b", if WAGON then b * 1.25 else b, range }
	end
	local function lampAt(i, from, aim, o)
		kit:group("Light" .. i, function()
			local head = CF(p(from.X, from.Y, from.Z))
			kit:light(CF(head.Position) * look(V(0, 0, 0), O + aim * S - head.Position), { name = "KeyLight", kind = "Spot", angle = o.angle or 96, color = o.color or "#ffd2a0", brightness = o.b or 2, range = 64, shadow = true })
			for _, l in o.fill do kit:light(at(l[1], l[2], l[3]), { color = l[4], brightness = l[5], range = l[6] }) end
		end)
	end
	lampAt(0, V(-3.6, 5.4, 2.6), V(0.1, 0.6, 0.2), { angle = 100, b = 1.7, fill = { lamp(-4.6, 0.62, -7.0, 1.3, 30), { 3.2, 3.0, 3.6, "#b9c8ff", 0.35, 46 }, { -1.75, 1.0, -1.1, "#ffb060", 0.9, 13 } } })
	lampAt(1, V(x1 - 3.4, 7.0, 3.6), V(x1 - 0.1, 2.2, 0.2), { angle = 110, b = 1.8, fill = { lamp(x1 + 2.9, 0.62, -7.0, 1.4, 32), { x1 + 3.4, 4.4, 3.6, "#b9c8ff", 0.35, 50 }, { x1 - 1.9, 1.0, -0.6, "#ffb060", 0.9, 14 } } })
	lampAt(2, V(x2 - 3.6, 5.6, 3.4), V(x2 + 0.1, 0.5, 0.9), { angle = 92, b = 0.95, fill = { { x2, 1.75, -1.0, "#ff7a2e", 2.6, 26 }, { x2 + 3.2, 4.0, 3.4, "#b9c8ff", 0.45, 52 }, { x2 - 1.5, 4.6, 4.6, "#ffd9b0", 0.22, 40 } } })
	lampAt(3, V(x3 - 3.4, 5.2, 1.2), V(x3 - 0.5, 0.1, -0.1), { angle = 92, b = 1.9, fill = { lamp(WAGON and x3 - 5.3 or x3 + 0.9, WAGON and 1.5 or 0.62, -7.0, 1.2, 30), { x3 + 3.4, 3.2, 3.6, "#b9c8ff", 0.3, 44 }, { x3 - 0.1, 1.7, 1.7, "#ffcf9c", 0.6, 16 } } })
	return kit.model
end
