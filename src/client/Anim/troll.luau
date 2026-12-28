--!nonstrict
-- GRUMBOLD the bridge troll, 24 studs, very lonely. Owner: creatures.
-- Anim names: idle(loop, tea in the left hand, sighs) sit(loop, on an edge ~6.5 studs high: feet dangle; root = the edge minus 6.5) walk(loop) block(loop, arms wide across the bridge)
--   talk(loop) riddle(loop, counts on a finger, conspiratorial) think(loop, scratches chin) listen(loop, cupped ear, leans to LookAt) laugh(loop) sad(loop) happy(loop, claps and bounces)
--   sniff(loop, suspicious, use while someone sneaks) sleep(loop, sat against the bank, snoring) startled(1.3 → idle) ouch(1.6 → idle, whisker pulled) offer(loop, holds out the right hand, low) take(1.4 → idle)
--   eat(loop, jam by the fingerful; shows the jar) wave(loop) point(loop, right arm to Aim) angry(loop) roar(2.8 → angry) slam(1.9 → angry; both fists hit at 0.95) throw(1.8 → idle; releases at 0.95 from bone HandR)
--   hurt(0.7 → idle) fall(loop, bridge cut: arms wheel) stuck(loop, waist deep in the river: sink the root ~8) bow(2.6 → idle) down(loop)
-- Attributes: LookAt, Aim, Mood ("sad" | "happy" | "angry" changes brows in any anim), Hold ("cup" | "jam" | "none" overrides), Whiskers=false hides nothing (visual only through FX).
-- Mount bones: HandR, Hold (left hand), WhiskR / WhiskL (where to pluck), Head, Mouth = Jaw, Hat.
local B = require("./_beast")
local V3, A = Vector3.new, CFrame.Angles
local sin, cos, rad, abs, min, max, pi = math.sin, math.cos, math.rad, math.abs, math.min, math.max, math.pi
local ss, keys, bump, lerp = B.ss, B.keys, B.bump, B.lerp
local function defaults()
	return {
		x = 0, y = 0, z = 0, pitch = 0, yaw = 0, roll = 0, sp = 0, sy = 0, sr = 0, cp = 0, cy = 0, cr = 0,
		hp = 0, hy = 0, hr = 0, jaw = 2, lid = 0.3, brow = 0, frown = 0, ear = 0, nose = 0, whisk = 0, look = 1, hatY = 0,
		-- wrists (offset from rest in chest space), hand pitch/yaw/roll, finger curl
		rx = 0, ry = 0, rz = 0, rp = 0, rw = 0, rr = 0, rc = 0.15, lx = 0, ly = 0, lz = 0, lp = 0, lw = 0, lr = 0, lc = 0.15,
		frx = 0, fry = 0, frz = 0, frp = 0, flx = 0, fly = 0, flz = 0, flp = 0, hold = 0,
	}
end
local ANIM = {}
local function breathe(q, c, r, d)
	local b = sin(c.t * r)
	q.cp += -b * 1.4 * d
	q.sp += b * 0.5 * d
	q.y += b * 0.07 * d
	q.ry += b * 0.12 * d
	q.ly += b * 0.12 * d
	q.whisk += b * 1.5 * d
	return b
end
local function cupUp(q, k) -- tea to the lips
	q.lx, q.ly, q.lz = lerp(q.lx, 5.2, k), lerp(q.ly, 6.4, k), lerp(q.lz, -8.3, k)
	q.lp, q.lw, q.lr = lerp(q.lp, 68, k), lerp(q.lw, -38, k), lerp(q.lr, -22, k)
end
local function cupRest(q)
	q.lx, q.ly, q.lz, q.lp, q.lw, q.lc, q.hold = 1.6, 3.6, -5.2, 74, -16, 0.42, 1
end
function ANIM.idle(q, c)
	local t = c.t
	breathe(q, c, 1.15, 1)
	q.x = sin(t * 0.37) * 0.35
	q.roll = sin(t * 0.37) * 1.3
	q.cr = -sin(t * 0.37) * 1.6
	q.sp, q.cp = q.sp - 2, q.cp - 3
	q.rz, q.rx = 0.3 + sin(t * 0.37 - 0.8) * 0.4, 0.1
	q.hy = B.wander(t * 0.2, c.seed) * 16
	q.hp = -7 + B.wander(t * 0.23, c.seed + 4) * 5
	q.hr = B.wander(t * 0.19, c.seed + 8) * 6
	q.brow = 0.35
	cupRest(q)
	-- every so often a sip, then a long sigh
	local u = t % 13
	local sip = bump(5, 6.1, 7.5, 8.5, u)
	cupUp(q, sip)
	q.hp += sip * 8
	q.hy *= 1 - sip
	q.lid = 0.3 + sip * 0.55
	local sg = bump(9, 9.9, 10.1, 11.6, u)
	q.cp += sg * 5 - bump(10.1, 10.9, 11.2, 12.4, u) * 5
	q.y += sg * 0.3 - bump(10.1, 10.9, 11.2, 12.4, u) * 0.35
	q.jaw += bump(10, 10.6, 11, 11.7, u) * 11
	q.whisk += bump(10, 10.6, 11, 11.7, u) * -14
	q.nose = sin(t * 30) * 3 * bump(8.5, 8.6, 8.8, 9, u)
end
function ANIM.sit(q, c)
	ANIM.idle(q, c)
	local t = c.t
	q.y -= 1.4
	q.sp -= 4
	-- thighs forward, shins swinging like a bored child
	q.frz, q.fry, q.flz, q.fly = -3.8 + sin(t * 1.7) * 1.1, -2.6 + abs(sin(t * 1.7)) * 0.4, -3.8 - sin(t * 1.7) * 1.1, -2.6 + abs(cos(t * 1.7)) * 0.4
	q.frp, q.flp = -18 + sin(t * 1.7) * 14, -18 - sin(t * 1.7) * 14
	q.rx, q.ry, q.rz, q.rp = 0.6, 2.4, -1.4, 40
	q.x, q.roll = 0, sin(t * 0.37) * 2
end
function ANIM.walk(q, c)
	local w = c.ph * 2 * pi
	breathe(q, c, 1.6, 0.6)
	for n, o in { fr = 0, fl = 0.5 } do
		local f, u, sw = B.step(c.ph + o, 0.6)
		q[n .. "z"], q[n .. "y"] = -f * 5.6, u * 1.5
		q[n .. "p"] = sw and lerp(-32, 20, ss(0, 0.85, f + 0.5)) or lerp(0, -20, ss(0.25, 0.5, -f))
	end
	q.y -= 0.55 + cos(w * 2 + 0.4) * 0.28
	q.x = -sin(w + 0.6) * 0.75
	q.roll = -sin(w + 0.6) * 4.5
	q.yaw, q.cy = sin(w) * 5, -sin(w) * 9
	q.cr = sin(w + 0.6) * 5
	q.sp, q.cp = q.sp - 5, q.cp - 5 + sin(w * 2) * 1.5
	q.rz, q.rx, q.ry = -sin(w) * 3.4 - 0.6, 0.7, abs(sin(w)) * 0.5 + 0.2
	q.lz, q.lx, q.ly = sin(w) * 3.4 - 0.6, 0.7, abs(sin(w)) * 0.5 + 0.2
	q.rp, q.lp = 14, 14
	q.hr, q.hp = sin(w + 0.6) * 3, 4 + sin(w * 2 - 0.5) * 2
	q.ear, q.brow = sin(w * 2 - 1) * 9, 0.3
	q.whisk = sin(w * 2 - 0.8) * 6
end
function ANIM.block(q, c)
	local t = c.t
	breathe(q, c, 1.5, 1.4)
	q.y -= 0.9
	q.rx, q.ry, q.rz, q.rw, q.rr, q.rc = 5.2, 5.4, -2.4, 0, 62, -0.15
	q.lx, q.ly, q.lz, q.lw, q.lr, q.lc = 5.2, 5.4, -2.4, 0, 62, -0.15
	q.rp, q.lp = 28, 28
	q.ry += sin(t * 1.1) * 0.35
	q.ly += sin(t * 1.1 + 1) * 0.35
	q.sp, q.cp = q.sp - 3, q.cp - 5
	q.frx, q.flx = 1.1, 1.1
	q.hp, q.hy = 0, sin(t * 0.6) * 9
	q.frown, q.brow, q.lid, q.jaw = 0.5, 0, 0.32, 4 + max(0, sin(t * 0.9)) * 5
end
function ANIM.talk(q, c)
	local t = c.t
	ANIM.idle(q, c)
	local e = B.wander(t * 0.9, c.seed + 3)
	q.jaw = 3 + max(0, sin(t * 8.3) * 0.6 + sin(t * 5.1) * 0.5) * 15
	q.whisk = q.jaw * 0.6
	q.hp, q.hr, q.hy = -3 + sin(t * 2.1) * 4, e * 8, q.hy * 0.4
	q.rx, q.ry, q.rz = -1.2 + e * 1.2, 5.2 + sin(t * 1.9) * 1.1, -5.2 + sin(t * 1.9 + 1) * 0.7
	q.rp, q.rr, q.rw = 62 + e * 16, -46 + sin(t * 1.9) * 16, 18
	q.rc = 0.2 + 0.2 * sin(t * 1.9)
	q.brow, q.lid = 0.45 + 0.35 * e, 0.24
	q.cy = e * 4
end
function ANIM.riddle(q, c)
	local t = c.t
	ANIM.talk(q, c)
	q.y -= 1.2
	q.sp, q.cp = q.sp - 9, q.cp - 8 -- leans right down to them
	q.hp = 9 + sin(t * 1.4) * 3
	q.hr = sin(t * 0.7) * 10
	local p = keys({ { 0, 0 }, { 0.3, 1 }, { 0.6, 0.55 }, { 0.9, 1 }, { 1.8, 0.8 }, { 2.4, 0 } }, t % 2.4)
	q.rx, q.ry, q.rz = -2.2, 7 + p * 0.8, -5.4 - p * 0.6
	q.rp, q.rr, q.rw, q.rc = 118, -20, 20, 0.55 -- one finger beating time
	q.brow, q.frown, q.lid = 0.7 * p, 0, 0.12
	q.jaw *= 0.8
end
function ANIM.think(q, c)
	local t = c.t
	breathe(q, c, 1, 0.8)
	cupRest(q)
	local s = sin(t * 5.5) * bump(0.4, 0.8, 2.2, 2.6, t % 4)
	q.rx, q.ry, q.rz = -5.4, 6.8 + s * 0.35, -5.6
	q.rp, q.rw, q.rr, q.rc = 128, 34, -18, 0.45 + s * 0.1
	q.sp, q.cp = q.sp - 2, q.cp - 2
	q.hr, q.hp, q.hy = 11, 9 + s, -12 + sin(t * 0.6) * 5
	q.jaw, q.lid, q.brow = 1 + s, 0.34, 0.2
	q.frown = 0.35
	q.nose = s * 4
	q.look = 0.25
end
function ANIM.listen(q, c)
	local t = c.t
	breathe(q, c, 1, 0.6)
	cupRest(q)
	q.sp, q.cp, q.cr = q.sp - 7, q.cp - 5, -5
	q.hr, q.hy, q.hp = -15, 24, 2
	q.rx, q.ry, q.rz = -2.2, 10.6, -2.6 -- hand behind the ear
	q.rp, q.rw, q.rr, q.rc = 150, -30, 24, 0.3
	q.ear = 22 + sin(t * 2.2) * 5
	q.brow, q.lid, q.jaw = 0.8, 0.08, 6
end
function ANIM.laugh(q, c)
	local t = c.t
	local h = abs(sin(t * 7.2))
	local env = 0.65 + 0.35 * sin(t * 0.9)
	q.y = -0.3 + h * 0.42 * env
	q.sp, q.cp = 3, 7 - h * 5 * env
	q.hp, q.hr = 21 - h * 6, sin(t * 1.1) * 8
	q.jaw = 24 + h * 11 * env
	q.lid, q.brow = 0.85, 1
	q.rx, q.ry, q.rz, q.rp, q.rw = -3.6, 5 + h * 0.4, -6.2, 80, 58 -- holds his belly
	q.lx, q.ly, q.lz, q.lp, q.lw = -3, 3.4 + h * 0.4, -6, 76, 52
	q.rc, q.lc = 0.4, 0.4
	q.whisk, q.ear = -16 + h * 14, h * 16
	q.hatY = h * 0.35 * env
	q.look = 0.5
end
function ANIM.sad(q, c)
	local t = c.t
	local b = breathe(q, c, 0.8, 1.3)
	local sob = bump(0, 0.15, 0.2, 0.5, t % 2.7) + 0.7 * bump(0.55, 0.65, 0.7, 1, t % 2.7)
	q.y -= 0.7 - sob * 0.15
	q.sp, q.cp = q.sp - 9, q.cp - 13 + sob * 4
	q.hp, q.hr, q.hy = -27 + sob * 5, 7, sin(t * 0.35) * 8
	q.look = 0.35
	q.lid, q.brow, q.jaw = 0.55, 1.15, 3 + b
	q.ear, q.whisk = -26, -20
	q.rx, q.rz, q.ry = -0.7, -1.8, -0.4
	q.lx, q.lz, q.ly = -0.7, -1.5, -0.4
	q.rp, q.lp = 6, 6
	-- wipes his nose on the back of his hand
	local w = bump(4.2, 5, 5.8, 6.6, t % 9)
	q.rx, q.ry, q.rz = lerp(q.rx, -5.6, w), lerp(q.ry, 8.1, w) + sin(t * 9) * 0.25 * w, lerp(q.rz, -6.6, w)
	q.rp, q.rw = lerp(q.rp, 100, w), lerp(q.rw, 66, w)
	q.nose = sin(t * 9) * 9 * w
end
function ANIM.happy(q, c)
	local t = c.t
	local w = t * 5.4
	local j = abs(sin(w * 0.5))
	q.y = -0.8 + j * 1.5
	q.fry, q.fly = max(0, sin(w * 0.5)) * 2, max(0, -sin(w * 0.5)) * 2
	q.frp, q.flp = q.fry * -12, q.fly * -12
	q.roll, q.cr = sin(w * 0.5) * 6, -sin(w * 0.5) * 7
	local cl = abs(cos(w * 0.5)) -- claps on the beat
	q.rx, q.lx = -5.2 + cl * 4, -5.2 + cl * 4
	q.ry, q.ly, q.rz, q.lz = 8.8, 8.8, -5.6, -5.6
	q.rp, q.lp, q.rw, q.lw, q.rr, q.lr = 120, 120, 10, 10, -10, -10
	q.rc, q.lc = -0.1, -0.1
	q.hp, q.hr = 9 + j * 5, -sin(w * 0.5) * 10
	q.jaw, q.lid, q.brow = 15 + j * 7, 0.42, 0.95
	q.ear, q.whisk, q.hatY = j * 34, j * 18, bump(0, 0.3, 0.5, 1, (w / pi + 0.4) % 1) * 0.6
end
function ANIM.sniff(q, c)
	local t = c.t
	breathe(q, c, 1, 0.5)
	local s = max(0, sin(t * 11)) * bump(0, 0.1, 1, 1.2, t % 2.3)
	q.y -= 0.8
	q.sp, q.cp = q.sp - 8, q.cp - 8
	q.hy = sin(t * 0.75) * 42
	q.cy, q.sy = q.hy * 0.25, q.hy * 0.12
	q.hp, q.hr = 5 + s * 5, sin(t * 0.75 + 1) * 8
	q.nose, q.whisk = s * 13, s * 16
	q.frown, q.lid, q.look = 0.6, 0.4, 0.2
	q.ear = 10 + 12 * sin(t * 1.9)
	q.rx, q.ry, q.rz = 0.9, 2.2, -3.4
	q.lx, q.ly, q.lz = 0.9, 2.2, -3.4
	q.rp, q.lp, q.rc, q.lc = 34, 34, 0.35, 0.35
end
function ANIM.sleep(q, c)
	local t = c.t
	local b = sin(t * 1.05)
	q.y = -5.9 + b * 0.16
	q.z = 1.5
	q.pitch = 9
	q.sp, q.cp = -4 + b * 1.4, -9 - b * 3.4
	q.frx, q.frz, q.frp, q.flx, q.flz, q.flp = 1.5, -7.2, 32, 1.7, -6.4, 26
	q.rx, q.ry, q.rz, q.rp, q.rw = -3.8, 3.8 + b * 0.25, -6.6, 64, 58
	q.lx, q.ly, q.lz, q.lp, q.lw = -3.2, 2.8 + b * 0.25, -6.2, 58, 54
	q.hp, q.hr, q.hy = -20 + b * 4, 13, 10
	q.lid, q.look, q.brow = 1, 0, 0.5
	q.jaw = 7 + max(0, -b) * 8 -- snore on the way out
	q.whisk = max(0, -b) * 26 + sin(t * 30) * 2.5 * max(0, -b)
	q.nose = max(0, b) * 8
	q.ear = -14 + 24 * bump(0, 0.1, 0.2, 0.5, t % 6.1)
	q.hatY = max(0, b) * 0.12
end
function ANIM.startled(q, c)
	local t = c.at
	ANIM.idle(q, c)
	local j = bump(0, 0.12, 0.2, 0.5, t)
	local h = bump(0, 0.1, 0.7, 1.3, t)
	q.y += j * 1.3 - bump(0.4, 0.55, 0.6, 0.9, t) * 0.7
	q.fry, q.fly = j * 1.2, j * 1.2
	q.sp += 6 * h
	q.cp += 8 * h
	q.hp += 12 * h
	q.rx, q.ry, q.rz, q.rp, q.rc = lerp(q.rx, 1.5, h), lerp(q.ry, 9.5, h), lerp(q.rz, -4, h), lerp(q.rp, 120, h), -0.2
	q.lx, q.ly, q.lz, q.lp, q.lc = lerp(q.lx, 1.5, h), lerp(q.ly, 9, h), lerp(q.lz, -4, h), lerp(q.lp, 116, h), -0.2
	q.lid, q.brow, q.jaw = 0.3 - 0.35 * h, 1.2 * h, 2 + 20 * h
	q.ear, q.whisk, q.hatY = 38 * h, 24 * h, bump(0.02, 0.22, 0.24, 0.5, t) * 1.7
end
function ANIM.ouch(q, c)
	local t = c.at
	ANIM.idle(q, c)
	local k = bump(0, 0.08, 0.2, 0.5, t)
	local h = bump(0.15, 0.4, 1.1, 1.6, t)
	q.hy += -30 * k + sin(t * 17) * 6 * h
	q.hr += 20 * k
	q.hp += 10 * k
	q.jaw = 2 + 30 * k + 8 * h
	q.lid, q.brow = lerp(0.3, 1, max(k, h * 0.8)), 0.8
	q.rx, q.ry, q.rz = lerp(q.rx, -4.6, h), lerp(q.ry, 8.8, h) + sin(t * 17) * 0.3 * h, lerp(q.rz, -5.4, h)
	q.rp, q.rw, q.rc = lerp(q.rp, 130, h), lerp(q.rw, 40, h), 0.1
	q.whisk, q.ear = -30 * k + sin(t * 34) * 9 * h, 30 * k
	q.y += 0.5 * k
end
function ANIM.offer(q, c)
	local t = c.t
	ANIM.idle(q, c)
	local k = ss(0, 0.9, c.at)
	q.y -= 1.6 * k
	q.sp -= 9 * k
	q.cp -= 9 * k
	q.rx, q.ry, q.rz = lerp(q.rx, -3.2, k), lerp(q.ry, 3.2, k) + sin(t * 1.3) * 0.15, lerp(q.rz, -8.6, k)
	q.rp, q.rr, q.rw, q.rc = lerp(q.rp, 84, k), lerp(q.rr, -168, k), 10 * k, 0.22 -- palm up
	q.hp, q.hr, q.hy = 5 * k, 9 * k, q.hy * (1 - k)
	q.brow, q.lid, q.look = 0.8, 0.22, 0.8
end
function ANIM.take(q, c)
	local t = c.at
	ANIM.idle(q, c)
	local k = bump(0, 0.5, 0.65, 1.3, t)
	q.sp -= 8 * k
	q.cp -= 8 * k
	q.rx, q.ry, q.rz = lerp(q.rx, -2.6, k), lerp(q.ry, 4, k), lerp(q.rz, -8.6, k)
	q.rp, q.rc = lerp(q.rp, 78, k), t < 0.55 and lerp(0.15, -0.2, k) or 0.75 * (1 - ss(1, 1.4, t))
	q.brow = 0.35 + 0.6 * k
	q.hp += 6 * k
end
function ANIM.eat(q, c)
	local t = c.t
	breathe(q, c, 1.3, 1)
	q.hold = 2
	q.lx, q.ly, q.lz, q.lp, q.lw, q.lc = -1, 5.6, -6, 74, 20, 0.42
	local u = t % 2.6
	local m = keys({ { 0, 0 }, { 0.5, 0 }, { 1.05, 1 }, { 1.7, 1 }, { 2.3, 0 }, { 2.6, 0 } }, u) -- dip … lick
	q.rx, q.ry, q.rz = lerp(-4.6, -6, m), lerp(6.8, 7.4, m) - bump(0.1, 0.3, 0.4, 0.6, u) * 0.7, lerp(-6.4, -6, m)
	q.rp, q.rw, q.rc = lerp(84, 128, m), 48, 0.6
	q.jaw = 3 + bump(0.9, 1.1, 1.3, 1.6, u) * 20 + max(0, sin(t * 9)) * 4 * (1 - m)
	q.hp, q.hr = 2 + m * 9, sin(t * 1.2) * 7
	q.lid, q.brow, q.look = 0.3 + 0.7 * bump(1.2, 1.4, 2, 2.3, u), 1, 0.4
	q.ear, q.whisk = 12 * m + sin(t * 9) * 4, sin(t * 9) * 6 * (1 - m)
	q.roll = sin(t * 1.2) * 2.5
end
function ANIM.wave(q, c)
	local t = c.t
	ANIM.idle(q, c)
	local w = sin(t * 5)
	q.rx, q.ry, q.rz = 1.2 + w * 1.2, 13, -2
	q.rp, q.rr, q.rc = 172, w * 24, -0.05
	q.cr, q.hr = -5, -9 + w * 3
	q.brow, q.jaw, q.ear = 1, 10, 10 + w * 7
	q.hy *= 0.3
end
function ANIM.point(q, c)
	ANIM.idle(q, c)
	local t = c.t
	local y = rad(c.aimYaw)
	q.rx, q.ry, q.rz = -2.5 - sin(y) * 8.5, 9.8 + c.aimPitch * 0.1 + sin(t * 2) * 0.12, -cos(y) * 9.5
	q.rp, q.rw, q.rc = 86, c.aimYaw, 0.3
	q.cy = c.aimYaw * 0.3
	q.hy, q.jaw, q.brow = c.aimYaw * 0.8, 6, 0.4
end
function ANIM.angry(q, c)
	local t = c.t
	breathe(q, c, 4, 1.7)
	local st = bump(0, 0.25, 0.4, 0.55, t % 1.9)
	q.y -= 1.1
	q.sp, q.cp = q.sp - 7, q.cp - 6
	q.fry = st * 2.2
	q.x, q.roll = -st * 0.6, -st * 4
	q.rx, q.ry, q.rz, q.rp, q.rc = 1.4, 4, -4.4 + sin(t * 4) * 0.5, 40, 0.95
	q.lx, q.ly, q.lz, q.lp, q.lc = 1.4, 4, -4.4 - sin(t * 4) * 0.5, 40, 0.95
	q.hp, q.hr, q.hy = 5, sin(t * 2.2) * 5, sin(t * 1.3) * 10
	q.frown, q.brow, q.lid, q.jaw = 1, 0, 0.3, 9 + sin(t * 4) * 4
	q.ear, q.whisk = -30, 14 + sin(t * 21) * 3
	q.nose = sin(t * 4) * 5
end
function ANIM.roar(q, c)
	local t = c.at
	ANIM.angry(q, c)
	local a, r = bump(0, 0.5, 0.6, 0.85, t), bump(0.7, 0.95, 2.1, 2.7, t)
	local sh = sin(t * 43) * r
	q.sp += -7 * a + 9 * r
	q.cp += -9 * a + 14 * r + sh * 0.5
	q.hp = lerp(q.hp, -18 * a + 24 * r, max(a, r)) + sh
	q.jaw = lerp(q.jaw, 42, r) + sh
	q.rx, q.ry, q.rz = lerp(q.rx, 5.4, r), lerp(q.ry, 6.6, r) + sh * 0.1, lerp(q.rz, -1, r)
	q.lx, q.ly, q.lz = lerp(q.lx, 5.4, r), lerp(q.ly, 6.6, r) - sh * 0.1, lerp(q.lz, -1, r)
	q.rr, q.lr = 40 * r, 40 * r
	q.hatY = r * (0.5 + 0.3 * abs(sin(t * 20)))
	q.whisk = 32 * r + sh * 5
	q.lid = lerp(q.lid, 0.6, r)
end
function ANIM.slam(q, c)
	local t = c.at
	ANIM.angry(q, c)
	local a, d = bump(0, 0.62, 0.72, 0.95, t), bump(0.78, 0.95, 1.2, 1.85, t)
	q.y += 1.2 * a - 2.1 * d
	q.sp += 9 * a - 17 * d
	q.cp += 13 * a - 20 * d
	for _, n in { "r", "l" } do
		q[n .. "x"] = lerp(lerp(q[n .. "x"], -1.8, a), -2.6, d)
		q[n .. "y"] = lerp(lerp(q[n .. "y"], 17, a), 3.2, d)
		q[n .. "z"] = lerp(lerp(q[n .. "z"], 1.5, a), -9.5, d)
		q[n .. "p"] = lerp(lerp(q[n .. "p"], 200, a), 62, d)
		q[n .. "c"] = 1
	end
	q.hp = 16 * a + 4 * d
	q.jaw = 26 * a + 14 * d
	q.fry, q.hatY = 0, bump(0.93, 1.08, 1.1, 1.35, t) * 1.3
	q.frx, q.flx = 1 * d, 1 * d
end
function ANIM.throw(q, c)
	local t = c.at
	ANIM.idle(q, c)
	local a, r = bump(0, 0.6, 0.7, 0.92, t), bump(0.75, 0.98, 1.15, 1.7, t)
	q.yaw, q.cy = -14 * a + 10 * r, -30 * a + 26 * r
	q.sp += 5 * a - 9 * r
	q.rx = lerp(lerp(q.rx, 2.4, a), -3.4, r)
	q.ry = lerp(lerp(q.ry, 14, a), 7, r)
	q.rz = lerp(lerp(q.rz, 5.4, a), -9.6, r)
	q.rp = lerp(lerp(q.rp, 190, a), 70, r)
	q.rc = r > 0.5 and -0.1 or 0.85 * max(a, 0.2)
	q.lx, q.ly, q.lz = lerp(q.lx, 1, a), lerp(q.ly, 8, a), lerp(q.lz, -7.4, a)
	q.hold = 0
	q.hy = 26 * a - 18 * r
	q.frown, q.brow, q.jaw = max(a, r), 0, 4 + 16 * r
	q.flz, q.fly = -1.7 * max(a, r), 1.3 * bump(0.1, 0.4, 0.5, 0.75, t)
end
function ANIM.hurt(q, c)
	local t = c.at
	ANIM.idle(q, c)
	local h = bump(0, 0.08, 0.16, 0.7, t)
	q.cp += 13 * h
	q.cy += 14 * h
	q.hp += 9 * h
	q.hr += -17 * h
	q.z += 0.9 * h
	q.lid, q.jaw, q.brow = lerp(0.3, 1, h), 2 + 22 * h, 0.9
	q.ear, q.hatY = 28 * h, 0.8 * h
end
function ANIM.fall(q, c)
	local t = c.t
	local w = t * 8
	q.pitch, q.roll = 16 + sin(t * 2) * 6, sin(t * 2.6) * 11
	q.rx, q.ry, q.rz, q.rp = 4 + cos(w) * 1.5, 10 + sin(w) * 4.5, cos(w) * 5, 140
	q.lx, q.ly, q.lz, q.lp = 4 + cos(w) * 1.5, 10 - sin(w) * 4.5, -cos(w) * 5, 140
	q.rc, q.lc = -0.25, -0.25
	q.fry, q.frz, q.fly, q.flz = 2.4 + sin(w * 0.7), -3 + cos(w * 0.7) * 2, 2.4 - sin(w * 0.7), -3 - cos(w * 0.7) * 2
	q.hp, q.jaw, q.lid, q.brow = 14, 36, -0.1, 1.2
	q.ear, q.whisk, q.hatY = 50 + sin(w * 2) * 8, 34, 1.9
end
function ANIM.stuck(q, c)
	local t = c.t
	ANIM.sad(q, c)
	local tug = bump(1, 1.5, 1.7, 2.1, t % 4)
	q.y += tug * 1.2
	q.hp = -8 + tug * 14
	q.look, q.frown = 0.8, tug
	q.rx, q.ry, q.rz, q.rp, q.rw = 2.6, 4.4 - tug, -4.8, 60, -20
	q.lx, q.ly, q.lz, q.lp, q.lw = 2.6, 4.4 - tug, -4.8, 60, -20
	q.roll = sin(t * 2.4) * 3 * tug
	q.nose = 0
end
function ANIM.bow(q, c)
	local t = c.at
	ANIM.idle(q, c)
	local k = bump(0.2, 1, 1.7, 2.5, t)
	q.sp -= 15 * k
	q.cp -= 17 * k
	q.hp = -20 * k
	q.look = 1 - k
	q.hold = 0
	q.lx, q.ly, q.lz, q.lp, q.lw, q.lc = lerp(q.lx, -3.2, k), lerp(q.ly, 4.2, k), lerp(q.lz, -5.8, k), 72, 60, 0.3
	-- lifts the ridiculous little hat with two fingers
	q.rx, q.ry, q.rz = lerp(q.rx, -4, k), lerp(q.ry, 13.2, k), lerp(q.rz, -5.6, k)
	q.rp, q.rw, q.rc = lerp(q.rp, 150, k), 30 * k, 0.5
	q.hatY = bump(0.75, 1.1, 1.7, 2.1, t) * 1.2
	q.lid, q.brow = 0.3 + 0.6 * k, 0.8
end
function ANIM.down(q, c)
	ANIM.sleep(q, c)
	q.jaw, q.whisk, q.lid = 5 + sin(c.t * 2) * 2, -14, 0.8
	q.hp -= 6
	q.brow, q.hatY = 1.1, 0
	q.hr = 20
end
local LEN = { startled = 1.3, ouch = 1.6, take = 1.4, roar = 2.8, slam = 1.9, throw = 1.8, hurt = 0.7, bow = 2.6 }
local NEXT = { roar = "angry", slam = "angry" }
local FADE = { startled = 0.08, ouch = 0.06, hurt = 0.06, slam = 0.15, roar = 0.2, sleep = 1.2, sit = 0.8, fall = 0.2, block = 0.5, idle = 0.6, sad = 0.9 }
local HOLD = { [0] = "none", "cup", "jam" }

return function(rig, s, t, dt)
	dt = min(dt, 0.1)
	local mem, P = rig.mem, {}
	local name, at = s.anim, s.animT
	if LEN[name] and at > LEN[name] then name = NEXT[name] or "idle" end
	if not ANIM[name] then name = "idle" end
	mem.ph = ((mem.ph or 0) + dt * max(s.speed, 1.5) / 9.4) % 1
	local headPos = mem.headPos or V3(0, 18.4, -6)
	local ay, ap = B.gaze(s, headPos, s.aim or s.lookAt, rad(80), rad(40), rig.scale)
	local c = { t = t, at = at, ph = mem.ph, seed = s.seed, aimYaw = math.deg(ay), aimPitch = math.deg(ap) }
	local q = defaults()
	ANIM[name](q, c)
	local want = s.attr("Hold") or HOLD[q.hold] or "none"
	if mem.hold ~= want and (mem.holdT or 0) <= 0 then
		if mem.hold ~= nil or not rig.look.groups or rig.look.groups.hold ~= want then rig:showGroup("hold", want) end
		mem.hold = want
		mem.holdT = 0.3
	end
	mem.holdT = max(0, (mem.holdT or 0) - dt)
	q.hold = nil
	B.mix(mem, name, q, FADE[name] or 0.4, dt)
	local mood = s.mood
	if mood == "sad" then q.brow = max(q.brow, 1) q.ear -= 12 elseif mood == "happy" then q.brow = max(q.brow, 0.8) q.ear += 10 elseif mood == "angry" then q.frown = max(q.frown, 0.9) end
	local turn = B.motion(mem, s, dt)
	-- body
	P.Hips = CFrame.new(q.x, q.y, q.z) * A(rad(q.pitch), rad(q.yaw), rad(q.roll))
	P.Spine = A(rad(q.sp), rad(q.sy), rad(q.sr))
	P.Chest = A(rad(q.cp), rad(q.cy), rad(q.cr))
	-- gaze
	local ly, lp, ok = B.gaze(s, headPos, s.lookAt, rad(72), rad(38), rig.scale)
	local lw = (s.lookAt and ok) and q.look or 0
	local gy, gp = B.spring(mem, "gy", ly * lw, 44, 10, dt), B.spring(mem, "gp", lp * lw, 44, 10, dt)
	P.Neck = A(gp * 0.25, gy * 0.3, 0)
	local free = 1 - 0.7 * lw
	B.setRot(rig, P, "Head", A(0, rad(q.hy) * free + gy + rad(q.yaw + q.cy) * 0.35, 0) * A(rad(q.hp) * (1 - 0.4 * lw) + gp + rad(q.pitch) * 0.6, 0, rad(q.hr)))
	mem.headPos = B.fk(rig, P, "Head").Position
	P.Jaw = A(-rad(max(0, q.jaw)), 0, 0)
	-- face
	local lid = math.clamp(max(q.lid, B.blink(t, s.seed, 4.6)), -0.15, 1)
	local lr = A(rad(62) * lid, 0, 0) -- lids hinge forward over the ball
	P.LidR, P.LidL = lr:Inverse(), lr:Inverse()
	local ex = math.clamp(ly * lw - gy + (lw < 0.3 and B.wander(t * 0.8, s.seed + 2) * 0.22 or 0), -0.42, 0.42)
	local ey = math.clamp(lp * lw - gp, -0.3, 0.3)
	P.EyeR = A(ey, ex, 0)
	P.EyeL = P.EyeR
	-- brow: sorrow lifts the inner ends, a frown presses them down
	local up, fr = q.brow, q.frown
	P.BrowR = CFrame.new(0, up * 0.16 - fr * 0.3, -fr * 0.06) * A(0, 0, rad(-13 * up + 24 * fr))
	P.BrowL = B.mirror(P.BrowR)
	P.Nose = A(rad(q.nose), 0, rad(q.nose * 0.3))
	local he = B.spring(mem, "ear", q.ear, 90, 9, dt)
	P.EarR = A(0, 0, rad(he)) * A(0, rad(-he * 0.3), 0)
	P.EarL = B.mirror(P.EarR)
	local wk = B.spring(mem, "whisk", q.whisk + math.deg(gy) * 0.2, 160, 11, dt)
	P.WhiskR = A(0, rad(-wk * 0.35), rad(wk * 0.55))
	P.WhiskL = B.mirror(P.WhiskR)
	local hat, hv = B.spring(mem, "hat", q.hatY, 120, 11, dt)
	P.Hat = CFrame.new(0, hat, 0) * A(0, 0, rad(hv * 1.3))
	-- cloth, beard and jar lag behind
	local lean = rad(q.sp + q.cp + q.pitch)
	local bl = B.spring(mem, "beard", V3(rad(q.hp + q.jaw * 0.5) + lean * 0.4, 0, rad(q.hr) + turn * 0.3), 60, 7, dt)
	P.Beard = A(-bl.X * 0.9, 0, -bl.Z * 0.9)
	local vx = V3(q.sp + q.cp + q.pitch, q.cy, q.roll + q.cr)
	local sl, sv = B.spring(mem, "scarf", vx, 34, 5, dt)
	P.Scarf = A(math.clamp(-lean + rad(-sv.X * 0.12), -0.15, 1), 0, rad(-sl.Z - sv.Y * 0.12) - turn * 0.2)
	local dl, dv = B.spring(mem, "dangle", V3(q.pitch, q.x * 4, q.roll), 45, 3.2, dt)
	P.Dangle = A(rad(-dl.X - dv.X * 0.3), 0, rad(-dl.Z - dv.Y * 0.25))
	-- legs
	for _, n in { "R", "L" } do
		local sx, k = n == "R" and 1 or -1, n == "R" and "fr" or "fl"
		local target = V3((3.3 + q[k .. "x"]) * sx, 1.7 + q[k .. "y"], 0.6 + q[k .. "z"])
		B.ik(rig, P, "Hip" .. n, "Knee" .. n, "Foot" .. n, target, V3(0.4 * sx, 0.2, -1))
		B.setRot(rig, P, "Foot" .. n, A(rad(q[k .. "p"]), rad(-8 * sx), 0))
	end
	-- arms: wrists are placed relative to the chest so that they ride on the breath
	local chest = B.fk(rig, P, "Chest") * CFrame.new(-rig.d.bones.Chest.pos)
	for _, n in { "R", "L" } do
		local sx, k = n == "R" and 1 or -1, n == "R" and "r" or "l"
		local target = chest * V3((7.6 + q[k .. "x"]) * sx, 6 + q[k .. "y"], -1.2 + q[k .. "z"])
		if name == "slam" then target = V3(target.X, max(target.Y, 2.6), target.Z) end -- fists stop at the ground, not under it
		B.ik(rig, P, "Shoulder" .. n, "Elbow" .. n, "Hand" .. n, target, B.rotOf(chest) * V3(0.95 * sx, -0.45, 0.8))
		B.setRot(rig, P, "Hand" .. n, B.rotOf(chest) * A(0, rad(q[k .. "w"] * sx), 0) * A(rad(q[k .. "p"]), 0, 0) * A(0, 0, rad(q[k .. "r"] * sx)))
		local cu = q[k .. "c"]
		P["Fingers" .. n] = A(0, 0, -rad(62 * cu) * sx)
		P["Tips" .. n] = A(0, 0, -rad(78 * cu + 6) * sx)
		P["Thumb" .. n] = A(rad(-14 * cu), 0, -rad(28 * cu) * sx)
	end
	B.apply(rig, P)
end
