--!nonstrict
-- BARK-WIGHT, 5.9 studs to the brow (antler 7.4), stooping. Also the sprout (Look.scale .55) and the baby in the stump (.35). Owner: creatures.
-- Anim names (seconds): idle(loop, creaks, head ticks round) walk(loop) run = scuttle(loop, on all fours) windup(loop; coiled by 0.45, claws up) attack(0.75 → idle; claws land at 0.14; if the actor
--   is off the ground it becomes the pounce) leap(1.15 → idle; crouches 0–0.6, in the air 0.6–1.05, lands on all fours) hurt(0.45 → idle) stunned(loop, on its knees, lights dim) die(1.7, holds: a heap of sticks)
--   burst(1.3 → idle; out of a trunk, arms first) rise(1.5 → idle; out of the ground: roots, a hand, then the rest) sleep(loop, curled up on its side) bow(2.4 → idle; very old manners) down = die
-- Attributes: LookAt, Aim, Mood ("angry" = brighter lights). It drives the slot `glow` itself: do not set it in Look.colors (use attribute GlowColor "#hex" for a villain's one).
-- Mount bones: Head, Jaw, HandR/L, ClawsR/L, Heart, Chest.
local B = require("./_beast")
local V3, A = Vector3.new, CFrame.Angles
local sin, cos, rad, min, max, pi = math.sin, math.cos, math.rad, math.min, math.max, math.pi
local ss, keys, bump, lerp = B.ss, B.keys, B.bump, B.lerp
local function defaults()
	return {
		x = 0, y = -0.18, z = 0, pitch = 0, yaw = 0, roll = 0, sp = -6, sy = 0, sr = 0, cp = -10, cy = 0, cr = 0, hp = 4, hy = 0, hr = 0, jaw = 4, look = 1, moss = 0,
		-- hands in chest space (offset from rest), g = 1 puts them on the floor at gx,gz instead; hp/w/r wrist, c claws (+ = closed, - = spread)
		rx = 0.15, ry = 0.25, rz = -0.55, rp = 10, rw = 0, rr = 0, rc = 0.2, lx = 0.15, ly = 0.25, lz = -0.55, lp = 10, lw = 0, lr = 0, lc = 0.2,
		rg = 0, rgx = 1.1, rgy = 0, rgz = -1.6, lg = 0, lgx = 1.1, lgy = 0, lgz = -1.6,
		frx = 0, fry = 0, frz = 0, frp = 0, flx = 0, fly = 0, flz = 0, flp = 0, glow = 0.8,
	}
end
local ANIM = {}
local function both(q, k, v) q["r" .. k], q["l" .. k] = v, v end
function ANIM.idle(q, c)
	local t = c.t
	local b = sin(t * 1.5)
	q.cp -= b * 1.6
	q.y += b * 0.03
	q.x = sin(t * 0.5) * 0.1
	q.roll = sin(t * 0.5) * 2
	q.ry += b * 0.05
	q.ly += b * 0.05 + 0.1
	-- the head moves in ticks, like a bird or a branch in a cold night
	local i = math.floor(t * 0.9)
	local k = ss(0, 0.13, (t * 0.9) % 1)
	q.hy = lerp(B.hash(i - 1 + c.seed), B.hash(i + c.seed), k) * 50 - 25
	q.hr = lerp(B.hash(i * 3.3 - 3.3 + c.seed), B.hash(i * 3.3 + c.seed), k) * 36 - 18
	q.rc = 0.2 + 0.25 * max(0, sin(t * 2.1)) ^ 6
	q.lc = 0.2 + 0.25 * max(0, sin(t * 1.7 + 2)) ^ 6
	q.glow = 0.7 + 0.2 * b
end
local function feet(q, ph, duty, stride, lift)
	for i, n in { "r", "l" } do
		local f, u, sw = B.step(ph + (i - 1) * 0.5, duty)
		q["f" .. n .. "z"] = -f * stride
		q["f" .. n .. "y"] = u * lift
		q["f" .. n .. "p"] = sw and lerp(-34, 12, ss(0, 0.8, f + 0.5)) or lerp(0, -30, ss(0.25, 0.5, -f))
	end
end
function ANIM.walk(q, c)
	local w = c.ph * 2 * pi
	feet(q, c.ph, 0.6, 1.9, 0.55)
	q.y += -0.12 + 0.09 * cos(w * 2 + 0.4)
	q.x = sin(w) * -0.14
	q.roll = sin(w) * 5
	q.yaw = cos(w) * 9
	q.sp, q.cp = -10, -14
	q.cy, q.cr = -cos(w) * 15, -sin(w) * 5
	q.rz, q.lz = -0.6 + cos(w) * 0.75, -0.6 - cos(w) * 0.75
	both(q, "y", 0.35)
	q.hy = -(q.yaw + q.cy) * 0.6
	q.hr = sin(w) * 8
	q.hp = 8 + cos(w * 2) * 3
	q.jaw = 6
end
function ANIM.run(q, c) -- all fours, bounding a little sideways, head level
	local w = c.ph * 2 * pi
	feet(q, c.ph, 0.45, 2.5, 0.6)
	q.y = -0.95 + 0.16 * sin(w * 2)
	q.z = 0.5
	q.pitch, q.sp, q.cp = -38, -14, -8
	q.yaw = cos(w) * 8
	q.roll = sin(w) * 7
	q.cy = -cos(w) * 12
	q.hp = 62 + sin(w * 2) * 5
	q.jaw = 16 + sin(w * 2) * 6
	q.rg, q.lg = 1, 1
	for i, n in { "l", "r" } do
		local f, u = B.step(c.ph + 0.22 + (i - 1) * 0.5, 0.45)
		q[n .. "gz"] = -2.15 - f * 2.4
		q[n .. "gy"] = u * 0.8
		q[n .. "gx"] = 1.05
		q[n .. "p"] = lerp(50, 95, u)
		q[n .. "c"] = -0.3 + u * 0.7
	end
	q.frx, q.flx = 0.35, 0.35
	q.glow = 1
end
ANIM.scuttle = ANIM.run
function ANIM.windup(q, c)
	local k = ss(0, 0.45, c.at)
	local sh = sin(c.t * 34) * k
	q.y -= 0.55 * k
	q.z = 0.35 * k
	q.sp += 9 * k
	q.cp += 12 * k
	q.cy = -16 * k
	q.rx, q.ry, q.rz = lerp(q.rx, 0.55, k), lerp(q.ry, 3.9, k) + sh * 0.03, lerp(q.rz, -0.1, k)
	q.lx, q.ly, q.lz = lerp(q.lx, 0.75, k), lerp(q.ly, 2.9, k) - sh * 0.03, lerp(q.lz, -0.7, k)
	q.rp, q.lp = lerp(10, 150, k), lerp(10, 125, k)
	q.rc, q.lc = -0.45 * k, -0.45 * k
	q.frz, q.flz, q.frx, q.flx = 0.35 * k, -0.45 * k, 0.25 * k, 0.25 * k
	q.hp = 4 - 14 * k
	q.hr = sh * 3
	q.jaw = 4 + 24 * k
	q.glow = 0.8 + 0.7 * k
	q.moss = 10 * k
end
local function pounce(q, up) -- body stretched out in the air; up 1 → -1
	q.pitch, q.sp, q.cp = -30 + up * 26, 0, 4
	q.y, q.z = 0.1, 0
	both(q, "x", 0.25) both(q, "y", 2.9) both(q, "z", -2.3) both(q, "p", 95) both(q, "c", -0.5)
	q.frz, q.flz, q.fry, q.fly = 1.7, 1.3, 1.2, 0.8
	q.frp, q.flp = -55, -45
	q.hp = 24 - up * 14
	q.jaw = 34
	q.glow = 1.5
	q.moss = 45
end
local function landed(q, k) -- crouched on hands and feet
	q.y -= 1.05 * k
	q.pitch = -30 * k
	q.sp -= 8 * k
	q.hp += 38 * k
	q.rg, q.lg = k, k
	both(q, "gx", 1.25) both(q, "gz", -1.7) both(q, "p", lerp(q.rp, 70, k)) both(q, "c", -0.35 * k)
	q.frx, q.flx, q.frz, q.flz = 0.45 * k, 0.45 * k, 0.2 * k, 0.2 * k
end
function ANIM.attack(q, c)
	if c.air > 0.3 then return pounce(q, c.up) end
	local t = c.at
	local d = bump(0, 0.14, 0.24, 0.72, t) -- both claws come down across each other
	q.y -= 0.35 * d
	q.z = -0.75 * d
	q.sp -= 18 * d
	q.cp -= 16 * d
	q.cy = 26 * d
	local out = bump(0, 0.09, 0.13, 0.3, t) -- a wide arc: from above, far out in front, then down across the body
	q.rx, q.ry, q.rz = lerp(q.rx, -1.5 + out * 0.9, d), lerp(q.ry, 0.9 + out * 1.6, d), lerp(q.rz, -2.2 - out * 0.7, d)
	q.lx, q.ly, q.lz = lerp(q.lx, -0.9 + out * 0.8, d), lerp(q.ly, 0.4 + out * 1.3, d), lerp(q.lz, -2.0 - out * 0.7, d)
	both(q, "p", lerp(10, 70, d)) both(q, "c", 0.6 * d - 0.7 * out)
	q.frz, q.flz = 0.5 * d, -0.9 * d
	q.jaw = 4 + 30 * d
	q.hp = 4 + 22 * d
	q.glow = 0.8 + 0.8 * d
	q.moss = -20 * d
end
function ANIM.leap(q, c)
	local t = c.at
	if t < 0.62 then
		ANIM.idle(q, c)
		landed(q, ss(0, 0.4, t))
		q.z = 0.5 * ss(0, 0.5, t)
		q.glow = 0.8 + ss(0.1, 0.6, t)
		q.x += sin(t * 40) * 0.03
	elseif t < 1.04 then
		pounce(q, 1 - (t - 0.62) / 0.21)
	else
		landed(q, 1 - ss(1.04, 1.2, t))
	end
end
function ANIM.hurt(q, c)
	local k = bump(0, 0.05, 0.1, 0.45, c.at)
	q.z = 0.4 * k
	q.sp += 12 * k
	q.cp += 16 * k
	q.cy = 22 * k * (c.seed % 2 < 1 and 1 or -1)
	q.hp, q.hr = -20 * k, 24 * k
	both(q, "x", 0.15 + 0.7 * k) both(q, "y", 0.25 + 0.9 * k) both(q, "c", -0.4 * k)
	q.jaw = 4 + 26 * k
	q.glow = 0.8 - 0.55 * k
	q.flz = 0.6 * k
end
function ANIM.stunned(q, c)
	local k, t = ss(0, 0.4, c.at), c.t
	q.y -= 1.0 * k
	q.sp, q.cp = -14 * k - 6, -24 * k
	q.frz, q.flz, q.frx, q.flx = 0.9 * k, 0.6 * k, 0.2 * k, 0.2 * k
	q.frp, q.flp = -40 * k, -30 * k
	q.hp, q.hy, q.hr = -22 * k, sin(t * 1.9) * 16 * k, cos(t * 1.9) * 14 * k
	q.look = 0
	q.x = sin(t * 1.9) * 0.12 * k
	q.lg, q.lgx, q.lgz = k, 0.9, -1.5
	q.lp = lerp(10, 70, k)
	q.rx, q.ry, q.rz = -0.2 * k, 0.1, -0.5
	q.jaw = 14
	q.glow = 0.22 + 0.16 * max(0, sin(t * 17) * sin(t * 5.3))
end
function ANIM.die(q, c)
	local t = c.at
	local arch = bump(0, 0.18, 0.3, 0.6, t)
	local a, b = ss(0.25, 0.75, t), keys({ { 0.45, 0 }, { 0.95, 1, "in" }, { 1.1, 0.94 }, { 1.25, 1 } }, t)
	q.look = 0
	q.sp, q.cp = -6 + 22 * arch - 24 * b, -10 + 26 * arch - 30 * b
	q.y = -0.18 - 1.15 * a - 1.0 * b
	q.pitch, q.roll = -26 * b, 9 * b
	q.z = -0.3 * b
	q.hp, q.hr, q.hy = -24 * arch - 26 * b, 22 * b, 18 * b
	q.jaw = 4 + 38 * arch + 12 * b
	both(q, "y", 0.25 + 2.4 * arch) both(q, "x", 0.15 + 0.9 * arch) both(q, "c", -0.6 * arch + 0.5 * b)
	q.rg, q.lg = b, b
	q.rgx, q.rgz, q.lgx, q.lgz, q.rgy, q.lgy = 2.0, -1.0, 1.5, -2.2, -0.25, -0.25
	both(q, "p", lerp(10, 88, b))
	q.frx, q.flx, q.frz, q.flz = 0.8 * a, 0.7 * a, 0.7 * a, 0.2 * a
	q.frp, q.flp = -50 * b, -30 * b
	q.glow = max(0, 0.8 + 0.9 * arch - 1.7 * ss(0.4, 1.5, t)) * (0.7 + 0.3 * sin(t * 40))
end
ANIM.down = ANIM.die
function ANIM.burst(q, c)
	local t = c.at
	local a = keys({ { 0, 0 }, { 0.3, 1, "out" }, { 0.75, 1 }, { 1.25, 0 } }, t)
	ANIM.idle(q, c)
	q.z = lerp(1.1, 0, ss(0, 0.35, t))
	q.y -= 0.7 * bump(0.28, 0.42, 0.5, 0.95, t)
	q.sp += 18 * a
	q.cp += 26 * a
	both(q, "x", lerp(0.15, 1.35, a)) both(q, "y", lerp(0.25, 3.2, a)) both(q, "z", lerp(-0.55, -0.4, a)) both(q, "p", lerp(10, 120, a)) both(q, "c", -0.6 * a)
	q.hp, q.hy = -26 * a, q.hy * (1 - a)
	q.hr = sin(t * 44) * 7 * a
	q.jaw = 4 + 44 * a
	q.flz, q.frz, q.frx, q.flx = -0.5 * a, 0.5 * a, 0.35 * a, 0.35 * a
	q.glow = 0.8 + 0.9 * a
	q.moss = 40 * a
end
function ANIM.rise(q, c)
	local t = c.at
	local u = keys({ { 0, 0 }, { 0.5, 0.32, "out" }, { 0.65, 0.3 }, { 1.2, 1, "back" } }, t)
	ANIM.idle(q, c)
	q.y = lerp(-4.9, q.y, u)
	q.hy *= u
	-- first the right hand comes up and takes hold of the ground
	local hold = 1 - ss(0.8, 1.15, t)
	q.rg, q.rgx, q.rgz, q.rgy = hold, 1.0, -1.1, lerp(-2.2, 0, ss(0, 0.35, t))
	q.lg, q.lgx, q.lgz, q.lgy = hold, 1.2, -0.8, lerp(-2.6, 0, ss(0.22, 0.6, t))
	both(q, "p", lerp(10, 80, hold)) both(q, "c", -0.45 * hold)
	q.fry, q.fly = -4.2 * (1 - u), -4.2 * (1 - ss(0.75, 1.3, t))
	q.sp -= 14 * hold
	q.hp += 26 * hold
	q.jaw = 6 + 28 * bump(0.6, 0.85, 1.05, 1.4, t)
	q.roll += sin(t * 26) * 3 * bump(0, 0.2, 0.9, 1.2, t)
	q.glow = 1.2 * ss(0.3, 0.9, t)
end
function ANIM.sleep(q, c) -- on its side, knees to chin, one hand under the cheek
	local b = sin(c.t * 1.05)
	q.look = 0
	q.y, q.roll, q.pitch = -1.95, 74, -8
	q.sp, q.cp = -26, -30 + b * 3
	q.hp, q.hr, q.hy = -20 + b * 1.5, 6, 0
	q.frz, q.fry, q.flz, q.fly = -1.3, 1.15, -1.1, 0.35
	q.frx, q.flx = 0.3, 0.6
	q.frp, q.flp = -25, -20
	q.rx, q.ry, q.rz = -1.0, 1.4, -1.35
	q.lx, q.ly, q.lz = -1.45, 1.5, -1.5
	both(q, "p", 70) both(q, "c", 0.7)
	q.jaw = 5 + max(0, b) * 9
	q.glow = 0.16 + 0.1 * b
	q.curl = 1
end
function ANIM.bow(q, c)
	local k = bump(0, 0.75, 1.5, 2.3, c.at)
	ANIM.idle(q, c)
	q.look = 1 - k
	q.pitch, q.sp, q.cp = -14 * k, q.sp - 20 * k, q.cp - 14 * k
	q.hy, q.hr = q.hy * (1 - k), q.hr * (1 - k)
	q.hp -= 14 * k
	q.y -= 0.3 * k
	q.z = 0.35 * k
	q.flz = 0.9 * k
	q.frz = -0.35 * k
	q.rx, q.ry, q.rz = lerp(q.rx, -1.35, k), lerp(q.ry, 1.7, k), lerp(q.rz, -1.0, k) -- a hand on the lit place where a heart would be
	q.rw, q.rp = 60 * k, lerp(10, 85, k)
	q.lx, q.ly, q.lz = lerp(q.lx, 1.1, k), lerp(q.ly, 1.2, k), lerp(q.lz, 0.9, k)
	q.lc = -0.3 * k
	q.glow = 0.8 + 0.35 * k
end
local LEN = { attack = 0.75, leap = 1.25, hurt = 0.45, burst = 1.3, rise = 1.5, bow = 2.4 }
local FADE = { attack = 0.05, leap = 0.15, hurt = 0.05, die = 0.08, down = 0.08, rise = 0.02, burst = 0.02, stunned = 0.12, windup = 0.12, run = 0.22, walk = 0.25, sleep = 0.8 }
local WARM, OUT = { 1, 0.66, 0.24 }, { 0.16, 0.08, 0.04 }

return function(rig, s, t, dt)
	dt = min(dt, 0.1)
	local mem, P = rig.mem, {}
	local name, at = s.anim, s.animT
	if LEN[name] and at > LEN[name] then name = "idle" end
	if not ANIM[name] then name = "idle" end
	local size = rig.scale or 1
	mem.ph = ((mem.ph or s.seed * 0.37) + dt * max(s.speed, 1.5) / size / (name == "walk" and 3.4 or 5.6)) % 1
	local turn, climb = B.motion(mem, s, dt)
	local air = name == "attack" and ss(1.5, 5, math.abs(climb)) or 0
	mem.air = max(air, (mem.air or 0) - dt * 5)
	local headPos = mem.headPos or V3(0, 5.2, -1)
	local q = defaults()
	q.curl = 0
	ANIM[name](q, { t = t + s.seed * 1.7, at = at, ph = mem.ph, seed = s.seed, air = mem.air, up = math.clamp(climb / 14, -1, 1) })
	B.mix(mem, name, q, FADE[name] or 0.25, dt)
	P.Hips = CFrame.new(q.x, q.y, q.z) * A(rad(q.pitch), rad(q.yaw), rad(q.roll))
	P.Spine = A(rad(q.sp), rad(q.sy + q.cy * 0.3), rad(q.sr))
	P.Chest = A(rad(q.cp), rad(q.cy * 0.7), rad(q.cr))
	local ly, lp, ok = B.gaze(s, headPos, s.lookAt, rad(75), rad(45), rig.scale)
	local lw = (s.lookAt and ok) and q.look or 0
	local gy, gp = B.spring(mem, "gy", ly * lw, 130, 15, dt), B.spring(mem, "gp", lp * lw, 130, 15, dt)
	P.Neck = A(gp * 0.3 + rad(q.hp) * 0.25, gy * 0.35, 0)
	local free = 1 - 0.75 * lw
	if q.curl > 0.5 or name == "sleep" then
		P.Head = A(rad(q.hp), rad(q.hy), rad(q.hr))
	else
		local lean = rad(q.pitch + q.sp + q.cp) -- the head stays level whatever the back does; hp is added to that
		B.setRot(rig, P, "Head", A(0, rad(q.hy) * free + gy, 0) * A(rad(q.hp) * free * (name == "run" and 0.1 or 1) + gp + lean * 0.22, 0, rad(q.hr) * free))
	end
	mem.headPos = B.fk(rig, P, "Head").Position
	P.Jaw = A(-rad(max(0, q.jaw)), 0, 0)
	-- things that lag: moss, antlers, claws
	local lean = q.pitch + q.sp + q.cp
	local ml, mv = B.spring(mem, "moss", V3(lean, q.moss, q.roll), 38, 5.5, dt)
	P.Moss = A(rad(math.clamp(-ml.X * 0.8 + ml.Y - mv.X * 0.08, -14, 75)), turn * -0.12, rad(-ml.Z * 0.6 - mv.Z * 0.1))
	local al, av = B.spring(mem, "ant", V3(q.hp, q.hr, gy * 50), 220, 9, dt)
	P.AntlerR = A(rad(math.clamp(-av.X * 0.035, -14, 14)), 0, rad(math.clamp(-av.Y * 0.035 - av.Z * 0.03, -14, 14)))
	P.AntlerL = P.AntlerR
	P.Heart = CFrame.new(0, 0.04 * sin(t * 2.3), 0)
	for _, n in { "R", "L" } do
		local sx, k = n == "R" and 1 or -1, n == "R" and "fr" or "fl"
		if q.curl > 0 then -- asleep: legs are folded in the hips' own space
			local hip = B.fk(rig, P, "Hips") * CFrame.new(-rig.d.bones.Hips.pos)
			local flat = V3((0.66 + q[k .. "x"]) * sx, 0.42 + q[k .. "y"], 0.25 + q[k .. "z"])
			B.ik(rig, P, "Hip" .. n, "Knee" .. n, "Foot" .. n, flat:Lerp(hip * flat, q.curl), B.rotOf(hip) * V3(0.15 * sx, 0.3, -1))
			B.setRot(rig, P, "Foot" .. n, A(rad(q[k .. "p"]), 0, 0):Lerp(B.rotOf(hip) * A(rad(q[k .. "p"]), 0, 0), q.curl))
		else
			local splay = B.fk(rig, P, "Hips").LookVector
			B.ik(rig, P, "Hip" .. n, "Knee" .. n, "Foot" .. n, V3((0.66 + q[k .. "x"]) * sx, 0.42 + q[k .. "y"], 0.25 + q[k .. "z"]), V3(0.55 * sx + splay.X * 0.5, 0.35, -1))
			B.setRot(rig, P, "Foot" .. n, A(0, rad(-12 * sx), 0) * A(rad(q[k .. "p"]), 0, 0))
		end
	end
	local chest = B.fk(rig, P, "Chest") * CFrame.new(-rig.d.bones.Chest.pos)
	local cr = B.rotOf(chest)
	for _, n in { "R", "L" } do
		local sx, k = n == "R" and 1 or -1, n == "R" and "r" or "l"
		local g = q[k .. "g"]
		local air2 = chest * V3((1.55 + q[k .. "x"]) * sx, 1.95 + q[k .. "y"], -0.05 + q[k .. "z"])
		local target = air2:Lerp(V3(q[k .. "gx"] * sx, 0.62 + q[k .. "gy"], q[k .. "gz"]), g)
		B.ik(rig, P, "Shoulder" .. n, "Elbow" .. n, "Hand" .. n, target, cr * V3(0.8 * sx, 0.15 + g * 0.5, 1))
		local wr = A(0, rad(q[k .. "w"] * sx), 0) * A(rad(q[k .. "p"]), 0, rad(q[k .. "r"] * sx))
		B.setRot(rig, P, "Hand" .. n, (cr * wr):Lerp(wr, g))
		local cu = B.spring(mem, "claw" .. n, q[k .. "c"], 260, 20, dt)
		P["Claws" .. n] = A(0, 0, -rad(70 * cu) * sx) * A(rad(-12 * cu), 0, 0)
	end
	B.apply(rig, P)
	-- the light inside: gutters like a candle in a draught
	if s.attr("Flare") then q.glow = 1.35 end -- the last quarter of a second before the blow
	local k = math.clamp(q.glow * (s.mood == "angry" and 1.1 or 1) * (0.9 + 0.1 * B.wander(t * 9, s.seed)), 0, 1.35)
	local base = s.attr("GlowColor")
	local hot = WARM
	if type(base) == "string" then
		local h = Color3.fromHex(base)
		hot = { h.R, h.G, h.B }
	end
	local e = min(1, k)
	B.setGlow(rig, "glow", Color3.new(lerp(OUT[1], hot[1], e), min(1, lerp(OUT[2], hot[2], e) + max(0, k - 1) * 0.5), min(1, lerp(OUT[3], hot[3], e) + max(0, k - 1) * 0.6)))
end
