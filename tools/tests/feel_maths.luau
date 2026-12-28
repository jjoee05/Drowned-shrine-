--!nocheck
-- lune run tools/tests/feel_maths  → springs, curves, gait. Owner: controls.
local process = require("@lune/process")
local M = require("../../src/client/Feel/Maths")
local G = require("../../src/client/Feel/Gait")
local S = require("../../src/client/Feel/Surface")
local n, bad = 0, 0
local function ok(c, what)
	n += 1
	if not c then
		bad += 1
		print("FAIL " .. what)
	end
end
local function near(a, b, e, what) ok(math.abs(a - b) <= e, `{what}: {a} vs {b}`) end
-- springs: settle, stay stable with awful frame times, and agree between frame rates
for _, d in { 0.4, 0.7, 1, 1.0004, 1.6 } do
	local s = M.spring(0, 3, d)
	s.goal = 1
	for _ = 1, 600 do M.stepSpring(s, 1 / 60) end
	near(s.p, 1, 1e-3, "settles d=" .. d)
	local a, b = M.spring(0, 3, d), M.spring(0, 3, d)
	a.goal, b.goal = 1, 1
	M.kick(a, 5)
	M.kick(b, 5)
	for _ = 1, 12 do M.stepSpring(a, 1 / 120) end
	for _ = 1, 3 do M.stepSpring(b, 1 / 30) end
	near(a.p, b.p, 1e-6, "frame-rate free d=" .. d)
	local c = M.spring(0, 8, d)
	c.goal = 10
	for _ = 1, 50 do ok(math.abs(M.stepSpring(c, 0.4)) < 40, "stable") end
end
do -- the constants Camera relies on: a kick of deg*57 at 4.2 Hz / 0.62 peaks near deg; fov 42 at 3.2 / 0.6
	local function peak(f, d, v)
		local s, m = M.spring(0, f, d), 0
		M.kick(s, v)
		for _ = 1, 600 do m = math.max(m, math.abs(M.stepSpring(s, 1 / 240))) end
		return m
	end
	near(peak(4.2, 0.62, 57), 1, 0.12, "kick peak")
	near(peak(3.2, 0.6, 42), 1, 0.12, "fov peak")
	local dip = peak(2.7, 0.62, 35 * 0.32)
	ok(dip > 0.18 and dip < 0.42, "jump landing dips a hand's width: " .. dip)
	ok(peak(2.7, 0.62, 24) < 0.8, "worst landing stays above the knees")
end
-- sticks
do
	local x, y = M.stick(0.1, 0.05, 0.14, 0.96, 1.9)
	ok(x == 0 and y == 0, "dead zone")
	x, y = M.stick(1, 0, 0.14, 0.96, 1.9)
	near(x, 1, 1e-9, "full right")
	x, y = M.stick(0.707, 0.707, 0.14, 0.96, 1.9)
	near(x, y, 1e-9, "diagonal stays diagonal")
	near(math.sqrt(x * x + y * y), 1, 0.01, "diagonal is not faster")
	local last = 0
	for i = 0, 100 do
		local v = M.stick(i / 100, 0, 0.14, 0.96, 1.9)
		ok(v >= last and v - last < 0.05, "smooth curve")
		last = v
	end
	ok(M.stick(0.4, 0, 0.14, 0.96, 1.9) < 0.2, "fine aim near the centre")
end
ok(M.turnBoost(0, 1, 0.45) == 1 and M.turnBoost(1, 0.2, 0.2) == 0, "boost")
near(M.angleTo(0.1, 2 * math.pi - 0.1), -0.2, 1e-9, "short way round")
ok(M.clock(61.2) == "1:02" and M.clock(-4) == "0:00", "clock")
ok(M.thousands(1234567) == "1,234,567" and M.thousands(999) == "999" and M.thousands(-1000) == "-1,000" and M.thousands(100000) == "100,000", "thousands")
for i = 0, 400 do ok(math.abs(M.noise(i * 0.037, 3)) <= 1, "noise range") end
near(M.outBack(1), 1, 1e-9, "outBack ends"); near(M.outBack(0), 0, 1e-9, "outBack starts")
-- legs
do
	local x, z = G.wish(0, 1, 0, 1)
	near(z, G.WALK, 1e-6, "walk ahead")
	x, z = G.wish(0, 1, 1, 1)
	near(z, G.SPRINT, 1e-6, "sprint ahead")
	x, z = G.wish(1, 0, 1, 1)
	near(x, G.WALK * G.STRAFE, 1e-6, "no sideways sprint")
	x, z = G.wish(0, -1, 1, 1)
	near(z, -G.WALK * G.BACK, 1e-6, "backwards is slow")
	x, z = G.wish(0.3, 0.4, 0, 1)
	ok(math.sqrt(x * x + z * z) < G.WALK * 0.52, "a light touch strolls")
	x, z = G.wish(1, 1, 0, 1)
	ok(math.sqrt(x * x + z * z) <= G.WALK, "diagonal not faster")
	local function run(hz)
		local b, t = G.body(), 0
		while b.vz < G.WALK * 0.9 and t < 2 do
			G.step(b, 0, G.WALK, true, 1 / hz)
			t += 1 / hz
		end
		local up = t
		t = 0
		while math.abs(b.vz) > 0.3 and t < 2 do
			G.step(b, 0, 0, true, 1 / hz)
			t += 1 / hz
		end
		return up, t
	end
	local up, stop = run(60)
	print(string.format("walk: 0→90%% in %.2fs, stops in %.2fs", up, stop))
	ok(up > 0.12 and up < 0.32, "weight when starting " .. up)
	ok(stop > 0.1 and stop < 0.3, "stops where you want " .. stop)
	local up30, stop30 = run(30)
	near(up, up30, 0.05, "same start at 30 fps")
	near(stop, stop30, 0.05, "same stop at 30 fps")
	local b = G.body()
	b.vz = 9
	for _ = 1, 30 do G.step(b, 0, 0, false, 1 / 60) end
	ok(b.vz > 3, "momentum carries in the air " .. b.vz)
end
-- stride: footfalls match distance, bob is small and lowest near the footfall
do
	for _, v in { 3, G.WALK, G.SPRINT } do
		local s, steps, t = G.stride(), 0, 0
		local lowAt, low, most = 0, 1, 0
		local lastY, jump = nil, 0
		for _ = 1, 60 * 20 do
			if G.advance(s, v, true, 1 / 60) then steps += 1 end
			local x, y, p, r = G.bob(s, if v > 11 then 1 else 0)
			most = math.max(most, math.abs(x), math.abs(y))
			if lastY then jump = math.max(jump, math.abs(y - lastY)) end
			lastY = y
			if s.phase > 6 and y < low then low, lowAt = y, s.phase % 1 end
			t += 1 / 60
		end
		near(steps, v * 20 / G.stepLength(v), 1.5, "steps at " .. v)
		print(string.format("%.1f studs/s: %.2f steps/s, bob %.3f studs, lowest at %.2f of the step", v, steps / t, most, lowAt))
		ok(steps / t > 0.9 and steps / t < 3.4, "human cadence")
		ok(most < 0.11, "bob stays small")
		ok(jump < 0.032, "bob is smooth")
		ok(lowAt < 0.2 or lowAt > 0.95, "lowest as the foot lands " .. lowAt)
	end
	local s = G.stride()
	ok(not G.advance(s, 0, true, 1 / 60) and not G.advance(s, 9, false, 1 / 60), "no steps standing or in the air")
end
for _, k in { "Wood", "Grass", "Cobblestone", "Snow", "Fabric", "NoSuchThing" } do ok(S.kinds[S.of(k, nil)] ~= nil, "surface " .. k) end
ok(S.of("Wood", "water") == "water" and S.of("Wood", "lava") == "wood", "override")
print(`feel_maths: {n - bad}/{n} passed`)
process.exit(if bad > 0 then 1 else 0)
