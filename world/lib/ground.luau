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
local Set = require("./wild_set")
local V, CF, A = Kit.V, Kit.CF, Kit.A
local G = { count = 0 }
local SKINS = { Ground = "road", LeafyGrass = "moss", Mud = "mud", Grass = "moss" }
function G.skin(mat) return SKINS[mat] end
local SORTS = { moss = { "floor_moss_a", "floor_moss_b", "floor_moss_c" }, leaf = { "floor_leaf_a", "floor_leaf_b" }, path = { "floor_path_a", "floor_path_b", "floor_path_c" }, mud = { "floor_mud_a", "floor_mud_b", "floor_mud_c" }, road = { "floor_road_a", "floor_road_b", "floor_road_c" }, road_far = { "floor_road_far_a", "floor_road_far_b" } }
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
-- ── trees (art/models/wild_trees.mjs). kind = "oak" | "birch" | "pine" | "bare" | "ancient"; far = studs from where anybody stands: near ones are whole, further ones a quarter of the triangles, the ridge a few hundred.
-- Colours are multipliers on the photograph: leave them out for autumn, or give { leaf = , leaf2 = , bark = , moss = }. A trunk is solid unless o.solid == false
local TREES = {
	oak = { { "oak_real_a", "oak_real_b" }, { "oak_mid" }, { "oak_far" }, 3 }, birch = { { "birch_real_a", "birch_real_b" }, { "birch_mid" }, { "birch_mid" }, 1.5 },
	pine = { { "pine_real_a", "pine_real_b" }, { "pine_mid" }, { "pine_far" }, 2 }, bare = { { "oak_bare" }, { "oak_bare" }, { "oak_far" }, 3 }, ancient = { { "oak_ancient" }, { "oak_ancient" }, { "oak_far" }, 8 },
}
G.NEAR, G.MID = 46, 105
function G.tree(kit, land, kind, x, z, s, far, o)
	o = o or {}
	local row = TREES[kind]
	local lod = if far < G.NEAR then 1 elseif far < G.MID then 2 else 3
	local name = kit.pick(row[lod])
	local cf = land.lean(x, z, kit.r(0, 360), 0.1, -0.12 * s) * A(kit.r(-1, 1) * (o.lean or 1.5), 0, kit.r(-1, 1) * (o.lean or 1.5))
	local g = Set.prop(kit, name, cf, V(s * kit.r(0.9, 1.1), s * kit.r(0.92, 1.14), s * kit.r(0.9, 1.1)), o.colors)
	local v = kit.r(0.8, 1.04) -- no two trees of one brightness
	for _, p in g:GetChildren() do
		if p:IsA("BasePart") then
			p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
			p.Color = Kit.roblox.Color3.new(math.min(1, p.Color.R * v), math.min(1, p.Color.G * v * kit.r(0.97, 1.03)), math.min(1, p.Color.B * v))
			if lod == 3 then p.CastShadow = false end
		end
	end
	if o.solid ~= false and lod < 3 then Set.trunk(kit, land.at(x, z), row[4] * s, 16) end
	return g, lod
end

-- ── ONE SWITCH FOR A WHOLE MAP. Put it straight after the map's path functions and before Land.new:
--   Ground.real(kit, O, function(x, z) return studsFromWherePeopleWalk end)
-- From then on kit:prop, Set.scatter, Set.patch, Set.trail, Still.way and Still.pines lay the real twin of every old plant, rock, tree and patch, and the land wears the photographs. A map's own
-- colours are kept as a tint: how far its colour was from the old model's usual one is how far the photograph is turned
local TWIN = { -- old name = { names, scale, tree? (three lists by distance) }
	fern = { { "bracken_real_a", "bracken_real_b", "bracken_brown", "fern_real", "bracken_real_a" }, 0.85 }, bush_a = { { "bush_real_a", "bush_brown", "bramble_real" }, 0.95 }, bush_b = { { "bush_real_b", "bramble_real", "bush_real_a" }, 0.95 },
	grass_tuft = { { "grass_real" }, 0.9 }, reeds = { { "reeds_real" }, 1 }, rock_a = { { "rock_real_a", "rock_real_b" }, 0.85 }, rock_b = { { "rock_real_b", "rock_real_c" }, 0.95 }, rock_c = { { "rock_real_c", "rock_real_a" }, 0.9 },
	boulder = { { "boulder_real_a", "boulder_real_b", "boulder_real_c" }, 1 }, log = { { "log_real" }, 1 }, stump = { { "stump_real" }, 0.85 }, roots = { { "roots_real" }, 0.95 },
	cliff_chunk_a = { { "cliff_real_a" }, 1 }, cliff_chunk_b = { { "cliff_real_b" }, 1 }, standing_stone = { { "standing_real" }, 1 },
	tree_oak = { { "oak_real_a", "oak_real_b" }, 0.82, { "oak_mid" }, { "oak_far" } }, tree_birch = { { "birch_real_a", "birch_real_b" }, 0.94, { "birch_mid" }, { "birch_mid" } }, tree_dead = { { "oak_bare" }, 0.8, { "bare_mid" }, { "oak_far" } },
	tree_pine = { { "pine_real_a", "pine_real_b" }, 0.84, { "pine_mid" }, { "pine_far" } }, tree_far_pine = { { "pine_real_b", "pine_real_a" }, 0.88, { "pine_mid" }, { "pine_far" } }, tree_far_a = { { "oak_mid" }, 0.92, { "oak_mid" }, { "oak_far" } },
	crate = { { "real_crate" }, 0.95 }, barrel = { { "real_barrel" }, 0.95 }, sack = { { "real_sack" }, 1 }, stool = { { "real_stool" }, 1 }, axe = { { "real_axe" }, 1 }, rope_coil = { { "real_rope" }, 0.8 }, bucket = { { "real_bucket" }, 1 }, signpost = { { "real_signpost" }, 1 }, -- night chat: the old PM's scanned things
	log_hollow = { { "hollow_real" }, 1 }, crag_a = { { "cliff_real_a" }, 1.15 }, crag_b = { { "cliff_real_b" }, 1.15 }, -- night chat
	tree_pale = { { "pale_real" }, 1, { "pale_mid" }, { "pale_mid" } }, tree_twisted = { { "thorn_real" }, 1.05, { "thorn_real" }, { "thorn_real" } },
}
local C3 = Kit.roblox.Color3
local function clampc(r, g, b) return C3.new(math.clamp(r, 0.35, 1), math.clamp(g, 0.35, 1), math.clamp(b, 0.35, 1)) end
local function asColor(c) return if type(c) == "string" then Kit.hex(c) else c end
local function turn(to, from) -- how far `to` lies from `from`, as a gentle multiplier
	local a, b = asColor(to), asColor(from)
	local function q(x, y) return ((x + 0.06) / (y + 0.06)) ^ 0.6 end
	return clampc(q(a.R, b.R), q(a.G, b.G), q(a.B, b.B))
end
local LANDSKIN = { Grass = "moss", LeafyGrass = "moss", Ground = "road", Mud = "mud", Slate = "crag", Basalt = "crag", Pebble = "road", Rock = "crag", Snow = "snow" }
local REST = { moss = C3.new(0.42, 0.44, 0.34), road = C3.new(0.45, 0.4, 0.34), mud = C3.new(0.36, 0.34, 0.27), boulder = C3.new(0.42, 0.43, 0.45), crag = C3.new(0.86, 0.86, 0.86), snow = C3.new(0.62, 0.68, 0.77), ash = C3.new(0.4, 0.36, 0.3) } -- the usual colour of each: only the difference tints
function G.real(kit, O, near, o)
	o = o or {}
	local R = {}
	function R.land(mat, color, opt)
		local skin = opt.skin or (mat == "Slate" and o.hill) or LANDSKIN[mat]
		if not skin then return mat, color, opt end
		local c, rest = asColor(color), REST[skin]
		if opt.skin == nil and rest then
			local t = turn(c, rest)
			local top = math.max(t.R, t.G, t.B)
			color = clampc(t.R / top * math.min(1, top) ^ 0.5, t.G / top * math.min(1, top) ^ 0.5, t.B / top * math.min(1, top) ^ 0.5)
		end
		if skin == "crag" then -- its photograph was taken in full sun: wet and by night it is less than half as bright
			local q = asColor(color)
			color = C3.new(q.R * 0.60, q.G * 0.585, q.B * 0.56)
		end
		local n = table.clone(opt)
		n.skin = skin
		return mat, color, n
	end
	function R.prop(k, Models, name, cf, look, scale)
		local tw = TWIN[name]
		if not tw or (o.keep and o.keep[name]) then return name, look, scale, nil end
		local p = cf.Position - O
		local list = tw[1]
		if tw[3] then
			local far = near(p.X, p.Z)
			list = if far < 30 then tw[1] elseif far < 85 then tw[3] else tw[4]
		end
		local new = k.pick(list)
		if not Models[new] then return name, look, scale, nil end
		local tint, v = {}, k.r(0.82, 1)
		local usual = {}
		for _, pc in Models[name].pieces do if pc.slot then usual[pc.slot] = pc.color end end
		if usual.leaf and not usual.leaf2 then usual.leaf2 = usual.leaf end
		local over = look and look.colors or {}
		for _, slot in { "leaf", "leaf2", "bark", "moss", "rock" } do
			local c = over[slot] or (slot == "leaf2" and over.leaf) or (slot == "rock" and over.stone)
			local t = if c and usual[slot] and not (o.plain and o.plain[slot]) then turn(c, usual[slot]) else C3.new(1, 1, 1)
			local ex = o.tint and o.tint[slot]
			if ex then
				local e = asColor(ex)
				t = clampc(t.R * e.R, t.G * e.G, t.B * e.B)
			end
			tint[slot] = clampc(t.R * v, t.G * v, t.B * v)
		end
		return new, nil, (scale or 1) * tw[2], tint
	end
	function R.patch(k, land, x, z, w, d, mat, color, opt)
		local sort = if mat == "Mud" then "mud" elseif mat == "Ground" then "path" elseif mat == "Grass" or mat == "LeafyGrass" then "moss" else nil
		if not sort then return false end
		if near(x, z) > 40 then return true end -- nobody sees it: the land's own photograph is enough
		if math.max(w, d) < 3.5 then return true end
		G.piece(k, land, pick(k, sort), x, z, k.r(0, 360), math.clamp((w + d) / 21, 0.4, 1.2), k.r(-0.03, 0.02))
		return true
	end
	function R.path(k, land, at, len, q) return G.path(k, land, at, len, q) end
	R.near = near
	kit.real = R
	return R
end
-- the low layer between the big things: grass, ground ivy, young ferns, dying bracken. o: n, x0, x1, z0, z1, region(x, z), gap. One or two parts each
function G.understory(kit, land, o)
	local list = o.list or { "cover_real_a", "cover_real_a", "cover_real_b", "cover_real_c" }
	local put, n, tries = {}, 0, 0
	while n < o.n and tries < o.n * 25 do
		tries += 1
		local x, z = kit.r(o.x0, o.x1), kit.r(o.z0, o.z1)
		local ok = o.region == nil or o.region(x, z)
		if ok then for _, q in put do if (q[1] - x) ^ 2 + (q[2] - z) ^ 2 < (o.gap or 6) ^ 2 then ok = false break end end end
		if ok then
			n += 1
			table.insert(put, { x, z })
			G.piece(kit, land, kit.pick(list), x, z, kit.r(0, 360), kit.r(1.15, 1.8), -0.02)
		end
	end
	return n
end
-- a trodden woodland path. o: from, to (0..1), w = width
function G.path(kit, land, at, len, o)
	o = o or {}
	local k = math.clamp((o.w or 6) / 6.6, 0.5, 1.15)
	local s = (o.from or 0) * len + 3
	while s < (o.to or 1) * len do
		local x, z, _, tx, tz = at(s / len)
		G.piece(kit, land, pick(kit, "path"), x, z, math.deg(math.atan2(tx, tz)) + (if kit.R() < 0.5 then 180 else 0), k, kit.r(-0.02, 0.02))
		s += 8.4 * k
	end
end
return G
