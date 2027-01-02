--!nocheck
-- lune run tools/tests/hall_table : the trading table on the real server (server/TradeTable), with real messages and a write that is slow, fails, or throws
local process = require("@lune/process")
local Mock = require("./mock")
local bad, n = 0, 0
local function ok(c, what) n += 1 if not c then bad += 1 print("FAIL " .. what) end end
local w = Mock.new({ seed = 3, quiet = true })
w.boot()
w.run(3)
local p, q, z = w.join("Jo", 1), w.join("Marlow", 2), w.join("Zed", 3)
w.run(4)
local T, Players = w.require("src/server/TradeTable.luau"), w.require("src/server/Players.luau")
local P, Q = Players.uid(p), Players.uid(q)
local bags = {
	[P] = { coins = 500, stage = 3, day = 4, serial = 3, materials = { oak = 5 }, wands = { w1 = { id = "w1", name = "Jo's", wood = "oak", core = "feather", grade = 40 } } },
	[Q] = { coins = 90, stage = 2, day = 4, serial = 3, materials = { willow = 5, feather = 5 }, wands = {} },
}
local last = {}
local old = w.Net and w.Net.fire
local Net = w.require("src/shared/Net.luau")
local fire = Net.fire
Net.fire = function(pl, name, d, ...) if name == "Trade" then last[Players.uid(pl)] = d end return fire(pl, name, d, ...) end
local act = nil
local on = Net.on
Net.on = function(name, fn) if name == "Trade" then act = fn end return on(name, fn) end
T.init()
T.start()
ok(not T.sit(p, 1), "without a save nobody sits down")
T.saveOf = function(uid) return bags[uid] end
local mode, writes = "good", 0
T.write = function(new) writes += 1 w.env.task.wait(0.5) if mode == "throw" then error("store") end if mode == "fail" then return false end for k, v in new do bags[k] = v end return true end
ok(not T.sit(z, 1), "nor one whose save is not open here")
ok(T.sit(p, 1) and last[P].state == "waiting" and last[P].bag.wands.w1, "one waits, and sees his own bag")
ok(T.sit(q, 1) and not T.sit(q, 2), "two sit, and nobody sits twice")
ok(last[P].state == "open" and last[P].other == "Marlow" and last[Q].other == "Jo" and last[Q].bag.wands.w1 == nil, "each is told of the other, not of his bag")
local function deal() act(p, "lay", { kind = "wand", id = next(bags[P].wands), n = 1 }) act(q, "lay", { kind = "mat", id = "feather", n = 2 }) w.run(1) act(p, "seal", { rev = last[P].rev }) act(q, "seal", { rev = last[Q].rev }) end
deal()
ok(last[P].state == "cooling", "both seals: the count runs")
w.run(2) ok(writes == 0, "not yet")
w.run(1.3) ok(writes == 1 and T.isBusy(P) and last[P].state == "writing", "written once, and the bag is locked meanwhile")
act(p, "lay", { kind = "wand", id = "w1", n = 0 }) act(p, "leave")
ok(T.seated(P) == 1, "nobody gets up from under the pen")
w.run(1) ok(last[P].state == "done" and next(bags[P].wands) == nil and bags[P].materials.feather == 2 and bags[Q].materials.feather == 3, "done: both have it")
w.run(3) ok(last[P].state == "open" and #last[P].mine.things == 0, "a clean cloth")
for _, m in { "fail", "throw" } do
	mode = m
	local a, b = bags[P], bags[Q]
	act(p, "lay", { kind = "coins", n = 50 }) w.run(1) act(p, "seal", { rev = last[P].rev }) act(q, "seal", { rev = last[Q].rev })
	w.run(4) ok(last[P].state == "off" and bags[P] == a and bags[Q] == b and bags[P].coins == 500, m .. ": nothing has happened, and both are told")
	w.run(3) ok(last[P].state == "open", m .. ": and they may try again")
end
mode = "good"
act(p, "lay", { kind = "coins", n = 50 }) w.run(1) act(p, "seal", { rev = last[P].rev }) act(q, "seal", { rev = last[Q].rev }) w.run(1)
bags[Q] = nil w.run(3)
ok(last[P] == false and bags[P].coins == 500 and T.seated(P) == nil, "he lost his connection in the three seconds: the table is cleared, nothing moved")
local before = writes
for i = 1, 200 do act(p, "lay", { kind = "coins", n = i }) act(z, "seal", { rev = i }) act(p, i, i) act(p, "seal", "x") end
w.run(5) ok(writes == before, "a storm of presses does nothing")
print(if bad == 0 then `hall_table: all good, {n} checks` else `hall_table: {bad} of {n} FAILED`)
process.exit(if bad == 0 then 0 else 1)
