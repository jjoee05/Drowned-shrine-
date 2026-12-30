--!nonstrict
-- THE SWISH: a customer tries the wand. Owner: day (used by folk_acts, characters). In numbers: tools/day_swishnum. Strip: tools/day_strip.sh
-- A conductor's downbeat, not a jab: he sinks and draws it across himself, it sweeps up past the shoulder while he breathes in, floats there; then the shoulder goes, the elbow, the arm, and last of all the
-- wrist SNAPS through; it runs out low on the other side; and the hand comes up again, slowly, open, and lifts whatever it has woken. He watches the tip the whole way, and then what comes of it.
--   attributes of the actor: Wind = seconds of drawing back (0.75 for a stick, up to 2 for something rare), Hold = seconds his hand stays up afterwards
--   Swish.HIT = how long after the wind the wand snaps: server/Customers and Shared/DayWonder count on it
local Swish = { HIT = 0.40, WIND = 0.9, HOLD = 2.2 }
-- keys: u = time (0..1 the wind; after it seconds, +1), hand x y z in arm lengths from the shoulder, wr = wrist cocked back (+) or through (-), wy = tip to the side, tw = palm turned, then the body
--              u     x      y      z     wr     wy    tw    chestY chestX  hipY   hipZ
local KEYS = {
	{ 0.00, -0.38, -0.86, -0.72, 0.20, 0.00, 0.60, 0.00, 0.00, 0.00, 0.00 }, -- where "take" left it: in front of him, looked at
	{ 0.16, -0.40, -0.90, -0.74, 0.14, 0.02, 0.45, 0.05, -0.02, -0.02, 0.01 }, -- it takes a moment to start: he feels its weight
	{ 0.36, -0.46, -0.96, -0.82, -0.10, 0.08, 0.10, 0.19, -0.06, -0.08, 0.04 }, -- down and across: the dip, slowly
	{ 0.52, -0.40, -0.56, -0.94, 0.00, 0.10, -0.05, 0.17, -0.03, -0.06, 0.06 }, -- and up, faster and faster
	{ 0.70, 0.04, 0.30, -0.88, 0.12, 0.05, 0.10, -0.01, 0.04, 0.00, 0.09 }, -- past the brow, well clear of the hat
	{ 0.90, 0.52, 0.62, -0.34, 0.22, 0.00, 0.22, -0.18, 0.09, 0.040, 0.12 }, -- slower, slower: up and back beside the head
	{ 1.20, 0.63, 0.71, -0.13, 0.28, 0.00, 0.27, -0.25, 0.11, 0.050, 0.14 }, -- it floats, but it never quite stops
	{ 1.30, 0.44, 0.60, -0.70, 0.32, 0.00, 0.22, -0.10, 0.03, 0.010, 0.00 }, -- the hips have gone, the shoulder goes; the tip has not heard yet
	{ 1.40, 0.04, -0.02, -1.38, -0.22, 0.00, 0.10, 0.10, -0.12, -0.075, -0.14 }, -- the arm is out: SNAP
	{ 1.53, -0.20, -0.44, -1.22, -0.32, 0.05, 0.00, 0.20, -0.15, -0.095, -0.13 }, -- it runs out low
	{ 1.78, -0.19, -0.38, -1.16, -0.02, 0.04, 0.08, 0.16, -0.10, -0.070, -0.10 }, -- and gives a little: an arm is not a stick
	{ 2.15, -0.13, -0.30, -1.17, 0.02, 0.02, 0.20, 0.10, -0.05, -0.040, -0.07 },
	{ 2.95, 0.08, 0.16, -1.20, 0.17, 0.00, 0.47, 0.01, 0.05, -0.005, -0.02 }, -- and the hand comes up, and brings it with it
	{ 3.90, 0.21, 0.44, -1.06, 0.22, 0.00, 0.55, -0.04, 0.08, 0.015, 0.00 },
	{ 5.60, 0.25, 0.50, -1.02, 0.22, 0.00, 0.56, -0.05, 0.09, 0.020, 0.01 },
	{ 99.0, 0.25, 0.50, -1.02, 0.22, 0.00, 0.56, -0.05, 0.09, 0.020, 0.01 },
}
-- where the wand points: u, how high (0 = forwards, 90 = up, 180 = straight back over him), how far to the side (- = across himself). It is always a little behind the arm, until it is not
local TIP = {
	{ 0.00, 48, 0.10 }, { 0.14, 44, 0.00 }, { 0.40, 4, -0.85 }, { 0.57, 26, -0.90 }, { 0.76, 84, -0.32 }, { 0.98, 140, 0.12 }, { 1.22, 156, 0.20 }, { 1.315, 150, 0.14 }, { 1.36, 112, 0.05 }, { 1.40, 14, 0.00 }, { 1.435, -20, -0.04 },
	{ 1.50, -9, -0.12 }, { 1.60, -22, -0.30 }, { 1.74, -8, -0.27 }, { 1.92, -14, -0.24 }, { 2.25, -6, -0.18 }, { 3.00, 34, -0.02 }, { 4.00, 66, 0.09 }, { 5.60, 72, 0.10 }, { 99.0, 72, 0.10 },
}
local function at(u: number, KEYS: any): { number }
	local i = 1
	while i < #KEYS - 1 and u >= KEYS[i + 1][1] do i += 1 end
	local a, b, c, d = KEYS[math.max(1, i - 1)], KEYS[i], KEYS[i + 1], KEYS[math.min(#KEYS, i + 2)]
	local h = c[1] - b[1]
	local k = math.clamp((u - b[1]) / h, 0, 1)
	local r = {}
	for n = 2, #b do -- a smooth line through the keys whose speed at each key fits the times on both sides (no corners, no stops)
		local m0 = if i == 1 then 0 else (c[n] - a[n]) / (c[1] - a[1]) * h
		local m1 = if d[1] > 90 or d == c then 0 else (d[n] - b[n]) / (d[1] - b[1]) * h
		local k2, k3 = k * k, k * k * k
		r[n - 1] = (2 * k3 - 3 * k2 + 1) * b[n] + (k3 - 2 * k2 + k) * m0 + (-2 * k3 + 3 * k2) * c[n] + (k3 - k2) * m1
	end
	return r
end
Swish.at = at
function Swish.dir(u: number): Vector3
	local q = at(u, TIP)
	local a = math.rad(q[1])
	return Vector3.new(q[2], math.sin(a), -math.cos(a)).Unit
end
-- time since it began → place in the table
function Swish.u(t: number, wind: number): number return if t < wind then t / wind else 1 + (t - wind) end
function Swish.build(H: any, to: any, A: any)
	local ss, wrist, pulse, noise = H.ss, H.wrist, H.pulse, H.noise
	local function max0(x) return math.max(0, x) end
	local function lerp(a, b, k) return a + (b - a) * k end
	return function(T: any, c: any)
		c.carrying = true
		A.idle(T, c)
		local t = c.at
		local wind, hold = tonumber(c.s.attr("Wind")) or Swish.WIND, tonumber(c.s.attr("Hold")) or Swish.HOLD
		local u = Swish.u(t, wind)
		-- who goes first (measured, tools/day_swishnum: before, everything started and peaked together, and that is a puppet): the eyes, the hips, the chest, the arm, the wrist, the tip
		local early = 0.05 + 0.13 * (1 - ss(0.95, 1.2, u))
		local q = at(u, KEYS)
		local hips, chest, eyes = at(Swish.u(t + early * 1.5, wind), KEYS), at(Swish.u(t + early, wind), KEYS), at(Swish.u(t + early * 2.2, wind), KEYS)
		local wr = at(Swish.u(max0(t - 0.03), wind), KEYS)
		local done = ss(wind + hold + 0.6, wind + hold + 1.9, t)
		local k = ss(0, 0.3, t) * (1 - done)
		local hush = pulse(u, 0.55, 0.95, 1.2, 1.32) -- the breath held
		local tremble = pulse(u, 0.9, 1.1, 1.2, 1.28) + 0.5 * pulse(u, 1.6, 2.4, 1 + hold, 1.6 + hold)
		local perch = tonumber(c.s.attr("Perch"))
		local bird = if perch then ss(-1.3, -0.1, u - 1 - Swish.HIT - perch) * (1 - done) else 0 -- an owl is coming to his other hand: the wand goes down, and he looks at who it is
		-- nobody can hold an arm up and be still: it sinks with his breath, he takes it up again, the fingers feel for a better hold. Never twice the same
		local alive = ss(1.55, 2.1, u) * (1 - done)
		local breath = math.sin(t * 1.9 + c.seed) * 0.6 + 0.4 * noise(t * 0.8, 11)
		q[1], q[2], q[3] = lerp(q[1], 0.12, bird), lerp(q[2], -1.12, bird), lerp(q[3], -0.62, bird)
		local dx, dy, dz = 0.045 * noise(t * 0.62, 21), 0.040 * breath + 0.035 * noise(t * 0.45, 22), 0.035 * noise(t * 0.55, 23)
		to(T, "R", k, q[1] + 0.012 * noise(t * 9, 3) * tremble + dx * alive, q[2] + 0.016 * noise(t * 8, 5) * tremble + dy * alive, q[3] + dz * alive, 0.75, -0.45, 0.45)
		wrist(T, "R", (wr[4] + 0.10 * noise(t * 0.9, 24) * alive) * k + 0.05 * noise(t * 11, 7) * tremble, (wr[6] + 0.10 * noise(t * 0.7, 25) * alive) * k, 0.80 + 0.07 * noise(t * 1.3, 26) * alive, wr[5] * k)
		c.m.wandDir = Swish.dir(u) + Vector3.new(0.01 * noise(t * 10, 1), 0.014 * noise(t * 9, 2), 0) * tremble + Vector3.new(0.10 * noise(t * 0.8, 27), 0.12 * noise(t * 0.7, 28) + 0.03 * breath, 0) * alive
		c.m.wandDir = c.m.wandDir:Lerp(Vector3.new(0.35, -0.35, -0.85), bird)
		c.m.wandK = ss(0, 0.45, t) * (1 - done)
		-- the other hand keeps the balance, and when it is done it opens
		if not c.leftBusy then
			local out = pulse(u, 0.15, 0.9, 1.25, 1.5)
			local won = ss(1.7, 2.7, u) * (1 - done)
			to(T, "L", math.max(out, won), 0.34 * out + 0.12 * won, -0.95 * out - 0.62 * won, -0.42 * out - 0.86 * won, 0.5, -0.8, 0.4)
			if perch then -- an owl is on its way to this hand (Shared/DayBeast): out it goes, level, and it gives when the weight comes
				local x = u - 1 - Swish.HIT - perch
				local reach = ss(-1.5, -0.4, x) * (1 - done)
				local give = if x < 0 then 0 else 0.24 * math.exp(-x * 4.2) * math.sin(x * 11) + 0.05 * (1 - math.exp(-x * 5))
				won *= 1 - reach
				to(T, "L", math.max(out, won, reach), 0.34 * out + 0.12 * won + 0.02 * reach, -0.95 * out - 0.62 * won - (0.30 + give) * reach + 0.02 * breath * reach, -0.42 * out - 0.86 * won - 1.20 * reach, 0.5, -0.8, 0.4)
				T.cry += 0.10 * reach
			end
			wrist(T, "L", -0.12 * out + 0.2 * won, 0.3 * out + 1.1 * won, 0.3 - 0.18 * math.max(out, won))
		end
		T.cry += (chest[7] + 0.035 * noise(t * 0.5, 31) * alive) * k
		T.hry += 0.45 * hips[7] * k
		T.crx += (chest[8] + 0.022 * breath * alive) * k
		T.hy += hips[9] * k
		T.hz += (hips[10] + 0.05 * noise(t * 0.38, 32) * alive) * k
		T.hx += 0.09 * noise(t * 0.33, 33) * alive * k -- the weight goes from one foot to the other
		T.shR += 0.03 * breath * alive + 0.10 * hush - 0.06 * pulse(u, 1.28, 1.4, 1.5, 1.9)
		T.tiptoe = math.max(T.tiptoe or 0, 0.35 * hush)
		-- the face: eyes shut for the breath, wide for the bang, then lit from in front
		local wide = ss(1.4, 1.5, u) * (1 - done)
		T.lid += -0.55 * pulse(u, 0.5, 0.9, 1.2, 1.36) - 0.9 * pulse(u, 1.36, 1.4, 1.43, 1.52) + 0.42 * wide
		T.brR += 0.25 * hush + 0.85 * wide
		T.brL += 0.25 * hush + 0.7 * wide
		T.jaw = math.max(T.jaw, 0.30 * ss(1.5, 1.8, u) * (1 - ss(1 + hold, 1.8 + hold, u)))
		local glad = ss(2.2, 3.2, u) * (1 - 0.4 * done)
		T.smR += 0.9 * glad
		T.smL += 0.9 * glad
		-- he follows the tip, head after the eyes; then up, to what he has done
		local look = ss(0.95, 1.3, u) -- by the time it is behind him he has stopped watching it: he looks where it is going to go
		T.glanceY = -0.5 * eyes[1] * (1 - look) * k + 0.10 * noise(t * 0.7, 41) * alive
		T.glanceP = lerp(lerp(-0.55, -0.40, ss(0, 0.4, u)), 0.18, ss(0.45, 0.85, u)) * (1 - look) - 0.12 * look * (1 - ss(1.5, 1.7, u)) + (0.70 * ss(1.65, 2.6, u) + 0.10 * noise(t * 0.55, 42) * alive) * (1 - done)
		T.glanceP, T.glanceY = lerp(T.glanceP, -0.22, bird), lerp(T.glanceY, 0.34, bird)
		T.nrx += 0.10 * hush + 0.26 * ss(1.75, 2.9, u) * (1 - done) * (1 - bird) -- head back: it is above him
		T.nrz += 0.07 * noise(t * 0.4, 43) * alive
		T.crx += 0.07 * ss(1.8, 2.8, u) * (1 - done)
		T.nry += -(chest[7] + 0.45 * hips[7]) * 0.92 * k -- the body turns under his head; the head stays with what it is looking at
		T.stiff = 1.25 + 0.35 * (1 - ss(1.0, 1.2, u)) + 1.95 * pulse(u, 1.19, 1.27, 1.45, 1.75)
	end
end
return Swish
