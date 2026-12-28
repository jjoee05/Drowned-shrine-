--!nonstrict
-- 5 THE DROWNED BELL. Owner: night. One sentence: the serpent is blind; ring a bell to send it away, and pull its shed scales out of the water while it's gone. (talk/night.md)
-- One button: press at a bell and it rings, from as far off as you can see it; press at a scale and it comes to you. It hears bells and it feels ripples: still water is safe, running isn't, and nor is tugging at a scale.
-- The last scale is still on it. It comes loose only while it rears up under a ringing bell to listen. No ropes, no singer, no gates, no bars.
-- Cues: ch_begin {bells, serpent, level, stones} · ch_ring {i, till, far} · ch_strike {at, r, t, from} · ch_bite {at} · ch_feel(me) {k} how well it feels you, 0..1 · ch_loose {k} · ch_free {at}      and pt_* (Missions/_point)
local Kit = require("./_kit")
local Point = require("./_point")
local Loop = require("./_church_loop")
local Actor = Kit.Actor
local V3, FLAT = Vector3.new, Kit.FLAT
local TUNE = {
	quiet = 0.42, fill = 0.75, cool = 0.32, tug = 0.15, roam = 9, hunt = 20, bell = 27, hold = 7, holdMore = 7, reach = 25, r = 5.5, bite = 24, warn = 1.5, rest = 5,
	loose = 4, scale = 6.5, pull = 8, bored = 150,
}
local function reward(M)
	local d = M.data
	local n = #(d.got or {})
	if n == 0 then return { success = false, materials = { brass = if (d.rung or 0) >= 2 then 1 else 0 } } end
	return { success = d.free == true or n >= 2, materials = { serpent = math.min(4, n), moonwater = 1, brass = 1, yew = if d.free then 1 else 0 }, best = M:line(if d.free and d.bites == 0 then "best_clean" elseif d.free then "best_free" else "best_some") }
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
		if S.mode ~= "strike" then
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
			if S.mode ~= "bell" or not S.up or d.phase ~= "last" then return nil end
			d.pull = (d.pull or 0) + (0.55 + 1.1 * pr.force + (if pr.trick == "deep" then 0.5 else 0)) / (TUNE.pull * (1 + 0.5 * many)) / math.max(1, pr.rate / 2) * (1 + 0.15 * easy)
			M:cue("ch_loose", { k = math.min(1, d.pull) })
			if d.pull >= 1 then d.freeBy = p end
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
		if S.mode == "roam" then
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
	for i = 1, 4 do P.set("b" .. i, { on = false }) end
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
	M:ally("serpent", "kind")
	M.prize = reward(M)
	if d.freeBy then M:award(d.freeBy, M:line("award_last")) end
	if d.bites == 0 and M:up()[1] then M:award(M:up()[1], M:line("award_quiet")) end
	task.wait(2.8)
	M:anim(S.a, "calm")
	M:toast("freed", "good")
	M:goal("done")
	task.wait(2)
	for n = 1, 6 do -- and then, all by itself, it goes round and rings them
		local b = bells[({ 1, 2, 3, 4, 2, 1 })[n]]
		M:cue("ch_ring", { i = b.i, till = clock() + 3 })
		M:sound("bell_tower", b.at + V3(0, 6, 0), { pitch = 0.8 + b.i * 0.12, vol = 0.8 })
		task.wait(0.55)
	end
	task.wait(1)
	P.dawn(S.a.Position + V3(0, 4, 0), "home")
	return M.prize
end
Kit.Lines.text.church = {
	goals = {
		scales = "Ring a bell to send it away. Pull the scales out of the water ({n} left)",
		last = "The last scale is still on it. Ring a bell, and pull while it listens",
		done = "Look at it. It can't believe it",
		leave = "Back to the lantern",
	},
	bite = "It feels you move. Ring a bell first, or stand quite still.",
	last = "There's one more. It's loose, just behind the jaw, and it itches.",
	freed = "A hundred years it's been trying to scratch that.",
	home = "The bells go on for a while after you've gone. In a sort of order.",
	best_clean = "Never felt you once", best_free = "Pulled the scale that itched", best_some = "Brought scales up",
	award_last = "Scratched A Serpent's Itch", award_quiet = "Walks On Water, Quietly",
}
return Kit.mission({ id = "church", area = "Area_church", minutes = 7, combat = false, play = play, finish = reward })
