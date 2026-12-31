--!strict
-- HEADS UP! Whoever is truly happy with his wand flips you one more coin over the counter: catch it out of the air. Owner: day. Pure: the times and what it is worth. Server: server/DayToss, screen: client/DayToss. Test: tools/tests/day_kinds
-- One press, once in a while, and never a must: a coin that is missed was never on the bill. The better the moment the more it is worth, and every catch in a row more again
local Toss = { FLY = 1.25, FROM = 0.78, TO = 1.2, BEST = 1.0, NEAR = 0.065, SHARE = 0.12, ROW = 5 }
-- t = seconds since it left his hand → 0 missed, 1 caught, 2 right out of the air
function Toss.judge(t: number): number
	if t < Toss.FROM or t > Toss.TO then return 0 end
	return if math.abs(t - Toss.BEST) <= Toss.NEAR then 2 else 1
end
function Toss.worth(price: number, how: number, row: number): number
	if how == 0 then return 0 end
	return math.max(1, math.floor(price * Toss.SHARE * how * (1 + 0.2 * math.min(row, Toss.ROW)) + 0.5))
end
-- the way it takes from his hand to before your eyes, u = 0..1
function Toss.at(a: Vector3, b: Vector3, u: number): Vector3 return a:Lerp(b, u) + Vector3.new(0, 7.2 * u * (1 - u), 0) end
return Toss
