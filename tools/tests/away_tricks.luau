--!nocheck
-- lune run tools/tests/away_tricks : the wand in your own hand (Shared/WandTricks). Every trick on every wand: nothing is NaN, nothing jumps (letting go and catching included), the grip is a grip, a chain flows. Owner: hands and interface chat.
local fs, luau, R, process = require("@lune/fs"), require("@lune/luau"), require("@lune/roblox"), require("@lune/process")
local cache = {}
local function load(n)
	if not cache[n] then cache[n] = luau.load(fs.readFile("src/shared/" .. n .. ".luau"), { debugName = n, environment = { CFrame = R.CFrame, Vector3 = R.Vector3, require = function(s) return load((string.gsub(s, "^%./", ""))) end } })() end
	return cache[n]
end
local T, HP = load("WandTricks"), load("HandPose")
local fails = 0
local function check(ok, m) if not ok then fails += 1 print("FAIL " .. m) end end
local function ang(a, b) return math.deg(math.acos(math.clamp((a.XVector:Dot(b.XVector) + a.YVector:Dot(b.YVector) + a.ZVector:Dot(b.ZVector) - 1) / 2, -1, 1))) end
for _, l in string.split("a b c d e f g h i j", " ") do
	local w = T.new("wand_" .. l .. "_fine")
	if not w then check(false, l .. " unknown") continue end
	local calls = 0
	while not w:prepare() do calls += 1 end
	check(calls == 4, l .. ": prepare took " .. calls)
	-- the grip: every finger tip rests on the wood
	local miss = 0
	for i, f in HP.fingers do
		local _, _, m3 = HP.chain(f, w.grip[i])
		local q = w.hold:PointToObjectSpace(m3 * f.pad)
		local d = math.sqrt(q.X ^ 2 + q.Y ^ 2) - HP.reach(w.sk, q.Z, math.atan2(q.Y, q.X), f.pr)
		miss = math.max(miss, math.abs(d))
	end
	check(miss < 0.04, string.format("%s: a finger is %.3f off the wood", l, miss))
	local where = ""
	local dt, prev, worst, spin, turnMost, perfect, names = 1 / 60, nil, 0, 0, 0, 0, {}
	local function run(n, each)
		for _ = 1, n do
			if each then each() end
			for _, e in w:step(dt) do names[e.name] = true if e.name == "perfect" then perfect += 1 end end
			local o = w:pose({ x = 0, y = 0, z = 0, rx = 0, ry = 0, rz = 0 })
			for k, c in o.pose do check(c.X == c.X and c.LookVector.X == c.LookVector.X, l .. " NaN in " .. k) end
			local m = (o.wand * R.CFrame.new(0, 0, -0.85)).Position
			check(m.X == m.X, l .. " NaN wand")
			if prev then
				local hand = (o.hand.Position - prev.hand.Position).Magnitude
				worst = math.max(worst, (m - prev.m).Magnitude)
				local tt = ang(o.hand, prev.hand) if tt > turnMost then turnMost = tt where = (if w.act then w.act.name .. string.format(" %.2f", w.act.t) else "look") end
				spin = math.max(spin, ang(o.wand, prev.wand))
				check(hand < 0.16, string.format("%s: the hand jumps %.2f in %s", l, hand, tostring(o.act)))
			end
			prev = { m = m, hand = o.hand, wand = o.wand }
		end
	end
	run(30)
	for _, n in { "toss", "spin", "high" } do
		check(w:toss(n) == n, l .. " would not " .. n)
		check(w:toss() == nil, l .. ": a second press at once must not count")
		run(150)
		check(not w:busy(), l .. ": " .. n .. " never ended")
	end
	w:toss("toss")
	local n = 0
	run(700, function() local a = w.act if a and not w.next and n < 5 and a.t >= a.q.free[2] - 0.03 and w:toss() then n += 1 end end)
	check(n == 5 and perfect == 5 and not w:busy(), l .. ": the chain broke at " .. n .. ", perfect " .. perfect)
	check(w:inspect(true), l .. " would not be looked at")
	run(120, function() w:turn(0.03, 0.01) end)
	check(w:toss() == nil, l .. ": no tricks while it is held to the eye")
	w:inspect(false)
	run(90)
	check(w.look == 0, l .. ": never came down")
	check(worst < 0.3, string.format("%s: the wand jumps %.2f", l, worst))
	check(turnMost < 14, string.format("%s: the hand turns %.0f degrees in a frame", l, turnMost))
	print(string.format("%s  grip %.3f  wand moves %.2f, turns %.0f; hand turns %.0f degrees a frame at most (%s)", l, miss, worst, spin, turnMost, where))
end
print(if fails == 0 then "away_tricks: all good" else "away_tricks: " .. fails .. " failures")
if fails > 0 then process.exit(1) end
