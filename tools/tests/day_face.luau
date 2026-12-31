--!nocheck
-- lune run tools/tests/day_face : THE LIGHT ON THE CUSTOMER'S FACE (Shared/DayFace) at every cart on the road, with the lamps of the built map. Nobody burns, nobody is lost, and no lamp burns lower than it did
local fs, serde, R = require("@lune/fs"), require("@lune/serde"), require("@lune/roblox")
local Mock, Bots = require("./mock"), require("./core_bots")
local S = Mock.new({ seed = 1, modules = Bots.missions(nil, 0.85), quiet = true })
local Face, Plan = S.require("src/shared/DayFace.luau"), S.require("src/shared/LightPlan.luau")
local bad, n = 0, 0
local function check(ok, what) n += 1 if not ok then bad += 1 print("FAIL " .. what) end end
for _, name in { "Area_road", "Area_road2", "Area_road3" } do
	local map, face, lamps = serde.decode("json", fs.readFile(`build/maps/{name}.json`)), nil, {}
	for _, m in map.markers do if m.name == "Customer" then face = R.Vector3.new(m.cf[1], m.cf[2] + Face.UP, m.cf[3]) end end
	for _, l in map.lights do
		local p = R.Vector3.new(table.unpack(l.p))
		if l.kind == "PointLight" and (p - face).Magnitude < 24 then
			local b, r = Plan.lamp(name, l.n, l.b, l.r, l.k, l.p[3])
			table.insert(lamps, { p = p, b = b, r = r })
		end
	end
	local new, was, now = Face.even(lamps, face, Face.MOST)
	print(string.format("%-11s %d lamps, on the face %.1f before, %.1f now", name, #lamps, was, now))
	check(now <= Face.MOST + 0.05, name .. ": the face burns")
	check(now >= math.min(was, Face.MOST) - 0.3, name .. ": the face is lost in the dark")
	for i, q in new do check(q.b >= lamps[i].b - 1e-6 and q.r > 4, `{name}: lamp {i} was put out ({q.b}, {q.r})`) end
end
print(if bad == 0 then `day_face: all good ({n} checks)` else `day_face: {bad} of {n} wrong`)
if bad > 0 then require("@lune/process").exit(1) end
