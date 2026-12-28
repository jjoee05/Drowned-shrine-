--!nocheck
-- lune run tools/tests/away_shave [rules]: the new carving. Its rules with every pattern and every kind of hand, then the real panel over the real horse on pad, keys, mouse and finger. Owner: bench.
local process = require("@lune/process")
local Sim, Carve, Outline = require("../../src/client/UI/ShaveSim"), require("../../src/client/UI/CarveSim"), require("../../src/shared/WandOutline")
local fails = 0
local function check(ok, msg) if not ok then fails += 1 if fails < 14 then print("FAIL " .. msg) end end end
local WOODS = { "twig", "ash", "oak", "yew", "ghostwood" }
-- hands: each gets the sim and gives an input
local hands = {
	careful = function() -- looks where there is most wood left, draws from there, slows for the eyes
		local mode, goal = "back", 0.97
		return function(s)
			if mode == "back" then
				if s.ready then return { move = 0 } end
				if s.x >= goal - 0.02 then mode = "pull" else return { move = 1 } end
			end
			if s.x < 0.02 or (s.x < 0.9 and s:line(s.x) > s.edge - 0.02 and (function() for i = 1, math.floor(s.x * 64) do if s.cut[i] - s.want[i] > 0.06 then return false end end return true end)()) then
				mode = "back"
				goal = 0
				for i = 64, 1, -1 do if s.cut[i] - s.want[i] > 0.06 then goal = math.min(0.97, i / 64 + 0.05) break end end
				return { move = 1 }
			end
			return { move = if s.near > 0.1 then -0.55 else -1 }
		end
	end,
	plain = function() -- a child on a sofa: all the way left, all the way right, full stick, until it says it is done
		local way = 1
		return function(s)
			if s.ready then return { move = 0 } end
			if s.x > 0.94 then way = -1 elseif s.x < 0.03 then way = 1 end
			return { move = way }
		end
	end,
	forever = function() -- never stops, whatever the wood says
		local way = 1
		return function(s)
			if s.x > 0.94 then way = -1 elseif s.x < 0.03 then way = 1 end
			return { move = way }
		end
	end,
	scrub = function() -- jiggles in the middle
		return function(s) return { move = if s.t * 3 % 1 < 0.5 then -1 else 0.42 } end
	end,
	finger = function() -- a thumb: strokes, with gaps
		return function(s)
			if s.ready then return { at = s.x, down = false } end
			local k = s.t % 1.9
			return if k < 1.55 then { at = 0.98 - k / 1.55 * 0.98, down = true } else { at = 0.98, down = false }
		end
	end,
	asleep = function() return function() return { move = 0 } end end,
}
for name, make in hands do
	local sum, n, low, time, pulls, tears = 0, 0, 1, 0, 0, 0
	for model, o in Outline do
		for _, wood in WOODS do
			local s, hand = Sim.new({ wood = wood, tier = 3, seed = n + 1, profile = Carve.profile(o, n + 1) }), make()
			while not s.done do s:step(1 / 60, hand(s)) end
			local q = s:score()
			check(q == q and q >= 0 and q <= 1, name .. ": score " .. tostring(q))
			for i = 1, 64 do check(s.cut[i] >= 0.07 and s.cut[i] <= 1, "a radius of " .. tostring(s.cut[i])) end
			for _, e in s:slips() do check(e.x >= 0 and e.x <= 1, "slip off the wand") end
			sum += q n += 1 low = math.min(low, q) time += s.t pulls += s.pulls tears += #s.tears
		end
	end
	local a = { score = sum / n, low = low, time = time / n, pulls = pulls / n, tears = tears / n }
	print(string.format("%-8s score %.2f (worst %.2f)  %.0f s  %.0f pulls  %.1f tears", name, a.score, a.low, a.time, a.pulls, a.tears))
	hands[name] = a
end
check(hands.careful.score > 0.93 and hands.careful.time < 45, "care should pay, and not take all day")
check(hands.plain.score > 0.7 and hands.plain.time < 45, "somebody who just pulls should get a decent wand")
check(hands.finger.score > 0.65, "a thumb should do")
check(hands.careful.score > hands.plain.score + 0.05, "care should pay more than not caring")
check(hands.forever.score < 0.55, "never stopping should make it thin")
check(hands.scrub.score < 0.6, "jiggling should not make a wand")
check(hands.asleep.score < 0.35, "doing nothing should not make a wand")
if process.args[1] == "rules" then print(if fails == 0 then "rules: all good" else fails .. " FAILED") return end
-- the real panel over the real horse
local fs, luau, R = require("@lune/fs"), require("@lune/luau"), require("@lune/roblox")
local Stub, scenes = require("../uishot/stub"), require("../uishot/scenes")
local Rig = luau.load(fs.readFile("src/shared/BenchRig.luau"), { debugName = "BenchRig", environment = { CFrame = R.CFrame, Vector3 = R.Vector3, Color3 = R.Color3, Enum = R.Enum, Instance = R.Instance } })()
local map = require("../../world/Bench")(require("../../world/lib/Kit"))
local function photo() local t = {} for _, d in map:GetDescendants() do if d:IsA("BasePart") then t[d] = { d.CFrame, d.Size, d.Color, d.Transparency } end end return t end
local first = photo()
local function run(o)
	local W = Stub.new({ w = o.w or 1920, h = o.h or 1080, device = o.device })
	local moved, bound, bin, n = 0, nil, R.Instance.new("Folder"), 5
	W.mods["src/shared/BenchRig"] = { bind = function(m, q)
		check(q.shave == true, "the old bench was asked for")
		q.folder, q.random = bin, { NextNumber = function() n = (n * 48271) % 2147483647 return n / 2147483647 end }
		bound = Rig.bind(m, q)
		return bound
	end }
	local ws = W.env.workspace
	local look = ws.FindFirstChild or function() return nil end
	ws._ch, ws._e = {}, {}
	rawset(ws, "FindFirstChild", function(_, k, ...) if k == "Bench" then return if o.none then nil else map end return look(ws, k, ...) end)
	rawset(ws, "BulkMoveTo", function(_, ps, cfs) moved += #ps for i, q in ps do if cfs[i].X ~= cfs[i].X then error("NaN CFrame on " .. q.Name) end q.CFrame = cfs[i] end end)
	local make = W.env.Instance.new
	W.env.Instance.new = function(c, ...) local i = make(c, ...) if c == "ParticleEmitter" then rawset(i, "Emit", function() end) end return i end
	local view = W.require("src/client/UI/ShaveView")
	W.mods["src/client/UI/ShaveView"] = function(a, q, k) q.pattern, q.stage = o.pattern or "twig", o.stage or 1 return view(a, q, k) end
	W.spawn(function()
		W.UI = scenes.boot(W, { phase = "Dawn", stage = o.stage or 1, players = { ["1"] = { name = "Jo", coat = 1, ready = false, hp = 100, maxHp = 100, where = "Shop" } }, upgrades = {} })
		W.fire("CraftBegin", { jobId = "j1", wood = o.wood or "ash", core = "feather", design = { rune = "leaf", handle = "cord", length = 11 }, steps = { "carve" } })
	end)
	local t, score, V, way, off = 0, nil, nil, 1, 0
	while t < 60 do
		local P = W.panel()
		local d = P and W.UI.current == "Bench" and P.debug()
		W.move = W.v2(0, 0)
		if d and d.running and d.V and d.V.debugSim and d.V.debugSim.cut then
			V = d.V
			local s = V.debugSim
			if o.device == "touch" or o.mouse then
				-- strokes along the wood in the picture
				local k = t % 1.8
				local going = k < 1.5 and not s.ready
				local x, y = V.debugPx(bound:tip(0.98 - math.min(1, k / 1.5) * 0.96, 0.5))
				if not V.wrapped then V.real = V.pointer end
				if going then
					local got = V.real(x, y, true, false)
					off = math.max(off, math.abs(got.at - (0.98 - math.min(1, k / 1.5) * 0.96)))
				end
				if not V.wrapped then
					V.wrapped = true
					V.pointer = function(_, _, _, m) return V.real(V.px or 0, 0, V.dn, m) end
				end
				V.px, V.dn = x, going
				if t % 1.8 < 0.02 then W.pointer(700, 500, "down", if o.device == "touch" then R.Enum.UserInputType.Touch else nil) end
			else
				if s.ready then way = 0 elseif s.x > 0.94 then way = -1 elseif s.x < 0.03 then way = 1 end
				W.move = if o.down then W.v2(0, way) else W.v2(way, 0)
			end
		end
		W.step(1 / 60)
		t += 1 / 60
		if P and P.scores and P.scores.carve and not score then score = P.scores.carve end
		if d and d.over then break end
	end
	for _ = 1, 60 do W.step(1 / 60) end
	local tag = o.device .. (if o.down then " stick down" elseif o.mouse then " mouse" else "") .. " stage " .. (o.stage or 1) .. " " .. (o.wood or "ash")
	check(#W.errors == 0, tag .. ": " .. table.concat(W.errors, " | "))
	if o.none then check(score ~= nil or V == nil, tag .. ": stuck without a stage") return end
	check(score and score > 0.6, tag .. ": score " .. tostring(score))
	check(V and math.abs((score or 0) - V.debugSim:score()) < 0.002, tag .. ": the panel got another score")
	check(moved > 3000, tag .. ": nothing moved")
	check(off < 0.01, tag .. ": finger and knife disagree by " .. off)
	local res = V and V.result()
	check(res and #res.shape == 64 and #res.slips <= 6, tag .. ": the result")
	print(string.format("%-34s %.0f s, score %.2f", tag, t, score or -1))
end
for _, o in { { device = "gamepad" }, { device = "gamepad", down = true }, { device = "keyboard" }, { device = "touch", w = 1180, h = 546 }, { device = "gamepad", stage = 2, wood = "oak", pattern = "acorn" }, { device = "gamepad", stage = 4, wood = "yew" }, { device = "gamepad", stage = 6, wood = "ghostwood" } } do run(o) end
run({ device = "gamepad", none = true })
for d, was in first do
	if (d.CFrame.Position - was[1].Position).Magnitude > 1e-3 or (d.Size - was[2]).Magnitude > 1e-3 or d.Color ~= was[3] or math.abs(d.Transparency - was[4]) > 1e-3 then check(false, "not put back: " .. d:GetFullName()) break end
end
print(if fails == 0 then "away_shave: all good" else "away_shave: " .. fails .. " FAILED")
if fails > 0 then process.exit(1) end
