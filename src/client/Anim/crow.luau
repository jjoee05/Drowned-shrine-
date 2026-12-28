--!nonstrict
-- CROW on a lamp, wall or skull. Owner: creatures. The model (art/models/front_critters.mjs) is one piece on the bone Root, so everything here is posture: weight, tilts, hops.
-- Anim names: idle(loop: tilts, sidles, bobs) caw(1.4 → idle: three bows; sound at 0.1, 0.5, 0.9) peck(loop) walk = hop(loop, follows the speed) alarm(0.5 → idle: ducks before it goes) sleep(loop). Attribute: LookAt (turns to it in jumps).
local B = require("./_beast")
local A, CF, rad, sin, max, min, floor, pi = CFrame.Angles, CFrame.new, math.rad, math.sin, math.max, math.min, math.floor, math.pi
local bump, ss, lerp = B.bump, B.ss, B.lerp
return function(rig, s, t, dt)
	dt = min(dt, 0.1)
	local m, n, at = rig.mem, s.anim, s.animT
	if (n == "caw" and at > 1.4) or (n == "alarm" and at > 0.5) then n = "idle" end
	local u = t + s.seed * 1.9
	local y, z, pitch, yaw, roll, fast = 0, 0, 0, 0, 0, 16
	if n == "walk" or n == "hop" or n == "run" then
		m.ph = ((m.ph or 0) + dt * max(1.6, s.speed / 1.3)) % 1
		local j = max(0, sin(m.ph * pi * 1.45))
		y, pitch, roll, fast = j * 0.32, -12 + j * 14, sin(floor(t * 2) * 3) * 4, 40
	elseif n == "peck" then
		local k = u % 1.9
		local d = bump(0, 0.09, 0.12, 0.3, k) + bump(0.4, 0.49, 0.52, 0.7, k) + bump(0.75, 0.84, 0.87, 1.1, k)
		pitch, y, z, yaw, fast = -38 * d, -0.04 * d, -0.12 * d, (B.hash(floor(u / 1.9)) - 0.5) * 70, 34
	elseif n == "caw" then
		local d = bump(0, 0.1, 0.24, 0.4, at) + bump(0.4, 0.5, 0.64, 0.8, at) + bump(0.8, 0.9, 1.04, 1.3, at)
		pitch, z, y, fast = 14 - 34 * d, -0.08 * d, 0.03 * d, 26
	elseif n == "alarm" then
		pitch, y, fast = -22 * bump(0, 0.12, 0.2, 0.4, at), -0.12 * bump(0, 0.12, 0.2, 0.4, at), 40
	elseif n == "sleep" then
		local b = sin(t * 1.1)
		pitch, y, roll, fast = -9 + b * 1.2, -0.05 + b * 0.008, 3, 3
	else
		local i = floor(u * 0.9)
		roll, pitch, yaw = (B.hash(i) - 0.5) * 30, (B.hash(i + 40) - 0.6) * 20, (B.hash(floor(u * 0.33)) - 0.5) * 80
		local side = bump(2, 2.1, 2.2, 2.34, u % 7) -- a step along the branch
		y = 0.09 * side
		m.sx = B.approach(m, "sxv", (B.hash(floor((u - 2.1) / 7)) - 0.5) * 0.3, 18, dt)
	end
	if s.lookAt and s.root and n ~= "sleep" and n ~= "walk" and n ~= "hop" and n ~= "peck" then
		local ly = B.gaze(s, Vector3.new(0, 1.1, -0.3), s.lookAt, rad(170), rad(30), rig.scale)
		if math.abs(math.deg(ly) - (m.ly or 0)) > 14 then m.ly = math.deg(ly) + 24 * (B.hash(floor(t)) > 0.5 and 1 or -1) end -- a crow looks at you with one eye
		yaw = m.ly or 0
	end
	local v = B.spring(m, "p", Vector3.new(pitch, yaw, roll), fast * 14, fast * 1.5, dt)
	local o = B.spring(m, "o", Vector3.new(m.sx or 0, y, z), fast * 16, fast * 1.6, dt)
	rig.pose.Root = CF(o) * A(0, rad(v.Y), 0) * CF(0, 0.12, 0) * A(rad(v.X), 0, rad(v.Z)) * CF(0, -0.12, 0)
end
