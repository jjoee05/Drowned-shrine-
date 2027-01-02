--!nonstrict
-- The whole loop: Title → Dawn → Day → Closing → Night → Dawn … → Finale → Ending → endless. Owner: core.
-- One coroutine walks through the phases. Every wait has a way out; a phase that errors is logged and skipped, so the game always goes on.
-- Game.setPhase(p) only announces a phase (state, prompts, ready flags); the loop below decides what comes next.
local Shared = game:GetService("ReplicatedStorage").Shared
local Net = require(Shared.Net)
local Prompt = require(Shared.Prompt)
local Items = require(Shared.Items)
local Balance = require(Shared.Balance)
local CaseGen = require(Shared.CaseGen)
local DayMix = require(Shared.DayMix)
local DayUnveil = require(Shared.DayUnveil)
local DayRide = require(Shared.DayRide)
local DayJar = require(Shared.DayJar)
local DaySheet = require(Shared.DaySheet)
local DaySeven = require(Shared.DaySeven)
local DayHook = require(Shared.DayHook)
local DayMakers = require(Shared.DayMakers)
local DayLetter = require(Shared.DayLetter)
local DayKinds = require(Shared.DayKinds)
local WandMath = require(Shared.WandMath)
local DayFit = require(Shared.DayFit)
local Regulars = require(Shared.Story.Regulars)
local Actor = require(Shared.Actor)
local Newspaper = require(Shared.Story.Newspaper)
local Names = require(Shared.Story.Names)
local Wants = require(Shared.Story.Wants)
local Jobs = require(Shared.Story.Jobs)
local DayGoal = require(Shared.DayGoal)
local Papers = require(Shared.Story.Papers)
local Dialogue = require(Shared.Story.Dialogue)
local State = require("./State")
local Save = require("./Save")
local Meshes = require("./Meshes")
local Maps = require("./Maps")
local Gate = require("./LoadGate") -- the loading screen (owner: hands)
local Players = require("./Players")
local Economy = require("./Economy")
local Cast = require("./Cast")
local Crafting = require("./Crafting")
local DayRats = require("./DayRats")
local DayChores = require("./DayChores")
local DayLines = require(Shared.DayLines)
local DayJars = require("./DayJars")
local DayDoors = require("./DayDoors")
local InspectStage = require("./InspectStage")
local Patterns = require("./Patterns")
local Customers = require("./Customers")
local Night = require("./Night")
local Town = require("./Town")
local yesterday = nil -- what they wanted (Shared/DayMix)
local caseMemory = {} -- trades and remarks met lately, so that days do not repeat each other (CaseGen fills it)
local Game = {}
local D = State.data
local rng = Cast.rng
local prompts: { [string]: { ProximityPrompt } } = {}
local lastCert = nil :: any
-- ── phases ─────────────────────────────────────────────────────────────────────────────────────────────────
local OPEN = { -- which world prompts are live in which phase
	craft = { Dawn = true }, bell = { Dawn = true, Closing = true }, catalogue = { Dawn = true, Closing = true }, paper = { Dawn = true, Day = true, Closing = true },
	till = { Day = true }, board = { Night = true }, grow = { Dawn = true, Closing = true }, stump = { Dawn = true }, maker = { Dawn = true, Day = true, Closing = true, Night = true }, letter = { Dawn = true, Day = true },
}
-- the first day has one way through it: nothing to read, nothing to choose from (talk/day.md)
local treated = 0 -- the day of the last treat: one an evening from the jar, the catalogue sells as many as one likes
local function treat() return if D.phase == "Closing" and treated ~= D.day and not DayGoal.next(D) then DayGoal.treat(D, Economy.upgradeCost) else nil end
local LATER = { paper = true, catalogue = true, stump = true }
local function first(): boolean return D.day <= 1 end
local function updatePrompts()
	for kind, list in prompts do
		for i = #list, 1, -1 do
			local q = list[i]
			if not q.Parent then table.remove(list, i) continue end
			local on = (OPEN[kind][D.phase] == true and not (kind == "craft" and first()) or kind == "craft" and Crafting.asked) and not (first() and (LATER[kind] or kind == "bell" and D.phase == "Dawn"))
			if kind == "grow" then -- the next cart, the next shop: bought with one press, as soon as there is the money for it
				local g = DayGoal.next(D)
				on = on and g ~= nil and g.found and g.afford and not Economy.pendingStage
				local x = if not g and OPEN[kind][D.phase] then treat() else nil
				if x then on, g = true, { cost = x.cost, full = x.name } end
				if on then q.ActionText, q.ObjectText = `Buy it: {g.cost} coins`, g.full end
			elseif kind == "bell" then
				q.ActionText = if D.phase == "Closing" then "Close for the night" elseif D.stage <= 2 then "Open for the day" else "Open the shop"
			elseif kind == "letter" then -- read it; and while the man stands there who came for the wand: tear it up
				on = on and D.order ~= nil and D.order.forged == true and D.flags.forged == "here"
				local tear = on and D.flags.forgedMan == true
				q.ActionText, q.ObjectText, q.HoldDuration = if tear then "Tear it up" else "Read", if tear then "And send him away" else "A letter", if tear then 1.1 else 0
				q:SetAttribute("Tear", if tear then true else nil)
			elseif kind == "board" then
				q.ActionText, q.ObjectText = if first() then "Set off" else "Look for work", if first() then "The Falling Oak" else "Signpost"
			end
			q.Enabled = on
		end
	end
end
function Game.setPhase(p: string)
	Players.clearReady()
	State.patch({ phase = p, countdown = State.NIL })
	updatePrompts()
end
local function hook(kind: string, marker: any, map: string, o, fn)
	local part = if type(marker) == "string" then Maps.markerPart(marker, map) else marker
	if not part then return end
	prompts[kind] = prompts[kind] or {}
	o.name = "Do_" .. kind
	table.insert(prompts[kind], Prompt.make(part, o, function(p)
		Players.touch(p)
		fn(p)
	end))
end
local function board(map: string) hook("board", "NightBoard", map, { action = "Look for work", object = "Signpost", dist = 12 }, function(p)
		if not first() then Net.fire(p, "Open", "Jobs", {}) end -- the first night there is one job, and the press is the answer (client/DayGuide)
	end) end
local dawnGoal -- further down
-- the thirteen old wandmakers' signs in the Lane (Shared/DayMakers): stop, look, and the small lamp under the sign burns again. It stays lit
local function maker(i: number)
	local m, who = DayMakers.LIST[i], Names.vanished[i]
	hook("maker", "Maker" .. i, "Street", { action = "Look", object = m.sign, hold = 0.3, dist = 10 }, function(p)
		local f = D.flags
		f.makers = f.makers or {}
		local new = not f.makers["m" .. i]
		f.makers["m" .. i] = true
		if new then State.patch({ flags = f }) Net.all("Sound", "match_light", (DayMakers.at(i) * CFrame.new(DayMakers.LAMP)).Position) end
		local n = DayMakers.lit(f)
		if not new then Cast.toast("maker", {}, `{who.name} left {m.left}. {who.note}`, "info", "book", { p }) return end
		f.taught = f.taught or {}
		f.taught[who.name] = true
		Cast.toast("maker", {}, `{who.name} left {m.left}. {who.note}`, "info", "book")
		if n < 13 then Cast.toast("maker_lit", { n = n }, "Lamps lit in the Lane: {n} of 13", "good", "star") end
		if #Patterns.check() == 0 and n < 13 then -- their pattern goes on our wall (Items.patternEarned: taught). Whoever left none has left something in the lamp
			local coins = 3 + 2 * D.stage
			Economy.coins(coins)
			Cast.toast("maker_coins", { coins = coins }, "There is something in the lamp. +{coins}", "good", "coin")
		end
		if D.guide == "Maker5" then dawnGoal() end
		if n == 13 and not f.thirteen then
			f.thirteen = true
			State.patch({ flags = f })
			Economy.award(p.DisplayName, "Thirteen Lamps", `{p.DisplayName} lit them all. Nobody had asked.`)
			Net.all("Cutscene", "Thirteen", { seconds = 9 })
			task.delay(9.5, function() Cast.toast("thirteen", {}, "The Lane is lit. One more customer every day, and nobody minds waiting.", "good", "star") end)
		end
	end)
end
local function street()
	board("Street")
	if D.stage >= 2 then for i in DayMakers.LIST do maker(i) end end
	updatePrompts()
end -- once, each time the lane is put up
-- prompts live inside the shop model and go when it goes
local tipped = 0 -- until when the savings jar is still lying down
local function jar(shop: string): Instance? -- where the savings jar stands on every screen (client/DayJar: beside the cushion): the press belongs there
	local map = workspace:FindFirstChild(shop)
	if not map then return nil end
	local ok, at = pcall(function()
		local c = Cast.spot("Customer").Position
		for _, name in { "wandbox_open", "coin_pile" } do
			local best, near = nil, 9
			for _, m in map:GetDescendants() do
				if m:IsA("Model") and string.find(m.Name, name, 1, true) then
					local sum, n = Vector3.zero, 0
					for _, p in m:GetChildren() do if p:IsA("BasePart") then sum += p.Position n += 1 end end
					if n > 0 and (sum / n - c).Magnitude < near then best, near = sum / n, (sum / n - c).Magnitude end
				end
			end
			if best then return best end
		end
		return nil
	end)
	if not ok or not at then return nil end
	local p = Instance.new("Part")
	p.Name, p.Size, p.Transparency, p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = "JarSpot", Vector3.new(0.2, 0.2, 0.2), 1, true, false, false, false, false
	p.CFrame = CFrame.new(at + Vector3.new(0, 0.7, 0))
	p.Parent = map
	return p
end
local function dress()
	local shop = Cast.shop()
	for i = 1, 4 do
		hook("craft", if i == 1 then "Bench" else "Bench" .. i, shop, { action = "Make a wand", object = if D.stage == 2 or D.stage == 1 and Cast.cart == 3 then "In the wagon" elseif D.stage == 1 then "At the cart" else "Bench" }, function(p)
			if not Crafting.joinAny(p) and not Crafting.busy(p) then
				InspectStage.want() -- the close-up stages come in while the wand is being chosen
				Net.fire(p, "Open", "Craft", {})
			end
		end)
	end
	hook("stump", "Stump", shop, { action = "Split a log", object = "New wood brings luck" }, function(p) require("./Morning").ask(p, "split") end) -- once a morning each (it was in the old menu)
	if shop == "Shop2" then -- the letter in the Constable's name (Shared/DayLetter): it hangs from the back of our own name board
		local map = workspace:FindFirstChild(shop)
		local p = Instance.new("Part")
		p.Name, p.Size, p.Transparency, p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = "LetterSpot", Vector3.new(0.2, 0.2, 0.2), 1, true, false, false, false, false
		p.CFrame = DayLetter.spot(Cast.spot("Customer")) - Vector3.new(0, 0.5, 0)
		p.Parent = map and map:FindFirstChild("Markers") or map
		hook("letter", p, shop, { action = "Read", object = "A letter", dist = 9 }, function(who)
			if D.flags.forgedMan then
				if Customers.tear(who) then Economy.award(who.DisplayName, "A Nose For It", `{who.DisplayName} tore up an order from the Constable. Politely.`) end
			elseif not D.flags.letterRead then
				Cast.flag("letterRead", true)
				task.delay(6, function() if D.phase == "Dawn" then dawnGoal() end end)
			end
		end)
	end
	hook("bell", "Bell", shop, { action = "Open the shop", object = "Bell" }, function(p) Game.ready(p, true) end)
	hook("catalogue", "Catalogue", shop, { action = "Browse", object = "Catalogue" }, function(p) Net.fire(p, "Open", "Catalogue", {}) end)
	hook("paper", "PaperSpot", shop, { action = "Read", object = "The Crookwick Candle" }, function(p) Net.fire(p, "Open", "Newspaper", {}) end)
	hook("grow", jar(shop) or "CertSpot", shop, { action = "Buy it", object = "The next one", hold = 0.6, dist = 11 }, function(p)
		local g = DayGoal.next(D)
		local x = if not g then treat() else nil
		if x and Economy.buy(p, x.id) then
			treated = D.day
			Cast.goal("closing", {}, "Close for the night")
		end
		if g and Economy.buy(p, g.id) then tipped = os.clock() + DayJar.TIP end -- the jar goes over first (client/DayJar), then the new one comes
		updatePrompts()
	end)
	if Cast.onRoad() then board(shop) end
	updatePrompts()
	Economy.clearStock()
	Economy.refreshStock()
end
-- THE FIRST STEPS: a new game does not begin behind the counter. One wakes on the forest road, thirty steps off, past the last lantern post, and there is one light between the trees: that is ours
local function wake(i: number): CFrame?
	if D.day ~= 1 or D.phase ~= "Dawn" or D.stage ~= 1 or not Cast.has("WalkA2") then return nil end
	local from, to = Cast.spot("WalkA2").Position, Cast.spot("Customer").Position
	local p = from:Lerp(to, 0.36)
	p = Vector3.new(p.X, from.Y, p.Z)
	local way = (to - p) * Vector3.new(1, 0, 1)
	p += Vector3.new(-way.Unit.Z, 0, way.Unit.X) * ((i - 1) * 2.4 - 1.2)
	return CFrame.lookAt(p, p + way)
end
local function everyoneHome(key: string?)
	for i, p in Players.list() do Players.teleport(p, wake(i) or Cast.spot("SpawnShop" .. ((i - 1) % 4 + 1)), key or Cast.shop()) end
end
-- ── ready up: all = go, half = countdown, anybody = a minute ───────────────────────────────────────────────
local emptyAsked, buyAskedDay = -99, 0
function Game.ready(p: Player, on: boolean)
	if D.phase ~= "Dawn" and D.phase ~= "Closing" and D.phase ~= "Ending" then return end
	if on and D.phase == "Dawn" and D.day > 1 then -- a bell wants to be rung, and with an empty shelf that is a whole day thrown away: said once, and whoever means it rings again
		local have = Crafting.busy()
		for _, w in D.wands do if not w.keep then have = true break end end
		if not have and os.clock() - emptyAsked > 25 then
			emptyAsked = os.clock()
			Net.all("Sound", "shop_bell", Cast.spot("Bell").Position)
			Cast.toast("bell_empty", {}, "Nothing on the shelf yet! Make a wand first. Or ring again, and we open with nothing.", "info", "bell", { p })
			return
		end
	end
	if on and D.phase == "Closing" and (D.flags.buyAsked or 0) < 3 and buyAskedDay ~= D.day then -- the next cart or shop can be paid for, and he is about to go to bed without it: said, three evenings at most
		local g = DayGoal.next(D)
		if g and g.afford and Economy.dayDone and not D.building and not Economy.pendingStage and not (D.stage == 1 and Cast.cart ~= Items.cart(D.upgrades)) then -- not over the Inspector's head, and not while the cart just paid for is still on its way
			buyAskedDay = D.day
			D.flags.buyAsked = (D.flags.buyAsked or 0) + 1
			Cast.toast("buy_first", { name = g.full or g.name, coins = g.cost }, "{name} can be ours tonight, for {coins} coins. Close again if you'd rather save.", "good", "coin", { p })
			return
		end
	end
	local first = true
	for _, q in Players.list() do if Players.info(q).ready then first = false end end
	Players.setReady(p, on)
	if on and D.phase == "Dawn" then
		if first and #Players.list() > 1 then Economy.stat(p, "early", 1) end
		Net.all("Sound", "shop_bell", Cast.spot("Bell").Position)
		Net.all("FX", "bell", Cast.spot("Bell"), {})
	end
end
local function waitReady(label: string, tick: (() -> any)?, max: number?)
	local goAt, shown, started = nil :: number?, nil, workspace:GetServerTimeNow()
	while true do
		task.wait(0.25)
		updatePrompts() -- coins come and go: the next cart may be ours by now
		local did = tick and tick()
		if did == "go" then break end
		if did then -- something happened (moved house): everybody decides again
			Players.clearReady()
			goAt = nil
		end
		local now = workspace:GetServerTimeNow()
		local l, n = Players.present(), 0
		for _, p in l do if Players.info(p).ready then n += 1 end end
		if n == 0 and not (max and now - started > max) then goAt = nil -- past the limit the countdown runs even if everybody has wandered off
		elseif n >= #l then goAt = math.min(goAt or math.huge, now + Balance.time.allReady)
		elseif n * 2 > #l then goAt = math.min(goAt or math.huge, now + Balance.time.countdown)
		else goAt = goAt or now + 60 end -- half of us is not most of us: with two, one bell used to open the shop over the other one's head (day, 31 Dec)
		if D.phase == "Dawn" and goAt and Crafting.busy() and now - started < 420 then goAt = math.max(goAt, now + 3) end -- never while a wand is being made
		if max and now - started > max and #l > 0 then goAt = math.min(goAt or math.huge, now + Balance.time.countdown) end
		local key = goAt and math.floor(goAt + 0.5) * 10 + n
		if key ~= shown then
			shown = key
			State.patch({ countdown = goAt and { at = goAt, label = label, ready = n, need = #l } or State.NIL })
		end
		if goAt and now >= goAt then break end
	end
	State.patch({ countdown = State.NIL })
end
-- ── moving house ───────────────────────────────────────────────────────────────────────────────────────────
-- whoever has bought from us before comes to look at the new one: people you know first (Shared/DayUnveil says where they stand)
local function neighbours(P: CFrame?)
	local list, have = {}, {}
	for id in D.flags.regulars or {} do if Regulars.byId[id] then table.insert(list, id) have[id] = true end end
	table.sort(list)
	for _, id in { "hob", "nan", "bess", "jory", "tam", "wat" } do if not have[id] and #list < #DayUnveil.crowd then table.insert(list, id) end end
	local m = P or Cast.spot("Cart")
	local F = CFrame.lookAt(m.Position, m.Position + m.LookVector * Vector3.new(1, 0, 1))
	local came = {}
	for i, q in DayUnveil.crowd do
		local at = F * CFrame.new(q.x + 3, 0, q.z)
		local ok0, hit = pcall(workspace.Raycast, workspace, at.Position + Vector3.new(0, 3, 0), Vector3.new(0, -8, 0))
		local g = if ok0 and hit then hit.Position else at.Position
		local look = CFrame.lookAt(g, Vector3.new(m.Position.X, g.Y, m.Position.Z) + F.RightVector * 3) * CFrame.Angles(0, q.turn * 0.3, 0)
		local ok, a = pcall(Actor.spawn, "customer", look, { Who = list[i], Look = { groups = {}, colors = {}, person = list[i] } }, nil, list[i])
		if ok and a then
			Actor.anim(a, if i % 2 == 0 then "peer" else "idle")
			a:SetAttribute("LookAt", (F * CFrame.new(3, 6, -3)).Position)
			table.insert(came, { a = a, at = q.at, anim = q.anim })
		end
	end
	return came
end
-- the lamps wake, they say what people say, and go home, each in his own time. Yields until the film is over
local function seen(came)
	task.wait(DayUnveil.FIRST + DayUnveil.BETWEEN + 0.6)
	for _, q in came do task.delay(q.at, function() if q.a.Parent then Actor.anim(q.a, q.anim) end end) end
	task.wait(DayUnveil.STAY - 0.4)
	for i, q in came do
		task.delay(0.5 * i, function()
			q.a:SetAttribute("LookAt", nil)
			pcall(Cast.walk, q.a, Cast.spot(if i % 2 == 0 then "QueueEnd" else "QueueStart"), 5.5 + (i % 3) * 0.6)
			if q.a.Parent then q.a:Destroy() end
		end)
	end
end
-- a better cart on the forest road: the same wood, the same pitch, what stands on it is new
local function benchNews(after: number) -- what the new bench brings, in words, when the other news has been read
	task.delay(after, function()
		if D.day <= 1 then -- the first lesson has one thing on the screen at a time: said the day after, when one goes to the bench again
			while D.day <= 1 do task.wait(2) end
			task.wait(8)
		end
		local Luck = require(Shared.Luck)
		local say = Luck.NEWS[Luck.level(D)]
		if say then Cast.toast("bench_news", {}, say, "good", "wand") end
	end)
end
local function newCart()
	Crafting.stopAll()
	local cart = Items.cart(D.upgrades)
	local good = Items.upgrade["cart" .. cart]
	Gate.fetch({ Items.roads[cart] }) -- its shapes first, unseen, so that nothing is missing when the lamps come on
	Cast.filmAt = os.clock()
	Net.all("Cutscene", "NewCart", { cart = cart, name = good.name, line = string.match(good.desc or "", "^[^%.]+%."), seconds = 14 }) -- client/Story: the moth lights it, lamp by lamp
	task.wait(1.0)
	for who in table.clone(Cast.actors) do Cast.remove(who) end
	Economy.clearStock()
	local old = Cast.shop()
	local came = {}
	if Maps.load(Items.roads[cart]) then
		Cast.cart = cart
		task.wait(0.4)
		dress()
		everyoneHome()
		Maps.unload(old)
		came = neighbours()
	end
	task.wait(DayUnveil.DARK - 1.4)
	seen(came)
	Save.write()
	benchNews(1)
end
local function cartDue(): boolean return os.clock() >= tipped and D.stage == 1 and Cast.cart ~= Items.cart(D.upgrades) end
local function moveHouse()
	local from, to = D.stage, D.stage + 1
	Crafting.stopAll()
	Gate.fetch(if from == 1 then { "Street", Maps.shopName(to) } else { Maps.shopName(to) })
	Cast.filmAt = os.clock()
	Net.all("Cutscene", "ShopUpgrade", { from = from, to = to, name = Items.stages[to].name, seconds = 7 })
	task.wait(1.4) -- the screen is dark by now
	for who in table.clone(Cast.actors) do Cast.remove(who) end
	if Game.assistant then
		Game.assistant:Destroy()
		Game.assistant = nil
	end
	Economy.clearStock()
	local old = Cast.shop()
	if from == 1 then task.wait(DayRide.ROAD - 1.4) Maps.load("Street") end -- the ride to town plays on the road (client/Story); then the lane is put up behind the dark
	Economy.applyStage(to)
	D.flags.movedDay = D.day -- the new place is ours to enjoy before the purse speaks of the next (Shared/FirstDay)
	Cast.goal("closing", {}, "Close for the night") -- it is bought: "Buy the shop: 260 coins" stood there through everything that is said on the doorstep
	D.flags.hook = from -- the chapter that has ended has one more thing to show (alone)
	Maps.load(Cast.shop())
	if from == 1 then street() everyoneHome() end
	task.wait(0.5)
	Maps.unload(old, 9) -- the old house stands until the new one is whole on every screen: half a second was not enough for a phone, and then there were walls missing (Jamie, 2 Jan; client/ShopBuild hides it at the right moment)
	dress()
	everyoneHome()
	if from == 1 then -- down the Lane on the bench, and then there it stands (client/Story toTown)
		local cloth = workspace:FindFirstChild(Cast.shop())
		cloth = cloth and cloth:FindFirstChild("canvas", true)
		local came = if cloth then neighbours(CFrame.new(cloth.Position.X - 3, 0, cloth.Position.Z)) else {}
		task.wait(DayRide.LANE + 1.2)
		seen(came)
	else task.wait(5.6) end
	Cast.toast("stage" .. to, { shop = Items.stages[to].name }, "{shop}!", "good", "key")
	benchNews(6)
	Cast.event("stage" .. to)
	Patterns.check()
	Save.write()
end
-- ── the morning ────────────────────────────────────────────────────────────────────────────────────────────
local CAP = { 28, 38, 50, 60, 70, 78 } -- what an order may ask for at each stage
local letterSince = 0
local makerDay, makerSince = 0, 0
local function forged() -- one morning in chapter 2 an order hangs over the counter that nobody we know has written
	D.flags.forgedMan = nil
	if D.flags.forged == "here" and D.order and D.order.forged then D.flags.forgedDay = D.day end -- he never got to the counter yesterday: it hangs there still
	if not DayLetter.due(D.flags, D.stage, D.chapter, D.order, D.day) then return end
	D.flags.orderWaits = D.order -- given back when he has gone (Customers)
	local c = DayLetter.ORDER
	local w = Wants.byId[c.want]
	D.flags.forged, D.flags.forgedDay = "here", D.day
	State.patch({ flags = D.flags, order = { id = c.id, forged = true, from = c.from, title = c.title, text = c.text, want = w.text, wantId = w.id, due = D.day, minGrade = c.minGrade, reward = math.floor(Balance.stage[D.stage].budget * 2.4 + 0.5) } })
	updatePrompts()
	letterSince = os.clock() + 20 -- somebody may still be talking when the morning begins
end
Customers.manCame = function(here: boolean) -- he stands at the counter, or has gone
	Cast.flag("forgedMan", if here then true else nil)
	updatePrompts()
end
local function newOrder()
	if D.stage == 2 and D.chapter == 2 and D.flags.forged == nil then return end -- the first order in town is one that nobody has written (forged)
	-- THE BIG ORDER (31 Dec): the story has found the next room and only the money is missing, for four or five days on end from the fourth shop on. Then somebody writes who pays a good part of it, for one good wand.
	-- So there is something to make, and not only something to wait for
	local saving = D.stage >= 4 and DayGoal.next(D) or nil
	if saving and (not saving.found or saving.afford) then saving = nil end
	if D.order or D.day < 3 or not saving and rng() > 0.4 + 0.3 * Economy.effect("orders") then return end
	local list = {}
	D.flags.orders = D.flags.orders or {}
	for _, c in Jobs.commissions or {} do
		local w = Wants.byId[c.want]
		if w and (w.chapter or 1) <= D.stage and not D.flags.orders[c.id] then table.insert(list, c) end
	end
	local c = list[math.max(1, math.ceil(rng() * #list))]
	if c then D.flags.orders[c.id] = true else
		D.flags.orders = {} -- all told: they come round again
		local pool = {}
		for _, w in Wants.list do if (w.chapter or 1) <= D.stage and not w.special then table.insert(pool, w) end end
		local w = pool[math.max(1, math.ceil(rng() * #pool))]
		if not w then return end
		c = { id = "o" .. D.day, from = Names.make(rng).name, want = w.id, text = w.lines[1], minGrade = 40 }
	end
	local w = Wants.byId[c.want]
	local up = Economy.effect("orders")
	local order = { id = c.id, from = c.from, title = c.title, text = c.text, want = w.text, wantId = w.id, due = D.day + 2 + (if rng() < 0.5 then 1 else 0), minGrade = math.min(c.minGrade or 40, CAP[D.stage]),
		reward = math.floor(Balance.stage[D.stage].budget * 1.9 * (1 + 0.25 * up) * math.clamp(w.budgetMul or 1, 0.8, 1.6) + 0.5) }
	if saving then
		order.reward = math.max(order.reward, math.floor(saving.cost * 0.28 / 5 + 0.5) * 5)
		order.due = D.day + 1
		-- it is there to get us on, so it asks for a wand that WE can make: as good as the better half of what lies on the shelf, and never more than usual (a weak hand stood an hour before the last shop, and every such letter came to nothing)
		local g = {}
		for _, w in D.wands do table.insert(g, w.grade) end
		table.sort(g)
		order.minGrade = math.clamp(math.floor(g[math.ceil(#g * 0.6)] or 30), 20, order.minGrade)
	end
	State.patch({ order = order, flags = D.flags })
	Cast.toast("order_new", { name = order.from, day = order.due, coins = order.reward, want = order.want }, "{name} has written for a wand: \"{want}\". {coins} coins, by day {day}", "info", "book")
end
local function consequences(): string? -- robberies and curses that are due today; returns the newspaper event
	local event = nil
	local rest = {}
	for _, g in D.flags.grudges or {} do
		if g.day > D.day or g.kind == "raid" then
			table.insert(rest, g)
		elseif g.kind == "robbery" and event ~= "robbery" then
			event = "robbery"
			local lost = math.floor(Balance.robbery(D.coins, D.stage, Economy.effect("robbery")) * (if g.soft then 0.5 else 1)) -- soft: ShopOdds, they saw it coming
			if lost > 0 then Economy.coins(-lost) end
			local stolen = nil
			if not g.soft and rng() > Economy.effect("robbery") then
				for _, w in D.wands do if not stolen or w.grade > stolen.grade then stolen = w end end
			end
			if stolen and next(D.wands, next(D.wands)) ~= nil and rng() < 0.6 then
				Economy.removeWand(stolen.id)
				table.insert(D.flags.darkWands, 1, stolen)
			else
				stolen = nil
			end
			Cast.toast("robbed", { coins = lost, wand = stolen and stolen.name or "nothing else", name = g.name }, if stolen then "Robbed in the night! {coins} coins and {wand} are gone." else "Robbed in the night! {coins} coins are gone.", "bad", "skull")
			Game.morningNews = { "brack", Cast.bark("brack_robbed", { wand = g.wand.name, name = g.name }, "The lock was opened with a wand. One of yours, by the maker's mark. {wand}. Who did you sell that to?") }
		elseif g.kind == "curse" then
			if Economy.effect("wards") > 0 then
				Cast.toast("curse_off", {}, "Something slid off the door charms in the night. There is a stain.", "good", "guard")
			else
				D.flags.cursed, D.flags.curseSoft = D.day, g.soft == true
				event = event or "curse"
				Net.all("FX", "curse", Cast.spot("Till"), {})
				Cast.toast("cursed", { wand = g.wand.name }, "Somebody has cursed the shop with one of our own wands. Hands shake, tea sulks, customers fidget. It wears off by tomorrow.", "bad", "skull")
			end
		else
			table.insert(rest, g)
		end
	end
	D.flags.grudges = rest
	State.patch({ flags = D.flags })
	if not event and D.flags.raidNight == D.day - 1 then event = "raid" end -- the Candle prints last night's raid
	return event
end
-- WHAT KIND OF DAY IT IS (talk/day.md). Told at dawn, so that the morning has a question in it: many plain wands, or one kept back?
--   rush: three more people, in a hurry, not fussy; everybody served = a purse from all of them      collector: the last one in the queue pays for how rare a wand is, and for nothing else
local kindRats, kindWant = false, nil :: string? -- today they are really there (server/DayRats); fire or flood (server/DayChores)
local kindTold = nil :: string? -- what Pip calls out about it
local function kindOfDay(): string return if Game.finaleDue() then "plain" elseif Game.openingDue() then "opening" else DayKinds.of(D.day) end
local function planDay(event: string?)
	local kind = kindOfDay()
	if kind == "opening" then D.flags.opened = D.day end
	local ok, paper = pcall(Newspaper.issue, D.day, D.chapter, { event = event, rng = rng, duel = if D.flags.duelDay == D.day - 1 then D.flags.duelHow else nil })
	if not ok then
		warn("[Game] newspaper: " .. tostring(paper))
		paper = { headline = "NOTHING HAPPENED", lead = "Our printer is unwell.", articles = {}, date = Papers.today(D.day).text }
	end
	local n = Balance.customers(D.stage, Economy.effect("customers")) + (if D.day >= 2 then ({ 0, 1, 2, 3 })[math.clamp(#Players.list(), 1, 4)] else 0) -- one more for every pair of hands: the others serve the queue (server/DayLine)
		 + (if D.flags.word == D.day then 2 else 0) -- wordOut
		 + (if kind == "rush" or kind == "opening" then 3 elseif kind == "collector" then -1 else 0)
	local tutorial = D.day == 1
	local cases = CaseGen.day(rng, D.chapter, D.day, D.stage, if tutorial then 1 else n, { memory = caseMemory, known = D.flags.patterns, people = D.flags.regulars })
	if tutorial then
		local a = CaseGen.new(rng, 1, 1, 1, "ambrose")
		a.name, a.first, a.special, a.id = "Ambrose Wick", "Ambrose", "ambrose", "ambrose"
		a.greeting, a.wantLine, a.questions = "Is that a wand stall?", "The worst one, please.", {}
		a.want = { id = "worst", text = "Your worst wand, please", aff = {}, budgetMul = 1, lines = { "The worst one, please." } }
		a.budget = 10
		for _, c in cases do -- (_ = which one) people of the first day are happy with anything that works, and do not talk for long
			c.want = { id = "any", text = "One that works", aff = {}, budgetMul = 1, lines = { "I'm not fussy. One that works." } }
			c.wantLine, c.questions, c.wish = "I'm not fussy. One that works.", {}, nil
			c.greeting, c.deed = if _ == 1 then "So it's true! Somebody's making wands again." else "Is this the wand stall? I ran.", nil -- the lesson first; who they are comes out another day
		end
		table.insert(cases, 1, a)
	end
	local o = D.order
	if o and o.due <= D.day then
		local w = Wants.byId[o.wantId] or Wants.list[1]
		local c = CaseGen.new(rng, D.chapter, D.day, D.stage, "order", { want = w })
		c.name, c.order = o.from, o
		c.first = string.match(o.from, "^%S+") or o.from
		if o.forged then
			local m = DayLetter.MAN
			c.name, c.first, c.forged, c.questions, c.wish, c.likes = m.name, m.first, true, {}, nil, nil
			c.look = { person = "thief", groups = { body = "small", outfit = "traveller", cloak = "hood", head = "young", nose = "long", hair = "short", beard = "none", brow = "soft", hat = "hood" }, colors = {}, scale = 1 }
			c.want = table.clone(c.want)
			c.want.text = "Puts lights out"
			c.want.thanks, c.wantLine = { m.thanks }, m.want
		end
		c.greeting = if o.forged then DayLetter.MAN.hello else Cast.bark("order_here", { name = o.from }, "I ordered a wand. It is today. Today has arrived, and so have I.")
		table.insert(cases, math.min(#cases + 1, 2 + math.floor(rng() * 2)), c)
	end
	if Game.finaleDue() then
		local h = CaseGen.new(rng, 6, D.day, D.stage, "hollow")
		h.name, h.first = "Vesper Hollow", "Inspector"
		h.budget = Balance.stage[6].budget * 3
		table.insert(cases, h)
	end
	if not tutorial then yesterday = DayMix.spread(rng, cases, D.chapter, yesterday) end
	if kind == "rush" then
		for i, c in cases do
			if c.special == nil then
				c.quick = true
				if i % 3 ~= 0 then c.want = { id = "any", text = "Anything, quickly", aff = {}, budgetMul = 0.9, lines = { "Anything!" }, thanks = { "Ta!", "Perfect. Bye!", "You're a star. Must run!" } } c.wantLine, c.wish, c.questions = DayLines.next(rng, "hurry"), nil, {} end
			end
		end
	elseif kind == "collector" then
		local c = CaseGen.new(rng, D.chapter, D.day, D.stage)
		c.collect, c.questions, c.wish, c.likes = true, {}, nil, nil
		c.want = { id = "rarest", text = "The rarest you have", aff = {}, budgetMul = 4, lines = { "The rarest." }, thanks = { "" } }
		require("./DayCoach").who(c)
		c.wantLine, c.budget = "I collect. Show me the rarest thing you have.", Balance.stage[D.stage].budget * 4
		table.insert(cases, c)
	end
	local told = DayKinds.apply(kind, cases, rng, { byId = Wants.byId, stage = D.stage, day = D.day, give = DayMix.give })
	kindTold, D.flags.pairWood, kindRats = told.pip, nil, told.want == "scare"
	kindWant = told.want
	-- "people are asking for": what today's customers will want, so that the morning's crafting is a decision and not a guess
	local asks, seen = {}, {}
	for _, c in cases do
		if not seen[c.want.id] and c.special == nil and c.pair ~= 2 and #asks < 3 then
			seen[c.want.id] = true
			table.insert(asks, c.want.text)
		end
	end
	paper.wanted = asks
	State.patch({ paper = paper, dayKind = kind })
	require("./WindowDesk").plan(cases) -- the Great Window: a little more for every stand that is filled
	Customers.plan(cases)
	Customers.visit = if tutorial or kind == "rush" or Game.finaleDue() then nil else require("./Visitors").plan(#cases) -- now and then somebody who is an event
end
function Game.finaleDue(): boolean
	local f = D.flags
	return D.stage >= 6 and f.dragonDone ~= nil and not f.finaleWon and f.opened ~= nil and D.day > f.opened and Night.has("finale") -- he does not come before there is a last night to play
end
-- THE GRAND OPENING (31 Dec): the biggest shop there is, worked for for ninety minutes, was ours for nine: dragon tonight, the end tomorrow. Now the day after the dragon belongs to the shop: everybody comes,
-- everybody pays, the Lane is hung with flags. In the evening he looks at his case and says that he will come tomorrow, as a customer
function Game.openingDue(): boolean
	local f = D.flags
	return D.stage >= 6 and f.dragonDone ~= nil and not f.finaleWon and not f.endless and (f.opened == nil or f.opened == D.day)
end
-- somebody has seen the light, and comes while we are still at it
local function onHisWay(case, after: number)
	task.spawn(function()
		task.wait(after)
		if D.phase == "Dawn" and D.day == 1 then Customers.early(case) end
	end)
end
-- the morning's goal counts: how many wands there are, how many people are coming
local earlyDay = 0
dawnGoal = function()
	local n = 0
	if D.order and D.order.forged and D.flags.forged == "here" and not D.flags.letterRead and D.phase == "Dawn" and not Crafting.busy() and os.clock() - letterSince < 45 then -- said once; who has other plans is left in peace
		return Cast.goal("letter", {}, DayLetter.GOAL.read)
	end
	-- the first free moment in town: there is something to look at, straight across from us. It is said once, and it stands in nobody's way
	if D.stage >= 2 and DayMakers.lit(D.flags) == 0 and (D.flags.chapterDay or 1) <= 2 and D.phase == "Dawn" and not Crafting.busy() and D.chapter == 2 and (makerDay ~= D.day or os.clock() - makerSince < 40) then
		if makerDay ~= D.day then -- forty seconds of a morning; then it is the wands again. It used to come back after every wand, and nobody was told how many were still wanted
			makerDay, makerSince = D.day, os.clock()
			task.delay(41, function() if D.phase == "Dawn" and not Crafting.busy() then dawnGoal() end end)
		end
		return Cast.goal("maker", {}, "Look at the Bent Twig sign, across the lane")
	end
	for _ in D.wands do n += 1 end
	local come = #(Customers.today or {})
	local k = math.min(come, D.day + #Players.list() - 1, math.clamp(math.ceil(come * 0.75), 3 + #Players.list(), 5 + #Players.list())) -- enough to open with. Selling out is a triumph, not a mistake
	if n < k then Cast.goal("dawn", { n = n, k = k }, "Make wands, then ring the bell") else
		Cast.goal("dawn_open", {}, "Ring the bell to open")
		local one = (Customers.today or {})[1]
		if D.day > 1 and one and not one.special and not one.forged and not one.collect and not one.from and earlyDay ~= D.day then -- the first of them is on his way already: who rang the bell stood before an empty road for seventeen seconds, every morning (tools/day_waits)
			earlyDay = D.day
			local door = D.stage >= 3 and Cast.has("Door") and Cast.spot("Door") or nil
			Customers.early(one, 15, if door then CFrame.lookAt(door.Position * Vector3.new(1, 0, 1) + Vector3.new(0, 0, -7.5), door.Position * Vector3.new(1, 0, 1)) else nil)
		end
	end
end
local function dawn()
	if not Game.resumed then
		State.patch({ day = D.day + 1 })
		D.flags.chapterDay = (D.flags.chapterDay or 0) + 1
	end
	Game.resumed = false
	Economy.dayDone = false
	Economy.bought = {}
	Game.setPhase("Dawn")
	State.patch({ flags = D.flags, bought = {}, votes = State.NIL, mission = State.NIL, timer = State.NIL, tut = State.NIL })
	Players.maxHp = 100 + Economy.effect("hp")
	Players.restoreAll()
	everyoneHome()
	local twigs = Balance.dawnTwigs(D.stage, D.materials.twig or 0)
	if twigs > 0 then Economy.give("twig", twigs) end
	local n = 0
	if D.flags.assistedDay ~= D.day then -- once a day, also when the same morning is loaded again
		D.flags.assistedDay = D.day
		n = Crafting.assistant()
	end
	if D.stage >= 5 then
		if n > 0 then
			local told = D.flags.assistTold -- the joke once; after that, what we need to know
			D.flags.assistTold = true
			Cast.toast(if told then "assistant_more" else "assistant", { n = n }, "The assistant has made {n} wands and swept up most of them.", "good", "wand")
		end
		if Cast.has("Bench4") and not Game.assistant then
			Game.assistant = Cast.spawnExtra("assistant", Cast.spot("Bench4"), "work")
		end
	end
	Game.morningNews = nil
	local event = consequences()
	forged()
	planDay(event)
	newOrder()
	Save.write()
	if D.day == 1 then
		State.patch({ tut = "come" })
		Cast.goal("tut_come", {}, "Walk to the light. It's your cart")
		local till = Cast.spot("Till").Position
		local function near(d: number) for _, p in Players.list() do local r = Players.root(p) if r and (r.Position - till).Magnitude < d then return true end end return false end
		if Cast.has("PipCall") then -- she stands at the corner of the cart, in the lantern's light, and waves us over; she talks when we are there
			Cast.anim(Cast.bring("pip", "PipCall", "PipCall"), "hail")
			local t = 0
			while t < 14 and not (near(15) and t > 2.5) do t += task.wait(0.25) end
			if Cast.actors.pip then Cast.anim(Cast.actors.pip, "idle") end
		end
		if D.flags.knows and Cast.ask(nil, { speaker = "pip", mood = "jolly", auto = 20, default = "show", text = "Hang on. You've done this before, haven't you?", choices = { { id = "show", text = "Show me again." }, { id = "skip", text = "I have. Take me to the evening." } } }) == "skip" then
			-- the lesson is over: two are sold, and the first of them was Ambrose's
			local wand = WandMath.make({ id = Economy.wandId(), wood = "twig", core = "none", rune = "none", pattern = "twig", scores = { carve = 0.4, core = 0.4, bind = 0.4, flick = 0.4 }, maker = Players.list()[1] and Players.list()[1].DisplayName or "us" })
			wand.history = (wand.history or "") .. ". Sold to Ambrose Wick on day 1"
			for k, v in { firstWand = wand, firstMade = true, ambrose_met = true, seen_ambrose_first = true, seen_c1_dawn = true, sold = (D.flags.sold or 0) + 2, skipped = 1 } do D.flags[k] = v end
			State.patch({ flags = D.flags })
			Economy.coins(28)
			Patterns.check(true)
			Cast.leave("pip")
			return
		end
		onHisWay((Customers.today or {})[1], 1)
		task.spawn(Cast.event, "Dawn")
		local t = 0
		while t < 30 and not (near(11) and t > 5) do t += task.wait(0.25) end -- until somebody stands at his own cart
		Net.all("Sound", "shop_bell", Cast.spot("Bell").Position)
		return -- no bell: there is a man on the road already, and he has seen the light
	end
	dawnGoal()
	if D.stage >= 3 and not D.flags.ownBench then -- the first time one of us walks into the workroom: what it is for
		task.spawn(function()
			while D.phase == "Dawn" do
				for _, p in Players.list() do
					local r, b = Players.root(p), Cast.has("Bench") and Cast.spot("Bench")
					if r and b and (r.Position - b.Position).Magnitude < 9 then
						Cast.flag("ownBench", true)
						Cast.toast("own_bench", {}, "A workroom of our own. Every wand is made in here now.", "good", "wand")
						return
					end
				end
				task.wait(0.5)
			end
		end)
	end
	local last = Night.last
	Night.last = nil
	if last and not last.progress then Cast.event((if last.success then "won:" else "lost:") .. last.id) end
	if event then Cast.event(event) end
	if Game.morningNews then
		local who = Game.morningNews[1]
		Cast.bring(who)
		Cast.say(who, Game.morningNews[2], { mood = "worried" })
		Cast.leave(who)
	end
	if Game.finaleDue() then Cast.event("LastDawn") end
	Cast.event("Dawn")
	dawnGoal()
	if D.dayKind == "rush" or D.dayKind == "collector" then
		Cast.say("pip", Cast.bark("pip_" .. D.dayKind, {}, if D.dayKind == "rush" then "Fair day! Half the road's coming, and they're all late. Plain wands. Lots!" else "There's a collector on the road! Only wants rare. Keep your best one back!"), { mood = "jolly", wait = false })
	end
	if kindTold then Cast.say("pip", kindTold, { mood = "jolly", wait = false }) end
	waitReady("Opening", function()
		dawnGoal()
		if Economy.pendingStage and os.clock() >= tipped then
			moveHouse()
			planDay() -- a bigger shop has more visitors
			dawnGoal()
			return true
		end
		if cartDue() then newCart() return true end
		return false
	end)
end
-- ── the day ────────────────────────────────────────────────────────────────────────────────────────────────
local function day()
	if first() and D.flags.skipped then return end
	Game.setPhase("Day")
	Net.all("Sound", "shop_open", Cast.spot("Door").Position)
	local kind = D.dayKind
	if first() then Cast.goal("tut_look_up", {}, "There's somebody at the edge of your light") else Cast.goal(if kind == "rush" then "day_rush" else "day", {}, "Serve the queue") end
	if first() then -- two short rounds: somebody asks, one is made for him, he buys it; and once more. By then nobody needs telling
		task.spawn(function() -- the bench is open exactly while somebody is waiting for a wand
			local was = nil
			while D.phase == "Day" and first() do
				if was ~= Crafting.asked then was = Crafting.asked updatePrompts() end
				task.wait(0.25)
			end
		end)
		local all = Customers.today
		local second = all[2]
		Customers.plan({ all[1] })
		task.spawn(function() -- the second one sets out while the first wand is being made, and waits at the edge of the light
			while D.tut ~= "asked" and D.phase == "Day" do task.wait(0.25) end
			task.wait(25)
			if D.phase == "Day" and D.day == 1 then Customers.early(second) end
		end)
		Customers.runDay()
		table.remove(all, 1)
		Customers.plan(all)
		Customers.runDay()
		task.wait(1)
		return
	end
	Cast.event("Day")
	if D.flags.forged == "sold" and D.flags.seen_forged_sold and not D.flags.forgedLit then Cast.flag("forgedLit", true) end -- she has told us, and has them lit again (client/DayDark)
	if D.flags.forged_torn and not D.flags.forgedPaid then -- the Constable remembers it
		Cast.flag("forgedPaid", true)
		local n = math.floor(Balance.stage[D.stage].budget * 1.2 + 0.5)
		Economy.coins(n)
		Economy.rep(Balance.rep.order)
		Cast.toast("forged_paid", { coins = n }, "From the Watch, in a sock. +{coins}", "good", "coin")
	end
	do -- the shelf is what it is: whoever comes wants something that can be found on it (Shared/DayFit)
		local shelf = {}
		for _, w in D.wands do table.insert(shelf, w) end
		DayFit.open(rng, Customers.today or {}, shelf, D.chapter, { match = WandMath.match, wants = Wants.list, give = DayMix.give, regular = function(c) local q = c.regular and Regulars.byId[c.regular] return q and q.wants end })
		D.flags.pairBy, D.flags.pairThing = DayFit.alike(shelf)
		D.flags.pairWood = nil -- what the first of the two bought at the LAST wedding is nobody's wish today
	end
	if kindRats then DayRats.start() elseif kindWant then DayChores.start(kindWant) end
	Customers.runDay()
	DayRats.stop()
	DayChores.stop()
	if kind == "rush" and Economy.day.sold >= math.max(4, Economy.day.customers) then -- not one of them went away with empty hands
		local n = math.floor(Balance.stage[D.stage].budget * 0.8 + 0.5)
		Economy.coins(n)
		Net.all("Sound", "reveal_good")
		Net.all("FX", "coin", Cast.spot("Till") + Vector3.new(0, 3, 0), { n = 20 })
		Cast.toast("rush_done", { coins = n }, "Everybody served! +{coins}", "good", "star")
	end
	task.wait(1.5)
end
local function closingGoal()
	local g = DayGoal.next(D)
	if g and g.found and g.afford then Cast.goal("grow", { say = g.say, coins = g.cost }, "{say}: {coins} coins")
	elseif g and g.goal and not g.found and g.afford then Cast.goal("grow_first", {}, g.goal) -- the money is there, and there is nothing to press: say what is missing
	else
		local x = treat() -- the money is there to be spent, also when the shop has all its floors
		if x then Cast.goal("grow", { say = x.say, coins = x.cost }, "{say}: {coins} coins") else Cast.goal("closing", {}, "Close for the night") end
	end
end
-- WORD GETS ROUND: a day on which everybody who came went home with a wand brings two more people tomorrow, and it is said when it happens
local function wordOut()
	local L = Economy.day
	if D.day < 3 or L.sold < 5 or L.sold < L.customers then return end
	D.flags.word = D.day + 1
	State.patch({ flags = D.flags })
	Net.all("Sound", "sting_upgrade", nil, { vol = 0.4 })
	Cast.toast("word_out", { n = L.sold }, "All {n} went home with a wand. Word gets round: two more will come tomorrow.", "good", "star")
end
-- the first evening: no inspector, no paper. The money is in your hand, and there is a better cart for just that much
local function firstEvening()
	local g = DayGoal.next(D)
	Economy.dayDone = true
	Economy.newDay()
	task.spawn(Save.write)
	if not g then return end
	if D.coins < g.cost then -- the day went badly. Nobody's first evening ends with nothing
		local n = g.cost - D.coins
		Economy.coins(n)
		Cast.say("pip", Cast.bark("pip_pays", { coins = n }, "The Candle pays for a good story. {coins} coins. You're a good story."), { mood = "warm", wait = false })
	end
	Cast.goal("grow", { say = g.say, coins = g.cost }, "{say}: {coins} coins")
	State.patch({ tut = "cart" })
	waitReady("Locking up", function()
		if not cartDue() then return false end
		newCart()
		State.patch({ tut = "spell" })
		Cast.goal("tut_look", {}, "")
		task.wait(1.5)
		if not D.flags.skipped then require("./DayFirstSpell").run() end -- and the road before it is dark
		State.patch({ tut = "night" })
		task.wait(1.5)
		return "go"
	end, Balance.time.closingMax)
end
-- when we have moved, and locked up: one look at somebody who thinks he is alone (Shared/DayHook). It ends the chapter: the last thing on the evening of the move. Not on the first night of a new one: that has its own (server/Hooks)
local function alone()
	local n = D.flags.hook
	if not n or D.stage < 2 or D.flags.endless or D.flags.chapterDay == 1 then return end
	local q = DayHook[n]
	D.flags.hook = nil
	State.patch({ flags = D.flags })
	if not q or n > 5 then return end
	local ok, e = pcall(function()
		Cast.remove(q.who)
		local at = CFrame.new(q.at) * CFrame.Angles(0, math.rad(q.yaw), 0)
		local side = at * CFrame.Angles(0, -math.pi / 2, 0) -- the way he walks past
		local a = Cast.spawn(q.who, if q.walk then side * CFrame.new(0, 0, q.walk) else at)
		if q.seven then a:SetAttribute("Seven", q.seven) end
		a:SetAttribute("Stars", 5)
		if q.wand and D.flags.firstWand then a:SetAttribute("Holding", Items.wandModel(D.flags.firstWand)) end
		Net.all("Cutscene", "Alone", { n = n, at = at, actor = a, seconds = q.long })
		if q.walk then
			task.spawn(function()
				Actor.walk(a, { at.Position }, 4.2, at)
				task.wait(1.9)
				if a.Parent then Actor.walk(a, { (side * CFrame.new(0, 0, -q.walk)).Position }, 4.2) end
			end)
		else
			Cast.anim(a, q.act)
			a:SetAttribute("AnimT0", workspace:GetServerTimeNow() - (q.skip or 0))
		end
		Cast.untilLeft(q.long - 0.1)
		Cast.remove(q.who)
	end)
	if not ok then warn("[Game] alone: " .. tostring(e)) end
end
local tonight = {} -- the day's rockets: Economy.day is wiped before the evening begins
local function evening(who: string?)
	closingGoal()
	if D.stage >= 2 and #tonight >= 2 then
		State.patch({ rockets = { id = D.day, list = tonight } })
		local gold = 0
		for _, q in tonight do if q.big then gold += 1 end end
		Cast.toast("rockets", { n = #tonight }, if gold > 0 then "{n} wands sold, and a rocket over the Lane for each. Look out for the gold one!" else "{n} wands sold, and a rocket over the Lane for each. Look up!", "good", "star")
	end
	local moved = false
	if not Economy.pendingStage then DayJars.open() end
	waitReady("Locking up", function()
		if Economy.pendingStage and os.clock() >= tipped then
			DayJars.close()
			moveHouse()
			moved = true
			closingGoal()
			return true
		end
		if cartDue() then
			newCart()
			closingGoal()
			moved = true
			return true
		end
		return false
	end, Balance.time.closingMax)
	DayJars.close()
	if who and not moved then Cast.leave(who) end
	alone()
end
-- THE CASE WITH SEVEN HOLLOWS (Shared/DaySeven): of every legend we have come home from he takes one sliver. Our own core stays ours. It is what the game counts in, so it is seen, not said
local function inspector() -- does he come tonight, and what for
	local core = if D.flags.endless then nil else DaySeven.due(D.flags)
	if core == "dragon" then core = nil end -- the seventh stays in our vault (the journal says so): that is why he has to come for it
	local opening = D.flags.opened == D.day and not D.flags.endless
	local due = D.flags.certFirst ~= true or D.day % 4 == 0 or core ~= nil or opening
	pcall(function() due = due or #Dialogue.forEvent("Closing", D.chapter, D.flags.chapterDay or 1, D.flags) > 0 end)
	return due, core, opening
end
local coming = false
Customers.over = function() -- the last of them has turned to go: he sets out now, and not when the door is shut
	if D.phase == "Day" and not first() and inspector() then
		coming = true
		pcall(Cast.bring, if D.flags.endless then "brack" else "hollow", "HollowSpot")
		coming = false
	end
end
local function closing()
	Game.setPhase("Closing")
	Customers.clear()
	if first() then return firstEvening() end
	tonight = Economy.day.rockets or {}
	wordOut()
	updatePrompts() -- the takings are in: what they buy (treat)
	-- he comes when he has something to say. Every other evening the takings are a line, and the evening is yours at once
	local due, core, opening = inspector()
	if not due then
		Economy.certificate(false, true)
		Economy.dayDone = true
		Economy.newDay()
		task.spawn(Save.write)
		return evening(nil)
	end
	Cast.goal("closing_wait", {}, "The Inspector is on his way")
	local who = if D.flags.endless then "brack" else "hollow"
	local t = 0
	while coming and t < 30 do t += task.wait(0.1) end -- two walks at once for one man: he never got anywhere
	Cast.bring(who, "HollowSpot")
	local first = D.flags.certFirst ~= true
	if first then
		Cast.flag("certFirst", true)
		if Cast.event("first_certificate", nil, { hollow = true }) == 0 then Cast.say("hollow", "Good evening. Hollow. I am from the Guild. Please don't get up.", { mood = "cold", anim = "bow" }) end
	end
	Cast.event("Closing", nil, { [who] = true })
	-- his word on the day is something he does, not a page: up to the counter, the pen, the stamp, and he turns the board round (client/Anim/day_stamp, client/DaySheet)
	local him = Cast.bring(who, "Customer")
	Cast.goal("closing_sheet", {}, "")
	local here = him and him.Parent
	local score = DaySheet.stars(Economy.scoreNow())
	local still = if not core and not first and who == "hollow" and DaySeven.laid(D.flags) > 0 and DaySeven.laid(D.flags) < 7 then "none" else nil -- nothing new: he opens it all the same, and we see what lies there and what is missing
	local case = core or still
	-- a new core first: that is what he comes for. Then what the day was worth. Only the first few seconds are waited for; the rest he does while the evening is already ours
	if here then
		if case then
			him:SetAttribute("Seven", case)
			Cast.anim(him, "seven")
			task.wait(DaySeven.SHOWN)
		else
			him:SetAttribute("Stars", score)
			Cast.anim(him, "stamp")
			task.wait(DaySheet.SHOWN)
		end
	end
	if core then
		D.flags.seven = D.flags.seven or {}
		D.flags.seven[core] = true
		State.patch({ flags = D.flags })
	end
	lastCert = Economy.certificate(first)
	Economy.dayDone = true
	Economy.newDay()
	local cert = lastCert
	local function verdict()
		local g = cert.grade
		Cast.say(who, `{g.title}. {if cert.remark ~= "" and #cert.remark < 90 then cert.remark else g.line}`, { actor = him, mood = if g.id == "legendary" or g.id == "splendid" then "proud" else "cold", anim = "stamped", wait = false })
		local a = cert.awards[1]
		if a and a.title and a.text then task.delay(4, function() Cast.toast("award", {}, `{a.title}! {a.text}`, "good", "star") end) end
		task.wait(DaySheet.LONG - DaySheet.SHOWN)
		if him.Parent and him:GetAttribute("Anim") == "stamped" then Cast.anim(him, "idle") end
	end
	if case then
		local n = DaySeven.laid(D.flags)
		if core then
			local fee = math.floor(Balance.sample("oak", D.stage) * 0.25 / 5 + 0.5) * 5
			Economy.coins(fee)
			Cast.toast("seven", { n = n, coins = fee }, "Cores for the Inspector: {n} of 7. +{coins}", "good", "star")
		else Cast.toast("seven_still", { n = n }, "Cores for the Inspector: {n} of 7", "info", "star") end
		local looked = D.flags.stillAt -- { how many lay there, how many evenings in a row }
		local before = if not core and looked and looked.n == n then looked.k else 0
		if not core then D.flags.stillAt = { n = n, k = before + 1 } State.patch({ flags = D.flags }) end
		if here and him.Parent then
			Cast.say(who, if core then DaySeven.word(core, n) elseif opening then DaySeven.TOMORROW else DaySeven.still(n, before), { actor = him, mood = if n >= 5 then "gentle" else "cold", anim = "sevened", wait = false })
			task.spawn(function()
				task.wait(DaySeven.LONG - DaySeven.SHOWN)
				if not him.Parent or him:GetAttribute("Anim") ~= "sevened" then return end
				Cast.anim(him, "idle")
				task.wait(0.5)
				if not him.Parent or Cast.actors[who] ~= him then return end
				him:SetAttribute("Stars", score)
				Cast.anim(him, "stamp")
				task.wait(DaySheet.SHOWN)
				if him.Parent and him:GetAttribute("Anim") == "stamp" then verdict() end
			end)
		end
	elseif here and him.Parent then task.spawn(verdict) end
	task.spawn(Save.write)
	evening(who)
end
-- ── the end ────────────────────────────────────────────────────────────────────────────────────────────────
local function ending()
	Game.setPhase("Ending")
	Cast.flag("finaleWon", true)
	Cast.event("ending")
	local f = D.flags
	Net.all("Cutscene", "Ending", { seconds = 75, wand = f.firstWand, creatures = f.allies or {}, day = D.day, sold = f.sold, duels = f.duels, vanished = Names.vanished })
	Cast.goal("ending", {}, "")
	for _, id in { "ambrose", "hollow" } do local p = Cast.actors[id] if p then Cast.actors[id] = nil p:Destroy() end end -- he is out there now
	local okD, eD = pcall(DayDoors.open, rng, D)
	if not okD then warn("[Game] the last picture: " .. tostring(eD)) end
	Cast.flag("endless", true)
	Economy.dayDone = true
	Save.write()
	waitReady("Tomorrow", nil, 240) -- film and credits run 89 s: the account of his shop must still be his to read after them (Hands 23:27; old PM)
	DayDoors.close()
	Cast.toast("endless", {}, "The shop opens tomorrow, as it does. There is still a lane full of dead lamps to light.", "good", "star")
end
local function finale()
	Game.setPhase("Finale")
	local f = D.flags
	local actor = Customers.hollowActor
	Customers.hollowActor = nil
	if actor and actor.Parent then
		actor:SetAttribute("Seven", "none")
		Cast.anim(actor, "seven")
		actor:SetAttribute("AnimT0", workspace:GetServerTimeNow() - DayHook[6].skip)
		Net.all("Cutscene", "Alone", { n = 6, at = actor.CFrame, actor = actor, seconds = DayHook[6].long })
		task.wait(DayHook[6].long)
		if actor.Parent then Cast.anim(actor, "idle") end
	end
	Net.all("Cutscene", "Hollow", { actor = actor, seconds = 6, sold = Customers.outcome == "sold" })
	task.wait(6)
	if actor and actor.Parent then -- he stays, and speaks. He was put away here and then walked in again from the end of the Lane: eighteen seconds of nothing at the turning point of the story (31 Dec)
		actor:SetAttribute("Seven", nil)
		if Cast.actors.hollow and Cast.actors.hollow ~= actor then Cast.actors.hollow:Destroy() end
		Cast.actors.hollow = actor
	end
	local won = Night.finale()
	Night.last = nil
	if won then return ending() end
	f.finaleTries = (f.finaleTries or 0) + 1
	State.patch({ flags = f })
	Economy.dayDone = true
	Economy.newDay()
	Cast.toast("finale_lost", {}, "He put the lamps out and left. The door still has our name on it. He will be back tomorrow, and so will we.", "bad", "skull")
	Save.write()
	task.wait(3)
	return nil
end
local function safely(name: string, fn)
	local ok, err = xpcall(fn, function(e) return tostring(e) .. "\n" .. debug.traceback() end)
	if not ok then
		warn(`[Game] {name}: {err}`)
		State.patch({ countdown = State.NIL, customer = State.NIL, mission = State.NIL, timer = State.NIL })
		task.wait(1)
	end
end
function Game.loop()
	while true do
		safely("Dawn", dawn)
		Customers.outcome = nil
		safely("Day", day)
		if Customers.outcome then
			safely("Finale", finale)
		else
			safely("Closing", closing)
			Game.setPhase("Night")
			if D.flags.opened ~= nil and D.day - D.flags.opened <= 1 and not D.flags.finaleWon and not D.flags.endless then -- the night between: nothing is left out there, for the first time
				safely("Night", function()
					State.patch({ jobs = {} })
					Cast.goal("night_before", {}, "The notice board is empty. He said tomorrow")
					Cast.toast("night_before", {}, "Nothing is left out there. For the first time the notice board is empty. Get some sleep: he said tomorrow.", "info", "moon")
					alone()
					task.wait(7)
				end)
			else safely("Night", Night.run) end
		end
	end
end
-- ── title ──────────────────────────────────────────────────────────────────────────────────────────────────
local host = nil :: Player?
local loadedSave, wantNew = nil :: any, nil :: boolean?
local begun = false
local idle, IDLE = false, 60 -- he who goes first has not walked or pressed anything for a minute, and somebody waits for him
local function pushTitle(ready: boolean)
	if begun then return end
	local s = loadedSave
	State.patch({ title = { host = host and Players.uid(host) or "", hostName = host and host.DisplayName or "", ready = ready, idle = idle, save = s and { day = s.day, stage = s.stage, chapter = s.stage, coins = s.coins, shop = Items.stages[s.stage or 1].name } or nil } })
end
local function begin()
	if begun or wantNew == nil then return end
	begun = true
	local fresh = wantNew or not loadedSave
	if fresh then
		if loadedSave then Save.archive(loadedSave) end
		Economy.fresh()
		if loadedSave and ((loadedSave.day or 0) >= 2 or (loadedSave.flags or {}).knows) then D.flags.knows = true end -- he has had a shop before: Pip asks whether he wants to be shown
		Patterns.check(true)
	else
		Economy.restore(loadedSave)
		Patterns.restore((loadedSave.flags or {}).patterns == nil)
	end
	Game.resumed = not fresh and not Economy.dayDone -- the same morning again
	State.patch({ title = State.NIL })
	require("./RankSign").start(host) -- his seal in the Guild, in his own shop too
	require("./GuildLetter").start()
	require("./WindowDesk").start()
	Gate.cover(nil)
	local t = 0
	while not Players.world and t < 60 do t += task.wait(0.1) end
	Cast.cart = Items.cart(D.upgrades)
	Maps.load(Cast.shop())
	dress()
	if Cast.onRoad() then -- stage 1 is the forest road; the lane behind the title is put away, and comes back when we move to town
		everyoneHome()
		task.delay(1.5, function() if Cast.onRoad() then Maps.unload("Street") end end)
	end
	Gate.settle({ Cast.shop() })
	Gate.lift()
	if fresh then
		Net.all("Cutscene", "Intro", { seconds = 9 })
		task.wait(8)
	else
		Cast.toast("welcome_back", { day = D.day }, "Day {day}. Welcome back.", "info", "book")
	end
	Game.loop()
end
local function setHost(p: Player)
	host, idle = p, false
	Players.touch(p)
	loadedSave = nil
	wantNew = nil
	pushTitle(false)
	local data, ok = Save.load(p.UserId)
	if host ~= p or begun then return end
	if type(data) == "table" then require(Shared.CraftLink).mend(data.wands) end -- wands of before 2 Jan: a knot is no gouge
	loadedSave = data
	if not ok then Cast.toast("save_locked", {}, "Your shop could not be fetched. You can play, but today will not be written down.", "bad", "book", { p }) end
	pushTitle(true)
	if wantNew ~= nil then begin() end
end
function Game.init()
	Cast.init()
	local l = Shared:FindFirstChild("Looks")
	if l then
		local ok, m = pcall(require, l)
		if ok then CaseGen.looks = m end
	end
	Players.home = function(p)
		local cf, key = Night.home(p)
		if cf then return cf, key end
		local i = 1
		for k, q in Players.list() do if q == p then i = (k - 1) % 4 + 1 end end
		if D.phase == "Title" then return Cast.spot("PlayerSpawn" .. i), "Street" end
		return wake(i) or Cast.spot("SpawnShop" .. i), Cast.shop()
	end
	Players.joined:Connect(function(p)
		if D.phase == "Title" then
			if not host then setHost(p) end
		else
			Cast.toast("joined", { player = p.DisplayName }, "{player} has arrived, slightly out of breath.", "info", "heart")
		end
	end)
	Players.left:Connect(function(p)
		if D.phase == "Title" and not begun then
			if p == host then
				host = nil
				Save.release()
				local nextOne = Players.list()[1]
				if nextOne then setHost(nextOne) end
			end
		else
			Cast.toast("left", { player = p.DisplayName }, "{player} has gone home.", "info", "heart")
			Save.write()
		end
	end)
	task.spawn(function() -- a friend does not wait for ever on the title page (front, 2 Jan)
		while not begun do
			task.wait(2)
			local away = D.phase == "Title" and host ~= nil and #Players.list() > 1 and not Players.awake(host :: Player, IDLE)
			if away ~= idle and not begun and D.title and D.title.ready then
				idle = away
				pushTitle(true)
			end
		end
	end)
	Net.on("Begin", function(p, d)
		if begun or type(d) ~= "table" then return end
		if d.take == true then -- a friend would rather open his own shop than wait: only while the first one is away, and only when he says so
			if idle and p ~= host and Players.info(p) and D.phase == "Title" and wantNew == nil then
				Save.release()
				setHost(p)
			end
			return
		end
		if p ~= host then return end
		if wantNew == nil then wantNew = d.newGame == true end
		if D.title and D.title.ready then begin() end
	end)
	Net.on("ReadyUp", function(p, on)
		Players.touch(p)
		if type(on) == "boolean" and Players.info(p) then Game.ready(p, on) end
	end)
	Net.on("RingBell", function(p)
		Players.touch(p)
		if Players.info(p) and D.phase == "Dawn" then Game.ready(p, true) end
	end)
end
-- THE FLICK-THROUGH (Jamie, 28 Dec 15:33: "a flick through on the left hand side where I can see all of the levels myself without having to play through the game").
-- Only the game's owner. Nothing is saved while he looks; "home" puts his own game back where it was. Client: client/Tour.
local tourHome: number? = nil
local function owner(p: Player): boolean
	return require("./Owner").is(p)
end
function Game.tour(p: Player, to: any)
	if not owner(p) then return end
	if to == "hall" then -- the test hall, a server of its own (server/HallTest). First everything back as it was, so that his own shop is what is written down when he leaves
		if tourHome then Game.tour(p, "home") end
		task.spawn(function() require("./HallTest").go(p) end)
		return
	end
	local roads = { road = 1, road2 = 2, road3 = 3 }
	local cart = nil
	if type(to) == "string" and roads[to] then to, cart = 1, roads[to] end
	-- a look at one night job (server/Night.tour: copies of everything, no save, the day goes on): "night:oak" ... "night:dragon"; any other choice ends it
	if type(to) == "string" and string.sub(to, 1, 6) == "night:" then
		task.spawn(function() Night.tour(p, string.sub(to, 7)) end)
		return
	end
	task.spawn(function() pcall(Night.tour, p, nil) end)
	if to == "home" then to = tourHome end
	if type(to) ~= "number" or not Items.stages[to] then return end
	local want = if to == 1 then cart or Items.cart(D.upgrades) else Cast.cart
	if to ~= D.stage or want ~= Cast.cart then
		if not tourHome then tourHome = D.stage end
		(Save :: any).hold = true
		Crafting.stopAll()
		Gate.cover(Items.stages[to].name)
		for who in table.clone(Cast.actors) do Cast.remove(who) end
		if Game.assistant then
			Game.assistant:Destroy()
			Game.assistant = nil
		end
		Economy.clearStock()
		local old, wasRoad = Cast.shop(), Cast.onRoad()
		Economy.applyStage(to)
		Cast.cart = want
		local new = Cast.shop()
		if wasRoad and to > 1 then Maps.load("Street") street() end
		if new ~= old then Maps.load(new) end
		dress()
		everyoneHome()
		if new ~= old then
			task.wait(0.5)
			Maps.unload(old)
		end
		if to == 1 then Maps.unload("Street") end
		Gate.settle({ new })
		Gate.lift()
	end
	if to == tourHome then
		tourHome = nil;
		(Save :: any).hold = false
	end
end
function Game.start()
	Cast.start()
	Net.on("Tour", function(p, to) Game.tour(p, to) end)
	local PS = game:GetService("Players")
	local function mark(p: Player)
		local yes = owner(p)
		pcall(function() print(`[Tour] {p.Name} {p.UserId}: made by {tostring(game.CreatorType)} {game.CreatorId}: test things {if yes then "ON" else "off"}`) end) -- so the log says why somebody has no LEVELS tab
		if yes then p:SetAttribute("TourOK", true) end
	end
	for _, p in PS:GetPlayers() do mark(p) end
	PS.PlayerAdded:Connect(mark)
	task.spawn(function()
		Meshes.wait(20)
		Maps.load("Street")
		Players.world = true
		street()
		Town.start()
	end)
end
return Game
