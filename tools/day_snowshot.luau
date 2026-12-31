--!nocheck
-- lune run tools/day_snowshot <out dir> <height of the sheet> "<camera|target|fov>;…" : a snow day in the Lane (client/DaySnow), for tools/day_film.py. The flakes are small balls: how they look in Roblox is not to be seen here. Owner: day
local fs, serde, process, R = require("@lune/fs"), require("@lune/serde"), require("@lune/process"), require("@lune/roblox")
local V3, CF = R.Vector3.new, R.CFrame.new
local map = serde.decode("json", fs.readFile("build/maps/Street1.json"))
local root = CF()
for _, m in map.markers do if m.name == "Customer" then root = CF(table.unpack(m.cf)) end end
local back = root:Inverse()
local parts = {}
local function put(s, z, c, t, k) c = back * c table.insert(parts, { s = s, z = z, c = { c:GetComponents() }, k = k or "a3aec2", m = "Snow", t = t or 0, r = 0, sh = false }) end
local function mesh(model, size, cf) for _, p in serde.decode("json", fs.readFile("build/geo/" .. model .. ".json")).pieces do
	local c = back * cf * CF(V3(p.pos[1], p.pos[2], p.pos[3]) * size)
	table.insert(parts, { s = "Part", z = { p.size[1] * size, p.size[2] * size, p.size[3] * size }, c = { c:GetComponents() }, k = string.sub(p.color, 2), m = p.mat, t = 0, r = 0, sh = true, e = model .. "__" .. p.id })
end end
put("Block", { 190, 0.05, 23 }, CF(0, tonumber(process.args[2]), -20.1))
for i = 1, 26 do
	local far = i % 2 == 0
	local x = -84 + i * 6.5 + (i * 37 % 5) - 2
	mesh("day_snowdrift", 0.8 + (i * 17 % 5) * 0.12, CF(x, 0, if far then -30.6 - (i * 13 % 7) * 0.08 else -9.9 + (i * 11 % 6) * 0.1) * R.CFrame.Angles(0, (if far then math.pi else 0) + (i * 23 % 9 - 4) * 0.03, 0))
end
for _, q in { { -7, -12.6 }, { 6, -14 }, { -19, -16.5 }, { 17, -19 }, { -2, -24 } } do mesh("day_snowheap", 1, CF(q[1], 0, q[2]) * R.CFrame.Angles(0, q[1] * 0.7, 0)) end
math.randomseed(3)
local k = 0
for shot in string.gmatch(process.args[3], "[^;]+") do
	k += 1
	local n = {}
	for x in string.gmatch(shot, "[^,|]+") do table.insert(n, tonumber(x)) end
	local own = table.clone(parts)
	local keep = parts parts = own
	for _ = 1, 700 do local d = 0.05 + math.random() * 0.06 put("Ball", { d, d, d }, CF(n[1] + (math.random() - 0.5) * 48, n[2] + math.random() * 16 - 5, n[3] + (math.random() - 0.5) * 48), 0.15, "e8eefa") end
	local cam = back * R.CFrame.lookAt(V3(n[1], n[2], n[3]), V3(n[4], n[5], n[6]))
	fs.writeFile(`{process.args[1]}/f{k}.json`, serde.encode("json", { t = 1, parts = own, lights = {}, cam = { cam:GetComponents() }, fov = n[7], dim = 0, bars = 0 }))
	parts = keep
end
