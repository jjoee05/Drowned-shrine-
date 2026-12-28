--!nocheck
-- THE LAST EMBER (blockout): a storm-lashed cove; a zigzag of ledges, ladders and plank bridges climbs the cliff (−Z side) from the shingle at y=3 to the
-- nest at y≈258. Gusts blow along X and off the wall (+Z). Shelter1-6 are alcoves out of the wind.
return function(Kit)
	local Land, Set = require("./lib/wild_land"), require("./lib/wild_set")
	local kit = Kit.new("Area_cliffs", 61)
	local V, CF, A, look = Kit.V, Kit.CF, Kit.A, Kit.look
	local O = Kit.offset("Area_cliffs")
	local ss, fbm, lerp = Land.ss, Land.fbm, Land.lerp
	local TOP = 256
	-- the route on the wall: {x, y, how you get there from the previous one}
	local R = {
		{ -22, 3 }, { 42, 24, "rock" }, { 42, 42, "ladder" }, { -8, 58, "rock" }, { -28, 60, "bridge" }, { -46, 64, "rock" }, { -46, 82, "ladder" },
		{ 10, 104, "timber" }, { 10, 124, "ladder" }, { 48, 138, "rock" }, { 48, 154, "ladder" }, { -12, 178, "timber" }, { -32, 180, "bridge" }, { -50, 186, "rock" },
		{ -50, 204, "ladder" }, { -4, 222, "rock" }, { -4, 238, "ladder" }, { 30, 256, "rock" },
	}
	-- smooth face of the wall: z of the surface at (x, y)
	local function face(x, y) return -0.3 * y + 66 * ss(56, 118, math.abs(x)) - 6 * ss(60, 0, math.abs(x)) end
	local function rough(x, y)
		local z = face(x, y) + 5 * Land.n(x, y, 26, 3) + 2.4 * Land.n(x, y, 11, 8)
		for i = 2, #R do -- hollow the wall behind every ledge so that there is room to walk
			local a, b = R[i - 1], R[i]
			if b[3] ~= "ladder" then
				local t = math.clamp((x - a[1]) / (b[1] - a[1]), 0, 1)
				local ly = a[2] + (b[2] - a[2]) * t
				local dx = math.abs(x - (a[1] + (b[1] - a[1]) * t))
				local m = ss(12, 5, dx) * ss(-7, -1, y - ly) * ss(16, 9, y - ly)
				z = lerp(z, math.min(z, face(x, ly) - 3.2), m)
			end
		end
		return z
	end
	local function crest(x) return TOP + 2 - ss(58, 100, math.abs(x)) * (70 + 24 * Land.n(x, 0, 22, 9)) end
	local xs, vs = Land.lines(-130, 130, 14), {}
	for i = 0, 21 do vs[i + 1] = i / 21 end
	Land.sheet(kit, O, #xs, #vs, function(i, j)
		local x = xs[i] + (i > 1 and i < #xs and kit.r(-3, 3) or 0)
		local y = -8 + (crest(x) + 8) * vs[j] + (j > 1 and j < #vs and kit.r(-2.6, 2.6) or 0)
		return V(x, y, rough(x, y))
	end, V(0, 0, 1), 3, function(m, n)
		local k = fbm(m.X, m.Y * 2.2, 40, 6)
		if n.Y > 0.62 then return "Grass", Land.mix("#6a7a5a", "#7c8468", 0.5 + k) end
		return "Slate", Land.mix("#5e6472", "#858a92", 0.45 + k)
	end)
	-- shingle beach and sea bed
	local beach = Land.new(kit, O, {
		xs = Land.lines(-130, 130, 20, -60, 60, 15), zs = Land.lines(-22, 140, 15), jit = 0.2,
		h = function(x, z) return lerp(3.4, -5, ss(26, 72, z + 6 * fbm(x, z, 30, 2))) + 0.8 * fbm(x, z, 18, 1) + 5 * ss(50, 110, math.abs(x)) end,
		paint = function(x, y, z, up)
			local n = fbm(x, z, 20, 4)
			if y < 0.6 then return "Sand", Land.mix("#6f7478", "#5f686e", 0.5 + n) end
			return "Pebble", Land.mix("#8a8a86", "#75797c", 0.5 + n)
		end,
	})
	kit:box(CF(O + V(0, -0.1, 340)), V(1200, 0.4, 760), "Glass", "#2c4a5c", { trans = 0.18, refl = 0.2, collide = false, shadow = false, name = "Sea" })
	-- summit plateau
	local NEST = { 0, -118 }
	local summit = Land.new(kit, O, {
		xs = Land.lines(-72, 72, 14.4), zs = Land.lines(-176, -72, 13), jit = 0.18, thick = 3,
		h = function(x, z)
			local r = math.sqrt((x / 1.15) ^ 2 + (z - NEST[2]) ^ 2)
			return TOP + 1.4 * fbm(x, z, 24, 2) * ss(10, 24, r) + 3 * ss(18, 9, r) + 16 * ss(40, 58, math.sqrt(x * x + math.min(0, z - NEST[2]) ^ 2)) * (0.7 + 0.5 * Land.n(x, z, 17, 4)) * ss(-80, -96, z)
		end,
		paint = function(x, y, z, up)
			local n = fbm(x, z, 20, 4)
			if up < 0.75 then return "Slate", Land.mix("#6a707c", "#8a8f96", 0.5 + n) end
			return n > 0.05 and "Grass" or "Slate", n > 0.05 and "#7a8468" or "#7d828a"
		end,
	})
	local function pt(x, y, out) return O + V(x, y, face(x, y) + (out or 0)) end
	for i = 2, #R do
		local a, b, kind = R[i - 1], R[i], R[i][3]
		if kind == "ladder" then
			Set.ladder(kit, CF(O + V(a[1], a[2], face(b[1], b[2]) + 6.4)) * A(0, 180, 0), b[2] - a[2] + 0.2)
		else
			local dir = b[1] > a[1] and 1 or -1
			local x0, x1 = a[1] - dir * 4, b[1] + dir * 4
			local n = math.max(2, math.floor(math.abs(x1 - x0) / 8))
			local function q(t)
				local x = x0 + (x1 - x0) * t
				local u = math.clamp((x - a[1]) / (b[1] - a[1]), 0, 1)
				return pt(x, a[2] + (b[2] - a[2]) * u, 0)
			end
			for k = 1, n do
				local p0, p1 = q((k - 1) / n), q(k / n)
				local cf = look((p0 + p1) / 2, p1)
				local ln = (p1 - p0).Magnitude + 1.2
				-- facing along the ledge, the sea is on the right when climbing towards +X... offset outwards by dir
				if kind == "bridge" then kit:box(cf * CF(dir * 1.5, -0.4, 0), V(5.4, 0.7, ln), "WoodPlanks", "#7d6448", { tilt = 0.8, vary = 0.1 })
				elseif kind == "timber" then kit:box(cf * CF(dir * -0.5, -0.5, 0), V(12, 0.8, ln), "WoodPlanks", "#86694b", { tilt = 0.8, vary = 0.1 })
				else kit:box(cf * CF(dir * -2, -1.7 + kit.r(-0.08, 0.08), 0), V(16 + kit.r(-1, 1.4), 3.4, ln), "Slate", "#7a7f88", { tilt = 1.1, vary = 0.06 }) end
			end
		end
	end
	local function mk(name, x, y, tx, ty, out)
		out = out or 2.5
		local p, q = pt(x, y, out), pt(tx, ty, out)
		if (p - q).Magnitude < 2 or tx == x then q = p + V(0, 0, -5) end
		return kit:marker(name, look(p, V(q.X, p.Y, q.Z)))
	end
	for i, k in { 2, 3, 4, 6, 7, 8, 9, 10, 12, 14, 16, 18 } do
		local n = R[k + 1] or R[k]
		mk("Climb" .. i, R[k][1], R[k][2], n[1], n[2])
	end
	for i, k in { 2, 6, 8, 10, 14, 16 } do
		local s = R[k][1] > 0 and 1 or -1
		local p = pt(R[k][1] + s * 3, R[k][2], -1)
		kit:marker("Shelter" .. i, look(p, p + V(0, 0, 10)))
		-- a lean-to of two leaning slabs and a lintel with a storm lantern
		for _, e in { -1, 1 } do kit:prop("cliff_chunk_a", CF(p + V(e * 6.2, -1, -1)) * A(0, kit.r(0, 360), 0), nil, 0.55) end
		kit:prop("cliff_chunk_b", CF(p + V(0, 8.2, -2)) * A(0, kit.r(-20, 20), 0), nil, 0.7)
		Set.lantern(kit, CF(p + V(s * 2.6, 8.4, 0.6)), { range = 22 })
	end
	summit.mark("Nest", NEST[1], NEST[2], 0, -60)
	kit:prop("nest", summit.at(NEST[1], NEST[2], 0, -0.3), nil, 1)
	summit.mark("Top", 14, -92, NEST[1], NEST[2])
	beach.mark("Exit", 12, 34, 0, 0)
	kit:marker("Catch", beach.face(0, 24, -22, 0))
	for i = 1, 4 do beach.mark("Arrive" .. i, ({ 2, 6, -2, 9 })[i], ({ 28, 29, 31, 26 })[i], -16, 0) end
	for i, p in { { -48, 22 }, { 34, 16 }, { -34, 8 } } do beach.mark("Forage" .. i, p[1], p[2], 0, 30) end
	for i, p in { { -14, 57.6 }, { 0, 100.2 }, { 30, 131.4 }, { -38, 181.8 } } do local q = pt(p[1], p[2], 2.5) kit:marker("Forage" .. (i + 3), look(q, q + V(0, 0, 9))) end
	summit.mark("Forage8", -26, -104, 0, -118)
	Set.lanternPole(kit, beach.at(12, 34, 200), { shadow = true })
	Set.prop(kit, "boat", beach.at(-26, 40, 60, -0.2) * A(0, 0, 14), 1)
	Set.scatter(kit, beach, { n = 26, x0 = -70, x1 = 70, z0 = 2, z1 = 70, gap = 5, keep = { { 0, 28, 14 }, { -20, 6, 12 } }, list = { { "rock_a", 0.8, 2 }, { "rock_b", 0.8, 2 }, { "boulder", 0.5, 1 }, { "log", 0.6, 0.9 } } })
	Set.scatter(kit, summit, { n = 16, x0 = -44, x1 = 44, z0 = -160, z1 = -84, gap = 7, keep = { { 0, -118, 19 }, { 28, -80, 12 } }, list = { { "boulder", 0.5, 1 }, { "rock_a", 1, 2 }, { "tree_twisted", 0.5, 0.8 } } })
	Set.wall(kit, O, { { -76, 0 }, { -76, 74 }, { 76, 74 }, { 76, 0 } }, -12, 60, 4)
	Set.wall(kit, O, { { -58, -70 }, { -58, -165 }, { 58, -165 }, { 58, -70 } }, 240, 320, 4)
	return Set.finish(kit, "Area_cliffs")
end
