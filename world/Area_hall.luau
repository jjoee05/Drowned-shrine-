--!nocheck
-- THE GUILD HALL (talk/11_GUILD_HALL.md; Jamie, 2 Jan 2027: "the guild hall would be nice, where u can show off wands, trade and stuff"). Owner: day.
-- One great hall of stone and oak for twelve. You come in at the south end (z 0) and see all of it at once: down the red runner, between the long tables, past the three best wands on their round step, to the fire at the
-- north end (z 96) and the thirteen shields over it. The Wand Wall: six cases down each aisle of the front half. Left arm (+X) the Trading Room, right arm (-X) the Proving Floor. Far right corner (-X) the Board and the Carriage Door with the yard behind; far left the library.
-- Plan, in studs: nave x -20..20, aisles to 31.5, arms x 32..55 at z 36..60, yard x 32..56 at z 72..96. +X is on the LEFT hand of somebody who comes in by the door (he looks along +Z).
-- Everything code needs stands in Markers: Arrive1-12, Clerk, Hearth, Seat1-12, Case1-12 (where the wand lies) + View1-12 (where one stands), Plinth1-3, Table1-3 + Trade1A/1B.. (the two sides), Ring, RingA, RingB, Straw1-3,
-- Board + BoardSpot, Carriage (the door: the hand goes there), CarriageSpot + Party1-4 (feet), Coach, Shield1-13, LaneDoor. Shared by server and client through the map: nobody writes these numbers down a second time.
return function(Kit)
	local S = require("./lib/shop_lib")
	S.init(Kit)
	local kit = Kit.new("Area_hall", 11)
	local V, CF, A, r, pick, C = Kit.V, Kit.CF, Kit.A, kit.r, kit.pick, S.C
	local NC = S.NC
	local STONE, DARK, OAK, PLASTER = { "#8d877b", "#847e73", "#979084" }, "#4a3323", "#6b4a30", "#cbb896"
	local function b(x0, x1, y0, y1, z0, z1, mat, col, o) return kit:box(CF((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), V(x1 - x0, y1 - y0, z1 - z0), mat, col, o) end
	local function beam(p, q, w, h, col, o) return S.beam(kit, V(p[1], p[2], p[3]), V(q[1], q[2], q[3]), w, h, "Wood", col or DARK, o or NC) end
	local function wallX(z, x0, x1, y0, y1, th, holes, mat, col) local hs = {} for _, h in holes do table.insert(hs, { h[1] - (x0 + x1) / 2, h[2] - (x0 + x1) / 2, h[3] - y0, h[4] - y0 }) end S.wall(kit, CF((x0 + x1) / 2, y0, z), x1 - x0, y1 - y0, th, hs, mat, col) end
	local function wallZ(x, z0, z1, y0, y1, th, holes, mat, col) local m, hs = (z0 + z1) / 2, {} for _, h in holes do table.insert(hs, { m - h[2], m - h[1], h[3] - y0, h[4] - y0 }) end S.wall(kit, CF(x, y0, m) * A(0, 90, 0), z1 - z0, y1 - y0, th, hs, mat, col) end
	local function prop(n, x, y, z, ry, s, solid) kit:prop(n, CF(x, y, z) * A(0, ry or 0, 0), nil, s) if solid then kit:solid(CF(x, y + solid[2] / 2, z) * A(0, ry or 0, 0), V(solid[1], solid[2], solid[3])) end end
	local function mark(n, x, y, z, ry) kit:marker(n, CF(x, y, z) * A(0, ry or 0, 0)) end
	local function fire(cf, k) -- nine tongues on the coals (client/HearthFire makes them leap), sparks and a little smoke up the chimney
		local R = Kit.roblox
		local function seq(a, b) return R.NumberSequence.new(a, b) end
		local function col(a, b) return R.ColorSequence.new(R.Color3.fromHex(a), R.Color3.fromHex(b)) end
		kit:prop("hall_fire", cf, nil, k)
		for _, x in { -1.3, 0, 1.3 } do kit:emitter(cf * CF(x * k, 0.5 * k, 0), { Texture = "rbxasset://textures/particles/fire_main.dds", Rate = 7, Lifetime = R.NumberRange.new(0.45, 0.9), Speed = R.NumberRange.new(2 * k, 3.6 * k), Size = seq(1.5 * k, 0.2 * k), Transparency = seq(0.55, 1), Color = col("#ffb45a", "#e0440f"), LightEmission = 0.8, Rotation = R.NumberRange.new(-20, 20), RotSpeed = R.NumberRange.new(-40, 40) }) end
		kit:emitter(cf * CF(0, 0.8 * k, 0), { Texture = "rbxasset://textures/particles/sparkles_main.dds", Rate = 5, Lifetime = R.NumberRange.new(1, 2.4), Speed = R.NumberRange.new(3 * k, 6 * k), Size = seq(0.14, 0.02), Transparency = seq(0, 1), Color = col("#ffb257", "#ff5a1e"), LightEmission = 1, SpreadAngle = R.Vector2.new(16, 16) })
	end
	local function lamp(x, y, z, bri, range, drop) kit:prop("hall_lantern", CF(x, y, z)) if drop then kit:post(CF(x, y + drop / 2, z), 0.08, drop, "Metal", C.iron, NC) end kit:light(CF(x, y - 2.4, z), { brightness = (bri or 1.1) * 1.3, range = (range or 20) * 1.15, color = "#ffc890" }) end
	local L, N, WALL, SIDE = 96, 20, 27, 15 -- length, half the nave, top of the nave's walls, height of the aisles
	local RIDGE = 45

	kit:group("Floor", function()
		b(-31, 31, -0.8, -0.06, 0, L, "Slate", "#2c2823")
		local flags = { "hall_flags_a", "hall_flags_b", "hall_flags_c" }
		for i = 0, 12 do for j = 0, 17 do kit:prop(flags[(i * 2 + j) % 3 + 1], CF(-28.8 + i * 4.8, 0.02, 2.7 + j * 5.35) * A(0, ((i + j) % 2) * 180, 0)) end end
		b(-2.3, 2.3, 0.02, 0.07, 2, 40.5, "Fabric", "#6a1f2c", NC) b(-2.3, 2.3, 0.02, 0.07, 55.5, 80, "Fabric", "#6a1f2c", NC)
		for _, x in { -2.05, 2.05 } do for _, z in { { 2, 40.5 }, { 55.5, 80 } } do b(x - 0.09, x + 0.09, 0.06, 0.085, z[1], z[2], "Fabric", "#c79a4a", NC) end end
	end)

	kit:group("Walls", function()
		-- south end: the doors and the great window over them
		wallX(-0.5, -31.5, 31.5, 0, SIDE, 1.2, { { -4, 4, 0, 11 } }, "Limestone", STONE[1])
		wallX(-0.5, -N - 0.6, N + 0.6, SIDE, WALL, 1.2, { { -8, 8, 16, WALL } }, "Limestone", STONE[2])
		-- the gables, in steps behind the rafters
		for _, z in { -0.5, L + 0.5 } do
			for i = 0, 5 do local y = WALL + i * 3 local w = (RIDGE - y) / (RIDGE - WALL) * (N + 0.6) if z < 0 and y < 36 then b(-w, -8, y, y + 3, z - 0.6, z + 0.6, "Limestone", STONE[i % 3 + 1]) b(8, w, y, y + 3, z - 0.6, z + 0.6, "Limestone", STONE[i % 3 + 1]) else b(-w, w, y, y + 3, z - 0.6, z + 0.6, "Limestone", STONE[i % 3 + 1]) end end
		end
		S.leaded(kit, CF(0, 16, -0.5), 16, 19, 4, { step = 2.6, transom = 0.5, frame = DARK })
		-- north end
		wallX(L + 0.5, -31.5, 31.5, 0, SIDE, 1.2, {}, "Limestone", STONE[2])
		wallX(L + 0.5, -N - 0.6, N + 0.6, SIDE, WALL, 1.2, {}, "Limestone", STONE[1])
		-- the aisles' outer walls, open to the arms and to the yard
		wallZ(-31.5, 0, L, 0, SIDE, 1, { { 37, 59, 0, 13 }, { 79, 91, 0, 12.5 } }, "Limestone", STONE[1])
		wallZ(31.5, 0, L, 0, SIDE, 1, { { 37, 59, 0, 13 } }, "Limestone", STONE[3])
		-- the nave's own walls over the posts, a window in each bay
		for _, x in { -N, N } do
			local holes = {} for i = 0, 7 do table.insert(holes, { i * 12 + 3.6, i * 12 + 8.4, 18.2, 24.6 }) end
			wallZ(x, 0, L, SIDE, WALL, 0.8, holes, "Plaster", PLASTER)
			for i = 0, 7 do S.leaded(kit, CF(x, 18.2, i * 12 + 6) * A(0, if x < 0 then 90 else -90, 0), 4.8, 6.4, 2, { step = 2.4, frame = DARK }) end
			b(x - 0.7, x + 0.7, SIDE - 1.1, SIDE + 0.5, 0, L, "Wood", DARK) b(x - 0.65, x + 0.65, WALL - 0.7, WALL + 0.5, 0, L, "Wood", DARK, NC)
			for i = 0, 8 do local z = math.clamp(i * 12, 0.8, L - 0.8) b(x - 0.6, x + 0.6, SIDE, WALL, z - 0.5, z + 0.5, "Wood", DARK, NC) end
		end
		-- the arches into the two arms, and the posts of the nave
		for _, x in { -31.5, 31.5 } do for _, z in { 36.6, 59.4 } do b(x - 0.9, x + 0.9, 0, 13.6, z - 0.7, z + 0.7, "Limestone", STONE[2]) end b(x - 0.9, x + 0.9, 13, 14.2, 35.9, 60.1, "Wood", DARK) for _, q in { { 37.3, 42, 1 }, { 58.7, 54, -1 } } do beam({ x, 8.6, q[1] }, { x, 13, q[2] }, 0.7, 0.8) end end
		for _, x in { -N, N } do for i = 1, 7 do local z = i * 12 if i ~= 4 then
			prop("column_carved", x, 0, z, 0, 1.1) kit:solid(CF(x, 7, z), V(1.5, 14, 1.5))
			for _, s in { -1, 1 } do beam({ x, 10.2, z + s * 0.5 }, { x, 14, z + s * 4 }, 0.6, 0.7) end
			beam({ x, 10.4, z }, { x + (if x < 0 then -4 else 4), 14.2, z }, 0.55, 0.6)
		end end end
	end)

	kit:group("Roof", function()
		-- hammerbeams: no post stands in the way and nobody believes it holds
		local function rise(x) return WALL + (RIDGE - WALL) * (1 - math.abs(x) / (N + 0.6)) end
		for i = 0, 8 do
			local z = math.clamp(i * 12, 1, L - 1)
			for _, s in { -1, 1 } do
				beam({ s * (N + 0.4), rise(N) - 0.6, z }, { 0, RIDGE - 0.9, z }, 0.9, 1.3)
				beam({ s * N, WALL - 1, z }, { s * 12.6, WALL - 1, z }, 1, 1.2) -- the hammer
				beam({ s * 13, WALL - 1.4, z }, { s * 13, rise(13) - 0.8, z }, 0.85, 0.85) -- its post
				beam({ s * (N - 0.4), WALL - 7.5, z }, { s * 16.6, WALL - 3.6, z }, 0.7, 0.9) beam({ s * 16.8, WALL - 3.9, z }, { s * 13.3, WALL - 1.5, z }, 0.7, 0.9) -- the brace under it, in two
				beam({ s * 12.8, WALL + 0.5, z }, { s * 9.6, WALL + 6, z }, 0.7, 0.9) beam({ s * 9.8, WALL + 5.6, z }, { s * 4.6, WALL + 9.9, z }, 0.7, 0.9) beam({ s * 5, WALL + 9.7, z }, { 0, WALL + 10.8, z }, 0.7, 0.9) -- the great arch
				kit:ball(CF(s * 13, WALL - 2.2, z), V(1, 1.3, 1), "Wood", "#7a5636", NC)
			end
			beam({ -8.4, 37.4, z }, { 8.4, 37.4, z }, 0.9, 1)
		end
		local ang = math.deg(math.atan2(RIDGE - WALL, N + 0.6))
		for _, s in { -1, 1 } do
			for i = 0, 7 do kit:box(CF(s * (N + 0.6) / 2, (WALL + RIDGE) / 2 + 0.6, i * 12 + 6) * A(0, 0, -s * ang), V(28.4, 0.3, 12), "WoodPlanks", pick({ "#4a3626", "#523c2a", "#443122" }), { shadow = true }) end
			for _, x in { 17, 12.6, 8.2, 3.8 } do beam({ s * x, rise(x) - 0.1, 0 }, { s * x, rise(x) - 0.1, L }, 0.5, 0.6) end
		end
		beam({ 0, RIDGE - 0.4, 0 }, { 0, RIDGE - 0.4, L }, 0.8, 0.9)
		-- the aisles: a low boarded ceiling on joists
		for _, s in { -1, 1 } do
			for i = 0, 7 do b(math.min(s * 20, s * 31.5), math.max(s * 20, s * 31.5), SIDE, SIDE + 0.25, i * 12, i * 12 + 12, "WoodPlanks", pick({ "#5f4630", "#6a4f36" })) end
			for i = 0, 15 do b(math.min(s * 20.5, s * 31), math.max(s * 20.5, s * 31), SIDE - 0.8, SIDE, i * 6 + 2.7, i * 6 + 3.3, "Wood", DARK, NC) end
		end
	end)

	kit:group("Entrance", function()
		for _, x in { -4.6, 4.6 } do b(x - 0.7, x + 0.7, 0, 11.6, -1.4, 0.9, "Limestone", STONE[3]) end b(-5.4, 5.4, 11, 12.4, -1.5, 1, "Limestone", STONE[2])
		for _, s in { -1, 1 } do b(math.min(s * 0.05, s * 4), math.max(s * 0.05, s * 4), 0, 11, -0.9, -0.5, "WoodPlanks", "#4b3424") for _, y in { 2.2, 8.6 } do b(math.min(s * 0.6, s * 3.9), math.max(s * 0.6, s * 3.9), y, y + 0.35, -0.5, -0.4, "Metal", C.iron, NC) end end
		mark("LaneDoor", 0, 0, 1.5, 180)
		for i = 0, 11 do mark("Arrive" .. i + 1, -4.5 + (i % 4) * 3, 0, 5 + math.floor(i / 4) * 3, 180) end
		-- the Clerk's desk: to the left as one comes in, his lamp on it
		prop("counter_end", 12, 0, 10, 0, 1, { 5.6, 3.4, 2.7 }) kit:solid(CF(12, 1.9, 9.9), V(6, 3.8, 2.6))
		kit:prop("ledger", CF(12, 3.42, 10) * A(0, 10, 0), nil, 1.1) kit:prop("quill_ink", CF(13.6, 3.42, 10.1)) kit:prop("room_candelabra", CF(10, 3.42, 10.2), nil, 0.7) kit:light(CF(10.2, 6, 9.4), { brightness = 1.5, range = 15 })
		mark("Clerk", 12, 0, 12.6)
	end)

	kit:group("Hearth", function()
		for _, x in { -6.6, 6.6 } do b(x - 1.5, x + 1.5, 0, 9, 91.6, 96, "Limestone", STONE[1]) end
		b(-8.6, 8.6, 9, 11, 91, 96, "Limestone", STONE[3]) b(-9, 9, 11, 11.6, 90.6, 96, "Limestone", STONE[2])
		for i = 0, 4 do local w, d = 7.4 - i * 0.55, 92.2 + i * 0.35 b(-w, w, 11.6 + i * 4, 15.6 + i * 4, d, 96, "Limestone", STONE[i % 3 + 1]) end b(-4.8, 4.8, 31.6, 42, 94, 96, "Limestone", STONE[2])
		b(-5.1, 5.1, 0, 9, 95, 95.8, "Brick", "#2a1f1b") b(-9.4, 9.4, 0, 0.3, 88.6, 95, "Slate", "#57504a")
		for _, x in { -2.2, 2.2 } do kit:prop("room_logs", CF(x, 0.3, 93.4) * A(0, 4 * x, 0), nil, 1.5) kit:prop("real_embers", CF(x, 0.34, 93), nil, 1.6) end
		fire(CF(0, 0.8, 92.8), 1.75)
		kit:tag("HearthFire", kit:light(CF(0, 3, 91), { color = "#ff8a3a", brightness = 4.2, range = 52, shadow = true, name = "HearthFire" }))
		kit:solid(CF(0, 4, 94), V(10.4, 8, 3))
		mark("Hearth", 0, 0, 86)
		for i, q in { { -9, 84, 60 }, { 9, 84, -60 } } do prop("room_armchair", q[1], 0, q[2], q[3] + 180, 1, { 2.8, 3, 2.8 }) end
		kit:prop("inner_rug", CF(0, 0.03, 83.5), nil, 1.25)
		-- the thirteen shields: six to each side of the breast, the thirteenth on it
		local at = {} for _, s in { 1, -1 } do for row = 0, 2 do for col = 0, 1 do table.insert(at, { s * (10.7 + col * 5.6), 23.2 - row * 5.2, 95.7 }) end end end table.insert(at, { 0, 21, 92.7 })
		kit:prop("hall_shield_14", CF(0, 15.3, 92.1), nil, 0.95) kit:prop("hall_veil", CF(0, 15.3, 92.1)) -- and one that nobody speaks of: client/HallHonour takes the cloth away
		for i, p in at do kit:prop("hall_shield_" .. i, CF(p[1], p[2], p[3] + 0.1), nil, 1.12) mark("Shield" .. i, p[1], p[2], p[3] - 0.3)
			kit:group("ShieldLamp" .. i, function() kit:prop("hall_shield_lamp", CF(p[1] + 1.75, p[2] - 2.3, p[3] + (if i == 13 then -0.45 else 0.2)), nil, 2.3) end) end -- cold until this player has found that shop: client/HallShields
	end)

	kit:group("Tables", function()
		local n = 0
		for _, x in { -10, 10 } do
			b(x - 1.9, x + 1.9, 2.85, 3.15, 15, 34, "WoodPlanks", "#6b4a30") for _, z in { 17, 24.5, 32 } do -- sawbuck trestles
				for _, q in { -1, 1 } do beam({ x - 1.6 * q, 0.1, z + 0.12 * q }, { x + 1.15 * q, 2.75, z + 0.12 * q }, 0.34, 0.5) end
				b(x - 1.6, x + 1.6, 2.6, 2.88, z - 0.25, z + 0.25, "Wood", DARK, NC)
			end beam({ x, 1.55, 16.2 }, { x, 1.55, 32.8 }, 0.3, 0.55) kit:solid(CF(x, 1.5, 24.5), V(3.6, 3, 19))
			for _, s in { -3.3, 3.3 } do b(x + s - 0.6, x + s + 0.6, 1.45, 1.7, 15.6, 33.4, "WoodPlanks", "#5f422b") for _, z in { 17.4, 31.6 } do b(x + s - 0.5, x + s + 0.5, 0, 1.45, z - 0.15, z + 0.15, "Wood", DARK) end
				for k = 0, 2 do n += 1 mark("Seat" .. n, x + s, 1.7, 18.5 + k * 6, if s < 0 then -90 else 90) end end
			for k, z in { 19, 24.5, 30 } do kit:prop("room_candlestick", CF(x, 3.15, z), nil, if k == 2 then 1.4 else 1.1) kit:light(CF(x, 5.6, z), { brightness = if k == 2 then 1.1 else 0.5, range = 14 }) end
			for k = 1, 2 do kit:prop("room_goblet", CF(x + r(-1.2, 1.2), 3.15, 14 + k * 7 + r(-0.5, 0.5)), nil, 0.9) end
		end
	end)

	kit:group("Plinths", function() -- the three best wands in the hall tonight
		for i, d in { 15, 12 } do kit:cyl(CF(0, i * 0.35 - 0.16, 48) * A(0, 0, 90), d, 0.36, "Limestone", STONE[i]) end
		for i, q in { { 0, 48, 1.5 }, { -3.7, 47, 1.2 }, { 3.7, 47, 1.2 } } do
			prop("room_plinth", q[1], 0.7, q[2], 0, q[3]) kit:solid(CF(q[1], 2.6, q[2]), V(1.8 * q[3], 3.8 * q[3], 1.8 * q[3]))
			mark("Plinth" .. i, q[1], 0.7 + 3.15 * q[3], q[2])
			local _, l = kit:light(CF(q[1], 12, q[2] - 2), { kind = "Spot", face = "Bottom", angle = 40, brightness = if i == 1 then 3 else 2, range = 16, color = "#ffd9a4" })
		end
	end)

	kit:group("WandWall", function() -- twelve cases, six down each aisle, a small lamp over each
		for n = 1, 12 do
			local s, z = if n <= 6 then -1 else 1, 5.2 + ((n - 1) % 6) * 5.5
			prop("hall_case", s * 29.4, 0, z, s * 90, 1, { 4.8, 9, 2.5 }) mark("Case" .. n, s * 29.4, 3.75, z, s * 90) mark("View" .. n, s * 25.6, 0, z, -s * 90)
			kit:light(CF(s * 29.1, 8.1, z), { brightness = 2, range = 9, color = "#ffd7a2" })
		end
		for _, s in { -1, 1 } do for _, z in { 8, 19, 30 } do lamp(s * 24.4, SIDE - 0.9, z, 1.7, 21) end end -- under the gallery, where one walks along them
	end)
	kit:group("Library", function() -- the far left corner: the Guild's books and the boxes of every maker who ever was
		for k = 0, 3 do prop("shop_bay_far", 30.6, 0, 65 + k * 8.5, 90) kit:solid(CF(30, 5.6, 65 + k * 8.5), V(2, 11.2, 8.3)) end
		prop("room_table", 24.5, 0, 78, 0, 1, { 3.6, 3, 3.6 }) prop("room_armchair", 24, 0, 73.6, 170, 1, { 2.8, 3, 2.8 }) kit:prop("room_candlestick", CF(24.9, 3, 78.3), nil, 1.1) kit:light(CF(24.5, 5.6, 78), { brightness = 1.2, range = 14 })
		lamp(25.6, SIDE - 0.9, 71, 2, 26)
	end)

	kit:group("TradingRoom", function() -- the arm at +X: a low warm room, three tables with a cloth
		b(31.5, 56, -0.8, -0.02, 35, 61, "Slate", "#1c140e") for i = 0, 5 do for j = 0, 1 do kit:prop(({ "inner_floor_a", "inner_floor_b", "inner_floor_c" })[(i + j) % 3 + 1], CF(34 + i * 4.12, 0, 42 + j * 11.9) * A(0, (i % 2) * 180, 0)) end end
		wallX(35.5, 31, 56, 0, 13.5, 1, {}, "Plaster", PLASTER) wallX(60.5, 31, 56, 0, 13.5, 1, {}, "Plaster", PLASTER) wallZ(55.5, 35, 61, 0, 13.5, 1, { { 43, 53, 4, 11 } }, "Plaster", PLASTER)
		S.leaded(kit, CF(55.5, 4, 48) * A(0, -90, 0), 10, 7, 3, { step = 2.2, frame = DARK })
		b(31, 56, 13.5, 13.8, 35, 61, "WoodPlanks", "#5f4630") for _, z in { 39, 44.5, 50, 55.5 } do b(31.5, 55, 12.5, 13.5, z - 0.4, z + 0.4, "Wood", DARK, NC) end
		for i = 0, 5 do for _, q in { { 36.05, 180 }, { 59.95, 0 } } do kit:prop("inner_panel", CF(33.9 + i * 3.84, 0, q[1]) * A(0, q[2], 0), nil, 1.6) end end for _, z in { 37.9, 41.2, 54.8, 58.1 } do kit:prop("inner_panel", CF(54.95, 0, z) * A(0, 90, 0), nil, 1.37) end for i = 0, 2 do kit:prop("inner_panel", CF(54.95, 0, 44.6 + i * 3.4) * A(0, 90, 0), nil, 1.3) end
		kit:prop("inner_rug", CF(44, 0.05, 48) * A(0, 90, 0), nil, 1.1) kit:prop("room_picture", CF(44, 7.6, 59.9), nil, 1.25)
		for i, q in { { 44, 48 }, { 38, 41 }, { 51.2, 52.4 } } do
			local x, z = q[1], q[2]
			b(x - 2.6, x + 2.6, 2.8, 3.05, z - 1.7, z + 1.7, "Wood", "#6b4a30") for _, sx in { -2.2, 2.2 } do for _, sz in { -1.3, 1.3 } do b(x + sx - 0.2, x + sx + 0.2, 0, 2.8, z + sz - 0.2, z + sz + 0.2, "Wood", DARK) end end
			kit:prop("hall_cloth", CF(x, 3.05, z)) kit:solid(CF(x, 1.5, z), V(5.2, 3, 3.4))
			for _, s in { -1, 1 } do prop("real_stool", x, 0, z + s * 3, 0, 1) end
			kit:prop("room_candlestick", CF(x + 2.15, 3.1, z + 1.2)) kit:prop("room_candlestick", CF(x - 2.15, 3.1, z - 1.2)) mark("Table" .. i, x, 3.1, z) mark("Trade" .. i .. "A", x, 0, z - 3.2, 180) mark("Trade" .. i .. "B", x, 0, z + 3.2, 0)
			lamp(x, 12.4, z, if i == 1 then 2.4 else 1.7, 22)
		end
		for _, x in { -31.6, 31.6 } do b(x - 1, x + 1, -0.6, 0.06, 37.3, 58.7, "Limestone", STONE[2]) end -- a worn sill where each arm meets the nave
		-- a small fire under the picture, the scales and the strongbox of the house over against it, velvet at the window
		for _, x in { 41.5, 46.5 } do b(x - 0.7, x + 0.7, 0, 5, 57.7, 60, "Limestone", STONE[1]) end b(40.4, 47.6, 5, 6.1, 57.5, 60, "Limestone", STONE[3]) b(40, 48, 6.1, 6.4, 57.2, 60, "Limestone", STONE[2]) b(42.2, 45.8, 0, 5, 59.4, 59.9, "Brick", "#2a1f1b") b(40.2, 47.8, 0, 0.22, 56, 59.5, "Slate", "#57504a")
		kit:solid(CF(44, 3, 58.8), V(7.4, 6, 2.6)) kit:prop("room_logs", CF(44, 0.24, 58.6)) kit:prop("real_embers", CF(44, 0.27, 58.5), nil, 1) fire(CF(44, 0.5, 58.4), 0.74)
		kit:light(CF(44, 1.9, 56.9), { color = "#ff8a3a", brightness = 2.6, range = 22 })
		kit:prop("room_goblet", CF(41.6, 6.4, 58.4)) kit:prop("room_goblet", CF(42.5, 6.4, 58.7), nil, 0.9) kit:prop("room_candlestick", CF(46.6, 6.4, 58.4), nil, 0.8)
		prop("counter_end", 46.5, 0, 37.6, 180, 1, { 5.6, 3.4, 2.7 }) kit:prop("scales", CF(45.3, 3.42, 37.6) * A(0, 180, 0)) kit:prop("ledger", CF(47.6, 3.42, 37.8) * A(0, 190, 0), nil, 0.9) prop("real_crate", 52.3, 0, 38, 165, 1, { 2.4, 2.4, 2.4 })
		kit:prop("room_clock", CF(53.6, 0, 59), nil, 1) for _, h in { { 0.42, 0.09, 62 }, { 0.62, 0.06, -80 } } do kit:box(CF(53.6, 7.27, 58.56) * A(0, 0, h[3]) * CF(0, h[1] / 2, 0), V(h[2], h[1], 0.03), "Metal", "#1a1512", NC) end kit:prop("room_drapes", CF(54.7, 11.9, 48) * A(0, 90, 0), nil, 1.35)
	end)

	kit:group("ProvingFloor", function() -- the arm at -X: sand, a fence, three straw men
		b(-56, -31.5, -0.8, -0.06, 35, 61, "Slate", "#2c2823") for i = 0, 4 do for j = 0, 4 do kit:prop(({ "hall_flags_a", "hall_flags_b", "hall_flags_c" })[(i * 2 + j) % 3 + 1], CF(-33.9 - i * 4.8, 0.02, 37.3 + j * 5.35) * A(0, ((i + j) % 2) * 180, 0)) end end kit:prop("hall_sand", CF(-43.5, 0, 48))
		wallX(35.5, -56, -31, 0, 17, 1, {}, "Limestone", STONE[1]) wallX(60.5, -56, -31, 0, 17, 1, {}, "Limestone", STONE[3]) wallZ(-55.5, 35, 61, 0, 17, 1, { { 40, 46, 9, 15 }, { 50, 56, 9, 15 } }, "Limestone", STONE[2])
		for _, z in { 43, 53 } do S.leaded(kit, CF(-55.5, 9, z) * A(0, 90, 0), 6, 6, 2, { step = 2.2, frame = DARK }) end
		b(-56, -31, 17, 17.3, 35, 61, "WoodPlanks", "#4f3a28") for _, z in { 39, 45, 51, 57 } do b(-55, -31.5, 15.9, 17, z - 0.45, z + 0.45, "Wood", DARK, NC) end
		for i = 0, 15 do local a = math.rad(i * 22.5 + 11.25) if i ~= 0 and i ~= 15 then local x, z = -43.5 + math.cos(a) * 10.2, 48 + math.sin(a) * 10.2 kit:prop("shop_rail_short", CF(x, 0, z) * A(0, 90 - i * 22.5 - 11.25, 0)) kit:solid(CF(x, 1.8, z) * A(0, 90 - i * 22.5 - 11.25, 0), V(4, 3.6, 0.4)) end end
		for i, z in { 42.5, 48, 53.5 } do local x = -50.6 + math.abs(z - 48) * 0.35 kit:prop("hall_straw_man", CF(x, 0.08, z) * A(0, -90, 0)) mark("Straw" .. i, x, 0.08, z, -90) end
		mark("Ring", -43.5, 0.08, 48) mark("RingA", -43.5, 0.08, 43, 180) mark("RingB", -43.5, 0.08, 53, 0)
		lamp(-43.5, 15.8, 48, 3, 34) lamp(-52, 15.8, 40, 1.3, 20) lamp(-52, 15.8, 56, 1.3, 20)
	end)

	kit:group("CarriageDoor", function() -- the far corner at -X: the Board beside it, the yard and the coach outside
		b(-59, -31.5, -0.9, -0.05, 68.6, 99.4, "Cobblestone", "#4b4742") b(-72, -58, -0.9, -0.08, 62, 106, "Cobblestone", "#433f3b", NC) wallZ(-71.5, 62, 106, 0, 13, 1, {}, "Limestone", STONE[2])
		for _, z in { 78.4, 91.6 } do b(-32.6, -30.6, 0, 13.4, z - 0.7, z + 0.7, "Limestone", STONE[3]) end b(-32.6, -30.6, 12.5, 14, 77.6, 92.4, "Limestone", STONE[1])
		kit:prop("hall_gate", CF(-32.3, 0, 79.2) * A(0, 14, 0)) kit:solid(CF(-35.1, 6, 78.5) * A(0, 14, 0), V(5.9, 12, 0.5)) kit:prop("hall_gate", CF(-32.3, 0, 90.8) * A(0, -14, 0)) kit:solid(CF(-35.1, 6, 91.5) * A(0, -14, 0), V(5.9, 12, 0.5))
		for _, z in { 76.7, 93.3 } do S.wallLantern(kit, CF(-30.9, 9.4, z) * A(0, -90, 0), { r = 17, b = 1.6, scale = 1 }) end
		wallX(69.5, -58, -32, 0, 9, 1, {}, "Limestone", STONE[2]) wallX(98.5, -58, -32, 0, 9, 1, {}, "Limestone", STONE[1]) wallZ(-58.5, 69, 99, 0, 9, 1, { { 78, 92, 0, 9 } }, "Limestone", STONE[3])
		kit:prop("hall_coach", CF(-45, 0, 85) * A(0, 180, 0)) kit:solid(CF(-44, 3.5, 85), V(7, 7, 3.6))
		mark("Coach", -45, 0, 85, 180) mark("Carriage", -31.6, 4, 85, 90) mark("CarriageSpot", -28, 0, 85, 90) for i = 1, 4 do mark("Party" .. i, -27 + (i % 2) * 2.4, 0, 81.4 + i * 1.5, 90) end
		b(-30.9, -30.6, 3, 9.4, 67, 76.4, "WoodPlanks", "#6b4a30") for _, z in { 67, 76.4 } do b(-31, -30.4, 0, 10, z - 0.25, z + 0.25, "Wood", DARK) end b(-31, -30.2, 9.4, 9.9, 66.6, 76.8, "Wood", DARK, NC)
		kit:prop("hall_papers", CF(-30.58, 6.2, 71.7) * A(0, -90, 0)) mark("Board", -30.55, 6.2, 71.7, -90) mark("BoardSpot", -26.4, 0, 71.7, 90)
		lamp(-27.5, SIDE - 0.9, 72, 1.1, 16) lamp(-27.5, SIDE - 0.9, 85, 1.2, 18) for _, q in { { -41, 74.5 }, { -51, 95 } } do kit:post(CF(q[1], 4.6, q[2]), 0.3, 9.2, "Wood", DARK) kit:prop("hall_lantern", CF(q[1] + 0.9, 9.4, q[2]), nil, 1) S.beam(kit, V(q[1], 9.3, q[2]), V(q[1] + 1.1, 9.5, q[2]), 0.2, 0.2, "Wood", DARK, NC) kit:light(CF(q[1] + 0.9, 7, q[2]), { color = "#ffb870", brightness = 2.2, range = 24 }) end
		-- across the yard the backs of two houses, somebody still up in each
		for i, q in { { -62, 76, 13, 10, 8 }, { -64, 93, 12, 11, 9 } } do
			local F = CF(q[1], 0, q[2]) * A(0, -90, 0)
			S.storey(kit, F, q[3], q[4], 5, S.TIMBER[i], S.PLASTER[i + 1], { wins = 2, kind = "a", lit = i == 1 })
			S.storey(kit, F * CF(0, q[4], -0.7), q[3] + 0.6, q[5], 5.5, S.TIMBER[i], S.PLASTER[i + 1], { wins = 2, kind = "b", lit = i == 2 })
			S.roofGable(kit, F * CF(0, q[4] + q[5], -0.7), q[3] + 0.6, 6, 50, S.TILES[i], { win = true, lit = i == 1 })
		end
		prop("real_barrel", -35.5, 0, 72.6, 20, 1, { 2.4, 3.4, 2.4 }) prop("real_crate", -38, 0, 72.4, 8, 1, { 2.4, 2.4, 2.4 }) kit:prop("real_sack", CF(-36.9, 0, 75), nil, 1) prop("real_well", -54, 0, 76, 0, 1, { 4, 3, 4 })
	end)

	kit:group("Banners", function() -- from the hammers, down both sides of the nave
		for i = 1, 7 do for _, s in { -1, 1 } do kit:prop("hall_banner", CF(s * 16.2, 25, i * 12) , { colors = { cloth = ({ "#a03a50", "#3f6f9c", "#4f7f5a" })[(i - 1) % 3 + 1] } }, 0.82) end end
	end)
	kit:group("Lights", function()
		for i, z in { 18, 48, 74 } do kit:prop("chandelier", CF(0, 30, z), nil, if i == 2 then 2 else 1.7) kit:post(CF(0, 37.2, z), 0.12, 14.6, "Metal", C.iron, NC) kit:light(CF(0, 20.5, z), { brightness = 2.6, range = 52, shadow = i ~= 2, color = "#ffce9e" }) end
		-- what floor and walls give back: without it every lamp is a hole in the dark (see lib/shop_light). Weak, wide, no shadows; the arms have their own
		local function back(x, y, z, bri, range, col) kit:light(CF(x, y, z), { color = col, brightness = bri, range = range, name = "Fill" }) end
		for _, z in { 14, 48, 80 } do back(0, 10, z, 0.55, 48, "#d8a488") end
		for _, z in { 28, 68 } do back(0, 34, z, 0.7, 46, "#b89a94") end
		for _, s in { -1, 1 } do for _, z in { 12, 72 } do back(s * 26, 7, z, 0.6, 34, "#d8a488") end end
		back(43, 7, 48, 0.8, 34, "#dca484") back(-43, 8, 48, 0.8, 36, "#d8ac8c")
		for _, x in { 11, -11 } do kit:tag("ShieldLight", (kit:light(CF(x, 17, 84), { brightness = 1.8, range = 26, color = "#ffc890" }))) end -- on the shields
	end)
	require("./lib/town").real(kit, Kit, { lane = false })
	for _, l in kit.model:GetDescendants() do if l:IsA("Light") then l:SetAttribute("Planned", true) end end -- these lamps are set by eye for this hall: Shared/LightPlan leaves them
	S.finish(kit)
	local O = Kit.offset("Area_hall") -- built at the origin, stands where the night places stand
	for _, p in kit.model:GetDescendants() do if p:IsA("BasePart") then p.CFrame = CF(O.X, O.Y, O.Z) * p.CFrame end end
	return kit.model
end
