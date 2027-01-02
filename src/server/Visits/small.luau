--!nonstrict
-- SMALL EVENTS: the duel's little cousins (Jamie, 28 Dec 21:52: "more things like the duel guy, not as advanced"). Half a minute each, one thing to do, a small prize, nothing lost for good. Owner: cast.
--   rafe    Rafe Tully, 19, has read half a book about duelling and would like a go. Wild shots; three hits and he sits down in a puddle
--   granny  Old Mrs Thorne, 81. Slow, and she hits like a door. Four hits and she calls you "dear"
--   thief   somebody in the queue has your wand, and is off down the road with it. Hit him before he reaches the trees
--   wisps   five lights come out of the wood and take the flame out of your lantern. Shoot them and it comes home
--   wights  two things that were trees come to see what the light is
--   unicorn it walks up to the lantern. Everybody stands still
--   troll   a troll leans over the counter. He wants to know what it costs
--   mags    Mags Rook has found a bit of luck, and three thimbles. Which one is it under?
local Shared = game:GetService("ReplicatedStorage").Shared
local Net = require(Shared.Net)
local Actor = require(Shared.Actor)
local Items = require(Shared.Items)
local Balance = require(Shared.Balance)
local Cups = require(Shared.Cups)
local Kit = require("../Missions/_kit")
local Foes = require("../Missions/_foes")
local Stage = require("./_stage")
local State = require("../State")
local Players = require("../Players")
local Economy = require("../Economy")
local Cast = require("../Cast")
local Combat = Kit.Combat
local D = State.data
local V3, CF, FLAT = Vector3.new, CFrame.new, Vector3.new(1, 0, 1)
local Small: any = {}
local function toast(text, tone, icon) Net.all("Toast", { text = text, tone = tone or "good", icon = icon or "star" }) end
local function prize(k: number) -- a share of what a night's danger pays
	local n = math.max(3, math.floor(Balance.bounty(D.stage) * k))
	Economy.coins(n)
	Net.all("Sound", "coins")
	return n
end
local function strength(M) -- what this team's wands do with one spell, so that "three hits" is three hits for everybody
	local s, n = 0, 0
	for _, p in M:players() do
		s += Combat.stats(p).dmg or 8
		n += 1
	end
	return if n > 0 then s / n else 8, math.max(1, n)
end
-- a fight in the road: play(M, S) → won
local missions = {}
local function fight(id, title, seconds, goals, play)
	missions[id] = missions[id] or Kit.mission({ id = "visit_" .. id, play = function(M) return { success = missions[id].now(M) == true } end, finish = function() return { success = false } end })
	local S = Stage.place()
	local ctx = Stage.ctx({ id = id, title = title, goals = goals, seconds = seconds })
	ctx.setObjective(nil, "go")
	if S.indoors then Stage.gather(S.ground, S.axis) end
	Stage.ready()
	missions[id].now = function(M) return play(M, S) end
	local r = missions[id].run(ctx)
	Stage.over()
	return r.success, S
end
local function walkIn(S, look, name, speed)
	local a = Actor.spawn("customer", S.start, { Look = look, Who = "visitor" }, nil, "Visitor")
	local at = S.ground + S.axis * 9
	local far = ((S.start.Position - at) * FLAT).Magnitude
	if far > 34 then Actor.move(a, CF(S.start.Position:Lerp(at, 1 - 34 / far)) * S.start.Rotation, 0) end
	Actor.walk(a, { at }, speed or 7, Kit.face(at, -S.axis))
	return a
end
local function walkOff(S, a, speed)
	task.spawn(function()
		Actor.walk(a, { S.start.Position }, speed or 6)
		a:Destroy()
	end)
end
-- ── two people who want a duel ────────────────────────────────────────────────
local function rival(R)
	return function(q)
		local S = Stage.place()
		local a = walkIn(S, R.look, R.name, R.pace)
		Cast.say(R.name, R.hello, { actor = a, mood = R.mood, wait = true })
		local got = Cast.ask(nil, { speaker = R.name, actor = a, text = R.ask, auto = 14, default = "no", choices = { { id = "yes", text = "Go on, then" }, { id = "no", text = "Not tonight" } } })
		if got ~= "yes" then
			Cast.say(R.name, R.no, { actor = a, wait = true })
			walkOff(S, a)
			return "no"
		end
		Stage.scatter(q.line, a.Position, S.axis)
		a:SetAttribute("Holding", Items.wandModel({ pattern = R.wand })) -- a wand of their own: until 30 Dec they duelled with empty hands
		a:SetAttribute("Guard", true)
		Actor.anim(a, "bow")
		local won = fight(R.id, R.name, 45, { go = R.goal }, function(M)
			local dmg, n = strength(M)
			local hp = dmg * R.hits * (0.6 + 0.4 * n)
			local down = false
			local e
			e = Combat.enemy(a, { hp = hp, radius = 1.8, height = 3, stagger = dmg * 1.5, onHit = function() Actor.anim(a, "hurt") end })
			e.filter = function(x, d)
				if x.hp - d <= 1 then down = true end
				return math.min(d, x.hp - 1)
			end
			while not down do
				if e:stunned() then M:wait(0.2) continue end
				local p = M:nearest(a.Position)
				if not p then M:wait(0.3) continue end
				Actor.move(a, Kit.face(a.Position, M:pos(p) - a.Position), 0)
				R.attack(M, a, e, p)
				M:anim(a, "idle")
				M:wait(R.rest)
				if not down and R.dance then
					local to = M:ground(S.ground + S.axis * M:rand(4, 12) + S.side * M:rand(-5, 5))
					Actor.walk(a, { to }, 9)
				end
			end
			return true
		end)
		task.delay(1, Stage.comeBack, q.line)
		if won then
			a:SetAttribute("Guard", nil)
			task.delay(0.34, function() if a.Parent then Net.all("Sound", "splash", a.Position) end end) -- as he lands
			local n = prize(R.prize)
			Economy.rep(1.5)
			Cast.say(R.name, R.lost, { actor = a, mood = "surprised", anim = "floor", wait = true })
			toast(`{R.name} pays up: {n} coins`)
		else
			a:SetAttribute("Guard", nil)
			Cast.say(R.name, R.won, { actor = a, mood = "proud", anim = "laugh", wait = true })
		end
		walkOff(S, a)
		return if won then "won" else "lost"
	end
end
local function shot(M, a, e, p, o)
	Combat.tell(a, { time = o.wind, kind = "bolt", color = o.color })
	Actor.anim(a, "draw")
	M:wait(o.wind)
	if e:stunned() then return end
	Actor.anim(a, "cast")
	M:wait(0.12) -- the spell leaves when the arm is out
	local off = V3(M:rand(-1, 1), M:rand(-0.2, 0.6), M:rand(-1, 1)) * (o.wild or 0)
	Combat.bolt({ from = a.Position + a.CFrame.LookVector * 1.7 + V3(0, 4, 0), to = M:pos(p) + V3(0, 0.3, 0) + off, speed = o.speed, dmg = o.dmg, owner = e, color = o.color, life = 3 })
	M:sound("enemy_cast", a.Position)
end
Small.rafe = { from = 1, gap = 5, weight = 2, run = rival({
	id = "rafe", wand = "chair", name = "Rafe Tully", mood = "proud", pace = 9, hits = 3, rest = 0.7, prize = 0.5, dance = true, goal = "Three hits. Mind the ones that go sideways",
	look = { person = "rafe", groups = { body = "slim", outfit = "coat", cloak = "short", head = "young", nose = "snub", hair = "swept", beard = "none", brow = "soft", hat = "none", extra = "scarf" }, colors = { outfit = "#6b2430", cloak = "#8d2c39", hair = "#a5562a", vest = "#c9a565" } },
	hello = "HA! Wandmakers! I am Rafe Tully! You will have heard of me! You will have heard of me by the END!", ask = "First to three hits. I've read half a book about it. It was the good half.", no = "Then I've WON! I've won! Mother! Oh, she's not here.",
	lost = "I'm in a puddle. Is this what it's like? It's marvellous! Can I come back?", won = "I won? I WON? I had my eyes shut!",
	attack = function(M, a, e, p) for _ = 1, 2 do shot(M, a, e, p, { wind = 0.55, speed = 34, dmg = 6, wild = 3.2, color = "#ff8a5c" }) M:wait(0.2) end end }) }
Small.granny = { from = 2, gap = 6, weight = 1.5, run = rival({
	id = "granny", wand = "acorn", name = "Old Mrs Thorne", mood = "kind", pace = 4.6, hits = 4, rest = 1.1, prize = 0.7, goal = "Four hits. When the ground lights up, be somewhere else",
	look = { person = "granny", groups = { body = "small", outfit = "dress", cloak = "short", head = "round", nose = "button", hair = "bun", beard = "none", brow = "thin", hat = "bonnet", extra = "basket" }, colors = { outfit = "#4a3b52", cloak = "#2f2a38", hair = "#dcd6c8", hat = "#3b3444" } },
	hello = "Don't mind me, dears. I'm eighty-one. I only want somebody to have a little practice with.", ask = "My husband used to do it with me, on a Monday. Shall we? I'll be gentle.", no = "No, no. Quite right. I'd have hurt you.",
	lost = "Oh, WELL done, dear. You remind me of him. He used to fall over more.", won = "Up you get. Knees and all. There's a mint in it for you.",
	attack = function(M, a, e, p)
		Actor.anim(a, "reap")
		Combat.slam({ owner = e, at = M:ground(M:feet(p)), r = 5, time = 1.25, dmg = 16, noward = true, push = 16, color = "#b9a2ff", kind = "slam" })
		M:sound("tell_bolt", a.Position)
		M:wait(1.4)
		shot(M, a, e, p, { wind = 0.7, speed = 42, dmg = 9, color = "#b9a2ff" })
	end }) }
-- ── somebody has your wand ──────────────────────────────────────────────────────
Small.thief = { from = 1, gap = 5, weight = 2, run = function(q)
	local wand = nil
	for _, w in D.wands do if not wand or w.grade > wand.grade then wand = w end end
	if not wand then return "none" end
	local S = Stage.place()
	local at = S.counter.Position
	local a = Actor.spawn("customer", CF(at + S.axis * 2) * S.counter.Rotation, { Who = "visitor", Holding = Items.wandModel(wand), Mood = "sly",
		Look = { person = "thief", groups = { body = "small", outfit = "traveller", cloak = "hood", head = "young", nose = "long", hair = "short", beard = "none", brow = "soft", hat = "hood", extra = "none" }, colors = { outfit = "#3a352c", cloak = "#2c2a26", hat = "#2c2a26" } } }, nil, "Visitor")
	Net.all("Sound", "drawer", at)
	Cast.say("narrator", `(Somebody in a hood has just walked off with {wand.name}.)`, { wait = false })
	local town = (D.stage or 1) >= 2 -- there are trees on the forest road; in the Lane there is a corner (front, 2 Jan)
	local won = fight("thief", "Stop, thief!", 24, { go = if town then "He's got your wand! Hit him before he's round the corner" else "He's got your wand! Hit him before he reaches the trees" }, function(M)
		local dmg = strength(M)
		local caught = false
		local e = Combat.enemy(a, { hp = dmg * 2, radius = 2.2, height = 3 })
		e.filter = function(x, d)
			if x.hp - d <= 1 then caught = true end
			return math.min(d, x.hp - 1)
		end
		local from = if S.indoors then S.ground else a.Position
		local k, t = 0, 0
		while not caught and k < 1 do -- he runs like somebody who has done it before: from side to side, and he looks back
			t += M:wait(0.05)
			k = t / 11
			local p = from + S.axis * (4 + 46 * k) + S.side * math.sin(t * 2.1) * 4
			p = V3(p.X, M:ground(p).Y, p.Z)
			local d = (p - a.Position) * FLAT
			if d.Magnitude > 0.02 then Actor.move(a, CFrame.lookAt(p, p + d), 12) end
			M:anim(a, "run")
		end
		return caught
	end)
	if won then
		Actor.anim(a, "down")
		a:SetAttribute("Holding", nil)
		Net.all("Sound", "down", a.Position)
		local n = prize(0.3)
		toast(`You've got {wand.name} back, and {n} coins fell out of his hood`)
		task.delay(2.4, function()
			if not a.Parent then return end
			Cast.say("Somebody in a hood", "It was only a loan!", { actor = a, wait = false })
			walkOff(S, a, 12)
		end)
		return "won"
	end
	a:Destroy()
	local left = 0
	for _ in D.wands do left += 1 end
	if left > 1 then
		Economy.removeWand(wand.id)
		toast(`He's away {if town then "round the corner" else "through the trees"}, with {wand.name}`, "bad", "skull")
	else toast(`He's dropped it at {if town then "the corner" else "the edge of the trees"}. Too hot to hold, by the look of it`, "info", "wand") end
	return "lost"
end }
-- ── the lights that take your light ──────────────────────────────────────────────────
Small.wisps = { from = 1, gap = 6, weight = 1.5, run = function(q)
	local at = Cast.spot("Customer").Position
	Net.all("MissionCue", "visit_dark", { t0 = workspace:GetServerTimeNow(), from = at, speed = 30, all = true })
	Cast.say("narrator", "(Five little lights have come out of the wood. They've taken the flame out of your lantern, and they're playing with it.)", { wait = false })
	local won = fight("wisps", "Lights out of the wood", 40, { go = "Shoot the five lights, and your own comes home" }, function(M, S)
		local left, list = 5, {}
		for i = 1, 5 do
			local a = M:actor("will_o_wisp", CF(S.ground + V3(0, 5, 0)), { Lit = true }, nil, "Wisp")
			local w = { a = a, seed = i * 1.7, up = true }
			Combat.enemy(a, { hp = 1, thing = true, radius = 2.4, height = 0.6, onHit = function()
				if not w.up then return end
				w.up = false
				left -= 1
				M:fx("sparkle", CF(a.Position))
				M:sound("sparkle", a.Position)
				a:Destroy()
				M:bars({ { label = "Lights to catch", value = left, max = 5, color = "#ffb46b" } })
			end })
			table.insert(list, w)
		end
		local t = 0
		while left > 0 do
			t += M:wait(0.06)
			for _, w in list do
				if w.up then
					local s = w.seed + t * 0.8
					local r = 7 + 3 * math.sin(s * 0.7)
					Actor.move(w.a, CF(S.ground + S.axis * math.cos(s) * r + S.side * math.sin(s * 1.3) * 6 + V3(0, 4 + 1.8 * math.sin(s * 1.9), 0)), 4)
				end
			end
		end
		return true
	end)
	Net.all("MissionCue", "visit_relight", { t0 = workspace:GetServerTimeNow(), from = at, speed = 24 })
	if won then
		Economy.boon("patience", 0.2)
		toast(`The flame goes back into the lantern by itself. {prize(0.25)} coins from a grateful queue`)
		return "won"
	end
	toast("They get bored, and give it back. It's a bit chewed", "info", "moon")
	return "lost"
end }
-- ── two things that were trees ────────────────────────────────────────────────────────
Small.wights = { from = 2, gap = 6, weight = 1.5, run = function(q)
	local S0 = Stage.place()
	Net.all("Sound", "tree_groan", S0.start.Position)
	Cast.say("narrator", "(There are two trees in the Lane. There weren't any trees in the Lane this morning. These have hands.)", { wait = false })
	Stage.scatter(q.line, S0.start.Position, S0.axis)
	local won = fight("wights", "Out of the trees", 60, { go = "See them off, before they reach the lantern" }, function(M, S)
		local list = {}
		for i = 1, math.min(4, 1 + M:count()) do
			Foes.spawn(M, "wight", Kit.face(M:ground(S.ground + S.axis * (17 + i) + S.side * (i % 2 * 9 - 4.5)), -S.axis), { group = list, rise = true, hp = 0.8, dmg = 0.75 }) -- by day Missions/_foes makes them weaker still
		end
		return Foes.waitClear(M, list, 55)
	end)
	task.delay(1, Stage.comeBack, q.line)
	if won then
		Economy.give("oak", 2)
		toast(`They fall down as firewood. Good firewood: two lengths of oak, and {prize(0.4)} coins from the queue`)
		return "won"
	end
	toast("They have a look at the lantern, and go home. It seems that was all they wanted", "info", "leaf")
	return "lost"
end }
-- ── stand still ──────────────────────────────────────────────────────────────────────────────────────
Small.unicorn = { from = 2, gap = 9, weight = 1, run = function(q)
	local S = Stage.place()
	Stage.scatter(q.line, S.start.Position, S.axis)
	Net.all("Sound", "unicorn_chime", S.start.Position)
	Cast.say("narrator", "(Something white is walking up the road. Everybody has stopped talking. Stand still.)", { wait = false })
	Cast.goal("visit_still", {}, "Stand still. All of you")
	local out = if S.indoors then S.ground else S.counter.Position + S.axis * 5
	local a = Actor.spawn("unicorn", S.start, {}, nil, "Visitor")
	local far = ((S.start.Position - out) * FLAT).Magnitude
	if far > 32 then Actor.move(a, CF(S.start.Position:Lerp(out, 1 - 32 / far)) * S.start.Rotation, 0) end
	local was, calm, gone, t = {}, 0, false, 0
	while calm < 1 and not gone and t < 26 do
		local dt = task.wait(0.1)
		t += dt
		local d = (out - a.Position) * FLAT
		if d.Magnitude > 0.5 then
			local p = a.Position + d.Unit * math.min(d.Magnitude, 4.4 * dt)
			Actor.move(a, CFrame.lookAt(p, p + d), 4.4)
			if a:GetAttribute("Anim") ~= "walk" then Actor.anim(a, "walk") end
		else
			if a:GetAttribute("Anim") == "walk" then Actor.anim(a, "idle") end
			calm += dt / 4
		end
		for _, p in Players.list() do
			local r = Players.root(p)
			if r then
				if t > 3 and was[p] and (r.Position - was[p]).Magnitude > 0.9 and (r.Position - a.Position).Magnitude < 40 then gone = p end
				was[p] = r.Position
			end
		end
	end
	task.delay(1, Stage.comeBack, q.line)
	if gone then
		Net.all("Sound", "unicorn_snort", a.Position)
		walkOff(S, a, 16)
		toast(`{gone.DisplayName} moved. It's gone. You can hear it a long way off`, "info", "moon")
		return "lost"
	end
	Net.all("FX", "sparkle", a.CFrame * CF(0, 5, 0), {})
	Economy.give(if D.stage >= 3 then "unicorn_given" else "feather", 1)
	Economy.rep(2)
	for _, p in Players.list() do Players.heal(p, 100) end
	toast(if D.stage >= 3 then "It lays its head on the counter. It leaves a hair there, on purpose" else "It lays its head on the counter. It has brought you a feather. It must have asked an owl")
	task.wait(2)
	walkOff(S, a, 5)
	return "won"
end }
-- ── a large customer ────────────────────────────────────────────────────────────────────────────────────
Small.troll = { from = 1, gap = 8, weight = 1.5, run = function(q)
	local S = Stage.place()
	local at = if S.indoors then S.ground else S.counter.Position + S.axis * 7
	Stage.scatter(q.line, S.start.Position, S.axis)
	local a = Actor.spawn("troll", CF(at + S.axis * 26), {}, nil, "Visitor")
	for i = 1, 4 do task.delay(i * 0.7, function() Net.all("Sound", "down", a.Position, { pitch = 0.5, vol = 0.8 }) end) end
	Actor.walk(a, { at }, 7, Kit.face(at, -S.axis))
	Net.all("Sound", "troll_voice", a.Position)
	local bad = nil
	for id, w in D.wands do if not bad or w.grade < D.wands[bad].grade then bad = id end end
	local cs = { { id = "no", text = "It isn't for trolls" }, { id = "jam", text = if (D.materials.jam or 0) > 0 then "Give him the jam" else "Give him a biscuit" } }
	if bad then table.insert(cs, 1, { id = "sell", text = `Sell him {D.wands[bad].name}` }) end
	local got = Cast.ask(nil, { speaker = "A troll", actor = a, auto = 16, default = "jam", text = "SMALL SHOP. BIG LIGHT. I SAW IT FROM UNDER MY HILL. WHAT IS IT FOR, AND CAN I HAVE ONE.", choices = cs })
	if got == "sell" and bad and D.wands[bad] then
		local w = Economy.removeWand(bad)
		local n = prize(0.8)
		Cast.say("A troll", "IT IS A TOOTHPICK. IT IS THE BEST TOOTHPICK. I WILL TELL THE HILL.", { actor = a, mood = "jolly", wait = true })
		toast(`He pays in old gold: {n} coins for {w and w.name or "a wand"}`, "good", "coin")
	elseif got == "jam" then
		if (D.materials.jam or 0) > 0 then Economy.give("jam", -1) end
		Economy.give("whisker_given", 1)
		Cast.say("A troll", "NOBODY EVER. NOBODY EVER GIVES ME A THING. HERE. IT IS OFF MY FACE.", { actor = a, mood = "jolly", wait = true })
		toast("A troll's whisker, and he means it kindly", "good", "leaf")
	else
		Net.all("Sound", "troll_roar", a.Position)
		Cast.say("A troll", "OH. NO. THAT IS ALL RIGHT. PEOPLE SAY THAT.", { actor = a, mood = "sad", wait = true })
		Economy.rep(-0.5)
	end
	task.delay(1, Stage.comeBack, q.line)
	walkOff(S, a, 6)
	return got
end }
-- ── three thimbles ─────────────────────────────────────────────────────────────────────────────────────────
-- Mags Rook finds things, and this time it was a bit of luck that somebody dropped. Follow it. Three rounds, each quicker; nothing is paid to play, and what has been won stays won. Shared/Cups, client/Thimbles
local PICKS = { { id = "1", text = "The left one" }, { id = "2", text = "The middle one" }, { id = "3", text = "The right one" } }
local GOOD = { "Ha! Sharp. My crow couldn't do that. Quicker, then.", "Twice! All right. All RIGHT. Now I shall take my gloves off." }
local WRONG = { "Nobody home, dear. You blinked. Everybody blinks.", "Ooh, so close. It was laughing at you, that one.", "And I was being SLOW. Your face! Never mind. Never mind." }
Small.mags = { from = 1, gap = 4, weight = 2.5, run = function(q)
	for _, e in q.line do if e.case and e.case.look and e.case.look.person == "mags" and not e.gone then return "none" end end -- she is standing in the queue already
	local S = Stage.place()
	local front = S.counter
	for i, e in q.line do -- she walks round the queue to the front of it, as finders do; it makes room and watches her hands
		local p = e.actor
		if p and p.Parent and not e.gone then
			local to = p.Position + S.axis * (4.5 + i * 0.3)
			p:SetAttribute("LookAt", front.Position + V3(0, 3.6, 0))
			e.goal = Kit.face(to, -S.axis)
		end
	end
	local a = Actor.spawn("customer", front * CF(0, 0, 0) + S.axis * 14, { Who = "visitor", Mood = "sly",
		Look = { person = "mags", groups = { body = "small", outfit = "traveller", cloak = "short", head = "round", nose = "long", hair = "bun", beard = "none", brow = "thin", hat = "none", extra = "basket" }, colors = { outfit = "#686d5e", cloak = "#3b382f", hair = "#9a948a" } } }, nil, "Visitor")
	local at = front.Position + S.axis * 0.4
	Actor.walk(a, { at }, 5, Kit.face(at, -S.axis))
	local function away(r)
		workspace:SetAttribute("Thimbles", nil)
		task.delay(1, Stage.comeBack, q.line)
		walkOff(S, a, 5)
		return r
	end
	local got = Cast.ask(nil, { speaker = "Mags Rook", actor = a, mood = "sly", auto = 14, default = "no", text = "Look what I found in the road. A bit of LUCK. Somebody's dropped it. Can you keep your eye on it? Doesn't cost anything.",
		choices = { { id = "yes", text = "Go on. I'm watching" }, { id = "no", text = "Not now, Mags" } } })
	if got ~= "yes" then
		Cast.say("Mags Rook", "Suit yourself. Come on, bird. They're busy.", { actor = a, mood = "sly", wait = true })
		return away("no")
	end
	local face = a.CFrame
	local where = face * CF(0, 3.35, -1.75)
	local _, yaw = face:ToOrientation()
	local won = 0
	for round = 1, #Cups.ROUNDS do
		local seed = math.floor(Cast.rng() * 1e6) + round
		local plan = Cups.plan(seed, round)
		local t0 = workspace:GetServerTimeNow() + 0.3
		local function put(pick) workspace:SetAttribute("Thimbles", string.format("%d|%d|%.3f|%.2f|%.2f|%.2f|%.4f|%d|%.3f", seed, round, t0, where.X, where.Y, where.Z, yaw, pick or 0, if pick then workspace:GetServerTimeNow() else 0)) end
		put()
		if round == 1 then Net.all("Sound", "sparkle", where, { vol = 0.4 }) end
		if round == 1 then Cast.say("Mags Rook", "There it is. Under it goes. Now watch.", { actor = a, mood = "sly", anim = "weave", wait = false, auto = 3 }) end
		Actor.anim(a, "weave")
		task.wait(plan.long + 0.5)
		local pick = tonumber(Cast.ask(nil, { speaker = "Mags Rook", actor = a, mood = "sly", anim = "idle", auto = 12, default = "0", text = if round == 1 then "Well? Where's it got to?" elseif round == 2 then "And now?" else "Last one. Where's your luck?", choices = PICKS })) or 0
		put(if pick > 0 then pick else plan.last)
		task.wait(if pick == plan.last then 0.9 else 1.7)
		if pick ~= plan.last then
			Cast.say("Mags Rook", if pick == 0 then "Gone to sleep, have you? It was there all along." else WRONG[round], { actor = a, mood = "jolly", anim = "laugh", wait = true })
			break
		end
		won = round
		Net.all("FX", "sparkle", where, {})
		if GOOD[round] then Cast.say("Mags Rook", GOOD[round], { actor = a, mood = "surprised", wait = true }) end
	end
	workspace:SetAttribute("Thimbles", nil)
	if won == 0 then return away("lost") end
	local n = prize(0.2 * won)
	if won >= 2 then Economy.give(if won == 3 then "whisker_given" else "feather", 1) end
	if won == 3 then
		Economy.rep(2)
		Cast.say("Mags Rook", "Three! Nobody gets three. Take it, it's yours, it likes you. And this, off a troll. Don't ask.", { actor = a, mood = "surprised", wait = true })
		toast(`You kept your eye on it! {n} coins and a troll's whisker, freely given`, "good", "star")
	else
		Cast.say("Mags Rook", "Here. You earned that much. I'll be back when you've had some sleep.", { actor = a, mood = "kind", wait = true })
		toast(if won == 2 then `Two out of three: {n} coins and an owl's feather` else `One out of three: {n} coins`, "good", "coin")
	end
	return away(if won == 3 then "won" else "some")
end }
return Small
