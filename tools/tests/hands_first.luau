--!nocheck
-- ../bin/lune run tools/tests/hands_first : the first day's screen: nothing before its turn, nothing that goes away again; looking and walking are taught once each. Owner: hands
local process, fs = require("@lune/process"), require("@lune/fs")
local F = require("../../src/shared/FirstDay")
local n, bad = 0, 0
local function ok(v, m) n += 1 if not v then bad += 1 print("FAIL " .. m) end end
-- server/Game's own order, with the purse as it is then
local DAY = { { "come", 0 }, { "asked", 0 }, { "made", 0 }, { "sold", 9 }, { "asked", 9 }, { "made", 9 }, { "sold", 21 }, { "cart", 21 }, { "cart", 0 }, { "spell", 0 }, { "night", 0 }, { nil, 12 } }
local was = {}
for i, s in DAY do
	local v = F.shows({ tut = s[1], coins = s[2] })
	for k in { purse = 1, dial = 1, book = 1, tricks = 1 } do
		ok(type(v[k]) == "boolean", k .. " is yes or no")
		if was[k] then ok(v[k], `{k} went away again at step {i} ({s[1]})`) end
		was[k] = v[k]
	end
end
local a = F.shows({ tut = "come", coins = 0 })
ok(not a.purse and not a.saving and not a.dial and not a.book and not a.tricks, "one wakes up to an empty screen")
ok(F.shows({ tut = "sold", coins = 9 }).purse and F.shows({ tut = "sold", coins = 9 }).saving, "the first coins are seen, and what they are for")
for k, v in F.shows({}) do ok(v == true, "from day two on everything: " .. k) end
for k, v in F.shows(nil) do ok(v == true, "nothing known: " .. k) end
local src = ""
for _, f in { "Game", "Customers" } do src ..= fs.readFile(`src/server/{f}.luau`) end
for s in string.gmatch(src, 'tut = "(%w+)"') do local known = false for _, q in DAY do known = known or q[1] == s end ok(known, "a step nobody told me of: " .. s) end
ok(F.step({ tut = "come" }, 0, 0) == "look" and F.step({ tut = "come" }, 1, 0) == "walk" and F.step({ tut = "come" }, 1, 9) == nil, "look, walk, done")
ok(F.step({ tut = "come" }, 0, 30) == nil, "who walks off at once need not be told to look")
ok(F.shows({ day = 1, phase = "Dawn", coins = 0 }).dial == false and F.step({ day = 1, phase = "Dawn" }, 0, 0) == "look", "the first morning before the server has said so")
ok(F.shows({ day = 2, phase = "Dawn" }).dial and F.shows({ day = 1, phase = "Demo" }).dial, "and no other")
ok(F.step({ tut = "asked" }, 0, 0) == nil and F.step({}, 0, 0) == nil and F.step(nil, 0, 0) == nil, "only then")
-- one price for one thing: what the screen, the book and the jar say is what the till takes
local Items, Balance, Goal = require("../../src/shared/Items"), require("../../src/shared/Balance"), require("../../src/shared/DayGoal")
for _, q in { { "cart2", {} }, { "cart3", { cart2 = true } } } do
	local g = Goal.next({ stage = 1, coins = 0, upgrades = q[2], flags = {} })
	local takes = Balance.upgradeCost(Items.upgrade[q[1]], 0)
	ok(g and g.id == q[1] and g.cost == takes, `{q[1]}: the goal says {g and g.cost}, the till takes {takes}`)
	ok(g and not g.afford and Goal.next({ stage = 1, coins = takes, upgrades = q[2], flags = {} }).afford and not Goal.next({ stage = 1, coins = takes - 1, upgrades = q[2], flags = {} }).afford, q[1] .. ": enough is enough")
end
-- after a move the next thing is saved for again; while it is being built nothing is
local town = { stage = 2, coins = 500, upgrades = { cart2 = true, cart3 = true }, flags = {}, building = 3 }
ok(Goal.next(town) == nil, "the next shop is ordered: nothing to save for")
town.building = 2
ok(Goal.next(town) ~= nil, "we are in town, the building is done, and nothing says what the money is for")
local Cert = require("../../src/shared/Story/Certificate")
local function rngOf(i) local x = i * 7919 return function() x = (x * 16807) % 2147483647 return x / 2147483647 end end
local function there(stats) for i = 1, 60 do for _, a in Cert.pickAwards(rngOf(i), stats, 4) do if a.id == "there" then return true end end end return false end
ok(not there({ Jo = { idle = 5 } }), "alone, and told that somebody had to be there")
ok(there({ Jo = { idle = 5 }, Dudley = { idle = 9 } }), "two of them: the joke is allowed")
print(if bad == 0 then `hands_first: all good, {n} checks` else `hands_first: {bad} of {n} FAILED`)
process.exit(if bad == 0 then 0 else 1)
