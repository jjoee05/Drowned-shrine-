--!nocheck
-- lune run tools/day_hookshot <out dir> <map> <"n,t;n,t…"> : the last thing you see (Shared/DayHook), as client/Story films.Alone shows it, for tools/day_film.py. Only for hooks where he stands. Map: Street
local fs, serde, process, R, luau = require("@lune/fs"), require("@lune/serde"), require("@lune/process"), require("@lune/roblox"), require("@lune/luau")
local V3, CF, A = R.Vector3.new, R.CFrame.new, R.CFrame.Angles
local a = process.args
local Hook = luau.load(fs.readFile("src/shared/DayHook.luau"), { environment = { Vector3 = R.Vector3 } })()
local Pose, Models = require("./folk_pose"), require("../src/shared/gen/Models")
local Seven, Sheet = Pose.load("src/client/Anim/day_seven.luau"), Pose.load("src/client/Anim/day_sheet.luau")
local geo = {}
for _, n in { "day_seven", "day_sheet" } do geo[n] = serde.decode("json", fs.readFile("build/geo/" .. n .. ".json")) end
local map = serde.decode("json", fs.readFile("build/maps/" .. a[2] .. ".json"))
local root = CF()
for _, m in map.markers do if m.name == "Customer" then root = CF(table.unpack(m.cf)) end end
local inv = root:Inverse()
local function ease(k) k = math.clamp(k, 0, 1) return k * k * k * (k * (k * 6 - 15) + 10) end
local k = 0
for shot in string.gmatch(a[3], "[^;]+") do
	k += 1
	local n, t = string.match(shot, "(%d+),([%d%.]+)")
	n, t = tonumber(n), tonumber(t)
	local q = Hook[n]
	local at = CF(q.at) * A(0, math.rad(q.yaw), 0)
	local P = Pose.new(q.who, { attrs = { Admire = q.admire, Seven = q.seven, Holding = q.wand and "wand" or nil }, seed = 4, mood = if q.who == "hollow" then "cold" else "sad" })
	P:play("idle")
	P.s.lookAt = V3(0, 4.4, -5)
	for _ = 1, 60 do P:step(1 / 60) end
	if q.act == "stop" then P:play("idle") else P:play(q.act) end
	local x = t + (q.skip or 0)
	for _ = 1, math.floor(x * 60) do P:step(1 / 60) end
	local W = P:solve()
	local parts = {}
	local function put(e, z, c, p) table.insert(parts, { s = "Part", z = z, c = { (inv * at * c):GetComponents() }, k = string.sub(p.color, 2), m = p.mat or "Wood", t = p.trans or 0, r = p.refl or 0, sh = true, e = e .. "__" .. p.id }) end
	if q.wand then
		local name = require("../src/shared/Items").wandModel({ wood = if q.wand == "first" then "twig" else "oak" })
		if not Models[name] then name = if q.wand == "first" then "wand_a" else "wand_c_fine" end
		for _, pc in Models[name].pieces do put(name, { pc.size[1] * 0.66, pc.size[2] * 0.66, pc.size[3] * 0.66 }, W.GripR * CF(V3(pc.pos[1], pc.pos[2], pc.pos[3]) * 0.66), pc) end
	elseif q.act == "seven" then
		local b = Seven.place(W.HandL, W.HandR, CF(), x, Seven.SLOT.none)
		for _, p in geo.day_seven.pieces do
			local id, f = string.match(p.bone, "^C_(%a+)"), b
			if id then if not table.find({ "oak", "wood", "bridge", "glade", "church" }, id) then continue end f = b * CF(Seven.SLOT[id])
			elseif p.bone == "Lid" then f = b * CF(0, 0.075, -0.41) * A(-Seven.lid(x), 0, 0) * CF(0, -0.075, 0.41) end
			put("day_seven", p.size, f * CF(p.pos[1], p.pos[2], p.pos[3]), p)
		end
	elseif q.act == "stamp" then
		local b, tool, what = Sheet.place(W.HandL, W.HandR, CF(), x)
		for _, p in geo.day_sheet.pieces do
			if p.bone ~= "Root" and p.bone ~= what or (string.find(p.id, "star") or p.id == "mark") and x < Sheet.DOWN then continue end
			put("day_sheet", p.size, (if p.bone == "Root" then b else tool) * CF(p.pos[1], p.pos[2], p.pos[3]), p)
		end
	end
	local ps = {}
	for name, c in W do ps[name] = { (inv * at * c):GetComponents() } end
	local u = ease(t / q.long * 0.92 + 0.04)
	local cam = inv * R.CFrame.lookAt((at * CF(q.from:Lerp(q.to, u))).Position, (at * CF(q.aimA:Lerp(q.aimB, u))).Position)
	local l = (inv * at * CF(q.from.X * 0.9, 6.4, -3.4)).Position
	fs.writeFile(`{a[1]}/f{k}.json`, serde.encode("json", { t = 1, parts = parts, lights = { { a = 0, b = 2.8, d = { 0, 0, -1 }, k = "ffbe7a", kind = "PointLight", n = "Light", p = { l.X, l.Y, l.Z }, r = 17, sh = true } }, crowd = { { who = q.who, pose = ps } }, cam = { cam:GetComponents() }, fov = q.fovA + (q.fovB - q.fovA) * u, dim = 0, bars = 1 }))
end
