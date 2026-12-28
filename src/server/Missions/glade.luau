--!nonstrict
-- 4 THE UNICORN'S TRIAL. It does what you do.  find → dance (walk when it walks, stop when it stops, and it comes closer) → guard (bushes with boots) → two (the lights gutter and there are two of them) → touch → given or cut.  Owner: missions.
-- The two at the water: three signs are dealt, quiet (no hoofbeats), absent (no light of it on the water), quick (it moves the same instant you do; a live one needs a moment). The wrong one has one or two of them, the real one none.
--   one thing wrong is enough: the real one has nothing wrong with it. Send the wrong one away → a second hair. Give it your hand → it's a glove, and you've met one of the Hushed.
-- Kept in flags.unicornTrial = { n, two = "spotted"|"right"|"fooled", strikes }, flags.allies.unicorn = "kind" | "wronged", flags.hushedTip = { sign, day } when spotted.
-- Cues: gl_begin{actor,centre} gl_score{segs={{t,on}}} gl_calm{on} gl_bush{actor} gl_net{actor,on} gl_two{real,wrong,centre} gl_twoEnd gutter gl_hand(me){t0,at,side,ok,k|off} gl_given gl_taken      Inputs: hand {on}
-- Actor attributes for the client: Quiet, Absent (drawn, not explained)
local Kit = require("./_kit")
local Foes = require("./_foes")
local Eyes = require("./_wood_eyes")
local Actor, Combat = Kit.Actor, Kit.Combat
local V3, FLAT = Vector3.new, Kit.FLAT
local TUNE = {
	near = 50, walk = 2.2, run = 12.5, grace = 0.6, gain = 0.034, loss = 0.03, far = 32, close = 10, -- dance
	bush = 3.1, throw = 9, start = 42, gap = 8, nerve = 0.05, -- guard
	wait = 70, -- two
	hand = 5.5, aim = 7.5, -- touch: seconds, degrees
}
Kit.Lines.text.glade = require("./_glade_words")

local function reward(M)
	local d = M.data
	if d.way == "given" then
		local two = d.two == "spotted" or (d.strikes == 0 and d.two == "right")
		return { success = true, materials = { unicorn_given = if two then 2 else 1, moonwater = 1 }, best = M:line(if d.two == "spotted" then "best_spotted" else "best_given") }
	elseif d.way == "taken" then return { success = true, materials = { unicorn_taken = 2, moonwater = 1 }, best = M:line("best_taken") } end
	return { success = false, materials = if (d.trust or 0) > 0.5 or d.guarded then { moonwater = if d.guarded then 2 else 1 } else {} }
end
local function play(M)
	local d = M.data
	local easy = M.ctx.mercy or 0
	local ally = M.flags.allies and M.flags.allies.unicorn
	local mem = table.clone(M.flags.unicornTrial or { n = 0 })
	mem.n += 1
	M:flag("unicornTrial", mem)
	local C = M:marker("Pool").Position
	local spots = M:markers("Unicorn", 8)
	d.trust, d.strikes, d.nerve = if ally == "kind" then 0.45 elseif ally == "wronged" then 0 else 0.12, 0, 1
	local uni = M:actor("unicorn", spots[math.min(4, #spots)], { Anim = "graze", Trust = d.trust }, nil, "unicorn")
	d.uni = uni
	local function look(p, a) (a or uni):SetAttribute("LookAt", p and M:pos(p) + V3(0, 1.5, 0) or nil) end
	local function setTrust(v)
		d.trust = math.clamp(v, 0, 1)
		uni:SetAttribute("Trust", math.floor(d.trust * 20 + 0.5) / 20)
	end
	local function dist(p, a) return ((M:pos(p) - (a or uni).Position) * FLAT).Magnitude end
	local function ring(v, k0, k1) -- keeps a point out of the water and inside the trees
		local x, z = (v.X - C.X) / 45, (v.Z - C.Z) / 34
		local k = math.sqrt(x * x + z * z)
		if k < 0.01 then return C + V3(45 * k0, 0, 0) end
		local w = math.clamp(k, k0, k1) / k
		return V3(C.X + x * w * 45, v.Y, C.Z + z * w * 34)
	end
	local calm = true
	local function setCalm(on) -- calm: hands empty, a wand is an insult
		calm = on
		M:keep("gl_calm", { on = on })
	end
	M:onCast(function(p)
		if not calm or d.way or not uni.Parent then return end
		if d.phase == "guard" then d.nerve -= 0.14 elseif dist(p) < 90 then d.spook = "cast" end
	end)
	M:keep("gl_begin", { actor = uni, centre = C })
	setCalm(true)

	-- ── it leaves, for now ──
	local function bolt(why)
		d.spook = nil
		d.strikes += 1
		setTrust(d.trust - 0.3 + easy * 0.05)
		M:toast("spook_" .. why, "bad")
		M:sound("unicorn_neigh", uni.Position)
		M:anim(uni, "startle")
		M:cue("shake", { k = 0.15, time = 0.3 })
		look(nil)
		M:wait(0.45)
		local best, far = spots[1], -1
		for _, s in spots do
			local _, dd = M:nearest(s.Position)
			if dd < 500 and dd > far then best, far = s, dd end
		end
		M:anim(uni, "bolt")
		local t = 0
		while t < 5 and M:step(uni, best.Position, 25, 0.06, { turn = 9 }) > 1.5 do t += M:wait(0.06) end
		M:anim(uni, "alert")
		if d.strikes > 3 + easy then
			d.lost = true
			M:wait(0.6)
			M:anim(uni, "walk")
			t = 0
			local out = uni.Position + Kit.unit((uni.Position - C) * FLAT) * 30
			while t < 4 do
				M:step(uni, out, 7, 0.06)
				t += M:wait(0.06)
			end
			M:fx("sparkle", CFrame.new(uni.Position + V3(0, 5, 0)))
			uni:Destroy()
			M:toast("gone", "bad")
			return false
		end
		return true
	end

	-- ── walk when it walks ──
	local function dance(goalKey)
		d.phase = "dance"
		M:goal(goalKey)
		local segs, said, runT, warned = {}, if d.trust > 0.45 then 1 else 0, 0, -9
		local turn = if M:rand() < 0.5 then 1 else -1
		local function restart()
			local t = workspace:GetServerTimeNow() + 1.2
			segs = { { t = t - 6, on = false }, { t = t, on = true } }
		end
		restart()
		d.segs = segs
		while d.trust < 1 do
			local dt = M:wait(0.1)
			local now = workspace:GetServerTimeNow()
			if d.spook then
				if not bolt(d.spook) then return false end
				M:goal("again")
				restart()
				runT = 0
			end
			local last = segs[#segs]
			if last.t < now + 4.5 then
				table.insert(segs, { t = last.t + (if last.on then M:rand(2.6, 3.9) else M:rand(1.6, 2.5) + easy * 0.2), on = not last.on })
				while #segs > 7 do table.remove(segs, 1) end
				d.segs = segs
				M:keep("gl_score", { segs = segs })
			end
			local cur = segs[1]
			for _, s in segs do if s.t <= now then cur = s end end
			local settled = now - cur.t > TUNE.grace
			-- how well are we being it?
			local n, good, running = 0, 0, false
			for _, p in M:up() do
				local dd = dist(p)
				if dd < TUNE.near + 10 and M:speed(p) > TUNE.run then running = true end
				if dd < TUNE.near then
					n += 1
					if (M:speed(p) > TUNE.walk) == cur.on then good += 1 end
				end
			end
			runT = if running then runT + dt else math.max(0, runT - dt)
			if runT > 0.25 and now - warned > 7 then
				warned = now
				M:toast("run_warn", "bad")
				M:sound("unicorn_snort", uni.Position)
				M:anim(uni, "startle")
			elseif runT > 1.1 then d.spook = "run" end
			if n > 0 and settled and not running then
				local k = good / n
				setTrust(d.trust + dt * (TUNE.gain * (1 + easy * 0.2) * k - TUNE.loss * (1 - k) * (if ally == "wronged" then 1.4 else 1)))
				d.match = k
			end
			M:bars({ { label = "Its trust", value = d.trust, max = 1, color = "#cfe0ff" } })
			local s = if d.trust > 0.75 then 2 elseif d.trust > 0.4 then 1 else 0
			if s > said then
				said = s
				M:toast(if s == 2 then "t75" else "t40", "good")
				M:sound("unicorn_chime", uni.Position, { vol = 0.7 })
			end
			local p = M:nearest(uni.Position)
			if p then
				look(p)
				local from = (uni.Position - M:pos(p)) * FLAT
				if cur.on and from.Magnitude < 90 then -- circles you, a little closer every time
					local r = Kit.lerp(TUNE.far, TUNE.close, d.trust)
					local a = Kit.unit(from)
					local w = turn * 0.45
					local to = M:pos(p) + V3(a.X * math.cos(w) - a.Z * math.sin(w), 0, a.X * math.sin(w) + a.Z * math.cos(w)) * r
					M:step(uni, ring(to, 0.72, 1.4), if from.Magnitude > r + 14 then 7.5 else 5, dt)
					M:anim(uni, if d.trust > 0.6 then "approach" else "walk")
				else
					M:step(uni, uni.Position, 0, dt, { look = M:pos(p), turn = 2 })
					if runT == 0 then M:anim(uni, "alert") end
				end
			end
		end
		M:keep("gl_score", nil)
		M:cue("gl_score", { segs = {} })
		M:bars({})
		return true
	end

	-- ── shrubbery ──
	local function guard()
		d.phase = "guard"
		d.nerve = 1
		M:goal("guard")
		M:toast("bushes", "info")
		M:anim(uni, "graze")
		look(nil)
		local home = uni.Position
		local all = {}
		local n = 2 + M:count()
		local ends = M:shuffle(M:markers("Hide", 6))
		for _, m in M:markers("Poacher", 4) do table.insert(ends, m) end
		local around = {}
		for _, m in ends do -- all start the same walk away, wherever it happens to stand
			local v = Kit.unit((m.Position - home) * FLAT)
			local ok = true
			for _, o in around do if v:Dot(o) > 0.9 then ok = false end end
			if ok then table.insert(around, v) end
		end
		local lines = M:shuffle(Kit.Lines.text.glade.caught)
		local caught = 0
		local function leave(b, loud)
			if b.done then return end
			b.done = true
			if b.h then b.h.destroy() end
			b.e:remove()
			caught += 1
			local at = b.a.CFrame
			M:fx("leafburst", at + V3(0, 2, 0), {})
			M:cue("gl_bush", { actor = b.a, gone = true })
			b.a:Destroy()
			local man = M:actor("customer", at, { Look = Foes.TRAPPER_LOOK, Mood = "nervous", Anim = "nervous" }, nil, "poacher")
			if b.netted then
				b.netted = false
			end
			M:spawn(function()
				if not loud then
					M:say("them", lines[(caught - 1) % #lines + 1], { raw = true, actor = man, wait = 0.55 })
				else M:toast("blasted", "bad") end
				M:anim(man, "run")
				local off, t = man.Position + Kit.unit((man.Position - home) * FLAT) * 50, 0
				while t < 4 and man.Parent do
					M:step(man, off, 13, 0.06)
					t += M:wait(0.06)
				end
				man:Destroy()
			end)
		end
		local function bush(real, v, far)
			local at = M:ground(ring(home + v * far, 0.75, 2.4))
			local a = M:actor(M:pick({ "bush_a", "bush_b" }), Kit.face(at, -v), { Look = { scale = if real then 1.15 else 1 } }, nil, "bush")
			local b: any = { a = a, real = real, t = M:rand(0, 2) }
			b.h = M:prompt(a, { action = "Tap it on the shoulder", object = "A bush", hold = 0.4, dist = 9 }, function(p)
				if b.done then return end
				if real then
					if not d.bushAward then
						d.bushAward = true
						M:award(p, M:line("award_bush"))
					end
					d.tapped = (d.tapped or 0) + 1
					M:sound("step_grass", a.Position)
					leave(b, false)
				else
					M:toast("decoy", "info")
					b.h.enable(false)
				end
			end)
			b.e = Combat.enemy(a, { thing = true, radius = 2.2, height = 2, onHit = function()
				d.nerve -= 0.12
				if real then leave(b, true) end
			end })
			table.insert(all, b)
			if real then M:cue("gl_bush", { actor = a }) end
			return b
		end
		for i = 1, 3 do bush(false, around[(i + 1) % #around + 1], M:rand(20, 30)) end
		local sent, nextT, sneezed, t, snare = 0, 0, false, 0, nil
		while (caught < n) and t < 100 do
			local dt = M:wait(0.1)
			t += dt
			nextT -= dt
			if sent < n and nextT <= 0 then
				sent += 1
				nextT = TUNE.gap + easy
				bush(true, around[(sent * 2 - 1) % #around + 1], TUNE.start)
			end
			if not sneezed and sent >= 2 and t > TUNE.gap + 4 then
				sneezed = true
				M:toast("sneeze", "info")
				M:sound("cat_hiss", home, { pitch = 1.6, vol = 0.5 })
			end
			for _, p in M:up() do
				if dist(p) < 26 and M:speed(p) > TUNE.run then d.nerve -= dt * 0.16 end
			end
			for _, b in all do
				if b.real and not b.done and not b.netted then
					b.t += dt
					local left = ((home - b.a.Position) * FLAT).Magnitude
					if left < TUNE.throw then
						if not snare then
							b.netted = true
							snare = b
							d.snared = true
							M:toast("netted", "bad")
							M:sound("whoosh", b.a.Position)
							M:wait(0.7)
							if b.done then snare, d.snared = nil, false continue end
							M:anim(uni, "snared")
							M:sound("unicorn_neigh", home)
							M:keep("gl_net", { actor = uni, on = true })
							M:goal("net")
							b.cut = M:prompt(CFrame.new(home + V3(0, 3, 0)), { action = "Cut the net", object = "Tarred string", hold = 1.2, dist = 10 }, function(p)
								if snare ~= b then return end
								snare, d.snared = nil, false
								b.cut.destroy()
								d.nerve = math.min(1, d.nerve + 0.2)
								M:keep("gl_net", nil)
								M:cue("gl_net", { actor = uni, on = false })
								M:toast("cut", "good")
								M:sound("rope_snap", home)
								M:anim(uni, "alert")
								leave(b, false)
								M:goal("guard")
							end)
						end
					elseif b.t % 2.4 < 1.5 then
						if M:step(b.a, home, TUNE.bush * (1 - easy * 0.1) * (0.6 + 0.8 * math.abs(math.sin(b.t * 5))), dt, { turn = 2 }) and b.t % 0.6 < dt then M:sound("step_grass", b.a.Position, { vol = 0.7 }) end
					end
				end
			end
			if d.snared then
				d.nerve -= dt * TUNE.nerve * (1 - easy * 0.15)
				if snare and snare.done then -- somebody dealt with the man first: he took his net with him
					if snare.cut then snare.cut.destroy() end
					snare, d.snared = nil, false
					M:keep("gl_net", nil)
					M:cue("gl_net", { actor = uni, on = false })
					M:anim(uni, "alert")
					M:goal("guard")
				end
			else
				d.nerve = math.min(1, d.nerve + dt * 0.012)
				M:anim(uni, if d.nerve < 0.55 then "alert" else "graze")
			end
			M:bars({ { label = "Its nerve", value = math.max(0, d.nerve), max = 1, color = if d.nerve < 0.4 then "#c9564a" else "#cfe0ff" } })
			if d.nerve <= 0 then break end
		end
		for _, b in all do
			if b.cut then b.cut.destroy() end
			if not b.done then
				b.done = true
				b.h.destroy()
				b.e:remove()
				if b.real then b.a:Destroy() end
			end
		end
		M:keep("gl_net", nil)
		M:cue("gl_net", { actor = uni, on = false })
		d.snared = false
		M:bars({})
		if d.nerve <= 0 then
			if not bolt("nerve") then return false end
			setTrust(math.max(d.trust, 0.6))
			return dance("again")
		end
		d.guarded = true
		M:toast("guard_done", "good")
		M:anim(uni, "alert")
		M:wait(3)
		return true
	end

	-- ── and then there are two ──
	local function fooled(p, wrong)
		d.two = "fooled"
		if p and M:isUp(p) then
			M:hold(p, true)
			M:step(wrong, wrong.Position, 0, 1, { look = M:pos(p), turn = 9 })
			M:anim(wrong, "touch")
			M:toast("wrong", "bad")
			M:sound("heartbeat_loop", wrong.Position, { vol = 0.8 })
			M:cueTo(p, "look", { at = wrong.Position + V3(0, 4, 0), time = 0.6 })
			M:wait(2.2)
			M:hold(p, false)
		end
		M:cue("gl_twoEnd", {})
		local at = wrong.CFrame
		Eyes.gutter(M, 0.3, 1.1, function(on)
			if not on then return end
			M:sound("hushed_reveal", at.Position)
			wrong:Destroy()
			if p and M:isUp(p) then M:hurt(p, 16, at.Position, { noward = true, sure = true }) end
			look(nil)
			uni.CFrame = Kit.face(M:ground(spots[M:int(1, #spots)].Position), at.LookVector) -- gone, and quite right
		end)
		setCalm(false)
		M:goal("foes")
		local around = {}
		for i = 0, 2 do around[i + 1] = Kit.face(M:ground(ring(at.Position + V3(i * 6 - 6, 0, i * 4 - 4), 0.7, 1.4)), -at.LookVector) end
		Foes.waitClear(M, Foes.wave(M, around, { { "hushed", 1.6 } }, { hp = 0.85 - easy * 0.1, rise = false }), 70)
		if #M:up() == 0 then return end
		setCalm(true)
		M:toast("wrong_after", "info")
		M:wait(1.5)
	end
	local function two()
		d.phase = "two"
		local p0 = M:nearest(uni.Position) or M:players()[1]
		local th = 0
		if p0 then
			local v = M:pos(p0) - C
			th = math.atan2(v.Z / 34, v.X / 45)
		end
		local function shore(a, k) return V3(C.X + math.cos(a) * 45 * k, C.Y + 1, C.Z + math.sin(a) * 34 * k) end
		local wrong
		local signs = M:shuffle({ "quiet", "absent", "quick" })
		local both = M:rand() < 0.4 + 0.3 * math.min(2, M.ctx.mercy or 0) -- the real one has nothing wrong with it; the other has one thing, sometimes two
		local swap = if M:rand() < 0.5 then 1 else -1
		local pair = {}
		Eyes.gutter(M, 1.3, 1.6, function(on)
			if not on then return end
			for i, s in { swap, -swap } do
				local a0 = th + s * 0.62
				local cf = Kit.face(M:ground(shore(a0, 0.7)), shore(th, 1.1) - shore(a0, 0.7))
				if i == 1 then
					uni.CFrame = cf
					Actor.move(uni, cf, 0)
				else wrong = M:actor("unicorn", cf, { Anim = "alert", Trust = 1 }, nil, "unicorn") end
				local has = if i == 1 then {} else { [signs[2]] = true, [signs[3]] = signs[2] == "quick" or both }
				local a = if i == 1 then uni else wrong
				a:SetAttribute("Trust", 1)
				a:SetAttribute("Quiet", has.quiet or nil)
				a:SetAttribute("Absent", has.absent or nil)
				pair[i] = { a = a, a0 = a0, off = 0, lag = if has.quick then 0 else 0.8, hist = {}, real = i == 1 }
			end
			M:anim(uni, "alert")
			look(nil)
		end)
		d.wrong, d.signs = wrong, signs
		M:keep("gl_two", { real = uni, wrong = wrong, centre = C })
		M:sound("sting_wrong", C, { vol = 0.6 })
		M:toast("two", "bad")
		M:goal("two")
		M:spawn(function()
			M:wait(7)
			if d.phase == "two" then M:toast("two_look", "info") end
		end)
		local verdict, who, asking = nil, nil, {}
		for _, u in pair do
			u.h = M:prompt(u.a, { action = "Go up to it", object = "A unicorn", hold = 0.3, dist = 12 }, function(p)
				if verdict or asking[p] or asking[u] then return end
				asking[p], asking[u] = true, true
				local c = M:choice(p, { speaker = "narrator", key = "menu", actor = u.a, choices = { { id = "hand", text = M:line("menu_hand") }, { id = "away", text = M:line("menu_away") }, { id = "wait", text = M:line("menu_wait") } } }, { timeout = 20, default = "wait" })
				asking[p], asking[u] = nil, nil
				if verdict or c == "wait" then return end
				verdict, who = (if u.real then "real_" else "wrong_") .. c, p
			end)
		end
		local t, crept = 0, 0
		while not verdict and t < TUNE.wait + easy * 10 do
			local dt = M:wait(0.1)
			t += dt
			for _, u in pair do
				local p = M:nearest(u.a.Position)
				if p then
					look(p, u.a)
					local a = u.a0 + u.off
					local along = Kit.unit((shore(a + 0.05, 0.7) - shore(a, 0.7)) * FLAT)
					local s = M:sense(p)
					local v = (M:pos(p) - (u.last or M:pos(p))) / math.max(dt, 0.03)
					u.last = M:pos(p)
					table.insert(u.hist, { t = t, v = if s.v > 1.2 then math.clamp(v:Dot(along), -7, 7) else 0, go = s.v > 1.2 })
					local h = u.hist[1]
					while u.hist[2] and u.hist[2].t <= t - u.lag do
						table.remove(u.hist, 1)
						h = u.hist[1]
					end
					local go = h.go and t - h.t >= u.lag - 0.15
					local step = if go then (if math.abs(h.v) < 1 then 2 * math.sin(t * 0.9) else h.v) * dt / 38 else 0
					u.off = math.clamp(u.off + step, -0.32, 0.32)
					if not u.real then -- the other thing it does, but only behind your back
						if not Eyes.anyone(M, u.a.Position, 1.6, 8, 110) then crept = math.min(1, crept + dt / 40) end
						if crept > 0.35 and not d.lateSaid then
							d.lateSaid = true
							M:toast("late", "bad")
						end
					end
					local to = shore(u.a0 + u.off, 0.7)
					if not u.real and crept > 0 then
						local near = M:pos(p)
						to = to:Lerp(V3(near.X, to.Y, near.Z), math.min(crept, 1 - 7 / math.max(7, ((near - to) * FLAT).Magnitude)))
					end
					M:step(u.a, to, if go then 8 else (if u.real then 0 else 2), dt, { look = M:pos(p), turn = 4 })
					M:anim(u.a, if go then "walk" else "alert")
				end
			end
		end
		for _, u in pair do u.h.destroy() end
		M:keep("gl_two", nil)
		if not verdict then verdict, who = "wrong_hand", M:nearest(wrong.Position) end
		d.verdict = verdict
		if verdict == "wrong_away" then
			d.two = "spotted"
			M:anim(wrong, "bow")
			M:toast("spotted", "good")
			M:sound("reveal_good", wrong.Position)
			M:wait(1.4)
			M:fx("ghost", wrong.CFrame + V3(0, 4, 0), { size = 2 })
			M:sound("hushed_die", wrong.Position, { vol = 0.6 })
			wrong:Destroy()
			M:cue("gl_twoEnd", {})
			local sign = if signs[2] == "quick" then signs[3] else signs[2]
			M:flag("hushedTip", { sign = sign, day = M.ctx.day })
			if who then M:award(who, M:line("award_two")) end
			M:wait(1)
			M:toast("spotted_after", "good")
		elseif verdict == "real_hand" then
			d.two = "right"
			M:toast("right", "good")
			M:spawn(function()
				M:wait(1.5)
				M:fx("ghost", wrong.CFrame + V3(0, 4, 0), { size = 2 })
				M:sound("candle", wrong.Position)
				wrong:Destroy()
				M:cue("gl_twoEnd", {})
			end)
		else
			if verdict == "real_away" then
				if not bolt("sent") then
					fooled(M:nearest(wrong.Position), wrong)
					return false
				end
				who = M:nearest(wrong.Position)
			end
			fooled(who, wrong)
		end
		uni:SetAttribute("Quiet", nil)
		uni:SetAttribute("Absent", nil)
		mem.two = d.two
		M:flag("unicornTrial", table.clone(mem))
		d.who = who
		return true
	end

	-- ── hold out your hand ──
	local function touch()
		d.phase = "touch"
		M:goal("touch")
		local hands = {}
		local stop = M:on("hand", function(p, v) hands[p] = v.on == true or nil end)
		local k, p, t0, at, side, lost = 0, nil, 0, nil, nil, 0
		local function release()
			if p then
				M:hold(p, false)
				M:cueTo(p, "gl_hand", { off = true })
				p = nil
			end
		end
		while k < 1 do
			local dt = M:wait(0.1)
			if d.spook then
				release()
				if not bolt(d.spook) then stop() return nil end
				k = 0
			end
			if p and not (p.Parent and M:isUp(p)) then
				if p.Parent then M:hold(p, false) end
				p = nil
			end
			if not p then
				local q = if d.who and d.who.Parent and M:isUp(d.who) and dist(d.who) < 60 then d.who else M:nearest(uni.Position)
				d.who = nil
				if q then -- it comes to you; you only have to stay
					look(q)
					M:anim(uni, "approach")
					local left = M:step(uni, M:pos(q) + Kit.unit((uni.Position - M:pos(q)) * FLAT) * 5.2, 5.5, dt)
					if dist(q) < 6.4 or left < 0.3 then
						p = q
						local v = Kit.unit((uni.Position - M:pos(p)) * FLAT)
						Actor.move(uni, Kit.face(uni.Position, -v), 0)
						M:anim(uni, "touch")
						side = V3(-v.Z, 0, v.X)
						at = V3(M:pos(p).X, M:pos(p).Y + 0.9, M:pos(p).Z) + v * 3.2
						t0 = workspace:GetServerTimeNow()
						M:hold(p, true, CFrame.lookAt(M:pos(p), M:pos(p) + v))
						M:cueTo(p, "gl_hand", { t0 = t0, at = at, side = side })
						M:sound("unicorn_snort", uni.Position, { vol = 0.6 })
						lost = 0
					end
				end
				continue
			end
			local t = workspace:GetServerTimeNow() - t0
			local nose = at + side * (0.75 * math.sin(t * 1.15)) + V3(0, 0.42 * math.sin(t * 1.9 + 1), 0) -- the client knows this line too
			local ok = hands[p] and Eyes.gaze(M, p, nose) > math.cos(math.rad(TUNE.aim + easy * 1.5))
			local need = TUNE.hand
			for _, q in M:up() do if q ~= p and dist(q) < 14 and M:speed(q) < 1 then need *= 0.85 end end -- friends who can stand still are worth having
			k = math.clamp(k + dt * (if ok then 1 / need else -0.05), 0, 1)
			lost = if hands[p] then 0 else lost + dt
			if lost > 18 then -- a hand in a pocket: it tries somebody else
				release()
				local ups = M:up()
				d.who = ups[M:int(1, #ups)]
			end
			if p then M:cueTo(p, "gl_hand", { k = k, ok = ok == true }) end
		end
		stop()
		local by = p
		M:cueTo(by, "gl_hand", { off = true })
		M:sound("unicorn_chime", uni.Position)
		return by
	end

	-- ── a night in the glade ──
	d.phase = "find"
	M:goal("find")
	local near = nil
	while not near do
		M:wait(0.1)
		if d.spook and not bolt(d.spook) then break end
		for _, p in M:up() do if dist(p) < TUNE.near - 6 then near = p end end
	end
	if near then
		M:anim(uni, "alert")
		look(near)
		M:sound("unicorn_chime", uni.Position)
		M:toast(if ally == "kind" then "first_kind" elseif ally == "wronged" then "first_wronged" else "first", "info")
		M:wait(0.8)
	end
	local by = nil
	if near and dance("dance") and guard() and two() then by = touch() end
	mem.strikes = d.strikes
	M:flag("unicornTrial", table.clone(mem))
	if not by then
		M.prize = reward(M)
		M:goal("leave_lost")
		M:home(20)
		return M.prize
	end
	d.phase = "end"
	local c = M:choice(by, { speaker = "narrator", key = "shut", actor = uni, choices = { { id = "wait", text = M:line("shut_wait") }, { id = "cut", text = M:line("shut_cut") } } }, { timeout = 25, default = "wait" })
	M:hold(by, false)
	if c == "cut" then
		d.way = "taken"
		M:ally("unicorn", "wronged")
		M.prize = reward(M)
		M:toast("taken", "bad")
		M:sound("rope_snap", uni.Position, { pitch = 1.6 })
		M:wait(1.2)
		M:sound("unicorn_neigh", uni.Position)
		M:cue("gl_taken", { at = uni.Position })
		M:anim(uni, "startle")
		M:hurt(by, 14, uni.Position, { noward = true, sure = true })
		M:wait(0.45)
		M:anim(uni, "bolt")
		M:spawn(function()
			local out, t = uni.Position + Kit.unit((uni.Position - C) * FLAT) * 70, 0
			while t < 3.5 and uni.Parent do
				M:step(uni, out, 26, 0.06)
				t += M:wait(0.06)
			end
			uni:Destroy()
		end)
		M:wait(2.2)
		M:toast("taken_after", "bad")
		M:wait(1.5)
		setCalm(false)
		M:goal("buyers")
		if Foes.waitClear(M, Foes.wave(M, M:markers("Poacher", 4), { { "trapper", 2 } }, { hp = 0.8 - easy * 0.1, rise = false }), 60) then M:toast("buyers_done", "good") end
		M:goal("leave_taken")
	else
		d.way = "given"
		M:ally("unicorn", "kind")
		M.prize = reward(M)
		M:anim(uni, "bow")
		M:wait(1.4)
		M:cue("gl_given", { at = uni.Position })
		M:sound("reveal_good", uni.Position)
		M:fx("heal", CFrame.new(M:pos(by)))
		M:toast(if M.prize.materials.unicorn_given == 2 then "given2" else "given", "good")
		M:award(by, M:line("award_still"))
		M:goal("leave")
		-- it sees you off, at your pace
		M:spawn(function()
			M:wait(2)
			local said = false
			while uni.Parent do
				local dt = M:wait(0.1)
				local p = M:nearest(uni.Position)
				if p then
					look(p)
					local v = (uni.Position - M:pos(p)) * FLAT
					local go = M:speed(p) > TUNE.walk and v.Magnitude > 9
					M:step(uni, ring(M:pos(p) + Kit.unit(v) * 8, 0.72, 2.2), if go then 8.5 else 0, dt, { look = M:pos(p) })
					M:anim(uni, if go then "walk" else "alert")
					if not said and ((M:pos(p) - M:marker("Exit").Position) * FLAT).Magnitude < 34 then
						said = true
						M:toast("follow", "good")
					end
				end
			end
		end)
	end
	M:home(40)
	return M.prize
end
return Kit.mission({ id = "glade", area = "Area_glade", minutes = 7, play = play, finish = reward })
