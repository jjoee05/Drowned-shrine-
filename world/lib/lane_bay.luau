--!nocheck
-- THE SHOP WINDOWS AND DOORS OF LANTERN LANE (owner: surfaces chat; art/models/lane_bays.mjs). In place of S.bay and of the card behind S.door: each window is one model with a real room behind it,
-- and the house's solid ground floor is opened there. Use inside S.house's ground():  L.bay(kit, b * CF(x, 0, 0), "hats", { paint = ".." })   and after the house:  L.open(kit, base, o, holes)
local S = require("./shop_lib")
local L = {}
-- must agree with LIST in art/models/lane_bays.mjs: width, top of the glass, how far out, the lamp's x
L.SIZE = {
	butcher = { 10.5, 7.9, 1.9, -1 }, socks = { 7.4, 7.3, 2.3, 1 }, inn_a = { 5.6, 7.6, 1.6, 0 }, inn_b = { 6.6, 7.8, 1.4, 1 }, hats = { 9.4, 7.8, 2.5, 1 }, apoth_a = { 8, 7.8, 2.5, 0 }, apoth_b = { 5.6, 7.8, 1.5, 1 },
	clocks = { 7.6, 7.8, 2.0, 0 }, brollies = { 9.4, 7.8, 1.3, 1 }, pies = { 9, 7.7, 2.5, 1 }, news = { 9.6, 8.2, 2.0, 0 }, boots = { 8.2, 7.8, 2.4, 0 }, quills = { 11, 7.8, 1.7, 1 },
	buttons = { 5.4, 7.6, 1.5, 0 }, spells = { 8.4, 7.7, 2.0, 1 }, shut = { 9.6, 8.2, 2.0, -1 }, -- the shop's own neighbours and the shut shop (world/lib/shop_front.luau)
}
local DEPTH = 7.6 -- how far a room and the dark doorway behind it reach into the house
-- the ground floor of a house was one solid block: give it back as walls round its openings. holes = { { x, half width, bottom, top } }
function L.house(kit, base, o, holes)
	local V, CF = kit.V, kit.CF
	local ground, W, gh, D = o.ground, o.w, o.gh or 11, o.d or 9
	local pl
	o.ground = function(b, tm, plaster)
		pl = plaster
		ground(b, tm, plaster)
	end
	local before = {}
	for _, d in kit.model:GetDescendants() do before[d] = true end
	local a, b2, c, d2 = S.house(kit, base, o)
	for _, p in kit.model:GetDescendants() do
		if not before[p] and p:IsA("BasePart") and math.abs(p.Size.X - W) < 0.01 and math.abs(p.Size.Y - gh) < 0.01 and math.abs(p.Size.Z - D) < 0.01 then
			local mat, col = o.gmat or "Plaster", o.gcol or pl
			p:Destroy()
			local hs = {}
			for _, h in holes do table.insert(hs, { h[1] - h[2], h[1] + h[2], h[3], h[4] }) end
			S.wall(kit, base * CF(0, 0, DEPTH / 2), W, gh, DEPTH, hs, mat, col, { collide = false })
			kit:box(base * CF(0, gh / 2, (DEPTH + D) / 2), V(W, gh, D - DEPTH), mat, col, { collide = false })
			kit:solid(base * CF(0, gh / 2, D / 2), V(W, gh, D))
			break
		end
	end
	-- a door close to the house's corner: its post and the corner post stood in one another. Now they are one, as wide as both
	local corner, jamb = {}, {}
	for _, p in kit.model:GetDescendants() do
		if before[p] or not p:IsA("BasePart") or not p.Parent then continue end
		local s = p.Size
		if math.abs(s.X - 0.9) < 0.01 and math.abs(s.Y - gh) < 0.01 and math.abs(s.Z - 0.7) < 0.01 then table.insert(corner, p)
		elseif math.abs(s.X - 0.7) < 0.01 and math.abs(s.Y - 8.8) < 0.01 and math.abs(s.Z - 0.9) < 0.01 then table.insert(jamb, p) end
	end
	for _, j in jamb do
		for _, q in corner do
			local x, y = base:PointToObjectSpace(j.CFrame.Position), base:PointToObjectSpace(q.CFrame.Position)
			if math.abs(x.X - y.X) < 0.8 then
				local lo, hi = math.max(-W / 2, math.min(x.X - 0.35, y.X - 0.45)), math.min(W / 2, math.max(x.X + 0.35, y.X + 0.45))
				q.Size = V(hi - lo, gh, 0.95)
				q.CFrame = base * CF((lo + hi) / 2, gh / 2, -0.17)
				j:Destroy()
				break
			end
		end
	end
	return a, b2, c, d2
end
function L.hole(x, name) local q = L.SIZE[name] return { x, q[1] / 2 - 0.4, 1.15, q[2] - 0.1 } end
L.DOOR = 2.4
function L.bay(kit, cf, name, o) -- o.dark: nobody has lit this one
	local V, CF = kit.V, kit.CF
	local q = L.SIZE[name]
	kit:prop("lane_bay_" .. name, cf, { colors = { paint = o.paint } })
	kit:solid(cf * CF(0, q[2] / 2, -q[3] / 2), V(q[1], q[2], q[3]))
	if not o.dark then kit:light(cf * CF(q[4] * q[1] * 0.13, q[2] - 1.55, -0.55), { color = "#ffb96f", brightness = 2.6, range = 8.5, name = "ShopLight" }) end -- the lamp in the window, as S.bay had it
end
-- S.door, with a passage behind it instead of a board: hall = "a"|"b"|"c", blind = "a"|"b"|"c"
function L.door(kit, cf, o)
	local V, CF = kit.V, kit.CF
	local before = {}
	for _, d in kit.model:GetDescendants() do before[d] = true end
	S.door(kit, cf, o)
	if not o.hall and not o.simple then return end
	for _, p in kit.model:GetDescendants() do
		if before[p] or not p:IsA("BasePart") then continue end
		local s, at = p.Size, cf:PointToObjectSpace(p.CFrame.Position)
		if math.abs(at.X) < 2.4 and at.Y > 0.5 and at.Y < 8.6 and s.X < 5.1 and s.Z < 0.45 then
			if math.abs(s.X - 5) < 0.01 and math.abs(s.Y - 8.5) < 0.01 and math.abs(s.Z - 0.2) < 0.01 then p:Destroy() -- the board behind the glass
			elseif o.simple and (p.Material.Name == "Wood" or p.Material.Name == "Metal") then p:Destroy() end -- the plain door, its panels and its ball of a knob
		end
	end
	if o.simple then
		kit:prop("lane_door_" .. (o.simple == true and "a" or o.simple), cf * CF(0, 0, -0.12), { colors = { paint = o.paint } })
		kit:solid(cf * CF(0, 4.25, 0), V(5, 8.5, 0.4))
	end
	if o.hall then
		kit:prop("lane_hall_" .. o.hall, cf * CF(0, 0, 0.12))
		if o.blind then kit:prop("lane_blind_" .. o.blind, cf * CF(0, 5.85, 0.08)) end
	end
end
return L
