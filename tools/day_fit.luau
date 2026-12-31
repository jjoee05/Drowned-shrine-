--!nocheck
-- lune run tools/day_fit <seeds> <days> : CAN THEY BE SERVED AT ALL? For every customer, as he comes to the counter: how well does the best wand suit him that lies there (0..1; under 0.3 it goes wrong, 0.55 he is content, 0.8 he is happy)
local Mock, Bots = require("./tests/mock"), require("./tests/core_bots")
local a = require("@lune/process").args
local all, by = {}, {}
for seed = 1, tonumber(a[1]) or 3 do
	local S = Mock.new({ seed = seed, modules = Bots.missions(nil, 0.85), quiet = true })
	S.boot()
	local team = Bots.team()
	Bots.add(S, team, "Ada", { skill = 0.75 })
	local M = function(k) return S.require("src/" .. k .. ".luau") end
	local D, C, W, K = M("server/State").data, M("server/Customers"), M("shared/WandMath"), M("shared/DayKinds")
	local seen, t = {}, 0
	while D.day <= (tonumber(a[2]) or 8) and t < 9000 do
		S.run(0.25) t += 0.25
		local q = C.current()
		if q and not seen[q] and (q.stage == "hello" or q.stage == "talking") then
			seen[q] = true
			if q.case.special or q.case.collect or q.case.pair or q.case.quick or D.day < 2 then continue end
			local best, n = 0, 0
			for _, w in D.wands do if not w.keep then n += 1 local m = W.match(w, q.case.want) m = K.match(q.case, w, nil, nil, m) or m best = math.max(best, m) end end
			if n == 0 then continue end
			table.insert(all, best)
			local ch = math.min(6, D.stage)
			by[ch] = by[ch] or {}
			table.insert(by[ch], best)
		end
	end
end
local function say(name, l)
	local no, meh, ok, good = 0, 0, 0, 0
	for _, m in l do if m < 0.3 then no += 1 elseif m < 0.55 then meh += 1 elseif m < 0.8 then ok += 1 else good += 1 end end
	local n = math.max(1, #l)
	print(string.format("%-8s %3d customers: nothing fits %3.0f%%, hardly %3.0f%%, content %3.0f%%, happy %3.0f%%", name, #l, no / n * 100, meh / n * 100, ok / n * 100, good / n * 100))
end
for ch = 1, 6 do if by[ch] then say("shop " .. ch, by[ch]) end end
say("all", all)
