--!nocheck
-- lune run tools/tests/home_came     what went wrong in the night walks into the shop next day, and a sign seen through in the night is today's sign. Owner: home lead.
local process = require("@lune/process")
local Mock, Bots = require("./mock"), require("./core_bots")
local bad = 0
local function check(ok, m) if not ok then bad += 1 print("FAIL " .. m) end end
for i, flag in { "followed", "echoLoose", "politeCrossed" } do
	local w = Mock.new({ seed = i, modules = Bots.missions(nil, 1), quiet = true })
	w.boot()
	local team = Bots.team()
	Bots.add(w, team, "Ada", { skill = 0.9 })
	local D = w.require("src/server/State.luau").data
	local C = w.require("src/server/Customers.luau")
	w.runUntil(function() return D.phase == "Night" and D.day >= 1 end, 3000)
	D.stage, D.chapter = 3, 3
	D.flags[flag], D.flags.hushedTip = D.day, { sign = "quiet", day = D.day }
	D.flags.chalked = "The tall clock"
	local day = D.day
	w.runUntil(function() return D.day > day and #(C.today or {}) > 0 end, 3000)
	w.run(2)
	local n = 0
	for _, c in C.today do if c.cameHome == flag then n += 1 check(c.guilty, flag .. " is one of the Hushed") check(#c.greeting > 10, "says something") end end
	check(n == 1, `{flag}: {n} came home`)
	check(D.paper.sign == "quiet", "the paper is about the sign you learnt: " .. tostring(D.paper.sign))
	check(string.find(D.paper.articles[2].title, "Chalks") ~= nil, "chalk joke printed")
	check(D.flags[flag] == nil, "used up")
	check(#w.problems == 0, "problems: " .. tostring(w.problems[1]))
end
print(if bad == 0 then "home_came: all good" else `home_came: {bad} failed`)
process.exit(if bad == 0 then 0 else 1)
