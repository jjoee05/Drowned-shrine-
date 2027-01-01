--!nonstrict
-- DRAGON (Cinder / Tempest / Pale). Owner: creatures. ~74 studs nose to tail, ~94 wingspan spread, back at 17, head rests at 25.
-- Look.groups: type = "cinder" | "tempest" | "pale";  wound = "plate" (armour over the old wound) | "open" (broken). Presets: see report / colours below.
-- Look.colors slots: scales, scales2 (head+legs), horn, membrane, claw, eye, pupil, sail, moss, scar, plate, wound, teeth, mouth. Do NOT set glow*, cracks: this file drives them.
-- Anim names (seconds):
--   sleep(loop) wake(3.4 → idle) idle(loop) listen(loop; Pale: low, head tilting) stalk(loop, low; move ≤ 8) walk(loop; stride follows speed, ~10) roar(3.6 → idle)
--   takeoff(1.7 → fly; feet leave the ground at 0.75, move the actor up from then) fly(loop) glide(loop) dive(loop) hover(loop) land(2.2 → idle; feet touch at 0.9)
--   breathe(4.6 → idle; inhale 0–1.2, FIRE 1.2–3.7, aims at Aim; works on the ground; with attribute Flying=true it keeps hovering)
--   tailswipe(1.9 → idle; hits 0.75–1.15; attribute Side = 1 right→left (default) or -1) bite(1.5 → idle; hit 0.55–0.7, aims at Aim or LookAt)
--   hurt(0.8 → idle/hover if Flying) fall(loop, out of control) grounded(loop; first 0.6 s = impact, left wing broken) rise(1.6 → idle, after grounded)
--   climb(loop; players on its back; the withers stay level within ~5°, 1.5 studs) dying(6.5, holds) spared(3 to bow, then loops)
-- Attributes read: LookAt, Aim (world), Speed, Mood ("angry" narrows the eyes, "calm" softens), Flying (bool), Side, Wound ("plate"/"open", optional shortcut for the Look group), Glow (0..1 extra inner fire).
-- Mount bones: Mouth (between the front teeth, -Z = out), Back (rider at the withers), BackRear, Wound (centre of the plate), Throat, Head, WristL/WristR.
local B = require("./_beast")
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, rad, abs, min, max, pi = math.sin, math.cos, math.rad, math.abs, math.min, math.max, math.pi
local ss, keys, bump, lerp = B.ss, B.keys, B.bump, B.lerp
local HOT = { cinder = { 1, 0.42, 0.08 }, tempest = { 0.5, 0.82, 1 }, pale = { 0.72, 0.95, 0.8 } }
local COLD = { cinder = { 0.2, 0.05, 0.03 }, tempest = { 0.08, 0.15, 0.24 }, pale = { 0.2, 0.2, 0.17 } }
-- the wing fan (must match art/models/creature_dragon.mjs): rest angles from +X toward +Z, and where they go when folded
local ARM, FORE = 43.83, -36.63
local FING = { 7, 33, 59, 86 }
local ARM1, FORE1 = 126, -82
local FING1 = { 79, 83, 87, 91 }
local BC = V3(0, 13, 1) -- centre of the body

local function defaults()
	return {
		-- body: offsets (studs), degrees
		x = 0, y = 0, z = 0, pitch = 0, yaw = 0, roll = 0, spP = 0, spY = 0, spR = 0, chP = 0,
		-- neck: pitch per joint for base / middle / top pairs, total yaw; head in body-independent angles
		n1 = 0, n2 = 0, n3 = 0, ny = 0, nw = 0, hp = 0, hy = 0, hr = 0, jaw = 0, lid = 0, look = 1,
		-- tail: curl, droop, wave
		tc = 0, tp = 0, tw = 5, tpw = 1.2, tf = 1.1,
		-- wings: fold, elevation of arm/forearm/hand, twist, sweep; *d = difference on the left wing
		wf = 1, we = 0, w2 = 0, w3 = 0, wt = 0, ws = 0, wfd = 0, wed = 0, w2d = 0, billow = 0,
		-- feet offsets from rest: right/left, fore/hind. x out, y up, z back, p = toe pitch
		frx = 0, fry = 0, frz = 0, frp = 0, flx = 0, fly = 0, flz = 0, flp = 0, hrx = 0, hry = 0, hrz = 0, hrp = 0, hlx = 0, hly = 0, hlz = 0, hlp = 0,
		tuck = 0, reach = 0,
		gT = 0, gN = 0, gC = 0.12, frill = 0.15,
	}
end
local function idle(q, c)
	local t = c.t
	local b = sin(t * 1.25)
	q.y = -0.35 + b * 0.18
	q.chP = b * 1.4
	q.spP = -b * 0.7
	q.x = sin(t * 0.41) * 0.45
	q.roll = sin(t * 0.41) * 1.1
	q.n1 = -2 - b * 1.2
	q.n2 = sin(t * 0.8) * 1.5
	q.n3 = -1 + sin(t * 0.8 - 0.7) * 1.4
	q.ny = B.wander(t * 0.22, c.seed) * 14
	q.hy = q.ny * 1.1
	q.hp = -4 + B.wander(t * 0.31, c.seed + 5) * 4 - b
	q.hr = B.wander(t * 0.25, c.seed + 9) * 5
	q.jaw = 3 + b * 1.5 + bump(0, 0.3, 0.8, 1.4, (t + 3) % 9) * 5
	q.tw, q.tf = 7, 0.9
	q.we = b * 1.2 - bump(0, 0.35, 0.6, 1.3, (t + 1) % 11) * 9 -- resettles its wings now and then
	q.wf = 1 - bump(0, 0.35, 0.6, 1.3, (t + 1) % 11) * 0.12
	q.gC = 0.16 + 0.1 * b
	q.frill = 0.12 + 0.08 * b
end
local function gait(q, c, duty, stride, lift, offs)
	local ph = c.ph
	for i, n in { "hr", "fr", "hl", "fl" } do
		local f, u, sw = B.step(ph + offs[i], duty)
		q[n .. "z"] = -f * stride
		q[n .. "y"] = u * lift
		q[n .. "p"] = sw and lerp(-38, 14, ss(0, 0.8, f + 0.5)) or lerp(0, -26, ss(0.28, 0.5, -f))
	end
end
local ANIM = {}
ANIM.idle = idle
function ANIM.listen(q, c)
	idle(q, c)
	local t = c.t
	q.y -= 1.2
	q.n1, q.n2, q.n3 = -14, -9, 6
	q.tw, q.look = 3, 0.35
	local tilt = keys({ { 0, 0 }, { 0.5, 1 }, { 2.4, 1 }, { 2.8, -1 }, { 4.8, -1 }, { 5.3, 0 }, { 6.5, 0 } }, t % 6.5)
	q.hr = tilt * 24
	q.hy = tilt * 16 + B.wander(t * 0.4, c.seed) * 6
	q.ny = q.hy * 0.8
	q.hp = -8
	q.jaw = 2 + bump(0, 0.1, 0.25, 0.4, t % 3.1) * 5 -- tasting the air
	q.frill = 0.75 + 0.2 * abs(tilt)
	q.gC = 0.08
end
function ANIM.sleep(q, c)
	local b = sin(c.t * 0.75)
	local e = b * b * b * 0.4 + b * 0.6
	q.y = -6.6 + e * 0.32
	q.roll = 5
	q.spY, q.chP = 9, e * 1.6 - 2
	q.n1, q.n2, q.n3 = -19 + e * 0.6, -14, 7
	q.ny, q.hy, q.hp, q.hr = 128, 150, -2 + e * 0.7, -7
	q.jaw, q.lid, q.look = 1 + e, 1, 0
	q.tc, q.tp, q.tw, q.tpw = -25, 1.7, 0.6, 0
	q.wf = 1
	q.we = -24 + e * 1.4
	q.ws = 5
	q.frx, q.frz, q.flx, q.flz = 1.6, -5.2, 1.2, -4
	q.hrx, q.hrz, q.hlx, q.hlz = 2.6, -2.2, 2.6, -2.4
	q.gC = 0.18 + 0.14 * e
	q.gN = max(0, e) * 0.08
	q.frill = 0
	local tw = bump(0, 0.15, 0.25, 0.7, (c.t + 2) % 7.3) -- dreaming: a paw and the tail tip twitch
	q.frp = -tw * 16
	q.tw += tw * 3
end
function ANIM.wake(q, c)
	local t = c.at
	idle(q, c)
	local s0 = defaults()
	ANIM.sleep(s0, c)
	local function k(a, b, over) -- each part leaves sleep at its own time
		local x = ss(a, b, t)
		return over and x + sin(pi * x) * over or x
	end
	local ey, hd, bd, tl = k(0.15, 0.5), k(0.6, 1.9), k(1.3, 2.7), k(1.5, 3.2)
	for n, v in s0 do
		local w = bd
		if n == "lid" then w = ey elseif n == "ny" or n == "hy" or n == "hr" or n == "n3" or n == "hp" or n == "look" then w = hd
		elseif n == "n1" or n == "n2" then w = k(0.7, 2.3, 0.12) elseif n == "tc" or n == "tw" or n == "tp" then w = tl end
		q[n] = lerp(v, q[n], w)
	end
	q.lid = 1 - ey + bump(0.62, 0.72, 0.78, 0.9, t) -- one slow second blink
	q.jaw += bump(2.1, 2.5, 2.8, 3.3, t) * 16
	q.wf = 1 - bump(1.9, 2.5, 2.7, 3.4, t) * 0.4 -- stretches the wings
	q.we += bump(1.9, 2.5, 2.7, 3.4, t) * 16
	q.gC = 0.2 + bump(0.2, 0.9, 1.6, 2.6, t) * 0.6
	q.gN = bump(0.5, 1.2, 1.8, 2.8, t) * 0.4
end
function ANIM.walk(q, c)
	idle(q, c)
	local w = c.ph * 2 * pi
	gait(q, c, 0.66, 11, 2.6, { 0, 0.77, 0.5, 0.27 })
	q.y = -0.9 + sin(w * 2 + 0.6) * 0.42
	q.x = -sin(w + 0.9) * 0.6
	q.roll = -sin(w + 0.9) * 3
	q.spY = sin(w + 0.3) * 5.5
	q.chP = sin(w * 2 - 0.4) * 1.3
	q.yaw = -sin(w + 0.3) * 3.5
	q.n1 = -4 + sin(w * 2 - 0.6) * 1.6
	q.n2 = sin(w * 2 - 1.3) * 1.5
	q.n3 = 1 + sin(w * 2 - 2) * 1.6
	q.nw = 3.4
	q.hp = -5 + sin(w * 2 - 0.4) * 1.8
	q.we = sin(w * 2) * 1.6
	q.tw, q.tf, q.tpw = 6.5, 0, 0.8
	q.gC = 0.2
end
function ANIM.stalk(q, c)
	local t = c.t
	idle(q, c)
	gait(q, c, 0.72, 9.5, 2.2, { 0, 0.77, 0.5, 0.27 })
	local w = c.ph * 2 * pi
	q.y = -3.5 + sin(w * 2 + 0.6) * 0.25
	q.x = -sin(w + 0.9) * 0.5
	q.roll = -sin(w + 0.9) * 4.5 -- shoulders roll like a cat's
	q.spY, q.yaw, q.pitch = sin(w + 0.3) * 6, -sin(w + 0.3) * 4, -4
	q.n1, q.n2, q.n3 = -21 + sin(w * 2) * 1, -15, 9
	q.nw = 1.5
	q.hp = -5
	q.ny = 0
	q.hy = B.wander(t * 0.3, c.seed) * 5
	q.jaw = 5 + sin(t * 2.2) * 2
	q.lid = 0.2
	q.wf, q.we = 0.93, 7
	q.tw, q.tf, q.tp = 5, 0, -1.2
	q.gC, q.gN = 0.35 + 0.15 * sin(t * 2.2), 0.12
	q.frill = 0
end
function ANIM.roar(q, c)
	local t = c.at
	idle(q, c)
	local a = bump(0, 0.75, 0.85, 1.15, t) -- gather
	local r = bump(0.95, 1.2, 2.7, 3.4, t) -- the roar
	local sh = r * sin(t * 41) * (1 - 0.5 * ss(1.2, 2.7, t))
	q.y += -2.4 * a + 0.5 * r
	q.pitch = -3 * a + 7 * r
	q.n1 = -10 * a + lerp(0, 9, r) + sh * 0.35
	q.n2 = 16 * a - 13 * r + sh * 0.4
	q.n3 = -22 * a - 7 * r + sh * 0.5
	q.hp = lerp(-4 - 14 * a, 16, r) + sh * 1.1
	q.hy = lerp(q.hy, sin(t * 1.9) * 26, r)
	q.ny = q.hy * 0.7
	q.hr = sh * 1.6
	q.jaw = 3 - 3 * a + 47 * r + sh * 1.5
	q.lid = 0.25 * a + 0.35 * r
	q.wf = 1 - 0.1 * a - 0.8 * r
	q.we = 6 * a + 34 * r + sh * 0.6
	q.w2, q.w3 = -10 * r, -14 * r + sh
	q.tp = 1.5 * a - 3 * r
	q.tw = 5 + 7 * r
	q.gC, q.gN, q.gT = 0.2 + 0.6 * a + 0.7 * r, 0.4 * a + 0.75 * r, 0.8 * r
	q.frill = 0.15 + 1.1 * r - 0.15 * a
	q.look = 1 - 0.8 * r
	q.fry = 1.4 * bump(0.2, 0.55, 0.8, 1.02, t) -- stamps a forefoot
	q.frz = -1.6 * ss(0.3, 0.9, t) * (1 - ss(2.9, 3.6, t))
end
-- airborne parts ------------------------------------------------------------------------------------------------
local function air(q, c)
	q.tuck = 1
	q.n1, q.n2, q.n3 = -9, -9, 1
	q.hp = -5
	q.lid = 0.1
	q.jaw = 4
	q.tw, q.tf, q.tpw = 3.5, 0, 2
	q.wf = 0
	q.tp = -0.8
	q.gC, q.gN = 0.3, 0.1
	q.frill = 0
end
local function flap(q, w, amp, up)
	-- down-stroke quicker than the up-stroke; elbow, wrist and fingertips follow late; the wing half-closes on the way up
	local p = w + 0.42 * sin(w)
	local a = cos(p)
	local rising = max(0, -sin(p - pi)) -- 1 in the middle of the up-stroke
	local falling = max(0, sin(p))
	q.we = (up or 6) + a * amp
	q.w2 = -2 + cos(p - 0.75) * amp * 0.32 - rising * 6
	q.w3 = -3 + cos(p - 1.35) * amp * 0.52
	q.wt = falling * -11 + rising * 9
	q.ws = falling * -7 + rising * 5
	q.wf = rising * 0.3 * min(1, amp / 30)
	q.billow = (falling - rising * 0.5) * min(1, amp / 28)
	return p, falling, rising
end
function ANIM.fly(q, c)
	air(q, c)
	local w = c.fl * 2 * pi
	local p = flap(q, w, 34, 11)
	q.y = -cos(p + 1.25) * 1.5
	q.pitch = 4 + sin(p + 0.4) * 2.5
	q.chP = -cos(p + 0.6) * 3
	q.spP = cos(p + 0.2) * 3
	q.n1 += cos(p + 0.8) * 3.4
	q.n2 += cos(p + 0.2) * 3
	q.n3 += -cos(p - 0.3) * 3
	q.tpw = 3.4
end
function ANIM.glide(q, c)
	air(q, c)
	local t = c.t
	q.we = 9 + sin(t * 1.3) * 2.2
	q.w2 = -5 + sin(t * 1.3 - 0.8) * 2
	q.w3 = -7 + sin(t * 1.3 - 1.5) * 2.6 + B.wander(t * 3, c.seed) * 1.5
	q.wed = B.wander(t * 0.7, c.seed) * 5
	q.wt = -3
	q.billow = 0.75 + 0.12 * sin(t * 7)
	q.roll = B.wander(t * 0.35, c.seed + 3) * 7
	q.y = sin(t * 0.9) * 0.8
	q.hy = B.wander(t * 0.3, c.seed + 7) * 16
	q.ny = q.hy * 0.5
end
function ANIM.dive(q, c)
	air(q, c)
	local t = c.t
	q.pitch = -34
	q.wf, q.we, q.w2, q.w3, q.ws = 0.52, 20, -6, -6 + sin(t * 23) * 1.4, -4
	q.n1, q.n2, q.n3, q.hp = -19, -14, 2, -30
	q.tp, q.tw, q.tpw = -1.5, 2, 1.2
	q.lid, q.jaw = 0.35, 9
	q.roll = sin(t * 2.1) * 4
	q.gC, q.gN, q.gT = 0.7, 0.45, 0.25
end
function ANIM.hover(q, c)
	air(q, c)
	local w = c.fl * 2 * pi * 1.15
	local p = flap(q, w, 38, 14)
	q.tuck, q.reach = 0.82, 0.55
	q.pitch = 27 + sin(p + 0.4) * 3
	q.y = -cos(p + 1.25) * 2
	q.chP = 3 - cos(p + 0.6) * 3
	q.n1, q.n2, q.n3 = -3 + cos(p + 0.8) * 4, -13 + cos(p) * 3, -15 - cos(p - 0.5) * 3
	q.hp = -10
	q.tp, q.tw, q.tf, q.tpw = 2.2, 7, 1.6, 2.6
	q.gC = 0.4
end
function ANIM.takeoff(q, c)
	local t = c.at
	if t > 1.7 then return ANIM.fly(q, c) end
	idle(q, c)
	local cr = bump(0, 0.55, 0.6, 0.8, t)
	local up = ss(0.66, 0.95, t)
	local a = defaults()
	ANIM.fly(a, c)
	for n, v in a do if n ~= "we" and n ~= "wf" and n ~= "w2" and n ~= "w3" and n ~= "tuck" then q[n] = lerp(q[n], v, ss(0.9, 1.7, t)) end end
	q.y += -4.4 * cr + 1.5 * bump(0.7, 0.95, 1, 1.5, t)
	q.pitch += 5 * -cr + 24 * bump(0.68, 0.95, 1.1, 1.7, t)
	q.n1 += -8 * cr
	q.hp += 12 * bump(0.6, 0.9, 1.1, 1.6, t)
	q.wf = keys({ { 0, 1 }, { 0.6, 0.02 }, { 1.7, 0 } }, t)
	q.we = keys({ { 0, 0 }, { 0.62, 62, "out" }, { 0.98, -34, "in" }, { 1.4, 44 }, { 1.7, 40 } }, t)
	q.w2 = keys({ { 0, 0 }, { 0.7, 14 }, { 1.02, -14 }, { 1.45, 4 }, { 1.7, 8 } }, t)
	q.w3 = keys({ { 0, 0 }, { 0.75, 20 }, { 1.1, -22 }, { 1.55, 4 }, { 1.7, 6 } }, t)
	q.billow = bump(0.62, 0.8, 0.95, 1.1, t)
	q.tuck = ss(0.85, 1.45, t)
	q.fry, q.fly = 3 * up, 3 * up
	q.frp, q.flp, q.hrp, q.hlp = -40 * up, -40 * up, -45 * up, -45 * up
	q.tp = 3 * bump(0.6, 0.9, 1.1, 1.6, t)
end
function ANIM.land(q, c)
	local t = c.at
	local h = defaults()
	ANIM.hover(h, c)
	idle(q, c)
	local d = ss(0.55, 0.92, t)
	for n, v in h do q[n] = lerp(v, q[n], (n == "tuck" or n == "reach") and ss(0.35, 0.9, t) or d) end
	local hit = bump(0.86, 1.04, 1.06, 1.7, t)
	q.y -= 3.9 * hit
	q.pitch = lerp(h.pitch + 8 * bump(0, 0.4, 0.5, 0.8, t), 0, ss(0.6, 1.05, t)) - 4 * hit
	q.n1 += -11 * hit
	q.n2 += -8 * bump(0.95, 1.14, 1.16, 1.8, t)
	q.hp -= 9 * bump(0.95, 1.14, 1.16, 1.8, t)
	q.wf = keys({ { 0.9, 0.04 }, { 1.5, 0.3 }, { 2.15, 1 } }, t)
	q.we = t < 0.9 and h.we or keys({ { 0.9, 34 }, { 1.12, 20, "out" }, { 1.6, 16 }, { 2.15, 0 } }, t)
	q.w2 = t < 0.9 and h.w2 or keys({ { 0.9, 4 }, { 1.15, -12, "out" }, { 1.7, 0 } }, t)
	q.w3 = t < 0.9 and h.w3 or keys({ { 0.9, 6 }, { 1.2, -18, "out" }, { 1.8, 0 } }, t)
	q.tp += 2 * hit
end
-- attacks -------------------------------------------------------------------------------------------------------
function ANIM.breathe(q, c)
	local t = c.at
	local fl = c.flying
	if fl then ANIM.hover(q, c) else idle(q, c) end
	local inh = bump(0, 1, 1.12, 1.34, t)
	local out = bump(1.14, 1.32, 3.55, 4.1, t)
	local sh = out * (sin(t * 37) + 0.6 * sin(t * 53))
	local k = fl and 0.6 or 1
	q.y += (-1.3 * out + 0.7 * inh) * k
	q.z += (1.2 * inh - 0.8 * out + sh * 0.05) * k
	q.chP += 7 * inh + 2 * out
	q.n1 = lerp(q.n1, 13, inh) - 9 * out + sh * 0.2
	q.n2 = lerp(q.n2, 12, inh) - 11 * out + sh * 0.25
	q.n3 = lerp(q.n3, -24, inh) + 3 * out + sh * 0.3
	q.look = 0
	local ay, ap = c.aimYaw, c.aimPitch
	local sweep = sin((t - 1.2) * 2.3) * 5 * out
	local w = max(inh * 0.8, out)
	q.ny = lerp(q.ny, ay * 0.8 + sweep, w)
	q.hy = lerp(q.hy, ay + sweep, w)
	q.hp = lerp(q.hp, ap + 9 * inh * (1 - out), w) + sh * 0.5
	q.hr = q.hr * (1 - w) + sh * 0.6
	q.jaw = 3 + 8 * inh * (1 - out) + 34 * out + sh * 0.8
	q.lid = 0.15 * inh + 0.45 * out
	q.gC = max(0.2, 1.1 * ss(0.05, 0.5, t) * (1 - ss(3.3, 4.4, t)))
	q.gN = 1.1 * ss(0.4, 0.85, t) * (1 - ss(3.4, 4.3, t))
	q.gT = 1.2 * ss(0.75, 1.15, t) * (1 - ss(3.5, 4.2, t)) + sh * 0.05
	q.frill = 0.2 + 0.4 * inh + 0.9 * out
	if not fl then
		q.wf = 1 - 0.3 * inh - 0.45 * out
		q.we = 10 * inh + 20 * out + sh * 0.3
		q.tp = -1.5 * out
		q.frx, q.flx = 1.3 * w, 1.3 * w
		q.frz, q.flz = -1 * out, -1 * out
	end
end
function ANIM.bite(q, c)
	local t = c.at
	idle(q, c)
	local a = bump(0, 0.38, 0.42, 0.56, t)
	local st = bump(0.42, 0.58, 0.66, 1.15, t)
	local ay, ap = c.aimYaw, c.aimPitch
	q.y += -1 * a - 1.6 * st
	q.z += 1.8 * a - 3.4 * st
	q.pitch = 3 * a - 5 * st
	q.n1 = lerp(q.n1, 18, a) - 24 * st
	q.n2 = lerp(q.n2, 14, a) - 17 * st
	q.n3 = lerp(q.n3, -26, a) + 10 * st
	q.look = 0
	local w = max(a, st)
	q.ny, q.hy = lerp(q.ny, ay * 0.9, w), lerp(q.hy, ay, w)
	q.hp = lerp(q.hp, ap - 6 * st, w)
	q.hr = 14 * st
	q.jaw = keys({ { 0, 3 }, { 0.35, 14 }, { 0.53, 46, "out" }, { 0.62, 0, "in" }, { 0.95, 2 }, { 1.15, 9 }, { 1.4, 3 } }, t)
	q.hy += 9 * sin((t - 0.62) * 24) * bump(0.62, 0.66, 0.8, 1.05, t) -- worries at it
	q.lid = 0.3 * a + 0.6 * bump(0.5, 0.6, 0.66, 0.9, t)
	q.wf, q.we = 1 - 0.18 * w, 15 * w
	q.gC, q.gN = 0.5 * a + 0.2, 0.3 * a
	q.tp, q.tw = -2.5 * st, 5 + 5 * st
end
function ANIM.tailswipe(q, c)
	local t = c.at
	idle(q, c)
	local d = c.side
	local a = bump(0, 0.5, 0.58, 0.8, t)
	local s1 = keys({ { 0.58, 0 }, { 0.98, 1, "out" }, { 1.25, 0.85 }, { 1.9, 0 } }, t)
	q.y += -1.6 * a - 0.8 * s1
	q.yaw = d * (13 * a - 21 * s1)
	q.spY = d * (-7 * a + 9 * s1)
	q.roll = d * (-4 * a + 6 * s1)
	q.tc = d * (17 * a - 21 * s1)
	q.tailLag = d
	q.tp = -1 * a + 1.6 * s1 -- low, it sweeps the ground
	q.tw = 2
	q.hy = d * (24 * a + 12 * s1) -- looks back at who it is hitting
	q.ny = q.hy * 1.1
	q.look = 0.2
	q.jaw = 4 + 14 * s1
	q.wf = 1 - 0.3 * max(a, s1)
	q.we = 14 * max(a, s1)
	q.wed = d * 8 * s1
end
function ANIM.hurt(q, c)
	local t = c.at
	if c.flying then ANIM.hover(q, c) else idle(q, c) end
	local h = bump(0, 0.09, 0.14, 0.8, t)
	local sh = h * sin(t * 34)
	q.n1 += 12 * h
	q.n2 += 9 * h
	q.n3 += -26 * h
	q.hp += 15 * h
	q.hy += (24 + 6 * sh) * h
	q.hr += -22 * h + sh * 3
	q.jaw += 26 * h
	q.lid = max(q.lid, 0.9 * bump(0, 0.07, 0.25, 0.5, t))
	q.y -= 1.4 * h
	q.roll += 6 * h
	q.wf = max(0, q.wf - 0.3 * h)
	q.we += 14 * h
	q.tc = 5 * h
	q.gC += 0.5 * h
	q.frill = 0.8 * h
end
function ANIM.fall(q, c)
	air(q, c)
	local t = c.t
	q.tuck, q.reach = 0.6, 1
	q.roll, q.pitch = sin(t * 3.1) * 28, -16 + sin(t * 2.3) * 14
	q.we, q.w2, q.w3 = 48 + sin(t * 9) * 9, 16 + sin(t * 9 - 1) * 9, 22 + sin(t * 9 - 2) * 10
	q.wf, q.wfd, q.wed = 0.16, 0.3, -16
	q.n1, q.n2, q.n3 = sin(t * 4) * 9 - 6, sin(t * 4 - 1) * 9, sin(t * 4 - 2) * 9
	q.hy, q.hp, q.jaw = sin(t * 4 - 2.5) * 22, 12, 32
	q.tw, q.tf, q.tp = 13, 5, -3
	q.frill = 0.9
end
function ANIM.grounded(q, c)
	local t = c.t
	local imp = 1 - ss(0, 0.6, c.at)
	idle(q, c)
	local pant = sin(t * 3.1)
	local try = bump(0.4, 1.3, 1.7, 2.3, t % 5.2) -- heaves itself up, fails
	q.y = -6.1 + pant * 0.28 + try * 2.5 - imp * 1.6 + bump(0.12, 0.25, 0.3, 0.55, c.at) * 1.6
	q.roll = 8 - try * 6
	q.pitch = -3 + try * 5
	q.chP = pant * 1.8
	q.n1, q.n2, q.n3 = -19 + try * 15, -13 + try * 11, 9 - try * 18 - imp * 8
	q.hy, q.ny = -8 + sin(t * 0.7) * 12, -5
	q.hp, q.hr = -3 + try * 9 + pant, 5 + sin(t * 1.3) * 4
	q.jaw = 13 + pant * 4 + try * 16
	q.lid = 0.25
	q.look = 0.6
	q.tw, q.tf, q.tp = 10, 1.7, 1.2
	q.frx, q.frz, q.flx, q.flz = 2.6, -2.6, 2.4, -1
	q.hrx, q.hrz, q.hlx, q.hlz = 2.6, 0.5, 2.6, -1.5
	q.fly = try * 1.5
	-- right wing props itself, left wing (hit) lies open and shudders
	q.wf, q.we = 0.72 - try * 0.22, 8 + try * 20
	q.wfd = -0.46 + try * 0.1
	q.wed = -21 - try * 12 + sin(t * 21) * 1.2 * B.bump(0, 0.1, 0.5, 0.9, t % 1.9)
	q.w2d, q.w3 = -7, -4
	q.gC, q.gN = 0.35 + 0.25 * pant, 0.15
	q.frill = 0.4
end
function ANIM.rise(q, c)
	local t = c.at
	local g = defaults()
	ANIM.grounded(g, { t = c.t, at = 9, seed = c.seed })
	idle(q, c)
	local k = ss(0.1, 1.1, t)
	for n, v in g do q[n] = lerp(v, q[n], (n == "wfd" or n == "wed" or n == "w2d") and ss(0.6, 1.5, t) or k) end
	local sh = bump(0.7, 0.95, 1.2, 1.6, t) -- shakes itself like a dog
	q.roll += sin(t * 26) * 6 * sh
	q.hr = sin(t * 26 - 1) * 14 * sh
	q.we += 16 * sh + sin(t * 26) * 4 * sh
	q.wf -= 0.25 * sh
end
function ANIM.climb(q, c)
	local t = c.t
	idle(q, c)
	local w = t * 2.5
	q.y = -1.6 + sin(w * 2) * 0.55
	q.x = sin(w) * 0.8
	q.roll = sin(w) * 4.5
	q.pitch = sin(w * 0.5) * 2.5
	q.spY = sin(w + 1) * 5
	q.yaw = sin(w * 0.5 + 1) * 5
	-- looks over one shoulder, then the other, trying to reach them
	local over = keys({ { 0, -1 }, { 1.6, -1 }, { 2.4, 1 }, { 4.6, 1 }, { 5.4, -1 }, { 6, -1 } }, t % 6)
	local snap = bump(0.6, 0.8, 0.9, 1.3, t % 3)
	q.look = 0
	q.ny, q.hy = over * (78 + snap * 14), over * (112 + snap * 18)
	q.n1, q.n2, q.n3 = -7, -6 + sin(w) * 3, 2
	q.hp, q.hr = -4 - snap * 6, over * -13
	q.jaw = 8 + snap * 30
	q.lid = 0.2
	q.wf, q.we = 0.9 + 0.05 * sin(w), 13 + sin(w * 2) * 5
	for i, n in { "fr", "hl", "fl", "hr" } do -- heavy little steps on the spot
		local f, u = B.step(w / (2 * pi) + i * 0.25, 0.72)
		q[n .. "y"], q[n .. "z"] = u * 1.7, -f * 1.6
		q[n .. "x"] = 0.7
	end
	q.tw, q.tf = 15, 2.2
	q.gC, q.gN = 0.5, 0.25
	q.frill = 0.7
end
function ANIM.dying(q, c)
	local t = c.at
	idle(q, c)
	local k1, k2, k3 = ss(0.5, 1.5, t), ss(1.4, 2.7, t), ss(2.4, 4.6, t) -- front legs give, hind legs give, the neck comes down
	local last = 1 - ss(4.6, 6.4, t)
	local b = sin(t * 1.9) * last
	local fl = bump(0, 0.3, 0.6, 1.6, t)
	q.y = -3.4 * k1 - 3.3 * k2 + 0.35 * bump(2.6, 2.75, 2.8, 3.1, t) + b * 0.15
	q.pitch = -9 * k1 * (1 - k2) + 5 * fl
	q.roll = 11 * k2
	q.chP = b * 1.4
	q.n1 = 12 * fl - 20 * k3 - 4 * k1
	q.n2 = 10 * fl - 13 * k3 + sin(t * 2.4) * 5 * (1 - k3)
	q.n3 = -16 * fl + 7 * k3
	q.ny, q.hy = 34 * k3, 44 * k3 + sin(t * 2.4 - 0.6) * 9 * (1 - k3)
	q.hp = 22 * fl - 3 * k3 - 10 * k1 * (1 - k3)
	q.hr = -13 * k3
	q.jaw = 26 * fl + 7 + 6 * bump(4.4, 5, 5.2, 6, t)
	q.lid = max(0.3 * k1, ss(5, 6.3, t))
	q.look = 0.8 * (1 - k3)
	q.frx, q.frz, q.flx, q.flz = 2.4 * k1, -3.4 * k1, 2.2 * k1, -2 * k1
	q.hrx, q.hrz, q.hlx, q.hlz = 2.8 * k2, 0, 2.6 * k2, -2 * k2
	q.wf = 1 - 0.36 * bump(0.1, 0.6, 1.2, 2.4, t) - 0.3 * k3
	q.we = 22 * fl - 13 * k3 - 7 * k2
	q.wfd, q.wed = -0.2 * k3, -3 * k3
	q.w3 = -6 * k3
	q.tw, q.tf, q.tp, q.tc = 6 * last, 1, 1.2 + 0.6 * k2, 6 * k3
	local e = last * (0.6 + 0.4 * sin(t * 6)) * (1 - 0.6 * k3)
	q.gC, q.gN, q.gT = max(e, 0.9 * fl), 0.6 * fl + 0.3 * e * k1, 0.4 * fl
	q.frill = 0.5 * fl
	q.dead = 1 - last
end
function ANIM.spared(q, c)
	local t = c.t
	idle(q, c)
	local k = ss(0.4, 2.6, c.at)
	local b = sin(t * 0.9)
	q.y = -0.35 - 3.1 * k + b * 0.15
	q.pitch = -7 * k
	q.n1, q.n2, q.n3 = -23 * k, -17 * k + b * 0.5, 13 * k
	q.ny *= 1 - 0.8 * k
	q.hy = q.ny + 4 * sin(t * 0.5) * k
	q.hp = -17 * k + b * 1.2
	q.hr = sin(t * 0.45) * 5 * k
	q.jaw = 1.5
	q.lid = 0.45 * k + 0.12 * b * k
	q.frz, q.flz = -3.4 * k, -1.2 * k
	q.wf, q.we = 1 - 0.22 * k, 5 * k
	q.tw, q.tf = 4, 0.6
	q.look = 1 - 0.65 * k
	local p = 0.5 + 0.5 * sin(t * 1.4)
	q.gC, q.gN, q.gT = 0.3 + 0.55 * p * k, 0.45 * p * k, 0.25 * p * k
	q.frill = 0.05
end
local FADE = { bite = 0.12, hurt = 0.07, breathe = 0.2, tailswipe = 0.15, takeoff = 0.12, land = 0.35, grounded = 0.2, fall = 0.25, climb = 0.5, wake = 0.05, sleep = 1.6, fly = 0.45, glide = 0.7, dive = 0.5, hover = 0.6, idle = 0.5, walk = 0.45, stalk = 0.7, dying = 0.3 }
local LEN = { wake = 3.4, roar = 3.6, breathe = 4.6, tailswipe = 1.9, bite = 1.5, hurt = 0.8, land = 2.2, rise = 1.6 }

-- right wing from parameters (left = mirrored). f fold, e arm elevation, e2/e3 forearm/hand, tw twist, sw sweep, bl billow
local function wing(P, side, f, e, e2, e3, tw, sw, bl)
	f = math.clamp(f, 0, 1)
	local L = side == "L"
	local function set(n, cf) P[n .. side] = L and B.mirror(cf) or cf end
	local tilt = 74 * ss(0.22, 1, f)
	local o = 1 - f
	local dArm = (ARM1 - ARM) * f + sw
	local dFore = (FORE1 - FORE) * f + sw * 0.4
	set("Arm", CF(0.9 * f, 0.6 * f, 0) * A(0, 0, rad(e - tilt)) * A(rad(-tw - 4 * f), 0, 0) * A(0, -rad(dArm), 0))
	set("Fore", A(0, 0, rad(e2 * o)) * A(0, -rad(dFore - dArm), 0))
	set("Wrist", A(0, 0, rad(e3 * o * 0.6)))
	local d = {}
	for i = 1, 4 do
		d[i] = (FING1[i] - FING[i]) * f
		local a = rad(FING[i])
		-- each finger droops/raises around the axis across it (tips trail the stroke, outer ones most)
		local ax = V3(-sin(a), 0, cos(a))
		set("Finger" .. i, A(0, -rad(d[i] - dFore), 0) * CFrame.fromAxisAngle(ax, -rad(e3 * o * (0.62 - 0.06 * i)) + rad(f * (i - 2.5) * 0.8)))
	end
	local function hinge(n, ang, b)
		local a = rad(ang)
		set(n, CFrame.fromAxisAngle(V3(cos(a), 0, sin(a)), rad(b)))
	end
	local fl = ss(0.5, 0.95, f)
	local function pleat(i, full) -- fold of the skin so neighbours still meet
		local a0 = i == 4 and 143.4 - FING[4] or FING[i + 1] - FING[i]
		local a1 = i == 4 and a0 + dFore - d[4] or a0 + d[i + 1] - d[i]
		local k = full and math.tan(rad(max(1, a1))) / math.tan(rad(a0)) or math.tan(rad(max(1, a1) / 2)) / math.tan(rad(a0 / 2))
		return math.deg(math.acos(math.clamp(k, -1, 1)))
	end
	local bil = -bl * 13 * o
	hinge("Web1", FING[1], lerp(pleat(1, true) * 0.12 + 1, 175, fl))
	hinge("Web2", FING[2], lerp(pleat(2, true) * 0.12 + 1, 172, fl))
	local p3, p4 = pleat(3), pleat(4)
	hinge("Web3a", FING[3], lerp(p3 + bil, 169, fl))
	hinge("Web3b", FING[4], -lerp(p3 + bil, 3, fl))
	hinge("Web4a", FING[4], lerp(p4 + bil, 166, fl))
	hinge("Web4b", FORE + 180, -lerp(p4 + bil, 7, fl))
	hinge("Web5", ARM, lerp(p4 * 0.35 + bil * 0.4, 168, ss(0.3, 0.9, f)))
end

local SHOW = { idle = 1, stalk = 0.85, walk = 0.8, bite = 1, tailswipe = 0.8, breathe = 1 }
return function(rig, s, t, dt)
	dt = min(dt, 0.1)
	local mem, P = rig.mem, {}
	local kind = rig.look.groups and rig.look.groups.type or "cinder"
	local wound = s.attr("Wound")
	if wound and rig.look.groups and rig.look.groups.wound ~= wound then rig:showGroup("wound", wound) end
	local flying = s.attr("Flying") == true
	local name = s.anim
	local at = s.animT
	if LEN[name] and at > LEN[name] then name = flying and "hover" or "idle" end
	local fn = ANIM[name] or idle
	mem.ph = ((mem.ph or 0) + dt * max(s.speed, 1.5) / (name == "stalk" and 13.2 or 16.6)) % 1
	mem.fl = ((mem.fl or 0) + dt * (0.62 + min(0.2, abs(s.speed) * 0.003))) % 1
	local headPos = mem.headPos or V3(0, 25, -27)
	local aim = s.aim or s.lookAt
	local ay, ap = B.gaze(s, headPos, aim, rad(75), rad(50), rig.scale)
	local c = { t = t, at = at, ph = mem.ph, fl = mem.fl, seed = s.seed, flying = flying, side = s.attr("Side") == -1 and -1 or 1, aimYaw = math.deg(ay), aimPitch = math.deg(ap) }
	local q = defaults()
	q.dead, q.tailLag = 0, 0
	fn(q, c)
	if s.mood == "angry" and not flying and SHOW[name] then -- on the ground and angry he carries his wings half open and high over his head, as in Jamie's picture: that is what makes him huge
		local k, b = SHOW[name], sin(t * 1.25)
		q.wf = min(q.wf, lerp(1, 0.22, k))
		q.we = max(q.we, (47 + 3 * b) * k)
		q.w2, q.w3 = lerp(q.w2, 10 + 2 * b, k), lerp(q.w3, 4 - 3 * b, k)
		q.billow = max(q.billow, 0.35 * k)
		q.wt = lerp(q.wt, -38, k) -- turned so that the skin, not its edge, is toward whoever stands before him
	end
	B.mix(mem, name, q, FADE[name] or 0.35, dt)
	local turn, climb = B.motion(mem, s, dt)
	local bank = q.tuck
	-- gaze: eyes first, then head, then neck
	local ly, lp, ok = B.gaze(s, headPos, s.lookAt, rad(100), rad(45), rig.scale)
	local lw = (s.lookAt and ok) and q.look or 0
	local gy = B.spring(mem, "gy", ly * lw, 34, 9.5, dt)
	local gp = B.spring(mem, "gp", lp * lw, 34, 9.5, dt)
	local free = 1 - 0.8 * lw
	-- body
	local M = CF(q.x, q.y, q.z) * CF(BC) * A(rad(q.pitch), rad(q.yaw), rad(q.roll) + turn * 0.4 * bank) * CF(-BC)
	local hips = rig.d.bones.Hips.pos
	P.Hips = CF(-hips) * M * CF(hips)
	P.Belly = A(rad(q.spP), rad(q.spY) + turn * 0.05, 0)
	P.Chest = A(rad(q.chP), rad(q.spY) + turn * 0.06, rad(q.spR))
	-- neck
	local nl = B.spring(mem, "nl", turn, 26, 6, dt) -- leads into turns
	local walkW = q.nw
	for i = 1, 6 do
		local pit = i < 3 and q.n1 or i < 5 and q.n2 or q.n3
		local yaw = (q.ny * free) / 6 + math.deg(gy) * 0.62 / 6 + walkW * sin(c.ph * 2 * pi - i * 0.5)
		P["Neck" .. i] = A(rad(pit) + gp * 0.05, rad(yaw) + nl * 0.03, 0)
	end
	if bank < 0.5 then -- never push the chin or the tail through the ground
		for _ = 1, 3 do
			local y = B.fk(rig, P, "Head").Position.Y
			if y > 2.5 then break end
			local a = (2.5 - y) / 17
			P.Neck1 *= A(a * 0.5, 0, 0)
			P.Neck3 *= A(a * 0.7, 0, 0)
		end
	end
	local hw = rad(q.hy) * free + gy
	local hpit = rad(q.hp) * (1 - 0.6 * lw) + gp
	B.setRot(rig, P, "Head", A(0, hw, 0) * A(hpit, 0, 0) * A(0, 0, rad(q.hr) - turn * 0.1))
	P.Jaw = A(-rad(max(0, q.jaw)), 0, 0)
	local hcf = B.fk(rig, P, "Head")
	mem.headPos = hcf.Position
	local blink = q.dead > 0.5 and 0 or B.blink(t, s.seed, 4.2)
	if kind == "pale" then blink *= 0.5 end
	local mood = s.mood
	local lid = math.clamp(max(q.lid, blink) + (mood == "angry" and 0.18 or mood == "calm" and 0.12 or 0), 0, 1)
	P.LidR, P.LidL = A(0, 0, -rad(68) * lid), A(0, 0, rad(68) * lid)
	-- the eyes have already arrived where the head is still going
	local ey = math.clamp(ly * lw - gy + (lw < 0.3 and B.wander(t * 0.9, s.seed + 2) * 0.14 or 0), -0.42, 0.42)
	local ep = math.clamp(lp * lw - gp, -0.25, 0.25)
	P.EyeR, P.EyeL = A(0, ey, 0) * A(0, 0, ep), A(0, ey, 0) * A(0, 0, -ep)
	local fr = rad(-52 + 74 * q.frill)
	P.FrillR, P.FrillL = A(0, fr, 0), A(0, -fr, 0)
	-- tail: whip with phase lag, dragged round in turns
	local tl = B.spring(mem, "tl", turn, 9, 3.4, dt)
	local tv = B.spring(mem, "tv", climb, 9, 3.4, dt)
	mem.tph = (mem.tph or 0) + dt * q.tf
	for i = 1, 8 do
		local k = i / 8
		local ph = q.tf == 0 and (bank > 0.5 and c.fl or c.ph) * 2 * pi or mem.tph
		local cu = q.tc
		if q.tailLag ~= 0 then -- cracking: each joint repeats the curl a moment later
			local m2 = keys({ { 0, 0 }, { 0.5, 17 }, { 0.6, 17 }, { 0.98, -21, "out" }, { 1.25, -18 }, { 1.9, 0 } }, at - i * 0.035)
			cu = m2 * q.tailLag
		end
		local yaw = rad(cu + q.tw * (0.35 + 0.65 * k) * sin(ph - i * 0.62)) - tl * (0.05 + 0.05 * k)
		local pit = rad(q.tp + q.tpw * sin(ph * (bank > 0.5 and 1 or 2) - i * 0.6)) + tv * 0.004 * bank
		P["Tail" .. i] = A(pit, yaw, 0)
	end
	if bank < 0.5 then
		for i = 1, 7 do -- lay the tail along the floor joint by joint
			local floor = 2.6 - i * 0.24
			local y = B.fk(rig, P, "Tail" .. (i + 1)).Position.Y
			if y < floor then
				local a = math.asin(math.clamp((floor - y) / 4, 0, 0.9))
				P["Tail" .. i] = A(-a, 0, 0) * P["Tail" .. i]
				P["Tail" .. (i + 1)] = A(a * 0.95, 0, 0) * P["Tail" .. (i + 1)]
			end
		end
	end
	-- legs
	local tuck, reach = q.tuck, q.reach
	local function leg(side, sx, f, pre)
		local x, y, z, p = q[pre .. "x"], q[pre .. "y"], q[pre .. "z"], q[pre .. "p"]
		local rest = f and V3(4.9 * sx, 2.1, -6.6) or V3(4.8 * sx, 1.3, 7.3)
		local g = rest + V3(x * sx, y, z)
		local hang = f and V3(4.6 * sx, 9.2 - 5 * reach, -2.8 - 3 * reach) or V3(4.2 * sx, 9.4 - 6 * reach, 15.5 - 5 * reach)
		hang += V3(0, sin(t * 2.3 + sx) * 0.3, sin(t * 1.9 + sx * 2) * 0.3)
		local target = g:Lerp(M * hang, tuck)
		local bodyR = B.rotOf(M)
		if f then
			B.ik(rig, P, "Shoulder" .. side, "Elbow" .. side, "Hand" .. side, target, bodyR * V3(0.35 * sx, 0.1, 1))
			B.setRot(rig, P, "Hand" .. side, (A(rad(p), 0, 0)):Lerp(bodyR * A(rad(-62 + 30 * reach), 0, 0), tuck))
		else
			local mr = A(rad(p * 0.8 - 8 * (q.y < -4 and 1 or 0)), 0, 0):Lerp(bodyR * A(rad(-118 + 62 * reach), 0, 0), tuck)
			B.ik(rig, P, "Hip" .. side, "Knee" .. side, "Hock" .. side, target + mr * V3(0, 2.6, 2.3), bodyR * V3(0.45 * sx, 0.25, -1))
			B.setRot(rig, P, "Hock" .. side, mr)
			B.setRot(rig, P, "Toes" .. side, A(rad(p < 0 and -y * 9 or p), 0, 0):Lerp(bodyR * A(rad(-84 + 30 * reach), 0, 0), tuck))
		end
	end
	leg("R", 1, true, "fr")
	leg("L", -1, true, "fl")
	leg("R", 1, false, "hr")
	leg("L", -1, false, "hl")
	-- wings
	wing(P, "R", q.wf, q.we - turn * 5 * bank, q.w2, q.w3, q.wt, q.ws, q.billow)
	wing(P, "L", q.wf + q.wfd, q.we + q.wed + turn * 5 * bank, q.w2 + q.w2d, q.w3, q.wt, q.ws, q.billow)
	B.apply(rig, P)
	-- inner fire
	local hot, cold = HOT[kind] or HOT.cinder, COLD[kind] or COLD.cinder
	local extra = s.attr("Glow") or 0
	local flick = 1 + 0.08 * sin(t * 17) + 0.06 * sin(t * 29)
	for slot, v in { glow = q.gT, glow_neck = q.gN, glow_chest = q.gC } do
		local k = math.clamp((v + extra) * flick, 0, 1) * (1 - q.dead)
		B.setGlow(rig, slot, Color3.new(lerp(cold[1], hot[1], k), lerp(cold[2], hot[2], k), lerp(cold[3], hot[3], k)))
	end
	if kind == "cinder" then
		local k = math.clamp(0.42 + 0.7 * q.gC + 0.1 * sin(t * 1.25), 0, 1) * (1 - 0.88 * q.dead) * flick
		B.setGlow(rig, "cracks", Color3.new(min(1, 0.12 + 0.95 * k), min(1, 0.03 + 0.34 * k * k), 0.02 + 0.07 * k * k))
	end
end
