--!nocheck
-- lune run tools/tests/away_wake [rules] : the first flick. Rules with every core and every kind of hand, then the real panel over the real desk. Owner: bench.
local process = require("@lune/process")
local Sim, Items = require("../../src/client/UI/WakeSim"), require("../../src/shared/Items")
local fails = 0
local function check(ok, msg) if not ok then fails += 1 if fails < 14 then print("FAIL " .. msg) end end end
local cores = {}
for id, m in Items.materials do if m.kind == "core" then table.insert(cores, id) end end
table.sort(cores)
local function after(delay) -- lets go this long after the song begins; needs a breath between two throws
	return function() local n, rest = 0, 0 return function(s)
		if s.state == "flown" then rest, n = 0, 0 return 0 end
		if s.state == "rest" then rest += 1 return if rest > 20 then 1 else 0 end
		if s:singing() then n += 1 end
		return if n / 60 >= delay or (n > 0 and not s:singing()) then 0 else 1
	end end
end
local hands = {
	listens = after(0.25), slowly = after(0.5),
	jabs = function() local n = 0 return function() n += 1 return if n % 40 < 25 then 1 else 0 end end, -- pumps the trigger
	clings = function() return function(s) return if s.state == "rest" and s.idle < 0.3 then 0 else 1 end end,
	asleep = function() return function() return 0 end end,
}
local R = {}
for name, make in hands do
	local q, t, n, low, worst = 0, 0, 0, 1, ""
	for _, id in cores do
		local s, hand = Sim.new({ core = id }), make()
		while not s.done do s:step(1 / 60, { pull = hand(s) }) check(s.fill >= 0 and s.fill <= 1 and s.over >= 0 and s.over <= 1, name .. ": out of range") check(s.t < 60, name .. " never ends") if s.t > 60 then break end end
		check(#s.grades == 3, name .. ": " .. #s.grades .. " throws")
		q += s:score() t += s.t n += 1
		if s:score() < low then low, worst = s:score(), id end
	end
	R[name] = { q = q / n, t = t / n }
	print(string.format("%-8s score %.2f (worst %.2f %s)  %.0f s", name, q / n, low, worst, t / n))
end
check(R.listens.q > 0.97 and R.listens.t < 14, "listening should pay")
check(R.slowly.q > 0.85, "slow ears should do")
check(R.jabs.q < 0.5, "jabbing should not wake it")
check(R.clings.q < 0.5, "never letting go should cost")
check(R.asleep.q < 0.3, "doing nothing should do nothing")
if process.args[1] == "rules" then print(if fails == 0 then "rules: all good" else fails .. " FAILED") return end
-- the real panel over the real desk
local fs, luau, Rb = require("@lune/fs"), require("@lune/luau"), require("@lune/roblox")
local Stub, scenes = require("../uishot/stub"), require("../uishot/scenes")
local Places = luau.load(fs.readFile("src/shared/WakeRig.luau"), { debugName = "WakeRig", environment = { CFrame = Rb.CFrame, Vector3 = Rb.Vector3 } })()
local map = require("../../world/CoreBench")(require("../../world/lib/Kit"))
local first = {}
for _, d in map:GetDescendants() do if d:IsA("BasePart") then first[d] = { d.CFrame, d.Size, d.Color, d.Transparency } end end
local function run(o)
	local W = Stub.new({ w = o.w or 1920, h = o.h or 1080, device = o.device })
	local placed, hows = 0, {}
	W.mods["src/shared/WakeRig"] = setmetatable({ act = function(i, how, t)
		local cf, more = Places.act(i, how, t)
		check(cf.X == cf.X and cf.Y == cf.Y and math.abs(cf.Y) < 20, "NaN or lost: " .. i .. how)
		placed += 1
		hows[i] = how
		return cf, more
	end }, { __index = Places })
	local ws = W.env.workspace
	local look = ws.FindFirstChild or function() return nil end
	ws._ch, ws._e = {}, {}
	rawset(ws, "FindFirstChild", function(_, k, ...) if k == "CoreBench" then return if o.none then nil else map end return look(ws, k, ...) end)
	rawset(ws, "BulkMoveTo", function(_, ps, cfs) for i, q in ps do q.CFrame = cfs[i] end end)
	local make = W.env.Instance.new
	W.env.Instance.new = function(c, ...) local i = make(c, ...) if c == "ParticleEmitter" or c == "Trail" then rawset(i, "Emit", function() end) rawset(i, "Clear", function() end) end return i end
	W.spawn(function()
		W.UI = scenes.boot(W, { phase = "Dawn", stage = o.stage or 1, players = { ["1"] = { name = "Jo", coat = 1, ready = false, hp = 100, maxHp = 100, where = "Shop" } }, upgrades = {} })
		W.fire("CraftBegin", { jobId = "j1", wood = o.wood or "ash", core = o.core or "feather", design = { rune = "leaf", handle = "cord", length = 11 }, steps = { "flick" } })
	end)
	local t, score, V, was, rest, n = 0, nil, nil, false, 0, 0
	while t < 60 do
		local P = W.panel()
		local d = P and W.UI.current == "Bench" and P.debug()
		W.move = W.v2(0, 0)
		if d and d.running and d.V and d.V.debugSim and d.V.debugSim.grades then
			V = d.V
			local s = V.debugSim
			local go
			if s.state == "flown" then rest, n, go = 0, 0, false
			elseif s.state == "rest" then rest += 1 go = rest > 20
			else
				if s:singing() then n += 1 end
				go = if o.hand == "early" then s.held < s.rise * 0.5 elseif o.hand == "late" then true else n < 16
			end
			if o.device == "touch" or o.mouse then
				if go ~= was then W.pointer(o.w and o.w / 2 or 900, o.h and o.h / 2 or 500, if go then "down" else "up", if o.device == "touch" then Rb.Enum.UserInputType.Touch else nil) was = go end
			else
				W.move = W.v2(0, if go then -1 else 0)
			end
		end
		W.step(1 / 60)
		t += 1 / 60
		if P and P.scores and P.scores.flick and not score then score = P.scores.flick end
		if d and d.over then break end
	end
	for _ = 1, 60 do W.step(1 / 60) end
	local tag = o.device .. (if o.mouse then " mouse" else "") .. " " .. (o.core or "feather") .. " " .. (o.hand or "") .. (if o.none then " no desk" else "")
	check(#W.errors == 0, tag .. ": " .. table.concat(W.errors, " | "))
	if o.none then check(V == nil, tag .. ": the new one ran without a desk") return end
	check(score and (if o.hand then score < 0.5 else score > 0.95), tag .. ": score " .. tostring(score))
	check(#hows == 3 and hows[3] == (if o.hand == "early" then "weak" elseif o.hand == "late" then "wild" else "neat"), tag .. ": the cup did " .. tostring(hows[3]))
	check(V and math.abs((score or 0) - V.debugSim:score()) < 0.002, tag .. ": the panel got another score")
	print(string.format("%-28s %.0f s, score %.2f", tag, t, score or -1))
end
run({ device = "gamepad" })
run({ device = "gamepad", hand = "early" })
run({ device = "touch", w = 1180, h = 546, hand = "late" })
run({ device = "keyboard" })
run({ device = "touch", w = 1180, h = 546 })
run({ device = "keyboard", mouse = true })
for _, id in cores do run({ device = "gamepad", core = id, wood = "yew", stage = 3 }) end
run({ device = "gamepad", none = true })
for d, w in first do
	if (d.CFrame.Position - w[1].Position).Magnitude > 1e-3 or (d.Size - w[2]).Magnitude > 1e-3 or math.abs(d.Transparency - w[4]) > 1e-3 then check(false, "not put back: " .. d:GetFullName()) break end
end
print(if fails == 0 then "away_wake: all good" else "away_wake: " .. fails .. " FAILED")
if fails > 0 then process.exit(1) end
