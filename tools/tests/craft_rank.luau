--!nocheck
-- lune run tools/tests/craft_rank : the Guild's five ranks: an ordinary road through the game, broken saves, and that nobody ever falls. Owner: craft.
local R = require("../../src/shared/GuildRank")
local fails = 0
local function check(ok, msg) if not ok then fails = fails + 1 print("FAIL " .. msg) end end
local JOBS = { "oak", "wood", "bridge", "glade", "church", "cliffs", "dragon", "finale" }
local function save(stage, sold, jobs, again, duels, found, orders)
	local m, f = {}, {}
	for i = 1, jobs do m[JOBS[i]] = { n = 1 + again } end
	for i = 1, found do f["m" .. i] = true end
	return { stage = stage, flags = { sold = sold, duels = duels, missions = m, makers = f }, guild = { rank = orders } }
end
-- the road: shop step, wands sold, different nights won, each again, duels, dead shops, order points -> rank
local road = {
	{ "the first morning", save(1, 0, 0, 0, 0, 0, 0), 1 }, { "the first wands", save(1, 4, 1, 0, 0, 0, 0), 1 }, { "the wagon, every lamp in the lane lit the first evening", save(2, 12, 1, 0, 0, 13, 0), 2 }, { "a door of our own", save(3, 22, 3, 0, 1, 0, 0), 2 },
	{ "a proper shop", save(4, 45, 4, 0, 2, 0, 0), 3 }, { "two floors", save(5, 70, 6, 1, 3, 0, 0), 3 }, { "the emporium", save(6, 100, 8, 1, 4, 0, 0), 4 }, { "a week of orders after it", save(6, 120, 8, 2, 5, 0, 60), 4 },
	{ "all thirteen lamps and a fortnight of orders", save(6, 130, 8, 3, 6, 13, 110), 5 }, { "or a month of orders, no lamp", save(6, 200, 8, 5, 10, 0, 200), 5 },
}
local was = 0
for _, r in ipairs(road) do
	local q = R.of(r[2])
	print(r[1] .. ": " .. q.points .. ", " .. q.name)
	check(q.n == r[3], r[1] .. " is rank " .. q.n .. ", meant " .. r[3])
	check(q.name == R.NAME[q.n] and (q.next ~= nil) == (q.n < 5), "name and next")
	if q.next then check(q.next.left > 0 and q.next.share >= 0 and q.next.share < 1 and q.points + q.next.left == q.next.at, "how far to go") end
	was = q.points
end
check(R.of(save(6, 1000000, 0, 0, 0, 0, 0)).from.sales == 6000 and R.of(save(6, 400, 0, 0, 0, 0, 0)).n < 5, "selling alone is slow")
-- anything more done is never worth less
local base = { 3, 20, 3, 1, 2, 2, 10 }
for k = 1, 7 do
	local last = -1
	for v = (if k == 1 then 1 else 0), (if k == 1 then 6 elseif k == 3 then 8 elseif k == 6 then 13 else 60) do
		local a = table.clone(base)
		a[k] = v
		local q = R.of(save(a[1], a[2], a[3], a[4], a[5], a[6], a[7]))
		check(q.points >= last, "more is never less: " .. k)
		last = q.points
	end
end
for _, bad in ipairs({ false, {}, { stage = "x", flags = 3, guild = "y" }, { stage = 99, flags = { sold = 0 / 0, duels = -4, missions = { oak = 1, wood = { n = "a" } }, makers = 5, mailN = "many" }, guild = { rank = -50 } } }) do
	local ok, q = pcall(R.of, bad)
	check(ok and q.n >= 1 and q.n <= 2 and q.points == q.points, "a broken save is an apprentice, not an error")
end
check(R.of(nil).n == 1, "no save")
check(R.of({ flags = { mailN = 3 } }).from.helped == 6 and R.of({ flags = { mailN = 5000 } }).from.helped == 120, "work in other shops counts, up to a point")
check(R.teach(4, 1) and R.teach(1, 5) and not R.teach(4, 2) and not R.teach(1, 1), "master and apprentice")
print(if fails == 0 then "craft_rank: ok" else "craft_rank: " .. fails .. " FAILED")
if fails > 0 then error("craft_rank") end
-- the Guild's letter: once, on the right morning, and not before the old PM turns it on
-- the owner's test mode: ranks to try on, always on a copy
local own = { stage = 6, coins = 5, wands = { a = 1 }, flags = { sold = 400, duels = 9, missions = { oak = { n = 3 } }, makers = { m1 = true }, mail1 = 2 }, guild = { rank = 7 } }
local before = R.of(own).points
for want = 1, 5 do local c = R.be(own, want) assert(R.of(c).n == want and c.coins == 5 and c.wands == own.wands, "to be of rank " .. want) end
local c, seen = R.be(own, 1), 1
while true do
	local up, name = R.lift(c)
	if not up then break end
	seen = seen + 1
	assert(R.of(up).n == seen and name == R.NAME[seen] and R.of(c).n == seen - 1, "one rank at a time, and the old one as it was")
	c = up
end
assert(seen == 5 and R.of(own).points == before and own.stage == 6 and own.flags.sold == 400 and own.guild.rank == 7, "his own save is never touched")
local L = require("../../src/shared/GuildLetter")
local d = { phase = "Dawn", day = 3, stage = 1, upgrades = { cart2 = true }, flags = {} }
assert(L.ON == false and not L.due(d), "the letter is off until the hall is open")
L.ON = true
assert(L.due(d), "the morning after the first better cart")
assert(not L.due({ phase = "Dawn", day = 3, stage = 1, upgrades = {}, flags = {} }) and not L.due({ phase = "Day", day = 3, stage = 2, upgrades = {}, flags = {} }), "not before, not in the middle of the day")
d.flags.guildLetter = "here"
assert(not L.due(d) and L.lies(d), "it lies there")
d.flags.guildLetter = "read"
assert(not L.due(d) and not L.lies(d), "and never comes twice")
L.ON = false
print("guild letter: ok")
