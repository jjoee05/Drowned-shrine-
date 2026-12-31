--!nocheck
-- tools/night_film.sh night_bridge_film <seed> <spec>...    specs: a<seconds of the night> (my own eyes) | w<n> (n things in the wheel) | r<round> (third second of it) | m<left> (Margaret, seconds left) | e<seconds of the end, the film camera>
local process, R = require("@lune/process"), require("@lune/roblox")
local Mock, F, WANDS = require("./tests/missions_mock"), require("./night_film"), require("./tests/night_wands")
local V3, CF = R.Vector3.new, R.CFrame.new
local a = process.args
local want = {}
local breaks = string.sub(a[2] or "", 1, 1) == "b"
local s0done = false
for i = 2, #a do want[i - 1] = { spec = a[i], k = i - 1 } end
local W = Mock.world({ groups = { "BridgeSpan" }, map = "Area_bridge", players = 1, seed = tonumber(a[1]) or 3, wand = WANDS.oak, flags = {} })
W.flags = {}
local film = F.start(W, "Area_bridge", "Area_bridge")
film.follow("BridgeSpan")
local p = W.players[1]
local cl = W.client(p)
local Rig, Anim = cl.load("src/shared/Rig.luau"), cl.load("src/client/Anim/troll.luau")
local d = function() return W.mod and W.mod.live and W.mod.live.data or {} end
local lastAnim, animT = nil, 0
local rig = Rig.new("troll", {}, nil, nil)
-- the troll as client/ActorRenderer would have him, so that what sticks to him sticks to him
W.task.spawn(function()
	while true do
		W.task.wait(1 / 30)
		local t = d().troll
		if t then
			if not cl.rigs[t] then cl.rigs[t] = { rig = rig, cf = t.CFrame, getRoot = function() return t.CFrame end } end
			local name = t:GetAttribute("Anim")
			if name ~= lastAnim then lastAnim, animT = name, 0 end
			animT += 1 / 30
			local at = cl.rigs[t].getRoot()
			pcall(Anim, rig, { anim = name, animT = animT, speed = 0, seed = 1, tells = {}, lookAt = t:GetAttribute("LookAt"), aim = t:GetAttribute("Aim"), root = at, attr = function(k) return t:GetAttribute(k) end }, W.t, 1 / 30)
			rig:apply(at)
			if cl.mission.live and cl.mission.live.leapPose then cl.mission.live.leapPose(rig, 1000 + W.t) end
		end
	end
end)
table.insert(film.extra, function(put, lights, eye)
	for _, q in rig.items do put(q.part, "troll") end
	if not d().friend then table.insert(lights, { p = { eye.X, eye.Y - 0.6, eye.Z }, d = { 0, -1, 0 }, k = "ffb066", b = 1.7, r = 26, kind = "PointLight", a = 0, sh = false, n = "Lantern" }) end
end)
local pressing = false
local sN, sT, wasAn = nil, 0, nil
setmetatable(cl.rigs, { __index = function(t, k)
	if k ~= nil and k.CFrame then -- there is only him
		local e = { rig = rig, cf = k.CFrame, getRoot = function() return k.CFrame end }
		rawset(t, k, e)
		return e
	end
	return nil
end })
W.bot(p, function()
	while not d().whirls do W.task.wait(0.1) end
	W.goTo(p, W.markers.BridgeA.Position + V3(1, 0, 8), 12, 2, 30)
	local T0
	local function eyes() return W.root(p).Position + V3(0, 1.6, 0) end
	local function due(kind, num) for _, w in want do local k, v = string.match(w.spec, "^(%a)([%d%.]*)$") if not w.done and k == kind and (tonumber(v) or 0) <= num then w.done = true return w end end end
	local start, phaseT, lastRound = W.t, W.t, 0
	while W.mod.live do
		W.task.wait(1 / 30)
		local x = d()
		if W.cam then W.cam.CFrame = if cl.film and T0 then (cl.film(W.t - T0, 0)) else R.CFrame.new(eyes()) end
		if not x.troll then continue end
		local at = x.troll.Position + V3(0, 13, 0)
		if x.things then for _, t in x.things do if t.kind == "margaret" and t.state == "air" then at = t.from:Lerp(t.to, math.clamp((1000 + W.t - t.t0) / t.time, 0, 1)) at = at:Lerp(x.troll.Position + V3(0, 14, 0), 0.65) end end end
		cl.lookAt(at)
		local cf = R.CFrame.lookAt(eyes(), at)
		if x.round ~= lastRound then lastRound, phaseT = x.round, W.t end
		if #want == 1 and string.sub(want[1].spec, 1, 5) == "strip" then -- strip: one throw of round two in six frames, from beside him · stripleap: him coming over
			local leap = want[1].spec == "stripleap"
			local an = x.troll:GetAttribute("Anim")
			if not sN and (if leap then x.onBridge else x.round == 1 and an == "throw" and an ~= wasAn and W.t - phaseT > 2) then sN, sT = 0, W.t end
			wasAn = an
			local at_ = if leap then { 0.3, 0.55, 0.8, 1.05, 1.4, 1.75 } else { 0.15, 0.45, 0.72, 0.93, 1.02, 1.2 }
			if sN and sN < 6 and W.t - sT >= at_[sN + 1] then
				sN += 1
				local r0 = cl.rigs[x.troll].getRoot()
				local eye = if leap then W.markers.BridgeA.Position + V3(40, 6, -34) else (r0 * CF(27, 15, -17)).Position
				film.still(sN, "strip", R.CFrame.lookAt(eye, (r0 * CF(if leap then 0 else 0, 13, if leap then 0 else -3)).Position), if leap then 46 else 58)
			end
		end
		local best, bt = nil, 9
		for _, t in x.things do if t.state == "air" then local l = t.t0 + t.time - 1000 - W.t if l < bt then best, bt = t, l end end end
		local w = x.whirls[p]
		if best and bt < 0.35 and not w and not pressing and not breaks then pressing = true cl.controlsDown = true W.task.spawn(function() cl.press("Cast", if best.kind == "margaret" then 0.85 else 1.45) pressing = false end) end
		local s = due("a", W.t - start) or (w and due("w", #w.list + (if W.t % 1 > 0 then 0 else 0))) or (W.t - phaseT > 3 and due("r", x.round)) or nil
		if best and best.kind == "margaret" and not s then for _, q in want do local v = string.match(q.spec, "^m([%d%.]+)$") if v and not q.done and bt <= tonumber(v) then q.done = true s = q end end end
		if s then film.still(s.k, s.spec, cf, 90) end
		if breaks and W.t - start > 1.5 and not s0done then -- b<kind><seconds after it lands>, as bbarrel0.5: one of each, thrown to the ground before me by hand
			s0done = true
			W.task.spawn(function()
				for n, w in want do
					local kind, after = string.match(w.spec, "^b(%a+)([%d%.]*)$")
					local e = eyes()
					local f = ((x.troll.Position - e) * V3(1, 0, 1)).Unit
					local to = e + (if kind == "wheel" then f * 3 else f * -9) + V3(0, 1.2, 0)
					local from = x.troll.Position + V3(0, 14, 0)
					W.mod.live:cue("tr_throw", { id = 9000 + n, kind = kind, m = 1, from = from, to = to, t0 = 1000 + W.t, time = 1, up = 6, by = 0 })
					W.task.wait(1)
					W.mod.live:cue("tr_land", { id = 9000 + n, hit = {}, at = to, kind = kind })
					W.task.wait(tonumber(after) or 0.5)
					local g = to - V3(0, 2.8, 0)
					local eye2, see = g + f * 10 + V3(-3, 5.5, 0), g + V3(0, 1.2, 0)
					if kind == "wheel" then -- wherever it has rolled to
						for _, m in W.map.Parent:GetDescendants() do if m.Name == "cart_wheel_a" and m.ClassName == "Model" then local q = m:GetChildren()[1] if q and q.CFrame.Position.Y > -300 and (q.CFrame.Position - g).Magnitude < 90 then see = q.CFrame.Position end end end
						eye2 = see + f * 8 + V3(-4, 4, 0)
					end
					film.still(w.k, w.spec, R.CFrame.lookAt(eye2, see), 70)
					W.task.wait(1.5)
				end
			end)
		end
		if x.friend then
			T0 = T0 or W.t + 0.1
			local e = due("e", W.t - T0)
			if e then
				if cl.film then local cf2, fov = cl.film(W.t - T0, 0) film.still(e.k, e.spec, cf2, fov or 80) end
			end
		end
	end
end)
W.mission("bridge", 7)
film.write()
for i, x in W.warnings do print("WARN", string.sub(x, 1, 300)) if i > 3 then break end end
