--!nonstrict
-- THE OWL (tawny, 1.6 studs, 4 across). Owner: creatures chat. Skeleton: beasts/owl.py. Origin between its feet: stand it on a branch, a sign, a skull.
-- Anim names (seconds): idle(loop, turns its head and never its body; stares at LookAt) sleep(loop) hoot(1.6 → idle; sound at 0.25 and 0.85) preen(loop) alarmed(loop: thin and tall) puff(loop: twice the size, wings out)
--   hop = walk(loop) takeoff(0.7 → fly; off at 0.22) fly(loop, silent slow beats) glide(loop) land(0.8 → idle; feet down at 0.45) shed(1.8 → idle: shakes itself; let a feather fall at 0.7)
-- Attributes: LookAt. Mount bones: Head, Body, FootR/L (claws: a letter, a key).
local B = require("./_beast")
local Wing = require("./_wing")
local clamp = math.clamp
local V3, A, CF = Vector3.new, CFrame.Angles, CFrame.new
local sin, cos, rad, max, min, pi, floor, abs = math.sin, math.cos, math.rad, math.max, math.min, math.pi, math.floor, math.abs
local ss, keys, bump, lerp = B.ss, B.keys, B.bump, B.lerp
local function defaults() return { y = 0, pitch = 6, roll = 0, yaw = 0, hx = 0, hz = 0, h = 0, hy = 0, hp = 0, hr = 0, lid = 0.18, look = 1, f = 1, e = 0, e2 = 0, tw = 0, dl = 0, tail = 0, tuck = 0, fz = 0, fy = 0 } end
local ANIM = {}
local function stare(t, seed, rate, amp)
	local i = floor(t * rate)
	return lerp(B.hash(i - 1 + seed), B.hash(i + seed), ss(0, 0.2, (t * rate) % 1)) * 2 * amp - amp
end
function ANIM.idle(q, c)
	local t = c.t
	local b = sin(t * 1.6)
	q.y, q.pitch = b * 0.008, 6 + b
	q.hy = stare(t, c.seed, 0.32, 150)
	q.hr = stare(t, c.seed + 4, 0.5, 14)
	-- weighing something up: the head slides sideways, down, sideways
	local w = bump(5, 5.6, 7.4, 8, t % 12)
	q.hx, q.h = sin(t * 4.2) * 0.09 * w, cos(t * 8.4) * 0.03 * w - 0.02 * w
	q.tail = b
end
function ANIM.sleep(q, c)
	local b = sin(c.t * 0.95)
	q.y, q.pitch, q.h = -0.05 + b * 0.012, 3 + b, -0.09 + b * 0.008
	q.hp, q.lid, q.look = -9 + b * 2, 1, 0
	q.lid = 1 - 0.35 * bump(0, 0.5, 0.9, 1.5, c.t % 9) -- one look to see if you are still there
end
function ANIM.hoot(q, c)
	local t = c.at
	ANIM.idle(q, c)
	local k = bump(0.1, 0.25, 0.45, 0.65, t) + bump(0.7, 0.85, 1.2, 1.5, t)
	q.hy, q.hr, q.hx = 0, 0, 0
	q.pitch = 6 - 13 * k
	q.h, q.hz = -0.03 * k, -0.07 * k
	q.hp = 5 * k + 2
	q.f, q.lid = 1 - 0.1 * k, 0.18 + 0.4 * k
	q.tail = 14 * k
end
function ANIM.preen(q, c)
	local t = c.t
	ANIM.idle(q, c)
	local nib = sin(t * 13) * max(0, sin(t * 1.3))
	q.look, q.hx, q.hr = 0, 0.05, 22
	q.hy, q.hp, q.h = -118, -34 + nib * 5, -0.05 + nib * 0.012
	q.roll, q.f, q.e = 5, 0.9, 7 + nib * 2
	q.lid = 0.6
end
function ANIM.alarmed(q, c)
	local t = c.t
	q.y, q.pitch, q.h = 0.07, -3, 0.09
	q.hy, q.hr = 0, sin(t * 31) * 0.6
	q.lid = -0.1
end
function ANIM.puff(q, c)
	local s = sin(c.t * 1.9)
	q.y, q.pitch, q.h, q.hz = -0.06, -16, -0.1, -0.1
	q.f, q.e, q.e2, q.tw = 0.12, 28 + s * 4, 14 + s * 3, -58
	q.hr, q.hy = s * 16, 0
	q.roll = s * 6
	q.lid = 0.25
	q.tail = 24
end
function ANIM.shed(q, c)
	local k = bump(0, 0.25, 1, 1.5, c.at)
	local s = sin(c.at * 44)
	ANIM.idle(q, c)
	q.hy, q.hr = q.hy * (1 - k), s * 22 * k
	q.roll = -s * 5 * k
	q.f, q.e = 1 - 0.2 * k, 12 * k + s * 7 * k
	q.lid, q.y = 0.18 + 0.8 * k, 0.03 * k
end
function ANIM.walk(q, c)
	local j = max(0, sin(c.ph * 2 * pi))
	ANIM.idle(q, c)
	q.y, q.fy, q.fz = 0.22 * j, 0.2 * j, -0.05 * j
	q.pitch = 2 - 10 * j
	q.f, q.e = 1 - 0.12 * j, 10 * j
	q.hy *= 0.2
end
ANIM.hop = ANIM.walk
local function beat(q, ph, amp)
	local w = ph * 2 * pi
	q.e, q.e2, q.tw = cos(w) * amp + 8, cos(w - 1) * amp * 0.6, sin(w) * 13
	q.f = 0.26 * ss(0.45, 0.65, ph) * (1 - ss(0.82, 1, ph))
	q.y = -sin(w) * 0.09
end
local function aloft(q)
	q.pitch, q.hp, q.h, q.hz = -62, 0, -0.1, -0.12
	q.tuck, q.tail, q.look, q.lid = 1, 30, 0.6, 0.12
end
function ANIM.fly(q, c) aloft(q) beat(q, c.fl, 38) end
function ANIM.glide(q, c)
	aloft(q)
	q.f, q.e, q.e2 = 0.03, 7 + sin(c.t * 1.2) * 2, 4 + sin(c.t * 2) * 2
	q.roll = sin(c.t * 0.7) * 6
	q.hy = stare(c.t, c.seed, 0.6, 40)
end
function ANIM.takeoff(q, c)
	local t = c.at
	local a, k = bump(0, 0.13, 0.15, 0.24, t), ss(0.15, 0.4, t)
	local z = defaults()
	beat(z, (0.6 + t * 2) % 1, 52)
	q.y, q.pitch = -0.12 * a + 0.12 * k, lerp(6 - 16 * a, -50, k)
	q.f, q.e, q.e2, q.tw = lerp(1, z.f, ss(0.03, 0.16, t)), z.e, z.e2, z.tw
	q.tuck, q.tail, q.h = ss(0.25, 0.6, t), 26 * k, -0.08
end
function ANIM.land(q, c)
	local t = c.at
	local k, d = ss(0.35, 0.55, t), ss(0.5, 0.75, t)
	local z = defaults()
	beat(z, (t * 2.8) % 1, 44)
	q.pitch = lerp(24, 6, d)
	q.y = -0.1 * bump(0.43, 0.52, 0.54, 0.76, t)
	q.f, q.e, q.e2, q.tw = lerp(z.f, 1, d), lerp(z.e, 0, d), lerp(z.e2, 0, d), lerp(-24, 0, d)
	q.fz, q.fy = -0.2 * (1 - k), 0.05 * (1 - k)
	q.tail = 30 * (1 - d)
end
local LEN = { hoot = 1.6, takeoff = 0.7, land = 0.8, shed = 1.8 }
local FADE = { takeoff = 0.05, land = 0.15, alarmed = 0.12, puff = 0.18, hoot = 0.12, fly = 0.2, glide = 0.4, sleep = 0.9, walk = 0.12, hop = 0.12, shed = 0.1 }
local SHUT = { lie = V3(0.03, -1, 0.30), out = V3(1, 0.02, 0.10), arm = V3(0.05, -1, 0.30), fore = V3(0.10, 1, -0.34), hand = V3(0.02, -1, 0.26), sink = 0.10 }

return function(rig, s, t, dt)
	if not (rig.d.bones.ArmR and rig.d.bones.Neck) then return end -- the old model: it sits still
	dt = min(dt, 0.1)
	local mem, P = rig.mem, {}
	local size = rig.scale or 1
	local name, at = s.anim, s.animT
	if LEN[name] and at > LEN[name] then name = name == "takeoff" and "fly" or "idle" end
	if not ANIM[name] then name = "idle" end
	mem.ph = ((mem.ph or 0) + dt * max(1.2, s.speed / size)) % 1
	mem.fl = ((mem.fl or 0) + dt * 2.1) % 1
	local q = defaults()
	ANIM[name](q, { t = t + s.seed * 2.3, at = at, ph = mem.ph, fl = mem.fl, seed = s.seed })
	B.mix(mem, name, q, FADE[name] or 0.3, dt)
	local turn, climb = B.motion(mem, s, dt)
	local air = q.tuck
	P.Body = CF(0, q.y, 0) * A(rad(q.pitch + math.clamp(climb * 2.5, -30, 30) * air), rad(q.yaw), rad(q.roll) + math.clamp(turn * 0.4, -0.8, 0.8) * air)
	local ly, lp, ok = B.gaze(s, V3(0, 1.38, -0.1), s.lookAt, rad(170), rad(50), size)
	local lw = s.lookAt and q.look or 0
	local gy, gp = B.spring(mem, "gy", ly * lw, 210, 26, dt), B.spring(mem, "gp", lp * lw, 210, 26, dt)
	-- the neck takes half the turn, under the ruff
	local hy, hp = rad(q.hy) * (1 - lw) + gy, rad(q.hp) + gp
	local bodyTurn = B.rotOf(B.fk(rig, P, "Body"))
	B.setRot(rig, P, "Neck", bodyTurn:Lerp(A(0, hy * 0.5, 0) * A(hp * 0.4, 0, 0), 0.6))
	P.Neck = CF(q.hx * 0.4, q.h * 0.6, q.hz * 0.4) * B.rotOf(P.Neck or CF())
	B.setRot(rig, P, "Head", A(0, hy, 0) * A(hp, 0, rad(q.hr) * (1 - 0.5 * lw)))
	P.Head = CF(q.hx * 0.6, q.h * 0.4, q.hz * 0.6) * B.rotOf(P.Head or CF())
	local lid = math.clamp(max(q.lid, B.blink(t, s.seed, 5.2)), 0, 1)
	P.LidR, P.LidL = A(-1.65 * lid, 0, 0), A(-1.65 * lid, 0, 0)
	P.Jaw = A(-0.25 * (if name == "hoot" then bump(0.1, 0.25, 0.45, 0.65, at) + bump(0.7, 0.85, 1.2, 1.5, at) else 0), 0, 0)
	local pitch, _, roll = P.Body:ToOrientation()
	Wing.set(rig, P, { fold = q.f, up = q.e, bend = q.e2, twist = q.tw, fan = 4 * air, base = A(pitch + rad(62) * air, 0, roll) }, SHUT)
	Wing.tail(P, max(air, clamp(q.tail / 40, 0, 0.6)), -q.tail * 0.5, 0)
	local body = B.fk(rig, P, "Body") * CF(-rig.d.bones.Body.pos)
	for _, e in { "R", "L" } do
		local sx = if e == "R" then 1 else -1
		local bn = rig.d.bones
		local f0 = bn["Foot" .. e].pos
		local at0 = f0 + V3(0, q.fy, q.fz)
		local tuck = body * V3(0.12 * sx, 0.20, 0.02)
		local foot = at0:Lerp(tuck, air)
		local tip = A(-1.3 * air - 0.5 * clamp(q.fy * 5, 0, 1), 0, 0)
		B.ik(rig, P, "Thigh" .. e, "Shin" .. e, "Shank" .. e, foot + tip * (bn["Shank" .. e].pos - f0), V3(sx * 0.2, 0.1, -1))
		B.setRot(rig, P, "Shank" .. e, tip)
		B.setRot(rig, P, "Foot" .. e, A(-0.9 * air, 0, 0))
		local curl = 0.9 * air + 0.06
		P["Toes" .. e], P["Hallux" .. e] = A(-curl * air, 0, 0), A(curl * air, 0, 0)
	end
	B.apply(rig, P)
end
