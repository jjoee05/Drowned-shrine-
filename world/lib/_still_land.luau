--!nocheck
-- Dressing shared by the Walking Wood and the bridge: trees that are only trees, undergrowth, paths, small lanterns. Owner: missions (church builder).
-- A STILL tree is dark, needled or broken, and wears its skirts to the ground. A WALKING tree is pale, bare and has eyes. Never plant anything pale here: the count of the pale ones is the puzzle.
local Kit = require("./Kit")
local Set = require("./wild_set")
local V, CF, A = Kit.V, Kit.CF, Kit.A
local S = {}
S.NEEDLE = { { leaves = "#33483f", bark = "#3a332d" }, { leaves = "#3b5145", bark = "#40362d" }, { leaves = "#2d423d", bark = "#352f2b" } }
-- one dark pine; far = the cheap one with skirts down to the ground
function S.pine(kit, land, x, z, s, near)
	local cf = land.lean(x, z, kit.r(0, 360), 0.12, -0.5 * s) * A(kit.r(-1.5, 1.5), 0, kit.r(-1.5, 1.5))
	local g = Set.prop(kit, if near then "tree_pine" else "tree_far_pine", cf, V(s * kit.r(0.86, 1.05), s * kit.r(0.95, 1.2), s * kit.r(0.86, 1.05)))
	local c = kit.pick(S.NEEDLE)
	for _, p in g:GetChildren() do
		if p:IsA("BasePart") then p.Color = Kit.hex(if string.find(p.Name, "lea") or string.find(p.Name, "need") then c.leaves else c.bark) end
	end
	Set.trunk(kit, land.at(x, z), 2 * s, 16)
	return g
end
-- trees in a crowd. ok(x, z) → bool
function S.pines(kit, land, o)
	local put, n, tries = o.placed or {}, 0, 0
	while n < o.n and tries < o.n * 40 do
		tries += 1
		local x, z = kit.r(o.x0, o.x1), kit.r(o.z0, o.z1)
		local good = o.ok(x, z)
		if good then for _, q in put do if (q[1] - x) ^ 2 + (q[2] - z) ^ 2 < o.gap ^ 2 then good = false break end end end
		if good then
			n += 1
			table.insert(put, { x, z, o.gap })
			S.pine(kit, land, x, z, kit.r(o.s0, o.s1), o.near)
		end
	end
	return put, n
end
-- a low lantern on a stick beside the way
function S.wayLight(kit, land, x, z, yaw, o)
	o = o or {}
	Set.lanternPole(kit, land.at(x, z, yaw), { h = o.h or 6.4, color = o.color or "#ffce8a", brightness = o.brightness or 1.1, range = o.range or 20, scale = 0.7, shadow = o.shadow })
end
-- trodden earth: many thin scuffs over one another, never a row of plates
function S.tread(kit, land, at, len, o)
	local w, s = o.w or 6.5, (o.from or 0) * len
	if kit.photo then -- the scanned, trodden earth of the cart's pitch, with the marks of boots in it
		local Ground = require("./ground")
		local k = math.clamp(w / 7.5, 0.45, 1)
		while s < (o.to or 1) * len do
			local x, z, _, tx, tz = at(s / len)
			local _, n = land.y(x, z)
			if not n or n.Y > 0.86 then Ground.piece(kit, land, kit.pick({ "floor_mud_a", "floor_mud_b", "floor_mud_c" }), x, z, math.deg(math.atan2(tx, tz)) + kit.r(-40, 40), k * kit.r(0.92, 1.08), kit.r(-0.02, 0.02)) end
			s += 8.4 * k
		end
		return
	end
	while s < (o.to or 1) * len do
		local x, z, _, tx, tz = at(s / len)
		local off = kit.r(-0.3, 0.3) * w
		local cf = land.lean(x - tz * off, z + tx * off, 0, 1, -0.1)
		local along = CF(cf.Position) * A(0, math.deg(math.atan2(tx, tz)) + kit.r(-24, 24), 0)
		local up = cf.UpVector
		local fwd = along.LookVector
		fwd = (fwd - up * fwd:Dot(up)).Unit
		kit:ball(Kit.look(cf.Position, cf.Position + fwd), V(w * kit.r(0.45, 0.8), kit.r(0.26, 0.4), w * kit.r(0.8, 1.5)), "Ground", kit.pick(o.colors), { collide = false, shadow = false, vary = 0.04 })
		if o.stones and kit.R() < o.stones * 0.5 then
			local e = kit.pick({ -1, 1 }) * w * kit.r(0.45, 0.62)
			kit:prop(kit.pick({ "rock_a", "rock_b", "rock_c" }), land.lean(x - tz * e, z + tx * e, kit.r(0, 360), 0.6, -0.15), nil, kit.r(0.35, 0.8))
		end
		s += (o.step or 1.9) * kit.r(0.8, 1.2)
	end
end
-- the trodden middle of a path and what has fallen along its edges
function S.way(kit, land, at, len, o)
	S.tread(kit, land, at, len, o)
	local s = (o.from or 0) * len
	while s < (o.to or 1) * len do
		local x, z, _, tx, tz = at(s / len)
		for _, e in { -1, 1 } do
			if kit.R() < 0.62 then
				local d = e * (o.w or 6.5) * kit.r(0.62, 1.05)
				local it = kit.pick(o.edge)
				local sc = kit.r(it[2], it[3])
				Set.prop(kit, it[1], land.lean(x - tz * d, z + tx * d, kit.r(0, 360), 0.5, -0.1), sc, it[4])
			end
		end
		s += (o.every or 5) * kit.r(0.8, 1.3)
	end
end
return S
