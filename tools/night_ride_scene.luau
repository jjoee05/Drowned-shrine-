--!nocheck
-- Writes build/maps/Area_ride.json: a stretch of the first night's ride as the rider sees it, for tools/render.mjs. lune run tools/night_ride_scene <seed> <from piece> <pieces> <s of the log> [x] [stump s offset]
local fs, serde, process, R, luau = require("@lune/fs"), require("@lune/serde"), require("@lune/process"), require("@lune/roblox"), require("@lune/luau")
local env = setmetatable({ Vector3 = R.Vector3, CFrame = R.CFrame }, { __index = _G })
local function load(f) return luau.load(fs.readFile(f), { environment = env, injectGlobals = true })() end
local Ride, Dress, Models = load("src/shared/night_ride.luau"), load("src/shared/night_ride_dress.luau"), {}
local a = process.args
local seed, i0, n, s, x = tonumber(a[1]) or 1, tonumber(a[2]) or 1, tonumber(a[3]) or 4, tonumber(a[4]) or 40, tonumber(a[5]) or 0
local V3, CF = R.Vector3.new, R.CFrame.new
local lay = Ride.layout(seed, 1, V3(0, 0, 0), 0)
local parts, lights = {}, {}
local function comps(c) local t = { c:GetComponents() } for k, v in t do t[k] = math.round(v * 1000) / 1000 end return t end
local function geo(name)
	if not Models[name] then Models[name] = serde.decode("json", fs.readFile("build/geo/" .. name .. ".json")) end
	return Models[name]
end
local function put(e)
	local m = geo(e.model)
	local k = if type(e.scale) == "number" then V3(e.scale, e.scale, e.scale) else e.scale
	for _, p in m.pieces do
		if not p.group then
			local cf = e.cf * CF(p.pos[1] * k.X, p.pos[2] * k.Y, p.pos[3] * k.Z)
			table.insert(parts, { s = p.shape, z = { p.size[1] * k.X, p.size[2] * k.Y, p.size[3] * k.Z }, c = comps(cf), k = string.sub(p.color, 2), m = p.mat, t = p.trans or 0, r = p.refl or 0, e = e.model .. "__" .. p.id, q = p.skin, sh = p.shadow ~= false })
		end
	end
	if e.lamp then
		local L = Dress.LAMP
		local at = (e.cf * CF(0, -2 * (if type(e.scale) == "number" then e.scale else 1), 0)).Position
		table.insert(lights, { p = { at.X, at.Y, at.Z }, d = { 0, -1, 0 }, k = string.sub(L.color, 2), b = L.b, r = L.r, kind = "PointLight", a = 0, sh = false, n = "Lamp" })
	end
end
for i = i0, math.min(#lay.pieces, i0 + n - 1) do
	for _, e in Dress.piece(Ride, lay, i, false) do put(e) end
	for _, t in lay.things do if t.s >= (i - 1) * 120 and t.s < i * 120 then put(Dress.thing(Ride, lay, t)) end end
end
local g, f, right = Ride.at(lay, s, x)
local slope = (Ride.at(lay, s + 4, x).Y - Ride.at(lay, s - 4, x).Y) / 8
local log = CFrame and CF or CF
local cf = R.CFrame.fromMatrix(g, right, V3(0, 1, 0)) * R.CFrame.Angles(math.atan(slope), 0, 0)
put({ model = "night_log", cf = cf, scale = 1 })
put({ model = "lantern_hang", cf = cf * CF(-2.25, 7.75, -12), scale = 0.62, lamp = true })
do
	local at, d = (cf * CF(0, 2.6, -15)).Position, (cf.LookVector + V3(0, -0.05, 0)).Unit
	table.insert(lights, { p = { at.X, at.Y, at.Z }, d = { d.X, d.Y, d.Z }, k = "ffb45e", b = 3.4, r = 60, kind = "SpotLight", a = 96, an = 96, sh = true, n = "Nose" })
end
if a[6] then
	local off = tonumber(a[6])
	local q, _, r2 = Ride.at(lay, s + off, tonumber(a[7]) or 0)
	put({ model = "night_stump", cf = R.CFrame.fromMatrix(q, -r2, V3(0, 1, 0)), scale = 1 })
	local e = q + V3(0, 5, 0) - f * 5
	table.insert(lights, { p = { e.X, e.Y, e.Z }, d = { 0, -1, 0 }, k = "ff9a3a", b = 2, r = 16, kind = "PointLight", a = 0, sh = false, n = "Eyes" })
end
local last = lay.pieces[#lay.pieces]
do -- the moon, low over the way down
	local e = g + V3(0, 6, 0)
	local d = V3(0.12, 0.13, -1).Unit
	local at = e + d * 700
	put({ model = "night_moon", cf = R.CFrame.lookAt(at, at + d), scale = 62 })
end
fs.writeFile("build/maps/Area_ride.json", serde.encode("json", { name = "Area_ride", parts = parts, lights = lights, markers = {} }))
local eye = cf * CF(0, 4.8 + 5, 1)
local look = cf * CF(0, 6, -30)
print(#parts .. " parts", string.format("--shot \"r|%.2f,%.2f,%.2f|%.2f,%.2f,%.2f\"", eye.X, eye.Y, eye.Z, look.X, look.Y, look.Z))
print(string.format("%.1f %.1f %.1f", g.X, g.Y, g.Z))
