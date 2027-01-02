--!nocheck
-- Films the first night as the REAL client code draws it (tools/tests/missions_mock), and writes stills for tools/render.mjs: build/maps/Area_ride<k>.json + the camera on stdout.
-- lune run tools/night_ride_film <seed> <spec> <spec> ...     spec = s<studs> | cut | fall<seconds after the crack> | up<seconds after take-off> | stump_ram | stump_face | stump_leap | barn | gap | fly<seconds> | pond<seconds>
local fs, serde, process, R, luau = require("@lune/fs"), require("@lune/serde"), require("@lune/process"), require("@lune/roblox"), require("@lune/luau")
local Mock = require("./tests/missions_mock")
local Models = require("../src/shared/gen/Models")
local V3, CF = R.Vector3.new, R.CFrame.new
local a = process.args
local Ride = luau.load(fs.readFile("src/shared/night_ride.luau"), { environment = setmetatable({ Vector3 = R.Vector3, CFrame = R.CFrame }, { __index = _G }), injectGlobals = true })()
local want = {}
for i = 2, #a do table.insert(want, { spec = a[i], k = i - 1 }) end
local WAND = { id = "b", name = "Oak wand", wood = "oak", core = "feather", rune = "spark", grade = 60, temper = 0.1, aff = { care = 0.5, power = 1, precision = 0.3, luck = 0, nature = 0.25, mischief = 0 } }
local W = Mock.world({ map = "Area_oak", players = 1, seed = tonumber(a[1]) or 3, wand = WAND, flags = {} })
W.flags = {}
local new = W.instance
rawget(W.map.Parent, "_r").BulkMoveTo = function(_, parts, cfs) for i, q in parts do q.CFrame = cfs[i] end end -- the tests need not see things move; a film does
local g = new("Model")
g.Name = "Prop_night_oak"
for _, pc in Models.night_oak.pieces do
	local p = new("Part")
	p.Name, p.Size, p.CFrame, p.Transparency = pc.id, V3(pc.size[1], pc.size[2], pc.size[3]), W.markers.Oak * CF(pc.pos[1], pc.pos[2], pc.pos[3]), if string.sub(pc.id, 1, 2) == "c_" then 1 else 0
	p.Parent = g
end
g.Parent = W.map
local base = serde.decode("json", fs.readFile("build/maps/Area_oak.json"))
local p = W.players[1]
local cl = W.client(p)
local cam = cl.load("src/client/Camera.luau")
cam.yaw, cam.pitch = math.pi / 2, 0
function cam.turn(y, q) cam.yaw += y cam.pitch = math.clamp(cam.pitch + q, -1.3, 1.3) end
function cam.cutscene(fn) cam.film = fn return { stop = function() cam.film = nil end } end
local function comps(c) local t = { c:GetComponents() } for k, v in t do t[k] = math.round(v * 1000) / 1000 end return t end
local piece = {}
for name, m in Models do piece[name] = {} for _, pc in m.pieces do piece[name][pc.id] = pc end end
local function still(w, away)
	local parts, lights = {}, {}
	local eye = W.root(p).Position + V3(0, 1.6, 0)
	local cf, fov
	if rawget(cam, "film") then cf, fov = cam.film() else cf = CF(eye) * R.CFrame.Angles(0, cam.yaw, 0) * R.CFrame.Angles(cam.pitch, 0, 0) fov = 84 end
	if w.cf then cf = w.cf end
	if w.look then cf = R.CFrame.lookAt(w.look[1], w.look[2]) end
	local mine = string.sub(w.spec, 1, 2) == "my"
	eye = cf.Position
	if (eye - W.markers.Oak.Position).Magnitude < 420 then
		for _, q in base.parts do if not (q.e and string.sub(q.e, 1, 9) == "night_oak") then table.insert(parts, q) end end
		for _, q in base.lights do table.insert(lights, q) end
	end
	if mine then table.insert(lights, { p = { eye.X, eye.Y - 0.6, eye.Z }, d = { 0, -1, 0 }, k = "ffb066", b = 1.7, r = 26, kind = "PointLight", a = 0, sh = false, n = "Lantern" }) end -- the lantern in his left hand
	local function lampsOf(inst, at)
		for _, l in inst:GetChildren() do
			if l.ClassName == "PointLight" or l.ClassName == "SpotLight" then
				local c = l.Color
				table.insert(lights, { p = { at.X, at.Y, at.Z }, d = { inst.CFrame.LookVector.X, inst.CFrame.LookVector.Y, inst.CFrame.LookVector.Z }, k = c:ToHex(), b = l.Brightness, r = l.Range, kind = l.ClassName, a = l.ClassName == "SpotLight" and l.Angle or 0, an = l.ClassName == "SpotLight" and l.Angle or nil, sh = l.Shadows == true, n = "Ride" })
			end
		end
	end
	local sprites = {}
	local function walk(x, model)
		for _, d in x:GetChildren() do
			if d.ClassName == "BillboardGui" and d.Enabled ~= false and d.Parent and (d.Name == "fx_glow" or d.Name == "night_moon") then
				local i, at = d:FindFirstChildOfClass("ImageLabel"), d.Parent.CFrame.Position
				if i and i.ImageTransparency < 0.98 and (at - eye).Magnitude < 260 then table.insert(sprites, { img = "assets/images/" .. d.Name .. ".png", r = { 0, 0, 1, 1 }, p = { at.X, at.Y, at.Z }, s = { d.Size.X.Scale, d.Size.Y.Scale }, k = i.ImageColor3:ToHex(), t = i.ImageTransparency, a = 0 }) end
			end
			local nm = d.Name
			local m = if string.sub(nm, 1, 5) == "Prop_" then string.sub(nm, 6) elseif Models[nm] and d.ClassName == "Model" then nm else model
			if d.ClassName == "Part" or d.ClassName == "MeshPart" then
				local at = d.CFrame.Position
				local pc = m and piece[m] and piece[m][nm]
				if (at - eye).Magnitude < 460 then
					if pc then
						if (d.LocalTransparencyModifier or 0) < 0.5 and (d.Transparency or 0) < 0.99 then
							table.insert(parts, { s = pc.shape, z = { d.Size.X, d.Size.Y, d.Size.Z }, c = comps(d.CFrame), k = string.sub(pc.color, 2), m = pc.mat, t = 0, r = 0, e = m .. "__" .. nm, q = pc.skin, sh = pc.shadow ~= false })
						end
					elseif (d.Transparency or 0) < 0.9 and d.Size.Magnitude > 20 then
						table.insert(parts, { s = "Block", z = { d.Size.X, d.Size.Y, d.Size.Z }, c = comps(d.CFrame), k = d.Color:ToHex(), m = d.Material.Name, t = d.Transparency, r = d.Reflectance or 0, sh = false })
					end
					lampsOf(d, at)
				end
			end
			walk(d, m)
		end
	end
	walk(W.map.Parent, nil)
	w.out = { name = "Area_ride", parts = parts, lights = lights, markers = {}, sprites = if #sprites > 0 then sprites else nil, stars = 0 } -- written at the end: a file may not be written inside the make-believe clock
	local l = cf.Position + cf.LookVector * 30
	print(string.format("%d %s fov %d|%.2f,%.2f,%.2f|%.2f,%.2f,%.2f", w.k, w.spec, fov or 70, eye.X, eye.Y, eye.Z, l.X, l.Y, l.Z))
	w.done = true
end
W.bot(p, function()
	local d = function() return W.mod.live and W.mod.live.data end
	local foot = W.markers.Oak.Position
	W.task.wait(3) -- arr: where one arrives, looking the way one is put down; near: where the button is named
	for _, w in want do if w.spec == "arr" then local e = W.root(p).Position + V3(0, 1.6, 0) w.look = { e, e + W.markers.Arrive1.LookVector } still(w) end end
	for _, w in want do if w.spec == "near" then W.goTo(p, foot + V3(-3, 0, 38), 14, 2, 30) W.task.wait(1) local e = W.root(p).Position + V3(0, 1.6, 0) w.look = { e, foot + V3(0, 5, 0) } still(w) end end
	W.goTo(p, foot + V3(-10, 0, 13), 14, 1, 30)
	local n = 0
	while not d().cracked do
		n += 1
		cl.lookAt(foot + V3(-3, 4.6 + 3.4 * (0.5 + 0.5 * math.sin(n * 1.7)), 5.5 * math.sin(n * 0.61)))
		cl.press("Cast", 0.7)
		if n == 14 then for _, w in want do if w.spec == "cut" then w.look = { foot + V3(-13, 5, 17), foot + V3(0, 7, 0) } still(w) end end end
		for _, w in want do local c = string.match(w.spec, "^my(%d+)$") if c and tonumber(c) == n then local e = W.root(p).Position + V3(0, 1.6, 0) w.look = { e, foot + V3(0, 6.5, 0) } still(w) end end -- my<presses>: what I see as I cut
	end
	local crack = W.t
	for _, x in W.warnings do print('WARN', string.sub(x, 1, 400)) end
	local hop, off, flyT = false, nil, nil
	table.insert(W.listeners, function(_, name, kind) if name == "MissionCue" and kind == "ride_fly" then flyT = W.t end end)
	cl.mission.live.pilot = function(st, lay)
		local s, h = Ride.pilot(st, lay, 0.8)
		hop = h
		return s
	end
	-- land: six frames over the far side of a ravine, with everything the head does (what is added to the camera after it is placed)
	local last, landN, landT = nil, nil, 0
	if #want == 1 and want[1].spec == "land" then
		cl.frames.Reset = function()
			local v = W.map.Parent.CurrentCamera
			last = v.CFrame
			v.CFrame = CF(W.root(p).Position + V3(0, 1.6, 0)) * R.CFrame.Angles(0, cam.yaw, 0) * R.CFrame.Angles(cam.pitch, 0, 0)
		end
	end
	while true do
		W.task.wait(1 / 30)
		if want[1].spec == "land" and d() and d().log then
			local s = d().log.s
			if not landN then for _, pc in d().lay.pieces do if pc.kind == "gap" and s > pc.s + 88 and s < pc.s + 104 then landN, landT = 0, W.t end end end
			if landN and landN < 6 and W.t >= landT + landN * 0.12 then
				landN += 1
				local w = { k = landN, spec = "land", cf = last }
				still(w)
				table.insert(want, w)
			end
			if hop then cl.press("Jump", false) end
			continue
		end
		local view = W.map.Parent.CurrentCamera
		if view and rawget(cam, "film") then view.CFrame = (cam.film()) end
		if hop then cl.press("Jump", false) end
		local q = d()
		if not q then return end
		if q.log and q.log.s > 60 and not W.shot then W.shot = true cl.controls.pressed:Fire("Cast") end
		if q.log and q.log.s > 30 and not off then off = W.t end
		for _, w in want do
			if not w.done then
				local kind, num = string.match(w.spec, "^(%a[%a_]*)([%d%.]*)$")
				num = tonumber(num) or 0
				local s = q.log and q.log.s
				if kind == "myfall" and W.t - crack > num then local e = W.root(p).Position + V3(0, 1.6, 0) w.look = { e, foot + V3(-8, 15, -4) } still(w) end
				if kind == "fall" and W.t - crack > num then w.look = { foot + V3(-6, 7, 40), foot + V3(-22, 14, 0) } still(w)
				elseif kind == "up" and off and W.t - off > num then still(w)
				elseif kind == "s" and s and s > num then still(w)
				elseif kind == "fly" and flyT and W.t - flyT > num then still(w)
				elseif kind == "pond" and flyT and W.t - flyT > 4.3 + num then still(w)
				elseif (kind == "barn" or kind == "gap") and s then
					for _, pc in q.lay.pieces do if pc.kind == kind and s > pc.s + num and s < pc.s + 119 then still(w) break end end
				elseif string.sub(kind, 1, 6) == "stump_" and s then
					for _, e in q.lay.stump do
						local m, _, _, k = Ride.stumpAt(e, s)
						if m == string.sub(kind, 7) and k > 0.45 and k < 0.62 then still(w) break end
					end
				end
			end
		end
	end
end)
W.mission("oak", 6)
for _, w in want do if w.out then fs.writeFile("build/maps/Area_ride" .. w.k .. ".json", serde.encode("json", w.out)) end end
local seen = {}
for i, w in W.warnings do if not seen[w] then seen[w] = true print("WARN", string.sub(w, 1, 300)) end end
