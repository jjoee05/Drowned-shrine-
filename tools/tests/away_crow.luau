--!nocheck
-- lune run tools/tests/away_crow : the crow's own skeleton (beasts/crow.py) with src/client/Anim/crow.luau. Every state moves, no foot sinks or floats, a foot that is down does not slide. Owner: creatures chat. Needs python3 beasts/crow.py
local fs, process, serde = require("@lune/fs"), require("@lune/process"), require("@lune/serde")
if not fs.isFile("build/crow_skel.json") then print("away_crow: no build/crow_skel.json here, nothing to test") return end
local n, fails = 0, 0
local function check(ok, msg) n += 1 if not ok then fails += 1 print("FAIL " .. msg) end end
-- the pose tool steps by 1/60 s: asking a little before each step keeps the gap at two steps always (it was one or three now and then, which looked like a slide of exactly v / 60)
local FOOT = 0.5 * 0.0326 * 1.12
local times = {}
for i = 0, 90 do times[i + 1] = string.format("%.4f", 4 + i / 30 - 0.006) end
for _, anim in { "idle", "walk", "hop", "peck", "preen", "caw", "fly", "takeoff" } do
	local v = if anim == "walk" then 1.6 elseif anim == "hop" then 3.2 else 0
	local r = process.exec("../bin/lune", { "run", "tools/pose", "crow", anim, table.concat(times, ","), `\{"Speed":{v}}` }, { env = { BEAST = "1", SKEL = "build/crow_skel.json" } })
	check(r.ok, anim .. " runs: " .. string.sub(r.stderr, 1, 200))
	if not r.ok then continue end
	local out = serde.decode("json", string.match(r.stdout, "([^\n]*)\n*$"))
	local lo, slide, moved = 9, 0, 0
	for i, w in out do
		for _, q in { "ToesR", "ToesL" } do
			lo = math.min(lo, w[q][2] - FOOT)
			if i > 1 and v > 0 and w[q][2] < FOOT + 0.0004 and out[i - 1][q][2] < FOOT + 0.0004 then slide = math.max(slide, math.abs(w[q][3] - out[i - 1][q][3] - v / 30)) end -- the body moves on by v / 30, a planted foot must fall back by just that
		end
		for k, c in w do for j = 1, 12 do moved = math.max(moved, math.abs(c[j] - out[1][k][j])) end end
		for k, c in w do for j = 1, 12 do if c[j] ~= c[j] then check(false, anim .. " NaN in " .. k) end end end
	end
	check(lo > -0.02, anim .. " a foot sinks " .. lo)
	check(slide < 0.02, anim .. " a foot slides " .. slide)
	check(moved > 0.02, anim .. " is not a statue")
	print(string.format("  %s: lowest %.3f, worst slide %.3f, movement %.2f", anim, lo, slide, moved))
end
print(`away_crow: {n - fails}/{n} passed`)
if fails > 0 then process.exit(1) end
