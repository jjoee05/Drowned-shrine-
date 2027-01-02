--!nocheck
-- lune run tools/tests/folk_door : IN AT THE SHOP'S DOOR on the real server, shops three and six: the bell rings at the door when somebody goes under it (in and out), never at the counter;
-- nobody who waits stands in the doorway; nobody goes through the wall. Owner: characters
local Mock, Bots = require("./mock"), require("./core_bots")
local Vector3 = require("@lune/roblox").Vector3
local bad, n = 0, 0
local function check(ok, what) n += 1 if not ok then bad += 1 print("FAIL " .. what) end end
for _, stage in { 3, 6 } do
	local S = Mock.new({ seed = 5, modules = Bots.missions(nil, 0.85), quiet = true })
	S.boot()
	local team = Bots.team()
	Bots.add(S, team, "Ada", { skill = 0.9 })
	local M = function(k) return S.require("src/server/" .. k .. ".luau") end
	local State, Customers, Cast, Net, Actor = M("State"), M("Customers"), M("Cast"), S.require("src/shared/Net.luau"), S.require("src/shared/Actor.luau")
	local D, t = State.data, 0
	while not (D.phase == "Dawn" and D.day >= 2) and t < 4000 do S.run(1) t += 1 end
	State.patch({ stage = stage, chapter = stage, coins = 60 })
	M("Maps").load("Shop" .. stage)
	M("Players").root(team.bots[1].player).CFrame = Cast.spot("SpawnShop1")
	local door, bells, goes, was = Cast.spot("Door"), {}, 0, {}
	local all = Net.all
	Net.all = function(name, what, at, ...) if name == "Sound" and what == "door_bell" then table.insert(bells, at) end return all(name, what, at, ...) end
	local move = Actor.move
	Actor.move = function(a, cf, v)
		if a.Parent and a:GetAttribute("Who") == "customer" then
			local p, q = door:PointToObjectSpace(a.Position), door:PointToObjectSpace(cf.Position)
			if p.Z * q.Z < 0 then goes += 1 check(math.abs(q.X) < 2.2, `shop {stage}: through the wall, {q.X} from the middle of the door`) end
		end
		return move(a, cf, v)
	end
	t = 0
	while t < 900 and not (D.phase == "Closing" and goes > 0) and goes < 9 do
		S.run(0.5) t += 0.5
		for i, e in Customers.queue() do
			if e.at and e.at == e.goal then
				local p = door:PointToObjectSpace(e.actor.Position)
				check(not (math.abs(p.X) < 2.4 and math.abs(p.Z) < 5.2), `shop {stage}: number {i} waits in the doorway`)
			end
		end
	end
	print(`shop {stage}: {goes} through the door, {#bells} bells, {t} s`)
	check(goes >= 4, "hardly anybody came") check(#bells >= goes * 0.6 and #bells <= goes, "the bell and the door do not agree")
	for _, b in bells do check(((b - door.Position) * Vector3.new(1, 0, 1)).Magnitude < 1, "the bell is not at the door") end
end
print(if bad == 0 then `FOLK DOOR OK ({n} checks)` else `{bad} of {n} FAILED`)
if bad > 0 then require("@lune/process").exit(1) end
