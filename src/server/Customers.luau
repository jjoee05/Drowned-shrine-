--!nonstrict
-- The queue and the counter: one customer at a time, every tool, private clues, the test flick, haggling, refusing, the guards. Owner: core.
-- Customers.plan(cases) → today's people · Customers.runDay() yields until the last one has gone · Customers.setSpecial("ambrose"|"order"|"hollow", case)
-- One coroutine serves; remotes only drop actions into its inbox, so nothing can happen twice or at the wrong moment.
local Shared = game:GetService("ReplicatedStorage").Shared
local HttpService = game:GetService("HttpService")
local Net = require(Shared.Net)
local Actor = require(Shared.Actor)
local Items = require(Shared.Items)
local Balance = require(Shared.Balance)
local WandMath = require(Shared.WandMath)
local Clues = require(Shared.Story.Clues)

local Wrong = require(Shared.Story.Wrong)
local Util = require(Shared.Story.Util)
local State = require("./State")
local Players = require("./Players")
local Economy = require("./Economy")
local Crafting = require("./Crafting")
local Patterns = require("./Patterns")
local Cast = require("./Cast")
local Customers = {}
local D = State.data
local rng = Cast.rng
local FLAT = Vector3.new(1, 0, 1)
Customers.today = {} :: { any } -- cases
Customers.outcome = nil :: string? -- how the last special customer ended
local line: { any } = {} -- entries: [1] is at the counter
local cur = nil :: any -- the session at the counter
-- ── walking people ─────────────────────────────────────────────────────────────────────────────────────────
-- each entry has one mover thread; changing entry.goal at any time makes it walk there instead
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
		for _, target in Cast.path(goal.Position, a.Position) do
			while a.Parent and e.goal == goal do
				local d = (target - a.Position) * FLAT
				if d.Magnitude < 0.25 then break end
				local dt = task.wait(0.06)
				local step = math.min(d.Magnitude, e.speed * dt)
				local pos = a.Position + d.Unit * step
				pos = Vector3.new(pos.X, a.Position.Y + (target.Y - a.Position.Y) * math.min(1, step / d.Magnitude), pos.Z)
				local look = (a.CFrame.LookVector * FLAT):Lerp(d.Unit, math.min(1, dt * 8))
				if look.Magnitude < 0.05 then look = d.Unit end
				Actor.move(a, CFrame.lookAt(pos, pos + look), e.speed)
			end
			if not a.Parent or e.goal ~= goal then break end
		end
		if a.Parent and e.goal == goal then
			local from = a.CFrame.Rotation
			for i = 1, 5 do
				if not a.Parent then break end
				Actor.move(a, CFrame.new(goal.Position) * from:Lerp(goal.Rotation, i / 5), 0)
				task.wait(0.05)
			end
			if a.Parent then Actor.anim(a, "idle") end
			e.at = goal
		end
	end
	if e.actor.Parent then e.actor:Destroy() end
end
local function enter(case)
	local start = Cast.spot("QueueStart")
	local look = case.look
	local actor
	if case.special == "hollow" then
		start = Cast.spot("HollowEnter")
		actor = Cast.actors.hollow
		if actor and actor.Parent then Cast.actors.hollow = nil else actor = Actor.spawn("hollow", start, { Who = "hollow" }, nil, "hollow") end
	elseif case.special == "ambrose" then
		actor = Cast.spawn("ambrose", start)
	else
		actor = Actor.spawn("customer", start, { Look = look, Tells = table.concat(case.tells, ","), Who = "customer" }, nil, "Customer")
	end
	Cast.watch(actor)
	local e = { case = case, actor = actor, goal = nil, at = nil, speed = (if case.special == "hollow" then 5 else 6.2 + rng() * 2), fidget = os.clock() + 6 + rng() * 10 }
	task.spawn(mover, e)
	return e
end
local function leave(e, speed: number?, spot: string?)
	e.gone = true
	e.speed = speed or e.speed
	e.actor:SetAttribute("LookAt", nil)
	e.goal = Cast.spot(spot or (if rng() < 0.5 then "QueueEnd" else "QueueStart"))
end
local SPOTS = { "Customer", "Queue1", "Queue2", "Queue3" }
local function shuffleUp()
	for i, e in line do
		local want = SPOTS[i]
		if want and e.spot ~= want then
			e.spot = want
			local cf = Cast.spot(want)
			local delay = (i - 1) * 0.5 + rng() * 0.6
			task.delay(delay, function() if not e.gone and e.spot == want then e.goal = cf end end) -- one after the other, like people
		end
	end
end
local function arrived(e): boolean return e.spot ~= nil and e.at ~= nil and e.at == e.goal end
local FIDGET = { "think", "nervous", "nod", "shake", "idle" }
-- ── what everybody may see ─────────────────────────────────────────────────────────────────────────────────
local function view(s)
	local c = s.case
	local qs = {}
	for i, q in c.questions do qs[i] = { id = q.id, text = q.text, asked = s.answers[q.id] ~= nil } end
	return {
		id = c.id, name = c.name, look = if type(c.look) == "table" then HttpService:JSONEncode(c.look) else "", want = c.want.text, wantLine = c.wantLine, greeting = c.greeting, budget = c.budget, story = c.special ~= nil, special = c.special,
		stage = s.stage, questions = qs, answers = s.answers, tools = if c.special == "ambrose" then {} else Items.toolsFor(D.stage), used = s.used, again = s.again, papers = s.papers, clues = s.clues, offer = s.haggle and s.haggle.offer, wandId = s.wandId,
		haggle = s.haggle and { offer = s.haggle.offer, ask = s.haggle.ask, patience = s.haggle.patience, beat = s.haggle.beat, max = 3, mood = s.haggle.mood } or nil,
		patience = math.floor(math.max(0, s.patience) * 50 + 0.5) / 50, tested = s.tested, actor = nil, minGrade = c.want.minGrade, wish = c.wish,
	}
end
local function show(s)
	s.shownPatience = s.patience
	State.patch({ customer = view(s) })
end
local function speak(s, text: string, mood: string?, anim: string?)
	if text == "" then return end
	Cast.say(if s.case.special == "hollow" then "hollow" else s.case.name, text, { actor = s.e.actor, mood = mood, anim = anim, wait = false })
	s.lastText = text
end
local function annoy(s, n: number) s.patience -= n / (1 + Economy.effect("patience")) end
-- a clue is found. Private ones go to one player only (they have to say it aloud); alone, nothing is private.
local function find(s, clue, finder)
	if s.found[clue.id] then return end
	s.found[clue.id] = true
	local l = Players.list()
	if #l == 0 then return end
	local private = clue.private and #l > 1
	if not finder or not Players.info(finder) then finder = l[math.max(1, math.ceil(rng() * #l))] end
	local v = { id = clue.id, channel = clue.channel, text = clue.text, private = private, finder = finder.DisplayName }
	Economy.stat(finder, "clues", 1)
	Net.fire(finder, "Clue", v)
	if not private then
		table.insert(s.clues, v)
		show(s)
	end
end
local function clueOf(s, channel) for _, c in s.case.clues do if c.channel == channel then return c end end return nil end
-- ── actions ────────────────────────────────────────────────────────────────────────────────────────────────
local TOOLFX = { lens = "sparkle", candle = "fire", bell = "bell" }
-- what the silver bell sounds like beside this customer: { seconds, pitch, volume } per note. nil = one clean note
local NOTES = {
	bell_ice = { { { 1.0, 0.82, 0.45 } }, { { 0, 0.95, 1 } } }, bell_dumb = { {}, { { 0, 0.55, 0.3 } } }, bell_twice = { { { 0, 1, 1 }, { 1.05, 0.84, 0.45 } }, { { 0, 1, 1 }, { 0.55, 1, 1 } } },
	bell_sour = { { { 0, 0.71, 1 }, { 0.02, 0.755, 0.9 } }, { { 0, 1, 1 }, { 0.9, 0.71, 0.4 } } },
}
local function ringBell(clue, at)
	local set = clue and NOTES[clue.id]
	for _, n in if set then set[if clue.truth then 1 else 2] else { { 0, 1, 1 } } do
		task.delay(n[1], function() Net.all("Sound", "bell_silver", at, { pitch = n[2], volume = n[3] }) end)
	end
end
local function ask(s, a)
	local q = nil
	for _, x in s.case.questions do if x.id == a.arg then q = x end end
	if not q or s.answers[q.id] then return end
	Economy.stat(a.player, "questions", 1)
	s.answers[q.id] = q.answer
	annoy(s, 0.07)
	speak(s, q.answer, nil, "talk")
	show(s)
	task.wait(math.min(1.4, 0.4 + #q.answer * 0.012))
	for _, c in s.case.clues do
		if c.channel == "talk" and c.question == q.id then find(s, c, if c.private then nil else a.player) end
	end
end
local function useTool(s, a)
	local t = Items.tool[a.arg]
	if not t or s.used[t.id] or s.case.special == "ambrose" or not table.find(Items.toolsFor(D.stage), t.id) then return end
	-- somebody who has practised passes the first time (CaseGen cheats): the thing can be used once more
	local cheat = s.case.cheats and s.case.cheats[t.id]
	local fooled = cheat ~= nil and not s.again[t.id]
	if fooled then s.again[t.id] = true else
		s.used[t.id] = true
		s.again[t.id] = nil
	end
	if not (t.id == "papers" and Economy.effect("loupe") > 0) then annoy(s, t.patience) end
	local actor = s.e.actor
	local head = actor.Position + Vector3.new(0, 5, 0)
	local clue = if fooled then nil else clueOf(s, t.id)
	if t.id == "bell" then ringBell(clue, head) else Net.all("Sound", if t.id == "papers" or t.id == "records" then "paper" else t.id, head) end
	-- the thing in the player's hand acts out the result (client/UI/Readings)
	if TOOLFX[t.id] then Net.all("FX", TOOLFX[t.id], CFrame.new(head), { tool = t.id, id = clue and clue.id, failed = clue ~= nil and clue.truth == true }) end
	if t.id == "papers" then
		Actor.anim(actor, "offer")
		s.papers = s.case.papers
		speak(s, Cast.bark("papers", s.case.vars, "Papers? Here. They were ironed."), nil, "offer")
	elseif t.id == "candle" or t.id == "lens" or t.id == "bell" then
		Actor.anim(actor, if rng() < 0.5 then "nervous" else "think")
	end
	show(s)
	task.wait(if t.id == "papers" then 1.2 else 1)
	if fooled then find(s, { id = "cheat_" .. t.id, channel = t.id, text = cheat, private = false }, a.player)
	elseif clue then
		if clue.tells and actor.Parent then
			table.insert(s.case.tells, clue.tells)
			actor:SetAttribute("Tells", table.concat(s.case.tells, ","))
		end
		find(s, clue, a.player)
	elseif t.id ~= "papers" or #Players.list() > 0 then
		local clean = Clues.clean[t.id]
		if Players.info(a.player) then Net.fire(a.player, "Toast", { text = if clean and #clean > 0 then Util.pick(rng, clean) else "Nothing out of the ordinary.", tone = "info", icon = "clue" }) end
	end
end
local function recap(s, outcome: string)
	local whys = {}
	for _, c in s.case.clues do table.insert(whys, { text = c.text, why = c.why, found = s.found[c.id] == true, channel = c.channel }) end
	table.insert(Economy.day.recaps, { name = s.case.name, truth = if s.case.guilty then "hushed" else "honest", outcome = outcome, clues = whys })
end
local function history(s, outcome, wand, price)
	local truth = if s.case.guilty then "hushed" else "honest"
	Economy.record({ day = D.day, name = s.case.name, look = s.case.look, wand = wand and wand.name, tier = wand and wand.tier, price = price, outcome = outcome, truth = if outcome == "arrested" or outcome == "accused" then truth else nil }, truth)
	recap(s, outcome)
end
local function sell(s, wand, price, m, player)
	local c = s.case
	Economy.removeWand(wand.id)
	wand.history ..= `. Sold to {c.name} on day {D.day}`
	Economy.coins(price)
	local L = Economy.day
	L.sold += 1
	D.flags.sold = (D.flags.sold or 0) + 1
	Economy.stat(player, "sold", 1)
	Economy.stat(player, "coins", price)
	history(s, "sold", wand, price)
	local at = CFrame.new(s.e.actor.Position + Vector3.new(0, 3.5, 0))
	Net.all("FX", "coin", at, { n = math.clamp(price // 8, 3, 24) })
	Net.all("Sound", "coin", at.Position)
	Cast.toast("sold", { wand = wand.name, coins = price, name = c.name }, "Sold {wand} for {coins}", "good", "coin")
	local thanks = Util.fill(Util.pick(rng, c.want.thanks or { "Lovely. Thank you." }), c.vars)
	speak(s, thanks, "jolly", "bow")
	if c.guilty then
		L.missed += 1
		L.hushed += 1
		D.flags.missed = (D.flags.missed or 0) + 1
		local kind, days = Balance.consequence(rng(), D.stage)
		table.insert(D.flags.grudges, { kind = kind, day = D.day + days, wand = wand, name = c.name })
		D.flags.darkWands = D.flags.darkWands or {}
		table.insert(D.flags.darkWands, 1, wand)
		while #D.flags.darkWands > 6 do table.remove(D.flags.darkWands) end
	else
		local happy = math.clamp(m * 0.75 + (if price <= c.budget then 0.25 else 0.05), 0, 1)
		L.happySum += happy
		L.happyN += 1
		if not L.happiest or happy > (L.happiestV or 0) then L.happiest, L.happiestV = { name = c.name, text = thanks }, happy end
		Economy.rep(if m > 0.8 then Balance.rep.great else Balance.rep.sold)
	end
	State.patch({ flags = D.flags })
	Patterns.check()
end
-- the test flick. returns match, and whether they still want it
local function test(s, wand, player): number
	local c, actor = s.case, s.e.actor
	s.stage, s.wandId = "testing", wand.id
	s.tested[wand.id] = true
	show(s)
	Actor.anim(actor, "take")
	actor:SetAttribute("Holding", Items.wandModel(wand))
	task.wait(1.1)
	Actor.anim(actor, "flick")
	Net.all("Sound", "flick", actor.Position)
	task.wait(0.55)
	local m, reasons = WandMath.match(wand, c.want)
	if c.want.minGrade and wand.grade < c.want.minGrade then m = math.max(0, m - 0.22) end
	local tip = actor.CFrame * CFrame.new(1.2, 4.4, -1.6)
	local clue = clueOf(s, "wandtest")
	if clue then task.delay(0.9, function() if cur == s then find(s, clue, if clue.private then nil else player) end end) end
	if m < 0.3 then
		local ok, w = pcall(Wrong.pick, rng, wand, 1 - m / 0.3)
		if not ok or not w then w = { text = "Something has gone wrong with the ceiling.", say = "I'd like a different one.", fx = "soot", sound = "wand_pop", size = 1 } end
		Net.all("FX", w.fx or "soot", tip, { size = w.size, color = Items.materials[wand.core].color, wrong = w.id })
		Net.all("Sound", w.sound or "wand_pop", tip.Position)
		Actor.anim(actor, "hurt")
		Net.all("Toast", { text = Util.fill(w.text, c.vars), tone = "bad", icon = "wand" })
		task.wait(1.6)
		speak(s, Util.fill(w.say or "", c.vars), "worried", "shake")
		Economy.stat(player, "mismatch", 1)
	else
		Net.all("FX", "cast", tip, { color = Items.materials[wand.core].color, m = m, small = true })
		Net.all("Sound", "wand_good", tip.Position, { pitch = 0.85 + 0.3 * m })
		Actor.anim(actor, if m > 0.7 then "laugh" else "nod")
		speak(s, Cast.bark(if m > 0.7 then "test_good" else "test_ok", c.vars, if m > 0.7 then "Oh. Oh, that's the one." else "It'll do. It very nearly likes me."), if m > 0.7 then "jolly" else nil, if m > 0.7 then "laugh" else "nod")
		task.wait(1.4)
	end
	s.reasons = reasons
	return m
end
-- ── the guards ─────────────────────────────────────────────────────────────────────────────────────────────
local function guards(s, player)
	local c, actor, L = s.case, s.e.actor, Economy.day
	s.stage = "leaving"
	show(s)
	Net.all("Sound", "whistle", actor.Position)
	Cast.toast("guards", { player = player and player.DisplayName or "Somebody", name = c.name }, "{player} has rung for Constable Brack.", "info", "guard")
	local brack = Cast.spawn("brack", Cast.spot("BrackSpot"))
	local spot = Cast.spot("Customer") * CFrame.new(3, 0, 1)
	local there = false
	task.spawn(function()
		Actor.walk(brack, Cast.path(spot.Position, brack.Position), 15, spot)
		there = true
	end)
	local t = 0
	while not there and t < 7 do t += task.wait(0.1) end
	if c.guilty then
		L.caught += 1
		L.hushed += 1
		D.flags.caught = (D.flags.caught or 0) + 1
		Economy.stat(player, "guardsRight", 1)
		Actor.anim(actor, "angry")
		actor:SetAttribute("Hushed", true)
		actor:SetAttribute("Mood", "cold")
		Net.all("Cutscene", "Hushed", { actor = actor, seconds = 3.5, name = c.name })
		Net.all("FX", "shadowBurst", CFrame.new(actor.Position + Vector3.new(0, 3, 0)), {})
		Net.all("Sound", "hushed_reveal", actor.Position)
		task.wait(1.6)
		speak(s, Cast.bark("hushed_caught", c.vars, "He already knows your name."), "cold", "angry")
		task.wait(2.4)
		local bounty = Balance.bounty(D.stage)
		L.bounty += bounty
		Economy.coins(bounty, "bounty")
		Economy.rep(Balance.rep.caught)
		Cast.say("brack", Cast.bark("brack_right", { coins = bounty, name = c.name }, "Got one! {coins} coins from the Watch, and a biscuit if I find it."), { mood = "jolly", wait = true })
		Cast.toast("bounty", { coins = bounty }, "Bounty: {coins}", "good", "guard")
		history(s, "arrested")
		Patterns.check()
		s.e.speed = 7
		leave(s.e, 7, "BrackSpot")
		Cast.leave("brack")
	else
		L.accused += 1
		D.flags.accused = (D.flags.accused or 0) + 1
		Economy.stat(player, "guardsWrong", 1)
		Actor.anim(actor, "nervous")
		speak(s, Cast.bark("arrested_innocent", c.vars, "Me? I've only come about a wand! I've got a pie in the oven!"), "frightened", "nervous")
		task.wait(2)
		-- marched to the door, a short misunderstanding, marched back
		local door = Cast.spot(if Cast.indoors() then "Door" else "Queue2")
		s.e.goal = CFrame.new(door.Position) * CFrame.Angles(0, math.pi, 0)
		task.wait(3.5)
		s.e.goal = Cast.spot("Customer")
		task.wait(3.5)
		local kind = nil
		local played = Cast.scene("apology", { customer = actor, them = actor, brack = brack }, c.vars)
		if played then kind = played[#played] else
			Cast.say("brack", Cast.bark("brack_wrong", { name = c.name }, "{name} is exactly who they say they are. I have met the aunt."), { mood = "dry" })
			kind = Cast.ask(nil, { speaker = c.name, actor = actor, mood = "angry", auto = 20, text = "Well?", choices = {
				{ id = "sorry", text = "We are very, very sorry." }, { id = "pay", text = `Please take {Customers.pardon()} coins.` }, { id = "blame", text = "The constable has a nose for these things. It was wrong." },
			} })
		end
		local loss = Balance.rep.accused
		if Economy.effect("forgive") > 0 and not Economy.forgave then
			Economy.forgave = true
			loss *= 0.3
			Cast.toast("drill", {}, "Brack writes it up as a drill.", "info", "guard")
		end
		if kind == "pay" then
			Economy.coins(-math.min(D.coins, Customers.pardon()))
			loss *= 0.35
		elseif kind ~= "blame" then
			loss -= Balance.rep.apologised * 1.5
		end
		Economy.rep(math.min(-0.5, loss))
		speak(s, Cast.bark(if kind == "pay" then "apology_paid" else "apology_over", c.vars, if kind == "pay" then "Hm. That does buy a new pie." else "I shall be buying my wands from a stall. A different stall."), "angry", "shake")
		history(s, "accused")
		leave(s.e, 8)
		Cast.leave("brack")
	end
end
function Customers.pardon(): number return math.max(3, math.floor(Balance.stage[D.stage].budget * 0.4)) end
-- ── haggling. returns "sold" | "storm" | "refuse" | "guards" ───────────────────────────────────────────────
local HAGGLE_LINES = {
	open = "I can manage {offer}.", hold = "You drive a hard bargain. {offer}, then.", lower = "Now that is civil. {offer}.", charmed = "Oh, go on. {offer}, and I'm robbing myself.",
	uncharmed = "Don't you eyelash me. Still {offer}.", storm = "I have never been so insulted by a stick. Good day.", accept = "Done.",
}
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
local HAGGLE = { HaggleMove = true, Refuse = true, CallGuards = true }
local function haggle(s, wand, m, player): (string, number, any)
	local c = s.case
	local offer, ask = Balance.offer(wand, m, c.budget, D.rep, Economy.effect("offer") + (if c.wish and c.wish == wand.pattern then Balance.fan[Items.pattern[c.wish].row] else 0), c.takenMul)
	do -- no haggling (Jamie, 28 Dec: too many concepts): they name a fair price and pay it
		speak(s, Cast.bark("haggle_open", { offer = offer, first = c.first }, `{offer} coins. Done.`), nil, "take")
		task.wait(1)
		return "sold", offer, player
	end
	local h = { offer = offer, ask = ask, patience = math.min(1, 0.55 + 0.35 * m + Economy.effect("haggle") * 0.4), beat = 1, mood = "open" }
	s.haggle, s.stage = h, "haggling"
	local function push(line)
		h.mood = line
		local text = Cast.bark("haggle_" .. line, { offer = h.offer, first = c.first }, HAGGLE_LINES[line])
		speak(s, text, nil, if line == "storm" then "angry" elseif line == "charmed" then "laugh" else "think")
		Net.all("Haggle", { offer = h.offer, ask = h.ask, patience = math.max(0, h.patience), beat = h.beat, max = 3, mood = line, line = text, wandId = wand.id })
		show(s)
	end
	push("open")
	local result, by = "sold", player
	while h.beat <= 3 do
		local a = nextAction(s, Balance.time.haggleBeat, HAGGLE)
		if not a then break end -- nobody answers: they take the wand at their own price
		if a.kind == "Refuse" then result, by = "refuse", a.player break elseif a.kind == "CallGuards" then result, by = "guards", a.player break end
		local r = Balance.haggle(h, a.arg, rng(), D.rep, Economy.effect("haggle"))
		if a.arg == "charm" then Economy.stat(a.player, "charm", 1) end
		if r == "hold" or r == "charmed" then Economy.stat(a.player, "haggled", 1) end
		if r == "accept" then break end
		if r == "storm" then
			push("storm")
			result = "storm"
			break
		end
		h.beat += 1
		push(r)
	end
	if result == "sold" then
		h.mood = "accept"
		task.wait(0.6)
	end
	Net.all("Haggle", nil)
	return result, h.offer, by
end
-- ── one customer, from hello to goodbye ────────────────────────────────────────────────────────────────────
local TALK = { Ask = true, UseTool = true, OfferWand = true, Refuse = true, CallGuards = true }
local function goal(s)
	local v = { first = s.case.first }
	if next(D.wands) == nil then
		Cast.goal("no_stock", v, "Nothing left to sell. Make a wand while they wait!")
	elseif D.day == 1 and next(s.answers) == nil then
		Cast.goal("tut_ask", v, "Ask {first} a question or two")
	elseif D.day == 1 then
		Cast.goal("tut_offer", v, "Offer {first} the wand that suits the job")
	else
		Cast.goal(if D.stage == 1 then "day" else "day_hushed", v, if D.stage == 1 then "Serve the queue" else "Serve the queue. Odd is allowed. One failed test is not")
	end
end
local function serve(e)
	local c = e.case
	local s = { case = c, e = e, stage = "arriving", answers = {}, used = {}, again = {}, clues = {}, found = {}, tested = {}, patience = 1, inbox = {}, touched = false, papers = nil, haggle = nil, wandId = nil }
	cur = s
	show(s)
	local t = 0
	while not arrived(e) and t < 24 do t += task.wait(0.1) end
	if not arrived(e) then -- stuck somewhere: put them where they should be
		local cf = Cast.spot("Customer")
		e.goal, e.at = cf, cf
		Actor.move(e.actor, cf, 0)
	end
	s.stage = "talking"
	Net.all("Sound", "door_bell", e.actor.Position)
	speak(s, c.greeting, nil, if c.special == "hollow" then "bow" else "wave")
	show(s)
	local start = os.clock()
	task.delay(math.min(4, Cast.seconds(c.greeting)), function() if cur == s and s.stage == "talking" and s.lastText == c.greeting then speak(s, c.wantLine, nil, "point") end end)
	-- things one notices without doing anything
	local notice = {}
	for _, cl in c.clues do if cl.channel == "look" then table.insert(notice, { at = 1.5 + rng() * 2, fn = function() find(s, cl, nil) end }) end end
	if c.flinch then table.insert(notice, { at = 6 + rng() * 6, fn = function() if s.stage == "talking" then speak(s, c.flinch, nil, "nervous") end end }) end -- where they would rather you did not look
	if c.catHiss then
		table.insert(notice, { at = 2, fn = function()
			Net.all("Sound", "cat_hiss", e.actor.Position)
			find(s, { id = "cat", channel = "look", text = Cast.bark("cat_hiss", c.vars, "The cat has gone flat and hissed. He did that to a hat once, too."), private = false }, nil)
		end })
	end
	local span = Balance.time.patience * (1 + Economy.effect("patience")) * (if D.flags.cursed == D.day then (if D.flags.curseSoft then 0.85 else 0.7) else 1)
	s.tick = function(dt)
		if s.stage == "talking" then
			local slow = if Crafting.busy() then 0.45 else 1
			s.patience -= dt / span * slow
			if math.abs(s.patience - (s.shownPatience or 1)) > 0.04 then show(s) end
		end
		local now = os.clock() - start
		for i = #notice, 1, -1 do
			if now >= notice[i].at then
				local n = table.remove(notice, i)
				n.fn()
			end
		end
	end
	local outcome = nil
	while not outcome do
		goal(s)
		s.stage = "talking"
		local a = nextAction(s, 1, TALK)
		if s.patience <= 0 then
			outcome = "left"
			break
		end
		if a then
			s.touched = true
			if a.kind == "Ask" then ask(s, a)
			elseif a.kind == "UseTool" then useTool(s, a)
			elseif a.kind == "Refuse" then outcome = "refused"
				s.by = a.player
			elseif a.kind == "CallGuards" then outcome = "guards"
				s.by = a.player
			elseif a.kind == "OfferWand" then
				local wand = D.wands[a.arg]
				if wand and not s.tested[wand.id] then
					local m = test(s, wand, a.player)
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
						local r, price, by = haggle(s, wand, m, a.player)
						s.haggle = nil
						if r == "sold" then
							if D.wands[wand.id] then
								if c.special == "hollow" then D.flags.hollowWand = wand end
								sell(s, wand, price, m, by)
								outcome = "sold"
							end
						elseif r == "storm" then
							outcome = "storm"
						elseif r == "refuse" then
							outcome = "refused"
							s.by = by
						else
							outcome = "guards"
							s.by = by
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
	e.actor:SetAttribute("Holding", if outcome == "sold" and s.wandId then e.actor:GetAttribute("Holding") else nil)
	s.haggle = nil
	show(s)
	if c.special == "hollow" then
		Customers.outcome = if outcome == "sold" then "sold" else "refused"
		Customers.hollowActor = e.actor -- stays where he is: Game takes it from here
		history(s, if outcome == "guards" then "refused" else outcome)
	elseif outcome == "guards" then
		guards(s, s.by)
	elseif outcome == "refused" then
		Economy.day.refused += 1
		Economy.stat(s.by, "refused", 1)
		if c.guilty then
			Economy.day.hushed += 1
			Economy.rep(Balance.rep.refusedHushed)
			speak(s, Cast.bark("hushed_refused", c.vars, "How careful of you. We shall remember that you were careful."), "cold", "bow")
		else
			Economy.rep(Balance.rep.refusedHonest)
			speak(s, Cast.bark("refused", c.vars, "Well! I shall tell my sister."), "sad", "shake")
		end
		history(s, "refused")
		task.wait(1.6)
		leave(e)
	elseif outcome == "storm" or outcome == "left" then
		if c.guilty then Economy.day.hushed += 1 end
		if outcome == "left" and c.special ~= "order" then speak(s, Cast.bark("gave_up", c.vars, "I've been standing here so long I've forgotten what I'm angry about."), "angry", "angry") end
		if s.touched then Economy.rep(if outcome == "storm" then Balance.rep.storm else Balance.rep.ignored) end
		history(s, "left")
		task.wait(1.4)
		leave(e, 9)
	else
		task.wait(1.8)
		leave(e)
	end
	if c.special == "order" then
		if outcome ~= "sold" then
			Economy.rep(Balance.rep.orderLost)
			Cast.toast("order_lost", { name = c.name }, "{name} has cancelled the order.", "bad", "book")
		end
		State.patch({ order = State.NIL })
	end
	cur = nil
	State.patch({ customer = State.NIL })
	Customers.last = outcome
	return outcome
end
-- ── Ambrose, day 1: he wants the worst one ─────────────────────────────────────────────────────────────────
local function serveAmbrose(e)
	local c = e.case
	local s = { case = c, e = e, stage = "arriving", answers = {}, used = {}, again = {}, clues = {}, found = {}, tested = {}, patience = 1, inbox = {} }
	cur = s
	show(s)
	local t = 0
	while not arrived(e) and t < 24 do t += task.wait(0.1) end
	Cast.actors.ambrose = e.actor
	if Cast.event("first_customer") == 0 then
		Cast.say("ambrose", "Good morning! I should like your worst wand, please. Somebody ought to.", { mood = "jolly" })
	end
	s.stage = "talking"
	show(s)
	Cast.goal("tut_ambrose", {}, "Offer Ambrose your worst wand")
	local a, wand = nil, nil
	local waited = 0
	while not wand and waited < 100 do
		a = nextAction(s, 5, { OfferWand = true, Refuse = true, CallGuards = true })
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
	show(s)
	Actor.anim(e.actor, "take")
	e.actor:SetAttribute("Holding", Items.wandModel(wand))
	task.wait(1.4)
	Actor.anim(e.actor, "flick")
	Net.all("Sound", "flick", e.actor.Position)
	task.wait(0.6)
	Net.all("FX", "soot", e.actor.CFrame * CFrame.new(1.2, 4.6, -1.6), { small = true })
	Net.all("Sound", "wand_pop", e.actor.Position)
	task.wait(1.2)
	if not Cast.scene("ambrose_buys", { ambrose = e.actor }) then
		Cast.say("ambrose", Cast.bark("ambrose_test", {}, "Marvellous! It does absolutely nothing, and then a small cough. I'll treasure it."), { mood = "jolly", anim = "laugh" })
		Cast.say("ambrose", Cast.bark("ambrose_pays", {}, "Nine coins. No, ten. Don't argue, I'm haggling."), { mood = "warm" })
	end
	local price = 10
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
	Net.all("FX", "coin", CFrame.new(e.actor.Position + Vector3.new(0, 3.5, 0)), { n = 6 })
	Net.all("Sound", "coin", e.actor.Position)
	Cast.toast("sold", { wand = wand.name, coins = price, name = "Ambrose Wick" }, "Sold {wand} for {coins}", "good", "coin")
	Patterns.check()
	task.wait(1.5)
	Cast.actors.ambrose = nil
	leave(e, 6)
	cur = nil
	State.patch({ customer = State.NIL })
end
-- ── the day ────────────────────────────────────────────────────────────────────────────────────────────────
function Customers.runDay()
	local todo = table.clone(Customers.today)
	Economy.day.customers = #todo
	line = {}
	local running = true
	local function fillLine()
		while #line < 4 and #todo > 0 do
			local nextCase = todo[1]
			-- Hollow does not queue. He comes when everybody else has gone.
			if nextCase.special == "hollow" and #line > 0 then break end
			table.insert(line, enter(table.remove(todo, 1)))
			shuffleUp()
			task.wait(0.8 + rng() * 1.2)
		end
	end
	task.spawn(function() -- the ones who wait shuffle, sigh and look about
		while running do
			task.wait(1)
			for i = 2, #line do
				local e = line[i]
				if e and arrived(e) and os.clock() > e.fidget and e.actor.Parent then
					e.fidget = os.clock() + 7 + rng() * 12
					Actor.anim(e.actor, FIDGET[math.max(1, math.ceil(rng() * #FIDGET))])
					task.delay(2.2, function() if e.actor.Parent and arrived(e) and line[1] ~= e then Actor.anim(e.actor, "idle") end end)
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
	while true do
		State.patch({ customersLeft = #todo + math.max(0, #line - 1) })
		local t = 0
		while #line == 0 and (#todo > 0 or filling) and t < 20 do
			t += task.wait(0.1)
			refill()
		end
		local e = line[1]
		if not e then break end
		shuffleUp()
		local ok, err = pcall(if e.case.special == "ambrose" then serveAmbrose else serve, e)
		if not ok then -- never let one bad customer end the day
			warn("[Customers] " .. tostring(err))
			cur = nil
			State.patch({ customer = State.NIL })
			Net.all("Haggle", nil)
			if not e.gone then leave(e) end
		end
		local k = table.find(line, e)
		if k then table.remove(line, k) end
		shuffleUp()
		refill()
		task.wait(1.2)
	end
	running = false
	State.patch({ customersLeft = 0 })
end
-- everybody out (used when the day is cut short)
function Customers.clear()
	for _, e in line do leave(e, 12) end
	line = {}
	cur = nil
	State.patch({ customer = State.NIL, customersLeft = 0 })
end
function Customers.current(): any return cur end -- tests and other server modules only: holds the truth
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
local MOVES = { hold = true, lower = true, charm = true, accept = true }
function Customers.start()
	inbox("Ask", isString)
	inbox("UseTool", isString)
	inbox("OfferWand", isString)
	inbox("HaggleMove", function(a) return isString(a) and MOVES[a] == true end)
	inbox("Refuse")
	inbox("CallGuards")
end
return Customers
