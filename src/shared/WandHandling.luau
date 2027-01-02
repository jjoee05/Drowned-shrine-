--!nonstrict
-- THE MAKER PICKS UP A WAND: reach, lift, turn, weigh, sight, flourish, set down. A pure function of time, so it is the same at every frame rate. Owner: hands.
--   local h = Handling.new("wand_f_fine", restCFrame, S)     rest = WandRest of world/Inspect.luau (grip at the marker, tip along its look vector), S = its Scale
--   local o = h:at(t)          o.wand, o.wrist (root of hand_fine_right), o.pose (Rig.pose), o.cam, o.fov, o.act, o.x (joint angles), o.miss
--   h:events(t0, t1)           → { {t, name, volume, pitch}, ... }: every sound or spark in (t0, t1], each exactly once whatever the steps
--   Handling.LENGTH            seconds
-- Everything is written in the viewer's frame: x right, y up, z toward the eye, 1 = one wand unit, origin = the grip where the wand lies.
-- One channel = a list of moves that ADD UP: { start, seconds, to, kind }. Moves may overlap, so the hand never stops between two of them. Nothing is linear.
local HandPose = require("./HandPose")
local V3, CF, A, rad = Vector3.new, CFrame.new, CFrame.Angles, math.rad
local clamp, exp, sin, cos, pi, max, min = math.clamp, math.exp, math.sin, math.cos, math.pi, math.max, math.min
local H = {}
H.__index = H
H.LENGTH = 14.6
H.CLEAR = { "still_orb" } -- props of the board that stand where the arm comes in; put them aside while the hand is out
H.CANDLE = { color = "#ffc890", brightness = 0.9, range = 6 } -- range in wand units
H.VIEW = rad(-65) -- the viewer looks this far to the right of where the wand points

local function smooth(u) return u * u * u * (u * (6 * u - 15) + 10) end
-- s: slow, fast, slow.  o: arrives a little too far and settles.  a: goes back a little first.  d: leaves quickly, arrives softly.  h: a heavy thing, slow to start
local function ease(kind, u)
	if u <= 0 then return 0 end
	if kind == "o" then
		local k = smooth(min(u / 0.62, 1))
		return k + (if u > 0.4 then 0.055 * sin((u - 0.4) * 11) * exp(-(u - 0.4) * 5) * smooth(min((u - 0.4) / 0.25, 1)) else 0)
	end
	if u >= 1 then return 1 end
	if kind == "a" then return smooth(u) - 0.55 * u * (1 - u) ^ 5 * smooth(min(u * 6, 1)) end
	if kind == "d" then return smooth(1 - (1 - u) ^ 1.7) end
	if kind == "h" then return smooth(u ^ 1.35) end
	return smooth(u)
end
local function chan(from, moves)
	return function(t)
		local v, was = from, from
		for _, m in moves do
			if t > m[1] then v += (m[3] - was) * ease(m[4] or "s", (t - m[1]) / m[2]) end
			was = m[3]
		end
		return v
	end
end
H.chan = chan

-- ── how the wand lies in the hand ───────────────────────────────────────────────────────────────────────────────────
-- hand space (see art/models/hands_fine.mjs): a line across the finger pads, 53 degrees off the forearm toward the thumb
local HOLD_AT, HOLD_DIR = V3(-0.45, 0.1, -0.87), V3(-0.1, 0.8, -0.59).Unit
local HOLD = CFrame.lookAt(HOLD_AT, HOLD_AT + HOLD_DIR, V3(1, 0, 0))
-- along the wand from HOLD_AT (+ toward the pommel): thumb, index, middle, ring, pinky
local ALONG = { -0.2, -0.3, -0.1, 0.1, 0.3 }
-- where the grip sits on each wand, so that fingers miss guards, thorns and shoots
local SHIFT = { a = 0.0, b = 0.0, c = 0.0, d = 0.15, e = 0.02, f = 0.0, g = 0.13, h = -0.16, i = 0.12, j = 0.015 } -- searched with tools/tests/away_hands <letter> <shift>
H.SHIFT = SHIFT
local PINCH = { 180 - 28, 34, 34, 30, 26 } -- on the board: from above, because the burl is in the way below
local FULL = { 166, -2, -4, -4, -4 } -- in the hand
for _, t in { PINCH, FULL } do for i, v in t do t[i] = rad(v) end end
local OPEN = { { -0.12, -0.34, -0.1, 0.05 }, { 0.08, 0.36, 0.42, 0.14 }, { 0.01, 0.42, 0.5, 0.18 }, { -0.06, 0.5, 0.56, 0.22 }, { -0.16, 0.56, 0.56, 0.24 } }
local LOOSE = { { 0, -0.12, 0.1, 0.12 }, { 0.03, 0.42, 0.55, 0.22 }, { 0, 0.55, 0.66, 0.28 }, { -0.03, 0.66, 0.74, 0.32 }, { -0.08, 0.74, 0.74, 0.34 } }

-- ── the clock ───────────────────────────────────────────────────────────────────────────────────────────────────────
local T = { touch = 1.32, lift = 1.72, turn = 2.7, weigh = 5.35, sight = 7.35, flick = 9.95, down = 11.2, land = 12.55, free = 12.95 }
H.T = T
local ACTS = { { 0, "reach" }, { T.touch, "grip" }, { T.lift, "lift" }, { T.turn, "turn" }, { T.weigh, "weigh" }, { T.sight, "sight" }, { T.flick, "flourish" }, { T.down, "down" }, { T.free, "leave" } }
-- which finger holds when: contact 0..1. Each has its own moment; during the first second of the lift they walk from the pinch to the full grip, one at a time
local HOLDS = {
	{ { T.touch - 0.34, 0.34, 1, "h" }, { T.free + 0.04, 0.4, 0, "s" } },
	{ { T.touch - 0.3, 0.32, 1, "h" }, { T.free, 0.4, 0, "s" } },
	{ { T.touch - 0.22, 0.32, 1, "h" }, { T.free - 0.05, 0.4, 0, "s" } },
	{ { T.lift + 0.3, 0.55, 1, "s" }, { T.down + 0.32, 0.5, 0, "s" } },
	{ { T.lift + 0.44, 0.6, 1, "s" }, { T.down + 0.2, 0.5, 0, "s" } },
}
-- a finger that lets go for a moment to take a better hold: { finger, start, seconds, height }
local WALK = {
	{ 3, T.lift + 0.62, 0.3, 0.05 }, { 2, T.lift + 0.84, 0.3, 0.05 }, { 1, T.lift + 1.08, 0.32, 0.05 },
	{ 1, T.down + 0.25, 0.3, 0.05 }, { 2, T.down + 0.45, 0.3, 0.05 }, { 3, T.down + 0.62, 0.3, 0.05 },
}

function H.new(name, rest, S)
	local sk = HandPose.skin(name)
	if not sk then return nil end
	local self = setmetatable({ name = name, sk = sk, S = S, rest = rest }, H)
	self.shift = SHIFT[string.match(name, "^wand_(%a%a?)")] or 0
	-- the viewer's frame
	local tip = rest.LookVector
	local yaw = math.atan2(-tip.X, -tip.Z)
	self.view = CF(rest.Position) * A(0, yaw + H.VIEW, 0)
	local r = self.view:ToObjectSpace(rest)
	self.lie = r -- the wand where it lies, in view units (position is zero)
	self.hold = HOLD * CF(0, 0, -self.shift) -- the wand's own frame in the hand
	local hand = r * self.hold:Inverse()
	local rx, ry, rz = hand:ToEulerAnglesYXZ()
	self.home = { a = math.deg(ry), b = math.deg(rx), s = math.deg(rz), p = hand * HOLD_AT }
	self.tipLow = (r * V3(0, 0, -2.78)).Y
	self:score()
	-- where each finger goes on THIS wand: near its natural place, but not on a thorn or a ridge
	self.spot = {}
	for i, f in HandPose.fingers do
		local q = {}
		for k, base in { PINCH[i], FULL[i] } do
			local list, W = {}, self.hold
			for dz = -3, 3 do
				for da = -3, 3 do
					local z, al = ALONG[i] + self.shift + dz * 0.018, base + da * 0.09
					table.insert(list, { z, al, HandPose.reach(sk, z, al, f.pr) + 0.004 * math.abs(dz) + 0.004 * math.abs(da) })
				end
			end
			table.sort(list, function(a, b) return a[3] < b[3] end)
			local best = 1e9
			for n = 1, 16 do -- the smoothest places first; then the one the whole finger fits
				local c = list[n]
				local _, miss, wall = HandPose.solve(i, sk, W, c[1], c[2], 0)
				local cost = c[3] + miss * 8 + wall * 8
				if cost < best then best, q[k] = cost, { c[1], c[2] } end
			end
		end
		self.spot[i] = q
	end
	self.keys = {}
	return self
end

-- ── the score ───────────────────────────────────────────────────────────────────────────────────────────────────────
function H:score()
	local h, p = self.home, self.home.p
	local C = {}
	self.C = C
	-- p = where the pinch is; a, b, s = where the hand points (yaw, pitch) and how it is turned: s = 90 palm down, 0 thumb up, -90 palm up
	C.x = chan(p.X + 1.5, { { 0.15, 1.1, p.X, "d" }, { T.lift + 0.1, 1.2, -0.25 }, { T.turn + 0.9, 1.6, -0.55 }, { T.weigh - 0.3, 1.0, -0.85, "s" }, { T.sight - 0.1, 1.25, -0.72 }, { T.flick - 0.05, 0.7, -0.35 }, { T.down - 0.1, 1.25, p.X }, { T.free + 0.42, 1.2, p.X + 1.7, "a" } })
	C.y = chan(p.Y + 0.95, { { 0.1, 0.8, p.Y + 0.34, "s" }, { 0.72, 0.6, p.Y, "s" }, { T.lift - 0.02, 1.15, p.Y + 1.15, "h" }, { T.turn + 0.5, 1.5, p.Y + 1.3 },
		{ T.weigh - 0.35, 0.8, p.Y + 0.95 }, { T.weigh + 0.35, 0.34, p.Y + 1.13, "s" }, { T.weigh + 0.62, 0.42, p.Y + 0.9, "s" }, { T.weigh + 1.0, 0.32, p.Y + 1.04, "s" }, { T.weigh + 1.24, 0.5, p.Y + 0.95, "o" },
		{ T.sight - 0.15, 1.2, p.Y + 1.62, "h" }, { T.flick - 0.1, 0.6, p.Y + 1.2 }, { T.flick + 0.42, 0.5, p.Y + 1.32, "o" }, { T.down - 0.05, 0.9, p.Y + 0.3 }, { T.down + 0.7, T.land - T.down - 0.7, p.Y, "s" },
		{ T.free + 0.3, 0.9, p.Y + 0.5, "s" }, { T.free + 0.8, 0.9, p.Y + 0.9 } })
	C.z = chan(p.Z + 1.5, { { 0.1, 1.2, p.Z, "d" }, { T.lift + 0.15, 1.2, 0.55 }, { T.weigh - 0.4, 1.0, 0.75 }, { T.sight - 0.1, 1.3, 1.25 }, { T.flick - 0.1, 0.7, 0.75 }, { T.down - 0.1, 1.2, p.Z }, { T.free + 0.35, 1.3, p.Z + 1.7, "a" } })
	C.a = chan(h.a + 14, { { 0.1, 1.1, h.a, "d" }, { T.lift + 0.2, 1.3, 26 }, { T.turn + 1.2, 1.4, 34 }, { T.weigh - 0.45, 1.0, 22 }, { T.sight - 0.2, 1.25, 53 }, { T.flick - 0.1, 0.42, 30, "a" }, { T.flick + 0.28, 0.55, 44, "o" }, { T.down - 0.1, 1.2, h.a }, { T.free + 0.4, 1.0, h.a + 12 } })
	C.b = chan(h.b + 10, { { 0.2, 1.0, h.b, "d" }, { T.lift + 0.1, 1.2, 8 }, { T.weigh - 0.4, 0.9, 4 }, { T.sight - 0.2, 1.2, 2 }, { T.flick - 0.15, 0.45, 22 }, { T.flick + 0.22, 0.5, 2, "o" }, { T.down - 0.05, 1.15, h.b }, { T.free + 0.35, 0.9, h.b + 14 } })
	C.s = chan(h.s - 16, { { 0.25, 0.95, h.s, "d" }, { T.lift - 0.02, 0.45, h.s + 7, "s" }, { T.lift + 0.32, 1.35, 38, "s" }, { T.turn + 0.75, 1.5, -6 }, { T.weigh - 0.6, 1.05, -72, "a" }, { T.sight - 0.15, 1.2, -84 }, { T.flick - 0.12, 0.5, -20, "a" }, { T.flick + 0.26, 0.5, 18, "o" }, { T.down - 0.15, 1.2, h.s }, { T.free + 0.4, 1.0, h.s - 24 } })
	-- the wand turned between the finger tips, pads riding with the wood
	C.roll = chan(0, { { T.turn + 0.35, 0.8, 26, "a" }, { T.turn + 1.35, 1.0, -22, "s" }, { T.sight + 0.95, 1.15, 24, "s" }, { T.flick - 0.25, 0.5, 0, "s" } })
	C.slack = chan(0, { { T.lift + 0.1, 0.5, 1 }, { T.weigh + 0.1, 0.3, 2.6 }, { T.weigh + 1.6, 0.5, 1 }, { T.land - 0.45, 0.4, 0 } })
	C.hold = {}
	for i, m in HOLDS do C.hold[i] = chan(0, m) end
	C.loose = chan(1, { { 0.35, 0.7, 0, "s" }, { T.free + 0.35, 0.9, 1, "s" } })
	-- the eye
	C.ex = chan(-0.95, { { T.lift, 1.6, -0.75 }, { T.sight - 0.3, 1.4, -0.86 }, { T.flick, 1.2, -0.8 }, { T.down, 1.5, -0.95 } })
	C.ey = chan(2.65, { { T.lift, 1.6, 2.3 }, { T.sight - 0.3, 1.4, 2.12 }, { T.flick, 1.2, 2.3 }, { T.down, 1.5, 2.65 } })
	C.ez = chan(4.0, { { T.lift, 1.6, 4.5 }, { T.sight - 0.3, 1.4, 3.6 }, { T.flick - 0.1, 1.1, 4.4 }, { T.down, 1.5, 4.0 } })
	C.ep = chan(-33, { { T.lift + 0.1, 1.6, -21 }, { T.sight - 0.3, 1.4, -12 }, { T.flick - 0.1, 1.2, -19 }, { T.down - 0.1, 1.5, -33 } })
	C.ew = chan(2, { { T.lift + 0.2, 1.6, 0 }, { T.weigh - 0.3, 1.2, -4 }, { T.sight - 0.2, 1.3, 1 }, { T.down, 1.5, 2 } })
	C.fov = chan(40, { { T.sight - 0.2, 1.4, 36 }, { T.flick, 1.2, 40 } })
end

local function handAt(self, t)
	local C = self.C
	local rot = CFrame.fromEulerAnglesYXZ(rad(C.b(t)), rad(C.a(t)), rad(C.s(t)))
	-- a hand is never quite still
	local live = clamp((t - T.lift) / 1, 0, 1) * clamp((T.down + 0.4 - t) / 0.8, 0, 1)
	local p = V3(C.x(t) + 0.006 * sin(t * 1.9) * live, C.y(t) + 0.011 * sin(t * 1.45 + 1) * live, C.z(t))
	return CF(p) * rot * CF(-HOLD_AT), p
end
-- which finger, where, how firmly at time t
function H:touch(i, t, roll)
	local C = self.C
	local on, up, gi = clamp(C.hold[i](t), 0, 1), 0, 1
	for _, w in WALK do
		if w[1] == i then
			local u = (t - w[2]) / w[3]
			if u > 0 and u < 1 then up = w[4] * sin(u * pi) ^ 2 end
		end
	end
	local ride = 1
	if i <= 3 then -- the pad changes place only while it is off the wood
		local a, b = WALK[4 - i], WALK[3 + i]
		gi = smooth(clamp((t - a[2]) / a[3], 0, 1)) * (1 - smooth(clamp((t - b[2]) / b[3], 0, 1)))
	else -- while the wand is rolled the two small fingers open a little and let it pass
		ride = 0
		local r = C.roll
		up += 0.03 * smooth(clamp((math.abs(r(t + 0.1) - r(t)) + math.abs(r(t) - r(t - 0.1))) / 1.2, 0, 1))
	end
	if i > 3 then up += 0.035 * smooth(clamp((C.slack(t) - 1) / 0.6, 0, 1)) end -- and they let go to feel how heavy it is
	local p, f = self.spot[i][1], self.spot[i][2]
	return on, up, p[2] + (f[2] - p[2]) * gi + roll * ride, p[1] + (f[1] - p[1]) * gi
end
local RATE = 16 -- was 24: the joints are read through a curve, nobody sees it, and it is a third less to work out
-- finding where every joint goes is slow (about .3 ms a finger), so it is done once, 24 times a second along the whole performance, each answer starting from the last; h:at then reads between them.
-- h:prepare(n) works out n of these moments and says how much is done, 0..1. Call it while the lamp swings round. h:at does the rest by itself if it has to.
-- h:work() does ONE finger of one moment (about a fifth of prepare(1)) and says when all is done: for use inside a frame. prepare(1) every frame cost 10 ms and made the bench stutter on Xbox (Jamie, 30 Dec).
function H:work()
	local keys = self.keys
	if #keys > math.ceil(H.LENGTH * RATE) then return true end
	local p = self.part
	if not p then
		p = { i = 0, k = { only = true } }
		p.o = self:at(#keys / RATE, p.k)
		self.part = p
	end
	p.i += 1
	local i, o = p.i, p.o
	local on, up, al, z = self:touch(i, o.t, o.roll)
	local before = keys[#keys] and keys[#keys][i]
	if on > 0 then
		local q, miss = HandPose.solve(i, self.sk, o.W, z, al, o.roll, up, before and before.q)
		p.k[i] = { q = q, miss = miss }
	else p.k[i] = { q = nil, miss = 0 } end
	if i == 5 then
		p.k.only = nil
		table.insert(keys, p.k)
		self.part = nil
	end
	return false
end
function H:prepare(n)
	self.part = nil
	local keys, last = self.keys, math.ceil(H.LENGTH * RATE)
	while #keys <= last and n > 0 do
		n -= 1
		local k = {}
		table.insert(keys, k)
		self:at((#keys - 1) / RATE, k)
	end
	return (#keys) / (last + 1)
end
function H:fingers(o, keys)
	if keys and keys.only then return end
	local t = o.t
	local loose = self.C.loose(t)
	local a, b, c, d, u
	if not keys then
		local last = #self.keys
		if last * 1 < math.ceil(H.LENGTH * RATE) + 1 then self:prepare(1e9) last = #self.keys end
		local v = t * RATE
		local k = math.floor(v)
		u = v - k
		a, b, c, d = self.keys[max(k, 1)], self.keys[min(k + 1, last)], self.keys[min(k + 2, last)], self.keys[min(k + 3, last)]
	end
	for i, f in HandPose.fingers do
		local on, up, al, z = self:touch(i, t, o.roll)
		local x = {}
		if keys then
			local before = #self.keys > 1 and self.keys[#self.keys - 1][i]
			if on > 0 then
				local q, miss = HandPose.solve(i, self.sk, o.W, z, al, o.roll, up, before and before.q)
				keys[i] = { q = q, miss = miss }
			else keys[i] = { q = nil, miss = 0 } end
		else
			local q, p1, p2 = nil, b[i], c[i]
			if p1.q or p2.q then
				q = {}
				local y1, y2 = p1.q or p2.q, p2.q or p1.q
				local y0, y3 = a[i].q or y1, d[i].q or y2
				for k = 1, 4 do -- a smooth curve through the four nearest
					local m1, m2 = (y2[k] - y0[k]) * 0.5, (y3[k] - y1[k]) * 0.5
					local e = y2[k] - y1[k]
					q[k] = y1[k] + u * (m1 + u * (3 * e - 2 * m1 - m2 + u * (m1 + m2 - 2 * e)))
				end
			end
			for k = 1, 4 do
				local y = OPEN[i][k] + (LOOSE[i][k] - OPEN[i][k]) * loose
				x[k] = if q then y + (q[k] - y) * on else y
			end
			o.x[i], o.on[i], o.miss[i] = x, if up > 0 then 0 else on, max(p1.miss, p2.miss)
			HandPose.bones(f, x, o.pose)
		end
	end
end
local RELAX = 0.02
function H:at(t, keys) -- keys is for H:prepare only
	local C, S = self.C, self.S
	t = clamp(t, 0, H.LENGTH)
	local hand, p = handAt(self, t)
	local roll = rad(C.roll(t))
	-- weight: the tip hangs back when the hand speeds up. The wood turns about the pinch, the other fingers give
	local lag = V3(0, 0, 0)
	local slack = C.slack(t)
	if slack > 0 then
		local e, n = 0.03, 0
		for i = 1, 4 do
			local s = t - 0.02 - i * 0.022
			local _, p0 = handAt(self, s - e)
			local _, p1 = handAt(self, s)
			local _, p2 = handAt(self, s + e)
			lag += (p0 + p2 - p1 * 2) / (e * e)
			n += 1
		end
		lag = lag / n
	end
	local W = self.hold
	local held = t > T.lift and t < T.land
	if held then
		if slack > 0 then
			local l = (hand * W):VectorToObjectSpace(lag + V3(0, 0.9, 0)) -- a little of it is always there
			local k = RELAX * 0.5 * slack
			local m = 0.045 * min(slack, 2.2)
			local px, py = m * math.tanh(-l.Y * k / m), m * math.tanh(l.X * k / m)
			local at = CF(0, 0, ALONG[1] + self.shift - 0.04)
			W = W * at * A(px, py, 0) * at:Inverse()
		end
	else
		local lie = self.lie
		if t >= T.land and t < T.land + 0.7 then lie = lie * A(0, 0, 0.018 * sin((t - T.land) * 24) * exp(-(t - T.land) * 8)) end -- it rocks once as it finds the burl
		W = hand:ToObjectSpace(lie)
	end
	if held then -- the tip leaves the board last and comes back to it first; it never goes through
		local far = (hand * W) * V3(0, 0, -2.78)
		local d = far - p
		local under = self.tipLow - far.Y
		if under > 0 then
			local flat = V3(d.X, 0, d.Z)
			local fix = CFrame.fromAxisAngle(V3(-d.Z, 0, d.X).Unit, math.atan2(d.Y + under, flat.Magnitude) - math.atan2(d.Y, flat.Magnitude))
			hand = CF(p) * fix * CF(-p) * hand
		end
	end
	local o = { t = t, x = {}, miss = {}, on = {}, pose = {}, roll = if held then roll else 0, W = W }
	for _, a in ACTS do if t >= a[1] then o.act = a[2] end end
	self:fingers(o, keys)
	if keys then return o end
	local wand = hand * W * A(0, 0, o.roll)
	if not held then wand = hand * W end
	-- the arm: the elbow stays near the body and the forearm points from it to the wrist
	local wrist = hand.Position
	local elbow = V3(1.75, -0.75, 3.9) + (wrist - V3(0.2, 0.6, 0.6)) * V3(0.55, 0.4, 0.45)
	local dir = (wrist - elbow).Unit
	local fwd = hand.LookVector
	local ax = fwd:Cross(dir)
	local bend = math.atan2(ax.Magnitude, fwd:Dot(dir))
	local turn = if ax.Magnitude > 1e-5 then CFrame.fromAxisAngle(ax.Unit, bend) else CF()
	local arm = turn * hand.Rotation
	o.bend = bend
	o.pose.Hand = hand.Rotation
	o.pose.Forearm = arm
	local function out(c) return self.view * (CF(c.Position * S) * c.Rotation) end
	o.wrist = self.view * CF(wrist * S)
	o.wand = out(wand)
	o.hand = hand
	local breathe = V3(0.006 * sin(t * 0.9), 0.012 * sin(t * 1.45), 0)
	o.cam = out(CF(V3(C.ex(t), C.ey(t), C.ez(t)) + breathe) * A(0, rad(C.ew(t)), 0) * A(rad(C.ep(t)), 0, 0))
	o.fov = C.fov(t)
	o.candle = out(CF(C.ex(t) - 1.5, 1.5, 2.6)).Position -- the light the viewer stands in: a wand held up is above the lamp's beam
	return o
end

local EVENTS = {
	{ 0.35, "cloth", 0.3, 1.1 }, { T.touch, "touch", 0.35, 1.3 }, { T.lift + 0.05, "lift", 0.4, 1 }, { T.turn + 0.45, "roll", 0.2, 1.2 }, { T.turn + 1.5, "roll", 0.2, 1.05 }, { T.weigh + 0.55, "cloth", 0.2, 0.9 }, { T.weigh + 1.15, "cloth", 0.15, 1 },
	{ T.sight + 1.1, "roll", 0.2, 1.15 }, { T.flick + 0.34, "whoosh", 0.6, 1.2 }, { T.flick + 0.52, "spark", 0.5, 1 }, { T.land, "land", 0.5, 1 }, { T.free + 0.5, "cloth", 0.3, 1 },
}
function H.events(_, t0, t1)
	local r = {}
	for _, e in EVENTS do if e[1] > t0 and e[1] <= t1 then table.insert(r, e) end end
	return r
end
return H
