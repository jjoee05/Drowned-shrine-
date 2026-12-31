--!nocheck
-- lune run tools/day_model <out dir> <map> <model> "<x,z,yaw degrees>" "<camera|target|fov>;…" : one of our models standing in a built map, for tools/day_film.py. Places are measured from the Customer marker's point, along the map's own axes. Owner: day.
local fs, serde, process, R = require("@lune/fs"), require("@lune/serde"), require("@lune/process"), require("@lune/roblox")
local V3, CF = R.Vector3.new, R.CFrame.new
local a = process.args
local map = serde.decode("json", fs.readFile("build/maps/" .. a[2] .. ".json"))
local root
for _, m in map.markers do if m.name == "Customer" then root = CF(table.unpack(m.cf)) end end
local function nums(s) local n = {} for x in string.gmatch(s, "[^,|]+") do table.insert(n, tonumber(x)) end return n end
local p = nums(a[4])
local base = CF(root.X, 0.4, root.Z)
local at = base * CF(p[1], 0, p[2]) * R.CFrame.Angles(0, math.rad(p[3]), 0)
local parts, lights = {}, {}
local inv = root:Inverse()
for _, q in serde.decode("json", fs.readFile("build/geo/" .. a[3] .. ".json")).pieces do
	local c = inv * at * CF(q.pos[1], q.pos[2], q.pos[3])
	table.insert(parts, { s = "Part", z = q.size, c = { c:GetComponents() }, k = string.sub(q.color, 2), m = q.mat, t = q.trans or 0, r = q.refl or 0, sh = true, e = a[3] .. "__" .. q.id })
	if q.id == "flame" then for _, s in { -1, 1 } do local l = (inv * at * CF(1.98 + 0.5, 4.8, 1.9 * s)).Position table.insert(lights, { a = 0, b = 1.7, d = { 0, 0, -1 }, k = "ffb060", kind = "PointLight", n = "Light", p = { l.X, l.Y, l.Z }, r = 16, sh = false }) end end
end
local k = 0
for shot in string.gmatch(a[5], "[^;]+") do
	k += 1
	local n = nums(shot)
	local cam = inv * R.CFrame.lookAt((base * V3(n[1], n[2], n[3])), (base * V3(n[4], n[5], n[6])))
	fs.writeFile(`{a[1]}/f{k}.json`, serde.encode("json", { t = 1, parts = parts, lights = lights, cam = { cam:GetComponents() }, fov = n[7], dim = 0, bars = 0 }))
end
