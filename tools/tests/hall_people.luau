--!nocheck
-- lune run tools/tests/hall_people : looking at somebody in the real hall (server/HallPeople): the page tells the truth, everything is asked first, a no is a no, and a yes does what it says
local process = require("@lune/process")
local Mock = require("./mock")
local bad, n = 0, 0
local function ok(c, what) n += 1 if not c then bad += 1 print("FAIL " .. what) end end
local function wand(id, g, by) return { id = id, name = "The " .. id, wood = "oak", core = "feather", rune = "none", handle = "cord", pattern = "fern", grade = g, tier = "Fine", maker = by, no = 1, temper = 0, aff = { power = 0.3, precision = 0.3, care = 0.3, mischief = 0, nature = 0 }, value = 30, power = 9, length = 12 } end
local store = { CrookedWand_1 = {} }
for i = 1, 4 do store.CrookedWand_1["shop_" .. i] = { data = { v = 1, day = 6, stage = 3, coins = 300, serial = 9, materials = {}, wands = { ["w" .. i] = wand("w" .. i, 20 * i, "P" .. i) }, flags = { patterns = {} } } } end
local w = Mock.new({ seed = 5, job = 1, store = store, quiet = true })
w.env.game._p.PrivateServerId = "hallid"
local mem = w.env.game:GetService("MemoryStoreService")
rawset(mem, "GetHashMap", function() return { GetAsync = function(_, k) return if k == "hallid" then { kind = "hall" } else nil end, SetAsync = function() return true end, UpdateAsync = function() end, RemoveAsync = function() end } end)
rawset(mem, "GetSortedMap", function() return { GetAsync = function() end, SetAsync = function() return true end, UpdateAsync = function() end, RemoveAsync = function() end, GetRangeAsync = function() return {} end } end)
w.boot()
w.run(6)
local Players, Combat, Duel, Maps, State = w.require("src/server/Players.luau"), w.require("src/server/Combat.luau"), w.require("src/server/HallDuel.luau"), w.require("src/server/Maps.luau"), w.require("src/server/State.luau")
local V = w.env.Vector3
local view, ask, on, page, slips = {}, {}, {}, {}, {}
local ps = {}
for i = 1, 5 do
	ps[i] = w.join("P" .. i, i)
	w.on(ps[i], function(name, a, b)
		if name == "Duel" then if type(a) == "table" and a.ask then ask[i] = a.ask else view[i] = a end end
		if name == "Person" then page[i] = a end
		if name == "Slip" then slips[i] = if a.gone then nil else a end
		if name == "MissionCue" and a == "combat" then on[i] = b.on end
	end)
end
w.run(14)
local People, Hall, Table = w.require("src/server/HallPeople.luau"), w.require("src/server/Hall.luau"), w.require("src/server/TradeTable.luau")
local function press(i, j, what) w.send(ps[i], "Person", tostring(j), what) w.run(0.7) end
local function answer(i, yes) local a = slips[i] slips[i] = nil w.send(ps[i], "Slip", a.id, yes) w.run(0.7) end
local pr = Players.root(ps[2]):FindFirstChild("Person")
ok(pr and pr.ObjectText == "P2", "one can say hello to him")
pr.Triggered:Fire(ps[1]) w.run(0.2)
local v = page[1]
ok(v and v.name == "P2" and v.shop.stage == 3 and v.shop.day == 6 and v.wand.name == "The w2" and v.rank >= 1 and v.can.trade and v.can.duel and v.join == "invite", "the page tells the truth")
press(1, 5, "look") ok(page[1].name == "P5" and page[1].shop == nil and not page[1].can.trade, "he has no shop: nothing to trade")
press(1, 5, "trade") ok(slips[5] == nil, "and it cannot be asked")
press(1, 1, "trade") press(1, 77, "duel") w.send(ps[1], "Person", {}, 5) w.run(0.3) ok(slips[1] == nil, "rubbish")
-- a trade
press(1, 2, "trade") ok(slips[2] and string.find(slips[2].title, "P1 wants to trade"), "he is asked")
press(3, 2, "trade") ok(string.find(slips[2].title, "P1"), "one question at a time")
ok(Table.seated("1") == nil and Table.seated("2") == nil, "nobody sits before he has said yes")
w.send(ps[3], "Slip", slips[2].id, true) w.run(0.3) ok(Table.seated("2") == nil, "nobody answers for him")
answer(2, false) press(1, 2, "trade") ok(slips[2] == nil, "no is no, for a while")
press(1, 3, "trade") answer(3, true) ok(Table.seated("1") == 1 and Table.seated("3") == 1, "yes: both sit at the first free table")
press(2, 1, "look") ok(not page[2].can.trade and not page[2].can.duel, "who sits at the table is busy")
Table.rise(ps[1]) Table.rise(ps[3]) w.run(4)
-- along to the shop
press(1, 4, "join") ok(slips[4] and not Hall.party(ps[1]), "asked along: nothing has happened yet")
answer(4, true) ok(Hall.party(ps[1]) and Hall.party(ps[1]).leader == ps[1] and Hall.party(ps[4]) == Hall.party(ps[1]), "yes: a carriage, and he sits in it")
press(2, 1, "look") ok(page[2].join == "ask", "his carriage has room")
press(2, 1, "join") w.run(0.8) ok(slips[1] and string.find(slips[1].title, "P2 asks to come"), "its owner is asked")
press(2, 1, "look") ok(page[2].join == "asked" and not page[2].can.join, "and that is seen")
answer(1, true) ok(#Hall.party(ps[1]).members == 3, "yes")
press(3, 4, "join") w.run(0.8) ok(slips[1] ~= nil and slips[4] == nil, "asked of a guest: it is the owner who decides") answer(1, false) ok(#Hall.party(ps[1]).members == 3 and not Hall.party(ps[1]).asks[ps[3]], "no")
Hall.leave(ps[1]) w.run(1)
-- time, and going home
press(2, 3, "join") ok(slips[3] ~= nil, "asked") w.run(20) ok(slips[3] == nil and not Hall.party(ps[2]), "no answer is a no, and the slip goes away")
press(2, 4, "trade") w.leave(ps[2]) w.run(1) ok(slips[4] == nil, "he who asked has gone home: so has the question")
-- gestures
local function anim(i) return ps[i]:GetAttribute("Anim") end
w.send(ps[1], "Greet", "bow") w.run(0.3) ok(anim(1) == "bow", "he bows") w.send(ps[1], "Greet", "wave") w.run(0.2) ok(anim(1) == "bow", "one after the other") w.run(2.5) ok(anim(1) == "idle", "and stands again")
w.send(ps[3], "Greet", "present") w.run(0.3) ok(anim(3) == "present" and type(ps[3]:GetAttribute("Holding")) == "string", "his wand is in his hand") w.run(4) ok(anim(3) == "idle" and ps[3]:GetAttribute("Holding") == nil, "and away again")
w.send(ps[5], "Greet", "present") w.run(0.3) ok(anim(5) == "idle", "nobody shows a wand he has not got")
for _, r in { "down", "work", 7, {} } do w.send(ps[1], "Greet", r) w.run(0.1) end ok(anim(1) == "idle", "only these four")
do -- two messages of one name would answer each other's questions (2 Jan: "Ask" was there twice)
	local seen = {}
	for nm in string.gmatch(require("@lune/fs").readFile("src/shared/Net.luau"), '\n\t"(%w+)",') do ok(not seen[nm], "Net has two of the name " .. nm) seen[nm] = true end
end
-- a master and his apprentice
local Saves, Teach = w.require("src/server/HallSaves.luau"), w.require("src/shared/Teach.luau")
ok(Teach.may(4, 1) == "takes" and Teach.may(1, 5) == "learns" and Teach.may(4, 4) == nil and Teach.may(3, 1) == nil and Teach.may(4, 3) == nil and Teach.may(nil, 1) == nil, "who may teach whom")
press(3, 4, "look") ok(page[3].teach == nil and not page[3].can.teach, "two beginners")
press(3, 4, "teach") ok(slips[4] == nil, "cannot be asked")
Saves.change("3", function(s) s.stage, s.flags.sold, s.flags.missions = 6, 400, { oak = { n = 5 }, wood = { n = 5 }, bridge = { n = 3 }, glade = { n = 3 } } end)
press(3, 4, "look") ok(page[3].teach == "takes", "a Master may take a beginner on") press(4, 3, "look") ok(page[4].teach == "learns", "and a beginner may ask")
press(3, 4, "teach") ok(slips[4] and string.find(slips[4].title, "apprentice") and Saves.saveOf("4").guild == nil, "asked first")
answer(4, true) w.run(5)
local function bond(i) return Teach.of(Saves.saveOf(tostring(i))) end
ok(bond(3) and bond(3).who == "4" and bond(3).as == "apprentice" and bond(4) and bond(4).who == "3" and bond(4).as == "master", "both books say so")
local S2 = store.CrookedWand_1
ok(S2.shop_3.data.guild.teach.who == "4" and S2.shop_4.data.guild.teach.who == "3" and S2.shop_3.pending == nil, "and it is written down")
ok(Teach.bonus(Saves.saveOf("3"), "4") == Teach.MORE and Teach.bonus(Saves.saveOf("4"), "3") == Teach.MORE and Teach.bonus(Saves.saveOf("3"), "1") == 1, "better paid, and only with each other")
ok(Teach.of(Saves.saveOf("4"), 3) == nil and Teach.of(Saves.saveOf("3"), 5) ~= nil, "a Maker has learnt it")
press(4, 3, "look") ok(page[4].bond == "master" and page[4].teach == "part", "seen on the page") press(4, 3, "teach") w.run(5) ok(bond(3) == nil and bond(4) == nil and S2.shop_3.data.guild.teach == nil, "they part, in both books")
-- a duel
press(3, 4, "duel") ok(ask[4] and ask[4].name == "P3", "a duel is asked the same way") w.send(ps[4], "Duel", "yes") w.run(0.5) ok(view[1] and view[1].state == "count", "and fought")
for _, x in w.problems do if not string.find(x, "Link]") then ok(false, "warned: " .. x) end end
print(if bad == 0 then `hall_people: all good, {n} checks` else `hall_people: {bad} of {n} FAILED`)
process.exit(if bad == 0 then 0 else 1)
