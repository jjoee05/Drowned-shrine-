--!nonstrict
-- RAT. Owner: creatures. One piece on the bone Root (art/models/front_critters.mjs): posture and scurry only.
-- Anim names: idle(loop: sniffs, freezes, turns in jerks) walk = run(loop, follows the speed: a low scurry with stops in it) sit(loop, up on its haunches, washing) squeak(0.6 → idle) sleep(loop). Attribute: LookAt.
local B = require("./_beast")
local A, CF, rad, sin, max, min, floor = CFrame.Angles, CFrame.new, math.rad, math.sin, math.max, math.min, math.floor
local bump = B.bump
return function(rig, s, t, dt)
	dt = min(dt, 0.1)
	local m, n, at = rig.mem, s.anim, s.animT
	if n == "squeak" and at > 0.6 then n = "idle" end
	local u = t + s.seed * 2.7
	local y, pitch, yaw, roll, k = 0, 0, 0, 0, 260
	if n == "walk" or n == "run" then
		local v = min(1, s.speed / 6)
		m.ph = (m.ph or 0) + dt * (4 + s.speed * 2.4)
		y, pitch, yaw, roll = math.abs(sin(m.ph)) * 0.05 * v, sin(m.ph * 2) * 5 * v, sin(m.ph) * 9 * v, sin(m.ph + 1) * 4 * v
		k = 900
	elseif n == "sit" then
		local w = max(0, sin(u * 0.8))
		pitch, y, yaw = 42 + sin(t * 17) * 4 * w, 0.03, (B.hash(floor(u * 0.4)) - 0.5) * 40
	elseif n == "squeak" then
		pitch, y = 20 * bump(0, 0.08, 0.3, 0.6, at) + sin(t * 60) * 2, 0.12 * bump(0, 0.07, 0.1, 0.25, at)
	elseif n == "sleep" then
		pitch, roll, k = sin(t * 2.2) * 1.5 - 3, 6, 30
	else
		local still = B.hash(floor(u * 0.7) + 9) > 0.55 and 0 or 1
		pitch = 6 * B.hash(floor(u * 0.7)) + sin(t * 26) * 1.7 * still
		yaw = (B.hash(floor(u * 0.7) + 3) - 0.5) * 60
	end
	if s.lookAt and s.root and (n == "idle" or n == "sit") then yaw = yaw * 0.25 + math.deg((B.gaze(s, Vector3.new(0, 0.4, -0.4), s.lookAt, rad(150), rad(30), rig.scale))) end
	local v = B.spring(m, "p", Vector3.new(pitch, yaw, roll), k, math.sqrt(k) * 1.6, dt)
	y = B.spring(m, "y", y, 500, 34, dt)
	rig.pose.Root = CF(0, y, 0) * A(0, rad(v.Y), 0) * CF(0, 0.05, 0.3) * A(rad(v.X), 0, rad(v.Z)) * CF(0, -0.05, -0.3)
end
