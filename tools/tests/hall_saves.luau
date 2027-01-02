--!nocheck
-- lune run tools/tests/hall_saves : two saves and one trade (server/HallSaves, server/TradeReceipt, server/Save). The server dies, the store fails, or it falls asleep, at EVERY single step of a trade;
-- then another server opens both saves. Either both have traded or neither has; nothing is ever there twice and nothing is ever gone.
local process = require("@lune/process")
local Mock = require("./mock")
local bad, n = 0, 0
local function ok(c, what) n += 1 if not c then bad += 1 if bad < 20 then print("FAIL " .. what) end end end
local KEY = "CrookedWand_1"
local function copy(v) if type(v) ~= "table" then return v end local r = {} for k, x in v do r[k] = copy(x) end return r end
local job = 0
-- a server of the hall on a store that may already hold something. hook(op number) → "fail" | "after" (written, but Roblox says it failed) | "dead" | seconds of sleep
local function server(store, hook)
	job += 1
	local w = Mock.new({ seed = 3, quiet = true, job = job, store = store })
	local ops, dead = 0, false
	local function wrap(s, name) return function(_, ...)
		ops += 1
		local h = hook and hook(ops)
		if h == "dead" then dead = true end
		if dead then w.env.task.wait(1e7) error("dead") end
		if type(h) == "number" then w.env.task.wait(h) end
		if h == "fail" then w.env.task.wait(0.1) error("store", 0) end
		local r = s[name](s, ...)
		if h == "after" then error("store: timeout", 0) end
		return r
	end end
	local H = w.require("src/server/HallSaves.luau")
	w.require("src/server/Players.luau")
	H.init()
	H._store(function(s) return { GetAsync = wrap(s, "GetAsync"), SetAsync = wrap(s, "SetAsync"), UpdateAsync = wrap(s, "UpdateAsync") } end)
	H.PAUSE, H.WAIT = 0.2, 0.5
	return { w = w, H = H, ops = function() return ops end, reset = function() ops = 0 end }
end
local function person(i) return { UserId = i, DisplayName = "P" .. i, Name = "P" .. i, Parent = true } end
local A, B = person(1), person(2)
local function seed() return { [KEY] = {
	shop_1 = { data = { v = 1, coins = 100, wands = { a = { id = "a" } } } },
	shop_2 = { data = { v = 1, coins = 50, wands = { b = { id = "b" } } } },
} } end
local function swapped(H, id) -- what TradeRules.change gives: whole new saves
	local a, b = copy(H.saveOf("1")), copy(H.saveOf("2"))
	a.wands, b.wands = b.wands, a.wands
	a.coins -= 30 b.coins += 30
	a.lastTrade, b.lastTrade = id, id
	return { ["1"] = a, ["2"] = b }, { id = id }
end
local function both(a, b) -- "old" | "new" | what is wrong
	if not a or not b then return "a save is gone" end
	local s = `{a.coins} {next(a.wands or {})} {b.coins} {next(b.wands or {})}`
	return if s == "100 a 50 b" then "old" elseif s == "70 b 80 a" then "new" else "HALF: " .. s
end
local function see(store, via) -- another server opens both, later
	local s = server(store)
	s.H.FRESH = 0
	local a, b
	if via == "Save" then -- their own shops, one server each
		for i = 1, 2 do
			local q = server(store)
			local S = q.w.require("src/server/Save.luau")
			S.init()
			local d
			q.w.env.task.spawn(function() d = S.load(i) end)
			q.w.run(60)
			if i == 1 then a = d else b = d end
		end
	else
		s.w.env.task.spawn(function() s.H.open(A) s.H.open(B) end)
		s.w.run(20)
		a, b = s.H.saveOf("1"), s.H.saveOf("2")
	end
	return both(a, b), s
end
-- ── an ordinary evening ──
local store = seed()
local s = server(store)
local w, H = s.w, s.H
local function go(fn, t) local r w.env.task.spawn(function() r = { fn() } end) w.run(t or 10) return r and r[1] end
ok(H.saveOf("1") == nil, "nobody in yet")
ok(go(function() return H.open(A) and H.open(B) end), "both are open")
ok(go(function() return H.open(person(9)) end) == false and store[KEY].shop_9 == nil, "one without a shop has nothing to open")
ok(store[KEY].shop_1.lock and store[KEY].shop_1.lock.job == "job-1", "the lock is ours")
local o = server(store)
local r2 = nil
o.w.env.task.spawn(function() r2 = o.H.open(A) end) o.w.run(30)
ok(r2 == false and store[KEY].shop_1.lock.job == "job-1", "a second server does not get it")
local new, log = swapped(H, "t1")
ok(go(function() return H.write(new, log) end) == true and both(H.saveOf("1"), H.saveOf("2")) == "new", "traded")
ok(store[KEY].trade_t1 == "yes" and store[KEY].shop_1.pending == nil and both(store[KEY].shop_1.data, store[KEY].shop_2.data) == "new", "and written, no slip left")
ok(go(function() return H.write({ ["1"] = copy(H.saveOf("1")), ["2"] = copy(H.saveOf("2")) }, { id = "zz" }) end) == false, "a write without its number: refused")
ok(H.change("1", function(d) d.case = "b" end), "a small change")
new = { ["1"] = copy(H.saveOf("1")) } new["1"].coins += 5
ok(go(function() return H.write(new, {}) end) == true and store[KEY].shop_1.data.coins == 75 and store[KEY].shop_1.data.case == "b", "one person alone: an order is paid")
local busy = nil
w.env.task.spawn(function() H.write(swapped(H, "t2")) end) w.run(0.05) busy = H.isBusy("1") and H.isBusy("2")
ok(busy and H.change("1", function(d) d.coins = 9e9 end) == false and go(function() return H.write({ ["1"] = copy(H.saveOf("1")) }, {}) end, 0.05) ~= true, "under the pen nothing else may touch it")
w.run(10)
ok(go(function() return H.close(A) and H.close(A) end) == true and store[KEY].shop_1.lock == nil and H.saveOf("1") == nil and store[KEY].shop_2.lock ~= nil, "given back before the carriage leaves")
-- the shop carries what the hall wrote
do
	local q = Mock.new({ seed = 3, quiet = true, job = 77 })
	local E, S = q.require("src/server/Economy.luau"), q.require("src/server/State.luau")
	E.restore({ day = 4, coins = 9, trade = { day = 7, out = 300 }, lastTrade = "t", case = "w1", guild = { rank = 3 } })
	S.patch({ phase = "Day" })
	local c = E.collect()
	ok(c and c.coins == 9 and c.trade.out == 300 and c.lastTrade == "t" and c.case == "w1" and c.guild.rank == 3, "a day in the shop keeps the day's limit, the case and the rank")
end
-- ── every step, every fault ──
local clean = server(seed()) clean.w.env.task.spawn(function() clean.H.open(A) clean.H.open(B) clean.reset() clean.H.write(swapped(clean.H, "c")) end) clean.w.run(20)
local STEPS = clean.ops()
ok(STEPS == 5, "two slips, one record, two saves: " .. STEPS)
local count = { old = 0, new = 0 }
for _, via in { "Hall", "Save" } do
	for _, what in { "dead", "fail", "after", "fail forever", "sleep" } do
		for k = 1, STEPS + 1 do
			local st = seed()
			local on, base = false, 0
			local q = server(st, function(i)
				if not on then base = i return nil end
				local j = i - base
				if what == "sleep" then return if j == k then 400 else nil end
				if what == "fail forever" then return if j >= k and j < k + 40 then "fail" else nil end
				return if j == k then what else nil
			end)
			local done, wrote = false, nil
			q.w.env.task.spawn(function()
				q.H.open(A) q.H.open(B)
				on = true
				wrote = q.H.write(swapped(q.H, "x"))
				done = true
			end)
			local m = `{what} at step {k}, opened by {via}`
			if what == "sleep" then -- he sleeps; the others think he is dead; then he wakes up and goes on
				q.w.run(60)
				local r, later = see(st, via)
				ok(r == "old" or r == "new", m .. ", while he sleeps: " .. r)
				q.w.run(500)
				if later and via == "Hall" then -- the later server goes on with what it read
					later.w.env.task.spawn(function() later.H.close(A) later.H.close(B) end) later.w.run(20)
				end
				local r3 = see(st, via)
				ok(r3 == r, `{m}, after he woke: {r3}, was {r}`)
				ok(wrote ~= true or r == "new", m .. ": he said yes, so it is so")
				if count[r] then count[r] += 1 end
			else
				q.w.run(if what == "dead" then 30 else 120)
				if what ~= "dead" then ok(done, m .. ": it ends") end
				local r = see(st, via)
				ok(r == "old" or r == "new", m .. ": " .. r)
				if what ~= "dead" then ok((wrote == true) == (r == "new") or (wrote == false and what == "fail forever" and k == 3) , `{m}: he was told {wrote}, it is {r}`) end
				if what == "fail" or what == "after" then ok(wrote == true, m .. ": one hiccup does not stop a trade") end
				if count[r] then count[r] += 1 end
			end
		end
	end
end
print(`   {STEPS} steps; came out as before {count.old} times, as agreed {count.new} times`)
ok(count.old > 5 and count.new > 5, "both ways were seen")
print(if bad == 0 then `hall_saves: all good, {n} checks` else `hall_saves: {bad} of {n} FAILED`)
process.exit(if bad == 0 then 0 else 1)
