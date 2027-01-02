--!nocheck
-- THE HALL OF THE WANDMAKERS' GUILD, GREY (talk/11_GUILD_HALL step 1). Sizes, ways and markers only: Day builds the real room on these. Owner: nights now, then Day.
-- x −60..60, z −36..36, floor 0, eaves 22, ridge 36. One comes in by the south doors (+Z). Hearth on the north wall, Wand Wall west, Proving Floor north-east, Trading Table south-east, board and carriage door east.
-- Markers: Arrive1..12 · Carriage · Board · Clerk · Case1..12 · Plinth1..3 · SeatA, SeatB · Ring · Shield1..13 · Hearth
return function(Kit)
	local kit = Kit.new("Area_hall", 77)
	local V, CF, A, look = Kit.V, Kit.CF, Kit.A, Kit.look
	local O = Kit.offset("Area_hall")
	local G = { "#8a8782", "#77746f", "#9a9690", "#5f5c58", "#a58a6a" }
	local function at(x, y, z, ry) return CF(O + V(x, y, z)) * A(0, ry or 0, 0) end
	local function box(x, y, z, w, h, d, c, ry) return kit:box(at(x, y + h / 2, z, ry), V(w, h, d), "SmoothPlastic", G[c or 1]) end
	local function mark(n, x, z, tx, tz) kit:marker(n, look(O + V(x, 0, z), O + V(tx, 0, tz))) end
	kit:box(at(0, -1, 0), V(124, 2, 76), "SmoothPlastic", G[2])
	-- walls: one doorway south (12 wide), one east (10 wide), tall windows west and north
	box(-34, 0, 37, 56, 22, 2, 1) box(34, 0, 37, 56, 22, 2, 1) box(0, 12, 37, 12, 10, 2, 1)
	box(61, 0, -14, 2, 22, 46, 1) box(61, 0, 27, 2, 22, 20, 1) box(61, 12, 13, 2, 10, 8, 1)
	box(0, 0, -37, 124, 22, 2, 1) box(-61, 0, 0, 2, 22, 76, 1)
	kit:solid(at(0, 6, 38.5), V(14, 14, 1)) kit:solid(at(62.5, 6, 13), V(1, 14, 12))
	box(0, 0, 37.6, 12, 12, 0.8, 5) box(61.6, 0, 13, 0.8, 12, 8, 5) -- the two doors, shut
	-- posts and trusses, six pairs, none in the way of the door or the hearth; the roof
	for i = -2.5, 2.5 do
		for _, s in { -1, 1 } do box(i * 17, 0, s * 20, 2, 22, 2, 4) end
		kit:box(at(i * 17, 22.6, 0), V(1.6, 1.6, 74), "SmoothPlastic", G[4])
		kit:box(at(i * 17, 29.5, 0), V(1.2, 13, 1.2), "SmoothPlastic", G[4])
	end
	for _, s in { -1, 1 } do kit:box(CF(O + V(0, 29, s * 18.5)) * A(s * 20.7, 0, 0), V(124, 1, 40.5), "SmoothPlastic", G[3]) end
	for _, x in { -61, 61 } do kit:box(at(x, 28.5, 0), V(2, 13, 40), "SmoothPlastic", G[1]) end
	-- 1 the hearth and the tables
	box(-9, 0, -34, 4, 12, 6, 4) box(9, 0, -34, 4, 12, 6, 4) box(0, 10, -34, 22, 4, 6, 4) box(0, 14, -35, 12, 16, 4, 4) box(0, 0, -34.5, 14, 0.6, 5, 4)
	kit:box(at(0, 1.6, -34.5), V(8, 2, 2.4), "Neon", "#ff9a48", { collide = false }) kit:light(at(0, 5, -30), { color = "#ffae6a", brightness = 2.4, range = 46 })
	for _, x in { -13, 13 } do box(x, 2.6, -4, 4, 0.4, 26, 5) box(x, 0, -15, 3, 2.6, 1, 5) box(x, 0, 7, 3, 2.6, 1, 5) for _, s in { -1, 1 } do box(x + s * 3.6, 0, -4, 1.4, 1.7, 26, 5) end end
	mark("Hearth", 0, -29, 0, 0) mark("Clerk", 15, 27, 0, 34) box(13, 0, 29, 3, 3.6, 5, 5)
	-- 2 the Wand Wall: twelve cases, three plinths
	for i = 1, 12 do local z = -31 + i * 4.8 box(-58.5, 0, z, 3, 3.2, 3.6, 5) kit:box(at(-58.5, 5.2, z), V(2.8, 4, 3.4), "SmoothPlastic", "#cfe0e4", { trans = 0.7 }) mark("Case" .. i, -54.5, z, -60, z) end
	for i = 1, 3 do box(-40, 0, -18 + i * 9, 3, 3.6, 3, 3) mark("Plinth" .. i, -36.5, -18 + i * 9, -40, -18 + i * 9) end
	-- 3 the Trading Table
	box(38, 2.4, 27, 7, 0.4, 4.5, 5) box(38, 0, 27, 1.6, 2.4, 1.6, 5) box(33, 0, 27, 2, 1.8, 2, 4) box(43, 0, 27, 2, 1.8, 2, 4)
	mark("SeatA", 33, 27, 38, 27) mark("SeatB", 43, 27, 38, 27)
	-- 4 the Proving Floor: a ring of rails with a way in
	for i = 1, 15 do local a = math.rad(i * 22.5 + 90) kit:box(CF(O + V(40 + math.cos(a) * 14, 1.7, -19 + math.sin(a) * 14)) * A(0, -i * 22.5 - 180, 0), V(5.4, 0.4, 0.4), "SmoothPlastic", G[5]) end
	mark("Ring", 40, -19, 40, 0)
	-- 5 the board and the carriage door
	box(59.4, 3, 24, 0.6, 6, 9, 5) mark("Board", 54, 24, 60, 24)
	kit:marker("Carriage", CF(O + V(58.5, 4, 13)))
	-- the thirteen shields, high on the long walls
	for i = 1, 13 do local n, x = i <= 7, if i <= 7 then -51 + (i - 1) * 17 else -42.5 + (i - 8) * 17 kit:box(at(x, 16, if n then -35.7 else 35.7), V(4, 5, 0.5), "SmoothPlastic", G[4]) kit:marker("Shield" .. i, at(x, 16, if n then -35 else 35)) end
	for i = 1, 12 do local c, r = (i - 1) % 4, (i - 1) // 4 mark("Arrive" .. i, -6 + c * 4, 31 - r * 3.6, -6 + c * 4, 0) end
	for _, p in { { -40, 0 }, { 0, 14 }, { 40, 22 }, { 40, -19 } } do kit:light(at(p[1], 15, p[2]), { color = "#ffd3a0", brightness = 1.5, range = 44 }) end
	return kit.model
end
