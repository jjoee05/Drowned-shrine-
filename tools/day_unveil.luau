--!nocheck
-- lune run tools/day_unveil <out dir> <2|3|town> <t,t,..> : the new cart is seen for the first time (Shared/DayUnveil), as frames for tools/day_film.py: lamps, moth, neighbours, camera. t = seconds from when the black lifts. Owner: day.
-- needs build/maps/Area_road<cart>.json (world/build), node tools/day_mothgeo.mjs, python3 tools/folk_bones.py
local fs, serde, process, R, luau = require("@lune/fs"), require("@lune/serde"), require("@lune/process"), require("@lune/roblox"), require("@lune/luau")
local E = { CFrame = R.CFrame, Vector3 = R.Vector3 }
local function pure(n) return luau.load(fs.readFile("src/shared/" .. n .. ".luau"), { debugName = n, environment = E })() end
local U, Moth, Pose = pure("DayUnveil"), pure("DayMoth"), require("./folk_pose")
local V3, CF = R.Vector3.new, R.CFrame.new
local out, cart, times = process.args[1], process.args[2], {}
for x in string.gmatch(process.args[3], "[^,]+") do table.insert(times, tonumber(x)) end
local map = serde.decode("json", fs.readFile(if cart == "town" then "build/maps/Street1.json" else "build/maps/Area_road" .. cart .. ".json"))
local F, root
for _, m in map.markers do
	local c = CF(table.unpack(m.cf))
	if m.name == "Cart" then F = R.CFrame.lookAt(c.Position, c.Position + c.LookVector * V3(1, 0, 1)) elseif m.name == "Customer" then root = c end
end
if cart == "town" then for _, p in map.parts do if p.e == "wagon_top__canvas" then F = CF(p.c[1] - 3, 0, p.c[3]) end end end
local ground = if cart == "town" then 0 else 0.6
local lamps, mine = {}, {}
for i, l in map.lights do
	local q = F:PointToObjectSpace(V3(l.p[1], l.p[2], l.p[3]))
	if math.abs(q.X - 3) < 7.5 and math.abs(q.Z) < 7 and q.Y > 3.5 then table.insert(lamps, q) mine[i] = q end
end
local u = U.new(U.order(lamps), 16 / 9)
print("lamps " .. u.n .. ", all lit at " .. u.all .. ", long " .. u.long)
local function near(q) local best, d = 1, 1e9 for i, l in u.lamps do local e = (l - q).Magnitude if e < d then best, d = i, e end end return best end
local flames, glass = {}, {}
for i, p in map.parts do
	if p.e == "real_lantern__glass" then
		local q = F:PointToObjectSpace(V3(p.c[1], p.c[2], p.c[3]))
		if math.abs(q.X - 3) < 7.5 and math.abs(q.Z) < 7 and q.Y > 3.5 then glass[i] = near(q) end
	end
	if p.m == "Neon" and p.e and string.find(p.e, "flame") then
		local q = F:PointToObjectSpace(V3(p.c[1], p.c[2], p.c[3]))
		if math.abs(q.X - 3) < 7.5 and math.abs(q.Z) < 7 and q.Y > 3.5 then flames[i] = near(q) end
	end
end
local WHO = { "hob", "nan", "strake", "bess", "tam" }
local crowd = {}
for i, q in U.crowd do
	local p = Pose.new(WHO[i], { attrs = {}, seed = i * 3 })
	local at = F * CF(q.x + 3, 0, q.z)
	local g = V3(at.X, ground, at.Z)
	local cf = R.CFrame.lookAt(g, V3(F.X, ground, F.Z) + F.RightVector * 3) * R.CFrame.Angles(0, q.turn * 0.3, 0)
	p.s.lookAt = cf:PointToObjectSpace((F * CF(3, 6, -3)).Position)
	p:play(if i % 2 == 0 then "peer" else "idle")
	table.insert(crowd, { p = p, cf = cf, q = q })
end
local Def = serde.decode("json", fs.readFile("build/geo/day_mothp.json"))
local bones = {}
for _, b in Def.bones do bones[b[1]] = V3(b[3], b[4], b[5]) end
local m, dt, t = Moth.new(3, u.lamps[1] + V3(3.5, -2.4, -5)), 1 / 60, 0
for k, at in times do
	while t < at do
		local go = U.moth(u, t)
		m.up = if go then 0 else m.up
		Moth.step(m, dt, go or V3(4, 5.2, -4), nil)
		for _, c in crowd do
			if not c.said and t > u.all + c.q.at then c.said = true c.p:play(c.q.anim) end
			c.p:step(dt)
		end
		t += dt
	end
	local back = root:Inverse() * F
	local cam, fov = U.shot(u, at)
	cam = back * cam
	local off, dim = {}, {}
	for i, w in flames do table.insert(off, { i - 1, U.glow(u, w, at) }) end
	for i, q in mine do table.insert(dim, { i - 1, U.glow(u, near(q), at) }) end
	local lit = {}
	for i, w in glass do if U.glow(u, w, at) > 0 then table.insert(lit, i - 1) end end
	local people = {}
	for i, c in crowd do
		local pose = {}
		for n, cf in c.p:solve() do pose[n] = { (root:Inverse() * c.cf * cf):GetComponents() } end
		table.insert(people, { who = WHO[i], pose = pose })
	end
	local parts, w, lights = {}, Moth.wings(m), {}
	for _, pc in Def.pieces do
		local o = bones[pc.bone] or V3(0, 0, 0)
		local c = back * m.cf * CF(o * 0.95) * (w[pc.bone] or CF()) * CF((V3(pc.pos[1], pc.pos[2], pc.pos[3]) - o) * 0.95)
		table.insert(parts, { s = "Part", z = { pc.size[1] * 0.95, pc.size[2] * 0.95, pc.size[3] * 0.95 }, c = { c:GetComponents() }, k = string.sub(pc.color, 2), m = pc.mat or "Fabric", t = 0, r = 0, sh = false, e = "day_mothp__" .. pc.id })
	end
	local mp = (back * CF(m.p)).Position
	table.insert(lights, { a = 0, b = 0.9, d = { 0, 0, -1 }, k = "ffbe6e", kind = "PointLight", n = "Light", p = { mp.X, mp.Y + 0.6, mp.Z }, r = 11, sh = false })
	fs.writeFile(`{out}/f{k}.json`, serde.encode("json", { t = at, parts = parts, lights = lights, crowd = people, off = off, lit = lit, dim2 = dim, cam = { cam:GetComponents() }, fov = fov, dim = 0, bars = math.clamp((u.long - at) / 0.6, 0, 1), black = 1 - math.clamp(at / 1.1, 0, 1) }))
end
