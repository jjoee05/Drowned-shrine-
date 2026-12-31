--!nocheck
-- tools/night_film.sh night_foes_film [seconds between] [first] : three bark wights against one player, through his own eyes, eight moments of a real fight (the server's brains, the client's warnings). Owner: nights.
local process, R = require("@lune/process"), require("@lune/roblox")
local Mock, F, WANDS = require("./tests/missions_mock"), require("./night_film"), require("./tests/night_wands")
local V3, CF = R.Vector3.new, R.CFrame.new
local GAP, FIRST = tonumber(process.args[1]) or 0.45, tonumber(process.args[2]) or 1.4
local W = Mock.world({ map = "Area_wood", players = 1, seed = 4, wand = WANDS.oak, flags = {} })
local film = F.start(W, "Area_wood", "Area_wood")
local p = W.players[1]
local cl = W.client(p)
local Rig, Anim = cl.load("src/shared/Rig.luau"), cl.load("src/client/Anim/bark_wight.luau")
F.beast(Rig, "bark_wight", {})
local Kit, Foes = W.require("src/server/Missions/_kit.luau"), W.require("src/server/Missions/_foes.luau")
local group, rigs = nil, {}
local mod = Kit.mission({ id = "foes", area = "Area_wood", minutes = 1, again = -9, play = function(M)
	local at, l = M:pos(M:players()[1]), {}
	local look = M:marker("Path1").Position - at
	local base = CFrame and nil or R.CFrame.lookAt(at, at + look * V3(1, 0, 1))
	for i, x in { 0, -9, 8 } do l[i] = base * CF(x, 0, -17 - i * 2) end
	group = {}
	Foes.wave(M, l, { { "wight", 3 } }, { group = group, hp = 3 })
	M:wait(20)
	return { success = true }
end, finish = function() return { success = false } end })
table.insert(film.extra, function(_, lights, eye)
	for _, f in group or {} do -- the light on their edges
		local h = f.a.Parent and f.a:FindFirstChild("Edge")
		local l = h and h:FindFirstChildWhichIsA("PointLight")
		if l then local q = (f.a.CFrame * CF(h.Position)).Position table.insert(lights, { p = { q.X, q.Y, q.Z }, d = { 0, -1, 0 }, k = "b9ccff", b = l.Brightness, r = l.Range, kind = "PointLight", a = 0, sh = false, n = "Edge" }) end
	end
	table.insert(lights, { p = { eye.X, eye.Y - 0.6, eye.Z }, d = { 0, -1, 0 }, k = "ffb066", b = 1.7, r = 26, kind = "PointLight", a = 0, sh = false, n = "Lantern" })
end)
local shot, t0 = 0, nil
W.task.spawn(function()
	while true do
		W.task.wait(1 / 30)
		if not group or #group == 0 then continue end
		t0 = t0 or W.t
		film.beasts = {}
		local near, nd = nil, 1e9
		for _, f in group do
			local a = f.a
			if not a.Parent then continue end
			local e = rigs[a] or { rig = F.beast(Rig, "bark_wight", {}), t = 0 }
			rigs[a] = e
			local name = a:GetAttribute("Anim") or "idle"
			if name ~= e.name then e.name, e.t = name, 0 end
			e.t += 1 / 30
			local at = a.CFrame
			local ok, err = pcall(Anim, e.rig, { anim = name, animT = e.t, speed = 6, seed = 1, tells = {}, lookAt = a:GetAttribute("LookAt"), root = at, attr = function(k) return a:GetAttribute(k) end }, W.t, 1 / 30)
			if not ok and not e.said then e.said = true print("WARN", err) end
			e.rig:apply(at)
			table.insert(film.beasts, { rig = e.rig })
			local d = (at.Position - W.pos(p)).Magnitude
			if d < nd then near, nd = f, d end
		end
		if not near then continue end
		local eye = W.pos(p) + V3(0, 1.7, 0)
		local cf = R.CFrame.lookAt(eye, near.a.Position + V3(0, 3, 0))
		W.cam.CFrame = cf
		if W.t - t0 > FIRST + shot * GAP and shot < 8 then
			shot += 1
			print(shot, near.a:GetAttribute("Anim"), math.floor(nd * 10) / 10)
			film.still(shot, "t" .. shot, cf, 74)
		end
	end
end)
W.bot(p, function() while not group do W.task.wait(0.1) end while W.mod.live do W.task.wait(0.4) for _, f in group do if not f.dead then W.lookAt(p, f.e:center()) if W.t % 5 < 2 then W.shoot(p, f.e, 0) end break end end end end)
W.mission(mod, 1)
film.write()
for i, x in W.warnings do print("WARN", string.sub(x, 1, 300)) if i > 3 then break end end
