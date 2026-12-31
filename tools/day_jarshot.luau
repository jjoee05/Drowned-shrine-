--!nocheck
-- lune run tools/day_jarshot <out dir> <map> "<t,camera|target|fov>;…" : the savings jar going over (Shared/DayJar: tilt, left, pour), as client/DayJar places it, for tools/day_film.py. t < 0 = full and upright. Camera from the Customer mark
local fs, serde, process, R, luau = require("@lune/fs"), require("@lune/serde"), require("@lune/process"), require("@lune/roblox"), require("@lune/luau")
local Plan = luau.load(fs.readFile("src/shared/DayJar.luau"), { environment = { CFrame = R.CFrame, Vector3 = R.Vector3 } })()
local V3, CF, A = R.Vector3.new, R.CFrame.new, R.CFrame.Angles
local a = process.args
local map = serde.decode("json", fs.readFile("build/maps/" .. a[2] .. ".json"))
local root
for _, m in map.markers do if m.name == "Customer" then root = CF(table.unpack(m.cf)) end end
local base, inv, S = CF(root.Position), root:Inverse(), Plan.SIZE
local low, sum, n, gone = 1e9, V3(0, 0, 0), 0, {}
for _, name in { "wandbox_open", "coin_pile" } do
	for i, q in map.parts do
		local p = V3(q.c[1], q.c[2], q.c[3])
		if string.find(q.e or "", name, 1, true) and (p - root.Position).Magnitude < 9 then low = math.min(low, p.Y - math.min(q.z[1], q.z[2], q.z[3]) / 2) sum += p n += 1 table.insert(gone, i - 1) end
	end
	if n > 0 then break end
end
local at = sum / n
local to = root.Position - at
local J = CF(at.X, low, at.Z) * A(0, math.atan2(-to.X, -to.Z) + math.pi + 0.25, 0)
print("jar at", (base:Inverse() * J).Position, "falls towards", (base:Inverse() * J).RightVector)
local W0, us0 = Plan.way(J.Position, root)
local soft = {}
for _, q in map.parts do if string.find(q.e or "", "cushion", 1, true) and (V3(q.c[1], q.c[2], q.c[3]) - root.Position).Magnitude < 9 then table.insert(soft, q) end end
local function ground(x, z) -- the game asks with a ray; here a cushion is a rounded box
	local best = 0
	for _, q in soft do
		local c = CF(table.unpack(q.c))
		local p = c:Inverse() * (W0 * V3(x, 0, z))
		local u, v = math.abs(p.X) / q.z[1] * 2, math.abs(p.Z) / q.z[3] * 2
		if u < 1 and v < 1 then best = math.max(best, q.c[2] - low + q.z[2] / 2 * (1 - 0.6 * math.max(u, v) ^ 6)) end
	end
	return best
end
local rise = ground(0.8 * S, 0)
print("cushions", #soft, "rise", rise)
local model = serde.decode("json", fs.readFile("build/geo/day_jar.json"))
local k = 0
for shot in string.gmatch(a[3], "[^;]+") do
	k += 1
	local v = {}
	for x in string.gmatch(shot, "[^,|]+") do table.insert(v, tonumber(x)) end
	local x, parts, lights = v[1], {}, {}
	local F, us = Plan.way(J.Position, root)
	local at, lid = Plan.over(J, F, us, x, rise)
	local level = math.ceil(10 * Plan.left(x) - 0.01)
	local function put(e, z, c, col, mat, trans, refl) table.insert(parts, { s = "Part", z = z, c = { (inv * c):GetComponents() }, k = string.gsub(col, "#", ""), m = mat, t = trans or 0, r = refl or 0, sh = true, e = e }) end
	for _, p in model.pieces do
		local tier = string.match(p.id, "^tier_(%d)")
		if tier and tonumber(tier) >= level then continue end
		local z = { p.size[1] * S, p.size[2] * S, p.size[3] * S }
		local frame = if p.bone == "Cap" then lid * CF(0, -0.8 * S, 0) else at
		put("day_jar__" .. p.id, z, frame * CF(V3(p.pos[1], p.pos[2], p.pos[3]) * S), p.color, p.mat or "Glass", p.trans, p.refl)
	end
	for i = 1, Plan.POUR do
		local c = Plan.pour(i, x, us, rise, ground(Plan.rest(i, us)))
		if c then local q = F * c table.insert(parts, { s = "Cylinder", z = { 0.025, 0.2, 0.2 }, c = { (inv * q):GetComponents() }, k = if i % 3 == 0 then "a9743a" else "c39a4b", m = "Metal", t = 0, r = 0.12, sh = true, e = "" }) end
	end
	local lp = (inv * J * CF(0, 0.55, 0)).Position
	table.insert(lights, { a = 0, b = math.max(0, 0.9 - math.max(0, x)), d = { 0, 0, -1 }, k = "ffc46e", kind = "PointLight", n = "Light", p = { lp.X, lp.Y, lp.Z }, r = 4.5, sh = false })
	local cam = inv * R.CFrame.lookAt(base * V3(v[2], v[3], v[4]), base * V3(v[5], v[6], v[7]))
	fs.writeFile(`{a[1]}/f{k}.json`, serde.encode("json", { t = 1, gone = gone, parts = parts, lights = lights, crowd = {}, cam = { cam:GetComponents() }, fov = v[8], dim = 0, bars = 0 }))
end
