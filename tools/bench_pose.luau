--!nocheck
-- A picture of any moment of a real carve on the live bench. Owner: bench. Not a map: tools/bench_pose.sh copies it into world/ for one build and takes it out again.
-- POSE = "wood,progress[,mode]"  mode: good (default), deep (digs in until it cracks), shallow, end, snap. ASPECT, STEP as wanted. Prints the camera for tools/render.mjs.
return function(Kit)
	local fs, luau, env = require("@lune/fs"), require("@lune/luau"), require("@lune/process").env
	local R = Kit.roblox
	local m = require("./Bench")(Kit)
	local src = luau.load(fs.readFile("src/shared/BenchRig.luau"), { debugName = "BenchRig", environment = { CFrame = R.CFrame, Vector3 = R.Vector3, Color3 = R.Color3, Enum = R.Enum, Instance = R.Instance } })()
	local Carve, Items = require("../src/client/UI/CarveSim"), require("../src/shared/Items")
	local q = string.split(env.POSE or "oak,0.5", ",")
	if q[1] == "wake" then -- "wake,2,neat,0.4": the first flick: the second thing, thrown neatly, 0.4 s after it was hit. "wake,1,draw": the wand drawn back, singing
		m = require("./CoreBench")(Kit)
		local P2 = luau.load(fs.readFile("src/shared/WakeRig.luau"), { debugName = "WakeRig", environment = { CFrame = R.CFrame, Vector3 = R.Vector3 } })()
		for _, n in P2.AWAY do for _, g in m:GetDescendants() do if g.Name == n then for _, d in g:GetDescendants() do if d:IsA("BasePart") then d.Transparency = 1 end end end end end
		local f, kit, at = P2.frames(m), Kit.new("Living", 1), tonumber(q[2])
		local s = if q[3] == "draw" then { state = "draw", held = 1.3, fill = 1, over = 0, flown = 0 } else { state = "flown", held = 1.3, fill = 0, over = 0, flown = 0.2 + tonumber(q[4]) }
		for i, t in P2.THINGS do
			local cf, sc = P2.rest(f, i)
			local off, more = R.CFrame.new(), { flame = 0 }
			if i == at and s.state == "flown" then off, more = P2.act(i, q[3], tonumber(q[4])) elseif i < at then off, more = P2.act(i, "neat", 9) end
			kit:group("Thing" .. i, function() kit:prop(t.model, cf * R.CFrame.new(off.Position * f.S) * (off - off.Position), nil, sc) end)
			if i == 1 then
				for _, d in kit.model.Thing1:GetDescendants() do if d:IsA("BasePart") and d.Name == "flame" then
					local k = more.flame or 0
					if k < 0.02 then d.Transparency = 1 else local z = d.Size d.Size = R.Vector3.new(z.X * k ^ 0.6, z.Y * k, z.Z * k ^ 0.6) d.CFrame = d.CFrame * R.CFrame.new(0, z.Y * (k - 1) / 2, 0) end
				end end
				if (more.flame or 0) > 0 then kit:light(cf * R.CFrame.new(0.2 * f.S, 1.1 * f.S, 0.3 * f.S), { color = "#ffb060", brightness = 1.4 * math.min(2, more.flame), range = 3 * f.S }) end
			end
		end
		local asp = tonumber(env.ASPECT) or 16 / 9
		local cf, fov = P2.camera(f, s, at, asp)
		local w, sc = P2.wand(f, cf, s, at, 1)
		kit:prop(env.WAND or "wand_f_fine", w, nil, sc)
		kit:light(R.CFrame.new(P2.tip(w, sc)), { color = "#ffe2b0", brightness = if s.state == "draw" then 1.6 else 0.3, range = 1.6 * f.S })
		for _, l in P2.LIGHTS do kit:light(R.CFrame.new(f.desk + l[1] * f.S), { color = l[2], brightness = l[3], range = l[4] * f.S }) end
		for _, c in kit.model:GetChildren() do c.Parent = m end
		local t = cf.Position + cf.LookVector * 10
		fs.writeFile("build/bench_pose.txt", string.format("%.3f %.3f,%.3f,%.3f %.3f,%.3f,%.3f", fov, cf.X, cf.Y, cf.Z, t.X, t.Y, t.Z))
		return m
	end
	if q[1] == "heart" then -- "heart,feather,4": the living core, 4 seconds in, by a hand that listens
		m = require("./CoreBench")(Kit)
		local Sim = require("../src/client/UI/HeartSim")
		local P2 = luau.load(fs.readFile("src/shared/HeartRig.luau"), { debugName = "HeartRig", environment = { CFrame = R.CFrame, Vector3 = R.Vector3 } })()
		local s, late, clock = Sim.new({ core = q[2], tier = 1, seed = 5 }), {}, 0
		while s.t < tonumber(q[3]) and not s.done do
			table.insert(late, s.fear < 0.32)
			s:step(1 / 60, { push = if #late > 15 and table.remove(late, 1) then 1 else 0 })
			clock += 1 / 60
		end
		for _, n in P2.AWAY do local g = m:FindFirstChild(n, true) if g then for _, d in g:GetDescendants() do if d:IsA("BasePart") then d.Transparency = 1 end end end end
		local f = P2.frames(m)
		local kit = Kit.new("Living", 1)
		kit:group("Alive", function() kit:prop(P2.MODEL[s.kind], R.CFrame.new(), nil, 1) end)
		local bits = {}
		for _, d in kit.model.Alive:GetDescendants() do if d:IsA("BasePart") then table.insert(bits, { part = d, pos = d.CFrame.Position, size = d.Size }) end end
		P2.place(bits, P2.core(f, s, clock), f.S, P2.fold(s))
		for _, l in P2.LIGHTS do kit:light(R.CFrame.new(f.mouth.Position + l[1] * f.S), { color = l[2], brightness = l[3], range = l[4] * f.S }) end
		kit:prop(env.WAND or "wand_f_fine", f.stand, nil, f.S)
		local at, b, r = P2.glow(f, s)
		kit:light(at, { color = "#ffd9a0", brightness = b, range = r })
		for _, c in kit.model:GetChildren() do c.Parent = m end
		print("heart", s.t, s.depth, s.fear)
		local cf, fov = P2.camera(f, s, clock, tonumber(env.ASPECT) or 16 / 9)
		local t = cf.Position + cf.LookVector * 10
		fs.writeFile("build/bench_pose.txt", string.format("%.3f %.3f,%.3f,%.3f %.3f,%.3f,%.3f", fov, cf.X, cf.Y, cf.Z, t.X, t.Y, t.Z))
		return m
	end
	if q[1] == "shave" then -- "shave,14": the new carving, 14 seconds in, by a careful hand. "shave,99": done
		local Sim, Carve = require("../src/client/UI/ShaveSim"), require("../src/client/UI/CarveSim")
		local wood = env.WOOD or "ash"
		local folder, n = R.Instance.new("Folder"), 3
		folder.Parent = m
		local rig = src.bind(m, { folder = folder, color = Kit.hex(Items.materials[wood].color), step = tonumber(env.TIER), shave = true, random = { NextNumber = function() n = (n * 48271) % 2147483647 return n / 2147483647 end } })
		local s = Sim.new({ wood = wood, tier = 2, seed = 4, profile = Carve.profile(require("../src/shared/WandOutline")[env.WAND or "wand_f_fine"], 4) })
		local back, goal = true, 0.97
		while s.t < tonumber(q[2]) and not s.done do
			if s.x >= goal - 0.02 then back = false elseif s.x < 0.03 then
				back, goal = true, 0
				for i = 64, 1, -1 do if s.cut[i] - s.want[i] > 0.06 then goal = math.min(0.97, i / 64 + 0.05) break end end
			end
			s:step(1 / 60, { move = if s.ready then 0 elseif back then 1 elseif s.near > 0.1 then -0.55 else -1 })
			rig:draw(s, 1 / 60, function(ps, cfs) for i, p in ps do p.CFrame = cfs[i] end end)
		end
		if s.done then for i = 1, 70 do rig.finish = i / 60 rig:draw(s, 1 / 60, function(ps, cfs) for j, p in ps do p.CFrame = cfs[j] end end) end end
		print("shave", s.t, s.pulls, s:score())
		do
			local at, k = rig:sample()
			local kit = Kit.new("Sample", 1)
			kit:prop(env.WAND or "wand_f_fine", at, nil, k)
			for _, c in kit.model:GetChildren() do c.Parent = m end
		end
		local cf, fov = rig:camera(s, tonumber(env.ASPECT) or 16 / 9)
		local t = cf.Position + cf.LookVector * 10
		fs.writeFile("build/bench_pose.txt", string.format("%.3f %.3f,%.3f,%.3f %.3f,%.3f,%.3f", fov, cf.X, cf.Y, cf.Z, t.X, t.Y, t.Z))
		return m
	end
	if q[1] == "split" then -- "split,3": the morning log after three good blows; "split,0" the axe hanging; "split,9" the lengths on the stump
		local Sim = require("../src/shared/SplitSim")
		local rs = luau.load(fs.readFile("src/shared/SplitRig.luau"), { debugName = "SplitRig", environment = { CFrame = R.CFrame, Vector3 = R.Vector3, Color3 = R.Color3, Enum = R.Enum, Instance = R.Instance } })()
		local folder, n = R.Instance.new("Folder"), 3
		folder.Parent = m
		local rig = rs.bind(m, { folder = folder, step = tonumber(env.TIER), random = { NextNumber = function() n = (n * 48271) % 2147483647 return n / 2147483647 end } })
		local s, late = Sim.new(4), 0
		for _ = 1, 3000 do
			if s.state == "aim" and #s.blows < tonumber(q[2]) and math.abs(s.aim - s.crack) < 0.012 then s:press() end
			for _, e in s:step(1 / 60) do if e.kind == "blow" then rig:blow(e.q) elseif e.kind == "split" then s.n = e.n end end
			rig:draw(s, 1 / 60, function(ps, cfs) for i, p in ps do p.CFrame = cfs[i] end end)
			if s.done or #s.blows >= tonumber(q[2]) and (s.state == "stuck" or #s.blows == 0) then late += 1 end
			if late > (if s.done then 60 elseif #s.blows == 0 then 40 else 8) then break end
		end
		local cf, fov = rig:camera(tonumber(env.ASPECT) or 16 / 9)
		local t = cf.Position + cf.LookVector * 10
		fs.writeFile("build/bench_pose.txt", string.format("%.3f %.3f,%.3f,%.3f %.3f,%.3f,%.3f", fov, cf.X, cf.Y, cf.Z, t.X, t.Y, t.Z))
		return m
	end
	local id, stop, mode = q[1], tonumber(q[2]), q[3] or "good"
	local folder = R.Instance.new("Folder")
	folder.Parent = m
	local mat = Items.materials[id]
	local n = 3
	local rnd = { NextNumber = function() n = (n * 48271) % 2147483647 return n / 2147483647 end }
	local rig = src.bind(m, { folder = folder, color = Kit.hex(mat.color), step = tonumber(env.TIER), random = rnd })
	local sim = Carve.new({ wood = id, tier = mat.tier, seed = tonumber(env.SEED) or 7 })
	local function move(ps, cfs) for i, p in ps do p.CFrame = cfs[i] end end
	local function draw(dt) rig:draw(sim, dt, move) end
	if mode == "chalk" then -- "oak,0.6,chalk,wand_f_fine": how far the outline has got
		local o = require("../src/shared/WandOutline")[q[4] or "wand_f_fine"]
		rig.wide = 1
		rig:chalk(o, stop)
		stop = -1
	elseif mode == "slips" then stop = 1 rig.demo = true end
	draw(0)
	local want = function() return sim:line(math.min(1, sim.x)) end
	while not sim.done and sim.x < math.min(stop, 1.01) do
		local d = if mode == "deep" and sim.x > stop - 0.2 then -0.2 elseif mode == "shallow" then 0.16 elseif mode == "snap" then -0.3 else 0
		for _, e in sim:step(1 / 60, { target = want() + d }) do
			if e.kind == "crack" then rig:crack(sim.x) elseif e.kind == "bolt" then rig:bolt() if sim.x > stop - 0.2 then stop = sim.x end end
		end
		draw(1 / 60)
	end
	if rig.demo then rig:slip("gouge", 0.42) rig:slip("chatter", 0.6) rig:slip("crack", 0.74) end
	if mode == "end" or mode == "snap" or mode == "slips" then
		if sim.broken then rig.snapped = sim.x end
		for i = 1, 80 do rig.finish = i / 60 draw(1 / 60) end
	end
	local a = tonumber(env.ASPECT) or 16 / 9
	if env.FAR then -- step back: the whole horse
		local cf = rig:camera(sim, a)
		rig.camera = function() return cf * R.CFrame.new(-2, 2.5, 11), 44 end
	end
	local cf, fov = rig:camera(sim, a)
	local t = cf.Position + cf.LookVector * 10
	fs.writeFile("build/bench_pose.txt", string.format("%.3f %.3f,%.3f,%.3f %.3f,%.3f,%.3f", fov, cf.X, cf.Y, cf.Z, t.X, t.Y, t.Z))
	return m
end
