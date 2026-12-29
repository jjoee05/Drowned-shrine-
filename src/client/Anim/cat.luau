--!nonstrict
-- THE SHOP CAT. Owner: creatures chat. Skeleton: beasts/cat.py (a real cat's, 1.06 studs to the ear tips). States: idle walk run sit sleep purr hiss wash
-- How a real one goes, from high-speed film: walk = lateral sequence, four beats, hind foot first and into the print of the front one, each foot down for 65 % of the stride, head level, shoulder blades rising
-- in turn above the back; over 5 studs a second it trots, diagonal feet together. A foot that is down is nailed to the ground. Tail, ears and head follow late (springs). Never still: breath, blinks, an ear to a noise.
local B = require("./_beast")
local V3, A, CF, ID = Vector3.new, CFrame.Angles, CFrame.new, CFrame.identity or CFrame.new()
local sin, cos, max, min, pi, abs, floor, rad = math.sin, math.cos, math.max, math.min, math.pi, math.abs, math.floor, math.rad
local clamp, ss, hash, lerp = math.clamp, B.ss, B.hash, B.lerp
local OFF = { BL = 0, FL = 0.25, BR = 0.5, FR = 0.75 } -- walk
local TROT = { BL = 0, FL = 0.5, BR = 0.5, FR = 0 }
local KEYS = { "FR", "FL", "BR", "BL" }
local CHAIN = { FR = { "UpArmR", "LoArmR", "WristR", "ToesFR" }, FL = { "UpArmL", "LoArmL", "WristL", "ToesFL" }, BR = { "ThighR", "ShinR", "HockR", "ToesBR" }, BL = { "ThighL", "ShinL", "HockL", "ToesBL" } }
local function rotOf(cf) return cf - cf.Position end
local function yawOf(cf) return math.atan2(-cf.LookVector.X, -cf.LookVector.Z) end
local function wrap(a) return (a + pi) % (2 * pi) - pi end
local function start(rig)
	local b, m = rig.d.bones, rig.mem
	m.rest, m.feet, m.k = {}, {}, { walk = 0, sit = 0, sleep = 0, hiss = 0, purr = 0, wash = 0 }
	for _, k in KEYS do
		m.rest[k] = V3(b[CHAIN[k][4]].pos.X, 0, b[CHAIN[k][4]].pos.Z)
		m.feet[k] = { yaw = 0 }
	end
	m.phase, m.tail = 0, {}
	for i = 1, 6 do m.tail[i] = { x = 0, y = 0, vx = 0, vy = 0 } end
end
-- places one paw: `at` = where its ball stands (model space, y = height of the sole), pitch = heel up
local function leg(rig, P, k, at, pitch, yaw)
	local c = CHAIN[k]
	local b = rig.d.bones
	local W, T = b[c[3]].pos, b[c[4]].pos
	local front = string.sub(k, 1, 1) == "F"
	local turn = CFrame.fromAxisAngle(V3(0, 1, 0), yaw)
	local R = turn * A(-pitch, 0, 0) -- the hand or the long hind foot, turned about the ball
	local wrist = at + V3(0, T.Y, 0) + R:VectorToWorldSpace(W - T)
	B.ik(rig, P, c[1], c[2], c[3], wrist, if front then V3(0, -0.25, 1) else V3(0, 0.15, -1))
	B.setRot(rig, P, c[3], R)
	B.setRot(rig, P, c[4], turn * A(if pitch > 0 then pitch * 0.0 else 0, 0, 0))
end
local function spring(q, key, want, stiff, damp, dt)
	local v = "v" .. key
	local n = max(1, math.ceil(dt / 0.012))
	local h = min(dt, 0.1) / n
	for _ = 1, n do
		q[v] += ((want - q[key]) * stiff - q[v] * damp) * h
		q[key] += q[v] * h
	end
	return q[key]
end
return function(rig, s, t, dt)
	if not rig.d.bones.ScapR then return end -- the old model of rigid pieces: stands still until the new body is loaded
	local m = rig.mem
	if not m.k then start(rig) end
	dt = max(dt, 1e-3)
	local k, a, sc = m.k, s.anim, rig.scale or 1
	local root = s.root
	local speed = (s.speed or 0) / sc
	local seed = (s.seed or 1) % 97
	local going = (a == "walk" or a == "run") and speed > 0.25
	local function to(name, on, rate) k[name] += ((if on then 1 else 0) - k[name]) * (1 - math.exp(-dt * rate)) end
	to("walk", going, 6)
	to("sit", (a == "sit" or a == "purr" or a == "wash") and not going, 2.6)
	to("sleep", a == "sleep", 1.1)
	to("hiss", a == "hiss" and s.animT < 1.8, 14)
	to("purr", a == "purr", 3)
	to("wash", a == "wash" or (a == "sit" and (t + seed * 3) % 23 > 15), 3)
	local w, sit, sl, hs, wash = k.walk, k.sit * (1 - k.walk), k.sleep, k.hiss, k.wash * k.sit * (1 - k.walk) * (1 - k.sleep)
	local trot = ss(4.2, 6, speed)
	-- the stride: a cat of 25 cm at the shoulder takes 0.55 m at an easy walk, longer steps rather than quicker ones as it hurries
	local L = 1.26 * clamp(speed / 2.6, 0.12, 3.2) ^ 0.5
	local duty = lerp(0.66, 0.46, trot)
	if going then m.phase = (m.phase + speed / L * dt) % 1 end
	local ph = m.phase
	-- breath: thirty a minute sitting, quicker after a run; asleep slow and deep
	m.bph = ((m.bph or 0) + dt * lerp(lerp(0.55, 1.1, w), 0.3, sl)) % 1
	local breath = sin(m.bph * 2 * pi) * lerp(1, 1.7, sl)
	local shiver = k.purr * sin(t * 160) * 0.0016
	-- ── looking about: the eyes go first, the head follows and stops dead, the ears have their own business
	local wy, wp
	local beat = floor(t * 0.42 + hash(seed) * 9)
	if s.lookAt and root then
		local v = root:PointToObjectSpace(s.lookAt) / sc - V3(0, 1, -0.65)
		wy, wp = clamp(math.atan2(-v.X, -v.Z), -1.35, 1.35), clamp(math.atan2(v.Y, math.sqrt(v.X * v.X + v.Z * v.Z)), -0.5, 0.75)
	else
		wy, wp = (hash(beat + seed) - 0.5) * 1.9 * (1 - 0.75 * w), (hash(beat * 1.7 + seed) - 0.55) * 0.45 * (1 - 0.6 * w)
	end
	wy, wp = wy * (1 - sl) * (1 - wash), wp * (1 - sl) * (1 - wash)
	m.look = m.look or { y = 0, p = 0, vy = 0, vp = 0 }
	spring(m.look, "y", wy, 60, 14, dt)
	spring(m.look, "p", wp, 60, 14, dt)
	local yaw, pitch = m.look.y, m.look.p
	local P = rig.pose
	table.clear(P)
	local sw = 2 * pi * ph
	-- ── the body as a weight on four legs: two small rises in a stride, hips and shoulders rolling against each other, the spine bending towards the hind foot that comes forward
	local bob = w * (cos(2 * sw + 0.9) * lerp(0.011, 0.03, trot) - 0.03 - 0.02 * trot)
	local crouch = hs * 0.05
	-- weight goes from one side to the other when she only stands
	local shift = (1 - w) * (1 - sit) * (1 - sl) * (ss(0.35, 0.65, (sin(t * 0.21 + seed) + 1) / 2) - 0.5)
	local sitY, sitP = -0.395 * sit, 0.80 * sit
	local lieY = -0.47 * sl
	P.Hips = CF(shift * 0.045 + sl * 0.05, bob + sitY * (1 - sl) + lieY - crouch * 0.4 + shiver, sitP * 0.10)
		* A(sitP * (1 - sl) + hs * 0.05 + w * 0.012 * sin(2 * sw), -w * 0.075 * cos(sw), w * 0.05 * sin(sw) + shift * 0.05 + sl * 0.28)
	P.Spine = A(-0.05 * sit + hs * -0.34 + sl * 0.06 + breath * 0.006, w * 0.07 * cos(sw) + sl * 0.42, -w * 0.03 * sin(sw))
	P.Chest = CF(0, breath * 0.004, 0) * A(-0.10 * sit * (1 - sl) + hs * -0.10 + sl * -0.02 - breath * 0.012, w * 0.05 * cos(sw - 0.5) + sl * 0.52, -w * 0.05 * sin(sw - 0.6) - sl * 0.10)
	local back = sitP * (1 - sl) - 0.15 * sit - hs * 0.39 + sl * 0.04 -- what the head has to undo to look level
	local wsh = sin(t * 7.5) * wash
	P.Neck = CF(0, 0, w * 0.006 * cos(2 * sw)) * A(-back * 0.55 + pitch * 0.4 - w * 0.20 - hs * 0.25 - sl * 0.62 - wash * 0.45 + wsh * 0.05, yaw * 0.45 + sl * 0.55 - wash * 0.35, sl * 0.25)
	P.Head = A(-back * 0.45 + pitch * 0.6 + w * 0.20 - bob * 1.5 + hs * 0.2 - sl * 0.25 - wash * 0.62 + wsh * 0.16, yaw * 0.55 + sl * 0.35 - wash * 0.25, sl * 0.45 + (1 - sl) * 0.12 * (hash(beat * 2.3 + seed) - 0.5) * (1 - w) + wash * 0.3)
	P.Jaw = A(-hs * 0.62 - wash * 0.10 * max(0, sin(t * 7.5)) - max(0, 1 - abs((t + seed * 5) % 71 - 3) / 1.1) * 0.75 * (1 - w) * (1 - sl), 0, 0) -- and once in a while a yawn
	-- shoulder blades: each slides back and up under its own standing foot
	for _, e in { "R", "L" } do
		local p = (ph - (if trot > 0.5 then TROT else OFF)["F" .. e]) % 1
		local f = if p < duty then 1 - 2 * p / duty else -1 + 2 * (p - duty) / (1 - duty)
		P["Scap" .. e] = CF(0, w * 0.030 * (1 - f) * 0.5 * (if p < duty then 1 else 0.4) + hs * 0.02, 0) * A(-w * 0.26 * f + sl * 0.35, 0, 0)
	end
	-- ── the feet
	local turnRate = B.motion(m, s, dt)
	for _, key in KEYS do
		local f, front, e = m.feet[key], string.sub(key, 1, 1) == "F", if string.sub(key, 2, 2) == "R" then 1 else -1
		local r = m.rest[key]
		local home = V3(r.X * lerp(1, 0.72, w), 0, r.Z) -- walking, she sets them nearly in one line
		if sit > 0.01 then home = home:Lerp(if front then V3(r.X * 0.72, 0, r.Z + 0.045) else V3(e * 0.185, 0, 0.25), sit) end
		if hs > 0.01 then home += V3(0, 0, if front then 0.06 * hs else -0.10 * hs) end
		local at, lift, pit = home, 0, 0
		local p = (ph - lerp(OFF[key], TROT[key], if trot > 0.5 then 1 else 0)) % 1
		if w > 0.02 and root and going then
			local stand = p < duty
			if stand then
				if not f.down then
					f.down = true
					f.w = if f.from and f.w then V3(f.w.X, root.Y, f.w.Z) else root * ((home + V3(0, 0, -L * duty * 0.5)) * sc) -- it stays where it came down
					f.wy = yawOf(root)
				end
			else
				if f.down or not f.w then
					f.down, f.from, f.fy = false, f.w or root * (home * sc), f.wy or yawOf(root)
				end
				local q = (p - duty) / (1 - duty)
				local ahead = (1 - q) * (1 - duty) * L -- where the body will be when it lands
				local land = root * ((home + V3(0, 0, -L * duty * 0.5 - ahead)) * sc)
				local g = q * q * (3 - 2 * q)
				f.w, f.wy = f.from:Lerp(land, g), f.fy + wrap(yawOf(root) - f.fy) * g
				lift = sin(pi * q ^ 0.8) * (if front then 0.115 else 0.085) * lerp(1, 1.5, trot)
				pit = (if front then 1.15 else 0.75) * sin(pi * min(1, q * 1.25)) * (1 - q) -- the paw folds under as it comes off, opens to land
			end
			at = root:PointToObjectSpace(f.w) / sc
			if stand then pit = 0.55 * ss(0.62, 1, p / duty) end -- up on the toes before it leaves
			f.yaw = wrap(f.wy - yawOf(root))
			f.p = at
			at = V3(at.X, 0, at.Z)
		else -- standing: the feet stay where they stopped, then are put right one at a time
			f.down, f.from = true, nil
			local now = if f.p then V3(f.p.X, 0, f.p.Z) else home
			local want = home + (if sit < 0.2 and sl < 0.2 then V3(e * 0.012 * hash(seed + e), 0, (hash(seed * 3 + (if front then 1 else 2) + e) - 0.5) * 0.10) else V3(0, 0, 0))
			if (now - want).Magnitude > 0.03 and not f.st and not (m.busy and m.busy ~= key and sit < 0.3 and sl < 0.3) then f.st, f.a, m.busy = 0, now, key end
			if f.st then
				f.st += dt * 3.4
				local q = min(1, f.st)
				now = f.a:Lerp(want, ss(0, 1, q))
				lift = sin(pi * q) * 0.045
				pit = sin(pi * q) * 0.4
				if q >= 1 then f.st = nil if m.busy == key then m.busy = nil end end
			end
			f.p, f.yaw = now, (f.yaw or 0) * math.exp(-dt * 5)
			if root then f.w, f.wy = root * (now * sc), yawOf(root) + f.yaw end
			at = now
		end
		local tuck = sl
		if tuck > 0.01 then -- curled up: front paws under the chin, hind ones drawn to the belly
			at = at:Lerp(if front then V3(-0.24 + e * 0.05, 0.03, -0.42) else V3(-0.26 + e * 0.045, 0.02, 0.08 + (e + 1) * 0.05), tuck)
			lift, pit = lift * (1 - tuck), pit * (1 - tuck) + tuck * (if front then 1.35 else 1.25)
		end
		if sit > 0.01 and not front then pit = lerp(pit, -1.02, sit * (1 - sl)) end -- on her haunches the whole hind foot lies flat
		local flat = if not front then sit * (1 - sl) else 0
		if key == "FR" and wash > 0.01 then -- a paw to the tongue, then over the ear
			local over = ss(0.3, 0.7, (sin(t * 0.9) + 1) / 2)
			at = at:Lerp(V3(0.10 - 0.03 * over, 0.62 + 0.22 * over + wsh * 0.03, -0.60 + 0.05 * over), wash)
			pit = lerp(pit, 1.5 + 0.7 * over, wash)
		end
		leg(rig, P, key, V3(at.X, lift + at.Y + flat * 0.0, at.Z), pit, (f.yaw or 0) + sl * 0.6)
	end
	-- ── eyes: one stare, slow lids; the pupil's own light is painted. shut asleep, half shut when stroked, a slow blink is a kiss
	local shut = max(sl, k.purr * 0.62, B.blink(t, seed, 5.2), wash * 0.75) * (1 - hs)
	local slow = max(0, 1 - abs((t + seed * 2) % 17 - 1) / 0.9) * (1 - w)
	shut = max(shut, slow)
	for _, e in { "R", "L" } do
		P["LidU" .. e] = A(-0.98 * shut + hs * 0.12, 0, 0)
		P["LidD" .. e] = A(0.22 * shut, 0, 0)
		local g = if e == "R" then -1 else 1
		P["Eye" .. e] = A(clamp(wp - pitch, -0.25, 0.25), clamp(wy - yaw, -0.35, 0.35), 0)
		-- ears: each turns to its own sound, flat back in anger
		local n = floor(t * 0.9 + (if e == "R" then 0 else 0.37) + hash(seed + g))
		m["ear" .. e] = m["ear" .. e] or { y = 0, vy = 0 }
		local tw = spring(m["ear" .. e], "y", (if hash(n * 3.3 + g * 5 + seed) > 0.62 then (hash(n * 7.1 + g) - 0.35) * 0.8 else 0) * (1 - 0.7 * sl), 190, 15, dt)
		P["Ear" .. e] = A(-hs * 0.75 - sl * 0.12, g * (tw + hs * 0.9 + 0.12 * k.purr), g * (-hs * 0.55 - 0.10 * k.purr - sl * 0.1))
	end
	-- ── the tail: every joint drags behind the one before it
	local lash = hs * sin(t * 13) * 0.35
	for i = 1, 6 do
		local up = w * ({ 0.85, 0.50, 0.42, 0.25, -0.35, -0.75 })[i] * (1 - trot * 0.45) -- carried up, its tip bent over
			+ sit * (1 - sl) * ({ 0.62, 0.05, 0.12, 0.10, -0.10, -0.25 })[i] + hs * ({ 1.5, 0.35, 0.1, 0, 0, 0 })[i] * 0.8 + sl * ({ 0.30, 0.10, 0.05, 0.05, -0.15, -0.2 })[i]
		local side = 0.10 * sin(t * 0.8 - i * 0.55 + seed) * (0.4 + i * 0.12) * (1 - sl) + (if i > 3 then 0.35 * max(0, sin(t * 2.6 + seed)) * max(0, sin(t * 0.37 + seed)) * (1 - w) * (1 - sl) else 0)
			+ w * 0.07 * sin(sw - i * 0.5) - turnRate * 0.05 + lash + (sit * (1 - sl) + sl * 1.35) * ({ 0.30, 0.42, 0.46, 0.46, 0.46, 0.40 })[i]
		local q = m.tail[i]
		spring(q, "x", up, 70 - i * 6, 11, dt)
		spring(q, "y", side, 60 - i * 6, 9, dt)
		P["Tail" .. i] = A(-q.x, q.y, 0) -- + = raised
	end
end
