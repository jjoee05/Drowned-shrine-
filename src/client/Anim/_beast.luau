--!nonstrict
-- Shared maths for the creature Anim modules (owner: creatures). Not an Anim itself. CFrame/Vector3/math only, no Instances.
-- Conventions: model faces -Z, +X = its right. In a bone pose  Angles(+x)= nose up (tail down), (+y)= turn left, (+z)= right side up.
local B = {}
local V3, CF, ID = Vector3.new, CFrame.new, CFrame.identity or CFrame.new()
local sin, cos, abs, rad, exp, pi = math.sin, math.cos, math.abs, math.rad, math.exp, math.pi
local clamp, floor, min, max = math.clamp, math.floor, math.min, math.max
B.ID = ID
function B.lerp(a, b, k) return a + (b - a) * k end
function B.ss(a, b, x) -- smoothstep
	x = clamp((x - a) / (b - a), 0, 1)
	return x * x * (3 - 2 * x)
end
-- keyframes {{time,value},...}, eased between keys, held at the ends
function B.keys(k, t)
	if t <= k[1][1] then return k[1][2] end
	for i = 2, #k do
		if t < k[i][1] then
			local a, b = k[i - 1], k[i]
			local x = (t - a[1]) / (b[1] - a[1])
			local e = b[3]
			if e == "out" then x = 1 - (1 - x) ^ 3 elseif e == "in" then x = x * x * x elseif e == "back" then
				local y = x - 1
				x = 1 + 2.7 * y * y * y + 1.7 * y * y
			else x = x * x * (3 - 2 * x) end
			return a[2] + (b[2] - a[2]) * x
		end
	end
	return k[#k][2]
end
-- bump: 0 → 1 → 0 between a and d, full from b to c
function B.bump(a, b, c, d, t) return B.ss(a, b, t) * (1 - B.ss(c, d, t)) end
function B.hash(n) return (sin(n * 127.1 + 311.7) * 43758.5453) % 1 end
-- smooth random wander -1..1
function B.wander(t, seed)
	local i, f = floor(t), t % 1
	f = f * f * (3 - 2 * f)
	return (B.hash(i + seed * 57) * (1 - f) + B.hash(i + 1 + seed * 57) * f) * 2 - 1
end
-- blink 0 open .. 1 shut, irregular
function B.blink(t, seed, every)
	every = every or 3.6
	local c = floor(t / every)
	local at = B.hash(c + seed * 13.7) * (every - 0.6)
	local x = t - c * every - at
	local k = max(0, 1 - abs(x - 0.09) / 0.09)
	if B.hash(c * 3.1 + seed) > 0.72 then k = max(k, 1 - abs(x - 0.36) / 0.09) end -- double blink
	return min(1, k * 1.4)
end
-- damped spring stored in rig.mem; works on numbers and Vector3
function B.spring(mem, key, target, k, d, dt)
	local s = mem[key]
	if not s then
		s = { target, target * 0 }
		mem[key] = s
	end
	local n = max(1, math.ceil(dt / 0.012))
	local h = min(dt, 0.12) / n
	for _ = 1, n do
		s[2] = s[2] + ((target - s[1]) * k - s[2] * d) * h
		s[1] = s[1] + s[2] * h
	end
	return s[1], s[2]
end
function B.approach(mem, key, target, rate, dt)
	local v = mem[key]
	if v == nil then v = target else v = v + (target - v) * (1 - exp(-rate * dt)) end
	mem[key] = v
	return v
end
-- Parameter blending: q = table of numbers. When s.anim changes the old numbers are cross-faded into the new ones, so IK feet and wing folds stay valid.
function B.mix(mem, anim, q, fade, dt)
	if mem.anim ~= anim then
		mem.from = mem.last
		mem.k = 0
		mem.fade = fade
		mem.anim = anim
	end
	mem.k = min(1, (mem.k or 1) + dt / (mem.fade or 0.3))
	if mem.from and mem.k < 1 then
		local e = mem.k * mem.k * (3 - 2 * mem.k)
		for n, v in q do
			local a = mem.from[n]
			if a ~= nil and type(v) == "number" then q[n] = a + (v - a) * e end
		end
	end
	mem.last = table.clone(q)
	return q
end
-- forward kinematics in model space (unscaled) of the pose table P
function B.fk(rig, P, name)
	local b = rig.d.bones[name]
	if not b then return ID end -- the old model has not got this bone
	local base = b.parent and B.fk(rig, P, b.parent) * b.off or b.off
	local p = P[name]
	return p and base * p or base
end
local function rotOf(cf) return cf - cf.Position end
B.rotOf = rotOf
-- sets a bone so that its model-space rotation becomes R
function B.setRot(rig, P, name, R, weight)
	local b = rig.d.bones[name]
	if not b then return end -- the old model has not got this bone
	local par = b.parent and B.fk(rig, P, b.parent) or ID
	local want = rotOf(par):Inverse() * rotOf(R)
	P[name] = weight and (P[name] or ID):Lerp(want, weight) or want
end
local function basis(u, pole)
	local x = u.Unit
	local z = x:Cross(pole)
	if z.Magnitude < 1e-4 then z = x:Cross(V3(0.01, 1, 0.02)) end
	z = z.Unit
	return CFrame.fromMatrix(V3(0, 0, 0), x, z:Cross(x), z)
end
-- two-bone IK: a (hip) and b (knee) bend so that bone c's joint reaches `target` (model space). pole = direction the knee points to.
function B.ik(rig, P, a, b, c, target, pole)
	local bones = rig.d.bones
	local A, K, C = bones[a], bones[b], bones[c]
	local par = B.fk(rig, P, A.parent)
	local base = par * A.off
	local o = base.Position
	local u, v = K.pos - A.pos, C.pos - K.pos
	local l1, l2 = u.Magnitude, v.Magnitude
	local d = target - o
	local dist = clamp(d.Magnitude, abs(l1 - l2) + 0.05, (l1 + l2) * 0.998)
	local dir = d.Magnitude > 1e-4 and d.Unit or V3(0, -1, 0)
	local ca = clamp((l1 * l1 + dist * dist - l2 * l2) / (2 * l1 * dist), -1, 1)
	local side = pole - dir * pole:Dot(dir)
	side = side.Magnitude > 1e-4 and side.Unit or V3(0, 0, -1)
	local knee = o + dir * (l1 * ca) + side * (l1 * math.sqrt(1 - ca * ca))
	local tip = o + dir * dist
	-- rest pole
	local r = C.pos - A.pos
	local rp = u - r * (u:Dot(r) / r:Dot(r))
	if rp.Magnitude < 0.02 then rp = pole end
	local R1 = basis(knee - o, side) * basis(u, rp):Inverse()
	local R2 = basis(tip - knee, side) * basis(v, rp):Inverse()
	P[a] = rotOf(base):Inverse() * R1
	P[b] = R1:Inverse() * R2
	return R2
end
-- mirrors a pose left <-> right
function B.mirror(cf)
	local x, y, z, a, b, c, d, e, f, g, h, i = cf:GetComponents()
	return CF(-x, y, z, a, -b, -c, -d, e, f, -g, h, i)
end
-- gaze: returns yaw, pitch (radians, + = left / up) from model-space point `from` to world point `target`, clamped
function B.gaze(s, from, target, my, mp, scale)
	if not target or not s.root then return 0, 0, false end
	local l = s.root:PointToObjectSpace(target)
	local d = l / (scale or 1) - from
	local yaw = math.atan2(-d.X, -d.Z)
	local pitch = math.atan2(d.Y, math.sqrt(d.X * d.X + d.Z * d.Z))
	return clamp(yaw, -my, my), clamp(pitch, -mp, mp), abs(yaw) < 2.6
end
-- how fast the actor turns (rad/s, + = left) and climbs (studs/s), smoothed; for tail/mane lag and banking
function B.motion(mem, s, dt)
	local look, y = s.root.LookVector, s.root.Position.Y
	local yaw = math.atan2(-look.X, -look.Z)
	local d = ((yaw - (mem.yaw0 or yaw)) + pi) % (2 * pi) - pi
	local vy = y - (mem.y0 or y)
	mem.yaw0, mem.y0 = yaw, y
	local h = max(dt, 1e-3)
	return B.approach(mem, "turn", clamp(d / h, -4, 4), 7, dt), B.approach(mem, "climbV", clamp(vy / h, -40, 40), 5, dt)
end
-- one foot of a gait. ph 0..1; returns forward offset (-0.5..0.5 of stride; + = forward), lift 0..1, swinging
function B.step(ph, duty)
	ph = ph % 1
	if ph < duty then return 0.5 - ph / duty, 0, false end
	local x = (ph - duty) / (1 - duty)
	local e = x * x * (3 - 2 * x)
	return e - 0.5, sin(pi * x) ^ 0.8, true
end
-- a bird's wings: bones Arm/Fore/Hand/Prim + R|L on Body, modelled spread along X with the feathers toward +Z.
-- q.f 0 spread .. 1 folded, q.e raise (deg), q.e2 more of it at the outer joints, q.tw twist, q.dl droop of the left one. shut = {arm, fore, hand CFrames of the folded right wing in model space, yaw of the primaries}
function B.wings(P, bones, q, shut)
	local a0, f0, h0 = bones.ArmR.pos, bones.ForeR.pos, bones.HandR.pos
	for _, n in { "R", "L" } do
		local left = n == "L"
		local f = clamp(q.f - (left and q.dl * 0.1 or 0), 0, 1)
		local e = q.e + (left and q.dl * -9 or 0)
		f = f * f * (3 - 2 * f)
		local lift = CFrame.Angles(0, 0, rad(e))
		local arm = CF(a0) * lift * CFrame.Angles(rad(-q.tw * 0.5), 0, 0)
		local fore = arm * CF(f0 - a0) * CFrame.Angles(0, 0, rad(q.e2 * 0.5)) * CFrame.Angles(rad(-q.tw * 0.3), 0, 0)
		local hand = fore * CF(h0 - f0) * CFrame.Angles(0, 0, rad(q.e2 * 0.7)) * CFrame.Angles(rad(-q.tw * 0.5), 0, 0)
		arm, fore, hand = arm:Lerp(shut[1] * lift, f), fore:Lerp(shut[2] * lift, f), hand:Lerp(shut[3] * lift, f)
		local A1, F1, H1 = CF(a0):Inverse() * arm, (arm * CF(f0 - a0)):Inverse() * fore, (fore * CF(h0 - f0)):Inverse() * hand
		local P1 = CFrame.Angles(0, rad(shut[4] * f), rad(q.e2 * 0.25 * (1 - f)))
		if left then A1, F1, H1, P1 = B.mirror(A1), B.mirror(F1), B.mirror(H1), B.mirror(P1) end
		P["Arm" .. n], P["Fore" .. n], P["Hand" .. n], P["Prim" .. n] = A1, F1, H1, P1
	end
end
function B.setGlow(rig, slot, c)
	local m = rig.mem
	m.cols = m.cols or {}
	local o = m.cols[slot]
	if o and abs(o.R - c.R) + abs(o.G - c.G) + abs(o.B - c.B) < 0.02 then return end
	m.cols[slot] = c
	rig:setColor(slot, c)
end
function B.apply(rig, P)
	local pose, k = rig.pose, rig.scale or 1
	-- P is in the creature's own measure. A half-size one must also RISE half as far: without this every small tree stood on air
	if k == 1 then for _, n in rig.d.order do pose[n] = P[n] end return end
	for _, n in rig.d.order do local p = P[n] pose[n] = p and p + p.Position * (k - 1) end
end
return B
