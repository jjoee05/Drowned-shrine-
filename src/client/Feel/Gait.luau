--!strict
-- Pure walking model: velocity with weight, and a stride driven by distance (never by time), so feet, bob and sound always agree.
-- No Roblox globals. Tested by tools/tests/feel_gait.luau. Owner: controls.
local Maths = require("./Maths")
local Gait = {}
Gait.WALK = 9.6 -- studs per second (3 m/s, a brisk shopkeeper)
Gait.SPRINT = 15.2
Gait.STRAFE = 0.86
Gait.BACK = 0.7
Gait.SPRINT_CONE = 0.55 -- how far forward the stick must point to sprint

export type Body = { vx: number, vz: number, sprint: number }
function Gait.body(): Body return { vx = 0, vz = 0, sprint = 0 } end

-- mx = right, mz = forward, both -1..1 in the player's own frame. Returns the wanted velocity in that frame.
function Gait.wish(mx: number, mz: number, sprint: number, mul: number): (number, number)
	local m = math.min(1, math.sqrt(mx * mx + mz * mz))
	if m < 1e-3 then return 0, 0 end
	local fx, fz = mx / math.max(m, math.sqrt(mx * mx + mz * mz)), mz / math.max(m, math.sqrt(mx * mx + mz * mz))
	-- an ellipse: full pace ahead, less sideways, least backwards
	local along = if fz >= 0 then 1 else Gait.BACK
	local n = math.sqrt((fx / Gait.STRAFE) ^ 2 + (fz / along) ^ 2)
	local ahead = Maths.clamp01((fz - Gait.SPRINT_CONE) / (1 - Gait.SPRINT_CONE))
	local pace = Maths.lerp(Gait.WALK, Gait.SPRINT, sprint * math.min(1, ahead * 1.6))
	local len = math.sqrt(fx * fx + fz * fz)
	local s = pace * m * mul / math.max(n, 1e-3)
	return fx / len * s, fz / len * s
end
-- weight: quick bite, soft finish, braking harder than starting, little say in the air. World-space in, world-space out.
function Gait.step(b: Body, wx: number, wz: number, grounded: boolean, dt: number)
	local dx, dz = wx - b.vx, wz - b.vz
	local d = math.sqrt(dx * dx + dz * dz)
	if d < 1e-4 then return end
	local stopping = wx * wx + wz * wz < b.vx * b.vx + b.vz * b.vz
	local k, lin = if stopping then 10.5 else 7.5, if stopping then 14 else 9
	if not grounded then k, lin = 1.4, 2 end
	-- exponential towards the goal plus a constant pull that ends the tail
	local move = math.min(d, d * Maths.damp(k, dt) + lin * dt)
	b.vx += dx / d * move
	b.vz += dz / d * move
end
function Gait.sprintBlend(s: number, on: boolean, dt: number): number
	return Maths.approach(s, if on then 1 else 0, dt / (if on then 0.42 else 0.22))
end

export type Stride = { phase: number, amp: number, side: number }
function Gait.stride(): Stride return { phase = 0, amp = 0, side = 1 } end
function Gait.stepLength(speed: number): number return 1.9 + 0.2 * speed end
-- advances the stride by the distance really covered. Returns true on the frame a foot lands.
function Gait.advance(s: Stride, speed: number, grounded: boolean, dt: number): boolean
	local want = if grounded then Maths.clamp01(speed / Gait.WALK) else 0
	s.amp += (want - s.amp) * Maths.damp(if want > s.amp then 7 else 9, dt)
	if not grounded or speed < 0.6 then
		if s.amp < 0.03 then s.phase = math.floor(s.phase) + 0.5 end -- at rest both feet are down: the first footfall comes half a step after setting off
		return false
	end
	local before = math.floor(s.phase)
	s.phase += speed * dt / Gait.stepLength(speed)
	if math.floor(s.phase) > before then
		s.side = -s.side
		return true
	end
	return false
end
-- head travel for the current stride: x (studs right), y (studs up), pitch, roll (radians). `run` 0..1.
-- Lowest just after the foot lands, one vertical cycle a step, one sideways cycle every two steps (a flat figure of eight).
function Gait.bob(s: Stride, run: number): (number, number, number, number)
	local a = s.amp
	local step = (s.phase % 1) * 2 * math.pi
	local two = (s.phase % 2) * math.pi
	local y = -math.cos(step - 0.45) * Maths.lerp(0.05, 0.095, run) * a
	local x = math.sin(two) * Maths.lerp(0.04, 0.06, run) * a
	local pitch = math.cos(step - 0.1) * Maths.lerp(0.0016, 0.0042, run) * a
	local roll = -math.sin(two) * Maths.lerp(0.0022, 0.006, run) * a
	return x, y, pitch, roll
end
return Gait
