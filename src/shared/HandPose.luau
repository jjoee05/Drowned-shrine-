--!nonstrict
-- Puts the fingers of hand_fine_right ON a wand. Pure maths (only CFrame, Vector3, math): the client, the film and the tests all use this one. Owner: hands.
--   local sk = HandPose.skin(wandName)                       the outside of that wand (HandGrip)
--   HandPose.reach(sk, z, angle, r)                          how far from the axis a ball of radius r rests on it at height z, direction angle
--   HandPose.solve(finger, sk, W, z, alpha, roll) → {b, a1, a2, a3}, miss      joint angles that lay the pad of `finger` on the wand; W = wand axis frame in hand space
--   HandPose.bones(finger, x, pose)                          writes the three bone rotations for Rig.pose
-- Angles: b = spread, a1..a3 = curl at the three joints. alpha = where round the wand, in W's own X/Y; roll = how far the wand is turned under the fingers.
local Bones, Grip = require("./HandBones"), require("./HandGrip")
local V3, CF, AX = Vector3.new, CFrame.new, CFrame.fromAxisAngle
local sin, cos, sqrt, max, min, floor, atan2, pi = math.sin, math.cos, math.sqrt, math.max, math.min, math.floor, math.atan2, math.pi
local P = { fingers = Bones, SINK = 0.007 } -- flesh gives this much
local TAU = 2 * pi
-- how a finger likes to lie when it holds something, and how far each joint goes
P.like = { { 0, 0.05, 0.16, 0.2 }, { 0.05, 0.72, 0.62, 0.2 }, { 0, 0.82, 0.7, 0.26 }, { -0.03, 0.9, 0.82, 0.32 }, { -0.1, 0.98, 0.86, 0.36 } }
P.low = { { -0.7, -0.8, -0.35, -0.3 }, { -0.3, -0.35, 0, -0.12 }, { -0.25, -0.35, 0, -0.12 }, { -0.3, -0.35, 0, -0.12 }, { -0.42, -0.35, 0, -0.12 } }
P.high = { { 0.7, 0.8, 0.9, 1.2 }, { 0.35, 1.5, 1.75, 1.1 }, { 0.3, 1.5, 1.8, 1.1 }, { 0.3, 1.55, 1.8, 1.1 }, { 0.3, 1.6, 1.8, 1.1 } }

local skins = {}
function P.skin(name)
	if skins[name] then return skins[name] end
	local s = Grip.r[name]
	if not s then return nil end
	local function d(c) return if c >= 97 then c - 71 elseif c >= 65 then c - 65 elseif c >= 48 then c + 4 elseif c == 43 then 62 else 63 end
	local t = table.create(#s // 2)
	for i = 1, #s, 2 do t[(i + 1) // 2] = (d(string.byte(s, i)) * 64 + d(string.byte(s, i + 1))) * Grip.unit end
	skins[name] = t
	return t
end
local NA, NZ, Z0, DZ = Grip.na, Grip.nz, Grip.z0, Grip.dz
function P.radius(sk, z, a)
	local u = (Z0 - z) / DZ
	if u < -0.5 then return 0 end
	u = min(max(u, 0), NZ - 1.001)
	local v = (a / TAU * NA) % NA
	local i, j = floor(u), floor(v)
	local f, g = u - i, v - j
	local k = (j + 1) % NA
	local r0, r1 = i * NA + 1, (i + 1) * NA + 1
	return (sk[r0 + j] * (1 - g) + sk[r0 + k] * g) * (1 - f) + (sk[r1 + j] * (1 - g) + sk[r1 + k] * g) * f
end
local radius = P.radius
function P.reach(sk, z, a, r)
	local best = 0
	for i = -3, 3 do
		local dz = i * 0.3 * r
		local q = r * r - dz * dz
		for j = -3, 3 do
			local b = j * 0.24
			local R = radius(sk, z + dz, a + b)
			local s = q - (R * sin(b)) ^ 2
			if s > 0 then best = max(best, R * cos(b) + sqrt(s)) end
		end
	end
	return best
end
-- the three bones in hand space
local function chain(f, x)
	local at, ax = f.at, f.axis
	local m1 = CF(at[1]) * AX(if f.name == "Thumb" then f.back[1] else V3(1, 0, 0), x[1]) * AX(ax[1], x[2])
	local m2 = m1 * CF(at[2] - at[1]) * AX(ax[2], x[3])
	local m3 = m2 * CF(at[3] - at[2]) * AX(ax[3], x[4])
	return m1, m2, m3
end
P.chain = chain
function P.bones(f, x, pose)
	pose[f.name .. "1"] = AX(if f.name == "Thumb" then f.back[1] else V3(1, 0, 0), x[1]) * AX(f.axis[1], x[2])
	pose[f.name .. "2"] = AX(f.axis[2], x[3])
	pose[f.name .. "3"] = AX(f.axis[3], x[4])
end
-- residuals of one guess
local function resid(f, like, x, sk, W, roll, target, u, out)
	local m1, m2, m3 = chain(f, x)
	local e = (m3 * f.pad - target) * 40
	out[1], out[2], out[3] = e.X, e.Y, e.Z
	local n = (m3:VectorToWorldSpace(f.back[3]) - u) * 0.35 -- the pad looks at the wood
	out[4], out[5], out[6] = n.X, n.Y, n.Z
	out[7], out[8], out[9], out[10] = (x[1] - like[1]) * 0.7, (x[2] - like[2]) * 0.22, (x[3] - like[3]) * 0.22, (x[4] - like[4]) * 0.3
	out[11] = (x[4] - 0.45 * x[3]) * 0.25 -- the last joint follows the middle one: one sinew bends both
	-- the rest of the finger goes round, not through
	local k = 11
	local r, at = f.r, f.at
	for i = 1, 5 do
		local q, rq
		if i == 1 then q, rq = m1 * ((at[2] - at[1]) * 0.55), r[1] * 0.98 elseif i == 2 then q, rq = m2.Position, r[2] elseif i == 3 then q, rq = m2 * ((at[3] - at[2]) * 0.5), (r[2] + r[3]) * 0.5
		elseif i == 4 then q, rq = m3.Position, r[3] else q, rq = m3 * ((at[4] - at[3]) * 0.45), (r[3] + r[4]) * 0.5 end
		local l = W:PointToObjectSpace(q)
		local d = sqrt(l.X * l.X + l.Y * l.Y)
		local sink = radius(sk, l.Z, atan2(l.Y, l.X) - roll) + rq + 0.004 - d
		k += 1
		out[k] = if sink > 0 then sink * 30 else 0
	end
	return e
end
local N = 16
function P.solve(i, sk, W, z, alpha, roll, lift)
	local f, like, lo, hi = Bones[i], P.like[i], P.low[i], P.high[i]
	local u = W:VectorToWorldSpace(V3(cos(alpha), sin(alpha), 0))
	local target = W * V3(0, 0, z) + u * (P.reach(sk, z, alpha - roll, f.pr) - P.SINK + (lift or 0))
	local x = { like[1], like[2], like[3], like[4] }
	local r0, r1, J = {}, {}, { {}, {}, {}, {} }
	local e
	for it = 1, 14 do
		e = resid(f, like, x, sk, W, roll, target, u, r0)
		for c = 1, 4 do
			local s = x[c]
			x[c] = s + 1e-4
			resid(f, like, x, sk, W, roll, target, u, r1)
			x[c] = s
			for q = 1, N do J[c][q] = (r1[q] - r0[q]) * 1e4 end
		end
		-- normal equations, 4 x 5
		local M = {}
		for a = 1, 4 do
			local row = {}
			for b = 1, 4 do
				local s = 0
				for q = 1, N do s += J[a][q] * J[b][q] end
				row[b] = s
			end
			row[a] += 0.02 + (if it < 5 then 0.4 else 0)
			local s = 0
			for q = 1, N do s -= J[a][q] * r0[q] end
			row[5] = s
			M[a] = row
		end
		for a = 1, 4 do
			for b = a + 1, 4 do
				local k = M[b][a] / M[a][a]
				for c = a, 5 do M[b][c] -= k * M[a][c] end
			end
		end
		local d = { 0, 0, 0, 0 }
		for a = 4, 1, -1 do
			local s = M[a][5]
			for b = a + 1, 4 do s -= M[a][b] * d[b] end
			d[a] = s / M[a][a]
		end
		for c = 1, 4 do x[c] = min(max(x[c] + min(max(d[c], -0.4), 0.4), lo[c]), hi[c]) end
	end
	e = resid(f, like, x, sk, W, roll, target, u, r0)
	return x, e.Magnitude / 40
end
return P
