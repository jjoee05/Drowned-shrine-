--!nocheck
-- lune run tools/tests/day_resume [games] : HE PUTS THE CONTROLLER DOWN AND COMES BACK TOMORROW. A whole game in many sittings of a few minutes, each broken off anywhere: in the middle of a customer, a film, a night, the last night. Owner: day
-- Checked at every return: the same shop or a better one, not more than the day before, money and wands not gone, no error; and that the ending comes all the same.
local Mock, Bots = require("./mock"), require("./core_bots")
local bad, n = 0, 0
local function check(ok, what) n += 1 if not ok then bad += 1 if bad < 25 then print("FAIL " .. what) end end end
for game = 1, tonumber(require("@lune/process").args[1]) or 3 do
	local store = {}
	math.randomseed(game * 77)
	local was, sittings, total, ended, where = nil, 0, 0, false, {}
	while not ended and sittings < 90 do
		sittings += 1
		local S = Mock.new({ seed = game * 100 + sittings, modules = Bots.missions(nil, 0.85), quiet = true, store = store })
		S.boot()
		local team = Bots.team()
		Bots.add(S, team, "Ada", { id = 4242, skill = 0.75, newGame = sittings == 1 })
		local M = function(k) return S.require("src/" .. k .. ".luau") end
		local D = M("server/State").data
		local t = 0
		while (D.phase == nil or D.phase == "Title") and t < 90 do S.run(0.5) t += 0.5 end
		check(D.phase ~= "Title" and D.phase ~= nil, `game {game}, sitting {sittings}: it does not begin (left in {was and was.phase})`)
		if was then
			local here = `game {game}, sitting {sittings}, left day {was.day} {was.phase}`
			-- the server died while the new shop was going up: it is paid for, and stands within the first minute of the next sitting
			local built = 0
			while D.stage < was.stage and D.building == was.stage and built < 60 do S.run(1) built += 1 end
			check(D.stage >= was.stage, `{here}: shop {was.stage} is shop {D.stage} now, building {D.building}`)
			if built > 0 then print(`  {here}: the new shop was paid for and not up yet; it stood after {built} s`) end
			check(D.day >= was.day - 1 and D.day <= was.day + 1, `{here}: it is day {D.day}`)
			check(D.coins >= was.low * 0.95 - 5, `{here}: {was.low} coins at least, and now {D.coins}`)
			check((D.flags.finaleWon == true) == was.won or was.phase == "Finale" or was.phase == "Ending", here .. ": the ending is forgotten")
			for _, k in { "dragonDone", "thirteen", "firstWand" } do check(was.flags[k] == nil or D.flags[k] ~= nil or was.fresh[k], `{here}: {k} is forgotten`) end
		end
		local long = 60 + math.random() * 900
		local low, day, had, fresh = D.coins, D.day, {}, {}
		t = 0
		while t < long do
			S.run(1) t += 1
			if D.day ~= day then day, low = D.day, D.coins end
			low = math.min(low, D.coins)
			for _, k in { "dragonDone", "thirteen", "firstWand" } do if D.flags[k] ~= nil and not had[k] then had[k] = t end end
			if D.flags.finaleWon and D.phase == "Dawn" then ended = true break end
		end
		for k, at in had do if t - at < 200 then fresh[k] = true end end -- not yet written down: at most the last few minutes may be lost
		total += t
		was = { day = D.day, stage = D.stage, low = low, phase = tostring(D.phase), won = D.flags.finaleWon == true, flags = table.clone(D.flags), fresh = fresh }
		where[was.phase] = (where[was.phase] or 0) + 1
		check(#S.problems == 0, `game {game}, sitting {sittings}: {S.problems[1]}`)
		if sittings % 3 == 0 and not ended then -- the server simply dies; else he leaves as one does
		else
			S.leave(team.bots[1].player) S.run(3) S.close()
		end
	end
	local l = {}
	for k, v in where do table.insert(l, k .. " " .. v) end
	print(string.format("game %d: %d sittings, %.0f min, left in %s: %s", game, sittings, total / 60, table.concat(l, ", "), if ended then "ENDING, day " .. was.day else "NO ENDING"))
	check(ended, `game {game} never ends`)
end
print(if bad == 0 then `day_resume: all good ({n} checks)` else `day_resume: {bad} of {n} wrong`)
if bad > 0 then require("@lune/process").exit(1) end
