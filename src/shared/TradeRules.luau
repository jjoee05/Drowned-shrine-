--!nonstrict
-- THE TRADING TABLE'S LAW (talk/11_GUILD_HALL.md, "not to be argued with"). Pure: no Roblox, no clock of its own. Owner: hands. Test: tools/tests/hall_trade.
-- A DEAL is two people and what each has laid on the cloth. Whoever holds it (server/Trade) gives every press to Rules.act and the time to Rules.tick; nothing else may touch it.
--   Rules.new(id, uidA, uidB, now) → deal
--   Rules.act(deal, uid, action, payload, saves, now) → ok, why?      saves = { [uid] = save } as they are NOW
--       "lay" { kind = "wand"|"mat"|"coins", id?, n }  n is how many shall lie there, 0 takes it back      "seal" { rev }      "pull"  (takes the seal back; stops the count)      "leave"
--   Rules.tick(deal, saves, now) → "swap" once, when both seals have stood three seconds and everything is still there. Then: change = Rules.change(...), write BOTH saves or neither, Rules.done(deal, ok)
--   Rules.view(deal, uid, saves) → what that player's screen is told. Both sides, whole, always
-- A save here is the table of server/Economy.collect: coins, materials, wands, serial, stage; and trade = { day, out }, which is ours.
local Items = require("./Items")
local Story = require("./WandStory")
local Rules = {}
Rules.SLOTS = 6 -- kinds of things on one side of the cloth, coins not counted
Rules.COOL = 3 -- seconds in which either can still pull back
Rules.FRESH = 0.8 -- a cloth that has just changed cannot be sealed: nobody swaps a thing under a finger already on its way down
Rules.WANDS, Rules.STACK, Rules.COINS = 60, 999, 9999999 -- what a bag can hold
Rules.OUT = { 100, 200, 400, 800, 1500, 2500 } -- coins one may give away in a day, by the size of his shop
local function whole(n) return type(n) == "number" and n == n and n >= 0 and n <= 1e7 and n == math.floor(n) end
function Rules.day(now: number): number return now // 86400 end
function Rules.outLeft(save, now: number): number
	local t = save.trade
	local out = if type(t) == "table" and t.day == Rules.day(now) then t.out or 0 else 0
	return math.max(0, Rules.OUT[math.clamp(save.stage or 1, 1, 6)] - out)
end
-- may this thing ever lie on the cloth? Story things may not: what a legend gave, a wand that is kept
function Rules.material(id): (boolean, string?)
	local m = type(id) == "string" and id ~= "none" and Items.materials[id]
	if not m then return false, "There is no such thing" end
	if m.given then return false, "It was given to you. It stays with you" end
	if m.story then return false, "It belongs to the story" end
	return true
end
function Rules.wand(w): (boolean, string?)
	if type(w) ~= "table" then return false, "You have no such wand" end
	if w.keep or w.story then return false, "That one stays with you" end
	return true
end
local function side(uid) return { uid = uid, coins = 0, wands = {}, mats = {}, sealed = false } end
function Rules.new(id: string, a: string, b: string, now: number)
	assert(a ~= b, "nobody trades with himself")
	return { id = id, rev = 1, at = now, state = "open", sides = { side(a), side(b) } }
end
function Rules.side(deal, uid) for i, s in deal.sides do if s.uid == uid then return s, deal.sides[3 - i] end end return nil end
local function count(t) local n = 0 for _ in t do n += 1 end return n end
local function slots(s) return count(s.wands) + count(s.mats) end
Rules.slots = slots
local function touched(deal, now) -- anything changes: both seals are off, and what was seen before counts for nothing
	deal.rev += 1
	deal.at = now
	deal.state = "open"
	deal.both = nil
	for _, s in deal.sides do s.sealed = false end
end
local function off(deal, why, who) deal.state, deal.why, deal.who = "off", why, who end
-- can he really give this, and can the other really take it? Asked when it is laid down, when it is sealed, and once more in the moment of the swap
local function give(s, save, now): (boolean, string?)
	if type(save) ~= "table" then return false, "Gone from the table" end
	if s.coins > (save.coins or 0) then return false, "Not enough coins" end
	if s.coins > Rules.outLeft(save, now) then return false, "That is more coins than one may hand over in a day" end
	for id, n in s.mats do
		local ok, why = Rules.material(id)
		if not ok then return false, why end
		if n > ((save.materials or {})[id] or 0) then return false, "You have not got that many" end
	end
	for id in s.wands do
		local ok, why = Rules.wand((save.wands or {})[id])
		if not ok then return false, why end
	end
	return true
end
local function take(s, other, save): (boolean, string?)
	if type(save) ~= "table" then return false, "Gone from the table" end
	if (save.coins or 0) - s.coins + other.coins > Rules.COINS then return false, "The purse is full" end
	if count(save.wands or {}) - count(s.wands) + count(other.wands) > Rules.WANDS then return false, "No room for another wand" end
	for id, n in other.mats do if ((save.materials or {})[id] or 0) - (s.mats[id] or 0) + n > Rules.STACK then return false, "No room for more of those" end end
	return true
end
function Rules.check(deal, saves, now): (boolean, string?, string?)
	local a, b = deal.sides[1], deal.sides[2]
	for _, q in { { a, b }, { b, a } } do
		local ok, why = give(q[1], saves[q[1].uid], now)
		if not ok then return false, why, q[1].uid end
		ok, why = take(q[1], q[2], saves[q[1].uid])
		if not ok then return false, why, q[1].uid end
	end
	return true
end
function Rules.act(deal, uid, action, d, saves, now): (boolean, string?)
	local s, o = Rules.side(deal, uid)
	if not s then return false, "You are not at this table" end
	if deal.state == "writing" then return false, "Too late: it is being written down" end
	if deal.state == "done" or deal.state == "off" then return false, "This table is cleared" end
	d = if type(d) == "table" then d else {}
	if action == "leave" then
		off(deal, "left", uid)
		return true
	elseif action == "pull" then
		if not s.sealed then return false, "There is no seal of yours on it" end
		s.sealed = false
		deal.state, deal.both = "open", nil
		return true
	elseif action == "seal" then
		if d.rev ~= deal.rev then return false, "Look again: it has changed" end
		if now - deal.at < Rules.FRESH then return false, "Look again: it has changed" end
		if s.sealed then return false, "Your seal is on it" end
		if s.coins + o.coins + slots(s) + slots(o) == 0 then return false, "There is nothing on the cloth" end
		local ok, why = Rules.check(deal, saves, now)
		if not ok then return false, why end
		s.sealed = true
		if o.sealed then deal.state, deal.both = "cooling", now end
		return true
	elseif action == "lay" then
		local save = saves[uid]
		if type(save) ~= "table" then return false, "Gone from the table" end
		if d.kind == "coins" then
			if not whole(d.n) then return false, "That is no number" end
			if d.n == s.coins then return true end
			if d.n > (save.coins or 0) then return false, "Not enough coins" end
			if d.n > Rules.outLeft(save, now) then return false, "That is more coins than one may hand over in a day" end
			s.coins = d.n
		elseif d.kind == "mat" then
			if not whole(d.n) then return false, "That is no number" end
			local ok, why = Rules.material(d.id)
			if not ok then return false, why end
			if d.n == (s.mats[d.id] or 0) then return true end
			if d.n > ((save.materials or {})[d.id] or 0) then return false, "You have not got that many" end
			if not s.mats[d.id] and slots(s) >= Rules.SLOTS then return false, "The cloth is full on your side" end
			s.mats[d.id] = if d.n > 0 then d.n else nil
		elseif d.kind == "wand" then
			if type(d.id) ~= "string" then return false, "You have no such wand" end
			local on = d.n ~= 0
			if (s.wands[d.id] ~= nil) == on then return true end
			if on then
				local ok, why = Rules.wand((save.wands or {})[d.id])
				if not ok then return false, why end
				if slots(s) >= Rules.SLOTS then return false, "The cloth is full on your side" end
			end
			s.wands[d.id] = if on then true else nil
		else
			return false, "That does not belong on the cloth"
		end
		touched(deal, now)
		return true
	end
	return false, "Nobody does that at this table"
end
-- asked all the time. A thing that has gone from a bag meanwhile (sold, lost) breaks the seals; the three seconds are counted here and nowhere else
function Rules.tick(deal, saves, now): string?
	if deal.state ~= "open" and deal.state ~= "cooling" then return nil end
	for _, s in deal.sides do
		if type(saves[s.uid]) ~= "table" then
			off(deal, "left", s.uid)
			return nil
		end
	end
	local a, b = deal.sides[1], deal.sides[2]
	if not (a.sealed or b.sealed) then return nil end
	local ok, why, who = Rules.check(deal, saves, now)
	if not ok then
		touched(deal, now)
		deal.broke = { why = why, who = who }
		return nil
	end
	if a.sealed and b.sealed and deal.both and now - deal.both >= Rules.COOL then
		deal.state = "writing" -- from here nobody can touch it
		return "swap"
	end
	return nil
end
local function copy(t) local r = {} for k, v in t or {} do r[k] = if type(v) == "table" then copy(v) else v end return r end
-- the two saves as they will be. New tables: the old ones are untouched, so throwing these away is the same as nothing having happened
function Rules.change(deal, saves, now, names): (any, any, any) -- names = { [uid] = display name }: written on each wand that changes hands (WandStory)
	local ok, why = Rules.check(deal, saves, now)
	if not ok then return nil, why end
	local new, log = {}, { id = deal.id, at = now, sides = {} }
	for i, s in deal.sides do
		local v = copy(saves[s.uid])
		v.materials, v.wands = v.materials or {}, v.wands or {}
		local left = Rules.outLeft(v, now)
		v.coins = (v.coins or 0) - s.coins
		v.trade = { day = Rules.day(now), out = Rules.OUT[math.clamp(v.stage or 1, 1, 6)] - left + s.coins }
		for id, n in s.mats do v.materials[id] = if v.materials[id] > n then v.materials[id] - n else nil end
		log.sides[i] = { uid = s.uid, coins = s.coins, mats = copy(s.mats), wands = {} }
		for id in s.wands do
			table.insert(log.sides[i].wands, copy(v.wands[id]))
			v.wands[id] = nil
		end
		new[s.uid] = v
	end
	for i, s in deal.sides do
		local v, got = new[s.uid], log.sides[3 - i]
		v.coins += got.coins
		for id, n in got.mats do v.materials[id] = (v.materials[id] or 0) + n end
		for _, w in got.wands do -- two shops both have a "w3_12": in the new bag it gets a number of that bag
			w = copy(w)
			if names then Story.passed(w, names[deal.sides[3 - i].uid], names[s.uid], now) end
			repeat
				v.serial = (v.serial or 0) + 1
				w.id = `w{v.day or 0}_{v.serial}`
			until not v.wands[w.id]
			v.wands[w.id] = w
		end
		v.traded = (v.traded or 0) + 1
		v.lastTrade = deal.id -- so that a write that is repeated after a fault is seen to have happened already
	end
	return new, log
end
function Rules.done(deal, ok: boolean, why: string?)
	if deal.state ~= "writing" then return end
	if ok then deal.state = "done" else off(deal, why or "unwritten") end
end
function Rules.view(deal, uid, saves, now)
	local s, o = Rules.side(deal, uid)
	if not s then return nil end
	local function show(q)
		local save = saves[q.uid] or {}
		local r = { uid = q.uid, coins = q.coins, sealed = q.sealed, things = {} }
		for id in q.wands do table.insert(r.things, { kind = "wand", id = id, wand = copy((save.wands or {})[id]) }) end
		for id, n in q.mats do table.insert(r.things, { kind = "mat", id = id, n = n }) end
		table.sort(r.things, function(x, y) return if x.kind ~= y.kind then x.kind == "wand" else x.id < y.id end)
		return r
	end
	return { id = deal.id, rev = deal.rev, state = deal.state, mine = show(s), theirs = show(o), left = if deal.both then math.max(0, Rules.COOL - (now - deal.both)) else nil, fresh = math.max(0, Rules.FRESH - (now - deal.at)),
		outLeft = if saves[uid] then Rules.outLeft(saves[uid], now) else 0, why = deal.why, who = deal.who, broke = deal.broke }
end
return Rules
