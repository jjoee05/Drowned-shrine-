--!nocheck
-- lune run tools/tests/core_play [days] [bots] [seed]     plays the real server with robot players and checks it all the way. Owner: core.
-- without arguments: three full days with 1 and with 3 bots (the mandatory playtest), then the whole story with 1, 2 and 4 bots.
-- lune run tools/tests/core_play story [bots] [seed]     only the whole story: six shops, the dragon, the finale, the ending and the day after.
--   The test hands out the coins for the next shop at every closing. One player walks in halfway through a night job; one leaves in the middle of a day.
--   Night missions are stand-ins (core_bots.missions): this proves the loop around them, not the missions.
local process = require("@lune/process")
local Mock = require("./mock")
local Bots = require("./core_bots")
local story = process.args[1] == "story"
local days, nb, seed = tonumber(process.args[1]) or 3, tonumber(process.args[2]), tonumber(process.args[3]) or 1
local NAMES = { "Ada", "Barnaby", "Cressida", "Dudley" }
local bad = 0
local function check(ok, msg)
	if not ok then
		bad += 1
		print("  FAIL " .. msg)
	end
end
local function play(n, sd)
	print(`\n=== {days} days, {n} bot(s), seed {sd}`)
	local w = Mock.new({ seed = sd, modules = Bots.missions(nil, 0.85), quiet = false })
	w.boot()
	local team = Bots.team()
	for i = 1, n do Bots.add(w, team, NAMES[i], { skill = 0.72 }) end
	local State = w.require("src/server/State.luau")
	local D = State.data
	local E, served = w.require("src/server/Economy.luau"), 0 -- the records book keeps only 40, so count customers as they are written in
	local record = E.record
	E.record = function(...)
		served += 1
		return record(...)
	end
	local phases, phase, t0, mark = {}, nil, 0, {}
	local maxActors = 0
	local host = team.bots[1]
	while D.day <= days and w.now() < days * 40 * 60 do
		w.run(1)
		if D.phase ~= phase then
			if phase then table.insert(phases, string.format("%s%d:%dm%02ds", string.sub(phase, 1, 3), mark.day, (w.now() - t0) // 60, (w.now() - t0) % 60)) end
			phase, t0, mark = D.phase, w.now(), { day = D.day }
			if phase == "Dawn" then print(string.format("  day %2d stage %d coins %5d rep %4.1f wands %d  t=%dmin", D.day, D.stage, D.coins, D.rep, (function() local k = 0 for _ in D.wands do k += 1 end return k end)(), w.now() // 60)) end
		end
		-- invariants
		check(D.coins >= 0 and D.coins % 1 == 0, "coins " .. tostring(D.coins))
		for id, k in D.materials do if k <= 0 or k % 1 ~= 0 then check(false, `material {id} = {k}`) end end
		local a = w.workspace:FindFirstChild("Actors")
		if a then maxActors = math.max(maxActors, #a:GetChildren()) end
		if #w.problems > 25 then break end
	end
	print("  " .. table.concat(phases, " "))
	print(string.format("  reached day %d in %d game minutes · certificates %d · wands revealed %d · customers %d · most actors %d · real maps %d", D.day, w.now() // 60, #team.certs, #team.reveals, served, maxActors, w.realMaps))
	check(D.day > days, "did not get through the days (phase " .. D.phase .. ")")
	check(D.flags.certFirst == true, "the inspector never came") -- he comes when he has something to say
	check(served >= 2 + (days - 1) * 2.5, `customers served: {served}`) -- ten throws of the dice on live 60: 7 to 9, on folk 7 to 10, 8.3 and 8.4 on average (31 Dec): one bot alone may have a slow day
	check(#D.records <= 40, "the records book should stop at 40")
	check(maxActors < 45, "too many actors")
	check(#w.problems == 0, #w.problems .. " warnings or errors")
	-- the replicated state of every client equals the server's
	for _, b in team.bots do
		for _, k in { "phase", "day", "stage", "coins", "rep" } do check(b.state[k] == D[k], `client {b.name} has {k}={tostring(b.state[k])}, server {tostring(D[k])}`) end
	end
	if #team.certs > 0 then
		local c = team.certs[#team.certs]
		print(string.format("  last certificate: %s, takings %d costs %d pay %d sold %d of %d, duels %d", c.grade.title, c.takings, c.costs, c.pay, c.sold, c.served, c.duels))
	end
	local parts = {}
	for k, v in w.sent do table.insert(parts, k .. " " .. v) end
	table.sort(parts)
	print("  remotes: " .. table.concat(parts, ", "))
	return w, team
end
local function campaign(n, sd)
	print(`\n=== the whole story, {n} bot(s), seed {sd}`)
	local w = Mock.new({ seed = sd, modules = Bots.missions(nil, 0.9), quiet = false })
	w.boot()
	local team = Bots.team()
	for i = 1, n do Bots.add(w, team, NAMES[i], { skill = 0.72 }) end
	local State, Economy, Players, Crafting = w.require("src/server/State.luau"), w.require("src/server/Economy.luau"), w.require("src/server/Players.luau"), w.require("src/server/Crafting.luau")
	local D = State.data
	local stages, seen, order, phase, since = {}, {}, {}, nil, 0
	local late, leaver, leftAt, granted, after = nil, nil, nil, 0, nil
	local longest, longestAt = 0, ""
	while w.now() < 12 * 3600 do
		w.run(1)
		if D.phase ~= phase then
			phase, since = D.phase, w.now()
			seen[phase] = (seen[phase] or 0) + 1
			if phase == "Dawn" and not stages[D.stage] then
				stages[D.stage] = D.day
				table.insert(order, `shop {D.stage} on day {D.day}`)
			end
			if phase == "Finale" or phase == "Ending" then table.insert(order, `{phase} day {D.day}`) end
			if phase == "Closing" and D.stage < 6 then -- the test's purse
				local need = Economy.nextStageCost() + 20 - D.coins
				if need > 0 then
					granted += need
					State.patch({ coins = D.coins + need })
				end
			end
			if phase == "Dawn" and seen.Ending then after = D.day end
		end
		if w.now() - since > longest then longest, longestAt = w.now() - since, `{phase} day {D.day}` end
		if w.now() - since > 45 * 60 then
			check(false, `stuck in {phase} on day {D.day}`)
			break
		end
		-- somebody walks in while the others are out at night
		if not late and D.day >= 2 and phase == "Night" and D.mission then
			late = Bots.add(w, team, "Late", { skill = 0.7, id = 9001 })
			late.since = w.now()
		end
		if late and not late.checked and w.now() - late.since > 6 then
			late.checked = true
			local me = D.players["9001"]
			check(me ~= nil, "the late player is not in State.players")
			check(late.state.phase == D.phase and late.state.stage == D.stage, `the late player sees {tostring(late.state.phase)}, the server is in {D.phase}`)
			if me then
				check(string.sub(me.where, 1, 5) == "Area_" or D.phase ~= "Night" or not D.mission, "the late player stands in " .. me.where .. " while the job runs elsewhere")
				late.wand = me.wandId ~= nil
			end
			check(Players.root(late.player) ~= nil, "the late player has no body")
		end
		-- somebody goes home while the shop is full: the second player, or the late one when we started alone
		if not leaver and D.day >= 3 and phase == "Day" and D.customer and w.now() - since > 40 then
			leaver = team.bots[if n > 1 then 2 else #team.bots]
			leftAt = w.now()
			w.leave(leaver.player)
		end
		if leaver and not leaver.checked and w.now() - leftAt > 3 then
			leaver.checked = true
			check(D.players[tostring(leaver.player.UserId)] == nil, "the player who left is still in State.players")
			for id, j in Crafting.jobs do for _, p in j.crew do check(p ~= leaver.player, "the player who left still works on " .. id) end end
		end
		check(D.coins >= 0 and D.coins % 1 == 0, "coins " .. tostring(D.coins))
		if #w.problems > 25 or bad > 40 then break end
		if after and D.phase == "Day" then break end -- the morning after the ending has come and the bell has rung
	end
	print("  " .. table.concat(order, " · "))
	print(string.format("  day %d after %d game minutes · handed out %d coins · certificates %d · finales %d · longest wait %s %ds · late player had a wand: %s", D.day, w.now() // 60, granted, #team.certs, seen.Finale or 0, longestAt, longest, tostring(late and late.wand)))
	for k = 1, 6 do check(stages[k] ~= nil, "never opened shop " .. k) end
	check(seen.Finale ~= nil, "no finale")
	check(seen.Ending ~= nil, "no ending")
	check(D.flags.finaleWon == true and D.flags.endless == true, "the ending did not stick")
	check(after ~= nil, "no morning after the ending")
	check(late ~= nil and late.checked == true, "nobody joined late")
	check(leaver ~= nil and leaver.checked == true, "nobody left")
	check(#w.problems == 0, #w.problems .. " warnings or errors")
	for _, b in team.bots do
		if b.player.Parent then for _, k in { "phase", "day", "stage", "coins", "rep" } do check(b.state[k] == D[k], `client {b.name} has {k}={tostring(b.state[k])}, server {tostring(D[k])}`) end end
	end
end
if not story then for _, n in if nb then { nb } else { 1, 3 } do play(n, seed) end end
if story or #process.args == 0 then for _, n in if story and nb then { nb } else { 1, 2, 4 } do campaign(n, seed) end end
print(if bad == 0 then "\nPLAY OK" else `\nPLAY FAILED ({bad})`)
process.exit(if bad == 0 then 0 else 1)
