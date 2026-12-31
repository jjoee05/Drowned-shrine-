--!nocheck
-- lune run tools/day_linestat <players> : one ordinary day in town, with the others standing about and with the others serving the queue (server/DayLine): how long it lasts, how many are served, how much of it each has something to do
local R = require("@lune/roblox")
local Mock, Bots = require("./tests/mock"), require("./tests/core_bots")
local N = tonumber(require("@lune/process").args[1]) or 4
for _, help in { false, true } do
	local S = Mock.new({ seed = 7, modules = Bots.missions(nil, 0.85), quiet = true })
	S.boot()
	local team = Bots.team()
	for i = 1, N do Bots.add(S, team, ({ "Ada", "Barnaby", "Cressida", "Dudley" })[i], { skill = 0.8 }) end
	local M = function(k) return S.require("src/" .. k .. ".luau") end
	local D, Customers, Players, WandMath, Economy = M("server/State").data, M("server/Customers"), M("server/Players"), M("shared/WandMath"), M("server/Economy")
	local days = 0
	local t = 0
	local long, sold, coins, chosen, does = 0, 0, 0, 0, 0
	while days < 4 and t < 20000 do
		S.run(0.5) t += 0.5
		if D.phase == "Day" and D.day >= 4 and D.dayKind ~= "rush" then
			local c0, d0, s0, busy = D.coins, D.day, t, {}
			local f0 = D.flags.sold or 0
			local w0, ch0 = 0, chosen
			for _ in D.wands do w0 += 1 end
			for i = 2, N do team.bots[i].afk = true end
			while D.phase == "Day" do
				S.run(0.5) t += 0.5
				if help then
					for i = 2, N do
						local b = team.bots[i]
						if (busy[i] or 0) > t then does += 0.5 continue end
						for k, e in Customers.queue() do
							local at = e.actor:FindFirstChild("LineWand")
							if not at or e.by and e.by ~= i then continue end
							e.by = i
							busy[i] = t + 7 -- walks there, asks, goes through three wands
							Players.root(b.player).CFrame = e.actor.CFrame * R.CFrame.new(0, 0, -3)
							local best, m = nil, 0.55
							for id, w in D.wands do local x = if w.keep then 0 else WandMath.match(w, e.case.want) if x > m and (Players.equip(b.player, id)) then best, m = w, x end end
							if best then chosen += 1 at:FindFirstChild("LineWand").Triggered:Fire(b.player) S.run(0.3) t += 0.3 if e.asked and not e.picked and e.actor:FindFirstChild("LineWand") then e.actor.LineWand.LineWand.Triggered:Fire(b.player) end end
							break
						end
					end
				end
			end
			for i = 2, N do team.bots[i].afk = false end
			local w1 = 0
			for _ in D.wands do w1 += 1 end
			print(string.format("   day %d (%s): %d wands, %d people; sold %d, %d chosen, %d left over, %.0f s", d0, tostring(D.dayKind), w0, Economy.day.customers, (D.flags.sold or 0) - f0, chosen - ch0, w1, t - s0))
			days += 1 long += t - s0 coins += D.coins - c0 sold += (D.flags.sold or 0) - f0
		end
	end
	print(string.format("%d players, %-26s day %.0f s, %.1f sold, %.0f coins, %.1f chosen in the queue; the others had work %.0f%% of it", N, if help then "the others serve the queue:" else "the others stand about:", long / days, sold / days, coins / days, chosen / days, if N > 1 then 100 * does / math.max(1, long) / (N - 1) else 0))
end
