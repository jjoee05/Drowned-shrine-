--!nocheck
-- lune run tools/night_scene   the Falling Oak at five moments, for tools/render.mjs: build/maps/Oak_start|cut|deep|fall|home.json (needs world/build Area_oak first). Owner: night.
local fs, serde, roblox = require("@lune/fs"), require("@lune/serde"), require("@lune/roblox")
local Oak = require("../src/shared/OakCut")
local Models = require("../src/shared/gen/Models")
local V, CF = roblox.Vector3.new, roblox.CFrame
local BARK = require("@lune/process").args[1]
local function n(v) return math.round(v * 1000) / 1000 end
local function scene(name, st, o)
	local model = roblox.deserializeModel(fs.readFile("build/maps/Area_oak.rbxm"))[1]
	local mk = model:FindFirstChild("Markers")
	local foot = mk:FindFirstChild("Oak").CFrame
	local parts, lights = {}, {}
	local fall = o.fall and CF.new(foot.Position + V(-5, 5.5, 0)) * CF.Angles(0, 0, math.rad(o.fall)) * CF.new(foot.Position + V(-5, 5.5, 0)):Inverse()
	local function add(cf, size, color, mat, trans, mesh, shape, shadow, skin)
		local c = { cf:GetComponents() }
		for i, v in c do c[i] = n(v) end
		table.insert(parts, { s = shape or "Block", z = { n(size.X), n(size.Y), n(size.Z) }, c = c, k = color, m = mat, t = trans or 0, r = 0, e = mesh, q = skin, sh = shadow ~= false })
	end
	local TOP = { trunk = 1, trunk_high = 1, limbs = 1, hollow = 1, hollow_lip = 1, leaves1 = 1, leaves2 = 1, leaves3 = 1, leaves4 = 1, top_end = 1, burst = 1, burst_wood = 1, burst_splinters = 1 }
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d.Parent.Name ~= "Markers" then
			local mesh, cf, tr = d:GetAttribute("Mesh"), d.CFrame, d.Transparency
			local p = mesh and string.match(mesh, "^night_oak__(.+)")
			if p then
				local s, k, h = string.match(p, "^c_(%d+)_(%d+)_(%d+)$")
				local bs, bh = string.match(p, "^b_(%d+)_(%d+)$")
				if s then local id = Oak.id(tonumber(s), tonumber(k), tonumber(h)) tr = if st.gone[id] or not (st.n > 0 and (Oak.exposed(st, id) and (tonumber(k) > 1 or true))) then 1 else 0 end
				if bs then tr = if st.gone[Oak.id(tonumber(bs), 1, tonumber(bh))] then 1 else 0 end
				if p == "stump_end" or p == "heart" or p == "top_end" then tr = if st.n > 0 then 0 else 1 end
				if o.fall then
					if p == "burst" or p == "burst_wood" or p == "burst_splinters" or p == "splinters" then tr = 0 end
					if p == "trunk" or p == "heart" then tr = 1 end
					if s and tonumber(h) > 1 or bs and tonumber(bh) > 1 then tr = 1 end
					if string.sub(p, 1, 5) == "burst" then local ax = CF.new(foot.Position) cf = ax * CF.Angles(0, math.rad(-62), 0) * ax:Inverse() * cf end
					if TOP[p] then cf = fall * cf end
				end
			end
			if tr < 1 then
				local shape = d.ClassName == "Part" and d.Shape.Name or d.ClassName
				if d:FindFirstChildOfClass("SpecialMesh") then shape = "Ball" elseif d:FindFirstChildOfClass("CylinderMesh") then shape = "Upright" end
				local mat = d.Material.Name
				if BARK and p and (string.sub(p, 1, 2) == "b_" or p == "stump" or p == "roots" or p == "trunk" or p == "trunk_high") then mat = BARK end
				add(cf, d.Size, d.Color:ToHex(), mat, tr, mesh, shape, d.CastShadow, d:GetAttribute("Skin"))
			end
			for _, l in d:GetChildren() do if l:IsA("Light") then
				local q = d.CFrame.Position
				table.insert(lights, { p = { q.X, q.Y, q.Z }, d = { 0, -1, 0 }, k = l.Color:ToHex(), b = l.Brightness, r = l.Range, kind = l.ClassName, a = 0, sh = l.Shadows })
			end end
		end
	end
	local function prop(m, cf) for _, pc in Models[m].pieces do add(cf * CF.new(pc.pos[1], pc.pos[2], pc.pos[3]), V(pc.size[1], pc.size[2], pc.size[3]), string.gsub(pc.color, "#", ""), pc.mat, 0, m .. "__" .. pc.id, nil, nil, pc.skin) end end
	for _, b in o.billets or {} do prop(b[1], b[2]) end
	if o.lamp then table.insert(lights, { p = { o.lamp.X, o.lamp.Y, o.lamp.Z }, d = { 0, -1, 0 }, k = "ffc48a", b = 1.9, r = 30, kind = "PointLight", a = 0, sh = false }) end
	if o.fall then
		local at = V(2466, 1, 4000)
		local q = at + V(-14, 52, -10)
		local d = (at - q).Unit
		table.insert(lights, 1, { p = { q.X, q.Y, q.Z }, d = { d.X, d.Y, d.Z }, k = "b4c8ff", b = 3.2, r = 60, kind = "SpotLight", a = 62, sh = true })
	end
	if o.seam then
		local x, y, z, fx, fz = Oak.centre(o.seam)
		local q = foot * V(fx * 1.03, y, fz * 1.03)
local out = V(fx, 0, fz).Unit
		local side = V(-out.Z, 0, out.X)
		for l = 1, 3 do
			local p0 = q - out * 0.25 + side * ((l - 2) * 0.55) - V(0, 0.6, 0)
			for j = 1, 4 do
				local p1 = p0 + V(0, 0.32, 0) + side * (((l * 7 + j * 5) % 7 / 7 - 0.45) * 0.3)
				add(CF.new((p0 + p1) / 2, p1), V(0.07, 0.05, 0.36), "b8661c", "Neon", 0, nil, "Block", false)
				p0 = p1
			end
		end
		table.insert(lights, { p = { q.X - 0.5, q.Y, q.Z }, d = { 0, -1, 0 }, k = "ffa040", b = 2.2, r = 9, kind = "PointLight", a = 0, sh = false })
	end
	fs.writeFile("build/maps/" .. name .. ".json", serde.encode("json", { name = name, parts = parts, lights = lights, markers = {} }))
end
local foot = V(2500, 5, 4000)
local start = Oak.new()
scene("Oak_start", start, {})
local function cut(list) local st = Oak.new() for _, q in list do st.gone[Oak.id(q[1], q[2], q[3])] = true st.n += 1 end return st end
local some = cut({ { 8, 1, 1 }, { 8, 1, 2 }, { 8, 1, 3 }, { 9, 1, 2 }, { 9, 1, 3 }, { 8, 2, 2 }, { 7, 1, 2 } })
scene("Oak_cut", some, { lamp = V(2487, 9, 4004), seam = Oak.id(9, 1, 1) })
local deepl = {}
for s = 5, 12 do for h = 1, 3 do for k = 1, 3 do if k == 1 or h == 2 or (k == 2 and s % 3 > 0) then table.insert(deepl, { s, k, h }) end end end end
local deep = cut(deepl)
scene("Oak_deep", deep, { lamp = V(2485, 9, 4003), seam = Oak.id(7, 3, 1) })
local kit = roblox.deserializeModel(fs.readFile("build/maps/Area_oak.rbxm"))[1]:FindFirstChild("Markers")
local bed = kit:FindFirstChild("Bed").CFrame
local down = {}
for i = 1, 4 do table.insert(down, { "night_billet", CF.new(2500 - 18 - i * 7, 0.6, 4000 + (if i % 2 == 0 then 9 else -9)) * CF.Angles(0, i, 0) }) end
table.insert(down, { "night_billet_heart", CF.new(2478, 1.4, 4009) * CF.Angles(0, 0.4, 0) })
scene("Oak_fall", deep, { fall = 98.5, billets = down, lamp = V(2478, 6, 4018) })
local load = {}
for i, q in { { 0, 0, -0.7 }, { 0, 0, 0 }, { 0, 0, 0.7 }, { 0, 0.62, -0.35 } } do table.insert(load, { "night_billet", bed * CF.new(q[1], q[2], q[3]) * CF.Angles(i * 0.4, (i % 2 - 0.5) * 0.12, 0) }) end
table.insert(load, { "night_billet_heart", bed * CF.new(0.1, 0.66, 0.4) * CF.Angles(0.2, 0.05, 0) })
scene("Oak_home", deep, { fall = 98.5, billets = load })
print("scenes written")
