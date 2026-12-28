--!nonstrict
-- 2 THE WALKING WOOD. Owner: night. One sentence: follow the tree with the light in it; it only walks when nobody looks, and so do all the others. (talk/night.md)
-- Three beats: follow the light (look away and it goes) · draw the heartwood out of it, while the wood closes in behind your back · get it home, with every tree walking after it.
-- One button: point at a tree, press: your wand flashes, and it is rooted. No bars, no counting, no choice box. A tree that reaches you takes a lump back; root the thief and it drops it.
-- Cues: wo_begin {trees, heart, small} · wo_pull {k, by, back} · wo_open {actor, core}(keep) · wo_out · wo_grab(me) {at} · wo_seen {n} · wo_home       and pt_* (Missions/_point)
-- Actor attributes for the client: Seam ("warm" | nil), Rooted (server time until which it is held), Small, Scale, Caught
local Http = game:GetService("HttpService")
local Kit = require("./_kit")
local Eyes = require("./_wood_eyes")
local Point = require("./_point")
local V3, FLAT = Vector3.new, Kit.FLAT
local TUNE = {
	range = 80, lead = 15, near = 34, creep = 5.6, crowd = 6.6, chase = 10.2, fill = 11, reach = 5.4, grab = 9,
	root = 7, rootMore = 8, wide = 15, step = 12, pull = 12, lumps = 3, light = 17, late = 100,
}
local MODEL, TALL = "walking_tree", 33

local function reward(M)
	local d = M.data
	local n = 0
	for _, l in d.lumps or {} do if not l.lost then n += 1 end end
	local m = { birch = 1 + math.floor((d.stop or 0) / 3) }
	if n > 0 then
		m.heartwood = n + (if n == TUNE.lumps and (d.grabs or 0) == 0 then 1 else 0)
		m.resin = 1
	end
	return { success = n > 0, materials = m, best = n > 0 and M:line(if (d.grabs or 0) == 0 then "best_clean" elseif n == TUNE.lumps then "best_all" else "best_some") or nil }
end
local function play(M)
	local d = M.data
	local easy = M.ctx.mercy or 0
	local stops = {}
	for i = 1, 6 do stops[i] = M:marker("Path" .. i).Position end
	local heartAt = M:marker("Heart").Position
	stops[7] = heartAt
	local exit = M:marker("Exit").Position
	d.stop, d.phase, d.lumps, d.grabs, d.pull = 0, "follow", {}, 0, 0

	-- ── the trees ──
	local trees = {}
	local function plant(id, kind, cf)
		local scale = if kind == "small" then 0.17 elseif kind == "heart" then 0.78 else M:rand(0.66, 0.84)
		local a = M:actor(MODEL, CFrame.new(M:ground(cf.Position)) * cf.Rotation, { Look = { scale = scale, groups = if kind == "heart" then { seam = "on" } else nil }, Anim = "rooted", Scale = scale, Small = if kind == "small" then true else nil, Seam = if kind == "heart" then "warm" else nil }, nil, "tree" .. id)
		local t = { id = id, a = a, kind = kind, scale = scale, r = if kind == "small" then 1 else 3, h = TALL * scale, root = 0, shy = 0, walked = 0, seen = true, bold = M:rand(0.85, 1.15) }
		trees[id] = t
		return t
	end
	local spots = {}
	for i = 1, 14 do spots[i] = M:marker("Tree" .. i) end
	local function take(near)
		local best, bd = 1, math.huge
		for i, cf in spots do
			local dd = ((cf.Position - near) * FLAT).Magnitude
			if dd < bd then best, bd = i, dd end
		end
		return table.remove(spots, best)
	end
	local heart = plant(1, "heart", take(stops[1]))
	local small = plant(2, "small", take(M:marker("Arrive1").Position))
	for i, cf in spots do if i <= 11 then plant(i + 2, "walker", cf) end end
	d.trees, d.heart, d.small = trees, heart, small

	-- ── the wand ──
	local pullers = {}
	local P_free
	local function rooted(t) return t.root > os.clock() end
	local function drop(t) -- a thief lets go of what it took
		local l = t.lump
		if not l then return end
		t.lump = nil
		l.lost, l.thief = false, nil
		P_free(l, t.a.Position)
	end
	local function root(t, sec, p)
		if t.kind == "heart" then return end
		t.root = math.max(t.root, os.clock() + sec)
		t.a:SetAttribute("Rooted", workspace:GetServerTimeNow() + sec)
		M:anim(t.a, "frozen")
		t.moving, t.goal = false, nil
		drop(t)
	end
	local P
	P = Point.new(M, { reach = 62, hit = function(p, t, pr, _)
		if t.kind == "lump" then
			local l = d.lumps[t.lump]
			if not l or l.lost or P.by[t.id] then return nil end
			return P.lift(p, t.id) and { lift = true } or nil
		end
		local w = trees[t.tree]
		if not w then return nil end
		if t.kind == "heart" then
			if d.phase ~= "heart" then return nil end
			if ((M:pos(p) - heart.a.Position) * FLAT).Magnitude > 34 then return nil end
			pullers[p] = os.clock()
			d.idle = 0
			d.pull = math.min(1, d.pull + (0.55 + 1.2 * pr.force + (if pr.trick == "deep" then 0.4 else 0)) / TUNE.pull / math.max(1, pr.rate / 2) / (1 + 0.35 * (M:count() - 1)) * (1 + easy * 0.2))
			M:cue("wo_pull", { k = d.pull, by = p.UserId })
			return { pull = true }
		end
		-- a flash, and it stands. How long, how many and what else is the wand's business
		local now = os.clock()
		local sec = (TUNE.root + TUNE.rootMore * pr.force) * (if pr.neat then 1.3 else 1) * (if pr.trick == "deep" then 2 else 1) * (1 + 0.15 * easy)
		root(w, sec, p)
		d.flashes = (d.flashes or 0) + 1
		local also = {}
		local function near(r)
			local l = {}
			for _, q in trees do
				local dd = ((q.a.Position - w.a.Position) * FLAT).Magnitude
				if q ~= w and q.kind == "walker" and dd < r then table.insert(l, { q, dd }) end
			end
			table.sort(l, function(a, b) return a[2] < b[2] end)
			return l
		end
		if pr.wide > 0 then for _, q in near(TUNE.wide) do root(q[1], sec * 0.7, p) table.insert(also, q[1].id) end end
		if pr.trick == "jump" then
			local q = near(40)[1]
			if q then root(q[1], sec, p) table.insert(also, q[1].id) end
		elseif pr.trick == "shake" then
			for _, q in trees do if q.kind == "walker" and ((q.a.Position - M:pos(p)) * FLAT).Magnitude < 20 then q.shy = now + 5 table.insert(also, q.id) drop(q) end end
			M:cue("shake", { k = 0.2, time = 0.3 })
		elseif pr.trick == "burn" then
			w.fire = now + 14
			d.sparks = d.sparks or {}
			table.insert(d.sparks, { at = w.a.Position, till = now + 14 })
		elseif pr.trick == "light" then
			local out = Kit.unit((w.a.Position - M:feet(p)) * FLAT)
			Kit.Actor.move(w.a, w.a.CFrame - w.a.Position + M:ground(w.a.Position + out * TUNE.step), 0)
		end
		return { sec = sec, also = also, trick = pr.trick }
	end })
	d.P = P
	function P_free(l, at) -- a lump lies on the ground again, glowing
		local cf = CFrame.new(M:ground(at + V3(0, 3, 0), 3, 40) + V3(0, 0.6, 0))
		P.fly(l.id, cf, 0.6, 4)
		P.set(l.id, { on = true })
	end
	P.onLost = function(_, id)
		P.free(id)
		P.set(id, { on = true })
	end
	for _, t in trees do
		if t.kind ~= "small" then P.put("t" .. t.id, { actor = t.a, up = 6 * t.scale, r = 2.6 * t.scale, kind = t.kind, tree = t.id, on = t.kind == "walker" }) end
	end
	local list = {}
	for i, t in trees do list[i] = t.a end
	M:keep("wo_begin", { trees = list })
	P.spares(CFrame.new(M:ground(exit + V3(-3, 3, 0)) + V3(0, 3, 0)))
	M:goal("find")
	M:sound("tree_groan", stops[1], { vol = 0.5 })

	-- ── how they walk ──
	local creakT = 0
	local function go(t, to, speed, dt)
		local from, push = t.a.Position, Vector3.zero
		for _, o in trees do
			local v = (from - o.a.Position) * FLAT
			if o ~= t and v.Magnitude < 5 and v.Magnitude > 0.01 then push += v.Unit * (5 - v.Magnitude) end
		end
		for _, s in d.sparks or {} do -- sparks on the ground: round, not through
			local v = (from - s.at) * FLAT
			if s.till > os.clock() and v.Magnitude < 13 and v.Magnitude > 0.01 then push += v.Unit * (13 - v.Magnitude) * 2 end
		end
		local face = if t.kind == "heart" and M:nearest(from) then M:feet((M:nearest(from))) else nil
		local left = M:step(t.a, to + push * 2, speed, dt, { turn = 5, look = face })
		local s = ((t.a.Position - from) * FLAT).Magnitude
		t.walked += s
		t.moving = s > 0.05
		if t.moving then
			t.movedAt = os.clock()
			M:anim(t.a, "creep")
		end
		if t.walked > (if t.kind == "small" then 2.5 else 6) and os.clock() - creakT > 0.2 then
			t.walked, creakT = 0, os.clock()
			M:sound(if t.kind == "small" then "step_grass" else "creak", t.a.Position, { vol = if t.kind == "heart" then 0.8 else 0.6, pitch = if t.kind == "small" then 1.6 else M:rand(0.6, 0.85) })
		end
		return left
	end
	local function carried(p) for _, id in P.held(p) do return id end return nil end
	local function grab(t, p)
		d.grabs += 1
		t.shy = os.clock() + 9
		M:cueTo(p, "wo_grab", { at = t.a.Position })
		M:sound("tree_groan", t.a.Position, { vol = 1, pitch = 1.1 })
		M:push(p, Kit.unit((M:pos(p) - t.a.Position) * FLAT) * 34 + V3(0, 12, 0), 0.35)
		M:hurt(p, TUNE.grab * (1 - easy * 0.2), t.a.Position, { noward = true, sure = true })
		if d.phase == "heart" then
			d.pull = math.max(0, d.pull - 0.25)
			M:cue("wo_pull", { k = d.pull, by = 0, back = true })
		elseif d.phase == "home" then
			local id = carried(p)
			if id then -- it wants it back
				for _, l in d.lumps do
					if l.id == id then
						P.by[id] = nil
						l.lost, l.thief = true, t
						t.lump = l
						P.fly(id, t.a.CFrame * CFrame.new(0, 6 * t.scale, -2.2), 0.4, 1, true)
						P.set(id, { on = false })
					end
				end
				M:toast("thief", "bad")
			end
		end
	end
	local caught = 0
	local function tick(dt)
		local now, ups = os.clock(), M:up()
		local want = {}
		if d.stop >= 1 and d.phase ~= "done" then -- whom does each one want? the nearest few to every person
			local each = (if d.phase == "home" then 4 elseif d.phase == "heart" then 3 elseif d.stop >= 4 then 3 else 2) - (if #ups > 2 then 1 else 0)
			for _, p in ups do
				local l = {}
				for _, t in trees do
					if t.kind == "walker" and t.shy < now and not want[t] and not rooted(t) and not t.lump then table.insert(l, { t, ((t.a.Position - M:feet(p)) * FLAT).Magnitude }) end
				end
				table.sort(l, function(a, b) return a[2] < b[2] end)
				for i = 1, math.min(each, #l) do want[l[i][1]] = p end
			end
		end
		for _, t in trees do
			local pos = t.a.Position
			local by, bd = Eyes.anyone(M, pos, t.r, t.h, TUNE.range)
			if by and t.kind == "heart" and #ups > 2 then -- four pairs of eyes are nearly everywhere: the light only minds when half of you look AT it
				local at = 0
				for _, p in ups do if Eyes.sees(M, p, pos, t.r, t.h, TUNE.range) and Eyes.gaze(M, p, pos + V3(0, 5, 0)) > 0.94 then at += 1 end end
				if at * 2 < #ups then by = nil end
			end
			if by or rooted(t) then
				if not t.seen then
					t.seen = true
					if t.a:GetAttribute("Anim") == "creep" then M:anim(t.a, "frozen") end
					if t.kind == "small" and t.moving and bd < 26 and now - (d.smallT or -9) > 7 then -- it is not good at this
						d.smallT = now
						caught += 1
						t.a:SetAttribute("Caught", caught)
						M:cue("wo_seen", { n = caught })
						if caught <= 2 then M:toast("small" .. caught, "info") end
					end
				end
				t.moving = false
				continue
			end
			t.seen, t.moving = false, false
			if t.movedAt and now - t.movedAt > 5 and t.a:GetAttribute("Anim") ~= "rooted" then M:anim(t.a, "rooted") end
			local p, pd = M:nearest(pos)
			if not p then continue end
			local out = Kit.unit((pos - M:feet(p)) * FLAT)
			if t.kind == "heart" then
				local to = stops[d.stop + 1]
				if d.phase == "follow" and to then
					if d.lead or pd < TUNE.near then
						d.lead = true
						if go(t, to, (TUNE.lead + easy * 2) * (1 + 0.4 * (M:count() - 1)), dt) < 1.5 then
							d.stop += 1
							d.lead = false
							if d.stop == 1 then M:goal("follow") end
						end
					end
				elseif d.phase == "done" then go(t, M:ground(exit + Kit.unit((heartAt - exit) * FLAT) * 21), 14, dt) end
			elseif t.kind == "small" then
				if pd > 8 then go(t, M:feet(p) - (M:look(p) * FLAT) * 7, if pd > 40 then 18 else 11, dt) end
			elseif t.shy > now then go(t, pos + out * 12, 8, dt)
			elseif d.phase == "done" then
				local v = (pos - exit) * FLAT
				if v.Magnitude > TUNE.light + 6 then go(t, exit + Kit.unit(v) * TUNE.light, 12, dt) end
			elseif t.lump then go(t, heartAt, 5, dt) -- off home with it, at a walk
			elseif want[t] then
				local q = want[t]
				local h = M:feet(q)
				if ((h - exit) * FLAT).Magnitude < TUNE.light - 3 then -- the lantern: none of them likes it
					if pd < TUNE.light then go(t, pos + out * 8, 6, dt) end
					continue
				end
				local speed = (if d.phase == "home" then TUNE.chase elseif d.phase == "heart" then TUNE.crowd else TUNE.creep) * t.bold * (1 - easy * 0.12)
				local to = h
				if d.phase == "home" and t.id % 2 == 0 and ((h - exit) * FLAT).Magnitude > 45 and pd > 20 then -- half of them are not behind you. They are ahead
					to = h + Kit.unit((exit - h) * FLAT) * 24
				end
				go(t, to, speed, dt)
				if ((t.a.Position - h) * FLAT).Magnitude < TUNE.reach and now - (t.grabT or -9) > 3 and now - (d.graced and d.graced[q] or -9) > 5.5 then
					t.grabT = now
					d.graced = d.graced or {}
					d.graced[q] = now
					grab(t, q)
				end
			elseif pd > 44 then go(t, M:feet(p) + out * 30, TUNE.fill, dt) end -- the wood keeps you company
		end
		-- a kind word when everybody is staring at the light
		if d.phase == "follow" then
			d.stare = if heart.seen and select(2, M:nearest(heart.a.Position)) < TUNE.near then (d.stare or 0) + dt else math.max(0, (d.stare or 0) - dt * 2)
			if d.stare > 6 then
				d.stare = -8
				M:goal("stuck")
				M:spawn(function()
					M:wait(6)
					if d.phase == "follow" then M:goal("follow") end
				end)
			end
		end
	end
	M:every(0.1, tick)

	-- ── 1 follow ──
	M:waitFor(function() return d.stop >= 7 end, 200)
	if d.stop < 7 then
		for _ = 1, 400 do -- it has waited long enough, and goes by itself
			if d.stop >= 7 then break end
			local to = stops[d.stop + 1]
			if M:step(heart.a, to, 22, 0.1, { turn = 5 }) < 1.5 then d.stop += 1 end
			task.wait(0.1)
		end
	end
	-- ── 2 the heartwood ──
	d.phase = "heart"
	M:sound("tree_groan", heartAt)
	M:goal("heart")
	M:anim(heart.a, "offer")
	local core = M:actor("night_billet_heart", heart.a.CFrame * CFrame.new(0.3, 5 * heart.scale, 0), { Look = { scale = 0.75 } }, nil, "core")
	M:keep("wo_open", { actor = heart.a, core = core })
	P.set("t1", { on = true, r = 2.4 })
	d.idle = 0
	while d.pull < 1 do
		d.idle += task.wait(0.1)
		if d.idle > TUNE.late then break end -- it gives up waiting, and holds the thing out anyway
	end
	if d.pull < 0.05 then -- nobody came
		M:goal("leave")
		M.prize = reward(M)
		return M.prize
	end
	d.phase = "home"
	P.set("t1", { on = false })
	M:keep("wo_open", nil)
	M:cue("wo_out", { actor = heart.a })
	core:Destroy()
	heart.a:SetAttribute("Seam", nil)
	heart.a:SetAttribute("Look", Http:JSONEncode({ scale = heart.scale, groups = { seam = "off" } }))
	M:sound("heal", heartAt)
	M:sound("tree_split", heartAt, { vol = 0.6 })
	M:fx("embers", CFrame.new(heart.a.Position + V3(0, 5, 0)), { size = 1.4 })
	local front = Kit.unit(heart.a.CFrame.LookVector * FLAT)
	for i = 1, TUNE.lumps do -- it breaks into three, warm as loaves
		local side = front:Cross(Vector3.yAxis) * (i - 2) * 2.6
		local a = M:actor("night_billet_heart", CFrame.new(heart.a.Position + V3(0, 5, 0)), { Look = { scale = 0.42 } }, nil, "heartwood" .. i)
		local l = { id = "l" .. i, a = a, i = i, lost = false }
		d.lumps[i] = l
		P.put(l.id, { actor = a, r = 0.9, kind = "lump", lump = i, on = false })
		P.fly(l.id, CFrame.new(M:ground(heart.a.Position + front * 6 + side + V3(0, 3, 0)) + V3(0, 0.6, 0)), 0.8, 3)
	end
	M.prize = reward(M)
	task.wait(0.9)
	-- whoever drew it out carries it: no picking up in the dark with your back turned
	local who = {}
	for p, t in pullers do if os.clock() - t < 20 and M:isUp(p) then table.insert(who, p) end end
	if #who == 0 then who = M:up() end
	for i, l in d.lumps do
		P.set(l.id, { on = true })
		if #who > 0 then P.lift(who[(i - 1) % #who + 1], l.id) end
	end
	M:ally("wood", "kind")
	M:goal("home")
	for _, t in trees do t.shy = os.clock() + 1.5 end
	M:sound("creak", heartAt, { pitch = 0.5, vol = 1 })

	-- ── 3 home ──
	M:every(0.1, function()
		for _, l in d.lumps do
			local t = l.thief
			if t then Kit.Actor.move(l.a, t.a.CFrame * CFrame.new(0, 6 * t.scale, -2.2), 0) end
		end
		M.prize = reward(M)
	end)
	local t0 = os.clock()
	while os.clock() - t0 < 150 do
		task.wait(0.2)
		local all, far, loose = M:up(), 0, 0
		for _, p in all do if ((M:pos(p) - exit) * FLAT).Magnitude > TUNE.light - 3 then far += 1 end end
		for _, l in d.lumps do if not l.lost and not P.by[l.id] and ((l.a.Position - exit) * FLAT).Magnitude > TUNE.light then loose += 1 end end
		if far == 0 and #all > 0 and loose == 0 then break end
	end
	for _, l in d.lumps do if not P.by[l.id] and ((l.a.Position - exit) * FLAT).Magnitude > TUNE.light then l.lost = true end end
	local kept = 0
	for _, l in d.lumps do if not l.lost then kept += 1 end end
	if kept == 0 and #M:up() > 0 then -- it is a tree, not a miser
		local l = d.lumps[1]
		if l.thief then l.thief.lump = nil end
		l.lost, l.thief = false, nil
		P.set(l.id, { on = true })
		P.fly(l.id, CFrame.new(M:ground(exit + Kit.unit((heartAt - exit) * FLAT) * 6 + V3(0, 3, 0)) + V3(0, 0.6, 0)), 1.2, 6)
		M:toast("pity", "good")
	end
	d.phase = "done"
	M.prize = reward(M)
	M:goal("done")
	M:cue("wo_home", {})
	M:sound("tree_groan", exit + V3(0, 10, -20), { vol = 0.5, pitch = 1.2 })
	task.wait(3)
	if ((small.a.Position - exit) * FLAT).Magnitude < 70 then
		M:flag("sapling", true) -- Pip finds it outside the baker's
		M:toast("small_home", "good")
		local p = M:nearest(exit)
		if p then M:award(p, M:line("award_small")) end
	end
	if d.grabs == 0 and M:up()[1] then M:award(M:up()[1], M:line("award_clean")) end
	task.wait(1.5)
	P.dawn(exit + V3(0, 3, 0), "home_" .. (if kept == TUNE.lumps then "all" else "some"))
	return M.prize
end
Kit.Lines.text.wood = {
	goals = {
		find = "Find the tree with a light in it",
		follow = "Follow the light. It only walks when nobody looks. So do the others",
		stuck = "It won't move while you watch it. Look away",
		heart = "Draw the heartwood out. Watch your back",
		home = "Back to the lantern. They want it back",
		done = "They won't come into the light",
		leave = "It shuts itself up again. Back to the lantern",
	},
	small1 = "A very small tree has been caught on one root. It's wobbling.",
	small2 = "The small one again. It's pretending to be further away.",
	thief = "It took a piece back! Root it, and it lets go",
	pity = "One of them comes to the edge of the light, and rolls you a piece.",
	small_home = "The small one is standing by the lantern. It seems to think it's coming.",
	home_all = "Three warm pieces, and every tree in the wood watching you go.",
	home_some = "Still warm. The wood has kept its share.",
	best_clean = "Never touched by a tree", best_all = "Brought all three pieces home", best_some = "Brought heartwood home",
	award_small = "Was Followed Home", award_clean = "Eyes In The Back Of The Head",
}
return Kit.mission({ id = "wood", area = "Area_wood", minutes = 6, combat = false, play = play, finish = reward })
