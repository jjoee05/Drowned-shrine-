--!nocheck
-- lune run tools/tests/away_morning : the morning job (splitting a log) on pad, keys and touch in the UI stub over the real stage, its rules, its pay, and the server's own side. Owner: bench.
local fs, luau, R, process = require("@lune/fs"), require("@lune/luau"), require("@lune/roblox"), require("@lune/process")
local Stub, scenes, Sim = require("../uishot/stub"), require("../uishot/scenes"), require("../../src/shared/SplitSim")
local fails = 0
local function check(ok, msg) if not ok then fails += 1 print("FAIL " .. msg) end end
-- the rules: a true eye gets three, a blind one gets one, and it always ends
local function hand(fn, seed)
	local s, t, n = Sim.new(seed), 0, nil
	while not s.done and t < 60 do
		if fn(s, t) then s:press() end
		for _, e in s:step(1 / 60) do if e.kind == "split" then n = e.n end end
		t += 1 / 60
	end
	return n, t
end
local sum = 0
for seed = 1, 60 do
	local n, t = hand(function(s) return math.abs(s.aim - s.crack) < 0.02 end, seed)
	check(n == 3 and t < 12, "a true hand got " .. tostring(n) .. " in " .. t)
	n, t = hand(function() return true end, seed)
	check(n and t < 15, "mashing never ends")
	sum += n or 0
	check(hand(function(s) return math.abs(s.aim - s.crack) > 0.2 end, seed) == 1, "a blind hand should get one")
end
print(string.format("mashing earns %.2f lengths on average", sum / 60))
check(sum / 60 < 2.6, "mashing pays too well")
-- the panel over the real stage
local Rig = luau.load(fs.readFile("src/shared/SplitRig.luau"), { debugName = "SplitRig", environment = { CFrame = R.CFrame, Vector3 = R.Vector3, Color3 = R.Color3, Enum = R.Enum, Instance = R.Instance } })()
local map = require("../../world/Bench")(require("../../world/lib/Kit"))
local function photo() local t = {} for _, d in map:GetDescendants() do if d:IsA("BasePart") then t[d] = { d.CFrame, d.Transparency } end end return t end
local first = photo()
local function run(device, none)
	local W = Stub.new({ w = if device == "touch" then 1180 else 1920, h = if device == "touch" then 820 else 1080, device = device })
	local moved, bin, n = 0, R.Instance.new("Folder"), 5
	W.mods["src/shared/SplitRig"] = { bind = function(m, q)
		q.folder, q.random = bin, { NextNumber = function() n = (n * 48271) % 2147483647 return n / 2147483647 end }
		return Rig.bind(m, q)
	end }
	local ws = W.env.workspace
	local look = ws.FindFirstChild or function() return nil end
	ws._ch, ws._e = {}, {}
	rawset(ws, "FindFirstChild", function(_, k, ...) if k == "Bench" then return if none then nil else map end return look(ws, k, ...) end)
	rawset(ws, "BulkMoveTo", function(_, ps, cfs) moved += #ps for i, q in ps do if cfs[i].X ~= cfs[i].X then error("NaN") end q.CFrame = cfs[i] end end)
	W.spawn(function()
		W.UI = scenes.boot(W, { phase = "Dawn", day = 2, stage = 1, players = { ["1"] = { name = "Jo", coat = 1, ready = false, hp = 100, maxHp = 100, where = "Shop" } }, upgrades = {} })
		W.fire("Open", "Split", { id = 9, seed = 3 })
	end)
	local t, sent = 0, nil
	while t < 25 and not sent do
		local P = W.panel()
		if P and W.UI.current == "Split" then
			local s = P.debug()
			if s.state == "aim" and math.abs(s.aim - s.crack) < 0.02 then if device == "gamepad" then W.press("Confirm") else W.pointer(700, 500, "down", if device == "touch" then R.Enum.UserInputType.Touch else R.Enum.UserInputType.MouseButton1) W.pointer(700, 500, "up", if device == "touch" then R.Enum.UserInputType.Touch else R.Enum.UserInputType.MouseButton1) end end
		end
		W.step(1 / 60)
		t += 1 / 60
		for _, m in W.sent do if m[1] == "Morning" then sent = m[2] end end
	end
	local tag = device .. (if none then " without the stage" else "")
	check(sent and sent.job == "split" and sent.id == 9 and sent.q > 0.75, tag .. ": handed in " .. tostring(sent and sent.q))
	check(none or moved > 500, tag .. ": nothing moved")
	for _ = 1, 240 do W.step(1 / 60) end
	check(W.UI.current == "Workbench", tag .. ": did not go back to the workbench but to " .. tostring(W.UI.current))
	check(#W.errors == 0, tag .. ": " .. table.concat(W.errors, " | "))
	print(string.format("%s: %.1f s", tag, t))
end
for _, dev in { "gamepad", "keyboard", "touch" } do run(dev) end
run("gamepad", true)
-- the furnace job: a steady beat earns three, hammering earns less, with and without the furnace on stage
local function melt(device, gap, stand)
	local W = Stub.new({ w = 1920, h = 1080, device = device })
	local Show = { t = 0, melt = 0, pumps = 0, last = -9, hidden = 0 }
	local FV = { changed = { list = {}, Connect = function(s, f) table.insert(s.list, f) return { Disconnect = function() end } end } }
	FV.show = function() return stand end
	FV.hide = function() Show.hidden += 1 end
	FV.state = function() return { act = if W.now > 101 then "stoke" else "arrive", melt = Show.melt } end
	FV.pump = function() local g = W.now - Show.last Show.last = W.now Show.melt += 0.12 return if g < 0.24 then 0 else 1 end
	W.mods["src/client/ForgeView"] = FV
	W.spawn(function()
		W.UI = scenes.boot(W, { phase = "Dawn", day = 2, stage = 2, players = { ["1"] = { name = "Jo", coat = 1, ready = false, hp = 100, maxHp = 100, where = "Shop" } }, upgrades = {} })
		W.fire("Open", "Melt", { id = 4, seed = 3 })
	end)
	local t, next, sent = 0, 1, nil
	while t < 60 and not sent do
		if t > next then
			next = t + gap
			if device == "gamepad" then W.press("Confirm") else W.pointer(700, 500, "down", R.Enum.UserInputType.Touch) W.pointer(700, 500, "up", R.Enum.UserInputType.Touch) end
		end
		W.step(1 / 60)
		t += 1 / 60
		for _, m in W.sent do if m[1] == "Morning" then sent = m[2] end end
	end
	for _ = 1, 240 do W.step(1 / 60) end
	local tag = `melt {device} every {gap} s, furnace {stand}`
	check(#W.errors == 0, tag .. ": " .. table.concat(W.errors, " | "))
	check(sent and sent.job == "brass" and sent.id == 4, tag .. ": nothing handed in")
	check(W.UI.current == "Workbench", tag .. ": back to " .. tostring(W.UI.current))
	check(not stand or Show.hidden > 0, tag .. ": the furnace was left open")
	print(string.format("%s: %.1f s, %.2f", tag, t, sent and sent.q or -1))
	return sent and sent.q or 0
end
for _, stand in { true, false } do for _, dev in { "gamepad", "touch" } do check(melt(dev, 0.7, stand) > 0.8, "a steady beat should pay") end end
check(melt("gamepad", 0.15, true) < 0.4, "hammering pays too well")
for d, was in first do if (d.CFrame.Position - was[1].Position).Magnitude > 1e-3 or math.abs(d.Transparency - was[2]) > 1e-3 then check(false, "not put back: " .. d:GetFullName()) break end end
-- the server: once a morning, not by day, never more than was earned, never twice
do
	local Mock = require("./mock")
	local w = Mock.new({ seed = 1, quiet = true })
	w.boot()
	local State = w.require("src/server/State.luau")
	local p, asked = w.join("Ada"), nil
	w.run(2)
	w.on(p, function(ev, a, x) if ev == "Open" and (a == "Split" or a == "Melt") then asked = x end end)
	local what = "ash"
	local function ash() return (State.data.materials or {})[what] or 0 end
	local kind = "split"
	local function turn(phase, day, q, wait)
		State.patch({ phase = phase, day = day })
		asked = nil
		w.send(p, "Morning", { job = kind })
		w.run(0.3)
		local a, had = asked, ash()
		if a then
			w.run(wait or 5)
			w.send(p, "Morning", { job = kind, id = a.id, q = q })
			w.send(p, "Morning", { job = kind, id = a.id, q = q })
			w.run(0.3)
		end
		return a ~= nil, ash() - had
	end
	local function is(what, a, n, ...) local x, y = ... check(x == a and y == n, `server, {what}: opened {x}, paid {y}`) end
	is("by day", false, 0, turn("Day", 2, 1))
	is("a true hand", true, 3, turn("Dawn", 2, 1))
	is("again the same morning", false, 0, turn("Dawn", 2, 1))
	is("a poor hand next day", true, 1, turn("Dawn", 3, 0.1))
	is("a lie", true, 3, turn("Dawn", 4, 99))
	is("too quick", true, 1, turn("Dawn", 5, 1, 0.1))
	is("nonsense", true, 0, turn("Dawn", 6, "x"))
	do -- the stage stays while somebody works at it, and is let go afterwards, also when the job is never handed in
		local Stage = w.require("src/server/InspectStage.luau")
		local held = 0
		local hold, release = Stage.hold, Stage.release
		Stage.hold = function() held += 1 hold() end
		Stage.release = function() held -= 1 release() end
		is("held", true, 3, turn("Dawn", 20, 1))
		check(held == 0, "the stage is still held after the job: " .. held)
		State.patch({ phase = "Dawn", day = 21 })
		w.send(p, "Morning", { job = "split" })
		w.run(1)
		check(held == 1, "the stage is not held during the job: " .. held)
		w.run(130)
		check(held == 0, "a job left lying holds the stage for good: " .. held)
	end
	kind, what = "brass", "brass"
	State.patch({ stage = 1 })
	is("brass at the cart", false, 0, turn("Dawn", 7, 1))
	State.patch({ stage = 2 })
	is("brass in the wagon", false, 0, turn("Dawn", 7, 1))
	State.patch({ stage = 3 })
	is("brass in the first real shop", true, 3, turn("Dawn", 7, 1))
	is("brass too quick", true, 1, turn("Dawn", 8, 1, 1))
	w.send(p, "Morning", { job = "gold" })
	w.send(p, "Morning", "?")
	w.run(1)
end
print(if fails == 0 then "away_morning: all good" else "away_morning: " .. fails .. " failures")
if fails > 0 then process.exit(1) end
