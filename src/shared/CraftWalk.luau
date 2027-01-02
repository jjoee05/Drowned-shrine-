--!nonstrict
-- A WAND IS MADE, STATION BY STATION: carving, the core, the rune, the first flick, with a walk along the bench between them. A pure function of time, like Shared/WandHandling, whose hand, eye and easing it shares
-- (Jamie, 30 Dec 04:17: "that needs to replicate in quality across all the stages, you need to walk from station to station. Each animation beautiful"). Owner: next chat.
--   local w = Walk.new(origin, rest, S)     origin = marker Origin, rest = marker WandRest, S = attribute Scale, all of world/Workroom
--   local o = w:at(t)      o.cam, o.fov, o.station (0..3, fractional while walking), o.act
--                          o.right, o.left = { wrist = CFrame, pose = Rig.pose } or nil (out of the picture)      o.left is already mirrored: use it on hand_fine_left
--                          o.props = { [name] = { cf = CFrame, scale = Vector3?, show = 0..1? } }     wand, knife, plume, iron, ribbon1..
--                          o.bark, o.pale = first slice still on the wood (1..29); o.paleK = how thick the fresh wood still is; o.oil = 0..1, how far the polish has got; o.rune, o.heat, o.core (0..1), o.flames[1..6]
--   w:events(t0, t1)       { {t, name, volume, pitch, Vector3?}, ... }
--   Walk.LENGTH, Walk.STEP = { carve = {t0, t1}, core = .., bind = .., flick = .. }     where each station's work begins and ends: the game runs time through these as the player works
-- Frame: x right along the bench, y up, z towards the maker, 1 = one wand unit. Nothing is linear; moves overlap, so no hand ever stops between two of them.
local HandPose, Handling = require("./HandPose"), require("./WandHandling")
local V3, CF, A, rad = Vector3.new, CFrame.new, CFrame.Angles, math.rad
local clamp, sin, cos, pi, exp, max, min, floor = math.clamp, math.sin, math.cos, math.pi, math.exp, math.max, math.min, math.floor
local W = {}
W.__index = W
W.WAND = "wand_f_fine"
local Tips = require("./HandGrip").tip
local chan = Handling.chan
local X = { 0, 7.5, 15.4, 23.4 } -- where the stations are (world/Workroom)
W.X = X
local function smooth(u) u = clamp(u, 0, 1) return u * u * u * (u * (6 * u - 15) + 10) end
local function bump(a, b, c, d, t) return smooth((t - a) / max(b - a, 1e-3)) * (1 - smooth((t - c) / max(d - c, 1e-3))) end
local E = { s = smooth, o = function(u) -- a little too far, then right
	if u >= 1 then return 1 elseif u <= 0 then return 0 end
	return smooth(u / 0.62) + (if u > 0.4 then 0.05 * sin((u - 0.4) * 11) * exp(-(u - 0.4) * 5) * smooth((u - 0.4) / 0.25) else 0) * (1 - smooth((u - 0.85) / 0.15))
end, h = function(u) return smooth(clamp(u, 0, 1) ^ 1.35) end, d = function(u) return smooth(1 - (1 - clamp(u, 0, 1)) ^ 1.7) end, c = function(u) -- a cut: takes hold, runs, eases out at the end of the grain
	u = clamp(u, 0, 1) return 1 - max(0, 1 - smooth(u ^ 0.85)) ^ 1.25 end }

-- a frame from where it points (F) and which way is up for it
local function frame(p, F, Y)
	local z = -F.Unit
	local x = Y:Cross(z).Unit
	return CFrame.fromMatrix(p, x, z:Cross(x), z)
end
W.frame = frame
-- one frame blended to another. Two that are turned the same way already have no axis to turn about (that way lies NaN), so only their places are blended
local function blend(a, b, k)
	if k == 0 then return a elseif k == 1 then return b end
	if a.XVector:Dot(b.XVector) + a.YVector:Dot(b.YVector) + a.ZVector:Dot(b.ZVector) > 3 - 1e-6 then return CFrame.new(a.Position:Lerp(b.Position, k)) * b.Rotation end
	return a:Lerp(b, k)
end
-- moves that add up: { start, seconds, CFrame, kind }
local function track(from, moves)
	local rel = {}
	local was = from
	for i, m in moves do rel[i] = { m[3].Position - was.Position, was.Rotation:Inverse() * m[3].Rotation } was = m[3] end
	return function(t)
		local p, r = from.Position, from.Rotation
		for i, m in moves do
			if t <= m[1] then continue end
			local k = E[m[4] or "s"]((t - m[1]) / m[2])
			p += rel[i][1] * k
			r *= blend(CFrame.new(), rel[i][2], k)
		end
		return CF(p) * r
	end
end

-- ───────── how things lie in the hand. The frame of the thing (its long axis = Z) in hand space ─────────
local OPEN = { { -0.12, -0.34, -0.1, 0.05 }, { 0.08, 0.36, 0.42, 0.14 }, { 0.01, 0.42, 0.5, 0.18 }, { -0.06, 0.5, 0.56, 0.22 }, { -0.16, 0.56, 0.56, 0.24 } }
local EASY = { { 0, -0.12, 0.1, 0.12 }, { 0.03, 0.42, 0.55, 0.22 }, { 0, 0.55, 0.66, 0.28 }, { -0.03, 0.66, 0.74, 0.32 }, { -0.08, 0.74, 0.74, 0.34 } }
local function fist(tilt, at) -- across the palm, its -Z end on the thumb's side
	return CF(at or V3(-0.3, 0.03, -0.72)) * A(rad(tilt or 0), 0, 0) * CFrame.fromMatrix(V3(0, 0, 0), V3(-1, 0, 0), V3(0, 0, -1), V3(0, -1, 0))
end
local PAT, PDIR = V3(-0.45, 0.1, -0.87), V3(-0.1, 0.8, -0.59).Unit
local PINCH = CFrame.lookAt(PAT, PAT + PDIR, V3(1, 0, 0)) -- between the finger tips, as WandHandling has it
local FLIP = A(0, pi, 0)
local function rod(r) return HandPose.turned({ { 0.6, r }, { -1.3, r } }) end
local function curl(sk, w, places, like)
	local x, worst = {}, 0
	for i = 1, 5 do
		local q = places[i]
		if q then
			local a, miss, wall = HandPose.solve(i, sk, w, q[1], rad(q[2]), 0)
			x[i] = a
			worst = max(worst, miss, wall)
		else x[i] = like[i] end
	end
	return x, worst
end
function W.grips()
	local g = {}
	local round = { { -0.36, 52 }, { -0.2, -30 }, { -0.03, -30 }, { 0.14, -30 }, { 0.29, -30 } }
	local F1, F2 = fist(14), fist(10)
	g.wand = { w = F1, x = curl(HandPose.turned({ { 0.6, 0.14 }, { -0.5, 0.135 }, { -1.3, 0.1 } }), F1, round, EASY) } -- the stick in the left fist, tip past the thumb
	g.knife = { w = F2, x = curl(rod(0.095), F2, round, EASY) }
	g.iron = { w = F1, x = curl(rod(0.062), F1, round, EASY) }
	local pads = { { -0.02, 152 }, { -0.1, 34 }, { 0.08, 34 }, false, false }
	g.quill = { w = PINCH, x = curl(rod(0.03), PINCH, pads, EASY) }
	g.shaft = { w = PINCH, x = curl(rod(0.062), PINCH, { { -0.05, 152 }, { -0.14, 34 }, { 0.05, 34 }, { 0.2, 30 }, false }, EASY) }
	g.rope = { w = F1, x = curl(rod(0.085), F1, round, EASY) } -- the dragon's string, three cords thick
	g.line = { w = F1, x = curl(rod(0.048), F1, round, EASY) } -- a whisker pulled by its end
	g.open, g.easy = { x = OPEN }, { x = EASY }
	g.press = { x = { { 0.05, 0.1, 0.1, 0.05 }, { 0.02, 0.95, 1.1, 0.5 }, { 0, 1.05, 1.2, 0.55 }, { -0.02, 1.15, 1.25, 0.55 }, { -0.06, 1.2, 1.2, 0.5 } } } -- a loose fist with the thumb out
	return g
end

-- ───────── the clock ─────────
local C0, K0, B0, F0 = 1.6, 20.6, 38.2, 58.2 -- when each station's work begins
W.STEP = { carve = { C0, K0 - 3.2 }, core = { K0, B0 - 3.0 }, bind = { B0, F0 - 3.4 }, flick = { F0, F0 + Handling.LENGTH } }
W.LENGTH = F0 + Handling.LENGTH - 0.4

function W.new(origin, rest, S, name)
	local self = setmetatable({ origin = origin, S = S, rest = rest }, W)
	self.g = W.grips()
	self.hand = Handling.new(name or W.WAND, rest, S)
	local tp = Tips[name or W.WAND]
	self.tip = if tp then V3(tp[1], tp[2], tp[3]) else V3(0, 0, -2.78)
	local o = origin:ToObjectSpace(rest)
	self.lie = CF(o.Position / S) * o.Rotation -- the wand on the last board, in our units
	self:score()
	return self
end

function W:score()
	local g = self.g
	local R, L, P = {}, {}, {}
	-- ── the wand (its own frame: grip at 0, tip along -Z) ──
	local x0, x1, x2 = X[1], X[2], X[3]
	local function aim(p, d, up) return CFrame.lookAt(p, p + d, up or V3(0, 1, 0)) end
	local cut = aim(V3(x0 - 0.42, 0.98, 1.3), V3(0.2, 0.05, -0.98)) -- held out from the body to be cut
	local function roll(cf, a) return cf * A(0, 0, rad(a)) end
	local low = aim(V3(x0 - 1.6, 0.1, 3.0), V3(0.3, 0.3, -0.9))
	local show = aim(V3(x0 - 0.5, 1.2, 1.7), V3(0.72, 0.26, -0.64)) -- turned across to be looked at
	local function carry(x) return aim(V3(x - 0.9, 1.3, 1.15), V3(0.9, 0.24, -0.36)) end -- across and low, the hand in front of its sleeve: pointed away from the eye, the cuff hid the hand and filled the picture
	local function across(x) return aim(V3(x + 0.5, 1.25, 1.25), V3(-0.88, 0.24, -0.4)) end -- to the furnace, and to the last board, it goes the way it will lie there: turned round on arrival, the wrist went further back than a wrist goes
	local stand = CF(x1 - 0.25, 3.04, -0.1) * A(rad(-90), 0, 0) -- tip down in the vice
	local above = CF(x1 - 0.25, 4.35, -0.02) * A(rad(-90), 0, 0) * A(0, rad(6), 0)
	local onrest = CFrame.lookAt(V3(x2 + 0.36, 0.545, 1.0), V3(x2 - 2, 0.5, 1.0))
	local c = C0
	P.wand = track(low, {
		{ 0.5, 1.5, cut, "d" },
		-- between two cuts the wood is turned a quarter in the fingers and settles again
		{ c + 3.0, 0.7, roll(cut * CF(0, 0.03, 0), 84), "s" }, { c + 5.25, 0.7, roll(cut * CF(0.01, 0, 0), 171), "s" }, { c + 7.5, 0.7, roll(cut * CF(0, 0.02, 0), 262), "s" },
		{ c + 9.8, 0.75, roll(cut * CF(0, 0.05, -0.05), 330), "s" },
		{ c + 12.1, 1.1, roll(show, 360), "s" }, { c + 14.2, 0.9, roll(show * CF(0, 0.06, 0), 372), "s" },
		{ K0 - 3.5, 1.3, carry(x0 + 2.0), "s" }, { K0 - 2.5, 1.7, carry(x1 - 0.2), "s" },
		{ K0 - 0.9, 1.3, above, "s" }, { K0 + 0.55, 1.0, stand, "h" },
		-- out of the vice again, and along to the furnace
		{ B0 - 3.55, 0.9, above, "h" }, { B0 - 2.9, 1.4, across(x1 + 2.6), "s" }, { B0 - 2.0, 1.6, across(x2 - 0.2), "s" },
		{ B0 - 0.7, 1.1, onrest * CF(0, 0.5, 0), "s" }, { B0 + 0.35, 0.6, onrest, "h" },
		-- branded; up, and into the bucket nose first... the grip is what is hot, so it goes in by the grip
		{ B0 + 11.4, 0.9, aim(V3(x2 + 0.9, 1.5, 1.2), V3(-0.86, 0.3, -0.4)), "s" }, { B0 + 12.2, 0.9, aim(V3(x2 + 2.2, 1.75, 0.85), V3(-0.5, 0.86, 0.1)), "s" }, { B0 + 13.1, 0.55, aim(V3(x2 + 2.3, 0.72, 0.75), V3(-0.42, 0.9, 0.12)), "h" },
		{ B0 + 14.6, 0.9, aim(V3(x2 + 1.9, 1.9, 1.1), V3(-0.62, 0.62, -0.2)), "s" },
		{ F0 - 3.2, 1.4, across(x2 + 3.2), "s" }, { F0 - 2.2, 1.7, across(X[4] - 0.4), "s" }, { F0 - 1.05, 1.1, self.lie * CF(0, 0.45, 0), "s" }, { F0 - 0.15, 0.6, self.lie, "h" },
	})
	-- ── the left hand: it has the wood nearly all the time ──
	-- in the left hand everything is worked out for a right hand in a mirror: M turns x round
	local function M(cf) local a, b, d, r00, r01, r02, r10, r11, r12, r20, r21, r22 = cf:GetComponents() return CF(-a, b, d, r00, -r01, -r02, -r10, r11, r12, -r20, r21, r22) end
	self.M = M
	-- where the hand sits on the wood: along it, and how it is turned about it. A second grip for when the tip has to point down or away from the thumb
	self.Lw = g.wand.w * CF(0, 0, 0.02):Inverse()
	-- ── the right hand ──
	self.R, self.L, self.P = R, L, P
	self.cut = cut
	-- knife: which way the blade lies when it is on the wood. K = the knife's own frame (blade along +X)
	-- the strokes: { start, seconds, from z, to z } along the wand, blade across it from the right
	self.strokes = { { c + 1.35, 1.65, -0.42, -1.25 }, { c + 3.75, 1.5, -0.42, -1.85 }, { c + 6.0, 1.5, -0.45, -2.45 }, { c + 8.25, 1.55, -0.45, -2.86 }, { c + 10.4, 0.8, -0.5, -2.8, true }, { c + 11.25, 0.85, -0.5, -2.8, true } }
	self.rub = { c + 13.5, 2.2 } -- fingers down the shaft: the polish
	self.K0, self.B0, self.F0, self.C0 = K0, B0, F0, C0
	-- eye
	local function eye(x, y, z, yaw, pitch) return { x, y, z, yaw, pitch } end
	local keys = {
		{ 0, 1, eye(x0 - 2.4, 4.3, 6.3, -24, -20) }, { 0, 2.1, eye(x0 + 0.1, 3.0, 4.05, 1, -33), "s" },
		{ c + 3.2, 5.0, eye(x0 - 0.05, 2.8, 3.55, 3, -34), "s" }, { c + 9.4, 2.4, eye(x0 + 0.35, 2.75, 3.6, 7, -32), "s" }, { c + 11.9, 1.9, eye(x0 + 0.05, 2.6, 4.0, 0, -23), "s" },
		{ K0 - 3.7, 2.2, eye(x0 + 3.4, 4.1, 5.6, -30, -13), "s" }, { K0 - 2.3, 2.6, eye(x1 + 0.2, 4.75, 5.0, 3, -15), "s" },
		{ K0 + 1.3, 1.6, eye(x1 + 0.8, 4.8, 4.9, -8, -27), "s" }, { K0 + 3.2, 1.7, eye(x1 + 0.2, 4.85, 4.9, 4, -9), "s" }, { K0 + 6.0, 3.2, eye(x1 + 0.05, 4.5, 3.9, 4, -13), "s" }, { K0 + 9.6, 1.6, eye(x1 + 0.05, 4.35, 4.7, 3, -13), "s" },
		{ B0 - 3.3, 2.1, eye(x1 + 4.2, 4.1, 5.7, -27, -10), "s" }, { B0 - 2.0, 2.5, eye(x2 + 0.1, 3.2, 4.9, 1, -23), "s" },
		{ B0 + 1.0, 1.8, eye(x2 - 0.25, 2.9, 3.3, -3, -20), "s" }, { B0 + 4.0, 1.5, eye(x2 + 0.25, 2.85, 3.75, 1, -34), "s" }, { B0 + 6.0, 1.6, eye(x2 + 0.35, 2.1, 3.1, 2, -36), "s" }, { B0 + 10.9, 1.6, eye(x2 + 1.1, 3.0, 4.2, -9, -30), "s" }, { B0 + 14.3, 1.3, eye(x2 + 0.9, 3.0, 4.6, -6, -20), "s" },
		{ F0 - 3.2, 2.1, eye(x2 + 4.4, 4.0, 5.6, -26, -11), "s" },
	}
	self.eye = {}
	for i = 1, 5 do
		local m = {}
		for k = 2, #keys do m[k - 1] = { keys[k][1], keys[k][2], keys[k][3][i], keys[k][4] } end
		self.eye[i] = chan(keys[1][3][i], m)
	end
	self.zoom = chan(44, { { 0, 2, 40 }, { c + 3.2, 5, 36 }, { K0 - 3.6, 2, 46 }, { K0 - 2, 2, 40 }, { K0 + 6, 3, 34 }, { B0 - 3.4, 2, 46 }, { B0 - 1.8, 2, 40 }, { B0 + 6, 1.6, 34 }, { B0 + 10.9, 1.6, 40 }, { F0 - 3.2, 1.8, 46 }, { F0 - 1.6, 2, 40 } })
end

-- A hand may sit on a stick at any turn about it. It takes the one where the forearm runs straight back to the elbow: that is what makes a grip look like somebody's own.
-- G = the stick's frame, w = that stick's frame in the hand, elbow = where the elbow is, more = degrees to turn on from there
local function settle(G, w, elbow, more)
	local h = G * w:Inverse()
	local ax = G.LookVector
	local d = elbow - G.Position
	d -= ax * d:Dot(ax)
	local z = h.ZVector
	z -= ax * z:Dot(ax)
	local a = math.atan2(z:Cross(d):Dot(ax), z:Dot(d)) + rad(more or 0)
	return CF(G.Position) * CFrame.fromAxisAngle(ax, a) * CF(-G.Position) * h
end
-- the hand that lays the pad of its thumb at p, pressing along `into`, the thumb pointing along `along`
local function fingerOn(i, x, p, into, along) -- the pad of finger i lies on p and presses towards `into`, the finger itself runs along `along`
	local f = HandPose.fingers[i]
	local _, _, m3 = HandPose.chain(f, x[i])
	local function basis(n, a) a = (a - n * a:Dot(n)).Unit return CFrame.fromMatrix(V3(0, 0, 0), a, n, a:Cross(n)) end
	local have = basis(-m3:VectorToWorldSpace(f.back[3]), m3:VectorToWorldSpace(f.at[4] - f.at[3]))
	local rot = basis(into.Unit, along) * have:Inverse()
	return CF(p - rot * (m3 * f.pad)) * rot
end
local function thumbOn(x, p, into, along) return fingerOn(1, x, p, into, along) end

-- ───────── what each hand does ─────────
local function mix(a, b, k)
	local x = {}
	for i = 1, 5 do x[i] = {} for q = 1, 4 do x[i][q] = a[i][q] + (b[i][q] - a[i][q]) * k end end
	return x
end
local function arm(self, hand, x, eyeAt, side) -- hand = its frame (wrist); the elbow stays by the body and the forearm points from it
	local pose = {}
	for i, f in HandPose.fingers do HandPose.bones(f, x[i], pose) end
	local wrist = hand.Position
	local body = V3(eyeAt.X + side.X, eyeAt.Y + side.Y, eyeAt.Z + side.Z)
	local elbow = body + (wrist - body) * V3(0.42, 0.3, 0.3)
	local dir = (wrist - elbow).Unit
	local fwd = hand.LookVector
	local ax = fwd:Cross(dir)
	local bend = min(math.atan2(ax.Magnitude, fwd:Dot(dir)), rad(74)) -- a wrist goes no further
	local turn = if ax.Magnitude > 1e-5 then CFrame.fromAxisAngle(ax.Unit, bend) else CF()
	pose.Hand = hand.Rotation
	pose.Forearm = turn * hand.Rotation
	return pose, bend
end
local function elbowOf(eyeAt, side, p) local body = V3(eyeAt.X + side.X, eyeAt.Y + side.Y, eyeAt.Z + side.Z) return body + (p - body) * V3(0.42, 0.3, 0.3) end
local RS_, LS_ = V3(2.5, -3.1, 0.3), V3(2.4, -3.1, 0.2)
-- a pinch turns with what it holds: the least turn about p that lays the thing between the finger tips along `dir` (either way round), at most `most` degrees
local function along(hand, p, dir, most, way) -- way: the free length must leave past the finger tips, not through the palm
	if dir.Magnitude < 1e-4 then return hand end
	local ax, d = (hand * PINCH).LookVector, dir.Unit
	if not way and ax:Dot(d) < 0 then d = -d end
	local n = ax:Cross(d)
	if n.Magnitude < 1e-4 then return hand end
	local a = min(math.atan2(n.Magnitude, ax:Dot(d)), rad(most or 70))
	return CF(p) * CFrame.fromAxisAngle(n.Unit, a) * CF(-p) * hand
end
local KF = CFrame.fromMatrix(V3(0, 0, -0.02), V3(0, 0, -1), V3(1, 0, 0), V3(0, -1, 0)) * CF(0.86, 0, 0)
W.util = { fingerOn = fingerOn, along = along, KF = KF, settle = settle, thumbOn = thumbOn, mix = mix, elbowOf = elbowOf, PINCH = PINCH, FLIP = FLIP, OPEN = OPEN, EASY = EASY, blend = blend, smooth = smooth, bump = bump, RS = RS_, LS = LS_ } -- for Shared/CraftPlay, where the player moves the hand
local function off(x, z) return frame(V3(x + 2.5, -0.5, z or 3.4), V3(-0.5, 0.2, -0.85), V3(0, 1, 0)) end

function W:knifeAt(wand, z, lift, tilt) -- the knife's frame with its edge on the wood at z; lift = off the wood
	local wood = if z > -0.62 then 0.135 else 0.115
	local back = wand.LookVector
	-- the blade comes in from the right, across the wood, lying nearly flat and leaning into the cut
	local up = V3(0, 1, 0)
	local right = back:Cross(up).Unit
	up = right:Cross(back).Unit
	local at = wand * V3(0, 0, z) + up * (wood + 0.01 + (lift or 0)) + right * 0.05
	local blade = (-right * 0.93 + back * 0.36 + up * -0.05).Unit -- tip to the left and a little ahead
	local flat = (up * math.cos(rad(tilt or 20)) + back * -math.sin(rad(tilt or 20))).Unit
	local zc = blade:Cross(flat).Unit
	return CFrame.fromMatrix(at, blade, zc:Cross(blade), zc) * CF(-0.22, 0, 0)
end

function W:right(t, wand, o)
	local g, c = self.g, self.C0
	local x0, x1, x2 = X[1], X[2], X[3]
	-- KNIFE -----------------------------------------------------------------------------------------------------
	local KF = CFrame.fromMatrix(V3(0, 0, -0.02), V3(0, 0, -1), V3(1, 0, 0), V3(0, -1, 0)) * CF(0.86, 0, 0)
	local KW = g.knife.w * A(0, 0, rad(85)) * KF -- knife frame in the hand: handle's middle in the fist, blade past the thumb
	local lay = CF(x0 + 1.55, 0.09, 1.35) * A(0, rad(152), 0) * A(rad(90), 0, 0) -- lying on the bench
	local rubAt = self.rub
	-- what waits at the stations ahead: the plume in its tray, the iron in the coals
	local tray = CF(x1 + 2.05, 0.02, 0.35) * A(0, rad(-14), 0)
	local bed = tray * CF(-1.25 + 4.5 * 2.5 / 6, 0.05, -0.95)
	local fire = CF(x2 - 0.15, 1.37, -1.8) * A(0, pi, 0) * A(rad(-118), 0, 0) * A(0, rad(176), 0) * CF(0, 1.62, 0)
	if t < self.K0 + 1 then o.props.plume = { cf = bed } end
	if t < self.B0 then o.props.iron = { cf = fire } end
	if t < rubAt[1] - 0.05 then
		-- where the edge is: on the wood during a stroke, in an easy loop between two
		local moves = {}
		local K = self._knife
		if not K then
			local first = self:knifeAt(self.cut, -0.42, 0.5, 6)
			table.insert(moves, { 0.85, 1.5, first, "d" })
			for i, s in self.strokes do
				local w0, w1 = self.P.wand(s[1]), self.P.wand(s[1] + s[2])
				local fine = s[5]
				table.insert(moves, { s[1] - (if fine then 0.42 else 0.55), if fine then 0.42 else 0.55, self:knifeAt(w0, s[3], 0, if fine then 12 else 24), "h" })
				table.insert(moves, { s[1], s[2], self:knifeAt(w1, s[4], 0.0, if fine then 8 else 13), "c" })
				-- follows through, up and away
				table.insert(moves, { s[1] + s[2] - 0.12, 0.45, self:knifeAt(w1, s[4] - 0.22, 0.34, -14), "d" })
				local nxt = self.strokes[i + 1]
				if nxt then table.insert(moves, { s[1] + s[2] + 0.12, max(0.5, nxt[1] - s[1] - s[2] - 0.45), self:knifeAt(w1, nxt[3] - 0.35, 0.42, 4), "s" }) end
			end
			local e = self.strokes[#self.strokes]
			table.insert(moves, { e[1] + e[2] + 0.06, 0.74, lay, "s" })
			K = track(frame(V3(x0 + 2.4, 0.1, 3.4), V3(-0.5, 0.2, -0.85), V3(0, 1, 0)) * KW, moves)
			self._knife = K
			self.layAt = e[1] + e[2] + 0.78
		end
		local kn = K(t)
		local let = self.layAt
		if t < let then
			o.props.knife = { cf = kn }
			local G = kn * KF:Inverse() -- the handle
			return blend(settle(G, g.knife.w, elbowOf(self._eye, RS_, G.Position), -38), kn * KW:Inverse(), smooth((t - let + 0.7) / 0.5)), g.knife.x
		end
	end
	if t < self.K0 - 1 then
		o.props.knife = { cf = lay }
		-- THE POLISH: the finger tips run down the shaft from the grip to the point, and the wood goes dark and deep behind them
		local a, d = rubAt[1], rubAt[2]
		local from = lay * KW:Inverse()
		local function on(tt)
			local w = self.P.wand(tt)
			local k = smooth((tt - a - 0.15) / (d - 0.35))
			local z = -0.5 - 2.35 * k
			local G = CFrame.lookAt(w * V3(0, 0, z), w * V3(0, 0, z - 1))
			return settle(G, PINCH, elbowOf(self._eye, RS_, G.Position), -14 + 10 * k), z
		end
		local k1, k2 = smooth((t - self.layAt) / max(a + 0.12 - self.layAt, 0.1)), smooth((t - a - d + 0.1) / 0.9)
		local h = on(clamp(t, a, a + d))
		local hand = blend(from, h, k1)
		hand = CF(hand.Position + V3(0, 0.32 * sin(k1 * pi), 0)) * hand.Rotation
		hand = blend(hand, off(x0 + 0.4), k2)
		local x = mix(mix(g.knife.x, OPEN, smooth((t - self.layAt) / 0.3)), g.shaft.x, smooth((t - a + 0.35) / 0.45))
		return hand, mix(x, OPEN, smooth((t - a - d) / 0.35))
	end
	o.props.knife = { cf = lay }
	-- THE PLUME -------------------------------------------------------------------------------------------------
	local k = self.K0
	-- in the hand: held near the end of the quill (z 1.45), head hanging down
	local QW = PINCH * FLIP * CF(-0.08, -0.08, -1.42)
	local top = CF(x1 - 0.25, 3.04 + 0.42, -0.1) -- the end of the wand
	local down = top * A(rad(-90), 0, 0) -- -Z down: the plume's head goes first
	local tail = track(off(x1 + 0.8) * QW, {
		{ k + 0.9, 1.15, bed * CF(0, 0.45, 0), "d" }, { k + 1.75, 0.45, bed, "s" },
		{ k + 2.45, 1.2, CF(x1 + 0.9, 3.4, 0.7) * A(rad(-62), 0, 0) * A(0, rad(24), 0), "h" }, { k + 3.3, 1.25, down * CF(-0.05, -0.05, 0.16), "s" },
	})
	if t < k + 11.6 then
		if t < k + 0.9 then
			o.props.plume = { cf = bed }
			return nil
		end
		local depth = self:depth(t)
		local cf = tail(t)
		if t > k + 4.55 then -- it is alive: it leans away from the hole, shivers, and is coaxed in
			local live = (1 - depth) * bump(k + 4.4, k + 5.0, k + 9.4, k + 9.9, t)
			local sway = A(0.10 * live * sin(t * 2.3), 0.13 * live * sin(t * 1.7 + 1), 0.4 * sin(t * 0.9) * live)
			cf = down * CF(-0.05, -0.05, 0.16 - 0.16 * smooth((t - k - 4.5) / 0.4)) * sway
		end
		local len = 1.55
		local held = cf * CF(0, 0, -len * depth) -- the fingers go down with it
		local got = t > k + 2.3
		o.props.plume = if got then { cf = cf, scale = V3(1 - 0.35 * smooth(depth * 3), 1 - 0.35 * smooth(depth * 3), max(1 - depth * 1.02, 0.001)), show = if depth > 0.985 then 0 else 1 } else { cf = bed }
		local hand = (if got then held else tail(t)) * QW:Inverse()
		local x = mix(OPEN, g.quill.x, smooth((t - k - 1.85) / 0.45))
		local seal = smooth((t - k - 10.05) / 0.4)
		if seal > 0 then -- and the thumb goes over the hole before it can think better of it
			local th = thumbOn(g.press.x, top.Position + V3(0.02, 0.02, 0.02), V3(0.05, -1, -0.12), V3(-0.72, -0.1, -0.68))
			local push = 0.05 * bump(k + 10.45, k + 10.6, k + 11.0, k + 11.3, t)
			hand = blend(hand, CF(0, -push, 0) * th, seal)
			x = mix(x, g.press.x, seal)
			hand = blend(hand, off(x1 + 1), smooth((t - k - 11.0) / 0.6) * 0.35)
		end
		return hand, x
	end
	if t < self.B0 - 1 then
		local u = smooth((t - k - 11.0) / 1.1)
		local th = thumbOn(g.press.x, top.Position + V3(0.02, 0.02, 0.02), V3(0.05, -1, -0.12), V3(-0.72, -0.1, -0.68))
		if u >= 1 then return nil end
		return blend(th, off(x1 + 1), max(u, smooth((t - k - 11.0) / 0.6) * 0.35)), mix(g.press.x, EASY, u)
	end
	-- THE IRON --------------------------------------------------------------------------------------------------
	local b = self.B0
	-- the iron's frame: ring at 0, head down -Y, face looks along -Z. In the fist by its wooden handle, head past the thumb
	local IF = CFrame.fromMatrix(V3(0, 0, 0), V3(1, 0, 0), V3(0, 0, 1), V3(0, -1, 0)) * A(0, rad(180), 0) * CF(0, 0.4, 0)
	local function ironHand(cf, more) local G = cf * IF:Inverse() return settle(G, g.iron.w, elbowOf(self._eye, RS_, G.Position), more) end
	local mark = self.P.wand(b + 6) * CF(0, 0.118, -0.2)
	-- face down on the mark: head from the right and near, the handle toward the maker
	local headDir = V3(-0.42, 0, -0.9).Unit
	local function onMark(h, tip)
		local y = -headDir
		local z = V3(0, 1, 0) -- the face looks along -Z, so -Z is down
		local cf = CFrame.fromMatrix(V3(0, 0, 0), y:Cross(z), y, z)
		return CF(mark.Position + V3(0, h, 0)) * A(rad(tip or 0), 0, 0) * cf * CF(0, 1.62, 0.235)
	end
	local I = self._iron
	if not I then
		local out = onMark(1.15, 14)
		I = track(fire, {
			{ b + 2.25, 0.5, fire * CF(0, 0.1, 0.02), "s" }, { b + 2.65, 1.3, CF(0.35, 0.62, 1.3) * fire, "h" }, { b + 3.6, 1.35, onMark(0.75, 12), "s" }, { b + 4.75, 0.6, onMark(0.16, 3), "s" }, { b + 5.3, 0.32, onMark(-0.008, 0), "h" },
			{ b + 5.75, 0.5, onMark(-0.012, 0.8), "s" }, { b + 6.35, 0.45, onMark(-0.01, -0.6), "s" }, -- leans on it, one way and the other
			{ b + 7.0, 0.7, onMark(0.55, 12), "o" }, { b + 7.7, 1.5, CF(x2 + 2.7, 0.42, 2.9) * A(0, rad(20), 0) * A(rad(80), 0, 0), "s" },
		})
		self._iron = I
	end
	local iron = I(t)
	if t < b + 9.6 then
		o.props.iron = { cf = iron }
		local reach = smooth((t - b - 0.9) / 1.15)
		if t < b + 0.8 then return nil end
		local hand = ironHand(iron, 0)
		local free = off(x2 + 0.6)
		return blend(free, hand, reach), mix(OPEN, g.iron.x, smooth((t - b - 1.8) / 0.4))
	end
	o.props.iron = { cf = iron, show = 0 }
	return nil
end
function W:depth(t) -- how far the core has gone in, 0..1: in three goes, the second one slips back
	local k = self.K0
	return clamp(chan(0, { { k + 4.75, 1.3, 0.3, "s" }, { k + 6.15, 0.5, 0.24, "s" }, { k + 6.75, 1.5, 0.68, "s" }, { k + 8.35, 1.35, 1, "h" } })(t), 0, 1)
end

function W:leftAt(t, wand)
	-- the left hand holds the wood; while the wood is in the vice, on the rest or on the board it is away
	local k, b, f = self.K0, self.B0, self.F0
	local g, M = self.g, self.M
	local away = nil
	local gone = { { k + 1.55, 1.2, b - 4.5, 0.95, X[2] }, { b + 0.95, 1.0, b + 10.55, 0.85, X[3] }, { f + 0.5, 1.0, 1e9, 1, X[4] } }
	-- the hand turns about the wood as the wood is rolled, only so far: the fingers walk
	local h
	local down = max(bump(k - 1.7, k - 0.3, b - 3.3, b - 1.9, t), 0) -- how much the tip hangs down: then the fist is upright round it
	local t0 = self.C0
	local w = wand
	if t < k - 3.4 then -- cutting: a steady fist, the stick turns in it
		local s = self:unrolled(t)
		w = s
	end
	-- A: tip beyond the thumb, palm up under the wood. B: tip beyond the little finger
	local ax = w.LookVector
	local function hold(cf, spin, flip)
		-- the mirrored world: the hand is a right one there
		local m = M(cf)
		if flip then m = m * FLIP end
		local e = self._eye
		return settle(m, g.wand.w, elbowOf(V3(-e.X, e.Y, e.Z), LS_, m.Position), spin)
	end
	local straight = CFrame.lookAt(w.Position, w.Position + ax, if math.abs(ax.Y) > 0.8 then V3(0, 0, -1) else V3(0, 1, 0))
	h = hold(straight * CF(0, 0, 0.05), 0, false)
	if down > 0 then h = blend(h, hold(CFrame.lookAt(w.Position, w.Position + ax, V3(0, 0, -1)) * CF(0, 0, 0.06), 0, true), smooth(down)) end
	local x = g.wand.x
	for _, q in gone do
		if t > q[1] and t < q[3] + q[4] then
			local u = smooth((t - q[1] - 0.25) / q[2]) * (1 - smooth((t - q[3]) / q[4]))
			local open = smooth((t - q[1]) / 0.4) * (1 - smooth((t - q[3] - q[4] + 0.35) / 0.35))
			if u >= 0.999 then return nil end
			local side = frame(V3(-(q[5] - 2.6), 0.1, 3.5), V3(-0.4, 0.2, -0.9), V3(0, 1, 0))
			h = blend(h, side, u)
			x = mix(x, OPEN, open)
		end
	end
	return h, x
end
-- the same hand without its hurry: how it sits ON THE WOOD is averaged over a third of a second each way, so it still grips while it turns round the stick
local SOFT = { { 0.36, 0.35 }, { 0.3, 0.55 }, { 0.24, 0.7 }, { 0.18, 0.85 }, { 0.12, 0.95 }, { 0.06, 1 } }
function W:left(t, wand)
	local h, x = self:leftAt(t, wand)
	if not h then return nil end
	local mirror = self.M
	local base = mirror(wand):Inverse() * h
	local r, n = base, 1.1
	for _, q in SOFT do
		for side = -1, 1, 2 do
			local tt = t + side * q[1]
			local w = self.P.wand(tt)
			local o = self:leftAt(tt, w)
			if o then
				n += q[2]
				r = blend(r, mirror(w):Inverse() * o, q[2] / n)
			end
		end
	end
	return mirror(wand) * r, x
end
-- a hand put somewhere by the player (Shared/CraftPlay). hand = its frame in our units (the left one in the mirror), x = finger angles, or a finished finger pose; eyeAt = where the eye is
function W:held(side, hand, x, eyeAt, pose0)
	local left = side == "left"
	local pose = arm(self, hand, x or EASY, if left then V3(-eyeAt.X, eyeAt.Y, eyeAt.Z) else eyeAt, if left then LS_ else RS_)
	if pose0 then for n, c in pose0 do if n ~= "Hand" and n ~= "Forearm" then pose[n] = c end end end
	if not left then return { wrist = self.origin * CF(hand.Position * self.S), pose = pose } end
	local mir = {}
	for n, c in pose do mir[n] = self.M(c) end
	return { wrist = self.origin * CF(self.M(CF(hand.Position)).Position * self.S), pose = mir }
end
-- how the finished wand lies in the right hand, as WandHandling has it when it is flicked: w = the wand's frame in the hand, pose = the fingers
function W:wandHand()
	if not self._wh then
		local h = self.hand
		local q = h:at(Handling.T.flick)
		local pose = table.clone(q.pose)
		local hand = CF(q.wrist.Position) * pose.Hand.Rotation
		local w = hand:Inverse() * q.wand
		pose.Hand, pose.Forearm = nil, nil
		self._wh = { w = CF(w.Position / self.S) * w.Rotation, pose = pose }
	end
	return self._wh
end
function W:unrolled(t) -- the wood without its own rolling
	local w = self.P.wand(t)
	return CFrame.lookAt(w.Position, w.Position + w.LookVector)
end

-- ───────── all of it at one moment ─────────
local STEPS = { { "carve", C0 }, { "core", K0 }, { "bind", B0 }, { "flick", F0 } }
-- how much there is to see between two pictures: the eye, the hands and what they hold, in units for each second of the choreography. client/CraftStage hurries where it is nearly nothing
function W.stir(self, a, b, dt)
	if dt <= 1e-5 then return 9 end
	local m = (a.cam.Position - b.cam.Position).Magnitude / self.S + 2 * (a.cam.LookVector - b.cam.LookVector).Magnitude
	for _, side in { "right", "left" } do
		local x, y = a[side], b[side]
		if x and y then m = max(m, (x.wrist.Position - y.wrist.Position).Magnitude / self.S, 1.5 * (x.pose.Hand.LookVector - y.pose.Hand.LookVector).Magnitude, 0.8 * (x.pose.Index2.LookVector - y.pose.Index2.LookVector).Magnitude) elseif x or y then m = max(m, 1) end
	end
	for n, p in b.props do
		local q = a.props[n]
		if q and p.cf and q.cf then m = max(m, (p.cf.Position - q.cf.Position).Magnitude / self.S, 1.2 * (p.cf.LookVector - q.cf.LookVector).Magnitude) end
	end
	return m / dt
end
W.HURRY = 2.6
function W.haste(stir) local k = clamp((stir - 0.12) / 0.5, 0, 1) return W.HURRY + (1 - W.HURRY) * k * k * (3 - 2 * k) end
function W:at(t)
	t = clamp(t, 0, W.LENGTH)
	local S = self.S
	local o = { t = t, props = {}, flames = {} }
	for _, s in STEPS do if t >= s[2] - 1.5 then o.act = s[1] end end
	local function out(cf) return self.origin * (CF(cf.Position * S) * cf.Rotation) end
	local h = self.hand
	-- the eye. Footsteps: two and a half between stations, a dip on each, a lean over the foot that carries
	local e = self.eye
	local function walk(tt) return max(bump(K0 - 3.6, K0 - 3.0, K0 - 1.0, K0 - 0.3, tt), bump(B0 - 3.2, B0 - 2.6, B0 - 0.9, B0 - 0.2, tt), bump(F0 - 3.2, F0 - 2.6, F0 - 0.9, F0 - 0.3, tt), 0.7 * bump(-1, 0, 1.0, 1.7, tt)) end
	local w = walk(t)
	local st = t * 2 * pi / 0.62
	local bob = V3(0.035 * w * sin(st / 2), -0.06 * w * (0.5 - 0.5 * cos(st)) + 0.012 * sin(t * 1.45), 0.006 * sin(t * 0.9))
	local eyeAt = V3(e[1](t), e[2](t), e[3](t)) + bob
	local cam = CF(eyeAt) * A(0, rad(e[4](t + 0.3)), 0) * A(rad(e[5](t + 0.2)), 0, 0) * A(0, 0, rad(0.45 * w * sin(st / 2)))
	local fov = self.zoom(t)
	-- the last station is WandHandling's own: slide into its eye
	local j = smooth((t - F0 + 2.3) / 2.6)
	self._eye = eyeAt
	local wand = self.P.wand(t)
	local flick = nil
	if h and t > F0 - 2.3 then
		flick = h:at(max(0, t - F0 - 0.45))
		cam = blend(out(cam), flick.cam, j)
		fov += (flick.fov - fov) * j
	else cam = out(cam) end
	o.cam, o.fov = cam, fov
	o.station = 0
	for i = 2, 4 do o.station += smooth((eyeAt.X - X[i - 1] - 1) / (X[i] - X[i - 1] - 2)) end
	if flick then o.station = 2 + max(o.station - 2, j) end
	-- what happens to the wood
	local bark, pale, thick = 1, 1, 1
	local function slice(z) return clamp((0.46 - z) / 3.32 * 28 + 1, 1, 29) end
	for _, s in self.strokes do
		local u = E.c((t - s[1]) / s[2])
		if t > s[1] then
			local z = s[3] + (s[4] - s[3]) * u
			if s[5] then thick -= 0.13 * u else bark = max(bark, slice(z)) end
		end
	end
	o.bark, o.paleK = if t < self.strokes[1][1] then 11 else max(11, bark), thick -- the grip was barked before we came
	if o.bark < 11 then o.bark = 11 end
	local a, d = self.rub[1], self.rub[2]
	local k = smooth((t - a - 0.15) / (d - 0.35))
	o.pale = if t < a then 1 else slice(-0.5 - 2.35 * k) + 0.5
	if t > a + d then o.pale = 29 end
	o.oil = k
	-- shavings: one curls up off the blade in every stroke, and falls
	for i, s in self.strokes do
		local u = (t - s[1]) / s[2]
		if u > 0.04 and t < s[1] + s[2] + 14 then
			local grow = E.c(min(u, 1))
			local z = s[3] + (s[4] - s[3]) * grow
			local w0 = self.P.wand(min(t, s[1] + s[2]))
			local flat = CFrame.lookAt(w0.Position, w0.Position + w0.LookVector)
			local at = CF((flat * CF(0, 0.15, z + 0.02)).Position) * CFrame.lookAt(V3(0, 0, 0), flat.LookVector) * A(0, rad(90), 0)
			local fine = s[5]
			local size = (if fine then 0.55 else 0.6 + 0.12 * i)
			local cf = at * A(0, 0, rad(18 + 24 * grow)) * A(rad(20 * sin(t * 9 + i)), 0, 0)
			local fall = t - s[1] - s[2] * 0.97
			if fall > 0 then
				local drop = min(3.2 * fall * fall, 1)
				local land = V3(0.45 + 0.35 * sin(i * 2.1), 0.05, -0.2 + 0.5 * cos(i * 1.7) - 0.4)
				local p = cf.Position + V3(0.5 * fall, 0.5 * fall - 3.4 * fall * fall, -0.35 * fall)
				local floorY = 0.06
				if p.Y < floorY then
					local tf = (0.5 + math.sqrt(0.25 + 4 * 3.4 * max(cf.Position.Y - floorY, 0))) / 6.8
					p = V3(cf.Position.X + 0.5 * tf, floorY, cf.Position.Z - 0.35 * tf)
					cf = CF(p) * A(rad(20 * i), rad(70 * i), 0)
				else cf = CF(p) * cf.Rotation * A(fall * 5, fall * 3, fall * 2) end
				local _ = drop + land.X
			end
			o.props["ribbon" .. i] = { cf = cf, scale = V3(1, 1, 1) * size * (0.25 + 0.75 * grow), model = if fine then 1 elseif i < 3 then 2 else 3 }
		end
	end
	-- the core, the rune, the fire
	o.core = if t < K0 + 4.7 then 0 else self:depth(t)
	o.sealed = smooth((t - K0 - 10.5) / 0.5)
	-- IT TAKES: once the thumb has been over the hole the core does not just lie there, it goes down through the wood. A light under the skin of it, slow past the rings, quick along the shaft, out at the tip
	local sink = (t - K0 - 11.3) / 1.9
	if sink > 0 and sink < 1 then
		local u = sink < 0.35 and 0.45 * smooth(sink / 0.35) or 0.45 * 1 + 0.55 * ((sink - 0.35) / 0.65) ^ 1.7
		o.sink = { z = 0.30 - 3.15 * u, b = smooth(sink / 0.12) * (1 - smooth((sink - 0.9) / 0.1)), r = 0.098 - 0.052 * u, long = 0.34 + 0.5 * u }
	end
	o.heat = 1 - 0.75 * smooth((t - B0 - 6.6) / 2.6)
	o.rune = smooth((t - B0 - 5.6) / 0.5)
	o.runeHot = o.rune * (1 - smooth((t - B0 - 13.35) / 1.0))
	o.atFire = smooth((t - B0 - 0.8) / 0.9) * (1 - smooth((t - B0 - 2.7) / 0.9)) -- the hand is in front of the coals: the lamps there ease off, or the skin burns out to white
	o.blow = bump(B0 + 1.2, B0 + 1.6, B0 + 2.0, B0 + 3.2, t)
	for i = 1, 6 do o.flames[i] = smooth((t - F0 - 0.45 - Handling.T.flick - 0.5 - i * 0.13) / 0.35) end
	-- the hands
	local right, rx, left, lx
	if t > F0 + 0.4 and flick then
		o.props.wand = { cf = flick.wand, world = true }
		right = { wrist = flick.wrist, pose = flick.pose }
		o.right = right
		o.candle = flick.candle
		o.wandHeld = true
	else
		o.props.wand = { cf = wand }
		right, rx = self:right(t, wand, o)
		if right then
			local pose, bend = arm(self, right, rx, eyeAt, V3(2.5, -3.1, 0.3))
			o.right = { wrist = out(CF(right.Position)), pose = pose }
			o.bendR = bend
			-- WandHandling gives wrist + pose the same way: the root is not turned, the Hand and Forearm bones are
			o.right.wrist = self.origin * CF(right.Position * S)
		end
	end
	if t < F0 + 1.9 then
		left, lx = self:left(t, wand)
		if left then
			local m = V3(-eyeAt.X, eyeAt.Y, eyeAt.Z)
			local pose, bend = arm(self, left, lx, m, V3(2.4, -3.1, 0.2))
			o.bendL = bend
			local mir = {}
			for n, c in pose do mir[n] = self.M(c) end
			local at = self.M(CF(left.Position))
			o.left = { wrist = self.origin * CF(at.Position * S), pose = mir }
		end
	end
	for _, p in o.props do if not p.world then p.cf = out(p.cf) end end
	return o
end

-- sounds and sparks. names: the game's own (gen/Sounds) and what the films know
function W:events(t0, t1)
	if not self._ev then
		local ev = {}
		local function add(t, n, v, p) table.insert(ev, { t, n, v or 0.6, p or 1 }) end
		for _, s in self.strokes do add(s[1], "carve", if s[5] then 0.45 else 0.8, if s[5] then 1.25 else 1) end
		for i = 1, 4 do add(C0 + 0.75 + i * 2.25, "roll", 0.2, 1.1) end
		add(self.strokes[6][1] + 1.7, "land", 0.4, 1.3) add(self.rub[1] + 0.1, "cloth", 0.4, 0.8)
		for _, b in { 0, K0 - 3.0, B0 - 2.7, F0 - 2.7 } do for i = 0, 3 do add(b + 0.15 + i * 0.62, "step", 0.5, 1 + 0.06 * (i % 2)) end end
		add(K0 + 1.45, "land", 0.6, 1.1) add(K0 + 2.3, "ember", 0.5, 1) add(K0 + 4.7, "hum", 0.6, 1) add(K0 + 6.15, "ember", 0.6, 1.3) add(K0 + 9.7, "bloom", 0.8, 1) add(K0 + 10.55, "seal", 0.8, 1) add(K0 + 11.35, "hum", 0.35, 1.25)
		add(B0 + 0.9, "land", 0.6, 0.9) add(B0 + 1.2, "bellows", 0.7, 1) add(B0 + 2.7, "iron", 0.7, 1) add(B0 + 5.58, "brand", 1, 1) add(B0 + 7.0, "hiss", 0.5, 1) add(B0 + 13.5, "quench", 1, 1) add(F0 + 0.4, "land", 0.5, 1)
		for _, e in Handling:events(-1, 99) do add(e[1] + F0 + 0.45, e[2], e[3], e[4]) end
		for i = 1, 6 do add(F0 + 0.45 + Handling.T.flick + 0.55 + i * 0.13, "light", 0.5, 0.9 + i * 0.05) end
		table.sort(ev, function(a, b) return a[1] < b[1] end)
		self._ev = ev
	end
	local r = {}
	for _, e in self._ev do if e[1] > t0 and e[1] <= t1 then table.insert(r, e) end end
	return r
end
return W
