--!nonstrict
-- THE RIDE of the first night: the sums (pure, loads in Lune). Owner: nights.
-- A road down a mountain made of pieces, a new one every night, and a log that slides down it. The rider's own machine runs `step` (so that it answers at once), the server runs the same for anybody who has
-- gone quiet, and the ground you see (art/models/night_run.mjs) is shaped by the same lines: change `prof` or `bank` there too.
--   Ride.layout(seed, players) → { pieces, things, stump, total, stop }      Ride.at(lay, s, x) → ground point, forward, right (flat), slope      Ride.new() → st      Ride.step(st, lay, steer, dt, out)
-- s = studs along the road, x = studs to the right of its middle, y = height of the ground side of the log.
local Ride = {}
local V3 = Vector3.new
local L, D = 120, 7.5 -- a piece is this long and comes down this much
Ride.L, Ride.D = L, D
Ride.R, Ride.FRONT, Ride.EDGE = 2.4, 11, 21 -- the log: radius, how far its nose is from its middle, how far up the bank it can get
Ride.G = 60
Ride.TURN = 0.49 -- radians in a bent piece
Ride.LENGTHS = 5
-- hw half width, h height you must clear, hp blows, hurts, r = how big it looks
Ride.KIND = {
	rock = { hw = 3.1, h = 7, hp = 2, hurts = true }, trunk = { hw = 99, h = 2.5, hp = 2, hurts = true }, pine = { hw = 1.3, h = 60, hp = 1, hurts = true },
	hurdle = { hw = 4.4, h = 3, hp = 1 }, barrel = { hw = 1.6, h = 3, hp = 1 }, sack = { hw = 1.8, h = 3, hp = 1 }, crate = { hw = 1.7, h = 3, hp = 1 }, door = { hw = 99, h = 99, hp = 1 },
	acorn = { hw = 2.6, h = 0, hp = 0 }, sheep = { hw = 2.6, h = 5, hp = 0 }, -- a sheep cannot be hurt. It gets on
}
local function clamp(x, a, b) return math.max(a, math.min(b, x)) end
local function ss(a, b, x)
	local t = clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end
Ride.ss = ss
local PI = math.pi
-- how the road goes down inside one piece, u = 0..1. Every kind begins and ends on the same slope, so they join anywhere
Ride.DROP = { wave = D, dip = D + 12, gap = D + 12, barn = D, last = D }
Ride.LIP, Ride.FAR, Ride.DEEP = 0.43, 0.68, 66
function Ride.prof(kind, u)
	local y = -D * u
	if kind == "wave" then return y + 2.3 * math.sin(PI * u) ^ 2 end
	if kind == "dip" then return y - 12 * ss(0.22, 0.78, u) end
	if kind == "gap" then
		if u < Ride.LIP then
			local k = math.max(0, (u - 0.2) / (Ride.LIP - 0.2))
			return y + 4 * k * k
		end
		return if u < Ride.FAR then y - Ride.DEEP else y - 12
	end
	if kind == "last" then
		local k = math.max(0, (u - 0.62) / 0.38)
		return y + 7 * k * k
	end
	return y
end
function Ride.bank(x) return 16 * (1 - math.exp(-(x / 30) ^ 2)) end
-- ── dice of our own: the same road on every machine ──
local function dice(seed)
	local s = seed % 2147483647
	if s < 1 then s += 2147483646 end
	for _ = 1, 3 do s = s * 48271 % 2147483647 end
	local function r(a, b)
		s = s * 48271 % 2147483647
		local u = s / 2147483647
		return if a then a + (b - a) * u else u
	end
	return r
end
Ride.dice = dice
local function heading(p, u) return p.a + p.th * u end
local function mid(p, u) -- the middle of the road, flat
	local n = L * u
	if math.abs(p.th) < 1e-6 then return p.x + math.sin(p.a) * n, p.z - math.cos(p.a) * n end
	local R = L / p.th
	local a = p.a + p.th * u
	return p.x + R * (math.cos(p.a) - math.cos(a)), p.z + R * (math.sin(p.a) - math.sin(a))
end
function Ride.pieceAt(lay, s) return lay.pieces[clamp(math.floor(s / L) + 1, 1, #lay.pieces)] end
function Ride.at(lay, s, x)
	local p = Ride.pieceAt(lay, s)
	local u = (s - p.s) / L
	local mx, mz = mid(p, u)
	local a = heading(p, clamp(u, 0, 1))
	local fx, fz = math.sin(a), -math.cos(a)
	x = x or 0
	return V3(mx - fz * x, p.y + Ride.prof(p.kind, clamp(u, 0, 1)) + Ride.bank(x), mz + fx * x), V3(fx, 0, fz), V3(-fz, 0, fx), a
end
function Ride.ground(lay, s, x)
	local p = Ride.pieceAt(lay, s)
	return p.y + Ride.prof(p.kind, clamp((s - p.s) / L, 0, 1)) + Ride.bank(x)
end
-- the flat frame a piece is built in: forward = -Z, right = +X
function Ride.frame(p) return CFrame.new(p.x, p.y, p.z) * CFrame.Angles(0, -p.a, 0) end

-- ── tonight's road ──
-- origin = where it starts (Vector3), a0 = the way it starts (radians: 0 = -Z, clockwise)
function Ride.layout(seed, players, origin, a0)
	local r = dice(seed)
	origin, a0 = origin or V3(0, 0, 0), a0 or 0
	local lay = { pieces = {}, things = {}, stump = {}, seed = seed, players = players or 1 }
	local N = 31
	local kinds, gap1, gap2, barn = {}, 6 + math.floor(r() * 2.99), 18 + math.floor(r() * 3.99), 12 + math.floor(r() * 3.99)
	for i = 1, N do kinds[i] = "wave" end
	kinds[gap1], kinds[gap2], kinds[barn], kinds[N] = "gap", "gap", "barn", "last"
	local dips = 0
	while dips < 7 do
		local i = 3 + math.floor(r() * (N - 5))
		if kinds[i] == "wave" and kinds[i - 1] ~= "dip" and kinds[i + 1] ~= "dip" and kinds[i + 1] ~= "gap" then
			kinds[i] = "dip"
			dips += 1
		end
	end
	local x, y, z, a, lastTurn = origin.X, origin.Y, origin.Z, a0, 0
	local themes = { "pine", "birch", "oak" }
	local t0 = math.floor(r() * 3)
	for i, kind in kinds do
		local th = 0
		if kind ~= "barn" and kind ~= "last" and i > 1 and i < N - 1 then
			local q = r()
			if q < 0.36 then th = -1 elseif q < 0.72 then th = 1 end
			if th == lastTurn and r() < 0.5 then th = -th end
			if a - a0 + th * Ride.TURN > 0.9 then th = -1 elseif a - a0 + th * Ride.TURN < -0.9 then th = 1 end
		end
		if i == N - 1 or i == N - 2 then th = if a - a0 > 0.2 then -1 elseif a - a0 < -0.2 then 1 else 0 end
		lastTurn = th
		local p = { i = i, kind = kind, turn = th, th = th * Ride.TURN, x = x, y = y, z = z, a = a, s = (i - 1) * L, theme = themes[(t0 + (i - 1) // 4) % 3 + 1] }
		lay.pieces[i] = p
		x, z = mid(p, 1)
		a = p.a + p.th
		y -= Ride.DROP[kind]
	end
	lay.total = N * L
	-- ── what lies in the way. Each piece plays one of these, more wickedly the further down you are ──
	local T = lay.things
	local function add(s, xx, kind, o)
		local t = { s = s, x = xx, kind = kind, h = 0 }
		for k, v in o or {} do t[k] = v end
		table.insert(T, t)
		return t
	end
	local function line(s0, s1, n, fn) for j = 0, n - 1 do local k = if n > 1 then j / (n - 1) else 0 local xx, h = fn(k) add(s0 + (s1 - s0) * k, xx, "acorn", { h = h or 0 }) end end
	local toys = { "barrel", "crate", "sack", "hurdle" }
	local PLAY = {}
	function PLAY.toys(s, m) -- nothing but joy: things that burst
		for j = 1, 5 do add(s + 16 + j * 17, (r() - 0.5) * 14, toys[1 + math.floor(r() * 3.99)]) end
		line(s + 24, s + 108, 7, function(k) return m * 7 * math.sin(k * 2 * PI) end)
	end
	function PLAY.slalom(s, m, hard)
		local n = if hard > 0.5 then 4 else 3
		for j = 1, n do
			local xx = m * (if j % 2 == 0 then 1 else -1) * r(4, 7)
			local at = s + 12 + j * 92 / n
			add(at, xx, if r() < 0.6 then "rock" else "pine")
			if hard > 0.6 then add(at + 2, xx + (if xx > 0 then 7 else -7), "rock") end
			line(at - 7, at + 7, 3, function() return -xx * 1.05 end)
		end
	end
	function PLAY.gates(s, m, hard) -- between the trees
		for j = 1, 2 do
			local c, w = m * (if j == 1 then 1 else -1) * r(4, 10), 9.5 - 2 * hard
			local at = s + 6 + j * 44
			add(at, c - w, "pine") add(at, c + w, "pine")
			if hard > 0.4 then add(at + 3, c - w * 2.1, "pine") add(at + 3, c + w * 2.1, "pine") end
			line(at - 14, at + 10, 4, function() return c end)
		end
	end
	function PLAY.trunk(s, m, hard) -- over it, or through it
		local at = s + r(52, 64)
		add(at, 0, "trunk", { falls = hard > 0.55 })
		line(at - 20, at + 24, 6, function(k) return m * 3, 7.5 * math.sin(k * PI) end)
		if hard > 0.7 then add(at + 44, m * 6, "rock") end
	end
	function PLAY.two(s, m, hard)
		add(s + 34, 0, "trunk", { falls = hard > 0.5 }) add(s + 98, 0, "trunk", { falls = hard > 0.5 })
		line(s + 22, s + 48, 4, function(k) return 0, 7 * math.sin(k * PI) end)
		line(s + 60, s + 78, 3, function() return m * 9 end)
	end
	function PLAY.wall(s, m) -- the middle is shut: up the side
		for j = -1, 1 do add(s + 62 + math.abs(j) * 3, j * 5.4, "rock") end
		line(s + 40, s + 88, 8, function(k) return m * (6 + 11 * math.sin(k * PI)) end)
	end
	local order, bag = { "slalom", "gates", "trunk", "toys", "wall", "two" }, {}
	local function draw()
		if #bag == 0 then
			bag = table.clone(order)
			for j = #bag, 2, -1 do
				local q = 1 + math.floor(r() * (j - 0.001))
				bag[j], bag[q] = bag[q], bag[j]
			end
		end
		return table.remove(bag)
	end
	for i, p in lay.pieces do
		local m, hard = if r() < 0.5 then -1 else 1, clamp((i - 3) / 22, 0, 1)
		if i == 1 then
			line(56, 112, 6, function(k) return m * 6 * math.sin(k * PI) end)
			add(84, 0, "barrel") add(100, m * 3, "crate")
		elseif i == 2 then PLAY.toys(p.s, m)
		elseif i == 3 then PLAY.slalom(p.s, m, 0)
		elseif i == 4 then PLAY.trunk(p.s, m, 0)
		elseif p.kind == "gap" then line(p.s + 44, p.s + 104, 9, function(k) return 0, 3 + 13 * math.sin(k * PI) end)
		elseif p.kind == "barn" then
			add(p.s + 40, 0, "door") add(p.s + 86, 0, "door", { back = true })
			for j = 1, 3 do add(p.s + 46 + j * 10, (r() - 0.5) * 16, toys[1 + math.floor(r() * 1.99)]) end
			line(p.s + 48, p.s + 80, 5, function() return 0 end)
		elseif p.kind == "last" then line(p.s + 20, p.s + 110, 12, function() return 0 end)
		elseif lay.pieces[i - 1].kind == "gap" then PLAY.toys(p.s, m) -- you have earned it
		else PLAY[draw()](p.s, m, hard) end
	end
	for n = 1, 2 do -- somewhere on a gentle piece there is a sheep that was asleep
		local i = (if n == 1 then 5 else 14) + math.floor(r() * 7)
		while lay.pieces[i].kind == "gap" or lay.pieces[i].kind == "barn" do i += 1 end
		add(lay.pieces[i].s + 6, (r() - 0.5) * 12, "sheep")
	end
	table.sort(T, function(q, w) return if q.s ~= w.s then q.s < w.s else q.x < w.x end)
	for i, t in T do t.i = i end
	-- ── the stump: three times, never at the same place, from either side ──
	local side = if r() < 0.5 then -1 else 1
	local at = 0
	for n = 1, 3 do
		local from = ({ 7, 13.8, 23.2 })[n] * L + r(0, 1.2) * L
		for _, p in lay.pieces do if (p.kind == "gap" or p.kind == "barn") and from < p.s + L and from + 520 > p.s then from = p.s + L + 6 end end
		from = math.max(from, at)
		if n == 3 then from = math.max(at, math.min(from, lay.total - 100 - 170 - 45 - 240 - 24)) end
		lay.stump[n] = { n = n, s = from, side = side, hp = 4 + n + 3 * (lay.players - 1), rams = if n == 1 then 1 else 2 }
		at = from + 100 + 85 * lay.stump[n].rams + 45 + 270
		side = if r() < 0.65 then -side else side
	end
	return lay
end
-- where the stump is for a log at s. → mode, offset ahead of the log's middle, x, 0..1 through this part.   nil = not here
-- behind: gallops up the bank · ram: beside you, throws itself at the log · leap: over your nose · face: runs backwards in front of you and roars, hit it · (beaten / fed are the server's word)
Ride.STUMP = { behind = 100, ram = 85, leap = 45, face = 240 }
function Ride.stumpAt(e, s)
	local q = s - e.s
	local T = Ride.STUMP
	if q < 0 then return nil end
	if q < T.behind then
		local k = q / T.behind
		return "behind", -58 + 76 * ss(0, 1, k), e.side * 17, k
	end
	q -= T.behind
	for n = 1, e.rams do
		if q < T.ram then
			local k = q / T.ram
			local go = ss(0.38, 0.56, k) * (1 - ss(0.62, 0.95, k))
			return "ram", 18, e.side * (17 - 11.5 * go), k, n
		end
		q -= T.ram
	end
	if q < T.leap then
		local k = q / T.leap
		return "leap", 18 + 21 * k, e.side * 17 * (1 - k), k
	end
	q -= T.leap
	if q > T.face + 20 then return nil end
	local k = q / T.face
	return "face", 39 - 21 * ss(0.8, 1, k), 0, math.min(1, k)
end

-- ── the log ──
function Ride.new(lay) return { s = 26, x = 0, vx = 0, v = 0, y = Ride.ground(lay, 26, 0), vy = 0, air = false, gone = {}, next = 1, safe = 0, wipe = 0, push = 0, flown = 0 } end
function Ride.hop(st, n, light) -- n riders at once: higher together
	if st.air or st.wipe > 0 then return false end
	st.vy = math.max(st.vy, 0) + 25 + 6 * (math.min(4, n or 1) - 1) + (if light then 4 else 0)
	st.air = true
	st.y += 0.05
	return true
end
-- out gets { what, index or number }: got i · smash i · crash i · air · land speed · scrape · ram hit? · home
function Ride.step(st, lay, steer, dt, out)
	if st.done then return end
	st.safe = math.max(0, st.safe - dt)
	if st.wipe > 0 then
		st.wipe -= dt
		st.v = math.max(0, st.v - 90 * dt)
		if st.wipe <= 0 then
			st.wipe, st.safe, st.x, st.vx, st.v = 0, 2.5, 0, 0, 24
			st.y, st.vy, st.air = Ride.ground(lay, st.s, 0), 0, false
		end
	end
	local p = Ride.pieceAt(lay, st.s)
	local top = 44 + 25 * math.min(1, st.s / (lay.total * 0.8)) + (if p.kind == "dip" then 9 else 0)
	if st.wipe <= 0 then st.v += clamp(top - st.v, -22 * dt, (if st.v < 30 then 26 else 15) * dt) end
	local s0 = st.s
	st.s = math.min(lay.total, st.s + st.v * dt)
	-- across: you lean, the bank pushes back, the bend throws you out
	local grip = if st.air then 0.35 else 1
	local slope = (Ride.bank(st.x + 0.1) - Ride.bank(st.x - 0.1)) / 0.2
	local acc = clamp(steer, -1, 1) * 62 * (if st.air then 0.6 else 1) - 30 * slope * grip - st.vx * 1.9 * grip - st.v * st.v * p.th / L * 0.55 * grip
	st.vx += acc * dt
	st.x += st.vx * dt
	if math.abs(st.x) > Ride.EDGE then
		local side = if st.x > 0 then 1 else -1
		st.x = side * Ride.EDGE
		if st.vx * side > 6 then table.insert(out, { "scrape", side }) end
		st.vx = -side * math.abs(st.vx) * 0.3
	end
	-- up and down: it flies whenever the ground drops away faster than it falls
	local g1 = Ride.ground(lay, st.s, st.x)
	if st.air then
		st.vy -= Ride.G * dt
		st.y += st.vy * dt
		st.flown += dt
		if st.y <= g1 and not (p.kind == "gap" and g1 < st.y - 20) then
			table.insert(out, { "land", -st.vy, st.flown })
			st.y, st.vy, st.air, st.flown = g1, 0, false, 0
		end
	else
		local want = (g1 - Ride.ground(lay, s0, st.x)) / math.max(dt, 1e-4)
		if g1 < st.y + st.vy * dt - 0.5 * Ride.G * dt * dt - 0.12 and st.v > 20 then
			st.air, st.flown = true, 0
			st.vy = clamp(st.vy, -30, 24)
			st.y += st.vy * dt
			table.insert(out, { "air", 0 })
		else
			st.y = g1
			st.vy = clamp(want, -40, 24)
		end
	end
	if p.kind == "gap" and st.y < g1 + 200 and st.air then -- nobody ever falls in: the far side is always reached
		local u = (st.s - p.s) / L
		if u > Ride.LIP and u < Ride.FAR + 0.02 then
			local far = p.y + Ride.prof("gap", Ride.FAR + 0.03) + Ride.bank(st.x) + 0.6
			if st.y < far and st.vy < 0 then st.y, st.vy = far, math.max(st.vy, 0) end
		end
	end
	-- what the nose meets
	local a, b = s0 + Ride.FRONT, st.s + Ride.FRONT
	while st.next <= #lay.things and lay.things[st.next].s <= b do
		local t = lay.things[st.next]
		st.next += 1
		if t.s > a - 4 and not st.gone[t.i] and st.wipe <= 0 then
			local k = Ride.KIND[t.kind]
			local up = st.y - Ride.ground(lay, t.s, st.x)
			local gap = t.kind == "acorn" and Ride.pieceAt(lay, t.s).kind == "gap"
			if t.kind == "acorn" then
				if math.abs(st.x - t.x) < k.hw + Ride.R and (gap or math.abs(up - t.h) < 4.5) then
					st.gone[t.i] = true
					table.insert(out, { "got", t.i })
				end
			elseif math.abs(st.x - t.x) < k.hw + Ride.R - 0.4 and up < k.h then
				if not k.hurts then
					st.gone[t.i] = true
					table.insert(out, { if t.kind == "sheep" then "sheep" else "smash", t.i })
				elseif st.safe <= 0 then
					st.gone[t.i] = true
					Ride.hurt(st, if t.kind == "trunk" then 0 elseif st.x >= t.x then 1 else -1)
					table.insert(out, { "crash", t.i })
				end
			end
		end
	end
	if st.s >= lay.total - 1 then
		st.done = true
		table.insert(out, { "home", 0 })
	end
end
function Ride.hurt(st, side)
	st.v *= 0.5
	st.vx += side * 17
	st.safe = 2.2
	if not st.air then st.air, st.vy, st.y = true, 11, st.y + 0.05 end
end
-- somebody has to steer: for a rider who has gone quiet, and for the tests. skill 0..1 → steer -1..1, hop?
function Ride.pilot(st, lay, skill)
	local goal, hop, seen = 0, false, false
	for i = st.next, #lay.things do
		local t = lay.things[i]
		local far = t.s - st.s - Ride.FRONT
		if far > 25 + 45 * skill then break end
		if not st.gone[t.i] and far > 0 then
			local k = Ride.KIND[t.kind]
			if t.kind == "trunk" then
				if far < st.v * 0.24 and far > st.v * 0.1 then hop = true end
			elseif k.hurts and not seen then
				local room = k.hw + Ride.R + 1.5
				if math.abs(st.x + st.vx * 0.3 - t.x) < room then
					local side = if st.x >= t.x then 1 else -1
					for _, o in { side, -side } do -- is there a gap there?
						local free, at = true, t.x + o * room
						for j = i - 3, i + 4 do
							local q = lay.things[j]
							if q and q ~= t and math.abs(q.s - t.s) < 9 and not st.gone[q.i] and Ride.KIND[q.kind].hurts and q.kind ~= "trunk" and math.abs(q.x - at) < Ride.KIND[q.kind].hw + Ride.R then free = false end
						end
						if free and math.abs(at) < 19 then goal, seen = at, true break end
					end
				end
			elseif t.kind == "acorn" and not seen and far < 40 then goal, seen = t.x, true end
		end
	end
	return clamp((goal - st.x) * 0.22 - st.vx * 0.05, -1, 1) * (0.3 + 0.7 * skill), hop
end
-- ── the wand out here ── p = NightWand.of(...)
function Ride.blast(p) -- → damage, reach in studs, seconds between blows
	return 1 + (if p.force > 0.45 then 1 else 0) + (if p.trick == "deep" or p.trick == "burn" then 1 else 0), 78 + 40 * p.force + (if p.neat then 20 else 0), 1 / p.rate
end
-- what a press is meant for: the nearest thing ahead that can be struck, those in the log's way first. want = kinds are all but acorns
function Ride.aim(st, lay, reach)
	local best, bs
	for i = math.max(1, st.next - 2), #lay.things do
		local t = lay.things[i]
		local far = t.s - st.s - Ride.FRONT
		if far > reach then break end
		if far > 2 and t.kind ~= "acorn" and t.kind ~= "sheep" and not st.gone[t.i] then
			local k = Ride.KIND[t.kind]
			local off = math.max(0, math.abs(st.x - t.x) - k.hw)
			local score = far + off * 7 + (if k.hurts then 0 else 45)
			if off < 16 and (not bs or score < bs) then best, bs = t, score end
		end
	end
	return best
end
return Ride
