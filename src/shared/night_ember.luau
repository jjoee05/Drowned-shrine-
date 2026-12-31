--!nonstrict
-- THE FALL AND THE FLIGHT at the end of the last ember: pure maths, the same on both sides. Owner: nights.
-- plan = { t0, top = V3 (the edge by the nest), fires = { V3 }, land = CFrame (where it sets you down on the shingle) }
--   E.fall(plan, t, i) → V3 where rider i is, 0..E.CATCH      E.bird(plan, t) → CFrame, from E.WAKE on       E.total(plan) → seconds till it stands on the beach      t = seconds since plan.t0
local V3, CF, ANG, FLAT = Vector3.new, CFrame.new, CFrame.Angles, Vector3.new(1, 0, 1)
local E = { WAKE = 1.9, CATCH = 4.7, SPEED = 62, SIZE = 2.7, HIGH = 34 }
local exp, max, min, clamp = math.exp, math.max, math.min, math.clamp
local function ss(a, b, x)
	local k = clamp((x - a) / (b - a), 0, 1)
	return k * k * (3 - 2 * k)
end
local function drop(t) return t - 0.75 * (1 - exp(-t / 0.75)) end
function E.fall(plan, t, i)
	t = clamp(t, 0, E.CATCH)
	local sea = plan.land.Position.Y + E.HIGH
	local out = 78 * (1 - exp(-t * 0.95))
	local side = ((i or 1) - 1) % 4
	side = ({ 0, 5, -5, 10 })[side + 1]
	return V3(plan.top.X + side * ss(0, 1, t), plan.top.Y - (plan.top.Y - sea) * drop(t) / drop(E.CATCH), plan.top.Z + out)
end
local function at(w, s)
	s = clamp(s, 0, w.len)
	local a, b = 1, #w.s
	while b - a > 1 do
		local m = (a + b) // 2
		if w.s[m] <= s then a = m else b = m end
	end
	local k = (s - w.s[a]) / max(1e-4, w.s[b] - w.s[a])
	return w.p[a]:Lerp(w.p[b], k)
end
-- corners rounded off: the same way, every place on it the middle of what lies either side
local function soft(w)
	local n = math.ceil(w.len / 3)
	local p = {}
	for i = 0, n do p[i + 1] = at(w, w.len * i / n) end
	for _ = 1, 3 do
		local q = {}
		for i = 1, #p do
			local r = min(6, i - 1, #p - i)
			local sum = Vector3.zero
			for j = -r, r do sum += p[i + j] end
			q[i] = sum / (2 * r + 1)
		end
		p = q
	end
	local o = { p = p, s = { 0 }, len = 0 }
	for i = 2, #p do
		o.len += (p[i] - p[i - 1]).Magnitude
		o.s[i] = o.len
	end
	return o
end
-- the way round after that: a curve through these
local function way(plan)
	if plan.way then return plan.way end
	local a, b = E.fall(plan, E.CATCH - 0.35), E.fall(plan, E.CATCH)
	local L = plan.land.Position
	local pts = { a, b, b + V3(2, -19, 8), b + V3(10, -27, 34), b + V3(48, -22, 66), V3(L.X + 104, L.Y + 11, b.Z + 74), V3(L.X + 92, L.Y + 16, plan.fires[1].Z + 34) }
	for i, f in plan.fires do
		local s = if f.X > plan.top.X then -1 else 1
		table.insert(pts, f + V3(s * 5, 5, 19 + (i % 2) * 3))
	end
	table.insert(pts, plan.top + V3(-6, 30, 16))
	table.insert(pts, plan.top + V3(-34, 48, -26))
	table.insert(pts, plan.top + V3(-84, 34, 26))
	table.insert(pts, plan.top + V3(-66, -40, 104))
	table.insert(pts, V3(L.X - 6, L.Y + 92, L.Z + 150))
	table.insert(pts, V3(L.X + 22, L.Y + 26, L.Z + 100))
	table.insert(pts, L + V3(6, 6.5, 40))
	table.insert(pts, L + V3(0, 0.6, 6))
	table.insert(pts, L)
	table.insert(pts, L - V3(0, 0, 6))
	local w = { p = {}, s = {}, len = 0 }
	local prev
	for i = 2, #pts - 2 do
		local p0, p1, p2, p3 = pts[i - 1], pts[i], pts[i + 1], pts[i + 2]
		-- (centripetal: no loops where a long hop follows a short one)
		local t0 = 0
		local t1 = t0 + max(0.5, (p1 - p0).Magnitude) ^ 0.5
		local t2 = t1 + max(0.5, (p2 - p1).Magnitude) ^ 0.5
		local t3 = t2 + max(0.5, (p3 - p2).Magnitude) ^ 0.5
		for j = 0, 15 do
			local t = t1 + (t2 - t1) * j / 16
			local A1, A2, A3 = p0:Lerp(p1, (t - t0) / (t1 - t0)), p1:Lerp(p2, (t - t1) / (t2 - t1)), p2:Lerp(p3, (t - t2) / (t3 - t2))
			local B1, B2 = A1:Lerp(A2, (t - t0) / (t2 - t0)), A2:Lerp(A3, (t - t1) / (t3 - t1))
			local p = B1:Lerp(B2, (t - t1) / (t2 - t1))
			if prev then w.len += (p - prev).Magnitude end
			prev = p
			table.insert(w.p, p)
			table.insert(w.s, w.len)
		end
	end
	plan.way = soft(w)
	return plan.way
end
local SLOW = 60 -- the last studs, settling
function E.total(plan)
	local w = way(plan)
	return E.CATCH + (w.len - SLOW) / E.SPEED + 2 * SLOW / E.SPEED
end
local function along(plan, t) -- how far round, t seconds after the catch
	local w = way(plan)
	local t1 = (w.len - SLOW) / E.SPEED
	if t <= t1 then return max(0, t) * E.SPEED end
	local u = min(1, (t - t1) / (2 * SLOW / E.SPEED))
	return w.len - SLOW * (1 - u) ^ 2
end
function E.bird(plan, t)
	if t < E.CATCH then -- straight down after you
		local function where(q)
			local k = clamp((q - E.WAKE) / (E.CATCH - E.WAKE), 0, 1)
			return (plan.top + V3(0, 9 + 10 * math.sin(min(1, k * 3) * math.pi), 6 * k)):Lerp(E.fall(plan, q, 1) - V3(0, 5.2, 0), k * k * (3 - 2 * k))
		end
		local p, q = where(t), where(t + 0.06)
		local v = q - p
		if t > E.CATCH - 0.07 then v = where(E.CATCH) - where(E.CATCH - 0.07) end
		if v.Magnitude < 0.05 then v = V3(0, 0, 1) end
		local up = if math.abs(v.Unit.Y) > 0.98 then V3(0, 0.2, 1) else V3(0, 1, 0.25)
		return CFrame.lookAt(p, p + v, up)
	end
	local w = way(plan)
	local s = along(plan, t - E.CATCH)
	local base = V3(0, -5.2, 0) * (1 - ss(0, 1.2, t - E.CATCH))
	local p = at(w, s)
	local a, b, c = at(w, s - 7), at(w, s + 7), at(w, s + 21)
	local dir = b - a
	local close = ss(26, 2, w.len - s)
	if close > 0 then dir = (if dir.Magnitude > 0.1 then dir.Unit else V3(0, 0, -1)):Lerp(plan.land.LookVector, close) end
	if dir.Magnitude < 0.01 then dir = V3(0, 0, -1) end
	local n = c - b
	local turn = 0
	if (n * FLAT).Magnitude > 0.5 and (dir * FLAT).Magnitude > 0.05 then turn = (dir * FLAT).Unit:Cross((n * FLAT).Unit).Y end
	local up = if math.abs(dir.Unit.Y) > 0.97 then V3(0, 0.2, 1) else V3(0, 1, 0)
	local cf = CFrame.lookAt(p + base, p + base + dir, up:Lerp(V3(0, 1, 0.25), 1 - ss(0, 1, t - E.CATCH)))
	return cf * ANG(0, 0, clamp(turn * 1.5, -0.75, 0.75) * (1 - close))
end
-- which beacon it is passing, and how near
function E.near(plan, p)
	local best, bd = nil, 1e9
	for i, f in plan.fires do
		local dd = (f - p).Magnitude
		if dd < bd then best, bd = i, dd end
	end
	return best, bd
end
return E
