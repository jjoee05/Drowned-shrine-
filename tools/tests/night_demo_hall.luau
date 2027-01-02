--!nocheck
-- lune run tools/tests/night_demo_hall   from the FIRST screen (the demo server) straight into the owner's test hall: for the owner, and for nobody else. Owner: nights
local process = require("@lune/process")
local Mock = require("./mock")
local bad, n = 0, 0
local function ok(c, what) n += 1 if not c then bad += 1 print("FAIL " .. what) end end
local w = Mock.new({ seed = 3, modules = {}, quiet = true, demo = true })
local g = w.env.game
g._p.CreatorType, g._p.CreatorId = w.env.Enum.CreatorType.User, 7
local note, trips, refuse = nil, {}, 0
rawset(g:GetService("MemoryStoreService"), "GetHashMap", function() return { GetAsync = function() end, SetAsync = function(_, k, v) note = { k = k, v = v } return true end } end)
local t = g:GetService("TeleportService")
rawset(t, "ReserveServer", function() return "code1", "srv1" end)
rawset(t, "TeleportAsync", function(_, _, who, o) if refuse > 0 then refuse -= 1 error("no", 0) end for _, p in who do table.insert(trips, { p = p.UserId, code = o.ReservedServerAccessCode }) end end)
local make = w.env.Instance.new
w.env.Instance.new = function(class, parent) return if class == "TeleportOptions" then {} else make(class, parent) end
w.boot()
w.run(6)
local him, other = w.join("Jamie", 7), w.join("Somebody", 8)
w.run(6)
ok(him:GetAttribute("TourOK") == true, "he is known on the first screen")
ok(other:GetAttribute("TourOK") == nil, "and nobody else is")
w.send(other, "Demo", "hall") w.run(4)
ok(#trips == 0 and note == nil, "somebody else presses what he cannot see: nothing")
w.send(him, "Demo", "hall") w.run(4)
ok(note and note.k == "srv1" and note.v.kind == "hall" and note.v.test == "7", "a hall of his own, with the note that says so")
ok(#trips == 1 and trips[1].p == 7 and trips[1].code == "code1", "and he is on his way, alone")
w.run(20)
refuse = 9
w.send(him, "Demo", "hall") w.run(8)
ok(#trips == 1, "Roblox says no")
refuse = 0
w.send(him, "Demo", "hall") w.run(6)
ok(#trips == 2, "and he may press again")
print(if bad == 0 then `night_demo_hall: all good, {n} checks` else `night_demo_hall: {bad} of {n} FAILED`)
process.exit(if bad == 0 then 0 else 1)
