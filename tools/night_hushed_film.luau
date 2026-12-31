--!nocheck
-- tools/night_film.sh night_hushed_film : who comes when the lamps go out: the bodies the wand enemies could wear, on the dark lane, in the moves of a fight. (build/beast/<who>.glb and _skel.json: see talk/nights) Owner: nights.
local process, R = require("@lune/process"), require("@lune/roblox")
local Mock, F, WANDS, Pose = require("./tests/missions_mock"), require("./night_film"), require("./tests/night_wands"), require("./folk_pose")
local V3, CF = R.Vector3.new, R.CFrame.new
local W = Mock.world({ map = "Area_road", players = 1, seed = 3, wand = WANDS.oak, flags = {} })
local film = F.start(W, "Area_road", "Area_road")
local G, dir = V3(19992, 0.35, 3998), V3(-0.97, 0, -0.1).Unit
local eye = G - dir * 4 + V3(0, 4.9, 0)
local side = V3(-dir.Z, 0, dir.X)
table.insert(film.extra, function(_, lights)
	table.insert(lights, { p = { eye.X, eye.Y - 0.6, eye.Z }, d = { 0, -1, 0 }, k = "ffb066", b = 1.5, r = 24, kind = "PointLight", a = 0, sh = false, n = "Lantern" })
	for i = -1, 1 do local q = G + dir * 9 + side * i * 4 + dir * 2.6 + V3(0, 5.7, 0) table.insert(lights, { p = { q.X, q.Y, q.Z }, d = { 0, -1, 0 }, k = "b9ccff", b = 2.4, r = 9, kind = "PointLight", a = 0, sh = false, n = "Edge" }) end
end)
local a = process.args
for k = 1, #a do
	local who, anim, t = string.match(a[k], "^(%w+):(%w+)@([%d%.]+)$")
	film.beasts = {}
	for i = -1, 1 do
		local P = Pose.new(who, { attrs = { Holding = "wand", Guard = true }, seed = 7 + i })
		local at = G + dir * (9 + math.abs(i) * 2) + side * i * 4
		local face = R.CFrame.lookAt(at, at - dir)
		P.s.lookAt = face:PointToObjectSpace(eye)
		for _ = 1, 40 do P:step(1 / 60) end
		P:play(if i == 0 then anim else "idle")
		for _ = 1, math.floor(t * 60) do P:step(1 / 60) end
		P.rig:solve(CF())
		local w = {}
		for n, c in P.rig.world do w[n] = face * c end
		P.rig.world = w
		table.insert(film.beasts, { rig = P.rig, body = who })
	end
	film.still(k, a[k], R.CFrame.lookAt(eye, G + dir * 9 + V3(0, 3.6, 0)), 62)
end
film.write()
