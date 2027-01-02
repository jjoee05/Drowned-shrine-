--!nonstrict
-- Coins, reputation, materials, wands in stock, upgrades, shop stages, the day's ledger, awards and the certificate. Owner: core.
local Shared = game:GetService("ReplicatedStorage").Shared
local Net = require(Shared.Net)
local Actor = require(Shared.Actor)
local Items = require(Shared.Items)
local ForgeMark = require(Shared.ForgeMark) -- the burnt rune shows on the wands on the counter (furnace, 28 Dec)
local Growth = require(Shared.ShopGrowth)
local Balance = require(Shared.Balance)
local WandMath = require(Shared.WandMath)
local Certificate = require(Shared.Story.Certificate)
local DayMakers = require(Shared.DayMakers)
local Papers = require(Shared.Story.Papers)
local State = require("./State")
local Save = require("./Save")
local Maps = require("./Maps")
local Players = require("./Players")
local Cast = require("./Cast")
local Economy = {}
Economy.day = nil :: any -- today's ledger
Economy.pendingStage = false -- the next shop is paid for; Game builds it when the moment is right
Economy.bought = {} :: { [string]: number } -- supplies today
local D = State.data
local function clamp(x, a, b) return math.max(a, math.min(b, x)) end
-- ── a fresh shop / a saved shop ────────────────────────────────────────────────────────────────────────────
function Economy.fresh()
	State.patch({ day = 0, stage = 1, chapter = 1, coins = 0, rep = 50, materials = { twig = 5, rope = 1 }, wands = {}, upgrades = {}, records = {}, order = State.NIL, flags = { chapterDay = 0, missions = {}, given = {}, taken = {}, darkWands = {}, grudges = {}, duels = 0, sold = 0, hollowCores = 0 }, shopName = "The Crooked Wand" })
	Economy.newDay()
end
local HALL = { "trade", "traded", "lastTrade", "case", "guild" }
Economy.hall = {} :: { [string]: any }
function Economy.restore(s: any)
	Economy.fresh()
	local flags = D.flags
	for k, v in s.flags or {} do flags[k] = v end
	local wands = {}
	for id, w in s.wands or {} do if Items.materials[w.wood] and Items.materials[w.core] then wands[id] = w end end
	local mats = {}
	for id, n in s.materials or {} do if Items.materials[id] and n > 0 then mats[id] = n end end
	local stage = clamp(s.stage or 1, 1, 6)
	State.patch({ day = s.day or 1, stage = stage, chapter = stage, coins = math.max(0, s.coins or 0), rep = clamp(s.rep or 50, 0, 100), materials = mats, wands = wands, upgrades = s.upgrades or {}, records = s.records or {}, order = s.order or State.NIL, flags = flags })
	Economy.dayDone = s.dayDone == true
	Economy.serial = s.serial or 0
	Economy.hall = {} -- what the Guild Hall wrote in this save: the shop carries it and never reads it. Without it the day's limit on coins would begin anew with every visit home
	for _, k in HALL do Economy.hall[k] = s[k] end
	Economy.pendingStage = s.pendingStage == true and stage < 6 -- paid for, not yet built: the next dawn builds it
	State.patch({ building = if Economy.pendingStage then stage + 1 else State.NIL })
	Economy.newDay()
end
Economy.dayDone = false -- closing time was reached: a reload goes on with the next dawn
Economy.serial = 0
function Economy.collect(): any
	if D.phase == "Title" or D.day < 1 then return nil end
	local r: any = { pendingStage = Economy.pendingStage or nil, day = D.day, dayDone = Economy.dayDone, stage = D.stage, coins = D.coins, rep = D.rep, materials = D.materials, wands = D.wands, upgrades = D.upgrades, records = D.records, order = D.order, flags = D.flags, serial = Economy.serial }
	for k, v in Economy.hall do r[k] = v end
	return r
end
function Economy.newDay()
	Economy.day = { takings = 0, costs = 0, bounty = 0, sold = 0, refused = 0, duels = 0, exploded = 0, customers = 0, happySum = 0, happyN = 0, best = nil, happiest = nil, stats = {}, down = 0, core = nil }
	Economy.bought = {}
	for _, p in Players.list() do -- THE PENNY WAND: a penny or two under the counter
		local held = Players.wandOf(p)
		if held and held.pattern == "acorn" and D.day % 3 == 0 then -- ACORN KNUCKLES: the one planted by the door
			Economy.give("oak", 1)
			Cast.toast("acorn_grew", {}, "The acorn by the door has been busy. There is a length of oak on the step.", "good", "wand")
		end
		if held and held.pattern == "penny" and D.day > 1 then
			local n = 1 + D.day % 2
			Economy.coins(n)
			Cast.toast("penny_found", {}, if n == 1 then "A penny under the counter. It was not there last night." else "Two pennies under the counter. They were not there last night.", "good", "coin")
			break
		end
	end
end
-- ── numbers ────────────────────────────────────────────────────────────────────────────────────────────────
-- what the wands people carry do for the shop (Items.patterns: gift). Two of one kind do no more than one
function Economy.carried(key: string): number
	local sum, seen = 0, {}
	for _, p in Players.list() do
		local w = Players.wandOf(p)
		local q = w and Items.pattern[w.pattern]
		if q and q.gift and q.gift[key] and not seen[q.id] then
			seen[q.id] = true
			sum += q.gift[key]
		end
	end
	return sum
end
function Economy.effect(key: string): number
	local sum = 0
	for _, u in Items.upgrades do
		if D.upgrades[u.id] and u.effect[key] then sum += u.effect[key] * (if u.repeatable then D.flags.lamps or 1 else 1) end
	end
	if D.flags.thirteen then sum += DayMakers.GIFT[key] or 0 end -- all the lamps of the Lane burn: people come, and they do not mind waiting
	sum += Economy.carried(key)
	local b = D.flags.boons
	if b and b.day == D.day and b[key] then sum += b[key] end
	return sum
end
-- something a customer left behind (server/Deeds): works like a small upgrade until the day is over. The same one twice does not add up to more than a good one
function Economy.boon(key: string, n: number)
	local b = D.flags.boons
	if not b or b.day ~= D.day then b = { day = D.day } end
	b[key] = math.min((b[key] or 0) + n, math.max(b[key] or 0, n * 1.5))
	D.flags.boons = b
	State.patch({ flags = D.flags })
end
function Economy.coins(n: number, kind: string?)
	n = math.floor(n + 0.5)
	if n == 0 then return end
	State.patch({ coins = math.max(0, D.coins + n) })
	if n > 0 then
		if kind ~= "pay" and kind ~= "bounty" then Economy.day.takings += n end
	else
		Economy.day.costs -= n
	end
	Save.dirty = true
end
function Economy.rep(n: number) State.patch({ rep = clamp(math.floor((D.rep + n) * 10 + 0.5) / 10, 0, 100) }) end
function Economy.stat(p: any, key: string, n: number, how: string?)
	if not p then return end
	local name = p.DisplayName
	local s = Economy.day.stats[name]
	if not s then
		s = {}
		Economy.day.stats[name] = s
	end
	n = math.floor(n * 10 + 0.5) / 10
	if how == "max" then s[key] = math.max(s[key] or 0, n) else s[key] = (s[key] or 0) + n end
end
-- ── materials ──────────────────────────────────────────────────────────────────────────────────────────────
function Economy.give(id: string, n: number)
	if not Items.materials[id] or id == "none" then return end
	D.materials[id] = math.max(0, (D.materials[id] or 0) + n)
	if D.materials[id] == 0 then D.materials[id] = nil end
	State.patch({ materials = D.materials })
end
-- the same, for what is found on a walk or given as thanks: a little later it says what it is good for, once for all that came together, and only if it is good for something new (Shared/Luck)
local gifts = nil
function Economy.gift(id: string, n: number)
	local Luck = require(Shared.Luck)
	local first = gifts == nil
	gifts = gifts or Luck.had(D)
	Economy.give(id, n)
	if not first then return end
	task.delay(4, function()
		local good = Luck.brought(gifts, D)
		gifts = nil
		if good then Cast.toast("haul_luck", {}, good, "good", "star") end
	end)
end
function Economy.has(cost: { [string]: number }): (boolean, string?)
	for id, n in cost do if (D.materials[id] or 0) < n then return false, id end end
	return true
end
function Economy.take(cost: { [string]: number }): boolean
	if not Economy.has(cost) then return false end
	for id, n in cost do
		local left = D.materials[id] - n
		D.materials[id] = if left > 0 then left else nil
	end
	State.patch({ materials = D.materials })
	return true
end
-- ── wands ──────────────────────────────────────────────────────────────────────────────────────────────────
local shown: { [number]: { part: BasePart, id: string } } = {}
local function showStock()
	-- the six best wands lie about the shop
	local list = {}
	for _, w in D.wands do if not w.keep then table.insert(list, w) end end
	table.sort(list, function(a, b) return if a.grade ~= b.grade then a.grade > b.grade else a.id < b.id end)
	for i = 1, 6 do
		local w, cur = list[i], shown[i]
		if cur and (not w or cur.id ~= w.id or not cur.part.Parent) then
			cur.part:Destroy()
			shown[i] = nil
		end
		if w and not shown[i] then
			local cf = Maps.marker("Stock" .. i, Cast.shop())
			if cf then shown[i] = { id = w.id, part = Actor.spawn(Items.wandModel(w), cf, { Look = { groups = {}, colors = {}, scale = 1, mark = ForgeMark.look(w) }, WandId = w.id }, nil, "StockWand") } end
		end
	end
end
function Economy.clearStock()
	for i, s in shown do
		s.part:Destroy()
		shown[i] = nil
	end
end
function Economy.refreshStock() showStock() end
function Economy.wandId(): string
	Economy.serial += 1
	return `w{D.day}_{Economy.serial}`
end
function Economy.addWand(w: any)
	D.wands[w.id] = w
	State.patch({ wands = D.wands })
	showStock()
end
function Economy.removeWand(id: string): any
	local w = D.wands[id]
	if not w then return nil end
	D.wands[id] = nil
	Players.dropWand(id)
	State.patch({ wands = D.wands })
	showStock()
	return w
end
function Economy.record(r: any)
	table.insert(D.records, 1, r)
	while #D.records > 40 do table.remove(D.records) end
	State.patch({ records = D.records })
end
-- ── shopping ───────────────────────────────────────────────────────────────────────────────────────────────
function Economy.upgradeCost(id: string): number
	local u = Items.upgrade[id]
	return Balance.upgradeCost(u, if u.repeatable then D.flags.lamps or 0 else 0)
end
function Economy.nextStageCost(): number?
	local s = Items.stages[D.stage + 1]
	return s and s.cost
end
local function deny(p, key, text) Cast.toast(key, {}, text, "bad", "coin", { p }) end
function Economy.buy(p: Player, id: any): boolean
	if type(id) ~= "string" then return false end
	if D.phase ~= "Closing" and D.phase ~= "Dawn" then
		deny(p, "shop_closed", "The catalogue is only taken out before opening and after closing.")
		return false
	end
	if id == "stage" then
		local cost = Economy.nextStageCost()
		if not cost or Economy.pendingStage then return false end
		local ok, why = Growth.canBuy(D, Items.stages) -- the story finds the room first (Shared/ShopGrowth), then coins build it
		if not ok and why == "hidden" then
			deny(p, "room_hidden", Growth.next(D, Items.stages).say)
			return false
		end
		if D.coins < cost then
			deny(p, "too_dear", "Not enough coins yet.")
			return false
		end
		Economy.coins(-cost)
		Economy.pendingStage = true
		State.patch({ building = D.stage + 1 }) -- the catalogue shows the room as ordered; over as soon as the stage gets there
		Cast.toast("stage_bought", { player = p.DisplayName, shop = Items.stages[D.stage + 1].name }, "{player} has signed for {shop}!", "good", "key")
		return true
	end
	local sup = Items.supply[id]
	if sup then
		if D.stage < sup.stage or (Economy.bought[id] or 0) >= sup.max then
			deny(p, "sold_out", "None left today.")
			return false
		end
		if D.coins < sup.cost then
			deny(p, "too_dear", "Not enough coins yet.")
			return false
		end
		Economy.bought[id] = (Economy.bought[id] or 0) + 1
		Economy.coins(-sup.cost)
		Economy.give(sup.mat, sup.n)
		State.patch({ bought = Economy.bought })
		Net.all("Sound", "coin")
		return true
	end
	local u = Items.upgrade[id]
	if not u or D.stage < u.stage or (D.upgrades[id] and not u.repeatable) or u.only and D.stage ~= u.only or u.after and not D.upgrades[u.after] then return false end
	local cost = Economy.upgradeCost(id)
	if D.coins < cost then
		deny(p, "too_dear", "Not enough coins yet.")
		return false
	end
	Economy.coins(-cost)
	D.upgrades[id] = true
	if u.repeatable then
		D.flags.lamps = (D.flags.lamps or 0) + 1
		State.patch({ flags = D.flags })
	end
	State.patch({ upgrades = D.upgrades })
	if u.effect.rep then Economy.rep(u.effect.rep) end
	Players.maxHp = 100 + Economy.effect("hp")
	Players.restoreAll()
	if string.sub(id, 1, 4) == "cart" then Cast.toast("cart_paid", { item = u.name }, "{item}: paid for. It's on its way.", "good", "star") -- it comes when whoever is here has gone
	else Cast.toast("upgrade_bought", { player = p.DisplayName, item = u.name }, "{item}: ours now.", "good", "star") end
	Net.all("Sound", "coin")
	return true
end
-- ── the certificate ────────────────────────────────────────────────────────────────────────────────────────
local extraAwards = {} -- from last night's mission
function Economy.award(playerName: string, title: string, text: string?) table.insert(extraAwards, { id = "night", player = playerName, title = title, text = text or "" }) end
function Economy.scoreNow(): number -- what today comes to so far
	local L = Economy.day
	return Balance.score({ sold = L.sold, customers = L.customers, best = if L.best then L.best.grade else 0, duels = L.duels, exploded = L.exploded, happy = if L.happyN > 0 then L.happySum / L.happyN else 0.3 })
end
function Economy.certificate(first: boolean?, quiet: boolean?): any -- quiet: one line. Else the inspector has it on his board (server/Game: the page is not opened any more)
	local L = Economy.day
	local flags = D.flags
	local score = Economy.scoreNow()
	local pay = Balance.pay(D.stage, score, Economy.effect("pay"))
	flags.remarks = flags.remarks or {}
	local names = {}
	for _, p in Players.list() do
		table.insert(names, p.DisplayName)
		Economy.stat(p, "idle", 0)
	end
	local who = names[math.max(1, math.ceil(Cast.rng() * #names))] or "you"
	local facts = { name = who, best = L.best and L.best.name, sold = L.sold, duels = if L.duels > 0 then L.duels else nil, exploded = if L.exploded > 0 then L.exploded else nil, down = if L.down > 0 then L.down else nil, core = L.core, n = #names, hour = 6 }
	local ok, remark, rid = pcall(Certificate.remark, D.day, D.chapter, facts, flags.remarks)
	if not ok then remark, rid = "", "" end
	if rid and rid ~= "" then flags.remarks[rid] = true end
	local awards = {}
	local ok2, a = pcall(Certificate.pickAwards, Cast.rng, L.stats, 4)
	if ok2 then awards = a else warn("[Economy] awards: " .. tostring(a)) end
	for _, e in extraAwards do table.insert(awards, 1, e) end
	extraAwards = {}
	while #awards > 6 do table.remove(awards) end
	local g = Certificate.gradeFor(score)
	local over = flags.endless == true -- after the end Constable Brack signs, with more enthusiasm than spelling
	local cert = {
		day = D.day, date = Papers.today(D.day).text, stage = D.stage, shop = D.shopName, takings = L.takings, costs = L.costs, pay = pay, bounty = L.bounty, sold = L.sold, refused = L.refused,
		served = L.customers, duels = L.duels, exploded = L.exploded, bestWand = L.best and { name = L.best.name, tier = L.best.tier, grade = L.best.grade, maker = L.best.maker, no = L.best.no }, happiest = L.happiest,
		grade = { id = g.id, title = g.title, line = g.line }, score = score, awards = awards, remark = if over then "" else remark, letterhead = if over then "The Crookwick Watch" else Certificate.letterhead,
		signature = if over then "M. Brack, Constable" else Certificate.signature or "Vesper Hollow", hand = if over then "round" else "hook", players = names, first = first == true,
	}
	State.patch({ flags = flags })
	Economy.coins(pay, "pay")
	Cast.toast("day_done", { sold = L.sold, coins = L.takings + L.bounty + pay }, "Today: {sold} sold, {coins} coins", "good", "coin")
	return cert
end
-- ── moving house ───────────────────────────────────────────────────────────────────────────────────────────
function Economy.applyStage(stage: number)
	State.patch({ stage = stage, chapter = stage, building = State.NIL }) -- it stands: from now on we save for the next one (it stayed "on its way" for ever, and nothing was saved for after the move to town)
	Economy.pendingStage = false
	D.flags.chapterDay = if D.phase == "Dawn" then 1 else 0 -- bought in the morning: today is the first day of the chapter
	State.patch({ flags = D.flags })
end
function Economy.start()
	Players.stat = Economy.stat
	Save.collect = Economy.collect
	Net.on("BuyUpgrade", function(p, id)
		Players.touch(p)
		if Players.info(p) then Economy.buy(p, id) end
	end)
end
return Economy
