--!nonstrict
-- WILL-O'-THE-WISP: a light at head height with, if you get close enough, half a smile. Owner: creatures. The root is the ground below it.
-- Anim names (seconds): idle(loop, bobs) lead(loop: darts on toward Aim, waits, looks back at LookAt, darts on; move the actor along the way) follow(loop, close and curious) hide(loop: sinks to the ground, all but out)
--   scatter(1.2, holds: bursts into its sparks) gather(1.2 → idle: the sparks come back) alarm(loop, cold and shaking) trick(loop: laughs at you, spins) lost(loop: weeps, low and slow)
-- Attributes: LookAt, Aim, Bright 0..1.3, GlowColor "#hex" (default marsh green; the honest ones are lantern gold "#ffc48a"). Bone Core is where a PointLight belongs.
local B = require("./_beast")
local V3, A, CF = Vector3.new, CFrame.Angles, CFrame.new
local sin, cos, rad, max, min, pi = math.sin, math.cos, math.rad, math.max, math.min, math.pi
local ss, bump, lerp = B.ss, B.bump, B.lerp
local ANIM = {}
function ANIM.idle(q, c) q.y = sin(c.t * 1.3) * 0.22 end
function ANIM.lead(q, c)
	local u = c.t % 2.6
	local go = bump(0, 0.35, 0.8, 1.3, u)
	q.y = 0.25 + sin(c.t * 1.9) * 0.18 + go * 0.35
	q.fwd = go * 1.8
	q.lean = go * 38
	q.back = 1 - go -- between two darts it turns round: well?
	q.nod = bump(1.5, 1.65, 1.7, 1.85, u) + bump(1.9, 2.05, 2.1, 2.3, u)
	q.b = 0.85 + 0.35 * go
end
function ANIM.follow(q, c) q.y, q.x, q.back, q.b = -0.2 + sin(c.t * 2.1) * 0.12, sin(c.t * 0.9) * 0.5, 1, 0.8 end
function ANIM.hide(q, c) q.y, q.b, q.r, q.wob = -2.5, 0.13 + 0.05 * sin(c.t * 3), 0.35, 0.3 end
function ANIM.scatter(q, c)
	local k = ss(0, 0.5, c.at)
	q.r, q.b, q.sp, q.sink = 1 + 5 * k, 1.3 - 1.25 * ss(0.05, 0.4, c.at), 0.4, ss(0.05, 0.4, c.at)
	q.y = 0.6 * k
	q.mote = 1 - ss(0.5, 1.2, c.at)
end
function ANIM.gather(q, c)
	local k = 1 - ss(0, 0.75, c.at)
	q.r, q.b, q.sp, q.sink = 1 + 5 * k * k, lerp(1.35, 0.1, k) - 0.35 * ss(0.8, 1.2, c.at), 3, k
end
function ANIM.alarm(q, c) q.y, q.x, q.b, q.wob, q.r, q.cold = 0.3 + sin(c.t * 29) * 0.05, sin(c.t * 37) * 0.06, 0.7 + 0.5 * sin(c.t * 21), 2.4, 0.7, 1 end
function ANIM.trick(q, c) q.y, q.spin, q.b, q.r, q.sp, q.roll = math.abs(sin(c.t * 5)) * 0.5, c.t * 5, 1.1, 1.5, 3, sin(c.t * 10) * 16 end
function ANIM.lost(q, c) q.y, q.b, q.nod, q.wob, q.sp = -0.9 + sin(c.t * 0.7) * 0.1, 0.42 + 0.1 * sin(c.t * 1.1), 0.7, 0.5, 0.35 end
local DEF = { x = 0, y = 0, fwd = 0, lean = 0, back = 0.5, nod = 0, b = 0.85, r = 1, wob = 1, sp = 1, sink = 0, spin = 0, roll = 0, cold = 0, mote = 1 }
return function(rig, s, t, dt)
	dt = min(dt, 0.1)
	local mem, P = rig.mem, rig.pose
	local n, at = s.anim, s.animT
	if n == "gather" and at > 1.2 then n = "idle" end
	if n == "walk" or n == "run" then n = "lead" end
	if not ANIM[n] then n = "idle" end
	local q = table.clone(DEF)
	ANIM[n](q, { t = t + s.seed * 3.1, at = at })
	local spin = q.spin
	q.spin = 0
	B.mix(mem, n, q, (n == "scatter" or n == "gather") and 0.05 or 0.45, dt)
	local size = rig.scale or 1
	local function yawTo(p)
		if not p or not s.root then return nil end
		local l = s.root:PointToObjectSpace(p)
		return math.atan2(-l.X, -l.Z)
	end
	local ya, yl = yawTo(s.aim) or 0, yawTo(s.lookAt)
	local want = yl and lerp(ya, ya + ((yl - ya + pi) % (2 * pi) - pi), q.back) or ya
	mem.y1 = (mem.y1 or want) + ((want - (mem.y1 or want) + pi) % (2 * pi) - pi) * min(1, dt * 7)
	local dir = A(0, ya, 0) * V3(0, 0, -1)
	local pos = V3(q.x, q.y, 0) + dir * q.fwd
	local p0 = B.spring(mem, "pos", pos, 70, 11, dt)
	local v = (p0 - (mem.p0 or p0)) / max(dt, 1e-3)
	mem.p0 = p0
	local drag = B.spring(mem, "drag", v * 0.12 + V3(0, 0, -1) * min(1, s.speed / size * 0.05), 40, 6, dt)
	P.Core = CF(p0)
	local tip = A(math.clamp(drag.Z, -0.9, 0.9), 0, math.clamp(-drag.X, -0.9, 0.9)) -- the flame bends back along its way
	local sk = q.sink
	P.Shell = CF(0, 0.02 * sin(t * 7), 0) * tip * A(rad(4 * q.wob * sin(t * 5.1)), t * 0.8, rad(4 * q.wob * sin(t * 4.3))) + V3(0, sk * -40, 0) -- (nothing can be scaled: when it bursts, the shell is put away underground)
	P.Face = A(0, mem.y1 + spin, rad(q.roll)) * CF(0, 0, 0) * A(rad(-16 * q.nod), 0, 0) + V3(0, sk * -40, 0)
	for i = 1, 3 do
		P["Wisp" .. i] = A(rad(sin(t * 2.3 + i * 2) * 12 * q.wob) + math.clamp(-drag.Z * 1.2, -1.2, 1.2), 0, rad(cos(t * 1.9 + i * 2) * 12 * q.wob) + math.clamp(drag.X * 1.2, -1.2, 1.2)) + V3(0, sk * -40, 0)
	end
	mem.o = (mem.o or 0) + dt * q.sp
	for i = 1, 6 do
		local a = mem.o * (0.7 + 0.23 * i) + i * 1.05
		local r = (0.45 + 0.1 * i) * q.r
		P["Mote" .. i] = CF(cos(a) * r, sin(a * 1.3 + i) * 0.4 * min(q.r, 2.2), sin(a) * r) * A(a, a * 2, 0)
	end
	local col = { 0.62, 0.95, 0.8 }
	local gc = s.attr("GlowColor")
	if type(gc) == "string" then
		local h = Color3.fromHex(gc)
		col = { h.R, h.G, h.B }
	end
	for i, x in { 0.6, 0.74, 1 } do col[i] = lerp(col[i], x, q.cold * 0.7) end
	local b = math.clamp(q.b * (tonumber(s.attr("Bright")) or 1) * (0.92 + 0.08 * sin(t * 8.3) * sin(t * 3.1)), 0, 1.3)
	local function c(k, w) return Color3.new(min(1, lerp(col[1], 1, w) * k), min(1, lerp(col[2], 1, w) * k), min(1, lerp(col[3], 1, w) * k)) end
	local e = min(1, 0.12 + b * 0.9)
	B.setGlow(rig, "core", c(e, 0.6 * min(1, b)))
	B.setGlow(rig, "halo", c(e, 0))
	B.setGlow(rig, "halo2", c(e * 0.85, 0))
	B.setGlow(rig, "mote", c(q.mote * min(1, 0.4 + b * 0.6), 0.35))
end
