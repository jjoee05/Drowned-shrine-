--!nocheck
-- lune run tools/tests/night_tour   Night.tour: the owner looks at every night job in the middle of a working day; nothing in the save may move, and the day goes on. Owner: night.
local Mock, Bots = require("./mock"), require("./core_bots")
local process = require("@lune/process")
local bad = 0
local function check(ok, msg) if not ok then bad += 1 print("  FAIL " .. msg) end end
local function flat(v, seen) -- everything in it, as one string
	if type(v) ~= "table" then return tostring(v) end
	local l = {}
	for k, x in v do table.insert(l, tostring(k) .. "=" .. flat(x)) end
	table.sort(l)
	return "{" .. table.concat(l, ",") .. "}"
end
local mods = Bots.missions(nil, 0.85)
for _, id in { "oak", "wood", "bridge", "glade", "church", "cliffs", "dragon" } do mods["src/server/Missions/" .. id .. ".luau"] = nil end
for _, half in { { "oak", "wood", "bridge" }, { "glade", "church" }, { "cliffs", "dragon" } } do
local w = Mock.new({ seed = 11, modules = mods })
w.boot()
local Night = w.require("src/server/Night.luau")
local D = w.require("src/server/State.luau").data
local gifts = 0 -- customers may give something while he is away: that is the day, not the tour
local Ec = w.require("src/server/Economy.luau")
local give = Ec.give
Ec.give = function(...) if string.find(debug.traceback(), "Customers", 1, true) then gifts += 1 end return give(...) end
local PlayersM = w.require("src/server/Players.luau")
local Cast = w.require("src/server/Cast.luau")
local team = Bots.team()
Bots.add(w, team, "Ada", { skill = 0.8 })
local p = team.bots[1].player
local t = 0
while D.phase ~= "Day" and t < 1200 do w.run(0.5) t += 0.5 end
w.run(5)
for _, id in half do
	local function mine() local f = D.flags return flat({ f.missions, f.allies, f.given, f.taken, f.dragonHunt, f.dragonType, f.sapling }) end
	local flags = mine()
	local mats, day = flat(D.materials), tostring(D.day) .. tostring(D.phase)
	local res = nil
	w.spawn(function() res = Night.tour(p, id) end)
	w.run(9)
	check(Night.live ~= nil and Night.live.tour == p, id .. ": he is there")
	local z = PlayersM.root(p).Position.Z
	check(z > 2000, id .. ": out in the wild")
	w.spawn(function() Night.tour(p, nil) end)
	w.run(16)
	check(res == true and Night.live == nil, id .. ": and back again")
	check((PlayersM.root(p).Position - Cast.spot("SpawnShop1").Position).Magnitude < 40, id .. ": in the shop") -- the first shop is on the forest road
	check(mine() == flags, id .. ": the flags have not moved")
	-- (sold out ends the day since 30 Dec: a morning in between puts new wood on the shelves, and that is right)
	if tostring(D.day) .. tostring(D.phase) == day and gifts == 0 then check(flat(D.materials) == mats, id .. ": nor the shelves") else print(id, "the shop came by something meanwhile") end
	gifts = 0
	check(D.mission == nil, id .. ": nothing left on the screen")
	print(id .. " looked at, day phase " .. tostring(D.phase))
end
w.spawn(function() check(Night.tour(p, "nonsense") == false, "no such job") end)
w.run(1)
for _, x in w.problems do print("  PROBLEM " .. string.sub(tostring(x), 1, 500)) end
check(#w.problems == 0, #w.problems .. " warnings")
end
print(if bad == 0 then "TOUR OK" else "tour FAILED " .. bad)
process.exit(if bad == 0 then 0 else 1)
