--!nocheck
-- lune run tools/tests/speed : the watcher of Shared/SpeedPlan: a machine at 45 gets lighter until it runs at 60, a smooth one keeps everything, one that is held at 30 by itself does not lose its looks, and nothing swings to and fro. And who throws a shadow. Owner: characters.
local fs, luau = require("@lune/fs"), require("@lune/luau")
local P = luau.load(fs.readFile("src/shared/SpeedPlan.luau"), {})()
local bad = 0
local function check(ok, m) if not ok then bad += 1 print("FAIL", m) end end
local function run(cost, seconds, start) -- cost(level) → seconds a frame
	local s, t, changes, hist = P.new(start), 0, 0, {}
	while t < seconds do
		local dt = cost(s.level)
		if P.feed(s, dt) then changes += 1 table.insert(hist, string.format("%d@%ds", s.level, t)) end
		t += dt
	end
	return s, changes, table.concat(hist, " "), 1 / cost(s.level)
end
local ms = { [0] = 22.2, 20.5, 18.6, 17.2, 16.6, 16.6 }
local s, n, h, fps = run(function(l) return math.max(ms[l], 16.67) / 1000 end, 300)
print(string.format("Jamie's 45: ends at level %d, %.0f frames, steps %s", s.level, fps, h))
check(fps > 58, "45 stays 45")
check(n <= 9, "it swings to and fro: " .. h)
s, n = run(function() return 1 / 60 end, 300)
check(s.level == 0 and n == 0, "a smooth machine loses something")
s, n, h = run(function() return 1 / 30 end, 300)
print("held at 30: level " .. s.level .. ", " .. h)
check(s.level == 1 and n <= 7, "a machine held at 30 loses its looks for nothing")
s = run(function() return 1 / 60 end, 300, 2)
check(s.level == 0, "a phone that runs smoothly is never given more: " .. s.level)
s = P.new(0)
P.rest(s, 6)
for _ = 1, 100 do P.feed(s, 0.05) end
check(s.level == 0, "a map being put up counts as slow")
for i = 1, P.LAST do for k, v in P.levels[i] do check(v <= P.levels[i - 1][k], "level " .. i .. " asks for more " .. k) end end
check(not P.casts(6, 0.1, 0.1, 0.05, 3), "paving throws a shadow")
check(P.casts(3, 0.4, 1.2, 1.2, 5), "a chest at the pitch throws none")
check(not P.casts(2, 0.4, 2, 3, 60), "a crate at the end of the lane throws one")
check(P.ground("cover_real_a__litter") and P.ground("town_flags_n_a__stone") and not P.ground("town_beam_9__wood"), "what is ground")
check(P.casts(4, 1, 3, 9, -1) and not P.casts(2, 1, 2, 9, -1), "the night areas")
check(P.casts(20, 1, 12, 12, 200), "a house throws none")
print(bad == 0 and "SPEED OK" or bad .. " FAULTS")
if bad > 0 then require("@lune/process").exit(1) end
