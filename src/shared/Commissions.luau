--!nonstrict
-- The Guild's three orders a day (talk/11_GUILD_HALL.md, change 6). Pure: no Roblox globals. Owner: craft.
-- The same three in every hall, so friends can talk about them; "first" is counted per hall. Nothing is rolled for the player: an order is brought or it is not.
--   C.day(now) -> n                       now = os.time() (UTC); the board turns over at midnight UTC.   C.left(now) -> seconds until it does
--   C.orders(day) -> { order, order, order }   easy, middling, hard. order = { id, day, slot = 1..3, wood, core = family|nil, given = true|nil, grade, tier, purse, rank, from, title, text }
--   C.fits(order, wand) -> ok, why        why = { { key = "wood"|"core"|"given"|"grade", ok, text } } in the order to show them on the card
--   C.board(day) -> board                 what one hall remembers: { day, won = { [orderId] = userId } }
--   C.bring(board, ledger, order, uid, wand, now) -> result | nil, reason
--        ledger = that player's own saved list, { [orderId] = day }: once per order for each account, in whatever hall. bring() writes to board and ledger and prunes old days.
--        result = { first, coins, purse, rank }: coins = the wand's honest worth (everyone), purse = on top, first in this hall only. The caller takes the wand and pays IN ONE WRITE.
--        reason = "old" | "done" | "story" | "unfit"
--   C.settle(save, board, orderId, wandId, uid, now) -> newSave, log | nil, reason     the whole thing on a COPY of a save ({ coins, wands = { [id] = wand }, guild }): nothing given is touched.
--        Write newSave; only if that is safe call C.won(board, log). newSave.guild = { rank = points, orders = ledger }. reason may also be "gone" (no such order or wand)
--   C.offer(save, order) -> { { id, wand, ok, why } }   his wands for this order: those that answer it, the least dear first, six at most; if none does, the one that comes nearest. {} = nothing near
--   C.view(board, save, now, nameOf) -> what the board in the hall is told: { left, cap = most an order pays this shop | nil, orders = { order + { won = name|nil, done = true|nil, offer = C.offer(..) } } }
-- A wand somebody traded for counts: that is the point of the table. It is used up, so it counts once.
local Items = require("./Items")
local WandMath = require("./WandMath")
local C = {}
local DAY = 86400
C.ledgerDays = 7
-- the most one order pays a shop of this size, worth and purse together: about half of what the next shop costs. Without it a fine wand handed across the trading table
-- and carried to the Clerk would buy a beginner his next two shops in a minute, round the day's limit on coins (Shared/TradeRules). From two floors up there is no limit
C.CAP = { 30, 120, 300, 600 }
function C.cap(save) return C.CAP[math.max(1, math.min(6, tonumber(save and save.stage) or 1))] end
local function family(id) -- the gift, the theft and the plain thing are one core to whoever orders it
	return (string.gsub(string.gsub(id, "_given$", ""), "_taken$", ""))
end
C.family = family
C.coreName = {
	feather = "an owl feather", whisker = "a troll whisker", unicorn = "a unicorn hair", serpent = "a serpent scale", phoenix = "a phoenix plume",
	dragon_cinder = "a cinder heartstring", dragon_tempest = "a tempest heartstring", dragon_pale = "a pale heartstring",
}
local GIFT = { whisker = true, unicorn = true } -- cores that exist both given and taken, early enough to ask for kindly
-- skill = how well a player must work for the grade asked to be in reach with the plainest shape; rank = guild rank earned, one more for being first
-- no wood and no core stands in two slots: one board never asks for the same thing twice
C.slots = {
	{ skill = 0.7, rank = 1, woods = { "twig", "ash", "birch" } },
	{ skill = 0.78, rank = 2, woods = { "oak", "willow", "heartwood" }, cores = { "feather", "whisker", "unicorn" } },
	{ skill = 0.86, rank = 4, woods = { "yew", "stormpine", "emberwood", "ghostwood" }, cores = { "serpent", "phoenix", "dragon_cinder", "dragon_tempest", "dragon_pale" } },
}
local FROM = {
	{ { "The night ferry", "The last one went overboard. So did the ferryman, briefly." }, { "The lamplighter's boy", "He is learning. Nothing that matters if it snaps." }, { "The Lane's baker", "For the top shelf of the oven. Do not ask about the old one." }, { "A schoolroom", "It will be dropped. It will be dropped a great deal." } },
	{ { "The bell-ringers", "Eight of them, one wand, and a rota nobody can read." }, { "A ship's doctor", "She sails on the morning tide and she does not wait." }, { "The clockmender", "It must not argue with the clocks. The last one argued." }, { "A bride's grandmother", "It is a present. She will know if it is a poor one." } },
	{ { "The Guild's own vault", "For the case by the hearth, where everyone will look at it." }, { "A lady in a closed carriage", "She gave no name. She gave the purse in advance." }, { "The lighthouse at the Point", "The old light failed. This is instead of the light." }, { "A retired duellist", "He says it is for the wall. Nobody believes him." } },
}
function C.day(now) return math.floor(now / DAY) end
function C.left(now) return DAY - now % DAY end
local function rng(seed) -- small, and the same on every server
	local s = (seed * 7919 + 104729) % 2147483646 + 1
	return function(n)
		s = (s * 48271) % 2147483647
		return math.floor(s / 2147483647 * n) + 1
	end
end
-- a shuffled pack dealt one a day: everything comes round before anything comes twice, and never the same two days running
local function deck(n, cycle, salt)
	local r, t = rng(cycle * 31 + salt), {}
	for i = 1, n do t[i] = i end
	for i = n, 2, -1 do
		local j = r(i)
		t[i], t[j] = t[j], t[i]
	end
	return t
end
local function deal(list, day, salt)
	local n = #list
	local cycle, k = math.floor(day / n), day % n + 1
	local t = deck(n, cycle, salt)
	if n > 2 and t[1] == deck(n, cycle - 1, salt)[n] then t[1], t[2] = t[2], t[1] end
	return list[t[k]]
end
local function reach(wood, core, skill) -- the grade a steady hand gets from this wood and the plainest core that answers the order
	local worst = nil
	for _, id in Items.cores do
		if (core == nil and id == "feather") or (core ~= nil and family(id) == core) then
			local cap = WandMath.preview({ wood = wood, core = id, rune = "none", pattern = Items.patterns[1].id }).maxGrade
			if worst == nil or cap < worst then worst = cap end
		end
	end
	return (worst or 0) * (0.3 + 0.7 * skill ^ 0.9)
end
local STEPS = { 20, 40, 60, 78, 92 } -- where WandMath.tier turns
local function round5(x) return math.floor(x / 5 + 0.5) * 5 end
function C.orders(day)
	local out = {}
	for i, slot in ipairs(C.slots) do
		local core = if slot.cores then deal(slot.cores, day, i * 100 + 7) else nil
		local wood = deal(slot.woods, day, i * 100)
		local grade, best = STEPS[1], reach(wood, core, slot.skill)
		for _, g in ipairs(STEPS) do if g <= best then grade = g end end
		local given = if core and GIFT[core] and rng(day * 13 + i)(3) == 1 then true else nil
		local who = deal(FROM[i], day, i * 100 + 13)
		local tier = WandMath.tier(grade)
		local o = { id = "c" .. day .. "_" .. i, day = day, slot = i, wood = wood, core = core, given = given, grade = grade, tier = tier, rank = slot.rank, from = who[1] }
		o.purse = round5(10 + 1.5 * WandMath.value({ grade = grade }))
		o.title = "Wanted: " .. string.lower(Items.materials[wood].name) .. (if core then " with " .. C.coreName[core] else "") .. ", " .. string.lower(tier) .. (if grade < 92 then " or better" else "")
		o.text = who[2] .. (if given then " The core must have been given, not taken." else "")
		out[i] = o
	end
	return out
end
-- a wand that answers this order, for the owner's test mode only: nobody else is ever given one. nil if there is none
function C.fitting(order, id)
	for _, core in ipairs(if order.core then Items.cores else { "none", "feather" }) do
		if not order.core or C.family(core) == order.core then
			for _, pattern in ipairs({ "twig", "acorn", "duel" }) do
				local w = WandMath.make({ id = id, wood = order.wood, core = core, rune = "spark", pattern = pattern, maker = "the Guild", scores = { carve = 1, core = 1, bind = 1, flick = 1 } })
				if C.fits(order, w) then return w end
			end
		end
	end
	return nil
end
function C.fits(order, wand)
	local m = Items.materials
	local why, all = {}, true
	local function need(key, ok, text)
		table.insert(why, { key = key, ok = ok, text = text })
		if not ok then all = false end
	end
	local has = wand.core or "none"
	need("wood", wand.wood == order.wood, m[order.wood].name)
	if order.core then need("core", family(has) == order.core, string.upper(string.sub(C.coreName[order.core], 1, 1)) .. string.sub(C.coreName[order.core], 2)) end
	if order.given then need("given", m[has] ~= nil and m[has].given == true, "Given, not taken") end
	need("grade", type(wand.grade) == "number" and wand.grade >= order.grade, order.tier .. (if order.grade < 92 then " or better" else ""))
	return all, why
end
function C.board(day) return { day = day, won = {} } end
function C.bring(board, ledger, order, uid, wand, now)
	local today = C.day(now)
	if order.day ~= today or board.day ~= today then return nil, "old" end
	if ledger[order.id] then return nil, "done" end
	if wand.story or wand.keep then return nil, "story" end
	if not C.fits(order, wand) then return nil, "unfit" end
	local first = board.won[order.id] == nil
	if first then board.won[order.id] = uid end
	for id, d in pairs(table.clone(ledger)) do if type(d) ~= "number" or d < today - C.ledgerDays then ledger[id] = nil end end
	ledger[order.id] = today
	return { first = first, coins = WandMath.value(wand), purse = if first then order.purse else 0, rank = order.rank + (if first then 1 else 0) }
end
local function copy(t)
	if type(t) ~= "table" then return t end
	local o = {}
	for k, v in pairs(t) do o[k] = copy(v) end
	return o
end
function C.settle(save, board, orderId, wandId, uid, now)
	local order = nil
	for _, o in ipairs(C.orders(board.day)) do if o.id == orderId then order = o end end
	local wand = save.wands and save.wands[wandId]
	if not order or not wand then return nil, "gone" end
	local new = copy(save)
	local g = if type(new.guild) == "table" then new.guild else {}
	g.orders = if type(g.orders) == "table" then g.orders else {}
	local r, why = C.bring({ day = board.day, won = table.clone(board.won) }, g.orders, order, uid, wand, now)
	if not r then return nil, why end
	local cap = C.cap(save)
	if cap then
		r.coins = math.min(r.coins, cap)
		r.purse = math.min(r.purse, cap - r.coins)
	end
	g.rank = (tonumber(g.rank) or 0) + r.rank
	new.guild = g
	new.wands[wandId] = nil
	new.coins = (new.coins or 0) + r.coins + r.purse
	new.lastCommission = orderId
	return new, { id = orderId, uid = uid, wand = wandId, first = r.first, coins = r.coins, purse = r.purse, rank = r.rank }
end
function C.won(board, log) if log.first then board.won[log.id] = log.uid end end
function C.offer(save, order)
	local yes, near, most = {}, nil, 0
	for id, w in pairs(save and save.wands or {}) do
		if not (w.keep or w.story) then
			local ok, why = C.fits(order, w)
			local n = 0
			for _, y in ipairs(why) do if y.ok then n = n + 1 end end
			local e = { id = id, wand = w, ok = ok, why = why }
			if ok then table.insert(yes, e)
			elseif why[1].ok or (order.core and why[2].ok) then -- a good grade alone is not near
				if n > most or (n == most and near and ((w.grade or 0) > (near.wand.grade or 0) or ((w.grade or 0) == (near.wand.grade or 0) and id < near.id))) then near, most = e, n end
			end
		end
	end
	table.sort(yes, function(a, b)
		if a.wand.grade ~= b.wand.grade then return a.wand.grade < b.wand.grade end
		return a.id < b.id
	end)
	for i = #yes, 7, -1 do yes[i] = nil end
	if #yes == 0 and near then return { near } end
	return yes
end
function C.view(board, save, now, nameOf)
	local done = save and type(save.guild) == "table" and save.guild.orders or {}
	local v = { left = C.left(now), cap = C.cap(save), orders = C.orders(board.day) }
	for _, o in ipairs(v.orders) do
		local w = board.won[o.id]
		o.won = if w then nameOf(w) or "somebody who has gone home" else nil
		o.done = if done[o.id] then true else nil
		local _, needs = C.fits(o, {}) -- the words on the card, in the order of `why`
		o.needs = {}
		for k, y in ipairs(needs) do o.needs[k] = y.text end
		o.offer = if o.done then {} else C.offer(save, o)
	end
	return v
end
return C
