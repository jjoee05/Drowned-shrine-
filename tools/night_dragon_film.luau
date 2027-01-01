--!nocheck
-- tools/night_film.sh night_dragon_film <seed> <spec>...   s<n>.<ss> hiding: sweep n, seconds after the warning (as s1@1.2) | v1@2.5 the same from above | d<sec> its back, before you climb | t<sec of the flight> my own eyes | o<sec> from beside it | e<sec after it lands>
local process, R = require("@lune/process"), require("@lune/roblox")
local Mock, F, WANDS, Bot = require("./tests/missions_mock"), require("./night_film"), require("./tests/night_wands"), require("./tests/night_dragon_bot")
local V3, CF = R.Vector3.new, R.CFrame.new
local a = process.args
local KIND = process.env.KIND or "cinder"
local want = {}
for i = 2, #a do
	local kind, n, s = string.match(a[i], "^(%a)(%d+)@([%d%.]+)$")
	kind = kind or string.sub(a[i], 1, 1)
	want[i - 1] = { spec = a[i], k = i - 1, kind = kind, n = tonumber(n), s = tonumber(s) or tonumber(string.sub(a[i], 2)) or 0 }
end
local W = Mock.world({ map = "Area_mountain", players = 1, seed = tonumber(a[1]) or 3, wand = WANDS.serpent, flags = { dragonHunt = { stage = 1, met = {}, type = KIND } } })
local film = F.start(W, "Area_mountain", "Area_mountain")
film.roll, film.sheet = true, "assets/images/night_clouds.png"
local p = W.players[1]
local cl = W.client(p)
local Rig, Anim = cl.load("src/shared/Rig.luau"), cl.load("src/client/Anim/dragon.luau")
local rig = F.beast(Rig, "dragon", {})
film.beasts = { { rig = rig, body = if KIND ~= "cinder" then "dragon_" .. KIND else nil } }
local d = function() return W.mod and W.mod.live and W.mod.live.data or {} end
setmetatable(cl.rigs, { __index = function(t, k)
	if k ~= nil and k.CFrame then
		local e = { rig = rig, cf = k.CFrame, getRoot = function() return k.CFrame end }
		rawset(t, k, e)
		return e
	end
	return nil
end })
table.insert(film.extra, function(put, lights, eye)
	table.insert(lights, { p = { eye.X, eye.Y - 0.6, eye.Z }, d = { 0, -1, 0 }, k = "ffb066", b = 1.2, r = 22, kind = "PointLight", a = 0, sh = false, n = "Lantern" })
end)
local sweeps, sweepAt, sweepD, landed = 0, 0, nil, nil
table.insert(W.listeners, function(q, n, _, k, x)
	if n ~= "MissionCue" then return end
end)
table.insert(W.listeners, function(q, n, k, x)
	if n ~= "MissionCue" then return end
	if k == "dr_sweep" then sweeps += 1 sweepAt, sweepD = W.t, x elseif k == "dr_end" then landed = W.t end
end)
local spits, spitAt, chokeAt = 0, 0, nil
table.insert(W.listeners, function(q, n, k)
	if n ~= "MissionCue" then return end
	if k == "dr_spit" then spits += 1 spitAt = W.t elseif k == "dr_choke" then chokeAt = W.t end
end)
local lastAnim, animT = nil, 0
W.task.spawn(function()
	while true do
		W.task.wait(1 / 30)
		local x = d()
		local b = x.a
		if not b or not b.CFrame then continue end
		local name = b:GetAttribute("Anim")
		if name ~= lastAnim then lastAnim, animT = name, 0 end
		animT += 1 / 30
		local e = cl.rigs[b]
		local at = e.getRoot()
		pcall(Anim, rig, { anim = name, animT = animT, speed = 0, seed = 1, tells = {}, lookAt = b:GetAttribute("LookAt"), aim = b:GetAttribute("Aim"), mood = b:GetAttribute("Mood"), root = at, attr = function(k) return b:GetAttribute(k) end }, W.t, 1 / 30)
		rig:apply(at)
		local L = cl.mission.live
		if L and L.ridePose then
			if not L.pose0 then L.pose0, L.ridePose = L.ridePose, function() end end -- the film's own rig: once a frame is enough
			L.pose0(rig)
		end
		local eyes = W.root(p).Position + V3(0, 1.6, 0)
		if cl.film then W.cam.CFrame = (cl.film(0, 0)) else W.cam.CFrame = R.CFrame.lookAt(eyes, b.Position + V3(0, 16, 0)) end
		local ph = x.F and x.F.phase
		if ph == "down" and not x.downAt then x.downAt = W.t end
		for _, w in want do
			if w.done then continue end
			local cf, fov = nil, 90
			if (w.kind == "s" or w.kind == "v") and sweeps == w.n and W.t - sweepAt >= w.s then
				if w.kind == "s" then cf = R.CFrame.lookAt(eyes, sweepD.from:Lerp(b.Position + V3(0, 14, 0), 0.5)) else cf = R.CFrame.lookAt(eyes + (eyes - sweepD.from).Unit * 22 + V3(0, 26, 0), sweepD.from:Lerp(eyes, 0.55)) end
			elseif w.kind == "k" and x.plan then -- the nth fire along its spine, u of its way
				local sp = require("./tests/night_dragon_bot").Ride.sparks(x.plan)[w.n]
				if sp and 1000 + W.t - x.plan.t0 >= sp.t - sp.run * (1 - w.s) and cl.film then cf, fov = cl.film(0, 0) end
			elseif w.kind == "l" and x.plan and x.plan.last and 1000 + W.t - x.plan.t0 >= x.plan.last - w.s and cl.film then cf, fov = cl.film(0, 0)
			elseif w.kind == "b" and spits >= w.n and W.t - spitAt >= w.s then cf = R.CFrame.lookAt(eyes, b.Position + V3(0, 14, 0))
			elseif w.kind == "c" and chokeAt and W.t - chokeAt >= w.s then cf = R.CFrame.lookAt(eyes, b.Position + V3(0, 14, 0))
			elseif w.kind == "d" and x.downAt and W.t - x.downAt >= w.s then cf = W.cam.CFrame
			elseif (w.kind == "t" or w.kind == "o") and x.plan and 1000 + W.t - x.plan.t0 >= w.s then
				if w.kind == "t" and cl.film then cf, fov = cl.film(0, 0) else local n = w.k % 3 cf = R.CFrame.lookAt((at * (if n == 1 then CF(30, 58, 52) elseif n == 2 then CF(-34, -26, -62) else CF(40, 44, -58))).Position, (at * CF(0, 12, 0)).Position) end
			elseif w.kind == "h" and x.plan and x.plan.home and 1000 + W.t - x.plan.t0 - x.plan.home >= w.s then
				if cl.film then cf, fov = cl.film(0, 0) end
			elseif w.kind == "e" and landed and W.t - landed >= w.s then cf = W.cam.CFrame end
			if cf then w.done = true film.still(w.k, w.spec, cf, fov) end
		end
	end
end)
Bot.play(W, { skill = 1 }, { [p] = cl })
W.mission("dragon", 7)
film.write()
for i, x in W.warnings do print("WARN", string.sub(x, 1, 300)) if i > 3 then break end end
