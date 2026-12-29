--!nocheck
-- Fronts of the shop (stages 1-5 share the same crooked little facade, it only grows), the yard next door and the neighbours that fill the rest of the plot.
local S = require("./shop_lib")
local L = require("./lane_bay")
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
		local g = kit:group("FrontDoor", function() kit:prop(o.leaf or "door_shop", d * CF(-2.45, 0.02, 0.9) * A(0, o.ajar or -72, 0), { colors = { paint = paint } }) end)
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
-- the little shop, stages 1-3: "A. Wick, Wands" as we find it (boarded = asleep), "The Crooked Wand" once it is ours (awake).
-- Shape: art/models/front_shop.mjs (the building), front_state.mjs (what differs asleep / awake + loose pieces). Approved elevation: 28 Dec.
-- Extra tags for code that wants to animate it (nothing depends on them): ShopWake (attribute WakeOrder 1..6: circle, marks, windows, eye, dragon, blossom + star),
-- ShopFloat (attributes Bob = studs up and down, Phase, Spin = degrees per second), LitWindow (attribute Lit) as everywhere else.
local ASLEEP = {
	slateA = "#566a80", slateB = "#4a5a70", slateC = "#5d7470",
	plaster = "#a89f86", tower = "#4c6076", timber = "#6c5b4c", gold = "#7d6f52", paint = "#6f8877", wand = "#7d756a",
	dragon = "#767f7d", dragon2 = "#868f8c", belly = "#8f938c", horn = "#a3a498", wing = "#666b6e", crystal = "#5f7d86", moon = "#a3a08c",
	paneA = "#0f141d", paneB = "#0c1018", paneC = "#141a25", glassA = "#0d1c22", glassB = "#0c1320", glassC = "#1a1513", glassD = "#0a101a", glassE = "#101c1a", star = "#1a1f29", amber = "#12161c", teal = "#10181c",
}
-- the building leans: same curve as sway() in art/models/front_lib.mjs (mirrored). x of something that hangs on it at height y
local function lean(x, y)
	local d = math.max(0, y - 12)
	return x - 2.1 * math.sin(d / 8.6) * math.min(1, d / 13)
end
local function wake(kit, inst, order)
	kit:tag("ShopWake", inst)
	kit:attr(inst, "WakeOrder", order)
end
local function float(kit, bob, spin, fn)
	local g = kit:group("Float", fn)
	kit:tag("ShopFloat", g)
	kit:attr(g, "Bob", bob)
	kit:attr(g, "Phase", kit.r(0, 6))
	kit:attr(g, "Spin", spin or 0)
	return g
end
local function sparks(kit, cf, size, color, rate, life, fall)
	local rx = kit.roblox
	local key = rx.NumberSequenceKeypoint.new
	return kit:emitter(cf, {
		Rate = rate, Lifetime = rx.NumberRange.new(life * 0.6, life), Speed = rx.NumberRange.new(0.2, 0.7), SpreadAngle = rx.Vector2.new(180, 180), Rotation = rx.NumberRange.new(0, 360), RotSpeed = rx.NumberRange.new(-40, 40),
		Color = rx.ColorSequence.new(rx.Color3.fromHex(color)), LightEmission = 0.8, LightInfluence = 0.2, Acceleration = kit.V(0.15, fall, -0.1),
		Size = rx.NumberSequence.new({ key(0, 0.05), key(0.2, 0.32), key(1, 0.05) }), Transparency = rx.NumberSequence.new({ key(0, 1), key(0.15, 0.1), key(0.8, 0.3), key(1, 1) }),
	}, size)
end
-- bought in the catalogue and seen from the street. Built hidden, as ShopToggle groups with Key "Up_<Items.upgrades id>"; client/ShopFront shows what has been bought. Nothing in them collides.
local function bought(kit)
	local name = kit.model.Name
	local at = name == "Shop1" and { 12.6, -6.2, -14 } or name == "Shop2" and { -13.2, -4.4, 12 } or { -13, -5.6, 14 } -- clear of every marker in lib/shop_plan.luau
	S.toggle(kit, "Up_sandwich_board", false, function() kit:prop("front_board", kit.CF(at[1], 0, at[2]) * kit.A(0, at[3], 0)) end)
end
-- THE SHOP AWAKE, REAL (stages 3 to 6): a timber-framed front from F.front, two jettied storeys as a thin face in front of the rooms, a tiled roof. Same door, same bay, same holes as before,
-- so the rooms behind fit. What wakes: the lantern over the name (WakeOrder 6). What floats: three wands turning in the window, because it is that kind of shop.
function F.awake(kit)
	local V, CF, A = kit.V, kit.CF, kit.A
	local G, W, D, tm, pl = F.front(kit, { x0 = -15, x1 = 15, gh = 12.6, door = -8, bays = { { 5, 11 } }, d = 0.4, leaf = "front_door", timber = "#4a3a2c", plaster = "#cdb48c", paint = "#2f5a48",
		name = { x = 5, y = 14.1, w = 13, text = "The Crooked Wand" },
		storeys = { { h = 8.5, wins = 4, kind = "a", out = 1.3, lit = true, boxes = 0.5 }, { h = 7, wins = 3, kind = "b", out = 1.0, lit = true } } })
	S.roofSide(kit, G, W, D + 6, 50, S.TILES[2], { timber = tm, plaster = pl })
	S.chimney(kit, G * CF(9, 3, 4), 8, { smoke = true })
	for i, x in { 1.6, 5, 8.4 } do
		kit:prop("wand_cushion", CF(x, 2.86, -1.4), nil, 1.35)
		float(kit, 0.12, 14, function() kit:prop("wand_" .. ({ "g", "j", "e" })[i], CF(x, 4.7, -1.4) * A(0, 90, 20), nil, 0.9) end)
	end
	kit:prop("wandbox_stack", CF(3.2, 2.84, -0.5), nil, 1.1) kit:prop("candle_cluster", CF(9.6, 2.84, -0.7), nil, 1) kit:prop("shop_boxrow_a", CF(0.9, 2.84, -0.4))
	kit:light(CF(5, 6.8, -0.9), { color = "#ffc27a", brightness = 1.5, range = 18, shadow = true, name = "ShopLight" })
	S.wallLantern(kit, CF(13.2, 9.6, -0.6), { r = 15, b = 0.9 })
	kit:light(CF(1.2, 5.2, -1.6), { color = "#ffb070", brightness = 0.8, range = 9, name = "ShopLight" }) kit:light(CF(8.8, 5.2, -1.6), { color = "#ffb070", brightness = 0.8, range = 9, name = "ShopLight" }) -- the candles in the window
	local lan = kit:prop("real_lantern", CF(-3.6, 12.3, -2.7) * A(0, 30, 0))
	for _, p in lan:GetChildren() do if p:IsA("BasePart") then wake(kit, p, 6) end end
	kit:light(CF(-3.6, 12.7, -3), { color = "#ffb46b", brightness = 1.6, range = 16, name = "StarLight" })
end
-- THE SHUT SHOP, REAL: a house of the lane (S.house; a map that ends with Town.real gives it real timber, plaster and tiles), dark, door and bay boarded these fifteen years
function F.shut(kit)
	local V, CF, A = kit.V, kit.CF, kit.A
	L.house(kit, CF(0, 0, 0), { corb = 2, w = 29.4, gh = 12, d = 11, roof = "side", tiles = 2, plaster = "#b5a27c", timber = "#3f3530", pitch = 50,
		floors = { { h = 8.5, wins = 4, kind = "a", out = 1.3 }, { h = 7, wins = 3, kind = "b", out = 1.0 } }, dormers = { -6, 6 }, chimneys = { { 5, 7, 5, 9, false } },
		ground = function(b, tm)
			L.bay(kit, b * CF(6.8, 0, 0), "shut", { paint = "#3d4a44", dark = true })
			S.door(kit, b * CF(-3.2, 0, 0), { paint = "#3d4a44", timber = tm })
			S.fascia(kit, b * CF(0, 10.95, -0.5), 24, "A. Wick — Wands", { back = "#2f3a36" })
			for _, q in { { 6.8, 3.2, 7, 9.8, -1.55 }, { 6.8, 5.6, -5, 9.8, -1.55 }, { 6.8, 7.6, 3, 9.8, -1.55 }, { -3.2, 3.0, -6, 4.8, -0.4 }, { -3.2, 5.4, 8, 4.8, -0.4 } } do
				kit:box(b * CF(q[1], q[2], q[5]) * A(0, 0, q[3]), V(q[4], 0.7, 0.14), "Wood", "#7a6248", { collide = false })
			end
			S.frame(kit, b * CF(-8.6, 5.6, -0.25) * A(0, 0, -5), "SHUT. By order. Ask no one.", 1.9, 1.2)
		end }, { L.hole(6.8, "shut") })
end
function F.tiny(kit, boarded)
	bought(kit)
	local V, CF, A = kit.V, kit.CF, kit.A
	local O = CF(0, 0, 0)
	local stage2 = kit.model.Name == "Shop2" -- the cart's workbench and barrel stand where the crystals grow
	if boarded then F.shut(kit) else F.awake(kit) end
	if true then return end -- the cartoon shell below is no longer built (Jamie, 28 Dec 21:56); kept for its measurements until the real front is settled -- stages 1 and 2: a real shut house, not the cartoon shell (Jamie, 28 Dec 21:41, 21:56; old PM chat)
	-- what you bump into (and what the room behind sees of this wall)
	S.wall(kit, CF(0, 0, 0.5), 30, 12.6, 1, { { -10.5, -5.5, 0, 8.4 }, { -0.5, 10.5, 2.8, 10.6 } }, "Plaster", boarded and "#a89673" or "#cdb48c")
	kit:solid(CF(5, 5.4, -1.15), V(12, 10.8, 2.3)) kit:solid(CF(-2.75, 6, -0.9), V(2.3, 12, 1.8)) kit:solid(CF(-8, 0.14, -1), V(6.6, 0.28, 2))
	local base = kit:prop("front_base", O, boarded and { colors = ASLEEP } or nil)
	kit:prop("front_base2", O, boarded and { colors = ASLEEP } or nil)
	for _, p in base:GetChildren() do
		if string.match(p.Name, "^[ps]%d%d+$") or string.match(p.Name, "^star") then
			kit:tag("LitWindow", p)
			kit:attr(p, "Lit", not boarded)
			if not boarded then wake(kit, p, 3) end
		end
	end
	if boarded then
		kit:prop("front_asleep", O)
		kit:prop("front_door", CF(-10.31, 0.1, 0.25), { colors = { paint = "#6f8877", gold = "#7d6f52", paneA = "#1a2230", paneB = "#141b27", paneC = "#202a3a" } })
		kit:box(CF(5, 6.7, 1.05), V(11.4, 8.4, 0.2), "SmoothPlastic", "#0e0b0a") kit:box(CF(-8, 4.3, 1.1), V(5.2, 8.6, 0.2), "SmoothPlastic", "#0e0b0a")
		kit:box(CF(0, 6.6, 7), V(30, 13.2, 11.6), "Plaster", "#a89673", { shadow = false })
		S.frame(kit, CF(-7.9, 5.75, -1.42) * A(0, 0, -5), "SHUT. By order. Ask no one.", 1.9, 1.2)
		kit:prop("front_study", CF(lean(16.6, 44), 44.6, 3) * A(3, 12, -4), { colors = ASLEEP })
		if not stage2 then for _, q in { { 16.7, -1.3, 0.8, 20 }, { -14.6, -1.3, 0.62, 200 } } do kit:prop("front_crystals", CF(q[1], 0, q[2]) * A(0, q[4], 0), { colors = ASLEEP }, q[3]) end end
		return
	end
	-- awake -----------------------------------------------------------------------------------------------------------
	local up = kit:prop("front_awake", O)
	for _, p in up:GetChildren() do
		local n = p.Name
		local k = string.match(n, "^marks") and 2 or string.match(n, "^eye") and 4 or string.match(n, "^dragon") and 5 or string.match(n, "^blossom") and 6
		if k then wake(kit, p, k) end
	end
	local hinge = CF(-10.31, 0.1, 0.45)
	local g = kit:group("FrontDoor", function() kit:prop("front_door", hinge * A(0, -72, 0)) end)
	kit:attr(g, "Hinge", hinge) -- closed pose; opens by turning -72 deg about Y
	kit:tag("FrontDoor", g)
	doorSign(kit, CF(-12, 5.5, -0.95))
	S.toggle(kit, "Shutters", false, function()
		for i = 0, 4 do
			local x = 5 - 4.4 + i * 2.2
			local z = -1.15 - 1.5 * math.max(0, 1 - ((x - 5) / 5.6) ^ 2)
			local h = (i == 0 or i == 4) and 6.6 or 7.7
			kit:box(CF(x, 2.9 + h / 2, z), V(2.15, h, 0.2), "WoodPlanks", "#6b5138", { tilt = 0.4 })
			for _, y in { 4, 2 + h - 0.6 } do kit:box(CF(x, y, z - 0.14), V(1.9, 0.34, 0.1), "Metal", C.iron) end
		end
	end)
	-- the window display: three wands on velvet, books, a scrying orb on a chain
	for i, x in { 1.6, 5, 8.4 } do
		local z = -0.75 - 1.1 * math.max(0, 1 - ((x - 5) / 5.6) ^ 2)
		kit:prop("wand_cushion", CF(x, 2.86, z) * A(0, 0, 0), nil, 1.35)
		kit:prop("wand_" .. ({ "g", "j", "e" })[i], CF(x + 1.3, 3.5, z) * A(0, 90, 6), nil, 0.9)
	end
	kit:prop("wandbox_stack", CF(3.2, 2.84, 0.1), nil, 1.1) kit:prop("book_stack", CF(6.8, 2.84, 0.1), nil, 1.4) kit:prop("candle_cluster", CF(9.9, 2.84, -0.2), nil, 1) kit:prop("shop_boxrow_a", CF(0.9, 2.84, 0.2), nil, 0.8)
	kit:post(CF(5, 9.4, -1.1), 0.06, 2.2, "Metal", C.brass, NC) kit:ball(CF(5, 7.6, -1.1), 1.35, "Glass", "#7fe0d4", { trans = 0.25, collide = false, shadow = false }) kit:ball(CF(5, 7.6, -1.1), 0.55, "Neon", "#58b8ac", NC)
	kit:light(CF(5, 6.8, -0.9), { color = "#ffc27a", brightness = 1.5, range = 18, shadow = true, name = "ShopLight" })
	kit:light(CF(lean(6.8, 26), 25.5, -5), { color = "#ffce8a", brightness = 0.9, range = 20, name = "ShopLight" }) kit:light(CF(lean(-8.7, 25), 24.6, -5.6), { color = "#ffc27a", brightness = 0.8, range = 16, name = "ShopLight" })
	S.wallLantern(kit, CF(-13.3, 9.4, -0.6), { r = 17, b = 1.1 }) S.wallLantern(kit, CF(13.2, 9.6, -0.6), { r = 15, b = 0.9 })
	S.smoke(kit, CF(lean(13.2, 38), 39.6, 3))
	-- magic: the star in its orrery, the circle on the flagstones, crystals, mushrooms, everything that drifts
	local star = CF(lean(-4.1, 40.4), 40.4, 0.1)
	wake(kit, float(kit, 0.15, 8, function() kit:prop("front_orrery", star * A(0, 20, 0)) end), 6)
	kit:light(star * CF(0, 0, -1.5), { color = "#ffeab0", brightness = 1.6, range = 26, name = "StarLight" })
	sparks(kit, star, V(5, 4, 5), "#ffeeb8", 7, 4, -0.5) sparks(kit, star * CF(2, 8, 0), V(26, 5, 8), "#a8f0e4", 5, 12, -0.55)
	wake(kit, kit:prop("front_circle", CF(-4.4, 0.03, -5)), 1) kit:light(CF(-4.4, 1.2, -5), { color = "#58d8c8", brightness = 0.7, range = 12, name = "CircleLight" })
	for _, q in { { 16.9, -1.5, 1, 20 }, { -14.5, -1.5, 0.85, 200 }, { -0.75, -1.7, 0.42, 80 } } do kit:prop("front_crystals", CF(q[1], 0, q[2]) * A(0, q[4], 0), nil, q[3]) end
	kit:light(CF(16, 2.4, -3), { color = "#58d8c8", brightness = 0.7, range = 11, name = "CrystalLight" })
	for _, q in { { 12.4, -1.5, 1, 0 }, { -11.9, -2.2, 0.8, 140 }, { -4.6, -1.5, 0.55, 40 } } do kit:prop("front_mushrooms", CF(q[1], 0, q[2]) * A(0, q[4], 0), nil, q[3]) end
	float(kit, 0.7, 0, function() kit:prop("front_study", CF(lean(16.6, 44), 44.6, 3) * A(2, 12, -3)) kit:prop("lantern_hang", CF(lean(14.2, 54), 54.6, 1.8), nil, 0.8) end)
	kit:light(CF(lean(16, 48), 47.6, -1.6), { color = "#ffc27a", brightness = 0.8, range = 13, name = "StudyLight" })
	local prev
	for i = 0, 9 do -- chain from the study's keel to the chimney
		local t = i / 9
		local p = V(16.2 + (12.2 - 16.2) * t, 39.4 + (37.9 - 39.4) * t - 2.6 * math.sin(t * math.pi), 3)
		if prev then S.beam(kit, prev, p, 0.13, 0.13, "Metal", C.brass, NC) end
		prev = p
	end
	for i, q in { { 14.2, 33, -3, 1.1 }, { 15.6, 36, -3.6, 0.95 }, { 14.6, 39, -4, 1 }, { 16.2, 42, -3.6, 0.9 }, { 18.6, 20, -5, 1.2 }, { 20, 27, -4, 1.1 }, { -18.6, 38, -5, 1.1 }, { 9.5, 17.5, -7.5, 1.05 }, { -12.6, 21, -8, 1.1 } } do
		float(kit, 0.45, 0, function() kit:prop("front_book", CF(q[1], q[2], q[3]) * A(kit.r(-45, -20), kit.r(-40, 40), kit.r(-14, 14)), { colors = { cover = kit.pick({ "#8a2030", "#2f6b52", "#2c4a80", "#8a5a22" }) } }, q[4]) end)
	end
	for _, q in { { 18, 12.5, -4 }, { 12.8, 20.5, -6.6 }, { 1.2, 16, -8 }, { -13.4, 15.5, -7.6 }, { 19.6, 33, -3 }, { -16, 44, -3 }, { 7.6, 13.6, -8.6 } } do float(kit, 0.35, 0, function() kit:prop("candle", CF(q[1], q[2], q[3]), nil, 1.7) end) end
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
		L.house(kit, CF(c, 0, 0), { w = w, gh = 11, roof = "gable", tiles = 2, plaster = "#d8c6a0", timber = "#5b4736", crook = 1.5, corb = 2,
			floors = { { h = 8, wins = w > 18 and 3 or 2, kind = "a", out = 1.5, lit = true, boxes = 0.6 }, { h = 7, wins = w > 18 and 3 or 2, kind = "c", out = 1.1, wy = 4 } }, chimneys = { { w * 0.28, 7, 3, 9, true } },
			ground = function(b, tm)
				L.door(kit, b * CF(w / 2 - 3.9, 0, 0), { simple = "a", paint = "#8a3f3a", timber = tm })
				L.bay(kit, b * CF(-3, 0, 0), "buttons", { paint = "#8a3f3a" })
				S.fascia(kit, b * CF(0, 10.05, -0.5), w - 2, "Bagshot's Buttons", { back = "#6a2f2c" })
			end }, { L.hole(-3, "buttons") })
	end
	if false then -- (was: to == -15, the cartoon pair art/models/front_row.mjs with its pillar of giant books. Every stage now gets the two real houses below: old PM chat, 28 Dec, at Jamie's word)
		for _, h in {
			{ x = -23.1, w = 15.8, gh = 10.6, f = { { 8, 1.4 }, { 7, 2.5 } }, lean = 1, model = "front_spells", paint = "#3f6a86", door = -4.6, bay = 2.6, bw = 8.2, bh = 8.7, goods = "books" },
			{ x = -38, w = 13.8, gh = 11, f = { { 8, 1.5 }, { 7, 2.6 } }, lean = 0.45, model = "front_buttons", paint = "#a8433a", door = 3, bay = -3, bw = 5.4, bh = 9, goods = "cloth" },
		} do
			local B = CF(h.x, 0, 0)
			kit:prop(h.model, B)
			kit:box(B * CF(0, h.gh / 2, 5.2), V(h.w - 0.3, h.gh, 8), "Plaster", "#8d7a5c") -- body of the house behind its face; follows the lean
			local y = h.gh
			for _, f in h.f do
				local x = lean(0, y + f[1] / 2) * h.lean
				kit:box(B * CF(x, y + f[1] / 2, 4.9 - f[2] / 2), V(h.w - 1.2, f[1], 7.8 + f[2]), "Plaster", "#8d7a5c")
				y += f[1]
			end
			kit:solid(B * CF(h.bay, 5, -0.8), V(h.bw + 0.4, 10, 1.7)) kit:solid(B * CF(0, 5, 0.6), V(h.w, 10, 1.2))
			kit:prop("front_door", B * CF(h.door - 2.31, 0.15, -0.05), { colors = { paint = h.paint } })
			local pane = kit:box(B * CF(h.bay, 2.8 + (h.bh - 3.3) / 2, 0.5), V(h.bw - 0.2, h.bh - 3.3, 0.1), "Neon", "#7a4a22", { shadow = false, collide = false, name = "Pane" })
			kit:tag("LitWindow", pane) kit:attr(pane, "Lit", true)
			S.GOODS[h.goods](kit, B * CF(h.bay, 2.86, -0.6), h.bw - 1.2)
			kit:light(B * CF(h.bay, h.bh - 1.6, -2.6), { color = C.lantern, brightness = 0.9, range = 13, name = "ShopLight" })
			S.wallLantern(kit, B * CF(h.door + (h.door < 0 and -2.75 or 2.75), 9, -0.6), { r = 13, b = 0.7, scale = 0.7 })
		end
		S.chimney(kit, CF(-27, 31, 4), 8, { smoke = true })
	elseif W > 26 then
		button(-38 + 0.1, 13.8)
		L.house(kit, CF((to - 31) / 2, 0, 0), { w = to + 31 - 0.2, gh = 10.6, roof = "side", tiles = 4, plaster = "#c2a27c", crook = 1.5, corb = 2,
			floors = { { h = 8, wins = 2, kind = "d", out = 1.4 }, { h = 7, wins = 2, kind = "a", out = 1.1, lit = true } }, dormers = { 0 }, chimneys = { { -4, 6, 4, 9 } },
			ground = function(b, tm)
				L.door(kit, b * CF(-4.6, 0, 0), { simple = "b", paint = "#3d5a6b", timber = tm })
				L.bay(kit, b * CF(2.6, 0, 0), "spells", { paint = "#3d5a6b" })
				S.fascia(kit, b * CF(0, 9.65, -0.5), 13.4, "Spells, Second-hand", { back = "#2c4552" })
			end }, { L.hole(2.6, "spells") })
	else
		button((to - 45) / 2, W - 0.2)
	end
end
-- the street's own lights carry the attribute Front: client/ShopFront dims and flickers those with the hour, and leaves every lamp inside the shop alone
local tiny = F.tiny
function F.tiny(kit, boarded)
	local old = {}
	for _, d in kit.model:GetDescendants() do if d:IsA("Light") then old[d] = true end end
	tiny(kit, boarded)
	for _, d in kit.model:GetDescendants() do if d:IsA("Light") and not old[d] then d:SetAttribute("Front", true) end end
end
return F
