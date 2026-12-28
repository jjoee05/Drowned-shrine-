--!nocheck
-- THE FALLING OAK (owner: night). A hill in the forest at dusk and one tree on it that is far too big. You come out of the wood in the south with your own handcart; the oak stands
-- black against the last light, 45 studs off. West of it lies soft ground between two lanterns, where it ought to fall; everywhere else is rock.
-- Groups: Oak > Prop_night_oak (all its pieces, by name: art/models/night_oak.mjs). At the start the wood behind the bark is not drawn; client/Missions/oak opens it up as it is cut.
-- Markers: Oak (foot of the trunk), LaneA LaneB (the lanterns), Cart (faces the oak), Bed (where the wood lies on the cart), Hollow, OwlRail, Exit (at the cart), Arrive1-4, Forage1-8.
-- The ground is wild_land's plain kind: it waits for the ground chat's kit (talk/05_HELPER_BRIEF.md). The trees are the old ones: theirs come in by name (TREES below).
return function(Kit)
	local Land, Set, Still = require("./lib/wild_land"), require("./lib/wild_set"), require("./lib/_still_land")
	local kit = Kit.new("Area_oak", 11)
	local V, CF, A = Kit.V, Kit.CF, Kit.A
	local r, pick = kit.r, kit.pick
	local O = Kit.offset("Area_oak")
	local ss, fbm, lerp = Land.ss, Land.fbm, Land.lerp
	local NC = { collide = false, shadow = false }
	local CX, CZ = -12, 43 -- the cart
	local near, at, len = Land.path(Land.smooth({ { 6, 128 }, { 2, 96 }, { -4, 70 }, { CX + 8, CZ + 8 }, { -7, 27 }, { -4, 12 } }, 4))
	local function lane(x, z) return ss(21, 12, math.abs(z)) * ss(-9, -18, x) * ss(-92, -76, x) end
	local function h(x, z)
		local d = math.sqrt(x * x + z * z)
		local far = math.sqrt(x * x + z * z) + fbm(x, z, 60, 4) * 8
		local y = 5 * ss(46, 8, d) + 2.2 * fbm(x, z, 30, 1) * ss(10, 30, d)
		y = lerp(y, y * 0.5 - 0.6, lane(x, z)) -- a long shallow trough, full of leaves
		y = lerp(y, 0.8, ss(17, 10, math.sqrt((x - CX) ^ 2 + (z - CZ) ^ 2))) -- the cart stands level
		y = lerp(y, 5, ss(13, 9, d)) -- and so does the oak
		return y - 0.4 * ss(5, 2, (near(x, z))) + 34 * ss(104, 142, far)
	end
	require("./lib/ground").real(kit, O, function(x, z) return math.min((near(x, z)), math.max(0, math.sqrt(x * x + z * z) - 48)) end, { hill = "moss" }) -- photographed ground, real plants, rocks and trees (ground chat's kit, kept through the night chat's rebuild of this map: old PM)
	local land = Land.new(kit, O, {
		xs = Land.lines(-150, 150, 24, -92, 92, 11.5), zs = Land.lines(-150, 150, 24, -92, 104, 11.5), h = h,
		paint = function(x, y, z, up)
			local n = fbm(x, z, 24, 6)
			if up < 0.72 then return "Slate", Land.mix("#55534e", "#46443f", 0.5 + n) end
			if near(x, z) < 6 then return "Ground", Land.mix("#4a3d30", "#574636", 0.5 + n) end
			return "LeafyGrass", Land.mix("#4c4a32", "#5e4c2e", 0.5 + n)
		end,
	})
	-- ───────── the oak ─────────
	local foot = O + V(0, 5, 0)
	kit:marker("Oak", CF(foot))
	kit:marker("Hollow", CF(foot + V(-1, 14.2, 6.6)))
	kit:group("Oak", function()
		local g = kit:prop("night_oak", CF(foot))
		for _, p in g:GetChildren() do
			local n = p.Name
			if string.sub(n, 1, 2) == "c_" or n == "stump_end" or n == "heart" or n == "splinters" or n == "burst" or n == "burst_wood" or n == "burst_splinters" or n == "top_end" then
				p.Transparency = 1
				p.CastShadow = false
			elseif string.sub(n, 1, 2) == "b_" then p.CastShadow = false end
		end
	end)
	kit:group("OakTrunk", function() Set.trunk(kit, CF(foot + V(0, 4.2, 0)), 11.6, 30) end) -- what you bump into while it stands
	kit:group("OakStumpSolid", function() Set.trunk(kit, CF(foot + V(0, -1, 0)), 12, 5.2) end)
	-- ───────── the way it ought to fall: two lanterns, and a bed of leaves ─────────
	for i, z in { 16, -16 } do
		land.mark(if i == 1 then "LaneA" else "LaneB", -40, z, 0, 0)
		Set.lanternPole(kit, land.at(-40, z, if i == 1 then 90 else -90), { h = 7.5, brightness = 2, range = 22, shadow = true })
	end
	local FALL = { "#7a4f24", "#8a5a28", "#6b4a24", "#94652c", "#5c4326", "#7f4420" }
	local function litter(x, z, s) kit:ball(land.lean(x, z, r(0, 360), 1, 0.03) * A(r(-9, 9), 0, r(-9, 9)), V(r(0.3, 0.6) * s, 0.04, r(0.18, 0.34) * s), "LeafyGrass", pick(FALL), NC) end
	for i = 1, 26 do -- drifts
		local x, z = r(-84, -16), r(-13, 13)
		kit:ball(land.lean(x, z, r(0, 180), 1, -0.25), V(r(5, 10), r(0.7, 1.1), r(4, 7)), "LeafyGrass", pick({ "#5f4524", "#6b4a24", "#54401f", "#704b26" }), NC)
	end
	for i = 1, 210 do litter(r(-80, -12), r(-14, 14), 1.25) end
	for i = 1, 150 do
		local a, d = r(0, 6.28), 7 + 30 * math.sqrt(kit.R())
		litter(math.cos(a) * d, math.sin(a) * d, 1.1)
	end
	-- ───────── rock wherever it ought not to ─────────
	local put = { { 0, 0, 16 }, { CX, CZ, 13 } }
	for _, q in { { 34, -14, 1 }, { 30, 13, 0.8 }, { 47, 4, 1.15 }, { 12, -36, 0.95 }, { -10, -41, 0.8 }, { 27, -34, 0.7 }, { 20, 34, 0.75 }, { 38, 30, 0.9 }, { 58, -20, 1.2 }, { 8, 50, 0.5 }, { -34, -36, 0.8 }, { -42, 40, 0.7 } } do
		kit:prop("boulder", land.lean(q[1], q[2], r(0, 360), 0.6, -1.1 * q[3]), { colors = { moss = "#4d5c3c" } }, q[3])
		kit:solid(land.at(q[1], q[2]) * CF(0, 2.2 * q[3], 0), V(7, 5.5, 6) * q[3])
		table.insert(put, { q[1], q[2], 8 * q[3] })
	end
	-- ───────── our own handcart: the shop's, stripped for the road (the same pieces as world/Shop1) ─────────
	local C = Kit.look(land.at(CX, CZ).Position, land.at(CX, CZ).Position + V(-CX, 0, -CZ)) -- faces the oak
	kit:marker("Cart", C)
	kit:marker("Bed", C * CF(0, 2.72, 0.1))
	kit:marker("OwlRail", C * CF(2.35, 3.05, 1.0))
	kit:group("Cart", function()
		kit:prop("cart_tiny", C) kit:prop("cart_wheel_a", C * CF(2.62, 1.2, 0) * A(20, 0, 0)) kit:prop("cart_wheel_b", C * CF(-2.62, 1.2, 0) * A(-35, 180, 0))
		kit:prop("lantern_hang", C * CF(-1.75, 6.95, -1.2), nil, 0.5)
		kit:light(C * CF(-1.75, 5.6, -1.3), { color = "#ffb46b", brightness = 2.6, range = 24, shadow = true })
	end)
	for _, e in { -1, 1 } do kit:wedge(C * CF(e * 2.62, 0.14, -0.75), V(0.34, 0.28, 0.5), "Wood", "#6a4c32", NC) end
	kit:solid(C * CF(0, 1.3, 0), V(5.3, 2.6, 2.3)) kit:solid(C * CF(0, 1, 2), V(3.2, 2, 2))
	kit:prop("rope_coil", C * CF(4.4, 0, 0.6)) kit:prop("sack", C * CF(-4.3, 0, 0.8) * A(0, 40, 0), nil, 0.9) kit:prop("axe", C * CF(3.3, 0.9, -1.4) * A(20, 0, 80), nil, 0.6)
	kit:marker("Exit", C * CF(0, 1.5, 3.4))
	for i = 1, 4 do land.mark("Arrive" .. i, ({ -6, -1, -9, 3 })[i], ({ 58, 60, 62, 63 })[i], 0, 0) end
	for i, p in { { -48, 60 }, { 46, 58 }, { 64, 26 }, { 62, -34 }, { 20, -62 }, { -40, -58 }, { -74, 28 }, { 24, 14 } } do land.mark("Forage" .. i, p[1], p[2], 0, 0) end
	-- ───────── the forest round it. The clearing is as wide as the oak is tall: nothing has ever dared to grow nearer ─────────
	local TREES = { oak = "tree_oak", birch = "tree_birch", dead = "tree_dead", fern = "fern", bush = "bush_a" } -- the ground chat's *_real go here
	local function clear(x, z) return math.sqrt(x * x + z * z) > (if math.abs(z) < 24 and x < 0 then 88 else 62) and near(x, z) > 7 and math.sqrt((x - CX) ^ 2 + (z - CZ) ^ 2) > 15 end
	local function tree(name, x, z, k, lean, colors)
		local cf = land.lean(x, z, r(0, 360), 0.12, -0.5 * k) * A(r(-lean, lean), 0, r(-lean, lean))
		Set.prop(kit, name, cf, V(k * r(0.9, 1.08), k * r(0.95, 1.2), k * r(0.9, 1.08)), colors)
		Set.trunk(kit, land.at(x, z), 2.2 * k, 16)
		table.insert(put, { x, z, 9 })
	end
	local function crowd(name, n, k0, k1, gap, lean, ok, colors)
		local got, tries = 0, 0
		while got < n and tries < n * 60 do
			tries += 1
			local x, z = r(-108, 108), r(-108, 112)
			local good = clear(x, z) and ok(x, z, math.sqrt(x * x + z * z))
			if good then for _, q in put do if (q[1] - x) ^ 2 + (q[2] - z) ^ 2 < math.max(gap, q[3]) ^ 2 then good = false break end end end
			if good then
				got += 1
				tree(name, x, z, r(k0, k1), lean, colors)
			end
		end
	end
	crowd(TREES.birch, 16, 0.8, 1.2, 9, 3, function(_, _, d) return d < 78 end, { leaf = "#8a6f35", leaf2 = "#7a6232" })
	crowd(TREES.oak, 26, 0.8, 1.25, 13, 2, function(_, _, d) return d > 68 end, { leaf = "#5e4a28", leaf2 = "#6b5229" })
	crowd(TREES.dead, 4, 0.9, 1.2, 30, 5, function(_, _, d) return d < 84 end)
	Still.pines(kit, land, { n = 44, x0 = -110, x1 = 110, z0 = -110, z1 = 112, s0 = 0.75, s1 = 1.2, gap = 11, placed = put, ok = function(x, z) return clear(x, z) and math.sqrt(x * x + z * z) > 74 end })
	for i = 1, 44 do
		local a = i / 44 * 2 * math.pi + r(-0.05, 0.05)
		local x, z = math.cos(a) * r(114, 136), math.sin(a) * r(114, 136)
		if near(x, z) > 7 then Still.pine(kit, land, x, z, r(1.1, 1.6)) end
	end
	Set.scatter(kit, land, { n = 150, x0 = -100, x1 = 100, z0 = -100, z1 = 104, gap = 5, keep = { { CX, CZ, 8 }, { 0, 0, 13 } }, region = function(x, z) return near(x, z) > 5 and lane(x, z) < 0.2 end, list = {
		{ TREES.fern, 0.7, 1.4, lean = 0.7, colors = { leaf = "#5c5f38" } }, { TREES.fern, 0.7, 1.2, lean = 0.7, colors = { leaf = "#6f5a30" } }, { TREES.bush, 0.6, 1.0, colors = { leaf = "#434a32" } },
		{ "grass_tuft", 1, 1.8, lean = 0.8, colors = { leaf = "#6a6a44" } }, { "grass_tuft", 0.9, 1.6, lean = 0.8, colors = { leaf = "#776444" } }, { "rock_b", 0.6, 1.8, lean = 0.8, sink = 0.3 },
	} })
	for i = 1, 90 do -- twigs and leaves on the way in and round the cart
		local x, z, _, tx, tz = at(r(0.05, 0.95))
		local e = r(-7, 7)
		if i % 3 == 0 then kit:cyl(land.lean(x - tz * e, z + tx * e, r(0, 360), 1, 0.05), r(0.05, 0.09), r(0.7, 1.8), "Wood", pick({ "#4f3e2d", "#5c4732", "#3f3225" }), NC) else litter(x - tz * e, z + tx * e, 1) end
	end
	Set.ringWall(kit, O, 0, 0, 108, 112, -8, 70, 20)
	Set.walk(kit, land, at, 0.4, 0.97, "oak path")
	return Set.finish(kit, "Area_oak")
end
