--!nocheck
-- lune run tools/day_ride <out dir> road|lane <t,t,..> : the ride to town (Shared/DayRide) as frames for tools/day_film.py (map Area_road3, or StreetB = Street with Shop2 in it). Owner: day. Needs tools/beast_skel.py.
local fs, serde, process, R, luau = require("@lune/fs"), require("@lune/serde"), require("@lune/process"), require("@lune/roblox"), require("@lune/luau")
local E = { CFrame = R.CFrame, Vector3 = R.Vector3 }
local Ride = luau.load(fs.readFile("src/shared/DayRide.luau"), { debugName = "DayRide", environment = E })()
local V3, CF = R.Vector3.new, R.CFrame.new
local out, lane, times = process.args[1], process.args[2] == "lane", {}
for x in string.gmatch(process.args[3], "[^,]+") do table.insert(times, tonumber(x)) end
local road = serde.decode("json", fs.readFile("build/maps/Area_road3.json"))
local M = {}
for _, m in road.markers do M[m.name] = CF(table.unpack(m.cf)) end
local T = CF(M.Cart.Position + V3(3, 0, -0.4))
local pieces, wheels = {}, {}
local BEFORE = process.env.BEFORE ~= nil -- as it was until 31 Dec: the cloth and the lanterns by themselves
local gone = {}
local scene = if lane then serde.decode("json", fs.readFile("build/maps/Street1.json")) else road
local T2 = if lane then CF(-5.5, 0, -4.57) else T
for i, p in scene.parts do
	if not string.find(p.e or "", "^floor") and Ride.inBox(T2:PointToObjectSpace(V3(p.c[1], p.c[2], p.c[3]))) then table.insert(gone, i - 1) end
end
for _, p in road.parts do
	local name, id = string.match(p.e or "", "^(.-)__(.*)$")
	local c = CF(table.unpack(p.c))
	local at = T:ToObjectSpace(c)
	if BEFORE and not (name == "wagon_top" or name == "real_lantern") then continue end
	if (name and Ride.goes(name) or not name) and Ride.inBox(at.Position) then
		if id == "shafts" then at = Ride.LIFT * at end
		local q = { p = p, at = at, wheel = name and string.find(name, "wheel") ~= nil }
		table.insert(pieces, q)
		if q.wheel then
			local key = (if at.X > 0 then "f" else "b") .. (if at.Z > 0 then "l" else "r")
			wheels[key] = wheels[key] or {}
			table.insert(wheels[key], q)
			if id == "hub" then wheels[key].hub = CF(at.Position) end
		end
	end
end
for _, w in wheels do for i, q in ipairs(w) do q.hub = w.hub end end
print(#pieces .. " pieces of wagon")
local way, base
if lane then
	base = CF(-5.5, 0, -11.4) * R.CFrame.Angles(0, math.pi, 0)
	way = Ride.lane({ V3(-90, 0, -17.5), V3(-60, 0, -18.5), V3(-30, 0, -19.5), V3(0, 0, -19), V3(40, 0, -19) })
else
	base = M.Customer
	way = Ride.road({ M.WalkA4.Position + V3(-6, 0, 0), M.WalkA4.Position + V3(8, 0, 0), M.WalkA5.Position, M.WalkA6.Position, M.WalkA6.Position + V3(26, 0, -3) })
end
local function frame(t) return if lane then Ride.inLane(way, t, 69, V3(-4.5, 2.6, -6)) else Ride.onRoad(way, t) end
local b = { name = "unicorn", scale = Ride.SCALE }
function b:at(t) local f = frame(t) return { cf = f.horse, anim = if f.speed > 0.6 then "walk" else "alert", speed = f.speed, attrs = { Trust = 1, Glow = 0 }, eye = nil } end
local horse = require("./day_beast")(b)
local inv = base:Inverse()
local t, dt = -1, 1 / 60
for k, want in times do
	while t < want do horse.step(math.max(t, 0), dt) t += dt end
	local f = frame(want)
	local parts = {}
	local function put(p, cf) local q = table.clone(p) q.c, q.r, q.t = { (inv * cf):GetComponents() }, p.r or 0, p.t or 0 table.insert(parts, q) end
	for _, q in pieces do put(q.p, f.wagon * (if q.hub then q.hub * R.CFrame.Angles(0, 0, -f.roll / 1.74) * q.hub:Inverse() * q.at else q.at)) end
	if BEFORE then gone = {} end
	for _, s in if BEFORE then {} else Ride.shafts(f.wagon, f.horse) do put({ s = s.s, z = { s.size.X, s.size.Y, s.size.Z }, k = s.color, m = s.mat, t = 0 }, s.cf) end
	local pose = {}
	for n, c in horse.rig.world do
		local x = { (inv * c):GetComponents() }
		for v = 4, 12 do x[v] *= b.scale end
		pose[n] = x
	end
	local lights = {}
	for _, l in Ride.LAMPS do
		local lp = (inv * f.wagon * CF(l[1])).Position
		table.insert(lights, { a = 0, b = l[2], d = { 0, 0, -1 }, k = "ffb06a", kind = "PointLight", n = "Light", p = { lp.X, lp.Y, lp.Z }, r = if lane then l[3] * 1.35 else l[3], sh = false })
	end
	fs.writeFile(`{out}/f{k}.json`, serde.encode("json", { t = want, gone = gone, parts = parts, lights = lights, beast = if BEFORE then nil else { name = "unicorn", see = 1, pose = pose, fire = {}, glow = { color = { 0.1, 0.1, 0.1 }, burn = {}, tint = { 1, 1, 1 } }, coat = Ride.COAT }, cam = { (inv * f.cam):GetComponents() }, fov = f.fov, dim = 0, bars = 1 }))
end
