--!nocheck
-- lune run tools/tests/missions_cliffs [case] [talk]   The Last Ember: carried up by bots through the server alone, then through the real client code.
local T = require("./missions_util")
local WANDS = require("./night_wands")
local R = require("@lune/roblox")
local V3, CF = R.Vector3.new, R.CFrame
local Bot = require("./night_cliffs_bot")
local play, d, press = Bot.play, Bot.d, Bot.press
local function case(n, k, o, check, extra)
	T.case(n, { map = "Area_cliffs", players = k, seed = o.seed or 3, wand = WANDS[o.with or "ash"] }, "cliffs", function(W)
		if not o.nobody then play(W, o) end
		if extra then extra(W) end
	end, check)
end
for _, w in { "twig", "ash", "oak", "whisker", "serpent", "tempest", "cinder" } do
	case("cliffs solo with " .. w, 1, { with = w }, function(r, W)
		T.ok(r.success and r.materials.phoenix >= 1, "a plume")
		T.ok(d(W).lit == 6, "every beacon") print("    lowest flame", d(W).low, "gusts on it", d(W).blown)
		T.ok(W.flags.allies and W.flags.allies.phoenix == "kind", "it remembers")
		T.ok(W.took > 60 and W.took < 420, "a good length " .. W.took)
	end)
end
case("cliffs solo, never turns to the wind", 1, { still = true, with = "twig", seed = 5 }, function(r, W) T.ok((d(W).blown or 0) >= 4, "it is blown about") print("    lowest flame", d(W).low, d(W).sparks) T.ok(r.success, "and it still gets there, lost " .. d(W).lost) end)
case("cliffs solo, dawdles", 1, { still = true, speed = 4, seed = 5 }, function(r, W) T.ok((d(W).sparks or 0) >= 1, "it dies to a spark (" .. d(W).lost .. " lost)") end)
case("cliffs trio", 3, { seed = 6 }, function(r) T.ok(r.success, "wins") end)
case("cliffs, nobody comes", 2, { nobody = true, seed = 4 }, function(r, W) T.ok(not r.success and W.took < 180, "it goes out") end)
case("cliffs, the one with the ember leaves", 2, { seed = 9 }, function(r) T.ok(r.success, "the other one takes it on") end, function(W) W.task.delay(40, function() W.leave(W.players[1]) end) end)
case("cliffs, all down", 2, { seed = 9 }, function(r) T.ok(r.why == "down", "ends") end, function(W) W.task.delay(30, function() W.mod.live.fell = 9 for _, p in W.players do W.hp[p] = 0 end end) end)
case("cliffs, everyone leaves", 2, { seed = 9 }, function(r) T.ok(r.why == "gone", "ends at once") end, function(W) W.task.delay(20, function() for _, p in table.clone(W.players) do W.leave(p) end end) end)
T.case("cliffs, falls off", { map = "Area_cliffs", players = 1, seed = 2, wand = WANDS.ash }, "cliffs", function(W)
	W.bot(W.players[1], function(p)
		while not d(W).P do W.task.wait(0.1) end
		local a = W.markers.Shelter2.Position
		for i = 0, 14 do
			W.root(p).CFrame = CF.new(a + V3(0, 100 - i * 5, 40))
			W.task.wait(0.1)
			if W.dmgTaken > 0 then break end
		end
		T.ok(W.dmgTaken > 0 and W.pos(p).Y < 12, "wakes up by the last fire")
	end)
end, function() end, 0.3)
for _, w in { "twig", "ash" } do
	T.case("cliffs through the real client, " .. w, { map = "Area_cliffs", players = 1, seed = 12, wand = WANDS[w] }, "cliffs", function(W) play(W, {}, W.client(W.players[1])) end, function(r, W) T.ok(r.success and (d(W).broke or 0) >= 2, "one button, " .. tostring(d(W).broke) .. " gusts broken, lost " .. tostring(d(W).lost)) end)
end
T.done()
