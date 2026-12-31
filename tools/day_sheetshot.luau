--!nocheck
-- lune run tools/day_sheetshot <out dir> <who> <stars> "<t,t,t…>" "<camera|target|fov>" : the inspector writes, stamps and shows (client/Anim/day_stamp, day_sheet) on a real body, for tools/day_film.py. Camera from the Customer mark. Prints how far each hand is from its work
local fs, serde, process, R = require("@lune/fs"), require("@lune/serde"), require("@lune/process"), require("@lune/roblox")
local V3, CF, A = R.Vector3.new, R.CFrame.new, R.CFrame.Angles
local a = process.args
local Pose = require("./folk_pose")
local Plan = Pose.load("src/client/Anim/day_sheet.luau")
local stars = tonumber(a[3])
local cam = {}
for x in string.gmatch(a[5], "[^,|]+") do table.insert(cam, tonumber(x)) end
local model = serde.decode("json", fs.readFile("build/geo/day_sheet.json"))
local P = Pose.new(a[2], { attrs = {}, seed = 4, mood = "cold" })
P:play("idle")
P.s.lookAt = V3(0, 5, -7)
for _ = 1, 60 do P:step(1 / 60) end
P:play("stamp")
local now, k = 0, 0
for ts in string.gmatch(a[4], "[^,]+") do
	k += 1
	local t = tonumber(ts)
	while now < t do P:step(1 / 60) now += 1 / 60 end
	local w = P:solve()
	local board, tool, what = Plan.place(w.HandL, w.HandR, CF(), t)
	local parts = {}
	for _, p in model.pieces do
		if p.bone ~= "Root" and p.bone ~= what then continue end
		local n = string.match(p.id, "^star_(%d)")
		if n and tonumber(n) >= stars or (n or p.id == "mark") and t < Plan.DOWN then continue end
		if p.id == "last" and t < 1.5 then continue end
		local c = (if p.bone == "Root" then board else tool) * CF(p.pos[1], p.pos[2], p.pos[3])
		table.insert(parts, { s = "Part", z = p.size, c = { c:GetComponents() }, k = string.sub(if n or p.id == "mark" then Plan.INK[stars] else p.color, 2), m = p.mat, t = 0, r = p.refl or 0, sh = true, e = "day_sheet__" .. p.id })
	end
	local ps = {}
	for name, c in w do ps[name] = { c:GetComponents() } end
	local h = board:PointToObjectSpace(w.HandR.Position)
	print(string.format("t %.2f  right hand over the board %.2f %.2f %.2f  %s", t, h.X, h.Y, h.Z, tostring(what)))
	fs.writeFile(`{a[1]}/f{k}.json`, serde.encode("json", { t = 1, parts = parts, lights = {}, crowd = { { who = a[2], pose = ps } }, cam = { R.CFrame.lookAt(V3(cam[1], cam[2], cam[3]), V3(cam[4], cam[5], cam[6])):GetComponents() }, fov = cam[7], dim = 0, bars = 0 }))
end
