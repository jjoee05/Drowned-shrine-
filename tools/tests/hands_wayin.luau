--!nocheck
-- lune run tools/tests/hands_wayin : the owner's way into the test hall from the FIRST screen (server/Demo "hall") and back to it (Jamie, 2 Jan 16:02: "I can't see 'levels list' to get to the guild hall"). Owner: hands
local process, R = require("@lune/process"), require("@lune/roblox")
local Mock = require("./mock")
local bad, n = 0, 0
local function ok(c, what) n += 1 if not c then bad += 1 print("FAIL " .. what) end end
local function world(opts, note, id)
	local w = Mock.new(opts)
	local log = { notes = {}, went = {}, kicked = 0 }
	if id then w.env.game._p.PrivateServerId = id end
	w.env.game._p.CreatorType, w.env.game._p.CreatorId, w.env.game._p.PlaceId = R.Enum.CreatorType.User, 1, 77
	rawset(w.env.game:GetService("MemoryStoreService"), "GetHashMap", function() return { GetAsync = function() return note end, SetAsync = function(_, k, v) log.notes[k] = v return true end } end)
	rawset(w.env.game:GetService("MemoryStoreService"), "GetSortedMap", function() return { GetAsync = function() end, SetAsync = function() return true end, UpdateAsync = function() end, RemoveAsync = function() end, GetRangeAsync = function() return {} end } end)
	local T = w.env.game:GetService("TeleportService")
	rawset(T, "ReserveServer", function() return "code1", "srv1" end)
	rawset(T, "TeleportAsync", function(_, place, who, o) table.insert(log.went, { place = place, who = who, code = o and o.ReservedServerAccessCode, opts = o ~= nil }) end)
	local make = w.env.Instance.new
	w.env.Instance.new = function(class, parent) return if class == "TeleportOptions" then {} else make(class, parent) end
	return w, log
end
-- 1. the first screen: the owner and a guest stand there together
do
	local w, log = world({ seed = 3, quiet = true, demo = true })
	local act, Net = {}, w.require("src/shared/Net.luau")
	local on = Net.on
	Net.on = function(name, fn) act[name] = fn return on(name, fn) end
	w.boot()
	w.run(5)
	local jamie, guest = w.join("Jamie", 1), w.join("Guest", 2)
	w.run(50)
	ok(jamie:GetAttribute("TourOK") == true, "the owner is known on the first screen")
	ok(guest:GetAttribute("TourOK") == nil, "a guest is not")
	w.send(guest, "Demo", "hall") w.run(4)
	ok(#log.went == 0 and next(log.notes) == nil, "a guest who sends the word himself goes nowhere")
	w.send(jamie, "Demo", "hall") w.run(6)
	local note = log.notes.srv1
	ok(note and note.kind == "hall" and note.test == "1" and note.from == "demo", "a hall of his own, and where he came from is written down")
	if #log.went ~= 1 then print("went", #log.went) for _, q in w.problems do print("  ", string.sub(tostring(q), 1, 300)) end end
	ok(#log.went == 1 and #log.went[1].who == 1 and log.went[1].who[1] == jamie and log.went[1].code == "code1", "and he goes, alone, to that hall")
end
-- 2. the test hall he lands in: home leads to the first screen, not to a shop he never opened
for _, from in { "demo", "shop" } do
	local w, log = world({ seed = 5, job = 1, store = { CrookedWand_1 = {} }, quiet = true }, { kind = "hall", test = "1", from = if from == "demo" then "demo" else nil }, "hallid")
	w.env.game:GetService("Players")._p.MaxPlayers = 12
	w.boot()
	w.run(8)
	local p = w.join("P1", 1)
	w.run(3)
	w.require("src/server/HallRoom.luau").start()
	w.run(14)
	ok(p:GetAttribute("TourOK") == true, from .. ": he is in, without ever having had a shop")
	ok(w.workspace:GetAttribute("HallFrom") == (if from == "demo" then "demo" else nil), from .. ": the card knows the way back")
	w.env.task.spawn(w.require("src/server/HallTest.luau").home, p)
	w.run(4)
	ok(#log.went == 1 and log.went[1].place == 77 and (log.went[1].opts == (from == "shop")), from .. ": home: " .. (if from == "demo" then "the first screen, any server of it" else "his own shop, a server of its own"))
end
print(if bad == 0 then `hands_wayin: all good, {n} checks` else `hands_wayin: {bad} of {n} FAILED`)
process.exit(if bad == 0 then 0 else 1)
