--!nocheck
-- lune run tools/day_endshot <out dir> : the ending in the real Lane (client/DayEnding): on the way, four of the names, and all of them, for tools/day_film.py. Without the words. Owner: day
local fs, serde, process, R, luau = require("@lune/fs"), require("@lune/serde"), require("@lune/process"), require("@lune/roblox"), require("@lune/luau")
local V3, CF = R.Vector3.new, R.CFrame.new
local Plan = luau.load(fs.readFile("src/shared/DayMakers.luau"), { debugName = "P", environment = { CFrame = R.CFrame, Vector3 = R.Vector3 } })()
local map = serde.decode("json", fs.readFile("build/maps/" .. (process.args[3] or "Street1") .. ".json"))
local root = CF()
for _, m in map.markers do if m.name == "Customer" then root = CF(table.unpack(m.cf)) end end
local back = root:Inverse()
local n = 0
local CROWD = nil
local function shot(p, to, fov, lit, key)
	n += 1
	local parts, lights = {}, {}
	for i in Plan.LIST do if lit[i] or lit.all then
		local c = back * Plan.at(i) * CF(Plan.LAMP)
		table.insert(parts, { s = "Ball", z = { 0.13, 0.13, 0.13 }, c = { c:GetComponents() }, k = "ffb05c", m = "Neon", t = 0, r = 0, sh = false })
		local q = (back * Plan.at(i) * CF(Plan.LAMP) * CF(1.15, -0.25, 0.35)).Position
		table.insert(lights, { a = 0, b = if lit.all then 3.7 else 2.1, d = { 0, 0, -1 }, k = "ffb86c", kind = "PointLight", n = "Light", p = { q.X, q.Y, q.Z }, r = if lit.all then 16 else 7.5, sh = false })
	end end
	if key then local q = back * key table.insert(lights, { a = 0, b = 1.9, d = { 0, 0, -1 }, k = "ffc480", kind = "PointLight", n = "Light", p = { q.X, q.Y, q.Z }, r = 9, sh = false }) end
	local cam = back * R.CFrame.lookAt(p, to)
	fs.writeFile(`{process.args[1]}/f{n}.json`, serde.encode("json", { t = 1, parts = parts, lights = lights, cam = { cam:GetComponents() }, fov = fov, dim = 0, bars = 0, crowd = CROWD }))
end
shot(V3(-20, 8.4, -20.4), V3(0, 7.4, -23), 58, {})
for _, i in if process.args[2] then {} else { 1, 5, 8, 9, 10, 11, 12, 13 } do -- as in client/DayEnding before()
	local m = Plan.LIST[i]
	local lamp = (Plan.at(i) * CF(Plan.LAMP)).Position
	local lit = {}
	for k = 1, i do lit[k] = true end
	local side, out = ({ [1] = 1, [13] = 1 })[i] or -1, if m.side < 0 then 1 else -1
	local p, to = lamp + V3(5.6 * side, -0.5, 1.5 * out), lamp + V3(0, -1.05, 0.25 * out)
	shot(p, to, 46, lit, to:Lerp(p, 0.34) + V3(0, 0.5, 0))
end
-- the last one, with the people under the lamps (server/DayDoors)
local Pose = require("./folk_pose")
local WHO = string.split(process.args[2] or "ambrose", ",")
local crowd = {}
local function stand(who, cf, act)
	local P = Pose.new(who, { seed = #crowd + 3, mood = "warm" })
	P:play("idle") P.s.lookAt = V3(0, 5, -9)
	for _ = 1, 60 do P:step(1 / 60) end
	P:play(act)
	for _ = 1, 260 do P:step(1 / 60) end
	local ps = {}
	for name, c in P:solve() do ps[name] = { (back * cf * c):GetComponents() } end
	table.insert(crowd, { who = who, pose = ps })
end
for i, at in Plan.STAND do if at.X > -52 then stand(WHO[(i - 1) % #WHO + 1], R.CFrame.lookAt(at, V3(at.X + ((i * 7) % 9) - 4, 0, if Plan.LIST[i].side < 0 then -18 else -24)), if i % 2 == 0 then "idle" else "hatheart") end end
stand("ambrose", Plan.AMBROSE, "cradle")
CROWD = crowd
shot(V3(-52, 15.5, -19.5), V3(10, 7.5, -24), 62, { all = true })
