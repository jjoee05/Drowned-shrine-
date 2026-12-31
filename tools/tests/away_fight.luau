--!nocheck
-- lune run tools/tests/away_fight : the fighting rules (server/Combat, Shared/WandArts) on the real server: rhythm, heavy, perfect, focus, guard, parry, step, and what each of the fourteen cores does. Owner: hands.
local process, R = require("@lune/process"), require("@lune/roblox")
local Mock = require("./mock")
local V3 = R.Vector3.new
local bad, n = 0, 0
local function ok(c, what) n += 1 if not c then bad += 1 print("FAIL " .. what) end end
local w = Mock.new({ seed = 2, quiet = true })
w.boot()
w.run(3)
local p, q = w.join("Jo", 1), w.join("Marlow", 2)
w.run(4)
local Combat, Players, State, Arts, Items, WandMath = w.require("src/server/Combat.luau"), w.require("src/server/Players.luau"), w.require("src/server/State.luau"), w.require("src/shared/WandArts.luau"), w.require("src/shared/Items.luau"), w.require("src/shared/WandMath.luau")
if not (p.Character and p.Character:FindFirstChild("HumanoidRootPart")) then for _, x in { p, q } do if x.LoadCharacter then x:LoadCharacter() end end w.run(2) end
w.require("src/server/Economy.luau").stat = function() end -- no day has begun in here: nobody counts
w.require("src/server/Economy.luau").day = { down = 0, stats = {} }
Players.stat = nil
Combat.init()
Combat.setActive(true)
local root = p.Character:FindFirstChild("HumanoidRootPart")
root.CFrame = R.CFrame.new(0, 3, 0)
q.Character:FindFirstChild("HumanoidRootPart").CFrame = R.CFrame.new(6, 3, 0)
State.data.phase = "Night"
local wand
Combat.wandOf = function() return wand end
local seq = 0
local function foe(at, o)
	local a = w.env.Instance.new("Part")
	a.CFrame, a.Anchored, a.Parent = R.CFrame.new(at), true, w.env.workspace
	o = o or {}
	o.hp = o.hp or 500
	o.ghost = true
	return Combat.enemy(a, o)
end
local function cast(charge, beat, perfect)
	seq += 1
	w.send(p, "Cast", { origin = V3(0, 4, 0), dir = V3(0, 0, -1), charge = charge, seq = seq, beat = beat, perfect = perfect })
	return seq
end
local function hit(id, e) w.send(p, "MissionInput", "hit", { seq = id, id = e.id, at = e:center() }) end
local function shoot(e, charge, beat, perfect) -- → what it took
	local was = e.hp
	local id = cast(charge, beat, perfect)
	w.run(0.2)
	hit(id, e)
	w.run(0.05)
	return was - e.hp
end
local function rested() Combat.shooter(p).guard = 1 w.run(2) end
local function make(core, rune, grade) return { id = "t", core = core, rune = rune or "none", wood = "ash", grade = grade or 60, temper = 0, aff = { care = 0.5, precision = 0.5, power = 0.5, mischief = 0, luck = 0, nature = 0 } } end
wand = make("none")
local st = Combat.stats(p)
-- a light, and the rhythm
local e = foe(V3(0, 1, -12))
rested()
local one = shoot(e, 0, 1)
ok(one > 0, "a light does something")
w.run(1 / st.rate - 0.25 + 0.05)
local two = shoot(e, 0, 2)
w.run(1 / st.rate - 0.25 + 0.05)
local three = shoot(e, 0, 3)
ok(math.abs(two - one) < 0.01 and three > one * 1.5, string.format("three in time: %.1f %.1f %.1f", one, two, three))
w.run(2)
ok(math.abs(shoot(e, 0, 3) - one) < 0.01, "somebody who only says that he is in time is not")
-- the heavy, the perfect one, and what they cost
rested()
local g0 = Combat.shooter(p).guard
local heavy = shoot(e, 1)
ok(heavy > one * 2.2, string.format("a heavy is heavy: %.1f against %.1f", heavy, one))
ok(g0 - Combat.shooter(p).guard > 0.25, "a heavy costs focus")
rested()
ok(shoot(e, 1, nil, true) > heavy * 1.3, "a perfect one hits harder")
Combat.shooter(p).guard = 0.05
Combat.shooter(p).wardOff = w.env.workspace:GetServerTimeNow() + 5
w.run(1.2)
ok(shoot(e, 1) < one * 1.1, "no focus, no heavy")
-- a foe behind its guard
local seen = {}
local g = foe(V3(0, 1, -12), { onGuard = function() seen.guard = (seen.guard or 0) + 1 end, onBreak = function() seen.broke = true end, onHit = function(_, i) seen.info = i end })
e:remove()
rested()
g:guard(20)
ok(shoot(g, 0, 1) == 0 and seen.guard == 1, "a light glances off a guard")
w.run(1.5)
ok(shoot(g, 1) > 0 and seen.broke and g:stunned() and not g:guarding(), "a heavy breaks it, and he staggers")
ok(seen.info.kind == "heavy", "the foe is told what hit it: " .. tostring(seen.info and seen.info.kind))
w.run(3)
for _ = 1, 3 do shoot(g, 0, 1) w.run(1.2) end
ok(seen.info.same == 3, "and how often the same: " .. tostring(seen.info.same))
-- the ward: block, parry, broken
local function reset() local s = Combat.shooter(p) s.guard, s.broken, s.mercy, s.dodgeT, s.lastRaise = 1, -9, -9, -9, -9 w.run(1.5) end
reset()
w.send(p, "MissionInput", "look", { d = V3(0, 0, -1), f = 70 })
w.send(p, "Ward", true)
w.run(0.05)
ok(Combat.hurt(p, 14, V3(0, 3, -8), { source = g }) == "parry" and g:stunned(), "raised at the last moment: a parry, and he staggers")
w.run(1)
w.send(p, "MissionInput", "look", { d = V3(0, 0, -1), f = 70 })
local before = Combat.shooter(p).guard
ok(Combat.hurt(p, 14, V3(0, 3, -8), { source = g }) == "ward" and Combat.shooter(p).guard < before, "held: a block, and it costs")
Combat.shooter(p).guard = 0.01
local hp0 = Players.info(p).hp
ok(Combat.hurt(p, 14, V3(0, 3, -8), { source = g }) == "hit" and not Combat.shooter(p).ward, "nothing left: it breaks")
w.send(p, "Ward", false)
reset()
w.send(p, "MissionInput", "dodge", {})
w.run(0.05)
ok(Combat.hurt(p, 14, V3(0, 3, -8), { source = g }) == "dodge", "a step in time is a miss")
reset()
Players.info(p).hp = 100
local blows = 0
while Players.isUp(p) and blows < 12 do Combat.shooter(p).mercy = -9 Combat.hurt(p, 12, V3(0, 3, -8), { source = g }) blows += 1 end
ok(blows >= 3 and blows <= 4, "clean blows until you are down: " .. blows)
Players.revive(p)
w.run(1)
g:remove()
-- every core: what it promises, it does
for _, id in Items.cores do
	wand = make(id)
	local art = Combat.arts(p)
	ok(art.light.name ~= art.heavy.name and #art.light.text > 5 and #art.heavy.text > 5, id .. " has words")
	local a, b, c = foe(V3(0, 1, -12)), foe(V3(4, 1, -13)), foe(V3(-5, 1, -14))
	Players.info(q).hp = 50
	reset()
	Players.info(p).hp = 60
	w.run(0.1)
	local s0, hpq = Combat.shooter(p).guard, Players.info(q).hp
	local took = shoot(a, 1)
	w.run(0.8)
	ok(took > 0, id .. ": the heavy lands")
	local others = (500 - b.hp) + (500 - c.hp)
	if art.heavy.burst or art.heavy.chain then ok(others > 1, id .. ": the others feel it: " .. others) else ok(others == 0, id .. ": only the one it struck") end
	if art.heavy.burn then local h = b.hp w.run(1.2) ok(b.hp < h, id .. ": it burns on") end
	if art.heavy.chill then ok(b:pace() < 0.6, id .. ": it slows them") end
	if art.heavy.near then ok(Players.info(q).hp > hpq + 3, id .. ": a friend is healed") end
	if art.heavy.mark then
		a.o.stagger = nil
		local x = a.hp
		a:hurt(10, { kind = "burst" })
		ok(x - a.hp > 13, id .. ": it is marked")
	end
	for _, z in { a, b, c } do z:remove() end
end
for k in Arts.cores do ok(Items.materials[k] ~= nil, "a core nobody has: " .. k) end
for k in Arts.runes do ok(Items.rune[k] ~= nil, "a rune nobody has: " .. k) end
-- a better wand is kinder
local poor, fine = Arts.of(make("feather", "none", 15)).stats, Arts.of(make("feather", "none", 95)).stats
ok(fine.charge < poor.charge and fine.perfect > poor.perfect and fine.parry > poor.parry, "the bench matters")
for _, m in w.problems do ok(false, m) end
print(if bad == 0 then `away_fight: all good ({n} checks)` else `away_fight: {bad} FAILED of {n}`)
process.exit(if bad == 0 then 0 else 1)
