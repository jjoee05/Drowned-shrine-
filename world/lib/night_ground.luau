--!nocheck
-- THE CART'S GROUND, IN THE NIGHT (owner: night). Jamie, 28 Dec 19:42: "Find the ground and details that have been used for the first area with the cart and use those all throughout the night too."
-- The same scans and photographs as the forest road (lib/ground, art/models/wild_floor, night_rock_* in art/models/night_oak), put into a night map with three lines:
--   Night.begin(kit, bare)            right after Kit.new: every old rock and boulder becomes a scanned one (bare = true: no leaves round it, for beaches and bare hills), paths become trodden earth
--   Night.paint(fn, tone)             round the land's own paint function: soil, grass and mud wear their photograph; tone = how much of the map's own colour is left over it (0..1)
--   Night.cover(kit, land, o)         scanned floor where people stand. o: bare = true (no leaves), focus = { { x, z, r } }, max, kind(x, z)? → "moss" | "leaf" | "mud" | nil, skip(x, z)? → true
-- Cost: a floor piece is 14 to 27 thousand triangles. client/GroundDetail thins them on a phone. Keep max under 45 a map.
local Kit = require("./Kit")
local Ground = require("./ground")
local N = {}
local ROCK = { boulder = { { "night_rock_a", "night_rock_b", "night_rock_c" }, 1.1 }, rock_a = { { "night_rock_d" }, 0.62 }, rock_b = { { "night_rock_d" }, 0.5 }, rock_c = { { "night_rock_d" }, 0.72 }, stump = { { "night_stump" }, 1 }, roots = { { "night_roots" }, 1 } }
function N.begin(kit, bare)
	kit.photo = true
	kit.swap = {}
	for old, r in ROCK do kit.swap[old] = { list = r[1], k = r[2], bare = bare } end
end
function N.paint(fn, tone)
	tone = tone or 0.35
	return function(x, y, z, up, n)
		local mat, color, o = fn(x, y, z, up, n)
		local skin = mat and Ground.skin(mat)
		if not skin or (o and o.skin) then return mat, color, o end
		local c = if type(color) == "string" then Kit.hex(color) else color
		local m = math.max(c.R, c.G, c.B, 0.05)
		o = o or {}
		o.skin = skin
		return mat, Kit.hex("#ffffff"):Lerp(Kit.roblox.Color3.new(c.R / m, c.G / m, c.B / m), tone), o
	end
end
function N.cover(kit, land, o)
	local x0, x1, z0, z1 = 1e9, -1e9, 1e9, -1e9
	for _, f in o.focus do x0, x1, z0, z1 = math.min(x0, f[1] - f[3]), math.max(x1, f[1] + f[3]), math.min(z0, f[2] - f[3]), math.max(z1, f[2] + f[3]) end
	local before = {}
	for _, g in kit.cur:GetChildren() do before[g] = true end
	local laid = Ground.cover(kit, land, { x0 = x0, x1 = x1, z0 = z0, z1 = z1, max = o.max or 30, gap = o.gap or 7.6, focus = o.focus, kind = function(x, z)
		if o.skip and o.skip(x, z) then return nil end
		local _, n = land.y(x, z)
		if n and n.Y < 0.9 then return nil end -- not on a slope: the piece would stand off it
		if o.kind then return o.kind(x, z) end
		return if kit.R() < 0.4 then "leaf" else "moss"
	end })
	if o.bare then -- a place with no trees: the stones and the soil, not the leaves
		for _, g in kit.cur:GetChildren() do
			local l = not before[g] and string.sub(g.Name, 1, 11) == "Prop_floor_" and g:FindFirstChild("litter")
			if l then l:Destroy() end
		end
	end
	return laid
end
return N
