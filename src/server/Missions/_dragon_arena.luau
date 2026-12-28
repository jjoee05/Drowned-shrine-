--!nonstrict
-- Dragon hunt, the old crater: ballistas, fire lanes and water butts, lightning and rods, the pale one's ears, rocks. Owner: dragon.
-- Arena.new(M, F) → A.  F = { a = dragon actor, e = its enemy handle, phase, type, K, answer = {[player] = 0..1}, sit = fn(seconds) }
--   A.lane(from, dir, len, width, seconds)  A.strike(player?)  A.gust()  A.hear(pos, loud)  A.loudest(maxAge) → pos, loud  A.stop()
local Kit = require("./_kit")
local Combat = Kit.Combat
local V3, FLAT = Vector3.new, Kit.FLAT
local Track = require("./_dragon_track")
local Arena = {}
local TUNE = { crank = 0.145, crankGap = 0.17, least = 0.35, wing = 36, laneTick = 3, refill = 32, rodUp = 20, rodReach = 34, steam = 34 }
Arena.TUNE = TUNE
local function segDist(p, a, b)
	local ab = b - a
	local k = math.clamp((p - a):Dot(ab) / math.max(ab:Dot(ab), 1e-4), 0, 1)
	return (p - (a + ab * k)).Magnitude
end
-- how far a point on the floor is from the dragon's body, nose to hips
function Arena.toBody(F, at)
	local cf = F.a.CFrame
	return segDist(at * FLAT, cf.Position * FLAT + cf.LookVector * FLAT * 28, cf.Position * FLAT - cf.LookVector * FLAT * 14)
end
function Arena.new(M, F)
	local A, kind, K = {}, F.type, F.K
	local mid = M:marker("Arena").Position
	local rocks = {}
	for i, cf in M:markers("Rock", 6) do rocks[i] = cf.Position end
	local function spots(name, r, turn, n)
		local l = {}
		for i = 1, n do
			local a = turn + i / n * math.pi * 2
			l[i] = if M:has(name .. i) then M:marker(name .. i).Position else M:ground(mid + V3(math.cos(a) * r, 5, math.sin(a) * r))
		end
		return l
	end
	-- ── what it hears (only the pale one listens to this) ──
	local ear = {}
	function A.hear(at, loud, who)
		table.insert(ear, { at = at, loud = loud, t = os.clock(), who = who })
		if #ear > 24 then table.remove(ear, 1) end
		if kind == "pale" and loud > 0.45 then M:cue("dr_ear", { at = at, k = loud }) end
	end
	function A.loudest(age)
		local best, bs = nil, 0.3
		for _, s in ear do
			local old = os.clock() - s.t
			local k = s.loud * (1 - old / (age or 4.5) * 0.7)
			if old < (age or 4.5) and k > bs then best, bs = s, k end
		end
		return best and best.at, bs
	end
	function A.deaf() table.clear(ear) end
	local fall, seenRun = {}, {}
	M:every(0.1, function(dt)
		for _, p in M:up() do
			local y = M:pos(p).Y
			local s = fall[p] or { y = y, v = 0 }
			local v = (y - s.y) / math.max(dt, 0.05)
			if s.v < -14 and v > -4 then A.hear(M:feet(p), 1, p) end -- a landing
			fall[p] = { y = y, v = v }
			local run = M:speed(p)
			if run > 12 and os.clock() - (seenRun[p] or -9) > 0.4 then
				seenRun[p] = os.clock()
				A.hear(M:feet(p), 0.75, p)
			end
		end
	end)
	M:onCast(function(p, origin, dir, charge)
		local at = M:feet(p)
		if kind == "pale" and M:rand() < (F.answer[p] or 0) * 0.85 then at = M:ground(origin + dir * 36) end -- a mischievous wand is loud somewhere else
		A.hear(at, 0.8 + charge * 0.4, p)
	end)
	A.pile, A.pocket = Track.stones(M, function(at) A.hear(at, 1.2) end)
	if kind == "pale" then for i = 1, #rocks do A.pile(rocks[i] + Kit.unit((mid - rocks[i]) * FLAT) * 6.5) end end

	-- ── burning lanes ──
	local lanes, nextLane = {}, 0
	function A.lane(from, dir, len, width, sec)
		dir = Kit.unit(dir * FLAT)
		nextLane += 1
		lanes[nextLane] = { a = from, b = from + dir * len, w = width, till = os.clock() + sec }
		M:cue("dr_lane", { id = nextLane, from = from, dir = dir, len = len, width = width, time = sec, type = kind })
	end
	M:every(0.4, function()
		for id, l in lanes do
			if os.clock() > l.till then
				lanes[id] = nil
				continue
			end
			for _, p in M:up() do
				local f = M:feet(p)
				if not M:isHeld(p) and math.abs(f.Y - l.a.Y) < 6 and segDist(f * FLAT, l.a * FLAT, l.b * FLAT) < l.w / 2 then M:hurt(p, TUNE.laneTick * (1 - 0.5 * (F.answer[p] or 0)), nil, { tick = true, noward = true }) end
			end
		end
	end)
	A.lanes = lanes
	local things = {}
	-- ── water butts ──
	if kind == "cinder" then
		for i, at in spots("Butt", 50, 0.5, 4) do
			local butt = M:actor("water_butt", CFrame.new(at) * CFrame.Angles(0, i * 1.7, 0), nil, nil, "butt")
			M:solid(CFrame.new(at + V3(0, 2.4, 0)), V3(3.4, 4.8, 3.4))
			local h
			h = M:prompt(CFrame.new(at + V3(0, 3, 0)), { action = "Kick it over", object = "Water butt", hold = 0.35, dist = 10 }, function(p)
				h.enable(false)
				local toFire = Kit.unit((F.a.Position - at) * FLAT)
				M:keep("dr_thing" .. i, { i = i, on = false, dir = toFire, at = at, actor = butt })
				M:sound("splash", at)
				M:fx("splash", CFrame.new(at + V3(0, 1, 0)), { size = 3 })
				local out = {}
				for id, l in lanes do
					if segDist(at * FLAT, l.a * FLAT, l.b * FLAT) < 26 then
						lanes[id] = nil
						table.insert(out, id)
					end
				end
				M:cue("dr_lanes_out", { ids = out, at = at })
				if F.phase == "foot" and Arena.toBody(F, at) < TUNE.steam then
					M:fx("mist", CFrame.new(at + toFire * 14 + V3(0, 4, 0)), { size = 4 })
					M:toast("steam", "good")
					F.sit(6)
				elseif #out > 0 then M:toast("doused", "good") end
				task.wait(TUNE.refill - M.data.mercy * 4)
				M:keep("dr_thing" .. i, { i = i, on = true, at = at, actor = butt })
				h.enable(true)
			end)
			things[i] = at
			M:keep("dr_thing" .. i, { i = i, on = true, at = at, actor = butt })
		end
	end
	-- ── lightning ──
	local rods = {}
	if kind == "tempest" then
		for i, at in spots("Rod", 42, 0.2, 4) do
			local r = { at = at, up = false }
			local pole = M:actor("storm_rod", CFrame.new(at) * CFrame.Angles(0, i * 1.7, 0), nil, nil, "rod")
			rods[i] = r
			r.h = M:prompt(CFrame.new(at + V3(0, 3, 0)), { action = "Raise the rod", object = "Lightning rod", hold = 0.8, dist = 9 }, function(p)
				r.h.enable(false)
				r.up = true
				M:toast("rod_up", "info")
				M:sound("chain", at)
				M:keep("dr_thing" .. i, { i = i, on = true, at = at, actor = pole })
				r.t = os.clock()
				A.soon = true
				while r.up and os.clock() - r.t < TUNE.rodUp do task.wait(0.25) end
				r.up = false
				M:keep("dr_thing" .. i, { i = i, on = false, at = at, actor = pole })
				task.wait(9)
				r.h.enable(true)
			end)
			things[i] = at
			M:keep("dr_thing" .. i, { i = i, on = false, at = at, actor = pole })
		end
	end
	M:keep("dr_things", { list = things, type = kind })
	function A.strike(p)
		local at, r, rod = nil, 5.5, nil
		for _, x in rods do if x.up and (not rod or Arena.toBody(F, x.at) < Arena.toBody(F, rod.at)) then rod = x end end
		local warn = 1.35
		if rod then at, r, warn = rod.at, 9, 1.5 else
			p = p or M:pick(#M:up() > 0 and M:up() or { false })
			if not p then return end
			at = M:ground(M:feet(p))
			if M:isHeld(p) then
				M:toast("struck_metal", "bad")
				warn = 1.9
			end
		end
		M:cue("dr_strike", { at = at, t = workspace:GetServerTimeNow() + warn, rod = rod ~= nil })
		Combat.slam({ at = at, r = r, time = warn, dmg = 18, push = 14, kind = "strike", color = K.color, after = function()
			M:sound("thunder", at)
			if rod and rod.up then
				rod.up = false
				if F.phase == "foot" and Arena.toBody(F, rod.at) < TUNE.rodReach then
					M:toast("rodded", "good")
					M:cue("dr_arc", { from = rod.at + V3(0, 14, 0), actor = F.a })
					F.sit(6.5)
				end
			end
		end })
	end
	function A.gust()
		local a = M:rand(0, math.pi * 2)
		local dir = V3(math.cos(a), 0, math.sin(a))
		M:toast("gust", "bad")
		M:cue("dr_gust", { dir = dir, t = workspace:GetServerTimeNow() + 1.7, time = 1.5 })
		M:sound("dragon_wing", mid + V3(0, 12, 0))
		task.wait(1.7)
		for _ = 1, 6 do
			for _, p in M:up() do
				local f, safe = M:feet(p), false
				for _, r in rocks do -- in the lee of a rock
					local v = (f - r) * FLAT
					if v.Magnitude < 13 and v:Dot(dir) > 0 and (v - dir * v:Dot(dir)).Magnitude < 5.5 then safe = true end
				end
				if not safe and not M:isHeld(p) then M:push(p, dir * 21 + V3(0, 3, 0), 0.25) end
			end
			task.wait(0.25)
		end
	end
	function A.rockNear(at, r)
		for i, k in rocks do if ((k - at) * FLAT).Magnitude < r then return k, i end end
		return nil
	end

	-- ── the ballistas ──
	local bal = {}
	A.bal = bal
	local function letgo(p, clang)
		for i, b in bal do
			if b.man == p then
				b.man = nil
				M:hold(p, false)
				M:cueTo(p, "dr_bal_me", { on = false, i = i })
				M:cue("dr_bal", { i = i })
				if b.k > 0.2 and clang then -- a loaded bolt falls out, loudly
					M:sound("hit_stone", b.at)
					A.hear(b.at, 1.2)
				end
				b.k = 0
				b.h.enable(A.open == true)
			end
		end
	end
	function A.man(p) for i, b in bal do if b.man == p then return b, i end end return nil end
	for i = 1, 2 do
		local cf = M:marker("Ballista" .. i)
		local b = { at = cf.Position, cf = cf, k = 0, last = 0, ready = 0 }
		bal[i] = b
		b.h = M:prompt(CFrame.new(cf.Position + V3(0, 3, 0)), { action = "Man the ballista", object = "Older than the shop", dist = 9 }, function(p)
			if b.man or A.man(p) or not A.open then return end
			b.man = p
			b.k = 0
			b.h.enable(false)
			M:hold(p, true, cf + V3(0, 3, 0))
			M:cueTo(p, "dr_bal_me", { on = true, i = i, cf = cf })
			M:cue("dr_bal", { i = i, who = p.UserId })
		end)
		b.h.enable(false)
	end
	M:keep("dr_bals", { list = { bal[1].cf, bal[2].cf } })
	M:on("letgo", function(p) letgo(p, true) end)
	M:on("crank", function(p)
		local b, i = A.man(p)
		local t = os.clock()
		if not b or t - b.last < TUNE.crankGap or t < b.ready then return end
		b.last = t
		b.k = math.min(1, b.k + TUNE.crank * (1 + M.data.mercy * 0.15))
		M:cue("dr_bal_k", { i = i, k = b.k })
		M:sound("creak", b.at, { pitch = 0.8 + b.k * 0.5 })
		if b.k > 0.3 then A.hear(b.at, 0.55, p) end
	end)
	M:on("loose", function(p, v)
		local b, i = A.man(p)
		if not b or b.k < TUNE.least or not Combat.finite(v.d) or v.d.Magnitude < 0.5 then return end
		local k = b.k
		b.k, b.ready = 0, os.clock() + 0.7
		local eye = b.at + V3(0, 5, 0)
		local from = (b.cf * CFrame.new(0, 5, -7)).Position
		local vel, g = Kit.unit(eye + v.d.Unit * 80 - from) * (110 + 130 * k), 16
		M:cue("dr_bal_k", { i = i, k = 0 })
		M:cue("dr_bolt", { i = i, from = from, v = vel, g = g, t0 = workspace:GetServerTimeNow(), who = p.UserId })
		M:sound("rope_snap", b.at)
		A.hear(b.at, 0.9, p)

		local pos, t = from, 0
		M:every(0.04, function(dt)
			for _ = 1, 2 do
				t += dt / 2
				local np = from + vel * t - V3(0, g * t * t / 2, 0)
				local cf = F.a.CFrame
				if F.e and F.e.alive and F.phase == "air" then
					for _, o in { V3(0, 13, 0), V3(0, 18, -20), V3(15, 17, 0), V3(-15, 17, 0), V3(30, 18, 2), V3(-30, 18, 2) } do
						if segDist((cf * CFrame.new(o)).Position, pos, np) < 8.5 + M.data.mercy then
							M:cue("dr_bolt_end", { i = i, at = np, hit = true })
							M:toast("ballista_hit", "good")
							M:fx("woodchips", CFrame.new(np), { size = 2 })
							M:sound("dragon_hurt", np)
							M.data.shots[p] = (M.data.shots[p] or 0) + 1
							F.lastShot = p
							F.e:hurt(TUNE.wing * (0.8 + 0.35 * k), { by = p, at = np, bolt = true })
							return false
						end
					end
				end
				local wall = Combat.wallBetween(pos, np)
				pos = np
				if wall or t > 2.4 or np.Y < mid.Y - 1 then
					M:cue("dr_bolt_end", { i = i, at = wall or np })
					if (F.missed or -99) < os.clock() - 9 then
						F.missed = os.clock()
						M:toast("ballista_miss", "info")
					end
					A.hear(wall or np, 1.2) -- she goes to see what that was
					return false
				end
			end
			return
		end)
	end)
	function A.openBallistas(on)
		A.open = on
		for _, b in bal do
			if b.man and not on then letgo(b.man) end
			b.h.enable(on and not b.man)
		end
	end
	M:every(0.25, function() -- somebody at a ballista went down or went home
		for i, b in bal do
			local p = b.man
			if p and p.Parent then M:cue("dr_bal_aim", { i = i, d = (M:look(p)), who = p.UserId }) end
			if p and (not p.Parent or not M:isUp(p)) then
				if p.Parent then letgo(p, true) else
					b.man, b.k = nil, 0
					M._held[p] = nil
					M:cue("dr_bal", { i = i })
					b.h.enable(A.open == true)
				end
			end
		end
	end)
	return A
end
return Arena
