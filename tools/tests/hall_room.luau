--!nocheck
-- lune run tools/tests/hall_room : the real hall server with the real map (run world/build first): everybody's save opens, each has his case, two sit down at a table and trade, one leaves by the carriage, and his own shop then holds what he was given
local process = require("@lune/process")
local Mock = require("./mock")
local bad, n = 0, 0
local function ok(c, what) n += 1 if not c then bad += 1 print("FAIL " .. what) end end
local function copy(v) if type(v) ~= "table" then return v end local r = {} for k, x in v do r[k] = copy(x) end return r end
local function wand(id, g, by) return { id = id, name = "The " .. id, wood = "oak", core = "feather", rune = "none", handle = "cord", pattern = "fern", grade = g, tier = "Fine", maker = by, no = 1, temper = 0, aff = {}, value = 30, power = 9, length = 12 } end
local store = { CrookedWand_1 = {} }
local S = store.CrookedWand_1
for i = 1, 11 do S["shop_" .. i] = { data = { v = 1, day = 6, stage = 3, coins = 300, serial = 9, materials = { oak = 5, feather = 4 }, wands = { ["w1_" .. i] = wand("w1_" .. i, 40 + i, "P" .. i) }, flags = { patterns = {} } } } end
local w = Mock.new({ seed = 5, job = 1, store = store, quiet = true })
w.env.game._p.PrivateServerId = "hallid"
w.env.game:GetService("Players")._p.MaxPlayers = 12
rawset(w.env.game:GetService("MemoryStoreService"), "GetHashMap", function() return { GetAsync = function(_, k) return if k == "hallid" then { kind = "hall" } else nil end, SetAsync = function() return true end, UpdateAsync = function() end, RemoveAsync = function() end } end)
rawset(w.env.game:GetService("MemoryStoreService"), "GetSortedMap", function() return { GetAsync = function() end, SetAsync = function() return true end, UpdateAsync = function() end, RemoveAsync = function() end, GetRangeAsync = function() return {} end } end)
w.boot()
w.run(8)
local State, Players, Net = w.require("src/server/State.luau"), w.require("src/server/Players.luau"), w.require("src/shared/Net.luau")
ok(State.data.phase == "Hall", "it is the hall")
local wall, tell = nil, {}
local all, fire = Net.all, Net.fire
Net.all = function(name, a, d, ...) if name == "Case" then wall = d end return all(name, a, d, ...) end
Net.fire = function(p, name, a, ...) if name == "Trade" then tell[Players.uid(p)] = a end return fire(p, name, a, ...) end
local act = {}
local on = Net.on
Net.on = function(name, fn) act[name] = fn return on(name, fn) end
local Room, Saves, Cases = w.require("src/server/HallRoom.luau"), w.require("src/server/HallSaves.luau"), w.require("src/server/WallCases.luau")
local ps = {}
for i = 1, 6 do ps[i] = w.join("P" .. i, i) end
w.run(3)
Room.start()
for i = 7, 12 do ps[i] = w.join("P" .. i, i) end -- the twelfth has no shop
w.run(14)
local open, cases = 0, 0
for i = 1, 12 do if Saves.saveOf(tostring(i)) then open += 1 end end
for i = 1, 12 do if wall and wall[tostring(i)] and wall[tostring(i)].wand then cases += 1 end end
ok(open == 11 and cases == 11, `eleven saves are open, eleven cases filled: {open}, {cases}`)
ok(type(ps[1]:GetAttribute("Rank")) == "number" and ps[1]:GetAttribute("Makers") ~= nil and ps[12]:GetAttribute("Rank") == nil, "rank and shields are known as soon as a save is open")
ok(wall["101"] and wall["101"].wand.grade == 51 and wall["103"].wand.grade == 49, "the three best on the plinths")
ok(w.trigger(ps[12], "Trading table") and tell["12"] == nil, "no shop, no bag: he cannot sit")
Players.root(ps[1]).CFrame = w.require("src/server/Maps.luau").marker("Trade1A", "Area_hall") w.trigger(ps[1], "Trading table") w.run(0.5)
ok(tell["1"] and tell["1"].state == "waiting", "the first sits down")
local T = w.require("src/server/TradeTable.luau")
T.rise(ps[1]) w.run(0.3)
ok(T.sit(ps[1], 1) and T.sit(ps[2], 1), "two at the first table")
act.Trade(ps[1], "lay", { kind = "wand", id = "w1_1", n = 1 }) act.Trade(ps[2], "lay", { kind = "coins", id = "coins", n = 50 })
w.run(1.2)
act.Trade(ps[1], "seal", { rev = tell["1"].rev }) act.Trade(ps[2], "seal", { rev = tell["2"].rev })
w.run(8)
ok(Saves.saveOf("1").coins == 350 and next(Saves.saveOf("1").wands) == nil and Saves.saveOf("2").coins == 250, "a wand for fifty coins: " .. tostring(Saves.saveOf("1").coins))
do local t for _, q in Saves.saveOf("2").wands do if q.maker == "P1" then t = q end end ok(t and t.owned and t.owned[1].n == "P1" and t.owned[2].n == "P2", "the wand remembers both") end
ok(wall["1"] and wall["1"].wand == nil, "and the maker's glass is empty")
ok(S.shop_1.data.coins == 350 and S.shop_2.data.coins == 250 and S.shop_1.lock, "written down")
-- an order
do
	local C, got = w.require("src/shared/Commissions.luau"), nil
	local f2 = Net.fire
	Net.fire = function(p, name, a, ...) if name == "Commission" and p == ps[7] then got = a end return f2(p, name, a, ...) end
	act.Board(ps[7], "orders") w.run(0.5)
	ok(got and got.open, "the Clerk's cards open from the board")
	local o = C.orders(C.day(w.require("src/server/CommissionDesk.luau").time()))[1]
	Saves.change("7", function(s) s.wands.fit = wand("fit", 99, "P7") s.wands.fit.wood, s.wands.fit.core = o.wood, o.core or "feather" end)
	local was = Saves.saveOf("7").coins
	w.spawn(function() act.Commission(ps[7], { order = o.id, wand = "fit" }) end) w.run(4)
	ok(got and got.paid and Saves.saveOf("7").coins > was and not Saves.saveOf("7").wands.fit and S.shop_7.data.coins == Saves.saveOf("7").coins, "and one is filled, paid and written down")
end
-- the Board: one calls, a stranger asks, he is let in, and nobody is driven off before he has said that he is ready
local B, Hall = w.require("src/server/HallBoard.luau"), w.require("src/server/Hall.luau")
local function press(i, a, d) act.Board(ps[i], a, d) w.run(0.4) end
local function seen(i) return B.view(ps[i]) end
ok(w.trigger(ps[3], "Read the board"), "one reads it") w.run(0.2)
ok(#seen(3).shops == 0 and not seen(3).mine, "nobody goes out yet")
press(4, "call") ok(seen(4).mine and seen(4).mine.lead and #seen(3).shops == 1 and seen(3).shops[1].stage == 3 and seen(3).shops[1].day == 6, "his notice hangs there, with his shop on it")
press(3, "ask", "4") ok(seen(3).shops[1].asked and seen(4).mine.asks[1].uid == "3" and not seen(3).mine, "a stranger has to ask")
press(4, "no", "3") ok(#seen(4).mine.asks == 0 and not seen(3).shops[1].asked, "no is no")
press(3, "ask", "4") press(5, "take", "3") ok(not seen(3).mine, "only the owner lets in")
press(4, "take", "3") ok(seen(3).mine and #seen(4).mine.folk == 2 and seen(3).mine.uid == "4", "let in")
press(4, "go") ok(Hall.parties[ps[4]] and not Hall.parties[ps[4]].going and seen(4).mine.may == false and seen(4).mine.wait > 20, "not before he is ready")
press(3, "go") press(3, "ready", "yes") ok(seen(4).mine.may == false, "nonsense is not a yes, and a guest does not drive")
press(3, "ready", true) ok(seen(4).mine.may == true, "ready")
press(3, "ready", false) ok(seen(4).mine.may == false, "and not ready after all")
w.run(31) ok(seen(4).mine.may == true, "half a minute is long enough to wait for anybody")
press(3, "leave") ok(#seen(4).mine.folk == 1 and not seen(3).mine, "he gets out")
for i = 5, 8 do press(i, "ask", "4") press(4, "take", tostring(i)) end
ok(#seen(4).mine.folk == 4 and seen(8).mine == nil, "four, and no more")
press(4, 5, 7) press(4, "ask", {}) press(4, "take", 9e9) press(12, "call") ok(#seen(1).shops == 2, "rubbish is not answered")
press(4, "leave") ok(not seen(5).mine and #seen(1).shops == 1, "sent away")
press(12, "leave")
-- the carriage
local gone = false
w.spawn(function() Room.away({ ps[2] }) gone = true end) w.run(6)
ok(gone and S.shop_2.lock == nil and S.shop_2.data.coins == 250 and Saves.saveOf("2") == nil and wall["2"] == nil, "his save is given back before he drives")
w.spawn(function() Room.back({ ps[2] }) end) w.run(6)
ok(Saves.saveOf("2") and wall["2"] and S.shop_2.lock, "the carriage did not come: open again")
w.leave(ps[2]) w.run(6)
ok(S.shop_2.lock == nil, "he has left")
local q = Mock.new({ seed = 3, quiet = true, job = 9, store = store })
local Save, d = q.require("src/server/Save.luau"), nil
Save.init() q.spawn(function() d = Save.load(2) end) q.run(20)
local got = 0
for _, x in d and d.wands or {} do if x.maker == "P1" then got += 1 end end
ok(d and d.coins == 250 and got == 1, "and at home the wand by P1 is in his shop")
for i = 1, 12 do if i ~= 2 then w.leave(ps[i]) end end w.run(8)
local locked = 0
for i = 1, 11 do if i ~= 2 and S["shop_" .. i].lock then locked += 1 end end
ok(locked == 0, "the last one puts out the light: no lock is left")
for _, x in w.problems or {} do if not string.find(x, "Link]") then ok(false, "warned: " .. x) end end
print(if bad == 0 then `hall_room: all good, {n} checks` else `hall_room: {bad} of {n} FAILED`)
process.exit(if bad == 0 then 0 else 1)
