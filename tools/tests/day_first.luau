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
	local D, C, Cast = M("server/State").data, M("server/Customers"), M("server/Cast")
	local t, open, waits, seen, before = 0, nil, {}, {}, 0
	while D.day <= 1 and D.phase ~= "Closing" and t < 900 do
		S.run(0.25) t += 0.25
		if D.phase == "Dawn" and D.day == 1 then
			open = nil
			for _, a in S.workspace.Actors:GetChildren() do if a:GetAttribute("Who") == "customer" or a.Name == "ambrose" then
				local d = (a.Position - Cast.spot("Customer").Position).Magnitude
				if d > 12 and d < 27 then before += 1 end
			end end
		elseif D.phase == "Day" then
			open = open or t
			local q = C.current()
			if q and not seen[q] and (q.stage == "hello" or q.stage == "talking") then
				seen[q] = true
				table.insert(waits, t - open)
				local d = ((q.e.actor.Position - Cast.spot("Customer").Position) * require("@lune/roblox").Vector3.new(1, 0, 1)).Magnitude
				check(d < 3, string.format("seed %d: he talks from %.0f studs away", seed, d))
			end
		end
	end
	local l = {}
	for i, w in waits do l[i] = string.format("%.1f", w) end
	print(`seed {seed}: seconds from the open shop to the first word: {table.concat(l, ", ")}; stood waiting in the dark {before / 4} s`)
	check(#waits >= 1, "nobody came") -- Ambrose hands over to his scene so fast that a look every quarter second can miss him
	for _, w in waits do check(w <= 13, `somebody is waited for {w} s`) end
	check(before > 0, "nobody was ever seen waiting at the edge of the light")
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
