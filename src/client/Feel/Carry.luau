--!nonstrict
-- CARRYING A THING ABOUT: what the arm does while the legs walk, run, stop and stand. Owner: hands. Pure: no Roblox services, so tools/feel_pose.luau shows exactly this ({ "walk": 0..1 run, "t": seconds }).
-- Until 30 Dec the wand was glued to the glass: 0.03 studs of bob, the same at rest as a picture.
--   local c = Carry.new(random)    c:step(dt, b)    b = { phase, amp, run, ahead, side, grounded, bob }  (as Camera.body)
--   c:add(p, side, weight)         writes it into a pose of Feel/Poses. weight = how free this hand is: 1 = only carrying, 0 = at work
-- Walking: the hand goes with the other leg, low and forward in a flat bow; the wrist hears every footfall a moment late, the tip nods. Running: a bent elbow pumps, the wand comes up out of the way.
-- Setting off the hand hangs back, stopping it swings on. Standing: breath, and every few seconds another way to stand.
local Maths = require("./Maths")
local Carry = {}
Carry.__index = Carry
local sin, cos, pi, clamp = math.sin, math.cos, math.pi, math.clamp
local V3 = Vector3.new
-- ways to stand: x y z rx ry rz wx. The first is the resting pose itself
local STAND = {
	{ 0, 0, 0, 0, 0, 0, 0 },
	{ -0.1, -0.13, 0.05, -11, 9, 9, -8 }, -- let down, the tip towards the floor
	{ 0.07, 0.06, 0.09, 11, -7, -15, 9 }, -- up against the shoulder
	{ -0.17, -0.02, -0.02, 4, 17, 17, 2 }, -- across the body
	{ 0.05, -0.17, 0.11, -5, -4, -11, -5 }, -- hanging, weight on the other leg
}
Carry.STAND = STAND
-- ways to hold a lantern while one stands in the dark
local LAMP = {
	{ 0, 0, 0, 0, 0, 0, 0 },
	{ 0.1, 0.36, -0.26, 5, -4, -8, 8 }, -- up and out: what is over there
	{ -0.16, -0.12, -0.24, -6, 6, 8, -6 }, -- low and across: what did I step on
	{ -0.06, 0.22, 0.04, 3, 10, 4, 4 }, -- before the face
	{ 0.2, 0.1, 0.12, 0, -8, -10, -4 }, -- in close, to one side
}
Carry.LAMP = LAMP
function Carry.new(random)
	local self = setmetatable({ random = random or math.random, t = 0, foot = 0, still = 0, next = 2.5, at = 1, free = 0 }, Carry)
	self.pull = Maths.spring(Vector3.zero, 1.7, 0.42) -- the body sets off, the arm comes after
	self.jolt = Maths.spring(Vector3.zero, 3.4, 0.33) -- a footfall in the wrist
	self.a, self.v = { 0, 0, 0, 0, 0, 0, 0 }, { 0, 0, 0, 0, 0, 0, 0 }
	self.b = { phase = 0, amp = 0, run = 0, bob = 1 }
	self.lamp = { a = { 0, 0, 0, 0, 0, 0, 0 }, v = { 0, 0, 0, 0, 0, 0, 0 }, at = 1, next = 1.6 }
	self.hang = Maths.spring(Vector3.zero, 1.05, 0.13) -- the lantern under the hand: it hears of every move of the hand and is long in coming to rest
	return self
end
function Carry:step(dt, b)
	self.t += dt
	self.b = b
	local ax = ((b.side or 0) - (self.side or b.side or 0)) / math.max(dt, 1e-3)
	local az = ((b.ahead or 0) - (self.ahead or b.ahead or 0)) / math.max(dt, 1e-3)
	self.side, self.ahead = b.side or 0, b.ahead or 0
	-- a big push, soon over: the spring makes the swing out of it
	self.pull.goal = V3(clamp(-ax * 0.004, -0.16, 0.16), if b.grounded == false then 0.12 else 0, clamp(az * 0.0052, -0.2, 0.24)) * b.bob
	Maths.stepSpring(self.pull, dt)
	local foot = math.floor(b.phase)
	if foot ~= self.foot then
		self.foot = foot
		if b.grounded ~= false then Maths.kick(self.jolt, V3((0.85 + 1.5 * b.run) * b.amp, (if foot % 2 == 0 then 1 else -1) * (0.3 + 0.5 * b.run) * b.amp, 0) * b.bob * (0.85 + 0.3 * self.random())) end
	end
	Maths.stepSpring(self.jolt, dt)
	-- standing: after a while the weight goes to the other leg and the hand finds another place
	self.still = if b.amp > 0.12 then 0 else self.still + dt
	if self.still == 0 then self.at, self.next = 1, 2 + 2 * self.random() elseif self.still > self.next then
		local n = 1 + math.floor(self.random() * (#STAND - 1) * 0.999)
		if n >= self.at then n += 1 end
		self.at, self.next = n, self.still + 4 + 4.5 * self.random()
	end
	local to = STAND[self.at]
	local w, z = if self.still > 0 then 2.3 else 7, 0.82
	for i = 1, 7 do -- the arm settles first, the wrist last
		local f = w * (if i <= 3 then 1.15 elseif i <= 6 then 1 else 0.8)
		self.v[i] += ((to[i] - self.a[i]) * f * f - 2 * z * f * self.v[i]) * dt
		self.a[i] += self.v[i] * dt
	end
end
function Carry:light(dt, quiet) -- the other hand, with a lantern in it: call after step. quiet = there is something else to do: it stays where it rests
	local l = self.lamp
	if self.still == 0 or quiet then l.at, l.next = 1, self.still + 1.2 + 1.6 * self.random() elseif self.still > l.next then
		local n = 1 + math.floor(self.random() * (#LAMP - 1) * 0.999)
		if n >= l.at then n += 1 end
		l.at, l.next = n, self.still + 3 + 4 * self.random()
	end
	local to = LAMP[l.at]
	local w = if self.still > 0 then 2.5 else 6 -- it is heavy: slow to start, and it goes a little too far
	local ax, az = l.v[1], l.v[3]
	for i = 1, 7 do
		local f = w * (if i <= 3 then 1.1 else 0.85)
		l.v[i] += ((to[i] - l.a[i]) * f * f - 2 * 0.72 * f * l.v[i]) * dt
		l.a[i] += l.v[i] * dt
	end
	ax, az = l.v[1] - ax, l.v[3] - az
	Maths.kick(self.hang, V3(clamp(-az * 2.4, -0.3, 0.3), 0, clamp(ax * 2.4, -0.3, 0.3)))
	local still = 1 - clamp(self.b.amp * 2, 0, 1)
	self.hang.goal = V3(0.022 * sin(self.t * 0.93), 0, 0.034 * sin(self.t * 1.31 + 0.6)) * still
	return Maths.stepSpring(self.hang, dt) -- radians: about x, about z
end
function Carry:add(p, side, weight, lamp)
	local b, t = self.b, self.t
	local amp, run, bob = b.amp, b.run, b.bob
	local two = (b.phase % 2) * pi + (if side == 1 then 0 else pi)
	local walk = amp * (1 - run) * bob
	local fast = amp * run * bob
	local w = weight
	-- the swing. s = forward and back, c = a quarter of a step later: what comes after
	local s, c = sin(two), cos(two)
	local up = 0.5 - 0.5 * cos(two * 2 - 0.9)
	p[1] += (-0.05 * s * walk - (0.13 + 0.13 * s) * fast) * w
	p[2] += ((0.055 * s * s - 0.075 * up) * walk - 0.05 * walk + (0.02 + 0.25 * s - 0.09 * up) * fast) * w
	p[3] += (-0.15 * s * walk - (0.02 + 0.34 * s) * fast) * w
	p[4] += ((3.2 * s - 4.2 * c) * walk + (19 + 15 * s - 8 * c) * fast) * w
	p[5] += ((-3 * c) * walk + (4 + 7 * s) * fast) * w
	p[6] += ((4.5 * s + 2 * c) * walk + (6 + 13 * s) * fast) * w
	p[7] += ((-5.5 * c) * walk + (9 - 10 * c) * fast) * w
	-- setting off, stopping, stepping aside
	local l, j = self.pull.p, self.jolt.p
	p[1] += l.X * side * w
	p[2] += (l.Y - math.abs(l.Z) * 0.18) * w - j.X * 0.045
	p[3] += l.Z * w
	p[4] += (l.Z * 62 - j.X * 7) * w
	p[6] += (-l.X * 85 * side + j.Y * 9) * w
	p[7] += (l.Z * 48 - j.X * 17) * w
	-- standing
	if lamp then
		local rest = 1 - clamp(amp * 2, 0, 1)
		for i = 1, 7 do p[i] += self.lamp.a[i] * rest end
		p[2] += 0.02 * sin(t * 1.25 - 0.4) * rest
		p[4] += 1.3 * sin(t * 0.61 + 1) * rest
		p[6] += 1.6 * sin(t * 0.47) * rest
	elseif side == 1 then
		local rest = w * (1 - clamp(amp * 2, 0, 1))
		for i = 1, 7 do p[i] += self.a[i] * rest end
		local breath = sin(t * 1.25)
		p[2] += 0.018 * breath * rest
		p[4] += (1.1 * sin(t * 1.25 - 0.7) + 0.9 * sin(t * 0.53)) * rest
		p[6] += 1.5 * sin(t * 0.41 + 1) * rest
		p[7] += 1.4 * sin(t * 0.67 + 2) * rest
	end
end
return Carry
