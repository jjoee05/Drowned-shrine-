--!nocheck
-- lune run tools/day_coachshot <out dir> <Area_road2|Area_road3> "<t,camera x,y,z|target|fov>;…" [who] : the collector's coach (Shared/DayCoach) as it comes, stands and goes, for tools/day_film.py. t = seconds since it set out, or -x = x seconds since it left.
-- Places are measured from the Customer marker, along the map's axes; the counter is at +Z. who stands by the door once it is open. Owner: day. Needs tools/beast_skel.py, tools/folk_bones.py.
local fs, serde, process, R, luau = require("@lune/fs"), require("@lune/serde"), require("@lune/process"), require("@lune/roblox"), require("@lune/luau")
local E = { CFrame = R.CFrame, Vector3 = R.Vector3 }
local Ride = luau.load(fs.readFile("src/shared/DayRide.luau"), { debugName = "DayRide", environment = E })()
local Plan = luau.load(fs.readFile("src/shared/DayCoach.luau"), { debugName = "DayCoach", environment = { CFrame = R.CFrame, Vector3 = R.Vector3, require = function() return Ride end } })()
local V3, CF, A = R.Vector3.new, R.CFrame.new, R.CFrame.Angles
local a = process.args
local map = serde.decode("json", fs.readFile("build/maps/" .. a[2] .. ".json"))
local M = {}
for _, m in map.markers do M[m.name] = CF(table.unpack(m.cf)) end
local root = M.Customer
local l = {}
for _, m in { "WalkA1", "WalkA2", "WalkA3", "Door", "WalkA4", "WalkA5", "WalkA6" } do table.insert(l, M[m].Position + (if m == "Door" then V3(0, 0, 0.6) else V3(0, 0, 0))) end
table.insert(l, 1, l[1] - V3(34, 0, -1)) table.insert(l, l[#l] + V3(34, 0, 0))
local w = Plan.way(l, root.Position)
print(string.format("stands at %s after %.1f s", tostring(Plan.at(w, 99).coach.Position), Plan.STOP))
local model = serde.decode("json", fs.readFile("build/geo/day_coach.json"))
local bones = {}
for _, b in model.bones do bones[b[1]] = V3(b[3], b[4], b[5]) end
local R_ = { WFR = 1.26, WFL = 1.26, WBR = 1.70, WBL = 1.70 }
local inv, base = root:Inverse(), CF(root.X, 0.4, root.Z)
local k = 0
for shot in string.gmatch(a[3], "[^;]+") do
	k += 1
	local n = {}
	for x in string.gmatch(shot, "[^,|]+") do table.insert(n, tonumber(x)) end
	local t = n[1]
	local f = if t < 0 then Plan.leave(w, -t) else Plan.at(w, t)
	local open = if t < 0 then 0 else Plan.door(t)
	local parts, lights = {}, {}
	for _, q in model.pieces do
		local o = bones[q.bone]
		local turn = if R_[q.bone] then A(0, 0, -f.roll / R_[q.bone]) elseif q.bone == "Door" then A(0, -1.75 * open, 0) else CF()
		local c = inv * f.coach * CF(o) * turn * CF(V3(q.pos[1], q.pos[2], q.pos[3]) - o)
		table.insert(parts, { s = "Part", z = q.size, c = { c:GetComponents() }, k = string.sub(q.color, 2), m = q.mat, t = q.trans or 0, r = q.refl or 0, sh = true, e = "day_coach__" .. q.id })
	end
	for _, s in Ride.shafts(f.coach, f.horse, V3(2.95, 5.0, 0.35)) do table.insert(parts, { s = s.s, z = { s.size.X, s.size.Y, s.size.Z }, c = { (inv * s.cf):GetComponents() }, k = "120d0b", m = s.mat, t = 0, r = 0, sh = false }) end
	for _, z in { 1.9, -1.9 } do local p = (inv * f.coach * CF(2.45, 4.8, z)).Position table.insert(lights, { a = 0, b = 1.7, d = { 0, 0, -1 }, k = "ffae60", kind = "PointLight", n = "Light", p = { p.X, p.Y, p.Z }, r = 16, sh = false }) end
	if open > 0 then local p = (inv * f.coach * CF(-0.18, 4, 2.0)).Position table.insert(lights, { a = 0, b = 2.2 * open, d = { 0, 0, -1 }, k = "ffae60", kind = "PointLight", n = "Light", p = { p.X, p.Y, p.Z }, r = 9, sh = false }) end
	local b = { name = "unicorn", scale = Ride.SCALE }
	function b:at(x) local q = Plan.at(w, x) return { cf = f.horse, anim = if f.speed > 0.6 then "walk" else "alert", speed = f.speed, attrs = { Trust = 1, Glow = 0 } } end
	local horse = require("./day_beast")(b)
	for i = 1, 80 do horse.step(math.abs(t) + i / 60, 1 / 60) end
	local pose = {}
	for name, c in horse.rig.world do
		local x = { (inv * c):GetComponents() }
		for v = 4, 12 do x[v] *= b.scale end
		pose[name] = x
	end
	local crowd = nil
	if a[4] and open > 0.5 then
		local P = require("./folk_pose").new(a[4], { attrs = {}, seed = 3 })
		P:play("idle")
		for _ = 1, 90 do P:step(1 / 60) end
		local g = (f.coach * CF(Plan.step + V3(0.6, 0, 0.7))).Position
		local at = R.CFrame.lookAt(g, V3(root.X, g.Y, root.Z))
		local ps = {}
		for name, c in P:solve() do ps[name] = { (inv * at * c):GetComponents() } end
		crowd = { { who = a[4], pose = ps } }
	end
	local cam = inv * R.CFrame.lookAt(base * V3(n[2], n[3], n[4]), base * V3(n[5], n[6], n[7]))
	fs.writeFile(`{a[1]}/f{k}.json`, serde.encode("json", { t = 1, parts = parts, lights = lights, crowd = crowd, beast = { name = "unicorn", see = 1, pose = pose, fire = {}, glow = { color = { 0.1, 0.1, 0.1 }, burn = {}, tint = { 1, 1, 1 } }, coat = Ride.DARK }, cam = { cam:GetComponents() }, fov = n[8], dim = 0, bars = 0 }))
end
