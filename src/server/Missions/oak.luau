--!nonstrict
-- 1 THE FALLING OAK. Owner: nights. One sentence: cut the giant oak down, and ride it down the mountain in the dark. (talk/nights.md)
-- Cut (the wood you hit flies out; shared/OakCut) → it falls down the mountainside, and the ground throws everybody up and onto it → the ride (shared/night_ride: a new road every night) → off the cliff, across
-- the moon, into the mill pond. The stump wants its tree back. What is left of the log is what you get.
-- Who steers: the first rider's own machine runs the log, so that it answers at once ("drive"); this side checks it, tells the others, and takes over with the same sums if he goes quiet.
-- Cues: oak {foot, lx, lz, full}(keep) · oak_cut {s, seam}(keep) · oak_bite {id, by, q, pop, seam} · oak_crack {dir, t0, time}(keep) · oak_fall {hinge, axis, dir, from, angles, step, t0, hit, twist}(keep)
--       ride {seed, n, origin, a0, t0, order, host, light}(keep) · log {s, x, vx, v, y, vy, a, w, own}(10 a second; own = the server is steering) · ride_gone {i, why, by} · ride_hit {i, by} · ride_len {n, wipe}
--       ride_lean {k} and ride_hop {} (to the host, from the others) · ride_stump {n, what = "hit" | "beaten" | "fed", hp, by} · ride_fly {t0, n, got, all, sheep, billets} · ride_home {}
-- Inputs: bite {id, seq} · drive {s, x, vx, v, y, vy, a, w, ev = {{what, i}}} · lean {k} · hop {} · blast {i} | {stump = n}
local Shared = game:GetService("ReplicatedStorage").Shared
local Kit = require("./_kit")
local Oak = require(Shared.OakCut)
local WandMath = require(Shared.WandMath)
local Ride = require(Shared.night_ride)
local NightWand = require(Shared.NightWand)
local V3, FLAT = Vector3.new, Kit.FLAT
local TUNE = { tough = 0.3, crack = 2.4, reach = 52, windAfter = 120, seamTime = 7, neatTime = 11, quiet = 0.9, fly = 5.2, home = 9 }
local WEST = V3(-1, 0, 0) -- down the mountain

local function reward(M)
	local d = M.data
	if not d.rode then return { success = false, materials = {} } end
	local n, k = d.len or 1, (d.got or 0) / math.max(1, d.all or 1)
	return {
		success = true,
		materials = { oak = n + 2, resin = 1 + (if k >= 0.4 then 1 else 0) + (if d.how == "cruel" then 3 else 0), feather = 1 + (if k >= 0.75 then 1 else 0), ash = if (d.sheep or 0) > 0 then 1 else nil },
		best = M:line("best_" .. (if n >= Ride.LENGTHS then "whole" elseif n >= 3 then "clip" else "smash")),
	}
end
local function profile(M, p)
	local w = M.ctx.wandOf and M.ctx.wandOf(p) or nil
	return Oak.wand(w, w and WandMath.combat(w) or nil), w
end
local function pieces(M) -- the oak's own parts by name (none in a map without it)
	local g = M:group("Prop_night_oak")
	local r = {}
	for _, p in g and g:GetChildren() or {} do if p:IsA("BasePart") then r[p.Name] = p end end
	return r
end
local function play(M)
	local d = M.data
	local foot = M:marker("Oak").Position
	local cart = M:marker("Cart")
	local want = WEST
	local easy = M.ctx.mercy or 0
	local st = Oak.new(TUNE.tough * (1 + 0.5 * (M:count() - 1)) * (1 - 0.1 * easy))
	d.st, d.bites = st, 0
	-- it has always leaned out over the drop. Whichever side you cut, that is the way it goes
	local lx, lz = WEST.X * 60, 0
	M:keep("oak", { foot = foot, lx = lx, lz = lz, full = st.full })
	M:goal("fell")
	M:sound("tree_groan", foot + V3(0, 20, 0), { vol = 0.7 })
	-- what is in your hand, and what it will do out here
	local function tell(p)
		local pr, w = profile(M, p)
		if M.ctx.net then pcall(M.ctx.net.fire, p, "Toast", { text = (if w then w.name else "The old stick from under the seat") .. ". " .. Oak.words(w, pr), tone = "info", icon = "wand" }) end
	end
	-- the first time there is one thing at a time: walk up, then press. What the wand does is said when its first chip flies, and can be seen
	local first, toldWand = (M.ctx.level or 1) <= 1, {}
	if not first then
		M:spawn(function()
			task.wait(1.2)
			for _, p in M:players() do tell(p) end
		end)
	end
	if M.ctx.nextWand and (not M.ctx.spares or M.ctx.spares() > 0) then
		M:prompt(cart * CFrame.new(1.4, 3, 0.6), { action = "Take another wand", object = "The spare ones", dist = 8 }, function(p)
			if M.ctx.nextWand(p) then tell(p) else M:toast("one_wand", "info") end
		end)
	end

	-- ── the owl. She lives in it ──
	local hollow = M:marker("Hollow")
	local owl = M:actor("owl", Kit.face(hollow.Position, cart.Position - hollow.Position), { Anim = "idle", LookAt = cart.Position + V3(0, 5, 0) }, nil, "owl")
	local function owlLeaves()
		if d.owl then return end
		d.owl = true
		M:spawn(function()
			M:sound("owl", owl.Position)
			M:anim(owl, "alarmed")
			task.wait(0.8)
			M:anim(owl, "takeoff")
			M:fx("feathers", owl.CFrame, { n = 8 })
			local rail = M:marker("OwlRail").Position
			local from, t0, time = owl.Position, os.clock(), math.max(2, (rail - owl.Position).Magnitude / 15)
			task.wait(0.5)
			M:anim(owl, "fly")
			M:every(0.05, function()
				local k = math.min(1, (os.clock() - t0 - 0.5) / time)
				local s = k * k * (3 - 2 * k)
				local at = from:Lerp(rail, s) + V3(0, math.sin(s * math.pi) * 5, 0)
				M.Actor.move(owl, Kit.face(at, if k > 0.95 then foot - at else rail - from))
				if k > 0.88 and not d.owlDown then
					d.owlDown = true
					M:anim(owl, "land")
				end
				return k < 1
			end)
		end)
	end

	-- ── cutting ──
	local lastHit, stand, seam, seamT = {}, want, nil, 0 -- stand = from the trunk to whoever cut last
	local function publish() M:keep("oak_cut", { s = Oak.pack(st), seam = seam }) end
	local function setSeam(id, time)
		if seam then st.seam[seam] = nil end
		seam = id
		if id then st.seam[id] = true end
		seamT = os.clock() + time
	end
	local function after(out, neat)
		if #out.pop > 0 then
			d.pops = (d.pops or 0) + #out.pop
			if d.pops >= 4 then owlLeaves() end
			if out.seam then d.seams = (d.seams or 0) + 1 end
			setSeam(nil, 0)
			M:spawn(function() -- a breath, then the light shows somewhere near
				task.wait(0.7)
				if d.cracked or seam then return end
				local id = Oak.nextSeam(st, stand.X, stand.Z, M:rand())
				if id then
					setSeam(id, if neat then TUNE.neatTime else TUNE.seamTime)
					publish()
				end
			end)
		end
		publish()
	end
	M:on("bite", function(p, v)
		local id, seq, t = v.id, v.seq, os.clock()
		if d.cracked or type(id) ~= "number" or id % 1 ~= 0 or id < 1 or id > Oak.N or type(seq) ~= "number" or seq ~= seq or math.abs(seq) > 1e6 then return end
		local pr = profile(M, p)
		if t - (lastHit[p] or -9) < 0.8 / pr.rate or ((M:pos(p) - foot) * FLAT).Magnitude > TUNE.reach or not M:isUp(p) then return end
		lastHit[p] = t
		local out = Oak.bite(st, id, pr, seq)
		if not out then
			M:cueTo(p, "oak_cut", { s = Oak.pack(st), seam = seam }) -- it saw something that is no longer there
			return
		end
		d.bites += 1
		if first and not toldWand[p] then
			toldWand[p] = true
			tell(p)
		end
		d.by, stand = p, (M:pos(p) - foot) * FLAT
		M:cue("oak_bite", { id = out.id, by = p.UserId, seq = seq, pop = out.pop, seam = out.seam, color = pr.color })
		after(out, pr.neat)
	end)
	local waited = 0
	-- the light is there before anybody asks (2 Jan: "aim at the light", and there was none until the first block was out): on the side you come from, and it waits for your first blow
	do
		local a = (M:marker("Arrive1").Position - foot) * FLAT
		setSeam(Oak.nextSeam(st, a.X, a.Z, 0), 1e5)
		stand = a
		publish()
	end
	while true do
		local dt = task.wait(0.1)
		waited += dt
		if d.bites > 0 and seamT > os.clock() + 1e4 then seamT = os.clock() + TUNE.seamTime end
		if next(st.burn) then
			local out = { pop = {}, hurt = {} }
			Oak.smoulder(st, dt, out)
			if #out.pop > 0 then
				M:cue("oak_bite", { id = out.pop[1], by = 0, seq = 0, pop = out.pop, color = "#ff8a3c" })
				after(out)
			end
		end
		if seam and os.clock() > seamT then
			setSeam(Oak.nextSeam(st, stand.X, stand.Z, M:rand()), TUNE.seamTime)
			publish()
		end
		d.cut = Oak.state(st)
		if d.cut >= Oak.FALL then break end
		if waited > TUNE.windAfter then -- ninety years is long enough: the wind finishes it
			d.wind = d.bites == 0
			M:toast("wind", "info")
			break
		end
	end

	-- ── it goes ──
	d.cracked = true
	setSeam(nil, 0)
	publish()
	local dir = WEST
	M:goal("run")
	M:keep("oak_crack", { dir = dir, t0 = workspace:GetServerTimeNow(), time = TUNE.crack })
	M:sound("tree_split", foot + V3(0, 6, 0))
	M:sound("tree_groan", foot + V3(0, 20, 0), { vol = 1 })
	owlLeaves()
	-- tonight's road, now, so that every screen has it built before anybody is on it
	local seed = M:int(1, 1e6)
	local start = M:marker("RideStart")
	local a0 = math.atan2(start.LookVector.X, -start.LookVector.Z)
	local lay = Ride.layout(seed, M:count(), start.Position, a0)
	local hinge = foot + V3(0, Oak.PIVOT, 0) + dir * 4.5
	local far = M:ground(foot + dir * 40 + V3(0, 12, 0), 20, 80)
	local stop = math.rad(90) + math.clamp(math.atan2(hinge.Y - far.Y - 3.6, 40), math.rad(-6), math.rad(9))
	local from = math.rad(7)
	local angles, hit = Oak.swing(from, stop)
	local axis = Vector3.yAxis:Cross(dir)
	local fallT = workspace:GetServerTimeNow() + TUNE.crack + 0.1
	local crash = fallT + hit * 0.1
	local order = {}
	for _, p in M:players() do table.insert(order, p.UserId) end
	local ride = { seed = seed, n = lay.players, origin = start.Position, a0 = a0, t0 = crash + 0.25, order = order, host = order[1] }
	M:keep("ride", ride)
	task.wait(TUNE.crack)
	local solid = M:group("OakTrunk")
	for _, p in solid and solid:GetDescendants() or {} do if p:IsA("BasePart") then p.CanCollide = false end end
	M:keep("oak_crack", nil)
	M:keep("oak_fall", { hinge = hinge, axis = axis, dir = dir, from = from, angles = angles, step = 0.1, t0 = fallT, hit = hit * 0.1, twist = 0, foot = foot })
	M:sound("tree_fall", hinge)
	task.wait(0.1 + hit * 0.1)
	for i = 1, 5 do M:fx("dust", CFrame.new(M:ground(foot + dir * (12 + i * 9), 20, 80)), { size = 3 }) end
	M:sound("tree_crash", far)
	-- the truth, for whoever comes later: everything where it lies, and no stump
	local mv = CFrame.new(hinge) * CFrame.fromAxisAngle(axis, angles[#angles]) * CFrame.new(-hinge)
	for name, p in pieces(M) do
		local t = Oak.shows(name, st, true)
		if t then p.Transparency = t end
		if Oak.TOP[name] then p.CFrame = mv * p.CFrame end
	end

	-- ── the ride ──
	d.rode, d.len, d.got, d.all, d.smash, d.sheep, d.hits = true, Ride.LENGTHS, 0, 0, 0, 0, 0
	for _, t in lay.things do if t.kind == "acorn" then d.all += 1 end end
	M.prize = nil
	local log = Ride.new(lay)
	d.log, d.lay = log, lay
	local hp, stump = {}, { n = 0 }
	for _, t in lay.things do hp[t.i] = Ride.KIND[t.kind].hp end
	local function seat() -- everybody who is here rides; the server leaves their bodies on the hill, each screen puts them on the log
		local changed = false
		for i = #order, 1, -1 do
			local here = false
			for _, p in M:players() do if p.UserId == order[i] then here = true end end
			if not here then
				table.remove(order, i)
				changed = true
			end
		end
		for _, p in M:players() do
			if not M:isHeld(p) then M:hold(p, true) end
			if not table.find(order, p.UserId) then
				table.insert(order, p.UserId)
				changed = true
			end
		end
		if changed or ride.host ~= order[1] then
			ride.host = order[1]
			M:keep("ride", ride)
		end
	end
	seat()
	M:every(0.4, seat)
	local function host() for _, p in M:players() do if p.UserId == ride.host then return p end end return nil end
	local heard = workspace:GetServerTimeNow() + 2.2 -- the thrown need a moment
	local leans, rate = {}, {}
	local function gone(i, why, by)
		if log.gone[i] then return false end
		if why == "blast" and not Ride.KIND[lay.things[i].kind].hurts then d.smash += 1 end
		log.gone[i] = true
		M:cue("ride_gone", { i = i, why = why, by = by })
		return true
	end
	local function lose()
		d.hits += 1
		d.len -= 1
		local wipe = d.len < 1
		if wipe then
			d.len = 1
			d.wipes = (d.wipes or 0) + 1
			log.wipe, log.safe = 2.6, 3
		end
		M:cue("ride_len", { n = d.len, wipe = wipe })
	end
	local function event(what, i)
		local t = lay.things[i]
		if what == "home" then return end
		if type(i) ~= "number" or not t or math.abs(t.s - log.s - Ride.FRONT) > 45 then return end
		if what == "got" and t.kind == "acorn" and gone(i, "got") then d.got += 1
		elseif what == "sheep" and t.kind == "sheep" and gone(i, "sheep") then d.sheep += 1
		elseif what == "smash" and not Ride.KIND[t.kind].hurts and gone(i, "smash") then d.smash += 1
		elseif what == "crash" and Ride.KIND[t.kind].hurts and gone(i, "crash") then lose() end
	end
	local function num(v, lo, hi) return type(v) == "number" and v == v and v >= lo and v <= hi end
	M:on("drive", function(p, v)
		if p.UserId ~= ride.host or not (num(v.s, 0, 1e5) and num(v.x, -30, 30) and num(v.vx, -200, 200) and num(v.v, 0, 120) and num(v.y, -1e4, 1e4) and num(v.vy, -300, 300)) then return end
		local now = workspace:GetServerTimeNow()
		local dt = math.clamp(now - (d.driveT or now - 0.1), 0, 1.5)
		d.driveT = now
		if v.s > log.s + 95 * dt + 12 then return end -- nobody is that quick
		heard = now
		log.s, log.x, log.vx, log.v, log.y, log.vy, log.air = math.clamp(v.s, log.s, lay.total), v.x, v.vx, v.v, v.y, v.vy, v.a == true
		while log.next <= #lay.things and lay.things[log.next].s < log.s + Ride.FRONT - 8 do log.next += 1 end
		if type(v.ev) == "table" then for k = 1, math.min(12, #v.ev) do if type(v.ev[k]) == "table" then event(v.ev[k][1], v.ev[k][2]) end end end
		for _, q in M:players() do if q ~= p then M:cueTo(q, "log", { s = log.s, x = log.x, vx = log.vx, v = log.v, y = log.y, vy = log.vy, a = log.air, w = v.w }) end end
	end)
	M:on("lean", function(p, v)
		if not num(v.k, -1, 1) or p.UserId == ride.host then return end
		leans[p] = v.k
		local sum, n = 0, 0
		for q, k in leans do
			if q.Parent and M:isHeld(q) then
				sum += k
				n += 1
			end
		end
		local h = host()
		if h then M:cueTo(h, "ride_lean", { k = sum, n = n }) end
	end)
	M:on("hop", function(p)
		local h = host()
		if h and p ~= h then M:cueTo(h, "ride_hop", {}) end
		M:cue("ride_up", { by = p.UserId })
	end)
	M:on("blast", function(p, v)
		local w = M.ctx.wandOf and M.ctx.wandOf(p) or nil
		local pr = NightWand.of(w, w and WandMath.combat(w) or nil)
		local dmg, reach, gap = Ride.blast(pr)
		local now = os.clock()
		if now - (rate[p] or -9) < gap * 0.8 then return end
		rate[p] = now
		if v.stump then
			if stump.open and v.stump == stump.n then
				stump.hp -= dmg
				d.stumpHits = (d.stumpHits or 0) + 1
				local dead = stump.hp <= 0
				if dead then
					stump.open = false
					d.beaten = (d.beaten or 0) + 1
				end
				M:cue("ride_stump", { n = stump.n, what = if dead then "beaten" else "hit", hp = math.max(0, stump.hp), by = p.UserId, s = log.s })
				if dead and d.len < Ride.LENGTHS then -- it had one in its mouth
					d.len += 1
					M:cue("ride_len", { n = d.len, back = true })
				end
			end
			return
		end
		local t = type(v.i) == "number" and lay.things[v.i]
		if not t or log.gone[t.i] or t.kind == "acorn" or t.kind == "sheep" or t.s - log.s > reach + 60 then return end
		local function strike(q, n)
			if not q or log.gone[q.i] or q.kind == "acorn" or q.kind == "sheep" or q.kind == "door" and q ~= t then return end
			hp[q.i] -= n
			if hp[q.i] <= 0 then gone(q.i, "blast", p.UserId) else M:cue("ride_hit", { i = q.i, by = p.UserId, n = n }) end
		end
		strike(t, dmg)
		if pr.wide > 0 or pr.trick == "shake" then -- the neighbours too
			for i = t.i - 4, t.i + 4 do
				local q = lay.things[i]
				if q and q ~= t and math.abs(q.s - t.s) < 12 and math.abs(q.x - t.x) < 16 then strike(q, dmg * 0.6) end
			end
		elseif pr.trick == "jump" then
			for i = t.i + 1, math.min(#lay.things, t.i + 12) do
				local q = lay.things[i]
				if Ride.KIND[q.kind].hurts and not log.gone[q.i] then strike(q, dmg) break end
			end
		end
	end)
	M:goal("ride")
	local told, sent = 0, 0
	while log.s < lay.total - 2 do
		local dt = task.wait(0.05)
		local now = workspace:GetServerTimeNow()
		if now - heard > TUNE.quiet and now > ride.t0 + 1.7 then -- nobody at the helm: the log finds its own way
			d.auto = (d.auto or 0) + dt
			local out = {}
			local before = log.gone
			log.gone = table.clone(before) -- `event` does the crossing out
			local steer, hop = Ride.pilot(log, lay, 0.35)
			if hop then Ride.hop(log, 1) end
			for _ = 1, 3 do Ride.step(log, lay, steer, dt / 3, out) end
			log.gone, log.done = before, nil
			for _, e in out do event(e[1], e[2]) end
			sent += dt
			if sent > 0.1 then
				sent = 0
				M:cue("log", { s = log.s, x = log.x, vx = log.vx, v = log.v, y = log.y, vy = log.vy, a = log.air, w = log.wipe, own = true })
			end
		end
		-- the stump comes and goes by where the log is
		for _, e in lay.stump do
			local mode = Ride.stumpAt(e, log.s)
			if mode and stump.n ~= e.n then
				stump = { n = e.n, hp = e.hp, e = e }
				M:cue("ride_stump", { n = e.n, what = "comes", hp = e.hp })
			end
			if mode == "face" and stump.n == e.n and stump.open == nil then stump.open = true end
			if stump.n == e.n and stump.open and mode == "face" and select(4, Ride.stumpAt(e, log.s)) >= 1 then -- nobody stopped it: it takes a bite
				stump.open = false
				d.fed = (d.fed or 0) + 1
				M:cue("ride_stump", { n = e.n, what = "fed", s = log.s })
				d.len = math.max(1, d.len - 1)
				M:cue("ride_len", { n = d.len, bite = true })
			end
		end
		told += dt
		if told > 0.5 then
			told = 0
			M.prize = reward(M)
		end
	end
	-- ── off the edge ──
	M:goal("fly")
	M.prize = reward(M)
	M:keep("ride_fly", { t0 = workspace:GetServerTimeNow() + 0.05, n = d.len, got = d.got, all = d.all, sheep = d.sheep, x = log.x })
	task.wait(TUNE.fly)
	M:goal("home")
	local perfect = d.len >= Ride.LENGTHS
	if d.beaten == 3 then for _, p in M:players() do M:award(p, M:line("award_stump")) break end end
	if perfect then for _, p in M:players() do M:award(p, M:line("award_whole")) end end
	task.wait(1.6)
	M:toast(if perfect then "home_whole" elseif d.len >= 3 then "home_clip" else "home_smash", "good")
	M:grade({
		{ text = "The log came down whole", k = (d.len - 1) / (Ride.LENGTHS - 1), w = 2, n = `{d.len} of {Ride.LENGTHS} lengths`, tip = "Lean round the rocks, hop the trunks, and blast what you can't" },
		{ text = "Golden acorns", k = (d.got or 0) / math.max(1, d.all or 1) * 1.15, n = `{d.got or 0} of {d.all or 0}`, tip = "The acorns lie on the best line down" },
		{ text = "Beat the stump", k = (d.beaten or 0) / 3, n = `{d.beaten or 0} of 3`, tip = "When the stump rears up, blast it before you reach it" },
	})
	task.wait(math.max(1, TUNE.home - 1.6))
	local c = M:ask(M:up()[1], "oak")
	M.prize = reward(M)
	M:cue("ride_choice", { how = c })
	M:toast(if c == "kind" then "planted" else "burnt", if c == "kind" then "good" else "info")
	task.wait(3.6)
	return reward(M)
end
Kit.Lines.text.oak = {
	goals = { fell = "Cut it down: hold, and aim at the light in the grain", run = "It's going", ride = "Lean round the rocks, hop the trunks, blast the rest", fly = "", home = "Home" },
	ask = "The stump has swum the whole pond after you. It's looking at your pocket. There's an acorn in there, and it was his.",
	ask_kind = "Plant it in him", ask_cruel = "Boil him down (3 more resin)",
	planted = "He shuts his eyes. In a hundred years, somebody will need an oak.",
	burnt = "He burns very well. He'd have been proud of that, once.",
	one_wand = "That's the only one you brought.",
	wind = "The wind gets tired of waiting, and does it for you.",
	home_whole = "Every last piece of it. The miller is going to want a word.",
	home_clip = "Most of a tree. The mountain kept the rest.",
	home_smash = "Kindling, mostly. But what a way to get it.",
	best_whole = "Brought the whole tree down", best_clip = "Brought most of it down", best_smash = "Brought the splinters down",
	award_stump = "Taught A Stump Some Manners", award_whole = "Rode It Whole",
}
return Kit.mission({ id = "oak", area = "Area_oak", minutes = 6, play = play, finish = reward, combat = false })
