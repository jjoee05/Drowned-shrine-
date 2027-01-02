--!nocheck
-- lune run tools/tests/night_helpers : helper pay (server/Helpers): what it is worth, and that it comes exactly once into the helper's own save whatever breaks
local Mock, process = require("./mock"), require("@lune/process")
local bad, n = 0, 0
local function check(ok, msg) n += 1 if not ok then bad += 1 print("  FAIL " .. msg) end end
local KEY = "CrookedWand_1"
local function save(stage, coins) return { data = { v = 1, day = 5, stage = stage, coins = coins, rep = 50, materials = {}, wands = {}, upgrades = {}, records = {}, flags = {}, serial = 3 } } end
local function shop(store, job) -- a shop server, without the game running in it
	local w = Mock.new({ seed = 4, job = job, store = store, quiet = true })
	local H, S, Sv, E = w.require("src/server/Helpers.luau"), w.require("src/server/State.luau"), w.require("src/server/Save.luau"), w.require("src/server/Economy.luau")
	Sv.init() if E.init then E.init() end Sv.collect = E.collect
	return { w = w, H = H, S = S, Sv = Sv, E = E }
end
local function go(q, fn, t) local r = {} q.w.spawn(function() r.v = fn() r.done = true end) q.w.run(t or 30) return r.v, r.done end
local function open(q, id) go(q, function() local d = q.Sv.load(id) q.E.restore(d) q.S.patch({ phase = "Dawn" }) end) end
-- worth
local q = shop({}, 1)
check(q.H.worth(3, {}, "day", 1) == nil and q.H.worth(3, { walked = 900, idle = 0 }, "day", 1) == nil, "standing and walking about earn nothing")
for stage = 1, 6 do
	local a, am = q.H.worth(stage, { made = 1 }, "day", 3)
	local b, bm = q.H.worth(stage, { made = 3, sold = 4 }, "day", 3)
	local c = q.H.worth(stage, nil, "night", 3)
	local whole = q.w.require("src/shared/Balance.luau").stage[stage]
	check(a < b and b <= whole.customers * whole.budget * 0.36 + 3 and c > 0, `stage {stage}: {a} for a little, {b} for a full day, {c} for a night`)
	check(next(am) ~= nil and next(bm) ~= nil, "and something to make wands of")
	print(`   size {stage}: day {a} to {b} coins, night {c}`)
end
-- a letter to an open shop, and to one that has never been
local st = { [KEY] = { shop_2 = save(2, 100) } }
local host, own = shop(st, 1), shop(st, 2)
open(own, 2)
go(host, function() host.H.start() end, 1) go(own, function() own.H._store(own.w.env.game:GetService("DataStoreService"):GetDataStore(KEY)) end, 1)
local function mail(c) return go(host, function() return host.H.letter("2", { from = "Ada", kind = "day", coins = c, mats = { willow = 1 } }) end) end
check(mail(40) == true and st[KEY].shop_2.mail[1].coins == 40, "written beside his save")
go(own, function() own.Sv.write() end)
check(#st[KEY].shop_2.mail == 1 and st[KEY].shop_2.lock.job == "job-2", "his open shop writes round it")
check(go(own, own.H.collect) == 1 and own.S.data.coins == 140 and own.S.data.materials.willow == 1, "and takes it in")
check(st[KEY].shop_2.mail == nil and st[KEY].shop_2.data.coins == 140, "once: saved, and the letter is gone")
check(go(own, own.H.collect) == 0 and own.S.data.coins == 140, "nothing the second time")
mail(5) mail(6)
check(go(own, own.H.collect) == 2 and own.S.data.coins == 151, "two at once")
go(host, function() host.H.letter("9", { from = "Ada", kind = "day", coins = 7, mats = {} }) end)
local new = shop(st, 3)
check(go(new, function() local d, ok = new.Sv.load(9) return ok and d == nil end) == true and #st[KEY].shop_9.mail == 1, "somebody without a shop: a new game for him, and the letter waits")
for i = 1, 60 do go(host, function() host.H.letter("7", { from = "Ada", kind = "day", coins = 1, mats = { oak = 1 } }) end, 3) end
local sum, oak = 0, 0 for _, l in st[KEY].shop_7.mail do sum += l.coins oak += l.mats.oak or 0 end
check(#st[KEY].shop_7.mail <= 40 and sum == 60 and oak == 60, `a long absence: {#st[KEY].shop_7.mail} letters, {sum} coins`)
-- whatever breaks: the server dies before or after any write, or the store says no
for cut = 0, 3 do
	for _, how in { "before", "after", "no" } do
		local s2 = { [KEY] = { shop_2 = save(2, 100) } }
		s2[KEY].shop_2.mail, s2[KEY].shop_2.mailN = { { n = 1, from = "Ada", kind = "day", coins = 40, mats = {} } }, 1
		local a = shop(s2, 10)
		open(a, 2)
		local real, k, dead = a.w.env.game:GetService("DataStoreService"):GetDataStore(KEY), -1, false
		local forever = a.w.env.task.wait
		local function guard(name) return function(_, ...)
			k += 1
			if dead then a.w.env.coroutine.yield() end
			if k == cut and how == "no" then error("no", 0) end
			if k == cut and how == "before" then dead = true a.w.env.coroutine.yield() end
			local r = real[name](real, ...)
			if k == cut and how == "after" then dead = true a.w.env.coroutine.yield() end
			return r
		end end
		-- both the shop's own writes and the letters go through this store
		local w_, was = a.Sv.write, real
		a.Sv.write = function(...) k += 1 if dead then a.w.env.coroutine.yield() end if k == cut and how == "no" then return false end if k == cut and how == "before" then dead = true a.w.env.coroutine.yield() end local r = w_(...) if k == cut and how == "after" then dead = true a.w.env.coroutine.yield() end return r end
		a.H._store({ GetAsync = guard("GetAsync"), UpdateAsync = guard("UpdateAsync") })
		go(a, a.H.collect)
		if how == "no" then go(a, a.H.collect) go(a, function() a.Sv.write = w_ w_(true) end) else s2[KEY].shop_2.lock = nil end
		local b = shop(s2, 11)
		open(b, 2)
		go(b, function() b.H._store(b.w.env.game:GetService("DataStoreService"):GetDataStore(KEY)) b.H.collect() end)
		check(b.S.data.coins == 140, `{how} step {cut}: {b.S.data.coins} coins, 140 is right`)
	end
end
-- a day in a real shop: the phase turns, the helper is paid, the owner is not
local s3 = { [KEY] = { shop_2 = save(2, 100), shop_1 = save(4, 500) } }
local d = shop(s3, 20)
local P = d.w.require("src/server/Players.luau")
P.init() P.world = true
d.w.spawn(function() P.start() end)
local ann, ben, idle = d.w.join("Ann", 1), d.w.join("Ben", 2), d.w.join("Cid", 3)
open(d, 1)
d.w.spawn(function() d.H.start() end)
d.w.run(8)
d.S.patch({ phase = "Day" }) d.w.run(1)
d.E.stat(ben, "sold", 3) d.E.stat(ann, "sold", 5)
d.S.patch({ phase = "Closing" }) d.E.newDay() d.w.run(5) -- closing wipes the day's account at once
local m = s3[KEY].shop_2.mail
check(m and #m == 1 and m[1].from == "Ann" and m[1].coins == d.H.worth(2, { sold = 3 }, "day", 5 * 7 + 2), "the helper is paid, by the size of his own shop")
check(s3[KEY].shop_1.mail == nil and s3[KEY].shop_3 == nil, "the owner is not, nor he who stood about")
d.S.data.flags.missions = { oak = { n = 1, tries = 1 } } d.w.run(3)
check(#s3[KEY].shop_2.mail == 2 and s3[KEY].shop_2.mail[2].kind == "night", "a night won is paid too")
print(`night_helpers: {n} checks, {if bad == 0 then "all good" else bad .. " BAD"}`)
process.exit(if bad == 0 then 0 else 1)
