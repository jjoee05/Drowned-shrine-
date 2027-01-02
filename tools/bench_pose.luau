--!nocheck
-- A picture of any moment of a real carve on the live bench. Owner: bench. Not a map: tools/bench_pose.sh copies it into world/ for one build and takes it out again.
-- POSE = "wood,progress[,mode]"  mode: good (default), deep (digs in until it cracks), shallow, end, snap. ASPECT, STEP as wanted. Prints the camera for tools/render.mjs.
return function(Kit)
	local fs, luau, env = require("@lune/fs"), require("@lune/luau"), require("@lune/process").env
	local R = Kit.roblox
	local m = require("./" .. (env.PLACE or "Bench"))(Kit)
	local src = luau.load(fs.readFile("src/shared/BenchRig.luau"), { debugName = "BenchRig", environment = { CFrame = R.CFrame, Vector3 = R.Vector3, Color3 = R.Color3, Enum = R.Enum, Instance = R.Instance } })()
	local Carve, Items = require("../src/client/UI/CarveSim"), require("../src/shared/Items")
	local q = string.split(env.POSE or "oak,0.5", ",")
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
