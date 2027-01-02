--!nocheck
-- THE FALLING OAK (owner: night). A hill in the forest at dusk and one tree on it that is far too big. You come out of the wood in the south with your own handcart; the oak stands
-- black against the last light, 45 studs off. West of it lies soft ground between two lanterns, where it ought to fall; everywhere else is rock.
-- Groups: Oak > Prop_night_oak (all its pieces, by name: art/models/night_oak.mjs). At the start the wood behind the bark is not drawn; client/Missions/oak opens it up as it is cut.
-- Markers: RideStart (where the way down begins, facing it), Oak (foot of the trunk), LaneA LaneB (the lanterns), Cart (faces the oak), Bed (where the wood lies on the cart), Hollow, OwlRail, Exit (at the cart), Arrive1-4, Forage1-8.
-- Underfoot: the ground chat's kit (lib/ground: scans and photographs) where people stand: the cart's ruts, the lane, round the foot of the oak. 
-- Trees, plants and the land's photographs: Ground.real, one switch for the whole map.
return function(Kit)
	local Land, Set, Still = require("./lib/wild_land"), require("./lib/wild_set"), require("./lib/_still_land")
	local Ground = require("./lib/ground")
	local kit = Kit.new("Area_oak", 11)
	local V, CF, A = Kit.V, Kit.CF, Kit.A
	local r, pick = kit.r, kit.pick
	local O = Kit.offset("Area_oak")
	local ss, fbm, lerp = Land.ss, Land.fbm, Land.lerp
	local NC = { collide = false, shadow = false }
	local CX, CZ = -12, 43 -- the cart
	local near, at, len = Land.path(Land.smooth({ { 6, 128 }, { 2, 96 }, { -4, 70 }, { CX + 8, CZ + 8 }, { -7, 27 }, { -4, 12 } }, 4))
	local function lane(x, z) return ss(21, 12, math.abs(z)) * ss(-9, -18, x) * ss(-92, -76, x) end
	local function bank(z) return 16 * (1 - math.exp(-(z / 30) ^ 2)) end -- = Ride.bank
	local function h(x, z)
		local d = math.sqrt(x * x + z * z)
		local far = math.sqrt(x * x + z * z) + fbm(x, z, 60, 4) * 8
		local y = 5 * ss(46, 8, d) + 2.2 * fbm(x, z, 30, 1) * ss(10, 30, d)
		y = lerp(y, y * 0.5 - 0.6, lane(x, z)) -- a long shallow trough, full of leaves
		y = lerp(y, 0.8, ss(17, 10, math.sqrt((x - CX) ^ 2 + (z - CZ) ^ 2))) -- the cart stands level
		y = lerp(y, 5, ss(13, 9, d)) -- and so does the oak
		y = y - 0.4 * ss(5, 2, (near(x, z))) + 34 * ss(104, 142, far) * (1 - ss(-60, -90, x) * ss(92, 70, math.abs(z)))
		-- the west side is open: here the hill turns into the way down (shared/night_ride), and from the lip on our land lies just under it
		local s = -72 - x
		return lerp(y, bank(z) - 7.5 * s / 120 - 3 * ss(4, 16, s), ss(-52, -72, x) * ss(95, 70, math.abs(z)))
	end
	Ground.real(kit, O, function(x, z) return math.min((near(x, z)), math.max(0, math.sqrt(x * x + z * z) - 46)) end, { hill = "moss" }) -- real trees, plants and photographs from here on
	local land = Land.new(kit, O, {
		xs = Land.lines(-150, 150, 24, -92, 92, 11.5), zs = Land.lines(-150, 150, 24, -92, 104, 11.5), h = h,
		paint = function(x, y, z, up)
			local n = fbm(x, z, 24, 6)
			if up < 0.72 then return "Slate", Land.mix("#55534e", "#46443f", 0.5 + n) end
			return "LeafyGrass", if lane(x, z) > 0.3 or math.sqrt(x * x + z * z) + 34 * n < 27 then "#ffffff" else Land.mix("#c4d2a4", "#f0ecd4", 0.5 + n), { skin = if lane(x, z) > 0.3 or math.sqrt(x * x + z * z) + 34 * n < 27 then "leaf" else "moss" }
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
	-- ───────── rock wherever it ought not to ─────────
	local put = { { 0, 0, 16 }, { CX, CZ, 13 } }
	for _, q in { { 34, -14, 1 }, { 30, 13, 0.8 }, { 47, 4, 1.15 }, { 12, -36, 0.95 }, { -10, -41, 0.8 }, { 27, -34, 0.7 }, { 20, 34, 0.75 }, { 38, 30, 0.9 }, { 58, -20, 1.2 }, { 8, 50, 0.5 }, { -34, -36, 0.8 }, { -42, 40, 0.7 } } do
kit:prop("boulder", land.lean(q[1], q[2], r(0, 360), 0.6, -0.5 * q[3]), nil, q[3])
		kit:solid(land.at(q[1], q[2]) * CF(0, 2.2 * q[3], 0), V(7, 5.5, 6) * q[3])
		table.insert(put, { q[1], q[2], 8 * q[3] })
	end
	-- its bark was black from every side: the last of the sky on the face you come to, and a lantern somebody has stood between its roots
	kit:light(CF(foot + V(-2, 15, 20)), { color = "#aab4e0", brightness = 2.7, range = 30 })
	kit:light(CF(foot + V(-16, 14, 9)), { color = "#aab4e0", brightness = 2, range = 26 })
	kit:prop("real_lantern", CF(foot + V(4.4, 0.1, 10.6)) * A(0, 30, 0)) kit:light(CF(foot + V(4.2, 2, 11.4)), { color = "#ffb066", brightness = 2.4, range = 18 })
	-- ───────── what grows in its shade (2 Jan: it stood on a bald brown mound). Old roots that have broken the ground, fern in their elbows, long pale grass down the sides; nothing in the lane where it will fall ─────────
	do
		local function free(x, z, w) return lane(x, z) < 0.1 and near(x, z) > w and (x - CX) ^ 2 + (z - CZ) ^ 2 > 90 end
		local GRASS = { "#8f8d57", "#7c8a55", "#a39a63", "#6f8050" }
		for i = 1, 7 do
			local b = i / 7 * 6.283 + 0.5
			local x, z = math.cos(b) * r(14, 18), math.sin(b) * r(14, 18)
			if free(x, z, 4) then kit:prop("roots", land.lean(x, z, math.deg(-b) + r(-20, 20), 0.8, -0.5), { colors = { moss = "#5d7750" } }, r(0.8, 1.15)) end
		end
		for i = 1, 26 do
			local b, d = i * 2.399, 10 + (i * 0.618 % 1) * 17
			local x, z = math.cos(b) * d, math.sin(b) * d
			if free(x, z, 3.4) then kit:prop("fern", land.lean(x, z, r(0, 360), 0.7, -0.1), { colors = { leaf = pick({ "#6f8458", "#8a7f4c", "#5f7a4e" }) } }, r(0.8, 1.45)) end
		end
		for i = 1, 74 do
			local b, d = i * 2.399 + 1.1, 15 + math.sqrt(i * 0.618 % 1) * 42
			local x, z = math.cos(b) * d, math.sin(b) * d
			if free(x, z, 3) and fbm(x, z, 16, 12) > -0.22 then kit:prop("grass_tuft", land.lean(x, z, r(0, 360), 0.8, -0.1), { colors = { leaf = pick(GRASS) } }, r(1.2, 2.3)) end
		end
		-- leaves lie deepest where the wind leaves them: in the elbows of the roots
		for i = 1, 5 do
			local b = i / 5 * 6.283 + 0.2
			local x, z = math.cos(b) * 10.5, math.sin(b) * 10.5
			if free(x, z, 2) then Ground.piece(kit, land, if i % 2 == 0 then "floor_leaf_a" else "floor_leaf_b", x, z, r(0, 360), 0.8, 0.12) end
		end
		for _, q in { { 11, 6, 0.9 }, { -7, -10, 0.8 }, { 9, -9, 1 } } do kit:prop("night_fungus", land.lean(q[1], q[2], r(0, 360), 0.8, -0.1), nil, q[3]) end
		kit:prop("log", land.lean(22, 20, 65, 0.9, -0.2), { colors = { moss = "#5d7750" } }, 1)
		kit:prop("log", land.lean(-22, -29, 150, 0.9, -0.2), { colors = { moss = "#5d7750" } }, 0.85)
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
	kit:marker("RideStart", CF(O + V(-72, 0, 0)) * A(0, 90, 0)) -- faces west
	kit:marker("Exit", C * CF(0, 1.5, 3.4))
	for i = 1, 4 do land.mark("Arrive" .. i, ({ -6, -1, -9, 3 })[i], ({ 58, 60, 62, 63 })[i], 0, 0) end
	for i, p in { { -48, 60 }, { 46, 58 }, { 64, 26 }, { 62, -34 }, { 20, -62 }, { -40, -58 }, { -74, 28 }, { 24, 14 } } do land.mark("Forage" .. i, p[1], p[2], 0, 0) end
	-- ───────── the forest round it. The clearing is as wide as the oak is tall: nothing has ever dared to grow nearer ─────────
	local TREES = { oak = "tree_oak", birch = "tree_birch", dead = "tree_dead", fern = "fern", bush = "bush_a" } -- Ground.real puts the real twin of each
	local function clear(x, z) return not (x < -40 and math.abs(z) < (if x < -70 then 24 else 20)) and math.sqrt(x * x + z * z) > (if math.abs(z) < 24 and x < 0 then 88 else 62) and near(x, z) > 7 and math.sqrt((x - CX) ^ 2 + (z - CZ) ^ 2) > 15 end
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
	crowd(TREES.birch, 16, 0.8, 1.2, 9, 3, function(_, _, d) return d < 78 end)
	crowd(TREES.oak, 26, 0.8, 1.25, 13, 2, function(_, _, d) return d > 68 end)
	crowd(TREES.dead, 4, 0.9, 1.2, 30, 5, function(_, _, d) return d < 84 end)
	Still.pines(kit, land, { n = 44, x0 = -110, x1 = 110, z0 = -110, z1 = 112, s0 = 0.75, s1 = 1.2, gap = 11, placed = put, ok = function(x, z) return clear(x, z) and math.sqrt(x * x + z * z) > 74 end })
	for i = 1, 44 do
		local a = i / 44 * 2 * math.pi + r(-0.05, 0.05)
		local x, z = math.cos(a) * r(114, 136), math.sin(a) * r(114, 136)
		if near(x, z) > 7 and not (x < -60 and math.abs(z) < 34) then Still.pine(kit, land, x, z, r(1.1, 1.6)) end
	end
	Set.scatter(kit, land, { n = 150, x0 = -100, x1 = 100, z0 = -100, z1 = 104, gap = 5, keep = { { CX, CZ, 8 }, { 0, 0, 13 } }, region = function(x, z) return near(x, z) > 5 and lane(x, z) < 0.2 end, list = {
		{ TREES.fern, 0.7, 1.4, lean = 0.7 }, { TREES.fern, 0.7, 1.2, lean = 0.7 }, { TREES.bush, 0.6, 1.0 },
		{ "grass_tuft", 1, 1.8, lean = 0.8 }, { "grass_tuft", 0.9, 1.6, lean = 0.8 }, { "rock_b", 0.6, 1.6, lean = 0.8, sink = 0.2 },
	} })
	-- ───────── underfoot: the ruts our cart made, leaves deep in the lane, trodden earth where we stopped, moss on the hill ─────────
	Ground.road(kit, land, at, len, { from = 0.42, to = 0.66 })
	Ground.road(kit, land, at, len, { from = 0.04, to = 0.4, step = 10.6, far = true })
	Ground.cover(kit, land, { x0 = -84, x1 = 24, z0 = -26, z1 = 58, max = 74, gap = 7.4, focus = { { CX, CZ - 3, 11 }, { -18, 2, 12 }, { -32, 0, 14 }, { -48, 0, 15 }, { -64, 0, 14 }, { -78, 0, 10 }, { -10, 18, 12 }, { 2, 14, 9 } }, kind = function(x, z)
		if near(x, z) < 5.4 or math.sqrt(x * x + z * z) < 9 then return nil end
		if ((x - CX) / 6.5) ^ 2 + ((z - CZ + 2) / 5.5) ^ 2 < 1 then return "mud" end
		return if lane(x, z) > 0.15 or fbm(x, z, 22, 6) > 0.16 then "leaf" else "moss"
	end })
	-- the lane's edges: it was the plainest ground of the whole first night. Ferns, fallen wood, stones and tufts close in on both sides; the middle stays clear for the ride
	Set.scatter(kit, land, { n = 74, x0 = -96, x1 = -22, z0 = -25, z1 = 25, gap = 3.6, region = function(x, z) local a = math.abs(z) return a > 10.5 + 2.5 * fbm(x, z, 9, 3) and near(x, z) > 5 end, list = {
		{ TREES.fern, 0.6, 1.2, lean = 0.7 }, { "grass_tuft", 0.9, 1.7, lean = 0.8 }, { "grass_tuft", 0.8, 1.5, lean = 0.8 }, { TREES.bush, 0.5, 0.85 }, { "rock_b", 0.4, 1.1, lean = 0.8, sink = 0.2 }, { "rock_c", 0.4, 0.9, lean = 0.8, sink = 0.2 } } })
	for i, q in { { -53, 13.5, 70, 0.8 }, { -71, -14, 110, 0.9 }, { -36, -15, 25, 0.7 } } do kit:prop(if i == 3 then "stump" else "log", land.at(q[1], q[2], q[3], -0.15), nil, q[4]) end
	-- the slope one looks at on arriving, and comes back to when the tree is gone: grown over, not a brown hill (2 Jan)
	Ground.understory(kit, land, { n = 34, x0 = -34, x1 = 44, z0 = 9, z1 = 48, gap = 5.6, region = function(x, z) return near(x, z) > 3.2 and lane(x, z) < 0.1 and (x - CX) ^ 2 + (z - CZ) ^ 2 > 64 and x * x + z * z > 150 end })
	Ground.understory(kit, land, { n = 90, x0 = -98, x1 = 98, z0 = -98, z1 = 104, gap = 6.5, region = function(x, z) return near(x, z) > 5 and lane(x, z) < 0.1 and math.sqrt(x * x + z * z) > 20 and math.sqrt((x - CX) ^ 2 + (z - CZ) ^ 2) > 10 end })
	Set.ringWall(kit, O, 0, 0, 108, 112, -8, 70, 20)
	Set.walk(kit, land, at, 0.4, 0.97, "oak path")
	require("./lib/town").real(kit, Kit, { props = true }) -- rope, iron, cloth, boards and stone in photographed materials, as on the forest road
	require("./lib/shop_lib").finish(kit, { Fabric = "jute", Wood = "beam", WoodPlanks = "plank", Slate = "boulder", Grass = "moss", Basalt = "boulder" })
	return Set.finish(kit, "Area_oak")
end
