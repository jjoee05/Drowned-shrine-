--!nocheck
-- lune run tools/day_waits [days] [seed] : every stretch in which a quick player (reads at once, makes, sells, closes) can do nothing but wait, longer than 6 s, and what was going on. Owner: day.
local process = require("@lune/process")
local Mock, Bots = require("./tests/mock"), require("./tests/core_bots")
local days, seed = tonumber(process.args[1]) or 6, tonumber(process.args[2]) or 5
local S = Mock.new({ seed = seed, modules = Bots.missions(nil, 0.85), quiet = true })
S.boot()
local team = Bots.team()
Bots.add(S, team, "Ada", { skill = 0.8 })
local D = S.require("src/server/State.luau").data
local M = function(k) return S.require("src/server/" .. k .. ".luau") end
local Cr, Cu = M("Crafting"), M("Customers")
local t, from, why, last, sum = 0, nil, nil, "", {}
local function can()
	if D.phase == "Dawn" then
		if Cr.busy() then return nil end
		if string.find(D.objective or "", "^Make") or string.find(D.objective or "", "^Ring") then return nil end
		return "dawn: " .. tostring(D.objective)
	elseif D.phase == "Day" then
		if Cr.busy() then return nil end
		local c = Cu.current()
		if not c then return "day: nobody at the counter" end
		if c.stage == "talking" then return nil end
		return "day: " .. tostring(c.stage)
	elseif D.phase == "Closing" then
		if string.find(D.objective or "", "^Close") or string.find(D.objective or "", "^Buy") or string.find(D.objective or "", "^Move") then return nil end
		return "evening: " .. tostring(D.objective)
	end
	return nil
end
while D.day <= days and t < days * 1500 do
	S.run(0.25) t += 0.25
	local w = can()
	if w ~= why then
		if why and from and t - from > 6 then
			print(string.format("day %d %s  %5.1f s  %s", D.day, D.phase, t - from, why))
		end
		if why and from then local k = `{D.day} {string.match(why, "^%a+")}` sum[k] = (sum[k] or 0) + t - from end
		why, from = w, t
	end
end
local keys = {} for k in sum do table.insert(keys, k) end table.sort(keys)
for _, k in keys do print(string.format("  %-12s %5.0f s waited", k, sum[k])) end
