--!nonstrict
-- THE LAST EMBER: a coal in a cup of ash feathers, 1 stud. Owner: creatures. Carry it with the origin (y = 0) in the palms.
-- Anim names (seconds): idle(loop) gust(loop: the flames lie flat, away from Wind) shelter(loop: hands round it, a steady little flame) flare(1.4 → idle: fed or pleased) sputter(loop: nearly out)
--   out(1.6, holds: dark; a wisp left in one crack) hatch(2.6, holds: rocks, splits brighter and brighter; swap it for the phoenix's rebirth at 2.4)
-- Attributes: Heat 0..1 (default 1) = how much is left: flame height, colour, pulse · Wind (Vector3, world direction × strength 0..1): the flames lean with it in every anim.
local B = require("./_beast")
local V3, A, CF = Vector3.new, CFrame.Angles, CFrame.new
local sin, rad, min, max = math.sin, math.rad, math.min, math.max
local ss, bump, lerp = B.ss, B.bump, B.lerp
local COLD, HOT, WHITE = { 0.13, 0.05, 0.04 }, { 1, 0.4, 0.12 }, { 1, 0.88, 0.55 }
local function mixc(g, w) return Color3.new(lerp(lerp(COLD[1], HOT[1], g), WHITE[1], w), lerp(lerp(COLD[2], HOT[2], g), WHITE[2], w), lerp(lerp(COLD[3], HOT[3], g), WHITE[3], w)) end
local FAST = { flare = true, out = true, hatch = true }

return function(rig, s, t, dt)
	dt = min(dt, 0.1)
	local mem, P = rig.mem, rig.pose
	local n, at = s.anim, s.animT
	if n == "flare" and at > 1.4 then n = "idle" end
	local heat = math.clamp(tonumber(s.attr("Heat")) or 1, 0, 1)
	local breath = sin(t * lerp(3.4, 1.6, heat) + s.seed)
	local size, lean, rock, glow = lerp(0.25, 1, heat), 0, 0, lerp(0.25, 0.85, heat) + 0.12 * breath
	local jit = 1
	if n == "gust" then size, lean, jit = size * 0.9, 1, 2.2 glow -= 0.15
	elseif n == "shelter" then size, jit = size * 0.85, 0.35
	elseif n == "flare" then
		local k = bump(0, 0.18, 0.5, 1.4, at)
		size += 0.75 * k
		glow += 0.6 * k
	elseif n == "sputter" then
		local f = max(0, sin(t * 11) * sin(t * 4.3) + 0.25)
		size, glow = size * (0.1 + 0.5 * f), 0.12 + 0.4 * f
	elseif n == "out" then
		local k = ss(0, 1.2, at)
		size, glow = size * (1 - k), lerp(glow, 0.1 + 0.05 * breath, k)
	elseif n == "hatch" then
		local k = ss(0, 2.3, at)
		size, glow, rock = size * (1 - 0.5 * ss(0, 0.5, at)) + 1.3 * ss(1.9, 2.5, at), 0.7 + 0.9 * k, k
	end
	size = B.approach(mem, "size", size, FAST[n] and 16 or 8, dt)
	glow = B.approach(mem, "glow", glow, FAST[n] and 16 or 9, dt)
	-- wind in the thing's own space
	local w = s.attr("Wind")
	local dir = V3(0, 0, 0)
	if typeof(w) == "Vector3" and s.root then dir = (s.root - s.root.Position):Inverse() * w elseif lean > 0 then dir = V3(0.5, 0, 0.85) end
	dir = B.spring(mem, "wind", dir * (lean > 0 and 1.25 or 1), 60, 9, dt)
	P.Core = CF(0, 0.012 * breath, 0) * A(rad(rock * 9 * sin(t * 23)), rad(rock * 5 * sin(t * 17)), rad(rock * 10 * sin(t * 19)))
	for i = 1, 4 do
		local f = sin(t * (9 + i * 2.3) + i * 1.9) * 0.6 + sin(t * (15.7 + i) + i) * 0.4
		local k = math.clamp(size * (1 + 0.16 * f * jit) * (i == 1 and 1 or 0.92), 0, 2)
		-- the tongues cannot be scaled: they sink into the coal
		local tilt = rad(50) * min(1, dir.Magnitude)
		local d = dir.Magnitude > 1e-3 and dir.Unit or V3(0, 0, 1)
		local lay = CFrame.fromAxisAngle(V3(d.Z, 0, -d.X), tilt * (0.85 + 0.15 * f))
		P["Flame" .. i] = CF(0, -0.6 * max(0, 1 - k) + 0.12 * max(0, k - 1) + 0.07 * min(1, dir.Magnitude), 0) * lay * A(rad(f * 7 * jit), t * 0.7 + i, rad(sin(t * 7 + i * 2) * 6 * jit))
	end
	local g = math.clamp(glow, 0, 1.6)
	B.setGlow(rig, "ember", mixc(min(1, g), math.clamp(g - 1, 0, 1)))
	B.setGlow(rig, "heart", mixc(min(1, g * 1.15), math.clamp(g * 0.9 - 0.2, 0, 1)))
	B.setGlow(rig, "flame", mixc(min(1, g * 1.1), math.clamp(g * 0.5 - 0.1, 0, 1)))
	B.setGlow(rig, "flame2", mixc(min(1, g * 1.2), math.clamp(g * 0.9 - 0.15, 0, 1)))
end
