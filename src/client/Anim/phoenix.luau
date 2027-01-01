--!nonstrict
-- THE PHOENIX. Owner: creatures. Stands 4 studs, 12 across the wings, plumes trail 4. Look.groups {form="dying"|"reborn"}; if Look says nothing the anim picks: huddle/flicker/hop = dying, the rest = reborn.
-- Anim names (seconds):
--   dying: huddle(loop, sunk on the ground, shivers, one eye on you) flicker(loop, the light almost goes, coughs) hop(loop, dragging a wing; move ≤ 3)
--   rebirth(5 → idle: shakes, goes out at 1.5, silence, at 2.0 the new bird bursts up: play your FX at 2.0; changes the form itself) 
--   reborn: idle(loop, perched) walk(loop) call(2.2 → idle, sound at 0.4) give(3 → idle: draws a plume from its own tail and holds it out from 1.7 at bone Jaw) bow(2.4 → idle) sleep(loop) offer(loop: wings opened and lifted as on a shield, burning: it is asking you something)
--   takeoff(1.1 → fly; off the ground at 0.35) fly(loop) glide(loop) hover(loop) land(1.1 → idle; feet down at 0.6)
-- Attributes: LookAt, Heat 0..1 (dying: how much ember is left; reborn: brightness; default 1). Fly along +speed with the actor; banks into turns by itself. Mount bones: Head, Jaw (beak), Body, Tail, HandR/L.
local B = require("./_beast")
local Wing = require("./_wing")
local SHUT = { lie = Vector3.new(-0.02, -0.40, 1), out = Vector3.new(1, 0.36, 0.10), arm = Vector3.new(0.20, -0.55, 1), fore = Vector3.new(0.10, 0.36, -1), hand = Vector3.new(-0.02, -0.38, 1), sink = 0.10 }
local V3, A, CF = Vector3.new, CFrame.Angles, CFrame.new
local sin, cos, rad, min, max, pi, abs, floor = math.sin, math.cos, math.rad, math.min, math.max, math.pi, math.abs, math.floor
local ss, keys, bump, lerp = B.ss, B.keys, B.bump, B.lerp
local function defaults()
	return {
		x = 0, y = 0, z = 0, pitch = 0, yaw = 0, roll = 0, n1 = 0, n2 = 0, ny = 0, hp = 0, hy = 0, hr = 0, jaw = 0, lid = 0.05, look = 1, crest = 0, nd = 0, -- nd: neck drawn down into the shoulders
		-- wings: f 1 folded .. 0 spread, e raise, e2 outer joints, tw twist (leading edge down +), droop of the left one
		f = 1, e = 0, e2 = 0, tw = 0, dl = 0, tail = 0, fan = 0, pl = 0,
		frx = 0, fry = 0, frz = 0, frp = 0, flx = 0, fly = 0, flz = 0, flp = 0, tuck = 0, heat = 0.8, shiver = 0,
	}
end
local ANIM = {}
local function saccade(t, seed, rate, amp) -- birds look in stops, not in sweeps
	local i = floor(t * rate)
	local k = ss(0, 0.12, (t * rate) % 1)
	return (lerp(B.hash(i - 1 + seed), B.hash(i + seed), k) * 2 - 1) * amp
end
function ANIM.idle(q, c)
	local t = c.t
	local b = sin(t * 1.7)
	q.pitch = 7 + b * 0.7 -- carried forward, as an eagle stands
	q.y = -0.04 + b * 0.015
	q.n1, q.n2 = 9 - b, 5
	q.ny = saccade(t, c.seed, 0.75, 38)
	q.hy = q.ny
	q.hr = saccade(t, c.seed + 5, 0.75, 16)
	q.hp = saccade(t, c.seed + 9, 0.75, 9) - 3
	q.crest = 6 * b + 22 * bump(0, 0.15, 0.7, 1.2, t % 6.1)
	local r = bump(0, 0.2, 0.8, 1.2, (t + 3) % 11) -- rouses: everything stands out and is shaken into place
	q.f = 1 - 0.13 * r
	q.e = 6 * r + sin(t * 38) * 5 * r
	q.roll = sin(t * 38) * 2.5 * r
	q.tail, q.fan = -8 - b, 0.1 + 0.6 * r
	q.heat = 0.85 + 0.12 * b
end
-- it asks you something: wings opened and lifted as on a shield, tail fanned up behind, low on its legs, burning. Loops
function ANIM.offer(q, c)
	local t = c.t
	ANIM.idle(q, c)
	local k = ss(0, 1.1, c.at)
	local b, b2 = sin(t * 1.25), sin(t * 1.25 - 0.9)
	q.y = lerp(q.y, -0.42 + 0.03 * b, k)
	q.pitch = lerp(q.pitch, 34, k)
	q.n1, q.n2 = lerp(q.n1, 14 + b, k), lerp(q.n2, -26, k)
	q.hy, q.ny, q.hr = q.hy * (1 - k), q.ny * (1 - k), q.hr * (1 - k * 0.6)
	q.hp = lerp(q.hp, -8, k)
	q.f = 1 - 0.95 * k
	q.e, q.e2, q.tw = (25 + 4 * b) * k, (16 + 6 * b2) * k, -24 * k
	q.crest = lerp(q.crest, 34 + 4 * b, k)
	q.tail, q.fan = lerp(q.tail, 74, k), lerp(q.fan, 1.6, k)
	q.lid = 0.02
	q.heat = 0.95 + (0.34 + 0.08 * b) * k
end
function ANIM.sleep(q, c)
	local b = sin(c.t * 1.05)
	ANIM.idle(q, c)
	q.f, q.e, q.roll = 1, 0, 0
	q.look = 0
	q.y = -0.42 + b * 0.02
	q.n1, q.n2 = 26, 34
	q.nd = 0.9
	q.ny, q.hy, q.hp, q.hr = 100, 158, -40, 0 -- beak in its own back feathers
	q.lid = 1
	q.crest = -20
	q.heat = 0.4 + 0.15 * b
end
function ANIM.walk(q, c)
	local w = c.ph * 2 * pi
	ANIM.idle(q, c)
	for i, n in { "fr", "fl" } do
		local f, u = B.step(c.ph + (i - 1) * 0.5, 0.6)
		q[n .. "z"], q[n .. "y"], q[n .. "p"] = -f * 1.15, u * 0.34, -u * 40
	end
	q.y = -0.08 + 0.05 * cos(w * 2)
	q.roll = sin(w) * 5
	q.yaw = cos(w) * 5
	-- the head stays where it was, then catches up
	q.n1 = -10 + 11 * sin(w * 2)
	q.n2 = -4 - 8 * sin(w * 2)
	q.tail = -10 + sin(w * 2) * 3
end
function ANIM.huddle(q, c)
	local t = c.t
	local b = sin(t * 2.6)
	local sh = max(0, sin(t * 0.8)) ^ 2
	q.shiver = 0.4 + sh
	q.y = -1.04 + b * 0.02
	q.pitch = 6 + b
	q.n1, q.n2, q.nd = 24, -26, 1
	q.ny = saccade(t, c.seed, 0.3, 14)
	q.hy, q.hr = q.ny, 9 + saccade(t, c.seed + 2, 0.3, 8)
	q.hp = -17 + b * 1.5
	q.lid = 0.45 + 0.2 * b
	q.f, q.e, q.dl = 0.95, -4, 1
	q.tail, q.fan = -4, 0
	q.crest = -14
	q.look = 0.5
	q.heat = 0.5 + 0.14 * b
end
function ANIM.flicker(q, c)
	local t = c.t
	ANIM.huddle(q, c)
	local u = t % 5.2
	local cough = bump(0.5, 0.62, 0.66, 0.85, u) + bump(1.0, 1.1, 1.14, 1.35, u) + 0.8 * bump(1.5, 1.6, 1.64, 1.9, u)
	local gone = bump(2.2, 3, 3.9, 4.4, u)
	q.pitch -= 14 * cough
	q.y += 0.12 * cough - 0.06 * gone
	q.nd = 1 - 0.7 * cough
	q.n1 -= 24 * cough + 12 * gone
	q.n2 -= 10 * cough + 16 * gone
	q.hp = lerp(q.hp, -58, gone) - 10 * cough
	q.jaw = 26 * cough
	q.lid = max(q.lid, gone, cough)
	q.e = -4 + 22 * cough - 4 * gone
	q.f -= 0.1 * cough
	q.look = 0.5 * (1 - gone)
	q.shiver = 1.2 * (1 - gone)
	q.heat = max(0, 0.4 * (1 - gone) * (0.6 + 0.4 * sin(t * 21) * sin(t * 8)) + cough * 0.7)
end
function ANIM.hop(q, c)
	local w = c.ph
	ANIM.huddle(q, c)
	local j = max(0, sin(w * 2 * pi))
	q.y = -0.62 + 0.38 * j
	q.fry, q.fly = 0.3 * j, 0.24 * j
	q.pitch = 12 - 8 * j
	q.f = 0.86 - 0.1 * j
	q.e = 16 * j - 6
	q.hp = -8
	q.lid = 0.25
	q.dl = 2.2
	q.shiver = 0.4
end
function ANIM.rebirth(q, c)
	local t = c.at
	if t < 2 then
		ANIM.flicker(q, { t = 0.4, seed = c.seed })
		local a = ss(0, 1.3, t)
		local out = ss(1.35, 1.6, t)
		q.shiver = 3 * a * (1 - out)
		q.y = -1.06 + sin(t * 40) * 0.02 * a - 0.12 * out
		q.heat = (0.5 + 0.9 * a * (0.7 + 0.3 * sin(t * 33))) * (1 - out) + 1.4 * ss(1.93, 2, t)
		q.n1, q.n2 = 30 - 40 * out, -22 - 22 * out
		q.hp = lerp(-17, -64, out)
		q.lid = max(0.5, out)
		q.e, q.jaw = 8 * a * (1 - out), 14 * a * (1 - out)
		q.look = 0
		return
	end
	local u = t - 2
	ANIM.idle(q, c)
	local k = keys({ { 0, 0 }, { 0.32, 1, "out" }, { 1.5, 0.96 }, { 2.7, 0 } }, u) -- wings, neck and all, straight up
	local grow = keys({ { 0, 0 }, { 0.4, 1.08, "out" }, { 0.8, 1 } }, u)
	q.y = lerp(-1.05, q.y + 0.1 * k, grow)
	q.pitch = lerp(16, 42, k)
	q.f = 1 - k
	q.e = 52 * k + 9 * sin(u * 7) * k
	q.e2 = 14 * k + 7 * sin(u * 7 - 0.8) * k
	q.tw = -20 * k
	q.n1, q.n2 = lerp(q.n1, 6, k), lerp(q.n2, 10, k)
	q.hp = lerp(q.hp, 34, k)
	q.hy, q.ny, q.hr = q.hy * (1 - k), q.ny * (1 - k), q.hr * (1 - k)
	q.jaw = 34 * bump(0.1, 0.3, 1.2, 1.7, u)
	q.crest = 40 * k
	q.tail, q.fan = -8 + 14 * k, k
	q.look = 1 - k
	q.lid = 0
	q.heat = 0.9 + 0.5 * k
end
function ANIM.call(q, c)
	local t = c.at
	ANIM.idle(q, c)
	local a, k = bump(0, 0.28, 0.32, 0.5, t), bump(0.3, 0.5, 1.5, 2, t)
	q.look = 1 - max(a, k)
	q.n1, q.n2 = 4 - 24 * a + 4 * k, 3 - 12 * a + 12 * k
	q.hp = -16 * a + 30 * k
	q.hy, q.ny, q.hr = 0, 0, sin(t * 24) * 3 * k
	q.jaw = 4 + 36 * k
	q.f = 1 - 0.3 * k
	q.e = 14 * k + sin(t * 24) * 2 * k
	q.pitch = 16 - 8 * a + 12 * k
	q.crest = 38 * k
	q.fan = k
	q.heat = 0.85 + 0.5 * k
end
function ANIM.bow(q, c)
	local k = bump(0, 0.7, 1.5, 2.2, c.at)
	ANIM.idle(q, c)
	q.look = 1 - k
	q.pitch = 16 - 34 * k
	q.y -= 0.18 * k
	q.n1, q.n2 = lerp(q.n1, -18, k), lerp(q.n2, -10, k)
	q.hp, q.hy, q.ny = lerp(q.hp, -50, k), q.hy * (1 - k), q.ny * (1 - k)
	q.f, q.e, q.e2 = 1 - k * 0.92, 10 * k, 8 * k
	q.lid = lerp(0.05, 0.8, k)
	q.fan = k
	q.frz = -0.3 * k
end
function ANIM.give(q, c)
	local t = c.at
	ANIM.idle(q, c)
	local back, out = bump(0, 0.55, 0.85, 1.3, t), bump(1.2, 1.7, 2.5, 3, t)
	local tug = bump(0.7, 0.8, 0.82, 0.95, t)
	q.look = 0
	q.yaw = -18 * back
	q.ny = -120 * back
	q.hy = -165 * back
	q.n1, q.n2 = 4 + 22 * back - 26 * out, 3 + 30 * back - 14 * out
	q.hp = -34 * back + 12 * tug + 2 * out
	q.hr = 6 * out
	q.jaw = 16 * bump(0.35, 0.5, 0.58, 0.68, t) + 3 * out
	q.f = 1 - 0.35 * back
	q.e = 16 * back
	q.tail, q.fan = -8 + 22 * back, back
	q.pitch = 16 - 10 * out
	q.lid = 0.05 + 0.5 * tug
	q.heat = 0.9 + 0.3 * out
end
-- one wing beat; ph 0..1, down 0–.45, up .45–1 (wing half folded on the way up, tips trailing)
local function beat(q, ph, amp, fold)
	local w = ph * 2 * pi
	local s = cos(w)
	q.e = s * amp + 6
	q.e2 = cos(w - 1.05) * amp * 0.62
	q.tw = sin(w) * 15
	local up = ss(0.42, 0.62, ph) * (1 - ss(0.82, 1, ph))
	q.f = fold * up
	return s, sin(w)
end
function ANIM.fly(q, c)
	local s, d = beat(q, c.fl, 40, 0.34)
	q.pitch = 4 + s * 2
	q.y = -d * 0.24
	q.n1, q.n2 = -34 + s * 2, -24
	q.hp = -2 - s
	q.hy = saccade(c.t, c.seed, 0.5, 14)
	q.tuck, q.crest = 1, -34
	q.tail, q.fan = 2 - s * 6, 0.25
	q.pl = 1
	q.heat = 1 + 0.15 * d
end
function ANIM.glide(q, c)
	local t = c.t
	q.f, q.e, q.e2 = 0.02, 9 + sin(t * 1.1) * 2, 6 + sin(t * 1.9) * 2.4
	q.tw = sin(t * 0.8) * 3
	q.roll = sin(t * 0.6) * 5
	q.pitch = 1
	q.n1, q.n2 = -34, -24
	q.hy, q.hp = saccade(t, c.seed, 0.45, 26), -5
	q.tuck, q.crest = 1, -34
	q.tail, q.fan, q.pl = 0, 0.6 + 0.2 * sin(t), 1
	q.heat = 0.95
end
function ANIM.hover(q, c)
	local s, d = beat(q, (c.fl * 1.0) % 1, 46, 0.4)
	q.pitch = 46 + s * 4
	q.y = -d * 0.3
	q.n1, q.n2 = -26, -22
	q.hp = -4
	q.tuck = 0.45
	q.tail, q.fan, q.pl = -26, 1, 0.3
	q.heat = 1.05
end
function ANIM.takeoff(q, c)
	local t = c.at
	ANIM.idle(q, c)
	local cr = bump(0, 0.2, 0.24, 0.36, t)
	local k = ss(0.22, 0.42, t)
	local g = ss(0.6, 1.1, t)
	q.y = lerp(q.y - 0.42 * cr, 0.25, k)
	local fl = keys({ { 0, 0.55 }, { 0.26, 1, "out" }, { 0.55, 1.5 }, { 1.1, 2 } }, t) % 1
	local z = {}
	for a, b in q do z[a] = b end
	beat(z, fl, 58, 0.4)
	q.f, q.e, q.e2, q.tw = lerp(q.f, z.f, ss(0.05, 0.25, t)), z.e * ss(0.05, 0.25, t), z.e2 * ss(0.05, 0.25, t), z.tw
	q.pitch = lerp(16 - 14 * cr + 34 * k, 6, g)
	q.n1, q.n2 = lerp(q.n1, -30, k), lerp(q.n2, -22, k)
	q.hp, q.hy, q.ny, q.hr = lerp(6, -2, g), 0, 0, 0
	q.tuck = ss(0.42, 0.95, t)
	q.fry, q.fly = 0, 0
	q.tail, q.fan, q.pl = -14 * k, k, g
	q.heat = 1.2
end
function ANIM.land(q, c)
	local t = c.at
	local k = ss(0.5, 0.72, t) -- on the ground
	local d = ss(0.7, 1.05, t)
	local z = {}
	for a, b in q do z[a] = b end
	beat(z, (t * 3.1 + 0.2) % 1, 50, 0.3)
	ANIM.idle(q, c)
	q.f, q.e, q.e2, q.tw = lerp(z.f, 1, d), lerp(z.e, 0, d), lerp(z.e2, 0, d), lerp(z.tw - 18, 0, d)
	q.pitch = lerp(56, 7, ss(0.4, 0.95, t))
	q.y = q.y - 0.42 * bump(0.56, 0.68, 0.7, 1, t)
	q.n1, q.n2 = lerp(-26, q.n1, k), lerp(-20, q.n2, k)
	q.hy, q.ny, q.hr = q.hy * d, q.ny * d, q.hr * d
	q.tuck = 0.4 * (1 - ss(0.1, 0.5, t))
	q.frz, q.flz = -0.35 * (1 - k), -0.25 * (1 - k)
	q.tail, q.fan = lerp(-30, -8, d), 1 - d * 0.9
end
local LEN = { rebirth = 5, call = 2.2, give = 3, bow = 2.4, takeoff = 1.1, land = 1.1 }
local NEXT = { takeoff = "fly" }
local FADE = { rebirth = 0.15, call = 0.1, takeoff = 0.06, land = 0.2, fly = 0.18, glide = 0.45, hover = 0.35, idle = 0.25, walk = 0.2, huddle = 0.7, flicker = 0.4, hop = 0.2, sleep = 1.2 }
local DYING = { huddle = true, flicker = true, hop = true }
local COLD, HOT, WHITE = { 0.2, 0.1, 0.08 }, { 1, 0.42, 0.13 }, { 1, 0.86, 0.5 }
-- where each feathered part lies when the wing is shut, in the body's space (right side)

return function(rig, s, t, dt)
	if not rig.d.bones.WTipR then return end -- the old still model: its wings fold another way
	dt = min(dt, 0.1)
	local mem, P = rig.mem, {}
	local bones = rig.d.bones
	local size = rig.scale or 1
	local name, at = s.anim, s.animT
	if LEN[name] and at > LEN[name] then name = NEXT[name] or "idle" end
	if not ANIM[name] then name = "idle" end
	-- which bird
	if mem.fixed == nil then mem.fixed = rig.look.groups and rig.look.groups.form or false end
	local form = (name == "rebirth" and (at < 2 and "dying" or "reborn")) or (DYING[name] and "dying") or mem.fixed or "reborn"
	if name ~= "rebirth" and mem.fixed == "dying" and mem.shown ~= "reborn" and name == "idle" then form = "dying" end
	if mem.shown ~= form then
		if not (rig.look.groups and rig.look.groups.form == form) then rig:showGroup("form", form) end
		mem.shown = form
		mem.cols = nil -- new parts, new colours
	end
	local v = s.speed / size
	mem.ph = ((mem.ph or 0) + dt * (name == "hop" and 1.5 or max(v, 1) / 1.9)) % 1
	mem.fl = ((mem.fl or 0) + dt * (name == "hover" and 2.5 or 1.9)) % 1
	local q = defaults()
	ANIM[name](q, { t = t + s.seed, at = at, ph = mem.ph, fl = mem.fl, seed = s.seed })
	B.mix(mem, name, q, FADE[name] or 0.3, dt)
	local turn, climb = B.motion(mem, s, dt)
	local air = ss(0.3, 1, q.tuck)
	local sh = q.shiver
	local body = CF(q.x + sin(t * 52) * 0.008 * sh, q.y, q.z) * A(rad(q.pitch + math.clamp(climb * 2.2, -34, 34) * air), rad(q.yaw), rad(q.roll + sin(t * 47) * 0.9 * sh) + math.clamp(turn * 0.42, -0.9, 0.9) * air)
	P.Body = body
	local headPos = mem.headPos or V3(0, 3.4, -0.9)
	local ly, lp, ok = B.gaze(s, headPos, s.lookAt, rad(130), rad(60), size)
	local lw = (s.lookAt and ok) and q.look or 0
	-- gaze jumps too
	mem.lt = (mem.lt or 0) - dt
	if mem.lt <= 0 or abs(ly - (mem.ly or 0)) > 0.5 then
		mem.lt, mem.ly, mem.lp = 0.35 + 0.5 * B.hash(floor(t * 3) + s.seed), ly, lp
	end
	local gy, gp = B.spring(mem, "gy", mem.ly * lw, 420, 34, dt), B.spring(mem, "gp", mem.lp * lw, 420, 34, dt)
	local ny = rad(q.ny) * (1 - lw) + gy * 0.6
	P.Neck1 = CF(0, -0.3 * q.nd, 0.06 * q.nd) * A(rad(q.n1), 0, 0) * A(0, ny * 0.45, 0)
	P.Neck2 = CF(0, -0.32 * q.nd, 0) * A(rad(q.n2), 0, 0) * A(0, ny * 0.4, 0)
	B.setRot(rig, P, "Head", A(0, rad(q.yaw + q.hy) * (1 - 0.9 * lw) + gy, 0) * A(rad(q.hp) * (1 - 0.6 * lw) + gp + math.clamp(climb * 0.02, -0.3, 0.3) * air, 0, rad(q.hr) + sin(t * 55) * 0.02 * sh))
	mem.headPos = B.fk(rig, P, "Head").Position
	P.Jaw = A(-rad(max(0, q.jaw)), 0, 0)
	local cr = B.spring(mem, "crest", q.crest, 170, 10, dt)
	P.Crest = A(rad(24 - cr), 0, 0) -- it lies back; it rises when she calls
	local lid = math.clamp(max(q.lid, B.blink(t, s.seed, 3.4)), 0, 1)
	for _, n in { "R", "L" } do
		local sx = n == "R" and 1 or -1
		P["Lid" .. n] = CFrame.fromAxisAngle(V3(cos(1.2), 0, sin(1.2) * sx), -rad(74 * lid))
	end
	Wing.set(rig, P, { fold = q.f, up = q.e, bend = q.e2, twist = q.tw, lag = (q.dl or 0) * -9, fan = 5 * (1 - q.f) }, SHUT)
	-- tail and plumes: streamers in flight, a train on the ground
	local bodyPitch = q.pitch + math.clamp(climb * 2.2, -34, 34) * air
	P.Tail = A(rad(q.tail), -turn * 0.12 * air, 0)
	local pl = B.spring(mem, "plume", V3(bodyPitch + q.tail, turn * 26, q.y * 30), 22, 4, dt)
	local hang = lerp(-18, 0, q.pl) -- on the ground they arch down behind it
	for i, n in { "C", "R", "L" } do
		local sx = i == 2 and 1 or i == 3 and -1 or 0
		local wv = sin(t * (1.3 + 2.2 * q.pl) - i * 0.7)
		local level = -math.clamp(pl.X, -60, 60) * lerp(0.5, 0.92, q.pl)
		P["Plume" .. n] = A(rad(level * 0.62 - hang * 0.45 + wv * 3 - math.clamp(climb * 1.2, -16, 16)), rad(-pl.Y * 0.4) + rad(12 * q.fan) * sx, 0)
		P["Tip" .. n] = A(rad(level * 0.38 + hang * 0.5 + sin(t * (1.3 + 2.2 * q.pl) - i * 0.7 - 1.1) * lerp(5, 11, q.pl)), rad(-pl.Y * 0.5 + sin(t * 1.1 + i) * 4) + rad(8 * q.fan) * sx, 0)
	end
	-- legs
	for _, n in { "R", "L" } do
		local sx, k = n == "R" and 1 or -1, n == "R" and "fr" or "fl"
		local rest = bones["Foot" .. n].pos
		local foot = V3(rest.X + q[k .. "x"] * sx, rest.Y + q[k .. "y"], rest.Z + q[k .. "z"])
		local low = max(0, -q.y - 0.35)
		local slope = A(rad(-low * 62 - q[k .. "y"] * 40), 0, 0)
		local fr = A(rad(q[k .. "p"]), rad(-14 * sx), 0)
		local bc = B.fk(rig, P, "Body")
		if q.tuck > 0 then
			local tb = bc * CF(-bones.Body.pos)
			foot = foot:Lerp(tb * V3(0.24 * sx, 1.28, 1.25), q.tuck)
			slope = slope:Lerp(B.rotOf(bc) * A(rad(-74), 0, 0), q.tuck)
			fr = fr:Lerp(B.rotOf(bc) * A(rad(-95), 0, 0), q.tuck)
		end
		local tars = foot + slope * (bones["Tars" .. n].pos - rest)
		B.ik(rig, P, "Thigh" .. n, "Shin" .. n, "Tars" .. n, tars, V3(0.35 * sx, 0.1, -1))
		B.setRot(rig, P, "Tars" .. n, slope)
		B.setRot(rig, P, "Foot" .. n, fr)
	end
	B.apply(rig, P)
	-- fire
	local heat = q.heat * (tonumber(s.attr("Heat")) or 1)
	local g = math.clamp(heat * (0.9 + 0.1 * sin(t * 9.7) * sin(t * 4.1)), 0, 1.4)
	local e = min(1, g)
	local w = math.clamp(if form == "reborn" then max(0, g - 1.05) else g - 0.9, 0, 1)
	local function heatOf(cold, hot, k) return Color3.new(lerp(lerp(cold[1], hot[1], k), WHITE[1], w), lerp(lerp(cold[2], hot[2], k), WHITE[2], w), lerp(lerp(cold[3], hot[3], k), WHITE[3], w)) end
	if form == "dying" then B.setGlow(rig, "ember", heatOf(COLD, HOT, e)) return end
	-- three heats, each breathing in its own time, as a bed of coals does: the quills, the inner barbs, the skin under them
	B.setGlow(rig, "flame", heatOf(COLD, { 1, 0.66, 0.24 }, e * (0.92 + 0.08 * sin(t * 7.3))))
	B.setGlow(rig, "blaze", heatOf(COLD, { 0.96, 0.32, 0.07 }, e * (0.86 + 0.14 * sin(t * 3.1 + 1))))
	B.setGlow(rig, "coal", heatOf({ 0.07, 0.03, 0.03 }, { 0.66, 0.17, 0.05 }, e * (0.75 + 0.25 * sin(t * 1.7 + 2))))
end
