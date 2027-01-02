--!nocheck
-- lune run tools/tests/hall_duel : the Proving Floor on the real hall server and the real fighting rules (server/HallDuel, server/Combat): step in, ask, three, two, one, blows that are checked, wards, best of three, leaving, running out, and nobody outside is ever hit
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
local view, ask, on = {}, {}, {}
local ps = {}
for i = 1, 5 do
	ps[i] = w.join("P" .. i, i)
	w.on(ps[i], function(name, a, b)
		if name == "Duel" then if type(a) == "table" and a.ask then ask[i] = a.ask else view[i] = a end end
		if name == "MissionCue" and a == "combat" then on[i] = b.on end
	end)
end
w.run(14)
ok(Combat.wandOf(ps[2]) and Combat.wandOf(ps[2]).name == "The w2" and Combat.wandOf(ps[5]) == nil, "everybody has the wand of his case in his hand")
ok(not Duel.step(ps[5]), "nobody duels with an empty hand")
Players.root(ps[1]).CFrame = Maps.marker("RingA", "Area_hall")
w.trigger(ps[1], "Step into the ring") w.run(0.3)
ok(view[3] and view[3].state == "wait" and view[3].a.name == "P1", "the hall sees who waits")
w.trigger(ps[2], "Step into the ring") w.run(0.5)
ok(view[3].state == "count" and view[3].b.name == "P2" and ps[1]:GetAttribute("SpeedMul") == 0 and not Combat.active, "three, two, one: nobody moves, nobody casts")
ok((Players.root(ps[1]).Position - Maps.marker("RingA", "Area_hall").Position).Magnitude < 5 and (Players.root(ps[2]).Position - Maps.marker("RingB", "Area_hall").Position).Magnitude < 5, "face to face: " .. tostring(Players.root(ps[1]).Position) .. " / " .. tostring(Players.root(ps[2]).Position))
w.run(3.5)
ok(view[1].state == "fight" and on[1] and on[2] and not on[3] and ps[1]:GetAttribute("Rival") == 2 and ps[1]:GetAttribute("SpeedMul") == nil, "it begins, for those two only")
local seq = 0
local function cast(i, at, charge, o)
	seq += 1
	local a, b = Players.root(ps[i]).Position + V.new(0, 1.5, 0), Players.root(ps[at]).Position
	w.send(ps[i], "Cast", { origin = a, dir = (b - a).Unit, charge = charge or 0, seq = seq, beat = 1, perfect = false })
	w.run(0.3)
	w.send(ps[i], "MissionInput", "hit", { seq = seq, friend = at, at = (o and o.at) or b })
	w.run(0.02)
end
local function hp(i) return if i == 1 then view[3].a.hp else view[3].b.hp end
cast(1, 2) ok(ps[1]:GetAttribute("Anim") == "cast" and ps[2]:GetAttribute("Anim") == "hurt" and type(ps[2]:GetAttribute("Holding")) == "string", "the others see who casts, who is hit, and with what") local one = 100 - hp(2) ok(one > 5 and one < 14, "a light: " .. one)
w.send(ps[1], "MissionInput", "hit", { seq = seq, friend = 2, at = Players.root(ps[2]).Position }) w.run(0.05) ok(hp(2) == 100 - one, "the same bolt hits once")
w.run(0.6) cast(1, 2, 0, { at = Players.root(ps[2]).Position + V.new(0, 30, 0) }) ok(hp(2) == 100 - one, "a claim from nowhere is not believed")
w.run(0.6) cast(1, 3) ok(ps[3].Parent and Players.info(ps[3]).hp == 100, "a watcher is never hit") cast(3, 1) ok(hp(1) == 100, "and never hits")
w.run(0.8) w.send(ps[2], "Ward", true) w.run(0.5) cast(1, 2) ok(hp(2) == 100 - one, "a ward holds") w.send(ps[2], "Ward", false)
w.run(1.5) cast(1, 2, 1) local two = 100 - one - hp(2) ok(two > one * 1.8 and two <= 36, `a heavy: {two}`)
ok(Players.info(ps[2]).hp == 100 and Players.isUp(ps[2]), "his real health is not touched")
local function beat(i, j) local was = view[3].round for _ = 1, 60 do if view[3].state ~= "fight" or view[3].round ~= was then break end w.run(0.6) cast(i, j) end w.run(0.3) end
beat(1, 2)
ok(view[3].state == "between" and view[3].a.wins == 1 and view[3].last == 1 and not Combat.active, "the first round")
w.run(7.2) ok(view[3].state == "fight" and view[3].round == 2 and hp(2) == 100, "the second, with fresh bars")
beat(2, 1) ok(view[3].b.wins == 1, "one each")
w.run(7.2) Players.root(ps[1]).CFrame = Maps.marker("Ring", "Area_hall") + V.new(0, 3, 40) w.run(3)
ok(view[3].state == "over" and view[3].b.wins == 2 and view[3].why == "out", "out of the ring is a lost round, and that was the last")
w.run(6) ok(view[3] == false and ps[1]:GetAttribute("Rival") == nil and ps[1]:GetAttribute("SpeedMul") == nil and not Combat.active, "the ring is free")
ok(ps[1]:GetAttribute("Guard") == nil and ps[2]:GetAttribute("Guard") == nil and ps[1]:GetAttribute("Anim") == "idle" and ps[1]:GetAttribute("Holding") == nil, "nobody goes on standing in guard")
-- asking
ok(Duel.ask(ps[3], ps[4]), "asked") w.run(0.2) ok(ask[4] and ask[4].name == "P3", "he is told")
ok(not Duel.ask(ps[1], ps[4]), "one question at a time")
w.send(ps[4], "Duel", "no") w.run(0.2) ok(view[3] == false, "no")
Duel.ask(ps[3], ps[4]) w.run(0.2) w.send(ps[4], "Duel", "yes") w.run(0.5) ok(view[1] and view[1].state == "count" and view[1].a.name == "P3", "yes")
ok(not Duel.ask(ps[1], ps[2]) and not Duel.step(ps[1]), "one ring")
w.run(4) w.leave(ps[4]) w.run(0.5) ok(view[1].state == "over" and view[1].last == 1, "he who goes home has lost")
w.run(6) ok(view[1] == false and not Combat.active, "and the ring is free again")
-- time and a draw
Duel.ROUND, Duel.LAST = 2, 2
Players.root(ps[1]).CFrame = Maps.marker("RingA", "Area_hall")
Duel.step(ps[1]) w.run(0.1) Duel.step(ps[2]) w.run(20) ok(view[1] == false, "nobody strikes: it ends by itself")
Duel.step(ps[1]) Players.root(ps[1]).CFrame = Maps.marker("Ring", "Area_hall") + V.new(0, 3, 60) w.run(1) ok(view[1] == false, "he who waits and wanders off waits no more")
for _, r in { 5, {}, "x" } do w.send(ps[1], "Duel", r) end w.run(0.2)
for _, x in w.problems do if not string.find(x, "Link]") then ok(false, "warned: " .. x) end end
print(if bad == 0 then `hall_duel: all good, {n} checks` else `hall_duel: {bad} of {n} FAILED`)
process.exit(if bad == 0 then 0 else 1)
