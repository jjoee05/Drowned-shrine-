--!nocheck
-- lune run tools/day_fairshot <out dir> <2|3|town> "<camera x,y,z|target x,y,z|fov>;…" [plain] : the pitch on a fair day (Shared/DayFair), seen from places in the pitch's own space, for tools/day_film.py. Owner: day.
local fs, serde, process, R, luau = require("@lune/fs"), require("@lune/serde"), require("@lune/process"), require("@lune/roblox"), require("@lune/luau")
local Fair = luau.load(fs.readFile("src/shared/DayFair.luau"), { debugName = "DayFair", environment = { CFrame = R.CFrame, Vector3 = R.Vector3 } })()
local V3, CF = R.Vector3.new, R.CFrame.new
local out, cart, plain = process.args[1], process.args[2], process.args[4] == "plain"
local map = serde.decode("json", fs.readFile(if cart == "town" then "build/maps/Street1.json" else "build/maps/Area_road" .. cart .. ".json"))
local F, root
for _, m in map.markers do
	local c = CF(table.unpack(m.cf))
	if m.name == "Cart" then F = R.CFrame.lookAt(c.Position, c.Position + c.LookVector * V3(1, 0, 1)) * CF(if cart == "2" then 1.6 else 3, 0, 0) elseif m.name == "Customer" then root = c end
end
if cart == "town" then for _, p in map.parts do if p.e == "wagon_top__canvas" then F = CF(p.c[1], 0, p.c[3]) end end end
local plan = Fair.plan(function() return -0.2 end)
local wedding = process.args[4] == "wedding" -- the good linen, and petals (client/DayPetals)
local WHITE = { "#efe6d6", "#e6cfc4", "#f3ede2", "#d9b0a8" }
if wedding then for _, q in plan.things do if q.color then q.color = WHITE[(q.seed or 0) % #WHITE + 1] end end end
print(#plan.things .. " things on " .. #plan.ropes .. " ropes")
local Geo = {}
local function pieces(model) Geo[model] = Geo[model] or serde.decode("json", fs.readFile("build/geo/" .. model .. ".json")).pieces return Geo[model] end
local back = root:Inverse() * F
local parts, lights = {}, {}
local function put(model, cf, size, color)
	for _, p in pieces(model) do
		local c = back * cf * CF(V3(p.pos[1], p.pos[2], p.pos[3]) * size)
		table.insert(parts, { s = "Part", z = { p.size[1] * size, p.size[2] * size, p.size[3] * size }, c = { c:GetComponents() }, k = string.sub(color or p.color, 2), m = p.mat, t = 0, r = 0, sh = true, e = model .. "__" .. p.id })
	end
end
if wedding then
	math.randomseed(5)
	for i = 1, 230 do
		local lie, a, r = i > 110, math.random() * 6.28, (if i > 60 and i < 200 then 3.4 else 10) * math.sqrt(math.random())
		local c = CF(math.cos(a) * r, if lie then 0.03 else math.random() * 8, math.sin(a) * r) * R.CFrame.Angles(if lie then 0 else math.random() * 2, math.random() * 6, if lie then 0.05 else math.random() * 2)
		table.insert(parts, { s = "Ball", z = { 0.1, 0.014, 0.16 }, c = { c:GetComponents() }, k = string.sub(({ "#f3e6da", "#ecd3cb", "#e2b7b0", "#f6efe6", "#d99c9c" })[i % 5 + 1], 2), m = "Fabric", t = 0, r = 0, sh = false })
	end
end
if not plain then
	local t = 3.4
	for _, c in plan.poles do put("day_fairpole", c, 1) end
	for _, q in plan.things do
		local c = Fair.hang(plan, q, t)
		put(q.model, c, q.size, q.color)
		if q.light then local p = (back * c * CF(0, -0.5 * q.size, 0)).Position table.insert(lights, { a = 0, b = 1.5, d = { 0, 0, -1 }, k = "ffa95c", kind = "PointLight", n = "Light", p = { p.X, p.Y, p.Z }, r = 12, sh = false }) end
	end
	for _, r in plan.ropes do for _, b in Fair.bits(r, t, 14) do
		local d = b[2] - b[1]
		local c = back * R.CFrame.lookAt((b[1] + b[2]) / 2, b[2]) * R.CFrame.Angles(0, math.pi / 2, 0)
		table.insert(parts, { s = "Cylinder", z = { d.Magnitude + 0.02, 0.05, 0.05 }, c = { c:GetComponents() }, k = "6b5a44", m = "Fabric", t = 0, r = 0, sh = false })
	end end
end
local k = 0
for shot in string.gmatch(process.args[3], "[^;]+") do
	k += 1
	local n = {}
	for x in string.gmatch(shot, "[^,|]+") do table.insert(n, tonumber(x)) end
	local cam = back * R.CFrame.lookAt(V3(n[1], n[2], n[3]), V3(n[4], n[5], n[6]))
	fs.writeFile(`{out}/f{k}.json`, serde.encode("json", { t = 1, parts = parts, lights = lights, cam = { cam:GetComponents() }, fov = n[7], dim = 0, bars = 0 }))
end
