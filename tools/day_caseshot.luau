--!nocheck
-- lune run tools/day_caseshot <out dir> <Area_road2|Area_road3> "<t,camera|target|fov>;…" : the collector's case on the counter (Shared/DayCase) with three of our wands in it and a fourth coming, for tools/day_film.py. Places from the Customer marker, +Z = our side. Owner: day.
local fs, serde, process, R, luau = require("@lune/fs"), require("@lune/serde"), require("@lune/process"), require("@lune/roblox"), require("@lune/luau")
local Case = luau.load(fs.readFile("src/shared/DayCase.luau"), { environment = { CFrame = R.CFrame, Vector3 = R.Vector3 } })()
local Models = require("../src/shared/gen/Models")
local V3, CF, A = R.Vector3.new, R.CFrame.new, R.CFrame.Angles
local a = process.args
local map = serde.decode("json", fs.readFile("build/maps/" .. a[2] .. ".json"))
local root
for _, m in map.markers do if m.name == "Customer" then root = CF(table.unpack(m.cf)) end end
local base, inv = CF(root.Position), root:Inverse()
local spot = base * CF(0, 4.02, 3.86)
local model = serde.decode("json", fs.readFile("build/geo/day_case.json"))
local WANDS = { "wand_f_fine", "wand_e_fine", "wand_d_fine", "wand_c_fine" }
local names = {}
for n in Models do if string.sub(n, 1, 5) == "wand_" and string.find(n, "fine") then table.insert(names, n) end end
table.sort(names)
print(#names .. " fine wands, first " .. tostring(names[1]))
local k = 0
for shot in string.gmatch(a[3], "[^;]+") do
	k += 1
	local n = {}
	for x in string.gmatch(shot, "[^,|]+") do table.insert(n, tonumber(x)) end
	local q = Case.at(n[1])
	local at = spot * CF(0, q.up, -q.back)
	local parts, lights = {}, {}
	local function put(e, z, c, col, mat) table.insert(parts, { s = "Part", z = z, c = { (inv * c):GetComponents() }, k = string.sub(col, 2), m = mat, t = 0, r = 0, sh = true, e = e }) end
	for _, p in if q.see > 0.5 then model.pieces else {} do
		local o = if p.bone == "Lid" then V3(0, 0.245, -0.545) else V3(0, 0, 0)
		put("day_case__" .. p.id, p.size, at * CF(o) * (if p.bone == "Lid" then A(-2.1 * q.lid, 0, 0) else CF()) * CF(V3(p.pos[1], p.pos[2], p.pos[3]) - o), p.color, p.mat)
	end
	for i, z in if q.see > 0.5 then Case.SLOTS else {} do
		local name = names[(i * 7) % #names + 1]
		local up = if i == 1 then 1 - q.wand else 0
		local c = at * CF(-0.62, 0.185 + 1.1 * up, z - 0.5 * up) * A(0.5 * up, -math.pi / 2, 0)
		for _, pc in Models[name].pieces do put(name .. "__" .. pc.id, { pc.size[1] * 0.52, pc.size[2] * 0.52, pc.size[3] * 0.52 }, c * CF(V3(pc.pos[1], pc.pos[2], pc.pos[3]) * 0.52), pc.color, pc.mat or "Wood") end
	end
	local lp = (inv * at * CF(0, 0.9, 0.2)).Position
	table.insert(lights, { a = 0, b = 0.9 * q.glow, d = { 0, 0, -1 }, k = "ffc890", kind = "PointLight", n = "Light", p = { lp.X, lp.Y, lp.Z }, r = 5, sh = false })
	local crowd
	local P = require("./folk_pose").new("jory", { attrs = {}, seed = 4 })
	P:play("idle")
	P.s.lookAt = V3(0, 4, -3.6)
	for _ = 1, 90 do P:step(1 / 60) end
	local ps = {}
	for name, c in P:solve() do ps[name] = { c:GetComponents() } end
	local cam = inv * R.CFrame.lookAt(base * V3(n[2], n[3], n[4]), base * V3(n[5], n[6], n[7]))
	fs.writeFile(`{a[1]}/f{k}.json`, serde.encode("json", { t = 1, parts = parts, lights = lights, crowd = { { who = "jory", pose = ps } }, cam = { cam:GetComponents() }, fov = n[8], dim = 0, bars = 0 }))
end
