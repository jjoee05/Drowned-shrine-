--!nonstrict
-- BEING CARRIED: what the arms do on a horse's back, on a log in a river, on a wagon. Owner: hands. Pure: no Roblox services, so tools/feel_pose.luau shows exactly this ({ "ride": "run" | "lean" | "leap", "t": seconds }).
-- Until 31 Dec the hands knew only of walking: at a full gallop they hung there as if one were waiting for somebody.
-- Nobody has to tell it: client/Viewmodel gives it the eye, frame by frame. An eye that flies along while the legs do not walk is riding.
--   local r = Riding.new()    r:step(dt, cf, walking)    cf = the camera, walking = studs per second on one's own feet
--   r:add(p, side, lamp)      written into a pose of Feel/Poses (right-hand numbers; the left is the mirror)    r.k = 0..1 how much it is a ride    r.hang = how a lantern hangs in it (radians about x and z)
-- Both arms come away from the body and up, to balance; everything the saddle does arrives in the shoulder first, the hand after it, the wrist last; into a bend the one arm sinks and the other rises; over a leap they float; wind pushes them back.
local Maths = require("./Maths")
local Riding = {}
Riding.__index = Riding
local V3 = Vector3.new
local clamp, sin = math.clamp, math.sin
function Riding.new()
	return setmetatable({ k = 0, t = 0, wind = 0, roll = 0, turn = 0, float = 0, vel = nil, mean = Vector3.zero, hang = Vector3.zero,
		arm = Maths.spring(Vector3.zero, 2.1, 0.42), hand = Maths.spring(Vector3.zero, 3, 0.36), lamp = Maths.spring(Vector3.zero, 0.95, 0.2) }, Riding)
end
function Riding:step(dt, cf, walking)
	if dt < 1e-4 then return end
	self.t += dt
	local at, was = cf.Position, self.at
	self.at = at
	if not was then return end
	local v = (at - was) / dt
	local jump = v.Magnitude > 260 -- moved by a script, not carried
	if jump then v = self.vel or Vector3.zero end
	local before = self.vel or v
	local vel = before:Lerp(v, 1 - math.exp(-22 * dt))
	self.vel = vel
	self.mean = self.mean:Lerp(vel, 1 - math.exp(-2.2 * dt)) -- where it all goes, without the bumps
	local flat = V3(vel.X, 0, vel.Z).Magnitude
	local want = if walking > 3 or jump then 0 else Maths.smooth(clamp((flat - 13) / 11, 0, 1))
	self.k += (want - self.k) * (1 - math.exp(-(if want > self.k then 2.6 else 4) * dt))
	if self.k < 0.002 and want == 0 then self.k = 0 end
	self.wind += (clamp((flat - 20) / 60, 0, 1) - self.wind) * (1 - math.exp(-2 * dt))
	-- the bumps: how the saddle moves against its own mean way, seen from the eye
	local bump = vel - self.mean
	local yaw = CFrame.lookAt(Vector3.zero, V3(cf.LookVector.X, 0, cf.LookVector.Z) + V3(0, 0, -1e-4))
	local b = yaw:VectorToObjectSpace(bump)
	self.arm.goal = V3(clamp(-b.X * 0.02, -0.2, 0.2), clamp(-b.Y * 0.05, -0.26, 0.26), clamp(-b.Z * 0.012, -0.16, 0.16))
	Maths.stepSpring(self.arm, dt)
	self.hand.goal = self.arm.p * 1.5
	Maths.stepSpring(self.hand, dt)
	self.roll += (clamp(cf.RightVector.Y, -0.7, 0.7) - self.roll) * (1 - math.exp(-5 * dt))
	self.float += (clamp(-self.mean.Y / 26, -0.4, 1) - self.float) * (1 - math.exp(-6 * dt)) -- going down: the arms stay up
	self.lamp.goal = V3(-0.62 * self.wind - self.arm.p.Y * 0.5, 0, clamp(-self.roll * 0.9 + b.X * 0.02, -0.5, 0.5))
	local h = Maths.stepSpring(self.lamp, dt)
	self.hang = V3(clamp(h.X, -0.95, 0.5), 0, clamp(h.Z, -0.6, 0.6)) * self.k
end
function Riding:add(p, side, lamp, steady) -- steady: 0..1, how much of it is held back (casting)
	local k = self.k * (1 - (steady or 0))
	if k <= 0 then return end
	local a, h, t, w = self.arm.p, self.hand.p, self.t + side * 1.7, self.wind
	local tip = self.roll * side -- this arm is on the high side (+) or the low one
	local shiver = 0.4 + 0.6 * w
	p[1] += (0.12 + 0.1 * w + a.X * side + 0.02 * sin(t * 2.3)) * k
	p[2] += (0.1 + 0.05 * w + a.Y + 0.55 * tip + 0.2 * math.max(self.float, -0.5) + 0.02 * sin(t * 1.7)) * k
	p[3] += (0.1 * w + a.Z - 0.08) * k
	p[4] += (7 * w + h.Y * 20 + 8 * self.float + 1.1 * shiver * sin(t * 11)) * k
	p[5] += (-6 * w - 10 * tip) * k
	p[6] += ((if lamp then 3 else -9) - 26 * tip + 16 * h.X + 1.4 * shiver * sin(t * 9.1)) * k
	p[7] += (h.Y * 26 - 6 * w + 1.6 * shiver * sin(t * 13)) * k
end
return Riding
