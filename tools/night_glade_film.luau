--!nocheck
-- tools/night_film.sh night_glade_film <seed> <spec>...    specs: g<seconds on the ground> | s<studs along the sky> | whale | storm | curtain | comets (150 studs into it) | m<seconds of the end>
local process, R = require("@lune/process"), require("@lune/roblox")
local Mock, F, WANDS = require("./tests/missions_mock"), require("./night_film"), require("./tests/night_wands")
local V3, CF = R.Vector3.new, R.CFrame.new
local a = process.args
local want = {}
for i = 2, #a do want[i - 1] = { spec = a[i], k = i - 1 } end
local W = Mock.world({ map = "Area_glade", players = tonumber(process.env.N) or 1, seed = tonumber(a[1]) or 3, wand = WANDS.oak, flags = {} })
W.flags = {}
local film = F.start(W, "Area_glade", "Area_glade")
film.sheet, film.stars = "assets/images/night_clouds.png", 2600
local p = W.players[1]
local cl = W.client(p)
W.map.Parent:SetAttribute("NightPilot", true)
local cam = cl.camera
cam.yaw, cam.pitch = 0, 0
cam.turn = function(y, q) cam.yaw += y cam.pitch = math.clamp(cam.pitch + q, -1.4, 1.4) end
local d = function() return W.mod and W.mod.live and W.mod.live.data or {} end
local Rig, Anim = cl.load("src/shared/Rig.luau"), cl.load("src/client/Anim/unicorn.luau")
F.beast(Rig, "unicorn", {})
local ground = {}
table.insert(film.extra, function(put, lights, eye)
	if not d().rode then
		for _, u in d().unis or {} do
			local rig = F.beast(Rig, "unicorn", {})
			for n = 1, 20 do pcall(Anim, rig, { anim = u:GetAttribute("Anim"), animT = n * 0.05, speed = 5, seed = 1, tells = {}, lookAt = eye, root = u.CFrame, attr = function(k) return u:GetAttribute(k) end }, W.t + n * 0.05, 0.05) end
			rig:apply(u.CFrame)
			table.insert(film.now, { rig = rig })
		end
	end
	for _, x in W.mod.live and W.mod.live.data.how ~= false and W.map.Parent:GetDescendants() or {} do -- and at the end, when she comes to you
		if x.Name == "unicornLast" and x.CFrame then
			local rig = F.beast(Rig, "unicorn", {})
			for n = 1, 40 do pcall(Anim, rig, { anim = x:GetAttribute("Anim"), animT = n * 0.05, speed = 0, seed = 1, tells = {}, lookAt = eye, root = x.CFrame, attr = function(k) return x:GetAttribute(k) end }, W.t + n * 0.05, 0.05) end
			rig:apply(x.CFrame)
			table.insert(film.now, { rig = rig })
		end
	end
	if d().how then return end
	for _, q in cl.mission.live and cl.mission.live.riders or {} do -- up there she is the same body, in the pose the ride gives her
		local b = F.beast(Rig, "unicorn", {})
		b.pose = q.rig.pose
		b:solve(q.cf)
		table.insert(film.now, { rig = b })
	end
	table.insert(lights, { p = { eye.X, eye.Y - 0.6, eye.Z }, d = { 0, -1, 0 }, k = "ffb066", b = if d().rode then 0.2 else 1.7, r = 26, kind = "PointLight", a = 0, sh = false, n = "Lantern" })
end)
-- the other riders fly themselves
for i = 2, #W.players do
	local q = W.players[i]
	W.bot(q, function()
		while not d().unis do W.task.wait(0.1) end
		W.task.wait(1)
		W.input(q, "draw", {})
	end)
	local c2 = W.client(q)
	c2.camera.yaw, c2.camera.pitch, c2.camera.turn = 0, 0, function() end
end
local stripN, stripT, wasHold = nil, 0, false
W.bot(p, function()
	while not d().unis do W.task.wait(0.05) end
	local uni = d().unis[p]
	local t0, m0 = W.t, nil
	W.task.spawn(function() W.task.wait(1.2) cl.press("Cast", 2.2) end)
	local x0
	while W.mod.live do
		W.task.wait(1 / 30)
		local x = d()
		local eye = W.root(p).Position + V3(0, 1.6, 0)
		local cf
		if cl.film then cf = (cl.film(0, 0)) elseif not x.rode then
			cl.lookAt(uni.Position + V3(0, 5, 0))
			cf = R.CFrame.lookAt(eye, uni.Position + V3(0, 5, 0))
			cam.yaw = math.atan2(-cf.LookVector.X, -cf.LookVector.Z)
		else cf = CF(eye) * R.CFrame.fromEulerAnglesYXZ(cam.pitch, cam.yaw, 0) end
		for _, u in m0 and W.t - m0 > 22 and W.map.Parent:GetDescendants() or {} do if u.Name == "unicornLast" and u.CFrame then cf = R.CFrame.lookAt(eye, u.CFrame.Position + V3(0, 5, 0)) end end
		W.cam.CFrame = cf
		local s = cl.skyS and cl.skyS() or 0
		if cl.film and not m0 then m0 = W.t end
		-- strip<studs>: six frames of the first leap after that, from beside her, a sixth of a second apart
		local rg = W.map.Parent:GetAttribute("NightRoot")
		if rg and #want == 1 and string.sub(want[1].spec, 1, 5) == "strip" then
			local from = tonumber(string.sub(want[1].spec, 6)) or 700
			local at, hold = W.map.Parent:GetAttribute("NightS") or 0, W.map.Parent:GetAttribute("NightHold")
			if at > from and not stripN then stripN, stripT = 0, W.t + 0.05 W.map.Parent:SetAttribute("NightLet", true) W.task.delay(0.85, function() W.map.Parent:SetAttribute("NightLet", nil) end) end
			wasHold = hold
			if stripN and stripN < 6 and W.t >= stripT + stripN * 0.2 then
				stripN += 1
				local c = CF(rg.Position) * R.CFrame.Angles(0, select(2, rg:ToOrientation()), 0)
				film.still(stripN, "strip", R.CFrame.lookAt((c * CF(24, 7, -3)).Position, (c * CF(0, 5.5, -1.5)).Position), 52)
			end
			continue
		end
		for _, w in want do
			if w.done then continue end
			local k, v = string.match(w.spec, "^(%a+)([%d%.]*)$")
			v = tonumber(v) or 0
			local go = (k == "g" and W.t - t0 >= v) or (k == "m" and m0 and W.t - m0 >= v)
			if not go and x.lay and x.state and x.state[p] and not m0 then
				local at = workspaceS and workspaceS() or W.map.Parent:GetAttribute("NightS") or -900
				if k == "s" then go = at >= v end
				if k == "run" then go = at >= x.lay.first + (60 - x.lay.first) * v / 100 and at < 60 end -- so many hundredths of the run on the grass
				for _, q in x.lay.sets do if q.kind == k and at > q.s0 + (if v > 0 then v else 150) then go = true end end
				if x.lay.sets[1] and at > 4300 and k ~= "m" and k ~= "s" then w.done = true end
			end
			if go then w.done = true film.still(w.k, w.spec, cf, if cl.film then 80 else 92) end
		end
	end
end)
W.mission("glade", 7)
film.write()
for i, x in W.warnings do print("WARN", string.sub(x, 1, 400)) if i > 3 then break end end
