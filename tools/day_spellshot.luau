--!nocheck
-- lune run tools/day_spellshot <out dir> <how many burn> "<camera|target|fov>;…" [2|3] : the four lanterns of the first spell on the road (server/DayFirstSpell), camera from where the customer stands, for tools/day_film.py. Owner: day
local fs, serde, process, R = require("@lune/fs"), require("@lune/serde"), require("@lune/process"), require("@lune/roblox")
local V3, CF = R.Vector3.new, R.CFrame.new
local map = serde.decode("json", fs.readFile("build/maps/Area_road" .. (process.args[4] or "2") .. ".json"))
local root = CF()
for _, m in map.markers do if m.name == "Customer" then root = CF(table.unpack(m.cf)) end end
local at0, back, parts, lights = root.Position, root:Inverse(), {}, {}
local burn = tonumber(process.args[2])
local AT = { { -10.5, -9 }, { 1.5, -13.5 }, { 7, -14.5 }, { 22, -9 } } -- as in server/DayFirstSpell
local function mesh(model, size, cf, lit) for _, p in serde.decode("json", fs.readFile("build/geo/" .. model .. ".json")).pieces do
	if p.mat == "Neon" and not lit then continue end
	local c = back * cf * CF(V3(p.pos[1], p.pos[2], p.pos[3]) * size)
	table.insert(parts, { s = "Part", z = { p.size[1] * size, p.size[2] * size, p.size[3] * size }, c = { c:GetComponents() }, k = string.sub(p.color, 2), m = p.mat, t = if p.mat == "Glass" then 0.6 else 0, r = 0, sh = true, e = model .. "__" .. p.id })
end end
for i, o in AT do
	local at = at0 + V3(o[1], -0.35, o[2])
	local foot = R.CFrame.lookAt(at, V3(at0.X, at.Y, at0.Z)) * R.CFrame.Angles(0, if o[1] > 5 then 0.5 else -0.35, 0)
	local hang = foot * CF(0, 5.5 - 2.4, -1.47)
	mesh("bench_lamp_post", 0.72, foot, false)
	mesh("real_lantern", 1.5, hang, i <= burn)
	local p = (back * hang * CF(0, 0.85, 0)).Position
	table.insert(lights, if i <= burn then { a = 0, b = 1.4, d = { 0, 0, -1 }, k = "ffb060", kind = "PointLight", n = "Light", p = { p.X, p.Y, p.Z }, r = 17, sh = false } else { a = 0, b = 1.6, d = { 0, 0, -1 }, k = "ff4a20", kind = "PointLight", n = "Light", p = { p.X, p.Y, p.Z }, r = 6, sh = false })
end
local k = 0
for shot in string.gmatch(process.args[3], "[^;]+") do
	k += 1
	local n = {}
	for x in string.gmatch(shot, "[^,|]+") do table.insert(n, tonumber(x)) end
	local cam = back * R.CFrame.lookAt(at0 + V3(n[1], n[2], n[3]), at0 + V3(n[4], n[5], n[6]))
	fs.writeFile(`{process.args[1]}/f{k}.json`, serde.encode("json", { t = 1, parts = parts, lights = lights, cam = { cam:GetComponents() }, fov = n[7], dim = 0, bars = 0 }))
end
