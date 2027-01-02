--!nocheck
-- lune run tools/tests/craft_commissions : two years of the Guild's orders, and everybody who tries to cheat them. Owner: craft.
local C, Items, WandMath = require("../../src/shared/Commissions"), require("../../src/shared/Items"), require("../../src/shared/WandMath")
local fails = 0
local function check(ok, msg) if not ok then fails = fails + 1 print("FAIL " .. msg) end end
local function make(o, skill, core) return WandMath.make({ wood = o.wood, core = core, rune = "none", pattern = "twig", maker = "robot", scores = { carve = skill, core = skill, bind = skill, flick = skill } }) end
local function plainest(o)
	local best
	for _, id in Items.cores do
		if (o.core == nil and id == "feather") or (o.core and C.family(id) == o.core and (not o.given or Items.materials[id].given)) then best = best or id end
	end
	return best
end
local D0 = C.day(1798870860)
local last, seen, kinds = {}, {}, {}
for d = D0, D0 + 730 do
	local os_, again = C.orders(d), C.orders(d)
	check(#os_ == 3, "three a day")
	for i, o in ipairs(os_) do
		check(o.title == again[i].title and o.text == again[i].text and o.purse == again[i].purse, "the same in every hall")
		check(not seen[o.id], "ids never repeat") seen[o.id] = true
		local w = make(o, C.slots[i].skill + 0.01, plainest(o))
		check(C.fits(o, w), "a steady hand can make it: " .. o.title .. " got " .. w.grade)
		check(last[i] ~= o.title, "not the same order two days running: " .. o.title)
		last[i] = o.title
		kinds[o.title] = true
	end
	check(os_[1].wood ~= os_[2].wood and os_[2].wood ~= os_[3].wood, "different woods on one board")
	check(os_[2].core ~= os_[3].core, "different cores on one board")
	check(os_[1].purse <= os_[2].purse and os_[2].purse <= os_[3].purse, "harder pays more")
end
local n = 0
for _ in pairs(kinds) do n = n + 1 end
check(n >= 25, "enough different orders: " .. n)
-- one evening in one hall
local now = D0 * 86400 + 3600
local board, a, b, o = C.board(D0), {}, {}, C.orders(D0)[3]
local good, poor = make(o, 1, plainest(o)), make(o, 0.1, plainest(o))
local r, why = C.bring(board, a, o, 1, poor, now)
check(r == nil and why == "unfit" and next(a) == nil and next(board.won) == nil, "a poor one changes nothing")
r = C.bring(board, a, o, 1, good, now)
check(r and r.first and r.purse == o.purse and r.coins == WandMath.value(good) and r.rank == 5, "first wins the purse")
r, why = C.bring(board, a, o, 1, good, now)
check(r == nil and why == "done", "once for each account")
r, why = C.bring(C.board(D0), a, o, 1, good, now)
check(r == nil and why == "done", "nor again in another hall")
r = C.bring(board, b, o, 2, good, now)
check(r and not r.first and r.purse == 0 and r.coins > 0 and r.rank == 4, "the second is paid and ranked, no purse")
r, why = C.bring(board, {}, o, 3, good, now + 86400)
check(r == nil and why == "old", "yesterday's order")
good.story = true
r, why = C.bring(board, {}, o, 3, good, now)
check(r == nil and why == "story", "story wands stay home")
good.story = nil
b["c1_1"] = D0 - 30 b["junk"] = "x"
C.bring(C.board(D0 + 1), b, C.orders(D0 + 1)[1], 2, make(C.orders(D0 + 1)[1], 1, "feather"), now + 86400)
check(b["c1_1"] == nil and b["junk"] == nil and b[o.id] == D0, "the ledger stays short")
check(C.left(now) == 82800, "time left")
-- a beginner with a borrowed masterpiece
for stage = 1, 6 do
	local new, log = C.settle({ stage = stage, coins = 7, wands = { w = good } }, C.board(D0), o.id, "w", 5, now)
	local all = log.coins + log.purse
	check(new.coins == 7 + all and log.purse >= 0 and log.first and log.rank == 5, "what is paid is what is written")
	check(if C.CAP[stage] then all <= C.CAP[stage] else all == WandMath.value(good) + o.purse, "no more than his shop can bear: " .. stage .. " got " .. all)
end
-- what the card offers from his bag
local hoard = { wands = { dear = make(o, 1, plainest(o)), cheap = make(o, 0.95, plainest(o)), dud = make(o, 0.1, plainest(o)), other = WandMath.make({ wood = "twig", core = "none", rune = "none", pattern = "twig", maker = "r", scores = { carve = 1, core = 1, bind = 1, flick = 1 } }) } }
local off = C.offer(hoard, o)
check(#off == 2 and off[1].id == "cheap" and off[1].ok, "the least dear that answers comes first")
hoard.wands.dear.keep = true hoard.wands.cheap = nil
off = C.offer(hoard, o)
check(#off == 1 and off[1].id == "dud" and not off[1].ok, "nothing answers: the nearest, and what it lacks")
hoard.wands.dud = nil
check(#C.offer(hoard, o) == 0 and #C.offer(nil, o) == 0, "nothing near")
for i = 0, 2 do for _, q in ipairs(C.orders(D0 + i)) do print(q.from .. " | " .. q.title .. " | purse " .. q.purse .. " | " .. q.text) end end
for day = D0, D0 + 365 do for _, q in ipairs(C.orders(day)) do
	local w = C.fitting(q, "t")
	check(w ~= nil and C.fits(q, w), "test mode: something for " .. q.id)
end end
print(n .. " different orders in two years")
print(if fails == 0 then "craft_commissions: ok" else "craft_commissions: " .. fails .. " FAILED")
if fails > 0 then error("craft_commissions") end
