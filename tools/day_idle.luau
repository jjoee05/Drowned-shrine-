--!nocheck
-- lune run tools/day_idle [days] 1 [seed] Dawn|Day|Closing|Night|Wrong (gives the worst fit)|Mean (never buys) : the same record of somebody who does NOTHING in that part of the day from day 2 on. Owner: day.
-- The first bot reads at a child's pace: it presses "next" when a line has been up as long as it takes to read.
local process = require("@lune/process")
local Mock, Bots = require("./tests/mock"), require("./tests/core_bots")
local days, n, seed = tonumber(process.args[1]) or 2, tonumber(process.args[2]) or 1, tonumber(process.args[3]) or 1
local w = Mock.new({ seed = seed, modules = Bots.missions(nil, 0.85), quiet = true })
w.boot()
local team = Bots.team()
local t0 = nil
local words, lines, talk = 0, 0, 0
local function say(s) print(string.format("%3d:%02d  %s", (w.now() - (t0 or w.now())) // 60, (w.now() - (t0 or w.now())) % 60, s)) end
local on, bot = w.on, nil
w.on = function(p, fn) if not bot then bot = fn end return on(p, fn) end
for i = 1, n do Bots.add(w, team, ({ "Ada", "Barnaby", "Cressida", "Dudley" })[i], { skill = 0.7, wrong = process.args[4] == "Wrong", mean = process.args[4] == "Mean" }) end
local D = w.require("src/server/State.luau").data
on(team.bots[1].player, function(ev, a, x)
	w.task.spawn(bot, ev, a, x)
	if ev == "Cutscene" then t0 = t0 or w.now() say(`CUTSCENE {a} {x and x.seconds or ""}s`) end
	if not t0 then return end
	if ev == "State" then
		if a.phase then say("======== " .. tostring(a.phase) .. " day " .. tostring(D.day) .. ", coins " .. tostring(D.coins)) local m = {} for k, v in D.flags.missions or {} do table.insert(m, k .. " " .. v.n .. "/" .. v.tries) end say("  nights so far: " .. table.concat(m, ", ")) end
		if a.objective and a.objective ~= "\0nil" then say("GOAL  " .. a.objective) end
		if a.coach ~= nil then local c = a.coach say("COACH " .. (if type(c) ~= "table" then "gone" elseif c.go then "drives off" elseif c.board then "he comes back, the door opens" else "is coming")) end
		if type(a.customer) == "table" and a.customer.id ~= team.cid then team.cid = a.customer.id say(`customer {a.customer.name}: wants "{a.customer.want}"`) end
	elseif ev == "Dialogue" and a then
		words += select(2, string.gsub(a.text or "", "%S+", "")) lines += 1
		say(`  {a.speaker or "?"}: {a.text}{if a.choices then "   [" .. #a.choices .. " choices]" else ""}`)
	elseif ev == "Toast" then say("  note: " .. tostring(type(a) == "table" and a.text or a))
	elseif ev == "Open" then say("  PANEL " .. tostring(a))
	elseif ev == "CraftBegin" then say("  crafting…") elseif ev == "CraftReveal" then say("  wand made") elseif ev == "Certificate" then say("  CERTIFICATE screen") end
end)
local sleeps = process.args[4] or "Day"
while D.day <= days and w.now() < days * 2400 do w.run(0.5) team.bots[1].afk = D.day >= 2 and D.phase == sleeps end
print(string.format("\n%d lines, %d words in %d days", lines, words, days))
