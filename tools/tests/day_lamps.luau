--!nocheck
-- lune run tools/tests/day_lamps : THE THIRTEEN LAMPS on the real server. The first morning in town points at one, every sign lights once and once only, a maker's pattern goes on the wall, and the thirteenth lights the Lane for good
local Mock, Bots = require("./mock"), require("./core_bots")
local bad, n = 0, 0
local function check(ok, what) n += 1 if not ok then bad += 1 print("FAIL " .. what) end end
local S = Mock.new({ seed = 3, modules = Bots.missions(nil, 0.85), quiet = true })
S.boot()
local team = Bots.team()
Bots.add(S, team, "Ada", { skill = 0.9 })
local M = function(k) return S.require("src/" .. k .. ".luau") end
local D, Makers, Economy, Items, Names = M("server/State").data, M("shared/DayMakers"), M("server/Economy"), M("shared/Items"), M("shared/Story/Names")
local t = 0
while not (D.stage >= 2 and D.phase == "Dawn") and t < 6000 do S.run(1) t += 1 end
check(D.stage >= 2, "never came to town")
for _, b in team.bots do b.afk = true end
local led = 0
for _ = 1, 60 do S.run(0.5) if D.guide == "Maker6" then led += 0.5 end end
print(`the moth stands at the first sign for {led} s of the first half minute`)
check(led >= 5, "the first morning in town does not point at a sign")
local me = team.bots[1].player
local function prompt(i)
	local best
	for _, x in S.workspace:GetDescendants() do
		if x.ClassName == "ProximityPrompt" and x.Name == "Do_maker" and x.ObjectText == Makers.LIST[i].sign then best = x end
	end
	return best
end
local customers, patience = Economy.effect("customers"), Economy.effect("patience")
local walls, purses = 0, 0
for k = 1, 13 do
	local i = (k + 4) % 13 + 1 -- the one across from us first
	local p = prompt(i)
	check(p ~= nil, `sign {i} ({Makers.LIST[i].sign}) cannot be looked at`)
	if not p then continue end
	local had = {}
	for id in D.flags.patterns do had[id] = true end
	local coins = D.coins
	p.Triggered:Fire(me)
	S.run(0.5)
	check(Makers.lit(D.flags) == k, `sign {i}: {Makers.lit(D.flags)} lamps burn, not {k}`)
	local taught = false
	for id in D.flags.patterns do
		if not had[id] then
			taught = true
			check(Items.pattern[id].maker == Names.vanished[i].name, `sign {i} taught {id}, which is {tostring(Items.pattern[id].maker)}'s`)
		end
	end
	if taught then walls += 1 elseif D.coins > coins then purses += 1 end
	check(taught or D.coins > coins or k == 13, `sign {i}: nothing came of it`)
	coins = D.coins
	p.Triggered:Fire(me)
	S.run(0.3)
	check(D.coins == coins and Makers.lit(D.flags) == k, `sign {i} pays twice`)
	check((D.flags.thirteen == true) == (k == 13), `after {k} lamps the Lane is {tostring(D.flags.thirteen)}`)
end
check(Economy.effect("customers") == customers + 1 and Economy.effect("patience") > patience, "all thirteen burn and nothing is different")
check(D.guide ~= "Maker6", "it still points at a sign that burns")
local Patterns, was = M("server/Patterns"), D.stage
for stage = D.stage, 6 do -- those who were too early for us come with their own chapter
	D.stage = stage
	Patterns.check(true)
	for _, p in Items.patterns do if p.art and p.maker and p.ch <= stage then check(D.flags.patterns[p.id] ~= nil, `chapter {stage}: {p.maker}'s {p.id} never came`) end end
end
D.stage = was
print(`{walls} patterns on the wall, {purses} times something in the lamp`)
print(if bad == 0 then `day_lamps: all good ({n} checks)` else `day_lamps: {bad} of {n} wrong`)
if bad > 0 then require("@lune/process").exit(1) end
