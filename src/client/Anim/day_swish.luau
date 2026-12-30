--!nonstrict
-- THE SWISH: a customer tries the wand. Owner: day (used by folk_acts, characters). Film: tools/swish_film.sh
-- A conductor's downbeat, not a jab: he sinks and draws it across himself, it sweeps up past the shoulder while he breathes in, floats there; then the shoulder goes, the elbow, the arm, and last of all the
-- wrist SNAPS through; it runs out low on the other side; and the hand comes up again, slowly, open, and lifts whatever it has woken. He watches the tip the whole way, and then what comes of it.
--   attributes of the actor: Wind = seconds of drawing back (0.75 for a stick, up to 2 for something rare), Hold = seconds his hand stays up afterwards
--   Swish.HIT = how long after the wind the wand snaps: server/Customers and Shared/DayWonder count on it
local Swish = { HIT = 0.40, WIND = 0.9, HOLD = 2.2 }
-- keys: u = time (0..1 the wind; after it seconds, +1), hand x y z in arm lengths from the shoulder, wr = wrist cocked back (+) or through (-), wy = tip to the side, tw = palm turned, then the body
--              u     x      y      z     wr     wy    tw    chestY chestX  hipY   hipZ
local KEYS = {
	{ 0.00, -0.16, -0.70, -0.92, 0.10, 0.00, 0.20, 0.00, 0.00, 0.00, 0.00 },
	{ 0.30, -0.50, -0.96, -0.80, -0.10, 0.10, 0.05, 0.28, -0.07, -0.10, 0.05 }, -- down and across: the dip
	{ 0.52, -0.52, -0.40, -0.92, 0.05, 0.10, -0.10, 0.22, -0.02, -0.06, 0.07 }, -- up along the other side
	{ 0.76, 0.02, 0.46, -0.80, 0.15, 0.05, 0.10, -0.02, 0.05, 0.01, 0.10 }, -- over the brow, well clear of the hat
	{ 1.00, 0.62, 0.70, -0.16, 0.25, 0.00, 0.25, -0.30, 0.10, 0.045, 0.13 }, -- up and back beside the head, elbow high
	{ 1.20, 0.66, 0.74, -0.08, 0.28, 0.00, 0.27, -0.34, 0.12, 0.05, 0.14 }, -- it floats
	{ 1.30, 0.44, 0.60, -0.74, 0.30, 0.00, 0.22, -0.12, 0.04, 0.02, 0.02 }, -- the shoulder goes first; the tip has not heard yet
	{ 1.40, 0.04, -0.04, -1.42, -0.25, 0.00, 0.10, 0.14, -0.14, -0.09, -0.16 }, -- the arm is out: SNAP
	{ 1.56, -0.24, -0.46, -1.24, -0.28, 0.05, 0.00, 0.26, -0.16, -0.10, -0.13 }, -- it runs out
	{ 1.85, -0.28, -0.52, -1.12, -0.10, 0.05, 0.10, 0.19, -0.08, -0.07, -0.08 },
	{ 2.60, 0.02, 0.04, -1.26, 0.15, 0.00, 0.45, 0.02, 0.04, 0.00, -0.03 }, -- and the hand comes up, and brings it with it
	{ 3.30, 0.24, 0.48, -1.04, 0.22, 0.00, 0.55, -0.05, 0.09, 0.02, 0.00 },
	{ 99.0, 0.24, 0.50, -1.02, 0.22, 0.00, 0.55, -0.05, 0.09, 0.02, 0.00 },
}
-- where the wand points: u, how high (0 = forwards, 90 = up, 180 = straight back over him), how far to the side (- = across himself). It is always a little behind the arm, until it is not
local TIP = {
	{ 0.00, 62, -0.25 }, { 0.32, -4, -1.05 }, { 0.56, 38, -0.95 }, { 0.80, 92, -0.30 }, { 1.04, 146, 0.16 }, { 1.22, 156, 0.20 }, { 1.315, 150, 0.14 }, { 1.36, 112, 0.05 }, { 1.40, 14, 0.00 }, { 1.435, -20, -0.04 },
	{ 1.50, -8, -0.12 }, { 1.62, -24, -0.38 }, { 1.90, -10, -0.34 }, { 2.60, 30, -0.02 }, { 3.30, 70, 0.10 }, { 99.0, 72, 0.10 },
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
	return function(T: any, c: any)
		c.carrying = true
		A.idle(T, c)
		local t = c.at
		local wind, hold = tonumber(c.s.attr("Wind")) or Swish.WIND, tonumber(c.s.attr("Hold")) or Swish.HOLD
		local u = Swish.u(t, wind)
		local q = at(u, KEYS)
		local done = ss(wind + hold + 0.6, wind + hold + 1.6, t)
		local k = ss(0, 0.22 * wind, t) * (1 - done)
		local hush = pulse(u, 0.55, 0.95, 1.2, 1.32) -- the breath held
		local tremble = pulse(u, 0.9, 1.1, 1.2, 1.28) + 0.5 * pulse(u, 1.6, 2.4, 1 + hold, 1.6 + hold)
		to(T, "R", k, q[1] + 0.012 * noise(t * 9, 3) * tremble, q[2] + 0.016 * noise(t * 8, 5) * tremble, q[3], 0.75, -0.45, 0.45)
		wrist(T, "R", q[4] * k + 0.05 * noise(t * 11, 7) * tremble, q[6] * k, 0.82, q[5] * k)
		c.m.wandDir, c.m.wandK = Swish.dir(u) + Vector3.new(0.01 * noise(t * 10, 1), 0.014 * noise(t * 9, 2), 0) * tremble, k
		-- the other hand keeps the balance, and when it is done it opens
		if not c.leftBusy then
			local out = pulse(u, 0.15, 0.9, 1.25, 1.5)
			local won = ss(1.7, 2.7, u) * (1 - done)
			to(T, "L", math.max(out, won), 0.34 * out + 0.12 * won, -0.95 * out - 0.62 * won, -0.42 * out - 0.86 * won, 0.5, -0.8, 0.4)
			wrist(T, "L", -0.12 * out + 0.2 * won, 0.3 * out + 1.1 * won, 0.3 - 0.18 * math.max(out, won))
		end
		T.cry += q[7] * k
		T.hry += 0.45 * q[7] * k
		T.crx += q[8] * k
		T.hy += q[9] * k
		T.hz += q[10] * k
		T.shR += 0.10 * hush - 0.06 * pulse(u, 1.28, 1.4, 1.5, 1.9)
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
		T.glanceY = (if u < 1.3 then 0.55 * q[1] * -1 * k else 0) + 0
		T.glanceP = if u < 0.5 then -0.45 * k elseif u < 1.36 then -0.45 + 0.75 * ss(0.5, 0.95, u) elseif done > 0.5 then 0 else 0.05 + 0.75 * ss(1.55, 2.5, u)
		T.nrx += 0.10 * hush + 0.30 * ss(1.7, 2.6, u) * (1 - done) -- head back: it is above him
		T.crx += 0.07 * ss(1.8, 2.8, u) * (1 - done)
		T.nry += -0.10 * q[7] * k
		T.stiff = if u > 1.22 and u < 1.6 then 3.2 elseif u < 1.22 then 1.7 else 1.25
	end
end
return Swish
