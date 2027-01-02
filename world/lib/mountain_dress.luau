--!nocheck
-- Everything that stands on the dragon's mountain. Called by Area_mountain. Owner: dragon.
local Kit = require("./Kit")
local Land, Set = require("./wild_land"), require("./wild_set")
local V, CF, A = Kit.V, Kit.CF, Kit.A
return function(kit, land, M)
	local O, outside, near, at = M.O, M.outside, M.near, M.at
	local r = kit.r
	local function solid(cf, x, y, z) kit:solid(cf * CF(0, y / 2, 0), V(x, y, z)) end
	local function patch(x, z, w, d, mat, col, o) Set.patch(kit, land, x, z, w, d, mat, col, o or {}) end

	-- a stain with a ragged edge: one big patch hides under a crown of small ones
	local function splat(x, z, size, mat, cols, o)
		o = o or {}
		if kit.real then -- no blobs (Jamie, 28 Dec 18:59). Burnt earth is trodden earth gone black; drifts and bare rock are the land's own photograph
			if mat == "Snow" or mat == "Slate" or mat == "Basalt" then return end
			if size > 6 and land.y(x, z) then
				local g = require("./ground").piece(kit, land, kit.pick({ "floor_mud_a", "floor_mud_b", "floor_mud_c" }), x, z, r(0, 360), size / 9, 0.02)
				for _, p in g:GetChildren() do if p.Name == "soil" or p.Name == "stones" then p.Color = kit.pick({ Kit.hex("#5a504a"), Kit.hex("#6b5f56") }) elseif p.Name == "litter" then p.Color = Kit.hex("#4a3c34") end end
			end
			return
		end
		if land.y(x, z) then
			patch(x, z, size * r(0.8, 1), size * r(0.6, 0.85), mat, kit.pick(cols), { t = o.t or 0.5, dy = o.dy })
			for i = 1, o.n or 6 do
				local a, d = i / (o.n or 6) * 6.28 + r(-0.4, 0.4), size * r(0.36, 0.56)
				local w = size * r(0.18, 0.46)
				patch(x + math.cos(a) * d, z + math.sin(a) * d * 0.8, w, w * r(0.6, 1), mat, kit.pick(cols), { t = o.t and o.t * 0.7 or 0.42, dy = o.dy })
			end
		end
	end

	-- ───────── the farm: one straight line of fire through all of it ─────────
	local house = land.at(-37, 193, -62, -0.3)
	kit:prop("farmhouse_burnt", house, nil, 1)
	for _, w in { { 0, -8, 9, 5, -7.4 }, { 0, 8, 26, 6, 0 }, { -12, 0, 2.2, 9, 0, 16 }, { 12, 0, 2.2, 4, 0, 16 } } do
		if w[6] then kit:solid(house * CF(w[1], w[4] / 2, w[2]), V(w[3], w[4], w[6])) else kit:solid(house * CF(w[5], w[4] / 2, w[2]), V(w[3], w[4], 2.2)) end
	end
	kit:solid(house * CF(7, 2, -8), V(9, 4, 2.2))
	kit:light(house * CF(3, 1.6, 2), { color = "#ff7a3a", brightness = 2.2, range = 22 })
	require("./night_fire")(kit, Kit, house * CF(4, 0.2, 2.6), 0.9)
	kit:emitter(house * CF(2, 3, 1), { Texture = "rbxasset://textures/particles/smoke_main.dds", Rate = 5, Lifetime = Kit.roblox.NumberRange.new(5, 8), Speed = Kit.roblox.NumberRange.new(2, 4), Size = Kit.roblox.NumberSequence.new({ Kit.roblox.NumberSequenceKeypoint.new(0, 2), Kit.roblox.NumberSequenceKeypoint.new(1, 9) }), Transparency = Kit.roblox.NumberSequence.new({ Kit.roblox.NumberSequenceKeypoint.new(0, 0.7), Kit.roblox.NumberSequenceKeypoint.new(1, 1) }), Color = Kit.roblox.ColorSequence.new(Kit.hex("#2b2728")) }, V(6, 1, 6))
	-- the line: from the house over the cart and away up the field, ash in the middle, singed at the edges
	local ax, az, bx, bz = -46, 214, 27, 148
	for i = 0, 15 do
		local k = i / 15
		local x, z = Land.lerp(ax, bx, k), Land.lerp(az, bz, k)
		if outside(x, z) < -1 then
			splat(x + r(-1, 1), z + r(-1, 1), r(7, 9), "Ground", { "#1d1917", "#241e1b", "#2b2320", "#38302a" }, { n = 5 })
			if i % 3 == 1 then
				kit:light(land.at(x, z, 0, 1), { color = "#ff6a2c", brightness = 1.8, range = 15 })
				for _ = 1, 6 do kit:box(land.lean(x + r(-3, 3), z + r(-3, 3), r(0, 360), 1, 0.03), V(r(0.3, 1.1), 0.12, r(0.2, 0.4)), "Neon", kit.pick({ "#ff6a24", "#c93a14" }), { collide = false, shadow = false }) end
			end
			if i % 2 == 0 then kit:prop("rock_c", land.at(x + r(-3, 3), z + r(-3, 3), r(0, 360), -0.1), { colors = { rock = "#2c2725" } }, r(0.6, 1)) end
		end
	end
	local cart = land.at(-9, 178, 24)
	kit:prop("farm_cart_burnt", cart, nil, 1)
	solid(cart, 8, 4, 4.6)
	land.mark("Cart", -9, 173.5, -9, 150)
	local tr = land.at(16, 186, -28)
	kit:prop("pump_trough", tr, nil, 1)
	kit:solid(tr * CF(1.6, 1, 0), V(8, 2, 3.1))
	land.mark("Trough", 15.5, 182.6, 14, 150)
	-- the pen: hurdles on three sides, half of them flat, and the flock in the corner that is furthest from the mountain
	local px, pz = 40, 199
	land.mark("Pen", px, pz, px, 260)
	for i = 0, 9 do
		local a = math.rad(-32 + i * 27)
		local x, z = px + math.cos(a) * 12.5, pz + math.sin(a) * 11
		if outside(x, z) < 2 then
			local down = i == 0 or i == 8
			local cf = land.face(x, z, px, pz) * (down and A(82, 0, r(-6, 6)) or A(r(-6, 4), r(-5, 5), r(-3, 3)))
			kit:prop("hurdle", cf, nil, 0.92)
			if not down then kit:solid(cf * CF(0, 1.8, 0), V(6.4, 4, 0.6)) end
		end
	end
	splat(px, pz, 13, "Ground", { "#54452f", "#5e4d33", "#493c2b" }, { n = 9 }) -- trodden to mud, with straw in it
	for _ = 1, 16 do kit:prop("grass_tuft", land.at(px + r(-9, 9), pz + r(-8, 8), r(0, 360), -0.5), { colors = { leaf = kit.pick({ "#a58d4c", "#8d7a45" }) } }, r(0.5, 0.9)) end
	Set.lanternPole(kit, land.at(px - 13, pz - 6, 120), { brightness = 2 })
	Set.lanternPole(kit, land.at(9.5, 189, -30), { brightness = 1.8 })
	Set.prop(kit, "scarecrow", land.at(21, 160, 190), 1)
	Set.prop(kit, "axe", land.at(-20, 199, 40, 1.4) * A(28, 0, 160), 1)
	for _, p in { { -20, 201, 1.1 }, { 4, 201, 0.9 } } do kit:prop("stump", land.at(p[1], p[2], r(0, 360), -0.1), nil, p[3]) end
	for _, p in { { -28, 176, 1 }, { 24, 148, 1.15 }, { -52, 178, 0.9 }, { 52, 172, 1.05 }, { -30, 150, 0.8 }, { 58, 190, 0.85 } } do
		if outside(p[1], p[2]) < 3 then
			local cf = land.at(p[1], p[2], r(0, 360), -0.3)
			kit:prop(if math.abs(p[1]) > 40 then "bare_mid" else "oak_bare", cf, { colors = { bark = "#3b3532", moss = "#2c2725", leaf = "#2b221e", leaf2 = "#2b221e" } }, p[3] * 0.62) -- a real tree, burnt: bark gone to charcoal, a few curled leaves
			Set.trunk(kit, cf, 1.8 * p[3], 14)
		end
	end
	local farm = function(x, z) return outside(x, z) < -3 and near(x, z) > 6 and ((x - px) ^ 2 + (z - pz) ^ 2) > 180 and ((x + 37) ^ 2 + (z - 193) ^ 2) > 300 and ((x + 9) ^ 2 + (z - 178) ^ 2) > 60 and ((x - 16) ^ 2 + (z - 186) ^ 2) > 60 end
	Set.scatter(kit, land, { n = 34, x0 = -68, x1 = 68, z0 = 138, z1 = 238, gap = 6, region = farm, list = { { "grass_tuft", 0.8, 1.4, colors = { leaf = "#7d7443" } }, { "grass_tuft", 0.7, 1.2 }, { "rock_a", 0.6, 1.5 }, { "rock_b", 0.7, 1.6 }, { "bush_a", 0.6, 0.9, colors = { leaf = "#5d4c30" } }, { "stump", 0.7, 1 } } })
	Set.trail(kit, land, at, M.len, { from = 0.03, to = 0.2, step = 5, w = 6, mat = "Ground", colors = { "#54473a", "#5a4c3c", "#4f4337" } })

	-- ───────── the pass: snow over slate, pines that stop where the wind starts ─────────
	local pass = function(x, z) return z > 14 and z < 134 and outside(x, z) < -1 and near(x, z) > 5.4 end
	Set.scatter(kit, land, { n = 26, x0 = -44, x1 = 44, z0 = 12, z1 = 132, gap = 6, region = pass, list = { { "rock_a", 0.8, 1.8 }, { "rock_b", 0.8, 1.7 }, { "tree_pine", 0.22, 0.4 }, { "boulder", 0.3, 0.5, solid = V(6, 6, 6) } } })
	Set.scatter(kit, land, { n = 24, x0 = -62, x1 = 62, z0 = 26, z1 = 142, gap = 9, region = function(x, z) local e = outside(x, z) return e > 6 and e < 24 end, list = { { "tree_pine", 0.5, 0.95 }, { "tree_pine", 0.6, 1 }, { "cliff_chunk_a", 0.7, 1.2, sink = 5 }, { "tree_dead", 0.6, 0.9 } } })
	for i = 1, 16 do -- drifts
		local x, z, _, tx, tz = at(0.22 + i / 16 * 0.36)
		local s = i % 2 == 0 and 1 or -1
		local w = r(5.5, 7.5)
		if z > 26 then splat(x - tz * s * w, z + tx * s * w, r(5, 7), "Snow", { "#c9d7ea", "#bccbe0", "#d2deee" }, { t = r(0.7, 1.1), n = 7 }) end -- no snow under the cave's roof
	end
	for i, t in { 0.27, 0.39, 0.52 } do -- somebody marked the way, long ago
		local x, z, _, tx, tz = at(t)
		local cf = land.at(x - tz * 7, z + tx * 7, r(0, 360), -0.6)
		kit:prop("standing_stone", cf * CF(0, -1.9, 0), nil, 0.95) -- its foot in the snow: the slope fell away under it and the cut end showed (1 Jan)
		solid(cf, 2.6, 8, 1.8)
		kit:light(cf * CF(0, 3, -2.4), { color = "#9ab8ff", brightness = 0.7, range = 13 })
		if i == 2 then kit:prop("bones_pile", land.at(x + tz * 7, z - tx * 7, 40), nil, 0.9) end
	end

	-- ───────── the cave: crystals, dripping teeth above and below ─────────
	for i = 0, 6 do
		local z = 7 - i * 11.4
		local x = at(select(3, near(0, z)))
		kit:box(CF(O + V(x, M.FLOOR + 28 + r(-1, 1.5), z)), V(50, 15, 16), "Slate", "#4b5068", { tilt = 5, vary = 0.08 })
		for k = -1, 1, 2 do
			kit:prop("cliff_chunk_b", CF(O + V(x + k * 9.5, M.FLOOR + 20.5, z + r(-3, 3))) * A(180 + r(-10, 10), r(0, 360), r(-9, 9)), { colors = { rock = "#575c74", moss = "#575c74" } }, r(0.8, 1.05))
			kit:prop("stalagmites", CF(O + V(x + k * r(1, 6), M.FLOOR + 21.5, z + k * 3)) * A(180, r(0, 360), 0), nil, r(0.55, 1))
			if (i + k) % 2 == 0 then
				local cf = land.at(x + k * 9.2, z + r(-3, 3), r(0, 360), -0.4)
				kit:prop("stalagmites", cf, nil, r(0.6, 0.95))
			else
				local cf = land.at(x + k * 7.3, z + r(-2, 2), r(0, 360), -0.3)
				kit:prop(k > 0 and "night_ice_a" or "night_ice_b", cf, nil, r(0.9, 1.5))
				if i % 2 == 0 then kit:light(cf * CF(-k * 1.5, 3, 0), { color = "#6fd0e6", brightness = 3, range = 22 }) end
				kit:prop(if i % 2 == 0 then "night_wet_a" else "night_wet_b", land.lean(x + k * 4.6, z + r(-2, 2), r(0, 360), 1, 0.09), nil, r(0.7, 1.05)) -- it drips there, and the water takes their light
			end
		end
	end
	-- its floor: what has come down from the roof, big against the walls, grit in the middle where one walks
	for i = 1, 64 do
		local z = r(-62, 10)
		local x = at(select(3, near(0, z)))
		local side = if i % 2 == 0 then 1 else -1
		local off = if i % 4 == 0 then r(1, 5) else r(5, 12.5)
		kit:prop(if i % 3 == 0 then "rock_b" else "rock_a", land.lean(x + side * off, z, r(0, 360), 0.8, -0.1), { colors = { rock = "#575c74", moss = "#575c74" } }, if off < 5 then r(0.1, 0.2) else r(0.25, 0.85))
	end
	for i = 0, 3 do
		local z = -4 - i * 16
		local x = at(select(3, near(0, z)))
		kit:prop("night_scorch_c", land.lean(x + r(-3, 3), z, r(0, 360), 1, 0.05), nil, r(0.75, 1)) -- cracked like a dried pan
	end
	land.mark("Look", 0, -61, 0, M.AZ)
	for _, s in { -1, 1 } do -- the far mouth: two crags like door posts, icicles over it
		local cf = CF(O + V(s * 15.5, M.FLOOR - 2, -70)) * A(0, s * 40, s * 4)
		kit:prop("crag_a", cf, nil, 1.35)
		kit:solid(cf * CF(0, 12, 0), V(9, 26, 8))
	end
	-- the brow of the cave: fallen crags wedged across it, two deep, so that the roof has no straight edge anywhere
	for i = -3, 3 do
		local x = i * 8.6 + r(-1.5, 1.5)
		kit:prop("cliff_chunk_b", CF(O + V(x, M.FLOOR + 26 + math.abs(i) * -0.8 + r(-1, 1), -69.5 + r(-1, 1))) * A(180 + r(-14, 14), r(0, 360), r(-12, 12)), { colors = { rock = "#5f6272", moss = "#5f6272" } }, r(1.15, 1.45))
		kit:prop(i % 2 == 0 and "crag_a" or "crag_b", CF(O + V(x + 3, M.FLOOR + 29.5 + r(-1, 1.5), -64.5 + r(-1.5, 1.5))) * A(r(-8, 8), r(0, 360), r(-9, 9)), { colors = { rock = kit.pick({ "#5c585e", "#646068" }) } }, i % 2 == 0 and r(0.95, 1.25) or r(1.5, 1.9))
	end
	for i = -1, 1 do kit:prop("icicles", CF(O + V(i * 6.6, M.FLOOR + 21.4, -67.6)), nil, 1.1) end

	-- ───────── the crater ─────────
	local n = 30
	for i = 0, n - 1 do
		local a = i / n * math.pi * 2 + 0.05
		-- at the FOOT of the wall, standing on the floor: placed up on its face they hung in the air like balloons (31 Dec)
		local x, z = math.cos(a) * r(71, 74.5), M.AZ + math.sin(a) * r(71, 74.5)
		local gate, bed = math.abs(x) < 17 and z > M.AZ, math.abs(x) < 34 and z < M.AZ
		if not gate and not bed then
			local big = i % 3 ~= 0
			local cf = CF(O + V(x, M.FLOOR - (big and 2.4 or 1.6), z)) * A(r(-5, 5), r(0, 360), r(-5, 5))
			kit:prop(big and "crag_a" or "crag_b", cf, { colors = { rock = kit.pick({ "#5c585e", "#645e60", "#555660" }) } }, big and r(0.8, 1.35) or r(1.2, 1.8))
			kit:solid(CF(O + V(x, M.FLOOR + 6, z)) * A(0, math.deg(-a), 0), V(7, 14, 9))
			for k = 1, 3 do -- what has come off it, over the years
				local b, d = a + r(-0.1, 0.1), r(64, 71)
				local bx, bz = math.cos(b) * d, M.AZ + math.sin(b) * d
				if outside(bx, bz) < -1.5 then kit:prop(kit.pick({ "rock_a", "rock_b", "boulder" }), land.at(bx, bz, r(0, 360), -0.35), { colors = { rock = kit.pick({ "#5c585e", "#645e60" }) } }, k == 1 and r(0.5, 0.8) or r(0.6, 1.5)) end
			end
		end
	end
	-- the floor remembers being a volcano: cracks that still glow, set into long scorches
	for i, c in { { -58, -120, 24, 34 }, { 52, -92, 200, 30 }, { -14, -208, 100, 34 }, { 56, -186, 130, 28 }, { -62, -170, 80, 26 }, { 10, -84, 175, 20 } } do
		local x, z, a = c[1], c[2], math.rad(c[3])
		for k = 1, math.floor(c[4] / 6.2) do -- broken crust with the fire in it, a length at a time (it was an orange ribbon laid on the floor until 31 Dec)
			local nx, nz = x + math.cos(a) * 6.2, z + math.sin(a) * 6.2
			local p, q = (land.at(x, z)).Position, (land.at(nx, nz)).Position
			local mid = Kit.look((p + q) / 2, q) * A(0, 90, 0)
			kit:prop("night_fissure_" .. ({ "a", "b", "c" })[(k + i) % 3 + 1], mid * CF(0, 0.03, 0), nil, 1)
			if k % 2 == 0 then kit:light(mid * CF(0, 1.4, 0), { color = "#ff7a3a", brightness = 1.2, range = 16 }) end
			x, z, a = nx, nz, a + r(-0.4, 0.4)
		end
		if i % 2 == 1 then kit:emitter(land.at(x, z, 0, 0.6), { Texture = "rbxasset://textures/particles/smoke_main.dds", Rate = 3, Lifetime = Kit.roblox.NumberRange.new(3, 5), Speed = Kit.roblox.NumberRange.new(1.5, 3), Size = Kit.roblox.NumberSequence.new(1.5, 5), Transparency = Kit.roblox.NumberSequence.new({ Kit.roblox.NumberSequenceKeypoint.new(0, 0.8), Kit.roblox.NumberSequenceKeypoint.new(1, 1) }), Color = Kit.roblox.ColorSequence.new(Kit.hex("#8a8288")) }, V(3, 0.4, 3)) end
	end
	for i = 1, 19 do -- where he has breathed on the rock: crust split into plates, and in the worst places black glass
		local a, d = i * 2.4 + 0.5, math.sqrt((i - 0.4) / 19) * 61
		local x, z = math.cos(a) * d, M.AZ + math.sin(a) * d
		if outside(x, z) < -7 then
			kit:prop("night_scorch_" .. ({ "a", "c", "b" })[i % 3 + 1], land.at(x, z, r(0, 360), 0.02), nil, r(0.8, 1.35))
			if i % 4 == 1 then kit:prop("bones_pile", land.at(x + r(-3, 3), z + r(-3, 3), r(0, 360), -0.1), { colors = { bone = kit.pick({ "#4a423b", "#6b6156", "#332d29" }) } }, r(0.6, 1)) end
		end
	end
	for i = 1, 13 do -- scorches and ash break up the floor
		local a, d = i * 2.4, math.sqrt(i / 13) * 60
		splat(math.cos(a) * d, M.AZ + math.sin(a) * d, r(8, 14), kit.pick({ "Basalt", "Slate" }), { "#4a4244", "#524847", "#443c3f", "#594e4b" }, { n = 7 })
	end
	-- cinders and grit lie in drifts, thickest where the fight begins; what he has eaten lies about, blackened
	local G, laid = require("./ground"), 0
	G.cover(kit, land, { x0 = -66, x1 = 66, z0 = M.AZ - 66, z1 = -70, gap = 8.2, focus = { { 0, M.AZ, 74 } }, kind = function(x, z)
		if laid < 58 and Land.fbm(x, z, 15, 9) > -0.02 and outside(x, z) < -4 then
			laid += 1
			local g = G.piece(kit, land, kit.pick({ "floor_path_a", "floor_path_b", "floor_path_c" }), x, z, r(0, 360), r(0.95, 1.12), r(-0.03, 0.02))
			for _, p in g:GetChildren() do if p:IsA("BasePart") then p.Color = Kit.hex(kit.pick({ "#8a8280", "#968d88", "#a3978f" })) end end -- burnt with everything else
		end
		return nil
	end })
	for i = 1, 11 do
		local a, d = i * 2.1 + 0.4, 22 + (i * 37 % 34)
		kit:prop("bones_pile", land.at(math.cos(a) * d, M.AZ + math.sin(a) * d, i * 77, -0.12), { colors = { bone = "#5f554c" } }, 0.7 + (i % 4) * 0.22)
	end
	for i = 1, 24 do -- a causeway: the same columns, worn down to paving
		local a, d = i / 24 * 6.28, i % 3 == 0 and r(34, 46) or r(56, 70)
		local x, z = math.cos(a) * d, M.AZ + math.sin(a) * d
		if math.abs(x) > 14 or z < M.AZ then Set.prop(kit, "crag_b", land.at(x, z, r(0, 360), i % 3 == 0 and -0.75 or -0.5), V(r(0.8, 1.2), 0.085, r(0.8, 1.2)), { rock = kit.pick({ "#5a5254", "#4d474b", "#645957" }), snow = kit.pick({ "#675d5c", "#5c5355", "#726662" }) }) end
	end
	for i = 1, 12 do
		local a = i / 12 * 6.28 + 0.2
		splat(math.cos(a) * 70, M.AZ + math.sin(a) * 70, r(6, 9), "Snow", { "#a9b7cd", "#9dabc4", "#b6c3d6" }, { t = r(0.6, 0.9), n = 7 })
	end
	for _, s in { -1, 1 } do Set.lanternPole(kit, land.at(s * 37, -88, s * 90 + 90), { brightness = 2.2, range = 30 }) end -- somebody has kept the ballistas in order
	local ribs = land.at(60, -150, 8, -0.4)
	kit:prop("ribs_great", ribs, nil, 1)
	kit:solid(ribs * CF(0, 11, 2), V(2, 3, 22))
	Set.scatter(kit, land, { n = 26, x0 = -70, x1 = 70, z0 = -218, z1 = -80, gap = 8, keep = { { 0, M.AZ, 34 }, { -30, -90, 9 }, { 30, -90, 9 }, { 60, -150, 14 } }, region = function(x, z) return outside(x, z) < -3 and math.sqrt(x * x + (z - M.AZ) ^ 2) > 40 end, list = { { "rock_a", 0.7, 1.7, colors = { rock = "#4d474a" } }, { "rock_b", 0.7, 1.8, colors = { rock = "#57504f" } }, { "bones_pile", 0.6, 1 }, { "rock_c", 0.7, 1.4, colors = { rock = "#3d383b" } } } })
	for i, p in { { -42, -128 }, { 44, -142 }, { -30, -186 }, { 27, -186 } } do -- which toy stands here depends on who lives here
		land.mark("Butt" .. i, p[1], p[2], 0, M.AZ)
		land.mark("Rod" .. i, p[1], p[2], 0, M.AZ)
		splat(p[1], p[2], 6, "Slate", { "#6b6266", "#5e565b" }, { n = 6 })
	end

	-- ───────── the lair: nine hundred years of things that shone ─────────
	for _, p in { { 0, -262, 0, 2 }, { -21, -252, 70, 1.5 }, { 21, -251, 200, 1.6 }, { -31, -238, 120, 1.05 }, { 31, -236, 30, 1.1 }, { 9, -256, 140, 1.4 } } do
		kit:prop("treasure_pile", land.at(p[1], p[2], p[3], -0.25), nil, p[4])
	end
	for _, p in { { -34, -226, 20, "church_bell", 0.7, 14 }, { 33, -225, 200, "statue_angel", 0.9, -9 }, { -12, -259, 10, "cross_stone", 0.9, 12 }, { 26, -243, 70, "lamp_post", 0.8, 30 }, { -26, -245, 160, "clock_wall", 1.6, 50 } } do
		kit:prop(p[4], land.at(p[1], p[2], p[3], -0.4) * A(p[6], 0, p[6] / 2), nil, p[5])
	end
	for _, s in { -1, 1 } do
		for i = 0, 3 do
			local a = math.rad(62 - i * 34)
			local cf = land.at(s * (math.cos(a) * 37), -234 - math.sin(a) * 30 + 22, r(0, 360), -2)
			if outside(s * (math.cos(a) * 37), -234 - math.sin(a) * 30 + 22) > -4 then kit:prop("crag_a", cf, nil, r(1.1, 1.5)) end
		end
		kit:light(land.at(s * 16, -250, 0, 6), { color = "#ffb566", brightness = 2.2, range = 34 })
	end
	for i = 1, 4 do local a = i * 1.57 + 0.6 kit:light(CF(O + V(math.cos(a) * 44, M.FLOOR + 26, M.AZ + math.sin(a) * 44)), { color = "#8fa4e0", brightness = 0.9, range = 58 }) end -- moonlight in the bowl
	for i = -3, 3 do -- the back wall of the lair, out of the reach of anybody's head
		kit:prop("crag_a", CF(O + V(i * 15, M.FLOOR - 2, -277 + math.abs(i) * 5.5)) * A(0, i * 47, 0), nil, r(1.8, 2.5))
	end
	kit:light(land.at(0, -214, 0, 12), { color = "#ffa050", brightness = 1.2, range = 40 })
end
