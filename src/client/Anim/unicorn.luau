--!nonstrict
-- THE UNICORN, 5.6 studs at the shoulder, horn tip 11.6. Owner: creatures. Moves like a red deer: light, abrupt, always one thought from leaving.
-- Anim names (seconds):
--   graze(loop: head down, tearing, looks up now and then) idle = alert(loop: tall, ears working, weight ready; watches LookAt) walk(loop, best 3–8) approach(loop, best ≤ 5: neck low and long, a step, a stop, a sniff)
--   startle(0.55 → alert: all four feet leave the ground) bolt = run(loop, bounding gallop, best 18–32) paw(loop: stamps, horn down: last warning) rear(2.1 → alert: front hooves strike at 0.7–1.3)
--   charge(loop, run with the horn level) bow(loop: one knee, horn to the ground; 1.4 s to get there) touch(loop: muzzle in your hand, eyes shut) sleep(loop, lying, head on its flank) rise(1.8 → alert, after sleep)
--   snared(loop: right hind leg caught, pulls, stands shaking; Look.groups {hurt="on"} shows the wire) limp(loop, walking hurt) hurt(0.6 → alert) down(loop, lying, breathing hard)
-- Attributes: LookAt, Trust 0..1 (0 = ears back, light low, stands further back on its heels · 1 = ears forward, bright), Glow (0..1.3 overrides the light), GlowColor "#hex".
-- Mount bones: Horn (tip = Horn * (0,2.8,-1.4)), Head, Jaw (muzzle), Chest, HCanR (snare).
local B = require("./_beast")
local V3, A, CF = Vector3.new, CFrame.Angles, CFrame.new
local sin, cos, rad, min, max, pi, abs, floor = math.sin, math.cos, math.rad, math.min, math.max, math.pi, math.abs, math.floor
local ss, keys, bump, lerp = B.ss, B.keys, B.bump, B.lerp
local function defaults()
	return {
		x = 0, y = 0, z = 0, pitch = 0, yaw = 0, roll = 0, cp = 0, cy = 0, cr = 0, hip = 0, hyaw = 0, hroll = 0,
		-- neck pitch per length (− = down/forward), total yaw; head angle in the world (− = nose down)
		n1 = 0, n2 = 0, n3 = 0, ny = 0, hp = 0, hy = 0, hr = 0, jaw = 0, lid = 0.05, look = 1,
		-- ears: e = turn (0 out, + forward, − back), each may differ
		er = 0.4, el = 0.4, t1 = 0, t2 = 0, ts = 0, glow = 0.55, wind = 0,
		-- feet: offsets from rest, p = hoof tip (− toe down), c = cannon/knee freedom for hind legs
		frx = 0, fry = 0, frz = 0, frp = 0, flx = 0, fly = 0, flz = 0, flp = 0, hrx = 0, hry = 0, hrz = 0, hrp = 0, hrc = 0, hlx = 0, hly = 0, hlz = 0, hlp = 0, hlc = 0,
		lie = 0, curl = 0, -- curl: neck laid round to the left flank, along the ground
	}
end
local ANIM = {}
local function breathe(q, t, r, d)
	local b = sin(t * r)
	q.y += b * 0.025 * d
	q.cp += b * 0.6 * d
	q.n1 -= b * 0.9 * d
	return b
end
local function ears(q, t, seed) -- each ear has its own opinion
	for i, n in { "er", "el" } do
		local k = floor(t * 0.8 + i * 0.5)
		local e = ss(0, 0.14, (t * 0.8 + i * 0.5) % 1)
		q[n] = lerp(B.hash(k - 1 + seed + i * 7), B.hash(k + seed + i * 7), e) * 1.3 - 0.35
	end
end
function ANIM.idle(q, c)
	local t = c.t
	local b = breathe(q, t, 1.5, 1)
	q.y -= 0.03
	q.n1, q.n2, q.n3 = 3 + q.n1, 2, 1
	q.x = sin(t * 0.3) * 0.05
	q.hyaw = sin(t * 0.3) * 1.5
	q.hy = B.wander(t * 0.5, c.seed) * 26
	q.ny = q.hy * 0.5
	q.hp = 2 + B.wander(t * 0.4, c.seed + 3) * 4
	ears(q, t, c.seed)
	local flick = bump(0, 0.08, 0.12, 0.5, t % 5.3)
	q.ts = sin(t * 1.1) * 5 + flick * 34
	q.t1 = 4 + flick * 14
	q.glow = 0.55 + 0.08 * b
	-- shifts a hind foot, and the skin over the shoulder shivers
	local f = bump(3.1, 3.4, 3.6, 3.9, t % 9)
	q.hly, q.hlz, q.hlp = f * 0.25, f * 0.1, -f * 26
	q.cr = sin(t * 60) * 0.5 * bump(0, 0.05, 0.25, 0.4, (t + 2) % 7)
end
ANIM.alert = ANIM.idle
function ANIM.graze(q, c)
	local t = c.t
	ANIM.idle(q, c)
	local u = t % 14
	local up = bump(8.6, 9.3, 11.6, 12.6, u) -- there: what was that?
	local d = 1 - up
	local tear = max(0, sin(t * 5.2)) * d
	q.look = up
	q.pitch = -14 * d
	q.y -= 0.62 * d
	q.n1, q.n2, q.n3 = lerp(q.n1, -58, d), lerp(q.n2, -20, d), lerp(q.n3, -4, d)
	q.hp = lerp(q.hp, -24 - tear * 6, d)
	q.hy = lerp(q.hy, sin(t * 0.7) * 9 + tear * 4, d)
	q.ny = lerp(q.ny, sin(t * 0.33) * 16, d)
	q.jaw = (5 + 6 * sin(t * 10.4)) * d + up * 3 * max(0, sin(t * 9))
	q.frz, q.flz = -1.25 * d, 0.5 * d
	q.frx, q.flx = 0.2 * d, 0.2 * d
	q.er, q.el = lerp(1, q.er * 0.6, d), lerp(1, q.el * 0.6, d)
	q.glow = 0.62
end
-- gait helper. off = phase per foot (hr, fr, hl, fl)
local function gait(q, ph, duty, stride, lift, off, k)
	k = k or 1
	for i, n in { "hr", "fr", "hl", "fl" } do
		local f, u, sw = B.step(ph + off[i], duty)
		q[n .. "z"] = -f * stride * k
		q[n .. "y"] = u * lift * k
		q[n .. "p"] = (sw and lerp(-62, 8, ss(0.1, 0.95, f + 0.5)) or lerp(0, -30, ss(0.2, 0.5, -f))) * k
	end
end
function ANIM.walk(q, c)
	local w = c.ph * 2 * pi
	ANIM.idle(q, c)
	gait(q, c.ph, 0.62, 2.7, 0.62, { 0, 0.25, 0.5, 0.75 })
	q.hly += 0
	q.y = -0.08 + 0.05 * sin(w * 2 + 0.5)
	q.pitch = sin(w * 2) * 0.8
	q.hroll, q.cr = sin(w) * 3, -sin(w - 1.57) * 3
	q.hyaw, q.cy = cos(w) * 3, -cos(w - 1.57) * 2.5
	q.n1, q.n2, q.n3 = -5 + sin(w * 2 - 0.6) * 3.4, -2 + sin(w * 2 - 1.1) * 2, 0
	q.hp = -2 + sin(w * 2 - 0.2) * 2.5
	q.ts = sin(w - 0.8) * 12
end
function ANIM.approach(q, c)
	local t = c.t
	ANIM.walk(q, c)
	local v = ss(0.4, 1.6, c.speed) -- when it stops to think, the forefoot stays in the air
	local w = c.ph * 2 * pi
	for _, n in { "hr", "fr", "hl", "fl" } do
		q[n .. "z"] *= v
		q[n .. "y"] *= v
		q[n .. "p"] *= v
	end
	q.fry += 0.75 * (1 - v)
	q.frz -= 0.35 * (1 - v)
	q.frp = lerp(-58, q.frp, v)
	q.z = 0.16 * (1 - v)
	q.n1, q.n2, q.n3 = -27 + sin(w * 2) * 2 * v, -14, -4
	local sn = max(0, sin(t * 0.9)) ^ 2 * sin(t * 15)
	q.hp = 6 + sn * 3
	q.hy, q.ny = B.wander(t * 0.7, c.seed) * 10, 0
	q.hr = B.wander(t * 0.45, c.seed + 2) * 9
	q.er, q.el = 1.05, 1.0 - 0.7 * bump(0, 0.1, 0.6, 0.8, t % 3.1)
	q.jaw = 1 + max(0, sn) * 3
	q.ts = sin(t * 1.4) * 4
	q.glow = 0.75 + 0.12 * sin(t * 1.5)
end
function ANIM.run(q, c)
	local p = c.ph
	local w = p * 2 * pi
	-- rotary gallop: hind pair, a stretched flight, fore pair, a gathered one
	gait(q, p, 0.3, 5.2, 1.5, { 0, 0.52, 0.92, 0.42 })
	local gather = cos(w - 5.6) -- + = legs together under it
	q.y = 0.28 + 0.5 * sin(w * 2 - 0.5) * 0.6
	q.pitch = sin(w - 0.4) * 6
	q.cp = -gather * 6
	q.hip = -gather * 13
	q.n1, q.n2, q.n3 = -17 - sin(w - 0.4) * 7, -7 - sin(w - 0.8) * 3, 2
	q.hp = -4 + sin(w - 0.7) * 3
	q.hy, q.ny = 0, 0
	q.er, q.el = -0.9, -0.9
	q.t1, q.t2 = 36 + sin(w) * 10, 14 + sin(w - 1) * 12
	q.wind = 1
	q.look = 0.25
	q.jaw = 4
	q.glow = 0.4
	-- hocks fold high in the air
	q.hrc, q.hlc = q.hry * 8, q.hly * 8
end
ANIM.bolt = ANIM.run
function ANIM.charge(q, c)
	ANIM.run(q, c)
	q.n1, q.n2, q.n3 = q.n1 - 12, -16, -12
	q.hp = -58
	q.glow = 1.2
end
function ANIM.startle(q, c)
	local t = c.at
	local j = bump(0, 0.12, 0.2, 0.36, t)
	local l = bump(0.28, 0.38, 0.42, 0.55, t)
	ANIM.idle(q, c)
	q.y = 1.05 * j - 0.45 * l
	q.z = 0.55 * ss(0, 0.3, t)
	for _, n in { "hr", "fr", "hl", "fl" } do
		q[n .. "y"] = 1.15 * j
		q[n .. "x"] = 0.2 * j + 0.3 * l
		q[n .. "p"] = -34 * j
		q[n .. "z"] = q.z * (n == "hr" and 1.2 or 0.9)
	end
	q.n1, q.n2, q.n3 = 12 * (j + l), 6, 4
	q.hp, q.hy, q.ny = 12, 0, 0
	q.er, q.el = 1.15, 1.15
	q.ts, q.t1 = 0, 40
	q.lid = -0.05
	q.glow = 0.25
end
function ANIM.paw(q, c)
	local t = c.t
	ANIM.idle(q, c)
	local u = (t * 1.15) % 1
	local up, back = bump(0, 0.22, 0.3, 0.42, u), ss(0.4, 0.62, u) * (1 - ss(0.8, 1, u))
	q.fry = 0.95 * up
	q.frz = -0.75 * up + 0.85 * back
	q.frp = -64 * up - 25 * back
	q.pitch = -4
	q.y = -0.14 - 0.04 * back
	q.n1, q.n2, q.n3 = -22 + 4 * up, -20, -16
	q.hp = -52 + sin(t * 1.9) * 5
	q.hy, q.ny = sin(t * 1.3) * 8, 0
	q.er, q.el = -1, -1
	q.ts = sin(t * 6) * 26
	q.t1 = 20
	q.look = 0.6
	q.glow = 0.95 + 0.2 * sin(t * 7.2)
end
function ANIM.rear(q, c)
	local t = c.at
	ANIM.idle(q, c)
	local dip = bump(0, 0.16, 0.2, 0.4, t)
	local k = bump(0.14, 0.62, 1.25, 1.95, t)
	q.pitch = -5 * dip + 46 * k
	q.y = -0.4 * dip + 0.95 * k - 0.35 * bump(1.75, 1.92, 1.95, 2.1, t)
	q.z = 0.95 * k
	q.hip = -6 * k
	q.cp = 7 * k
	q.n1, q.n2, q.n3 = -12 * k, -9 * k, -4 * k
	q.hp = -14 * k + 6
	q.hy, q.ny = sin(t * 6) * 8 * k, 0
	local a = t * 11
	q.fry, q.fly = k * (4.3 + sin(a) * 0.9), k * (3.9 - sin(a) * 0.9)
	q.frz, q.flz = k * (0.55 - cos(a) * 0.8), k * (0.75 + cos(a) * 0.8)
	q.frp, q.flp = -60 * k, -72 * k
	q.hrz, q.hlz = 0.25 * k, -0.35 * k
	q.hrx, q.hlx = 0.18 * k, 0.18 * k
	q.er, q.el = -0.9, -0.9
	q.t1, q.t2 = 34 * k, 10 * k
	q.jaw = 16 * k
	q.look = 1 - 0.6 * k
	q.glow = 0.5 + 0.8 * k
end
function ANIM.bow(q, c)
	local k = keys({ { 0, 0 }, { 1.4, 1 } }, c.at)
	local t = c.t
	ANIM.idle(q, c)
	q.look = 0.2 * (1 - k)
	q.y = lerp(q.y, -1.15, k)
	q.pitch = -19 * k
	q.z = 0.3 * k
	q.flz, q.fly, q.flp = 0.95 * k, 0.2 * k, -86 * k -- one knee under it
	q.frz, q.frp = -1.75 * k, 22 * k
	q.hrz, q.hlz = 0.3 * k, -0.15 * k
	q.n1, q.n2, q.n3 = lerp(q.n1, -21, k), lerp(q.n2, -17, k), lerp(q.n3, -15, k)
	q.hp = lerp(q.hp, -62 + sin(t * 1.5) * 1.5, k)
	q.hy, q.ny = q.hy * (1 - k), q.ny * (1 - k)
	q.er, q.el = lerp(q.er, 0.2, k), lerp(q.el, 0.2, k)
	q.lid = lerp(0.05, 0.75, ss(0.6, 1, k))
	q.t1 = 4
	q.glow = 0.6 + 0.6 * k + 0.08 * sin(t * 1.5) * k
end
function ANIM.touch(q, c)
	local t = c.t
	local k = ss(0, 1.1, c.at)
	ANIM.idle(q, c)
	local b = sin(t * 1.1)
	q.look = 0.15
	q.n1, q.n2, q.n3 = lerp(q.n1, -24 + b, k), lerp(q.n2, -13, k), lerp(q.n3, -8, k)
	q.hp = lerp(q.hp, -14 + b * 3, k)
	q.hy, q.ny = sin(t * 0.6) * 4, 0
	q.hr = sin(t * 0.55) * 5 * k
	q.lid = lerp(0.05, 0.92, ss(0.5, 1, k)) - 0.4 * bump(0, 0.6, 0.9, 1.6, (t + 1) % 8)
	q.er, q.el = 0.3 + b * 0.1, 0.15
	q.frz = -0.3 * k
	q.glow = 0.9 + 0.18 * b
end
local function lying(q, k) -- body on the ground, legs folded
	q.lie = k
	q.y = lerp(q.y, -3.72, k)
	q.roll = 6 * k
	q.frx, q.fry, q.frz, q.frp = -0.1 * k, 0.0, 0.62 * k, -95 * k
	q.flx, q.fly, q.flz, q.flp = 0.12 * k, 0.0, -0.5 * k, -80 * k
	q.hrx, q.hry, q.hrz, q.hrp = 0.45 * k, 0.05 * k, -1.35 * k, -20 * k
	q.hlx, q.hly, q.hlz, q.hlp = 0.1 * k, 0.05 * k, -1.1 * k, -20 * k
end
function ANIM.sleep(q, c)
	local t = c.t
	local b = breathe(q, t, 0.85, 1.8)
	lying(q, 1)
	q.look = 0
	q.curl = 1 -- nose back along its own flank
	q.hp, q.hy, q.hr = -26 + b * 1.4, 0, -12
	q.lid = 1
	q.er, q.el = -0.5, -0.4 + 0.9 * bump(0, 0.06, 0.12, 0.3, t % 4.7)
	q.t1, q.t2, q.ts = 12, -6, 20
	q.glow = 0.3 + 0.16 * b
end
function ANIM.down(q, c)
	local t = c.t
	local b = breathe(q, t, 3.6, 2)
	lying(q, 1)
	q.look = 0.6
	q.n1, q.n2, q.n3 = -26, -8, 2
	q.hp, q.hy = -10 + b * 3, sin(t * 0.7) * 10
	q.lid = 0.45
	q.jaw = 5 + b * 3
	q.er, q.el = -0.7, -0.8
	q.ts = 10
	q.glow = 0.18 + 0.12 * max(0, sin(t * 2.1))
end
function ANIM.rise(q, c)
	local t = c.at
	ANIM.idle(q, c)
	-- hind end first, like every deer
	local a, b = ss(0.2, 0.85, t), ss(0.75, 1.5, t)
	local y0, n = q.y, q.n1
	lying(q, 1 - b)
	q.y = lerp(-3.72, y0, a * 0.45 + b * 0.55)
	q.pitch = -24 * a * (1 - b)
	q.lie = 1 - a
	q.hrz *= 1 - a
	q.hlz *= 1 - a
	q.roll = 6 * (1 - a)
	q.n1 = lerp(-20, n, b)
	q.look = b
	q.er, q.el = 0.9, 0.9
	q.ts = sin(t * 9) * 20 * (1 - ss(1.2, 1.8, t))
end
function ANIM.snared(q, c)
	local t = c.t
	ANIM.idle(q, c)
	local u = t % 4.6
	local pull = bump(0, 0.35, 0.8, 1.15, u) + bump(1.25, 1.5, 1.75, 2.1, u) * 0.8
	local sh = sin(t * 31) * (0.5 + 0.5 * (1 - pull))
	q.z = -0.75 * pull
	q.y = -0.18 * pull + sh * 0.008
	q.pitch = 5 * pull
	q.hrz, q.hry, q.hrp = 0.75, 0.32 * (1 - pull * 0.4), -46 -- the caught leg stays where it is
	q.frz, q.flz, q.hlz = 0.2 * pull, -0.25 * pull, 0.3 * pull
	q.n1, q.n2, q.n3 = 8 * pull - 7, 4 * pull - 3, 2
	q.hp = 10 * pull - 8
	q.hy = 60 * bump(2.3, 2.7, 3.8, 4.3, u) -- looks round at it
	q.ny = q.hy * 1.1
	q.look = 0.5 * (1 - bump(2.3, 2.7, 3.8, 4.3, u))
	q.er, q.el = -0.8, -0.6
	q.jaw = 9 * pull
	q.cr = sh * 0.5
	q.ts = sin(t * 5) * 16
	q.glow = 0.22 + 0.1 * sin(t * 13) * pull
end
function ANIM.limp(q, c)
	local w = c.ph * 2 * pi
	ANIM.walk(q, c)
	q.hry = 0.45 + 0.2 * sin(w)
	q.hrz *= 0.45
	q.hrp = -52
	q.y += -0.1 + 0.16 * sin(w + 0.4)
	q.hroll = 5 * sin(w + 0.4)
	q.n1 += -8 + sin(w) * 7
	q.hp -= 8
	q.er, q.el = -0.7, -0.7
	q.glow = 0.25
end
function ANIM.hurt(q, c)
	local k = bump(0, 0.07, 0.18, 0.6, c.at)
	ANIM.idle(q, c)
	q.x, q.z, q.y = 0.35 * k, 0.45 * k, -0.35 * k
	q.roll, q.cy = -7 * k, 9 * k
	q.n1, q.n2, q.n3 = 14 * k, 10 * k, 6 * k
	q.hp, q.hr, q.hy = 26 * k, 18 * k, -20 * k
	q.jaw, q.lid = 20 * k, 0.7 * k
	q.er, q.el = -1, -1
	q.frx, q.flx = 0.2 * k, 0.3 * k
	q.glow = 0.55 - 0.5 * k
end
local LEN = { startle = 0.55, rear = 2.1, rise = 1.8, hurt = 0.6 }
local FADE = { startle = 0.05, bolt = 0.18, run = 0.18, charge = 0.3, rear = 0.1, hurt = 0.05, graze = 0.9, alert = 0.28, idle = 0.28, approach = 0.6, sleep = 1.6, down = 0.7, touch = 0.5, bow = 0.25, walk = 0.35, rise = 0.1 }
local RUN = { run = 1, bolt = 1, charge = 1 }
local COLD, HOT = { 0.36, 0.42, 0.56 }, { 0.83, 0.92, 1 }

return function(rig, s, t, dt)
	dt = min(dt, 0.1)
	local mem, P = rig.mem, {}
	local size = rig.scale or 1
	local name, at = s.anim, s.animT
	if LEN[name] and at > LEN[name] then name = "alert" end
	if not ANIM[name] then name = "alert" end
	local v = s.speed / size
	mem.ph = ((mem.ph or 0) + dt * max(v, name == "approach" and 0 or RUN[name] and 6 or 1.2) / (RUN[name] and 16 or 4.3)) % 1
	local q = defaults()
	ANIM[name](q, { t = t + s.seed * 1.3, at = at, ph = mem.ph, seed = s.seed, speed = v })
	B.mix(mem, name, q, FADE[name] or 0.35, dt)
	local trust = s.attr("Trust")
	local turn = B.motion(mem, s, dt)
	P.Barrel = CF(q.x, q.y + 0.6 * q.lie, q.z) * A(rad(q.pitch), rad(q.yaw), rad(q.roll) + turn * (RUN[name] and 0.12 or 0.02))
	P.Chest = A(rad(q.cp), rad(q.cy) + turn * 0.05, rad(q.cr))
	P.Hips = A(rad(q.hip), rad(q.hyaw) - turn * 0.06, rad(q.hroll))
	-- neck and gaze: the eyes arrive first, then the head, then the neck
	local from = mem.headPos or V3(0, 8.4, -3.3)
	local ly, lp, ok = B.gaze(s, from, s.lookAt, rad(120), rad(45), size)
	local lw = (s.lookAt and ok) and q.look or 0
	local gy, gp = B.spring(mem, "gy", ly * lw, 95, 14, dt), B.spring(mem, "gp", lp * lw, 95, 14, dt)
	local ny = rad(q.ny) * (1 - lw) + gy * 0.6 + turn * 0.12
	for i, n in { "n1", "n2", "n3" } do
		P["Neck" .. i] = A(rad(q[n]) + gp * 0.12, 0, 0) * A(0, ny * (i == 1 and 0.38 or 0.31), 0)
	end
	if q.curl > 0 then
		for i, a in { { 62, -34 + 2 * sin(t * 0.85) }, { 122, -58 }, { 160, -84 } } do B.setRot(rig, P, "Neck" .. i, A(0, rad(a[1]), 0) * A(rad(a[2]), 0, 0), q.curl) end
	end
	local yaw = rad(q.yaw + q.cy)
	B.setRot(rig, P, "Head", A(0, yaw + rad(q.ny + (q.hy - q.ny)) * (1 - 0.85 * lw) + gy, 0) * A(rad(q.hp) * (1 - 0.5 * lw) + gp * 0.8, 0, rad(q.hr)))
	if q.curl > 0 then B.setRot(rig, P, "Head", A(0, rad(172), 0) * A(rad(q.hp), 0, rad(q.hr)), q.curl) end
	mem.headPos = B.fk(rig, P, "Head").Position
	P.Jaw = A(-rad(max(0, q.jaw)), 0, 0)
	local lid = math.clamp(max(q.lid, B.blink(t, s.seed, 4.2)), 0, 1)
	for _, n in { "R", "L" } do
		local sx = n == "R" and 1 or -1
		local ax = V3(0, 0.79, 0.613) * sx -- the lid turns about the line of her face
		P["Lid" .. n] = CFrame.fromAxisAngle(ax, -lid)
		P["Eye" .. n] = A(0, math.clamp(ly * lw - gy, -0.3, 0.3), 0)
		local e = n == "R" and q.er or q.el
		if trust then e = lerp(e - 0.7 * (1 - trust), max(e, 0.5), trust) end
		e = B.spring(mem, "ear" .. n, math.clamp(e, -1.1, 1.2), 240, 17, dt)
		-- forward: the cup turns to the front · back: flat along the neck
		P["Ear" .. n] = e >= 0 and A(0, rad(52 * e) * sx, rad(16 * e) * sx) or A(rad(-30 * e) * 0, rad(66 * e) * sx, rad(34 * e) * sx)
	end
	-- mane, beard, tail: thin stuff with a wind of its own; long hair streams when it runs
	local wind = max(q.wind, min(1, v / 26))
	local slow = sin(t * 0.9 + s.seed) * 0.5 + sin(t * 1.63) * 0.35
	local hv = B.fk(rig, P, "Neck2")
	local _, mv = B.spring(mem, "mane", V3(hv.Position.Y * 40, gy * 57 + turn * 30, q.pitch), 46, 6, dt)
	for i = 1, 3 do
		local par = B.fk(rig, P, "Neck" .. i)
		local r = par.LookVector
		local down = math.asin(math.clamp(r.Y, -1, 1)) -- keep the locks hanging when the neck goes down
		local flutter = sin(t * (3 + wind * 11) - i * 0.9) * lerp(2.5, 6, wind)
		P["Mane" .. i] = A(-down * 0.28 + rad(-52 * wind + flutter * 0.7 + slow * 3 + math.clamp(mv.X * 0.05, -16, 16)), 0, rad(slow * 4 + flutter * 0.5 - math.clamp(mv.Y * 0.05, -14, 14)))
	end
	local hd = B.fk(rig, P, "Head").LookVector
	local hdown = math.asin(math.clamp(hd.Y, -1, 1))
	P.Lock = A(-hdown * 0.5 - rad(34 * wind) + rad(slow * 3), 0, rad(slow * 5))
	P.Beard = A(-hdown * 0.8 - rad(46 * wind + sin(t * 9) * 5 * wind) + rad(slow * 4), 0, rad(slow * 4))
	-- t1, t2: how far it is lifted. (Until 31 Dec it turned the other way: at a gallop the tail went in under her)
	local tl = B.spring(mem, "tail", V3(-q.t1 + q.pitch * -0.5, -q.t2, q.ts - turn * 14), 60, 8, dt)
	P.Tail1 = A(rad(tl.X), 0, 0) * A(0, rad(tl.Z * 0.5), rad(-tl.Z * 0.4))
	P.Tail2 = A(rad(tl.Y + tl.X * 0.25), 0, rad(-tl.Z * 0.6))
	local t3 = B.spring(mem, "tail3", V3(tl.X * 0.2 - 9 * wind, 0, tl.Z), 34, 6, dt)
	P.Tail3 = A(rad(t3.X + sin(t * 2 - 1) * 2), 0, rad(-t3.Z * 0.7))
	-- legs
	local bones = rig.d.bones
	for _, n in { "R", "L" } do
		local sx, k = n == "R" and 1 or -1, n == "R" and "fr" or "fl"
		local lift = q[k .. "y"]
		local rest = bones["FHoof" .. n].pos
		local foot = V3(rest.X + q[k .. "x"] * sx, rest.Y + lift, rest.Z + q[k .. "z"])
		local tip = q[k .. "p"]
		-- a hoof on its toe lifts the fetlock
		if lift < 0.05 and q.lie < 0.5 then foot += V3(0, 0.24 * ss(0, 40, -tip), 0) end
		if q.lie > 0 then -- folded: knee forward on the ground, the hoof under the chest
			foot = foot:Lerp(V3(rest.X + q[k .. "x"] * sx, 0.3, rest.Z + 0.75 + q[k .. "z"]), q.lie)
		end
		local chest = B.fk(rig, P, "Chest")
		B.ik(rig, P, "FUp" .. n, "FLow" .. n, "FHoof" .. n, foot, B.rotOf(chest) * V3(0.02 * sx, 0.1, -1))
		local low = B.fk(rig, P, "FLow" .. n)
		local ground = A(rad(tip), 0, 0)
		B.setRot(rig, P, "FHoof" .. n, ground:Lerp(B.rotOf(low) * A(rad(tip * 0.6), 0, 0), max(q.lie, ss(0.4, 1.6, lift))))
		-- hind: the cannon keeps roughly its slope, tips with the stride, folds when lifted
		k = n == "R" and "hr" or "hl"
		lift = q[k .. "y"]
		rest = bones["HHoof" .. n].pos
		foot = V3(rest.X + q[k .. "x"] * sx, rest.Y + lift, rest.Z + q[k .. "z"])
		tip = q[k .. "p"]
		if lift < 0.05 and q.lie < 0.5 then foot += V3(0, 0.24 * ss(0, 40, -tip), 0) end
		local slope = rad(-q[k .. "z"] * 9 + lift * -30 - q[k .. "c"]) * (1 - q.lie) - rad(68) * q.lie
		local can = A(slope, 0, 0)
		if q.lie > 0 then foot = foot:Lerp(V3(rest.X + (0.25 + q[k .. "x"]) * sx, 0.3, rest.Z + q[k .. "z"]), q.lie) end
		local hock = foot + can * (bones["HCan" .. n].pos - bones["HHoof" .. n].pos)
		local hips = B.fk(rig, P, "Hips")
		B.ik(rig, P, "HThigh" .. n, "HShin" .. n, "HCan" .. n, hock, B.rotOf(hips) * V3(0.12 * sx, 0.15, -1))
		B.setRot(rig, P, "HCan" .. n, can)
		B.setRot(rig, P, "HHoof" .. n, A(rad(tip), 0, 0):Lerp(can * A(rad(tip * 0.5), 0, 0), max(q.lie, ss(0.4, 1.4, lift))))
	end
	B.apply(rig, P)
	-- the light under the skin
	local g = s.attr("Glow") or q.glow * (trust and lerp(0.55, 1.25, trust) or 1)
	g = math.clamp(B.approach(mem, "glow", g, 5, dt) * (1 + 0.05 * sin(t * 2.3)), 0, 1.35)
	local hot = HOT
	local gc = s.attr("GlowColor")
	if type(gc) == "string" then
		local h = Color3.fromHex(gc)
		hot = { h.R, h.G, h.B }
	end
	local e = min(1, g)
	B.setGlow(rig, "glow", Color3.new(lerp(COLD[1], hot[1], e) + max(0, g - 1) * 0.17, lerp(COLD[2], hot[2], e) + max(0, g - 1) * 0.08, lerp(COLD[3], hot[3], e)))
end
