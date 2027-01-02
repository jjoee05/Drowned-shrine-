--!nocheck
-- THE WORKROOM. One long bench with four stations, walked along while a wand is made: carving (x 0), the core (7.5), the furnace (15), the maker's board (22.5). Owner: next chat, 30 Dec.
-- Jamie, 30 Dec 04:17, on the film of the hand at the maker's board: "that needs to replicate in quality across all the stages, you need to walk from station to station. Each animation beautiful".
-- Four times life size, far from every map, like world/Inspect. One unit = one wand unit = S studs; the maker stands at +Z and looks to -Z, x runs to his right. Everything that MOVES is put there by Shared/CraftWalk.
-- Attribute Scale = S. Marker Origin = station 0, on the bench top. Marker WandRest = where the finished wand lies at the last station (as in world/Inspect).
-- Groups Light0..Light3 = the lamps of one station: only the two nearest burn.
return function(Kit)
	local kit = Kit.new("Workroom", 41)
	local V, CF, A, look, r = Kit.V, Kit.CF, Kit.A, Kit.look, kit.r
	local S = 4
	local O = V(-10000, 60, 4000)
	local function p(x, y, z) return O + V(x, y, z) * S end
	local function at(x, y, z, ry, rx, rz) return CF(p(x, y, z)) * A(rx or 0, ry or 0, rz or 0) end
	local function put(n, cf, lk, k) return kit:prop(n, cf, lk, S * (k or 1)) end
	kit:attr(kit.model, "Scale", S)
	kit:marker("Origin", CF(O))
	-- ───────── the bench and the room ─────────
	for i = -1, 4 do put("still_board", at(i * 7.55, 0, 0, i % 2 == 0 and 0 or 180)) end
	kit:box(at(11, -0.62, 4.02), V(48 * S, 0.62 * S, 0.3 * S), "Wood", "#8a6a50", { skin = "beam", collide = false }) -- its front edge
	kit:box(at(11, -6, 6), V(60 * S, 0.3 * S, 22 * S), "Slate", "#15110e", { shadow = false })
	-- it is the back room of our own shop (lib/shop_one, step 2): the same brick, the same wall. Until 2 Jan it was plaster here and grey stone there, a house nobody had seen
	for _, x in { -13.4, 7.4, 28.2 } do put("town_wall_brick_21x10_5x0_5", at(x, 2.15, -4.65, 0)) end
	kit:box(at(8.35, 3.2, -4.05), V(0.75 * S, 11 * S, 0.7 * S), "Wood", "#a98a70", { skin = "beam", collide = false }) -- the post where plaster meets stone
	kit:box(at(27.6, 3.2, -4.05), V(0.7 * S, 11 * S, 0.7 * S), "Wood", "#9a7c62", { skin = "beam", collide = false })
	kit:box(at(11, 7.9, -3.7, 0, 0, 0), V(48 * S, 0.8 * S, 0.9 * S), "Wood", "#8b6f58", { skin = "beam", collide = false })
	-- two of the shop's lanterns from its beam: the wall is seen, as it is from the other side of the door
	for _, x in { -2.6, 9.4, 21.2, 31 } do put("lantern_hang", at(x, 9.3, -2.7)) kit:light(at(x, 6.6, -1.9), { color = "#ffc890", brightness = 1.5, range = 50 }) end
	local function shelf(x, y, w, z)
		kit:box(at(x, y, z or -3.75), V(w * S, 0.13 * S, 0.95 * S), "Wood", "#b8977a", { skin = "beam", collide = false })
		for _, e in { -1, 1 } do kit:box(at(x + e * (w / 2 - 0.4), y - 0.28, (z or -3.75) - 0.15, 0, 0, 0), V(0.1 * S, 0.45 * S, 0.6 * S), "CorrodedMetal", "#5a5552", { skin = "iron", collide = false }) end
	end
	local function row(names, x, y, gap, k, z) for i, n in names do put(n, at(x + (i - 1) * gap + r(-0.06, 0.06), y, (z or -3.7) + r(-0.12, 0.12), r(0, 360)), string.match(n, "bottle") and { colors = { glass = kit.pick({ "#56645a", "#6b6250", "#4c5a62" }), liquid = kit.pick({ "#5a3a1e", "#3c4a2c", "#5c2a26", "#6b5524", "#2f4450" }), stopper = "#6b5a44", cork = "#8d6e4a", wax = "#6e2a22" } } or nil, (k or 1) * r(0.92, 1.06)) end end

	-- ───────── 0: CARVING. A window with the moon in it, the tools in their rack, what has been cut today ─────────
	for _, d in put("bench_window", at(4.55, 3.75, -4.4, 180)):GetDescendants() do -- the dusk outside, as in every window of the shop
		if d:IsA("BasePart") and (d.Name == "pane" or d.Name == "moonlit") then d.Color = Kit.hex(if d.Name == "pane" then "#39456c" else "#66739a") end
	end kit:light(at(4.7, 4.5, -2.7), { color = "#9db4ff", brightness = 0.9, range = 22 }) -- the moon, through the hole the wall has for it
	put("room_licence", at(-3.4, 3.3, -4.0, 180), nil, 1.1)
	put("bench_rack", at(1.3, 2.75, -4.1, 180), nil, 0.92)
	for i, n in { "gouge", "skew", "flat", "parting", "thumbnail", "beader", "hook" } do put("bench_tool_" .. n, at(-0.62 + i * 0.5, 2.35 + r(-0.05, 0.05), -3.72, r(-20, 20), 0, 180 + r(-3, 3)), nil, 1) end
	put("bench_drift", at(1.7, 0.02, -1.5, 25), nil, 0.62) put("room_shavings_s", at(-1.4, 0.02, -0.6, 70), nil, 0.9) put("room_shavings_s", at(1.2, 0.01, 1.5, 200), nil, 0.62)
	put("bench_toolblock", at(-1.0, 0, -2.6, 172), nil, 0.95)
	for i, n in { "flat", "gouge", "skew", "scraper" } do put("bench_tool_" .. n, at(-2.55 + i * 0.62, 0.75, -2.6, r(-30, 30), r(-4, 4), 180 + r(-4, 4)), nil, 0.95) end
	put("bench_mallet", at(2.75, 0, -1.9, 40), nil, 0.95) put("bench_oilstone", at(-2.35, 0, 0.35, 68), nil, 0.95) put("bench_wax", at(2.5, 0, -0.3, 10), nil, 0.95)
	put("bench_log_a", at(3.1, 0.24, 0.75, 20, 90, 0), nil, 0.9) put("bench_log_b", at(-3.3, 0.25, -1.3, -70, 90, 0), nil, 1) put("bench_twig", at(2.4, 0.1, 1.7, 65), nil, 0.9)
	put("bench_callipers", at(-2.2, 0.03, 1.6, 30, -90, 0), nil, 0.9) put("room_plane", at(3.6, 0, -2.6, 30), nil, 1.25)
	put("core_candle", at(-1.75, 0, -1.25, 0), nil, 1.7) put("core_candle", at(3.7, 0, -1.2, 80), nil, 1.35)

	-- ───────── 1: THE CORE. The stand, the tray of living things, bottles behind ─────────
	local x1 = 7.5
	put("core_vice", at(x1 - 0.25, 0, -0.1)) put("core_tray", at(x1 + 2.05, 0.02, 0.35, -14))
	local tray = at(x1 + 2.05, 0.02, 0.35, -14)
	for i, n in { "core_feather", "core_whisker", "core_hair", "core_scale", false, "core_string" } do -- the plume's trough is empty: CraftWalk has it
		if n then put(n, tray * CF((-1.25 + (i - 0.5) * 2.5 / 6) * S, 0.05 * S, -0.95 * S) * A(0, r(-3, 3), 0), nil, n == "core_feather" and 0.86 or 0.95) end
	end
	put("core_tools", at(x1 - 1.7, 0.02, 1.2, 25)) put("core_candle", at(x1 - 2.0, 0.02, -0.7), nil, 1.7) put("core_candle", at(x1 - 1.45, 0.02, -1.35, 120), nil, 1.3)
	kit:box(at(x1 - 0.2, 0.012, 0.2, 6), V(2.9 * S, 0.02, 2.3 * S), "Leather", "#6a4c3c", { skin = "room_hide", shadow = false, collide = false })
	shelf(5.2, 2.0, 5.2)
	row({ "town_is_bottle_a", "town_is_bottle_c", "town_is_bottle_b", "town_is_bottle_a", "town_is_bottle_c", "town_is_bottle_b" }, 3.1, 2.07, 0.8, 1.2)
	put("room_potions", at(x1 - 0.1, 0, -2.9, 184), nil, 1) put("town_is_book_stack", at(x1 - 3.0, 0, -2.4, 30), nil, 1.5)
	put("still_rose", at(x1 + 0.9, 0, -1.6, 40), nil, 0.9) put("core_candle", at(7.4, 2.07, -3.5), nil, 1.6)

	-- ───────── 2: THE FURNACE. The same one as world/Forge, turned to face the maker ─────────
	local x2 = 15.4
	local function f(x, y, z, rx, ry, rz) return at(x2 - x, y, -2.35 - z, 180) * A(rx or 0, ry or 0, rz or 0) end
	put("forge_hearth", f(0, 0.03, -0.3), nil, 0.62) put("forge_body", f(0, 0, 0)) put("forge_door", f(0.72, 0.93, -1.12, 0, -112, 0)) put("forge_damper", f(0, 3.83, -0.32, 0, 0, 30)) put("forge_tray", f(0, 0.37, -1.2))
	kit:group("Coals", function() put("forge_coals", f(0, 0.93, 0)) end)
	local hinge = f(-1.78, 0.62, -0.2) * A(0, -14, 0) * CF(-0.62 * S, 0, 0)
	put("forge_bellows", hinge) put("forge_cradle", hinge * CF(-1.05 * S, -0.62 * S, 0), nil, 1.13)
	local rack = f(3.1, 0, 0.35, 0, 13, 0)
	put("forge_rack", rack)
	for i, id in { "mending", "spark", "needle", "clover", false, "grin", "moon", "crown" } do -- the leaf is in the fire: CraftWalk has it
		local col, rw = (i - 1) % 4, i > 4 and 1 or 0
		if id then put("forge_iron_" .. id, rack * CF((1.5 - col) * 0.5 * S, ((rw == 0 and 4.15 or 2.15) - 0.045) * S, -0.27 * S) * A(r(-2, 1), r(-5, 5), r(-2.5, 2.5))) end
	end
	put("craft_rest", at(x2 + 0.3, 0, 1.0, 0)) put("forge_bucket", at(x2 + 2.35, 0, 0.75, 35), nil, 0.92) put("forge_crucible", at(x2 - 1.9, 0, 0.0, 20)) put("forge_tongs", at(x2 - 2.6, 0.02, 1.0, 40)) put("forge_poker", at(x2 + 1.7, 0.02, -0.9, 0, 9, 80))

	-- ───────── 3: THE MAKER'S BOARD. World/Inspect's own things, turned so that he still faces the wall ─────────
	local x3 = 23.4
	local turn = at(x3, 0, 0, -78)
	local pommel, tip = V(0.78, 0.3, -1.72), V(-1.16, 0.045, 0.82)
	local dir = (tip - pommel).Unit
	local rest = turn * CF((pommel + dir * 0.42) * S)
	kit:marker("WandRest", look(rest.Position, (turn * CF(tip * S)).Position))
	local function q(n, x, y, z, ry, k) put(n, turn * CF(x * S, y * S, z * S) * A(0, ry, 0), nil, k) end
	q("still_burl", 0.56, 0, -1.3, 35) q("still_lichen", 0.95, 0, -1.95, 20) q("still_lichen", 1.6, 0, -0.5, 200, 0.8) q("still_rose", -1.0, 0, -1.7, 40, 0.9) q("still_censer", -0.3, 0, -2.3, 0, 0.8)
	q("still_card", -1.5, 0, 0.3, 169, 0.62) q("still_feather", -2.1, 0.03, -1.0, -9, 0.9) q("still_ammonite", -0.95, 0.05, 1.3, 70) q("still_anise", 0.75, 0, 0.6, 15, 1.2) q("still_pinecone", 1.7, 0, 1.05, 0, 0.9) q("still_sprig", 0.1, 0, 1.6, -8)
	-- the candles that wait for the first flick: CraftWalk lights them. Flames are its own
	local wicks = { { -2.5, -1.5, 1.9 }, { -1.55, -2.25, 1.5 }, { -0.35, -2.7, 2.1 }, { 0.95, -2.45, 1.6 }, { 2.1, -1.9, 1.95 }, { 2.9, -0.9, 1.45 } }
	for i, c in wicks do
		local g = put("core_candle", at(x3 + c[1], 0, c[2], i * 60), nil, c[3])
		for _, d in g:GetChildren() do if d.Name == "flame" then d:Destroy() end end
		kit:marker("Wick" .. i, at(x3 + c[1], 0.335 * c[3], c[2]))
	end
	shelf(x3 + 0.3, 2.5, 6.4) shelf(x3 + 0.3, 4.7, 6.4)
	for i = 0, 8 do put("room_box_" .. string.sub("abcdef", i % 6 + 1, i % 6 + 1), at(x3 - 2.3 + i * 0.46, 2.68, -3.75, r(-4, 4)), nil, 1.05) if i % 3 ~= 1 then put("room_box_" .. string.sub("fbdace", i % 6 + 1, i % 6 + 1), at(x3 - 2.3 + i * 0.46, 2.95, -3.75, r(-7, 7)), nil, 1.05) end end
	put("still_orb", at(x3 + 2.7, 2.57, -3.6), nil, 0.7) row({ "town_is_bottle_c", "still_pinecone", "town_is_bottle_b", "still_ammonite", "town_is_bottle_a" }, x3 - 1.9, 4.77, 1.05, 1.2)

	-- ───────── light. A swing lamp with a warm hard key at each station, a little sky, and small flames ─────────
	local function lampAt(i, foot, aim, o)
		kit:group("Light" .. i, function()
			local pivot = foot + V(0, 1.9, 0)
			local reach = look(O + pivot * S, O + V(aim.X, pivot.Y, aim.Z) * S)
			if o.lamp ~= false then put("still_lamp_base", at(foot.X, foot.Y, foot.Z, 20)) put("still_lamp_arm", reach) end
			local head = if o.from then CF(p(o.from.X, o.from.Y, o.from.Z)) else reach * CF(0, -0.06 * S, -1.22 * S)
			kit:light(CF(head.Position) * look(V(0, 0, 0), O + aim * S - head.Position) * CF(0, 0, -0.9), { name = "KeyLight", kind = "Spot", angle = o.angle or 96, color = o.color or "#ffd2a0", brightness = o.b or 2.5, range = 64, shadow = true })
			for _, l in o.fill do kit:light(at(l[1], l[2], l[3]), { color = l[4], brightness = l[5], range = l[6] }) end
		end)
	end
	lampAt(0, V(-3.0, 0.7, -2.6), V(0.1, 0.7, 0.2), { angle = 104, fill = { { 3.2, 3.0, 3.6, "#8fa8ff", 0.4, 46 }, { 0.6, 3.6, 3.8, "#ffe6c8", 0.5, 40 }, { -1.75, 1.0, -1.1, "#ffb060", 1.0, 13 }, { 1.3, 3.6, -2.6, "#ffb878", 0.9, 18 } } })
	lampAt(1, V(x1 - 2.9, 2.6, -1.9), V(x1 - 0.1, 2.4, 0.2), { angle = 110, from = V(x1 - 3.8, 7.2, 3.6), fill = { { x1 + 3.4, 4.4, 3.6, "#8fa8ff", 0.45, 50 }, { x1 + 0.6, 4.6, 4.4, "#ffe6c8", 0.45, 40 }, { x1 - 1.9, 1.0, -0.6, "#ffb060", 1.0, 14 }, { 7.4, 3.0, -2.9, "#ffb060", 1.0, 20 }, { x1 + 3.6, 3.6, -2.2, "#ffb878", 0.8, 24 } }, lamp = false })
	lampAt(2, V(0, 0, 0), V(x2 + 0.1, 0.5, 0.9), { lamp = false, from = V(x2 - 3.6, 5.6, 3.4), angle = 92, b = 0.95, fill = { { x2 + 3.2, 4.0, 3.4, "#8fa8ff", 0.6, 52 }, { x2, 1.45, -0.75, "#ff7a2e", 2.6, 26 }, { x2 - 1.5, 4.6, 4.6, "#ffd9b0", 0.22, 40 }, { x2 - 2.4, 3.6, -2.8, "#ffb060", 0.6, 18 } } })
	local L = turn * CF(-2.95 * S, 0, -3.05 * S)
	lampAt(3, V(x3 - 3.7, 0, -1.9), V(x3 - 0.55, 0.12, -0.1), { angle = 92, fill = { { x3 + 3.4, 3.2, 3.6, "#8fa8ff", 0.35, 44 }, { x3 - 0.1, 1.7, 1.7, "#ffcf9c", 0.6, 16 }, { x3 + 1.6, 4.6, 3.4, "#ffe6c8", 0.5, 46 } } })
	return kit.model
end
