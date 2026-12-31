--!nonstrict
-- WEIGHT FOR A HAND. The games and films of the bench say where a hand is; this makes it a hand on an arm. Jamie, 30 Dec, on version 36: "The animations look terrible". Owner: hands. Pure: no Roblox services.
--   local life = HandLife.new(S)          S = studs to one unit of the choreography (4)
--   life:step(dt, o)                      o = what CraftWalk:at or CraftPlay.show gives: right / left = { wrist, pose }, props[name] = { cf }, cam. Writes new right / left / props / cam into o; the tables it was given are not touched
-- What it does, in this order:
--   1 nothing starts or stops at once: a jump or a sudden stop is taken up as an offset that dies away (what the big games call inertialisation)
--   2 the wrist trails: it turns about the place where the fingers hold, away from the way it goes, on a spring that swings a little too far and settles
--   3 it is never still: breath and a slow drift, always about the place that is held, so the finger tips stay where they are
--   4 a tool that moves with the hand is found out by itself (it keeps its place in the hand while the hand moves) and swings with it
--   5 the last fingers arrive late
local HandPose = require("./HandPose")
local Bones = require("./HandBones")
local V3, CF = Vector3.new, CFrame.new
local clamp, min, max, sin = math.clamp, math.min, math.max, math.sin
local L = {}
L.__index = L
local PINCH, FIST = V3(-0.45, 0.1, -0.87), V3(-0.3, -0.06, -0.66) -- where a pinch and where a fist holds, from the wrist
local ZERO = Vector3.zero
local TOOL = { hammer = true, iron = true, gouge = true, knife = true, pot = true } -- in the hand from the first moment
local TRAIL, REACH = 0.05, 0.3 -- seconds the wrist is behind; how far (units) it may be left behind
local W, Z = 13, 0.5 -- the spring of the wrist: how quick, how much it swings over
local SOFT = 17 -- how fast a jump dies away
local MOST = math.rad(15)
L.TUNE = { trail = 1, idle = 1, soft = 1, late = 1 }

local function rot(v) local a = v.Magnitude return if a < 1e-6 then CF() else CFrame.fromAxisAngle(v / a, a) end
local function vec(c) local ax, a = c:ToAxisAngle() if a > math.pi then a -= 2 * math.pi end return if a ~= a or math.abs(a) < 1e-6 then ZERO else ax * a end
local function cap(v, m) local l = v.Magnitude return if l > m then v * (m / l) else v end
local function angle(c) local _, a = c:ToAxisAngle() return math.abs(a) end
local function drift(t, a, b, c) return V3(sin(t * 0.71 + a) + 0.5 * sin(t * 1.63 + b), sin(t * 0.53 + b) + 0.5 * sin(t * 1.31 + c), sin(t * 0.61 + c) + 0.5 * sin(t * 1.87 + a)) / 1.5 end

function L.new(S) return setmetatable({ S = S or 4, t = 0, right = {}, left = {}, held = {} }, L) end
function L:reset() self.right, self.left, self.held = {}, {}, {} end

function L:_side(dt, side, h, flow)
	local S, q = self.S, self[side]
	local hand = CF(h.wrist.Position) * h.wrist.Rotation * h.pose.Hand.Rotation
	local p = h.wrist.Position / S
	local m = if side == "left" then -1 else 1
	if not q.p then -- it has just come into the picture
		q.p, q.v, q.r = p, ZERO, hand.Rotation
		q.off, q.ov, q.rv, q.a, q.av, q.calm, q.late = ZERO, ZERO, ZERO, ZERO, ZERO, 0, 0
	end
	-- 1
	local step = p - q.p
	local v = step / dt
	local spin = hand.Rotation * q.r:Inverse()
	local far = step.Magnitude
	if flow then -- Shared/CraftFlow is taking it somewhere, and does that well: nothing to catch
		q.v = v
	elseif far > 0.16 * max(1, dt * 60) and (v - q.v).Magnitude > 6 then -- it is somewhere else: go there, do not be there
		q.off += q.p + q.v * dt - p
		q.ov += q.v
		q.d0 = if q.away then max(q.d0, q.off.Magnitude) else max(q.off.Magnitude, 0.05)
		if not q.away then q.arc = 0 end -- pushed on while it is under way: the bow it is in goes on
		q.away = true
		q.soft = SOFT / (1 + 0.28 * max(0, q.d0 - 0.6)) -- a long way takes longer than a short one
		v = ZERO
	elseif (v - q.v).Magnitude > 0.9 then q.ov += cap(q.v - v, 5) * (if v.Magnitude < 0.35 * q.v.Magnitude then 0.12 else 1) end -- what hits something stops there: the wrist gives, the finger tips do not go through
	if not flow and angle(spin) > math.rad(7) * max(1, dt * 60) then q.rv = vec(rot(q.rv) * spin:Inverse()) end
	q.p, q.v, q.r = p, v, hand.Rotation
	if L.TUNE.soft == 0 then q.off, q.ov, q.rv = ZERO, ZERO, ZERO end
	-- a critically damped return, exact for any length of frame
	local soft = if q.away then q.soft or SOFT else SOFT
	local e = math.exp(-soft * dt)
	local j = q.ov + q.off * soft
	q.off, q.ov = (q.off + j * dt) * e, (q.ov - j * soft * dt) * e
	q.rv *= math.exp(-soft * 0.8 * dt)
	if q.away then q.away = q.off.Magnitude > 0.03 else
		local o = cap(q.off, 0.028) -- it holds something: a few millimetres of give, no more
		if o ~= q.off then q.off, q.ov = o, q.ov * 0.5 end
	end
	-- on its way to another place it goes over what lies between, in a bow, towards the eye
	local bow = ZERO
	if q.away then
		local s = clamp(q.off.Magnitude / q.d0, 0, 1)
		q.arc = min(q.arc + dt * 12, 1)
		bow = (self.up * 0.75 + self.back * 0.65) * min(0.55, 0.42 * q.d0) * 4 * s * (1 - s) * q.arc
	end
	q.bow = (q.bow or ZERO):Lerp(bow, 1 - math.exp(-26 * dt))
	bow = q.bow
	q.travel = q.away or q.rv.Magnitude > 0.06
	-- 2
	local curl = angle(h.pose.Middle1 * h.pose.Middle2)
	local fist = clamp((curl - 1.75) / 0.5, 0, 1)
	local hold = PINCH:Lerp(FIST, fist)
	hold = V3(hold.X * m, hold.Y, hold.Z)
	local point = clamp((curl - angle(h.pose.Index1 * h.pose.Index2) - 0.7) / 0.35, 0, 1) -- one finger pointing or pressing: everything turns about its tip
	if point > 0 then
		local f = Bones[2]
		local c = CF()
		for b = 1, 3 do
			local d = if b == 1 then f.at[1] else f.at[b] - f.at[b - 1]
			c = c * CF(d.X * m, d.Y, d.Z) * h.pose["Index" .. b]
		end
		hold = hold:Lerp(c * V3(f.pad.X * m, f.pad.Y, f.pad.Z), point)
		if not q.away then q.off *= 1 - 0.8 * point end
	end
	local moving = v + q.ov
	local arm = hand:VectorToWorldSpace(-hold) -- from what is held back to the wrist
	local behind = cap(-moving * TRAIL * L.TUNE.trail, REACH)
	local along = moving:Dot(arm.Unit) -- straight along the arm nothing can trail: there the wrist gives, up and down
	local want = cap(arm:Cross(behind) / max(0.2, arm:Dot(arm)) + self.side * along * 0.075 * L.TUNE.trail, MOST * (1 - 0.8 * fist))
	local n = math.ceil(dt * 120)
	for _ = 1, n do
		local d = dt / n
		q.av += ((want - q.a) * W * W - q.av * 2 * Z * W) * d
		q.a += q.av * d
	end
	q.a = cap(q.a, MOST * 1.3 * (1 - 0.75 * fist))
	-- 3
	local quiet = 1 - clamp(moving.Magnitude / 1.2, 0, 1)
	q.calm += (quiet - q.calm) * min(1, dt * 3)
	local t, k = self.t, if side == "left" then 7.3 else 0
	local idle = drift(t + k, 0.4, 2.1, 4) * math.rad(1.1 + 1.5 * q.calm) * (1 - 0.55 * fist) * L.TUNE.idle
	idle += V3(math.rad(0.9), 0, 0) * sin(t * 1.55 + k) * q.calm -- breath
	q.amp = clamp((q.amp or 1) + (if flow then -7 else 4) * dt, 0, 1) -- while it is being taken somewhere it adds nothing of its own: what it carries must not slip
	local R = rot(q.a * q.amp) * rot(idle * q.amp)
	local from = CF((p + q.off + bow) * S) * rot(q.rv) * hand.Rotation -- where it still was, about its own wrist; the rest about what it holds
	local at = from * (hold * S)
	local out = CF(at) * R * CF(-at) * from
	-- 5
	local pose = table.clone(h.pose)
	-- fingers have weight too: a new grip is taken finger by finger, the first one first, never from one frame to the next
	local mem = q.fing
	if not mem then
		mem = {}
		q.fing = mem
	end
	for i, f in Bones do
		local fade = math.exp(-(17 - i * 1.3) * dt)
		for b = 1, 3 do
			local name = f.name .. b
			local now = h.pose[name]
			local x = mem[name]
			if not x then
				mem[name] = { was = now, off = CF() }
			else
				local d = x.was:Inverse() * now
				if not flow and angle(d) > math.rad(6) * max(1, dt * 60) then
					x.off = d:Inverse() * x.off
					x.on = true
				end
				x.was = now
				if x.on then
					x.off = CF():Lerp(x.off, fade)
					if angle(x.off) < 0.01 then x.on = false x.off = CF() end
					pose[name] = now * x.off
				end
			end
		end
	end
	pose.Hand = h.wrist.Rotation:Inverse() * out.Rotation
	-- the arm behind it is heavier still: when the shoulder is said to be somewhere else, or the elbow turns over, it comes round, it is not suddenly there
	local arm_ = h.wrist.Rotation * h.pose.Forearm.Rotation
	if q.fr and not flow then
		local d = arm_ * q.fr:Inverse()
		if angle(d) > math.rad(3.5) * max(1, dt * 60) then q.fv = vec(rot(q.fv or ZERO) * d:Inverse()) end
	end
	q.fr = arm_
	q.fv = (q.fv or ZERO) * math.exp(-9 * dt)
	pose.Forearm = h.wrist.Rotation:Inverse() * rot(q.a * 0.22 + idle * 0.4) * rot(q.fv) * h.wrist.Rotation * h.pose.Forearm.Rotation -- the forearm goes along, but less: the bend is in the wrist
	q.late += (clamp(q.av.Magnitude * 0.05 + moving.Magnitude * 0.02, 0, 0.16) * L.TUNE.late - q.late) * min(1, dt * 7)
	if q.late > 0.003 then
		for i = 4, 5 do
			local f = Bones[i]
			for b = 1, 2 do
				local ax = f.axis[b]
				if m < 0 then ax = V3(ax.X, -ax.Y, -ax.Z) end
				pose[f.name .. b] = pose[f.name .. b] * CFrame.fromAxisAngle(ax, -q.late * (if i == 5 then 1 else 0.6))
			end
		end
	end
	return { wrist = CF(out.Position) * h.wrist.Rotation, pose = pose }, hand, out
end

function L:step(dt, o)
	if dt <= 0 then return o end
	self.t += dt
	self.up, self.back = if o.cam then o.cam.UpVector else V3(0, 1, 0), if o.cam then -o.cam.LookVector else V3(0, 0, 1)
	self.side = self.up:Cross(self.back)
	local raw, new = {}, {}
	for _, side in { "right", "left" } do
		local h = o[side]
		if h and h.pose and h.pose.Hand and h.pose.Middle1 then o[side], raw[side], new[side] = self:_side(dt, side, h, o.flow) else self[side] = {} end
	end
	-- 4
	local props = table.clone(o.props)
	for name, p in o.props do
		local mem = self.held[name] or { right = { w = if TOOL[name] then 1 else 0 }, left = { w = 0 } }
		self.held[name] = mem
		local best, who = 0, nil
		for _, side in { "right", "left" } do
			local q, c = mem[side], raw[side]
			if not c or not p.cf then q.w, q.rel = if TOOL[name] and side == "right" then 1 else 0, nil continue end
			local rel = c:Inverse() * p.cf
			if q.rel then
				local same = (rel.Position - q.rel.Position).Magnitude < 0.006 * self.S and angle(q.rel.Rotation:Inverse() * rel.Rotation) < math.rad(0.5)
				local went = (c.Position - q.c.Position).Magnitude > 0.003 * self.S or angle(q.c.Rotation:Inverse() * c.Rotation) > math.rad(0.25)
				if went and same and (p.cf.Position - q.pc.Position).Magnitude < 0.0012 * self.S and angle(q.pc.Rotation:Inverse() * p.cf.Rotation) < math.rad(0.1) then same = false end -- it did not stir while the hand did: it stands there, the hand is only near
				if went or not same then q.w = clamp(q.w + (if same then 8 else -14) * dt, 0, 1) end
			end
			q.rel, q.c, q.pc = rel, c, p.cf
			if q.w > best then best, who = q.w, side end
		end
		if who then
			local to = new[who] * mem[who].rel
			local k = best * best * (3 - 2 * best)
			local c = table.clone(p)
			c.cf = if k > 0.999 then to else p.cf:Lerp(to, k)
			props[name] = c
		end
	end
	-- what lies on the wand goes where the wand goes: lacquer, thread, a glow, a ring of light. (It used to stay behind, and the wood slid out of its own colour.)
	-- near the wood it follows all the way; further off less and less, so a thread that comes in from the side leans over instead of breaking
	local was, now = o.props.wand and o.props.wand.cf, props.wand and props.wand.cf
	if was and now and o.extra and #o.extra > 0 then
		local by = now * was:Inverse()
		local far = (now.Position - was.Position).Magnitude
		if far > 0.001 * self.S or angle(was.Rotation:Inverse() * now.Rotation) > math.rad(0.05) then
			local S, list = self.S, table.create(#o.extra)
			for i, e in o.extra do
				list[i] = e
				if e.size and e.k ~= "model" and e.size.Y > 0.5 * S then continue end -- the top of a pot, a wheel: not on the wand
				local l = was:PointToObjectSpace(e.cf.Position) / S
				local off = math.sqrt(l.X * l.X + l.Y * l.Y + math.max(0, l.Z - 0.62, -2.9 - l.Z) ^ 2)
				local k = clamp((0.42 - off) / 0.22, 0, 1)
				if k > 0 then
					local c = table.clone(e)
					c.cf = if k == 1 then by * e.cf else e.cf:Lerp(by * e.cf, k * k * (3 - 2 * k))
					list[i] = c
				end
			end
			o.extra = list
		end
	end
	o.props = props
	return o
end
return L
