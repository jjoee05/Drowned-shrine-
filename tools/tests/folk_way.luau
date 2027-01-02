--!nocheck
-- lune run tools/tests/folk_way : people get past one another (server/FolkWay): head on, crossing, a standing queue, a narrow room, a knot. Nobody inside anybody, everybody arrives. Owner: characters.
local fs, luau, R = require("@lune/fs"), require("@lune/luau"), require("@lune/roblox")
local W = luau.load(fs.readFile("src/server/FolkWay.luau"), { debugName = "FolkWay", environment = setmetatable({ Vector3 = R.Vector3, CFrame = R.CFrame }, { __index = getfenv() }) })()
local V = R.Vector3.new
local bad, n = 0, 0
local function check(ok, what) n += 1 if not ok then bad += 1 print("FAIL " .. what) end end
local function run(name, folk, room, limit)
	local near, t, dt = 9, 0, 0.06
	for _, p in folk do p.pos, p.vel, p.o = p.a, V(0, 0, 0), { a = p.a, b = p.b, room = room, stuck = 0 } p.best, p.since = 1e9, 0 end
	while t < limit do
		t += dt
		local left = 0
		for _, p in folk do
			local d = p.b - p.pos
			if d.Magnitude < 0.3 then p.vel = V(0, 0, 0) continue end
			left += 1
			if d.Magnitude < p.best - 0.4 then p.best, p.since = d.Magnitude, t end
			p.o.stuck = t - p.since
			local others = {}
			for _, q in folk do if q ~= p then table.insert(others, { pos = q.pos, vel = q.vel, soft = q.soft }) end end
			local new = W.step(p.pos, d.Unit, math.min(p.v or 4.4, d.Magnitude / dt), dt, others, p.o)
			check((new - p.pos).Magnitude <= (p.v or 4.4) * 1.16 * dt, name .. ": a jump")
			p.vel, p.pos = (new - p.pos) / dt, new
		end
		for i, p in folk do for j = 1, i - 1 do near = math.min(near, (p.pos - folk[j].pos).Magnitude) end end
		if left == 0 then break end
	end
	check(t < limit, name .. ": somebody never arrives") check(near > 1.6, `{name}: {string.format("%.2f", near)} apart`)
end
run("head on", { { a = V(0, 0, 0), b = V(30, 0, 0) }, { a = V(30, 0, 0), b = V(0, 0, 0) } }, 3.2, 14)
run("crossing", { { a = V(0, 0, 0), b = V(20, 0, 0) }, { a = V(10, 0, -10), b = V(10, 0, 10) } }, 3.2, 14)
run("along a queue", { { a = V(-15, 0, 0), b = V(20, 0, 0) }, { a = V(0, 0, 0.3), b = V(0, 0, 0.3) }, { a = V(3.8, 0, -0.4), b = V(3.8, 0, -0.4) }, { a = V(7.6, 0, 0.2), b = V(7.6, 0, 0.2) } }, 3.2, 18)
run("overtaking", { { a = V(0, 0, 0), b = V(40, 0, 0), v = 6 }, { a = V(5, 0, 0), b = V(38, 0, 3), v = 3 } }, 3.2, 20)
run("indoors", { { a = V(0, 0, 0), b = V(16, 0, 0) }, { a = V(16, 0, 1), b = V(0, 0, 1) } }, 1.5, 14)
-- the shop itself: he leaves the counter for the door while three wait, and the way in is free for the last of them
run("out past the line", { { a = V(1, 0, 10.2), b = V(-8, 0, 5.6) }, { a = V(-2.6, 0, 9.2), b = V(-2.6, 0, 9.2) }, { a = V(-5.9, 0, 7.9), b = V(-5.9, 0, 7.9) }, { a = V(-9.3, 0, 9.3), b = V(-9.3, 0, 9.3) } }, 1.5, 9)
run("in to the end of the line", { { a = V(-8, 0, 1.6), b = V(-9.3, 0, 9.3) }, { a = V(-2.6, 0, 9.2), b = V(-2.6, 0, 9.2) }, { a = V(-5.9, 0, 7.9), b = V(-5.9, 0, 7.9) } }, 1.5, 9)
run("one out, one in", { { a = V(1, 0, 10.2), b = V(-8, 0, 2) }, { a = V(-8, 0, -2), b = V(-9.3, 0, 9.3) }, { a = V(-5.9, 0, 7.9), b = V(-5.9, 0, 7.9) } }, 1.5, 12)
local a, b = W.place(R.CFrame.new(5, 0, 5), 12, 1), W.place(R.CFrame.new(5, 0, 5), 12, 1)
check((a.Position - b.Position).Magnitude < 1e-4 and (a.Position - V(5, 0, 5)).Magnitude < 0.8, "his own place")
print(if bad == 0 then `FOLK WAY OK ({n} checks)` else `{bad} of {n} FAILED`)
if bad > 0 then require("@lune/process").exit(1) end
