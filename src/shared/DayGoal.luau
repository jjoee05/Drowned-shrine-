--!nonstrict
-- WHAT WE ARE SAVING FOR, and WHERE THE NEXT THING IS. Pure. Owner: day. Test: tools/tests/away_day.luau
--   DayGoal.next(D) → { id = what Economy.buy takes, name, cost, found, afford, hint? } | nil when the shop is whole     D = State.data
--   DayGoal.spot[key] → the marker a goal points at (Cast.goal puts it into State.guide; client/DayGuide sends the moth there)
local Items = require("./Items")
local Growth = require("./ShopGrowth")
local Goal = {}
local SHORT = { cart2 = "Market cart", cart3 = "The wagon" }
function Goal.next(D: any): any
	local coins, up = D.coins or 0, D.upgrades or {}
	if (D.stage or 1) == 1 then
		for _, id in { "cart2", "cart3" } do
			if not up[id] then
				local u = Items.upgrade[id]
				return { id = id, name = SHORT[id], full = u.name, cost = u.cost, found = true, afford = coins >= u.cost }
			end
		end
	end
	if D.building then return nil end -- paid for, on its way
	local q = Growth.next(D, Items.stages)
	if not q then return nil end
	return { id = "stage", name = if q.n == 2 then "Move to town" else Items.stages[q.n].name, full = Items.stages[q.n].name, cost = q.cost, found = q.found, afford = q.afford, hint = if q.found then nil else q.say }
end
Goal.spot = {
	tut_bench = "Bench", tut_more = "Bench", no_stock = "Bench", tut_bell = "Bell", dawn = "Bench", dawn_open = "Bell", tut_ambrose = "Till", tut_ask = "Till", tut_offer = "Till", serve = "Till",
	grow = "CertSpot", closing = "Bell", night = "NightBoard", tut_night = "NightBoard",
}
return Goal
