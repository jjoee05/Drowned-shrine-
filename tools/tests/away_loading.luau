--!nocheck
-- lune run tools/tests/away_loading : the loading screen always comes, always waits, always goes. The real client/Loading and ReplicatedFirst picture, with a place that arrives slowly, an id that never answers, a server that forgets us. Owner: hands.
local process = require("@lune/process")
local Stub = require("../uishot/stub")
local fails = 0
local function check(ok, msg) if not ok then fails += 1 print("FAIL " .. msg) end end
local all = {}
local function world(o)
	local W = Stub.new({ w = 1180, h = 820, device = "gamepad" })
	local asked, sent = 0, {}
	local real = W.services or {}
	W.services = real
	real.ReplicatedFirst = { WaitForChild = function(_, n) return { WaitForChild = function() return "SCREEN" end } end }
	W.mods["src/client/ClientState"] = { data = { stage = 1 }, changed = { Connect = function() end } }
	local left = 0
	W.mods["src/client/RealSurfaces"] = { hurry = function(on) W.rush = on end, left = function() return left end }
	W.left = function(n) left = n end
	real.ContentProvider = { PreloadAsync = function(_, l)
		asked += #l
		if o.never then W.env.task.wait(1e6) else W.env.task.wait(o.slow or 0.05) end
	end }
	real.GuiService = real.GuiService or {}
	real.ContextActionService = { BindActionAtPriority = function() W.sunk = true end, UnbindAction = function() W.sunk = false end }
	W.mods["src/shared/Net"].send = function(n, a) if n == "Loaded" then table.insert(sent, a) end end
	W.asked, W.sentL = function() return asked end, sent
	-- the place
	local ws = W.env.workspace
	local kids = {}
	ws.GetChildren = function() return kids end
	ws.FindFirstChild = function(_, n) for _, k in kids do if k.Name == n then return k end end return nil end
	function W.put(name, n)
		local m = W.inst("Model")
		m.Name = name
		for i = 1, n do
			local p = W.inst("MeshPart")
			p.MeshId, p.TextureID = "rbxassetid://" .. name .. i % 150, ""
			p.Parent = m
		end
		table.insert(kids, m)
		return m
	end
	local Screen = W.require("src/first/LoadScreen")
	W.env.require = W.env.require
	local L = W.require("src/client/Loading")
	Screen.show(nil, nil, true)
	L.useScreen(Screen)
	W.L, W.S = L, Screen
	table.insert(all, W)
	return W
end
local function gui(W) return W.playerGui:FindFirstChild("LoadScreen") end
do -- the start: the street comes after four seconds, in two halves
	local W = world({ slow = 0.1 })
	W.L.init()
	W.L.start()
	W.step(3)
	check(W.L.busy() and gui(W).Enabled and W.sunk and W.rush, "start: up while there is nothing to see")
	local m = W.put("Street", 300)
	W.step(0.5)
	for i = 1, 100 do local p = W.inst("MeshPart") p.MeshId, p.TextureID = "rbxassetid://late" .. i, "" p.Parent = m end
	W.left(50)
	W.step(4)
	check(W.L.busy(), "start: up while surfaces are still being painted")
	check(W.asked() >= 250, "start: every shape was asked for once: " .. W.asked())
	W.left(0)
	W.step(4)
	check(not W.L.busy() and not gui(W).Enabled and W.sunk == false and W.rush == false, "start: gone, and the buttons are back")
	check(W.sentL[1] == "hello", "the server knows us")
	-- a night job
	W.L._.heard({ on = true, id = 7, title = "The Drowned Bell" })
	W.step(0.6)
	check(W.L.busy() and gui(W).Enabled, "change: up at once")
	W.spawn(function() W.L._.heard({ id = 7, need = { { "Area_church", 200 } } }) end)
	W.step(1)
	check(#W.sentL == 1, "change: no answer before the place is there")
	W.put("Area_church", 200)
	W.step(4)
	check(W.sentL[2] == 7, "change: answered when it had it all")
	check(W.L.busy(), "change: waits for the server's word, everybody goes in together")
	W.spawn(function() W.L._.heard({ id = 7, go = true }) end)
	W.step(2.5)
	check(not W.L.busy() and not gui(W).Enabled, "change: gone")
	-- a server that forgets us
	W.L._.heard({ on = true, id = 8 })
	W.step(30)
	check(W.L.busy(), "forgotten: still up after thirty seconds")
	W.step(7)
	check(not W.L.busy(), "forgotten: goes by itself")
end
do -- a picture that never answers
	local W = world({ never = true })
	W.put("Shop3", 200)
	W.L.init()
	W.step(16)
	check(W.L.busy(), "stuck: waits a fair while")
	W.step(8)
	check(not W.L.busy(), "stuck: twenty seconds, then in we go")
end
do -- a server that never puts anything up
	local W = world({})
	W.L.init()
	W.step(40)
	check(W.L.busy(), "empty: waits")
	W.step(10)
	check(not W.L.busy(), "empty: not for ever")
end
for _, W in all do for _, e in W.errors do check(false, "error: " .. string.sub(tostring(e), 1, 200)) end end
print(if fails == 0 then "away_loading: all good" else "away_loading: " .. fails .. " FAILED")
process.exit(if fails == 0 then 0 else 1)
