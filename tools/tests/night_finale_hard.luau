--!nocheck
-- lune run tools/tests/night_finale_hard [nights=8]   how hard the last night is for one ordinary person: won of n, try by try (the game gets a little kinder each time). Owner: nights.
local Mock, Bot = require("./missions_mock"), require("./night_finale_bot")
local N = tonumber(require("@lune/process").args[1]) or 8
for _, q in { { "never blocks", { block = 0, step = 0.5, mind = 0.8 } }, { "blocks one in three", { block = 0.33, step = 0.6, mind = 0.85 } }, { "blocks two in three", { block = 0.67, step = 0.8, mind = 0.92 } } } do
	for try = 0, 2 do
		local won, fell, t, dmg, where = 0, 0, 0, 0, {}
		for seed = 1, N do
			local W = Mock.world({ map = "Shop6", noRays = true, players = 1, seed = seed * 7, flags = {}, day = 40, chapter = 6, thinkTime = 1 })
			W.flags = { finaleReached = if try > 0 then 2 else nil, allies = { troll = "kind", unicorn = "kind", wood = "kind" } }
			local ctx = W.ctx
			W.ctx = function(...) local c = ctx(...) c.flags = W.flags c.mercy = try return c end
			Bot.setup({ person = q[2], pseed = seed * 101 + try })(W)
			local last, lastM
			W.task.spawn(function() while true do W.task.wait(0.5) if W.mod and W.mod.live then lastM = W.mod.live last = lastM.data end end end)
			local r = W.mission("finale", 14)
			if r.success then won += 1 else local k = (if last and last.stage then "duel " .. last.stage else "queue") .. " " .. tostring(r.why) where[k] = (where[k] or 0) + 1 end
			fell += lastM and lastM.fell or 0
			t += W.took dmg += W.dmgTaken
		end
		local l = {} for k, v in where do table.insert(l, k .. " x" .. v) end
		print(string.format("%-20s try %d: %d of %d won, %.1f times down, dmg %d, %ds   lost at: %s", q[1], try + 1, won, N, fell / N, dmg / N, t / N, table.concat(l, ", ")))
	end
end
