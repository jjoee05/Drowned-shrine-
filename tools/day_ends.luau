--!nocheck
-- lune run tools/day_ends <first seed> <last seed> [skill 0..1] [nights won 0..1] [players] : DOES IT END? Whole games by machine, one line each: the day and minute of every shop, of the ending, and what stuck if there was none in 40 days. Owner: day
local Mock, Bots = require("./tests/mock"), require("./tests/core_bots")
local a = require("@lune/process").args
local skill, luck = tonumber(a[3]) or 0.75, tonumber(a[4]) or 0.85
for seed = tonumber(a[1]) or 1, tonumber(a[2]) or 4 do
	local S = Mock.new({ seed = seed, modules = Bots.missions(nil, luck), quiet = true })
	S.boot()
	local team = Bots.team()
	for i = 1, tonumber(a[5]) or 1 do Bots.add(S, team, ({ "Ada", "Ben", "Cy", "Dot" })[i], { skill = skill }) end
	local D = S.require("src/server/State.luau").data
	local t, stage, l, done, long, since, last = 0, 1, {}, false, 0, 0, ""
	while D.day <= 40 and t < 30000 and not done do
		S.run(1) t += 1
		if D.stage ~= stage then stage = D.stage table.insert(l, string.format("shop %d day %d %.0f min", stage, D.day, t / 60)) end
		local k = tostring(D.phase) .. D.day
		if k ~= last then last, since = k, t end
		if t - since > long then long = t - since end
		if D.flags.finaleWon then done = true table.insert(l, string.format("ENDING day %d %.0f min", D.day, t / 60)) end
	end
	local logs = {}
	for id, m in D.flags.missions or {} do table.insert(logs, `{id} {m.n or 0}/{m.tries or 0}`) end
	print(`seed {seed}: ` .. table.concat(l, ", ") .. (if done then "" else `  NO END: stage {D.stage}, coins {D.coins}, {table.concat(logs, " ")}`) .. string.format("; longest one part of a day %d s; %d problems %s", long, #S.problems, S.problems[1] or ""))
end
