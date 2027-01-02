--!nonstrict
-- The queue and the counter: one customer at a time: hello, the thing they do (server/Deeds), what they want, the wand (one press), the flick, the money, goodbye. Owner: cast (was core).
-- Customers.plan(cases) → today's people · Customers.runDay() yields until the last one has gone · special cases "ambrose" | "order" | "hollow"
-- Customers.visit = { id, after = n served } → somebody who is an event, not a customer (server/Visitors) turns up once that many have gone
-- One coroutine serves; remotes only drop actions into its inbox, so nothing can happen twice or at the wrong moment.
local Shared = game:GetService("ReplicatedStorage").Shared
local HttpService = game:GetService("HttpService")
local Net = require(Shared.Net)
local Actor = require(Shared.Actor)
local Prompt = require(Shared.Prompt)
local FirstPay = require(Shared.FirstPay)
local Signal = require(Shared.Signal)
local Way = require(Shared.PeopleWay) :: any
local Items = require(Shared.Items)
local DayToss = require("./DayToss")
local DayLines = require(Shared.DayLines)
local DayFit = require(Shared.DayFit)
local Balance = require(Shared.Balance)
local WandMath = require(Shared.WandMath)
local Regulars = require(Shared.Story.Regulars)
local Remarks = require(Shared.Story.Remarks)
local Wrong = require(Shared.Story.Wrong)
local Util = require(Shared.Story.Util)
local State = require("./State")
local Maps = require("./Maps")
local FolkWay = require("./FolkWay")
local Service = game:GetService("Players")
local Players = require("./Players")
local Economy = require("./Economy")
local Crafting = require("./Crafting")
local Patterns = require("./Patterns")
local Cast = require("./Cast")
local Deeds = require("./Deeds")
local Wonder = require("./DayWonder")
local DayCoach = require("./DayCoach")
local DayCase = require(Shared.DayCase)
local DayLetter = require(Shared.DayLetter)
local DayKinds = require(Shared.DayKinds)
local Line = require("./DayLine")
local Customers = {}
local D = State.data
local rng = Cast.rng
local FLAT = Vector3.new(1, 0, 1)
Customers.today = {} :: { any } -- cases
Customers.visit = nil :: any
Customers.given = Signal.new() -- (player, actor, wand, match 0..1): the wand is in the customer's hand (day chat builds on it)
Customers.outcome = nil :: string? -- how the last special customer ended
local line: { any } = {} -- entries: [1] is at the counter
local cur = nil :: any -- the session at the counter
-- ── walking people ─────────────────────────────────────────────────────────────────────────────────────────
-- each entry has one mover thread; changing entry.goal at any time makes it walk there instead
local dice = 0 -- for how people stand and chat only: the game's own dice (rng) decide what happens, and are not touched here
local function own(): number
	dice += 1
	local x = math.sin(dice * 127.1 + os.clock() * 13.7) * 43758.5453
	return x - math.floor(x)
end
local afoot = {} :: { [any]: boolean } -- everybody who came for a wand and is still in sight
local passing = {} :: { [any]: any } -- people who only walk by: { vel, at }
local function around(e) -- whom he must not walk through
	local l = {}
	for o in afoot do
		if not o.actor.Parent then afoot[o] = nil elseif o ~= e then table.insert(l, { pos = o.actor.Position, vel = o.vel or Vector3.zero }) end
	end
	for _, a in Cast.actors do if typeof(a) == "Instance" and a.Parent and a ~= e.actor then table.insert(l, { pos = (a :: any).Position, vel = Vector3.zero }) end end
	for a, m in passing do
		if not a.Parent then passing[a] = nil elseif a ~= e.actor and Actor.mate[a] ~= e.actor and os.clock() - m.at < 0.3 then table.insert(l, { pos = a.Position, vel = m.vel }) end
	end
	for _, p in Service:GetPlayers() do
		local r = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		if r then table.insert(l, { pos = r.Position, vel = Vector3.zero, soft = true }) end
	end
	return l
end
Actor.steer = function(p, dir, v, dt, o)
	if D.mission or D.phase ~= "Day" or p:GetAttribute("Who") == "crake" then return nil end -- in a duel every step is meant
	local l = around({ actor = p })
	local near = false
	for _, q in l do if ((q.pos - p.Position) * FLAT).Magnitude < 8 then near = true break end end
	if not near then -- nobody to get past: straight on, as ever
		passing[p] = { vel = dir * v, at = os.clock() }
		return nil
	end
	local me = passing[p] or {}
	passing[p] = me
	local mate = Actor.mate[p]
	if o then o.mid = if mate and mate.Parent then p.Position:Lerp(mate.Position, 0.5) else nil end
	local pos, real = FolkWay.step(p.Position, dir, v, dt, l, o)
	me.vel, me.at = (pos - p.Position) / math.max(dt, 1e-3), os.clock()
	return pos, real
end
local landing: RaycastParams? = nil
Actor.floor = function(pos: Vector3): number? -- only the forest road is not flat. What is not the ground itself (leaves, stones, a log) is looked through
	if not Cast.onRoad() or (pos - Cast.spot("Till").Position).Magnitude > 260 then return nil end
	local params = landing
	if not params then
		params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = {}
		landing = params
	end
	for _ = 1, 4 do
		local hit = workspace:Raycast(pos + Vector3.new(0, 2.5, 0), Vector3.new(0, -5, 0), params)
		if not hit or not hit.Instance then return nil end
		if hit.Instance.Name == "Ground" then return hit.Position.Y + 0.07 + Cast.crown(pos) end
		local all = params.FilterDescendantsInstances
		if #all > 600 then all = {} end
		table.insert(all, hit.Instance)
		params.FilterDescendantsInstances = all
	end
	return nil
end
local function face(e, look: Vector3) -- turns on the spot to look that way
	local a = e.actor
	local goal = e.goal
	Actor.turn(a, CFrame.lookAt(Vector3.zero, look * FLAT), function() return e.goal == goal end)
end
local rang = 0
local function throughDoor(from: Vector3, to: Vector3) -- the bell over the door rings when somebody goes under it, in or out, and it rings THERE; not when he has reached the counter
	local d = Cast.spot("Door")
	local a, b = d:PointToObjectSpace(from), d:PointToObjectSpace(to)
	if a.Z * b.Z > 0 or a.Z == b.Z or math.abs(b.X) > 4 or os.clock() - rang < 1.2 then return end
	rang = os.clock()
	Net.all("Sound", "door_bell", d.Position + Vector3.new(0, 8, 0))
end
local function mover(e)
	while e.actor.Parent do
		local goal = e.goal
		if not goal or e.at == goal then
			if e.gone then break end
			task.wait(0.1)
			continue
		end
		local a = e.actor
		Actor.anim(a, "walk")
		local t0, way = os.clock(), Cast.dry(Cast.path(goal.Position, a.Position), a.Position) -- round the puddles, not through them
		if e.case.out then table.insert(way, 1, e.case.out) e.case.out = nil end -- down the step first
		if e.gone and e.case.back then table.insert(way, #way, e.case.back) end -- and up it again
		local o = { a = a.Position, stuck = 0, room = if Cast.indoors() then 1.5 else 3.2 }
		for i, target in way do
			o.b = target
			local best, since = 1e9, os.clock()
			while a.Parent and e.goal == goal do
				local d = (target - a.Position) * FLAT
				if d.Magnitude < (if i == #way then 0.25 else 0.9) then break end
				local dt = task.wait(0.06)
				d = (target - a.Position) * FLAT
				if d.Magnitude < best - 0.4 then best, since = d.Magnitude, os.clock() end
				o.stuck = os.clock() - since
				local v = Actor.pace(e.speed, os.clock() - t0, ((goal.Position - a.Position) * FLAT).Magnitude)
				local pos, real = FolkWay.step(a.Position, d.Unit, math.min(v, d.Magnitude / dt), dt, around(e), o)
				e.vel = (pos - a.Position) / math.max(dt, 1e-3)
				pos = Vector3.new(pos.X, a.Position.Y + (target.Y - a.Position.Y) * math.min(1, real * dt / d.Magnitude), pos.Z)
				pos = Actor.onGround(pos, a.Position.Y, real * dt)
				local to = if real > 0.6 then (e.vel * FLAT).Unit else d.Unit
				if i == #way and d.Magnitude < 2.4 then to = to:Lerp((goal.LookVector * FLAT).Unit, 1 - d.Magnitude / 2.4) end -- the last two steps already turn him to the counter
				local look = (a.CFrame.LookVector * FLAT):Lerp(to, math.min(1, dt * 6))
				if look.Magnitude < 0.05 then look = d.Unit end
				local was = a.Position
				Actor.move(a, CFrame.lookAt(pos, pos + look), real)
				if Cast.indoors() then throughDoor(was, pos) end
			end
			o.a = target
			if not a.Parent or e.goal ~= goal then break end
		end
		e.vel = nil
		if a.Parent and e.goal == goal then
			Actor.anim(a, "idle") -- he has stopped; then he turns
			Actor.turn(a, goal.Rotation, function() return e.goal == goal end)
			if a.Parent and e.goal == goal and (a.Position - goal.Position).Magnitude > 0.01 then Actor.move(a, goal, 0) end
			e.at = goal
		end
	end
	if e.actor.Parent then e.actor:Destroy() end
end
local function enter(case)
	local start = case.from or Cast.spot("QueueStart") -- from: out of the door of his own coach (server/DayCoach)
	local look = case.look
	local actor
	if case.special == "hollow" then
		start = Cast.spot("HollowEnter")
		actor = Cast.actors.hollow
		if actor and actor.Parent then Cast.actors.hollow = nil else actor = Actor.spawn("hollow", start, { Who = "hollow" }, nil, "hollow") end
	elseif case.special == "ambrose" then
		actor = Cast.spawn("ambrose", start)
	else
		local out = not Cast.indoors()
		actor = Actor.spawn("customer", start, { Look = look, Who = "customer", Lamp = if case.lamp and out then "hand" else nil, Breath = out or nil, Mood = case.mood }, nil, "Customer")
	end
	Cast.watch(actor)
	local e = { case = case, actor = actor, goal = nil, at = nil, speed = (if case.special == "hollow" then 4.6 else (if case.look and Way[case.look.person] then Way[case.look.person].pace else 4.5) + rng() * 0.5) * (if case.quick then 1.5 else 1), fidget = os.clock() + 6 + rng() * 10 }
	afoot[e] = true
	e.seed = own() * 900
	task.spawn(mover, e)
	return e
end
-- the first day: he sets out while the wand is still being made, and stands at the edge of the light until it is done. Nobody looks at an empty road for a quarter of a minute (day, 31 Dec)
local soon = {} :: { [any]: any }
function Customers.early(case, far: number?)
	if not case or soon[case] then return end
	local e = enter(case)
	soon[case] = e
	e.speed *= 1.45 -- he has seen a light, the first in nine miles: he does not stroll. Eighteen first games: up to 15 s from the open shop to the first word before, see tools/tests/day_first
	local at, from = Cast.spot("Customer"), e.actor.Position
	local way = (from - at.Position) * FLAT
	if way.Magnitude < (far or 17) + 6 then return end
	local p = at.Position + way.Unit * (far or 17)
	e.goal = CFrame.lookAt(Vector3.new(p.X, from.Y, p.Z + (from.Z - p.Z) * 0.6), Vector3.new(at.Position.X, from.Y, at.Position.Z))
end
local function leave(e, speed: number?, spot: string?, how: string?) -- how: glad, cross or sad; you see it in the walk (client/Anim/folk_acts GOING)
	local stay = if cur and cur.e == e and not e.case.quick then Wonder.left() else 0 -- nobody walks away from his own magic
	if stay > 0.3 then
		task.wait(stay)
	end
	e.gone = true
	e.speed = speed or e.speed
	e.actor:SetAttribute("LookAt", nil)
	e.actor:SetAttribute("Going", how)
	if how == "glad" then e.speed *= 1.12 elseif how == "sad" then e.speed *= 0.82 end
	if e.actor:GetAttribute("Lamp") then e.actor:SetAttribute("Lamp", "hand") end -- they pick their light up again
	e.goal = e.case.home or Cast.spot(spot or (if rng() < 0.5 then "QueueEnd" else "QueueStart"))
end
local SPOTS = { "Customer", "Queue1", "Queue2", "Queue3" }
local function clear(cf, e): boolean -- has the one before him left the place?
	for o in afoot do if o ~= e and o.gone and o.actor.Parent and ((o.actor.Position - cf.Position) * FLAT).Magnitude < 3.6 then return false end end
	return true
end
local function shuffleUp()
	local wait = 0
	for i, e in line do
		local want = SPOTS[i]
		if want and e.spot ~= want then
			e.spot = want
			local cf = FolkWay.place(Cast.spot(want), (e.seed or 0) + i * 31, if i == 1 then 0.25 else 1)
			wait += if i == 1 then rng() * 0.15 else 0.4 + rng() * 0.7 -- each sees the one in front go, and then goes
			task.delay(wait, function()
				local t = 0
				while t < 3 and not e.gone and e.spot == want and not clear(cf, e) do t += task.wait(0.1) end
				if not e.gone and e.spot == want then e.goal = cf end
			end)
		end
	end
end
local function arrived(e): boolean return e.spot ~= nil and e.at ~= nil and e.at == e.goal end
local FIDGET = { "think", "idle", "peer", "idle", "lookback" }
local FIDGET_OUT = { "warm", "breathe", "lookback", "puddle", "warm", "think", "breathe" } -- out of doors at dusk: cold hands, black trees, a sky in every puddle
local said = 0 -- when anybody last spoke
local used = {} -- remarks made lately, so that no two people say the same thing
local function late(): number return 1 - math.clamp((D.customersLeft or 0) / math.max(1, Economy.day.customers or 1), 0, 1) end
Customers.late = late
-- ── what everybody may see ─────────────────────────────────────────────────────────────────────────────────
local function asks(c): string return if c.muffled then "Mmf?" else c.want.text end -- a fog day: nobody can be heard (Shared/DayKinds)
local function view(s)
	local c = s.case
	local qs = {}
	for i, q in c.questions do qs[i] = { id = q.id, text = q.text, asked = s.answers[q.id] ~= nil } end
	return {
		id = c.id, name = c.name, trade = c.trade, look = if type(c.look) == "table" then HttpService:JSONEncode(c.look) else "", want = asks(c), wantLine = c.wantLine, greeting = c.greeting, budget = c.budget, special = c.special,
		regular = c.regular, visit = c.visit, stage = s.stage, questions = qs, answers = s.answers, wandId = s.wandId,
		patience = math.floor(math.max(0, s.patience) * 50 + 0.5) / 50, tested = s.tested, minGrade = c.want.minGrade, wish = c.wish,
	}
end
local function show(s)
	s.shownPatience = s.patience
	State.patch({ customer = view(s) })
end
local function speak(s, text: string, mood: string?, anim: string?)
	if text == "" then return end
	text = DayKinds.heard(s.case, text, mood, own())
	Cast.say(if s.case.special == "hollow" then "hollow" else s.case.name, text, { actor = s.e.actor, mood = mood, anim = anim, wait = false })
	s.lastText = text
	said = os.clock()
end
local function annoy(s, n: number) s.patience -= n / (1 + Economy.effect("patience")) end
local function behind(e): string -- somebody further back says something; on a fog day it does not arrive
	if e.case.muffled then return DayKinds.MUFFLED[1 + math.floor(own() * #DayKinds.MUFFLED * 0.999)] end
	return Remarks.waiting(rng, { used = used, chapter = if D.flags.seen_ending then "after" else math.clamp(D.chapter or 1, 1, 6) })
end
local function empty(e, all: boolean?) -- there is nothing left for him. One half of a wedding does not make a joke about the shelf: the other may have had the last one (front, 2 Jan)
	local who = e
	if all then for _, q in line do if q.case.pair and not q.gone and q.actor.Parent then who = q break end end end
	local c = who.case
	local text = if c.pair then (if c.pair == 2 and D.flags.pairSold == D.day then DayKinds.PAIR.share else DayKinds.PAIR.none) else Cast.bark("sold_out", c.vars, "Sold out? Already? I'll be first in the queue tomorrow, then.")
	Cast.say(c.name, DayKinds.heard(c, text, "sad", own()), { actor = who.actor, wait = false })
end
-- ── the queue is an audience: what happens at the counter happens to them too ─────────────────────────────────
local ACT = { bang = { "laugh", "shake", "laugh", "think" }, joy = { "clap", "clap", "nod", "laugh", "clap" } }
local function crowd(kind: string)
	local spoke = false
	for i = 2, #line do
		local e = line[i]
		if not e or e.busy or e.case.special or not arrived(e) or not e.actor.Parent or own() < 0.12 then continue end
		e.fidget = os.clock() + 7 + own() * 6
		task.delay((if kind == "bang" then 1.0 else 0.35) + own() * 0.9, function() -- after the fright (client/FolkGaze), each in his own time
			if e.gone or e.busy or not e.actor.Parent or line[1] == e then return end
			local l = ACT[kind]
			local how = l[1 + math.floor(own() * #l * 0.999)]
			Actor.anim(e.actor, how)
			if not spoke and own() < 0.55 and os.clock() - said > 5 and #line > 1 then
				spoke = true
				said = os.clock()
				task.wait(if kind == "bang" then 0.5 else 1.4)
				if e.actor.Parent and not e.gone then Cast.say(e.case.name, DayKinds.heard(e.case, Remarks.crowd(function() return own() end, kind, { used = used }), if kind == "bang" then "worried" else nil, own()), { actor = e.actor, anim = how, wait = false }) end
			end
			task.wait(3)
			if e.actor.Parent and not e.gone and not e.busy and line[1] ~= e and e.actor:GetAttribute("Anim") == how then Actor.anim(e.actor, "idle") end
		end)
	end
end
local function greet(e) -- somebody joins the end of the line: a word without words, to and fro
	local i = table.find(line, e)
	local o = i and i > 1 and line[i - 1]
	if e.met or e.case.special then return end
	e.met = true
	if not o or o == line[1] or o.busy or o.case.special or not arrived(o) or own() < 0.25 then return end
	local ga, gb = o.goal, e.goal
	o.busy, e.busy = true, true
	local d = e.actor.Position - o.actor.Position
	task.spawn(face, o, (o.goal.LookVector * FLAT).Unit * 0.5 + (d * FLAT).Unit)
	task.wait(0.35 + own() * 0.3)
	if o.actor.Parent and o.goal == ga then Actor.anim(o.actor, "greet") end
	task.wait(0.55 + own() * 0.3)
	if e.actor.Parent and e.goal == gb then Actor.anim(e.actor, if own() < 0.5 then "greet" else "nod") end
	task.wait(1.7)
	for _, p in { { o, ga }, { e, gb } } do
		local x = p[1]
		x.busy = nil
		if x.goal == p[2] and x.actor.Parent and not x.gone and line[1] ~= x then
			Actor.anim(x.actor, "idle")
			task.spawn(face, x, p[2].LookVector)
		end
	end
end
-- ── actions ────────────────────────────────────────────────────────────────────────────────────────────────
local function ask(s, a)
	local q = nil
	for _, x in s.case.questions do if x.id == a.arg then q = x end end
	if not q or s.answers[q.id] then return end
	Economy.stat(a.player, "questions", 1)
	s.answers[q.id] = q.answer
	annoy(s, 0.07)
	speak(s, q.answer, nil, "talk")
	show(s)
	if q.id == "tale" then s.told = true end
	task.wait(math.min(1.4, 0.4 + #q.answer * 0.012))
end
-- what the shop remembers of a regular: how often they came, how far their story has got, what became of them the last time
local function remembered(s, outcome, wand)
	local id = s.case.regular
	if not id then return end
	D.flags.regulars = D.flags.regulars or {}
	local r = D.flags.regulars[id] or { n = 0, told = 0 }
	r.n += 1
	r.day, r.how = D.day, outcome
	if wand then r.wand = wand.name end
	if s.told then r.told += 1 end
	if s.liked then
		r.liked = r.liked or {}
		for k in s.liked do r.liked[k] = true end
	end
	D.flags.regulars[id] = r
	State.patch({ flags = D.flags })
end
local function history(s, outcome, wand, price)
	Economy.record({ day = D.day, name = s.case.name, look = s.case.look, wand = wand and wand.name, tier = wand and wand.tier, price = price, outcome = outcome,
		model = if outcome == "sold" and wand then Items.wandModel(wand) else nil, grade = if outcome == "sold" and wand then wand.grade else nil }) -- so that it can be met again in the street (server/Town)
	remembered(s, outcome, wand)
end
-- how somebody is glad of his wand (client/Anim/folk_acts). It suits him, and it is never one of the last two: the tenth customer should still be worth looking at
local GLAD = {
	young = { "hop", "cheer", "hug", "laugh", "kiss" }, grown = { "hug", "cheer", "kiss", "doff", "laugh", "pocket" }, old = { "doff", "kiss", "hug", "laugh" },
	fair = { "lift", "weigh", "doff", "pocket" }, -- it will do nicely
}
local before = {} :: { string }
local function glad(s, m: number): string
	if s.case.special == "hollow" then return "lift" end
	local way = s.case.look and Way[s.case.look.person]
	local age = way and way.age or 0.4
	local from = if m <= 0.8 then GLAD.fair elseif age < 0.28 then GLAD.young elseif age > 0.66 then GLAD.old else GLAD.grown
	local l = {}
	for _, x in from do if not table.find(before, x) then table.insert(l, x) end end
	local how = l[1 + math.floor(own() * #l * 0.999)]
	table.insert(before, how)
	if #before > 2 then table.remove(before, 1) end
	if how == "pocket" then
		local a = s.e.actor
		task.delay(1.3, function() if a.Parent and a:GetAttribute("Anim") == "pocket" then a:SetAttribute("Holding", nil) end end) -- it is in his coat now
	end
	return how
end
local PAID = 0.92 -- seconds until the coins leave their hand (Anim/folk_acts pay)
local function sell(s, wand, price, m, player)
	local c = s.case
	s.sold = wand
	Economy.removeWand(wand.id)
	wand.history ..= `. Sold to {c.name} on day {D.day}`
	Economy.coins(price)
	local L = Economy.day
	L.sold += 1
	L.rockets = L.rockets or {} -- one goes up over the Lane tonight, in the colour of what is inside (client/DayRockets)
	table.insert(L.rockets, { c = (Items.materials[wand.core] or {}).color or "#ffd58a", big = wand.grade >= 78 or (wand.rarity or 1) >= 5 or nil })
	D.flags.sold = (D.flags.sold or 0) + 1
	D.flags.lastWand = wand -- it may turn up again in the wrong hands (server/Hooks 2)
	Economy.stat(player, "sold", 1)
	Economy.stat(player, "coins", price)
	history(s, "sold", wand, price)
	local a = s.e.actor -- they pay: out of the pocket, over the counter, into the till
	a:SetAttribute("Pay", if m > 0.8 then 1 else nil)
	Actor.anim(a, "pay")
	task.wait(PAID)
	local till = Maps.markerPart("Till", Cast.shop())
	Net.all("FX", "coin", a.CFrame * CFrame.new(-0.45, if m > 0.8 then 3.9 else 3.35, -1.5), { n = math.clamp(price // 8, 3, 24), to = till and (till.Position - a.Position).Magnitude < 14 and till.Position or nil })
	Net.all("Sound", "coin", a.Position)
	task.wait(0.45)
	Cast.toast("sold", { wand = wand.name, coins = price, name = c.name }, "Sold {wand} for {coins}", "good", "coin")
	local thanks = Util.fill(Util.pick(rng, c.want.thanks or { "Lovely. Thank you." }), c.vars)
	if s.remark and not c.forged then thanks = s.remark .. (if #thanks > 0 and #s.remark + #thanks < 110 then " " .. thanks else "") end -- what they think of it, in the same breath
	thanks = DayKinds.heard(c, thanks, if m > 0.55 then "jolly" else nil, own())
	speak(s, thanks, if m > 0.55 then "jolly" else nil, glad(s, m))
	task.delay(1.6, function() Players.autoEquip() end) -- the next wand is in the hand for the next customer
	local happy = math.clamp(m * 0.75 + (if price <= c.budget then 0.25 else 0.05), 0, 1)
	L.happySum += happy
	L.happyN += 1
	if not L.happiest or happy > (L.happiestV or 0) then L.happiest, L.happiestV = { name = c.name, text = thanks }, happy end
	Economy.rep(if m > 0.8 then Balance.rep.great else Balance.rep.sold)
	if wand.pattern == "twig" then Economy.rep(0.5) end -- a street twig sold: word goes round that we have something for everybody
	State.patch({ flags = D.flags })
	if m > 0.55 then D.flags.eyes = (D.flags.eyes or 0) + 1 end
	if s.early and m > 0.55 then -- nobody had said a word about what it was for
		local n = math.max(2, math.floor(price * 0.15 + 0.5))
		Economy.coins(n)
		Net.all("FX", "coin", a.CFrame * CFrame.new(-0.45, 3.9, -1.5), { n = 4 })
		Cast.toast("knew", { coins = n }, "You knew before they asked. +{coins}", "good", "star")
		task.delay(1.7, function() if a.Parent and cur == s then speak(s, DayLines.next(rng, "knew"), "jolly", "laugh") end end)
	end
	if s.chosen then
		local n = math.max(1, math.floor(price * Line.BONUS + 0.5))
		Economy.coins(n)
		Economy.stat(player, "coins", n)
		Cast.toast("chosen", { name = c.first or c.name, coins = n }, "{name} chose it in the queue. +{coins}", "good", "coin")
	end
	if c.pair == 1 then
		local rest = {}
		for _, w in D.wands do table.insert(rest, w) end
		D.flags.pairBy, D.flags.pairThing = DayFit.twinOf(wand, rest, D.flags.pairBy)
		D.flags.pairWood = wand[D.flags.pairBy]
		D.flags.pairSold = D.day
	elseif c.pair == 2 and m > 0.9 then -- two of one tree
		local n = math.max(3, math.floor(price * DayKinds.PAIR_PAY + 0.5))
		Economy.coins(n)
		a:SetAttribute("Petals", true)
		Net.all("Sound", "reveal_good")
		Net.all("FX", "coin", a.CFrame * CFrame.new(-0.45, 3.9, -1.5), { n = 10 })
		Cast.toast("pair", { coins = n }, "They match! A purse from the whole wedding. +{coins}", "good", "star")
	end
	s.great = m > 0.8
	if m >= 0.8 and not c.forged and D.day >= 2 and D.stage >= 1 then task.delay(1.1, function() if a.Parent and D.phase == "Day" then DayToss.throw(player, a, price) end end) end -- heads up!
	if s.great then crowd("joy") end
	Patterns.check()
end
-- ── giving them a wand: one press at the person (or a tap on them), no screen ───────────────────────────────
-- the prompt hangs on the customer. Anybody with a wand in the hand may press; the first one counts
local function best(s, player) -- the wand this player gives: the one in the hand, else any that nobody holds and they have not tried
	local w = Players.wandOf(player)
	if w then return w end
	for id, x in D.wands do if not s.tested[id] and not x.keep and Players.equip(player, id) then return x end end
	return Line.pass(player, s.tested)
end
local function tell(player, text) Net.fire(player, "Toast", { text = text, tone = "info", icon = "wand" }) end
function Customers.give(player, wandId: string?): boolean
	local s = cur
	if not s or not Players.info(player) or D.phase ~= "Day" or s.stage ~= "talking" and s.stage ~= "hello" then return false end
	local w = if wandId then D.wands[wandId] else best(s, player)
	if w and w.keep then w = nil end
	if not w then
		local who = {} -- by name: "the others" does not tell anybody whom to shout at (four newcomers, one wand, a minute and a half)
		for _, p in Players.list() do local h = Players.wandOf(p) if p ~= player and h and not h.keep and not s.tested[h.id] then table.insert(who, p.DisplayName) end end
		tell(player, if #Line.free() == 0 then "You have no wand to give. Make one while they wait." elseif #who == 1 then `{who[1]} is holding the wand. {who[1]} can give it.` elseif #who > 1 then `{who[1]} and {if #who == 2 then who[2] else #who - 1 .. " others"} are holding our wands. One of them can give it.` else "The others are holding every wand we have.")
		return false
	end
	if s.tested[w.id] then
		tell(player, `{s.case.first or s.case.name} has tried that one. Take another in your hand.`)
		return false
	end
	for _, a in s.inbox do if a.kind == "OfferWand" then return false end end -- somebody was quicker
	table.insert(s.inbox, { kind = "OfferWand", player = player, arg = w.id })
	return true
end
local GIVE = "GiveWand"
local function handle(e) -- where the wand is given: a point in front of them, at the height of the hands
	local at = Instance.new("Attachment")
	at.Name = GIVE
	at.Position = Vector3.new(0, 3.9, -0.6)
	at.Parent = e.actor
	e.prompt = Prompt.make(at, { action = "Give the wand", object = e.case.first or e.case.name, dist = 12, name = GIVE }, function(p)
		Players.touch(p)
		Customers.give(p)
	end)
	e.prompt.Enabled = false
end
local function open(s) -- may somebody give them something just now?
	local on = (s.stage == "talking" or s.stage == "hello") and #Line.free() > 0
	if s.e.prompt and s.e.prompt.Parent and s.e.prompt.Enabled ~= on then s.e.prompt.Enabled = on end
	if s.e.actor.Parent then s.e.actor:SetAttribute("Wants", if s.stage == "talking" then asks(s.case) else nil) end -- the line over them (client/FolkGive)
end
local function shutTill() -- the old way in, at the counter itself
	local till = Maps.markerPart("Till", Cast.shop())
	local p = till and till:FindFirstChild("Do_till")
	if p then p.Enabled = false end
end
-- WATCH THEIR EYES (day). From the moment they stand there they see what is in your hand, and it shows (attribute Keen: 1 not that one .. 4 that one! acted by Anim/folk_acts, heard by client/DayKeen).
-- So the time they talk is not waiting time: you go through your wands and read a face. And whoever puts the right one into their hand before they have asked for it has done something they will talk about
local function suits(c, wand): number
	local m = WandMath.match(wand, c.want)
	local k = DayKinds.match(c, wand, D.flags.pairBy, D.flags.pairWood, m)
	if k then return k end
	if c.want.minGrade and wand.grade < c.want.minGrade then m = math.max(0, m - 0.22) end
	for _, k in { wand.core, wand.wood, wand.rune, wand.handle } do if c.likes and c.likes[k] then return math.min(1, m + Regulars.LIKE) end end
	return m
end
local function keen(s)
	local a = s.e.actor
	local shown, since, seen = nil, 0, nil
	while cur == s and a.Parent and s.stage ~= "leaving" do
		task.wait(0.12)
		local w, near = nil, 13
		if s.stage == "hello" or s.stage == "talking" then
			for _, p in Players.list() do
				local x, i = Players.wandOf(p), Players.info(p)
				local root = i and Players.isUp(p) and Players.root(p)
				local at = root and root.Position
				local d = if x and at then (at - a.Position).Magnitude else 99
				if d < near then w, near = x, d end
			end
		end
		if w ~= seen then seen, since = w, os.clock() end
		local k = nil
		if w and os.clock() - since > 0.22 then -- it takes a moment to see what it is
			local m = suits(s.case, w)
			k = if s.tested[w.id] or m < 0.3 then 1 elseif m < 0.55 then 2 elseif m < 0.8 then 3 else 4
		elseif w then k = shown end
		if k ~= shown then
			shown = k
			a:SetAttribute("Keen", k)
		end
	end
	if a.Parent then a:SetAttribute("Keen", nil) end
end
local function hear(s, long: number): boolean -- lets them talk; true = somebody has already put a wand into their hand
	local t = 0
	while t < long do
		for _, a in s.inbox do if a.kind == "OfferWand" then return true end end
		t += task.wait(0.1)
	end
	return false
end
local GRAB = 0.7 -- seconds until their fingers close on it (Anim/folk_acts take)
-- they take it, look at it and try it. returns match
local function test(s, wand, player): number
	local c, actor = s.case, s.e.actor
	s.stage, s.wandId = "testing", wand.id
	s.tested[wand.id] = true
	open(s)
	show(s)
	local m, reasons = WandMath.match(wand, c.want)
	m = DayKinds.match(c, wand, D.flags.pairBy, D.flags.pairWood, m) or m
	if c.want.minGrade and wand.grade < c.want.minGrade then m = math.max(0, m - 0.22) end
	local liked = nil -- a wood, a core, a rune or a grip that this one has a soft spot for
	for _, k in { wand.core, wand.wood, wand.rune, wand.handle } do liked = liked or (c.likes and c.likes[k]) end
	if liked then
		m = math.min(1, m + Regulars.LIKE)
		s.liked = s.liked or {}
		for _, k in { wand.core, wand.wood, wand.rune, wand.handle } do if c.likes[k] then s.liked[k] = true end end -- it goes into the notebook
	end
	Actor.say(actor, "") -- whatever they were saying, they stop for this
	local clock = Wonder.clock(wand, c.quick, m < 0.3) -- the same time as the film and the magic keep (server/DayWonder)
	actor:SetAttribute("Admire", clock.look) -- so that he gets round to looking up at you (Anim/folk_acts take)
	Actor.anim(actor, "take")
	task.wait(GRAB)
	actor:SetAttribute("Holding", Items.wandModel(wand))
	Net.all("Sound", "flick", actor.Position, { vol = 0.25, pitch = 0.7 })
	Customers.given:Fire(player, actor, wand, m)
	task.wait(clock.look) -- a good look at it
	actor:SetAttribute("Wind", clock.wind)
	actor:SetAttribute("Hold", clock.hold)
	Actor.anim(actor, "swish")
	task.wait(clock.snap - clock.look - 0.12)
	Net.all("Sound", "flick", actor.Position)
	task.wait(0.12)
	local tip = actor.CFrame * CFrame.new(0.5, 3.6, -2.2)
	if m < 0.3 and c.pair == 2 then -- there is nothing wrong with it. It is the wrong tree
		actor:SetAttribute("Holding", nil)
		speak(s, DayKinds.PAIR.no, "warm", "shake")
		task.wait(1.2)
	elseif m < 0.3 then
		local ok, w = pcall(Wrong.pick, rng, wand, 1 - m / 0.3)
		if not ok or not w then w = { text = "Something has gone wrong with the ceiling.", say = "I'd like a different one.", fx = "soot", sound = "wand_pop", size = 1 } end
		Net.all("FX", w.fx or "soot", tip, { size = w.size, color = Items.materials[wand.core].color, wrong = w.id })
		Net.all("Sound", w.sound or "wand_pop", tip.Position)
		Actor.anim(actor, "hurt")
		crowd("bang")
		Net.all("Toast", { text = Util.fill(w.text, c.vars), tone = "bad", icon = "wand" })
		task.wait(1.2)
		actor:SetAttribute("Holding", nil) -- and gives it back
		speak(s, Util.fill(w.say or "", c.vars), "worried", "shake")
		Economy.stat(player, "mismatch", 1)
	else
		Net.all("FX", "cast", tip, { color = Items.materials[wand.core].color, m = m, small = true })
		Net.all("Sound", "wand_good", tip.Position, { pitch = 0.85 + 0.3 * m })
		task.wait(math.max(0.45, clock.hold)) -- they stand under it with their mouth open; thank you comes after
		s.remark = if c.collect then DayCoach.remark(rng, wand) else liked or Remarks.wand(rng, wand, m, used)
	end
	s.reasons = reasons
	return m
end
-- ── the price: what it is worth to them, paid at once. A cushion, or a shop with a good name, brings them nearer to what we would have asked ──
local function price(s, wand, m): number
	local c = s.case
	local low, ask = Balance.offer(wand, m, c.budget, D.rep, Economy.effect("offer") + (if c.wish and c.wish == wand.pattern then Balance.fan[Items.pattern[c.wish].row] else 0), c.takenMul)
	if c.collect then -- rare is all he pays for
		local k = ({ 0.7, 1, 1.6, 2.4, 3.5, 5, 8 })[math.clamp(wand.rarity or 1, 1, 7)]
		low, ask = low * k, ask * k
	end
	return math.floor(low + (ask - low) * math.clamp(0.45 + Economy.effect("haggle") * 0.8 + 0.2 * D.rep / 100, 0, 1) + 0.5)
end
local function nextAction(s, limit: number, allowed: { [string]: boolean })
	local t = 0
	while t < limit do
		while #s.inbox > 0 do
			local a = table.remove(s.inbox, 1)
			if allowed[a.kind] and (a.player.Parent ~= nil) then return a end
		end
		t += task.wait(0.1)
		if s.tick then s.tick(0.1) end
	end
	return nil
end
-- ── one customer, from hello to goodbye ────────────────────────────────────────────────────────────────────
local TALK = { Ask = true, OfferWand = true, Refuse = true }
local function goal(s)
	local v = { first = s.case.first }
	if s.case.forged then
		Cast.goal("forged", v, DayLetter.GOAL.choose)
	elseif #Line.free() == 0 then
		Cast.goal("sold_out_day", v, "Nothing left to sell. Tell {first} so")
	elseif D.day == 1 then
		Cast.goal("tut_offer", v, "Offer {first} the wand that suits the job")
	else
		local n = 0
		for id, w in D.wands do if not s.tested[id] and not w.keep then n += 1 end end
		if s.case.muffled then Cast.goal("fog", v, "You can't hear {first}. Watch the eyes") elseif n >= 2 and (D.flags.eyes or 0) < 4 then Cast.goal("serve_eyes", v, "Show {first} your wands. Watch the eyes") else Cast.goal("serve", v, "Find {first} the right wand") end
	end
end
-- THE FIRST DAY, THE RIGHT WAY ROUND (Jamie, 2 Jan: "needs a proper tutorial"): first somebody asks for a wand, then one knows what the bench is for. He has asked; now it opens, he waits as long as it takes, and looks on.
-- State.tut says how far we are, for whoever shows it (Hands): "come" "asked" "made" "sold"
local function firstAsk(s, key: string)
	if D.day ~= 1 or #Line.free() > 0 then return end
	s.stage = "waiting"
	show(s)
	Cast.goal(key, { first = s.case.first or s.case.name }, "Make {first} a wand")
	Crafting.asked = true
	State.patch({ tut = "asked" })
	local a, bench = s.e.actor, Cast.spot("Bench")
	local there = bench.Position + bench.LookVector * 2 + Vector3.new(0, 2.5, 0)
	a:SetAttribute("Aim", there)
	Actor.anim(a, "solong") -- about so long: both hands show the wand he would like
	local keenly = false
	local t, said, showed = 0, 0, -6
	while #Line.free() == 0 and (t < 240 or Crafting.busy()) do
		t += task.wait(0.25)
		if Crafting.busy() ~= keenly and t > 3.7 then -- he cannot take his eyes off it
			keenly = Crafting.busy()
			a:SetAttribute("Aim", there) -- what he says takes it away
			Actor.anim(a, if keenly then "keen" else "idle")
		elseif not keenly and t - showed > 15 and t - said > 4 then -- nobody has gone to it yet: he looks at the bench, puts his arm out at it, and looks round at you. No words
			showed = t
			a:SetAttribute("Aim", there)
			Actor.anim(a, "show")
		end
		if Crafting.busy() then said = t elseif t - said > 45 then -- nobody at the bench for a while: he says it once more, kindly
			said = t
			speak(s, Cast.bark("first_wait", s.case.vars, "I'm in no hurry. I'd like to watch."), "warm", nil)
		end
	end
	Crafting.asked = false
	if a.Parent then
		a:SetAttribute("Aim", nil)
		Actor.anim(a, "idle")
	end
	State.patch({ tut = "made" })
	s.stage = "talking"
end
local function serve(e)
	local c = e.case
	local s = { case = c, e = e, stage = "arriving", answers = {}, tested = {}, patience = 1, inbox = {}, touched = false, wandId = nil }
	cur = s
	show(s)
	local t = 0
	while not arrived(e) and t < 24 do t += task.wait(0.1) end
	if not arrived(e) then -- stuck somewhere: put them where they should be
		local cf = Cast.spot("Customer")
		e.goal, e.at = cf, cf
		Actor.move(e.actor, cf, 0)
	end
	shutTill()
	if not e.prompt then handle(e) end
	local a, out = e.actor, not Cast.indoors()
	if a:GetAttribute("Lamp") then a:SetAttribute("Lamp", "down") end -- their own light is set down by their feet: yours is better
	if out and not c.special and not c.quick and (c.arrives == "dark" or rng() < 0.2 + 0.5 * late()) then -- out of the black trees, into your lantern
		Actor.anim(a, "shade")
		task.wait(1.1)
	end
	s.stage = "hello"
	open(s)
	task.spawn(keen, s)
	local chosen = e.picked and D.wands[e.picked.id] and e.picked or nil -- he has had his from the queue (server/DayLine): he shows it, tries it and pays
	if chosen then
		D.wands[chosen.id].keep = nil
		e.actor:SetAttribute("Wants", nil)
		speak(s, DayLines.next(rng, "line_here"), "jolly", "greet")
		task.wait(1.1)
		table.insert(s.inbox, 1, { kind = "OfferWand", player = if chosen.player.Parent then chosen.player else Players.list()[1], arg = chosen.id })
	elseif not c.quick then speak(s, c.greeting, nil, if c.special == "hollow" then "bow" elseif out and rng() < 0.35 then "warm" else "wave") end
	local early = hear(s, if c.quick then 0.3 else math.min(3.6, Cast.seconds(c.greeting) * 0.72))
	if c.quick or early then -- in a hurry: hello was enough. Or you were
	elseif c.deed and (c.visit == 1 or rng() < 0.45) then
		Deeds.run(c.deed, { actor = a, name = c.name, first = c.first, regular = c.regular, visit = c.visit, late = late(), stage = D.stage })
	elseif not c.special and not c.muffled and rng() < 0.22 then -- in the fog nobody can be heard, not even about the weather
		local fought = D.flags.duelDay and D.day - D.flags.duelDay <= 2 and D.flags.duelHow or nil
		local line = Remarks.place(rng, { stage = D.stage, cart = Cast.cart, late = late(), outdoors = out, lamp = c.lamp, fought = if fought == "won" or fought == "lost" then fought else nil, used = used })
		if line then
			speak(s, line, nil, if out and rng() < 0.5 then "lookback" else "talk")
			early = hear(s, math.min(3.4, Cast.seconds(line) * 0.7))
		end
	end
	for _, x in s.inbox do early = early or x.kind == "OfferWand" end
	if c.pair == 1 then c.wantLine = Util.fill(c.wantLine, { thing = D.flags.pairThing or "look" }) end
	if c.pair == 2 then
		local what, by = D.flags.pairWood, D.flags.pairBy
		local q = what and (if by == "pattern" then Items.pattern[what] elseif by == "rune" then Items.rune and Items.rune[what] else Items.materials[what])
		if what then
			local name = q and q.name or what
			c.want.text = `{name}, to match`
			c.wantLine = Util.fill(DayKinds.PAIR[2].want, { what = string.lower(name), thing = D.flags.pairThing or "look" })
		else c.pair, c.want, c.wantLine = nil, { id = "any", text = "One that works", aff = {}, budgetMul = 1, lines = { "" }, thanks = { DayKinds.PAIR.without } }, DayKinds.PAIR.alone end
	end
	s.early = early and not c.special and (not chosen or chosen.early)
	s.chosen = chosen
	if c.forged then Customers.manCame(true) end
	s.stage = "talking"
	if e.asked and not c.special and not c.pair and not c.muffled and not c.alarm and not c.quick and not c.collect then -- somebody asked him back there, and he said it: here he says it in other words, not the same ones again
		for _ = 1, 3 do
			local other = Util.fill(DayLines.of(rng, "want_" .. tostring(c.want.id), c.want.lines), c.vars or {})
			local taken = string.sub(c.wantLine, 1, #other) == other
			for _, q in c.questions or {} do if q.answer == other then taken = true end end -- that is what he will say when he is asked what it is for
			if not taken then c.wantLine = other break end
		end
	end
	if not early then speak(s, c.wantLine, nil, "point") end
	show(s)
	firstAsk(s, "tut_make")
	local span = Balance.time.patience * (1 + Economy.effect("patience")) * (if D.flags.cursed == D.day then (if D.flags.curseSoft then 0.85 else 0.7) else 1) * (if c.quick then 0.6 else 1)
	s.tick = function(dt)
		if s.stage == "talking" then
			local slow = if Crafting.busy() then 0.45 else 1
			s.patience -= dt / span * slow
			if s.patience < 0.35 and D.flags.stirred ~= D.day and not c.special then -- THE PORRIDGE SPOON: once a day it stirs the tea of somebody who has had enough of waiting
				for _, p in Players.list() do
					local held = Players.wandOf(p)
					if held and held.pattern == "spoon" then
						D.flags.stirred = D.day
						s.patience = 1
						Cast.toast("spoon_stirs", { player = p.DisplayName }, "The spoon goes round in the cup by itself. Nobody is in a hurry any more.", "good", "wand")
						show(s)
						break
					end
				end
			end
			if math.abs(s.patience - (s.shownPatience or 1)) > 0.04 then show(s) end
			local fed = if s.patience < 0.2 then 3 elseif s.patience < 0.4 then 2 elseif s.patience < 0.62 then 1 else 0 -- his foot begins to tap (client/Anim/folk_acts)
			if s.fed ~= fed and e.actor.Parent then
				s.fed = fed
				e.actor:SetAttribute("Fed", if fed > 0 then fed else nil)
			end
		end
	end
	local outcome = nil
	while not outcome do
		goal(s)
		s.stage = "talking"
		open(s)
		local a = nextAction(s, 1, TALK)
		if D.day == 1 and not c.special then -- the lesson: it cannot go wrong. He waits, he will not be sent away, and whatever we made for him suits him
			s.patience = 1
			s.lesson = if a then 0 else (s.lesson or 0) + 1
			if #Line.free() == 0 then
				firstAsk(s, "tut_make")
				if #Line.free() == 0 then outcome, s.none, s.touched = "left", true, false break end -- there is nobody at this cart
				continue
			end
			if a and a.kind == "Refuse" then
				speak(s, Cast.bark("first_refused", c.vars, "You made it for me! I saw you. Hand it over."), "warm", "laugh")
				continue
			elseif s.lesson == 25 then speak(s, Cast.bark("first_give", c.vars, "Is that mine? May I?"), "warm", "point")
			elseif s.lesson >= 90 then a = { kind = "OfferWand", player = Players.list()[1], arg = Line.free()[1].id } end
			s.still, s.idle = 0, 0
		end
		local fresh = c.special ~= nil or next(s.tested) == nil -- somebody who has tried all we have does not stand there until the patience runs out (day chat, 30 Dec)
		for id, w in D.wands do if not s.tested[id] and not w.keep then fresh = true end end
		if s.patience <= 0 and D.flags.fetched ~= D.day and not c.special then -- THE GOOSE CROOK: once a day, somebody who is walking off is fetched back
			for _, p in Players.list() do
				local held = Players.wandOf(p)
				if held and held.pattern == "crook" then
					D.flags.fetched = D.day
					s.patience = 0.7
					Cast.toast("crook_fetches", {}, "The crook has him by the collar. Well, he says. Since I'm here.", "good", "wand")
					show(s)
					break
				end
			end
		end
		if s.patience <= 0 or not fresh and not Crafting.busy() then
			outcome = "left"
			s.none = not fresh
			break
		end
		-- nothing here for them: they have tried it all, or there is nothing and nobody is making anything. They do not stand about, and they are not cross
		local any, untried = false, false
		for id in D.wands do
			any = true
			if not s.tested[id] then untried = true end
		end
		-- HE HAS EYES TOO (day, 31 Dec): when nothing happens for a while he looks along the shelf himself. Is there nothing on it for him, he says so kindly and goes, and costs us nothing; there is, he asks for it.
		-- One stood there for up to two minutes with a customer nobody could help, twice on some days
		s.still = if a then 0 else (s.still or 0) + 1
		do -- whoever is still going through his wands is not idle: each other one in a hand gives time
			local held = ""
			for _, p in Players.list() do local w = Players.wandOf(p) held ..= (w and w.id or "-") .. "," end
			if s.held ~= held then s.held = held s.still = math.min(s.still, 8) end
		end
		if not a and (not c.special or c.special == "order" and s.still >= 40) and not c.collect and not c.pair and not c.forged and not Crafting.busy() and s.still >= 16 and s.stage == "talking" then
			local best, hi = nil, 0
			for id, w in D.wands do
				local m = if w.keep or s.tested[id] then 0 else suits(c, w)
				if m > hi then best, hi = w, m end
			end
			if hi < 0.45 then
				outcome, s.none = "left", true
				s.touched = false
				break
			elseif s.still == 22 and best then speak(s, Cast.bark("asks_for", { wand = best.name }, "May I try that one? {wand}, is it? It's been looking at me."), "warm", "point")
			elseif s.still == 19 and next(s.tested) == nil and (D.flags.gives or 0) < 4 and not c.muffled then -- somebody new stands there and does not know how: he is told, in the words of what he holds (client/Hud KEYS)
				Cast.toast("give_hint", { first = c.first or c.name }, "Let {first} try your wand: [Give]. Another wand in your hand: [Next].", "info", "wand")
			elseif s.still >= (if next(s.tested) == nil and (D.flags.gives or 0) < 4 then 100 else 42) and c.special == nil then -- he has asked, and nobody has answered. He does not stand there for ever
				outcome, s.none, s.touched = "left", true, false
				break
			end
		end
		s.idle = if untried or Crafting.busy() or a then 0 else (s.idle or 0) + 1
		if s.idle >= (if any then 5 elseif c.special == "hollow" then 9 else 40) then
			outcome = "nothing"
			break
		end
		if a then
			s.touched = true
			if a.kind == "Ask" then ask(s, a)
			elseif a.kind == "Refuse" then outcome = "refused"
				s.by = a.player
			elseif a.kind == "OfferWand" then
				local wand = D.wands[a.arg]
				if wand and not s.tested[wand.id] then
					D.flags.gives = math.min(99, (D.flags.gives or 0) + 1)
					local m = test(s, wand, a.player)
					if D.day == 1 and not c.special then m = math.max(m, 0.6) end
					if c.special == "order" and m >= 0.45 and wand.grade >= (c.order.minGrade or 0) then
						sell(s, wand, c.order.reward, math.max(m, 0.8), a.player)
						Economy.rep(Balance.rep.order)
						outcome = "sold"
					elseif c.special == "order" then
						if m >= 0.3 then speak(s, Cast.bark("order_wrong", c.vars, "It's a nice wand. It is not the wand I ordered."), "dry", "shake") end
						annoy(s, 0.2)
						s.wandId = nil
					elseif m < 0.3 then
						annoy(s, 0.32)
						Economy.rep(Balance.rep.mismatch * 0.5)
						s.wandId = nil
					else
						if D.wands[wand.id] then
							if c.special == "hollow" then D.flags.hollowWand = wand end
							sell(s, wand, price(s, wand, m), m, a.player)
							outcome = "sold"
						end
					end
					s.inbox = {}
				end
			end
			if not outcome then show(s) end
		end
	end
	-- goodbye -------------------------------------------------------------------------------------------------
	s.stage = "leaving"
	open(s)
	e.actor:SetAttribute("Fed", nil)
	e.actor:SetAttribute("Holding", if outcome == "sold" and s.wandId then e.actor:GetAttribute("Holding") else nil)
	show(s)
	if c.special == "hollow" then
		Customers.outcome = if outcome == "sold" then "sold" else "refused"
		Customers.hollowActor = e.actor -- stays where he is: Game takes it from here
		history(s, outcome)
	elseif c.forged and outcome ~= "sold" then -- the letter lies in two halves, or he has waited long enough
		if outcome == "refused" then speak(s, DayLetter.MAN.torn, "cold", "nod") end
		history(s, outcome)
		task.wait(2.2)
		leave(e)
	elseif outcome == "refused" then
		Economy.day.refused += 1
		Economy.stat(s.by, "refused", 1)
		Economy.rep(Balance.rep.refused)
		speak(s, if c.collect then DayCase.REFUSED else Cast.bark("refused", c.vars, "Well! I shall tell my sister."), if c.collect then "dry" else "sad", if c.collect then "nod" else "shake")
		history(s, "refused")
		task.wait(1.6)
		leave(e, nil, nil, "sad")
	elseif outcome == "nothing" then
		local tried = next(s.tested) ~= nil
		speak(s, if c.collect then DayCase.NOTHING else Util.fill(Util.pick(rng, if tried then { "Never mind. The right one isn't made yet. I'll come by again.", "Not today, then. No harm done.", "It'll turn up. They do. Good evening to you." } else { "Nothing made yet? I'll come back when there is.", "Another day, then. Mind the damp." }), c.vars), "kind", "nod")
		history(s, "left")
		task.wait(2.6)
		leave(e)
	elseif outcome == "left" then
		if c.special ~= "order" then 
			if c.collect then speak(s, DayCase.NOTHING, "dry", "nod") elseif s.none and next(s.tested) == nil then speak(s, Cast.bark("not_offered", c.vars, "No hurry. I've done without since the spring."), "warm", "nod") elseif s.none then speak(s, Cast.bark("none_fit", c.vars, "None of them's mine, is it? I'll try tomorrow. They were good bangs."), "warm", "shake")
			else speak(s, Cast.bark("gave_up", c.vars, "I've been standing here so long I've forgotten what I'm angry about."), "angry", "angry") end
		end
		if s.touched then Economy.rep(Balance.rep.ignored) end
		history(s, "left")
		task.wait(1.4)
		leave(e, if s.none then nil else 6.4, nil, if s.none then "sad" else "cross")
	else
		task.wait(if c.quick then 0.7 else math.clamp(Cast.seconds(s.lastText or "") * 0.75, 2.6, 4.2))
		if c.collect and s.sold then DayCoach.keep(e, s.sold) end
		if c.forged then -- towards the bridge, and not in a hurry: every lamp he passes goes out (client/DayDark)
			e.actor:SetAttribute("Douses", true)
			leave(e, 4.6, "QueueStart")
		else leave(e, nil, nil, if s.great then "glad" else nil) end
	end
	if c.forged then -- the real Constable comes tomorrow (Story/Dialogue forged_*)
		local how = if outcome == "sold" then "sold" elseif outcome == "refused" then "torn" else "left"
		D.flags.forged = how
		D.flags["forged_" .. how] = true
		D.flags.forgedOver = true
		State.patch({ flags = D.flags })
		Customers.manCame(false)
	end
	if c.special == "order" then
		if outcome ~= "sold" and not c.forged then
			Economy.rep(Balance.rep.orderLost)
			Cast.toast("order_lost", { name = c.name }, "{name} has cancelled the order.", "bad", "book")
		end
		local waits = if c.forged then D.flags.orderWaits else nil
		D.flags.orderWaits = nil
		State.patch({ order = waits or State.NIL, flags = D.flags })
	end
	cur = nil
	State.patch({ customer = State.NIL })
	Customers.last = outcome
	return outcome
end
-- ── the first money we ever earn: he counts it out on the cloth, and it lies there until one of us takes it (Shared/FirstPay, client/FirstPay). Nobody near: he pushes it into the jar himself ──
local function firstPay(e, n)
	local here, other = Maps.markerPart("Stock3", Cast.shop()), Maps.markerPart("Stock4", Cast.shop())
	Actor.anim(e.actor, "pay")
	task.wait(PAID)
	if not here or not other then
		Net.all("Sound", "coin", e.actor.Position)
		return
	end
	local mid = here.Position:Lerp(other.Position, 0.5)
	local to = e.actor.Position - mid
	local at = CFrame.lookAt(mid, mid + Vector3.new(to.X, 0, to.Z))
	Net.all("FirstPay", { n = n, from = (e.actor.CFrame * CFrame.new(-0.45, 3.35, -1.5)).Position, at = at })
	task.wait(FirstPay.long(n))
	local taken = false
	local spot = Instance.new("Attachment")
	spot.Name = "FirstPay"
	spot.Parent = here
	spot.Position = here.CFrame:PointToObjectSpace(mid + Vector3.new(0, 0.35, 0))
	Prompt.make(spot, { action = "Take your coins", object = "Yours", dist = 12, name = "TakeCoins" }, function(p)
		Players.touch(p)
		taken = true
	end)
	Cast.goal("first_coins", {}, "Take your coins")
	local t = 0
	while not taken and t < FirstPay.WAIT do t += task.wait(0.1) end
	spot:Destroy()
	Net.all("FirstPay", "take")
end
-- ── Ambrose, day 1: he wants the worst one ─────────────────────────────────────────────────────────────────
local function serveAmbrose(e)
	local c = e.case
	local s = { case = c, e = e, stage = "arriving", answers = {}, tested = {}, patience = 1, inbox = {} }
	cur = s
	show(s)
	local t = 0
	while not arrived(e) and t < 24 do t += task.wait(0.1) end
	Cast.actors.ambrose = e.actor
	if Cast.event("first_customer") == 0 then
		Cast.say("ambrose", "Good evening! I should like your worst wand, please. Somebody ought to.", { mood = "jolly" })
	end
	s.stage = "talking"
	shutTill()
	if not e.prompt then handle(e) end
	open(s)
	show(s)
	firstAsk(s, "tut_make")
	open(s)
	show(s)
	Cast.goal("tut_ambrose", {}, "Offer Ambrose your worst wand")
	local a, wand = nil, nil
	local waited = 0
	while not wand and waited < 100 do
		a = nextAction(s, 5, { OfferWand = true, Refuse = true })
		waited += 5
		if a and a.kind == "OfferWand" then wand = D.wands[a.arg] elseif a then
			speak(s, Cast.bark("ambrose_refused", c.vars, "Oh, I'll wait. I've nowhere to be until about Thursday."), "warm", "laugh")
		end
	end
	if not wand then -- he helps himself, very politely, to the worst thing on the stool
		for _, w in D.wands do if not wand or w.grade < wand.grade then wand = w end end
	end
	if not wand then
		wand = WandMath.make({ id = Economy.wandId(), wood = "twig", core = "none", rune = "none", pattern = "twig", scores = { carve = 0.2, core = 0.2, bind = 0.2, flick = 0.2 }, maker = "nobody in particular", roll = 0.1 })
		Economy.addWand(wand)
	end
	local player = a and a.player or Players.list()[1]
	s.stage, s.wandId = "testing", wand.id
	open(s)
	show(s)
	e.actor:SetAttribute("Admire", 0.8) -- Film.LOOK of a wand of the second kind, as below
	Actor.anim(e.actor, "take")
	task.wait(GRAB)
	e.actor:SetAttribute("Holding", Items.wandModel(wand))
	local first = table.clone(wand) -- his coughs, whatever is in it: that is the story, and it is the first wand anybody sees tried
	first.core, first.rarity = "none", 2
	Customers.given:Fire(player, e.actor, first, 1)
	local clock = Wonder.clock(first)
	task.wait(clock.look)
	e.actor:SetAttribute("Wind", clock.wind)
	e.actor:SetAttribute("Hold", clock.hold)
	Actor.anim(e.actor, "swish")
	task.wait(clock.snap - clock.look - 0.12)
	Net.all("Sound", "flick", e.actor.Position)
	task.wait(0.12)
	Net.all("FX", "soot", e.actor.CFrame * CFrame.new(0.5, 4, -2.6), { small = true })
	Net.all("Sound", "wand_pop", e.actor.Position)
	task.wait(1.6)
	if not Cast.scene("ambrose_buys", { ambrose = e.actor }) then
		Cast.say("ambrose", Cast.bark("ambrose_test", {}, "Marvellous! It does absolutely nothing, and then a small cough. I'll treasure it."), { mood = "jolly", anim = "laugh" })
		Cast.say("ambrose", Cast.bark("ambrose_pays", {}, "Nine coins. No, ten. Don't argue, I'm haggling."), { mood = "warm" })
	end
	local price = 10
	firstPay(e, price)
	Economy.removeWand(wand.id)
	wand.history ..= ". Sold to Ambrose Wick on day 1"
	Cast.flag("firstWand", wand)
	Economy.coins(price)
	Economy.day.sold += 1
	D.flags.sold = (D.flags.sold or 0) + 1
	Economy.day.happySum += 1
	Economy.day.happyN += 1
	Economy.day.happiest, Economy.day.happiestV = { name = "Ambrose Wick", text = "It coughed at me!" }, 0.9
	Economy.stat(player, "sold", 1)
	Economy.stat(player, "coins", price)
	Economy.record({ day = D.day, name = "Ambrose Wick", wand = wand.name, tier = wand.tier, price = price, outcome = "sold", truth = "honest" })
	Cast.toast("sold", { wand = wand.name, coins = price, name = "Ambrose Wick" }, "Sold {wand} for {coins}", "good", "coin")
	Patterns.check()
	State.patch({ tut = "sold" })
	task.wait(1.5)
	Cast.actors.ambrose = nil
	leave(e, 6)
	cur = nil
	State.patch({ customer = State.NIL })
end
-- ── the day ────────────────────────────────────────────────────────────────────────────────────────────────
function Customers.runDay()
	local todo = table.clone(Customers.today)
	Players.autoEquip() -- everybody starts the day with a wand in the hand, if there is one
	Economy.day.customers = #todo
	line = {}
	local running = true
	Line.release()
	Line.run({ list = function() return line end, arrived = arrived, suits = suits, face = face, alive = function() return running end })
	local function fillLine()
		while #line < 4 and #todo > 0 do
			local nextCase = todo[1]
			-- Hollow does not queue. He comes when everybody else has gone.
			if nextCase.special == "hollow" and #line > 0 then break end
			local comes = table.remove(todo, 1)
			if comes.collect then pcall(DayCoach.fetch, comes, line) end
			local e = soon[comes]
			soon[comes] = nil
			if e then e.goal, e.at = nil, nil end -- where he waited was not the counter
			table.insert(line, if e and e.actor.Parent then e else enter(comes))
			if comes.from then DayCoach.watch(line[#line]) end
			shuffleUp()
			task.wait(0.8 + rng() * 1.2)
		end
	end
	task.spawn(function() -- two who wait turn to one another and pass the time of day
		while running do
			task.wait(7 + own() * 9)
			local i = 2 + math.floor(own() * math.max(0, #line - 2))
			local a, b = line[i], line[i + 1]
			if not (running and a and b and arrived(a) and arrived(b) and a.case.special == nil and b.case.special == nil and a.actor.Parent and b.actor.Parent) or os.clock() - said < 6 then continue end
			local ga, gb = a.goal, b.goal
			a.busy, b.busy = true, true
			local ab = b.actor.Position - a.actor.Position
			local function half(e, to) return ((e.goal or e.actor.CFrame).LookVector * FLAT).Unit * 0.55 + (to * FLAT).Unit end -- towards one another, one shoulder still to the counter
			task.spawn(face, a, half(a, ab))
			task.wait(0.35 + own() * 0.4)
			task.spawn(face, b, half(b, -ab))
			task.wait(0.7)
			if a.goal == ga and b.goal == gb and running then
				said = os.clock()
				local text = behind(a)
				Actor.anim(a.actor, "talk")
				Cast.say(a.case.name, text, { actor = a.actor, wait = false })
				task.wait(math.clamp(Cast.seconds(text) * 0.55, 1.4, 3.4))
				if b.goal == gb and b.actor.Parent then Actor.anim(b.actor, ({ "nod", "laugh", "shake", "nod" })[math.ceil(own() * 4)] or "nod") end
				task.wait(2 + own() * 2)
			end
			for _, p in { { a, ga }, { b, gb } } do
				local e = p[1]
				e.busy = nil
				if e.goal == p[2] and e.actor.Parent and not e.gone and line[1] ~= e then
					Actor.anim(e.actor, "idle")
					task.spawn(face, e, p[2].LookVector)
				end
			end
		end
	end)
	task.spawn(function() -- the ones who wait shuffle, sigh and look about
		while running do
			task.wait(1)
			for i = 2, #line do
				local e = line[i]
				if e and not e.met and arrived(e) and not e.busy then task.spawn(greet, e) end
				if e and arrived(e) and not e.busy and os.clock() > e.fidget and e.actor.Parent then
					e.fidget = os.clock() + 7 + rng() * 12
					local l = if Cast.indoors() then FIDGET else FIDGET_OUT
					Actor.anim(e.actor, l[math.max(1, math.ceil(rng() * #l))])
					if #line == 2 and e.case.special == nil and os.clock() - said > 9 and rng() < 0.3 then -- somebody back there has an opinion
						said = os.clock()
						Cast.say(e.case.name, behind(e), { actor = e.actor, wait = false })
					end
					task.delay(2.2, function() if e.actor.Parent and arrived(e) and not e.busy and line[1] ~= e then Actor.anim(e.actor, "idle") end end)
				end
			end
		end
	end)
	local filling = false
	local function refill()
		if filling then return end
		filling = true
		task.spawn(function()
			local ok, err = pcall(fillLine)
			filling = false
			if not ok then warn("[Customers] queue: " .. tostring(err)) end
		end)
	end
	refill()
	local served = 0
	while true do
		local v = Customers.visit
		if v and served >= v.after then
			Customers.visit = nil
			local t = 0
			while filling and t < 6 do t += task.wait(0.1) end
			local ok, err = pcall(function() require("./Visitors").run(v.id, { line = line, late = late() }) end)
			if not ok then warn("[Customers] visitor: " .. tostring(err)) end
			State.patch({ customer = State.NIL })
			shuffleUp()
		end
		State.patch({ customersLeft = #todo + math.max(0, #line - 1) })
		local t = 0
		while #line == 0 and (#todo > 0 or filling) and t < 20 do
			t += task.wait(0.1)
			refill()
		end
		local e = line[1]
		if not e then break end
		shuffleUp()
		-- nothing left, and the bench is for mornings: that is not a wait, that is a triumph. The shop shuts early
		local kept = false
		for _, q in line do kept = kept or q.picked ~= nil end
		if served > 0 and #Line.free() == 0 and kept and not e.picked and not Crafting.busy() and e.case.special == nil then -- nothing left for him, but somebody behind him has his already
			empty(e)
			task.wait(1.6)
			table.remove(line, 1)
			leave(e)
			shuffleUp()
			served += 1
			continue
		end
		if served > 0 and #Line.free() == 0 and not e.picked and not Crafting.busy() and e.case.special == nil then
			local t0 = 0
			while filling and t0 < 6 do t0 += task.wait(0.1) end
			Economy.day.customers = served
			Net.all("Sound", "reveal_good")
			Cast.toast("sold_out_day", {}, "SOLD OUT! Every last one.", "good", "star")
			empty(e, true)
			task.wait(3)
			-- THE LAST DAY COMES ALL THE SAME (31 Dec): the Inspector stood at the end of this list and was sent home with it, whenever we had sold out before his turn; then nothing ever ended, day after day
			local last = nil
			for _, q in todo do if q.special == "hollow" then last = q end end
			todo = {}
			for _, q in line do leave(q) end
			line = {}
			if not last then break end
			table.insert(todo, last)
			refill()
			continue
		end
		local ok, err = pcall(if e.case.special == "ambrose" then serveAmbrose else serve, e)
		if not ok then -- never let one bad customer end the day
			warn("[Customers] " .. tostring(err))
			cur = nil
			State.patch({ customer = State.NIL })
			if not e.gone then leave(e) end
		end
		local k = table.find(line, e)
		if k then table.remove(line, k) end
		served += 1
		shuffleUp()
		refill()
		task.wait(if e.case.quick then 0.2 else 1.2)
	end
	running = false
	Line.release()
	State.patch({ customersLeft = 0 })
end
-- everybody out (used when the day is cut short)
function Customers.clear()
	for _, e in line do leave(e, 12) end
	for _, e in soon do leave(e, 12) end
	table.clear(soon)
	line = {}
	cur = nil
	State.patch({ customer = State.NIL, customersLeft = 0 })
end
function Customers.queue() return line end
function Customers.hurry(): boolean return cur ~= nil and cur.case.quick == true end
function Customers.current(): any return cur end -- tests and other server modules only
function Customers.plan(cases: { any })
	Customers.today = cases
	State.patch({ customersLeft = #cases })
end
local function inbox(kind: string, validate: ((any) -> boolean)?)
	Net.on(kind, function(player, arg)
		Players.touch(player)
		local s = cur
		if not s or not Players.info(player) or D.phase ~= "Day" or #s.inbox >= 6 then return end
		if validate and not validate(arg) then return end
		table.insert(s.inbox, { kind = kind, player = player, arg = arg })
	end)
end
local function isString(a) return type(a) == "string" and #a < 64 end
Customers.manCame = function(_here: boolean) end -- Game: the prompt at the letter
function Customers.tear(player: Player): boolean -- the forged order, torn up before the eyes of the man who came for it
	local s = cur
	if not s or not s.case.forged or s.stage ~= "talking" or D.flags.forged ~= "here" then return false end
	D.flags.forged = "torn"
	State.patch({ flags = D.flags })
	table.insert(s.inbox, 1, { kind = "Refuse", player = player })
	return true
end
function Customers.start()
	DayToss.start()
	Wonder.start(Customers)
	inbox("Ask", isString)
	Net.on("OfferWand", function(player, id) -- a tap on the person sends this
		Players.touch(player)
		if id == nil or isString(id) then Customers.give(player, id) end
	end)
	inbox("Refuse")
end
return Customers
