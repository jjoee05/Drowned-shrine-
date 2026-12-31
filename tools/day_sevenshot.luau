--!nocheck
-- lune run tools/day_sevenshot <out dir> <who> <how many lie in it, the new one included> "<t,t,t…>" "<camera|target|fov>" : the inspector opens his case, lays a sliver in and shows it (client/Anim/day_seven) on a real body, for tools/day_film.py. Camera from the Customer mark. Prints how far each hand is from its work
local fs, serde, process, R = require("@lune/fs"), require("@lune/serde"), require("@lune/process"), require("@lune/roblox")
local V3, CF, A = R.Vector3.new, R.CFrame.new, R.CFrame.Angles
local a = process.args
local Pose = require("./folk_pose")
local Plan = Pose.load("src/client/Anim/day_seven.luau")
local have = tonumber(a[3])
local ORDER = { "oak", "wood", "bridge", "glade", "church", "cliffs", "dragon" }
local new = if a[6] == "still" then "none" else ORDER[have] -- still: an evening with nothing new
local cam = {}
for x in string.gmatch(a[5], "[^,|]+") do table.insert(cam, tonumber(x)) end
local model = serde.decode("json", fs.readFile("build/geo/day_seven.json"))
local P = Pose.new(a[2], { attrs = { Seven = new }, seed = 4, mood = "cold" })
P:play("idle")
P.s.lookAt = V3(0, 5, -7)
for _ = 1, 60 do P:step(1 / 60) end
P:play("seven")
local now, k = 0, 0
for ts in string.gmatch(a[4], "[^,]+") do
	k += 1
	local t = tonumber(ts)
	while now < t do P:step(1 / 60) now += 1 / 60 end
	local w = P:solve()
	local board, sliver = Plan.place(w.HandL, w.HandR, CF(), t, Plan.SLOT[new])
	local parts = {}
	for _, p in model.pieces do
		local id, f = string.match(p.bone, "^C_(%a+)"), board
		if id then
			local n = table.find(ORDER, id)
			if n > have or n == have and not sliver then continue end
			f = board * (if n == have then sliver else CF(Plan.SLOT[id]))
		elseif p.bone == "Lid" then f = board * CF(0, 0.075, -0.41) * A(-Plan.lid(t), 0, 0) * CF(0, -0.075, 0.41) end
		local c = f * CF(p.pos[1], p.pos[2], p.pos[3])
		table.insert(parts, { s = "Part", z = p.size, c = { c:GetComponents() }, k = string.sub(p.color, 2), m = p.mat, t = 0, r = p.refl or 0, sh = true, e = "day_seven__" .. p.id })
	end
	local ps = {}
	for name, c in w do ps[name] = { c:GetComponents() } end
	local h = board:PointToObjectSpace(w.HandR.Position)
	print(string.format("t %.2f  right hand over the case %.2f %.2f %.2f", t, h.X, h.Y, h.Z))
	fs.writeFile(`{a[1]}/f{k}.json`, serde.encode("json", { t = 1, parts = parts, lights = { { a = 0, b = 0.7 * math.clamp(Plan.lid(t), 0, 1), d = { 0, 0, -1 }, k = "ffd9a8", kind = "PointLight", n = "Light", p = { (board * V3(0, 0.6, 0.1)):Dot(V3(1, 0, 0)), (board * V3(0, 0.6, 0.1)).Y, (board * V3(0, 0.6, 0.1)).Z }, r = 3.5, sh = false } }, crowd = { { who = a[2], pose = ps } }, cam = { R.CFrame.lookAt(V3(cam[1], cam[2], cam[3]), V3(cam[4], cam[5], cam[6])):GetComponents() }, fov = cam[7], dim = 0, bars = 0 }))
end
