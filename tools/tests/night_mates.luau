--!nocheck
-- lune run tools/tests/night_mates   Jamie alone in the real Guild Hall (real server code, real map) with the three stand-ins: he trades, fights, bows, gets a seat in a carriage; and when they go nothing is left, and no save was touched. Owner: nights
local process = require("@lune/process")
local Mock = require("./mock")
local bad, n = 0, 0
local CF = require("@lune/roblox").CFrame.new
local function ok(c, what) n += 1 if not c then bad += 1 print("FAIL " .. what) end end
local function copy(v) if type(v) ~= "table" then return v end local r = {} for k, x in v do r[k] = copy(x) end return r end
local function same(a, b) if type(a) ~= "table" or type(b) ~= "table" then return a == b end for k, v in a do if not same(v, b[k]) then return false end end for k in b do if a[k] == nil then return false end end return true end
local mine = { v = 1, day = 6, stage = 1, coins = 7, materials = { oak = 1 }, wands = {}, upgrades = {}, flags = {} }
local store = { CrookedWand_1 = {} } -- his real shop is open elsewhere and has nothing to do with this
local w = Mock.new({ seed = 5, job = 1, store = store, quiet = true })
w.env.game._p.PrivateServerId = "hallid"
w.env.game:GetService("Players")._p.MaxPlayers = 12
rawset(w.env.game:GetService("MemoryStoreService"), "GetHashMap", function() return { GetAsync = function(_, k) return if k == "hallid" then { kind = "hall" } else nil end, SetAsync = function() return true end, UpdateAsync = function() end, RemoveAsync = function() end } end)
rawset(w.env.game:GetService("MemoryStoreService"), "GetSortedMap", function() return { GetAsync = function() end, SetAsync = function() return true end, UpdateAsync = function() end, RemoveAsync = function() end, GetRangeAsync = function() return {} end } end)
w.boot()
w.run(8)
local function req(x) return w.require("src/server/" .. x .. ".luau") end
local State, P, Net = req("State"), req("Players"), w.require("src/shared/Net.luau")
local heard, blows = {}, 0
local fire, all = Net.fire, Net.all
Net.fire = function(p, name, a, ...) if p.UserId == 1 then heard[name] = a end if name == "Hurt" then blows += 1 end return fire(p, name, a, ...) end
local duel = nil
Net.all = function(name, a, ...) if name == "Duel" then duel = a end return all(name, a, ...) end
local Saves, Cases, T, People, Duel, Mates, Hall, Maps, Board = req("HallSaves"), req("WallCases"), req("TradeTable"), req("HallPeople"), req("HallDuel"), req("HallMates"), req("Hall"), req("Maps"), req("HallBoard")
local me = w.join("Jamie", 1)
w.run(8)
ok(P.byUid("-901") == nil and not Mates.on and next(Mates.list) == nil, "nobody stands in for anybody unless the test asks for them")
Saves.test = true
Saves.lend("1", req("HallTest").bag(copy(mine), {}))
Cases.take(me)
local s = function() return Saves.saveOf("1") end
local nw = 0 for _ in s().wands do nw += 1 end
ok(s().coins == 500 and nw >= 6 and (s().materials.yew or 0) >= 3, "a purse, six wands, a bag")
ok(w.require("src/shared/GuildRank.luau").of(s()).n >= 4, "a Master: everything is open")
-- the real hall gives him his own glass hand
local function hand() local x = copy(Cases.shown("1")) x.was, x.id = x.id, "hand_1" State.data.wands.hand_1 = x P.equip(me, "hand_1") end
hand()
Mates.start()
w.run(6)
local wren, oswin, tilda = Mates.list.wren, Mates.list.oswin, Mates.list.tilda
ok(wren and oswin and tilda and #P.list() == 1, "three more, and only one player")
ok(T.seated("-901") == 2, "Wren sits at the second table")
ok(duel and duel.state == "wait" and duel.a.name == "Oswin", "Oswin waits in the ring")
local hung = 0 for _, e in Cases.wall() do if string.sub(e.uid, 1, 1) == "-" and e.wand then hung += 1 end end
ok(hung >= 3, "their wands hang on the wall: " .. hung)
local st = w.require("src/shared/GuildMark.luau").story(Cases.shown("-903"))
ok(#st >= 4, "and Tilda's has a story: " .. #st)
-- the trade
local function put(c) P.root(me).CFrame = c + w.env.Vector3.new(0, 3, 0) end
put(Maps.marker("Trade2A", "Area_hall"))
ok(T.sit(me, 2, Maps.marker("Trade2A", "Area_hall").Position), "I sit down")
w.run(5)
local v = heard.Trade
ok(v and v.theirs and #v.theirs.things == 1, "he lays a wand")
local price = v and Mates.worth(v.theirs) or 0
T.press(me, "lay", { kind = "coins", n = 5 }) w.run(5)
ok(not heard.Trade.theirs.sealed, "five coins are not enough")
T.press(me, "lay", { kind = "coins", n = math.min(500, math.ceil(price)) }) w.run(4)
ok(heard.Trade.theirs.sealed == true, `a fair price ({math.ceil(price)}) he seals`)
T.press(me, "seal", { rev = heard.Trade.rev }) w.run(9)
local got = false for _, x in s().wands do if x.maker == "Wren" then got = true end end
ok(got and s().coins == 500 - math.min(500, math.ceil(price)), "it is mine, and the coins are his: " .. s().coins)
T.rise(me) w.run(4)
ok(T.seated("-901") == 2, "and he sits there again for the next one")
-- hello, and a bow
put(tilda.part.CFrame * w.env.CFrame.new(0, 0, -4)) w.run(2)
put(tilda.part.CFrame * w.env.CFrame.new(0, 0, -4))
ok(w.trigger(me, "Tilda") and heard.Person and heard.Person.name == "Tilda", "one may say hello to her")
me:SetAttribute("Anim", "idle")
local bowed = false
People.greet(me, "bow")
for _ = 1, 12 do w.run(0.25) if tilda:GetAttribute("Anim") == "bow" then bowed = true end end
ok(bowed, "she bows back")
-- a seat in her carriage, by the Board's own presses
local q = Hall.party(tilda)
ok(q and q.leader == tilda and #Board.view(me).shops == 1, "her shop is on the Board")
Hall.ask(me, tilda) w.run(4)
ok(Hall.party(me) == q, "I asked and have a seat")
ok(#P.list() == 1 and me.Parent ~= nil, "nobody has been sent anywhere")
w.send(me, "Board", "ready", true) w.run(8)
ok(Hall.party(me) == nil and me.Parent ~= nil, "the carriage has been tried and I am still here")
-- the duel: I stand there and shoot like somebody who is not very good
put(Maps.marker("RingA", "Area_hall")) w.run(1)
ok(duel and duel.state == "wait", "he still waits")
Duel.step(me) w.run(4.5)
ok(duel and duel.b and duel.state == "fight", "and it begins: " .. tostring(duel and duel.state))
blows = 0
local C = req("Combat")
local hp, seq = 100, 0
for i = 1, 140 do
	w.run(0.5)
	if duel and duel.state == "fight" and i % 2 == 0 then -- with the very presses the phone sends: a cast, and what it hit
		seq += 1
		local from = P.root(me).Position
		local at = oswin.part.Position + w.env.Vector3.new(0, 3.2, 0)
		w.send(me, "Cast", { origin = from, dir = (at - from).Unit, charge = 0, seq = seq, beat = 1, perfect = false })
		w.run(0.15)
		w.send(me, "MissionInput", "hit", { seq = seq, id = oswin.part:GetAttribute("EnemyId"), at = oswin.part.Position + w.env.Vector3.new(0, 3.2, 0) })
	end
	if duel and duel.a then hp = math.min(hp, duel.a.hp) end
	if not duel or duel.state == "over" then break end
end
ok(blows > 2, "he fights back: " .. blows .. " blows")
ok(hp < 70, "and what hits him counts")
w.run(14)
ok(duel and duel.state == "wait" and duel.a.name == "Oswin", "afterwards he waits for the next one: " .. tostring(duel and duel.state))
-- a quarter of an hour of idling about: nobody tires of it, nobody is lost, nobody talks without end
do
	local said, stuck, lastAt, where = 0, 0, nil, {}
	local was = Net.fire
	Net.fire = function(p, name, x, ...) if p.UserId == 1 and (name == "Say" or name == "Dialogue") then said += 1 end return was(p, name, x, ...) end
	local spots = { "Hearth", "View3", "Board", "Trade2A", "Ring", "Clerk", "View10", "Arrive1" }
	for i = 1, 90 do
		local m = Maps.marker(spots[i % #spots + 1], "Area_hall")
		if i % 3 == 0 then put(CF(m.Position.X + 3, 0, m.Position.Z)) end
		w.run(10)
		local at = tilda.part.Position
		where[`{math.round(at.X)},{math.round(at.Z)}`] = true
		if at.Y > 3 or at.Y < -1 then stuck += 1 end
	end
	local n = 0 for _ in where do n += 1 end
	ok(n >= 6, "Tilda gets about: " .. n .. " places")
	ok(stuck == 0, "with her feet on the floor")
	ok(T.seated("-901") == 2 and duel and duel.state == "wait", "the others are where they were")
	ok(#P.list() == 1, "and still one player")
	print("   said in fifteen minutes: " .. said)
end
-- they go
Mates.stop()
Saves.unlend("1")
w.run(3)
ok(not duel and not T.taken(2) and P.byUid("-901") == nil and Saves.saveOf("-902") == nil and Hall.party(tilda) == nil, "nothing is left of them")
local left = 0 for _, e in Cases.wall() do if string.sub(e.uid, 1, 1) == "-" then left += 1 end end
ok(left == 0, "not even a glass case")
ok(next(store.CrookedWand_1) == nil or store.CrookedWand_1.shop_1 == nil, "and no save was written")
for _, x in w.problems do ok(false, x) end
print(string.format("night_mates: %d checks, %s", n, if bad == 0 then "all good" else bad .. " FAILED"))
process.exit(if bad > 0 then 1 else 0)
