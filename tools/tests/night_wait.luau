--!nocheck
-- lune run tools/tests/night_wait : a name on the night board can be taken off again before the lantern leaves, alone and with a friend (Jamie, 2 Jan 2027, 16:29: started by accident, no way to cancel). Owner: nights.
local Mock, Bots = require("./mock"), require("./core_bots")
local process = require("@lune/process")
local bad, n = 0, 0
local function ok(v, m) n += 1 if not v then bad += 1 print("  FAIL " .. m) end end
for _, many in { 1, 2 } do
	local w = Mock.new({ seed = 11, modules = Bots.missions(nil, 0.85) })
	w.boot()
	local State, Night = w.require("src/server/State.luau"), w.require("src/server/Night.luau")
	local D = State.data
	local team = Bots.team()
	local log = {}
	for i = 1, many do Bots.add(w, team, ({ "Ada", "Bee" })[i], { skill = 0.8 }) end
	local held = true -- while this is true nobody's "I'll go" but ours reaches the board
	local choose = w.send
	w.send = function(p, name, a, ...) if name == "ChooseJob" and held then return end return choose(p, name, a, ...) end
	local all, me = team.bots, team.bots[1].player
	local done = false
	w.spawn(function()
		while D.phase ~= "Night" or not D.votes do w.task.wait(0.1) end
		local job
		for _, j in D.jobs do if j.unlocked and j.id ~= "rest" then job = j.id break end end
		local function say(x, who) choose(who or me, "ChooseJob", x) end
		ok(job ~= nil, "there is work tonight")
		for _, b in all do say(job, b.player) end
		w.task.wait(1)
		ok(D.countdown ~= nil, many .. ": everybody signed, the lantern counts")
		ok(D.countdown and D.countdown.at - w.workspace:GetServerTimeNow() > 2.5, many .. ": and leaves time to think again")
		say("wait")
		w.task.wait(0.6)
		ok(next(D.votes) == nil or many > 1, many .. ": the name is off")
		ok(many > 1 or D.countdown == nil, many .. ": and nothing counts")
		w.task.wait(6)
		ok(not Night.live and D.phase == "Night", many .. ": six seconds on, nobody has left")
		say("wait") say("wait")
		say(job)
		w.task.wait(7)
		ok(D.votes == nil, many .. ": said again, and off they go")
		held = false
		done = true
	end)
	for _ = 1, 400 do w.run(5) if done then break end end
	ok(done, many .. ": the board was reached")
	for _, q in w.problems do ok(false, string.sub(tostring(q), 1, 200)) end
end
print(if bad == 0 then `night_wait: all good, {n} checks` else `night_wait: {bad} of {n} FAILED`)
process.exit(if bad == 0 then 0 else 1)
