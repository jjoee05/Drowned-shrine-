--!nonstrict
-- HELPERS TAKE SOMETHING HOME (talk/11, change 4). Owner: nights. Runs in a shop. Whoever works in somebody else's shop is paid for the day and for the night, into HIS OWN save, by the size of HIS shop, not of this one.
-- The pay is a letter laid beside his save: rec.mail = { { n, from, coins, mats, kind } }, rec.mailN = the last number given out. Never inside rec.data: that belongs to whoever has the shop open (server/Save, HallSaves keep what lies beside it).
-- His own shop, when he opens it, takes in every letter above flags.mailN, writes coins and number in ONE save, and only then are the letters thrown away. A server that dies anywhere in between neither pays twice nor loses it.
--   Helpers.worth(stage, stats, kind, seed) → coins, mats | nil (did nothing)      Helpers.letter(uid, pay) → bool      Helpers.collect() → letters taken
local DataStoreService = game:GetService("DataStoreService")
local Shared = game:GetService("ReplicatedStorage").Shared
local Balance = require(Shared.Balance)
local Items = require(Shared.Items)
local Road = require(Shared.Road)
local State = require("./State")
local Players = require("./Players")
local Economy = require("./Economy")
local Save = require("./Save")
local Cast = require("./Cast")
local Helpers = { KEEP = 40, SHARE = 0.35 }
local D = State.data
local store: any = nil
local stageOf: { [string]: number } = {}
local WORK = { made = 1, sold = 1, chores = 0.5, jars = 0.5, measured = 0.5, rats = 0.5, duels = 1, questions = 0.25, refused = 0.25, forage = 0.5 }
local function try(fn)
	local err
	for i = 1, 4 do
		local ok, a = pcall(fn)
		if ok then return true, a end
		err = a
		task.wait(1.2 * i)
	end
	return false, err
end
function Helpers.worth(stage: number, stats: any, kind: string, seed: number, road: any): (number?, any)
	local work = 0
	for k, w in WORK do work += w * ((stats or {})[k] or 0) end
	if kind == "day" and work <= 0 then return nil end -- standing about is not helping
	local b = Balance.stage[math.clamp(stage, 1, 6)]
	local share = if kind == "night" then 1 else 0.4 + 0.6 * math.clamp(work / 5, 0, 1)
	local coins = math.max(3, math.floor((if kind == "night" then b.budget * 1.2 else b.customers * b.budget * Helpers.SHARE) * share + 0.5))
	local list, mats = Balance.forage[Balance.jobs.forageArea[math.clamp(stage, 1, 6)]], {}
	for i = 1, if kind == "night" or share > 0.75 then 2 else 1 do
		local id = Road.pick(list, road, stage, ((seed * 37 + i * 53) % 101) / 101) -- paid in what THIS shop's road grows: another reason to help a friend
		mats[id] = (mats[id] or 0) + 1
	end
	return coins, mats
end
function Helpers.letter(uid: string, pay: any): boolean
	if not store then return false end
	return (try(function()
		store:UpdateAsync("shop_" .. uid, function(rec)
			rec = rec or {} -- he has never had a shop: it waits for his first
			rec.mail, rec.mailN = rec.mail or {}, (rec.mailN or 0) + 1
			local l = { n = rec.mailN, from = pay.from, kind = pay.kind, coins = pay.coins, mats = pay.mats }
			if #rec.mail >= Helpers.KEEP then -- a very long absence: the last two become one
				local o = table.remove(rec.mail)
				l.coins += o.coins
				for id, n in o.mats or {} do l.mats = table.clone(l.mats) l.mats[id] = (l.mats[id] or 0) + n end
			end
			table.insert(rec.mail, l)
			return rec
		end)
	end))
end
local function words(coins, mats)
	local t = { `{coins} coins` }
	for id, n in mats do local m = Items.materials[id] table.insert(t, if n > 1 then `{n} {string.lower(m.name)}` else string.lower(m.name)) end
	return table.concat(t, ", ")
end
local function owner(p) return Save.key == "shop_" .. Players.uid(p) end
local function pay(kind: string, stats: any)
	local host = nil
	for _, p in Players.list() do if owner(p) then host = p end end
	for _, p in Players.list() do
		if owner(p) then continue end
		local uid = Players.uid(p)
		local coins, mats = Helpers.worth(stageOf[uid] or 1, (stats or {})[p.DisplayName], kind, D.day * 7 + p.UserId % 97, D.flags.road)
		if not coins then continue end
		task.spawn(function()
			if Helpers.letter(uid, { from = if host then host.DisplayName else "a friend", kind = kind, coins = coins, mats = mats }) then
				Cast.toast("helper_pay", {}, `{if kind == "night" then "Your share of the night" else "Your wages"}: {words(coins, mats)}. Waiting in your own shop.`, "good", "coin", { p })
			end
		end)
	end
end
function Helpers.collect(): number
	if not store or not Save.key or D.phase == "Title" then return 0 end
	local key = Save.key
	local ok, rec = try(function() return store:GetAsync(key) end)
	if not ok or type(rec) ~= "table" or type(rec.mail) ~= "table" or #rec.mail == 0 then return 0 end
	if Save.key ~= key then return 0 end
	local last, coins, mats, from, n = D.flags.mailN or 0, 0, {}, {}, 0
	if last > (rec.mailN or 0) then last = 0 end
	local top = last
	for _, l in rec.mail do
		if l.n > last then
			n += 1
			top = math.max(top, l.n)
			coins += l.coins or 0
			for id, k in l.mats or {} do if Items.materials[id] then mats[id] = (mats[id] or 0) + k end end
			if l.from and not table.find(from, l.from) and #from < 3 then table.insert(from, l.from) end
		end
	end
	if n > 0 then -- all in one breath, so that one save holds both the coins and the number
		D.flags.mailN = top
		State.patch({ flags = D.flags })
		Economy.coins(coins, "pay")
		for id, k in mats do Economy.give(id, k) end
	end
	if not Save.write() then return n end -- not written: the letters stay, and the number too if this server lives
	try(function()
		store:UpdateAsync(key, function(r)
			if not r or not r.mail then return nil end
			local keep = {}
			for _, l in r.mail do if l.n > top then table.insert(keep, l) end end
			r.mail = if #keep > 0 then keep else nil
			return r
		end)
	end)
	if n > 0 then Cast.toast("helper_home", {}, `For your help at {table.concat(from, " and ")}'s: {words(coins, mats)}.`, "good", "coin") end
	return n
end
function Helpers._store(s) store = s end -- tests
function Helpers.start()
	local ok, s = pcall(function() return DataStoreService:GetDataStore("CrookedWand_1") end)
	if ok then store = s end
	local function look(p)
		task.spawn(function()
			task.wait(3)
			if not store or not p.Parent or owner(p) then return end
			local y, rec = try(function() return store:GetAsync("shop_" .. Players.uid(p)) end)
			if y and rec and rec.data then stageOf[Players.uid(p)] = rec.data.stage end
		end)
	end
	Players.joined:Connect(look)
	for _, p in Players.list() do look(p) end
	Players.left:Connect(function(p) stageOf[Players.uid(p)] = nil end)
	local function won() local n = 0 for _, m in D.flags.missions or {} do n += m.n or 0 end return n end
	task.spawn(function()
		local was, today, nights, home = D.phase, Economy.day, nil, false
		while true do
			task.wait(0.25)
			local now = D.phase
			if not home and now ~= "Title" and D.day >= 1 and now ~= "Intro" then
				home = true
				nights = won()
				task.spawn(Helpers.collect)
			end
			if now == "Day" then today = Economy.day end -- the table itself: closing puts a new one in its place
			if was == "Day" and now == "Closing" then pay("day", today.stats) end
			if home then
				local w = won()
				if w > nights then pay("night") end
				nights = w
			end
			was = now
		end
	end)
end
return Helpers
