--!nonstrict
-- How people walk. Owner: people. Pure maths, used by _human.
-- The numbers are those of measured human walking (foot angle, hip rise and sway, pelvis and shoulders turning against each other, arm swing, how the step grows with speed), not a drawing of it:
--   a foot that is down is nailed to the street; it lands on the heel, lies flat, rolls over the ball and leaves by the toe. The body is a weight carried over it. Everybody has his own way (G.of).
local G = {}
local V3 = Vector3.new
local sin, cos, max, min, pi, floor = math.sin, math.cos, math.max, math.min, math.pi, math.floor
local clamp, rad = math.clamp, math.rad
-- foot against the ground in degrees, toe up = +, every 5 % of the stride from heel strike (toe-off at 62 %)
local FOOT = { 21, 7, 0, 0, 0, 0, -1, -4, -9, -17, -29, -44, -57, -62, -55, -40, -22, -4, 10, 19 }
local OFF = 0.62
local function curve(tab, p) -- round and round, smooth
	local n = #tab
	local x = (p % 1) * n
	local i = floor(x)
	local f = x - i
	local a, b, c, d = tab[(i - 1) % n + 1], tab[i % n + 1], tab[(i + 1) % n + 1], tab[(i + 2) % n + 1]
	return b + 0.5 * f * (c - a + f * (2 * a - 5 * b + 4 * c - d + f * (3 * (b - c) + d - a)))
end
G.curve = curve
local function ss(a, b, x)
	x = clamp((x - a) / (b - a), 0, 1)
	return x * x * (3 - 2 * x)
end
local function hash(n)
	local x = sin(n * 127.1 + 311.7) * 43758.5453
	return x - floor(x)
end
-- a person's own walk. age 0..1 (22 to 72), weight 0..1 (0.5 usual), male
function G.of(who, seed)
	local a, w = who and who.age or 0.4, who and who.weight or 0.5
	local old, heavy, light = ss(0.62, 1, a), ss(0.55, 0.95, w), ss(0.4, 0.15, w)
	return {
		stride = (1 + 0.05 * (hash(seed + 1) - 0.5)) * (1 - 0.2 * old - 0.05 * heavy),
		stance = OFF + 0.035 * old + 0.015 * heavy,
		width = 0.15 + 0.035 * old + 0.09 * heavy - (if who and not who.male then 0.035 else 0),
		sway = 1 + 0.55 * heavy + 0.2 * old,
		hip = (if who and not who.male then 1.35 else 1) * (1 - 0.25 * old),
		bounce = (1 + 0.25 * (hash(seed + 2) - 0.5) + 0.2 * light) * (1 - 0.45 * old),
		swingR = (0.82 + 0.4 * hash(seed + 3)) * (1 - 0.4 * old),
		swingL = (0.82 + 0.4 * hash(seed + 4)) * (1 - 0.4 * old),
		elbow = 0.26 + 0.12 * hash(seed + 5) + 0.14 * old,
		abd = 0.09 + 0.10 * heavy,
		lean = -0.02 - 0.12 * old - 0.03 * hash(seed + 6),
		toe = rad(4 + 7 * hash(seed + 7) + 5 * heavy),
		roll = 1 - 0.35 * old,
		lift = 0.09 - 0.035 * old,
	}
end
function G.speed(who) -- studs a second somebody of that age walks at when nobody hurries him
	local a, w = who and who.age or 0.4, who and who.weight or 0.5
	return 4.5 * (1 - 0.32 * ss(0.62, 1, a)) * (1 - 0.1 * ss(0.55, 0.95, w))
end
local function yawOf(cf) return math.atan2(-cf.LookVector.X, -cf.LookVector.Z) end
local function wrap(a) return (a + pi) % (2 * pi) - pi end
-- one frame. m = the rig's memory (hip, l1, l2, ankle, th, foot). Returns the body's part in it, or nil while he stands
function G.step(m, root, scale, speed, vel, dt, P)
	speed /= scale
	local H = m.l1 + m.l2 + m.ankle
	local S = m.walk
	if not S then
		S = { on = false, w = 0, n = 0 }
		m.walk = S
	end
	local free, easy = 1.5 * H * P.stride, 1.43 * H
	local L = free * clamp(speed / easy, 0.05, 2) ^ 0.55 * (1 + 0.035 * (hash(S.n + 0.5) - 0.5))
	S.L = S.L and S.L + (L - S.L) * (1 - math.exp(-dt * 7)) or L
	L = S.L
	local ry = yawOf(root)
	if not S.on and speed > 0.75 then -- off he goes: the foot that is behind leaves first
		S.on = true
		local fw = root:VectorToObjectSpace(vel)
		local d = if fw.Magnitude > 0.3 then fw.Unit else V3(0, 0, -1)
		local r, l = m.foot.R, m.foot.L
		local first = "R"
		if r and l and (root:PointToObjectSpace(l.p) - root:PointToObjectSpace(r.p)):Dot(d) < 0 then first = "L" end
		m.phase = (OFF + 0.005 + (if first == "R" then 0 else 0.5)) % 1
		for _, k in { "R", "L" } do
			local f = m.foot[k]
			f.w, f.wy, f.down, f.st = f.p, ry + (f.y or 0), true, nil
			f.roll = 1
		end
	end
	if not S.on then
		S.w = max(0, S.w - dt / 0.22)
		return nil
	end
	-- the stride goes on until the foot in the air is down, even if he has stopped
	local swinging = false
	for _, k in { "R", "L" } do if (m.phase + (if k == "R" then 0 else 0.5)) % 1 > P.stance then swinging = true end end
	if speed < 0.55 and not swinging then
		S.on = false
		for _, k in { "R", "L" } do
			local f = m.foot[k]
			f.p, f.lift, f.st = f.w, 0, nil
		end
		return nil
	end
	local rate = speed / L
	if swinging then rate = max(rate, 0.62 + 0.75 * ss(1.6, 0.3, speed) * (if S.w > 0.9 then 1 else 0)) end -- he has stopped: that foot comes down now, not in slow motion
	m.phase = (m.phase + rate * dt) % 1
	S.w = min(1, S.w + dt / 0.3)
	local ph, A = m.phase * 2 * pi, clamp(speed / easy, 0.3, 1.3)
	local out = { A = A, feet = {} }
	local lv = root:VectorToObjectSpace(vel) / scale * V3(1, 0, 1)
	local dir = if lv.Magnitude > 0.4 then lv.Unit else V3(0, 0, -1)
	for _, k in { "R", "L" } do
		local e = if k == "R" then 1 else -1
		local f = m.foot[k]
		local p = (m.phase + (if k == "R" then 0 else 0.5)) % 1
		local travel = L * P.stance
		local ahead = dir * (0.47 * travel * (0.25 + 0.75 * ss(0.3, 1.7, speed))) + V3(e * P.width, 0, 0)
		local up = 0 -- (the last step before he stands is a short one: it lands under him, and stays)
		if p < P.stance then
			if not f.down then
				f.down = true
				S.n += 1
				local at = root * (ahead * scale)
				f.w = if f.air and (f.air - at).Magnitude < 1.2 * scale then f.air else at
				f.w = V3(f.w.X, root.Y, f.w.Z)
				f.wy = ry - e * P.toe
			end
		else
			local q = (p - P.stance) / (1 - P.stance)
			if f.down or not f.from then f.down, f.from, f.fy = false, f.w or root * (ahead * scale), f.wy or ry end
			local left = (1 - q) * (1 - P.stance) / max(rate, 0.05)
			local land = root * ((ahead + lv * left) * scale)
			local eq = q * (0.8 + q * (1.3 - 1.1 * q)) -- it is flung off and set down softly
			f.w = f.from:Lerp(land, eq)
			f.w = V3(f.w.X, root.Y, f.w.Z)
			f.air = f.w
			f.wy = f.fy + wrap(ry - e * P.toe - f.fy) * ss(0, 0.9, q)
			up = P.lift * sin(pi * min(1, q * 1.05)) * (0.6 + 0.4 * A)
		end
		-- canonical place in the stride: this one's toe-off may come later than 62 %
		local c = if p < P.stance then p / P.stance * OFF else OFF + (p - P.stance) / (1 - P.stance) * (1 - OFF)
		local th = curve(FOOT, c)
		if p < P.stance then f.roll = ss(0.4, 1.7, speed) end -- who is coming to a stand does not push himself off once more
		th = rad(th) * (if th < 0 then (f.roll or 1) * P.roll * (0.55 + 0.45 * min(1, A)) else min(1, A)) * S.w
		local lp = root:PointToObjectSpace(f.w) / scale
		local yaw = wrap(f.wy - ry)
		-- the ankle, carried round by the heel or by the ball of the foot
		local fw = V3(-sin(yaw), 0, -cos(yaw))
		local piv = if th > 0 then -m.heel else m.ball
		local a, b = -piv, m.ankle
		local ank = V3(lp.X, up, lp.Z) + fw * (piv + a * cos(th) - b * sin(th)) + V3(0, a * sin(th) + b * cos(th), 0)
		f.p, f.y, f.lift, f.st = f.w, yaw, 0, nil
		out.feet[k] = { ankle = ank, pitch = th, yaw = yaw, toe = max(0, -th) * (if p < P.stance then 1 else 1 - ss(P.stance, P.stance + 0.16, p)) }
	end
	local w, k = S.w, m.hip / 3
	out.w = w
	out.hx = w * k * 0.068 * P.sway * sin(ph - 0.3) * 1.25
	out.hy = w * k * (0.3 + 0.7 * ss(0.3, 1.9, speed)) * (-0.035 - 0.045 * A - 0.085 * A * P.bounce * cos(2 * ph - 0.35))  -- he is carried over the standing leg: high as the other passes, low between two steps (until 31 Dec all of them crept with bent knees)
	out.hz = w * k * 0.022 * A * sin(2 * ph)
	out.hrz = w * 0.080 * A * P.hip * sin(ph + 0.63)
	out.hry = w * 0.125 * A * P.hip * cos(ph)
	out.hrx = w * (-0.025 + P.lean * 0.3)
	out.cry = -out.hry - w * 0.17 * A * min(1.2, (P.swingR + P.swingL) / 2) * cos(ph - 0.22) -- the shoulders turn against the hips, a little late
	out.crz = -out.hrz * 0.85 + w * 0.02 * P.sway * sin(ph - 0.3)
	out.crx = w * (P.lean * 0.7 - 0.026 * A - 0.014 * A * cos(2 * ph - 0.5))
	-- the head stays level and looks where he is going
	out.nry = -(out.hry + out.cry)
	out.nrz = -(out.hrz + out.crz) * 0.8
	out.nrx = -(out.hrx + out.crx) * 0.9
	for _, s in { "R", "L" } do
		local h = ph + (if s == "R" then 0 else pi)
		local g = (if s == "R" then P.swingR else P.swingL) * min(1.15, A ^ 0.8)
		local fwd = -cos(h - 0.12) -- back as his own heel lands, forward with the other
		out["pitch" .. s] = -0.13 + 0.46 * g * fwd + 0.05 * g * sin(2 * h) -- from well behind the hip to well before it
		out["bend" .. s] = P.elbow * 0.6 + 0.20 * g * (1 - cos(h - 0.55)) -- nearly straight behind, bent in front, and the forearm comes after the arm
		out["in" .. s] = 0.09 * g * max(0, fwd)
		out["abd" .. s] = P.abd
		out["wrist" .. s] = 0.20 * g * sin(h - 0.7)
	end
	return out
end
return G
