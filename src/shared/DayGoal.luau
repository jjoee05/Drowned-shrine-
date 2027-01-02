--!nonstrict
-- WHAT WE ARE SAVING FOR, and WHERE THE NEXT THING IS. Pure. Owner: day. Test: tools/tests/away_day.luau
--   DayGoal.next(D) → { id = what Economy.buy takes, name, say = "Buy the wagon", cost, found, afford, hint? } | nil when the shop is whole     D = State.data
--   DayGoal.spot[key] → the marker a goal points at (Cast.goal puts it into State.guide; client/DayGuide sends the moth there)
local Items = require("./Items")
local Growth = require("./ShopGrowth")
local Goal = {}
local SAY = { cart2 = "Buy the market cart", cart3 = "Buy the wagon", [2] = "Move to town", [3] = "Buy the shop on the Lane", [4] = "Knock through: a second room", [5] = "Build a second floor", [6] = "Open the grand emporium" }
local SHORT = { cart2 = "Your next cart", cart3 = "The wagon" }
function Goal.next(D: any): any
	local coins, up = D.coins or 0, D.upgrades or {}
	if (D.stage or 1) == 1 then
		for _, id in { "cart2", "cart3" } do
			if not up[id] then
				local u = Items.upgrade[id]
				local cost = require("./Balance").upgradeCost(u, 0) -- what the till really takes (Economy.buy rounds): one price everywhere
				return { id = id, name = SHORT[id], full = u.name, say = SAY[id], cost = cost, found = true, afford = coins >= cost }
			end
		end
	end
	if D.building and D.building > (D.stage or 1) then return nil end -- paid for, on its way (not one that stands already)
	local q = Growth.next(D, Items.stages)
	if not q then return nil end
	return { id = "stage", name = if q.n == 2 then "Move to town" else Items.stages[q.n].name, full = Items.stages[q.n].name, say = SAY[q.n], cost = q.cost, found = q.found, afford = q.afford, hint = if q.found then nil else q.say, goal = if q.found then nil else q.room.goal }
end
-- the shop is whole, or the next one is far off: is there something in the catalogue we could have tonight? The dearest we can pay for; when everything is ours, the next lantern over the Lane. costs = { [id] = price now }
function Goal.treat(D: any, costs: (string) -> number): any
	if (D.stage or 1) < 6 then return nil end
	local up, best, cost = D.upgrades or {}, nil, 0
	for _, u in Items.upgrades do
		if u.only or up[u.id] and not u.repeatable or (u.stage or 1) > D.stage then continue end
		local c = costs(u.id)
		if c <= (D.coins or 0) and (best == nil or best.repeatable or (c > cost and not u.repeatable)) then best, cost = u, c end
	end
	return best and { id = best.id, say = if best.repeatable then "Hang lanterns over the Lane" else best.name .. ", yours tonight", name = best.name, cost = cost }
end
Goal.spot = {
	first_coins = "Stock3",
	tut_come = "Till", tut_make = "Bench", tut_bench = "Bench", tut_more = "Bench", no_stock = "Bench", sold_out_day = "Till", tut_bell = "Bell", dawn = "Bench", dawn_open = "Bell", tut_ambrose = "Till", tut_ask = "Till", tut_offer = "Till", serve = "Till",
	maker = "Maker6", letter = "LetterSpot", grow = "CertSpot", grow_first = "Bell", closing = "Bell", night = "NightBoard", tut_night = "NightBoard",
}
return Goal
