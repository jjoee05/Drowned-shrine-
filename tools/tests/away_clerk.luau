--!nocheck
-- lune run tools/tests/away_clerk : the Guild Clerk's words, then the real hall server with him in it (run world/build first). Owner: front.
local process = require("@lune/process")
local Mock = require("./mock")
local Words = require("../../src/shared/ClerkWords")
local bad, n = 0, 0
local function ok(c, what) n += 1 if not c then bad += 1 print("FAIL " .. what) end end
-- words
local seen = {}
for _, l in Words.LIST do
	ok(not seen[l[1]], "twice the same id " .. l[1]) seen[l[1]] = true
	ok(#l[3] <= 190, l[1] .. " is too long to read on a phone: " .. #l[3])
	ok(not string.find(l[3], "\u{2014}"), l[1] .. " has a dash")
end
ok(#Words.LIST + #Words.TALK >= 30, "thirty lines at least: " .. #Words.LIST + #Words.TALK)
ok(Words.pick(nil, {}, 0) == "noshop" and Words.pick("rubbish", nil, nil) == "noshop", "somebody without a shop")
local full = { day = 30, stage = 6, coins = 2500, wands = { a = { name = "The Kindly Willow", grade = 97, exploded = true } }, guild = { orders = { x = 1 } },
	flags = { sold = 90, duels = 2, finaleWon = true, mailN = 2, seven = { 1, 2, 3, 4, 5, 6, 7 }, makers = {}, missions = {} } }
for i = 1, 13 do full.flags.makers["m" .. i] = true end
for _, k in { "oak", "wood", "bridge", "glade", "church", "cliffs", "dragon" } do full.flags.missions[k] = { n = 1 } end
local function all(save)
	local told, got = {}, {}
	for k = 1, 80 do
		local id, text = Words.pick(save, told, k)
		ok(type(text) == "string" and not string.find(text, "[{}]") and not string.find(text, "nil"), "a hole in a line: " .. tostring(text))
		if not id then return got, k end
		ok(not told[id], "told twice: " .. id)
		told[id] = true got[id] = text
	end
	ok(false, "he never runs out") return got
end
local a = all(full)
ok(a.over and a.thirteen and a.dragon and a.shop6 and a.best95 and not a.cart and not a.noshop and not a.shops1, "the old hand hears about what he has done")
local b = all({ day = 2, stage = 1, coins = 30, wands = {}, flags = {} })
ok(b.cart and not b.stamp and not b.over and not b.seven, "a beginner hears nothing of the end")
ok(all({ day = 9, stage = 3, flags = { makers = { m1 = true, m2 = true, m3 = true, m4 = true, m5 = true, m6 = true, m7 = true } } }).shops7:sub(1, 5) == "Seven", "numbers begin with a capital")
local _, t1 = Words.pick(full, setmetatable({}, { __index = function() return true end }), 1)
local _, t2 = Words.pick(full, setmetatable({}, { __index = function() return true end }), 2)
ok(t1 ~= t2, "small talk changes")
-- the hall
local S = {}
local store = { CrookedWand_1 = S }
for i = 1, 3 do S["shop_" .. i] = { data = { v = 1, day = 6, stage = 3, coins = 300, serial = 9, materials = {}, wands = {}, flags = {} } } end
local w = Mock.new({ seed = 5, job = 1, store = store, quiet = true })
w.env.game._p.PrivateServerId = "hallid"
w.env.game:GetService("Players")._p.MaxPlayers = 12
local M = w.env.game:GetService("MemoryStoreService")
rawset(M, "GetHashMap", function() return { GetAsync = function(_, k) return if k == "hallid" then { kind = "hall" } else nil end, SetAsync = function() return true end, UpdateAsync = function() end, RemoveAsync = function() end } end)
rawset(M, "GetSortedMap", function() return { GetAsync = function() end, SetAsync = function() return true end, UpdateAsync = function() end, RemoveAsync = function() end, GetRangeAsync = function() return {} end } end)
w.boot() w.run(8)
local Players, Net = w.require("src/server/Players.luau"), w.require("src/shared/Net.luau")
local said = {}
local fire = Net.fire
Net.fire = function(p, name, x, ...) if name == "Dialogue" and x.speaker == Words.NAME then local u = Players.uid(p) said[u] = said[u] or {} table.insert(said[u], x.text) end return fire(p, name, x, ...) end
local Clerk = w.require("src/server/HallClerk.luau")
local ps = { w.join("Jo", 1), w.join("Al", 2), w.join("Bo", 9) }
w.run(12)
local Room = w.require("src/server/HallRoom.luau")
if not Clerk._here() then Room.start() w.run(10) end
local him = Clerk._here()
ok(him ~= nil and him.Parent ~= nil, "he stands at his desk")
if him then
	local V = w.env.Vector3
	local function go(p, d) local r = Players.root(p) r.CFrame = w.env.CFrame.new(him.Position + V.new(0, 0, -d)) end
	for _, p in ps do go(p, 60) end
	w.run(2) ok(next(said) == nil, "he does not shout across the hall")
	go(ps[1], 6) go(ps[2], 6) w.run(24)
	ok(said["1"] and #said["1"] == 1 and said["2"] and #said["2"] == 1 and not said["9"], "each is greeted once, one after the other, and only he reads it")
	ok(w.trigger(ps[1], Words.NAME), "one can ask for more") w.run(9)
	ok(#said["1"] == 2 and said["1"][1] ~= said["1"][2] and #said["2"] == 1, "and hears something new")
	go(ps[3], 6) w.run(26)
	ok(said["9"] and string.find(said["9"][1], "No shop") ~= nil, "a stranger without a shop is not left standing")
	w.leave(ps[1]) w.run(8)
	local kept = S.shop_1.data.flags.clerk
	ok(type(kept) == "table" and kept.first and kept.shop3, "what he has heard is in his save")
	said["1"] = nil
	local again = w.join("Jo", 1) w.run(8) go(again, 6) w.run(12)
	ok(said["1"] and not string.find(said["1"][1], "Wipe your feet"), "next time he is not told to wipe his feet")
end
for _, x in w.problems or {} do if not string.find(x, "Link]") then ok(false, "warned: " .. x) end end
print(if bad == 0 then `away_clerk: all good, {n} checks, {#Words.LIST + #Words.TALK} lines` else `away_clerk: {bad} of {n} FAILED`)
process.exit(if bad == 0 then 0 else 1)
