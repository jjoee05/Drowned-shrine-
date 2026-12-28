--!nocheck
-- lune run tools/tests/night_whole   a real day and a real night through the whole server: make, sell, the board, The Falling Oak itself (not a stand-in), home with the wood, dawn. Owner: night.
local Mock, Bots = require("./mock"), require("./core_bots")
local Oak, WandMath = require("../../src/shared/OakCut"), require("../../src/shared/WandMath")
local roblox = require("@lune/roblox")
local V3, CF = roblox.Vector3.new, roblox.CFrame.new
local process = require("@lune/process")
local bad = 0
local function check(ok, msg) if not ok then bad += 1 print("  FAIL " .. msg) end end
for _, n in { 1, 3 } do
	local mods = Bots.missions(nil, 0.85)
	mods["src/server/Missions/oak.luau"] = nil
	local w = Mock.new({ seed = 11, modules = mods })
	w.boot()
	local Night = w.require("src/server/Night.luau")
	local jobs = Night.jobs
	Night.jobs = function() -- the only job on the board tonight
		local r = {}
		for _, j in jobs() do if j.id == "oak" then table.insert(r, j) end end
		check(#r == 1 and r[1].unlocked, "the oak is on the board")
		return r
	end
	local team = Bots.team()
	for i = 1, n do Bots.add(w, team, ({ "Ada", "Bee", "Cal" })[i], { skill = 0.8 }) end
	local D = w.require("src/server/State.luau").data
	local PlayersM = w.require("src/server/Players.luau")
	local spoke, swapped, cutBy = 0, false, 0
	for i, b in team.bots do
		local p = b.player
		local st, seam, foot, logs, cracked, loaded, uid = nil, nil, nil, {}, false, 0, p.UserId
		w.also(p, function(ev, kind, x)
			if ev == "Toast" and type(kind) == "table" and string.find(tostring(kind.text), "bites") then spoke += 1 end
			if ev ~= "MissionCue" then return end
			if kind == "oak" then st, foot, logs, cracked, loaded = Oak.new(), x.foot, {}, false, 0 st.full = x.full end
			if kind == "oak_cut" and st then Oak.unpack(st, x.s) seam = x.seam end
			if kind == "oak_crack" then cracked = true end
			if kind == "oak_logs" then for k, l in x.list do logs[k] = l end end
			if kind == "oak_lift" then logs[x.i].by = x.by end
			if kind == "oak_load" then logs[x.i].slot = x.slot loaded += 1 end
		end)
		w.spawn(function()
			while true do
				w.task.wait(0.3)
				if st and foot and D.phase == "Night" then
					local root = PlayersM.root(p)
					local a = math.pi + (i - 2) * 0.3 * (if n > 1 then 1 else 0)
					root.CFrame = CF(foot + V3(math.cos(a) * 15, 0, math.sin(a) * 15))
					w.task.wait(1.5)
					local q = 0
					while st and not cracked and D.phase == "Night" do
						q += 1
						local wand = PlayersM.wandOf(p)
						local prof = Oak.wand(wand, wand and WandMath.combat(wand))
						local ty = 4.5 + 3.6 * (0.5 + 0.5 * math.sin(q * 1.9))
						local dx, dz = math.cos(a + math.pi), math.sin(a + math.pi)
						local off = math.sin(q * 0.73) * 5
						local d = V3(dx * 12 - dz * off, ty - 4.8, dz * 12 + dx * off).Unit
						local id = if seam and Oak.exposed(st, seam) then seam else Oak.aim(st, math.cos(a) * 15, 4.8, math.sin(a) * 15, d.X, d.Y, d.Z, 40)
						if id then w.send(p, "MissionInput", "bite", { id = id, seq = q + i * 1000 }) cutBy += 1 end
						w.task.wait(1.05 / prof.rate)
					end
					root.CFrame = CF(foot + V3(0, 0, 30))
					while #logs == 0 and D.phase == "Night" and D.mission do w.task.wait(0.3) end
					w.task.wait(1.5)
					for t = 1, 40 do
						if loaded >= #logs or not D.mission then break end
						for k, l in logs do
							if not l.by and not l.slot then
								root.CFrame = CF(l.to.Position + V3(0, 3, 6))
								w.send(p, "MissionInput", "grab", { i = k })
								w.task.wait(1)
								w.send(p, "MissionInput", "load", {})
								w.task.wait(1)
							end
						end
					end
					st = nil
				end
			end
		end)
	end
	local before, nightAt, took = nil, nil, nil
	local deadline = w.now() + 60 * 60
	while w.now() < deadline and not (nightAt and D.phase == "Dawn") and #w.problems < 10 do
		w.run(0.5)
		if D.phase == "Night" and not nightAt then
			nightAt = w.now()
			before = table.clone(D.materials)
		end
	end
	took = nightAt and w.now() - nightAt or -1
	local got = {}
	for id, k in D.materials do if k > (before and before[id] or 0) then table.insert(got, id .. " +" .. k - (before[id] or 0)) end end
	table.sort(got)
	local log = (D.flags.missions or {}).oak or {}
	print(string.format("%d player(s): night took %d s, %d bites, brought home %s, best: %s", n, took, cutBy, table.concat(got, ", "), tostring(log.best)))
	check(D.phase == "Dawn", "dawn comes")
	check((D.materials.oak or 0) >= 3, "there is oak for the bench")
	check((D.materials.feather or 0) >= 1, "and a feather for a core")
	check(log.n == 1, "the job counts as done")
	check(spoke >= n, "everybody was told what their wand does")
	local learnt = w.require("src/server/Patterns.luau")
	check(learnt ~= nil, "patterns")
	for _, x in w.problems do print("  PROBLEM " .. string.sub(tostring(x), 1, 400)) end
	check(#w.problems == 0, #w.problems .. " warnings")
	-- the wood is worth having: the best wand oak can make beats the best ash can
	local function top(wood, core) return WandMath.preview({ wood = wood, core = core, rune = "none", pattern = "twig" }).maxGrade end
	check(top("oak", "feather") > top("ash", "feather"), "better wood, better wand")
end
print(if bad == 0 then "NIGHT OK" else "night FAILED " .. bad)
process.exit(if bad == 0 then 0 else 1)
