--!nocheck
-- THE GROUND KIT: what is underfoot, in every map (owner: ground chat). Real forest floor, scanned and photographed, laid in overlapping, turned pieces (art/models/wild_floor.mjs).
--   local Ground = require("./lib/ground")
--   Ground.skin(mat)                     the photo skin that goes with "Ground" | "LeafyGrass" | "Mud": give it to the land's own paint as { skin = ... }, so that the pieces melt into the flat ground
--   Ground.road(kit, land, at, len, o)   a cart road along a Land.path point function: ruts, stones, standing water. o: from, to (0..1), keep(x, z), far = true for the cheap one that nobody stands on
--   Ground.cover(kit, land, o)           floor pieces wherever o.kind(x, z) names one ("moss" | "leaf" | "mud" | nil), thickest round o.focus. o: x0, x1, z0, z1, focus = { { x, z, r } }, max, gap
--   Ground.piece(kit, land, name, x, z, yaw, s)
-- Cost: a piece is 4 parts and 12 to 24 thousand triangles, so it is for where people stand; further out Ground.cover lays nothing and the photo skin of the land carries on alone.
-- Nothing here collides, casts a shadow or answers a ray. The flat ground stays the floor that feet stand on; the pieces rise at most a hand's breadth over it.
local Kit = require("./Kit")
local V, CF, A = Kit.V, Kit.CF, Kit.A
local G = { count = 0 }
local SKINS = { Ground = "road", LeafyGrass = "moss", Mud = "mud", Grass = "moss" }
function G.skin(mat) return SKINS[mat] end
local SORTS = { moss = { "floor_moss_a", "floor_moss_b", "floor_moss_c" }, leaf = { "floor_leaf_a", "floor_leaf_b" }, mud = { "floor_mud_a", "floor_mud_b", "floor_mud_c" }, road = { "floor_road_a", "floor_road_b", "floor_road_c" }, road_far = { "floor_road_far_a", "floor_road_far_b" } }
local last = {}
local function pick(kit, sort) -- never the same one twice running
	local l = SORTS[sort]
	local n = kit.pick(l)
	if n == last[sort] then n = l[table.find(l, n) % #l + 1] end
	last[sort] = n
	return n
end
-- the slope that suits a wide piece: the mean of the land under it, not of one facet
local function lie(land, x, z, r)
	local function y(a, b) return (land.y(a, b)) end
	local n = V(y(x - r, z) - y(x + r, z), 2 * r, y(x, z - r) - y(x, z + r)).Unit
	return (y(x, z) * 2 + y(x - r, z) + y(x + r, z) + y(x, z - r) + y(x, z + r)) / 6, n
end
function G.piece(kit, land, name, x, z, yaw, s, dy)
	s = s or 1
	local y, n = lie(land, x, z, 3 * s)
	local a = math.rad(yaw or 0)
	local f = V(math.sin(a), 0, math.cos(a))
	local r = n:Cross(f).Unit
	local g = kit:prop(name, Kit.roblox.CFrame.fromMatrix(V(land.O.X + x, land.O.Y + y + (dy or 0), land.O.Z + z), r, n, r:Cross(n)), nil, s)
	for _, p in g:GetChildren() do
		if p:IsA("BasePart") then p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false end
	end
	G.count += 1
	return g
end
function G.road(kit, land, at, len, o)
	o = o or {}
	local s, done = (o.from or 0) * len, {}
	while s < (o.to or 1) * len do
		local x, z, _, tx, tz = at(s / len)
		if not o.keep or o.keep(x, z) then
			local yaw = math.deg(math.atan2(tx, tz)) + (if kit.R() < 0.5 then 180 else 0)
			G.piece(kit, land, pick(kit, if o.far then "road_far" else "road"), x, z, yaw, 1, kit.r(0, 0.02))
			table.insert(done, { x, z })
		end
		s += (o.step or 9.6)
	end
	return done
end
function G.cover(kit, land, o)
	local put, tries, want = o.placed or {}, 0, o.max or 24
	local gap = o.gap or 7.4
	local n = 0
	-- nearest the focus first, on a loose honeycomb, so that there are no bare holes where people stand
	local spots = {}
	for i = 0, math.ceil((o.x1 - o.x0) / gap) do
		for j = 0, math.ceil((o.z1 - o.z0) / (gap * 0.87)) do
			local x, z = o.x0 + (i + (j % 2) * 0.5) * gap + kit.r(-0.9, 0.9), o.z0 + j * gap * 0.87 + kit.r(-0.9, 0.9)
			local best = 1e9
			for _, f in o.focus do best = math.min(best, math.sqrt((x - f[1]) ^ 2 + (z - f[2]) ^ 2) - f[3]) end
			table.insert(spots, { x, z, best })
		end
	end
	table.sort(spots, function(a, b) return a[3] < b[3] end)
	for _, q in spots do
		if n >= want or q[3] > 0 then break end
		local sort = o.kind(q[1], q[2])
		if sort then
			G.piece(kit, land, pick(kit, sort), q[1], q[2], kit.r(0, 360), kit.r(0.95, 1.12), kit.r(-0.03, 0.02))
			n += 1
		end
	end
	return n
end
return G
