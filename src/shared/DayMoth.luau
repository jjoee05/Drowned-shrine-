--!nonstrict
-- HOW A MOTH FLIES. Pure, moved step by step. Owner: day. Used by client/DayGuide. Strip: tools/day_mothfilm. Test: tools/tests/away_day
-- What makes it a moth and not a toy on a string: it flies in bursts (beats hard, climbs; lets go, drops a little); it never holds a line; it leans into its turns; it slows and spreads before it touches;
-- and then it SITS: wings back over the body, and slowly open, and shut. After a while it is up again, once round, and down somewhere else.
--   local m = Moth.new(seed, from: Vector3)      Moth.step(m, dt, goal: Vector3, perch: Vector3?)   perch = there is something to sit on, just there      Moth.wings(m) → { ForeR, ForeL, HindR, HindL = CFrame }
--   m.p, m.v place and speed · m.cf how it lies in the air · m.sits · m.still seconds since it came to the goal · Moth.leave(m) → goes up and away; m.k 0..1 how much of it is there (0 = gone)
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, exp, max, min, clamp, pi, floor = math.sin, math.cos, math.exp, math.max, math.min, math.clamp, math.pi, math.floor
local Moth = {}
local function hash(n) local x = sin(n * 127.1 + 311.7) * 43758.5453 return x - floor(x) end
local function noise(t, s) -- -1..1, soft, never the same
	local i = floor(t) local f = t - i
	f = f * f * (3 - 2 * f)
	return (hash(i + s * 17.3) * (1 - f) + hash(i + 1 + s * 17.3) * f) * 2 - 1
end
local function flat(v) return V3(v.X, 0, v.Z) end
function Moth.new(seed: number, from: Vector3): any
	return { p = from, v = V3(0, 0.6, 0), t = 0, seed = seed, beat = 0, effort = 1, fold = 0, roll = 0, pitch = 0.2, face = V3(0, 0, -1), k = 0, still = 0, sits = false, sat = 0, up = 0, cf = CF(from), hops = 0 }
end
function Moth.leave(m) m.left = m.left or 0 end
function Moth.step(m, dt, goal: Vector3, perch: Vector3?)
	m.t += dt
	local t, s = m.t, m.seed
	if m.left then
		m.left += dt
		goal, perch = m.p + V3(noise(t, s) * 3, 5, noise(t, s + 1) * 3), nil
		m.sits = false
		m.k = max(0, m.k - dt * 0.9)
	else m.k = min(1, m.k + dt * 2.2) end
	if m.sits then
		m.sat += dt
		if not perch or (perch - m.seat).Magnitude > 1 or m.sat > m.stay then -- up again
			m.sits, m.up = false, 1.1 + 0.7 * hash(m.hops + s)
			m.v = V3(noise(t * 3, s) * 0.8, 2.6, noise(t * 3, s + 2) * 0.8)
			m.hops += 1
		else
			m.p = m.p:Lerp(m.seat, 1 - exp(-dt * 14))
			m.v = V3(0, 0, 0)
			m.still += dt
			m.effort = max(0, m.effort - dt * 5)
			m.fold = min(1, m.fold + dt * 2.4)
			local step = noise(t * 0.5, s + 5) -- it shuffles round on its feet, in little fits
			if step > 0.35 then m.face = (A(0, dt * 1.5 * (step - 0.35), 0) * m.face) end
			m.roll += (0 - m.roll) * min(1, dt * 9)
			m.pitch += (0.10 - m.pitch) * min(1, dt * 9)
		end
	end
	if not m.sits then
		m.up = max(0, m.up - dt)
		local to = goal - m.p
		local far = to.Magnitude
		-- bursts: about two in a second when it hurries; between them it falls a little
		local burst = noise(t * 2.6, s + 3)
		local want = clamp(0.62 + 0.75 * burst + (if to.Y > 0.5 then 0.25 else 0), 0.08, 1.25)
		m.effort += (want - m.effort) * min(1, dt * 11)
		local wide = clamp(far / 5, 0.16, 1) -- how far it strays from the line: less and less as it comes near
		local stray = V3(noise(t * 1.3, s + 6), 0.7 * noise(t * 1.7, s + 7), noise(t * 1.3, s + 8)) * (2.1 + 0.45 * min(12, far)) * wide
		local aim = to + stray
		if m.up > 0 or not perch then -- no place to sit, or not in the mood: round it, closer and wider, never a circle
			local a = t * 1.9 + 1.7 * noise(t * 0.7, s + 9)
			local r = 0.42 + 0.26 * noise(t * 0.9, s + 10)
			if far < 3 then aim += V3(cos(a) * r, 0.25 * noise(t * 1.1, s + 11), sin(a) * r * 0.8) * (1 - far / 3) * 1.6 end
		end
		local fast = min(10.5, 1.5 + far * 1.35) * (0.72 + 0.4 * m.effort)
		if perch and m.up <= 0 and far < 1.6 then aim = to + stray * 0.35 fast = 0.35 + far * 1.5 end
		local dv = (if aim.Magnitude > 1e-3 then aim.Unit * fast else V3(0, 0, 0)) - m.v
		local most = 26 * dt
		if dv.Magnitude > most then dv = dv.Unit * most end
		local old = m.v
		m.v += dv * (0.35 + 0.65 * min(1, m.effort)) + V3(0, (m.effort - 0.62) * 5.2 * dt * (if far < 1.6 and perch then 0.3 else 1), 0)
		m.p += m.v * dt
		m.fold = max(0, m.fold - dt * 7)
		-- how it lies: nose the way it goes, leaning into the turn, rearing up when it brakes
		local f = flat(m.v)
		if f.Magnitude > 0.35 then m.face = m.face:Lerp(f.Unit, 1 - exp(-dt * 9)) end
		if m.face.Magnitude < 0.05 then m.face = V3(0, 0, -1) end
		m.face = flat(m.face).Unit
		local side = (m.v - old):Cross(V3(0, 1, 0)):Dot(m.face) / max(dt, 1e-3)
		m.roll += (clamp(side * 0.045, -0.85, 0.85) - m.roll) * min(1, dt * 8)
		local slow = 1 - min(1, f.Magnitude / 4)
		m.pitch += (0.15 + 0.55 * slow + clamp(m.v.Y * 0.10, -0.4, 0.4) - m.pitch) * min(1, dt * 7)
		if far < 2 then m.still += dt end
		if perch and m.up <= 0 and far < 0.16 and m.v.Magnitude < 1.4 then
			m.sits, m.seat, m.sat, m.stay = true, perch, 0, 4 + 5 * hash(m.hops * 3 + s)
		end
	end
	m.beat += dt * 2 * pi * (if m.sits then 0 else 7.5 + 4 * m.effort)
	local heave = if m.sits then 0 else -0.035 * sin(m.beat) * min(1, m.effort + 0.2) -- the body goes down as the wings go up
	m.cf = CFrame.lookAt(m.p, m.p + m.face) * CF(0, heave, 0) * A(m.pitch, 0, 0) * A(0, 0, m.roll)
end
function Moth.wings(m): any
	local e = min(1, 0.35 + 0.75 * m.effort) * (1 - m.fold)
	local b = m.beat
	local up = 0.30 + 0.95 * e * (sin(b) + 0.18 * sin(2 * b + 0.6)) -- down quickly, up a little slower
	local late = 0.22 + 0.72 * e * sin(b - 0.75)
	local glide = (1 - min(1, m.effort * 2.2)) * (1 - m.fold)
	up, late = up + 0.22 * glide, late + 0.10 * glide
	local breathe = 0
	if m.fold > 0 then -- it sits: open … and shut. Sometimes it thinks of going, and shivers
		local t = m.t
		local slow = sin(t * (1.1 + 0.4 * noise(t * 0.2, m.seed + 12)))
		breathe = m.fold * (0.42 + 0.40 * slow * (0.6 + 0.4 * noise(t * 0.4, m.seed + 13)))
		if noise(t * 0.7, m.seed + 14) > 0.72 then breathe += 0.06 * sin(t * 46) end
	end
	local back = 0.10 * sin(b + 1) * e + 0.55 * m.fold -- folded, they lie along the back
	local f, h = up * (1 - m.fold) + breathe, late * (1 - m.fold) + breathe * 0.7
	return { ForeR = A(0, -back, f), ForeL = A(0, back, -f), HindR = A(0, -back * 0.5, h), HindL = A(0, back * 0.5, -h) }
end
return Moth
