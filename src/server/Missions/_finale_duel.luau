--!nonstrict
-- The duel. Three stages, three skills, no health bar: 1 his manners (read, ward, step, keep still), 2 which of him is him (the counter's rules, turned round), 3 the worst wand in the shop. Owner: finale.
-- Cues: fin_hush {t0, time}  fin_true {a} | {}  fin_silence {on, from}  fin_ring {t0, from, speed}  fin_twig {who = userId | nil, model}  fin_cup {ok, left}  fin_numb  fin_shout {who}      Inputs: cup {on}  shout {}
local Kit = require("./_kit")
local H = require("./_finale_kit")
local Allies = require("./_finale_allies")
local Shared = game:GetService("ReplicatedStorage").Shared
local Items = require(Shared.Items)
local Combat, Actor = Kit.Combat, Kit.Actor
local V3, FLAT = Vector3.new, Kit.FLAT
local Duel = {}
local TUNE = { buttons = 3, open = 4.2, still = 0.42, look = 34, faces = 3, ring = 16, every = 3.1, cup = 1.7, carry = 0.34, cupped = 0.1, breath = 3, shoutGap = 5 }
Duel.TUNE = TUNE
local function cold(M, who, key, o)
	o = o or {}
	M:say("hollow", key, { actor = who, mood = o.mood or "cold", vars = o.vars, wait = o.wait, anim = o.anim })
end
local function untouchable(M, a, o)
	local e = Combat.enemy(a, { hp = 100, radius = 2.1, height = 3, parryStun = 0, onHit = o.onHit })
	e.filter = function() return 0 end
	return e
end
local function vanish(M, a, to)
	M:fx("shadowBurst", CFrame.new(a.Position + V3(0, 3, 0)))
	if to then
		Actor.move(a, to, 0)
		M:fx("shadowBurst", CFrame.new(to.Position + V3(0, 3, 0)))
	end
end
-- everybody into the hall; whoever dawdles finds that the shop is shorter than it was
local function gather(M, mid)
	M:goal("hall")
	local function near(p) return ((M:pos(p) - mid) * FLAT).Magnitude < 15 and math.abs(M:feet(p).Y - mid.Y) < 5 end
	M:waitFor(function()
		for _, p in M:up() do if not near(p) then return false end end
		return #M:up() > 0
	end, 22)
	local entry = M:marker("FinaleHollow").Position
	for i, p in M:players() do
		if not near(p) then M:warp(p, H.facing(M:ground(entry + V3((i - 2.5) * 1.5, 0, -2)), mid)) end
	end
end

-- ── one: his manners ──────────────────────────────────────────────────────────────────────────────────────
local function manners(M, hollow, mid)
	local d = M.data
	d.stage, d.buttons = 1, 0
	local easy = M.ctx.mercy or 0
	local sold = M.flags.hollowWand
	local color = sold and Items.materials[sold.core] and Items.materials[sold.core].color or "#d8dce6"
	local hard = if sold then 1.15 else 1
	local open, quietT, hits = false, 0, 0
	local e
	local function button(by)
		open = false
		d.buttons += 1
		if by then d.scores[by] = (d.scores[by] or 0) + 1 end
		Actor.anim(hollow, "hurt")
		M:sound("hit_magic", hollow.Position)
		M:fx("sparkle", CFrame.new(hollow.Position + V3(0, 3.4, 0)))
		M:cue("shake", { k = 0.3, time = 0.4 })
		H.voices(M, 4)
		H.heal(M, 12)
	end
	e = untouchable(M, hollow, { onHit = function(_, info)
		if open or info.parry then -- his own bolt, sent back with compliments, counts at any time
			if d.buttons < TUNE.buttons then button(info.by) end
		elseif os.clock() - quietT > 9 and info.by then
			quietT = os.clock()
			M:toast("quietspell", "info")
		end
	end })
	d.hollowE = e
	local function hurt(res) if res == "hit" then hits += 1 H.voices(M, -3) end end
	local function bow() -- ward it, or better, send it back
		Actor.anim(hollow, "bow")
		M:cue("fin_act", { act = "bow" })
		Combat.tell(hollow, { time = 1.25, kind = "bolt", color = color })
		M:sound("tell_bolt", hollow.Position)
		M:wait(1.25)
		Actor.anim(hollow, "cast")
		for _, p in M:up() do
			local from = hollow.Position + hollow.CFrame.LookVector * 1.8 + V3(0, 3.9, 0)
			M:sound("enemy_cast", from)
			Combat.bolt({ from = from, to = M:pos(p) + V3(0, 0.4, 0), speed = 38, dmg = 15 * hard, owner = e, color = color, life = 3, ghost = true, onHit = function(_, r) hurt(r) end })
			M:wait(0.3)
		end
		M:wait(1)
	end
	local function sign() -- a V with a long tail, right through you. The safe place is between the strokes
		local p = M:nearest(hollow.Position)
		if not p then return end
		local at = M:ground(hollow.Position)
		local dir = Kit.unit((M:pos(p) - at) * FLAT)
		Actor.move(hollow, Kit.face(hollow.Position, dir), 0)
		hollow:SetAttribute("Aim", M:pos(p))
		M:anim(hollow, "point")
		M:cue("fin_act", { act = "sign" })
		M:sound("quill", hollow.Position, { vol = 1 })
		for _, a in { -0.33, 0.33 } do
			local v = (CFrame.fromAxisAngle(V3(0, 1, 0), a) * CFrame.new(dir)).Position
			Combat.slam({ owner = e, always = true, at = at + v * 2, dir = v, len = 30, width = 5.5, shape = "line", time = 1.35, dmg = 18 * hard, noward = true, push = 8, color = color, kind = "sign", onHit = function(_, r) hurt(r) end })
		end
		local foot = M:ground(M:feet(p))
		if hits == 0 and d.buttons > 0 then -- once you know the V, he remembers its tail
			Combat.slam({ owner = e, always = true, at = foot, r = 3, time = 2.3, dmg = 14 * hard, noward = true, color = color, kind = "sign", onHit = function(_, r) hurt(r) end })
			M:wait(1)
		end
		M:wait(1.9)
	end
	local function shush() -- whoever makes a sound pays for it
		M:anim(hollow, "think")
		M:sound("whoosh", hollow.Position)
		local t0 = workspace:GetServerTimeNow() + 1.1
		M:cue("fin_hush", { t0 = t0, time = 2, limit = TUNE.still })
		M:wait(1.35) -- a little grace: feet have weight
		local t, heard = 0, {}
		while t < 1.75 do
			t += M:wait(0.1)
			for _, p in M:up() do
				if not heard[p] and M:noise(p) > TUNE.still + easy * 0.08 then
					heard[p] = true
					hits += 1
					cold(M, nil, "h_heard")
					M:hurt(p, 16 * hard, hollow.Position, { noward = true })
					M:push(p, Kit.unit((M:pos(p) - hollow.Position) * FLAT) * 20, 0.25)
					H.voices(M, -3)
				end
			end
		end
		M:wait(0.5)
	end
	local acts = { bow = bow, sign = sign, shush = shush }
	local function slip(line) -- the opening
		open = true
		M:goal("opening")
		M:cue("fin_act", { act = "open" })
		Actor.anim(hollow, "nervous")
		cold(M, hollow, line or "h_open", { mood = "surprised", anim = false })
		local limit = TUNE.open + d.voices / 40 + easy * 0.8
		M:fx("glowrune", CFrame.new(hollow.Position + V3(0, 0.2, 0)))
		local before = d.buttons
		M:waitFor(function() return d.buttons > before end, limit)
		open = false
		M:goal("manners")
		if d.buttons > before and d.buttons < TUNE.buttons then cold(M, hollow, "h_button", { wait = 0.5, anim = false }) end
	end
	M:goal("manners")
	cold(M, hollow, "h_manners", { wait = 0.8 })
	-- each once, slowly, so that everybody has seen them
	local plan = { { "bow", "sign", "shush" }, { "bow", "sign", "bow" }, { "shush", "bow", "sign", "bow" } }
	if Allies.dragon(M, hollow) then button(nil) end
	local round, missed = 0, 0
	while d.buttons < (if M:left() < 220 then math.max(1, d.buttons) else TUNE.buttons) do -- late: he has a watch too
		round += 1
		hits = 0
		local had = d.buttons
		local l = if round <= #plan then plan[round] else M:shuffle(plan[2 + round % 2])
		for i, act in l do
			if d.buttons >= TUNE.buttons then break end
			local p = M:nearest(hollow.Position)
			if p then
				hollow:SetAttribute("LookAt", M:pos(p) + V3(0, 1.4, 0))
				Actor.move(hollow, Kit.face(hollow.Position, M:pos(p) - hollow.Position, hollow.CFrame.LookVector), 0)
			end
			acts[act]()
			H.bars(M, { label = "Buttons on his coat", value = TUNE.buttons - d.buttons, max = TUNE.buttons, color = "#8d9299" })
			if i < #l then M:wait(math.max(0.35, 0.9 - round * 0.12 + easy * 0.2)) end
		end
		if d.buttons >= TUNE.buttons then break end
		if hits == 0 or missed >= 1 or d.buttons > had then -- you were perfect, or he is embarrassed for you
			missed = 0
			slip()
		else
			missed += 1
			cold(M, hollow, "h_hit", { wait = 0.4 })
		end
		H.bars(M, { label = "Buttons on his coat", value = TUNE.buttons - d.buttons, max = TUNE.buttons, color = "#8d9299" })
		if d.buttons < TUNE.buttons then
			local to = H.spots(M, mid, 1, 4, { 5, 8 })[1]
			vanish(M, hollow, H.facing(to, mid))
		end
	end
	e:remove()
	H.bars(M, false)
end

-- ── two: which of him is him ──────────────────────────────────────────────────────────────────────────────
-- The false ones each show something no living person does. The true one is at most odd: he is a person, somewhere in there. And everything he took is still round him: thirteen shadows, small noises
local PAIRS = { { { "FrostBreath", "Gloves" }, { "BurntFootprints", "SmellSmoke" } }, { { "NoShadow", "LateBlink" }, { "FrostBreath", "Gloves" } }, { { "StillChest", "LateBlink", "NoShadow" }, { "NoShadow", "LateBlink" } } }
local ONE = { {}, { "SmellSmoke" }, { "Gloves" } }
local function which(M, hollow, mid)
	local d = M.data
	d.stage, d.found, d.wrong = 2, 0, 0
	local easy = M.ctx.mercy or 0
	Allies.phoenixEarly(M, mid)
	local uni = Allies.unicorn(M)
	if uni == "wronged" then M:toast("unicorn_wronged", "bad") end
	H.film(M, "WhichOne", { seconds = 2.6, at = mid + V3(0, 5, 0), title = M:line("which_title"), text = M:line("which_text") })
	hollow:Destroy()
	M:goal("which")
	while d.found < (if M:left() < 120 then math.max(1, d.found) else TUNE.faces) do
		local round = d.found + 1
		local n = math.min(6, 3 + round - 1 + (if Combat.scale().n >= 3 then 1 else 0) + (if uni == "wronged" then 1 else 0) - (if easy >= 2 then 1 else 0))
		local spots = M:shuffle(H.spots(M, mid, n, 6))
		local set, truth, solved = {}, M:int(1, n), false
		for i = 1, n do
			local t = i == truth
			local tells = if t then ONE[round] else M:pick(PAIRS[round])
			local a = M:actor("hollow", H.facing(spots[i], mid), { Mood = "cold", Tells = table.concat(tells, ","), Anim = "idle" }, nil, "hollow")
			local h = { a = a, truth = t }
			set[i] = h
			M:fx("shadowBurst", CFrame.new(a.Position + V3(0, 3, 0)))
			h.e = untouchable(M, a, { onHit = function(_, info)
				if solved or h.gone or not info.by then return end
				if h.truth then
					solved = true
					d.found += 1
					d.scores[info.by] = (d.scores[info.by] or 0) + 2
					Actor.anim(a, "hurt")
					M:sound("reveal_good", a.Position)
					M:fx("sparkle", CFrame.new(a.Position + V3(0, 3.4, 0)))
					H.voices(M, 5)
				else
					h.gone = true
					h.e:remove()
					M:fx("ghost", CFrame.new(a.Position + V3(0, 3, 0)))
					M:sound("hushed_die", a.Position)
					Actor.anim(a, "down")
					M:spawn(function() M:wait(0.7) a:Destroy() end)
					if info.parry then M:toast("parry_fake", "good") return end -- a parry is a fair question
					d.wrong += 1
					d.mistakes += 1
					H.voices(M, -7)
					M:toast("h_fake", "bad")
					for _, o in set do -- the others are very sorry about it, all together
						if not o.gone and M:root(info.by) then
							Combat.tell(o.a, { time = 1, kind = "bolt" })
							M:spawn(function()
								M:wait(1)
								if o.gone or solved or not M:isUp(info.by) then return end
								Combat.bolt({ from = o.a.Position + V3(0, 3.9, 0), to = M:pos(info.by), speed = 34, dmg = 11, owner = o.e, color = "#d8dce6", life = 3, ghost = true })
							end)
						end
					end
				end
			end })
		end
		M:wait(0.3)
		for _, h in set do M:anim(h.a, "bow") end
		local real = set[truth]
		M:keep("fin_true", { a = real.a })
		if round == 1 and uni == "kind" then
			M:spawn(function() M:wait(1.2) if not solved then Allies.unicornBows(M, real.a, mid) end end)
		end
		local limit = TUNE.look + d.voices * 0.16 + easy * 8
		local t, shotT, boned = 0, 5, false
		while not solved and t < limit do
			local dt = M:wait(0.1)
			t += dt
			H.bars(M, { label = "Before they change places", value = limit - t, max = limit, color = "#8d9299" })
			if t > shotT and #M:up() > 0 then -- any of them may bow at you: true or false, it is the same bow
				shotT = t + math.max(2.6, 5.2 - round * 0.6)
				local p, h = M:pick(M:up()), M:pick(set)
				if not h.gone and Combat.turn(p, h.e, 2) then
					Actor.anim(h.a, "bow")
					Combat.tell(h.a, { time = 1.2, kind = "bolt" })
					M:spawn(function()
						M:wait(1.2)
						if h.gone or solved or not M:root(p) then return end
						Actor.anim(h.a, "cast")
						Combat.bolt({ from = h.a.Position + V3(0, 3.9, 0), to = M:pos(p) + V3(0, 0.4, 0), speed = 34, dmg = 12, owner = h.e, color = "#d8dce6", life = 3, ghost = true })
					end)
				end
			end
			if not boned and t > limit * 0.6 then -- the bones over the hall have known all along
				boned = true
				M:sound("creak", M:marker("Skeleton").Position)
				M:sound("chain", M:marker("Skeleton").Position)
				M:cue("fin_bones", { from = M:marker("Skeleton").Position, at = real.a.Position })
				M:toast("bones", "info")
			end
		end
		M:keep("fin_true", nil)
		M:cue("fin_true", {})
		if solved then
			cold(M, real.a, "h_found", { mood = "wonder", wait = 0.6 })
		else
			M:toast("round_late", "bad")
			H.voices(M, -6)
			for _, p in M:up() do M:hurt(p, 10, mid, { noward = true }) end
		end
		local last = real.a.CFrame
		for _, h in set do
			h.gone = true
			h.e:remove()
			if h.a.Parent then
				vanish(M, h.a)
				h.a:Destroy()
			end
		end
		d.lastAt = last
		if M.data.unicornActor then
			local u = M.data.unicornActor
			M.data.unicornActor = nil
			H.go(M, u, { M:marker("Door").Position }, 16, function() u:Destroy() end)
		end
		H.bars(M, false)
		M:wait(0.8)
	end
end

-- ── three: the worst wand in the shop ─────────────────────────────────────────────────────────────────────
local function twig(M, mid)
	local d = M.data
	d.stage, d.breath, d.falls = 3, TUNE.breath, 0
	local easy = M.ctx.mercy or 0
	local near = M:marker("FinaleHollow").Position
	local far = M:ground(mid + (mid - near) * FLAT)
	if (far - near).Magnitude < 14 then far = M:ground(mid) end
	local dir = Kit.unit((far - near) * FLAT)
	local hollow = M:actor("hollow", Kit.face(far, -dir), { Mood = "cold", Held = "wand", WandColor = "#ffffff" }, nil, "hollow")
	d.hollow = hollow
	cold(M, hollow, "h_stage3", { wait = 0.9, anim = "work" })
	-- the largest silence ever made
	Combat.setActive(false)
	M:sound("cast_hushed", hollow.Position)
	for i, p in M:players() do
		p:SetAttribute("NoWand", true)
		M:warp(p, Kit.face(M:ground(near + V3((i - 2.5) * 1.5, 0, 0) - dir * 1), dir))
	end
	H.heal(M, 100, true)
	local loud = d.voices
	M:keep("fin_silence", { on = true, from = hollow.Position })
	M:anim(hollow, "point")
	for _ = 1, 8 do -- one after another the people by the fire find that they have stopped
		H.voices(M, -math.max(2, loud / 8))
		M:wait(0.12)
	end
	d.voices = 0
	H.bars(M)
	H.film(M, "Silence", { seconds = 4, actor = hollow, title = M:line("silence_title"), text = M:line("silence_text"), shake = 0.4 })
	M:toast("dead", "bad")
	-- Ambrose
	local first = M.flags.firstWand
	local model = Items.wandModel(first or { wood = "twig" })
	local home = M:ground(near + V3(-dir.Z, 0, dir.X) * 3.5)
	if d.ambrose then
		H.halt(d.ambrose)
		Actor.move(d.ambrose, Kit.face(home, dir), 0)
		d.ambrose:SetAttribute("Holding", model)
		M:say("ambrose", "amb_twig", { actor = d.ambrose, mood = "warm", anim = "offer", wait = 0.8 })
	end
	local who, h, cup, cupT, numb = nil, nil, false, 0, false
	local shouts = {}
	local lastShout = {} :: { [any]: number }
	local offer
	local function drop(at, key) -- the twig lies here (or goes back to Ambrose)
		local p = who
		who, cup = nil, false
		d.who = nil
		if p then
			M:cueTo(p, "slow", { k = 1, time = 0.1 })
			M:keep("fin_twig", { model = model })
		end
		if key then M:toast(key, "bad") end
		offer(at)
	end
	function offer(at)
		if h then h.destroy() end
		M:goal("twig")
		h = M:prompt(CFrame.new((at or home + dir * 1.5) + V3(0, 3, 0)), { action = M:line(if at then "up_twig" else "take_twig"), object = M:line("twig_object"), hold = 0.3, dist = 9 }, function(p)
			if who then return end
			who, d.who, cup, numb = p, p, false, false
			if h then h.destroy() h = nil end
			if d.ambrose then
				d.ambrose:SetAttribute("Holding", nil)
				if d.falls == 0 and not d.amb2 then
					d.amb2 = true
					M:say("ambrose", "amb_twig2", { actor = d.ambrose, mood = "warm" })
				end
			end
			M:sound("wand_fizzle", M:pos(p))
			M:keep("fin_twig", { who = p.UserId, model = model })
			M:goal("carry")
			if #M:up() > 1 then M:toast("friends_hint", "info") end
		end)
	end
	offer(nil)
	M:on("cup", function(p, v)
		if p ~= who then return end
		if v.on == true then
			if not cup then cup, cupT, numb = true, os.clock(), false end
		else cup = false end
	end)
	M:on("shout", function(p)
		if p == who or not M:isUp(p) or os.clock() - (lastShout[p] or -99) < TUNE.shoutGap then return end
		lastShout[p] = os.clock()
		shouts[p] = os.clock()
		M:cue("fin_shout", { who = p.UserId })
	end)
	-- rings of silence run out from him. Cupped hands, or a friend who shouts, and the twig keeps its breath
	local ring, ringT, slowT = nil, 1.5, 0
	local period = TUNE.every + loud / 110 + easy * 0.4
	while true do
		local dt = M:wait(0.05)
		if who and (not who.Parent or not M:isUp(who) or not M:root(who)) then drop(if M:root(who) then M:ground(M:feet(who)) else nil, "twig_drop") end
		ringT -= dt
		if ringT <= 0 and who then
			ringT = period
			ring = { t0 = workspace:GetServerTimeNow(), was = 0 }
			M:cue("fin_ring", { t0 = ring.t0, from = hollow.Position, speed = TUNE.ring })
			Actor.anim(hollow, "cast")
		end
		if who then
			if cup and os.clock() - cupT > TUNE.cup then
				cup, numb = false, true
				M:cueTo(who, "fin_numb", {})
				if not d.numbSaid then d.numbSaid = true M:toast("numb", "info") end
			end
			slowT -= dt
			if slowT <= 0 then
				slowT = 0.2
				M:cueTo(who, "slow", { k = if cup then TUNE.cupped else TUNE.carry + math.min(0.24, (easy + d.falls) * 0.06), time = 0.5 })
			end
			local dist = ((M:pos(who) - hollow.Position) * FLAT).Magnitude
			if ring then
				local r = (workspace:GetServerTimeNow() - ring.t0) * TUNE.ring
				if r >= dist then
					ring = nil
					local friend = nil
					for p, t in shouts do if os.clock() - t < 1.1 and p ~= who then friend = p end end
					for p in shouts do if p ~= friend then lastShout[p] = nil end end -- everybody at once is one shout; the others get theirs back
					table.clear(shouts)
					if friend then
						d.shouts[friend] = (d.shouts[friend] or 0) + 1
						M:toast("shout", "good", { player = friend.DisplayName or friend.Name })
						M:push(friend, dir * -16 + V3(0, 6, 0), 0.3)
						M:cueTo(who, "fin_cup", { ok = true, left = d.breath })
						d.breath = math.min(TUNE.breath, d.breath + 0.34)
					elseif cup then
						d.breath = math.min(TUNE.breath, d.breath + 0.34)
						M:cueTo(who, "fin_cup", { ok = true, left = d.breath })
					else
						d.breath -= 1
						M:cueTo(who, "fin_cup", { ok = false, left = d.breath })
						M:push(who, dir * -14, 0.3)
						if d.breath >= 0.5 then M:toast("twig_dim", "bad") end
					end
				end
			end
			H.bars(M, { label = "The twig's breath", value = math.max(0, d.breath), max = TUNE.breath, color = "#93ad62" })
			if d.breath < 0.5 then
				d.breath = TUNE.breath
				d.falls += 1
				local p = who
				drop(nil, "twig_gone")
				if d.ambrose then d.ambrose:SetAttribute("Holding", model) end
				M:warp(p, Kit.face(M:ground(near), dir))
			elseif dist < 7.5 then
				break
			elseif dist < 11 and M.goalKey ~= "give" then M:goal("give") end
		end
	end
	if h then h.destroy() end
	H.bars(M, false)
	M:cue("fin_ring", {})
	return hollow, who
end

-- ── the gesture ───────────────────────────────────────────────────────────────────────────────────────────
local function gesture(M, hollow, p)
	local d = M.data
	d.stage = 4
	-- from here on it is won, whatever happens to anybody's connection
	M.prize = { success = true, materials = {}, best = M:line(if d.mistakes == 0 then "best_none" else "best") }
	M:cueTo(p, "slow", { k = 0.01, time = 60 })
	M:anim(hollow, "idle")
	hollow:SetAttribute("Mood", "wonder")
	hollow:SetAttribute("LookAt", M:pos(p) + V3(0, 0.4, 0))
	local c = M:choice(p, { speaker = "narrator", key = "gesture", actor = hollow, auto = 24, choices = { { id = "give", text = M:line("g_give") }, { id = "point", text = M:line("g_point") }, { id = "ask", text = M:line("g_ask") } } }, { timeout = 25, default = "give" })
	d.gesture = c
	M:flag("finaleGesture", c)
	M:anim(hollow, if c == "ask" then "think" else "take")
	H.film(M, "Gesture", { seconds = 4.2, actor = hollow, text = M:line(c .. "1") })
	if c == "ask" then M:anim(hollow, "nervous") else M:anim(hollow, "offer") end
	M:sound("grain_read", hollow.Position)
	M:cue("fin_breath", { at = hollow.Position + hollow.CFrame.LookVector * 2.4 + V3(0, 3.6, 0) })
	H.film(M, "LastBreath", { seconds = 4.4, at = hollow.Position + hollow.CFrame.LookVector * 2 + V3(0, 3.6, 0), text = M:line("last_text"), dark = true })
end

function Duel.run(M)
	local d = M.data
	d.scores, d.shouts = {}, {}
	local mid = M:ground(M:marker("Hall").Position)
	M:flag("finaleReached", math.max(2, M.flags.finaleReached or 0))
	gather(M, mid)
	Allies.phoenixWatch(M)
	local hollow = M:actor("hollow", H.facing(M:ground(M:marker("FinaleHollow").Position:Lerp(mid, 0.5)), mid), { Mood = "cold" }, nil, "hollow")
	local far = H.spots(M, mid, 1, 4, { 8, 5 })[1]
	Actor.move(hollow, H.facing(far, mid), 0)
	d.hollow = hollow
	M:keep("fin_hall", { a = hollow })
	H.film(M, "HollowEnters", { seconds = 4, actor = hollow, title = M:line("hall_title"), text = M:line("hall_text") })
	cold(M, hollow, "h_enter", { wait = 0.8 })
	if M.flags.hollowWand then cold(M, hollow, "h_served", { vars = { wand = M.flags.hollowWand.name or "a wand of yours" }, wait = 0.8 }) end
	manners(M, hollow, mid)
	cold(M, hollow, "h_stage2", { wait = 0.8 })
	H.heal(M, 40, true)
	which(M, hollow, mid)
	local last, p = twig(M, mid)
	local function best(t) local b, n = nil, 0 for q, v in t do if v > n and q.Parent then b, n = q, v end end return b end
	if d.mistakes == 0 then for _, q in M:players() do M:award(q, M:line("award_door")) end end
	M:award(p, M:line("award_twig"))
	local s, w = best(d.shouts), best(d.scores)
	if s then M:award(s, M:line("award_shout")) end
	if w then M:award(w, M:line("award_which")) end
	gesture(M, last, p)
	return M.prize
end
return Duel
