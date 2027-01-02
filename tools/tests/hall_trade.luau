--!nocheck
-- lune run tools/tests/hall_trade [games] : THE TRADING TABLE'S LAW (Shared/TradeRules). First twenty-odd ways to cheat it, one by one; then thousands of tables with two people who press everything at
-- every moment, and after each: nothing was made, nothing was lost, nobody gave what he had not sealed.
local process = require("@lune/process")
local Rules, Items = require("../../src/shared/TradeRules"), require("../../src/shared/Items")
local bad, n = 0, 0
local function ok(c, what) n += 1 if not c then bad += 1 if bad < 30 then print("FAIL " .. what) end end end
local T0 = 1_800_000_000 - 1_800_000_000 % 86400 + 3600 -- one in the morning
local function wand(id, name, x) local w = { id = id, name = name, wood = "oak", core = "feather", grade = 50, maker = "Jo", value = 40 } for k, v in x or {} do w[k] = v end return w end
local function bags()
	return { a = { coins = 1000, stage = 3, day = 9, serial = 12, materials = { oak = 9, feather = 4, phoenix = 2 }, wands = { w3_12 = wand("w3_12", "Ash's"), w1_1 = wand("w1_1", "First", { keep = true }) } },
		b = { coins = 40, stage = 1, day = 2, serial = 12, materials = { willow = 6 }, wands = { w3_12 = wand("w3_12", "Bea's") } } }
end
local given, wood2 = nil, nil
for id, m in Items.materials do if m.given then given = id end if m.kind == "wood" and id ~= "oak" and id ~= "twig" then wood2 = id end end
ok(given ~= nil, "the book has a thing that was given")
local function table_() local s = bags() s.b.materials = { [wood2] = 6 } return Rules.new("t1", "a", "b", T0), s end
local function total(s)
	local c, m, w = 0, {}, {}
	for _, v in s do
		c += v.coins
		for id, k in v.materials do m[id] = (m[id] or 0) + k end
		for _, x in v.wands do table.insert(w, x.name) end
	end
	local l = {}
	for id, k in m do table.insert(l, id .. k) end
	table.sort(l) table.sort(w)
	return c .. "|" .. table.concat(l, ",") .. "|" .. table.concat(w, ",")
end
local function seal(d, s, uid, t) return Rules.act(d, uid, "seal", { rev = d.rev }, s, t) end
-- 0. an honest one
do
	local d, s = table_()
	local before = total(s)
	ok(Rules.act(d, "a", "lay", { kind = "wand", id = "w3_12", n = 1 }, s, T0), "a lays his wand")
	ok(Rules.act(d, "b", "lay", { kind = "mat", id = wood2, n = 5 }, s, T0), "b lays wood")
	ok(Rules.act(d, "b", "lay", { kind = "coins", n = 40 }, s, T0), "b lays coins")
	ok(seal(d, s, "a", T0 + 1) and seal(d, s, "b", T0 + 2), "both seal")
	ok(Rules.tick(d, s, T0 + 4.9) == nil, "not before three seconds")
	ok(Rules.tick(d, s, T0 + 5) == "swap", "then it swaps")
	ok(Rules.tick(d, s, T0 + 6) == nil, "and only once")
	local new, log = Rules.change(d, s, T0 + 5)
	ok(new and total(new) == before, "nothing made, nothing lost")
	ok(new.a.coins == 1040 and new.b.coins == 0 and new.a.materials[wood2] == 5 and new.b.materials[wood2] == 1, "the right things moved")
	local got = {}
	for id, w in new.b.wands do got[w.name] = id ok(w.id == id, "a wand knows its own number") end
	ok(got["Ash's"] and got["Bea's"] and got["Ash's"] ~= got["Bea's"], "two wands with one number: both are still there")
	ok(total(s) == before and s.a.coins == 1000, "the old bags are untouched until the write")
	ok(#log.sides == 2 and log.sides[1].wands[1].name == "Ash's", "it is in the log")
	Rules.done(d, true)
	ok(d.state == "done" and not Rules.act(d, "a", "leave", nil, s, T0 + 7), "a table that is done is done")
end
-- the cheats
local function ready(t) -- a's wand against b's wood, a's seal on it
	local d, s = table_()
	Rules.act(d, "a", "lay", { kind = "wand", id = "w3_12", n = 1 }, s, T0)
	Rules.act(d, "b", "lay", { kind = "mat", id = wood2, n = 5 }, s, T0)
	ok(seal(d, s, "a", T0 + 1), "a seals")
	return d, s
end
do local d, s = ready() -- 1 change after the other has sealed
	Rules.act(d, "b", "lay", { kind = "mat", id = wood2, n = 1 }, s, T0 + 2)
	ok(not d.sides[1].sealed, "1 a change takes the other's seal off")
	seal(d, s, "b", T0 + 3) Rules.tick(d, s, T0 + 20)
	ok(d.state == "open", "1 and b's seal alone moves nothing") end
do local d, s = ready() -- 2 change in the three seconds
	seal(d, s, "b", T0 + 2)
	Rules.act(d, "b", "lay", { kind = "mat", id = wood2, n = 0 }, s, T0 + 4.9)
	ok(Rules.tick(d, s, T0 + 5.1) == nil and d.state == "open", "2 a change in the last moment stops it") end
do local d, s = ready() -- 3 swap it just under the finger
	local seen = d.rev
	Rules.act(d, "b", "lay", { kind = "mat", id = wood2, n = 1 }, s, T0 + 2)
	ok(not Rules.act(d, "a", "seal", { rev = seen }, s, T0 + 5), "3 a seal on what one saw before does not count")
	ok(not seal(d, s, "a", T0 + 2.1), "3 nor one pressed the moment it changed") end
do local d, s = ready() -- 4 leave in the three seconds
	seal(d, s, "b", T0 + 2) Rules.act(d, "b", "leave", nil, s, T0 + 4)
	ok(Rules.tick(d, s, T0 + 9) == nil and d.state == "off", "4 whoever leaves ends it") end
do local d, s = ready() -- 5 the connection drops: his save is gone
	seal(d, s, "b", T0 + 2) s.b = nil
	ok(Rules.tick(d, s, T0 + 9) == nil and d.state == "off", "5 whoever is gone ends it") end
do local d, s = ready() -- 6 sold meanwhile
	seal(d, s, "b", T0 + 2) s.a.wands.w3_12 = nil
	ok(Rules.tick(d, s, T0 + 9) == nil and d.state == "open" and d.broke, "6 a wand that is no longer there breaks the seals") end
do local d, s = ready() -- 7 between the last look and the write
	seal(d, s, "b", T0 + 2)
	ok(Rules.tick(d, s, T0 + 6) == "swap", "7 swap") s.b.materials[wood2] = 2
	ok(Rules.change(d, s, T0 + 6) == nil, "7 the write looks again") end
do local d, s = ready() -- 8 everything while it is being written
	seal(d, s, "b", T0 + 2) Rules.tick(d, s, T0 + 6)
	for _, a in { "leave", "pull", "seal" } do ok(not Rules.act(d, "a", a, { rev = d.rev }, s, T0 + 6), "8 no " .. a .. " while it is written") end
	ok(not Rules.act(d, "a", "lay", { kind = "wand", id = "w3_12", n = 0 }, s, T0 + 6), "8 nor take it back")
	Rules.done(d, false) ok(d.state == "off", "8 a write that fails: nothing happened") end
do local d, s = table_() -- 9 numbers that are none
	for _, v in { -5, 1.5, 0 / 0, math.huge, -math.huge, "7", {}, 1e9 } do
		ok(not Rules.act(d, "a", "lay", { kind = "coins", n = v }, s, T0), "9 coins " .. tostring(v))
		ok(not Rules.act(d, "a", "lay", { kind = "mat", id = "oak", n = v }, s, T0), "9 wood " .. tostring(v))
	end
	ok(not Rules.act(d, "a", "lay", { kind = "coins" }, s, T0) and not Rules.act(d, "a", "lay", nil, s, T0) and not Rules.act(d, "a", "lay", "x", s, T0) and not Rules.act(d, "a", nil, nil, s, T0), "9 nonsense") end
do local d, s = table_() -- 10 what one has not got
	ok(not Rules.act(d, "b", "lay", { kind = "coins", n = 41 }, s, T0), "10 coins") ok(not Rules.act(d, "a", "lay", { kind = "mat", id = "oak", n = 10 }, s, T0), "10 wood")
	ok(not Rules.act(d, "a", "lay", { kind = "wand", id = "w9_9", n = 1 }, s, T0), "10 wand") ok(not Rules.act(d, "a", "lay", { kind = "mat", id = "robux", n = 1 }, s, T0), "10 a thing that is none")
	ok(not Rules.act(d, "a", "lay", { kind = "mat", id = "none", n = 1 }, s, T0), "10 nothing") ok(not Rules.act(d, "a", "lay", { kind = "upgrade", id = "lamps", n = 1 }, s, T0), "10 another kind") end
do local d, s = table_() -- 11 story things
	s.a.materials[given] = 1
	ok(not Rules.act(d, "a", "lay", { kind = "mat", id = given, n = 1 }, s, T0), "11 a gift of a legend") ok(not Rules.act(d, "a", "lay", { kind = "wand", id = "w1_1", n = 1 }, s, T0), "11 a wand that is kept")
	d.sides[1].mats[given] = 1 ok(not seal(d, s, "b", T0 + 5), "11 and not if it got there some other way") end
do local d, s = table_() -- 12 the day's limit, in one go and in pieces, and at midnight
	ok(not Rules.act(d, "a", "lay", { kind = "coins", n = 401 }, s, T0), "12 over the limit") ok(Rules.act(d, "a", "lay", { kind = "coins", n = 400 }, s, T0), "12 up to the limit")
	seal(d, s, "a", T0 + 1) seal(d, s, "b", T0 + 2) Rules.tick(d, s, T0 + 6)
	local new = Rules.change(d, s, T0 + 6)
	ok(new and Rules.outLeft(new.a, T0 + 7) == 0 and Rules.outLeft(new.b, T0 + 7) == 100, "12 it is counted")
	local d2 = Rules.new("t2", "a", "b", T0 + 10) ok(not Rules.act(d2, "a", "lay", { kind = "coins", n = 1 }, new, T0 + 10), "12 not one coin more today")
	ok(Rules.act(d2, "a", "lay", { kind = "coins", n = 400 }, new, T0 + 86400), "12 tomorrow again") end
do local d, s = ready() -- 13 two tables at once with the same wand
	local d2 = Rules.new("t2", "a", "c", T0) s.c = { coins = 5, stage = 1, day = 1, serial = 0, materials = {}, wands = {} }
	Rules.act(d2, "a", "lay", { kind = "wand", id = "w3_12", n = 1 }, s, T0) seal(d2, s, "a", T0 + 1) seal(d2, s, "c", T0 + 1) seal(d, s, "b", T0 + 1)
	ok(Rules.tick(d, s, T0 + 5) == "swap", "13 first") for k, v in Rules.change(d, s, T0 + 5) do s[k] = v end
	ok(Rules.tick(d2, s, T0 + 5) == nil and d2.state == "open", "13 the second table finds it gone") end
do local d, s = ready() -- 14 a full bag
	for i = 1, Rules.WANDS - 1 do s.b.wands["x" .. i] = wand("x" .. i, "x" .. i) end
	ok(not seal(d, s, "b", T0 + 2), "14 no room for the wand") s.b.wands.x1 = nil ok(seal(d, s, "b", T0 + 2), "14 room for one")
	s.a.materials[wood2] = Rules.STACK - 2 Rules.tick(d, s, T0 + 9) ok(d.state == "open" and d.broke, "14 no room for the wood") end
do local d, s = table_() -- 15 more on the cloth than it holds
	for i = 1, 8 do s.a.wands["y" .. i] = wand("y" .. i, "y" .. i) end
	local k = 0 for i = 1, 8 do if Rules.act(d, "a", "lay", { kind = "wand", id = "y" .. i, n = 1 }, s, T0) then k += 1 end end
	ok(k == Rules.SLOTS, "15 six and no more") end
do local d, s = ready() -- 16 somebody who does not sit here
	for _, a in { "lay", "seal", "pull", "leave" } do ok(not Rules.act(d, "zz", a, { rev = d.rev, kind = "coins", n = 0 }, s, T0 + 3), "16 a stranger's " .. a) end
	ok(Rules.view(d, "zz", s, T0) == nil, "16 nor does he see it") end
do local d, s = ready() -- 17 one seals twice for two
	ok(not seal(d, s, "a", T0 + 3), "17 once is once") Rules.tick(d, s, T0 + 30) ok(d.state == "open", "17 and alone it moves nothing") end
do local d, s = ready() -- 18 pull back and seal again: three whole seconds again
	seal(d, s, "b", T0 + 2) ok(Rules.act(d, "a", "pull", nil, s, T0 + 4.9), "18 pulled back") ok(Rules.tick(d, s, T0 + 6) == nil, "18 stopped")
	seal(d, s, "a", T0 + 6) ok(Rules.tick(d, s, T0 + 8.9) == nil and Rules.tick(d, s, T0 + 9) == "swap", "18 counted from the start") end
do local d, s = table_() ok(not seal(d, s, "a", T0 + 2), "19 an empty cloth") end
do local d, s = ready() -- 20 the same answer twice, after a fault in the write
	seal(d, s, "b", T0 + 2) Rules.tick(d, s, T0 + 6) local new = Rules.change(d, s, T0 + 6)
	ok(new.a.lastTrade == "t1" and new.b.lastTrade == "t1", "20 each bag knows which trade it has had")
	ok(not pcall(Rules.new, "t9", "a", "a", T0), "20 nobody trades with himself") end
do local d, s = ready() -- 21 both see the same, whole
	local x, y = Rules.view(d, "a", s, T0 + 2), Rules.view(d, "b", s, T0 + 2)
	ok(#x.mine.things == 1 and #x.theirs.things == 1 and y.theirs.things[1].wand.name == "Ash's" and y.theirs.sealed and not y.mine.sealed and x.rev == y.rev, "21 the whole cloth, for both")
	y.theirs.things[1].wand.name = "zz" ok(s.a.wands.w3_12.name == "Ash's", "21 and a view is only a view") end
-- and now everything at once
local games, swaps = tonumber(process.args[1] or "") or 4000, 0
local seed = 7
local function rnd(k) seed = (seed * 1103515245 + 12345) % 2147483648 return math.floor(seed / 65536) % k + 1 end
for g = 1, games do
	local d, s = table_()
	s.a.materials[given] = 1
	local before, t, sealedAt, rev = total(s), T0, {}, {}
	for _ = 1, 60 do
		t += rnd(20) / 10
		local u = if rnd(2) == 1 then "a" else "b"
		local k = rnd(12)
		if k <= 3 then
			local ids = { "oak", "feather", wood2, given, "phoenix", "x" }
			Rules.act(d, u, "lay", { kind = "mat", id = ids[rnd(6)], n = rnd(8) - 1 }, s, t)
		elseif k == 4 then Rules.act(d, u, "lay", { kind = "coins", n = rnd(600) - 1 }, s, t)
		elseif k == 5 then Rules.act(d, u, "lay", { kind = "wand", id = ({ "w3_12", "w1_1" })[rnd(2)], n = rnd(2) - 1 }, s, t)
		elseif k == 6 and rnd(3) == 1 then Rules.act(d, u, "pull", nil, s, t)
		elseif k == 7 and rnd(20) == 1 then Rules.act(d, u, "leave", nil, s, t)
		elseif k == 8 and rnd(8) == 1 then s[u].coins = math.max(0, s[u].coins - 30) before = total(s) -- spent at the bar
		elseif seal(d, s, u, t) then sealedAt[u], rev[u] = t, d.rev end
		if Rules.tick(d, s, t) == "swap" then
			ok(rev.a == d.rev and rev.b == d.rev and t - math.max(sealedAt.a, sealedAt.b) >= 3, "both sealed THIS cloth, three seconds ago")
			local sa, sb = d.sides[1], d.sides[2]
			local ca = s.a.coins - sa.coins + sb.coins
			local new = Rules.change(d, s, t)
			ok(new ~= nil and total(new) == before, "nothing made, nothing lost")
			ok(new.a.coins == ca and new.a.materials[given] == 1 and sa.coins <= 400 and sb.coins <= 100, "the purse is right, the gift is home, the limit holds")
			swaps += 1
			Rules.done(d, true)
			break
		end
		if d.state == "off" then break end
	end
	ok(total(s) == before, "until then nothing has moved")
end
ok(swaps > games / 10, "enough of them came to a swap: " .. swaps)
print(if bad == 0 then `hall_trade: all good, {n} checks, {games} wild tables, {swaps} of them swapped` else `hall_trade: {bad} of {n} FAILED`)
process.exit(if bad == 0 then 0 else 1)
