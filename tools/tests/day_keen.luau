--!nocheck
-- lune run tools/tests/day_keen : WATCH THEIR EYES on the real server. Every customer shows from the moment he stands there what he thinks of the wand in your hand; it changes when the wand does; one that is right can be given before he has asked. Owner: day.
local R = require("@lune/roblox")
local Mock, Bots = require("./mock"), require("./core_bots")
local bad, n = 0, 0
local function check(ok, what) n += 1 if not ok then bad += 1 print("FAIL " .. what) end end
local S = Mock.new({ seed = 5, modules = Bots.missions(nil, 0.85), quiet = true })
S.boot()
local team = Bots.team()
Bots.add(S, team, "Ada", { skill = 0.9 })
local M = function(k) return S.require("src/" .. k .. ".luau") end
local D, Customers, Players, WandMath, Economy = M("server/State").data, M("server/Customers"), M("server/Players"), M("shared/WandMath"), M("server/Economy")
local t = 0
while not (D.phase == "Day" and D.day >= 2) and t < 4000 do S.run(1) t += 1 end
for _, b in team.bots do b.afk = true end
local me = team.bots[1].player
local function pair_(want) -- the best and the worst that can be made for this
	local hi, lo, a, b = -1, 2, nil, nil
	for _, wood in { "ash", "oak", "willow", "birch", "yew", "holly", "hazel" } do for _, core in { "none", "feather", "whisker", "rope" } do
		local ok, w = pcall(WandMath.make, { id = Economy.wandId(), wood = wood, core = core, rune = "none", pattern = "twig", scores = { carve = 0.9, core = 0.9, bind = 0.9, flick = 0.9 }, maker = "Ada", day = 2 })
		if ok and w then
			local m = WandMath.match(w, want)
			if want.minGrade and w.grade < want.minGrade then m -= 0.22 end
			if m > hi then hi, a = m, w end
			if m < lo then lo, b = m, w end
		end
	end end
	return a, b, hi, lo
end
local function stage(name, limit) -- somebody new, as soon as he is that far
	local q = 0
	while q < (limit or 120) do
		local c = Customers.current()
		if c and c.stage == name and not c.seen then return c end
		S.run(0.1)
		q += 0.1
	end
	return nil
end
for id in D.wands do Economy.removeWand(id) end
Economy.addWand(WandMath.make({ id = Economy.wandId(), wood = "twig", core = "none", rune = "none", pattern = "twig", scores = { carve = 0.5, core = 0.5, bind = 0.5, flick = 0.5 }, maker = "Ada", day = 2 })) -- one stays on the shelf, or the day is over
local early, faces = 0, {}
for round = 1, 5 do
	local c = stage("hello", 150)
	if not c then break end
	c.seen, c.patience = true, 1
	if c.case.special or c.case.quick then
		local q = 0
		while Customers.current() == c and q < 200 do c.patience = 0 S.run(0.5) q += 0.5 end
		continue
	end
	local good, poor, hi, lo = pair_(c.case.want)
	Economy.addWand(good) Economy.addWand(poor)
	local a = c.e.actor
	local r = Players.root(me)
	r.CFrame = a.CFrame * R.CFrame.new(0, 0, -6)
	local function face(w) Players.equip(me, nil) S.run(0.3) check(Players.equip(me, w.id), "it cannot be taken up") S.run(0.6) return a:GetAttribute("Keen") end
	if hi >= 0.8 and lo < 0.3 then
		local f1, f2 = face(poor), face(good)
		table.insert(faces, `{f1}/{f2}`)
		check(f1 == 1, `the wrong wand: his face says {f1}`)
		check(f2 == 4, `the right wand: his face says {f2}`)
		Players.equip(me, nil)
		S.run(0.5)
		check(a:GetAttribute("Keen") == nil, "his face stays when the hand is empty")
		Players.equip(me, good.id)
	else Players.equip(me, good.id) S.run(0.3) end
	local before, was = D.coins, c.stage
	check(Customers.give(me), "it cannot be given yet: " .. c.stage)
	local q = 0
	while Customers.current() == c and q < 60 do S.run(0.25) q += 0.25 end
	check(c.sold and c.sold.id == good.id and D.coins > before, "it was not sold")
	if was == "hello" then early += 1 check(c.early == true, "nobody noticed that you knew") end
	check(not a.Parent or a:GetAttribute("Keen") == nil, "a face left behind")
	if D.wands[poor.id] then Economy.removeWand(poor.id) end
end
print(`  faces (wrong/right): {table.concat(faces, " ")}, given before they asked: {early}`)
check(#faces >= 1 and early >= 1, "nothing was really tried")
for _, p in S.problems do bad += 1 print("FAIL " .. tostring(p)) end
print(if bad == 0 then `day_keen: all good ({n} checks)` else `day_keen: {bad} FAILED`)
