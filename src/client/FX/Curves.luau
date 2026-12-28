--!strict
-- Pure curves shared by FX and Atmosphere. No Roblox globals. Owner: props.
local Curves = {}
local sin, exp, clamp = math.sin, math.exp, math.clamp
function Curves.smooth(x: number): number
	x = clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end
function Curves.outCubic(x: number): number return 1 - (1 - clamp(x, 0, 1)) ^ 3 end
function Curves.outQuint(x: number): number return 1 - (1 - clamp(x, 0, 1)) ^ 5 end
function Curves.inCubic(x: number): number return clamp(x, 0, 1) ^ 3 end
function Curves.outBack(x: number): number
	x = clamp(x, 0, 1) - 1
	return 1 + 2.70158 * x ^ 3 + 1.70158 * x ^ 2
end
-- 0 → 1 in `a`, stays for `h`, back to 0 in `r` (soft at both ends)
function Curves.env(t: number, a: number, h: number, r: number): number
	if t <= 0 then return 0 end
	if t < a then return Curves.outCubic(t / a) end
	if t < a + h then return 1 end
	return 1 - Curves.smooth((t - a - h) / math.max(r, 1e-4))
end
-- a flash that pops at once and dies away with a flutter: for light
function Curves.pop(t: number, dur: number): number
	if t < 0 or t >= dur then return 0 end
	local k = t / dur
	return (1 - k) ^ 2 * (0.88 + 0.12 * sin(t * 71))
end
-- candle flame brightness, mean ≈ 1, stays within 0.72 … 1.16. Slow breathing, quick shiver, and now and then a draught that nearly gets it
function Curves.flicker(t: number, seed: number): number
	local s = seed * 12.9898
	local v = 1 + 0.045 * sin(t * 2.3 + s) + 0.04 * sin(t * 9.1 + s * 1.7) + 0.03 * sin(t * 15.7 + s * 2.3) + 0.018 * sin(t * 27 + s * 0.6)
	local g = sin(t * 0.61 + s) * sin(t * 0.37 + s * 2.1) -- rarely near 1
	if g > 0.72 then v -= (g - 0.72) * 0.9 * (0.6 + 0.4 * sin(t * 31 + s)) end
	return clamp(v, 0.72, 1.16)
end
-- clock hours by the short way round
function Curves.clock(a: number, b: number, k: number): number
	local d = (b - a + 12) % 24 - 12
	return (a + d * k) % 24
end
-- lightning brightness: main stroke, dark gap, two dying return strokes
function Curves.strike(t: number): number
	if t < 0 or t > 0.75 then return 0 end
	local v = exp(-t * 26)
	if t > 0.11 then v = math.max(v, 0.75 * exp(-(t - 0.11) * 20)) end
	if t > 0.24 then v = math.max(v, 0.5 * exp(-(t - 0.24) * 9)) end
	return v
end
-- smooth pseudo-noise −1 … 1
function Curves.wander(t: number, seed: number): number
	return 0.5 * sin(t * 1.1 + seed * 6.1) + 0.3 * sin(t * 2.3 + seed * 11.7) + 0.2 * sin(t * 4.1 + seed * 3.3)
end
-- one step of a small falling thing. Returns y, vy, landed
function Curves.fall(y: number, vy: number, gravity: number, floor: number?, bounce: number, dt: number): (number, number, boolean)
	vy -= gravity * dt
	y += vy * dt
	if floor and y < floor then
		if vy < -3 and bounce > 0 then return floor, -vy * bounce, false end
		return floor, 0, true
	end
	return y, vy, false
end
return Curves
