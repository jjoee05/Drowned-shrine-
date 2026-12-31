--!nonstrict
-- 5 THE DROWNED BELL. Owner: night. One sentence: the serpent is blind; ring a bell to send it away, and pull its shed scales out of the water while it's gone. (talk/night.md)
-- One button: press at a bell and it rings, from as far off as you can see it; press at a scale and it comes to you. It hears bells and it feels ripples: still water is safe, running isn't, and nor is tugging at a scale.
-- And then it sings: four bells, three little tunes, and you ring them back to it. Nobody has, for fifteen years. When you get one right it leaps, all sixty feet of it, clean over your head.
-- The last scale is still on it. It comes loose only while it rears up under a ringing bell to listen. No ropes, no singer, no gates, no bars.
-- Cues: ch_begin {bells, serpent, level, stones} · ch_ring {i, till, far} · ch_strike {at, r, t, from} · ch_bite {at} · ch_feel(me) {k} how well it feels you, 0..1 · ch_loose {k} · ch_free {at} · ch_note {i, own, n, of, help} · ch_turn {on, need, help} · ch_wrong {i} · ch_right {k} · ch_leap {from, to, high, t} · ch_hush      and pt_* (Missions/_point)
local Kit = require("./_kit")
local Point = require("./_point")
local Loop = require("./_church_loop")
local Actor = Kit.Actor
local V3, FLAT = Vector3.new, Kit.FLAT
local WAVE = { at = { 0.34, 0.7 }, draw = 2.4, speed = 22, far = 95, hurt = 15 } -- the last scale: when the pull passes one of these it tears loose, the water goes out for `draw` seconds, and comes back
local TUNE = {
	quiet = 0.42, fill = 0.75, cool = 0.32, tug = 0.15, roam = 9, hunt = 20, bell = 27, hold = 7, holdMore = 7, reach = 25, r = 5.5, bite = 24, warn = 1.5, rest = 5,
	loose = 3, scale = 6.5, pull = 8, bored = 150,
}
local function reward(M)
	local d = M.data
	local n = #(d.got or {})
	if n == 0 then return { success = false, materials = { brass = if (d.rung or 0) >= 2 then 1 else 0 } } end
	return { success = d.free == true or n >= 2, materials = { serpent = math.min(4, n), moonwater = 1, brass = if d.how == "cruel" then 4 else 1, yew = if d.free then 1 else 0 }, best = M:line(if d.free and d.bites == 0 then "best_clean" elseif d.free then "best_free" else "best_some") }
end
local function play(M)
	local d = M.data
	local easy = M.ctx.mercy or 0
	local function clock() return workspace:GetServerTimeNow() end
	local many = M:count() - 1
	local LOOSE = math.min(6, TUNE.loose + many)
	d.got, d.bites, d.rung, d.heat, d.phase = {}, 0, 0, {}, "loose"
	local exit = M:marker("Exit").Position
	local pts = {}
	for i, cf in M:markers("Serpent", 8) do pts[i] = V3(cf.Position.X, cf.Position.Y + 0.6, cf.Position.Z) end
	local W = Loop.new(pts)
	local level = pts[1].Y
	local origin = M:marker("Bell1").Position - V3(-25.4, 0.6, 20)
	local bells = {}
	for i, cf in M:markers("Bell", 4) do
		local a = M:actor("church_bell", cf * CFrame.new(0, 0, 1), { Anim = "rest" }, nil, "bell")
		bells[i] = { i = i, a = a, s = (W.near(cf.Position)), at = cf.Position, till = 0 }
	end
	for _, p in { { -23.6, 6 }, { 23.8, 18 }, { -23.6, -52 }, { 23.8, -26 }, { -23.6, 34 } } do -- stone people, up to their waists
		M:actor("statue_angel", CFrame.new(origin + V3(p[1], -2, p[2])) * CFrame.Angles(0, math.rad(if p[1] < 0 then -90 else 90) + M:rand(-0.3, 0.3), 0), { Look = { scale = M:rand(0.72, 0.86) } }, nil, "statue")
	end
	local stones = {}
	for _, cf in M:markers("Dry", 6) do table.insert(stones, cf) end
	for i, cf in stones do M:actor("candle_cluster", cf * CFrame.new(2.1, 0, 1.8) * CFrame.Angles(0, i, 0), nil, nil, "candles") end
	local start = W.near(origin + V3(0, 0, -73))
	local sp, sd = W.at(start)
	local S: any = { s = start, dir = 1, mode = "roam", cool = os.clock() + 9, depth = 2, look = sd, a = M:actor("serpent", CFrame.lookAt(sp, sp + sd), { Anim = "swim", Depth = 2 }, nil, "serpent") }
	d.S = S
	local list = {}
	for i, b in bells do list[i] = b.a end
	M:keep("ch_begin", { bells = list, serpent = S.a, level = level, stones = stones })

	-- ── the wand ──
	local P
	local function ring(i, sec, p)
		local b = bells[i]
		b.till = clock() + sec
		d.rung += 1
		M:cue("ch_ring", { i = i, till = b.till })
		M:sound("bell_tower", b.at + V3(0, 6, 0), { pitch = 0.75 + i * 0.09, vol = 1 })
		if S.mode == "thrash" then b.till = 0 -- it hears nothing just now
		elseif S.mode ~= "strike" then
			S.mode, S.bell, S.up = "bell", b, false
			S.a:SetAttribute("LookAt", nil)
		else S.next = b end
		d.ringer = p
	end
	local wild = nil -- the one that is still on it
	local function gotOne(p, t)
		table.insert(d.got, t.id)
		M.prize = if #d.got >= 2 then reward(M) else nil
		M:sound("sparkle", t.actor.Position)
		if #d.got == LOOSE then
			d.phase = "last"
			M:goal("last")
			M:toast("last", "info")
		elseif #d.got < LOOSE then M:goal("scales", { n = LOOSE - #d.got }) end
	end
	P = Point.new(M, { reach = 58, hang = 4.5, hit = function(p, t, pr)
		if t.kind == "bell" then
			if d.song then return d.song(p, t.bell) end
			if d.free then return nil end
			local sec = TUNE.hold + TUNE.holdMore * pr.force + (if pr.wide > 0 then 1.5 else 0) + (if pr.trick == "burn" then 5 else 0) + (if pr.trick == "shake" then 4 else 0) + easy * 1.5
			ring(t.bell, sec, p)
			local also = nil
			if pr.trick == "jump" then -- and the next one, later: it goes from one to the other
				also = t.bell % 4 + 1
				M:spawn(function()
					task.wait(sec * 0.75)
					if not d.free then ring(also, sec * 0.7, p) end
				end)
			end
			return { sec = sec, also = also }
		elseif t.kind == "scale" then
			t.left = (t.left or TUNE.scale * (1 + 0.2 * many)) - (0.55 + 1.1 * pr.force + (if pr.trick == "deep" then 0.6 else 0) + 0.1 * easy) / math.max(1, pr.rate / 2)
			d.heat[p] = math.min(1, (d.heat[p] or 0) + TUNE.tug / math.max(1, pr.rate / 2)) -- it's stuck in the mud, and the whole canal feels you tug at it
			Actor.move(t.actor, t.actor.CFrame + V3(0, 0.25 * (1 - math.max(0, t.left) / TUNE.scale), 0), 0)
			if t.left > 0 then return { tug = true } end
			if not P.lift(p, t.id) then return nil end
			gotOne(p, t)
			if pr.trick == "light" then -- it brings a friend, if there is one near
				for id, q in P.list do
					if q.kind == "scale" and q.on ~= false and (P.pos(q) - P.pos(t)).Magnitude < 60 then
						P.lift(p, id)
						q.id = id
						gotOne(p, q)
						break
					end
				end
			end
			return { got = true }
		elseif t.kind == "wild" then
			if S.mode ~= "bell" or not S.up or d.phase ~= "last" or d.wave then return nil end
			d.pull = (d.pull or 0) + (0.55 + 1.1 * pr.force + (if pr.trick == "deep" then 0.5 else 0)) / (TUNE.pull * (1 + 0.5 * many)) / math.max(1, pr.rate / 2) * (1 + 0.15 * easy)
			M:cue("ch_loose", { k = math.min(1, d.pull) })
			if d.pull >= 1 then d.freeBy = p elseif WAVE.at[(d.waves or 0) + 1] and d.pull >= WAVE.at[(d.waves or 0) + 1] then d.surge(p) end
			return { k = d.pull }
		end
		return nil
	end })
	d.P = P
	P.onLost = function(_, id) -- he went under: it floats, and shows
		local cf = P.free(id, CFrame.new(V3(P.list[id].actor.Position.X, math.max(level, P.list[id].actor.Position.Y - 3), P.list[id].actor.Position.Z)))
		P.set(id, { on = true, kind = "lost" })
		return cf
	end
	for i, b in bells do P.put("b" .. i, { actor = b.a, up = 5, r = 2.8, kind = "bell", bell = i, reach = 95 }) end
	local spots = M:shuffle({ { -17, 24 }, { 17, 14 }, { -17, -10 }, { 17, -32 }, { -17, -36 }, { 17, -10 }, { 0, -73 } })
	for i = 1, LOOSE do
		local q = spots[i]
		local a = M:actor("core_scale", CFrame.new(origin + V3(q[1] + M:rand(-2, 2), -4.1, q[2])) * CFrame.Angles(0, i * 2, 0), { Look = { scale = 2.2 } }, nil, "scale" .. i)
		P.put("s" .. i, { actor = a, r = 1.6, kind = "scale", reach = 25 })
	end
	P.spares(CFrame.new(M:ground(exit + V3(-3, 3, 0)) + V3(0, 3, 0)))
	M:goal("scales", { n = LOOSE })
	M:sound("bell_tower", bells[1].at, { vol = 0.4, pitch = 0.6 })

	-- ── the serpent ──
	local function wet(p) return M:feet(p).Y < level - 0.7 and M:pos(p).Z < bells[1].at.Z + 27 end
	local function swim(to, speed, dt)
		local way = W.route(S.s, to, {}) or 0
		if math.abs(way) < 0.6 then
			S.speed = 0
			return 0
		end
		S.dir = if way > 0 then 1 else -1
		S.s = (S.s + S.dir * math.min(math.abs(way), speed * dt)) % W.len
		S.speed = speed
		M:anim(S.a, "swim")
		return math.abs(way)
	end
	local function strike(p)
		S.mode = "strike"
		d.strikes = (d.strikes or 0) + 1
		M:spawn(function()
			M:sound("serpent_hiss", S.a.Position, { vol = 1 })
			M:anim(S.a, "surface")
			S.a:SetAttribute("LookAt", M:pos(p))
			M:sound("splash", S.a.Position, { pitch = 0.6 })
			task.wait(1.3)
			local root = S.a.Position
			local v = (M:feet(p) - root) * FLAT
			local to = V3(root.X, level, root.Z) + (if v.Magnitude > TUNE.reach then v.Unit * TUNE.reach else v)
			local warn = TUNE.warn + 0.12 * easy
			S.a:SetAttribute("Aim", to + V3(0, 0.6, 0))
			S.a:SetAttribute("LookAt", nil)
			M:cue("ch_strike", { at = to, r = TUNE.r, t = clock() + warn, from = clock() })
			task.wait(warn - 0.72)
			Actor.anim(S.a, "lunge")
			task.wait(0.72)
			M:cue("ch_bite", { at = to })
			M:sound("splash", to, { vol = 1, pitch = 0.5 })
			M:sound("slam", to, { vol = 0.6 })
			for _, q in M:up() do
				if ((M:pos(q) - to) * FLAT).Magnitude < TUNE.r then
					if M:hurt(q, TUNE.bite * (1 - 0.15 * easy), root, { noward = true }) == "hit" then
						d.bites += 1
						M:push(q, Kit.unit((M:pos(q) - root) * FLAT) * 34 + V3(0, 8, 0), 0.3)
						M:toast("bite", "bad")
					end
				end
			end
			for q in d.heat do d.heat[q] = 0 end
			task.wait(1.1)
			S.a:SetAttribute("Aim", nil)
			S.cool = os.clock() + TUNE.rest + easy * 1.5 + (if #M:up() == 1 then 1.5 else 0)
			S.up = false
			if S.next and S.next.till > clock() then S.mode, S.bell = "bell", S.next else S.mode = "roam" end
			S.next = nil
		end)
	end
	-- it hurts, and it throws itself about: the canal goes out from under it, and comes back down the church as a wave. The stones with candles on them stand clear of it
	function d.surge()
		d.waves = (d.waves or 0) + 1
		local from = S.a.Position
		d.wave = { z = from.Z, t = clock() + WAVE.draw }
		S.mode, S.up, S.bell, S.next = "thrash", false, nil, nil
		for _, b in bells do b.till = 0 end
		Actor.anim(S.a, "roar")
		M:sound("serpent_roar", from, { pitch = 0.85 + 0.12 * d.waves, vol = 1 })
		if d.waves == 1 then M:toast("wave", "bad") end
		M:goal("wave")
		M:cue("ch_wave", { at = V3(origin.X, level, from.Z), t = d.wave.t, speed = WAVE.speed, far = WAVE.far })
		M:spawn(function()
			local met = {}
			while d.wave and clock() < d.wave.t + WAVE.far / WAVE.speed do
				task.wait(0.05)
				local r = (clock() - d.wave.t) * WAVE.speed
				if r < 0 then continue end
				for _, p in M:up() do
					local dz = M:pos(p).Z - d.wave.z
					if not met[p] and math.abs(dz) < r then
						met[p] = true
						if math.abs(dz) > r - 5 and wet(p) then
							local way = V3(0, 0, if dz < 0 then -1 else 1)
							if M:hurt(p, WAVE.hurt * (1 - 0.15 * easy), M:pos(p) - way * 6) == "hit" then
								d.soaked = (d.soaked or 0) + 1
								M:push(p, way * 30 + V3(0, 10, 0), 0.35)
							end
						end
					end
				end
			end
			d.wave = nil
			for q in d.heat do d.heat[q] = 0 end
			if not d.free then M:goal("last") end
		end)
		M:spawn(function()
			task.wait(WAVE.draw + 0.6)
			if S.mode == "thrash" then
				S.mode, S.cool = "roam", os.clock() + 4
				M:anim(S.a, "swim")
			end
		end)
	end
	local t0, feelT = os.clock(), 0
	while not d.free do
		local dt = task.wait(0.05)
		local now = os.clock()
		-- who can it feel?
		local best, bh = nil, 0
		feelT += dt
		for _, p in M:up() do
			local h = d.heat[p] or 0
			local n = M:noise(p)
			local dist = ((M:pos(p) - S.a.Position) * FLAT).Magnitude
			if wet(p) and n > TUNE.quiet and dist < 75 then h += dt * (n - TUNE.quiet + 0.1) * TUNE.fill * (if dist < 30 then 1.5 else 1) * (1 - 0.15 * easy) else h -= dt * TUNE.cool end
			h = math.clamp(h, 0, 1)
			d.heat[p] = h
			if h > bh then best, bh = p, h end
			if feelT > 0.2 then M:cueTo(p, "ch_feel", { k = h }) end
		end
		if feelT > 0.2 then feelT = 0 end
		S.want = 2
		if S.mode == "thrash" then S.want, S.speed = 0.4, 0
		elseif S.mode == "roam" then
			S.s = (S.s + S.dir * TUNE.roam * dt) % W.len
			S.speed = TUNE.roam
			M:anim(S.a, "swim")
			if best and bh >= 1 and now > S.cool then
				S.mode, S.prey = "hunt", best
				M:sound("serpent_hiss", S.a.Position, { vol = 0.7 })
			end
		elseif S.mode == "hunt" then
			local p = S.prey
			if not p or not p.Parent or not M:isUp(p) or (d.heat[p] or 0) <= 0.3 then -- it has lost you
				S.mode, S.prey = "roam", nil
				S.cool = now + 2.5
			else
				S.want = 0.8
				local left = swim((W.near(M:pos(p))), TUNE.hunt * (1 - 0.1 * easy), dt)
				if left < 2 then
					if ((M:pos(p) - S.a.Position) * FLAT).Magnitude < TUNE.reach + 5 then strike(p) else
						S.mode = "roam"
						S.cool = now + 3
					end
				end
			end
		elseif S.mode == "bell" then
			local b = S.bell
			if b.till < clock() and not (S.up and d.lastPull and now - d.lastPull < 1) then
				S.mode, S.up, S.bell = "roam", false, nil
				S.cool = now + 2.5
				M:anim(S.a, "swim")
			else
				S.want = 0.8
				local left = swim(b.s, TUNE.bell, dt)
				if left < 1.5 and not S.up then
					S.up = true
					S.a:SetAttribute("LookAt", b.a.Position + V3(0, 6, 0))
					Actor.anim(S.a, "surface")
					M:sound("splash", S.a.Position, { pitch = 0.7 })
					S.upT = now
				elseif S.up then
					S.face = Kit.unit((b.at - S.a.Position) * FLAT)
					if now - S.upT > 2.2 then M:anim(S.a, "idle") end
				end
			end
		end
		if S.mode ~= "bell" or not S.up then S.face = nil end
		-- the last scale can be had while it listens
		if d.phase == "last" then
			local on = S.mode == "bell" and S.up == true
			if not wild then
				wild = true
				P.put("wild", { actor = S.a, up = 9, r = 3.2, kind = "wild", on = on, reach = 62 })
			else P.set("wild", { on = on }) end
			if (d.pull or 0) >= 1 then d.free = true end
		end
		local at, dir = W.at(S.s)
		S.depth += (S.want - S.depth) * math.min(1, dt * 1.6)
		if math.abs((S.a:GetAttribute("Depth") or 0) - S.depth) > 0.05 then S.a:SetAttribute("Depth", S.depth) end
		local want = S.face or dir * S.dir
		S.look = Kit.unit(S.look:Lerp(want, math.min(1, dt * 3)), want)
		local pos = S.a.Position:Lerp(at, math.min(1, dt * 6))
		Actor.move(S.a, CFrame.lookAt(V3(pos.X, level, pos.Z), V3(pos.X, level, pos.Z) + S.look), S.speed or 0)
		if d.rung == 0 and #d.got == 0 and now - t0 > TUNE.bored then break end
	end
	if not d.free then
		M:goal("leave")
		M.prize = reward(M)
		return M.prize
	end
	-- ── out it comes ──
	P.drop("wild")
	local head = S.a.Position + V3(0, 9, 0)
	local a = M:actor("core_scale", CFrame.new(head), { Look = { scale = 3 } }, nil, "scaleLast")
	P.put("s9", { actor = a, r = 2, kind = "scale", reach = 90, on = false })
	M:cue("ch_free", { at = head })
	Actor.anim(S.a, "roar")
	M:sound("serpent_roar", head)
	M:cue("shake", { k = 0.5, time = 1.2 })
	local p = d.freeBy
	if p and p.Parent and M:isUp(p) then P.lift(p, "s9") end
	table.insert(d.got, "s9")
	M.prize = reward(M)
	if d.freeBy then M:award(d.freeBy, M:line("award_last")) end
	if d.bites == 0 and M:up()[1] then M:award(M:up()[1], M:line("award_quiet")) end
	for i = 1, 4 do P.set("b" .. i, { on = false }) end
	task.wait(2.6)
	-- ── it sings ──
	local PITCH = { 0.7, 0.79, 0.875, 1.05 }
	local function middle()
		local at, n = Vector3.zero, 0
		for _, q in M:up() do at, n = at + M:pos(q), n + 1 end
		return if n > 0 then at / n else origin + V3(0, 2, -14)
	end
	local turnTo = nil
	local function glide(to, sec, face) -- (face: whom it turns to once it is there) along the canal, low, to where it can hear you
		local s1 = W.near(to)
		M:anim(S.a, "swim")
		local t1 = os.clock()
		while os.clock() - t1 < sec do
			local dt = task.wait(0.05)
			S.depth += (0.8 - S.depth) * math.min(1, dt * 1.6)
			S.a:SetAttribute("Depth", S.depth)
			local left = swim(s1, 34, dt)
			local at, dir = W.at(S.s)
			local want = if left < 1.5 then Kit.unit(((if face then face() else to) - at) * FLAT, dir) else dir * S.dir
			S.look = Kit.unit(S.look:Lerp(want, math.min(1, dt * 3)), want)
			Actor.move(S.a, CFrame.lookAt(V3(at.X, level, at.Z), V3(at.X, level, at.Z) + S.look), S.speed or 0)
			if left < 1.5 and ((S.look - want).Magnitude < 0.2) then break end
		end
	end
	local function leap(high)
		local me = M:up()[1]
		local mid_ = middle()
		local ahead = if me and me.Character and me.Character.PrimaryPart then me.Character.PrimaryPart.CFrame.LookVector.Z else -1
		local wantZ, bay, bd = mid_.Z - origin.Z + (if ahead > 0 then 9 else -9), 1, math.huge
		for _, z in { 15, 1, -13, -27, -41 } do if math.abs(z - wantZ) < bd then bay, bd = z, math.abs(z - wantZ) end end
		local x = if S.a.Position.X < origin.X then -17 else 17
		local from, to = V3(origin.X + x, level, origin.Z + bay), V3(origin.X - x, level, origin.Z + bay)
		M:anim(S.a, "dive")
		S.a:SetAttribute("Depth", 7)
		task.wait(1.1)
		S.a:SetAttribute("From", from)
		S.a:SetAttribute("To", to)
		S.a:SetAttribute("High", high)
		S.a:SetAttribute("Pace", 36)
		M:cue("ch_leap", { from = from, to = to, high = high, t = clock() + 0.1, pace = 36 })
		Actor.anim(S.a, "leap")
		M:sound("serpent_roar", from, { pitch = 1.2, vol = 0.8 })
		d.leaps = (d.leaps or 0) + 1
		task.wait((38 + high * 1.6 + 64) / 36)
		S.s, S.depth = (W.near(to)), 6
		Actor.move(S.a, CFrame.lookAt(to, to - Vector3.zAxis), 0)
		S.a:SetAttribute("Depth", 6)
		M:anim(S.a, "dive")
	end
	d.phase = "song"
	M:toast("sings", "info")
	M:goal("song")
	for round = 1, 3 do
		local tune, wrongs, at = {}, 0, 0
		for k = 1, round + 1 do
			local n = math.floor(M:rand(1, 4.99))
			if n == tune[k - 1] and (k > 2 and tune[k - 2] == n or M:rand(0, 1) < 0.7) then n = n % 4 + 1 end
			tune[k] = n
		end
		d.tune, d.at = tune, 0
		local best, bd = 1, math.huge
		for i, q in pts do local dd = ((q - middle()) * FLAT).Magnitude if dd < bd then best, bd = i, dd end end
		do -- across the nave from you, where you can see the whole of it
			local at, one = middle(), M:up()[1]
			local see = one and one.Character and one.Character.PrimaryPart and one.Character.PrimaryPart.CFrame.LookVector.Z or -1
			local x0, z0, side = at.X - origin.X, at.Z - origin.Z, if at.X > origin.X then -1 else 1
			local best, bs = -14, -math.huge
			for z = -60, 30, 2 do
				local k = (side * 11.7 - x0) / (side * 17 - x0) -- where the look passes the row of piers: well between two of them
				local pier = math.abs((z0 + (z - z0) * k - 36 + 7) % 14 - 7)
				local score = math.min(pier, 5.5) * 3 - math.abs(z - (z0 + (if see > 0 then 13 else -13)))
				if score > bs then best, bs = z, score end
			end
			glide(V3(origin.X + side * 17, level, origin.Z + best), 9, middle) -- and it comes up face to face
		end
		Actor.anim(S.a, "surface")
		S.a:SetAttribute("LookAt", middle())
		M:sound("splash", S.a.Position, { pitch = 0.7 })
		task.wait(1.5)
		local done = false
		while not done do
			-- it sings the tune: each bell answers it
			M:cue("ch_turn", { on = false })
			for i = 1, 4 do P.set("b" .. i, { on = false }) end
			for k, n in tune do
				S.a:SetAttribute("LookAt", bells[n].at + V3(0, 6, 0))
				task.wait(0.25)
				M:cue("ch_note", { i = n, n = k, of = #tune })
				M:sound("bell_tower", bells[n].at + V3(0, 6, 0), { pitch = PITCH[n], vol = 0.9 })
				task.wait(0.8)
			end
			M:anim(S.a, "listen")
			S.a:SetAttribute("LookAt", middle())
			d.at = 0
			local answered, bad, told = false, false, 0
			local help = wrongs + easy >= 1
			d.song = function(p, i)
				if answered or bad then return nil end
				local own = tune[d.at + 1] == i
				M:sound("bell_tower", bells[i].at + V3(0, 6, 0), { pitch = PITCH[i] * (if own then 1 else 0.94), vol = 1 })
				M:cue("ch_note", { i = i, own = true, n = d.at + 1, of = #tune })
				S.a:SetAttribute("LookAt", bells[i].at + V3(0, 6, 0))
				d.ringer = p
				if own then
					d.at += 1
					told = os.clock()
					if d.at >= #tune then answered = true else M:cue("ch_turn", { on = true, need = if help then tune[d.at + 1] else nil }) end
				else bad = true end
				return { note = i, own = own }
			end
			for i = 1, 4 do P.set("b" .. i, { on = true }) end
			M:cue("ch_turn", { on = true, need = if help then tune[1] else nil })
			told = os.clock()
			while not answered and not bad and os.clock() - told < 14 do task.wait(0.05) end
			d.song = nil
			for i = 1, 4 do P.set("b" .. i, { on = false }) end
			M:cue("ch_turn", { on = false })
			if answered then done = true else
				wrongs += 1
				d.wrongs = (d.wrongs or 0) + 1
				if bad then
					task.wait(0.35)
					M:cue("ch_wrong", {})
					Actor.anim(S.a, "hurt")
					M:sound("serpent_hiss", S.a.Position, { vol = 0.8 })
					if wrongs == 1 then M:toast("wrong", "info") end
				end
				if wrongs >= 3 and #tune > 2 then table.remove(tune) end
				task.wait(1.1)
			end
		end
		d.rounds = round
		task.wait(0.6)
		M:cue("ch_right", { k = round })
		M:sound("levelup", S.a.Position, { vol = 0.5, pitch = 0.8 + round * 0.1 })
		leap(8 + 3.5 * round)
		task.wait(0.5)
	end
	-- ── and comes to you ──
	d.phase = "ask"
	M:goal("ask")
	glide(V3(middle().X, level, middle().Z), 10)
	S.a:SetAttribute("Depth", 0.2)
	M:anim(S.a, "calm")
	S.a:SetAttribute("LookAt", nil)
	task.wait(1.6)
	M:grade({
		{ text = "Never bitten", k = 1 - d.bites / (3 + many), w = 1.5, n = if d.bites == 0 then "not once" else `bitten {d.bites}`, tip = "Walk, don't run. When it turns its head to you, stand still" },
		{ text = "Scales", k = #d.got / (LOOSE + 1), n = `{#d.got} of {LOOSE + 1}`, tip = "Take the loose ones while a bell rings somewhere else" },
		{ text = "Bells well used", k = 1 - math.max(0, d.rung - 5) / 12, n = `{d.rung} rung`, tip = "One bell, then move while it listens" },
	})
	local who = if d.ringer and d.ringer.Parent and M:isUp(d.ringer) then d.ringer else M:up()[1]
	local c = who and M:choice(who, { speaker = "narrator", key = "ask", auto = 24, choices = { { id = "kind", text = M:line("ask_kind") }, { id = "cruel", text = M:line("ask_cruel") } } }, { timeout = 25, default = "kind" }) or "kind"
	d.how = c
	M:ally("serpent", if c == "cruel" then "wronged" else "kind")
	M.prize = reward(M)
	M:toast(if c == "kind" then "freed" else "hushed", if c == "kind" then "good" else "info")
	M:goal("done")
	if c == "kind" then
		task.wait(1)
		for n = 1, 6 do -- and then, all by itself, it goes round and rings them
			local b = bells[({ 1, 2, 3, 4, 2, 1 })[n]]
			M:cue("ch_note", { i = b.i, own = true })
			M:sound("bell_tower", b.at + V3(0, 6, 0), { pitch = PITCH[b.i], vol = 0.8 })
			task.wait(0.5)
		end
	else
		M:cue("ch_hush", {})
		M:sound("crack", bells[1].at + V3(0, 6, 0), { pitch = 0.6 })
		task.wait(1.2)
		Actor.anim(S.a, "sink")
		M:sound("serpent_hiss", S.a.Position, { pitch = 0.6, vol = 0.5 })
		task.wait(3)
	end
	task.wait(1)
	P.dawn(S.a.Position + V3(0, 4, 0), if d.how == "cruel" then "quiet" else "home")
	return M.prize
end
Kit.Lines.text.church = {
	goals = {
		scales = "Ring a bell to send it away. Pull the scales out of the water ({n} left)",
		last = "The last scale is still on it. Ring a bell, and pull while it listens",
		wave = "The water's going out. Get up on a stone with candles",
		song = "It's singing. Ring the same bells back",
		ask = "It has come to you",
		done = "Listen",
		leave = "Back to the lantern",
	},
	bite = "It feels you move. Ring a bell first, or stand quite still.",
	last = "There's one more. It's loose, just behind the jaw, and it itches.",
	wave = "That hurt. All the water in here just went the other way, and it's coming back.",
	sings = "Every bell in here used to answer it. Nobody's rung one back in fifteen years.",
	wrong = "Not that one. It'll sing it again.",
	ask = "It puts its chin on the stones and waits. There's old bronze in those bells, and the clappers would come out in your hand. It would never hear another note.",
	ask_kind = "Leave them ringing", ask_cruel = "Take the clappers (3 more brass)",
	freed = "It goes round and rings them all itself.",
	hushed = "Four clappers. It listens for a while. Then it stops listening.",
	quiet = "Nothing rings after you've gone. Nothing at all.",
	home = "The bells go on for a while after you've gone. In a sort of order.",
	best_clean = "Never felt you once", best_free = "Pulled the scale that itched", best_some = "Brought scales up",
	award_last = "Scratched A Serpent's Itch", award_quiet = "Walks On Water, Quietly",
}
return Kit.mission({ id = "church", area = "Area_church", minutes = 7, combat = false, play = play, finish = reward })
