--!nocheck
-- lune run tools/tests/away_hallfolk : the six of the Guild Hall on the real hall server (run world/build first): they come, move, speak once to each, and go home when it is full. Owner: front.
local process = require("@lune/process")
local Mock = require("./mock")
local Folk = require("../../src/shared/HallFolkWords")
local bad, n = 0, 0
local function ok(c, what) n += 1 if not c then bad += 1 print("FAIL " .. what) end end
local ids, stay = {}, 0
for _, f in Folk.LIST do
	ok(not ids[f.id] and #f.lines >= 2, f.id .. ": two lines at least") ids[f.id] = true
	if f.stay then stay += 1 end
	for _, l in f.lines do ok(#l <= 150 and not string.find(l, "\u{2014}"), f.id .. " talks too long: " .. #l) end
end
ok(#Folk.LIST == 6 and Folk.keep(1) == 6 and Folk.keep(12) == stay and stay == 2, "six, and two when it is full")
-- the hall
local S = {}
local store = { CrookedWand_1 = S }
for i = 1, 12 do S["shop_" .. i] = { data = { v = 1, day = 6, stage = 3, coins = 300, serial = 9, materials = {}, wands = {}, flags = {} } } end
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
Net.fire = function(p, name, x, ...) if name == "Dialogue" then local u = Players.uid(p) said[u] = said[u] or {} table.insert(said[u], x.text) end return fire(p, name, x, ...) end
local F = w.require("src/server/HallFolk.luau")
local ps = { w.join("Jo", 1) }
w.run(12)
local function here() local c = 0 for _, e in F.here do if e.a.Parent then c += 1 end end return c end
if here() == 0 then w.require("src/server/HallRoom.luau").start() w.run(6) end
ok(here() == 6, "all six are in: " .. here())
local V = w.env.Vector3
local function go(p, x, z) local b = w.require("src/server/Maps.luau").marker("LaneDoor", "Area_hall").Position Players.root(p).CFrame = w.env.CFrame.new(b.X + x, 3, b.Z - 1.5 + z) end
local from = {} for i, e in F.here do from[i] = e.a.Position end
local hello = said["1"] and #said["1"] or 0 -- one arrives beside the porter
go(ps[1], 0, 60) w.run(1) hello = said["1"] and #said["1"] or 0 local most = {} for _ = 1, 40 do w.run(1) for i, e in F.here do most[i] = math.max(most[i] or 0, (e.a.Position - from[i]).Magnitude) end end
ok((said["1"] and #said["1"] or 0) == hello, "nobody shouts across the hall")
for i, e in F.here do
	local f, d = Folk.LIST[i], most[i]
	if f.act == "sweep" or f.act == "stroll" then ok(d > 1, f.id .. " never moved") else ok(d < 0.1, f.id .. " wandered off by " .. d) end
	ok(math.abs(e.a.Position.X - from[i].X) < 2, f.id .. " left the aisle")
end
go(ps[1], -7.4, 9) w.run(70)
ok(said["1"] and #said["1"] == 3, "the porter has three things to say, and says each once: " .. (said["1"] and #said["1"] or 0))
said["1"] = nil
go(ps[1], 19, 36) w.run(150)
local got = {} for _, t in said["1"] or {} do ok(not got[t], "said twice: " .. t) got[t] = true end
ok(got["It pulls left."] and got["You pull left."] and said["1"] and #said["1"] == 4 + 2 * #Folk.ROW, "the two makers: all of the row once: " .. (said["1"] and #said["1"] or 0))
for i = 2, 12 do ps[i] = w.join("P" .. i, i) end
w.run(40)
ok(here() == 2, "twelve guests: only the porter and the old Master stay: " .. here())
local left = 0
for _, a in w.require("src/shared/Actor.luau").folder():GetChildren() do for _, f in Folk.LIST do if a.Name == f.id then left += 1 end end end
ok(left == 2, "nobody is left standing in the doorway: " .. left)
for i = 3, 12 do w.leave(ps[i]) end
w.run(12)
ok(here() == 6, "and they come back when there is room: " .. here())
for _, x in w.problems or {} do if not string.find(x, "Link]") then ok(false, "warned: " .. x) end end
print(if bad == 0 then `away_hallfolk: all good, {n} checks` else `away_hallfolk: {bad} of {n} FAILED`)
process.exit(if bad == 0 then 0 else 1)
