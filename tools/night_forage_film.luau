--!nocheck
-- tools/night_film.sh night_forage_film <seed> <spec>...   the quiet forage on the second evening, where the oak fell (Area_oak). specs: start | patch<n> (two steps from the n-th thing to gather) | odd (the odd thing) | home (the lantern). Owner: nights
local process, R = require("@lune/process"), require("@lune/roblox")
local Mock, F, WANDS = require("./tests/missions_mock"), require("./night_film"), require("./tests/night_wands")
local V3, CF = R.Vector3.new, R.CFrame.new
local a = process.args
local W = Mock.world({ map = "Area_oak", players = 1, seed = tonumber(a[1]) or 3, wand = WANDS.oak, flags = { missions = { oak = { n = 1, tries = 1 } } } })
local film = F.start(W, "Area_oak", "Area_oak")
film.hide.night_oak = true
local p = W.players[1]
local cl = W.client(p)
local Rig = cl.load("src/shared/Rig.luau")
local STAYS = { roots = true, stump = true, stump_end = true }
table.insert(film.extra, function(put, lights, eye)
	local st = Rig.new("night_oak", {}, nil, nil)
	st:apply(W.markers.Oak)
	for _, q in st.items do if STAYS[q.part.Name] then q.part.Transparency = 0 put(q.part, "night_oak") end end
	for _, x in W.tagged("Actor") do
		if (x.Name == "patch" or x.Name == "find" or x.Name == "odd") and F.Models[x:GetAttribute("Model") or ""] then
			local look = x:GetAttribute("Look")
			local k = type(look) == "string" and tonumber(string.match(look, '"scale":([%d%.]+)')) or 1
			local name = x:GetAttribute("Model")
			local rig = Rig.new(name, { scale = k }, nil, nil)
			rig:apply(x.CFrame)
			for _, q in rig.items do put(q.part, name) end
		end
	end
	table.insert(lights, { p = { eye.X, eye.Y - 0.6, eye.Z }, d = { 0, -1, 0 }, k = "ffb066", b = 1.7, r = 26, kind = "PointLight", a = 0, sh = false, n = "Lantern" })
end)
W.bot(p, function()
	while not (W.mod.live and W.mod.live.data.thing) do W.task.wait(0.1) end
	W.task.wait(1)
	local patches = {}
	for _, x in W.tagged("Actor") do if x.Name == "patch" then table.insert(patches, x) print("patch", x:GetAttribute("Model"), x.CFrame.Position) end end
	print("odd", W.mod.live.data.odd.id)
	for i = 2, #a do
		local s, cf = a[i], nil
		local n = tonumber(string.match(s, "%d+"))
		local function from(at, d, up) local home = W.markers.Arrive1.Position local v = (home - at) * V3(1, 0, 1) return R.CFrame.lookAt(at + v.Unit * d + V3(0, 4.7, 0), at + V3(0, up or 1.2, 0)) end
		if s == "start" then local m = W.markers.Arrive1 cf = m * CF(0, 4.7, 0)
		elseif s == "odd" then cf = from(W.mod.live.data.thing.Position, 9, 2)
		elseif s == "home" then local e = W.markers.Exit.Position cf = R.CFrame.lookAt(e + V3(6, 4.7, 14), e + V3(0, 3, 0))
		elseif patches[n or 0] then cf = from(patches[n].CFrame.Position, 7) end
		if cf then film.still(i - 1, s, cf, 84) end
	end
	W.stop = true
end)
W.mission("forage", 3)
film.write()
