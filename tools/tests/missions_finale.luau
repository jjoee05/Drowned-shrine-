--!nocheck
-- lune run tools/tests/missions_finale [filter] [talk]     The last night on the real Shop6. Owner: finale.
-- The bots do not peek: they decide at the door and in the hall by the rule of the game (two signs of one Mark agree), from what a player can see and is told.
local fs = require("@lune/fs")
local T = require("./missions_util")
local V3 = require("@lune/roblox").Vector3.new
local FLAT = V3(1, 0, 1)
T.dbg = require("@lune/process").args[3] ~= nil
local Bot = require("./night_finale_bot")
local setup, every, ALL, fx, sounds = Bot.setup, Bot.every, Bot.ALL, Bot.fx, Bot.sounds
local function case(name, o, check)
	T.case(name, { map = "Shop6", noRays = true, players = o.players or 1, seed = o.seed or 5, flags = o.flags or {}, day = 40, chapter = 6, thinkTime = 1 }, "finale", setup(o), function(r, W)
		local d = W.mod.live and W.mod.live.data or {}
		if W.stats then T.ok(W.stats.wrong == 0, `the counter's rule settles every caller ({W.stats.wrong} of {W.stats.judged} did not fit)`) end
		for n in W.fxNames or {} do T.ok(fx[n], "FX without a recipe: " .. n) end
		for n in W.soundNames or {} do T.ok(string.find(sounds, "\t" .. n .. " = ", 1, true) or string.find(sounds, "\t" .. n .. "_1 = ", 1, true), "no such sound: " .. n) end
		if check then check(r, W, W.last or d) end
	end, 14)
end
local function keep(W) W.task.spawn(function() while true do W.task.wait(1) if W.mod and W.mod.live then W.last = W.mod.live.data end end end) end
local function wins(r) T.ok(r.success and r.why == "done", "won") T.ok(r.flags.finaleGesture ~= nil, "a gesture was made") end

for _, n in { 1, 2, 4 } do
	case(`no allies, {n}`, { players = n, seed = 10 + n, pre = keep, shout = n == 4 }, function(r, W, d) wins(r) T.ok(d.mistakes == 0 and d.right >= 6, `clean door ({d.right} right, {d.mistakes} wrong)`) T.ok(n < 4 or next(d.shouts), "somebody shouted") end)
	case(`all kind, {n}`, { players = n, seed = 20 + n, flags = { allies = every("kind"), dragonHunt = { last = "pale" } }, pre = keep }, function(r, W, d) wins(r) for _, w in ALL do T.ok(d.came[w] == "kind", w .. " came") end end)
	case(`all wronged, {n}`, { players = n, seed = 30 + n, flags = { allies = every("wronged"), hollowWand = { name = "Best One", core = "phoenix" } }, pre = keep }, function(r, W, d) wins(r) for _, w in ALL do T.ok(d.came[w] == "wronged", w .. " came") end end)
end
case("wrong at every door, 2", { players = 2, seed = 41, door = "wrong", which = "wrong", twig = "bad", gesture = "ask", pre = keep }, function(r, W, d) T.ok(d.mistakes >= 6, "mistakes counted: " .. d.mistakes) T.ok(d.wrongIn > 0 and d.wrongOut > 0, "both kinds") if r.success then T.ok(d.falls >= 1, "the twig went quiet once") end end)
case("nobody answers the door, 2", { players = 2, seed = 42, door = "none", gesture = "point", pre = keep })
case("clumsy with his manners, 1", { players = 1, seed = 43, clumsy = true, pre = keep })
case("nobody does anything, 1", { players = 1, seed = 44, idle = true }, function(r) T.ok(not r.success and (r.why == "down" or r.why == "time"), "a clean failure: " .. r.why) end)
case("all down in the duel, 2", { players = 2, seed = 45, pre = function(W) keep(W) W.task.spawn(function() while not (W.last and W.last.stage == 2) do W.task.wait(0.5) end W.task.wait(4) W.mod.live.fell = 9 for _, p in W.players do W.hp[p] = 0 end end) end }, function(r) T.ok(not r.success and r.why == "down", "fails cleanly") T.ok(r.flags.finaleReached == 2, "the next night starts nearer") end)
case("the phoenix lifts them, 2", { players = 2, seed = 46, flags = { allies = { phoenix = "kind" } }, pre = function(W) keep(W) W.task.spawn(function() while not (W.last and W.last.stage == 1) do W.task.wait(0.5) end W.task.wait(4) for _, p in W.players do W.hp[p] = 0 end end) end }, function(r, W, d) wins(r) T.ok(d.came.phoenix == "kind", "it came") end)
case("the carrier leaves, 2", { players = 2, seed = 47, carrier = 1, pre = function(W)
	keep(W)
	W.task.spawn(function()
		while not (W.last and W.last.who) do W.task.wait(0.2) end
		W.task.wait(1)
		W.leave(W.last.who)
	end)
end }, function(r, W) T.ok(#W.players == 1, "one left") end)
case("everyone leaves in the siege, 3", { players = 3, seed = 48, pre = function(W) W.task.delay(40, function() for _, p in table.clone(W.players) do W.leave(p) end end) end }, function(r) T.ok(r.why == "gone", "ends at once") end)
case("leaves while answering, 2", { players = 2, seed = 49, pre = function(W) keep(W) W.task.delay(24, function() W.leave(W.players[2]) end) end }, wins)
case("time out", { players = 1, seed = 50, idle = true, pre = function(W) W.task.spawn(function() while true do W.task.wait(0.5) for _, p in W.players do W.hp[p] = 100 end end end) end }, function(r) T.ok(not r.success and r.why == "time", "the night runs out: " .. r.why) end)
case("second night, 1", { players = 1, seed = 51, flags = { finaleReached = 2, missions = { finale = { n = 0, tries = 2 } } }, pre = keep }, wins)
case("the real client, 1", { players = 1, seed = 52, client = true, flags = { allies = every("kind") }, pre = keep }, wins)
case("the real client, 2, wronged", { players = 2, seed = 53, client = true, shout = true, flags = { allies = every("wronged") }, pre = keep }, wins)
T.done()
