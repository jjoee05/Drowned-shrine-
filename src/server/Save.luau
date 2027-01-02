--!nonstrict
-- One save per shop owner (the host). Versioned, retried, session-locked, autosaved. Owner: core.
-- Save.load(userId) → data?, ok      Save.write(data?) → bool     Save.collect = fn() → data (set by Economy)
local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")
local Receipt = require("./TradeReceipt")
local Save = {}
Save.VERSION = 1
Save.collect = nil :: (() -> any)?
Save.key = nil :: string?
Save.dirty = false
local LOCK_FRESH = 180 -- a lock older than this belongs to a dead server
local store = nil :: any
local memory = {} :: { [string]: any } -- Studio without API access: keeps working for this session
local jobId = if game.JobId ~= "" then game.JobId else "studio"
local lost = false -- another server took the lock: never write again
local writing = false
local function keyOf(userId) return "shop_" .. tostring(userId) end
local function retry(fn, tries)
	local err
	for i = 1, tries or 4 do
		local ok, a = pcall(fn)
		if ok then return true, a end
		err = a
		task.wait(1.5 * i)
	end
	return false, err
end
local migrate = {} -- migrate[v](data) turns version v into v+1
local function upgrade(d)
	while d and (d.v or 1) < Save.VERSION do
		local f = migrate[d.v or 1]
		if not f then return nil end
		d = f(d)
	end
	return d
end
function Save.init()
	local ok, s = pcall(function() return DataStoreService:GetDataStore("CrookedWand_1") end)
	if ok then store = s else warn("[Save] no DataStore: progress lives only in this server") end
end
-- returns the saved table (or nil when there is none) and whether the store could be read. Takes the session lock.
function Save.load(userId: number): (any, boolean)
	local key = keyOf(userId)
	Save.key = key
	lost = false
	if not store then return memory[key], true end
	for try = 1, 5 do
		local busy = false
		local ok, res = retry(function()
			busy = false
			local got = nil
			store:UpdateAsync(key, function(old)
				old = old or {}
				local l = old.lock
				if l and l.job ~= jobId and os.time() - (l.at or 0) < LOCK_FRESH and try < 5 then
					busy = true
					return nil -- still open in another server: leave it alone and ask again
				end
				old.lock = { job = jobId, at = os.time() }
				got = old
				return old
			end)
			return (Receipt.settle(store, got)) -- a trade in the Guild Hall that was cut off half way: done, or not done (server/TradeReceipt)
		end, 3)
		if not ok then
			warn("[Save] load failed: " .. tostring(res))
			if RunService:IsStudio() then store = nil else lost = true end -- never write over a save we could not read
			return memory[key], false
		end
		if not busy then return upgrade(res), true end
		task.wait(6)
	end
	lost = true
	return nil, false
end
function Save.write(final: boolean?): boolean
	local key = Save.key
	if (Save :: any).hold then return false end -- the owner is flicking through the levels (Game.tour): none of that is saved
	if not key or not Save.collect or lost then return false end
	local t = os.clock()
	while writing and os.clock() - t < 8 do task.wait(0.1) end
	writing = true
	local ok0, data = pcall(Save.collect)
	if not ok0 or not data then
		writing = false
		if not ok0 then warn("[Save] collect: " .. tostring(data)) end
		return false
	end
	data.v = Save.VERSION
	data.at = os.time()
	memory[key] = data
	Save.dirty = false
	local ok = true
	if store then
		local err
		ok, err = retry(function()
			store:UpdateAsync(key, function(old)
				old = old or {}
				if old.lock and old.lock.job ~= jobId then
					lost = true
					return nil
				end
				old.data, old.pending = data, nil
				old.lock = if final then nil else { job = jobId, at = os.time() }
				return old
			end)
		end, if final then 3 else 4)
		if not ok then
			Save.dirty = true
			warn("[Save] write failed: " .. tostring(err))
		end
	end
	writing = false
	return ok and not lost
end
-- keeps the old shop when somebody starts a new game over it
function Save.archive(data: any)
	local key = Save.key
	if store and key and data then
		task.spawn(retry, function() store:SetAsync(key .. "_before", { data = data, at = os.time() }) end, 3)
	end
end
function Save.release() -- the host left before the game began: hand the save back
	local key = Save.key
	Save.key = nil
	if store and key and not lost then
		task.spawn(retry, function()
			store:UpdateAsync(key, function(old)
				if not old or (old.lock and old.lock.job ~= jobId) then return nil end
				old.lock = nil
				return old
			end)
		end, 3)
	end
end
function Save.start()
	task.spawn(function()
		while true do
			task.wait(75) -- also keeps the session lock fresh
			if Save.key and Save.collect then Save.write() end
		end
	end)
	game:BindToClose(function() Save.write(true) end)
end
return Save
