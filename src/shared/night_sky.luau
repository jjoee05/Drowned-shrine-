--!nonstrict
-- THE UNICORN'S NIGHT: the sums (pure, loads in Lune). Owner: nights.
-- You ride her on a road of light that you draw yourself. Holding draws it, and costs light; going down makes you quick, going up costs it; letting go is a leap; stars give light back.
-- A way through the sky made new every night. The rider's own machine runs `step`; the server only gets told.
--   Sky.course(seed, start CFrame) → lay { n, pts, stars, clouds, sets, sea (height), total, moon }     Sky.at(lay, s) → CFrame (−Z = onward)      Sky.world(lay, s, x, y) → Vector3
--   Sky.new() → st      Sky.step(st, lay, { x, y, hold }, w, dt, out)  out gets { what, ... }      Sky.wand(p) → w      Sky.pilot(st, lay) → input
-- What it asks of you: RINGS of light stand in the sky, wide at first, then narrower, then narrow and out to the side. Through one: quick, and lit. Through its middle: quicker. THE DARK comes up behind and never
-- stops; if it reaches you, you are back at the last ring you went through, a second later. st.dark = where it is, lay.rings = { { s, x, y, r, step, i } }.
-- s = studs along the way, x = to the right of it, y = above it. s, x, y are where her feet are.
local Sky = {}
local V3, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, min, max, abs, floor, pi = math.sin, math.cos, math.min, math.max, math.abs, math.floor, math.pi
local function clamp(x, a, b) return max(a, min(b, x)) end
local function ss(a, b, x)
	local t = clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end
Sky.ss = ss
Sky.DS, Sky.TOTAL = 10, 4700
Sky.WIDE, Sky.HIGH, Sky.DIP = 42, 40, 24 -- how far from the middle of the way she may go; the clouds lie DIP below it
Sky.LEAVE, Sky.LEVEL, Sky.LAST = 130, 600, 4060 -- off the ground; out above the clouds; up to the moon
Sky.SET = 430
Sky.EYE = 9.9 -- the rider sees over her head: a ring is where his eyes are, not her feet
Sky.HALF = 70 -- half a whale
local function dice(seed)
	local s = seed % 2147483647
	if s < 1 then s += 2147483646 end
	for _ = 1, 3 do s = s * 48271 % 2147483647 end
	return function(a, b)
		s = s * 48271 % 2147483647
		local u = s / 2147483647
		return if a then a + (b - a) * u else u
	end
end
Sky.dice = dice
local function shuffle(r, l)
	for i = #l, 2, -1 do
		local j = floor(r(1, i + 0.999))
		l[i], l[j] = l[j], l[i]
	end
	return l
end
-- first she runs: once round the pool on the grass, over three fallen trees. pool = CFrame in the middle of the water, −Z = the way she will leave. → flat points every DS studs, up to where the way into the sky begins
Sky.JOIN = 60
Sky.LOGS = { 0.24, 0.5, 0.73 } -- where they lie, as a part of the run
function Sky.loop(pool)
	local P = { { 0, 101 }, { 1, 87 }, { 8, 65 }, { 23, 45 }, { 40, 23 }, { 46, -2 }, { 40, -26 }, { 17, -40 }, { -16, -40 }, { -40, -25 }, { -47, 0 }, { -41, 25 }, { -25, 41 }, { -7, 41 }, { 0, 27 }, { 0, 10 } }
	local out, last, left = {}, nil, 0
	for i = 2, #P - 2 do
		local a, p, q, d = P[i - 1], P[i], P[i + 1], P[i + 2]
		for j = 0, 39 do
			local u = j / 40
			local function f(k) return p[k] + 0.5 * u * (q[k] - a[k] + u * (2 * a[k] - 5 * p[k] + 4 * q[k] - d[k] + u * (3 * (p[k] - q[k]) + d[k] - a[k]))) end
			local at = (pool * CF(f(1), 0, f(2) + 4)).Position
			if not last then table.insert(out, at) else
				left += (at - last).Magnitude
				if left >= Sky.DS then
					left -= Sky.DS
					table.insert(out, at)
				end
			end
			last = at
		end
	end
	return out
end
function Sky.at(lay, s)
	local k = clamp((s - lay.first) / Sky.DS, 0, lay.n - 1.001)
	local i = floor(k)
	return lay.pts[i + 1]:Lerp(lay.pts[i + 2], k - i)
end
function Sky.world(lay, s, x, y) return (Sky.at(lay, s) * CF(x, 0, 0)).Position + V3(0, y, 0) end
function Sky.course(seed, start, opts)
	local r = dice(seed)
	local lay = { seed = seed, pts = {}, stars = {}, clouds = {}, sets = {}, total = Sky.TOTAL, n = 0, first = 0, logs = {} }
	-- the way itself
	local a1, a2, p1, p2 = r(0.28, 0.5) * (if r() < 0.5 then -1 else 1), r(0.12, 0.25), r(0, 6), r(0, 6)
	local u1, u2 = r(0.03, 0.07), r(0, 6)
	local pos = start.Position
	local base = start.Rotation
	for i = 0, floor(Sky.TOTAL / Sky.DS) do
		local s = i * Sky.DS
		local free = ss(240, 700, s) * (1 - ss(Sky.LAST - 500, Sky.LAST + 100, s))
		local a = free * (a1 * sin(s / 330 + p1) + a2 * sin(s / 150 + p2))
		local g = 0.5 * ss(Sky.LEAVE - 40, Sky.LEAVE + 90, s) * (1 - ss(Sky.LEVEL - 170, Sky.LEVEL, s)) + free * u1 * sin(s / 110 + u2) + 0.5 * ss(Sky.LAST - 60, Sky.LAST + 240, s)
		local cf = base * ANG(0, -a, 0) * ANG(g, 0, 0)
		if opts and opts.water and s <= Sky.LEAVE - 40 then pos = V3(pos.X, start.Position.Y + (opts.water - start.Position.Y) * ss(42, 72, s), pos.Z) end -- down to the pool and across it
		lay.pts[i + 1] = cf + pos
		pos += cf.LookVector * Sky.DS
	end
	lay.sea = lay.pts[floor(Sky.LEVEL / Sky.DS) + 1].Position.Y - Sky.DIP
	lay.moon = lay.pts[#lay.pts]
	lay.up = lay.pts[1] -- which way the whole of it faces
	local run = opts and opts.run
	if run and #run > 6 then -- the run on the grass takes the place of the first steps
		local j = floor(Sky.JOIN / Sky.DS) + 1
		local all = {}
		for i, p in run do
			local k = ss(#run - 5, #run, i)
			all[i] = V3(p.X, p.Y + (lay.pts[j].Position.Y - p.Y) * k, p.Z)
		end
		local pts = {}
		for i, p in all do
			local q = all[i + 1] or lay.pts[j].Position
			local o = all[i - 1] or p
			local d = q - o
			pts[i] = CFrame.lookAt(p, p + (if d.Magnitude > 0.5 then d else base.LookVector))
		end
		for i = j, #lay.pts do table.insert(pts, lay.pts[i]) end
		lay.pts, lay.first = pts, Sky.JOIN - #run * Sky.DS
		for i, u in Sky.LOGS do
			local s = floor(lay.first + u * #run * Sky.DS)
			lay.logs[i] = { s = s, i = i }
			for k = -3, 3 do table.insert(lay.stars, { s = s + k * 8, x = 0, y = 5 + 7 * cos(k / 3 * 1.35), line = -i }) end -- over it, that way
		end
	end
	lay.n = #lay.pts
	lay.easy, lay.red = opts and opts.easy or nil, opts and opts.red or nil
	-- three wonders of four, in another order every night
	local names = shuffle(r, { "whale", "storm", "curtain", "comets" })
	for i, at in { 930, 1960, 3010 } do
		local set = { kind = names[i], s0 = at, s1 = at + Sky.SET, i = i, list = {} }
		if set.kind == "storm" then
			local lane = 0
			for k = 0, 7 do
				local s = at + 50 + k * 48
				lane = clamp(lane + (if r() < 0.5 then -1 else 1) * r(9, 15), -20, 20)
				for c = -2, 2 do
					local x = c * 14 + r(-3, 3)
					if abs(x - lane) > 9 then table.insert(set.list, { s = s + r(-5, 5), x = x }) end
				end
				table.insert(lay.stars, { s = s, x = lane, y = 4 + r(-2, 2), big = k % 3 == 2 })
			end
		elseif set.kind == "curtain" then
			for k = 0, 6 do
				local x = (if k % 2 == 0 then 1 else -1) * r(8, 19)
				local g = { s = at + 40 + k * 58, x = x, y = r(0, 9), w = 11 }
				table.insert(set.list, g)
				for j = -1, 1 do table.insert(lay.stars, { s = g.s + j * 13, x = x, y = g.y + 5 }) end
			end
		elseif set.kind == "comets" then
			for k = 0, 8 do table.insert(set.list, { s = at + 50 + k * 44, x = r(-20, 20), y = r(2, 16), side = if r() < 0.5 then -1 else 1 }) end
		elseif set.kind == "whale" then
			for k = 0, 9 do table.insert(lay.stars, { s = at + 300 + k * 11, x = sin(k) * 3, y = 14 + 26 * sin(k / 9 * pi), big = k == 5 }) end
		end
		lay.sets[i] = set
	end
	-- lines of stars: follow one and it teaches you the sky
	local shapes = shuffle(r, { "swoop", "leap", "weave", "swoop", "coil", "leap", "weave", "swoop" })
	local s, i = 70, 0
	while s < Sky.TOTAL - 190 do
		local set = nil
		for _, q in lay.sets do if s + 110 > q.s0 and s < q.s1 then set = q end end
		if set then
			s = set.s1 + 30
			continue
		end
		i += 1
		local how = if s < 300 then "swoop" else shapes[(i - 1) % #shapes + 1]
		local n = floor(r(9, 13))
		local x0, dx, h0 = r(-15, 15), r(-9, 9), r(3, 8)
		if s < 300 then x0, dx = 0, r(-3, 3) end
		local side = if r() < 0.5 then -1 else 1
		for k = 0, n - 1 do
			local u = k / (n - 1)
			local x, y = x0 + dx * u, h0
			if how == "swoop" then y = h0 + 5 - (if s < 300 then 5 else 15) * sin(u * pi) + 6 * u
			elseif how == "leap" then y = h0 + 17 * sin(u * pi)
			elseif how == "weave" then x = x0 + side * 13 * sin(u * 2 * pi) y = h0 + 3 * sin(u * 4)
			else x, y = x0 + 9 * sin(u * 3 * pi), h0 + 8 + 9 * -cos(u * 3 * pi) end
			table.insert(lay.stars, { s = s + k * 11, x = clamp(x, -30, 30), y = clamp(y, -13, 34), big = k == n - 1 and i % 2 == 0, line = i })
		end
		local len = n * 11
		if s > 420 and s < Sky.LAST + 100 then -- weather, beside the line and never on it
			for _ = 1, if opts and opts.easy then 1 else 2 do
				local cs = s + r(0, len + 30)
				table.insert(lay.clouds, { s = cs, x = clamp(x0 + dx * 0.5 + (if r() < 0.5 then -1 else 1) * r(24, 34), -40, 40), y = r(-4, 14), r = r(8, 12) })
			end
		end
		s += len + r(26, 46)
	end
	for k = 0, 15 do -- the last of them stand round the way in
		local a = k * 0.7
		table.insert(lay.stars, { s = Sky.TOTAL - 330 + k * 14, x = 9 * cos(a), y = 6 + 8 * sin(a) })
	end
	-- the rings: at the end of every line of stars, so the stars show you the way to it; and each a bit harder to be in the middle of
	lay.rings = {}
	local lines, hi = {}, 0
	for _, q in lay.stars do
		if q.line and q.line > 0 and (not lines[q.line] or q.s > lines[q.line].s) then
			lines[q.line] = q
			hi = max(hi, q.line)
		end
	end
	for i = 1, hi do
		local q = lines[i]
		if q and q.s > Sky.LEAVE + 40 and q.s < Sky.TOTAL - 380 then
			local step = if q.s < 1400 then 1 elseif q.s < 2900 then 2 else 3
			local off = ({ 0, 7, 12 })[step] * (if opts and opts.easy then 0.6 else 1)
			local a = r(0, 2 * pi)
			table.insert(lay.rings, { s = q.s + 24, x = clamp(q.x + cos(a) * off, -28, 28), y = clamp(q.y + 5 + sin(a) * off * 0.7, -2, 34), r = ({ 11, 9, 7.2 })[step] * (if opts and opts.red then 0.88 else 1) * (if opts and opts.easy then 1.2 else 1), step = step })
		end
	end
	table.insert(lay.rings, { s = Sky.TOTAL - 70, x = 0, y = 12, r = 9, step = 3, last = true }) -- and the last stands in front of the moon
	table.sort(lay.rings, function(a, b) return a.s < b.s end)
	for k, q in lay.rings do q.i = k end
	table.sort(lay.stars, function(a, b) return a.s < b.s end)
	for k, q in lay.stars do q.i = k end
	return lay
end
-- ── the wand you made ──
function Sky.wand(p)
	return {
		color = p.color,
		cost = 0.088 - 0.034 * p.force - (if p.trick == "burn" then 0.008 else 0), -- light a second of road costs
		give = 0.03 + (if p.trick == "deep" then 0.008 else 0),
		reach = 7.5 + (if p.wide > 0 then 3.5 else 0) + 2.5 * p.force, -- stars come to you from this far
		turn = 30 + (if p.neat then 7 else 0),
		v = 50 + 7 * p.force,
		leap = 13 + (if p.trick == "jump" then 6 else 0),
		float = if p.trick == "light" then 0.75 else 1, -- how hard the ground pulls
		calm = if p.trick == "shake" then 0.5 else 1, -- what a storm cloud costs
	}
end
-- ── the whale: where it is when you are at s ──
function Sky.whale(set, s)
	local u = clamp((s - set.s0) / Sky.SET, 0, 1)
	local c = s + 175 - 350 * u -- its middle: it lets you come past
	local up = -58 + 59 * ss(0.05, 0.4, u) * (1 - ss(0.8, 1, u))
	return c, up, u
end
function Sky.back(set, s, x) -- how high its back is under you, or nil
	local c, up = Sky.whale(set, s)
	local q = (s - c) / Sky.HALF
	if abs(q) >= 1 or abs(x) > 11 then return nil end
	return up + 15 * math.sqrt(1 - q * q) * (1 - (x / 15) ^ 2 * 0.5), q
end
function Sky.new(lay)
	return { s = if lay then lay.first else 0, x = 0, y = 0, vx = 0, vy = 0, v = 30, L = 0.75, hold = false, on = true, next = 1, got = {}, n = 0, chain = 0, chainT = 0, comet = 0, dunk = 0, stun = 0, cl = {}, spent = {}, ring = 1, rings = 0, fine = 0, row = 0, best = 0, caught = 0, back = nil, safe = 0, dark = nil }
end
function Sky.step(st, lay, input, w, dt, out)
	if st.done then return end
	local t0 = st.s
	local hold = input.hold and st.L > 0 and st.stun <= 0
	st.stun = max(0, st.stun - dt)
	st.comet = max(0, st.comet - dt)
	local sx, sy = clamp(input.x or 0, -1, 1), clamp(input.y or 0, -1, 1)
	local free = st.comet > 0 or input.friend -- somebody else's road costs nothing
	local ground = st.s < Sky.LEAVE and st.y <= 0.05
	if hold and not st.hold then -- caught her
		if st.vy < -13 then
			local k = min(1, (-st.vy - 13) / 28)
			st.v = min(98, st.v + 7 + 20 * k)
			table.insert(out, { "swoop", k })
		end
		table.insert(out, { "road" })
	elseif st.hold and not hold then
		if st.L <= 0 then table.insert(out, { "dark" }) else
			st.vy = max(st.vy, 0) + w.leap * (0.8 + 0.4 * sy)
			table.insert(out, { "leap" })
		end
	end
	st.hold = hold
	local grip = if hold then 5.5 else 2.2
	st.vx += (sx * w.turn - st.vx) * min(1, dt * grip)
	if hold then
		if not free then st.L = max(0, st.L - w.cost * dt) end
		st.vy += (sy * 27 - st.vy) * min(1, dt * 6)
		local top = w.v + (if st.comet > 0 then 42 elseif input.friend then 9 else 0) + min(10, st.chain * 0.5)
		st.v += (top - st.v) * min(1, dt * (if st.v > top then 0.22 else 0.8))
	else
		st.vy -= 40 * w.float * dt
		st.v += max(0, -st.vy) * 0.42 * dt - 1.5 * dt
	end
	st.v -= max(0, st.vy) * 0.3 * dt
	st.v = clamp(st.v, 24, 100)
	st.x += st.vx * dt
	st.y += st.vy * dt
	st.s += st.v * dt
	-- the edges are soft
	if abs(st.x) > Sky.WIDE - 8 then st.vx -= (abs(st.x) - Sky.WIDE + 8) * 5 * dt * (if st.x > 0 then 1 else -1) st.x = clamp(st.x, -Sky.WIDE, Sky.WIDE) end
	if st.y > Sky.HIGH - 8 then st.vy -= (st.y - Sky.HIGH + 8) * 12 * dt st.y = min(st.y, Sky.HIGH) end
	-- what is under her: the ground, a whale, the clouds
	st.on = hold
	for k, q in lay.logs do
		if q.s > t0 and q.s <= st.s and st.y < 2.6 and not st.spent[-k] then -- into it instead of over it
			st.spent[-k] = true
			st.v, st.vy, st.y, st.chain = st.v * 0.55, 15, 2.7, 0
			table.insert(out, { "trip", k })
		end
	end
	if st.s < Sky.LEAVE and st.y < 0 then st.y, st.vy, st.on = 0, max(0, st.vy), true
	elseif st.s >= Sky.LEAVE and st.s < Sky.LEVEL and st.y < -12 then st.y, st.vy = -12, max(st.vy, 24) table.insert(out, { "lift" }) end
	for _, set in lay.sets do
		if st.s >= set.s0 and st.s < set.s1 then
			if set.kind == "whale" then
				local h, q = Sky.back(set, st.s, st.x)
				if h and st.y <= h and st.y > h - 14 then
					if not st.back then table.insert(out, { "back", set.i }) end
					st.back = true
					st.y, st.on = h, true
					st.vy = max(st.vy, 0)
					st.v = max(st.v, w.v + 4)
					if q > 0.5 and q < 0.74 and abs(st.x) < 8 and not st.spent[set.i] then
						st.spent[set.i] = true
						st.vy, st.L = 50, min(1, st.L + 0.3)
						table.insert(out, { "blow", set.i })
					end
				else st.back = nil end
			else
				for k, q in set.list do
					local id = set.i * 100 + k
					if q.s > t0 and q.s <= st.s and not st.spent[id] then
						local dx, dy = st.x - q.x, st.y + 4 - (q.y or 0)
						if set.kind == "storm" then
							if abs(dx) < 6 then
								st.spent[id] = true
								st.L, st.v, st.stun, st.chain = max(0, st.L - 0.16 * w.calm), st.v * 0.72, 0.45 * w.calm, 0
								table.insert(out, { "zap", set.i, k })
							elseif abs(dx) < 12 then table.insert(out, { "near" }) end
						elseif set.kind == "curtain" and abs(dx) < q.w and abs(dy) < 17 then
							st.spent[id] = true
							st.v, st.L = min(98, st.v + 13), min(1, st.L + 0.1)
							table.insert(out, { "curtain", set.i, k })
						elseif set.kind == "comets" and dx * dx + dy * dy < 12 * 12 then
							st.spent[id] = true
							st.comet, st.L = 2.6, min(1, st.L + 0.12)
							st.v = max(st.v, 82)
							table.insert(out, { "comet", set.i, k })
						end
					end
				end
			end
		end
	end
	if st.s > Sky.LEVEL and st.s < Sky.LAST + 60 then
		local h = lay.sea - Sky.at(lay, st.s).Position.Y
		if st.y < h then -- into the clouds, and out again
			st.y, st.vy = h, 36
			st.v = max(30, st.v * 0.8)
			st.dunk += 1
			if st.L <= 0 then st.dry = (st.dry or 0) + 1 else st.dry = 0 end
			st.chain = 0
			table.insert(out, { "dunk", st.dry })
			if st.dry >= 4 then -- no light, and no road: the dark has only to pick you up
				st.dark, st.dry = st.s + 1, 0
			end
			if not st.fell then st.L = max(st.L, 0.2) end
		end
	elseif st.s >= Sky.LAST + 60 and st.y < -14 then st.y, st.vy = -14, max(24, st.vy) table.insert(out, { "lift" }) end
	for k, q in lay.clouds do
		if not st.cl[k] and abs(q.s - st.s) < q.r then
			local a, b, c = st.x - q.x, (st.y + 4 - q.y) * 1.5, q.s - st.s
			if a * a + b * b + c * c < q.r * q.r then
				st.cl[k] = true
				st.L, st.v, st.chain = max(0, st.L - 0.12 * w.calm), st.v * 0.78, 0
				table.insert(out, { "cloud", k })
			end
		end
	end
	-- the rings
	while lay.rings[st.ring] and lay.rings[st.ring].s <= st.s do
		local q = lay.rings[st.ring]
		local far = math.sqrt((st.x - q.x) ^ 2 + (st.y + Sky.EYE - q.y) ^ 2)
		if far < q.r + 1.2 then
			local fine = far < q.r * 0.45
			st.rings += 1
			st.row += 1
			st.best = max(st.best, st.row)
			if fine then st.fine += 1 end
			st.v = min(100, st.v + (if fine then 14 else 8) + min(6, st.row * 0.75))
			st.L = min(1, st.L + (if fine then 0.3 else 0.18))
			st.safe = q.i
			if st.dark then st.dark -= if fine then 34 else 16 end
			table.insert(out, { "ring", st.ring, fine, st.row })
		else
			st.row = 0
			table.insert(out, { "miss", st.ring })
		end
		st.ring += 1
	end
	-- the dark: it wakes when you are out over the clouds
	if not st.dark and st.s > Sky.LEVEL + 40 then
		st.dark = st.s - 210
		table.insert(out, { "wakes" })
	end
	if st.dark then
		local step = if st.s < 1700 then 1 elseif st.s < 3200 then 2 else 3
		local v = ({ 53, 60, 66 })[step] * (1 - 0.06 * min(5, max(0, st.caught - 1))) * (if lay.easy then 0.88 elseif lay.red then 1.09 else 1)
		st.dark = max(st.dark + v * dt, st.s - 260)
		if st.dark > st.s - 5 and st.s < Sky.TOTAL - 90 then -- it has you. A breath, and you are at the last ring you went through
			st.caught += 1
			local q = lay.rings[st.safe] or { s = Sky.LEVEL + 60, x = 0, y = 14 }
			st.s, st.x, st.y, st.vx, st.vy, st.v, st.L = max(q.s, Sky.LEVEL + 60), q.x, q.y - Sky.EYE, 0, 6, 56, max(st.L, 0.8)
			st.dark, st.row, st.chain, st.stun, st.back = st.s - 190, 0, 0, 0, nil
			for k, q2 in lay.rings do if q2.s > st.s then st.ring = k break end end
			st.next = 1
			table.insert(out, { "caught", st.caught })
			return
		end
	end
	-- stars
	st.chainT -= dt
	if st.chainT < 0 then st.chain = 0 end
	while lay.stars[st.next] and lay.stars[st.next].s < st.s - 12 do st.next += 1 end
	local k = st.next
	local reach = w.reach + (if st.comet > 0 then 12 else 0)
	while lay.stars[k] and lay.stars[k].s < st.s + 5 do
		local q = lay.stars[k]
		if not st.got[k] then
			local a, b = st.x - q.x, st.y + 5 - q.y
			if a * a + b * b < reach * reach then
				st.got[k] = true
				st.n += 1
				st.chain += 1
				st.chainT = 1.7
				st.L = min(1, st.L + w.give * (if q.big then 5 else 1))
				table.insert(out, { "star", k, st.chain, q.big })
			end
		end
		k += 1
	end
	if st.s >= lay.total - 12 then
		st.done = true
		table.insert(out, { "moon" })
	end
end
-- ── somebody who can already do it (tests, and the hand on the reins when nobody steers) ──
function Sky.pilot(st, lay, sloppy)
	local look = st.s + st.v * 0.5
	local tx, ty = 0, 4
	for k = st.next, #lay.stars do
		local q = lay.stars[k]
		if q.s > look then tx, ty = q.x, q.y - 5 break end
	end
	do -- the ring comes first
		local q = lay.rings[st.ring]
		if q and q.s - st.s < 120 then tx, ty = q.x, q.y - Sky.EYE end
	end
	for _, set in lay.sets do
		if st.s > set.s0 - 40 and st.s < set.s1 then
			if set.kind == "whale" then
				local h = Sky.back(set, st.s, 0)
				tx = 0
				if h and h > -20 then ty = h - 2 end
			elseif set.kind == "comets" then for _, q in set.list do if q.s > look then tx, ty = q.x, q.y - 4 break end end end
		end
	end
	for k, q in lay.clouds do if not st.cl[k] and q.s > st.s and q.s < st.s + 70 and abs(q.x - st.x) < q.r + 4 then tx = q.x + (if st.x > q.x then 1 else -1) * (q.r + 7) end end
	for _, q in lay.logs do if q.s > st.s and q.s < st.s + 34 then ty = max(ty, 7) end end
	local dy = ty - st.y
	local hold = dy > -9 or st.vy < -26 or st.y < -8
	return { x = clamp((tx - st.x) / 9, -1, 1) * (sloppy or 1), y = clamp(dy / 7, -1, 1) * (sloppy or 1), hold = hold }
end
return Sky
