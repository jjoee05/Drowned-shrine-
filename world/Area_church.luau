--!nocheck
-- THE DROWNED BELL: a half-drowned gothic church. Water level y=0. Nave floor −2 (wade), canals down both sides and behind the altar −4.4 (chin deep),
-- ramps out of every canal. Stone, glass, pipes and pews: art/models/church_set.mjs (y=0 of those is the water). You arrive in the graveyard to the south and wade north (−Z) through the west door at z=42.
-- Toggles: Gate1, Gate2 (iron flood gates, shown RAISED; lower them by moving the group 9 studs down), Lever1Arm/Lever2Arm come with the prop.
return function(Kit)
	local Land, Set = require("./lib/wild_land"), require("./lib/wild_set")
	local kit = Kit.new("Area_church", 53)
	local V, CF, A, look = Kit.V, Kit.CF, Kit.A, Kit.look
	local O = Kit.offset("Area_church")
	local ss, fbm, lerp = Land.ss, Land.fbm, Land.lerp
	local trail, trailAt, trailLen = Land.path(Land.smooth({ { 6, 118 }, { 4, 100 }, { -7, 80 }, { 0, 60 }, { 0, 44 } }, 4))
	local function h(x, z)
		local out = math.max(math.abs(x) - 30, z - 46, -78 - z) -- distance outside the church
		local R = math.sqrt(x * x + (z - 8) ^ 2) + fbm(x, z, 50, 4) * 8
		local y = lerp(-2.4, 1.6, ss(66, 92, z + fbm(x, z, 26, 3) * 8)) + 1.5 * fbm(x, z, 30, 1) * ss(4, 18, out)
		y = lerp(y, math.max(y, -1.9 + 1.2 * ss(46, 84, z)), ss(8, 4, trail(x, z)))
		y = lerp(-7, y, ss(-1, 3, out))
		return y + 26 * ss(96, 140, R) + 5 * ss(70, 100, R) * ss(20, 60, out)
	end
	require("./lib/ground").real(kit, O, function(x, z) return math.min((trail(x, z)), math.max(0, math.sqrt(x * x + z * z) - 45)) end, { hill = "moss" }) -- photographed ground, real plants, rocks and trees
	local land = Land.new(kit, O, {
		xs = Land.lines(-150, 150, 24, -84, 84, 14), zs = Land.lines(-142, 154, 24, -98, 112, 14), h = h, jit = 0.2,
		paint = function(x, y, z, up)
			local n = fbm(x, z, 28, 6)
			if y < -6 then return nil end
			if up < 0.74 then return "Slate", Land.mix("#5c6b6c", "#6f7a76", 0.5 + n) end
			if y < -0.3 then return "Mud", Land.mix("#4f5d52", "#5b6658", 0.5 + n) end
			return "Grass", Land.mix("#56725f", "#6f8265", 0.4 + n)
		end,
	})
	-- ───────── floors: nave, outer aisles, canals with ramps, ambulatory. Flags of every size, some heaved, none level with its neighbour ─────────
	local r = kit.r
	local function at(x, y, z, yaw) return CF(O + V(x, y, z)) * A(0, yaw or 0, 0) end
	local WET, DRY, DEEP = { "#5d6862", "#67716a", "#566059", "#6e766c" }, { "#878e85", "#929789", "#7c847d", "#8c8f80" }, { "#3c4a47", "#44524d" }
	local function flags(x0, x1, z0, z1, y, step) -- solid underneath, loose on top
		local z = z0
		while z < z1 - 0.1 do
			local d = math.min(r(0.85, 1.2) * step, z1 - z)
			if z1 - z - d < 1.5 then d = z1 - z end
			local x = x0
			while x < x1 - 0.1 do
				local w = math.min(r(0.8, 1.35) * step, x1 - x)
				if x1 - x - w < 1.5 then w = x1 - x end
				kit:box(CF(O + V(x + w / 2, y - 1 + r(-0.12, 0.04), z + d / 2)) * A(r(-0.9, 0.9), 0, r(-0.9, 0.9)), V(w - 0.08, 2, d - 0.08), "Limestone", kit.pick(WET), { vary = 0.07 })
				x += w
			end
			z += d
		end
	end
	flags(-12, 12, -68, 42, -2, 5.6)
	local PIT = { 23.4, 29, -19.5, -8.5 } -- the crypt stair goes down here
	flags(-29, -22, -78, 42, -2, 5)
	flags(22, 29, PIT[4], 42, -2, 5)
	flags(22, 29, -78, PIT[3], -2, 5)
	kit:box(CF(O + V(22.7, -3, (PIT[3] + PIT[4]) / 2)), V(1.4, 2, 11), "Limestone", WET[1], {})
	for _, s in { -1, 1 } do
		kit:box(CF(O + V(s * 17, -5.4, -18)), V(10.5, 2, 120), "Slate", DEEP[1], {})
		for _, e in { { 12, 1 }, { 22, -1 } } do
			kit:wedge(CF(O + V(s * (e[1] + e[2] * 1.5), -3.2, -14)) * A(0, (s * e[2] > 0) and -90 or 90, 0), V(112, 2.4, 3), "Slate", DEEP[2], {})
		end
	end
	kit:box(CF(O + V(0, -5.4, -73)), V(44, 2, 10), "Slate", DEEP[1], {})
	-- a dry stone: solid heart, worn stone round it (the models' origin is the middle of the top)
	local turn = 0
	local function dry(x, z, w, d, top)
		kit:solid(CF(O + V(x, top - 1.8, z)), V(w, 3.6, d))
		turn += 1
		local name, bw, bd = "church_stone", 6.5, 6
		if w > 10 then name, bw, bd = "church_altar", 20, 14 elseif turn % 2 == 0 then name, bw, bd = "church_stone_b", 6, 7 end
		Set.prop(kit, name, at(x, top, z, if turn % 3 == 0 then 180 else 0), V(w / bw, 1, d / bd))
	end
	dry(0, -60, 20, 14, 0.6)
	kit:marker("Altar", Kit.look(O + V(0, 0.6, -56), O + V(0, 0.6, -64)))
	for i, p in { { -25.4, 20 }, { 25.4, 4 }, { -25.4, -36 }, { 25.4, -58 } } do
		dry(p[1], p[2], 6, 7, 0.6)
		kit:marker("Bell" .. i, Kit.look(O + V(p[1], 0.6, p[2]), O + V(0, 0.6, p[2])))
	end
	for i, s in { -1, 1 } do
		kit:marker("Gate" .. i, Kit.look(O + V(s * 17, -4.4, -48), O + V(s * 17, -4.4, 0)))
		dry(s * 8.5, -44, 5, 6, 0.6)
		kit:marker("Lever" .. i, Kit.look(O + V(s * 8.5, 0.6, -44), O + V(s * 17, 0.6, -46)))
		kit:group("Gate" .. i, function()
			kit:solid(CF(O + V(s * 17, 9, -48)), V(10, 9, 0.6))
			kit:prop("iron_gate", at(s * 17, 4.5, -48), nil, 1)
		end)
	end
	for i, p in { { -17, 34 }, { -17, 0 }, { -17, -40 }, { -14, -73 }, { 14, -73 }, { 17, -40 }, { 17, 0 }, { 17, 34 } } do
		local q = ({ { -17, 0 }, { -17, -40 }, { -14, -73 }, { 14, -73 }, { 17, -40 }, { 17, 0 }, { 17, 34 }, { -17, 34 } })[i]
		kit:marker("Serpent" .. i, Kit.look(O + V(p[1], -0.6, p[2]), O + V(q[1], -0.6, q[2])))
	end
	for i, p in { { 6, 26 }, { -6, 6 }, { 6, -14 }, { -6, -30 }, { -25.4, -12 }, { 25.4, 28 } } do
		dry(p[1], p[2], 6.5, 6, 0.5)
		kit:marker("Dry" .. i, Kit.look(O + V(p[1], 0.5, p[2]), O + V(0, 0.5, -60)))
	end
	-- ───────── the church. Bays are 14 long: piers at PZ, bays between them. ─────────
	local Still = require("./lib/_still_land")
	local PZ, BAY = { 36, 22, 8, -6, -20, -34, -48, -62 }, { 29, 15, 1, -13, -27, -41, -55 }
	-- what stops you is plain; what you see is stone
	for _, s in { -1, 1 } do
		kit:solid(CF(O + V(s * 30, 12, -18)), V(2.4, 38, 122))
		kit:solid(CF(O + V(s * 18, 12, 43)), V(26, 38, 2.4))
	end
	kit:solid(CF(O + V(0, 12, -79)), V(62, 38, 2.4))
	kit:solid(CF(O + V(0, 24, 43)), V(12, 14, 2.4))
	for i = 0, 4 do kit:box(at(0, -3.05 + i * 0.05, 43.4 + i * 3.4, r(-2, 2)), V(12 + i, 2.2, 3.7), "Limestone", kit.pick(WET), { vary = 0.06, tilt = 0.5 }) end -- the sill, hollowed by feet
	local function wall(name, s, z, w, glass) return Set.prop(kit, name, at(s * 30, 0, z, s * 90), V(w / 14, 1, 1), glass) end
	local RED = { glass1 = "#5a1220", glass2 = "#741a1c", glass3 = "#4a0f22" }
	local BLUE = { glass1 = "#1a3f70", glass2 = "#1f5674", glass3 = "#172c5c" }
	local GOLD = { glass1 = "#70501a", glass2 = "#6a3a14", glass3 = "#7c6228" }
	for i, z in BAY do
		wall(if i == 5 then "church_wall_b" else "church_wall", -1, z, 14, if i == 2 then RED elseif i == 6 then GOLD else nil)
		wall(if i == 4 then "church_wall_b" else "church_wall", 1, z, 14, if i == 3 then BLUE else nil)
		for _, s in { -1, 1 } do
			local gone = s == 1 and i == 5
			kit:prop(if gone then "church_arch_b" else "church_arch", at(s * 11.7, 0, z, 90), nil, 1)
			if not gone then kit:prop(if (s == -1 and (i == 2 or i == 5)) or (s == 1 and (i == 1 or i == 4 or i == 6)) then "church_clere_b" else "church_clere", at(s * 11.7, 0, z, s * 90), nil, 1) end
		end
	end
	for _, s in { -1, 1 } do
		wall("church_wall", s, 39.5, 7)
		wall(if s == 1 then "church_wall_b" else "church_wall", s, -70.5, 17)
		for _, e in { { 39.5, 7 }, { -70.5, 17 } } do
			Set.prop(kit, "church_arch", at(s * 11.7, 0, e[1], 90), V(e[2] / 14, 1, 1))
			Set.prop(kit, "church_clere", at(s * 11.7, 0, e[1], s * 90), V(e[2] / 14, 1, 1))
		end
		for _, z in PZ do
			kit:prop("church_pier", at(s * 11.7, 0, z, r(0, 3) // 1 * 90), nil, 1)
			kit:solid(at(s * 11.7, 3, z), V(2.5, 11, 2.5))
			kit:prop("church_buttress", at(s * 31, 0, z, s * 90), nil, 1)
		end
		-- the flood gate hangs in an arch across the canal
		Set.prop(kit, "church_arch", at(s * 17.2, 0, -48), V(0.78, 1, 1.1))
		Set.prop(kit, "church_pier", at(s * 23, 0, -48), V(0.7, 1, 0.7))
		kit:solid(at(s * 23, 3, -48), V(1.7, 11, 1.7))
		-- end walls of the aisles
		Set.prop(kit, "church_wall", at(s * 20.8, 0, 43, 180), V(17.6 / 14, 1, 1))
		Set.prop(kit, "church_wall", at(s * 20.8, 0, -79), V(17.6 / 14, 1, 1))
	end
	kit:prop("church_west", at(0, 0, 43, 180), nil, 1)
	kit:prop("church_east", at(0, 0, -79, 0) * A(0, 180, 0), nil, 1)

	for _, p in { { -28.7, 36, -90 }, { -28.7, -6, -90 }, { -28.7, -48, -90 }, { 28.7, 22, 90 }, { 28.7, -34, 90 }, { 28.7, -62, 90 }, { 10.6, 36, -90 }, { -10.6, -20, 90 }, { -14, -77.6, 180 }, { 16, 44.5, 180 }, { -16, 44.5, 180 } } do
		Set.prop(kit, "ivy_patch", at(p[1], r(0.4, 2), p[2], p[3]), V(r(0.6, 1), r(0.9, 1.5), 1), { leaf = kit.pick({ "#33452f", "#3d4a30", "#2c3d33" }) })
	end
	-- the great door: one leaf still on its top hinge, one that came off and floats
	local function leaf(cf, broken)
		for i = 0, 5 do
			local h = if broken and i > 3 then r(7, 9.5) else 11.2 - math.abs(i - 5) * 0.12
			kit:box(cf * CF(0.45 + i * 0.86, h / 2, 0), V(0.82, h, 0.38), "Wood", kit.pick({ "#46362a", "#3d3026", "#50402f" }), { vary = 0.08, collide = false })
		end
		for _, y in { 1.8, 5.4, 9 } do kit:box(cf * CF(2.4, y, 0), V(4.7, 0.42, 0.56), "CorrodedMetal", "#35312d", { collide = false }) end
		for i = 1, 6 do kit:ball(cf * CF(i * 0.75, 5.4, -0.3), 0.22, "CorrodedMetal", "#4a433b", { collide = false, shadow = false }) end
	end
	leaf(at(-4.7, -2.1, 41.9, 98) * A(3, 0, -4), false)
	leaf(at(27.9, -0.15, 42, 181) * A(88, 0, 2), true)

	-- ───────── the roof, and the three holes in it ─────────
	local WOOD = { "#4a3f35", "#3f362e", "#544638" }
	local HOLES = { { -1, 11, 13 }, { 3, -24, 11 }, { -2, -58, 8 }, { 7, 33, 5 } }
	local function open(x, z) for _, q in HOLES do if (x - q[1]) ^ 2 + (z - q[2]) ^ 2 < q[3] ^ 2 then return true end end return false end
	for _, z in { 36, 22, -6, -34, -48, -62, -77.5, 41.5 } do kit:prop("church_truss", at(0, 0, z), nil, 1) end
	kit:prop("church_truss", at(11.4, 32.8, 8) * A(-7, 9, 17) * CF(-11.4, -32.8, 0), nil, 1) -- one foot has slipped off the wall
	for i = 0, 17 do
		local z = 39.6 - i * 6.95
		for _, s in { -1, 1 } do
			for k = 0, 3 do
				local u = (k + 0.5) / 4
				local x, y = s * (13 - 13 * u), 32.4 + 12.8 * u
				if not open(x, z) and kit.R() > 0.07 then
					local ragged = open(x, z - 5) or open(x, z + 5) or open(x - 3, z) or open(x + 3, z)
					kit:box(at(x, y + r(-0.1, 0.1), z) * A(0, r(-2, 2), -s * 44.6) * A(0, 0, if ragged then r(-5, 5) else 0), V(if ragged then r(2.8, 4.4) else 4.7, 0.45, if ragged then r(4, 6.4) else 7.05), "Slate", kit.pick({ "#353d42", "#3d454a", "#2f373b" }), { vary = 0.08, collide = false })
				end
			end
		end
	end
	for _, e in { { 42, 14, 0 }, { -30, -78, 0 }, { 42, 20, -6.7 }, { 42, 26, 6.7 }, { -8, -78, -6.7 }, { -33, -78, 6.7 } } do -- ridge and purlins, snapped where the holes are
		Set.beam(kit, O + V(e[3], 44.3 - math.abs(e[3]), e[1]), O + V(e[3] + r(-0.4, 0.4), 43.9 - math.abs(e[3]) - r(0, 1), e[2]), 0.6, 0.8, "Wood", WOOD[2], { collide = false })
	end
	for _, s in { -1, 1 } do -- lean-to roofs of the aisles: ribs, and a few slates that have not let go
		for i = 0, 33 do
			local z = 41 - i * 3.55
			local lost = (s == 1 and z < -8 and z > -36) or (s == -1 and z < -20 and z > -33) or (s == 1 and z < -62) or kit.R() < 0.2
			if not lost then Set.beam(kit, O + V(s * 29.6, 17.3, z), O + V(s * 12.4, 20.4 + r(-0.3, 0.2), z + r(-0.3, 0.3)), 0.5, 0.7, "Wood", kit.pick(WOOD), { collide = false, vary = 0.1 }) end
			if not lost and i % 2 == 0 and kit.R() < 0.66 then
				local u = r(0.2, 0.75)
				kit:box(at(s * lerp(29.6, 12.4, u), lerp(17.3, 20.4, u) + 0.6, z) * A(0, r(-3, 3), -s * 10.2), V(r(6, 10), 0.4, r(5, 7.4)), "Slate", "#363e43", { vary = 0.1, collide = false })
			end
		end
	end

	-- ───────── what fell. The long ones make a way across for whoever is slow enough. ─────────
	local function fallen(a, b, w, t) -- a, b on the walking surface
		local cf = look(O + (a + b) / 2, O + b)
		local L = (b - a).Magnitude
		kit:box(cf * CF(0, -t / 2, 0) * A(0, 0, r(-2, 2)), V(w, t, L), "Wood", "#4b4036", {})
		kit:box(cf * CF(r(-0.2, 0.2), 0.03, r(-0.1, 0.1) * L) * A(0, r(-1, 1), 0), V(w * 0.55, 0.14, L * 0.7), "Wood", "#5b4e41", { collide = false, shadow = false })
		for _, e in { -1, 1 } do
			for k = 1, 3 do kit:wedge(cf * CF((k - 2) * w * 0.32, -t * r(0.35, 0.7), e * (L / 2 + 0.5)) * A(r(-6, 6), if e > 0 then 180 else 0, r(-8, 8)), V(w * 0.3, t * r(0.4, 0.7), r(1, 2.2)), "Wood", "#6a5a48", { collide = false, vary = 0.12 }) end
			kit:box(cf * CF(0, -t / 2, e * L * 0.31), V(w + 0.16, t + 0.16, 0.5), "CorrodedMetal", "#4a4038", { collide = false })
		end
		for _ = 1, 4 do
			local e = kit.pick({ -1, 1 })
			kit:ball(cf * CF(e * w * 0.42, -0.1, r(-0.42, 0.42) * L), V(0.8, 0.5, r(1.2, 2.6)), "Grass", "#4c5c38", { collide = false, shadow = false, vary = 0.12 })
		end
	end
	fallen(V(-8.6, 0.56, 4), V(-23, -0.35, -7.6), 2.3, 1.3)
	fallen(V(8.7, 0.56, -12.4), V(23.2, -0.35, -1.6), 2.2, 1.3)
	fallen(V(8.6, 0.56, 26.6), V(22.6, 0.6, 28.4), 2.4, 1.4)
	for _, b in { { -27.6, 17.8, 9.6, -24.6, -2.2, 12.4 }, { 28.4, 16.6, -23, 22.6, -2.4, -31 }, { -11.2, 22, -24, -5, -2.4, -20.6 }, { 10.6, 30, 12, 9.4, -2.3, 16.6 } } do -- and these lean where they landed
		Set.beam(kit, O + V(b[1], b[2], b[3]), O + V(b[4], b[5], b[6]), 0.8, 0.95, "Wood", kit.pick(WOOD), { vary = 0.1 })
	end
	local function rubble(x, z, n, spread, top)
		for _ = 1, n do
			local a, d = r(0, 6.28), math.sqrt(kit.R()) * spread
			local k = r(0.9, 2.1)
			kit:box(at(x + math.cos(a) * d, lerp(top, -2, d / spread) + r(-0.5, 0), z + math.sin(a) * d) * A(r(-40, 40), r(0, 360), r(-40, 40)), V(k * r(0.9, 1.5), k * 0.8, k), "Limestone", kit.pick({ "#7f8780", "#6a736c", "#59635c" }), { vary = 0.08 })
		end
	end
	rubble(26.2, -23.6, 13, 3.4, 0.1)
	rubble(9.6, -27, 9, 2.6, -0.4)
	rubble(-26.4, -27, 14, 3.6, 0.3)
	rubble(26.6, -76, 8, 2.4, -0.4)

	-- ───────── wood that floats, wood that does not ─────────
	for _, p in { { -6.4, 33, 4, 3 }, { -6.2, 27.6, -7, -4 }, { -6.6, 22, 10, 5 }, { -5.9, 15.6, -16, -6 }, { 6.5, 19, -5, 4 }, { 6.2, 13.4, 9, -3 }, { 6.8, 2.6, -12, 6 }, { 6.1, -3.6, 14, -7 }, { -6.3, -3.4, 5, 3 }, { -5.6, -10, -24, -9 } } do
		local cf = at(p[1], -3 + r(-0.15, 0.3), p[2], p[3]) * A(p[4] * 1.4, 0, p[4])
		kit:prop("church_pew", cf, { colors = { wood = kit.pick({ "#b39b7e", "#a08a70", "#bba588" }) } }, 1)
		kit:solid(cf * CF(0, 0.9, 0.2), V(8, 1.7, 1.7))
	end
	kit:prop("church_pew", at(-9.2, -0.9, 10.2, 58) * A(0, 0, 63), { colors = { wood = "#aa9276" } }, 1) -- on its end against a pier
	for _, p in { { -10.3, -33, -90 }, { 10.3, -24.5, 90 }, { 10.3, -33, 90 } } do -- choir stalls
		kit:prop("church_pew", at(p[1], -2.1, p[2], p[3]) * A(r(-3, 3), 0, r(-3, 3)), { colors = { wood = "#978168" } }, 1)
		kit:solid(at(p[1], -1.2, p[2]), V(1.7, 1.7, 8))
	end
	for _, p in { { 1.6, 21 }, { -1.2, 13 }, { 0.8, 0.6 }, { 2, -6 }, { -1.6, -17 }, { 20, 12 }, { -19, 26 }, { 16, -22 }, { -15.5, -22 } } do kit:prop("book_open", at(p[1], 0.02, p[2], r(0, 360)) * A(r(-4, 4), 0, r(-4, 4)), { colors = { cover = kit.pick({ "#5b2d2a", "#2f3d4a", "#3f4a33" }), paper = "#c9c3ad" } }, 0.9) end -- hymn books
	for _, p in { { -27, 26 }, { -26.6, -1 }, { 27.4, 12 }, { 27, -34 }, { -20, 38 }, { 9, 38.6 }, { -26.8, -46 }, { 20, -66 } } do kit:prop("lily_pads", at(p[1], 0, p[2], r(0, 360)), { colors = { leaf = "#4a6146", petal = "#b9c0c4" } }, r(0.6, 1)) end

	-- ───────── saints on their brackets. They all look at the altar aisle. One does not. ─────────
	for _, s in { -1, 1 } do
		for i, z in { 22, 8, -6, -20, -34 } do
			local wrong = s == -1 and i == 3
			kit:prop("church_saint", at(s * 9.75, 10.4, z, if wrong then 92 else s * 90 + r(-3, 3)), nil, 0.95)
		end
	end

	-- ───────── one thing in each place to know it by ─────────
	-- by the door: a crown of candles that somebody has lit, hung crooked
	local function chain(x, z, y1, y0, d, mat, c) Set.rope(kit, O + V(x, y1, z), O + V(x + r(-0.3, 0.3), y0, z + r(-0.3, 0.3)), { d = d or 0.2, n = 3, sag = 0, mat = mat or "CorrodedMetal", color = c or "#3d3a36" }) end
	local crown = at(0.4, 14.6, 17, 20) * A(5, 0, 8)
	kit:prop("chandelier", crown, nil, 1)
	chain(0.4, 17, 43, 14.4, 0.24)
	kit:light(crown * CF(0, -4.4, 0), { color = "#ffb566", brightness = 1.5, range = 30, shadow = true })
	-- in the choir: its fellow, which came down
	kit:prop("chandelier", at(1.4, 2.9, -22, 50) * A(24, 0, -31), nil, 1)
	Set.rope(kit, O + V(1.4, 2.8, -22), O + V(-3.4, -1.6, -27), { d = 0.22, n = 6, sag = 0.8, mat = "CorrodedMetal", color = "#3d3a36" })
	-- the pulpit, on the pier by the second bell
	local pul = at(9.3, 0, 8.6)
	kit:post(pul * CF(0, 0.6, 0), 1.3, 5.2, "Limestone", "#77807a", {})
	kit:post(pul * CF(0, 3.1, 0), 3.2, 0.5, "Limestone", "#8d958d", {})
	for i = 0, 7 do
		local a = i * 45
		if i ~= 6 then
			kit:box(pul * A(0, a, 0) * CF(0, 4.9, -1.75) * A(4, 0, 0), V(1.5, 3.1, 0.3), "Wood", "#4d3b2d", { vary = 0.08 })
			kit:box(pul * A(0, a, 0) * CF(0, 6.5, -1.9), V(1.75, 0.3, 0.6), "Wood", "#604a37", {})
		end
		kit:box(pul * A(0, a + 22.5, 0) * CF(0, 4.9, -1.95), V(0.35, 3.5, 0.35), "Wood", "#5b4634", {})
		kit:wedge(pul * A(0, a, 0) * CF(0, 12.1, -1.1) * A(0, 0, 0), V(1.9, 1, 2.4), "Wood", "#44352a", {})
	end
	kit:prop("book_open", pul * CF(0, 6.75, -1.7) * A(18, 180, 0), nil, 1.1)
	Set.lantern(kit, pul * CF(-1.3, 11.4, 0.4), { brightness = 1.3, range = 22 })
	-- the crypt: a stair in the south aisle, a grille, and past the grille, under the water, candles. They are lit.
	local cx, wz = (PIT[1] + PIT[2]) / 2, PIT[2] - PIT[1]
	for i = 0, 9 do kit:box(at(cx, -3.1 - i * 0.48, PIT[4] - 0.55 - i * 1.02) * A(r(-0.6, 0.6), 0, r(-0.8, 0.8)), V(wz, 1.4, 1.12), "Limestone", if i < 3 then WET[2] else "#48544e", { vary = 0.08 }) end
	kit:box(at(PIT[1] - 0.3, -4.9, -14), V(0.8, 5.8, 11), "Slate", "#35403c", {})
	kit:box(at(cx, -5, PIT[3] - 0.4), V(wz + 1, 6, 0.8), "Slate", "#35403c", {})
	Set.prop(kit, "church_arch", at(cx, -3.4, -13.4), V(0.42, 0.44, 0.5))
	for _, s in { -1, 1 } do for k = 0, 4 do kit:box(at(cx + s * 2.65, -3.9 + k * 1.05, -13.4), V(1.1, 1, 1.4), "Limestone", if k < 3 then "#4d5852" else "#7d8680", { vary = 0.08, tilt = 1.5 }) end end
	Set.prop(kit, "iron_gate", at(cx, -5, -13.4), V(0.47, 0.86, 0.6))
	kit:solid(at(cx, -1, -13.4), V(wz, 8, 0.8))
	kit:box(at(cx, -4.6, -16.6), V(wz - 0.6, 2.6, 1.5), "Limestone", "#5a655e", {})
	for i = -1, 1 do kit:prop("candle_cluster", at(cx + i * 1.6, -3.3, -16.5 - i * i * 0.2, r(0, 360)), nil, if i == 0 then 1.5 else 1.15) end
	kit:light(at(cx, -1.5, -16.2), { color = "#ffb058", brightness = 3, range = 15 })
	-- the organ, in the corner behind the third bell, going down by the bows
	kit:prop("church_organ", at(-26.2, -1.4, -68.6, -90) * A(-3, 0, -5), nil, 1)
	kit:solid(at(-27, 4, -68.6), V(4.6, 14, 13))
	for i = 1, 4 do kit:cyl(at(-24.2 + i * 0.7, -1.4 + i * 0.25, -59.4 + i * 0.9, 70 + i * 9) * A(0, 0, r(4, 12)), r(0.45, 0.8), r(4, 7), "Metal", "#7e847f", { collide = false, vary = 0.08 }) end
	-- a tree that came in through the wall behind the fourth bell, and stayed
	Set.prop(kit, "tree_dead", at(27.4, -2.6, -72, 200), V(0.8, 1, 0.8), { bark = "#57534c" })
	kit:post(at(27.4, 3, -72), 2.2, 11, "SmoothPlastic", "#ffffff", { trans = 1, shadow = false, name = "Solid" })
	kit:prop("roots", at(26.2, -2, -70, 40), nil, 1)
	-- the gates: a lantern over each lever
	for _, s in { -1, 1 } do
		kit:box(at(s * 10.2, 9.3, -45.9) * A(0, s * 14, 0), V(0.35, 0.35, 3.4), "CorrodedMetal", "#3d3a36", { collide = false })
		Set.lantern(kit, at(s * 9.8, 9.2, -44.6), { brightness = 1.2, range = 20, scale = 0.75 })
	end
	-- the altar rail end, candle stubs, and a cloth that has gone green; the middle is left bare, something lays its chin there
	for _, s in { -1, 1 } do
		for k, z in { -54.2, -65.6 } do
			kit:prop("candle_cluster", at(s * (8.6 - k * 0.3), 0.6, z, r(0, 360)), nil, 1.2)
			kit:post(at(s * 9, 2.6, z), 0.45, 4, "Metal", "#6f5c38", { vary = 0.1 })
			kit:ball(at(s * 9, 4.9, z), 0.8, "Metal", "#7c683f", {})
		end
		kit:prop("candle_cluster", at(s * 7.4, 0.6, -58 - s, r(0, 360)), nil, 1)
	end
	kit:light(at(0, 3.6, -57), { color = "#ffb566", brightness = 1, range = 24 })

	-- cold light where the roof is gone and there is nobody's lantern: the breach, the tree. And one candle on the organ, for whoever is playing
	kit:light(at(-27, 15, -27), { color = "#86a9cc", brightness = 1.3, range = 26, name = "Moon" })
	kit:light(at(25.5, 14, -69), { color = "#86a9cc", brightness = 1.4, range = 26, name = "Moon" })
	kit:prop("candle_cluster", at(-22.4, 2.2, -66.6, 20), nil, 0.8)
	kit:light(at(-22, 3.8, -67), { color = "#ffb566", brightness = 1, range = 17 })
	-- ropes and chains out of the dark
	for _, p in { { -4, 36, 30, 7 }, { 5, 22, 32, 4 }, { -8, -6, 30, 1.5 }, { 8, -34, 31, 3 }, { -3, -34, 38, 9 }, { 2.6, -48, 38, 7.4 }, { -5.6, -48, 36, 5 }, { 7, 36, 32, 11 } } do chain(p[1], p[2], p[3], p[4], 0.26, "Fabric", kit.pick({ "#6f5f49", "#5c5040" })) end
	for _, p in { { -18, 22, 18, 5 }, { 18, 8, 18, 6 }, { -16, -13, 19, 2 }, { 16, -41, 19, 8 }, { -20, -60, 18, 4 } } do chain(p[1], p[2], p[3], p[4], 0.2) end
	kit:prop("iron_gate", at(-16, 0.4, -13, 20) * A(0, 0, 90) * CF(0, -1.2, 0), nil, 0.34)
	Set.rope(kit, O + V(-6.7, 32, 22), O + V(6.7, 32, -6), { d = 0.28, n = 9, sag = 5, color = "#5c5040" })

	-- moonlight: down through each hole on to the water. Three soft sheets, one inside the other, and a cold lamp out of sight above
	local MOON = "#a9c8e6"
	local R = Kit.roblox
	for i, q in { { -1, 11, 11 }, { 3, -24, 9 }, { -2, -57, 7 } } do
		local top, foot = O + V(q[1] + 5, 46, q[2]), O + V(q[1] - 1, -0.2, q[2])
		kit:light(look(top, foot), { kind = "Spot", color = MOON, brightness = if i == 1 then 7 else 6, range = 60, angle = if i == 3 then 26 else 34, shadow = i == 1, name = "Moon" })
		local fix = kit:anchor(CF(top), "Shaft")
		local a0, a1 = R.Instance.new("Attachment"), R.Instance.new("Attachment")
		a1.CFrame = CF(foot - top)
		a0.Parent, a1.Parent = fix, fix
		for k = 1, 3 do
			local b = R.Instance.new("Beam")
			b.Attachment0, b.Attachment1 = a0, a1
			b.Width0, b.Width1 = q[3] * 0.32 * k, q[3] * 0.44 * k
			b.FaceCamera, b.LightEmission, b.LightInfluence, b.Segments = true, 1, 0, 1
			b.Color = R.ColorSequence.new(Kit.hex(MOON))
			b.Transparency = R.NumberSequence.new({ R.NumberSequenceKeypoint.new(0, 1), R.NumberSequenceKeypoint.new(0.2, 0.95), R.NumberSequenceKeypoint.new(0.8, 0.965), R.NumberSequenceKeypoint.new(1, 1) })
			b.Parent = fix
		end
	end
	kit:box(CF(O + V(0, -0.05, -8)), V(230, 0.1, 210), "Glass", "#1b3d42", { trans = 0.3, refl = 0.22, collide = false, shadow = false, name = "Water" })
	land.mark("Exit", 11, 100, 0, 50)
	for i = 1, 4 do land.mark("Arrive" .. i, ({ 2, 6, -1, 8 })[i], ({ 94, 94, 98, 98 })[i], 0, 44) end
	for i, p in { { -30, 88 }, { 34, 84 }, { -52, 70 }, { 56, 66 }, { -58, 30 }, { 58, 20 }, { -56, -40 }, { 60, -50 } } do land.mark("Forage" .. i, p[1], p[2], 0, 0) end
	-- ───────── the churchyard ─────────
	Still.way(kit, land, trailAt, trailLen, { from = 0.05, to = 0.86, w = 6, colors = { "#5d6458", "#666a5c", "#565e54" }, stones = 0.5, every = 7, edge = { { "grass_tuft", 0.9, 1.5, { leaf = "#6f8268" } }, { "fern", 0.6, 1, { leaf = "#5f7a5c" } }, { "rock_b", 0.6, 1.1 } } })
	kit:prop("ruin_arch", land.at(-7, 80, 6, -0.4), { colors = { moss = "#5d7750" } }, 1)
	for _, s in { -1, 1 } do kit:solid(land.at(-7, 80, 6) * CF(s * 5.3, 3.5, 0), V(2.8, 7.5, 2.2)) end
	require("./lib/ground").understory(kit, land, { n = 60, x0 = -95, x1 = 95, z0 = -95, z1 = 105, gap = 5.5, region = function(x, z) return (land.y(x, z)) > 0.6 and (trail(x, z)) > 4 and z > 30 end })
	Still.wayLight(kit, land, 3.5, 70, 160)
	Set.lantern(kit, at(0, 13.6, 43.2), { brightness = 1.5, range = 26 }) -- over the door
	kit:prop("boat", at(-13.5, -0.4, 54, 24) * A(4, 0, -9), { colors = { wood = "#5b4c3d" } }, 0.9)
	local keep = { { 11, 100, 7 }, { 9.2, 47, 8 }, { -13.5, 54, 8 }, { -7, 80, 9 }, { 4, 96, 9 }, { -30, 88, 3 }, { 34, 84, 3 }, { -52, 70, 3 }, { 56, 66, 3 }, { -58, 30, 3 }, { 58, 20, 3 }, { -56, -40, 3 }, { 60, -50, 3 } }
	local function outside(x, z) return math.max(math.abs(x) - 30, z - 46, -78 - z) end
	Set.scatter(kit, land, { n = 40, x0 = -46, x1 = 46, z0 = 52, z1 = 104, gap = 7, keep = keep, region = function(x, z, y) return trail(x, z) > 6.5 and y > -1.8 end, list = {
		{ "gravestone_a", 0.85, 1.3, lean = 0.9, tilt = 9, sink = 0.35 }, { "gravestone_a", 0.85, 1.2, lean = 0.9, tilt = 12, sink = 0.5 }, { "gravestone_b", 0.9, 1.3, lean = 0.9, tilt = 7, sink = 0.3 }, { "cross_stone", 0.8, 1.15, tilt = 8, sink = 0.5 },
	} })
	Set.scatter(kit, land, { n = 70, x0 = -70, x1 = 70, z0 = -92, z1 = 106, gap = 6, keep = keep, region = function(x, z) return outside(x, z) > 4 and trail(x, z) > 6 end, list = {
		{ "grass_tuft", 1, 2, lean = 0.8, colors = { leaf = "#6f8268" } }, { "fern", 0.8, 1.5, lean = 0.7, colors = { leaf = "#577055" } }, { "reeds", 0.8, 1.4, lean = 0.2, colors = { leaf = "#66745a" } }, { "bush_a", 0.7, 1.2, colors = { leaf = "#45594a" } }, { "rock_b", 0.8, 2, lean = 0.8, sink = 0.3 },
	} })
	-- two yews older than the church, and the dark behind
	for _, p in { { -26, 66, 30, 1.1 }, { 25, 62, 200, 1 } } do
		Set.prop(kit, "tree_oak", land.at(p[1], p[2], p[3], -0.4), V(p[4], p[4] * 0.85, p[4]), { bark = "#4a4038", leaf = "#2d4238", leaf2 = "#354b3c" })
		Set.trunk(kit, land.at(p[1], p[2]), 3, 14)
	end
	for i = 1, 40 do
		local a = i / 40 * 6.283 + r(-0.06, 0.06)
		local k = r(0, 9)
		Still.pine(kit, land, math.cos(a) * (84 + k), 4 + math.sin(a) * (112 + k), r(0.9, 1.35))
	end
	Set.lanternPole(kit, land.at(11, 100, 200), { shadow = true })
	Set.wall(kit, O, { { -80, -96 }, { -84, 40 }, { -60, 98 }, { -20, 110 }, { 24, 110 }, { 60, 98 }, { 84, 40 }, { 80, -96 }, { -80, -96 } }, -12, 60, 4)
	Set.walk(kit, land, trailAt, 0.05, 0.97, "church path")
	-- underfoot, where people stand: the cart's own ground (Jamie, 28 Dec 19:42)
	require("./lib/ground").cover(kit, land, { x0 = -14, x1 = 18, z0 = 46, z1 = 110, max = 24, gap = 7.6, focus = { { 4, 96, 13 }, { -5, 78, 9 }, { 0, 58, 9 } }, kind = function(x, z) if trail(x, z) < 3.5 or (land.y(x, z)) < -0.4 then return nil end return if kit.R() < 0.4 then "leaf" else "moss" end })
	require("./lib/town").real(kit, Kit, { props = true }) -- rope, iron, cloth, boards and stone in photographed materials, as on the forest road
	require("./lib/shop_lib").finish(kit, { Fabric = "jute", Wood = "beam", WoodPlanks = "plank", Slate = "boulder", Grass = "moss", Basalt = "boulder" })
	return Set.finish(kit, "Area_church")
end
