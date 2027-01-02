--!nocheck
-- lune run tools/tests/hall_title : from the title to the Guild Hall (server/HallTitle, Shared/HallWay). Switched off it does nothing. Switched on: the host goes alone, his save is given back, the hall opens it, and if no carriage comes he is where he was
local Mock, Bots, process = require("./mock"), require("./core_bots"), require("@lune/process")
local N = tonumber(process.args[1]) or 12
local bad, n = 0, 0
local function check(ok, msg) n += 1 if not ok then bad += 1 print("  FAIL " .. msg) end end
local mem, now = {}, 1000 -- shared by all servers
local servers, codes, trips, refuse, serial = {}, {}, {}, 0, 0
local store = {}
local function copy(v) if type(v) ~= "table" then return v end local r = {} for k, x in v do r[k] = copy(x) end return r end
local function memory(w)
	local s = w.env.game:GetService("MemoryStoreService")
	local function map(name)
		mem[name] = mem[name] or {}
		local m = mem[name]
		return {
			GetAsync = function(_, k) return copy(m[k]) end,
			SetAsync = function(_, k, v, ttl) assert(type(k) == "string" and ttl and ttl > 0, "key and time") m[k] = copy(v) return true end,
			UpdateAsync = function(_, k, fn, ttl) assert(ttl) local v = fn(copy(m[k])) if v ~= nil then m[k] = copy(v) end return v end,
			RemoveAsync = function(_, k) m[k] = nil end,
			GetRangeAsync = function(_, _, c) assert(c <= 100) local r = {} for k, v in m do table.insert(r, { key = k, value = copy(v) }) end table.sort(r, function(a, b) return a.key < b.key end) return r end,
		}
	end
	rawset(s, "GetHashMap", function(_, name) return map(name) end)
	rawset(s, "GetSortedMap", function(_, name) return map(name) end)
	local t = w.env.game:GetService("TeleportService")
	rawset(t, "ReserveServer", function() serial += 1 codes["code" .. serial] = "srv" .. serial return "code" .. serial, "srv" .. serial end)
	rawset(t, "TeleportAsync", function(_, _, who, o)
		if refuse > 0 then refuse -= 1 error("teleport refused (mock)", 0) end
		assert(#who > 0 and codes[o.ReservedServerAccessCode], "nowhere to go")
		for _, p in who do table.insert(trips, { id = p.UserId, name = p.DisplayName, to = codes[o.ReservedServerAccessCode] }) w.env.task.delay(1, function() w.leave(p) end) end
	end)
end
local function server(id, modules, job)
	local w = Mock.new({ seed = 5, job = job, store = store, modules = modules, quiet = true })
	w.env.game._p.PrivateServerId = id
	w.env.game:GetService("Players")._p.MaxPlayers = 12
	memory(w)
	local make = w.env.Instance.new
	w.env.Instance.new = function(class, parent) return if class == "TeleportOptions" then {} else make(class, parent) end
	w.boot()
	servers[id] = w
	return w
end
local function problems(w, what) for _, q in w.problems do if not string.find(q, 'refused') and not string.find(q, 'Link]') and not string.find(q, 'HallDoor]') and not string.find(q, 'did not leave') then check(false, what .. ': ' .. tostring(q)) end end end
local function till(w, fn, cap) local t = 0 while not fn() and t < cap do w.run(0.5) t += 0.5 end return fn() end
local function names(list) local r = {} for _, q in list do table.insert(r, q.name) end return table.concat(r, " ") end

local S = nil
store.CrookedWand_1 = { shop_1 = { data = { v = 1, day = 9, stage = 3, coins = 88, rep = 50, serial = 4, materials = {}, wands = {}, flags = { patterns = {} } } }, shop_3 = { data = { v = 1, day = 2, stage = 1, coins = 5, rep = 50, serial = 1, materials = {}, wands = {}, flags = {} } } }
S = store.CrookedWand_1
local function title(id, uid, job)
	local w = server(id, {}, job)
	local p = w.join("P" .. uid, uid)
	w.run(8)
	return w, p, w.require("src/server/HallTitle.luau"), w.require("src/shared/HallWay.luau"), w.require("src/server/State.luau").data
end
local w, p, T, Way, D = title("a", 1, 1)
local function go(q) local r w.spawn(function() r = T.go(q) end) w.run(12) return r end
check(Way.TITLE == false, "THE OLD PM'S FLAG IS OFF in what is pushed")
check(D.phase == "Title" and D.title.save and D.title.save.stage == 3 and S.shop_1.lock ~= nil, "the title, his save is open")
w.send(p, "TitleHall") w.run(5)
check(#trips == 0 and D.phase == "Title" and go(p) == false, "off: nothing happens")
Way.TITLE = true
local g = w.join("Guest", 2) w.run(2)
check(go(g) == false and #trips == 0, "a guest does not decide")
refuse = 9
check(go(p) == false and #trips == 0 and p.Parent and S.shop_1.lock ~= nil and D.phase == "Title", "no carriage: he stays, his save is still his")
refuse = 0
check(go(p) == true and names(trips) == "P1", "on: he goes, and he alone: " .. names(trips))
w.run(6)
check(S.shop_1.lock == nil and S.shop_1.data.coins == 88, "and his save is given back as it was")
local id = trips[1].to
local h = server(id, {}, 2)
local q = h.join("P1", 1) h.run(14)
check(h.require("src/server/State.luau").data.phase == "Hall" and h.require("src/server/HallSaves.luau").saveOf("1").coins == 88, "the hall has it")
trips = {}
local w3, p3, T3, Way3 = title("c", 3, 3)
Way3.TITLE = true
local r w3.spawn(function() r = T3.go(p3) end) w3.run(12)
check(r == false and #trips == 0, "a stool and a knife: not yet")
print(if bad == 0 then `hall_title: all good, {n} checks` else `hall_title: {bad} of {n} FAILED`)
process.exit(if bad == 0 then 0 else 1)
