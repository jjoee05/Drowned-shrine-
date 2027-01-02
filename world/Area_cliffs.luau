--!nocheck
-- THE LAST EMBER : a storm-lashed cove; a zigzag of ledges, ladders and plank bridges climbs the cliff (−Z side) from the shingle at y=3 to the
-- nest at y≈258. Gusts blow along X and off the wall (+Z). Shelter1-6 are alcoves out of the wind.
return function(Kit)
	local Land, Set = require("./lib/wild_land"), require("./lib/wild_set")
	local kit = Kit.new("Area_cliffs", 61)
	local V, CF, A, look = Kit.V, Kit.CF, Kit.A, Kit.look
	local O = Kit.offset("Area_cliffs")
	require("./lib/ground").real(kit, O, function(x, z) return 12 end) -- photographed ground, real plants, rocks and trees
	local ss, fbm, lerp = Land.ss, Land.fbm, Land.lerp
	local TOP = 256
	local r = kit.r
	-- the route on the wall: {x, y, how you get there from the previous one}
	local R = {
		{ -22, 3 }, { 42, 24, "rock" }, { 42, 42, "ladder" }, { -8, 58, "rock" }, { -28, 60, "bridge" }, { -46, 64, "rock" }, { -46, 82, "ladder" },
		{ 10, 104, "timber" }, { 10, 124, "ladder" }, { 48, 138, "rock" }, { 48, 154, "ladder" }, { -12, 178, "timber" }, { -32, 180, "bridge" }, { -50, 186, "rock" },
		{ -50, 204, "ladder" }, { -4, 222, "rock" }, { -4, 238, "ladder" }, { 30, 256, "rock" },
	}
	-- smooth face of the wall: z of the surface at (x, y)
	local function face(x, y) return -0.3 * y + 66 * ss(56, 118, math.abs(x)) - 6 * ss(60, 0, math.abs(x)) end
	local function clear(x, y) -- how far from the way up
		local best = 1e9
		for i = 2, #R do
			local a, b = R[i - 1], R[i]
			local dx, dy = b[1] - a[1], b[2] - a[2]
			local t = math.clamp(((x - a[1]) * dx + (y - a[2]) * dy) / math.max(1, dx * dx + dy * dy), 0, 1)
			best = math.min(best, math.sqrt((x - a[1] - dx * t) ^ 2 + (y - a[2] - dy * t) ^ 2))
		end
		return best
	end
	-- ribs and gullies, tall and leaning, with a shelf broken across them here and there: a cliff the sea has been at, not a curtain. Smooth where the way goes
	local function ribs(x, y)
		local w = x + y * 0.16 + 9 * Land.n(x, y, 60, 14)
		local k = 1 - math.abs(2 * ((w / 31) % 1) - 1)
		return (13 * k * k - 4 + 5 * Land.n(x * 1.6, y * 0.35, 20, 15) - 4 * ss(0.5, 0.95, math.abs(2 * ((y / 47 + 0.3 * Land.n(x, 0, 40, 16)) % 1) - 1))) * ss(13, 30, clear(x, y))
	end
	local function rough(x, y)
		local z = face(x, y) + 5 * Land.n(x, y, 26, 3) + 2.4 * Land.n(x, y, 11, 8) + ribs(x, y)
		for i = 2, #R do -- hollow the wall behind every ledge so that there is room to walk
			local a, b = R[i - 1], R[i]
			if b[3] ~= "ladder" then
				local t = math.clamp((x - a[1]) / (b[1] - a[1]), 0, 1)
				local ly = a[2] + (b[2] - a[2]) * t
				local dx = math.abs(x - (a[1] + (b[1] - a[1]) * t))
				local last = i == #R -- the last ledge comes up through the edge of the plateau, open to the sky
				local m = ss(12, 5, dx) * ss(-7, -1, y - ly) * (if last then 1 else ss(16, 9, y - ly))
				z = lerp(z, math.min(z, face(x, ly) - (if last then 6 else 3.2)), m)
			end
		end
		for _, k in { 2, 6, 8, 10, 14, 16 } do -- and scoop it out where a shelter is
			local sx, sy = R[k][1] + (if R[k][1] > 0 then 3 else -3), R[k][2]
			local m = ss(12, 6, math.abs(x - sx)) * ss(-8, -2, y - sy) * ss(19, 12, y - sy)
			z = lerp(z, math.min(z, face(x, sy) - 6.5), m)
		end
		return z
	end
	local function crest(x) return TOP + 2 - ss(58, 100, math.abs(x)) * (70 + 24 * Land.n(x, 0, 22, 9)) - 2.6 * ss(9, 20, x) * ss(66, 48, x) end
	local xs, vs = Land.lines(-130, 130, 14), {}
	for i = 0, 21 do vs[i + 1] = i / 21 end
	Land.sheet(kit, O, #xs, #vs, function(i, j)
		local x = xs[i] + (i > 1 and i < #xs and kit.r(-2, 2) or 0)
		local y = -8 + (crest(x) + 8) * vs[j] + (j > 1 and j < #vs and kit.r(-2.6, 2.6) or 0)
		return V(x, y, rough(x, y))
	end, V(0, 0, 1), 3, function(m, n)
		local k = fbm(m.X, m.Y * 2.2, 40, 6)
		if n.Y > 0.62 then return "Grass", Land.mix("#6a7a5a", "#7c8468", 0.5 + k) end
		-- water has run down it for ever: long black streaks, and between them bands where the rock is bare and pale
		local wet = ss(0.02, 0.34, Land.n(m.X * 1.5 + m.Y * 0.1, m.Y * 0.16, 15, 21))
		local pale = ss(0.05, 0.4, Land.n(m.X * 0.5, m.Y + m.X * 0.22, 17, 22))
		local green = Land.n(m.X * 0.9, m.Y * 1.7, 19, 23)
		if green > 0.34 and wet < 0.4 and clear(m.X, m.Y) > 16 then return "Grass", Land.mix("#a3b08a", "#c2c6a6", 0.5 + k) end -- thrift and hanging grass, where it can hold on
		return "Slate", Land.mix("#5e6472", "#858a92", 0.45 + k):Lerp(Kit.hex("#c3c8cf"), 0.6 * pale):Lerp(Kit.hex("#1c2028"), 0.8 * wet)
	end)
	-- shingle beach and sea bed
	local beach = Land.new(kit, O, {
		xs = Land.lines(-130, 130, 20, -60, 60, 15), zs = Land.lines(-22, 140, 15), jit = 0.2,
		h = function(x, z) return lerp(3.4, -5, ss(26, 72, z + 6 * fbm(x, z, 30, 2))) + 0.8 * fbm(x, z, 18, 1) + 5 * ss(50, 110, math.abs(x)) end,
		paint = function(x, y, z, up)
			local n = fbm(x, z, 20, 4)
			if y < 0.6 then return "Mud", Land.mix("#8d9296", "#7d868c", 0.5 + n), { skin = "shingle" } end
			return "Ground", Land.mix("#fffdf6", "#e6e8ea", 0.5 + n), { skin = "shingle" }
		end,
	})
	kit:box(CF(O + V(0, -1.5, 86)), V(2040, 0.4, 252), "Glass", "#16303a", { trans = 0.1, refl = 0.16, collide = false, shadow = false, name = "Sea" }) -- under the swells the flat water lies lower, or it would fill their troughs
	for _, q in { { 0, 1201, 2040, 1998 }, { -2040, 1100, 2040, 2040 }, { 2040, 1100, 2040, 2040 }, { -585, 120, 870, 170 }, { 585, 120, 870, 170 } } do -- and round them the open sea, in the colour the swells end in: from up the cliff they lay in it like a dark mat
		kit:box(CF(O + V(q[1], -0.1, q[2])), V(q[3], 0.4, q[4]), "SmoothPlastic", "#323e40", { refl = 0.1, collide = false, shadow = false, name = "Sea" })
	end
	kit:group("Surf", function() kit:prop("night_sea", CF(O + V(0, 0.12, 34))) end) -- swells and breakers over it, as far out as anybody can tell them apart
	-- summit plateau
	local NEST = { 0, -118 }
	local summit = Land.new(kit, O, {
		xs = Land.lines(-72, 72, 14.4), zs = Land.lines(-176, -72, 13), jit = 0.18, thick = 3,
		snap = function(x, z) if z > -74 and x > -20 and x < 36 then return x, if x > 20 then -80 else -84.5 end return x, z end,
		h = function(x, z)
			local d = math.sqrt((x / 1.15) ^ 2 + (z - NEST[2]) ^ 2)
			return TOP + 1.4 * fbm(x, z, 24, 2) * ss(10, 24, d) + 3 * ss(18, 9, d) + 16 * ss(40, 58, math.sqrt(x * x + math.min(0, z - NEST[2]) ^ 2)) * (0.7 + 0.5 * Land.n(x, z, 17, 4)) * ss(-80, -96, z)
		end,
		paint = function(x, y, z, up)
			local n = fbm(x, z, 20, 4)
			if up < 0.75 then return "Slate", Land.mix("#6a707c", "#8a8f96", 0.5 + n) end
			-- round the nest the ground has burnt every few hundred years; further off thin turf holds on between the ribs of rock
			if (x / 1.15) ^ 2 + (z - NEST[2]) ^ 2 < (17 + 5 * n) ^ 2 then return "Ground", Land.mix("#b8aaa0", "#968b88", 0.5 + n), { skin = "ash" } end
			return n > -0.12 and "Grass" or "Slate", n > -0.12 and "#7a8468" or "#7d828a"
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
			if kind == "bridge" then x0 = a[1] - dir * 0.6 end
			local n = math.max(2, math.floor(math.abs(x1 - x0) / 8))
			local function walkY(x) return a[2] + (b[2] - a[2]) * math.clamp((x - a[1]) / (b[1] - a[1]), 0, 1) end
			local function q(t)
				local x = x0 + (x1 - x0) * t
				return pt(x, walkY(x), 0)
			end
			if kind == "rock" then
				-- solid underfoot (plain, unseen), and over it a skin of broken rock: worn top, ragged lip, belly running back into the wall
				for k = 1, n do
					local p0, p1 = q((k - 1) / n), q(k / n)
					kit:solid(look((p0 + p1) / 2, p1) * CF(dir * -2.4, -1.9, 0), V(15, 3.4, (p1 - p0).Magnitude + 0.8))
				end
				local m = math.ceil(math.abs(x1 - x0) / 6.6) + 1
				local lo, hi = math.min(x0, x1), math.max(x0, x1)
				Land.sheet(kit, O, m, 5, function(ii, j)
					local e = ii == 1 or ii == m
					local x = lo + (hi - lo) * (ii - 1) / (m - 1) + (if e or j < 3 then 0 else r(-1.3, 1.3))
					local y, z = walkY(x), nil
					z = face(x, y)
					local tight = math.min(math.abs(x - a[1]), math.abs(x - b[1])) < 8 -- a ladder stands against the lip here
					if j == 1 then return V(x, y + r(0, 0.25), z - 10) end
					if j == 2 then return V(x, y + r(-0.12, 0.14), z - 1 + r(-1, 1)) end
					if j == 3 then return V(x, y + r(-0.16, 0.06), z + (if tight then r(5, 5.5) else r(5, 7.4))) end
					if j == 4 then return V(x, y - r(1.8, 4), z + (if tight then r(3.8, 5.2) else r(4, 7.6))) end
					return V(x, y - r(6.5, 10), z - 5)
				end, V(0, 0.45, 0.9), 1.4, function(c, nn)
					local k = fbm(c.X, c.Y * 2, 17, 4)
					if nn.Y > 0.8 then return if k > 0.28 then "Grass" else "Slate", if k > 0.28 then Land.mix("#66735a", "#727b62", 0.5 + k) else Land.mix("#747a84", "#8d9199", 0.5 + k) end
					return "Slate", Land.mix("#565c69", "#737883", 0.5 + k)
				end)
				for _ = 1, math.floor(math.abs(x1 - x0) / 6) do -- what the weather has left on it: along the lip, and in the angle of the wall
					local x, edge = r(lo + 2, hi - 2), kit.R() < 0.6
					if math.min(math.abs(x - a[1]), math.abs(x - b[1])) > 5 then
						kit:prop(kit.pick({ "rock_a", "rock_b", "rock_c", if edge then "rock_a" else "grass_tuft" }), CF(pt(x, walkY(x), if edge then r(4.6, 5.6) else r(-2.6, -1.6)) - V(0, 0.2, 0)) * A(r(-8, 8), r(0, 360), r(-8, 8)), nil, r(0.6, 1.3))
					end
				end
			else
				local w, off = if kind == "bridge" then 5.4 else 10.5, if kind == "bridge" then 1.5 else 0.2
				local rail
				for k = 1, n do
					local p0, p1 = q((k - 1) / n), q(k / n)
					local cf, ln = look((p0 + p1) / 2, p1), (p1 - p0).Magnitude
					kit:solid(cf * CF(dir * off, -0.5, 0), V(w, 0.8, ln + 0.6))
					for _, e in { -0.34, 0.34 } do kit:box(cf * CF(dir * (off + e * w), -0.75, 0), V(0.6, 0.8, ln + 0.9), "Wood", "#4f3f30", { collide = false, vary = 0.08 }) end
					local c = math.max(3, math.floor(ln / 1.75))
					for j = 1, c do kit:box(cf * CF(dir * (off + r(-0.25, 0.25)), -0.12 + r(-0.04, 0.05), ((j - 0.5) / c - 0.5) * ln) * A(0, r(-2.5, 2.5), r(-1, 1)), V(w + r(-0.7, 0.8), 0.34, ln / c - r(0.08, 0.3)), "Wood", kit.pick({ "#7d6448", "#6d573f", "#86694b", "#70604c" }), { collide = false, vary = 0.1 }) end
					local lip = cf * CF(dir * (off + w / 2 - 0.3), 0, -ln / 2)
					local top = lip.Position + V(0, 3.1, 0)
					if k > 1 then
						kit:post(CF(lip.Position + V(0, 1, 0)) * A(r(-4, 4), 0, r(-4, 4)), 0.4, 4.4, "Wood", "#5a4632", { collide = false, vary = 0.1 })
						if kind == "timber" then Set.beam(kit, lip.Position - V(0, 0.8, 0), lip.Position - V(0, 7.5, 9.5), 0.6, 0.7, "Wood", "#4f3f30", { collide = false, vary = 0.1 }) end
						if rail then Set.rope(kit, rail, top, { d = 0.2, n = 3, sag = 0.5, color = "#8a7458" }) end
						rail = top
					end
				end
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
	for i, k in { 2, 6, 8, 10, 14, 16 } do -- where the hot air of a new fire sets you down: at the top of the ladder beside it
		local t, n = R[k + 1], R[k + 2]
		local dir = if n[1] > t[1] then 1 else -1
		mk("Lift" .. i, t[1] + dir * 6, t[2] + (n[2] - t[2]) * 6 / math.abs(n[1] - t[1]) + 0.4, n[1], n[2])
	end
	for i, k in { 2, 6, 8, 10, 14, 16 } do
		local s = R[k][1] > 0 and 1 or -1
		local p = pt(R[k][1] + s * 3, R[k][2], -1)
		kit:marker("Shelter" .. i, look(p, p + V(0, 0, 10)))
		-- a hollow in the wall: two cheeks of rock, a brow over them, and a storm lantern
		for _, e in { -1, 1 } do Set.prop(kit, "cliff_chunk_a", CF(p + V(e * 6.7, -2.4, -2)) * A(0, if e > 0 then 180 else 0, e * r(-3, 1)), V(0.52, r(0.78, 0.9), 0.95)) end
		Set.prop(kit, "cliff_chunk_b", CF(p + V(0, 8.3, -3.6)) * A(r(-6, 0), r(-8, 8), r(-5, 5)), V(0.95, 0.85, 1.05))
		Set.lantern(kit, CF(p + V(s * 2.6, 8.4, 0.6)), { range = 22 })
	end
	summit.mark("Nest", NEST[1], NEST[2], 0, -60)
	kit:prop("nest", summit.at(NEST[1], NEST[2], 0, -0.3), nil, 1)
	for i = 1, 9 do -- what other fires left: stones cracked in a ring, embers that never quite go out
		local a = i / 9 * 6.283 + 0.3
		local x, z = NEST[1] + math.cos(a) * r(11.5, 14), NEST[2] + math.sin(a) * r(10.5, 13)
		if not (x > 2 and z > -112) then kit:prop(i % 2 == 0 and "rock_b" or "rock_a", summit.at(x, z, i * 71, -0.3), { colors = { rock = "#5b5350" } }, r(0.6, 1.15)) end
	end
	for i = 1, 5 do local a = i * 1.257 kit:prop("real_embers", summit.at(NEST[1] + math.cos(a) * 9.4, NEST[2] + math.sin(a) * 9, i * 50, -0.05), nil, r(0.8, 1.2)) end
	kit:light(summit.at(NEST[1], NEST[2], 0, 5), { color = "#ff9a4a", brightness = 2.4, range = 34 })
	summit.mark("Top", 14, -92, NEST[1], NEST[2])
	beach.mark("Exit", 12, 34, 0, 0)
	kit:marker("Catch", beach.face(0, 24, -22, 0))
	for i = 1, 4 do beach.mark("Arrive" .. i, ({ 2, 6, -2, 9 })[i], ({ 28, 29, 31, 26 })[i], -16, 0) end
	for i, p in { { -48, 22 }, { 34, 16 }, { -34, 8 } } do beach.mark("Forage" .. i, p[1], p[2], 0, 30) end
	for i, p in { { -14, 57.6 }, { 0, 100.2 }, { 30, 131.4 }, { -38, 181.8 } } do local q = pt(p[1], p[2], 2.5) kit:marker("Forage" .. (i + 3), look(q, q + V(0, 0, 9))) end
	summit.mark("Forage8", -26, -104, 0, -118)
	Set.lanternPole(kit, beach.at(12, 34, 200), { shadow = true })
	Set.lanternPole(kit, beach.at(-15, 21, 30), { h = 7.5, brightness = 2, range = 30 }) -- the way to the wall, past the wreckage
	Set.prop(kit, "boat", beach.at(-26, 40, 60, -0.2) * A(0, 0, 14), 1)
	-- what the sea has left: a line of drift along the high water, wreckage, stones in banks under the wall, thrift where the spray does not reach (the first thing seen of this night was bare gravel)
	for i = 1, 15 do
		local x = -62 + i * 8 + r(-2.5, 2.5)
		local z = 37 + 5 * math.sin(i * 1.7) + r(-2, 2)
		if math.abs(x - 12) > 4 or z > 38 then kit:prop(kit.pick({ "log", "roots", "log" }), beach.at(x, z, r(60, 120), -0.25), nil, r(0.28, 0.55)) end
	end
	for _, q in { { "crate", -9, 20, 24, 0.95 }, { "barrel", -12.5, 18, 70, 0.9 }, { "rope_coil", -7, 23, 0, 1 }, { "barrel", 27, 27, 200, 1 }, { "crate", 24, 23, 130, 0.8 } } do kit:prop(q[1], beach.at(q[2], q[3], q[4], -0.22) * A(if q[1] == "barrel" then 82 else r(-8, 8), 0, r(-6, 6)), nil, q[5]) end
	Set.scatter(kit, beach, { n = 16, x0 = -40, x1 = 44, z0 = 2, z1 = 36, gap = 4, keep = { { 2, 28, 7 }, { 12, 34, 3 }, { 42, 6, 6 } }, list = { { "rock_c", 0.35, 0.8, lean = 0.8, sink = 0.2 }, { "rock_a", 0.3, 0.7, lean = 0.8, sink = 0.2 } } })
	Set.scatter(kit, beach, { n = 34, x0 = -56, x1 = 56, z0 = -4, z1 = 11, gap = 2.6, keep = { { 42, 6, 7 } }, list = { { "grass_tuft", 0.8, 1.6, lean = 0.7 }, { "grass_tuft", 0.7, 1.3, lean = 0.7 }, { "fern", 0.5, 0.8, lean = 0.7 } } })
	Set.scatter(kit, beach, { n = 26, x0 = -70, x1 = 70, z0 = 2, z1 = 70, gap = 5, keep = { { 0, 28, 14 }, { -20, 6, 12 } }, list = { { "rock_a", 0.8, 2 }, { "rock_b", 0.8, 2 }, { "boulder", 0.5, 1 }, { "log", 0.6, 0.9 } } })
	Set.scatter(kit, summit, { n = 16, x0 = -44, x1 = 44, z0 = -160, z1 = -84, gap = 7, keep = { { 0, -118, 19 }, { 28, -80, 12 } }, list = { { "boulder", 0.5, 1 }, { "rock_a", 1, 2 }, { "tree_twisted", 0.5, 0.8 } } })
	Set.scatter(kit, summit, { n = 70, x0 = -48, x1 = 48, z0 = -160, z1 = -84, gap = 3.4, keep = { { 0, -118, 17 } }, list = { { "grass_tuft", 0.8, 1.5, lean = 0.8 }, { "grass_tuft", 0.7, 1.3, lean = 0.8 }, { "fern", 0.5, 0.8, lean = 0.7 }, { "rock_c", 0.3, 0.7, lean = 0.8, sink = 0.2 } } })
	Set.wall(kit, O, { { -76, 0 }, { -76, 74 }, { 76, 74 }, { 76, 0 } }, -12, 60, 4)
	Set.wall(kit, O, { { -58, -70 }, { -58, -165 }, { 58, -165 }, { 58, -70 } }, 240, 320, 4)
	-- underfoot, where people stand: the cart's own ground (Jamie, 28 Dec 19:42)
	-- the beach is bare shingle, right up to the rock (nobody rakes leaves by the sea)
	require("./lib/ground").cover(kit, summit, { x0 = -16, x1 = 26, z0 = -134, z1 = -82, max = 30, gap = 7.6, focus = { { 14, -94, 13 }, { 0, -118, 32 } }, kind = function(x, z) return if (x / 1.15) ^ 2 + (z - NEST[2]) ^ 2 > 19 ^ 2 then "moss" else nil end })
	require("./lib/town").real(kit, Kit, { props = true }) -- rope, iron, cloth, boards and stone in photographed materials, as on the forest road
	require("./lib/shop_lib").finish(kit, { Fabric = "jute", Wood = "beam", WoodPlanks = "plank", Slate = "crag", Grass = "moss", Basalt = "crag" })
	return Set.finish(kit, "Area_cliffs")
end
