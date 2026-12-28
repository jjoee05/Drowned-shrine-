--!nocheck
-- lune run tools/tests/away_heart [rules] : the living core. Rules with every core and every kind of hand, then the real panel over the real desk on pad, keys and finger. Owner: bench.
local process = require("@lune/process")
local Sim, Items = require("../../src/client/UI/HeartSim"), require("../../src/shared/Items")
local fails = 0
local function check(ok, msg) if not ok then fails += 1 if fails < 14 then print("FAIL " .. msg) end end end
local cores = {}
for id, m in Items.materials do if m.kind == "core" then table.insert(cores, id) end end
table.sort(cores)
local hands = {
	listens = function() -- stops a quarter of a second after it feels the heart go
		local late = {}
		return function(s) table.insert(late, s.fear < 0.32) return if #late > 15 and table.remove(late, 1) then 1 else 0 end
	end,
	slowly = function() local late = {} return function(s) table.insert(late, s.fear < 0.32) return if #late > 27 and table.remove(late, 1) then 1 else 0 end end, -- half a second late
	forces = function() return function() return 1 end end,
	taps = function() return function(s) return if s.t * 2 % 1 < 0.5 then 1 else 0 end end,
	asleep = function() return function() return 0 end end,
}
local R = {}
for name, make in hands do
	local q, t, j, n, low, worst = 0, 0, 0, 0, 1, ""
	for _, id in cores do for seed = 1, 6 do
		local s, hand = Sim.new({ core = id, tier = Items.materials[id].tier, seed = seed * 13 }), make()
		while not s.done do s:step(1 / 60, { push = hand(s) }) check(s.depth >= 0 and s.depth <= 1 and s.fear >= 0 and s.fear <= 1.001, name .. ": out of range") end
		local v = s:score()
		q += v t += s.t j += s.jumps n += 1
		if v < low then low, worst = v, id end
	end end
	R[name] = { q = q / n, t = t / n }
	print(string.format("%-8s score %.2f (worst %.2f %s)  %.0f s  %.1f jumps", name, q / n, low, worst, t / n, j / n))
end
check(R.listens.q > 0.93 and R.listens.t < 26, "listening should pay")
check(R.slowly.q > 0.65, "half a second late should still do")
check(R.forces.q < 0.55, "forcing it should cost")
check(R.taps.q < R.listens.q - 0.1, "tapping should not beat listening")
check(R.asleep.q < 0.05, "doing nothing should do nothing")
if process.args[1] == "rules" then print(if fails == 0 then "rules: all good" else fails .. " FAILED") return end
-- the real panel over the real desk
local fs, luau, Rb = require("@lune/fs"), require("@lune/luau"), require("@lune/roblox")
local Stub, scenes = require("../uishot/stub"), require("../uishot/scenes")
local Places = luau.load(fs.readFile("src/shared/HeartRig.luau"), { debugName = "HeartRig", environment = { CFrame = Rb.CFrame, Vector3 = Rb.Vector3 } })()
local map = require("../../world/CoreBench")(require("../../world/lib/Kit"))
local first = {}
for _, d in map:GetDescendants() do if d:IsA("BasePart") then first[d] = { d.CFrame, d.Size, d.Color, d.Transparency } end end
local function run(o)
	local W = Stub.new({ w = o.w or 1920, h = o.h or 1080, device = o.device })
	local placed, widest, low = 0, 0, 1
	W.mods["src/shared/HeartRig"] = setmetatable({ place = function(parts, cf, scale, fold)
		check(cf.X == cf.X and fold.Z == fold.Z and scale == 4, "NaN place")
		check(#parts > 0, "no parts")
		check((cf.Position - Places.frames(map).mouth.Position).Magnitude < 4, "it is not at the cup")
		placed += 1
		low = math.min(low, fold.Z)
		Places.place(parts, cf, scale, fold)
	end }, { __index = Places })
	local ws = W.env.workspace
	local look = ws.FindFirstChild or function() return nil end
	ws._ch, ws._e = {}, {}
	rawset(ws, "FindFirstChild", function(_, k, ...) if k == "CoreBench" then return if o.none then nil else map end return look(ws, k, ...) end)
	rawset(ws, "BulkMoveTo", function(_, ps, cfs) for i, q in ps do q.CFrame = cfs[i] end end)
	local make = W.env.Instance.new
	W.env.Instance.new = function(c, ...) local i = make(c, ...) if c == "ParticleEmitter" then rawset(i, "Emit", function() end) end return i end
	W.spawn(function()
		W.UI = scenes.boot(W, { phase = "Dawn", stage = o.stage or 1, players = { ["1"] = { name = "Jo", coat = 1, ready = false, hp = 100, maxHp = 100, where = "Shop" } }, upgrades = {} })
		W.fire("CraftBegin", { jobId = "j1", wood = o.wood or "ash", core = o.core or "feather", design = { rune = "leaf", handle = "cord", length = 11 }, steps = { "core" } })
	end)
	local t, score, V, late, was, rum = 0, nil, nil, {}, false, 0
	while t < 60 do
		local P = W.panel()
		local d = P and W.UI.current == "Bench" and P.debug()
		W.move = W.v2(0, 0)
		if d and d.running and d.V and d.V.debugSim and d.V.debugSim.fear then
			V = d.V
			local s = V.debugSim
			table.insert(late, s.fear < 0.32)
			local go = #late > 15 and table.remove(late, 1)
			if o.device == "touch" or o.mouse then
				if go ~= was then W.pointer(o.w and o.w / 2 or 900, o.h and o.h / 2 or 500, if go then "down" else "up", if o.device == "touch" then Rb.Enum.UserInputType.Touch else nil) was = go end
			else
				W.move = W.v2(0, if go then -1 else 0)
			end
		end
		W.step(1 / 60)
		t += 1 / 60
		if P and P.scores and P.scores.core and not score then score = P.scores.core end
		if d and d.over then break end
	end
	for _ = 1, 60 do W.step(1 / 60) end
	local tag = o.device .. (if o.mouse then " mouse" else "") .. " " .. (o.core or "feather") .. (if o.none then " no desk" else "")
	check(#W.errors == 0, tag .. ": " .. table.concat(W.errors, " | "))
	if o.none then check(V == nil, tag .. ": the new one ran without a desk") return end
	check(score and score > 0.8, tag .. ": score " .. tostring(score))
	check(V and math.abs((score or 0) - V.debugSim:score()) < 0.002, tag .. ": the panel got another score")
	check(placed > 300 and low < 0.01, tag .. ": it did not go in")
	print(string.format("%-28s %.0f s, score %.2f", tag, t, score or -1))
end
run({ device = "gamepad" })
run({ device = "keyboard" })
run({ device = "touch", w = 1180, h = 546 })
run({ device = "keyboard", mouse = true })
for _, id in cores do run({ device = "gamepad", core = id, wood = "yew", stage = 3 }) end
run({ device = "gamepad", none = true })
for d, w in first do
	if (d.CFrame.Position - w[1].Position).Magnitude > 1e-3 or (d.Size - w[2]).Magnitude > 1e-3 or math.abs(d.Transparency - w[4]) > 1e-3 then check(false, "not put back: " .. d:GetFullName()) break end
end
print(if fails == 0 then "away_heart: all good" else "away_heart: " .. fails .. " FAILED")
if fails > 0 then process.exit(1) end
