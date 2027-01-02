--!nocheck
-- lune run tools/tests/away_friend_lesson : THE FIRST LESSON WITH A FRIEND (server/Game State.tut), on the real server with robot players: he is there from the start, comes in at any step, leaves with the work half done, or only stands about. Owner: front.
local Mock, Bots = require("./mock"), require("./core_bots")
local V3 = require("@lune/roblox").Vector3.new
local bad, n = 0, 0
local function check(ok, what) n += 1 if not ok then bad += 1 print("FAIL " .. what) end end
local function play(name, o)
	local S = Mock.new({ seed = o.seed or 4, modules = Bots.missions(nil, 0.85), quiet = true })
	S.boot()
	local team = Bots.team()
	local a = Bots.add(S, team, "Ada", { skill = 0.8, afk = o.hostAfk })
	local M = function(k) return S.require("src/" .. k .. ".luau") end
	local D, Cast, Craft, Players = M("server/State").data, M("server/Cast"), M("server/Crafting"), M("server/Players")
	local t, order, last, b, came, gone, since, longest, at = 0, {}, nil, nil, nil, nil, 0, 0, nil
	if o.start then b = Bots.add(S, team, "Ben", { skill = 0.7, afk = o.afk }) came = 0 end
	while D.phase ~= "Night" and t < 1100 do
		S.run(0.25) t += 0.25 since += 0.25
		if D.tut ~= last then
			if since > longest and last then longest, at = since, last end
			last, since = D.tut, 0
			table.insert(order, tostring(D.tut))
		end
		if o.join and not b and D.tut == o.join and since > 3 then
			b = Bots.add(S, team, "Ben", { skill = 0.7, afk = o.afk }) came = t
			S.run(4) t += 4
			local r = b and Players.root((b.player or b))
			for _, p in Players.list() do if p.Name == "Ben" then r = Players.root(p) end end
			check(r ~= nil, name .. ": he has no body four seconds after he came")
			if r then local d = (r.Position - Cast.spot("Till").Position) * V3(1, 0, 1) check(d.Magnitude < 90, `{name}: he wakes {math.floor(d.Magnitude)} steps from the cart`) end
		end
		if o.leave and not gone and (o.leave == "busy" and Craft.busy() and since > 6 or o.leave == D.tut and since > 2) then
			for _, p in Players.list() do if p.Name == (o.who or "Ben") and (o.leave ~= "busy" or #Players.list() > 1) then S.leave(p) gone = t break end end
		end
	end
	local s = table.concat(order, " ")
	print(string.format("%-34s %s | night at %d s, longest step %s %d s%s%s", name, s, t, tostring(at), longest, if came then ", he came at " .. math.floor(came) else "", if gone then ", left at " .. math.floor(gone) else ""))
	check(at ~= "asked" or longest < 100, `{name}: {longest} s for one wand: it waits for somebody who is not there`)
	check(D.phase == "Night", `{name}: stuck at {tostring(D.tut)} in {D.phase}`)
	check(string.find(s, "come asked made sold asked made cart spell night", 1, true) ~= nil, `{name}: not the right way round: {s}`)
	check(#S.problems == 0, `{name}: {#S.problems} errors, first {tostring(S.problems[1])}`)
	check(not Craft.busy(), name .. ": somebody is still at the bench")
	if o.leave then check(gone ~= nil, name .. ": he never left, so nothing was tried") end
	if o.join then check(came ~= nil, name .. ": he never came, so nothing was tried") end
end
play("alone", {})
play("two from the start", { start = true })
play("two, the friend stands about", { start = true, afk = true })
for _, step in { "come", "asked", "made", "sold", "cart", "spell" } do play("a friend comes at " .. step, { join = step }) end
play("a friend comes and stands about", { join = "asked", afk = true })
play("the friend leaves at the bench", { start = true, leave = "busy", who = "Ben" })
play("the host leaves at the bench", { start = true, leave = "busy", who = "Ada" })
play("the friend leaves when asked", { start = true, leave = "asked", who = "Ben" })
play("the friend leaves at the spell", { start = true, leave = "spell", who = "Ben" })
-- the title page: he who goes first has wandered off
do
	local S = Mock.new({ seed = 6, modules = Bots.missions(nil, 0.85), quiet = true })
	S.boot()
	local M = function(k) return S.require("src/" .. k .. ".luau") end
	local D, Players = M("server/State").data, M("server/Players")
	local ada = S.join("Ada", 71)
	S.run(70)
	check(D.title and D.title.host == Players.uid(ada) and not D.title.idle, "title: alone, nobody waits, nobody is called away")
	local ben = S.join("Ben", 72)
	S.run(1)
	S.send(ben, "Begin", { newGame = true }) S.run(2)
	check(D.phase == "Title" and D.title.host == Players.uid(ada), "title: a friend cannot begin in his place")
	Players.touch(ada) S.run(3)
	check(not D.title.idle, "title: he is here")
	S.send(ben, "Begin", { take = true }) S.run(2)
	check(D.title.host == Players.uid(ada), "title: nobody is pushed aside while he is here")
	S.run(62)
	check(D.title.idle == true and D.title.host == Players.uid(ada), "title: a minute of silence, and the friend is offered his own shop; nothing happens by itself")
	S.send(ada, "Begin", { take = true }) S.run(1)
	check(D.title.host == Players.uid(ada), "title: he cannot take it from himself")
	S.send(ben, "Begin", { take = true }) S.run(3)
	check(D.title and D.title.host == Players.uid(ben) and not D.title.idle and D.title.ready, "title: now it is the friend's turn")
	S.send(ada, "Begin", { newGame = true }) S.run(1)
	check(D.phase == "Title", "title: and the first one is a guest")
	S.send(ben, "Begin", { newGame = true })
	S.run(20)
	check(D.phase == "Dawn", "title: the friend's shop opens, " .. tostring(D.phase))
	check(#S.problems == 0, "title: " .. tostring(S.problems[1]))
end
print(if bad == 0 then `away_friend_lesson: all good, {n} checks` else `away_friend_lesson: {bad} of {n} FAILED`)
require("@lune/process").exit(if bad == 0 then 0 else 1)
