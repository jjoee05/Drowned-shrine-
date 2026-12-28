--!nocheck
-- Fronts of the shop (stages 1-5 share the same crooked little facade, it only grows), the yard next door and the neighbours that fill the rest of the plot.
local S = require("./shop_lib")
local F = {}
local C, NC = S.C, S.NC
-- toggled things every real shop has: SignOpen / SignClosed on the door, Shutters (night, siege)
local function doorSign(kit, cf)
	for _, k in { "Open", "Closed" } do
		S.toggle(kit, "Sign" .. k, k == "Open", function()
			for _, s in { -1, 1 } do kit:box(cf * kit.CF(s * 0.5, 0.55, 0), kit.V(0.04, 0.9, 0.04), "Metal", C.iron, { collide = false, shadow = false }) end
			kit:text(cf, kit.V(1.7, 0.75, 0.1), k == "Open" and "Open. Probably." or "Shut. Go home.", { back = k == "Open" and "#2f5b45" or "#6a2826", color = C.wax })
			kit:text(cf * kit.A(0, 180, 0) * kit.CF(0, 0, -0.11), kit.V(1.7, 0.75, 0.1), k == "Open" and "Shut. Go home." or "Open. Probably.", { back = k == "Open" and "#6a2826" or "#2f5b45", color = C.wax })
		end)
	end
end
-- o: x0,x1 outer walls, gh ground height, door x, bays {{x,w}}, boarded, paint, name, storeys {..}, roof
function F.front(kit, o)
	local V, CF, A, r = kit.V, kit.CF, kit.A, kit.r
	local x0, x1, gh = o.x0, o.x1, o.gh
	local W, cx = x1 - x0, (x0 + x1) / 2
	local tm, pl, paint = o.timber or "#54402f", o.plaster or "#cdb48c", o.paint or "#3f6d58"
	local B = CF(cx, 0, 0)
	local holes = { { o.door - cx - 2.5, o.door - cx + 2.5, 0, 8.5 } }
	for _, b in o.bays do table.insert(holes, { b[1] - cx - b[2] / 2, b[1] - cx + b[2] / 2, 2.8, 10.6 }) end
	S.wall(kit, B * CF(0, 0, 0.5), W, gh, 1, holes, "Plaster", o.boarded and "#a89673" or pl)
	kit:box(B * CF((x0 + o.door - 2.5) / 2 - cx, 0.7, -0.08), V(o.door - 2.5 - x0, 1.4, 0.4), "Limestone", "#857b6d")
	kit:box(B * CF((x1 + o.door + 2.5) / 2 - cx, 0.7, -0.08), V(x1 - o.door - 2.5, 1.4, 0.4), "Limestone", "#857b6d")
	-- posts
	local posts = { x0 + 0.45, x1 - 0.45, o.door - 3.4, o.door + 3.4 }
	for _, b in o.bays do table.insert(posts, b[1] - b[2] / 2 - 0.5) table.insert(posts, b[1] + b[2] / 2 + 0.5) end
	table.sort(posts)
	local last = -99
	for _, x in posts do
		if x - last > 0.9 then kit:box(CF(x, gh / 2, -0.12), V(0.8, gh, 0.75), "Wood", tm, { tilt = 0.3 }) end
		if x - last > 3 then S.beam(kit, CF(last + 0.4, gh - 4, -0.05).Position, CF(last + math.min(3, (x - last)) - 0.3, gh - 0.4, -0.05).Position, 0.36, 0.5, "Wood", tm, NC) end
		last = x
	end
	kit:box(B * CF(0, gh - 0.4, -0.2), V(W + 0.5, 0.9, 0.9), "Wood", tm)
	-- door
	local d = CF(o.door, 0, 0)
	kit:box(d * CF(0, 0.04, -0.9), V(6.4, 0.3, 1.9), "Limestone", "#9a9080")
	for _, s in { -1, 1 } do kit:box(d * CF(s * 2.72, 4.4, 0.35), V(0.45, 8.8, 1.7), "Wood", paint) end
	kit:box(d * CF(0, 8.75, 0.35), V(5.9, 0.5, 1.7), "Wood", paint)
	for _, s in { -1, 1 } do kit:prop("corbel", d * CF(s * 2.9, 10.3, -0.4), nil, 1.05) kit:box(d * CF(s * 1.85, 11.1, -1.5) * A(0, 0, -s * 33), V(4.7, 0.34, 3.3), "RoofShingles", "#6b4a3a", { collide = false }) end
	S.beam(kit, CF(o.door, 12.4, -3.1).Position, CF(o.door, 12.4, 0).Position, 0.4, 0.4, "Wood", tm, NC)
	if o.boarded then
		kit:prop("door_shop", d * CF(-2.5, 0, 0.35), { colors = { paint = "#55685c" } })
		for i, q in { { 2.6, 6 }, { 5, -9 }, { 7, 4 } } do kit:box(d * CF(r(-0.2, 0.2), q[1], -0.62 - i * 0.02) * A(0, 0, q[2]), V(7, 0.8, 0.16), "WoodPlanks", kit.pick({ "#8a7a62", "#77684f", "#94846a" }), { collide = false }) end
		S.frame(kit, d * CF(0.2, 5.9, -0.85) * A(0, 0, -5), "SHUT. By order. Ask no one.", 1.9, 1.2)
		kit:box(d * CF(0, 4.3, 1.1), V(5.2, 8.6, 0.2), "SmoothPlastic", "#0e0b0a")
	else
		local g = kit:group("FrontDoor", function() kit:prop("door_shop", d * CF(-2.45, 0.02, 0.9) * A(0, o.ajar or -72, 0), { colors = { paint = paint } }) end)
		kit:attr(g, "Hinge", d * CF(-2.45, 0.02, 0.9)) -- closed pose; opens by turning -72 deg about Y
		kit:tag("FrontDoor", g)
		doorSign(kit, d * CF(3.9, 5.6, -0.62))
		S.wallLantern(kit, d * CF(-3.6, 11, -0.4), { r = 17, b = 1.1 })
	end
	-- bays
	for bi, b in o.bays do
		local c, w, dp = CF(b[1], 0, 0), b[2], 2.5
		kit:box(c * CF(0, 1.3, -dp / 2), V(w + 0.4, 2.6, dp), "Wood", tm)
		local n = math.floor(w / 3 + 0.5)
		for i = 1, n do kit:box(c * CF(-w / 2 + (i - 0.5) * w / n, 1.45, -dp - 0.05), V(w / n - 0.6, 1.6, 0.16), "Wood", paint, { vary = 0.1, collide = false, shadow = false }) end
		kit:box(c * CF(0, 2.7, -dp / 2 + 0.3), V(w + 0.9, 0.3, dp + 1.7), "Wood", paint)
		for _, s in { -1, 1 } do kit:box(c * CF(s * (w / 2 - 0.05), 6.7, -dp + 0.1), V(0.5, 7.8, 0.5), "Wood", paint) kit:box(c * CF(s * (w / 2), 6.7, -dp / 2 + 0.2), V(0.06, 7.6, dp - 0.6), "Glass", "#b9c8e8", { trans = 0.82, shadow = false }) kit:box(c * CF(s * (w / 2), 8.1, -dp / 2), V(0.22, 0.24, dp), "Wood", paint, NC) end
		if o.boarded then
			kit:box(c * CF(0, 6.7, -0.1), V(w, 7.8, 0.2), "SmoothPlastic", "#0e0b0a")
			S.leaded(kit, c * CF(0, 2.95, -dp + 0.1), w - 0.5, 7.4, n, { frame = "#5a6b60", glass = "#3a4048", step = 1.5 })
			for i = 0, 4 do kit:box(c * CF(r(-0.4, 0.4), 3.9 + i * 1.5, -dp - 0.75 - (i % 2) * 0.1) * A(0, 0, r(-7, 7)), V(w + r(0.2, 1.6), 0.95, 0.16), "WoodPlanks", kit.pick({ "#8a7a62", "#77684f", "#94846a", "#6c5f4a" }), { collide = false }) end
		else
			S.leaded(kit, c * CF(0, 2.95, -dp + 0.1), w - 0.5, 7.4, n, { frame = paint, step = o.step or 1.15 })
			S.toggle(kit, "Shutters", false, function() for i = 0, n - 1 do kit:box(c * CF(-w / 2 + (i + 0.5) * w / n, 6.7, -dp - 0.75), V(w / n - 0.1, 7.6, 0.2), "WoodPlanks", tm) kit:box(c * CF(-w / 2 + (i + 0.5) * w / n, 6.7, -dp - 0.9), V(w / n - 0.4, 0.4, 0.14), "Metal", C.iron) end end)
		end
		kit:box(c * CF(0, 10.75, -dp / 2 + 0.1), V(w + 0.8, 0.5, dp + 1), "Wood", tm)
		kit:wedge(c * CF(0, 11.7, -dp / 2 - 0.25), V(w + 1.2, 1.5, dp + 0.9), "RoofShingles", "#6b4a3a", { collide = false })
	end
	-- name board
	if o.name then
		local n = o.name
		kit:box(CF(n.x, n.y, -2.1) * A(-3, 0, o.boarded and -2.4 or 0.4), V(n.w + 0.7, 2.6, 0.35), "Wood", tm, { collide = false })
		kit:text(CF(n.x, n.y, -2.34) * A(-3, 0, o.boarded and -2.4 or 0.4), V(n.w, 2, 0.2), n.text, { back = o.boarded and "#5d6a60" or "#27463a", color = o.boarded and "#a89c7c" or "#f0cf7f", font = "Fondamento" })
		for _, s in { -1, 1 } do kit:box(CF(n.x + s * n.w * 0.42, n.y + 0.2, -1), V(0.2, 0.3, 2.2), "Metal", C.iron, NC) end
	end
	-- upper floors + roof
	local y, f = gh, 0
	for _, fl in o.storeys do
		f += fl.out or 1.4
		local G = B * CF(0, y, -f) * A(0, 0, r(-1, 1) * (o.crook or 1))
		S.storey(kit, G, W, fl.h, (o.d or 12) + f, tm, o.boarded and "#a89673" or pl, fl)
		local nk = fl.corbels or math.floor(W / 7) + 1
		for k = 0, nk - 1 do kit:prop("corbel", G * CF(-W / 2 + 0.5 + k * (W - 1) / (nk - 1), 0.05, fl.out or 1.4), nil, 0.9) end
		kit:box(G * CF(0, -0.12, (fl.out or 1.4) / 2), V(W, 0.24, fl.out or 1.4), "WoodPlanks", tm, { collide = false })
		y += fl.h
	end
	local G = B * CF(0, y, -f) * A(0, 0, r(-0.8, 0.8))
	return G, W, (o.d or 12) + f, tm, pl, y
end
-- the little shop, stages 1-3. boarded = as we find it
function F.tiny(kit, boarded)
	local CF, A = kit.CF, kit.A
	local tiles = S.TILES[1]
	local G, W, D, tm, pl = F.front(kit, {
		x0 = -15, x1 = 15, gh = 13.2, door = -8, bays = { { 5, 11 } }, boarded = boarded, crook = 1.5,
		name = { x = 4.6, y = 13.6, w = 14, text = boarded and "A. W CK — W NDS, est. 15 " or "The Crooked Wand" },
		storeys = { { h = 8, out = 1.7, wins = 4, kind = "a", lit = not boarded and nil or false, boxes = not boarded and 0.8 or nil } },
	})
	local Hh = S.roofSide(kit, G, W, D, 52, tiles, { timber = tm, plaster = pl, seg = 3 })
	S.dormer(kit, G * CF(-6.5, 1.6, 1.4), tm, pl, tiles)
	S.dormer(kit, G * CF(6.5, 1.6, 1.4), tm, pl, tiles)
	S.chimney(kit, G * CF(11.5, Hh * 0.5, 7), 9, { smoke = not boarded, w = 3 })
	if boarded then
		kit:box(CF(0, 6.6, 7), kit.V(30, 13.2, 12), "Plaster", "#a89673", { shadow = false })
		for i, q in { { -11.9, 10.2 }, { 12.6, 7 } } do kit:prop("ivy_patch", CF(q[1], q[2], -0.5)) end
	else
		kit:prop("sign_wand", CF(-12.6, 14.4, -2.2))
	end
end
-- long back building behind the front roof
function F.rear(kit, x0, x1, z0, z1, h, o)
	local V, CF, A = kit.V, kit.CF, kit.A
	local cx, W, cz, L = (x0 + x1) / 2, x1 - x0, (z0 + z1) / 2, z1 - z0
	local Hh = W / 2 * math.tan(math.rad(o and o.pitch or 32))
	for _, s in { -1, 1 } do
		kit:wedge(CF(cx + s * W / 4, h + Hh / 2, cz) * A(0, -90 * s, 0), V(L, Hh, W / 2), "RoofShingles", s < 0 and "#5c3f33" or "#6b4a3a", { shadow = true })
	end
end
-- walled yard east of the shop: x from..45. what you see from the side window: sky, roofs, a tree, stacked timber
function F.yard(kit, x)
	local V, CF, A, r = kit.V, kit.CF, kit.A, kit.r
	local W, cx = 45 - x, (45 + x) / 2
	kit:box(CF(cx, -0.55, 22), V(W, 1, 46), "Ground", "#4a4030")
	kit:box(CF(cx, 0, 26), V(W - 3, 0.3, 30), "Grass", "#4f5a3a", { shadow = false })
	local gx = x + W * 0.34
	for _, q in { { x, gx - 2.6 }, { gx + 2.6, 45 } } do
		if q[2] - q[1] > 0.4 then
			kit:box(CF((q[1] + q[2]) / 2, 3.2, 0.6), V(q[2] - q[1], 6.4, 1.1), "Brick", "#7a5545")
			kit:box(CF((q[1] + q[2]) / 2, 6.6, 0.6), V(q[2] - q[1], 0.45, 1.6), "Limestone", "#948a79")
		end
	end
	for _, s in { -1, 1 } do kit:box(CF(gx + s * 2.7, 4.2, 0.5), V(1.1, 8.4, 1.5), "Limestone", "#948a79") kit:ball(CF(gx + s * 2.7, 9, 0.5), 1.3, "Limestone", "#a59c8b") end
	for i = -3, 3 do kit:post(CF(gx + i * 0.68, 3.5, 0.5), 0.2, 6.6 + 1.2 * math.cos(i * 0.5), "Metal", C.iron, { collide = false }) end
	for _, y in { 1.4, 5.6 } do kit:box(CF(gx, y, 0.5), V(4.6, 0.22, 0.24), "Metal", C.iron) end
	kit:solid(CF(gx, 5, 0.5), V(5, 10, 0.5))
	kit:prop("tree_twisted", CF(math.min(39, cx + 5), 0, 27) * A(0, 40, 0), nil, 0.62)
	for i = 0, 8 do kit:cyl(CF(44 - W * 0.12 - r(0, 0.5), 0.7 + math.floor(i / 3) * 1.05, 13 + (i % 3) * 1.15 + math.floor(i / 3) * 0.5) * A(0, 0, 0), 1.1, math.min(7, W * 0.4), "Wood", kit.pick({ "#6b5038", "#5c4632", "#7a5c40" }), { collide = false }) end
	kit:prop("barrel", CF(x + 2, 0, 22)) kit:prop("bucket", CF(x + 3.6, 0, 20.4)) kit:prop("bush_a", CF(44, 0, 22)) kit:prop("bush_b", CF(cx, 0, 40), nil, 1.3)
	kit:box(CF(cx, 3.4, 44.6), V(W, 6.8, 1), "Brick", "#71503f") kit:box(CF(44.6, 3.4, 28), V(0.8, 6.8, 33), "Brick", "#7a5545")
	kit:prop("lantern_hang", CF(gx, 8.2, 1.6), nil, 0.8) kit:box(CF(gx, 8.3, 0.7), V(0.14, 0.14, 2), "Metal", C.iron, NC) kit:box(CF(gx, 8.3, 0.5), V(5, 0.16, 0.16), "Metal", C.iron, NC)
	kit:light(CF(gx, 5.6, 2.2), { brightness = 0.8, range = 17, name = "StreetLight" })
end
-- houses west of the shop, x -45..to
function F.west(kit, to)
	local CF, V = kit.CF, kit.V
	local W = to + 45
	local function button(c, w)
		S.house(kit, CF(c, 0, 0), { w = w, gh = 11, roof = "gable", tiles = 2, plaster = "#d8c6a0", timber = "#5b4736", crook = 1.5, corb = 2,
			floors = { { h = 8, wins = w > 18 and 3 or 2, kind = "a", out = 1.5, lit = true, boxes = 0.6 }, { h = 7, wins = w > 18 and 3 or 2, kind = "c", out = 1.1, wy = 4 } }, chimneys = { { w * 0.28, 7, 3, 9, true } },
			ground = function(b, tm)
				S.door(kit, b * CF(w / 2 - 3.9, 0, 0), { simple = true, paint = "#8a3f3a", timber = tm })
				S.bay(kit, b * CF(-3, 0, 0), w - 8.4, 9, { paint = "#8a3f3a", goods = "cloth", timber = tm })
				S.fascia(kit, b * CF(0, 10.05, -0.5), w - 2, "Bagshot's Buttons", { back = "#6a2f2c" })
			end })
	end
	if W > 26 then
		button(-38 + 0.1, 13.8)
		S.house(kit, CF((to - 31) / 2, 0, 0), { w = to + 31 - 0.2, gh = 10.6, roof = "side", tiles = 4, plaster = "#c2a27c", crook = 1.5, corb = 2,
			floors = { { h = 8, wins = 2, kind = "d", out = 1.4 }, { h = 7, wins = 2, kind = "a", out = 1.1, lit = true } }, dormers = { 0 }, chimneys = { { -4, 6, 4, 9 } },
			ground = function(b, tm)
				S.door(kit, b * CF(-4.6, 0, 0), { simple = true, paint = "#3d5a6b", timber = tm })
				S.bay(kit, b * CF(2.6, 0, 0), 8.4, 8.6, { paint = "#3d5a6b", goods = "books", timber = tm })
				S.fascia(kit, b * CF(0, 9.65, -0.5), 13.4, "Spells, Second-hand", { back = "#2c4552" })
			end })
	else
		button((to - 45) / 2, W - 0.2)
	end
end
return F
