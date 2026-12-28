--!nonstrict
-- THE WALKING TREE, ~33 studs; trunk 3.5 wide, roots reach 7. Owner: creatures. Look.groups {seam="on"} = the one with light in its grain.
-- Anim names (seconds): rooted(loop: a tree. Only the twigs know there is a wind) frozen(loop: CAUGHT. Stops dead in whatever step it was in; after 3 s the lids close. Go rooted ↔ frozen ↔ creep freely)
--   uproot(1.8 → idle: roots pull out one after another) idle(loop, stood up on its roots) creep = walk(loop, seven roots; steps follow the real speed, best 2–9) run(loop, crashing, ≤ 16)
--   reach(loop: bends down, long hand to Aim or LookAt, fingers working) lash(1.3 → idle; the branch sweeps through at 0.55–0.7; attribute Side = 1 its right arm, -1 its left)
--   plant(1.6 → rooted) hurt(0.8 → idle) offer(loop: kneels, opens its hands, the seam burns; the heartwood is at bone Heart height ~5) die(3.2, holds: the light goes, boughs sink)
-- Attributes: LookAt (eyes and, when it walks, the lean), Aim, Side, Glow (0..1.3 overrides the seam), Mood ("angry" opens the mouth).
-- Mount bones: Heart (front of the trunk, 5 up), HandR/L (twig hand), Jaw, Base, EyeR/L.
local B = require("./_beast")
local V3, A, CF = Vector3.new, CFrame.Angles, CFrame.new
local sin, cos, rad, min, max, pi = math.sin, math.cos, math.rad, math.min, math.max, math.pi
local ss, keys, bump, lerp = B.ss, B.keys, B.bump, B.lerp
local N = 7
local function defaults()
	return {
		x = 0, y = 0, z = 0, pitch = 0, yaw = 0, roll = 0, tp = 0, tr = 0, ty = 0, up = 0, -- up: 0 planted .. 1 stood on its roots
		arch = 0, wind = 1, lid = 1, maw = 0, glow = 0.7, look = 0, gait = 0, step = 5, lift = 1.6, pull = 0,
		-- arms: a = weight of the hand target (chest space of the resting tree), otherwise the bough just sways; s shoulder pitch/roll offsets
		ra = 0, rx = 4, ry = 9, rz = -8, rc = 0, la = 0, lx = -4, ly = 9, lz = -8, lc = 0, sag = 0,
	}
end
local ANIM = {}
function ANIM.rooted() end
function ANIM.idle(q, c)
	local t = c.t
	q.up, q.look, q.lid, q.arch = 1, 0.6, 0.12, 1
	q.x = sin(t * 0.6) * 0.18
	q.roll = sin(t * 0.6) * 1.1
	q.tp = -2 + sin(t * 0.45) * 0.8
	q.y = sin(t * 0.9) * 0.1
	q.glow = 0.75 + 0.2 * sin(t * 1.2)
	q.rc, q.lc = 0.2 + 0.2 * sin(t * 1.3), 0.2 + 0.2 * sin(t * 1.1 + 2)
end
function ANIM.creep(q, c)
	local w = c.ph * 2 * pi
	ANIM.idle(q, c)
	q.gait = 1
	q.y = 0.12 * sin(w * 2)
	q.pitch = -3 + sin(w * 2 + 0.6) * 0.8
	q.roll = sin(w) * 2.2
	q.yaw = cos(w) * 2.5
	q.tp, q.tr = -4 + sin(w * 2 - 0.8) * 1.2, -sin(w - 0.7) * 2.2
	q.ra, q.la = 0.35, 0.35
	q.rx, q.ry, q.rz = 6.4, 16 + sin(w) * 1.1, -5
	q.lx, q.ly, q.lz = -6.4, 14.6 - sin(w) * 1.1, -5
	q.maw = 0.15
end
ANIM.walk = ANIM.creep
function ANIM.run(q, c)
	local w = c.ph * 2 * pi
	ANIM.creep(q, c)
	q.pitch, q.tp = -8 + sin(w * 2) * 2, -9 + sin(w * 2 - 0.8) * 3
	q.roll, q.tr = sin(w) * 4.5, -sin(w - 0.8) * 5
	q.y = -0.2 + 0.4 * sin(w * 2)
	q.step, q.lift = 6.6, 2.6
	q.ra, q.la, q.rz, q.lz = 0.75, 0.75, -9, -9
	q.ry, q.ly = 14 + sin(w) * 2, 13 - sin(w) * 2
	q.rc, q.lc = -0.3, -0.3
	q.maw, q.glow, q.lid = 0.8, 1.1, 0
end
function ANIM.uproot(q, c)
	local t = c.at
	local k = keys({ { 0, 0 }, { 0.35, 0.16 }, { 0.5, 0.1 }, { 1.15, 1.08 }, { 1.6, 1 } }, t)
	ANIM.idle(q, c)
	q.up = k
	q.pull = t
	q.arch = ss(0.3, 1.2, t)
	local h = bump(0, 0.3, 0.9, 1.5, t)
	q.roll = sin(t * 9) * 2.4 * h
	q.tr = sin(t * 9 - 1) * 2.6 * h
	q.tp = 5 * bump(0.4, 0.95, 1.05, 1.6, t) - 2
	q.lid = 1 - ss(0.1, 0.35, t) * 0.95
	q.glow = 0.7 + 0.6 * h
	q.maw = h * 0.7
	q.ra, q.la = 0.4 * h, 0.4 * h
	q.rx, q.ry, q.lx, q.ly, q.rz, q.lz = 9, 15, -9, 14, -2, -2
end
function ANIM.plant(q, c)
	local t = c.at
	local k = 1 - keys({ { 0, 0 }, { 0.8, 1.05, "in" }, { 1.05, 0.98 }, { 1.4, 1 } }, t)
	ANIM.idle(q, c)
	q.up, q.arch = k, k
	q.look *= max(0, k)
	q.lid = ss(0.6, 1.5, t)
	q.x, q.roll, q.tp = q.x * k, sin(t * 11) * 1.4 * bump(0.3, 0.8, 0.9, 1.5, t), -4 * bump(0.6, 0.9, 1, 1.5, t)
	q.glow = 0.7
end
function ANIM.reach(q, c)
	local t = c.t
	ANIM.idle(q, c)
	local k = ss(0, 1.4, c.at)
	q.pitch, q.tp = -7 * k, -13 * k
	q.y = -0.5 * k
	q.maw = 0.35 + 0.15 * sin(t * 1.7)
	q.lid = 0
	local a = c.aim
	local g = 0.5 + 0.5 * sin(t * 1.1)
	local R = a.X >= 0
	local x, y, z = math.clamp(a.X, -9, 9), math.clamp(a.Y, 2.5, 16), math.clamp(a.Z, -15, -6)
	-- the hand stops short, thinks, and comes on again
	local far = lerp(0.82, 1, g)
	if R then
		q.ra, q.rx, q.ry, q.rz, q.rc = k, x, y + 2.6 + sin(t * 1.9) * 0.4, z * far + 3, 0.5 * sin(t * 2.6) - 0.2
		q.la, q.lx, q.ly, q.lz = 0.4 * k, -8.5, 13, 3
	else
		q.la, q.lx, q.ly, q.lz, q.lc = k, x, y + 2.6 + sin(t * 1.9) * 0.4, z * far + 3, 0.5 * sin(t * 2.6) - 0.2
		q.ra, q.rx, q.ry, q.rz = 0.4 * k, 8.5, 14, 3
	end
	q.ty = math.clamp(-a.X * 1.6, -14, 14) * k
	q.look = 1
end
function ANIM.lash(q, c)
	local t = c.at
	ANIM.idle(q, c)
	local a, d = bump(0, 0.4, 0.45, 0.62, t), bump(0.42, 0.66, 0.8, 1.25, t)
	local sw = keys({ { 0.45, 0 }, { 0.8, 1, "out" } }, t)
	q.lid, q.look = 0, 1
	q.maw = max(a, d)
	q.ty = (-20 * a + 26 * d) * c.side
	q.tp = 5 * a - 10 * d
	q.roll = (3 * a - 4 * d) * c.side
	local p, x, y, z = max(a, d), lerp(12, -6, sw) * c.side, lerp(17, 4.5, ss(0.42, 0.62, t)), lerp(3, -9.5, ss(0.42, 0.6, t))
	if c.side > 0 then q.ra, q.rx, q.ry, q.rz, q.rc = p, x, y, z, -0.4 + 0.8 * sw else q.la, q.lx, q.ly, q.lz, q.lc = p, x, y, z, -0.4 + 0.8 * sw end
	q.glow = 0.8 + 0.6 * p
end
function ANIM.hurt(q, c)
	local k = bump(0, 0.08, 0.2, 0.8, c.at)
	ANIM.idle(q, c)
	q.tp, q.tr, q.roll = 9 * k, 7 * k, -3 * k
	q.z = 0.7 * k
	q.maw, q.lid = k, lerp(q.lid, 0.8, k)
	q.glow = 0.8 + 0.5 * sin(c.at * 50) * k
	q.wind = 1 + 6 * k
	q.rc, q.lc = -0.6 * k, -0.6 * k
end
function ANIM.offer(q, c)
	local k, t = ss(0, 2.2, c.at), c.t
	ANIM.idle(q, c)
	q.up = 1 - 0.72 * k
	q.pitch, q.tp = -5 * k, -13 * k
	q.x *= 1 - k
	q.ra, q.la = k, k
	q.rx, q.ry, q.rz = 3.9, 7.4 + sin(t * 0.8) * 0.2, -7.2
	q.lx, q.ly, q.lz = -3.9, 7.0 + sin(t * 0.8 + 0.5) * 0.2, -7.2
	q.rc, q.lc = -0.35, -0.35
	q.lid = 0.12 + 0.5 * k
	q.glow = 0.8 + k * (0.45 + 0.12 * sin(t * 1.5))
	q.look = 1 - 0.5 * k
end
function ANIM.die(q, c)
	local t = c.at
	local k = keys({ { 0.3, 0 }, { 1.5, 1, "in" }, { 1.75, 0.93 }, { 2.1, 1 } }, t)
	ANIM.idle(q, c)
	q.look = 0
	q.up, q.arch = 1 - k, 1 - k * 0.7
	q.tp, q.tr, q.roll = 8 * bump(0, 0.25, 0.4, 1, t) - 9 * k, 6 * k, 3 * k
	q.sag = ss(0.9, 3, t)
	q.lid = ss(1.2, 3, t)
	q.maw = bump(0, 0.2, 1.2, 2.6, t)
	q.glow = 0.8 * (1 - ss(0.2, 2.8, t)) * (0.7 + 0.3 * sin(t * 30))
end
local LEN = { uproot = 1.8, lash = 1.3, plant = 1.6, hurt = 0.8 }
local NEXT = { plant = "rooted" }
local FADE = { rooted = 0.9, uproot = 0.05, hurt = 0.06, lash = 0.12, reach = 0.7, creep = 0.6, walk = 0.6, run = 0.5, offer = 0.8, die = 0.15, plant = 0.4 }
local COLD, HOT = { 0.24, 0.2, 0.15 }, { 1, 0.81, 0.48 }

return function(rig, s, t, dt)
	dt = min(dt, 0.1)
	local mem = rig.mem
	local name, at = s.anim, s.animT
	if LEN[name] and at > LEN[name] then name = NEXT[name] or "idle" end
	local frozen = name == "frozen"
	if frozen and mem.last then -- not a twig moves. Then, when it thinks you have stopped looking so hard, it shuts its eyes
		mem.hold = (mem.hold or 0) + dt
		if mem.hold < 3 and mem.still or mem.hold > 4.6 then return end -- the pose stands as it is: costs nothing
		mem.still = true
		dt, t = 0, mem.t or t
		name = mem.anim
	else
		mem.hold, mem.still = nil, nil
		if frozen then name = "rooted" end
	end
	if not ANIM[name] then name = "rooted" end
	mem.t = t
	local P = {}
	local size = rig.scale or 1
	mem.ph = ((mem.ph or 0) + dt * max(s.speed, 0.6) / size / (name == "run" and 13.2 or 10)) % 1
	local q
	local function toLocal(p)
		if not p or not s.root then return nil end
		return s.root:PointToObjectSpace(p) / size
	end
	if frozen and mem.last and mem.hold then
		q = table.clone(mem.last)
		q.lid = max(q.lid, ss(3, 4.4, mem.hold))
	else
		q = defaults()
		ANIM[name](q, { t = t, at = at, ph = mem.ph, seed = s.seed, side = s.attr("Side") == -1 and -1 or 1, aim = toLocal(s.aim) or toLocal(s.lookAt) or V3(3, 5, -13) })
		B.mix(mem, name, q, FADE[name] or 0.4, dt)
	end
	local turn = B.motion(mem, s, dt)
	local ly, lp, ok = B.gaze(s, V3(0.4, 9.6, -1.8), s.lookAt, rad(60), rad(40), size)
	local lw = (s.lookAt and ok) and q.look or 0
	local gy = B.spring(mem, "gy", ly * lw, 9, 5, dt)
	local gp = B.spring(mem, "gp", min(0, lp) * lw, 9, 5, dt)
	local up = q.up
	P.Base = CF(q.x, up * 3.4 + q.y, q.z) * A(rad(q.pitch), rad(q.yaw) + gy * 0.12, rad(q.roll))
	-- wind: slow lean of the trunk, quicker the thinner the wood
	local w = q.wind
	local gust = 0.6 + 0.4 * sin(t * 0.31 + s.seed) + 0.25 * sin(t * 0.83)
	local wx, wz = sin(t * 0.7 + s.seed) * 0.35 * w * gust, cos(t * 0.53 + s.seed) * 0.3 * w * gust
	local tl = B.spring(mem, "trunk", V3(q.tp, q.ty + turn * -7, q.tr + turn * 3), 26, 6.5, dt)
	P.Trunk1 = A(rad(tl.X * 0.34 + wx * 0.4) + gp * 0.08, rad(tl.Y * 0.3) + gy * 0.14, rad(tl.Z * 0.3 + wz * 0.4))
	P.Trunk2 = A(rad(tl.X * 0.36 + wx * 0.7), rad(tl.Y * 0.4) + gy * 0.12, rad(tl.Z * 0.35 + wz * 0.7))
	P.Trunk3 = A(rad(tl.X * 0.3 + wx), rad(tl.Y * 0.3), rad(tl.Z * 0.35 + wz))
	local bl, bv = B.spring(mem, "boughs", V3(q.tp + q.pitch + q.y * 6, q.ty + q.yaw, q.tr + q.roll), 60, 4.5, dt)
	for i = 1, 5 do
		local f = 1.1 + i * 0.17
		P["Bough" .. i] = A(rad(sin(t * f + i * 2) * 1.6 * w * gust - bv.X * 0.09 - q.sag * 16), rad(-bv.Y * 0.08), rad(cos(t * f * 0.8 + i) * 1.5 * w * gust - bv.Z * 0.09 + q.sag * (i % 2 == 0 and 14 or -14)))
	end
	-- face
	local lid = math.clamp(max(q.lid, q.lid < 0.5 and dt > 0 and B.blink(t, s.seed, 7) or 0), 0, 1)
	for _, n in { "R", "L" } do
		P["Eye" .. n] = CF(math.clamp(-(ly - gy * 0.4), -0.5, 0.5) * 0.16 * (s.lookAt and 1 or 0), math.clamp(lp, -0.5, 0.4) * 0.18 * (s.lookAt and 1 or 0), 0)
		P["Lidup" .. n] = CF(0, 0.3 * (1 - lid), 0.2 * (1 - lid)) * A(rad(24 * (1 - lid)), 0, 0)
		P["Lidlow" .. n] = CF(0, -0.24 * (1 - lid), 0.2 * (1 - lid)) * A(rad(-20 * (1 - lid)), 0, 0)
	end
	local maw = max(q.maw, s.mood == "angry" and up * 0.7 or 0)
	P.Maw = CF(0, -0.18 * maw, -0.42 * ss(0, 0.35, maw))
	P.Jaw = CF(0, -0.55 * maw, -0.05 * maw) * A(0, 0, rad(5 * maw))
	-- arms
	for _, n in { "R", "L" } do
		local sx, k = n == "R" and 1 or -1, n == "R" and "r" or "l"
		local f = n == "R" and 0.9 or 1.03
		local sway = A(rad(sin(t * f) * 1.3 * w * gust - bv.X * 0.05), 0, rad(cos(t * f * 0.9 + sx) * 1.2 * w * gust - bv.Z * 0.05) - rad(26 * q.sag) * sx)
		P["Arm" .. n], P["Fore" .. n] = sway, A(rad(sin(t * f * 1.4 + 1) * 1.4 * w * gust), 0, rad(cos(t * f * 1.3) * 1.3 * w * gust) - rad(20 * q.sag) * sx)
		P["Hand" .. n] = A(rad(sin(t * f * 1.9 + 2) * 2 * w * gust), 0, 0)
		local a = q[k .. "a"]
		if a > 0.01 then
			local r1, r2, r3 = P["Arm" .. n], P["Fore" .. n], P["Hand" .. n]
			local target = V3(q[k .. "x"], q[k .. "y"] + (up - 1) * 1.5, q[k .. "z"])
			B.ik(rig, P, "Arm" .. n, "Fore" .. n, "Hand" .. n, target, V3(sx, 0.9, 0.7))
			-- fingers point on along the forearm, bent down a little, opening and closing
			local fore = B.fk(rig, P, "Fore" .. n)
			local d = (target - fore.Position).Unit
			local want = CFrame.lookAt(V3(0, 0, 0), V3(d.X, d.Y - 0.35, d.Z)) * A(rad(-90 + 40 * q[k .. "c"]), 0, 0) * A(0, sx * 0.4, 0)
			B.setRot(rig, P, "Hand" .. n, want)
			P["Arm" .. n], P["Fore" .. n], P["Hand" .. n] = r1:Lerp(P["Arm" .. n], a), r2:Lerp(P["Fore" .. n], a), r3:Lerp(P["Hand" .. n], a)
		end
		-- lichen always hangs down
		local ar = B.rotOf(B.fk(rig, P, "Arm" .. n))
		P["Moss" .. n] = ar:Inverse():Lerp(CFrame.identity, 0.8) * A(rad(sin(t * 1.3 + sx) * 5 * w * gust - bv.X * 0.15), 0, rad(cos(t * 1.1) * 4 * w * gust - bv.Z * 0.15))
	end
	-- roots
	local bones = rig.d.bones
	for i = 1, N do
		local a, b, cN = "RootA" .. i, "RootB" .. i, "RootC" .. i
		local c0 = bones[cN].pos
		local out = V3(c0.X, 0, c0.Z)
		local dir = out.Unit
		-- three sets, never two neighbours in the air together
		local f, u = B.step(mem.ph + (i * 3 % N) / N, 0.62)
		local pulled = q.pull > 0 and bump(0.25 + i * 0.09, 0.42 + i * 0.09, 0.5 + i * 0.09, 0.75 + i * 0.09, q.pull) or 0
		local foot = V3(c0.X, 0.35, c0.Z) - dir * (0.9 * up) + V3(0, u * q.lift * q.gait + pulled * 1.8 + 0.25 * up, -f * q.step * q.gait - 0.5 * q.gait)
		if up > 0.02 or q.gait > 0.01 then
			B.ik(rig, P, a, b, cN, foot, dir * 0.35 + V3(0, 0.5 + 0.8 * q.arch, 0))
			local tilt = CFrame.fromAxisAngle(V3(-dir.Z, 0, dir.X), rad(-lerp(4, 34, q.arch) * up + (u * q.gait + pulled) * -34))
			B.setRot(rig, P, cN, tilt)
			if up < 0.25 then -- ease from the resting shape
				local e = up / 0.25
				for _, n in { a, b, cN } do P[n] = CFrame.identity:Lerp(P[n], e) end
			end
		end
	end
	B.apply(rig, P)
	local g = math.clamp((s.attr("Glow") or q.glow) * (1 + 0.12 * sin(t * 1.9) + 0.06 * sin(t * 5.3)), 0, 1.4)
	local e = min(1, g)
	B.setGlow(rig, "glow", Color3.new(lerp(COLD[1], HOT[1], e), min(1, lerp(COLD[2], HOT[2], e) + max(0, g - 1) * 0.35), min(1, lerp(COLD[3], HOT[3], e) + max(0, g - 1) * 0.8)))
end
