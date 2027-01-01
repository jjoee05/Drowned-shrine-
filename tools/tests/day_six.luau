--!nocheck
-- lune run tools/tests/day_six [bots] [seed] : how long is the biggest shop ours before the last night takes it, and what is there to do in it? Plays the whole story with a purse handed out for shops 1 to 5, then only watches. Owner: day (nights, 1 Jan 2027, while Day sleeps).
local process = require("@lune/process")
local Mock, Bots = require("./mock"), require("./core_bots")
local nb, seed = tonumber(process.args[1]) or 1, tonumber(process.args[2]) or 1
local w = Mock.new({ seed = seed, modules = Bots.missions(nil, 0.9), quiet = true })
w.boot()
local team = Bots.team()
for i = 1, nb do Bots.add(w, team, ({ "Ada", "Barnaby", "Cressida", "Dudley" })[i], { skill = 0.72 }) end
local State, Economy = w.require("src/server/State.luau"), w.require("src/server/Economy.luau")
local D, phase, since, six, line = State.data, nil, 0, nil, {}
while w.now() < 12 * 3600 do
	w.run(1)
	if D.phase ~= phase then
		if six and phase then table.insert(line, string.format("day %d %-8s %5.1f min  coins %5d  %s", D.day, phase, (w.now() - since) / 60, D.coins, if phase == "Night" then tostring(D.flags.lastNight or "") else tostring(D.dayKind or ""))) end
		phase, since = D.phase, w.now()
		if phase == "Dawn" and D.stage == 6 and not six then six = w.now() end
		if phase == "Closing" and D.stage < 6 then
			local need = Economy.nextStageCost() + 20 - D.coins
			if need > 0 then State.patch({ coins = D.coins + need }) end
		end
		if phase == "Finale" or phase == "Ending" then break end
	end
	if w.now() - since > 45 * 60 then print("stuck in " .. phase) break end
end
print(table.concat(line, "\n"))
print(string.format("SHOP 6: %.1f minutes before the last night (stand-in nights are short: a real one is about 7)", (w.now() - (six or w.now())) / 60))
