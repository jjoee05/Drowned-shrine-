--!nocheck
-- lune run tools/tests/away_benchcarve : the real Bench panel with BenchCarve in the CARVE step, played by a bot in the UI stub over the real map and the real BenchRig. Owner: bench.
-- Checks: every wood, pad, keys and touch; the score is CarveSim's own; a finger on the chisel asks for the radius it is on; chalk, wood and chisel agree in the picture; kindling; no bench -> CarveView; everything put back.
local fs, luau, R, process = require("@lune/fs"), require("@lune/luau"), require("@lune/roblox"), require("@lune/process")
local Stub, scenes = require("../uishot/stub"), require("../uishot/scenes")
local fails = 0
local function check(ok, msg) if not ok then fails += 1 print("FAIL " .. msg) end end
local Rig = luau.load(fs.readFile("src/shared/BenchRig.luau"), { debugName = "BenchRig", environment = { CFrame = R.CFrame, Vector3 = R.Vector3, Color3 = R.Color3, Enum = R.Enum, Instance = R.Instance } })()
local map = require("../../world/Bench")(require("../../world/lib/Kit"))
local bin = R.Instance.new("Folder")
local function photo()
	local t = {}
	for _, d in map:GetDescendants() do if d:IsA("BasePart") then t[d] = { d.CFrame, d.Size, d.Color, d.Transparency, d.Material } end end
	return t
end
local first = photo()
local n = 5
local rnd = { NextNumber = function() n = (n * 48271) % 2147483647 return n / 2147483647 end }
local function run(o)
	local W = Stub.new({ w = o.w or 1920, h = o.h or 1080, device = o.device or "gamepad" })
	local moved, bound = 0, nil
	W.mods["src/shared/BenchRig"] = { bind = function(m, q)
		q.folder, q.random = bin, rnd
		bound = Rig.bind(m, q)
		return bound
	end }
	-- the stub's workspace, with the real map in it and a BulkMoveTo that really moves
	local ws = W.env.workspace
	local look0 = ws.FindFirstChild or function() return nil end
	ws._ch, ws._e = {}, {} -- a plain table in the stub: enough of an Instance to be a parent
	local extra = {
		FindFirstChild = function(_, k, ...) if k == "Bench" then return if o.none then nil else map end return look0(ws, k, ...) end,
		BulkMoveTo = function(_, ps, cfs)
			moved += #ps
			for i, q in ps do
				local c = cfs[i]
				if c.X ~= c.X then error("NaN CFrame on " .. q.Name) end
				q.CFrame = c
			end
		end,
	}
	for k, v in extra do rawset(ws, k, v) end
	local make = W.env.Instance.new
	W.env.Instance.new = function(c, ...)
		local i = make(c, ...)
		if c == "ParticleEmitter" then rawset(i, "Emit", function() end) end -- the stub has none
		return i
	end
	local view = W.require("src/client/UI/BenchCarve")
	W.mods["src/client/UI/CarveView"] = if o.pattern or o.stage then function(a, q, k) q.pattern, q.stage = o.pattern, o.stage return view(a, q, k) end else view
	W.mods["src/client/UI/BenchCarve"] = W.mods["src/client/UI/CarveView"] -- the panel asks for it by its own name since the demo branch
	W.spawn(function()
		W.UI = scenes.boot(W, { phase = "Dawn", players = { ["1"] = { name = "Jo", coat = 1, ready = false, hp = 100, maxHp = 100, where = "Shop" } }, upgrades = {} })
		W.fire("CraftBegin", { jobId = "j1", wood = o.wood or "oak", core = "feather", design = { rune = "leaf", handle = "cord", length = 11 }, steps = { "carve" } })
	end)
	local t, score, simScore, worst, V = 0, nil, nil, 0, nil
	while t < (o.limit or 40) do
		local P = W.panel()
		local d = P and W.UI.current == "Bench" and P.debug()
		W.move = W.v2(0, 0)
		if d and d.running and d.V then
			V = d.V
			local s = V.debugSim or V.sim
			local want = s:line(math.min(1, s.x + 0.012)) + (o.dig or 0)
			W.move = W.v2(0, math.clamp((want - s.edge) * 14, -1, 1))
			if V.debugPx and not s.done then
				-- a finger laid on the chisel's edge must ask for the radius the chisel already has
				local x, y = V.debugPx(bound:tip(s.x, s.edge))
				worst = math.max(worst, math.abs(V.pointer(x, y).target - s.edge))
			end
			if s.done and not simScore then simScore = s:score() end
		end
		W.step(1 / 60)
		t += 1 / 60
		if P and P.scores and P.scores.carve and not score then score = P.scores.carve end
		if d and d.over then break end
	end
	for _ = 1, 60 do W.step(1 / 60) end
	local tag = (o.device or "gamepad") .. " " .. (o.wood or "oak")
	check(#W.errors == 0, tag .. ": " .. table.concat(W.errors, " | "))
	return { score = score, sim = simScore, moved = moved, bound = bound ~= nil, worst = worst, t = t, rig = bound, V = V }
end
for _, wood in { "twig", "ash", "oak", "birch", "willow", "heartwood", "yew", "stormpine", "emberwood", "ghostwood" } do
	local r = run({ wood = wood })
	check(r.bound and r.moved > 1000, wood .. ": the lathe never moved")
	check(r.score and r.sim and math.abs(r.score - r.sim) < 0.002, wood .. ": the panel got another score than CarveSim gave")
	check(r.score and r.score > 0.6, wood .. ": a good bot scores " .. tostring(r.score))
	check(r.worst < 0.002, wood .. ": finger and chisel disagree by " .. r.worst)
	print(string.format("%-10s %.1f s, score %.2f", wood, r.t, r.score or -1))
end
check(run({ device = "keyboard" }).score ~= nil, "keyboard: never scored")
check(run({ device = "touch", w = 1180, h = 820, limit = 25 }).bound, "touch: never opened")
do
	local r = run({ dig = -0.4 })
	check(r.rig and r.rig.snapped ~= nil, "digging in should make kindling")
	check(r.score and r.score <= 0.12, "kindling scored " .. tostring(r.score))
end
do
	local r = run({ none = true })
	check(not r.bound and r.score ~= nil, "without a bench CarveView should take over")
end
do -- slips: a clean hand leaves none worth speaking of, a heavy one gouges, a nervous one chatters; and they are what CraftChain wants
	local Slips, Carve = require("../../src/client/UI/CarveSlips"), require("../../src/client/UI/CarveSim")
	local okc, Chain = pcall(require, "../../src/shared/CraftChain")
	local function hand(fn)
		local s, w = Carve.new({ wood = "ash", tier = 2, seed = 3 }), Slips.new()
		while not s.done do w:step(s, 1 / 60, s:step(1 / 60, fn(s))) end
		local c = { gouge = 0, crack = 0, chatter = 0 }
		for _, q in w.list do
			c[q.kind] += 1
			check(q.x >= 0 and q.x <= 1, "slip off the wand")
		end
		check(#w.list <= Slips.MOST, "too many slips")
		check(c.crack == math.min(#s.cracks, Slips.MOST) or #s.cracks > 1, "cracks lost")
		if okc then
			local work = Chain.result(Chain.new({ pattern = "acorn", wood = "ash", core = "feather", rune = "none" }), "carve", { score = s:score(), slips = w.list })
			check(#work.carry.thin == c.gouge + c.crack and work.scores.carve == s:score(), "CraftChain got something else")
		end
		return c
	end
	local clean = hand(function(s) return { target = s:line(math.min(1, s.x + 0.01)) } end)
	check(clean.gouge + clean.crack + clean.chatter == 0, "a clean hand slipped")
	local heavy = hand(function(s) return { target = s:line(math.min(1, s.x)) - (if s.x > 0.4 and s.x < 0.47 then 0.3 else 0) } end)
	check(heavy.gouge >= 1, "digging in left no gouge")
	local shaky = hand(function(s) return { y = if s.t * 6 % 1 < 0.5 then 1 else -1 } end)
	check(shaky.chatter >= 1, "a shaking hand left no chatter")
	print("slips: chain " .. (if okc then "checked" else "not on this branch"))
end
for stage = 1, 4 do -- the shop as it grows: horse, lathe, rack, lamp
	local r = run({ wood = if stage == 1 then "twig" else "oak", stage = stage, pattern = "twig" })
	check(r.rig and (r.rig.horse == true) == (stage == 1), "stage " .. stage .. ": wrong place to carve")
	check(r.score and math.abs(r.score - r.sim) < 0.002 and r.score > 0.6 and r.worst < 0.002, "stage " .. stage .. ": score " .. tostring(r.score) .. ", finger off by " .. r.worst)
end
do -- with a pattern the outline comes first, and nothing is lost by it
	local r = run({ pattern = "acorn" })
	check(r.score and math.abs(r.score - r.sim) < 0.002 and r.score > 0.6, "pattern: score " .. tostring(r.score))
	check(r.V and r.V.result and r.V.result().score == r.sim, "pattern: V.result")
	-- every pattern in every wood that holds it can be cut well, by hand speed alone
	local Carve, Items, Outline = require("../../src/client/UI/CarveSim"), require("../../src/shared/Items"), require("../../src/shared/WandOutline")
	local lowest, which, many = 1, "", 0
	for model, o in Outline do
		local f = Carve.profile(o)
		for _, wood in { "twig", "ash", "oak", "yew", "ghostwood" } do
			local s = Carve.new({ wood = wood, tier = 3, seed = 5, profile = f })
			for _, x in { 0, 0.3, 0.77, 1 } do local y = s:shape(x) check(y == y and y >= 0.13 and y <= 0.86, model .. ": radius " .. y) end
			while not s.done do s:step(1 / 60, { y = math.clamp((s:line(math.min(1, s.x + 0.012)) - s.edge) * 14, -1, 1) }) end
			many += 1
			if s:score() < lowest then lowest, which = s:score(), model .. " in " .. wood end
		end
	end
	print(string.format("patterns: %d cut, the hardest %s scores %.2f", many, which, lowest))
	check(lowest > 0.55, "a pattern cannot be cut")
	-- no two wands alike: every pattern against every other, and two of the same pattern
	local shapes, near, who = {}, 9, ""
	for model, o in Outline do table.insert(shapes, { model, Carve.profile(o, 11) }) table.insert(shapes, { model .. "'", Carve.profile(o, 12) }) end
	for i, a in shapes do for j = i + 1, #shapes do
		local d = 0
		for k, v in a[2] do d = math.max(d, math.abs(v - shapes[j][2][k])) end
		local same = a[1]:gsub("_fine", ""):gsub("'", "") == shapes[j][1]:gsub("_fine", ""):gsub("'", "") and a[1]:find("_fine") ~= shapes[j][1]:find("_fine") -- the plain and the close-up version of one and the same wand
		if d < near and not same then near, who = d, a[1] .. " and " .. shapes[j][1] end
	end end
	print(string.format("shapes: %d, the most alike are %s, %.2f of the blank apart", #shapes, who, near))
	check(near > 0.04, "two wands look the same")
	-- a joystick needs no delicate hand (Jamie, 28 Dec): full pushes only, 0.18 s late
	local sum, count, least = 0, 0, 1
	for model, o in Outline do for _, wood in { "twig", "oak", "yew", "emberwood", "ghostwood" } do
		local s, late = Carve.new({ wood = wood, tier = 3, seed = 5, profile = Carve.profile(o, count) }), {}
		while not s.done do
			local e = s.edge - s:line(math.min(1, s.x + 0.01))
			table.insert(late, if math.abs(e) > 0.06 then -math.sign(e) else 0)
			s:step(1 / 60, { y = if #late > 11 then table.remove(late, 1) else 0, guide = true })
		end
		sum += s:score()
		count += 1
		least = math.min(least, s:score())
	end end
	print(string.format("clumsy joystick: %.2f on average, %.2f at worst", sum / count, least))
	check(sum / count > 0.75 and least > 0.45, "the joystick is too delicate")
end
for d, was in first do
	if (d.CFrame.Position - was[1].Position).Magnitude > 1e-3 or (d.Size - was[2]).Magnitude > 1e-3 or d.Color ~= was[3] or math.abs(d.Transparency - was[4]) > 1e-3 or d.Material ~= was[5] then
		check(false, "not put back: " .. d:GetFullName())
		break
	end
end
print(if fails == 0 then "away_benchcarve: all good" else "away_benchcarve: " .. fails .. " failures")
if fails > 0 then process.exit(1) end
