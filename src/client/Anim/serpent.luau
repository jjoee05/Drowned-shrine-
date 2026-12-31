--!nonstrict
-- THE DROWNED SERPENT, 66 studs of it. Owner: creatures. The actor's root is a point ON THE WATER SURFACE under/above its head: swim by moving the root along y = water level; the body follows the
-- way the head really went (it remembers the last 70 studs), so turn it by steering, not by spinning. All body lengths S1 (neck) .. S26 (tail) hang on Root and are laid along one curve here.
-- Anim names (seconds):
--   swim(loop; crest and eyes above water, humps behind; undulates with the real speed, best 6–26) dive(loop: the same 7 deep; attribute Depth = any other depth in studs, also works with swim)
--   surface(2.2 → idle: rises out of the water at the root, head to 13) idle(loop: reared 13 high, swaying, watches LookAt) listen(loop: low, head tilted, ear fins wide: it heard a bell)
--   roar(2.6 → idle; sound from 0.7) lunge(1.7 → idle; draws back until 0.55, jaws shut on Aim/LookAt at 0.72, reach 26) hurt(0.7 → idle)
--   coil(loop: rings around the point Aim or its root; attributes Radius (4.6), Turns (2.2); it tightens over 3 s) trapped(loop: a knot straining upward, falls, strains again; Tight = 0..1 how beaten it is)
--   leap(out of the water at attribute From, over a height of High studs, and in again at To; Pace studs a second (36). All 60 studs of it go over, one after the other: about 3.4 s. Leave the root where it is)
--   calm(loop: chin on the stones in front of it, eyes half shut: freed or tamed) sink(4, holds: lets go and slides under)
-- Attributes: LookAt, Aim, Depth, Radius, Turns, Tight, Mood ("angry" = eyes hot), EyeColor "#hex". Mount bones: Head, Jaw, S3 (rider or rope), S10, S26.
local B = require("./_beast")
local V3, A, CF = Vector3.new, CFrame.Angles, CFrame.new
local sin, cos, rad, min, max, pi, abs, floor = math.sin, math.cos, math.rad, math.min, math.max, math.pi, math.abs, math.floor
local ss, keys, bump, lerp = B.ss, B.keys, B.bump, B.lerp
local N, L = 26, 2.35
local UP = V3(0, 1, 0)

-- points every L studs along a smooth curve through `c`, starting at the first; runs straight on past the end
local function lay(c)
	local out, prev, need, have = { c[1] }, c[1], L, 0
	for i = 1, #c - 1 do
		local p0, p1, p2, p3 = c[i - 1] or c[i] * 2 - c[i + 1], c[i], c[i + 1], c[i + 2] or c[i + 1] * 2 - c[i]
		for j = 1, 7 do
			local u = j / 7
			local u2, u3 = u * u, u * u * u
			local p = (p1 * 2 + (p2 - p0) * u + (p0 * 2 - p1 * 5 + p2 * 4 - p3) * u2 + (p1 * 3 - p0 - p2 * 3 + p3) * u3) * 0.5
			local d = (p - prev).Magnitude
			while d > 1e-5 and have + d >= need do
				table.insert(out, prev:Lerp(p, (need - have) / d))
				need += L
				if #out > N then return out end
			end
			have += d
			prev = p
		end
	end
	local dir = c[#c] - c[#c - 1]
	dir = dir.Magnitude > 1e-3 and dir.Unit or V3(0, 0, 1)
	while #out <= N do
		table.insert(out, out[#out] + dir * L)
	end
	return out
end
-- the loops of its back that lie in the water behind a reared neck
local function humps(c, t, h)
	h = h or 1
	local list = { V3(1.5, -2.6, -1.5), V3(6.5, -1.6, 3.5), V3(8.2, 1.0 * h + sin(t * 0.7) * 0.35, 9), V3(5, -2.4, 14.5), V3(-1.5, -1.9, 17), V3(-7.5, 0.7 * h + sin(t * 0.7 - 1.4) * 0.35, 19.5), V3(-9, -2.6, 26), V3(-3.5, -2.2, 31), V3(2.5, -0.1 * h + sin(t * 0.7 - 2.6) * 0.3, 33.5), V3(7, -2.8, 37) }
	for i, p in list do table.insert(c, p + V3(sin(t * 0.5 - i * 0.6) * 0.45, 0, cos(t * 0.43 - i * 0.5) * 0.3)) end
	return c
end
-- a neck standing in the water: hx,hy,hz = back of the skull; b = how far the S bends back
local function rear(hx, hy, hz, b, t, h)
	return humps({ V3(hx, hy, hz), V3(hx * 0.95, hy - 0.5, hz + 2.6), V3(hx * 0.6, hy * 0.62, 1.6 + b), V3(hx * 0.2, hy * 0.28, 0.6 + b * 0.4), V3(0, -1.2, -1.2) }, t, h)
end
local function defaults()
	return { hp = 0, hy = 0, hr = 0, jaw = 3, lid = 0.1, frill = 0.35, look = 1, eye = 0.8, fin = 0.3, finw = 1.2, whisk = 0, shake = 0 }
end
local ANIM = {}
local function idleHead(t) return sin(t * 0.55) * 1.7, 11.6 + sin(t * 0.83) * 0.45, -3.2 + sin(t * 0.41) * 0.7 end
function ANIM.idle(q, c)
	local t = c.t
	local x, y, z = idleHead(t)
	q.hy = sin(t * 0.55 - 0.6) * 9
	q.hr = sin(t * 0.55) * 6
	q.hp = -6 + sin(t * 0.83 - 0.5) * 3
	q.jaw = 5 + 4 * max(0, sin(t * 0.9))
	q.frill = 0.4 + 0.12 * sin(t * 1.1)
	return rear(x, y, z, 2.1, t)
end
function ANIM.listen(q, c)
	local t = c.t
	local tick = B.hash(floor(t * 0.7) + c.seed)
	q.hr = lerp(-24, 26, tick)
	q.hy = lerp(20, -20, tick)
	q.hp = 2
	q.jaw = 1
	q.frill = 1 + 0.06 * sin(t * 9)
	q.look = 0.6
	q.eye = 1
	return rear(sin(t * 0.4) * 0.8, 5.2 + sin(t * 0.7) * 0.2, -4.6, 1.2, t, 0.4)
end
function ANIM.surface(q, c)
	local t = c.at
	local k = keys({ { 0, 0 }, { 0.75, 1.16, "out" }, { 1.3, 0.96 }, { 1.9, 1 } }, t)
	local x, y, z = idleHead(c.t)
	q.hp = lerp(62, -6, ss(0.45, 1.3, t))
	q.jaw = 4 + 34 * bump(0.5, 0.9, 1.2, 1.7, t)
	q.frill = lerp(0, 1, ss(0.4, 0.8, t)) - 0.6 * ss(1.4, 2.1, t)
	q.look = ss(1, 1.6, t)
	return rear(x * k, lerp(-5, y, k), z * k - 1.5 * (1 - k), 2.1 * k, c.t, ss(0.4, 1.6, t) * 1.6 - 0.6)
end
function ANIM.roar(q, c)
	local t = c.at
	local a, r = bump(0, 0.55, 0.6, 0.85, t), bump(0.6, 0.85, 1.9, 2.5, t)
	local x, y, z = idleHead(c.t)
	local s = sin(t * 47) * r
	q.hp = -14 * a + 14 * r + s * 1.5
	q.hr = sin(t * 5) * 9 * r
	q.hy = sin(t * 3.4) * 10 * r
	q.jaw = 4 + 46 * r + s * 3
	q.frill = 0.4 + 0.75 * r + 0.08 * s - 0.4 * a
	q.eye = 0.8 + 0.6 * r
	q.lid = 0.1 + 0.4 * r * (1 - r) + 0.5 * a
	q.shake = r
	return rear(x + s * 0.06, y + 1.6 * r - 0.8 * a, z - 2.6 * r + 1.8 * a, 2.6 + 1.6 * a, c.t, 1.3)
end
function ANIM.lunge(q, c)
	local t = c.at
	local x, y, z = idleHead(c.t)
	local a = bump(0, 0.5, 0.56, 0.7, t)
	local k = keys({ { 0.52, 0 }, { 0.72, 1, "in" }, { 0.95, 0.97 }, { 1.65, 0 } }, t)
	local aim = c.aim
	local d = aim.Magnitude
	if d > 26 then aim = aim.Unit * 26 end
	local dir = V3(aim.X, 0, aim.Z)
	dir = dir.Magnitude > 0.1 and dir.Unit or V3(0, 0, -1)
	local mouth = aim - dir * 3.2 + V3(0, 0.9, 0) -- the skull stops short, so that the teeth meet on the point
	local home = V3(x, y, z) + V3(0, 1.2 * a, 3.4 * a)
	local h = home:Lerp(mouth, k)
	h += V3(0, sin(k * pi) * 1.2, 0)
	local want = math.deg(math.atan2(-dir.X, -dir.Z))
	q.hy = want * max(a, k)
	q.hp = lerp(-4 - 10 * a, -16, k)
	q.jaw = 4 + 42 * bump(0.3, 0.55, 0.68, 0.745, t)
	q.frill = 0.4 + 0.6 * a - 0.55 * k
	q.look = 0
	q.eye = 0.8 + 0.6 * max(a, k)
	local mid = V3(0, 5.2 - 1.6 * k, 1.8 + 2 * a - 1.4 * k)
	local back = h - dir * lerp(-0.2, 3, k) + V3(0, lerp(-0.5, 1, k), lerp(2.6, 0, k))
	return humps({ h, back, h:Lerp(mid, 0.55) + V3(0, 1.4 * k + 0.6, 0.8), mid, V3(0, 1.4, 0.2), V3(0, -1.6, -1.2) }, c.t, 1.2)
end
function ANIM.hurt(q, c)
	local t = c.at
	local k = bump(0, 0.09, 0.2, 0.7, t)
	local x, y, z = idleHead(c.t)
	q.hp, q.hr, q.hy = 26 * k, 28 * k, -18 * k
	q.jaw = 5 + 32 * k
	q.frill, q.lid = 0.4 - 0.5 * k, 0.1 + 0.8 * k
	return rear(x + 2.4 * k, y - 1.2 * k, z + 3.2 * k, 2.6 + k, c.t, 1 + k)
end
function ANIM.coil(q, c)
	local t = c.t
	local r0, turns = c.radius, c.turns
	local k = ss(0, 3, c.at)
	local r = r0 * lerp(1.45, 1, k) + 0.25 * sin(t * 1.3)
	local cx, cz = c.center.X, c.center.Z
	local spin = t * lerp(0.5, 0.12, k)
	turns = min(turns, 50 / (2 * pi * r)) -- it is only so long
	local top = c.center.Y - 0.4 + turns * 3.3
	local list = { V3(cx + sin(spin + 0.35) * r * 0.7, top + 1.6 + sin(t * 0.9) * 0.4, cz - cos(spin + 0.35) * r * 0.7) }
	local steps = 8
	for i = 0, floor(turns * steps) + 6 do
		local a = spin - i / steps * 2 * pi
		local y = top - i / steps * 3.3 + (sin(t * 1.3 - i * 0.5) * 0.15)
		local rr = r + 0.9 * max(0, i / steps - turns) * 3
		table.insert(list, V3(cx + sin(a) * rr, max(y, -2.6), cz - cos(a) * rr))
	end
	q.inward = 1
	q.hp = -24
	q.jaw = 8 + 6 * sin(t * 1.1)
	q.frill = 0.75
	q.look = 0.8
	q.eye = 1.1
	return list
end
function ANIM.trapped(q, c)
	local t = c.t
	local w = 1 - c.tight * 0.85 -- how much fight is left
	local u = (t * 0.42 * lerp(0.6, 1, w)) % 1
	local up = bump(0, 0.28, 0.42, 0.62, u) * w
	local s = sin(t * 23) * up
	q.hp = lerp(-22, 44, up) + s * 3
	q.hr = sin(t * 2.3) * 24 * w
	q.hy = sin(t * 1.7 + 1) * 30 * w
	q.jaw = 6 + 36 * up + 5 * max(0, sin(t * 3))
	q.frill = 0.15 + 0.85 * up
	q.lid = 0.15 + c.tight * 0.45 + 0.3 * up
	q.look = 0.5 * (1 - up)
	q.eye = 0.45 + 0.8 * up
	q.shake = up * 0.5
	local th = function(i, a) return V3(sin(t * 5.1 - i * 1.1) * a, sin(t * 6.3 - i * 0.9) * a * 0.7, cos(t * 4.4 - i) * a) * (w * (0.35 + up)) end
	local hy = lerp(1.7, 8.4, up)
	return { V3(sin(t * 1.7) * 2.2 * w, hy, -5.4 + 2.2 * up), V3(sin(t * 1.7 - 0.4) * 2 * w, hy - 0.5 - up, -2.9 + 1.6 * up), V3(0.4, hy * 0.45, 0.4) + th(1, 0.6), V3(3.6, -0.4, 2.4) + th(2, 0.9), V3(6.2, 0.9, -2.2) + th(3, 1), V3(3.4, 0.5, -6.2) + th(4, 1), V3(-2.8, -0.3, -6) + th(5, 1), V3(-6.4, 1.3, -1.6) + th(6, 1.1), V3(-3.8, 0.2, 3.4) + th(7, 1), V3(1.6, 2.4, 4) + th(8, 1), V3(5.2, 0.2, 5.6) + th(9, 1.1), V3(3.4, -0.8, 10) + th(10, 1.2), V3(-2.6, 0.7, 11.4) + th(11, 1.5), V3(-7, 0.3 + 2 * up, 9) + th(12, 2) }
end
function ANIM.calm(q, c)
	local t = c.t
	local b = sin(t * 0.8)
	q.hp, q.hr, q.hy = 1 + b * 1, 5, 4
	q.jaw = 1.5 + max(0, b) * 2
	q.lid = 0.52 + 0.1 * b
	q.frill = 0.08 + 0.06 * b
	q.look = 0.35
	q.eye = 0.6
	return humps({ V3(0.4, 1.05 + b * 0.05, -6), V3(0.3, 0.95 + b * 0.05, -3.4), V3(-0.6, 0.7 + b * 0.12, 0.4), V3(-0.4, -0.6, 3) }, t * 0.7, 0.8)
end
function ANIM.sink(q, c)
	local t = c.at
	local k = keys({ { 0.2, 0 }, { 1.5, 0.55, "in" }, { 3.8, 1 } }, t)
	local x, y, z = idleHead(c.t)
	q.look = 0
	q.hr = 38 * ss(0.3, 2, t)
	q.hp = lerp(18, -30, ss(0.2, 1.6, t))
	q.jaw = 5 + 20 * bump(0, 0.4, 1, 2.4, t)
	q.lid = ss(0.6, 2.6, t)
	q.frill = 0.4 * (1 - k)
	q.eye = 0.8 * (1 - ss(1, 3.4, t))
	return rear(x + 4 * k, lerp(y, -7, k), z + 1.5 * k, 2.6, c.t, 1 - 3.4 * k)
end
-- swimming: where the head has been, plus the wave that drives it
local function swim(q, c, depth)
	local t, v = c.t, c.speed
	q.jaw = 3 + 3 * max(0, sin(t * 1.3))
	q.frill = lerp(0.35, 0.02, ss(4, 18, v))
	q.hp = 1 + sin(c.wave) * 2
	q.hy = -cos(c.wave) * lerp(4, 9, ss(2, 14, v))
	q.hr = -math.deg(c.turn) * 0.22
	q.fin, q.finw = lerp(0.3, 0.9, ss(5, 20, v)), 2 + v * 0.12
	local trail = c.trail
	local out = {}
	for i = 0, N do
		local d = i * L
		local p, side = trail(d)
		local amp = lerp(0.35, 2.3, ss(0, 34, d)) * lerp(0.55, 1, ss(1, 12, v))
		local w = c.wave - d * 0.22
		local hump = (0.9 * sin(w * 0.5 - d * 0.05 + 1) + 0.25) * ss(6, 16, d) * (1 - 0.6 * ss(45, 61, d)) * lerp(1, 0.5, ss(8, 22, v)) * (depth < 2 and 1 or 0.35)
		out[i + 1] = p + side * (sin(w) * amp) + V3(0, -depth - 0.75 * ss(1, 6, d) + hump, 0)
	end
	return out
end
function ANIM.swim(q, c) return swim(q, c, c.depth or 0.15) end
function ANIM.dive(q, c)
	q.eye = 1
	return swim(q, c, c.depth or 7)
end
-- the way of a leap: up out of the deep, over, and down: a list of points one stud apart
local function arch(from, to, high)
	local out, d = {}, to - from
	local flat = V3(d.X, 0, d.Z)
	local rise = V3(flat.X, 4 * high, flat.Z).Unit -- how steep it leaves the water
	for i = 70, 1, -1 do -- before: it has been running along the bottom, and turned up
		local k = i / 70
		table.insert(out, from + V3(-rise.X * min(i, 9), -min(9, i * rise.Y), -rise.Z * min(i, 9)) - flat.Unit * max(0, i - 9) * 0.55 + V3(0, 0, max(0, i - 9) * 0.83 * k))
	end
	local prev, acc = from, 0
	table.insert(out, from)
	for i = 1, 200 do
		local u = i / 200
		local p = from + flat * u + V3(0, 4 * high * u * (1 - u) + d.Y * u, 0)
		acc += (p - prev).Magnitude
		if acc >= 1 then
			table.insert(out, p)
			acc -= 1
		end
		prev = p
	end
	for i = 1, 90 do table.insert(out, to + V3(rise.X * min(i, 9), -min(9, i * rise.Y), rise.Z * min(i, 9)) + V3(0, 0, max(0, i - 9))) end
	return out
end
function ANIM.leap(q, c)
	local w = c.way
	local d = 70 + c.at * c.pace -- how far its nose has come
	local out = {}
	for i = 0, N do
		local x = math.clamp(d - i * L * c.size, 1, #w - 1)
		local k = floor(x)
		out[i + 1] = c.loc(w[k]:Lerp(w[k + 1], x - k))
	end
	local u = math.clamp((d - 70) / max(1, #w - 160), 0, 1)
	q.jaw = 4 + 26 * bump(0.05, 0.3, 0.5, 0.85, u)
	q.frill = 1 - 0.8 * ss(0.6, 1, u)
	q.look, q.eye = 0, 1.3
	q.fin, q.finw = 1, 3
	return out
end
local LEN = { surface = 2.2, roar = 2.6, lunge = 1.7, hurt = 0.7 }
local FADE = { swim = 0.9, dive = 1.3, surface = 0.25, idle = 0.5, listen = 0.9, roar = 0.2, lunge = 0.12, hurt = 0.08, coil = 1.5, trapped = 0.6, calm = 1.6, sink = 0.3, leap = 0.02 }
local EYE, HOT, OUT = { 0.72, 1, 0.8 }, { 1, 0.62, 0.22 }, { 0.12, 0.2, 0.16 }

return function(rig, s, t, dt)
	dt = min(dt, 0.1)
	local mem, P = rig.mem, {}
	local size = rig.scale or 1
	local name, at = s.anim, s.animT
	if LEN[name] and at > LEN[name] then name = "idle" end
	if not ANIM[name] then name = "swim" end
	-- remember the way (world points, newest first), 0.9 studs apart
	local tr = mem.trail
	local pos = s.root.Position
	if not tr then
		tr = {}
		for i = 0, 80 do tr[i + 1] = pos - s.root.LookVector * (i * 0.9 * size) end
		mem.trail = tr
	elseif (pos - tr[1]).Magnitude > 30 * size then -- carried off by the story: start again
		for i = 0, 80 do tr[i + 1] = pos - s.root.LookVector * (i * 0.9 * size) end
	elseif (pos - tr[2]).Magnitude > 0.9 * size then
		table.insert(tr, 2, pos)
		if #tr > 90 then table.remove(tr) end
	end
	tr[1] = pos
	local inv = s.root:Inverse()
	local ti, tacc, tp = 1, 0, tr[1]
	local function trail(d) -- called with growing d
		d *= size
		while ti < #tr do
			local seg = (tr[ti + 1] - tr[ti]).Magnitude
			if tacc + seg >= d or ti == #tr - 1 then
				local k = seg > 1e-4 and (d - tacc) / seg or 0
				local a, b = tr[ti], tr[ti + 1]
				local w = a + (b - a) * k
				local dir = b - a
				dir = dir.Magnitude > 1e-4 and dir.Unit or -s.root.LookVector
				local l = inv * w / size
				local sd = (s.root - s.root.Position):Inverse() * V3(-dir.Z, 0, dir.X)
				return V3(l.X, 0, l.Z), sd
			end
			tacc += seg
			ti += 1
		end
		return V3(0, 0, d / size), V3(1, 0, 0)
	end
	local turn = B.motion(mem, s, dt)
	mem.wave = (mem.wave or 0) + dt * (1.1 + s.speed / size * 0.24)
	local function loc(p) return p and inv * p / size end
	local q = defaults()
	q.inward = 0
	local center = loc(s.aim) or V3(0, 0, 0)
	if name == "leap" then
		local a, b = s.attr("From"), s.attr("To")
		if not a or not b then name = "swim" elseif mem.wayA ~= a or mem.wayB ~= b or not mem.way then mem.wayA, mem.wayB, mem.way = a, b, arch(a, b, s.attr("High") or 15) end
	end
	local nodes = ANIM[name](q, { way = mem.way, pace = s.attr("Pace") or 36, size = size, loc = loc, t = t + s.seed, at = at, seed = s.seed, speed = s.speed / size, turn = turn, wave = mem.wave, trail = trail, depth = s.attr("Depth"), aim = loc(s.aim) or loc(s.lookAt) or V3(0, 3, -16),
		center = center, radius = s.attr("Radius") or 4.6, turns = s.attr("Turns") or 2.2, tight = math.clamp(s.attr("Tight") or 0, 0, 1) })
	if #nodes ~= N + 1 then nodes = lay(nodes) end
	-- from one shape to another: the points glide across, then the links are pulled back to their length
	if mem.shape ~= name then
		mem.shape, mem.nfrom, mem.nk = name, mem.nodes, 0
	end
	mem.nk = min(1, (mem.nk or 1) + dt / (FADE[name] or 0.5))
	if mem.nfrom and mem.nk < 1 then
		for i = 1, N + 1 do
			-- the head goes first, the tail hears of it later
			local k = ss(0, 1, math.clamp(mem.nk * 1.6 - (i - 1) / N * 0.6, 0, 1))
			nodes[i] = mem.nfrom[i]:Lerp(nodes[i], k)
		end
	end
	for i = 2, N + 1 do
		local d = nodes[i] - nodes[i - 1]
		nodes[i] = nodes[i - 1] + (d.Magnitude > 1e-3 and d.Unit or V3(0, 0, 1)) * L
	end
	mem.nodes = nodes
	B.mix(mem, name, q, (FADE[name] or 0.4) * 0.8, dt)
	-- frames, carried from the tail to the head so that the crest never flips
	local bones = rig.d.bones
	local up = UP
	local R0
	-- reared up, the crest runs down its back: the plane it faces in says which side that is
	local face = (nodes[1] - nodes[2]) * V3(1, 0, 1)
	local side = if face.Magnitude > 0.3 then face.Unit:Cross(UP) else nil
	if name == "swim" or name == "dive" or name == "leap" or q.inward > 0.5 then side = nil end
	for i = N, 1, -1 do
		local f = (nodes[i] - nodes[i + 1]).Unit
		local lvl = (1 - f.Y * f.Y) ^ 2
		if q.inward > 0.5 then -- coiled: crest outwards and up
			local o = nodes[i] - V3(center.X, nodes[i].Y, center.Z)
			up = up:Lerp((o.Magnitude > 0.1 and o.Unit or UP) * 0.8 + UP, 0.5)
		elseif side and i <= 10 then
			local ref = side:Cross(f)
			if ref.Magnitude > 0.2 then up = up:Lerp(ref.Unit, 0.45) end
		else
			up = up:Lerp(UP, (if up.Y > 0.05 then 0.35 else 0.004) * lvl) -- leaning back past the upright it keeps its own crest: righting it there turned the belly outwards
		end
		up = up - f * up:Dot(f)
		up = up.Magnitude > 1e-3 and up.Unit or V3(0, 0, 1)
		R0 = CFrame.lookAt(nodes[i], nodes[i] + f, up)
		if q.shake > 0 and i < 9 then R0 = R0 * A(0, 0, sin(t * 41 + i) * 0.03 * q.shake) end
		P["S" .. i] = CF(-bones["S" .. i].pos) * R0
	end
	-- the head: along the neck when it swims, level and watchful when it stands
	local neck = R0
	local f = neck.LookVector
	local flat = V3(f.X, 0, f.Z)
	local ly, lp, ok = B.gaze(s, nodes[1], s.lookAt, rad(100), rad(55), size)
	local lw = (s.lookAt and ok) and q.look or 0
	local gy, gp = B.spring(mem, "gy", ly * lw, 40, 9, dt), B.spring(mem, "gp", lp * lw, 40, 9, dt)
	local yaw0 = 0
	if name == "swim" or name == "dive" then yaw0 = math.atan2(-f.X, -f.Z) * (1 - lw * 0.7)
	elseif name == "coil" then
		local d = center - nodes[1]
		yaw0 = math.atan2(-d.X, -d.Z) * (1 - lw)
	end
	mem.yh = (mem.yh or yaw0) + (((yaw0 - (mem.yh or yaw0)) + pi) % (2 * pi) - pi) * min(1, dt * 9)
	local free = 1 - 0.7 * lw
	local head = A(0, mem.yh + gy + rad(q.hy) * free, 0) * A(rad(q.hp) * (1 - 0.5 * lw) + gp, 0, rad(q.hr))
	if name == "leap" then head, mem.yh = B.rotOf(neck) * A(rad(6), 0, 0), math.atan2(-f.X, -f.Z) end -- nose along the way it is going
	P.Head = CF(-bones.Head.pos) * CF(nodes[1]) * head
	-- the first lengths of neck lean into the turn of the head
	for i = 1, 2 do
		local b = "S" .. i
		local w = P[b]
		local want = CF(w.Position) * B.rotOf(head)
		P[b] = CF(w.Position) * B.rotOf(w):Lerp(B.rotOf(want), i == 1 and 0.4 or 0.15)
	end
	P.Jaw = A(-rad(max(0, q.jaw)), 0, 0)
	local lid = math.clamp(max(q.lid, B.blink(t, s.seed, 5.5)), 0, 1)
	local ex = math.clamp(ly * lw - gy, -0.4, 0.4)
	for _, n in { "R", "L" } do
		local sx = n == "R" and 1 or -1
		local axis = V3(-cos(1.05), 0, -sin(1.05) * sx) -- hinge across the eye
		P["Lid" .. n] = CFrame.fromAxisAngle(V3(cos(1.05), 0, sin(1.05) * sx), -rad(78 * lid))
		P["Eye" .. n] = A(0, ex * 0.6, 0) + axis * 0
		local fr, fv = B.spring(mem, "fr", q.frill, 130, 9, dt)
		P["Frill" .. n] = A(0, rad(lerp(48, -26, math.clamp(fr, -0.2, 1.25))) * -sx * -1, 0) * A(0, 0, rad(fv * 2) * sx)
		local bw, bv = B.spring(mem, "wh" .. n, V3(rad(q.hy) + gy + turn * 0.4, rad(q.hp) + gp + f.Y, 0), 30, 4, dt)
		local back = math.clamp(s.speed / size * 0.03, 0, 0.6)
		P["Whisk" .. n] = A(math.clamp(-bv.Y * 0.18, -0.6, 0.6) + sin(t * 1.4 + sx) * 0.12, math.clamp(-bv.X * 0.2, -0.7, 0.7) + sin(t * 1.1 + sx * 2) * 0.14 - back * sx, 0)
		P["Whisk2" .. n] = A(math.clamp(-bv.Y * 0.3, -0.8, 0.8) + sin(t * 1.4 + sx - 1) * 0.2, math.clamp(-bv.X * 0.3, -0.9, 0.9) + sin(t * 1.1 + sx * 2 - 1) * 0.22 - back * 0.6 * sx, 0)
		local fl = sin(t * q.finw + (n == "R" and 0 or 0.7))
		P["Fin" .. n] = A(rad(8 * fl), rad(-34 * q.fin) * sx, rad((14 * fl - 12) * sx))
	end
	local bl, bv = B.spring(mem, "beard", V3(q.hp + math.deg(gp), 0, q.hr), 40, 5, dt)
	P.Beard = A(rad(math.clamp(-bl.X - bv.X * 0.1 + min(50, s.speed * 2.4), -70, 80)), 0, rad(math.clamp(-bl.Z - bv.Z * 0.1, -50, 50)))
	for _, n in { 4, 8 } do P["Weed" .. n] = A(rad(sin(t * 1.3 + n) * 9), 0, rad(sin(t * 0.9 + n) * 8)) end
	B.apply(rig, P)
	local col = EYE
	local e = s.attr("EyeColor")
	if type(e) == "string" then
		local h = Color3.fromHex(e)
		col = { h.R, h.G, h.B }
	elseif s.mood == "angry" then col = HOT end
	local g = math.clamp(q.eye * (0.93 + 0.07 * sin(t * 2.7)), 0, 1.3)
	local k = min(1, g)
	B.setGlow(rig, "eye", Color3.new(min(1, lerp(OUT[1], col[1], k) + max(0, g - 1) * 0.3), min(1, lerp(OUT[2], col[2], k)), min(1, lerp(OUT[3], col[3], k) + max(0, g - 1) * 0.3)))
end
