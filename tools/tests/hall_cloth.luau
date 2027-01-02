--!nocheck
-- lune run tools/tests/hall_cloth : the trade cloth (client/UI/Trade) on pad, phone, tablet and keys: what each press sends, the hold, and that a cloth which changes under the finger is never sealed
local process, R = require("@lune/process"), require("@lune/roblox")
local Stub, scenes = require("../uishot/stub"), require("../uishot/scenes")
local bad, n = 0, 0
local function check(ok, m) n += 1 if not ok then bad += 1 print("FAIL " .. m) end end
local DEV = { { "gamepad", 1920, 1080 }, { "touch", 1180, 820 }, { "touch", 844, 390 }, { "keyboard", 1366, 768 } }
local E = R.Enum
local function copy(t) local r = {} for k, v in t do r[k] = if type(v) == "table" then copy(v) else v end return r end
local wand = { id = "w1", name = "Second Thoughts", pattern = "fern", wood = "willow", core = "feather", rune = "none", handle = "cord", tier = "Fine", grade = 61, maker = "Jo" }
local V = { id = "t", rev = 4, state = "open", name = "Jo", other = "Marlow", outLeft = 105, mine = { uid = "1", coins = 0, sealed = false, things = { { kind = "mat", id = "oak", n = 4 } } }, theirs = { uid = "2", coins = 5, sealed = false, things = {} } }
local BAG = { coins = 640, mats = { oak = 5, feather = 3 }, wands = { w1 = wand } }
for _, d in DEV do
	local m = `{d[1]} {d[2]}`
	local W = Stub.new({ device = d[1], touch = d[1] == "touch", w = d[2], h = d[3] })
	W.UI = scenes.boot(W, { phase = "Day", day = 5, players = scenes.players })
	local function find(name) return W.panel() and W.panel().root:FindFirstChild(name, true) end
	local function last() local q = W.sent[#W.sent] return if q and q[1] == "Trade" then q else {} end
	local function count(a) local k = 0 for _, q in W.sent do if q[1] == "Trade" and q[2] == a then k += 1 end end return k end
	local function tap(name) local b = find(name) check(b ~= nil, m .. ": no " .. name) if b then W.ev(b, "Activated"):Fire() end W.step(0.3) end
	local io = { UserInputType = if d[1] == "touch" then E.UserInputType.Touch elseif d[1] == "gamepad" then E.UserInputType.Gamepad1 else E.UserInputType.MouseButton1, KeyCode = if d[1] == "gamepad" then E.KeyCode.ButtonA else false }
	local function hold(sec) local b = find("Seal") W.ev(b, "InputBegan"):Fire(io) W.step(sec) W.ev(b, "InputEnded"):Fire(io) W.ev(b, "Activated"):Fire() W.step(0.1) end
	local v = copy(V) v.bag = copy(BAG)
	W.fire("Trade", v) W.step(1)
	check(W.UI.current == "Trade", m .. ": did not open")
	tap("Bag_w1") check(last()[2] == "lay" and last()[3].id == "w1" and last()[3].n == 1, m .. ": a wand from the bag")
	tap("Tab_stuff") tap("Bag_oak") check(last()[3].id == "oak" and last()[3].n == 5, m .. ": one more oak")
	tap("Lay_oak") check(last()[3].id == "oak" and last()[3].n == 3, m .. ": one oak back")
	tap("Coins100") check(last()[3].kind == "coins" and last()[3].n == 100, m .. ": coins")
	local k = #W.sent
	v = copy(V) v.mine.coins = 105 v.mine.things[1].n = 5 W.fire("Trade", v) W.step(0.3)
	tap("Coins10") tap("Bag_oak") check(#W.sent == k, m .. ": never over the day's limit, never more than he has")
	hold(0.5) check(count("seal") == 0, m .. ": a short press is no seal")
	hold(1.2) check(count("seal") == 1 and last()[3].rev == 4, m .. ": a long one is, for this cloth")
	-- the server's answer comes while he still presses: letting go must not take the seal off
	W.ev(find("Seal"), "InputBegan"):Fire(io) W.step(1) v = copy(V) v.mine.sealed = true W.fire("Trade", v) W.step(0.2) W.ev(find("Seal"), "InputEnded"):Fire(io) W.ev(find("Seal"), "Activated"):Fire() W.step(0.2)
	check(count("pull") == 0 and count("seal") == 2, m .. ": letting go is not pulling back")
	v = copy(V) W.fire("Trade", v) W.step(0.2)
	-- under the finger it changes
	W.ev(find("Seal"), "InputBegan"):Fire(io) W.step(0.6)
	v = copy(V) v.rev = 5 W.fire("Trade", v) W.step(1.5) W.ev(find("Seal"), "InputEnded"):Fire(io)
	check(count("seal") == 2, m .. ": it changed while he held: no seal")
	-- a gift takes longer
	v = copy(V) v.rev = 6 v.theirs.coins = 0 W.fire("Trade", v) W.step(0.2)
	hold(1.3) check(count("seal") == 2, m .. ": giving for nothing takes longer") hold(2.2) check(count("seal") == 3, m .. ": but it can be done")
	-- his wand under the lamp
	local hisWand = copy(wand) hisWand.id = "h9"
	v = copy(V) v.rev = 6 v.theirs.things = { { kind = "wand", id = "h9", wand = hisWand } } W.fire("Trade", v) W.step(0.3)
	k = #W.sent tap("See_h9") check(find("Glass") ~= nil and #W.sent == k, m .. ": his wand is looked at, nothing is sent")
	W.press("Back") W.step(0.3) check(find("Glass") == nil and W.UI.current == "Trade", m .. ": back to the cloth, not away from the table")
	tap("See_h9") v = copy(v) v.theirs.things = {} W.fire("Trade", v) W.step(0.3) check(find("Glass") == nil, m .. ": he takes it back: it is gone from the lamp")
	-- sealed, cooling, pulled back
	v = copy(V) v.rev = 6 v.state, v.left, v.mine.sealed, v.theirs.sealed = "cooling", 3, true, true W.fire("Trade", v) W.step(0.4)
	W.ev(find("Seal"), "InputBegan"):Fire(io) tap("Seal") check(last()[2] == "pull", m .. ": pulled back")
	for _, s in { "writing", "done", "off", "waiting" } do
		v = copy(V) v.state = s if s == "waiting" then v.mine, v.theirs = nil, nil end if s == "done" then v.bag = { coins = 1, mats = {}, wands = {} } end
		W.fire("Trade", v) W.step(0.4) W.ev(find("Seal"), "InputBegan"):Fire(io) W.step(1.2) W.ev(find("Seal"), "InputEnded"):Fire(io)
	end
	check(count("seal") == 3, m .. ": no seal when there is nothing to seal")
	W.fire("Trade", false) W.step(1) check(W.UI.current == nil and count("leave") == 0, m .. ": the table is cleared: the cloth goes, and he does not get up twice")
	v = copy(V) v.bag = copy(BAG) W.fire("Trade", v) W.step(1) tap("Up") W.step(0.6) check(W.UI.current == nil and count("leave") == 1, m .. ": get up")
	W.fire("Trade", v) W.step(0.6) W.fire("State", { phase = "Title" }, false) W.step(0.6) check(W.UI.current ~= "Trade", m .. ": a change of place closes it")
	check(#W.errors == 0, m .. ": " .. table.concat(W.errors, " | "))
end
print(if bad == 0 then `hall_cloth: all good, {n} checks` else `hall_cloth: {bad} of {n} FAILED`)
process.exit(if bad == 0 then 0 else 1)
