--!nocheck
local heldAt, shutAt
-- tools/night_film.sh night_wood_film <seed> <spec>...    specs: start | s<studs along the way> | back<studs> (looking behind) | dark<n> (the n-th time the light goes) | ring | run<seconds> | hut | grab
local process, R = require("@lune/process"), require("@lune/roblox")
local Mock, F, WANDS = require("./tests/missions_mock"), require("./night_film"), require("./tests/night_wands")
local V3, CF = R.Vector3.new, R.CFrame.new
local FLAT = V3(1, 0, 1)
local a = process.args
local want = {}
for i = 2, #a do want[i - 1] = { spec = a[i], k = i - 1 } end
local W = Mock.world({ map = "Area_wood", players = 1, seed = tonumber(a[1]) or 3, wand = WANDS.oak, flags = {} })
W.flags = {}
local film = F.start(W, "Area_wood", "Area_wood")
film.loose = { "night_heart", "lantern_hang" }
film.hide.night_hut_door = true -- the client swings a real one
do
	local serde, fs = require("@lune/serde"), require("@lune/fs")
	local g, m = W.instance("Model"), W.instance("Model")
	g.Name, m.Name = "HutDoor", "Prop_night_hut_door"
	for _, q in serde.decode("json", fs.readFile("build/maps/Area_wood.json")).parts do
		local id = q.e and string.match(q.e, "^night_hut_door__(.+)$")
		if id then
			local d = W.instance("MeshPart")
			d.Name, d.Size, d.CFrame, d.Color, d.Transparency = id, V3(q.z[1], q.z[2], q.z[3]), CF(table.unpack(q.c)), R.Color3.fromHex(q.k), 0
			d.Parent = m
		end
	end
	m.Parent = g
	g.Parent = W.map
end
local p = W.players[1]
local cl = W.client(p)
local Rig, Anim = cl.load("src/shared/Rig.luau"), cl.load("src/client/Anim/walking_tree.luau")
table.insert(film.extra, function(put, lights, eye) -- the trees, as client/ActorRenderer would draw them
	for _, t in W.mod.live.data.trees do
		if (t.a.Position - eye).Magnitude < 130 then
			local name = t.a:GetAttribute("Anim")
			if name == "frozen" then name = t.pose0 or "creep" end
			local rig = Rig.new("night_tree", { scale = t.scale }, nil, nil)
			for n = 1, 40 do pcall(Anim, rig, { anim = name, animT = n * 0.05, speed = if name == "run" then 14 else 4, seed = t.i, tells = {}, lookAt = eye, root = t.a.CFrame, attr = function(k) return t.a:GetAttribute(k) end }, W.t + n * 0.05, 0.05) end
			rig:apply(t.a.CFrame)
			for _, q in rig.items do put(q.part, "night_tree") end
			if name ~= "rooted" then
				for _, b in { "EyeR", "EyeL" } do
					local at = rig:boneCF(b)
					if at then
						local e = W.instance("Part")
						e.Shape, e.Size, e.Color, e.Material, e.CFrame, e.Transparency, e.Name = R.Enum.PartType.Ball, V3(0.25, 0.29, 0.2) * t.scale, R.Color3.fromHex(if t.red then "#ff4a2a" else "#ffb45e"), R.Enum.Material.Neon, at * CF(0, 0, -0.14 * t.scale), 0, "Spark"
						put(e, nil)
						local g = W.instance("Part")
						g.Shape, g.Size, g.Color, g.Material, g.CFrame, g.Transparency, g.Name = R.Enum.PartType.Ball, V3(0.075, 0.23, 0.08) * t.scale, R.Color3.fromHex("#0c0705"), R.Enum.Material.SmoothPlastic, at * CF(0, 0, -0.225 * t.scale), 0, "Slit"
						put(g, nil)
					end
				end
			end
		end
	end
	table.insert(lights, { p = { eye.X, eye.Y - 0.6, eye.Z }, d = { 0, -1, 0 }, k = "ffb066", b = 1.7, r = 26, kind = "PointLight", a = 0, sh = false, n = "Lantern" }) -- the lantern in his left hand
end)
local function look(dir, pitch) local e = W.root(p).Position + V3(0, 1.6, 0) return R.CFrame.lookAt(e, e + dir * FLAT + V3(0, pitch or 0.02, 0)) end
W.bot(p, function()
	local d = function() return W.mod.live and W.mod.live.data end
	while not (d() and d().trees) do W.task.wait(0.1) end
	W.task.wait(0.5)
	local n, darkN, wasDark, runAt = 0, 0, false, nil
	local function snap(kind, num, cf, fov, off) for _, w in want do local k, v = string.match(w.spec, "^(%a+)([%d%.]*)$") if not w.done and k == kind and (tonumber(v) or 0) <= (num or 0) then w.done = true film.still(w.k, w.spec, cf, fov, off) end end end
	snap("start", 1, look(W.markers.HeartStone.Position - W.pos(p)))
	while W.mod.live and d() do
		local x = d()
		n += 1
		for _, t in x.trees do local q = t.a:GetAttribute("Anim") if q ~= "frozen" then t.pose0 = q end end
		if not x.taken then W.goTo(p, W.markers.HeartStone, 9, 5, 1) else
			local s = x.trail.near(W.pos(p))
			local to, dir = x.trail.at(math.min(x.trail.total, s + 7))
			if s > x.trail.total - 6 then to = W.markers.Inside.Position end
			local f = ((to - W.pos(p)) * FLAT + V3(0.01, 0, 0)).Unit
			if W.mod.live:isHeld(p) then
				heldAt = heldAt or W.t
				if W.t - heldAt < 1 then W.task.wait(0.1) continue end
				for _, t in x.trees do if t.has == p then local face = (t.a.CFrame * CF(0, 12 * t.scale, -2.5 * t.scale)).Position local o = ((W.pos(p) - face) * FLAT).Unit snap("grab", 1, R.CFrame.lookAt(face + o * 7 * t.scale + V3(0, -0.3, 0), face - V3(0, 0.5 * t.scale, 0)), 74) end end
				W.task.wait(0.1)
				continue
			end
			if x.dark and not wasDark then darkN += 1 end
			wasDark = x.dark
			if x.phase == "done" then
				shutAt = shutAt or W.t
				local more = false
				for _, w in want do -- shut<sec after the door goes>: what stands inside, looking at the door
					local at = tonumber(string.match(w.spec, "^shut([%d%.]+)$") or "")
					if at and not w.done then
						more = true
						if W.t - shutAt >= at then
							w.done = true
							local i, dr = W.markers.Inside.Position, W.markers.Door.Position
							film.still(w.k, w.spec, R.CFrame.lookAt(i + (i - dr) * V3(0.1, 0, 0.1) + V3(0, 4.6, 0), dr + V3(1.2, 4.0, 0)), 72)
						end
					end
				end
				if more then W.task.wait(0.02) continue end
				W.task.wait(1)
				local i, dr = W.markers.Inside.Position, W.markers.Door.Position
				snap("hut", 1, R.CFrame.lookAt(i + (i - dr) * V3(0.7, 0, 0.7) + V3(0, 4.6, 0), dr + V3(0, 4.4, 0)))
				W.task.wait(1)
				continue
			end
			snap("s", s, look(f))
			for _, t in x.trees do -- face<studs>: the nearest one that is awake, from close by
				if t.pose0 and t.pose0 ~= "rooted" and (t.a.CFrame.Position - W.pos(p)).Magnitude < 45 then
					local fc = (t.a.CFrame * CF(0, (if s > 60 then 8.5 else 13.6) * t.scale, -1.5 * t.scale)).Position
					local o = (t.a.CFrame * CF(2 * t.scale, (if s > 60 then 9 else 11.5) * t.scale, (if s > 60 then -15 else -9) * t.scale)).Position
					snap("face", s, R.CFrame.lookAt(o, fc), 74)
					break
				end
			end
			if n % 6 == 0 and x.phase ~= "run" then
				W.look(p, -f)
				cl.look = -f
				W.task.wait(0.4)
				snap("back", s, look(-f))
			end
			if x.dark then snap("dark", darkN, look(-f), nil, true) snap("ring", if x.trees[1].a:GetAttribute("Anim") == "reach" then 1 else -1, look(f)) end
			if x.phase == "run" then runAt = runAt or W.t snap("run", W.t - runAt, look(-f)) snap("home", W.t - runAt, look(f)) end
			W.look(p, f)
			cl.look = f
			W.goTo(p, to, if x.phase == "run" then 15.2 else 8, 1.5, 0.25)
		end
		W.task.wait(0.03)
	end
end)
W.mission("wood", 7)
film.write()
for _, x in W.warnings do print("WARN", string.sub(x, 1, 300)) break end
