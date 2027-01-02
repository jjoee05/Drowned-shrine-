--!nocheck
-- lune run tools/tests/hands_leave : nothing starts on a stray tap, nothing starts twice, and everything begun can be left (Jamie, 2 Jan 16:29). Real server in the mock, real panels in the UI stub. Owner: hands and interface
local R, process = require("@lune/roblox"), require("@lune/process")
local Mock, Stub, scenes = require("./mock"), require("../uishot/stub"), require("../uishot/scenes")
local bad, n = 0, 0
local function ok(c, what) n += 1 if not c then bad += 1 print("FAIL " .. what) end end
-- ── the server ──
do
	local w = Mock.new({ seed = 3, quiet = true })
	w.boot()
	local p = w.join("Jo", 1)
	w.run(4)
	local State, Crafting = w.require("src/server/State.luau"), w.require("src/server/Crafting.luau")
	State.patch({ phase = "Dawn", day = 3 })
	local function jobs() local k = 0 for _ in Crafting.jobs do k += 1 end return k end
	local wands0 = 0 for _ in State.data.wands do wands0 += 1 end
	for _ = 1, 5 do w.send(p, "CraftStart", {}) end
	w.run(0.5)
	ok(jobs() == 1, "five presses in a moment: one wand is begun, " .. jobs())
	local id = next(Crafting.jobs)
	w.send(p, "CraftStart", { leave = "somebody else's" }) w.run(0.2)
	ok(jobs() == 1, "only one's own can be left")
	w.send(p, "CraftStart", { leave = id }) w.run(0.5)
	ok(jobs() == 0 and not Crafting.busy(p), "left: nothing is being made")
	local wands = 0 for _ in State.data.wands do wands += 1 end
	ok(wands == wands0, "and no half wand on the shelf")
	w.send(p, "CraftStart", { leave = id }) w.send(p, "CraftDone", { jobId = id, carve = 1, core = 1, bind = 1, flick = 1 }) w.run(0.5)
	wands = 0 for _ in State.data.wands do wands += 1 end
	ok(wands == wands0, "a wand that was left cannot be handed in")
	w.send(p, "CraftStart", {}) w.run(0.5)
	ok(jobs() == 1, "and the next one may begin")
	for _, e in w.problems do bad += 1 print("  " .. string.sub(tostring(e), 1, 300)) end
end
-- ── the bench ──
for _, device in { "touch", "gamepad", "keyboard" } do
	local W = Stub.new({ w = if device == "touch" then 852 else 1920, h = if device == "touch" then 393 else 1080, device = device, touch = device == "touch" })
	local at = device .. ": "
	local sent
	W.spawn(function()
		W.UI = scenes.boot(W, { phase = "Dawn", day = 3, players = { ["1"] = { name = "Jo", coat = 1, ready = false, hp = 100, maxHp = 100, where = "Shop" } }, upgrades = {}, crafting = {} })
	end)
	W.step(0.3)
	local function begin() W.spawn(function() W.fire("CraftBegin", { jobId = "j1", wood = "oak", core = "feather", design = { rune = "spark", handle = "cord", length = 11 }, steps = { "carve", "core", "bind", "flick" } }) end) W.step(3) end
	local function find(name) for _, d in W.playerGui:GetDescendants() do if d.Name == name and W.shown(d) then return d end end end
	local function left() local k = 0 for _, m in W.sent do if m[1] == "CraftStart" and type(m[2]) == "table" and m[2].leave == "j1" then k += 1 end end return k end
	begin()
	ok(W.UI.current == "Bench", at .. "the bench is up")
	local b = find("Leave")
	ok(b ~= nil, at .. "a Leave from the first second")
	if not b then continue end
	W.layout()
	if device == "touch" then ok(b._x >= W.inset.left + 206 and b._x + b._w < 852 - W.inset.right and b._w > 64 and b._h > 32, at .. `and it is clear of Roblox's buttons and the notch, {math.round(b._w)} x {math.round(b._h)}`) end
	W.spawn(function() if device == "touch" then W.ev(b, "Activated"):Fire() else W.UI.panel().back() end end) -- as UI/init does for B and Q
	W.step(1)
	ok(left() == 1 and W.UI.current ~= "Bench", at .. "nothing cut yet: gone at once, " .. tostring(W.UI.current))
	-- a wand half made
	begin()
	local bench, panel = find("Leave"), W.UI.panel()
	if panel then panel.scores.carve = 0.8 end
	if bench and panel then
		W.spawn(function() if device == "touch" then W.ev(bench, "Activated"):Fire() else panel.back() end end) W.step(0.6)
		ok(find("AskLeave") ~= nil and W.UI.current == "Bench", at .. "something is cut: it asks")
		if device == "touch" then require("@lune/fs").writeFile("build/shots/day_askleave.json", require("@lune/serde").encode("json", { nodes = W.dump() })) end
		W.spawn(function() W.ev(find("Keep"), "Activated"):Fire() end) W.step(0.8)
		ok(find("AskLeave") == nil and left() == 1, at .. "keep going: nothing has happened")
		if device == "touch" then require("@lune/fs").writeFile("build/shots/day_leave.json", require("@lune/serde").encode("json", { nodes = W.dump() })) end
		W.spawn(function() W.ev(bench, "Activated"):Fire() end) W.step(0.6)
		W.spawn(function() W.ev(find("LeaveIt"), "Activated"):Fire() end) W.step(0.8)
		ok(left() == 2 and W.UI.current ~= "Bench", at .. "leave it: gone")
	end
	-- a held button
	local T = W.require("src/client/UI/Theme")
	local fired = 0
	local g = T.new("ScreenGui", { Name = "H", Parent = W.playerGui })
	local hb
	W.spawn(function() hb = T.brassButton(T.canvas(g), 300, 300, 400, 100, { text = "Start", hold = true, on = function() fired += 1 end }) end)
	local finger = if device == "gamepad" then { UserInputType = R.Enum.UserInputType.Gamepad1, KeyCode = R.Enum.KeyCode.ButtonA } else { UserInputType = if device == "touch" then R.Enum.UserInputType.Touch else R.Enum.UserInputType.MouseButton1, KeyCode = R.Enum.KeyCode.World0 }
	local function press(sec) W.spawn(function() W.ev(hb, "InputBegan"):Fire(finger) end) W.step(sec) W.spawn(function() W.ev(hb, "InputEnded"):Fire(finger) W.ev(hb, "Activated"):Fire() end) W.step(0.05) end
	press(0.1)
	ok(fired == 0, at .. "a tap starts nothing")
	for _ = 1, 5 do press(0.05) end
	ok(fired == 0, at .. "nor do five")
	W.step(1.5)
	press(0.5)
	ok(fired == 1, at .. "held, it starts, once: " .. fired)
	for _, e in W.errors do bad += 1 print("  " .. at .. string.sub(tostring(e), 1, 400)) end
end
print(if bad == 0 then `hands_leave: all good, {n} checks` else `hands_leave: {bad} of {n} failed`)
process.exit(if bad == 0 then 0 else 1)
