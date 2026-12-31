--!nocheck
-- lune run tools/tests/night_dragon_hard   how hard the dragon is for one person, and on the second and third try (the game gets a little kinder each time). Owner: nights.
local Mock, WANDS, Bot = require("./missions_mock"), require("./night_wands"), require("./night_dragon_bot")
for _, q in { { "new to it", 0.2, 0.3 }, { "getting it", 0.45, 0.5 }, { "good", 0.75, 0.7 } } do
	local line = {}
	for try = 0, 2 do
		local won, fell, gold, t = 0, 0, 0, 0
		for seed = 1, 12 do
			local W = Mock.world({ map = "Area_mountain", players = 1, seed = seed * 7, wand = WANDS.oak, flags = {} })
			W.flags = {}
			local ctx = W.ctx
			W.ctx = function(...) local c = ctx(...) c.mercy = try return c end
			Bot.play(W, { skill = q[2], aim = q[3] })
			local r = W.mission("dragon")
			if r.success then won += 1 end
			fell += W.mod.live.fell or 0
			if r.grade == "gold" then gold += 1 end
			t += W.took
		end
		table.insert(line, string.format("try %d: %2d of 12 won, %.1f times down, %d gold, %3d s", try + 1, won, fell / 12, gold, t / 12))
	end
	print(string.format("%-11s %s", q[1], table.concat(line, "   ")))
end
