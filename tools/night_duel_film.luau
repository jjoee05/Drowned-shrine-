--!nocheck
-- tools/night_film.sh night_duel_film : Crake's duel on the forest road, staged: his real body in the game's own poses (tools/folk_pose), the lanterns, the player's eyes. Needs python3 tools/folk_bones.py and build/beast/crake.glb + _skel.json (see NIGHTS notes). Owner: nights.
-- 1 the bow · 2 the wand comes up · 3 the reap · 4 the dark, one lamp and him beside it · 5 the lock · 6 he goes, with your lamp
local R = require("@lune/roblox")
local Mock, F, WANDS, Pose = require("./tests/missions_mock"), require("./night_film"), require("./tests/night_wands"), require("./folk_pose")
local V3, CF, ANG = R.Vector3.new, R.CFrame.new, R.CFrame.Angles
local W = Mock.world({ map = "Area_road", players = 1, seed = 3, wand = WANDS.oak, flags = {} })
local film = F.start(W, "Area_road", "Area_road")
local Rig = W.client(W.players[1]).load("src/shared/Rig.luau")
local G = V3(19992, 0.35, 3998)
local dir = V3(-0.97, 0, -0.1).Unit
local eye = G - dir * 7 + V3(0, 4.9, 0)
local LAMPS = { G + V3(-3, 0, 6.5), G + V3(6, 0, -6.5), G + V3(12, 0, 6) }
local lit, bolts, carried = { true, true, true }, nil, nil
table.insert(film.extra, function(put, lights, _)
	for i, at in LAMPS do
		if carried and i == 1 then continue end
		local rig = Rig.new("real_lantern", {}, nil, nil)
		rig:apply(CF(at))
		for _, q in rig.items do put(q.part, "real_lantern") end
		if lit[i] then table.insert(lights, { p = { at.X, at.Y + 1.2, at.Z }, d = { 0, -1, 0 }, k = "ffb060", b = 1.7, r = 17, kind = "PointLight", a = 0, sh = false, n = "Lamp" }) end
	end
	if carried then
		local rig = Rig.new("real_lantern", { scale = 0.82 }, nil, nil)
		rig:apply(CF(carried - V3(0, 1.3, 0)))
		for _, q in rig.items do put(q.part, "real_lantern") end
		table.insert(lights, { p = { carried.X, carried.Y - 0.6, carried.Z }, d = { 0, -1, 0 }, k = "ffb060", b = 1.6, r = 15, kind = "PointLight", a = 0, sh = false, n = "Lamp" })
	end
	if bolts then for _, b in bolts do
		local e = W.instance("Part")
		e.Size, e.CFrame, e.Color, e.Material, e.Shape, e.Transparency = V3(b[3], b[3], (b[2] - b[1]).Magnitude), R.CFrame.lookAt((b[1] + b[2]) / 2, b[2]), R.Color3.fromHex(b[4]), R.Enum.Material.Neon, R.Enum.PartType.Block, 0
		put(e, nil)
	end end
end)
local k = 0
local function shot(name, at, anim, t, o)
	o = o or {}
	k += 1
	local P = Pose.new("crake", { attrs = { Holding = if o.empty then nil else "wand", Guard = o.guard, Lock = o.lock, Lamp = o.lamp } })
	local face = R.CFrame.lookAt(at, at + (o.away and dir or -dir))
	P.s.lookAt = face:PointToObjectSpace(eye)
	for _ = 1, 40 do P:step(1 / 60) end
	P:play(anim)
	P.s.speed = o.speed or 0
	for _ = 1, math.floor(t * 60) do P:step(1 / 60) end
	local keep = P.s.root
	P.rig:solve(CF())
	local w = {}
	for n, c in P.rig.world do w[n] = face * c end
	P.rig.world = w
	film.beasts = { { rig = P.rig, body = "crake" } }
	if o.lamp then carried = (w.GripL or w.HandL).Position end
	if o.bolt then
		local a, b = (w.GripR or w.HandR).Position, eye + V3(2.2, -1.1, 0.9)
		local m = a:Lerp(b, 0.45)
		bolts = {}
		for _, q in { { a, m, "7d5bd6", 1 }, { b, m, "ffb46b", 2 } } do
			local last = q[1]
			for i = 1, 14 do local u = i / 14 local n = q[1]:Lerp(q[2], u) + V3(0, math.noise(u * 5, q[4]) * 1.4, math.noise(u * 5 + 40, q[4]) * 1.4) * math.sin(u * 3.14) table.insert(bolts, { last, n, 0.06, q[3] }) last = n end
		end
	end
	film.still(k, name, R.CFrame.lookAt(o.eye or eye, at + V3(0, o.y or 3.6, 0)), o.fov or 70)
	bolts, carried = nil, nil
end
shot("bow", G + dir * 9, "bow", 0.7)
shot("draw", G + dir * 9, "draw", 0.6, { guard = true })
shot("reap", G + dir * 9, "reap", 1.0, { guard = true })
lit = { false, true, false }
shot("dark", LAMPS[2] + V3(0, 0, 3), "idle", 1, { guard = true })
lit = { false, false, false }
shot("lock", G + dir * 7, "cast", 0.5, { guard = true, lock = 0.5, bolt = true })
lit = { false, false, false }
shot("away", G + dir * 15, "walk", 1.2, { away = true, speed = 3, lamp = "hand", empty = true })
film.write()
