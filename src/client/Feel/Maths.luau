--!strict
-- Pure maths for game feel: springs, response curves, noise. No Roblox globals, tested by tools/tests/feel_maths.luau. Owner: controls.
local Maths = {}
local exp, sin, cos, sqrt, abs, min, max, floor, pi = math.exp, math.sin, math.cos, math.sqrt, math.abs, math.min, math.max, math.floor, math.pi

function Maths.clamp01(x: number): number return if x < 0 then 0 elseif x > 1 then 1 else x end
function Maths.lerp(a: number, b: number, t: number): number return a + (b - a) * t end
-- share of the way to the goal covered in dt at `rate` per second; the same feel at 30, 60 and 120 fps
function Maths.damp(rate: number, dt: number): number return 1 - exp(-rate * dt) end
function Maths.smooth(t: number): number
	t = Maths.clamp01(t)
	return t * t * (3 - 2 * t)
end
function Maths.outBack(t: number): number
	t = Maths.clamp01(t) - 1
	return 1 + 2.2 * t * t * t + 1.2 * t * t
end
function Maths.approach(a: number, b: number, step: number): number
	return if abs(b - a) <= step then b else a + (if b > a then step else -step)
end
-- shortest signed way from angle a to angle b, radians
function Maths.angleTo(a: number, b: number): number
	local d = (b - a) % (2 * pi)
	return if d > pi then d - 2 * pi else d
end

-- Exact damped spring (stable for any dt). Works for numbers and for anything with + - and * number (Vector3, Vector2).
export type Spring = { p: any, v: any, goal: any, freq: number, damp: number }
function Maths.spring(p: any, freq: number, damp: number): Spring
	return { p = p, v = p * 0, goal = p, freq = freq, damp = damp }
end
function Maths.stepSpring(s: Spring, dt: number): any
	local f, d = s.freq * 2 * pi, s.damp
	local o, v = s.p - s.goal, s.v
	local decay = exp(-d * f * dt)
	if abs(d - 1) < 1e-3 then
		s.p = (o * (1 + f * dt) + v * dt) * decay + s.goal
		s.v = (v * (1 - f * dt) - o * (f * f * dt)) * decay
	elseif d < 1 then
		local c = sqrt(1 - d * d)
		local i, j = cos(f * c * dt), sin(f * c * dt)
		local z = j / c
		s.p = (o * (i + d * z) + v * (z / f)) * decay + s.goal
		s.v = (v * (i - z * d) - o * (z * f)) * decay
	else
		local c = sqrt(d * d - 1)
		local r1, r2 = -f * (d - c), -f * (d + c)
		-- o(t) = a e^(r1 t) + b e^(r2 t), with a + b = o and r1 a + r2 b = v
		local b = (o * r1 - v) * (1 / (r1 - r2))
		local a = o - b
		local e1, e2 = exp(r1 * dt), exp(r2 * dt)
		s.p = a * e1 + b * e2 + s.goal
		s.v = a * (r1 * e1) + b * (r2 * e2)
	end
	return s.p
end
-- a push, in units of travel: v is added to the velocity
function Maths.kick(s: Spring, v: any) s.v = s.v + v end

-- Thumbstick → response. Radial dead zone (keeps diagonals true), outer saturation, then an exponent for fine aim near the centre.
function Maths.stick(x: number, y: number, dead: number, outer: number, power: number): (number, number)
	local m = sqrt(x * x + y * y)
	if m <= dead then return 0, 0 end
	local k = min(1, (m - dead) / (outer - dead))
	k = k ^ power / m
	return x * k, y * k
end
-- Extra turn speed that builds only while the stick is held hard over, so that you can turn round without losing fine aim.
function Maths.turnBoost(t: number, mag: number, dt: number): number
	return if mag > 0.92 then min(1, t + dt / 0.45) else max(0, t - dt / 0.12)
end
-- Touch look: slow drags are exact, flicks travel further. speed = screen heights per second.
function Maths.flick(speed: number): number return 1 + 0.75 * Maths.smooth((speed - 0.6) / 2.4) end

-- smooth value noise in -1..1, different for each channel
local function hash(n: number): number
	local s = sin(n * 127.1 + 11.7) * 43758.5453
	return (s - floor(s)) * 2 - 1
end
function Maths.noise(t: number, channel: number): number
	local i = floor(t)
	local f = Maths.smooth(t - i)
	return Maths.lerp(hash(i + channel * 57), hash(i + 1 + channel * 57), f)
end

-- number formatting shared by the purse and the timer
function Maths.clock(seconds: number): string
	local s = max(0, math.ceil(seconds))
	return string.format("%d:%02d", s // 60, s % 60)
end
function Maths.thousands(n: number): string
	local s = tostring(math.round(abs(n)))
	local out = string.reverse((string.gsub(string.reverse(s), "(%d%d%d)", "%1,")))
	if string.sub(out, 1, 1) == "," then out = string.sub(out, 2) end
	return (if n < 0 then "-" else "") .. out
end
return Maths
