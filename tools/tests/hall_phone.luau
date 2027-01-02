--!nocheck
-- lune run tools/tests/hall_phone : the hall with twelve on a phone: whose heads are on the screen, whose names over heads, what is in the purse, which buttons the thumbs have, in the ring and out of it
local process, R = require("@lune/process"), require("@lune/roblox")
local Stub, scenes = require("../uishot/stub"), require("../uishot/scenes")
local bad, n = 0, 0
local function check(ok, m) n += 1 if not ok then bad += 1 print("FAIL " .. m) end end
local W = Stub.new({ device = "touch", touch = true, w = 844, h = 390 })
scenes.list.hallhud(W)
for _, e in W.errors do print("E " .. string.sub(tostring(e), 1, 300)) end
local heads, texts = {}, {}
local function walk(f)
	for _, d in f:GetDescendants() do
		if d.Name == "Locket" then table.insert(heads, d) end
		if d._c == "TextLabel" then texts[W.raw(d, "Text") or ""] = true end
	end
end
for _, g in W.playerGui._ch do walk(g) end
check(#heads == 3, "only those in my carriage: " .. #heads)
check(texts["The Hall"] and not texts["Day 1"] and texts["412"], "the hall and my own purse, not an empty shop")
-- names
W.env = W.env or {}
local V = W.require("src/client/PeopleView.luau")
local list, P = {}, R.Vector3.new
for i = 1, 11 do table.insert(list, { i, P(i * 4, 0, 0) }) end
local on, c = V.pick(list, P(0, 0, 0)), 0
for i in on do c += 1 check(i <= 6, "the nearest ones") end
check(c == 6, "six names, not eleven") check(next(V.pick({ { 1, P(90, 0, 0) } }, P(0, 0, 0))) == nil, "far away: none")
do -- the stand-ins of the test hall (workspace.Actors, mate_<name>) have names over their heads like players
	local ws = W.env.workspace
	local find, got = ws.FindFirstChild, nil
	local f, m, o = W.inst("Folder"), W.inst("Part"), W.inst("Part")
	m.Name, m.CFrame, m.Parent = "mate_tilda", W.env.CFrame.new(0, 0, -6), f
	o.Name, o.CFrame, o.Parent = "customer", W.env.CFrame.new(3, 0, -6), f
	ws.FindFirstChild = function(_, k) return if k == "Actors" then f else find(ws, k) end
	local l = V.mates()
	check(#l == 1 and l[1][2] == "Tilda", "one of the two is a stand-in, and her name is Tilda")
	ws.FindFirstChild = find
end
-- a duel next door does not lie over the cloth
do
	local w = Stub.new({ device = "touch", touch = true, w = 844, h = 390 })
	scenes.list.trade(w)
	local D = w.require("src/client/DuelView.luau")
	local a, b = { uid = "1", name = "Jo", hp = 50, wins = 0 }, { uid = "2", name = "Ann", hp = 50, wins = 0 }
	local function up() for _, g in w.playerGui._ch do if g.Name == "Duel" then return g.Enabled end end end
	D.show({ state = "fight", a = a, b = b, round = 1, t = w.now + 1e6 + 40 })
	check(up() == false, "the cloth stays clear")
	w.UI.close() w.step(1) D.step() check(up() == true, "and afterwards one sees it again")
end
print(if bad == 0 then `hall_phone: all good, {n} checks` else `hall_phone: {bad} of {n} FAILED`)
process.exit(if bad == 0 then 0 else 1)
