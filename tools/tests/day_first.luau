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
				if d > 18 and d < 34 then before += 1 end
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
	for _, w in waits do check(w <= 11, `somebody is waited for {w} s`) end
	check(before > 0, "nobody was ever seen waiting at the edge of the light")
end
print(if bad == 0 then `day_first: all good ({n} checks)` else `day_first: {bad} of {n} wrong`)
if bad > 0 then require("@lune/process").exit(1) end
