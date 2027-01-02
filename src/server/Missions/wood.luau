--!nonstrict
-- 2 THE WALKING WOOD. Owner: nights. One sentence: the trees only move when you look away, so get home without blinking. (talk/nights.md)
-- You stand in the heart of the wood with its heart in reach. Take it, and every tree wants it back. Half a minute of path that takes two: whatever you look at stands still, whatever you do not comes nearer.
-- Then the light goes out, and they do not even need you to look away. One of them only moves when you DO look at it. One of them is holding your lantern. And at the end they stop pretending, and run.
-- Not the same twice: where the trees stand, who hunts, which tricks are played at which bend. The wood has no edge: a tree left behind is ahead of you again.
-- Buttons: Cast = a flash, everything it lights stands still for a while · Jump = look behind you, at once (only a turn of the head: the server need not know).
-- Cues: wd_begin {trees, red}(keep) · wd_take {by} · gutter {t, time} (Missions/_wood_still) · wd_flash {by, at, dir, half, reach, sec, color, hit = {i}} · wd_grab {i, by, time} · wd_free {by, saved} · wd_heart {n}(keep)
--       wd_lamp {i, on}(keep) · wd_run {} (keep) · wd_in {by} · wd_shut {}(keep) · wd_small {}
-- Inputs: flash {dir}
-- Tree attributes: Scale, Red, Rooted (server time until which it is held), Hunt (it is after somebody: its eyes are open)
local Shared = game:GetService("ReplicatedStorage").Shared
local Kit = require("./_kit")
local Eyes = require("./_wood_eyes")
local Wood = require(Shared.night_wood)
local NightWand = require(Shared.NightWand)
local WandMath = require(Shared.WandMath)
local V3, FLAT = Vector3.new, Kit.FLAT
local MODEL, TALL = "night_tree", 33
local TUNE = { range = 80, slow = 5.2, quick = 8.6, calm = 2.1, reach = 4.9, hold = 1.5, holdHelp = 4.5, run = 14.6, runTime = 34, far = 58, idle = 45 }

local function reward(M)
	local d = M.data
	if not d.taken then return { success = false, materials = {} } end
	local n = d.pieces or 1
	return { success = d.home == true, materials = if d.home then { heartwood = n + (if d.how == "cruel" then 2 else 0), birch = 2, resin = 1 } else { birch = 1 }, best = if d.home then M:line(if n >= Wood.PIECES then "best_clean" elseif n >= 2 then "best_all" else "best_some") else nil }
end
local function play(M)
	local d = M.data
	local easy = M.ctx.mercy or 0
	local pts = { M:marker("Heart").Position }
	for i = 6, 1, -1 do table.insert(pts, M:marker("Path" .. i).Position) end
	local door = M:marker("Door")
	local inside = M:marker("Inside").Position
	table.insert(pts, door.Position)
	local trail = Wood.trail(pts)
	d.trail, d.pieces, d.grabs, d.taken = trail, Wood.PIECES, 0, false
	local heartAt = M:marker("HeartStone").Position

	-- ── the trees ──
	local trees = {}
	local function face(t, to) M.Actor.move(t.a, Kit.face(t.a.Position, to - t.a.Position)) end
	local function plant(i, at)
		local scale = M:rand(0.44, 0.6)
		local a = M:actor(MODEL, CFrame.new(M:ground(at)) * CFrame.Angles(0, M:rand(0, 6.28), 0), { Look = { scale = scale }, Anim = "rooted", Scale = scale }, nil, "tree" .. i)
		trees[i] = { i = i, a = a, scale = scale, r = 2.6, h = TALL * scale, root = 0, shy = 0, bold = M:rand(0.9, 1.12), seen = true }
	end
	local spots = {}
	for i = 1, 14 do spots[i] = M:marker("Tree" .. i).Position end
	spots = M:shuffle(spots)
	for i = 1, 13 do -- five about the dell, the others somewhere along the way
		local at
		if i <= 5 then
			local a = i / 5 * 6.28 + M:rand(-0.4, 0.4)
			local away = M:rand(22, 29)
			at = pts[1] + V3(math.cos(a), 0, math.sin(a)) * away
			local door = M:marker("Arrive1").Position
			for _ = 1, 8 do -- never on top of whoever arrives, nor between him and what he has come for
				local v, w = (pts[1] - door) * FLAT, (at - door) * FLAT
				local k = math.clamp(w:Dot(v) / math.max(v.Magnitude ^ 2, 1), 0, 1)
				if (w - v * k).Magnitude > 9 then break end
				a += 0.35
				at = pts[1] + V3(math.cos(a), 0, math.sin(a)) * away
			end
		else at = spots[i - 5] end
		plant(i, at + V3(0, 6, 0))
	end
	d.trees = trees
	local list = {}
	for i, t in trees do list[i] = t.a end
	M:keep("wd_begin", { trees = list })
	M:goal("take")

	local function lead() -- how far along the first of us is, and the last
		local a, b = 0, math.huge
		for _, p in M:up() do
			local s = trail.near(M:pos(p))
			a, b = math.max(a, s), math.min(b, s)
		end
		return a, if b == math.huge then 0 else b
	end
	local function seenBy(at, r, h) return Eyes.anyone(M, at, r or 2.6, h or 24, TUNE.range + 14) end
	-- the wood has no edge: a tree nobody sees, and too far behind to matter, is somewhere ahead
	local function recycle(t, s0, s1, side)
		for _ = 1, 12 do
			local at, dir = trail.at(M:rand(s0, s1))
			local out = V3(-dir.Z, 0, dir.X) * (if M:rand() < 0.5 then -1 else 1) * (side or M:rand(9, 20))
			local to = M:ground(at + out + V3(0, 8, 0), 6, 60)
			local clear = ((to - door.Position) * FLAT).Magnitude > 24
			for _, q in trees do if q ~= t and ((q.a.Position - to) * FLAT).Magnitude < 7 then clear = false end end
			local _, near = M:nearest(to)
			if clear and near > 24 and not seenBy(to) then
				M.Actor.move(t.a, CFrame.new(to) * CFrame.Angles(0, M:rand(0, 6.28), 0))
				M:anim(t.a, "rooted")
				t.pose = nil
				return true
			end
		end
		return false
	end

	-- ── how they walk ──
	local creakT = 0
	local GAP = math.min(3.2, TUNE.reach - 0.8) -- studs from the middle of a trunk to the man it wants
	local held = {} -- [player] = the tree that has him
	local function stop(t)
		if t.moving then M:anim(t.a, "frozen") end
		t.moving, t.v = false, 0
	end
	local function go(t, to, speed, dt, pd, look)
		local from, push = t.a.Position, Vector3.zero
		for _, o in trees do
			local v = (from - o.a.Position) * FLAT
			if o ~= t and v.Magnitude < 5.5 and v.Magnitude > 0.01 then push += v.Unit * (5.5 - v.Magnitude) end
		end
		if d.fire and d.fire.till > os.clock() then
			local v = (from - d.fire.at) * FLAT
			if v.Magnitude < 14 and v.Magnitude > 0.01 then push += v.Unit * (14 - v.Magnitude) * 2.5 end
		end
		-- half a ton of oak: it has to get going, every stride is a heave and a drag, and no two keep the same time
		t.v = (t.v or 0) + (speed - (t.v or 0)) * math.min(1, dt * (if d.phase == "run" then 5 else 3.4))
		local beat = (t.walked or 0) / (if d.phase == "run" then 6.6 else 4.2) * 6.283 + t.i * 1.9
		local pace = t.v * (1.14 + 0.3 * math.sin(beat) + 0.12 * math.sin(beat * 0.37 + t.i))
		M:step(t.a, to + push * 2, math.max(0.6, pace), dt, { turn = if d.phase == "run" then 7 else 5, look = look })
		local s = ((t.a.Position - from) * FLAT).Magnitude
		t.moving = s > 0.03
		t.walked = (t.walked or 0) + s
		-- the nearer it gets the less it troubles to look like a tree
		local pose = if d.phase == "run" then "run" elseif pd < 10 then "lash" elseif pd < 17 then "reach" else "creep"
		if pose == "lash" then pose = "reach" end
		if t.moving and t.a:GetAttribute("Anim") ~= pose then M:anim(t.a, pose) end
		if t.walked > 6 and os.clock() - creakT > 0.16 then
			t.walked, creakT = 0, os.clock()
			M:sound("creak", t.a.Position, { vol = 0.7, pitch = M:rand(0.55, 0.85) })
		end
	end
	local function letGo(p, saved)
		local t = held[p]
		if not t then return end
		held[p] = nil
		t.has = nil
		t.shy = os.clock() + 4
		M:anim(t.a, "hurt")
		M:hold(p, false)
		M:cue("wd_free", { by = p.UserId, saved = saved })
	end
	local graceT = {}
	local function grab(t, p)
		if held[p] or M:isHeld(p) then return end
		d.grabs += 1
		held[p], t.has = t, p
		stop(t)
		local v = (t.a.Position - M:feet(p)) * FLAT
		if v.Magnitude < GAP then -- he ran into its arms: it is still in front of him, not round him
			local look = p.Character and p.Character.PrimaryPart and p.Character.PrimaryPart.CFrame.LookVector * FLAT or Vector3.zAxis
			local at = M:feet(p) + Kit.unit(if v.Magnitude > 0.6 then v else look, Vector3.zAxis) * GAP
			M.Actor.move(t.a, t.a.CFrame.Rotation + V3(at.X, t.a.Position.Y, at.Z))
		end
		face(t, M:feet(p)) -- nose to nose
		M:anim(t.a, "reach")
		local others = 0
		for _, q in M:up() do if q ~= p and not held[q] then others += 1 end end
		local time = if others > 0 and d.phase ~= "run" then TUNE.holdHelp else TUNE.hold
		M:hold(p, true)
		M:cue("wd_grab", { i = t.i, by = p.UserId, time = time })
		M:sound("tree_groan", t.a.Position, { vol = 1, pitch = 1.15 })
		M:spawn(function()
			task.wait(time)
			if held[p] ~= t then return end -- somebody flashed it: it dropped him, and nothing is lost
			d.pieces = math.max(1, d.pieces - 1)
			M:keep("wd_heart", { n = d.pieces })
			M:toast("bite", "bad")
			letGo(p, false)
			local run = d.phase == "run"
			graceT[p] = os.clock() + (if run then 999 else 8) -- once is enough in the last run: after that they are at his heels, and only a man who stops is caught
			for _, q in trees do if ((q.a.Position - M:pos(p)) * FLAT).Magnitude < 45 then q.shy = os.clock() + (if run then 1.1 + (q.i % 3) * 0.3 else 7) end end
			if d.phase == "run" then -- thrown, and as it happens in the right direction
				local s = trail.near(M:pos(p))
				local at = trail.at(math.min(trail.total - 14, s + 22))
				M:warp(p, Kit.face(M:ground(at + V3(0, 8, 0), 6, 50), door.Position - at))
			else -- a little way back up the path, in a heap
				local s = trail.near(M:pos(p))
				local at = trail.at(math.max(8, s - 12))
				local ahead = trail.at(math.min(trail.total, s + 16))
				M:warp(p, Kit.face(M:ground(at + V3(0, 8, 0), 6, 50), ahead - at))
				for _, q in trees do
					local v = (q.a.Position - at) * FLAT
					if v.Magnitude < 26 then
						M.Actor.move(q.a, q.a.CFrame.Rotation + M:ground(at + Kit.unit(v) * 30 + V3(0, 8, 0), 6, 50))
						M:anim(q.a, "rooted")
					end
				end
			end
		end)
	end
	M:every(0.1, function(dt)
		local now, ups = os.clock(), M:up()
		if not d.taken or d.phase == "done" or #ups == 0 then return end
		local a = lead()
		local k = a / trail.total
		-- who hunts tonight: the nearest few to everybody, more of them the closer you are to home
		local want = {}
		local each = if d.phase == "run" then 7 else math.min(5, 1 + math.floor(k * 4.2) + (if d.stir and d.stir > now then 2 else 0)) - (if #ups > 2 then 1 else 0)
		for _, p in ups do
			if not held[p] then
				local l = {}
				for _, t in trees do if not want[t] and not t.has and not t.lamp then table.insert(l, { t, ((t.a.Position - M:feet(p)) * FLAT).Magnitude }) end end
				table.sort(l, function(x, y) return x[2] < y[2] end)
				for i = 1, math.min(each, #l) do want[l[i][1]] = p end
			end
		end
		for _, t in trees do
			local pos = t.a.Position
			local hunt = want[t] ~= nil
			if t.hunt ~= hunt then
				t.hunt = hunt
				t.a:SetAttribute("Hunt", hunt or nil)
			end
			if t.has then continue end
			local by = Eyes.anyone(M, pos, t.r, t.h, TUNE.range)
			local still = by ~= nil
			if d.phase == "run" then still = false end -- they have stopped pretending
			if t.red then -- the other way about: it only moves while somebody looks straight at it
				still = true
				for _, p in ups do if Eyes.sees(M, p, pos, t.r, t.h, TUNE.range) and Eyes.gaze(M, p, pos + V3(0, 7 * t.scale, 0)) > 0.94 then still = false end end
				if d.dark then still = true end
			end
			local rooted = t.root > now
			if by and not t.red then t.calm = now + TUNE.calm * (1 + 0.15 * easy) end -- a look lasts: it takes a moment to dare again
			if not still and not t.red and not d.dark and d.phase ~= "run" and now < (t.calm or 0) then still = true end
			if still or rooted then
				stop(t)
				continue
			end
			local p, pd = M:nearest(pos)
			if not p then continue end
			if t.lamp then continue end
			if t.shy > now then
				if pd < 24 then go(t, pos + Kit.unit((pos - M:feet(p)) * FLAT) * 10, 7, dt, 99) else stop(t) end
				continue
			end
			local q = want[t]
			if not q then
				t.moving = false
				if d.phase ~= "run" and pd > TUNE.far and not by and trail.near(pos) < a - 20 then recycle(t, a + 34, math.min(trail.total - 26, a + 80)) end
				continue
			end
			local h = M:feet(q)
			if ((h - inside) * FLAT).Magnitude < 9 then -- he is indoors: they stand about, and feel for the windows
				local v = (pos - inside) * FLAT
				if v.Magnitude > 15 then go(t, inside + Kit.unit(v) * 14, 12, dt, 12, inside) else stop(t) end
				continue
			end
			local dist = ((h - pos) * FLAT).Magnitude
			if dist > 95 and d.phase ~= "run" then
				if not by then recycle(t, a + 30, math.min(trail.total - 26, a + 75)) end
				continue
			end
			local speed = if d.phase == "run" then math.clamp(math.max(10, M:speed(q)) + (dist - (15 - 7.5 * math.clamp(1 - (trail.total - trail.near(h)) / 80, 0, 1)) - (t.i % 4) * 2.2) * 0.9, 8, 26) else (TUNE.slow + (TUNE.quick - TUNE.slow) * k) * t.bold
			if d.dark then speed *= 1.5 end
			if d.phase ~= "run" then speed = math.max(speed, if M:speed(q) > 9.5 then math.min(17, M:speed(q) * 1.3) else 0) end -- run, and so do they. In the last run they are always just behind, and nearer the nearer the door
			if t.red then speed = 6 end
			go(t, h + Kit.unit((pos - h) * FLAT, -t.a.CFrame.LookVector) * math.min(dist, GAP), speed * (1 - 0.08 * easy), dt, dist, h) -- up to his face, never through him
			if ((t.a.Position - h) * FLAT).Magnitude < TUNE.reach and (now > (graceT[q] or 0) or d.phase == "run" and M:speed(q) < 3 and now > (graceT[q] or 0) - 994) and not d.dark then -- its fingers are in your hair: half a second to turn round
				t.touch = (t.touch or 0) + dt
				if t.touch > (if d.phase == "run" then 0.1 else 0.55) then
					t.touch = 0
					grab(t, q)
				end
			else t.touch = 0 end
		end
	end)

	-- ── the wand: a flash, and what it lights stands still ──
	local ready = {}
	M:on("flash", function(p, v)
		local dir = v.dir
		if typeof(dir) ~= "Vector3" or dir.Magnitude < 0.5 or dir.Magnitude > 1.5 or dir ~= dir or held[p] or not M:isUp(p) or not d.taken then return end
		local w = M.ctx.wandOf and M.ctx.wandOf(p) or nil
		local pr = NightWand.of(w, w and WandMath.combat(w) or nil)
		local f = Wood.flash(pr)
		local now = os.clock()
		if now < (ready[p] or 0) - 0.3 then return end
		ready[p] = now + f.cool
		d.flashes = (d.flashes or 0) + 1
		local eye, hit = M:pos(p) + V3(0, 2, 0), {}
		local flat = Kit.unit(dir * FLAT)
		local cos = math.cos(math.rad(f.half))
		for _, t in trees do
			local to = (t.a.Position - eye) * FLAT
			local lit = to.Magnitude < f.reach and (to.Magnitude < 5 or Kit.unit(to):Dot(flat) > cos)
			if pr.trick == "jump" and to.Magnitude < 26 then lit = true end -- it jumps: behind you too
			if lit then
				local sec = f.sec * (1 + 0.12 * easy) * (if d.phase == "run" then 0.45 else 1)
				t.root = math.max(t.root, now + sec)
				t.a:SetAttribute("Rooted", workspace:GetServerTimeNow() + sec)
				table.insert(hit, t.i)
				if t.has then
					d.saves = (d.saves or 0) + 1
					graceT[t.has] = now + 3
					M:award(p, M:line("award_save"))
					letGo(t.has, true)
				end
				if t.red then t.shy = now + 9 end
				if pr.trick == "shake" and not t.has then M.Actor.move(t.a, t.a.CFrame.Rotation + M:ground(t.a.Position + Kit.unit(to) * 9 + V3(0, 8, 0), 6, 50)) end
				stop(t)
			end
		end
		if pr.trick == "burn" then d.fire = { at = M:feet(p), till = now + 7 } end
		M:cue("wd_flash", { by = p.UserId, at = eye, dir = dir, half = f.half, reach = f.reach, sec = f.sec, color = pr.color, hit = hit, trick = pr.trick })
	end)

	-- ── take it ──
	local t0 = 0
	while true do
		local dt = task.wait(0.1)
		t0 += dt
		local p, pd = M:nearest(heartAt)
		if p and pd < 6.5 then
			d.by = p
			break
		end
		if t0 > TUNE.idle then
			if #M:up() > 0 then M:goal("take") end
			t0 = 0
			d.asked = (d.asked or 0) + 1
			if d.asked >= 3 then return { success = false, materials = {} } end
		end
	end
	d.taken = true
	M:cue("wd_take", { by = d.by.UserId })
	M:keep("wd_heart", { n = d.pieces })
	M:sound("wood_crack", heartAt, { vol = 1, pitch = 0.6 })
	M:goal("home")
	M.prize = nil
	for _, t in trees do t.shy = os.clock() + 2.4 end
	task.wait(1.2)
	for i = 1, 5 do face(trees[i], heartAt) end -- all of them have turned round. Nobody saw it
	M:sound("tree_groan", pts[1], { vol = 1, pitch = 0.7 })

	-- ── what the wood does to you, a different hand every night ──
	local function dark(warn, time, fn)
		Eyes.gutter(M, warn, time, function(on)
			d.dark = on or nil
			d.stir = os.clock() + 5 -- the dark wakes more of them
			if fn then fn(on) end
		end)
	end
	local TRICK = {}
	function TRICK.blink() dark(1.5, M:rand(0.9, 1.4)) end
	function TRICK.blink3() -- three short ones, and each time they are nearer
		dark(1.4, 0.55)
		M:wait(0.8)
		dark(0.3, 0.5)
		M:wait(0.6)
		dark(0.3, 0.7)
	end
	function TRICK.ring() -- they are simply standing round you
		dark(1.3, 1, function(on)
			if not on then return end
			local ups = M:up()
			local p = ups[1] and ups[M:int(1, #ups)]
			if not p then return end
			local n, off = 0, M:rand(0, 6.28)
			for _, t in trees do
				if n < 7 and not t.has and not t.lamp then
					local a = off + n / 7 * 6.28
					n += 1
					local to = M:ground(M:feet(p) + V3(math.cos(a), 0, math.sin(a)) * M:rand(19, 24) + V3(0, 8, 0), 6, 60)
					M.Actor.move(t.a, Kit.face(to, M:feet(p) - to))
					M:anim(t.a, "reach")
					t.shy = os.clock() + 1.6
				end
			end
			M:sound("wight_grumble", M:pos(p), { pitch = 0.5, vol = 0.7 })
		end)
	end
	function TRICK.red() -- one of them has its eyes shut. Leave it that way
		for _, t in trees do if t.red then t.red = nil t.a:SetAttribute("Red", nil) end end
		local a = lead()
		local best = nil
		for _, t in trees do if not t.has and not t.lamp and not seenBy(t.a.Position) then best = t end end
		if not best then return end
		local at, dir = trail.at(math.min(trail.total - 40, a + 40))
		local to = M:ground(at + V3(-dir.Z, 0, dir.X) * (if M:rand() < 0.5 then -4.5 else 4.5) + V3(0, 8, 0), 6, 60)
		if seenBy(to) then return "again" end
		M.Actor.move(best.a, Kit.face(to, trail.at(a) - to))
		best.red = true
		best.a:SetAttribute("Red", true)
		M:anim(best.a, "rooted")
	end
	function TRICK.lamp() -- the next lantern along the way: something is holding it
		local a = lead()
		local best = nil
		for _, t in trees do if not t.has and not t.red and not seenBy(t.a.Position) then best = t end end
		if not best then return end
		local at, dir = trail.at(math.min(trail.total - 40, a + 52))
		local to = M:ground(at + V3(-dir.Z, 0, dir.X) * 3 + V3(0, 8, 0), 6, 60)
		if seenBy(to) then return "again" end
		M.Actor.move(best.a, Kit.face(to, trail.at(a) - to))
		best.lamp = true
		M:anim(best.a, "rooted")
		M:keep("wd_lamp", { i = best.i, on = true })
		M:spawn(function()
			local t1 = 0
			while t1 < 30 do
				t1 += task.wait(0.1)
				local _, pd = M:nearest(best.a.Position)
				if pd < 17 then break end
			end
			M:keep("wd_lamp", { i = best.i, on = false })
			M:sound("wind_gust", best.a.Position, { vol = 0.8 })
			dark(0.15, 1.2, function(on)
				if on then -- out goes the light. When yours comes back it is behind you
					local p = M:nearest(best.a.Position)
					if p then
						local look = Kit.unit(M:look(p) * FLAT)
						local q = M:ground(M:feet(p) - look * 13 + V3(0, 8, 0), 6, 60)
						M.Actor.move(best.a, Kit.face(q, M:feet(p) - q))
						M:anim(best.a, "reach")
						best.shy = os.clock() + 0.9
					end
				end
				best.lamp = nil
			end)
		end)
	end
	local hand = M:shuffle({ "blink", "ring", "red", "lamp", "blink3" })
	table.insert(hand, M:int(2, 6), M:pick({ "red", "blink", "ring" }))
	for i = #hand, 2, -1 do if hand[i] == hand[i - 1] then hand[i] = if hand[i] == "blink" then "blink3" else "blink" end end
	local stopAt = {}
	for i = 1, #hand do stopAt[i] = trail.total * (0.1 + 0.68 * (i - 1) / (#hand - 1)) + M:rand(-9, 9) end
	d.hand, d.played = hand, {}
	local nextOne, idle, lastA = 1, 0, 0
	while true do
		local dt = task.wait(0.1)
		local a = lead()
		if a > trail.total - 88 then break end
		idle = if a > lastA + 1 then 0 else idle + dt
		if a > lastA + 1 then lastA = a end
		if nextOne <= #hand and (a > stopAt[nextOne] or idle > 14) then
			idle = 0
			local name = hand[nextOne]
			if TRICK[name]() ~= "again" or (d.again or 0) > 12 then
				table.insert(d.played, name)
				nextOne += 1
				d.again = 0
			else d.again = (d.again or 0) + 1 end
		end
	end
	-- ── and then they stop pretending ──
	for _, t in trees do t.red, t.lamp = nil, nil t.a:SetAttribute("Red", nil) end
	M:keep("wd_lamp", nil)
	M:sound("birds_scatter", nil, { vol = 1 })
	dark(0.5, 1.3, function(on)
		if not on then return end
		local _, last = lead()
		local n = 0
		for _, t in trees do
			if not t.has then
				n += 1
				local at, dir = trail.at(math.max(2, last - 30 - (n % 3) * 9))
				local to = M:ground(at + V3(-dir.Z, 0, dir.X) * ((n - 7) * 5.5) + V3(0, 8, 0), 6, 60)
				M.Actor.move(t.a, Kit.face(to, door.Position - to))
				M:anim(t.a, "idle")
				t.shy, t.root = 0, os.clock() + 2.2
			end
		end
	end)
	M:keep("wd_run", {})
	M:goal("run")
	for i = 0, 2 do M:sound("tree_groan", trail.at(lead() - 30 + i * 6), { vol = 1, pitch = 0.6 + i * 0.25 }) end
	task.wait(0.9)
	d.phase = "run"
	for _, t in trees do t.root = 0 end
	local t1, wasIn = 0, {}
	while t1 < TUNE.runTime do
		t1 += task.wait(0.1)
		local out = 0
		for _, p in M:up() do
			if ((M:pos(p) - inside) * FLAT).Magnitude < 8.5 then
				if not wasIn[p] then
					wasIn[p] = true
					M:cue("wd_in", { by = p.UserId })
				end
			else out += 1 end
		end
		if out == 0 and #M:up() > 0 then break end
	end
	for _, p in M:up() do -- the last ones come in by the window
		if ((M:pos(p) - inside) * FLAT).Magnitude >= 8.5 then
			if held[p] then letGo(p, false) end
			M:hold(p, false)
			M:warp(p, Kit.face(M:ground(inside + V3(M:rand(-2, 2), 3, M:rand(-2, 2)), 1, 20), door.Position - inside))
			M:sound("explode", inside, { pitch = 1.4, vol = 0.6 })
		end
	end
	-- ── the door ──
	d.phase, d.home = "done", true
	M.prize = reward(M)
	M:solid(door * CFrame.new(0, 4.5, 0), V3(6, 10, 0.6), "Door")
	M:keep("wd_shut", { grabs = d.grabs, n = d.pieces })
	M:goal("shut")
	for _, t in trees do -- they stand all round it, very close, and very still
		if ((t.a.Position - inside) * FLAT).Magnitude > 60 then recycle(t, trail.total - 60, trail.total - 30) end
	end
	task.wait(4.2)
	M:toast(if d.pieces >= Wood.PIECES then "home_clean" elseif d.pieces > 1 then "home_all" else "home_some", "good")
	M:cue("wd_small", {})
	if d.grabs == 0 and M:up()[1] then M:award(M:up()[1], M:line("award_clean")) end
	M:grade({
		{ text = "Never touched", k = 1 - d.grabs / 4, w = 2, n = if d.grabs == 0 then "not once" else `grabbed {d.grabs}`, tip = "They only walk when you don't look: turn round before they are near" },
		{ text = "Heartwood brought home", k = (d.pieces or 0) / Wood.PIECES, n = `{d.pieces or 0} of {Wood.PIECES}`, tip = "A grab costs you a piece" },
		{ text = "Quick feet", k = 1 - (os.clock() - M.t0 - 150) / 150, n = `{math.floor((os.clock() - M.t0) / 60)}:{string.format("%02d", math.floor((os.clock() - M.t0) % 60))}`, tip = "Look back less often, and only for a blink" },
	})
	task.wait(5.4)
	local c = M:ask(d.by, "wood")
	M.prize = reward(M)
	M:cue("wd_choice", { how = c })
	if c == "kind" then
		M:flag("sapling", true) -- it stays: Pip finds it outside the baker's
		M:toast("stays", "good")
	else M:toast("out", "info") end
	task.wait(4)
	return reward(M)
end
Kit.Lines.text.wood = {
	goals = { take = "Take its heart", home = "Get the heart home", run = "RUN", shut = "" },
	ask = "It's about as high as your knee, and it's looking at the thing in your hand. It has walked all this way after it.",
	ask_kind = "Let it stay by the fire", ask_cruel = "Put it out, and keep splitting (2 more heartwood)",
	stays = "It puts its roots in the coal bucket and goes to sleep.",
	out = "You can hear it on the step for a while. Then you can hear all the others.",
	bite = "It took a bite of the heart back.",
	home_clean = "The whole heart, still beating. And something small has followed you in.",
	home_all = "Most of a heart. And something small has followed you in.",
	home_some = "One warm piece. And something small has followed you in.",
	best_clean = "Never touched by a tree", best_all = "Brought the heart home", best_some = "Brought a piece home",
	award_clean = "Eyes In The Back Of The Head", award_save = "Got Someone Out Of A Tree",
}
return Kit.mission({ id = "wood", area = "Area_wood", minutes = 7, combat = false, play = play, finish = reward })
