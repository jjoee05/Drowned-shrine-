--!nocheck
-- lune run tools/wonder_pose <map json> <out json> kind:r:t[:wrong] ...    puts the pieces of a wonder, as the client draws them, into copies of a built map for tools/render.mjs. Owner: day
-- each goes to <out>_<n>.json; the customer stands at the map's marker "Customer"
local R, fs, serde, process = require("@lune/roblox"), require("@lune/fs"), require("@lune/serde"), require("@lune/process")
local luau = require("@lune/luau")
local Show = luau.load(fs.readFile("src/shared/DayWonder.luau"), { debugName = "DayWonder", environment = { CFrame = R.CFrame, Vector3 = R.Vector3 } })()
local Models, Items = require("../src/shared/gen/Models"), require("../src/shared/Items")
local COLOR = { feather = "feather", unicorn = "unicorn_given", pale = "dragon_pale", cinder = "dragon_cinder", tempest = "dragon_tempest", phoenix = "phoenix", serpent = "serpent", whisker = "whisker", none = "none" }
local text = fs.readFile(process.args[1])
for n = 3, #process.args do
	local a = string.split(process.args[n], ":")
	local d = serde.decode("json", text)
	local root
	for _, m in d.markers do if m.name == "Customer" then local c = m.cf root = R.CFrame.new(c[1], c[2], c[3], c[4], c[5], c[6], c[7], c[8], c[9], c[10], c[11], c[12]) end end
	local s, t = Show.new({ kind = a[1], r = tonumber(a[2]), seed = 5, wrong = a[4] == "wrong" }), tonumber(a[3])
	local o = s:at(t, {})
	s.now = o
	local function add(cf, z, p, mesh, mat)
		local c = {}
		for _, v in { cf:GetComponents() } do table.insert(c, math.round(v * 1000) / 1000) end
		table.insert(d.parts, { s = if p.rod then "Cylinder" elseif p.ball then "Ball" else "Part", z = { z.X, z.Y, z.Z }, c = c, k = string.sub(p.color, 2), m = mat, t = p.trans or 0, r = 0, sh = false, e = mesh })
	end
	for i, p in s.pieces do
		local q = o[i]
		if q.k < 0.01 then continue end
		if p.model then
			for _, pc in Models[p.model].pieces do
				if pc.id == p.id then add(root * q.cf, R.Vector3.new(pc.size[1], pc.size[2] * (q.long or 1), pc.size[3]) * p.size * q.k, p, p.model .. "__" .. pc.id, if p.neon then "Neon" else pc.mat or "SmoothPlastic") end
			end
		elseif p.rod then add(root * q.cf * R.CFrame.Angles(0, math.pi / 2, 0), R.Vector3.new(q.long, p.size * q.k, p.size * q.k), p, nil, "Neon")
		else add(root * q.cf, R.Vector3.new(1, 1, 1) * p.size * q.k, p, nil, if p.neon then "Neon" elseif p.glass then "Glass" else "SmoothPlastic") end
	end
	local at, b, range = s:light(t)
	local w = root * at
	local col = (Items.materials[COLOR[a[1]]] or {}).color or "#ffd9a0"
	table.insert(d.lights, { a = 0, b = b, d = { 0, 0, -1 }, k = string.sub(col, 2), kind = "PointLight", n = "Light", p = { w.X, w.Y, w.Z }, r = math.min(60, range), sh = false })
	fs.writeFile(`{process.args[2]}_{n - 2}.json`, serde.encode("json", d))
end
