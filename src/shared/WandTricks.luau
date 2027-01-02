--!nonstrict
-- THE WAND IN YOUR OWN HAND while you walk about: how it is held, looked at, tossed, spun and caught. Pure (CFrame maths only): client/Viewmodel, the film (tools/trick_film) and the test use the same. Owner: hands and interface chat, 30 Dec.
--   local w = Tricks.new("wand_f_fine")         nil when nobody measured that wand (HandGrip)
--   w:prepare() → bool                          works out ONE finger per call; true when the grip is ready. Nothing is solved later: no hitch in play
--   w:toss(name?)                               starts "toss" | "spin" | "high" (nil = the next of the chain); a press close to the catch is kept and flows on. → name or nil when it is too early
--   w:inspect(on)                               lifts it to the eye and stays there; w:turn(dx, dy) turns it (stick, mouse, finger)
--   w:step(dt) → events                         { { name = "whoosh"|"release"|"catch"|"perfect"|"spark"|"raise"|"lower"|"hum", k = 0..1 }, ... }
--   w:pose(off?) → { root, pose, wand, held, glow, act }      in the eye's frame, in wand units (multiply positions by the size of the hands). off = { x, y, z, rx, ry, rz } on top (casting, sway)
-- Space: the eye looks along -Z, x right, y up. a, b, s of the hand = yaw, pitch, roll: s 90 palm down, 0 thumb up, -90 palm up.
local HandPose = require("./HandPose")
local H = require("./WandHandling")
local V3, CF, A, rad = Vector3.new, CFrame.new, CFrame.Angles, math.rad
local sin, cos, pi, clamp, exp, min, max, abs = math.sin, math.cos, math.pi, math.clamp, math.exp, math.min, math.max, math.abs
local W = {}
W.__index = W
local chan = H.chan
local HOLD_AT, HOLD_DIR = V3(-0.45, 0.1, -0.87), V3(-0.1, 0.8, -0.59).Unit
local HOLD = CFrame.lookAt(HOLD_AT, HOLD_AT + HOLD_DIR, V3(1, 0, 0))
local ALONG = { -0.2, -0.3, -0.1, 0.1, 0.3 }
local FULL = { 166, -2, -4, -4, -4 }
local OPEN = { { 0.1, -0.5, -0.12, 0 }, { 0.12, 0.12, 0.16, 0.06 }, { 0.02, 0.1, 0.18, 0.08 }, { -0.08, 0.16, 0.22, 0.1 }, { -0.2, 0.24, 0.26, 0.12 } }
local CUP = { { 0, -0.3, 0.06, 0.1 }, { 0.09, 0.42, 0.5, 0.2 }, { 0.01, 0.42, 0.52, 0.22 }, { -0.06, 0.46, 0.56, 0.24 }, { -0.15, 0.52, 0.56, 0.26 } } -- ready to close on it
local MASS = -0.85 -- where along the wand it turns when nobody holds it
W.OPEN = OPEN
local function smooth(u) u = clamp(u, 0, 1) return u * u * u * (u * (6 * u - 15) + 10) end
W.REST = { x = 0.86, y = -1.02, z = -2.75, a = 24, b = 6, s = 26 }
local KEYS = { "x", "y", "z", "a", "b", "s" }

-- ── the tricks: moves that add up (WandHandling.chan), then the time the wand is on its own ──────────────────────
-- free = { from, to, how high, turns, axis in the wand's own frame }, hover = it stays over the open palm
local TRICKS = {
	toss = { len = 1.42, free = { 0.42, 1.0, 1.02, 1, V3(1, 0, 0) },
		x = { { 0.02, 0.4, -0.16 }, { 0.5, 0.45, -0.3 }, { 1.0, 0.42, 0 } },
		y = { { 0, 0.26, -0.3, "s" }, { 0.2, 0.26, 0.42, "h" }, { 0.46, 0.34, -0.02 }, { 0.74, 0.26, 0.2 }, { 0.98, 0.16, -0.16, "d" }, { 1.1, 0.32, 0, "o" } },
		z = { { 0, 0.3, 0.16 }, { 0.24, 0.3, -0.12 }, { 1.0, 0.4, 0 } },
		b = { { 0, 0.26, -20 }, { 0.2, 0.24, 30, "h" }, { 0.5, 0.4, 12 }, { 0.96, 0.16, 4, "d" }, { 1.08, 0.32, 0, "o" } },
		a = { { 0.1, 0.4, 8 }, { 1.0, 0.4, 0 } },
		s = { { 0.04, 0.34, -34 }, { 0.44, 0.4, -50 }, { 1.0, 0.4, 0, "o" } } },
	spin = { len = 1.72, hover = true, free = { 0.36, 1.3, 0.2, 3, V3(1, 0, 0) },
		x = { { 0, 0.4, -0.5 }, { 1.24, 0.46, 0 } },
		y = { { 0, 0.42, 0.34 }, { 0.5, 0.4, 0.42 }, { 1.24, 0.14, 0.24, "d" }, { 1.34, 0.36, 0, "o" } },
		z = { { 0, 0.4, 0.12 }, { 1.28, 0.42, 0 } },
		a = { { 0, 0.4, 18 }, { 1.28, 0.42, 0 } },
		b = { { 0, 0.4, 24 }, { 1.28, 0.42, 0, "o" } },
		s = { { 0, 0.4, -96, "a" }, { 0.7, 0.4, -104 }, { 1.28, 0.42, 0, "o" } } },
	high = { len = 1.95, free = { 0.5, 1.42, 1.95, 3, V3(1, 0, 0) },
		x = { { 0.04, 0.42, -0.22 }, { 0.62, 0.6, -0.5 }, { 1.44, 0.48, 0 } },
		y = { { 0, 0.34, -0.42 }, { 0.26, 0.28, 0.6, "h" }, { 0.56, 0.4, -0.12 }, { 1.12, 0.3, 0.34 }, { 1.4, 0.16, -0.2, "d" }, { 1.54, 0.4, 0, "o" } },
		z = { { 0, 0.34, 0.24 }, { 0.28, 0.3, -0.16 }, { 1.44, 0.46, 0 } },
		b = { { 0, 0.34, -26 }, { 0.26, 0.28, 40, "h" }, { 0.6, 0.5, 16 }, { 1.38, 0.16, 0, "d" }, { 1.5, 0.4, 0, "o" } },
		a = { { 0.1, 0.5, 14 }, { 1.44, 0.46, 0 } },
		s = { { 0.04, 0.4, -44 }, { 0.54, 0.5, -64 }, { 1.44, 0.48, 0, "o" } } },
}
W.CHAIN = { "toss", "spin", "high" }
for _, q in TRICKS do for _, k in KEYS do q[k] = chan(0, q[k]) end end
W.TRICKS = TRICKS
-- held to the eye: where the hand goes, against REST
local LOOK = { x = -0.5, y = 0.52, z = 1.12, a = 34, b = 0, s = -70 }
W.EARLY, W.LATE, W.PERFECT = 0.34, 0.3, 0.1 -- seconds before and after the catch in which a press chains; within PERFECT it rings

function W.new(name)
	local sk = HandPose.skin(name)
	if not sk then return nil end
	local shift = H.SHIFT[string.match(name, "^wand_(%a%a?)")] or 0
	return setmetatable({ name = name, sk = sk, shift = shift, hold = HOLD * CF(0, 0, -shift), grip = {}, clock = 0, look = 0, looking = false, tx = 0, ty = 0, gx = 0, gy = 0, gap = 0, chain = 0 }, W)
end
function W:prepare()
	local i = #self.grip + 1
	if i > 5 then return true end
	local f, list = HandPose.fingers[i], {}
	for dz = -3, 3 do for da = -3, 3 do
		local z, al = ALONG[i] + self.shift + dz * 0.018, rad(FULL[i]) + da * 0.09
		table.insert(list, { z, al, HandPose.reach(self.sk, z, al, f.pr) + 0.004 * abs(dz) + 0.004 * abs(da) })
	end end
	table.sort(list, function(a, b) return a[3] < b[3] end)
	local best, x = 1e9, nil
	for n = 1, 6 do
		local c = list[n]
		local q, miss, wall = HandPose.solve(i, self.sk, self.hold, c[1], c[2], 0)
		local cost = c[3] + miss * 8 + wall * 8
		if cost < best then best, x = cost, { q[1], q[2], q[3], q[4] } end
	end
	self.grip[i] = x
	return i == 5
end

function W:busy() return self.act ~= nil end
function W:toss(name)
	if self.looking then return nil end
	local a = self.act
	if a then
		local off = a.t - a.q.free[2]
		if off < -W.EARLY or off > W.LATE then return nil end
		if not self.next then
			self.chain += 1
			self.next = name or W.CHAIN[self.chain % #W.CHAIN + 1]
			self.sharp = abs(off) < W.PERFECT
		end
		return self.next
	end
	if self.look > 0.05 then return nil end
	self.chain = 0
	name = name or W.CHAIN[1]
	self.act = { name = name, q = TRICKS[name], t = 0 }
	return name
end
function W:inspect(on)
	if on and self.act then return false end
	if on ~= self.looking then
		self.looking, self.told = on, false
		if on then self.gx, self.gy = 0, 0 end
	end
	return true
end
function W:turn(dx, dy)
	self.gx, self.gy = self.gx + dx, clamp(self.gy + dy, -0.9, 0.75)
	self.touched = self.clock
end
function W:step(dt)
	local ev = {}
	self.clock += dt
	local before = self.look
	self.look = if self.looking then min(1, self.look + dt / 0.85) else max(0, self.look - dt / 0.6)
	if self.looking and not self.told then self.told = true table.insert(ev, { name = "raise", k = 1 }) end
	if before > 0.6 and self.look <= 0.6 and not self.looking then table.insert(ev, { name = "lower", k = 1 }) end
	if self.looking and self.clock - (self.touched or -9) > 1.6 then self.gx += dt * 0.42 end -- left alone it turns by itself, slowly, in the light
	local k = 1 - exp(-dt * 9)
	self.tx += (self.gx - self.tx) * k
	self.ty += (self.gy - self.ty) * k
	if not self.looking and self.look <= 0 then self.tx, self.ty, self.gx, self.gy = 0, 0, 0, 0 end
	local a = self.act
	if a then
		local t0 = a.t
		a.t += dt
		local f = a.q.free
		local function at(s, name, v) if t0 < s and a.t >= s then table.insert(ev, { name = name, k = v }) end end
		at(f[1] - 0.12, "whoosh", if a.name == "high" then 1 else 0.6)
		at(f[1], "release", f[3])
		if a.q.hover then at(f[1] + 0.1, "hum", 1) end
		at(f[2], "catch", if a.name == "high" then 1 else 0.7)
		if a.t >= f[2] and self.next then
			-- the catch IS the wind-up of the next one: what is left of this move dies away under it
			table.insert(ev, { name = if self.sharp then "perfect" else "spark", k = min(1, 0.35 + 0.2 * self.chain) })
			self.fade = { q = a.q, t = a.t, k = 1 }
			self.act = { name = self.next, q = TRICKS[self.next], t = 0 }
			self.next, self.sharp = nil, nil
		elseif a.t >= a.q.len then
			if a.name == "high" then table.insert(ev, { name = "spark", k = 0.7 }) end
			self.act = nil
		end
	end
	local g = self.fade
	if g then
		g.t += dt
		g.k -= dt / 0.6
		if g.k <= 0 then self.fade = nil end
	end
	return ev
end

local function base(self, t, off)
	local o = {}
	local a, g = self.act, self.fade
	local L = smooth(self.look)
	for _, k in KEYS do
		local v = W.REST[k] + LOOK[k] * L
		if a then v += a.q[k](a.t + t) end
		if g then v += g.q[k](g.t + t) * smooth(g.k) end
		o[k] = v
	end
	local n = self.clock + t
	-- a hand is never quite still, and held to the eye it turns with the player's own turning
	o.x += 0.007 * sin(n * 0.9) + 0.05 * sin(self.tx) * L
	o.y += 0.011 * sin(n * 1.45 + 1) + 0.1 * self.ty * L
	o.s += 1.2 * sin(n * 0.7 + 2) + 26 * sin(self.tx) * L
	o.a += 14 * sin(self.tx * 0.5 + 0.4) * L
	o.b += 34 * self.ty * L
	if off then
		o.x, o.y, o.z = o.x + off.x, o.y + off.y, o.z + off.z
		o.a, o.b, o.s = o.a + off.ry, o.b + off.rx, o.s + off.rz * 0.8
	end
	local p = V3(o.x, o.y, o.z)
	return CF(p) * CFrame.fromEulerAnglesYXZ(rad(o.b), rad(o.a), rad(o.s)) * CF(-HOLD_AT), p
end
W.base = base
function W:pose(off)
	local hand, p = base(self, 0, off)
	local a = self.act
	if a and a.q.hover then -- balancing: the palm keeps under it, in small quick corrections
		local f = a.q.free
		local e = smooth((a.t - f[1]) / 0.25) * smooth((f[2] - a.t) / 0.2)
		local n = self.clock
		hand *= A(0.07 * sin(n * 6.1) * e, 0.05 * sin(n * 4.3 + 1) * e, 0.08 * sin(n * 5.2 + 2) * e)
		hand += V3(0.035 * sin(n * 5.2) * e, 0.03 * sin(n * 6.7) * e, 0)
	end
	local grip = self.hold
	-- weight: the tip hangs back when the hand hurries
	do
		local e = 0.03
		local _, p0 = base(self, -0.05 - e, off)
		local _, p1 = base(self, -0.05, off)
		local _, p2 = base(self, -0.05 + e, off)
		local acc = (p0 + p2 - p1 * 2) / (e * e)
		local l = (hand * grip):VectorToObjectSpace(acc)
		local at = CF(0, 0, ALONG[1] + self.shift)
		grip = grip * at * A(0.1 * math.tanh(-l.Y * 0.011), 0.1 * math.tanh(l.X * 0.011), 0) * at:Inverse()
	end
	-- turned between the finger tips when it is looked at
	local roll = 0.5 * sin(self.tx * 1.3) * smooth(self.look)
	local wand = hand * grip * A(0, 0, roll)
	local open, held, glow = 0, true, 0
	if a then
		local f = a.q.free
		local u = (a.t - f[1]) / (f[2] - f[1])
		open = smooth((a.t - f[1] + 0.07) / 0.13) * (1 - smooth((a.t - f[2] + 0.09) / 0.12))
		if u > 0 and u < 1 then
			held = false
			local mass = CF(0, 0, MASS)
			if a.q.hover then -- it hangs over the open palm and spins on nothing: a wand is not a stick
				local e = smooth(min(u / 0.22, 1)) * smooth(min((1 - u) / 0.2, 1))
				-- it lies down flat over the palm and whirls there like a leaf on water: about the palm's own upright, never through the hand. It dips to one side as it gathers speed
				local out = hand:VectorToWorldSpace(V3(-1, 0, 0))
				local centre = hand * V3(-0.62, 0.02, -0.62)
				local here = (hand * grip) * mass
				local spin = 2 * pi * f[4] * (u * u * (3 - 2 * u))
				local at = here.Position:Lerp(centre, e) + out * (0.035 * sin(self.clock * 7) * e + 0.22 * sin(pi * min(u / 0.3, 1)) * (1 - e * 0.4))
				local z = here.LookVector
				local flat = CFrame.lookAt(V3(0, 0, 0), (z - out * z:Dot(out)).Unit, out)
				local lean = hand:VectorToWorldSpace(V3(0, cos(self.clock * 3), sin(self.clock * 3)))
				wand = CF(at) * CFrame.fromAxisAngle((out + lean * 0.13 * e).Unit, -spin) * here.Rotation:Lerp(flat, e) * mass:Inverse()
				glow = e
			else
				-- thrown and caught by the middle: a clean arc from where the hand let go to where it will be
				local save, n = a.t, self.clock
				local function then_(t) -- the frame of the held wand at another moment of this trick
					local h = base(self, t - save, off)
					return h * self.hold * mass
				end
				local from, to = then_(f[1]), then_(f[2])
				local arc = 4 * f[3] * u * (1 - u)
				local pos = from.Position:Lerp(to.Position, u) + V3(0, arc, -0.12 * sin(pi * u))
				local rot = from.Rotation:Lerp(to.Rotation, u)
				wand = CF(pos) * rot * CFrame.fromAxisAngle(f[5], 2 * pi * f[4] * u) * mass:Inverse()
				glow = 0.35 * sin(pi * u)
			end
		end
	end
	local pose = {}
	local free = smooth(open)
	for i, f in HandPose.fingers do
		local g, x = self.grip[i], {}
		local want = CUP
		if a and a.q.hover then want = OPEN end
		local late = clamp(free * 1.25 - (i - 1) * 0.05, 0, 1) -- one after the other, never all at once
		local breath = 0.012 * sin(self.clock * 1.3 + i)
		for k = 1, 4 do
			local y = if g then g[k] else CUP[i][k]
			x[k] = y + (want[i][k] - y) * late + (if k > 1 and late > 0.2 then breath * 3 else 0)
		end
		HandPose.bones(f, x, pose)
	end
	-- the arm comes from the elbow by the ribs, wherever the hand goes
	local wrist = hand.Position
	local elbow = V3(1.7, -2.7, 0.35) + (wrist - V3(1, -1.4, -2)) * V3(0.45, 0.35, 0.3)
	if off and off.lx then -- the arm works from the shoulder: cocked back the elbow goes up and out, in the throw it runs ahead of the hand and straightens
		local back, out = clamp((off.rx or 0) / 38, 0, 1), clamp(-(off.z or 0) / 0.6, 0, 1)
		elbow += V3(0.5, 1.15, 0.35) * back * back * (3 - 2 * back) + V3(-0.35, 0.75, -0.55) * out + V3(off.lx, off.ly, off.lz) * 1.3
	end
	local dir = (wrist - elbow).Unit
	local fwd = hand.LookVector
	local ax = fwd:Cross(dir)
	local turn = if ax.Magnitude > 1e-5 then CFrame.fromAxisAngle(ax.Unit, math.atan2(ax.Magnitude, fwd:Dot(dir))) else CF()
	pose.Hand, pose.Forearm = hand.Rotation, turn * hand.Rotation
	return { root = CF(wrist), pose = pose, wand = wand, hand = hand, pinch = p, held = held, glow = glow, open = open, act = if a then a.name elseif self.look > 0 then "inspect" else nil }
end
return W
