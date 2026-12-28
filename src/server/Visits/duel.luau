--!nonstrict
-- THE DUEL: Isidor Crake, who puts out lights. Owner: cast. Under two minutes, one to four players.
--   1 the lights go out down the road, one after another, towards you. The queue puts its lanterns down and backs away
--   2 he asks: your best wand against his, or pay him to leave (that is a real answer; nobody at the counter = he is paid)
--   3 we bow. He counts to three and draws on two
--   4 by lamplight: bolts, a sweep of shadow, and he is somewhere else
--   5 in the dark: he cannot be hurt where it is dark. The lanterns people left on the ground can be lit with a spell; near a lit one he burns; he goes round putting them out again
--   6 the lock: he borrows the best wand off your counter, and the two spells meet in the middle. Every spell of yours pushes it back, and with every yard one more lamp comes on
--   won: his wand in pieces (a core, brass), the bounty, and the whole street with its lights back on. lost: he takes the wand, and one night it comes back in somebody else's hand
-- Built on the night missions' kit (watchdog, wards, parries, tells), so it can never hang. The dark itself is drawn by client/Visitors (cues visit_dark, visit_relight, visit_lock).
local Shared = game:GetService("ReplicatedStorage").Shared
local Net = require(Shared.Net)
local Actor = require(Shared.Actor)
local Items = require(Shared.Items)
local Balance = require(Shared.Balance)
local Crake = require(Shared.Story.Crake)
local Kit = require("../Missions/_kit")
local State = require("../State")
local Players = require("../Players")
local Economy = require("../Economy")
local Cast = require("../Cast")
local Combat = Kit.Combat
local D = State.data
local V3, CF, FLAT = Vector3.new, CFrame.new, Vector3.new(1, 0, 1)
local rng = Cast.rng
local T = { dark = 46, lamp = 13, snuff = 1.5, lockWin = 0.076, lockPull = 0.088, lockTime = 18, tries = 2, hits = 21, ink = "#7d5bd6" }
local LOOK = { groups = { body = "tall", outfit = "coat", cloak = "long", head = "long", nose = "hook", hair = "swept", beard = "short", brow = "heavy", hat = "wide", extra = "none" },
	colors = { skin = "#cdbfb0", hair = "#1a1a1d", outfit = "#17191c", cloak = "#101214", hat = "#141517", trim = "#3a3d42", vest = "#23312c", legs = "#17181b", boots = "#0e0e10", eyes = "#b9c4c0" }, scale = 1.07 }
local Duel: any = { from = 1, gap = 6, weight = 1, TUNE = T }

local function cue(kind, data) Net.all("MissionCue", kind, data) end
local function face(p: Vector3, to: Vector3) return Kit.face(p, to - p) end
local function say(M, key, o)
	o = o or {}
	M:say("crake", Crake.pick(rng, key, M.visit, o.vars), { raw = true, actor = if o.hidden then nil else M.crake, mood = o.mood or "cold", anim = o.anim, wait = o.wait })
end
-- a place on the ground of the arena: along = towards where he came from, side = across the road
local function spot(M, along, side) return M:ground(M.mid + M.dir * along + M.side * side) end
local function free(M, p: Vector3) return Combat.wallBetween(M.mid + V3(0, 3, 0), p + V3(0, 3, 0)) == nil end
local function somewhere(M, near: number, far: number)
	for _ = 1, 12 do
		local a = M:rand(0, math.pi * 2)
		local r = M:rand(near, far)
		local p = spot(M, math.cos(a) * r, math.clamp(math.sin(a) * r, -7, 7))
		local ok = free(M, p)
		for _, q in M:up() do if ((M:pos(q) - p) * FLAT).Magnitude < 7 then ok = false end end
		if ok then return p end
	end
	return spot(M, M:rand(6, 11), 0)
end
local function shift(M, to: Vector3) -- a step through the dark
	local c = M.crake
	M:fx("shadowBurst", CF(c.Position + V3(0, 3, 0)))
	M:sound("whoosh", c.Position, { pitch = 0.7 })
	local t = M:nearest(to)
	Actor.move(c, face(to, if t then M:pos(t) else M.mid), 0)
	M:fx("shadowBurst", CF(to + V3(0, 3, 0)))
end
local function turn(M, p) if p then Actor.move(M.crake, face(M.crake.Position, M:pos(p)), 0) end end
local function bolt(M, p, o)
	local c = M.crake
	local from = c.Position + c.CFrame.LookVector * 1.7 + V3(0, 4, 0)
	M:sound("enemy_cast", from)
	local to = M:pos(p) + V3(0, 0.3, 0)
	if o.lead then to += (M:root(p).AssemblyLinearVelocity or V3()) * FLAT * o.lead end
	if o.off then to += o.off end
	Combat.bolt({ from = from, to = to, speed = o.speed or 40, dmg = o.dmg or 9, owner = M.e, color = T.ink, life = 3 })
end

-- ── three: we bow ─────────────────────────────────────────────────────────────
local function manners(M)
	local c = M.crake
	M:goal("bow")
	M:anim(c, "bow")
	say(M, "bow", { anim = false })
	M:wait(2.2)
	say(M, "count", { anim = "idle" })
	M:wait(1.5)
	M:goal("draw")
	Combat.tell(c, { time = 1.05, kind = "bolt", color = T.ink })
	M:sound("tell_bolt", c.Position)
	say(M, "two", { anim = "idle" })
	M:wait(1.05)
	Actor.anim(c, "cast")
	for _, p in M:up() do bolt(M, p, { speed = 46, dmg = 12 }) end
	M:wait(0.7)
	say(M, "cheat", { mood = "sly" })
	M:wait(0.6)
end
-- ── four: by lamplight ──────────────────────────────────────────────────────
local function volley(M)
	local p = M:nearest(M.crake.Position)
	if not p then return end
	turn(M, p)
	M:anim(M.crake, "angry")
	Combat.tell(M.crake, { time = 0.8, kind = "bolt", color = T.ink })
	M:wait(0.8)
	local n = 2 + (if M.visit > 1 then 1 else 0)
	for i = 1, n do
		local l = M:up()
		if #l == 0 or M.e:stunned() then return end
		local q = l[(i - 1) % #l + 1]
		turn(M, q)
		Actor.anim(M.crake, "cast")
		bolt(M, q, { lead = if i > 1 then 0.25 else nil })
		M:wait(0.42)
	end
end
local function sweep(M) -- the shadow of the whole road, laid down flat
	local p = M:nearest(M.crake.Position)
	if not p then return end
	turn(M, p)
	M:anim(M.crake, "point")
	local at = M:ground(M.crake.Position)
	Combat.slam({ owner = M.e, at = at, dir = Kit.unit((M:pos(p) - at) * FLAT), len = 26, width = 6, shape = "line", time = 1.15, dmg = 15, noward = true, push = 14, color = T.ink, kind = "sign" })
	M:wait(1.5)
end
local function lamplight(M, untilK)
	M:goal("lamplight")
	local i, t0 = 0, os.clock()
	while M.e.hp > M.e.max * untilK and os.clock() - t0 < 34 do
		i += 1
		if M.e:stunned() then M:wait(0.3) continue end
		if i % 3 == 0 then sweep(M) else volley(M) end
		M:anim(M.crake, "idle")
		M:wait(math.max(0.35, 0.9 - 0.1 * M.visit))
		if i % 2 == 0 and not M.e:stunned() then shift(M, somewhere(M, 6, 12)) end
	end
end
-- ── five: in the dark ───────────────────────────────────────────────────────
local function lampNear(M, p: Vector3)
	for _, l in M.lamps do if l.lit and ((l.at - p) * FLAT).Magnitude < T.lamp then return l end end
	return nil
end
local function setLamp(M, l, on)
	if l.lit == on then return end
	l.lit = on
	l.a:SetAttribute("Lit", on)
	M:sound(if on then "match_light" else "wand_fizzle", l.at)
	if on then M:fx("embers", CF(l.at + V3(0, 1.2, 0)), { n = 8 }) end
	local n = 0
	for _, x in M.lamps do if x.lit then n += 1 end end
	M:bars({ { id = "lamps", label = "Lanterns lit", value = n, max = #M.lamps, color = "#ffb46b" } })
	if n == #M.lamps and M.phase == "dark" then -- nowhere left to stand
		M.e:stun(3.2)
		say(M, "burn", { mood = "angry", anim = "hurt" })
	end
end
local function dark(M, untilK)
	M.phase = "dark"
	say(M, "dark")
	M:wait(1.3)
	for _, l in M.lamps do setLamp(M, l, false) end
	M:keep("visit_dark", { t0 = workspace:GetServerTimeNow(), from = M.crake.Position, speed = 60, all = true })
	M:sound("wand_fizzle", M.mid)
	M.crake:SetAttribute("Unseen", true)
	M:goal("dark")
	shift(M, somewhere(M, 8, 13))
	local t0, saidAt = os.clock(), 0
	while M.e.hp > M.e.max * untilK and os.clock() - t0 < T.dark do
		if M.e:stunned() then M:wait(0.25) continue end
		local c = M.crake
		local lit = nil
		for _, l in M.lamps do if l.lit then lit = l end end
		if lit and (lit.since or 0) < os.clock() - 1.6 then -- he cannot leave a light alone: he comes to it, and that is when you have him
			local side = Kit.unit((lit.at - M.mid) * FLAT, M.dir)
			shift(M, M:ground(lit.at + side * 3))
			Actor.move(c, face(c.Position, lit.at), 0)
			M:anim(c, "point")
			local t, hp = 0, M.e.hp
			Combat.tell(c, { time = T.snuff, kind = "bolt", color = T.ink })
			while t < T.snuff and M.e.hp >= hp and not M.e:stunned() do t += M:wait(0.1) end
			if t >= T.snuff and not M.e:stunned() then setLamp(M, lit, false) else M:wait(0.6) end
			lit.since = os.clock()
		else
			local p = M:nearest(c.Position)
			if p then
				turn(M, p)
				if os.clock() - saidAt > 6 then
					saidAt = os.clock()
					say(M, "whisper", { hidden = true, anim = false })
				end
				Combat.tell(c, { time = 0.9, kind = "bolt", color = T.ink }) -- the glint is all there is to see of him
				M:wait(0.9)
				if not M.e:stunned() then
					Actor.anim(c, "cast")
					bolt(M, p, { speed = 36, dmg = 8 })
					M:wait(0.5)
					shift(M, somewhere(M, 6, 13))
				end
			end
			M:wait(0.7)
		end
	end
	M.crake:SetAttribute("Unseen", nil)
	M.phase = "lit"
end
-- ── six: the lock ─────────────────────────────────────────────────────────────
local function lock(M): boolean
	local c = M.crake
	say(M, "enough", { mood = "angry", anim = "angry" })
	M:wait(1.4)
	shift(M, spot(M, 10, 0))
	local best = nil
	for _, w in D.wands do if not best or w.grade > best.grade then best = w end end
	if best then
		c:SetAttribute("Holding", Items.wandModel(best))
		Actor.anim(c, "take")
		say(M, "borrow", { mood = "sly", anim = false })
	else say(M, "bare", { mood = "sly" }) end
	M.stake = best
	M:wait(2.2)
	M.phase = "lock"
	M.e.filter = function() return 0 end -- from here it is a matter of holding on
	for try = 1, T.tries do
		M:goal("lock")
		M:anim(c, "cast")
		c:SetAttribute("Anim", "hold")
		local n = M:count()
		local k, t = 0.5, 0
		M.heave = 0
		M:sound("ward_up", c.Position, { pitch = 0.6 })
		while t < T.lockTime and k > 0 and k < 1 do
			local dt = M:wait(0.1)
			t += dt
			k += M.heave * T.lockWin / (0.35 + 0.65 * n) - T.lockPull * dt * (1 + 0.015 * t) * (if M.ctx.mercy > 0 then 0.75 else 1)
			M.heave = 0
			k = math.clamp(k, 0, math.min(1, 0.5 + 0.1 * t)) -- four of you may be strong, but it is still five seconds that people talk about
			M.lockK = k
			cue("visit_lock", { a = c, k = k, at = M.mid, color = T.ink, mine = if best then Items.materials[best.core].color else nil })
			M:bars({ { id = "lock", label = "Hold him", value = k, max = 1, color = "#ffb46b" } })
		end
		if k > 0.5 then
			cue("visit_lock", nil)
			return true
		end
		cue("visit_lock", { a = c, burst = true })
		M:sound("explode", M.mid, { vol = 0.7 })
		M:fx("shadowBurst", CF(M.mid + V3(0, 3, 0)))
		for _, p in M:up() do
			M:hurt(p, 22, c.Position, { noward = true })
			M:push(p, Kit.unit((M:pos(p) - c.Position) * FLAT, -M.dir) * 26 + V3(0, 14, 0), 0.3)
		end
		M:wait(1.8)
		if try < T.tries then say(M, "whisper", { anim = false }) end
	end
	return false
end

local function play(M)
	local c = M.crake
	local sum, n = 0, 0
	for _, p in M:players() do
		sum += Combat.stats(p).dmg or 8
		n += 1
	end
	local hp = (if n > 0 then sum / n else 8) * T.hits * math.max(1, n) ^ 0.85 * (if M.ctx.mercy > 0 then 0.8 else 1) * (1 + 0.1 * math.min(3, M.visit - 1))
	M.e = Combat.enemy(c, { hp = hp, radius = 1.7, height = 3.2, stagger = hp * 0.2, stunTime = 1.5, parryStun = 1.3, onHit = function(e, info)
		if info.dmg and info.dmg > 0 then
			Actor.anim(c, "hurt")
			if os.clock() - (M.spoke or 0) > 5 then
				M.spoke = os.clock()
				say(M, if info.parry then "parry" elseif M.phase == "dark" then "burn" else "hit", { mood = "surprised", anim = false })
			end
		end
	end })
	M.floor = 0.62
	M.e.filter = function(e, dmg) -- he never simply falls over: each part ends where the next begins. And where there is no light there is nothing to hit
		if M.phase == "dark" then
			if not lampNear(M, c.Position) then
				M:fx("smoke", CF(c.Position + V3(0, 3, 0)), { n = 4, color = "#15121c" })
				return 0
			end
			dmg *= 1.6
		end
		return math.clamp(dmg, 0, math.max(0, e.hp - math.max(1, e.max * M.floor - 1)))
	end
	M:onCast(function(p, origin, dir)
		if M.phase == "lock" then
			local d = c.Position + V3(0, 3.5, 0) - origin
			if d.Magnitude > 0.1 and dir.Unit:Dot(d.Unit) > 0.86 then M.heave = math.min((M.heave or 0) + 1, 2 * M:count()) end
		end
	end)
	for _, l in M.lamps do -- the lanterns people left on the ground: a spell lights them
		l.e = Combat.enemy(l.a, { hp = 1, thing = true, radius = 1.5, height = 0.9, onHit = function()
			if M.phase == "dark" and not l.lit then
				l.since = os.clock()
				setLamp(M, l, true)
			end
		end })
	end
	manners(M)
	M.phase = "lit"
	lamplight(M, 0.62)
	M.floor = 0.3
	dark(M, 0.31)
	return { success = lock(M) }
end
Duel.mission = Kit.mission({ id = "duel", play = play, finish = function(M, why)
	return { success = why == "error" or why == "time" and (M.lockK or 0) > 0.5, broke = why == "error" }
end })

-- ── everything round it ────────────────────────────────────────────────────────
local function scatter(line, from: Vector3, axis: Vector3) -- the queue sets its lanterns down and backs off, still watching
	local put = {}
	for i, e in line do
		local a = e.actor
		if a and a.Parent and not e.gone then
			if a:GetAttribute("Lamp") then
				table.insert(put, a.Position)
				a:SetAttribute("Lamp", nil)
				e.lamp = true
			end
			a:SetAttribute("Mood", "afraid")
			a:SetAttribute("LookAt", from + V3(0, 4, 0))
			local to = a.Position - axis * (17 + i * 3) + V3(0, 0, if i % 2 == 0 then 2.5 else -2)
			e.home = a:GetAttribute("Mood")
			e.speed, e.was = 9, e.speed
			task.delay(0.4 * i, function() if not e.gone then e.goal = Kit.face(to, from - to) end end)
		end
	end
	return put
end
local function comeBack(line)
	for _, e in line do
		if e.actor and e.actor.Parent and not e.gone then
			e.speed = e.was or e.speed
			e.spot, e.goal = nil, nil
			e.actor:SetAttribute("Mood", "happy")
			e.actor:SetAttribute("LookAt", nil)
			if e.lamp then e.actor:SetAttribute("Lamp", "hand") end
		end
	end
end
function Duel.run(q, visit: number)
	local out = {} -- everything that has to go away again
	local start, counter = Cast.spot("QueueStart"), Cast.spot("Customer")
	local indoors = Cast.indoors()
	local axis = Kit.unit((start.Position - counter.Position) * FLAT, V3(1, 0, 0))
	local cost = math.max(3, math.min(math.max(3, math.floor(D.coins * 0.5)), Balance.bounty(D.stage)))
	local spotAt = if indoors then Cast.spot("Door") * CF(0, 0, -5) else counter
	local far = ((start.Position - spotAt.Position) * FLAT).Magnitude
	if far > 44 then start = CF(start.Position:Lerp(spotAt.Position, 1 - 44 / far)) * start.Rotation end -- he is only seen when the last lamp but yours has gone
	local crake = Actor.spawn("customer", start, { Look = LOOK, Who = "crake", Mood = "cold", Unlit = true }, nil, "Crake")
	table.insert(out, crake)
	Cast.actors.crake = crake
	local function done(how)
		D.flags.duelDay, D.flags.duelHow = D.day, how
		Net.all("MissionCue", "visit_relight", { t0 = workspace:GetServerTimeNow(), from = counter.Position, speed = 26 })
		Cast.actors.crake = nil
		task.delay(1, comeBack, q.line)
		return how
	end
	-- 1 the lights
	local pace = 5.2
	Net.all("MissionCue", "visit_dark", { t0 = workspace:GetServerTimeNow(), from = start.Position + axis * 24, speed = 8.5, spare = counter.Position })
	Net.all("Sound", "crow", start.Position, { vol = 0.8 })
	Net.all("Sound", "amb_hush", nil, { vol = 0.5 })
	Cast.goal("visitor", {}, "Something is coming down the road")
	local put = scatter(q.line, start.Position, axis)
	Cast.say("narrator", Crake.pick(rng, "hush"), { wait = false })
	task.wait(2.6)
	local w = q.line[1]
	if w and w.actor.Parent then Cast.say(w.case.name, Crake.pick(rng, "wat"), { actor = w.actor, mood = "frightened", wait = false }) end
	local there = false
	local walk = task.spawn(function()
		Actor.walk(crake, Cast.dry({ spotAt.Position }, crake.Position), pace, if indoors then nil else counter)
		there = true
	end)
	local t = 0
	while not there and t < 11 do
		t += task.wait(0.55)
		Net.all("Sound", "step_water", crake.Position, { vol = 0.7, pitch = 0.8 })
	end
	if not there then -- one pair of feet, one walk
		task.cancel(walk)
		Actor.move(crake, spotAt, 0)
	end
	if indoors then
		Net.all("Sound", "door_open", crake.Position)
		Actor.walk(crake, Cast.path(counter.Position, crake.Position), pace, counter)
	end
	Actor.anim(crake, "idle")
	-- 2 the question
	Cast.say("crake", Crake.pick(rng, "hello", visit), { actor = crake, mood = "cold", anim = "bow" })
	local pay = D.coins >= 3
	local got = Cast.ask(nil, { speaker = "crake", actor = crake, mood = "cold", auto = 25, default = if pay then "pay" else "fight", text = Crake.pick(rng, "offer", visit, { coins = cost }),
		choices = if pay then { { id = "fight", text = "Draw your wands" }, { id = "pay", text = `Pay him {cost} coins` } } else { { id = "fight", text = "Draw your wands" }, { id = "pay", text = "We've nothing to pay you with" } } })
	if got == "pay" then
		if pay then
			Economy.coins(-cost)
			Net.all("Sound", "coin", crake.Position)
		end
		Economy.rep(Balance.rep.duelPaid)
		Cast.say("crake", Crake.pick(rng, "pay"), { actor = crake, mood = "tired", anim = "shake" })
		task.delay(2, function()
			Actor.walk(crake, { start.Position }, 6)
			crake:Destroy()
		end)
		task.wait(2)
		return done("paid")
	end
	Cast.say("crake", Crake.pick(rng, "fight", visit), { actor = crake, mood = "surprised", wait = false })
	task.wait(1.6)
	-- the ground: the road in front of the cart, or the Lane outside the door
	local ground = if indoors then Cast.spot("Door").Position + V3(0, 0, -15) else counter.Position + V3(0, 0, -7)
	local ctx: any = { flags = D.flags, day = D.day, chapter = D.chapter, shop = D.stage, rng = rng, level = visit, mercy = if D.flags.duelHow == "lost" then 1 else 0 }
	local ms: any = { id = "duel", title = Crake.name, objective = "", step = "", bars = {}, haul = {} }
	local stop = workspace:GetServerTimeNow() + 170
	local function push() State.patch({ mission = ms, objective = ms.objective }) end
	function ctx.players() return Players.list() end
	function ctx.setObjective(_, step)
		ms.step, ms.objective = step or "", Crake.goals[step or ""] or ""
		push()
	end
	function ctx.setBars(b)
		ms.bars = b or {}
		push()
	end
	function ctx.toast(text, tone) if text ~= "" then Net.all("Toast", { text = text, tone = tone or "info" }) end end
	function ctx.fx(name, cf, p) Net.all("FX", name, cf, p) end
	function ctx.sound(name, pos, p) Net.all("Sound", name, pos, p) end
	function ctx.say(who, text, o) Cast.say(who, text, { actor = o and o.actor, mood = o and o.mood, wait = false, auto = o and o.auto }) end
	function ctx.choice(p, c) return Cast.ask(p, c) end
	function ctx.timeLeft() return math.max(0, stop - workspace:GetServerTimeNow()) end
	function ctx.ended() return ctx.timeLeft() <= 0 or D.phase ~= "Day" end
	if indoors then
		ctx.setObjective(nil, "out")
		Cast.say("crake", Crake.pick(rng, "outside"), { actor = crake, mood = "cold", wait = false })
		Actor.walk(crake, Cast.path(ground, crake.Position), 7)
		local t = 0
		while t < 14 do -- whoever dawdles finds himself in the road all the same
			t += task.wait(0.25)
			local late = false
			for _, p in Players.list() do
				local r = Players.root(p)
				if r and ((r.Position - ground) * FLAT).Magnitude > 20 then late = true end
			end
			if not late then break end
		end
		for i, p in Players.list() do
			local r = Players.root(p)
			if r and ((r.Position - ground) * FLAT).Magnitude > 20 then r.CFrame = Kit.face(ground - axis * 8 + V3(0, 3, (i - 2.5) * 2), axis) end
		end
	end
	Players.fighting = true
	Players.autoEquip()
	Actor.walk(crake, { ground + axis * 9 }, 6, Kit.face(ground + axis * 9, -axis))
	-- the lanterns that were left behind: where people stood, or handed out along the road
	local lamps = {}
	local side = V3(-axis.Z, 0, axis.X)
	for i, o in { { -3, 7 }, { 6, -7.5 }, { 12, 6.5 } } do
		local at = ground + axis * o[1] + side * o[2]
		local p = put[i]
		if p and ((p - ground) * FLAT).Magnitude < 15 and ((p - ground) * FLAT).Magnitude > 5 then at = p end
		local a = Actor.spawn("real_lantern", CF(at), { Lit = true, Lantern = true }, nil, "LeftLantern")
		table.insert(out, a)
		table.insert(lamps, { a = a, at = at, lit = true })
	end
	local real = Duel.mission.run
	Duel.setup = function(M)
		M.crake, M.visit, M.mid, M.dir, M.side, M.lamps, M.phase = crake, visit, ground, axis, side, lamps, "bow"
	end
	Kit.setup = Duel.setup
	local r = real(ctx)
	Kit.setup = nil
	Players.fighting = false
	State.patch({ mission = State.NIL, objective = "" })
	for _, p in Players.list() do if not Players.isUp(p) then Players.revive(p) end end
	Players.restoreAll()
	-- 6 how it ended
	local L = Economy.day
	crake:SetAttribute("Unseen", nil)
	if r.success then
		local prize = Balance.bounty(D.stage)
		L.duels += 1
		D.flags.duels = (D.flags.duels or 0) + 1
		Actor.anim(crake, "down")
		Net.all("FX", "confetti", CF(ground + V3(0, 5, 0)), { small = true })
		Net.all("Sound", "sting_sold")
		local how = done("won")
		task.wait(2.6)
		Actor.anim(crake, "bow")
		crake:SetAttribute("Holding", nil)
		Cast.say("crake", Crake.pick(rng, "won", visit), { actor = crake, mood = "surprised" })
		Cast.say("crake", Crake.pick(rng, "gift"), { actor = crake, mood = "warm", anim = "offer" })
		Economy.coins(prize, "bounty")
		L.bounty += prize
		Economy.give("brass", 1)
		local core = ({ "feather", "feather", "whisker", "unicorn_given", "serpent", "phoenix" })[D.stage]
		Economy.give(core, 1)
		Economy.rep(Balance.rep.duelWon)
		for _, p in Players.list() do Economy.stat(p, "duels", 1) end
		Net.all("Toast", { text = `Isidor Crake, beaten at your own counter. {prize} coins, and out of his wand: {string.lower(Items.materials[core].name)} and a brass ferrule`, tone = "good", icon = "star" })
		Cast.say("crake", Crake.pick(rng, "leave"), { actor = crake, mood = "warm", wait = false })
		require("../Patterns").check()
		task.wait(1.5)
		task.spawn(function()
			Actor.walk(crake, { start.Position }, 4.6)
			crake:Destroy()
		end)
		for _, a in out do if a ~= crake then a:Destroy() end end
		return how
	end
	local stake = nil -- the best wand on the counter, but never the last one
	if next(D.wands) and next(D.wands, next(D.wands)) then for _, w in D.wands do if not stake or w.grade > stake.grade then stake = w end end end
	Cast.say("crake", Crake.pick(rng, "lost", visit), { actor = crake, mood = "sad", anim = "bow" })
	if stake then
		Economy.removeWand(stake.id)
		crake:SetAttribute("Holding", Items.wandModel(stake))
		local kind, days = Balance.consequence(rng(), D.stage) -- it comes back, one night, in somebody else's hand
		D.flags.grudges = D.flags.grudges or {}
		table.insert(D.flags.grudges, { kind = kind, day = D.day + days, wand = stake, name = Crake.name })
		D.flags.darkWands = D.flags.darkWands or {}
		table.insert(D.flags.darkWands, 1, stake)
		while #D.flags.darkWands > 6 do table.remove(D.flags.darkWands) end
		D.flags.missed = (D.flags.missed or 0) + 1 -- opens the story beat "wand_back"
		Net.all("Toast", { text = `Crake has taken {stake.name}. He'll have shown it to somebody by the weekend`, tone = "bad", icon = "skull" })
	else Net.all("Toast", { text = "He looks along the counter, and leaves you your last one. That is somehow worse", tone = "bad", icon = "skull" }) end
	Economy.rep(Balance.rep.duelLost)
	task.wait(1)
	local how = done("lost")
	task.spawn(function()
		Actor.walk(crake, { start.Position }, 5)
		crake:Destroy()
	end)
	for _, a in out do if a ~= crake then a:Destroy() end end
	return how
end
return Duel
