--!nocheck
-- lune run tools/tests/day_first : THE FIRST TWO CUSTOMERS on the real server. They set out while the wand is being made, wait at the edge of the light, and are not spoken for before they stand at the counter
local Mock, Bots = require("./mock"), require("./core_bots")
local bad, n = 0, 0
local function check(ok, what) n += 1 if not ok then bad += 1 print("FAIL " .. what) end end
for _, seed in { 3, 5, 8 } do
	local S = Mock.new({ seed = seed, modules = Bots.missions(nil, 0.85), quiet = true })
	S.boot()
	local team = Bots.team()
	Bots.add(S, team, "Ada", { skill = 0.8 })
	local M = function(k) return S.require("src/" .. k .. ".luau") end
	local D, C, Cast, Craft = M("server/State").data, M("server/Customers"), M("server/Cast"), M("server/Crafting")
	local V3 = require("@lune/roblox").Vector3.new
	local t, said, order, sold, gap, before, last = 0, {}, {}, nil, nil, 0, nil
	while D.day <= 1 and D.phase ~= "Closing" and t < 900 do
		S.run(0.25) t += 0.25
		if D.tut ~= last then last = D.tut table.insert(order, tostring(D.tut)) if last == "sold" then sold = t end end
		if Craft.busy() then check(order[#order] == "asked", `seed {seed}: a wand is being made and nobody has asked ({order[#order]})`) end
		if D.phase == "Day" then
			if D.tut == "asked" or D.tut == "made" then for _, a in S.workspace.Actors:GetChildren() do if a:GetAttribute("Who") == "customer" then
				local d = (a.Position - Cast.spot("Customer").Position).Magnitude
				if d > 12 and d < 27 then before += 1 end
			end end end
			local q = C.current()
			if q and not said[q] and (q.stage == "hello" or q.stage == "talking" or q.stage == "waiting") then
				said[q] = true
				if sold and not gap then gap = t - sold end
				check(((q.e.actor.Position - Cast.spot("Customer").Position) * V3(1, 0, 1)).Magnitude < 3, `seed {seed}: he talks from far away`)
			end
		end
	end
	local o = table.concat(order, " ")
	print(`seed {seed}: {o}; the second one speaks {gap} s after the first has paid, stood waiting in the dark {before / 4} s; the evening at {t} s`)
	check(string.find(o, "come asked made sold asked made", 1, true) ~= nil, "not the right way round: " .. o)
	check(gap and gap <= 16, `the second one is waited for {gap} s`)
	check(before > 0, "nobody was ever seen waiting at the edge of the light")
	check((D.flags.sold or 0) >= 2, "not two sold")
end
-- who has had a shop before is asked, and can go straight to the evening; who says nothing is shown
for _, answer in { "skip", "show" } do
	local S = Mock.new({ seed = 6, modules = Bots.missions(nil, 0.85), quiet = true })
	S.boot()
	local M = function(k) return S.require("src/" .. k .. ".luau") end
	local D, Cast = M("server/State").data, M("server/Cast")
	local ask, asked = Cast.ask, 0
	Cast.ask = function(p, q) if q.speaker == "pip" and q.choices and q.choices[2] and q.choices[2].id == "skip" then asked += 1 S.task.wait(1) return answer end return ask(p, q) end
	local fresh = M("server/Economy").fresh
	M("server/Economy").fresh = function(...) local r = fresh(...) D.flags.knows = true return r end
	Bots.add(S, Bots.team(), "Ada", { skill = 0.8 })
	local t, made = 0, false
	while D.phase ~= "Night" and t < 900 do S.run(0.25) t += 0.25 made = made or not not M("server/Crafting").busy() end
	print(`asked by Pip, answer "{answer}": the night comes after {t} s`)
	check(asked == 1 and D.phase == "Night" and D.flags.firstWand ~= nil and (D.flags.sold or 0) >= 2 and D.upgrades.cart2, "the evening is not as it should be after " .. answer)
	check(made == (answer == "show"), "the bench, after " .. answer)
	check(answer == "show" or t < 75, "skipping takes " .. t .. " s")
	check(#S.problems == 0, tostring(S.problems[1]))
end
-- the first spell: four dead lanterns on the evening of the first day, lit by us, or by themselves if we only stand there
for _, hit in { true, false } do
	local S = Mock.new({ seed = 4, modules = Bots.missions(nil, 0.85), quiet = true })
	S.boot()
	Bots.add(S, Bots.team(), "Ada", { skill = 0.8 })
	local M = function(k) return S.require("src/" .. k .. ".luau") end
	local D, Kit, First = M("server/State").data, M("server/Missions/_kit"), M("server/DayFirstSpell")
	local enemy, made = Kit.Combat.enemy, 0
	Kit.Combat.enemy = function(part, x)
		local e = enemy(part, x)
		if part.Name == "FirstLantern" and part:GetAttribute("Lantern") then made += 1 if hit then S.task.spawn(function() S.task.wait(1.5 * made) if e.alive then e:hurt(9, { by = M("server/Players").list()[1], at = e:center() }) end end) end end
		return e
	end
	local t, from, to, title = 0, nil, nil, nil
	while D.phase ~= "Night" and t < 900 do
		S.run(0.25) t += 0.25
		if D.mission and D.mission.id == "firstspell" then from = from or t to = t title = D.objective end
	end
	print(`the first spell, {if hit then "shot" else "only looked at"}: {made} lanterns, {First.lit} lit, {to and to - from} s, "{title}"`)
	check(made == 4 and First.lit == 4, "the lanterns do not all burn")
	check(to and to - from < (if hit then 12 else 55), "it takes too long")
	check(D.phase == "Night" and D.mission == nil and not M("server/Players").fighting and not Kit.Combat.active, "it does not end")
	S.run(50)
	local left = 0
	for _, a in M("shared/Actor").folder():GetChildren() do if a.Name == "FirstLantern" then left += 1 end end
	check(left == 0 and #S.problems == 0, "left behind: " .. left .. " " .. tostring(S.problems[1]))
	Kit.Combat.enemy = enemy
end
print(if bad == 0 then `day_first: all good ({n} checks)` else `day_first: {bad} of {n} wrong`)
if bad > 0 then require("@lune/process").exit(1) end
