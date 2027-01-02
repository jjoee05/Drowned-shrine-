--!nonstrict
-- EVERYBODY'S OWN SAVE, OPEN IN THE GUILD HALL: twelve at once, each under the lock of its shop (the same key, lock and shape as server/Save, which knows only one). Owner: hands.
--   HallSaves.open(player) → bool       when he comes in; may yield (his shop may still be closing: up to half a minute). Until then saveOf is nil, and trading, his case and the orders wait for him
--   HallSaves.close(player) → bool      when he leaves, and BEFORE the carriage is sent off: written and given back, so that his shop can open it. Safe to call twice
--   HallSaves.saveOf(uid) → save | nil      HallSaves.isBusy(uid)
--   HallSaves.write(new, log) → true    new = { [uid] = whole save } for one or two people; true only when it can never be lost again. For TradeTable, CommissionDesk. Two people: see TradeReceipt
--   HallSaves.change(uid, fn) → bool    a small thing of his own (which wand hangs in his case): fn(save) changes it; written with the next one
--   HallSaves.init()  HallSaves.start()     start keeps the locks fresh and closes everything when the server goes down
-- Never in a hall: a shop's own state. Nothing here touches server/Save or Economy.
local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")
local Save = require("./Save")
local Receipt = require("./TradeReceipt")
local Players = require("./Players")
local Hall: any = { FRESH = 180, EVERY = 60, PAUSE = 1.5, WAIT = 6 }
local open: { [string]: any } = {} -- uid → { key, data, busy, dirty, lost }
local opening: { [string]: boolean } = {}
local store: any = nil
local job = if game.JobId ~= "" then game.JobId else "studio"
local function keyOf(uid) return "shop_" .. uid end
local function copy(v) if type(v) ~= "table" then return v end local r = {} for k, x in v do r[k] = copy(x) end return r end
local function retry(fn, tries: number?)
	local err
	for i = 1, tries or 4 do
		local ok, a = pcall(fn)
		if ok then return true, a end
		err = a
		task.wait(Hall.PAUSE * i)
	end
	return false, err
end
function Hall.init()
	local ok, s = pcall(function() return DataStoreService:GetDataStore("CrookedWand_1") end)
	if ok then store = s else warn("[HallSaves] no DataStore: nobody can trade here") end
end
function Hall._store(fn) store = fn(store) end -- tests
function Hall.saveOf(uid: string) local e = open[uid] return e and not e.lost and e.data or nil end
-- A SAVE THAT IS ONLY LENT: it lives in this memory and is never written anywhere (Jamie's test of the hall, and the stand-ins in it: server/HallMates). Everything else treats it like any other
function Hall.lend(uid: string, data: any) assert(type(data) == "table") open[uid] = { key = "lent", data = data, lent = true } end
function Hall.unlend(uid: string) local e = open[uid] if e and e.lent then open[uid] = nil end end
function Hall.isLent(uid: string): boolean local e = open[uid] return e ~= nil and e.lent == true end
function Hall.isBusy(uid: string): boolean local e = open[uid] return e ~= nil and e.busy == true end
-- one write to one save, only while it is still ours. fn(rec) changes the record. → true | false, "lost" | false, error
local function put(e, fn, tries)
	local gone = false
	local ok, err = retry(function()
		store:UpdateAsync(e.key, function(old)
			gone = false
			if not old or not old.lock or old.lock.job ~= job then gone = true return nil end
			fn(old)
			return old
		end)
	end, tries)
	if gone then e.lost = true return false, "lost" end
	return ok, err
end
local function fresh(rec) rec.lock = { job = job, at = os.time() } end
local function keep(e, rec, final) -- what we hold is what counts: a slip that we have dealt with goes
	rec.data, rec.pending = copy(e.data), nil
	rec.data.at = os.time()
	if final then rec.lock = nil else fresh(rec) end
end
function Hall.open(player): boolean
	local uid = Players.uid(player)
	if open[uid] then return not open[uid].lost end
	if opening[uid] or not store then return false end
	opening[uid] = true
	local key, rec, got = keyOf(uid), nil, false
	for try = 1, 6 do
		local busy = false
		local ok = retry(function()
			busy, rec = false, nil
			store:UpdateAsync(key, function(old)
				if not old or not old.data then return nil end -- no shop yet: nothing to trade, and nothing to lock
				local l = old.lock
				if l and l.job ~= job and os.time() - (l.at or 0) < Hall.FRESH then busy = true return nil end -- never by force: his shop is still open somewhere
				fresh(old)
				rec = old
				return old
			end)
		end, 3)
		if not ok then break end
		if not busy then got = rec ~= nil break end
		if not player.Parent then break end
		task.wait(Hall.WAIT)
	end
	local e = nil
	if got then
		e = { key = key }
		rec = copy(rec)
		local ok, data, slip = pcall(Receipt.settle, store, rec)
		if ok and type(data) == "table" and (data.v or 1) == Save.VERSION then
			e.data = data
			if slip then e.dirty = true end
		else
			if not ok then warn("[HallSaves] settle: " .. tostring(data)) end
			put(e, function(old) old.lock = nil end, 3) -- hands off; the slip stays for whoever comes next
			e = nil
		end
	end
	opening[uid] = nil
	if not e then return false end
	open[uid] = e
	if not player.Parent then Hall.close(player) return false end -- he left while we were reading
	return true
end
local function settled(e, seconds) -- until nobody writes in it
	local t = os.clock()
	while e.busy and os.clock() - t < seconds do task.wait(0.1) end
	return not e.busy
end
function Hall.close(player): boolean
	local uid = Players.uid(player)
	local e = open[uid]
	if not e then return true end
	if e.lent then open[uid] = nil return true end
	if e.closing then while open[uid] == e do task.wait(0.1) end return true end
	e.closing = true
	if not settled(e, 60) then e.lost = true end -- somebody still waits for the store: then the record decides, not we
	local ok = not e.lost
	if not e.lost then
		e.busy = true
		ok = put(e, function(rec) keep(e, rec, true) end, 5)
		if not ok then warn("[HallSaves] could not give back " .. e.key) end
	end
	open[uid] = nil
	return ok
end
function Hall.change(uid: string, fn): boolean
	local e = open[uid]
	if not e or e.lost or e.busy or e.closing then return false end
	fn(e.data)
	e.dirty = true
	return true
end
local function one(e, data)
	e.busy = true
	local was = e.data
	e.data = data
	local ok, why = put(e, function(rec) keep(e, rec) end)
	if not ok then -- it may have been written although Roblox says no. Ask; and if nobody answers, this save is not touched here again
		e.data = was
		local now = nil
		local read = why ~= "lost" and retry(function() now = store:GetAsync(e.key) end, 4)
		if read and now and now.data and now.data.stamp == data.stamp and data.stamp then ok, e.data = true, data elseif not read then e.lost = true end
	else e.dirty = false end
	e.busy = false
	return ok
end
local function two(id, es, new)
	for _, x in es do x.e.busy = true end
	local function free(r) for _, x in es do x.e.busy = false end return r end
	local function drop() for _, x in es do if not x.e.lost then put(x.e, function(rec) keep(x.e, rec) end, 2) end end return free(false) end -- should even this fail, the slip has no "yes" and never will have one
	for _, x in es do -- 1. the slips
		if not put(x.e, function(rec)
			keep(x.e, rec)
			rec.pending = { id = id, data = copy(new[x.uid]) }
		end, 3) then return drop() end
	end
	-- 2. the one record
	local ok, answer = retry(function() return Receipt.decide(store, id, "yes") end, 6)
	if not ok then -- nobody knows whether it was written. So nobody here goes on with either save: the next one to open them asks the record
		warn(`[HallSaves] trade {id}: the store does not answer`)
		for _, x in es do x.e.lost = true end
		return free(false)
	end
	if answer ~= "yes" then return drop() end
	-- 3. it has happened. Should one of these fail, the slip and the record put it right at the next opening
	for _, x in es do
		x.e.data = new[x.uid]
		x.e.dirty = true
	end
	for _, x in es do if put(x.e, function(rec) keep(x.e, rec) end, 3) then x.e.dirty = false end end
	return free(true)
end
local serial = 0
function Hall.write(new: { [string]: any }, log: any): boolean
	local es = {}
	for uid in new do
		local e = open[uid]
		if not e or e.lost or e.busy or e.closing then return false end
		table.insert(es, { uid = uid, e = e })
	end
	local lent = 0
	for _, x in es do if x.e.lent then lent += 1 end end
	if lent > 0 then -- all of it make-believe, or none of it: nothing real ever goes to a stand-in, and nothing of his into a real save
		if lent < #es and not Hall.test then return false end -- test: server/HallTest, where the store itself is only a table in memory
		for _, x in es do if not x.e.lent and not one(x.e, new[x.uid]) then return false end end
		for _, x in es do if x.e.lent then x.e.data = new[x.uid] end end
		return true
	end
	table.sort(es, function(a, b) return a.uid < b.uid end)
	if #es == 1 then
		serial += 1
		new[es[1].uid].stamp = `{job}:{serial}`
		return one(es[1].e, new[es[1].uid])
	elseif #es == 2 and type(log) == "table" and type(log.id) == "string" and new[es[1].uid].lastTrade == log.id and new[es[2].uid].lastTrade == log.id then return two(log.id, es, new) end
	return false
end
function Hall.sweep() -- once a minute: keeps the locks fresh and writes small changes
	for _, e in table.clone(open) do
		if not e.busy and not e.lost and not e.closing and not e.lent then
			e.busy = true
			if put(e, function(rec) keep(e, rec) end, 2) then e.dirty = false end
			e.busy = false
		end
	end
end
function Hall.start()
	task.spawn(function() while true do task.wait(Hall.EVERY) Hall.sweep() end end)
	game:BindToClose(function()
		local n = 0
		for _, p in Players.list() do
			n += 1
			task.spawn(function() Hall.close(p) n -= 1 end)
		end
		local t = os.clock()
		while n > 0 and os.clock() - t < 25 do task.wait(0.1) end
	end)
end
return Hall
