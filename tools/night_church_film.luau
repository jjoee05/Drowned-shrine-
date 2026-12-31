--!nocheck
local fakeAt
-- tools/night_film.sh night_church_film <seed> <spec>...   a<sec of the night> my own eyes | b<sec after the bite's warning> | n<sec after the 2nd note of the song> | l<k>@<sec after leap k starts> | c<sec after it comes to you>
local process, R = require("@lune/process"), require("@lune/roblox")
local Mock, F, WANDS, Bot = require("./tests/missions_mock"), require("./night_film"), require("./tests/night_wands"), require("./tests/night_church_bot")
local V3, CF = R.Vector3.new, R.CFrame.new
local a = process.args
local want = {}
for i = 2, #a do
	local kind, n, s = string.match(a[i], "^(%a)(%d+)@([%d%.]+)$")
	kind = kind or string.sub(a[i], 1, 1)
	want[i - 1] = { spec = a[i], k = i - 1, kind = kind, n = tonumber(n), s = tonumber(s) or tonumber(string.sub(a[i], 2)) or 0 }
end
local W = Mock.world({ map = "Area_church", players = 1, seed = tonumber(a[1]) or 3, wand = WANDS.ash, flags = {} })
local film = F.start(W, "Area_church", "Area_church")
film.roll, film.sheet = true, "assets/images/night_clouds.png"
local p = W.players[1]
local cl = W.client(p)
local Rig, Anim = cl.load("src/shared/Rig.luau"), cl.load("src/client/Anim/serpent.luau")
local rig = F.beast(Rig, "serpent", {})
film.beasts = { { rig = rig } }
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
local noteAt, leaps, leapAt, biteAt, notes = nil, 0, 0, nil, 0
table.insert(W.listeners, function(q, n, k, x)
	if n ~= "MissionCue" then return end
	if k == "ch_wave" and not cl.wave then cl.wave = { t = W.t + x.t - W.workspace:GetServerTimeNow(), d = x } end
	if k == "ch_note" and not x.own then notes += 1 if notes == 2 then noteAt = W.t end elseif k == "ch_leap" then leaps += 1 leapAt = W.t cl.leapD = x elseif k == "ch_strike" then biteAt = biteAt or W.t end
end)
local lastAnim, animT, askAt = nil, 0, nil
W.task.spawn(function()
	while true do
		W.task.wait(1 / 30)
		local x = d()
		local b = x.S and x.S.a
		if not b or not b.CFrame then continue end
		local name = b:GetAttribute("Anim")
		if name ~= lastAnim or (b:GetAttribute("AnimT") or 0) ~= cl.at0 then lastAnim, animT, cl.at0 = name, 0, b:GetAttribute("AnimT") or 0 end
		animT += 1 / 30
		local at = b.CFrame
		local ok, err = pcall(Anim, rig, { anim = name, animT = animT, speed = b:GetAttribute("Speed") or 0, seed = 1, tells = {}, lookAt = b:GetAttribute("LookAt"), aim = b:GetAttribute("Aim"), root = at, attr = function(k) return b:GetAttribute(k) end }, W.t, 1 / 30)
		if not ok and not cl.said then cl.said = true print("ANIM", err) end
		rig:apply(at)
		local eyes = W.root(p).Position + V3(0, 1.6, 0)
		W.cam.CFrame = R.CFrame.lookAt(eyes, b.Position + V3(0, 6, 0))
		if x.phase == "ask" and not askAt then askAt = W.t end
		for _, w in want do
			if w.done then continue end
			local cf, fov = nil, 90
			if w.kind == "w" and noteAt then -- the bite's warning and a hoop, as they look (nobody is bitten)
				local at = W.pos(p) + V3(-9, 0, 2)
				if not fakeAt then
					fakeAt = W.t
					local now = W.workspace:GetServerTimeNow()
					for _, fn in cl.net.MissionCue or {} do fn("ch_strike", { at = at, r = 5.5, t = now + 1.5, from = now }) fn("ch_note", { i = 1, n = 1, of = 2 }) end
				end
				if W.t - fakeAt >= w.s then cf = R.CFrame.lookAt(eyes + V3(3, 1.5, 0), at) end
			elseif w.kind == "v" and cl.wave and W.t - cl.wave.t >= w.s - 2.5 then -- v<seconds after she tears loose>: the wave, looking at her
				local at = cl.wave.d.at
				cf = R.CFrame.lookAt(eyes, V3(at.X, eyes.Y + 0.6, at.Z))
			elseif w.kind == "a" and W.t >= w.s then cf = W.cam.CFrame
			elseif w.kind == "b" and biteAt and W.t - biteAt >= w.s then cf = W.cam.CFrame
			elseif w.kind == "n" and noteAt and W.t - noteAt >= w.s then cf = R.CFrame.lookAt(eyes, b.Position + V3(0, 9, 0))
			elseif w.kind == "l" and leaps == w.n and W.t - leapAt >= w.s then local D = cl.leapD cf = R.CFrame.lookAt(eyes, D.from:Lerp(D.to, 0.5) + V3(0, D.high * 0.75, 0))
			elseif w.kind == "c" and askAt and W.t - askAt >= w.s then cf = R.CFrame.lookAt(eyes, b.Position + V3(0, 1, 0)) end
			if cf then w.done = true film.still(w.k, w.spec, cf, fov) end
		end
	end
end)
Bot.play(W, {}, { [p] = cl })
W.mission("church", 7)
film.write()
for i, x in W.warnings do print("WARN", string.sub(x, 1, 300)) if i > 3 then break end end
