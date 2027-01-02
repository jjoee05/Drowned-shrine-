--!nocheck
-- THE BENCH AT THE CART (Jamie, 2 Jan 2027: "the wand making thing when ur in the trailer doesn't make sense bc u go in the house to do it"). Owner: hands.
-- What world/Workroom is for a shop, this is for the forest road: one side of the cart let down on its chains for a bench, the same four places along it, a smith's fire-pan on three legs where the furnace is, the cart's own back rail and awning behind, then the verge, the road and the wood.
-- No roof over it: the sky and the hour of day are the real ones. The same marks as the Workroom (Origin, WandRest, Wick1..6, Coals, Light0..3): Shared/CraftWalk and client/CraftStage do not know the difference. server/InspectStage brings the one that is true.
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

	-- ───────── the side of the cart, let down ─────────
	for i = -1, 4 do put("still_board", at(i * 7.55, 0, 0, i % 2 == 0 and 0 or 180)) end
	wood(11, -0.34, 4.02, 48, 0.5, 0.22, "#8a6a50")
	for _, x in { -6.5, 3.9, 11.4, 19.4, 29 } do iron(x, 0.02, -3.0, 0.42, 0.05, 1.7) kit:ball(at(x, 0.05, -2.45), 0.5, "CorrodedMetal", "#5a5450", { collide = false, shadow = false }) end -- the strap hinges it hangs by
	-- the cart itself behind it: its floor, a step lower, and the low rail of the far side with our things along it
	wood(11, -1.0, -5.0, 48, 0.3, 3.9, "#7c6049")
	wood(11, -0.55, -3.1, 48, 0.9, 0.3, "#84664c")
	for i = 0, 1 do wood(11, -0.15 + i * 0.78, -7.0, 48, 0.62, 0.2, i == 0 and "#8d6d50" or "#9a7858", 0, 0, r(-0.15, 0.15)) end
	local POSTS = { -7.4, 11.55, 30.2 }
	for _, x in POSTS do wood(x, 3.6, -6.75, 0.5, 10.4, 0.5, "#97765a") iron(x, 0.3, -6.72, 0.62, 0.16, 0.62) end
	wood(11, 8.5, -6.75, 40, 0.42, 0.42, "#8b6c52")
	wood(11, 3.3, -6.6, 38, 0.2, 0.2, "#a5866a") -- the rail things hang from

	-- ───────── 0: CARVING ─────────
	for i, n in { "gouge", "skew", "flat", "parting", "thumbnail", "beader", "hook" } do -- the tools, hung from the rail on a strip of hide
		put("bench_tool_" .. n, at(-1.35 + i * 0.58, 3.02 + r(-0.05, 0.05), -6.4, r(-20, 20), 0, 180 + r(-3, 3)), nil, 1.05)
	end
	kit:box(at(0.95, 2.72, -6.5), V(4.6 * S, 0.5 * S, 0.08 * S), "Leather", "#6a4c3c", { skin = "room_hide", collide = false })
	put("bench_drift", at(1.7, 0.02, -1.5, 25), nil, 0.62) put("room_shavings_s", at(-1.4, 0.02, -0.6, 70), nil, 0.9) put("room_shavings_s", at(1.2, 0.01, 1.5, 200), nil, 0.62)
	put("bench_toolblock", at(-1.0, 0, -2.3, 172), nil, 0.95)
	for i, n in { "flat", "gouge", "skew", "scraper" } do put("bench_tool_" .. n, at(-2.55 + i * 0.62, 0.75, -2.3, r(-30, 30), r(-4, 4), 180 + r(-4, 4)), nil, 0.95) end
	put("bench_mallet", at(2.75, 0, -1.9, 40), nil, 0.95) put("bench_oilstone", at(-2.35, 0, 0.35, 68), nil, 0.95) put("bench_wax", at(2.5, 0, -0.3, 10), nil, 0.95)
	put("bench_log_a", at(3.1, 0.24, 0.75, 20, 90, 0), nil, 0.9) put("bench_log_b", at(-3.3, 0.25, -1.3, -70, 90, 0), nil, 1) put("bench_twig", at(2.4, 0.1, 1.7, 65), nil, 0.9)
	put("bench_callipers", at(-2.2, 0.03, 1.6, 30, -90, 0), nil, 0.9)
	put("core_candle", at(-1.75, 0, -1.25, 0), nil, 1.7) put("core_candle", at(3.7, 0, -1.2, 80), nil, 1.35)
	put("real_sack", at(-3.6, -0.85, -5.3, 50), nil, LIFE) put("real_crate", at(3.6, -0.85, -5.5, 8), nil, LIFE)
	for i = 1, 5 do put("real_pole", at(-0.6 + i * 0.35, -0.7 + i * 0.05, -5.4 - r(0, 0.4), 0, 0, 86 + r(-6, 6)) * CF(0, -2 * S, 0), nil, 0.9) end -- what we cut today: sticks, still sticks

	-- ───────── 1: THE CORE ─────────
	put("core_vice", at(x1 - 0.25, 0, -0.1))
	local tray = at(x1 + 2.05, 0.02, 0.35, -14)
	put("core_tray", tray)
	for i, n in { "core_feather", "core_whisker", "core_hair", "core_scale", false, "core_string" } do
		if n then put(n, tray * CF((-1.25 + (i - 0.5) * 2.5 / 6) * S, 0.05 * S, -0.95 * S) * A(0, r(-3, 3), 0), nil, n == "core_feather" and 0.86 or 0.95) end
	end
	put("core_tools", at(x1 - 1.7, 0.02, 1.2, 25)) put("core_candle", at(x1 - 2.0, 0.02, -0.7), nil, 1.7) put("core_candle", at(x1 - 1.45, 0.02, -1.35, 120), nil, 1.3)
	kit:box(at(x1 - 0.2, 0.012, 0.2, 6), V(2.9 * S, 0.02, 2.3 * S), "Leather", "#6a4c3c", { skin = "room_hide", shadow = false, collide = false })
	put("real_crate", at(x1 - 0.6, -0.85, -5.4, -6), nil, LIFE)
	local glass = { "#56645a", "#6b6250", "#4c5a62" }
	for i, n in { "town_is_bottle_a", "town_is_bottle_c", "town_is_bottle_b", "town_is_bottle_a" } do -- four bottles on the crate: all we have
		put(n, at(x1 - 2.1 + i * 0.72, 0.95, -5.4 + r(-0.15, 0.15), r(0, 360)), { colors = { glass = kit.pick(glass), liquid = kit.pick({ "#5a3a1e", "#3c4a2c", "#5c2a26", "#2f4450" }), stopper = "#6b5a44", cork = "#8d6e4a", wax = "#6e2a22" } }, 1.25 * r(0.92, 1.05))
	end
	put("town_is_book_stack", at(x1 - 3.0, 0, -2.2, 30), nil, 1.3)

	-- ───────── 2: THE FIRE. A travelling smith's pan: sheet iron on three legs, a bent shield behind it, the bellows on their cradle ─────────
	local function f(x, y, z, rx, ry, rz) return at(x2 - x, y, -2.35 - z, 180) * A(rx or 0, ry or 0, rz or 0) end
	kit:box(at(x2, 0.02, -1.75), V(4.2 * S, 0.05 * S, 3.2 * S), "CorrodedMetal", "#57504b", { skin = "iron", collide = false }) -- a sheet under it, or the cart would burn
	local cz = -2.05
	for i = 0, 2 do local a = math.rad(i * 120 + 90) iron(x2 + math.cos(a) * 0.82, 0.42, cz - math.sin(a) * 0.72, 0.13, 0.95, 0.13, math.sin(a) * 9, 0, math.cos(a) * 9) end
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
		put("forge_iron_" .. id, at(x2 - 5.0 + i * 0.5, 3.18, -6.38, 180) * A(r(-2, 1), r(-5, 5), r(-2.5, 2.5)))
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
	put("real_barrel", at(x3 + 3.6, -0.85, -5.2, 40), nil, LIFE) put("real_sack", at(x3 - 1.9, -0.85, -5.4, 130), nil, LIFE)

	-- ───────── the verge, the road and the wood, as large as life ─────────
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
	crowd({ "pine_far", "oak_far", "pine_far" }, 22, -84, 108, -98, -70, 0.9, 1.25, 11)
	crowd({ "bracken_real_a", "fern_real", "grass_real", "bush_real_a", "grass_real", "bracken_real_b", "bush_real_b" }, 20, -28, 50, -19, -12.5, 0.8, 1.15, 3.6)
	crowd({ "bracken_real_a", "bush_real_a", "fern_real", "boulder_real_a", "bracken_real_b", "bush_real_b", "log_real" }, 20, -45, 70, -46, -35.5, 0.9, 1.4, 6)

	-- ───────── light: our own lanterns on the rail, the fire, the candles. By day the sky does the rest ─────────
	local function lamp(x, y, z, b, range)
		put("real_lantern", at(x, y, z, r(-30, 30)), nil, LIFE * 1.1)
		return { x, y + 0.9, z + 0.7, "#ffb46b", b, range }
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
	lampAt(3, V(x3 - 3.4, 5.2, 1.2), V(x3 - 0.5, 0.1, -0.1), { angle = 92, b = 1.9, fill = { lamp(x3 + 0.9, 0.62, -7.0, 1.2, 30), { x3 + 3.4, 3.2, 3.6, "#b9c8ff", 0.3, 44 }, { x3 - 0.1, 1.7, 1.7, "#ffcf9c", 0.6, 16 } } })
	return kit.model
end
