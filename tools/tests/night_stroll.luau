--!nocheck
-- lune run tools/tests/night_stroll : taking the road to a place one has been before (server/Stroll), with the real server: who may go, arriving, picking up, falling, two in two places, home by the map, fetched home at nightfall; nothing left standing. Owner: nights.
local Mock, Bots = require("./mock"), require("./core_bots")
local process = require("@lune/process")
local bad, n = 0, 0
local function check(ok, msg) n += 1 if not ok then bad += 1 print("  FAIL " .. msg) end end
local mods = Bots.missions(nil, 0.85)
local w = Mock.new({ seed = 5, modules = mods })
w.boot()
local S = w.require("src/server/Stroll.luau")
local Night, Maps, P, Cast, Eco = w.require("src/server/Night.luau"), w.require("src/server/Maps.luau"), w.require("src/server/Players.luau"), w.require("src/server/Cast.luau"), w.require("src/server/Economy.luau")
local D = w.require("src/server/State.luau").data
local team = Bots.team()
Bots.add(w, team, "Ada", { skill = 0.8 })
Bots.add(w, team, "Bo", { skill = 0.8 })
local a, b = team.bots[1].player, team.bots[2].player
local function till(fn, cap) local t = 0 while not fn() and t < cap do w.run(0.5) t += 0.5 end return fn() end
check(till(function() return D.phase == "Dawn" and D.day >= 2 end, 4000), "a second morning")
for _, q in team.bots do q.afk = true end
w.require("src/server/Game.luau").ready = function() end -- nobody opens the shop meanwhile
D.flags.missions = D.flags.missions or {}
D.flags.missions.oak, D.flags.missions.wood = { n = 1, tries = 1 }, { n = 1, tries = 1 }
local function at(p) return P.root(p).Position end
local function put(p, cf) P.root(p).CFrame = cf + w.env.Vector3.new(0, 3, 0) end
local function go(p, id) local r = { } w.spawn(function() r.ok, r.why = S.go(p, id) end) w.run(8) return r.ok, r.why end
local function dusk() w.require("src/server/State.luau").patch({ phase = "Closing" }) w.run(0.2) end -- the robots open the shop whenever they can: here it is shut
local board = Maps.marker("NightBoard", Cast.shop()) or Maps.marker("NightBoard", "Street")
w.run(3)
local post = Maps.markerPart("NightBoard", Cast.shop()) or Maps.markerPart("NightBoard", "Street")
check(post:FindFirstChild("Signpost") ~= nil and post.Signpost.Enabled == (D.stage >= 2), "on the forest road nobody is sent for a walk (Jamie, 2 Jan)")
put(a, board) put(b, board)
local phase = D.phase
check(go(a, "glade") == false, "not to a place nobody has been")
check(go(a, "dragon") == false and go(a, "nonsense") == false and go(a, 7) == false, "not to nowhere")
put(a, board + w.env.Vector3.new(200, 0, 0))
check(go(a, "oak") == false, "not from the other end of the road")
put(a, board)
check(go(a, "oak") == true, "to the oak")
check(S.away[a] ~= nil and (at(a) - Maps.marker("Arrive1", "Area_oak").Position).Magnitude < 20, "she stands at the oak")
check(P.info(a).where == "Area_oak" and P.root(a).Anchored ~= true, "and everybody knows, and she can walk")
check((at(b) - board.Position).Magnitude < 60, "the other one is still at home")
check(D.phase == phase and Night.live == nil and D.mission == nil, "no night has begun")
-- it fell: a stump and the sky. And a night that plays there again gets its tree back
do
	local g, t = Maps.get("Area_oak"):FindFirstChild("Prop_night_oak", true), 0
	if g then
		for _, q in g:GetDescendants() do if q:IsA("BasePart") and q.Transparency < 1 then t += 1 check(q.Name == "roots" or q.Name == "stump" or q.Name == "stump_end", "still standing: " .. q.Name) end end
		check(t >= 2, "stump and roots are there")
	else print("   (no tree in the pretend map)") end
end
-- three things to pick up
local map = workspace and nil
local area = Maps.get("Area_oak")
local function finds(m) local r = {} for _, q in m:GetChildren() do if q.Name == "Find" then table.insert(r, q) end end return r end
local l = finds(area)
check(#l == S.FINDS, #l .. " things lie about")
local function shelf() local s = 0 for _, k in D.materials do s += k end return s end
local had = shelf()
for _, q in l do
	check((q.Position - Maps.marker("Arrive1", "Area_oak").Position).Magnitude < 260, "within a walk")
	q.Prompt.Triggered:Fire(a)
	w.run(0.2)
end
check(shelf() == had + S.FINDS and #finds(area) == 0, "they are on the shelf and gone from the ground")
-- over the edge
P.root(a).CFrame = Maps.marker("Arrive1", "Area_oak") + w.env.Vector3.new(30, -80, 0)
w.run(2.5)
check(at(a).Y > -20, "a fall ends where one came in")
-- the second one somewhere else, then from place to place
dusk()
put(b, board)
check(go(b, "wood") == true and (at(b) - Maps.marker("Arrive1", "Area_wood").Position).Magnitude < 20, "Bo in the wood")
dusk()
check(go(a, "wood") == true and S.away[a].id == "wood", "Ada walks on to the wood")
w.run(S.LINGER + 4)
check(Maps.get("Area_oak") == nil, "the oak is put away when nobody is there")
check(#finds(Maps.get("Area_wood")) == S.FINDS, "the wood has its own three")
check(go(b, "home") == true and S.away[b] == nil and (at(b) - Cast.spot("SpawnShop1").Position).Magnitude < 40, "Bo walks home")
-- and the last one in an open shop stays in it
dusk()
if not S.away[a] then put(a, board) go(a, "wood") end
w.require("src/server/State.luau").patch({ phase = "Day" })
put(b, board)
check(go(b, "oak") == false, "nobody leaves an open shop empty")
-- the same day again: what was taken is not there twice
dusk()
put(b, board)
check(go(b, "oak") == true and #finds(Maps.get("Area_oak")) == 0, "nothing grows twice in a day")
-- the end of the road leads on by itself: the map opens once, and one may go from there
w.spawn(function() S.home(a) S.home(b) end)
w.run(10)
dusk()
local opened = 0
w.on(a, function(ev, panel) if ev == "Open" and panel == "Map" then opened += 1 end end)
put(a, Maps.marker("QueueEnd", if D.stage >= 2 then "Street" else Cast.shop()))
w.run(4)
check(opened == (if D.stage >= 2 then 1 else 0), "at the end of the road the map opens " .. opened .. " times")
check(go(a, "wood") == true, "and one may set out from there")
dusk()
-- it gets dark while they are out, and the night goes to the very place one of them is standing in
local Game = w.require("src/server/Game.luau")
w.require("src/server/State.luau").patch({ phase = "Night" })
w.run(11)
check(next(S.away) == nil, "at nightfall everybody is fetched home")
for _, p in { a, b } do check((at(p) - Cast.spot("SpawnShop1").Position).Magnitude < 40, p.Name .. " is at home") end
check(#finds(Maps.get("Area_wood") or { GetChildren = function() return {} end }) == 0, "a night lays out its own things")
w.run(4)
check(Maps.get("Area_wood") == nil and Maps.get("Area_oak") == nil, "and both places are put away")
for _, x in w.problems do print("  PROBLEM " .. string.sub(tostring(x), 1, 400)) end
check(#w.problems == 0, #w.problems .. " warnings")
print(if bad == 0 then `night_stroll: all good ({n} checks)` else `night_stroll: {bad} of {n} failed`)
process.exit(if bad == 0 then 0 else 1)
