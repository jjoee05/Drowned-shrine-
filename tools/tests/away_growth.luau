--!nocheck
-- lune run tools/tests/away_growth : rooms open in story order, never skip, never lock a player out, and old saves keep what they have. Owner: shop.
local process = require("@lune/process")
local G, Items, Balance = require("../../src/shared/ShopGrowth"), require("../../src/shared/Items"), require("../../src/shared/Balance")
local bad = 0
local function check(ok, m) if not ok then bad += 1 print("FAIL " .. m) end end
local st = Items.stages
check(#G.rooms == #st, "a room for every stage")
for n = 2, 6 do
	local g = G.rooms[n].gate
	if g.job then
		check(Balance.jobs.chapter[g.job] == n - 1, `room {n} waits for {g.job}, which is a night job of chapter {Balance.jobs.chapter[g.job]}, not {n - 1}`)
	end
	local up = if n == 2 then { cart2 = true, cart3 = true } else {} -- the way to town is not told by the story but driven: it wants the wagon
	local rich = { stage = n - 1, coins = 1e6, flags = {} }
	local ok, why = G.canBuy(rich, st)
	check(not ok and why == "hidden", `room {n}: money alone must not open it`)
	local function with(flags, coins) return G.canBuy({ stage = n - 1, coins = coins or 1e6, flags = flags, upgrades = up }, st) end
	local won = if g.job then { missions = { [g.job] = { n = 1, tries = 1 } } } else { [g.flag] = true }
	check(with(won), `room {n}: the story should open it`)
	check(select(2, with(won, st[n].cost - 1)) == "dear" and with(won, st[n].cost), `room {n}: price`)
	if n > 2 then check(with({ chapterDay = G.PATIENCE }) and not with({ chapterDay = G.PATIENCE - 1 }), `room {n}: patience`)
	else check(not G.canBuy({ stage = 1, coins = 1e6, flags = { certFirst = true, chapterDay = 9 }, upgrades = { cart2 = true } }, st), "no wagon, no town, however long we wait") end
	if g.job then check(with({ missions = { [g.job] = { n = 0, tries = 3 } } }) and not with({ missions = { [g.job] = { n = 0, tries = 2 } } }), `room {n}: third try`) end
	check(not G.found({ stage = n - 2, coins = 0, flags = won }, n) or n == 2, `room {n}: must not be found from two rooms away`)
	check(G.isOpen({ stage = n }, G.rooms[n].id) and not G.isOpen({ stage = n - 1 }, G.rooms[n].id), `room {n}: isOpen`)
	check(G.next({ stage = n - 1, coins = 0, flags = {} }, st).say ~= "" and G.rooms[n].was ~= "", `room {n}: says nothing`)
end
check(G.next({ stage = 6, coins = 1e6, flags = {} }, st) == nil and select(2, G.canBuy({ stage = 6, coins = 1e6 }, st)) == "whole", "the shop is whole at six")
for s = 1, 6 do for n = 1, s do check(G.found({ stage = s }, n), "an old save lost a room") end end -- no flags at all
check(#Items.stages == 6 and not G.isOpen({ stage = 6 }, "cellar"), "unknown room")
print(if bad == 0 then "away_growth: all good" else bad .. " failed")
process.exit(if bad == 0 then 0 else 1)
