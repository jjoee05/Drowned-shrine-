--!nocheck
-- tools/night_film.sh night_cliffs_film <seed> <spec>...   a<sec of the night> my own eyes | u<k>@<sec into the k-th throw upwards> | f<sec of the fall and the flight> my eyes | o<sec> the bird from beside | c<sec after it sets you down> | x<sec after the storm's warning>
local process, R = require("@lune/process"), require("@lune/roblox")
local Mock, F, WANDS, Bot = require("./tests/missions_mock"), require("./night_film"), require("./tests/night_wands"), require("./tests/night_cliffs_bot")
local V3, CF = R.Vector3.new, R.CFrame.new
local a = process.args
local want = {}
for i = 2, #a do
	local kind, n, s = string.match(a[i], "^(%a)(%d+)@([%d%.]+)$")
	kind = kind or string.sub(a[i], 1, 1)
	want[i - 1] = { spec = a[i], k = i - 1, kind = kind, n = tonumber(n), s = tonumber(s) or tonumber(string.sub(a[i], 2)) or 0 }
end
local W = Mock.world({ map = "Area_cliffs", players = 1, seed = tonumber(a[1]) or 3, wand = WANDS.ash, flags = {} })
local film = F.start(W, "Area_cliffs", "Area_cliffs")
film.roll, film.sheet = true, "assets/images/night_clouds.png"
local p = W.players[1]
local cl = W.client(p)
local Rig, Anim = cl.load("src/shared/Rig.luau"), cl.load("src/client/Anim/phoenix.luau")
local rig = F.beast(Rig, "phoenix", { groups = { form = "reborn" }, scale = 2.7 })
film.beasts = { { rig = rig, when = function() return W.t > (cl.born or 1e9) end } }
local d = function() return W.mod and W.mod.live and W.mod.live.data or {} end
setmetatable(cl.rigs, { __index = function(t, k)
	if k ~= nil and k.CFrame then
		local e = { rig = rig, cf = k.CFrame, getRoot = function() return k.CFrame end }
		rawset(t, k, e)
		return e
	end
	return nil
end })
local ups, upAt, stormAt, setAt = 0, 0, nil, nil
table.insert(W.listeners, function(q, n, k, x)
	if n ~= "MissionCue" then return end
	if k == "cl_up" then ups += 1 upAt = W.t elseif k == "cl_storm" then stormAt = W.t elseif k == "cl_set" then setAt = W.t elseif k == "cl_bird" and x then cl.bird, cl.born = x.actor, W.t end
end)
local lastAnim, animT = nil, 0
W.task.spawn(function()
	while true do
		W.task.wait(1 / 30)
		local x, b = d(), cl.bird
		if not x.ember then continue end
		if b and b.Parent then
			local name = b:GetAttribute("Anim")
			if name ~= lastAnim then lastAnim, animT = name, 0 end
			animT += 1 / 30
			local at = cl.rigs[b].getRoot()
			local ok, err = pcall(Anim, rig, { anim = name, animT = animT, speed = 40, seed = 1, tells = {}, lookAt = b:GetAttribute("LookAt"), aim = b:GetAttribute("Aim"), root = at, attr = function(k) return b:GetAttribute(k) end }, W.t, 1 / 30)
			if not ok and not cl.said then cl.said = true print("ANIM", err) end
			rig:apply(at)
		end
		local eyes = W.root(p).Position + V3(0, 1.6, 0)
		if cl.film then W.cam.CFrame = (cl.film(0, 0)) else W.cam.CFrame = R.CFrame.lookAt(eyes, eyes + cl.look) end
		for _, w in want do
			if w.done then continue end
			local cf, fov = nil, 90
			local ft = x.plan and 1000 + W.t - x.plan.t0 or -1
			if w.kind == "a" and W.t >= w.s then cf = W.cam.CFrame
			elseif w.kind == "u" and ups == w.n and W.t - upAt >= w.s then cf = R.CFrame.lookAt(eyes, eyes + V3(0.5, -0.45, 1))
			elseif w.kind == "x" and stormAt and W.t - stormAt >= w.s then cf = R.CFrame.lookAt(eyes, eyes + V3(0, 0, -1))
			elseif w.kind == "f" and ft >= w.s and cl.film then cf, fov = cl.film(0, 0)
			elseif w.kind == "o" and ft >= w.s and b then local at = cl.rigs[b].getRoot() cf = R.CFrame.lookAt((at * CF(16, 9, -20)).Position, (at * CF(0, 5, 0)).Position)
			elseif w.kind == "c" and setAt and W.t - setAt >= w.s and b and b.Parent then cf = R.CFrame.lookAt(eyes, b.Position + V3(0, 6, 0)) end
			if cf then w.done = true film.still(w.k, w.spec, cf, fov) end
		end
	end
end)
Bot.play(W, {}, cl)
W.mission("cliffs", 7)
film.write()
for i, x in W.warnings do print("WARN", string.sub(x, 1, 300)) if i > 3 then break end end
