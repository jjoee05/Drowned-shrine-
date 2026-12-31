--!nocheck
-- lune run tools/day_jarshot <out dir> <seconds into the round> "<camera|target|fov>;…" : Nib's jars in the air over the Lane (Shared/DayJars), for tools/day_film.py. Without Nib. Owner: day
local fs, serde, process, R, luau = require("@lune/fs"), require("@lune/serde"), require("@lune/process"), require("@lune/roblox"), require("@lune/luau")
local V3, CF = R.Vector3.new, R.CFrame.new
local J = luau.load(fs.readFile("src/shared/DayJars.luau"), { debugName = "J", environment = { CFrame = R.CFrame, Vector3 = R.Vector3 } })()
local map = serde.decode("json", fs.readFile("build/maps/Street1.json"))
local root = CF()
for _, m in map.markers do if m.name == "Customer" then root = CF(table.unpack(m.cf)) end end
local back, parts, lights = root:Inverse(), {}, {}
local function mesh(model, size, cf) for _, p in serde.decode("json", fs.readFile("build/geo/" .. model .. ".json")).pieces do
	local c = back * cf * CF(V3(p.pos[1], p.pos[2], p.pos[3]) * size)
	table.insert(parts, { s = "Part", z = { p.size[1] * size, p.size[2] * size, p.size[3] * size }, c = { c:GetComponents() }, k = string.sub(p.color, 2), m = p.mat, t = p.trans or (if p.mat == "Glass" then 0.5 else 0), r = 0, sh = true, e = model .. "__" .. p.id })
end end
math.randomseed(4)
local now = tonumber(process.args[2])
for _, q in J.plan() do
	local v, s = J.throw(math.random(), math.random(), math.random(), q.gold), now - q.t
	if s > 0 and J.at(v, s).Y > 0 then mesh(if q.gold then "bottle_a" else "jam_jar", if q.gold then 1.35 else 1.7, CF(J.at(v, s)) * R.CFrame.Angles(s * 4, 0, s * 2)) local p = (back * CF(J.at(v, s))).Position table.insert(lights, { a = 0, b = 2.4, d = { 0, 0, -1 }, k = if q.gold then "ffd678" else "ff9654", kind = "PointLight", n = "Light", p = { p.X, p.Y, p.Z }, r = 8, sh = false }) end
end
mesh("real_lantern", 1.2, CF(J.NIB + V3(0.3, 1.16, 2.5)))
do local p = (back * CF(J.NIB + V3(0.3, 1.8, 2.5))).Position table.insert(lights, { a = 0, b = 1.4, d = { 0, 0, -1 }, k = "ffb060", kind = "PointLight", n = "Light", p = { p.X, p.Y, p.Z }, r = 17, sh = false }) end
mesh("real_crate", 1, CF(J.NIB + V3(0.6, 0, 2.6)) * R.CFrame.Angles(0, 0.3, 0))
local k = 0
for shot in string.gmatch(process.args[3], "[^;]+") do
	k += 1
	local n = {}
	for x in string.gmatch(shot, "[^,|]+") do table.insert(n, tonumber(x)) end
	local cam = back * R.CFrame.lookAt(V3(n[1], n[2], n[3]), V3(n[4], n[5], n[6]))
	fs.writeFile(`{process.args[1]}/f{k}.json`, serde.encode("json", { t = 1, parts = parts, lights = lights, cam = { cam:GetComponents() }, fov = n[7], dim = 0, bars = 0 }))
end
