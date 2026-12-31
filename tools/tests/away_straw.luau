--!nocheck
-- lune run tools/tests/away_straw : the straw man (server/StrawMan) in the real server: he stands there by day, you practise, he swings, a parry staggers him, nobody dies of it, and he gives way to anything real. Owner: hands.
local process, R = require("@lune/process"), require("@lune/roblox")
local Mock = require("./mock")
local V3 = R.Vector3.new
local bad, n = 0, 0
local function ok(c, what) n += 1 if not c then bad += 1 print("FAIL " .. what) end end
local w = Mock.new({ seed = 4, quiet = true })
w.boot()
w.run(3)
local p, q = w.join("Jo", 1), w.join("Marlow", 2)
w.run(5)
w.send(p, "Begin", { newGame = true })
w.run(25)
local S, Combat, Players, State, Maps = w.require("src/server/StrawMan.luau"), w.require("src/server/Combat.luau"), w.require("src/server/Players.luau"), w.require("src/server/State.luau"), w.require("src/server/Maps.luau")
local man = S.where()
ok(man ~= nil and State.data.phase == "Dawn", "he stands there in the morning: " .. tostring(State.data.phase))
ok(man and math.abs(man.Position.X - 19990.5) < 0.1, "across the road")
local cues = {}
w.on(p, function(ev, kind, d) if ev == "MissionCue" then cues[kind] = (cues[kind] or 0) + 1 cues.last = cues.last or {} cues.last[kind] = d end end)
local other
w.on(q, function(ev, kind, d) if ev == "MissionCue" and kind == "combat" then other = d.on end end)
State.data.wands.t = State.data.wands.t or { id = "t", name = "T", core = "phoenix", rune = "none", wood = "ash", grade = 60, temper = 0, aff = { care = 0.5, precision = 0.5, power = 0.5, mischief = 0, luck = 0, nature = 0 } }
local root = p.Character:FindFirstChild("HumanoidRootPart")
local f = man.CFrame.LookVector
local function stand(k) root.CFrame = R.CFrame.new(man.Position + f * k + V3(0, 3, 0)) end
stand(5)
S.begin(p)
w.run(0.3)
ok(S.live ~= nil and Combat.active, "we have begun")
ok(other == false, "nobody else is in a fight")
local id = man:GetAttribute("EnemyId")
local seq = 0
local function shoot(charge, perfect)
	seq += 1
	local o = root.Position + V3(0, 1.5, 0)
	local at = man.Position + V3(0, 3.9, 0)
	w.send(p, "Cast", { origin = o, dir = (at - o).Unit, charge = charge, seq = seq, beat = 1, perfect = perfect })
	w.run(0.1)
	w.send(p, "MissionInput", "hit", { seq = seq, id = id, at = at })
	w.run(0.1)
end
shoot(0)
ok(S.live.hits == 1 and man:GetAttribute("Anim") == "hurt", "he feels it")
w.run(2.5)
shoot(1, true)
ok(S.live.perfect == 1, "a perfect one is counted")
-- he swings; we do nothing, for a long while
local low = 100
for _ = 1, 160 do
	w.run(0.25)
	stand(5)
	if S.live then S.live.last = w.env.os.clock() end
	low = math.min(low, Players.info(p).hp)
end
ok((cues.tell or 0) >= 5, "he swings, and warns: " .. tostring(cues.tell))
ok(low < 100 and low > 25 and Players.isUp(p), "it stings, and that is all: " .. low)
-- a parry
Players.info(p).hp = 100
local sent = false
for _ = 1, 400 do
	local before = cues.tell
	w.run(0.05)
	stand(5)
	local e = Combat.enemies[id]
	if S.live then S.live.last = w.env.os.clock() end
	if cues.tell ~= before and not cues.last.tell.noward then
		w.run(cues.last.tell.t1 - w.env.workspace:GetServerTimeNow() - 0.1)
		w.send(p, "MissionInput", "look", { d = -f, f = 70 })
		w.send(p, "Ward", true)
		w.run(0.3)
		w.send(p, "Ward", false)
		if S.live and S.live.parry > 0 then sent = e:stunned() break end
	end
end
ok(sent, "raised in time, the spoon goes back and he spins")
-- walking away ends it
root.CFrame = R.CFrame.new(man.Position + f * 40)
w.run(0.5)
ok(S.live == nil and not Combat.active and Combat.enemies[id] == nil, "we walk away and it is over")
-- something real: he gives way
stand(5)
S.begin(p)
w.run(0.3)
ok(S.live ~= nil, "again")
Combat.setActive(true, function() return Players.list() end)
w.run(0.4)
ok(S.live == nil and Combat.active, "a real fight begins: his is over, the real one is not")
Combat.setActive(false)
stand(5)
S.begin(p)
w.run(0.3)
State.data.phase = "Night"
w.run(0.4)
ok(S.live == nil and not Combat.active, "night falls: over")
State.data.phase = "Dawn"
for _, m in w.problems do ok(false, m) end
print(if bad == 0 then `away_straw: all good ({n} checks)` else `away_straw: {bad} FAILED of {n}`)
process.exit(if bad == 0 then 0 else 1)
