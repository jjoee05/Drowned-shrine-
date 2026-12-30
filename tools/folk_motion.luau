--!nocheck
-- lune run tools/folk_motion [who,who] : movement in numbers, against the old PM's list of 30 Dec. The root comes the way it does in the game: the server moves it about 15 times a second and the screen smooths it (client/ActorRenderer.smooth). Owner: characters.
local R = require("@lune/roblox")
local process = require("@lune/process")
local Pose = require("./folk_pose")
local V, CF = R.Vector3.new, R.CFrame
local FLAT = V(1, 0, 1)
local Smooth = nil
pcall(function() Smooth = Pose.load("src/client/FolkSmooth.luau") end)
local function follower() -- what the screen makes of the server's jerks
	if Smooth then return Smooth.new() end
	local cf, sv = nil, V(0, 0, 0)
	return { step = function(_, root, dt)
		cf = cf or root
		local w1, off = 11, cf.Position - root.Position
		local k1 = math.exp(-w1 * dt)
		local b1 = sv + off * w1
		local at = root.Position + (off + b1 * dt) * k1
		sv = (sv - b1 * w1 * dt) * k1
		cf = cf.Rotation:Lerp(root.Rotation, 1 - math.exp(-dt * 9)) + at
		return cf, sv
	end }
end
local function sd(l) local m = 0 for _, x in l do m += x end m /= #l local s = 0 for _, x in l do s += (x - m) ^ 2 end return m, math.sqrt(s / #l) end
local who = string.split(process.args[1] or "wat,bess,granny,hob,strake,nib", ",")
local dt = 1 / 60
local sum = {}
local function note(k, x) sum[k] = sum[k] or {} table.insert(sum[k], x) end
for i, w in who do
	-- the walk: off, along, stop, turn to the counter
	local P = Pose.new(w, { seed = i * 5 })
	local s, F = P.s, follower()
	local pace, root, server, nextTick, speed = s.who.pace, CF.new(), CF.new(), 0, 0
	local slide, slideN, sp, headY, foot, was = 0, 0, {}, {}, {}, {}
	local t0 = nil
	P:play("idle")
	for n = 1, 60 * 11 do
		local t = n * dt
		if t > 1 and t < 9 and s.anim ~= "walk" then P:play("walk") t0 = t end
		if t >= nextTick then -- the server's own step
			local step = if n % 3 == 0 then 0.0833 else 0.0667
			nextTick = t + step
			if t > 1 and t < 9 then
				local v = pace * math.min(1, (t - 1) / 0.6 + 0.2) * math.min(1, (9 - t) / 0.6 + 0.12)
				server *= CF.new(0, 0, -v * step)
			elseif t >= 9 and s.anim == "walk" then P:play("idle") end
		end
		local cf, vel = F:step(server, dt)
		s.root = cf
		s.speed += ((vel * FLAT).Magnitude - s.speed) * math.min(1, dt * 25)
		s.lookAt = cf * V(0.5, 5, -8)
		P.t += dt s.animT = P.t - (P.t0 or 0)
		Pose.load("src/client/Anim/customer.luau")(P.rig, s, P.t + 10, dt)
		local W = P:solve()
		if t > 3 and t < 8 then
			table.insert(sp, s.speed)
			table.insert(headY, W.Head.Position.Y)
			for _, k in { "R", "L" } do -- the ball of the foot that is down must not move over the ground
				local f = P.rig.mem.foot[k]
				local b = (cf * W["Foot" .. k] * CF.new(0, 0, -0.25)).Position
				if f.down and was[k] and foot[k] then
					local ph = (P.rig.mem.phase + (if k == "R" then 0 else 0.5)) % 1
					if ph > 0.12 and ph < 0.42 then slide += ((b - was[k]) * FLAT).Magnitude slideN += 1 end
				end
				was[k], foot[k] = b, f.down
			end
		end
	end
	local m, d = sd(sp)
	note("walk: pace shakes, % ", d / m * 100)
	note("walk: planted foot slides, studs a second", slide / math.max(1, slideN) / dt)
	local lo, hi = 9, 0
	for _, y in headY do lo, hi = math.min(lo, y), math.max(hi, y) end
	note("walk: head rises and dips, studs", hi - lo)
	-- gestures
	for _, act in { "take", "wave", "offer", "think", "look" } do
		local P2 = Pose.new(w, { seed = i * 5, attrs = {} })
		P2.s.lookAt = V(0.4, 5, -7)
		for _ = 1, 90 do P2:step(dt) end
		local W0 = {}
		local names = { "EyeR", "Head", "Chest", "UpperArmR", "HandR" }
		for k, c in P2:solve() do W0[k] = c end
		local tr = {}
		if act == "look" then P2.s.lookAt = V(-7, 4.6, -4) else P2:play(act) end
		for n = 1, 75 do
			P2:step(dt)
			local W, f = P2:solve(), {}
			for _, k in names do
				local a = if k == "HandR" then (W[k].Position - W0[k].Position).Magnitude else select(2, (W0[k].Rotation:Inverse() * W[k].Rotation):ToAxisAngle())
				f[k] = math.abs(a)
			end
			f.p = W.HandR.Position
			tr[n] = f
		end
		local at = {}
		for _, k in names do
			local top = 0
			for n = 1, 40 do top = math.max(top, tr[n][k]) end
			for n = 1, 40 do if tr[n][k] > math.max(0.15 * top, 0.012) then at[k] = n * dt break end end
		end
		if act == "look" then note("look: eyes before head, s", (at.Head or 1) - (at.EyeR or 1)) note("look: head before chest, s", (at.Chest or 1) - (at.Head or 1)) else
			note("gesture: eyes start, s after", at.EyeR or 1) note("gesture: chest starts, s after", at.Chest or 1) note("gesture: hand starts, s after", at.HandR or 1)
			local a, best, bi = W0.HandR.Position, 0, 40
			for n = 1, 62 do if tr[n].HandR > best * 1.02 then best, bi = tr[n].HandR, n end end
			local path, chord, top, prev = 0, (tr[bi].p - a).Magnitude, 0, a
			local bow = 0
			for n = 1, bi do
				local v = (tr[n].p - prev).Magnitude
				path += v top = math.max(top, v / dt) prev = tr[n].p
				local u = (tr[bi].p - a).Unit
				bow = math.max(bow, ((tr[n].p - a) - u * (tr[n].p - a):Dot(u)).Magnitude)
			end
			note("gesture: the hand's way bows, % of its length", bow / chord * 100)
			note("gesture: top speed over mean (a person: 1.8)", top / (path / (math.max(1, bi - (at.HandR or 0) / dt + 2) * dt)))
		end
	end
	-- standing: how much of him ever moves
	local P3 = Pose.new(w, { seed = i * 5 })
	P3.s.lookAt = V(0.4, 5, -7)
	for _ = 1, 120 do P3:step(dt) end
	local still, N, p0, f0 = { HandR = 0, Head = 0, Chest = 0 }, 0, nil, nil
	local fingers, stillest, run = 0, 0, 0
	for _ = 1, 60 * 12 do
		P3:step(dt)
		local W = P3:solve()
		if p0 then
			for k in still do still[k] += (W[k].Position - p0[k].Position).Magnitude end
			fingers += math.abs(select(2, ((p0.HandR:Inverse() * p0.FingersR):Inverse() * (W.HandR:Inverse() * W.FingersR)):ToAxisAngle()))
			N += 1
			if (W.HandR.Position - p0.HandR.Position).Magnitude / dt < 0.02 then run += dt stillest = math.max(stillest, run) else run = 0 end
		end
		p0 = table.clone(W)
	end
	note("standing: head drifts, studs a second", still.Head / N / dt)
	note("standing: fingers move, degrees a second", math.deg(fingers / N / dt))
	note("standing: hand frozen for, s", stillest)
end
local keys = {}
for k in sum do table.insert(keys, k) end
table.sort(keys)
for _, k in keys do
	local m, d = sd(sum[k])
	print(string.format("%-56s %7.3f  (+- %.3f)", k, m, d))
end
