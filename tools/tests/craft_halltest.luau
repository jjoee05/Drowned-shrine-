--!nocheck
-- lune run tools/tests/craft_halltest : the owner's test hall (server/HallTest), with the real hall and the real map (run world/build first). His save is read and never written; in a real hall there is nothing of it. Owner: craft. Made after hall_room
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
	local s = Saves.saveOf("1")
	ok(State.data.phase == "Hall" and T.owner == "1" and s ~= nil, "the test hall stands, and his bag is open")
	ok(s and s.coins >= 500 and s.wands.test6 and s.wands.order1 and s.wands.w1_1, "a purse, wands of every kind, and his own things")
	ok((p:GetAttribute("Rank") or 0) >= 4 and p:GetAttribute("TourOK") == true, "a Master, with the card")

	local k = 0 for _ in w.require("src/server/HallMates.luau").list do k += 1 end
	ok(k == 3, "and three to play with: " .. k)
	for _, what in { "shields", "apprentice", "master", "rank", "orders", "bag", "case", "shields", "nonsense" } do act.HallTest(p, what) w.run(0.5) end
	ok(p:GetAttribute("Rank") == 5, "ranks tried on show on his lapel")
	local root = Players.root(p)
	local door = w.require("src/server/Maps.luau").marker("LaneDoor", "Area_hall").Position -- wherever the hall has been built
	for i = 1, #T.ROUND do -- round the hall: he stands on the floor in front of each thing, never in it
		act.HallTest(p, "next") w.run(0.3)
		local at = root and root.Position
		ok(at and at.Y > 0.5 and at.Y < 6 and math.abs(at.X - door.X) < 60 and at.Z > door.Z - 2 and at.Z < door.Z + 100, T.ROUND[i][1] .. ": where does he stand? " .. tostring(at))
	end
	local Hall, Board, W = w.require("src/server/Hall.luau"), w.require("src/server/HallBoard.luau"), w.require("src/server/HallGuest.luau").WREN -- the shop on the Board
	if not Hall.parties[W] then w.run(10) end
	ok(#Board.view(p).shops == 1, "a shop on the Board")
	Hall.ask(p, W) w.run(6)
	ok(Board.view(p).mine ~= nil, "Wren lets him in")
	Board.ready[p] = true w.run(6)
	ok(Board.view(p).mine and Board.view(p).mine.going, "and drives when he is ready") w.run(4)
	ok(Board.view(p).mine == nil and p.Parent ~= nil, "he stands in the hall again")
	w.run(130) -- two rounds of the hall's own writing
	Room.away({ p }) w.run(2)
	ok(flat(S.shop_1.data) == before and S.shop_1.lock == nil, "HIS SAVE IS AS IT WAS")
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
	ok(next(w.require("src/server/HallMates.luau").list) == nil, "a real hall: nobody stands in for anybody")
	ok(T.owner == nil and act.HallTest == nil and p:GetAttribute("TourOK") == nil, "a real hall: no card")
	local s = Saves.saveOf("1")
	ok(s and s.coins == S.shop_1.data.coins and not s.wands.test1 and S.shop_1.lock ~= nil, "no gifts, and the real store under its lock")
end
print(if bad == 0 then `craft_halltest: all good, {n} checks` else `craft_halltest: {bad} of {n} FAILED`)
process.exit(if bad == 0 then 0 else 1)
