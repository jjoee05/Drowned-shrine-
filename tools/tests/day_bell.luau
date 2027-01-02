--!nocheck
-- lune run tools/tests/day_bell : a bell rung over an empty shelf is asked about once (server/Game.ready). Owner: day
local Mock, Bots = require("./mock"), require("./core_bots")
local bad, n = 0, 0
local function check(ok, what) n += 1 if not ok then bad += 1 print("FAIL " .. what) end end
local S = Mock.new({ seed = 5, modules = Bots.missions(nil, 0.85), quiet = true })
S.boot()
local team = Bots.team()
Bots.add(S, team, "Ada", { skill = 0.8 })
local D = S.require("src/server/State.luau").data
local t, told = 0, 0
while D.day < 2 and t < 1500 do S.run(0.5) t += 0.5 end
team.bots[1].afk = true
S.run(3)
for id in D.wands do D.wands[id] = nil end
S.tap = function(_, name, m) if name == "Toast" and string.find(tostring(m and m.text), "Nothing on the shelf") then told += 1 end end
local P, me = S.require("src/server/Players.luau"), team.bots[1].player
P.clearReady()
local b = 0 while S.require("src/server/Crafting.luau").busy() and b < 300 do S.run(1) b += 1 end -- he may have begun a wand before he was sent to sleep
for id in D.wands do D.wands[id] = nil end
P.clearReady()
check(D.phase == "Dawn" and D.day == 2, "not the second morning: " .. D.phase)
S.send(me, "RingBell") S.run(1)
check(told == 1, `told {told} times`) check(not P.info(me).ready and D.phase == "Dawn", "it opened with nothing at the first ring")
S.send(me, "RingBell") S.run(1)
check(P.info(me).ready == true or D.phase == "Day", "he rang again and was not heard") check(told == 1, "told again")
local w = 0 while D.phase == "Dawn" and w < 120 do S.run(1) w += 1 end
check(D.phase == "Day", "it does not open: " .. D.phase)
-- the evening: the next cart can be paid for, and he goes to bed without it
w = 0 while D.phase ~= "Closing" and w < 900 do S.run(1) w += 1 end
w = 0 while D.objective ~= "Close for the night" and not string.find(D.objective or "", "^Buy") and w < 200 do S.run(1) w += 1 end
D.coins = 60
local asked = 0
S.tap = function(_, name, m) if name == "Toast" and string.find(tostring(m and m.text), "can be ours tonight") then asked += 1 end end
P.clearReady()
S.send(me, "ReadyUp", true) S.run(1)
check(asked == 1 and not P.info(me).ready and D.phase == "Closing", `the evening: asked {asked} times, {D.phase}`)
S.send(me, "ReadyUp", true) S.run(1)
check(asked == 1 and (P.info(me).ready or D.phase ~= "Closing"), "he closes again and is not heard")
print(if bad == 0 then `day_bell: all good ({n} checks)` else `day_bell: {bad} of {n} wrong`)
if bad > 0 then error("day_bell") end
