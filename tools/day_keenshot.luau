--!nocheck
-- lune run tools/day_keenshot <out dir> <map> "<who,keen 0..4,seconds since;…>" (a queue: join people with + and add ,x,z,turn from the customer's place; w at the end = a wand in his hand) "<camera|target|fov>" : what somebody's face says of the wand in your hand (attribute Keen, Anim/folk_acts idle), for tools/day_film.py. Camera from the Customer mark
local fs, serde, process, R = require("@lune/fs"), require("@lune/serde"), require("@lune/process"), require("@lune/roblox")
local V3, CF = R.Vector3.new, R.CFrame.new
local a = process.args
local map = serde.decode("json", fs.readFile("build/maps/" .. a[2] .. ".json"))
local root
for _, m in map.markers do if m.name == "Customer" then root = CF(table.unpack(m.cf)) end end
local base, inv = CF(root.Position), root:Inverse()
local n = {}
for x in string.gmatch(a[4], "[^,|]+") do table.insert(n, tonumber(x)) end
local k = 0
for shot in string.gmatch(a[3], "[^;]+") do
	k += 1
	local crowd = {}
	for one in string.gmatch(shot, "[^+]+") do
		local v = {}
		for x in string.gmatch(one, "[^,]+") do table.insert(v, x) end
		local who, keen, t = v[1], v[2], v[3]
		local attrs = {}
		local P = require("./folk_pose").new(who, { attrs = attrs, seed = 4 + #crowd * 3 })
		P:play("idle")
		P.s.lookAt = V3(0.6, 5.2, -7)
		for _ = 1, 90 do P:step(1 / 60) end
		attrs.Keen = if keen == "0" then nil else tonumber(keen)
		for _ = 1, math.floor(tonumber(t) * 60) do P:step(1 / 60) end
		local at = CF(tonumber(v[4]) or 0, 0, tonumber(v[5]) or 0) * R.CFrame.Angles(0, math.rad(tonumber(v[6]) or 0), 0)
		local ps = {}
		for name, c in P:solve() do ps[name] = { (at * c):GetComponents() } end
		table.insert(crowd, { who = who, pose = ps })
	end
	local cam = inv * R.CFrame.lookAt(base * V3(n[1], n[2], n[3]), base * V3(n[4], n[5], n[6]))
	fs.writeFile(`{a[1]}/f{k}.json`, serde.encode("json", { t = 1, parts = {}, lights = {}, crowd = crowd, cam = { cam:GetComponents() }, fov = n[7], dim = 0, bars = 0 }))
end
