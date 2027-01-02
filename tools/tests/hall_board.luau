--!nocheck
-- lune run tools/tests/hall_board : the page of the Board (client/UI/Board) on pad, phone and keys: what each press sends, what is shut, and that a pad stays where it was when something changes (the server's half: hall_room)
local process = require("@lune/process")
local Stub, scenes = require("../uishot/stub"), require("../uishot/scenes")
local bad, n = 0, 0
local function check(ok, m) n += 1 if not ok then bad += 1 print("FAIL " .. m) end end
local function copy(t) local r = {} for k, v in t do r[k] = if type(v) == "table" then copy(v) else v end return r end
local SHOPS = { { uid = "2", name = "Marlow", stage = 5, day = 31, n = 2, max = 4, folk = { "Ann" }, friend = true, asked = false }, { uid = "4", name = "Hob", stage = 6, day = 77, n = 4, max = 4, folk = { "Kit", "Bess", "Wren" }, friend = false }, { uid = "5", name = "Dora", n = 1, max = 4, folk = {}, friend = false } }
for _, d in { { "gamepad", 1920, 1080 }, { "touch", 844, 390 }, { "keyboard", 1366, 768 } } do
	local m = d[1]
	local W = Stub.new({ device = d[1], touch = d[1] == "touch", w = d[2], h = d[3] })
	W.UI = scenes.boot(W, { phase = "Hall", day = 0, players = scenes.players })
	local function find(name) return W.panel() and W.panel().root:FindFirstChild(name, true) end
	local function last() local q = W.sent[#W.sent] return if q and q[1] == "Board" then q else {} end
	local function tap(name) local b = find(name) check(b ~= nil, m .. ": no " .. name) if b then W.ev(b, "Activated"):Fire() end W.step(0.2) end
	local v = { seats = 4, orders = true, shops = copy(SHOPS) }
	W.fire("Board", v) W.step(0.8)
	check(W.UI.current == "Board", m .. ": opens")
	tap("Ask_2") check(last()[2] == "ask" and last()[3] == "2", m .. ": a friend gets in")
	local k = #W.sent tap("Ask_4") check(#W.sent == k, m .. ": a full one is shut")
	tap("Ask_5") check(last()[3] == "5", m .. ": a stranger asks")
	tap("Orders") check(last()[2] == "orders", m .. ": the orders")
	tap("Call") check(last()[2] == "call", m .. ": call")
	local mine = { uid = "1", name = "Jo", lead = true, may = false, wait = 20, folk = { { uid = "1", name = "Jo", lead = true, ready = true }, { uid = "6", name = "Bo", ready = false } }, asks = { { uid = "8", name = "Ambrose" }, { uid = "9", name = "Wren" }, { uid = "10", name = "Kit" } } }
	v = copy(v) v.mine = copy(mine) W.fire("Board", v) W.step(0.3)
	k = #W.sent tap("Go") check(#W.sent == k, m .. ": he cannot drive yet")
	tap("Take_8") check(last()[2] == "take" and last()[3] == "8", m .. ": yes") tap("No_9") check(last()[2] == "no" and last()[3] == "9", m .. ": no")
	check(find("Take_10") == nil, m .. ": two at a time")
	tap("Ask_2") check(last()[2] == "no", m .. ": he has a seat: the other notices are shut")
	local list = find("Shop_4")
	v = copy(v) v.mine.wait = 12 W.fire("Board", v) W.step(0.1)
	check(find("Shop_4") == list, m .. ": a count is not a new page")
	v = copy(v) v.mine.may, v.mine.wait, v.mine.asks = true, nil, {} W.fire("Board", v) W.step(0.2)
	tap("Go") check(last()[2] == "go", m .. ": off") tap("Leave") check(last()[2] == "leave", m .. ": sent away")
	v = { seats = 4, shops = {}, mine = { uid = "6", name = "Bo", lead = false, ready = false, may = false, wait = 3, folk = mine.folk, asks = {} } } W.fire("Board", v) W.step(0.2)
	check(find("Shop_4") == nil, m .. ": torn off")
	tap("Ready") check(last()[2] == "ready" and last()[3] == true, m .. ": ready")
	v = copy(v) v.mine.ready = true W.fire("Board", v) W.step(0.2) tap("Ready") check(last()[3] == false, m .. ": not ready after all")
	v = { seats = 4, shops = {} } W.fire("Board", v) W.step(0.2) v = { seats = 4, shops = copy(SHOPS) } W.fire("Board", v) W.step(0.2)
	W.press("Back") W.step(0.5) check(W.UI.current == nil and last()[2] == "look" and last()[3] == false, m .. ": away, and the server knows")
	check(#W.errors == 0, m .. ": " .. table.concat(W.errors, " | "))
end
print(if bad == 0 then `hall_board: all good, {n} checks` else `hall_board: {bad} of {n} FAILED`)
process.exit(if bad == 0 then 0 else 1)
