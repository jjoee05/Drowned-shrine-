--!nocheck
-- lune run tools/tests/day_line : THE QUEUE IS WORK FOR EVERYBODY (server/DayLine) on the real server with four players. Ask, show, give, kept, and at the counter it goes by itself; a wrong wand costs nothing; a kept wand is in nobody's hands; nothing stays kept
local R = require("@lune/roblox")
local Mock, Bots = require("./mock"), require("./core_bots")
local bad, n = 0, 0
local function check(ok, what) n += 1 if not ok then bad += 1 print("FAIL " .. what) end end
local S = Mock.new({ seed = 7, modules = Bots.missions(nil, 0.85), quiet = true })
S.boot()
local team = Bots.team()
for _, name in { "Ada", "Barnaby", "Cressida", "Dudley" } do Bots.add(S, team, name, { skill = 0.9 }) end
local M = function(k) return S.require("src/" .. k .. ".luau") end
local D, Customers, Players, WandMath, Economy, Line = M("server/State").data, M("server/Customers"), M("server/Players"), M("shared/WandMath"), M("server/Economy"), M("server/DayLine")
local t = 0
while not (D.phase == "Day" and D.day >= 2 and D.dayKind ~= "rush") and t < 6000 do S.run(1) t += 1 end
for _, b in team.bots do b.afk = true end
for id in D.wands do Economy.removeWand(id) end
local function made(wood, core) local w = WandMath.make({ id = Economy.wandId(), wood = wood, core = core, rune = "none", pattern = "twig", scores = { carve = 0.9, core = 0.9, bind = 0.9, flick = 0.9 }, maker = "Ada", day = D.day, roll = 0.5 }) Economy.addWand(w) return w end
for _, wood in { "ash", "oak", "willow", "birch", "yew", "holly", "hazel" } do for _, core in { "none", "feather", "whisker" } do pcall(made, wood, core) end end
local me, second = team.bots[2].player, team.bots[3].player
local function prompt(e) local at = e.actor:FindFirstChild("LineWand") return at and at:FindFirstChild("LineWand") end
local function stand(p, e) Players.root(p).CFrame = e.actor.CFrame * R.CFrame.new(0, 0, -3) end
for i, b in team.bots do Players.root(b.player).CFrame = R.CFrame.new(Players.root(b.player).Position + R.Vector3.new(200 + 30 * i, 0, 0)) Players.equip(b.player, nil) end
local e
t = 0
while t < 90 do
	for i, q in Customers.queue() do if i > 1 and prompt(q) then e = q break end end
	if e then break end
	S.run(0.25) t += 0.25
end
check(e ~= nil, "nobody in the queue can be asked")
if e then
	check(Customers.queue()[1] ~= e and prompt(Customers.queue()[1]) == nil, "the one at the counter is asked twice")
	stand(me, e)
	local pr = prompt(e)
	check(pr.ActionText == "What are you after?", "it says " .. pr.ActionText)
	pr.Triggered:Fire(me)
	S.run(0.4)
	check(e.actor:GetAttribute("Wants") == e.case.want.text and pr.ActionText == "Give the wand", "he does not say what he wants")
	local suits = {}
	for _, w in D.wands do table.insert(suits, { w = w, m = WandMath.match(w, e.case.want) }) end
	table.sort(suits, function(a, b) return a.m > b.m end)
	local good, poor = suits[1], suits[#suits]
	print(string.format("%s wants %s: best %.2f, worst %.2f", e.case.name, e.case.want.text, good.m, poor.m))
	local coins, rep = D.coins, D.rep
	if poor.m < 0.5 then
		Players.equip(me, poor.w.id)
		S.run(0.8)
		check((e.actor:GetAttribute("Keen") or 9) <= 2, "his face likes the wrong one")
		pr.Triggered:Fire(me)
		S.run(0.6)
		check(e.picked == nil and not D.wands[poor.w.id].keep and D.rep == rep, "the wrong one was kept, or cost something")
	end
	if good.m > 0.6 then
		Players.equip(me, good.w.id)
		S.run(0.8)
		check((e.actor:GetAttribute("Keen") or 0) >= 3, "his face does not show it")
		pr.Triggered:Fire(me)
		S.run(0.3)
		check(e.picked and D.wands[good.w.id].keep == e.case.name, "he does not keep it")
		check(Players.wandOf(me) == nil or Players.wandOf(me).id ~= good.w.id, "it is still in my hand")
		check(Players.equip(second, good.w.id) == false, "somebody else can take it up")
		S.run(2)
		check(e.actor:GetAttribute("Holding") ~= nil and prompt(e) == nil, "it is not in his hand, or he can still be asked")
		local sold = nil
		t = 0
		while D.wands[good.w.id] and t < 400 do -- those before him are sent through
			S.run(0.25) t += 0.25
			local c = Customers.current()
			if c and c.case ~= e.case then c.patience = 0 elseif c and c.case == e.case then sold = sold or t end
		end
		check(D.wands[good.w.id] == nil, "he never paid")
		check(D.coins > coins, "no coins")
		if sold then print(string.format("at the counter he took %.1f s", t - sold)) check(t - sold < 14, "he took as long as anybody") end
	end
end
t = 0
while D.phase == "Day" and t < 900 do
	local c = Customers.current()
	if c then c.patience = 0 end
	S.run(0.5) t += 0.5
end
for _, w in D.wands do check(w.keep == nil, w.name .. " is still kept") end
print(if bad == 0 then `day_line: all good ({n} checks)` else `day_line: {bad} of {n} wrong`)
if bad > 0 then require("@lune/process").exit(1) end
