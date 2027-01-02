--!nocheck
-- lune run tools/tests/night_hall_crowd [minutes] [seed] : up to twelve people in the real hall, coming, going, calling carriages, asking, answering, stepping out, sitting down to trade, for a long evening; Roblox refuses now and then.
-- Nobody may be lost, in two parties, in a party of five, hold a case after he has gone, or leave his save locked behind him. Also says what the server sends.
local Mock, process = require("./mock"), require("@lune/process")
local MIN, SEED = tonumber(process.args[1]) or 20, tonumber(process.args[2]) or 5
local bad, n, told = 0, 0, {}
local function check(ok, msg) n += 1 if not ok then bad += 1 if not told[msg] then told[msg] = true print("  FAIL " .. msg) end end end
local KEY, store = "CrookedWand_1", {}
store[KEY] = {}
local w = Mock.new({ seed = SEED, job = 9, store = store, quiet = true })
w.env.game._p.PrivateServerId = "hall1"
w.env.game:GetService("Players")._p.MaxPlayers = 12
local notes, serial, refuse, gone, msgs, bytes = { hall1 = { kind = "hall" } }, 0, false, {}, 0, 0
local row = { n = 0, at = 0, code = "c" }
local ms, ts = w.env.game:GetService("MemoryStoreService"), w.env.game:GetService("TeleportService")
rawset(ms, "GetHashMap", function() return { GetAsync = function(_, k) return notes[k] end, SetAsync = function(_, k, v) notes[k] = v return true end } end)
rawset(ms, "GetSortedMap", function() return { UpdateAsync = function(_, _, fn) row = fn(row) or row return row end, RemoveAsync = function() end } end)
rawset(ts, "ReserveServer", function() serial += 1 return "code" .. serial, "srv" .. serial end)
rawset(ts, "TeleportAsync", function(_, _, who, o)
	if refuse then error("refused (mock)", 0) end
	for _, p in who do gone[p] = o.ReservedServerAccessCode w.env.task.delay(0.5 + w.rnd(), function() w.leave(p) end) end
end)
local make = w.env.Instance.new
w.env.Instance.new = function(class, parent) return if class == "TeleportOptions" then {} else make(class, parent) end
w.tap = function(_, name) msgs += 1 end
w.boot()
w.run(4)
local H, P, HS, TT, WC, Maps = w.require("src/server/Hall.luau"), w.require("src/server/Players.luau"), w.require("src/server/HallSaves.luau"), w.require("src/server/TradeTable.luau"), w.require("src/server/WallCases.luau"), w.require("src/server/Maps.luau")
local here, id, came, left, drove, most = {}, 700, 0, 0, 0, 0
local function one(l) return l[1 + math.floor(w.rnd() * #l)] end
local function join()
	id += 1
	local u = 700 + id % 30 -- the same people come back
	for _, p in here do if p.UserId == u then return end end
	local key = "shop_" .. u
	store[KEY][key] = store[KEY][key] or { data = { v = 1, day = 5, stage = 1 + u % 6, coins = 90, rep = 50, materials = { oak = 4 }, wands = { w1 = { id = "w1", name = "W", wood = "oak", core = "feather", rune = "none", handle = "bare", length = 11, grade = u % 90, tier = 1, temper = 0, aff = {}, value = 9, power = 9, maker = "M" } }, upgrades = {}, records = {}, flags = {}, serial = 3 } }
	table.insert(here, w.join("P" .. u, u))
	came += 1
end
local t0 = os.clock()
for step = 1, MIN * 60 do
	for i = #here, 1, -1 do if here[i].Parent == nil then table.remove(here, i) left += 1 end end
	local r = w.rnd()
	refuse = step % 97 > 90
	if #here < 12 and (r < 0.12 or #here < 3) then join()
	elseif r < 0.15 then w.leave(one(here))
	elseif r < 0.30 then local p = one(here) w.spawn(function() H.press(p) end)
	elseif r < 0.55 then local a, b = one(here), one(here) w.spawn(function() H.ask(a, b) end)
	elseif r < 0.80 then local a = one(here) local q = H.parties[a] if q then local x = next(q.asks) if x then w.spawn(function() H.answer(a, x) end) end end
	elseif r < 0.9 then
		local p, k = one(here), 1 + step % 3
		local m = Maps.markerPart("Trade" .. k .. (if step % 2 == 0 then "A" else "B"), "Area_hall")
		if m and P.root(p) then P.root(p).CFrame = m.CFrame m:FindFirstChild("Trade").Triggered:Fire(p) end
	elseif r < 0.93 then TT.rise(one(here)) end
	w.run(1)
	local inn = {}
	most = math.max(most, #here)
	for leader, q in H.parties do
		check(#q.members <= 4 and #q.members >= 1, "one to four in a carriage")
		check(q.members[1] == leader, "the leader is in it")
		for _, p in q.members do
			check(not inn[p], "nobody sits in two carriages")
			inn[p] = true
			if not q.going then check(p.Parent ~= nil, "nobody waits for a ghost") end
		end
		for p in q.asks do check(p.Parent ~= nil and not inn[p], "no ghost asks") end
	end
	local cases = {}
	for i, e in WC.wall() do if tonumber(i) <= 12 then check(not cases[e.uid], "one case each") cases[e.uid] = true end end
end
refuse = false
w.run(60) -- whoever was under way is away, or back
for _, q in H.parties do check(q.going ~= true, "no carriage hangs in the door for ever") end
local now = {}
for _, p in w.players do
	now[P.uid(p)] = true
	check(P.root(p) ~= nil, "everybody here has a body")
	check(HS.saveOf(P.uid(p)) ~= nil, "and his things")
end
for p in gone do if p.Parent == nil then drove += 1 end end
for k, rec in store[KEY] do
	local u = string.match(k, "shop_(%d+)")
	if u then check((rec.lock ~= nil) == (now[u] == true), if now[u] then "a save that is here is held" else "a save whose owner has gone is given back") check(rec.pending == nil, "no slip left over") end
end
local coins = 0 for k, rec in store[KEY] do if string.find(k, "shop_") then coins += rec.data.coins end end
local many = 0 for k in store[KEY] do if string.find(k, "shop_") then many += 1 end end
check(coins == many * 90, "nobody has become richer by standing about")
for _, q in w.problems do if not string.find(q, "refused") and not string.find(q, "Link]") and not string.find(q, "did not leave") then check(false, string.sub(tostring(q), 1, 260)) end end
print(string.format("   %d minutes, at most %d at once: %d came, %d went, %d of them by carriage; %.1f messages a second in all; %.1f s of this machine", MIN, most, came, left, drove, msgs / (MIN * 60), os.clock() - t0))
print(`night_hall_crowd: {n} checks, {if bad == 0 then "all good" else bad .. " BAD"}`)
process.exit(if bad == 0 then 0 else 1)
