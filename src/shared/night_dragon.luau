--!nonstrict
-- The Dragon: what both sides need to know, and nothing that needs Roblox running (loads in Lune). Owner: nights.
--   hiding:  D.covered(mouth, player, rocks) → the rock that is between them, or nil        rocks = { { at, r, out } }
--            D.sweep(s, t) → the way the fire points at t                                   s = { t, time, a0, a1 }
--   riding:  D.at(plan, t) → where the dragon is (its feet, as an actor is placed)          plan = { t0, from = CFrame, mid, calm?, home?, land? }
--            D.sparks(plan) → { { t, lanes = { -1..1 }, run } } fire that runs down its backbone at you: be in another lane at t       plan.last = the one great beat at the end
--            D.beats(plan) → { times }, D.rolls(plan) → { { t, kind, time, dir } }          t in seconds since plan.t0 everywhere
-- The flight is one formula: every screen draws the same dragon in the same place, and nothing about it has to be sent twice.
local D = {}
local V3, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, min, max, abs, pi = math.sin, math.cos, math.min, math.max, math.abs, math.pi
local FLAT = V3(1, 0, 1)
local function ss(a, b, x) local k = math.clamp((x - a) / (b - a), 0, 1) return k * k * (3 - 2 * k) end
D.ss = ss
-- ── hiding ──
function D.covered(from, p, rocks)
	local v = (p - from) * FLAT
	local far = v.Magnitude
	if far < 1 then return nil end
	local dir = v.Unit
	for i, k in rocks do
		if k.out then continue end
		local w = (k.at - from) * FLAT
		local al = w:Dot(dir)
		if al > 2 and al < far - 1 and far - al < k.r + 15 and (w - dir * al).Magnitude < k.r * 0.92 then return i end
	end
	return nil
end
function D.sweep(s, t)
	local k = math.clamp((t - s.t) / s.time, 0, 1)
	k = k + 0.06 * sin(k * 2 * pi) -- it leans into it, it does not turn like a lamp
	local a = s.a0 + (s.a1 - s.a0) * k
	return V3(sin(a), 0, cos(a))
end
D.BEAM = math.cos(math.rad(9)) -- half the width of the fire
D.REACH = 118
-- ── riding ──
D.TELL = 1.25 -- it looks round at you this long before it tries
D.BEAT = 0.86
D.CLOUD = 104 -- the sea of cloud, above the floor of the crater
local ROLLS = {
	{ t = 6.4, kind = "roll", time = 1.7, dir = 1 },
	{ t = 18, kind = "dive", time = 3.4, dir = 1 },
	{ t = 29.5, kind = "roll", time = 1.55, dir = -1 },
	{ t = 40, kind = "loop", time = 3.1, dir = 1 },
	{ t = 52, kind = "roll", time = 1.4, dir = 1 },
}
function D.rolls(plan)
	local l = {}
	local till = math.min(plan.calm or 1e9, if plan.last then plan.last - 3 else 1e9)
	for _, r in ROLLS do if r.t - D.TELL <= till then table.insert(l, r) end end
	return l
end
function D.beats(plan)
	local l, t = {}, 9.4
	while t < 78 do
		local ok = not (plan.calm and t > plan.calm) and not (plan.last and t > plan.last - D.LAST)
		for _, r in D.rolls(plan) do if t > r.t - D.TELL - 0.15 and t < r.t + r.time + 0.5 then ok = false end end
		if ok then table.insert(l, t) end
		t += D.beat(t)
	end
	if plan.last and not (plan.calm and plan.last > plan.calm) then table.insert(l, plan.last) end
	return l
end
-- its heart goes faster as it gets frightened: three steps
function D.beat(t) return if t < 21 then D.BEAT elseif t < 31 then 0.74 else 0.64 end
D.LAST = 2.4 -- the warning of the last great pull
-- the fire that runs along its spine. One lane, then two, then two and quicker. `run` is how long you see it coming
D.LANE, D.WIDE = 1.55, 0.56 -- studs from lane to lane; how near (in lanes) it burns you
function D.sparks(plan)
	if plan.sparks then return plan.sparks end
	local l, t, s, was = {}, 11.6, (plan.seed or 7) % 2147483646 + 1, 0
	local function dice() s = s * 48271 % 2147483647 return s / 2147483647 end
	while t < 66 do
		local step = if t < 19 then 1 elseif t < 31 then 2 else 3
		local run = if step == 1 then 1.5 elseif step == 2 then 1.3 else 1.1
		local ok = true
		for _, r in ROLLS do if t > r.t - D.TELL - 0.25 and t < r.t + r.time + run + 0.25 then ok = false end end
		if ok then
			local lanes
			if step == 1 then lanes = { was } -- where you are sitting
			else -- a gap, and never the one you are in
				local free = if was == 0 then (if dice() < 0.5 then -1 else 1) elseif dice() < 0.6 then 0 else -was
				lanes = {}
				for x = -1, 1 do if x ~= free then table.insert(lanes, x) end end
				was = free
			end
			if step == 1 then was = if was == 0 then (if dice() < 0.5 then -1 else 1) elseif dice() < 0.5 then 0 else -was end
			table.insert(l, { t = t, lanes = lanes, run = run, free = was })
		end
		t += if ok then (if step == 1 then 2.4 elseif step == 2 then 2 else 1.6) else 0.2
	end
	return l
end
local function path(plan, t)
	local f = plan.from
	local v = (f.Position - plan.mid) * FLAT
	local a0 = math.atan2(v.Z, v.X)
	local a = a0 + 0.5 * t * ss(0, 4, t) + 0.25 * sin(t * 0.21)
	local r = 42 + 66 * ss(6, 15, t) + 16 * sin(t * 0.17 + 1) * ss(12, 18, t)
	local floor = plan.mid.Y
	local h = 128 * ss(0.7, 10.5, t) + 14 * ss(0.5, 2.2, t) + 7 * sin(t * 0.43) * ss(9, 14, t)
	for _, q in D.rolls(plan) do
		if q.kind == "dive" then h -= 66 * ss(q.t, q.t + q.time * 0.5, t) * (1 - ss(q.t + q.time * 0.55, q.t + q.time + 1.6, t)) end
	end
	local at = V3(plan.mid.X + cos(a) * r, floor + h, plan.mid.Z + sin(a) * r)
	local k = ss(0.6, 5.2, t)
	local up = V3(f.Position.X, max(f.Position.Y, floor + h), f.Position.Z) + f.LookVector * FLAT * 12 * ss(0.8, 3.5, t)
	at = up:Lerp(at, k)
	if plan.home then -- down to where it will put you off
		local q = t - plan.home
		if q > 0 then
			local e = ss(0, 9.5, q)
			local round = plan.land.Position + V3(0, 1, 0) * (1 - ss(0.35, 1, e)) * 60 - plan.land.LookVector * (1 - e) * 70
			at = at:Lerp(round, ss(0, 0.72, e)):Lerp(plan.land.Position, ss(0.6, 1, e))
		end
	end
	return at
end
function D.at(plan, t)
	local at = path(plan, t)
	local d = path(plan, t + 0.12) - path(plan, t - 0.12)
	local still = plan.from.LookVector * FLAT
	local go = ss(0.9, 3.2, t)
	local dir = if d.Magnitude > 0.02 then d.Unit else still
	dir = still.Unit:Lerp(dir, go)
	local e = if plan.home then ss(5.5, 9.3, t - plan.home) else 0
	if e > 0 then dir = dir:Lerp(plan.land.LookVector, e) end
	dir = V3(dir.X, dir.Y * (0.8 - 0.6 * e), dir.Z)
	dir = if dir.Magnitude > 0.01 then dir.Unit else still.Unit
	-- it leans into its turn
	local d2 = path(plan, t + 0.5) - path(plan, t + 0.26)
	local c = (d * FLAT):Cross(d2 * FLAT).Y / max(0.01, (d * FLAT).Magnitude * (d2 * FLAT).Magnitude)
	local bank = math.clamp(c * 2, -0.4, 0.4) * go * (1 - e)
	local cf = CFrame.lookAt(at, at + dir) * ANG(0, 0, bank)
	for _, q in D.rolls(plan) do
		local u = t - q.t
		if u > -D.TELL and u < q.time + 0.6 then
			if q.kind == "roll" then -- over it goes, round its own backbone
				local k = ss(0, 1, u / q.time)
				local wind = -0.28 * q.dir * sin(pi * math.clamp((u + 0.45) / 0.6, 0, 1)) -- the other way first: that is how you know which way
				cf *= CF(0, 13, 0) * ANG(0, 0, 2 * pi * k * q.dir + wind) * CF(0, -13, 0)
			elseif q.kind == "loop" then
				local k = ss(0, 1, u / q.time)
				local p, R = 2 * pi * k, 34
				if u > 0 and u < q.time then cf *= CF(0, R * (1 - cos(p)), -R * sin(p)) * ANG(p, 0, 0) end
			end
		end
	end
	return cf
end
D.SEAT = { V3(0, 20.4, -2.2), V3(-1.6, 19.9, 1.6), V3(1.6, 19.9, 4.2), V3(0, 19.6, 7.4) } -- where the eyes of four riders are, from its feet
D.HEART = V3(0, 18.7, -7.6) -- where the light comes through its back
return D
