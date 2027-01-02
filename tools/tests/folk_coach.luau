--!nocheck
-- lune run tools/tests/folk_coach   the coach that brings people runs round what stands in the street, not through it. Needs build/maps/Street.json and Area_road*.json. Owner: characters.
local fs, serde, R = require("@lune/fs"), require("@lune/serde"), require("@lune/roblox")
local Pose = require("../folk_pose")
local Plan = Pose.load("src/shared/DayCoach.luau")
local V3 = R.Vector3.new
local text = fs.readFile("src/server/DayCoach.luau")
local bad, n = 0, 0
local function run(name, pts, at)
	local map = serde.decode("json", fs.readFile(`build/maps/{name}.json`))
	local w = Plan.way(pts, at)
	local seen = {}
	for s = w.stop - Plan.FAR, math.min(w.way.long, w.stop + 105), 0.7 do
		local p = w.way:at(s)
		n += 1
		for _, q in map.parts do
			local c, z = q.c, q.z
			local function half(k) return (math.abs(c[3 + k]) * z[1] + math.abs(c[4 + k]) * z[2] + math.abs(c[5 + k]) * z[3]) / 2 end
			local hx, hy, hz = half(1), half(4), half(7)
			if c[2] + hy > 1.2 and c[2] - hy < 6.5 and math.max(hx, hz) < 9 then
				local d = math.sqrt(math.max(0, math.abs(c[1] - p.X) - hx) ^ 2 + math.max(0, math.abs(c[3] - p.Z) - hz) ^ 2)
				local e = (q.e or q.m) .. math.floor(c[1])
				if d < 1.55 and not string.find(e, "floor") and not string.find(e, "cover") and not string.find(e, "fern") and not string.find(e, "tuft") and not string.find(e, "weed") and not seen[e] then
					seen[e] = true
					bad += 1
					print(string.format("FAIL %s: %s at %.1f, %.1f: %.2f from the middle of the coach at %.1f, %.1f", name, e, c[1], c[3], d, p.X, p.Z))
				end
			end
		end
	end
end
local pts = {}
for x, z in string.gmatch(string.match(text, "s == 2 then return (%b{})"), "Vector3%.new%((%-?[%d%.]+), 0, (%-?[%d%.]+)%)") do table.insert(pts, V3(tonumber(x), 0, tonumber(z))) end
run("Street", pts, V3(-5.5, 0, -11.4))
print(if bad == 0 then `FOLK COACH OK ({n} places)` else `folk_coach: {bad} FAILED`)
if bad > 0 then require("@lune/process").exit(1) end
