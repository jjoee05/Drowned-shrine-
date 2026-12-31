--!nocheck
-- lune run tools/tests/missions_dragon [case] [talk]   The Dragon, one night: fought by bots through the server alone, then with the real client code running and the last beat played through it.
local fs = require("@lune/fs")
local T = require("./missions_util")
local WANDS = require("./night_wands")
local R = require("@lune/roblox")
local V3, CF = R.Vector3.new, R.CFrame
local FLAT = V3(1, 0, 1)
local sounds, fx = {}, {}
do
	local s = require("../../src/shared/gen/Sounds")
	for k in s.regions do sounds[k] = true end
	for k in s.variants do sounds[k] = true end
	for n in string.gmatch(fs.readFile("src/client/Audio.luau"), "([%w_]+) = {") do sounds[n] = true end
	for n in string.gmatch(fs.readFile("src/client/FX/Recipes.luau"), "R%.(%w+)[ (]") do fx[n] = true end
end
local Bot = require("./night_dragon_bot")
local d, play = Bot.d, Bot.play
local function case(n, k, o, check, extra)
	T.case(n, { map = "Area_mountain", players = k, seed = o.seed or 3, wand = WANDS[o.with or "serpent"], flags = o.flags }, "dragon", function(W)
		if not o.nobody then play(W, o) end
		if extra then extra(W) end
	end, function(r, W)
		if check then check(r, W) end
		if W.mod.live then print("    grade " .. (if W.mod.live.graded then W.mod.live.graded.grade .. string.format(" %.2f", W.mod.live.graded.score) else "none") .. ", choked " .. tostring(d(W).choked) .. ", back " .. tostring(d(W).back) .. "/" .. tostring(d(W).spat) .. ", burns " .. tostring(d(W).burns) .. ", beats " .. tostring(d(W).good) .. "/" .. tostring(d(W).beats) .. " run " .. tostring(d(W).run) .. ", lasts " .. tostring(d(W).lasts) .. ", fell " .. tostring(W.mod.live.fell) .. ", chain " .. tostring(d(W).chain))
		print("    sweeps " .. tostring(d(W).sweeps) .. ", hid " .. tostring(d(W).hid) .. ", flights " .. tostring(d(W).flights) .. ", chest hits " .. tostring(d(W).chest) .. ", laid out " .. tostring(d(W).downs or 0) .. ", flung " .. tostring(d(W).flung or 0) .. ", " .. tostring(d(W).how)) end
	end)
end
for _, k in { "cinder", "tempest", "pale" } do
	case("dragon solo, " .. k, 1, { flags = { dragonHunt = { stage = 1, met = {}, type = k } } }, function(r, W)
		T.ok(r.success and (r.materials["dragon_" .. k] or 0) + (r.materials["dragon_" .. k .. "_given"] or 0) == 1, "a heartstring of its own kind")
		T.ok(W.flags.dragonHunt and r.flags.dragonHunt.met[k] ~= nil and r.flags.dragonHunt.type == nil, "the next one will be another")
		T.ok(W.took > 80 and W.took < 420, "a good length " .. W.took)
	end)
end
for _, w in { "ash", "oak", "cinder", "tempest", "whisker" } do case("dragon solo with " .. w, 1, { with = w, seed = 7 }, function(r, W) T.ok(r.success or r.why == "down", "won or lost, but it ends") T.ok(W.took < 560, "in time") end) end
case("dragon trio", 3, { seed = 6 }, function(r) T.ok(r.success, "wins") end)
case("dragon four", 4, { seed = 8, with = "oak", skill = 0.92 }, function(r) T.ok(r.success, "wins") end)
case("dragon solo, no good at dodging", 1, { skill = 0.2, seed = 5 }, function(r, W) T.ok(W.dmgTaken > 60, "it hurts") end)
case("dragon, stands and looks", 1, { still = true, seed = 5 }, function(r, W) T.ok(not r.success, "is eaten") T.ok(r.flags.dragonHunt and r.flags.dragonHunt.type ~= nil, "and the same one is there tomorrow") end)
case("dragon, everyone leaves", 2, { seed = 9 }, function(r) T.ok(r.why == "gone", "ends at once") end, function(W) W.task.delay(30, function() for _, p in table.clone(W.players) do W.leave(p) end end) end)
case("dragon, partner leaves in the middle", 2, { seed = 9 }, function(r) T.ok(r.why ~= "error", "goes on") end, function(W) W.task.delay(60, function() W.leave(W.players[2]) end) end)
for _, k in { "cinder", "tempest", "pale" } do
	T.case("dragon with the real client, " .. k, { map = "Area_mountain", players = 1, seed = 12, wand = WANDS.cinder, flags = { dragonHunt = { stage = 1, met = {}, type = k } } }, "dragon", function(W)
		play(W, { skill = 1 }, { [W.players[1]] = W.client(W.players[1]) })
	end, function(r, W)
		T.ok(r.success, "wins, and draws the string with the button")
		for n in W.soundNames or {} do T.ok(sounds[n], "sound " .. n) end
		for n in W.fxNames or {} do T.ok(fx[n], "fx " .. n) end
	end)
end
T.done()
