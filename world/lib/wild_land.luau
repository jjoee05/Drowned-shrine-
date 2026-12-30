--!nocheck
-- Land sculpting for the night areas (owner: wilds). A height function is triangulated into flush wedge pairs, so the
-- ground is one continuous, solid, walkable skin; material and colour come from a paint function (slope, paths, wetness).
--   local land = Land.new(kit, O, {xs=, zs=, h=function(x,z)->y, paint=function(x,y,z,up,n)->mat,color|nil, jit=, thick=})
--   land.y(x,z) -> height, normal    land.at(x,z,yaw?,dy?) -> world CFrame standing on the ground
-- All x,z,y are LOCAL to the area offset O; every CFrame returned is in world space.
local Kit = require("./Kit")
local V, CF, A = Kit.V, Kit.CF, Kit.A
local CFr = Kit.roblox.CFrame
local Land = {}
local floor, abs, sqrt = math.floor, math.abs, math.sqrt
function Land.ss(a, b, x)
	x = math.clamp((x - a) / (b - a), 0, 1)
	return x * x * (3 - 2 * x)
end
function Land.lerp(a, b, t) return a + (b - a) * t end
-- smooth noise about -1..1
function Land.n(x, z, scale, seed) return math.noise(x / scale + 0.37, z / scale + 0.71, (seed or 0) * 7.31 + 0.13) * 1.7 end
function Land.fbm(x, z, scale, seed)
	return Land.n(x, z, scale, seed) * 0.6 + Land.n(x, z, scale * 0.45, (seed or 0) + 3) * 0.3 + Land.n(x, z, scale * 0.21, (seed or 0) + 5) * 0.12
end
-- blend two "#hex" colours
function Land.mix(a, b, t) return Kit.hex(a):Lerp(Kit.hex(b), math.clamp(t, 0, 1)) end
-- list of grid lines: Land.lines(from, to, step, fineFrom, fineTo, fineStep)
function Land.lines(a, b, step, fa, fb, fine)
	local t, x = { a }, a
	while x < b - 0.01 do
		local s = step
		if fa and x >= fa - 0.01 and x < fb - 0.01 then s = fine end
		if fa and x < fa and x + s > fa then s = fa - x end
		if b - x < s * 1.4 then s = b - x end
		x += s
		table.insert(t, x)
	end
	return t
end
-- polyline {{x,z,y?},...} -> function(x,z) -> distance, y at the nearest point, fraction along 0..1, tangent x, z
function Land.path(pts)
	local len, acc = 0, { 0 }
	for i = 2, #pts do
		len += sqrt((pts[i][1] - pts[i - 1][1]) ^ 2 + (pts[i][2] - pts[i - 1][2]) ^ 2)
		acc[i] = len
	end
	local function near(x, z)
		local bd, by, bt, tx, tz = 1e9, 0, 0, 0, 1
		for i = 2, #pts do
			local p, q = pts[i - 1], pts[i]
			local dx, dz = q[1] - p[1], q[2] - p[2]
			local l2 = dx * dx + dz * dz
			local t = math.clamp(((x - p[1]) * dx + (z - p[2]) * dz) / l2, 0, 1)
			local ex, ez = p[1] + dx * t - x, p[2] + dz * t - z
			local d = sqrt(ex * ex + ez * ez)
			if d < bd then
				local l = sqrt(l2)
				bd, by, bt, tx, tz = d, (p[3] or 0) + ((q[3] or 0) - (p[3] or 0)) * t, (acc[i - 1] + l * t) / len, dx / l, dz / l
			end
		end
		return bd, by, bt, tx, tz
	end
	-- point at fraction t -> x, z, y, tangent x, z
	local function point(t)
		local s = math.clamp(t, 0, 1) * len
		for i = 2, #pts do
			if s <= acc[i] or i == #pts then
				local p, q = pts[i - 1], pts[i]
				local l = acc[i] - acc[i - 1]
				local u = (s - acc[i - 1]) / l
				return p[1] + (q[1] - p[1]) * u, p[2] + (q[2] - p[2]) * u, (p[3] or 0) + ((q[3] or 0) - (p[3] or 0)) * u, (q[1] - p[1]) / l, (q[2] - p[2]) / l
			end
		end
	end
	return near, point, len
end
-- smooth a coarse polyline (Catmull-Rom), n points per span
function Land.smooth(pts, n)
	local out = {}
	n = n or 5
	for i = 1, #pts - 1 do
		local a, b, c, d = pts[math.max(1, i - 1)], pts[i], pts[i + 1], pts[math.min(#pts, i + 2)]
		for k = 0, n - 1 do
			local t = k / n
			local q = {}
			for j = 1, 3 do
				local p0, p1, p2, p3 = a[j] or 0, b[j] or 0, c[j] or 0, d[j] or 0
				q[j] = 0.5 * (2 * p1 + (p2 - p0) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (3 * p1 - p0 - 3 * p2 + p3) * t ^ 3)
			end
			table.insert(out, q)
		end
	end
	table.insert(out, pts[#pts])
	return out
end
-- one triangle as two flush wedges; out = rough outward direction; thickness goes inwards
function Land.tri(kit, a, b, c, out, thick, mat, color, o)
	local ab, ac, bc = b - a, c - a, c - b
	local abd, acd, bcd = ab:Dot(ab), ac:Dot(ac), bc:Dot(bc)
	if abd > acd and abd > bcd then c, a = a, c elseif acd > bcd and acd > abd then a, b = b, a end
	ab, ac, bc = b - a, c - a, c - b
	local right = ac:Cross(ab)
	if right.Magnitude < 1e-4 then return end
	right = right.Unit
	local up, back = bc:Cross(right).Unit, bc.Unit
	local height = abs(ab:Dot(up))
	local n = right:Dot(out) > 0 and right or -right
	local off = n * (thick / 2)
	local s1, s2 = abs(ab:Dot(back)), abs(ac:Dot(back))
	if s1 > 0.06 then
		local p = kit:wedge(CFr.fromMatrix((a + b) / 2 - off, right, up, back), V(thick, height, s1), mat, color, o)
		if kit.landParts then table.insert(kit.landParts, p) end
	end
	if s2 > 0.06 then
		local p = kit:wedge(CFr.fromMatrix((a + c) / 2 - off, -right, up, -back), V(thick, height, s2), mat, color, o)
		if kit.landParts then table.insert(kit.landParts, p) end
	end
end
-- any curved wall: a ni x nj grid of LOCAL points at(i,j), solid towards -out. paint(centre, normal) -> mat, color, opts | nil to skip
-- THE LAND IN ONE PIECE (people chat, 30 Dec): every triangle is written down (art/scans/land/<map>.json) and art/models/land_set.mjs makes one smooth, photographed surface of them all. The wedges stay as
-- the floor that feet stand on; the attribute Under tells server/Meshes to stop drawing them once the real surface is in. Land.flush(kit) at the end of a map (Set.finish) writes the file and lays the surface.
local function note(kit, O, q, mat, color, opt, n)
	if not kit.real then return end
	local L = kit.landNotes or { O = O, tris = {} }
	kit.landNotes = L
	for _, p in kit.landParts do p:SetAttribute("Under", true) end
	kit.landParts = nil
	local c = if type(color) == "string" then Kit.hex(color) else color
	local d = O - L.O
	local t = { (opt and opt.skin) or "", string.format("%02x%02x%02x", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5)) }
	for i = 1, 3 do
		local p = q[if i > 1 and (q[2] - q[1]):Cross(q[3] - q[1]):Dot(n) < 0 then 5 - i else i] + d -- each one's outside is its front
		for _, v in { p.X, p.Y, p.Z } do table.insert(t, math.floor(v * 1000 + 0.5) / 1000) end
		table.insert(t, math.floor(math.clamp(kit.real.near(p.X, p.Z), 0, 200) + 0.5))
	end
	table.insert(L.tris, t)
end
function Land.flush(kit)
	local L = kit.landNotes
	if not L then return end
	local fs, serde = require("@lune/fs"), require("@lune/serde")
	local name = string.lower((string.gsub(kit.model.Name, "Area_road%d$", "Area_road")))
	if not fs.isDir("art/scans/land") then fs.writeDir("art/scans/land") end
	if name == string.lower(kit.model.Name) then fs.writeFile("art/scans/land/" .. name .. ".json", serde.encode("json", L.tris)) end
	local Models = require("../../src/shared/gen/Models")
	if not Models["land_" .. name] then return print("  land: " .. #L.tris .. " triangles written down. Run node art/build.mjs, then build this map again") end
	local real = kit.real
	kit.real = nil
	local g = kit:prop("land_" .. name, CF(L.O))
	kit.real = real
	for _, p in g:GetChildren() do if p:IsA("BasePart") then p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, true end end
end
function Land.sheet(kit, O, ni, nj, at, out, thick, paint)
	local P = {}
	for i = 1, ni do
		P[i] = {}
		for j = 1, nj do P[i][j] = at(i, j) end
	end
	for i = 1, ni - 1 do
		for j = 1, nj - 1 do
			local a, b, c, d = P[i][j], P[i + 1][j], P[i][j + 1], P[i + 1][j + 1]
			local t = abs((a - d):Dot(out)) < abs((b - c):Dot(out)) and { { a, b, d }, { a, d, c } } or { { a, b, c }, { b, d, c } }
			for _, q in t do
				local n = (q[2] - q[1]):Cross(q[3] - q[1]).Unit
				if n:Dot(out) < 0 then n = -n end
				local mat, color, o = paint((q[1] + q[2] + q[3]) / 3, n)
				if mat and kit.real then mat, color, o = kit.real.land(mat, color, o or {}) end -- rock faces wear the photograph too
				if mat then
					kit.landParts = {}
					Land.tri(kit, q[1] + O, q[2] + O, q[3] + O, n, thick, mat, color, o or { vary = 0.03, name = "Ground" })
					note(kit, O, q, mat, color, o, n)
				end
			end
		end
	end
end
function Land.new(kit, O, spec)
	local xs, zs, h, jit, thick = spec.xs, spec.zs, spec.h, spec.jit or 0.24, spec.thick or 2.4
	local P, nx, nz = {}, #xs, #zs
	for i = 1, nx do
		P[i] = {}
		for j = 1, nz do
			local x, z = xs[i], zs[j]
			if i > 1 and i < nx then x += kit.r(-jit, jit) * math.min(xs[i + 1] - xs[i], xs[i] - xs[i - 1]) end
			if j > 1 and j < nz then z += kit.r(-jit, jit) * math.min(zs[j + 1] - zs[j], zs[j] - zs[j - 1]) end
			if spec.snap then x, z = spec.snap(x, z) end
			P[i][j] = V(x, h(x, z), z)
		end
	end
	local land = { O = O, kit = kit, tris = 0 }
	local T = {}
	for i = 1, nx - 1 do
		T[i] = {}
		for j = 1, nz - 1 do
			local a, b, c, d = P[i][j], P[i + 1][j], P[i][j + 1], P[i + 1][j + 1]
			-- pick the diagonal that bends least
			local t = abs(a.Y - d.Y) < abs(b.Y - c.Y) and { { a, b, d }, { a, d, c } } or { { a, b, c }, { b, d, c } }
			T[i][j] = t
			for _, q in t do
				local n = (q[2] - q[1]):Cross(q[3] - q[1]).Unit
				if n.Y < 0 then n = -n end
				q[4] = n
				local m = (q[1] + q[2] + q[3]) / 3
				local mat, color, opt = spec.paint(m.X, m.Y, m.Z, n.Y, n)
				if mat then
					land.tris += 1
					opt = opt or {}
					opt.vary = opt.vary or 0.025
					opt.name = "Ground"
					kit.landParts = {}
					Land.tri(kit, q[1] + O, q[2] + O, q[3] + O, n, thick, mat, color, opt)
					local m2, c2, o2 = mat, color, opt
					if kit.real then m2, c2, o2 = kit.real.land(mat, color, opt) end
					note(kit, O, q, m2, c2, o2, n)
				end
			end
		end
	end
	local function inside(q, x, z)
		local a, b, c = q[1], q[2], q[3]
		local d = (b.Z - c.Z) * (a.X - c.X) + (c.X - b.X) * (a.Z - c.Z)
		local u = ((b.Z - c.Z) * (x - c.X) + (c.X - b.X) * (z - c.Z)) / d
		local v = ((c.Z - a.Z) * (x - c.X) + (a.X - c.X) * (z - c.Z)) / d
		local w = 1 - u - v
		if u >= -0.001 and v >= -0.001 and w >= -0.001 then return u * a.Y + v * b.Y + w * c.Y end
		return nil
	end
	local function cell(l, v)
		for i = 1, #l - 1 do if v < l[i + 1] then return i end end
		return #l - 1
	end
	function land.y(x, z)
		local ci, cj = cell(xs, x), cell(zs, z)
		for i = math.max(1, ci - 1), math.min(nx - 1, ci + 1) do
			for j = math.max(1, cj - 1), math.min(nz - 1, cj + 1) do
				for _, q in T[i][j] do
					local y = inside(q, x, z)
					if y then return y, q[4] end
				end
			end
		end
		return h(x, z), V(0, 1, 0)
	end
	function land.at(x, z, yaw, dy)
		local y = land.y(x, z)
		return CF(O.X + x, O.Y + y + (dy or 0), O.Z + z) * A(0, yaw or 0, 0)
	end
	-- stand on the ground but lean with the slope by k (0..1)
	function land.lean(x, z, yaw, k, dy)
		local y, n = land.y(x, z)
		local up = (V(0, 1, 0) * (1 - k) + n * k).Unit
		local f = V(math.sin(math.rad(yaw or 0)), 0, math.cos(math.rad(yaw or 0)))
		local r = up:Cross(f).Unit
		return CFr.fromMatrix(V(O.X + x, O.Y + y + (dy or 0), O.Z + z), r, up, r:Cross(up))
	end
	-- face from (x,z) towards (tx,tz), level
	function land.face(x, z, tx, tz, dy)
		local y = land.y(x, z) + (dy or 0)
		return Kit.look(V(O.X + x, O.Y + y, O.Z + z), V(O.X + tx, O.Y + y, O.Z + tz))
	end
	function land.mark(name, x, z, tx, tz, dy)
		return kit:marker(name, tx and land.face(x, z, tx, tz, dy) or land.at(x, z, 0, dy))
	end
	return land
end
return Land
