--!nonstrict
-- 1 THE FALLING OAK. Read the grain → chalk and cut the notch → saw in rhythm (somebody inside knocks) → steer the lean with ropes → the fall → what was asleep in there.
-- Angles are degrees off the line to the middle of the stakes, + = towards FallL. fall = notch * .65 + lean * .5 + ropes.  Owner: missions.
-- Cues: oak_grain oak_read oak_chalk oak_chop oak_chopdone oak_saw saw_me beat stroke oak_bind wedge knock oak_ropes oak_rope oak_steer steer_me oak_phi oak_fall oak_land oak_sleeper
-- Inputs: grain {i} · chop {q} · saw {i, e} · tug {} · letgo {}
local Kit = require("./_kit")
local Foes = require("./_foes")
local Combat, Actor = Kit.Combat, Kit.Actor
local V3, FLAT = Vector3.new, Kit.FLAT
local TUNE = { perfect = 6, good = 14, notchMax = 28, chop = 0.13, stroke = 0.022, strokeQ = 0.02, beat0 = 1.15, beat1 = 0.74, hang = 9, tug = 0.8, gust = 5 }

local function reward(M)
	local d, g = M.data, M.data.grade
	local mats = { oak = ({ perfect = 6, good = 4, split = 3 })[g] or 1, resin = if g and g ~= "split" then 2 else 1 }
	if g == "perfect" then mats.feather = 1 end -- the owl's nest came down like a tray
	if d.heart then mats.oak += 3 end
	return { success = g ~= nil, materials = mats, best = g and M:line("best_" .. g) or nil }
end
local function play(M)
	local d = M.data
	local oak, fl, fr = M:marker("Oak").Position, M:marker("FallL").Position, M:marker("FallR").Position
	local fwd = Kit.unit(((fl + fr) / 2 - oak) * FLAT)
	local left = V3(fwd.Z, 0, -fwd.X)
	if (fl - oak):Dot(left) < 0 then left = -left end
	local radius = math.clamp(((M:marker("Notch").Position - oak) * FLAT).Magnitude - 1, 3, 14)
	local function dirOf(deg) local a = math.rad(deg) return fwd * math.cos(a) + left * math.sin(a) end
	local function bearing(pos)
		local v = Kit.unit((pos - oak) * FLAT, fwd)
		return math.deg(math.atan2(v:Dot(left), v:Dot(fwd)))
	end
	local function around(deg, r, up) return M:ground(oak + dirOf(deg) * r + V3(0, 4, 0)) + V3(0, up or 0, 0) end
	local easy = M.ctx.mercy or 0
	local lean = M:rand(9, 23 - easy * 3) * (if M:rand() < 0.5 then -1 else 1)
	d.lean, d.reads = lean, 0

	-- ── 1. the grain: lantern light along the bark shows it, straight on it is just bark ──
	M:goal("grain")
	local spots, list = {}, {}
	for i, a in { 62, 180, -62 } do
		spots[i] = { at = around(a, radius + 0.4, 4.6), read = false }
		list[i] = { at = spots[i].at, n = dirOf(a) }
	end
	M:keep("oak_grain", { center = oak, r = radius, lean = lean, fwd = fwd, left = left, spots = list })
	M:on("grain", function(p, v)
		local s = type(v.i) == "number" and spots[v.i]
		if not s or s.read or d.notch or ((M:pos(p) - s.at) * FLAT).Magnitude > 17 then return end
		s.read = true
		d.reads += 1
		M:cue("oak_read", { i = v.i, by = p.UserId })
		M:sound("creak_soft", s.at)
		local side, other = "left", "right"
		if lean < 0 then side, other = other, side end
		if d.reads == 1 then M:toast("read1", "info", { side = side })
		elseif d.reads == 2 then M:toast(if math.abs(lean) > 15 then "read2_much" else "read2_little", "info", { side = side, other = other })
		else M:toast("read3", "good", { other = other, paces = math.max(1, math.floor(math.abs(lean) * 0.77 / 6 + 0.5)) }) end
	end)

	-- ── 2. the notch: stand where you want it cut, chalk it, swing ──
	local chalk = M:prompt(CFrame.new(around(0, radius - 1, 4)), { action = "Chalk the notch here", object = "The Falling Oak", hold = 0.5, dist = radius + 8 }, function(p)
		d.notch = d.notch or math.clamp(bearing(M:pos(p)), -TUNE.notchMax, TUNE.notchMax)
	end)
	local waited = 0
	while not d.notch do
		waited += task.wait(0.2)
		if M.goalKey == "grain" and (waited > 40 or d.reads >= 2) then M:goal("notch") end
		if waited > 120 then d.notch = 0 end -- the oak is not going to wait for ever
	end
	chalk.destroy()
	local ndir, nat = dirOf(d.notch), around(d.notch, radius, 3.8)
	M:sound("chalk", nat)
	local ng = M:group("OakNotch")
	if ng then -- the cut was modelled facing the stakes; turn it to the chalk mark
		local ax = CFrame.new(oak)
		local turn = math.atan2(fwd:Cross(ndir).Y, fwd:Dot(ndir))
		ng:PivotTo(ax * CFrame.fromAxisAngle(Vector3.yAxis, turn) * ax:Inverse() * ng:GetPivot())
	end
	d.depth, d.chopQ, d.chops = 0, 0, 0
	M:goal("chop")
	M:keep("oak_chalk", { at = nat, dir = ndir, deg = d.notch })
	local last = {}
	local offChop = M:on("chop", function(p, v)
		local t = os.clock()
		if d.depth >= 1 or type(v.q) ~= "number" or v.q ~= v.q or t - (last[p] or -9) < 0.5 or ((M:pos(p) - nat) * FLAT).Magnitude > 14 then return end
		last[p] = t
		local q = Kit.clamp01(v.q)
		d.chops += 1
		d.chopQ += q
		d.depth = math.min(1, d.depth + TUNE.chop * (0.75 + q))
		M:cue("oak_chop", { at = nat, k = d.depth, q = q, who = p.UserId })
		M:fx("chop", CFrame.lookAt(nat, nat + ndir), { power = 0.5 + q })
		M:fx("woodchips", CFrame.lookAt(nat, nat + ndir))
		M:sound("chop", nat, { pitch = 0.92 + d.depth * 0.14 })
	end)
	waited = 0
	while d.depth < 1 do
		waited += task.wait(0.1)
		M:bars({ { label = "Notch", value = d.depth, max = 1, color = "#dcb884" } })
		if waited > 75 then d.depth = 1 end
	end
	offChop()
	M:keep("oak_chalk", nil)
	M:cue("oak_chopdone", {})
	M:show("OakNotch", true)
	M:fx("dust", CFrame.new(nat))
	local q = if d.chops > 0 then d.chopQ / d.chops else 0.4
	d.notch += (1 - q) * M:rand(-6, 6) -- ragged cuts wander
	M:toast(if q > 0.7 then "notch_clean" else "notch_ragged", if q > 0.7 then "good" else "info")
	task.wait(0.8)

	-- ── 3. the saw ──
	local perp = V3(ndir.Z, 0, -ndir.X)
	local kerf = V3(oak.X, nat.Y, oak.Z) - ndir * math.min(2, radius * 0.2)
	local saw = M:actor("saw", CFrame.lookAt(kerf, kerf + perp), nil, nil, "saw")
	local S = { p = 0, q = 0, n = 0, beats = {}, i = 0, bind = false }
	local crew, prompts = {}, {}
	d.saw = S
	M:goal("saw")
	M:keep("oak_saw", { at = kerf, perp = perp, back = -ndir, r = radius, actor = saw })
	local function sideOf(p) for k, x in crew do if x == p then return k end end return nil end
	local function tellCrew()
		for _, p in crew do M:cueTo(p, "saw_me", { on = true, side = sideOf(p), both = not (crew[1] and crew[2]) }) end
	end
	local function leaveSaw(p)
		local k = sideOf(p)
		if not k then return end
		crew[k] = nil
		M:hold(p, false)
		M:cueTo(p, "saw_me", { on = false })
		tellCrew()
	end
	for k, s in { 1, -1 } do
		local at = M:ground(kerf + perp * s * (radius + 3.2))
		prompts[k] = M:prompt(CFrame.new(at + V3(0, 3, 0)), { action = "Take this end", object = "The two-handled saw", dist = 9 }, function(p)
			if crew[k] or S.bind or S.p >= 1 or sideOf(p) then return end
			crew[k] = p
			M:hold(p, true, CFrame.lookAt(at + V3(0, 3, 0), V3(kerf.X, at.Y + 3, kerf.Z)))
			prompts[k].enable(false)
			tellCrew()
		end)
	end
	M:on("letgo", leaveSaw)
	M:on("saw", function(p, v)
		local b, mine = type(v.i) == "number" and S.beats[v.i], sideOf(p)
		if not b or b.done or not mine or S.bind then return end
		local both = crew[1] and crew[2]
		if both and b.side ~= mine then return end
		local late = math.abs(workspace:GetServerTimeNow() - b.t)
		if late > 0.65 then return end
		local e = if type(v.e) == "number" and v.e == v.e then math.min(math.abs(v.e), 0.6) else 0.5
		e = math.max(e, late - 0.3) -- a claim can not be much better than what we saw
		b.done = true
		local sq = Kit.clamp01(1 - e / 0.3)
		S.n += 1
		S.q += sq
		S.streak = if sq > 0.55 then (S.streak or 0) + 1 else 0
		d.bestStreak = math.max(d.bestStreak or 0, S.streak)
		S.p = math.min(1, S.p + (TUNE.stroke + TUNE.strokeQ * sq) * (if S.streak >= 6 then 1.3 else 1) * (if both then 1.12 else 1) * (1 + easy * 0.12))
		M:cue("stroke", { i = v.i, q = sq, side = b.side, k = S.p, streak = S.streak })
		M:sound("saw", kerf, { pitch = (if b.side == 1 then 1 else 0.93) * (0.96 + S.p * 0.1), vol = 0.6 + sq * 0.4 })
		if S.n % 2 == 0 then M:fx("woodchips", CFrame.lookAt(kerf + perp * radius * (if b.side == 1 then 1 else -1), kerf + perp * 30), { small = true }) end
	end)
	-- whoever is not sawing can make the ropes ready
	local ropes, ropeList = {}, {}
	for k, s in { 1, -1 } do
		local at = around(s * 62, radius + 15)
		ropes[k] = { side = s, at = at, tied = false }
		ropeList[k] = { at = at, side = s }
		ropes[k].h = M:prompt(CFrame.new(at + V3(0, 3, 0)), { action = "Tie on the rope", object = if s == 1 then "Left-hand rope" else "Right-hand rope", hold = 1.2, dist = 9 }, function()
			ropes[k].tied = true
			ropes[k].h.enable(false)
			M:cue("oak_rope", { i = k })
			M:sound("rope", at)
		end)
	end
	M:keep("oak_ropes", { list = ropeList, top = oak + V3(0, 36, 0) })
	local function wedge()
		S.bind = true
		for _, p in table.clone(crew) do leaveSaw(p) end
		for _, h in prompts do h.enable(false) end
		M:toast("bind", "bad")
		M:sound("saw_bind", kerf)
		M:cue("oak_bind", { on = true })
		local at, hits, h = around(d.notch + 180, radius + 0.5, 4), 0, nil
		local function free()
			if not S.bind then return end
			h.destroy()
			S.bind = false
			M:cue("oak_bind", { on = false })
			for _, x in prompts do x.enable(true) end
		end
		h = M:prompt(CFrame.new(at), { action = "Knock in the wedge", object = "The saw is pinched", dist = 10 }, function()
			hits += 1
			M:sound("wedge", at, { pitch = 0.9 + hits * 0.12 })
			M:fx("woodchips", CFrame.new(at), { small = true })
			M:cue("wedge", { k = hits / 3, at = at })
			if hits >= 3 then free() end
		end)
		task.delay(28, function() if not M.over then free() end end) -- never stuck behind a wedge
	end
	-- somebody inside
	local function knocking()
		d.knock = "asked"
		for i = 1, 3 do
			M:sound("knock_wood", kerf)
			M:cue("knock", { at = kerf })
			task.wait(if i == 1 then 0.35 else 0.42)
		end
		M:toast("knock", "info")
		local n, lastK = 0, 0
		local h = M:prompt(CFrame.new(around(d.notch + 140, radius, 4)), { action = "Knock back", object = "Somebody inside", dist = 9 }, function(p)
			n += 1
			lastK = os.clock()
			M:sound("knock_wood", kerf, { pitch = 1.15 })
			M:cue("knock", { at = kerf, by = p.UserId })
		end)
		local t0 = os.clock()
		while os.clock() - t0 < 30 and not d.grade and not (n > 0 and os.clock() - lastK > 1.6) do task.wait(0.1) end
		h.destroy()
		if n == 3 then
			d.knock = "polite"
			for _, w in { 0.18, 0.09, 0.09, 0.2, 0.36, 0.2 } do -- they know the tune
				M:sound("knock_wood", kerf, { pitch = 0.9 })
				M:cue("knock", { at = kerf })
				task.wait(w)
			end
			M:toast("knock_polite", "good")
		elseif n > 0 then
			d.knock = "rude"
			M:toast("knock_rude", "bad", { n = n })
			M:sound("wight_grumble", kerf)
		end
	end
	local nextT = workspace:GetServerTimeNow() + 1.5
	local binds = { M:rand(0.26, 0.36), M:rand(0.68, 0.78) }
	local t0, idle = os.clock(), 0
	while S.p < 1 do
		task.wait(0.05)
		local t = workspace:GetServerTimeNow()
		for k = 1, 2 do
			local p = crew[k]
			if p and (not M:isUp(p) or not table.find(M:players(), p)) then
				leaveSaw(p)
				crew[k] = nil
			end
			if not crew[k] and not S.bind then prompts[k].enable(true) end
		end
		if crew[1] or crew[2] then
			idle = 0
			if not S.bind and nextT - t < 1.7 then
				S.i += 1
				local side = if S.i % 2 == 1 then 1 else 2
				S.beats[S.i] = { t = nextT, side = side }
				S.beats[S.i - 8] = nil
				M:cue("beat", { i = S.i, t = nextT, side = side })
				nextT += Kit.lerp(TUNE.beat0, TUNE.beat1, S.p)
			end
		else
			nextT = t + 1.3
			idle += 0.05
			if idle > 50 then -- nobody saws: the wind has a go
				S.p = math.min(1, S.p + 0.05)
				idle = 44
			end
		end
		if S.p > 0.48 and not d.knock then M:spawn(knocking) end
		if binds[1] and S.p > binds[1] and not S.bind then
			table.remove(binds, 1)
			wedge()
		end
		M:bars({ { label = "Cut", value = S.p, max = 1, color = "#dcb884" } })
		if os.clock() - t0 > 185 then S.p = 1 end
	end
	for _, p in table.clone(crew) do leaveSaw(p) end
	for _, h in prompts do h.destroy() end
	M:keep("oak_saw", nil)
	M:cue("oak_sawdone", {})
	saw:Destroy()

	-- ── 4. it hangs. Where will it go? ──
	local phi = d.notch * 0.65 + lean * 0.5
	local hang = TUNE.hang + (if M:count() == 1 then 3 else 0) + easy
	M:goal("steer")
	M:sound("tree_groan", oak, { vol = 1 })
	M:toast("hang", "bad")
	M:keep("oak_steer", { center = oak, fwd = fwd, left = left, r = radius, phi = phi, t0 = workspace:GetServerTimeNow(), time = hang, good = TUNE.good, len = 66 })
	local haul, tugs = {}, {}
	for k, r in ropes do
		r.h.destroy()
		if not r.tied then r.at = r.at + dirOf(r.side * 62) * 0 end
		r.h = M:prompt(CFrame.new(r.at + V3(0, 3, 0)), { action = "Haul!", object = if r.side == 1 then "Left-hand rope" else "Right-hand rope", dist = 11 }, function(p)
			haul[p] = r
			M:hold(p, true, CFrame.lookAt(r.at + V3(0, 3, 0), V3(oak.X, r.at.Y + 3, oak.Z)))
			M:cueTo(p, "steer_me", { on = true, side = r.side })
		end)
	end
	local start = os.clock()
	M:on("letgo", function(p)
		if haul[p] then
			haul[p] = nil
			M:hold(p, false)
			M:cueTo(p, "steer_me", { on = false })
		end
	end)
	M:on("tug", function(p)
		local r, t = haul[p], os.clock()
		if not r or t - (tugs[p] or -9) < 0.42 then return end
		tugs[p] = t
		-- the crown sways; a pull while it swings your way counts double
		local sway = math.sin((t - start) * 2.6)
		local with = sway * r.side > 0.15
		phi += r.side * TUNE.tug * (if with then 2 else 0.9) * (if r.tied then 1.25 else 1)
		M:cue("oak_tug", { side = r.side, good = with, who = p.UserId })
		M:sound(if with then "rope_heave" else "rope", r.at)
	end)
	local gustAt, gustDir = hang * 0.45, if M:rand() < 0.5 then -1 else 1
	while os.clock() - start < hang do
		local dt = task.wait(0.1)
		local el = os.clock() - start
		if gustAt and el > gustAt then
			gustAt = nil
			M:toast("gust", "bad")
			M:sound("wind_gust", oak)
			M:cue("oak_gust", { dir = left * gustDir })
			M:every(0.1, function(x)
				phi += gustDir * TUNE.gust * x / 1.5
				return os.clock() - start < hang * 0.45 + 1.5
			end)
		end
		phi += lean * 0.02 * dt
		phi = math.clamp(phi, -40, 40)
		M:cue("oak_phi", { phi = phi, sway = math.sin(el * 2.6), k = el / hang })
		M:bars({ { label = "The lean", value = 40 + phi, max = 80, color = if math.abs(phi) < TUNE.perfect then "#6fae7a" elseif math.abs(phi) < TUNE.good then "#dcb884" else "#b0402c" } })
	end
	for p in haul do
		M:hold(p, false)
		M:cueTo(p, "steer_me", { on = false })
	end
	haul = {}
	for _, r in ropes do r.h.destroy() end
	M:bars({})
	M:keep("oak_steer", nil)
	M:keep("oak_ropes", nil)
	M:keep("oak_grain", nil)
	d.phi = phi

	-- ── 5. the fall: a hinged pillar under gravity, worked out once here and played everywhere from the same table ──
	local dir = dirOf(phi)
	local hingeY = M:has("Hinge") and M:marker("Hinge").Position.Y or nat.Y + 1
	local hinge = V3(oak.X, hingeY, oak.Z) + dir * math.min(5, radius * 0.5)
	local landAt = M:ground(oak + dir * 46 + V3(0, 10, 0), 20, 80)
	local stop = math.rad(90) + math.atan2(hingeY - landAt.Y - 6, 46)
	local th, om, angles = math.rad(1.6), 0.02, {}
	for i = 1, 200 do
		for _ = 1, 10 do
			om += (0.95 * math.sin(th) - om * 0.05) * 0.01
			th += om * 0.01
			if th >= stop and om > 0 then -- the ground answers: one heavy bounce, then a settle
				th = stop
				om = if om > 0.35 then -om * 0.13 else 0
			end
		end
		angles[i] = math.floor(math.min(th, stop) * 10000) / 10000
		if i > 6 and angles[i] == angles[i - 1] and angles[i] == angles[i - 4] and th >= stop - 0.001 then break end
	end
	local hitI = 1
	for i, a in angles do if a >= stop - 0.004 then hitI = i break end end
	M:goal("clear")
	M:keep("oak_fall", { hinge = hinge, axis = Vector3.yAxis:Cross(dir), dir = dir, angles = angles, step = 0.1, t0 = workspace:GetServerTimeNow() + 0.15, hit = hitI * 0.1, len = 70 })
	M:sound("tree_fall", hinge)
	M:toast("timber", "bad")
	task.wait(0.15 + hitI * 0.1)
	local err = math.abs(phi)
	d.err = err
	d.grade = if err <= TUNE.perfect then "perfect" elseif err <= TUNE.good then "good" else "split"
	M:cue("oak_land", { at = landAt, dir = dir, grade = d.grade })
	for i = 1, 5 do M:fx("dust", CFrame.new(M:ground(oak + dir * (14 + i * 11), 20, 80)), { size = 3 }) end
	M:fx("leafburst", CFrame.new(landAt + V3(0, 4, 0)), { size = 4 })
	M:sound("tree_crash", landAt)
	for _, p in M:up() do
		local v = (M:pos(p) - oak) * FLAT
		local along = v:Dot(dir)
		local side = v - dir * along
		if along > radius - 2 and along < 78 and side.Magnitude < 9 then
			d.under = p
			M:hurt(p, 30, M:pos(p) - side, { noward = true, sure = true })
			M:push(p, Kit.unit(side, left) * 34 + V3(0, 16, 0), 0.35)
		end
	end
	task.wait(#angles * 0.1 - hitI * 0.1 + 0.4)
	local top = M:group("OakTop")
	if top then
		local h = CFrame.new(hinge)
		top:PivotTo(h * CFrame.fromAxisAngle(Vector3.yAxis:Cross(dir), angles[#angles]) * h:Inverse() * top:GetPivot())
		for _, p in top:GetDescendants() do if p:IsA("BasePart") and p.Name == "Solid" then p.CanCollide = true end end
	end
	M:show("OakStumpTop", true)
	M:toast("land_" .. d.grade, if d.grade == "split" then "bad" else "good")
	if d.under then M:award(d.under, M:line("award_under")) end

	-- ── 6. what was asleep in there ──
	local spotsW = M:markers("Wight", 4)
	local n = if d.grade == "perfect" then 0 elseif d.grade == "good" then 1 else 3
	if d.knock == "polite" then n = math.max(0, n - 2) elseif d.knock == "rude" then n += 1 end
	if n > 0 then
		M:goal("wights")
		local from = {}
		for i, w in spotsW do
			local at = oak + dir * (8 + i * 7) + left * (if i % 2 == 0 then 5 else -5)
			from[i] = Kit.face(M:ground(at), (w.Position - at))
		end
		M:sound("wight_wake", oak + dir * 20)
		local pack = Foes.wave(M, from, { { "wight", n }, { "sprout", if d.grade == "split" then 2 else 0.6 } }, { hp = 1 - easy * 0.12 })
		d.fought = true
		if Foes.waitClear(M, pack, 95) then M:toast("wights_done", "good") else M:toast("wights_bored", "info") end
	elseif d.knock == "polite" then -- they come out anyway, to look at you
		local at = M:ground(oak + dir * 14 + left * 6)
		local w = M:actor("bark_wight", Kit.face(at, left), { Anim = "rise" })
		M:fx("leafburst", CFrame.new(at))
		task.wait(1.4)
		local p = M:nearest(at)
		if p then w:SetAttribute("LookAt", M:pos(p) + V3(0, 1.5, 0)) end
		M:anim(w, "bow")
		M:toast("wight_bows", "good")
		task.wait(2.4)
		M:anim(w, "walk")
		local away = at + left * 40
		M:every(0.06, function(dt) return M:step(w, away, 6, dt) > 1 end)
	end
	M.prize = reward(M)

	-- ── 7. the cradle ──
	local bed = M:ground(V3(oak.X, hingeY + 2, oak.Z), 4, 20)
	local baby = M:actor("bark_wight", Kit.face(bed, left), { Anim = "sleep", Look = { scale = 0.35 } }, nil, "sleeper")
	local heart = nil
	M:goal("cradle")
	M:keep("oak_sleeper", { at = bed, actor = baby })
	heart = M:prompt(CFrame.new(bed + V3(0, 1.5, 0)), { action = "Look in the stump", object = "Something small, snoring", dist = radius + 5 }, function(p)
		if d.asked then return end
		d.asked = true
		heart.enable(false)
		local c = M:choice(p, { speaker = "narrator", key = "cradle", choices = { { id = "leave", text = M:line("cradle_leave") }, { id = "take", text = M:line("cradle_take") } } }, { timeout = 30, default = "leave" })
		if c == "take" then
			d.heart = true
			M:ally("wights", "wronged")
			M:anim(baby, "rise")
			M:sound("wight_cry", bed)
			M:toast("cradle_taken", "bad")
			M:fx("leafburst", CFrame.new(bed))
			task.wait(1.6)
			local hide = bed + left * 50
			M:anim(baby, "run")
			M:every(0.06, function(dt) return M:step(baby, hide, 13, dt) > 1 end)
		else
			M:ally("wights", "kind")
			M:sound("wight_purr", bed)
			M:fx("heal", CFrame.new(bed + V3(0, 1, 0)))
			M:toast("cradle_left", "good")
		end
		M.prize = reward(M)
		d.cradle = c
	end)
	M:waitFor(function() return d.cradle end, 45)
	heart.destroy()
	if (d.bestStreak or 0) >= 12 and M:players()[1] then M:award(M:nearest(oak, true) or M:players()[1], M:line("award_saw")) end
	M:home(25)
	return M.prize
end
return Kit.mission({ id = "oak", area = "Area_oak", minutes = 6, play = play, finish = reward })
