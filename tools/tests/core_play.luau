--!nocheck
-- lune run tools/tests/core_play [days] [bots] [seed]     plays the real server with robot players and checks it all the way. Owner: core.
-- without arguments: three full days with 1 and with 3 bots (the mandatory playtest).
local process = require("@lune/process")
local Mock = require("./mock")
local Bots = require("./core_bots")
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
	check(#team.certs >= days, "certificates")
	check(served >= days * 3, `customers served: {served}`)
	check(#D.records <= 40, "the records book should stop at 40")
	check(maxActors < 45, "too many actors")
	check(#w.problems == 0, #w.problems .. " warnings or errors")
	-- the replicated state of every client equals the server's
	for _, b in team.bots do
		for _, k in { "phase", "day", "stage", "coins", "rep" } do check(b.state[k] == D[k], `client {b.name} has {k}={tostring(b.state[k])}, server {tostring(D[k])}`) end
	end
	if #team.certs > 0 then
		local c = team.certs[#team.certs]
		print(string.format("  last certificate: %s, takings %d costs %d pay %d sold %d caught %d missed %d accused %d", c.grade.title, c.takings, c.costs, c.pay, c.sold, c.hushedCaught, c.hushedMissed, c.innocentsAccused))
	end
	local parts = {}
	for k, v in w.sent do table.insert(parts, k .. " " .. v) end
	table.sort(parts)
	print("  remotes: " .. table.concat(parts, ", "))
	return w, team
end
for _, n in if nb then { nb } else { 1, 3 } do play(n, seed) end
print(if bad == 0 then "\nPLAY OK" else `\nPLAY FAILED ({bad})`)
process.exit(if bad == 0 then 0 else 1)
