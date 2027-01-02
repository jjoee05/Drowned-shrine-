--!nocheck
-- lune run tools/tests/hands_hallboard : a shop on the Board of the test hall (server/HallTestBoard), and none in a real hall. Set up as the owner's test hall (server/HallTest), with the real hall and the real map (run world/build first). His save is read and never written; in a real hall there is nothing of it. Owner: craft. Made after hall_room
local process = require("@lune/process")
local Mock = require("./mock")
local bad, n = 0, 0
local function ok(c, what) n += 1 if not c then bad += 1 print("FAIL " .. what) end end
local function copy(v) if type(v) ~= "table" then return v end local r = {} for k, x in v do r[k] = copy(x) end return r end
local function wand(id, g, by) return { id = id, name = "The " .. id, wood = "oak", core = "feather", rune = "none", handle = "cord", pattern = "fern", grade = g, tier = "Fine", maker = by, no = 1, temper = 0, aff = {}, value = 30, power = 9, length = 12 } end
local function flat(t) if type(t) ~= "table" then return tostring(t) end local k = {} for a in t do table.insert(k, a) end table.sort(k, function(a, b) return tostring(a) < tostring(b) end) local s = "{" for _, a in k do s ..= tostring(a) .. "=" .. flat(t[a]) .. "," end return s .. "}" end
-- 1. the test hall
do
	local store = { CrookedWand_1 = {} }
	local S = store.CrookedWand_1
	for i = 1, 1 do S["shop_" .. i] = { data = { v = 1, day = 6, stage = 3, coins = 300, serial = 9, materials = { oak = 5, feather = 4 }, wands = { ["w1_" .. i] = wand("w1_" .. i, 40 + i, "P" .. i) }, flags = { patterns = {} } } } end
	local before = flat(S.shop_1.data)
	local w = Mock.new({ seed = 5, job = 1, store = store, quiet = true })
	w.env.game._p.PrivateServerId = "hallid"
	w.env.game:GetService("Players")._p.MaxPlayers = 12
	rawset(w.env.game:GetService("MemoryStoreService"), "GetHashMap", function() return { GetAsync = function(_, k) return if k == "hallid" then { kind = "hall", test = "1" } else nil end, SetAsync = function() return true end, UpdateAsync = function() end, RemoveAsync = function() end } end)
	rawset(w.env.game:GetService("MemoryStoreService"), "GetSortedMap", function() return { GetAsync = function() end, SetAsync = function() return true end, UpdateAsync = function() end, RemoveAsync = function() end, GetRangeAsync = function() return {} end } end)
		w.boot()
	w.run(8)
	local State, Players, Net = w.require("src/server/State.luau"), w.require("src/server/Players.luau"), w.require("src/shared/Net.luau")
	local act, on = {}, Net.on
	Net.on = function(name, fn) act[name] = fn return on(name, fn) end
	local Room, Saves, T = w.require("src/server/HallRoom.luau"), w.require("src/server/HallSaves.luau"), w.require("src/server/HallTest.luau")
	local p = w.join("P1", 1)
	w.run(3)
	Room.start()
	w.run(14)
	local seen, real = nil, Net.fire
	Net.fire = function(q, name, v, ...) if name == "Board" then seen = v end return real(q, name, v, ...) end
	local Board, G, Hall = w.require("src/server/HallBoard.luau"), w.require("src/server/HallTestBoard.luau"), w.require("src/server/Hall.luau")
	local function shop(v) for _, q in v.shops do if q.uid == "stand_in" then return q end end return nil end
	local function look() return Board.view(p) end
	local function press(...) act.Board(p, ...) w.run(0.4) end
	ok(shop(look()) ~= nil, "a shop hangs on the Board")
	press("ask", "stand_in")
	ok(shop(look()) and shop(look()).asked and look().mine == nil, "asked, and he waits for a yes")
	w.run(3)
	local m = look().mine
	ok(m and m.uid == "stand_in" and #m.folk == 3 and not m.lead and not m.ready, "let in: three in the carriage, and nobody is driven before he says so")
	w.run(20)
	ok(look().mine and not look().mine.going, "it waits for him")
	press("ready", true) press("ready", false) w.run(6)
	ok(look().mine and not look().mine.going and not look().mine.ready, "ready, and then not: it stays")
	press("ready", true)
	w.run(3)
	ok(look().mine and look().mine.going, "it drives when he is ready")
	w.run(12)
	ok(look().mine == nil and shop(look()) ~= nil and not shop(look()).asked and p.Parent ~= nil, "and it brings him back: he can ask again")
	press("ask", "stand_in") w.run(3) press("leave")
	ok(look().mine == nil and shop(look()) ~= nil, "he may get out again")
	press("call") w.run(1)
	ok(look().mine and look().mine.lead and #look().mine.asks == 0, "his own carriage, a real one")
	w.run(5)
	ok(#look().mine.asks == 1, "somebody asks to come along")
	press("take", "stand_guest")
	ok(#look().mine.asks == 0 and #look().mine.folk == 2, "let in")
	local q = Hall.party(p)
	ok(q and #q.members == 1, "no stand-in sits in the real party")
	press("leave") w.run(1)
	ok(look().mine == nil and shop(look()) ~= nil, "put away again")
	press("call") w.run(6) press("no", "stand_guest") w.run(6)
	ok(#look().mine.asks == 0, "a no is a no")
end
-- 2. a real hall
do
	local store = { CrookedWand_1 = {} }
	local S = store.CrookedWand_1
	for i = 1, 1 do S["shop_" .. i] = { data = { v = 1, day = 6, stage = 3, coins = 300, serial = 9, materials = { oak = 5, feather = 4 }, wands = { ["w1_" .. i] = wand("w1_" .. i, 40 + i, "P" .. i) }, flags = { patterns = {} } } } end
	local before = flat(S.shop_1.data)
	local w = Mock.new({ seed = 5, job = 1, store = store, quiet = true })
	w.env.game._p.PrivateServerId = "hallid"
	w.env.game:GetService("Players")._p.MaxPlayers = 12
	rawset(w.env.game:GetService("MemoryStoreService"), "GetHashMap", function() return { GetAsync = function(_, k) return if k == "hallid" then { kind = "hall" } else nil end, SetAsync = function() return true end, UpdateAsync = function() end, RemoveAsync = function() end } end)
	rawset(w.env.game:GetService("MemoryStoreService"), "GetSortedMap", function() return { GetAsync = function() end, SetAsync = function() return true end, UpdateAsync = function() end, RemoveAsync = function() end, GetRangeAsync = function() return {} end } end)
		w.boot()
	w.run(8)
	local State, Players, Net = w.require("src/server/State.luau"), w.require("src/server/Players.luau"), w.require("src/shared/Net.luau")
	local act, on = {}, Net.on
	Net.on = function(name, fn) act[name] = fn return on(name, fn) end
	local Room, Saves, T = w.require("src/server/HallRoom.luau"), w.require("src/server/HallSaves.luau"), w.require("src/server/HallTest.luau")
	local p = w.join("P1", 1)
	w.run(3)
	Room.start()
	w.run(14)
	local Board = w.require("src/server/HallBoard.luau")
	ok(Board.guest == nil, "a real hall: nobody pretends")
	local v = Board.view(p)
	ok(#v.shops == 0 and v.mine == nil, "and no shop that is not there")
	act.Board(p, "ask", "stand_in") w.run(6)
	ok(Board.view(p).mine == nil, "asking for it does nothing")
end
print(if bad == 0 then `hands_hallboard: all good, {n} checks` else `hands_hallboard: {bad} of {n} FAILED`)
process.exit(if bad == 0 then 0 else 1)
